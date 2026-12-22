class_name MainMenu
extends Control
## Menu utama: Main Baru, Lanjutkan, Multiplayer (host/join kode), Akun, Pengaturan, Kredit.

var main: Node = null
var status_lbl: Label
var code_lbl: Label
var players_lbl: Label
var acc_status: Label
var panel: PanelContainer
var panel_title: Label
var panel_body: VBoxContainer
var menu_box: VBoxContainer
var account_btn: Button

func _ready() -> void:
	main = get_parent()
	UIUtil.fill(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = UIKit.theme()
	if get_parent().backdrop == null and DisplayServer.get_name() != "headless":
		var bg := TextureRect.new()
		bg.texture = preload("res://assets/gambar/beranda.jpg")
		bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UIUtil.fill(bg)
		add_child(bg)

	var title_box := VBoxContainer.new()
	UIUtil.place(title_box, Control.PRESET_TOP_LEFT, Vector2(70, 34), Vector2(520, 0))
	title_box.add_theme_constant_override("separation", -8)
	title_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(title_box)
	var title := UIKit.label("Panen Abadi", 76, UIKit.PAPER, 700)
	title.add_theme_color_override("font_outline_color", Color(0.42, 0.25, 0.12))
	title.add_theme_constant_override("outline_size", 22)
	title_box.add_child(title)
	var sub := UIKit.label("Pulang ke Desa Sungai Emas", 25, UIKit.PAPER, 600)
	sub.add_theme_color_override("font_outline_color", Color(0.42, 0.25, 0.12))
	sub.add_theme_constant_override("outline_size", 12)
	title_box.add_child(sub)

	menu_box = VBoxContainer.new()
	UIUtil.place(menu_box, Control.PRESET_TOP_LEFT, Vector2(74, 190), Vector2(360, 0))
	menu_box.add_theme_constant_override("separation", 10)
	add_child(menu_box)

	if GameState.has_save():
		_menu_btn("Lanjutkan", _continue_game, UIKit.GREEN)
	_menu_btn("Main Baru", _open_new_game, UIKit.GREEN if not GameState.has_save() else UIKit.WOOD)
	_menu_btn("Main Bareng", _open_multiplayer, UIKit.BLUE)
	account_btn = _menu_btn("Akun: Tamu", _open_account, UIKit.WOOD)
	_menu_btn("Setelan", _open_settings, UIKit.WOOD)
	_menu_btn("Kredit", _open_credits, UIKit.WOOD)
	_menu_btn("Keluar", func(): get_tree().quit(), UIKit.RED)

	panel = PanelContainer.new()
	UIUtil.place(panel, Control.PRESET_CENTER, Vector2.ZERO, Vector2(900, 560))
	panel.visible = false
	panel.add_theme_stylebox_override("panel", UIKit.box(UIKit.PAPER, 24, UIKit.WOOD, 6, 20))
	add_child(panel)

	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 12)
	panel.add_child(pv)
	var prow := HBoxContainer.new()
	pv.add_child(prow)
	panel_title = UIKit.label("", 28, UIKit.INK, 700)
	panel_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prow.add_child(panel_title)
	prow.add_child(UIKit.button("Tutup", UIKit.RED, close_panel, Vector2(120, 54), 19))
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	pv.add_child(sc)
	panel_body = VBoxContainer.new()
	panel_body.add_theme_constant_override("separation", 10)
	panel_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(panel_body)

	status_lbl = UIKit.label("", 19, UIKit.PAPER, 600)
	status_lbl.add_theme_constant_override("outline_size", 10)
	status_lbl.add_theme_color_override("font_outline_color", Color(0.3, 0.18, 0.1))
	UIUtil.place(status_lbl, Control.PRESET_CENTER_BOTTOM, Vector2(0, -20), Vector2(900, 0))
	status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(status_lbl)

	MultiplayerManager.status_changed.connect(set_status)
	MultiplayerManager.code_ready.connect(_on_code)
	MultiplayerManager.kicked.connect(func(r): set_status("" + r))
	MultiplayerManager.players_changed.connect(_refresh_players)
	_update_account_btn()
	if MultiplayerManager.is_online():
		_open_multiplayer()

func _label(text: String, size: int, _color: Color) -> Label:
	var l := UIKit.label(text, maxi(size, 17), UIKit.INK if size > 17 else UIKit.INK_SOFT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l

func _menu_btn(text: String, cb: Callable, col: Color) -> Button:
	var b := UIKit.button(text, col, cb, Vector2(360, 58), 22)
	menu_box.add_child(b)
	return b

func set_status(text: String) -> void:
	status_lbl.text = text

func open_panel(title: String) -> void:
	close_panel()
	panel.visible = true
	panel_title.text = title
	for c in panel_body.get_children():
		c.queue_free()

func close_panel() -> void:
	panel.visible = false

func _field(parent: Node, placeholder: String, secret: bool = false) -> LineEdit:
	var e := LineEdit.new()
	e.placeholder_text = placeholder
	e.custom_minimum_size = Vector2(400, 52)
	e.secret = secret
	parent.add_child(e)
	return e

# ---------------------------------------------------------------------------
# Main Baru
# ---------------------------------------------------------------------------
func _open_new_game() -> void:
	open_panel("Main Baru")
	panel_body.add_child(_label("Siapa namamu?", 20, UIKit.INK))
	var name_e := _field(panel_body, "Petani")
	name_e.max_length = 14
	name_e.text = GameState.player_name if GameState.player_name != "Petani" else MultiplayerManager.current_account
	if GameState.has_save():
		var w := _label("Perhatian: simpanan lama akan tertimpa saat kamu tidur pertama kali di permainan baru.", 18, UIKit.INK)
		w.add_theme_color_override("font_color", UIKit.RED.darkened(0.1))
		panel_body.add_child(w)
	panel_body.add_child(UIKit.button("Mulai", UIKit.GREEN, func():
		var n := name_e.text.strip_edges()
		main.start_single(n if n != "" else "Petani"), Vector2(400, 62), 23))

func _continue_game() -> void:
	if not GameState.has_save():
		set_status("Belum ada save. Mulai Main Baru dulu.")
		return
	if GameState.load_game():
		main.enter_world_existing()
	else:
		set_status("Save gagal dimuat.")

# ---------------------------------------------------------------------------
# Multiplayer
# ---------------------------------------------------------------------------
func _open_multiplayer() -> void:
	open_panel("Main Bareng")
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 20)
	panel_body.add_child(tabs)

	# --- HOST ---
	var host_col := VBoxContainer.new()
	host_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host_col.add_theme_constant_override("separation", 8)
	tabs.add_child(host_col)
	host_col.add_child(_label("HOST (buat room)", 19, Color(1, 0.9, 0.6)))
	var pw := _field(host_col, "Password room (opsional)")
	host_col.add_child(_label("Buka port otomatis via UPnP + kode IP publik.", 14, Color(0.75, 0.85, 0.75)))
	var host_btn := Button.new()
	host_btn.text = "Buat Room"
	host_btn.custom_minimum_size = Vector2(300, 54)
	host_btn.pressed.connect(func(): main.start_host(pw.text.strip_edges()))
	host_col.add_child(host_btn)
	code_lbl = _label("Kode room: —", 24, Color(0.6, 1, 0.7))
	code_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host_col.add_child(code_lbl)
	players_lbl = _label("Pemain: -", 16, Color(0.85, 0.9, 1))
	host_col.add_child(players_lbl)
	var stop := Button.new()
	stop.text = "Tutup Room"
	stop.custom_minimum_size = Vector2(300, 46)
	stop.pressed.connect(func():
		MultiplayerManager.leave()
		code_lbl.text = "Kode room: —")
	host_col.add_child(stop)

	# --- JOIN ---
	var join_col := VBoxContainer.new()
	join_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	join_col.add_theme_constant_override("separation", 8)
	tabs.add_child(join_col)
	join_col.add_child(_label("JOIN (kode dari host)", 19, Color(0.6, 0.85, 1)))
	var code_e := _field(join_col, "Kode room 12 karakter, mis. ABCD-EFGH-JK")
	var pw2 := _field(join_col, "Password room (kalau ada)", true)
	var join_btn := Button.new()
	join_btn.text = "Gabung dengan Kode"
	join_btn.custom_minimum_size = Vector2(300, 54)
	join_btn.pressed.connect(func():
		var err := MultiplayerManager.join_code(code_e.text, pw2.text)
		if err != "":
			set_status("" + err))
	join_col.add_child(join_btn)
	join_col.add_child(_label("— atau —", 14, Color(0.7, 0.75, 0.7)))
	var addr_e := _field(join_col, "IP langsung, mis. 1.2.3.4:7777")
	var join2 := Button.new()
	join2.text = "Gabung IP:Port"
	join2.custom_minimum_size = Vector2(300, 46)
	join2.pressed.connect(func():
		var parts := addr_e.text.split(":")
		if parts.size() == 2:
			var err := MultiplayerManager.join_address(parts[0].strip_edges(), int(parts[1]), pw2.text)
			if err != "":
				set_status("" + err)
		else:
			set_status("Format IP:port salah."))
	join_col.add_child(join2)

	var help := _label("Cara main bareng: host buat room → kirim kode ke teman → teman gabung. Satu dunia, misi masing-masing, kebun bareng. Bisa lewat internet (UPnP) atau satu WiFi (LAN).", 14, Color(0.8, 0.85, 0.8))
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help.custom_minimum_size = Vector2(600, 0)
	panel_body.add_child(help)
	_refresh_players()

func _on_code(code: String, ip_port: String) -> void:
	if code_lbl:
		code_lbl.text = "Kode room:\n%s" % code
	set_status("Bagikan kode ini ke temanmu: %s  (%s)" % [code, ip_port])

func _refresh_players() -> void:
	if players_lbl == null or not is_instance_valid(players_lbl):
		return
	var names := []
	for id in MultiplayerManager.players:
		names.append(str(MultiplayerManager.players[id]["name"]))
	players_lbl.text = "Pemain (%d): %s" % [MultiplayerManager.players.size(), ", ".join(names) if not names.is_empty() else "-"]

# ---------------------------------------------------------------------------
# Akun
# ---------------------------------------------------------------------------
func _open_account() -> void:
	open_panel("Akun Multiplayer")
	panel_body.add_child(_label("Akun & password disimpan di perangkat ini (hash SHA-256).", 15, Color(0.8, 0.85, 0.8)))
	panel_body.add_child(_label("Nama akun dipakai sebagai identitasmu saat multiplayer.", 15, Color(0.8, 0.85, 0.8)))
	var user := _field(panel_body, "Nama akun (3-16 karakter)")
	if MultiplayerManager.current_account != "":
		user.text = MultiplayerManager.current_account
	var pass_e := _field(panel_body, "Password (min 4 karakter)", true)
	acc_status = _label("Status: " + ("login sebagai " + MultiplayerManager.current_account if MultiplayerManager.current_account != "" else "belum login"), 16, Color(1, 0.9, 0.6))
	panel_body.add_child(acc_status)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	panel_body.add_child(row)
	var reg := Button.new()
	reg.text = "Daftar"
	reg.custom_minimum_size = Vector2(190, 52)
	reg.pressed.connect(func():
		var err := MultiplayerManager.register_account(user.text, pass_e.text)
		acc_status.text = "Berhasil daftar & login!" if err == "" else "" + err
		_update_account_btn())
	row.add_child(reg)
	var login := Button.new()
	login.text = "Masuk"
	login.custom_minimum_size = Vector2(190, 52)
	login.pressed.connect(func():
		var err := MultiplayerManager.login_account(user.text, pass_e.text)
		acc_status.text = "Login berhasil!" if err == "" else "" + err
		_update_account_btn())
	row.add_child(login)
	var out := Button.new()
	out.text = "Keluar"
	out.custom_minimum_size = Vector2(150, 52)
	out.pressed.connect(func():
		MultiplayerManager.logout()
		acc_status.text = "Status: logout"
		_update_account_btn())
	row.add_child(out)

func _update_account_btn() -> void:
	if account_btn:
		var n := MultiplayerManager.current_account
		account_btn.text = "Akun: " + (n if n != "" else "Tamu")

# ---------------------------------------------------------------------------
# Pengaturan & kredit
# ---------------------------------------------------------------------------
func _open_settings() -> void:
	open_panel("Setelan")
	GameUI.build_settings(panel_body, _open_settings)

func _open_credits() -> void:
	open_panel("Kredit")
	panel_body.add_child(_label("Panen Abadi v2.0", 24, UIKit.INK))
	panel_body.add_child(_label("Terinspirasi Harvest Moon dan Stardew Valley. Semua model, animasi, dan cerita dibuat khusus untuk game ini.", 18, UIKit.INK))
	panel_body.add_child(_label("Dibuat dengan Godot Engine 4.3. Huruf: Fredoka (SIL Open Font License).", 18, UIKit.INK))
	panel_body.add_child(_label("Terima kasih sudah pulang ke Sungai Emas.", 18, UIKit.INK))
