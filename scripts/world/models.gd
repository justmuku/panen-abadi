class_name Models
extends RefCounted
## Pustaka model: pohon, batu, tanaman, barang, alat, hewan, dan properti desa.
## Semua mesh dibuat sekali lalu disimpan di cache.

static var _cache := {}
static var _mat: Material
static var _mat_char: Material

const WOOD := Color(0.5, 0.34, 0.2)
const WOOD_D := Color(0.36, 0.24, 0.15)
const WOOD_L := Color(0.68, 0.5, 0.31)
const STONE := Color(0.58, 0.57, 0.56)
const LEAF_C := Color(0.42, 0.62, 0.3)
const GREEN := Color(0.33, 0.58, 0.24)

static func mat() -> Material:
	if _mat == null:
		_mat = _make_mat(1.0)
	return _mat

static func mat_char() -> Material:
	if _mat_char == null:
		_mat_char = _make_mat(0.0)
	return _mat_char

static func _make_mat(snow: float) -> Material:
	if Boot.plain("bahan"):
		var sm := StandardMaterial3D.new()
		sm.vertex_color_use_as_albedo = true
		sm.vertex_color_is_srgb = true
		sm.roughness = 0.9
		return sm
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/world.gdshader")
	m.set_shader_parameter("snow_mul", snow)
	return Fx.add(m)

static func cached(key: String, fn: Callable) -> ArrayMesh:
	if not _cache.has(key):
		_cache[key] = fn.call()
	return _cache[key]

static func node(mesh: Mesh, pos: Vector3 = Vector3.ZERO, yaw: float = 0.0, sc: float = 1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.rotation.y = yaw
	mi.scale = Vector3.ONE * sc
	return mi

# ===========================================================================
# Pohon & tumbuhan
# ===========================================================================
static func tree(variant: int) -> ArrayMesh:
	return cached("tree%d" % variant, _tree.bind(variant))

static func _foliage(k: MeshKit, p: Vector3, r: float, c: Color, sw: float = 0.6) -> void:
	k.sway = sw
	k.ball(p, Vector3(r, r * 0.84, r), k.vary(c, 0.04), 6, 9, 0.13, 0.42)
	k.sway = 0.0

static func _tree(v: int) -> ArrayMesh:
	var k := MeshKit.new(40 + v)
	match v:
		0, 1: # rindang
			var lean := 0.18 if v == 0 else -0.25
			k.tube([[Vector3(0, -0.3, 0), 0.4, 0.4, WOOD_D], [Vector3(0, 0.35, 0), 0.25, 0.25, WOOD],
				[Vector3(lean, 1.5, 0.05), 0.18, 0.18, WOOD], [Vector3(lean * 1.5, 2.7, 0.0), 0.12, 0.12, WOOD]], 8)
			k.rod(Vector3(lean, 1.4, 0), Vector3(0.95, 2.4, 0.3), 0.1, 0.05, WOOD)
			k.rod(Vector3(lean, 1.6, 0), Vector3(-0.85, 2.5, -0.3), 0.1, 0.05, WOOD)
			k.kind = MeshKit.LEAF
			_foliage(k, Vector3(lean * 1.5, 3.5, 0), 1.25, LEAF_C)
			_foliage(k, Vector3(1.05, 2.8, 0.35), 0.92, LEAF_C.darkened(0.08))
			_foliage(k, Vector3(-0.95, 2.85, -0.35), 0.98, LEAF_C.darkened(0.04))
			_foliage(k, Vector3(0.1, 2.75, -1.0), 0.85, LEAF_C.darkened(0.12))
			_foliage(k, Vector3(-0.15, 2.7, 1.0), 0.85, LEAF_C)
			if v == 1:
				_foliage(k, Vector3(-0.4, 4.35, 0.1), 0.82, LEAF_C.lightened(0.08))
		2: # cemara
			k.cyl(Vector3(0, -0.3, 0), 0.24, 0.12, 1.7, WOOD_D, 7)
			var y := 0.9
			for i in 5:
				var r := 1.45 - i * 0.26
				var c := Color(0.2, 0.42, 0.27).lightened(i * 0.03)
				k.sway = 0.25 + i * 0.1
				k.tube([[Vector3(0, y, 0), r * 0.25, r * 0.25, c.darkened(0.35)], [Vector3(0, y - 0.12, 0), r, r, c.darkened(0.12)],
					[Vector3(0, y + 0.55, 0), r * 0.48, r * 0.48, c], [Vector3(0, y + 1.15, 0), 0.04, 0.04, c.lightened(0.08)]], 10, false, false)
				y += 0.72
			k.sway = 0.0
		3: # ramping berbatang terang
			k.tube([[Vector3(0, -0.3, 0), 0.2, 0.2, Color(0.72, 0.69, 0.62)], [Vector3(0.05, 1.6, 0), 0.13, 0.13, Color(0.85, 0.82, 0.74)],
				[Vector3(-0.05, 3.6, 0), 0.06, 0.06, Color(0.8, 0.77, 0.7)]], 7)
			for i in 5:
				k.box(Vector3(0.09, 0.5 + i * 0.42, 0.1), Vector3(0.12, 0.05, 0.08), Color(0.32, 0.28, 0.25))
			k.kind = MeshKit.LEAF
			for i in 5:
				var a := i * 2.4
				_foliage(k, Vector3(cos(a) * 0.45, 2.3 + i * 0.52, sin(a) * 0.45), 0.86 - i * 0.07, LEAF_C.lightened(0.1), 0.8)
		4: # kelapa
			var tr := []
			for i in 7:
				var t := i / 6.0
				tr.append([Vector3(t * t * 1.3, -0.3 + t * 5.0, 0), 0.24 - t * 0.1, 0.24 - t * 0.1, Color(0.56, 0.44, 0.32).darkened(0.12 if i % 2 == 0 else 0.0)])
			k.tube(tr, 8)
			var topv := Vector3(1.3, 4.75, 0)
			for i in 10:
				var a := TAU * i / 10.0
				k.blade(topv, Vector3(cos(a), 0.42 + 0.2 * (i % 2), sin(a)), 2.1, 0.27, 1.45, Color(0.35, 0.58, 0.26), 5, 1.0)
			for i in 4:
				k.ball(topv + Vector3(cos(i * 1.6) * 0.22, -0.18, sin(i * 1.6) * 0.22), Vector3.ONE * 0.16, Color(0.45, 0.5, 0.22), 5, 7)
		5: # pisang
			k.tube([[Vector3(0, -0.2, 0), 0.2, 0.2, Color(0.52, 0.55, 0.3)], [Vector3(0, 1.7, 0), 0.12, 0.12, Color(0.56, 0.62, 0.33)]], 8)
			for i in 7:
				var a := TAU * i / 7.0
				k.blade(Vector3(0, 1.65, 0), Vector3(cos(a), 0.95, sin(a)), 1.75, 0.3, 1.0, Color(0.38, 0.64, 0.27), 4, 0.8)
			for i in 9:
				var a := i * 0.75
				k.rod(Vector3(0.28 + cos(a) * 0.12, 1.35 - i * 0.035, sin(a) * 0.12), Vector3(0.32 + cos(a) * 0.22, 1.5 - i * 0.035, sin(a) * 0.22), 0.045, 0.03, Color(0.92, 0.8, 0.28), 5)
		7: # pinus tinggi
			k.tube([[Vector3(0, -0.3, 0), 0.34, 0.34, Color(0.42, 0.29, 0.21)], [Vector3(0.03, 2.4, 0), 0.2, 0.2, Color(0.5, 0.34, 0.24)], [Vector3(0, 5.6, 0), 0.07, 0.07, Color(0.54, 0.37, 0.26)]], 8)
			for i in 3:
				var a := i * 2.2
				k.rod(Vector3(0, 1.9 + i * 0.35, 0), Vector3(cos(a) * 0.6, 2.1 + i * 0.35, sin(a) * 0.6), 0.045, 0.02, WOOD_D, 4)
			for i in 4:
				var y := 2.9 + i * 0.95
				var r := 1.5 - i * 0.32
				var c := Color(0.17, 0.4, 0.3).lightened(i * 0.035)
				k.sway = 0.2 + i * 0.12
				k.tube([[Vector3(0, y, 0), r * 0.3, r * 0.3, c.darkened(0.4)], [Vector3(0, y - 0.22, 0), r, r, c.darkened(0.14)], [Vector3(0, y + 0.5, 0), r * 0.52, r * 0.52, c], [Vector3(0, y + 1.35, 0), 0.04, 0.04, c.lightened(0.1)]], 9, false, false)
			k.sway = 0.0
		6: # pohon buah
			k.tube([[Vector3(0, -0.3, 0), 0.35, 0.35, WOOD_D], [Vector3(0, 0.9, 0), 0.2, 0.2, WOOD], [Vector3(0, 1.9, 0), 0.15, 0.15, WOOD]], 8)
			k.kind = MeshKit.LEAF
			_foliage(k, Vector3(0, 2.75, 0), 1.35, LEAF_C)
			for i in 5:
				var a := TAU * i / 5.0
				_foliage(k, Vector3(cos(a) * 0.95, 2.35, sin(a) * 0.95), 0.8, LEAF_C.darkened(0.06))
	return k.commit(mat())

static func fruit_set(col: Color) -> ArrayMesh:
	return cached("fruit" + col.to_html(), func():
		var k := MeshKit.new(5)
		for i in 16:
			var a := i * 2.4
			var y := 1.75 + (i % 5) * 0.33
			var r := 1.55 if y < 2.7 else 1.3
			k.ball(Vector3(cos(a) * r, y, sin(a) * r), Vector3.ONE * 0.13, col, 5, 7)
		return k.commit(mat()))

static func stump() -> ArrayMesh:
	return cached("stump", func():
		var k := MeshKit.new(3)
		k.tube([[Vector3(0, -0.2, 0), 0.4, 0.4, WOOD_D], [Vector3(0, 0.32, 0), 0.25, 0.25, WOOD]], 9, false, false)
		k.cyl(Vector3(0, 0.31, 0), 0.25, 0.24, 0.02, Color(0.8, 0.65, 0.43), 9)
		k.cyl(Vector3(0, 0.325, 0), 0.13, 0.13, 0.012, Color(0.68, 0.5, 0.31), 9)
		return k.commit(mat()))

static func bush(v: int) -> ArrayMesh:
	return cached("bush%d" % v, func():
		var k := MeshKit.new(70 + v)
		k.kind = MeshKit.LEAF
		for i in 4:
			var a := i * 1.7 + v
			_foliage(k, Vector3(cos(a) * 0.35, 0.3 + 0.1 * (i % 2), sin(a) * 0.35), 0.42 + 0.06 * (i % 3), LEAF_C.darkened(0.05 * i), 0.3)
		k.kind = MeshKit.PLAIN
		if v % 2 == 1:
			for i in 8:
				var a := i * 2.4
				k.ball(Vector3(cos(a) * 0.62, 0.35 + 0.05 * (i % 4), sin(a) * 0.62), Vector3.ONE * 0.06, Color(0.95, 0.55, 0.65), 4, 5)
		return k.commit(mat()))

static func grass_tuft() -> ArrayMesh:
	return cached("grass", func():
		var k := MeshKit.new(12)
		k.kind = MeshKit.LEAF
		for i in 5:
			var a := i * 1.31
			var d := Vector3(cos(a), 0, sin(a))
			var b := d * 0.07
			var side := d.cross(Vector3.UP) * 0.035
			var t := b + d * (0.09 + 0.04 * (i % 3)) + Vector3(0, 0.26 + 0.07 * (i % 3), 0)
			for flip in [1.0, -1.0]:
				var p := [b - side * flip, b + side * flip, t]
				var sw := [0.0, 0.0, 0.6]
				for j in [0, 2, 1]:
					k._v(p[j], Vector3.UP, Color(0.36, 0.52, 0.24) if j < 2 else Color(0.55, 0.7, 0.36), sw[j], 0, 0, 0.0)
		return k.commit(mat()))

static func wild_flower(col: Color) -> ArrayMesh:
	return cached("wf" + col.to_html(), func():
		var k := MeshKit.new(13)
		for i in 3:
			var a := i * 2.1
			var p := Vector3(cos(a) * 0.14, 0, sin(a) * 0.14)
			var h := 0.24 + 0.06 * i
			k.sway = 0.4
			k.rod(p, p + Vector3(0, h, 0), 0.012, 0.01, GREEN, 3)
			_flower_head(k, p + Vector3(0, h, 0), 0.085, col, Color(1, 0.85, 0.35), 5)
		return k.commit(mat()))

static func _flower_head(k: MeshKit, p: Vector3, r: float, col: Color, core: Color, petals: int) -> void:
	for i in petals:
		var a := TAU * i / petals
		k.ball(p + Vector3(cos(a) * r * 0.75, 0, sin(a) * r * 0.75), Vector3(r * 0.52, r * 0.24, r * 0.52), k.vary(col, 0.03), 4, 6)
	k.ball(p + Vector3(0, r * 0.14, 0), Vector3(r * 0.42, r * 0.32, r * 0.42), core, 4, 6)

# ===========================================================================
# Batu & kristal
# ===========================================================================
static func rock(zone: String, v: int) -> ArrayMesh:
	return cached("rock%s%d" % [zone, v], func():
		var k := MeshKit.new(100 + v * 7)
		var c := Color(0.6, 0.58, 0.55)
		if zone == "shallow":
			c = Color(0.55, 0.49, 0.45)
		elif zone == "deep":
			c = Color(0.41, 0.39, 0.48)
		k.ball(Vector3(0, 0.36, 0), Vector3(0.72, 0.56, 0.62), c, 5, 8, 0.17, 0.25, true)
		k.ball(Vector3(0.52, 0.16, 0.28), Vector3(0.34, 0.27, 0.3), c.darkened(0.08), 4, 6, 0.16, 0.2, true)
		if zone == "shallow":
			for i in 5:
				var a := i * 1.4 + v
				k.ball(Vector3(cos(a) * 0.55, 0.42 + 0.09 * (i % 3), sin(a) * 0.47), Vector3.ONE * 0.11, Color(0.85, 0.53, 0.32), 4, 5, 0.2, 0.0, true)
		elif zone == "deep":
			for i in 5:
				var a := i * 1.3 + v
				var d := Vector3(cos(a) * 0.5, 1.0, sin(a) * 0.5)
				_crystal(k, Vector3(cos(a) * 0.36, 0.5, sin(a) * 0.32), d, 0.36 + 0.1 * (i % 3), Color(0.4, 0.85, 0.95) if (i + v) % 3 else Color(0.95, 0.78, 0.3))
		return k.commit(mat()))

static func _crystal(k: MeshKit, p: Vector3, d: Vector3, l: float, col: Color) -> void:
	var keep := k.kind
	k.kind = MeshKit.GLOW
	d = d.normalized()
	k.tube([[p, l * 0.17, l * 0.17, col.darkened(0.25)], [p + d * l * 0.7, l * 0.19, l * 0.19, col], [p + d * l, 0.004, 0.004, col.lightened(0.4)]], 5)
	k.kind = keep

# ===========================================================================
# Tanaman kebun: 4 tahap (0 tunas .. 3 siap panen)
# ===========================================================================
const CROP_MODEL := {
	"kentang": "root", "wortel": "root", "bit": "root", "bawang": "root", "kubis": "leafy", "kubis_dingin": "leafy", "pakcoy": "leafy",
	"stroberi": "low", "marigold": "flower", "mawar": "flower", "aster": "flower", "crocus": "flower", "tomat": "vine", "paprika": "vine",
	"anggur": "vine", "kacang": "vine", "jagung": "corn", "semangka": "melon", "labu": "melon", "padi": "rice", "padi_abadi": "rice", "kopi": "shrub", "nanas": "pine",
}

static func crop(cid: String, stage: int, dead: bool = false) -> ArrayMesh:
	return cached("crop_%s_%d_%s" % [cid, stage, dead], _crop.bind(cid, stage, dead))

static func _crop(cid: String, stage: int, dead: bool) -> ArrayMesh:
	var k := MeshKit.new(hash(cid) % 1000 + stage)
	var c: Color = Content.item_color(cid)
	var g := GREEN
	if dead:
		g = Color(0.45, 0.36, 0.24)
		c = Color(0.38, 0.3, 0.22)
	var model: String = CROP_MODEL.get(cid, "root")
	var s := [0.32, 0.56, 0.82, 1.0][stage] as float
	if stage == 0 and model != "rice":
		for p in [Vector3(-0.32, 0, -0.28), Vector3(0.3, 0, 0.3), Vector3(0.28, 0, -0.32), Vector3(-0.3, 0, 0.3)]:
			for a in [0.4, 3.5]:
				k.blade(p, Vector3(cos(a), 1.4, sin(a)), 0.2, 0.05, 0.05, g.lightened(0.15), 2, 0.3)
		return k.commit(mat())
	var ready := stage == 3
	match model:
		"root":
			for p in [Vector3(-0.32, 0, -0.32), Vector3(0.32, 0, 0.32), Vector3(0.32, 0, -0.32), Vector3(-0.32, 0, 0.32)]:
				for i in 6:
					var a: float = i * 1.05 + p.x
					k.blade(p, Vector3(cos(a), 1.7, sin(a)), 0.52 * s, 0.07 * s, 0.13, k.vary(g, 0.05), 3, 0.5)
				if ready:
					k.ball(p + Vector3(0, 0.05, 0), Vector3(0.12, 0.12, 0.12), c, 5, 8)
					if cid == "kentang":
						_flower_head(k, p + Vector3(0, 0.48, 0), 0.07, Color(0.95, 0.9, 1), Color(1, 0.85, 0.3), 5)
		"leafy":
			for p in [Vector3(-0.32, 0, -0.32), Vector3(0.32, 0, 0.32), Vector3(0.32, 0, -0.32), Vector3(-0.32, 0, 0.32)]:
				for i in 8:
					var a := i * 0.785
					k.blade(p, Vector3(cos(a), 0.7 if cid != "pakcoy" else 1.8, sin(a)), 0.4 * s, 0.14 * s, 0.05, k.vary(c.lerp(g, 0.45), 0.04), 3, 0.15)
				if stage >= 2:
					k.ball(p + Vector3(0, 0.13 * s, 0), Vector3(0.18, 0.16, 0.18) * s, c.lightened(0.12), 6, 8, 0.05, 0.3)
		"low":
			for i in 14:
				var a := i * 2.4
				var r := 0.12 + 0.028 * i
				k.blade(Vector3(cos(a) * r, 0, sin(a) * r), Vector3(cos(a), 1.2, sin(a)), 0.32 * s, 0.11 * s, 0.1, k.vary(g, 0.05), 2, 0.3)
			if ready:
				for i in 9:
					var a := i * 2.4 + 0.5
					var p := Vector3(cos(a) * (0.25 + 0.035 * i), 0.14, sin(a) * (0.25 + 0.035 * i))
					k.tube([[p + Vector3(0, -0.09, 0), 0.012, 0.012, c.darkened(0.1)], [p, 0.068, 0.068, c], [p + Vector3(0, 0.045, 0), 0.04, 0.04, c]], 7)
		"flower":
			for p in [Vector3(-0.32, 0, -0.32), Vector3(0.32, 0, 0.32), Vector3(0.32, 0, -0.32), Vector3(-0.32, 0, 0.32), Vector3(0, 0, 0)]:
				var h := 0.58 * s
				k.sway = 0.5
				k.rod(p, p + Vector3(0, h, 0), 0.018, 0.014, g, 4)
				for i in 3:
					k.blade(p + Vector3(0, h * 0.25 * i, 0), Vector3(cos(i * 2.2), 0.9, sin(i * 2.2)), 0.22 * s, 0.05, 0.05, g, 2, 0.3)
				if ready:
					_flower_head(k, p + Vector3(0, h, 0), 0.16, c, Color(1, 0.88, 0.4), 8 if cid != "crocus" else 6)
				elif stage == 2:
					k.ball(p + Vector3(0, h, 0), Vector3(0.05, 0.08, 0.05), c.lerp(g, 0.4), 5, 6)
		"vine":
			for x in [-0.36, 0.36]:
				k.rod(Vector3(x, 0, 0), Vector3(x, 1.1, 0), 0.03, 0.025, WOOD_L, 5)
			for y in [0.45, 0.95]:
				k.rod(Vector3(-0.42, y, 0), Vector3(0.42, y, 0), 0.018, 0.018, WOOD_L, 4)
			for i in int(17 * s):
				var a := i * 2.4
				var p := Vector3(-0.36 + 0.72 * fmod(i * 0.37, 1.0), 0.12 + 0.95 * s * fmod(i * 0.61, 1.0), 0)
				k.blade(p, Vector3(cos(a) * 0.4, 0.5, sin(a)), 0.32, 0.12, 0.17, k.vary(g, 0.05), 2, 0.3)
			if ready:
				for i in 7:
					var p := Vector3(-0.34 + 0.115 * i, 0.38 + 0.52 * fmod(i * 0.43, 1.0), 0.17 if i % 2 else -0.17)
					if cid == "anggur":
						for j in 7:
							k.ball(p + Vector3(cos(j * 2.0) * 0.045, -0.03 * j, sin(j * 2.0) * 0.045), Vector3.ONE * 0.042, k.vary(c, 0.03), 4, 6)
					elif cid == "kacang":
						k.rod(p, p + Vector3(0.03, -0.22, 0), 0.03, 0.02, c.lightened(0.1), 5)
					else:
						k.ball(p, Vector3(0.095, 0.095 if cid == "tomat" else 0.13, 0.095), c, 6, 8)
						k.ball(p + Vector3(0, 0.09 if cid == "tomat" else 0.12, 0), Vector3(0.05, 0.018, 0.05), g.darkened(0.1), 3, 5)
		"shrub": # kopi
			k.rod(Vector3.ZERO, Vector3(0, 0.95 * s, 0), 0.05, 0.03, WOOD, 6)
			for i in int(26 * s):
				var a := i * 2.4
				var y := 0.18 + 0.8 * s * float(i) / (26.0 * s)
				k.blade(Vector3(0, y, 0), Vector3(cos(a), 0.45, sin(a)), (0.52 - y * 0.24) * (0.6 + 0.4 * s), 0.1, 0.12, k.vary(g.darkened(0.08), 0.05), 3, 0.35)
			if ready:
				for i in 20:
					var a := i * 2.4 + 0.6
					var y := 0.24 + 0.034 * i
					k.ball(Vector3(cos(a) * (0.3 - y * 0.12), y + 0.05, sin(a) * (0.3 - y * 0.12)), Vector3.ONE * 0.05, c if i % 4 else c.lightened(0.2), 4, 6)
			elif stage == 2:
				for i in 9:
					_flower_head(k, Vector3(cos(i * 2.4) * 0.26, 0.3 + i * 0.05, sin(i * 2.4) * 0.26), 0.05, Color(1, 1, 0.97), Color(1, 0.95, 0.6), 5)
		"pine": # nanas
			for p in [Vector3(-0.34, 0, -0.3), Vector3(0.34, 0, 0.3), Vector3(0.32, 0, -0.34), Vector3(-0.32, 0, 0.34)]:
				for i in 11:
					var a := i * 2.4
					k.blade(p, Vector3(cos(a), 0.7 + 0.12 * i, sin(a)), 0.5 * s, 0.045, 0.12, k.vary(Color(0.42, 0.6, 0.36) if not dead else g, 0.04), 3, 0.2)
				if stage >= 2:
					var h := 0.32 if ready else 0.2
					_pineapple(k, p + Vector3(0, 0.26, 0), h, c if ready else c.lerp(g, 0.6))
		"corn":
			for p in [Vector3(-0.32, 0, -0.25), Vector3(0.32, 0, 0.25), Vector3(0.3, 0, -0.3), Vector3(-0.3, 0, 0.3)]:
				var h := 1.55 * s
				k.sway = 0.4
				k.rod(p, p + Vector3(0, h, 0), 0.035, 0.018, g.lightened(0.05), 5)
				for i in 6:
					var a: float = i * 2.6 + p.x
					k.blade(p + Vector3(0, h * (0.12 + 0.13 * i), 0), Vector3(cos(a), 1.0, sin(a)), 0.55 * s, 0.05, 0.3, k.vary(g, 0.04), 3, 0.6)
				if stage >= 2:
					for i in 4:
						k.blade(p + Vector3(0, h, 0), Vector3(cos(i * 1.6), 2, sin(i * 1.6)), 0.24, 0.015, 0.04, Color(0.85, 0.72, 0.42), 2, 0.8)
				if ready:
					var q: Vector3 = p + Vector3(0.09, h * 0.5, 0.05)
					k.tube([[q, 0.03, 0.03, g], [q + Vector3(0.05, 0.1, 0), 0.07, 0.07, c], [q + Vector3(0.1, 0.3, 0), 0.025, 0.025, c]], 7)
		"melon":
			for i in 14:
				var a := i * 2.4
				var r := 0.2 + 0.033 * i
				k.blade(Vector3(cos(a) * r * 0.8, 0.02, sin(a) * r * 0.8), Vector3(cos(a), 0.9, sin(a)), 0.32 * s, 0.14 * s, 0.08, k.vary(g, 0.05), 2, 0.2)
			if stage >= 2:
				var r := 0.34 if ready else 0.19
				if cid == "labu":
					_pumpkin(k, Vector3(0, r * 0.75, 0), r, c)
				else:
					_melon(k, Vector3(0, r * 0.9, 0), r, c)
		"rice":
			for ix in 4:
				for iz in 4:
					var p := Vector3(-0.51 + ix * 0.34, 0, -0.51 + iz * 0.34)
					for i in 4:
						var a := i * 1.6 + ix + iz
						var tip := c if stage >= 2 else g.lightened(0.1)
						k.blade(p, Vector3(cos(a) * 0.45, 1.8, sin(a) * 0.45), 0.85 * s, 0.028, 0.1 if stage < 3 else 0.32, g.lerp(tip, 0.35 * (stage - 1) if stage > 1 else 0.0), 3, 0.9)
					if ready:
						if cid == "padi_abadi":
							k.kind = MeshKit.GLOW
						for j in 3:
							k.ball(p + Vector3(0.06 * j, 0.72 - 0.06 * j, 0.03), Vector3(0.035, 0.055, 0.035), c, 4, 5)
						k.kind = MeshKit.PLAIN
	return k.commit(mat())

static func _pineapple(k: MeshKit, p: Vector3, h: float, c: Color) -> void:
	k.ball(p + Vector3(0, h * 0.5, 0), Vector3(h * 0.36, h * 0.52, h * 0.36), c, 7, 9, 0.04, 0.2, true)
	for i in 9:
		var a := i * 2.4
		k.blade(p + Vector3(0, h * 0.94, 0), Vector3(cos(a) * 0.5, 1.2 + 0.1 * i, sin(a) * 0.5), h * 0.75, h * 0.09, h * 0.12, Color(0.38, 0.6, 0.34), 2)

static func _cup(k: MeshKit, liquid: Color, body: Color, straw: bool) -> void:
	k.tube([[Vector3(0, -0.36, 0), 0.2, 0.2, body.darkened(0.08)], [Vector3(0, 0.12, 0), 0.29, 0.29, body], [Vector3(0, 0.15, 0), 0.29, 0.29, body.lightened(0.1)]], 14)
	k.cyl(Vector3(0, 0.145, 0), 0.25, 0.25, 0.02, liquid, 14)
	if straw:
		k.rod(Vector3(0.05, 0.1, 0), Vector3(0.18, 0.55, 0), 0.025, 0.025, Color(0.95, 0.4, 0.4), 6)
	else:
		for i in 7:
			var a := -1.3 + i * 0.43
			var b := a + 0.43
			k.rod(Vector3(0.27 + cos(a) * 0.15, -0.08 + sin(a) * 0.16, 0), Vector3(0.27 + cos(b) * 0.15, -0.08 + sin(b) * 0.16, 0), 0.03, 0.03, body, 5)

static func _pumpkin(k: MeshKit, p: Vector3, r: float, c: Color) -> void:
	for i in 8:
		var a := TAU * i / 8.0
		k.ball(p + Vector3(cos(a) * r * 0.45, 0, sin(a) * r * 0.45), Vector3(r * 0.55, r * 0.78, r * 0.55), k.vary(c, 0.03), 6, 7, 0.0, 0.25)
	k.rod(p + Vector3(0, r * 0.6, 0), p + Vector3(0.05, r * 1.05, 0), 0.045, 0.03, Color(0.42, 0.5, 0.25), 5)

static func _melon(k: MeshKit, p: Vector3, r: float, c: Color) -> void:
	k.ball(p, Vector3(r, r * 0.92, r), c, 8, 12, 0.0, 0.2)
	for i in 6:
		var a := TAU * i / 6.0
		k.ball(p + Vector3(cos(a) * r * 0.2, 0, sin(a) * r * 0.2), Vector3(r * 0.83, r * 0.89, r * 0.83), c.darkened(0.35) if i % 2 else c, 8, 10)

# ===========================================================================
# Barang (dipakai untuk ikon, dibawa, dan animasi panen)
# ===========================================================================
static func item(id: String) -> ArrayMesh:
	if id.begins_with("fr_"):
		return Furni.mesh(id)
	return cached("item_" + id, _item.bind(id))

static func _item(id: String) -> ArrayMesh:
	var k := MeshKit.new(hash(id) % 999)
	var c: Color = Content.item_color(id)
	var g := GREEN
	if id.begins_with("benih_"):
		k.tube([[Vector3(0, -0.42, 0), 0.26, 0.17, Color(0.78, 0.62, 0.4)], [Vector3(0, -0.1, 0), 0.36, 0.25, Color(0.86, 0.71, 0.48)],
			[Vector3(0, 0.24, 0), 0.2, 0.14, Color(0.86, 0.71, 0.48)], [Vector3(0, 0.42, 0), 0.29, 0.2, Color(0.9, 0.77, 0.55)]], 10)
		k.tube([[Vector3(0, 0.21, 0), 0.215, 0.155, Color(0.75, 0.28, 0.22)], [Vector3(0, 0.28, 0), 0.215, 0.155, Color(0.75, 0.28, 0.22)]], 10)
		k.ball(Vector3(0, -0.08, 0.24), Vector3(0.18, 0.18, 0.06), c, 6, 10)
		k.blade(Vector3(0, 0.05, 0.28), Vector3(0.4, 1, 0.1), 0.17, 0.05, 0.0, g, 2)
		return k.commit(mat_char())
	match id:
		"kentang":
			for p in [Vector3(-0.17, -0.1, 0), Vector3(0.17, -0.12, 0.08), Vector3(0, 0.16, 0)]:
				k.ball(p, Vector3(0.25, 0.19, 0.2), k.vary(Color(0.8, 0.62, 0.38), 0.03), 6, 8, 0.07, 0.2)
		"wortel", "bit", "bawang":
			if id == "wortel":
				k.tube([[Vector3(-0.2, -0.45, 0), 0.02, 0.02, c.darkened(0.1)], [Vector3(0, 0, 0), 0.13, 0.13, c], [Vector3(0.09, 0.18, 0), 0.16, 0.16, c.lightened(0.06)], [Vector3(0.12, 0.25, 0), 0.08, 0.08, c]], 10)
			else:
				k.tube([[Vector3(0, -0.45, 0), 0.01, 0.01, c], [Vector3(0, -0.3, 0), 0.07, 0.07, c], [Vector3(0, -0.08, 0), 0.27, 0.27, c], [Vector3(0, 0.1, 0), 0.2, 0.2, c.lightened(0.05)], [Vector3(0, 0.22, 0), 0.06, 0.06, c.lightened(0.15)]], 11)
			for i in 6:
				k.blade(Vector3(0.1 if id == "wortel" else 0.0, 0.2, 0), Vector3(cos(i * 1.05) * 0.5, 1.6, sin(i * 1.05) * 0.5), 0.4, 0.05, 0.05, g.lightened(0.05), 3)
		"stroberi":
			k.tube([[Vector3(0, -0.4, 0), 0.02, 0.02, c.darkened(0.1)], [Vector3(0, -0.18, 0), 0.19, 0.19, c], [Vector3(0, 0.1, 0), 0.3, 0.3, c], [Vector3(0, 0.24, 0), 0.16, 0.16, c.lightened(0.05)]], 12)
			for i in 14:
				var a := i * 2.4
				var y := -0.24 + 0.027 * i
				var r := 0.18 + (y + 0.24) * 0.36
				k.ball(Vector3(cos(a) * r, y, sin(a) * r), Vector3.ONE * 0.022, Color(1, 0.9, 0.5), 3, 4)
			for i in 7:
				k.blade(Vector3(0, 0.23, 0), Vector3(cos(i * 0.9), 0.35, sin(i * 0.9)), 0.27, 0.065, 0.13, g, 2)
		"kubis", "kubis_dingin":
			k.ball(Vector3.ZERO, Vector3(0.36, 0.33, 0.36), c.lightened(0.1), 8, 10, 0.04, 0.3)
			for i in 9:
				var a := i * 0.7
				k.blade(Vector3(cos(a) * 0.12, -0.32, sin(a) * 0.12), Vector3(cos(a), 1.1, sin(a)), 0.55, 0.22, -0.05, k.vary(c, 0.04), 3)
		"pakcoy":
			for i in 9:
				var a := i * 0.7
				k.blade(Vector3(cos(a) * 0.06, -0.4, sin(a) * 0.06), Vector3(cos(a) * 0.45, 1.5, sin(a) * 0.45), 0.4, 0.09, 0.0, Color(0.93, 0.95, 0.85), 2)
				k.blade(Vector3(cos(a) * 0.13, -0.08, sin(a) * 0.13), Vector3(cos(a) * 0.6, 1.3, sin(a) * 0.6), 0.5, 0.17, 0.1, k.vary(c, 0.04), 3)
		"marigold", "mawar", "aster", "crocus":
			k.at(Vector3.ZERO, Vector3(0.75, 0, 0))
			for q in [[Vector3(0, 0.12, 0), 0.26], [Vector3(-0.27, -0.04, 0.05), 0.18], [Vector3(0.27, -0.05, 0.03), 0.18]]:
				k.rod(Vector3(0, -0.5, 0), q[0], 0.022, 0.018, g, 5)
				_flower_head(k, q[0], q[1], c, Color(1, 0.88, 0.4), 8)
			k.blade(Vector3(0, -0.3, 0), Vector3(1, 0.7, 0), 0.32, 0.07, 0.0, g, 2)
			k.blade(Vector3(0, -0.3, 0), Vector3(-1, 0.6, 0), 0.32, 0.07, 0.0, g, 2)
		"tomat", "apel", "jeruk":
			k.ball(Vector3(0, -0.05, 0), Vector3(0.36, 0.31 if id == "tomat" else 0.34, 0.36), c, 9, 13, 0.0, 0.18)
			k.rod(Vector3(0, 0.22, 0), Vector3(0.04, 0.42, 0), 0.025, 0.02, WOOD_D, 5)
			for i in (6 if id == "tomat" else 1):
				k.blade(Vector3(0, 0.27, 0), Vector3(cos(i * 1.05), 0.35, sin(i * 1.05)), 0.27, 0.065, 0.07, g, 2)
		"paprika":
			for i in 4:
				var a := i * PI / 2 + 0.4
				k.ball(Vector3(cos(a) * 0.13, -0.05, sin(a) * 0.13), Vector3(0.2, 0.34, 0.2), k.vary(c, 0.02), 7, 9, 0.0, 0.2)
			k.rod(Vector3(0, 0.22, 0), Vector3(0.05, 0.42, 0), 0.05, 0.035, g, 6)
		"jagung":
			k.at(Vector3(0, 0, 0), Vector3(0, 0, -0.35))
			k.tube([[Vector3(0, -0.4, 0), 0.11, 0.11, c], [Vector3(0, -0.1, 0), 0.16, 0.16, c], [Vector3(0, 0.25, 0), 0.12, 0.12, c.lightened(0.05)], [Vector3(0, 0.46, 0), 0.02, 0.02, c]], 10)
			for i in 26:
				var a := i * 2.4
				var y := -0.25 + i * 0.022
				k.ball(Vector3(cos(a) * 0.145, y, sin(a) * 0.145), Vector3.ONE * 0.035, c.lightened(0.12), 3, 5)
			for i in 4:
				k.blade(Vector3(0, -0.45, 0), Vector3(cos(i * 1.57 + 0.6) * 0.5, 1.2, sin(i * 1.57 + 0.6) * 0.5), 0.62, 0.13, 0.02, g.lightened(0.1), 3)
		"semangka":
			_melon(k, Vector3.ZERO, 0.4, c)
		"labu":
			_pumpkin(k, Vector3(0, -0.06, 0), 0.4, c)
		"kacang":
			for i in 3:
				k.at(Vector3(-0.2 + 0.2 * i, 0.03 * i, 0.05 * i), Vector3(0, 0, 0.35 - i * 0.3))
				k.tube([[Vector3(0, -0.4, 0), 0.01, 0.01, c], [Vector3(0, -0.2, 0), 0.08, 0.06, c.lightened(0.06)], [Vector3(0, 0, 0), 0.07, 0.05, c], [Vector3(0, 0.2, 0), 0.08, 0.06, c.lightened(0.06)], [Vector3(0, 0.4, 0), 0.01, 0.01, g]], 7)
		"anggur":
			for r in 5:
				var n: int = [6, 7, 5, 3, 1][r]
				for i in n:
					var a := TAU * i / n + r * 0.5
					var rr := 0.045 * n if n > 1 else 0.0
					k.ball(Vector3(cos(a) * rr, 0.2 - r * 0.14, sin(a) * rr * 0.7), Vector3.ONE * 0.1, k.vary(c, 0.03), 6, 8, 0.0, 0.15)
			k.rod(Vector3(0, 0.22, 0), Vector3(0.04, 0.46, 0), 0.022, 0.018, WOOD_D, 5)
			k.blade(Vector3(0, 0.33, 0), Vector3(1, 0.3, 0.4), 0.32, 0.14, 0.09, g, 3)
		"padi", "padi_abadi":
			if id == "padi_abadi":
				k.kind = MeshKit.GLOW
			for i in 9:
				var a := (i - 4) * 0.13
				var tip := Vector3(sin(a) * 0.75, 0.3 - absf(a) * 0.25, 0.03 * (i % 3))
				k.rod(Vector3(a * 0.12, -0.48, 0), tip, 0.014, 0.01, c.lerp(g, 0.35), 4)
				for j in 4:
					k.ball(tip + Vector3(sin(a) * 0.05 * j, 0.06 - 0.055 * j, 0.03), Vector3(0.033, 0.05, 0.033), c, 4, 5)
			k.tube([[Vector3(0, -0.24, 0), 0.085, 0.07, Color(0.75, 0.25, 0.2)], [Vector3(0, -0.16, 0), 0.09, 0.07, Color(0.75, 0.25, 0.2)]], 8)
		"kayu":
			for p in [Vector3(-0.15, -0.16, 0), Vector3(0.17, -0.16, 0), Vector3(0.01, 0.13, 0)]:
				k.rod(p + Vector3(-0.05, 0, -0.4), p + Vector3(0.05, 0, 0.4), 0.16, 0.16, WOOD, 9)
				k.rod(p + Vector3(0.05, 0, 0.4), p + Vector3(0.052, 0, 0.415), 0.13, 0.13, Color(0.85, 0.68, 0.44), 9)
		"batu":
			k.ball(Vector3(0, -0.05, 0), Vector3(0.4, 0.3, 0.34), STONE, 5, 7, 0.16, 0.2, true)
		"besi", "emas":
			k.ball(Vector3(0, -0.05, 0), Vector3(0.38, 0.3, 0.33), Color(0.45, 0.43, 0.43), 5, 7, 0.15, 0.2, true)
			for i in 7:
				var a := i * 2.4
				k.ball(Vector3(cos(a) * 0.29, -0.05 + 0.06 * (i % 4), 0.1 + sin(a) * 0.19), Vector3.ONE * 0.1, Color(0.82, 0.5, 0.3) if id == "besi" else Color(1, 0.8, 0.2), 4, 5, 0.2, 0.0, true)
		"permata", "pecahan":
			_crystal(k, Vector3(0, -0.4, 0), Vector3(0.05, 1, 0), 0.85, c)
			_crystal(k, Vector3(-0.1, -0.38, 0.05), Vector3(-0.6, 1, 0.1), 0.52, c.darkened(0.1))
			_crystal(k, Vector3(0.1, -0.38, 0.05), Vector3(0.6, 1, 0.1), 0.46, c.lightened(0.1))
		"telur":
			k.tube([[Vector3(0, -0.35, 0), 0.02, 0.02, c], [Vector3(0, -0.29, 0), 0.17, 0.17, c], [Vector3(0, -0.08, 0), 0.28, 0.28, c], [Vector3(0, 0.16, 0), 0.21, 0.21, c.lightened(0.04)], [Vector3(0, 0.35, 0), 0.02, 0.02, c]], 12)
		"susu":
			k.tube([[Vector3(0, -0.42, 0), 0.2, 0.2, Color(0.97, 0.97, 0.95)], [Vector3(0, 0.08, 0), 0.21, 0.21, Color(0.97, 0.97, 0.95)], [Vector3(0, 0.26, 0), 0.1, 0.1, Color(0.85, 0.92, 0.96)], [Vector3(0, 0.38, 0), 0.1, 0.1, Color(0.85, 0.92, 0.96)]], 12)
			k.cyl(Vector3(0, 0.37, 0), 0.12, 0.12, 0.09, Color(0.3, 0.5, 0.8), 10)
			k.box(Vector3(0, -0.15, 0.2), Vector3(0.24, 0.2, 0.03), Color(0.5, 0.75, 0.95))
		"ayam":
			k.at(Vector3(0, -0.42, 0), Vector3(0, 0.7, 0), Vector3.ONE * 1.05)
			_chicken(k, Color(0.97, 0.94, 0.88))
		"cincin":
			for i in 16:
				var a := TAU * i / 16.0
				var b := TAU * (i + 1) / 16.0
				k.rod(Vector3(cos(a) * 0.26, sin(a) * 0.26 - 0.12, 0), Vector3(cos(b) * 0.26, sin(b) * 0.26 - 0.12, 0), 0.05, 0.05, Color(1, 0.82, 0.35), 6)
			_crystal(k, Vector3(0, 0.12, 0), Vector3.UP, 0.32, Color(0.6, 0.9, 1))
		"sup", "sup_ikan", "nasi_goreng", "bubur":
			k.tube([[Vector3(0, -0.3, 0), 0.18, 0.18, Color(0.85, 0.9, 0.95)], [Vector3(0, -0.2, 0), 0.32, 0.32, Color(0.9, 0.94, 0.97)], [Vector3(0, 0.05, 0), 0.43, 0.43, Color(0.35, 0.55, 0.8)]], 14, true, false)
			k.cyl(Vector3(0, 0.0, 0), 0.41, 0.41, 0.03, c, 14)
			for i in 7:
				var a := i * 2.4
				k.ball(Vector3(cos(a) * 0.25, 0.05, sin(a) * 0.25), Vector3(0.08, 0.05, 0.08), [Color(0.95, 0.5, 0.2), Color(0.4, 0.65, 0.3), Color(0.95, 0.88, 0.6)][i % 3], 4, 6)
			if id == "sup_ikan":
				_fish(k, Vector3(0, 0.1, 0), 0.45, Color(0.6, 0.7, 0.8))
		"kue":
			k.cyl(Vector3(0, -0.3, 0), 0.4, 0.4, 0.2, Color(0.95, 0.8, 0.55), 14)
			k.cyl(Vector3(0, -0.1, 0), 0.41, 0.41, 0.07, Color(1, 0.75, 0.8), 14)
			k.cyl(Vector3(0, -0.03, 0), 0.4, 0.36, 0.16, Color(1, 0.96, 0.93), 14)
			for i in 5:
				k.ball(Vector3(cos(i * 1.256) * 0.24, 0.18, sin(i * 1.256) * 0.24), Vector3(0.07, 0.09, 0.07), Color(0.9, 0.2, 0.25), 5, 7)
		"jus", "ramuan", "berkat":
			k.tube([[Vector3(0, -0.4, 0), 0.24, 0.24, c.darkened(0.08)], [Vector3(0, -0.05, 0), 0.28, 0.28, c], [Vector3(0, 0.14, 0), 0.1, 0.1, c.lightened(0.25)], [Vector3(0, 0.32, 0), 0.1, 0.1, c.lightened(0.35)]], 12)
			k.cyl(Vector3(0, 0.3, 0), 0.115, 0.1, 0.12, Color(0.7, 0.52, 0.33), 8)
		"roti":
			for i in 4:
				k.ball(Vector3(-0.27 + i * 0.18, -0.08, 0), Vector3(0.17, 0.23, 0.24), k.vary(Color(0.85, 0.6, 0.3), 0.02), 6, 9, 0.0, 0.25)
		"pakan":
			k.tube([[Vector3(0, -0.4, 0), 0.3, 0.22, Color(0.75, 0.62, 0.42)], [Vector3(0, 0.05, 0), 0.35, 0.27, Color(0.8, 0.67, 0.46)], [Vector3(0, 0.2, 0), 0.3, 0.24, Color(0.84, 0.72, 0.5)]], 10)
			k.ball(Vector3(0, 0.2, 0), Vector3(0.27, 0.13, 0.21), Color(0.93, 0.78, 0.35), 5, 9, 0.05)
		"kopi":
			for q in [[-0.16, -0.08, 0.05], [0.16, -0.12, 0.08], [0.0, 0.1, 0.0], [-0.02, -0.26, 0.1]]:
				k.ball(Vector3(q[0], q[1], q[2]), Vector3(0.15, 0.17, 0.15), k.vary(c, 0.03), 7, 9, 0.0, 0.2)
			for i in 3:
				k.blade(Vector3(0, 0.2, 0), Vector3(cos(i * 2.1), 0.7, sin(i * 2.1) * 0.5), 0.48, 0.13, 0.12, g, 3)
		"nanas":
			_pineapple(k, Vector3(0, -0.44, 0), 0.62, c)
		"beri":
			for i in 9:
				var a := i * 2.4
				k.ball(Vector3(cos(a) * 0.2, -0.16 + 0.05 * i, sin(a) * 0.17), Vector3.ONE * 0.12, k.vary(c, 0.04), 6, 8, 0.0, 0.2)
			for i in 3:
				k.blade(Vector3(0, 0.22, 0), Vector3(cos(i * 2.1), 0.5, sin(i * 2.1) * 0.6), 0.4, 0.11, 0.06, g, 3)
		"buah_pinus":
			for i in 7:
				for j in 7:
					var a := j * TAU / 7.0 + i * 0.45
					var y := -0.34 + i * 0.1
					var r: float = [0.16, 0.24, 0.28, 0.27, 0.22, 0.15, 0.08][i]
					k.ball(Vector3(cos(a) * r, y, sin(a) * r), Vector3(0.1, 0.045, 0.1), k.vary(c, 0.03).lightened(0.03 * i), 4, 6)
		"kelapa":
			k.ball(Vector3(0, -0.05, 0), Vector3(0.36, 0.38, 0.36), c, 8, 11, 0.02, 0.2)
			k.cyl(Vector3(0, 0.25, 0), 0.2, 0.18, 0.06, Color(0.98, 0.97, 0.9), 12)
			k.rod(Vector3(0.03, 0.26, 0), Vector3(0.16, 0.6, 0), 0.028, 0.028, Color(0.95, 0.45, 0.4), 6)
		"mutiara":
			for s in [-1.0, 1.0]:
				k.at(Vector3(0, -0.12 + s * 0.02, -0.05), Vector3(0.35 if s < 0 else -0.75, 0, 0))
				k.ball(Vector3(0, 0, 0.05), Vector3(0.4, 0.07, 0.34), Color(0.72, 0.6, 0.66), 5, 11, 0.06, 0.0, true)
			k.reset()
			k.kind = MeshKit.GLOW
			k.ball(Vector3(0, 0.02, 0.18), Vector3.ONE * 0.13, Color(0.97, 0.95, 1.0), 8, 11)
			k.kind = MeshKit.PLAIN
		"kopi_susu": _cup(k, c, Color(0.95, 0.93, 0.88), false)
		"es_kelapa": _cup(k, c, Color(0.72, 0.9, 0.92), true)
		"selai":
			k.tube([[Vector3(0, -0.38, 0), 0.24, 0.24, c.darkened(0.1)], [Vector3(0, 0.12, 0), 0.26, 0.26, c], [Vector3(0, 0.18, 0), 0.2, 0.2, c.lightened(0.15)]], 13)
			k.cyl(Vector3(0, 0.17, 0), 0.25, 0.25, 0.12, Color(0.9, 0.4, 0.4), 13)
			k.box(Vector3(0, -0.12, 0.25), Vector3(0.26, 0.2, 0.03), Color(1, 0.97, 0.88))
		"jamur":
			for q in [[Vector3(-0.08, -0.4, 0), 0.3, 1.0], [Vector3(0.24, -0.4, 0.1), 0.18, 0.62]]:
				var p: Vector3 = q[0]
				var h: float = q[2]
				k.tube([[p, 0.09 * h, 0.09 * h, Color(0.96, 0.92, 0.82)], [p + Vector3(0, 0.42 * h, 0), 0.075 * h, 0.075 * h, Color(0.98, 0.95, 0.87)]], 9)
				k.tube([[p + Vector3(0, 0.36 * h, 0), float(q[1]), float(q[1]), Color(0.95, 0.88, 0.76)], [p + Vector3(0, 0.44 * h, 0), float(q[1]) * 0.96, float(q[1]) * 0.96, c], [p + Vector3(0, 0.62 * h, 0), float(q[1]) * 0.6, float(q[1]) * 0.6, c.lightened(0.05)], [p + Vector3(0, 0.7 * h, 0), 0.03, 0.03, c.lightened(0.08)]], 13)
				for i in 5:
					k.ball(p + Vector3(cos(i * 1.3) * float(q[1]) * 0.68, 0.565 * h, sin(i * 1.3) * float(q[1]) * 0.68), Vector3(0.045, 0.03, 0.045) * h, Color(1, 0.98, 0.92), 4, 6)
		"herbal":
			for i in 11:
				var a := i * 2.4
				k.blade(Vector3(cos(a) * 0.04, -0.4, sin(a) * 0.04), Vector3(cos(a), 1.5, sin(a)), 0.78, 0.1, 0.2, k.vary(c, 0.06), 4)
		"kerang":
			for i in 9:
				var a := (i - 4) * 0.3
				var tip := Vector3(sin(a) * 0.42, cos(a) * 0.42 - 0.1, 0.0)
				k.tube([[Vector3(0, -0.34, 0.02), 0.03, 0.03, c.darkened(0.12)], [tip * 0.6 + Vector3(0, -0.1, 0.1), 0.06, 0.05, c if i % 2 else Color(1, 0.94, 0.9)], [tip, 0.075, 0.04, c.lightened(0.05) if i % 2 else Color(1, 0.96, 0.93)]], 6)
			k.box(Vector3(0, -0.35, 0.02), Vector3(0.26, 0.08, 0.08), c.darkened(0.1))
		"madu":
			k.tube([[Vector3(0, -0.4, 0), 0.24, 0.24, c.darkened(0.05)], [Vector3(0, -0.28, 0), 0.31, 0.31, c], [Vector3(0, 0.06, 0), 0.31, 0.31, c], [Vector3(0, 0.18, 0), 0.22, 0.22, c.lightened(0.15)], [Vector3(0, 0.24, 0), 0.22, 0.22, Color(0.9, 0.93, 0.95)]], 13)
			k.cyl(Vector3(0, 0.22, 0), 0.25, 0.25, 0.12, Color(0.78, 0.55, 0.32), 12)
			k.box(Vector3(0, -0.12, 0.305), Vector3(0.28, 0.22, 0.03), Color(1, 0.96, 0.85))
		"keju":
			k.tube([[Vector3(0, -0.22, 0), 0.4, 0.4, c], [Vector3(0, 0.12, 0), 0.4, 0.4, c.lightened(0.08)]], 14)
			for p in [Vector3(0.12, 0.12, 0.12), Vector3(-0.15, 0.12, 0.05), Vector3(0, 0.12, -0.18)]:
				k.ball(p, Vector3(0.07, 0.02, 0.07), c.darkened(0.2), 3, 7)
		"surat", "buku":
			k.at(Vector3.ZERO, Vector3(0.9, 0.35, 0))
			k.box(Vector3.ZERO, Vector3(0.66, 0.14, 0.84), Color(0.55, 0.28, 0.2))
			k.box(Vector3(0.02, 0, 0), Vector3(0.66, 0.1, 0.8), Color(0.96, 0.92, 0.8))
			k.box(Vector3(0, 0.075, 0), Vector3(0.3, 0.02, 0.34), Color(0.95, 0.8, 0.4))
		"cangkul", "kaleng", "kapak", "linggis", "pancing":
			if id == "kaleng":
				k.at(Vector3(0.12, -0.02, 0), Vector3(0.25, -PI / 2 - 0.4, 0), Vector3.ONE * 1.2)
			else:
				k.xf = Transform3D(Basis(Vector3.BACK, 0.6) * Basis(Vector3.RIGHT, 0.75 if id == "cangkul" else 0.2) * Basis(Vector3.UP, 0.5) * Basis(Vector3.RIGHT, -PI / 2) * Basis(Vector3.BACK, PI / 2) * Basis.from_scale(Vector3(1.15, 1.15, 0.95) if id != "pancing" else Vector3(1.6, 1.6, 0.55)), Vector3(0.16, -0.27, 0))
			_tool(k, id)
		_:
			if Content.FISH.has(id):
				_fish(k, Vector3.ZERO, 1.0, c)
			else:
				k.ball(Vector3.ZERO, Vector3.ONE * 0.35, c, 7, 10)
	return k.commit(mat_char())

static func _fish(k: MeshKit, p: Vector3, s: float, c: Color) -> void:
	k.tube([[p + Vector3(-0.42, 0.02, 0) * s, 0.05 * s, 0.02 * s, c.darkened(0.1)], [p + Vector3(-0.26, 0, 0) * s, 0.09 * s, 0.05 * s, c], [p + Vector3(0.05, 0, 0) * s, 0.2 * s, 0.09 * s, c.lightened(0.06)],
		[p + Vector3(0.3, 0, 0) * s, 0.15 * s, 0.08 * s, c.lightened(0.1)], [p + Vector3(0.48, -0.02, 0) * s, 0.04 * s, 0.02 * s, c]], 10)
	k.sheet(p + Vector3(-0.38, 0, 0) * s, p + Vector3(-0.4, 0, 0) * s, p + Vector3(-0.62, 0.22, 0) * s, p + Vector3(-0.52, 0.02, 0) * s, c.darkened(0.15))
	k.sheet(p + Vector3(-0.4, 0, 0) * s, p + Vector3(-0.38, 0, 0) * s, p + Vector3(-0.52, 0.0, 0) * s, p + Vector3(-0.62, -0.2, 0) * s, c.darkened(0.15))
	k.sheet(p + Vector3(-0.12, 0.13, 0) * s, p + Vector3(0.16, 0.15, 0) * s, p + Vector3(0.0, 0.3, 0) * s, p + Vector3(-0.14, 0.28, 0) * s, c.darkened(0.2))
	for z in [0.075, -0.075]:
		k.ball(p + Vector3(0.34, 0.04, z) * s, Vector3.ONE * 0.034 * s, Color(1, 1, 1), 4, 6)
		k.ball(p + Vector3(0.35, 0.04, z * 1.35) * s, Vector3.ONE * 0.02 * s, Color(0.08, 0.08, 0.1), 4, 6)

## Alat di tangan: gagang sepanjang +Z, pangkal di belakang tangan.
static func tool_mesh(id: String) -> ArrayMesh:
	return cached("tool_" + id, func():
		var k := MeshKit.new(9)
		_tool(k, id)
		return k.commit(mat_char()))

static func _tool(k: MeshKit, id: String) -> void:
	var iron := Color(0.72, 0.75, 0.8)
	match id:
		"cangkul":
			k.rod(Vector3(0, 0, -0.2), Vector3(0, 0, 0.82), 0.026, 0.024, WOOD_L)
			k.box(Vector3(0, 0, 0.8), Vector3(0.08, 0.1, 0.08), iron.darkened(0.3))
			k.box(Vector3(0, -0.16, 0.77), Vector3(0.24, 0.26, 0.03), iron, 0.7)
		"kapak":
			k.rod(Vector3(0, 0, -0.2), Vector3(0, 0, 0.72), 0.026, 0.024, WOOD_L)
			k.box(Vector3(0, 0.02, 0.64), Vector3(0.06, 0.14, 0.12), iron.darkened(0.35))
			k.box(Vector3(0, -0.13, 0.64), Vector3(0.035, 0.17, 0.26), iron, 0.6)
		"linggis":
			k.rod(Vector3(0, 0, -0.2), Vector3(0, 0, 0.76), 0.026, 0.024, WOOD_L)
			k.tube([[Vector3(0, -0.36, 0.62), 0.008, 0.008, iron], [Vector3(0, -0.12, 0.74), 0.035, 0.035, iron.darkened(0.1)], [Vector3(0, 0.12, 0.74), 0.035, 0.035, iron.darkened(0.1)], [Vector3(0, 0.34, 0.62), 0.008, 0.008, iron]], 6)
		"kaleng":
			var c := Color(0.35, 0.6, 0.8)
			k.tube([[Vector3(0, -0.2, 0.05), 0.15, 0.15, c.darkened(0.15)], [Vector3(0, 0.06, 0.05), 0.13, 0.13, c]], 11)
			k.rod(Vector3(0, -0.12, 0.17), Vector3(0, 0.1, 0.42), 0.03, 0.02, c)
			k.tube([[Vector3(0, 0.09, 0.41), 0.025, 0.025, c], [Vector3(0, 0.13, 0.46), 0.065, 0.065, c.lightened(0.15)]], 8)
			for i in 6:
				var a := PI * i / 6.0
				var b := PI * (i + 1) / 6.0
				k.rod(Vector3(0, 0.04 + sin(a) * 0.14, 0.05 - cos(a) * 0.12), Vector3(0, 0.04 + sin(b) * 0.14, 0.05 - cos(b) * 0.12), 0.015, 0.015, c.darkened(0.25), 5)
		"pancing":
			k.tube([[Vector3(0, 0, -0.25), 0.03, 0.03, WOOD_D], [Vector3(0, 0, 0.1), 0.024, 0.024, WOOD_D], [Vector3(0, 0, 1.5), 0.007, 0.007, WOOD_L]], 6)
			k.cyl(Vector3(0.03, -0.08, 0.1), 0.05, 0.05, 0.06, iron, 8)

# ===========================================================================
# Hewan
# ===========================================================================
static func chicken(c: Color) -> ArrayMesh:
	return cached("chick" + c.to_html(), func():
		var k := MeshKit.new(6)
		_chicken(k, c)
		return k.commit(mat_char()))

static func _chicken(k: MeshKit, c: Color) -> void:
	k.ball(Vector3(0, 0.33, 0), Vector3(0.2, 0.19, 0.27), c, 7, 10, 0.0, 0.25)
	k.tube([[Vector3(0, 0.4, 0.14), 0.12, 0.12, c], [Vector3(0, 0.62, 0.22), 0.09, 0.09, c]], 8)
	k.ball(Vector3(0, 0.66, 0.23), Vector3(0.1, 0.1, 0.11), c, 6, 8)
	k.tube([[Vector3(0, 0.65, 0.31), 0.035, 0.03, Color(1, 0.7, 0.2)], [Vector3(0, 0.63, 0.42), 0.004, 0.004, Color(1, 0.65, 0.2)]], 5)
	for i in 3:
		k.ball(Vector3(0, 0.77 - 0.015 * i, 0.27 - 0.06 * i), Vector3(0.022, 0.05, 0.04), Color(0.88, 0.2, 0.18), 4, 5)
	k.ball(Vector3(0, 0.57, 0.33), Vector3(0.025, 0.05, 0.025), Color(0.88, 0.2, 0.18), 4, 5)
	for x in [-1.0, 1.0]:
		k.ball(Vector3(x * 0.08, 0.69, 0.27), Vector3.ONE * 0.018, Color(0.08, 0.07, 0.07), 4, 5)
		k.ball(Vector3(x * 0.18, 0.35, -0.02), Vector3(0.05, 0.12, 0.19), c.darkened(0.12), 5, 7)
		k.rod(Vector3(x * 0.08, 0.17, 0), Vector3(x * 0.08, 0.0, 0.02), 0.018, 0.015, Color(0.95, 0.65, 0.2), 4)
		k.box(Vector3(x * 0.08, 0.01, 0.05), Vector3(0.09, 0.02, 0.12), Color(0.95, 0.65, 0.2))
	for i in 3:
		k.blade(Vector3(0, 0.4, -0.2), Vector3((i - 1) * 0.35, 1.1, -0.9), 0.3, 0.07, 0.05, c.darkened(0.2), 3)

static func cow_body() -> ArrayMesh:
	return cached("cow", func():
		var k := MeshKit.new(8)
		var w := Color(0.95, 0.93, 0.89)
		var b := Color(0.25, 0.2, 0.18)
		k.tube([[Vector3(0, 0.95, -0.85), 0.15, 0.2, w], [Vector3(0, 0.95, -0.7), 0.36, 0.38, w], [Vector3(0, 0.92, 0), 0.42, 0.42, w], [Vector3(0, 0.98, 0.55), 0.35, 0.38, w], [Vector3(0, 1.05, 0.8), 0.2, 0.24, w]], 12)
		k.ball(Vector3(0.2, 1.08, -0.35), Vector3(0.26, 0.25, 0.3), b, 6, 9, 0.12)
		k.ball(Vector3(-0.24, 1.0, 0.25), Vector3(0.22, 0.28, 0.26), b, 6, 9, 0.12)
		k.ball(Vector3(0, 0.55, -0.35), Vector3(0.17, 0.12, 0.17), Color(0.95, 0.7, 0.7), 5, 8)
		for x in [-0.23, 0.23]:
			for z in [-0.58, 0.5]:
				k.tube([[Vector3(x, 0.75, z), 0.12, 0.13, w], [Vector3(x, 0.35, z), 0.08, 0.08, w], [Vector3(x, 0.12, z), 0.075, 0.075, w], [Vector3(x, 0.0, z), 0.09, 0.1, b]], 7)
		k.rod(Vector3(0, 1.1, -0.85), Vector3(0.05, 0.55, -0.98), 0.025, 0.02, w, 5)
		k.ball(Vector3(0.05, 0.5, -0.98), Vector3(0.05, 0.1, 0.05), b, 4, 6)
		return k.commit(mat_char()))

static func cow_head() -> ArrayMesh:
	return cached("cowh", func():
		var k := MeshKit.new(8)
		var w := Color(0.95, 0.93, 0.89)
		var b := Color(0.25, 0.2, 0.18)
		k.tube([[Vector3(0, 0, -0.1), 0.17, 0.2, w], [Vector3(0, 0.08, 0.15), 0.2, 0.21, w], [Vector3(0, -0.02, 0.4), 0.14, 0.14, w]], 10)
		k.ball(Vector3(0, -0.05, 0.42), Vector3(0.16, 0.12, 0.1), Color(0.95, 0.72, 0.7), 6, 9)
		for x in [-1.0, 1.0]:
			k.ball(Vector3(x * 0.06, -0.03, 0.51), Vector3(0.02, 0.025, 0.015), Color(0.4, 0.2, 0.2), 3, 5)
			k.ball(Vector3(x * 0.16, 0.12, 0.24), Vector3(0.035, 0.05, 0.05), Color(0.08, 0.07, 0.07), 5, 6)
			k.ball(Vector3(x * 0.3, 0.12, 0.06), Vector3(0.14, 0.055, 0.08), b, 5, 7)
			k.tube([[Vector3(x * 0.12, 0.25, 0.1), 0.045, 0.045, Color(0.9, 0.85, 0.7)], [Vector3(x * 0.2, 0.42, 0.12), 0.01, 0.01, Color(0.75, 0.68, 0.55)]], 6)
		return k.commit(mat_char()))

# ===========================================================================
# Properti desa
# ===========================================================================
static func prop(id: String) -> ArrayMesh:
	return cached("prop_" + id, _prop.bind(id))

static func _prop(id: String) -> ArrayMesh:
	var k := MeshKit.new(hash(id) % 777)
	match id:
		"fence": # panjang 3 m sepanjang X
			for x in [0.0, 1.5]:
				k.box(Vector3(x, 0.45, 0), Vector3(0.15, 1.1, 0.15), k.vary(WOOD, 0.03))
				k.box(Vector3(x, 1.03, 0), Vector3(0.19, 0.08, 0.19), WOOD_D, 0.5)
			for y in [0.38, 0.75]:
				k.box(Vector3(1.5, y, 0.02), Vector3(3.05, 0.11, 0.06), k.vary(WOOD_L, 0.03))
		"well":
			for r in 4:
				for i in 11:
					var a := TAU * (i + 0.5 * (r % 2)) / 11.0
					k.at(Vector3(cos(a) * 1.05, 0.13 + r * 0.25, sin(a) * 1.05), Vector3(0, -a, 0))
					k.box(Vector3.ZERO, Vector3(0.34, 0.24, 0.58), k.vary(STONE, 0.05))
			k.reset()
			k.cyl(Vector3(0, 0.5, 0), 0.9, 0.9, 0.05, Color(0.15, 0.4, 0.5), 14)
			for x in [-1.0, 1.0]:
				k.box(Vector3(x * 1.05, 1.45, 0), Vector3(0.16, 2.3, 0.16), WOOD)
			k.rod(Vector3(-1.05, 2.1, 0), Vector3(1.05, 2.1, 0), 0.09, 0.09, WOOD_L, 8)
			k.rod(Vector3(0.2, 2.1, 0), Vector3(0.2, 1.45, 0), 0.02, 0.02, Color(0.85, 0.75, 0.5), 4)
			k.tube([[Vector3(0.2, 1.1, 0), 0.15, 0.15, WOOD_D], [Vector3(0.2, 1.42, 0), 0.19, 0.19, WOOD_L]], 9)
			_gable(k, 2.9, 2.2, 2.55, 0.85, Color(0.72, 0.36, 0.26), 4)
		"lamp":
			k.tube([[Vector3(0, -0.1, 0), 0.2, 0.2, Color(0.24, 0.25, 0.28)], [Vector3(0, 0.25, 0), 0.08, 0.08, Color(0.24, 0.25, 0.28)], [Vector3(0, 2.9, 0), 0.055, 0.055, Color(0.24, 0.25, 0.28)]], 8)
			k.rod(Vector3(0, 2.8, 0), Vector3(0.55, 3.0, 0), 0.04, 0.03, Color(0.24, 0.25, 0.28))
			k.box(Vector3(0.55, 2.96, 0), Vector3(0.36, 0.06, 0.36), Color(0.24, 0.25, 0.28), 0.4)
			k.kind = MeshKit.LAMP
			k.box(Vector3(0.55, 2.74, 0), Vector3(0.2, 0.36, 0.2), Color(1, 0.84, 0.5), 1.3)
		"bin":
			k.box(Vector3(0, 0.5, 0), Vector3(2.0, 0.95, 1.3), WOOD)
			for i in 5:
				k.box(Vector3(-0.8 + i * 0.4, 0.5, 0.66), Vector3(0.36, 0.9, 0.05), k.vary(WOOD_L, 0.04))
			for x in [-1.0, 1.0]:
				k.box(Vector3(x, 0.5, 0), Vector3(0.12, 1.05, 1.42), WOOD_D)
			k.at(Vector3(0, 1.25, -0.32), Vector3(-0.65, 0, 0))
			k.box(Vector3.ZERO, Vector3(2.12, 0.1, 1.35), WOOD_L)
			k.reset()
			for i in 6:
				k.ball(Vector3(-0.7 + i * 0.28, 1.0, 0.1 + 0.15 * (i % 2)), Vector3.ONE * 0.2, [Color(0.9, 0.3, 0.2), Color(0.95, 0.6, 0.2), Color(0.45, 0.7, 0.3)][i % 3], 6, 8)
		"board":
			for x in [-1.0, 1.0]:
				k.box(Vector3(x * 1.1, 1.0, 0), Vector3(0.15, 2.2, 0.15), WOOD_D)
			k.box(Vector3(0, 1.4, 0), Vector3(2.1, 1.2, 0.1), WOOD_L)
			for i in 6:
				k.box(Vector3(-0.7 + 0.7 * (i % 3), 1.66 - 0.52 * int(i / 3), 0.07), Vector3(0.46, 0.4, 0.03), [Color(0.98, 0.95, 0.85), Color(1, 0.9, 0.6), Color(0.85, 0.95, 0.9)][i % 3])
				k.ball(Vector3(-0.7 + 0.7 * (i % 3), 1.82 - 0.52 * int(i / 3), 0.1), Vector3.ONE * 0.035, Color(0.85, 0.2, 0.2), 4, 6)
			_gable(k, 2.7, 0.7, 2.1, 0.35, Color(0.72, 0.36, 0.26), 2)
		"bench":
			for i in 3:
				k.box(Vector3(0, 0.45, -0.16 + i * 0.16), Vector3(1.7, 0.07, 0.14), k.vary(WOOD_L, 0.03))
			for i in 2:
				k.box(Vector3(0, 0.75 + i * 0.2, -0.27), Vector3(1.7, 0.14, 0.05), k.vary(WOOD_L, 0.03))
			for x in [-0.7, 0.7]:
				k.box(Vector3(x, 0.45, -0.22), Vector3(0.1, 1.0, 0.1), WOOD_D)
				k.box(Vector3(x, 0.2, 0.14), Vector3(0.1, 0.45, 0.1), WOOD_D)
		"crate":
			k.box(Vector3(0, 0.3, 0), Vector3(0.75, 0.6, 0.6), WOOD)
			for y in [0.1, 0.3, 0.5]:
				k.box(Vector3(0, y, 0), Vector3(0.82, 0.13, 0.67), k.vary(WOOD_L, 0.04))
			for i in 6:
				k.ball(Vector3(-0.24 + 0.24 * (i % 3), 0.6, -0.13 + 0.26 * int(i / 3)), Vector3.ONE * 0.14, k.vary(Color(0.9, 0.42, 0.22), 0.1), 5, 7)
		"barrel":
			k.tube([[Vector3(0, 0, 0), 0.28, 0.28, WOOD], [Vector3(0, 0.4, 0), 0.36, 0.36, WOOD_L], [Vector3(0, 0.82, 0), 0.28, 0.28, WOOD]], 11)
			for y in [0.18, 0.62]:
				k.cyl(Vector3(0, y, 0), 0.345, 0.345, 0.06, Color(0.35, 0.36, 0.4), 11)
		"pot":
			k.tube([[Vector3(0, 0, 0), 0.17, 0.17, Color(0.76, 0.42, 0.28)], [Vector3(0, 0.32, 0), 0.26, 0.26, Color(0.8, 0.46, 0.3)]], 10)
			for i in 5:
				_flower_head(k, Vector3(cos(i * 1.25) * 0.15, 0.5 + 0.07 * (i % 2), sin(i * 1.25) * 0.15), 0.12, [Color(0.95, 0.45, 0.5), Color(1, 0.8, 0.3), Color(0.85, 0.65, 0.95)][i % 3], Color(1, 0.95, 0.7), 6)
			k.ball(Vector3(0, 0.38, 0), Vector3(0.24, 0.13, 0.24), GREEN, 5, 8, 0.1)
		"hay":
			k.at(Vector3(0, 0.5, 0), Vector3(0, 0, PI / 2))
			k.tube([[Vector3(0, -0.5, 0), 0.5, 0.5, Color(0.85, 0.7, 0.36)], [Vector3(0, 0.5, 0), 0.5, 0.5, Color(0.92, 0.77, 0.42)]], 13)
			k.cyl(Vector3(0, 0.5, 0), 0.32, 0.32, 0.012, Color(0.78, 0.62, 0.3), 12)
			k.cyl(Vector3(0, -0.51, 0), 0.32, 0.32, 0.012, Color(0.78, 0.62, 0.3), 12)
		"umbul0", "umbul1", "umbul2":
			var uc: Color = [Color(0.93, 0.36, 0.32), Color(0.98, 0.76, 0.3), Color(0.32, 0.62, 0.72)][int(id.substr(5))]
			k.rod(Vector3.ZERO, Vector3(0, 3.4, 0), 0.05, 0.035, Color(0.78, 0.66, 0.4), 6)
			var pr := Vector3(0, 3.4, 0)
			for i in 5:
				var nx := Vector3(0.16 * (i + 1) + 0.03 * i * i, 3.4 + 0.42 * (i + 1) - 0.09 * i * i, 0)
				k.rod(pr, nx, 0.03, 0.02, Color(0.78, 0.66, 0.4), 5)
				pr = nx
			for i in 7:
				var y := 3.7 - i * 0.44
				k.sway = 0.12 + 0.09 * i
				k.sheet(Vector3(0.06, y - 0.44, 0), Vector3(0.62 - i * 0.05, y - 0.5, 0), Vector3(0.66 - i * 0.05, y, 0), Vector3(0.06, y, 0), uc if i % 2 == 0 else uc.lightened(0.45))
			k.sway = 0.0
		"panggung":
			k.box(Vector3(0, 0.25, 0), Vector3(4.6, 0.5, 2.6), WOOD)
			for i in 10:
				k.box(Vector3(-2.07 + i * 0.46, 0.52, 0), Vector3(0.44, 0.05, 2.6), k.vary(WOOD_L, 0.04))
			for x in [-2.1, 2.1]:
				k.rod(Vector3(x, 0.5, -1.1), Vector3(x, 3.3, -1.1), 0.08, 0.07, WOOD_D)
			k.box(Vector3(0, 3.2, -1.1), Vector3(4.6, 0.5, 0.1), Color(0.93, 0.36, 0.32))
			for i in 9:
				k.box(Vector3(-2.0 + i * 0.5, 2.88, -1.08), Vector3(0.36, 0.24, 0.05), Color(0.98, 0.8, 0.35) if i % 2 else Color(0.96, 0.92, 0.82), 0.2)
			k.rod(Vector3(-0.75, 0.5, -0.5), Vector3(-0.75, 2.0, -0.5), 0.06, 0.06, WOOD_D)
			k.rod(Vector3(0.75, 0.5, -0.5), Vector3(0.75, 2.0, -0.5), 0.06, 0.06, WOOD_D)
			k.rod(Vector3(-0.9, 2.0, -0.5), Vector3(0.9, 2.0, -0.5), 0.07, 0.07, WOOD_D)
			k.ball(Vector3(0, 1.3, -0.5), Vector3(0.55, 0.55, 0.09), Color(0.85, 0.62, 0.25), 8, 18)
			k.ball(Vector3(0, 1.3, -0.4), Vector3(0.14, 0.14, 0.08), Color(0.95, 0.75, 0.35), 6, 12)
			for i in 6:
				k.cyl(Vector3(-1.9 + (i % 3) * 0.3, 0.55, 0.5 + (i / 3) * 0.36), 0.12, 0.13, 0.2, Color(0.86, 0.64, 0.28), 10)
			k.rod(Vector3(1.35, 0.85, 0.45), Vector3(2.0, 0.85, 0.45), 0.2, 0.17, Color(0.55, 0.32, 0.18), 11)
		"moss_rock":
			k.ball(Vector3(0, 0.5, 0), Vector3(0.95, 0.85, 0.85), Color(0.6, 0.59, 0.57), 6, 9, 0.16, 0.3, true)
			k.ball(Vector3(0.75, 0.2, 0.35), Vector3(0.5, 0.42, 0.45), Color(0.56, 0.55, 0.54), 5, 7, 0.15, 0.3, true)
			k.ball(Vector3(-0.05, 1.0, 0), Vector3(0.75, 0.36, 0.66), Color(0.5, 0.62, 0.36), 5, 9, 0.12, 0.2, true)
		"log_pile":
			for q in [[0.18, -0.3], [0.18, 0.0], [0.18, 0.3], [0.45, -0.15], [0.45, 0.15], [0.72, 0.0]]:
				k.rod(Vector3(-0.75, q[0], q[1]), Vector3(0.75, q[0], q[1]), 0.15, 0.15, k.vary(WOOD, 0.04), 8)
				for sx in [-0.752, 0.752]:
					k.ball(Vector3(sx, q[0], q[1]), Vector3(0.012, 0.12, 0.12), Color(0.82, 0.66, 0.44), 4, 8)
		"log_seat":
			k.rod(Vector3(-0.75, 0.22, 0), Vector3(0.75, 0.22, 0), 0.24, 0.22, WOOD, 9)
			for sx in [-0.755, 0.755]:
				k.ball(Vector3(sx, 0.22, 0), Vector3(0.014, 0.2, 0.2), Color(0.82, 0.66, 0.44), 4, 9)
		"campfire":
			for i in 9:
				var a := TAU * i / 9.0
				k.ball(Vector3(cos(a) * 0.62, 0.1, sin(a) * 0.62), Vector3(0.18, 0.14, 0.16), k.vary(STONE, 0.05), 5, 7, 0.1, 0.2, true)
			for i in 5:
				var a := TAU * i / 5.0
				k.rod(Vector3(cos(a) * 0.45, 0.06, sin(a) * 0.45), Vector3(-cos(a) * 0.08, 0.5, -sin(a) * 0.08), 0.07, 0.05, WOOD_D, 6)
			k.kind = MeshKit.GLOW
			k.sway = 0.7
			for q in [[0.0, 0.0, 0.85, 0.2, Color(1, 0.5, 0.15)], [0.14, 0.08, 0.55, 0.13, Color(1, 0.68, 0.2)], [-0.13, 0.05, 0.6, 0.14, Color(1, 0.4, 0.12)], [0.0, 0.1, 0.45, 0.1, Color(1, 0.9, 0.5)]]:
				k.tube([[Vector3(q[0], 0.12, q[1]), q[3] * 0.7, q[3] * 0.7, q[4], 0, 0.0], [Vector3(q[0], 0.3, q[1]), q[3], q[3], q[4], 0, 0.3], [Vector3(q[0] * 0.5, 0.12 + q[2], q[1]), 0.01, 0.01, (q[4] as Color).lightened(0.3), 0, 1.0]], 7)
			k.sway = 0.0
			k.kind = MeshKit.PLAIN
		"tent":
			var tc := Color(0.93, 0.68, 0.34)
			for sx in [-1.0, 1.0]:
				k.sheet(Vector3(sx * 1.15, 0, 1.5), Vector3(sx * 1.15, 0, -1.5), Vector3(0, 1.75, -1.5), Vector3(0, 1.75, 1.5), tc if sx < 0 else tc.darkened(0.08))
				k.sheet(Vector3(sx * 1.15, 0, 1.5), Vector3(sx * 0.3, 0, 1.62), Vector3(0, 1.75, 1.5), Vector3(0, 1.75, 1.5), tc.lightened(0.1))
			k.tri(Vector3(1.15, 0, -1.5), Vector3(-1.15, 0, -1.5), Vector3(0, 1.75, -1.5), tc.darkened(0.15))
			k.rod(Vector3(0, 1.75, -1.6), Vector3(0, 1.75, 1.6), 0.03, 0.03, WOOD_D, 5)
			k.box(Vector3(0, 0.05, 0.1), Vector3(1.5, 0.1, 2.4), Color(0.5, 0.62, 0.72))
		"carved_stone":
			k.box(Vector3(0, 0.55, 0), Vector3(1.4, 1.5, 0.45), Color(0.56, 0.55, 0.54), 0.82)
			k.box(Vector3(0, 0.1, 0), Vector3(1.8, 0.35, 0.8), Color(0.48, 0.47, 0.47), 0.92)
			k.kind = MeshKit.GLOW
			var gl := Color(0.55, 0.85, 0.85)
			k.box(Vector3(0, 0.62, 0.235), Vector3(0.14, 0.5, 0.02), gl, 0.6)
			k.box(Vector3(0, 0.93, 0.225), Vector3(0.22, 0.08, 0.02), gl)
			for sx in [-0.36, 0.36]:
				for i in 3:
					k.box(Vector3(sx, 0.78 - i * 0.12, 0.23), Vector3(0.26 - 0.05 * i, 0.035, 0.02), gl)
			k.kind = MeshKit.PLAIN
		"beach_hut":
			k.box(Vector3(0, 0.12, 0), Vector3(4.4, 0.18, 3.4), WOOD_L)
			for x in [-1.8, 1.8]:
				for z in [-1.4, 1.4]:
					k.rod(Vector3(x, -0.2, z), Vector3(x, 2.5, z), 0.1, 0.08, WOOD)
			_hip(k, 5.2, 4.2, 0.7, 0.4, 2.4, 1.5, Color(0.8, 0.66, 0.38), 5)
			var cloth := Color(0.95, 0.5, 0.42)
			for i in 6:
				var t := i / 6.0
				var t2 := (i + 1) / 6.0
				var y := 1.5 - sin(PI * t) * 0.75
				var y2 := 1.5 - sin(PI * t2) * 0.75
				k.sheet(Vector3(-1.7 + 3.4 * t, y, -0.45 * sin(PI * t)), Vector3(-1.7 + 3.4 * t2, y2, -0.45 * sin(PI * t2)), Vector3(-1.7 + 3.4 * t2, y2, 0.45 * sin(PI * t2)), Vector3(-1.7 + 3.4 * t, y, 0.45 * sin(PI * t)), cloth if i % 2 else Color(0.98, 0.93, 0.82))
			k.box(Vector3(1.4, 0.42, -1.0), Vector3(0.55, 0.42, 0.55), WOOD)
			k.ball(Vector3(1.4, 0.78, -1.0), Vector3(0.17, 0.18, 0.17), Color(0.5, 0.66, 0.3), 6, 8)
		"ferry":
			for s in [-1.0, 1.0]:
				k.sheet(Vector3(s * 0.5, 0, 1.7), Vector3(s * 0.5, 0, -1.7), Vector3(s * 0.95, 0.72, -1.85), Vector3(s * 0.95, 0.72, 1.85), Color(0.25, 0.5, 0.68))
				k.sheet(Vector3(s * 0.5, 0, 1.7), Vector3(s * 0.95, 0.72, 1.85), Vector3(0, 1.0, 3.0), Vector3(0, 0.2, 2.5), Color(0.3, 0.56, 0.74))
				k.sheet(Vector3(s * 0.5, 0, -1.7), Vector3(s * 0.95, 0.72, -1.85), Vector3(0, 0.95, -2.7), Vector3(0, 0.15, -2.3), Color(0.3, 0.56, 0.74))
				k.rod(Vector3(s * 0.95, 0.72, -1.85), Vector3(s * 0.95, 0.72, 1.85), 0.06, 0.06, Color(0.96, 0.93, 0.85))
				k.rod(Vector3(s * 0.95, 0.72, 1.85), Vector3(0, 1.0, 3.0), 0.06, 0.05, Color(0.96, 0.93, 0.85))
				k.rod(Vector3(s * 0.95, 0.72, -1.85), Vector3(0, 0.95, -2.7), 0.06, 0.05, Color(0.96, 0.93, 0.85))
				# cadik
				k.rod(Vector3(s * 2.0, 0.1, -1.6), Vector3(s * 2.0, 0.1, 1.8), 0.09, 0.09, Color(0.85, 0.75, 0.5))
				for z in [-0.9, 1.1]:
					k.rod(Vector3(s * 0.8, 0.74, z), Vector3(s * 2.0, 0.14, z), 0.045, 0.045, WOOD_L)
			k.box(Vector3(0, 0.08, 0), Vector3(1.2, 0.08, 3.6), WOOD_L)
			for z in [-0.6, 0.9]:
				k.box(Vector3(0, 0.44, z), Vector3(1.6, 0.07, 0.4), WOOD_L)
			k.rod(Vector3(0, 0.1, 1.2), Vector3(0, 4.3, 1.2), 0.07, 0.045, WOOD)
			k.sway = 0.5
			k.sheet(Vector3(0, 0.95, 1.1), Vector3(0, 1.1, -1.7), Vector3(0, 2.4, -0.7), Vector3(0, 4.2, 1.1), Color(0.98, 0.94, 0.84))
			k.sheet(Vector3(0.012, 1.7, 1.1), Vector3(0.012, 1.75, -1.25), Vector3(0.012, 2.2, -0.9), Vector3(0.012, 2.25, 1.1), Color(0.93, 0.42, 0.34))
			k.sway = 0.0
		"boat":
			for s in [-1.0, 1.0]:
				k.sheet(Vector3(s * 0.32, 0, 1.3), Vector3(s * 0.32, 0, -1.3), Vector3(s * 0.62, 0.55, -1.4), Vector3(s * 0.62, 0.55, 1.4), Color(0.8, 0.32, 0.26))
				k.sheet(Vector3(s * 0.32, 0, 1.3), Vector3(s * 0.62, 0.55, 1.4), Vector3(0, 0.72, 2.2), Vector3(0, 0.15, 1.9), Color(0.86, 0.37, 0.3))
				k.sheet(Vector3(s * 0.32, 0, -1.3), Vector3(s * 0.62, 0.55, -1.4), Vector3(0, 0.72, -2.2), Vector3(0, 0.15, -1.9), Color(0.86, 0.37, 0.3))
				k.rod(Vector3(s * 0.62, 0.55, -1.4), Vector3(s * 0.62, 0.55, 1.4), 0.05, 0.05, Color(0.95, 0.92, 0.85))
			k.box(Vector3(0, 0.06, 0), Vector3(0.8, 0.06, 2.8), WOOD_L)
			for z in [-0.7, 0.6]:
				k.box(Vector3(0, 0.36, z), Vector3(1.05, 0.06, 0.32), WOOD_L)
		"scarecrow":
			k.rod(Vector3(0, -0.1, 0), Vector3(0, 1.9, 0), 0.05, 0.045, WOOD)
			k.rod(Vector3(-0.75, 1.35, 0), Vector3(0.75, 1.35, 0), 0.04, 0.04, WOOD)
			k.tube([[Vector3(0, 0.75, 0), 0.34, 0.22, Color(0.72, 0.3, 0.26)], [Vector3(0, 1.42, 0), 0.2, 0.14, Color(0.78, 0.35, 0.3)]], 9)
			k.ball(Vector3(0, 1.68, 0), Vector3(0.21, 0.23, 0.2), Color(0.9, 0.78, 0.52), 7, 9)
			k.tube([[Vector3(0, 1.78, 0), 0.44, 0.44, Color(0.85, 0.7, 0.38)], [Vector3(0, 2.12, 0), 0.02, 0.02, Color(0.92, 0.78, 0.45)]], 12)
			for x in [-0.08, 0.08]:
				k.ball(Vector3(x, 1.7, 0.19), Vector3.ONE * 0.03, Color(0.1, 0.08, 0.08), 4, 5)
			for s in [-1.0, 1.0]:
				k.rod(Vector3(s * 0.2, 1.35, 0), Vector3(s * 0.62, 1.33, 0), 0.12, 0.1, Color(0.72, 0.3, 0.26), 7)
				for i in 4:
					k.blade(Vector3(s * 0.62, 1.33, 0), Vector3(s, -0.3 + 0.25 * i, 0.2 * (i - 1.5)), 0.22, 0.025, 0.04, Color(0.92, 0.8, 0.45), 2)
		"shrine":
			for i in 3:
				k.cyl(Vector3(0, i * 0.3, 0), 5.2 - i * 0.8, 5.0 - i * 0.8, 0.3, k.vary(Color(0.52, 0.55, 0.54), 0.04), 16)
			for i in 6:
				var a := TAU * i / 6.0
				var p := Vector3(cos(a) * 3.1, 0.9, sin(a) * 3.1)
				var h := 3.2 if i % 3 else 2.0
				k.box(p + Vector3(0, 0.15, 0), Vector3(0.95, 0.3, 0.95), Color(0.5, 0.52, 0.5))
				k.tube([[p, 0.34, 0.34, Color(0.62, 0.64, 0.6)], [p + Vector3(0, h, 0), 0.28, 0.28, Color(0.68, 0.7, 0.66)]], 9)
				if i % 3:
					k.box(p + Vector3(0, h + 0.12, 0), Vector3(0.85, 0.26, 0.85), Color(0.6, 0.62, 0.6))
				k.ball(p + Vector3(0.2, 0.5, 0.2), Vector3(0.24, 0.32, 0.22), Color(0.35, 0.52, 0.28), 5, 7, 0.15)
			k.box(Vector3(0, 1.3, 0), Vector3(1.7, 0.8, 1.7), Color(0.55, 0.58, 0.57), 0.85)
			_crystal(k, Vector3(0, 1.7, 0), Vector3.UP, 1.3, Color(0.4, 0.9, 0.85))
			for i in 4:
				_crystal(k, Vector3(cos(i * 1.57) * 0.4, 1.68, sin(i * 1.57) * 0.4), Vector3(cos(i * 1.57) * 0.5, 1, sin(i * 1.57) * 0.5), 0.55, Color(0.5, 0.95, 0.9))
		"gate": # gerbang tambang tertutup, lebar 8
			for x in [-4.0, 4.0]:
				k.box(Vector3(x, 1.7, 0), Vector3(0.5, 3.8, 0.5), WOOD_D)
			k.box(Vector3(0, 3.6, 0), Vector3(9.2, 0.45, 0.5), WOOD)
			k.box(Vector3(0, 3.0, 0.1), Vector3(2.6, 0.7, 0.12), WOOD_L)
		"gate_bars":
			for i in 11:
				k.box(Vector3(-3.6 + i * 0.72, 1.3, 0), Vector3(0.55, 2.7, 0.12), k.vary(WOOD, 0.05))
			k.at(Vector3(0, 1.3, 0.12), Vector3(0, 0, 0.32))
			k.box(Vector3.ZERO, Vector3(8.0, 0.32, 0.1), WOOD_D)
		"windmill":
			k.tube([[Vector3(0, -0.3, 0), 2.1, 2.1, Color(0.62, 0.58, 0.54)], [Vector3(0, 0.8, 0), 1.95, 1.95, Color(0.66, 0.62, 0.57)]], 10)
			k.tube([[Vector3(0, 0.8, 0), 1.85, 1.85, Color(0.95, 0.9, 0.8)], [Vector3(0, 6.2, 0), 1.25, 1.25, Color(0.97, 0.93, 0.84)]], 10)
			k.tube([[Vector3(0, 6.0, 0), 1.6, 1.6, Color(0.7, 0.33, 0.25)], [Vector3(0, 7.7, 0), 0.05, 0.05, Color(0.78, 0.4, 0.3)]], 10)
			k.box(Vector3(0, 1.4, 1.75), Vector3(1.0, 2.0, 0.25), WOOD_D)
			k.kind = MeshKit.LAMP
			k.box(Vector3(0, 4.0, 1.5), Vector3(0.6, 0.8, 0.15), Color(0.95, 0.82, 0.52))
		"blades":
			k.ball(Vector3.ZERO, Vector3(0.28, 0.28, 0.35), WOOD_D, 6, 8)
			for i in 4:
				k.at(Vector3.ZERO, Vector3(0, 0, i * PI / 2))
				k.box(Vector3(0, 1.8, 0.05), Vector3(0.12, 3.5, 0.08), WOOD)
				k.box(Vector3(0.38, 2.1, 0.02), Vector3(0.66, 2.6, 0.04), Color(0.96, 0.92, 0.82))
				for j in 5:
					k.box(Vector3(0.38, 1.0 + j * 0.55, 0.05), Vector3(0.7, 0.05, 0.05), WOOD_L)
		"lighthouse":
			k.tube([[Vector3(0, -0.6, 0), 3.0, 3.0, STONE.darkened(0.1)], [Vector3(0, 0.9, 0), 2.6, 2.6, STONE]], 14)
			for i in 6:
				var c := Color(0.96, 0.94, 0.9) if i % 2 == 0 else Color(0.82, 0.28, 0.24)
				var r0 := 2.0 - i * 0.16
				k.tube([[Vector3(0, 0.9 + i * 1.7, 0), r0, r0, c], [Vector3(0, 0.9 + (i + 1) * 1.7, 0), r0 - 0.16, r0 - 0.16, c]], 14, false, false)
			k.cyl(Vector3(0, 11.0, 0), 1.65, 1.65, 0.2, Color(0.3, 0.3, 0.34), 14)
			for i in 10:
				var a := TAU * i / 10.0
				k.rod(Vector3(cos(a) * 1.5, 11.2, sin(a) * 1.5), Vector3(cos(a) * 1.5, 11.9, sin(a) * 1.5), 0.04, 0.04, Color(0.3, 0.3, 0.34), 4)
			k.tube([[Vector3(0, 12.9, 0), 1.25, 1.25, Color(0.82, 0.28, 0.24)], [Vector3(0, 14.0, 0), 0.05, 0.05, Color(0.7, 0.2, 0.18)]], 12)
			k.box(Vector3(0, 1.7, 1.95), Vector3(1.1, 2.0, 0.35), WOOD_D)
			k.kind = MeshKit.LAMP
			k.cyl(Vector3(0, 11.2, 0), 0.9, 0.9, 1.7, Color(1, 0.87, 0.55), 10)
		"plank_bridge", "broken_bridge":
			var L := 15.0
			for s in [-1.0, 1.0]:
				k.box(Vector3(0, -0.1, s * 1.5), Vector3(L, 0.24, 0.24), WOOD_D)
				for i in 6:
					var x := -L * 0.5 + 0.3 + i * (L - 0.6) / 5.0
					if id == "broken_bridge" and (i == 2 or i == 3):
						continue
					k.box(Vector3(x, 0.05, s * 1.62), Vector3(0.2, 2.1, 0.2), WOOD)
					k.box(Vector3(x, -1.8, s * 1.62), Vector3(0.24, 3.2, 0.24), WOOD_D)
				if id == "plank_bridge":
					k.box(Vector3(0, 0.95, s * 1.62), Vector3(L, 0.13, 0.13), WOOD_L)
					k.box(Vector3(0, 0.5, s * 1.62), Vector3(L, 0.09, 0.09), WOOD_L)
			for i in 34:
				if id == "broken_bridge" and i > 9 and i < 25:
					continue
				k.box(Vector3(-L * 0.5 + 0.22 + i * 0.44, 0.08, 0), Vector3(0.4, 0.1, 3.4), k.vary(WOOD_L, 0.06))
		"dock":
			for i in 40:
				k.box(Vector3(0, 0.0, i * 0.46), Vector3(3.0, 0.1, 0.42), k.vary(WOOD_L, 0.06))
			for i in 7:
				for x in [-1.4, 1.4]:
					k.rod(Vector3(x, -3.4, 0.4 + i * 2.9), Vector3(x, 0.55, 0.4 + i * 2.9), 0.14, 0.13, WOOD_D, 7)
		"greenhouse":
			for x in [-7.2, 7.2]:
				k.box(Vector3(x, 0.25, 0), Vector3(0.3, 0.6, 10.6), STONE)
			k.box(Vector3(0, 0.25, -5.3), Vector3(14.6, 0.6, 0.3), STONE)
			for s in [-1.0, 1.0]:
				k.box(Vector3(s * 4.3, 0.25, 5.3), Vector3(6.0, 0.6, 0.3), STONE)
			for i in 6:
				var x := -7.2 + i * 2.88
				for z in [-5.3, 5.3]:
					k.box(Vector3(x, 1.6, z), Vector3(0.12, 3.2, 0.12), Color(0.93, 0.95, 0.93))
				k.rod(Vector3(x, 3.2, -5.3), Vector3(x, 5.0, 0), 0.06, 0.06, Color(0.93, 0.95, 0.93), 4)
				k.rod(Vector3(x, 3.2, 5.3), Vector3(x, 5.0, 0), 0.06, 0.06, Color(0.93, 0.95, 0.93), 4)
			for z in [-5.3, 5.3]:
				k.rod(Vector3(-7.2, 3.2, z), Vector3(7.2, 3.2, z), 0.07, 0.07, Color(0.93, 0.95, 0.93), 4)
			k.rod(Vector3(-7.2, 5.0, 0), Vector3(7.2, 5.0, 0), 0.08, 0.08, Color(0.93, 0.95, 0.93), 4)
		"stall":
			for x in [-1.3, 1.3]:
				for z in [-0.7, 0.7]:
					k.rod(Vector3(x, 0, z), Vector3(x, 2.3 if z < 0 else 2.0, z), 0.05, 0.05, WOOD_D)
			k.box(Vector3(0, 0.45, 0.35), Vector3(2.7, 0.9, 0.8), WOOD_L)
			_awning(k, Vector3(0, 2.3, -0.8), 2.9, 1.9, 0.45, Color(0.85, 0.35, 0.3))
			for i in 10:
				k.ball(Vector3(-1.1 + 0.245 * i, 0.98, 0.3 + 0.2 * (i % 2)), Vector3.ONE * 0.13, [Color(0.9, 0.3, 0.25), Color(0.95, 0.7, 0.25), Color(0.5, 0.75, 0.35), Color(0.55, 0.3, 0.6)][i % 4], 5, 7)
		"lantern_row":
			for i in 9:
				var x := -6.0 + i * 1.5
				var y := 3.3 - 0.5 * sin(PI * i / 8.0)
				if i < 8:
					k.rod(Vector3(x, y, 0), Vector3(x + 1.5, 3.3 - 0.5 * sin(PI * (i + 1) / 8.0), 0), 0.015, 0.015, WOOD_D, 3)
				k.kind = MeshKit.GLOW
				k.ball(Vector3(x, y - 0.24, 0), Vector3(0.17, 0.2, 0.17), [Color(0.95, 0.35, 0.25), Color(1, 0.75, 0.3), Color(0.95, 0.55, 0.7)][i % 3], 6, 9)
				k.kind = MeshKit.PLAIN
			for x in [-6.1, 6.1]:
				k.rod(Vector3(x, 0, 0), Vector3(x, 3.5, 0), 0.07, 0.06, WOOD)
	return k.commit(mat())

static func _awning(k: MeshKit, p: Vector3, w: float, d: float, drop: float, c: Color) -> void:
	var n := 8
	for i in n:
		var x0 := p.x - w * 0.5 + w * i / n
		var x1 := x0 + w / n
		var cc := c if i % 2 == 0 else Color(0.98, 0.95, 0.88)
		k.sheet(Vector3(x0, p.y - drop, p.z + d), Vector3(x1, p.y - drop, p.z + d), Vector3(x1, p.y, p.z), Vector3(x0, p.y, p.z), cc)
		k.sheet(Vector3(x0, p.y - drop - 0.2, p.z + d), Vector3(x1, p.y - drop - 0.2, p.z + d), Vector3(x1, p.y - drop, p.z + d), Vector3(x0, p.y - drop, p.z + d), cc.darkened(0.08))

## Atap pelana bergenteng, bubungan sepanjang X. y = tinggi tepi, rise = tinggi atap.
static func _gable(k: MeshKit, w: float, d: float, y: float, rise: float, c: Color, rows: int, origin: Vector3 = Vector3.ZERO) -> void:
	var keep := k.xf
	var half := d * 0.5
	var ang := atan2(rise, half)
	var slope := sqrt(half * half + rise * rise)
	var segs := maxi(3, int(w / 0.75))
	for s in [1.0, -1.0]:
		for r in rows:
			var t := (r + 0.5) / rows
			var pos := Vector3(0, y + rise * t + 0.05, s * half * (1.0 - t))
			for i in segs:
				var x := -w * 0.5 + w * (i + 0.5) / segs
				k.xf = keep * Transform3D(Basis.from_euler(Vector3(s * (ang - 0.07), 0, 0)), origin + pos + Vector3(x, 0, 0))
				k.box(Vector3.ZERO, Vector3(w / segs * 0.97, 0.1, slope / rows * 1.2), k.vary(c, 0.045))
	k.xf = keep
	k.rod(origin + Vector3(-w * 0.5 - 0.05, y + rise + 0.1, 0), origin + Vector3(w * 0.5 + 0.05, y + rise + 0.1, 0), 0.13, 0.13, c.darkened(0.2), 7)
	# papan tepi
	for x in [-w * 0.5, w * 0.5]:
		for s in [-1.0, 1.0]:
			k.rod(origin + Vector3(x, y - 0.05, s * half * 1.02), origin + Vector3(x, y + rise, 0), 0.07, 0.07, WOOD_D, 4)

## Atap limas (joglo/kandang)
static func _hip(k: MeshKit, w0: float, d0: float, w1: float, d1: float, y: float, rise: float, c: Color, rows: int) -> void:
	for r in rows:
		var a := float(r) / rows
		var b := float(r + 1) / rows
		var wa := lerpf(w0, w1, a) * 0.5
		var wb := lerpf(w0, w1, b) * 0.5
		var da := lerpf(d0, d1, a) * 0.5
		var db := lerpf(d0, d1, b) * 0.5
		var ya := y + rise * a
		var yb := y + rise * b
		var lip := 0.08
		var cc := k.vary(c, 0.035)
		k.quad(Vector3(-wa, ya, da), Vector3(wa, ya, da), Vector3(wb, yb + lip, db), Vector3(-wb, yb + lip, db), cc)
		k.quad(Vector3(wa, ya, -da), Vector3(-wa, ya, -da), Vector3(-wb, yb + lip, -db), Vector3(wb, yb + lip, -db), cc)
		k.quad(Vector3(wa, ya, da), Vector3(wa, ya, -da), Vector3(wb, yb + lip, -db), Vector3(wb, yb + lip, db), cc.darkened(0.05))
		k.quad(Vector3(-wa, ya, -da), Vector3(-wa, ya, da), Vector3(-wb, yb + lip, db), Vector3(-wb, yb + lip, -db), cc.darkened(0.05))
		k.quad(Vector3(-wa, ya, -da), Vector3(wa, ya, -da), Vector3(wa, ya, da), Vector3(-wa, ya, da), c.darkened(0.45))

# ===========================================================================
# Bangunan. Depan = +Z, pusat di lantai.
# ===========================================================================
static func _window(k: MeshKit, p: Vector3, yaw: float, w: float = 0.95, h: float = 1.0, flower: bool = true, shutter: Color = Color(0.35, 0.55, 0.5)) -> void:
	var keep := k.xf
	k.xf = keep * Transform3D(Basis.from_euler(Vector3(0, yaw, 0)), p)
	k.kind = MeshKit.LAMP
	k.box(Vector3(0, 0, 0.02), Vector3(w, h, 0.06), Color(0.72, 0.84, 0.88))
	k.kind = MeshKit.PLAIN
	for x in [-w * 0.5, w * 0.5, 0.0]:
		k.box(Vector3(x, 0, 0.06), Vector3(0.08, h + 0.12, 0.08), WOOD_L)
	for y in [-h * 0.5, h * 0.5, 0.0]:
		k.box(Vector3(0, y, 0.06), Vector3(w + 0.12, 0.08, 0.08), WOOD_L)
	for s in [-1.0, 1.0]:
		k.box(Vector3(s * (w * 0.5 + 0.23), 0, 0.05), Vector3(0.34, h + 0.05, 0.06), shutter)
		for i in 4:
			k.box(Vector3(s * (w * 0.5 + 0.23), -h * 0.34 + i * h * 0.23, 0.09), Vector3(0.26, 0.05, 0.03), shutter.darkened(0.15))
	if flower:
		k.box(Vector3(0, -h * 0.5 - 0.18, 0.2), Vector3(w + 0.1, 0.2, 0.26), WOOD)
		for i in 6:
			k.ball(Vector3(-w * 0.42 + i * w * 0.17, -h * 0.5 - 0.02, 0.2 + 0.05 * (i % 2)), Vector3.ONE * 0.1, [Color(0.95, 0.4, 0.45), Color(1, 0.8, 0.35), Color(0.45, 0.66, 0.32)][i % 3], 4, 6)
	k.xf = keep

static func _door(k: MeshKit, p: Vector3, c: Color) -> void:
	k.box(p + Vector3(0, 1.05, 0.03), Vector3(1.1, 2.1, 0.1), c)
	for x in [-0.3, 0.0, 0.3]:
		k.box(p + Vector3(x, 1.05, 0.09), Vector3(0.26, 1.95, 0.03), k.vary(c.lightened(0.07), 0.02))
	for x in [-0.63, 0.63]:
		k.box(p + Vector3(x, 1.1, 0.06), Vector3(0.16, 2.3, 0.18), WOOD_D)
	k.box(p + Vector3(0, 2.25, 0.06), Vector3(1.5, 0.18, 0.2), WOOD_D)
	k.ball(p + Vector3(0.38, 1.0, 0.13), Vector3.ONE * 0.055, Color(0.95, 0.78, 0.3), 5, 7)
	k.box(p + Vector3(0, 0.03, 0.45), Vector3(1.7, 0.18, 0.75), STONE)

static func _walls(k: MeshKit, w: float, d: float, h: float, rise: float, wall: Color, base: float = 0.4) -> void:
	# pondasi batu
	k.box(Vector3(0, base * 0.5 - 0.3, 0), Vector3(w + 0.24, base + 0.6, d + 0.24), STONE.darkened(0.1))
	var nb := int(w / 0.7)
	for i in nb:
		for s in [-1.0, 1.0]:
			k.box(Vector3(-w * 0.5 + (i + 0.5) * w / nb, base * 0.5, s * (d * 0.5 + 0.13)), Vector3(w / nb * 0.9, base * 0.85, 0.08), k.vary(STONE, 0.06))
	k.box(Vector3(0, base + (h - base) * 0.5, 0), Vector3(w, h - base, d), wall)
	# segitiga dinding samping
	for s in [-1.0, 1.0]:
		var x: float = s * w * 0.5
		if s > 0:
			k.tri(Vector3(x, h, d * 0.5), Vector3(x, h, -d * 0.5), Vector3(x, h + rise, 0), wall.darkened(0.03))
		else:
			k.tri(Vector3(x, h, -d * 0.5), Vector3(x, h, d * 0.5), Vector3(x, h + rise, 0), wall.darkened(0.03))
	# rangka kayu
	for x in [-w * 0.5, w * 0.5]:
		for z in [-d * 0.5, d * 0.5]:
			k.box(Vector3(x, h * 0.5 + base * 0.5, z), Vector3(0.24, h - base, 0.24), WOOD_D)
	for s in [-1.0, 1.0]:
		k.box(Vector3(0, h - 0.08, s * d * 0.5), Vector3(w + 0.1, 0.2, 0.26), WOOD_D)
		k.box(Vector3(s * w * 0.5, h - 0.08, 0), Vector3(0.26, 0.2, d + 0.1), WOOD_D)
		k.box(Vector3(s * w * 0.5, h + rise * 0.45, 0), Vector3(0.22, rise * 0.9, 0.18), WOOD_D)

static func house(id: String, w: float, d: float, h: float, wall: Color, roof: Color, opt: Dictionary = {}) -> ArrayMesh:
	return cached("house_%s" % id, _house.bind(w, d, h, wall, roof, opt))

static func _house(w: float, d: float, h: float, wall: Color, roof: Color, opt: Dictionary) -> ArrayMesh:
	var k := MeshKit.new(int(w * 13 + d * 7))
	var rise := d * 0.42
	_walls(k, w, d, h, rise, wall)
	_gable(k, w + 1.0, d + 1.3, h - 0.28, rise + 0.3, roof, 6)
	var dx := float(opt.get("door", 0.0))
	_door(k, Vector3(dx, 0.1, d * 0.5), opt.get("door_col", Color(0.5, 0.3, 0.2)))
	var sh: Color = opt.get("shutter", Color(0.35, 0.55, 0.5))
	for fx in ([-0.31, 0.31] if absf(dx) < 0.6 else [-signf(dx) * 0.12, -signf(dx) * 0.34]):
		_window(k, Vector3(w * float(fx), h * 0.56, d * 0.5), 0.0, 0.9, 0.95, true, sh)
	for s in [-1.0, 1.0]:
		_window(k, Vector3(s * w * 0.5, h * 0.56, 0), s * PI / 2, 0.9, 0.95, false, sh)
		_window(k, Vector3(s * w * 0.24, h * 0.56, -d * 0.5), PI, 0.9, 0.95, false, sh)
	if opt.get("chimney", true):
		var cx := -w * 0.28
		k.box(Vector3(cx, h + rise * 0.75, -d * 0.18), Vector3(0.75, rise + 1.3, 0.75), Color(0.66, 0.42, 0.34))
		k.box(Vector3(cx, h + rise * 1.25 + 0.65, -d * 0.18), Vector3(0.92, 0.18, 0.92), STONE)
	if opt.get("porch", false):
		for x in [-1.5, 1.5]:
			k.box(Vector3(dx + x, 1.35, d * 0.5 + 1.75), Vector3(0.18, 2.6, 0.18), WOOD)
		k.box(Vector3(dx, 0.06, d * 0.5 + 1.0), Vector3(3.5, 0.2, 2.0), WOOD_L)
		_porch_roof(k, Vector3(dx, 2.65, d * 0.5 + 0.05), 3.9, 2.2, 0.55, roof)
	if opt.get("awning", false):
		_awning(k, Vector3(0, h - 0.25, d * 0.5 + 0.1), w + 0.2, 1.7, 0.5, Color(0.85, 0.35, 0.3))
	if opt.has("wing"):
		var ww := float(opt["wing"])
		var keep := k.xf
		k.xf = keep * Transform3D(Basis.IDENTITY, Vector3(-w * 0.5 - ww * 0.5 + 0.1, 0, -0.4))
		_walls(k, ww, d * 0.72, h * 0.82, d * 0.3, wall.lightened(0.04))
		_gable(k, ww + 0.5, d * 0.72 + 1.0, h * 0.82 - 0.25, d * 0.3 + 0.25, roof, 5)
		_window(k, Vector3(0, h * 0.48, d * 0.36), 0.0, 0.95, 0.95, true, sh)
		k.xf = keep
	if opt.has("tower"):
		var keep2 := k.xf
		k.xf = keep2 * Transform3D(Basis.IDENTITY, Vector3(w * 0.5 + 0.9, 0, -0.5))
		k.box(Vector3(0, 0.1, 0), Vector3(3.2, 1.0, 3.2), STONE)
		k.box(Vector3(0, h * 0.8 + 0.2, 0), Vector3(2.9, h * 1.6, 2.9), wall)
		for x in [-1.45, 1.45]:
			for z in [-1.45, 1.45]:
				k.box(Vector3(x, h * 0.8 + 0.2, z), Vector3(0.22, h * 1.6, 0.22), WOOD_D)
		_window(k, Vector3(0, h * 0.5, 1.45), 0.0, 0.9, 1.0, true, sh)
		_window(k, Vector3(0, h * 1.25, 1.45), 0.0, 0.9, 1.0, true, sh)
		_hip(k, 4.1, 4.1, 0.2, 0.2, h * 1.6 + 0.1, 2.3, roof, 5)
		k.xf = keep2
	return k.commit(mat())

static func _porch_roof(k: MeshKit, p: Vector3, w: float, d: float, drop: float, c: Color) -> void:
	var keep := k.xf
	for r in 3:
		var t := (r + 0.5) / 3.0
		for i in 5:
			k.xf = keep * Transform3D(Basis.from_euler(Vector3(atan2(drop, d) - 0.05, 0, 0)), p + Vector3(-w * 0.5 + w * (i + 0.5) / 5.0, -drop * t, d * t))
			k.box(Vector3.ZERO, Vector3(w / 5 * 0.97, 0.1, d / 3 * 1.2), k.vary(c, 0.04))
	k.xf = keep

## Balai desa: pendopo joglo
static func joglo() -> ArrayMesh:
	return cached("joglo", func():
		var k := MeshKit.new(21)
		var roof := Color(0.66, 0.36, 0.26)
		k.box(Vector3(0, 0.05, 0), Vector3(13.0, 0.9, 10.5), STONE)
		k.box(Vector3(0, 0.52, 0), Vector3(12.4, 0.08, 9.9), Color(0.78, 0.55, 0.42))
		k.box(Vector3(0, -0.05, 5.7), Vector3(4.4, 0.45, 1.0), STONE.lightened(0.05))
		k.box(Vector3(0, 0.2, 5.35), Vector3(3.8, 0.4, 0.6), STONE.lightened(0.08))
		for x in [-5.6, -2.8, 2.8, 5.6]:
			for z in [-4.3, 4.3]:
				k.box(Vector3(x, 0.7, z), Vector3(0.5, 0.3, 0.5), STONE.darkened(0.15))
				k.box(Vector3(x, 2.3, z), Vector3(0.26, 3.0, 0.26), WOOD)
		for x in [-2.0, 2.0]:
			for z in [-1.6, 1.6]:
				k.box(Vector3(x, 2.8, z), Vector3(0.36, 4.4, 0.36), WOOD_D)
		k.box(Vector3(0, 2.0, -3.6), Vector3(9.5, 2.9, 1.4), Color(0.88, 0.76, 0.56))
		for x in [-3.0, 0.0, 3.0]:
			_window(k, Vector3(x, 2.1, -2.9), 0.0, 1.0, 1.3, false, Color(0.55, 0.35, 0.22))
		_hip(k, 14.2, 11.6, 7.0, 5.4, 3.6, 1.5, roof, 5)
		_hip(k, 7.0, 5.4, 3.4, 0.5, 5.1, 2.7, roof.lightened(0.04), 5)
		k.box(Vector3(0, 7.95, 0), Vector3(3.8, 0.26, 0.4), roof.darkened(0.25))
		for x in [-1.9, 1.9]:
			k.ball(Vector3(x, 8.15, 0), Vector3(0.16, 0.3, 0.16), Color(0.95, 0.78, 0.35), 5, 7)
		k.kind = MeshKit.LAMP
		for x in [-3.8, 3.8]:
			k.ball(Vector3(x, 3.0, 4.3), Vector3(0.22, 0.28, 0.22), Color(1, 0.84, 0.5), 6, 9)
		return k.commit(mat()))

static func barn(id: String, w: float, d: float, wall: Color) -> ArrayMesh:
	return cached("barn_" + id, func():
		var k := MeshKit.new(31)
		_walls(k, w, d, 2.6, d * 0.42, wall, 0.25)
		for i in int(w / 0.5):
			k.box(Vector3(-w * 0.5 + 0.25 + i * 0.5, 1.4, d * 0.5 + 0.02), Vector3(0.46, 2.2, 0.05), k.vary(wall, 0.03))
		_gable(k, w + 0.8, d + 1.1, 2.35, d * 0.42 + 0.3, Color(0.8, 0.66, 0.38), 6)
		k.box(Vector3(0, 1.1, d * 0.5 + 0.08), Vector3(1.9, 2.0, 0.08), WOOD_L)
		for s in [-1.0, 1.0]:
			k.rod(Vector3(-0.85 * s, 0.2, d * 0.5 + 0.15), Vector3(0.85 * s, 2.0, d * 0.5 + 0.15), 0.06, 0.06, Color(0.95, 0.93, 0.88), 4)
			k.box(Vector3(s * 0.98, 1.1, d * 0.5 + 0.12), Vector3(0.12, 2.1, 0.1), Color(0.95, 0.93, 0.88))
		k.box(Vector3(0, 2.13, d * 0.5 + 0.12), Vector3(2.1, 0.12, 0.1), Color(0.95, 0.93, 0.88))
		return k.commit(mat()))

static func soil() -> ArrayMesh:
	return cached("soil", func():
		var k := MeshKit.new(2)
		for i in 4:
			var z := -0.57 + i * 0.38
			k.tube([[Vector3(-0.78, 0.0, z), 0.09, 0.2, Color(1, 1, 1)], [Vector3(-0.72, 0.03, z), 0.13, 0.2, Color(1, 1, 1)], [Vector3(0.72, 0.03, z), 0.13, 0.2, Color(1, 1, 1)], [Vector3(0.78, 0.0, z), 0.09, 0.2, Color(1, 1, 1)]], 7)
		k.box(Vector3(0, -0.02, 0), Vector3(1.62, 0.09, 1.62), Color(0.9, 0.9, 0.9))
		return k.commit(mat()))

## Lepas simpanan sebelum mesin grafis ditutup
static func release() -> void:
	_cache.clear()
	_mat = null
	_mat_char = null
