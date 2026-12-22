class_name FarmPlot
extends Node3D
## Satu petak kebun. Tanah digambar bersama lewat MultiMesh di world.gd;
## di sini hanya tanamannya, yang membaca GameState.plots[idx].

var idx := 0
var _mesh: MeshInstance3D
var _key := ""
var _spark: Label3D

func refresh(animate: bool = true) -> void:
	var p = GameState.plots.get(str(idx))
	var cid := str(p.get("c", "")) if p != null else ""
	if cid == "" or not Content.CROPS.has(cid):
		_key = ""
		if _mesh:
			_mesh.visible = false
		return
	var r := int(p.get("r", 0))
	var stage := 3 if r == 1 else clampi(int(float(p.get("g", 0)) / float(Content.CROPS[cid]["days"]) * 3.0), 0, 2)
	var key := "%s_%d_%s" % [cid, stage, r == -1]
	if key == _key:
		return
	_key = key
	if _mesh == null:
		_mesh = MeshInstance3D.new()
		_mesh.position.y = 0.1
		_mesh.visibility_range_end = 70.0
		add_child(_mesh)
	_mesh.mesh = Models.crop(cid, stage, r == -1)
	_mesh.visible = true
	_mesh.rotation.y = (idx % 4) * PI * 0.5 if Models.CROP_MODEL.get(cid) != "vine" else 0.0
	if animate and is_inside_tree():
		_mesh.scale = Vector3(0.6, 0.3, 0.6)
		var tw := create_tween()
		tw.tween_property(_mesh, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func shake() -> void:
	if _mesh == null or not _mesh.visible:
		return
	var tw := create_tween()
	for a in [0.14, -0.1, 0.06, 0.0]:
		tw.tween_property(_mesh, "rotation:z", a, 0.08)
