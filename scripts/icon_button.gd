extends Button

const SHEET:=preload("res://assets/driving_icons.svg")
const NAMES:=[
	"camera","pause","recover","automatic","manual","wheel","stick","arrows",
	"door","close_door","map","waiting","board","play","lights","wiper",
	"left","right","gas","brake","clutch","parking","horn","back",
	"plus","minus","locate","fit","settings","garage","layout","home",
	"swap","info","quit","check","cancel","restore","fuel","repair",
	"time","weather","mirror","key"
]
const MINT:=Color("#61ffc0")
const AMBER:=Color("#ffca71")
var glyph:=""
var active:=false
var accent:=MINT
var shell:=StyleBoxFlat.new()

static func region(key:String)->Rect2:
	var index:=NAMES.find(key)
	assert(index>=0,key)
	return Rect2((index%8)*96,(index/8)*96,96,96)

static func paint(canvas:Control,key:String,center:Vector2,diameter:float,tint:Color):
	var extent:=Vector2.ONE*diameter
	canvas.draw_texture_rect_region(SHEET,Rect2(center-extent*.5,extent),region(key),tint)

static func decorate(b:Button,key:String):
	var tile:=AtlasTexture.new()
	tile.atlas=SHEET
	tile.region=region(key)
	b.icon=tile
	b.add_theme_constant_override("icon_max_width",26)
	b.add_theme_constant_override("h_separation",10)
	b.add_theme_color_override("icon_normal_color",AMBER)

func _init():
	flat=true
	focus_mode=Control.FOCUS_NONE
	var empty:=StyleBoxEmpty.new()
	for state in ["normal","pressed","hover","hover_pressed","disabled"]:
		add_theme_stylebox_override(state,empty)
	shell.set_border_width_all(2)
	shell.shadow_color=Color("#020b1288")
	shell.shadow_size=4
	shell.shadow_offset=Vector2(0,3)
	shell.set_corner_radius_all(19)
	button_down.connect(queue_redraw)
	button_up.connect(queue_redraw)

func set_symbol(key:String,title:String,on:=false,highlight:=MINT):
	if key==glyph and title==tooltip_text and on==active and highlight==accent: return
	glyph=key
	tooltip_text=title
	accessibility_name=title
	set_active(on)
	accent=highlight
	queue_redraw()

func set_active(value:bool):
	if active!=value:
		active=value
		queue_redraw()

func _draw():
	if glyph.is_empty(): return
	var pressed_now:=button_pressed
	var ink:=AMBER if pressed_now else accent if active else Color("#f2f6fc")
	var rect:=Rect2(Vector2(2,4 if pressed_now else 1),size-Vector2(4,6))
	shell.bg_color=Color("#101a24f5") if pressed_now else Color("#132330e8")
	shell.border_color=ink if pressed_now or active else Color("#7d92a4be")
	draw_style_box(shell,rect)
	paint(self,glyph,rect.get_center()-Vector2(0,2),minf(40,rect.size.y*.66),ink)
	var led:=rect.get_center()+Vector2.DOWN*(rect.size.y*.385)
	draw_line(led-Vector2(10,0),led+Vector2(10,0),ink if pressed_now or active else Color("#617887"),3,true)
