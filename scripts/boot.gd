class_name Boot
extends RefCounted
## Penjaga saat memuat. Sebelum tahap berisiko, namanya ditulis ke berkas.
## Kalau aplikasi mati di tengah tahap, berkas itu masih ada saat dibuka lagi:
## tahap tersebut dianggap gagal di HP ini dan memakai cara yang lebih sederhana.

const PATH := "user://tahap_muat.cfg"
static var fails := {}          # tahap -> berapa kali crash
static var last_crash := ""
static var _pending := ""
static var passed := false      # uji GPU sudah lolos di versi ini

static func init() -> void:
	var cf := ConfigFile.new()
	if cf.load(PATH) != OK:
		return
	# versi baru mulai dari nol, supaya perbaikan ikut dicoba
	if str(cf.get_value("boot", "versi", "")) != version():
		return
	fails = cf.get_value("boot", "gagal", {})
	passed = cf.get_value("boot", "lolos", false)
	var p := str(cf.get_value("boot", "tahap", ""))
	if p != "":
		last_crash = p
		fails[p] = int(fails.get(p, 0)) + 1
	_save()

## Perangkat genggam memakai jalur gambar yang paling aman. "--hp" menirunya di PC.
static func mobile() -> bool:
	return OS.has_feature("mobile") or OS.get_cmdline_user_args().has("--hp")

## true kalau bahan khusus tidak jalan di HP ini, jadi pakai bahan bawaan Godot
static func plain(step: String) -> bool:
	return failed(step) > 0 or failed("dunia") > 0

static func rigid() -> bool:
	return mobile() or failed("tokoh") > 0

static func real_shadows() -> bool:
	return bool(GameState.settings["shadow"]) and failed("bayangan") == 0 and failed("dunia") == 0

static func version() -> String:
	return str(ProjectSettings.get_setting("application/config/version", "0"))

static func begin(step: String) -> void:
	_pending = step
	_save()

static func done() -> void:
	if _pending != "":
		_pending = ""
		_save()

static func failed(step: String) -> int:
	return int(fails.get(step, 0))

static func _save() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var cf := ConfigFile.new()
	cf.set_value("boot", "versi", version())
	cf.set_value("boot", "tahap", _pending)
	cf.set_value("boot", "gagal", fails)
	cf.set_value("boot", "lolos", passed)
	cf.save(PATH)

static func report() -> String:
	if fails.is_empty():
		return ""
	return "Mode aman aktif (%s) · %s · %s" % [", ".join(fails.keys().map(func(k): return "%s x%d" % [k, fails[k]])), OS.get_model_name(), RenderingServer.get_video_adapter_name()]
