# 🌾 Panen Abadi

Game **kebun & kehidupan desa 3D** untuk Android (landscape), terinspirasi **Harvest Moon** dan **Stardew Valley**.
Dibangun dengan **Godot Engine 4.3** — dan otomatis menjadi **APK** setiap kali kamu push ke GitHub lewat **GitHub Actions**.

![Godot](https://img.shields.io/badge/Godot-4.3-blue) ![Platform](https://img.shields.io/badge/Platform-Android%20%7C%20PC-lightgreen)

---

## ✨ Fitur (v2.1)

### 📖 Cerita panjang
- **10 bab utama** tentang tujuh halaman buku harian Kakek Surya, ditambah 7 cerita bebas dan permintaan warga: **159 misi**
- **14 warga** dengan wajah, jadwal harian, kesukaan, dan cerita masing-masing. 6 di antaranya bisa dinikahi
- **Papan Pesanan** memberi 3 permintaan baru tiap pagi, tanpa akhir
- 10 bundle Balai Desa, 6 festival, rumah 4 tingkat, anak

### 🌱 Kehidupan desa
- 4 musim x 28 hari, **23 tanaman**, 3 lahan (kebun, lahan selatan, rumah kaca)
- **Memancing** 16 jenis ikan di sungai, laut, danau, dan perairan pulau
- Ayam dan sapi, memasak 12 hidangan, memetik jamur, herbal, kerang, madu
- Tambang dua lapis, alat sampai level 3 (cangkul & penyiram bisa 9 petak sekaligus)
- Peta: desa, pantai, mercusuar, kincir, hutan barat, kuil, tambang, **hutan pinus dengan air terjun**, dan **Pulau Kelapa** yang dicapai naik perahu
- **Rumah, toko, dan balai desa bisa dimasuki.** Rumah bisa dihias dengan 19 perabot, cat dinding, dan lantai
- **Kucing, anjing, dan kuda** yang mengikutimu dan bisa ditunggangi
- Festival dengan **tiga lomba**: Hujan Hadiah, Tabuh Kentongan, Balap Karung

### 🎵 Suara
- 9 lagu, 6 suara alam, dan efek untuk hampir semua gerakan. Semuanya dibuat lewat kode di `alat/buat_suara.py`

### 🎨 Tampilan
- Semua model dirakit lewat kode, tanpa file model besar. Lihat `scripts/world/models.gd`
- Tokoh bertulang dengan animasi jalan, lari, lompat, mencangkul, menyiram, menebang, menambang, memancing
- Musim mengubah daun dan rumput, salju menumpuk di atap, jendela menyala saat malam
- 3 tingkat grafis: Hemat, Seimbang, Indah

### 🌐 Main bareng tanpa server
- Host membuka room dan membagikan **kode 12 karakter**. ENet P2P + UPnP
- Semua pemain harus memakai versi yang sama (v2.1 tidak bisa masuk room v2.0)

### 📱 Kontrol
| Aksi | Sentuh | Keyboard |
|---|---|---|
| Gerak | Sentuh di mana saja di sisi kiri. Dorong penuh = lari | WASD, Shift lari |
| Kamera | Geser sisi kanan, cubit untuk zoom | Klik kanan + geser, roda mouse |
| Aksi | Satu tombol hijau yang berubah sendiri. Tahan untuk mengulang | E / F |
| Lompat | Tombol biru | Spasi |
| Pilih barang | Ketuk bilah bawah | 1-8 |
| Tas, Jurnal, Peta, Menu | Ikon kanan atas | I, J, Esc |

---

## 🚀 Build APK Otomatis (GitHub Actions)

Cukup **push ke GitHub** — Actions akan build APK secara otomatis.

### Langkah1 — buat repo & push
```bash
cd panen-abadi
git init
git add .
git commit -m "Panen Abadi v1.0"
git remote add origin https://github.com/USERNAME/repo-kamu.git
git push -u origin main
```

### Langkah 2 — ambil APK
Setiap push ke `main` otomatis dites, dibuild, lalu dirilis. APK terbaru selalu ada di:

**[Unduh PanenAbadi.apk](https://github.com/justmuku/panen-abadi/releases/latest/download/PanenAbadi.apk)**

Push tag `v*` (mis. `v2.1.0`) membuat rilis dengan nama versi itu.

### Langkah3 (penting!) — keystore tetap supaya bisa update APK
Kalau kamu tidak mengatur apa pun, CI membuat keystore baru tiap build → **APK lama tidak bisa di-update** (harus uninstall dulu).
Supaya stabil, buat **secrets** di repo (*Settings → Secrets and variables → Actions*):

| Secret | Isi |
|---|---|
| `ANDROID_KEYSTORE_BASE64` | file keystore hasil `base64 -w0 release.keystore` |
| `ANDROID_KEYSTORE_ALIAS` | alias saat membuat keystore |
| `ANDROID_KEYSTORE_PASSWORD` | password keystore |

Buat keystore sekali di PC (butuh Java):
```bash
keytool -genkeypair -v -keystore release.keystore -alias panenabadi \
  -keyalg RSA -keysize 2048 -validity 10000
base64 -w0 release.keystore   # hasilnya tempel ke secrets
```
**Simpan file keystore & password di tempat aman — hilang = tidak bisa update game.**

---

## 🖥 Menjalankan di PC (Godot)

1. Install [Godot 4.3](https://godotengine.org/download) (standard, bukan .NET)
2. Buka Godot → Import → pilih `project.godot`
3. Tekan **F5** (Run Project)

Export manual PC: *Project → Export → Linux/X11 / Windows Desktop*.

---

## 🌐 Cara main multiplayer

1. **Host**: menu Multiplayer → isi password (opsional) → **Buat Room** → salin **kode**
2. **Teman**: menu Multiplayer → tempel kode → **Gabung** (isi password kalau host memberi)
3. Teman masuk ke dunia yang sama — menanam, menebang, menambang bareng
4. Chat lewat tombol 💬 / tombol T

**Catatan jaringan:**
- **Satu WiFi (LAN)**: selalu jalan, kode otomatis memakai IP lokal
- **Lintas internet**: host membuka port otomatis via **UPnP** (rata-rata router rumahan mendukung). Kalau UPnP gagal (jarang), port **7777/UDP** harus diteruskan (port-forward) ke IP host
- Kode berisi IP publik host — dibuat otomatis, tidak perlu setting apa pun

---

## 🗂 Struktur proyek

```
scripts/
├── main.gd                  # menu <-> dunia, tes otomatis
├── autoload/content.gd      # data tanaman, barang, ikan, warga, resep, bundle, festival
├── autoload/story.gd        # semua bab, misi, dan dialog cerita
├── autoload/game_state.gd   # waktu, misi, tas, simpan-muat
├── autoload/multiplayer_manager.gd
├── characters/character_rig.gd  # rangka, bentuk, dan animasi tokoh
├── world/mesh_kit.gd        # perakit bentuk 3D
├── world/models.gd          # pohon, rumah, tanaman, barang, hewan
├── world/interior.gd        # ruangan dalam bangunan
├── world/furni.gd           # perabot rumah
├── world/critter.gd         # kucing, anjing, kuda
├── autoload/suara.gd        # musik dan efek suara
├── ui/minigame.gd           # lomba festival
├── world/terrain.gd         # medan, jalan, sungai, laut
├── world/world.gd           # penempatan, siang-malam, aksi pemain
├── ui/                      # kontrol sentuh, panel, ikon, menu
└── dev/                     # tes main otomatis & pengambil gambar
```

**Menambah misi:** tambah satu baris di `story.gd`. Tes otomatis akan gagal kalau misinya tidak bisa diselesaikan.

**Tes:** `godot --headless --path . -- --smoke` memainkan game lewat sentuhan tiruan dan menamatkan semua misi.

### Save
- Sendiri: tersimpan saat tidur, saat aplikasi ditinggalkan, dan lewat menu
- Bareng: progres tidak disimpan

---

## ⚖️ Catatan
Proyek ini adalah **inspirasi** dari Harvest Moon & Stardew Valley untuk keperluan belajar/membangun gim sendiri. Jangan menyalin aset/nama/orisinal dari game tersebut.

Selamat berkebun! 🌾 — **Panen Abadi**
