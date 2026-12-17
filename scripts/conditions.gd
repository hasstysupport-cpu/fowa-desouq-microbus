extends Control

var drive
var env:Environment
var sun:DirectionalLight3D
var beam:=SpotLight3D.new()
var mirrors:=preload("res://scripts/mirrors.gd").new()
var rider:=preload("res://scripts/passenger_audio.gd").new()
var lamps:=[]
var switches:=[]
var lights:=false
var signal_side:=0
var wipers:=false
var voices:=AudioStreamPlayer.new()
var rain:=AudioStreamPlayer.new()
var ambient:=AudioStreamPlayer.new()
var street:=AudioStreamPlayer.new()
var time:=0.
var elapsed:=0.
var sweep:=0.
var darkness:=0.
var last_sky:=-1
var last_rain:=false
var flash:=false
var turning:=false
var streaks:=PackedVector2Array()
var lit_windows:ShaderMaterial

func setup(scene,world:Environment,light:DirectionalLight3D):
	drive=scene
	env=world
	sun=light
	lit_windows=drive.city.box_mesh.material
	mouse_filter=MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	drive.bus.add_child(beam)
	beam.position=Vector3(0,.86,-drive.bus.half.y-.04)
	beam.rotation.x=-.125
	beam.spot_range=39.
	beam.spot_angle=33
	beam.spot_attenuation=.64
	beam.light_energy=4.
	beam.light_color=Color("#ffedca")
	beam.visible=false
	for name_key in drive.bus.body.parts:
		if not name_key.begins_with("Lamp_"): continue
		var lamp:=MeshInstance3D.new()
		var mesh:=SphereMesh.new()
		mesh.radius=.065 if "Turn" in name_key else .085
		mesh.height=mesh.radius*1.35
		mesh.radial_segments=8
		mesh.rings=4
		var mat:=StandardMaterial3D.new()
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color=Color("#ffac22") if "Turn" in name_key else Color("#ff2420") if "Brake" in name_key else Color("#fff6db")
		mesh.material=mat
		lamp.mesh=mesh
		lamp.visible=false
		drive.bus.body.parts[name_key].add_child(lamp)
		lamps.append([lamp,name_key])
	add_child(mirrors)
	mirrors.setup(drive)
	add_child(rider)
	rider.setup(drive)
	var screen:=get_viewport_rect().size
	for i in 4:
		var b:=preload("res://scripts/icon_button.gd").new()
		drive.hud.add_child(b)
		b.size=Vector2(84,72)
		b.position=Vector2(282+i*94,screen.y-89)
		b.set_symbol(["left","lights","wiper","right"][i],["إشارة شمال","النور","المسّاحة","إشارة يمين"][i])
		b.pressed.connect(toggle.bind(i))
		switches.append(b)
		drive.controls[["indicator_l","headlight","wiper","indicator_r"][i]]=b
	for sound in [voices,rain,ambient,street]:
		add_child(sound)
		sound.volume_db=-70
	voices.stream=preload("res://assets/sfx/voices.ogg")
	rain.stream=preload("res://assets/sfx/rain.ogg")
	street.stream=preload("res://assets/sfx/exhaust.ogg")
	ambient.stream=preload("res://assets/sfx/traffic.ogg")
	ambient.volume_db=-24
	ambient.play()
	voices.play()
	street.play()
	var rng:=RandomNumberGenerator.new()
	rng.seed=821
	for i in 160: streaks.append(Vector2(rng.randf(),rng.randf()))
	apply_weather()

func toggle(i:int):
	if i in [0,3]:
		var side:=-1 if i==0 else 1
		signal_side=0 if signal_side==side else side
		turning=false
	elif i==1: lights=not lights
	else: wipers=not wipers

func apply_weather():
	if last_sky!=Career.sky:
		last_sky=Career.sky
		time=0.
		lights=Career.sky in [1,2]
	if last_rain!=Career.rain:
		last_rain=Career.rain
		wipers=Career.rain
		if Career.rain:
			rain.volume_db=-17
			rain.play()
		else: rain.stop()
	illuminate()

func illuminate():
	var old:=darkness
	darkness=[0.,.47,1.,.5-.5*cos(time*TAU/480.)][Career.sky]
	if Career.sky==3 and (old>.52)!=(darkness>.52): lights=darkness>.52
	var dusk:=1.-absf(1.-darkness*2.)
	var cloud:=.68 if Career.rain else 1.
	env.background_energy_multiplier=lerpf(1.,.13,darkness)*cloud
	env.ambient_light_energy=lerpf(.38,.33,darkness)
	env.fog_light_color=Color("#a9c5ce").lerp(Color("#122238"),darkness).lerp(Color("#e3a683"),dusk*.55)
	env.fog_density=.007 if Career.rain else .0045
	sun.light_color=Color.WHITE.lerp(Color("#c6d7ff"),darkness).lerp(Color("#ffbb76"),dusk)
	sun.light_energy=lerpf(.74,.22,darkness)*cloud
	sun.rotation_degrees.x=-55+38*dusk
	lit_windows.set_shader_parameter("night",darkness)
	lit_windows.set_shader_parameter("wet",1. if Career.rain else 0.)

func _process(dt:float):
	time+=dt
	elapsed+=dt
	var bus=drive.bus
	var cockpit:bool=drive.mode==0 and not bus.door_open
	mirrors.update(dt,cockpit)
	if rider.voice_enabled and not bus.door_open and not drive.busy and drive.passengers<drive.capacity:
		rider.hail_timer-=dt
		if rider.hail_timer<=0. and rider.cooldown<=0.:
			for queue in drive.queues.values():
				for person in queue:
					if is_instance_valid(person) and person.visible and person.position.distance_to(bus.position)<24.:
						person.wave()
						rider.say("hail" if rider.hail_count%3 else "hail2",true)
						rider.hail_count+=1
						rider.hail_timer=17.+fmod(absf(person.position.x),12.)
						break
				if rider.hail_timer>0.: break
	if elapsed>.12:
		elapsed=0.
		if Career.sky==3: illuminate()
		var nearby:=45.
		for car in drive.traffic.cars:
			if car.node.visible: nearby=minf(nearby,bus.position.distance_to(car.node.position))
		street.volume_db=linear_to_db(.001+.12*pow(1.-nearby/45.,2))
		voices.volume_db=-34 if rider.playing else -20 if bus.door_open else -30 if drive.passengers>0 else -27 if drive.next_stop_idx<drive.stops.size() and bus.position.distance_to(drive.stops[drive.next_stop_idx])<16 else -65
	if signal_side*bus.steer>.42: turning=true
	if turning and absf(bus.steer)<.1:
		signal_side=0
		turning=false
	flash=fmod(time,.88)<.44
	beam.visible=lights
	beam.light_energy=4.-2.2*Career.dents[Settings.vehicle].x
	lit_windows.set_shader_parameter("headlamps",lights)
	if lights:
		lit_windows.set_shader_parameter("vehicle",bus.position)
		lit_windows.set_shader_parameter("axis",-bus.basis.z)
	for pair in lamps:
		var key:String=pair[1]
		if "Brake" in key: pair[0].visible=bus.braking>.08 or bus.hand
		elif "Head" in key: pair[0].visible=lights
		elif "Reverse" in key: pair[0].visible=bus.reverse
		else: pair[0].visible=flash and signal_side==(-1 if key.ends_with("L") else 1)
	for i in 4:
		var active:bool=[flash and signal_side<0,lights,wipers,flash and signal_side>0][i]
		switches[i].set_active(active)
	if wipers: sweep=fmod(sweep+dt*4.5,TAU)
	else: sweep=move_toward(sweep,0,dt*6.)
	queue_redraw()

func _draw():
	if not drive: return
	var cockpit:bool=drive.mode==0 and not drive.bus.door_open
	if Career.rain and drive.mode!=3:
		for i in streaks.size():
			var at:=streaks[i]
			var y:=fmod(at.y+time*(.55+.17*(i%6)),1.)
			var drop:=Vector2(fposmod(at.x-y*.06,1.)*size.x,y*size.y)
			if cockpit and (y>.59 or (wipers and y>.18 and at.x>.22 and at.x<.88 and i%5!=0)): continue
			draw_line(drop,drop+Vector2(-1,5+i%9),Color(.73,.86,1,.36),1.5)
	if cockpit and (wipers or sweep>0):
		var angle:=-.09-1.28*(.5-.5*cos(sweep))
		for x in ([.37] if Settings.vehicle==2 else [.33,.6]):
			var base:=size*Vector2(x,.584)
			var arm:=Vector2.RIGHT.rotated(angle)*size.y*.25
			var tip:=base+arm
			var blade:=arm.rotated(-.15)*.55
			draw_line(base,tip,Color("#232a32"),5,true)
			draw_line(tip-blade,tip+blade,Color("#10151b"),7,true)
