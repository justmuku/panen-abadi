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
signal story(lines: Array)            # dialog cerita yang harus ditampilkan UI
signal quest_done_fx(title: String, money: int)
signal chapter_started(ch: int)
signal item_gained(id: String, n: int)

const SAVE_PATH := "user://save_panen_abadi.json"
var hour_seconds := 38.0   # detik nyata per 1 jam game (satu hari sekitar 11 menit)
const START_HOUR := 6.0
const END_HOUR := 24.0
const DAYS_PER_SEASON := 28
const HOTBAR_SIZE := 8
const SETTINGS_PATH := "user://pengaturan.cfg"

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
var quest_base := {}         # id misi -> salinan penghitung saat misi dimulai
var quest_talked := {}       # id misi -> [npc]
var tracked := ""            # misi yang diikuti panah
var pet := {}                # {k: jenis, n: nama, love: 0..10}
var horse := {}              # {n: nama}
var daily := {}              # catatan yang dihapus tiap hari

# --- Bersama (dunia, sinkron di multiplayer) ---
var plots := {}              # str(idx) -> {c,g,w,r}
var trees := {}              # str(idx) -> {a: alive, rd: respawn_day}
var rocks := {}              # str(idx) -> {a, rd, t: tier}
var wflags := {}
var chickens := 0
var chickens_fed := false
var house_level := 0
var cows := 0
var cows_fed := false
var furni: Array = []         # perabot terpasang: [id, x, z, putaran]
var wall_style := 0
var floor_style := 0

# --- Pengaturan perangkat ---
var settings := {"sens": 1.0, "quality": 1, "shake": true, "follow": true, "ui": 1.0, "lefty": false, "shadow": true, "musik": 0.7, "efek": 0.8}

var _last_tick := -1

func _ready() -> void:
	_setup_input()
	settings["shadow"] = not Boot.mobile()
	load_settings()

func load_settings() -> void:
	var cf := ConfigFile.new()
	if cf.load(SETTINGS_PATH) == OK:
		for k in settings.keys():
			settings[k] = cf.get_value("main", k, settings[k])
		hour_seconds = float(cf.get_value("main", "hour_seconds", hour_seconds))

func save_settings() -> void:
	var cf := ConfigFile.new()
	for k in settings:
		cf.set_value("main", k, settings[k])
	cf.set_value("main", "hour_seconds", hour_seconds)
	cf.save(SETTINGS_PATH)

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

# Waktu berjalan halus di semua perangkat; host mengoreksi client berkala.
# Mengembalikan true kalau sudah tengah malam.
func tick(delta: float) -> bool:
	hour = minf(END_HOUR, hour + delta / hour_seconds)
	var t := int(hour * 6.0)
	if t != _last_tick:
		_last_tick = t
		time_changed.emit(hour)
	return hour >= END_HOUR

func weather_kind(d: int = -1) -> String:
	if d < 0:
		d = day
	var sk: String = Content.SEASON_KEYS[int((d - 1) / DAYS_PER_SEASON) % 4]
	if d == 1 or not Content.festivals_for(int((d - 1) / DAYS_PER_SEASON) % 4, ((d - 1) % DAYS_PER_SEASON) + 1).is_empty():
		return "clear"
	var h: int = abs(hash(str(world_seed) + "_" + str(d))) % 100
	match sk:
		"winter": return "snow" if h < 60 else "clear"
		"spring": return "rain" if h < 28 else "clear"
		"autumn": return "rain" if h < 32 else "clear"
	return "rain" if h < 12 else "clear"

func set_hour(h: float) -> void:
	hour = h
	time_changed.emit(hour)

func advance_day_from_host() -> void:
	day += 1
	hour = START_HOUR
	_apply_plot_growth()
	new_day_local()
	chickens_fed = false
	cows_fed = false
	day_started.emit(day)
	season_changed.emit(season_idx())

# Bagian hari baru yang berlaku untuk tiap pemain (host maupun client).
func new_day_local() -> void:
	daily = {}
	flags["slept"] = true
	if day_of_season() == 1:
		counters["harvest_season"] = 0
	_recover_energy()
	_collect_animals()
	_pet_gift()
	_check_marriage_child()
	check_quests()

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
		if str(crop["season"]) != "any" and str(crop["season"]) != sk and int(key) < Content.GREENHOUSE_FROM:
			p["r"] = -1
			continue
		if int(p.get("r", 0)) == -1:
			continue
		if int(p.get("w", 0)) == 1:
			# berkat sungai: tumbuh ekstra tiap dua hari
			var g := int(p.get("g", 0)) + 1 + (bonus if day % 2 == 0 else 0)
			p["g"] = g
			if g >= int(crop["days"]):
				p["r"] = 1
		p["w"] = 1 if weather_kind() == "rain" and int(key) < Content.GREENHOUSE_FROM else 0
	# respawn pohon & batu
	for key in trees.keys():
		var t: Dictionary = trees[key]
		if int(t.get("a", 1)) == 0 and day >= int(t.get("rd", 0)):
			t["a"] = 1
	for key in rocks.keys():
		var r: Dictionary = rocks[key]
		if int(r.get("a", 1)) == 0 and day >= int(r.get("rd", 0)):
			r["a"] = 1

func _collect_animals() -> void:
	if chickens > 0 and chickens_fed:
		var n := mini(chickens, 8)
		add_item("telur", n)
		notify("Ayammu bertelur x%d!" % n, Color(0.95, 0.9, 0.6))
	if cows > 0 and cows_fed:
		add_item("susu", cows)
		notify("Susu segar x%d!" % cows, Color(0.95, 0.95, 1.0))

## Piaraan yang sayang kadang membawa oleh-oleh di pagi hari
func _pet_gift() -> void:
	if pet.is_empty() or randf() > 0.08 * float(pet.get("love", 0)):
		return
	var cat: bool = str(pet["k"]).begins_with("kucing")
	var g: String = (["teri", "mujair", "herbal", "kerang"] if cat else ["kayu", "jamur", "beri", "besi"]).pick_random()
	add_item(g, 1)
	notify("%s membawakanmu %s!" % [pet["n"], Content.item_name(g)], Color(1.0, 0.9, 0.7))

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
	# rumah yang nyaman memberi tenaga tambahan di pagi hari
	energy = max_energy + mini(furni.size(), 20)
	energy_changed.emit(energy)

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
	energy = maxf(energy, minf(max_energy, energy + amount))
	energy_changed.emit(energy)

# ---------------------------------------------------------------------------
# Inventori
# ---------------------------------------------------------------------------
func add_item(id: String, n: int = 1) -> void:
	inventory[id] = int(inventory.get(id, 0)) + n
	if not hotbar.has(id) and not id.begins_with("fr_"):
		var free := hotbar.find("")
		if free >= 0:
			hotbar[free] = id
		elif hotbar.size() < HOTBAR_SIZE:
			hotbar.append(id)
	inventory_changed.emit()
	item_gained.emit(id, n)

func remove_item(id: String, n: int = 1) -> bool:
	var have := int(inventory.get(id, 0))
	if have < n:
		return false
	if have - n <= 0:
		inventory.erase(id)
		var at := hotbar.find(id)
		if at >= 0:
			hotbar[at] = ""   # slot lain tidak bergeser
	else:
		inventory[id] = have - n
	inventory_changed.emit()
	return true

## Taruh barang di slot; kalau sudah ada di slot lain, keduanya bertukar.
func set_hotbar(slot: int, id: String) -> void:
	while hotbar.size() < HOTBAR_SIZE:
		hotbar.append("")
	var old := hotbar.find(id)
	if old >= 0:
		hotbar[old] = hotbar[slot]
	hotbar[slot] = id
	inventory_changed.emit()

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
	return clampi(friendship(id) / 100, 0, 10)

func add_friend(id: String, pts: int) -> void:
	var before := friendship(id)
	friendships[id] = clampi(before + pts, 0, 1000)
	if hearts(id) > before / 100:
		Suara.sfx("hati")
		notify("Hatimu dengan %s naik: %d hati" % [Content.NPCS[id]["name"], hearts(id)], Color(1.0, 0.55, 0.7))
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
# Misi (isi cerita ada di story.gd)
# ---------------------------------------------------------------------------
var _checking := false

func quest_def(qid: String) -> Dictionary:
	return Story.def(qid)

func activate_chain() -> bool:
	var changed := false
	for qid in Story.ids():
		if quests_done.has(qid) or quests_active.has(qid):
			continue
		var q := Story.def(qid)
		var ok := true
		for pre in q["prereq"]:
			if not quests_done.has(pre):
				ok = false
				break
		if ok and q.has("hearts") and hearts(str(q["giver"])) < int(q["hearts"]):
			ok = false
		if ok:
			_start_quest(qid)
			changed = true
	return changed

func _start_quest(qid: String) -> void:
	var q := Story.def(qid)
	quests_active.append(qid)
	quest_base[qid] = counters.duplicate() if not q.get("total", false) else {}
	if q.has("on_open"):
		flags[str(q["on_open"])] = true
	var ch := int(q["ch"])
	if ((ch >= 1 and ch <= 10) or ch >= 12) and not flags.has("ch_%d" % ch):
		flags["ch_%d" % ch] = true
		chapter_started.emit(ch)
	elif ch == 0:
		notify("%s punya permintaan: %s" % [Content.NPCS[q["giver"]]["name"], q["title"]], Color(0.75, 0.9, 1.0))

func check_quests() -> void:
	if _checking:
		return
	_checking = true
	for guard in 40:
		var changed := activate_chain()
		for qid in quests_active.duplicate():
			var q := Story.def(str(qid))
			if q.is_empty():
				quests_active.erase(qid)
				changed = true
			elif not str(q["type"]) in ["talk", "talk_many", "deliver"] and _quest_ready(q):
				_complete_quest(str(qid))
				changed = true
		if not changed:
			break
	_checking = false
	quests_changed.emit()

## [punya, butuh] untuk ditampilkan
func quest_progress(q: Dictionary) -> Array:
	var qid := str(q["id"])
	var target = q["target"]
	var need := int(q["count"])
	match str(q["type"]):
		"talk":
			return [1 if (quest_talked.get(qid, []) as Array).has(target) else 0, 1]
		"talk_many":
			var n := 0
			for id in target:
				if (quest_talked.get(qid, []) as Array).has(id):
					n += 1
			return [n, (target as Array).size()]
		"meet":
			var m := 0
			for id in Content.NPCS:
				if flags.has("talk_" + str(id)):
					m += 1
			return [m, need]
		"flag": return [1 if flags.has(str(target)) else 0, 1]
		"wflag": return [1 if wflags.has(str(target)) else 0, 1]
		"visit": return [1 if flags.has("visit_" + qid) else 0, 1]
		"deliver":
			var have := 0
			var total := 0
			for k in target:
				total += int(target[k])
				have += mini(count_item(str(k)), int(target[k]))
			return [have, total]
		"count": return [_since(qid, str(target)), need]
		"counts":
			var h := 0
			var t := 0
			for k in target:
				t += int(target[k])
				h += mini(_since(qid, str(k)), int(target[k]))
			return [h, t]
		"kinds":
			var c := 0
			for k in flags:
				if str(k).begins_with(str(target)):
					c += 1
			return [c, need]
		"own":
			var o := 0
			for k in target:
				if has_item(str(k)):
					o += 1
			return [o, (target as Array).size()]
		"chickens": return [chickens, need]
		"cows": return [cows, need]
		"bundle": return [1 if bool(bundles.get(str(target), false)) else 0, 1]
		"bundle_all":
			var b := 0
			for bd in Content.BUNDLES:
				if bool(bundles.get(str(bd["id"]), false)):
					b += 1
			return [b, Content.BUNDLES.size()]
		"hearts_any":
			var f := 0
			for id in Content.NPCS:
				if hearts(str(id)) >= int(target):
					f += 1
			return [f, need]
		"money": return [money, need]
		"married": return [1 if spouse != "" else 0, 1]
		"house": return [house_level, need]
		"quests":
			var d := 0
			for id in target:
				if quests_done.has(id):
					d += 1
			return [d, (target as Array).size()]
	return [0, 1]

func _since(qid: String, key: String) -> int:
	return int(counters.get(key, 0)) - int((quest_base.get(qid, {}) as Dictionary).get(key, 0))

func _quest_ready(q: Dictionary) -> bool:
	var p := quest_progress(q)
	return int(p[0]) >= int(p[1])

## Dipanggil saat bicara dengan warga. Mengembalikan baris cerita dari misi yang selesai.
func on_talk(npc: String) -> Array:
	var first := not flags.has("talk_" + npc)
	flags["talk_" + npc] = true
	if first:
		counters["meet"] = int(counters.get("meet", 0)) + 1
	var lines: Array = []
	for qid in quests_active.duplicate():
		var q := Story.def(str(qid))
		if q.is_empty():
			continue
		var t := str(q["type"])
		if (t == "talk" and str(q["target"]) == npc) or (t == "talk_many" and (q["target"] as Array).has(npc)):
			var arr: Array = quest_talked.get(qid, [])
			if not arr.has(npc):
				arr.append(npc)
			quest_talked[qid] = arr
			if _quest_ready(q):
				lines.append_array(q.get("say", []))
				_complete_quest(str(qid), false)
				break   # satu cerita per percakapan
	check_quests()
	return lines

func deliverable(npc: String) -> Array:
	var out: Array = []
	for qid in quests_active:
		var q := Story.def(str(qid))
		if not q.is_empty() and str(q["type"]) == "deliver" and str(q["to"]) == npc:
			out.append(q)
	return out

func deliver_quest(qid: String) -> Array:
	var q := Story.def(qid)
	if not quests_active.has(qid) or not _quest_ready(q):
		return []
	for k in q["target"]:
		remove_item(str(k), int(q["target"][k]))
	_complete_quest(qid, false)
	add_friend(str(q["to"]), 60)
	check_quests()
	return q.get("say", [])

func mark_visit(qid: String) -> void:
	flags["visit_" + qid] = true
	check_quests()

## Misi yang ditampilkan di layar: pilihan pemain, atau misi utama pertama.
func current_quest() -> String:
	if tracked != "" and quests_active.has(tracked):
		return tracked
	var best := ""
	var best_ch := 99
	for qid in quests_active:
		var q := Story.def(str(qid))
		if q.is_empty() or q.get("side", false):
			continue
		var ch := int(q["ch"])
		if ch >= 1 and ch <= 10 and ch < best_ch:
			best_ch = ch
			best = str(qid)
	if best == "" and not quests_active.is_empty():
		best = str(quests_active[0])
	return best

func _complete_quest(qid: String, tell: bool = true) -> void:
	quests_active.erase(qid)
	quests_done.append(qid)
	quest_base.erase(qid)
	quest_talked.erase(qid)
	if tracked == qid:
		tracked = ""
	var q := Story.def(qid)
	var rm := int(q["rm"])
	if rm > 0:
		add_money(rm)
	for k in q["ri"]:
		add_item(str(k), int(q["ri"][k]))
	if q.has("energy"):
		max_energy += float(q["energy"])
		energy = minf(max_energy, energy + float(q["energy"]))
		energy_changed.emit(energy)
		notify("Energi maksimum +%d" % int(q["energy"]), Color(0.7, 1.0, 0.6))
	if q.has("page"):
		flags["page_%d" % int(q["page"])] = true
		notify("Halaman buku harian ke-%d ditemukan (%d/7)" % [int(q["page"]), pages()], Color(1.0, 0.9, 0.6))
	if q.has("unlock"):
		flags[str(q["unlock"])] = true
		if str(q["unlock"]) == "dapur":
			notify("Dapur & Kerajinan terbuka! Buka lewat Tas.", Color(0.7, 1.0, 0.6))
	if q.has("wunlock"):
		var wk := str(q["wunlock"])
		if not wflags.has(wk):
			if MultiplayerManager.is_authority():
				wflags[wk] = true
				MultiplayerManager.broadcast_wflag(wk)
			else:
				MultiplayerManager.request_wflag(wk)
	quest_done_fx.emit(str(q["title"]), rm)
	if tell and q.has("say"):
		story.emit(q["say"])

func pages() -> int:
	var n := 0
	for i in range(1, 8):
		if flags.has("page_%d" % i):
			n += 1
	return n

# ---------------------------------------------------------------------------
# Papan pesanan harian: tiga permintaan baru tiap pagi, tanpa akhir
# ---------------------------------------------------------------------------
func daily_orders() -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = world_seed * 31 + day * 977
	var pool: Array = ["telur", "kayu", "batu", "jamur", "herbal"]
	pool.append_array(Content.seeds_for_season(season_key()))
	if flags.has("dapur"):
		pool.append_array(["sup", "bubur", "ramuan"])
	if has_item("pancing"):
		pool.append_array(["teri", "kembung", "mujair", "lele", "kerang"])
	if wflags.has("tambang"):
		pool.append("besi")
	if cows > 0:
		pool.append_array(["susu", "keju"])
	if quests_done.has("w02"):
		pool.append_array(["beri", "buah_pinus", "wader", "selai"])
	if quests_done.has("i05"):
		pool.append_array(["kelapa", "baronang"])
	if quests_done.has("w08"):
		pool.append("kopi")
	if quests_done.has("i09"):
		pool.append("nanas")
	var out: Array = []
	var ids: Array = Content.NPCS.keys().filter(func(n): return not n in Content.FAR_NPCS or flags.has("talk_" + n))
	for i in 3:
		var item: String = pool.pop_at(rng.randi() % pool.size())
		var price := Content.sell_price(item)
		var n := rng.randi_range(2, 4)
		if price < 30:
			n = rng.randi_range(4, 9)
		elif price > 90:
			n = rng.randi_range(1, 2)
		out.append({"i": i, "npc": ids[rng.randi() % ids.size()], "item": item, "n": n, "rm": int(price * n * 1.6) + 60})
	return out

func fill_order(i: int) -> bool:
	var o: Dictionary = daily_orders()[i]
	if daily.has("order_%d" % i) or not remove_item(str(o["item"]), int(o["n"])):
		return false
	daily["order_%d" % i] = true
	add_money(int(o["rm"]))
	add_friend(str(o["npc"]), 30)
	notify("Pesanan %s selesai! +%dg" % [Content.NPCS[o["npc"]]["name"], int(o["rm"])], Color(1.0, 0.9, 0.4))
	bump("orders", 1)
	return true

func craft(rid: String) -> bool:
	for r in Content.RECIPES:
		if str(r["id"]) != rid:
			continue
		if str(r["unlock_flag"]) != "" and not flags.has(str(r["unlock_flag"])):
			return false
		for k in r["bahan"]:
			if not has_item(str(k), int(r["bahan"][k])):
				return false
		for k in r["bahan"]:
			remove_item(str(k), int(r["bahan"][k]))
		add_item(str(r["out"]), int(r["count"]))
		if Content.item_energy(str(r["out"])) > 0:
			bump("cook_total", 1)
		check_quests()
		return true
	return false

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
		notify("Bundle '%s' selesai! +%dg" % [b["name"], b["rm"]], Color(0.6, 1.0, 0.7))
	check_quests()
	return true

# ---------------------------------------------------------------------------
# Nikah & hadiah
# ---------------------------------------------------------------------------
func marry(npc_id: String) -> void:
	if spouse != "" or not has_item("cincin") or not remove_item("cincin", 1):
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
	daily["gift_" + npc_id] = true
	var pts: int = [4, 25, 60][taste]
	add_friend(npc_id, pts)
	counters["gift_total"] = int(counters.get("gift_total", 0)) + 1
	if Content.NPCS[npc_id]["romance"]:
		bump("gift_romance", 1)
	check_quests()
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
	hotbar = ["cangkul", "kaleng", "", "", "", "", "", ""]
	selected_slot = 0
	tools = {"cangkul": true, "kaleng": true}
	tool_tier = {"cangkul": 1, "kaleng": 1, "kapak": 1, "linggis": 1}
	quests_active = []
	quest_base = {}
	quest_talked = {}
	tracked = ""
	daily = {}
	pet = {}
	horse = {}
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
	cows = 0
	cows_fed = false
	furni = []
	wall_style = 0
	floor_style = 0
	played_seconds = 0.0
	pending_heart_event = ""
	quests_changed.emit()
	money_changed.emit(money)
	inventory_changed.emit()

func serialize_shared() -> Dictionary:
	return {
		"v": 1, "seed": world_seed, "day": day, "hour": hour,
		"plots": plots, "trees": trees, "rocks": rocks, "wflags": wflags,
		"chickens": chickens, "fed": chickens_fed, "house": house_level, "cows": cows, "cfed": cows_fed,
		"furni": furni, "wall": wall_style, "floor": floor_style,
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
	cows = int(d.get("cows", 0))
	cows_fed = bool(d.get("cfed", false))
	furni = (d.get("furni", []) as Array).duplicate(true)
	wall_style = int(d.get("wall", 0))
	floor_style = int(d.get("floor", 0))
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
		"played": played_seconds, "qb": quest_base, "qt": quest_talked, "track": tracked, "daily": daily, "pet": pet, "horse": horse,
	}

func apply_local(d: Dictionary) -> void:
	player_name = str(d.get("name", "Petani"))
	money = int(d.get("money", 500))
	energy = float(d.get("energy", 100.0))
	max_energy = float(d.get("max_energy", 100.0))
	inventory = _fix_dict(d.get("inv", {}))
	hotbar = (d.get("hotbar", ["cangkul", "kaleng"]) as Array).duplicate()
	while hotbar.size() < HOTBAR_SIZE:
		hotbar.append("")
	hotbar.resize(HOTBAR_SIZE)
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
	quest_base = _fix_dict(d.get("qb", {}))
	quest_talked = _fix_dict(d.get("qt", {}))
	tracked = str(d.get("track", ""))
	daily = _fix_dict(d.get("daily", {}))
	pet = _fix_dict(d.get("pet", {}))
	horse = _fix_dict(d.get("horse", {}))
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
	# tulis ke berkas sementara dulu supaya save lama aman kalau HP mati di tengah jalan
	var tmp := SAVE_PATH + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(data))
	f.close()
	return DirAccess.rename_absolute(tmp, SAVE_PATH) == OK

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
