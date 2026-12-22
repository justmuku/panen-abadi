class_name GameUI
extends Control
## HUD, panel, dialog, peta, memancing, dan chat.

var world: Node = null
var dialogue_open := false
var _blip := 0.0
var _voice := 1.0
var panel_open := ""
var touch: TouchControls
var hud: Control
var quest_card: PanelContainer

var _info: Control
var _q_title: Label
var _q_desc: Label
var _q_bar: ProgressBar
var _q_num: Label
var _toasts: VBoxContainer
var _dim: ColorRect
var _dlg: Control
var _dlg_box: PanelContainer
var _dlg_name: Label
var _dlg_text: Label
var _dlg_hint: Label
var _dlg_face: TextureRect
var _dlg_tag: PanelContainer
var _dlg_choices: VBoxContainer
var _lines: Array = []
var _li := 0
var _choices: Array = []
var _type_tw: Tween
var _panel: PanelContainer
var _p_title: Label
var _p_tabs: HBoxContainer
var _p_body: VBoxContainer
var _p_scroll: ScrollContainer
var _chapter: Control
var _queue: Array = []          # cerita/bab yang menunggu giliran
var _fish_lbl: Label
var _reel: Control
var _reel_need := 0
var _reel_miss := 0
var _reel_t := 0.0
var _reel_zone := 0.4
var _reel_w := 0.24
var _reel_speed := 1.0
var _night: ColorRect
var _night_lbl: Label
var _chat_box: VBoxContainer
var _chat_in: LineEdit
var _sel_item := ""
var _map_img: ImageTexture
var _tick := 0.0
var _done_banner: Control

func _ready() -> void:
	world = get_parent()
	UIUtil.fill(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UIKit.theme()
	hud = Control.new()
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIUtil.fill(hud)
	add_child(hud)
	touch = TouchControls.new()
	touch.ui = self
	touch.world = world
	touch.tapped.connect(_on_tap)
	hud.add_child(touch)
	_build_hud()
	_build_fishing()
	_build_dialogue()
	_build_panel()
	_build_chat()
	_night = ColorRect.new()
	_night.color = Color(0.03, 0.04, 0.1, 0)
	_night.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIUtil.fill(_night)
	add_child(_night)
	_night_lbl = UIKit.label("", 32, Color(1, 0.95, 0.8), 600)
	_night_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_night_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_night_lbl.modulate.a = 0.0
	UIUtil.fill(_night_lbl)
	add_child(_night_lbl)

	GameState.quests_changed.connect(_update_quest)
	GameState.inventory_changed.connect(_update_quest)
	GameState.notified.connect(toast)
	GameState.item_gained.connect(_on_item)
	GameState.story.connect(func(l): _enqueue({"lines": l}))
	GameState.chapter_started.connect(func(c): _enqueue({"chapter": c}))
	GameState.quest_done_fx.connect(_quest_banner)
	GameState.day_started.connect(_on_day)
	MultiplayerManager.chat_received.connect(_on_chat)
	MultiplayerManager.status_changed.connect(func(t): toast(t, Color(0.75, 0.92, 1.0)))
	MultiplayerManager.players_changed.connect(func(): touch.layout())
	_update_quest()

func blocks_game() -> bool:
	return world.cutscene != "" or dialogue_open or panel_open != "" or _chapter != null or _night.color.a > 0.05 or (_chat_in and _chat_in.visible)

func _sync_block() -> void:
	var b := blocks_game()
	hud.visible = not (world.cutscene != "" or dialogue_open or panel_open != "" or _chapter != null)
	if b:
		touch.release_all()
	var p = world.local_player()
	if p:
		p.frozen = b or not world.fishing.is_empty()

func _process(delta: float) -> void:
	_tick -= delta
	if _tick <= 0.0:
		_tick = 0.25
		_info.queue_redraw()
		touch.quest_pos = world.quest_target() if world.quest_arrow.visible else null
		if not blocks_game() and world.fishing.is_empty() and not _queue.is_empty():
			_next_in_queue()
	# suara bicara kecil mengikuti huruf yang muncul, nadanya beda tiap warga
	if dialogue_open and _dlg_text.visible_ratio < 1.0:
		_blip -= delta
		if _blip <= 0.0:
			_blip = 0.085
			Suara.sfx("ketik", -5.0, 0.07, _voice)
	if _reel.visible:
		_reel_t += delta * _reel_speed
		_reel.queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_inside_tree():
		_back()

func _back() -> void:
	if _chapter:
		_close_chapter()
	elif dialogue_open:
		_advance()
	elif panel_open != "":
		close_panel()
	elif _chat_in.visible:
		_chat_in.visible = false
	else:
		toggle_panel("pause")

func _on_tap(id: String) -> void:
	match id:
		"bag": toggle_panel("inventory")
		"journal", "quest": toggle_panel("journal")
		"map": toggle_panel("map")
		"menu": toggle_panel("pause")
		"chat": _show_chat()
		"jump": world.local_player().jump()
		"eat": world.use_selected()
		"rot": world.rotate_piece()
		"ride": world.ride_button()
		"exit": world.exit_room()
		"cancel":
			if world.placing.is_empty():
				world.decor_mode = false
			else:
				world.cancel_piece()

func set_action(t: Dictionary) -> void:
	touch.action = t

func select_slot(i: int) -> void:
	GameState.selected_slot = clampi(i, 0, GameState.HOTBAR_SIZE - 1)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and not blocks_game():
		world.local_player().set_look_delta(event.relative.x, event.relative.y)
	if not (event is InputEventKey):
		return
	if event.is_action_pressed("pause"):
		_back()
	elif _chapter and event.pressed:
		_close_chapter()
	elif dialogue_open:
		if event.is_action_pressed("interact") or event.is_action_pressed("jump"):
			_advance()
	elif event.is_action_pressed("inventory"):
		toggle_panel("inventory")
	elif event.is_action_pressed("journal"):
		toggle_panel("journal")
	elif panel_open == "":
		if event.is_action_pressed("interact") or event.is_action_pressed("tool"):
			if not world.fishing.is_empty():
				fish_input()
			else:
				world.action_held = true
				world.do_action()
		elif event.is_action_released("interact") or event.is_action_released("tool"):
			world.action_held = false
		elif event.is_action_pressed("jump"):
			world.local_player().jump()
		elif event.is_action_pressed("chat"):
			_show_chat()
		else:
			for i in range(1, 9):
				if event.is_action_pressed("hotbar_%d" % i):
					select_slot(i - 1)

# ===========================================================================
# HUD
# ===========================================================================
func _build_hud() -> void:
	_info = Control.new()
	_info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIUtil.place(_info, Control.PRESET_TOP_LEFT, Vector2(16, 14), Vector2(252, 116))
	_info.draw.connect(_draw_info)
	hud.add_child(_info)
	quest_card = PanelContainer.new()
	quest_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st := UIKit.box(Color(0.99, 0.95, 0.85, 0.93), 14, UIKit.WOOD, 3, 9)
	st.content_margin_left = 14
	st.content_margin_right = 14
	quest_card.add_theme_stylebox_override("panel", st)
	UIUtil.place(quest_card, Control.PRESET_TOP_LEFT, Vector2(282, 14), Vector2(372, 0))
	hud.add_child(quest_card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 1)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	quest_card.add_child(v)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(row)
	_q_title = UIKit.label("", 19, UIKit.INK, 600)
	_q_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_q_title.clip_text = true
	row.add_child(_q_title)
	_q_num = UIKit.label("", 18, UIKit.GREEN.darkened(0.2), 600)
	row.add_child(_q_num)
	_q_desc = UIKit.wrap("", 15)
	_q_desc.custom_minimum_size = Vector2(340, 0)
	_q_desc.max_lines_visible = 3
	v.add_child(_q_desc)
	_q_bar = ProgressBar.new()
	_q_bar.show_percentage = false
	_q_bar.custom_minimum_size = Vector2(0, 8)
	_q_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_q_bar.add_theme_stylebox_override("background", UIKit.box(UIKit.PAPER_D, 4))
	_q_bar.add_theme_stylebox_override("fill", UIKit.box(UIKit.GREEN, 4))
	v.add_child(_q_bar)
	_toasts = VBoxContainer.new()
	_toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toasts.add_theme_constant_override("separation", 5)
	UIUtil.place(_toasts, Control.PRESET_CENTER_TOP, Vector2(0, 134), Vector2(560, 0))
	add_child(_toasts)
	var fix := func():
		var sx: float = touch._safe.position.x
		_info.offset_left = 16 + sx
		_info.offset_right = 268 + sx
		quest_card.offset_left = 282 + sx
		quest_card.offset_right = 654 + sx
	touch.resized.connect(fix)
	fix.call()

func _draw_info() -> void:
	var f := UIKit.font(600)
	var r := Rect2(Vector2.ZERO, _info.size)
	_info.draw_style_box(UIKit.box(Color(0.99, 0.95, 0.85, 0.93), 16, UIKit.WOOD, 3), r)
	var wk := GameState.weather_kind()
	var ic := {"rain": "rain", "snow": "snow"}.get(wk, "moon" if GameState.is_night() else "sun") as String
	_info.draw_circle(Vector2(37, 37), 24, Color(0.25, 0.32, 0.55) if GameState.is_night() else Color(0.5, 0.75, 0.92))
	UIKit.glyph(_info, ic, Vector2(37, 37), 17, Color(1, 0.86, 0.35) if ic in ["sun", "moon"] else Color.WHITE)
	_info.draw_string(f, Vector2(72, 38), GameState.clock_string(), HORIZONTAL_ALIGNMENT_LEFT, -1, 27, UIKit.INK)
	_info.draw_string(UIKit.font(500), Vector2(72, 58), "%s %d · Tahun %d" % [Content.SEASONS[GameState.season_idx()], GameState.day_of_season(), GameState.year()], HORIZONTAL_ALIGNMENT_LEFT, 172, 16, UIKit.INK_SOFT)
	UIKit.glyph(_info, "coin", Vector2(163, 28), 11)
	_info.draw_string(f, Vector2(178, 35), "%dg" % GameState.money, HORIZONTAL_ALIGNMENT_LEFT, 70, 18, Color(0.62, 0.42, 0.08))
	UIKit.glyph(_info, "bolt", Vector2(24, 89), 14, UIKit.GOLD.darkened(0.1))
	var br := Rect2(42, 78, 196, 22)
	_info.draw_style_box(UIKit.box(UIKit.PAPER_D, 11), br)
	var k := clampf(GameState.energy / GameState.max_energy, 0.0, 1.0)
	if k > 0.03:
		_info.draw_style_box(UIKit.box(UIKit.GREEN if k > 0.5 else (UIKit.GOLD if k > 0.22 else UIKit.RED), 11), Rect2(br.position, Vector2(maxf(22.0, br.size.x * k), 22)))
	_info.draw_string(f, Vector2(42, 95), "%d / %d" % [int(GameState.energy), int(GameState.max_energy)], HORIZONTAL_ALIGNMENT_CENTER, 196, 15, UIKit.INK)

func _update_quest() -> void:
	var q := Story.def(GameState.current_quest())
	quest_card.visible = not q.is_empty()
	if q.is_empty():
		return
	var p := GameState.quest_progress(q)
	_q_title.text = str(q["title"])
	_q_desc.text = str(q["desc"])
	_q_bar.visible = int(p[1]) > 1
	_q_bar.max_value = maxi(1, int(p[1]))
	_q_bar.value = int(p[0])
	_q_num.text = "%d/%d" % [mini(int(p[0]), int(p[1])), int(p[1])] if int(p[1]) > 1 else ""

func toast(text: String, color: Color = Color.WHITE) -> void:
	for c in _toasts.get_children():
		if c.get_meta("t", "") == text and not c.is_queued_for_deletion():
			return
	while _toasts.get_child_count() > 3:
		var old := _toasts.get_child(0)
		_toasts.remove_child(old)
		old.queue_free()
	var pc := PanelContainer.new()
	pc.set_meta("t", text)
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pc.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var st := UIKit.box(Color(0.24, 0.16, 0.1, 0.88), 18, Color(0, 0, 0, 0), 0, 7)
	st.content_margin_left = 18
	st.content_margin_right = 18
	pc.add_theme_stylebox_override("panel", st)
	var l := UIKit.label(text, 18, color)
	pc.add_child(l)
	_toasts.add_child(pc)
	pc.modulate.a = 0.0
	var tw := pc.create_tween()
	tw.tween_property(pc, "modulate:a", 1.0, 0.15)
	tw.tween_interval(1.6 + text.length() * 0.035)
	tw.tween_property(pc, "modulate:a", 0.0, 0.4)
	tw.tween_callback(pc.queue_free)

func _on_item(id: String, n: int) -> void:
	toast("+%d %s" % [n, Content.item_name(id)], Color(1, 0.97, 0.85))

func _on_day(_d: int) -> void:
	for f in GameState.current_festivals():
		toast("Hari ini %s! Datanglah ke alun-alun." % f["name"], Color(1.0, 0.88, 0.45))
	if GameState.day_of_season() == 1:
		toast("Musim %s tiba. Tanaman musim lalu berhenti tumbuh." % Content.SEASONS[GameState.season_idx()], Color(1, 0.95, 0.75))

func _quest_banner(title: String, money: int) -> void:
	if _done_banner and is_instance_valid(_done_banner):
		_done_banner.queue_free()
	var pc := PanelContainer.new()
	_done_banner = pc
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pc.add_theme_stylebox_override("panel", UIKit.box(UIKit.GREEN, 20, UIKit.PAPER, 4, 14))
	UIUtil.place(pc, Control.PRESET_CENTER, Vector2(0, -95), Vector2(380, 0))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	pc.add_child(v)
	for q in [["Misi selesai", 18, Color(1, 1, 0.85)], [title, 28, Color.WHITE], ["+%dg" % money, 20, Color(1, 0.92, 0.5)]]:
		if q[0] == "+0g":
			continue
		var l := UIKit.label(q[0], q[1], q[2], 600)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	add_child(pc)
	pc.pivot_offset = Vector2(190, 50)
	pc.scale = Vector2(0.5, 0.5)
	var tw := pc.create_tween()
	tw.tween_property(pc, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.7)
	tw.tween_property(pc, "modulate:a", 0.0, 0.4)
	tw.tween_callback(pc.queue_free)
	Suara.sfx("misi", -3.0, 0.0)
	Input.vibrate_handheld(40)

func fade_door(a: float, b: float) -> void:
	var tw := create_tween()
	tw.tween_method(func(v: float): _night.color.a = v, a, b, 0.22)
	await tw.finished

func fade_night(reason: String) -> void:
	_sync_block()
	_night_lbl.text = reason if reason != "" else "Selamat tidur..."
	var tw := create_tween()
	tw.tween_property(_night, "color:a", 1.0, 0.6)
	tw.parallel().tween_property(_night_lbl, "modulate:a", 1.0, 0.6)
	tw.tween_interval(1.0 if reason == "" else 2.2)
	await tw.finished
	_night_lbl.text = "%s, hari %d" % [Content.SEASONS[GameState.day / GameState.DAYS_PER_SEASON % 4], GameState.day % GameState.DAYS_PER_SEASON + 1]
	var tw2 := create_tween()
	tw2.tween_interval(0.8)
	tw2.tween_property(_night, "color:a", 0.0, 0.8)
	tw2.parallel().tween_property(_night_lbl, "modulate:a", 0.0, 0.6)
	tw2.tween_callback(_sync_block)

# ===========================================================================
# Dialog
# ===========================================================================
func _build_dialogue() -> void:
	_dlg = Control.new()
	UIUtil.fill(_dlg)
	_dlg.visible = false
	_dlg.mouse_filter = Control.MOUSE_FILTER_STOP
	_dlg.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			_advance())
	add_child(_dlg)
	_dlg_box = PanelContainer.new()
	_dlg_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st := UIKit.box(UIKit.PAPER, 22, UIKit.WOOD, 5, 22)
	st.content_margin_left = 190
	st.content_margin_right = 34
	st.content_margin_top = 30
	_dlg_box.add_theme_stylebox_override("panel", st)
	UIUtil.place(_dlg_box, Control.PRESET_CENTER_BOTTOM, Vector2(0, -22), Vector2(940, 176))
	_dlg.add_child(_dlg_box)
	_dlg_text = UIKit.wrap("", 24, UIKit.INK)
	_dlg_text.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_dlg_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dlg_box.add_child(_dlg_text)
	_dlg_face = TextureRect.new()
	_dlg_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_dlg_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIUtil.place(_dlg_face, Control.PRESET_CENTER_BOTTOM, Vector2(-372, -30), Vector2(206, 206))
	_dlg.add_child(_dlg_face)
	_dlg_tag = PanelContainer.new()
	_dlg_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ts := UIKit.box(UIKit.WOOD, 14, UIKit.PAPER, 3, 6)
	ts.content_margin_left = 20
	ts.content_margin_right = 20
	_dlg_tag.add_theme_stylebox_override("panel", ts)
	UIUtil.place(_dlg_tag, Control.PRESET_CENTER_BOTTOM, Vector2(0, -178))
	_dlg_tag.grow_horizontal = Control.GROW_DIRECTION_END
	_dlg_tag.offset_left = -270
	_dlg_tag.offset_right = -270
	_dlg.add_child(_dlg_tag)
	_dlg_name = UIKit.label("", 21, UIKit.PAPER, 600)
	_dlg_tag.add_child(_dlg_name)
	_dlg_hint = UIKit.label("Ketuk untuk lanjut", 15, UIKit.INK_SOFT)
	UIUtil.place(_dlg_hint, Control.PRESET_CENTER_BOTTOM, Vector2(370, -34))
	_dlg_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dlg.add_child(_dlg_hint)
	_dlg_choices = VBoxContainer.new()
	_dlg_choices.add_theme_constant_override("separation", 8)
	_dlg_choices.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIUtil.place(_dlg_choices, Control.PRESET_CENTER_BOTTOM, Vector2(180, -212), Vector2(560, 0))
	_dlg.add_child(_dlg_choices)

func show_dialogue(lines: Array, choices: Array = []) -> void:
	_lines = lines
	_li = 0
	_choices = choices
	dialogue_open = true
	_dlg.visible = true
	_sync_block()
	_show_line()

func _show_line() -> void:
	for c in _dlg_choices.get_children():
		c.queue_free()
	var l: Array = _lines[_li]
	var who := str(l[0])
	var npc := Content.NPCS.has(who)
	_dlg_tag.visible = who != ""
	_dlg_name.text = Content.NPCS[who]["name"] if npc else who
	if npc:
		var h := GameState.hearts(who)
		_dlg_name.text += "  ·  %d hati" % h
	_dlg_face.visible = npc
	_dlg_face.texture = IconAtlas.tex("npc_" + who) if npc else null
	var st := _dlg_box.get_theme_stylebox("panel") as StyleBoxFlat
	st.content_margin_left = 206 if npc else 44
	_dlg_tag.offset_left = -270 if npc else -430
	_dlg_tag.offset_right = _dlg_tag.offset_left
	_dlg_text.text = str(l[1])
	_dlg_text.add_theme_color_override("font_color", UIKit.INK if who != "" else UIKit.INK_SOFT)
	_dlg_text.visible_ratio = 0.0
	_voice = 1.0 if not npc else {"m": 0.72, "f": 1.25}[Content.NPCS[who]["gender"]] * (1.0 + (absi(hash(who)) % 9 - 4) * 0.035) * (1.5 if who == "tejo" else 1.0)
	if _type_tw:
		_type_tw.kill()
	_type_tw = create_tween()
	_type_tw.tween_property(_dlg_text, "visible_ratio", 1.0, _dlg_text.text.length() * 0.018)
	var last := _li >= _lines.size() - 1
	_dlg_hint.visible = not last or _choices.is_empty()
	if last and not _choices.is_empty():
		_show_choices()

func _show_choices() -> void:
	for ch in _choices:
		var cmd := str(ch["cmd"])
		var b := UIKit.button(str(ch["text"]), UIKit.GOLD.darkened(0.12) if ch.get("hot", false) else (UIKit.GREEN if cmd != "close" else UIKit.WOOD), func():
			if cmd == "close":
				close_dialogue()
			else:
				world.handle_cmd(cmd), Vector2(560, 54), 19)
		b.disabled = ch.get("off", false)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_dlg_choices.add_child(b)

func _advance() -> void:
	if not dialogue_open:
		return
	if _dlg_text.visible_ratio < 0.98:
		_type_tw.kill()
		_dlg_text.visible_ratio = 1.0
		return
	if _li < _lines.size() - 1:
		_li += 1
		_show_line()
	elif _choices.is_empty():
		close_dialogue()

func close_dialogue() -> void:
	if not dialogue_open:
		return
	dialogue_open = false
	_dlg.visible = false
	world.dialogue_closed()
	_sync_block()

# --- bab & cerita berantai ---
func _enqueue(e: Dictionary) -> void:
	_queue.append(e)

func _next_in_queue() -> void:
	var e: Dictionary = _queue.pop_front()
	if e.has("lines"):
		show_dialogue(e["lines"], [])
	else:
		_show_chapter(int(e["chapter"]))

func _show_chapter(ch: int) -> void:
	var c := ColorRect.new()
	c.color = Color(0.1, 0.07, 0.05, 0.9)
	UIUtil.fill(c)
	add_child(c)
	_chapter = c
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIUtil.place(v, Control.PRESET_CENTER, Vector2.ZERO, Vector2(820, 0))
	c.add_child(v)
	var d: Array = Story.CHAPTERS[ch]
	for q in [["BAB %d" % ch if ch <= 10 else "CERITA BARU", 24, UIKit.GOLD, 600], [d[0], 52, UIKit.PAPER, 700], [d[1], 25, Color(0.92, 0.86, 0.75), 400], ["Ketuk untuk mulai", 18, Color(0.75, 0.65, 0.52), 500]]:
		var l := UIKit.label(q[0], q[1], q[2], q[3])
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.custom_minimum_size = Vector2(820, 0)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(l)
	c.modulate.a = 0.0
	Suara.sfx("bab", -2.0, 0.0)
	c.create_tween().tween_property(c, "modulate:a", 1.0, 0.6)
	c.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and c.modulate.a > 0.9:
			_close_chapter())
	_sync_block()

func _close_chapter() -> void:
	if _chapter == null:
		return
	var c := _chapter
	_chapter = null
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tw := c.create_tween()
	tw.tween_property(c, "modulate:a", 0.0, 0.4)
	tw.tween_callback(c.queue_free)
	_sync_block()

# ===========================================================================
# Memancing
# ===========================================================================
func _build_fishing() -> void:
	_fish_lbl = UIKit.label("", 26, Color(1, 0.98, 0.9), 600)
	_fish_lbl.add_theme_constant_override("outline_size", 12)
	_fish_lbl.add_theme_color_override("font_outline_color", Color(0.15, 0.2, 0.3, 0.9))
	_fish_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIUtil.place(_fish_lbl, Control.PRESET_CENTER, Vector2(0, 90), Vector2(700, 0))
	_fish_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fish_lbl)
	_reel = Control.new()
	_reel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIUtil.place(_reel, Control.PRESET_CENTER, Vector2(0, 150), Vector2(560, 60))
	_reel.visible = false
	_reel.draw.connect(_draw_reel)
	add_child(_reel)

func fish_prompt(t: String, hot: bool = false) -> void:
	_fish_lbl.text = t
	_fish_lbl.add_theme_color_override("font_color", UIKit.GOLD if hot else Color(1, 0.98, 0.9))

func start_reel(rare: int) -> void:
	_reel_need = rare + 1
	_reel_miss = 0
	_reel_t = randf() * 2.0
	_reel_w = [0.3, 0.3, 0.23, 0.17][rare]
	_reel_speed = [0.8, 0.75, 0.95, 1.2][rare]
	_new_zone()
	_reel.visible = true
	fish_prompt("Ketuk saat ikan di zona hijau!")

func _new_zone() -> void:
	_reel_zone = randf_range(0.05, 0.95 - _reel_w)

func _reel_x() -> float:
	return pingpong(_reel_t, 1.0)

func fish_input() -> void:
	if not _reel.visible:
		world.fish_tap()
		return
	var x := _reel_x()
	if x >= _reel_zone - 0.015 and x <= _reel_zone + _reel_w + 0.015:
		_reel_need -= 1
		Suara.sfx("gulung", 2.0)
		Input.vibrate_handheld(25)
		if _reel_need <= 0:
			_reel.visible = false
			world.reel_done(true)
			return
		fish_prompt("Bagus! %d lagi" % _reel_need, true)
	else:
		_reel_miss += 1
		Suara.sfx("gagal", -8.0)
		if _reel_miss >= 3:
			_reel.visible = false
			world.reel_done(false)
			return
		fish_prompt("Meleset! Kesempatan tinggal %d" % (3 - _reel_miss))
	_new_zone()

func end_fishing() -> void:
	_reel.visible = false
	_fish_lbl.text = ""
	_sync_block()

func _draw_reel() -> void:
	var r := Rect2(Vector2.ZERO, _reel.size)
	_reel.draw_style_box(UIKit.box(Color(0.16, 0.32, 0.45, 0.95), 24, UIKit.PAPER, 4), r)
	var w := r.size.x - 20
	_reel.draw_style_box(UIKit.box(Color(0.5, 0.8, 0.4), 14), Rect2(10 + _reel_zone * w, 9, _reel_w * w, r.size.y - 18))
	var t := IconAtlas.tex(str(world.fishing.get("fish", "")))
	if t:
		_reel.draw_texture_rect(t, Rect2(10 + _reel_x() * w - 34, -4, 68, 68), false)

# ===========================================================================
# Panel
# ===========================================================================
func _build_panel() -> void:
	_dim = ColorRect.new()
	_dim.color = Color(0.1, 0.07, 0.04, 0.45)
	_dim.visible = false
	UIUtil.fill(_dim)
	_dim.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed:
			close_panel())
	add_child(_dim)
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", UIKit.box(UIKit.PAPER, 24, UIKit.WOOD, 6, 20))
	UIUtil.place(_panel, Control.PRESET_CENTER, Vector2.ZERO, Vector2(1010, 640))
	_panel.visible = false
	add_child(_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	_panel.add_child(v)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	v.add_child(row)
	_p_title = UIKit.label("", 30, UIKit.INK, 700)
	_p_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_p_title)
	_p_tabs = HBoxContainer.new()
	_p_tabs.add_theme_constant_override("separation", 8)
	row.add_child(_p_tabs)
	row.add_child(UIKit.button("Tutup", UIKit.RED, close_panel, Vector2(110, 54), 19))
	_p_scroll = ScrollContainer.new()
	_p_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_p_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_p_scroll.scroll_deadzone = 14
	v.add_child(_p_scroll)
	_p_body = VBoxContainer.new()
	_p_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_p_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_p_body.add_theme_constant_override("separation", 10)
	_p_scroll.add_child(_p_body)

func toggle_panel(name: String) -> void:
	if panel_open == name:
		close_panel()
	else:
		_open(name)

func close_panel() -> void:
	panel_open = ""
	_panel.visible = false
	_dim.visible = false
	_sync_block()

func _tabs(list: Array) -> void:
	for t in list:
		_p_tabs.add_child(UIKit.button(t[1], UIKit.GREEN if panel_open == t[0] else UIKit.INK_SOFT, _open.bind(t[0]), Vector2(110, 54), 18))

func _open(name: String) -> void:
	var keep := _p_scroll.scroll_vertical if panel_open == name else 0
	panel_open = name
	_panel.visible = true
	_dim.visible = true
	for b in [_p_body, _p_tabs]:
		for c in b.get_children():
			b.remove_child(c)
			c.queue_free()
	match name:
		"inventory", "craft", "diary", "friends", "pet":
			var tb := [["inventory", "Barang"], ["friends", "Warga"], ["diary", "Harian"]]
			if GameState.flags.has("dapur"):
				tb.insert(1, ["craft", "Dapur"])
			if not GameState.pet.is_empty():
				tb.append(["pet", "Piaraan"])
			_tabs(tb)
			_p_title.text = {"inventory": "Tas", "craft": "Dapur & Kerajinan", "diary": "Buku Harian Kakek", "friends": "Warga Desa", "pet": "Piaraanku"}[name]
			call("_build_" + name)
		"shop", "sell":
			_tabs([["shop", "Beli"], ["sell", "Jual"]])
			_p_title.text = ("Toko Rina" if name == "shop" else "Jual Barang") + "  ·  %dg" % GameState.money
			call("_build_" + name)
		"journal": 
			_p_title.text = "Jurnal"
			_build_journal()
		"adopsi":
			_p_title.text = "Kandang Yanto  ·  %dg" % GameState.money
			_build_adopsi()
		"furni":
			_p_title.text = "Perabot Buatan Bima  ·  %dg" % GameState.money
			_build_furni()
		"decor":
			_p_title.text = "Hias Rumah"
			_build_decor()
		"orders":
			_p_title.text = "Papan Pesanan"
			_build_orders()
		"bundles":
			_p_title.text = "Balai Desa"
			_build_bundles()
		"map":
			_p_title.text = "Peta Sungai Emas"
			_build_map()
		"pause", "settings":
			_tabs([["pause", "Menu"], ["settings", "Setelan"]])
			_p_title.text = "Jeda" if name == "pause" else "Setelan"
			call("_build_" + name)
	_sync_block()
	_p_scroll.set_deferred("scroll_vertical", keep)

func _card(parent: Node, c: Color = Color(1, 1, 1, 0.55)) -> HBoxContainer:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", UIKit.box(c, 14, Color(0, 0, 0, 0), 0, 10))
	pc.mouse_filter = Control.MOUSE_FILTER_PASS
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(pc)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	h.mouse_filter = Control.MOUSE_FILTER_PASS
	pc.add_child(h)
	return h

func _texts(h: HBoxContainer, title: String, sub: String, tcol: Color = UIKit.INK) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	v.add_theme_constant_override("separation", 0)
	v.mouse_filter = Control.MOUSE_FILTER_PASS
	h.add_child(v)
	v.add_child(UIKit.label(title, 20, tcol, 600))
	if sub != "":
		v.add_child(UIKit.wrap(sub, 16))
	return v

func _needs(parent: Node, d: Dictionary) -> void:
	var fl := HFlowContainer.new()
	fl.add_theme_constant_override("h_separation", 14)
	fl.mouse_filter = Control.MOUSE_FILTER_PASS
	parent.add_child(fl)
	for k in d:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 2)
		h.mouse_filter = Control.MOUSE_FILTER_PASS
		fl.add_child(h)
		h.add_child(UIKit.icon(str(k), 34))
		var have := GameState.count_item(str(k))
		h.add_child(UIKit.label("%s %d/%d" % [Content.item_name(str(k)), mini(have, int(d[k])), int(d[k])], 16, UIKit.GREEN.darkened(0.25) if have >= int(d[k]) else UIKit.RED.darkened(0.1)))

func _desc(id: String) -> String:
	if Content.CROPS.has(id):
		return "Hasil kebun. Cocok dijual, dimasak, atau dihadiahkan."
	if id.begins_with("benih_"):
		var c: Dictionary = Content.CROPS[id.substr(6)]
		var s: String = "semua musim" if c["season"] == "any" else "musim " + Content.SEASONS[Content.SEASON_KEYS.find(c["season"])]
		return "Tumbuh di %s, siap dalam %d hari%s." % [s, c["days"], ", panen berulang" if int(c["regrow"]) > 0 else ""]
	if Content.FISH.has(id):
		return "Ikan %s." % Content.FISH[id]["where"]
	if Content.TOOLS.has(id):
		return "Alat level %d. Tombol aksi memakainya otomatis." % int(GameState.tool_tier.get(id, 1))
	if Furni.LIST.has(id):
		return str(Furni.LIST[id]["desc"])
	return str(Content.ITEMS.get(id, {}).get("desc", ""))

func _build_inventory() -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 18)
	_p_body.add_child(h)
	var g := GridContainer.new()
	g.columns = 7
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	h.add_child(g)
	var ids: Array = GameState.inventory.keys()
	if not GameState.inventory.has(_sel_item):
		_sel_item = GameState.selected_item() if GameState.has_item(GameState.selected_item()) else (str(ids[0]) if not ids.is_empty() else "")
	for id in ids:
		var sid := str(id)
		var b := Button.new()
		b.custom_minimum_size = Vector2(86, 86)
		UIKit.style_button(b, UIKit.GOLD if sid == _sel_item else UIKit.PAPER_D)
		var ic := UIKit.icon(sid, 0)
		UIUtil.fill(ic, 7)
		b.add_child(ic)
		var n := UIKit.label(str(GameState.count_item(sid)) if not Content.TOOLS.has(sid) else "", 18, UIKit.INK, 700)
		n.add_theme_constant_override("outline_size", 7)
		n.add_theme_color_override("font_outline_color", UIKit.PAPER)
		UIUtil.place(n, Control.PRESET_BOTTOM_RIGHT, Vector2(-7, -5))
		b.add_child(n)
		b.pressed.connect(func():
			_sel_item = sid
			_open("inventory"))
		g.add_child(b)
	var side := VBoxContainer.new()
	side.custom_minimum_size = Vector2(270, 0)
	side.add_theme_constant_override("separation", 9)
	h.add_child(side)
	if _sel_item == "":
		return
	var big := UIKit.icon(_sel_item, 118)
	side.add_child(big)
	side.add_child(UIKit.label(Content.item_name(_sel_item), 23, UIKit.INK, 700))
	side.add_child(UIKit.wrap(_desc(_sel_item), 17))
	if Content.sellable(_sel_item):
		side.add_child(UIKit.label("Harga jual %dg" % Content.sell_price(_sel_item), 17, Color(0.62, 0.42, 0.08), 600))
	side.add_child(UIKit.label("Pasang di bilah bawah:", 16, UIKit.INK_SOFT))
	var sg := GridContainer.new()
	sg.columns = 4
	sg.add_theme_constant_override("h_separation", 6)
	sg.add_theme_constant_override("v_separation", 6)
	side.add_child(sg)
	for i in GameState.HOTBAR_SIZE:
		var hid := str(GameState.hotbar[i])
		var sb := UIKit.button("" if hid != "" else str(i + 1), UIKit.GREEN if hid == _sel_item else UIKit.PAPER_D, func():
			GameState.set_hotbar(i, _sel_item)
			_open("inventory"), Vector2(62, 58), 17)
		sb.add_theme_color_override("font_color", UIKit.INK_SOFT)
		if hid != "":
			var hi := UIKit.icon(hid, 0)
			UIUtil.fill(hi, 5)
			sb.add_child(hi)
		sg.add_child(sb)
	if Content.item_energy(_sel_item) > 0:
		side.add_child(UIKit.button("Makan (+%d energi)" % Content.item_energy(_sel_item), UIKit.GOLD.darkened(0.12), func():
			if GameState.remove_item(_sel_item, 1):
				GameState.heal_energy(Content.item_energy(_sel_item))
			_open("inventory"), Vector2(260, 54), 18))

func _build_craft() -> void:
	for r in Content.RECIPES:
		var fl := str(r["unlock_flag"])
		if fl != "" and not GameState.flags.has(fl):
			continue
		var out := str(r["out"])
		var h := _card(_p_body)
		h.add_child(UIKit.icon(out, 68))
		var en := Content.item_energy(out)
		var v := _texts(h, Content.item_name(out) + (" x%d" % r["count"] if int(r["count"]) > 1 else "") + ("  ·  +%d energi" % en if en > 0 else ""), "")
		_needs(v, r["bahan"])
		var ok := true
		for k in r["bahan"]:
			ok = ok and GameState.has_item(str(k), int(r["bahan"][k]))
		var rid := str(r["id"])
		var b := UIKit.button("Buat", UIKit.GREEN, func():
			GameState.craft(rid)
			_open("craft"), Vector2(120, 56))
		b.disabled = not ok
		h.add_child(b)

func _build_friends() -> void:
	for id in Content.NPCS:
		var d: Dictionary = Content.NPCS[id]
		var met := GameState.flags.has("talk_" + str(id))
		var h := _card(_p_body)
		var ic := UIKit.icon("npc_" + str(id), 78)
		if not met:
			ic.modulate = Color(0.15, 0.1, 0.08, 0.7)
		h.add_child(ic)
		var likes := []
		if GameState.hearts(id) >= 1:
			for l in d["likes"]:
				likes.append(Content.item_name(str(l)))
		var sub: String = d["role"] + ("  ·  Suka: " + ", ".join(likes) if not likes.is_empty() else "  ·  Kesukaannya belum kamu tahu") if met else "Belum berkenalan"
		if GameState.spouse == str(id):
			sub = "Pasanganmu  ·  " + sub
		_texts(h, str(d["name"]) if met else "???", sub)
		var hc := Control.new()
		hc.custom_minimum_size = Vector2(212, 40)
		hc.mouse_filter = Control.MOUSE_FILTER_PASS
		var n := GameState.hearts(id)
		hc.draw.connect(func():
			for i in 10:
				UIKit.glyph(hc, "heart", Vector2(12 + i * 21, 20), 9.5, Color(0.92, 0.36, 0.42) if i < n else Color(0.8, 0.7, 0.58)))
		h.add_child(hc)

const PAGES := ["Hari ini aku menanam stroberi. Siti menertawakanku karena menanamnya terbalik.", "Yanto takut ayam. Hari ini ia memegang satu. Aku menangis, ayamnya juga.",
	"Jaya kehilangan istrinya di laut malam ini. Mercusuar padam. Aku berjanji akan menyalakannya lagi, tapi tanganku gemetar.", "Kalau sungai diam, jangan dengarkan airnya. Dengarkan batunya.",
	"Jantung sungai pecah. Kepingannya kusimpan di tempat paling gelap, supaya tetap ingin bersinar.", "Aku yang mengambil emas terakhir. Untuk obat istriku. Aku tidak menyesal, dan aku menyesal setiap hari.",
	"Untuk cucuku. Kalau kau membaca ini, berarti kau sudah bertemu semua orang. Itulah rahasianya. Bukan emasnya."]

func _build_diary() -> void:
	_p_body.add_child(UIKit.label("%d dari 7 halaman ditemukan" % GameState.pages(), 18, UIKit.INK_SOFT))
	for i in 7:
		var got := GameState.flags.has("page_%d" % (i + 1))
		var h := _card(_p_body, Color(1, 0.98, 0.9, 0.9) if got else Color(0.8, 0.7, 0.55, 0.3))
		_texts(h, "Halaman %d" % (i + 1), PAGES[i] if got else "Belum ditemukan.")

func _build_shop() -> void:
	var disc := false
	for f in GameState.current_festivals():
		disc = disc or str(f["id"]) == "f_pasar"
	if disc:
		_p_body.add_child(UIKit.label("Pasar Tani! Semua benih diskon 40% hari ini.", 19, UIKit.RED, 600))
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 10)
	_p_body.add_child(g)
	var rows: Array = []
	for cid in Content.seeds_for_season(GameState.season_key()):
		rows.append(["benih_" + cid, int(Content.CROPS[cid]["seed"] * (0.6 if disc else 1.0)), "seed"])
	for t in [["kapak", 250], ["linggis", 300]]:
		if not GameState.has_item(t[0]):
			rows.append([t[0], t[1], "tool"])
	if GameState.flags.has("talk_jaya") and not GameState.has_item("pancing"):
		rows.append(["pancing", 400, "tool"])
	rows.append(["pakan", 20, "item"])
	if GameState.quests_done.has("q10"):
		rows.append(["ayam", 400, "ayam"])
	if GameState.wflags.has("rumah_kaca"):
		for cid in Content.CROPS:
			if int(Content.CROPS[cid]["seed"]) > 0 and Content.CROPS[cid]["season"] != GameState.season_key():
				rows.append(["benih_" + cid, int(Content.CROPS[cid]["seed"]) * 2, "seed"])
	for r in rows:
		var id := str(r[0])
		var h := _card(g)
		h.add_child(UIKit.icon(id, 62))
		_texts(h, Content.item_name(id) + ("  (%d)" % GameState.count_item(id) if GameState.has_item(id) else ""), _desc(id) if id != "ayam" else "Punya %d ekor. Bertelur kalau diberi pakan." % GameState.chickens)
		var v := VBoxContainer.new()
		h.add_child(v)
		for n in ([1, 5] if r[2] in ["seed", "item"] else [1]):
			var cost := int(r[1]) * int(n)
			var b := UIKit.button("%s%dg" % ["%dx  " % n if n > 1 else "", cost], UIKit.GREEN, _buy.bind(id, n, cost, str(r[2])), Vector2(112, 44), 17)
			b.disabled = GameState.money < cost or (id == "ayam" and GameState.chickens >= 12)
			v.add_child(b)

func _buy(id: String, n: int, cost: int, kind: String) -> void:
	if not GameState.spend_money(cost):
		return
	Suara.sfx("koin", -4.0, 0.03, 0.85)
	if kind == "ayam":
		GameState.chickens += 1
		MultiplayerManager.do_action("chickens", {"v": GameState.chickens})
	else:
		GameState.add_item(id, n)
		if kind == "seed":
			GameState.flags["bought_seed"] = true
	GameState.check_quests()
	_open("shop")

func _build_adopsi() -> void:
	_p_body.add_child(UIKit.wrap("Piaraan ikut ke mana pun kamu pergi, bahkan ke dalam rumah. Kuda berlari hampir dua kali lebih cepat darimu.", 18))
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 10)
	_p_body.add_child(g)
	for k in Critter.KINDS.keys() + ["kuda"]:
		var horse: bool = k == "kuda"
		if horse and not GameState.quests_done.has("u04"):
			continue
		var kd: Dictionary = Critter.KINDS.get(k, {"name": "Kuda Cokelat", "nick": "Guntur"})
		var cost := 4000 if horse else 500
		var h := _card(g)
		h.add_child(UIKit.icon("hw_" + str(k), 92))
		var have: bool = not GameState.horse.is_empty() if horse else str(GameState.pet.get("k", "")) == k
		_texts(h, kd["name"], ("Tekan tombol kuda di layar untuk memanggilnya." if horse else "Suka %s." % ("ikan" if str(k).begins_with("kucing") else "telur dan roti")) if not have else "Sudah jadi keluargamu.")
		var b := UIKit.button("%dg" % cost, UIKit.GREEN, func():
			if not GameState.spend_money(cost):
				return
			if horse:
				GameState.horse = {"n": kd["nick"]}
				GameState.flags["punya_kuda"] = true
				Suara.sfx("kuda")
			else:
				GameState.pet = {"k": k, "n": kd["nick"], "love": 1}
				GameState.flags["punya_piaraan"] = true
				Suara.sfx("kucing" if str(k).begins_with("kucing") else "anjing")
			GameState.check_quests()
			close_panel()
			toast("%s ikut pulang bersamamu!" % kd["nick"], Color(1, 0.88, 0.6)), Vector2(104, 56), 18)
		b.disabled = have or GameState.money < cost or (not horse and not GameState.pet.is_empty())
		h.add_child(b)

func _build_pet() -> void:
	if GameState.pet.is_empty():
		_p_body.add_child(UIKit.wrap("Kamu belum punya piaraan. Tanya Yanto.", 20))
		return
	var h := _card(_p_body)
	h.add_child(UIKit.icon("hw_" + str(GameState.pet["k"]), 170))
	var v := _texts(h, str(GameState.pet["n"]), Critter.KINDS[GameState.pet["k"]]["name"])
	var hc := Control.new()
	hc.custom_minimum_size = Vector2(240, 36)
	var n := int(GameState.pet.get("love", 0))
	hc.draw.connect(func():
		for i in 10:
			UIKit.glyph(hc, "heart", Vector2(12 + i * 22, 18), 10, Color(0.92, 0.36, 0.42) if i < n else Color(0.8, 0.7, 0.58)))
	v.add_child(hc)
	v.add_child(UIKit.wrap("Makin sayang, makin sering ia membawakan sesuatu di pagi hari.", 16))
	var cat: bool = str(GameState.pet["k"]).begins_with("kucing")
	var foods: Array = Content.FISH.keys() if cat else ["telur", "roti", "susu", "keju"]
	var food := ""
	for f in foods:
		if GameState.has_item(f) and (food == "" or Content.sell_price(f) < Content.sell_price(food)):
			food = f
	var fed := GameState.daily.has("pet_makan")
	var b := UIKit.button("Sudah kenyang" if fed else ("Beri %s" % Content.item_name(food) if food != "" else ("Butuh ikan" if cat else "Butuh telur, roti, atau susu")), UIKit.GREEN, func():
		if GameState.remove_item(food, 1):
			GameState.daily["pet_makan"] = true
			GameState.pet["love"] = mini(10, int(GameState.pet.get("love", 0)) + 2)
			Suara.sfx("kucing" if cat else "anjing")
			if world.pet_node:
				world.pet_node.pet()
		_open("pet"), Vector2(260, 56), 18)
	b.disabled = fed or food == ""
	v.add_child(b)
	for row in [["Nama piaraan", GameState.pet]] + ([["Nama kuda", GameState.horse]] if not GameState.horse.is_empty() else []):
		var r := _card(_p_body)
		var lb := UIKit.label(row[0], 19, UIKit.INK, 600)
		lb.custom_minimum_size = Vector2(170, 0)
		r.add_child(lb)
		var ed := LineEdit.new()
		ed.text = str(row[1]["n"])
		ed.max_length = 14
		ed.custom_minimum_size = Vector2(320, 54)
		r.add_child(ed)
		var save := func(_t = ""):
			var nm := ed.text.strip_edges()
			if nm != "":
				row[1]["n"] = nm
				toast("Halo, %s!" % nm, Color(1, 0.9, 0.7))
			ed.release_focus()
			_open("pet")
		ed.text_submitted.connect(save)
		r.add_child(UIKit.button("Simpan", UIKit.BLUE, save, Vector2(120, 54), 18))

func _build_furni() -> void:
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 10)
	_p_body.add_child(g)
	for id in Furni.LIST:
		var fd: Dictionary = Furni.LIST[id]
		var cost := int(fd["price"])
		if cost <= 0 or (id == "fr_tirai" and not GameState.quests_done.has("i07")):
			continue
		var h := _card(g)
		h.add_child(UIKit.icon(id, 74))
		_texts(h, str(fd["name"]) + ("  (%d)" % GameState.count_item(id) if GameState.has_item(id) else ""), str(fd["desc"]))
		var b := UIKit.button("%dg" % cost, UIKit.GREEN, func():
			if GameState.spend_money(cost):
				Suara.sfx("koin", -4.0, 0.03, 0.85)
				GameState.add_item(id, 1)
			_open("furni"), Vector2(100, 56), 18)
		b.disabled = GameState.money < cost
		h.add_child(b)

func _build_decor() -> void:
	_p_body.add_child(UIKit.wrap("Terpasang %d perabot. Tiap perabot menambah 1 energi pagi, paling banyak 20." % GameState.furni.size(), 18))
	for s in [["Dinding", Furni.WALLS, "wall_style"], ["Lantai", Furni.FLOORS, "floor_style"]]:
		var hb := _card(_p_body)
		var lb := UIKit.label(s[0], 20, UIKit.INK, 600)
		lb.custom_minimum_size = Vector2(110, 0)
		hb.add_child(lb)
		for i in (s[1] as Array).size():
			var c: Color = s[1][i][0]
			var on: bool = GameState.get(s[2]) == i
			var b := UIKit.button(s[1][i][1], c.darkened(0.12), func():
				if GameState.get(s[2]) != i and GameState.spend_money(150):
					GameState.set(s[2], i)
					GameState.flags["ganti_cat"] = true
					world.rooms["rumah"].rebuild()
					world._send_furni()
				_open("decor"), Vector2(118, 54), 17)
			if on:
				var sb := (b.get_theme_stylebox("normal") as StyleBoxFlat).duplicate() as StyleBoxFlat
				sb.set_border_width_all(4)
				sb.border_color = UIKit.INK
				for st in ["normal", "hover"]:
					b.add_theme_stylebox_override(st, sb)
			hb.add_child(b)
	_p_body.add_child(UIKit.label("Ganti warna 150g. Perabot baru dibuat oleh Bima.", 16, UIKit.INK_SOFT))
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 10)
	_p_body.add_child(g)
	for id in Furni.LIST:
		if not GameState.has_item(id):
			continue
		var h := _card(g)
		h.add_child(UIKit.icon(id, 66))
		_texts(h, "%s x%d" % [Furni.LIST[id]["name"], GameState.count_item(id)], "")
		h.add_child(UIKit.button("Taruh", UIKit.GREEN, func():
			close_panel()
			world.start_piece(id), Vector2(92, 54), 18))
	if g.get_child_count() == 0:
		_p_body.add_child(UIKit.wrap("Belum ada perabot di tas. Bicara dengan Bima untuk melihat buatannya.", 19))

func _build_sell() -> void:
	var ids: Array = []
	var total := 0
	for id in GameState.inventory:
		if Content.sellable(str(id)):
			ids.append(str(id))
			if Content.CROPS.has(str(id)) or Content.FISH.has(str(id)):
				total += Content.sell_price(str(id)) * GameState.count_item(str(id))
	if ids.is_empty():
		_p_body.add_child(UIKit.wrap("Belum ada yang bisa dijual. Panen, petik, atau tangkap sesuatu dulu.", 20))
		return
	if total > 0:
		_p_body.add_child(UIKit.button("Jual semua hasil kebun & ikan  (+%dg)" % total, UIKit.GOLD.darkened(0.12), func():
			for id in ids:
				if Content.CROPS.has(id) or Content.FISH.has(id):
					_sell(id, GameState.count_item(id))
			_open("sell"), Vector2(500, 56), 19))
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 10)
	_p_body.add_child(g)
	for id in ids:
		var n := GameState.count_item(id)
		var h := _card(g)
		h.add_child(UIKit.icon(id, 58))
		_texts(h, "%s x%d" % [Content.item_name(id), n], "%dg per buah" % Content.sell_price(id))
		for q in ([1, n] if n > 1 else [1]):
			h.add_child(UIKit.button("%s\n+%dg" % ["Satu" if q == 1 else "Semua", q * Content.sell_price(id)], UIKit.GREEN, func():
				_sell(id, q)
				_open("sell"), Vector2(92, 58), 16))

func _sell(id: String, n: int) -> void:
	if n <= 0 or not GameState.remove_item(id, n):
		return
	GameState.add_money(Content.sell_price(id) * n)
	Suara.sfx("koin", -3.0)
	GameState.bump("ship:" + id, n)
	GameState.bump("ship_total", n)

func _build_journal() -> void:
	var groups := {}
	for qid in GameState.quests_active:
		var q := Story.def(str(qid))
		if q.is_empty():
			continue
		var ch := int(q["ch"])
		if not groups.has(ch):
			groups[ch] = []
		groups[ch].append(q)
	var order: Array = groups.keys()
	order.sort_custom(func(a, b): return (a if a > 0 else 50) < (b if b > 0 else 50))
	var total := Story.ids().size()
	_p_body.add_child(UIKit.label("Selesai %d dari %d misi  ·  Halaman harian %d/7" % [GameState.quests_done.size(), total, GameState.pages()], 18, UIKit.INK_SOFT))
	var cur := GameState.current_quest()
	for ch in order:
		_p_body.add_child(UIKit.label(("Bab %d: " % ch if ch >= 1 and ch <= 10 else "") + Story.CHAPTERS[ch][0], 23, UIKit.WOOD, 700))
		for q in groups[ch]:
			var qid := str(q["id"])
			var h := _card(_p_body, Color(1, 0.93, 0.68, 0.95) if qid == cur else Color(1, 1, 1, 0.55))
			h.add_child(UIKit.icon("npc_" + str(q["giver"]), 62))
			var p := GameState.quest_progress(q)
			var v := _texts(h, str(q["title"]) + ("  ·  %d/%d" % [mini(int(p[0]), int(p[1])), int(p[1])] if int(p[1]) > 1 else ""), str(q["desc"]))
			if str(q["type"]) == "deliver":
				_needs(v, q["target"])
			var b := UIKit.button("Diikuti" if qid == cur else "Ikuti", UIKit.GOLD.darkened(0.12) if qid == cur else UIKit.GREEN, func():
				GameState.tracked = qid
				GameState.quests_changed.emit()
				_open("journal"), Vector2(110, 54), 18)
			h.add_child(b)
	_p_body.add_child(UIKit.label("Kalender", 23, UIKit.WOOD, 700))
	for f in Content.FESTIVALS:
		_p_body.add_child(UIKit.label("%s: %s hari %d" % [f["name"], "tiap musim," if int(f["season"]) < 0 else Content.SEASONS[int(f["season"])], f["day"]], 17, UIKit.INK_SOFT))

func _build_orders() -> void:
	_p_body.add_child(UIKit.wrap("Tiga permintaan baru setiap pagi. Bayarannya lebih tinggi daripada Kotak Panen.", 18))
	for o in GameState.daily_orders():
		var done: bool = GameState.daily.has("order_%d" % int(o["i"]))
		var h := _card(_p_body)
		h.add_child(UIKit.icon("npc_" + str(o["npc"]), 84))
		var v := _texts(h, "%s butuh %s" % [Content.NPCS[o["npc"]]["name"], Content.item_name(str(o["item"]))], "Bayaran %dg dan rasa terima kasih." % int(o["rm"]))
		if not done:
			_needs(v, {o["item"]: o["n"]})
		var i := int(o["i"])
		var b := UIKit.button("Selesai" if done else "Serahkan", UIKit.GREEN, func():
			GameState.fill_order(i)
			_open("orders"), Vector2(130, 58))
		b.disabled = done or not GameState.has_item(str(o["item"]), int(o["n"]))
		h.add_child(b)

func _build_bundles() -> void:
	_p_body.add_child(UIKit.wrap("Persembahan warga untuk menghidupkan desa. Barangnya boleh dikumpulkan sepanjang tahun.", 18))
	for b in Content.BUNDLES:
		var bid := str(b["id"])
		var done := bool(GameState.bundles.get(bid, false))
		var h := _card(_p_body, Color(0.8, 0.93, 0.72, 0.8) if done else Color(1, 1, 1, 0.55))
		var v := _texts(h, str(b["name"]), "Sudah lengkap. Terima kasih!" if done else "Hadiah %dg" % int(b["rm"]))
		if not done:
			_needs(v, b["items"])
			if bid == "b_sunga":
				h.add_child(UIKit.label("Di kuil", 17, UIKit.INK_SOFT))
			else:
				var bt := UIKit.button("Serahkan", UIKit.GREEN, func():
					GameState.deliver_bundle(bid)
					_open("bundles"), Vector2(130, 58))
				bt.disabled = not GameState.can_deliver_bundle(bid)
				h.add_child(bt)

func _build_map() -> void:
	if _map_img == null:
		_map_img = _render_map()
	var c := Control.new()
	c.custom_minimum_size = Vector2(940, 520)
	c.mouse_filter = Control.MOUSE_FILTER_PASS
	c.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_p_body.add_child(c)
	var qp = world.quest_target()
	c.draw.connect(func():
		var r := Rect2(210, 0, 520, 520)
		c.draw_style_box(UIKit.box(UIKit.WOOD, 14), r.grow(5))
		c.draw_texture_rect(_map_img, r, false)
		var to := func(x: float, z: float) -> Vector2: return r.position + Vector2(x - Terrain.X0, z - Terrain.Z0) / Terrain.SPAN * r.size
		var f := UIKit.font(600)
		for id in Content.PLACES:
			var p: Array = Content.PLACES[id]
			if id == "tambang_dalam" and not GameState.wflags.has("tambang_dalam"):
				continue
			var m: Vector2 = to.call(p[1], p[2])
			c.draw_circle(m, 5, UIKit.WOOD)
			c.draw_circle(m, 3, UIKit.PAPER)
			c.draw_string_outline(f, m + Vector2(-80, -8), p[0], HORIZONTAL_ALIGNMENT_CENTER, 160, 14, 5, UIKit.PAPER)
			c.draw_string(f, m + Vector2(-80, -8), p[0], HORIZONTAL_ALIGNMENT_CENTER, 160, 14, UIKit.INK)
		for id in world.npcs:
			var n: Node3D = world.npcs[id]
			if n.visible and GameState.flags.has("talk_" + str(id)):
				var t := IconAtlas.tex("npc_" + str(id))
				if t:
					c.draw_texture_rect(t, Rect2(to.call(n.global_position.x, n.global_position.z) - Vector2(13, 13), Vector2(26, 26)), false)
		if qp != null:
			UIKit.glyph(c, "star", to.call(qp.x, qp.z), 13, Color(0.4, 0.2, 0.05))
			UIKit.glyph(c, "star", to.call(qp.x, qp.z), 10, UIKit.GOLD)
		var lp: Node3D = world.local_player()
		var me: Vector2 = to.call(lp.global_position.x, lp.global_position.z)
		var fc: Vector3 = lp.facing()
		var d := Vector2(fc.x, fc.z)
		c.draw_circle(me, 9, Color.WHITE)
		c.draw_colored_polygon(PackedVector2Array([me + d * 10, me + d.orthogonal() * 7 - d * 6, me - d.orthogonal() * 7 - d * 6]), UIKit.RED)
		c.draw_string(f, Vector2(0, 30), "Kamu", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, UIKit.RED)
		c.draw_string(f, Vector2(0, 58), "Bintang: tujuan misi", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.7, 0.48, 0.08))
		c.draw_string(f, Vector2(0, 86), "Wajah: warga", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, UIKit.INK_SOFT))

func _render_map() -> ImageTexture:
	var n := 220
	var img := Image.create(n, n, false, Image.FORMAT_RGB8)
	var t: Terrain = world.terrain
	for z in n:
		for x in n:
			var wx := Terrain.X0 + (x + 0.5) * Terrain.SPAN / n
			var wz := Terrain.Z0 + (z + 0.5) * Terrain.SPAN / n
			var h := t.ground_y(wx, wz)
			var c := Color(0.62, 0.78, 0.45)
			if h < Terrain.WATER_Y:
				c = Color(0.42, 0.72, 0.85).darkened(clampf((-h - 1.0) * 0.07, 0.0, 0.25))
			elif t.road_dist(Vector2(wx, wz)) < 0.6:
				c = Color(0.88, 0.76, 0.54)
			elif (wz > 96.0 and Vector2(wx, wz).distance_to(Terrain.ISLE) > Terrain.ISLE_R - 6.0) or h < -0.5:
				c = Color(0.95, 0.87, 0.66)
			else:
				c = c.lerp(Color(0.45, 0.65, 0.38), smoothstep(-62.0, -78.0, wx)).lerp(Color(0.34, 0.55, 0.38), smoothstep(-98.0, -122.0, wx + sin(wz * 0.12) * 6.0))
			if h > 2.5:
				c = c.lerp(Color(0.66, 0.6, 0.52), clampf((h - 2.5) / 7.0, 0.0, 1.0))
			c = c.lightened(clampf((h - t.ground_y(wx + 1.5, wz + 1.5)) * -0.12, -0.12, 0.12)) if h > -1.0 else c
			img.set_pixel(x, z, c)
	return ImageTexture.create_from_image(img)

func _build_pause() -> void:
	if MultiplayerManager.is_online():
		var names := []
		for id in MultiplayerManager.players:
			names.append(str(MultiplayerManager.players[id]["name"]))
		_p_body.add_child(UIKit.wrap("Pemain: " + ", ".join(names), 19))
	for e in [["Lanjut bermain", UIKit.GREEN, close_panel],
		["Simpan game", UIKit.BLUE, func():
			if MultiplayerManager.mode == "offline":
				toast("Tersimpan!" if GameState.save_game() else "Gagal menyimpan. Cek ruang penyimpanan HP.", Color(0.75, 1, 0.7))
			else:
				toast("Di mode bareng, game tidak disimpan.", Color(1, 0.8, 0.6))],
		["Kembali ke menu utama", UIKit.WOOD, _quit_to_menu],
		["Keluar", UIKit.RED, func():
			if MultiplayerManager.mode == "offline":
				GameState.save_game()
			get_tree().quit()]]:
		var b := UIKit.button(e[0], e[1], e[2], Vector2(460, 64), 22)
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_p_body.add_child(b)

func _quit_to_menu() -> void:
	close_panel()
	if MultiplayerManager.mode == "offline":
		GameState.save_game()
		world.get_parent().show_menu("Game disimpan.")
	else:
		MultiplayerManager.leave()

func _build_settings() -> void:
	build_settings(_p_body, func():
		touch.layout()
		world.apply_quality()
		_open("settings"))

static func build_settings(body: VBoxContainer, changed: Callable) -> void:
	for s in [["quality", "Grafis", "Turunkan kalau HP terasa panas atau patah-patah.", [[0, "Hemat"], [1, "Seimbang"], [2, "Indah"]]],
		["shadow", "Bayangan", "Halus belum tentu jalan di semua HP. Kalau game tertutup sendiri, setelan ini kembali ke Ringan." if Boot.mobile() else "", [[false, "Ringan"], [true, "Halus"]]],
		["musik", "Musik", "", [[0.0, "Mati"], [0.35, "Pelan"], [0.7, "Sedang"], [1.0, "Keras"]]],
		["efek", "Efek suara", "", [[0.0, "Mati"], [0.4, "Pelan"], [0.8, "Sedang"], [1.0, "Keras"]]],
		["sens", "Kecepatan kamera", "", [[0.6, "Pelan"], [1.0, "Sedang"], [1.5, "Cepat"], [2.1, "Kilat"]]],
		["ui", "Ukuran tombol", "", [[0.85, "Kecil"], [1.0, "Sedang"], [1.2, "Besar"]]],
		["lefty", "Letak joystick", "", [[false, "Kiri"], [true, "Kanan"]]],
		["follow", "Kamera ikut berbelok", "", [[true, "Ya"], [false, "Tidak"]]],
		["shake", "Getaran kamera", "", [[true, "Ya"], [false, "Tidak"]]],
		["hour", "Panjang hari", "", [[26.0, "7 menit"], [38.0, "11 menit"], [54.0, "16 menit"]]]]:
		var pc := PanelContainer.new()
		pc.add_theme_stylebox_override("panel", UIKit.box(Color(1, 1, 1, 0.55), 14, Color(0, 0, 0, 0), 0, 9))
		pc.mouse_filter = Control.MOUSE_FILTER_PASS
		body.add_child(pc)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		pc.add_child(h)
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(v)
		v.add_child(UIKit.label(s[1], 20, UIKit.INK, 600))
		if s[2] != "":
			v.add_child(UIKit.wrap(s[2], 15))
		var key := str(s[0])
		var cur = GameState.hour_seconds if key == "hour" else GameState.settings[key]
		for o in s[3]:
			var val = o[0]
			var on: bool = is_equal_approx(float(cur), float(val)) if not (val is bool) else bool(cur) == val
			h.add_child(UIKit.button(o[1], UIKit.GREEN if on else UIKit.INK_SOFT, func():
				if key == "hour":
					GameState.hour_seconds = val
				else:
					GameState.settings[key] = val
				GameState.save_settings()
				Suara.apply()
				if key == "shadow":
					Boot.fails.erase("bayangan")
					if val:
						Boot.begin("bayangan")
						body.get_tree().create_timer(4.0).timeout.connect(Boot.done)
				changed.call(), Vector2(108, 52), 17))

# ===========================================================================
# Chat
# ===========================================================================
func _build_chat() -> void:
	_chat_box = VBoxContainer.new()
	_chat_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIUtil.place(_chat_box, Control.PRESET_TOP_LEFT, Vector2(20, 142), Vector2(380, 0))
	add_child(_chat_box)
	_chat_in = LineEdit.new()
	_chat_in.placeholder_text = "Tulis pesan..."
	_chat_in.visible = false
	UIUtil.place(_chat_in, Control.PRESET_CENTER_TOP, Vector2(0, 150), Vector2(620, 58))
	add_child(_chat_in)
	_chat_in.text_submitted.connect(func(t):
		MultiplayerManager.send_chat(t)
		_chat_in.text = ""
		_chat_in.visible = false
		_chat_in.release_focus()
		_sync_block())
	_chat_in.focus_exited.connect(func():
		_chat_in.visible = false
		_sync_block())

func _show_chat() -> void:
	if MultiplayerManager.is_online():
		_chat_in.visible = true
		_chat_in.grab_focus()
		_sync_block()

func _on_chat(from_name: String, text: String) -> void:
	var l := UIKit.wrap("%s: %s" % [from_name, text], 17, Color(1, 1, 1))
	l.add_theme_constant_override("outline_size", 8)
	l.add_theme_color_override("font_outline_color", Color(0.2, 0.13, 0.08, 0.9))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chat_box.add_child(l)
	if _chat_box.get_child_count() > 5:
		var o := _chat_box.get_child(0)
		_chat_box.remove_child(o)
		o.queue_free()
	var tw := l.create_tween()
	tw.tween_interval(9.0)
	tw.tween_property(l, "modulate:a", 0.0, 1.0)
	tw.tween_callback(l.queue_free)
