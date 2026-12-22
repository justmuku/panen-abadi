class_name MeshKit
extends RefCounted
## Perakit mesh berwarna-vertex. Banyak bentuk digabung jadi satu mesh = satu draw call.
## Titik a,b,c ditulis berlawanan jarum jam dilihat dari luar.

const PLAIN := 0.0
const LEAF := 1.0
const LAMP := 2.0
const GLOW := 3.0

var verts := PackedVector3Array()
var norms := PackedVector3Array()
var cols := PackedColorArray()
var uvs := PackedVector2Array()
var bones := PackedInt32Array()
var weights := PackedFloat32Array()

var xf := Transform3D.IDENTITY
var kind := PLAIN
var sway := 0.0
var bone := -1        # -1 = tanpa rangka
var rng := RandomNumberGenerator.new()

func _init(p_seed: int = 1) -> void:
	rng.seed = p_seed

func at(p: Vector3, rot: Vector3 = Vector3.ZERO, sc: Vector3 = Vector3.ONE) -> MeshKit:
	xf = Transform3D(Basis.from_euler(rot) * Basis.from_scale(sc), p)
	return self

func reset() -> MeshKit:
	xf = Transform3D.IDENTITY
	kind = PLAIN
	sway = 0.0
	return self

func vary(c: Color, amt: float) -> Color:
	var d := rng.randf_range(-amt, amt)
	return Color(clampf(c.r + d, 0, 1), clampf(c.g + d, 0, 1), clampf(c.b + d * 0.8, 0, 1))

func _v(p: Vector3, n: Vector3, c: Color, sw: float, b0: int, b1: int, w1: float) -> void:
	verts.append(p)
	norms.append(n)
	cols.append(c)
	uvs.append(Vector2(kind, sw))
	if bone >= 0:
		bones.append_array(PackedInt32Array([b0, b1, 0, 0]))
		weights.append_array(PackedFloat32Array([1.0 - w1, w1, 0.0, 0.0]))

func tri(a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
	var pa := xf * a
	var pb := xf * b
	var pc := xf * c
	var n := (pb - pa).cross(pc - pa).normalized()
	for p in [pa, pc, pb]:
		_v(p, n, col, sway, maxi(bone, 0), 0, 0.0)

func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
	tri(a, b, c, col)
	tri(a, c, d, col)

## Dua sisi (daun, kain, layar)
func sheet(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
	quad(a, b, c, d, col)
	quad(d, c, b, a, col.darkened(0.12))

func box(p: Vector3, s: Vector3, col: Color, top: float = 1.0) -> void:
	var h := s * 0.5
	var tx := h.x * top
	var tz := h.z * top
	var a := p + Vector3(-h.x, -h.y, h.z)
	var b := p + Vector3(h.x, -h.y, h.z)
	var c := p + Vector3(h.x, -h.y, -h.z)
	var d := p + Vector3(-h.x, -h.y, -h.z)
	var e := p + Vector3(-tx, h.y, tz)
	var f := p + Vector3(tx, h.y, tz)
	var g := p + Vector3(tx, h.y, -tz)
	var i := p + Vector3(-tx, h.y, -tz)
	quad(a, b, f, e, col)
	quad(b, c, g, f, col)
	quad(c, d, i, g, col)
	quad(d, a, e, i, col)
	quad(e, f, g, i, col)
	quad(d, c, b, a, col.darkened(0.2))

## Tabung lentur. rings: [pusat, rx, rz, warna, (tulang0, tulang1, bobot1), (goyang)]
func tube(rings: Array, sides: int = 8, cap_a: bool = true, cap_b: bool = true) -> void:
	var pts: Array = []
	var nrm: Array = []
	for ri in rings.size():
		var r: Array = rings[ri]
		var prev: Array = rings[maxi(ri - 1, 0)]
		var nxt: Array = rings[mini(ri + 1, rings.size() - 1)]
		var axis: Vector3 = (nxt[0] as Vector3) - (prev[0] as Vector3)
		var l := axis.length()
		axis = axis / l if l > 0.0001 else Vector3.UP
		var side := axis.cross(Vector3.BACK)
		if side.length() < 0.2:
			side = axis.cross(Vector3.RIGHT)
		side = -side.normalized() if axis.y < 0.0 else side.normalized()
		var fwd := side.cross(axis).normalized()
		var slope := (float(prev[1]) - float(nxt[1])) / maxf(l, 0.001)
		var pr: Array = []
		var nr: Array = []
		for k in sides + 1:
			var ang := TAU * k / sides
			var dirv := side * cos(ang) + fwd * sin(ang)
			pr.append(xf * ((r[0] as Vector3) + side * cos(ang) * float(r[1]) + fwd * sin(ang) * float(r[2])))
			nr.append((xf.basis * (dirv + axis * slope)).normalized())
		pts.append(pr)
		nrm.append(nr)
	for ri in rings.size() - 1:
		for k in sides:
			_tq(pts, nrm, rings, ri, k)
	for e in 2:
		if (e == 0 and not cap_a) or (e == 1 and not cap_b):
			continue
		var r2: Array = rings[0 if e == 0 else rings.size() - 1]
		var pr2: Array = pts[0 if e == 0 else pts.size() - 1]
		var ctr := xf * (r2[0] as Vector3)
		for k in sides:
			var p1: Vector3 = pr2[k]
			var p2: Vector3 = pr2[k + 1]
			_free_tri(ctr, p1 if e == 0 else p2, p2 if e == 0 else p1, r2)

func _free_tri(a: Vector3, b: Vector3, c: Vector3, r: Array) -> void:
	var n := (b - a).cross(c - a).normalized()
	var bi := _bone_of(r)
	var sw: float = float(r[5]) if r.size() > 5 else sway
	for p in [a, c, b]:
		_v(p, n, r[3], sw, bi[0], bi[1], bi[2])

func _bone_of(r: Array) -> Array:
	if r.size() > 4 and r[4] is Array:
		return r[4]
	return [maxi(bone, 0), 0, 0.0]

func _tq(pts: Array, nrm: Array, rings: Array, ri: int, k: int) -> void:
	for t in [[0, 0], [0, 1], [1, 1], [0, 0], [1, 1], [1, 0]]:
		var rr: int = ri + int(t[0])
		var kk: int = k + int(t[1])
		var r: Array = rings[rr]
		var bi := _bone_of(r)
		var sw: float = float(r[5]) if r.size() > 5 else sway
		_v(pts[rr][kk], nrm[rr][kk], r[3], sw, bi[0], bi[1], bi[2])

func cyl(p: Vector3, r0: float, r1: float, h: float, col: Color, sides: int = 8) -> void:
	tube([[p, r0, r0, col], [p + Vector3(0, h, 0), r1, r1, col]], sides)

func rod(a: Vector3, b: Vector3, r0: float, r1: float, col: Color, sides: int = 6) -> void:
	tube([[a, r0, r0, col], [b, r1, r1, col]], sides)

## Bola/elips halus. jitter = tak beraturan (daun, batu). shade = bawah lebih gelap.
func ball(p: Vector3, r: Vector3, col: Color, rings: int = 6, sides: int = 9, jitter: float = 0.0, shade: float = 0.0, flat: bool = false) -> void:
	var grid: Array = []
	for i in rings + 1:
		var row: Array = []
		var th := PI * i / rings
		for k in sides:
			var ph := TAU * k / sides
			var d := Vector3(sin(th) * cos(ph), cos(th), sin(th) * sin(ph))
			var j := 1.0 + (rng.randf_range(-jitter, jitter) if i > 0 and i < rings else 0.0)
			row.append([p + d * r * j, d])
		row.append(row[0])
		grid.append(row)
	for i in rings:
		for k in sides:
			var a: Array = grid[i][k]
			var b: Array = grid[i][k + 1]
			var c: Array = grid[i + 1][k + 1]
			var d2: Array = grid[i + 1][k]
			if i > 0:
				_ball_tri(a, b, c, r, col, shade, flat)
			if i < rings - 1:
				_ball_tri(a, c, d2, r, col, shade, flat)

func _ball_tri(a: Array, b: Array, c: Array, r: Vector3, col: Color, shade: float, flat: bool) -> void:
	var pa := xf * (a[0] as Vector3)
	var pb := xf * (b[0] as Vector3)
	var pc := xf * (c[0] as Vector3)
	var fn := (pb - pa).cross(pc - pa).normalized()
	var fcol := vary(col, 0.025) if flat else col
	for q in [[a, pa], [c, pc], [b, pb]]:
		var d: Vector3 = q[0][1]
		var n := fn if flat else (xf.basis * (d / r)).normalized()
		var cc := fcol.darkened(clampf((0.35 - d.y) * shade, 0.0, 0.6)) if shade > 0.0 else fcol
		_v(q[1], n, cc, sway, maxi(bone, 0), 0, 0.0)

## Helai daun melengkung dari pangkal ke ujung
func blade(base: Vector3, dir: Vector3, length: float, width: float, droop: float, col: Color, seg: int = 3, sw: float = 0.0) -> void:
	var d := dir.normalized()
	var side := d.cross(Vector3.UP)
	side = Vector3.RIGHT if side.length() < 0.05 else side.normalized()
	var keep := sway
	var prev_c := base
	var prev_w := width * 0.35
	for i in range(1, seg + 1):
		var t := float(i) / seg
		var c := base + d * length * t - Vector3(0, droop * t * t, 0)
		var w := width * (sin(PI * (0.18 + t * 0.82)) if i < seg else 0.02)
		sway = sw * t
		sheet(prev_c - side * prev_w, prev_c + side * prev_w, c + side * w, c - side * w, vary(col, 0.02))
		prev_c = c
		prev_w = w
	sway = keep

func commit(mat: Material = null) -> ArrayMesh:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_TEX_UV] = uvs
	if bone >= 0:
		arr[Mesh.ARRAY_BONES] = bones
		arr[Mesh.ARRAY_WEIGHTS] = weights
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	if mat:
		m.surface_set_material(0, mat)
	return m
