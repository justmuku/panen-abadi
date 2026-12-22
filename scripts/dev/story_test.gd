extends RefCounted
## Memainkan seluruh cerita secara otomatis: setiap misi harus terbuka, bisa
## diselesaikan lewat jalur aslinya, dan barangnya benar-benar bisa didapat.

func obtainable(id: String) -> bool:
	if Content.CROPS.has(id) or Content.FISH.has(id):
		return true
	for r in Content.RECIPES:
		if r["out"] == id:
			for k in r["bahan"]:
				if not obtainable(str(k)):
					return false
			return true
	return id in ["kayu", "batu", "besi", "emas", "permata", "pecahan", "telur", "susu", "jamur", "herbal", "kerang", "madu", "apel", "jeruk", "pakan", "beri", "buah_pinus", "kelapa", "mutiara", "kapak", "linggis", "pancing"]

func run(world: Node) -> String:
	for b in Content.BUNDLES:
		for k in b["items"]:
			if not obtainable(str(k)):
				return "bundle %s butuh %s yang tidak bisa didapat" % [b["id"], k]
	for i in 200:
		var o := GameState.daily_orders()
		if o.size() != 3:
			return "papan pesanan kosong"
		GameState.day += 1
	GameState.new_game("Uji", 4242)
	GameState.check_quests()
	var order: Array = []
	for step in 600:
		if GameState.quests_active.is_empty():
			break
		for id in Content.NPCS:
			GameState.friendships[id] = maxi(GameState.friendship(id), 1)
		var before := GameState.quests_done.size()
		var qid := GameState.current_quest() if step % 3 else str(GameState.quests_active[-1])
		var err := _solve(Story.def(qid), world)
		if err != "":
			return err
		GameState.check_quests()
		if GameState.quests_done.size() == before:
			return "misi %s tidak selesai (%s)" % [qid, GameState.quest_progress(Story.def(qid))]
		order.append(qid)
	var total := Story.ids().size()
	# misi berhati terbuka saat pertemanan naik
	for r in 6:
		for id in Content.NPCS:
			GameState.friendships[id] = 1000
		GameState.check_quests()
		for q in GameState.quests_active.duplicate():
			var e := _solve(Story.def(str(q)), world)
			if e != "":
				return e
			GameState.check_quests()
	if GameState.quests_done.size() != total:
		var miss := []
		for id in Story.ids():
			if not GameState.quests_done.has(id):
				miss.append(id)
		return "misi tidak terjangkau: %s" % [miss]
	if GameState.pages() != 7:
		return "halaman harian cuma %d" % GameState.pages()
	print("STORY OK: %d misi bisa ditamatkan" % total)
	return ""

func _give(d: Dictionary) -> String:
	for k in d:
		if not obtainable(str(k)):
			return "barang %s tidak bisa didapat" % k
		GameState.add_item(str(k), int(d[k]))
	return ""

func _solve(q: Dictionary, world: Node) -> String:
	var t = q["target"]
	var qid := str(q["id"])
	if not GameState.quests_active.has(qid):
		return ""
	for pre in ["giver", "to"]:
		if q.has(pre) and not Content.NPCS.has(q[pre]):
			return "%s: warga %s tidak ada" % [qid, q[pre]]
	for l in q.get("say", []):
		if (l as Array).size() != 2 or (l[0] != "" and not Content.NPCS.has(l[0])):
			return "%s: dialog rusak" % qid
	GameState.tracked = qid
	world.quest_target()
	match str(q["type"]):
		"talk": GameState.on_talk(str(t))
		"talk_many":
			for n in t:
				GameState.on_talk(str(n))
		"meet":
			for n in ["kadir", "rina", "siti", "bima", "dewi"]:
				GameState.on_talk(n)
		"deliver":
			var e := _give(t)
			if e != "":
				return qid + ": " + e
			if GameState.deliverable(str(q["to"])).is_empty():
				return qid + ": tidak bisa diserahkan"
			GameState.deliver_quest(qid)
		"count": GameState.bump(str(t), int(q["count"]))
		"counts":
			for k in t:
				GameState.bump(str(k), int(t[k]))
		"kinds":
			for i in int(q["count"]):
				GameState.flags["fk_%d" % i] = true
		"flag":
			if t in ["bought_seed", "slept", "axe_t2", "pick_t2", "menang_lomba", "anak_lahir", "masuk_rumah", "ganti_cat", "punya_piaraan", "punya_kuda", "main_lomba"]:
				GameState.flags[t] = true
			else:
				return "%s: flag %s tidak pernah dipasang" % [qid, t]
		"own":
			for k in t:
				if k == "cincin":
					_give({"emas": 2, "permata": 1})
					if not GameState.craft("cincin"):
						return "cincin tidak bisa dibuat"
				else:
					_give({k: 1})
		"chickens": GameState.chickens = int(q["count"])
		"cows": GameState.cows = int(q["count"])
		"visit":
			if not Content.PLACES.has(t):
				return "%s: tempat %s tidak ada" % [qid, t]
			GameState.mark_visit(qid)
		"bundle", "bundle_all":
			for b in Content.BUNDLES:
				if (t == "" or b["id"] == t) and not GameState.bundles.get(b["id"], false):
					_give(b["items"])
					GameState.deliver_bundle(str(b["id"]))
		"hearts_any":
			for id in Content.NPCS:
				GameState.friendships[id] = maxi(GameState.friendship(id), int(t) * 100)
		"money": GameState.add_money(int(q["count"]))
		"married":
			if not GameState.has_item("cincin"):
				_give({"emas": 2, "permata": 1})
				GameState.craft("cincin")
			GameState.marry("laras")
		"house": GameState.house_level = int(q["count"])
		"quests": pass
		_: return "%s: jenis %s tidak dikenal" % [qid, q["type"]]
	return ""
