class_name Furni
extends RefCounted
## Perabot rumah. ukuran = [lebar, panjang, tinggi] untuk tabrakan; wall = menempel di dinding;
## flat = karpet (bisa diinjak). Harga dalam g.

const LIST := {
	"fr_kursi": {"name": "Kursi Kayu", "price": 120, "size": [0.7, 0.7, 0.9], "desc": "Tidak goyah. Bima sudah mencobanya.", "sit": 0.5},
	"fr_meja": {"name": "Meja Makan", "price": 220, "size": [1.6, 1.0, 0.8], "desc": "Muat empat piring, atau satu proyek besar."},
	"fr_karpet": {"name": "Karpet Bundar", "price": 180, "size": [2.6, 2.6, 0.0], "desc": "Hangat di telapak kaki.", "flat": true},
	"fr_karpet2": {"name": "Karpet Tenun", "price": 260, "size": [3.2, 2.0, 0.0], "desc": "Motifnya sungai dan gunung.", "flat": true},
	"fr_lampu": {"name": "Lampu Lantai", "price": 240, "size": [0.5, 0.5, 1.7], "desc": "Cahayanya kuning madu."},
	"fr_tanaman": {"name": "Pot Monstera", "price": 150, "size": [0.6, 0.6, 1.2], "desc": "Petani tetap butuh tanaman di dalam rumah."},
	"fr_rak": {"name": "Rak Buku", "price": 380, "size": [1.4, 0.45, 1.9], "desc": "Setengahnya buku, setengahnya kenangan."},
	"fr_sofa": {"name": "Sofa Empuk", "price": 520, "size": [1.9, 0.9, 0.9], "desc": "Bahaya: susah berdiri lagi.", "sit": 0.45},
	"fr_goyang": {"name": "Kursi Goyang", "price": 340, "size": [0.8, 1.0, 1.1], "desc": "Kata Nenek Siti, terbaik untuk mendengar hujan.", "sit": 0.5},
	"fr_lemari": {"name": "Lemari Pakaian", "price": 420, "size": [1.3, 0.65, 2.0], "desc": "Isinya sembilan baju yang mirip."},
	"fr_radio": {"name": "Radio Tua", "price": 600, "size": [0.6, 0.4, 0.9], "desc": "Masih menangkap siaran desa. Bisa ganti lagu."},
	"fr_akuarium": {"name": "Akuarium", "price": 780, "size": [1.3, 0.55, 1.3], "desc": "Tiga ikan kecil yang tidak pernah bertengkar."},
	"fr_perapian": {"name": "Perapian", "price": 950, "size": [1.7, 0.7, 1.7], "desc": "Bunyinya seperti kertas dibaca pelan-pelan."},
	"fr_boneka": {"name": "Boneka Beruang", "price": 200, "size": [0.6, 0.6, 0.7], "desc": "Pendengar yang sabar."},
	"fr_lukisan": {"name": "Lukisan Sungai", "price": 280, "size": [1.3, 0.2, 0.9], "desc": "Digantung di dinding. Sungai Emas saat senja.", "wall": 1.75},
	"fr_jam": {"name": "Jam Dinding", "price": 260, "size": [0.7, 0.2, 0.7], "desc": "Digantung di dinding. Selalu tepat dua menit terlambat.", "wall": 1.95},
	"fr_tirai": {"name": "Hiasan Kerang", "price": 320, "size": [1.0, 0.2, 1.0], "desc": "Buatan Nilam. Digantung di dinding.", "wall": 1.7},
	"fr_piala": {"name": "Piala Festival", "price": 0, "size": [0.5, 0.5, 1.1], "desc": "Medali emas pertamamu. Sengaja ditaruh di tempat yang kelihatan."},
	"fr_foto": {"name": "Foto Kakek", "price": 0, "size": [0.6, 0.2, 0.8], "desc": "Kakek Surya, tertawa sambil memegang stroberi terbalik.", "wall": 1.75},
}
const WALLS := [[Color(0.95, 0.88, 0.74), "Krem"], [Color(0.74, 0.86, 0.78), "Mint"], [Color(0.95, 0.78, 0.74), "Persik"], [Color(0.72, 0.82, 0.93), "Langit"], [Color(0.84, 0.78, 0.92), "Lavender"], [Color(0.72, 0.54, 0.38), "Kayu"]]
const FLOORS := [[Color(0.66, 0.46, 0.29), "Jati"], [Color(0.82, 0.66, 0.45), "Pinus"], [Color(0.42, 0.29, 0.21), "Ulin"], [Color(0.78, 0.5, 0.4), "Bata"]]

static func mesh(id: String) -> ArrayMesh:
	return Models.cached(id, _make.bind(id))

static func _legs(k: MeshKit, w: float, d: float, h: float, c: Color, t: float = 0.07) -> void:
	for x in [-w, w]:
		for z in [-d, d]:
			k.box(Vector3(x, h * 0.5, z), Vector3(t, h, t), c)

## Hadap depan = +Z, alas di y = 0
static func _make(id: String) -> ArrayMesh:
	var k := MeshKit.new(hash(id) % 555)
	var W := Models.WOOD
	var D := Models.WOOD_D
	var L := Models.WOOD_L
	match id:
		"fr_kursi":
			_legs(k, 0.24, 0.24, 0.45, W)
			k.box(Vector3(0, 0.47, 0), Vector3(0.6, 0.07, 0.6), L)
			for x in [-0.24, 0.24]:
				k.box(Vector3(x, 0.78, -0.25), Vector3(0.07, 0.6, 0.07), W)
			for y in [0.72, 0.95]:
				k.box(Vector3(0, y, -0.25), Vector3(0.5, 0.11, 0.05), L)
		"fr_meja":
			_legs(k, 0.66, 0.36, 0.72, W, 0.1)
			for i in 4:
				k.box(Vector3(0, 0.75, -0.36 + i * 0.24), Vector3(1.6, 0.07, 0.225), k.vary(L, 0.03))
			k.tube([[Vector3(0.1, 0.79, 0), 0.07, 0.07, Color(0.35, 0.6, 0.72)], [Vector3(0.1, 0.92, 0), 0.1, 0.1, Color(0.4, 0.66, 0.78)], [Vector3(0.1, 1.0, 0), 0.05, 0.05, Color(0.45, 0.7, 0.8)]], 10)
			for i in 3:
				k.rod(Vector3(0.1, 0.98, 0), Vector3(0.1 + cos(i * 2.1) * 0.1, 1.2, sin(i * 2.1) * 0.1), 0.01, 0.01, Models.GREEN, 3)
				Models._flower_head(k, Vector3(0.1 + cos(i * 2.1) * 0.1, 1.2, sin(i * 2.1) * 0.1), 0.07, [Color(0.95, 0.5, 0.55), Color(1, 0.8, 0.35), Color(0.75, 0.6, 0.9)][i], Color(1, 0.9, 0.5), 5)
		"fr_karpet":
			for q in [[1.3, Color(0.86, 0.42, 0.36)], [1.08, Color(0.97, 0.88, 0.7)], [0.82, Color(0.86, 0.42, 0.36)], [0.5, Color(0.95, 0.72, 0.36)]]:
				k.cyl(Vector3(0, 0.0, 0), q[0], q[0], 0.012 + (1.3 - q[0]) * 0.012, q[1], 26)
		"fr_karpet2":
			k.box(Vector3(0, 0.01, 0), Vector3(3.2, 0.02, 2.0), Color(0.24, 0.46, 0.56))
			k.box(Vector3(0, 0.014, 0), Vector3(2.9, 0.022, 1.7), Color(0.96, 0.9, 0.76))
			for i in 7:
				k.box(Vector3(-1.2 + i * 0.4, 0.018, 0), Vector3(0.2, 0.024, 0.95 - absf(i - 3) * 0.2), [Color(0.24, 0.46, 0.56), Color(0.86, 0.5, 0.35)][i % 2])
			for s in [-1.0, 1.0]:
				for i in 14:
					k.box(Vector3(s * 1.65, 0.008, -0.9 + i * 0.138), Vector3(0.12, 0.012, 0.04), Color(0.96, 0.9, 0.76))
		"fr_lampu":
			k.cyl(Vector3.ZERO, 0.2, 0.17, 0.05, D, 12)
			k.rod(Vector3(0, 0.04, 0), Vector3(0, 1.3, 0), 0.025, 0.025, D)
			k.kind = MeshKit.GLOW
			k.tube([[Vector3(0, 1.2, 0), 0.27, 0.27, Color(1, 0.84, 0.55)], [Vector3(0, 1.62, 0), 0.16, 0.16, Color(1, 0.92, 0.7)]], 14)
			k.kind = MeshKit.PLAIN
		"fr_tanaman":
			k.tube([[Vector3(0, 0, 0), 0.17, 0.17, Color(0.86, 0.55, 0.42)], [Vector3(0, 0.34, 0), 0.25, 0.25, Color(0.9, 0.6, 0.46)], [Vector3(0, 0.36, 0), 0.2, 0.2, Color(0.35, 0.24, 0.17)]], 12)
			for i in 10:
				var a := i * 2.4
				k.blade(Vector3(0, 0.34, 0), Vector3(cos(a) * 0.7, 1.3 - i * 0.05, sin(a) * 0.7), 0.85 - i * 0.03, 0.14, 0.22, k.vary(Color(0.26, 0.52, 0.3), 0.05), 4)
		"fr_rak":
			k.box(Vector3(0, 0.95, -0.19), Vector3(1.4, 1.9, 0.05), D)
			for x in [-0.68, 0.68]:
				k.box(Vector3(x, 0.95, 0), Vector3(0.06, 1.9, 0.42), W)
			for y in [0.05, 0.5, 0.95, 1.4, 1.87]:
				k.box(Vector3(0, y, 0), Vector3(1.36, 0.05, 0.42), L)
			for r in 4:
				var x := -0.6
				while x < 0.52:
					var w := k.rng.randf_range(0.05, 0.1)
					var h := k.rng.randf_range(0.24, 0.35)
					if k.rng.randf() < 0.84:
						k.box(Vector3(x + w * 0.5, 0.08 + r * 0.45 + h * 0.5, 0.02), Vector3(w * 0.92, h, 0.26), [Color(0.75, 0.3, 0.28), Color(0.3, 0.5, 0.62), Color(0.88, 0.68, 0.32), Color(0.4, 0.58, 0.38), Color(0.62, 0.45, 0.66)][k.rng.randi() % 5])
					x += w + 0.008
		"fr_sofa":
			var c := Color(0.42, 0.62, 0.6)
			_legs(k, 0.82, 0.32, 0.14, D, 0.09)
			k.box(Vector3(0, 0.28, 0.03), Vector3(1.75, 0.28, 0.82), c.darkened(0.08))
			for x in [-0.42, 0.42]:
				k.box(Vector3(x, 0.47, 0.08), Vector3(0.8, 0.16, 0.7), c.lightened(0.06), 0.93)
				k.box(Vector3(x, 0.76, -0.28), Vector3(0.8, 0.5, 0.2), c.lightened(0.03), 0.9)
			for x in [-0.9, 0.9]:
				k.rod(Vector3(x, 0.55, -0.36), Vector3(x, 0.55, 0.42), 0.12, 0.12, c, 9)
				k.box(Vector3(x, 0.33, 0.03), Vector3(0.2, 0.4, 0.8), c)
			k.at(Vector3(-0.55, 0.68, 0.0), Vector3(-0.35, 0.3, 0.1))
			k.box(Vector3.ZERO, Vector3(0.36, 0.34, 0.13), Color(0.96, 0.72, 0.4), 0.85)
			k.reset()
		"fr_goyang":
			for x in [-0.3, 0.3]:
				for i in 6:
					var a := -0.75 + i * 0.25
					k.rod(Vector3(x, 0.62 - cos(a) * 0.6, sin(a) * 0.75), Vector3(x, 0.62 - cos(a + 0.25) * 0.6, sin(a + 0.25) * 0.75), 0.028, 0.028, D, 5)
				k.box(Vector3(x, 0.26, 0.22), Vector3(0.05, 0.42, 0.05), W)
				k.box(Vector3(x, 0.26, -0.22), Vector3(0.05, 0.42, 0.05), W)
				k.rod(Vector3(x, 0.7, -0.3), Vector3(x, 0.7, 0.26), 0.03, 0.03, L, 6)
				k.rod(Vector3(x, 0.46, 0.24), Vector3(x, 0.7, 0.24), 0.02, 0.02, W, 5)
				k.rod(Vector3(x, 0.45, -0.24), Vector3(x, 1.2, -0.42), 0.03, 0.025, W, 6)
			k.box(Vector3(0, 0.47, 0), Vector3(0.62, 0.06, 0.58), L)
			k.box(Vector3(0, 0.52, 0.02), Vector3(0.54, 0.07, 0.5), Color(0.86, 0.46, 0.42), 0.9)
			for i in 5:
				k.rod(Vector3(-0.2 + i * 0.1, 0.5, -0.25), Vector3(-0.2 + i * 0.1, 1.12, -0.4), 0.014, 0.014, L, 4)
			k.box(Vector3(0, 1.17, -0.41), Vector3(0.66, 0.12, 0.05), W)
		"fr_lemari":
			k.box(Vector3(0, 1.0, 0), Vector3(1.3, 1.9, 0.6), W)
			k.box(Vector3(0, 1.98, 0), Vector3(1.42, 0.08, 0.7), D)
			for x in [-0.32, 0.32]:
				k.box(Vector3(x, 1.05, 0.31), Vector3(0.58, 1.66, 0.03), L)
				k.box(Vector3(x, 1.05, 0.33), Vector3(0.42, 1.4, 0.02), L.lightened(0.08))
				k.ball(Vector3(x * 0.2, 1.0, 0.36), Vector3.ONE * 0.035, Color(0.95, 0.78, 0.35), 5, 7)
		"fr_radio":
			_legs(k, 0.22, 0.13, 0.5, D, 0.05)
			k.box(Vector3(0, 0.52, 0), Vector3(0.6, 0.05, 0.4), L)
			k.box(Vector3(0, 0.72, 0), Vector3(0.52, 0.34, 0.24), Color(0.66, 0.38, 0.24), 0.94)
			k.box(Vector3(-0.1, 0.72, 0.125), Vector3(0.27, 0.22, 0.02), Color(0.93, 0.84, 0.62))
			for i in 4:
				k.box(Vector3(-0.1, 0.65 + i * 0.047, 0.14), Vector3(0.24, 0.014, 0.01), D)
			for y in [0.78, 0.66]:
				k.ball(Vector3(0.15, y, 0.13), Vector3(0.045, 0.045, 0.03), Color(0.95, 0.8, 0.42), 5, 8)
			k.rod(Vector3(0.2, 0.88, -0.05), Vector3(0.36, 1.25, -0.05), 0.008, 0.005, Color(0.8, 0.8, 0.82), 4)
		"fr_akuarium":
			k.box(Vector3(0, 0.33, 0), Vector3(1.3, 0.66, 0.5), W)
			for x in [-0.32, 0.32]:
				k.box(Vector3(x, 0.33, 0.26), Vector3(0.56, 0.5, 0.02), L)
			k.kind = MeshKit.GLOW
			k.box(Vector3(0, 0.98, -0.2), Vector3(1.2, 0.6, 0.02), Color(0.35, 0.72, 0.85))
			k.kind = MeshKit.PLAIN
			k.box(Vector3(0, 0.7, 0), Vector3(1.2, 0.08, 0.44), Color(0.92, 0.82, 0.6))
			for q in [[-0.3, 0.95, Color(1, 0.55, 0.2)], [0.12, 1.08, Color(1, 0.85, 0.35)], [0.35, 0.88, Color(0.95, 0.4, 0.5)]]:
				Models._fish(k, Vector3(q[0], q[1], 0.05), 0.26, q[2])
			for i in 5:
				k.blade(Vector3(-0.5 + i * 0.24, 0.72, -0.08), Vector3(0.1, 1, 0), 0.34, 0.03, 0.0, Color(0.3, 0.62, 0.36), 3)
			for x in [-0.61, 0.61]:
				for z in [-0.21, 0.21]:
					k.box(Vector3(x, 0.98, z), Vector3(0.03, 0.62, 0.03), Color(0.25, 0.28, 0.3))
			k.box(Vector3(0, 1.3, 0), Vector3(1.26, 0.06, 0.48), Color(0.25, 0.28, 0.3))
		"fr_perapian":
			var s := Color(0.66, 0.6, 0.56)
			for x in [-0.66, 0.66]:
				for i in 4:
					k.box(Vector3(x, 0.16 + i * 0.3, 0), Vector3(0.38, 0.28, 0.62), k.vary(s, 0.05), 0.97)
			k.box(Vector3(0, 0.6, -0.26), Vector3(1.0, 1.2, 0.08), Color(0.2, 0.17, 0.16))
			k.box(Vector3(0, 0.04, 0.05), Vector3(1.7, 0.08, 0.8), s.darkened(0.12))
			k.box(Vector3(0, 1.28, 0.02), Vector3(1.78, 0.16, 0.72), W)
			k.box(Vector3(0, 1.62, -0.1), Vector3(1.1, 0.6, 0.45), s, 0.8)
			for i in 3:
				k.rod(Vector3(-0.3, 0.14 + (i % 2) * 0.09, -0.06 + i * 0.06), Vector3(0.3, 0.14 + (i % 2) * 0.09, 0.04 - i * 0.04), 0.055, 0.05, D, 6)
			k.kind = MeshKit.GLOW
			k.sway = 0.4
			for q in [[-0.13, 0.36, 0.1], [0.1, 0.48, 0.13], [0.24, 0.3, 0.08], [-0.02, 0.3, 0.11]]:
				k.tube([[Vector3(q[0], 0.18, 0), q[2], q[2], Color(1, 0.48, 0.14)], [Vector3(q[0], 0.18 + q[1] * 0.5, 0), q[2] * 0.8, q[2] * 0.8, Color(1, 0.68, 0.22)], [Vector3(q[0], 0.18 + q[1], 0), 0.008, 0.008, Color(1, 0.9, 0.5)]], 7)
			k.sway = 0.0
			k.kind = MeshKit.PLAIN
		"fr_boneka":
			var b := Color(0.72, 0.5, 0.33)
			k.ball(Vector3(0, 0.22, 0), Vector3(0.2, 0.22, 0.18), b, 8, 11)
			k.ball(Vector3(0, 0.22, 0.12), Vector3(0.12, 0.14, 0.08), b.lightened(0.25), 6, 9)
			k.ball(Vector3(0, 0.52, 0.01), Vector3(0.18, 0.165, 0.165), b, 8, 11)
			k.ball(Vector3(0, 0.48, 0.15), Vector3(0.075, 0.06, 0.05), b.lightened(0.3), 5, 8)
			k.ball(Vector3(0, 0.51, 0.2), Vector3(0.025, 0.02, 0.015), Color(0.15, 0.1, 0.1), 4, 6)
			for x in [-1.0, 1.0]:
				k.ball(Vector3(x * 0.14, 0.66, 0), Vector3(0.06, 0.06, 0.035), b, 5, 8)
				k.ball(Vector3(x * 0.065, 0.55, 0.155), Vector3.ONE * 0.02, Color(0.12, 0.08, 0.08), 4, 6)
				k.ball(Vector3(x * 0.21, 0.27, 0.05), Vector3(0.06, 0.12, 0.06), b, 6, 8)
				k.ball(Vector3(x * 0.13, 0.07, 0.17), Vector3(0.075, 0.07, 0.13), b, 6, 8)
			k.box(Vector3(0, 0.37, 0.14), Vector3(0.14, 0.06, 0.03), Color(0.85, 0.32, 0.32))
		"fr_lukisan":
			k.box(Vector3(0, 0, 0.03), Vector3(1.3, 0.92, 0.06), W)
			k.box(Vector3(0, 0.18, 0.065), Vector3(1.12, 0.38, 0.01), Color(0.98, 0.72, 0.45))
			k.ball(Vector3(0.22, 0.1, 0.066), Vector3(0.12, 0.12, 0.01), Color(1, 0.93, 0.66), 5, 12)
			for q in [[-0.35, 0.2], [0.05, 0.26], [0.4, 0.17]]:
				k.tri(Vector3(q[0] - 0.3, -0.02, 0.074), Vector3(q[0] + 0.3, -0.02, 0.074), Vector3(q[0], q[1], 0.074), Color(0.4, 0.42, 0.56))
			k.box(Vector3(0, -0.2, 0.066), Vector3(1.12, 0.38, 0.012), Color(0.42, 0.6, 0.38))
			k.box(Vector3(0.1, -0.2, 0.072), Vector3(0.26, 0.38, 0.012), Color(0.45, 0.76, 0.86))
		"fr_jam":
			k.at(Vector3(0, 0, 0.0), Vector3(PI / 2, 0, 0))
			k.cyl(Vector3(0, 0, 0), 0.34, 0.34, 0.07, W, 18)
			k.cyl(Vector3(0, 0.065, 0), 0.28, 0.28, 0.02, Color(0.98, 0.95, 0.86), 18)
			k.reset()
			for i in 12:
				var a := TAU * i / 12.0
				k.box(Vector3(cos(a) * 0.23, sin(a) * 0.23, 0.092), Vector3(0.025, 0.025, 0.01), D)
			k.rod(Vector3(0, 0, 0.1), Vector3(0.1, 0.12, 0.1), 0.012, 0.008, D, 4)
			k.rod(Vector3(0, 0, 0.1), Vector3(-0.05, 0.2, 0.1), 0.009, 0.006, D, 4)
		"fr_tirai":
			k.rod(Vector3(-0.5, 0.42, 0.06), Vector3(0.5, 0.42, 0.06), 0.03, 0.03, L, 6)
			for i in 7:
				var x := -0.42 + i * 0.14
				var n := 4 + (i % 3)
				k.rod(Vector3(x, 0.42, 0.06), Vector3(x, 0.42 - n * 0.14, 0.06), 0.005, 0.005, Color(0.95, 0.92, 0.85), 3)
				for j in n:
					k.ball(Vector3(x, 0.32 - j * 0.14, 0.07), Vector3(0.05, 0.042, 0.02), [Color(0.98, 0.78, 0.72), Color(0.97, 0.94, 0.9), Color(0.7, 0.85, 0.88)][(i + j) % 3], 4, 8)
		"fr_piala":
			var g := Color(0.98, 0.78, 0.3)
			k.box(Vector3(0, 0.25, 0), Vector3(0.42, 0.5, 0.42), D, 0.9)
			k.box(Vector3(0, 0.28, 0.2), Vector3(0.24, 0.12, 0.02), g)
			k.tube([[Vector3(0, 0.5, 0), 0.13, 0.13, g.darkened(0.1)], [Vector3(0, 0.56, 0), 0.04, 0.04, g], [Vector3(0, 0.68, 0), 0.04, 0.04, g], [Vector3(0, 0.8, 0), 0.15, 0.15, g], [Vector3(0, 1.02, 0), 0.19, 0.19, g.lightened(0.15)], [Vector3(0, 1.03, 0), 0.15, 0.15, g.darkened(0.3)]], 14)
			for x in [-1.0, 1.0]:
				for i in 5:
					var a := -1.3 + i * 0.52
					k.rod(Vector3(x * (0.16 + cos(a) * 0.1), 0.89 + sin(a) * 0.1, 0), Vector3(x * (0.16 + cos(a + 0.52) * 0.1), 0.89 + sin(a + 0.52) * 0.1, 0), 0.016, 0.016, g, 5)
		"fr_foto":
			k.box(Vector3(0, 0, 0.03), Vector3(0.62, 0.78, 0.06), D)
			k.box(Vector3(0, 0, 0.065), Vector3(0.5, 0.66, 0.01), Color(0.9, 0.83, 0.68))
			k.ball(Vector3(0, -0.24, 0.07), Vector3(0.2, 0.14, 0.012), Color(0.5, 0.42, 0.34), 5, 10)
			k.ball(Vector3(0, 0.03, 0.074), Vector3(0.13, 0.15, 0.012), Color(0.86, 0.68, 0.52), 6, 11)
			k.ball(Vector3(0, 0.15, 0.078), Vector3(0.22, 0.05, 0.012), Color(0.7, 0.55, 0.34), 4, 10)
			k.ball(Vector3(0, 0.2, 0.08), Vector3(0.12, 0.07, 0.012), Color(0.72, 0.57, 0.36), 4, 10)
			for x in [-0.045, 0.045]:
				k.ball(Vector3(x, 0.05, 0.088), Vector3(0.016, 0.02, 0.006), Color(0.2, 0.14, 0.1), 4, 6)
			for i in 4:
				k.box(Vector3(-0.045 + i * 0.03, -0.045 + absf(i - 1.5) * 0.01, 0.088), Vector3(0.028, 0.014, 0.006), Color(0.6, 0.25, 0.2))
	return k.commit(Models.mat_char())
