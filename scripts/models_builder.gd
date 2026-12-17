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
        hub.position = Vector3(0, -signf(x) * w * 0.49, 0)
        tire.add_child(hub)
        var outward := -signf(x)
        for i in 8:
                var angle := TAU*i/8
                cyl(hub,.022,.022,.005,Vector3(cos(angle)*r*.39,outward*w*.12,sin(angle)*r*.39),Color("#26272a"),Vector3.ZERO,8)
        cyl(hub,r*.21,r*.21,.036,Vector3(0,outward*w*.16,0),Color("#77797d"))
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
        return preload("res://scripts/fleet.gd").new().build(parent,0,true)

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
        return preload("res://scripts/fleet.gd").new().build(parent,2,true)

static func build_suzuki(parent: Node3D) -> Node3D:
        return preload("res://scripts/fleet.gd").new().build(parent,1,true)
