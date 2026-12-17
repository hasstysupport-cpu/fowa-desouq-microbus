extends Node3D
# The authored models face +Z. Keep gameplay in Godot's -Z frame.
const NAMES := ["Microbus","Tomnaya","TukTuk"]
const RADII := [.343,.268,.226]
var parts := {}
var rest := {}
var wheels := []
var driver:Node3D
var kind:int

func build(parent:Node3D,index:int,distant:=false):
	kind=index
	parent.add_child(self)
	var path:String="res://assets/"+NAMES[index]+("_LOD2" if distant else "")+".glb"
	var model:Node3D=load(path).instantiate()
	model.rotation.y=PI
	model.position.y=.043
	add_child(model)
	for node in model.find_children("*","Node3D",true,false):
		if node is Camera3D:
			node.current=false
		if node is MeshInstance3D:
			if distant:
				node.visibility_range_end=86 if Settings.gfx_preset=="low" else 135
			continue
		parts[str(node.name)]=node
		rest[str(node.name)]=node.transform
		if node.name in ["Wheel_FL","Wheel_FR","Wheel_Front","Wheel_RL","Wheel_RR"]:
			wheels.append(node)
	if index!=2 and not distant:
		_route_card(model)
	driver=preload("res://assets/person0.glb").instantiate()
	add_child(driver)
	if distant:
		for mesh in driver.find_children("*","MeshInstance3D",true,false):
			mesh.visibility_range_end=45
	driver.scale=Vector3.ONE*.82
	driver.rotation.y=PI
	driver.position=[Vector3(-.46,.12,-1.1),Vector3(-.35,.09,-.78),Vector3(0,.08,-.31)][index]
	return self

func pose(key:String,axis:Vector3,value:float):
	if parts.has(key):
		parts[key].basis=rest[key].basis*Basis(axis,value)

func roll(distance:float):
	for wheel in wheels:
		wheel.rotate_object_local(Vector3.RIGHT,distance/RADII[kind])

func slide(amount:float):
	if parts.has("Door_Sliding_R"):
		parts.Door_Sliding_R.position=rest.Door_Sliding_R.origin+Vector3(-.12*minf(amount*5,1),0,-maxf(amount-.18,0)*(1.27 if kind==0 else .88))

func animate(bus,knob:Vector2):
	for key in ["Steer_FL","Steer_FR","Steer_Front","Handlebar_Pivot"]:
		pose(key,Vector3.UP,-bus.steer*bus.lock_angle)
	pose("SteeringWheel_Pivot",Vector3.UP,bus.steer*4.712)
	pose("Pedal_Throttle_Pivot",Vector3.RIGHT,-.19*bus.throttle)
	pose("Pedal_Clutch_Pivot",Vector3.RIGHT,-.19*bus.clutch)
	pose("Gear_ParkingBrake_Pivot",Vector3.RIGHT,.27 if bus.hand else 0)
	for key in ["Brake_Pedal_Pivot","Pedal_Brake_Pivot"]:
		pose(key,Vector3.RIGHT,-.19*bus.braking)
	pose("Gauge_Speed_Pivot",Vector3.BACK,4.36*bus.kmh()/160)
	pose("Gauge_Fuel_Pivot",Vector3.BACK,3.98*(Career.fuel[kind]/Career.TANK[kind]-.62))
	pose("Gauge_RPM_Pivot",Vector3.BACK,4.36*bus.rpm/5000)
	if parts.has("Gear_Lever_Pivot"):
		pose("Gear_Lever_Pivot",Vector3.RIGHT,(113-knob.y)*.0023)
		parts.Gear_Lever_Pivot.rotate_object_local(Vector3.FORWARD,(knob.x-101)*.002)


func _route_card(model:Node3D):
	# Mount the local service placard on the supplied windscreen decal.
	var card:=Node3D.new()
	model.add_child(card)
	var van:=kind==0
	card.position=Vector3(-.154,1.663,1.725) if van else Vector3(0,1.542,1.208)
	if van:
		card.rotation=Vector3(-.697,-.019,0)
	var mesh:=MeshInstance3D.new()
	var panel:=BoxMesh.new()
	panel.size=Vector3(.482,.222,.009) if van else Vector3(.247,.076,.007)
	var paint:=StandardMaterial3D.new()
	paint.albedo_color=Color("#15395c")
	paint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	panel.material=paint
	mesh.mesh=panel
	card.add_child(mesh)
	var title:String=["فوه • دسوق","دسوق • فوه","سرفيس فوه","سرفيس دسوق","قطار فوه","قطار دسوق"][Settings.route]
	for side in [-1,1]:
		var label:=Label3D.new()
		card.add_child(label)
		label.text=title
		label.font=preload("res://fonts/NotoSansArabic-Bold.ttf")
		label.font_size=56
		label.pixel_size=.00112 if van else .00059
		label.outline_size=0
		label.double_sided=false
		label.position.z=.007*side
		label.rotation.y=PI if side<0 else 0.

# Immutable source meshes are shared with other instances. Rebuild only the hit
# body panels and always start from the original vertices, including on repair.
var pristine:={}
var damage_state:=Vector4.ZERO

func deform(dents:Vector4,extent:Vector2):
	if damage_state==dents: return
	damage_state=dents
	if pristine.is_empty():
		for part in get_child(0).find_children("*","MeshInstance3D",true,false):
			if part.name.begins_with("Vehicle_Root") or part.name.begins_with("Door_"):
				pristine[part]=part.mesh
	for node in pristine:
		var original:Mesh=pristine[node]
		node.mesh=original
		if dents==Vector4.ZERO: continue
		var frame:Transform3D=global_transform.affine_inverse()*node.global_transform
		var inverse:=frame.affine_inverse()
		var replacement:=ArrayMesh.new()
		var changed:=false
		for panel in original.get_surface_count():
			var arrays:=original.surface_get_arrays(panel)
			var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
			for i in vertices.size():
				var p:=frame*vertices[i]
				if p.y>1.32 or p.y<.22: continue
				var end:=smoothstep(extent.y-.6,extent.y,absf(p.z))
				var side:=smoothstep(extent.x-.22,extent.x,absf(p.x))
				var compression:float=end*(dents.x if p.z<0 else dents.y)
				var pinch:float=side*(dents.z if p.x<0 else dents.w)
				if compression+pinch<.0001: continue
				var wave:=1.-smoothstep(.16,.68,absf(p.y-.72))
				var crease:=sin(p.y*23.+p.x*5.+p.z*3.)
				p.z-=signf(p.z)*compression*wave*(.24+.035*crease)
				p.x-=signf(p.x)*pinch*wave*(.115+.028*crease)
				p.y+=wave*crease*(compression+pinch)*.035
				vertices[i]=inverse*p
				changed=true
			arrays[Mesh.ARRAY_VERTEX]=vertices
			replacement.add_surface_from_arrays(original.surface_get_primitive_type(panel),arrays)
			replacement.surface_set_material(panel,original.surface_get_material(panel))
		if changed: node.mesh=replacement
