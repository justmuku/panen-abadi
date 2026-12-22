class_name NPCActor
extends Node3D
## Warga desa. Tujuan ditentukan jadwal jam (sama di semua pemain), lalu berjalan
## lewat jalur yang menghindari rumah, sungai, dan kebun.

const WALK := 1.9
const LOOKS := {
	"kadir": {"hat": "peci", "mustache": true, "old": true, "hair_col": Color(0.75, 0.75, 0.75), "shirt": Color(0.9, 0.86, 0.75), "vest": Color(0.36, 0.42, 0.36), "pants": Color(0.32, 0.3, 0.3), "long_sleeve": true, "stout": 1.14},
	"rina": {"fem": true, "hair": "ponytail", "hair_col": Color(0.42, 0.22, 0.14), "shirt": Color(0.95, 0.6, 0.62), "apron": Color(0.98, 0.95, 0.88), "skirt": true, "skirt_col": Color(0.78, 0.36, 0.42)},
	"dewi": {"fem": true, "hair": "hijab", "hijab": Color(0.55, 0.82, 0.82), "shirt": Color(0.96, 0.97, 0.98), "skirt": true, "skirt_col": Color(0.36, 0.62, 0.66), "hem": 0.16, "long_sleeve": true},
	"bima": {"hair": "short", "hair_col": Color(0.2, 0.13, 0.1), "beard": true, "shirt": Color(0.78, 0.36, 0.26), "apron": Color(0.5, 0.36, 0.23), "pants": Color(0.34, 0.38, 0.5), "stout": 1.18, "scale": 1.07, "skin": Color(0.8, 0.58, 0.42)},
	"arif": {"hair": "short", "hat": "helmet", "shirt": Color(0.42, 0.47, 0.62), "scarf": Color(0.85, 0.45, 0.25), "pants": Color(0.3, 0.29, 0.33), "long_sleeve": true, "skin": Color(0.86, 0.66, 0.5), "scale": 1.03},
	"siti": {"fem": true, "hair": "bun", "old": true, "hair_col": Color(0.82, 0.8, 0.8), "shirt": Color(0.68, 0.54, 0.74), "scarf": Color(0.9, 0.78, 0.55), "skirt": true, "skirt_col": Color(0.5, 0.34, 0.25), "hem": 0.14, "glasses": true, "long_sleeve": true, "scale": 0.94},
	"yanto": {"hair": "short", "hat": "cap", "hat_col": Color(0.4, 0.62, 0.36), "shirt": Color(0.94, 0.8, 0.42), "apron": Color(0.36, 0.48, 0.68), "pants": Color(0.36, 0.48, 0.68), "stout": 1.22, "skin": Color(0.88, 0.68, 0.52)},
	"jaya": {"hair": "bald", "beard": true, "old": true, "hair_col": Color(0.9, 0.9, 0.9), "hat": "cap", "hat_col": Color(0.25, 0.35, 0.5), "shirt": Color(0.93, 0.93, 0.95), "vest": Color(0.25, 0.42, 0.58), "pants": Color(0.55, 0.48, 0.38), "long_sleeve": true, "skin": Color(0.76, 0.54, 0.4)},
	"laras": {"fem": true, "hair": "long", "hair_col": Color(0.15, 0.12, 0.18), "hat": "sunhat", "hat_col": Color(0.95, 0.88, 0.7), "shirt": Color(0.75, 0.66, 0.92), "skirt": true, "skirt_col": Color(0.96, 0.92, 0.98), "hem": 0.24},
	"wiryo": {"hair": "bald", "hat": "blangkon", "beard": true, "old": true, "hair_col": Color(0.88, 0.88, 0.86), "shirt": Color(0.4, 0.46, 0.34), "skirt": true, "skirt_col": Color(0.42, 0.28, 0.2), "hem": 0.12, "long_sleeve": true, "skin": Color(0.74, 0.55, 0.42), "scale": 0.97},
	"sekar": {"fem": true, "hair": "braid", "hair_col": Color(0.3, 0.17, 0.1), "shirt": Color(0.46, 0.66, 0.42), "vest": Color(0.5, 0.36, 0.24), "pants": Color(0.42, 0.36, 0.28), "scarf": Color(0.95, 0.72, 0.35), "long_sleeve": true, "skin": Color(0.84, 0.62, 0.46)},
	"togar": {"hair": "short", "hair_col": Color(0.14, 0.1, 0.1), "beard": true, "shirt": Color(0.95, 0.55, 0.3), "pants": Color(0.86, 0.82, 0.7), "scarf": Color(0.25, 0.5, 0.65), "stout": 1.3, "scale": 1.12, "skin": Color(0.66, 0.46, 0.33)},
	"nilam": {"fem": true, "hair": "long", "hair_col": Color(0.12, 0.1, 0.13), "shirt": Color(0.98, 0.95, 0.9), "skirt": true, "skirt_col": Color(0.3, 0.62, 0.74), "hem": 0.2, "scarf": Color(0.98, 0.6, 0.55), "skin": Color(0.78, 0.55, 0.4)},
	"tejo": {"hair": "spiky", "shirt": Color(0.98, 0.66, 0.26), "scarf": Color(0.85, 0.3, 0.3), "pants": Color(0.35, 0.52, 0.7), "scale": 0.7},
}
# [jam mulai, x, z] — sebelum jam pertama berada di rumah
const SCHEDULE := {
	"kadir": [[7.5, -5.0, 6.0], [12.0, 12.0, -11.5], [15.5, -6.0, 14.0]],
	"rina": [[8.0, -30.0, 0.5], [17.0, -12.0, 4.5]],
	"dewi": [[8.5, -40.0, 29.0], [13.0, -16.0, 13.0], [15.5, 20.0, 27.0]],
	"bima": [[7.0, 35.0, -17.5], [14.0, 12.0, -10.0], [17.0, -13.0, 16.5]],
	"arif": [[7.5, 1.8, -42.0], [18.0, -10.0, -36.5]],
	"siti": [[8.0, 25.0, 25.0], [16.0, -14.5, 7.0]],
	"yanto": [[7.0, 53.5, 32.0], [13.0, 80.0, 54.0], [17.5, 56.0, 19.0]],
	"jaya": [[6.5, 17.2, 112.0], [17.0, 8.0, 97.0]],
	"laras": [[8.0, -6.0, 12.0], [11.5, -32.0, 71.5], [18.0, -23.0, 47.0]],
	"wiryo": [[7.0, -92.0, -25.0], [13.0, -84.0, 18.0]],
	"sekar": [[7.0, -134.0, -46.0], [11.0, -150.0, -65.0], [16.0, -132.0, -53.0], [19.0, -151.0, -68.5]],
	"togar": [[7.0, 58.5, 164.0], [12.0, 49.0, 158.0], [17.0, 47.0, 166.0]],
	"nilam": [[8.0, 38.5, 173.0], [13.0, 45.0, 168.5], [17.5, 36.5, 172.0]],
	"tejo": [[7.5, -11.0, 15.0], [12.0, 49.0, 41.0], [16.0, -30.0, 71.0]],
}
const SLEEP_H := 21.5

var npc_id := ""
var world: Node = null
var rig: CharacterRig
var label: Label3D
var mark: Label3D
var talking := false
var room: Interior = null       # sedang melayani di dalam toko (hanya di layar pemain ini)
var _goal := Vector2.INF
var _path: PackedVector2Array = []
var _pi := 0
var _idle := 0.0
var _off := Vector2.ZERO

func setup(id: String, w: Node) -> void:
	npc_id = id
	world = w

func _ready() -> void:
	var def: Dictionary = Content.NPCS[npc_id]
	rig = CharacterRig.new()
	add_child(rig)
	rig.build(LOOKS[npc_id])
	label = Label3D.new()
	label.text = str(def["name"])
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font = UIKit.font(600)
	label.font_size = 40
	label.outline_size = 12
	label.outline_modulate = Color(0.2, 0.13, 0.08, 0.85)
	label.pixel_size = 0.0052
	label.position.y = 2.05 * rig.scale.y + 0.1
	label.visibility_range_end = 16.0
	add_child(label)
	mark = Label3D.new()
	mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	mark.font = label.font
	mark.font_size = 96
	mark.outline_size = 20
	mark.outline_modulate = Color(0.35, 0.18, 0.02)
	mark.modulate = Color(1.0, 0.82, 0.2)
	mark.pixel_size = 0.007
	mark.position.y = label.position.y + 0.5
	add_child(mark)
	_off = Vector2(hash(npc_id) % 100 / 100.0 - 0.5, hash(npc_id + "z") % 100 / 100.0 - 0.5) * 0.8
	var p := _target()
	_goal = p
	_place(p)

func _home() -> Vector2:
	if GameState.spouse == npc_id:
		return Vector2(65.0, 68.5)
	var h: Array = Content.NPCS[npc_id]["home"]
	return Vector2(h[0], h[1])

const RING := ["kadir", "rina", "dewi", "bima", "arif", "siti", "yanto", "jaya", "laras", "wiryo", "tejo", "sekar", "togar", "nilam"]
const FARAWAY := ["wiryo", "sekar", "togar", "nilam"]    # tidak ada jalan darat biasa ke alun-alun

func party() -> bool:
	return GameState.hour >= 8.5 and GameState.hour < 20.5 and not GameState.current_festivals().is_empty()

func _target() -> Vector2:
	var t := GameState.hour
	if party():
		# melingkari sumur
		return Vector2(-10, 10) + Vector2.from_angle(TAU * RING.find(npc_id) / RING.size() + 0.2) * 4.7
	var out := _home()
	if GameState.spouse == npc_id:
		return Vector2(56.0, 61.0) if t > 9.0 and t < 13.0 else (Vector2(41.5, 47.5) if t >= 13.0 and t < 17.0 else out)
	if t < 19.0:
		for s in SCHEDULE.get(npc_id, []):
			if t >= float(s[0]):
				out = Vector2(s[1], s[2])
	return out + _off

func _place(p: Vector2) -> void:
	position = Vector3(p.x, world.terrain.floor_y(p.x, p.y), p.y)

func face(p: Vector3) -> void:
	rotation.y = atan2(p.x - global_position.x, p.z - global_position.z)

func reset_day() -> void:
	_goal = _home()
	_path = []
	_place(_goal)

## Rina menunggu di balik meja kasir selama jam toko
func stand_in(r: Interior) -> void:
	if GameState.hour >= 7.0 and GameState.hour < 18.5:
		room = r
		position = r.counter()
		rotation.y = 0.0

func _process(delta: float) -> void:
	if room:
		visible = true
		rig.speed = 0.0
		return
	if position.z < -400.0:
		_place(_target())
	var asleep := GameState.hour >= SLEEP_H
	visible = not asleep
	if asleep:
		return
	var tg := _target()
	if tg.distance_to(_goal) > 0.5:
		_goal = tg
		if npc_id in FARAWAY and Vector2(position.x, position.z).distance_to(tg) > 45.0:
			_place(tg)
			_path = []
			return
		_path = world.find_path(Vector2(position.x, position.z), tg)
		_pi = 0
	var here := Vector2(position.x, position.z)
	if _path.size() > _pi and not talking:
		var to := _path[_pi]
		var d := to - here
		if d.length() < 0.25:
			_pi += 1
			return
		var stp := minf(WALK * delta, d.length())
		_place(here + d.normalized() * stp)
		rotation.y = lerp_angle(rotation.y, atan2(d.x, d.y), 1.0 - exp(-7.0 * delta))
		rig.speed = WALK
		return
	rig.speed = 0.0
	var lp: Node3D = world.local_player()
	if lp and lp.global_position.distance_to(global_position) < 4.5:
		var dv := lp.global_position - global_position
		rotation.y = lerp_angle(rotation.y, atan2(dv.x, dv.z), 1.0 - exp(-5.0 * delta))
		if not talking and not GameState.daily.has("hi_" + npc_id):
			GameState.daily["hi_" + npc_id] = true
			rig.act("wave")
	else:
		_idle -= delta
		if _idle < 0.0:
			_idle = randf_range(3.0, 8.0)
			if not party():
				create_tween().tween_property(self, "rotation:y", rotation.y + randf_range(-0.9, 0.9), 0.6)
			if party():
				face(world.at(-10, 10))
				rig.act("joget" if randf() < 0.7 else "cheer")
				_idle = randf_range(2.4, 4.0)
			elif npc_id == "tejo" and randf() < 0.4:
				rig.act("cheer")
	rig.fishing = npc_id == "jaya" and GameState.hour >= 6.5 and GameState.hour < 17.0 and lp != null and lp.global_position.distance_to(global_position) >= 4.5
	if rig.fishing:
		rotation.y = PI * 0.5

## "!" ada cerita, "?" bisa menyerahkan barang
func update_mark() -> void:
	var m := ""
	for qid in GameState.quests_active:
		var q := Story.def(str(qid))
		if q.is_empty():
			continue
		var t := str(q["type"])
		if t == "talk" and str(q["target"]) == npc_id:
			m = "!"
		elif t == "talk_many" and (q["target"] as Array).has(npc_id) and not (GameState.quest_talked.get(qid, []) as Array).has(npc_id):
			m = "!"
		elif t == "deliver" and str(q["to"]) == npc_id and m == "":
			var p := GameState.quest_progress(q)
			if int(p[0]) >= int(p[1]):
				m = "?"
	mark.text = m
