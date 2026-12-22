class_name PlayerActor
extends CharacterBody3D
## Pemain: lokal (kamera + input) atau remote (interpolasi dari jaringan).

const TALK_DIST := 3.7
const TALK_PITCH := 0.2
const SPEED_WALK := 3.2
const SPEED_RUN := 6.4
const GRAVITY := 20.0
const JUMP_V := 7.0
const LOOK := {"hat": "caping", "hair": "short", "scarf": Color(0.85, 0.32, 0.27), "pants": Color(0.33, 0.42, 0.62)}

var peer_id := 1
var pname := "Petani"
var is_local := false
var world_ref: Node = null

var visual: Node3D
var rig: CharacterRig
var cam_pivot: Node3D
var spring: SpringArm3D
var cam: Camera3D
var name_label: Label3D

var cam_yaw := 0.0
var cam_pitch := 0.42
var cam_dist := 5.6
var mount: Critter               # kuda yang ditunggangi
var carrier: Node3D              # perahu yang sedang dinaiki
var carrier_off := Vector3(0, 0.12, -0.55)
var sit := false
var talk_to: Node3D              # lawan bicara: kamera pindah ke samping supaya keduanya terlihat
var _talk_yaw := 0.0
var _talk_mix := 0.0
var move_vec := Vector2.ZERO      # dari joystick, panjang 0..1
var frozen := false               # dialog, panel, memancing
var busy := 0.0                   # sedang melakukan gerakan kerja
var _look_idle := 9.0
var _shake := 0.0
var _send_timer := 0.0
var _target_pos := Vector3.ZERO
var _target_yaw := 0.0
var _has_remote_target := false
var _dust: CPUParticles3D

func setup(id: String, display_name: String, local: bool, p_world: Node) -> void:
	peer_id = int(id)
	pname = display_name
	is_local = local
	world_ref = p_world

func _ready() -> void:
	name = str(peer_id)
	set_multiplayer_authority(peer_id)
	collision_layer = 0
	collision_mask = 3 if is_local else 0
	floor_snap_length = 0.35
	floor_max_angle = deg_to_rad(48)

	var col := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.3
	shape.height = 1.5
	col.shape = shape
	col.position.y = 0.75
	add_child(col)

	visual = Node3D.new()
	add_child(visual)
	rig = CharacterRig.new()
	visual.add_child(rig)
	var look := LOOK.duplicate()
	look["shirt"] = _shirt_color()
	rig.build(look)

	name_label = Label3D.new()
	name_label.text = pname
	name_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	name_label.font = UIKit.font(600)
	name_label.font_size = 40
	name_label.outline_size = 12
	name_label.pixel_size = 0.0052
	name_label.position.y = 2.15
	name_label.visible = not is_local
	add_child(name_label)

	_dust = CPUParticles3D.new()
	_dust.amount = 10
	_dust.lifetime = 0.5
	_dust.emitting = false
	_dust.mesh = world_ref.puff_mesh() if world_ref else null
	_dust.direction = Vector3(0, 1, 0)
	_dust.spread = 60.0
	_dust.initial_velocity_min = 0.3
	_dust.initial_velocity_max = 0.9
	_dust.gravity = Vector3(0, -0.6, 0)
	_dust.scale_amount_min = 0.5
	_dust.scale_amount_max = 1.1
	_dust.color = Color(0.85, 0.75, 0.6)
	_dust.position.y = 0.08
	add_child(_dust)
	if is_local:
		_build_camera()
		_target_pos = global_position

func _shirt_color() -> Color:
	var h: int = abs(hash(pname)) % 360
	return Color.from_hsv(float(h) / 360.0, 0.42, 0.88)

func _build_camera() -> void:
	cam_pivot = Node3D.new()
	cam_pivot.top_level = true
	add_child(cam_pivot)
	cam_pivot.global_position = global_position + Vector3(0, 1.35, 0)
	spring = SpringArm3D.new()
	spring.spring_length = cam_dist
	spring.margin = 0.25
	spring.collision_mask = 1 | 8   # pohon & pagar (lapis 2) tidak mendorong kamera; lapis 8 khusus kamera
	var sp := SphereShape3D.new()
	sp.radius = 0.2
	spring.shape = sp
	cam_pivot.add_child(spring)
	cam = Camera3D.new()
	cam.current = true
	cam.fov = 58.0
	cam.far = 420.0
	cam.near = 0.15
	spring.add_child(cam)
	spring.add_excluded_object(get_rid())

func set_look_delta(dx: float, dy: float) -> void:
	if not is_local:
		return
	var sens := 0.0052 * float(GameState.settings["sens"])
	cam_yaw = wrapf(cam_yaw - dx * sens, -PI, PI)
	cam_pitch = clampf(cam_pitch + dy * sens * 0.75, 0.02, 1.25)
	_look_idle = 0.0

## Mulai bicara: cari sudut samping yang tidak terhalang bangunan
func talk_begin(n: Node3D) -> void:
	talk_to = n
	if cam_pivot == null:
		return
	var a := global_position
	var b := n.global_position
	var line := atan2(a.x - b.x, a.z - b.z)
	var mid := (a + b) * 0.5 + Vector3(0, 1.2, 0)
	var space := get_world_3d().direct_space_state
	var best := -INF
	for off in [0.95, -0.95, 0.6, -0.6, 1.3, -1.3, 0.25, -0.25]:
		var y: float = line + off
		var dir := Vector3(sin(y) * cos(TALK_PITCH), sin(TALK_PITCH), cos(y) * cos(TALK_PITCH))
		var q := PhysicsRayQueryParameters3D.create(mid, mid + dir * (TALK_DIST + 0.4), 1 | 2 | 8, [get_rid()])
		var hit := space.intersect_ray(q)
		var free: float = TALK_DIST + 0.4 if hit.is_empty() else mid.distance_to(hit["position"])
		var sc := free * 2.0 - absf(angle_difference(cam_yaw, y)) * 0.35 - absf(absf(off) - 0.95) * 0.5
		if sc > best:
			best = sc
			_talk_yaw = y

func talk_end() -> void:
	talk_to = null

func zoom(f: float) -> void:
	cam_dist = clampf(cam_dist * f, 3.0, 11.0)

func shake(amt: float) -> void:
	if GameState.settings["shake"]:
		_shake = maxf(_shake, amt)

func jump() -> void:
	if is_on_floor() and not frozen and busy <= 0.0:
		velocity.y = JUMP_V
		puff(6)
		Suara.sfx("lompat", -6.0)

func puff(_n: int = 6) -> void:
	_dust.restart()
	_dust.one_shot = true
	_dust.emitting = true

func face_to(p: Vector3) -> void:
	var d := p - global_position
	if Vector2(d.x, d.z).length() > 0.05:
		create_tween().tween_property(visual, "rotation:y", visual.rotation.y + angle_difference(visual.rotation.y, atan2(d.x, d.z)), 0.12)

func facing() -> Vector3:
	return Vector3(sin(visual.rotation.y), 0, cos(visual.rotation.y))

func _process(delta: float) -> void:
	if not is_local or cam_pivot == null:
		return
	_look_idle += delta
	var tgt := global_position + Vector3(0, 1.35 + (0.75 if mount else 0.0), 0)
	if is_instance_valid(talk_to):
		# titik tengah berdua; kamera digeser turun agar wajah ada di atas kotak dialog
		tgt = (global_position + talk_to.global_position) * 0.5 + Vector3(0, 1.2, 0)
	var pos := cam_pivot.global_position
	pos = pos.lerp(tgt, 1.0 - exp(-16.0 * delta))
	if pos.distance_to(tgt) > 6.0:
		pos = tgt
	_shake = maxf(0.0, _shake - delta * 0.9)
	_footstep()
	cam_pivot.global_position = pos
	_talk_mix = move_toward(_talk_mix, 1.0 if talk_to else 0.0, delta * 2.6)
	var tm := smoothstep(0.0, 1.0, _talk_mix)
	cam_pivot.rotation.y = lerp_angle(cam_yaw, _talk_yaw, tm)
	spring.rotation.x = -lerpf(cam_pitch, TALK_PITCH, tm)
	spring.spring_length = lerpf(spring.spring_length, TALK_DIST if talk_to else cam_dist, 1.0 - exp(-8.0 * delta))
	cam.h_offset = sin(Time.get_ticks_msec() * 0.07) * _shake * 0.25
	cam.v_offset = cos(Time.get_ticks_msec() * 0.09) * _shake * 0.25 - 0.62 * tm

const RIDE_H := 0.83     # tinggi pinggul penunggang di atas posisi berdiri

func _ride(delta: float) -> void:
	var up := 0.0
	if mount and is_instance_valid(mount):
		mount.follow = null
		mount.global_position = global_position
		mount.rotation.y = visual.rotation.y
		var v := Vector2(velocity.x, velocity.z).length() if is_local else _net_speed
		mount.speed = lerpf(mount.speed, v, 1.0 - exp(-8.0 * delta))
		rig.speed = 0.0
		up = RIDE_H + mount.body.position.y
	visual.position.y = lerpf(visual.position.y, up, 1.0 - exp(-14.0 * delta))
	rig.shade.visible = mount == null and world_ref != null and not world_ref.sun.shadow_enabled

var _net_speed := 0.0
var _foot := 0
func _footstep() -> void:
	# satu suara tiap telapak menyentuh tanah
	var k := int(floor((mount._ph if mount else rig.phase) / PI))
	if k == _foot or not is_on_floor() or (mount.speed if mount else rig.speed) < 0.8:
		return
	if mount:
		_foot = k
		Suara.sfx("derap%d" % (k & 1), -8.0, 0.08)
		return
	_foot = k
	var p := global_position
	var kind := "rumput"
	if world_ref.inside != "" or world_ref.terrain.floor_y(p.x, p.z) > world_ref.terrain.ground_y(p.x, p.z) + 0.1:
		kind = "papan"
	elif p.y < -0.45 or (p.z > 96.0 and Vector2(p.x, p.z).distance_to(Terrain.ISLE) > Terrain.ISLE_R - 6.0):
		kind = "pasir"
	elif world_ref.terrain.road_dist(Vector2(p.x, p.z)) < 0.2:
		kind = "tanah"
	Suara.sfx("%s%d" % [kind, randi() % 3], -13.0 if rig.speed < 4.0 else -9.0, 0.1)

func _physics_process(delta: float) -> void:
	rig.sitting = sit
	rig.mounted = mount != null
	if is_local and carrier:
		global_position = carrier.to_global(carrier_off)
		visual.rotation.y = carrier.global_rotation.y
		if world_ref.cutscene == "" and (move_vec.length() > 0.3 or Input.get_vector("move_left", "move_right", "move_forward", "move_back").length() > 0.3):
			world_ref.stand_up()
		rig.speed = 0.0
		rig.airborne = false
		_send_pos(delta)
		return
	if is_local:
		_local_move(delta)
		_send_pos(delta)
	else:
		_remote_move(delta)
	_ride(delta)

func _local_move(delta: float) -> void:
	busy = maxf(0.0, busy - delta)
	var k := Vector2.ZERO
	var run := false
	if not frozen:
		k = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		run = Input.is_action_pressed("sprint")
		if move_vec.length() > 0.08:
			k = move_vec
			run = false
	var amt := minf(k.length(), 1.0)
	var spd := 0.0
	var dir := Vector3.ZERO
	if amt > 0.02:
		var fwd := Vector3(-sin(cam_yaw), 0, -cos(cam_yaw))
		var right := Vector3(cos(cam_yaw), 0, -sin(cam_yaw))
		dir = (fwd * -k.y + right * k.x).normalized()
		# dorong sedikit = jalan, dorong penuh = lari
		if move_vec.length() > 0.08:
			spd = lerpf(1.2, SPEED_WALK, clampf(amt / 0.6, 0.0, 1.0)) if amt < 0.8 else lerpf(SPEED_WALK, SPEED_RUN, (amt - 0.8) / 0.2)
		else:
			spd = SPEED_RUN if run else SPEED_WALK
		if mount:
			spd *= 1.85
		if GameState.energy < 5.0:
			spd *= 0.7
		if busy > 0.0:
			spd *= 0.12
		if GameState.settings["follow"] and _look_idle > 1.0 and move_vec.length() > 0.2:
			cam_yaw = wrapf(cam_yaw - k.x * 1.15 * delta, -PI, PI)
	var want := dir * spd
	var acc := 1.0 - exp(-(13.0 if is_on_floor() else 4.0) * delta)
	velocity.x = lerpf(velocity.x, want.x, acc)
	velocity.z = lerpf(velocity.z, want.z, acc)
	if world_ref:
		var tr: Terrain = world_ref.terrain
		var ahead := 0.45
		if absf(velocity.x) > 0.01 and tr.is_water(global_position.x + signf(velocity.x) * ahead, global_position.z):
			velocity.x = 0.0
		if absf(velocity.z) > 0.01 and tr.is_water(global_position.x, global_position.z + signf(velocity.z) * ahead):
			velocity.z = 0.0
		if global_position.y < tr.ground_y(global_position.x, global_position.z) - 1.5:
			global_position.y = tr.floor_y(global_position.x, global_position.z) + 0.3
			velocity.y = 0.0
	var was_air := not is_on_floor()
	var fall := velocity.y
	if was_air:
		velocity.y -= GRAVITY * delta
	move_and_slide()
	if was_air and is_on_floor() and fall < -4.0:
		puff()
		Suara.sfx("tanah0", -4.0)
	if dir != Vector3.ZERO and busy <= 0.0:
		visual.rotation.y = lerp_angle(visual.rotation.y, atan2(dir.x, dir.z), 1.0 - exp(-13.0 * delta))
	var hv := Vector2(velocity.x, velocity.z).length()
	rig.speed = hv
	rig.airborne = not is_on_floor() and absf(velocity.y) > 2.0 and mount == null

func _remote_move(delta: float) -> void:
	if _has_remote_target:
		var t := 1.0 - exp(-14.0 * delta)
		var old := global_position
		global_position = global_position.lerp(_target_pos, t)
		visual.rotation.y = lerp_angle(visual.rotation.y, _target_yaw, t)
		var v := (global_position - old) / maxf(delta, 0.001)
		rig.speed = lerpf(rig.speed, Vector2(v.x, v.z).length(), 0.3)
		rig.airborne = v.y > 2.0 and mount == null
		_net_speed = lerpf(_net_speed, Vector2(v.x, v.z).length(), 0.3)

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
			if pid != peer_id and pid != s and pid != 1:
				rpc_id(pid, "fwd_pos", peer_id, p, y)

@rpc("any_peer", "unreliable_ordered")
func fwd_pos(from_id: int, p: Vector3, y: float) -> void:
	var s := multiplayer.get_remote_sender_id()
	if MultiplayerManager.mode == "client" and s != 1:
		return
	if from_id == peer_id:
		_target_pos = p
		_target_yaw = y
		_has_remote_target = true
