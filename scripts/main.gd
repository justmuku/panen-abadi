extends Node3D
## Bootstrap game: menu ↔ dunia, single player & multiplayer.

const WorldScript := preload("res://scripts/world/world.gd")
const MenuScript := preload("res://scripts/ui/main_menu.gd")

var world: Node = null
var menu: Control = null
var backdrop: Node3D = null

func _ready() -> void:
	Boot.init()
	if DisplayServer.get_name() == "headless":
		add_child(IconAtlas.new())
	else:
		await _staged_boot()
	show_menu()
	# host menutup room: kembali ke menu supaya simpanan pribadi tidak tertimpa dunia host
	MultiplayerManager.kicked.connect(func(r):
		if world:
			show_menu.call_deferred(r))
	var args := OS.get_cmdline_user_args()
	if args.has("--shots"):
		add_child(load("res://scripts/dev/shots.gd").new())
	elif args.has("--smoke"):
		_run_smoke()
	elif args.has("--smoke-host"):
		_run_host_smoke()
	elif args.has("--smoke-join"):
		var i := args.find("--smoke-join")
		var target := ""
		if i >= 0 and i + 1 < args.size():
			target = str(args[i + 1])
		_run_join_smoke(target)

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw

## Muat sedikit demi sedikit sambil menampilkan layar tunggu 2D.
func _staged_boot() -> void:
	var c := ColorRect.new()
	c.color = Color(0.99, 0.8, 0.6)
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(c)
	var l := Label.new()
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 30)
	l.add_theme_color_override("font_color", Color(0.35, 0.2, 0.1))
	c.add_child(l)
	var atlas := IconAtlas.new()
	add_child(atlas)
	var steps := [["ikon", "Menata barang...", atlas.build_items], ["tokoh", "Membangunkan warga...", atlas.build_faces]]
	if not Boot.passed:
		# hanya sekali per versi: coba tiap jenis bahan di ruang kecil sebelum dipakai
		for t in [["bahan", "Mengecat rumah..."], ["medan", "Meratakan jalan..."], ["air", "Mengisi sungai..."], ["langit", "Menggantung awan..."], ["lampu", "Menyalakan lampu..."]]:
			if Boot.failed(t[0]) == 0:
				steps.append([t[0], t[1], _gpu_test.bind(t[0])])
	if Boot.failed("bayangan") > 0 and GameState.settings["shadow"]:
		GameState.settings["shadow"] = false
		GameState.save_settings()
	for s in steps:
		l.text = s[1]
		await _frames(2)
		Boot.begin(s[0])
		(s[2] as Callable).call()
		await _frames(6)
		Boot.done()
		if _test_vp:
			_test_vp.queue_free()
			_test_vp = null
	Boot.passed = true
	Boot.done()
	Boot.begin("")
	c.queue_free()

var _test_vp: SubViewport

## Gambar contoh kecil dengan kondisi sama seperti di dunia: kabut, cahaya, dan bahan aslinya.
func _gpu_test(kind: String) -> void:
	var v := SubViewport.new()
	v.size = Vector2i(256, 256)
	v.own_world_3d = true
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_test_vp = v
	add_child(v)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 1.5, 5)
	v.add_child(cam)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	cam.environment = env
	var sun := DirectionalLight3D.new()
	sun.rotation.x = -0.8
	v.add_child(sun)
	var img := Image.create(16, 16, false, Image.FORMAT_RGB8)
	img.fill(Color(0.5, 0.5, 0.5))
	var tex := ImageTexture.create_from_image(img)
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(6, 6)
	mi.mesh = pm
	match kind:
		"bahan": mi.mesh = Models.tree(0)
		"medan":
			var m := Fx.add(ShaderMaterial.new())
			m.shader = preload("res://shaders/terrain.gdshader")
			m.set_shader_parameter("noise_tex", tex)
			m.set_shader_parameter("splat", tex)
			mi.material_override = m
		"air": mi.material_override = Terrain.water_material(tex, true)
		"langit":
			var sm := SphereMesh.new()
			sm.radius = 50.0
			sm.height = 100.0
			mi.mesh = sm
			var m2 := ShaderMaterial.new()
			m2.shader = preload("res://shaders/sky.gdshader")
			m2.set_shader_parameter("noise_tex", tex)
			mi.material_override = m2
		"lampu":
			mi.mesh = Models.prop("lamp")
			var o := OmniLight3D.new()
			o.position = Vector3(1, 2, 1)
			v.add_child(o)
	v.add_child(mi)

func _make_backdrop() -> void:
	if Boot.mobile():
		return   # HP memakai gambar latar supaya beranda cepat terbuka
	if backdrop == null and Boot.failed("latar") == 0:
		backdrop = preload("res://scripts/ui/menu_backdrop.gd").new()
		add_child(backdrop)

func _notification(what: int) -> void:
	# ditinggalkan pemain saat memuat bukan berarti crash
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		Boot.done()

func _exit_tree() -> void:
	Boot.done()   # keluar dengan wajar
	Models.release()
	Fx.release()
	IconAtlas.release()

func show_menu(reason: String = "") -> void:
	if world and is_instance_valid(world):
		world.queue_free()
	world = null
	if menu and is_instance_valid(menu):
		menu.queue_free()
	_make_backdrop()
	Suara.music("tema")
	Suara.ambience({})
	menu = MenuScript.new()
	add_child(menu)
	if reason != "":
		menu.set_status(reason)
	elif Boot.report() != "":
		menu.set_status(Boot.report())

func _start_world() -> void:
	if menu and is_instance_valid(menu):
		menu.queue_free()
	menu = null
	if backdrop:
		backdrop.queue_free()
		backdrop = null
	Boot.begin("bayangan" if Boot.mobile() and Boot.real_shadows() else "dunia")
	get_tree().create_timer(4.0).timeout.connect(Boot.done)
	world = WorldScript.new()
	world.name = "World"
	add_child(world)
	_spawn_local_and_known_players()

func _spawn_local_and_known_players() -> void:
	var uid := multiplayer.get_unique_id()
	world.add_player(uid, GameState.player_name, true)
	if MultiplayerManager.mode == "client":
		for id in MultiplayerManager.players:
			if int(id) != uid:
				world.add_player(int(id), str(MultiplayerManager.players[id]["name"]), false)

# --- dipanggil menu ---
func start_single(p_name: String) -> void:
	GameState.new_game(p_name)
	_start_world()

func enter_world_existing() -> void:
	# load save sudah dilakukan menu
	_start_world()

func start_host(password: String) -> void:
	var pname := MultiplayerManager.current_account if MultiplayerManager.current_account != "" else GameState.player_name
	GameState.new_game(pname)
	_start_world()
	MultiplayerManager.host_game(password)

func enter_world_mp() -> void:
	# dipanggil saat welcome dari host diterima (client)
	# simpan dunia milik host, lalu mulai catatan pribadi yang baru
	var shared := GameState.serialize_shared()
	GameState.new_game(MultiplayerManager.current_account if MultiplayerManager.current_account != "" else GameState.player_name)
	GameState.apply_shared(shared)
	_start_world()
	MultiplayerManager.rpc_id(1, "client_ready")

# ---------------------------------------------------------------------------
# Cek layout: semua control yang terlihat harus punya area di dalam viewport.
# Menangkap regresi seperti anchor/offset salah yang bikin menu di luar layar.
# ---------------------------------------------------------------------------
func _menu_fits_viewport() -> bool:
	var vp := get_viewport().get_visible_rect()
	var ok := true
	for c in menu.find_children("*", "Control", true, false):
		var ctrl := c as Control
		if ctrl == null or not ctrl.is_visible_in_tree():
			continue
		var r := ctrl.get_global_rect()
		if r.size.x <= 0.0 or r.size.y <= 0.0:
			continue
		if r.end.x < 0.0 or r.end.y < 0.0 or r.position.x > vp.size.x or r.position.y > vp.size.y:
			print("SMOKE FAIL: %s di luar viewport: %s (viewport %s)" % [ctrl.name, r, vp.size])
			ok = false
	if ok:
		print("SMOKE: layout menu utama di dalam layar %s" % vp.size)
	return ok

# ---------------------------------------------------------------------------
# Smoke test untuk CI (godot --headless -- --smoke)
# ---------------------------------------------------------------------------
func _run_smoke() -> void:
	await get_tree().create_timer(0.3).timeout
	# Cek tata letak menu utama: semua elemen harus berada di dalam layar.
	if not _menu_fits_viewport():
		print("SMOKE FAIL: layout menu utama keluar layar")
		get_tree().quit(1)
		return
	print("SMOKE: start single player")
	var ar := OS.get_cmdline_user_args()
	var si := ar.find("--seed")
	GameState.new_game("SmokeTester", int(ar[si + 1]) if si >= 0 else 0)
	print("SMOKE: dunia %d" % GameState.world_seed)
	_start_world()
	await get_tree().create_timer(1.5).timeout
	if world == null:
		print("SMOKE FAIL: world not created")
		get_tree().quit(1)
		return
	# simpan-muat & kode room
	GameState.add_item("kayu", 10)
	var ok_save := GameState.save_game()
	var ok_load := GameState.load_game()
	var code := MultiplayerManager.encode_code("203.0.113.7", 7777)
	var dec := MultiplayerManager.decode_code(code)
	if not ok_save or not ok_load or GameState.count_item("kayu") != 10 or str(dec.get("ip", "")) != "203.0.113.7":
		return _fail("simpan-muat / kode room")
	# simpanan versi 2.0 (belum kenal perabot, piaraan, kuda, dan hutan baru) harus tetap terbuka
	var sh := GameState.serialize_shared().duplicate(true)
	var lo := GameState.serialize_local().duplicate(true)
	for k in ["furni", "wall", "floor"]:
		sh.erase(k)
	for k in ["pet", "horse"]:
		lo.erase(k)
	for k in sh["trees"].keys():
		if int(k) >= 235:
			sh["trees"].erase(k)
	GameState.apply_shared(sh)
	GameState.apply_local(lo)
	world._refresh_all_visuals()
	if not GameState.furni.is_empty() or not GameState.pet.is_empty() or GameState.count_item("kayu") != 10:
		return _fail("simpanan lama")
	# pertumbuhan tanaman
	GameState.plots["1"] = {"c": "kentang", "g": 4, "w": 1, "r": 0}
	GameState.plots["2"] = {"c": "kentang", "g": 1, "w": 0, "r": 0}
	GameState.advance_day_from_host()
	if int(GameState.plots["1"]["r"]) != 1 or int(GameState.plots["2"]["g"]) != 1:
		return _fail("pertumbuhan tanaman")
	# semua model & ikon harus bisa dibuat
	for id in IconAtlas.all_ids():
		if str(id).begins_with("hw_"):
			continue
		if Models.item(id).get_surface_count() == 0:
			return _fail("model barang " + id)
	for c in Content.CROPS:
		for st in 4:
			Models.crop(c, st)
	# semua panel harus bisa dibuka
	for p in ["inventory", "craft", "friends", "diary", "shop", "sell", "journal", "orders", "bundles", "map", "pause", "settings", "furni", "decor", "adopsi", "pet"]:
		world.ui.toggle_panel(p)
		await get_tree().process_frame
		world.ui.close_panel()
	var perr: String = await load("res://scripts/dev/play_test.gd").new().run(world)
	if perr != "":
		return _fail(perr)
	var err: String = await load("res://scripts/dev/story_test.gd").new().run(world)
	if err != "":
		return _fail(err)
	# empat musim berjalan tanpa error
	for d in 30:
		GameState.day += 3
		GameState.advance_day_from_host()
		await get_tree().process_frame
	print("SMOKE OK: hari=%d misi_selesai=%d" % [GameState.day, GameState.quests_done.size()])
	get_tree().quit(0)

func _fail(why: String) -> void:
	print("SMOKE FAIL: ", why)
	get_tree().quit(1)

# ---------------------------------------------------------------------------
# Smoke test multiplayer dua proses (dipakai CI): host menunggu joiner + chat
# ---------------------------------------------------------------------------
func _run_host_smoke() -> void:
	await get_tree().create_timer(0.3).timeout
	print("MPSMOKE: host starting")
	start_host("")
	print("MPSMOKE: server up")
	var box := [false]
	var cb := func(_f, t2): box[0] = box[0] or str(t2) == "halo dari joiner"   # bukan pesan sistem
	MultiplayerManager.chat_received.connect(cb)
	var t := 0.0
	var joined := false
	while t < 30.0:
		await get_tree().create_timer(0.5).timeout
		t += 0.5
		if MultiplayerManager.players.size() >= 2:
			joined = true
			break
	if not joined:
		print("MPSMOKE HOST FAIL: timeout players=", MultiplayerManager.players.size())
		get_tree().quit(1)
		return
	print("MPSMOKE: joiner detected, waiting chat...")
	t = 0.0
	while t < 12.0 and not box[0]:
		await get_tree().create_timer(0.5).timeout
		t += 0.5
	if MultiplayerManager.chat_received.is_connected(cb):
		MultiplayerManager.chat_received.disconnect(cb)
	if not box[0]:
		print("MPSMOKE HOST FAIL: no chat received")
		get_tree().quit(1)
		return
	# aksi teman harus sampai ke dunia host
	if not GameState.plots.has("7"):
		print("MPSMOKE HOST FAIL: petak dari teman tidak sampai")
		get_tree().quit(1)
		return
	var kawan: Dictionary = {} if world.others.is_empty() else world.others.values()[0]
	if not kawan.has("pet") or not kawan.has("horse") or GameState.furni.size() != 1:
		print("MPSMOKE HOST FAIL: kuda, piaraan, atau perabot teman tidak sampai: %s %s" % [kawan, GameState.furni])
		get_tree().quit(1)
		return
	print("MPSMOKE HOST OK players=", MultiplayerManager.players.size())
	await get_tree().create_timer(1.5).timeout
	get_tree().quit(0)

func _run_join_smoke(target: String) -> void:
	await get_tree().create_timer(2.0).timeout
	GameState.player_name = "Joiner"
	var err := ""
	if target.contains(":"):
		var parts := target.split(":")
		err = MultiplayerManager.join_address(parts[0], int(parts[1]), "")
	else:
		err = MultiplayerManager.join_code(target, "")
	if err != "":
		print("MPSMOKE JOIN FAIL: ", err)
		get_tree().quit(1)
		return
	print("MPSMOKE: connecting to ", target)
	var box := [false]
	var cb := func(): box[0] = true
	MultiplayerManager.welcome_received.connect(cb)
	var t := 0.0
	while t < 25.0 and not box[0]:
		await get_tree().create_timer(0.5).timeout
		t += 0.5
	if MultiplayerManager.welcome_received.is_connected(cb):
		MultiplayerManager.welcome_received.disconnect(cb)
	if not box[0]:
		print("MPSMOKE JOIN FAIL: no welcome")
		get_tree().quit(1)
		return
	await get_tree().create_timer(2.0).timeout
	if world == null:
		print("MPSMOKE JOIN FAIL: world not created")
		get_tree().quit(1)
		return
	var n := MultiplayerManager.players.size()
	if n < 2 or world.local_player() == null:
		print("MPSMOKE JOIN FAIL: pemain cuma ", n)
		get_tree().quit(1)
		return
	world._set_plot(7, {"c": "", "g": 0, "w": 0, "r": 0})
	# kuda, piaraan, dan perabot joiner harus terlihat oleh host
	GameState.pet = {"k": "anjing_belang", "n": "Domino", "love": 1}
	GameState.horse = {"n": "Guntur"}
	world._sync_animals(world.local_player())
	world.local_player().mount = world.horse_node
	world._announce()
	GameState.furni = [["fr_meja", 0.0, 0.0, 0]]
	world._send_furni()
	await get_tree().create_timer(0.4).timeout
	MultiplayerManager.send_chat("halo dari joiner")
	# setelah host pergi, pemain harus kembali ke menu
	t = 0.0
	while t < 25.0 and world != null:
		await get_tree().create_timer(0.5).timeout
		t += 0.5
	if world != null or menu == null:
		print("MPSMOKE JOIN FAIL: tidak kembali ke menu saat host keluar")
		get_tree().quit(1)
		return
	print("MPSMOKE JOIN OK players=%d" % n)
	get_tree().quit(0)
