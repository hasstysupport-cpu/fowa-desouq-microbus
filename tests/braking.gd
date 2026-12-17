extends SceneTree
func _initialize():
	run.call_deferred()
func run():
	var config=root.get_node("Settings")
	config.transmission="auto"
	for i in 3:
		config.vehicle=i
		var game=load("res://scenes/test_drive.tscn").instantiate()
		root.add_child(game)
		var bus=game.bus
		var t=game.traffic
		var car=t.cars[0]
		for other in t.cars: other.node.hide()
		car.node.show()
		var start=bus.position
		car.node.transform=bus.transform
		car.node.position=bus.to_global(Vector3(0,0,-bus.half.y-2.39-.12))
		bus.speed=10
		bus._process_movement(1./60)
		assert(bus.speed==0 and bus.position==start and bus.impact>0)
		assert(bus.select_slot("R"))
		bus.touch_throttle=1
		for j in 30:bus._physics_process(1./60)
		assert(bus.speed<0 and bus.position!=start)
		car.node.hide()
		bus.position=start
		bus.speed=0
		bus.select_slot("D")
		bus.throttle=0
		for j in 60:bus._physics_process(1./60)
		var empty=bus.speed
		bus.position=start
		bus.load_ratio=1
		bus.speed=0
		bus.throttle=0
		bus.shift_time=.32
		for j in 60:bus._physics_process(1./60)
		print("empty ",empty," full ",bus.speed)
		assert(bus.speed>0 and bus.speed<empty)
		bus.touch_brake=1
		for j in 60:bus._physics_process(1./60)
		assert(bus.speed==0)
		var pedestrian=load("res://scripts/walker.gd").new()
		game.add_child(pedestrian)
		pedestrian.setup(1)
		pedestrian.position=bus.to_global(Vector3(0,0,-bus.half.y-.3))
		assert(t.blocked(bus.to_global(Vector3(0,0,-.34)),bus.rotation.y))
		assert(not t.blocked(bus.to_global(Vector3(0,0,.34)),bus.rotation.y))
		print("CONTACT AND BRAKING PASS ",i)
		game.queue_free()
		await process_frame
	for j in 30:
		OS.delay_msec(20)
		await process_frame
	quit()
