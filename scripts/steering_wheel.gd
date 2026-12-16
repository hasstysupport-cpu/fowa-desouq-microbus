extends Control
## ودجت عجلة القيادة — بتترسم بالرسم المباشر وبتنلف مع التوجيه
## وتشتغل بالسحب بالإصبع على الموبايل

var steer := 0.0            # القيمة الحالية -1..1 (للعرض)
var touch_steer := 0.0      # قيمة اللمس
var _dragging := false


func _ready() -> void:
        custom_minimum_size = Vector2(160, 160)
        mouse_filter = Control.MOUSE_FILTER_STOP


func _gui_input(event: InputEvent) -> void:
        if event is InputEventScreenTouch or event is InputEventMouseButton:
                var touch := event as InputEventScreenTouch
                if event is InputEventMouseButton:
                        var mb := event as InputEventMouseButton
                        if mb.button_index != MOUSE_BUTTON_LEFT:
                                return
                if event.is_pressed():
                        _dragging = true
                        _update_touch(event.position)
                else:
                        _dragging = false
                        touch_steer = 0.0
                        queue_redraw()
        elif event is InputEventScreenDrag or (_dragging and event is InputEventMouseMotion):
                if event is InputEventMouseMotion and not _dragging:
                        return
                _update_touch(event.position)


func _update_touch(local_pos: Vector2) -> void:
        var r := minf(size.x, size.y) * 0.5
        var dx := (local_pos.x - r) / r
        touch_steer = clampf(dx, -1.0, 1.0)
        queue_redraw()


func _draw() -> void:
        var r := minf(size.x, size.y) * 0.5
        var c := Vector2(r, r)
        var ang := steer * 2.4   # بصري: تقريبا 140 درجة

        # حلقة العجلة الخارجية
        draw_circle(c, r, Color(0.08, 0.11, 0.16, 0.88))
        draw_arc(c, r - 6, 0, TAU, 40, Color(0.98, 0.85, 0.5), 7.0)

        var xf := Transform2D(ang, c)
        draw_set_transform_matrix(xf)

        # صُلبان العجلة (3 أذرع)
        draw_line(Vector2(0, 0), Vector2(0, -r * 0.78), Color(0.9, 0.92, 0.95), 10.0)
        draw_line(Vector2(0, 0), Vector2(r * 0.68 * cos(2.1), r * 0.68 * sin(2.1)), Color(0.9, 0.92, 0.95), 10.0)
        draw_line(Vector2(0, 0), Vector2(-r * 0.68 * cos(2.1), r * 0.68 * sin(2.1)), Color(0.9, 0.92, 0.95), 10.0)
        draw_circle(Vector2(0, 0), r * 0.22, Color(0.15, 0.2, 0.26))
        draw_circle(Vector2(0, -r * 0.55), r * 0.09, Color(0.12, 0.15, 0.2))

        draw_set_transform_matrix(Transform2D())

        # مؤشر قيمة اللمس
        var marker := c + Vector2(touch_steer * r * 0.5, -r * 0.2)
        draw_circle(marker, 6.0, Color(0.98, 0.3, 0.3, 0.9))
