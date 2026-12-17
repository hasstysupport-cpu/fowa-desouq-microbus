extends Node
## مدير الإعدادات — يتحمل ويحفظ user://settings.cfg
## مدعّم للأجهزة الضعيفة: تخفيض دقة العرض، إغلاق الظلال، وتحديد الإطارات

const SAVE_PATH := "user://settings.cfg"

# --- جرافيك ---
var gfx_preset := "medium"        # low / medium / high
var scale3d := 0.9             # مقياس دقة العرض 3D
var shadows := true
var vsync := true
var max_fps := 60              # 0 = بدون حد

# --- تحكم ---
var steer_sensitivity := 1.0
var invert_steer := false
var steer_assist := true

# --- قيادة ---
var transmission := "auto"     # auto / manual

# --- صوت ---
var master_volume := 0.8


func _ready() -> void:
	load_settings()
	apply_graphics()
	apply_audio()


## يطبّق مستوى الجرافيك الجاهز للأجهزة الضعيفة
func set_preset(preset: String) -> void:
	gfx_preset = preset
	match preset:
		"low":
			scale3d = 0.6
			shadows = false
		"medium":
			scale3d = 0.8
			shadows = true
		"high":
			scale3d = 1.0
			shadows = true


func apply_graphics() -> void:
	var win := get_window()
	if win != null:
		win.scaling_3d_scale = scale3d
	Engine.max_fps = max_fps
	for light in get_tree().get_nodes_in_group("sun"):
		light.shadow_enabled = shadows
	var mode := DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED
	DisplayServer.window_set_vsync_mode(mode)


func apply_audio() -> void:
	var db := linear_to_db(clampf(master_volume, 0.0, 1.0))
	AudioServer.set_bus_volume_db(0, db)
	AudioServer.set_bus_mute(0, master_volume <= 0.01)


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("graphics", "preset", gfx_preset)
	cfg.set_value("graphics", "scale3d", scale3d)
	cfg.set_value("graphics", "shadows", shadows)
	cfg.set_value("graphics", "vsync", vsync)
	cfg.set_value("graphics", "max_fps", max_fps)
	cfg.set_value("controls", "steer_sensitivity", steer_sensitivity)
	cfg.set_value("controls", "invert_steer", invert_steer)
	cfg.set_value("controls", "steer_assist", steer_assist)
	cfg.set_value("driving", "transmission", transmission)
	cfg.set_value("audio", "master_volume", master_volume)
	cfg.save(SAVE_PATH)


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	gfx_preset = cfg.get_value("graphics", "preset", gfx_preset)
	scale3d = cfg.get_value("graphics", "scale3d", scale3d)
	shadows = cfg.get_value("graphics", "shadows", shadows)
	vsync = cfg.get_value("graphics", "vsync", vsync)
	max_fps = cfg.get_value("graphics", "max_fps", max_fps)
	steer_sensitivity = cfg.get_value("controls", "steer_sensitivity", steer_sensitivity)
	invert_steer = cfg.get_value("controls", "invert_steer", invert_steer)
	steer_assist = cfg.get_value("controls", "steer_assist", steer_assist)
	transmission = cfg.get_value("driving", "transmission", transmission)
	master_volume = cfg.get_value("audio", "master_volume", master_volume)

var route := 0
var vehicle := 0
const LINES := ["فوه إلى دسوق", "دسوق إلى فوه", "سرفيس فوه", "سرفيس دسوق", "قطار فوه", "قطار دسوق"]
const SEATS := [14, 8, 3]
