"""Build the Delta passenger van and cockpit in Blender (metres, forward +Y)."""
import bpy, bmesh, math, os
from mathutils import Vector, Matrix
from math import sin, cos, pi
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)
paint='e9e8e2'
chrome='9ca8af'
black='14171b'
rubber='252831'
glass='234053'
blue='154f82'
red='b81c1e'
amber='ff9c21'
white='f9f5db'
dash='3b3c40'
mats={}
def material(name):
    if name not in mats:
        mat=bpy.data.materials.new(name)
        mat.diffuse_color=[(int(name[i:i+2],16)/255)**2.2 for i in (0,2,4)]+[1]
        mat.metallic=.65 if name==chrome else .13
        mat.roughness=.2 if name in [glass,chrome,paint] else .72
        mats[name]=mat
    return list(mats).index(name)
def add(mesh,col,p,angle=(0,0,0)):
    mesh.normal_update()
    mesh.transform(Matrix.Translation(p)@mathutils.Euler(angle).to_matrix().to_4x4())
    idx=material(col)
    for f in mesh.faces:f.material_index=idx
    mesh.to_mesh(temp)
    mesh.free()
    batch.from_mesh(temp)
import mathutils
temp=bpy.data.meshes.new('part')
batch=bmesh.new()
def box(p,size,col,r=.0,a=(0,0,0)):
    m=bmesh.new()
    bmesh.ops.create_cube(m,size=1)
    m.transform(Matrix.Diagonal((*size,1)))
    if r:
        bmesh.ops.bevel(m,geom=list(m.edges),offset=min(r,min(size)*.48),segments=3,affect='EDGES')
    add(m,col,p,a)
def cyl(p,r,h,col,angle=(pi/2,0,0),n=24):
    m=bmesh.new()
    bmesh.ops.create_cone(m,cap_ends=True,segments=n,radius1=r,radius2=r,depth=h)
    add(m,col,p,angle)
def export(name):
    global batch
    mesh=bpy.data.meshes.new(name)
    for mat in mats.values():mesh.materials.append(mat)
    batch.to_mesh(mesh)
    batch.free()
    batch=bmesh.new()
    obj=bpy.data.objects.new(name,mesh)
    bpy.context.collection.objects.link(obj)
    bpy.ops.export_scene.gltf(filepath=os.path.abspath('assets/'+name+'.glb'),export_format='GLB',export_yup=True)
    bpy.data.objects.remove(obj,do_unlink=True)
# Coach shell and raised roof
# The right-hand sliding panel clears a recessed two-step entry.
box((.905,.41,.73),(.072,1.06,.82),paint,.035)
box((.909,.41,1.49),(.071,1.06,.78),black,.025)
box((.956,.41,1.49),(.014,.98,.68),glass,.005)
box((.966,.49,1.49),(.015,.021,.685),rubber)
box((.953,.77,1.018),(.042,.21,.059),black,.02)
box((.974,.77,1.025),(.02,.15,.022),chrome,.008)
for z,h,col in [(.885,.092,blue),(.805,.024,'d8a04a'),(.424,.079,rubber)]:
    box((.944,.41,z),(.012,1.06,h),col)
export('sliding_door')
for start,end in [(-2.575,-.12),(.94,2.575)]:
    box((0,(start+end)/2,.72),(1.88,end-start,.84),paint,.083)
box((-.896,.41,.72),(.087,1.08,.84),paint,.025)
box((-.245,.41,.54),(1.34,1.1,.14),rubber,.022)
for x,z in [(.79,.303),(.49,.454)]:
    box((x,.41,z),(.325,1.075,.08),rubber,.014)
    box((x+.157,.41,z+.025),(.017,1.05,.024),amber)
for y in [-.19,1.0]:
    cyl((.83,y,1.34),.021,1.04,amber,(0,0,0))
for x in [-.54,.45]:
    box((x,-.46,.76),(.65,.59,.16),rubber,.056)
    box((x,-.78,1.14),(.65,.14,.76),'354865',.065)
    box((x,-.78,1.58),(.34,.13,.19),rubber,.055)
box((0,-.15,1.99),(1.85,4.74,.27),paint,.125)
box((0,-.14,1.9),(1.89,4.79,.036),chrome,.015)
for x in [-.56,-.28,0,.28,.56]:
    box((x,-.1,2.124),(.044,4.19,.02),paint,.009)
for side in [-1,1]:
    x=side*.92
    for y in [-2.42,-1.27,-.15,.98]:
        box((x,y,1.48),(.065,.115,.87),paint,.028)
    box((x,2.29,1.49),(.094,.105,.91),paint,.043,(.43,0,0))
    for y in [-1.85,-.71,.41,1.55]:
        if side==1 and y==.41: continue
        box((x,y,1.485),(.068,1.08,.775),black,.03)
        box((x*1.039,y,1.495),(.011,1.005,.686),glass,.005)
        box((x*1.048,y+.1,1.49),(.015,.021,.685),rubber)
        box((x*1.05,y,1.75),(.014,1,.032),chrome)
    for y in [-1.29,.96,2.25]:
        box((side*.943,y,.776),(.008,.013,.662),rubber)
    for y in [.77,1.14]:
        if side==1 and y==.77: continue
        box((side*.95,y,1.018),(.042,.21,.059),black,.02)
        box((side*.968,y,1.025),(.02,.15,.022),chrome,.008)
    for z,h,col in [(.885,.092,blue),(.805,.024,'d8a04a'),(.424,.079,rubber)]:
        for lo,hi in ([(-2.445,-.12),(.94,2.445)] if side==1 else [(-2.445,2.445)]):
            box((side*.944,(lo+hi)/2,z),(.012,hi-lo,h),col)
    for y in [-1.59,1.59]:
        cyl((side*.942,y,.385),.392,.03,black,(0,pi/2,0),36)
        for j in range(13):
            t=j*pi/12
            box((side*.967,y+.393*cos(t),.38+.393*sin(t)),(.048,.106,.041),paint,.012,(t+pi/2,0,0))
    box((side*1.033,2.09,1.245),(.31,.058,.052),rubber,.023)
    box((side*1.145,2.089,1.382),(.19,.133,.32),black,.06)
    box((side*1.145,2.023,1.39),(.157,.018,.266),chrome,.008)
    box((side*.704,2.561,.931),(.44,.087,.187),chrome,.042)
    box((side*.694,2.601,.933),(.388,.04,.141),white,.019)
    box((side*.892,2.566,.93),(.074,.06,.15),amber,.018)
    box((side*.723,2.61,.492),(.251,.051,.117),black,.02)
    box((side*.723,2.637,.49),(.165,.015,.071),white,.006)
    box((side*.831,-2.557,.88),(.177,.076,.58),black,.03)
    for z,col,h in [(.705,red,.18),(.845,white,.082),(.953,amber,.105),(1.09,red,.14)]:
        box((side*.831,-2.604,z),(.148,.023,h),col,.01)
    box((side*.715,-2.48,1.49),(.26,.131,.875),paint,.051)
    box((side*.842,-2.5,.477),(.11,.24,.06),red,.02)
# Front grille, rear hatch, bumpers and seals
box((0,2.51,1.102),(1.765,.136,.126),paint,.052)
box((0,2.557,.883),(1.012,.097,.285),black,.036)
for z in [.784,.85,.916,.982]:
    box((0,2.611,z),(.976,.025,.023),chrome,.01)
box((0,-2.51,1.495),(1.62,.068,.796),black,.031)
box((0,-2.552,1.51),(1.526,.027,.684),glass,.012)
for j in range(8):
    box((0,-2.569,1.237+j*.072),(1.44,.006,.004),chrome)
box((0,-2.573,1.266),(.68,.03,.022),black,.008,(0,.11,0))
box((0,-2.575,1.039),(1.513,.044,.095),chrome,.018)
box((0,-2.598,.996),(.24,.044,.065),black,.022)
box((0,-2.53,1.942),(.42,.04,.052),red,.015)
for end in [-1,1]:
    box((0,end*2.51,.501),(1.927,.288,.296),rubber,.085)
    box((0,end*2.65,.544),(1.742,.022,.027),chrome,.009)
    z=.824 if end<0 else .584
    box((0,end*2.666,z),(.49,.035,.158),black,.013)
    box((0,end*2.687,z),(.458,.008,.127),white)
    box((0,end*2.692,z+.044),(.458,.005,.038),blue)
    for i in range(7):
        box(((i-3)*.055,end*2.694,z-.014),(.022,.004,.052),black)
box((0,2.292,1.495),(1.814,.061,.869),black,.028,(.435,0,0))
box((0,2.326,1.495),(1.716,.02,.782),glass,.009,(.435,0,0))
for x in [-.424,.424]:
    box((x,2.493,1.196),(.63,.04,.02),black,.008,(0,.08,0))
export('delta_van')
# Driver station, origin at floor directly below driver's eyes
box((.363,.804,1.03),(1.85,.529,.42),dash,.088)
box((.36,.833,1.257),(1.85,.492,.087),rubber,.042)
box((.36,.565,1.192),(1.79,.023,.021),chrome,.009)
box((0,.641,1.261),(.649,.198,.254),rubber,.072)
box((0,.535,1.26),(.575,.032,.198),black,.015)
for x in [-.395,.411,.61,1.125]:
    box((x,.537,1.199),(.157,.055,.114),chrome,.022)
    box((x,.504,1.199),(.142,.022,.099),black,.01)
    for j in range(5):
        box((x,.488,1.16+.019*j),(.129,.013,.006),dash)
    box((x,.479,1.2),(.023,.009,.012),chrome)
box((.51,.51,1.012),(.397,.111,.25),rubber,.032)
box((.51,.447,1.063),(.359,.036,.088),black,.014)
box((.51,.426,1.064),(.202,.011,.054),'24565b',.004)
for x in [.368,.65]:
    cyl((x,.426,1.066),.028,.029,chrome)
    cyl((x,.407,1.066),.022,.01,black)
for x in [.403,.51,.617]:
    cyl((x,.435,.959),.044,.043,chrome)
    cyl((x,.41,.959),.037,.024,black)
    box((x,.394,.979),(.006,.01,.019),white)
box((.51,.487,1.2),(.039,.025,.034),red,.009)
for x in [-.544,1.258]:
    box((x,.43,1.106),(.103,1.48,.377),rubber,.045)
    box((x,.78,1.603),(.087,.116,.897),'968e80',.033,(.424,0,0))
    box((x,.825,1.653),(.1,.039,.881),black,.015,(.424,0,0))
    box((x,.116,1.817),(.088,.091,.64),rubber,.03)
box((.35,.529,1.987),(1.873,1.5,.089),'b9ae96',.039)
box((.35,.605,1.92),(1.808,.13,.083),rubber,.032)
box((.365,.574,1.846),(.035,.042,.143),black,.015)
box((.365,.55,1.788),(.316,.047,.105),black,.021)
box((.365,.524,1.788),(.292,.008,.082),'7f9399')
for x in [-.22,.22]:
    box((x,.384,1.127),(.195,.034,.036),black,.013)
for x in [-.022,.573]:
    box((x,.957,1.334),(.535,.027,.014),black,.005,(0,.047,0))
export('dashboard')

# Compact saloon for city traffic. Wheel pivots are attached in Godot.
for color in ['943732','536976','c8b99a']:
    box((0,0,.64),(1.72,4.22,.65),color,.146)
    box((0,-.23,1.095),(1.57,2.4,.56),glass,.175)
    box((0,-.25,1.366),(1.5,1.89,.105),color,.049)
    for end in [-1,1]:
        box((0,1.07*end-.24,1.14),(1.46,.075,.752),glass,.033,(end*.75,0,0))
        box((0,2.06*end,.43),(1.71,.174,.184),rubber,.057)
        box((0,2.142*end,.49),(.453,.022,.121),white,.009)
        box((0,2.109*end,.702),(.816,.037,.176),black,.016)
        for side in [-1,1]:
            box((side*.59,2.103*end,.74),(.404,.046,.174),white if end>0 else red,.02)
            box((side*.79,end*.864-.245,1.144),(.046,.076,.465),color,.017,(end*.24,0,0))
            box((side*.854,end*.503,.859),(.036,.158,.03),chrome,.012)
    for side in [-1,1]:
        box((side*.786,-.26,1.16),(.041,.095,.42),black,.016)
        box((side*.89,.708,1.056),(.232,.132,.114),color,.05)
        box((side*.859,0,.543),(.015,3.76,.048),rubber)
    export('sedan_'+color)
