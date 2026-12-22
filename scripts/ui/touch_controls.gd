class_name TouchControls
extends Control
## Kontrol layar sentuh. Setiap jari dilacak sendiri, jadi bisa berjalan,
## menggeser kamera, dan menekan tombol pada saat bersamaan.

signal tapped(id: String)

var ui: Control
var world: Node
var action := {}
var quest_pos: Variant = null
var _touch := {}                # indeks jari -> {role, ...}
var _joy_c := Vector2.ZERO
var _joy_v := Vector2.ZERO
var _joy_on := false
var _pinch := 0.0
var _btn := {}                  # id -> [pusat, radius]
var _slots: Array = []
var _press := {}                # id -> waktu animasi tekan
var _safe := Rect2()
var _pulse := 0.0
const JOY_R := 78.0

func _ready() -> void:
	UIUtil.fill(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(layout)
	layout()

func layout() -> void:
	var s := size
	_safe = Rect2(Vector2.ZERO, s)
	var win := Vector2(DisplayServer.window_get_size())
	var sa := Rect2(DisplayServer.get_display_safe_area())
	if OS.has_feature("mobile") and win.x > 0 and sa.size.x > 0:
		var k := s / win
		_safe = Rect2(sa.position * k, sa.size * k).intersection(Rect2(Vector2.ZERO, s))
	var u := float(GameState.settings["ui"])
	var L := _safe.position.x + 20.0
	var R := _safe.end.x - 20.0
	var B := _safe.end.y - 18.0
	var T := _safe.position.y + 16.0
	var left: bool = GameState.settings["lefty"]
	var sx := -1.0 if not left else 1.0
	var ex := R if not left else L
	_btn = {
		"action": [Vector2(ex + sx * 82 * u, B - 84 * u), 68.0 * u],
		"jump": [Vector2(ex + sx * 196 * u, B - 44 * u), 38.0 * u],
		"eat": [Vector2(ex + sx * 44 * u, B - 206 * u), 38.0 * u],
		"ride": [Vector2(ex + sx * 200 * u, B - 134 * u), 38.0 * u],
		"exit": [Vector2(ex + sx * 200 * u, B - 134 * u), 40.0 * u],
		"rot": [Vector2(ex + sx * 44 * u, B - 206 * u), 40.0 * u],
		"cancel": [Vector2(ex + sx * 140 * u, B - 190 * u), 36.0 * u],
	}
	var x := R - 28.0
	for id in ["menu", "map", "journal", "bag"]:
		_btn[id] = [Vector2(x, T + 28.0), 30.0]
		x -= 70.0
	if MultiplayerManager.is_online():
		_btn["chat"] = [Vector2(x, T + 28.0), 30.0]
	_slots.clear()
	var w := 62.0
	var tot := GameState.HOTBAR_SIZE * (w + 5.0) - 5.0
	var x0 := s.x * 0.5 - tot * 0.5
	for i in GameState.HOTBAR_SIZE:
		_slots.append(Rect2(x0 + i * (w + 5.0), B - w + 6.0, w, w))
	_joy_c = _joy_home()
	queue_redraw()

func _joy_home() -> Vector2:
	var u := float(GameState.settings["ui"])
	var x := _safe.position.x + 128.0 * u if not GameState.settings["lefty"] else _safe.end.x - 128.0 * u
	return Vector2(x, _safe.end.y - 126.0 * u)

func release_all() -> void:
	_touch.clear()
	_joy_on = false
	_joy_v = Vector2.ZERO
	_joy_c = _joy_home()
	world.action_held = false
	var p = world.local_player()
	if p:
		p.move_vec = Vector2.ZERO

func _hit(p: Vector2) -> String:
	for id in _btn:
		if not _shown(id):
			continue
		if p.distance_to(_btn[id][0]) < float(_btn[id][1]) + 12.0:
			return id
	for i in _slots.size():
		if (_slots[i] as Rect2).grow(3.0).has_point(p):
			return "slot%d" % i
	if ui.quest_card and ui.quest_card.get_global_rect().has_point(p):
		return "quest"
	return ""

## Tombol yang hanya muncul saat dibutuhkan
func _shown(id: String) -> bool:
	match id:
		"eat": return _can_eat()
		"ride": return world.can_ride()
		"exit": return world.inside != "" and not world.decor_mode and world.placing.is_empty()
		"rot": return not world.placing.is_empty()
		"cancel": return world.decor_mode or not world.placing.is_empty()
	return true

func _can_eat() -> bool:
	return world.placing.is_empty() and Content.item_energy(GameState.selected_item()) > 0 and GameState.has_item(GameState.selected_item())

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			if ui.blocks_game():
				return
			_down(event.index, event.position)
		elif _touch.has(event.index):
			_up(event.index)
	elif event is InputEventScreenDrag and _touch.has(event.index):
		_drag(event.index, event.position, event.relative)
	elif event is InputEventMouseButton and event.pressed and not ui.blocks_game():
		var p = world.local_player()
		if p and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			p.zoom(0.92)
		elif p and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			p.zoom(1.08)

func _down(i: int, p: Vector2) -> void:
	if not world.fishing.is_empty():
		ui.fish_input()
		return
	var id := _hit(p)
	if id != "":
		_touch[i] = {"role": "btn", "id": id}
		_press[id] = 1.0
		if id == "action":
			world.action_held = true
			world.do_action()
		elif id.begins_with("slot"):
			ui.select_slot(int(id.substr(4)))
		else:
			tapped.emit(id)
		return
	var joy_side := p.x < size.x * 0.42 if not GameState.settings["lefty"] else p.x > size.x * 0.58
	if joy_side and p.y > size.y * 0.28 and not _joy_on:
		_touch[i] = {"role": "joy"}
		_joy_on = true
		_joy_c = Vector2(clampf(p.x, _safe.position.x + 70, _safe.end.x - 70), clampf(p.y, 90, _safe.end.y - 70))
		_joy_v = Vector2.ZERO
		return
	_touch[i] = {"role": "look", "pos": p}
	_pinch = 0.0

func _drag(i: int, p: Vector2, rel: Vector2) -> void:
	var t: Dictionary = _touch[i]
	match t["role"]:
		"joy":
			var d := p - _joy_c
			# titik pusat ikut terseret kalau jempol melewati tepi
			if d.length() > JOY_R * 1.25:
				_joy_c = p - d.normalized() * JOY_R * 1.25
				d = p - _joy_c
			_joy_v = (d / JOY_R).limit_length(1.0)
			if _joy_v.length() < 0.12:
				_joy_v = Vector2.ZERO
		"look":
			t["pos"] = p
			var looks: Array = []
			for k in _touch:
				if _touch[k]["role"] == "look":
					looks.append(_touch[k]["pos"])
			var pl = world.local_player()
			if pl == null:
				return
			if looks.size() >= 2:
				var dist := (looks[0] as Vector2).distance_to(looks[1])
				if _pinch > 0.0 and dist > 10.0:
					pl.zoom(_pinch / dist)
				_pinch = dist
			else:
				pl.set_look_delta(rel.x, rel.y)

func _up(i: int) -> void:
	var t: Dictionary = _touch[i]
	_touch.erase(i)
	_pinch = 0.0
	match t["role"]:
		"joy":
			_joy_on = false
			_joy_v = Vector2.ZERO
			_joy_c = _joy_home()
		"btn":
			if t["id"] == "action":
				world.action_held = false

func _process(delta: float) -> void:
	_pulse += delta
	var p = world.local_player() if world else null
	if p:
		p.move_vec = _joy_v if _joy_on else Vector2.ZERO
	for k in _press.keys():
		_press[k] = maxf(0.0, float(_press[k]) - delta * 5.0)
	queue_redraw()

func _circle(c: Vector2, r: float, col: Color, rim: Color) -> void:
	draw_circle(c + Vector2(0, 3), r, Color(0, 0, 0, 0.2))
	draw_circle(c, r, col)
	draw_arc(c, r - 1.5, 0, TAU, 44, rim, 3.0, true)

func _tex(id: String, r: Rect2, mod: Color = Color.WHITE) -> void:
	var t := IconAtlas.tex(id)
	if t:
		draw_texture_rect(t, r, false, mod)

func _draw() -> void:
	if world == null:
		return
	var f := UIKit.font(600)
	_quest_pointer()
	# joystick
	var a := 0.55 if _joy_on else 0.3
	draw_circle(_joy_c, JOY_R + 12, Color(0.18, 0.12, 0.07, a * 0.6))
	draw_arc(_joy_c, JOY_R + 11, 0, TAU, 56, Color(1, 0.97, 0.88, a), 3.0, true)
	if _joy_v.length() > 0.8:
		draw_arc(_joy_c, JOY_R + 11, _joy_v.angle() - 0.5, _joy_v.angle() + 0.5, 20, UIKit.GOLD, 6.0, true)
	draw_circle(_joy_c + _joy_v * JOY_R, 34, Color(1, 0.97, 0.88, 0.5 + a * 0.6))
	# hotbar
	var tot := (_slots[0] as Rect2).merge(_slots[-1]).grow(7.0)
	draw_style_box(UIKit.box(Color(0.42, 0.27, 0.16, 0.85), 16, Color(0.3, 0.18, 0.1, 0.9), 3), tot)
	for i in _slots.size():
		var r: Rect2 = _slots[i]
		var id := str(GameState.hotbar[i]) if i < GameState.hotbar.size() else ""
		var sel := i == GameState.selected_slot
		if sel:
			r = r.grow(3.0)
			r.position.y -= 6.0
		draw_style_box(UIKit.box(UIKit.PAPER if sel else Color(0.97, 0.9, 0.76, 0.85), 11, UIKit.GOLD if sel else Color(0.6, 0.42, 0.26, 0.6), 4 if sel else 2), r)
		if id != "":
			_tex(id, r.grow(-5.0))
			var n := GameState.count_item(id)
			if Content.TOOLS.has(id):
				var tier := int(GameState.tool_tier.get(id, 1))
				for k in tier - 1:
					draw_circle(r.position + Vector2(10 + k * 9, 10), 3.6, UIKit.GOLD)
			elif n > 1:
				draw_string_outline(f, r.end - Vector2(35, 6), str(n), HORIZONTAL_ALIGNMENT_RIGHT, 30, 17, 6, UIKit.PAPER)
				draw_string(f, r.end - Vector2(35, 6), str(n), HORIZONTAL_ALIGNMENT_RIGHT, 30, 17, UIKit.INK)
	var sel_id := GameState.selected_item()
	if sel_id != "":
		_text(f, Vector2(size.x * 0.5, tot.position.y - 13), Content.item_name(sel_id), 18)
	# tombol
	for id in _btn:
		if not _shown(id):
			continue
		var c: Vector2 = _btn[id][0]
		var r: float = float(_btn[id][1]) * (1.0 - 0.1 * float(_press.get(id, 0.0)))
		match id:
			"action":
				var on := not action.is_empty()
				var g := 0.5 + 0.5 * sin(_pulse * 4.0)
				if on:
					draw_arc(c, r + 6 + g * 4, 0, TAU, 50, Color(1, 0.85, 0.35, 0.5 - g * 0.3), 4.0, true)
				_circle(c, r, Color(0.45, 0.68, 0.32, 0.95) if on else Color(0.35, 0.27, 0.2, 0.45), Color(1, 0.98, 0.9, 0.9 if on else 0.35))
				if on:
					var ic := str(action["icon"])
					if ic.begins_with("item:"):
						_tex(ic.substr(5), Rect2(c - Vector2(r, r) * 0.74 - Vector2(0, r * 0.12), Vector2(r, r) * 1.48))
					else:
						UIKit.glyph(self, ic, c - Vector2(0, r * 0.12), r * 0.44)
					_text(f, c + Vector2(0, r * 0.82), str(action["label"]), 21)
				else:
					UIKit.glyph(self, "hand", c, r * 0.4, Color(1, 1, 1, 0.4))
			"jump":
				_circle(c, r, Color(0.32, 0.55, 0.7, 0.8), Color(1, 0.98, 0.9, 0.7))
				UIKit.glyph(self, "jump", c, r * 0.6)
			"ride":
				_circle(c, r, Color(0.72, 0.47, 0.28, 0.92), Color(1, 0.98, 0.9, 0.9))
				_tex("hw_kuda", Rect2(c - Vector2(r, r) * 0.86, Vector2(r, r) * 1.72))
				_text(f, c + Vector2(0, r + 13), world.ride_label(), 17)
			"exit":
				_circle(c, r, Color(0.8, 0.45, 0.3, 0.95), Color(1, 0.98, 0.9, 0.9))
				draw_rect(Rect2(c + Vector2(-r * 0.42, -r * 0.55), Vector2(r * 0.52, r * 1.1)), Color.WHITE)
				draw_circle(c + Vector2(-r * 0.04, r * 0.05), r * 0.07, Color(0.8, 0.45, 0.3))
				draw_line(c + Vector2(r * 0.18, 0), c + Vector2(r * 0.5, 0), Color.WHITE, r * 0.16)
				draw_colored_polygon(PackedVector2Array([c + Vector2(r * 0.42, -r * 0.26), c + Vector2(r * 0.74, 0), c + Vector2(r * 0.42, r * 0.26)]), Color.WHITE)
				_text(f, c + Vector2(0, r + 13), "Keluar", 17)
			"rot", "cancel":
				_circle(c, r, Color(0.32, 0.55, 0.7, 0.92) if id == "rot" else Color(0.8, 0.36, 0.3, 0.92), Color(1, 0.98, 0.9, 0.9))
				if id == "rot":
					draw_arc(c, r * 0.48, -2.4, 2.2, 24, Color.WHITE, r * 0.14, true)
					var e := c + Vector2.from_angle(2.2) * r * 0.48
					draw_colored_polygon(PackedVector2Array([e + Vector2(-r * 0.26, -r * 0.02), e + Vector2(r * 0.12, -r * 0.26), e + Vector2(r * 0.12, r * 0.24)]), Color.WHITE)
				elif world.placing.is_empty():
					draw_polyline(PackedVector2Array([c + Vector2(-r * 0.4, 0), c + Vector2(-r * 0.1, r * 0.32), c + Vector2(r * 0.42, -r * 0.32)]), Color.WHITE, r * 0.16, true)
				else:
					for s in [-1.0, 1.0]:
						draw_line(c + Vector2(-r * 0.34, -r * 0.34 * s), c + Vector2(r * 0.34, r * 0.34 * s), Color.WHITE, r * 0.16, true)
				_text(f, c + Vector2(0, r + 13), "Putar" if id == "rot" else ("Selesai" if world.placing.is_empty() else "Batal"), 17)
			"eat":
				if _can_eat():
					_circle(c, r, Color(0.92, 0.6, 0.25, 0.95), Color(1, 0.98, 0.9, 0.9))
					_tex(GameState.selected_item(), Rect2(c - Vector2(r, r) * 0.7, Vector2(r, r) * 1.4))
					_text(f, c + Vector2(0, r + 13), "Makan", 17)
			_:
				_circle(c, r, Color(0.5, 0.33, 0.2, 0.92), Color(1, 0.94, 0.8, 0.8))
				UIKit.glyph(self, {"menu": "gear", "map": "map", "journal": "book", "bag": "bag", "chat": "chat"}[id], c, r * 0.58, UIKit.PAPER)

func _text(f: Font, c: Vector2, t: String, s: int) -> void:
	draw_string_outline(f, c + Vector2(-150, 0), t, HORIZONTAL_ALIGNMENT_CENTER, 300, s, 9, Color(0.24, 0.15, 0.08, 0.9))
	draw_string(f, c + Vector2(-150, 0), t, HORIZONTAL_ALIGNMENT_CENTER, 300, s, Color(1, 0.98, 0.9))

## Panah di tepi layar saat tujuan misi berada di luar pandangan
func _quest_pointer() -> void:
	var p = world.local_player()
	if quest_pos == null or p == null or p.cam == null:
		return
	var q: Vector3 = quest_pos + Vector3(0, 2.6, 0)
	var cam: Camera3D = p.cam
	var sp := cam.unproject_position(q)
	var behind := cam.is_position_behind(q)
	var area := Rect2(Vector2(60, 130), size - Vector2(120, 250))
	if not behind and area.has_point(sp):
		return
	var c := size * 0.5
	var d := (sp - c) * (-1.0 if behind else 1.0)
	if d.length() < 1.0:
		d = Vector2.DOWN
	var k := minf(area.size.x * 0.5 / maxf(absf(d.x), 0.01), area.size.y * 0.5 / maxf(absf(d.y), 0.01))
	var e := area.get_center() + d * k
	var n := d.normalized()
	var s := 17.0 + sin(_pulse * 5.0) * 2.0
	draw_colored_polygon(PackedVector2Array([e + n * s * 1.4, e + n.orthogonal() * s - n * s * 0.7, e - n * s * 0.25, e - n.orthogonal() * s - n * s * 0.7]), UIKit.GOLD)
	draw_polyline(PackedVector2Array([e + n * s * 1.4, e + n.orthogonal() * s - n * s * 0.7, e - n * s * 0.25, e - n.orthogonal() * s - n * s * 0.7, e + n * s * 1.4]), Color(0.35, 0.2, 0.06), 3.0, true)
	_text(UIKit.font(600), e - n * 34 + Vector2(0, 6), "%dm" % int(p.global_position.distance_to(quest_pos)), 17)
