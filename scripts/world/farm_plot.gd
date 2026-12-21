class_name FarmPlot
extends Node3D
## Satu petak kebun. Visual membaca GameState.plots[idx].

var idx := 0
var soil: MeshInstance3D
var crop_holder: Node3D
var crop_mesh: MeshInstance3D
var ready_glow: MeshInstance3D

func _ready() -> void:
	soil = MeshInstance3D.new()
	var q := BoxMesh.new()
	q.size = Vector3(1.55, 0.1, 1.55)
	soil.mesh = q
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.32, 0.22, 0.13)
	m.roughness = 1.0
	soil.material_override = m
	soil.position.y = 0.05
	add_child(soil)

	crop_holder = Node3D.new()
	crop_holder.position.y = 0.1
	add_child(crop_holder)

	crop_mesh = MeshInstance3D.new()
	var cm := StandardMaterial3D.new()
	cm.roughness = 0.8
	crop_mesh.material_override = cm
	crop_holder.add_child(crop_mesh)

	ready_glow = MeshInstance3D.new()
	var gm := BoxMesh.new()
	gm.size = Vector3(1.5, 0.05, 1.5)
	ready_glow.mesh = gm
	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = Color(1.0, 0.95, 0.5, 0.35)
	gmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gmat.emission_enabled = true
	gmat.emission = Color(1.0, 0.9, 0.4)
	gmat.emission_energy_multiplier = 0.6
	ready_glow.material_override = gmat
	ready_glow.position.y = 0.12
	ready_glow.visible = false
	add_child(ready_glow)
	refresh()

func refresh() -> void:
	var p = GameState.plots.get(str(idx))
	soil.visible = p != null
	if p == null:
		crop_holder.visible = false
		ready_glow.visible = false
		return
	var watered := int(p.get("w", 0)) == 1
	var sm := soil.get_surface_override_material(0) as StandardMaterial3D
	if sm:
		sm.albedo_color = Color(0.24, 0.16, 0.1) if watered else Color(0.36, 0.25, 0.15)
	var cid := str(p.get("c", ""))
	if cid == "" or not Content.CROPS.has(cid):
		crop_holder.visible = false
		ready_glow.visible = false
		return
	crop_holder.visible = true
	var crop: Dictionary = Content.CROPS[cid]
	var dead := int(p.get("r", 0)) == -1
	var ready := int(p.get("r", 0)) == 1
	var g := int(p.get("g", 0))
	var frac: float = clampf(float(g) / maxf(1.0, float(crop["days"])), 0.15, 1.0)
	if ready:
		frac = 1.0
	var shape := str(crop["shape"])
	var mesh := BoxMesh.new()
	match shape:
		"round":
			mesh.size = Vector3(0.55, 0.5 * frac + 0.15, 0.55)
		"tall":
			mesh.size = Vector3(0.3, 0.9 * frac + 0.1, 0.3)
		"flower":
			mesh.size = Vector3(0.16, 0.7 * frac + 0.1, 0.16)
		_:
			mesh.size = Vector3(0.5, 0.5 * frac + 0.1, 0.5)
	crop_mesh.mesh = mesh
	var col: Color = Content.col(crop["color"])
	if dead:
		col = Color(0.4, 0.35, 0.3)
	elif not watered and g == 0:
		col = col.lerp(Color(0.6, 0.55, 0.45), 0.25)
	var m2 := crop_mesh.get_surface_override_material(0) as StandardMaterial3D
	if m2 == null:
		m2 = StandardMaterial3D.new()
		m2.roughness = 0.85
		crop_mesh.material_override = m2
	m2.albedo_color = col
	crop_holder.position.y = 0.1 + (mesh.size.y * 0.5)
	if shape == "flower" and ready and not dead:
		# mahkota bunga kecil di atas
		pass
	ready_glow.visible = ready
