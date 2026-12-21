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
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var th := Theme.new()
	th.default_font_size = 18
	theme = th

	var bg := ColorRect.new()
	bg.color = Color(0.07, 0.12, 0.09)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	# dekorasi sederhana
	var deco := ColorRect.new()
	deco.color = Color(0.1, 0.2, 0.13, 0.6)
	deco.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	deco.anchor_top = 0.72
	deco.offset_top = 0
	add_child(deco)

	var title_box := VBoxContainer.new()
	title_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	title_box.position = Vector2(-400, 60)
	title_box.custom_minimum_size = Vector2(800, 0)
	title_box.add_theme_constant_override("separation", 6)
	add_child(title_box)

	var title := Label.new()
	title.text = "PANEN ABADI"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 72)
	title.add_theme_color_override("font_color", Color(0.55, 0.85, 0.45))
	title.add_theme_color_override("font_outline_color", Color(0.05, 0.1, 0.05))
	title.add_theme_constant_override("outline_size", 8)
	title_box.add_child(title)

	var sub := Label.new()
	sub.text = "Kehidupan desa, kebun, cinta & petualangan — terinspirasi Harvest Moon & Stardew Valley"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 18)
	sub.add_theme_color_override("font_color", Color(0.8, 0.88, 0.75))
	title_box.add_child(sub)

	menu_box = VBoxContainer.new()
	menu_box.set_anchors_preset(Control.PRESET_CENTER)
	menu_box.position = Vector2(-170, -40)
	menu_box.custom_minimum_size = Vector2(340, 0)
	menu_box.add_theme_constant_override("separation", 14)
	add_child(menu_box)

	_menu_btn("🌱 Main Baru", _open_new_game)
	_menu_btn("💾 Lanjutkan", _continue_game)
	_menu_btn("🌐 Multiplayer (Host / Join)", _open_multiplayer)
	account_btn = _menu_btn("👤 Akun: Tamu", _open_account)
	_menu_btn("⚙ Pengaturan", _open_settings)
	_menu_btn("📜 Kredit", _open_credits)
	_menu_btn("❌ Keluar", func(): get_tree().quit())

	panel = PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.position = Vector2(-330, -260)
	panel.custom_minimum_size = Vector2(660, 500)
	panel.visible = false
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.08, 0.12, 0.1, 0.97)
	st.border_color = Color(0.5, 0.7, 0.45)
	st.set_border_width_all(2)
	st.set_corner_radius_all(14)
	st.content_margin_left = 24
	st.content_margin_right = 24
	st.content_margin_top = 16
	st.content_margin_bottom = 16
	panel.add_theme_stylebox_override("panel", st)
	add_child(panel)

	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 12)
	panel.add_child(pv)
	var prow := HBoxContainer.new()
	pv.add_child(prow)
	panel_title = _label("Judul", 26, Color(1, 0.95, 0.7))
	panel_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prow.add_child(panel_title)
	var back := Button.new()
	back.text = "✕ Kembali"
	back.custom_minimum_size = Vector2(140, 46)
	back.pressed.connect(close_panel)
	prow.add_child(back)
	panel_body = VBoxContainer.new()
	panel_body.add_theme_constant_override("separation", 10)
	pv.add_child(panel_body)

	status_lbl = _label("", 16, Color(0.75, 0.9, 1))
	status_lbl.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	status_lbl.position = Vector2(-400, -70)
	status_lbl.custom_minimum_size = Vector2(800, 0)
	status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(status_lbl)

	MultiplayerManager.status_changed.connect(set_status)
	MultiplayerManager.code_ready.connect(_on_code)
	MultiplayerManager.kicked.connect(func(r): set_status("⚠ " + r))
	MultiplayerManager.players_changed.connect(_refresh_players)
	_update_account_btn()
	if MultiplayerManager.is_online():
		_open_multiplayer()

func _label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	l.add_theme_constant_override("outline_size", 3)
	return l

func _menu_btn(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(340, 60)
	b.focus_mode = Control.FOCUS_NONE
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.16, 0.26, 0.18)
	st.set_corner_radius_all(12)
	st.content_margin_left = 14
	b.add_theme_stylebox_override("normal", st)
	var st2 := st.duplicate() as StyleBoxFlat
	st2.bg_color = Color(0.23, 0.36, 0.26)
	b.add_theme_stylebox_override("hover", st2)
	b.add_theme_stylebox_override("pressed", st2)
	b.add_theme_font_size_override("font_size", 20)
	b.pressed.connect(cb)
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
	open_panel("🌱 Main Baru")
	panel_body.add_child(_label("Nama petani:", 18, Color(0.9, 0.95, 0.85)))
	var name_e := _field(panel_body, "Petani")
	name_e.text = GameState.player_name if GameState.player_name != "Petani" else MultiplayerManager.current_account
	panel_body.add_child(_label("Mulai dari nol: warisan kebun,100g, dan mimpi besar. Musim Semi menanti.", 15, Color(0.8, 0.85, 0.8)))
	var start := Button.new()
	start.text = "▶ Mulai Petualangan"
	start.custom_minimum_size = Vector2(400, 58)
	start.pressed.connect(func():
		GameState.player_name = name_e.text.strip_edges() if name_e.text.strip_edges() != "" else "Petani"
		main.start_single(GameState.player_name))
	panel_body.add_child(start)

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
	open_panel("🌐 Multiplayer — tanpa server sendiri!")
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 20)
	panel_body.add_child(tabs)

	# --- HOST ---
	var host_col := VBoxContainer.new()
	host_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host_col.add_theme_constant_override("separation", 8)
	tabs.add_child(host_col)
	host_col.add_child(_label("👑 HOST (buat room)", 19, Color(1, 0.9, 0.6)))
	var pw := _field(host_col, "Password room (opsional)")
	host_col.add_child(_label("Buka port otomatis via UPnP + kode IP publik.", 14, Color(0.75, 0.85, 0.75)))
	var host_btn := Button.new()
	host_btn.text = "▶ Buat Room"
	host_btn.custom_minimum_size = Vector2(300, 54)
	host_btn.pressed.connect(func(): main.start_host(pw.text.strip_edges()))
	host_col.add_child(host_btn)
	code_lbl = _label("Kode room: —", 24, Color(0.6, 1, 0.7))
	code_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host_col.add_child(code_lbl)
	players_lbl = _label("Pemain: -", 16, Color(0.85, 0.9, 1))
	host_col.add_child(players_lbl)
	var stop := Button.new()
	stop.text = "⏹ Tutup Room"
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
	join_col.add_child(_label("🚪 JOIN (kode dari host)", 19, Color(0.6, 0.85, 1)))
	var code_e := _field(join_col, "Kode room12 karakter, mis. ABCD-EFGH-JK")
	var pw2 := _field(join_col, "Password room (kalau ada)", true)
	var join_btn := Button.new()
	join_btn.text = "▶ Gabung dengan Kode"
	join_btn.custom_minimum_size = Vector2(300, 54)
	join_btn.pressed.connect(func():
		var err := MultiplayerManager.join_code(code_e.text, pw2.text)
		if err != "":
			set_status("⚠ " + err))
	join_col.add_child(join_btn)
	join_col.add_child(_label("— atau —", 14, Color(0.7, 0.75, 0.7)))
	var addr_e := _field(join_col, "IP langsung, mis.1.2.3.4:7777")
	var join2 := Button.new()
	join2.text = "▶ Gabung IP:Port"
	join2.custom_minimum_size = Vector2(300, 46)
	join2.pressed.connect(func():
		var parts := addr_e.text.split(":")
		if parts.size() == 2:
			var err := MultiplayerManager.join_address(parts[0].strip_edges(), int(parts[1]), pw2.text)
			if err != "":
				set_status("⚠ " + err)
		else:
			set_status("⚠ Format IP:port salah."))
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
	open_panel("👤 Akun Multiplayer")
	panel_body.add_child(_label("Akun & password disimpan di perangkat ini (hash SHA-256).", 15, Color(0.8, 0.85, 0.8)))
	panel_body.add_child(_label("Nama akun dipakai sebagai identitasmu saat multiplayer.", 15, Color(0.8, 0.85, 0.8)))
	var user := _field(panel_body, "Nama akun (3-16 karakter)")
	if MultiplayerManager.current_account != "":
		user.text = MultiplayerManager.current_account
	var pass_e := _field(panel_body, "Password (min4 karakter)", true)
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
		acc_status.text = "✅ Berhasil daftar & login!" if err == "" else "⚠ " + err
		_update_account_btn())
	row.add_child(reg)
	var login := Button.new()
	login.text = "Masuk"
	login.custom_minimum_size = Vector2(190, 52)
	login.pressed.connect(func():
		var err := MultiplayerManager.login_account(user.text, pass_e.text)
		acc_status.text = "✅ Login berhasil!" if err == "" else "⚠ " + err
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
		account_btn.text = "👤 Akun: " + (n if n != "" else "Tamu")

# ---------------------------------------------------------------------------
# Pengaturan & kredit
# ---------------------------------------------------------------------------
func _open_settings() -> void:
	open_panel("⚙ Pengaturan")
	panel_body.add_child(_label("Kecepatan waktu:", 18, Color(0.9, 0.95, 0.9)))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	panel_body.add_child(row)
	var b1 := Button.new()
	b1.text = "Normal (1x)"
	b1.custom_minimum_size = Vector2(190, 50)
	b1.pressed.connect(func():
		GameState.hour_seconds = 25.0
		set_status("Kecepatan waktu: normal (~7.5 menit/hari)."))
	row.add_child(b1)
	var b2 := Button.new()
	b2.text = "Cepat (2x)"
	b2.custom_minimum_size = Vector2(190, 50)
	b2.pressed.connect(func():
		GameState.hour_seconds = 12.5
		set_status("Kecepatan waktu:2x (~4 menit/hari)."))
	row.add_child(b2)
	panel_body.add_child(_label("Kontrol:", 18, Color(0.9, 0.95, 0.9)))
	panel_body.add_child(_label("• Sentuh: joystick kiri, tombol kanan, drag layar = kamera", 15, Color(0.85, 0.9, 0.85)))
	panel_body.add_child(_label("• Keyboard: WASD gerak, E gunakan, F kerja, Spasi lompat,", 15, Color(0.85, 0.9, 0.85)))
	panel_body.add_child(_label(" 1-9 hotbar, I inventaris, J jurnal, T chat, Esc menu.", 15, Color(0.85, 0.9, 0.85)))
	panel_body.add_child(_label("• Mouse: klik kanan + geser untuk kamera (desktop).", 15, Color(0.85, 0.9, 0.85)))

func _open_credits() -> void:
	open_panel("📜 Kredit")
	var txt := """PANEN ABADI — v1.0

Game kebun & kehidupan desa3D berlisensi bebas untuk proyekmu.
Terinspirasi Harvest Moon (Bokujō Monogatari) dan Stardew Valley.

Dibuat dengan Godot Engine4.3.
Sistem: musim, tanaman, pertemanan, pernikahan, festival,
bundle balai desa, tambang, multiplayer host/join kode.

Multiplayer: ENet P2P + UPnP + IP publik — tanpa server sendiri.
Akun: hash SHA-256 + salt, tersimpan lokal di perangkat.

Terima kasih sudah bermain. Selamat berkebun! 🌾"""
	var l := Label.new()
	l.text = txt
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(580, 0)
	l.add_theme_font_size_override("font_size", 17)
	l.add_theme_color_override("font_color", Color(0.9, 0.95, 0.9))
	panel_body.add_child(l)
