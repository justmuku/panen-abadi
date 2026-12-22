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
	"square": [-10.0, 10.0],
	"farm_center": [32.0, 52.0],
	"plot_cols": 8,
	"plot_rows": 6,
	"plot_size": 1.7,
	"house": [62.0, 62.0],
	"bin": [52.0, 58.0],
	"coop": [50.0, 36.0],
	"barn": [84.0, 48.0],
	"shop": [-32.0, -6.0],
	"balai": [14.0, -20.0],
	"board": [-2.0, 3.0],
	"river_x": -60.0,
	"river_width": 9.0,
	"bridge_z": 10.0,
	"mine": [0.0, -76.0],
	"mine_r": 20.0,
	"deep": [0.0, -114.0],
	"deep_r": 11.0,
	"mine_gate_z": -52.0,
	"deep_gate_z": -99.5,
	"kuil": [-94.0, -34.0],
	"shore_z": 108.0,
	"dock": [18.0, 104.0],
	"lighthouse": [72.0, 103.0],
	"windmill": [-34.0, 66.0],
	"orchard": [[74.0, 30.0], [79.0, 37.0], [70.0, 20.0]],
	"world_half": 140.0,
}

# Lahan: [pusat x, pusat z, kolom, baris, flag dunia pembuka]
const FIELDS := [
	[32.0, 52.0, 8, 6, ""],
	[32.0, 74.0, 8, 6, "lahan2"],
	[88.0, 72.0, 7, 5, "rumah_kaca"],
]
const GREENHOUSE_FROM := 96

# Tempat yang bisa dikunjungi (peta & misi "visit")
const PLACES := {
	"sumur": ["Alun-alun", -10.0, 10.0, 8.0],
	"toko": ["Toko Rina", -32.0, -1.0, 8.0],
	"balai": ["Balai Desa", 14.0, -13.0, 9.0],
	"rumah": ["Rumahmu", 62.0, 67.0, 8.0],
	"kebun": ["Kebun", 32.0, 52.0, 10.0],
	"tambang": ["Tambang", 0.0, -76.0, 20.0],
	"tambang_dalam": ["Tambang Dalam", 0.0, -114.0, 11.0],
	"dermaga": ["Dermaga", 18.0, 114.0, 9.0],
	"mercusuar": ["Mercusuar", 72.0, 99.0, 9.0],
	"kincir": ["Kincir Angin", -34.0, 66.0, 9.0],
	"kuil": ["Kuil Tenggelam", -94.0, -34.0, 9.0],
	"hutan": ["Hutan Barat", -88.0, 16.0, 18.0],
	"kandang": ["Kandang Sapi", 84.0, 52.0, 9.0],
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
	"padi": {"name": "Padi", "season": "summer", "days": 11, "regrow": 0, "seed": 50, "sell": 125, "color": [0.92, 0.78, 0.35], "shape": "tall"},
	"padi_abadi": {"name": "Padi Abadi", "season": "any", "days": 14, "regrow": 0, "seed": 0, "sell": 900, "color": [1.0, 0.86, 0.4], "shape": "tall"},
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
	"cincin": {"name": "Cincin Pernikahan", "sell": 0, "color": [0.95, 0.85, 0.4], "desc": "Dibuat di Dapur & Kerajinan. Untuk melamar."},
	"sup": {"name": "Sup Hangat", "sell": 35, "color": [0.85, 0.6, 0.3], "desc": "Pulihkan 45 energi.", "energy": 45},
	"kue": {"name": "Kue Stroberi", "sell": 55, "color": [0.95, 0.7, 0.75], "desc": "Pulihkan 35 energi.", "energy": 35},
	"jus": {"name": "Jus Jagung", "sell": 45, "color": [0.95, 0.85, 0.4], "desc": "Pulihkan 30 energi.", "energy": 30},
	"roti": {"name": "Roti Labu", "sell": 60, "color": [0.85, 0.65, 0.4], "desc": "Pulihkan 40 energi.", "energy": 40},
	"ramuan": {"name": "Ramuan Bunga", "sell": 40, "color": [0.8, 0.5, 0.85], "desc": "Pulihkan 25 energi.", "energy": 25},
	"pakan": {"name": "Pakan Ayam", "sell": 8, "color": [0.8, 0.7, 0.4], "desc": "Beri makan ayam agar bertelur."},
	"susu": {"name": "Susu Segar", "sell": 75, "color": [0.95, 0.95, 0.92], "desc": "Dari sapi yang bahagia. Pulihkan 20 energi.", "energy": 20},
	"keju": {"name": "Keju Desa", "sell": 210, "color": [0.98, 0.82, 0.4], "desc": "Olahan susu. Pulihkan 35 energi.", "energy": 35},
	"sup_ikan": {"name": "Sup Ikan", "sell": 130, "color": [0.95, 0.8, 0.5], "desc": "Gurih dan hangat. Pulihkan 60 energi.", "energy": 60},
	"nasi_goreng": {"name": "Nasi Goreng Desa", "sell": 240, "color": [0.86, 0.6, 0.3], "desc": "Kesukaan semua warga. Pulihkan 80 energi.", "energy": 80},
	"bubur": {"name": "Bubur Jamur", "sell": 80, "color": [0.92, 0.86, 0.72], "desc": "Lembut di perut. Pulihkan 40 energi.", "energy": 40},
	"jamur": {"name": "Jamur Hutan", "sell": 28, "color": [0.85, 0.35, 0.28], "desc": "Tumbuh di hutan tiap pagi.", "energy": 5},
	"herbal": {"name": "Daun Herbal", "sell": 22, "color": [0.4, 0.7, 0.4], "desc": "Bahan ramuan Dewi."},
	"kerang": {"name": "Kerang", "sell": 26, "color": [0.97, 0.78, 0.72], "desc": "Terdampar di pantai tiap pagi."},
	"madu": {"name": "Madu Hutan", "sell": 65, "color": [0.98, 0.72, 0.2], "desc": "Manis dan langka. Pulihkan 25 energi.", "energy": 25},
	"pecahan": {"name": "Pecahan Kristal Sungai", "sell": 0, "color": [0.35, 0.92, 0.85], "desc": "Berdenyut pelan seperti jantung. Ada di tambang dalam."},
	"apel": {"name": "Apel Kebun", "sell": 55, "color": [0.85, 0.2, 0.2], "desc": "Buah pohon kebun. Musim gugur.", "energy": 15},
	"jeruk": {"name": "Jeruk Kebun", "sell": 50, "color": [0.95, 0.6, 0.15], "desc": "Buah pohon kebun. Musim panas.", "energy": 15},
}

# Ikan. where: sungai/laut. rare 1..3 = jumlah tarikan. season kosong = sepanjang tahun.
const FISH := {
	"mujair": {"name": "Ikan Mujair", "sell": 32, "color": [0.55, 0.6, 0.55], "where": "sungai", "rare": 1, "season": ""},
	"lele": {"name": "Ikan Lele", "sell": 45, "color": [0.38, 0.36, 0.38], "where": "sungai", "rare": 1, "season": ""},
	"nila": {"name": "Ikan Nila", "sell": 55, "color": [0.85, 0.55, 0.5], "where": "sungai", "rare": 2, "season": "summer"},
	"gabus": {"name": "Ikan Gabus", "sell": 85, "color": [0.42, 0.4, 0.28], "where": "sungai", "rare": 2, "season": "autumn"},
	"arwana": {"name": "Arwana Emas", "sell": 420, "color": [0.98, 0.76, 0.3], "where": "sungai", "rare": 3, "season": ""},
	"teri": {"name": "Ikan Teri", "sell": 28, "color": [0.75, 0.82, 0.88], "where": "laut", "rare": 1, "season": ""},
	"kembung": {"name": "Ikan Kembung", "sell": 48, "color": [0.4, 0.6, 0.72], "where": "laut", "rare": 1, "season": ""},
	"kakap": {"name": "Kakap Merah", "sell": 110, "color": [0.9, 0.38, 0.32], "where": "laut", "rare": 2, "season": ""},
	"tenggiri": {"name": "Ikan Tenggiri", "sell": 135, "color": [0.45, 0.55, 0.68], "where": "laut", "rare": 2, "season": "winter"},
	"tuna": {"name": "Tuna Besar", "sell": 380, "color": [0.24, 0.34, 0.55], "where": "laut", "rare": 3, "season": ""},
}

const TOOLS := {
	"pancing": {"name": "Pancing", "energy": 4, "color": [0.7, 0.5, 0.3]},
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
	{"id": "bubur", "out": "bubur", "count": 1, "bahan": {"jamur": 2, "telur": 1}, "unlock_flag": "dapur"},
	{"id": "ramuan", "out": "ramuan", "count": 1, "bahan": {"herbal": 2, "jamur": 1}, "unlock_flag": "dapur"},
	{"id": "keju", "out": "keju", "count": 1, "bahan": {"susu": 2}, "unlock_flag": "dapur"},
	{"id": "sup_ikan", "out": "sup_ikan", "count": 1, "bahan": {"kembung": 1, "herbal": 1}, "unlock_flag": "dapur"},
	{"id": "nasi_goreng", "out": "nasi_goreng", "count": 1, "bahan": {"padi": 1, "telur": 1, "teri": 1}, "unlock_flag": "dapur"},
	{"id": "pakan", "out": "pakan", "count": 3, "bahan": {"herbal": 1, "batu": 1}, "unlock_flag": ""},
	{"id": "cincin", "out": "cincin", "count": 1, "bahan": {"emas": 2, "permata": 1}, "unlock_flag": "cincin_resep"},
]

# ---------------------------------------------------------------------------
# NPC
# ---------------------------------------------------------------------------
const NPCS := {
	"kadir": {
		"name": "Pak Kadir", "role": "Kepala Desa", "gender": "m", "romance": false,
		"color": [0.55, 0.55, 0.6], "home": [-3.0, -4.0],
		"likes": ["sup", "kacang"], "dislikes": ["semangka"],
		"intro": "Selamat datang di Desa Sungai Emas! Warisan kebunmu menunggu. Kukenalkan dirimu pada warga, ya.",
		"chat": {
			"spring": ["Musim semi terbaik untuk memulai. Tanahnya ramah.", "Kalau bingung, buka Jurnal. Semua janji tercatat di sana."],
			"summer": ["Panasnya bukan main, tapi tomatmu pasti manis.", "Jangan lupa siram sebelum siang."],
			"autumn": ["Waktu panen paling ramai. Balai desa butuh bantuanmu.", "Anggur musim ini kelihatan bagus."],
			"winter": ["Dingin tak menghentikan petani sejati. Tanam kubis dingin.", "Aku seduh teh dulu. Kau istirahatlah di rumah."],
		},
		"heart": {0: "Desa ini butuh semangat baru. Kau itu semangat baru.", 500: "Aku bangga padamu. Serius.", 900: "Desa tak akan lupa jasamu."},
	},
	"rina": {
		"name": "Rina", "role": "Pedagang", "gender": "f", "romance": true,
		"color": [0.9, 0.5, 0.6], "home": [-29.0, 0.5],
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
		"color": [0.4, 0.7, 0.75], "home": [-40.0, 28.5],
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
		"color": [0.75, 0.55, 0.35], "home": [36.0, -17.0],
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
		"color": [0.5, 0.5, 0.65], "home": [-13.0, -39.0],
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
		"color": [0.7, 0.6, 0.75], "home": [22.0, 25.0],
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
		"color": [0.8, 0.7, 0.4], "home": [56.0, 17.5],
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
	"jaya": {
		"name": "Pak Jaya", "role": "Nelayan Tua", "gender": "m", "romance": false,
		"color": [0.3, 0.5, 0.65], "home": [6.0, 97.0],
		"likes": ["sup_ikan", "jus", "kakap"], "dislikes": ["batu", "mawar"],
		"intro": "Bau tanah di sepatumu masih baru. Aku Jaya. Laut ini sudah kubaca lima puluh tahun, tapi belum tamat juga.",
		"chat": {
			"spring": ["Angin timur bagus untuk kembung. Lempar kail sebelum matahari tinggi.", "Jangan buru-buru menarik. Ikan juga punya harga diri."],
			"summer": ["Panas begini ikan turun ke bawah. Kita yang menunggu di atas.", "Nila sedang ramai di sungai. Coba saja."],
			"autumn": ["Gabus suka air keruh musim gugur.", "Ombak mulai berat. Ikat perahumu dua kali."],
			"winter": ["Tenggiri lewat musim dingin. Sekali setahun, jangan dilewatkan.", "Dingin? Ini belum apa-apa. Tahun itu, bulu mataku beku."],
		},
		"heart": {0: "Laut tidak menjawab. Tapi ia mendengar.", 300: "Dulu mercusuar itu menyala tiap malam. Istriku yang menjaganya.", 600: "Kau membuat dermaga ini terasa ramai lagi, Nak."},
	},
	"laras": {
		"name": "Laras", "role": "Pemusik & Guru", "gender": "f", "romance": true,
		"color": [0.62, 0.5, 0.82], "home": [-22.0, 44.0],
		"likes": ["aster", "madu", "nasi_goreng"], "dislikes": ["lele", "besi"],
		"intro": "Oh! Maaf, aku sedang mendengarkan bunyi kincir. Aku Laras. Aku mengajar anak-anak di sini, dan kadang mereka yang mengajariku.",
		"chat": {
			"spring": ["Hujan pagi ini bernada re. Kau dengar tidak?", "Tejo bilang cita-citanya jadi ayam. Kutulis di rapor."],
			"summer": ["Jangkrik malam ini fals, tapi percaya diri. Aku iri.", "Kalau capek, duduk di dekat kincir. Anginnya pandai bercerita."],
			"autumn": ["Aku mengumpulkan daun yang bentuknya mirip orang. Yang ini mirip Pak Kadir.", "Bunga aster itu seperti nada kecil yang malu-malu."],
			"winter": ["Salju meredam semua suara. Rasanya seperti jeda di tengah lagu.", "Tanganku dingin, tapi senarnya tetap mau diajak bicara."],
		},
		"heart": {0: "Desa ini punya lagu. Aku masih mencari baris terakhirnya.", 400: "Kemarin aku memainkan lagu baru. Entah kenapa aku ingin kau yang pertama dengar.", 700: "Kalau kau lewat, langkahmu punya irama sendiri. Aku hafal.", 1000: "Baris terakhir lagu itu ternyata namamu."},
	},
	"wiryo": {
		"name": "Mbah Wiryo", "role": "Penjaga Hutan", "gender": "m", "romance": false,
		"color": [0.42, 0.5, 0.36], "home": [-86.0, 21.0],
		"likes": ["jamur", "bubur", "madu"], "dislikes": ["kayu", "emas"],
		"intro": "Jembatan itu akhirnya tersambung. Berarti sungai sudah memilih orangnya. Aku Wiryo. Pelankan langkahmu, hutan sedang tidur siang.",
		"chat": {
			"spring": ["Jamur tumbuh sehabis hujan. Ambil secukupnya, sisakan untuk rusa.", "Pohon tua di sana lebih tua dari namaku."],
			"summer": ["Lebah sedang sibuk. Minta izin dulu sebelum mengambil madu.", "Kuil itu bukan tenggelam. Ia menunduk."],
			"autumn": ["Daun jatuh bukan karena mati. Ia pulang.", "Aku mengenal langkah kakekmu. Langkahmu mirip."],
			"winter": ["Hutan diam bukan berarti kosong.", "Nyalakan api kecil saja. Yang besar menakuti bintang."],
		},
		"heart": {0: "Yang dicari orang kota biasanya sudah ada di sakunya sendiri.", 300: "Kakekmu pernah duduk di batu yang sama denganmu.", 600: "Kalau aku tak ada nanti, titip hutan ini."},
	},
	"tejo": {
		"name": "Tejo", "role": "Cucu Nenek Siti", "gender": "m", "romance": false,
		"color": [0.95, 0.65, 0.3], "home": [17.0, 30.0],
		"likes": ["kue", "stroberi", "madu", "semangka"], "dislikes": ["bawang", "paprika", "ramuan"],
		"intro": "Kamu petani baru itu, ya? Aku Tejo! Umurku delapan setengah. Setengahnya penting!",
		"chat": {
			"spring": ["Aku balapan sama ayam Pak Yanto. Aku kalah, tapi tipis!", "Kata Bu Laras, awan itu air yang lagi naik kelas."],
			"summer": ["Semangka itu buah paling jujur. Luarnya garis-garis, dalamnya senang!", "Aku bisa tahan napas seratus detik. Hitungnya cepat, sih."],
			"autumn": ["Tumpukan daun itu markasku. Kata sandinya: kentang.", "Nenek bilang jangan ganggu petani. Aku cuma lihat dari dekat, kok."],
			"winter": ["Aku bikin manusia salju mirip Pak Kadir. Beliau tersinggung.", "Boleh minta sup? Buat manusia saljuku. Eh, buat aku deh."],
		},
		"heart": {0: "Nanti kalau besar aku mau punya kebun juga. Yang tanamannya bisa lari!", 300: "Kamu sekarang anggota markas daun. Selamat, ya!", 600: "Kamu kakak favoritku. Jangan bilang ayamnya Pak Yanto."},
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
	"laras": {
		200: ["Laras memintamu memegang ujung senar yang kendur.", "\"Jangan bergerak... nah. Lihat? Kau ternyata bagian dari lagunya.\""],
		400: ["Laras mengajakmu duduk di bawah kincir saat senja.", "\"Aku pindah ke sini karena kota terlalu berisik. Ternyata aku cuma butuh satu suara yang tepat.\""],
		600: ["Anak-anak menyanyikan lagu ciptaan Laras di balai desa.", "\"Mereka salah di bait kedua. Aku sengaja tidak membetulkan. Lebih bagus begitu.\""],
		800: ["Laras menyerahkan selembar partitur dengan satu baris kosong.", "\"Baris ini belum kuisi. Aku menunggu... ya, aku menunggu kamu.\""],
	},
	"arif": {
		200: ["Arif mengajakmu melihat peta tambang.", "\"Kau boleh tahu rahasia lapis tiga. Jangan cerita ke siapa pun.\""],
		400: ["Arif berbagi bekal saat kalian bekerja sampai malam.", "\"Bekal istriku dulu suka begini. Eh... maaf, bukan maksud apa-apa.\""],
		600: ["Arif menemukan kristal kecil dan menyerahkannya padamu.", "\"Dulu aku kumpulkan buat diriku. Sekarang buatmu.\""],
		800: ["Arif menatapmu serius di mulut tambang.", "\"Kalau kau mau, ruang harta karun itu... bisa jadi milik kita berdua.\""],
	},
}

# Misi ada di scripts/autoload/story.gd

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
	{"id": "b_laut", "name": "Hasil Laut & Sungai", "items": {"kembung": 2, "teri": 3, "mujair": 2, "kakap": 1, "kerang": 3}, "rm": 1600, "ri": {"sup_ikan": 2}},
	{"id": "b_cinta", "name": "Karangan Bunga", "items": {"mawar": 1, "marigold": 1, "aster": 1, "crocus": 1}, "rm": 2500, "ri": {"permata": 2}},
	{"id": "b_sunga", "name": "Persembahan Sungai", "items": {"marigold": 2, "mawar": 2}, "rm": 1000, "ri": {"permata": 1}},
]

# ---------------------------------------------------------------------------
# Festival. season: -1 = tiap musim. day = hari ke- dalam musim.
# ---------------------------------------------------------------------------
const FESTIVALS := [
	{"id": "f_bunga", "season": 0, "day": 13, "name": "Festival Bunga Semi", "desc": "Lomba kebun terindah di alun-alun. Hadiah: benih langka + uang.", "rm": 500, "ri": {"benih_stroberi": 5}},
	{"id": "f_panas", "season": 1, "day": 13, "name": "Pesta Api Panas", "desc": "Pesta malam musim panas dengan kue & obrolan. Warga senang!", "rm": 400, "ri": {"kue": 3}},
	{"id": "f_lomba", "season": 2, "day": 13, "name": "Pasca Panen Gugur", "desc": "Lomba panen tahunan. Bawa hasil panen terbaikmu ke alun-alun!", "rm": 0, "ri": {}},
	{"id": "f_salju", "season": 3, "day": 13, "name": "Festival Salju", "desc": "Perayaan hangat di tengah salju. Sup gratis untuk semua!", "rm": 300, "ri": {"sup": 3}},
	{"id": "f_tahun", "season": 3, "day": 27, "name": "Tahun Baru Desa", "desc": "Desa Sungai Emas merayakan tahun baru. Semua warga bahagia.", "rm": 1000, "ri": {"ramuan": 2}},
	{"id": "f_pasar", "season": -1, "day": 20, "name": "Pasar Tani Desa", "desc": "Harga benih di toko diskon 40% hari ini!", "rm": 0, "ri": {}},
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
	if CROPS.has(id):
		return CROPS[id]["name"]
	if FISH.has(id):
		return FISH[id]["name"]
	return id

static func sellable(id: String) -> bool:
	return not (TOOLS.has(id) or id == "cincin" or id == "ayam" or id.begins_with("benih_")) and sell_price(id) > 0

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
	if FISH.has(id):
		return int(FISH[id]["sell"])
	return 0

static func seeds_for_season(season_key: String) -> Array:
	var out := []
	for cid in CROPS:
		if CROPS[cid]["season"] == season_key and int(CROPS[cid]["seed"]) > 0:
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
	if FISH.has(id):
		return col(FISH[id]["color"])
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
	# 2 = suka, 1 = netral, 0 = tidak suka
	var npc: Dictionary = NPCS[npc_id]
	if (npc["likes"] as Array).has(item_id):
		return 2
	if (npc["dislikes"] as Array).has(item_id):
		return 0
	if item_id.begins_with("benih_") or CROPS.has(item_id) or ITEMS.has(item_id) or FISH.has(item_id):
		return 1
	return -1

static func field_of(idx: int) -> int:
	var base := 0
	for i in FIELDS.size():
		var n := int(FIELDS[i][2]) * int(FIELDS[i][3])
		if idx < base + n:
			return i
		base += n
	return -1

static func plot_total() -> int:
	var n := 0
	for f in FIELDS:
		n += int(f[2]) * int(f[3])
	return n
