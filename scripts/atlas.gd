extends Control
var drive
var scale_m := 1.0
var center := Vector2.ZERO
var home := Vector2.ZERO
var labels := {}
var sites:={}
var water := []
var overview := 1.0

func open_map(scene):
	drive=scene
	drive._clear_input()
	process_mode=Node.PROCESS_MODE_ALWAYS
	get_tree().paused=true
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var bounds := Rect2(plan(drive.stops[0]),Vector2.ZERO)
	for part in drive.parts:
		for point in part:
			bounds=bounds.expand(Vector2(point[0],point[1]))
	for features in drive.city.surfaces.values():
		for f in features:
			if f[5]==0:
				var point:=Vector2(f[0],f[1])
				var delta:Vector2=Vector2(sin(f[4]),cos(f[4]))*f[3]*.5
				water.append([point-delta,point+delta,f[2]])
	home=bounds.get_center()
	overview=minf((size.x-360)/maxf(1,bounds.size.x),(size.y-165)/maxf(1,bounds.size.y))
	center=home
	scale_m=overview
	for i in 5:
		var b := preload("res://scripts/icon_button.gd").new()
		add_child(b)
		b.size=Vector2(76,72)
		b.position=Vector2(size.x-100,24+i*82)
		b.set_symbol(["back","plus","minus","locate","fit"][i],["رجوع","تكبير","تصغير","مكاني","الخط كله"][i])
		b.pressed.connect(action.bind(i))
	queue_redraw()

func action(i:int):
	match i:
		0:
			get_tree().paused=false
			queue_free()
		1: scale_m=minf(3.0,scale_m*2)
		2: scale_m=maxf(.025,scale_m*.5)
		3:
			center=plan(drive.bus.position)
			scale_m=.65
		4:
			center=home
			scale_m=overview
	queue_redraw()

func _gui_input(e):
	if e is InputEventScreenDrag or (e is InputEventMouseMotion and e.button_mask==MOUSE_BUTTON_MASK_LEFT and e.device!=InputEvent.DEVICE_ID_EMULATION):
		center-=e.relative/scale_m
		queue_redraw()
	if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		action(1 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 2)

func plan(p:Vector3)->Vector2:
	return Vector2(p.x,p.z)

func pixel(p:Vector2)->Vector2:
	return (p-center)*scale_m+(size-Vector2(145,0))*.5

func _draw():
	draw_rect(Rect2(Vector2.ZERO,size),Color("#10252e"))
	for segment in water:
		draw_line(pixel(segment[0]),pixel(segment[1]),Color("#1e5776"),maxf(1,segment[2]*scale_m))
	for key in drive.city.records:
		var coords=key.split(",")
		var at := pixel(Vector2(int(coords[0]),int(coords[1]))*100)
		if not Rect2(Vector2.ZERO,size).grow(145*scale_m).has_point(at):
			continue
		if scale_m>.38:
			for f in drive.city.surfaces.get(key,[]):
				if f[5]<=0: continue
				var c:=pixel(Vector2(f[0],f[1]))
				var half:=Vector2(f[2],f[3])*scale_m*.5
				var poly:=PackedVector2Array()
				for corner in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
					poly.append(c+(corner*half).rotated(-f[4]))
				draw_colored_polygon(poly,Color("#354952"))
		for seg in drive.city.records[key]:
			draw_line(pixel(Vector2(seg[0],seg[1])),pixel(Vector2(seg[2],seg[3])),Color("#557481"),maxf(1,scale_m*seg[4]*.75))
	for part in drive.parts:
		var path := PackedVector2Array()
		for v in part:
			path.append(pixel(Vector2(v[0],v[1])))
		draw_polyline(path,Color("#071f2c"),8,true)
		draw_polyline(path,Color("#44e1c6"),4,true)
	for i in drive.stops.size():
		if i>0 and drive.stops[i]==drive.stops[0]:
			continue
		var p := pixel(plan(drive.stops[i]))
		draw_circle(p,9,Color.GOLD)
		if not labels.has(i):
			labels[i]=Label.new()
			add_child(labels[i])
		var label:Label=labels[i]
		label.text=drive.names[i]
		label.mouse_filter=MOUSE_FILTER_IGNORE
		label.add_theme_font_size_override("font_size",21)
		label.add_theme_constant_override("outline_size",6)
		label.position=Vector2(clampf(p.x-60,5,size.x-380),p.y-50)
		label.visible=Rect2(Vector2.ZERO,size-Vector2(160,0)).has_point(p)
	var used:=[]
	for label in labels.values():
		if label.visible: used.append(label.get_rect().grow(6))
	for label in sites.values(): label.hide()
	if scale_m>=.5:
		for place in drive.city.points:
			if place[3] not in ["rail","fuel","school","historic","hospital","park","place_of_worship","bus_station"]: continue
			var at:=pixel(Vector2(place[0],place[1]))
			if not Rect2(5,30,size.x-180,size.y-52).has_point(at): continue
			var tint:=Color("#ffbc93") if place[3] in ["fuel","rail","hospital"] else Color("#a1c3d8")
			draw_circle(at,3.5,tint)
			var area:=Rect2(at+Vector2(6,-15),Vector2(mini(270,len(place[2])*11+12),31))
			if used.any(func(r): return r.intersects(area)) or area.end.x>size.x-160: continue
			used.append(area)
			if not sites.has(place[2]):
				var lbl:=Label.new()
				lbl.text=place[2]
				lbl.mouse_filter=MOUSE_FILTER_IGNORE
				lbl.add_theme_font_size_override("font_size",17)
				lbl.add_theme_constant_override("outline_size",5)
				lbl.modulate=tint
				add_child(lbl)
				sites[place[2]]=lbl
			sites[place[2]].position=area.position
			sites[place[2]].show()
	var ruler := 1000 if scale_m<.2 else 100 if scale_m<1.8 else 50
	var base := Vector2(24,size.y-32)
	draw_line(base,base+Vector2.RIGHT*ruler*scale_m,Color.WHITE,3)
	draw_string(ThemeDB.fallback_font,base-Vector2(0,8),str(ruler)+" m",HORIZONTAL_ALIGNMENT_LEFT,-1,18)
	var here := pixel(plan(drive.bus.position))
	var ahead:=Vector2.UP.rotated(-drive.bus.rotation.y)
	draw_colored_polygon(PackedVector2Array([here+ahead*24,here+ahead.orthogonal()*10,here-ahead.orthogonal()*10]),Color.WHITE)
	draw_circle(here,11,Color.WHITE)
	draw_circle(here,7,Color.DODGER_BLUE)
