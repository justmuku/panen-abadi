class_name Content
extends RefCounted
## Semua data konten game: tanaman, item, NPC, dialog, misi, festival, bundle, resep.
## Menambah konten cukup menambah entri di sini tanpa mengubah kode sistem.

const SEASONS := ["Semi", "Panas", "Gugur", "Dingin"]
const SEASON_KEYS := ["spring", "summer", "autumn", "winter"]
const DAYS_PER_SEASON := 28

# ---------------------------------------------------------------------------
# Layout dunia (dipakai world.gd supaya selalu konsisten & deterministik)
# ---------------------------------------------------------------------------
const LAYOUT := {
	"village": [-10.0, 10.0],
	"farm_center": [32.0, 52.0],
	"plot_cols": 8,
	"plot_rows": 6,
	"plot_size": 1.7,
	"house": [62.0, 62.0],
	"bin": [52.0, 58.0],
	"coop": [48.0, 38.0],
	"shop": [-32.0, -6.0],
	"balai": [12.0, -16.0],
	"river_x": -60.0,
	"river_width": 9.0,
	"bridge_z": 10.0,
	"mine": [0.0, -74.0],
	"mine_gate_z": -58.0,
	"square": [-10.0, 10.0],
	"orchard": [[70.0, 30.0], [73.0, 40.0], [67.0, 22.0]],
	"world_half": 98.0,
}

# ---------------------------------------------------------------------------
# Tanaman. season: spring/summer/autumn/winter. days = hari sampai siap.
# regrow = 0 kalau sekali panen. seed = harga benih, sell = harga jual.
# color = [r,g,b], shape: round/long/tall/flower
# ---------------------------------------------------------------------------
const CROPS := {
	"kentang": {"name": "Kentang", "season": "spring", "days": 5, "regrow": 0, "seed": 20, "sell": 45, "color": [0.55, 0.42, 0.24], "shape": "round"},
	"wortel": {"name": "Wortel", "season": "spring", "days": 4, "regrow": 0, "seed": 15, "sell": 32, "color": [0.92, 0.5, 0.15], "shape": "tall"},
	"stroberi": {"name": "Stroberi", "season": "spring", "days": 8, "regrow": 4, "seed": 60, "sell": 95, "color": [0.88, 0.2, 0.25], "shape": "round"},
	"kubis": {"name": "Kubis", "season": "spring", "days": 7, "regrow": 0, "seed": 30, "sell": 68, "color": [0.55, 0.75, 0.45], "shape": "round"},
	"marigold": {"name": "Bunga Marigold", "season": "spring", "days": 6, "regrow": 0, "seed": 25, "sell": 48, "color": [0.95, 0.7, 0.15], "shape": "flower"},
	"tomat": {"name": "Tomat", "season": "summer", "days": 9, "regrow": 4, "seed": 40, "sell": 78, "color": [0.85, 0.18, 0.15], "shape": "round"},
	"jagung": {"name": "Jagung", "season": "summer", "days": 10, "regrow": 0, "seed": 45, "sell": 98, "color": [0.95, 0.85, 0.3], "shape": "tall"},
	"semangka": {"name": "Semangka", "season": "summer", "days": 12, "regrow": 0, "seed": 80, "sell": 175, "color": [0.3, 0.6, 0.25], "shape": "round"},
	"paprika": {"name": "Paprika", "season": "summer", "days": 7, "regrow": 0, "seed": 35, "sell": 72, "color": [0.9, 0.25, 0.3], "shape": "tall"},
	"mawar": {"name": "Bunga Mawar", "season": "summer", "days": 6, "regrow": 0, "seed": 30, "sell": 58, "color": [0.9, 0.3, 0.5], "shape": "flower"},
	"labu": {"name": "Labu", "season": "autumn", "days": 12, "regrow": 0, "seed": 55, "sell": 145, "color": [0.9, 0.55, 0.15], "shape": "round"},
	"bit": {"name": "Bit", "season": "autumn", "days": 6, "regrow": 0, "seed": 25, "sell": 58, "color": [0.6, 0.15, 0.3], "shape": "tall"},
	"kacang": {"name": "Kacang", "season": "autumn", "days": 8, "regrow": 0, "seed": 35, "sell": 82, "color": [0.45, 0.65, 0.3], "shape": "round"},
	"anggur": {"name": "Anggur", "season": "autumn", "days": 10, "regrow": 5, "seed": 60, "sell": 115, "color": [0.45, 0.2, 0.55], "shape": "round"},
	"aster": {"name": "Bunga Aster", "season": "autumn", "days": 6, "regrow": 0, "seed": 25, "sell": 52, "color": [0.6, 0.5, 0.9], "shape": "flower"},
	"kubis_dingin": {"name": "Kubis Dingin", "season": "winter", "days": 8, "regrow": 0, "seed": 40, "sell": 88, "color": [0.7, 0.85, 0.85], "shape": "round"},
	"bawang": {"name": "Bawang", "season": "winter", "days": 6, "regrow": 0, "seed": 30, "sell": 66, "color": [0.85, 0.8, 0.65], "shape": "tall"},
	"pakcoy": {"name": "Pakcoy", "season": "winter", "days": 7, "regrow": 0, "seed": 35, "sell": 76, "color": [0.35, 0.7, 0.4], "shape": "tall"},
	"crocus": {"name": "Bunga Crocus", "season": "winter", "days": 5, "regrow": 0, "seed": 30, "sell": 58, "color": [0.7, 0.55, 0.9], "shape": "flower"},
}

# ---------------------------------------------------------------------------
# Item non-tanaman
# ---------------------------------------------------------------------------
const ITEMS := {
	"kayu": {"name": "Kayu", "sell": 5, "color": [0.5, 0.35, 0.2], "desc": "Bahan bangunan dasar."},
	"batu": {"name": "Batu", "sell": 4, "color": [0.55, 0.55, 0.55], "desc": "Bahan bangunan & konstruksi."},
	"besi": {"name": "Bijih Besi", "sell": 25, "color": [0.6, 0.5, 0.45], "desc": "Ore untuk upgrade alat."},
	"emas": {"name": "Bijih Emas", "sell": 60, "color": [0.9, 0.75, 0.25], "desc": "Ore berharga."},
	"permata": {"name": "Batu Permata", "sell": 200, "color": [0.4, 0.8, 0.9], "desc": "Langka. Dipakai untuk cincin & kuil."},
	"telur": {"name": "Telur", "sell": 30, "color": [0.95, 0.92, 0.82], "desc": "Segar dari kandang."},
	"ayam": {"name": "Ayam", "sell": 250, "color": [0.95, 0.9, 0.8], "desc": "Beli di toko, taruh di kandang."},
	"cincin": {"name": "Cincin Perkahwinan", "sell": 0, "color": [0.95, 0.85, 0.4], "desc": "Buat di menu resep. Untuk melamar."},
	"sup": {"name": "Sup Hangat", "sell": 35, "color": [0.85, 0.6, 0.3], "desc": "Pulihkan 45 energi.", "energy": 45},
	"kue": {"name": "Kue Stroberi", "sell": 55, "color": [0.95, 0.7, 0.75], "desc": "Pulihkan 35 energi.", "energy": 35},
	"jus": {"name": "Jus Jagung", "sell": 45, "color": [0.95, 0.85, 0.4], "desc": "Pulihkan 30 energi.", "energy": 30},
	"roti": {"name": "Roti Labu", "sell": 60, "color": [0.85, 0.65, 0.4], "desc": "Pulihkan 40 energi.", "energy": 40},
	"ramuan": {"name": "Ramuan Bunga", "sell": 40, "color": [0.8, 0.5, 0.85], "desc": "Pulihkan 25 energi.", "energy": 25},
	"pakan": {"name": "Pakan Ayam", "sell": 8, "color": [0.8, 0.7, 0.4], "desc": "Beri makan ayam agar bertelur."},
	"apel": {"name": "Apel Kebun", "sell": 55, "color": [0.85, 0.2, 0.2], "desc": "Buah pohon kebun. Musim gugur.", "energy": 15},
	"jeruk": {"name": "Jeruk Kebun", "sell": 50, "color": [0.95, 0.6, 0.15], "desc": "Buah pohon kebun. Musim panas.", "energy": 15},
}

const TOOLS := {
	"cangkul": {"name": "Cangkul", "energy": 5, "color": [0.55, 0.4, 0.25]},
	"kaleng": {"name": "Penyiram", "energy": 2, "color": [0.4, 0.6, 0.8]},
	"kapak": {"name": "Kapak", "energy": 7, "color": [0.6, 0.6, 0.65]},
	"linggis": {"name": "Linggis", "energy": 7, "color": [0.5, 0.5, 0.55]},
}

# Resep. out = item hasil. bahan = {item: jml}. unlock_flag: butuh flag dulu.
const RECIPES := [
	{"id": "sup", "out": "sup", "count": 1, "bahan": {"kentang": 1, "wortel": 1}, "unlock_flag": "dapur"},
	{"id": "kue", "out": "kue", "count": 1, "bahan": {"stroberi": 2}, "unlock_flag": "dapur"},
	{"id": "jus", "out": "jus", "count": 1, "bahan": {"jagung": 2}, "unlock_flag": "dapur"},
	{"id": "roti", "out": "roti", "count": 1, "bahan": {"labu": 1, "kacang": 1}, "unlock_flag": "dapur"},
	{"id": "ramuan", "out": "ramuan", "count": 1, "bahan": {"marigold": 1, "mawar": 1}, "unlock_flag": "dapur"},
	{"id": "pakan", "out": "pakan", "count": 3, "bahan": {"kacang": 2}, "unlock_flag": ""},
	{"id": "cincin", "out": "cincin", "count": 1, "bahan": {"emas": 2, "permata": 1}, "unlock_flag": "cincin_resep"},
]

# ---------------------------------------------------------------------------
# NPC
# ---------------------------------------------------------------------------
const NPCS := {
	"kadir": {
		"name": "Pak Kadir", "role": "Kepala Desa", "gender": "m", "romance": false,
		"color": [0.55, 0.55, 0.6], "home": [-14.0, 6.0],
		"likes": ["sup", "kacang"], "dislikes": ["semangka"],
		"intro": "Selamat datang di Desa Sungai Emas! Warisan kebunmu menunggu. Kukenalkan dirimu pada warga, ya.",
		"chat": {
			"spring": ["Musim semi terbaik untuk memulai. Tanahnya ramah.", "Kalau bingung, cek jurnal misi di tombol J."],
			"summer": ["Panasku panas, tapi tomatmu pasti manis.", "Jangan lupa siram sebelum siang."],
			"autumn": ["Waktu panen paling ramai. Balai desa butuh bantuanmu.", "Anggur musim ini kelihatan bagus."],
			"winter": ["Dingin tak menghentikan petani sejati. Tanam kubis dingin.", "Aku hangatkan teh, kau istirahatlah di rumah."],
		},
		"heart": {0: "Desa ini butuh semangat baru. Kau itu semangat baru.", 500: "Aku bangga padamu. Serius.", 900: "Desa tak akan lupa jasamu."},
	},
	"rina": {
		"name": "Rina", "role": "Pedagang", "gender": "f", "romance": true,
		"color": [0.9, 0.5, 0.6], "home": [-36.0, -2.0],
		"likes": ["kue", "stroberi", "mawar"], "dislikes": ["batu", "kubis_dingin"],
		"intro": "Halo! Aku Rina, pemilik toko. Benih segar datang tiap pagi — beli ya, jangan cuma lihat!",
		"chat": {
			"spring": ["Benih stroberi lagi promo! Serius, untungnya kecil, senyummu lumayan.", "Kalau dapat stroberi, jual ke aku... atau buat kue."],
			"summer": ["Semangka berat, tapi harga jualnya bikin senyum.", "Aku suka bunga mawar. Jangan tanya kenapa."],
			"autumn": ["Labu musim ini laku keras. Aku pesan duluan, ya!", "Kau sudah kelihatan seperti warga asli."],
			"winter": ["Dingin begini, toko tetap buka. Pelanggan setia seperti kau.", "Kue stroberi buatanmu... tolong, buat lagi."],
		},
		"heart": {0: "Pelanggan baru? Aku suka! Lihat-lihat dulu tidak apa.", 400: "Kau pembeli favoritku, eh... maksudku tetangga favoritku.", 700: "Kalau suatu hari kebunmu panen raya, aku mau jadi orang pertama yang ucapkan selamat.", 1000: "Aku serius. Cincin itu... ya, jawabanku ya."},
	},
	"dewi": {
		"name": "Dewi", "role": "Bidan Desa", "gender": "f", "romance": true,
		"color": [0.4, 0.7, 0.75], "home": [-44.0, 24.0],
		"likes": ["ramuan", "marigold", "crocus"], "dislikes": ["paprika", "linggis"],
		"intro": "Aku Dewi, bidan desa. Ingat: tidur cukup, makan bergizi. Enerjimu itu aset.",
		"chat": {
			"spring": ["Alergi musim semi banyak. Kalau bersin terus, ke aku saja.", "Bunga marigold bagus untuk ramuan. Aku suka."],
			"summer": ["Dehidrasi itu nyata. Minum... eh, ada jus jagung? Itu juga oke."],
			"autumn": ["Kau sering begadang menyiapkan panen, ya? Tidur itu gratis, sayang."],
			"winter": ["Musim dingin, imun diuji. Ramuan bungamu membantu banyak warga."],
		},
		"heart": {0: "Kesehatan dulu, baru panen. Ingat ya.", 400: "Kau pendengar yang baik. Jarang ada orang begitu.", 700: "Kalau kau jatuh sakit, aku akan marah. Jadi jaga diri, ya.", 1000: "Aku mau menjagamu... setiap hari. Itu jawabanku."},
	},
	"bima": {
		"name": "Bima", "role": "Tukang Kayu", "gender": "m", "romance": true,
		"color": [0.75, 0.55, 0.35], "home": [28.0, -22.0],
		"likes": ["kayu", "jagung", "roti"], "dislikes": ["permata", "marigold"],
		"intro": "Bima, tukang kayu. Butuh pohon ditebang? Kapakmu tajam belum? Aku bisa asah.",
		"chat": {
			"spring": ["Kayu bagus untuk jembatan. Oh iya, jembatan barat itu masih rusak."],
			"summer": ["Panas begini kayu cepat kering. Bagus untuk bangunan."],
			"autumn": ["Daun gugur, kayu bertambah. Hidup tukang kayu itu optimis."],
			"winter": ["Kayu bakar laku musim dingin. Kita butuh stok banyak."],
		},
		"heart": {0: "Kalau butuh kayu, tebang saja pohonnya. Jangan sungkan.", 400: "Kau kuat. Aku suka orang yang tidak mengeluh.", 700: "Rumahmu... aku bisa bantu perbaiki. Kapan saja.", 1000: "Aku mau bangun sesuatu bersamamu. Rumah kita."},
	},
	"arif": {
		"name": "Arif", "role": "Penjaga Tambang", "gender": "m", "romance": true,
		"color": [0.5, 0.5, 0.65], "home": [-8.0, -62.0],
		"likes": ["permata", "sup", "ramuan"], "dislikes": ["marigold", "kue"],
		"intro": "Arif. Penjaga tambang. Turun ke bawah itu berbahaya tanpa alat layak. Linggis dulu, ya.",
		"chat": {
			"spring": ["Lapisan atas mudah. Cari besi dulu sebelum turun jauh."],
			"summer": ["Bau besi di udara panas... khas tambang. Aku suka."],
			"autumn": ["Permata kadang muncul di dinding lapis tiga. Sabar menggali."],
			"winter": ["Dingin di tambang justru adem. Aku betah berjam-jam."],
		},
		"heart": {0: "Helm keselamatan dulu. Lalu kita bicara.", 400: "Kau penambang yang rajin. Aku akui itu.", 700: "Suatu hari aku tunjukkan ruang harta karun yang cuma aku tahu.", 1000: "Harta itu... mau kuberikan padamu. Selamanya."},
	},
	"siti": {
		"name": "Nenek Siti", "role": "Janda & Tukang Cerita", "gender": "f", "romance": false,
		"color": [0.7, 0.6, 0.75], "home": [24.0, 26.0],
		"likes": ["sup", "kue", "crocus"], "dislikes": ["linggis"],
		"intro": "Nenek Siti. Dulu kebun ini kupelihara seorang diri. Sekarang giliranmu, Nak.",
		"chat": {
			"spring": ["Dulu kakekmu menanam stroberi pertama di tanah itu. Ingat sejarahnya."],
			"summer": ["Rahasia sup? Sabar dan api kecil. Sama seperti membesarkan anak."],
			"autumn": ["Kalau hujan turun waktu panen, jangan mengeluh. Bersyukurlah."],
			"winter": ["Dingin mengajarkan diam. Dengarkan desa bicara."],
		},
		"heart": {0: "Mampir ke rumah, kuberi cerita lama.", 500: "Kau seperti cucuku sendiri.", 900: "Sungai Emas menjaga orang baik. Kau orang baik."},
	},
	"yanto": {
		"name": "Yanto", "role": "Peternak Ayam", "gender": "m", "romance": false,
		"color": [0.8, 0.7, 0.4], "home": [44.0, 34.0],
		"likes": ["telur", "jagung", "pakan"], "dislikes": ["ramuan"],
		"intro": "Yanto! Ayam-ayamku anak-anakku. Beli ayam di toko, rawat di kandang, telur jadi uang.",
		"chat": {
			"spring": ["Anak ayam baru menetas. Kalau beli, jangan lupa pakan!"],
			"summer": ["Ayam suka tempat teduh. Aku tambahin atap kandang."],
			"autumn": ["Telur banyak musim gugur. Jual atau masak, dua-duanya untung."],
			"winter": ["Ayam butuh pakan ekstra musim dingin. Jangan pelit."],
		},
		"heart": {0: "Ayam sehat = telur banyak. Ingat itu.", 500: "Kau peternak hebat, aku akui."},
	},
}

# Event hati: threshold poin (200 = 2 hati, dst). Dibuka otomatis saat teman naik.
const HEART_EVENTS := {
	"rina": {
		200: ["Rina tertawa saat kau masuk toko.", "\"Eh, kau datang. Aku sedang menata bunga... bukan untuk siapa-siapa, ya.\""],
		400: ["Rina mengajakmu melihat gudang belakang toko.", "\"Ini stok benih langka. Kau orang pertama yang kutunjukkan.\""],
		600: ["Sore itu kau membantu Rina menghitung pendapatan toko.", "\"Kalau toko ini untung besar... kau mau jadi bagian darinya?\""],
		800: ["Rina memberikan kue buatan tangan.", "\"Aku belajar masak... karena kau suka kue, katamu.\" Jawab dengan jujur — hatinya sudah terbuka."],
	},
	"dewi": {
		200: ["Dewi memeriksa kondisimu di balai desa.", "\"Nadi bagus, energi kurang. Duduklah, kuberi teh.\""],
		400: ["Dewi mengajakmu berjalan di tepi sungai.", "\"Aku suka tenangnya sungai. Dan... suka teman jalan sepertimu.\""],
		600: ["Dewi bercerita tentang orangtuanya yang pergi merantau.", "\"Terima kasih sudah mendengar. Kau tempat yang aman bagiku.\""],
		800: ["Dewi memecah keheningan.", "\"Kalau suatu hari kau jatuh... aku mau jadi orang yang menangkapmu.\""],
	},
	"bima": {
		200: ["Bima mengajakmu memotong kayu bersama.", "\"Nah, begini caranya. Tenagamu lumayan untuk pemula.\""],
		400: ["Bima menunjukkan ukiran kayu buatannya.", "\"Ini ukiran untuk rumah impianku. Satu bagian belum selesai... soal penghuninya.\""],
		600: ["Hujan besar, kalian berteduh di bengkel Bima.", "\"Di balik hujan, kerjaan berhenti. Tapi obrolan kita tidak.\""],
		800: ["Bima memberikan gantungan kayu kecil.", "\"Buatan tangan. Aku cuma bisa kasih ini... untuk sekarang.\""],
	},
	"arif": {
		200: ["Arif mengajakmu melihat peta tambang.", "\"Kau boleh tahu rahasia lapis tiga. Jangan cerita ke siapa pun.\""],
		400: ["Arif berbagi bekal saat kalian bekerja sampai malam.", "\"Bekal istriku dulu suka begini. Eh... maaf, bukan maksud apa-apa.\""],
		600: ["Arif menemukan kristal kecil dan menyerahkannya padamu.", "\"Dulu aku kumpulkan buat diriku. Sekarang buatmu.\""],
		800: ["Arif menatapmu serius di mulut tambang.", "\"Kalau kau mau, ruang harta karun itu... bisa jadi milik kita berdua.\""],
	},
}

# ---------------------------------------------------------------------------
# Misi utama & sampingan (35 misi,6 bab)
# type: talk/ meet/ flag/ wflag/ collect/ ship/ harvest/ till/ water/ plant/
#       own_item/ chickens/ bundle/ bundle_all/ gift/ mine/ friend/ money/ married
# ---------------------------------------------------------------------------
const QUESTS := [
	# --- Bab 1: Kedatangan ---
	{"id": "q01", "ch": 1, "title": "Selamat Datang", "desc": "Temui Pak Kadir di sumur desa dan sapa beliau.", "type": "talk", "target": "kadir", "giver": "kadir", "prereq": [], "rm": 50, "ri": {}},
	{"id": "q02", "ch": 1, "title": "Sapa Warga", "desc": "Kenalan dengan 3 warga desa berbeda.", "type": "meet", "target": "", "count": 3, "giver": "kadir", "prereq": ["q01"], "rm": 100, "ri": {}},
	{"id": "q03", "ch": 1, "title": "Benih Pertama", "desc": "Beli benih apa saja di toko Rina.", "type": "flag", "target": "bought_seed", "giver": "rina", "prereq": ["q02"], "rm": 60, "ri": {"benih_kentang": 3}},
	{"id": "q04", "ch": 1, "title": "Mengolah Tanah", "desc": "Cangkul 6 petak tanah di kebunmu (tombol Kerja + pilih cangkul).", "type": "till", "target": "", "count": 6, "giver": "kadir", "prereq": ["q03"], "rm": 80, "ri": {}},
	{"id": "q05", "ch": 1, "title": "Tanam & Siram", "desc": "Tanam 3 benih dan siram 5 kali.", "type": "plant", "target": "", "count": 3, "giver": "kadir", "prereq": ["q04"], "rm": 100, "ri": {"benih_wortel": 2}},
	{"id": "q06", "ch": 1, "title": "Panen Pertama", "desc": "Panen sayur apa saja sebanyak 1 kali.", "type": "harvest", "target": "", "count": 1, "giver": "kadir", "prereq": ["q05"], "rm": 200, "ri": {}},
	{"id": "q07", "ch": 1, "title": "Kotak Panen", "desc": "Jual hasil panen lewat kotak panen di dekat rumah.", "type": "ship", "target": "", "count": 1, "giver": "rina", "prereq": ["q06"], "rm": 250, "ri": {}},
	{"id": "q08", "ch": 1, "title": "Istirahat yang Baik", "desc": "Tidur di rumah setelah hari panjang (interak rumah malam hari).", "type": "flag", "target": "slept", "giver": "kadir", "prereq": ["q07"], "rm": 50, "ri": {}},
	{"id": "q09", "ch": 1, "title": "Peralatan Dasar", "desc": "Beli Kapak dan Linggis di toko Rina.", "type": "own_items", "target": ["kapak", "linggis"], "giver": "rina", "prereq": ["q07"], "rm": 300, "ri": {}},
	{"id": "q10", "ch": 1, "title": "Sambung Silaturahmi", "desc": "Bicara dengan Dewi, Bima, dan Yanto.", "type": "talk_many", "target": ["dewi", "bima", "yanto"], "giver": "kadir", "prereq": ["q09"], "rm": 350, "ri": {}},

	# --- Bab 2: Balai Desa ---
	{"id": "q11", "ch": 2, "title": "Balai Desa Berdebu", "desc": "Kumpulkan 20 Kayu untuk membersihkan Balai Desa.", "type": "collect", "target": "kayu", "count": 20, "consume": true, "giver": "kadir", "prereq": ["q10"], "rm": 500, "ri": {}, "wunlock": "balai_bersih"},
	{"id": "q12", "ch": 2, "title": "Serahkan Paket Panen Semi", "desc": "Selesaikan Bundle 'Panen Semi' di Balai Desa.", "type": "bundle", "target": "b_semi", "giver": "kadir", "prereq": ["q11"], "rm": 1000, "ri": {}},
	{"id": "q13", "ch": 2, "title": "Jembatan Barat", "desc": "Kumpulkan 30 Kayu dan 20 Batu untuk memperbaiki jembatan sungai.", "type": "collect_multi", "target": {"kayu": 30, "batu": 20}, "consume": true, "giver": "bima", "prereq": ["q11"], "rm": 750, "ri": {}, "wunlock": "jembatan"},
	{"id": "q14", "ch": 2, "title": "Resep Nenek Siti", "desc": "Temui Nenek Siti agar ia membocorkan resep masaknya.", "type": "talk", "target": "siti", "giver": "siti", "prereq": ["q10"], "rm": 100, "ri": {"ramuan": 1}, "unlock": "dapur"},
	{"id": "q15", "ch": 2, "title": "Kandang Ayam", "desc": "Beli 1 ayam di toko dan pelihara di kandang.", "type": "chickens", "target": "", "count": 1, "giver": "yanto", "prereq": ["q10"], "rm": 300, "ri": {"pakan": 3}},
	{"id": "q16", "ch": 2, "title": "Paket Gugur", "desc": "Selesaikan Bundle 'Panen Gugur' di Balai Desa.", "type": "bundle", "target": "b_gugur", "giver": "kadir", "prereq": ["q12"], "rm": 1500, "ri": {}},

	# --- Bab 3: Tambang ---
	{"id": "q17", "ch": 3, "title": "Gerbang Tambang", "desc": "Beri Arif 10 Kayu untuk memperbaiki gerbang tambang.", "type": "collect", "target": "kayu", "count": 10, "consume": true, "giver": "arif", "prereq": ["q13"], "rm": 400, "ri": {}, "wunlock": "tambang"},
	{"id": "q18", "ch": 3, "title": "Bijih Pertama", "desc": "Tambang 5 Bijih Besi di lapisan atas tambang.", "type": "mine", "target": "besi", "count": 5, "giver": "arif", "prereq": ["q17"], "rm": 500, "ri": {}},
	{"id": "q19", "ch": 3, "title": "Kapak Level 2", "desc": "Upgrade Kapak menjadi level 2 di Arif (500g + 5 Besi).", "type": "flag", "target": "axe_t2", "giver": "arif", "prereq": ["q18"], "rm": 400, "ri": {}},
	{"id": "q20", "ch": 3, "title": "Emas & Permata", "desc": "Tambang 2 Bijih Emas dan 1 Batu Permata.", "type": "mine_multi", "target": {"emas": 2, "permata": 1}, "giver": "arif", "prereq": ["q18"], "rm": 900, "ri": {}},
	{"id": "q21", "ch": 3, "title": "Paket Tambang", "desc": "Selesaikan Bundle 'Tambang' di Balai Desa.", "type": "bundle", "target": "b_tambang", "giver": "kadir", "prereq": ["q20"], "rm": 2000, "ri": {}, "wunlock": "tambang_dalam"},

	# --- Bab 4: Cinta & Festival ---
	{"id": "q22", "ch": 4, "title": "Karangan Bunga", "desc": "Beri hadiah bunga kepada calon pasanganmu5 kali.", "type": "gift", "target": "", "count": 5, "giver": "dewi", "prereq": ["q10"], "rm": 500, "ri": {}},
	{"id": "q23", "ch": 4, "title": "Lomba Panen Gugur", "desc": "Menang lomba panen di Festival Pasca Panen (musim gugur, hari ke-13).", "type": "flag", "target": "menang_lomba", "giver": "kadir", "prereq": ["q16"], "rm": 1000, "ri": {}},
	{"id": "q24", "ch": 4, "title": "Cincin Perkahwinan", "desc": "Buat Cincin Perkahwinan di menu Resep (2 Emas + 1 Permata).", "type": "own_item", "target": "cincin", "giver": "kadir", "prereq": ["q20"], "rm": 100, "ri": {}, "unlock": "cincin_resep"},
	{"id": "q25", "ch": 4, "title": "Lamaran", "desc": "Capai10 hati dengan calon pasanganmu, lalu lamar dia dengan Cincin Perkahwinan di tangan.", "type": "married", "target": "", "giver": "kadir", "prereq": ["q24"], "rm": 3000, "ri": {}},

	# --- Bab 5: Misteri Sungai ---
	{"id": "q26", "ch": 5, "title": "Jejak Nenek Moyang", "desc": "Tanyakan masa lalu desa pada Pak Kadir dan Nenek Siti.", "type": "talk_many", "target": ["kadir", "siti"], "giver": "dewi", "prereq": ["q21"], "rm": 800, "ri": {}},
	{"id": "q27", "ch": 5, "title": "Kuil Tenggelam", "desc": "Kumpulkan 3 Batu Permata dan 3 Bijih Emas untuk mengaktifkan kuil di hutan barat.", "type": "collect_multi", "target": {"permata": 3, "emas": 3}, "consume": true, "giver": "dewi", "prereq": ["q26"], "rm": 2500, "ri": {}, "wunlock": "kuil"},
	{"id": "q28", "ch": 5, "title": "Persembahan Bunga", "desc": "Persembahkan 4 bunga apa pun di kuil (bundle bunga).", "type": "bundle", "target": "b_sunga", "giver": "dewi", "prereq": ["q27"], "rm": 1500, "ri": {}, "wunlock": "berkat_sungai"},
	{"id": "q29", "ch": 5, "title": "Ramuan Kuil", "desc": "Minum Ramuan Kuil... cukup sekali bertani dengan berkat: tanaman tumbuh lebih cepat.", "type": "wflag", "target": "berkat_sungai", "giver": "dewi", "prereq": ["q28"], "rm": 500, "ri": {"ramuan": 2}},

	# --- Bab 6: Kehidupan ---
	{"id": "q30", "ch": 6, "title": "Rumah Tangga", "desc": "30 hari setelah pernikahanmu, sambut keluarga baru di rumah.", "type": "flag", "target": "anak_lahir", "giver": "kadir", "prereq": ["q25"], "rm": 5000, "ri": {}},
	{"id": "q31", "ch": 6, "title": "Semua Bundle Balai", "desc": "Selesaikan ke-8 bundle Balai Desa.", "type": "bundle_all", "target": "", "giver": "kadir", "prereq": ["q21"], "rm": 10000, "ri": {}, "wunlock": "warga_terhormat"},
	{"id": "q32", "ch": 6, "title": "Panen Raya", "desc": "Panen total150 kali sepanjang hidupmu.", "type": "harvest", "target": "", "count": 150, "giver": "rina", "prereq": ["q16"], "rm": 5000, "ri": {}},
	{"id": "q33", "ch": 6, "title": "Sejahtera", "desc": "Simpan uang100.000g (bisa dipakai untuk apa pun).", "type": "money", "target": "", "count": 100000, "giver": "rina", "prereq": ["q07"], "rm": 10000, "ri": {}},
	{"id": "q34", "ch": 6, "title": "Warga Terhormat", "desc": "Selesaikan misi bab6 lainnya. Desa akan menggelar upacara penghormatan.", "type": "quest_all_ch6", "target": "", "giver": "kadir", "prereq": ["q30", "q31", "q32"], "rm": 25000, "ri": {}},
	{"id": "q35", "ch": 6, "title": "Panen Abadi", "desc": "Misi penutup: miliki rumah level 3, pasangan, dan semua bundle. Selamat — ceritamu abadi.", "type": "flag", "target": "epilogue", "giver": "kadir", "prereq": ["q34"], "rm": 0, "ri": {}},
]

# ---------------------------------------------------------------------------
# Bundle Balai Desa
# ---------------------------------------------------------------------------
const BUNDLES := [
	{"id": "b_semi", "name": "Panen Semi", "items": {"kentang": 3, "wortel": 3, "stroberi": 2, "kubis": 1}, "rm": 500, "ri": {"benih_marigold": 3}},
	{"id": "b_panas", "name": "Panen Panas", "items": {"tomat": 3, "jagung": 2, "semangka": 1, "paprika": 2}, "rm": 800, "ri": {"benih_mawar": 3}},
	{"id": "b_gugur", "name": "Panen Gugur", "items": {"labu": 2, "bit": 3, "kacang": 2, "anggur": 1}, "rm": 1200, "ri": {"benih_aster": 3}},
	{"id": "b_dingin", "name": "Panen Dingin", "items": {"kubis_dingin": 2, "bawang": 2, "pakcoy": 2, "crocus": 1}, "rm": 1500, "ri": {"ramuan": 3}},
	{"id": "b_tambang", "name": "Tambang", "items": {"besi": 5, "emas": 2, "permata": 1}, "rm": 2000, "ri": {"permata": 1}},
	{"id": "b_hutan", "name": "Hutan & Kebun", "items": {"kayu": 50, "apel": 2, "jeruk": 2, "marigold": 2}, "rm": 1800, "ri": {"ayam": 1}},
	{"id": "b_ternak", "name": "Ternak", "items": {"telur": 5, "pakan": 3}, "rm": 1000, "ri": {"sup": 3}},
	{"id": "b_cinta", "name": "Karangan Bunga", "items": {"mawar": 1, "marigold": 1, "aster": 1, "crocus": 1}, "rm": 2500, "ri": {"cincin": 1}},
	{"id": "b_sunga", "name": "Persembahan Sungai", "items": {"marigold": 2, "mawar": 2}, "rm": 1000, "ri": {"permata": 1}},
]

# ---------------------------------------------------------------------------
# Festival. season: -1 = tiap musim. day = hari ke- dalam musim.
# ---------------------------------------------------------------------------
const FESTIVALS := [
	{"id": "f_bunga", "season": 0, "day": 13, "name": "Festival Bunga Semi", "desc": "Lomba kebun terindah di alun-alun. Hadiah: benih langka + uang.", "rm": 500, "ri": {"benih_stroberi": 5}},
	{"id": "f_panas", "season": 1, "day": 13, "name": "Pesta Api Panas", "desc": "Pesta malam musim panas dengan kue & obrolan. Warga senang!", "rm": 400, "ri": {"kue": 3}},
	{"id": "f_lomba", "season": 2, "day": 13, "name": "Pasca Panen Gugur", "desc": "Lomba panen tahunan. Pilih strategimu — menang = uang + hormat!", "rm": 0, "ri": {}},
	{"id": "f_salju", "season": 3, "day": 13, "name": "Festival Salju", "desc": "Perayaan hangat di tengah salju. Sup gratis untuk semua!", "rm": 300, "ri": {"sup": 3}},
	{"id": "f_tahun", "season": 3, "day": 27, "name": "Tahun Baru Desa", "desc": "Desa Sungai Emas merayakan tahun baru. Semua warga bahagia.", "rm": 1000, "ri": {"ramuan": 2}},
	{"id": "f_pasar", "season": -1, "day": 20, "name": "Pasar Tani Desa", "desc": "Harga benih di toko diskon40% hari ini!", "rm": 0, "ri": {}},
]

# ---------------------------------------------------------------------------
# Helper
# ---------------------------------------------------------------------------
static func col(a: Array) -> Color:
	return Color(a[0], a[1], a[2])

static func crop_name(id: String) -> String:
	if CROPS.has(id):
		return CROPS[id]["name"]
	return item_name(id)

static func item_name(id: String) -> String:
	if id.begins_with("benih_"):
		var cid := id.substr(6)
		if CROPS.has(cid):
			return "Benih " + CROPS[cid]["name"]
	if TOOLS.has(id):
		return TOOLS[id]["name"]
	if ITEMS.has(id):
		return ITEMS[id]["name"]
	return id

static func seed_id(crop_id: String) -> String:
	return "benih_" + crop_id

static func crop_of_seed(seed_id: String) -> String:
	if seed_id.begins_with("benih_"):
		return seed_id.substr(6)
	return ""

static func sell_price(id: String) -> int:
	if id.begins_with("benih_"):
		var cid := id.substr(6)
		if CROPS.has(cid):
			return int(CROPS[cid]["seed"]) * 6 / 10
	if CROPS.has(id):
		return int(CROPS[id]["sell"])
	if ITEMS.has(id):
		return int(ITEMS[id]["sell"])
	return 0

static func seeds_for_season(season_key: String) -> Array:
	var out := []
	for cid in CROPS:
		if CROPS[cid]["season"] == season_key:
			out.append(cid)
	return out

static func item_color(id: String) -> Color:
	if id.begins_with("benih_"):
		var cid := id.substr(6)
		if CROPS.has(cid):
			return col(CROPS[cid]["color"])
		return Color(0.75, 0.7, 0.45)
	if CROPS.has(id):
		return col(CROPS[id]["color"])
	if ITEMS.has(id):
		return col(ITEMS[id]["color"])
	if TOOLS.has(id):
		return col(TOOLS[id]["color"])
	return Color(0.6, 0.6, 0.6)

static func item_energy(id: String) -> int:
	if ITEMS.has(id) and ITEMS[id].has("energy"):
		return int(ITEMS[id]["energy"])
	return 0

static func max_stack(id: String) -> int:
	if TOOLS.has(id):
		return 1
	if id == "ayam":
		return 99
	return 99

static func festivals_for(season_idx: int, day_of_season: int) -> Array:
	var out := []
	for f in FESTIVALS:
		var fs := int(f["season"])
		if (fs == -1 or fs == season_idx) and int(f["day"]) == day_of_season:
			out.append(f)
	return out

static func npc_ids() -> Array:
	return NPCS.keys()

static func romanceables() -> Array:
	var out := []
	for id in NPCS:
		if NPCS[id]["romance"]:
			out.append(id)
	return out

static func is_gift_like(npc_id: String, item_id: String) -> int:
	#3 = suka,1 = netral,0 = tidak suka
	var npc: Dictionary = NPCS[npc_id]
	if (npc["likes"] as Array).has(item_id):
		return 3
	if (npc["dislikes"] as Array).has(item_id):
		return 0
	if item_id.begins_with("benih_") or CROPS.has(item_id) or ITEMS.has(item_id):
		return 1
	return -1
