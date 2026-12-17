extends Node3D
const IconKey:=preload("res://scripts/icon_button.gd")
var city := preload("res://scripts/delta.gd").new()
var stops := []
var names := []
var parts := []
var local := Settings.route >= 2
var queues := {}
var traffic := preload("res://scripts/traffic.gd").new()
var street_label: Label
var shifter
var mode_button: IconKey
var steering_button: IconKey
var door_button: IconKey
var busy := false
var door_amount := 0.0
var served := -1
var seat_people := []
var driving_controls := []
var atlas
var turn_mode := 0
var left_button: Control
var right_button: Control
var hand_button: Control
var capacity: int = Settings.SEATS[Settings.vehicle]
var layout
var weather
var world_env:Environment
var daylight:DirectionalLight3D
var clutch:Control
var trip_status:Label
var controls:={}
var mode := 0
var glance := 0.0
var glance_touch := -1


func road_distance(pos: Vector3) -> float:
	return city.clearance(pos)

func _player_contact(kind:String,actor:Node3D,position_hit:Vector3):
	if kind=="pedestrian" and actor:
		weather.rider.say("careful",true)
		actor.startle(bus.position)
	elif kind=="vehicle":
		weather.rider.say("slow",true)

var bus                                   # (بدون نوع — عشان ندعي دوال السكريبت دايناميكيًا)
var cam: Camera3D


# --- حالة الرحلة ---
var money := 0.0
var passengers := 0
var next_stop_idx := 0
var radar: Control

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
	add_to_group("drive")
	add_child(city)
	var route = city.routes[Settings.route]
	names = route[0]
	parts = route[1]
	for part in parts:
		stops.append(city.vector(part[0]))
	stops.append(city.vector(parts[-1][-1]))
	city.leg(parts[0])
	city.stream(stops[0])
	_build_world()
	_build_bus()
	add_child(traffic)
	traffic.setup(city,bus)
	_build_camera()
	_build_hud()
	print("test_drive جاهز — فوه ⇄ دسوق")


# ====================== بناء العالم ======================
func _build_world() -> void:
	# --- سماء وشمس ---
	var env := Environment.new()
	world_env=env
	var sky := Sky.new()
	var psm := PanoramaSkyMaterial.new()
	psm.panorama = preload("res://assets/surfaces/sky.hdr")
	psm.energy_multiplier = .74
	sky.sky_material = psm
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = .43
	env.fog_enabled = true
	env.fog_light_color = Color("#b5d1dd")
	env.fog_density = 0.0045
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	daylight=sun
	sun.rotation_degrees = Vector3(-55, -35, 0)
	sun.light_energy = .64
	sun.directional_shadow_max_distance = 62
	sun.add_to_group("sun")
	sun.shadow_enabled = Settings.shadows
	add_child(sun)
	Settings.apply_graphics()

	# --- الأرض حوالين الطريق ---
	var ground := MeshInstance3D.new()
	var gm := PlaneMesh.new()
	gm.size = Vector2(40000,40000)
	ground.mesh = gm
	var earth:=StandardMaterial3D.new()
	earth.albedo_texture=preload("res://assets/surfaces/plastered_wall_02.jpg")
	earth.albedo_color=Color("#867358")
	earth.uv1_scale=Vector3(5000,5000,1)
	ground.material_override=earth
	ground.position.y = -.12
	add_child(ground)
	_build_stops()
	_build_places()

func heading(i:int) -> Vector3:
	if i<parts.size():
		return city.vector(parts[i][1]).direction_to(stops[i]) * -1
	return city.vector(parts[-1][-2]).direction_to(stops[i])

func _build_stops() -> void:
	for i in range(stops.size()):
		if i > 0 and stops[i] == stops[0]:
			continue
		var stop := Node3D.new()
		var side := heading(i).cross(Vector3.UP)
		stop.position = stops[i] + side * 7.0
		stop.rotation.y = atan2(-heading(i).x,-heading(i).z)
		queues[i] = []
		if i < parts.size():
			for j in ceili(capacity*.65):
				var person = preload("res://scripts/walker.gd").new()
				person.setup(j)
				add_child(person)
				person.position = stops[i]+side*(5.0+0.72*(j%2))+heading(i)*(j/2-2)
				person.previous=person.position
				person.look_at(stops[i],Vector3.UP,true)
				queues[i].append(person)
		if i==0 or i==stops.size()-1:
			var depot := Node3D.new()
			add_child(depot)
			depot.position = stops[i]+side*14
			depot.rotation = stop.rotation
			ModelsBuilder.box(depot,Vector3(13,.1,13),Vector3.ZERO,Color("#666764"))
			ModelsBuilder.box(depot,Vector3(12,.18,7),Vector3(0,3.45,0),Color("#1b636d"))
			ModelsBuilder.box(depot,Vector3(12,.74,.16),Vector3(0,3.4,3.5),Color("#124352"))
			ModelsBuilder.label3d(depot,"سرفيس • فوه ودسوق",Vector3(0,3.46,3.61),76)
			for k in [-1,1]:
				for m in [-1,1]:
					ModelsBuilder.box(depot,Vector3(.13,3.5,.13),Vector3(k*5.8,1.75,m*3.3),Color.SILVER)
			for bay in 4:
				ModelsBuilder.box(depot,Vector3(.1,.03,8),Vector3(-4.6+bay*3.2,.067,0),Color("#e6c876"))
			for j in 3:
				var parked := ModelsBuilder.build_microbus(self)
				parked.position = stops[i]+side*(11+j*3.3)
				parked.rotation.y = stop.rotation.y
				ModelsBuilder.box(self,Vector3(3.2,.1,7),parked.position,Color("#686763"),parked.rotation)
		ModelsBuilder.box(stop, Vector3(4.0, 0.15, 1.6), Vector3(0, 2.2, 0), Color("#2a2d31"))
		ModelsBuilder.box(stop, Vector3(0.12, 2.2, 0.12), Vector3(-1.8, 1.1, -0.6), Color("#8f949c"))
		ModelsBuilder.box(stop, Vector3(0.12, 2.2, 0.12), Vector3(1.8, 1.1, -0.6), Color("#8f949c"))
		ModelsBuilder.box(stop, Vector3(0.14, 2.2, 0.14), Vector3(0, 1.1, -0.6), Color("#8f949c"))
		var sign_color:=Color("#11695a") if Settings.route in [2,4] else Color("#194669")
		ModelsBuilder.box(stop,Vector3(4.15,.65,.12),Vector3(0,2.56,.73),sign_color)
		ModelsBuilder.box(stop,Vector3(3.45,.1,.42),Vector3(0,.63,-.29),Color("#95633f"))
		for x in [-1.28,1.28]:
			ModelsBuilder.box(stop,Vector3(.09,.64,.27),Vector3(x,.32,-.29),Color("#383b43"))
		ModelsBuilder.label3d(stop,names[i],Vector3(0,2.56,.805),49,Color.WHITE)
		ModelsBuilder.label3d(stop,"خط "+str(Settings.route+1)+" • "+names[i],Vector3(0,3.4,0),55,Color("#ffcd6b"),true)
		stop.set_meta("stop_idx", i)
		add_child(stop)


# ====================== الميكروباص ======================
func _build_bus() -> void:
	bus = Node3D.new()
	bus.name = "BusRoot"
	bus.set_script(load("res://scripts/microbus.gd"))
	add_child(bus)
	bus.position = stops[0]
	bus.look_at(bus.position+heading(0))


func _build_camera() -> void:
	cam = Camera3D.new()
	cam.position = Vector3(0, 5.2, 70.0)
	add_child(cam)
	cam.make_current()
	cam.far = 102 if Settings.gfx_preset=="low" else 185
	cam.near = .035
	cam.fov = 77
	_build_cabin()


# ====================== HUD ======================
func _build_hud() -> void:
	hud = CanvasLayer.new()
	hud.name = "HUD"
	add_child(hud)
	weather=preload("res://scripts/conditions.gd").new()
	hud.add_child(weather)
	weather.setup(self,world_env,daylight)
	trip_status=_mk_label(hud,18,Color("#ffda87"),"")
	trip_status.position=Vector2(20,261)

	speed_lbl = _mk_label(hud, 25, Color(1, 1, 1), "٠ كم في الساعة")
	speed_lbl.position = Vector2(20, 16)
	gear_lbl = _mk_label(hud, 30, Color(1, 0.85, 0.5), "العلبة: D1")
	gear_lbl.position = Vector2(20, 58)

	var rpm_bg := ColorRect.new()
	rpm_bg.color = Color(0, 0, 0, 0.55)
	rpm_bg.mouse_filter=Control.MOUSE_FILTER_IGNORE
	rpm_bg.position = Vector2(20, 99)
	rpm_bg.size = Vector2(220, 14)
	hud.add_child(rpm_bg)
	rpm_fill = ColorRect.new()
	rpm_fill.color = Color(0.98, 0.85, 0.5)
	rpm_fill.mouse_filter=Control.MOUSE_FILTER_IGNORE
	rpm_fill.position = Vector2(22, 101)
	rpm_fill.size = Vector2(0, 10)
	hud.add_child(rpm_fill)

	money_lbl = _mk_label(hud, 22, Color(0.6, 1, 0.6), "٠ جنيه")
	money_lbl.position = Vector2(20, 112)

	stop_lbl = _mk_label(hud, 30, Color(1, 0.95, 0.75), "المحطة الجاية: محطة فوه")
	_wide(stop_lbl, 16)
	warn_lbl = _mk_label(hud, 26, Color(1, 0.45, 0.4), "")
	_wide(warn_lbl, 190)
	flash_lbl = _mk_label(hud, 36, Color(0.6, 1, 0.6), "")
	_wide(flash_lbl, 260)
	flash_lbl.visible = false

	# --- عجلة القيادة + أزرار اللمس (لو شاشة لمس) ---
	if DisplayServer.is_touchscreen_available() or OS.has_feature("android") or "--touch" in OS.get_cmdline_user_args():
		wheel_widget = preload("res://scripts/steering_wheel.gd").new()
		wheel_widget.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
		wheel_widget.offset_left = 30
		wheel_widget.offset_top = -190
		wheel_widget.offset_right = 190
		wheel_widget.offset_bottom = -30
		hud.add_child(wheel_widget)

		var viewport := get_viewport().get_visible_rect().size
		gas_btn = _pedal("بنزين",int(viewport.x)-130,int(viewport.y)-135)
		gas_btn.color = Color("#166340")
		brake_btn = _pedal("فرامل",int(viewport.x)-255,int(viewport.y)-135)
		brake_btn.color = Color("#a43631")
		horn_btn = _pedal("بوري",int(viewport.x)-130,int(viewport.y)-262)
		horn_btn.color = Color("#966522")

	# صوت الفلوس
	cash_player = AudioStreamPlayer.new()
	cash_player.stream = load("res://assets/sfx/cash.wav")
	cash_player.volume_db = -4.0
	add_child(cash_player)

	for i in range(3):
		var button:=IconKey.new()
		hud.add_child(button)
		var key:String=["camera","pause","recover"][i]
		button.set_symbol(key,["تغيير الكاميرا","توقف","رجوع للطريق"][i])
		button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		button.size=Vector2(76,74)
		button.position=Vector2(get_viewport().get_visible_rect().size.x-[180,96,264][i],16)
		controls[key]=button
		button.pressed.connect([_camera_mode,_show_pause,_recover][i])
	street_label = _mk_label(hud,21,Color.WHITE,"")
	_wide(street_label,62)
	_drive_controls()
	if city:
		radar = Control.new()
		radar.mouse_filter = Control.MOUSE_FILTER_STOP
		radar.gui_input.connect(_radar_input)
		hud.add_child(radar)
		radar.position = Vector2(20,296)
		radar.draw.connect(_draw_map)
	driving_controls=[clutch,shifter,mode_button,steering_button,gas_btn,brake_btn,hand_button,horn_btn,wheel_widget,left_button,right_button]
	_build_pause_menu()
	controls.merge({"gas":gas_btn,"brake":brake_btn,"hand":hand_button,"horn":horn_btn,"wheel":wheel_widget,"left":left_button,"right":right_button,"gear":shifter,"radar":radar})
	layout=preload("res://scripts/layout_editor.gd").new()
	pause_layer.add_child(layout)
	layout.setup(self,controls)


func _mk_label(parent: Node, fsize: int, color: Color, text_val: String) -> Label:
	var l := Label.new()
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE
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

	var title := _mk_label(pause_layer, 44, Color(1, 0.9, 0.55), "قافلة شوية")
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

	var customize:=Button.new()
	customize.text="ترتيب الأزرار والطارة"
	box.add_child(customize)
	customize.pressed.connect(func(): layout.edit())
	box.custom_minimum_size=Vector2(330,0)
	box.position=(get_viewport().get_visible_rect().size-Vector2(330,260))*.5
	var garage:=Button.new()
	box.add_child(garage)
	garage.text="الجراج والجو"
	garage.pressed.connect(func():
		_hide_pause()
		preload("res://scripts/garage.gd").new().open(pause_layer,_return_garage)
	)
	var settings_btn := Button.new()
	settings_btn.text = "الإعدادات"
	box.add_child(settings_btn)
	settings_btn.pressed.connect(_go_settings)

	var main_btn := Button.new()
	main_btn.text = "القايمة الرئيسية"
	box.add_child(main_btn)
	main_btn.pressed.connect(_go_main)
	for btn in box.get_children():
		IconKey.decorate(btn,["play","layout","garage","settings","home"][btn.get_index()])
		btn.custom_minimum_size.y=60
		btn.add_theme_font_size_override("font_size",23)

	dim.visible = false
	pause_layer.set_meta("dim", dim)
	pause_layer.set_meta("box", box)
	pause_layer.set_meta("title", title)


func _return_garage():
	weather.apply_weather()
	_show_pause()

func _exit_tree():
	if Career.dirty: Career.save()

func _resume() -> void:
	get_tree().paused = false
	_hide_pause()


func _go_settings() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/settings_menu.tscn")


func _go_main() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


func _clear_input():
	glance_touch=-1
	if shifter: shifter.reset()
	if not wheel_widget:
		return
	for widget in [clutch,wheel_widget,gas_btn,brake_btn,left_button,right_button,hand_button,horn_btn]:
		widget.reset()
	bus.touch_clutch=0
	bus.touch_steer = 0
	bus.touch_throttle = 0
	bus.touch_brake = 0
	bus.hand = false

func _notification(what):
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_clear_input()

func _show_pause() -> void:
	_clear_input()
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
		_camera_mode()

	city.stream(bus.position)
	city.navigate(bus.position)
	traffic.advance(dt)
	_update_camera(dt)
	_update_hud()
	if radar:
		radar.queue_redraw()
	_check_stops()


func _update_camera(dt: float) -> void:
	if bus == null:
		return
	var operating:bool=not bus.door_open and mode!=3
	for widget in driving_controls:
		if not widget: continue
		var show_control:bool=operating
		if widget==clutch: show_control=operating and bus.manual_clutch()
		if widget==wheel_widget: show_control=operating and turn_mode!=2
		if widget==left_button or widget==right_button: show_control=operating and turn_mode==2
		if widget==steering_button: show_control=operating and wheel_widget!=null
		widget.visible=show_control
	bus.body.animate(bus,shifter.knob)
	bus.body.driver.visible=mode in [1,2] or bus.door_open
	if bus.door_open:
		bus.body.show()
		cam.global_position=bus.to_global(Vector3(4.4,2.7,3.45))
		cam.look_at(bus.to_global(Vector3(1.45,.95,-.34)))
		return
	if mode==3:
		cam.position=bus.to_global(Vector3(0,1.56 if Settings.vehicle==1 else 1.74,-.58 if Settings.vehicle==1 else -1.1))
		cam.look_at(bus.to_global(Vector3(0,1.12,1.42)))
		return
	if mode==0:
		cam.global_transform=bus.body.parts.Camera_Driver.global_transform
		cam.rotate_object_local(Vector3.RIGHT,-.027*bus.pitch+bus.impact*.027)
		if glance_touch<0:
			glance=move_toward(glance,0,dt*3)
		cam.rotate_object_local(Vector3.UP,glance-.08*bus.steer)
		cam.rotate_object_local(Vector3.FORWARD,bus.lean)
		return
	var off := Vector3(0, 7.5, 14.0) if mode == 2 else Vector3(0, 3.35, 6.95)
	off=off.rotated(Vector3.UP,glance)
	var target: Vector3 = bus.global_position + bus.global_transform.basis * off
	cam.position = cam.position.lerp(target, clampf(dt * 3.5, 0.0, 1.0))
	var look: Vector3 = bus.global_position + Vector3(0, 1.6, 0) - bus.global_transform.basis * Vector3(0, 0, 4*maxf(0,cos(glance)))
	cam.look_at(look, Vector3.UP)


func _update_hud() -> void:
	if bus == null:
		return
	speed_lbl.text = "%d كم في الساعة" % roundi(bus.kmh())
	shifter.sync(bus.slot(),Settings.transmission=="manual")
	gear_lbl.text = "الغيار %s" % bus.gear_label()
	var ratio: float = (bus.rpm - 850.0) / 3350.0
	rpm_fill.size.x = clampf(ratio, 0.0, 1.0) * 216.0
	rpm_fill.color = Color(0.98, 0.85, 0.5).lerp(Color(0.95, 0.3, 0.25), clampf(ratio * 1.3, 0, 1))
	money_lbl.text = "%d ج • الركاب %d من %d" % [roundi(money), passengers, capacity]

	if next_stop_idx < stops.size():
		var dist:float = bus.position.distance_to(stops[0]) if next_stop_idx==0 else city.distance
		var delta_pos: Vector3 = bus.to_local(stops[0] if next_stop_idx==0 else city.target)
		var angle := atan2(delta_pos.x,-delta_pos.z)
		var hint := "قدّام"
		if absf(angle)>2.5:
			hint = "ارجع"
		elif absf(angle)>0.25:
			hint = "يمين" if angle>0 else "شمال"
		if bus.position.distance_to(stops[next_stop_idx]) < 14:
			hint = "قف للركاب" if absf(bus.speed)>.08 else door_button.tooltip_text
		if bus.door_open:
			hint = "ركوب ونزول" if busy else door_button.tooltip_text
		stop_lbl.text = "%s • %d م • %s" % [names[next_stop_idx],roundi(dist),hint]

	street_label.text = city.street
	trip_status.text="وقود %.1f لتر • حالة %d%%"%[Career.fuel[Settings.vehicle],Career.health[Settings.vehicle]]
	if Career.fuel[Settings.vehicle]<=0:
		warn_lbl.text="البنزين خلص • افتح الجراج من توقف"
		warn_lbl.show()
	elif bus.manual_clutch() and bus.clutch_input()>.5:
		warn_lbl.text="الدبرياج مضغوط"
		warn_lbl.show()
	elif bus.offroad:
		warn_lbl.text = "بره الطريق! ارجع يا أسطى"
		warn_lbl.visible = true
	else:
		warn_lbl.visible = false

	# لوحة اللمس → الميكروباص
	if wheel_widget != null:
		wheel_widget.steer = bus.steer
		wheel_widget.queue_redraw()
		bus.touch_steer = wheel_widget.touch_steer if turn_mode!=2 else float(right_button.held)-float(left_button.held)
		bus.hand = hand_button.held
		bus.touch_clutch=minf(1.,clutch.pressure*1.65) if clutch.visible else 0.
	if gas_btn != null:
		bus.touch_throttle = gas_btn.pressure
		bus.touch_brake = brake_btn.pressure
	if horn_btn != null and horn_btn.held and not bus.horn_player.playing:
		bus.horn_player.play()


func _check_stops():
	if busy or ride_done or not bus.door_open or served>=0:
		return
	if bus.position.distance_to(stops[next_stop_idx])>=14:
		return
	served=next_stop_idx
	busy=true
	_door_icon()
	var last := served==stops.size()-1
	weather.rider.say("thanks" if last else "hello" if served==0 else "seat",true)
	var leaving := passengers if last else ceili(passengers*.5)
	var entry:Vector3=[Vector3(.79,.32,.19),Vector3(.64,.18,-.19),Vector3(.59,.22,.61)][Settings.vehicle]
	var door:Vector3=bus.to_global(entry)
	var walkout:Vector3=bus.to_global(Vector3(4.5,.16,1.75))
	var delay := 0.0
	for j in leaving:
		var rider=preload("res://scripts/walker.gd").new()
		add_child(rider)
		rider.setup(j)
		rider.position=door
		rider.previous=door
		rider.hide()
		var exit_walk:Tween=rider.create_tween()
		exit_walk.tween_interval(delay)
		exit_walk.tween_callback(rider.show)
		exit_walk.tween_property(rider,"position",walkout+bus.basis.z*j*.7,2+j*.24)
		exit_walk.tween_callback(rider.queue_free)
		delay+=.35
	passengers-=leaving
	_refresh_seats()
	weather.rider.say("window" if served%4==1 else "sit" if served%4==2 else "thanks",true)
	var fare := leaving*(4 if local else 15)
	money+=Career.collect(fare)
	if not last:
		var count := mini(capacity-passengers,queues[served].size())
		var finish:=0.0
		for j in count:
			var person = queues[served][j]
			var approach:Vector3=bus.to_global(Vector3(1.5,.04,entry.z))
			var duration:float=person.position.distance_to(approach)/1.65
			finish=maxf(finish+.38,delay+duration)
			var walk:Tween=person.create_tween()
			walk.tween_interval(finish-duration)
			walk.tween_property(person,"position",approach,duration)
			walk.tween_property(person,"position",door,.42)
			walk.tween_callback(person.queue_free)
			walk.tween_callback(_take_seat)
		await get_tree().create_timer(finish+.56,false).timeout
		city.leg(parts[served])
	else:
		await get_tree().create_timer(delay+1.8,false).timeout
	cash_player.play()
	if not last: weather.rider.say("go",true)
	busy=false
	_door_icon()
	_flash("الركاب %d • %s" % [passengers,door_button.tooltip_text])

func _take_seat():
	passengers=mini(capacity,passengers+1)
	_refresh_seats()

func _refresh_seats():
	bus.load_ratio=float(passengers)/capacity
	for i in seat_people.size():
		seat_people[i].visible=i<passengers

func _door_icon():
	if busy:
		door_button.set_symbol("waiting","انتظر",true,IconKey.AMBER)
	elif Settings.vehicle==2:
		door_button.set_symbol("play" if bus.door_open else "board","تحرك" if bus.door_open else "ركوب",bus.door_open)
	else:
		door_button.set_symbol("close_door" if bus.door_open else "door","اقفل الباب" if bus.door_open else "افتح الباب",bus.door_open)

func _toggle_door():
	if busy or ride_done:
		return
	if absf(bus.speed)>.08:
		_flash("قف تمامًا قبل فتح الباب")
		return
	var opening:bool=not bus.door_open
	if opening and mode==3: mode=0
	busy=true
	bus.door_open=true
	bus.speed=0
	_clear_input()
	_door_icon()
	var tween:=create_tween()
	tween.tween_method(_slide,door_amount,1.0 if opening else 0.0,.62)
	await tween.finished
	busy=false
	bus.door_open=opening
	_door_icon()
	if opening:
		_check_stops()
	if not opening:
		flash_lbl.hide()
	if not opening and served>=0:
		next_stop_idx+=1
		served=-1
		if next_stop_idx==stops.size():
			_finish_ride()

func _slide(value:float):
	door_amount=value
	bus.body.slide(value)

func _flash(text_val: String) -> void:
	flash_lbl.text = text_val
	flash_lbl.modulate.a = 1.0
	flash_lbl.visible = true
	var tw := create_tween()
	tw.tween_property(flash_lbl, "modulate:a", 0.0, 2.4).from(1.0).set_delay(1.2)


func _finish_ride() -> void:
	ride_done = true
	_flash("كملت الرحلة! بعد الإيجار %d جنيه" % roundi(money))
	await get_tree().create_timer(4.5).timeout
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")

func _camera_mode() -> void:
	if bus.door_open: return
	_clear_input()
	glance_touch = -1
	glance = 0
	mode = (mode+1)%(3 if Settings.vehicle==2 else 4)

func _recover() -> void:
	if ride_done or bus.door_open:
		return
	bus.speed = 0
	city.navigate(bus.position)
	bus.position = city.closest
	bus.look_at(bus.position+city.guide[city.cursor].direction_to(city.guide[city.cursor+1]))
	bus.select_slot("D")

func _build_cabin():
	for i in capacity:
		var rider:Node3D=load("res://assets/person%d.glb"%[4,12,5,13,6,14,15][i%7]).instantiate()
		bus.body.add_child(rider)
		rider.rotation.y=PI
		rider.scale=Vector3.ONE*.77
		var anchor:Node3D=bus.body.parts.get("Seat_P%02d"%(i+1))
		if Settings.vehicle==1 and i==7:
			anchor=bus.body.parts.Seat_P08_Optional_GameOnly
			rider.rotation.y=PI/2
		if anchor:
			rider.global_position=anchor.global_position-Vector3.UP*.57
		else:
			rider.position=Vector3(.41,.19,-1.1) if i==0 else Vector3((i-1)%3*.5-.5,.18,-.39+floori((i-1)/3.0)*.66)
			if i>=10: rider.position=Vector3((i-10)*.38-.57,.18,1.68)
		rider.hide()
		seat_people.append(rider)

func _build_places():
	for item in city.points:
		var p := city.vector(item)
		if city.landmarks.has(item[2]):
			var landmark:=preload("res://scripts/landmark.gd").new()
			add_child(landmark)
			landmark.setup(item[2],city.landmarks[item[2]],city.box_mesh.material)
			continue
		var label := ModelsBuilder.label3d(self,item[2],p+Vector3.UP*7,65,Color.BISQUE,true)
		label.visibility_range_end = 115
		if item[3] in ["school","fuel","hospital","park","crossing","historic","bus_station"]:
			_site(item,p)

func _site(item:Array,p:Vector3):
	var site:=Node3D.new()
	add_child(site)
	# Attach the entrance sign to the pavement closest to the mapped point.
	var best:=INF
	var tile:=Vector2i(floori(p.x/100),floori(p.z/100))
	for x in range(-1,2):
		for z in range(-1,2):
			for road in city.records.get(city.key(tile+Vector2i(x,z)),[]):
				var a:=city.vector(road)
				var b:=Vector3(road[2],0,road[3])
				var near:=Geometry3D.get_closest_point_to_segment(p,a,b)
				var dist:=p.distance_to(near)
				if dist>=best: continue
				best=dist
				var side:=a.direction_to(b).cross(Vector3.UP)
				if side.dot(p-near)<0: side=-side
				site.position=near+side*(road[4]*.5+2.22)
				site.rotation.y=atan2(-side.x,-side.z)
	if best>65:
		site.queue_free()
		return
	var color:Color={"rail":Color("#303e6b"),"fuel":Color("#167c61"),"hospital":Color("#b23831"),"school":Color("#315e88"),"park":Color("#416c23")}.get(item[3],Color("#683e30"))
	for side in [-1,1]:
		ModelsBuilder.box(site,Vector3(.12,3.1,.12),Vector3(1.7*side,1.55,0),Color.SILVER)
	ModelsBuilder.box(site,Vector3(4,.91,.13),Vector3(0,2.76,0),color)
	var signboard:=ModelsBuilder.label3d(site,item[2],Vector3(0,2.76,.08),48,Color.WHITE)
	signboard.pixel_size=minf(.005,5./(maxi(8,len(item[2]))*30))
	signboard.visibility_range_end=58
	if item[3] in ["school","fuel"]:
		ModelsBuilder.box(site,Vector3(5,.23,2.5),Vector3(0,3.35,-.6),color)
		for k in [-1,1]:
			ModelsBuilder.box(site,Vector3(.59,2.4,.51),Vector3(k*1.67,1.2,-.26),Color("#dfc5a5"))
			if item[3]=="fuel":
				ModelsBuilder.box(site,Vector3(.56,1.49,.36),Vector3(k*.91,.75,.22),color)
				ModelsBuilder.box(site,Vector3(.42,.36,.04),Vector3(k*.91,1.15,.42),Color("#263142"))
	elif item[3]=="park":
		for k in range(-3,4):
			ModelsBuilder.box(site,Vector3(.13,1.5,.13),Vector3(k*.43,.75,0),color)
	elif item[3]=="crossing":
		for k in 6:
			ModelsBuilder.box(site,Vector3(.17,.45,.17),Vector3(.9,.28+k*.45,.15),Color.WHITE if k%2 else Color.FIREBRICK)

func blocked(pos:Vector3,yaw:float) -> bool:
	return traffic.blocked(pos,yaw)

func _map_point(p:Vector3) -> Vector2:
	var v := Vector2(p.x-bus.position.x,p.z-bus.position.z)
	return Vector2(104,104)+v.rotated(bus.rotation.y)*.84

func _draw_map():
	radar.size = Vector2(208,208)
	radar.clip_contents = true
	radar.draw_rect(Rect2(0,0,208,208),Color(.035,.085,.12,.89))
	for s in city.nearby:
		radar.draw_line(_map_point(Vector3(s[0],0,s[1])),_map_point(Vector3(s[2],0,s[3])),Color.SLATE_GRAY,s[4]*.6)
	for car in traffic.cars:
		if car.node.visible:
			radar.draw_circle(_map_point(car.node.position),3.3,Color("#ffbd79") if car.kind=="van" else Color("#92b2c7"))
	for i in range(city.cursor,mini(city.cursor+55,city.guide.size()-1)):
		radar.draw_line(_map_point(city.guide[i]),_map_point(city.guide[i+1]),Color.AQUAMARINE,4)
	if next_stop_idx<stops.size():
		radar.draw_circle(_map_point(stops[next_stop_idx]),8,Color.GOLD)
	radar.draw_colored_polygon(PackedVector2Array([Vector2(104,90),Vector2(95,112),Vector2(113,112)]),Color.WHITE)

func _pedal(title:String,x:int,y:int) -> Control:
	var button = preload("res://scripts/touch_button.gd").new()
	hud.add_child(button)
	button.text = title
	button.tooltip_text=title
	button.accessibility_name=title
	button.position = Vector2(x,y)
	button.size = Vector2(110,110)
	button.color = Color("#2b4e66")
	return button

func _drive_controls():
	var screen := get_viewport().get_visible_rect().size
	if wheel_widget:
		left_button = _pedal("شمال",18,int(screen.y)-145)
		right_button = _pedal("يمين",140,int(screen.y)-145)
		left_button.hide()
		right_button.hide()
		clutch=_pedal("دبرياج",int(screen.x)-603,int(screen.y)-195)
		clutch.color=Color("#ad8737")
		controls.clutch=clutch
		hand_button = _pedal("يد",int(screen.x)-255,int(screen.y)-262)
	mode_button=_switch(0,_transmission)
	steering_button=_switch(1,_steering_mode)
	steering_button.visible=wheel_widget!=null
	door_button=_switch(2,_toggle_door)
	_switch(3,_open_atlas).set_symbol("map","خريطة")
	steering_button.set_symbol("wheel","طارة")
	_door_icon()
	shifter=preload("res://scripts/shifter.gd").new()
	hud.add_child(shifter)
	shifter.selected.connect(_select_slot)
	_layout_selector()

func _switch(index:int,callback:Callable)->IconKey:
	var b:=IconKey.new()
	hud.add_child(b)
	b.size=Vector2(76,74)
	b.position=Vector2(get_viewport().get_visible_rect().size.x-96-(index%2)*84,100+int(index/2)*84)
	controls[["gear_mode","steering","door","map"][index]]=b
	b.pressed.connect(callback)
	return b

func _layout_selector():
	var manual:bool=Settings.transmission=="manual"
	mode_button.set_symbol("manual" if manual else "automatic","مانيوال" if manual else "أوتوماتيك")
	shifter.size=Vector2(202 if manual else 135,228)
	shifter.position=get_viewport().get_visible_rect().size-Vector2(275+shifter.size.x,254)
	shifter.sync(bus.slot(),manual)
	if layout:
		layout.defaults.gear=shifter.position
		layout.restore("gear")

func _select_slot(value:String):
	if bus.door_open: return
	if bus.manual_clutch() and value!="N" and bus.clutch_input()<.5:
		_flash("اضغط الدبرياج مع نقل الغيار")
		shifter.reset()
		return
	if not bus.select_slot(value):
		_flash("خفف السرعة قبل تغيير الغيار")
	_layout_selector()

func _transmission():
	if absf(bus.speed)>.08:
		_flash("قف قبل تغيير نوع الفتيس")
		return
	Settings.transmission="manual" if Settings.transmission=="auto" else "auto"
	if bus.selector=="P":
		bus.select_slot("N")
	bus.gear=1
	Settings.save_settings()
	_layout_selector()

func _steering_mode():
	turn_mode=(turn_mode+1)%3
	wheel_widget.visible=turn_mode!=2
	wheel_widget.joystick=turn_mode==1
	_clear_input()
	left_button.visible=turn_mode==2
	right_button.visible=turn_mode==2
	steering_button.set_symbol(["wheel","stick","arrows"][turn_mode],["طارة","عصا","أزرار"][turn_mode])

func _radar_input(e):
	if (e is InputEventMouseButton or e is InputEventScreenTouch) and e.pressed:
		_open_atlas()

func _open_atlas():
	if is_instance_valid(atlas):
		return
	atlas=preload("res://scripts/atlas.gd").new()
	hud.add_child(atlas)
	atlas.open_map(self)

func _input(event: InputEvent):
	if event is InputEventKey and event.pressed and not event.echo:
		if is_instance_valid(atlas):
			if event.keycode in [KEY_M,KEY_ESCAPE]: atlas.action(0)
			return
		if not get_tree().paused:
			if event.keycode==KEY_M: _open_atlas()
			if event.keycode==KEY_O: _toggle_door()
	if event is InputEventKey and event.pressed and not event.echo and not get_tree().paused:
		var idx:=[KEY_Q,KEY_L,KEY_V,KEY_E].find(event.keycode)
		if idx>=0: weather.toggle(idx)
	if mode==3 or get_tree().paused or bus.door_open:
		return
	if event is InputEventScreenTouch:
		if not event.pressed and event.index==glance_touch:
			glance_touch = -1
		elif event.pressed and glance_touch<0:
			var size := get_viewport().get_visible_rect().size
			for widget in controls.values():
				if widget and widget.visible and widget.get_global_rect().has_point(event.position): return
			if Rect2(250,135,size.x-540,size.y-415).has_point(event.position):
				glance_touch = event.index
	elif event is InputEventScreenDrag and event.index==glance_touch:
		glance = clampf(glance + event.relative.x*.005,-1.35,1.35) if mode==0 else wrapf(glance+event.relative.x*.008,-PI,PI)
