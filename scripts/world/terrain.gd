class_name Terrain
extends Node3D
## Medan: tinggi tanah dihitung sekali ke grid, lalu dipakai mesh, tabrakan, dan penempatan benda.

const N := 160
const WATER_Y := -1.1
var half := 140.0
var cell := 1.75
var hts := PackedFloat32Array()
var roads: Array = []          # [a, b, lebar]
var platforms: Array = []      # {rect: Rect2, y: float, open: bool}
var noise_tex: ImageTexture
var mat: ShaderMaterial
var _noise := FastNoiseLite.new()
var _spots: Array = []         # rumah & tempat berdiri warga, selalu rata di dunia mana pun

func _init() -> void:
	var L: Dictionary = Content.LAYOUT
	half = float(L["world_half"])
	cell = half * 2.0 / N
	var v := Vector2(-10, 10)
	var br := float(L["bridge_z"])
	roads = [
		[v, Vector2(62, 65), 2.6], [v, Vector2(-60, br), 2.6], [Vector2(-60, br), Vector2(-86, 17), 2.0], [Vector2(-86, 17), Vector2(-94, -26), 1.8],
		[v, Vector2(0, -44), 2.6], [Vector2(0, -44), Vector2(0, -114), 2.4], [v, Vector2(-8, 90), 2.4], [Vector2(-8, 90), Vector2(18, 102), 2.2],
		[Vector2(18, 100), Vector2(72, 97), 2.0], [Vector2(-9, 60), Vector2(-34, 71), 1.7], [Vector2(-4, 2), Vector2(14, -12), 2.2], [v, Vector2(-32, 0), 2.2],
		[Vector2(-30, 10), Vector2(-42, 27), 1.7], [Vector2(-9, 46), Vector2(-24, 46), 1.6], [Vector2(-2, -34), Vector2(-15, -38), 1.6], [Vector2(14, -12), Vector2(32, -17), 1.7],
		[Vector2(62, 65), Vector2(84, 54), 2.0], [Vector2(40, 46), Vector2(50, 39), 1.6], [Vector2(50, 39), Vector2(56, 18), 1.6], [Vector2(20, 31), Vector2(22, 24), 1.5],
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
			[14.0, -20.0, 24.0], [30.0, -24.0, 18.0], [-14.0, -42.0, 18.0], [-90.0, 20.0, 20.0], [-94.0, -34.0, 17.0], [4.0, 92.0, 22.0], [72.0, 98.0, 16.0]]:
		h = _flat(h, p.distance_to(Vector2(c[0], c[1])), c[2])
	for sp in _spots:
		if absf(sp.x - x) < 10.0 and absf(sp.y - z) < 10.0:
			h = _flat(h, p.distance_to(sp), 10.0)
	var rd0 := road_dist(p)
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
	var m := maxf(absf(x), -z)
	if m > half - 20.0 and rd > rw * 1.7:
		var f := clampf((m - (half - 20.0)) / 20.0, 0.0, 1.0)
		h = lerpf(h, 17.0 + _noise.get_noise_2d(x * 2.0, z * 2.0) * 7.0, f * f)
	# laut di selatan
	if z > 96.0:
		h = lerpf(h, -4.2, smoothstep(98.0, 119.0, z))
	return h

func build() -> void:
	var w := N + 1
	hts.resize(w * w)
	for iz in w:
		for ix in w:
			hts[iz * w + ix] = _calc(-half + ix * cell, -half + iz * cell)
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var idx := PackedInt32Array()
	v.resize(w * w)
	n.resize(w * w)
	for iz in w:
		for ix in w:
			var i := iz * w + ix
			v[i] = Vector3(-half + ix * cell, hts[i], -half + iz * cell)
			var l := hts[iz * w + maxi(ix - 1, 0)]
			var r := hts[iz * w + mini(ix + 1, N)]
			var u := hts[maxi(iz - 1, 0) * w + ix]
			var d := hts[mini(iz + 1, N) * w + ix]
			n[i] = Vector3(l - r, cell * 2.0, u - d).normalized()
	idx.resize(N * N * 6)
	var k := 0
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
		mat.set_shader_parameter("world_size", half * 2.0)
		mesh.surface_set_material(0, mat)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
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
			var wx := x - half + 0.5
			var wz := z - half + 0.5
			var c := Color(0.5, 0.7, 0.34).darkened(0.1 + _noise.get_noise_2d(wx * 6.0, wz * 6.0) * 0.25)
			c = c.lerp(Color(0.92, 0.84, 0.62), s.g)
			if slope(wx, wz) > 0.8:
				c = Color(0.58, 0.56, 0.54)
			c = c.lerp(Color(0.5, 0.38, 0.26), smoothstep(0.35, 0.65, s.b)).lerp(Color(0.72, 0.58, 0.4), smoothstep(0.35, 0.62, s.r))
			img.set_pixel(x, z, c)
	var uv := PackedVector2Array()
	for v in arr[Mesh.ARRAY_VERTEX]:
		uv.append(Vector2(v.x, v.z) / (half * 2.0) + Vector2(0.5, 0.5))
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
	var s := int(half * 2.0)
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
	for z in range(-int(half), int(half)):
		for x in range(-80, -40):
			_put(img, x, z, 1, 1.0 - smoothstep(-0.55, 0.0, ground_y(x + 0.5, z + 0.5)))
	for z in range(92, int(half)):
		for x in range(-int(half), int(half)):
			_put(img, x, z, 1, smoothstep(94.0, 99.0, z + sin(x * 0.13) * 1.6))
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
	var px := x + int(half)
	var pz := z + int(half)
	if v <= 0.0 or px < 0 or pz < 0 or px >= img.get_width() or pz >= img.get_height():
		return
	var c := img.get_pixel(px, pz)
	c[ch] = maxf(c[ch], v)
	img.set_pixel(px, pz, c)

func _water() -> void:
	var L: Dictionary = Content.LAYOUT
	for sea in [false, true]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var x0 := -half - 80.0 if sea else float(L["river_x"]) - 12.0
		var x1 := half + 80.0 if sea else float(L["river_x"]) + 12.0
		var z0 := 99.0 if sea else -half
		var z1 := half + 170.0 if sea else 100.0
		var nx := 60 if sea else 12
		var nz := 34 if sea else 100
		for iz in nz + 1:
			for ix in nx + 1:
				var u := float(iz) / nz
				if sea:
					u = u * u
				var p := Vector3(lerpf(x0, x1, float(ix) / nx), WATER_Y, lerpf(z0, z1, u))
				var gy := ground_y(p.x, p.z) if absf(p.x) < half and p.z < half else -4.0
				st.set_color(Color(clampf(1.0 - (WATER_Y - gy) / 1.5, 0.0, 1.0), 0, 0))
				st.set_normal(Vector3.UP)
				st.add_vertex(p)
		for iz in nz:
			for ix in nx:
				var a := iz * (nx + 1) + ix
				for q in [a, a + 1, a + nx + 2, a, a + nx + 2, a + nx + 1]:
					st.add_index(q)
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = water_material(noise_tex, sea)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)

func ground_y(x: float, z: float) -> float:
	var fx := clampf((x + half) / cell, 0.0, N - 0.001)
	var fz := clampf((z + half) / cell, 0.0, N - 0.001)
	var ix := int(fx)
	var iz := int(fz)
	var u := fx - ix
	var t := fz - iz
	var w := N + 1
	var a := hts[iz * w + ix]
	var c := hts[(iz + 1) * w + ix + 1]
	if u > t:
		var b := hts[iz * w + ix + 1]
		return a + (b - a) * u + (c - b) * t
	var d := hts[(iz + 1) * w + ix]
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
