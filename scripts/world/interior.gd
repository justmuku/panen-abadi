class_name Interior
extends Node3D
## Ruangan dalam bangunan. Diletakkan jauh di luar peta; dinding hanya terlihat dari dalam,
## jadi kamera bebas mengintip dari luar seperti rumah boneka.

const Z := -600.0
const ORIGIN := {"rumah": Vector3(0, 0, Z), "toko": Vector3(70, 0, Z), "balai": Vector3(140, 0, Z)}

var id := ""
var w := 8.0
var d := 7.0
var h := 3.1
var markers: Array = []           # [jenis, Vector2 dunia, jangkauan, label, ikon]
var fixed: Array = []             # Rect2 lokal perabot bawaan, tidak boleh ditimpa
var pieces: Array = []            # simpul perabot pemain, urut sama dengan GameState.furni
var lights: Array = []

func build(p_id: String) -> void:
	id = p_id
	position = ORIGIN[id]
	rebuild()

func entry() -> Vector3:
	return position + Vector3(0, 0.05, d * 0.5 - 1.3)

func rebuild() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	markers.clear()
	fixed.clear()
	pieces.clear()
	lights.clear()
	match id:
		"rumah": _home()
		"toko": _shop()
		"balai": _hall()
	markers.append(["door", Vector2(position.x, position.z + d * 0.5 - 0.5), 1.35, "Keluar", "home"])

func _solid(p: Vector3, s: Vector3, yaw: float = 0.0, parent: Node3D = self) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.collision_layer = 2
	b.collision_mask = 0
	b.position = p
	b.rotation.y = yaw
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = s
	cs.shape = bs
	b.add_child(cs)
	parent.add_child(b)
	return b

func _put(m: Mesh, p: Vector3, yaw: float = 0.0) -> MeshInstance3D:
	var n := Models.node(m, p, yaw)
	add_child(n)
	return n

func _fix(x: float, z: float, sx: float, sz: float, sy: float = 1.0) -> void:
	fixed.append(Rect2(x - sx * 0.5, z - sz * 0.5, sx, sz))
	if sy > 0.0:
		_solid(Vector3(x, sy * 0.5, z), Vector3(sx, sy, sz))

func _lamp(p: Vector3, c: Color, e: float, r: float) -> void:
	if Boot.plain("lampu"):
		return
	var l := OmniLight3D.new()
	l.position = p
	l.light_color = c
	l.light_energy = e
	l.omni_range = r
	add_child(l)
	lights.append(l)

## Lantai papan, tiga dinding penuh, dan dinding depan. Semua menghadap ke dalam.
func _room(wall: Color, floor_c: Color, brick: bool = false) -> void:
	var k := MeshKit.new(17)
	var hw := w * 0.5
	var hd := d * 0.5
	var n := int(ceil(d / 0.42))
	for i in n:
		var z0 := -hd + d * i / n
		var z1 := -hd + d * (i + 1) / n
		var x := -hw
		var j := i
		while x < hw - 0.01:
			var x1 := minf(hw, x + (0.84 if brick else (2.2 if (j % 2 == 0 or x > -hw) else 1.1)))
			k.quad(Vector3(x, 0, z1), Vector3(x1, 0, z1), Vector3(x1, 0, z0), Vector3(x, 0, z0), k.vary(floor_c, 0.035))
			x = x1
	for s in 4:
		var len := w if s % 2 == 0 else d
		var off := hd if s % 2 == 0 else hw
		k.xf = Transform3D(Basis(Vector3.UP, s * PI * 0.5), Vector3.ZERO) * Transform3D(Basis.IDENTITY, Vector3(0, 0, -off))
		var hl := len * 0.5
		_panel(k, 0, h * 0.5, len, h, 0.0, wall)
		_panel(k, 0, 0.42, len, 0.84, 0.01, wall.darkened(0.16))
		_panel(k, 0, 0.88, len, 0.09, 0.03, Models.WOOD_L)
		_panel(k, 0, 0.09, len, 0.18, 0.03, Models.WOOD)
		_panel(k, 0, h - 0.1, len, 0.2, 0.03, Models.WOOD)
		for i in int(len / 0.5):
			_panel(k, -hl + 0.25 + i * 0.5, 0.5, 0.025, 0.66, 0.02, wall.darkened(0.28))
		for e in [-1.0, 1.0]:
			_panel(k, e * (hl - 0.1), h * 0.5, 0.2, h, 0.04, Models.WOOD)
	k.reset()
	_put(k.commit(Models.mat_char()), Vector3.ZERO)
	var body := _solid(Vector3(0, -0.25, 0), Vector3(w + 2, 0.5, d + 2))
	body.collision_layer = 1
	for q in [[Vector3(0, 1.5, -hd - 0.2), Vector3(w + 1, 3, 0.4)], [Vector3(0, 1.5, hd + 0.2), Vector3(w + 1, 3, 0.4)], [Vector3(-hw - 0.2, 1.5, 0), Vector3(0.4, 3, d + 1)], [Vector3(hw + 0.2, 1.5, 0), Vector3(0.4, 3, d + 1)]]:
		_solid(q[0], q[1])
	_exit_door(Vector3(0, 0, hd))
	# keset di pintu
	var m := MeshKit.new(3)
	m.box(Vector3(0, 0.012, 0), Vector3(1.5, 0.024, 0.8), Color(0.62, 0.46, 0.28))
	m.box(Vector3(0, 0.016, 0), Vector3(1.3, 0.026, 0.62), Color(0.75, 0.6, 0.38))
	m.kind = MeshKit.GLOW
	m.tri(Vector3(-0.2, 0.034, -0.1), Vector3(0.0, 0.034, 0.2), Vector3(0.2, 0.034, -0.1), Color(1, 0.85, 0.4))
	_put(m.commit(Models.mat_char()), Vector3(0, 0, hd - 0.5))
	fixed.append(Rect2(-0.8, hd - 1.4, 1.6, 1.4))

static func _panel(k: MeshKit, x: float, y: float, pw: float, ph: float, z: float, c: Color) -> void:
	k.quad(Vector3(x - pw * 0.5, y - ph * 0.5, z), Vector3(x + pw * 0.5, y - ph * 0.5, z), Vector3(x + pw * 0.5, y + ph * 0.5, z), Vector3(x - pw * 0.5, y + ph * 0.5, z), c)

## Pintu di dinding depan. Satu sisi saja, supaya tidak menghalangi kamera dari luar
func _exit_door(p: Vector3) -> void:
	var k := MeshKit.new(9)
	_panel(k, 0, 1.16, 1.62, 2.32, 0.05, Models.WOOD_D)
	_panel(k, 0, 1.09, 1.3, 2.18, 0.06, Color(0.42, 0.6, 0.45))
	for y in [0.52, 1.2]:
		_panel(k, 0, y, 0.98, 0.52, 0.07, Color(0.34, 0.5, 0.37))
		_panel(k, 0, y, 0.86, 0.4, 0.08, Color(0.5, 0.69, 0.52))
	k.kind = MeshKit.GLOW
	_panel(k, 0, 1.82, 0.86, 0.42, 0.08, Color(0.16, 0.22, 0.42) if GameState.hour >= 18.5 or GameState.hour < 5.5 else Color(0.66, 0.86, 0.95))
	k.kind = MeshKit.PLAIN
	_panel(k, 0, 1.82, 0.06, 0.42, 0.09, Color(0.34, 0.5, 0.37))
	_panel(k, 0.52, 1.04, 0.09, 0.2, 0.1, Color(0.95, 0.78, 0.35))
	_panel(k, 0, 2.62, 1.3, 0.36, 0.06, Models.WOOD)
	_panel(k, 0, 2.62, 1.2, 0.27, 0.07, Color(0.98, 0.93, 0.8))
	_put(k.commit(Models.mat_char()), p, PI)
	var lb := Label3D.new()
	lb.text = "Keluar"
	lb.font = UIKit.font(700)
	lb.font_size = 64
	lb.outline_size = 0
	lb.pixel_size = 0.0036
	lb.modulate = UIKit.INK
	lb.double_sided = false
	lb.position = p + Vector3(0, 2.615, -0.09)
	lb.rotation.y = PI
	add_child(lb)

func _window(p: Vector3, yaw: float, curtain: Color) -> void:
	var k := MeshKit.new(5)
	k.kind = MeshKit.GLOW
	var dark := GameState.hour >= 18.5 or GameState.hour < 5.5
	_panel(k, 0, 0, 1.2, 1.2, 0.02, Color(0.16, 0.22, 0.42) if dark else Color(0.66, 0.86, 0.95))
	k.kind = MeshKit.PLAIN
	for x in [-0.6, 0.0, 0.6]:
		_panel(k, x, 0, 0.09, 1.3, 0.05, Models.WOOD_L)
	for y in [-0.6, 0.05, 0.6]:
		_panel(k, 0, y, 1.3, 0.09, 0.05, Models.WOOD_L)
	for s in [-1.0, 1.0]:
		for i in 3:
			_panel(k, s * (0.78 - i * 0.12), -0.02, 0.13, 1.5, 0.09 + (i % 2) * 0.03, curtain.darkened(0.08 * (i % 2)))
	_panel(k, 0, 0.78, 1.9, 0.12, 0.13, Models.WOOD_D)
	_put(k.commit(Models.mat_char()), p, yaw)

# ---------------------------------------------------------------------------
# Rumah pemain
# ---------------------------------------------------------------------------
func _home() -> void:
	var lv := GameState.house_level
	w = [8.0, 9.5, 11.0, 13.0][lv]
	d = [6.6, 7.6, 8.6, 9.6][lv]
	var wall: Color = Furni.WALLS[clampi(GameState.wall_style, 0, Furni.WALLS.size() - 1)][0]
	var fl := clampi(GameState.floor_style, 0, Furni.FLOORS.size() - 1)
	_room(wall, Furni.FLOORS[fl][0], fl == 3)
	var hw := w * 0.5
	var hd := d * 0.5
	for x in ([-1.0] if lv == 0 else [-hw * 0.3, hw * 0.24]):
		_window(Vector3(x, 1.75, -hd), 0.0, Color(0.95, 0.72, 0.6))
	_window(Vector3(-hw, 1.75, 0.6), PI * 0.5, Color(0.95, 0.72, 0.6))
	# ranjang di pojok kiri belakang
	var bw := 1.35 if lv < 2 else 1.9
	var k := MeshKit.new(6)
	k.box(Vector3(0, 0.22, 0), Vector3(bw, 0.26, 2.3), Models.WOOD)
	k.box(Vector3(0, 0.62, -1.15), Vector3(bw + 0.1, 0.95, 0.12), Models.WOOD, 0.94)
	k.box(Vector3(0, 0.4, 1.13), Vector3(bw + 0.1, 0.5, 0.1), Models.WOOD)
	k.box(Vector3(0, 0.43, 0), Vector3(bw - 0.08, 0.2, 2.16), Color(0.97, 0.95, 0.9), 0.97)
	k.box(Vector3(0, 0.51, 0.35), Vector3(bw - 0.02, 0.16, 1.5), Color(0.45, 0.62, 0.78), 0.96)
	k.box(Vector3(0, 0.545, -0.32), Vector3(bw - 0.02, 0.12, 0.24), Color(0.95, 0.93, 0.85))
	for i in 3:
		k.box(Vector3(0, 0.596, 0.05 + i * 0.42), Vector3(bw - 0.1, 0.012, 0.1), Color(0.96, 0.86, 0.6))
	for x in ([0.0] if lv < 2 else [-0.44, 0.44]):
		k.box(Vector3(x, 0.6, -0.8), Vector3(0.72, 0.18, 0.42), Color(1, 0.98, 0.94), 0.86)
	var bx := -hw + bw * 0.5 + 0.12
	_put(k.commit(Models.mat_char()), Vector3(bx, 0, -hd + 1.35))
	_fix(bx, -hd + 1.35, bw + 0.1, 2.4, 0.7)
	markers.append(["bed", Vector2(position.x + bx + bw * 0.5 + 0.1, position.z - hd + 1.5), 1.5, "Tidur", "moon"])
	# dapur di pojok kanan belakang
	k = MeshKit.new(7)
	var kc := Color(0.86, 0.8, 0.7)
	k.box(Vector3(0, 0.42, 0), Vector3(2.5, 0.84, 0.72), Models.WOOD_L)
	k.box(Vector3(0, 0.88, 0), Vector3(2.6, 0.09, 0.8), kc)
	for x in [-0.95, -0.35]:
		k.box(Vector3(x, 0.42, 0.37), Vector3(0.52, 0.66, 0.03), Models.WOOD_L.lightened(0.1))
		k.ball(Vector3(x + 0.18, 0.5, 0.4), Vector3.ONE * 0.03, Color(0.95, 0.78, 0.35), 4, 6)
	k.box(Vector3(0.72, 0.44, 0.05), Vector3(0.95, 0.86, 0.7), Color(0.36, 0.36, 0.4))
	k.box(Vector3(0.72, 0.36, 0.41), Vector3(0.62, 0.42, 0.03), Color(0.2, 0.2, 0.22))
	k.kind = MeshKit.GLOW
	k.box(Vector3(0.72, 0.33, 0.43), Vector3(0.48, 0.18, 0.02), Color(1, 0.55, 0.2))
	k.kind = MeshKit.PLAIN
	k.tube([[Vector3(0.72, 0.93, 0), 0.24, 0.24, Color(0.75, 0.33, 0.28)], [Vector3(0.72, 1.2, 0), 0.26, 0.26, Color(0.8, 0.36, 0.3)], [Vector3(0.72, 1.22, 0), 0.22, 0.22, Color(0.95, 0.7, 0.35)]], 14)
	k.box(Vector3(-0.65, 0.98, 0.05), Vector3(0.5, 0.05, 0.34), Models.WOOD)
	for i in 3:
		k.ball(Vector3(-0.78 + i * 0.13, 1.05, 0.05), Vector3(0.06, 0.06, 0.06), [Color(0.95, 0.5, 0.18), Color(0.85, 0.2, 0.18), Color(0.55, 0.75, 0.4)][i], 5, 8)
	k.box(Vector3(0, 1.95, -0.24), Vector3(2.2, 0.06, 0.26), Models.WOOD)
	for i in 7:
		k.cyl(Vector3(-0.95 + i * 0.32, 1.98, -0.24), 0.08, 0.08, 0.2, [Color(0.9, 0.62, 0.3), Color(0.6, 0.74, 0.5), Color(0.8, 0.4, 0.38)][i % 3], 9)
	var kx := hw - 1.45
	_put(k.commit(Models.mat_char()), Vector3(kx, 0, -hd + 0.42))
	_fix(kx, -hd + 0.42, 2.6, 0.84, 1.0)
	markers.append(["stove", Vector2(position.x + kx, position.z - hd + 1.0), 1.5, "Dapur", "star"])
	# meja kerja: hias & bangun
	k = MeshKit.new(8)
	Furni._legs(k, 0.42, 0.22, 0.7, Models.WOOD)
	k.box(Vector3(0, 0.73, 0), Vector3(1.0, 0.07, 0.6), Models.WOOD_L)
	k.box(Vector3(-0.15, 0.775, 0.02), Vector3(0.52, 0.015, 0.4), Color(0.45, 0.62, 0.8))
	for i in 3:
		k.cyl(Vector3(0.3, 0.77, -0.16 + i * 0.16), 0.06, 0.06, 0.12, [Color(0.95, 0.7, 0.35), Color(0.5, 0.75, 0.6), Color(0.9, 0.5, 0.5)][i], 9)
	_put(k.commit(Models.mat_char()), Vector3(hw - 0.42, 0, hd - 1.5), -PI * 0.5)
	_fix(hw - 0.42, hd - 1.5, 0.7, 1.1, 0.85)
	markers.append(["decor", Vector2(position.x + hw - 0.9, position.z + hd - 1.5), 1.35, "Hias Rumah", "star"])
	_lamp(Vector3(0, 2.7, 0.3), Color(1.0, 0.86, 0.62), 0.9, 9.0)
	for it in GameState.furni:
		_spawn_piece(it)

func _spawn_piece(it: Array) -> void:
	var fid := str(it[0])
	var def: Dictionary = Furni.LIST.get(fid, {})
	var n := Node3D.new()
	add_child(n)
	pieces.append(n)
	if def.is_empty():
		return
	n.add_child(Models.node(Furni.mesh(fid)))
	n.position = Vector3(float(it[1]), float(def.get("wall", 0.0)), float(it[2]))
	n.rotation.y = int(it[3]) * PI * 0.5
	if not def.has("wall") and not def.has("flat"):
		var s: Array = def["size"]
		_solid(Vector3(0, float(s[2]) * 0.5, 0), Vector3(float(s[0]) * 0.92, float(s[2]), float(s[1]) * 0.92), 0.0, n)
	if fid in ["fr_lampu", "fr_perapian", "fr_akuarium"] and lights.size() < 5 and not Boot.plain("lampu"):
		var l := OmniLight3D.new()
		l.position = Vector3(0, 1.4 if fid == "fr_lampu" else 0.9, 0.5)
		l.light_color = {"fr_lampu": Color(1, 0.8, 0.5), "fr_perapian": Color(1, 0.55, 0.25), "fr_akuarium": Color(0.45, 0.8, 1.0)}[fid]
		l.light_energy = 0.9
		l.omni_range = 4.5
		n.add_child(l)
		lights.append(l)

static func footprint(fid: String, x: float, z: float, rot: int) -> Rect2:
	var s: Array = Furni.LIST[fid]["size"]
	var a := float(s[0])
	var b := float(s[1])
	if rot % 2 == 1:
		var t := a
		a = b
		b = t
	return Rect2(x - a * 0.5, z - b * 0.5, a, b)

## Rapikan posisi ke kisi / dinding terdekat. Hasil: [x, z, putaran, boleh]
func snap(fid: String, lx: float, lz: float, rot: int, skip: int = -1) -> Array:
	var def: Dictionary = Furni.LIST[fid]
	var hw := w * 0.5
	var hd := d * 0.5
	if def.has("wall"):
		var half := float(def["size"][0]) * 0.5 + 0.15
		var best := [hd + lz, 0]      # belakang
		if hw + lx < float(best[0]):
			best = [hw + lx, 1]
		if hw - lx < float(best[0]):
			best = [hw - lx, 3]
		match int(best[1]):
			0: return [clampf(snappedf(lx, 0.25), -hw + half, hw - half), -hd + 0.03, 0, _wall_free(fid, lx, -hd, skip)]
			1: return [-hw + 0.03, clampf(snappedf(lz, 0.25), -hd + half, hd - half), 1, _wall_free(fid, -hw, lz, skip)]
		return [hw - 0.03, clampf(snappedf(lz, 0.25), -hd + half, hd - half), 3, _wall_free(fid, hw, lz, skip)]
	var f := footprint(fid, 0, 0, rot)
	var x := clampf(snappedf(lx, 0.25), -hw + f.size.x * 0.5 + 0.05, hw - f.size.x * 0.5 - 0.05)
	var z := clampf(snappedf(lz, 0.25), -hd + f.size.y * 0.5 + 0.05, hd - f.size.y * 0.5 - 0.05)
	var r := footprint(fid, x, z, rot).grow(-0.05)
	var ok := true
	if not def.has("flat"):
		for q in fixed:
			ok = ok and not (q as Rect2).intersects(r)
		for i in GameState.furni.size():
			var it: Array = GameState.furni[i]
			var o: Dictionary = Furni.LIST.get(str(it[0]), {})
			if i == skip or o.is_empty() or o.has("flat") or o.has("wall"):
				continue
			ok = ok and not footprint(str(it[0]), float(it[1]), float(it[2]), int(it[3])).grow(-0.05).intersects(r)
	return [x, z, rot, ok]

func _wall_free(fid: String, x: float, z: float, skip: int) -> bool:
	for i in GameState.furni.size():
		var it: Array = GameState.furni[i]
		if i == skip or not Furni.LIST.get(str(it[0]), {}).has("wall"):
			continue
		if Vector2(float(it[1]) - x, float(it[2]) - z).length() < (float(Furni.LIST[fid]["size"][0]) + float(Furni.LIST[str(it[0])]["size"][0])) * 0.5:
			return false
	return true

# ---------------------------------------------------------------------------
# Toko Rina
# ---------------------------------------------------------------------------
func _shop() -> void:
	w = 9.6
	d = 7.4
	_room(Color(0.97, 0.86, 0.76), Furni.FLOORS[1][0])
	for x in [-2.8, 2.8]:
		_window(Vector3(x, 1.75, -d * 0.5), 0.0, Color(0.86, 0.42, 0.42))
	var k := MeshKit.new(31)
	# meja kasir
	k.box(Vector3(0, 0.5, -1.4), Vector3(3.6, 1.0, 0.75), Models.WOOD_L)
	k.box(Vector3(0, 1.03, -1.4), Vector3(3.8, 0.09, 0.9), Models.WOOD)
	for i in 6:
		k.box(Vector3(-1.5 + i * 0.6, 0.5, -1.01), Vector3(0.52, 0.8, 0.03), k.vary(Models.WOOD_L.lightened(0.1), 0.03))
	k.box(Vector3(1.2, 1.25, -1.4), Vector3(0.55, 0.38, 0.42), Color(0.72, 0.32, 0.3), 0.8)
	k.box(Vector3(1.2, 1.5, -1.5), Vector3(0.4, 0.2, 0.06), Color(0.95, 0.9, 0.7))
	k.tube([[Vector3(-1.3, 1.08, -1.4), 0.14, 0.14, Color(0.7, 0.88, 0.92)], [Vector3(-1.3, 1.4, -1.4), 0.16, 0.16, Color(0.75, 0.9, 0.94)]], 11)
	for i in 6:
		k.ball(Vector3(-1.3 + cos(i * 1.1) * 0.08, 1.14 + i * 0.035, -1.4 + sin(i * 1.1) * 0.08), Vector3.ONE * 0.055, [Color(0.95, 0.4, 0.45), Color(1, 0.8, 0.35), Color(0.5, 0.75, 0.5)][i % 3], 4, 6)
	# rak dinding belakang
	for y in [0.55, 1.15]:
		for sx in [-1.0, 1.0]:
			k.box(Vector3(sx * 3.4, y, -3.3), Vector3(2.4, 0.06, 0.55), Models.WOOD)
			for i in 6:
				var c := [Color(0.9, 0.35, 0.28), Color(0.96, 0.7, 0.28), Color(0.5, 0.72, 0.36), Color(0.62, 0.4, 0.66), Color(0.86, 0.72, 0.5), Color(0.4, 0.62, 0.76)][(i + int(y * 3)) % 6] as Color
				if (i + int(sx)) % 2 == 0:
					k.tube([[Vector3(sx * 3.4 - 0.95 + i * 0.38, y + 0.03, -3.3), 0.1, 0.1, c], [Vector3(sx * 3.4 - 0.95 + i * 0.38, y + 0.28, -3.3), 0.13, 0.13, c.lightened(0.08)], [Vector3(sx * 3.4 - 0.95 + i * 0.38, y + 0.34, -3.3), 0.06, 0.06, c.darkened(0.2)]], 9)
				else:
					k.box(Vector3(sx * 3.4 - 0.95 + i * 0.38, y + 0.16, -3.3), Vector3(0.26, 0.26, 0.26), c, 0.94)
	# peti sayur di kiri & kanan
	for sx in [-1.0, 1.0]:
		for i in 3:
			var p := Vector3(sx * 4.1, 0, -1.4 + i * 1.35)
			k.box(p + Vector3(0, 0.3, 0), Vector3(0.95, 0.6, 1.1), k.vary(Models.WOOD_L, 0.04), 1.08)
			for j in 12:
				k.ball(p + Vector3(-0.3 + (j % 3) * 0.3, 0.64, -0.38 + (j / 3) * 0.25), Vector3.ONE * 0.14, k.vary([[Color(0.92, 0.5, 0.18), Color(0.85, 0.2, 0.18), Color(0.8, 0.62, 0.38)], [Color(0.55, 0.75, 0.42), Color(0.95, 0.76, 0.3), Color(0.5, 0.25, 0.56)]][0 if sx < 0 else 1][i], 0.05), 5, 7)
	k.cyl(Vector3(0, 0.0, 1.0), 1.25, 1.25, 0.015, Color(0.86, 0.45, 0.42), 24)
	k.cyl(Vector3(0, 0.0, 1.0), 0.95, 0.95, 0.02, Color(0.98, 0.9, 0.78), 24)
	_put(k.commit(Models.mat_char()), Vector3.ZERO)
	_solid(Vector3(0, 0.6, -1.4), Vector3(3.8, 1.2, 0.9))
	_solid(Vector3(0, 0.8, -3.3), Vector3(9.4, 1.6, 0.7))
	for sx in [-1.0, 1.0]:
		_solid(Vector3(sx * 4.1, 0.5, 0.0), Vector3(1.05, 1.0, 4.0))
	markers.append(["shop", Vector2(position.x, position.z - 0.6), 1.7, "Belanja", "shop"])
	_lamp(Vector3(0, 2.7, 0.2), Color(1.0, 0.88, 0.68), 0.9, 9.5)

func counter() -> Vector3:
	return position + Vector3(0, 0, -2.25)

# ---------------------------------------------------------------------------
# Balai desa: makin banyak bundle selesai, makin hidup
# ---------------------------------------------------------------------------
func _hall() -> void:
	w = 14.0
	d = 10.0
	h = 3.8
	var clean := GameState.wflags.has("balai_bersih")
	_room(Color(0.9, 0.78, 0.58) if clean else Color(0.62, 0.57, 0.5), Furni.FLOORS[0][0] if clean else Color(0.46, 0.39, 0.33))
	for x in [-4.6, 4.6]:
		_window(Vector3(x, 2.0, -d * 0.5), 0.0, Color(0.7, 0.3, 0.28) if clean else Color(0.5, 0.45, 0.4))
	for z in [-2.0, 2.0]:
		_window(Vector3(-w * 0.5, 2.0, z), PI * 0.5, Color(0.7, 0.3, 0.28) if clean else Color(0.5, 0.45, 0.4))
	var k := MeshKit.new(41)
	for x in [-3.4, 3.4]:
		for z in [-2.4, 2.0]:
			k.box(Vector3(x, 0.15, z), Vector3(0.62, 0.3, 0.62), Models.STONE)
			k.box(Vector3(x, 1.9, z), Vector3(0.32, 3.6, 0.32), Models.WOOD_D)
			k.box(Vector3(x, 2.9, z), Vector3(0.42, 0.18, 0.42), Color(0.92, 0.72, 0.32))
			_solid(Vector3(x, 1.0, z), Vector3(0.6, 2.0, 0.6))
	# altar bundle: sepuluh bintang di dinding menyala satu per satu
	k.box(Vector3(0, 0.5, -4.35), Vector3(5.4, 1.0, 0.9), Models.WOOD)
	k.box(Vector3(0, 1.04, -4.35), Vector3(5.7, 0.1, 1.05), Models.WOOD_L)
	k.box(Vector3(0, 2.3, -4.93), Vector3(5.6, 1.5, 0.08), Models.WOOD_D)
	var i := 0
	for b in Content.BUNDLES:
		var done := bool(GameState.bundles.get(str(b["id"]), false))
		var p := Vector3(-2.3 + (i % 5) * 1.15, 2.65 - (i / 5) * 0.68, -4.84)
		k.kind = MeshKit.GLOW if done else MeshKit.PLAIN
		for t in 5:
			var a := PI / 2 + TAU * t / 5.0
			k.tri(p, p + Vector3(cos(a - 0.62), sin(a - 0.62), 0) * 0.1, p + Vector3(cos(a), sin(a), 0) * 0.25, Color(1, 0.82, 0.35) if done else Color(0.42, 0.33, 0.25))
			k.tri(p, p + Vector3(cos(a), sin(a), 0) * 0.25, p + Vector3(cos(a + 0.62), sin(a + 0.62), 0) * 0.1, Color(1, 0.76, 0.28) if done else Color(0.38, 0.3, 0.23))
		k.kind = MeshKit.PLAIN
		if done:
			k.ball(Vector3(-2.3 + i * 0.51, 1.2, -4.3 + 0.16 * (i % 2)), Vector3.ONE * 0.13, [Color(0.9, 0.35, 0.3), Color(0.96, 0.7, 0.3), Color(0.55, 0.74, 0.4), Color(0.6, 0.45, 0.7)][i % 4], 6, 8)
		i += 1
	_solid(Vector3(0, 0.7, -4.35), Vector3(5.7, 1.4, 1.1))
	# meja panjang buatan Kakek
	if clean:
		k.box(Vector3(0, 0.76, 0.2), Vector3(4.6, 0.1, 1.1), Models.WOOD_L)
		for x in [-2.0, 2.0]:
			k.box(Vector3(x, 0.36, 0.2), Vector3(0.14, 0.72, 0.9), Models.WOOD)
		for s in [-1.0, 1.0]:
			k.box(Vector3(0, 0.44, 0.2 + s * 1.0), Vector3(4.2, 0.08, 0.36), Models.WOOD)
			for x in [-1.8, 1.8]:
				k.box(Vector3(x, 0.2, 0.2 + s * 1.0), Vector3(0.1, 0.4, 0.3), Models.WOOD_D)
		for j in 5:
			k.tube([[Vector3(-1.8 + j * 0.9, 0.82, 0.2), 0.09, 0.09, Color(0.4, 0.62, 0.76)], [Vector3(-1.8 + j * 0.9, 0.93, 0.2), 0.16, 0.16, Color(0.45, 0.68, 0.8)]], 10)
		_solid(Vector3(0, 0.45, 0.2), Vector3(4.6, 0.9, 2.5))
		k.kind = MeshKit.GLOW
		for x in [-3.4, 3.4]:
			for z in [-2.4, 2.0]:
				k.ball(Vector3(x, 2.4, z + 0.28), Vector3(0.14, 0.18, 0.14), Color(1, 0.84, 0.5), 6, 9)
		k.kind = MeshKit.PLAIN
	else:
		for q in [[-4.5, 1.2, 0.9], [-3.9, 1.9, 0.7], [4.8, 0.4, 1.0], [2.0, 0.6, 0.8]]:
			k.box(Vector3(q[0], q[2] * 0.4, q[1]), Vector3.ONE * q[2] * 0.8, k.vary(Models.WOOD, 0.05))
			_solid(Vector3(q[0], 0.5, q[1]), Vector3(q[2], 1, q[2]))
	_put(k.commit(Models.mat_char()), Vector3.ZERO)
	_put(Furni.mesh("fr_foto"), Vector3(w * 0.5 - 0.03, 2.0, -0.6), -PI * 0.5).scale = Vector3.ONE * 1.7
	markers.append(["balai_in", Vector2(position.x, position.z - 3.3), 2.0, "Bundle", "bundle"])
	markers.append(["foto", Vector2(position.x + w * 0.5 - 0.8, position.z - 0.6), 1.5, "Lihat", "heart"])
	_lamp(Vector3(-3.0, 3.0, 0.6), Color(1.0, 0.86, 0.62), 0.9 if clean else 0.35, 9.5)
	_lamp(Vector3(3.0, 3.0, 0.6), Color(1.0, 0.86, 0.62), 0.9 if clean else 0.35, 9.5)
