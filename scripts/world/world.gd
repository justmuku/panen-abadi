class_name World
extends Node3D
## Dunia 3D: membangun desa, menjalankan siang/malam, musim, cuaca,
## mencari sasaran aksi terdekat, dan menjalankan seluruh interaksi.

const PlayerScript := preload("res://scripts/player/player.gd")
const NPCScript := preload("res://scripts/npc/npc.gd")
const UIScript := preload("res://scripts/ui/game_ui.gd")

# Halaman yang selalu kosong: [x, z, setengah lebar, setengah panjang]
const CLEAR := [[62.0, 72.0, 7.0, 9.0], [50.0, 41.0, 5.0, 4.0], [84.0, 55.0, 8.0, 6.0], [-32.0, 0.0, 6.0, 4.0], [14.0, -11.0, 6.0, 4.0], [-10.0, 10.0, 12.0, 12.0], [52.0, 60.0, 3.0, 3.0],
	[-138.0, -54.0, 9.0, 8.0], [-153.0, -67.0, 7.0, 5.0], [45.0, 150.0, 3.0, 5.0], [37.0, 171.0, 6.0, 6.0], [57.0, 162.0, 6.0, 6.0], [64.0, 185.0, 4.0, 4.0], [30.0, 160.0, 4.0, 4.0]]

var ui: Control
var terrain: Terrain
var sun: DirectionalLight3D
var env_node: WorldEnvironment
var sky: MeshInstance3D
var sky_mat: ShaderMaterial

var plot_nodes: Array = []
var soil_mm: MultiMeshInstance3D
var npcs: Dictionary = {}
var players_root: Node3D
var orchard: Array = []
var chicken_nodes: Array = []
var cow_nodes: Array = []
var tree_pos: Array = []
var tree_nodes: Array = []
var stump_nodes: Array = []
var rock_pos: Array = []
var rock_zone: Array = []
var rock_nodes: Array = []
var forage_nodes: Dictionary = {}   # indeks -> [node, id barang]

var rain: CPUParticles3D
var snow: CPUParticles3D
var festival_marker: Node3D
var bridge_ok: Node3D
var bridge_broken: Node3D
var mine_bars: Node3D
var deep_bars: Node3D
var greenhouse: Node3D
var kuil_light: OmniLight3D
var windmill_blades: Node3D
var beacon: Node3D
var lamps: Array = []
var target_ring: MeshInstance3D
var quest_arrow: MeshInstance3D
var bobber: MeshInstance3D
var line_mesh: MeshInstance3D
var child_rig: CharacterRig

var target: Dictionary = {}         # sasaran aksi saat ini
var action_held := false
var fishing := {}                   # keadaan memancing
var _nav := AStarGrid2D.new()
var _blocks: Array = []             # Rect2 rintangan jalur warga
var _sync_accum := 0.0
var _scan := 0.0
var _slow := 0.0
var _house_node: Node3D
var _house_body: StaticBody3D
var _house_lvl := -1
var _grass: Array = []
var _puff: Mesh
var _blobs: MultiMeshInstance3D
var _sleeping := false
var _talk_id := ""
var inside := ""           # ruangan tempat pemain ini berada
var rooms := {}            # id -> Interior
var placing := {}          # perabot yang sedang dipindah: {id, rot, node, from}
var decor_mode := false
var cutscene := ""         # sedang berlayar dsb.
var camp: Node3D
var hut: Node3D
var ferry: Node3D
var fire_light: OmniLight3D
var fireflies: Array = []

func _ready() -> void:
	terrain = Terrain.new()
	add_child(terrain)
	terrain.build()
	_build_sky()
	_build_landmarks()
	_build_village()
	_build_farm()
	_build_far_lands()
	_build_forest()
	_build_rocks()
	_build_grass()
	_build_fx()
	_build_blobs()
	players_root = Node3D.new()
	players_root.name = "Players"
	add_child(players_root)
	if MultiplayerManager.is_authority():
		for i in tree_pos.size():
			if not GameState.trees.has(str(i)):
				GameState.trees[str(i)] = {"a": 1, "rd": 0, "hp": 3}
		for i in rock_pos.size():
			if not GameState.rocks.has(str(i)):
				GameState.rocks[str(i)] = {"a": 1, "rd": 0, "hp": 3}
	_build_nav()
	_spawn_npcs()
	_refresh_all_visuals()
	MultiplayerManager.world = self
	ui = UIScript.new()
	add_child(ui)
	GameState.season_changed.connect(_on_season)
	MultiplayerManager.players_changed.connect(func():
		if is_inside_tree():
			get_tree().create_timer(1.2).timeout.connect(_announce))
	GameState.day_started.connect(_on_day)
	GameState.quests_changed.connect(_on_quests)
	_apply_season()
	apply_quality()
	_update_sky()
	GameState.check_quests.call_deferred()

func gy(x: float, z: float) -> float:
	return terrain.ground_y(x, z)

func at(x: float, z: float, up: float = 0.0) -> Vector3:
	return Vector3(x, terrain.ground_y(x, z) + up, z)

func puff_mesh() -> Mesh:
	if _puff == null:
		var k := MeshKit.new(1)
		k.ball(Vector3.ZERO, Vector3.ONE * 0.09, Color.WHITE, 4, 6)
		_puff = k.commit()
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_puff.surface_set_material(0, m)
	return _puff

# ===========================================================================
# Langit & cahaya
# ===========================================================================
func _build_sky() -> void:
	env_node = WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 1.6
	env.fog_enabled = Boot.failed("dunia") < 2
	env.fog_density = 0.0042
	env.fog_sky_affect = 0.0
	env_node.environment = env
	add_child(env_node)
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = false   # diatur di apply_quality
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.shadow_blur = 1.4
	sun.shadow_bias = 0.06
	sun.shadow_normal_bias = 1.6
	add_child(sun)
	sky = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 360.0
	sm.height = 720.0
	sm.radial_segments = 24
	sm.rings = 14
	sky.mesh = sm
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = preload("res://shaders/sky.gdshader")
	sky_mat.set_shader_parameter("noise_tex", terrain.noise_tex)
	sky.material_override = sky_mat
	sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sky.custom_aabb = AABB(Vector3.ONE * -400, Vector3.ONE * 800)
	add_child(sky)
	sky.visible = not Boot.plain("langit")

func _update_sky() -> void:
	if inside != "":
		_indoor_light()
		return
	sky.visible = not Boot.plain("langit")
	env_node.environment.fog_enabled = Boot.failed("dunia") < 2
	var t := GameState.hour
	var wet := GameState.weather_kind() != "clear"
	var day := smoothstep(5.2, 7.6, t) * (1.0 - smoothstep(17.6, 19.6, t))
	var dusk := maxf(0.0, 1.0 - absf(t - 18.2) / 1.5) + maxf(0.0, 1.0 - absf(t - 6.3) / 1.1)
	dusk = clampf(dusk, 0.0, 1.0) * (0.35 if wet else 1.0)
	var arc := clampf((t - 5.5) / 13.5, 0.0, 1.0)
	var el := maxf(sin(PI * arc) * 1.05, 0.2)
	var night := 1.0 - day
	if night > 0.6:
		el = 0.8
	sun.rotation = Vector3(-el, lerpf(-1.9, 1.1, arc) if night <= 0.6 else 0.5, 0)
	sun.light_energy = lerpf(0.5, 1.35 if not wet else 0.75, day)
	sun.light_color = Color(0.55, 0.68, 1.0).lerp(Color(1.0, 0.96, 0.86), day).lerp(Color(1.0, 0.66, 0.38), dusk * 0.65)
	var top := Color(0.03, 0.05, 0.16).lerp(Color(0.24, 0.52, 0.88) if not wet else Color(0.45, 0.54, 0.62), day).lerp(Color(0.38, 0.32, 0.6), dusk * 0.45)
	var hor := Color(0.1, 0.13, 0.27).lerp(Color(0.72, 0.87, 0.95) if not wet else Color(0.66, 0.72, 0.76), day).lerp(Color(1.0, 0.64, 0.42), dusk * 0.8)
	sky_mat.set_shader_parameter("top", top)
	sky_mat.set_shader_parameter("horizon", hor)
	sky_mat.set_shader_parameter("sun_dir", sun.global_transform.basis.z)
	sky_mat.set_shader_parameter("sun_col", sun.light_color)
	sky_mat.set_shader_parameter("stars", night * (0.0 if wet else 1.0))
	sky_mat.set_shader_parameter("cover", 0.72 if wet else 0.46)
	sky_mat.set_shader_parameter("cloud_col", Color(0.13, 0.16, 0.28).lerp(Color(1, 1, 1) if not wet else Color(0.72, 0.75, 0.8), day).lerp(Color(1.0, 0.72, 0.58), dusk * 0.6))
	var env := env_node.environment
	env.fog_light_color = hor
	env.background_color = hor.lerp(top, 0.35)
	env.fog_density = 0.008 if wet else 0.0036
	env.ambient_light_color = Color(0.42, 0.5, 0.8).lerp(Color(0.72, 0.82, 0.95), day).lerp(Color(0.95, 0.72, 0.62), dusk * 0.4)
	env.ambient_light_energy = lerpf(0.72, 0.62, day)
	if not sun.shadow_enabled:
		# tanpa bayangan nyata, OpenGL menjumlahkan cahaya lebih redup; samakan terangnya
		sun.light_energy *= lerpf(1.1, 1.75, day)
		env.ambient_light_energy *= lerpf(1.15, 1.5, day)
	Fx.put("night_glow", smoothstep(0.35, 0.8, night))
	for l in lamps:
		l.visible = night > 0.5 and int(GameState.settings["quality"]) > 0 and not Boot.plain("lampu")
	if beacon:
		beacon.visible = night > 0.4 and GameState.wflags.has("mercusuar")

func _indoor_light() -> void:
	var env := env_node.environment
	sky.visible = false
	env.fog_enabled = false
	env.background_color = Color(0.17, 0.13, 0.12)
	var dark := GameState.hour >= 18.5 or GameState.hour < 5.5
	env.ambient_light_color = Color(0.72, 0.68, 0.9) if dark else Color(0.95, 0.93, 0.95)
	env.ambient_light_energy = 0.62 if dark else 0.82
	sun.rotation = Vector3(-0.95, -0.55, 0)
	sun.light_color = Color(1.0, 0.84, 0.62) if dark else Color(1.0, 0.95, 0.86)
	sun.light_energy = (0.55 if dark else 0.82) * (1.0 if sun.shadow_enabled else 1.5)
	Fx.put("night_glow", 1.0 if dark else 0.0)

func apply_quality() -> void:
	var bad := Boot.failed("dunia") > 0   # pernah crash di HP ini
	var q := 0 if bad else int(GameState.settings["quality"])
	var vp := get_viewport()
	# HP: gambar penuh langsung ke layar, tanpa buffer tambahan, kecuali di mode Hemat
	vp.scaling_3d_scale = ([0.7, 1.0, 1.0] if Boot.mobile() else [0.6, 0.8, 1.0])[q] if not bad else 1.0
	# MSAA di OpenGL ES bergantung driver; di HP dimatikan supaya aman
	vp.msaa_3d = Viewport.MSAA_DISABLED if Boot.mobile() else [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][q]
	var real := q > 0 and Boot.real_shadows()
	sun.shadow_enabled = real
	_blobs.visible = not real
	for r in find_children("*", "CharacterRig", true, false):
		r.shade.visible = not real
	for a in chicken_nodes + cow_nodes:
		a.get_node("Teduh").visible = not real
	sun.directional_shadow_max_distance = [20.0, 36.0, 60.0][q]
	_update_sky.call_deferred()
	if real:
		RenderingServer.directional_shadow_atlas_set_size([1024, 2048, 4096][q], true)
	for g in _grass:
		g.visible = q > 0
		g.visibility_range_end = 38.0 if q < 2 else 60.0
	Fx.put("wind_power", 1.0 if q > 0 else 0.0)

# ===========================================================================
# Bangunan
# ===========================================================================
func _static_box(parent: Node3D, pos: Vector3, size: Vector3, yaw: float = 0.0, layer: int = 1) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = layer
	body.collision_mask = 0
	body.position = pos
	body.rotation.y = yaw
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	cs.shape = b
	body.add_child(cs)
	parent.add_child(body)
	return body

var _blk := {}      # petak 8 m -> rintangan di sekitarnya, supaya pencarian tempat kosong cepat

func _add_block(r: Rect2) -> void:
	_blocks.append(r)
	var g := r.grow(4.0)
	for z in range(int(floor(g.position.y / 8.0)), int(floor(g.end.y / 8.0)) + 1):
		for x in range(int(floor(g.position.x / 8.0)), int(floor(g.end.x / 8.0)) + 1):
			var k := Vector2i(x, z)
			if not _blk.has(k):
				_blk[k] = []
			_blk[k].append(r)

func _block(x: float, z: float, w: float, d: float) -> void:
	_add_block(Rect2(x - w * 0.5, z - d * 0.5, w, d))

func _place(mesh: Mesh, x: float, z: float, yaw: float = 0.0, w: float = 0.0, d: float = 0.0, h: float = 3.0, layer: int = 1) -> MeshInstance3D:
	var mi := Models.node(mesh, at(x, z), yaw)
	add_child(mi)
	if w > 0.0:
		_static_box(self, at(x, z, h * 0.5), Vector3(w, h, d), yaw, layer)
		var turn := absf(sin(yaw)) > 0.7
		_block(x, z, (d if turn else w) + 0.8, (w if turn else d) + 0.8)
	return mi

func _sign(text: String, pos: Vector3, size: int = 44) -> Label3D:
	var lb := Label3D.new()
	lb.text = text
	lb.font = UIKit.font(600)
	lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lb.font_size = size
	lb.outline_size = 14
	lb.outline_modulate = Color(0.25, 0.15, 0.08, 0.9)
	lb.modulate = Color(1, 0.96, 0.85)
	lb.pixel_size = 0.007
	lb.position = pos
	lb.visibility_range_end = 45.0
	add_child(lb)
	return lb

func _smoke(pos: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.amount = 9
	p.lifetime = 4.0
	p.mesh = puff_mesh()
	p.direction = Vector3(0.25, 1, 0)
	p.spread = 9.0
	p.initial_velocity_min = 0.5
	p.initial_velocity_max = 0.8
	p.gravity = Vector3(0.08, 0.05, 0)
	p.scale_amount_min = 1.8
	p.scale_amount_max = 3.4
	var cv := Curve.new()
	cv.add_point(Vector2(0, 0.35))
	cv.add_point(Vector2(0.5, 1))
	cv.add_point(Vector2(1, 0))
	p.scale_amount_curve = cv
	p.color = Color(0.92, 0.92, 0.94)
	p.position = pos
	p.visibility_range_end = 60.0
	add_child(p)

func _lamp(x: float, z: float, yaw: float = 0.0) -> void:
	_place(Models.prop("lamp"), x, z, yaw, 0.3, 0.3, 3.0, 2)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.76, 0.42)
	l.light_energy = 1.7
	l.omni_range = 9.0
	l.omni_attenuation = 1.3
	l.position = at(x, z, 2.7) + Vector3(cos(yaw) * 0.55, 0, -sin(yaw) * 0.55)
	l.distance_fade_enabled = true
	l.distance_fade_begin = 28.0
	l.distance_fade_length = 8.0
	add_child(l)
	lamps.append(l)

func _build_landmarks() -> void:
	var L: Dictionary = Content.LAYOUT
	# jembatan
	var bx := float(L["river_x"])
	var bz := float(L["bridge_z"])
	bridge_ok = Models.node(Models.prop("plank_bridge"), Vector3(bx, 0, bz))
	bridge_broken = Models.node(Models.prop("broken_bridge"), Vector3(bx, 0, bz))
	add_child(bridge_ok)
	add_child(bridge_broken)
	_static_box(bridge_ok, Vector3(0, -0.12, 0), Vector3(16.0, 0.5, 3.4))
	for s in [-1.0, 1.0]:
		_static_box(bridge_ok, Vector3(0, 0.8, s * 1.72), Vector3(15.0, 1.6, 0.2), 0.0, 2)
	terrain.platforms.append({"id": "jembatan", "rect": Rect2(bx - 8.0, bz - 1.7, 16.0, 3.4), "y": 0.13, "open": false})
	# dermaga
	var dx := float(L["dock"][0])
	var dz := float(L["dock"][1]) - 2.6
	var dock := Models.node(Models.prop("dock"), Vector3(dx, 0.02, dz))
	add_child(dock)
	_static_box(dock, Vector3(0, -0.2, 9.2), Vector3(3.0, 0.5, 18.6))
	terrain.platforms.append({"id": "dermaga", "rect": Rect2(dx - 1.5, dz, 3.0, 18.4), "y": 0.07, "open": true})
	for q in [[dx + 3.2, dz + 8.0, 0.3], [dx - 9.0, dz + 9.5, -0.6]]:
		var boat := Models.node(Models.prop("boat"), Vector3(q[0], Terrain.WATER_Y - 0.1, q[1]), q[2])
		add_child(boat)
		var tw := boat.create_tween().set_loops()
		tw.tween_property(boat, "rotation:z", 0.05, 1.7).set_trans(Tween.TRANS_SINE)
		tw.tween_property(boat, "rotation:z", -0.05, 1.7).set_trans(Tween.TRANS_SINE)
	# mercusuar
	_place(Models.prop("lighthouse"), L["lighthouse"][0], L["lighthouse"][1], PI, 5.0, 5.0, 12.0)
	beacon = Node3D.new()
	beacon.position = at(L["lighthouse"][0], L["lighthouse"][1], 12.0)
	var k := MeshKit.new(1)
	for s in [-1.0, 1.0]:
		k.tube([[Vector3(0, 0, 0), 0.35, 0.35, Color(1, 0.93, 0.7, 0.22)], [Vector3(s * 24.0, -0.4, 0), 2.0, 2.0, Color(1, 0.93, 0.7, 0.1)], [Vector3(s * 52.0, -0.8, 0), 4.4, 4.4, Color(1, 0.93, 0.7, 0.0)]], 12, false, false)
	var bm := StandardMaterial3D.new()
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.vertex_color_use_as_albedo = true
	bm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.cull_mode = BaseMaterial3D.CULL_DISABLED
	bm.disable_fog = true
	var beam := Models.node(k.commit(bm))
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beacon.add_child(beam)
	add_child(beacon)
	# kincir
	var wx := float(L["windmill"][0])
	var wz := float(L["windmill"][1])
	_place(Models.prop("windmill"), wx, wz, 0.0, 3.8, 3.8, 7.0)
	windmill_blades = Models.node(Models.prop("blades"), at(wx, wz, 5.9) + Vector3(0, 0, 2.0))
	add_child(windmill_blades)
	# tambang
	for q in [["mine_gate_z", 0], ["deep_gate_z", 1]]:
		var z := float(L[q[0]])
		var g := Models.node(Models.prop("gate"), at(0, z))
		add_child(g)
		for x in [-4.0, 4.0]:
			_static_box(self, at(x, z, 1.7), Vector3(0.6, 3.6, 0.6))
		var bars := Models.node(Models.prop("gate_bars"), at(0, z))
		add_child(bars)
		_static_box(bars, Vector3(0, 2.5, 0), Vector3(9.5, 5.0, 0.7))
		if q[1] == 0:
			mine_bars = bars
		else:
			deep_bars = bars
	for i in 10:
		var a := i * 0.66 + 0.3
		var c := Models.node(Models.rock("deep", i % 3), at(cos(a) * 10.0, float(L["deep"][1]) + sin(a) * 10.0, -0.15), a, 1.7)
		if absf(cos(a) * 10.0) > 4.5 or sin(a) < 0.0:
			add_child(c)
		else:
			c.free()
	for q in [[-5.0, -60.0], [6.5, -66.0], [-12.0, -84.0]]:
		_place(Models.prop("barrel"), q[0], q[1], 0.0, 0.7, 0.7, 1.0, 2)
	var dl := OmniLight3D.new()
	dl.light_color = Color(0.45, 0.85, 1.0)
	dl.light_energy = 1.3
	dl.omni_range = 16.0
	dl.position = at(0, float(L["deep"][1]), 3.5)
	add_child(dl)
	# kuil
	var kx := float(L["kuil"][0])
	var kz := float(L["kuil"][1])
	_place(Models.prop("shrine"), kx, kz)
	var body := StaticBody3D.new()
	body.position = at(kx, kz)
	for i in 3:
		var cs := CollisionShape3D.new()
		var cy := CylinderShape3D.new()
		cy.radius = 5.1 - i * 0.8
		cy.height = 0.3 * (i + 1)
		cs.shape = cy
		cs.position.y = 0.15 * (i + 1)
		body.add_child(cs)
	add_child(body)
	_static_box(self, at(kx, kz, 1.3), Vector3(1.8, 1.6, 1.8))
	_block(kx, kz, 9.0, 9.0)
	kuil_light = OmniLight3D.new()
	kuil_light.light_color = Color(0.4, 1.0, 0.9)
	kuil_light.light_energy = 2.2
	kuil_light.omni_range = 13.0
	kuil_light.position = at(kx, kz, 3.2)
	kuil_light.visible = false
	add_child(kuil_light)

## Hutan pinus, danau air terjun, dan Pulau Kelapa
func _build_far_lands() -> void:
	# rumah penjaga hutan
	_place(Models.house("sekar", 5.6, 4.8, 2.9, Color(0.62, 0.45, 0.3), Color(0.3, 0.42, 0.32), {"porch": true, "door_col": Color(0.75, 0.55, 0.3), "shutter": Color(0.86, 0.7, 0.4)}), -138, -57.5, 0.0, 5.6, 4.8, 3.9)
	_smoke(at(-139.6, -58.4, 6.4))
	_lamp(-133.5, -51.5, PI)
	for q in [[-142.5, -53.0], [-142.0, -51.8]]:
		_place(Models.prop("log_pile"), q[0], q[1], 0.1, 1.5, 0.8, 0.9, 2)
	# batu besar di kaki air terjun
	for q in [[-163.6, -95.2, 2.3, 0.4], [-152.8, -95.4, 2.1, 1.7], [-166.5, -92.8, 1.4, 2.9], [-150.0, -93.6, 1.3, 0.2], [-162.5, -99.0, 2.2, 1.1], [-153.6, -99.2, 2.0, 3.0]]:
		var y := maxf(gy(q[0], q[1]) - 0.5, -2.2)
		add_child(Models.node(Models.prop("moss_rock"), Vector3(q[0], y, q[1]), q[3], q[2]))
	var mist := CPUParticles3D.new()
	mist.amount = 26
	mist.lifetime = 2.4
	mist.mesh = puff_mesh()
	mist.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	mist.emission_box_extents = Vector3(3.2, 0.2, 0.8)
	mist.direction = Vector3(0, 1, 0.5)
	mist.spread = 35.0
	mist.initial_velocity_min = 0.6
	mist.initial_velocity_max = 1.5
	mist.gravity = Vector3(0, -0.4, 0)
	mist.scale_amount_min = 1.6
	mist.scale_amount_max = 4.2
	mist.color = Color(0.93, 0.98, 1.0)
	mist.position = Vector3(Terrain.LAKE.x, -0.9, -94.4)
	mist.visibility_range_end = 80.0
	add_child(mist)
	# perkemahan (muncul setelah misinya selesai)
	camp = Node3D.new()
	var cp: Array = Content.LAYOUT["camp"]
	camp.position = at(cp[0], cp[1])
	camp.add_child(Models.node(Models.prop("campfire")))
	camp.add_child(Models.node(Models.prop("tent"), Vector3(-4.4, 0, 1.6), 0.9))
	_static_box(camp, Vector3(-4.4, 0.8, 1.6), Vector3(2.0, 1.6, 2.4), 0.9, 2)
	_static_box(camp, Vector3(0, 0.3, 0), Vector3(1.1, 0.6, 1.1), 0.0, 2)
	for i in 4:
		var a := 0.5 + i * 1.05
		camp.add_child(Models.node(Models.prop("log_seat"), Vector3(cos(a) * 2.3, 0, sin(a) * 2.3), -a + PI / 2))
	fire_light = OmniLight3D.new()
	fire_light.light_color = Color(1.0, 0.62, 0.28)
	fire_light.light_energy = 2.4
	fire_light.omni_range = 11.0
	fire_light.position.y = 1.3
	camp.add_child(fire_light)
	add_child(camp)
	for q in [[-150.0, -72.0], [-160.0, -68.0], [-140.0, -44.0], [-128.0, -56.0]]:
		_fireflies(at(q[0], q[1], 1.3))
	# pulau
	var dx: float = Content.LAYOUT["dock2"][0]
	var dz: float = Content.LAYOUT["dock2"][1]
	var dock := Models.node(Models.prop("dock"), Vector3(dx, 0.02, dz), PI)
	add_child(dock)
	_static_box(dock, Vector3(0, -0.2, 9.2), Vector3(3.0, 0.5, 18.6))
	terrain.platforms.append({"id": "dermaga2", "rect": Rect2(dx - 1.5, dz - 18.4, 3.0, 18.4), "y": 0.07, "open": true})
	_place(Models.house("togar", 6.4, 5.0, 3.0, Color(0.86, 0.62, 0.42), Color(0.3, 0.45, 0.62), {"door": 1.4, "chimney": false, "shutter": Color(0.95, 0.75, 0.3)}), 57, 158.5, 0.0, 6.4, 5.0, 4.0)
	_place(Models.house("nilam", 5.4, 4.6, 2.8, Color(0.97, 0.94, 0.9), Color(0.36, 0.66, 0.72), {"porch": true, "chimney": false, "shutter": Color(0.95, 0.6, 0.55)}), 36, 167.0, 0.0, 5.4, 4.6, 3.8)
	_place(Models.prop("boat"), 63.2, 160.5, 0.6, 1.4, 4.0, 1.0, 2)
	for q in [[52.0, 162.5], [51.0, 163.4]]:
		_place(Models.prop("barrel"), q[0], q[1], 0.0, 0.7, 0.7, 1.0, 2)
	_lamp(48.6, 151.5, PI)
	_lamp(41.5, 170.5, PI)
	add_child(Models.node(Models.prop("carved_stone"), at(Terrain.PEAK.x, Terrain.PEAK.y - 1.2, -0.1), PI))
	_static_box(self, at(Terrain.PEAK.x, Terrain.PEAK.y - 1.2, 0.6), Vector3(1.6, 1.6, 0.8), 0.0, 2)
	hut = Node3D.new()
	hut.position = at(30, 160)
	hut.rotation.y = -1.1
	hut.add_child(Models.node(Models.prop("beach_hut")))
	for x in [-1.8, 1.8]:
		for z in [-1.4, 1.4]:
			_static_box(hut, Vector3(x, 1.2, z), Vector3(0.25, 2.4, 0.25), 0.0, 2)
	add_child(hut)
	_block(30, 160, 5.0, 4.5)
	_fireflies(at(56, 176, 1.4))
	ferry = Node3D.new()
	ferry.add_child(Models.node(Models.prop("ferry")))
	add_child(ferry)

func _fireflies(pos: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.amount = 22
	p.lifetime = 5.0
	p.preprocess = 4.0
	var bm := BoxMesh.new()
	bm.size = Vector3.ONE * 0.1
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.95, 1.0, 0.45)
	m.disable_fog = true
	bm.material = m
	p.mesh = bm
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(9, 1.1, 8)
	p.gravity = Vector3.ZERO
	p.spread = 180.0
	p.initial_velocity_min = 0.15
	p.initial_velocity_max = 0.5
	var cv := Curve.new()
	for q in [[0, 0], [0.2, 1], [0.4, 0.15], [0.6, 1], [0.8, 0.2], [1, 0]]:
		cv.add_point(Vector2(q[0], q[1]))
	p.scale_amount_curve = cv
	p.position = pos
	p.emitting = false
	add_child(p)
	fireflies.append(p)

# ---------------------------------------------------------------------------
# Berlayar: perahu benar-benar menyeberang, kamera ikut
# ---------------------------------------------------------------------------
func sail(to_isle: bool) -> void:
	var lp := local_player()
	if cutscene != "" or lp == null:
		return
	dismount()
	cutscene = "sail"
	ui._sync_block()
	var a := Vector3(20.6, Terrain.WATER_Y - 0.05, 116.5)
	var b := Vector3(47.5, Terrain.WATER_Y - 0.05, 133.0)
	if not to_isle:
		var c := a
		a = b
		b = c
	var mid := (a + b) * 0.5 + (Vector3(34, 0, -4) if to_isle else Vector3(30, 0, -2))
	lp.carrier = ferry
	lp.sit = true
	var old_dist := lp.cam_dist
	lp.cam_dist = 9.0
	lp.cam_pitch = 0.3
	var dur := 7.5 if DisplayServer.get_name() != "headless" else 0.4
	var tw := create_tween()
	tw.tween_method(func(t: float):
		var p := a.lerp(mid, t).lerp(mid.lerp(b, t), t)
		var d := (mid - a).lerp(b - mid, t)
		ferry.position = p + Vector3(0, sin(t * 26.0) * 0.06, 0)
		ferry.rotation = Vector3(0, atan2(d.x, d.z), sin(t * 19.0) * 0.05)
		lp.cam_yaw = lerp_angle(lp.cam_yaw, ferry.rotation.y + PI, 0.03), 0.0, 1.0, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw.finished
	if not is_instance_valid(lp) or not is_inside_tree():
		return
	lp.carrier = null
	lp.sit = false
	lp.cam_dist = old_dist
	lp.global_position = _dock_end(to_isle) + Vector3(0, 0.1, 0)
	lp.velocity = Vector3.ZERO
	cutscene = ""
	ui._sync_block()

func _build_village() -> void:
	var L: Dictionary = Content.LAYOUT
	# toko
	_place(Models.house("toko", 8.5, 6.5, 3.5, Color(0.96, 0.86, 0.72), Color(0.78, 0.36, 0.28), {"awning": true, "door": 0.0, "shutter": Color(0.78, 0.4, 0.42)}), -32, -6, 0, 8.5, 6.5, 4.0)
	_sign("Toko Rina", at(-32, -6, 7.2))
	for q in [[-35.2, -1.4], [-28.4, -1.5]]:
		_place(Models.prop("crate"), q[0], q[1], 0.2, 0.9, 0.7, 0.8, 2)
	_place(Models.prop("stall"), -25.0, -3.0, -0.2, 2.8, 1.6, 2.0, 2)
	# balai desa (joglo)
	_place(Models.joglo(), 14, -20)
	_static_box(self, at(14, -20, 0.05), Vector3(13.0, 0.95, 10.5))
	_static_box(self, at(14, -23.6, 1.9), Vector3(9.5, 3.4, 1.5))
	for x in [-5.6, -2.8, 2.8, 5.6]:
		for z in [-4.3, 4.3]:
			_static_box(self, at(14 + x, -20 + z, 2.0), Vector3(0.5, 3.6, 0.5), 0.0, 2)
	_static_box(self, at(14, -14.3, 0.0), Vector3(4.4, 0.45, 1.0))
	_block(14, -20, 13.5, 11.0)
	_sign("Balai Desa", at(14, -20, 9.3))
	# rumah warga: [id, x, z, l, d, t, dinding, atap, opsi]
	var hs := [
		["klinik", -44.0, 24.0, 7.0, 5.6, 3.3, Color(0.95, 0.96, 0.95), Color(0.35, 0.58, 0.6), {"porch": true, "shutter": Color(0.4, 0.68, 0.7)}],
		["bengkel", 30.0, -24.0, 7.5, 6.0, 3.3, Color(0.78, 0.6, 0.42), Color(0.5, 0.36, 0.26), {"door": 1.8, "wing": 3.4}],
		["siti", 24.0, 19.5, 6.4, 5.4, 3.1, Color(0.96, 0.84, 0.8), Color(0.66, 0.42, 0.5), {"porch": true, "shutter": Color(0.62, 0.48, 0.7)}],
		["yanto", 60.0, 12.0, 6.6, 5.4, 3.1, Color(0.98, 0.9, 0.66), Color(0.72, 0.46, 0.24), {"door": -1.4}],
		["arif", -17.0, -43.0, 5.6, 4.8, 2.9, Color(0.7, 0.7, 0.72), Color(0.36, 0.38, 0.46), {"shutter": Color(0.4, 0.42, 0.52)}],
		["laras", -27.0, 42.0, 6.2, 5.2, 3.2, Color(0.94, 0.9, 0.98), Color(0.52, 0.42, 0.68), {"door": 1.2, "shutter": Color(0.6, 0.5, 0.78)}],
		["jaya", 2.0, 91.0, 6.0, 5.0, 2.9, Color(0.74, 0.86, 0.92), Color(0.32, 0.46, 0.6), {"porch": true, "chimney": false, "shutter": Color(0.95, 0.95, 0.92)}],
		["wiryo", -92.0, 16.0, 5.4, 4.8, 2.8, Color(0.66, 0.56, 0.42), Color(0.5, 0.56, 0.3), {}],
	]
	for h in hs:
		_place(Models.house(h[0], h[3], h[4], h[5], h[6], h[7], h[8]), h[1], h[2], 0.0, h[3], h[4], h[5] + 1.0)
		if h[0] in ["klinik", "bengkel", "siti"]:
			_smoke(at(h[1] - h[3] * 0.28, h[2] - h[4] * 0.18, h[5] + h[4] * 0.52 + 0.9))
	_static_box(self, at(24.6, -24.4, 1.4), Vector3(3.4, 3.0, 4.4))
	# alun-alun
	_place(Models.prop("well"), -10, 10, 0, 2.2, 2.2, 1.4, 2)
	# penghalang khusus kamera, supaya atap tidak menutupi layar
	_static_box(self, at(-10, 10, 1.1), Vector3(2.0, 2.2, 2.0), 0.0, 8)
	_static_box(self, at(-10, 10, 2.95), Vector3(3.1, 1.2, 2.5), 0.0, 8)
	_static_box(self, at(-25.0, -3.0, 1.4), Vector3(3.0, 2.8, 1.8), -0.2, 8)
	_static_box(self, at(L["board"][0], L["board"][1], 1.3), Vector3(2.4, 2.6, 0.5), 0.0, 8)
	_place(Models.prop("board"), L["board"][0], L["board"][1], 0.0, 2.3, 0.4, 2.0, 2)
	for q in [[-16.5, 11.0, PI / 2], [-10.0, 17.5, PI], [-4.0, 13.0, -PI / 2]]:
		_place(Models.prop("bench"), q[0], q[1], q[2], 1.7, 0.6, 0.9, 2)
	for q in [[-14.5, 4.8], [-5.0, 15.8], [-15.0, 15.8], [-35.8, 0.4], [18.6, -13.4], [9.4, -13.4], [57.5, 66.8], [66.5, 66.8]]:
		_place(Models.prop("pot"), q[0], q[1])
	for q in [[-17.5, 5.0, 0.0], [-3.0, 17.0, PI], [-26.5, 3.5, 0.0], [8.0, -9.0, 0.0], [54.0, 66.0, 0.0], [44.0, 44.5, 0.0], [12.0, 99.5, 0.0], [-52.0, 13.5, 0.0]]:
		_lamp(q[0], q[1], q[2])
	for q in [[78.0, 50.5], [89.5, 51.5], [79.2, 52.3], [55.2, 33.0]]:
		_place(Models.prop("hay"), q[0], q[1], q[0], 1.0, 1.0, 1.0, 2)
	# kandang
	_place(Models.barn("ayam", 5.0, 3.8, Color(0.82, 0.42, 0.32)), L["coop"][0], L["coop"][1], 0, 5.0, 3.8, 3.0)
	_sign("Kandang Ayam", at(L["coop"][0], L["coop"][1], 4.9), 36)
	_place(Models.barn("sapi", 8.5, 6.0, Color(0.72, 0.34, 0.28)), L["barn"][0], L["barn"][1], 0, 8.5, 6.0, 3.6)
	_sign("Kandang Sapi", at(L["barn"][0], L["barn"][1], 6.2), 36)
	_place(Models.prop("bin"), L["bin"][0], L["bin"][1], 0, 2.1, 1.5, 1.2, 2)
	_sign("Kotak Panen", at(L["bin"][0], L["bin"][1], 2.3), 34)
	# festival
	festival_marker = Node3D.new()
	festival_marker.position = at(-10, 10)
	for i in 4:
		festival_marker.add_child(Models.node(Models.prop("lantern_row"), Vector3(sin(i * PI / 2) * 6.5, 0, cos(i * PI / 2) * 6.5), i * PI / 2))
	for i in 10:
		var a := TAU * (i + 0.5) / 10.0
		festival_marker.add_child(Models.node(Models.prop("umbul%d" % (i % 3)), Vector3(cos(a) * 10.5, 0, sin(a) * 10.5), -a))
	festival_marker.add_child(Models.node(Models.prop("panggung"), Vector3(0, 0, -8.6)))
	_static_box(festival_marker, Vector3(0, 0.6, -8.6), Vector3(4.6, 1.2, 2.6), 0.0, 2)
	festival_marker.visible = false
	add_child(festival_marker)
	_solid(festival_marker, false)
	_house_node = Node3D.new()
	add_child(_house_node)

func _rebuild_house() -> void:
	var lvl := GameState.house_level
	if lvl == _house_lvl:
		return
	var grew := _house_lvl >= 0
	_house_lvl = lvl
	for c in _house_node.get_children():
		c.queue_free()
	var p := at(62, 62)
	var opt := {"porch": true, "door_col": Color(0.42, 0.56, 0.42)}
	var w: float = [7.0, 8.5, 9.0, 9.5][lvl]
	var d: float = [5.8, 6.4, 6.8, 7.0][lvl]
	var h: float = [3.1, 3.5, 3.7, 3.9][lvl]
	if lvl >= 2:
		opt["wing"] = 4.4
	if lvl >= 3:
		opt["tower"] = true
	var mi := Models.node(Models.house("pemain%d" % lvl, w, d, h, [Color(0.86, 0.76, 0.62), Color(0.97, 0.9, 0.76), Color(0.98, 0.93, 0.82), Color(1.0, 0.96, 0.88)][lvl], [Color(0.55, 0.42, 0.32), Color(0.8, 0.42, 0.3), Color(0.82, 0.4, 0.3), Color(0.32, 0.5, 0.62)][lvl], opt), p)
	_house_node.add_child(mi)
	_static_box(_house_node, p + Vector3(0, h * 0.5, 0), Vector3(w, h + 1.0, d))
	if lvl >= 2:
		_static_box(_house_node, p + Vector3(-w * 0.5 - 2.1, h * 0.4, -0.4), Vector3(4.4, h, d * 0.72))
	if lvl >= 3:
		_static_box(_house_node, p + Vector3(w * 0.5 + 0.9, h * 0.8, -0.5), Vector3(3.0, h * 1.6, 3.0))
	if grew:
		mi.scale = Vector3(1, 0.05, 1)
		mi.create_tween().tween_property(mi, "scale", Vector3.ONE, 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _build_farm() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = Models.soil()
	mm.instance_count = Content.plot_total()
	soil_mm = MultiMeshInstance3D.new()
	soil_mm.multimesh = mm
	soil_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	soil_mm.custom_aabb = AABB(Vector3(10, -4, 30), Vector3(100, 10, 60))
	add_child(soil_mm)
	for i in Content.plot_total():
		var p := plot_position(i)
		var plot := FarmPlot.new()
		plot.idx = i
		plot.position = at(p.x, p.y)
		add_child(plot)
		plot_nodes.append(plot)
	for f in 2:
		_fence_field(Content.FIELDS[f])
	_place(Models.prop("scarecrow"), 24.0, 45.4, 0.3, 0.4, 0.4, 1.8, 2)
	greenhouse = Node3D.new()
	var gp := at(Content.FIELDS[2][0], Content.FIELDS[2][1])
	greenhouse.position = gp
	greenhouse.add_child(Models.node(Models.prop("greenhouse")))
	var glass := MeshKit.new(1)
	var gc := Color(0.8, 0.95, 1.0)
	for s in [-1.0, 1.0]:
		glass.sheet(Vector3(s * 7.2, 0.5, 5.3), Vector3(s * 7.2, 0.5, -5.3), Vector3(s * 7.2, 3.2, -5.3), Vector3(s * 7.2, 3.2, 5.3), gc)
		glass.sheet(Vector3(-7.2, 3.2, s * 5.3), Vector3(7.2, 3.2, s * 5.3), Vector3(7.2, 5.0, 0), Vector3(-7.2, 5.0, 0), gc)
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.75, 0.93, 1.0, 0.2)
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.roughness = 0.1
	greenhouse.add_child(Models.node(glass.commit(gm)))
	for s in [-1.0, 1.0]:
		_static_box(greenhouse, Vector3(s * 7.2, 1.0, 0), Vector3(0.3, 2.0, 10.6), 0.0, 2)
		_static_box(greenhouse, Vector3(s * 4.3, 1.0, 5.3), Vector3(6.0, 2.0, 0.3), 0.0, 2)
	_static_box(greenhouse, Vector3(0, 1.0, -5.3), Vector3(14.6, 2.0, 0.3), 0.0, 2)
	add_child(greenhouse)
	# pohon buah
	for i in Content.LAYOUT["orchard"].size():
		var op: Array = Content.LAYOUT["orchard"][i]
		var node := Models.node(Models.tree(6), at(op[0], op[1]), i * 1.3, 1.1)
		var fr := Models.node(Models.fruit_set(Color(0.88, 0.2, 0.18) if i != 1 else Color(0.98, 0.6, 0.15)))
		fr.name = "Buah"
		node.add_child(fr)
		add_child(node)
		_static_box(self, at(op[0], op[1], 1.0), Vector3(0.5, 2.0, 0.5), 0.0, 2)
		_block(op[0], op[1], 1.5, 1.5)
		orchard.append(node)

func _fence_field(f: Array) -> void:
	var hw := 9.0
	var hh := 7.5
	var cx := float(f[0])
	var cz := float(f[1])
	_block(cx, cz, 15.5, 12.0)
	for i in 6:
		for s in [-1.0, 1.0]:
			if i == 2 or i == 3:
				continue    # jalan masuk di utara & selatan
			add_child(Models.node(Models.prop("fence"), Vector3(cx - hw + i * 3.0, gy(cx, cz), cz + s * hh)))
			_static_box(self, Vector3(cx - hw + i * 3.0 + 1.5, 0.6, cz + s * hh), Vector3(3.0, 1.2, 0.2), 0.0, 2)
	for i in 5:
		for s in [-1.0, 1.0]:
			if i == 2:
				continue
			add_child(Models.node(Models.prop("fence"), Vector3(cx + s * hw, gy(cx, cz), cz + hh - i * 3.0), PI / 2))
			_static_box(self, Vector3(cx + s * hw, 0.6, cz + hh - i * 3.0 - 1.5), Vector3(0.2, 1.2, 3.0), 0.0, 2)

func plot_position(idx: int) -> Vector2:
	var base := 0
	var s := float(Content.LAYOUT["plot_size"])
	for f in Content.FIELDS:
		var n := int(f[2]) * int(f[3])
		if idx < base + n:
			var c := (idx - base) % int(f[2])
			var r := int((idx - base) / int(f[2]))
			return Vector2(float(f[0]) + (c + 0.5 - int(f[2]) * 0.5) * s, float(f[1]) + (r + 0.5 - int(f[3]) * 0.5) * s)
		base += n
	return Vector2.ZERO

func plot_index_at(pos: Vector2) -> int:
	var base := 0
	var s := float(Content.LAYOUT["plot_size"])
	for f in Content.FIELDS:
		var cols := int(f[2])
		var rows := int(f[3])
		var c := int(floor((pos.x - float(f[0])) / s + cols * 0.5))
		var r := int(floor((pos.y - float(f[1])) / s + rows * 0.5))
		if c >= 0 and r >= 0 and c < cols and r < rows:
			return base + r * cols + c
		base += cols * rows
	return -1

func plot_open(idx: int) -> bool:
	var f := Content.field_of(idx)
	return f >= 0 and (str(Content.FIELDS[f][4]) == "" or GameState.wflags.has(str(Content.FIELDS[f][4])))

# ===========================================================================
# Hutan, batu, rumput
# ===========================================================================
func _free_spot(p: Vector2, pad: float) -> bool:
	if terrain.road_dist(p) < pad:
		return false
	for c in CLEAR:
		if absf(p.x - c[0]) < c[2] + pad and absf(p.y - c[1]) < c[3] + pad:
			return false
	for b in _blk.get(Vector2i(int(floor(p.x / 8.0)), int(floor(p.y / 8.0))), []):
		if (b as Rect2).grow(pad + 0.8).has_point(p):
			return false
	if terrain.is_water(p.x, p.y) or terrain.ground_y(p.x, p.y) < -0.5:
		return false
	for f in Content.FIELDS:
		if absf(p.x - float(f[0])) < 10.0 + pad and absf(p.y - float(f[1])) < 8.5 + pad:
			return false
	return true

func _build_forest() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = GameState.world_seed + 31
	var half := 140.0
	var tries := 0
	while tree_pos.size() < 235 and tries < 6000:
		tries += 1
		var west := rng.randf() < 0.42
		var p := Vector2(rng.randf_range(-half + 10.0, -72.0) if west else rng.randf_range(-48.0, half - 10.0), rng.randf_range(-half + 10.0, 104.0))
		if not _free_spot(p, 2.0) or terrain.slope(p.x, p.y) > 0.75:
			continue
		if p.distance_to(Vector2(-10, 10)) < 24.0 or p.distance_to(Vector2(0, -76)) < 24.0 or p.distance_to(Vector2(0, -114)) < 15.0 or p.distance_to(Vector2(84, 58)) < 13.0:
			continue
		var beach := p.y > 90.0
		var near := false
		for q in tree_pos:
			if Vector2(q.x, q.z).distance_to(p) < (3.4 if west else 4.6):
				near = true
				break
		if near:
			continue
		var y := terrain.ground_y(p.x, p.y)
		var v: int = 4 if beach else ([0, 1, 2, 2, 3][rng.randi() % 5] if west else ([0, 1, 3, 5, 0][rng.randi() % 5] if y < 4.0 else 2))
		if p.y < -70.0 and not beach:
			v = 2 if rng.randf() < 0.7 else 3
		var pos := Vector3(p.x, y - 0.05, p.y)
		var sc := rng.randf_range(0.85, 1.35)
		var yaw := rng.randf() * TAU
		_add_tree(v, pos, yaw, sc, 120.0)
	# hutan pinus di barat jauh, lalu pohon kelapa di pulau
	for zone in [[Rect2(-190, -92, 82, 190), 135, 3.6], [Rect2(26, 148, 50, 50), 24, 4.2]]:
		var r: Rect2 = zone[0]
		var n := 0
		for i in 3000:
			if n >= int(zone[1]):
				break
			var p := r.position + Vector2(rng.randf(), rng.randf()) * r.size
			if not _free_spot(p, 1.8) or terrain.slope(p.x, p.y) > 0.7 or (r.position.y > 100.0 and p.distance_to(Terrain.PEAK) < 7.0):
				continue
			var near := false
			for b in _blk.get(Vector2i(int(floor(p.x / 8.0)), int(floor(p.y / 8.0))), []):
				near = near or (b as Rect2).get_center().distance_to(p) < float(zone[2])
			if near:
				continue
			var v: int = 4 if r.position.y > 100.0 else [7, 7, 2, 7, 3][rng.randi() % 5]
			_add_tree(v, at(p.x, p.y, -0.05), rng.randf() * TAU, rng.randf_range(0.9, 1.4), 95.0)
			n += 1
	# semak hias
	for i in 70:
		var p := Vector2(rng.randf_range(-half + 20.0, half - 20.0), rng.randf_range(-60.0, 90.0))
		if _free_spot(p, 0.6) and terrain.slope(p.x, p.y) < 0.6:
			var b := Models.node(Models.bush(rng.randi() % 4), at(p.x, p.y, -0.05), rng.randf() * TAU, rng.randf_range(0.8, 1.4))
			b.visibility_range_end = 60.0
			add_child(b)

func _add_tree(v: int, pos: Vector3, yaw: float, sc: float, far: float) -> void:
	var t := Models.node(Models.tree(v), pos, yaw, sc)
	t.visibility_range_end = far
	add_child(t)
	var st := Models.node(Models.stump(), pos, yaw, sc)
	st.visible = false
	st.visibility_range_end = 60.0
	add_child(st)
	_static_box(t, Vector3(0, 1.0, 0), Vector3(0.45, 2.0, 0.45), 0.0, 2)
	_add_block(Rect2(pos.x - 0.6, pos.z - 0.6, 1.2, 1.2))
	tree_pos.append(pos)
	tree_nodes.append(t)
	stump_nodes.append(st)

## Bayangan ringan untuk semua benda diam, satu kali gambar
func _build_blobs() -> void:
	var list: Array = []
	for i in tree_nodes.size():
		list.append([tree_nodes[i].position, 2.0 * tree_nodes[i].scale.x, 2.0 * tree_nodes[i].scale.x])
	for i in rock_nodes.size():
		list.append([rock_nodes[i].position, 1.1, 1.0])
	for b in _blocks:
		var r: Rect2 = b
		if r.size.x > 1.7:
			var c := r.get_center()
			list.append([at(c.x, c.y), r.size.x * 0.72, r.size.y * 0.78])
	for i in orchard.size():
		list.append([orchard[i].position, 2.2, 2.2])
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Fx.blob()
	mm.instance_count = list.size()
	for i in list.size():
		var p: Vector3 = list[i][0]
		var n := Vector3(gy(p.x - 0.8, p.z) - gy(p.x + 0.8, p.z), 1.6, gy(p.x, p.z - 0.8) - gy(p.x, p.z + 0.8)).normalized()
		var q := Quaternion(Vector3.UP, n)
		mm.set_instance_transform(i, Transform3D(Basis(q) * Basis.from_scale(Vector3(list[i][1], 1, list[i][2])), Vector3(p.x, gy(p.x, p.z), p.z) + n * 0.09))
	_blobs = MultiMeshInstance3D.new()
	_blobs.multimesh = mm
	_blobs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_blobs)

func _blob_show(i: int, on: bool) -> void:
	if _blobs == null:
		return
	var t := _blobs.multimesh.get_instance_transform(i)
	var hidden := t.origin.y < -500.0
	if hidden == on:
		t.origin.y += 1000.0 if on else -1000.0
		_blobs.multimesh.set_instance_transform(i, t)

func _set_tree(i: int, alive: bool, fell: bool = false) -> void:
	_blob_show(i, alive)
	var t: MeshInstance3D = tree_nodes[i]
	var body := t.get_child(0) as StaticBody3D
	(body.get_child(0) as CollisionShape3D).set_deferred("disabled", not alive)
	stump_nodes[i].visible = not alive
	if fell and not alive:
		var lp := local_player()
		var away := t.global_position - (lp.global_position if lp else Vector3.ZERO)
		var axis := Vector3(away.z, 0, -away.x).normalized()
		var from := t.quaternion
		var to := Quaternion(axis, PI * 0.49) * from
		var tw := create_tween()
		tw.tween_method(func(v: float): t.quaternion = from.slerp(to, v), 0.0, 1.0, 0.95).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(func():
			burst(t.global_position + away.normalized() * 2.0, Color(0.5, 0.65, 0.3), 16)
			if lp:
				lp.shake(0.35))
		tw.tween_interval(0.35)
		tw.tween_property(t, "scale", t.scale * 0.01, 0.3)
		tw.tween_callback(func():
			t.visible = false
			t.quaternion = from
			t.scale = stump_nodes[i].scale)
	else:
		t.visible = alive

func _wobble(n: Node3D, amt: float) -> void:
	var r := n.rotation
	var tw := n.create_tween()
	for a in [amt, -amt * 0.7, amt * 0.35, 0.0]:
		tw.tween_property(n, "rotation:z", r.z + a, 0.07)

func _build_rocks() -> void:
	var L: Dictionary = Content.LAYOUT
	var rng := RandomNumberGenerator.new()
	rng.seed = GameState.world_seed + 55
	var spots: Array = []
	var tries := 0
	while spots.size() < 42 and tries < 2500:
		tries += 1
		var p := Vector2(rng.randf_range(-125.0, 125.0), rng.randf_range(-120.0, 92.0))
		if _free_spot(p, 1.4) and terrain.slope(p.x, p.y) < 0.6 and p.distance_to(Vector2(-10, 10)) > 20.0 and p.distance_to(Vector2(0, -76)) > 34.0 and p.distance_to(Vector2(0, -114)) > 26.0:
			spots.append([p, "surface"])
	for z in [["mine", 22, 5.0, 16.5, "shallow"], ["deep", 13, 2.5, 8.6, "deep"]]:
		var c := Vector2(L[z[0]][0], L[z[0]][1])
		var n := 0
		tries = 0
		while n < int(z[1]) and tries < 900:
			tries += 1
			var p := c + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(z[2], z[3])
			var ok := absf(p.x) > 1.9
			for s in spots:
				if (s[0] as Vector2).distance_to(p) < 2.1:
					ok = false
			if ok:
				spots.append([p, z[4]])
				n += 1
	for r in [Rect2(-185, -90, 75, 170), Rect2(28, 150, 46, 46)]:
		var n := 0
		for i in 600:
			var p: Vector2 = r.position + Vector2(rng.randf(), rng.randf()) * r.size
			if n < (16 if r.position.y < 0.0 else 7) and _free_spot(p, 1.2) and terrain.slope(p.x, p.y) < 0.6:
				spots.append([p, "surface"])
				n += 1
	for s in spots:
		var p: Vector2 = s[0]
		var pos := at(p.x, p.y, -0.06)
		var r := Models.node(Models.rock(s[1], rng.randi() % 3), pos, rng.randf() * TAU, rng.randf_range(0.95, 1.35))
		r.visibility_range_end = 70.0
		add_child(r)
		_static_box(r, Vector3(0, 0.4, 0), Vector3(1.1, 0.9, 1.0), 0.0, 2)
		rock_pos.append(pos)
		rock_zone.append(s[1])
		rock_nodes.append(r)
		_add_block(Rect2(p.x - 0.8, p.y - 0.8, 1.6, 1.6))

func _set_rock(i: int, alive: bool) -> void:
	_blob_show(tree_nodes.size() + i, alive)
	var r: Node3D = rock_nodes[i]
	r.visible = alive
	((r.get_child(0) as Node).get_child(0) as CollisionShape3D).set_deferred("disabled", not alive)

func _build_grass() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = GameState.world_seed + 77
	var chunk := 28.0
	var flowers := [Color(1, 0.95, 0.9), Color(0.98, 0.75, 0.3), Color(0.8, 0.6, 0.95), Color(0.98, 0.55, 0.6)]
	for cz in range(-5, 8):
		for cx in range(-8, 5):
			var o := Vector2(cx, cz) * chunk
			var pts: Array = []
			var fl: Array = []
			for i in 190:
				var p := o + Vector2(rng.randf(), rng.randf()) * chunk
				if (p.y > 95.0 and p.distance_to(Terrain.ISLE) > Terrain.ISLE_R - 8.0) or not _free_spot(p, 0.15) or terrain.slope(p.x, p.y) > 0.7:
					continue
				if p.distance_to(Vector2(0, -76)) < 24.0 or p.distance_to(Vector2(0, -114)) < 15.0:
					continue
				if i % 9 == 0:
					fl.append(p)
				else:
					pts.append(p)
			for group in [[pts, Models.grass_tuft()], [fl, Models.wild_flower(flowers[rng.randi() % 4])]]:
				var arr: Array = group[0]
				if arr.size() < 4:
					continue
				var mm := MultiMesh.new()
				mm.transform_format = MultiMesh.TRANSFORM_3D
				mm.mesh = group[1]
				mm.instance_count = arr.size()
				var mi := MultiMeshInstance3D.new()
				mi.position = at(o.x + chunk * 0.5, o.y + chunk * 0.5)
				for j in arr.size():
					var q: Vector2 = arr[j]
					var b := Basis.from_euler(Vector3(0, rng.randf() * TAU, 0)).scaled(Vector3.ONE * rng.randf_range(0.8, 1.6))
					mm.set_instance_transform(j, Transform3D(b, at(q.x, q.y, -0.02) - mi.position))
				mi.multimesh = mm
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				mi.visibility_range_end = 38.0
				add_child(mi)
				_grass.append(mi)

func _build_fx() -> void:
	rain = _weather_particles(true)
	snow = _weather_particles(false)
	# cincin sasaran
	var k := MeshKit.new(1)
	for i in 28:
		var a := TAU * i / 28.0
		var b := TAU * (i + 1) / 28.0
		if i % 7 < 5:
			k.quad(Vector3(cos(a), 0, sin(a)) * 0.82, Vector3(cos(b), 0, sin(b)) * 0.82, Vector3(cos(b), 0, sin(b)), Vector3(cos(a), 0, sin(a)), Color.WHITE)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.0, 0.9, 0.35, 0.9)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.no_depth_test = true
	target_ring = Models.node(k.commit(m))
	target_ring.visible = false
	target_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(target_ring)
	# panah misi
	var ak := MeshKit.new(1)
	ak.kind = MeshKit.GLOW
	ak.tube([[Vector3(0, 0, 0), 0.01, 0.01, Color(1, 0.75, 0.15)], [Vector3(0, 0.55, 0), 0.38, 0.38, Color(1, 0.8, 0.2)], [Vector3(0, 0.56, 0), 0.16, 0.16, Color(1, 0.72, 0.15)], [Vector3(0, 1.1, 0), 0.16, 0.16, Color(1, 0.85, 0.3)]], 4)
	quest_arrow = Models.node(ak.commit(Models.mat_char()))
	quest_arrow.visible = false
	quest_arrow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(quest_arrow)
	var bk := MeshKit.new(1)
	bk.ball(Vector3.ZERO, Vector3(0.1, 0.1, 0.1), Color(0.95, 0.95, 0.95), 6, 9)
	bk.ball(Vector3(0, 0.03, 0), Vector3(0.103, 0.085, 0.103), Color(0.9, 0.2, 0.2), 6, 9)
	bobber = Models.node(bk.commit(Models.mat_char()))
	bobber.visible = false
	add_child(bobber)
	line_mesh = MeshInstance3D.new()
	var cy := BoxMesh.new()
	cy.size = Vector3(0.012, 0.012, 1.0)
	line_mesh.mesh = cy
	var lm := StandardMaterial3D.new()
	lm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lm.albedo_color = Color(0.95, 0.95, 0.95)
	line_mesh.material_override = lm
	line_mesh.visible = false
	add_child(line_mesh)

func _weather_particles(is_rain: bool) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = 220 if is_rain else 170
	p.lifetime = 0.9 if is_rain else 5.0
	p.preprocess = p.lifetime
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(15, 1, 15)
	p.direction = Vector3(0.1, -1, 0)
	p.spread = 1.0 if is_rain else 25.0
	p.initial_velocity_min = 13.0 if is_rain else 1.2
	p.initial_velocity_max = 16.0 if is_rain else 2.1
	p.gravity = Vector3.ZERO
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.8, 0.9, 1.0, 0.42) if is_rain else Color(1, 1, 1, 0.95)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var bm := BoxMesh.new()
	bm.size = Vector3(0.018, 0.55, 0.018) if is_rain else Vector3(0.07, 0.07, 0.07)
	bm.material = m
	p.mesh = bm
	p.emitting = false
	p.visible = false
	p.top_level = true
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	return p

func burst(pos: Vector3, col: Color, n: int = 10, up: float = 2.6) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = n
	p.lifetime = 0.7
	p.mesh = puff_mesh()
	p.direction = Vector3.UP
	p.spread = 60.0
	p.initial_velocity_min = up * 0.5
	p.initial_velocity_max = up
	p.gravity = Vector3(0, -8, 0)
	p.scale_amount_min = 0.4
	p.scale_amount_max = 1.1
	p.color = col
	add_child(p)
	p.global_position = pos
	p.emitting = true
	get_tree().create_timer(1.4).timeout.connect(p.queue_free)

## Barang melompat dari tanah lalu tersedot ke pemain
func pop_item(id: String, pos: Vector3, n: int = 1) -> void:
	for i in mini(n, 4):
		var mi := Models.node(Models.item(id), pos, randf() * TAU, 0.05)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		var hi := pos + Vector3(randf_range(-0.7, 0.7), 1.5 + randf() * 0.4, randf_range(-0.7, 0.7))
		var tw := create_tween()
		tw.tween_interval(i * 0.07)
		tw.tween_property(mi, "position", hi, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(mi, "scale", Vector3.ONE * 0.62, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_interval(0.12)
		tw.tween_method(func(v: float):
			var lp := local_player()
			if lp and is_instance_valid(mi):
				mi.position = hi.lerp(lp.global_position + Vector3(0, 1.1, 0), v)
				mi.scale = Vector3.ONE * lerpf(0.62, 0.15, v), 0.0, 1.0, 0.24).set_ease(Tween.EASE_IN)
		tw.tween_callback(func():
			Suara.sfx("ambil", -5.0, 0.12)
			mi.queue_free())

# ===========================================================================
# Jalur warga (A*)
# ===========================================================================
func _build_nav() -> void:
	_nav.region = Rect2i(-101, -68, 172, 171)
	_nav.cell_size = Vector2(2, 2)
	_nav.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_nav.update()
	for z in range(-68, 103):
		for x in range(-101, 71):
			var c := Vector2(x, z) * 2.0
			var id := Vector2i(x, z)
			if (terrain.is_water(c.x, c.y) and not (absf(c.y - 10.0) < 2.5 and absf(c.x + 60.0) < 9.0)) or terrain.slope(c.x, c.y) > 0.8:
				_nav.set_point_solid(id)
			elif terrain.road_dist(c) > 0.5:
				_nav.set_point_weight_scale(id, 2.4)   # lebih suka lewat jalan
	for b in _blocks:
		var r: Rect2 = (b as Rect2).grow(0.5)
		for z in range(int(ceil(r.position.y / 2.0)), int(floor(r.end.y / 2.0)) + 1):
			for x in range(int(ceil(r.position.x / 2.0)), int(floor(r.end.x / 2.0)) + 1):
				if _nav.is_in_bounds(x, z):
					_nav.set_point_solid(Vector2i(x, z))
	_close_pockets()

## Kantong kecil yang terkurung batu, rumah, atau tebing ditutup, supaya warga
## tidak pernah memulai atau menuju petak yang tidak punya jalan keluar.
func _close_pockets() -> void:
	var r := _nav.region
	var w := r.size.x
	var seen := PackedByteArray()
	seen.resize(w * r.size.y)
	for i in seen.size():
		if seen[i] == 1 or _nav.is_point_solid(r.position + Vector2i(i % w, i / w)):
			continue
		var group := PackedInt32Array([i])
		seen[i] = 1
		var k := 0
		while k < group.size():
			var c := group[k]
			k += 1
			for d in [1, -1, w, -w]:
				var n: int = c + d
				if n < 0 or n >= seen.size() or seen[n] == 1 or (absi(d) == 1 and n / w != c / w):
					continue
				if not _nav.is_point_solid(r.position + Vector2i(n % w, n / w)):
					seen[n] = 1
					group.append(n)
		if group.size() < 60:
			for c in group:
				_nav.set_point_solid(r.position + Vector2i(c % w, c / w))

func _nav_cell(p: Vector2) -> Vector2i:
	var c := Vector2i(roundi(p.x / 2.0), roundi(p.y / 2.0)).clamp(Vector2i(-101, -68), Vector2i(70, 102))
	if not _nav.is_point_solid(c):
		return c
	for r in range(1, 6):
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var q := c + Vector2i(dx, dz)
				if _nav.is_in_boundsv(q) and not _nav.is_point_solid(q):
					return q
	return c

func find_path(a: Vector2, b: Vector2) -> PackedVector2Array:
	var pts := _nav.get_point_path(_nav_cell(a), _nav_cell(b))
	if pts.size() > 1:
		pts.remove_at(0)
	pts.append(b)
	return pts

# ===========================================================================
# Pemain, warga, hewan
# ===========================================================================
func add_player(id: int, display: String, local: bool) -> PlayerActor:
	var existing := players_root.get_node_or_null(str(id))
	if existing:
		if display != "...":
			existing.pname = display
			existing.name_label.text = display
		return existing
	var p: PlayerActor = PlayerScript.new()
	p.setup(str(id), display, local, self)
	p.position = at(62.0 + float((id % 5) - 2) * 1.3, 68.5 + float(id % 3), 0.15)
	players_root.add_child(p)
	if local:
		p.cam_yaw = 0.75
	return p

func remove_player(id: int) -> void:
	var n := players_root.get_node_or_null(str(id))
	for c in others.get(id, {}).values():
		c.queue_free()
	others.erase(id)
	if n:
		n.queue_free()

func local_player() -> PlayerActor:
	if players_root == null:
		return null
	return players_root.get_node_or_null(str(multiplayer.get_unique_id())) as PlayerActor

func _spawn_npcs() -> void:
	for id in Content.NPCS:
		var n: NPCActor = NPCScript.new()
		n.setup(id, self)
		add_child(n)
		npcs[id] = n

func _refresh_animals() -> void:
	var L: Dictionary = Content.LAYOUT
	while chicken_nodes.size() < mini(GameState.chickens, 12):
		var i := chicken_nodes.size()
		var ch := Models.node(Models.chicken([Color(0.98, 0.95, 0.9), Color(0.8, 0.5, 0.3), Color(0.45, 0.35, 0.32)][i % 3]))
		ch.position = at(float(L["coop"][0]) + randf_range(-4, 4), float(L["coop"][1]) + randf_range(3.5, 6.0))
		ch.visibility_range_end = 60.0
		_animal_shade(ch, 0.36)
		add_child(ch)
		chicken_nodes.append(ch)
	while cow_nodes.size() < mini(GameState.cows, 6):
		var cow := Models.node(Models.cow_body())
		var head := Models.node(Models.cow_head(), Vector3(0, 1.22, 0.85))
		cow.add_child(head)
		cow.position = at(float(L["barn"][0]) + randf_range(-5, 5), float(L["barn"][1]) + randf_range(5.0, 9.0))
		cow.visibility_range_end = 80.0
		_animal_shade(cow, 1.05)
		add_child(cow)
		cow_nodes.append(cow)

func _animal_shade(n: Node3D, r: float) -> void:
	var s := Models.node(Fx.blob(), Vector3(0, 0.05, 0), 0.0, r)
	s.name = "Teduh"
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.visible = not sun.shadow_enabled
	n.add_child(s)

func _animate_animals(delta: float) -> void:
	var L: Dictionary = Content.LAYOUT
	var lp := local_player()
	for herd in [[chicken_nodes, L["coop"], 1.3, 5.0], [cow_nodes, L["barn"], 0.8, 8.0]]:
		for a in herd[0]:
			var n: MeshInstance3D = a
			if lp == null or n.global_position.distance_to(lp.global_position) > 60.0:
				continue
			var w := float(n.get_meta("wait", 0.0)) - delta
			var goal: Vector3 = n.get_meta("goal", n.position)
			var d := goal - n.position
			d.y = 0.0
			var ph := float(n.get_meta("ph", randf() * 6.0)) + delta
			if d.length() > 0.15 and w <= 0.0:
				var step := d.normalized() * float(herd[2]) * delta
				n.position = at(n.position.x + step.x, n.position.z + step.z, absf(sin(ph * 11.0)) * (0.05 if herd[2] > 1.0 else 0.025))
				n.rotation.y = lerp_angle(n.rotation.y, atan2(d.x, d.z), 1.0 - exp(-6.0 * delta))
				n.rotation.z = sin(ph * 11.0) * (0.09 if herd[2] > 1.0 else 0.02)
				if n.get_child_count() > 1:
					(n.get_child(0) as Node3D).rotation.x = sin(ph * 5.0) * 0.06
			elif d.length() <= 0.15:
				n.set_meta("wait", randf_range(1.5, 6.0))
				w = 99.0
				n.set_meta("goal", at(float(herd[1][0]) + randf_range(-1, 1) * float(herd[3]), float(herd[1][1]) + randf_range(3.6, 3.6 + float(herd[3]) * 0.8)))
			else:
				# mematuk / merumput
				n.rotation.z = 0.0
				if n.get_child_count() > 1:
					(n.get_child(0) as Node3D).rotation.x = lerpf((n.get_child(0) as Node3D).rotation.x, 0.75 + sin(ph * 6.0) * 0.06, 0.05)
				else:
					n.rotation.x = maxf(0.0, sin(ph * 5.0)) * 0.55
			if w < 90.0:
				n.set_meta("wait", w)
			if w > 0.0 and w < 0.1:
				n.rotation.x = 0.0
			n.set_meta("ph", ph)

# ===========================================================================
# Hasil alam harian (jamur, herbal, kerang, madu)
# ===========================================================================
func _spawn_forage() -> void:
	for i in forage_nodes:
		forage_nodes[i][0].queue_free()
	forage_nodes.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = GameState.world_seed + GameState.day * 1319
	var sets := [["jamur", 11, -122.0, -72.0, -90.0, 80.0], ["herbal", 9, -122.0, -72.0, -90.0, 80.0], ["madu", 3, -122.0, -72.0, -90.0, 80.0],
		["herbal", 10, -45.0, 110.0, -35.0, 88.0], ["jamur", 6, -48.0, 110.0, -48.0, 88.0], ["kerang", 11, -45.0, 110.0, 99.0, 104.0],
		["beri", 12, -188.0, -112.0, -90.0, 40.0], ["buah_pinus", 12, -188.0, -112.0, -90.0, 40.0], ["jamur", 6, -188.0, -112.0, -60.0, 80.0],
		["kelapa", 10, 28.0, 73.0, 150.0, 195.0], ["kerang", 7, 26.0, 75.0, 146.0, 199.0], ["mutiara", 1, 26.0, 75.0, 146.0, 199.0]]
	var idx := 0
	for s in sets:
		for n in int(s[1]):
			for t in 12:
				var p := Vector2(rng.randf_range(s[2], s[3]), rng.randf_range(s[4], s[5]))
				if not _free_spot(p, 0.8) or terrain.slope(p.x, p.y) > 0.6 or p.distance_to(Vector2(0, -76)) < 34.0:
					continue
				if not GameState.daily.has("fg_%d" % idx):
					var mi := Models.node(Models.item(s[0]), at(p.x, p.y, 0.24), rng.randf() * TAU, 0.62)
					mi.visibility_range_end = 45.0
					add_child(mi)
					forage_nodes[idx] = [mi, s[0]]
				break
			idx += 1

# ===========================================================================
# Loop utama
# ===========================================================================
func _process(delta: float) -> void:
	GameState.played_seconds += delta
	var midnight := false
	if not _paused_offline():
		midnight = GameState.tick(delta)
	if MultiplayerManager.is_authority():
		if midnight and not _sleeping:
			host_sleep("Kamu tertidur di jalan. Bima menggendongmu pulang.")
		_sync_accum += delta
		if _sync_accum >= 2.0 and MultiplayerManager.mode == "host":
			_sync_accum = 0.0
			MultiplayerManager.broadcast_time(GameState.hour)
	var lp := local_player()
	windmill_blades.rotation.z -= delta * 0.7
	for i in terrain.falls.size():
		terrain.falls[i].uv1_offset.y = fmod(terrain.falls[i].uv1_offset.y - delta * (0.75 + i * 0.35), 1.0)
	beacon.rotation.y += delta * 0.8
	_animate_animals(delta)
	if lp:
		sky.position = lp.global_position
		rain.global_position = lp.global_position + Vector3(0, 11, 0)
		snow.global_position = lp.global_position + Vector3(0, 8, 0)
	_slow -= delta
	if _slow <= 0.0:
		_slow = 0.35
		_update_sky()
		_slow_update(lp)
	_scan -= delta
	if _scan <= 0.0 and lp:
		_scan = 0.08
		target = _find_target(lp)
		_show_target()
		if action_held and lp.busy <= 0.0 and str(target.get("rep", "")) != "":
			do_action()
	_update_piece()
	if quest_arrow.visible:
		quest_arrow.rotation.y += delta * 2.2
		quest_arrow.position.y = float(quest_arrow.get_meta("y", 0.0)) + sin(Time.get_ticks_msec() * 0.004) * 0.18
	if target_ring.visible:
		target_ring.rotation.y += delta * 1.1
	_update_fishing(delta)

func _paused_offline() -> bool:
	# dialog & menu menghentikan jam di mode sendiri, supaya bisa membaca dengan tenang
	return MultiplayerManager.mode == "offline" and (_sleeping or (ui != null and ui.blocks_game()))

## Pilih lagu dan suara alam menurut tempat, jam, musim, dan cuaca
func _soundscape(lp: PlayerActor) -> void:
	var p := lp.global_position
	var h := GameState.hour
	var night := h >= 19.3 or h < 5.4
	var isle := _on_isle(p)
	var tr: String = {"spring": "semi", "summer": "panas", "autumn": "gugur", "winter": "dingin"}[GameState.season_key()]
	if inside != "":
		tr = Suara.radio if Suara.radio != "" and inside == "rumah" else "rumah"
	elif not GameState.current_festivals().is_empty() and h >= 8.0 and h < 22.0 and Vector2(p.x + 10.0, p.z - 10.0).length() < 55.0:
		tr = "festival"
	elif isle or cutscene == "sail":
		tr = "pulau"
	elif night:
		tr = "malam"
	Suara.music(tr)
	var w := GameState.weather_kind()
	var out := 1.0 if inside == "" else 0.22
	var cold := GameState.season_key() == "winter"
	var river := clampf(1.0 - (absf(p.x + 60.0) - 4.0) / 22.0, 0.0, 1.0) * 0.4 if p.z < 100.0 else 0.0
	var fall := clampf(1.0 - Vector2(p.x - Terrain.LAKE.x, p.z + 95.0).length() / 60.0, 0.0, 1.0)
	var sea := clampf((p.z - 78.0) / 24.0, 0.0, 1.0)
	if isle:
		sea = clampf(Vector2(p.x, p.z).distance_to(Terrain.ISLE) / Terrain.ISLE_R, 0.45, 1.0)
	Suara.ambience({
		"burung": out * (0.75 if not night and w == "clear" and not cold and h < 18.5 else 0.0),
		"jangkrik": out * (0.8 if night and not cold and w == "clear" else 0.0),
		"hujan": (1.0 if inside == "" else 0.35) * (0.9 if w == "rain" else 0.0),
		"air": maxf(river, fall * fall * 1.1) if inside == "" else 0.0,
		"laut": sea * 0.8 if inside == "" else 0.0,
		"api": clampf(1.0 - camp.global_position.distance_to(p) / 14.0, 0.0, 1.0) if fire_light.visible else (0.7 if inside == "rumah" and GameState.furni.any(func(f): return f[0] == "fr_perapian") else 0.0),
	})
	if inside == "" and randf() < 0.05 and not night:
		for q in [[chicken_nodes, "ayam"], [cow_nodes, "sapi"]]:
			if not q[0].is_empty():
				Suara.at(q[1], (q[0].pick_random() as Node3D).global_position.distance_to(p), 24.0, -4.0)

# ---------------------------------------------------------------------------
# Piaraan & kuda
# ---------------------------------------------------------------------------
var pet_node: Critter
var horse_node: Critter
var others := {}           # pemain lain -> {pet, horse}
var _ride_from := Vector3.ZERO

func _critter(k: String, p: Vector3) -> Critter:
	var c := Critter.new()
	c.setup(k, self)
	c.position = p
	add_child(c)
	return c

func _sync_animals(lp: PlayerActor) -> void:
	if not GameState.pet.is_empty() and (pet_node == null or pet_node.kind != str(GameState.pet["k"])):
		if pet_node:
			pet_node.queue_free()
		pet_node = _critter(str(GameState.pet["k"]), lp.global_position - lp.facing())
		pet_node.follow = lp
		_announce()
	if not GameState.horse.is_empty() and horse_node == null:
		horse_node = _critter("kuda", at(78.5, 57.5))
		horse_node.rotation.y = 0.4
	if horse_node and horse_node.follow == lp and horse_node.global_position.distance_to(lp.global_position) < 3.4:
		horse_node.follow = null
	if horse_node and lp.mount == null and horse_node.follow == null:
		horse_node.speed = 0.0
	if lp.mount:
		var d := lp.global_position.distance_to(_ride_from)
		if d < 40.0:
			GameState.counters["kuda_m"] = int(GameState.counters.get("kuda_m", 0)) + roundi(d)
		_ride_from = lp.global_position
		if randf() < 0.1:
			GameState.check_quests()

func can_ride() -> bool:
	var lp := local_player()
	return horse_node != null and inside == "" and cutscene == "" and fishing.is_empty() and placing.is_empty() and lp != null and lp.carrier == null and not _on_isle(lp.global_position)

func ride_label() -> String:
	var lp := local_player()
	if lp.mount:
		return "Turun"
	return "Naik" if horse_node.global_position.distance_to(lp.global_position) < 3.6 else "Panggil"

func ride_button() -> void:
	var lp := local_player()
	if not can_ride() or lp.busy > 0.0:
		return
	match ride_label():
		"Turun": dismount()
		"Naik":
			horse_node.follow = null
			lp.mount = horse_node
			_ride_from = lp.global_position
			Suara.sfx("kuda", -5.0)
			_announce()
		_:
			Suara.sfx("peluit", -4.0)
			lp.rig.act("wave")
			if horse_node.global_position.distance_to(lp.global_position) > 30.0:
				# muncul dari arah belakang kamera, lalu berlari mendekat
				var back := Vector3(sin(lp.cam_yaw), 0, cos(lp.cam_yaw))
				for a in [0.0, 0.7, -0.7, 1.5, -1.5, 2.6]:
					var p := lp.global_position + back.rotated(Vector3.UP, a) * 15.0
					if not terrain.is_water(p.x, p.z) and terrain.slope(p.x, p.z) < 0.7:
						horse_node.global_position = at(p.x, p.z)
						break
			horse_node.follow = lp

func dismount() -> void:
	var lp := local_player()
	if lp == null or lp.mount == null:
		return
	var h := lp.mount
	lp.mount = null
	h.speed = 0.0
	var side := lp.facing().rotated(Vector3.UP, PI * 0.5) * 1.25
	for s in [1.0, -1.0]:
		var p: Vector3 = lp.global_position + side * s
		if not terrain.is_water(p.x, p.z):
			lp.global_position = Vector3(p.x, maxf(terrain.floor_y(p.x, p.z), lp.global_position.y) + 0.05, p.z)
			break
	_announce()

func pet_action() -> void:
	var lp := local_player()
	lp.busy = 1.1
	lp.face_to(pet_node.global_position)
	lp.rig.act("elus")
	pet_node.pet()
	Suara.sfx(pet_node.base, -5.0)
	burst(pet_node.global_position + Vector3(0, 0.7, 0), Color(1, 0.5, 0.62), 7, 1.3)
	GameState.bump("elus", 1)
	if not GameState.daily.has("elus"):
		GameState.daily["elus"] = true
		GameState.pet["love"] = mini(10, int(GameState.pet.get("love", 0)) + 1)
		GameState.notify("%s makin sayang padamu." % GameState.pet["n"], Color(1, 0.75, 0.82))

## Beri tahu pemain lain soal piaraan dan kuda kita
func _announce() -> void:
	if MultiplayerManager.is_online() and local_player():
		MultiplayerManager.do_action("kawan", {"p": local_player().peer_id, "k": str(GameState.pet.get("k", "")), "r": 1 if local_player().mount else 0})

func _slow_update(lp: PlayerActor) -> void:
	var w := GameState.weather_kind()
	for q in [[rain, "rain"], [snow, "snow"]]:
		var on: bool = w == q[1] and inside == ""
		if q[0].emitting != on:
			q[0].emitting = on
			q[0].visible = on
	var fest := not GameState.current_festivals().is_empty()
	if festival_marker.visible != fest:
		festival_marker.visible = fest
		_solid(festival_marker, fest)
	var dark := GameState.hour >= 18.6 or GameState.hour < 5.5
	for f in fireflies:
		var near: bool = lp != null and f.global_position.distance_to(lp.global_position) < 55.0
		f.emitting = dark and w == "clear" and near and GameState.season_key() != "winter"
		f.visible = f.emitting
	fire_light.visible = dark and camp.visible and not Boot.plain("lampu")
	if lp and cutscene == "":
		var isle := _on_isle(lp.global_position)
		ferry.position = Vector3(47.5, Terrain.WATER_Y - 0.05, 133.0) if isle else Vector3(20.6, Terrain.WATER_Y - 0.05, 116.5)
		ferry.rotation.y = 0.0
	_refresh_animals()
	if lp == null:
		return
	_soundscape(lp)
	_sync_animals(lp)
	# misi kunjungan
	for qid in GameState.quests_active.duplicate():
		var q := Story.def(str(qid))
		if not q.is_empty() and str(q["type"]) == "visit":
			var pl: Array = Content.PLACES[q["target"]]
			if Vector2(lp.global_position.x - float(pl[1]), lp.global_position.z - float(pl[2])).length() < float(pl[3]) and (not q.get("night", false) or GameState.hour >= 19.0):
				GameState.mark_visit(str(qid))
	var qp = quest_target()
	quest_arrow.visible = qp != null and lp.global_position.distance_to(qp) > 3.5
	if qp != null:
		quest_arrow.position = Vector3(qp.x, qp.y + 2.7, qp.z)
		quest_arrow.set_meta("y", qp.y + 2.7)

## Posisi yang ditunjuk misi aktif (Vector3 atau null)
func quest_target() -> Variant:
	var t = _quest_spot()
	var lp := local_player()
	if t == null or lp == null:
		return t
	if inside != "":
		var r: Interior = rooms[inside]
		if str(Story.def(GameState.current_quest()).get("target", "")) == "slept" and inside == "rumah":
			for m in r.markers:
				if m[0] == "bed":
					return Vector3(m[1].x, 0, m[1].y)
		return t if t.z < -400.0 else Vector3(r.position.x, 0, r.position.z + r.d * 0.5 - 0.5)
	# beda daratan: arahkan ke perahu dulu
	if _on_isle(t) != _on_isle(lp.global_position):
		if not GameState.wflags.has("perahu"):
			return null
		return _dock_end(_on_isle(lp.global_position))
	return t

func _on_isle(p: Vector3) -> bool:
	return p.z > 126.0

func _dock_end(isle: bool) -> Vector3:
	return Vector3(45, 0.1, 131.4) if isle else Vector3(18, 0.1, 118.0)

func _quest_spot() -> Variant:
	var q := Story.def(GameState.current_quest())
	if q.is_empty():
		return null
	var tg = q["target"]
	var p := GameState.quest_progress(q)
	match str(q["type"]):
		"talk": return npc_spot(str(tg))
		"talk_many":
			for id in tg:
				if not (GameState.quest_talked.get(q["id"], []) as Array).has(id):
					return npc_spot(str(id))
		"meet":
			var best = null
			var lp := local_player()
			for id in npcs:
				if not GameState.flags.has("talk_" + str(id)) and str(id) != "wiryo" and not str(id) in Content.FAR_NPCS and lp:
					if best == null or npcs[id].global_position.distance_to(lp.global_position) < best.distance_to(lp.global_position):
						best = npcs[id].global_position
			return best
		"deliver":
			if int(p[0]) >= int(p[1]):
				return npc_spot(str(q["to"]))
			for k in tg:
				if GameState.count_item(str(k)) < int(tg[k]):
					return _source_of(str(k))
		"visit":
			var pl: Array = Content.PLACES[tg]
			return at(pl[1], pl[2])
		"count":
			var key := str(tg)
			if key.begins_with("mine:"):
				return _source_of(key.substr(5))
			if key in ["fish_danau", "fish:sidat"]:
				return at(-150, -74)
			if key in ["fish_pulau", "fish:marlin"]:
				return Vector3(45, 0.1, 131)
			if key.begins_with("fish"):
				return Vector3(18, 0.1, 114) if key != "fish:arwana" else at(-50, 16)
			if key in ["orders"]:
				return at(-2, 4.5)
			if key == "ship_total":
				return at(52, 59.5)
			if key == "forage_total":
				return at(-86, 10)
			if key in ["till", "water", "plant", "harvest_total"] or key.begins_with("plant") or key.begins_with("harvest"):
				return at(32, 52)
		"counts":
			return at(0, -114)
		"kinds":
			return Vector3(18, 0.1, 114)
		"flag":
			match str(tg):
				"bought_seed": return at(-32, 0)
				"slept": return at(62, 66.5)
				"axe_t2", "pick_t2": return npc_spot("arif")
				"menang_lomba", "main_lomba": return at(-10, 10)
				"punya_piaraan", "punya_kuda": return npc_spot("yanto")
				"masuk_rumah", "ganti_cat": return at(62, 66.5)
		"own", "chickens": return at(-32, 0) if q["id"] != "q24" else null
		"cows": return npc_spot("yanto")
		"house": return at(62, 66.5)
		"bundle": return at(-94, -29) if tg == "b_sunga" else at(14, -13.5)
		"bundle_all": return at(14, -13.5)
	return null

func npc_spot(id: String) -> Vector3:
	return npcs[id].global_position

func _source_of(item: String) -> Variant:
	var lp := local_player()
	match item:
		"kayu", "batu":
			var arr := tree_nodes if item == "kayu" else rock_nodes
			var best = null
			for i in arr.size():
				var n: Node3D = arr[i]
				if n.visible and (item == "kayu" or rock_zone[i] == "surface") and terrain.is_water(n.position.x, n.position.z) == false:
					if n.position.x < -58.0 and not GameState.wflags.has("jembatan"):
						continue
					if best == null or n.position.distance_to(lp.global_position) < best.distance_to(lp.global_position):
						best = n.position
			return best
		"besi": return at(0, -70) if GameState.wflags.has("tambang") else _source_of("batu")
		"emas", "permata", "pecahan": return at(0, -114)
		"telur": return at(50, 39.5)
		"susu": return at(84, 53)
		"kerang": return at(18, 100)
		"jamur", "madu": return at(-86, 10) if GameState.wflags.has("jembatan") else null
		"herbal", "sup", "kue", "jus", "roti", "ramuan", "bubur", "keju", "sup_ikan", "nasi_goreng": return null
		"pakan": return at(-32, 0)
		"beri", "buah_pinus": return at(-136, -38)
		"kelapa", "mutiara": return at(48, 164)
		"selai", "kopi_susu", "es_kelapa": return null
	if Content.FISH.has(item):
		match Content.FISH[item]["where"]:
			"danau": return at(-150, -74)
			"pulau": return Vector3(45, 0.1, 131)
			"sungai": return at(-50, 16)
		return Vector3(18, 0.1, 114)
	if Content.CROPS.has(item):
		return at(32, 52)
	return null

# ===========================================================================
# Musim, hari, segarkan tampilan
# ===========================================================================
func _on_season(_s: int) -> void:
	_apply_season()

func _apply_season() -> void:
	var leaf := Color(0.42, 0.66, 0.22)
	var grass := Color(0.36, 0.56, 0.2)
	match GameState.season_key():
		"summer":
			leaf = Color(0.27, 0.55, 0.17)
			grass = Color(0.36, 0.52, 0.15)
		"autumn":
			leaf = Color(0.92, 0.44, 0.1)
			grass = Color(0.55, 0.47, 0.18)
		"winter":
			leaf = Color(0.55, 0.62, 0.6)
			grass = Color(0.42, 0.48, 0.34)
	Fx.put("leaf_tint", leaf)
	Fx.put("grass_tint", grass)
	Fx.put("snow_amount", 0.9 if GameState.season_key() == "winter" else 0.0)
	for i in orchard.size():
		orchard[i].get_node("Buah").visible = GameState.season_key() == ("summer" if i == 1 else "autumn") and not GameState.daily.has("orch_%d" % i)

func _on_day(_d: int) -> void:
	_refresh_all_visuals()
	for id in npcs:
		npcs[id].reset_day()
	if horse_node and (local_player() == null or local_player().mount == null):
		horse_node.follow = null
		horse_node.global_position = at(78.5, 57.5)

func _on_quests() -> void:
	for id in npcs:
		npcs[id].update_mark()

func _refresh_all_visuals() -> void:
	for i in tree_pos.size():
		_set_tree(i, int(GameState.trees.get(str(i), {}).get("a", 1)) == 1)
	for i in rock_pos.size():
		_set_rock(i, int(GameState.rocks.get(str(i), {}).get("a", 1)) == 1)
	refresh_plots()
	_rebuild_house()
	_update_barriers()
	_spawn_forage()
	_apply_season()
	_on_quests()
	if GameState.flags.has("anak_lahir") and child_rig == null:
		child_rig = CharacterRig.new()
		add_child(child_rig)
		child_rig.build({"hair": "spiky", "shirt": Color(0.98, 0.8, 0.4), "scale": 0.52})
		child_rig.position = at(59.0, 68.0)
		child_rig.rotation.y = 0.4

func refresh_plots() -> void:
	for p in plot_nodes:
		p.refresh()
	_refresh_soil()

func _refresh_soil() -> void:
	var mm := soil_mm.multimesh
	for i in plot_nodes.size():
		var p = GameState.plots.get(str(i))
		var pos: Vector3 = plot_nodes[i].position
		if p == null:
			mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), pos - Vector3(0, 3, 0)))
		else:
			mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, pos + Vector3(0, 0.03, 0)))
			mm.set_instance_color(i, Color(0.43, 0.29, 0.2) if int(p.get("w", 0)) == 1 else Color(0.58, 0.41, 0.27))

func _update_barriers() -> void:
	var jb := GameState.wflags.has("jembatan")
	bridge_ok.visible = jb
	bridge_broken.visible = not jb
	for p in terrain.platforms:
		if p["id"] == "jembatan":
			p["open"] = jb
	_solid(bridge_ok, jb)
	for q in [[camp, "kemah"], [hut, "gubuk"]]:
		q[0].visible = GameState.wflags.has(q[1])
		_solid(q[0], q[0].visible)
	ferry.visible = GameState.wflags.has("perahu")
	for q in [[mine_bars, "tambang"], [deep_bars, "tambang_dalam"]]:
		var open := GameState.wflags.has(q[1])
		q[0].visible = not open
		_solid(q[0], not open)
	var gh := GameState.wflags.has("rumah_kaca")
	greenhouse.visible = gh
	_solid(greenhouse, gh)
	kuil_light.visible = GameState.wflags.has("kuil")

func _solid(n: Node, on: bool) -> void:
	for c in n.find_children("*", "CollisionShape3D", true, false):
		c.set_deferred("disabled", not on)

# ===========================================================================
# Sasaran aksi: satu tombol memilih sendiri apa yang masuk akal
# ===========================================================================
func _markers() -> Array:
	if inside != "":
		return rooms[inside].markers
	var L: Dictionary = Content.LAYOUT
	var out := [
		["bin", Vector2(L["bin"][0], float(L["bin"][1]) + 1.0), 2.4, "Jual", "bin"],
		["house", Vector2(62, 66.2), 2.8, "Masuk", "home"],
		["coop", Vector2(L["coop"][0], float(L["coop"][1]) + 2.6), 2.6, "Kandang", "hand"],
		["barn", Vector2(L["barn"][0], float(L["barn"][1]) + 3.8), 2.8, "Kandang", "hand"],
		["balai", Vector2(14, -17.0), 5.2, "Masuk", "home"],
		["board", Vector2(L["board"][0], float(L["board"][1]) + 0.9), 2.3, "Pesanan", "book"],
		["kuil", Vector2(L["kuil"][0], L["kuil"][1]), 4.6, "Kuil", "bundle"],
		["shop", Vector2(-32, -2.2), 2.6, "Masuk", "shop"],
	]
	if GameState.wflags.has("perahu") and cutscene == "":
		var isle := _on_isle(local_player().global_position)
		var de := _dock_end(isle)
		out.append(["boat", Vector2(de.x, de.z), 2.6, "Berlayar", "boat"])
	if not GameState.current_festivals().is_empty():
		out.append(["festival", Vector2(-10, 10), 4.0, "Festival", "star"])
	return out

func _find_target(lp: PlayerActor) -> Dictionary:
	if not fishing.is_empty() or cutscene != "" or lp.carrier:
		return {}
	var me := lp.global_position
	if not placing.is_empty():
		var g: Vector3 = placing["node"].global_position
		return {"kind": "place", "label": "Taruh", "icon": "hand", "pos": Vector3(g.x, 0.02, g.z), "flat": true} if placing["ok"] else {}
	var me2 := Vector2(me.x, me.z)
	var f := lp.facing()
	var f2 := Vector2(f.x, f.z)
	var best := {}
	var score := [99.0]   # array supaya bisa diubah dari dalam lambda
	var consider := func(pos: Vector3, reach: float, bonus: float, data: Dictionary) -> void:
		var d := Vector2(pos.x, pos.z) - me2
		var l := d.length()
		if l > reach:
			return
		var s := l - (d / maxf(l, 0.01)).dot(f2) * 0.9 - bonus
		if s < score[0]:
			score[0] = s
			best.clear()
			best.merge(data)
			best["pos"] = pos
	for id in npcs:
		if npcs[id].visible:
			consider.call(npcs[id].global_position, 2.7, 1.6, {"kind": "npc", "id": id, "label": "Bicara", "icon": "talk"})
	if inside == "rumah":
		var rm: Interior = rooms["rumah"]
		for i in rm.pieces.size():
			var it: Array = GameState.furni[i]
			var fd: Dictionary = Furni.LIST.get(str(it[0]), {})
			var fp := rm.position + Vector3(float(it[1]), 0.02, float(it[2]))
			if decor_mode:
				consider.call(fp, 2.0, 0.8, {"kind": "lift", "id": i, "label": "Angkat", "icon": "hand"})
			elif fd.has("sit"):
				consider.call(fp, 1.4, 0.2, {"kind": "sit", "id": i, "label": "Duduk", "icon": "hand"})
			elif str(it[0]) == "fr_radio":
				consider.call(fp, 1.4, 0.3, {"kind": "radio", "label": "Radio", "icon": "talk"})
	for m in _markers():
		if decor_mode and m[0] in ["bed", "stove"]:
			continue
		consider.call(at(m[1].x, m[1].y), m[2], 0.5, {"kind": m[0], "label": m[3], "icon": m[4], "flat": true})
	if lp.mount:
		return best
	for i in forage_nodes:
		consider.call(forage_nodes[i][0].position, 1.9, 0.8, {"kind": "forage", "id": i, "label": "Petik", "icon": "hand", "rep": "y"})
	for i in orchard.size():
		if orchard[i].get_node("Buah").visible:
			consider.call(orchard[i].position, 2.8, 0.3, {"kind": "orchard", "id": i, "label": "Petik", "icon": "hand"})
	var sel := GameState.selected_item()
	if GameState.has_item("kapak"):
		for i in tree_pos.size():
			if absf(tree_pos[i].x - me.x) < 3.0 and absf(tree_pos[i].z - me.z) < 3.0 and int(GameState.trees.get(str(i), {}).get("a", 1)) == 1:
				consider.call(tree_pos[i], 2.3, 0.7 if sel == "kapak" else 0.0, {"kind": "tree", "id": i, "label": "Tebang", "icon": "item:kapak", "rep": "y"})
	if GameState.has_item("linggis"):
		for i in rock_pos.size():
			if absf(rock_pos[i].x - me.x) < 3.0 and absf(rock_pos[i].z - me.z) < 3.0 and int(GameState.rocks.get(str(i), {}).get("a", 1)) == 1:
				consider.call(rock_pos[i], 2.4, 0.7 if sel == "linggis" else 0.0, {"kind": "rock", "id": i, "label": "Tambang", "icon": "item:linggis", "rep": "y"})
	# petak di depan kaki, lalu petak di bawah kaki
	for dist in [1.15, 0.2]:
		var cell := plot_index_at(me2 + f2 * dist)
		if cell >= 0 and plot_open(cell):
			var act := _plot_action(cell)
			if not act.is_empty():
				consider.call(plot_nodes[cell].position, 2.2, 0.6, act)
				break
	if best.is_empty() and GameState.has_item("pancing"):
		for a in [0.0, 0.5, -0.5]:
			var w := me2 + f2.rotated(a) * 3.0
			if terrain.is_water(w.x, w.y) and terrain.ground_y(w.x, w.y) < Terrain.WATER_Y - 0.15:
				return {"kind": "fish", "label": "Pancing", "icon": "item:pancing", "pos": Vector3(w.x, Terrain.WATER_Y, w.y), "flat": true}
	if best.is_empty() and pet_node and pet_node.global_position.distance_to(me) < 2.1:
		return {"kind": "pet", "label": "Elus", "icon": "heart", "pos": pet_node.global_position}
	return best

func _seed_for_season(need_any: bool) -> String:
	var sel := GameState.selected_item()
	for id in [sel] + GameState.hotbar + (GameState.inventory.keys() if need_any else []):
		var cid := Content.crop_of_seed(str(id))
		if cid != "" and GameState.has_item(str(id)) and str(Content.CROPS[cid]["season"]) in ["any", GameState.season_key()]:
			return cid
	return ""

func _plot_action(cell: int) -> Dictionary:
	var p = GameState.plots.get(str(cell))
	if p == null:
		return {"kind": "till", "id": cell, "label": "Cangkul", "icon": "item:cangkul", "rep": "y"}
	var r := int(p.get("r", 0))
	if r == 1:
		return {"kind": "harvest", "id": cell, "label": "Panen", "icon": "item:" + str(p["c"]), "rep": "y"}
	if r == -1:
		return {"kind": "clear", "id": cell, "label": "Bersihkan", "icon": "item:cangkul", "rep": "y"}
	if str(p.get("c", "")) == "":
		var cid := ""
		if cell >= Content.GREENHOUSE_FROM and Content.crop_of_seed(GameState.selected_item()) != "":
			cid = Content.crop_of_seed(GameState.selected_item())
		else:
			cid = _seed_for_season(true)
		if cid == "":
			return {}
		return {"kind": "plant", "id": cell, "crop": cid, "label": "Tanam", "icon": "item:benih_" + cid, "rep": "y"}
	if int(p.get("w", 0)) == 0:
		return {"kind": "water", "id": cell, "label": "Siram", "icon": "item:kaleng", "rep": "y"}
	return {}

func _show_target() -> void:
	target_ring.visible = not target.is_empty() and target.has("pos")
	if target_ring.visible:
		var p: Vector3 = target["pos"]
		target_ring.position = Vector3(p.x, maxf(p.y, terrain.floor_y(p.x, p.z)) + 0.08, p.z)
		target_ring.scale = Vector3.ONE * (0.95 if str(target["kind"]) in ["till", "plant", "water", "harvest", "clear"] else (0.55 if target["kind"] == "forage" else 0.85))
	if ui:
		ui.set_action(target)

# ---------------------------------------------------------------------------
# Menjalankan aksi
# ---------------------------------------------------------------------------
func _tool_energy(tool_id: String) -> float:
	return float(Content.TOOLS[tool_id]["energy"]) * (1.0 - 0.15 * (int(GameState.tool_tier.get(tool_id, 1)) - 1))

func _begin(lp: PlayerActor, anim: String, impact: float, fn: Callable) -> void:
	var dur := float(CharacterRig.ACT_TIME.get(anim, 0.8))
	lp.busy = dur * 0.95
	lp.face_to(target["pos"])
	lp.rig.act(anim)
	if MultiplayerManager.is_online():
		MultiplayerManager.do_action("anim", {"p": lp.peer_id, "a": anim})
	get_tree().create_timer(dur * impact).timeout.connect(func():
		if is_inside_tree():
			fn.call())

func do_action() -> void:
	var lp := local_player()
	if lp == null or lp.busy > 0.0 or lp.frozen or target.is_empty():
		return
	var id = target.get("id", 0)
	var pos: Vector3 = target["pos"]
	dismount()
	match str(target["kind"]):
		"npc": talk_to_npc(str(id))
		"bin": open_bin_menu()
		"house": enter_room("rumah")
		"door": exit_room()
		"bed": open_bed_menu()
		"stove":
			if GameState.flags.has("dapur"):
				ui.toggle_panel("craft")
			else:
				GameState.notify("Tungkunya dingin. Nenek Siti akan mengajarimu memasak.", Color(1, 0.85, 0.6))
		"decor": open_decor_menu()
		"foto": ui.show_dialogue([["", "Foto Kakek Surya. Ia tertawa sambil memegang stroberi yang akarnya di atas."], ["", "Di bawah bingkai ada tulisan kecil: \"Meja ini belum selesai sampai semua kursinya terisi.\""]], [])
		"place": drop_piece()
		"pet": pet_action()
		"lift": lift_piece(int(id))
		"sit": sit_on(int(id))
		"radio": use_radio()
		"balai_in":
			if GameState.wflags.has("balai_bersih"):
				ui.toggle_panel("bundles")
			else:
				GameState.notify("Balai Desa masih penuh debu. Lanjutkan cerita untuk membukanya.", Color(1, 0.8, 0.55))
		"coop": open_coop_menu()
		"barn": open_barn_menu()
		"board": ui.toggle_panel("orders")
		"shop":
			if inside == "":
				enter_room("toko")
			elif npcs["rina"].room:
				talk_to_npc("rina")
			else:
				ui.toggle_panel("shop")
		"kuil": use_kuil()
		"festival": use_festival()
		"boat":
			var isle := _on_isle(lp.global_position)
			ui.show_dialogue([["Perahu Rosita", "Perahunya bergoyang pelan, seperti mengangguk."]], [
				{"text": "Pulang ke desa" if isle else "Berlayar ke Pulau Kelapa", "cmd": "boat:" + ("home" if isle else "isle"), "hot": true}, {"text": "Nanti saja", "cmd": "close"}])
		"balai": enter_room("balai")
		"fish": start_fishing(pos)
		"forage":
			_begin(lp, "harvest", 0.5, func(): _take_forage(int(id)))
		"orchard":
			if GameState.use_energy(2.0):
				_begin(lp, "harvest", 0.5, func(): _harvest_orchard(int(id)))
		"till":
			var cells: Array = _area_cells(int(id), "cangkul").filter(func(c): return not GameState.plots.has(str(c)))
			if GameState.use_energy(_tool_energy("cangkul")):
				_begin(lp, "hoe", 0.55, func(): _till(cells))
		"clear":
			if GameState.use_energy(2.0):
				_begin(lp, "hoe", 0.55, func():
					_set_plot(int(id), {"c": "", "g": 0, "w": 0, "r": 0})
					burst(pos, Color(0.5, 0.4, 0.25), 10))
		"water":
			var cells2: Array = _area_cells(int(id), "kaleng").filter(func(c):
				var p = GameState.plots.get(str(c))
				return p != null and str(p.get("c", "")) != "" and int(p.get("w", 0)) == 0 and int(p.get("r", 0)) == 0)
			if GameState.use_energy(_tool_energy("kaleng")):
				_begin(lp, "water", 0.45, func(): _water_cells(cells2))
		"plant":
			var seed_id := str(target["crop"])
			_begin(lp, "plant", 0.5, func(): _plant(int(id), seed_id))
		"harvest":
			if GameState.use_energy(1.0):
				_begin(lp, "harvest", 0.5, func(): harvest_plot(int(id)))
		"tree":
			if GameState.use_energy(_tool_energy("kapak")):
				_begin(lp, "chop", 0.55, func(): _hit_tree(int(id)))
		"rock":
			if GameState.use_energy(_tool_energy("linggis")):
				_begin(lp, "mine", 0.55, func(): _hit_rock(int(id)))

## Alat naik level bekerja di lebih banyak petak: lv2 = 3 berjajar, lv3 = 3x3
func _area_cells(cell: int, tool_id: String) -> Array:
	var tier := int(GameState.tool_tier.get(tool_id, 1))
	if tier <= 1:
		return [cell]
	var out: Array = []
	var c := plot_position(cell)
	var f := local_player().facing()
	var side := Vector2(1, 0) if absf(f.z) > absf(f.x) else Vector2(0, 1)
	var s := float(Content.LAYOUT["plot_size"])
	for a in [-1, 0, 1]:
		for b in ([0] if tier == 2 else [-1, 0, 1]):
			var i := plot_index_at(c + side * a * s + Vector2(side.y, side.x) * b * s)
			if i >= 0 and plot_open(i):
				out.append(i)
	return out

func _set_plot(i: int, data: Dictionary) -> void:
	GameState.plots[str(i)] = data
	MultiplayerManager.do_action("plot", {"i": i, "p": data})
	plot_nodes[i].refresh()
	_refresh_soil()

func _till(cells: Array) -> void:
	for c in cells:
		if not GameState.plots.has(str(c)):
			_set_plot(c, {"c": "", "g": 0, "w": 1 if GameState.weather_kind() == "rain" else 0, "r": 0})
			burst(plot_nodes[c].position + Vector3(0, 0.15, 0), Color(0.45, 0.31, 0.2), 9)
			Suara.sfx("cangkul")
			GameState.bump("till", 1)
	local_player().shake(0.12)

func _water_cells(cells: Array) -> void:
	for c in cells:
		var p = GameState.plots.get(str(c))
		if p == null or int(p.get("w", 0)) == 1:
			continue
		p["w"] = 1
		_set_plot(c, p)
		plot_nodes[c].shake()
		Suara.sfx("siram", -4.0)
		burst(plot_nodes[c].position + Vector3(0, 0.7, 0), Color(0.55, 0.8, 1.0), 12, 1.6)
		GameState.bump("water", 1)

func _plant(i: int, crop_id: String) -> void:
	var p = GameState.plots.get(str(i))
	if p == null or str(p.get("c", "")) != "" or crop_id == "":
		return
	if not GameState.remove_item(Content.seed_id(crop_id), 1):
		return
	_set_plot(i, {"c": crop_id, "g": 0, "w": int(p.get("w", 0)), "r": 0})
	GameState.bump("plant:" + crop_id, 1)
	Suara.sfx("tanah1", 2.0)
	GameState.bump("plant", 1)

func harvest_plot(idx: int) -> void:
	var p = GameState.plots.get(str(idx))
	if p == null or int(p.get("r", 0)) != 1:
		return
	var cid := str(p["c"])
	var crop: Dictionary = Content.CROPS[cid]
	var n := 2 if cid != "padi_abadi" and randf() < 0.18 else 1
	GameState.add_item(cid, n)
	Suara.sfx("rumput0", 4.0)
	pop_item(cid, plot_nodes[idx].position + Vector3(0, 0.3, 0), n)
	burst(plot_nodes[idx].position + Vector3(0, 0.3, 0), Color(0.5, 0.75, 0.3), 8)
	GameState.bump("harvest_season", 1)
	GameState.bump("harvest:" + cid, 1)
	GameState.bump("harvest_total", 1)
	var regrow := int(crop["regrow"])
	if regrow > 0:
		_set_plot(idx, {"c": cid, "g": int(crop["days"]) - regrow, "w": int(p.get("w", 0)), "r": 0})
	else:
		_set_plot(idx, {"c": "", "g": 0, "w": int(p.get("w", 0)), "r": 0})

func _hit_tree(i: int) -> void:
	var st: Dictionary = GameState.trees.get(str(i), {"a": 1, "rd": 0, "hp": 3})
	if int(st.get("a", 1)) == 0:
		return
	var tier := int(GameState.tool_tier.get("kapak", 1))
	var hp := int(st.get("hp", 3)) - tier
	Suara.sfx("tebang")
	burst(tree_pos[i] + Vector3(0, 0.9, 0), Color(0.75, 0.55, 0.35), 8)
	local_player().shake(0.16)
	if hp <= 0:
		st = {"a": 0, "rd": GameState.day + 6, "hp": 3}
		var got := 3 + tier
		GameState.add_item("kayu", got)
		pop_item("kayu", tree_pos[i] + Vector3(0, 0.5, 0), got)
		_set_tree(i, false, true)
		Suara.sfx("tumbang", -2.0)
		GameState.bump("chop_total", 1)
	else:
		st["hp"] = hp
		_wobble(tree_nodes[i], 0.05)
	GameState.trees[str(i)] = st
	MultiplayerManager.do_action("tree", {"i": i, "s": st})

func _hit_rock(i: int) -> void:
	var rs: Dictionary = GameState.rocks.get(str(i), {"a": 1, "rd": 0, "hp": 3})
	if int(rs.get("a", 1)) == 0:
		return
	var hp := int(rs.get("hp", 3)) - int(GameState.tool_tier.get("linggis", 1))
	Suara.sfx("tambang", -2.0)
	burst(rock_pos[i] + Vector3(0, 0.6, 0), Color(0.7, 0.68, 0.66), 10)
	local_player().shake(0.2)
	if hp > 0:
		rs["hp"] = hp
		_wobble(rock_nodes[i], 0.05)
	else:
		rs = {"a": 0, "rd": GameState.day + (5 if rock_zone[i] == "surface" else 2), "hp": 3}
		_set_rock(i, false)
		_mine_yield(rock_zone[i], rock_pos[i])
	GameState.rocks[str(i)] = rs
	MultiplayerManager.do_action("rock", {"i": i, "s": rs})

func _mine_yield(zone: String, pos: Vector3) -> void:
	var r := randf()
	var got := {}
	match zone:
		"surface":
			got = {"batu": randi_range(2, 3)}
			if r < 0.3:
				got["besi"] = 1
		"shallow":
			got = {"besi": 2 if r < 0.4 else 1, "batu": 1}
			if randf() < 0.14:
				got["emas"] = 1
		"deep":
			got = {"batu": 1}
			if r < 0.3:
				got["permata"] = 1
			elif r < 0.8:
				got["emas"] = 1
			else:
				got["besi"] = 2
			if randf() < 0.24:
				got["pecahan"] = 1
	for k in got:
		GameState.add_item(k, got[k])
		pop_item(k, pos + Vector3(0, 0.4, 0), got[k])
		GameState.counters["mine:" + k] = int(GameState.counters.get("mine:" + k, 0)) + int(got[k])
	GameState.bump("mine_total", 1)

func _take_forage(i: int) -> void:
	if not forage_nodes.has(i):
		return
	var n: Node3D = forage_nodes[i][0]
	var id := str(forage_nodes[i][1])
	forage_nodes.erase(i)
	GameState.daily["fg_%d" % i] = true
	GameState.add_item(id, 1)
	pop_item(id, n.position)
	n.queue_free()
	GameState.bump("forage_total", 1)

func _harvest_orchard(i: int) -> void:
	var fruit := "apel" if i != 1 else "jeruk"
	GameState.daily["orch_%d" % i] = true
	orchard[i].get_node("Buah").visible = false
	_wobble(orchard[i], 0.05)
	var got := randi_range(2, 3)
	GameState.add_item(fruit, got)
	pop_item(fruit, orchard[i].position + Vector3(0, 1.8, 0), got)

func use_selected() -> void:
	var sel := GameState.selected_item()
	var en := Content.item_energy(sel)
	var lp := local_player()
	if en > 0 and GameState.has_item(sel) and lp and lp.busy <= 0.0:
		GameState.remove_item(sel, 1)
		lp.busy = 0.9
		lp.rig.act("eat")
		Suara.sfx("ambil", -2.0, 0.05, 0.7)
		GameState.heal_energy(en)
		GameState.notify("%s: +%d energi" % [Content.item_name(sel), en], Color(0.7, 1, 0.7))

# ===========================================================================
# Memancing
# ===========================================================================
func start_fishing(pos: Vector3) -> void:
	var lp := local_player()
	if not GameState.use_energy(_tool_energy("pancing")):
		return
	lp.frozen = true
	lp.face_to(pos)
	lp.rig.act("cast")
	fishing = {"state": "cast", "t": 0.55, "pos": pos, "sea": pos.z > 96.0, "where": water_kind(pos)}

func water_kind(p: Vector3) -> String:
	if p.z > 96.0:
		return "pulau" if p.z > 124.0 else "laut"
	return "danau" if p.x < -100.0 else "sungai"

func _pick_fish(where: String) -> String:
	var pool: Array = []
	for id in Content.FISH:
		var f: Dictionary = Content.FISH[id]
		if f["where"] == where and (f["season"] == "" or f["season"] == GameState.season_key()):
			for i in [0, 10, 5, 1][int(f["rare"])] + (1 if int(f["rare"]) == 3 and GameState.hour >= 18.0 else 0):
				pool.append(id)
	return pool[randi() % pool.size()]

func _update_fishing(delta: float) -> void:
	if fishing.is_empty():
		return
	var lp := local_player()
	if lp == null:
		return
	fishing["t"] = float(fishing["t"]) - delta
	var pos: Vector3 = fishing["pos"]
	match str(fishing["state"]):
		"cast":
			if fishing["t"] <= 0.0:
				lp.rig.fishing = true
				bobber.visible = true
				line_mesh.visible = true
				burst(pos, Color(0.8, 0.93, 1.0), 8, 1.8)
				Suara.sfx("cebur", -7.0, 0.05, 1.3)
				fishing["state"] = "wait"
				fishing["t"] = randf_range(1.6, 4.6)
				ui.fish_prompt("Tunggu sampai pelampung tenggelam...")
		"wait":
			bobber.position = pos + Vector3(0, sin(Time.get_ticks_msec() * 0.003) * 0.05, 0)
			if fishing["t"] <= 0.0:
				fishing["state"] = "bite"
				fishing["t"] = 1.5
				burst(pos, Color(0.85, 0.95, 1.0), 12, 2.4)
				ui.fish_prompt("Ada yang menarik! Ketuk!", true)
				Suara.sfx("umpan")
				Input.vibrate_handheld(60)
		"bite":
			bobber.position = pos + Vector3(0, -0.16 + sin(Time.get_ticks_msec() * 0.03) * 0.06, 0)
			if fishing["t"] <= 0.0:
				stop_fishing("Ikannya lepas. Coba lagi!")
		"reel":
			bobber.position = pos + Vector3(sin(Time.get_ticks_msec() * 0.008) * 0.4, -0.08, cos(Time.get_ticks_msec() * 0.006) * 0.3)
	if line_mesh.visible:
		var a := lp.rig.tool_tip()
		var b := bobber.position + Vector3(0, 0.08, 0)
		if a.distance_to(b) > 0.1:
			line_mesh.global_position = (a + b) * 0.5
			line_mesh.look_at(b, Vector3.UP)
			line_mesh.scale = Vector3(1, 1, a.distance_to(b))

## Ketukan pemain saat memancing
func fish_tap() -> void:
	match str(fishing.get("state", "")):
		"wait":
			stop_fishing("Terlalu cepat. Tunggu pelampungnya tenggelam.")
		"bite":
			var id := _pick_fish(str(fishing["where"]))
			fishing["state"] = "reel"
			fishing["fish"] = id
			ui.start_reel(int(Content.FISH[id]["rare"]))

func reel_done(ok: bool) -> void:
	if fishing.is_empty():
		return
	if not ok:
		stop_fishing("Ikannya lolos!")
		return
	var id := str(fishing["fish"])
	var pos: Vector3 = fishing["pos"]
	var isnew := not GameState.flags.has("fk_" + id)
	GameState.flags["fk_" + id] = true
	GameState.add_item(id, 1)
	pop_item(id, pos + Vector3(0, 0.2, 0))
	burst(pos, Color(0.85, 0.95, 1.0), 16, 3.0)
	Suara.sfx("cebur")
	Suara.sfx("dapat_ikan")
	stop_fishing("")
	local_player().rig.act("cheer")
	GameState.notify(("Jenis baru! " if isnew else "Dapat ") + Content.item_name(id), Color(0.7, 0.95, 1.0))
	GameState.bump("fish:" + id, 1)
	GameState.bump("fish_" + str(Content.FISH[id]["where"]), 1)
	GameState.bump("fish_total", 1)

func stop_fishing(msg: String) -> void:
	fishing = {}
	bobber.visible = false
	line_mesh.visible = false
	var lp := local_player()
	if lp:
		lp.frozen = false
		lp.rig.fishing = false
	ui.end_fishing()
	if msg != "":
		Suara.sfx("gagal", -4.0)
		GameState.notify(msg, Color(1, 0.9, 0.75))

# ===========================================================================
# Dialog warga
# ===========================================================================
func talk_to_npc(id: String) -> void:
	var def: Dictionary = Content.NPCS[id]
	var lines: Array = []
	var first := not GameState.flags.has("talk_" + id)
	_talk_id = id
	npcs[id].talking = true
	npcs[id].rig.act("talk")
	var lp := local_player()
	lp.face_to(npcs[id].global_position)
	lp.talk_begin(npcs[id])
	if first:
		lines.append([id, def["intro"]])
	if not GameState.daily.has("chat_" + id):
		GameState.daily["chat_" + id] = true
		GameState.add_friend(id, 15)
	var tale := GameState.on_talk(id)
	lines.append_array(tale)
	if GameState.pending_heart_event == id:
		GameState.pending_heart_event = ""
		var evs: Dictionary = Content.HEART_EVENTS.get(id, {})
		var best := 0
		for th in evs:
			if GameState.friendship(id) >= int(th):
				best = maxi(best, int(th))
		if best > 0:
			lines.append(["", evs[best][0]])
			lines.append([id, str(evs[best][1]).trim_prefix("\"").trim_suffix("\"")])
	if GameState.spouse == id and not GameState.daily.has("sayang"):
		GameState.daily["sayang"] = true
		var g: String = ["sup", "kue", "ramuan", "sup_ikan"][GameState.day % 4]
		GameState.add_item(g, 1)
		lines.append([id, "Sebelum berangkat, bawa ini dulu. %s, masih hangat." % Content.item_name(g)])
	if lines.is_empty():
		var pool: Array = (def["chat"].get(GameState.season_key(), []) as Array).duplicate()
		var bh := -1
		var hl := ""
		for th in def["heart"]:
			if GameState.friendship(id) >= int(th) and int(th) > bh:
				bh = int(th)
				hl = str(def["heart"][th])
		if hl != "":
			pool.append(hl)
		if GameState.weather_kind() == "rain":
			pool.append("Hujan begini, tanamanmu pasti senang. Tidak perlu disiram hari ini.")
		var n := int(GameState.counters.get("chat_n_" + id, 0))
		GameState.counters["chat_n_" + id] = n + 1
		lines.append([id, pool[n % pool.size()]])
	ui.show_dialogue(lines, npc_choices(id))

func npc_choices(id: String) -> Array:
	var def: Dictionary = Content.NPCS[id]
	var out: Array = []
	for q in GameState.deliverable(id):
		var p := GameState.quest_progress(q)
		var ok := int(p[0]) >= int(p[1])
		out.append({"text": "Serahkan: %s (%s)" % [q["title"], need_text(q["target"])], "cmd": "deliver:" + str(q["id"]), "off": not ok, "hot": ok})
	if id == "rina":
		out.append({"text": "Buka toko", "cmd": "shop"})
	if id == "yanto" and GameState.quests_done.has("d04"):
		out.append({"text": "Beli sapi (2500g) · punya %d/6" % GameState.cows, "cmd": "cow", "off": GameState.money < 2500 or GameState.cows >= 6})
	for sd in [["sekar", "w07", "benih_kopi", 90], ["nilam", "i06", "benih_nanas", 110]]:
		if id == sd[0] and GameState.quests_done.has(sd[1]):
			out.append({"text": "Beli 3 %s (%dg)" % [Content.item_name(sd[2]), sd[3] * 3], "cmd": "buy:%s:3:%d" % [sd[2], sd[3] * 3], "off": GameState.money < sd[3] * 3})
	if id == "yanto" and GameState.quests_done.has("u01"):
		out.append({"text": "Adopsi hewan", "cmd": "adopt"})
	if id == "bima" and GameState.quests_done.has("q10"):
		out.append({"text": "Lihat perabot rumah", "cmd": "furni"})
	if id == "arif":
		out.append({"text": "Tingkatkan alat", "cmd": "tools"})
	if bool(def["romance"]) and GameState.spouse == "" and GameState.hearts(id) >= 10 and GameState.has_item("cincin"):
		out.append({"text": "Lamar %s dengan cincin" % def["name"], "cmd": "marry:" + id, "hot": true})
	var sel := GameState.selected_item()
	if sel != "" and GameState.has_item(sel) and not Content.TOOLS.has(sel) and not sel.begins_with("benih_") and not sel in ["ayam", "cincin", "pecahan"]:
		var given: bool = GameState.daily.has("gift_" + id)
		out.append({"text": "Beri hadiah: %s" % Content.item_name(sel) if not given else "Sudah memberi hadiah hari ini", "cmd": "gift:%s:%s" % [id, sel], "off": given})
	out.append({"text": "Sampai nanti", "cmd": "close"})
	return out

func need_text(d: Dictionary) -> String:
	var parts := []
	for k in d:
		parts.append("%s %d/%d" % [Content.item_name(str(k)), mini(GameState.count_item(str(k)), int(d[k])), int(d[k])])
	return ", ".join(parts)

func dialogue_closed() -> void:
	if _talk_id != "" and npcs.has(_talk_id):
		npcs[_talk_id].talking = false
	_talk_id = ""
	var lp := local_player()
	if lp:
		lp.talk_end()

func _upgrade_cost(tier: int) -> Dictionary:
	return {"money": 500, "besi": 5} if tier == 2 else {"money": 2500, "emas": 5, "permata": 1}

func _cost_str(cost: Dictionary) -> String:
	var parts := []
	for k in cost:
		parts.append("%dg" % int(cost[k]) if k == "money" else "%s x%d" % [Content.item_name(str(k)), int(cost[k])])
	return ", ".join(parts)

func _can_pay(cost: Dictionary) -> bool:
	for k in cost:
		if (GameState.money if k == "money" else GameState.count_item(str(k))) < int(cost[k]):
			return false
	return true

func _pay(cost: Dictionary) -> bool:
	if not _can_pay(cost):
		GameState.notify("Masih kurang: %s" % _cost_str(cost), Color(1, 0.65, 0.5))
		return false
	for k in cost:
		if k == "money":
			GameState.spend_money(int(cost[k]))
		else:
			GameState.remove_item(str(k), int(cost[k]))
	return true

func _tool_menu() -> void:
	var ch: Array = []
	for t in ["cangkul", "kaleng", "kapak", "linggis"]:
		var tier := int(GameState.tool_tier.get(t, 1))
		if GameState.has_item(t) and tier < 3:
			var cost := _upgrade_cost(tier + 1)
			ch.append({"text": "%s ke level %d (%s)" % [Content.TOOLS[t]["name"], tier + 1, _cost_str(cost)], "cmd": "up:%s:%d" % [t, tier + 1], "off": not _can_pay(cost)})
	ch.append({"text": "Tidak jadi", "cmd": "close"})
	ui.show_dialogue([["arif", "Level 2 bekerja lebih cepat. Cangkul dan penyiram langsung tiga petak, dan level 3 sembilan petak."]], ch)

# ===========================================================================
# Menu tempat
# ===========================================================================
func open_bin_menu() -> void:
	ui.toggle_panel("sell")

# ---------------------------------------------------------------------------
# Masuk & keluar bangunan
# ---------------------------------------------------------------------------
const DOORS := {"rumah": Vector3(62, 0, 67.4), "toko": Vector3(-32, 0, -0.6), "balai": Vector3(14, 0, -12.6)}

func room(id: String) -> Interior:
	if not rooms.has(id):
		var r := Interior.new()
		add_child(r)
		r.build(id)
		rooms[id] = r
	return rooms[id]

func _fade(fn: Callable) -> void:
	dismount()
	cutscene = "pintu"
	Suara.sfx("pintu", -5.0)
	ui._sync_block()
	if DisplayServer.get_name() != "headless":
		await ui.fade_door(0.0, 1.0)
	fn.call()
	_slow = 0.0
	_update_sky()
	if DisplayServer.get_name() != "headless":
		await ui.fade_door(1.0, 0.0)
	cutscene = ""
	ui._sync_block()

func enter_room(id: String) -> void:
	if inside != "" or cutscene != "":
		return
	await _fade(func():
		var r := room(id)
		r.rebuild()       # isi, bintang bundle, dan langit di jendela mengikuti keadaan sekarang
		var lp := local_player()
		inside = id
		if id == "toko":
			npcs["rina"].stand_in(r)
		_move_player(r.entry(), PI, 0.0)
		lp.cam_dist = 5.2 if id != "balai" else 6.4
		lp.cam_pitch = 0.62
		GameState.flags["masuk_" + id] = true
		GameState.check_quests.call_deferred())

func exit_room() -> void:
	if inside == "" or cutscene != "":
		return
	await _fade(func(): _leave_room(inside))

func _leave_room(id: String) -> void:
	cancel_piece()
	stand_up()
	decor_mode = false
	npcs["rina"].room = null
	inside = ""
	var p: Vector3 = DOORS[id]
	_move_player(at(p.x, p.z, 0.15), 0.0, PI + 0.4)
	local_player().cam_dist = 5.6
	local_player().cam_pitch = 0.42

func _move_player(p: Vector3, face: float, yaw: float) -> void:
	var lp := local_player()
	lp.global_position = p
	lp.velocity = Vector3.ZERO
	lp.visual.rotation.y = face
	lp.cam_yaw = yaw
	lp.cam_pivot.global_position = p + Vector3(0, 1.35, 0)

func open_bed_menu() -> void:
	var tired := GameState.energy < 15.0
	var early := GameState.hour < 17.0 and not tired
	var ch: Array = [{"text": "Tidur sampai pagi" if not early else "Tidur (mulai jam 17)", "cmd": "sleep", "off": early}]
	if MultiplayerManager.mode == "offline":
		ch.append({"text": "Simpan game", "cmd": "save"})
	ch.append({"text": "Tidak jadi", "cmd": "close"})
	var n := mini(GameState.furni.size(), 20)
	ui.show_dialogue([["Ranjang", "Selimutnya masih hangat oleh matahari." + (" Rumah yang nyaman memberimu +%d energi tiap pagi." % n if n > 0 else "")]], ch)

func open_decor_menu() -> void:
	var ch: Array = [{"text": "Pasang perabot", "cmd": "decor"}, {"text": "Pindahkan perabot", "cmd": "decor_mode", "off": GameState.furni.is_empty()}]
	if GameState.house_level < 3:
		var cost := _house_cost(GameState.house_level + 1)
		ch.append({"text": "Perbesar rumah ke level %d (%s)" % [GameState.house_level + 1, _cost_str(cost)], "cmd": "house_up", "off": not _can_pay(cost)})
	ch.append({"text": "Tutup", "cmd": "close"})
	ui.show_dialogue([["Meja Kerja", "Denah rumah, contoh cat, dan pensil yang ujungnya digigit seseorang. Rumah level %d." % GameState.house_level]], ch)

# ---------------------------------------------------------------------------
# Perabot
# ---------------------------------------------------------------------------
func _send_furni() -> void:
	MultiplayerManager.do_action("furni", {"l": GameState.furni, "w": GameState.wall_style, "f": GameState.floor_style})
	GameState.counters["nyaman"] = maxi(int(GameState.counters.get("nyaman", 0)), GameState.furni.size())
	GameState.check_quests()

func start_piece(fid: String, rot: int = 0, from: Array = []) -> void:
	cancel_piece()
	if inside != "rumah" or (from.is_empty() and not GameState.remove_item(fid, 1)):
		return
	var n := Node3D.new()
	n.add_child(Models.node(Furni.mesh(fid)))
	rooms["rumah"].add_child(n)
	placing = {"id": fid, "rot": rot, "node": n, "ok": false}
	_update_piece()

func lift_piece(i: int) -> void:
	var it: Array = GameState.furni[i]
	GameState.furni.remove_at(i)
	_send_furni()
	rooms["rumah"].rebuild()
	start_piece(str(it[0]), int(it[3]), it)

func _update_piece() -> void:
	if placing.is_empty():
		return
	var lp := local_player()
	var r: Interior = rooms["rumah"]
	var fid := str(placing["id"])
	var size: Array = Furni.LIST[fid]["size"]
	var p := lp.global_position + lp.facing() * (0.75 + maxf(size[0], size[1]) * 0.5) - r.position
	var s := r.snap(fid, p.x, p.z, int(placing["rot"]))
	var n: Node3D = placing["node"]
	n.position = n.position.lerp(Vector3(s[0], float(Furni.LIST[fid].get("wall", 0.0)) + 0.03, s[1]), 0.4) if placing["ok"] or n.position != Vector3.ZERO else Vector3(s[0], 0.03, s[1])
	n.rotation.y = lerp_angle(n.rotation.y, int(s[2]) * PI * 0.5, 0.35)
	placing["spot"] = s
	placing["ok"] = s[3]
	(n.get_child(0) as MeshInstance3D).transparency = 0.0 if s[3] else 0.6

func rotate_piece() -> void:
	if not placing.is_empty():
		placing["rot"] = (int(placing["rot"]) + 1) % 4

func drop_piece() -> void:
	if placing.is_empty() or not placing["ok"]:
		return
	var s: Array = placing["spot"]
	GameState.furni.append([placing["id"], s[0], s[1], s[2]])
	placing["node"].queue_free()
	placing = {}
	rooms["rumah"].rebuild()
	burst(rooms["rumah"].position + Vector3(s[0], 0.2, s[1]), Color(0.95, 0.88, 0.7), 10, 1.6)
	Suara.sfx("taruh", -3.0)
	GameState.bump("furni_placed", 1)
	_send_furni()

func cancel_piece() -> void:
	if placing.is_empty():
		return
	GameState.add_item(str(placing["id"]), 1)
	placing["node"].queue_free()
	placing = {}

func sit_on(i: int) -> void:
	var lp := local_player()
	var it: Array = GameState.furni[i]
	lp.carrier = rooms["rumah"].pieces[i]
	lp.carrier_off = Vector3(0, float(Furni.LIST[str(it[0])]["sit"]) - 0.4, 0.04)
	lp.sit = true

func stand_up() -> void:
	var lp := local_player()
	if lp == null or lp.carrier == null or cutscene == "sail":
		return
	var c := lp.carrier
	lp.carrier = null
	lp.sit = false
	lp.carrier_off = Vector3(0, 0.12, -0.55)
	if is_instance_valid(c):
		lp.global_position = c.to_global(Vector3(0, 0.05, 0.75))
	lp.velocity = Vector3.ZERO

func use_radio() -> void:
	var ch: Array = []
	for t in Suara.TRACKS:
		if t != "tema" or GameState.flags.has("tamat"):
			ch.append(t)
	var i := ch.find(Suara.radio if Suara.radio != "" else "rumah")
	Suara.radio = ch[(i + 1) % ch.size()]
	Suara.music(Suara.radio)
	Suara.sfx("klik")
	GameState.notify("Radio: %s" % Suara.TRACKS[Suara.radio], Color(1, 0.92, 0.75))

func open_house_menu() -> void:
	var ch: Array = []
	var tired := GameState.energy < 15.0
	ch.append({"text": "Tidur sampai pagi" if GameState.hour >= 17.0 or tired else "Tidur (mulai jam 17)", "cmd": "sleep", "off": GameState.hour < 17.0 and not tired})
	if GameState.flags.has("dapur"):
		ch.append({"text": "Dapur & Kerajinan", "cmd": "craft"})
	if GameState.house_level < 3:
		var cost := _house_cost(GameState.house_level + 1)
		ch.append({"text": "Perbesar rumah ke level %d (%s)" % [GameState.house_level + 1, _cost_str(cost)], "cmd": "house_up", "off": not _can_pay(cost)})
	if MultiplayerManager.mode == "offline":
		ch.append({"text": "Simpan game", "cmd": "save"})
	ch.append({"text": "Tutup", "cmd": "close"})
	ui.show_dialogue([["Rumah", "Rumahmu level %d. Lantainya masih berderit di papan ketiga." % GameState.house_level]], ch)

## Rumah membesar: perabot yang menempel dinding ikut bergeser ke dinding baru
func _grow_room() -> void:
	var r: Interior = room("rumah")
	var ow := r.w
	var od := r.d
	r.rebuild()
	for it in GameState.furni:
		if Furni.LIST.get(str(it[0]), {}).has("wall"):
			if int(it[3]) == 0:
				it[2] = -r.d * 0.5 + 0.03
			else:
				it[1] = (-1.0 if int(it[3]) == 1 else 1.0) * (r.w * 0.5 - 0.03)
	if ow != r.w or od != r.d:
		r.rebuild()

func _house_cost(lvl: int) -> Dictionary:
	match lvl:
		1: return {"money": 3000, "kayu": 40}
		2: return {"money": 9000, "kayu": 80, "batu": 40, "besi": 10}
	return {"money": 25000, "kayu": 150, "batu": 80, "emas": 10}

func open_coop_menu() -> void:
	_animal_menu("Kandang Ayam", "Ayam", GameState.chickens, GameState.chickens_fed, "feed", "Belum ada ayam. Rina menjualnya di toko.")

func open_barn_menu() -> void:
	_animal_menu("Kandang Sapi", "Sapi", GameState.cows, GameState.cows_fed, "feedc", "Belum ada sapi. Tanya Yanto kalau sudah akrab.")

func _animal_menu(title: String, kind: String, n: int, fed: bool, cmd: String, none: String) -> void:
	if n == 0:
		ui.show_dialogue([[title, none]], [{"text": "Tutup", "cmd": "close"}])
		return
	ui.show_dialogue([[title, "%s: %d. %s" % [kind, n, "Semua sudah kenyang." if fed else "Mereka menatapmu penuh harap."]]], [
		{"text": "Sudah diberi pakan" if fed else "Beri 1 Pakan (punya %d)" % GameState.count_item("pakan"), "cmd": cmd, "off": fed or not GameState.has_item("pakan")},
		{"text": "Tutup", "cmd": "close"}])

func use_kuil() -> void:
	if not GameState.wflags.has("kuil"):
		ui.show_dialogue([["Kuil", "Batu-batu ini dingin. Ada lekukan kosong di altar, seperti menunggu sesuatu."]], [{"text": "Tutup", "cmd": "close"}])
	elif bool(GameState.bundles.get("b_sunga", false)):
		ui.show_dialogue([["Kuil", "Kristalnya berdenyut pelan. Tanamanmu tumbuh lebih cepat berkat sungai."]], [{"text": "Menunduk", "cmd": "close"}])
	else:
		ui.show_dialogue([["Kuil", "Altar menunggu 2 Marigold dan 2 Mawar."]], [
			{"text": "Persembahkan bunga", "cmd": "deliver_sunga", "off": not GameState.can_deliver_bundle("b_sunga")},
			{"text": "Tutup", "cmd": "close"}])

const FEST_GAME := {"f_bunga": ["tangkap", ["marigold", "mawar", "aster", "crocus"]], "f_panas": ["kentongan"], "f_lomba": ["karung"],
	"f_salju": ["tangkap", ["kue", "sup", "roti", "madu"]], "f_tahun": ["kentongan"], "f_pasar": ["karung"]}
const PRIZE := [50, 300, 800, 1500]
var game: MiniGame

func start_game(fid: String) -> void:
	var gm: Array = FEST_GAME.get(fid, ["karung"])
	game = MiniGame.new()
	game.setup(gm[0], gm[1] if gm.size() > 1 else [])
	game.finished.connect(_game_done)
	cutscene = "lomba"
	ui._sync_block()
	ui.add_child(game)

## Hadiah dibayar selisihnya kalau medali hari ini naik, jadi boleh mengulang sesukanya
func _game_done(kind: String, score: int, medal: int) -> void:
	cutscene = ""
	game = null
	ui._sync_block()
	var old := int(GameState.daily.get("mg_" + kind, -1))
	var pay: int = PRIZE[medal] - (PRIZE[old] if old >= 0 else 0)
	GameState.daily["mg_" + kind] = maxi(old, medal)
	GameState.flags["main_lomba"] = true
	GameState.counters["skor_" + kind] = maxi(score, int(GameState.counters.get("skor_" + kind, 0)))
	if pay > 0:
		GameState.add_money(pay)
		GameState.notify("%s! +%dg" % [MiniGame.MEDAL[medal], pay], Color(1.0, 0.9, 0.45))
	if medal > 0 and old < medal:
		GameState.bump("medali", 1)
	if medal == 3:
		if not GameState.flags.has("piala"):
			GameState.flags["piala"] = true
			GameState.add_item("fr_piala", 1)
		if int(GameState.counters.get("emas_" + kind, 0)) == 0:
			GameState.counters["emas_" + kind] = 1
	local_player().rig.act("cheer" if medal > 0 else "wave")
	for id in npcs:
		if npcs[id].party():
			npcs[id].rig.act("cheer")
	GameState.check_quests()

func use_festival() -> void:
	var fs := GameState.current_festivals()
	if fs.is_empty():
		return
	var f: Dictionary = fs[0]
	var gm: Array = FEST_GAME.get(str(f["id"]), ["karung"])
	var play := {"text": "Ikut lomba: %s" % MiniGame.INFO[gm[0]][0], "cmd": "lomba:" + str(f["id"]), "hot": true}
	if GameState.flags.has("fdone_%s_%d_%d" % [f["id"], GameState.year(), GameState.season_idx()]):
		ui.show_dialogue([[f["name"], "Kamu sudah ikut merayakan. Musiknya masih terdengar, dan lombanya masih dibuka."]], [play, {"text": "Tutup", "cmd": "close"}])
		return
	var ch: Array = [play]
	if str(f["id"]) == "f_lomba":
		ch.append({"text": "Ikut lomba panen (panen musim ini: %d, butuh 25)" % int(GameState.counters.get("harvest_season", 0)), "cmd": "fest:f_lomba:win"})
	ch.append({"text": "Ikut merayakan", "cmd": "fest:%s:fun" % f["id"]})
	ch.append({"text": "Nanti saja", "cmd": "close"})
	ui.show_dialogue([[f["name"], str(f["desc"])]], ch)

# ===========================================================================
# Perintah dari dialog
# ===========================================================================
func handle_cmd(cmd: String) -> void:
	var a := cmd.split(":")
	ui.close_dialogue()
	match a[0]:
		"shop": ui.toggle_panel("shop")
		"craft": ui.toggle_panel("craft")
		"tools": _tool_menu()
		"sleep": request_sleep()
		"decor": ui.toggle_panel("decor")
		"adopt": ui.toggle_panel("adopsi")
		"lomba": start_game(a[1])
		"furni": ui.toggle_panel("furni")
		"decor_mode":
			decor_mode = true
			GameState.notify("Dekati perabot lalu tekan Angkat. Tekan Selesai kalau sudah.", Color(1, 0.95, 0.8))
		"buy":
			if GameState.spend_money(int(a[3])):
				GameState.add_item(a[1], int(a[2]))
		"boat": sail(a[1] == "isle")
		"save":
			GameState.notify("Game tersimpan." if GameState.save_game() else "Gagal menyimpan. Cek ruang penyimpanan HP.", Color(0.7, 1, 0.7))
		"deliver":
			var q := Story.def(a[1])
			var say := GameState.deliver_quest(a[1])
			npcs[q["to"]].rig.act("cheer")
			local_player().rig.act("give")
			if not say.is_empty():
				_talk_id = str(q["to"])
				npcs[_talk_id].talking = true
				ui.show_dialogue(say, [])
		"gift":
			if GameState.give_gift(a[1], a[2]):
				var taste := Content.is_gift_like(a[1], a[2])
				local_player().rig.act("give")
				npcs[a[1]].rig.act("cheer" if taste == 2 else "talk")
				burst(npcs[a[1]].global_position + Vector3(0, 1.9, 0), Color(1, 0.5, 0.65), 6 + taste * 5, 1.6)
				ui.show_dialogue([[a[1], ["Oh... ini. Terima kasih, ya. Kusimpan... di suatu tempat.", "Untukku? Terima kasih. Baik sekali.", "Kok kamu tahu aku suka ini? Terima kasih banyak!"][taste]]], [])
		"cow":
			if GameState.cows < 6 and GameState.spend_money(2500):
				GameState.cows += 1
				MultiplayerManager.do_action("cows", {"v": GameState.cows})
				GameState.notify("Seekor sapi baru menunggu di kandang timur!", Color(1, 0.95, 0.8))
				GameState.check_quests()
		"feed", "feedc":
			if GameState.remove_item("pakan", 1):
				if a[0] == "feed":
					GameState.chickens_fed = true
					MultiplayerManager.do_action("fed", {"v": 1})
				else:
					GameState.cows_fed = true
					MultiplayerManager.do_action("cfed", {"v": 1})
				GameState.notify("Semua kenyang. Hasilnya besok pagi.", Color(1, 0.92, 0.65))
		"house_up":
			var next := GameState.house_level + 1
			if next <= 3 and _pay(_house_cost(next)):
				GameState.house_level = next
				MultiplayerManager.do_action("house", {"v": next})
				_rebuild_house()
				if inside == "rumah":
					_grow_room()
				GameState.check_quests()
				Suara.sfx("naik")
				GameState.notify("Rumahmu sekarang level %d!" % next, Color(0.7, 1, 0.7))
		"up":
			var tier := int(a[2])
			if int(GameState.tool_tier.get(a[1], 1)) == tier - 1 and _pay(_upgrade_cost(tier)):
				GameState.tool_tier[a[1]] = tier
				if a[1] == "kapak":
					GameState.flags["axe_t2"] = true
				elif a[1] == "linggis":
					GameState.flags["pick_t2"] = true
				Suara.sfx("naik")
				GameState.notify("%s naik ke level %d!" % [Content.TOOLS[a[1]]["name"], tier], Color(0.7, 0.95, 1))
				GameState.check_quests()
		"marry":
			GameState.marry(a[1])
			npcs[a[1]].rig.act("cheer")
			burst(npcs[a[1]].global_position + Vector3(0, 2.0, 0), Color(1, 0.5, 0.65), 30, 3.0)
			ui.show_dialogue([[a[1], "Iya. Iya! Aku sudah latihan menjawab ini, tapi tetap saja gemetar."], ["", "Lonceng balai desa berbunyi. Mulai besok, rumah di tenggara punya dua cangkir di meja."]], [])
		"deliver_sunga":
			if GameState.deliver_bundle("b_sunga"):
				burst(at(-94, -34, 2.5), Color(0.5, 1.0, 0.9), 30, 4.0)
		"fest":
			_do_festival(a[1], a[2])

func _do_festival(fid: String, mode: String) -> void:
	for f in Content.FESTIVALS:
		if str(f["id"]) != fid:
			continue
		var key := "fdone_%s_%d_%d" % [fid, GameState.year(), GameState.season_idx()]
		if GameState.flags.has(key):
			return
		GameState.flags[key] = true
		var reward := int(f["rm"])
		var text := "Kamu menari, makan, dan tertawa sampai kakimu pegal."
		if mode == "win":
			if int(GameState.counters.get("harvest_season", 0)) >= 25:
				reward += 3000
				GameState.flags["menang_lomba"] = true
				text = "Juri mengangkat labumu tinggi-tinggi. Juara satu!"
			else:
				reward += 500
				text = "Juara tiga. Hasil panenmu belum cukup banyak, tapi semua orang bertepuk tangan paling keras untukmu."
		if reward > 0:
			GameState.add_money(reward)
		for k in f["ri"]:
			GameState.add_item(str(k), int(f["ri"][k]))
		for id in Content.NPCS:
			GameState.add_friend(str(id), 20)
		local_player().rig.act("cheer")
		GameState.check_quests()
		ui.show_dialogue([[f["name"], text + (" +%dg" % reward if reward > 0 else "")]], [])

# ===========================================================================
# Tidur & hari baru
# ===========================================================================
func request_sleep() -> void:
	if MultiplayerManager.mode == "client":
		MultiplayerManager.request_sleep()
	else:
		host_sleep()

func host_sleep(reason: String = "") -> void:
	if _sleeping:
		return
	_sleeping = true
	action_held = false
	if not fishing.is_empty():
		stop_fishing("")
	Suara.sfx("tidur")
	dismount()
	if ui and DisplayServer.get_name() != "headless":
		await ui.fade_night(reason)
	GameState.advance_day_from_host()
	var lp := local_player()
	if lp and inside == "rumah":
		var hr: Interior = rooms["rumah"]
		stand_up()
		_move_player(hr.position + Vector3(-hr.w * 0.5 + 2.3, 0.05, -hr.d * 0.5 + 1.6), 0.6, 0.0)
	elif lp:
		if inside != "":
			_leave_room(inside)
		if lp.carrier == null:
			_move_player(at(62, 67.6, 0.15), 0.0, 0.6)
	if MultiplayerManager.mode == "offline":
		GameState.save_game()
	elif MultiplayerManager.mode == "host":
		MultiplayerManager.broadcast_day()
	_sleeping = false
	Suara.sfx("pagi")

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED and MultiplayerManager.mode == "offline" and is_inside_tree():
		GameState.save_game()   # aman kalau aplikasi ditutup dari daftar aplikasi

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
			if i >= 0 and i < plot_nodes.size():
				GameState.plots[str(i)] = payload.get("p", {})
				plot_nodes[i].refresh()
				_refresh_soil()
		"tree":
			var ti := int(payload.get("i", -1))
			if ti >= 0 and ti < tree_nodes.size():
				GameState.trees[str(ti)] = payload.get("s", {})
				var alive := int(GameState.trees[str(ti)].get("a", 1)) == 1
				if alive != (not stump_nodes[ti].visible):
					_set_tree(ti, alive, true)
		"rock":
			var ri := int(payload.get("i", -1))
			if ri >= 0 and ri < rock_nodes.size():
				GameState.rocks[str(ri)] = payload.get("s", {})
				_set_rock(ri, int(GameState.rocks[str(ri)].get("a", 1)) == 1)
		"wflag":
			GameState.wflags[str(payload.get("k", ""))] = true
			_update_barriers()
			GameState.check_quests.call_deferred()
		"fed": GameState.chickens_fed = int(payload.get("v", 0)) == 1
		"cfed": GameState.cows_fed = int(payload.get("v", 0)) == 1
		"chickens": GameState.chickens = int(payload.get("v", 0))
		"cows": GameState.cows = int(payload.get("v", 0))
		"house":
			GameState.house_level = clampi(int(payload.get("v", 0)), 0, 3)
			_rebuild_house()
			if rooms.has("rumah"):
				_grow_room()
		"kawan":
			var pid := int(payload.get("p", 0))
			var pn := players_root.get_node_or_null(str(pid)) as PlayerActor
			if pn == null or pn.is_local:
				return
			var o: Dictionary = others.get(pid, {})
			var pk := str(payload.get("k", ""))
			if o.has("pet") and (pk == "" or o["pet"].kind != pk):
				o["pet"].queue_free()
				o.erase("pet")
			if pk != "" and not o.has("pet") and Critter.KINDS.has(pk):
				o["pet"] = _critter(pk, pn.global_position)
				o["pet"].follow = pn
			if int(payload.get("r", 0)) == 1:
				if not o.has("horse"):
					o["horse"] = _critter("kuda", pn.global_position)
				o["horse"].visible = true
				pn.mount = o["horse"]
			elif o.has("horse"):
				pn.mount = null
				o["horse"].visible = false
			others[pid] = o
		"furni":
			GameState.furni = (payload.get("l", []) as Array).duplicate(true)
			GameState.wall_style = int(payload.get("w", 0))
			GameState.floor_style = int(payload.get("f", 0))
			if rooms.has("rumah"):
				rooms["rumah"].rebuild()
		"anim":
			var n := players_root.get_node_or_null(str(int(payload.get("p", 0))))
			if n and not n.is_local:
				n.rig.act(str(payload.get("a", "")))
