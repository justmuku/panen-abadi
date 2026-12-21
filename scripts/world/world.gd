class_name World
extends Node3D
## Dunia3D prosedural: terrain, desa, kebun, hutan, tambang, sungai,
## siklus siang/malam, musim, cuaca, dan seluruh interaksi gameplay.

const PlayerScript := preload("res://scripts/player/player.gd")
const PlotScript := preload("res://scripts/world/farm_plot.gd")
const NPCScript := preload("res://scripts/npc/npc.gd")
const UIScript := preload("res://scripts/ui/game_ui.gd")

var ui: Control

var terrain_mat: StandardMaterial3D
var sky_mat: ProceduralSkyMaterial
var sun: DirectionalLight3D
var env_node: WorldEnvironment

var plot_nodes: Array = []
var npcs: Dictionary = {}
var players_root: Node3D
var trees_root: Node3D
var rocks_root: Node3D
var orchard: Array = []
var chicken_nodes: Array = []

var tree_pos: Array = []     # Vector3 posisi pohon
var tree_scale: Array = []
var tree_colvar: Array = []  # variasi warna0..1
var rock_pos: Array = []
var rock_zone: Array = []    # surface/shallow/deep
var tree_mm: MultiMeshInstance3D
var rock_mm: MultiMeshInstance3D
var canopy_mm: MultiMeshInstance3D

var rain: GPUParticles3D
var snow: GPUParticles3D
var festival_marker: Node3D
var bridge_body: Node3D
var bridge_barrier: StaticBody3D
var mine_barrier: StaticBody3D
var deep_barrier: StaticBody3D

var _sync_accum := 0.0
var _house_visual: Node3D

func _ready() -> void:
	_build_sky()
	_build_terrain()
	_build_water()
	_build_farm()
	_build_village()
	_build_forest()
	_build_rocks()
	_build_kuil()
	_build_players_root()
	_build_weather()

	# inisialisasi state dunia (hanya otoritas yang mengisi default)
	if MultiplayerManager.is_authority():
		for i in tree_pos.size():
			if not GameState.trees.has(str(i)):
				GameState.trees[str(i)] = {"a": 1, "rd": 0, "hp": 3}
		for i in rock_pos.size():
			if not GameState.rocks.has(str(i)):
				GameState.rocks[str(i)] = {"a": 1, "rd": 0, "hp": 3}

	_spawn_npcs()
	_refresh_all_visuals()

	ui = UIScript.new()
	add_child(ui)
	MultiplayerManager.world = self

	GameState.season_changed.connect(_on_season)
	GameState.day_started.connect(_on_day)
	GameState.notified.connect(func(t, c): ui.toast(t, c))
	_apply_season()
	_update_barriers()

# ===========================================================================
# Langit, cahaya, lingkungan
# ===========================================================================
func _build_sky() -> void:
	env_node = WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky_mat = ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.2, 0.42, 0.75)
	sky_mat.sky_horizon_color = Color(0.62, 0.75, 0.85)
	sky_mat.ground_horizon_color = Color(0.62, 0.72, 0.8)
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.65, 0.75, 0.85)
	env.fog_density = 0.004
	env_node.environment = env
	add_child(env_node)

	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 70.0
	sun.light_energy = 1.0
	add_child(sun)

func _update_sky() -> void:
	var t := GameState.hour
	var day_f := clampf((t - 6.0) / 13.0, 0.0, 1.0)
	var sun_h := sin(PI * day_f)
	var night := t >= 19.5 or t < 5.5
	var dusk := 0.0
	if (t >= 17.0 and t < 19.5) or (t >= 5.5 and t < 7.5):
		dusk = 1.0 - absf(t - 18.5) / 1.5 if t >= 17.0 else 1.0 - absf(t - 6.5) / 1.0
	dusk = clampf(dusk, 0.0, 1.0)

	var elev := 0.18 + sun_h * 1.15
	if night:
		elev = 0.5
	sun.rotation = Vector3(-elev, -PI * 0.5 + day_f * PI, 0)
	if night:
		sun.light_energy = 0.14
		sun.light_color = Color(0.55, 0.65, 1.0)
	else:
		sun.light_energy = 0.25 + sun_h * 0.95
		sun.light_color = Color(1.0, 0.78, 0.55).lerp(Color(1.0, 0.98, 0.93), clampf(sun_h * 1.4, 0, 1))

	var day_top := Color(0.2, 0.42, 0.75)
	var night_top := Color(0.015, 0.02, 0.06)
	var day_hor := Color(0.62, 0.75, 0.85)
	var night_hor := Color(0.05, 0.06, 0.12)
	var dusk_hor := Color(0.95, 0.6, 0.35)
	var k := sun_h if not night else 0.0
	sky_mat.sky_top_color = night_top.lerp(day_top, k)
	var hor := night_hor.lerp(day_hor, k)
	hor = hor.lerp(dusk_hor, dusk * 0.75)
	sky_mat.sky_horizon_color = hor
	sky_mat.ground_horizon_color = hor.darkened(0.1)
	var env := env_node.environment
	env.ambient_light_energy = 0.22 + k * 0.55
	env.fog_light_color = hor
	# lampu jendela menyala saat malam
	if _house_visual:
		_set_windows_emission(_house_visual, 1.6 if night else 0.15)

# ===========================================================================
# Terrain
# ===========================================================================
func _height(x: float, z: float) -> float:
	var L: Dictionary = Content.LAYOUT
	var noise := _noise()
	var h := noise.get_noise_2d(x, z) * 7.0

	# dataran desa, kebun, rumah, tambang
	h = _flatten(h, x, z, float(L["village"][0]), float(L["village"][1]), 42.0)
	h = _flatten(h, x, z, float(L["farm_center"][0]), float(L["farm_center"][1]), 34.0)
	h = _flatten(h, x, z, float(L["house"][0]), float(L["house"][1]), 22.0)
	h = _flatten(h, x, z, float(L["mine"][0]), float(L["mine"][1]), 24.0)

	# jalan: desa↔rumah, desa↔jembatan, desa↔tambang
	var vx := float(L["village"][0])
	var vz := float(L["village"][1])
	h = _flatten_road(h, x, z, Vector2(vx, vz), Vector2(float(L["house"][0]), float(L["house"][1])), 4.0)
	h = _flatten_road(h, x, z, Vector2(vx, vz), Vector2(float(L["river_x"]), float(L["bridge_z"])), 4.5)
	h = _flatten_road(h, x, z, Vector2(vx, vz), Vector2(float(L["mine"][0]), float(L["mine"][1]) + 14.0), 4.0)

	# sungai
	var rx := float(L["river_x"])
	var rw := float(L["river_width"])
	var rd := absf(x - rx)
	if rd < rw * 0.75:
		h = lerpf(h, -3.2, clampf(1.0 - rd / (rw * 0.75), 0.0, 1.0))
	elif rd < rw * 1.6:
		var f := (rd - rw * 0.75) / (rw * 0.85)
		h = lerpf(-1.0, h, f)

	# dinding dunia di tepi
	var edge := float(L["world_half"])
	var mdist := maxf(absf(x), absf(z))
	if mdist > edge - 14.0:
		var f2 := clampf((mdist - (edge - 14.0)) / 14.0, 0.0, 1.0)
		h = lerpf(h, 16.0, f2 * f2)
	return h

func _flatten(h: float, x: float, z: float, cx: float, cz: float, r: float) -> float:
	var d := Vector2(x - cx, z - cz).length()
	if d >= r:
		return h
	var w := 1.0 - smoothstep(r * 0.45, r, d)
	return lerpf(h, 0.0, w)

func _flatten_road(h: float, x: float, z: float, a: Vector2, b: Vector2, width: float) -> float:
	var ab := b - a
	var l2 := ab.length_squared()
	if l2 < 0.001:
		return h
	var t := clampf(Vector2(x - a.x, z - a.y).dot(ab) / l2, 0.0, 1.0)
	var closest := a + ab * t
	var d := Vector2(x - closest.x, z - closest.y).length()
	if d >= width:
		return h
	var w := 1.0 - smoothstep(width * 0.5, width, d)
	return lerpf(h, 0.05, w)

var _noise_cache: FastNoiseLite = null
func _noise() -> FastNoiseLite:
	if _noise_cache == null:
		_noise_cache = FastNoiseLite.new()
		_noise_cache.seed = GameState.world_seed
		_noise_cache.frequency = 0.011
		_noise_cache.fractal_octaves = 4
	return _noise_cache

func _is_road(x: float, z: float) -> bool:
	var L: Dictionary = Content.LAYOUT
	var vx := float(L["village"][0])
	var vz := float(L["village"][1])
	var pairs := [
		[Vector2(vx, vz), Vector2(float(L["house"][0]), float(L["house"][1]))],
		[Vector2(vx, vz), Vector2(float(L["river_x"]), float(L["bridge_z"]))],
		[Vector2(vx, vz), Vector2(float(L["mine"][0]), float(L["mine"][1]) + 14.0)],
	]
	for p in pairs:
		var a: Vector2 = p[0]
		var b: Vector2 = p[1]
		var ab := b - a
		var l2 := ab.length_squared()
		var t := clampf(Vector2(x - a.x, z - a.y).dot(ab) / maxf(l2, 0.001), 0.0, 1.0)
		if Vector2(x - a.x, z - a.y).distance_to(ab * t) < 2.6:
			return true
	return false

func _build_terrain() -> void:
	var L: Dictionary = Content.LAYOUT
	var size := float(L["world_half"]) * 2.0
	var N := 110
	var cell := size / N
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = GameState.world_seed + 7

	var grass := Color(0.34, 0.52, 0.26)
	for iz in range(N):
		for ix in range(N):
			var x0 := -size * 0.5 + ix * cell
			var z0 := -size * 0.5 + iz * cell
			var x1 := x0 + cell
			var z1 := z0 + cell
			_tri(st, x0, z0, x1, z0, x1, z1, grass, rng)
			_tri(st, x0, z0, x1, z1, x0, z1, grass, rng)
	st.generate_normals()
	var mesh := st.commit()
	terrain_mat = StandardMaterial3D.new()
	terrain_mat.vertex_color_use_as_albedo = true
	terrain_mat.roughness = 1.0
	mesh.surface_set_material(0, terrain_mat)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	add_child(mi)

	# collider permukaan (trimesh)
	var body := StaticBody3D.new()
	var col_shape := CollisionShape3D.new()
	col_shape.shape = mesh.create_trimesh_shape()
	body.add_child(col_shape)
	add_child(body)

func _tri(st: SurfaceTool, ax: float, az: float, bx: float, bz: float, cx: float, cz: float, base: Color, rng: RandomNumberGenerator) -> void:
	var L: Dictionary = Content.LAYOUT
	var rx := float(L["river_x"])
	var rw := float(L["river_width"])
	var pts := [Vector2(ax, az), Vector2(bx, bz), Vector2(cx, cz)]
	for p in pts:
		var h := _height(p.x, p.y)
		var c := base
		var n := rng.randf_range(-0.05, 0.05)
		c = Color(c.r + n, c.g + n * 1.2, c.b + n * 0.5)
		# pasir di tepi sungai
		var rd := absf(p.x - rx)
		if rd < rw * 1.3:
			c = c.lerp(Color(0.72, 0.66, 0.5), clampf(1.0 - rd / (rw * 1.3), 0, 0.85))
		if _is_road(p.x, p.y):
			c = c.lerp(Color(0.55, 0.45, 0.32), 0.75)
		# rumput lebih terang di dataran desa
		st.set_color(c)
		st.add_vertex(Vector3(p.x, h, p.y))

func _build_water() -> void:
	var L: Dictionary = Content.LAYOUT
	var size := float(L["world_half"]) * 2.0
	var w := float(L["river_width"]) + 4.0
	var pm := PlaneMesh.new()
	pm.size = Vector2(w, size)
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.2, 0.45, 0.6, 0.82)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.metallic = 0.35
	m.roughness = 0.15
	mi.material_override = m
	mi.position = Vector3(float(L["river_x"]), -1.1, 0)
	add_child(mi)

	# jembatan
	bridge_body = Node3D.new()
	bridge_body.position = Vector3(float(L["river_x"]), 0.0, float(L["bridge_z"]))
	add_child(bridge_body)
	for i in range(6):
		var plank := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(1.4, 0.12, float(L["river_width"]) + 3.0)
		plank.mesh = bm
		var m2 := StandardMaterial3D.new()
		m2.albedo_color = Color(0.5, 0.36, 0.22)
		plank.material_override = m2
		plank.position = Vector3(-3.5 + i * 1.4, 0.15, 0)
		bridge_body.add_child(plank)
	for sgn in [-1.0, 1.0]:
		var rail := MeshInstance3D.new()
		var rm := BoxMesh.new()
		rm.size = Vector3(float(L["river_width"]) + 3.0, 0.5, 0.12)
		rail.mesh = rm
		var rmat := StandardMaterial3D.new()
		rmat.albedo_color = Color(0.42, 0.3, 0.18)
		rail.material_override = rmat
		rail.position = Vector3(0, 0.7, sgn * (float(L["river_width"]) * 0.5 + 1.4))
		bridge_body.add_child(rail)

	bridge_barrier = _make_barrier(Vector3(float(L["river_x"]), 1.5, float(L["bridge_z"])), Vector3(9, 3, 3.4))
	mine_barrier = _make_barrier(Vector3(float(L["mine"][0]), 1.5, float(L["mine_gate_z"])), Vector3(44, 3, 3))
	deep_barrier = _make_barrier(Vector3(float(L["mine"][0]), 1.5, -80.0), Vector3(36, 3, 3))

func _make_barrier(pos: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	body.add_child(cs)
	var vis := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	vis.mesh = bm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.35, 0.25, 0.15)
	vis.material_override = m
	body.add_child(vis)
	add_child(body)
	return body

func _update_barriers() -> void:
	var L: Dictionary = Content.LAYOUT
	var jembatan := bool(GameState.wflags.get("jembatan", false))
	var tambang := bool(GameState.wflags.get("tambang", false))
	var dalam := bool(GameState.wflags.get("tambang_dalam", false))
	bridge_body.visible = jembatan
	_set_barrier(bridge_barrier, jembatan)
	_set_barrier(mine_barrier, tambang)
	_set_barrier(deep_barrier, dalam)

func _set_barrier(b: StaticBody3D, open: bool) -> void:
	if b == null:
		return
	b.visible = not open
	for c in b.get_children():
		if c is CollisionShape3D:
			c.set_deferred("disabled", open)

# ===========================================================================
# Kebun (petak)
# ===========================================================================
func plot_index_at(pos: Vector2) -> int:
	var L: Dictionary = Content.LAYOUT
	var cols := int(L["plot_cols"])
	var rows := int(L["plot_rows"])
	var s := float(L["plot_size"])
	var cx := float(L["farm_center"][0])
	var cz := float(L["farm_center"][1])
	var x0 := cx - cols * s * 0.5
	var z0 := cz - rows * s * 0.5
	var c := int(floor((pos.x - x0) / s))
	var r := int(floor((pos.y - z0) / s))
	if c < 0 or r < 0 or c >= cols or r >= rows:
		return -1
	return r * cols + c

func plot_position(idx: int) -> Vector2:
	var L: Dictionary = Content.LAYOUT
	var cols := int(L["plot_cols"])
	var rows := int(L["plot_rows"])
	var s := float(L["plot_size"])
	var cx := float(L["farm_center"][0])
	var cz := float(L["farm_center"][1])
	var x0 := cx - cols * s * 0.5
	var z0 := cz - rows * s * 0.5
	var c := idx % cols
	var r := int(idx / cols)
	return Vector2(x0 + (c + 0.5) * s, z0 + (r + 0.5) * s)

func _build_farm() -> void:
	var L: Dictionary = Content.LAYOUT
	var cols := int(L["plot_cols"])
	var rows := int(L["plot_rows"])
	for r in range(rows):
		for c in range(cols):
			var idx := r * cols + c
			var p: Vector2 = plot_position(idx)
			var plot = PlotScript.new()
			plot.idx = idx
			plot.position = Vector3(p.x, 0.0, p.y)
			add_child(plot)
			plot_nodes.append(plot)

	# pagar kebun sederhana
	var fence_col := Color(0.5, 0.38, 0.24)
	var cx := float(L["farm_center"][0])
	var cz := float(L["farm_center"][1])
	var hw := cols * float(L["plot_size"]) * 0.5 + 2.0
	var hh := rows * float(L["plot_size"]) * 0.5 + 2.0
	for i in range(int(hw * 2 / 3) + 1):
		_fence_post(Vector3(cx - hw + i * 3.0, 0, cz - hh))
		_fence_post(Vector3(cx - hw + i * 3.0, 0, cz + hh))
	for i in range(int(hh * 2 / 3) + 1):
		_fence_post(Vector3(cx - hw, 0, cz - hh + i * 3.0))
		_fence_post(Vector3(cx + hw, 0, cz - hh + i * 3.0))

func _fence_post(pos: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.18, 1.0, 0.18)
	mi.mesh = bm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.5, 0.38, 0.24)
	mi.material_override = m
	mi.position = pos + Vector3(0, 0.5, 0)
	add_child(mi)

# ===========================================================================
# Desa: bangunan & penanda
# ===========================================================================
func _build_village() -> void:
	var L: Dictionary = Content.LAYOUT
	# rumah pemain
	_house_visual = Node3D.new()
	add_child(_house_visual)
	_rebuild_house()
	# toko
	_building(Vector2(-32, -6), 8, 7, 3.4, Color(0.72, 0.5, 0.35), Color(0.5, 0.28, 0.2), "Toko Rina", Vector2(-32, -0.5))
	# balai desa
	_building(Vector2(12, -16), 10, 8, 4.0, Color(0.65, 0.6, 0.5), Color(0.35, 0.35, 0.4), "Balai Desa", Vector2(12, -10.5))
	# rumah warga
	_building(Vector2(-44, 24), 6, 5.5, 3.0, Color(0.7, 0.62, 0.5), Color(0.4, 0.3, 0.25), "", Vector2(-41, 24))
	_building(Vector2(28, -22), 7, 6, 3.2, Color(0.6, 0.45, 0.3), Color(0.45, 0.3, 0.2), "", Vector2(28, -18))
	_building(Vector2(24, 26), 6, 5.5, 3.0, Color(0.75, 0.68, 0.6), Color(0.5, 0.35, 0.3), "", Vector2(24, 29))
	_building(Vector2(44, 34), 6, 5, 2.8, Color(0.8, 0.7, 0.5), Color(0.55, 0.4, 0.25), "Kandang Yanto", Vector2(44, 37))
	# gubuk arif (pintu tambang)
	_building(Vector2(-8, -62), 5, 4.5, 2.6, Color(0.5, 0.5, 0.55), Color(0.3, 0.3, 0.35), "", Vector2(-8, -59))
	# kandang ayam
	_building(Vector2(48, 38), 5, 4, 2.4, Color(0.85, 0.78, 0.6), Color(0.6, 0.35, 0.25), "Kandang", Vector2(48, 41))
	# sumur alun-alun
	_well(Vector2(-10, 10))
	# lampu jalan
	_lamp(Vector2(-20, 4))
	_lamp(Vector2(2, 16))
	_lamp(Vector2(46, 52))
	# kotak panen
	_shipping_bin(Vector2(float(L["bin"][0]), float(L["bin"][1])))
	# penanda festival
	festival_marker = Node3D.new()
	festival_marker.position = Vector3(float(L["square"][0]) + 6.0, 0, float(L["square"][1]) + 4.0)
	var pillar := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.4
	pm.bottom_radius = 0.6
	pm.height = 5.0
	pillar.mesh = pm
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(1.0, 0.85, 0.3)
	pmat.emission_enabled = true
	pmat.emission = Color(1.0, 0.8, 0.3)
	pmat.emission_energy_multiplier = 1.2
	pillar.material_override = pmat
	pillar.position.y = 2.5
	festival_marker.add_child(pillar)
	var fl := Label3D.new()
	fl.text = "FESTIVAL"
	fl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	fl.font_size = 64
	fl.pixel_size = 0.008
	fl.modulate = Color(1, 0.9, 0.4)
	fl.position.y = 5.6
	festival_marker.add_child(fl)
	festival_marker.visible = false
	add_child(festival_marker)

func _rebuild_house() -> void:
	if _house_visual == null:
		return
	for c in _house_visual.get_children():
		c.queue_free()
	var L: Dictionary = Content.LAYOUT
	var lvl := GameState.house_level
	var h := 3.4 + lvl * 1.1
	_building_node(_house_visual, Vector2(float(L["house"][0]), float(L["house"][1])), 9, 7, h,
		Color(0.78, 0.6, 0.45), Color(0.45, 0.26, 0.2), "Rumah", Vector2(float(L["house"][0]), float(L["house"][1]) + 4.0))
	if lvl >= 2:
		var ext := _box(Vector3(float(L["house"][0]) - 6.5, 1.6, float(L["house"][1])), Vector3(4, 3.2, 5), Color(0.7, 0.55, 0.42))
		_house_visual.add_child(ext)
	if lvl >= 3:
		var tower := _box(Vector3(float(L["house"][0]) + 5.5, 3.0, float(L["house"][1]) - 2.0), Vector3(2.6, 6.0, 2.6), Color(0.72, 0.56, 0.44))
		_house_visual.add_child(tower)

func _building(pos: Vector2, w: float, d: float, h: float, wall: Color, roof: Color, label_text: String, door_pos: Vector2) -> void:
	var root := Node3D.new()
	add_child(root)
	_building_node(root, pos, w, d, h, wall, roof, label_text, door_pos)

func _building_node(root: Node3D, pos: Vector2, w: float, d: float, h: float, wall: Color, roof: Color, label_text: String, door_pos: Vector2) -> void:
	var gy := _height(pos.x, pos.y)
	var body := _box(Vector3(pos.x, gy + h * 0.5, pos.y), Vector3(w, h, d), wall)
	root.add_child(body)
	# atap segitiga dari dua panel miring
	var slope := w * 0.62
	for sgn in [-1.0, 1.0]:
		var panel := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(slope, 0.16, d + 0.7)
		panel.mesh = bm
		var m := StandardMaterial3D.new()
		m.albedo_color = roof
		panel.material_override = m
		panel.position = Vector3(pos.x + sgn * w * 0.26, gy + h + w * 0.17, pos.y)
		panel.rotation.z = sgn * -0.55
		root.add_child(panel)
	# pintu
	var door := _box(Vector3(door_pos.x, gy + 1.05, door_pos.y), Vector3(1.1, 2.1, 0.18), Color(0.32, 0.2, 0.12))
	root.add_child(door)
	# jendela
	for wx in [-0.28, 0.28]:
		var win := _box(Vector3(pos.x + w * wx, gy + h * 0.6, pos.y + d * 0.5 + 0.02), Vector3(1.0, 0.9, 0.1), Color(0.75, 0.9, 1.0))
		var wm := StandardMaterial3D.new()
		wm.albedo_color = Color(0.7, 0.88, 1.0)
		wm.emission_enabled = true
		wm.emission = Color(1.0, 0.85, 0.5)
		wm.emission_energy_multiplier = 0.15
		win.material_override = wm
		win.set_meta("window", true)
		root.add_child(win)
	if label_text != "":
		var lb := Label3D.new()
		lb.text = label_text
		lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lb.font_size = 48
		lb.pixel_size = 0.007
		lb.position = Vector3(pos.x, gy + h + 2.2, pos.y)
		lb.modulate = Color(1, 1, 0.9)
		root.add_child(lb)

func _set_windows_emission(root: Node3D, energy: float) -> void:
	for c in root.get_children():
		if c is MeshInstance3D and c.has_meta("window"):
			var m := c.get_surface_override_material(0) as StandardMaterial3D
			if m and m.emission_enabled:
				m.emission_energy_multiplier = energy

func _box(pos: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.9
	mi.material_override = m
	mi.position = pos
	return mi

func _well(pos: Vector2) -> void:
	var gy := _height(pos.x, pos.y)
	var base := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 1.1
	bm.bottom_radius = 1.2
	bm.height = 1.2
	base.mesh = bm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.55, 0.55, 0.58)
	base.material_override = m
	base.position = Vector3(pos.x, gy + 0.6, pos.y)
	add_child(base)
	var roof := _box(Vector3(pos.x, gy + 2.6, pos.y), Vector3(2.4, 0.2, 2.4), Color(0.45, 0.3, 0.2))
	add_child(roof)
	for sx in [-1.0, 1.0]:
		var post := _box(Vector3(pos.x + sx, gy + 1.8, pos.y), Vector3(0.15, 1.6, 0.15), Color(0.4, 0.28, 0.18))
		add_child(post)

func _lamp(pos: Vector2) -> void:
	var gy := _height(pos.x, pos.y)
	var pole := _box(Vector3(pos.x, gy + 1.8, pos.y), Vector3(0.14, 3.6, 0.14), Color(0.25, 0.25, 0.28))
	add_child(pole)
	var head := _box(Vector3(pos.x, gy + 3.7, pos.y), Vector3(0.5, 0.4, 0.5), Color(1.0, 0.9, 0.6))
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1, 0.92, 0.6)
	m.emission_enabled = true
	m.emission = Color(1.0, 0.85, 0.45)
	m.emission_energy_multiplier = 1.4
	head.material_override = m
	add_child(head)

func _shipping_bin(pos: Vector2) -> void:
	var gy := _height(pos.x, pos.y)
	var b := _box(Vector3(pos.x, gy + 0.55, pos.y), Vector3(2.0, 1.1, 1.4), Color(0.55, 0.4, 0.22))
	add_child(b)
	var lid := _box(Vector3(pos.x, gy + 1.2, pos.y - 0.1), Vector3(2.1, 0.16, 1.5), Color(0.45, 0.32, 0.18))
	lid.rotation.x = -0.35
	add_child(lid)
	var lb := Label3D.new()
	lb.text = "Kotak Panen"
	lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lb.font_size = 40
	lb.pixel_size = 0.006
	lb.position = Vector3(pos.x, gy + 2.2, pos.y)
	add_child(lb)

# ===========================================================================
# Hutan & pohon (MultiMesh)
# ===========================================================================
func _build_forest() -> void:
	var L: Dictionary = Content.LAYOUT
	var rng := RandomNumberGenerator.new()
	rng.seed = GameState.world_seed + 31
	var half := float(L["world_half"])
	var village := Vector2(float(L["village"][0]), float(L["village"][1]))
	var farm := Vector2(float(L["farm_center"][0]), float(L["farm_center"][1]))
	var house := Vector2(float(L["house"][0]), float(L["house"][1]))
	var mine := Vector2(float(L["mine"][0]), float(L["mine"][1]))

	var tries := 0
	while tree_pos.size() < 150 and tries < 3000:
		tries += 1
		var x: float
		var z: float
		if rng.randf() < 0.55:
			# hutan barat (butuh jembatan)
			x = rng.randf_range(-half + 6.0, float(L["river_x"]) - 8.0)
			z = rng.randf_range(-half + 8.0, half - 8.0)
		else:
			x = rng.randf_range(-half + 8.0, half - 8.0)
			z = rng.randf_range(-half + 8.0, half - 8.0)
		var p := Vector2(x, z)
		if p.distance_to(village) < 30.0:
			continue
		if p.distance_to(farm) < 22.0:
			continue
		if p.distance_to(house) < 16.0:
			continue
		if p.distance_to(mine) < 26.0:
			continue
		if _is_road(x, z):
			continue
		if absf(x - float(L["river_x"])) < float(L["river_width"]) * 1.8:
			continue
		# dekat lokasi festival
		if p.distance_to(Vector2(float(L["square"][0]), float(L["square"][1]))) < 20.0:
			continue
		tree_pos.append(Vector3(x, _height(x, z), z))
		tree_scale.append(rng.randf_range(0.8, 1.5))
		tree_colvar.append(rng.randf())

	# MultiMesh batang
	tree_mm = MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.16
	trunk.bottom_radius = 0.26
	trunk.height = 2.4
	mm.mesh = trunk
	mm.instance_count = tree_pos.size()
	tree_mm.multimesh = mm
	add_child(tree_mm)

	# MultiMesh dedaunan
	canopy_mm = MultiMeshInstance3D.new()
	var mm2 := MultiMesh.new()
	mm2.transform_format = MultiMesh.TRANSFORM_3D
	mm2.use_colors = true
	var leaf := SphereMesh.new()
	leaf.radius = 1.25
	leaf.height = 2.3
	mm2.mesh = leaf
	mm2.instance_count = tree_pos.size()
	canopy_mm.multimesh = mm2
	add_child(canopy_mm)

	for i in tree_pos.size():
		_set_tree_visual(i, true)
	_apply_tree_colors()

	# orchard (pohon buah)
	var fruit_colors := [Color(0.9, 0.3, 0.25), Color(0.95, 0.6, 0.2), Color(0.5, 0.75, 0.3)]
	for i in Content.LAYOUT["orchard"].size():
		var op: Array = Content.LAYOUT["orchard"][i]
		var node := Node3D.new()
		node.position = Vector3(op[0], _height(op[0], op[1]), op[1])
		var tr := _box(Vector3(0, 1.5, 0), Vector3(0.5, 3.0, 0.5), Color(0.4, 0.28, 0.16))
		node.add_child(tr)
		for k in range(3):
			var blob := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 1.3
			sm.height = 2.4
			blob.mesh = sm
			var bm := StandardMaterial3D.new()
			bm.albedo_color = Color(0.3, 0.55, 0.25)
			blob.material_override = bm
			blob.position = Vector3(cos(k * 2.1) * 0.9, 3.4 + k * 0.3, sin(k * 2.1) * 0.9)
			node.add_child(blob)
		var lb := Label3D.new()
		lb.text = ["Pohon Apel", "Pohon Jeruk", "Pohon Apel"][i]
		lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lb.font_size = 36
		lb.pixel_size = 0.005
		lb.position.y = 5.2
		lb.modulate = Color(0.9, 1, 0.85, 0.9)
		node.add_child(lb)
		add_child(node)
		orchard.append(node)

func _set_tree_visual(i: int, alive: bool) -> void:
	var s: float = float(tree_scale[i]) if alive else 0.001
	var p: Vector3 = tree_pos[i]
	var t := Transform3D()
	# batang
	var bt := Transform3D()
	bt = bt.scaled_local(Vector3(s, s, s))
	bt = bt.translated(p + Vector3(0, 1.2 * s, 0))
	tree_mm.multimesh.set_instance_transform(i, bt)
	# dedaunan
	var ct := Transform3D()
	ct = ct.scaled_local(Vector3(s, s, s))
	ct = ct.translated(p + Vector3(0, 3.1 * s, 0))
	var st: Dictionary = GameState.trees.get(str(i), {"a": 1, "rd": 0, "hp": 3})
	var hp := int(st.get("hp", 3))
	ct = ct.scaled_local(Vector3(1.0, 0.6 + 0.15 * hp, 1.0))
	canopy_mm.multimesh.set_instance_transform(i, ct)

func _apply_tree_colors() -> void:
	if canopy_mm == null or canopy_mm.multimesh == null:
		return
	var sk := GameState.season_key()
	var base := Color(0.32, 0.58, 0.24)
	match sk:
		"summer":
			base = Color(0.27, 0.52, 0.2)
		"autumn":
			base = Color(0.8, 0.45, 0.14)
		"winter":
			base = Color(0.82, 0.88, 0.9)
	for i in tree_pos.size():
		var v: float = float(tree_colvar[i])
		var c := base.lerp(Color(0.9, 0.7, 0.3), v * 0.35) if sk == "autumn" else base.lerp(Color(0.45, 0.7, 0.3), v * 0.4)
		if sk == "winter":
			c = base.lerp(Color(0.6, 0.7, 0.65), v * 0.4)
		canopy_mm.multimesh.set_instance_color(i, c)

# ===========================================================================
# Batu / tambang
# ===========================================================================
func _build_rocks() -> void:
	var L: Dictionary = Content.LAYOUT
	var rng := RandomNumberGenerator.new()
	rng.seed = GameState.world_seed + 55
	var half := float(L["world_half"])
	var mine := Vector2(float(L["mine"][0]), float(L["mine"][1]))
	var farm := Vector2(float(L["farm_center"][0]), float(L["farm_center"][1]))
	var village := Vector2(float(L["village"][0]), float(L["village"][1]))

	# batu permukaan
	var tries := 0
	while rock_pos.size() < 40 and tries < 1500:
		tries += 1
		var x := rng.randf_range(-half + 10.0, half - 10.0)
		var z := rng.randf_range(-half + 10.0, half - 10.0)
		var p := Vector2(x, z)
		if p.distance_to(village) < 24.0 or p.distance_to(farm) < 20.0:
			continue
		if p.distance_to(mine) < 26.0:
			continue
		if _is_road(x, z):
			continue
		if absf(x - float(L["river_x"])) < float(L["river_width"]) * 2.0:
			continue
		rock_pos.append(Vector3(x, _height(x, z), z))
		rock_zone.append("surface")
	# batu tambang luar
	for i in range(16):
		var ang := rng.randf() * TAU
		var r := rng.randf_range(6.0, 17.0)
		var x2 := mine.x + cos(ang) * r
		var z2 := clampf(mine.y + sin(ang) * r, -77.0, -60.0)
		rock_pos.append(Vector3(x2, _height(x2, z2), z2))
		rock_zone.append("shallow")
	# batu tambang dalam
	for i in range(14):
		var ang2 := rng.randf() * TAU
		var r2 := rng.randf_range(2.0, 9.0)
		var x3 := mine.x + cos(ang2) * r2
		var z3 := -84.0 - absf(sin(ang2)) * 6.0
		rock_pos.append(Vector3(x3, _height(x3, z3), z3))
		rock_zone.append("deep")

	rock_mm = MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var rock_mesh := SphereMesh.new()
	rock_mesh.radius = 0.7
	rock_mesh.height = 1.1
	mm.mesh = rock_mesh
	mm.instance_count = rock_pos.size()
	rock_mm.multimesh = mm
	add_child(rock_mm)
	for i in rock_pos.size():
		_set_rock_visual(i, true)

func _set_rock_visual(i: int, alive: bool) -> void:
	var p: Vector3 = rock_pos[i]
	var s := 1.0 if alive else 0.001
	if rock_zone[i] == "deep":
		s *= 1.25
	var t := Transform3D()
	t = t.scaled_local(Vector3(s, s * 0.8, s))
	t = t.translated(p + Vector3(0, 0.4 * s, 0))
	rock_mm.multimesh.set_instance_transform(i, t)
	var zone: String = str(rock_zone[i])
	var c := Color(0.55, 0.55, 0.58)
	if zone == "shallow":
		c = Color(0.5, 0.48, 0.5)
	elif zone == "deep":
		c = Color(0.42, 0.4, 0.5)
	rock_mm.multimesh.set_instance_color(i, c)

# ===========================================================================
# Kuil & kandang
# ===========================================================================
func _build_kuil() -> void:
	var L: Dictionary = Content.LAYOUT
	var pos := Vector2(float(L["river_x"]) - 14.0, -30.0)
	var gy := _height(pos.x, pos.y)
	for i in range(6):
		var ang := TAU * i / 6.0
		var stone := _box(Vector3(pos.x + cos(ang) * 4.0, gy + 1.0, pos.y + sin(ang) * 4.0), Vector3(1.0, 2.0, 1.0), Color(0.5, 0.52, 0.56))
		stone.rotation.y = ang
		add_child(stone)
	var altar := _box(Vector3(pos.x, gy + 0.5, pos.y), Vector3(2.4, 1.0, 2.4), Color(0.45, 0.48, 0.52))
	add_child(altar)
	var lb := Label3D.new()
	lb.text = "Kuil Tenggelam"
	lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lb.font_size = 44
	lb.pixel_size = 0.006
	lb.position = Vector3(pos.x, gy + 3.4, pos.y)
	lb.modulate = Color(0.7, 0.9, 1.0)
	add_child(lb)

# ===========================================================================
# Pemain, NPC, ayam, cuaca
# ===========================================================================
func _build_players_root() -> void:
	players_root = Node3D.new()
	players_root.name = "Players"
	add_child(players_root)

func add_player(id: int, display: String, local: bool) -> PlayerActor:
	var existing := players_root.get_node_or_null(str(id))
	if existing:
		return existing
	var p: PlayerActor = PlayerScript.new()
	p.setup(str(id), display, local, self)
	var L: Dictionary = Content.LAYOUT
	var base := Vector3(float(L["house"][0]), 0, float(L["house"][1]) + 6.0)
	var off := Vector3(float((id % 5) - 2) * 1.4, 0.0, float(id % 3) * 1.5)
	var sp := base + off
	sp.y = _height(sp.x, sp.z) + 0.1
	p.position = sp
	players_root.add_child(p)
	if local:
		p.cam_yaw = 1.3
	return p

func remove_player(id: int) -> void:
	var n := players_root.get_node_or_null(str(id))
	if n:
		n.queue_free()

func local_player() -> PlayerActor:
	var uid := multiplayer.get_unique_id()
	var n := players_root.get_node_or_null(str(uid))
	return n as PlayerActor

func _spawn_npcs() -> void:
	for id in Content.NPCS:
		var n = NPCScript.new()
		n.setup(id)
		var def: Dictionary = Content.NPCS[id]
		n.position = Vector3(float(def["home"][0]), _height(float(def["home"][0]), float(def["home"][1])), float(def["home"][1]))
		add_child(n)
		npcs[id] = n

func _build_weather() -> void:
	rain = _make_particles(true)
	snow = _make_particles(false)
	rain.top_level = true
	snow.top_level = true
	rain.visible = false
	snow.visible = false
	add_child(rain)
	add_child(snow)

func _make_particles(is_rain: bool) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 350 if is_rain else 250
	p.lifetime = 1.6 if is_rain else 5.0
	p.visibility_aabb = AABB(Vector3(-25, -5, -25), Vector3(50, 30, 50))
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, -1, 0)
	if is_rain:
		pm.initial_velocity_min = 14.0
		pm.initial_velocity_max = 18.0
		pm.gravity = Vector3(0, -6, 0)
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		pm.emission_box_extents = Vector3(24, 4, 24)
	else:
		pm.initial_velocity_min = 0.6
		pm.initial_velocity_max = 1.4
		pm.gravity = Vector3(0, -0.5, 0)
		pm.spread = 180.0
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		pm.emission_box_extents = Vector3(24, 6, 24)
	p.process_material = pm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.6, 0.7, 0.9, 0.7) if is_rain else Color(1, 1, 1, 0.95)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var mesh: Mesh
	if is_rain:
		var bm := BoxMesh.new()
		bm.size = Vector3(0.03, 0.55, 0.03)
		bm.material = m
		mesh = bm
	else:
		var sm := SphereMesh.new()
		sm.radius = 0.05
		sm.height = 0.1
		sm.material = m
		mesh = sm
	p.draw_pass_1 = mesh
	p.emitting = false
	return p

func weather_kind() -> String:
	var sk := GameState.season_key()
	if sk == "winter":
		return "snow" if (abs(hash(str(GameState.world_seed) + "w" + str(GameState.day))) % 100) < 75 else "clear"
	var h: int = abs(hash(str(GameState.world_seed) + "_" + str(GameState.day))) % 100
	match sk:
		"spring":
			return "rain" if h < 35 else "clear"
		"autumn":
			return "rain" if h < 42 else "clear"
		"summer":
			return "rain" if h < 8 else "clear"
	return "clear"

# ===========================================================================
# Loop utama
# ===========================================================================
func _process(delta: float) -> void:
	GameState.played_seconds += delta
	_update_sky()

	# otoritas waktu
	if MultiplayerManager.is_authority():
		if GameState.tick_authority(delta):
			host_sleep("Kamu kelelahan dan pingsan...")
		_sync_accum += delta
		if _sync_accum >= 2.0 and MultiplayerManager.mode == "host":
			_sync_accum = 0.0
			MultiplayerManager.broadcast_time(GameState.hour)

	# cuaca mengikuti pemain lokal
	var lp := local_player()
	var w := weather_kind()
	rain.emitting = w == "rain"
	snow.emitting = w == "snow"
	rain.visible = rain.emitting
	snow.visible = snow.emitting
	if lp:
		rain.global_position = lp.global_position + Vector3(0, 12, 0)
		snow.global_position = lp.global_position + Vector3(0, 12, 0)

	# penanda festival
	var fs := GameState.current_festivals()
	festival_marker.visible = not fs.is_empty()
	if not fs.is_empty():
		var glow := festival_marker.get_child(0) as MeshInstance3D
		if glow:
			var m := glow.get_surface_override_material(0) as StandardMaterial3D
			if m:
				m.emission_energy_multiplier = 1.0 + sin(GameState.hour * 3.0) * 0.4

	# jumlah ayam visual
	if chicken_nodes.size() != GameState.chickens:
		_refresh_chickens()

	# refresh petak saat berubah (murah: hanya saat sinyal)
	pass

func _on_season(_s: int) -> void:
	_apply_season()

func _apply_season() -> void:
	if terrain_mat:
		var tint := Color.WHITE
		match GameState.season_key():
			"summer":
				tint = Color(1.06, 1.0, 0.88)
			"autumn":
				tint = Color(1.12, 0.92, 0.76)
			"winter":
				tint = Color(0.86, 0.93, 1.05)
		terrain_mat.albedo_color = tint
	_apply_tree_colors()

func _on_day(_d: int) -> void:
	_refresh_all_visuals()
	if ui:
		ui.toast("Selamat pagi! " + GameState.date_string(), Color(1.0, 0.95, 0.75))
		var fs := GameState.current_festivals()
		for f in fs:
			ui.toast("🎉 %s — %s" % [f["name"], f["desc"]], Color(1.0, 0.85, 0.4))

func _refresh_all_visuals() -> void:
	for i in tree_pos.size():
		var st = GameState.trees.get(str(i), {"a": 1, "rd": 0, "hp": 3})
		_set_tree_visual(i, int(st.get("a", 1)) == 1)
	for i in rock_pos.size():
		var rs = GameState.rocks.get(str(i), {"a": 1, "rd": 0, "hp": 3})
		_set_rock_visual(i, int(rs.get("a", 1)) == 1)
	for p in plot_nodes:
		p.refresh()
	_rebuild_house()
	_update_barriers()
	_apply_tree_colors()

func refresh_plots() -> void:
	for p in plot_nodes:
		p.refresh()

# ===========================================================================
# Interaksi
# ===========================================================================
func _nearest_npc(max_d: float) -> NPCActor:
	var best: NPCActor = null
	var bd := max_d
	for id in npcs:
		var n: NPCActor = npcs[id]
		var d := _player_dist(n)
		if d < bd:
			bd = d
			best = n
	return best

func _player_dist(node: Node3D) -> float:
	var lp := local_player()
	if lp == null:
		return 999.0
	return lp.global_position.distance_to(node.global_position)

func _nearest_plot(max_d: float) -> FarmPlot:
	var best: FarmPlot = null
	var bd := max_d
	for p in plot_nodes:
		var d := _player_dist(p)
		if d < bd:
			bd = d
			best = p
	return best

func _front_point(dist: float) -> Vector2:
	var lp := local_player()
	if lp == null:
		return Vector2.ZERO
	var yaw: float = lp.cam_yaw
	var dir := Vector3(-sin(yaw), 0, -cos(yaw))
	var p: Vector3 = lp.global_position + dir * dist
	return Vector2(p.x, p.z)

func _nearest_tree(max_d: float) -> int:
	var lp := local_player()
	if lp == null:
		return -1
	var best := -1
	var bd := max_d
	for i in tree_pos.size():
		var st = GameState.trees.get(str(i), {"a": 1})
		if int(st.get("a", 1)) == 0:
			continue
		var d := Vector2(lp.global_position.x, lp.global_position.z).distance_to(Vector2(tree_pos[i].x, tree_pos[i].z))
		if d < bd:
			bd = d
			best = i
	return best

func _nearest_rock(max_d: float) -> int:
	var lp := local_player()
	if lp == null:
		return -1
	var best := -1
	var bd := max_d
	for i in rock_pos.size():
		var st = GameState.rocks.get(str(i), {"a": 1})
		if int(st.get("a", 1)) == 0:
			continue
		var d := Vector2(lp.global_position.x, lp.global_position.z).distance_to(Vector2(rock_pos[i].x, rock_pos[i].z))
		if d < bd:
			bd = d
			best = i
	return best

func _marker_dist(pos: Vector2) -> float:
	var lp := local_player()
	if lp == null:
		return 999.0
	return Vector2(lp.global_position.x, lp.global_position.z).distance_to(pos)

func do_interact() -> void:
	var L: Dictionary = Content.LAYOUT
	# NPC dulu
	var npc := _nearest_npc(2.8)
	if npc:
		talk_to_npc(npc.npc_id)
		return
	# petak siap panen
	var plot := _nearest_plot(2.4)
	if plot:
		var p = GameState.plots.get(str(plot.idx))
		if p != null and int(p.get("r", 0)) == 1:
			harvest_plot(plot.idx)
			return
	# penanda
	var markers := [
		["bin", Vector2(float(L["bin"][0]), float(L["bin"][1])), 3.0],
		["house", Vector2(float(L["house"][0]), float(L["house"][1]) + 4.0), 3.5],
		["coop", Vector2(float(L["coop"][0]), float(L["coop"][1]) + 2.5), 4.0],
		["balai", Vector2(float(L["balai"][0]), float(L["balai"][1]) + 4.5), 5.0],
		["kuil", Vector2(float(L["river_x"]) - 14.0, -30.0), 6.0],
		["festival", Vector2(float(L["square"][0]) + 6.0, float(L["square"][1]) + 4.0), 5.0],
	]
	var best_kind := ""
	var bd := 999.0
	for m in markers:
		var d := _marker_dist(m[1])
		if d < float(m[2]) and d < bd:
			bd = d
			best_kind = str(m[0])
	if best_kind != "":
		match best_kind:
			"bin": open_bin_menu()
			"house": open_house_menu()
			"coop": open_coop_menu()
			"balai":
				if bool(GameState.wflags.get("balai_bersih", false)):
					ui.toggle_panel("bundles")
				else:
					GameState.notify("Balai desa masih berdebu. Selesaikan misi membersihkannya.", Color(1, 0.7, 0.5))
			"kuil": use_kuil()
			"festival": use_festival()
		return
	# pohon buah
	for i in orchard.size():
		if _player_dist(orchard[i]) < 3.5:
			harvest_orchard(i)
			return

func do_tool() -> void:
	var sel := GameState.selected_item()
	if sel == "":
		GameState.notify("Pilih item di hotbar dulu (1-9).", Color(0.9, 0.9, 0.7))
		return
	if Content.TOOLS.has(sel):
		_use_tool_item(sel)
		return
	var crop_id := Content.crop_of_seed(sel)
	if crop_id != "":
		plant_seed(crop_id)
		return
	var energy := Content.item_energy(sel)
	if energy > 0 and GameState.has_item(sel):
		GameState.remove_item(sel, 1)
		GameState.heal_energy(energy)
		GameState.notify("Makan %s: +%d energi" % [Content.item_name(sel), energy], Color(0.7, 1, 0.7))
		return
	GameState.notify("%s tidak bisa dipakai di sini." % Content.item_name(sel), Color(0.9, 0.8, 0.6))

func _tool_energy(tool_id: String) -> float:
	var base := float(Content.TOOLS[tool_id]["energy"])
	var tier := int(GameState.tool_tier.get(tool_id, 1))
	return base * (1.0 - 0.12 * (tier - 1))

func _use_tool_item(tool_id: String) -> void:
	if not GameState.has_item(tool_id):
		GameState.notify("Kamu belum punya %s. Beli di toko!" % Content.TOOLS[tool_id]["name"], Color(1, 0.6, 0.5))
		return
	match tool_id:
		"cangkul":
			var cell := plot_index_at(_front_point(1.8))
			if cell < 0:
				GameState.notify("Cangkul hanya di area kebun.", Color(0.9, 0.8, 0.6))
				return
			if GameState.plots.has(str(cell)):
				GameState.notify("Petak ini sudah dicangkul.", Color(0.9, 0.9, 0.7))
				return
			if not GameState.use_energy(_tool_energy("cangkul")):
				return
			var np: Vector2 = plot_position(cell)
			var data := {"c": "", "g": 0, "w": 0, "r": 0}
			GameState.plots[str(cell)] = data
			GameState.bump("till", 1)
			MultiplayerManager.do_action("plot", {"i": cell, "p": data})
			refresh_plots()
		"kaleng":
			var plot := _nearest_plot(2.4)
			if plot == null:
				return
			var p = GameState.plots.get(str(plot.idx))
			if p == null:
				GameState.notify("Cangkul dulu petaknya.", Color(0.9, 0.8, 0.6))
				return
			if str(p.get("c", "")) == "":
				GameState.notify("Belum ada tanaman di petak ini.", Color(0.9, 0.9, 0.7))
				return
			if int(p.get("w", 0)) == 1:
				return
			if not GameState.use_energy(_tool_energy("kaleng")):
				return
			p["w"] = 1
			GameState.bump("water", 1)
			MultiplayerManager.do_action("plot", {"i": plot.idx, "p": p})
			refresh_plots()
		"kapak":
			var ti := _nearest_tree(3.0)
			if ti < 0:
				return
			if not GameState.use_energy(_tool_energy("kapak")):
				return
			var st: Dictionary = GameState.trees.get(str(ti), {"a": 1, "rd": 0, "hp": 3})
			var hp := int(st.get("hp", 3)) - int(GameState.tool_tier.get("kapak", 1))
			if hp <= 0:
				st["a"] = 0
				st["rd"] = GameState.day + 6
				st["hp"] = 3
				var got := 2 + int(GameState.tool_tier.get("kapak", 1))
				GameState.add_item("kayu", got)
				GameState.notify("Mendapat Kayu x%d" % got, Color(0.8, 0.7, 0.5))
			else:
				st["hp"] = hp
				GameState.notify("Pohon... (%d lagi)" % hp, Color(0.8, 0.8, 0.6))
			GameState.trees[str(ti)] = st
			MultiplayerManager.do_action("tree", {"i": ti, "s": st})
			_set_tree_visual(ti, int(st["a"]) == 1)
		"linggis":
			var ri := _nearest_rock(3.0)
			if ri < 0:
				return
			if not GameState.use_energy(_tool_energy("linggis")):
				return
			var rs: Dictionary = GameState.rocks.get(str(ri), {"a": 1, "rd": 0, "hp": 3})
			var hp2 := int(rs.get("hp", 3)) - int(GameState.tool_tier.get("linggis", 1))
			if hp2 > 0:
				rs["hp"] = hp2
				GameState.rocks[str(ri)] = rs
				MultiplayerManager.do_action("rock", {"i": ri, "s": rs})
				GameState.notify("Batu... (%d lagi)" % hp2, Color(0.8, 0.8, 0.7))
				return
			rs["a"] = 0
			rs["rd"] = GameState.day + 5
			rs["hp"] = 3
			GameState.rocks[str(ri)] = rs
			MultiplayerManager.do_action("rock", {"i": ri, "s": rs})
			_set_rock_visual(ri, false)
			_mine_yield(rock_zone[ri])

func _mine_yield(zone: String) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = GameState.world_seed + GameState.day * 131 + int(GameState.counters.get("mine_total", 0))
	var r := rng.randf()
	match zone:
		"surface":
			GameState.add_item("batu", 1 + rng.randi_range(0, 1))
			if r < 0.3:
				GameState.add_item("besi", 1)
				GameState.notify("Dapat Batu + Bijih Besi!", Color(0.9, 0.85, 0.7))
			else:
				GameState.notify("Dapat Batu.", Color(0.8, 0.8, 0.8))
			GameState.bump("mine:batu", 1)
		"shallow":
			GameState.add_item("besi", 1 + (1 if r < 0.35 else 0))
			if r < 0.15:
				GameState.add_item("emas", 1)
				GameState.notify("Dapat Bijih Emas!", Color(1, 0.9, 0.4))
			else:
				GameState.notify("Dapat Bijih Besi.", Color(0.85, 0.8, 0.75))
			GameState.bump("mine:besi", 1)
		"deep":
			var rr := rng.randf()
			if rr < 0.4:
				GameState.add_item("permata", 1)
				GameState.notify("BATU PERMATA! Langka!", Color(0.5, 0.95, 1))
				GameState.bump("mine:permata", 1)
			elif rr < 0.75:
				GameState.add_item("emas", 1)
				GameState.notify("Dapat Bijih Emas.", Color(1, 0.9, 0.4))
				GameState.bump("mine:emas", 1)
			else:
				GameState.add_item("besi", 2)
				GameState.notify("Dapat Bijih Besi x2.", Color(0.85, 0.8, 0.75))
				GameState.bump("mine:besi", 1)

func plant_seed(crop_id: String) -> void:
	var plot := _nearest_plot(2.4)
	if plot == null:
		GameState.notify("Berdiri dekat petak cangkulan untuk menanam.", Color(0.9, 0.8, 0.6))
		return
	var p = GameState.plots.get(str(plot.idx))
	if p == null or str(p.get("c", "")) != "":
		GameState.notify("Petak harus kosong & sudah dicangkul.", Color(0.9, 0.8, 0.6))
		return
	var crop: Dictionary = Content.CROPS[crop_id]
	if str(crop["season"]) != GameState.season_key():
		GameState.notify("%s tidak tumbuh di musim %s." % [crop["name"], Content.SEASONS[GameState.season_idx()]], Color(1, 0.6, 0.5))
		return
	var seed := Content.seed_id(crop_id)
	if not GameState.remove_item(seed, 1):
		return
	p["c"] = crop_id
	p["g"] = 0
	p["w"] = 0
	p["r"] = 0
	GameState.plots[str(plot.idx)] = p
	GameState.bump("plant", 1)
	MultiplayerManager.do_action("plot", {"i": plot.idx, "p": p})
	refresh_plots()

func harvest_plot(idx: int) -> void:
	var p = GameState.plots.get(str(idx))
	if p == null or int(p.get("r", 0)) != 1:
		return
	if not GameState.use_energy(2.0):
		return
	var cid := str(p["c"])
	var crop: Dictionary = Content.CROPS[cid]
	GameState.add_item(cid, 1)
	GameState.bump("harvest_total", 1)
	GameState.bump("harvest:" + cid, 1)
	GameState.notify("Panen %s!" % crop["name"], Content.col(crop["color"]))
	var regrow := int(crop["regrow"])
	if regrow > 0:
		p["g"] = int(crop["days"]) - regrow
		p["r"] = 0
		p["w"] = 0
	else:
		p["c"] = ""
		p["g"] = 0
		p["w"] = 0
		p["r"] = 0
	GameState.plots[str(idx)] = p
	MultiplayerManager.do_action("plot", {"i": idx, "p": p})
	refresh_plots()

func harvest_orchard(i: int) -> void:
	var fruit := "apel" if i != 1 else "jeruk"
	var want_season := "autumn" if fruit == "apel" else "summer"
	var key := "orchard_%d_%d" % [i, GameState.day]
	if GameState.flags.has(key):
		GameState.notify("Buah belum matang lagi. Kembali besok.", Color(0.9, 0.9, 0.7))
		return
	if GameState.season_key() != want_season:
		GameState.notify("Buah %s hanya matang di musimnya." % Content.item_name(fruit), Color(0.9, 0.8, 0.6))
		return
	if not GameState.use_energy(3.0):
		return
	GameState.flags[key] = true
	var rng := RandomNumberGenerator.new()
	rng.seed = GameState.world_seed + GameState.day * 7 + i * 13
	var got := 1 + (1 if rng.randf() < 0.35 else 0)
	GameState.add_item(fruit, got)
	GameState.notify("Memetik %s x%d!" % [Content.item_name(fruit), got], Content.item_color(fruit))

# ===========================================================================
# Dialog NPC
# ===========================================================================
func talk_to_npc(id: String) -> void:
	var def: Dictionary = Content.NPCS[id]
	var name: String = def["name"]
	var lines: Array = []
	var first := not GameState.flags.has("talk_" + id)
	GameState.flags["talk_" + id] = true
	if first:
		GameState.bump("meet", 1)
		lines.append({"who": name, "text": def["intro"]})
	GameState.check_quests()

	# hadiah
	var sel := GameState.selected_item()
	if sel != "" and not Content.TOOLS.has(sel) and not sel.begins_with("benih_") and sel != "ayam":
		var taste := Content.is_gift_like(id, sel)
		if taste >= 0 and GameState.has_item(sel):
			var liked := taste == 3
			GameState.give_gift(id, sel)
			var thanks := "Terima kasih! Aku suka ini." if liked else "Makasih, ya..." if taste == 1 else "Eh... ini bukan seleraku, tapi makasih."
			lines.append({"who": name, "text": thanks})
			_show_npc_lines(id, lines, def)
			return

	# event hati tertunda
	if GameState.pending_heart_event == id:
		GameState.pending_heart_event = ""
		var evs: Dictionary = Content.HEART_EVENTS.get(id, {})
		var max_th := 0
		for th2 in evs.keys():
			if GameState.friendship(id) >= int(th2):
				max_th = maxf(max_th, float(th2))
		if max_th > 0:
			for line in evs[int(max_th)]:
				lines.append({"who": name, "text": line})

	# pasangan
	if GameState.spouse == id:
		var day_key := "spouse_gift_%d" % GameState.day
		if not GameState.flags.has(day_key) and GameState.hour > 8.0:
			GameState.flags[day_key] = true
			var gifts := ["sup", "kue", "ramuan"]
			var g: String = gifts[abs(hash(str(GameState.day))) % gifts.size()]
			GameState.add_item(g, 1)
			lines.append({"who": name, "text": "Selamat pagi, sayang. Kuberi %s untukmu." % Content.item_name(g)})

	if lines.is_empty():
		# pilih dialog dasar
		var season_key := GameState.season_key()
		var chat: Dictionary = def.get("chat", {})
		var pool: Array = chat.get(season_key, [])
		var heart_lines: Dictionary = def.get("heart", {})
		var best := ""
		var best_h := -1
		for th3 in heart_lines:
			var hh := int(th3)
			if GameState.friendship(id) >= hh and hh > best_h:
				best_h = hh
				best = str(heart_lines[th3])
		if best != "" and GameState.day % 2 == 0:
			lines.append({"who": name, "text": best})
		elif not pool.is_empty():
			lines.append({"who": name, "text": pool[GameState.day % pool.size()]})
		else:
			lines.append({"who": name, "text": "Hari yang indah, ya?"})

	_show_npc_lines(id, lines, def)

func _show_npc_lines(id: String, lines: Array, def: Dictionary) -> void:
	var choices: Array = []
	# lamaran
	if bool(def["romance"]) and GameState.spouse == "" and GameState.hearts(id) >= 10 and GameState.has_item("cincin"):
		choices.append({"text": "💍 Lamar %s dengan cincin" % def["name"], "cmd": "marry:" + id})
	# toko rina
	if id == "rina":
		choices.append({"text": "Buka toko", "cmd": "shop"})
	# upgrade alat arif
	if id == "arif":
		for tool_id in ["kapak", "linggis"]:
			if GameState.has_item(tool_id):
				var tier := int(GameState.tool_tier.get(tool_id, 1))
				if tier < 3:
					var cost := _upgrade_cost(tool_id, tier + 1)
					choices.append({"text": "Upgrade %s → lv%d (%s)" % [Content.TOOLS[tool_id]["name"], tier + 1, _cost_str(cost)], "cmd": "up:%s:%d" % [tool_id, tier + 1]})
	choices.append({"text": "Tutup", "cmd": "close"})
	ui.show_dialogue(lines, choices)

func _upgrade_cost(tool_id: String, tier: int) -> Dictionary:
	if tier == 2:
		return {"money": 500, "besi": 5}
	return {"money": 1500, "emas": 5, "permata": 1}

func _cost_str(cost: Dictionary) -> String:
	var parts := []
	if int(cost.get("money", 0)) > 0:
		parts.append("%dg" % int(cost["money"]))
	for k in cost:
		if k != "money":
			parts.append("%s x%d" % [Content.item_name(str(k)), int(cost[k])])
	return ", ".join(parts)

# ===========================================================================
# Menu interaksi
# ===========================================================================
func open_bin_menu() -> void:
	var total := _sellable_total()
	if total <= 0:
		ui.show_dialogue([{"who": "Kotak Panen", "text": "Belum ada hasil yang bisa dijual."}], [{"text": "Tutup", "cmd": "close"}])
		return
	ui.show_dialogue([
		{"who": "Kotak Panen", "text": "Jual semua hasil panen sekarang? Perkiraan +%dg." % total}
	], [
		{"text": "Jual semua (+%dg)" % total, "cmd": "sell"},
		{"text": "Batal", "cmd": "close"},
	])

func _sellable_total() -> int:
	var total := 0
	for id in GameState.inventory:
		var sid := str(id)
		if Content.TOOLS.has(sid) or sid == "cincin" or sid == "ayam" or sid.begins_with("benih_"):
			continue
		total += Content.sell_price(sid) * int(GameState.inventory[sid])
	return total

func do_sell() -> void:
	var total := 0
	var count := 0
	var ids: Array = GameState.inventory.keys()
	for id in ids:
		var sid := str(id)
		if Content.TOOLS.has(sid) or sid == "cincin" or sid == "ayam" or sid.begins_with("benih_"):
			continue
		var n := int(GameState.inventory[sid])
		var price := Content.sell_price(sid)
		if price <= 0:
			continue
		total += price * n
		count += n
		GameState.bump("ship:" + sid, n)
		GameState.remove_item(sid, n)
	if total > 0:
		GameState.add_money(total)
		GameState.bump("ship_total", count)
		GameState.notify("Terjual %d barang +%dg!" % [count, total], Color(1, 0.9, 0.4))

func open_house_menu() -> void:
	var lines: Array = [
		{"who": "Rumah", "text": "Rumahmu saat ini level %d. Ada yang bisa kubantu?" % GameState.house_level}
	]
	var choices: Array = []
	if GameState.hour >= 17.0:
		choices.append({"text": "Tidur (akhiri hari)", "cmd": "sleep"})
	else:
		choices.append({"text": "Tidur (baru bisa setelah jam17)", "cmd": "sleep_too_early"})
	if GameState.house_level < 3:
		var cost := _house_cost(GameState.house_level + 1)
		choices.append({"text": "Upgrade rumah → lv%d (%s)" % [GameState.house_level + 1, _cost_str(cost)], "cmd": "house_up"})
	choices.append({"text": "Simpan game", "cmd": "save"})
	choices.append({"text": "Tutup", "cmd": "close"})
	ui.show_dialogue(lines, choices)

func _house_cost(lvl: int) -> Dictionary:
	match lvl:
		1:
			return {"money": 2000, "kayu": 20}
		2:
			return {"money": 5000, "kayu": 50, "besi": 5}
		_:
			return {"money": 10000, "kayu": 100, "emas": 5}

func open_coop_menu() -> void:
	var lines: Array = [
		{"who": "Kandang", "text": "Ayam: %d. %s" % [GameState.chickens, "Sudah diberi pakan hari ini." if GameState.chickens_fed else "Belum diberi pakan hari ini."]}
	]
	var choices: Array = []
	if not GameState.chickens_fed and GameState.chickens > 0:
		choices.append({"text": "Beri pakan (10g) → telur besok", "cmd": "feed"})
	choices.append({"text": "Tutup", "cmd": "close"})
	ui.show_dialogue(lines, choices)

func use_kuil() -> void:
	if not bool(GameState.wflags.get("kuil", false)):
		ui.show_dialogue([{"who": "Kuil", "text": "Kuil ini diam membeku. Butuh persembahan mineral untuk mengaktifkannya (misi Bab5)."}], [{"text": "Tutup", "cmd": "close"}])
		return
	if bool(GameState.bundles.get("b_sunga", false)):
		ui.show_dialogue([{"who": "Kuil", "text": "Persembahanmu diterima. Sungai kini tenang dan memberkati kebunmu."}], [{"text": "Terima kasih", "cmd": "close"}])
		return
	if GameState.can_deliver_bundle("b_sunga"):
		ui.show_dialogue([{"who": "Kuil", "text": "Letakkan persembahan bunga di altar."}], [
			{"text": "Persembahkan (2 Marigold + 2 Mawar)", "cmd": "deliver_sunga"},
			{"text": "Batal", "cmd": "close"},
		])
	else:
		ui.show_dialogue([{"who": "Kuil", "text": "Persembahan yang diterima:2 Marigold dan2 Mawar."}], [{"text": "Tutup", "cmd": "close"}])

func use_festival() -> void:
	var fs := GameState.current_festivals()
	if fs.is_empty():
		return
	var f: Dictionary = fs[0]
	var fkey := "fdone_%s_%d" % [f["id"], GameState.year()]
	if GameState.flags.has(fkey):
		ui.show_dialogue([{"who": f["name"], "text": "Sudah merayakan tahun ini. Sampai tahun depan!"}], [{"text": "Tutup", "cmd": "close"}])
		return
	var lines: Array = [
		{"who": "🎉 " + str(f["name"]), "text": str(f["desc"])},
		{"who": "Warga", "text": "Hidup Desa Sungai Emas! Ayo ikut merayakan!"}
	]
	var choices: Array = []
	if str(f["id"]) == "f_lomba":
		choices.append({"text": "Ikut lomba panen! (butuh150 total panen untuk menang)", "cmd": "fest:" + str(f["id"]) + ":win"})
		choices.append({"text": "Ikut bersenang-senang saja", "cmd": "fest:" + str(f["id"]) + ":fun"})
	else:
		choices.append({"text": "Ikut merayakan!", "cmd": "fest:" + str(f["id"]) + ":fun"})
	choices.append({"text": "Nanti saja", "cmd": "close"})
	ui.show_dialogue(lines, choices)

# ===========================================================================
# Perintah (dipanggil DialogueUI)
# ===========================================================================
func handle_cmd(cmd: String) -> void:
	var parts := cmd.split(":")
	match parts[0]:
		"close":
			ui.close_dialogue()
		"shop":
			ui.close_dialogue()
			ui.toggle_panel("shop")
		"sell":
			do_sell()
			ui.close_dialogue()
		"sleep":
			ui.close_dialogue()
			request_sleep()
		"sleep_too_early":
			ui.show_dialogue([{"who": "Rumah", "text": "Masih terlalu pagi untuk tidur. Selesaikan pekerjaanmu dulu (jam17 ke atas)."}], [{"text": "Tutup", "cmd": "close"}])
		"save":
			if MultiplayerManager.mode == "offline":
				GameState.save_game()
				GameState.notify("Game tersimpan!", Color(0.6, 1, 0.6))
			else:
				GameState.notify("Menyimpan hanya bisa di mode single player.", Color(1, 0.7, 0.5))
			ui.close_dialogue()
		"house_up":
			_do_house_up()
		"feed":
			if GameState.spend_money(10):
				MultiplayerManager.do_action("fed", {"v": 1})
				GameState.chickens_fed = true
				GameState.notify("Ayam diberi pakan! Besok telur menanti.", Color(1, 0.9, 0.6))
			ui.close_dialogue()
		"marry":
			if parts.size() > 1:
				var nid := parts[1]
				ui.close_dialogue()
				GameState.marry(nid)
				ui.show_dialogue([
					{"who": Content.NPCS[nid]["name"], "text": "Ya... seribu kali ya!"},
					{"who": "Desa", "text": "Selamat menikah! %s kini tinggal bersamamu." % Content.NPCS[nid]["name"]}
				], [{"text": "Bahagia!", "cmd": "close"}])
		"up":
			if parts.size() > 2:
				_do_upgrade(parts[1], int(parts[2]))
		"deliver_sunga":
			if GameState.deliver_bundle("b_sunga"):
				ui.show_dialogue([{"who": "Kuil", "text": "Persembahan diterima. Sungai memberkati kebunmu — tanaman tumbuh lebih cepat!"}], [{"text": "Terima kasih", "cmd": "close"}])
			else:
				ui.close_dialogue()
		"fest":
			if parts.size() > 2:
				_do_festival(parts[1], parts[2])

func _do_house_up() -> void:
	var next := GameState.house_level + 1
	var cost := _house_cost(next)
	for k in cost:
		if k == "money":
			if GameState.money < int(cost[k]):
				GameState.notify("Uang tidak cukup untuk upgrade rumah.", Color(1, 0.5, 0.4))
				ui.close_dialogue()
				return
		else:
			if not GameState.has_item(str(k), int(cost[k])):
				GameState.notify("Bahan kurang: butuh %s" % _cost_str(cost), Color(1, 0.6, 0.5))
				ui.close_dialogue()
				return
	for k in cost:
		if k == "money":
			GameState.spend_money(int(cost[k]))
		else:
			GameState.remove_item(str(k), int(cost[k]))
	MultiplayerManager.do_action("house", {"v": next})
	GameState.house_level = next
	_rebuild_house()
	GameState.notify("Rumah upgrade ke level %d!" % next, Color(0.7, 1, 0.7))
	ui.close_dialogue()

func _do_upgrade(tool_id: String, tier: int) -> void:
	if int(GameState.tool_tier.get(tool_id, 1)) >= tier:
		return
	var cost := _upgrade_cost(tool_id, tier)
	for k in cost:
		if k == "money":
			if GameState.money < int(cost[k]):
				GameState.notify("Uang tidak cukup.", Color(1, 0.5, 0.4))
				ui.close_dialogue()
				return
		else:
			if not GameState.has_item(str(k), int(cost[k])):
				GameState.notify("Bahan kurang: %s" % _cost_str(cost), Color(1, 0.6, 0.5))
				ui.close_dialogue()
				return
	for k in cost:
		if k == "money":
			GameState.spend_money(int(cost[k]))
		else:
			GameState.remove_item(str(k), int(cost[k]))
	GameState.tool_tier[tool_id] = tier
	if tool_id == "kapak" and tier == 2:
		GameState.flags["axe_t2"] = true
	GameState.check_quests()
	GameState.notify("%s naik ke level %d! Lebih hemat energi & kuat." % [Content.TOOLS[tool_id]["name"], tier], Color(0.7, 0.95, 1))
	ui.close_dialogue()

func _do_festival(fid: String, mode: String) -> void:
	var f: Dictionary = {}
	for ff in Content.FESTIVALS:
		if str(ff["id"]) == fid:
			f = ff
	if f.is_empty():
		return
	var fkey := "fdone_%s_%d" % [fid, GameState.year()]
	if GameState.flags.has(fkey):
		ui.close_dialogue()
		return
	GameState.flags[fkey] = true
	var reward := int(f.get("rm", 0))
	if mode == "win":
		if int(GameState.counters.get("harvest_total", 0)) >= 150:
			reward += 3000
			GameState.flags["menang_lomba"] = true
			GameState.notify("🏆 Kamu MENANG lomba panen!", Color(1, 0.9, 0.3))
		else:
			reward += 500
			GameState.notify("Kamu ikut lomba... belum cukup panen, tapi tetap seru!", Color(1, 0.8, 0.5))
		GameState.check_quests()
	if reward > 0:
		GameState.add_money(reward)
	if f.has("ri"):
		for k in f["ri"]:
			GameState.add_item(str(k), int(f["ri"][k]))
	for id in Content.NPCS:
		GameState.add_friend(str(id), 12)
	ui.show_dialogue([
		{"who": "🎉 " + str(f["name"]), "text": "Perayaan selesai! Semua warga senang. +%dg" % reward}
	], [{"text": "Sampai jumpa!", "cmd": "close"}])

func request_sleep() -> void:
	if MultiplayerManager.mode == "client":
		MultiplayerManager.request_sleep()
		return
	host_sleep()

func host_sleep(reason: String = "") -> void:
	if MultiplayerManager.mode == "offline":
		GameState.save_game()
	if reason != "":
		GameState.notify(reason, Color(1, 0.6, 0.5))
	GameState.advance_day_from_host()
	if MultiplayerManager.mode == "host":
		MultiplayerManager.broadcast_day()

func _exit_tree() -> void:
	if MultiplayerManager.world == self:
		MultiplayerManager.world = null

# ===========================================================================
# Aksi dunia bersama (dipanggil MultiplayerManager)
# ===========================================================================
func apply_action(kind: String, payload: Dictionary) -> void:
	match kind:
		"plot":
			var i := int(payload.get("i", -1))
			if i >= 0:
				GameState.plots[str(i)] = payload.get("p", {})
				if i < plot_nodes.size():
					plot_nodes[i].refresh()
		"tree":
			var ti := int(payload.get("i", -1))
			if ti >= 0:
				GameState.trees[str(ti)] = payload.get("s", {})
				_set_tree_visual(ti, int(GameState.trees[str(ti)].get("a", 1)) == 1)
		"rock":
			var ri := int(payload.get("i", -1))
			if ri >= 0:
				GameState.rocks[str(ri)] = payload.get("s", {})
				_set_rock_visual(ri, int(GameState.rocks[str(ri)].get("a", 1)) == 1)
		"wflag":
			GameState.wflags[str(payload.get("k", ""))] = true
			_update_barriers()
		"fed":
			GameState.chickens_fed = int(payload.get("v", 0)) == 1
		"chickens":
			GameState.chickens = int(payload.get("v", 0))
			_refresh_chickens()
		"house":
			GameState.house_level = int(payload.get("v", 0))
			_rebuild_house()

func _refresh_chickens() -> void:
	for c in chicken_nodes:
		c.queue_free()
	chicken_nodes.clear()
	var L: Dictionary = Content.LAYOUT
	var rng := RandomNumberGenerator.new()
	rng.seed = GameState.world_seed + 99
	for i in GameState.chickens:
		var ch := Node3D.new()
		var body := MeshInstance3D.new()
		var bm := SphereMesh.new()
		bm.radius = 0.3
		bm.height = 0.5
		body.mesh = bm
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.95, 0.9, 0.8)
		body.material_override = m
		body.position.y = 0.35
		ch.add_child(body)
		var head := MeshInstance3D.new()
		var hm := SphereMesh.new()
		hm.radius = 0.14
		hm.height = 0.24
		head.mesh = hm
		var hm2 := StandardMaterial3D.new()
		hm2.albedo_color = Color(0.9, 0.85, 0.75)
		head.material_override = hm2
		head.position = Vector3(0.2, 0.6, 0)
		ch.add_child(head)
		var ang := rng.randf() * TAU
		var r := rng.randf_range(1.0, 5.0)
		ch.position = Vector3(float(L["coop"][0]) + cos(ang) * r, _height(float(L["coop"][0]), float(L["coop"][1])), float(L["coop"][1]) + sin(ang) * r)
		ch.set_meta("phase", rng.randf() * TAU)
		add_child(ch)
		chicken_nodes.append(ch)

func _physics_process(_delta: float) -> void:
	# ayam berjalan ringan (deterministik)
	var t := GameState.hour * 40.0
	for i in chicken_nodes.size():
		var ch: Node3D = chicken_nodes[i]
		var phase := float(ch.get_meta("phase", 0.0))
		ch.rotation.y = sin(t * 0.1 + phase) * 2.0
