class_name IconAtlas
extends Node
## Ikon barang dan potret warga dipotret sekali dari model 3D aslinya.

const CELL := 128
const COLS := 12
const FACE := 256         # ukuran potret
const FACE_GAP := 1.32    # jarak antartokoh; satu baris saja supaya badan tidak masuk potret lain
static var _index := {}
static var _vp: SubViewport
static var _pvps: Array = []
const FACE_ROW := 8       # tokoh per gambar, supaya lebarnya aman di semua GPU
static var _cache := {}

static func all_ids() -> Array:
	var ids: Array = []
	for d in [Content.TOOLS, Content.CROPS, Content.ITEMS, Content.FISH]:
		ids.append_array(d.keys())
	for c in Content.CROPS:
		ids.append("benih_" + c)
	ids.append_array(Furni.LIST.keys())
	for c in Critter.KINDS:
		ids.append("hw_" + str(c))
	ids.append("hw_kuda")
	return ids

func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		build_items()
		build_faces()

func build_items() -> void:
	if Boot.failed("ikon") > 0:
		return
	var ids := all_ids()
	_vp = _make_view(Vector2i(CELL * COLS, CELL * COLS), COLS)
	for i in ids.size():
		_index[ids[i]] = i
		if str(ids[i]).begins_with("hw_"):
			var cr := Critter.new()
			cr.setup(str(ids[i]).substr(3), null)
			cr.set_process(false)
			cr.shade.visible = false
			var sc: float = {"kucing": 1.36, "anjing": 0.9, "kuda": 0.35}[cr.base]
			cr.scale = Vector3.ONE * sc
			cr.rotation = Vector3(0.12, 0.85, 0)
			cr.position = _cell_pos(i, COLS, COLS) + Vector3(0, {"kucing": -0.34, "anjing": -0.34, "kuda": -0.37}[cr.base], 0)
			_vp.add_child(cr)
			continue
		var n := Models.node(Models.item(ids[i]))
		n.position = _cell_pos(i, COLS, COLS)
		if not Content.TOOLS.has(ids[i]) and not Content.FISH.has(ids[i]):
			n.rotation = Vector3(0.38, -0.45, 0)
		n.scale = Vector3.ONE * (0.92 if not Content.FISH.has(ids[i]) else 0.78)
		if str(ids[i]).begins_with("fr_"):
			# perabot aslinya besar: kecilkan supaya pas di kotak ikon
			var bb := n.mesh.get_aabb()
			var s := 0.8 / maxf(bb.size.y, maxf(bb.size.x, bb.size.z) * 0.9)
			n.rotation = Vector3(0.35, -0.55, 0)
			n.scale = Vector3.ONE * s
			n.position -= n.basis * bb.get_center()
		_vp.add_child(n)

func build_faces() -> void:
	# crash pertama: coba lagi tanpa skinning GPU. crash kedua: tanpa potret.
	if Boot.failed("tokoh") > 1:
		return
	var np: Array = Content.NPCS.keys()
	var step := int(ceil(FACE * FACE_GAP))
	for i in np.size():
		var c := i % FACE_ROW
		if c == 0:
			var v := _make_view(Vector2i(step * FACE_ROW, FACE), 1)
			_pvps.append(v)
			for n in v.get_children():
				if n is Camera3D:
					n.environment.ambient_light_energy = 1.05   # samakan terang wajah dengan di dunia
				elif n is DirectionalLight3D:
					n.light_energy = 1.7
		_index["npc_" + str(np[i])] = i
		var rig := CharacterRig.new()
		_pvps[-1].add_child(rig)
		var look: Dictionary = NPCActor.LOOKS[np[i]].duplicate()
		look["scale"] = 1.0
		rig.build(look)
		rig.set_process(false)
		rig.shade.visible = false
		rig.scale = Vector3.ONE * 1.22
		rig.position = Vector3((c + 0.5 - FACE_ROW * 0.5) * step / float(FACE), -1.72, 0)
		rig.rotation = Vector3(0.05, -0.28, 0)

func _make_view(size: Vector2i, rows: int) -> SubViewport:
	var v := SubViewport.new()
	v.size = size
	v.transparent_bg = true
	v.own_world_3d = true
	v.msaa_3d = Viewport.MSAA_DISABLED if OS.has_feature("mobile") else Viewport.MSAA_4X
	v.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(v)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = rows
	cam.position = Vector3(0, 0, 10)
	v.add_child(cam)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.85, 0.88, 1.0)
	env.ambient_light_energy = 0.7
	cam.environment = env
	var l := DirectionalLight3D.new()
	l.rotation = Vector3(-0.8, -0.6, 0)
	l.light_energy = 1.15
	l.light_color = Color(1, 0.97, 0.9)
	v.add_child(l)
	return v

func _cell_pos(i: int, cols: int, rows: int) -> Vector3:
	return Vector3((i % cols) + 0.5 - cols * 0.5, rows * 0.5 - int(i / cols) - 0.5, 0)

## Pengganti sederhana kalau ikon 3D tidak bisa dibuat di HP ini
static func _plain(id: String) -> Texture2D:
	var col := Content.item_color(id)
	if id.begins_with("npc_"):
		col = Content.col(Content.NPCS[id.substr(4)]["color"])
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.78, 0.86])
	g.colors = PackedColorArray([col.lightened(0.25), col, Color(col, 0.0)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 96
	t.height = 96
	_cache[id] = t
	return t

static func tex(id: String) -> Texture2D:
	if _cache.has(id):
		return _cache[id]
	if not _index.has(id) or (_pvps.is_empty() if id.begins_with("npc_") else _vp == null):
		return _plain(id)
	var i: int = _index[id]
	var a := AtlasTexture.new()
	if id.begins_with("npc_"):
		a.atlas = _pvps[i / FACE_ROW].get_texture()
		var step := int(ceil(FACE * FACE_GAP))
		a.region = Rect2((i % FACE_ROW) * step + (step - FACE) / 2, 0, FACE, FACE)
	else:
		a.atlas = _vp.get_texture()
		a.region = Rect2((i % COLS) * CELL, int(i / COLS) * CELL, CELL, CELL)
	_cache[id] = a
	return a

static func release() -> void:
	_cache.clear()
	_index.clear()
	_vp = null
	_pvps.clear()
