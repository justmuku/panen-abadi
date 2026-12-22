extends Node3D
## Latar menu utama: potongan kecil desa saat sore, dengan petani melambai.

var _blades: Node3D
var _cam: Camera3D
var _t := 0.0
var _rigs: Array = []

func _ready() -> void:
	RenderingServer.global_shader_parameter_set("leaf_tint", Color(0.42, 0.66, 0.22))
	RenderingServer.global_shader_parameter_set("grass_tint", Color(0.36, 0.56, 0.2))
	RenderingServer.global_shader_parameter_set("snow_amount", 0.0)
	RenderingServer.global_shader_parameter_set("night_glow", 0.55)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(1.0, 0.77, 0.55)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.85, 0.78, 0.92)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 1.6
	env.fog_enabled = true
	env.fog_light_color = Color(1.0, 0.77, 0.55)
	env.fog_density = 0.011
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.52, 0.95, 0)
	sun.light_color = Color(1.0, 0.82, 0.6)
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 40.0
	sun.shadow_normal_bias = 1.6
	add_child(sun)
	var k := MeshKit.new(3)
	k.tube([[Vector3(0, -2, 0), 60, 60, Color(0.42, 0.6, 0.3)], [Vector3(0, 0, 0), 60, 60, Color(0.56, 0.72, 0.36)]], 40)
	for i in 5:
		k.ball(Vector3(-50 + i * 25, -6, -48 - (i % 2) * 8), Vector3(24, 15 + (i % 3) * 3, 14), Color(0.5, 0.66, 0.38), 8, 14)
	k.quad(Vector3(-2, 0.02, 14), Vector3(1.4, 0.02, 14), Vector3(5.6, 0.02, -3), Vector3(3.8, 0.02, -3), Color(0.83, 0.68, 0.46))
	add_child(Models.node(k.commit(Models.mat())))
	add_child(Models.node(Models.house("pemain1", 8.5, 6.4, 3.5, Color(0.97, 0.9, 0.76), Color(0.8, 0.42, 0.3), {"porch": true, "door_col": Color(0.42, 0.56, 0.42)}), Vector3(4.8, 0, -6.5), -0.18))
	for q in [[0, -3.5, -11.0, 1.2], [1, 13.0, -9.0, 1.3], [3, 16.0, -3.0, 1.1], [2, -10.0, -16.0, 1.4], [2, -14.0, -13.0, 1.1], [0, 20.0, -16.0, 1.5], [5, 11.0, -2.4, 0.9]]:
		add_child(Models.node(Models.tree(q[0]), Vector3(q[1], 0, q[2]), q[1], q[3]))
	add_child(Models.node(Models.prop("windmill"), Vector3(-9.0, 0, -24.0)))
	_blades = Models.node(Models.prop("blades"), Vector3(-9.0, 5.9, -22.0))
	add_child(_blades)
	for i in 5:
		add_child(Models.node(Models.prop("fence"), Vector3(-2.2 + i * 3.0, 0, 4.6)) if i > 1 else Node3D.new())
	var crops := ["kubis", "jagung", "labu", "mawar", "tomat", "wortel"]
	for x in 6:
		for z in 2:
			var p := Vector3(3.6 + x * 1.7, 0.02, 0.9 + z * 1.7)
			var s := MeshInstance3D.new()
			var sk := MeshKit.new(2)
			sk.box(Vector3(0, 0.0, 0), Vector3(1.55, 0.12, 1.55), Color(0.5, 0.35, 0.23))
			s.mesh = sk.commit(Models.mat())
			s.position = p
			add_child(s)
			add_child(Models.node(Models.crop(crops[(x + z * 2) % 6], 3), p + Vector3(0, 0.07, 0)))
	for q in [[{"hat": "caping", "shirt": Color(0.45, 0.68, 0.85), "scarf": Color(0.85, 0.32, 0.27), "pants": Color(0.33, 0.42, 0.62)}, 1.9, 3.4, -0.35], [NPCActor.LOOKS["tejo"], 3.1, 3.9, -0.5]]:
		var r := CharacterRig.new()
		add_child(r)
		r.build(q[0])
		r.position = Vector3(q[1], 0.02, q[2])
		r.rotation.y = q[3]
		_rigs.append(r)
	add_child(Models.node(Models.chicken(Color(0.98, 0.95, 0.9)), Vector3(0.7, 0, 4.4), 0.7))
	_cam = Camera3D.new()
	_cam.fov = 42.0
	_cam.current = true
	add_child(_cam)
	_process(0.0)

func _process(delta: float) -> void:
	_t += delta
	_blades.rotation.z -= delta * 0.6
	_cam.position = Vector3(-1.4 + sin(_t * 0.15) * 0.35, 2.5 + sin(_t * 0.21) * 0.1, 11.8)
	_cam.look_at(Vector3(0.2, 1.9, 0))
	if fmod(_t, 7.0) < delta:
		_rigs[0].act("wave")
	if fmod(_t + 3.0, 6.0) < delta:
		_rigs[1].act("cheer")
