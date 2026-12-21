extends Node3D
## Bootstrap game: menu ↔ dunia, single player & multiplayer.

const WorldScript := preload("res://scripts/world/world.gd")
const MenuScript := preload("res://scripts/ui/main_menu.gd")

var world: Node = null
var menu: Control = null

func _ready() -> void:
	show_menu()
	var args := OS.get_cmdline_user_args()
	if args.has("--smoke"):
		_run_smoke()
	elif args.has("--smoke-host"):
		_run_host_smoke()
	elif args.has("--smoke-join"):
		var i := args.find("--smoke-join")
		var target := ""
		if i >= 0 and i + 1 < args.size():
			target = str(args[i + 1])
		_run_join_smoke(target)

func show_menu(reason: String = "") -> void:
	if world and is_instance_valid(world):
		world.queue_free()
	world = null
	if menu and is_instance_valid(menu):
		menu.queue_free()
	menu = MenuScript.new()
	add_child(menu)
	if reason != "":
		menu.set_status(reason)

func _start_world() -> void:
	if menu and is_instance_valid(menu):
		menu.queue_free()
	menu = null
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
	if GameState.hotbar.is_empty():
		# pemain baru tanpa save: beri alat dasar
		GameState.add_item("cangkul", 1)
		GameState.add_item("kaleng", 1)
		GameState.hotbar = ["cangkul", "kaleng"]
		GameState.selected_slot = 0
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
	start_single("SmokeTester")
	await get_tree().create_timer(1.5).timeout
	if world == null:
		print("SMOKE FAIL: world not created")
		get_tree().quit(1)
		return
	# uji sistem inti
	GameState.add_item("kayu", 10)
	GameState.add_item("benih_kentang", 3)
	GameState.plots["0"] = {"c": "kentang", "g": 2, "w": 1, "r": 0}
	GameState.bump("till", 6)
	GameState.check_quests()
	var ok_save := GameState.save_game()
	var ok_load := GameState.load_game()
	var code := MultiplayerManager.encode_code("203.0.113.7", 7777)
	var dec := MultiplayerManager.decode_code(code)
	print("SMOKE: save=%s load=%s code=%s decoded=%s" % [ok_save, ok_load, code, dec])
	if not ok_save or not ok_load or dec.is_empty() or str(dec.get("ip", "")) != "203.0.113.7":
		print("SMOKE FAIL: save/code roundtrip")
		get_tree().quit(1)
		return
	# uji pertumbuhan tanaman (panen siap setelah disiram &1 hari)
	GameState.plots["1"] = {"c": "kentang", "g": 4, "w": 1, "r": 0}
	GameState.flags["talk_kadir"] = true
	GameState.check_quests()
	var quest_ok: bool = GameState.quests_done.has("q01")
	GameState.advance_day_from_host()
	var p1 = GameState.plots.get("1", {})
	var growth_ok: bool = int(p1.get("r", 0)) == 1
	print("SMOKE: growth_ok=%s quest_ok=%s" % [growth_ok, quest_ok])
	if not growth_ok or not quest_ok:
		print("SMOKE FAIL: growth/quest logic")
		get_tree().quit(1)
		return
	await get_tree().create_timer(3.0).timeout
	print("SMOKE OK: day=%d season=%s money=%d plots=%d quests_done=%d" % [
		GameState.day, Content.SEASONS[GameState.season_idx()], GameState.money,
		GameState.plots.size(), GameState.quests_done.size()])
	get_tree().quit(0)

# ---------------------------------------------------------------------------
# Smoke test multiplayer dua proses (dipakai CI): host menunggu joiner + chat
# ---------------------------------------------------------------------------
func _run_host_smoke() -> void:
	await get_tree().create_timer(0.3).timeout
	print("MPSMOKE: host starting")
	start_host("")
	print("MPSMOKE: server up")
	var box := [false]
	var cb := func(_f, _t): box[0] = true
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
	print("MPSMOKE HOST OK players=", MultiplayerManager.players.size())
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
	MultiplayerManager.send_chat("halo dari joiner")
	await get_tree().create_timer(2.0).timeout
	print("MPSMOKE JOIN OK day=%d players=%d" % [GameState.day, MultiplayerManager.players.size()])
	get_tree().quit(0)
