extends Node3D

const STONE:=Color("#ead3a8")
const TRIM:=Color("#bd8953")
const DARK:=Color("#243638")
const TEAL:=Color("#147265")
const GOLD:=Color("#d89c36")
var details:=[]

func block(size:Vector3,at:Vector3,color:Color,angle:=0.):
	details.append([Transform3D(Basis(Vector3.BACK,angle).scaled_local(size),at),color])

func arch(x:float,y:float,z:float,r:float):
	for i in 13:
		var a:float=(i+.5)*PI/13.
		var point:=Vector3(x+r*cos(a),y+r*sin(a),z)
		block(Vector3(.22,r*.26,.34),point,STONE if i%2 else TRIM,a)
		# Infill beneath the arch, behind the stone voussoirs.
		var height:=r*sin(a)
		block(Vector3(r*.26,height,.12),Vector3(point.x,y+height*.5,z-.12),DARK)

func setup(title:String,data:Array,material:Material):
	position=Vector3(data[0],0,data[1])
	rotation.y=data[2]
	scale*=data[3]
	var station:=title.begins_with("محطة")
	var accent:=Color("#264d69") if station else TEAL
	block(Vector3(13,8,10),Vector3.UP*4,Color("#d9ad76") if station else STONE)
	for height in [.55,4.65,7.56,8.1]:
		block(Vector3(13.45,.25,10.48),Vector3.UP*height,TRIM)
	for side in [-1,1]:
		for j in range(-2,3):
			block(Vector3(.17,3,1.03),Vector3(side*6.52,4,j*1.84),DARK)
			block(Vector3(.22,.14,1.22),Vector3(side*6.54,3.9,j*1.84),STONE)
			block(Vector3(.22,3,.1),Vector3(side*6.54,4,j*1.84),STONE)
		for j in [1,2]:
			var x:float=side*j*2.46
			block(Vector3(1.73,3.1,.14),Vector3(x,1.97,5.1),DARK)
			arch(x,3.52,5.3,.89)
			for k in [-1,1]:
				block(Vector3(.21,3.6,.35),Vector3(x+.89*k,1.8,5.3),STONE)
				block(Vector3(.32,.21,.46),Vector3(x+.89*k,3.44,5.3),TRIM)
			block(Vector3(1.47,1.66,.16),Vector3(x,6.14,5.1),accent)
			for k in range(-2,3):
				block(Vector3(.065,1.72,.1),Vector3(x+k*.29,6.14,5.23),STONE)
			block(Vector3(1.98,.16,.75),Vector3(x,7.08,5.33),STONE)
	block(Vector3(2.89,7.65,.49),Vector3(0,3.85,5.38),TRIM)
	block(Vector3(2.22,4.22,.25),Vector3(0,2.13,5.61),DARK)
	arch(0.,4.24,5.83,1.14)
	for i in 3:
		block(Vector3(3.7-i*.23,.17,1.32-i*.37),Vector3(0,.1+i*.17,5.62-i*.18),STONE)
	block(Vector3(5.68,1.15,.23),Vector3(0,6.52,5.75),accent)
	var signboard:=ModelsBuilder.label3d(self,title,Vector3(0,6.52,5.9),74,Color.WHITE)
	signboard.pixel_size=.006
	signboard.outline_size=0
	signboard.visibility_range_end=84
	if station:
		block(Vector3(13,.22,2.13),Vector3(0,4.66,5.83),accent)
		for i in [-5,-2,2,5]:
			block(Vector3(.14,4.63,.14),Vector3(i,2.34,6.69),accent)
		block(Vector3(3.6,3.17,2),Vector3(0,9.18,4.22),TRIM)
		block(Vector3(4,.34,2.3),Vector3(0,10.82,4.22),accent)
		ModelsBuilder.cyl(self,1.23,1.23,.24,Vector3(0,9.19,5.32),STONE,Vector3(PI/2,0,0),32)
		for i in 12:
			var a:=i*TAU/12.
			block(Vector3(.07,.22,.08),Vector3(-sin(a),9.19+cos(a),5.47),DARK,a)
		block(Vector3(.09,.8,.09),Vector3(.2,9.54,5.51),DARK,-PI/6)
		block(Vector3(.11,.6,.09),Vector3(-.25,9.34,5.53),DARK,PI/3)
	else:
		ModelsBuilder.cyl(self,3.85,4.2,2.,Vector3.UP*9,STONE,Vector3.ZERO,32)
		ModelsBuilder.cyl(self,4.,4.,.42,Vector3.UP*10,TRIM,Vector3.ZERO,32)
		ModelsBuilder.sph(self,3.84,Vector3.UP*10,accent,32)
		ModelsBuilder.cyl(self,.05,.12,2.,Vector3.UP*14,GOLD)
		ModelsBuilder.sph(self,.25,Vector3.UP*14.37,GOLD)
		for side in ([-1,1] if data[3]>1 else [-1]):
			var base:=Vector3(5.81*side,0,4.2)
			for tier in 3:
				var h:float=[6.,15.,20.][tier]
				var r:=1.09-tier*.23
				var length:float=[12.,6.,4.][tier]
				ModelsBuilder.cyl(self,r*.92,r,length,base+Vector3.UP*h,STONE)
				for band in [-.86,-.48,0.]:
					ModelsBuilder.cyl(self,r+.4,r+.25,.28,base+Vector3.UP*(h+length/2+band),TRIM if band else accent)
			ModelsBuilder.cone(self,.85,3.65,base+Vector3.UP*23.81,accent)
			ModelsBuilder.sph(self,.18,base+Vector3.UP*25.65,GOLD)
	# Matching benches and planters flank the front steps.
	for side in [-1,1]:
		var seat:=Vector3(side*3.5,.45,6.22)
		block(Vector3(1.96,.12,.44),seat,Color("#724333"))
		block(Vector3(1.96,.33,.1),seat+Vector3(0,.33,-.19),Color("#724333"))
		for leg in [-1,1]:
			block(Vector3(.1,.5,.34),seat+Vector3(leg*.74,-.21,0),DARK)
		var pot:=Vector3(side*6.17,.37,6.21)
		ModelsBuilder.cyl(self,.49,.35,.69,pot,TRIM)
		ModelsBuilder.sph(self,.54,pot+Vector3.UP*.72,Color("#405f2f"))
	var inst:=MultiMeshInstance3D.new()
	var boxes:=MultiMesh.new()
	boxes.transform_format=MultiMesh.TRANSFORM_3D
	boxes.use_colors=true
	boxes.mesh=BoxMesh.new()
	boxes.mesh.material=material
	boxes.instance_count=details.size()
	for i in details.size():
		boxes.set_instance_transform(i,details[i][0])
		boxes.set_instance_color(i,details[i][1])
	details.clear()
	inst.multimesh=boxes
	add_child(inst)
