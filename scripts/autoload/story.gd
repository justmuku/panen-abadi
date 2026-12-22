class_name Story
extends RefCounted
## Cerita dan misi. Menambah misi = menambah satu baris.
## Kolom: id, bab, judul, petunjuk, jenis, target, jumlah, pemberi, prasyarat, uang, hadiah, tambahan
## Jenis:
##   talk / talk_many / meet          bicara dengan warga (setelah misi aktif)
##   deliver {barang: n} "to"         serahkan barang ke warga, barang benar-benar diambil
##   count "kunci"                    penghitung (till, plant, harvest_total, fish_total, ...)
##   counts {kunci: n}                beberapa penghitung
##   flag / wflag / own / visit / bundle / bundle_all / chickens / cows / hearts_any / money / married / house / quests
## Tambahan: say (dialog saat selesai), unlock, wunlock, total (hitung sejak awal main), hearts (syarat buka), night, energy

const CHAPTERS := {
	1: ["Pulang ke Sungai Emas", "Surat itu cuma tiga kalimat. \"Kebun kakekmu masih menunggu. Tanahnya masih hangat. Pulanglah.\" Kamu turun dari bus terakhir dengan satu cangkul, satu penyiram, dan 500g."],
	2: ["Buku Harian Kakek", "Di bawah lantai rumah tua, ada sampul buku harian tanpa isi. Tujuh halamannya hilang. Kakek Surya sengaja menitipkannya ke orang-orang yang ia percaya."],
	3: ["Balai Desa Berdebu", "Dulu semua keputusan desa lahir di pendopo ini. Sekarang yang rapat cuma laba-laba. Pak Kadir ingin lampunya menyala lagi."],
	4: ["Laut dan Mercusuar", "Halaman ketiga berbau garam. Di selatan desa ada laut, dan sebuah mercusuar yang sudah lama lupa cara menyala."],
	5: ["Perut Gunung", "Kakek menulis: \"Sungai ini tidak lahir dari hujan. Ia lahir dari dalam batu.\" Jawabannya ada di tambang utara."],
	6: ["Hati Desa", "Desa mulai ramai. Orang-orang mengetuk pintumu bukan karena butuh, tapi karena ingin. Kakek pernah menulis bahwa itu panen yang paling sulit."],
	7: ["Rahasia Hutan Barat", "Di seberang jembatan, pepohonan menunduk ke arah yang sama. Seseorang masih menjaga sesuatu di sana."],
	8: ["Musim Paceklik", "Pagi ini air sungai turun sejengkal. Besoknya sejengkal lagi. Warga berusaha tertawa, tapi mata mereka terus melirik ke hulu."],
	9: ["Padi Abadi", "Ketujuh halaman sudah lengkap. Disusun berdampingan, tulisan Kakek membentuk gambar: sebutir padi yang bercahaya."],
	10: ["Panen Abadi", "Kakek tidak mewariskan kebun. Ia mewariskan pekerjaan yang belum selesai, dan keyakinan bahwa kamu sanggup menyelesaikannya."],
	12: ["Hutan Pinus", "Jauh di barat laut, melewati kuil, ada asap tipis di antara pinus. Seseorang menghitung pohon di sana, satu per satu, dan belum pernah selesai."],
	13: ["Pulau Kelapa", "Dari mercusuar yang menyala lagi, terlihat titik gelap di tengah laut. Pak Jaya memandangnya lama. \"Dulu ada orang di sana,\" katanya. \"Berisik sekali.\""],
	14: ["Rumah yang Hidup", "Rumah Kakek terlalu lama kosong. Paku-pakunya kesepian, lantainya berderit memanggil. Sudah waktunya rumah itu punya cerita lagi."],
	15: ["Kawan Berkaki Empat", "Setiap sore ada bunyi langkah kecil di belakang kandang Yanto. Terlalu ringan untuk sapi, terlalu sopan untuk ayam."],
	16: ["Alun-Alun Menari", "Hari ke-13 dan ke-20 tiap musim, seluruh desa berkumpul di alun-alun. Katanya dulu Kakek Surya selalu kalah balap karung, dan selalu tertawa paling keras."],
	11: ["Kisah Cinta", "Cerita ini berjalan dengan iramanya sendiri. Tidak perlu buru-buru."],
	0: ["Cerita Warga", "Permintaan kecil dari tetangga."],
}

const Q := [
	# ================= BAB 1 =================
	["q01", 1, "Selamat Datang", "Temui Pak Kadir di dekat alun-alun desa. Ikuti panah emas.", "talk", "kadir", 1, "kadir", [], 50, {}, {"say": [["kadir", "Nah, ini dia. Mata kakekmu persis begitu. Penasaran, tapi sopan."], ["kadir", "Namaku Kadir, kepala desa. Rumah kakekmu di tenggara, kebunnya tepat di sebelahnya."], ["kadir", "Kenalan dulu dengan warga, ya. Di sini orang lebih penting daripada pupuk."]]}],
	["q02", 1, "Sapa Warga", "Kenalan dengan 4 warga desa mana saja.", "meet", "", 4, "kadir", ["q01"], 100, {}, {}],
	["q03", 1, "Benih Pertama", "Beli benih apa saja di Toko Rina, sebelah barat alun-alun.", "flag", "bought_seed", 1, "rina", ["q02"], 60, {"benih_kentang": 4}, {"say": [["rina", "Pelanggan pertama hari ini! Kentangnya bonus. Kakekmu dulu juga mulai dari kentang."]]}],
	["q04", 1, "Mengolah Tanah", "Cangkul 6 petak di kebunmu. Dekati tanah kebun lalu tekan tombol aksi.", "count", "till", 6, "kadir", ["q03"], 80, {}, {"total": true}],
	["q05", 1, "Tanam", "Tanam 3 benih di petak yang sudah dicangkul.", "count", "plant", 3, "kadir", ["q04"], 100, {"benih_wortel": 3}, {"total": true}],
	["m01", 1, "Siram", "Siram tanaman 5 kali. Tanaman hanya tumbuh kalau disiram atau kena hujan.", "count", "water", 5, "kadir", ["q05"], 80, {}, {"total": true}],
	["q08", 1, "Istirahat yang Baik", "Tidur di rumah. Bisa mulai jam 17, atau kapan saja kalau energimu hampir habis.", "flag", "slept", 1, "kadir", ["m01"], 50, {}, {}],
	["q06", 1, "Panen Pertama", "Rawat tanamanmu sampai siap, lalu panen 3 kali.", "count", "harvest_total", 3, "kadir", ["q08"], 200, {}, {"total": true}],
	["q07", 1, "Kotak Panen", "Jual 3 barang lewat Kotak Panen di dekat rumah.", "count", "ship_total", 3, "rina", ["q06"], 250, {}, {"total": true}],
	["q09", 1, "Peralatan Dasar", "Beli Kapak dan Linggis di Toko Rina.", "own", ["kapak", "linggis"], 1, "rina", ["q07"], 300, {}, {}],
	["q10", 1, "Sambung Silaturahmi", "Bicara dengan Dewi, Bima, dan Yanto.", "talk_many", ["dewi", "bima", "yanto"], 1, "kadir", ["q09"], 350, {}, {"say": [["kadir", "Mereka semua menyukaimu. Yanto bahkan bilang ayamnya setuju."], ["kadir", "Oh ya, Nenek Siti mencarimu. Katanya soal lantai rumah kakekmu yang berderit."]]}],

	# ================= BAB 2 =================
	["d01", 2, "Lantai yang Berderit", "Temui Nenek Siti di sebelah timur alun-alun.", "talk", "siti", 1, "siti", ["q10"], 100, {}, {"say": [["siti", "Papan ketiga dari jendela. Selalu berderit kalau diinjak Surya, kakekmu."], ["siti", "Di bawahnya ada buku harian. Sampulnya saja. Isinya ia sobek jadi tujuh, lalu dititipkan."], ["siti", "Kenapa? Tanya saja pada orang-orangnya. Tapi bawalah sesuatu yang hangat, Nak. Cerita lama gampang kedinginan."]], "unlock": "dapur"}],
	["q14", 2, "Resep Nenek Siti", "Masak Sup Hangat (1 Kentang + 1 Wortel) di menu Dapur, lalu antar ke Nenek Siti.", "deliver", {"sup": 1}, 1, "siti", ["d01"], 200, {"benih_stroberi": 3}, {"to": "siti", "say": [["siti", "Hmm. Kurang garam, kelebihan niat baik. Persis buatan Surya."], ["siti", "Ini halaman pertama. \"Hari ini aku menanam stroberi. Siti menertawakanku karena menanamnya terbalik.\""], ["siti", "Aku tidak menertawakannya. Baiklah, sedikit."]], "page": 1}],
	["q15", 2, "Kandang Ayam", "Beli 1 ayam di Toko Rina. Ia akan tinggal di kandang dekat kebun.", "chickens", "", 1, "yanto", ["q14"], 300, {"pakan": 5}, {}],
	["d04", 2, "Telur untuk Yanto", "Beri pakan ayam di kandang, lalu antar 3 Telur ke Yanto.", "deliver", {"telur": 3}, 1, "yanto", ["q15"], 350, {}, {"to": "yanto", "say": [["yanto", "Telur bagus! Bulat, tapi tidak sombong."], ["yanto", "Kakekmu menitipkan ini waktu aku masih kecil. \"Yanto takut ayam. Hari ini ia memegang satu. Aku menangis, ayamnya juga.\""], ["yanto", "Jangan bilang siapa-siapa soal takut ayam itu, ya."]], "page": 2}],
	["d05", 2, "Teman Baru", "Capai 2 hati dengan 2 warga. Ajak bicara tiap hari dan beri hadiah yang mereka suka.", "hearts_any", 2, 2, "siti", ["d04"], 300, {"kue": 1}, {}],
	["d06", 2, "Tangan Petani", "Panen 20 hasil kebun.", "count", "harvest_total", 20, "kadir", ["d04"], 500, {}, {"energy": 10}],
	["d08", 2, "Bau Garam", "Bawa kedua halaman itu ke Pak Kadir.", "talk", "kadir", 1, "kadir", ["d05", "d06"], 300, {}, {"say": [["kadir", "Tujuh halaman, tujuh orang... Surya memang suka bikin orang repot jalan kaki."], ["kadir", "Halaman ketiga pasti di Jaya, nelayan di pantai selatan. Tapi beliau jarang bicara dengan orang yang tidak bau ikan."], ["kadir", "Sebelum itu, boleh aku minta tolong? Balai desa. Malu aku kalau tamu lihat."]]}],

	# ================= BAB 3 =================
	["q11", 3, "Sapu dan Kayu", "Tebang pohon, kumpulkan 25 Kayu, serahkan ke Pak Kadir.", "deliver", {"kayu": 25}, 1, "kadir", ["d08"], 500, {}, {"to": "kadir", "wunlock": "balai_bersih", "say": [["kadir", "Dua puluh lima, pas! Papan lantainya bisa diganti semua."], ["kadir", "Mulai hari ini Balai Desa buka lagi. Di dalamnya ada daftar Bundle: persembahan warga supaya desa hidup kembali."]]}],
	["b01", 3, "Lantai Batu", "Kumpulkan 20 Batu dengan linggis, antar ke Bima.", "deliver", {"batu": 20}, 1, "bima", ["q11"], 450, {}, {"to": "bima", "say": [["bima", "Batu bagus. Rata di satu sisi. Aku suka barang yang tahu harus menghadap ke mana."], ["bima", "Kalau tenagamu masih ada, jembatan barat juga menunggu."]]}],
	["b02", 3, "Papan Pesanan", "Ambil pesanan di papan alun-alun dan selesaikan 3 pesanan.", "count", "orders", 3, "rina", ["q11"], 500, {}, {}],
	["q12", 3, "Paket Panen Semi", "Selesaikan Bundle 'Panen Semi' di Balai Desa.", "bundle", "b_semi", 1, "kadir", ["q11"], 1000, {}, {"side": true}],
	["q13", 3, "Jembatan Barat", "Bawa 40 Kayu dan 25 Batu ke Bima untuk memperbaiki jembatan sungai.", "deliver", {"kayu": 40, "batu": 25}, 1, "bima", ["b01"], 900, {}, {"to": "bima", "wunlock": "jembatan", "say": [["bima", "Selesai. Kuinjak dua belas kali, tidak bunyi. Kakekmu butuh tiga belas."], ["bima", "Dia yang mengajariku memegang gergaji. Tapi halaman yang kau cari tidak ada padaku. Dia cuma menitipkan paku ini."], ["bima", "Hati-hati di seberang. Hutan itu tidak jahat, cuma tidak suka terburu-buru."]]}],
	["b05", 3, "Lampu Pertama", "Kunjungi Balai Desa malam hari, di atas jam 19.", "visit", "balai", 1, "kadir", ["q13", "b02"], 600, {}, {"night": true, "energy": 10, "say": [["kadir", "Lihat. Menyala. Dua belas tahun aku tidak melihatnya menyala."], ["kadir", "Maaf, mataku kemasukan debu. Debu balai desa memang bandel."]]}],

	# ================= BAB 4 =================
	["l01", 4, "Orang Bau Ikan", "Temui Pak Jaya di pantai selatan.", "talk", "jaya", 1, "jaya", ["b05"], 100, {"pancing": 1}, {"say": [["jaya", "Halaman? Halaman apa. Kau bau pupuk. Pulang."], ["jaya", "...Hmm. Mata Surya. Baiklah. Ambil pancing bekas ini. Kalau kau sudah bau ikan, kita bicara."]]}],
	["l02", 4, "Bau Ikan", "Berdiri di dermaga atau tepi sungai, lalu tangkap 5 ikan.", "count", "fish_total", 5, "jaya", ["l01"], 400, {}, {}],
	["l03", 4, "Mengenal Laut", "Tangkap 4 jenis ikan yang berbeda.", "kinds", "fk_", 4, "jaya", ["l02"], 600, {}, {}],
	["l04", 4, "Halaman yang Asin", "Kembali ke Pak Jaya.", "talk", "jaya", 1, "jaya", ["l03"], 200, {}, {"say": [["jaya", "Nah. Sekarang kau bau ikan."], ["jaya", "\"Jaya kehilangan istrinya di laut malam ini. Mercusuar padam. Aku berjanji akan menyalakannya lagi, tapi tanganku gemetar.\""], ["jaya", "Dia tidak pernah sempat. Aku juga tidak pernah berani."]], "page": 3}],
	["l05", 4, "Janji yang Tertunda", "Bawa 30 Kayu dan 6 Bijih Besi ke Pak Jaya. Batu di luar tambang kadang berisi besi.", "deliver", {"kayu": 30, "besi": 6}, 1, "jaya", ["l04"], 1200, {}, {"to": "jaya", "wunlock": "mercusuar", "say": [["jaya", "Kau sungguh membawanya. Semua."], ["jaya", "Nanti malam. Datanglah ke mercusuar nanti malam."]]}],
	["l06", 4, "Cahaya di Ujung Laut", "Datang ke mercusuar di atas jam 19.", "visit", "mercusuar", 1, "jaya", ["l05"], 1000, {}, {"night": true, "energy": 10, "say": [["jaya", "...Menyala."], ["jaya", "Dik, lihat. Sudah menyala lagi."], ["", "Pak Jaya tidak bicara lagi malam itu. Tapi ia tersenyum sampai lampunya berputar tujuh kali."]]}],
	["l07", 4, "Sup untuk Bu Guru", "Laras belum makan seharian. Masak Sup Ikan (Kembung + Herbal) lalu antar kepadanya.", "deliver", {"sup_ikan": 1}, 1, "laras", ["l06"], 700, {}, {"to": "laras", "say": [["laras", "Astaga, aku lupa makan. Lagi. Nadanya hampir ketemu, soalnya."], ["laras", "Sebentar... kakekmu Surya? Buku nadaku pemberian beliau! Ada selembar yang bukan lagu di dalamnya."], ["laras", "\"Kalau sungai diam, jangan dengarkan airnya. Dengarkan batunya.\" Aku kira itu lirik."]], "page": 4}],

	# ================= BAB 5 =================
	["q17", 5, "Gerbang Tambang", "Bawa 20 Kayu ke Arif untuk memperbaiki gerbang tambang di utara.", "deliver", {"kayu": 20}, 1, "arif", ["l07"], 500, {}, {"to": "arif", "wunlock": "tambang", "say": [["arif", "Penyangganya kuat lagi. Kau boleh masuk, asal ingat satu hal: kalau batu bernyanyi, mundur."], ["arif", "...Itu bercanda. Setengahnya."]]}],
	["q18", 5, "Bijih Pertama", "Tambang 8 Bijih Besi di dalam tambang.", "count", "mine:besi", 8, "arif", ["q17"], 600, {}, {}],
	["q19", 5, "Alat yang Layak", "Minta Arif menaikkan Kapak ke level 2 (500g + 5 Besi).", "flag", "axe_t2", 1, "arif", ["q18"], 500, {}, {}],
	["t01", 5, "Linggis Level 2", "Minta Arif menaikkan Linggis ke level 2.", "flag", "pick_t2", 1, "arif", ["q18"], 500, {}, {}],
	["t02", 5, "Pintu Kedua", "Bawa 10 Bijih Besi dan 15 Batu ke Arif untuk membuka tambang dalam.", "deliver", {"besi": 10, "batu": 15}, 1, "arif", ["t01", "q19"], 1000, {}, {"to": "arif", "wunlock": "tambang_dalam", "say": [["arif", "Pintu itu kututup sendiri lima tahun lalu. Ada cahaya di dalam. Aku tidak takut gelap, tapi aku takut cahaya itu."], ["arif", "Kau duluan. Aku... jaga pintu."]]}],
	["q20", 5, "Emas & Permata", "Di tambang dalam, dapatkan 4 Bijih Emas dan 2 Batu Permata.", "counts", {"mine:emas": 4, "mine:permata": 2}, 1, "arif", ["t02"], 1500, {}, {}],
	["t03", 5, "Batu yang Berdenyut", "Cari 3 Pecahan Kristal Sungai di tambang dalam.", "count", "mine:pecahan", 3, "arif", ["t02"], 1200, {}, {"energy": 10}],
	["t04", 5, "Lahir dari Batu", "Tunjukkan kristal itu ke Arif.", "talk", "arif", 1, "arif", ["t03", "q20"], 600, {}, {"say": [["arif", "Berdenyut... seperti jantung. Jadi bukan aku yang gila."], ["arif", "Kakekmu pernah ke sini. Ia bilang simpan ini sampai ada orang kedua yang melihat cahaya itu."], ["arif", "\"Jantung sungai pecah. Kepingannya kusimpan di tempat paling gelap, supaya tetap ingin bersinar.\""]], "page": 5}],
	["q21", 5, "Paket Tambang", "Selesaikan Bundle 'Tambang' di Balai Desa.", "bundle", "b_tambang", 1, "kadir", ["q20"], 2000, {}, {"side": true}],

	# ================= BAB 6 =================
	["c01", 6, "Lagu Tanpa Akhir", "Laras ingin bertanya sesuatu. Temui dia di dekat kincir angin.", "talk", "laras", 1, "laras", ["t04"], 200, {}, {"say": [["laras", "Aku mau bikin lagu desa. Tapi aku cuma tahu bagian sedihnya."], ["laras", "Bantu aku? Berbuat baiklah ke orang-orang. Nanti kuintip dari jauh, lalu kucatat nadanya. Tidak aneh, kan?"]]}],
	["c02", 6, "Nada Kebaikan", "Selesaikan 6 pesanan warga di papan alun-alun.", "count", "orders", 6, "laras", ["c01"], 1000, {}, {}],
	["q22", 6, "Tangan yang Memberi", "Beri 10 hadiah kepada warga. Satu warga satu hadiah per hari.", "count", "gift_total", 10, "dewi", ["c01"], 800, {}, {}],
	["c04", 6, "Dapur Umum", "Masak 8 hidangan apa saja.", "count", "cook_total", 8, "siti", ["c01"], 900, {}, {}],
	["c05", 6, "Lima Pintu Terbuka", "Capai 4 hati dengan 5 warga.", "hearts_any", 4, 5, "laras", ["c02", "q22"], 1500, {}, {"energy": 10}],
	["c06", 6, "Bait yang Hilang", "Dengarkan lagu Laras yang hampir jadi.", "talk", "laras", 1, "laras", ["c05", "c04"], 500, {}, {"say": [["laras", "Dengar ini. Bagian Pak Jaya kubuat pelan. Bagian Tejo... yah, bagian Tejo berisik."], ["laras", "Sekarang bagian sedihnya terdengar seperti pintu, bukan dinding. Terima kasih."], ["laras", "Oh! Tadi ada kakek-kakek di seberang jembatan. Ia bersenandung lagu yang sama. Padahal belum pernah kumainkan."]]}],
	["q16", 6, "Paket Gugur", "Selesaikan Bundle 'Panen Gugur' di Balai Desa.", "bundle", "b_gugur", 1, "kadir", ["c01"], 1500, {}, {"side": true}],
	["q23", 6, "Lomba Panen Gugur", "Menangkan Pasca Panen Gugur (Gugur hari 13). Syarat menang: 25 kali panen di musim itu.", "flag", "menang_lomba", 1, "kadir", ["c01"], 2000, {}, {"side": true}],

	# ================= BAB 7 =================
	["q26", 7, "Jejak Lama", "Tanyakan kakek di seberang jembatan pada Pak Kadir dan Nenek Siti.", "talk_many", ["kadir", "siti"], 1, "dewi", ["c06"], 800, {}, {"say": [["siti", "Wiryo masih hidup? Astaga. Dia dan Surya dulu bersahabat, sampai sungai itu sakit."]]}],
	["h01", 7, "Penjaga Hutan", "Seberangi jembatan dan temui Mbah Wiryo.", "talk", "wiryo", 1, "wiryo", ["q26"], 300, {}, {"say": [["wiryo", "Kau datang membawa bau sup, ikan, dan besi. Berarti kau sudah mendengarkan semua orang."], ["wiryo", "Aku lapar. Ceritanya nanti. Jamur dulu."]]}],
	["h02", 7, "Jamur Dulu", "Petik 6 Jamur Hutan untuk Mbah Wiryo. Jamur baru tumbuh tiap pagi di hutan.", "deliver", {"jamur": 6}, 1, "wiryo", ["h01"], 500, {"madu": 1}, {"to": "wiryo", "say": [["wiryo", "Enam. Tidak lebih. Kau tahu batas. Surya butuh dua puluh tahun untuk belajar itu."], ["wiryo", "Dulu jantung sungai bersinar di kuil. Orang-orang mengambil emasnya sedikit demi sedikit. Suatu malam, ia retak."]]}],
	["h03", 7, "Kaki Penjelajah", "Petik 15 hasil alam: jamur, herbal, kerang, atau madu.", "count", "forage_total", 15, "wiryo", ["h02"], 700, {}, {}],
	["q27", 7, "Kuil Tenggelam", "Kembalikan 3 Batu Permata dan 4 Bijih Emas lewat Mbah Wiryo untuk membangunkan kuil.", "deliver", {"permata": 3, "emas": 4}, 1, "wiryo", ["h03"], 2500, {}, {"to": "wiryo", "wunlock": "kuil", "say": [["wiryo", "Orang mengambil, kau mengembalikan. Kuil itu akan bingung sebentar."], ["wiryo", "Bawalah bunga ke altarnya. Dua marigold, dua mawar. Surya selalu lupa yang kedua."]]}],
	["q28", 7, "Persembahan Bunga", "Persembahkan 2 Marigold dan 2 Mawar di altar kuil.", "bundle", "b_sunga", 1, "wiryo", ["q27"], 1500, {}, {"wunlock": "berkat_sungai", "say": [["", "Air di sekitar altar naik setinggi mata kaki, hangat, lalu surut. Di atas batu tertinggal selembar kertas yang kering."], ["", "\"Aku yang mengambil emas terakhir. Untuk obat istriku. Aku tidak menyesal, dan aku menyesal setiap hari.\""]], "page": 6}],
	["h06", 7, "Dua Sahabat", "Ceritakan halaman itu ke Mbah Wiryo.", "talk", "wiryo", 1, "wiryo", ["q28"], 800, {}, {"energy": 10, "say": [["wiryo", "Jadi itu sebabnya ia tidak pernah datang lagi. Bodoh. Aku sudah tahu sejak malam itu."], ["wiryo", "Aku menunggu tiga puluh tahun untuk bilang tidak apa-apa. Sekarang kubilang padamu saja, ya. Tidak apa-apa."]]}],

	# ================= BAB 8 =================
	["p01", 8, "Sejengkal Lagi", "Air sungai turun. Tanyakan keadaan Dewi, Bima, Yanto, dan Pak Jaya.", "talk_many", ["dewi", "bima", "yanto", "jaya"], 1, "kadir", ["h06"], 600, {}, {"say": [["kadir", "Jadi semua merasakannya. Ikan menepi, ayam gelisah, kayu mengerut."], ["kadir", "Sungai menghabiskan sisa tenaganya untuk memberkatimu. Sekarang giliran kita menjaganya."]]}],
	["p02", 8, "Demam di Desa", "Buat 4 Ramuan Bunga (2 Herbal + 1 Jamur) untuk Dewi.", "deliver", {"ramuan": 4}, 1, "dewi", ["p01"], 900, {}, {"to": "dewi", "say": [["dewi", "Cukup untuk anak-anak dulu. Tejo sudah bisa cerewet lagi, itu tanda bagus."], ["dewi", "Kau sendiri jangan sampai tumbang. Itu perintah medis."]]}],
	["p03", 8, "Air Setiap Pagi", "Siram tanaman 60 kali. Kebun yang basah membantu mata air.", "count", "water", 60, "kadir", ["p01"], 1000, {}, {}],
	["p04", 8, "Lumbung Bersama", "Bawa 3 Telur, 2 Susu, dan 10 Kayu ke Pak Kadir untuk dapur darurat. Sapi bisa dibeli di Yanto.", "deliver", {"telur": 3, "susu": 2, "kayu": 10}, 1, "kadir", ["p01"], 1400, {}, {"to": "kadir", "say": [["kadir", "Semua orang makan malam ini. Satu meja panjang, tidak ada yang duduk sendirian."], ["kadir", "Kakekmu pernah membuat meja itu. Baru sekarang terpakai penuh."]]}],
	["p05", 8, "Pintu Air", "Bawa 60 Kayu dan 50 Batu ke Bima untuk membangun pintu air dan membuka lahan selatan.", "deliver", {"kayu": 60, "batu": 50}, 1, "bima", ["p02", "p03", "p04"], 2000, {}, {"to": "bima", "wunlock": "lahan2", "energy": 10, "say": [["bima", "Pintu airnya jadi. Airnya ditahan sedikit, dibagi rata. Lahan selatanmu sekarang bisa ditanami."], ["bima", "Waktu menggali pondasi, aku menemukan kaleng biskuit. Ada kertas di dalamnya. Kau saja yang baca."], ["", "\"Untuk cucuku. Kalau kau membaca ini, berarti kau sudah bertemu semua orang. Itulah rahasianya. Bukan emasnya.\""]], "page": 7}],
	["p06", 8, "Panen di Tengah Paceklik", "Panen 60 hasil kebun.", "count", "harvest_total", 60, "siti", ["p05"], 2500, {}, {}],

	# ================= BAB 9 =================
	["a01", 9, "Tujuh Halaman", "Susun ketujuh halaman bersama Nenek Siti.", "talk", "siti", 1, "siti", ["p06"], 500, {}, {"say": [["siti", "Geser yang ini. Bukan, yang itu. Nah... lihat, Nak. Garisnya bersambung."], ["siti", "Padi Abadi. Surya bilang itu dongeng supaya aku mau tidur siang."], ["siti", "Kalau ditanam dengan jantung sungai, ia tumbuh di musim apa pun. Wiryo pasti menyimpan benihnya."]]}],
	["a02", 9, "Jantung yang Utuh", "Bawa 6 Pecahan Kristal Sungai ke Mbah Wiryo.", "deliver", {"pecahan": 6}, 1, "wiryo", ["a01"], 1500, {"benih_padi_abadi": 4}, {"to": "wiryo", "say": [["wiryo", "Enam keping. Dengar? Denyutnya sama semua sekarang."], ["wiryo", "Empat benih. Tidak ada yang kelima. Tanam di tanah yang kau cintai, jangan di tanah yang paling subur."]]}],
	["a03", 9, "Empat Benih", "Tanam 4 benih Padi Abadi di kebunmu. Tumbuh di semua musim.", "count", "plant:padi_abadi", 4, "wiryo", ["a02"], 500, {}, {}],
	["a04", 9, "Menunggu", "Rawat dan panen 4 Padi Abadi. Siram tiap hari sampai bercahaya.", "count", "harvest:padi_abadi", 4, "wiryo", ["a03"], 3000, {}, {"energy": 10}],
	["a05", 9, "Untuk yang Menunggu", "Antar 1 Padi Abadi ke Nenek Siti.", "deliver", {"padi_abadi": 1}, 1, "siti", ["a04"], 2000, {}, {"to": "siti", "say": [["siti", "Hangat. Seperti tangannya."], ["siti", "Surya, kamu dengar? Ternyata bukan dongeng. Aku minta maaf sudah pura-pura tidur."]]}],
	["a06", 9, "Dikembalikan", "Antar 1 Padi Abadi ke Mbah Wiryo untuk ditanam kembali di hulu.", "deliver", {"padi_abadi": 1}, 1, "wiryo", ["a05"], 3000, {}, {"to": "wiryo", "wunlock": "rumah_kaca", "say": [["wiryo", "Kau memberikannya. Surya menyimpan, kau memberikan. Itu bedanya."], ["", "Malam itu, di hulu, air naik lagi. Pelan, seperti orang yang baru bangun tidur."], ["wiryo", "Warga membangun sesuatu di timur rumahmu. Rumah kaca. Pura-puralah kaget."]]}],

	# ================= BAB 10 =================
	["f01", 10, "Rumah Besar", "Naikkan rumahmu sampai level 3.", "house", "", 3, "bima", ["a06"], 5000, {}, {}],
	["q31", 10, "Semua Bundle Balai", "Selesaikan semua Bundle Balai Desa.", "bundle_all", "", 1, "kadir", ["a06"], 10000, {}, {}],
	["q32", 10, "Panen Raya", "Panen total 300 kali sepanjang hidupmu.", "count", "harvest_total", 300, "rina", ["a06"], 6000, {}, {"total": true}],
	["f04", 10, "Tetangga Teladan", "Selesaikan 15 pesanan warga.", "count", "orders", 15, "rina", ["a06"], 5000, {}, {}],
	["f05", 10, "Semua Orang Penting", "Capai 6 hati dengan 6 warga.", "hearts_any", 6, 6, "siti", ["a06"], 6000, {}, {}],
	["f06", 10, "Legenda Sungai", "Tangkap Arwana Emas di sungai.", "count", "fish:arwana", 1, "jaya", ["a06"], 4000, {}, {"total": true}],
	["q33", 10, "Sejahtera", "Miliki 100.000g.", "money", "", 100000, "rina", ["a06"], 10000, {}, {"side": true}],
	["q34", 10, "Warga Terhormat", "Selesaikan semua misi Bab 10 selain Sejahtera.", "quests", ["f01", "q31", "q32", "f04", "f05", "f06"], 1, "kadir", ["f01", "q31", "q32", "f04", "f05", "f06"], 25000, {}, {}],
	["f08", 10, "Lagu yang Selesai", "Temui Laras di dekat kincir.", "talk", "laras", 1, "laras", ["q34"], 1000, {}, {"say": [["laras", "Lagunya selesai. Baris terakhirnya bukan kata. Cuma suara orang menyiram tanaman di pagi hari."], ["laras", "Kurekam diam-diam dari pagar kebunmu. Maaf, ya."]]}],
	["q35", 10, "Panen Abadi", "Temui Pak Kadir di alun-alun. Seluruh warga sudah menunggu.", "talk", "kadir", 1, "kadir", ["f08"], 10000, {}, {"unlock": "tamat", "say": [["kadir", "Kau tahu kenapa kakekmu menulis surat itu? Bukan supaya kebunnya terurus."], ["kadir", "Ia menulis padaku: \"Cucuku kesepian di kota. Buatkan ia alasan untuk pulang.\""], ["kadir", "Jadi kami semua pura-pura butuh bantuan. Lalu, entah sejak kapan, kami tidak pura-pura lagi."], ["", "Matahari turun di balik Sungai Emas. Besok pagi, tanaman tetap harus disiram. Untuk pertama kalinya, itu terdengar seperti kabar baik."], ["", "PANEN ABADI. Terima kasih sudah bermain. Ceritamu terus berjalan selama kamu mau."]]}],

	# ================= KISAH CINTA (bebas, tidak menghalangi cerita) =================
	["k01", 11, "Bunga Pertama", "Beri 5 hadiah kepada Rina, Dewi, Laras, Bima, atau Arif.", "count", "gift_romance", 5, "dewi", ["q10"], 500, {}, {"total": true}],
	["q24", 11, "Cincin Pernikahan", "Buat Cincin di Dapur & Kerajinan: 2 Emas + 1 Permata.", "own", ["cincin"], 1, "kadir", ["k01"], 100, {}, {"on_open": "cincin_resep"}],
	["q25", 11, "Lamaran", "Capai 10 hati dengan orang pilihanmu, lalu lamar dengan cincin.", "married", "", 1, "kadir", ["q24"], 3000, {}, {}],
	["k04", 11, "Meja untuk Dua", "Masak 5 hidangan setelah menikah.", "count", "cook_total", 5, "siti", ["q25"], 1500, {}, {}],
	["q30", 11, "Rumah Tangga", "Sambut anggota keluarga baru, 30 hari setelah menikah.", "flag", "anak_lahir", 1, "kadir", ["k04"], 5000, {}, {}],

	# ================= HUTAN PINUS (bebas) =================
	["w01", 12, "Asap di Antara Pinus", "Ikuti jalan dari kuil ke barat laut dan temui penjaga hutan pinus.", "talk", "sekar", 1, "sekar", ["h02"], 400, {}, {"say": [["sekar", "Mbah Wiryo yang menyuruhmu? Dia kirim salam lewat burung gagak. Gagaknya lupa pesannya."], ["sekar", "Kalau mau membantu, mulai dari yang kecil. Perutku kecil, tapi kosong."]]}],
	["w02", 12, "Sarapan Penjaga Hutan", "Petik 5 Beri Hutan di antara pinus untuk Sekar. Tumbuh lagi tiap pagi.", "deliver", {"beri": 5}, 1, "sekar", ["w01"], 500, {}, {"to": "sekar", "say": [["sekar", "Lima. Satu untukku, satu untuk musang, tiga... juga untukku."], ["sekar", "Kamu sudah lihat air terjunnya? Belum? Pergi sekarang. Aku tunggu ceritanya."]]}],
	["w03", 12, "Suara di Balik Tebing", "Datangi air terjun di utara rumah Sekar.", "visit", "air_terjun", 1, "sekar", ["w02"], 400, {}, {"say": [["", "Airnya jatuh dari tebing setinggi tiga rumah. Kabutnya dingin di pipi, dan suaranya menenggelamkan semua pikiran."]]}],
	["w04", 12, "Ikan yang Tidak Pernah ke Laut", "Tangkap 3 ikan di danau air terjun.", "count", "fish_danau", 3, "sekar", ["w03"], 700, {}, {}],
	["w05", 12, "Tempat Duduk Bersama", "Bawa 40 Kayu dan 15 Batu ke Sekar untuk membuat perkemahan di tepi danau.", "deliver", {"kayu": 40, "batu": 15}, 1, "sekar", ["w04"], 1200, {}, {"to": "sekar", "wunlock": "kemah", "say": [["sekar", "Kayu mati, ya, kan? Bukan nomor 212? ...Baik, aku percaya."], ["sekar", "Dulu aku cuma butuh satu tempat duduk. Sekarang kubuat empat. Aneh, ya."]]}],
	["w06", 12, "Malam Kunang-Kunang", "Datang ke perkemahan di atas jam 19.", "visit", "air_terjun", 1, "sekar", ["w05"], 900, {}, {"night": true, "energy": 10, "say": [["", "Kunang-kunang naik dari rumput, pelan, seperti lampu desa yang belajar terbang."], ["", "Di seberang api, Sekar menghitung mereka dalam bisikan. Ia sengaja melewatkan angka tujuh, supaya tidak cepat habis."]]}],
	["w07", 12, "Biji dari Kaki Gunung", "Temui Sekar. Ia menemukan sesuatu di laci lamanya.", "talk", "sekar", 1, "sekar", ["w06"], 300, {"benih_kopi": 6}, {"say": [["sekar", "Benih kopi. Peninggalan ibuku. Ia mau menanamnya di tanah yang ada orangnya, bukan cuma pohonnya."], ["sekar", "Tumbuh di musim apa pun dan bisa dipanen berulang. Kalau kurang, minta lagi padaku."]]}],
	["w08", 12, "Kebun Kopi", "Panen 6 Kopi di kebunmu.", "count", "harvest:kopi", 6, "sekar", ["w07"], 1200, {}, {}],
	["w09", 12, "Dua Cangkir", "Buat 2 Kopi Susu (2 Kopi + 1 Susu), lalu antar ke Sekar.", "deliver", {"kopi_susu": 2}, 1, "sekar", ["w08"], 1800, {}, {"to": "sekar", "say": [["sekar", "Dua? Oh. Satu untukmu. Aku lupa bahwa orang minum bersama."], ["sekar", "Rasanya seperti dapur ibuku. Sebentar. Ada asap kena mataku. Dari... pohon itu."]]}],
	["w10", 12, "Pohon Nomor 4.813", "Tangkap Sidat Raksasa, penunggu danau yang diceritakan ibu Sekar.", "count", "fish:sidat", 1, "sekar", ["w09"], 3000, {}, {"total": true}],
	["w11", 12, "Menanam yang Baru", "Bawa 10 Buah Pinus ke Sekar.", "deliver", {"buah_pinus": 10}, 1, "sekar", ["w09"], 1500, {}, {"to": "sekar", "energy": 10, "say": [["sekar", "Kita tanam sepuluh-sepuluhnya. Aku tidak akan menghitungnya dulu."], ["sekar", "Selama ini aku menghitung supaya tidak ada yang hilang tanpa ketahuan. Ternyata lebih enak menanam."]]}],

	# ================= PULAU KELAPA (bebas) =================
	["i01", 13, "Titik di Tengah Laut", "Tanyakan pulau itu pada Pak Jaya.", "talk", "jaya", 1, "jaya", ["l06"], 300, {}, {"say": [["jaya", "Pulau Kelapa. Ada tukang perahu di sana. Kalau dia tertawa, camar pindah ke darat."], ["jaya", "Perahuku bocor sejak lama. Bawakan bahan, nanti kutambal. Lautnya sendiri tidak pernah menutup pintu."]]}],
	["i02", 13, "Perahu Tua", "Bawa 35 Kayu dan 5 Bijih Besi ke Pak Jaya untuk menambal perahunya.", "deliver", {"kayu": 35, "besi": 5}, 1, "jaya", ["i01"], 900, {}, {"to": "jaya", "wunlock": "perahu", "say": [["jaya", "Sudah kering. Namanya Rosita. Jangan tanya."], ["jaya", "Perahunya menunggu di ujung dermaga. Naik saja, ia sudah hafal jalannya."]]}],
	["i03", 13, "Menyeberang", "Naik perahu di dermaga dan mendaratlah di Pulau Kelapa.", "visit", "pulau", 1, "jaya", ["i02"], 600, {}, {}],
	["i04", 13, "Orang Paling Keras Sedunia", "Temui tukang perahu di pulau.", "talk", "togar", 1, "togar", ["i03"], 300, {}, {"say": [["togar", "ROSITA! Kau pulang! ...Oh, dan ada orangnya. Selamat datang juga!"], ["togar", "Jaya masih hidup? Bagus! Bilang padanya utang mainan kartunya masih kuhitung!"]]}],
	["i05", 13, "Awas Kepala", "Kumpulkan 5 Kelapa Muda di pulau untuk Bang Togar.", "deliver", {"kelapa": 5}, 1, "togar", ["i04"], 700, {}, {"to": "togar", "say": [["togar", "Lima kelapa, nol benjol! Kau berbakat!"], ["togar", "Coba temui Nilam di sisi barat. Dia pendiam. Kami saling melengkapi. Menurutku."]]}],
	["i06", 13, "Perajin Kerang", "Temui Nilam di sisi barat pulau.", "talk", "nilam", 1, "nilam", ["i05"], 300, {"benih_nanas": 6}, {"say": [["nilam", "Dia bilang dia melengkapi aku? ...Dia benar, tapi jangan sampai dia tahu."], ["nilam", "Ini tunas nanas. Tanam di kebunmu. Tumbuh di musim apa saja, asal disiram."]]}],
	["i07", 13, "Tirai Kerang", "Bawa 8 Kerang ke Nilam. Banyak di pantai pagi hari.", "deliver", {"kerang": 8}, 1, "nilam", ["i06"], 800, {}, {"to": "nilam", "say": [["nilam", "Kususun jadi tirai. Kalau angin lewat, bunyinya seperti hujan yang sopan."]]}],
	["i08", 13, "Laut yang Lebih Dalam", "Tangkap 4 ikan di perairan pulau.", "count", "fish_pulau", 4, "togar", ["i05"], 900, {}, {}],
	["i09", 13, "Nanas Pertama", "Panen 4 Nanas di kebunmu.", "count", "harvest:nanas", 4, "nilam", ["i06"], 1200, {}, {}],
	["i10", 13, "Minuman Paling Pulau", "Buat 2 Es Kelapa Nanas (1 Kelapa + 1 Nanas) untuk Nilam.", "deliver", {"es_kelapa": 2}, 1, "nilam", ["i09", "i07"], 1600, {}, {"to": "nilam", "say": [["nilam", "Dingin. Manis. Sedikit asam di belakang, seperti mengingat liburan yang sudah selesai."], ["nilam", "Malam nanti naiklah ke puncak. Ada yang mau kutunjukkan, tapi harus kamu lihat sendiri."]]}],
	["i11", 13, "Bintang yang Berkedip", "Naik ke puncak pulau di atas jam 19.", "visit", "puncak", 1, "nilam", ["i10"], 1500, {}, {"night": true, "energy": 10, "say": [["", "Dari sini desa cuma segaris cahaya. Lalu mercusuar berputar, dan sinarnya menyapu wajahmu."], ["", "Di batu puncak ada ukiran tua: dua nama, Jaya dan Melati, dan gambar mercusuar kecil di antaranya."]]}],
	["i12", 13, "Untuk Melati", "Ceritakan ukiran itu ke Pak Jaya.", "talk", "jaya", 1, "jaya", ["i11"], 1200, {}, {"say": [["jaya", "...Masih ada, ya. Kami mengukirnya pakai paku perahu. Tanganku lecet. Dia tertawa."], ["jaya", "Kukira pulau itu sudah melupakan kami. Ternyata aku yang lupa menengok."]]}],
	["i13", 13, "Gubuk di Tepi Pantai", "Bawa 50 Kayu dan 6 Kelapa ke Bang Togar untuk membangun gubuk istirahat.", "deliver", {"kayu": 50, "kelapa": 6}, 1, "togar", ["i12", "i08"], 2500, {}, {"to": "togar", "wunlock": "gubuk", "energy": 10, "say": [["togar", "Gubuk ini untuk siapa saja yang capek! Aku tidak capek. Aku cuma mau duduk SEBENTAR!"], ["togar", "Jaya bilang minggu depan ia mau datang. Dua puluh tahun, dan ia mau datang. Aku harus menyapu pulau."]]}],

	# ================= RUMAH YANG HIDUP (bebas) =================
	["r01", 14, "Pulang Lewat Pintu Depan", "Masuk ke rumahmu dan lihat isinya.", "flag", "masuk_rumah", 1, "bima", ["q10"], 100, {}, {"say": [["", "Ranjang, tungku, dan meja kerja. Selebihnya gema. Di paku dekat jendela tergantung sebuah foto yang miring."]]}],
	["r02", 14, "Kursi Pertama", "Bicara dengan Bima soal rumahmu yang kosong.", "talk", "bima", 1, "bima", ["r01"], 100, {"fr_kursi": 2, "fr_meja": 1, "fr_foto": 1}, {"say": [["bima", "Rumah kosong itu cuma kotak kayu. Ini, dua kursi dan satu meja. Bukan sumbangan. Investasi."], ["bima", "Pasang lewat meja kerja di dekat pintu. Kalau butuh yang lain, bilang saja 'perabot'."]]}],
	["r03", 14, "Letak yang Pas", "Pasang 3 perabot di rumahmu lewat meja kerja.", "count", "furni_placed", 3, "bima", ["r02"], 400, {"fr_tanaman": 1}, {"total": true}],
	["r04", 14, "Warna Baru", "Ganti warna dinding atau lantai rumahmu.", "flag", "ganti_cat", 1, "siti", ["r03"], 300, {"fr_karpet": 1}, {"say": [["siti", "Dulu dindingnya hijau. Surya mengecatnya sendiri, sekalian dengan kucing tetangga. Tidak sengaja."]]}],
	["r05", 14, "Papan Ketiga", "Pasang total 8 perabot supaya rumahmu terasa penuh.", "count", "nyaman", 8, "siti", ["r04"], 900, {"fr_goyang": 1}, {"total": true, "energy": 10, "say": [["siti", "Kudengar lantai rumahmu masih berderit di papan ketiga. Jangan diperbaiki, ya."], ["siti", "Itu cara rumah mengatakan ada yang pulang."]]}],

	# ================= KAWAN BERKAKI EMPAT (bebas) =================
	["u01", 15, "Langkah Kecil", "Tanyakan suara di belakang kandang pada Yanto.", "talk", "yanto", 1, "yanto", ["d04"], 100, {}, {"say": [["yanto", "Ssst. Jangan bilang ayamku. Aku menampung beberapa kucing dan anjing. Mereka datang sendiri, sungguh."], ["yanto", "Kalau kau mau mengajak satu pulang, pilih yang menatapmu paling lama. Atau yang paling pura-pura tidak peduli."]]}],
	["u02", 15, "Yang Memilihmu", "Adopsi seekor kucing atau anjing dari Yanto.", "flag", "punya_piaraan", 1, "yanto", ["u01"], 200, {}, {}],
	["u03", 15, "Garuk di Sini", "Elus piaraanmu 5 kali.", "count", "elus", 5, "yanto", ["u02"], 400, {"fr_boneka": 1}, {"say": [["yanto", "Dia tidur di sepatumu sekarang? Selamat. Itu upacara penerimaan resmi."]]}],
	["u04", 15, "Penghuni Kandang Kosong", "Yanto kedatangan seekor kuda. Bawa 25 Kayu dan 15 Batu untuk memperbaiki palungnya.", "deliver", {"kayu": 25, "batu": 15}, 1, "yanto", ["u02", "q13"], 700, {}, {"to": "yanto", "say": [["yanto", "Palungnya kokoh! Kuda ini datang sendiri tiga malam berturut-turut. Kurasa ia mencari orang yang sering jalan jauh."], ["yanto", "Kau orangnya. Biayanya cuma untuk pelana dan wortel."]]}],
	["u05", 15, "Pelana Merah", "Ambil kuda itu dari Yanto (4000g).", "flag", "punya_kuda", 1, "yanto", ["u04"], 500, {"wortel": 3}, {}],
	["u06", 15, "Angin di Telinga", "Tunggangi kudamu sejauh 1.000 meter.", "count", "kuda_m", 1000, "yanto", ["u05"], 1500, {}, {"energy": 10, "say": [["yanto", "Lihat pipimu, merah semua! Kuda itu juga tersenyum. Kuda bisa tersenyum. Aku sudah riset."]]}],

	# ================= FESTIVAL (bebas) =================
	["v01", 16, "Undangan Terbuka", "Ikut satu lomba saat festival di alun-alun (hari ke-13 atau ke-20 tiap musim, jam 9 sampai 20).", "flag", "main_lomba", 1, "tejo", ["q11"], 500, {}, {"say": [["tejo", "Kamu ikut! Aku tadi teriak namamu sampai suaraku habis. Ini juga lagi teriak, kok. Tidak kedengaran, ya?"]]}],
	["v02", 16, "Dinding Medali", "Kumpulkan 4 medali dari lomba festival.", "count", "medali", 4, "tejo", ["v01"], 1800, {"kue": 2}, {}],
	["v03", 16, "Juara Tiga Lomba", "Raih medali emas di ketiga lomba: Hujan Hadiah, Tabuh Kentongan, dan Balap Karung.", "counts", {"emas_tangkap": 1, "emas_kentongan": 1, "emas_karung": 1}, 1, "kadir", ["v02"], 5000, {}, {"energy": 10, "total": true, "say": [["kadir", "Tiga emas. Kakekmu ikut empat puluh tahun dan tidak pernah dapat satu pun."], ["kadir", "Katanya itu disengaja, supaya selalu ada alasan untuk ikut lagi tahun depan."]]}],

	# ================= CERITA WARGA =================
	["s_se1", 0, "Rumah untuk Musang", "Sekar butuh 20 Kayu untuk kotak sarang.", "deliver", {"kayu": 20}, 1, "sekar", ["w02"], 600, {}, {"to": "sekar", "hearts": 1, "say": [["sekar", "Musangnya sudah pindah masuk sebelum pakunya kering. Tidak sopan. Aku senang."]]}],
	["s_se2", 0, "Selai untuk Musim Dingin", "Buat 3 Selai Beri untuk Sekar.", "deliver", {"selai": 3}, 1, "sekar", ["s_se1"], 1200, {}, {"to": "sekar", "hearts": 3, "say": [["sekar", "Tiga stoples. Kutaruh di jendela supaya cahaya paginya jadi ungu."]]}],
	["s_se3", 0, "Pendengar yang Baik", "Sekar ingin bercerita. Temui dia.", "talk", "sekar", 1, "sekar", ["s_se2"], 900, {"madu": 2}, {"hearts": 5, "say": [["sekar", "Waktu kecil aku tersesat di hutan ini semalaman. Orang-orang bilang aku pasti takut."], ["sekar", "Sebenarnya tidak. Pohon-pohonnya berdiri mengelilingiku sampai pagi. Jadi sekarang giliranku."]]}],
	["s_to1", 0, "Kopi untuk Tukang Perahu", "Antar 4 Kopi ke Bang Togar.", "deliver", {"kopi": 4}, 1, "togar", ["i05", "w08"], 900, {}, {"to": "togar", "hearts": 1, "say": [["togar", "KOPI! Lihat, aku sampai berbisik saking terharunya! ...Itu tadi bisikan!"]]}],
	["s_to2", 0, "Rosita Kedelapan", "Bang Togar butuh 60 Kayu dan 10 Bijih Besi untuk perahu baru.", "deliver", {"kayu": 60, "besi": 10}, 1, "togar", ["s_to1"], 2400, {}, {"to": "togar", "hearts": 3, "say": [["togar", "Rosita Kedelapan! Yang ketujuh cemburu, jadi keduanya kucat sama."]]}],
	["s_to3", 0, "Raja Sisi Selatan", "Tangkap Marlin Biru di perairan pulau.", "count", "fish:marlin", 1, "togar", ["s_to2"], 4000, {}, {"hearts": 4, "total": true}],
	["s_ni1", 0, "Mutiara yang Tersesat", "Nilam mencari 1 Mutiara untuk kalung.", "deliver", {"mutiara": 1}, 1, "nilam", ["i07"], 1000, {}, {"to": "nilam", "hearts": 1, "say": [["nilam", "Mutiara itu pasir yang tidak menyerah. Aku suka mengingatnya begitu."]]}],
	["s_ni2", 0, "Pesta Kepiting", "Bawa 3 Ikan Kerapu untuk makan malam di pantai.", "deliver", {"kerapu": 3}, 1, "nilam", ["s_ni1"], 1700, {}, {"to": "nilam", "hearts": 3, "say": [["nilam", "Kepitingnya datang juga. Tidak diundang, tapi membawa dirinya sendiri. Itu sudah cukup."]]}],
	["s_ri1", 0, "Etalase Rina", "Rina butuh 5 Kentang dan 5 Wortel untuk etalase.", "deliver", {"kentang": 5, "wortel": 5}, 1, "rina", ["q10"], 650, {}, {"to": "rina", "hearts": 1, "say": [["rina", "Kususun jadi bentuk ayam! Kelihatan, kan? ...Anggap saja kelihatan."]]}],
	["s_ri2", 0, "Kue untuk Pesaing", "Toko kota menawar toko Rina. Bawakan 2 Kue Stroberi untuk rapatnya.", "deliver", {"kue": 2}, 1, "rina", ["s_ri1"], 900, {}, {"to": "rina", "hearts": 3, "say": [["rina", "Kuenya habis. Tawarannya kutolak. Mereka minta resepnya, itu juga kutolak."]]}],
	["s_ri3", 0, "Pesta Tujuh Tahun", "Rina merayakan ulang tahun toko. Bawa 3 Semangka dan 3 Jus Jagung.", "deliver", {"semangka": 3, "jus": 3}, 1, "rina", ["s_ri2"], 2200, {}, {"to": "rina", "hearts": 5, "say": [["rina", "Tujuh tahun. Dulu kupikir aku cuma singgah. Ternyata aku tinggal."]]}],
	["s_de1", 0, "Kotak Obat", "Dewi butuh 8 Daun Herbal.", "deliver", {"herbal": 8}, 1, "dewi", ["q10"], 550, {}, {"to": "dewi", "hearts": 1, "say": [["dewi", "Segar semua. Kau memetiknya dari batang, bukan mencabut akarnya. Terima kasih."]]}],
	["s_de2", 0, "Teh Tengah Malam", "Temui Dewi untuk mendengar ceritanya.", "talk", "dewi", 1, "dewi", ["s_de1"], 300, {"ramuan": 2}, {"hearts": 3, "say": [["dewi", "Kadang aku bangun jam tiga dan mengecek kotak obat. Isinya masih sama. Aku cuma perlu melihatnya."]]}],
	["s_de3", 0, "Taman Pemulihan", "Bawa 4 Marigold dan 4 Crocus untuk taman klinik.", "deliver", {"marigold": 4, "crocus": 4}, 1, "dewi", ["s_de2"], 2000, {}, {"to": "dewi", "hearts": 5, "say": [["dewi", "Pasien pertama yang duduk di sana malah aku sendiri. Lima menit. Rekor."]]}],
	["s_bi1", 0, "Kursi Goyah", "Bima butuh 25 Kayu untuk memperbaiki kursi seluruh desa.", "deliver", {"kayu": 25}, 1, "bima", ["q11"], 600, {}, {"to": "bima", "hearts": 1, "say": [["bima", "Satu kursi sengaja kubiarkan goyah. Itu punya Pak Kadir. Beliau suka."]]}],
	["s_bi2", 0, "Roti dan Serutan", "Bima lupa makan. Bawakan 2 Roti Labu.", "deliver", {"roti": 2}, 1, "bima", ["s_bi1"], 950, {}, {"to": "bima", "hearts": 3, "say": [["bima", "Ada serutan kayu di rotinya. Oh, itu dari tanganku. Tetap enak."]]}],
	["s_bi3", 0, "Ukiran Rahasia", "Bima butuh 2 Batu Permata dan 40 Kayu untuk karya terbaiknya.", "deliver", {"permata": 2, "kayu": 40}, 1, "bima", ["s_bi2"], 2600, {}, {"to": "bima", "hearts": 5, "say": [["bima", "Ini desa kita, seukuran meja. Yang kecil di pojok itu kamu. Sedang menyiram."]]}],
	["s_ar1", 0, "Bekal Penambang", "Antar 2 Sup Hangat ke Arif.", "deliver", {"sup": 2}, 1, "arif", ["q14"], 600, {}, {"to": "arif", "hearts": 1, "say": [["arif", "Satu untukku. Satu kuletakkan di depan pintu tambang. Kebiasaan lama. Jangan ditanya."]]}],
	["s_ar2", 0, "Peta yang Belum Selesai", "Pecahkan 30 batu supaya Arif bisa melengkapi petanya.", "count", "mine_total", 30, "arif", ["s_ar1", "q18"], 1200, {}, {"hearts": 3}],
	["s_ar3", 0, "Lampu Helm", "Arif ingin membuat lampu dari 5 Bijih Emas dan 2 Permata.", "deliver", {"emas": 5, "permata": 2}, 1, "arif", ["s_ar2"], 2800, {}, {"to": "arif", "hearts": 5, "say": [["arif", "Sekarang seluruh lorong terang. Ternyata selama ini dindingnya biru. Aku tidak pernah tahu."]]}],
	["s_la1", 0, "Kapur Tulis", "Laras mengajar pakai kulit kerang. Bawakan 6 Kerang.", "deliver", {"kerang": 6}, 1, "laras", ["l01"], 600, {}, {"to": "laras", "hearts": 1, "say": [["laras", "Kalau digoreskan bunyinya cit, bukan krek. Anak-anak voting, dan cit menang telak."]]}],
	["s_la2", 0, "Bunga di Papan Nada", "Bawa 3 Bunga Aster untuk Laras.", "deliver", {"aster": 3}, 1, "laras", ["s_la1"], 900, {}, {"to": "laras", "hearts": 3, "say": [["laras", "Kutempel di partitur. Sekarang setiap nada tinggi ada kelopaknya."]]}],
	["s_la3", 0, "Konser Kecil", "Siapkan 3 Nasi Goreng Desa untuk konser murid-murid.", "deliver", {"nasi_goreng": 3}, 1, "laras", ["s_la2"], 2600, {}, {"to": "laras", "hearts": 5, "say": [["laras", "Penontonnya sebelas orang dan dua ayam. Tiket habis terjual!"]]}],
	["s_si1", 0, "Kacamata Nenek", "Nenek Siti ingin melihat laut. Kunjungi mercusuar untuknya.", "visit", "mercusuar", 1, "siti", ["d08"], 400, {}, {"hearts": 1, "say": [["", "Kamu memandang laut lama-lama, supaya nanti bisa menceritakannya dengan benar."]]}],
	["s_si2", 0, "Resep yang Hilang", "Masak 3 Bubur Jamur untuk Nenek Siti.", "deliver", {"bubur": 3}, 1, "siti", ["s_si1"], 1000, {}, {"to": "siti", "hearts": 3, "say": [["siti", "Ini dia rasanya. Kurang satu bahan, sih. Tapi bahan itu memang sudah tidak ada."]]}],
	["s_si3", 0, "Selimut Musim Dingin", "Kumpulkan 50 Kayu supaya tungku Nenek menyala sepanjang musim.", "deliver", {"kayu": 50}, 1, "siti", ["s_si2"], 1500, {}, {"to": "siti", "hearts": 5, "say": [["siti", "Lima puluh potong? Nak, ini cukup sampai aku seratus tahun. Baiklah, kuusahakan."]]}],
	["s_ya1", 0, "Pakan Darurat", "Yanto kehabisan pakan. Bawa 6 Pakan Ayam.", "deliver", {"pakan": 6}, 1, "yanto", ["q15"], 500, {}, {"to": "yanto", "hearts": 1, "say": [["yanto", "Mereka tadi menatapku berjamaah. Seram, tahu."]]}],
	["s_ya2", 0, "Kawanan Kecil", "Pelihara 4 ayam.", "chickens", "", 4, "yanto", ["s_ya1"], 1200, {"pakan": 8}, {"hearts": 2}],
	["s_ya3", 0, "Sahabat Sapi", "Beli 2 sapi dari Yanto.", "cows", "", 2, "yanto", ["s_ya2"], 2000, {"pakan": 10}, {"hearts": 4}],
	["s_ja1", 0, "Jaring Sobek", "Pak Jaya butuh 5 Ikan Teri untuk umpan.", "deliver", {"teri": 5}, 1, "jaya", ["l04"], 600, {}, {"to": "jaya", "hearts": 1, "say": [["jaya", "Umpan bagus. Kau mulai kenal laut. Laut juga mulai kenal kau."]]}],
	["s_ja2", 0, "Kakap di Meja", "Bawa 2 Kakap Merah. Pak Jaya mau memasak untuk seseorang.", "deliver", {"kakap": 2}, 1, "jaya", ["s_ja1"], 1100, {}, {"to": "jaya", "hearts": 3, "say": [["jaya", "Hari ini ulang tahun pernikahan kami. Aku masak dua porsi. Kau makan yang satunya, ya."]]}],
	["s_ja3", 0, "Tuna Seumur Hidup", "Tangkap Tuna Besar.", "count", "fish:tuna", 1, "jaya", ["s_ja2"], 3000, {}, {"hearts": 5, "total": true}],
	["s_wi1", 0, "Menanam Kembali", "Mbah Wiryo ingin melihatmu merawat. Tanam 20 benih.", "count", "plant", 20, "wiryo", ["h02"], 800, {}, {"hearts": 1}],
	["s_wi2", 0, "Madu Lebah Tua", "Bawa 3 Madu Hutan.", "deliver", {"madu": 3}, 1, "wiryo", ["s_wi1"], 1300, {}, {"to": "wiryo", "hearts": 3, "say": [["wiryo", "Satu sendok untukku, sisanya kukembalikan ke lebahnya. Mereka bingung, tapi senang."]]}],
	["s_te1", 0, "Markas Daun", "Tejo butuh 10 Kayu untuk markas rahasia.", "deliver", {"kayu": 10}, 1, "tejo", ["q10"], 300, {}, {"to": "tejo", "hearts": 1, "say": [["tejo", "Markasnya jadi! Kata sandinya kentang. Eh, aku sudah bilang, ya?"]]}],
	["s_te2", 0, "Harta Karun Tejo", "Bawa 4 Kerang dan 1 Batu Permata untuk peti harta Tejo.", "deliver", {"kerang": 4, "permata": 1}, 1, "tejo", ["s_te1", "l01"], 700, {}, {"to": "tejo", "hearts": 3, "say": [["tejo", "WAH. Ini akan kukubur, lalu kulupakan tempatnya. Begitu caranya bajak laut!"]]}],
	["s_te3", 0, "Kebun yang Bisa Lari", "Ajari Tejo bertani. Bawakan 3 Stroberi dan 2 Semangka.", "deliver", {"stroberi": 3, "semangka": 2}, 1, "tejo", ["s_te2"], 1200, {}, {"to": "tejo", "hearts": 5, "say": [["tejo", "Aku sudah tanam bijinya! Kutunggu lima menit, belum tumbuh. Bertani itu susah, ya."]]}],
	["s_ka1", 0, "Pidato Pak Kadir", "Pak Kadir gugup berpidato. Bawakan 1 Ramuan dan 1 Sup.", "deliver", {"ramuan": 1, "sup": 1}, 1, "kadir", ["q11"], 700, {}, {"to": "kadir", "hearts": 2, "say": [["kadir", "Pidatonya sukses. Isinya cuma \"terima kasih\", tapi kuucapkan dengan mantap."]]}],
	["s_ka2", 0, "Buku Tamu Desa", "Capai 3 hati dengan 6 warga.", "hearts_any", 3, 6, "kadir", ["s_ka1"], 1800, {}, {"hearts": 3}],
]

const KEYS := ["id", "ch", "title", "desc", "type", "target", "count", "giver", "prereq", "rm", "ri"]
static var _defs := {}
static var _order: Array = []

static func _load() -> void:
	for row in Q:
		var d := {}
		for i in KEYS.size():
			d[KEYS[i]] = row[i]
		d.merge(row[11])
		_defs[row[0]] = d
		_order.append(row[0])

static func ids() -> Array:
	if _order.is_empty():
		_load()
	return _order

static func def(id: String) -> Dictionary:
	if _defs.is_empty():
		_load()
	return _defs.get(id, {})
