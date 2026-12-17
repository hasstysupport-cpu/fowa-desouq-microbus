extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var cfg=root.get_node("Settings")
	var career=root.get_node("Career")
	career.balance=2000
	career.mirror=true
	for v in 3:
		cfg.vehicle=v
		cfg.route=3+v
		var s=load("res://scenes/test_drive.tscn").instantiate()
		root.add_child(s)
		await process_frame
		var mirrors=s.weather.mirrors
		mirrors.update(.1,true)
		assert(mirrors.cameras.size()==3)
		assert(mirrors.cameras[1].global_basis.z.dot(mirrors.cameras[2].global_basis.z)<.9)
		mirrors.update(.1,false)
		for panel in mirrors.surfaces: assert(not panel.visible)
		var voice=s.weather.rider
		for clip in voice.clips.values(): assert(clip.get_length()>.35)
		voice.say("side",true)
		assert(voice.playing)
		var b=s.bus
		b._impact(.5,Vector3.FORWARD)
		assert(career.dents[v]==Vector4.ZERO)
		b._impact(15.,Vector3.FORWARD)
		assert(career.dents[v].x>.5 and career.health[v]<80)
		var changed:=0
		for part in b.body.pristine:
			if part.mesh!=b.body.pristine[part]: changed+=1
		print("vehicle ",v," changed meshes ",changed,"/",b.body.pristine.size())
		assert(changed>0)
		career.save()
		var profile:=ConfigFile.new()
		assert(profile.load(career.PATH)==OK and profile.get_value("profile","dents")[v]==career.dents[v])
		assert(career.pay(2))
		b._physics_process(.016)
		assert(career.dents[v]==Vector4.ZERO and career.health[v]>99)
		for part in b.body.pristine: assert(part.mesh==b.body.pristine[part])
		s.queue_free()
		await process_frame
	print("MIRRORS, VOICE, DAMAGE AND REPAIR PASS")
	for i in 30:
		OS.delay_msec(20)
		await process_frame
	quit()
