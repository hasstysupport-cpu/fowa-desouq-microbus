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
	var c=root.get_node("Career")
	var cfg=root.get_node("Settings")
	cfg.vehicle=0
	cfg.transmission="manual"
	cfg.gfx_preset="low"
	c.balance=2000
	c.owned=[false,false,false]
	c.rain=false
	c.sky=0
	c.pedal=false
	c.fuel[0]=50.
	c.health[0]=88.
	var s=load("res://scenes/test_drive.tscn").instantiate()
	root.add_child(s)
	await process_frame
	await process_frame
	assert(s.traffic.cars.size()==16 and s.city.chunks.size()==9)
	tap(s.controls.pause)
	await process_frame
	tap(s.pause_layer.get_meta("box").get_child(2))
	for i in 3: await process_frame
	var garage=s.pause_layer.get_child(-1)
	for b in garage.actions:
		assert(garage.get_global_rect().encloses(b.get_global_rect()))
	for i in [0,1,2,3,3,4,5,7]:
		tap(garage.actions[i])
		await process_frame
	assert(c.balance==2000-1450-60-18 and c.owned[0] and c.health[0]==100)
	assert(c.fuel[0]==55 and c.pedal and c.rain and c.sky==2)
	tap(s.pause_layer.get_meta("box").get_child(0))
	await process_frame
	await process_frame
	assert(not paused and s.weather.beam.visible and s.weather.wipers and s.clutch.visible)
	assert(c.collect(25)==25)
	var b=s.bus
	assert(not b.select_slot("2"))
	b.touch_clutch=1
	for i in 12: b._physics_process(.016)
	assert(b.select_slot("2"))
	b.touch_throttle=1
	for i in 30: b._physics_process(.016)
	assert(b.speed==0)
	b.touch_clutch=0
	for i in 45: b._physics_process(.016)
	assert(b.speed>0 and c.fuel[0]<55)
	c.fuel[0]=0.
	b.speed=0
	b._physics_process(.016)
	assert(b.speed==0 and b.engine.stream_paused)
	c.balance=0
	assert(c.pay(1) and c.fuel[0]>0)
	assert(s.city.bumps.size()>0)
	var hump=s.city.bumps[0]
	b.position=hump[0]+b.basis.z*b.wheelbase*.5
	b._suspension(.016)
	assert(b.bounce>0)
	var profile:=ConfigFile.new()
	assert(profile.load(c.PATH)==OK and profile.get_value("profile","owned")[0])
	print("CAREER, CLUTCH, WEATHER, BUMP, LOW PRESET PASS")
	s.queue_free()
	for i in 30:
		OS.delay_msec(20)
		await process_frame
	quit()
