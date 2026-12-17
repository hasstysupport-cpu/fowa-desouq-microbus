extends Control
const Symbols:=preload("res://scripts/icon_button.gd")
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


var finger := -1
var pressure := 0.0

func reset():
        held = false
        pressure = 0
        finger = -1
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
        if event is InputEventScreenTouch or event is InputEventMouseButton:
                if not event.pressed:
                        if index==finger:
                                reset()
                        return
                if finger!=-1:
                        return
                finger = index
                held = true
        if finger==index:
                pressure = clampf(1.0-event.position.y/size.y+.18,.12,1)
                queue_redraw()

var depression := 0.0

func _process(dt:float):
        var wanted:=pressure if held else 0.0
        if wanted!=depression:
                depression=move_toward(depression,wanted,dt*8)
                queue_redraw()

func plate(rect:Rect2,radius:int,fill:Color):
        var skin:=StyleBoxFlat.new()
        skin.set_corner_radius_all(radius)
        skin.bg_color=fill
        draw_style_box(skin,rect)

func _draw() -> void:
        var center:=Vector2(55,52+depression*5)
        var ink:=Color("#ffca73") if held else Color("#f1f4f6")
        if text in ["بنزين","فرامل","دبرياج"]:
                var gas:=text=="بنزين"
                var width:=70 if gas else 98
                var height:=101 if gas else 85
                var x:float=(110-width)*.5
                var y:=102-height+depression*7
                var rect:=Rect2(x,y,width,height)
                plate(Rect2(x-2,110-height,width+4,height),12,Color("#090b0edb"))
                plate(rect,12,Color("#777f84"))
                plate(rect.grow(-2),10,Color("#c3ccd1"))
                plate(rect.grow(-6),7,Color("#161c22"))
                var rows:=6 if gas else 4
                for i in rows:
                        var row:=Rect2(x+11,y+11+i*9,width-22,6)
                        plate(row,2,Color("#495055"))
                        draw_line(row.position,row.position+Vector2(row.size.x,0),Color("#788084"),1)
                for side in [x+7,x+width-7]:
                        for pos in [y+7,y+height-7]:
                                draw_circle(Vector2(side,pos),2.4,Color("#23272a"))
                draw_rect(Rect2(x+11,y+height-34,width-22,3),color)
                draw_rect(Rect2(x+11,y+height-34,(width-22)*depression,3),ink)
                var key:String={"بنزين":"gas","فرامل":"brake","دبرياج":"clutch"}[text]
                var tint:Color={"gas":Color("#73eeb4"),"brake":Color("#ff776c"),"clutch":Color("#ffcb71")}[key]
                Symbols.paint(self,key,Vector2(55,y+height-17),28,Color.WHITE if held else tint)
                return
        draw_circle(Vector2(55,57),48,Color("#090c10f7"),true,-1,true)
        draw_circle(center,46,Color("#899399"),true,-1,true)
        draw_circle(center,43,Color("#161c23"),true,-1,true)
        draw_circle(center,38,Color("#10151a") if held else Color("#323c46"),true,-1,true)
        draw_arc(center,39,-2.8,-.34,32,Color("#727d87"),1.7,true)
        if held:
                draw_arc(center,43,0,TAU,48,ink,3,true)
        var key:String={"يد":"parking","بوري":"horn","شمال":"left","يمين":"right"}[text]
        Symbols.paint(self,key,center,49,ink)
