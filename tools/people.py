"""Run with blender -b -P tools/people.py from the project root."""
import bpy
import os
from math import radians
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)
materials = {}
def part(pos, size, color, angle=0):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=10, ring_count=6, location=pos)
    obj = bpy.context.object
    obj.name = group
    obj.scale = size
    obj.rotation_euler.x = radians(angle)
    if color not in materials:
        mat = bpy.data.materials.new(color)
        mat.diffuse_color = [float(int(color[i:i+2],16)/255)**2.2 for i in (0,2,4)] + [1]
        materials[color] = mat
    obj.data.materials.append(materials[color])
for index, shirt in enumerate(['265979','ba693f','317d77','c6b59b','953d35','326061','c7b087','514772',
                               '534061','39505a','977550','487093',
                               '534061','39505a','977550','487093']):
    if '--extra' in os.sys.argv and index<8:
        continue
    group = 'Body'
    skin = ['b5724a','975e41','d49664','bd805a'][index%4]
    hair = ['251e1d','332520','655350','241c17'][index%4]
    seated = index==0 or 4<=index<=7 or index>=12
    part((0,0,1.13),(.25,.16,.39),shirt)
    part((0,0,1.46),(.085,.08,.13),skin)
    part((0,-.018,1.61),(.127,.128,.168),skin)
    part((0,.012,1.68),(.136,.14,.118),hair)
    part((0,-.137,1.595),(.025,.031,.04),skin)
    part((0,-.133,1.551),(.034,.006,.006),'6b3732')
    part((0,-.145,1.32),(.012,.012,.128),'e6dbc4')
    if index in (3,6):
        part((0,-.018,1.73),(.148,.153,.078),'dfdfd4')
        part((0,-.145,1.693),(.137,.091,.016),'d3cdc4')
    style = index%4
    if index>=8:
        if style==0:
            # Draped scarf with a lighter fold along the temple.
            part((0,.062,1.548),(.166,.155,.267),'893f58')
            part((0,-.002,1.717),(.155,.154,.103),'b06373')
            for sign in (-1,1):
                part((sign*.124,-.035,1.541),(.041,.088,.186),'893f58')
            part((0,-.025,1.398),(.21,.173,.082),'9a5364')
        elif style==1:
            part((0,-.058,1.521),(.112,.1,.091),'412f27')
            part((0,0,1.74),(.139,.142,.072),'dcd7c5')
            part((0,-.15,1.22),(.04,.013,.154),'b9ab94')
        elif style==2:
            part((0,-.019,1.664),(.13,.15,.033),'392d24')
            for sign in (-1,1):
                part((sign*.061,-.145,1.635),(.051,.016,.033),'272c34')
            part((0,-.014,1.71),(.141,.14,.076),'71655c')
        else:
            part((0,0,1.715),(.153,.15,.104),'76252d')
            part((0,-.14,1.691),(.15,.091,.016),'76252d')
            if not seated:
                part((0,.184,1.103),(.227,.109,.28),'394131')
                for sign in (-1,1):
                    part((sign*.165,-.096,1.29),(.036,.06,.167),'394131')
    for side in (-1,1):
        group = "Body"
        x = side*.103
        part((x*.48,-.133,1.66),(.035,.009,.009),hair)
        part((x*.48,-.135,1.635),(.015,.012,.012),hair)
        part((x*1.23,0,1.61),(.025,.033,.044),skin)
        group = "Arm"+("L" if side<0 else "R")
        part((2.36*x,-.06 if seated else 0,1.23),(.081,.085,.2),shirt,-25 if seated else 0)
        part((2.44*x,-.275 if seated else -.044,1.01 if seated and index>=4 else 1.11 if seated else .97),(.061,.065,.18),skin,104 if seated and index>=4 else 76 if seated else -14)
        part((2.45*x,-.43 if seated else -.08,.965 if seated and index>=4 else 1.14 if seated else .81),(.068,.067,.083),skin)
        if index>=8 and style==0 and not seated and side==1:
            part((.286,-.069,.696),(.085,.159,.133),'703e2d')
        group = "Leg"+("L" if side<0 else "R")
        part((x,-.19 if seated else 0,.85 if seated else .665),(.107,.12,.284),'253145',90 if seated else 0)
        group = "Calf"+("L" if side<0 else "R")
        part((x,-.42 if seated else 0,.63 if seated else .293),(.087,.088,.26),'253145')
        part((x,-.49 if seated else -.045,.39 if seated else .065),(.091,.155,.067),hair)
    if seated:
        bpy.ops.object.select_all(action='SELECT')
        bpy.ops.object.join()
        bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
    else:
        for key in ('Body','ArmL','ArmR','LegL','LegR','CalfL','CalfR'):
            bpy.ops.object.select_all(action='DESELECT')
            parts=[obj for obj in bpy.context.scene.objects if obj.name.startswith(key)]
            for obj in parts: obj.select_set(True)
            bpy.context.view_layer.objects.active=parts[0]
            bpy.ops.object.join()
            obj=bpy.context.object
            obj.name=key
            bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
            side=-1 if key.endswith('L') else 1
            pivot={'Body':(0,0,0),'Arm':(side*.24,0,1.37),'Leg':(side*.103,0,.87),'Calf':(side*.103,0,.46)}
            bpy.context.scene.cursor.location=pivot[key if key=='Body' else key[:-1]]
            bpy.ops.object.origin_set(type='ORIGIN_CURSOR')
        for side in ('L','R'):
            knee=bpy.data.objects['Calf'+side]
            knee.parent=bpy.data.objects['Leg'+side]
            knee.location.z=-.41
            knee.location.x=0
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.export_scene.gltf(filepath=os.path.abspath('assets/person%d.glb'%index),export_format='GLB',export_yup=True)
    bpy.ops.object.delete(use_global=False)
