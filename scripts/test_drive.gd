extends Node3D
## مشهد التجربة: طريق فوه ⇄ دسوق + محطات الركاب + HUD + قايمة الإيقاف
## v0.1: الطريق مستقيم (نسخة تجريبية) — لاحقًا الخريطة الحقيقية من OpenStreetMap

const ROAD_LEN := 2600.0
const ROAD_HALF_W := 6.0
const STOP_Z := [0.0, -900.0, -1800.0, -2500.0]
const STOP_NAMES := ["محطة فوه", "محطة البرايمة", "محطة المعارضة", "محطة دسوق"]
const FARE := 15.0

var bus                                   # (بدون نوع — عشان ندعي دوال السكريبت دايناميكيًا)
var cam: Camera3D
var cam_far := false

# --- حالة الرحلة ---
var money := 0.0
var passengers := 0
var next_stop_idx := 0
var stops_done := 0

# --- HUD ---
var hud: CanvasLayer
var speed_lbl: Label
var gear_lbl: Label
var money_lbl: Label
var stop_lbl: Label
var warn_lbl: Label
var flash_lbl: Label
var rpm_fill: ColorRect
var wheel_widget: Control
var gas_btn: Control
var brake_btn: Control
var horn_btn: Control
var cash_player: AudioStreamPlayer
var pause_layer: CanvasLayer
var ride_done := false


func _ready() -> void:
	_build_world()
	_build_bus()
	_build_camera()
	_build_hud()
	print("test_drive جاهز — فوه ⇄ دسوق")


# ====================== بناء العالم ======================
func _build_world() -> void:
	# --- سماء وشمس ---
	var env := Environment.new()
	var sky := Sky.new()
	var psm := ProceduralSkyMaterial.new()
	psm.sky_top_color = Color("#5b9bd5")
	psm.sky_horizon_color = Color("#e8d5a3")
	psm.ground_bottom_color = Color("#8a744c")
	psm.ground_horizon_color = Color("#c2a46b")
	sky.sky_material = psm
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 1.1
	env.fog_enabled = true
	env.fog_light_color = Color("#e8d5a3")
	env.fog_density = 0.0015
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -35, 0)
	sun.light_energy = 1.15
	sun.add_to_group("sun")
	sun.shadow_enabled = Settings.shadows
	add_child(sun)
	Settings.apply_graphics()

	# --- الأرض حوالين الطريق ---
	var ground := MeshInstance3D.new()
	var gm := PlaneMesh.new()
	gm.size = Vector2(2400, 1200)
	ground.mesh = gm
	ground.material_override = ModelsBuilder._mat(Color("#8f7a52"))
	ground.position = Vector3(0, 0, -ROAD_LEN * 0.5)
	add_child(ground)

	# --- أرض زراعية خضرا على جناب الطريق ---
	for side in [-1, 1]:
		for i in range(26):
			var z := -i * 100.0 + 30.0
			var field := MeshInstance3D.new()
			var fmesh := PlaneMesh.new()
			fmesh.size = Vector2(60, 80)
			field.mesh = fmesh
			var green := Color("#5d7a4a").lerp(Color("#7a9455"), float(i) / 26.0)
			field.material_override = ModelsBuilder._mat(green)
			field.position = Vector3(side * 28.0, 0.02, z)
			add_child(field)

	# --- الطريق الأسفلتي ---
	var road := MeshInstance3D.new()
	var rm := PlaneMesh.new()
	rm.size = Vector2(ROAD_HALF_W * 2.0, ROAD_LEN + 200.0)
	road.mesh = rm
	road.material_override = ModelsBuilder._mat(Color("#3b3b40"), 0.05, 0.95)
	road.rotation = Vector3(-PI / 2, 0, 0)
	road.position = Vector3(0, 0.01, -ROAD_LEN * 0.5)
	add_child(road)

	# خطوط منقطة في النص
	for z in range(int(-ROAD_LEN), 50, 14):
		var dash := MeshInstance3D.new()
		var dm := PlaneMesh.new()
		dm.size = Vector2(0.35, 2.4)
		dash.mesh = dm
		dash.material_override = ModelsBuilder._mat(Color("#e8e3d5"))
		dash.rotation = Vector3(-PI / 2, 0, 0)
		dash.position = Vector3(0, 0.02, z)
		add_child(dash)

	# خطوط جوانب الطريق
	for side in [-1, 1]:
		var edge := MeshInstance3D.new()
		var em := PlaneMesh.new()
		em.size = Vector2(0.3, ROAD_LEN + 200.0)
		edge.mesh = em
		edge.material_override = ModelsBuilder._mat(Color("#d8d3c4"))
		edge.rotation = Vector3(-PI / 2, 0, 0)
		edge.position = Vector3(side * (ROAD_HALF_W - 0.4), 0.02, -ROAD_LEN * 0.5)
		add_child(edge)

	_build_palms()
	_build_fowa()
	_build_desouq()
	_build_stops()


func _build_palms() -> void:
	var i := 0
	for z in range(int(-ROAD_LEN), 40, 45):
		var side := 1 if i % 2 == 0 else -1
		var x := side * (ROAD_HALF_W + 2.5)
		var palm := Node3D.new()
		palm.position = Vector3(x, 0, z)
		var h := 4.5 + (i % 3) * 0.8
		ModelsBuilder.cyl(palm, 0.16, 0.22, h, Vector3(0, h * 0.5, 0), Color("#7a5b3a"))
		for k in range(6):
			var a := k * TAU / 6.0
			ModelsBuilder.box(palm, Vector3(1.6, 0.08, 0.4), Vector3(cos(a) * 0.7, h - 0.15, sin(a) * 0.7), Color("#4c6b3f"), Vector3(0, a + PI / 2, -0.35))
		add_child(palm)
		i += 1


func _build_fowa() -> void:
	# فوه عند بداية الطريق — بيوت + مسجد بقبة ومأذنة (إشارة لمسجد القنائي)
	var town := Node3D.new()
	town.position = Vector3(0, 0, 30)
	add_child(town)

	var house_colors := [Color("#e8e3d5"), Color("#d9c9a3"), Color("#c2a46b"), Color("#e0d5c0")]
	var idx := 0
	for x in [-18.0, -10.0, 10.0, 18.0, -26.0, 26.0]:
		var h := 4.0 + (idx % 3)
		var w := 6.0 + (idx % 2) * 2.0
		ModelsBuilder.box(town, Vector3(w, h, w * 0.8), Vector3(x, h * 0.5, -6.0 + (idx % 2) * 4.0), house_colors[idx % house_colors.size()])
		idx += 1

	var mosque := Node3D.new()
	mosque.position = Vector3(-16.0, 0, 26.0)
	ModelsBuilder.box(mosque, Vector3(10, 7, 10), Vector3(0, 3.5, 0), Color("#e8e3d5"))
	ModelsBuilder.sph(mosque, 4.5, Vector3(0, 7.0, 0), Color("#c2a46b"), 12)
	ModelsBuilder.cyl(mosque, 1.0, 1.1, 14.0, Vector3(6.5, 7.0, 0), Color("#e8e3d5"))
	ModelsBuilder.cone(mosque, 1.3, 2.2, Vector3(6.5, 15.1, 0), Color("#c2a46b"))
	town.add_child(mosque)

	ModelsBuilder.label3d(town, "فوه", Vector3(0, 7.0, -20.0), 130, Color(1, 0.9, 0.55))
	ModelsBuilder.label3d(town, "مدينة المساجد — 26 أثرًا إسلاميًا", Vector3(0, 5.4, -20.0), 48, Color(0.95, 0.95, 0.9))


func _build_desouq() -> void:
	# دسوق في آخر الطريق — جامع السيد إبراهيم الدسوقي (قبة + مأذنتين)
	var town := Node3D.new()
	town.position = Vector3(0, 0, -ROAD_LEN - 30)
	add_child(town)

	var house_colors := [Color("#e8e3d5"), Color("#d9c9a3"), Color("#c2a46b"), Color("#e0d5c0"), Color("#c9b18a")]
	var idx := 0
	for x in [-22.0, -13.0, -6.0, 6.0, 13.0, 22.0]:
		var h := 4.0 + (idx % 3)
		var w := 7.0 + (idx % 2) * 2.0
		ModelsBuilder.box(town, Vector3(w, h, w * 0.8), Vector3(x, h * 0.5, 8.0 - (idx % 2) * 4.0), house_colors[idx % house_colors.size()])
		idx += 1

	var mosque := Node3D.new()
	mosque.position = Vector3(-20.0, 0, -4.0)
	ModelsBuilder.box(mosque, Vector3(14, 9, 14), Vector3(0, 4.5, 0), Color("#e8e3d5"))
	ModelsBuilder.sph(mosque, 6.0, Vector3(0, 9.2, 0), Color("#c2a46b"), 14)
	ModelsBuilder.cyl(mosque, 1.1, 1.2, 16.0, Vector3(8.0, 8.0, 0), Color("#e8e3d5"))
	ModelsBuilder.cone(mosque, 1.4, 2.4, Vector3(8.0, 17.2, 0), Color("#c2a46b"))
	ModelsBuilder.cyl(mosque, 1.1, 1.2, 16.0, Vector3(-8.0, 8.0, 0), Color("#e8e3d5"))
	ModelsBuilder.cone(mosque, 1.4, 2.4, Vector3(-8.0, 17.2, 0), Color("#c2a46b"))
	town.add_child(mosque)

	ModelsBuilder.label3d(town, "دسوق", Vector3(0, 7.0, 40.0), 130, Color(1, 0.9, 0.55))
	ModelsBuilder.label3d(town, "جامع السيد إبراهيم الدسوقي", Vector3(0, 5.4, 40.0), 52, Color(0.95, 0.95, 0.9))


func _build_stops() -> void:
	for i in range(STOP_Z.size()):
		var stop := Node3D.new()
		stop.position = Vector3(ROAD_HALF_W + 2.0, 0, STOP_Z[i])
		ModelsBuilder.box(stop, Vector3(4.0, 0.15, 1.6), Vector3(0, 2.2, 0), Color("#2a2d31"))
		ModelsBuilder.box(stop, Vector3(0.12, 2.2, 0.12), Vector3(-1.8, 1.1, -0.6), Color("#8f949c"))
		ModelsBuilder.box(stop, Vector3(0.12, 2.2, 0.12), Vector3(1.8, 1.1, -0.6), Color("#8f949c"))
		ModelsBuilder.box(stop, Vector3(0.14, 2.2, 0.14), Vector3(0, 1.1, -0.6), Color("#8f949c"))
		ModelsBuilder.label3d(stop, STOP_NAMES[i], Vector3(0, 3.4, 0), 60, Color(1, 0.88, 0.5), true)
		stop.set_meta("stop_idx", i)
		add_child(stop)


# ====================== الميكروباص ======================
func _build_bus() -> void:
	bus = Node3D.new()
	bus.name = "BusRoot"
	bus.set_script(load("res://scripts/microbus.gd"))
	add_child(bus)
	bus.position = Vector3(0, 0, 60.0)


func _build_camera() -> void:
	cam = Camera3D.new()
	cam.position = Vector3(0, 5.2, 70.0)
	add_child(cam)
	cam.make_current()


# ====================== HUD ======================
func _build_hud() -> void:
	hud = CanvasLayer.new()
	hud.name = "HUD"
	add_child(hud)

	speed_lbl = _mk_label(hud, 34, Color(1, 1, 1), "٠ كم/س")
	speed_lbl.position = Vector2(20, 16)
	gear_lbl = _mk_label(hud, 30, Color(1, 0.85, 0.5), "العلبة: D1")
	gear_lbl.position = Vector2(20, 58)

	var rpm_bg := ColorRect.new()
	rpm_bg.color = Color(0, 0, 0, 0.55)
	rpm_bg.position = Vector2(20, 104)
	rpm_bg.size = Vector2(220, 14)
	hud.add_child(rpm_bg)
	rpm_fill = ColorRect.new()
	rpm_fill.color = Color(0.98, 0.85, 0.5)
	rpm_fill.position = Vector2(22, 106)
	rpm_fill.size = Vector2(0, 10)
	hud.add_child(rpm_fill)

	money_lbl = _mk_label(hud, 28, Color(0.6, 1, 0.6), "٠ جنيه")
	money_lbl.position = Vector2(20, 126)

	stop_lbl = _mk_label(hud, 30, Color(1, 0.95, 0.75), "المحطة الجاية: محطة فوه")
	_wide(stop_lbl, 16)
	warn_lbl = _mk_label(hud, 26, Color(1, 0.45, 0.4), "")
	_wide(warn_lbl, 88)
	flash_lbl = _mk_label(hud, 36, Color(0.6, 1, 0.6), "")
	_wide(flash_lbl, 260)
	flash_lbl.visible = false

	# --- عجلة القيادة + أزرار اللمس (لو شاشة لمس) ---
	if DisplayServer.is_touchscreen_available():
		wheel_widget = preload("res://scripts/steering_wheel.gd").new()
		wheel_widget.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
		wheel_widget.offset_left = 30
		wheel_widget.offset_top = -190
		hud.add_child(wheel_widget)

		gas_btn = preload("res://scripts/touch_button.gd").new()
		gas_btn.text = "بنزين"
		gas_btn.color = Color(0.16, 0.45, 0.2)
		gas_btn.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		gas_btn.offset_left = -230
		gas_btn.offset_top = -140
		hud.add_child(gas_btn)

		brake_btn = preload("res://scripts/touch_button.gd").new()
		brake_btn.text = "فرامل"
		brake_btn.color = Color(0.6, 0.2, 0.2)
		brake_btn.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		brake_btn.offset_left = -110
		brake_btn.offset_top = -140
		hud.add_child(brake_btn)

		horn_btn = preload("res://scripts/touch_button.gd").new()
		horn_btn.text = "بوري"
		horn_btn.color = Color(0.55, 0.4, 0.15)
		horn_btn.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		horn_btn.offset_left = -170
		horn_btn.offset_top = -270
		hud.add_child(horn_btn)

	# صوت الفلوس
	cash_player = AudioStreamPlayer.new()
	cash_player.stream = load("res://assets/sfx/cash.wav")
	cash_player.volume_db = -4.0
	add_child(cash_player)

	_build_pause_menu()


func _mk_label(parent: Node, fsize: int, color: Color, text_val: String) -> Label:
	var l := Label.new()
	l.text = text_val
	l.add_theme_font_size_override("font_size", fsize)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	parent.add_child(l)
	return l


## يخلي الليبل عرض كامل للشاشة ومتوسّط أفقياً
func _wide(l: Label, top: int) -> void:
	l.anchor_left = 0.0
	l.anchor_right = 1.0
	l.offset_left = 0
	l.offset_right = 0
	l.offset_top = top
	l.offset_bottom = top + 40
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _build_pause_menu() -> void:
	pause_layer = CanvasLayer.new()
	pause_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(pause_layer)

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_layer.add_child(dim)
	var _p = dim

	var title := _mk_label(pause_layer, 44, Color(1, 0.9, 0.55), "قافلة شوية 🛑")
	_wide(title, 120)
	title.visible = false

	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	box.visible = false
	pause_layer.add_child(box)

	var resume := Button.new()
	resume.text = "كمّل يا أسطى"
	box.add_child(resume)
	resume.pressed.connect(_resume)

	var settings_btn := Button.new()
	settings_btn.text = "الإعدادات"
	box.add_child(settings_btn)
	settings_btn.pressed.connect(_go_settings)

	var main_btn := Button.new()
	main_btn.text = "القايمة الرئيسية"
	box.add_child(main_btn)
	main_btn.pressed.connect(_go_main)

	dim.visible = false
	pause_layer.set_meta("dim", dim)
	pause_layer.set_meta("box", box)
	pause_layer.set_meta("title", title)


func _resume() -> void:
	get_tree().paused = false
	_hide_pause()


func _go_settings() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/settings_menu.tscn")


func _go_main() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


func _show_pause() -> void:
	get_tree().paused = true
	(pause_layer.get_meta("dim") as ColorRect).visible = true
	(pause_layer.get_meta("box") as VBoxContainer).visible = true
	(pause_layer.get_meta("title") as Label).visible = true


func _hide_pause() -> void:
	(pause_layer.get_meta("dim") as ColorRect).visible = false
	(pause_layer.get_meta("box") as VBoxContainer).visible = false
	(pause_layer.get_meta("title") as Label).visible = false


# ====================== الحلقات ======================
func _process(dt: float) -> void:
	if Input.is_action_just_pressed("pause") and not ride_done:
		if get_tree().paused:
			_resume()
		else:
			_show_pause()

	if Input.is_action_just_pressed("camera"):
		cam_far = not cam_far

	_update_camera(dt)
	_update_hud()
	_check_stops()


func _update_camera(dt: float) -> void:
	if bus == null:
		return
	var off := Vector3(0, 7.5, 14.0) if cam_far else Vector3(0, 5.0, 8.2)
	var target: Vector3 = bus.global_position + bus.global_transform.basis * off
	cam.position = cam.position.lerp(target, clampf(dt * 3.5, 0.0, 1.0))
	var look: Vector3 = bus.global_position + Vector3(0, 1.6, 0) - bus.global_transform.basis * Vector3(0, 0, 4)
	cam.look_at(look, Vector3.UP)


func _update_hud() -> void:
	if bus == null:
		return
	speed_lbl.text = "%d كم/س" % roundi(bus.kmh())
	gear_lbl.text = "العلبة: %s" % bus.gear_label()
	var ratio: float = (bus.rpm - 850.0) / 3350.0
	rpm_fill.size.x = clampf(ratio, 0.0, 1.0) * 216.0
	rpm_fill.color = Color(0.98, 0.85, 0.5).lerp(Color(0.95, 0.3, 0.25), clampf(ratio * 1.3, 0, 1))
	money_lbl.text = "%d جنيه | ركاب: %d/14" % [roundi(money), passengers]

	if next_stop_idx < STOP_Z.size():
		var dist := absf(bus.position.z - STOP_Z[next_stop_idx])
		stop_lbl.text = "المحطة الجاية: %s — %d متر" % [STOP_NAMES[next_stop_idx], roundi(dist)]

	if bus.offroad:
		warn_lbl.text = "بره الطريق! ارجع يا أسطى"
		warn_lbl.visible = true
	else:
		warn_lbl.visible = false

	# لوحة اللمس → الميكروباص
	if wheel_widget != null:
		bus.touch_steer = wheel_widget.touch_steer
	if gas_btn != null:
		bus.touch_throttle = 1.0 if gas_btn.held else 0.0
		bus.touch_brake = 1.0 if brake_btn.held else 0.0
	if horn_btn != null and horn_btn.held:
		bus.horn_player.play()


func _check_stops() -> void:
	if bus == null:
		return
	if next_stop_idx < STOP_Z.size():
		var dist_z := absf(bus.position.z - STOP_Z[next_stop_idx])
		if dist_z < 14.0 and absf(bus.position.x) < ROAD_HALF_W + 4.0 and bus.kmh() < 6.0:
			money += FARE
			passengers = mini(passengers + 5, 14)
			stops_done += 1
			cash_player.play()
			next_stop_idx += 1
			_flash("ركاب نزلوا! +%d جنيه 🎉" % roundi(FARE))
			if stops_done >= STOP_Z.size():
				_finish_ride()


func _flash(text_val: String) -> void:
	flash_lbl.text = text_val
	flash_lbl.modulate.a = 1.0
	flash_lbl.visible = true
	var tw := create_tween()
	tw.tween_property(flash_lbl, "modulate:a", 0.0, 2.4).from(1.0).set_delay(1.2)


func _finish_ride() -> void:
	ride_done = true
	_flash("كملت الرحلة من فوه لدسوق! 🎉 إجمالي: %d جنيه" % roundi(money))
	await get_tree().create_timer(4.5).timeout
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
