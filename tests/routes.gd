extends SceneTree
func _initialize():
	run.call_deferred()

func touch(index,p,down):
	var e:=InputEventScreenTouch.new()
	e.index=index
	e.position=p
	e.pressed=down
	root.push_input(e,true)

func drag(a,b):
	touch(1,a,true)
	var e:=InputEventScreenDrag.new()
	e.index=1
	e.position=b
	e.relative=b-a
	root.push_input(e,true)
	touch(1,b,false)

func tap(b):
	var p=b.global_position+b.size/2
	touch(0,p,true)
	touch(0,p,false)

func run():
	var settings=root.get_node("Settings")
	settings.transmission="auto"
	Engine.time_scale=8
	for line in 6:
		for v in 3:
			settings.route=line
			settings.vehicle=v
			var s=load("res://scenes/test_drive.tscn").instantiate()
			root.add_child(s)
			await process_frame
			await process_frame
			var b=s.bus
			assert(s.passengers==0 and not b.door_open)
			var p=s.shifter.global_position
			drag(p+Vector2(73,196),p+Vector2(73,31))
			assert(b.selector=="P")
			b.touch_throttle=1
			b._physics_process(.1)
			assert(b.speed==0)
			drag(p+Vector2(73,31),p+Vector2(73,141))
			assert(b.selector=="N")
			tap(s.mode_button)
			assert(s.shifter.manual)
			p=s.shifter.global_position
			drag(p+Vector2(101,113),p+Vector2(34,45))
			assert(b.slot()=="1")
			drag(p+Vector2(34,45),p+Vector2(34,181))
			assert(b.slot()=="2")
			tap(s.mode_button)
			assert(b.slot()=="D")
			b.speed=8
			tap(s.door_button)
			assert(not b.door_open)
			assert(not b.select_slot("R") and not b.select_slot("P"))
			b.speed=0
			s._open_atlas()
			await process_frame
			assert(paused)
			s.atlas.action(3)
			s.atlas.action(0)
			await process_frame
			assert(not paused)
			for stop in s.stops:
				b.position=stop
				s.city.stream(stop)
				tap(s.door_button)
				assert(b.door_open)
				await create_timer(1).timeout
				await process_frame
				b.touch_throttle=1
				b._physics_process(.016)
				assert(b.speed==0)
				while s.busy: await process_frame
				assert(s.passengers<=s.capacity and s.served>=0)
				tap(s.door_button)
				await create_timer(.95).timeout
				assert(not b.door_open)
			assert(s.ride_done and s.passengers==0 and s.money>0)
			print("PASS ",line," ",v)
			s.queue_free()
			await process_frame
	await create_timer(.9).timeout
	Engine.time_scale=1.0
	for frame in 30:
		OS.delay_msec(20)
		await process_frame
	quit()
