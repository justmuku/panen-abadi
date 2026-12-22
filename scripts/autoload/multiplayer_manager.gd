extends Node
## MultiplayerManager — host/join pak kode tanpa server sendiri:
## ENet (P2P), UPnP otomatis, deteksi IP publik, kode room12 karakter.
## Akun & password tersimpan lokal (SHA-256 + salt) untuk identitas online.

signal status_changed(text: String)
signal code_ready(code: String, ip_port: String)
signal chat_received(from_name: String, text: String)
signal players_changed
signal kicked(reason: String)
signal welcome_received

const PROTO := "2.1"
const PORT := 7777
const B32 := "0123456789ABCDEFGHJKMNPQRSTVWXYZ"
const ACCOUNTS_PATH := "user://accounts.json"

var mode := "offline"  # offline | host | client
var world: Node = null
var room_password := ""
var players: Dictionary = {}   # id(int) -> {name: String, ready: int}
var current_account := ""
var public_ip := ""
var upnp_ok := false
var _upnp_th: Thread

func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)
	_load_session()

func is_authority() -> bool:
	return mode != "client"

func is_online() -> bool:
	return mode != "offline"

func ready_ids() -> Array:
	var out := []
	for id in players:
		if int(players[id].get("ready", 0)) == 1:
			out.append(int(id))
	return out

func _main():
	if get_tree() and get_tree().root:
		return get_tree().root.get_node_or_null("Main")
	return null

# ===========================================================================
# Akun lokal
# ===========================================================================
func _load_session() -> void:
	if FileAccess.file_exists("user://session.txt"):
		var f := FileAccess.open("user://session.txt", FileAccess.READ)
		if f:
			current_account = f.get_as_text().strip_edges()
			f.close()

func _save_session() -> void:
	var f := FileAccess.open("user://session.txt", FileAccess.WRITE)
	if f:
		f.store_string(current_account)
		f.close()

func _read_accounts() -> Dictionary:
	if not FileAccess.file_exists(ACCOUNTS_PATH):
		return {}
	var f := FileAccess.open(ACCOUNTS_PATH, FileAccess.READ)
	if f == null:
		return {}
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	return parsed if parsed is Dictionary else {}

func _write_accounts(d: Dictionary) -> void:
	var f := FileAccess.open(ACCOUNTS_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d))
		f.close()

func _hash_pw(salt: String, pw: String) -> String:
	return (salt + "::" + pw).sha256_text()

func register_account(u: String, pw: String) -> String:
	u = u.strip_edges()
	if u.length() < 3 or u.length() > 16:
		return "Nama akun 3-16 karakter."
	if pw.length() < 4:
		return "Password minimal 4 karakter."
	var accs := _read_accounts()
	if accs.has(u):
		return "Akun sudah dipakai."
	var salt := str(randi()) + str(Time.get_unix_time_from_system())
	accs[u] = {"salt": salt, "hash": _hash_pw(salt, pw)}
	_write_accounts(accs)
	current_account = u
	_save_session()
	return ""

func login_account(u: String, pw: String) -> String:
	u = u.strip_edges()
	var accs := _read_accounts()
	if not accs.has(u):
		return "Akun tidak ditemukan."
	var entry: Dictionary = accs[u]
	if _hash_pw(str(entry["salt"]), pw) != str(entry["hash"]):
		return "Password salah."
	current_account = u
	_save_session()
	return ""

func logout() -> void:
	current_account = ""
	_save_session()

# ===========================================================================
# Kode room
# ===========================================================================
static func _b32_encode(data: PackedByteArray) -> String:
	var bits := 0
	var val := 0
	var out := ""
	for b in data:
		val = (val << 8) | int(b)
		bits += 8
		while bits >= 5:
			bits -= 5
			out += B32[(val >> bits) & 31]
		val &= (1 << bits) - 1
	if bits > 0:
		out += B32[(val << (5 - bits)) & 31]
	return out

static func encode_code(ip: String, port: int) -> String:
	var parts := ip.split(".")
	if parts.size() != 4:
		return ""
	var data := PackedByteArray()
	for i in range(4):
		var n := int(parts[i])
		if n < 0 or n > 255:
			return ""
		data.append(n)
	data.append((port >> 8) & 255)
	data.append(port & 255)
	var sum := 0
	for b in data:
		sum += b
	data.append(sum & 255)
	var s := _b32_encode(data)
	if s.length() < 12:
		return ""
	return s.substr(0, 4) + "-" + s.substr(4, 4) + "-" + s.substr(8, 4)

static func decode_code(code: String) -> Dictionary:
	var cleaned := code.replace("-", "").replace(" ", "").to_upper()
	if cleaned.length() < 12:
		return {}
	var vals := []
	for i in range(12):
		var idx := B32.find(cleaned[i])
		if idx < 0:
			return {}
		vals.append(idx)
	var bits := 0
	var val := 0
	var out := PackedByteArray()
	for v in vals:
		val = (val << 5) | v
		bits += 5
		while bits >= 8:
			bits -= 8
			out.append((val >> bits) & 255)
			val &= (1 << bits) - 1
	if out.size() < 7:
		return {}
	var sum := 0
	for i in range(6):
		sum += out[i]
	if (sum & 255) != int(out[6]):
		return {}
	var ip := "%d.%d.%d.%d" % [out[0], out[1], out[2], out[3]]
	var port := (int(out[4]) << 8) | int(out[5])
	if port <= 0:
		return {}
	return {"ip": ip, "port": port}

# ===========================================================================
# Host
# ===========================================================================
func host_game(password: String) -> void:
	if mode != "offline":
		return
	room_password = password
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_server(PORT, 8)
	if err != OK:
		status_changed.emit("Gagal membuka port %d (mungkin sudah dipakai)." % PORT)
		return
	multiplayer.multiplayer_peer = peer
	mode = "host"
	players = {1: {"name": GameState.player_name, "ready": 1}}
	players_changed.emit()
	status_changed.emit("Menghosting... mengambil IP publik & membuka port UPnP...")
	_fetch_public_ip()
	_start_upnp()

func _fetch_public_ip() -> void:
	var h := HTTPRequest.new()
	h.timeout = 8.0
	add_child(h)
	h.request_completed.connect(_on_ip_done.bind(h))
	var err := h.request("https://api.ipify.org")
	if err != OK:
		_use_fallback_ip()

func _on_ip_done(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray, h: HTTPRequest) -> void:
	if result == HTTPRequest.RESULT_SUCCESS and code == 200:
		public_ip = body.get_string_from_utf8().strip_edges()
	else:
		_use_fallback_ip()
	if h and is_instance_valid(h):
		h.queue_free()
	_emit_code()

func _use_fallback_ip() -> void:
	public_ip = ""
	for a in IP.get_local_addresses():
		if a.contains(".") and not a.begins_with("127."):
			public_ip = a
			break

func _emit_code() -> void:
	var ip := public_ip if public_ip != "" else "127.0.0.1"
	var code := encode_code(ip, PORT)
	if code == "":
		status_changed.emit("Gagal membuat kode room.")
		return
	code_ready.emit(code, "%s:%d" % [ip, PORT])
	var lan_note := " (IP lokal — hanya untuk LAN)" if ip == public_ip and _is_private(ip) else ""
	status_changed.emit("Room siap! Bagikan kode: %s%s" % [code, lan_note])

func _is_private(ip: String) -> bool:
	return ip.begins_with("10.") or ip.begins_with("192.168.") or ip.begins_with("172.")

func _start_upnp() -> void:
	_end_upnp()
	_upnp_th = Thread.new()
	_upnp_th.start(_upnp_thread.bind(PORT))

## Pencarian router harus selesai dulu sebelum dibuang; kalau tidak, game crash saat ditutup
func _end_upnp() -> void:
	if _upnp_th and _upnp_th.is_started():
		_upnp_th.wait_to_finish()
	_upnp_th = null

func _exit_tree() -> void:
	_end_upnp()

func _upnp_thread(port: int) -> void:
	var ok := false
	var u := UPNP.new()
	if u.discover(2500) == OK:
		if u.add_port_mapping(port, port, "PanenAbadi", "UDP") == OK:
			ok = true
	call_deferred("_upnp_done", ok)

func _upnp_done(ok: bool) -> void:
	if _upnp_th and not _upnp_th.is_alive():
		_end_upnp()
	upnp_ok = ok
	if mode == "host":
		if ok:
			status_changed.emit("UPnP aktif — pemain internet bisa join. Kode room siap.")
		else:
			status_changed.emit("UPnP gagal. Kode tetap bisa dipakai di LAN; port %d mungkin perlu diteruskan manual." % PORT)

# ===========================================================================
# Client
# ===========================================================================
func join_code(code: String, password: String) -> String:
	var d := decode_code(code)
	if d.is_empty():
		return "Kode tidak valid. Periksa lagi 12 karakter kode host."
	return join_address(str(d["ip"]), int(d["port"]), password)

func join_address(ip: String, port: int, password: String) -> String:
	if mode != "offline":
		return "Sudah terhubung."
	room_password = password
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_client(ip, port)
	if err != OK:
		return "Gagal menyambung ke %s:%d" % [ip, port]
	multiplayer.multiplayer_peer = peer
	mode = "client"
	status_changed.emit("Menyambung ke %s:%d..." % [ip, port])
	return ""

func leave() -> void:
	if mode == "offline":
		return
	multiplayer.multiplayer_peer = null
	mode = "offline"
	players.clear()
	players_changed.emit()
	status_changed.emit("Terputus.")
	var m = _main()
	if m and m.has_method("show_menu"):
		m.show_menu("Kembali ke menu.")

func _on_connected() -> void:
	print("MP: terhubung ke server, kirim hello")
	status_changed.emit("Terhubung! Mengirim identitas...")
	rpc_id(1, "hello", GameState.player_name if current_account == "" else current_account, room_password, PROTO)

func _on_connection_failed() -> void:
	print("MP: connection failed")
	multiplayer.multiplayer_peer = null
	mode = "offline"
	status_changed.emit("Gagal tersambung. Cek kode / koneksi internet.")
	kicked.emit("Gagal tersambung ke host.")

func _on_server_disconnected() -> void:
	multiplayer.multiplayer_peer = null
	mode = "offline"
	players.clear()
	players_changed.emit()
	kicked.emit("Host menutup room.")

# ===========================================================================
# Sinyal jaringan
# ===========================================================================
func _on_peer_connected(id: int) -> void:
	if mode != "host":
		return
	# node pemain dibuat sejak awal agar RPC posisi selalu punya tujuan
	if world:
		world.add_player(id, "...", false)
	players[id] = {"name": "...", "ready": 0}
	players_changed.emit()

func _on_peer_disconnected(id: int) -> void:
	if mode != "host":
		return
	var nm := str(players.get(id, {}).get("name", "?"))
	players.erase(id)
	if world:
		world.remove_player(id)
	players_changed.emit()
	_broadcast_system("%s keluar dari room." % nm)
	for pid in ready_ids():
		if pid != 1:
			rpc_id(pid, "peer_left", id)

# ===========================================================================
# RPC
# ===========================================================================
@rpc("any_peer", "reliable")
func hello(n: String, pw: String, ver: String) -> void:
	if mode != "host":
		return
	var sender := multiplayer.get_remote_sender_id()
	print("MP: hello dari peer ", sender, " ver=", ver)
	if ver != PROTO:
		_kick_peer(sender, "Versi game tidak sama. Minta host memperbarui APK-nya.")
		return
	if room_password != "" and pw != room_password:
		_kick_peer(sender, "Password room salah.")
		return
	var nm := n.strip_edges()
	if nm == "":
		nm = "Petani%d" % (sender % 1000)
	if players.has(sender):
		players[sender] = {"name": nm, "ready": 0}
	if world:
		world.add_player(sender, nm, false)
	# beri tahu pemain lain yang sudah siap
	for pid in ready_ids():
		if pid != 1:
			rpc_id(pid, "peer_joined", sender, nm)
	# sapaan ke pemain baru
	var payload := {"shared": GameState.serialize_shared(), "players": []}
	for id in players:
		payload["players"].append({"id": int(id), "name": str(players[id]["name"])})
	rpc_id(sender, "welcome", payload)
	players_changed.emit()

@rpc("authority", "reliable")
func welcome(payload: Dictionary) -> void:
	print("MP: welcome diterima")
	if mode != "client":
		return
	GameState.apply_shared(payload.get("shared", {}))
	players.clear()
	for p in payload.get("players", []):
		players[int(p["id"])] = {"name": str(p["name"]), "ready": 1}
	players_changed.emit()
	welcome_received.emit()
	var m = _main()
	if m and m.has_method("enter_world_mp"):
		m.enter_world_mp()

@rpc("any_peer", "reliable")
func client_ready() -> void:
	if mode != "host":
		return
	var sender := multiplayer.get_remote_sender_id()
	if players.has(sender):
		players[sender]["ready"] = 1
		players_changed.emit()
	var nm := str(players[sender]["name"])
	_broadcast_system("%s bergabung ke room." % nm)

func _broadcast_system(text: String) -> void:
	if mode == "host":
		for pid in ready_ids():
			if pid != 1:
				rpc_id(pid, "chat_broadcast", "Sistem", text)
		chat_received.emit("Sistem", text)

@rpc("authority", "reliable")
func peer_joined(id: int, n: String) -> void:
	if world and mode == "client":
		world.add_player(id, n, false)
	players[id] = {"name": n, "ready": 1}
	players_changed.emit()

@rpc("authority", "reliable")
func peer_left(id: int) -> void:
	if world:
		world.remove_player(id)
	players.erase(id)
	players_changed.emit()

@rpc("authority", "reliable")
func kick(reason: String) -> void:
	multiplayer.multiplayer_peer = null
	mode = "offline"
	players.clear()
	players_changed.emit()
	kicked.emit(reason)

func _kick_peer(id: int, reason: String) -> void:
	if mode != "host":
		return
	rpc_id(id, "kick", reason)
	var t := get_tree().create_timer(0.5)
	t.timeout.connect(func():
		if multiplayer.multiplayer_peer:
			multiplayer.multiplayer_peer.disconnect_peer(id))

# --- aksi dunia ---
@rpc("any_peer", "reliable")
func action_request(kind: String, payload: Dictionary) -> void:
	if mode != "host":
		return
	var sender := multiplayer.get_remote_sender_id()
	if not players.has(sender) or int(players[sender].get("ready", 0)) != 1:
		return
	if world:
		world.apply_action(kind, payload)
	var local_first := kind in ["plot", "tree", "rock"]
	for pid in ready_ids():
		if pid == 1:
			continue
		if local_first and pid == sender:
			continue
		rpc_id(pid, "action_sync", kind, payload)

@rpc("authority", "reliable")
func action_sync(kind: String, payload: Dictionary) -> void:
	if world:
		world.apply_action(kind, payload)

func do_action(kind: String, payload: Dictionary) -> void:
	match mode:
		"offline":
			if world:
				world.apply_action(kind, payload)
		"host":
			if world:
				world.apply_action(kind, payload)
			for pid in ready_ids():
				if pid != 1:
					rpc_id(pid, "action_sync", kind, payload)
		"client":
			if kind in ["plot", "tree", "rock"] and world:
				world.apply_action(kind, payload)
			rpc_id(1, "action_request", kind, payload)

func broadcast_wflag(k: String) -> void:
	do_action("wflag", {"k": k})

func request_wflag(k: String) -> void:
	if mode == "client":
		rpc_id(1, "action_request", "wflag", {"k": k})
	else:
		GameState.wflags[k] = true

# --- waktu & hari ---
@rpc("authority", "reliable")
func day_sync(payload: Dictionary) -> void:
	# pakan hari kemarin masih tersimpan di sini, jadi telur & susu client dihitung dulu
	GameState.day = int(payload.get("day", GameState.day))
	GameState.new_day_local()
	GameState.apply_shared(payload)

@rpc("authority", "unreliable")
func time_sync(h: float) -> void:
	GameState.set_hour(h)

func broadcast_day() -> void:
	if mode == "host":
		rpc("day_sync", GameState.serialize_shared())

func broadcast_time(h: float) -> void:
	if mode == "host":
		rpc("time_sync", h)

@rpc("any_peer", "reliable")
func sleep_request() -> void:
	if mode != "host":
		return
	var sender := multiplayer.get_remote_sender_id()
	if not players.has(sender) or int(players[sender].get("ready", 0)) != 1:
		return
	if world:
		world.host_sleep()

func request_sleep() -> void:
	if mode == "client":
		rpc_id(1, "sleep_request")

# --- chat ---
@rpc("any_peer", "reliable")
func chat_request(text: String) -> void:
	if mode != "host":
		return
	var sender := multiplayer.get_remote_sender_id()
	if not players.has(sender):
		return
	var nm := str(players[sender]["name"])
	for pid in ready_ids():
		if pid != 1:
			rpc_id(pid, "chat_broadcast", nm, text)
	chat_received.emit(nm, text)

func send_chat(text: String) -> void:
	text = text.strip_edges()
	if text == "":
		return
	if mode == "host":
		for pid in ready_ids():
			if pid != 1:
				rpc_id(pid, "chat_broadcast", GameState.player_name, text)
		chat_received.emit(GameState.player_name, text)
	elif mode == "client":
		rpc_id(1, "chat_request", text)

@rpc("authority", "reliable")
func chat_broadcast(from_name: String, text: String) -> void:
	chat_received.emit(from_name, text)
