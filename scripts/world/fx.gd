class_name Fx
extends RefCounted
## Nilai bersama untuk semua bahan (musim, salju, malam, angin).

static var _vals := {"leaf_tint": Color(0.42, 0.66, 0.22), "grass_tint": Color(0.36, 0.56, 0.2), "snow_amount": 0.0, "night_glow": 0.0, "wind_power": 1.0}
static var _mats: Array = []
static var _blob: ArrayMesh

static func add(m: ShaderMaterial) -> ShaderMaterial:
	_mats.append(weakref(m))
	for k in _vals:
		m.set_shader_parameter(k, _vals[k])
	return m

static func put(key: String, v: Variant) -> void:
	if _vals.get(key) == v:
		return
	_vals[key] = v
	_mats = _mats.filter(func(w): return w.get_ref() != null)
	for w in _mats:
		(w.get_ref() as ShaderMaterial).set_shader_parameter(key, v)

## Bayangan bulat lembut di tanah: murah dan aman di semua GPU
static func blob() -> ArrayMesh:
	if _blob == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
		g.colors = PackedColorArray([Color(0.05, 0.08, 0.12, 0.5), Color(0.05, 0.08, 0.12, 0.34), Color(0.05, 0.08, 0.12, 0.0)])
		var t := GradientTexture2D.new()
		t.gradient = g
		t.width = 64
		t.height = 64
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		var m := StandardMaterial3D.new()
		m.albedo_texture = t
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.render_priority = -1
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for q in [[-1, -1], [1, -1], [1, 1], [-1, -1], [1, 1], [-1, 1]]:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(q[0], q[1]) * 0.5 + Vector2(0.5, 0.5))
			st.add_vertex(Vector3(q[0], 0, q[1]))
		_blob = st.commit()
		_blob.surface_set_material(0, m)
	return _blob

static func release() -> void:
	_mats.clear()
	_blob = null
