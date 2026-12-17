extends Control

signal selected(slot: String)
const GOLD := Color("#ffc968")
const AUTO := {"P":Vector2(73,31),"R":Vector2(73,86),"N":Vector2(73,141),"D":Vector2(73,196)}
const MANUAL := {"1":Vector2(34,45),"2":Vector2(34,181),"3":Vector2(101,45),"4":Vector2(101,181),"5":Vector2(168,45),"R":Vector2(168,181),"N":Vector2(101,113)}
var manual := false
var slot := "D"
var grab := -1
var knob := Vector2(73,196)
var target := knob

func sync(value:String,is_manual:bool):
	if value!=slot or manual!=is_manual:
		slot=value
		manual=is_manual
		reset()

func reset():
	grab=-1
	target=(MANUAL if manual else AUTO)[slot]
	queue_redraw()

func _process(dt:float):
	if knob==target:
		return
	var waypoint:=target
	if manual and absf(target.x-knob.x)>.1:
		waypoint=Vector2(knob.x if absf(knob.y-113)>.1 else target.x,113)
	knob=knob.move_toward(waypoint,dt*(1250 if grab>=0 else 900))
	queue_redraw()

func _gui_input(e:InputEvent):
	if e is InputEventMouse or e is InputEventScreenTouch or e is InputEventScreenDrag:
		if e.device==InputEvent.DEVICE_ID_EMULATION:
			return
		var id:int = 99 if e is InputEventMouse else e.index
		if e is InputEventMouseButton or e is InputEventScreenTouch:
			if e.pressed and grab<0:
				grab=id
			elif not e.pressed and grab==id:
				var positions := MANUAL if manual else AUTO
				var nearest := slot
				var best := INF
				for key in positions:
					var d:float = positions[key].distance_to(e.position if manual else Vector2(73,e.position.y))
					if d<best:
						best=d
						nearest=key
				if best<53:
					selected.emit(nearest)
				reset()
		if grab==id:
			if manual:
				var column:=clampf(roundf((e.position.x-34)/67)*67+34,34,168)
				target=Vector2(column,clampf(e.position.y,45,181))
			else:
				target=Vector2(73,clampf(e.position.y,31,196))
			queue_redraw()

func _draw():
	var plate := StyleBoxFlat.new()
	plate.set_corner_radius_all(22)
	plate.bg_color = Color("#12191efa")
	plate.border_color = Color("#7a858e")
	plate.set_border_width_all(3)
	draw_style_box(plate,Rect2(Vector2.ZERO,Vector2(202 if manual else 135,228)))
	var stops := MANUAL if manual else AUTO
	for width in [16,11]:
		var ink := Color("#46525a") if width==16 else Color("#06080a")
		if manual:
			draw_line(Vector2(34,113),Vector2(168,113),ink,width,true)
			for x in [34,101,168]:
				draw_line(Vector2(x,45),Vector2(x,181),ink,width,true)
		else:
			draw_line(AUTO.P,AUTO.D,ink,width,true)
	for code in stops:
		if manual and code=="N": continue
		var p:Vector2 = stops[code]
		if not manual:
			p.x=22
		draw_string(ThemeDB.fallback_font,p+Vector2(-13,8),code,HORIZONTAL_ALIGNMENT_CENTER,26,22,GOLD if code==slot else Color.WHITE)
	# A fixed pivot and a polished shaft follow the selected gate.
	var pivot:=Vector2(101,113) if manual else Vector2(73,113)
	draw_circle(pivot,14,Color("#050607"))
	draw_line(pivot,knob,Color("#060709"),15,true)
	draw_line(pivot,knob,Color("#818a91"),10,true)
	draw_line(pivot+Vector2(2,0),knob+Vector2(2,0),Color("#e1e9ec"),3,true)
	if manual and slot!="N":
		draw_string(ThemeDB.fallback_font,Vector2(115,120),"N",HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color.WHITE)
	draw_circle(knob+Vector2(3,6),25,Color("#050608"))
	draw_circle(knob,24,Color("#bdc5c8"))
	draw_circle(knob,21,Color("#323e46"))
	draw_arc(knob,17,3.5,5.7,18,Color("#8899a2"),3,true)
	draw_string(ThemeDB.fallback_font,knob+Vector2(-14,9),slot,HORIZONTAL_ALIGNMENT_CENTER,28,23,GOLD)
