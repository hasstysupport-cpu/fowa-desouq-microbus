extends Control
## زر لمس — بيتداس ويفضل متداس (بنزين/فرامل على الموبايل)

signal held_changed(held: bool)

var held := false:
        set(v):
                if held != v:
                        held = v
                        held_changed.emit(v)
                        queue_redraw()

var text := "بنزين"
var color := Color(0.16, 0.45, 0.2)


func _ready() -> void:
        mouse_filter = Control.MOUSE_FILTER_STOP
        custom_minimum_size = Vector2(110, 110)


func _gui_input(event: InputEvent) -> void:
        if event is InputEventScreenTouch or event is InputEventMouseButton:
                if event is InputEventMouseButton:
                        var mb := event as InputEventMouseButton
                        if mb.button_index != MOUSE_BUTTON_LEFT:
                                return
                held = event.is_pressed()


func _draw() -> void:
        var r := minf(size.x, size.y) * 0.5
        var c := Vector2(r, r)
        var bg := color.darkened(0.25) if not held else color
        draw_circle(c, r, Color(bg.r, bg.g, bg.b, 0.92))
        draw_arc(c, r - 4, 0, TAU, 32, Color(1, 1, 1, 0.35), 3.0)
        var font: Font = theme.default_font
        var fsize: int = theme.default_font_size
        var ts: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, fsize, -1)
        draw_string(font, c - ts * 0.5 + Vector2(0, fsize * 0.35), text, HORIZONTAL_ALIGNMENT_CENTER, -1, fsize, Color(1, 1, 1))
