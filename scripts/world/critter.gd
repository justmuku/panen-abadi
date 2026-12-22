class_name Critter
extends Node3D
## Kucing, anjing, dan kuda: badan, kepala, ekor, dan empat kaki yang digerakkan lewat kode.
## Bisa mengikuti seseorang, duduk saat diam, atau membawa penunggang.

const KINDS := {
	"kucing_oren": {"name": "Kucing Oren", "base": "kucing", "c": Color(0.93, 0.6, 0.28), "c2": Color(0.99, 0.93, 0.84), "belang": true, "nick": "Oyen"},
	"kucing_abu": {"name": "Kucing Abu", "base": "kucing", "c": Color(0.55, 0.57, 0.62), "c2": Color(0.95, 0.95, 0.96), "belang": true, "nick": "Abu"},
	"kucing_hitam": {"name": "Kucing Hitam", "base": "kucing", "c": Color(0.2, 0.19, 0.22), "c2": Color(0.93, 0.92, 0.9), "belang": false, "nick": "Malam"},
	"anjing_coklat": {"name": "Anjing Cokelat", "base": "anjing", "c": Color(0.72, 0.47, 0.28), "c2": Color(0.97, 0.9, 0.78), "belang": false, "nick": "Bolu"},
	"anjing_belang": {"name": "Anjing Belang", "base": "anjing", "c": Color(0.96, 0.95, 0.93), "c2": Color(0.3, 0.26, 0.26), "belang": true, "nick": "Domino"},
}

var kind := ""
var base := ""
var speed := 0.0
var follow: Node3D
var world: Node
var body: MeshInstance3D
var head: Node3D
var tail: Node3D
var legs: Array = []
var shade: MeshInstance3D
var _ph := 0.0
var _t := 0.0
var _still := 0.0
var _voice := 9.0
var _love := 0.0
var _body_y := 0.0

func setup(k: String, w: Node) -> void:
	kind = k
	world = w
	base = "kuda" if k == "kuda" else str(KINDS[k]["base"])
	body = _part("badan")
	add_child(body)
	head = _part("kepala")
	tail = _part("ekor")
	body.add_child(head)
	body.add_child(tail)
	var L: Dictionary = LAYOUT[base]
	head.position = L["head"]
	tail.position = L["tail"]
	for i in 4:
		var g := _part("kaki")
		g.position = Vector3(L["leg"].x * (1 if i % 2 == 0 else -1), L["leg"].y, L["leg"].z if i < 2 else L["back"])
		add_child(g)
		legs.append(g)
	shade = Models.node(Fx.blob(), Vector3(0, 0.05, 0), 0.0, float(L["shade"]))
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shade)

const LAYOUT := {
	"kucing": {"head": Vector3(0, 0.34, 0.2), "tail": Vector3(0, 0.3, -0.2), "leg": Vector3(0.065, 0.2, 0.13), "back": -0.14, "shade": 0.32},
	"anjing": {"head": Vector3(0, 0.52, 0.29), "tail": Vector3(0, 0.46, -0.3), "leg": Vector3(0.095, 0.31, 0.2), "back": -0.2, "shade": 0.46},
	"kuda": {"head": Vector3(0, 1.3, 0.62), "tail": Vector3(0, 1.32, -0.74), "leg": Vector3(0.19, 0.86, 0.5), "back": -0.52, "shade": 1.15},
}

func _part(p: String) -> MeshInstance3D:
	return Models.node(Models.cached("hewan_%s_%s" % [kind, p], _make.bind(p)))

func _make(p: String) -> ArrayMesh:
	var k := MeshKit.new(hash(kind) % 99)
	if base == "kuda":
		_horse(k, p)
	else:
		_small(k, p, KINDS[kind], base == "anjing")
	return k.commit(Models.mat_char())

func _small(k: MeshKit, p: String, d: Dictionary, dog: bool) -> void:
	var c: Color = d["c"]
	var c2: Color = d["c2"]
	var s := 1.5 if dog else 1.0
	match p:
		"badan":
			var y := 0.27 * s
			k.tube([[Vector3(0, y, -0.2 * s), 0.05 * s, 0.05 * s, c], [Vector3(0, y + 0.005, -0.15 * s), 0.095 * s, 0.1 * s, c], [Vector3(0, y, 0.02 * s), 0.088 * s, 0.092 * s, c], [Vector3(0, y + 0.015, 0.14 * s), 0.095 * s, 0.105 * s, c], [Vector3(0, y + 0.05 * s, 0.21 * s), 0.055 * s, 0.06 * s, c]], 12)
			k.ball(Vector3(0, y - 0.02 * s, 0.13 * s), Vector3(0.08, 0.085, 0.09) * s, c2, 7, 10)
			if d["belang"]:
				if dog:
					k.ball(Vector3(0.05 * s, y + 0.045 * s, -0.08 * s), Vector3(0.065, 0.06, 0.08) * s, c2, 6, 9)
					k.ball(Vector3(-0.055 * s, y + 0.03 * s, 0.05 * s), Vector3(0.05, 0.05, 0.05) * s, c2, 6, 9)
				else:
					for i in 4:
						k.tube([[Vector3(0, y + 0.012, -0.13 + i * 0.075), 0.0945, 0.098, c.darkened(0.28)], [Vector3(0, y + 0.012, -0.108 + i * 0.075), 0.0945, 0.098, c.darkened(0.28)]], 12, false, false)
			k.tube([[Vector3(0, y + 0.03 * s, 0.175 * s), 0.076 * s, 0.08 * s, Color(0.85, 0.28, 0.3)], [Vector3(0, y + 0.045 * s, 0.197 * s), 0.072 * s, 0.076 * s, Color(0.85, 0.28, 0.3)]], 12, false, false)
			k.ball(Vector3(0, y - 0.035 * s, 0.245 * s), Vector3.ONE * 0.02 * s, Color(0.98, 0.82, 0.35), 5, 7)
		"kepala":
			k.ball(Vector3(0, 0.05 * s, 0.05 * s), Vector3(0.105, 0.095, 0.095) * s, c, 9, 13)
			k.ball(Vector3(0, 0.02 * s, (0.125 if not dog else 0.15) * s), Vector3(0.05, 0.036, 0.04 if not dog else 0.07) * s, c2, 7, 10)
			k.ball(Vector3(0, 0.036 * s, (0.162 if not dog else 0.217) * s), Vector3(0.014, 0.011, 0.01) * s * (1.4 if dog else 1.0), Color(0.93, 0.5, 0.52) if not dog else Color(0.14, 0.11, 0.12), 5, 7)
			for x in [-1.0, 1.0]:
				k.ball(Vector3(x * 0.045 * s, 0.07 * s, 0.128 * s), Vector3(0.019, 0.024, 0.012) * s, Color(0.12, 0.1, 0.1) if dog else Color(0.45, 0.75, 0.4), 6, 8)
				k.ball(Vector3(x * 0.045 * s, 0.07 * s, 0.137 * s), Vector3(0.009 if not dog else 0.004, 0.019, 0.006) * s, Color(0.06, 0.05, 0.06), 5, 7)
				k.ball(Vector3(x * 0.045 * s + 0.007 * s, 0.079 * s, 0.144 * s), Vector3.ONE * 0.005 * s, Color.WHITE, 3, 5)
				if dog:
					k.tube([[Vector3(x * 0.075 * s, 0.125 * s, 0.03 * s), 0.02 * s, 0.03 * s, c.darkened(0.18) if not d["belang"] else c2], [Vector3(x * 0.118 * s, 0.08 * s, 0.035 * s), 0.018 * s, 0.042 * s, c.darkened(0.18) if not d["belang"] else c2], [Vector3(x * 0.12 * s, 0.01 * s, 0.04 * s), 0.01 * s, 0.022 * s, c.darkened(0.22) if not d["belang"] else c2]], 8)
				else:
					k.tube([[Vector3(x * 0.062, 0.115, 0.03), 0.036, 0.022, c], [Vector3(x * 0.078, 0.2, 0.025), 0.004, 0.004, c.darkened(0.1)]], 6)
					k.tube([[Vector3(x * 0.062, 0.12, 0.044), 0.02, 0.008, Color(0.96, 0.68, 0.66)], [Vector3(x * 0.075, 0.178, 0.036), 0.003, 0.003, Color(0.96, 0.68, 0.66)]], 5)
					for i in 3:
						k.rod(Vector3(x * 0.035, 0.022, 0.15), Vector3(x * 0.135, 0.035 - i * 0.02, 0.135), 0.0018, 0.001, Color(0.98, 0.98, 0.98), 3)
			if dog:
				k.ball(Vector3(0, -0.012 * s, 0.19 * s), Vector3(0.017, 0.007, 0.03) * s, Color(0.94, 0.5, 0.52), 4, 7)
			elif d["belang"]:
				for i in 3:
					k.rod(Vector3((i - 1) * 0.026, 0.128, 0.09), Vector3((i - 1) * 0.02, 0.145, 0.045), 0.007, 0.006, c.darkened(0.3), 4)
		"ekor":
			if dog:
				k.tube([[Vector3.ZERO, 0.032, 0.032, c], [Vector3(0, 0.1, -0.09), 0.04, 0.04, c], [Vector3(0, 0.22, -0.1), 0.012, 0.012, c2]], 8)
			else:
				k.tube([[Vector3.ZERO, 0.024, 0.024, c], [Vector3(0, 0.05, -0.1), 0.026, 0.026, c], [Vector3(0, 0.17, -0.13), 0.026, 0.026, c.darkened(0.2) if d["belang"] else c], [Vector3(0, 0.27, -0.09), 0.012, 0.012, c2 if kind != "kucing_hitam" else c]], 8)
		"kaki":
			var h := 0.2 * s
			k.tube([[Vector3(0, 0.02 * s, 0), 0.04 * s, 0.046 * s, c], [Vector3(0, -h * 0.5, 0), 0.029 * s, 0.031 * s, c], [Vector3(0, -h + 0.03 * s, 0), 0.026 * s, 0.028 * s, c2]], 8)
			k.ball(Vector3(0, -h + 0.018 * s, 0.012 * s), Vector3(0.032, 0.02, 0.042) * s, c2, 5, 8)

func _horse(k: MeshKit, p: String) -> void:
	var c := Color(0.62, 0.37, 0.21)
	var m := Color(0.24, 0.15, 0.11)
	match p:
		"badan":
			k.tube([[Vector3(0, 1.2, -0.8), 0.13, 0.14, c], [Vector3(0, 1.2, -0.66), 0.28, 0.3, c], [Vector3(0, 1.14, -0.2), 0.31, 0.33, c], [Vector3(0, 1.13, 0.25), 0.3, 0.33, c], [Vector3(0, 1.17, 0.58), 0.26, 0.31, c], [Vector3(0, 1.22, 0.74), 0.13, 0.18, c]], 14)
			k.tube([[Vector3(0, 1.2, 0.5), 0.2, 0.26, c], [Vector3(0, 1.52, 0.76), 0.145, 0.19, c], [Vector3(0, 1.82, 0.92), 0.11, 0.14, c]], 12)
			for i in 9:
				var t := i / 8.0
				k.ball(Vector3(0.01 * (i % 2), lerpf(1.42, 2.0, t), lerpf(0.5, 0.82, t)), Vector3(0.045, 0.1, 0.085), k.vary(m, 0.02), 5, 7)
			# pelana
			k.box(Vector3(0, 1.45, -0.02), Vector3(0.52, 0.05, 0.72), Color(0.82, 0.3, 0.28))
			for x in [-1.0, 1.0]:
				k.box(Vector3(x * 0.31, 1.26, -0.02), Vector3(0.05, 0.38, 0.66), Color(0.82, 0.3, 0.28))
				k.box(Vector3(x * 0.315, 1.1, -0.02), Vector3(0.05, 0.06, 0.66), Color(0.96, 0.8, 0.42))
				k.rod(Vector3(x * 0.34, 1.35, 0.06), Vector3(x * 0.37, 0.92, 0.08), 0.014, 0.014, m, 4)
				k.box(Vector3(x * 0.37, 0.9, 0.08), Vector3(0.12, 0.03, 0.12), Color(0.75, 0.75, 0.78))
			k.tube([[Vector3(0, 1.49, -0.26), 0.2, 0.05, Color(0.45, 0.28, 0.18)], [Vector3(0, 1.5, -0.02), 0.2, 0.05, Color(0.5, 0.32, 0.2)], [Vector3(0, 1.52, 0.22), 0.15, 0.06, Color(0.45, 0.28, 0.18)]], 10)
			k.ball(Vector3(0, 1.58, 0.24), Vector3(0.05, 0.07, 0.05), Color(0.4, 0.25, 0.16), 5, 8)
		"kepala":
			k.at(Vector3(0, 0.6, 0.26))
			k.tube([[Vector3(0, 0.05, -0.02), 0.11, 0.13, c], [Vector3(0, 0.0, 0.16), 0.105, 0.125, c], [Vector3(0, -0.13, 0.38), 0.075, 0.085, c], [Vector3(0, -0.2, 0.5), 0.08, 0.078, c.lightened(0.25)], [Vector3(0, -0.215, 0.55), 0.05, 0.05, c.lightened(0.3)]], 11)
			k.box(Vector3(0, 0.075, 0.24), Vector3(0.05, 0.16, 0.2), Color(0.97, 0.94, 0.9), 0.5)
			for x in [-1.0, 1.0]:
				k.ball(Vector3(x * 0.1, 0.05, 0.13), Vector3(0.018, 0.028, 0.026), Color(0.08, 0.06, 0.06), 6, 8)
				k.ball(Vector3(x * 0.115, 0.06, 0.137), Vector3.ONE * 0.007, Color.WHITE, 3, 5)
				k.ball(Vector3(x * 0.045, -0.19, 0.555), Vector3(0.012, 0.014, 0.01), Color(0.3, 0.18, 0.15), 4, 6)
				k.tube([[Vector3(x * 0.065, 0.14, 0.0), 0.034, 0.024, c], [Vector3(x * 0.085, 0.27, 0.0), 0.004, 0.004, c.darkened(0.15)]], 6)
				k.rod(Vector3(x * 0.085, -0.16, 0.42), Vector3(x * 0.16, -0.25, -0.2), 0.009, 0.009, m, 4)
			for i in 3:
				k.ball(Vector3((i - 1) * 0.03, 0.15 - i * 0.01, 0.05 + i * 0.03), Vector3(0.04, 0.05, 0.05), m, 5, 7)
			k.tube([[Vector3(0, -0.125, 0.36), 0.082, 0.092, Color(0.82, 0.3, 0.28)], [Vector3(0, -0.14, 0.385), 0.08, 0.09, Color(0.82, 0.3, 0.28)]], 11, false, false)
		"ekor":
			k.tube([[Vector3.ZERO, 0.05, 0.05, m], [Vector3(0, -0.1, -0.14), 0.085, 0.075, m], [Vector3(0, -0.45, -0.2), 0.1, 0.08, m.lightened(0.05)], [Vector3(0, -0.8, -0.16), 0.015, 0.015, m.lightened(0.08)]], 9)
		"kaki":
			k.tube([[Vector3(0, 0.1, 0), 0.13, 0.17, c], [Vector3(0, -0.16, 0), 0.09, 0.11, c], [Vector3(0, -0.42, 0.005), 0.062, 0.068, c.darkened(0.08)], [Vector3(0, -0.7, 0), 0.052, 0.056, Color(0.95, 0.92, 0.88)]], 9)
			k.tube([[Vector3(0, -0.7, 0.0), 0.058, 0.062, m], [Vector3(0, -0.85, 0.02), 0.08, 0.088, m.darkened(0.2)]], 9)

func pet() -> void:
	_love = 2.2
	_still = 5.0

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_t += delta
	if follow and is_instance_valid(follow):
		_chase(delta)
	var L: Dictionary = LAYOUT[base]
	var big := base == "kuda"
	var run := clampf(speed / (9.0 if big else 5.0), 0.0, 1.0)
	_ph = fmod(_ph + delta * speed * (1.55 if big else (6.0 if base == "kucing" else 4.4)) , TAU)
	var amp := clampf(speed / 1.2, 0.0, 1.0) * lerpf(0.42, 0.85, run)
	# jalan: kaki silang; lari: depan dan belakang bergantian
	var off := [0.0, PI, PI, 0.0] if run < 0.55 else [0.0, 0.5, PI, PI + 0.5]
	for i in 4:
		legs[i].rotation.x = sin(_ph + float(off[i])) * amp
	_still = _still + delta if speed < 0.15 else 0.0
	var sitting := not big and _still > 3.0
	var sit := 1.0 if sitting else 0.0
	body.rotation.x = lerp_angle(body.rotation.x, -0.5 * sit + sin(_ph) * 0.06 * run, 1.0 - exp(-7.0 * delta))
	_body_y = lerpf(_body_y, -0.045 * sit * (1.6 if base == "anjing" else 1.0), 1.0 - exp(-7.0 * delta))
	body.position.y = _body_y + absf(sin(_ph)) * (0.09 if big else 0.03) * run
	for i in [2, 3]:
		legs[i].rotation.x = lerpf(legs[i].rotation.x, -1.35, sit)
		legs[i].position.y = lerpf(float(L["leg"].y), float(L["leg"].y) * 0.42, sit)
	head.rotation.x = lerpf(head.rotation.x, 0.42 * sit + (0.75 + sin(_t * 5.0) * 0.08 if big and _still > 5.0 and fmod(_t, 14.0) > 8.0 else sin(_ph * 2.0) * 0.06 * amp), 1.0 - exp(-5.0 * delta))
	head.rotation.y = sin(_t * 0.7) * 0.35 * (1.0 - run) * (0.4 if big else 1.0)
	_love = maxf(0.0, _love - delta)
	var wag := 1.0 if base == "anjing" and (_love > 0.0 or speed > 1.0) else 0.25
	tail.rotation.y = sin(_t * (13.0 if wag > 0.5 else 2.2)) * (0.6 if wag > 0.5 else 0.3)
	tail.rotation.x = 0.35 * run if big else -0.3 * sin(_t * 1.3) * 0.4

func _chase(delta: float) -> void:
	var fp := follow.global_position
	var d := fp - global_position
	d.y = 0.0
	var l := d.length()
	var gap := 3.0 if base == "kuda" else 1.9
	if l > 32.0 or absf(fp.z - global_position.z) > 200.0:
		var back := Vector3(-sin(follow.rotation.y), 0, -cos(follow.rotation.y)) if not follow is PlayerActor else -(follow as PlayerActor).facing()
		_to(fp + back * 1.6)
		speed = 0.0
		return
	var want := 0.0
	if l > gap + (0.8 if speed < 0.2 else 0.0):
		want = clampf((l - gap) * 2.6, 0.8, 12.5 if base == "kuda" else 12.0)
	speed = lerpf(speed, want, 1.0 - exp(-7.0 * delta))
	if speed > 0.1 and l > 0.1:
		var n := global_position + d / l * minf(speed * delta, maxf(l - gap * 0.6, 0.0))
		if not world.terrain.is_water(n.x, n.z) or n.z < -400.0:
			_to(n)
		rotation.y = lerp_angle(rotation.y, atan2(d.x, d.z), 1.0 - exp(-9.0 * delta))
	_voice -= delta
	if _voice <= 0.0 and base != "kuda":
		_voice = randf_range(18.0, 45.0)
		Suara.at(base, l, 14.0, -8.0)

func _to(p: Vector3) -> void:
	global_position = Vector3(p.x, world.terrain.floor_y(p.x, p.z), p.z)
