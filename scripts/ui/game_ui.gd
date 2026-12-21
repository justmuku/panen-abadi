class_name GameUI
extends Control
## HUD + kontrol sentuh + panel-panel + dialog + chat.

var world: Node = null
var dialogue_open := false
var panel_open := ""
var paused := false
var sprint_on := false

var lbl_date: Label
var lbl_clock: Label
var lbl_money: Label
var energy_bar: ProgressBar
var lbl_energy: Label
var lbl_quest: Label
var hotbar_box: HBoxContainer
var slot_info: Array = []
var toast_box: VBoxContainer
var chat_box: VBoxContainer
var chat_input: LineEdit
var chat_panel: Control
var dialogue_panel: PanelContainer
var dlg_speaker: Label
var dlg_text: Label
var dlg_choices: VBoxContainer
var dlg_next: Button
var panel_host: PanelContainer
var panel_title: Label
var panel_body: VBoxContainer
var btn_use: Button
var btn_tool: Button
var joystick: Joystick

var _dlg_lines: Array = []
var _dlg_idx := 0
var _dlg_choices: Array = []
var _cam_touch := -1
var _mouse_look := false

class Joystick:
	extends Control
	signal moved(vec: Vector2)
	var knob_off := Vector2.ZERO
	var active := false
	var _touch_id := -1

	func _init() -> void:
		custom_minimum_size = Vector2(170, 170)
		size = Vector2(170, 170)
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventScreenTouch:
			var t := event as InputEventScreenTouch
			if t.pressed:
				active = true
				_touch_id = t.index
				_update(t.position)
			elif t.index == _touch_id:
				active = false
				_touch_id = -1
				knob_off = Vector2.ZERO
				moved.emit(Vector2.ZERO)
				queue_redraw()
		elif event is InputEventScreenDrag:
			var d := event as InputEventScreenDrag
			if active and d.index == _touch_id:
				_update(d.position)
		elif event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_LEFT:
				active = mb.pressed
				if mb.pressed:
					_update(mb.position)
				else:
					knob_off = Vector2.ZERO
					moved.emit(Vector2.ZERO)
					queue_redraw()
		elif event is InputEventMouseMotion and active:
			_update(event.position)

	func _update(p: Vector2) -> void:
		var center := size * 0.5
		var off := p - center
		var r := size.x * 0.34
		if off.length() > r:
			off = off.normalized() * r
		knob_off = off
		moved.emit(off / r)
		queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		draw_circle(c, size.x * 0.42, Color(0, 0, 0, 0.28))
		draw_arc(c, size.x * 0.42, 0, TAU, 48, Color(1, 1, 1, 0.35), 3.0)
		draw_circle(c + knob_off, size.x * 0.17, Color(1, 1, 1, 0.75))

func _ready() -> void:
	world = get_parent() as Node
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var th := Theme.new()
	th.default_font_size = 17
	theme = th

	_build_hud()
	_build_touch()
	_build_chat()
	_build_dialogue()
	_build_panel_host()

	GameState.time_changed.connect(func(_h): _update_clock())
	GameState.day_started.connect(func(_d): _update_all())
	GameState.season_changed.connect(func(_s): _update_all())
	GameState.money_changed.connect(func(_m): _update_money())
	GameState.energy_changed.connect(func(_e): _update_energy())
	GameState.inventory_changed.connect(_update_hotbar)
	GameState.quests_changed.connect(_update_quest)
	MultiplayerManager.chat_received.connect(_on_chat)
	MultiplayerManager.status_changed.connect(func(t): toast(t, Color(0.7, 0.9, 1.0)))
	_update_all()

# ===========================================================================
# HUD
# ===========================================================================
func _build_hud() -> void:
	var top := VBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_LEFT)
	top.position = Vector2(18, 14)
	top.add_theme_constant_override("separation", 4)
	add_child(top)

	var info := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0.45)
	sb.corner_radius_top_left = 10
	sb.corner_radius_top_right = 10
	sb.corner_radius_bottom_left = 10
	sb.corner_radius_bottom_right = 10
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	info.add_theme_stylebox_override("panel", sb)
	top.add_child(info)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	info.add_child(v)
	lbl_date = _label("", 19, Color(1, 0.96, 0.8))
	lbl_clock = _label("", 26, Color(1, 1, 1))
	lbl_money = _label("💰0g", 20, Color(1, 0.9, 0.45))
	v.add_child(lbl_date)
	v.add_child(lbl_clock)
	v.add_child(lbl_money)

	energy_bar = ProgressBar.new()
	energy_bar.custom_minimum_size = Vector2(190, 18)
	energy_bar.max_value = 100
	energy_bar.show_percentage = false
	var ebs := StyleBoxFlat.new()
	ebs.bg_color = Color(0.2, 0.7, 0.35)
	ebs.corner_radius_top_left = 6
	ebs.corner_radius_bottom_left = 6
	var eb2 := StyleBoxFlat.new()
	eb2.bg_color = Color(0.12, 0.14, 0.12, 0.8)
	eb2.corner_radius_top_left = 6
	eb2.corner_radius_bottom_right = 6
	energy_bar.add_theme_stylebox_override("fill", ebs)
	energy_bar.add_theme_stylebox_override("background", eb2)
	v.add_child(energy_bar)
	lbl_energy = _label("Energi 100/100", 14, Color(0.85, 1, 0.85))
	v.add_child(lbl_energy)

	# penanda misi (kanan atas)
	var quest_p := PanelContainer.new()
	quest_p.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	quest_p.position = Vector2(-360, 14)
	quest_p.custom_minimum_size = Vector2(340, 0)
	quest_p.add_theme_stylebox_override("panel", sb)
	add_child(quest_p)
	var qv := VBoxContainer.new()
	quest_p.add_child(qv)
	var qt := _label("📋 MISI", 15, Color(0.7, 0.9, 1))
	qv.add_child(qt)
	lbl_quest = _label("", 16, Color(1, 1, 1))
	lbl_quest.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_quest.custom_minimum_size = Vector2(310, 0)
	qv.add_child(lbl_quest)

	# hotbar bawah tengah
	hotbar_box = HBoxContainer.new()
	hotbar_box.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	hotbar_box.position = Vector2(-330, -104)
	hotbar_box.add_theme_constant_override("separation", 6)
	add_child(hotbar_box)
	slot_info.clear()
	for i in range(10):
		var slot := PanelContainer.new()
		slot.custom_minimum_size = Vector2(60, 66)
		var st := StyleBoxFlat.new()
		st.bg_color = Color(0, 0, 0, 0.5)
		st.border_color = Color(1, 1, 1, 0.4)
		st.set_border_width_all(2)
		st.set_corner_radius_all(8)
		slot.add_theme_stylebox_override("panel", st)
		var sv := VBoxContainer.new()
		sv.alignment = BoxContainer.ALIGNMENT_CENTER
		slot.add_child(sv)
		var sw := ColorRect.new()
		sw.custom_minimum_size = Vector2(34, 30)
		sw.color = Color(0.3, 0.3, 0.3)
		sv.add_child(sw)
		var sl := _label("", 13, Color(1, 1, 1))
		sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sv.add_child(sl)
		var si := _label(str(i + 1), 11, Color(1, 1, 1, 0.6))
		si.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sv.add_child(si)
		slot.gui_input.connect(_on_slot_input.bind(i))
		hotbar_box.add_child(slot)
		slot_info.append({"panel": slot, "swatch": sw, "label": sl, "style": st})

	# toasts
	toast_box = VBoxContainer.new()
	toast_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	toast_box.position = Vector2(-330, 12)
	toast_box.custom_minimum_size = Vector2(660, 0)
	toast_box.add_theme_constant_override("separation", 6)
	add_child(toast_box)

func _label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	l.add_theme_constant_override("outline_size", 3)
	return l

func _update_all() -> void:
	_update_clock()
	_update_money()
	_update_energy()
	_update_hotbar()
	_update_quest()
	if panel_open == "shop":
		_open_panel("shop")
	elif panel_open == "journal":
		_open_panel("journal")
	elif panel_open == "bundles":
		_open_panel("bundles")

func _update_clock() -> void:
	lbl_date.text = GameState.date_string() + "  •  " + Content.SEASONS[GameState.season_idx()]
	lbl_clock.text = GameState.clock_string() + ("  🌙" if GameState.is_night() else "  ☀")

func _update_money() -> void:
	lbl_money.text = "💰%dg" % GameState.money

func _update_energy() -> void:
	energy_bar.max_value = GameState.max_energy
	energy_bar.value = GameState.energy
	lbl_energy.text = "Energi %d/%d" % [int(GameState.energy), int(GameState.max_energy)]

func _update_quest() -> void:
	var text := "Belum ada misi aktif."
	if not GameState.quests_active.is_empty():
		var q: Dictionary = GameState.quest_def(str(GameState.quests_active[0]))
		if not q.is_empty():
			text = "%s\n%s" % [q["title"], q.get("desc", "")]
	elif not GameState.quests_done.is_empty():
		text = "🎉 Semua misi utama selesai! Nikmati kebebasan bermain."
	lbl_quest.text = text

func _on_slot_input(ev: InputEvent, idx: int) -> void:
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		select_slot(idx)

func select_slot(i: int) -> void:
	GameState.selected_slot = clampi(i, 0, 9)
	_update_hotbar()

func _update_hotbar() -> void:
	for i in range(10):
		var info: Dictionary = slot_info[i]
		var id := ""
		if i < GameState.hotbar.size():
			id = str(GameState.hotbar[i])
		var selected := i == GameState.selected_slot
		var st: StyleBoxFlat = info["style"]
		st.border_color = Color(1, 0.9, 0.3, 0.95) if selected else Color(1, 1, 1, 0.35)
		st.set_border_width_all(3 if selected else 2)
		st.bg_color = Color(0.15, 0.13, 0.08, 0.65) if selected else Color(0, 0, 0, 0.5)
		if id == "":
			info["swatch"].color = Color(0.2, 0.2, 0.2, 0.4)
			info["label"].text = "-"
		else:
			info["swatch"].color = Content.item_color(id)
			var n := GameState.count_item(id)
			info["label"].text = str(n) if n > 1 else ""

# ===========================================================================
# Tombol sentuh
# ===========================================================================
func _build_touch() -> void:
	joystick = Joystick.new()
	joystick.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	joystick.position = Vector2(18, -208)
	joystick.z_index = 5
	add_child(joystick)
	joystick.moved.connect(_on_joy)

	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	col.position = Vector2(-168, -120)
	col.add_theme_constant_override("separation", 8)
	col.z_index = 5
	add_child(col)

	btn_use = _touch_btn("✔ Gunakan", Color(0.25, 0.5, 0.3))
	btn_use.pressed.connect(func():
		if dialogue_open:
			_advance_dialogue()
		else:
			world.do_interact())
	col.add_child(btn_use)

	btn_tool = _touch_btn("⛏ Kerja", Color(0.5, 0.38, 0.2))
	btn_tool.pressed.connect(func(): world.do_tool())
	col.add_child(btn_tool)

	var jump := _touch_btn("⤴ Lompat", Color(0.3, 0.4, 0.55))
	jump.pressed.connect(func():
		var p = world.local_player()
		if p and p.is_on_floor():
			p.velocity.y = PlayerActor.JUMP_V)
	col.add_child(jump)

	var sprint := _touch_btn("🏃 Lari", Color(0.5, 0.3, 0.35))
	sprint.toggle_mode = true
	sprint.pressed.connect(func():
		sprint_on = sprint.button_pressed
		var p2 = world.local_player()
		if p2:
			p2.sprint_touch = sprint_on)
	col.add_child(sprint)

	var inv := _touch_btn("🎒 Inventaris", Color(0.35, 0.35, 0.5))
	inv.pressed.connect(func(): toggle_panel("inventory"))
	col.add_child(inv)

	var jrnl := _touch_btn("📖 Jurnal", Color(0.4, 0.35, 0.45))
	jrnl.pressed.connect(func(): toggle_panel("journal"))
	col.add_child(jrnl)

	var chatb := _touch_btn("💬 Chat", Color(0.3, 0.45, 0.5))
	chatb.pressed.connect(_show_chat_input)
	col.add_child(chatb)

	var menu := _touch_btn("⚙ Menu", Color(0.3, 0.3, 0.3))
	menu.pressed.connect(toggle_pause)
	col.add_child(menu)

func _touch_btn(text: String, color: Color) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(156, 54)
	b.focus_mode = Control.FOCUS_NONE
	var st := StyleBoxFlat.new()
	st.bg_color = color
	st.set_corner_radius_all(12)
	st.content_margin_left = 8
	st.content_margin_right = 8
	b.add_theme_stylebox_override("normal", st)
	var st2 := st.duplicate() as StyleBoxFlat
	st2.bg_color = color.lightened(0.2)
	b.add_theme_stylebox_override("pressed", st2)
	b.add_theme_stylebox_override("hover", st2)
	b.add_theme_font_size_override("font_size", 17)
	return b

func _on_joy(v: Vector2) -> void:
	var p = world.local_player() if world else null
	if p:
		p.move_vec = v

# ===========================================================================
# Input global (kamera, hotbar, panel, chat)
# ===========================================================================
func _input(event: InputEvent) -> void:
	# kamera: drag layar (bukan joystick/panel) atau mouse kanan
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed:
			if not _in_controls(t.position) and _cam_touch == -1:
				_cam_touch = t.index
		elif t.index == _cam_touch:
			_cam_touch = -1
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if d.index == _cam_touch:
			var p = world.local_player() if world else null
			if p:
				p.set_look_delta(d.relative.x, d.relative.y)
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			_mouse_look = mb.pressed
	elif event is InputEventMouseMotion and _mouse_look:
		var p2 = world.local_player() if world else null
		if p2:
			p2.set_look_delta(event.relative.x, event.relative.y)

func _in_controls(pos: Vector2) -> bool:
	if joystick and joystick.get_global_rect().has_point(pos):
		return true
	if hotbar_box.is_visible_in_tree() and hotbar_box.get_global_rect().has_point(pos):
		return true
	if dialogue_open and dialogue_panel.get_global_rect().has_point(pos):
		return true
	if panel_host.visible and panel_host.get_global_rect().has_point(pos):
		return true
	if chat_input and chat_input.visible and chat_input.get_global_rect().has_point(pos):
		return true
	return _has_button_at(self, pos)

func _has_button_at(node: Node, pos: Vector2) -> bool:
	for c in node.get_children():
		if c is Button and (c as Button).is_visible_in_tree() and (c as Control).get_global_rect().has_point(pos):
			return true
		if c is Control and (c as Control).is_visible_in_tree():
			if _has_button_at(c, pos):
				return true
	return false

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and dialogue_open:
		_advance_dialogue()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_cancel"):
		if dialogue_open:
			_advance_dialogue()
		elif panel_open != "" and panel_open != "pause":
			close_panel()
		else:
			toggle_pause()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("hotbar_1"):
		select_slot(0)
	elif event.is_action_pressed("hotbar_2"):
		select_slot(1)
	elif event.is_action_pressed("hotbar_3"):
		select_slot(2)
	elif event.is_action_pressed("hotbar_4"):
		select_slot(3)
	elif event.is_action_pressed("hotbar_5"):
		select_slot(4)
	elif event.is_action_pressed("hotbar_6"):
		select_slot(5)
	elif event.is_action_pressed("hotbar_7"):
		select_slot(6)
	elif event.is_action_pressed("hotbar_8"):
		select_slot(7)
	elif event.is_action_pressed("hotbar_9"):
		select_slot(8)
	elif event.is_action_pressed("inventory"):
		toggle_panel("inventory")
	elif event.is_action_pressed("journal"):
		toggle_panel("journal")
	elif event.is_action_pressed("chat"):
		_show_chat_input()
	elif event.is_action_pressed("pause"):
		toggle_pause()

# ===========================================================================
# Toast
# ===========================================================================
func toast(text: String, color: Color = Color.WHITE) -> void:
	var l := _label(text, 18, color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_box.add_child(l)
	var tw := l.create_tween()
	tw.tween_interval(2.6)
	tw.tween_property(l, "modulate:a", 0.0, 0.8)
	tw.tween_callback(l.queue_free)

# ===========================================================================
# Chat
# ===========================================================================
func _build_chat() -> void:
	chat_box = VBoxContainer.new()
	chat_box.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	chat_box.position = Vector2(18, -430)
	chat_box.custom_minimum_size = Vector2(420, 180)
	chat_box.add_theme_constant_override("separation", 2)
	add_child(chat_box)

	chat_panel = Control.new()
	chat_panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	chat_panel.position = Vector2(18, -236)
	chat_panel.visible = false
	add_child(chat_panel)
	chat_input = LineEdit.new()
	chat_input.placeholder_text = "Ketik pesan... (Enter kirim, Esc batal)"
	chat_input.custom_minimum_size = Vector2(420, 44)
	chat_input.position = Vector2(0, 0)
	chat_panel.add_child(chat_input)
	chat_input.text_submitted.connect(func(t):
		MultiplayerManager.send_chat(t)
		chat_input.text = ""
		chat_panel.visible = false)
	chat_input.visibility_changed.connect(func():
		if chat_input.visible:
			chat_input.grab_focus())
	chat_input.gui_input.connect(func(ev):
		if ev is InputEventKey and ev.pressed and ev.keycode == KEY_ESCAPE:
			chat_panel.visible = false
			chat_input.release_focus())

func _show_chat_input() -> void:
	if not MultiplayerManager.is_online():
		return
	chat_panel.visible = true
	chat_input.grab_focus()

func _on_chat(from_name: String, text: String) -> void:
	var l := _label("%s: %s" % [from_name, text], 15, Color(0.9, 0.95, 1))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(410, 0)
	chat_box.add_child(l)
	while chat_box.get_child_count() > 7:
		var c := chat_box.get_child(0)
		chat_box.remove_child(c)
		c.queue_free()

# ===========================================================================
# Dialog
# ===========================================================================
func _build_dialogue() -> void:
	dialogue_panel = PanelContainer.new()
	dialogue_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	dialogue_panel.position = Vector2(-460, -300)
	dialogue_panel.custom_minimum_size = Vector2(920, 190)
	dialogue_panel.visible = false
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.07, 0.09, 0.12, 0.92)
	st.border_color = Color(0.85, 0.8, 0.55)
	st.set_border_width_all(2)
	st.set_corner_radius_all(12)
	st.content_margin_left = 20
	st.content_margin_right = 20
	st.content_margin_top = 12
	st.content_margin_bottom = 12
	dialogue_panel.add_theme_stylebox_override("panel", st)
	add_child(dialogue_panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	dialogue_panel.add_child(v)
	dlg_speaker = _label("", 20, Color(1, 0.9, 0.5))
	v.add_child(dlg_speaker)
	dlg_text = _label("", 19, Color(0.95, 0.97, 1))
	dlg_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dlg_text.custom_minimum_size = Vector2(870, 70)
	v.add_child(dlg_text)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	v.add_child(row)
	dlg_next = Button.new()
	dlg_next.text = "Lanjut ▸"
	dlg_next.custom_minimum_size = Vector2(160, 46)
	dlg_next.pressed.connect(_advance_dialogue)
	row.add_child(dlg_next)
	dlg_choices = VBoxContainer.new()
	dlg_choices.add_theme_constant_override("separation", 6)
	v.add_child(dlg_choices)

func show_dialogue(lines: Array, choices: Array = []) -> void:
	_dlg_lines = lines
	_dlg_idx = 0
	_dlg_choices = choices
	dialogue_open = true
	dialogue_panel.visible = true
	_show_current_line()

func _show_current_line() -> void:
	dlg_choices.visible = false
	for c in dlg_choices.get_children():
		c.queue_free()
	if _dlg_idx < _dlg_lines.size():
		var line = _dlg_lines[_dlg_idx]
		if line is Dictionary:
			dlg_speaker.text = str(line.get("who", ""))
			dlg_text.text = str(line.get("text", ""))
		else:
			dlg_speaker.text = ""
			dlg_text.text = str(line)
		dlg_next.visible = true
		dlg_next.text = "Lanjut ▸" if _dlg_idx < _dlg_lines.size() - 1 else "▸"
	else:
		_show_choices()

func _advance_dialogue() -> void:
	if not dialogue_open:
		return
	_dlg_idx += 1
	if _dlg_idx <= _dlg_lines.size():
		_show_current_line()
	if _dlg_idx > _dlg_lines.size():
		_show_choices()

func _show_choices() -> void:
	dlg_next.visible = false
	dlg_speaker.text = ""
	dlg_text.text = ""
	if _dlg_choices.is_empty():
		close_dialogue()
		return
	dlg_choices.visible = true
	for c in dlg_choices.get_children():
		c.queue_free()
	for ch in _dlg_choices:
		var b := Button.new()
		b.text = str(ch.get("text", "..."))
		b.custom_minimum_size = Vector2(860, 48)
		b.focus_mode = Control.FOCUS_NONE
		var st := StyleBoxFlat.new()
		st.bg_color = Color(0.18, 0.24, 0.3)
		st.set_corner_radius_all(8)
		st.content_margin_left = 12
		b.add_theme_stylebox_override("normal", st)
		var st2 := st.duplicate() as StyleBoxFlat
		st2.bg_color = Color(0.26, 0.34, 0.42)
		b.add_theme_stylebox_override("hover", st2)
		b.add_theme_stylebox_override("pressed", st2)
		var cmd := str(ch.get("cmd", "close"))
		b.pressed.connect(func():
			if world:
				world.handle_cmd(cmd))
		dlg_choices.add_child(b)

func close_dialogue() -> void:
	dialogue_open = false
	dialogue_panel.visible = false
	_dlg_lines = []
	_dlg_choices = []

# ===========================================================================
# Panel generik (inventaris, toko, jurnal, bundle, jeda)
# ===========================================================================
func _build_panel_host() -> void:
	panel_host = PanelContainer.new()
	panel_host.set_anchors_preset(Control.PRESET_CENTER)
	panel_host.position = Vector2(-360, -260)
	panel_host.custom_minimum_size = Vector2(720, 520)
	panel_host.visible = false
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.08, 0.1, 0.13, 0.96)
	st.border_color = Color(0.7, 0.75, 0.6)
	st.set_border_width_all(2)
	st.set_corner_radius_all(14)
	st.content_margin_left = 20
	st.content_margin_right = 20
	st.content_margin_top = 14
	st.content_margin_bottom = 14
	panel_host.add_theme_stylebox_override("panel", st)
	add_child(panel_host)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel_host.add_child(v)
	var row := HBoxContainer.new()
	v.add_child(row)
	panel_title = _label("Panel", 24, Color(1, 0.95, 0.75))
	panel_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(panel_title)
	var close := Button.new()
	close.text = "✕"
	close.custom_minimum_size = Vector2(46, 46)
	close.pressed.connect(close_panel)
	row.add_child(close)
	panel_body = VBoxContainer.new()
	panel_body.add_theme_constant_override("separation", 8)
	panel_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(panel_body)

func toggle_panel(name: String) -> void:
	if paused and name != "pause":
		return
	if panel_open == name:
		close_panel()
		return
	_open_panel(name)

func _open_panel(name: String) -> void:
	close_panel()
	panel_open = name
	panel_host.visible = true
	for c in panel_body.get_children():
		c.queue_free()
	match name:
		"inventory":
			panel_title.text = "🎒 Inventaris"
			_build_inventory()
		"shop":
			panel_title.text = "🏪 Toko Rina"
			_build_shop()
		"journal":
			panel_title.text = "📖 Jurnal & Kalender"
			_build_journal()
		"bundles":
			panel_title.text = "🏛 Balai Desa — Bundle"
			_build_bundles()
		"pause":
			panel_title.text = "⚙ Menu"
			_build_pause()

func close_panel() -> void:
	panel_open = ""
	panel_host.visible = false

func _build_inventory() -> void:
	var hint := _label("Tap item untuk menaruhnya di slot hotbar terpilih (slot %d)." % (GameState.selected_slot + 1), 15, Color(0.8, 0.9, 0.85))
	panel_body.add_child(hint)
	var grid := GridContainer.new()
	grid.columns = 8
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	panel_body.add_child(grid)
	var ids: Array = GameState.inventory.keys()
	ids.sort()
	if ids.is_empty():
		grid.add_child(_label("Masih kosong. Tanam & panen dulu!", 16, Color(0.8, 0.8, 0.8)))
	for id in ids:
		var sid := str(id)
		var cell := Button.new()
		cell.custom_minimum_size = Vector2(76, 76)
		cell.focus_mode = Control.FOCUS_NONE
		var st := StyleBoxFlat.new()
		st.bg_color = Content.item_color(sid)
		st.set_corner_radius_all(10)
		cell.add_theme_stylebox_override("normal", st)
		var st2 := st.duplicate() as StyleBoxFlat
		st2.bg_color = Content.item_color(sid).lightened(0.2)
		cell.add_theme_stylebox_override("hover", st2)
		cell.add_theme_stylebox_override("pressed", st2)
		var n := GameState.count_item(sid)
		cell.text = "%s\nx%d" % [_short(sid), n]
		cell.add_theme_font_size_override("font_size", 13)
		cell.add_theme_color_override("font_color", _text_on(Content.item_color(sid)))
		cell.tooltip_text = Content.item_name(sid)
		cell.pressed.connect(_assign_hotbar.bind(sid))
		grid.add_child(cell)
	# info item terpilih
	var sel := GameState.selected_item()
	if sel != "":
		var info := _label("Dipilih: %s — %s" % [Content.item_name(sel), _item_desc(sel)], 16, Color(1, 0.95, 0.8))
		info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		panel_body.add_child(info)

func _assign_hotbar(sid: String) -> void:
	if GameState.hotbar.size() <= GameState.selected_slot:
		while GameState.hotbar.size() < GameState.selected_slot:
			GameState.hotbar.append("")
		GameState.hotbar.append(sid)
	else:
		GameState.hotbar[GameState.selected_slot] = sid
	GameState.inventory_changed.emit()
	_update_hotbar()

func _buy_seed(crop_id: String, price: int) -> void:
	if GameState.spend_money(price):
		GameState.add_item(Content.seed_id(crop_id), 1)
		GameState.flags["bought_seed"] = true
		GameState.check_quests()
		GameState.notify("Beli benih %s." % Content.CROPS[crop_id]["name"], Color(0.8, 1, 0.8))
		_open_panel("shop")

func _sell_stack(sid: String, total: int) -> void:
	var n := GameState.count_item(sid)
	if n <= 0:
		return
	GameState.bump("ship:" + sid, n)
	GameState.remove_item(sid, n)
	GameState.add_money(total)
	GameState.bump("ship_total", n)
	GameState.notify("Terjual %s +%dg" % [Content.item_name(sid), total], Color(1, 0.9, 0.4))
	_open_panel("shop")

func _short(id: String) -> String:
	var n := Content.item_name(id)
	return n.substr(0, 9) if n.length() > 9 else n

func _item_desc(id: String) -> String:
	if Content.ITEMS.has(id):
		return str(Content.ITEMS[id].get("desc", ""))
	if Content.CROPS.has(id):
		var c: Dictionary = Content.CROPS[id]
		return "Musim %s, tumbuh %d hari, jual %dg." % [c["season"], c["days"], c["sell"]]
	if id.begins_with("benih_"):
		return "Benih — tanam di petak cangkulan."
	if Content.TOOLS.has(id):
		return "Alat kerja. Pilih lalu tekan Kerja."
	return ""

func _text_on(c: Color) -> Color:
	return Color(0.1, 0.1, 0.1) if (c.r * 0.3 + c.g * 0.6 + c.b * 0.1) > 0.6 else Color(1, 1, 1)

func _discount_active() -> bool:
	for f in GameState.current_festivals():
		if str(f["id"]) == "f_pasar":
			return true
	return false

func _build_shop() -> void:
	var disc := _discount_active()
	var header := _label("Diskon festival −40% hari ini!" if disc else "Beli benih sesuai musim, jual hasil panen.", 16, Color(1, 0.85, 0.5))
	panel_body.add_child(header)

	var split := HBoxContainer.new()
	split.add_theme_constant_override("separation", 24)
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel_body.add_child(split)

	var buy_col := VBoxContainer.new()
	buy_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buy_col.add_child(_label("BELI", 18, Color(0.6, 1, 0.7)))
	split.add_child(buy_col)
	var buy_scroll := ScrollContainer.new()
	buy_scroll.custom_minimum_size = Vector2(320, 360)
	buy_col.add_child(buy_scroll)
	var buy_list := VBoxContainer.new()
	buy_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buy_scroll.add_child(buy_list)

	var sk := GameState.season_key()
	for crop_id in Content.seeds_for_season(sk):
		var price := int(Content.CROPS[crop_id]["seed"])
		if disc:
			price = int(price * 0.6)
		_shop_row(buy_list, "Benih %s" % Content.CROPS[crop_id]["name"], price, _buy_seed.bind(crop_id, price))
	_shop_row(buy_list, "Pakan Ayam", 8, func():
		if GameState.spend_money(8):
			GameState.add_item("pakan", 1)
			_open_panel("shop"))
	if not GameState.has_item("kapak"):
		_shop_row(buy_list, "Kapak (alat)", 250, func():
			if GameState.spend_money(250):
				GameState.add_item("kapak", 1)
				GameState.check_quests()
				GameState.notify("Kapak dibeli! Tekan Kerja untuk menebang.", Color(0.8, 1, 0.8))
				_open_panel("shop"))
	if not GameState.has_item("linggis"):
		_shop_row(buy_list, "Linggis (alat)", 300, func():
			if GameState.spend_money(300):
				GameState.add_item("linggis", 1)
				GameState.check_quests()
				GameState.notify("Linggis dibeli! Untuk menambang batu.", Color(0.8, 1, 0.8))
				_open_panel("shop"))
	_shop_row(buy_list, "Ayam (kandang)", 250, func():
		if GameState.spend_money(250):
			MultiplayerManager.do_action("chickens", {"v": GameState.chickens + 1})
			GameState.chickens += 1
			GameState.check_quests()
			GameState.notify("Ayam baru masuk kandang!", Color(1, 0.9, 0.7))
			_open_panel("shop"))

	var sell_col := VBoxContainer.new()
	sell_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sell_col.add_child(_label("JUAL", 18, Color(1, 0.8, 0.6)))
	split.add_child(sell_col)
	var sell_scroll := ScrollContainer.new()
	sell_scroll.custom_minimum_size = Vector2(320, 360)
	sell_col.add_child(sell_scroll)
	var sell_list := VBoxContainer.new()
	sell_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sell_scroll.add_child(sell_list)

	var any := false
	for id in GameState.inventory:
		var sid := str(id)
		if Content.TOOLS.has(sid) or sid == "cincin" or sid == "ayam" or sid.begins_with("benih_"):
			continue
		var price2 := Content.sell_price(sid)
		if price2 <= 0:
			continue
		any = true
		var total := price2 * GameState.count_item(sid)
		_shop_row(sell_list, "%s x%d" % [Content.item_name(sid), GameState.count_item(sid)], total, _sell_stack.bind(sid, total))
	if not any:
		sell_list.add_child(_label("Tidak ada yang bisa dijual.", 15, Color(0.8, 0.8, 0.8)))

func _shop_row(parent: Node, title: String, price: int, on_buy: Callable) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var l := _label(title, 15, Color(0.95, 0.97, 1))
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	var b := Button.new()
	b.text = "%dg" % price
	b.custom_minimum_size = Vector2(90, 38)
	b.focus_mode = Control.FOCUS_NONE
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.25, 0.45, 0.25)
	st.set_corner_radius_all(8)
	b.add_theme_stylebox_override("normal", st)
	var st2 := st.duplicate() as StyleBoxFlat
	st2.bg_color = Color(0.33, 0.56, 0.33)
	b.add_theme_stylebox_override("hover", st2)
	b.add_theme_stylebox_override("pressed", st2)
	b.pressed.connect(on_buy)
	row.add_child(b)
	parent.add_child(row)

func _build_journal() -> void:
	panel_body.add_child(_label("MISI AKTIF", 18, Color(0.7, 0.9, 1)))
	if GameState.quests_active.is_empty():
		panel_body.add_child(_label("Tidak ada. Selesaikan misi sebelumnya!", 15, Color(0.8, 0.8, 0.8)))
	for qid in GameState.quests_active:
		var q: Dictionary = GameState.quest_def(str(qid))
		if q.is_empty():
			continue
		var box := VBoxContainer.new()
		var t := _label("▸ %s  (Bab %d)" % [q["title"], q["ch"]], 17, Color(1, 0.95, 0.6))
		box.add_child(t)
		var d := _label(str(q.get("desc", "")), 15, Color(0.9, 0.93, 1))
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.custom_minimum_size = Vector2(650, 0)
		box.add_child(d)
		panel_body.add_child(box)
	panel_body.add_child(_label("SELESAI: %d misi" % GameState.quests_done.size(), 16, Color(0.6, 1, 0.7)))
	panel_body.add_child(_label("KALENDER FESTIVAL", 18, Color(0.7, 0.9, 1)))
	for f in Content.FESTIVALS:
		var when := "Musim %s, hari %d" % [Content.SEASONS[int(f["season"])] if int(f["season"]) >= 0 else "apa saja", f["day"]]
		panel_body.add_child(_label("• %s — %s" % [f["name"], when], 15, Color(0.9, 0.9, 0.85)))

func _build_bundles() -> void:
	panel_body.add_child(_label("Serahkan item untuk membuka hadiah desa. (8 bundle)", 15, Color(0.85, 0.9, 1)))
	for b in Content.BUNDLES:
		var bid := str(b["id"])
		var done := bool(GameState.bundles.get(bid, false))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var t := _label(("✅ " if done else "▫ ") + str(b["name"]), 17, Color(1, 0.95, 0.7) if not done else Color(0.6, 1, 0.7))
		info.add_child(t)
		if not done:
			var parts := []
			for k in b["items"]:
				var need := int(b["items"][k])
				var have := GameState.count_item(str(k))
				var ok := have >= need
				parts.append("%s %d/%d" % [Content.item_name(str(k)), mini(have, need), need])
			var il := _label("  ".join(parts), 14, Color(0.85, 0.9, 0.85))
			il.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			il.custom_minimum_size = Vector2(460, 0)
			info.add_child(il)
		row.add_child(info)
		if not done:
			var btn := Button.new()
			btn.text = "Serahkan"
			btn.custom_minimum_size = Vector2(120, 42)
			btn.focus_mode = Control.FOCUS_NONE
			btn.disabled = not GameState.can_deliver_bundle(bid)
			var st := StyleBoxFlat.new()
			st.bg_color = Color(0.3, 0.5, 0.3) if not btn.disabled else Color(0.3, 0.3, 0.3)
			st.set_corner_radius_all(8)
			btn.add_theme_stylebox_override("normal", st)
			var bid2 := bid
			btn.pressed.connect(func():
				GameState.deliver_bundle(bid2)
				_open_panel("bundles"))
			row.add_child(btn)
		panel_body.add_child(row)

func _build_pause() -> void:
	if MultiplayerManager.is_online():
		var names := []
		for id in MultiplayerManager.players:
			names.append(str(MultiplayerManager.players[id]["name"]))
		panel_body.add_child(_label("Pemain online: " + ", ".join(names), 16, Color(0.7, 0.9, 1)))
	var btns := [
		["▶ Lanjut", func(): toggle_pause()],
		["💾 Simpan Game", func():
			if MultiplayerManager.mode == "offline":
				GameState.save_game()
				toast("Tersimpan!", Color(0.6, 1, 0.6))
			else:
				toast("Hanya bisa menyimpan di single player.", Color(1, 0.7, 0.5))],
		["🏠 Kembali ke Menu", func():
			_confirm_quit()],
		["❌ Keluar Aplikasi", func():
			if MultiplayerManager.mode == "offline":
				GameState.save_game()
			get_tree().quit()],
	]
	for entry in btns:
		var b := Button.new()
		b.text = entry[0]
		b.custom_minimum_size = Vector2(400, 56)
		b.focus_mode = Control.FOCUS_NONE
		var st := StyleBoxFlat.new()
		st.bg_color = Color(0.2, 0.26, 0.33)
		st.set_corner_radius_all(10)
		b.add_theme_stylebox_override("normal", st)
		var st2 := st.duplicate() as StyleBoxFlat
		st2.bg_color = Color(0.28, 0.36, 0.45)
		b.add_theme_stylebox_override("hover", st2)
		b.add_theme_stylebox_override("pressed", st2)
		b.pressed.connect(entry[1])
		panel_body.add_child(b)

func _confirm_quit() -> void:
	close_panel()
	paused = false
	if MultiplayerManager.mode == "offline":
		GameState.save_game()
	var main := get_parent().get_parent() if get_parent() else null
	if main and main.has_method("show_menu"):
		if MultiplayerManager.mode != "offline":
			MultiplayerManager.leave()
		else:
			main.show_menu("Game disimpan.")

func toggle_pause() -> void:
	paused = not paused
	if paused:
		_open_panel("pause")
	else:
		close_panel()
