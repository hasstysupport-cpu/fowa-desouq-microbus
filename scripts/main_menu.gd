extends Node
## القايمة الرئيسية — فيها معرض العربيات الدوّار + قايمة كاملة

var showcase: Node3D
var model_holder: Node3D
var model_name_lbl: Label
var about_popup: Control
var current_model := 0
const MODEL_NAMES := ["ميكروباص فوه ⇄ دسوق", "جرار الفلاح بالعربة", "توك توك بالكارو"]

const MODELS := ["microbus", "tractor", "tuktuk"]


func _ready() -> void:
        print("main_menu جاهز")
        _build_showcase()
        _build_ui()
        _swap_model(0)


# ====================== معرض العربيات ======================
func _build_showcase() -> void:
        showcase = Node3D.new()
        add_child(showcase)

        # سماء بسيطة
        var env := Environment.new()
        var sky := Sky.new()
        var psm := ProceduralSkyMaterial.new()
        psm.sky_top_color = Color("#1c2f4a")
        psm.sky_horizon_color = Color("#e8b06a")
        psm.ground_bottom_color = Color("#3a3226")
        psm.ground_horizon_color = Color("#6b5a3c")
        sky.sky_material = psm
        env.background_mode = Environment.BG_SKY
        env.sky = sky
        env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
        env.ambient_light_energy = 1.0
        var we := WorldEnvironment.new()
        we.environment = env
        showcase.add_child(we)

        var sun := DirectionalLight3D.new()
        sun.rotation_degrees = Vector3(-40, 25, 0)
        sun.light_energy = 1.2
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
        floorm.material_override = ModelsBuilder._mat(Color("#6b5a3c"))
        showcase.add_child(floorm)

        model_holder = Node3D.new()
        showcase.add_child(model_holder)

        var cam := Camera3D.new()
        cam.position = Vector3(6.5, 3.2, 7.0)
        showcase.add_child(cam)
        cam.look_at(Vector3(0, 1.5, 0), Vector3.UP)
        cam.make_current()


func _swap_model(idx: int) -> void:
        current_model = idx
        for child in model_holder.get_children():
                child.queue_free()
        match MODELS[idx % MODELS.size()]:
                "microbus":
                        ModelsBuilder.build_microbus(model_holder)
                "tractor":
                        ModelsBuilder.build_tractor(model_holder)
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

        var title := _mk_label(layer, 64, Color(1, 0.92, 0.6), "ميكروباص فوه ⇄ دسوق")
        _wide(title, 30)
        var sub := _mk_label(layer, 28, Color(0.92, 0.95, 1), "لعبة قيادة الميكروباص المصري — من مدينة المساجد لقبر الضوء")
        _wide(sub, 108)

        model_name_lbl = _mk_label(layer, 30, Color(0.95, 0.85, 0.5), "")
        model_name_lbl.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
        model_name_lbl.offset_bottom = -120
        model_name_lbl.offset_top = -160
        model_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

        # قايمة الأزرار
        var box := VBoxContainer.new()
        box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT, Control.PRESET_MODE_MINSIZE)
        box.offset_left = -260
        box.offset_right = -40
        layer.add_child(box)
        box.add_theme_constant_override("separation", 14)

        var ver := _mk_label(layer, 16, Color(1, 1, 1, 0.5), "نسخة 0.1 — Godot 4.8 + GDScript")
        ver.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
        ver.offset_left = 16
        ver.offset_top = -36

        _style_btn(_add_btn(box, "🚐  ابدأ الرحلة", _start_ride))
        _style_btn(_add_btn(box, "🔄  بدّل العربية", func() -> void: _swap_model((current_model + 1) % MODELS.size())))
        _style_btn(_add_btn(box, "⚙️  الإعدادات", _open_settings))
        _style_btn(_add_btn(box, "ℹ️  حول اللعبة", _show_about))
        if not OS.has_feature("web"):
                _style_btn(_add_btn(box, "🚪  خروج", func() -> void: get_tree().quit()))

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
        about_popup.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        about_popup.visible = false
        layer.add_child(about_popup)

        var dim := ColorRect.new()
        dim.color = Color(0, 0, 0, 0.7)
        dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        about_popup.add_child(dim)

        var panel := PanelContainer.new()
        panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
        about_popup.add_child(panel)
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
        info.text = """لعبة ميكروباص مصري من مدينة فوه لمدينة دسوق (محافظة كفر الشيخ).

النسخة 0.1 — أساس اللعبة:
• قايمة كاملة + إعدادات جرافيك للأجهزة الضعيفة
• ناقل حركة: أوتوماتيك أو مانوال
• عجلة قيادة (جويباد/عجلة حقيقية أو لمس)
• رحلة تجريبية بالمحطات والركاب والفلوس

التقنيات: Godot 4.8 + GDScript
الموديلات بتتعمل بالكود حاليًا، و لاحقًا من Blender.

الخريطة والمعالم لاحقًا من بيانات OpenStreetMap الحقيقية.
شكر خاص: Google Noto Fonts."""
        info.add_theme_font_size_override("font_size", 19)
        info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        info.custom_minimum_size = Vector2(560, 0)
        vb.add_child(info)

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
