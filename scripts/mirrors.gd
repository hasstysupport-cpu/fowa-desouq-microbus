extends Node

var surfaces: Array[TextureRect]=[]
var cameras: Array[Camera3D]=[]
var views: Array[SubViewport]=[]
var drive
var timer:=0.
var index:=0
var was_live:=false

func setup(scene):
	drive=scene
	var low:=Settings.gfx_preset=="low"
	var screen:=get_viewport().get_visible_rect().size
	for side in [0,-1,1]:
		var view:=SubViewport.new()
		var cam:=Camera3D.new()
		var panel:=TextureRect.new()
		var extent:=Vector2(222,65) if side==0 else Vector2(180,96)
		view.size=Vector2i(extent*(.76 if low else 1.35))
		view.render_target_update_mode=SubViewport.UPDATE_DISABLED
		view.positional_shadow_atlas_size=0
		view.add_child(cam)
		add_child(view)
		cam.fov=43. if side==0 else 53.
		cam.far=60 if low else 92
		panel.texture=view.get_texture()
		panel.flip_h=true
		panel.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
		panel.size=extent
		panel.position=Vector2((screen.x-extent.x)*.5,119) if side==0 else Vector2(20,158) if side<0 else Vector2(screen.x-204,280)
		panel.tooltip_text="المراية الوسطى" if side==0 else "مراية شمال" if side<0 else "مراية يمين"
		drive.hud.add_child(panel)
		drive.controls[["rear_view","left_view","right_view"][views.size()]]=panel
		var border:=StyleBoxFlat.new()
		border.draw_center=false
		border.set_border_width_all(5)
		border.border_color=Color("#18242e")
		border.set_corner_radius_all(6)
		border.shadow_size=4
		border.shadow_color=Color("#00000088")
		panel.draw.connect(func():
			panel.draw_style_box(border,Rect2(Vector2.ZERO,panel.size).grow(4))
			panel.draw_line(Vector2(1,-3),Vector2(panel.size.x-1,-3),Color("#8596a3"),1.5)
		)
		views.append(view)
		cameras.append(cam)
		surfaces.append(panel)

func update(dt:float,cockpit:bool):
	var live:=cockpit and Career.mirror
	for panel in surfaces: panel.visible=live
	if not live:
		was_live=false
		return
	# Each panel keeps the previous image while a different view is rendered.
	timer-=dt
	if not was_live:
		for i in 3: refresh(i)
		was_live=true
	elif timer<=0.:
		refresh(index)
		index=(index+1)%3
		timer=.067 if Settings.gfx_preset=="low" else .025

func refresh(i:int):
	var cam:=cameras[i]
	var side:int=[0,-1,1][i]
	var bus=drive.bus
	var mount:=Vector3(0,1.54,bus.half.y+.1)
	var direction:=Vector3(0,-.09,1)
	if side!=0:
		mount=Vector3(side*(bus.half.x+.24),[1.54,1.38,1.25][Settings.vehicle],-bus.half.y*.64)
		direction=Vector3(side*.48,-.135,1.)
	cam.global_position=bus.to_global(mount)
	cam.look_at(bus.to_global(mount+direction))
	views[i].render_target_update_mode=SubViewport.UPDATE_ONCE
