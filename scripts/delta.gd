extends Node3D

const CELL := 100
var records: Dictionary
var chunks := {}
var center := Vector2i(-999,-999)
var routes: Array
var points: Array
var surfaces := {}
var landmarks: Dictionary
var box_mesh := BoxMesh.new()
var nearby := []
var solids:=[]
var bumps:=[]
var street := ""
var edge_normal:=Vector3.ZERO
var guide := PackedVector3Array()
var remaining := PackedFloat32Array()
var cursor := 0
var distance := 0.0
var target := Vector3.ZERO
var closest := Vector3.ZERO
var offset := 0.0

func _init():
	var data = JSON.parse_string(FileAccess.get_file_as_string("res://assets/delta.json"))
	records = data.tiles
	routes = data.routes
	points = data.labels
	surfaces = data.get("surfaces",{})
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/surfaces/street.gdshader")
	mat.set_shader_parameter("road",preload("res://assets/surfaces/asphalt_02.jpg"))
	mat.set_shader_parameter("brick",preload("res://assets/surfaces/red_brick_03.jpg"))
	mat.set_shader_parameter("stucco",preload("res://assets/surfaces/plastered_wall_02.jpg"))
	box_mesh.material = mat
	landmarks=JSON.parse_string(FileAccess.get_file_as_string("res://assets/landmarks.json"))
	for site in landmarks.values():
		var origin:=vector(site)
		var tile:=Vector2i(floori(origin.x/CELL),floori(origin.z/CELL))
		# Replace the generic blocks with one matching collision footprint.
		for x in range(-1,2):
			for z in range(-1,2):
				var items:Array=surfaces.get(key(tile+Vector2i(x,z)),[])
				for i in range(items.size()-1,-1,-1):
					var f=items[i]
					if f[5]>0 and origin.distance_to(vector(f))<9*site[3]+Vector2(f[2],f[3]).length()*.5:
						items.remove_at(i)
		if not surfaces.has(key(tile)): surfaces[key(tile)]=[]
		surfaces[key(tile)].append([origin.x,origin.z,13*site[3],10*site[3],site[2],8, "landmark"])

func vector(p) -> Vector3:
	return Vector3(p[0],0,p[1])

func leg(path):
	guide.clear()
	for p in path:
		guide.append(vector(p))
	remaining.resize(guide.size())
	remaining[-1] = 0
	for i in range(guide.size()-2,-1,-1):
		remaining[i] = remaining[i+1]+guide[i].distance_to(guide[i+1])
	cursor = 0

func navigate(pos: Vector3):
	offset = INF
	for i in range(guide.size()-1):
		var snap := Geometry3D.get_closest_point_to_segment(pos,guide[i],guide[i+1])
		var dist := snap.distance_to(pos)
		if dist < offset:
			offset = dist
			cursor = i
			closest = snap
	distance = offset + remaining[cursor+1]+closest.distance_to(guide[cursor+1])
	target = closest
	if offset > 16:
		return
	var ahead := 12.0
	for i in range(cursor+1,guide.size()):
		var length := target.distance_to(guide[i])
		target = target.move_toward(guide[i],ahead)
		ahead -= length
		if ahead <= 0:
			break

func key(c: Vector2i) -> String:
	return "%d,%d" % [c.x,c.y]

func stream(pos: Vector3):
	var cell := Vector2i(floori(pos.x/CELL),floori(pos.z/CELL))
	if cell == center:
		return
	center = cell
	nearby.clear()
	solids.clear()
	bumps.clear()
	var radius:=1 if Settings.gfx_preset=="low" else 2
	for c in chunks.keys():
		if (c-center).abs().x>radius or (c-center).abs().y>radius:
			chunks[c].queue_free()
			chunks.erase(c)
	for x in range(-radius,radius+1):
		for z in range(-radius,radius+1):
			var c := cell+Vector2i(x,z)
			var lines: Array = records.get(key(c),[])
			if abs(x)<=1 and abs(z)<=1:
				nearby.append_array(lines)
				for road in lines:
					var a:=vector(road)
					var b:=Vector3(road[2],0,road[3])
					if has_bump(a,b,road[4]):
						bumps.append([(a+b)*.5,a.direction_to(b),road[4]*.5])
				for f in surfaces.get(key(c),[]):
					if f[5]<=0: continue
					var extent:=Vector2(f[2],f[3])*.5
					solids.append([Vector3(f[0],0,f[1]),Basis(Vector3.UP,f[4]),extent,pow(extent.length()+3,2)])
			if not chunks.has(c):
				chunks[c] = build(lines,surfaces.get(key(c),[]))

func has_bump(a:Vector3,b:Vector3,w:float)->bool:
	return w<10 and a.distance_squared_to(b)>625 and absi(int(a.x*3+b.z))%8==0

func bump_height(pos:Vector3)->float:
	for hump in bumps:
		var delta:Vector3=pos-hump[0]
		if delta.length_squared()>30: continue
		var along:=absf(delta.dot(hump[1]))
		if along<1.05 and absf(delta.cross(hump[1]).y)<hump[2]:
			return .105*(1.-along*along/1.1025)
	return 0.

func clearance(pos: Vector3) -> float:
	var best := INF
	var here := Vector2(pos.x,pos.z)
	street = ""
	for s in nearby:
		var a := Vector2(s[0],s[1])
		var b := Vector2(s[2],s[3])
		var offset_from_line:=here-Geometry2D.get_closest_point_to_segment(here,a,b)
		var edge:=offset_from_line.length()-float(s[4])*.5
		if edge < best:
			best = edge
			edge_normal=Vector3(offset_from_line.x,0,offset_from_line.y).normalized()
			street = s[5]
	return best

func block(batch:Array,p:Vector3,size:Vector3,yaw:float,color:Color,surface:=0):
	batch.append([Transform3D(Basis(Vector3.UP,yaw).scaled_local(size),p),color,surface])

func build(lines:Array,features:Array) -> Node3D:
	var batch := []
	var shops := []
	var signs := []
	var crossings:=[]
	for s in lines:
		var a := Vector3(s[0],0,s[1])
		var b := Vector3(s[2],0,s[3])
		var length := a.distance_to(b)
		var mid := (a+b)*0.5
		var angle := atan2(b.x-a.x,b.z-a.z)
		var w := float(s[4])
		block(batch,mid,Vector3(w,0.08,length+3),angle,Color("#45474b"),1)
		if has_bump(a,b,w):
			for step in range(-4,5):
				var dz:=step*.22
				var h:=.105*(1.-dz*dz/1.1025)
				block(batch,mid+Vector3(0,.046+h*.5,dz).rotated(Vector3.UP,angle),Vector3(w-.22,h,.224),angle,Color("#c49020") if absi(step)%3 else Color("#202020"))
		if length>29 and absi(int(mid.z))%5==0:
			var edge:=Vector3(w*.5+.6,0,0).rotated(Vector3.UP,angle)
			var center:=a.move_toward(b,6)+Vector3.UP*.065
			if crossings.size()<2: crossings.append([center-edge,center+edge])
			for stripe in range(-int(w*.5)+1,int(w*.5)):
				block(batch,a.move_toward(b,6)+Vector3(stripe,.062,0).rotated(Vector3.UP,angle),Vector3(.51,.012,2.1),angle,Color("#aaac9f"))
		if w<=9 and length>12:
			for k in range(5,int(length)-3,11):
				block(batch,a.move_toward(b,k)+Vector3.UP*.053,Vector3(.13,.018,2.4),angle,Color("#d2c9ac"))
		if length>25 and s[5]!="" and signs.size()<2:
			var foot:=a.move_toward(b,8)+Vector3(w*.5+1.65,0,0).rotated(Vector3.UP,angle)
			block(batch,foot+Vector3.UP*1.62,Vector3(.085,3.24,.085),angle,Color("#4c5351"))
			block(batch,foot+Vector3.UP*3,Vector3(2.82,.65,.09),angle,Color("#e4dbc0"))
			block(batch,foot+Vector3.UP*3,Vector3(2.75,.58,.11),angle,Color("#1d574f"))
			signs.append([foot+Vector3.UP*3,angle,s[5]])
		if length>23 and (w>9 or int(mid.x)%4==0):
			var lamp := mid + Vector3(w*.5+.85,0,0).rotated(Vector3.UP,angle)
			block(batch,lamp+Vector3.UP*3.25,Vector3(.16,6.5,.16),angle,Color("#4b5156"))
			block(batch,lamp+Vector3(-.8,6.48,0).rotated(Vector3.UP,angle),Vector3(1.75,.14,.16),angle,Color("#4b5156"))
			block(batch,lamp+Vector3(-1.65,6.38,0).rotated(Vector3.UP,angle),Vector3(.9,.18,.36),angle,Color("#ffefc4"),6)
		if w>9:
			for k in range(4,int(length)-2,9):
				block(batch,a.move_toward(b,k)+Vector3.UP*0.055,Vector3(.16,.02,3.5),angle,Color("#fff2cc"))
			for side in [-1,1]:
				block(batch,mid+Vector3(side*(w/2-.45),.05,0).rotated(Vector3.UP,angle),Vector3(.15,.02,length),angle,Color("#ded7bf"))
	for f in features:
		var p := Vector3(f[0],0,f[1])
		var w := float(f[2])
		var l := float(f[3])
		var angle := float(f[4])
		var height := float(f[5])
		if height <= 0:
			block(batch,p-Vector3.UP*(.065 if height==0 else .10),Vector3(w,.05,l),angle,Color("#327995") if height==0 else Color("#769451"))
			continue
		if f.size()>6 and f[6]=="landmark":
			var scale_factor:=w/13.
			block(batch,p+Vector3.UP*.056,Vector3(w+2.6,.19,l+5.*scale_factor),angle,Color("#8f8471"),4)
			continue
		var design:=absi(int(p.x*3+p.z))%6
		var tone:=Color(["#c1a17b","#c0ad9a","#9b7258","#cec199","#91a49b","#b6907f"][design])
		if design in [1,4]:
			for side in [-1,1]:
				var roof:=Vector3(0,height+.4,side*(l/2-.15))
				block(batch,p+roof.rotated(Vector3.UP,angle),Vector3(w,.8,.25),angle,tone)
			block(batch,p+Vector3.UP*(height+1.3),Vector3(w*.28,2.6,l*.32),angle,tone.darkened(.18))
		block(batch,p+Vector3.UP*.1,Vector3(w+1.8,.21,l+1.8),angle,Color("#b5ab98"))
		if design in [0,3]:
			for side in [-1,1]:
				block(batch,p+Vector3(0,height+.4,side*(l/2-.15)).rotated(Vector3.UP,angle),Vector3(w,.8,.24),angle,tone,3)
				for x in [-1,1]:
					block(batch,p+Vector3(x*(w*.5-.18),height+.82,side*(l/2-.15)).rotated(Vector3.UP,angle),Vector3(.31,1.64,.32),angle,Color("#958671"))
		if int(p.z)%3==0:
			block(batch,p+Vector3.UP*(height+.75),Vector3(1.8,1.55,2),angle,Color("#304557"))
		block(batch,p+Vector3.UP*height/2,Vector3(w,height,l),angle,tone,3 if int(p.z)%4==0 else 2)
		block(batch,p+Vector3.UP*height,Vector3(w+.3,.26,l+.3),angle,Color("#d1bda1"))
		for side in [-1,1]:
			var shade := Color("#343533")
			for level in range(2,int(height),3):
				for wing in [-1,1]:
					var center := Vector3(side*(w/2+.06),level,wing*l*.245)
					block(batch,p+center.rotated(Vector3.UP,angle),Vector3(.17,1.55,1.44),angle,shade)
					block(batch,p+(center+Vector3(side*.06,-.78,0)).rotated(Vector3.UP,angle),Vector3(.47,.12,1.76),angle,Color("#e7d1b2"))
					for sign_z in [-1,1]:
						block(batch,p+(center+Vector3(side*.12,0,sign_z*.96)).rotated(Vector3.UP,angle),Vector3(.1,1.54,.48),angle,Color("#57786b") if int(p.x)%2 else Color("#6a4a36"))
			var awning := Color("#a33a25") if int(p.x)%2 else Color("#137b70")
			block(batch,p+Vector3(0,3.05,side*(l/2+.55)).rotated(Vector3.UP,angle),Vector3(w*.85,.25,1.5),angle,awning)
			block(batch,p+Vector3(0,2.88,side*(l/2+1.27)).rotated(Vector3.UP,angle),Vector3(w*.85,.28,.1),angle,awning,7)
			if int(p.z)%2==0:
				if shops.size()<6:
					shops.append([p+Vector3(0,3.55,side*(l/2+.29)).rotated(Vector3.UP,angle),angle if side==1 else angle+PI,absi(int(p.x+p.z))%7])
				block(batch,p+Vector3(0,3.57,side*(l/2+.16)).rotated(Vector3.UP,angle),Vector3(w*.82,.85,.22),angle,awning.darkened(.19))
			for j in [-1,0,1]:
				block(batch,p+Vector3(j*w*.28,1.4,side*(l/2+.13)).rotated(Vector3.UP,angle),Vector3(w*.24,2.8,.19),angle,Color("#344455"),5)
				if j!=0 and design==j+2:
					block(batch,p+Vector3(j*w*.28,1.48,side*(l/2+.25)).rotated(Vector3.UP,angle),Vector3(w*.24,2.6,.06),angle,Color("#867e6b"),9)
			for y in range(5,int(height),3):
				var local_pos := Vector3(0,y,side*(l/2+.05))
				if (y+design)%5==0:
					var ac:=local_pos+Vector3(-w*.415,.29,side*.28)
					block(batch,p+ac.rotated(Vector3.UP,angle),Vector3(.91,.61,.42),angle,Color("#bbb9aa"))
					block(batch,p+(ac+Vector3(.12,0,side*.22)).rotated(Vector3.UP,angle),Vector3(.48,.47,.025),angle,Color("#48484a"))
				if design%2==0:
					var pot:=local_pos+Vector3(w*.29,-.45,side*.43)
					block(batch,p+pot.rotated(Vector3.UP,angle),Vector3(.86,.28,.36),angle,Color("#9a5036"))
					block(batch,p+(pot+Vector3.UP*.23).rotated(Vector3.UP,angle),Vector3(.99,.25,.45),angle,Color("#416038"))
				block(batch,p+local_pos.rotated(Vector3.UP,angle),Vector3(w*.7,1.15,.15),angle,Color("#354853"),5)
				for post in [-1,0,1]:
					block(batch,p+(local_pos+Vector3(post*w*.21,0,0)).rotated(Vector3.UP,angle),Vector3(.33,1.35,.25),angle,tone)
				if y>2:
					if Settings.gfx_preset!="low":
						block(batch,p+(local_pos+Vector3(0,-.31,side*.62)).rotated(Vector3.UP,angle),Vector3(w*.81,.56,.035),angle,shade,8)
					for rail in [0.0,.29]:
						block(batch,p+(local_pos+Vector3(0,rail-.32,side*.63)).rotated(Vector3.UP,angle),Vector3(w*.82,.06,.05),angle,shade)
					block(batch,p+(local_pos-Vector3.UP*.68).rotated(Vector3.UP,angle),Vector3(w*.82,.22,1.3),angle,tone.lightened(.23))
			block(batch,p+Vector3(side*w/2,1.45,0).rotated(Vector3.UP,angle),Vector3(.15,2.9,l*.45),angle,Color("#315258"))
	var node := MultiMeshInstance3D.new()
	for street_sign in signs:
		for side in [-1,1]:
			var pos:Vector3=street_sign[0]+Vector3(0,0,side*.064).rotated(Vector3.UP,street_sign[1])
			var plate:=ModelsBuilder.label3d(node,street_sign[2],pos,64,Color.WHITE)
			plate.rotation.y=street_sign[1] if side==1 else street_sign[1]+PI
			plate.pixel_size=minf(.0053,2.55/(len(street_sign[2])*34.))
			plate.visibility_range_end=43
			plate.double_sided=false
			plate.outline_size=0
	for shop in shops:
		var signboard := ModelsBuilder.label3d(node,["مخبز بلدي","صيدلية","قطع غيار","مقهى","بقالة","فول وطعمية","عصير قصب"][shop[2]],shop[0],88,Color.WHITE)
		signboard.rotation.y = shop[1]
		signboard.pixel_size = .006
		signboard.visibility_range_end = 55
		signboard.double_sided = false
	for cross in crossings:
		var pedestrian:=preload("res://scripts/walker.gd").new()
		node.add_child(pedestrian)
		pedestrian.setup(absi(int(cross[0].x)))
		pedestrian.pavement(cross[0],cross[1],0.)
		pedestrian.crossing=true
		pedestrian.add_to_group("crossing")
		pedestrian.pause=1.+fmod(absf(cross[0].x),6.)
		pedestrian.speed=0.
	var walkers := 0
	for line in lines:
		var start := Vector3(line[0],0,line[1])
		var end := Vector3(line[2],0,line[3])
		var length := start.distance_to(end)
		if length<15:
			continue
		var direction := start.direction_to(end)
		var yaw := atan2(direction.x,direction.z)
		for side in [-1,1]:
			var normal:Vector3 = direction.cross(Vector3.UP)*side
			var shift:Vector3 = normal*(line[4]*.5+1.02)
			var middle := (start+end)*.5+shift
			block(batch,middle,Vector3(2,.34,length-10),yaw,Color("#81786b"),4)
			if length>32 and side==-1 and line[4]<11 and Settings.gfx_preset!="low":
				var pole:=middle+normal*.65
				var span:=length*.5-6
				for sign_x in [-1,1]:
					var foot:Vector3=pole+direction*span*sign_x
					block(batch,foot+Vector3.UP*3.39,Vector3(.18,6.78,.18),yaw,Color("#65584b"))
					block(batch,foot+Vector3.UP*6.5,Vector3(.98,.11,.16),yaw,Color("#464747"))
				for i in range(-3,3):
					var u:=i/3.
					var v:=(i+1)/3.
					var drop:=.83*(v*v-u*u)
					var cable:=Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,-atan2(drop,span/3.))
					var size:=Vector3(.029,.029,Vector2(drop,span/3.).length()+.01)
					for lane in [-.36,.36]:
						var at:Vector3=pole+direction*(u+v)*.5*span+normal*lane+Vector3.UP*(5.74+.415*(u*u+v*v))
						batch.append([Transform3D(cable.scaled_local(size),at),Color("#1b1c20"),0])
			if length>28 and side==1 and int(start.x)%3==0:
				var trunk:=middle+normal*.73
				block(batch,trunk+Vector3.UP*2.6,Vector3(.28,5.2,.28),yaw,Color("#725635"))
				for leaf in 9:
					var az:=leaf*TAU/9
					var tip:=trunk+Vector3(0,5.27,1.05).rotated(Vector3.UP,az)
					var shape:=Basis(Vector3.UP,az)*Basis(Vector3.RIGHT,.19 if leaf%2 else -.32)
					batch.append([Transform3D(shape.scaled_local(Vector3(.55,.095,2.4)),tip),Color("#48663b") if leaf%2 else Color("#71844b"),0])
			for k in range(5,int(length)-5,2):
				var curb := start+direction*(k+1)+shift-normal*.96
				block(batch,curb,Vector3(.19,.37,1.99),yaw,Color("#e8dbc6") if k%4==1 else Color("#44413d"))
			if walkers>=(4 if Settings.gfx_preset=="low" else 7) or length<18:
				continue
			var footway := shift+Vector3.UP*.18
			var a := start+direction*5.75+footway
			var b := end-direction*5.75+footway
			var person = preload("res://scripts/walker.gd").new()
			node.add_child(person)
			person.setup(walkers+absi(int(start.x+start.z))%41)
			person.pavement(a if side>0 else b,b if side>0 else a,.15+fposmod(start.x*.73+walkers*.29,.7))
			walkers+=1
			if length>34 and walkers<7 and side<0:
				var neighbor=preload("res://scripts/walker.gd").new()
				node.add_child(neighbor)
				neighbor.setup(walkers+absi(int(start.z))%29)
				neighbor.pavement(a+normal*.49,b+normal*.49,.36)
				walkers+=1
	var mesh := MultiMesh.new()
	mesh.transform_format = MultiMesh.TRANSFORM_3D
	mesh.use_colors = true
	mesh.use_custom_data = true
	mesh.mesh = box_mesh
	mesh.instance_count = batch.size()
	for i in batch.size():
		mesh.set_instance_transform(i,batch[i][0])
		mesh.set_instance_color(i,batch[i][1])
		mesh.set_instance_custom_data(i,Color(batch[i][2],0,0,1))
	node.multimesh = mesh
	add_child(node)
	return node
