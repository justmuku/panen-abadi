extends RefCounted
## Memainkan game lewat sentuhan layar tiruan: jalan, kamera, tombol aksi,
## bertani, menebang, menambang, memancing, dan jalur jalan warga.

var w: Node
var t: SceneTree

func touch(i: int, p: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = p
	e.pressed = down
	w.get_viewport().push_input(e, true)

func drag(i: int, p: Vector2, rel: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = i
	e.position = p
	e.relative = rel
	w.get_viewport().push_input(e, true)

func wait(s: float) -> void:
	await t.create_timer(s).timeout

func put(x: float, z: float, yaw: float) -> void:
	var p = w.local_player()
	p.global_position = w.at(x, z, 0.1)
	p.velocity = Vector3.ZERO
	p.busy = 0.0
	p.visual.rotation.y = yaw
	await wait(0.25)

func run(world: Node) -> String:
	w = world
	t = w.get_tree()
	var ui = w.ui
	await wait(0.4)
	ui._queue.clear()
	ui._close_chapter()
	ui.close_dialogue()
	ui.close_panel()
	GameState.hour = 9.0
	var p = w.local_player()
	var tc: TouchControls = ui.touch
	var joy := Vector2(tc.size.x * 0.15, tc.size.y * 0.75)
	# 1. jalan dengan satu jari
	await put(62, 74, 0)
	p.cam_yaw = 0.0
	var from: Vector3 = p.global_position
	touch(0, joy, true)
	drag(0, joy + Vector2(0, 90), Vector2(0, 90))
	await wait(0.9)
	if p.global_position.z - from.z < 2.5:
		return "joystick tidak menggerakkan pemain (%.2f)" % (p.global_position.z - from.z)
	# 2. jari kedua menggeser kamera sambil tetap berjalan
	var yaw: float = p.cam_yaw
	var mid := Vector2(tc.size.x * 0.65, tc.size.y * 0.45)
	touch(1, mid, true)
	drag(1, mid + Vector2(80, 0), Vector2(80, 0))
	if is_equal_approx(yaw, p.cam_yaw) or p.move_vec.length() < 0.5:
		return "kamera dan joystick tidak bisa bersamaan"
	touch(1, mid, false)
	# 3. jari kedua menekan lompat sambil jalan
	touch(2, tc._btn["jump"][0], true)
	await wait(0.1)
	if p.velocity.y < 1.0:
		return "tombol lompat tidak jalan saat joystick ditekan"
	touch(2, tc._btn["jump"][0], false)
	touch(0, joy, false)
	await wait(0.8)
	if p.move_vec != Vector2.ZERO:
		return "joystick tidak berhenti saat dilepas"
	# 4. bertani lewat tombol aksi
	GameState.energy = 100.0
	GameState.plots.erase("20")
	w.refresh_plots()
	var c: Vector2 = w.plot_position(20)
	for step in ["Cangkul", "Tanam", "Siram"]:
		if step == "Siram":
			GameState.plots["20"]["w"] = 0   # kalau hari ini hujan, tanahnya sudah basah
			w.refresh_plots()
		await put(c.x, c.y + 1.1, PI)
		if step == "Tanam":
			GameState.add_item("benih_kentang", 1)
			await wait(0.2)
		if str(w.target.get("label", "")) != step:
			return "aksi petak salah: %s, harusnya %s" % [w.target.get("label", "-"), step]
		touch(3, tc._btn["action"][0], true)
		touch(3, tc._btn["action"][0], false)
		await wait(1.0)
	var pl: Dictionary = GameState.plots.get("20", {})
	if str(pl.get("c", "")) != "kentang" or int(pl.get("w", 0)) != 1:
		return "bertani lewat tombol gagal: %s" % pl
	pl["r"] = 1
	w.refresh_plots()
	await put(c.x, c.y + 1.1, PI)
	var had := GameState.count_item("kentang")
	w.do_action()
	await wait(0.9)
	if GameState.count_item("kentang") <= had:
		return "panen gagal"
	# tanaman mati bisa dibersihkan
	GameState.plots["20"] = {"c": "kentang", "g": 2, "w": 0, "r": -1}
	w.refresh_plots()
	await put(c.x, c.y + 1.1, PI)
	w.do_action()
	await wait(0.9)
	if str(GameState.plots["20"]["c"]) != "":
		return "tanaman mati tidak bisa dibersihkan"
	# 5. tahan tombol untuk menebang sampai tumbang
	GameState.add_item("kapak", 1)
	GameState.add_item("linggis", 1)
	var tr := -1
	for i in w.tree_pos.size():
		var q: Vector3 = w.tree_pos[i]
		if q.x > -40 and absf(q.y) < 1.0 and w.terrain.slope(q.x, q.z) < 0.2:
			tr = i
			break
	var tp: Vector3 = w.tree_pos[tr]
	await put(tp.x, tp.z + 1.4, PI)
	if str(w.target.get("kind", "")) != "tree":
		return "pohon tidak terdeteksi: %s" % w.target
	touch(4, tc._btn["action"][0], true)
	await wait(3.2)
	touch(4, tc._btn["action"][0], false)
	if int(GameState.trees[str(tr)]["a"]) != 0 or GameState.count_item("kayu") < 13:
		return "menebang dengan menahan tombol gagal"
	# 6. sungai tidak bisa diseberangi, tepinya bisa dipancingi
	await put(-50.5, 34, -PI / 2)
	p.move_vec = Vector2.ZERO
	p.cam_yaw = PI / 2
	touch(0, joy, true)
	drag(0, joy + Vector2(0, -90), Vector2(0, -90))
	await wait(2.5)
	touch(0, joy, false)
	if p.global_position.x < -57.5:
		return "pemain bisa masuk sungai (x=%.1f)" % p.global_position.x
	GameState.add_item("pancing", 1)
	GameState.energy = 100.0
	p.visual.rotation.y = -PI / 2
	await wait(0.3)
	if str(w.target.get("kind", "")) != "fish":
		return "tepi sungai tidak bisa dipancingi (x=%.1f, %s)" % [p.global_position.x, w.target]
	w.do_action()
	await wait(0.8)
	w.fishing["t"] = 0.0
	await wait(0.15)
	touch(5, mid, true)
	touch(5, mid, false)
	if str(w.fishing.get("state", "")) != "reel":
		return "umpan tidak bisa disambar: %s" % w.fishing
	for i in 5:
		if w.fishing.is_empty():
			break
		ui._reel_t = ui._reel_zone + ui._reel_w * 0.5
		touch(5, mid, true)
		touch(5, mid, false)
	if int(GameState.counters.get("fish_total", 0)) != 1 or p.frozen:
		return "memancing tidak selesai"
	# 7. dialog: bicara, lanjut, tutup
	GameState.new_game("Uji", GameState.world_seed)
	GameState.check_quests()
	await wait(0.4)
	ui._queue.clear()
	ui._close_chapter()
	w.talk_to_npc("kadir")
	for i in 14:
		ui._advance()
	if ui.dialogue_open:
		ui.close_dialogue()
	await wait(0.2)
	if not GameState.quests_done.has("q01") or p.frozen:
		return "misi pertama tidak selesai lewat dialog"
	# 8. semua tujuan jadwal warga harus bisa dicapai
	for id in NPCActor.SCHEDULE:
		var home: Array = Content.NPCS[id]["home"]
		var a := Vector2(home[0], home[1])
		for s in NPCActor.SCHEDULE[id]:
			var b := Vector2(s[1], s[2])
			# dermaga punya lantai sendiri di atas laut
			if (b.y < 100.0 and w.terrain.slope(b.x, b.y) > 0.4) or (a.y < 100.0 and w.terrain.slope(a.x, a.y) > 0.4):
				return "%s berdiri di tebing: %s" % [id, b]
			var path: PackedVector2Array = w.find_path(a, b)
			if path.size() < 2 and a.distance_to(b) > 4.0:
				return "jalur %s ke %s buntu" % [id, b]
			for q in path:
				if w.terrain.is_water(q.x, q.y):
					return "%s berjalan di air %s" % [id, q]
			a = b
	for id in Content.PLACES:
		if id in ["kuil", "hutan", "pulau", "puncak"]:
			continue
		var pc: Array = Content.PLACES[id]
		if w.find_path(Vector2(62, 68) if pc[1] > -60.0 else Vector2(-86, 14), Vector2(pc[1], minf(pc[2], 103.0))).size() < 2:
			return "tempat %s tidak terjangkau" % id
	# 9. pulau: tanpa perahu tidak ada penyeberangan, sesudahnya bolak-balik
	GameState.wflags.erase("perahu")
	await put(18, 117.5, 0)
	p.global_position.y = 0.3
	await wait(0.3)
	if str(w.target.get("kind", "")) == "boat":
		return "perahu bisa dinaiki sebelum diperbaiki"
	GameState.wflags["perahu"] = true
	w._update_barriers()
	await wait(0.3)
	if str(w.target.get("kind", "")) != "boat":
		return "perahu tidak bisa dinaiki: %s" % w.target
	for isle in [true, false]:
		w.sail(isle)
		await wait(0.9)
		if w._on_isle(p.global_position) != isle or p.global_position.y < -0.5 or w.cutscene != "" or p.frozen:
			return "berlayar gagal (%s): %s" % [isle, p.global_position]
	if w.find_path(Vector2(45, 150), Vector2(64, 182)).size() < 4 or w.find_path(Vector2(-94, -26), Vector2(-150, -65)).size() < 8:
		return "jalan pulau atau hutan pinus buntu"
	if w.water_kind(Vector3(-150, 0, -78)) != "danau" or not w.terrain.is_water(-158, -84) or w.terrain.is_water(48, 165) or not w.terrain.is_water(30, 130):
		return "danau atau pulau salah bentuk"
	for where in ["danau", "pulau", "laut", "sungai"]:
		w._pick_fish(where)
	var have := {}
	for i in w.forage_nodes:
		have[w.forage_nodes[i][1]] = true
	for it in ["beri", "buah_pinus", "kelapa", "jamur", "kerang"]:
		if not have.has(it):
			return "%s tidak tumbuh di mana pun" % it
	# 10. masuk bangunan, menghias, tidur di dalam, lalu keluar
	GameState.hour = 10.0
	for id in ["toko", "balai", "rumah"]:
		var dp: Vector3 = w.DOORS[id]
		await put(dp.x, dp.z, PI)
		if str(w.target.get("label", "")) != "Masuk" and id != "toko":
			return "pintu %s tidak terdeteksi: %s" % [id, w.target]
		w.enter_room(id)
		await wait(0.5)
		if w.inside != id or p.global_position.y < -0.3 or p.frozen:
			return "gagal masuk %s (%s)" % [id, p.global_position]
		if str(w.target.get("kind", "")) != "door":
			return "pintu keluar %s tidak terdeteksi: %s" % [id, w.target]
		if id == "toko" and not w.npcs["rina"].room:
			return "Rina tidak ada di toko pada jam buka"
		if id != "rumah":
			# keluar lewat tombol di layar, dari tengah ruangan
			p.global_position.z -= 2.0
			await wait(0.2)
			if not tc._shown("exit"):
				return "tombol Keluar tidak tampil di %s" % id
			touch(7, tc._btn["exit"][0], true)
			touch(7, tc._btn["exit"][0], false)
			await wait(0.5)
			if w.inside != "" or absf(p.global_position.z - dp.z) > 2.0:
				return "gagal keluar dari %s" % id
	GameState.furni = []
	for fid in Furni.LIST:
		GameState.add_item(fid, 1)
	var hr: Interior = w.rooms["rumah"]
	var n_ok := 0
	for fid in ["fr_kursi", "fr_karpet", "fr_lukisan", "fr_perapian"]:
		w.start_piece(fid)
		for spot in [Vector2(-0.5, 0.8), Vector2(1.2, 0.2), Vector2(-1.0, -0.6), Vector2(1.8, 0.8), Vector2(0.4, -0.8), Vector2(-2.0, 1.4)]:
			p.global_position = hr.position + Vector3(spot.x, 0.05, spot.y)
			await wait(0.2)
			if str(w.target.get("kind", "")) == "place":
				break
		w.rotate_piece()
		await wait(0.2)
		w.do_action()
		await wait(0.15)
		if w.placing.is_empty():
			n_ok += 1
		else:
			w.cancel_piece()
	if n_ok < 3 or GameState.furni.size() != n_ok or hr.pieces.size() != n_ok:
		return "menghias gagal: %d perabot terpasang" % n_ok
	var had_k := GameState.count_item(str(GameState.furni[0][0]))
	w.lift_piece(0)
	w.cancel_piece()
	if GameState.count_item(str(["fr_kursi"][0])) != 1 or had_k != 0 or GameState.furni.size() != n_ok - 1:
		return "mengangkat perabot gagal"
	for lv in [1, 2, 3, 0]:
		GameState.house_level = lv
		w._grow_room()
	GameState.hour = 18.0
	w.open_bed_menu()
	await wait(0.1)
	var day0 := GameState.day
	w.handle_cmd("sleep")
	await wait(0.4)
	if GameState.day != day0 + 1 or w.inside != "rumah" or p.global_position.z > -400.0:
		return "tidur di dalam rumah gagal"
	w.exit_room()
	await wait(0.4)
	# 11. suara: semua berkas ada, dan aksi tadi benar-benar berbunyi
	for tn in Suara.TRACKS:
		if not ResourceLoader.exists("res://assets/suara/lagu_%s.ogg" % tn):
			return "lagu %s tidak ada" % tn
	for sn in ["cangkul", "siram", "tebang", "tumbang", "cebur", "umpan", "dapat_ikan", "ambil", "pintu", "taruh", "tidur", "pagi", "lompat"]:
		if not Suara.played.has(sn):
			return "aksi %s tidak bersuara" % sn
	for sn in Suara.played:
		if not ResourceLoader.exists("res://assets/suara/sfx_%s.wav" % sn):
			return "berkas suara %s tidak ada" % sn
	for spot in [[Vector3(-10, 0.2, 12), 10.0, "semi"], [Vector3(-10, 0.2, 12), 21.0, "malam"], [Vector3(47, 0.6, 165), 10.0, "pulau"]]:
		GameState.day = 2
		GameState.hour = spot[1]
		p.global_position = spot[0]
		w._soundscape(p)
		if Suara.current() != spot[2]:
			return "lagu salah: %s, harusnya %s" % [Suara.current(), spot[2]]
	# 12. piaraan dan kuda
	GameState.pet = {"k": "kucing_oren", "n": "Oyen", "love": 0}
	GameState.horse = {"n": "Guntur"}
	GameState.hour = 10.0
	await put(20, 99.7, 0)   # jalan pantai: selalu bebas pohon dan batu
	await wait(0.6)
	if w.pet_node == null or w.horse_node == null:
		return "piaraan atau kuda tidak muncul"
	await put(26, 99.4, 0)
	await wait(1.8)
	if w.pet_node.global_position.distance_to(p.global_position) > 3.5:
		return "piaraan tidak mengikuti (%.1f m)" % w.pet_node.global_position.distance_to(p.global_position)
	w.pet_action()
	if int(GameState.pet["love"]) != 1 or int(GameState.counters.get("elus", 0)) < 1:
		return "mengelus piaraan tidak tercatat"
	await wait(1.2)
	if not w.can_ride() or w.ride_label() != "Panggil":
		return "tombol kuda tidak muncul"
	w.ride_button()
	for i in 30:
		await wait(0.2)
		if w.ride_label() == "Naik":
			break
	if w.ride_label() != "Naik":
		return "kuda tidak datang saat dipanggil"
	w.ride_button()
	p.cam_yaw = -PI / 2
	var h0: Vector3 = p.global_position
	touch(0, joy, true)
	drag(0, joy + Vector2(0, -90), Vector2(0, -90))
	await wait(1.6)
	touch(0, joy, false)
	if p.mount == null or p.global_position.distance_to(h0) < 9.0:
		var dekat := []
		for q in w.tree_pos + w.rock_pos:
			if Vector2(q.x - p.global_position.x, q.z - p.global_position.z).length() < 2.0:
				dekat.append(q)
		return "menunggang terlalu lambat (%.1f m, di %s, halangan %s)" % [p.global_position.distance_to(h0), p.global_position, dekat]
	w.enter_room("rumah")
	await wait(0.4)
	if p.mount != null or w.inside != "rumah" or w.can_ride():
		return "kuda ikut masuk rumah"
	w.exit_room()
	await wait(0.4)
	# 13. festival: warga berkumpul, tiga lomba bisa dimainkan sampai habis
	GameState.day = 13
	GameState.hour = 10.0
	for id in w.npcs:
		w.npcs[id].reset_day()
	await wait(1.0)
	if not w.festival_marker.visible or w.npcs["togar"].global_position.distance_to(w.at(-10, 10)) > 8.0:
		return "warga jauh tidak datang ke festival"
	await put(-10, 13.2, PI)
	w.use_festival()
	ui.close_dialogue()
	for fid in ["f_bunga", "f_panas", "f_lomba"]:
		w.start_game(fid)
		var g: MiniGame = w.game
		g.t = 1.0
		touch(6, Vector2(300, 300), true)
		if g.state != "main" or not ui.blocks_game():
			return "lomba %s tidak mulai" % fid
		var guard := 0
		while g.state == "main" and guard < 4000:
			guard += 1
			match g.kind:
				"tangkap":
					var best := 0.5
					var by := -1.0
					for th in g._things:
						if th[1] > by and th[1] < 0.8 and th[3] != "batu":
							by = th[1]
							best = th[0]
					g._x = best
				"kentongan":
					for nn in g._things:
						if nn[2] == 0 and absf(nn[0] - g.t) < 0.03:
							g._strike(nn[1])
				"karung":
					if guard % 8 == 0:
						g._hop_side((guard / 8) % 2)
			g._process(0.02)
		if g.state != "hasil" or g.medal < 2:
			return "lomba %s tidak bisa dimenangkan (nilai %d, medali %d)" % [fid, g.score, g.medal]
		g.t = 1.0
		touch(6, Vector2(300, 300), true)
		await wait(0.1)
		if w.cutscene != "" or p.frozen:
			return "layar terkunci setelah lomba %s" % fid
	if not GameState.flags.has("main_lomba") or int(GameState.counters.get("medali", 0)) < 3:
		return "hadiah lomba tidak tercatat"
	GameState.day = 14
	await wait(0.5)
	if w.festival_marker.visible:
		return "hiasan festival tidak dibereskan"
	print("PLAY OK: sentuhan, bertani, menebang, memancing, dialog, dan jalur warga")
	return ""
