# 🌾 Panen Abadi

Game **kebun & kehidupan desa 3D** untuk Android (landscape), terinspirasi **Harvest Moon** dan **Stardew Valley**.
Dibangun dengan **Godot Engine 4.3** — dan otomatis menjadi **APK** setiap kali kamu push ke GitHub lewat **GitHub Actions**.

![Godot](https://img.shields.io/badge/Godot-4.3-blue) ![Platform](https://img.shields.io/badge/Platform-Android%20%7C%20PC-lightgreen)

---

## ✨ Fitur

### 🌱 Simulasi kebun
- **4 musim** (Semi, Panas, Gugur, Dingin) — masing-masing **28 hari**, total **112 hari / tahun**
- **19 tanaman** musiman + benih, tahap tumbuh, siram, panen, tanaman mati kalau salah musim
- Pohon buah kebun (apel & jeruk), kandang ayam + telur, kotak panen (jual hasil)
- Cangkul, penyiram, kapak, linggis dengan **upgrade3 level** (hemat energi & lebih kuat)
- Tambang2 lapis (besi → emas → batu permata), hutan barat di balik jembatan

### 🏡 Kehidupan desa (konten panjang — baru tamat setelah puluhan jam)
- **35 misi utama dalam6 bab**: kedatangan → balai desa → tambang → cinta → misteri sungai → kehidupan
- **8 NPC** dengan sapaan musiman, hadiah suka/tidak suka, **event hati2/4/6/8/10 hati**
- **4 calon pasangan** — bisa **menikah**, pasangan pindah ke rumah, lalu **anak** lahir30 hari kemudian
- **8 bundle Balai Desa** (sistem seperti Community Center) + hadiah besar
- **6 festival** per tahun termasuk **Lomba Panen** (bisa menang!), Pesta Panas, Festival Salju, Tahun Baru Desa
- Upgrade rumah3 level, resep masak, ramuan energi, sistem **energi & tidur**
- Cerita penutup: **Warga Terhormat** & misi epilog "Panen Abadi"

### 🌐 Multiplayer co-op — TANPA server sendiri
- **Host** membuka room → dapat **kode12 karakter** (contoh: `ABCD-EFGH-JK`)
- **Teman join** dengan kode itu (atau langsung `IP:port`)
- Teknologi: **ENet P2P + UPnP otomatis + IP publik** — tidak perlu menyewa/VPS server
- Satu dunia bersama: kebun, pohon, batu, jembatan, tambang **sinkron**
- Misi, uang, & pertemanan **masing-masing** (co-op santai, bukan kompetitif)
- **Chat in-game**, daftar pemain, **password room** opsional
- **Akun & password** (hash SHA-256 + salt, tersimpan lokal) sebagai identitas multiplayer
- Tetap bisa **offline** single-player kapan saja

### 📱 Kontrol
| Aksi | Sentuh (Android) | Keyboard (PC) |
|---|---|---|
| Gerak | Joystick kiri | WASD / Panah |
| Kamera | Drag layar (area kosong) | Klik kanan + geser |
| Gunakan (bicara/panen) | Tombol ✔ Gunakan | E |
| Kerja (cangkul/siram/tebang/tambang) | Tombol ⛏ Kerja | F / Klik kiri |
| Lompat / Lari | Tombol ⤴ / 🏍 | Spasi / Shift |
| Hotbar | Tap slot |1-9 |
| Inventaris / Jurnal | Tombol 🎒 / 📖 | I / J |
| Chat / Menu | Tombol 💬 / ⚙ | T / Esc |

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

### Langkah2 — ambil APK
1. Buka tab **Actions** di repo GitHub
2. Tunggu workflow **🤖 Build Game** selesai (±5-10 menit pertama)
3. Buka run terakhir → bagian **Artifacts** → unduh `PanenAbadi-build`
4. Di dalamnya ada **`PanenAbadi.apk`** — install di HP (izinkan "sumber tidak dikenal")

> Setelah itu **setiap push** ke `main`/`master` akan build ulang, dan **push tag `v*`** (mis. `v1.1.0`) otomatis membuat **GitHub Release** berisi APK.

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
- **Lintas internet**: host membuka port otomatis via **UPnP** (rata-rata router rumahan mendukung). Kalau UPnP gagal (jarang), port **7777/TCP** harus diteruskan (port-forward) ke IP host
- Kode berisi IP publik host — dibuat otomatis, tidak perlu setting apa pun

---

## 🗂 Struktur proyek

```
panen-abadi/
├── .github/workflows/build-apk.yml   # CI: smoke test → export APK → artefak/release
├── project.godot                     # konfigurasi (landscape, renderer kompatibel)
├── export_presets.cfg                # preset ekspor Android + Linux
├── scenes/main.tscn                  # scene utama
└── scripts/
    ├── main.gd                       # pergantian menu ↔ dunia, smoke test
    ├── autoload/
    │   ├── game_state.gd             # waktu, musim, uang, energi, inventori, misi, save
    │   └── multiplayer_manager.gd    # host/join kode, ENet, UPnP, akun, chat, sync
    ├── world/world.gd                # terrain prosedural, desa, sungai, tambang, musim, cuaca
    ├── world/farm_plot.gd            # petak kebun & visual tanaman
    ├── player/player.gd              # pemain + kamera + sinkronisasi jaringan
    ├── npc/npc.gd                    # NPC berjalan deterministik
    ├── ui/game_ui.gd                 # HUD, joystick, hotbar, panel, dialog, chat
    └── ui/main_menu.gd               # menu utama, akun, host/join
```

### Menambah konten tanpa menyentuh sistem
Semua data ada di **`scripts/autoload/content.gd`**:
- Tanaman baru → tambah entri di `CROPS`
- NPC / dialog → `NPCS` + `HEART_EVENTS`
- Misi baru → `QUESTS` (sudah ada35)
- Bundle → `BUNDLES`, Festival → `FESTIVALS`, Resep → `RECIPES`

### Save
- Single player: `user://save_panen_abadi.json` (otomatis saat tidur & manual di rumah)
- Multiplayer: progres per pemain disimpan lokal; dunia mengikuti host

---

## 🗺 Roadmap (ide pengembangan lanjutan)
- **Grafis realistis**: model karakter/gedung/terrain bisa diganti model **glTF (.glb)** hasil Blender → taruh di `assets/` → ganti mesh sederhana sekarang
- Fishing, mining deeper, hewan besar (sapi/kambing), rumah kaca
- Musik & SFX (proyek sekarang sengaja sunyi dulu agar build ringan & stabil)
- Server relai opsional untuk router yang tidak mendukung UPnP
- Save slot ganda & cloud save

---

## ⚖️ Catatan
Proyek ini adalah **inspirasi** dari Harvest Moon & Stardew Valley untuk keperluan belajar/membangun gim sendiri. Jangan menyalin aset/nama/orisinal dari game tersebut.

Selamat berkebun! 🌾 — **Panen Abadi**
