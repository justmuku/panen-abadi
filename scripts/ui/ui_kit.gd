class_name UIKit
extends RefCounted
## Gaya tampilan: warna kertas & kayu, huruf, tombol, dan ikon.

const PAPER := Color(0.99, 0.95, 0.85)
const PAPER_D := Color(0.94, 0.87, 0.72)
const INK := Color(0.3, 0.2, 0.13)
const INK_SOFT := Color(0.5, 0.38, 0.27)
const WOOD := Color(0.55, 0.36, 0.21)
const GREEN := Color(0.4, 0.64, 0.3)
const GOLD := Color(0.95, 0.7, 0.2)
const RED := Color(0.85, 0.36, 0.3)
const BLUE := Color(0.32, 0.58, 0.72)

static var _fonts := {}

static func font(weight: int = 500) -> Font:
	if not _fonts.has(weight):
		var f := FontVariation.new()
		f.base_font = preload("res://assets/fonts/Fredoka.ttf")
		f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
		_fonts[weight] = f
	return _fonts[weight]

static func theme() -> Theme:
	var t := Theme.new()
	t.default_font = font(500)
	t.default_font_size = 19
	t.set_color("font_color", "Label", INK)
	var proto := style_button(Button.new(), GREEN)
	for k in ["normal", "hover", "pressed", "disabled"]:
		t.set_stylebox(k, "Button", proto.get_theme_stylebox(k))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		t.set_color(k, "Button", Color.WHITE)
	t.set_font("font", "Button", font(600))
	proto.free()
	t.set_stylebox("panel", "PanelContainer", box(PAPER, 18, WOOD, 4))
	t.set_stylebox("scroll", "VScrollBar", box(Color(0, 0, 0, 0.08), 6))
	t.set_stylebox("grabber", "VScrollBar", box(Color(0.55, 0.36, 0.21, 0.55), 6))
	t.set_stylebox("grabber_highlight", "VScrollBar", box(WOOD, 6))
	t.set_stylebox("grabber_pressed", "VScrollBar", box(WOOD, 6))
	t.set_stylebox("normal", "LineEdit", box(Color(1, 1, 1, 0.9), 10, PAPER_D.darkened(0.15), 2, 12))
	t.set_stylebox("focus", "LineEdit", box(Color(1, 1, 1, 0), 10, GREEN, 3, 12))
	t.set_color("font_color", "LineEdit", INK)
	t.set_color("caret_color", "LineEdit", INK)
	t.set_color("font_placeholder_color", "LineEdit", Color(0.5, 0.4, 0.3, 0.6))
	return t

static func box(c: Color, radius: int = 12, border: Color = Color(0, 0, 0, 0), bw: int = 0, margin: int = 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(radius)
	s.corner_detail = 8
	if bw > 0:
		s.border_color = border
		s.set_border_width_all(bw)
	if margin > 0:
		s.set_content_margin_all(margin)
	return s

static func label(text: String, size: int = 19, color: Color = INK, weight: int = 500) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if weight != 500:
		l.add_theme_font_override("font", font(weight))
	return l

static func wrap(text: String, size: int = 18, color: Color = INK_SOFT) -> Label:
	var l := label(text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l

static func style_button(b: Button, c: Color, size: int = 20, fg: Color = Color.WHITE) -> Button:
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_PASS   # supaya daftar tetap bisa digeser dari atas tombol
	var n := box(c, 14, Color(0, 0, 0, 0), 0, 10)
	n.border_color = c.darkened(0.28)
	n.border_width_bottom = 5
	var p := box(c.darkened(0.1), 14, Color(0, 0, 0, 0), 0, 10)
	p.border_color = c.darkened(0.28)
	p.border_width_bottom = 2
	p.content_margin_top = 13
	var d := box(Color(0.78, 0.72, 0.62), 14, Color(0, 0, 0, 0), 0, 10)
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", n)
	b.add_theme_stylebox_override("pressed", p)
	b.add_theme_stylebox_override("disabled", d)
	for k in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(k, fg)
	b.add_theme_color_override("font_disabled_color", Color(0.45, 0.38, 0.3))
	b.add_theme_font_override("font", font(600))
	b.add_theme_font_size_override("font_size", size)
	return b

static func button(text: String, c: Color, cb: Callable, min_size: Vector2 = Vector2(160, 58), size: int = 20) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	style_button(b, c, size)
	b.pressed.connect(func(): Suara.sfx("klik", -6.0))
	b.pressed.connect(cb)
	return b

static func icon(id: String, size: float = 52.0) -> TextureRect:
	var t := TextureRect.new()
	t.texture = IconAtlas.tex(id)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(size, size)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t

## Lambang sederhana untuk tombol
static func glyph(ci: CanvasItem, id: String, c: Vector2, r: float, col: Color = Color.WHITE) -> void:
	var w := r * 0.2
	match id:
		"bag":
			ci.draw_arc(c + Vector2(0, -r * 0.42), r * 0.36, PI, TAU, 14, col, w, true)
			_rr(ci, Rect2(c + Vector2(-r * 0.72, -r * 0.42), Vector2(r * 1.44, r * 1.25)), r * 0.3, col)
			_rr(ci, Rect2(c + Vector2(-r * 0.4, r * 0.18), Vector2(r * 0.8, r * 0.18)), r * 0.08, Color(0, 0, 0, 0.3))
		"book":
			_rr(ci, Rect2(c + Vector2(-r * 0.68, -r * 0.8), Vector2(r * 1.36, r * 1.6)), r * 0.16, col)
			ci.draw_rect(Rect2(c + Vector2(-r * 0.42, -r * 0.8), Vector2(r * 0.12, r * 1.6)), Color(0, 0, 0, 0.3))
			for i in 3:
				ci.draw_rect(Rect2(c + Vector2(-r * 0.14, -r * 0.42 + i * r * 0.36), Vector2(r * 0.62, r * 0.13)), Color(0, 0, 0, 0.3))
		"map":
			for i in 3:
				var x := -r * 0.8 + i * r * 0.54
				var s := r * 0.16 * (1 if i % 2 == 0 else -1)
				ci.draw_colored_polygon(PackedVector2Array([c + Vector2(x, -r * 0.62 - s), c + Vector2(x + r * 0.5, -r * 0.62 + s), c + Vector2(x + r * 0.5, r * 0.62 + s), c + Vector2(x, r * 0.62 - s)]), col)
			ci.draw_circle(c + Vector2(r * 0.12, -r * 0.05), r * 0.2, Color(0.9, 0.3, 0.25))
		"gear":
			for i in 8:
				var a := TAU * i / 8.0
				var d := Vector2.from_angle(a)
				ci.draw_line(c + d * r * 0.4, c + d * r * 0.86, col, r * 0.3)
			ci.draw_circle(c, r * 0.6, col)
			ci.draw_circle(c, r * 0.24, Color(0, 0, 0, 0.4))
		"talk", "chat":
			_rr(ci, Rect2(c + Vector2(-r * 0.82, -r * 0.7), Vector2(r * 1.64, r * 1.15)), r * 0.38, col)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.4, r * 0.35), c + Vector2(r * 0.12, r * 0.35), c + Vector2(-r * 0.42, r * 0.86)]), col)
			for i in 3:
				ci.draw_circle(c + Vector2((i - 1) * r * 0.4, -r * 0.13), r * 0.11, Color(0, 0, 0, 0.4))
		"jump":
			for i in 2:
				var y := -r * 0.45 + i * r * 0.55
				ci.draw_polyline(PackedVector2Array([c + Vector2(-r * 0.55, y + r * 0.42), c + Vector2(0, y - r * 0.1), c + Vector2(r * 0.55, y + r * 0.42)]), col, r * 0.24, true)
		"hand":
			_rr(ci, Rect2(c + Vector2(-r * 0.46, -r * 0.05), Vector2(r * 0.98, r * 0.88)), r * 0.3, col)
			for i in 4:
				_rr(ci, Rect2(c + Vector2(-r * 0.46 + i * r * 0.255, -r * (0.62 + [0.05, 0.2, 0.16, 0.0][i])), Vector2(r * 0.21, r * 0.95)), r * 0.1, col)
			ci.draw_line(c + Vector2(-r * 0.4, r * 0.45), c + Vector2(-r * 0.78, r * 0.02), col, r * 0.23, true)
		"home":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.9, -r * 0.02), c + Vector2(0, -r * 0.85), c + Vector2(r * 0.9, -r * 0.02)]), col)
			ci.draw_rect(Rect2(c + Vector2(-r * 0.62, -r * 0.05), Vector2(r * 1.24, r * 0.85)), col)
			ci.draw_rect(Rect2(c + Vector2(-r * 0.18, r * 0.2), Vector2(r * 0.36, r * 0.6)), Color(0, 0, 0, 0.35))
		"shop", "bin":
			for i in 4:
				ci.draw_rect(Rect2(c + Vector2(-r * 0.8 + i * r * 0.4, -r * 0.7), Vector2(r * 0.4, r * 0.5)), col if i % 2 == 0 else col.darkened(0.3))
			ci.draw_rect(Rect2(c + Vector2(-r * 0.68, -r * 0.15), Vector2(r * 1.36, r * 0.9)), col)
			ci.draw_rect(Rect2(c + Vector2(-r * 0.1, r * 0.12), Vector2(r * 0.5, r * 0.63)), Color(0, 0, 0, 0.35))
		"boat":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.9, r * 0.25), c + Vector2(r * 0.9, r * 0.25), c + Vector2(r * 0.55, r * 0.75), c + Vector2(-r * 0.55, r * 0.75)]), col)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(r * 0.02, -r * 0.88), c + Vector2(r * 0.68, r * 0.1), c + Vector2(r * 0.02, r * 0.1)]), col)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.12, -r * 0.6), c + Vector2(-r * 0.12, r * 0.1), c + Vector2(-r * 0.6, r * 0.1)]), col)
		"star", "bundle":
			var pts := PackedVector2Array()
			for i in 10:
				pts.append(c + Vector2.from_angle(-PI / 2 + i * PI / 5.0) * r * (0.92 if i % 2 == 0 else 0.42))
			ci.draw_colored_polygon(pts, col)
		"heart":
			ci.draw_circle(c + Vector2(-r * 0.36, -r * 0.22), r * 0.42, col)
			ci.draw_circle(c + Vector2(r * 0.36, -r * 0.22), r * 0.42, col)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.73, -r * 0.02), c + Vector2(0, -r * 0.3), c + Vector2(r * 0.73, -r * 0.02), c + Vector2(0, r * 0.8)]), col)
		"coin":
			ci.draw_circle(c, r * 0.85, Color(0.85, 0.58, 0.12))
			ci.draw_circle(c, r * 0.68, Color(1.0, 0.8, 0.28))
			ci.draw_circle(c, r * 0.32, Color(0.9, 0.64, 0.16))
		"bolt":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(r * 0.2, -r * 0.9), c + Vector2(-r * 0.55, r * 0.12), c + Vector2(-r * 0.05, r * 0.12), c + Vector2(-r * 0.2, r * 0.9), c + Vector2(r * 0.55, -r * 0.18), c + Vector2(r * 0.05, -r * 0.18)]), col)
		"sun":
			ci.draw_circle(c, r * 0.48, col)
			for i in 8:
				var d := Vector2.from_angle(TAU * i / 8.0)
				ci.draw_line(c + d * r * 0.64, c + d * r * 0.92, col, w, true)
		"moon":
			var mp := PackedVector2Array()
			for i in 15:
				mp.append(c + Vector2.from_angle(PI * 0.5 + PI * i / 14.0) * r * 0.8)
			for i in 15:
				var a := -PI * 0.5 - PI * i / 14.0
				mp.append(c + Vector2(cos(a) * r * 0.38, sin(a) * r * 0.8))
			ci.draw_colored_polygon(mp, col)
		"rain":
			for q in [[-0.35, -0.2, 0.36], [0.05, -0.35, 0.44], [0.42, -0.12, 0.32]]:
				ci.draw_circle(c + Vector2(q[0], q[1]) * r, r * float(q[2]), col)
			for i in 3:
				ci.draw_line(c + Vector2(-0.35 + i * 0.35, 0.3) * r, c + Vector2(-0.47 + i * 0.35, 0.78) * r, Color(0.5, 0.75, 1.0), w * 0.8, true)
		"snow":
			for i in 3:
				var d := Vector2.from_angle(PI * i / 3.0)
				ci.draw_line(c - d * r * 0.8, c + d * r * 0.8, col, w * 0.8, true)

static func _rr(ci: CanvasItem, r: Rect2, rad: float, col: Color) -> void:
	ci.draw_style_box(box(col, int(rad)), r)
