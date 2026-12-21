class_name PlayerActor
extends CharacterBody3D
## Pemain: lokal (kamera+input) atau remote (interpolasi dari jaringan).

const SPEED_WALK := 4.4
const SPEED_RUN := 6.8
const GRAVITY := 18.0
const JUMP_V := 6.5

var peer_id := 1
var pname := "Petani"
var is_local := false
var world_ref: Node = null

var visual: Node3D
var cam_pivot: Node3D
var spring: SpringArm3D
var cam: Camera3D
var name_label: Label3D

var cam_yaw := 0.0
var cam_pitch := 0.32
var move_vec := Vector2.ZERO      # dari joystick (x kanan, y maju)
var sprint_touch := false
var _send_timer := 0.0
var _target_pos := Vector3.ZERO
var _target_yaw := 0.0
var _has_remote_target := false

func setup(id: String, display_name: String, local: bool, p_world: Node) -> void:
	peer_id = int(id)
	pname = display_name
	is_local = local
	world_ref = p_world

func _ready() -> void:
	name = str(peer_id)
	set_multiplayer_authority(peer_id)

	var col := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.32
	shape.height = 1.6
	col.shape = shape
	col.position.y = 0.8
	add_child(col)

	visual = Node3D.new()
	add_child(visual)

	var torso := MeshInstance3D.new()
	var tm := CapsuleMesh.new()
	tm.radius = 0.3
	tm.height = 1.15
	torso.mesh = tm
	var tmat := StandardMaterial3D.new()
	tmat.albedo_color = _shirt_color()
	tmat.roughness = 0.85
	torso.material_override = tmat
	torso.position.y = 0.75
	visual.add_child(torso)

	var head := MeshInstance3D.new()
	var hm := SphereMesh.new()
	hm.radius = 0.26
	hm.height = 0.52
	head.mesh = hm
	var hmat := StandardMaterial3D.new()
	hmat.albedo_color = Color(0.96, 0.8, 0.64)
	hmat.roughness = 0.75
	head.material_override = hmat
	head.position.y = 1.55
	visual.add_child(head)

	# topi jerami kecil khas petani
	var hat := MeshInstance3D.new()
	var hatm := CylinderMesh.new()
	hatm.top_radius = 0.34
	hatm.bottom_radius = 0.34
	hatm.height = 0.08
	hat.mesh = hatm
	var hatmat := StandardMaterial3D.new()
	hatmat.albedo_color = Color(0.85, 0.72, 0.4)
	hat.material_override = hatmat
	hat.position.y = 1.76
	visual.add_child(hat)

	name_label = Label3D.new()
	name_label.text = pname
	name_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	name_label.font_size = 44
	name_label.outline_size = 8
	name_label.pixel_size = 0.006
	name_label.position.y = 2.2
	add_child(name_label)

	if is_local:
		_build_camera()
		_target_pos = global_position

func _shirt_color() -> Color:
	var h: int = abs(hash(pname)) % 360
	var c := Color.from_hsv(float(h) / 360.0, 0.45, 0.75)
	return c

func _build_camera() -> void:
	cam_pivot = Node3D.new()
	cam_pivot.position = Vector3(0, 1.45, 0)
	add_child(cam_pivot)

	spring = SpringArm3D.new()
	spring.spring_length = 4.2
	spring.margin = 0.25
	spring.rotation.x = cam_pitch
	cam_pivot.add_child(spring)

	cam = Camera3D.new()
	cam.current = true
	cam.fov = 62.0
	spring.add_child(cam)
	spring.add_excluded_object(get_rid())

func set_look_delta(dx: float, dy: float) -> void:
	if not is_local:
		return
	var sens := 0.0035
	cam_yaw -= dx * sens
	cam_pitch = clampf(cam_pitch + dy * sens, -0.2, 1.1)

func _unhandled_input(event: InputEvent) -> void:
	if not is_local:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		set_look_delta(event.relative.x, event.relative.y)
	if event.is_action_pressed("interact"):
		interact_pressed()
	elif event.is_action_pressed("tool"):
		tool_pressed()
	elif event.is_action_pressed("jump") and is_on_floor():
		velocity.y = JUMP_V

func interact_pressed() -> void:
	if world_ref:
		world_ref.do_interact()

func tool_pressed() -> void:
	if world_ref:
		world_ref.do_tool()

func _physics_process(delta: float) -> void:
	if is_local:
		_local_move(delta)
		_send_pos(delta)
	else:
		_remote_move(delta)

func _local_move(delta: float) -> void:
	if cam_pivot:
		cam_pivot.rotation.y = cam_yaw
		spring.rotation.x = cam_pitch

	var k := Vector2.ZERO
	if Input.is_action_pressed("move_forward"):
		k.y -= 1
	if Input.is_action_pressed("move_back"):
		k.y += 1
	if Input.is_action_pressed("move_left"):
		k.x -= 1
	if Input.is_action_pressed("move_right"):
		k.x += 1
	if move_vec.length_squared() > 0.05:
		k = move_vec
	k = k.limit_length(1.0)

	var yaw := cam_yaw
	var dir := Vector3.ZERO
	if k.length_squared() > 0.001:
		var fwd := Vector3(-sin(yaw), 0, -cos(yaw))
		var right := Vector3(cos(yaw), 0, -sin(yaw))
		dir = (fwd * -k.y + right * k.x)
		dir = dir.normalized()

	var sprint := Input.is_action_pressed("sprint") or sprint_touch
	var spd := SPEED_RUN if sprint else SPEED_WALK
	velocity.x = dir.x * spd
	velocity.z = dir.z * spd
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	move_and_slide()

	if dir.length_squared() > 0.001:
		var want := atan2(dir.x, dir.z)
		visual.rotation.y = lerp_angle(visual.rotation.y, want, 1.0 - exp(-12.0 * delta))

func _remote_move(delta: float) -> void:
	if _has_remote_target:
		var t := 1.0 - exp(-14.0 * delta)
		global_position = global_position.lerp(_target_pos, t)
		visual.rotation.y = lerp_angle(visual.rotation.y, _target_yaw, t)

func _send_pos(delta: float) -> void:
	if not is_local or MultiplayerManager.mode == "offline":
		return
	_send_timer -= delta
	if _send_timer > 0.0:
		return
	_send_timer = 0.1
	if MultiplayerManager.mode == "client":
		rpc_id(1, "srv_pos", global_position, visual.rotation.y)
	elif MultiplayerManager.mode == "host":
		for pid in MultiplayerManager.ready_ids():
			if pid != peer_id:
				rpc_id(pid, "fwd_pos", peer_id, global_position, visual.rotation.y)

@rpc("any_peer", "unreliable_ordered")
func srv_pos(p: Vector3, y: float) -> void:
	var s := multiplayer.get_remote_sender_id()
	if s != peer_id:
		return
	_target_pos = p
	_target_yaw = y
	_has_remote_target = true
	if MultiplayerManager.mode == "host":
		for pid in MultiplayerManager.ready_ids():
			if pid != peer_id and pid != s:
				rpc_id(pid, "fwd_pos", peer_id, p, y)

@rpc("any_peer", "unreliable_ordered")
func fwd_pos(from_id: int, p: Vector3, y: float) -> void:
	var s := multiplayer.get_remote_sender_id()
	if MultiplayerManager.mode == "client" and s != 1:
		return
	if from_id == peer_id:
		return
	if str(from_id) != name:
		return
	_target_pos = p
	_target_yaw = y
	_has_remote_target = true
