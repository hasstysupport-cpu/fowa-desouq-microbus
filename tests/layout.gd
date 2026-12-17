extends SceneTree
func _initialize():
	run.call_deferred()
func tap(b):
	var p=b.get_global_rect().get_center()
	for down in [true,false]:
		var evt:=InputEventScreenTouch.new()
		evt.pressed=down
		evt.position=p
		root.push_input(evt,true)

func run():
	var scene=load("res://scenes/test_drive.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	var w=scene.wheel_widget
	var original=w.position
	var e=scene.layout
	tap(scene.controls.pause)
	await process_frame
	assert(paused)
	tap(scene.pause_layer.get_meta("box").get_child(1))
	await process_frame
	assert(e.visible)
	print("EDITOR ",e.size," ",w.position)
	var t:=InputEventScreenTouch.new()
	t.pressed=true
	t.position=w.position+Vector2(60,60)
	root.push_input(t,true)
	var d:=InputEventScreenDrag.new()
	d.position=t.position+Vector2(180,-40)
	root.push_input(d,true)
	t.pressed=false
	t.position=d.position
	root.push_input(t,true)
	tap(e.toolbar.get_child(4))
	print(w.position," ",w.scale)
	assert(w.position.x>original.x+100 and w.scale.x>1.05)
	tap(e.toolbar.get_child(0))
	assert(not paused)
	w.position=original
	e.restore("wheel")
	assert(w.position.x>original.x+100)
	tap(scene.controls.pause)
	await process_frame
	assert(paused)
	tap(scene.pause_layer.get_meta("box").get_child(1))
	await process_frame
	assert(e.visible)
	tap(e.toolbar.get_child(2))
	tap(e.toolbar.get_child(0))
	assert(not paused)
	assert(w.position.is_equal_approx(original) and w.scale==Vector2.ONE)
	print("LAYOUT PASS")
	scene.queue_free()
	for j in 30:
		OS.delay_msec(20)
		await process_frame
	quit()
