extends Node
## Musik, suara alam, dan efek. Semua berkas dibuat sendiri untuk game ini.

const DIR := "res://assets/suara/"
const TRACKS := {"semi": "Pagi di Sungai Emas", "panas": "Semangka Belah Dua", "gugur": "Daun yang Pulang", "dingin": "Jejak Kelinci", "malam": "Lampu Terakhir",
	"pulau": "Rosita Berlayar", "rumah": "Papan Ketiga", "festival": "Alun-Alun Menari", "tema": "Panen Abadi"}

var _pool: Array = []
var _pi := 0
var _mus: Array = []            # dua pemutar untuk peralihan halus
var _cur := 0
var _track := ""
var _amb := {}                  # nama -> pemutar
var _want := {}                 # nama -> volume 0..1
var _cache := {}
var _play_t := 0.0
var _rest := 0.0
var radio := ""                 # lagu pilihan di radio rumah
var played := {}                # untuk uji otomatis
var _last := {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for b in ["Musik", "Efek"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
	for i in 12:
		var p := AudioStreamPlayer.new()
		p.bus = "Efek"
		add_child(p)
		_pool.append(p)
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.bus = "Musik"
		p.volume_db = -60.0
		add_child(p)
		_mus.append(p)
	apply()

func apply() -> void:
	for q in [["Musik", "musik", -5.0], ["Efek", "efek", 0.0]]:
		var v := float(GameState.settings[q[1]])
		var i := AudioServer.get_bus_index(q[0])
		AudioServer.set_bus_mute(i, v <= 0.01)
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, 0.01)) + float(q[2]))

func _stream(file: String, loop: bool = false) -> AudioStream:
	if not _cache.has(file):
		var path := DIR + file
		var s: AudioStream = load(path) if ResourceLoader.exists(path) else null
		if s is AudioStreamOggVorbis:
			s.loop = loop
		_cache[file] = s
	return _cache[file]

## Efek sekali bunyi. vol dalam dB, vary = variasi nada
func sfx(id: String, vol: float = 0.0, vary: float = 0.05, pitch: float = 1.0) -> void:
	# suara yang sama dalam satu saat cukup sekali
	var now := Time.get_ticks_msec()
	if now - int(_last.get(id, -999)) < 35:
		return
	_last[id] = now
	played[id] = int(played.get(id, 0)) + 1
	var s := _stream("sfx_%s.wav" % id)
	if s == null:
		push_warning("suara tidak ada: " + id)
		return
	var p: AudioStreamPlayer = _pool[_pi]
	_pi = (_pi + 1) % _pool.size()
	p.stream = s
	p.volume_db = vol
	p.pitch_scale = maxf(0.2, pitch * randf_range(1.0 - vary, 1.0 + vary))
	p.play()

## Efek dari suatu tempat: makin jauh makin pelan
func at(id: String, d: float, reach: float = 22.0, vol: float = 0.0) -> void:
	if d < reach:
		sfx(id, vol - 26.0 * d / reach)

func music(id: String) -> void:
	if id == _track:
		return
	_track = id
	_play_t = 0.0
	_rest = 0.0
	_cur = 1 - _cur
	var p: AudioStreamPlayer = _mus[_cur]
	p.stream = _stream("lagu_%s.ogg" % id, true) if id != "" else null
	p.volume_db = -40.0
	if p.stream:
		p.play()

func current() -> String:
	return _track

func ambience(d: Dictionary) -> void:
	_want = d

func _process(delta: float) -> void:
	# lagu berhenti sejenak setelah beberapa menit supaya telinga istirahat
	_play_t += delta
	var target := 0.0
	if _track != "" and _play_t > 170.0 and _track != "festival" and _track != "tema":
		_rest += delta
		target = -60.0
		if _rest > 40.0:
			_play_t = 0.0
			_rest = 0.0
	for i in 2:
		var p: AudioStreamPlayer = _mus[i]
		p.volume_db = move_toward(p.volume_db, target if i == _cur else -60.0, delta * (26.0 if i == _cur and target == 0.0 else 18.0))
		if i != _cur and p.playing and p.volume_db <= -59.0:
			p.stop()
	for id in _want:
		if not _amb.has(id) and float(_want[id]) > 0.02:
			var a := AudioStreamPlayer.new()
			a.bus = "Efek"
			a.stream = _stream("alam_%s.ogg" % id, true)
			a.volume_db = -60.0
			add_child(a)
			_amb[id] = a
	for id in _amb:
		var a: AudioStreamPlayer = _amb[id]
		var v := float(_want.get(id, 0.0))
		a.volume_db = move_toward(a.volume_db, linear_to_db(maxf(v, 0.001)), delta * 30.0)
		if v > 0.02 and not a.playing:
			a.play()
		elif v <= 0.02 and a.playing and a.volume_db < -50.0:
			a.stop()

func _exit_tree() -> void:
	for p in _pool + _mus + _amb.values():
		p.stop()
		p.stream = null
	_cache.clear()
