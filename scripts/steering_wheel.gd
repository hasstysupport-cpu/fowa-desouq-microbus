extends Control
## ودجت عجلة القيادة — بتترسم بالرسم المباشر وبتنلف مع التوجيه
## وتشتغل بالسحب بالإصبع على الموبايل

var joystick := false
var steer := 0.0            # القيمة الحالية -1..1 (للعرض)
var touch_steer := 0.0      # قيمة اللمس
var finger := -1
var angle := 0.0
var rotation_input := 0.0

func _ready() -> void:
        custom_minimum_size = Vector2(160,160)
        mouse_filter = Control.MOUSE_FILTER_STOP

func reset() -> void:
        finger = -1
        touch_steer = 0
        rotation_input = 0
        queue_redraw()

func _gui_input(event: InputEvent) -> void:
        if event is InputEventMouseButton or event is InputEventMouseMotion:
                if event.device == InputEvent.DEVICE_ID_EMULATION:
                        return
                if event is InputEventMouseButton and event.button_index!=MOUSE_BUTTON_LEFT:
                        return
        elif not (event is InputEventScreenTouch or event is InputEventScreenDrag):
                return
        var index: int = event.index if event is InputEventScreenTouch or event is InputEventScreenDrag else 100
        var r := minf(size.x,size.y)*.5
        var delta_pos: Vector2 = event.position-Vector2(r,r)
        if event is InputEventScreenTouch or event is InputEventMouseButton:
                if not event.pressed:
                        if finger==index:
                                reset()
                        return
                if finger!=-1:
                        return
                finger=index
                angle=delta_pos.angle()
                rotation_input = 0
        if index!=finger:
                return
        if joystick:
                touch_steer = clampf(delta_pos.x/(r*.7),-1,1)
        elif delta_pos.length()>.24*r:
                var next := delta_pos.angle()
                rotation_input = clampf(rotation_input+angle_difference(angle,next),-2.4,2.4)
                angle = next
                touch_steer = rotation_input/2.4
        queue_redraw()

func _draw() -> void:
        var r := minf(size.x, size.y) * 0.5
        var c := Vector2(r, r)
        if joystick:
                draw_circle(c,r,Color(0.05,0.12,0.2,.8))
                draw_line(Vector2(12,r),Vector2(2*r-12,r),Color.SLATE_GRAY,8)
                draw_circle(c+Vector2(touch_steer*r*.65,0),r*.32,Color.GOLD)
                return
        draw_set_transform(c,steer*2.4)
        for scale in [1.0,.975,.85]:
                draw_arc(Vector2.ZERO,r*scale,0,TAU,80,Color("#929ba2") if scale==1.0 else Color("#12171c") if scale==.975 else Color("#394047"),r*.115,true)
        for i in 48:
                var pos := Vector2.from_angle(i*TAU/48)
                draw_line(pos*r*.831,pos*r*.884,Color("#959393"),1,true)
        for angle in [-1.37,1.37,PI]:
                var axis := Vector2.UP.rotated(angle)
                draw_line(Vector2.ZERO,axis*r*.89,Color("#171a20"),r*.28,true)
                draw_line(axis*r*.37,axis*r*.79,Color("#81878f"),r*.105,true)
        draw_circle(Vector2.ZERO,r*.39,Color("#11161d"),true,-1,true)
        draw_circle(Vector2.ZERO,r*.315,Color("#343a40"),true,-1,true)
        draw_circle(Vector2.ZERO,r*.155,Color("#a2a9ae"),true,-1,true)
        draw_arc(Vector2.ZERO,r*.93,-1.64,-1.5,8,Color("#ffd383"),r*.17,true)
        draw_set_transform_matrix(Transform2D())
