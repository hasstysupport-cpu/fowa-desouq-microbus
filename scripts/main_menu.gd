extends Node
## القايمة الرئيسية — فيها معرض العربيات الدوّار + قايمة كاملة

var showcase: Node3D
var model_holder: Node3D
var model_name_lbl: Label
var about_popup: Control
var current_model := 0
const MODEL_NAMES := ["ميكروباص فوه - دسوق", "سوزوكي سرفيس • ٨ ركاب", "توك توك • ٣ ركاب"]

const MODELS := ["microbus", "suzuki", "tuktuk"]


func _ready() -> void:
        print("main_menu جاهز")
        _build_showcase()
        _build_ui()
        _swap_model(Settings.vehicle)


# ====================== معرض العربيات ======================
func _build_showcase() -> void:
        showcase = Node3D.new()
        add_child(showcase)

        # سماء بسيطة
        var env := Environment.new()
        var sky := Sky.new()
        var psm := PanoramaSkyMaterial.new()
        psm.panorama = preload("res://assets/surfaces/sky.hdr")
        psm.energy_multiplier = .74
        sky.sky_material = psm
        env.background_mode = Environment.BG_SKY
        env.sky = sky
        env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
        env.ambient_light_energy = .52
        var we := WorldEnvironment.new()
        we.environment = env
        showcase.add_child(we)

        var sun := DirectionalLight3D.new()
        sun.rotation_degrees = Vector3(-40, 25, 0)
        sun.light_energy = .92
        sun.shadow_enabled = Settings.shadows
        sun.directional_shadow_max_distance = 16
        showcase.add_child(sun)

        var fill := OmniLight3D.new()
        fill.position = Vector3(-4, 3, 4)
        fill.light_energy = 2.0
        fill.light_color = Color("#ffd9a0")
        showcase.add_child(fill)

        # أرضية المعرض (دائرة تراب)
        var floorm := MeshInstance3D.new()
        var pm := PlaneMesh.new()
        pm.size = Vector2(40, 40)
        floorm.mesh = pm
        var surface := StandardMaterial3D.new()
        surface.albedo_texture = preload("res://assets/surfaces/asphalt_02.jpg")
        surface.uv1_scale = Vector3(8,8,1)
        surface.albedo_color = Color("#898b90")
        floorm.material_override = surface
        for i in range(-6,7):
                ModelsBuilder.box(showcase,Vector3(.1,.01,7),Vector3(i*3.6+1.8,.009,0),Color("#eace8d"))
        for i in range(-7,8):
                var height := 3+(i*i)%8
                ModelsBuilder.box(showcase,Vector3(3.9,height,4),Vector3(4*i,height*.5,-16),Color("#bca58b"))
                for floor_index in range(2,height,3):
                        ModelsBuilder.box(showcase,Vector3(3,.9,.1),Vector3(4*i,floor_index,-14),Color("#263035"))
        showcase.add_child(floorm)

        model_holder = Node3D.new()
        showcase.add_child(model_holder)
        model_holder.rotation.y = 2.91

        var cam := Camera3D.new()
        cam.position = Vector3(4.4, 2.6, 4.9)
        showcase.add_child(cam)
        cam.look_at(Vector3(.48, 1.18, -.43), Vector3.UP)
        cam.make_current()


func _swap_model(idx: int) -> void:
        current_model = idx
        Settings.vehicle = idx
        for child in model_holder.get_children():
                child.queue_free()
        match MODELS[idx % MODELS.size()]:
                "microbus":
                        ModelsBuilder.build_microbus(model_holder)
                "suzuki":
                        ModelsBuilder.build_suzuki(model_holder)
                "tuktuk":
                        ModelsBuilder.build_tuktuk(model_holder)
        model_name_lbl.text = MODEL_NAMES[idx % MODEL_NAMES.size()]


func _process(dt: float) -> void:
        if model_holder != null:
                model_holder.rotation.y += dt * 0.45


# ====================== الواجهة ======================
func _build_ui() -> void:
        var layer := CanvasLayer.new()
        add_child(layer)

        var title := _mk_label(layer, 54, Color(1, 0.92, 0.6), "ميكروباص فوه - دسوق")
        _wide(title, 30)
        var sub := _mk_label(layer, 28, Color(0.92, 0.95, 1), "اختار الخط والعربية • مواقع الركوب والمباني تقريبية")
        _wide(sub, 121)

        model_name_lbl = _mk_label(layer, 30, Color(0.95, 0.85, 0.5), "")
        model_name_lbl.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
        model_name_lbl.offset_bottom = -120
        model_name_lbl.offset_top = -160
        model_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

        # قايمة الأزرار
        var box := VBoxContainer.new()
        box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT, Control.PRESET_MODE_MINSIZE)
        box.offset_left = -315
        box.offset_top = -191
        box.offset_right = -40
        layer.add_child(box)
        box.add_theme_constant_override("separation", 9)

        var ver := _mk_label(layer, 16, Color(1, 1, 1, 0.5), "© OpenStreetMap contributors • openstreetmap.org/copyright")
        ver.add_theme_font_override("font", ThemeDB.fallback_font)
        ver.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
        ver.offset_left = 16
        ver.offset_top = -36

        var line := Button.new()
        box.add_child(line)
        line.custom_minimum_size.y = 56
        _style_btn(line)
        line.text = "الخط • " + Settings.LINES[Settings.route]
        line.pressed.connect(func():
                Settings.route = (Settings.route + 1) % Settings.LINES.size()
                line.text = "الخط • " + Settings.LINES[Settings.route]
        )
        _style_btn(_add_btn(box, "ابدأ الرحلة", _start_ride))
        _style_btn(_add_btn(box, "بدّل العربية", func() -> void: _swap_model((current_model + 1) % MODELS.size())))
        var garage_button:=_add_btn(box, "الجراج والجو", func():
                var garage:=preload("res://scripts/garage.gd").new()
                garage.open(layer,func(): _swap_model(current_model))
        )
        _style_btn(garage_button)
        _style_btn(_add_btn(box, "الإعدادات", _open_settings))
        _style_btn(_add_btn(box, "حول اللعبة", _show_about))
        if not OS.has_feature("web"):
                _style_btn(_add_btn(box, "خروج", func() -> void: get_tree().quit()))

        var symbols:=["map","play","swap","garage","settings","info","quit"]
        for entry in box.get_children():
                preload("res://scripts/icon_button.gd").decorate(entry,symbols[entry.get_index()])
        _build_about(layer)


func _add_btn(parent: Control, text_val: String, cb: Callable) -> Button:
        var b := Button.new()
        b.text = text_val
        b.custom_minimum_size = Vector2(220, 52)
        b.pressed.connect(cb)
        parent.add_child(b)
        return b


func _style_btn(b: Button) -> void:
        b.add_theme_font_size_override("font_size", 24)
        b.add_theme_color_override("font_color", Color(1, 1, 1))
        b.add_theme_color_override("font_hover_color", Color(1, 0.95, 0.7))

        var normal := StyleBoxFlat.new()
        normal.bg_color = Color(0.07, 0.12, 0.19, 0.85)
        normal.set_corner_radius_all(10)
        normal.set_border_width_all(1)
        normal.border_color = Color(1, 0.9, 0.55, 0.35)
        normal.content_margin_left = 18
        normal.content_margin_right = 18
        var hover := normal.duplicate()
        hover.bg_color = Color(0.16, 0.24, 0.36, 0.95)
        var pressed := normal.duplicate()
        pressed.bg_color = Color(1, 0.85, 0.5, 0.9)
        b.add_theme_stylebox_override("normal", normal)
        b.add_theme_stylebox_override("hover", hover)
        b.add_theme_stylebox_override("pressed", pressed)


func _start_ride() -> void:
        get_tree().change_scene_to_file("res://scenes/test_drive.tscn")


func _open_settings() -> void:
        get_tree().change_scene_to_file("res://scenes/settings_menu.tscn")


func _build_about(layer: CanvasLayer) -> void:
        about_popup = Control.new()
        layer.add_child(about_popup)
        about_popup.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        about_popup.visible = false

        var dim := ColorRect.new()
        dim.color = Color(0, 0, 0, 0.7)
        dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        about_popup.add_child(dim)

        var panel := PanelContainer.new()
        var center:=CenterContainer.new()
        about_popup.add_child(center)
        center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        center.add_child(panel)
        var sb := StyleBoxFlat.new()
        sb.bg_color = Color(0.09, 0.15, 0.23, 0.98)
        sb.set_corner_radius_all(14)
        sb.set_border_width_all(1)
        sb.border_color = Color(1, 0.9, 0.55, 0.4)
        sb.content_margin_left = 36
        sb.content_margin_right = 36
        sb.content_margin_top = 26
        sb.content_margin_bottom = 26
        panel.add_theme_stylebox_override("panel", sb)

        var vb := VBoxContainer.new()
        vb.add_theme_constant_override("separation", 10)
        panel.add_child(vb)

        var t := _mk_label(vb, 34, Color(1, 0.9, 0.55), "حول اللعبة")
        t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        var info := Label.new()
        info.text = """فوه ودسوق • إصدار 0.11
اختار من الجراج الوقت والمطر والدبرياج والمرايات.
الأجرة والشراء والتشغيل بفلوس اللعبة فقط.
المباني والمواقف تقريبية."""
        info.add_theme_font_size_override("font_size", 19)
        info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        info.custom_minimum_size = Vector2(560, 0)
        vb.add_child(info)

        var credit:=Label.new()
        credit.add_theme_font_override("font",ThemeDB.fallback_font)
        credit.add_theme_font_size_override("font_size",16)
        credit.text="""© OpenStreetMap contributors • openstreetmap.org/copyright
Godot 4.8 • Noto • Poly Haven • Wikimedia Commons
Car Engine Loop (96kHz, 4s) by qubodup • mixed, resampled to mono
https://opengameart.org/content/car-engine-loop-96khz-4s
CC BY 3.0 • https://creativecommons.org/licenses/by/3.0/"""
        vb.add_child(credit)
        var close := Button.new()
        close.text = "تمام"
        _style_btn(close)
        close.pressed.connect(func() -> void: about_popup.visible = false)
        vb.add_child(close)


func _show_about() -> void:
        about_popup.visible = true


func _mk_label(parent: Node, fsize: int, color: Color, text_val: String) -> Label:
        var l := Label.new()
        l.text = text_val
        l.add_theme_font_size_override("font_size", fsize)
        l.add_theme_color_override("font_color", color)
        l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
        l.add_theme_constant_override("shadow_offset_x", 2)
        l.add_theme_constant_override("shadow_offset_y", 2)
        parent.add_child(l)
        return l


func _wide(l: Label, top: int) -> void:
        l.anchor_left = 0.0
        l.anchor_right = 1.0
        l.offset_left = 0
        l.offset_right = 0
        l.offset_top = top
        l.offset_bottom = top + 70
        l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
