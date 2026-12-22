class_name MiniGame
extends Control
## Lomba festival. Tiga permainan singkat, semuanya cukup dengan sentuhan:
## tangkap (geser keranjang), kentongan (ketuk kiri/kanan ikut irama), karung (ketuk bergantian).

signal finished(kind: String, score: int, medal: int)     # medal 0..3 (3 = emas)

const INFO := {
	"tangkap": ["Hujan Hadiah", "Geser keranjang ke kiri dan kanan. Tangkap yang manis-manis, hindari batu!"],
	"kentongan": ["Tabuh Kentongan", "Ketuk sisi kiri atau kanan layar saat bulatan menyentuh garis."],
	"karung": ["Balap Karung", "Ketuk kiri, kanan, kiri, kanan secepat mungkin. Salah sisi berarti tersandung!"],
}
const MEDAL := ["Ikut Meramaikan", "Medali Perunggu", "Medali Perak", "Medali Emas"]

var kind := "tangkap"
var icons: Array = ["marigold", "mawar", "aster"]
var state := "intro"         # intro, main, hasil
var t := 0.0
var score := 0
var medal := 0
var _x := 0.5
var _things: Array = []      # tangkap: [x, y, v, id, putar]  kentongan: [waktu, sisi, status]
var _next := 0.0
var _fx: Array = []          # [pos, umur, teks, warna]
var _side := -1
var _v := 0.0
var _dist := 0.0
var _trip := 0.0
var _hop := 0.0
var _rivals: Array = []
var _combo := 0
var _hit := [0.0, 0.0]
const LEN := {"tangkap": 30.0, "kentongan": 27.0, "karung": 40.0}
const BPM := 126.0

func setup(k: String, ic: Array = []) -> void:
	kind = k
	if not ic.is_empty():
		icons = ic
	UIUtil.fill(self)
	mouse_filter = Control.MOUSE_FILTER_STOP

func begin() -> void:
	state = "main"
	t = 0.0
	Suara.sfx("naik", -6.0)
	if kind == "kentongan":
		var beat := 60.0 / BPM
		var rng := RandomNumberGenerator.new()
		rng.seed = GameState.day * 77 + 5
		var pos := 4.0
		while pos * beat < LEN["kentongan"] - 2.5:
			_things.append([pos * beat, rng.randi() % 2, 0])
			pos += [1.0, 1.0, 1.0, 0.5, 2.0][rng.randi() % 5] if pos > 16.0 else [1.0, 2.0][rng.randi() % 2]
	elif kind == "karung":
		_rivals = [["tejo", 0.0, 5.3], ["bima", 0.0, 4.7], ["yanto", 0.0, 4.1]]

func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch and e.pressed:
		get_viewport().set_input_as_handled()
		_tap(e.position)
	elif e is InputEventScreenDrag and state == "main" and kind == "tangkap":
		_x = clampf(e.position.x / size.x, 0.06, 0.94)

func _tap(p: Vector2) -> void:
	match state:
		"intro":
			if t > 0.4:
				begin()
		"hasil":
			if t > 0.8:
				finished.emit(kind, score, medal)
				queue_free()
		"main":
			match kind:
				"tangkap": _x = clampf(p.x / size.x, 0.06, 0.94)
				"kentongan": _strike(0 if p.x < size.x * 0.5 else 1)
				"karung": _hop_side(0 if p.x < size.x * 0.5 else 1)

func _strike(side: int) -> void:
	_hit[side] = 1.0
	var best := -1
	for i in _things.size():
		if _things[i][2] == 0 and _things[i][1] == side and absf(_things[i][0] - t) < 0.2 and (best < 0 or absf(_things[i][0] - t) < absf(_things[best][0] - t)):
			best = i
	Suara.sfx("papan%d" % side, 4.0, 0.02, 1.5 + side * 0.4)
	var at := Vector2(size.x * (0.3 if side == 0 else 0.7), size.y * 0.74)
	if best < 0:
		_combo = 0
		_fx.append([at, 0.0, "Luput", Color(1, 0.7, 0.6)])
		return
	var d := absf(_things[best][0] - t)
	_things[best][2] = 1
	_combo += 1
	score += 3 if d < 0.08 else 2
	_fx.append([at, 0.0, "Pas!" if d < 0.08 else "Bagus", UIKit.GOLD if d < 0.08 else Color(0.8, 1, 0.75)])

func _hop_side(side: int) -> void:
	if _trip > 0.0:
		return
	if side == _side:
		_trip = 0.7
		_v *= 0.25
		_side = -1
		Suara.sfx("gagal", -6.0)
		_fx.append([Vector2(size.x * 0.4, size.y * 0.7), 0.0, "Tersandung!", Color(1, 0.6, 0.5)])
		return
	_side = side
	_v = minf(_v + 1.15, 7.4)
	_hop = 1.0
	Suara.sfx("tanah%d" % side, 0.0, 0.05)

func _process(delta: float) -> void:
	t += delta
	for f in _fx:
		f[1] += delta
	_fx = _fx.filter(func(f): return f[1] < 0.8)
	for i in 2:
		_hit[i] = maxf(0.0, _hit[i] - delta * 5.0)
	if state == "main":
		call("_run_" + kind, delta)
	queue_redraw()

func _end(m: int) -> void:
	medal = m
	state = "hasil"
	t = 0.0
	Suara.sfx("misi" if m > 0 else "gagal")

func _run_tangkap(delta: float) -> void:
	_next -= delta
	if _next <= 0.0 and t < LEN["tangkap"] - 2.0:
		_next = lerpf(0.78, 0.4, t / LEN["tangkap"])
		var bad := randf() < 0.24
		_things.append([randf_range(0.08, 0.92), -0.08, randf_range(0.34, 0.46) + t * 0.007, "batu" if bad else icons.pick_random(), randf() * TAU])
	for th in _things:
		th[1] += th[2] * delta
		if th[1] > 0.74 and th[1] < 0.84 and absf(th[0] - _x) < 0.075:
			th[1] = 9.0
			var at := Vector2(_x * size.x, size.y * 0.72)
			if th[3] == "batu":
				score = maxi(0, score - 2)
				Suara.sfx("tambang", -6.0)
				_fx.append([at, 0.0, "-2", Color(1, 0.55, 0.45)])
			else:
				score += 1
				Suara.sfx("ambil", -3.0, 0.08)
				_fx.append([at, 0.0, "+1", Color(1, 0.95, 0.5)])
	_things = _things.filter(func(x): return x[1] < 1.1)
	if t >= LEN["tangkap"]:
		_end(3 if score >= 26 else (2 if score >= 17 else (1 if score >= 8 else 0)))

func _run_kentongan(_delta: float) -> void:
	for n in _things:
		if n[2] == 0 and t - n[0] > 0.2:
			n[2] = 2
			_combo = 0
	if t >= LEN["kentongan"]:
		var full := maxi(1, _things.size() * 3)
		var pct := score * 100 / full
		score = pct
		_end(3 if pct >= 80 else (2 if pct >= 58 else (1 if pct >= 32 else 0)))

func _run_karung(delta: float) -> void:
	_trip = maxf(0.0, _trip - delta)
	_hop = maxf(0.0, _hop - delta * 4.5)
	_v = maxf(0.0, _v - delta * (3.4 + _v * 0.35))
	_dist += _v * delta
	for r in _rivals:
		r[1] += float(r[2]) * delta * (0.82 + 0.3 * sin(t * 1.7 + float(r[2]) * 9.0)) * (0.0 if t < 0.6 else 1.0)
	if _dist >= 100.0 or t >= LEN["karung"]:
		var ahead := 0
		for r in _rivals:
			if r[1] > _dist:
				ahead += 1
		score = maxi(0, 100 - ahead * 25) if _dist >= 100.0 else int(_dist * 0.5)
		_end(3 - ahead if _dist >= 100.0 else 0)

# ---------------------------------------------------------------------------
# Gambar
# ---------------------------------------------------------------------------
func _txt(p: Vector2, s: String, sz: int, c: Color, w: int = 700) -> void:
	var f := UIKit.font(w)
	draw_string_outline(f, p - Vector2(500, 0), s, HORIZONTAL_ALIGNMENT_CENTER, 1000, sz, int(sz * 0.38), Color(0.22, 0.13, 0.08, 0.95 * c.a))
	draw_string(f, p - Vector2(500, 0), s, HORIZONTAL_ALIGNMENT_CENTER, 1000, sz, c)

func _pic(id: String, c: Vector2, s: float, rot: float = 0.0) -> void:
	var tx := IconAtlas.tex(id)
	draw_set_transform(c, rot, Vector2.ONE)
	draw_texture_rect(tx, Rect2(-s * 0.5, -s * 0.5, s, s), false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw() -> void:
	var w := size.x
	var h := size.y
	# langit senja & bukit
	for i in 12:
		draw_rect(Rect2(0, h * i / 12.0, w, h / 12.0 + 1), Color(0.35, 0.62, 0.86).lerp(Color(1.0, 0.82, 0.6), i / 11.0))
	for k in 3:
		var pts := PackedVector2Array([Vector2(0, h)])
		for i in 21:
			pts.append(Vector2(w * i / 20.0, h * (0.62 + k * 0.09) - sin(i * 0.55 + k * 2.0) * h * 0.05))
		pts.append(Vector2(w, h))
		draw_colored_polygon(pts, [Color(0.5, 0.68, 0.52), Color(0.46, 0.7, 0.38), Color(0.4, 0.62, 0.3)][k])
	# lampion
	for i in 13:
		var lx := w * (i + 0.5) / 13.0
		var ly := 30.0 + sin(i * PI / 12.0) * 34.0
		draw_line(Vector2(lx - w / 26.0, 30.0 + sin((i - 0.5) * PI / 12.0) * 34.0 - 8), Vector2(lx + w / 26.0, 30.0 + sin((i + 0.5) * PI / 12.0) * 34.0 - 8), Color(0.35, 0.22, 0.14), 2.0)
		draw_circle(Vector2(lx, ly + 8), 13.0, [Color(0.95, 0.4, 0.3), Color(1, 0.78, 0.32), Color(0.96, 0.55, 0.68)][i % 3])
	call("_draw_" + kind, w, h)
	for f in _fx:
		_txt(f[0] - Vector2(0, f[1] * 70.0), f[2], 32, Color(f[3], 1.0 - f[1] / 0.8))
	if state == "main":
		var left := maxf(0.0, float(LEN[kind]) - t)
		_txt(Vector2(w * 0.5, 104), INFO[kind][0], 30, UIKit.PAPER)
		_txt(Vector2(w * 0.86, 110), "%d dtk" % int(ceil(left)), 28, UIKit.GOLD if left > 6.0 else Color(1, 0.55, 0.45))
		if kind != "karung":
			_txt(Vector2(w * 0.13, 110), "Nilai %d" % score, 28, UIKit.PAPER)
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.12, 0.07, 0.04, 0.55))
	var r := Rect2(w * 0.5 - 380, h * 0.5 - 170, 760, 340)
	draw_style_box(UIKit.box(UIKit.PAPER, 26, UIKit.WOOD, 7), r)
	var f6 := UIKit.font(700)
	if state == "intro":
		draw_string(f6, r.position + Vector2(0, 88), INFO[kind][0], HORIZONTAL_ALIGNMENT_CENTER, 760, 46, UIKit.INK)
		draw_multiline_string(UIKit.font(500), r.position + Vector2(60, 150), INFO[kind][1], HORIZONTAL_ALIGNMENT_CENTER, 640, 25, 3, UIKit.INK_SOFT)
		draw_string(f6, r.position + Vector2(0, 296), "Ketuk untuk mulai", HORIZONTAL_ALIGNMENT_CENTER, 760, 28, UIKit.GREEN.darkened(0.15))
	else:
		var mc: Color = [UIKit.INK_SOFT, Color(0.78, 0.5, 0.3), Color(0.72, 0.75, 0.8), UIKit.GOLD][medal]
		var c := r.position + Vector2(380, 92)
		var pop := minf(1.0, t * 4.0)
		draw_circle(c, 52 * pop, mc.darkened(0.2))
		draw_circle(c, 43 * pop, mc)
		UIKit.glyph(self, "star", c, 28 * pop, mc.lightened(0.5))
		draw_string(f6, r.position + Vector2(0, 198), MEDAL[medal], HORIZONTAL_ALIGNMENT_CENTER, 760, 40, UIKit.INK)
		draw_string(UIKit.font(500), r.position + Vector2(0, 240), "Nilai %d" % score, HORIZONTAL_ALIGNMENT_CENTER, 760, 26, UIKit.INK_SOFT)
		draw_string(f6, r.position + Vector2(0, 302), "Ketuk untuk lanjut", HORIZONTAL_ALIGNMENT_CENTER, 760, 25, UIKit.GREEN.darkened(0.15))

func _draw_tangkap(w: float, h: float) -> void:
	for th in _things:
		if th[1] < 1.05:
			_pic(th[3], Vector2(th[0] * w, th[1] * h), 78.0, sin(t * 2.0 + th[4]) * 0.4)
	var c := Vector2(_x * w, h * 0.82)
	var b := Color(0.8, 0.6, 0.34)
	draw_arc(c + Vector2(0, -12), 62, PI * 1.05, PI * 1.95, 24, b.darkened(0.25), 8.0, true)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-74, -24), c + Vector2(74, -24), c + Vector2(54, 42), c + Vector2(-54, 42)]), b)
	for i in 3:
		draw_line(c + Vector2(-70 + i * 6, -10 + i * 17), c + Vector2(70 - i * 6, -10 + i * 17), b.darkened(0.2), 4.0)
	draw_style_box(UIKit.box(b.lightened(0.15), 8), Rect2(c + Vector2(-80, -32), Vector2(160, 16)))

func _draw_kentongan(w: float, h: float) -> void:
	var y := h * 0.74
	for s in 2:
		var x := w * (0.3 if s == 0 else 0.7)
		draw_rect(Rect2(x - 58, 130, 116, h - 130), Color(0.3, 0.18, 0.1, 0.32))
		draw_circle(Vector2(x, y), 56.0 + _hit[s] * 10.0, Color(0.5, 0.32, 0.18))
		draw_circle(Vector2(x, y), 46.0, Color(0.93, 0.8, 0.55) if _hit[s] <= 0.0 else UIKit.GOLD)
		draw_arc(Vector2(x, y), 46.0, 0, TAU, 40, UIKit.WOOD, 5.0, true)
		_txt(Vector2(x, h - 34), "KIRI" if s == 0 else "KANAN", 24, UIKit.PAPER)
	for n in _things:
		var dt: float = n[0] - t
		if n[2] == 0 and dt < 1.9 and dt > -0.2:
			var c := Vector2(w * (0.3 if n[1] == 0 else 0.7), y - dt * (y - 120.0) / 1.9)
			draw_circle(c, 36.0, Color(0.35, 0.15, 0.1))
			draw_circle(c, 31.0, Color(0.93, 0.42, 0.32) if n[1] == 0 else Color(0.36, 0.62, 0.8))
			draw_circle(c - Vector2(9, 10), 8.0, Color(1, 1, 1, 0.5))
	if _combo >= 4:
		_txt(Vector2(w * 0.5, h * 0.5), "%d beruntun!" % _combo, 34, UIKit.GOLD)

func _draw_karung(w: float, h: float) -> void:
	var rows := _rivals + [["", _dist, 0.0]]
	for i in rows.size():
		var y := h * (0.36 + i * 0.155)
		draw_style_box(UIKit.box(Color(0.72, 0.56, 0.36, 0.92), 14), Rect2(w * 0.06, y - 6, w * 0.88, 62))
		draw_line(Vector2(w * 0.9, y - 6), Vector2(w * 0.9, y + 56), Color(1, 1, 1, 0.9), 8.0)
		var me: bool = rows[i][0] == ""
		var x := w * 0.1 + w * 0.8 * clampf(float(rows[i][1]) / 100.0, 0.0, 1.0)
		var up := absf(sin(t * 7.0 + i)) * 26.0 if not me else sin(_hop * PI) * 34.0
		if state != "main":
			up = 0.0
		var c := Vector2(x, y + 14 - up)
		var tilt := 0.7 if me and _trip > 0.0 else 0.0
		draw_set_transform(c, tilt, Vector2.ONE)
		draw_style_box(UIKit.box(Color(0.84, 0.72, 0.5) if not me else Color(0.95, 0.8, 0.45), 9, Color(0.55, 0.4, 0.24), 3), Rect2(-24, -8, 48, 50))
		if me:
			draw_circle(Vector2(0, -30), 21, Color(0.93, 0.73, 0.56))
			draw_colored_polygon(PackedVector2Array([Vector2(-36, -36), Vector2(0, -66), Vector2(36, -36)]), Color(0.9, 0.72, 0.36))
			for ex in [-7.0, 9.0]:
				draw_circle(Vector2(ex, -27), 3.2, Color(0.15, 0.1, 0.1))
		else:
			draw_texture_rect(IconAtlas.tex("npc_" + str(rows[i][0])), Rect2(-36, -72, 72, 72), false)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for s in 2:
		var on := state == "main" and _trip <= 0.0 and s != _side
		_txt(Vector2(w * (0.16 if s == 0 else 0.84), h - 28), "KIRI" if s == 0 else "KANAN", 34, UIKit.GOLD if on else Color(0.8, 0.75, 0.68))
