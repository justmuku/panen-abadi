class_name CharacterRig
extends Node3D
## Tokoh dengan rangka 13 tulang dan satu mesh. Semua gerak dihitung lewat kode:
## diam bernapas, jalan, lari, lompat, dan gerakan kerja. Hadap depan = +Z.

enum { HIPS, SPINE, HEAD, ARM_L, FORE_L, ARM_R, FORE_R, LEG_L, SHIN_L, LEG_R, SHIN_R, EYES, SKIRT }
const PARENTS := [-1, HIPS, SPINE, SPINE, ARM_L, SPINE, ARM_R, HIPS, LEG_L, HIPS, LEG_R, HEAD, HIPS]
const POS := [Vector3(0, 0.72, 0), Vector3(0, 0.82, 0), Vector3(0, 1.17, 0),
	Vector3(0.21, 1.1, 0), Vector3(0.25, 0.87, 0), Vector3(-0.21, 1.1, 0), Vector3(-0.25, 0.87, 0),
	Vector3(0.095, 0.72, 0), Vector3(0.1, 0.4, 0), Vector3(-0.095, 0.72, 0), Vector3(-0.1, 0.4, 0),
	Vector3(0, 1.39, 0.2), Vector3(0, 0.74, 0)]
const ACT_TIME := {"hoe": 0.75, "chop": 0.65, "mine": 0.7, "water": 0.9, "plant": 0.7, "harvest": 0.75, "wave": 1.3,
	"cast": 0.8, "eat": 1.0, "give": 0.9, "cheer": 1.4, "talk": 1.6, "joget": 2.3, "elus": 1.2}
const ACT_TOOL := {"hoe": "cangkul", "chop": "kapak", "mine": "linggis", "water": "kaleng", "cast": "pancing"}

var skel: Skeleton3D
var body: MeshInstance3D
var tool_node: MeshInstance3D
var shade: MeshInstance3D
var speed := 0.0            # m/dtk, dipakai siklus langkah
var airborne := false
var fishing := false
var sitting := false
var mounted := false
var carry := ""             # alat yang tampak di tangan
var phase := 0.0
var _t := 0.0
var _act := ""
var _act_t := 0.0
var _blend := {}
var _smooth_speed := 0.0
var _blink := 2.0
var _tool_id := ""

func build(look: Dictionary) -> void:
	skel = Skeleton3D.new()
	add_child(skel)
	for i in POS.size():
		skel.add_bone(str(i))
	for i in POS.size():
		var par: int = PARENTS[i]
		skel.set_bone_parent(i, par)
		var rest := Transform3D(Basis.IDENTITY, (POS[i] as Vector3) - ((POS[par] as Vector3) if par >= 0 else Vector3.ZERO))
		skel.set_bone_rest(i, rest)
		skel.set_bone_pose_position(i, rest.origin)
	body = MeshInstance3D.new()
	var key := "char" + str(hash(JSON.stringify(look)))
	body.mesh = Models.cached(key, _make_mesh.bind(look))
	if Boot.rigid():
		_build_rigid(key)
	else:
		body.skin = skel.create_skin_from_rest_transforms()
	body.custom_aabb = AABB(Vector3(-1, -0.2, -1), Vector3(2, 2.6, 2))
	body.visibility_range_end = 75.0
	skel.add_child(body)
	var ba := BoneAttachment3D.new()
	ba.bone_name = str(FORE_R)
	skel.add_child(ba)
	tool_node = MeshInstance3D.new()
	tool_node.position = Vector3(-0.02, -0.25, 0.0)
	ba.add_child(tool_node)
	shade = Models.node(Fx.blob(), Vector3(0, 0.05, 0), 0.0, 0.48)
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shade.visibility_range_end = 50.0
	shade.visible = not Boot.real_shadows()
	add_child(shade)
	_t = randf() * 5.0
	scale = Vector3.ONE * float(look.get("scale", 1.0))

## Cadangan untuk GPU yang bermasalah dengan skinning: tiap tulang punya potongan mesh sendiri.
func _build_rigid(key: String) -> void:
	var a := body.mesh.surface_get_arrays(0)
	body.mesh = null
	var bn: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var wt: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var parts := {}
	for i in range(0, (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size(), 3):
		var b := bn[i * 4] if wt[i * 4] >= 0.5 else bn[i * 4 + 1]
		if not parts.has(b):
			parts[b] = PackedInt32Array()
		parts[b].append_array(PackedInt32Array([i, i + 1, i + 2]))
	for b in parts:
		var at := BoneAttachment3D.new()
		at.bone_name = str(b)
		skel.add_child(at)
		var mi := MeshInstance3D.new()
		mi.mesh = Models.cached("%s_%d" % [key, b], func():
			var k := MeshKit.new()
			for i in parts[b]:
				k.verts.append((a[Mesh.ARRAY_VERTEX][i] as Vector3) - (POS[b] as Vector3))
				k.norms.append(a[Mesh.ARRAY_NORMAL][i])
				k.cols.append(a[Mesh.ARRAY_COLOR][i])
				k.uvs.append(a[Mesh.ARRAY_TEX_UV][i])
			return k.commit(Models.mat_char()))
		mi.visibility_range_end = 75.0
		at.add_child(mi)

# ---------------------------------------------------------------------------
# Mesh
# ---------------------------------------------------------------------------
static func _c(look: Dictionary, key: String, def: Color) -> Color:
	var v = look.get(key, def)
	return v if v is Color else Color(v[0], v[1], v[2])

func _make_mesh(look: Dictionary) -> ArrayMesh:
	var k := MeshKit.new(4)
	k.bone = 0
	var skin := _c(look, "skin", Color(0.93, 0.73, 0.56))
	var shirt := _c(look, "shirt", Color(0.4, 0.6, 0.8))
	var pants := _c(look, "pants", Color(0.35, 0.4, 0.55))
	var shoes := _c(look, "shoes", Color(0.38, 0.26, 0.19))
	var hair := _c(look, "hair_col", Color(0.17, 0.12, 0.11))
	var fem: bool = look.get("fem", false)
	var stout := float(look.get("stout", 1.0))

	# --- badan ---
	var w := 0.185 * stout if fem else 0.21 * stout
	var waist := 0.155 * stout if fem else 0.185 * stout
	k.bone = SPINE
	k.tube([[Vector3(0, 0.68, 0), waist * 1.08, waist * 0.86, shirt.darkened(0.12), [HIPS, SPINE, 0.0]],
		[Vector3(0, 0.8, 0), waist, waist * 0.8, shirt, [HIPS, SPINE, 0.5]],
		[Vector3(0, 0.98, 0.005), w * 1.0, w * 0.74, shirt, [SPINE, 0, 0.0]],
		[Vector3(0, 1.1, 0), w * 0.98, w * 0.68, shirt, [SPINE, 0, 0.0]],
		[Vector3(0, 1.17, 0), w * 0.55, w * 0.5, shirt.lightened(0.04), [SPINE, 0, 0.0]]], 14)
	k.tube([[Vector3(0, 1.14, 0), 0.065, 0.065, skin.darkened(0.08)], [Vector3(0, 1.24, 0), 0.062, 0.062, skin.darkened(0.05)]], 9)
	# kerah & kancing
	k.tube([[Vector3(0, 1.145, 0.005), 0.115, 0.1, shirt.lightened(0.22)], [Vector3(0, 1.185, 0.005), 0.088, 0.08, shirt.lightened(0.22)]], 12, false, false)
	for i in 3:
		k.ball(Vector3(0, 1.08 - i * 0.1, w * 0.735 + 0.004), Vector3(0.013, 0.013, 0.008), shirt.lightened(0.45), 4, 6)
	k.bone = HIPS
	k.tube([[Vector3(0, 0.62, 0), waist * 0.95, waist * 0.8, pants], [Vector3(0, 0.72, 0), waist * 1.1, waist * 0.9, pants]], 14)
	if not look.get("skirt", false):
		k.tube([[Vector3(0, 0.71, 0), waist * 1.13, waist * 0.92, shoes.darkened(0.1)], [Vector3(0, 0.75, 0), waist * 1.1, waist * 0.9, shoes.darkened(0.1)]], 14)
		k.box(Vector3(0, 0.73, waist * 0.92), Vector3(0.055, 0.045, 0.02), Color(0.95, 0.8, 0.4))

	# --- celemek / rompi / selempang ---
	if look.has("apron"):
		var ap := _c(look, "apron", Color.WHITE)
		k.bone = SPINE
		k.tube([[Vector3(0, 0.76, 0.012), waist * 1.04, waist * 0.88, ap], [Vector3(0, 1.04, 0.022), w * 0.84, w * 0.75, ap]], 14, false, false)
		k.box(Vector3(0, 0.9, w * 0.77 + 0.022), Vector3(0.15, 0.1, 0.012), ap.darkened(0.12))
	if look.has("vest"):
		var ve := _c(look, "vest", Color.WHITE)
		k.bone = SPINE
		for s in [-1.0, 1.0]:
			k.tube([[Vector3(s * w * 0.5, 0.76, 0), w * 0.6, w * 0.84, ve], [Vector3(s * w * 0.5, 0.98, 0), w * 0.59, w * 0.8, ve], [Vector3(s * w * 0.44, 1.14, 0), w * 0.42, w * 0.6, ve]], 10)
	if look.has("scarf"):
		var sc := _c(look, "scarf", Color.RED)
		k.bone = SPINE
		k.tube([[Vector3(0, 1.12, 0.01), 0.135, 0.12, sc], [Vector3(0, 1.17, 0.012), 0.15, 0.13, sc.lightened(0.05)], [Vector3(0, 1.215, 0.01), 0.105, 0.095, sc]], 12)
		k.box(Vector3(0.06, 1.04, w * 0.73 + 0.02), Vector3(0.075, 0.2, 0.025), sc.darkened(0.08))

	# --- rok / sarung ---
	if look.get("skirt", false):
		var sk := _c(look, "skirt_col", pants)
		var hem := float(look.get("hem", 0.3))
		k.bone = SKIRT
		k.tube([[Vector3(0, 0.79, 0), waist * 1.04, waist * 0.88, sk.darkened(0.1)], [Vector3(0, 0.66, 0), waist * 1.22, waist * 1.1, sk],
			[Vector3(0, lerpf(0.66, hem, 0.6), 0), waist * 1.42, waist * 1.34, sk], [Vector3(0, hem, 0), waist * 1.58, waist * 1.52, sk.lightened(0.06)]], 16, false, false)
		k.tube([[Vector3(0, hem, 0), waist * 1.56, waist * 1.5, sk.darkened(0.45)], [Vector3(0, 0.6, 0), waist * 1.0, waist * 0.9, sk.darkened(0.45)]], 16, false, false)
		k.tube([[Vector3(0, hem + 0.045, 0), waist * 1.575, waist * 1.515, sk.lightened(0.35)], [Vector3(0, hem + 0.01, 0), waist * 1.6, waist * 1.54, sk.lightened(0.35)]], 16, false, false)

	# --- kaki ---
	for s in [1.0, -1.0]:
		var leg: int = LEG_L if s > 0 else LEG_R
		var shin: int = SHIN_L if s > 0 else SHIN_R
		var x: float = s * 0.098
		var pc := pants if not look.get("skirt", false) else skin
		var cuff := pants.lightened(0.08) if not look.get("skirt", false) else skin
		k.bone = leg
		k.tube([[Vector3(x * 0.95, 0.73, 0), 0.098, 0.105, pc, [leg, 0, 0.0]], [Vector3(x, 0.55, 0.004), 0.09, 0.096, pc, [leg, 0, 0.0]],
			[Vector3(x, 0.43, 0.006), 0.077, 0.082, pc, [leg, shin, 0.3]], [Vector3(x, 0.38, 0.004), 0.075, 0.08, pc, [leg, shin, 0.75]],
			[Vector3(x, 0.24, 0), 0.071, 0.076, cuff, [shin, 0, 0.0]], [Vector3(x, 0.15, 0), 0.069, 0.074, cuff, [shin, 0, 0.0]]], 10)
		k.bone = shin
		k.tube([[Vector3(x, 0.05, 0), 0.075, 0.08, shoes], [Vector3(x, 0.22, 0), 0.08, 0.085, shoes.lightened(0.06)]], 10)
		k.ball(Vector3(x, 0.065, 0.055), Vector3(0.078, 0.066, 0.135), shoes, 6, 10)
		k.box(Vector3(x, 0.012, 0.05), Vector3(0.14, 0.024, 0.26), shoes.darkened(0.35))

	# --- lengan ---
	for s in [1.0, -1.0]:
		var arm: int = ARM_L if s > 0 else ARM_R
		var fore: int = FORE_L if s > 0 else FORE_R
		var long: bool = look.get("long_sleeve", false)
		var fc := shirt if long else skin
		k.bone = arm
		k.tube([[Vector3(s * 0.165, 1.135, 0), 0.05, 0.062, shirt, [arm, 0, 0.0]], [Vector3(s * 0.21, 1.1, 0), 0.071, 0.074, shirt, [arm, 0, 0.0]],
			[Vector3(s * 0.235, 0.985, 0), 0.066, 0.068, shirt, [arm, 0, 0.0]]], 10, true, false)
		if not long:
			k.tube([[Vector3(s * 0.235, 0.985, 0), 0.071, 0.073, shirt.lightened(0.12), [arm, 0, 0.0]], [Vector3(s * 0.239, 0.955, 0), 0.071, 0.073, shirt.lightened(0.12), [arm, 0, 0.0]]], 10)
		k.tube([[Vector3(s * 0.236, 0.98, 0), 0.055, 0.057, fc, [arm, 0, 0.0]], [Vector3(s * 0.248, 0.89, 0), 0.049, 0.051, fc, [arm, fore, 0.35]],
			[Vector3(s * 0.251, 0.85, 0), 0.048, 0.05, fc, [arm, fore, 0.8]], [Vector3(s * 0.258, 0.7, 0), 0.041, 0.043, fc, [fore, 0, 0.0]]], 10)
		k.bone = fore
		k.ball(Vector3(s * 0.26, 0.645, 0.005), Vector3(0.048, 0.064, 0.055), skin, 6, 9)
		k.ball(Vector3(s * 0.232, 0.665, 0.04), Vector3(0.018, 0.036, 0.02), skin.darkened(0.04), 5, 6)

	# --- kepala ---
	var hc := Vector3(0, 1.4, 0.01)
	k.bone = HEAD
	k.ball(hc, Vector3(0.208, 0.215, 0.2), skin, 12, 16)
	k.ball(hc + Vector3(0, -0.085, 0.035), Vector3(0.165, 0.135, 0.158), skin, 9, 14)
	k.ball(hc + Vector3(0, -0.045, 0.203), Vector3(0.024, 0.02, 0.024), skin.darkened(0.07), 5, 7)
	for s in [-1.0, 1.0]:
		k.ball(hc + Vector3(s * 0.205, -0.025, 0), Vector3(0.03, 0.05, 0.038), skin.darkened(0.05), 6, 8)
		k.ball(hc + Vector3(s * 0.115, -0.075, 0.166), Vector3(0.034, 0.021, 0.012), Color(0.96, 0.56, 0.5), 5, 8)
		var brow := hair.darkened(0.1) if not look.get("old", false) else Color(0.85, 0.85, 0.85)
		k.rod(hc + Vector3(s * 0.045, 0.086, 0.195), hc + Vector3(s * 0.115, 0.074, 0.173), 0.0085 if fem else 0.012, 0.006, brow, 5)
	# mulut
	var mouth := Color(0.72, 0.33, 0.31) if not fem else Color(0.85, 0.36, 0.4)
	for i in 5:
		var a := (i - 2) * 0.24
		var b := (i - 1) * 0.24
		if i < 4:
			k.rod(hc + Vector3(sin(a) * 0.09, -0.112 + absf(a) * 0.026, 0.185 - absf(a) * 0.012), hc + Vector3(sin(b) * 0.09, -0.112 + absf(b) * 0.026, 0.185 - absf(b) * 0.012), 0.0065, 0.0065, mouth, 4)
	# mata (tulang sendiri supaya bisa berkedip)
	k.bone = EYES
	for s in [-1.0, 1.0]:
		var e := hc + Vector3(s * 0.078, -0.004, 0.183)
		k.ball(e, Vector3(0.033, 0.043, 0.014), Color(1, 1, 1), 7, 10)
		k.ball(e + Vector3(-s * 0.002, -0.002, 0.007), Vector3(0.025, 0.034, 0.012), _c(look, "eye", Color(0.23, 0.14, 0.1)), 7, 10)
		k.ball(e + Vector3(s * 0.008 + 0.004, 0.013, 0.017), Vector3(0.0085, 0.011, 0.005), Color(1, 1, 1), 4, 6)
		if fem:
			k.rod(e + Vector3(-0.03, 0.036, 0.008), e + Vector3(0.03, 0.036, 0.008), 0.0075, 0.0075, Color(0.1, 0.07, 0.07), 4)
	k.bone = HEAD
	if look.get("glasses", false):
		for s in [-1.0, 1.0]:
			for i in 12:
				var a := TAU * i / 12.0
				var b := TAU * (i + 1) / 12.0
				var gc := hc + Vector3(s * 0.08, -0.005, 0.212)
				k.rod(gc + Vector3(cos(a), sin(a), 0) * 0.052, gc + Vector3(cos(b), sin(b), 0) * 0.052, 0.006, 0.006, Color(0.2, 0.18, 0.2), 4)
			k.rod(hc + Vector3(s * 0.132, 0, 0.21), hc + Vector3(s * 0.21, 0.01, 0.0), 0.006, 0.006, Color(0.2, 0.18, 0.2), 4)
	if look.get("mustache", false):
		for s in [-1.0, 1.0]:
			k.tube([[hc + Vector3(0, -0.08, 0.2), 0.016, 0.016, hair], [hc + Vector3(s * 0.045, -0.09, 0.195), 0.018, 0.018, hair], [hc + Vector3(s * 0.09, -0.105, 0.17), 0.004, 0.004, hair]], 6)
	if look.get("beard", false):
		k.ball(hc + Vector3(0, -0.165, 0.09), Vector3(0.135, 0.1, 0.11), hair, 7, 11, 0.05)
	_hair(k, look, hc, hair)
	_hat(k, look, hc)
	return k.commit(Models.mat_char())

func _hair(k: MeshKit, look: Dictionary, hc: Vector3, c: Color) -> void:
	var st: String = look.get("hair", "short")
	if st == "bald":
		for s in [-1.0, 1.0]:
			k.ball(hc + Vector3(s * 0.17, 0.0, -0.06), Vector3(0.06, 0.09, 0.12), c, 6, 8)
		return
	if st == "hijab":
		var h := _c(look, "hijab", Color(0.75, 0.6, 0.8))
		k.ball(hc + Vector3(0, 0.02, -0.03), Vector3(0.238, 0.24, 0.215), h, 11, 15)
		for i in 15:
			var a := PI * (i - 7) / 8.0
			k.ball(hc + Vector3(sin(a) * 0.185, -0.005 + cos(a) * 0.19, 0.105), Vector3(0.047, 0.047, 0.06), h.lightened(0.04), 5, 7)
		k.tube([[hc + Vector3(0, -0.13, 0.0), 0.185, 0.185, h], [hc + Vector3(0, -0.25, 0.0), 0.2, 0.18, h], [hc + Vector3(0, -0.36, 0.01), 0.24, 0.19, h.darkened(0.05)]], 14, false, false)
		return
	# tempurung rambut
	k.ball(hc + Vector3(0, 0.05, -0.03), Vector3(0.225, 0.2, 0.208), c, 10, 14)
	match st:
		"short":
			for i in 7:
				var x := -0.15 + i * 0.05
				k.ball(hc + Vector3(x, 0.14 - absf(x) * 0.32, 0.13 - absf(x) * 0.28), Vector3(0.055, 0.052, 0.06), c.lightened(0.04 * (i % 2)), 5, 7)
		"spiky":
			for i in 15:
				var a := i * 2.4
				var r := 0.055 + 0.011 * i
				var p := hc + Vector3(cos(a) * r, 0.225 - r * 0.35, sin(a) * r - 0.02)
				k.tube([[p - Vector3(0, 0.05, 0), 0.06, 0.06, c], [p + Vector3(cos(a) * 0.06, 0.08, sin(a) * 0.06 + 0.02), 0.004, 0.004, c.lightened(0.08)]], 6)
			for i in 5:
				k.ball(hc + Vector3(-0.12 + i * 0.06, 0.13, 0.15 - absf(i - 2) * 0.02), Vector3(0.045, 0.05, 0.035), c, 5, 7)
		"bob", "long", "ponytail", "bun", "braid":
			for i in 8:
				var x := -0.165 + i * 0.047
				k.ball(hc + Vector3(x, 0.125 - absf(x) * 0.35, 0.145 - absf(x) * 0.4), Vector3(0.046, 0.062, 0.045), c.lightened(0.03 * (i % 2)), 5, 7)
			for s in [-1.0, 1.0]:
				k.tube([[hc + Vector3(s * 0.185, 0.07, 0.04), 0.045, 0.06, c], [hc + Vector3(s * 0.212, -0.06, 0.04), 0.036, 0.055, c], [hc + Vector3(s * 0.195, -0.19, 0.045), 0.012, 0.02, c.lightened(0.05)]], 8)
			if st == "bob":
				k.tube([[hc + Vector3(0, 0.05, -0.05), 0.225, 0.19, c], [hc + Vector3(0, -0.1, -0.055), 0.228, 0.175, c], [hc + Vector3(0, -0.2, -0.045), 0.18, 0.14, c.lightened(0.05)]], 13)
			elif st == "long":
				k.tube([[hc + Vector3(0, 0.05, -0.06), 0.22, 0.18, c], [hc + Vector3(0, -0.15, -0.09), 0.215, 0.13, c], [hc + Vector3(0, -0.4, -0.115), 0.17, 0.075, c.lightened(0.05)], [hc + Vector3(0, -0.52, -0.115), 0.06, 0.03, c.lightened(0.08)]], 13)
			elif st == "ponytail":
				k.ball(hc + Vector3(0, 0.1, -0.23), Vector3(0.05, 0.05, 0.05), Color(0.95, 0.4, 0.45), 6, 8)
				k.tube([[hc + Vector3(0, 0.1, -0.24), 0.05, 0.05, c], [hc + Vector3(0, 0.03, -0.33), 0.085, 0.08, c], [hc + Vector3(0, -0.16, -0.33), 0.06, 0.06, c], [hc + Vector3(0, -0.3, -0.29), 0.008, 0.008, c.lightened(0.08)]], 9)
			elif st == "bun":
				k.ball(hc + Vector3(0, 0.2, -0.14), Vector3(0.1, 0.09, 0.1), c.lightened(0.03), 8, 10)
				k.rod(hc + Vector3(-0.13, 0.24, -0.14), hc + Vector3(0.13, 0.18, -0.14), 0.009, 0.009, Color(0.95, 0.78, 0.35), 5)
			elif st == "braid":
				for s in [-1.0, 1.0]:
					for i in 5:
						k.ball(hc + Vector3(s * (0.2 + 0.01 * i), -0.12 - i * 0.07, 0.03 + 0.012 * i), Vector3(0.05 - i * 0.005, 0.045, 0.045), c.lightened(0.04 * (i % 2)), 6, 8)
					k.ball(hc + Vector3(s * 0.245, -0.45, 0.085), Vector3(0.03, 0.02, 0.03), Color(0.95, 0.45, 0.5), 5, 7)

func _hat(k: MeshKit, look: Dictionary, hc: Vector3) -> void:
	var hat: String = look.get("hat", "")
	var c := _c(look, "hat_col", Color(0.86, 0.71, 0.42))
	match hat:
		"caping": # topi petani anyaman
			k.tube([[hc + Vector3(0, 0.1, -0.02), 0.4, 0.4, c.darkened(0.3)], [hc + Vector3(0, 0.095, -0.02), 0.415, 0.415, c.darkened(0.1)], [hc + Vector3(0, 0.2, -0.02), 0.27, 0.27, c],
				[hc + Vector3(0, 0.29, -0.02), 0.12, 0.12, c.lightened(0.08)], [hc + Vector3(0, 0.345, -0.02), 0.008, 0.008, c.darkened(0.15)]], 18)
			k.tube([[hc + Vector3(0, 0.145, -0.02), 0.35, 0.35, Color(0.75, 0.28, 0.24)], [hc + Vector3(0, 0.17, -0.02), 0.318, 0.318, Color(0.75, 0.28, 0.24)]], 18, false, false)
		"peci":
			k.tube([[hc + Vector3(0, 0.12, -0.02), 0.2, 0.205, Color(0.12, 0.12, 0.14)], [hc + Vector3(0, 0.28, -0.02), 0.175, 0.185, Color(0.15, 0.15, 0.17)]], 16)
		"helmet":
			k.ball(hc + Vector3(0, 0.1, -0.01), Vector3(0.245, 0.19, 0.245), Color(0.95, 0.75, 0.2), 9, 14)
			k.tube([[hc + Vector3(0, 0.085, 0.02), 0.27, 0.285, Color(0.9, 0.68, 0.16)], [hc + Vector3(0, 0.11, 0.02), 0.25, 0.265, Color(0.95, 0.75, 0.2)]], 16)
			k.kind = MeshKit.GLOW
			k.ball(hc + Vector3(0, 0.17, 0.235), Vector3(0.05, 0.05, 0.03), Color(1, 0.97, 0.8), 6, 9)
			k.kind = MeshKit.PLAIN
		"cap":
			k.ball(hc + Vector3(0, 0.085, -0.015), Vector3(0.236, 0.18, 0.232), c, 9, 14)
			k.ball(hc + Vector3(0, 0.09, 0.22), Vector3(0.155, 0.018, 0.14), c.darkened(0.12), 5, 12)
		"blangkon":
			k.ball(hc + Vector3(0, 0.09, -0.02), Vector3(0.236, 0.165, 0.228), Color(0.36, 0.22, 0.16), 9, 14)
			k.tube([[hc + Vector3(0, 0.07, -0.01), 0.24, 0.232, Color(0.6, 0.42, 0.22)], [hc + Vector3(0, 0.11, -0.01), 0.238, 0.23, Color(0.6, 0.42, 0.22)]], 16, false, false)
			k.ball(hc + Vector3(0, 0.07, -0.24), Vector3(0.05, 0.045, 0.04), Color(0.36, 0.22, 0.16), 6, 8)
		"sunhat":
			k.tube([[hc + Vector3(0, 0.095, -0.02), 0.39, 0.39, c.darkened(0.2)], [hc + Vector3(0, 0.12, -0.02), 0.38, 0.38, c], [hc + Vector3(0, 0.135, -0.02), 0.22, 0.22, c], [hc + Vector3(0, 0.27, -0.02), 0.17, 0.17, c.lightened(0.05)]], 18)
			k.tube([[hc + Vector3(0, 0.135, -0.02), 0.226, 0.226, Color(0.9, 0.4, 0.45)], [hc + Vector3(0, 0.18, -0.02), 0.212, 0.212, Color(0.9, 0.4, 0.45)]], 18, false, false)

# ---------------------------------------------------------------------------
# Animasi
# ---------------------------------------------------------------------------
func act(id: String) -> void:
	_act = id
	_act_t = 0.0

func is_acting() -> bool:
	return _act != ""

func _show_tool(id: String) -> void:
	if _tool_id == id:
		return
	_tool_id = id
	tool_node.mesh = Models.tool_mesh(id) if id != "" else null

func tool_tip() -> Vector3:
	return tool_node.global_transform * Vector3(0, 0, 1.5)

func _process(delta: float) -> void:
	if skel == null or not is_visible_in_tree():
		return
	_t += delta
	var cam := get_viewport().get_camera_3d()
	if cam and _act == "" and cam.global_position.distance_squared_to(global_position) > 2500.0:
		return   # terlalu jauh untuk terlihat, hemat baterai
	_smooth_speed = lerpf(_smooth_speed, speed, 1.0 - exp(-12.0 * delta))
	var v := _smooth_speed
	var run := clampf((v - 3.0) / 3.0, 0.0, 1.0)
	var mv := clampf(v / 1.6, 0.0, 1.0)
	phase = fmod(phase + delta * (v * lerpf(2.9, 1.95, run)), TAU)

	var rot := []
	rot.resize(POS.size())
	rot.fill(Vector3.ZERO)
	var hip_y := 0.0
	# napas
	var br := sin(_t * 1.9)
	rot[SPINE] = Vector3(br * 0.015, 0, 0)
	rot[HEAD] = Vector3(-br * 0.015, sin(_t * 0.5) * 0.12 * (1.0 - mv), sin(_t * 0.37) * 0.03)
	rot[ARM_L] = Vector3(0, 0, 0.07 + br * 0.012)
	rot[ARM_R] = Vector3(0, 0, -0.07 - br * 0.012)
	rot[FORE_L] = Vector3(-0.14, 0, 0)
	rot[FORE_R] = Vector3(-0.14, 0, 0)
	# langkah
	var s := sin(phase)
	var c := cos(phase)
	var amp := lerpf(0.52, 0.86, run) * mv
	rot[LEG_L] = Vector3(-s * amp - 0.1 * run, 0, 0)
	rot[LEG_R] = Vector3(s * amp - 0.1 * run, 0, 0)
	rot[SHIN_L] = Vector3((maxf(0.0, -c) * lerpf(0.75, 1.55, run) + 0.08) * mv, 0, 0)
	rot[SHIN_R] = Vector3((maxf(0.0, c) * lerpf(0.75, 1.55, run) + 0.08) * mv, 0, 0)
	var aa := lerpf(0.42, 0.85, run) * mv
	rot[ARM_L].x += s * aa
	rot[ARM_R].x += -s * aa
	rot[FORE_L].x -= lerpf(0.15, 1.35, run) * mv
	rot[FORE_R].x -= lerpf(0.15, 1.35, run) * mv
	rot[SPINE] += Vector3(lerpf(0.04, 0.2, run) * mv, s * 0.1 * mv, 0)
	rot[HEAD] += Vector3(-lerpf(0.02, 0.14, run) * mv, -s * 0.08 * mv, 0)
	rot[HIPS] = Vector3(0, -s * 0.09 * mv, c * 0.03 * mv)
	rot[SKIRT] = Vector3(sin(phase * 2.0) * 0.03 * mv, 0, s * 0.03 * mv)
	hip_y = (absf(c) * lerpf(0.035, 0.075, run) - 0.025) * mv + br * 0.003 * (1.0 - mv)
	if airborne:
		rot[LEG_L] = Vector3(-0.75, 0, 0)
		rot[LEG_R] = Vector3(0.2, 0, 0)
		rot[SHIN_L] = Vector3(1.0, 0, 0)
		rot[SHIN_R] = Vector3(0.6, 0, 0)
		rot[ARM_L] = Vector3(-0.5, 0, 0.9)
		rot[ARM_R] = Vector3(-0.5, 0, -0.9)
	if sitting:
		rot[LEG_L] = Vector3(-1.45, 0.22, 0)
		rot[LEG_R] = Vector3(-1.45, -0.22, 0)
		rot[SHIN_L] = Vector3(1.35, 0, 0)
		rot[SHIN_R] = Vector3(1.35, 0, 0)
		rot[ARM_L] = Vector3(-0.55, -0.1, 0.05)
		rot[ARM_R] = Vector3(-0.55, 0.1, -0.05)
		rot[FORE_L] = Vector3(-0.35, 0, 0)
		rot[FORE_R] = Vector3(-0.35, 0, 0)
		rot[SKIRT] = Vector3(-0.9, 0, 0)
		hip_y = -0.34
	if mounted:
		rot[LEG_L] = Vector3(-0.95, 0.1, 0.62)
		rot[LEG_R] = Vector3(-0.95, -0.1, -0.62)
		rot[SHIN_L] = Vector3(0.95, 0, -0.3)
		rot[SHIN_R] = Vector3(0.95, 0, 0.3)
		rot[ARM_L] = Vector3(-0.75, -0.2, 0.05)
		rot[ARM_R] = Vector3(-0.75, 0.2, -0.05)
		rot[FORE_L] = Vector3(-0.6, 0, 0)
		rot[FORE_R] = Vector3(-0.6, 0, 0)
		rot[SPINE] = Vector3(0.1, 0, 0)
		rot[SKIRT] = Vector3(-0.5, 0, 0)
	if fishing and _act == "":
		rot[ARM_R] = Vector3(-0.85, 0.25, 0)
		rot[FORE_R] = Vector3(-0.45 + sin(_t * 1.5) * 0.03, 0, 0)
		rot[ARM_L] = Vector3(-0.8, -0.5, 0)
		rot[FORE_L] = Vector3(-0.75, 0, 0)

	var tool := carry
	if fishing:
		tool = "pancing"
	if _act != "":
		_act_t += delta / float(ACT_TIME.get(_act, 0.8))
		if ACT_TOOL.has(_act):
			tool = ACT_TOOL[_act]
		hip_y += _apply_act(_act, minf(_act_t, 1.0), rot)
		if _act_t >= 1.0:
			_act = ""
	_show_tool(tool)

	var kf := 1.0 - exp(-(26.0 if _act != "" else 18.0) * delta)
	for i in POS.size():
		if i == EYES:
			continue
		var q := Quaternion.from_euler(rot[i])
		skel.set_bone_pose_rotation(i, skel.get_bone_pose_rotation(i).slerp(q, kf))
	skel.set_bone_pose_position(HIPS, Vector3(0, lerpf(skel.get_bone_pose_position(HIPS).y, 0.72 + hip_y, kf), 0))
	_blink -= delta
	if _blink < 0.0:
		_blink = randf_range(1.8, 4.8)
	skel.set_bone_pose_scale(EYES, Vector3(1, 0.1 if _blink < 0.11 else 1.0, 1))

## Kurva: angkat pelan, ayun cepat, kembali.
func _swing(t: float) -> float:
	if t < 0.42:
		return smoothstep(0.0, 0.42, t)
	if t < 0.6:
		return 1.0 - 2.0 * smoothstep(0.42, 0.6, t)
	return -1.0 + smoothstep(0.68, 1.0, t)

func _apply_act(id: String, t: float, rot: Array) -> float:
	var env := sin(PI * t)
	match id:
		"hoe", "mine":
			var w := _swing(t)
			rot[ARM_R] = Vector3(-1.5 - w * 1.15, 0.28, 0)
			rot[ARM_L] = Vector3(-1.45 - w * 1.1, -0.42, 0)
			rot[FORE_R] = Vector3(-0.35 - maxf(w, 0.0) * 0.7, 0, 0)
			rot[FORE_L] = Vector3(-0.5 - maxf(w, 0.0) * 0.6, 0, 0)
			rot[SPINE] = Vector3(0.22 - w * 0.36, 0, 0)
			rot[HEAD] = Vector3(-0.05 + w * 0.15, 0, 0)
			rot[LEG_L] = Vector3(-0.4, 0, 0)
			rot[SHIN_L] = Vector3(0.45, 0, 0)
			rot[LEG_R] = Vector3(0.3, 0, 0)
			rot[SHIN_R] = Vector3(0.15, 0, 0)
			return -0.05 - maxf(-w, 0.0) * 0.05
		"chop":
			var w := _swing(t)
			rot[SPINE] = Vector3(0.12, -w * 0.85, 0)
			rot[HIPS] = Vector3(0, -w * 0.25, 0)
			rot[HEAD] = Vector3(0, w * 0.8, 0)
			rot[ARM_R] = Vector3(-1.3, -0.1 - w * 0.55, -0.15)
			rot[FORE_R] = Vector3(-0.45 - maxf(w, 0.0) * 0.6, 0, -0.9)
			rot[ARM_L] = Vector3(-1.3, -0.6 - w * 0.4, 0)
			rot[FORE_L] = Vector3(-0.5, 0, 0)
			rot[LEG_L] = Vector3(-0.3, 0, 0.1)
			rot[LEG_R] = Vector3(0.25, 0, -0.1)
			return -0.04
		"water":
			var e := smoothstep(0.0, 0.2, t) * (1.0 - smoothstep(0.85, 1.0, t))
			rot[SPINE] = Vector3(0.18 * e, sin(t * 9.0) * 0.12 * e, 0)
			rot[ARM_R] = Vector3(-0.75 * e, 0.25 * e, -0.05)
			rot[FORE_R] = Vector3(-0.35 + 0.35 * e, 0, 0)
			rot[ARM_L] = Vector3(-0.7 * e, -0.55 * e, 0)
			rot[FORE_L] = Vector3(-0.6 * e, 0, 0)
			return -0.02 * e
		"plant", "harvest":
			rot[SPINE] = Vector3(0.85 * env, 0, 0)
			rot[HEAD] = Vector3(-0.2 * env, 0, 0)
			rot[LEG_L] = Vector3(-1.15 * env, 0, 0)
			rot[SHIN_L] = Vector3(1.55 * env, 0, 0)
			rot[LEG_R] = Vector3(-0.85 * env, 0, 0)
			rot[SHIN_R] = Vector3(1.6 * env, 0, 0)
			if id == "harvest" and t > 0.55:
				var u := smoothstep(0.55, 0.8, t) * (1.0 - smoothstep(0.92, 1.0, t))
				rot[ARM_R] = Vector3(-2.7 * u - 0.9 * env, 0, -0.1)
				rot[ARM_L] = Vector3(-2.7 * u - 0.9 * env, 0, 0.1)
			else:
				rot[ARM_R] = Vector3(-0.9 * env, 0.2, 0)
				rot[ARM_L] = Vector3(-0.9 * env, -0.2, 0)
			rot[FORE_R] = Vector3(-0.35, 0, 0)
			rot[FORE_L] = Vector3(-0.35, 0, 0)
			return -0.22 * env
		"wave":
			var e := smoothstep(0.0, 0.15, t) * (1.0 - smoothstep(0.85, 1.0, t))
			rot[ARM_R] = Vector3(-0.15, 0, -2.45 * e)
			rot[FORE_R] = Vector3(0, 0, (0.3 + sin(t * 26.0) * 0.45) * -e)
			rot[HEAD] = Vector3(0, 0, 0.1 * e)
		"talk":
			rot[ARM_R] = Vector3(-0.55 * env, 0, -0.15)
			rot[FORE_R] = Vector3(-1.15 * env + sin(t * 14.0) * 0.2 * env, 0, 0)
			rot[HEAD] = Vector3(sin(t * 11.0) * 0.07 * env, 0, 0)
		"cast":
			var w := _swing(t)
			rot[ARM_R] = Vector3(-1.1 - w * 1.1, 0.15, 0)
			rot[FORE_R] = Vector3(-0.4 - maxf(w, 0.0) * 0.8, 0, 0)
			rot[ARM_L] = Vector3(-0.9 - w * 0.6, -0.5, 0)
			rot[FORE_L] = Vector3(-0.7, 0, 0)
			rot[SPINE] = Vector3(0.08 - w * 0.2, 0, 0)
		"eat":
			rot[ARM_R] = Vector3(-1.05 * env, 0.35 * env, 0)
			rot[FORE_R] = Vector3(-1.9 * env, 0, 0)
			rot[HEAD] = Vector3(0.08 * sin(t * 22.0) * env, 0, 0)
		"give":
			rot[ARM_R] = Vector3(-1.25 * env, 0.2, 0)
			rot[ARM_L] = Vector3(-1.25 * env, -0.2, 0)
			rot[FORE_R] = Vector3(-0.3, 0, 0)
			rot[FORE_L] = Vector3(-0.3, 0, 0)
			rot[SPINE] = Vector3(0.15 * env, 0, 0)
		"joget":
			var s := sin(t * TAU * 3.0)
			var e := smoothstep(0.0, 0.1, t) * (1.0 - smoothstep(0.9, 1.0, t))
			rot[HIPS] = Vector3(0, s * 0.35 * e, s * 0.14 * e)
			rot[SPINE] = Vector3(0.05, -s * 0.3 * e, -s * 0.12 * e)
			rot[ARM_R] = Vector3(-1.1 * e, 0.2, (-0.6 - s * 0.5) * e)
			rot[ARM_L] = Vector3(-1.1 * e, -0.2, (0.6 - s * 0.5) * e)
			rot[FORE_R] = Vector3(-1.2 * e + s * 0.3, 0, 0)
			rot[FORE_L] = Vector3(-1.2 * e - s * 0.3, 0, 0)
			rot[LEG_L] = Vector3(-maxf(0.0, s) * 0.5 * e, 0, 0.05)
			rot[SHIN_L] = Vector3(maxf(0.0, s) * 0.8 * e, 0, 0)
			rot[LEG_R] = Vector3(-maxf(0.0, -s) * 0.5 * e, 0, -0.05)
			rot[SHIN_R] = Vector3(maxf(0.0, -s) * 0.8 * e, 0, 0)
			return absf(s) * 0.05 * e
		"elus":
			rot[SPINE] = Vector3(0.7 * env, 0, 0)
			rot[LEG_L] = Vector3(-1.3 * env, 0, 0)
			rot[SHIN_L] = Vector3(1.8 * env, 0, 0)
			rot[LEG_R] = Vector3(-0.6 * env, 0, 0)
			rot[SHIN_R] = Vector3(1.7 * env, 0, 0)
			rot[ARM_R] = Vector3(-0.9 * env, sin(t * 20.0) * 0.25 * env, 0)
			return -0.24 * env
		"cheer":
			var j := absf(sin(t * PI * 3.0))
			rot[ARM_R] = Vector3(-0.2, 0, -2.6 * env)
			rot[ARM_L] = Vector3(-0.2, 0, 2.6 * env)
			return j * 0.12 * env
	return 0.0
