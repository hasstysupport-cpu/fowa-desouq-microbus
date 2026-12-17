extends Node3D

const SEDANS := [preload("res://assets/sedan_943732.glb"),preload("res://assets/sedan_536976.glb"),preload("res://assets/sedan_c8b99a.glb")]
const FLEET := ["van","tuk","saloon","van","suzuki","van","saloon","tuk","van","saloon","van","tuk"]
const LANE := 1.78
var junctions := {}
var cars := []
var rng := RandomNumberGenerator.new()
var city
var player:Node3D
var reservations:={}
var clock:=0.
var contact_kind:=""
var contact_velocity:=Vector3.ZERO
var contact_point:=Vector3.ZERO
var contact_mass:=0.
const MASS:={"tuk":390.,"saloon":1250.,"suzuki":1030.,"van":2200.}

func setup(map,driver:Node3D):
	city=map
	player=driver
	rng.seed=678+Settings.route
	for roads in city.records.values():
		for s in roads:
			var a:=Vector3(s[0],0,s[1])
			var b:=Vector3(s[2],0,s[3])
			if a==b: continue
			if not junctions.has(a): junctions[a]=[]
			if not junctions.has(b): junctions[b]=[]
			junctions[a].append(b)
			junctions[b].append(a)
	var count:=16 if Settings.gfx_preset=="low" else 24
	var sedan_index:=0
	for i in count:
		var kind:String=FLEET[i%FLEET.size()]
		var vehicle:Node3D
		match kind:
			"van": vehicle=ModelsBuilder.build_microbus(self)
			"tuk": vehicle=ModelsBuilder.build_tuktuk(self)
			"suzuki": vehicle=ModelsBuilder.build_suzuki(self)
			"saloon":
				vehicle=SEDANS[sedan_index%SEDANS.size()].instantiate()
				sedan_index+=1
				add_child(vehicle)
				for x in [-.79,.79]:
					for z in [-1.29,1.29]:
						ModelsBuilder.wheel(vehicle,x,z,.312,.218,Color.SILVER,"wheel")
		var wheels: Array=[]
		for part in vehicle.get_children():
			if part.has_node("tire"): wheels.append(part.get_node("tire"))
			if part is Label3D: part.hide()
		vehicle.hide()
		var cruise:=rng.randf_range(5.2,7.0) if kind=="tuk" else rng.randf_range(7.5,10.6)
		var car:={"node":vehicle,"kind":kind,"wheels":wheels,"cruise":cruise,"speed":cruise,"retry":0.0}
		car.lamps=[]
		if kind!="saloon":
			for key in vehicle.parts:
				if key.begins_with("Lamp_") and "Reverse" not in key:
					var color:=Color("#ff421d") if "Brake" in key else Color("#ffae21") if "Turn" in key else Color("#ffedbd")
					var light:=ModelsBuilder.sph(vehicle.parts[key],.079,Vector3.ZERO,color,8)
					var skin:=StandardMaterial3D.new()
					skin.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
					skin.albedo_color=color
					light.material_override=skin
					light.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					light.visibility_range_end=55
					light.hide()
					car.lamps.append([key,light])
		cars.append(car)
		spawn(car,i,true)

func spawn(car:Dictionary,index:int,initial:bool):
	var vehicle:Node3D=car.node
	vehicle.hide()
	car.retry=.75
	if city.nearby.is_empty(): return
	for attempt in 40:
		var s=city.nearby[rng.randi_range(0,city.nearby.size()-1)]
		var a:=Vector3(s[0],0,s[1])
		var b:=Vector3(s[2],0,s[3])
		if a.distance_to(b)<9: continue
		if initial and index<6 and attempt<18:
			# Populate the player's street first, then the adjoining roads.
			var aim:Vector3=player.position-player.basis.z*(18+index*12)
			var best:=INF
			for road in city.nearby:
				var u:=Vector3(road[0],0,road[1])
				var v:=Vector3(road[2],0,road[3])
				var error:=aim.distance_squared_to((u+v)*.5)
				if error<best and u.distance_to(v)>10:
					best=error
					a=u
					b=v
			if (a.direction_to(b).dot(-player.basis.z)<0)!=(index%2==1):
				var temp:=a
				a=b
				b=temp
		elif rng.randf()<.5:
			var temp:=a
			a=b
			b=temp
		var dir:=a.direction_to(b)
		var p:=a.lerp(b,rng.randf_range(.22,.78))+dir.cross(Vector3.UP)*LANE
		var distance:=player.position.distance_to(p)
		if distance<13 or distance>169: continue
		if not initial and distance<110 and player.to_local(p).z<10: continue
		if not initial and distance<54: continue
		var free:=true
		for other in cars:
			if other.node.visible and other.node.position.distance_squared_to(p)<100:
				free=false
				break
		if not free: continue
		car.from=a
		car.to=b
		car.next=next_road(a,b)
		car.speed=car.cruise*.75
		plan_bend(car,p)
		vehicle.position=p
		vehicle.look_at(p+dir)
		vehicle.show()
		return

func next_road(a:Vector3,b:Vector3)->Vector3:
	var choice:=a
	var score:=-INF
	for point in junctions[b]:
		if point==a: continue
		var value:=a.direction_to(b).dot(b.direction_to(point))+rng.randf_range(0,1.55)
		if value>score:
			score=value
			choice=point
	return choice

# The three control points stay inside the road width, including U-turns.
func plan_bend(car:Dictionary,origin:Vector3):
	var forward:Vector3=car.from.direction_to(car.to)
	var outgoing:Vector3=car.to.direction_to(car.next)
	var incoming_lane:=forward.cross(Vector3.UP)*LANE
	var next_lane:=outgoing.cross(Vector3.UP)*LANE
	var entry:Vector3=car.to+incoming_lane-forward*minf(3.2,car.from.distance_to(car.to)*.4)
	if (entry-origin).dot(forward)<0:
		entry=origin
	var exit_pos:Vector3=car.to+next_lane+outgoing*minf(3.2,car.to.distance_to(car.next)*.4)
	var control:Vector3=car.to+(incoming_lane+next_lane)*.5
	if forward.dot(outgoing)<-.8:
		control=car.to+forward*2.1
	car.origin=origin
	car.entry=entry
	car.middle=control
	car.exit_pos=exit_pos
	car.straight=origin.distance_to(entry)
	car.arc=maxf(.15,entry.distance_to(control)+control.distance_to(exit_pos))
	car.progress=0.0
	car.corner=forward.dot(outgoing)<.84
	car.turn=signf(forward.cross(outgoing).y) if car.corner else 0.
	car.wait=0.

# Reserve an intersection until the first vehicle clears its exit.
func priority(dt:float):
	clock+=dt
	for point in reservations.keys():
		var ticket:Dictionary=reservations[point]
		var owner:Dictionary=cars[ticket.index]
		if not owner.node.visible or (owner.to!=point and owner.node.position.distance_to(point)>5.2) or clock>ticket.expiry:
			reservations.erase(point)
	var requests:={}
	for i in cars.size():
		var car:Dictionary=cars[i]
		if not car.node.visible or junctions[car.to].size()<3: continue
		var gap:float=car.straight-car.progress
		if gap>16.: continue
		var score:float=gap/maxf(2.,car.speed)-car.wait*.4
		if not requests.has(car.to) or score<requests[car.to].score:
			requests[car.to]={"score":score,"index":i,"expiry":clock+6.}
	for point in requests:
		if not reservations.has(point): reservations[point]=requests[point]

func update_lamps(car:Dictionary,braking:bool):
	var night:bool=get_parent().weather.darkness>.42
	var blinking:bool=car.turn!=0 and car.straight-car.progress<12 and fmod(clock,.86)<.43
	for lamp in car.lamps:
		var key:String=lamp[0]
		if "Turn" in key: lamp[1].visible=blinking and (key.ends_with("L")==(car.turn>0))
		elif "Head" in key: lamp[1].visible=night or Career.rain
		else: lamp[1].visible=braking


func location(car:Dictionary,travel:float)->Vector3:
	if travel<=car.straight:
		return car.origin.move_toward(car.entry,travel)
	var t:=clampf((travel-car.straight)/car.arc,0,1)
	return car.entry.lerp(car.middle,t).lerp(car.middle.lerp(car.exit_pos,t),t)

func advance(dt:float):
	priority(dt)
	var walkers:=get_tree().get_nodes_in_group("crossing")
	for i in cars.size():
		var car:Dictionary=cars[i]
		var vehicle:Node3D=car.node
		if not vehicle.visible or vehicle.position.distance_squared_to(player.position)>190*190:
			car.retry-=dt
			if car.retry<=0: spawn(car,i,false)
			continue
		var speed:float=car.cruise*(.81 if Career.rain else 1.)
		var stop_line:=INF
		if reservations.has(car.to) and reservations[car.to].index!=i and car.progress<car.straight:
			stop_line=maxf(0,car.straight-car.progress-2.4)
			car.wait+=dt
		if junctions[car.to].size()>2 and car.progress<car.straight:
			var dist:float=car.to.distance_to(player.position)
			var approaching_player:bool=(car.to-player.position).dot(-player.basis.z*player.speed)>0
			if dist<5.2 or (approaching_player and dist<minf(20.,absf(player.speed)*1.5)):
				stop_line=minf(stop_line,maxf(0,car.straight-car.progress-2.2))
		if stop_line<INF: speed=minf(speed,sqrt(stop_line*6.))
		if car.corner:
			speed=minf(speed,3.1+.5*maxf(0,car.straight-car.progress))
		var heading:=vehicle.position.direction_to(location(car,car.progress+1.6))
		if heading.length_squared()>.1:
			vehicle.rotation.y=rotate_toward(vehicle.rotation.y,atan2(-heading.x,-heading.z),dt*2.3)
		var forward:=-vehicle.basis.z
		var nose:=vehicle.position
		var separation:=clearance(nose,forward,player.position)
		for person in walkers:
			if person.position.distance_squared_to(nose)>400: continue
			if person.pause>0 and not person.ready_to_cross and person.position.distance_to(person.origin)<.22: continue
			var delta:Vector3=person.position-nose
			var entering:bool=person.ready_to_cross and absf(forward.dot(person.origin.direction_to(person.goal)))<.45
			if (entering or absf(forward.cross(delta).y)<3.2) and forward.dot(delta)>0:
				separation=minf(separation,forward.dot(delta))
		if city.bump_height(nose+forward*4)>0 or city.bump_height(nose+forward*2)>0:
			speed=minf(speed,3.8)
		for j in cars.size():
			if i==j or not cars[j].node.visible: continue
			var other:Node3D=cars[j].node
			if nose.distance_squared_to(other.position)>225: continue
			var cross_traffic:=absf(forward.dot(other.basis.z))<.75
			if cross_traffic and nose.distance_squared_to(other.position)>36:
				var closest:Vector3=other.position-nose
				var rel:Vector3=forward*car.speed+other.basis.z*cars[j].speed
				var eta:=clampf(closest.dot(rel)/maxf(.01,rel.length_squared()),0.,2.)
				if (closest-rel*eta).length()<4.8 and closest.dot(forward)>0 and (not reservations.has(car.to) or reservations[car.to].index!=i):
					speed=minf(speed,maxf(0,(closest.dot(forward)-5.)*.78))
				continue
			separation=minf(separation,clearance(nose,forward,other.position))
		speed=minf(speed,maxf(0,(separation-5.9)*(.68 if Career.rain else .93)))
		if nose.distance_squared_to(player.position)<3600: update_lamps(car,speed<car.speed-.25 or speed<.2)
		car.speed=move_toward(car.speed,speed,dt*(6.5 if speed<car.speed else 2.1))
		var travel:=minf(stop_line,minf(car.speed*dt,maxf(0,separation-5.15)))
		var prediction:=location(car,car.progress+travel)
		if prediction.distance_squared_to(player.position)<36 and depth(prediction,vehicle.basis,BOXES[car.kind],player.position,player.basis,player.half)>0 and prediction.distance_squared_to(player.position)<nose.distance_squared_to(player.position):
			travel=0.
		if travel<.0001: car.speed=0.
		car.progress+=travel
		if car.progress>=car.straight+car.arc:
			var extra:float=car.progress-car.straight-car.arc
			car.from=car.to
			car.to=car.next
			car.next=next_road(car.from,car.to)
			plan_bend(car,car.exit_pos)
			car.progress=extra
		vehicle.position=location(car,car.progress)
		if nose.distance_squared_to(player.position)<3600:
			if car.kind!="saloon":
				car.node.roll(travel)
			for tire in car.wheels:
				tire.rotate_object_local(Vector3.UP,travel/tire.mesh.top_radius)

func clearance(pos:Vector3,forward:Vector3,obstacle:Vector3)->float:
	var delta:=obstacle-pos
	var ahead:=forward.dot(delta)
	if ahead>0 and absf(forward.cross(delta).y)<1.92:
		return ahead
	return INF

# Signed penetration along the least-overlapping separating axis.
func depth(pos:Vector3,axes:Basis,extent:Vector2,delta:Vector3,other:Basis,box:Vector2)->float:
	var gap:=INF
	for axis in [axes.x,axes.z,other.x,other.z]:
		var a:=absf(axes.x.dot(axis))*extent.x+absf(axes.z.dot(axis))*extent.y
		var b:=absf(other.x.dot(axis))*box.x+absf(other.z.dot(axis))*box.y
		gap=minf(gap,a+b-absf((pos-delta).dot(axis)))
		if gap<=0: break
	return gap

func approaching(pos:Vector3,axes:Basis,center:Vector3,other:Basis,box:Vector2)->bool:
	var d:=depth(pos,axes,player.half,center,other,box)
	return d>0 and d>depth(player.position,player.basis,player.half,center,other,box)+.00001

const BOXES:={"van":Vector2(.89,2.39),"tuk":Vector2(.66,1.34),"saloon":Vector2(.91,2.25),"suzuki":Vector2(.7,1.62)}
func blocked(pos:Vector3,yaw:float)->bool:
	var axes:=Basis(Vector3.UP,yaw)
	contact_kind=""
	contact_velocity=Vector3.ZERO
	contact_mass=0.
	for car in cars:
		var node:Node3D=car.node
		if not node.visible or pos.distance_squared_to(node.position)>36: continue
		if approaching(pos,axes,node.position,node.basis,BOXES[car.kind]):
			contact_kind=car.kind
			contact_point=node.position
			contact_mass=MASS[car.kind]
			contact_velocity=-node.basis.z*car.speed
			car.speed=0.
			return true
	for building in city.solids:
		if pos.distance_squared_to(building[0])>building[3]: continue
		if approaching(pos,axes,building[0],building[1],building[2]):
			contact_kind="wall"
			contact_point=building[0]
			return true
	for person in get_tree().get_nodes_in_group("pedestrians"):
		if not person.visible or pos.distance_squared_to(person.position)>12: continue
		if approaching(pos,axes,person.position,Basis.IDENTITY,Vector2(.28,.28)):
			contact_kind="pedestrian"
			person.pause=1.0
			return true
	return false
