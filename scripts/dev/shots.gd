extends Node
## Alat pengembang: ambil gambar dari beberapa sudut. Pakai: godot --path . -- --shots <folder> [nama,nama]

var dir := ""
var only: PackedStringArray = []

func snap(n: String, wait: float = 0.6) -> void:
	await get_tree().create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	print("STAT %s draw=%d prim=%d" % [n, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, n])

func want(n: String) -> bool:
	return only.is_empty() or only.has(n)

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var i := a.find("--shots")
	dir = a[i + 1]
	if a.size() > i + 2:
		only = a[i + 2].split(",")
	var m := get_parent()
	if want("latar"):
		await get_tree().create_timer(1.2).timeout
		m.menu.visible = false
		await snap("latar", 0.3)
		m.menu.visible = true
	if want("menu"):
		await snap("menu", 1.5)
	var t0 := Time.get_ticks_msec()
	if want("lama"):
		print("STAT lama ", GameState.load_game())
		m.enter_world_existing()
		await snap("lama", 3.0)
		print("STAT lama hari %d kayu %d pohon %d misi %s" % [GameState.day, GameState.count_item("kayu"), GameState.trees.size(), GameState.quests_active])
		get_tree().quit()
		return
	var sd := a.find("--seed")
	if sd >= 0:
		GameState.new_game("Muku", int(a[sd + 1]))
		m._start_world()
	else:
		m.start_single("Muku")
	print("STAT muat dunia %d ms" % (Time.get_ticks_msec() - t0))
	var w = m.world
	var ui = w.ui
	var p = w.local_player()
	if want("bab"):
		await snap("bab", 2.5)
	await get_tree().create_timer(0.8).timeout
	ui._queue.clear()
	ui._close_chapter()
	for k in ["kentang", "wortel", "stroberi", "kubis", "marigold", "telur", "kayu", "sup", "benih_kentang", "permata", "kakap", "jamur"]:
		GameState.add_item(k, 7)
	for t in ["kapak", "linggis", "pancing"]:
		GameState.add_item(t, 1)
	var crops := Content.CROPS.keys()
	for r in 6:
		for c in 8:
			var cid: String = crops[(c + r * 8) % crops.size()]
			var g := int(Content.CROPS[cid]["days"])
			GameState.plots[str(r * 8 + c)] = {"c": cid, "g": g if r < 4 else int(g * 0.5), "w": (c + r) % 2, "r": 1 if r < 4 else 0}
	w.refresh_plots()
	GameState.hour = 10.0
	GameState.chickens = 5
	GameState.cows = 2
	for id in w.npcs:
		w.npcs[id].reset_day()
		w.npcs[id]._place(w.npcs[id]._target())
		w.npcs[id]._goal = w.npcs[id]._target()
	var spots := [
		["rumah", 62.0, 72.0, 0.35, 0.3, 7.0, 10.0], ["kebun", 32.0, 58.5, 0.15, 0.6, 7.5, 10.0], ["desa", -7.0, 20.0, 0.25, 0.3, 8.0, 10.0], ["toko", -31.0, 5.0, 0.1, 0.25, 7.0, 10.0],
		["balai", 14.0, -7.0, 0.1, 0.22, 8.0, 10.0], ["pantai", 17.0, 98.0, 3.3, 0.28, 8.0, 16.0], ["mercusuar", 60.0, 94.0, -2.2, 0.1, 8.0, 20.5], ["tambang", 0.0, -46.0, 0.0, 0.25, 7.0, 10.0],
		["dalam", 1.0, -106.0, 0.2, 0.3, 7.0, 10.0], ["kuil", -92.0, -22.0, 0.2, 0.25, 9.0, 18.3], ["jembatan", -49.0, 11.0, 1.5, 0.3, 8.0, 10.0], ["malam", -9.0, 20.0, 0.2, 0.3, 8.0, 20.5], ["kandang", 84.0, 60.0, 0.1, 0.35, 8.0, 10.0], ["pinus", -137.0, -44.0, 0.1, 0.25, 8.0, 10.0], ["terjun", -155.0, -66.0, 0.12, 0.12, 9.0, 10.0], ["kemah", -153.0, -62.0, 0.1, 0.25, 8.0, 20.2], ["pulau", 45.5, 152.0, 3.3, 0.2, 9.0, 11.0], ["pulau2", 45.0, 172.0, 0.6, 0.3, 9.0, 11.0], ["puncak", 64.0, 188.0, 0.6, 0.12, 8.0, 19.6], ["dermaga", 18.0, 112.0, 3.3, 0.2, 8.0, 11.0], ["kincir", -31.0, 78.0, 0.15, 0.15, 8.0, 14.0]]
	for s in spots:
		if not want(s[0]):
			continue
		if s[0] == "kuil":
			GameState.wflags["kuil"] = true
			w._update_barriers()
		if s[0] in ["kemah", "pulau", "dermaga", "pulau2"]:
			for wf in ["kemah", "perahu", "gubuk"]:
				GameState.wflags[wf] = true
			w._update_barriers()
		if s[0] == "mercusuar":
			GameState.wflags["mercusuar"] = true
		if s[0] == "dalam":
			GameState.wflags["tambang"] = true
			GameState.wflags["tambang_dalam"] = true
			w._update_barriers()
		GameState.hour = s[6]
		p.global_position = w.at(s[1], s[2], 0.1)
		p.cam_yaw = s[3]
		p.cam_pitch = s[4]
		p.cam_dist = s[5]
		p.visual.rotation.y = s[3] + PI
		await snap(s[0], 1.3)
	for q in [["m_gugur", 60], ["m_dingin", 88]]:
		if want(q[0]):
			GameState.day = q[1]
			GameState.hour = 10.0
			w._apply_season()
			p.global_position = w.at(-7, 22, 0.1)
			p.cam_yaw = 0.25
			p.cam_pitch = 0.3
			p.cam_dist = 9.0
			await snap(q[0], 1.6)
	GameState.day = 1
	w._apply_season()
	for n in ["inventory", "craft", "friends", "shop", "sell", "journal", "orders", "bundles", "map", "settings", "pause"]:
		if want("p_" + n):
			GameState.flags["dapur"] = true
			ui.toggle_panel(n)
			await snap("p_" + n, 0.4)
			ui.close_panel()
	if want("jalur"):
		var bad := []
		for id in NPCActor.SCHEDULE:
			var q := Vector2(Content.NPCS[id]["home"][0], Content.NPCS[id]["home"][1])
			for sc in NPCActor.SCHEDULE[id]:
				var b := Vector2(sc[1], sc[2])
				if w.find_path(q, b).size() < 2 and q.distance_to(b) > 4.0:
					bad.append([id, b])
				q = b
		for id in Content.PLACES:
			if not id in ["kuil", "hutan", "pulau", "puncak"]:
				var pc: Array = Content.PLACES[id]
				if w.find_path(Vector2(62, 68) if pc[1] > -60.0 else Vector2(-86, 14), Vector2(pc[1], minf(pc[2], 103.0))).size() < 2:
					bad.append(id)
		print("JALUR %d %s" % [GameState.world_seed, "OK" if bad.is_empty() else bad])
		get_tree().quit()
		return
	if want("nav"):
		var im := Image.create(172, 171, false, Image.FORMAT_RGB8)
		for z in range(-68, 103):
			for x in range(-101, 71):
				var h: float = w.gy(x * 2.0, z * 2.0)
				var c := Color(0.1, 0.1, 0.1) if w._nav.is_point_solid(Vector2i(x, z)) else Color(0.3, 0.7, 0.3).lightened(clampf(h * 0.08, 0, 0.8))
				if w.terrain.is_water(x * 2.0, z * 2.0):
					c = Color(0.2, 0.4, 0.9)
				if w.terrain.road_dist(Vector2(x, z) * 2.0) < 0.3:
					c = c.lerp(Color(1, 0.8, 0.3), 0.6)
				im.set_pixel(x + 101, z + 68, c)
		im.save_png("%s/nav.png" % dir)
	if want("dialog"):
		p.global_position = w.npcs["rina"].global_position + Vector3(0.5, 0.2, 2.0)
		p.cam_yaw = 0.4
		p.cam_dist = 4.5
		w.talk_to_npc("rina")
		await snap("dialog", 2.6)
		ui.close_dialogue()
	if want("potret"):
		for k in IconAtlas._pvps.size():
			IconAtlas._pvps[k].get_texture().get_image().save_png("%s/potret%d.png" % [dir, k])
		IconAtlas._vp.get_texture().get_image().save_png("%s/ikon.png" % dir)
	for id in w.npcs:
		if want("bicara_" + str(id)):
			GameState.hour = 10.0
			w.npcs[id].reset_day()
			w.npcs[id]._place(w.npcs[id]._target())
			p.global_position = w.npcs[id].global_position + Vector3(0.9, 0.1, 1.0)
			p.cam_dist = 5.6
			p.cam_yaw = 0.4 + PI
			p.cam_pitch = 0.42
			await get_tree().create_timer(0.8).timeout
			w.talk_to_npc(str(id))
			await snap("bicara_" + str(id), 3.5)
			ui.close_dialogue()
	if want("layar"):
		GameState.wflags["perahu"] = true
		w._update_barriers()
		GameState.hour = 16.5
		p.global_position = Vector3(18, 0.3, 117)
		w.sail(true)
		await snap("layar1", 2.6)
		await snap("layar2", 2.0)
		await get_tree().create_timer(4.0).timeout
	if want("tani"):
		var cs := ["kopi", "nanas"]
		for q in 48:
			GameState.plots[str(q)] = {"c": cs[q % 2], "g": 0, "w": 1, "r": 0}
			var full := int(Content.CROPS[cs[q % 2]]["days"])
			GameState.plots[str(q)]["g"] = [0, full / 3 + 1, full * 2 / 3 + 1, full][q / 8 % 4]
			GameState.plots[str(q)]["r"] = 1 if q / 8 % 4 == 3 else 0
		w.refresh_plots()
		GameState.hour = 10.0
		p.global_position = w.at(32, 58.6, 0.1)
		p.cam_yaw = 0.1
		p.cam_pitch = 0.6
		p.cam_dist = 5.0
		await snap("tani", 1.0)
	for id in ["rumah", "toko", "balai"]:
		if want("in_" + id):
			GameState.hour = 10.0
			GameState.wflags["balai_bersih"] = true
			if id == "rumah":
				GameState.house_level = 1
				GameState.furni = [["fr_meja", 0.0, 0.5, 0], ["fr_kursi", 0.0, -0.6, 0], ["fr_kursi", 0.0, 1.5, 2], ["fr_karpet", 0.0, 0.5, 0], ["fr_rak", 0.6, -3.5, 0], ["fr_lampu", -2.5, -3.2, 0], ["fr_sofa", -4.1, 1.8, 1], ["fr_tanaman", -4.2, 3.2, 0], ["fr_lukisan", -4.72, 2.2, 1], ["fr_foto", -0.4, -3.77, 0], ["fr_akuarium", 4.3, -0.6, 3], ["fr_jam", 1.9, -3.77, 0], ["fr_boneka", 2.2, 2.9, 2]]
			for b in Content.BUNDLES.slice(0, 6):
				GameState.bundles[b["id"]] = true
			w.enter_room(id)
			await get_tree().create_timer(0.9).timeout
			p.global_position.z -= 1.2
			await snap("in_" + id, 0.8)
			for yy in [["pintu", PI - 0.35, 0.3], ["dapur", PI + 0.5, 0.3]]:
				p.cam_yaw = yy[1]
				p.cam_pitch = yy[2]
				await snap("in_%s_%s" % [id, yy[0]], 0.5)
			p.cam_yaw = 0.0
			p.cam_pitch = 0.62
			if id == "rumah":
				GameState.add_item("fr_perapian", 1)
				w.start_piece("fr_perapian", 3)
				GameState.hour = 20.0
				p.global_position.x += 1.0
				p.visual.rotation.y = PI * 0.6
				await snap("in_hias", 0.8)
				w.cancel_piece()
				ui.toggle_panel("decor")
				await snap("in_panel", 0.3)
				ui.close_panel()
				ui.toggle_panel("furni")
				await snap("in_beli", 0.3)
				ui.close_panel()
			w.exit_room()
			await get_tree().create_timer(0.7).timeout
	if want("hewan"):
		GameState.hour = 10.0
		var x := 0.0
		for k in ["kucing_oren", "kucing_hitam", "anjing_coklat", "anjing_belang", "kuda"]:
			var c = w._critter(k, w.at(55.0 + x, 84.0))
			c.rotation.y = 0.5
			c._still = 6.0 if x > 1.0 and x < 2.0 else 0.0
			x += 1.0 if k != "anjing_belang" else 1.7
		p.global_position = w.at(57.0, 87.0, 0.1)
		p.visible = false
		p.cam_yaw = 0.0
		p.cam_pitch = 0.12
		p.cam_dist = 3.2
		await snap("hewan", 1.2)
		p.visible = true
	if want("kuda"):
		GameState.horse = {"n": "Guntur"}
		GameState.pet = {"k": "anjing_coklat", "n": "Bolu", "love": 6}
		p.global_position = w.at(28.0, 88.0, 0.1)
		await get_tree().create_timer(0.8).timeout
		w.horse_node.global_position = w.at(29.5, 88.0)
		w.horse_node.follow = null
		await snap("kuda1", 0.8)
		w.ride_button()
		p.cam_yaw = -0.9
		p.cam_pitch = 0.2
		p.cam_dist = 5.5
		ui.touch._joy_on = true
		ui.touch._joy_v = Vector2(0.75, -0.65)
		await snap("kuda2", 1.6)
		ui.touch._joy_on = false
		w.dismount()
		ui.toggle_panel("pet")
		await snap("p_pet", 0.3)
		ui.close_panel()
		GameState.quests_done.append("u04")
		ui.toggle_panel("adopsi")
		await snap("p_adopsi", 0.3)
		ui.close_panel()
	if want("festival"):
		GameState.day = 13
		GameState.hour = 10.0
		w._apply_season()
		for id in w.npcs:
			w.npcs[id].reset_day()
			w.npcs[id]._place(w.npcs[id]._target())
			w.npcs[id]._goal = w.npcs[id]._target()
		p.global_position = w.at(-9.0, 21.5, 0.1)
		p.cam_yaw = 0.12
		p.cam_pitch = 0.3
		p.cam_dist = 7.5
		await snap("festival", 3.0)
		GameState.hour = 19.2
		await snap("festival2", 1.5)
		for f in ["f_bunga", "f_panas", "f_lomba"]:
			w.start_game(f)
			await snap("lomba_a" + f, 0.6)
			w.game.begin()
			for q in 260:
				w.game._process(0.03)
				if f == "f_panas":
					for nn in w.game._things:
						if nn[2] == 0 and absf(nn[0] - w.game.t) < 0.03:
							w.game._strike(nn[1])
				elif f == "f_lomba" and q % 7 == 0:
					w.game._hop_side((q / 7) % 2)
				elif f == "f_bunga" and not w.game._things.is_empty():
					w.game._x = w.game._things[0][0]
			await snap("lomba_b" + f, 0.05)
			w.game._end(3)
			await snap("lomba_c" + f, 0.6)
			w.game.finished.emit(w.game.kind, 90, 3)
			w.ui.get_child(-1).queue_free()
	if want("aksi"):
		var n := 0
		for act in ["hoe", "chop", "water", "harvest", "wave", "cheer"]:
			p.global_position = w.at(44.0, 62.0, 0.1)
			p.cam_yaw = 1.0
			p.cam_pitch = 0.15
			p.cam_dist = 3.4
			p.visual.rotation.y = 0.3
			p.rig.act(act)
			await snap("aksi_" + act, float(CharacterRig.ACT_TIME[act]) * [0.35, 0.35, 0.5, 0.7, 0.5, 0.5][n])
			n += 1
			await get_tree().create_timer(0.8).timeout
		for v in [["jalan", 3.0], ["lari", 6.4]]:
			for k in 3:
				p.set_physics_process(false)
				p.rig.speed = v[1]
				await snap("aksi_%s%d" % [v[0], k], 0.45 if k == 0 else 0.13)
	get_tree().quit()
