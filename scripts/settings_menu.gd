extends Node
## قايمة الإعدادات — جرافيك (للأجهزة الضعيفة) + تحكم + قيادة + صوت
## مع إعادة ربط المفاتيح

var listening_action := ""   # الأكشن اللي مستني مفتاح جديد


func _ready() -> void:
	print("settings_menu جاهز")
	var layer := CanvasLayer.new()
	add_child(layer)

	var title := _mk_label(layer, 46, Color(1, 0.92, 0.6), "الإعدادات")
	title.anchor_left = 0.0
	title.anchor_right = 1.0
	title.offset_top = 18
	title.offset_bottom = 84
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	var back := Button.new()
	preload("res://scripts/icon_button.gd").decorate(back,"back")
	back.text = "رجوع"
	back.position = Vector2(20, 24)
	layer.add_child(back)
	back.pressed.connect(_go_back)
	_style_btn(back)

	var tabs := TabContainer.new()
	tabs.anchor_left = 0.08
	tabs.anchor_right = 0.92
	tabs.anchor_top = 0.14
	tabs.anchor_bottom = 0.92
	tabs.add_theme_font_size_override("font_size", 22)
	layer.add_child(tabs)

	tabs.add_child(_tab_graphics())
	tabs.add_child(_tab_controls(layer))
	tabs.add_child(_tab_driving())
	tabs.add_child(_tab_audio())


# ====================== تبويب الجرافيك ======================
func _tab_graphics() -> Control:
	var v := VBoxContainer.new()
	v.name = "الجرافيك"
	v.add_theme_constant_override("separation", 16)

	var hint := Label.new()
	hint.text = "للأجهزة الضعيفة اختار \"منخفض\" — بيقلل دقة العرض ويقفل الظلال والإطارات على 30."
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_font_size_override("font_size", 17)
	hint.add_theme_color_override("font_color", Color(1, 0.9, 0.6))
	v.add_child(hint)

	# --- مستوى الجرافيك ---
	var row1 := HBoxContainer.new()
	v.add_child(row1)
	var l1 := Label.new()
	l1.text = "مستوى الجرافيك: "
	l1.add_theme_font_size_override("font_size", 21)
	row1.add_child(l1)
	var preset := OptionButton.new()
	preset.add_item("منخفض (للأجهزة الضعيفة)", 0)
	preset.add_item("متوسط", 1)
	preset.add_item("عالي", 2)
	preset.select(["low", "medium", "high"].find(Settings.gfx_preset) if ["low", "medium", "high"].find(Settings.gfx_preset) >= 0 else 0)
	preset.item_selected.connect(func(idx: int) -> void:
		Settings.set_preset(["low", "medium", "high"][idx])
		Settings.apply_graphics()
		Settings.save_settings())
	row1.add_child(preset)

	# --- دقة العرض ---
	var row2 := HBoxContainer.new()
	v.add_child(row2)
	var l2 := Label.new()
	l2.text = "دقة العرض (0.5 – 1.0): "
	l2.add_theme_font_size_override("font_size", 21)
	row2.add_child(l2)
	var scale_lbl := Label.new()
	scale_lbl.text = "%.2f" % Settings.scale3d
	scale_lbl.add_theme_font_size_override("font_size", 21)
	var scale_slide := HSlider.new()
	scale_slide.min_value = 0.5
	scale_slide.max_value = 1.0
	scale_slide.step = 0.05
	scale_slide.value = Settings.scale3d
	scale_slide.custom_minimum_size = Vector2(260, 20)
	scale_slide.value_changed.connect(func(v: float) -> void:
		Settings.scale3d = v
		scale_lbl.text = "%.2f" % v
		Settings.apply_graphics()
		Settings.save_settings())
	row2.add_child(scale_slide)
	row2.add_child(scale_lbl)

	# --- الظلال ---
	var row3 := HBoxContainer.new()
	v.add_child(row3)
	var l3 := Label.new()
	l3.text = "الظلال: "
	l3.add_theme_font_size_override("font_size", 21)
	row3.add_child(l3)
	var shadows := CheckButton.new()
	shadows.button_pressed = Settings.shadows
	shadows.toggled.connect(func(on: bool) -> void:
		Settings.shadows = on
		Settings.apply_graphics()
		Settings.save_settings())
	row3.add_child(shadows)

	# --- حدود الإطارات ---
	var row4 := HBoxContainer.new()
	v.add_child(row4)
	var l4 := Label.new()
	l4.text = "حد الإطارات (FPS): "
	l4.add_theme_font_size_override("font_size", 21)
	row4.add_child(l4)
	var fps := OptionButton.new()
	fps.add_item("30 (توفير طاقة)", 0)
	fps.add_item("60 (افتراضي)", 1)
	fps.add_item("مفتوح", 2)
	fps.select([30, 60, 0].find(Settings.max_fps) if [30, 60, 0].find(Settings.max_fps) >= 0 else 1)
	fps.item_selected.connect(func(idx: int) -> void:
		Settings.max_fps = [30, 60, 0][idx]
		Settings.apply_graphics()
		Settings.save_settings())
	row4.add_child(fps)

	# --- VSync ---
	var row5 := HBoxContainer.new()
	v.add_child(row5)
	var l5 := Label.new()
	l5.text = "المزامنة العمودية (VSync): "
	l5.add_theme_font_size_override("font_size", 21)
	row5.add_child(l5)
	var vs := CheckButton.new()
	vs.button_pressed = Settings.vsync
	vs.toggled.connect(func(on: bool) -> void:
		Settings.vsync = on
		Settings.apply_graphics()
		Settings.save_settings())
	row5.add_child(vs)

	return v


# ====================== تبويب التحكم ======================
func _tab_controls(layer: CanvasLayer) -> Control:
	var scroll := ScrollContainer.new()
	scroll.name = "التحكم"
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(v)

	var note := Label.new()
	note.text = "عجلة القيادة أو الجويباد بتشتغل أوتوماتيك (محور اللف أنالوج).\nاضغط زر التغيير بعدين المفتاح الجديد."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_size_override("font_size", 17)
	note.add_theme_color_override("font_color", Color(1, 0.9, 0.6))
	v.add_child(note)

	var listen_lbl := _mk_label(v, 19, Color(0.6, 1, 0.6), "")

	for action in InputSetup.DEFAULT_KEYS:
		var row := HBoxContainer.new()
		v.add_child(row)
		var lbl := Label.new()
		lbl.text = "%s:  " % InputSetup.ACTION_LABELS[action]
		lbl.add_theme_font_size_override("font_size", 21)
		row.add_child(lbl)
		var key_name := Label.new()
		key_name.text = InputSetup.get_action_key_name(action)
		key_name.add_theme_font_size_override("font_size", 21)
		key_name.add_theme_color_override("font_color", Color(0.8, 0.9, 1))
		row.add_child(key_name)
		var change := Button.new()
		preload("res://scripts/icon_button.gd").decorate(change,"swap")
		change.text = "تغيير"
		change.pressed.connect(func() -> void:
			listening_action = action
			listen_lbl.text = "اضغط المفتاح الجديد لـ %s (ESC للإلغاء)" % InputSetup.ACTION_LABELS[action]
		)
		row.add_child(change)
		_style_small(change)

	var reset := Button.new()
	preload("res://scripts/icon_button.gd").decorate(reset,"restore")
	reset.text = "إرجاع الأزرار الافتراضية"
	reset.pressed.connect(func() -> void:
		InputSetup.reset_keymap()
		get_tree().reload_current_scene())
	v.add_child(reset)
	_style_btn(reset)

	# حساسية العجلة
	var row_s := HBoxContainer.new()
	v.add_child(row_s)
	var ls := Label.new()
	ls.text = "حساسية العجلة: "
	ls.add_theme_font_size_override("font_size", 21)
	row_s.add_child(ls)
	var sens_lbl := Label.new()
	sens_lbl.text = "%.1f" % Settings.steer_sensitivity
	sens_lbl.add_theme_font_size_override("font_size", 21)
	var sens := HSlider.new()
	sens.min_value = 0.5
	sens.max_value = 2.0
	sens.step = 0.1
	sens.value = Settings.steer_sensitivity
	sens.custom_minimum_size = Vector2(240, 20)
	sens.value_changed.connect(func(v: float) -> void:
		Settings.steer_sensitivity = v
		sens_lbl.text = "%.1f" % v
		Settings.save_settings())
	row_s.add_child(sens)
	row_s.add_child(sens_lbl)

	var row_i := HBoxContainer.new()
	v.add_child(row_i)
	var li := Label.new()
	li.text = "عكس اتجاه العجلة: "
	li.add_theme_font_size_override("font_size", 21)
	row_i.add_child(li)
	var inv := CheckButton.new()
	inv.button_pressed = Settings.invert_steer
	inv.toggled.connect(func(on: bool) -> void:
		Settings.invert_steer = on
		Settings.save_settings())
	row_i.add_child(inv)

	set_meta("listen_lbl", listen_lbl)
	return scroll


# ====================== تبويب القيادة ======================
func _tab_driving() -> Control:
	var v := VBoxContainer.new()
	v.name = "القيادة"
	v.add_theme_constant_override("separation", 18)

	var row1 := HBoxContainer.new()
	v.add_child(row1)
	var l1 := Label.new()
	l1.text = "ناقل الحركة: "
	l1.add_theme_font_size_override("font_size", 22)
	row1.add_child(l1)
	var trans := OptionButton.new()
	trans.add_item("أوتوماتيك (D/R)", 0)
	trans.add_item("مانوال (عَلوبات 1-5)", 1)
	trans.select(0 if Settings.transmission == "auto" else 1)
	trans.item_selected.connect(func(idx: int) -> void:
		Settings.transmission = ["auto", "manual"][idx]
		Settings.save_settings())
	row1.add_child(trans)

	var note := Label.new()
	note.text = """في المانوال: E لعلوبة أعلى و Q لعلوبة تحت.
لو العَلوبة عالية والسرعة قليلة العربية هتمشي تقيل — بالظبط زي الحقيقي"""
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_size_override("font_size", 18)
	note.add_theme_color_override("font_color", Color(0.85, 0.92, 1))
	v.add_child(note)

	var row2 := HBoxContainer.new()
	v.add_child(row2)
	var l2 := Label.new()
	l2.text = "مساعدة الثبات في اللف (مهم للمبتدئين): "
	l2.add_theme_font_size_override("font_size", 22)
	row2.add_child(l2)
	var assist := CheckButton.new()
	assist.button_pressed = Settings.steer_assist
	assist.toggled.connect(func(on: bool) -> void:
		Settings.steer_assist = on
		Settings.save_settings())
	row2.add_child(assist)

	return v


# ====================== تبويب الصوت ======================
func _tab_audio() -> Control:
	var v := VBoxContainer.new()
	v.name = "الصوت"
	v.add_theme_constant_override("separation", 18)

	var row1 := HBoxContainer.new()
	v.add_child(row1)
	var l1 := Label.new()
	l1.text = "الصوت العام: "
	l1.add_theme_font_size_override("font_size", 22)
	row1.add_child(l1)
	var vol_lbl := Label.new()
	vol_lbl.text = "%d%%" % roundi(Settings.master_volume * 100)
	vol_lbl.add_theme_font_size_override("font_size", 22)
	var vol := HSlider.new()
	vol.min_value = 0.0
	vol.max_value = 1.0
	vol.step = 0.05
	vol.value = Settings.master_volume
	vol.custom_minimum_size = Vector2(280, 20)
	vol.value_changed.connect(func(v: float) -> void:
		Settings.master_volume = v
		vol_lbl.text = "%d%%" % roundi(v * 100)
		Settings.apply_audio()
		Settings.save_settings())
	row1.add_child(vol)
	row1.add_child(vol_lbl)

	return v


# ====================== التقاط المفتاح الجديد ======================
func _unhandled_input(event: InputEvent) -> void:
	if listening_action == "":
		return
	if event is InputEventKey and event.is_pressed() and not event.is_echo():
		if (event as InputEventKey).keycode == KEY_ESCAPE:
			listening_action = ""
			if has_meta("listen_lbl"):
				(get_meta("listen_lbl") as Label).text = "تم الإلغاء"
			return
		InputSetup.set_action_key(listening_action, (event as InputEventKey).physical_keycode as Key)
		listening_action = ""
		# تحديث أسماء المفاتيح في التبويب
		await get_tree().process_frame
		get_tree().reload_current_scene()


func _go_back() -> void:
	Settings.save_settings()
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


# ====================== أدوات ======================
func _mk_label(parent: Node, fsize: int, color: Color, text_val: String) -> Label:
	var l := Label.new()
	l.text = text_val
	l.add_theme_font_size_override("font_size", fsize)
	l.add_theme_color_override("font_color", color)
	parent.add_child(l)
	return l


func _style_btn(b: Button) -> void:
	b.add_theme_font_size_override("font_size", 22)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.07, 0.12, 0.19, 0.85)
	normal.set_corner_radius_all(10)
	normal.set_border_width_all(1)
	normal.border_color = Color(1, 0.9, 0.55, 0.35)
	var hover := normal.duplicate()
	hover.bg_color = Color(0.16, 0.24, 0.36, 0.95)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)


func _style_small(b: Button) -> void:
	b.add_theme_font_size_override("font_size", 17)
