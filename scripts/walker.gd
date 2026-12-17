extends Node3D

const OUTFITS:=[1,8,2,9,3,10,11]
var model: Node3D
var stride := 0.0
var origin: Vector3
var goal: Vector3
var crossing:=false
var ready_to_cross:=false
var look_time:=0.
var patrol := false
var pace := 1.25
var previous: Vector3
var pause := 0.0
var speed := 0.0
var gait := 0.0
var joints: Array[Node3D] = []
var wave_time:=0.
var startle_time:=0.

func wave():
	wave_time=1.25

func startle(from:Vector3):
	startle_time=.85
	if patrol:
		rotation.y=atan2(from.x-position.x,from.z-position.z)

func setup(index:int):
	add_to_group("pedestrians")
	model=load("res://assets/person%d.glb"%OUTFITS[index%OUTFITS.size()]).instantiate()
	add_child(model)
	for part in model.find_children("*","MeshInstance3D",true,false):
		part.visibility_range_end=46 if Settings.gfx_preset=="low" else 78
		if Settings.gfx_preset=="low":
			part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pace=1.02+.105*(index%6)
	model.scale=Vector3.ONE*(.91+.025*(index%7))
	stride=fmod(index*2.41,TAU)
	for suffix in ["L","R"]:
		joints.append(model.get_node("Leg"+suffix))
		joints.append(model.get_node("Arm"+suffix))
		joints.append(model.get_node("Leg"+suffix+"/Calf"+suffix))

func pavement(a:Vector3,b:Vector3,fraction:float):
	origin=a
	goal=b
	position=a.lerp(b,fraction)
	previous=position
	patrol=true
	rotation.y=atan2(b.x-a.x,b.z-a.z)
	speed=pace

func _process(dt:float):
	wave_time=maxf(0.,wave_time-dt)
	startle_time=maxf(0.,startle_time-dt)
	if patrol:
		var distance:=position.distance_to(goal)
		if distance<.06:
			var old := goal
			goal=origin
			origin=old
			pause=8.+fmod(absf(origin.x),9.) if crossing else .65+fmod(absf(origin.x),1.1)
			speed=0
		pause=maxf(0,pause-dt)
		if crossing:
			var drive=get_tree().get_first_node_in_group("drive")
			if drive and pause<=0:
				ready_to_cross=true
				var next:=position.move_toward(goal,.52)
				if threatened(next,drive.bus,drive.bus.half,drive.bus.speed):
					pause=.25
				for car in drive.traffic.cars:
					if not car.node.visible or position.distance_squared_to(car.node.position)>625: continue
					if threatened(next,car.node,drive.traffic.BOXES[car.kind],car.speed):
						pause=.24
						break
			if distance<.06: ready_to_cross=false
			if ready_to_cross and position.distance_to(origin)<.24:
				look_time+=dt
			else: look_time=0.
		var target:=position.direction_to(goal)
		if pause<.62:
			rotation.y=rotate_toward(rotation.y,atan2(target.x,target.z),dt*4.9)
		var desired:=0.0 if pause>0 else minf(pace,sqrt(3.6*distance))
		speed=move_toward(speed,desired,dt*2.2)
		if crossing and pause>0: speed=0.
		position=position.move_toward(goal,dt*speed)
	var step := position-previous
	previous=position
	step.y=0
	var travel:=step.length()
	if patrol:
		var camera:=get_viewport().get_camera_3d()
		if camera and camera.position.distance_squared_to(position)>3400: return
	if not patrol and travel>.0001:
		rotation.y=atan2(step.x,step.z)
	gait=move_toward(gait,clampf(travel/maxf(.001,dt),0,1),dt*6)
	stride+=minf(.24,travel)*4.9
	model.position.y=(.03 if crossing else 0.)+.035*absf(sin(stride))*gait
	model.rotation.y=.062*sin(stride)*gait+.65*sin(look_time*4.)
	model.rotation.z=.022*cos(stride)*gait
	for i in 2:
		var phase:=stride+PI*i
		var swing:=gait*sin(phase)
		joints[3*i].rotation.x=-.42*swing
		joints[3*i+1].rotation.x=(-2.38 if i==1 else 0.0) if wave_time>0 else .33*swing
		joints[3*i+2].rotation.x=.57*gait*maxf(0,cos(phase))

# Predict the time to the crossing on both lanes before stepping off the curb.
func threatened(next:Vector3,vehicle:Node3D,half:Vector2,velocity:float)->bool:
	var local:=vehicle.to_local(next)
	if absf(local.x)<half.x+.38 and absf(local.z)<half.y+.45: return true
	if absf(velocity)<.35 or position.distance_to(origin)>.28: return false
	var walk:=vehicle.basis.inverse()*origin.direction_to(goal)
	if absf(walk.x)<.55: return false
	var distance:float=-local.x/walk.x
	if distance<0. or distance>position.distance_to(goal): return false
	var arrival:float=-(local.z+distance*walk.z)/velocity
	return arrival>0 and arrival<2.3 and distance/pace<arrival+1.7
