class_name NPCActor
extends Node3D
## NPC dengan pergerakan deterministik (sinkron alami tanpa jaringan)
## karena posisinya fungsi dari jam game + hash id.

var npc_id := ""
var body: MeshInstance3D
var head: MeshInstance3D
var label: Label3D
var _phase := 0.0

func setup(id: String) -> void:
	npc_id = id
	_phase = float(hash(id) % 360)

func _ready() -> void:
	var def: Dictionary = Content.NPCS[npc_id]
	var col := Content.col(def["color"])

	body = MeshInstance3D.new()
	var bm := CapsuleMesh.new()
	bm.radius = 0.28
	bm.height = 1.1
	body.mesh = bm
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = col
	bmat.roughness = 0.9
	body.material_override = bmat
	body.position.y = 0.75
	add_child(body)

	head = MeshInstance3D.new()
	var hm := SphereMesh.new()
	hm.radius = 0.24
	hm.height = 0.48
	head.mesh = hm
	var hmat := StandardMaterial3D.new()
	hmat.albedo_color = Color(0.95, 0.8, 0.65)
	hmat.roughness = 0.8
	head.material_override = hmat
	head.position.y = 1.55
	add_child(head)

	# rambut/topi sederhana
	var hat := MeshInstance3D.new()
	var hatm := SphereMesh.new()
	hatm.radius = 0.25
	hatm.height = 0.26
	hat.mesh = hatm
	var hatmat := StandardMaterial3D.new()
	hatmat.albedo_color = col.darkened(0.35)
	hat.material_override = hatmat
	hat.position.y = 1.68
	add_child(hat)

	label = Label3D.new()
	label.text = str(def["name"])
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 40
	label.outline_size = 8
	label.modulate = Color(1, 1, 1, 0.95)
	label.position.y = 2.15
	label.pixel_size = 0.006
	add_child(label)

	if GameState.spouse == npc_id:
		# penanda hati di atas pasangan
		var heart := Label3D.new()
		heart.text = "♥"
		heart.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		heart.font_size = 64
		heart.modulate = Color(1, 0.4, 0.6)
		heart.position.y = 2.5
		heart.pixel_size = 0.006
		add_child(heart)

func _process(_delta: float) -> void:
	var def: Dictionary = Content.NPCS[npc_id]
	var home := Vector2(float(def["home"][0]), float(def["home"][1]))
	var t := GameState.hour
	# siang: jalan lingkar kecil; malam: kembali ke rumah
	var ang := deg_to_rad(_phase + t * 18.0)
	var wander := Vector2(cos(ang), sin(ang)) * 3.5
	var day_pos := Vector2(home.x, home.y) + wander
	var night_blend := clampf((t - 18.5) / 2.0, 0.0, 1.0)
	var final := day_pos.lerp(home, night_blend)
	# pasangan tinggal di rumah pemain
	if GameState.spouse == npc_id:
		var hh: Array = Content.LAYOUT["house"]
		final = Vector2(hh[0], hh[1]) + Vector2(2.5, 1.5)
	position.x = final.x
	position.z = final.y
	# hadap arah gerak
	var ang_f := deg_to_rad(_phase + (t + 0.1) * 18.0)
	var nxt := Vector2(home.x, home.y) + Vector2(cos(ang_f), sin(ang_f)) * 3.5
	var dir := Vector2(nxt.x - position.x, nxt.y - position.z)
	if dir.length_squared() > 0.001 and night_blend < 0.99:
		rotation.y = atan2(dir.x, dir.y)

func nearest_interact_label() -> String:
	var def: Dictionary = Content.NPCS[npc_id]
	return "Sapa %s" % def["name"]

func world_pos() -> Vector3:
	return global_position
