class_name ModelsBuilder
extends Object
## بنّاء موديلات اللعبة بالكود — نفس المقاسات اللي اتعملت في النسخة التجريبية
## الميكروباص: تويوتا هايس بيضاء بشلّة فوق وسلم ورا ولافتة "فوه - دسوق"

static var _mats := {}


static func _mat(color: Color, metallic := 0.05, rough := 0.85) -> StandardMaterial3D:
        var key := color.to_html() + str(metallic) + str(rough)
        if _mats.has(key):
                return _mats[key]
        var m := StandardMaterial3D.new()
        m.albedo_color = color
        m.metallic = metallic
        m.roughness = rough
        _mats[key] = m
        return m


static func box(parent: Node3D, size: Vector3, pos: Vector3, color: Color, rot := Vector3.ZERO) -> MeshInstance3D:
        var mi := MeshInstance3D.new()
        var bm := BoxMesh.new()
        bm.size = size
        mi.mesh = bm
        mi.material_override = _mat(color)
        mi.position = pos
        mi.rotation = rot
        parent.add_child(mi)
        return mi


static func cyl(parent: Node3D, r_top: float, r_bot: float, h: float, pos: Vector3, color: Color, rot := Vector3.ZERO, seg := 14) -> MeshInstance3D:
        var mi := MeshInstance3D.new()
        var cm := CylinderMesh.new()
        cm.top_radius = r_top
        cm.bottom_radius = r_bot
        cm.height = h
        cm.radial_segments = seg
        mi.mesh = cm
        mi.material_override = _mat(color)
        mi.position = pos
        mi.rotation = rot
        parent.add_child(mi)
        return mi


static func sph(parent: Node3D, r: float, pos: Vector3, color: Color, seg := 10) -> MeshInstance3D:
        var mi := MeshInstance3D.new()
        var sm := SphereMesh.new()
        sm.radius = r
        sm.height = r * 2.0
        sm.radial_segments = seg
        sm.rings = seg
        mi.mesh = sm
        mi.material_override = _mat(color)
        mi.position = pos
        parent.add_child(mi)
        return mi


static func cone(parent: Node3D, r: float, h: float, pos: Vector3, color: Color, seg := 12) -> MeshInstance3D:
        return cyl(parent, 0.0, r, h, pos, color, Vector3.ZERO, seg)


## عجلة كاملة: بِفوت (عقدة بتنزل لف الشمال/اليمين) + عجل مطاط + رِنج
static func wheel(parent: Node3D, x: float, z: float, r: float, w: float, rim_color: Color, wheel_name: String) -> Node3D:
        var pivot := Node3D.new()
        pivot.name = wheel_name
        pivot.position = Vector3(x, r, z)
        parent.add_child(pivot)

        var tire := MeshInstance3D.new()
        tire.name = "tire"
        var cm := CylinderMesh.new()
        cm.top_radius = r
        cm.bottom_radius = r
        cm.height = w
        cm.radial_segments = 16
        tire.mesh = cm
        tire.material_override = _mat(Color(0.11, 0.12, 0.13), 0.05, 0.95)
        tire.rotation = Vector3(0, 0, PI / 2.0)
        pivot.add_child(tire)

        var hub := MeshInstance3D.new()
        var hm := CylinderMesh.new()
        hm.top_radius = r * 0.55
        hm.bottom_radius = r * 0.55
        hm.height = w * 0.22
        hm.radial_segments = 12
        hub.mesh = hm
        hub.material_override = _mat(rim_color, 0.5, 0.4)
        hub.position = Vector3(0, w * 0.28, 0)
        tire.add_child(hub)
        return pivot


static func label3d(parent: Node3D, text: String, pos: Vector3, size := 64, color := Color(1, 0.95, 0.75), billboard := false) -> Label3D:
        var l := Label3D.new()
        l.text = text
        l.font_size = size
        l.font = arabic_font()
        l.modulate = color
        l.outline_size = 10
        l.outline_modulate = Color(0, 0, 0, 0.8)
        l.position = pos
        if billboard:
                l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
        parent.add_child(l)
        return l


static func arabic_font() -> FontFile:
        return load("res://fonts/NotoSansArabic-Bold.ttf")


# ==================================================================
#                          الميكروباص 🚐
# ==================================================================
static func build_microbus(parent: Node3D) -> Node3D:
        var root := Node3D.new()
        root.name = "Microbus"
        parent.add_child(root)

        var WHITE := Color("#f2f0ea")
        var DARK := Color("#2a2d31")
        var GLASS_C := Color("#1d2430")

        # --- الجسم ---
        box(root, Vector3(1.9, 1.5, 4.6), Vector3(0, 1.12, 0.1), WHITE)
        box(root, Vector3(1.95, 0.35, 4.7), Vector3(0, 0.62, 0.1), DARK)
        box(root, Vector3(1.9, 0.62, 0.75), Vector3(0, 0.95, -2.45), WHITE)
        box(root, Vector3(1.96, 0.08, 4.5), Vector3(0, 0.92, 0.1), Color("#2f6fb5"))

        # --- الزجاج ---
        box(root, Vector3(1.66, 0.52, 0.06), Vector3(0, 1.38, -2.06), GLASS_C, Vector3(0.09, 0, 0))
        for z in [-0.55, 0.35, 1.25]:
                box(root, Vector3(0.06, 0.5, 0.82), Vector3(-0.95, 1.42, z), GLASS_C)
                box(root, Vector3(0.06, 0.5, 0.82), Vector3(0.95, 1.42, z), GLASS_C)
        box(root, Vector3(1.4, 0.5, 0.06), Vector3(0, 1.42, 2.41), GLASS_C)
        box(root, Vector3(0.7, 0.04, 0.5), Vector3(0, 1.87, 0.9), GLASS_C)

        # --- الصدامات والأضواء ---
        box(root, Vector3(2.0, 0.26, 0.14), Vector3(0, 0.55, -2.86), DARK)
        box(root, Vector3(2.0, 0.26, 0.14), Vector3(0, 0.55, 2.86), DARK)
        box(root, Vector3(0.2, 0.14, 0.06), Vector3(-0.62, 0.98, -2.82), Color("#ffe9b8"))
        box(root, Vector3(0.2, 0.14, 0.06), Vector3(0.62, 0.98, -2.82), Color("#ffe9b8"))
        box(root, Vector3(0.18, 0.12, 0.06), Vector3(-0.62, 0.98, 2.82), Color("#b32020"))
        box(root, Vector3(0.18, 0.12, 0.06), Vector3(0.62, 0.98, 2.82), Color("#b32020"))
        box(root, Vector3(0.5, 0.14, 0.04), Vector3(0, 0.72, -2.88), Color("#f5f5f0"))
        box(root, Vector3(0.5, 0.14, 0.04), Vector3(0, 0.72, 2.88), Color("#f5f5f0"))

        # --- العجلات (الأمامية بتلف مع العجلة) ---
        wheel(root, -0.88, -1.75, 0.36, 0.24, Color("#9aa2ab"), "wheel_FL")
        wheel(root, 0.88, -1.75, 0.36, 0.24, Color("#9aa2ab"), "wheel_FR")
        wheel(root, -0.88, 1.75, 0.36, 0.24, Color("#9aa2ab"), "wheel_RL")
        wheel(root, 0.88, 1.75, 0.36, 0.24, Color("#9aa2ab"), "wheel_RR")

        # --- الشلّة فوق السقف ---
        box(root, Vector3(1.6, 0.04, 3.9), Vector3(0, 1.89, 0.1), Color("#d9d6cd"))
        for z in [-1.6, -0.4, 0.9, 1.9]:
                box(root, Vector3(0.06, 0.16, 0.06), Vector3(-0.55, 1.98, z), Color("#8f949c"))
                box(root, Vector3(0.06, 0.16, 0.06), Vector3(0.55, 1.98, z), Color("#8f949c"))
        box(root, Vector3(0.75, 0.35, 1.1), Vector3(-0.4, 2.18, -0.7), Color("#8b6f47"))
        box(root, Vector3(0.8, 0.12, 1.15), Vector3(-0.4, 2.4, -0.7), Color("#a63d3d"))
        box(root, Vector3(0.82, 0.05, 1.18), Vector3(-0.4, 2.47, -0.7), Color("#e8e3d5"))
        box(root, Vector3(0.6, 0.28, 0.7), Vector3(0.45, 2.12, 0.2), Color("#c9b18a"))
        box(root, Vector3(0.65, 0.5, 0.6), Vector3(0.45, 2.42, 1.35), Color("#d9b26a"))
        box(root, Vector3(1.0, 0.05, 0.05), Vector3(0, 2.32, -0.7), Color("#3c342c"))

        # --- السلم الخلفي ---
        box(root, Vector3(0.05, 1.7, 0.05), Vector3(-0.28, 1.35, 2.42), Color("#8f949c"))
        box(root, Vector3(0.05, 1.7, 0.05), Vector3(0.28, 1.35, 2.42), Color("#8f949c"))
        for y in [0.7, 1.0, 1.3, 1.6, 1.9]:
                box(root, Vector3(0.56, 0.05, 0.05), Vector3(0, y, 2.42), Color("#b8bec6"))

        # --- مرايات + اللافتة ---
        box(root, Vector3(0.22, 0.12, 0.06), Vector3(-1.05, 1.5, -1.95), DARK)
        box(root, Vector3(0.22, 0.12, 0.06), Vector3(1.05, 1.5, -1.95), DARK)
        box(root, Vector3(0.85, 0.22, 0.07), Vector3(0, 1.96, -2.2), Color("#fffdf4"))
        box(root, Vector3(1.5, 0.06, 0.35), Vector3(0, 1.9, 2.6), Color("#d9d6cd"))
        label3d(root, "فوه - دسوق", Vector3(0, 2.35, -1.0), 44, Color(1, 0.88, 0.5))
        return root


# ==================================================================
#                          الجرار 🚜
# ==================================================================
static func build_tractor(parent: Node3D) -> Node3D:
        var root := Node3D.new()
        root.name = "Tractor"
        parent.add_child(root)

        var RED := Color("#b3392e")
        var DARK := Color("#2a2d31")
        var WOOD := Color("#7a5b3a")

        box(root, Vector3(0.95, 0.55, 1.9), Vector3(0, 0.95, -0.55), RED)
        box(root, Vector3(0.85, 0.42, 0.55), Vector3(0, 0.85, -1.7), RED)
        box(root, Vector3(0.7, 0.3, 0.06), Vector3(0, 0.82, -1.98), DARK)
        cyl(root, 0.08, 0.08, 0.12, Vector3(0.3, 1.2, -1.9), Color("#ffe9b8"), Vector3(PI / 2, 0, 0))
        cyl(root, 0.05, 0.05, 1.0, Vector3(-0.35, 1.55, -0.5), DARK)
        box(root, Vector3(0.45, 0.12, 0.45), Vector3(0, 1.1, 0.25), Color("#3b2f2a"))
        box(root, Vector3(0.45, 0.35, 0.1), Vector3(0, 0.95, 0.45), Color("#3b2f2a"))

        for p in [Vector3(-0.45, 1.75, -0.15), Vector3(0.45, 1.75, -0.15), Vector3(-0.45, 1.75, 0.65), Vector3(0.45, 1.75, 0.65)]:
                box(root, Vector3(0.07, 1.15, 0.07), p, RED)
        box(root, Vector3(1.25, 0.1, 1.35), Vector3(0, 2.35, 0.25), Color("#c74a3e"))
        box(root, Vector3(0.03, 0.7, 1.2), Vector3(-0.46, 1.6, 0.25), Color("#d8d4c8"))
        box(root, Vector3(0.03, 0.7, 1.2), Vector3(0.46, 1.6, 0.25), Color("#d8d4c8"))
        cyl(root, 0.16, 0.16, 0.03, Vector3(0, 1.45, -0.1), DARK, Vector3(0.7, 0, 0))
        cyl(root, 0.03, 0.03, 0.35, Vector3(0, 1.28, -0.02), DARK, Vector3(0.7, 0, 0))

        wheel(root, -0.78, 0.55, 0.65, 0.45, Color("#c74a3e"), "wheel_RL")
        wheel(root, 0.78, 0.55, 0.65, 0.45, Color("#c74a3e"), "wheel_RR")
        wheel(root, -0.5, -1.35, 0.33, 0.22, Color("#9aa2ab"), "wheel_FL")
        wheel(root, 0.5, -1.35, 0.33, 0.22, Color("#9aa2ab"), "wheel_FR")
        box(root, Vector3(0.14, 0.08, 1.3), Vector3(-0.95, 0.95, 0.55), RED)
        box(root, Vector3(0.14, 0.08, 1.3), Vector3(0.95, 0.95, 0.55), RED)
        cyl(root, 0.05, 0.05, 0.1, Vector3(0.28, 1.12, -1.55), Color("#e8e3d5"))

        # --- عربة الجرار ---
        cyl(root, 0.05, 0.05, 0.9, Vector3(0, 0.45, 1.75), DARK, Vector3(PI / 2, 0, 0))
        box(root, Vector3(2.2, 0.1, 3.0), Vector3(0, 0.7, 3.1), WOOD)
        box(root, Vector3(0.08, 0.5, 3.0), Vector3(-1.05, 0.95, 3.1), WOOD)
        box(root, Vector3(0.08, 0.5, 3.0), Vector3(1.05, 0.95, 3.1), WOOD)
        box(root, Vector3(2.2, 0.5, 0.08), Vector3(0, 0.95, 4.55), WOOD)
        wheel(root, -1.1, 2.4, 0.4, 0.18, Color("#9aa2ab"), "wheel_TL")
        wheel(root, 1.1, 2.4, 0.4, 0.18, Color("#9aa2ab"), "wheel_TR")
        wheel(root, -1.1, 3.8, 0.4, 0.18, Color("#9aa2ab"), "wheel_TML")
        wheel(root, 1.1, 3.8, 0.4, 0.18, Color("#9aa2ab"), "wheel_TMR")

        # --- الحمولة: برسيم وقش وعلالة ---
        box(root, Vector3(0.85, 0.55, 0.9), Vector3(-0.55, 1.0, 2.5), Color("#5d7a4a"))
        box(root, Vector3(0.7, 0.65, 0.8), Vector3(0.6, 1.05, 2.8), Color("#4c6b3f"))
        cone(root, 0.9, 1.0, Vector3(0.1, 1.2, 3.75), Color("#d9b26a"))
        box(root, Vector3(0.7, 0.5, 0.7), Vector3(-0.6, 1.0, 3.9), Color("#c9b18a"))
        box(root, Vector3(0.6, 0.4, 0.6), Vector3(-0.6, 1.45, 3.9), Color("#b89968"))
        label3d(root, "جرار الفلاح", Vector3(0, 2.6, 0.3), 40, Color(0.9, 0.95, 0.85))
        return root


# ==================================================================
#                          التوك توك 🛺
# ==================================================================
static func build_tuktuk(parent: Node3D) -> Node3D:
        var root := Node3D.new()
        root.name = "Tuktuk"
        parent.add_child(root)

        var YEL := Color("#e8c93a")
        var RED := Color("#c73a3a")
        var GLASS_C := Color("#1d2430")

        box(root, Vector3(1.35, 0.18, 2.1), Vector3(0, 0.28, 0.1), Color("#3a3f45"))
        box(root, Vector3(1.3, 0.75, 2.0), Vector3(0, 0.75, 0.15), YEL)
        box(root, Vector3(1.34, 0.16, 2.02), Vector3(0, 0.72, 0.15), RED)
        box(root, Vector3(1.15, 0.55, 0.35), Vector3(0, 0.62, -1.15), YEL)
        box(root, Vector3(1.0, 0.16, 0.2), Vector3(0, 0.42, -1.35), Color("#3a3f45"))
        box(root, Vector3(0.9, 0.12, 0.4), Vector3(0, 1.0, -1.1), RED)
        box(root, Vector3(0.85, 0.35, 0.06), Vector3(0, 0.85, -1.32), GLASS_C, Vector3(0.15, 0, 0))

        box(root, Vector3(1.4, 0.09, 1.75), Vector3(0, 1.18, 0.35), RED)
        box(root, Vector3(1.4, 0.03, 1.75), Vector3(0, 1.24, 0.35), Color("#f6e27a"))
        for p in [Vector3(-0.62, 0.98, -0.45), Vector3(0.62, 0.98, -0.45), Vector3(-0.62, 0.98, 1.1), Vector3(0.62, 0.98, 1.1)]:
                box(root, Vector3(0.07, 0.42, 0.07), p, Color("#d8d4c8"))

        box(root, Vector3(1.0, 0.12, 0.75), Vector3(0, 0.62, 0.75), Color("#7a5b3a"))
        box(root, Vector3(1.0, 0.45, 0.12), Vector3(0, 0.85, 1.1), Color("#7a5b3a"))
        box(root, Vector3(0.55, 0.1, 0.45), Vector3(0, 0.62, -0.4), Color("#3b2f2a"))
        cyl(root, 0.03, 0.03, 0.5, Vector3(0, 0.85, -0.85), Color("#2a2d31"), Vector3(PI / 2 - 0.25, 0, 0))
        cyl(root, 0.14, 0.14, 0.04, Vector3(0, 0.95, -1.02), Color("#2a2d31"), Vector3(PI / 2 - 0.25, 0, 0))

        box(root, Vector3(0.04, 0.4, 0.85), Vector3(-0.68, 0.82, 0.2), Color("#f6e27a"))
        box(root, Vector3(0.04, 0.4, 0.85), Vector3(0.68, 0.82, 0.2), Color("#f6e27a"))

        wheel(root, 0.0, -1.25, 0.26, 0.16, Color("#9aa2ab"), "wheel_FC")
        wheel(root, -0.62, 0.85, 0.26, 0.18, Color("#c73a3a"), "wheel_RL")
        wheel(root, 0.62, 0.85, 0.26, 0.18, Color("#c73a3a"), "wheel_RR")

        cyl(root, 0.035, 0.035, 0.5, Vector3(-0.55, 0.5, -0.7), Color("#2a2d31"), Vector3(0.3, 0, 0.2))
        box(root, Vector3(0.35, 0.1, 0.03), Vector3(0, 0.5, -1.46), Color("#f5f5f0"))
        cyl(root, 0.06, 0.06, 0.12, Vector3(0, 1.3, 1.25), Color("#f6e27a"))
        box(root, Vector3(0.5, 0.08, 0.08), Vector3(0, 1.02, -1.05), Color("#5d7a4a"))
        label3d(root, "توك توك", Vector3(0, 1.9, 0.0), 40, Color(0.98, 0.9, 0.5))
        return root
