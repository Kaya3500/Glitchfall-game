"""Build the Golden Minotaur boss scene."""
import bpy
import os
import math
from mathutils import Vector

root = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)

def material(name, color):
    m = bpy.data.materials.new(name)
    m.diffuse_color = (*color, 1)
    return m

fur = material('Dark bronze mane', (.13, .075, .035))
gold = material('Golden hide', (.88, .60, .19))
cream = material('Pale gold muscles', (.96, .72, .28))
horn = material('Ivory horns', (.83, .73, .51))
hoof = material('Dark hooves', (.06, .035, .025))
eye = material('Rose eyes', (1, .045, .16))

def oval(name, pos, scale, mat):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=24, ring_count=16, location=pos)
    obj = bpy.context.object
    obj.name = name
    obj.scale = scale
    obj.data.materials.append(mat)
    for face in obj.data.polygons: face.use_smooth = True
    return obj

def curved_horn(side):
    verts, faces = [], []
    for i in range(17):
        t = i/16
        center = Vector((side*(.32+.92*t), -.48+.18*t, 1.34+.12*math.sin(math.pi*t)+.48*t*t))
        radius = .20*(1-t)**.8+.003
        for j in range(10):
            a = 2*math.pi*j/10
            verts.append(tuple(center + Vector((0, radius*math.cos(a), radius*math.sin(a)))))
        if i:
            for j in range(10):
                a=(i-1)*10+j; b=(i-1)*10+(j+1)%10
                faces.append((a,b,b+10,a+10))
    mesh=bpy.data.meshes.new('Horn'); mesh.from_pydata(verts,[],faces); mesh.update()
    obj=bpy.data.objects.new('Curved horn',mesh); bpy.context.collection.objects.link(obj)
    obj.data.materials.append(horn)
    for face in mesh.polygons: face.use_smooth=True

def limb(name, start, end, radius, mat, width=1.0):
    a, b = Vector(start), Vector(end)
    obj = oval(name, (a+b)*.5, (radius, radius*width, (b-a).length*.5+radius*.5), mat)
    obj.rotation_euler = (b-a).to_track_quat('Z', 'Y').to_euler()
    return obj

# A tapered waist and separate planes for the chest and abdomen.
def torso_mesh():
    rings=[(-.48,.40,.29),(-.20,.45,.31),(.08,.52,.34),(.35,.68,.38),(.65,.78,.40),(.87,.73,.35),(1.03,.40,.27)]
    verts=[]; faces=[]; count=24
    for i,(z,w,d) in enumerate(rings):
        for j in range(count):
            a=2*math.pi*j/count
            verts.append((w*math.cos(a), .10+d*math.sin(a), z))
            if i:
                p=(i-1)*count+j; q=(i-1)*count+(j+1)%count
                faces.append((p,q,q+count,p+count))
    mesh=bpy.data.meshes.new('Tapered torso'); mesh.from_pydata(verts,[],faces); mesh.update()
    obj=bpy.data.objects.new('Torso',mesh); bpy.context.collection.objects.link(obj)
    obj.data.materials.append(gold)
    for face in mesh.polygons: face.use_smooth=True
torso_mesh()
oval('Neck', (0,-.12,1.04), (.34,.30,.38), gold)
oval('Bull head', (0,-.40,1.23), (.38,.36,.45), gold)
oval('Muzzle', (0,-.73,1.05), (.29,.30,.21), cream)
oval('Nose', (0,-.96,1.12), (.24,.13,.12), fur)
oval('Mouth', (0,-.82,.91), (.21,.13,.11), fur)
oval('Jaw', (0,-.68,.83), (.24,.23,.12), gold)
oval('Brow crest', (0,-.53,1.52), (.20,.20,.18), fur)
cloth=material('Deep blue woven cloth', (.07,.09,.20))
trim=material('Antique gold trim', (.59,.34,.075))
oval('Belt', (0,.09,-.46), (.49,.35,.17), trim)
oval('Hip cloth', (0,.12,-.61), (.53,.37,.25), cloth)
def cloth_panel():
    mesh=bpy.data.meshes.new('Woven panel')
    mesh.from_pydata([(-.26,-.27,-.48),(.26,-.27,-.48),(-.22,-.34,-1.11),(.22,-.34,-1.11),(0,-.35,-1.23)],[],[(0,1,3,2),(2,3,4)])
    mesh.update(); obj=bpy.data.objects.new('Loincloth',mesh); bpy.context.collection.objects.link(obj)
    obj.data.materials.append(cloth)
cloth_panel()
oval('Buckle', (0,-.28,-.46), (.14,.08,.13), gold)
for side in [-1,1]:
    oval('Pectoral', (side*.34,-.24,.69), (.39,.21,.26), cream)
    for z in [.30,.06]:
        oval('Abdominal muscle', (side*.19,-.23,z), (.20,.115,.17), gold)
    oval('Shoulder', (side*.76,.04,.79), (.37,.38,.39), gold)
    limb('Arm', (side*.82,.03,.69), (side*1.03,-.01,.04), .26, gold)
    oval('Biceps', (side*.94,-.12,.39), (.23,.22,.32), cream)
    limb('Forearm', (side*1.03,-.01,.07), (side*1.13,-.28,-.46), .22, gold)
    limb('Bracer', (side*1.10,-.18,-.18), (side*1.15,-.30,-.43), .23, cloth)
    oval('Hand', (side*1.16,-.33,-.53), (.22,.22,.24), gold)
    for j in range(3):
        oval('Knuckle', (side*(1.02+j*.115),-.49,-.57), (.075,.11,.12), cream)
    oval('Eye rim', (side*.23,-.68,1.30), (.16,.10,.13), fur)
    oval('Eye', (side*.23,-.76,1.31), (.105,.068,.078), eye)
    oval('Ear', (side*.48,-.40,1.18), (.20,.12,.13), gold)
    oval('Nostril', (side*.12,-1.066,1.14), (.055,.026,.042), hoof)
    oval('Tooth', (side*.12,-.93,.91), (.044,.052,.08), horn)
    brow=oval('Brow', (side*.23,-.68,1.43), (.20,.10,.085), fur)
    brow.rotation_euler[1]=side*.23
    for j in range(3):
        oval('Mane tuft', (side*(.28+j*.14), .20, 1.17-j*.12), (.16,.24,.23), fur)
    curved_horn(side)
    x=side*.39
    thigh=limb('BoarLeg_%s_%s_upper' % (x,.12), (x,.12,-.60), (side*.58,-.08,-1.12), .25, gold)
    limb('BoarLeg_%s_%s_shin' % (x,.12), (side*.58,-.08,-1.12), (side*.57,.10,-1.48), .19, gold)
    for toe in [-1,1]:
        oval('BoarLeg_%s_%s_toe%s' % (x,.12,toe), (side*.57+toe*.105,-.07,-1.56), (.115,.30,.16), hoof)

scene=bpy.context.scene
scene.render.engine='BLENDER_WORKBENCH'
scene.display.shading.light='STUDIO'
scene.display.shading.color_type='MATERIAL'
scene.display.shading.show_cavity=True
scene.display.shading.cavity_type='BOTH'
scene.display.shading.show_shadows=True
scene.display.shading.show_specular_highlight=False
scene.render.film_transparent=True
scene.render.image_settings.file_format='PNG'
bpy.ops.object.camera_add(location=(0,-6,4.5))
cam=bpy.context.object
cam.rotation_euler=(Vector((0,0,0))-cam.location).to_track_quat('-Z','Y').to_euler()
cam.data.type='ORTHO'; cam.data.ortho_scale=3.25
scene.camera=cam
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(root,'tools','blender','models','minotaur.blend'),compress=True)
