extends SceneTree

func _initialize():
	run.call_deferred()

func touch(b,id,down):
	var evt:=InputEventScreenTouch.new()
	evt.index=id
	evt.pressed=down
	evt.position=b.get_global_rect().get_center()
	root.push_input(evt,true)

func tap(b,id:=0):
	touch(b,id,true)
	touch(b,id,false)

func run():
	var cfg=root.get_node("Settings")
	cfg.transmission="auto"
	var scene=load("res://scenes/test_drive.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	await process_frame
	var buttons=scene.controls
	for key in buttons:
		var widget=buttons[key]
		if widget is Button:
			assert(widget.text=="" and widget.glyph!="" and widget.accessibility_name!="")
			assert(root.get_visible_rect().encloses(widget.get_global_rect()))
	for key in ["steering","gear_mode","camera"]:
		var b=buttons[key]
		var old=b.glyph
		tap(b)
		await process_frame
		if key=="camera": assert(scene.mode==1)
		else: assert(old!=b.glyph)
	tap(buttons.map)
	await process_frame
	assert(paused)
	tap(scene.atlas.get_child(0))
	await process_frame
	assert(not paused)
	tap(buttons.door)
	assert(buttons.door.glyph=="waiting")
	while scene.busy: await process_frame
	assert(buttons.door.glyph=="close_door")
	tap(buttons.door)
	while scene.busy: await process_frame
	assert(buttons.door.glyph=="door")
	await process_frame
	touch(buttons.gas,0,true)
	await process_frame
	assert(buttons.gas.held)
	tap(buttons.indicator_l,1)
	assert(scene.weather.signal_side==-1)
	tap(buttons.headlight,1)
	tap(buttons.wiper,1)
	await process_frame
	await process_frame
	assert(buttons.gas.held and buttons.headlight.active and buttons.wiper.active)
	touch(buttons.gas,0,false)
	print("ICON STATES AND MULTITOUCH PASS")
	scene.queue_free()
	for j in 30:
		OS.delay_msec(20)
		await process_frame
	quit()
