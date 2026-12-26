"""Create the hooded Wraith's visual model for directional sprite rendering."""
import bpy
import math
import os
from mathutils import Vector

root=os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
bpy.context.preferences.filepaths.save_version=0
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)

def material(name, rgb):
    m=bpy.data.materials.new(name); m.diffuse_color=(*rgb,1); return m

robe=material('Midnight blue fabric',(.09,.15,.23))
fold=material('Blue grey folds',(.16,.23,.32))
trim=material('Silver embroidery',(.42,.55,.64))
inner=material('Hood darkness',(.018,.023,.040))
glove=material('Dark gloves',(.055,.07,.10))
metal=material('Weathered silver',(.38,.47,.54))
rim=material('Antique trim',(.28,.23,.15))

def mesh_object(name, verts, faces, mat):
    mesh=bpy.data.meshes.new(name); mesh.from_pydata(verts,[],faces); mesh.update()
    obj=bpy.data.objects.new(name,mesh); bpy.context.collection.objects.link(obj)
    obj.data.materials.append(mat); return obj

def oval(name, pos, scale, mat):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=20,ring_count=12,location=pos)
    o=bpy.context.object; o.name=name; o.scale=scale; o.data.materials.append(mat)
    for p in o.data.polygons: p.use_smooth=True
    return o

def limb(name,a,b,r,mat):
    a,b=Vector(a),Vector(b)
    o=oval(name,(a+b)*.5,(r,r,(b-a).length*.5+r*.35),mat)
    o.rotation_euler=(b-a).to_track_quat('Z','Y').to_euler(); return o

def robe_surface(name, rings, mat, gap=0):
    verts=[]; faces=[]; n=40
    for i,(z,w,d) in enumerate(rings):
        for j in range(n+1):
            a=-math.pi/2+gap+(2*math.pi-2*gap)*j/n
            pleat=1+.065*math.cos(10*a)
            hem=.09*math.cos(7*a) if i==0 else 0
            verts.append((w*math.cos(a)*pleat,.08+d*math.sin(a)*pleat,z+hem))
            if i and j:
                p=i*(n+1)+j; faces.append((p-n-2,p-n-1,p,p-1))
    return mesh_object(name,verts,faces,mat)

robe_surface('Inner robe',[(-1.55,.68,.43),(-.70,.47,.32),(.1,.35,.26),(.73,.53,.30)],inner)
robe_surface('Outer robe',[(-1.58,.82,.51),(-.9,.63,.41),(-.25,.41,.30),(.35,.43,.31),(.75,.58,.34)],robe,.32)
robe_surface('Shoulder mantle',[(.43,.67,.39),(.67,.60,.36),(.86,.35,.29)],fold)

# Hollow hood, with a pointed crown and a recessed face opening.
verts=[]; faces=[]; n=32
for i,(y,w,h,z) in enumerate([(-.43,.31,.40,1.10),(-.20,.37,.49,1.12),(.12,.27,.36,1.10),(.28,.10,.16,1.05)]):
    for j in range(n):
        a=2*math.pi*j/n
        crown=max(0,math.sin(a))**6
        verts.append((w*math.cos(a),y,z+h*math.sin(a)+.10*crown))
        if i:
            p=(i-1)*n+j; q=(i-1)*n+(j+1)%n; faces.append((p,q,q+n,p+n))
mesh_object('Pointed hood',verts,faces,robe)
oval('Shadow inside hood',(0,-.18,1.09),(.28,.14,.38),inner)
for j in range(32):
    a=2*math.pi*j/32; b=2*math.pi*(j+1)/32
    limb('Hood trim',(.31*math.cos(a),-.435,1.10+.40*math.sin(a)+.10*max(0,math.sin(a))**6),
         (.31*math.cos(b),-.435,1.10+.40*math.sin(b)+.10*max(0,math.sin(b))**6),.018,trim)
for s in [-1,1]:
    limb('Sleeve',(s*.47,.02,.63),(s*.70,-.03,.15),.19,robe)
    limb('Bracer',(s*.70,-.03,.15),(s*.78,-.25,-.23),.12,glove)
    oval('Gloved hand',(s*.78,-.27,-.27),(.12,.13,.16),glove)
    for j in range(3):
        limb('Robe embroidery',(s*(.17+j*.10),-.40,-1.42+j*.11),
             (s*(.19+j*.10),-.37,-1.21+j*.11),.015,trim)

# Decorative sword and shield silhouettes, attached to the hands.
blade=mesh_object('Sword blade',[(.79,-.28,-.20),(.88,-.28,-.20),(.84,-.33,-.20),
                              (1.20,-.30,.75),(1.11,-.30,.72)],
                  [(0,1,2),(0,2,3,4),(2,1,3),(0,4,3,1)],metal)
limb('Sword grip',(.72,-.27,-.41),(.84,-.28,-.16),.055,glove)
limb('Sword guard',(.66,-.28,-.15),(1.00,-.28,-.22),.045,rim)
oval('Sword pommel',(.72,-.27,-.41),(.075,.075,.075),rim)
for name,y,r,mat in [('Shield rim',-.33,.37,rim),('Shield face',-.40,.32,metal),('Shield boss',-.49,.11,trim)]:
    oval(name,(-.80,y,-.12),(r,.075,r),mat)

scene=bpy.context.scene
scene.render.engine='BLENDER_WORKBENCH'; scene.display.shading.color_type='MATERIAL'
scene.render.film_transparent=True; scene.render.image_settings.file_format='PNG'
bpy.ops.object.camera_add(location=(0,-6,3.6))
cam=bpy.context.object; cam.rotation_euler=(Vector((0,0,0))-cam.location).to_track_quat('-Z','Y').to_euler()
cam.data.type='ORTHO'; cam.data.ortho_scale=4.7; scene.camera=cam
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(root,'tools','blender','models','wraith.blend'),compress=True)
