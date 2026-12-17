extends SceneTree
func _initialize():
	run.call_deferred()

func touch(id,p,down):
	var e:=InputEventScreenTouch.new()
	e.index=id
	e.position=p
	e.pressed=down
	root.push_input(e,true)

func move_touch(id,p):
	var e:=InputEventScreenDrag.new()
	e.index=id
	e.position=p
	root.push_input(e,true)

func run():
	root.get_node("Settings").transmission="auto"
	var s=load("res://scenes/test_drive.tscn").instantiate()
	root.add_child(s)
	await process_frame
	await process_frame
	var pedestrians=[]
	for tile in s.city.chunks.values():
		for item in tile.get_children():
			if item is Node3D and item.get_script()==load("res://scripts/walker.gd"):
				pedestrians.append([item,item.position])
	var drive=s.gas_btn.global_position+Vector2(55,19)
	var wheel=s.wheel_widget.global_position
	touch(0,drive,true)
	touch(1,wheel+Vector2(80,10),true)
	move_touch(1,wheel+Vector2(145,80))
	for i in 60: await physics_frame
	assert(s.bus.speed>1 and s.bus.steer>.4)
	assert(pedestrians.size()>0)
	var walking=0
	for entry in pedestrians:
		if entry[0].position.distance_to(entry[1])>.25:
			walking+=1
	assert(walking>0)
	print("Moving walkers ",walking," of ",pedestrians.size())
	touch(0,drive,false)
	touch(1,wheel+Vector2(145,80),false)
	var brake=s.brake_btn.global_position+Vector2(55,10)
	touch(1,brake,true)
	for i in 60: await physics_frame
	assert(s.bus.speed==0 and not s.bus.reverse)
	touch(1,brake,false)
	await s._toggle_door()
	assert(s.bus.door_open)
	assert(s.bus.body.parts.Door_Sliding_R.position.z<-.7)
	await process_frame
	assert(s.busy)
	while s.busy: await process_frame
	assert(s.passengers==10)
	assert(s.seat_people.filter(func(r):return r.visible).size()==10)
	await s._toggle_door()
	assert(s.next_stop_idx==1 and not s.bus.door_open)
	assert(s.bus.body.parts.Door_Sliding_R.position==s.bus.body.rest.Door_Sliding_R.origin)
	print("CONTROLS AND BOARDING PASS")
	s.queue_free()
	for j in 30:
		OS.delay_msec(20)
		await process_frame
	quit()
