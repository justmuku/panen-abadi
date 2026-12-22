class_name Terrain
extends Node3D
## Medan: tinggi tanah dihitung sekali ke grid, lalu dipakai mesh, tabrakan, dan penempatan benda.

const N := 200
const WATER_Y := -1.1
const X0 := -205.0             # sudut barat laut peta
const Z0 := -140.0
const SPAN := 350.0
const MID := Vector2(X0 + SPAN * 0.5, Z0 + SPAN * 0.5)
const LAKE := Vector2(-158, -84)
const LAKE_R := 13.0
const ISLE := Vector2(50, 172)
const ISLE_R := 27.0
const PEAK := Vector2(64, 185)
const STREAM := [Vector2(-148, -87), Vector2(-112, -99), Vector2(-62, -104)]
var cell := SPAN / N
var _rdg := PackedFloat32Array()     # jarak ke jalan di tiap titik grid, supaya pencarian tempat cepat
var hts := PackedFloat32Array()
var roads: Array = []          # [a, b, lebar]
var platforms: Array = []      # {rect: Rect2, y: float, open: bool}
var noise_tex: ImageTexture
var mat: ShaderMaterial
var _noise := FastNoiseLite.new()
var _row_lock := Mutex.new()
var _spots: Array = []         # rumah & tempat berdiri warga, selalu rata di dunia mana pun

func _init() -> void:
	var L: Dictionary = Content.LAYOUT
	var v := Vector2(-10, 10)
	var br := float(L["bridge_z"])
	roads = [
		[v, Vector2(62, 65), 2.6], [v, Vector2(-60, br), 2.6], [Vector2(-60, br), Vector2(-86, 17), 2.0], [Vector2(-86, 17), Vector2(-94, -26), 1.8],
		[v, Vector2(0, -44), 2.6], [Vector2(0, -44), Vector2(0, -114), 2.4], [v, Vector2(-8, 90), 2.4], [Vector2(-8, 90), Vector2(18, 102), 2.2],
		[Vector2(18, 100), Vector2(72, 97), 2.0], [Vector2(-9, 60), Vector2(-34, 71), 1.7], [Vector2(-4, 2), Vector2(14, -12), 2.2], [v, Vector2(-32, 0), 2.2],
		[Vector2(-30, 10), Vector2(-42, 27), 1.7], [Vector2(-9, 46), Vector2(-24, 46), 1.6], [Vector2(-2, -34), Vector2(-15, -38), 1.6], [Vector2(14, -12), Vector2(32, -17), 1.7],
		[Vector2(62, 65), Vector2(84, 54), 2.0], [Vector2(40, 46), Vector2(50, 39), 1.6], [Vector2(50, 39), Vector2(56, 18), 1.6], [Vector2(20, 31), Vector2(22, 24), 1.5],
		[Vector2(-94, -26), Vector2(-116, -44), 1.7], [Vector2(-116, -44), Vector2(-138, -51), 1.8], [Vector2(-138, -51), Vector2(-153, -67), 1.6],
		[Vector2(45, 148), Vector2(47, 163), 1.7], [Vector2(47, 163), Vector2(37, 173), 1.4], [Vector2(47, 163), Vector2(57, 167), 1.4], [Vector2(47, 163), Vector2(62, 182), 1.3],
	]
	for id in NPCActor.SCHEDULE:
		var hm: Array = Content.NPCS[id]["home"]
		_spots.append(Vector2(hm[0], hm[1]))
		for sc in NPCActor.SCHEDULE[id]:
			_spots.append(Vector2(sc[1], sc[2]))
	_noise.seed = GameState.world_seed
	_noise.frequency = 0.011
	_noise.fractal_octaves = 4

func _seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	return p.distance_to(a + ab * clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0))

func road_dist(p: Vector2) -> float:
	if _rdg.is_empty():
		return _road_dist(p)
	return _sample(_rdg, p.x, p.y)

func _road_dist(p: Vector2) -> float:
	var best := 99.0
	for r in roads:
		best = minf(best, _seg_dist(p, r[0], r[1]) - float(r[2]))
	return best

func _flat(h: float, d: float, r: float, target: float = 0.0) -> float:
	return h if d >= r else lerpf(h, target, 1.0 - smoothstep(r * 0.55, r, d))

func _calc(x: float, z: float) -> float:
	var L: Dictionary = Content.LAYOUT
	var p := Vector2(x, z)
	var h := _noise.get_noise_2d(x, z) * 8.5
	if h < 0.0:
		h *= 0.1   # cekungan dangkal saja, supaya air hanya ada di sungai & laut
	for c in [[-10.0, 10.0, 46.0], [32.0, 58.0, 38.0], [62.0, 62.0, 26.0], [86.0, 60.0, 30.0], [52.0, 26.0, 26.0], [76.0, 30.0, 18.0], [-32.0, 58.0, 26.0],
			[14.0, -20.0, 24.0], [30.0, -24.0, 18.0], [-14.0, -42.0, 18.0], [-90.0, 20.0, 20.0], [-94.0, -34.0, 17.0], [4.0, 92.0, 22.0], [72.0, 98.0, 16.0], [-138.0, -54.0, 17.0], [-154.0, -68.0, 13.0]]:
		h = _flat(h, p.distance_to(Vector2(c[0], c[1])), c[2])
	for sp in _spots:
		if absf(sp.x - x) < 10.0 and absf(sp.y - z) < 10.0:
			h = _flat(h, p.distance_to(sp), 10.0)
	var rd0 := _road_dist(p)
	if rd0 < 4.0:
		h = lerpf(h, clampf(h, -0.4, 0.8) * 0.35, 1.0 - smoothstep(0.3, 4.0, rd0))
	# tambang: dua lembah dikelilingi tebing, terhubung lorong di x=0
	var mz := float(L["mine"][1])
	var dz := float(L["deep"][1])
	var ridge := 0.0
	var inside := 0.0
	for b in [[mz, float(L["mine_r"])], [dz, float(L["deep_r"])]]:
		var d := p.distance_to(Vector2(0, b[0]))
		var r: float = b[1]
		ridge = maxf(ridge, 9.0 * smoothstep(r - 0.5, r + 4.0, d) * (1.0 - smoothstep(r + 8.0, r + 17.0, d)))
		inside = maxf(inside, 1.0 - smoothstep(r - 1.0, r + 1.5, d))
	var hall := 0.0
	if z < -40.0 and z > dz:
		hall = 1.0 - smoothstep(3.4, 6.4, absf(x))
	if p.distance_to(Vector2(0, mz)) < 45.0 or p.distance_to(Vector2(0, dz)) < 34.0:
		ridge *= 1.0 + _noise.get_noise_2d(x * 5.0, z * 5.0) * 0.5
		h = lerpf(maxf(h, 0.0) * 0.4 + ridge, 0.0, maxf(inside, hall))
	# sungai
	var rx := float(L["river_x"]) + sin(z * 0.045) * 2.2 * smoothstep(12.0, 30.0, absf(z - float(L["bridge_z"])))
	var rw := float(L["river_width"])
	var rd := absf(x - rx)
	if rd < rw * 0.7:
		h = lerpf(-1.3, -3.2, 1.0 - rd / (rw * 0.7))
	elif rd < rw * 1.7:
		h = lerpf(-1.3, clampf(h, -0.6, 9.0), smoothstep(0.0, 1.0, (rd - rw * 0.7) / rw))
	# tumpuan jembatan rata dengan jalan
	var bz := absf(z - float(L["bridge_z"]))
	if bz < 6.0 and rd < 18.0:
		h = lerpf(h, 0.04, smoothstep(5.4, 7.0, rd) * (1.0 - smoothstep(3.4, 6.0, bz)))
	# tepi dunia: bukit di barat, utara, timur
	# tebing air terjun di utara danau
	var ax := absf(x - LAKE.x)
	var cliff := smoothstep(-96.5, -99.5, z) * (1.0 - smoothstep(22.0, 40.0, ax))
	h = lerpf(h, 12.5 + _noise.get_noise_2d(x * 4.0, z * 4.0) * 2.5 * smoothstep(3.0, 9.0, ax), cliff)
	var m := maxf(maxf(x - 120.0, -z - 120.0), -x - 185.0)
	if m > 0.0 and rd > rw * 1.7:
		var f := clampf(m / 20.0, 0.0, 1.0)
		h = lerpf(h, 17.0 + _noise.get_noise_2d(x * 2.0, z * 2.0) * 7.0, f * f)
	# danau dan anak sungai menuju sungai besar
	var ld := p.distance_to(LAKE)
	if ld < LAKE_R * 1.6:
		h = minf(h, lerpf(-3.4, maxf(h, 0.0), smoothstep(LAKE_R * 0.7, LAKE_R * (1.45 if z > LAKE.y - 6.0 else 1.12), ld)))
	if x > LAKE.x and x < -58.0 and z < -78.0:
		var sd := minf(_seg_dist(p, STREAM[0], STREAM[1]), _seg_dist(p, STREAM[1], STREAM[2]))
		if sd < 9.0 and rd > rw * 0.7:
			h = minf(h, lerpf(-2.1, maxf(h, 0.0), smoothstep(1.4, 8.0, sd)))
	# laut di selatan, dengan satu pulau
	if z > 96.0:
		h = lerpf(h, -4.2, smoothstep(98.0, 119.0, z))
		var isd := p.distance_to(ISLE) + _noise.get_noise_2d(x * 2.5, z * 2.5) * 5.0
		if isd < ISLE_R + 12.0:
			var top := 0.42 + 7.5 * (1.0 - smoothstep(1.5, 13.0, p.distance_to(PEAK)))
			h = maxf(h, lerpf(top, -4.2, smoothstep(ISLE_R - 5.0, ISLE_R + 9.0, isd)))
	return h

func build() -> void:
	var w := N + 1
	# tiap baris dihitung di inti prosesor yang berbeda
	var rows: Array = []
	rows.resize(w)
	var job := WorkerThreadPool.add_group_task(func(iz: int):
		var r := PackedFloat32Array()
		r.resize(w * 2)
		for ix in w:
			var x := X0 + ix * cell
			var z := Z0 + iz * cell
			r[ix] = _calc(x, z)
			r[w + ix] = _road_dist(Vector2(x, z))
		_row_lock.lock()
		rows[iz] = r
		_row_lock.unlock(), w)
	WorkerThreadPool.wait_for_group_task_completion(job)
	for r in rows:
		hts.append_array(r.slice(0, w))
		_rdg.append_array(r.slice(w))
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var idx := PackedInt32Array()
	v.resize(w * w)
	n.resize(w * w)
	for iz in w:
		for ix in w:
			var i := iz * w + ix
			v[i] = Vector3(X0 + ix * cell, hts[i], Z0 + iz * cell)
			var l := hts[iz * w + maxi(ix - 1, 0)]
			var r := hts[iz * w + mini(ix + 1, N)]
			var u := hts[maxi(iz - 1, 0) * w + ix]
			var d := hts[mini(iz + 1, N) * w + ix]
			n[i] = Vector3(l - r, cell * 2.0, u - d).normalized()
	idx.resize(N * N * 6)
	var k := 0
	# mesh gambar dipotong 5x5 supaya bagian di luar layar tidak ikut digambar
	for iz in N:
		for ix in N:
			var a := iz * w + ix
			for q in [a, a + 1, a + w + 1, a, a + w + 1, a + w]:
				idx[k] = q
				k += 1
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var fn := FastNoiseLite.new()
	fn.seed = 5
	fn.frequency = 0.025
	fn.fractal_octaves = 4
	var img := fn.get_seamless_image(128, 128)
	img.generate_mipmaps()
	noise_tex = ImageTexture.create_from_image(img)
	if Boot.plain("medan"):
		mesh.surface_set_material(0, _plain_ground(mesh, arr))
	else:
		mat = Fx.add(ShaderMaterial.new())
		mat.shader = preload("res://shaders/terrain.gdshader")
		mat.set_shader_parameter("noise_tex", noise_tex)
		mat.set_shader_parameter("splat", _splat())
		mat.set_shader_parameter("world_size", SPAN)
		mat.set_shader_parameter("world_mid", MID)
		mesh.surface_set_material(0, mat)
	_chunks(mesh)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = mesh.create_trimesh_shape()
	body.add_child(cs)
	add_child(body)
	_water()

## Cadangan tanpa shader khusus: gambar tanah dilukis ke satu tekstur biasa
func _plain_ground(mesh: ArrayMesh, arr: Array) -> Material:
	var sp := _splat().get_image()
	var n := sp.get_width()
	var img := Image.create(n, n, false, Image.FORMAT_RGB8)
	for z in n:
		for x in n:
			var s := sp.get_pixel(x, z)
			var wx := x + X0 + 0.5
			var wz := z + Z0 + 0.5
			var c := Color(0.5, 0.7, 0.34).darkened(0.1 + _noise.get_noise_2d(wx * 6.0, wz * 6.0) * 0.25)
			c = c.lerp(Color(0.92, 0.84, 0.62), s.g)
			if slope(wx, wz) > 0.8:
				c = Color(0.58, 0.56, 0.54)
			c = c.lerp(Color(0.5, 0.38, 0.26), smoothstep(0.35, 0.65, s.b)).lerp(Color(0.72, 0.58, 0.4), smoothstep(0.35, 0.62, s.r))
			img.set_pixel(x, z, c)
	var uv := PackedVector2Array()
	for v in arr[Mesh.ARRAY_VERTEX]:
		uv.append((Vector2(v.x, v.z) - MID) / SPAN + Vector2(0.5, 0.5))
	arr[Mesh.ARRAY_TEX_UV] = uv
	mesh.clear_surfaces()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.roughness = 1.0
	return m

static func water_material(noise: Texture2D, sea: bool) -> Material:
	if Boot.plain("air"):
		var sm := StandardMaterial3D.new()
		sm.albedo_color = Color(0.22, 0.6, 0.72, 0.85)
		sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		sm.roughness = 0.2
		return sm
	var m := Fx.add(ShaderMaterial.new())
	m.shader = preload("res://shaders/water.gdshader")
	m.set_shader_parameter("noise_tex", noise)
	m.set_shader_parameter("flow", Vector2(0.15, -0.6) if sea else Vector2(0.0, 1.4))
	m.set_shader_parameter("is_sea", 1.0 if sea else 0.0)
	return m

func _splat() -> ImageTexture:
	var s := int(SPAN)
	var img := Image.create(s, s, false, Image.FORMAT_RGB8)
	img.fill(Color(0, 0, 0))
	# jalan: hanya piksel di sekitar tiap ruas
	for r in roads:
		var a: Vector2 = r[0]
		var b: Vector2 = r[1]
		var pad := float(r[2]) + 2.0
		for z in range(int(minf(a.y, b.y) - pad), int(maxf(a.y, b.y) + pad) + 1):
			for x in range(int(minf(a.x, b.x) - pad), int(maxf(a.x, b.x) + pad) + 1):
				var d := _seg_dist(Vector2(x + 0.5, z + 0.5), a, b) - float(r[2])
				if d < 1.0:
					_put(img, x, z, 0, 1.0 - smoothstep(-1.0, 1.0, d))
	for q in [[-10, 10, 10.0], [62, 67, 5.0], [84, 55, 5.0], [52, 58, 3.5], [14, -12, 5.0], [-32, 0, 4.5], [50, 41, 4.0]]:
		for z in range(-12, 13):
			for x in range(-12, 13):
				_put(img, int(q[0]) + x, int(q[1]) + z, 0, 1.0 - smoothstep(float(q[2]) - 1.5, float(q[2]) + 1.0, Vector2(x, z).length()))
	var L: Dictionary = Content.LAYOUT
	for z in range(int(Z0), 100):
		for x in range(-80, -40):
			_put(img, x, z, 1, 1.0 - smoothstep(-0.55, 0.0, ground_y(x + 0.5, z + 0.5)))
	for z in range(-106, -64):
		for x in range(-178, -80):
			_put(img, x, z, 1, 1.0 - smoothstep(-0.6, -0.1, ground_y(x + 0.5, z + 0.5)))
	for z in range(92, int(Z0 + SPAN)):
		for x in range(int(X0), int(X0 + SPAN)):
			var isl := smoothstep(ISLE_R - 9.0, ISLE_R - 5.0, Vector2(x, z).distance_to(ISLE) + sin(x * 0.4 + z * 0.3) * 1.3)
			_put(img, x, z, 1, smoothstep(94.0, 99.0, z + sin(x * 0.13) * 1.6) * isl)
	for q in [[L["mine"], float(L["mine_r"]) + 1.0], [L["deep"], float(L["deep_r"]) + 1.0]]:
		for z in range(-24, 25):
			for x in range(-24, 25):
				_put(img, int(q[0][0]) + x, int(q[0][1]) + z, 2, (1.0 - smoothstep(q[1] - 2.0, q[1], Vector2(x, z).length())) * 0.8)
	for f in Content.FIELDS:
		var hw := int(float(f[2]) * 0.85 + 1.2)
		var hh := int(float(f[3]) * 0.85 + 1.2)
		for z in range(-hh, hh + 1):
			for x in range(-hw, hw + 1):
				_put(img, int(f[0]) + x, int(f[1]) + z, 2, 0.62)
	return ImageTexture.create_from_image(img)

func _put(img: Image, x: int, z: int, ch: int, v: float) -> void:
	var px := x - int(X0)
	var pz := z - int(Z0)
	if v <= 0.0 or px < 0 or pz < 0 or px >= img.get_width() or pz >= img.get_height():
		return
	var c := img.get_pixel(px, pz)
	c[ch] = maxf(c[ch], v)
	img.set_pixel(px, pz, c)

## Potong mesh besar jadi petak-petak dengan bahan yang sama
func _chunks(mesh: ArrayMesh) -> void:
	var src := mesh.surface_get_arrays(0)
	var mt := mesh.surface_get_material(0)
	var w := N + 1
	var q := N / 5
	var has_uv: bool = src[Mesh.ARRAY_TEX_UV] != null
	for cz in 5:
		for cx in 5:
			var v := PackedVector3Array()
			var n := PackedVector3Array()
			var uv := PackedVector2Array()
			var id := PackedInt32Array()
			for iz in q + 1:
				var a := (cz * q + iz) * w + cx * q
				v.append_array((src[Mesh.ARRAY_VERTEX] as PackedVector3Array).slice(a, a + q + 1))
				n.append_array((src[Mesh.ARRAY_NORMAL] as PackedVector3Array).slice(a, a + q + 1))
				if has_uv:
					uv.append_array((src[Mesh.ARRAY_TEX_UV] as PackedVector2Array).slice(a, a + q + 1))
			for iz in q:
				for ix in q:
					var a := iz * (q + 1) + ix
					id.append_array(PackedInt32Array([a, a + 1, a + q + 2, a, a + q + 2, a + q + 1]))
			var arr := []
			arr.resize(Mesh.ARRAY_MAX)
			arr[Mesh.ARRAY_VERTEX] = v
			arr[Mesh.ARRAY_NORMAL] = n
			if has_uv:
				arr[Mesh.ARRAY_TEX_UV] = uv
			arr[Mesh.ARRAY_INDEX] = id
			var m := ArrayMesh.new()
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			m.surface_set_material(0, mt)
			var mi := MeshInstance3D.new()
			mi.mesh = m
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mi)

func _water() -> void:
	var L: Dictionary = Content.LAYOUT
	var rx := float(L["river_x"])
	var river := water_material(noise_tex, false)
	_sheet(_steps(rx - 12.0, rx + 12.0, 12), _steps(Z0, 100.0, 96), river)
	_sheet(_steps(LAKE.x - 20.0, rx - 6.0, 44), _steps(-108.0, -64.0, 22), river)
	var zs := _steps(99.0, 212.0, 50)
	for i in range(1, 11):
		zs.append(212.0 + i * i * 2.0)
	_sheet(_steps(X0 - 90.0, X0 + SPAN + 90.0, 120), zs, water_material(noise_tex, true))
	_waterfall()

func _steps(a: float, b: float, n: int) -> Array:
	var out: Array = []
	for i in n + 1:
		out.append(lerpf(a, b, float(i) / n))
	return out

func _sheet(xs: Array, zs: Array, m: Material) -> void:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var id := PackedInt32Array()
	for z in zs:
		for x in xs:
			var gy := ground_y(x, z) if x > X0 and x < X0 + SPAN and z < Z0 + SPAN else -4.0
			c.append(Color(clampf(1.0 - (WATER_Y - gy) / 1.5, 0.0, 1.0), 0, 0))
			n.append(Vector3.UP)
			v.append(Vector3(x, WATER_Y, z))
	var w := xs.size()
	for iz in zs.size() - 1:
		for ix in w - 1:
			var a := iz * w + ix
			# lewati petak yang seluruhnya di bawah tanah
			if c[a].r + c[a + 1].r + c[a + w].r + c[a + w + 1].r > 3.99 and ground_y(v[a].x, v[a].z) > 0.4:
				continue
			id.append_array(PackedInt32Array([a, a + 1, a + w + 1, a, a + w + 1, a + w]))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_INDEX] = id
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

var falls: Array = []          # bahan air terjun, digeser tiap frame oleh dunia

func _waterfall() -> void:
	# dua lapis tirai air dengan tekstur yang bergeser turun; tanpa shader khusus
	var soft := noise_tex.get_image()
	for layer in 2:
		var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
		for y in 64:
			for x in 64:
				var n := soft.get_pixel((x * 2 + layer * 40) % 128, int(y * 0.5) + layer * 30).r
				var a := smoothstep(0.32, 0.62, n)
				img.set_pixel(x, y, Color(0.72, 0.9, 0.98).lerp(Color.WHITE, a) * Color(1, 1, 1, lerpf(0.72 if layer == 0 else 0.0, 0.95, a)))
		img.generate_mipmaps()
		var m := StandardMaterial3D.new()
		m.albedo_texture = ImageTexture.create_from_image(img)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.uv1_scale = Vector3(1.4 + layer * 0.6, 1.6 + layer * 0.5, 1)
		falls.append(m)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var prof := [[12.75, -104.0], [12.7, -99.6], [11.9, -98.3], [9.0, -97.2], [4.0, -96.3], [-1.3, -95.7]]
		var hw := 3.1 - layer * 0.7
		for i in prof.size():
			for s in 9:
				var u := s / 8.0
				var bulge := sin(u * PI) * (0.35 + layer * 0.3)
				st.set_normal(Vector3.BACK)
				st.set_uv(Vector2(u, i * 0.4))
				st.add_vertex(Vector3(LAKE.x + (u - 0.5) * 2.0 * hw * (0.8 + i * 0.05), prof[i][0] + layer * 0.06, prof[i][1] + bulge + layer * 0.12))
		for i in prof.size() - 1:
			for s in 8:
				var a := i * 9 + s
				for q in [a, a + 1, a + 10, a, a + 10, a + 9]:
					st.add_index(q)
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 150.0
		add_child(mi)

func ground_y(x: float, z: float) -> float:
	if z < -400.0:
		return 0.0      # di dalam ruangan
	return _sample(hts, x, z)

func _sample(g: PackedFloat32Array, x: float, z: float) -> float:
	var fx := clampf((x - X0) / cell, 0.0, N - 0.001)
	var fz := clampf((z - Z0) / cell, 0.0, N - 0.001)
	var ix := int(fx)
	var iz := int(fz)
	var u := fx - ix
	var t := fz - iz
	var w := N + 1
	var a := g[iz * w + ix]
	var c := g[(iz + 1) * w + ix + 1]
	if u > t:
		var b := g[iz * w + ix + 1]
		return a + (b - a) * u + (c - b) * t
	var d := g[(iz + 1) * w + ix]
	return a + (c - d) * u + (d - a) * t

## Tinggi pijakan termasuk jembatan & dermaga
func floor_y(x: float, z: float) -> float:
	var y := ground_y(x, z)
	for p in platforms:
		if p["open"] and (p["rect"] as Rect2).has_point(Vector2(x, z)):
			y = maxf(y, p["y"])
	return y

func is_water(x: float, z: float) -> bool:
	return floor_y(x, z) < WATER_Y + 0.12

func slope(x: float, z: float) -> float:
	return maxf(absf(ground_y(x + 1.0, z) - ground_y(x - 1.0, z)), absf(ground_y(x, z + 1.0) - ground_y(x, z - 1.0))) * 0.5
