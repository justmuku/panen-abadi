extends Node
## GameState — mesin simulasi utama: waktu/musim, uang, energi, inventori,
## pertemanan, misi, bundle, pernikahan, dan save-load.

signal time_changed(hour: float)
signal day_started(day: int)
signal season_changed(season_idx: int)
signal money_changed(money: int)
signal energy_changed(energy: float)
signal inventory_changed
signal quests_changed
signal notified(text: String, color: Color)

const SAVE_PATH := "user://save_panen_abadi.json"
var hour_seconds := 25.0   #1 detik nyata =1 jam game → hari ≈7.5 menit (bisa diubah di pengaturan)
const START_HOUR := 6.0
const END_HOUR := 24.0
const DAYS_PER_SEASON := 28

# --- Waktu ---
var day := 1
var hour := START_HOUR
var world_seed := 0

# --- Lokal (per pemain) ---
var player_name := "Petani"
var money := 500
var energy := 100.0
var max_energy := 100.0
var inventory := {}          # id -> jumlah
var hotbar: Array = []       # urutan id di hotbar (maks10 slot tampil)
var selected_slot := 0
var tools := {"cangkul": true, "kaleng": true}
var tool_tier := {"cangkul": 1, "kaleng": 1, "kapak": 1, "linggis": 1}
var quests_active: Array = []
var quests_done: Array = []
var counters := {}
var friendships := {}
var flags := {}
var bundles := {}
var spouse := ""
var menikah_hari := -1
var played_seconds := 0.0

# --- Bersama (dunia, sinkron di multiplayer) ---
var plots := {}              # str(idx) -> {c,g,w,r}
var trees := {}              # str(idx) -> {a: alive, rd: respawn_day}
var rocks := {}              # str(idx) -> {a, rd, t: tier}
var wflags := {}
var chickens := 0
var chickens_fed := false
var house_level := 0

var _time_accum := 0.0

func _ready() -> void:
	_setup_input()

# ---------------------------------------------------------------------------
# Input (dibuat saat runtime supaya aman di semua platform & build CI)
# ---------------------------------------------------------------------------
func _setup_input() -> void:
	_key_action("move_forward", [KEY_W, KEY_UP])
	_key_action("move_back", [KEY_S, KEY_DOWN])
	_key_action("move_left", [KEY_A, KEY_LEFT])
	_key_action("move_right", [KEY_D, KEY_RIGHT])
	_key_action("interact", [KEY_E])
	_key_action("tool", [KEY_F])
	_key_action("jump", [KEY_SPACE])
	_key_action("inventory", [KEY_I, KEY_TAB])
	_key_action("journal", [KEY_J])
	_key_action("pause", [KEY_ESCAPE])
	_key_action("sprint", [KEY_SHIFT])
	_key_action("chat", [KEY_T])
	for i in range(1, 10):
		_key_action("hotbar_%d" % i, [KEY_1 + (i - 1)])
	var mb := InputEventMouseButton.new()
	mb.button_index = MOUSE_BUTTON_LEFT
	if not InputMap.has_action("tool"):
		InputMap.add_action("tool")
	InputMap.action_add_event("tool", mb)

func _key_action(action: String, keys: Array) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action, ev)

# ---------------------------------------------------------------------------
# Waktu & musim
# ---------------------------------------------------------------------------
func season_idx() -> int:
	return int((day - 1) / DAYS_PER_SEASON) % 4

func year() -> int:
	return int((day - 1) / (DAYS_PER_SEASON * 4)) + 1

func day_of_season() -> int:
	return ((day - 1) % DAYS_PER_SEASON) + 1

func season_key() -> String:
	return Content.SEASON_KEYS[season_idx()]

func date_string() -> String:
	return "Thn %d • %s %d" % [year(), Content.SEASONS[season_idx()], day_of_season()]

func clock_string() -> String:
	var h := int(floor(hour))
	var m := int(fmod(hour, 1.0) * 60.0)
	return "%02d:%02d" % [h, m]

func is_night() -> bool:
	return hour >= 19.0

# Hanya host (atau offline) yang menambah waktu.
func tick_authority(delta: float) -> bool:
	_time_accum += delta / hour_seconds   # hour_seconds = detik nyata per1 jam game
	while _time_accum >= 1.0:
		_time_accum -= 1.0
		hour += 1.0
		time_changed.emit(hour)
		if hour >= END_HOUR:
			hour = END_HOUR
			return true # waktunya tidur paksa
	return false

func set_hour(h: float) -> void:
	hour = h
	time_changed.emit(hour)

func advance_day_from_host() -> void:
	_advance_day_common()
	day += 1
	hour = START_HOUR
	_recover_energy()
	_apply_plot_growth()
	_spawn_eggs()
	_check_marriage_child()
	check_quests()
	day_started.emit(day)
	season_changed.emit(season_idx())

# Pertumbuhan tanaman & respawn properti — hanya dipanggil host.
func _apply_plot_growth() -> void:
	var bonus := 0
	if wflags.has("berkat_sungai"):
		bonus = 1
	var sk := season_key()
	for key in plots.keys():
		var p: Dictionary = plots[key]
		if not p.has("c") or str(p["c"]) == "":
			continue
		var cid := str(p["c"])
		var crop: Dictionary = Content.CROPS.get(cid, {})
		if crop.is_empty():
			continue
		# Tanaman di musim salah → mati
		if str(crop["season"]) != sk:
			p["r"] = -1
			continue
		if int(p.get("r", 0)) == -1:
			continue
		if int(p.get("w", 0)) == 1 or bonus > 0:
			var g := int(p.get("g", 0)) + 1 + bonus
			p["g"] = g
			if g >= int(crop["days"]):
				p["r"] = 1
		p["w"] = 0
	# respawn pohon & batu
	for key in trees.keys():
		var t: Dictionary = trees[key]
		if int(t.get("a", 1)) == 0 and day >= int(t.get("rd", 0)):
			t["a"] = 1
	for key in rocks.keys():
		var r: Dictionary = rocks[key]
		if int(r.get("a", 1)) == 0 and day >= int(r.get("rd", 0)):
			r["a"] = 1

func _spawn_eggs() -> void:
	if chickens > 0 and chickens_fed:
		var n := mini(chickens, 4)
		add_item("telur", n)
		notify("Ayammu bertelur x%d!" % n, Color(0.95, 0.9, 0.6))
	chickens_fed = false

func _check_marriage_child() -> void:
	if spouse != "" and menikah_hari > 0 and not flags.has("anak_lahir") and day - menikah_hari >= 30:
		flags["anak_lahir"] = true
		flags["anak_umur"] = 0
		notify("Keluargamu bertambah! Kehidupan baru menanti.", Color(1.0, 0.75, 0.85))
	elif flags.has("anak_lahir"):
		var ny := int(flags.get("anak_tahun", 0))
		if day % (DAYS_PER_SEASON * 4) == 0:
			flags["anak_umur"] = int(flags.get("anak_umur", 0)) + 1
			notify("Anakmu bertambah umur! Umur: %d tahun" % int(flags["anak_umur"]), Color(1.0, 0.8, 0.9))

func _recover_energy() -> void:
	energy = max_energy
	energy_changed.emit(energy)

func collapse_and_sleep() -> void:
	# Dipakai mode offline / client saat server sudah tidur
	_advance_day_common()
	day += 1
	hour = START_HOUR
	_recover_energy()
	_apply_plot_growth()
	_spawn_eggs()
	_check_marriage_child()
	check_quests()
	day_started.emit(day)
	season_changed.emit(season_idx())

func _advance_day_common() -> void:
	pass

# ---------------------------------------------------------------------------
# Energi & aksi
# ---------------------------------------------------------------------------
func use_energy(amount: float) -> bool:
	if energy < amount:
		notify("Energi habis! Tidurlah di rumah atau makan.", Color(1.0, 0.5, 0.5))
		return false
	energy = maxf(0.0, energy - amount)
	energy_changed.emit(energy)
	return true

func heal_energy(amount: float) -> void:
	energy = minf(max_energy, energy + amount)
	energy_changed.emit(energy)

# ---------------------------------------------------------------------------
# Inventori
# ---------------------------------------------------------------------------
func add_item(id: String, n: int = 1) -> void:
	inventory[id] = int(inventory.get(id, 0)) + n
	if not hotbar.has(id) and hotbar.size() < 10:
		hotbar.append(id)
	inventory_changed.emit()

func remove_item(id: String, n: int = 1) -> bool:
	var have := int(inventory.get(id, 0))
	if have < n:
		return false
	if have - n <= 0:
		inventory.erase(id)
		if hotbar.has(id):
			hotbar.erase(id)
	else:
		inventory[id] = have - n
	inventory_changed.emit()
	return true

func count_item(id: String) -> int:
	return int(inventory.get(id, 0))

func has_item(id: String, n: int = 1) -> bool:
	return count_item(id) >= n

func add_money(n: int) -> void:
	money += n
	money_changed.emit(money)

func spend_money(n: int) -> bool:
	if money < n:
		notify("Uang tidak cukup!", Color(1.0, 0.4, 0.4))
		return false
	money -= n
	money_changed.emit(money)
	return true

func selected_item() -> String:
	if hotbar.is_empty() or selected_slot >= hotbar.size():
		return ""
	return hotbar[selected_slot]

func bump(key: String, n: int = 1) -> void:
	counters[key] = int(counters.get(key, 0)) + n
	check_quests()

# ---------------------------------------------------------------------------
# Pertemanan
# ---------------------------------------------------------------------------
func friendship(id: String) -> int:
	return int(friendships.get(id, 0))

func hearts(id: String) -> int:
	return mini(10, friendship(id) / 100)

func add_friend(id: String, pts: int) -> void:
	var before := friendship(id)
	friendships[id] = before + pts
	if hearts(id) != before / 100:
		notify("Hatimu dengan %s naik: %d ❤" % [Content.NPCS[id]["name"], hearts(id)], Color(1.0, 0.55, 0.7))
	_check_heart_events(id, before)
	check_quests()

func _check_heart_events(id: String, before: int) -> void:
	var evs: Dictionary = Content.HEART_EVENTS.get(id, {})
	for th in evs.keys():
		var t := int(th)
		if before < t and friendship(id) >= t:
			var fk := "he_%s_%d" % [id, t]
			if not flags.has(fk):
				flags[fk] = true
				# Event hati dibuka oleh NPC saat diajak bicara berikutnya
				pending_heart_event = id

var pending_heart_event := ""

# ---------------------------------------------------------------------------
# Misi
# ---------------------------------------------------------------------------
func active_start() -> void:
	if quests_active.is_empty() and quests_done.is_empty():
		quests_active.append("q01")

func activate_chain() -> void:
	for q in Content.QUESTS:
		var qid := str(q["id"])
		if quests_done.has(qid) or quests_active.has(qid):
			continue
		var ok := true
		for pre in (q["prereq"] as Array):
			if not quests_done.has(str(pre)):
				ok = false
				break
		if ok:
			quests_active.append(qid)
			quests_changed.emit()
			notify("Misi baru: %s" % q["title"], Color(0.6, 0.9, 1.0))

func quest_def(qid: String) -> Dictionary:
	for q in Content.QUESTS:
		if str(q["id"]) == qid:
			return q
	return {}

func check_quests() -> void:
	activate_chain()
	var finished := []
	for qid in quests_active:
		var q := quest_def(qid)
		if q.is_empty():
			finished.append(qid)
			continue
		if _quest_ready(q):
			finished.append(qid)
	for qid in finished:
		_complete_quest(qid)

func _quest_ready(q: Dictionary) -> bool:
	var t := str(q.get("type", ""))
	var target = q.get("target", "")
	var cnt := int(q.get("count", 1))
	match t:
		"talk":
			return flags.has("talk_" + str(target))
		"talk_many":
			for n in (target as Array):
				if not flags.has("talk_" + str(n)):
					return false
			return true
		"flag":
			return flags.has(str(target))
		"wflag":
			return wflags.has(str(target))
		"collect":
			return has_item(str(target), cnt)
		"collect_multi":
			for k in (target as Dictionary):
				if not has_item(str(k), int(target[k])):
					return false
			return true
		"own_item":
			return has_item(str(target))
		"own_items":
			for k in (target as Array):
				if not has_item(str(k)):
					return false
			return true
		"ship":
			if str(target) == "":
				return int(counters.get("ship_total", 0)) >= cnt
			return int(counters.get("ship:" + str(target), 0)) >= cnt
		"harvest":
			if str(target) == "":
				return int(counters.get("harvest_total", 0)) >= cnt
			return int(counters.get("harvest:" + str(target), 0)) >= cnt
		"till":
			return int(counters.get("till", 0)) >= cnt
		"water":
			return int(counters.get("water", 0)) >= cnt
		"plant":
			return int(counters.get("plant", 0)) >= cnt
		"mine":
			return int(counters.get("mine:" + str(target), 0)) >= cnt
		"mine_multi":
			for k in (target as Dictionary):
				if int(counters.get("mine:" + str(k), 0)) < int(target[k]):
					return false
			return true
		"chickens":
			return chickens >= cnt
		"bundle":
			return bool(bundles.get(str(target), false))
		"bundle_all":
			return bundles.size() >= Content.BUNDLES.size()
		"gift":
			return int(counters.get("gift_romance", 0)) >= cnt
		"friend":
			return friendship(str(target)) >= cnt
		"money":
			return money >= cnt
		"married":
			return spouse != ""
		"quest_done":
			return quests_done.has(str(target))
		"quest_all_ch6":
			for qid in ["q30", "q31", "q32"]:
				if not quests_done.has(qid):
					return false
			return true
	return false

func _complete_quest(qid: String) -> void:
	quests_active.erase(qid)
	quests_done.append(qid)
	var q := quest_def(qid)
	if q.is_empty():
		quests_changed.emit()
		return
	var rm := int(q.get("rm", 0))
	if rm > 0:
		add_money(rm)
	if q.has("ri"):
		for k in (q["ri"] as Dictionary):
			add_item(str(k), int(q["ri"][k]))
	if q.has("unlock"):
		var uk := str(q["unlock"])
		if not flags.has(uk):
			flags[uk] = true
			notify("Fitur terbuka: %s" % uk, Color(0.7, 1.0, 0.6))
	if q.has("wunlock"):
		var wk := str(q["wunlock"])
		if not wflags.has(wk):
			if MultiplayerManager.is_authority():
				wflags[wk] = true
				MultiplayerManager.broadcast_wflag(wk)
			else:
				MultiplayerManager.request_wflag(wk)
	if qid == "q34":
		flags["epilogue"] = true
	quests_changed.emit()
	notify("Misi selesai: %s (+%dg)" % [q["title"], rm], Color(1.0, 0.9, 0.4))
	check_quests()

# ---------------------------------------------------------------------------
# Bundle
# ---------------------------------------------------------------------------
func can_deliver_bundle(bid: String) -> bool:
	for b in Content.BUNDLES:
		if str(b["id"]) != bid:
			continue
		for k in (b["items"] as Dictionary):
			if not has_item(str(k), int(b["items"][k])):
				return false
		return true
	return false

func deliver_bundle(bid: String) -> bool:
	if bool(bundles.get(bid, false)):
		return false
	if not can_deliver_bundle(bid):
		notify("Bahan bundle belum lengkap.", Color(1.0, 0.6, 0.5))
		return false
	for b in Content.BUNDLES:
		if str(b["id"]) != bid:
			continue
		for k in (b["items"] as Dictionary):
			remove_item(str(k), int(b["items"][k]))
		bundles[bid] = true
		add_money(int(b.get("rm", 0)))
		if b.has("ri"):
			for k in (b["ri"] as Dictionary):
				add_item(str(k), int(b["ri"][k]))
		notify("Bundle '%s' selesai! (+%dg)" % [b["name"], b["rm"]], Color(0.6, 1.0, 0.7))
	check_quests()
	return true

# ---------------------------------------------------------------------------
# Nikah & hadiah
# ---------------------------------------------------------------------------
func marry(npc_id: String) -> void:
	if spouse != "" or not remove_item("cincin", 1):
		return
	spouse = npc_id
	menikah_hari = day
	flags["married"] = true
	notify("Selamat! Kamu menikah dengan %s!" % Content.NPCS[npc_id]["name"], Color(1.0, 0.7, 0.85))
	check_quests()

func give_gift(npc_id: String, item_id: String) -> bool:
	var taste := Content.is_gift_like(npc_id, item_id)
	if taste < 0:
		return false
	if not remove_item(item_id, 1):
		return false
	var pts: int = [5, 15, 30][taste]
	if taste == 3 and item_id == "cincin":
		pts = 0
	add_friend(npc_id, pts)
	if Content.NPCS[npc_id]["romance"]:
		bump("gift_romance", 1)
	notify("Hadiah untuk %s: +%d hati" % [Content.NPCS[npc_id]["name"], pts], Color(1.0, 0.6, 0.75))
	return true

# ---------------------------------------------------------------------------
# New game / save / load
# ---------------------------------------------------------------------------
func new_game(p_name: String, p_seed: int = 0) -> void:
	player_name = p_name if p_name != "" else "Petani"
	world_seed = p_seed if p_seed != 0 else randi() % 999999
	day = 1
	hour = START_HOUR
	money = 500
	energy = 100.0
	max_energy = 100.0
	inventory = {"cangkul": 1, "kaleng": 1}
	hotbar = ["cangkul", "kaleng"]
	selected_slot = 0
	tools = {"cangkul": true, "kaleng": true}
	tool_tier = {"cangkul": 1, "kaleng": 1, "kapak": 1, "linggis": 1}
	quests_active = ["q01"]
	quests_done = []
	counters = {}
	friendships = {}
	flags = {}
	bundles = {}
	spouse = ""
	menikah_hari = -1
	plots = {}
	trees = {}
	rocks = {}
	wflags = {}
	chickens = 0
	chickens_fed = false
	house_level = 0
	quests_changed.emit()
	money_changed.emit(money)
	inventory_changed.emit()

func serialize_shared() -> Dictionary:
	return {
		"v": 1, "seed": world_seed, "day": day, "hour": hour,
		"plots": plots, "trees": trees, "rocks": rocks, "wflags": wflags,
		"chickens": chickens, "fed": chickens_fed, "house": house_level,
	}

func apply_shared(d: Dictionary) -> void:
	world_seed = int(d.get("seed", 0))
	day = int(d.get("day", 1))
	hour = float(d.get("hour", START_HOUR))
	plots = _fix_dict(d.get("plots", {}))
	trees = _fix_dict(d.get("trees", {}))
	rocks = _fix_dict(d.get("rocks", {}))
	wflags = _fix_dict(d.get("wflags", {}))
	chickens = int(d.get("chickens", 0))
	chickens_fed = bool(d.get("fed", false))
	house_level = int(d.get("house", 0))
	day_started.emit(day)
	season_changed.emit(season_idx())
	time_changed.emit(hour)

func serialize_local() -> Dictionary:
	return {
		"v": 1, "name": player_name, "money": money, "energy": energy, "max_energy": max_energy,
		"inv": inventory, "hotbar": hotbar, "tools": tools, "tier": tool_tier,
		"qa": quests_active, "qd": quests_done, "counters": counters,
		"friend": friendships, "flags": flags, "bundles": bundles,
		"spouse": spouse, "menikah": menikah_hari,
		"played": played_seconds,
	}

func apply_local(d: Dictionary) -> void:
	player_name = str(d.get("name", "Petani"))
	money = int(d.get("money", 500))
	energy = float(d.get("energy", 100.0))
	max_energy = float(d.get("max_energy", 100.0))
	inventory = _fix_dict(d.get("inv", {}))
	hotbar = (d.get("hotbar", ["cangkul", "kaleng"]) as Array).duplicate()
	tools = _fix_dict(d.get("tools", {"cangkul": true, "kaleng": true}))
	tool_tier = _fix_dict(d.get("tier", tool_tier))
	quests_active = (d.get("qa", ["q01"]) as Array).duplicate()
	quests_done = (d.get("qd", []) as Array).duplicate()
	counters = _fix_dict(d.get("counters", {}))
	friendships = _fix_dict(d.get("friend", {}))
	flags = _fix_dict(d.get("flags", {}))
	bundles = _fix_dict(d.get("bundles", {}))
	spouse = str(d.get("spouse", ""))
	menikah_hari = int(d.get("menikah", -1))
	played_seconds = float(d.get("played", 0.0))
	money_changed.emit(money)
	energy_changed.emit(energy)
	inventory_changed.emit()
	quests_changed.emit()

func _fix_dict(d) -> Dictionary:
	if d is Dictionary:
		return (d as Dictionary).duplicate(true)
	return {}

func save_game() -> bool:
	var data := {"shared": serialize_shared(), "local": serialize_local()}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(data))
	f.close()
	return true

func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)

func load_game() -> bool:
	if not has_save():
		return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return false
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if not (parsed is Dictionary):
		return false
	apply_shared(_fix_dict(parsed.get("shared", {})))
	apply_local(_fix_dict(parsed.get("local", {})))
	return true

# ---------------------------------------------------------------------------
# Util UI
# ---------------------------------------------------------------------------
func notify(text: String, color: Color = Color.WHITE) -> void:
	notified.emit(text, color)

func current_festivals() -> Array:
	return Content.festivals_for(season_idx(), day_of_season())
