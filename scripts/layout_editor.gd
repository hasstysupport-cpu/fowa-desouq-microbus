extends Control

const FILE := "user://driving-layout.cfg"
var items:Dictionary
var saved:=ConfigFile.new()
var defaults:={}
var selected:Control
var offset:=Vector2.ZERO
var pointer:=-1
var toolbar:=HBoxContainer.new()
var readout:=Label.new()
var drive
var before:={}
var hidden_labels:=[]

func setup(scene,controls:Dictionary):
	drive=scene
	items=controls
	process_mode=Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	hide()
	saved.load(FILE)
	for key in items:
		var item:Control=items[key]
		if not item: continue
		defaults[key]=item.position
		restore(key)
	add_child(toolbar)
	for label in ["حفظ","إلغاء","إعادة الضبط","−","+"]:
		var button:=preload("res://scripts/icon_button.gd").new()
		var keys:=["check","cancel","restore","minus","plus"]
		var names:=["حفظ","إلغاء","إعادة الضبط","تصغير","تكبير"]
		var idx:=toolbar.get_child_count()
		button.set_symbol(keys[idx],names[idx],idx==0)
		button.custom_minimum_size=Vector2(68,62)
		toolbar.add_child(button)
		button.pressed.connect(action.bind(label))
	readout.add_theme_font_size_override("font_size",20)
	toolbar.add_child(readout)
	get_viewport().size_changed.connect(resize_layout)

func resize_layout():
	for key in items:
		if items[key]: restore(key)
	if visible: highlight()

func restore(key:String):
	if not saved.has_section(key): return
	var item:Control=items[key]
	item.scale=Vector2.ONE*clampf(saved.get_value(key,"scale",1.),.7,1.8)
	item.position=(size-item.size*item.scale)*saved.get_value(key,"fraction",Vector2.ZERO)

func edit():
	drive._hide_pause()
	show()
	before.clear()
	for label in drive.hud.get_children():
		if label is Label and label.visible:
			hidden_labels.append(label)
			label.hide()
	for key in items:
		var item:Control=items[key]
		if item:
			before[key]=[item.position,item.scale,item.visible]
			if item==drive.clutch:
				item.visible=drive.bus.manual_clutch()
			elif item==drive.wheel_widget:
				item.visible=drive.turn_mode!=2
			elif item==drive.left_button or item==drive.right_button:
				item.visible=drive.turn_mode==2
			elif item!=drive.steering_button or drive.wheel_widget:
				item.show()
	selected=drive.wheel_widget if drive.wheel_widget and drive.turn_mode!=2 else drive.shifter
	highlight()

func highlight():
	var title:=selected.tooltip_text
	if selected==drive.wheel_widget: title="الطارة" if drive.turn_mode==0 else "العصا"
	if selected==drive.radar: title="الخريطة المصغرة"
	if selected==drive.shifter: title="الفتيس"
	readout.text="  %s  •  %d%%  •  اسحب للتحريك"%[title,roundi(selected.scale.x*100)]
	toolbar.position=Vector2((size.x-710)/2,12 if selected.get_global_rect().get_center().y>size.y/2 else size.y-76)
	queue_redraw()

func place(pos:Vector2):
	selected.position=pos.clamp(Vector2.ZERO,(size-selected.size*selected.scale).max(Vector2.ZERO))
	highlight()

func action(label:String):
	if label in ["+","−"]:
		var center:=selected.get_global_rect().get_center()
		selected.scale=Vector2.ONE*clampf(selected.scale.x+(.1 if label=="+" else -.1),.7,1.8)
		place(center-selected.size*selected.scale*.5)
		return
	if label=="إعادة الضبط":
		for key in before:
			items[key].scale=Vector2.ONE
			items[key].position=defaults[key]
		highlight()
		return
	for key in before:
		var item:Control=items[key]
		item.visible=before[key][2]
		if label=="حفظ":
			saved.set_value(key,"scale",item.scale.x)
			saved.set_value(key,"fraction",item.position/(size-item.size*item.scale).max(Vector2.ONE))
		else:
			item.position=before[key][0]
			item.scale=before[key][1]
	if label=="حفظ" and saved.save(FILE)!=OK:
		drive._flash("تعذّر حفظ ترتيب الأزرار")
	for label_node in hidden_labels: label_node.show()
	hidden_labels.clear()
	pointer=-1
	hide()
	drive._resume()

func _gui_input(e:InputEvent):
	if e.device==InputEvent.DEVICE_ID_EMULATION: return
	if not (e is InputEventMouse or e is InputEventScreenTouch or e is InputEventScreenDrag): return
	var id:int=999 if e is InputEventMouse else e.index
	if e is InputEventMouseButton or e is InputEventScreenTouch:
		if e.pressed and pointer<0:
			for key in before:
				var item:Control=items[key]
				if item.visible and item.get_global_rect().has_point(e.position):
					selected=item
					pointer=id
					offset=e.position-item.position
					highlight()
					break
		elif not e.pressed and pointer==id:
			pointer=-1
	elif pointer==id:
		place(e.position-offset)
	accept_event()

func _draw():
	draw_rect(Rect2(Vector2.ZERO,size),Color(0,.04,.07,.28))
	draw_rect(Rect2(toolbar.position-Vector2(7,5),toolbar.size+Vector2(14,10)),Color("#10202cf7"))
	for key in before:
		var item:Control=items[key]
		if item.visible:
			draw_rect(item.get_global_rect(),Color.GOLD if selected==item else Color.AQUAMARINE,false,3)
