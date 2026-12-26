"""Build the Bulwark Orc from the reference's broad, heavy silhouette."""
import bpy
import os
import math
from mathutils import Vector

root=os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
bpy.context.preferences.filepaths.save_version=0
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)

def material(name, rgb):
    m=bpy.data.materials.new(name); m.diffuse_color=(*rgb,1); return m

hide=material('Umber fur',(.19,.105,.069))
muscle=material('Brown fur highlights',(.26,.15,.10))
fur=material('Dark mane',(.078,.042,.030))
face=material('Ash brown skin',(.40,.27,.23))
belly=material('Weathered grey cloth',(.36,.34,.28))
ivory=material('Ivory tusks',(.86,.76,.56))
eye=material('Crimson eyes',(.99,.035,.065))
cloth=material('Dark leather',(.12,.065,.035))

def oval(name, pos, scale, mat):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=24,ring_count=16,location=pos)
    o=bpy.context.object; o.name=name; o.scale=scale; o.data.materials.append(mat)
    for p in o.data.polygons: p.use_smooth=True
    return o

def limb(name,a,b,r,mat):
    a,b=Vector(a),Vector(b)
    o=oval(name,(a+b)*.5,(r,r*.90,(b-a).length*.5+r*.55),mat)
    o.rotation_euler=(b-a).to_track_quat('Z','Y').to_euler()
    return o

def tusk(s):
    verts=[]; faces=[]
    for i in range(13):
        t=i/12; r=.105*(1-t)**.8+.002
        c=Vector((s*(.24+.11*t),-.79-.10*math.sin(t*math.pi),.81+.34*t))
        for j in range(10):
            a=2*math.pi*j/10; verts.append(tuple(c+Vector((r*math.cos(a),r*math.sin(a),0))))
            if i:
                p=(i-1)*10+j; q=(i-1)*10+(j+1)%10; faces.append((p,q,q+10,p+10))
    mesh=bpy.data.meshes.new('Tusk'); mesh.from_pydata(verts,[],faces); mesh.update()
    o=bpy.data.objects.new('Tusk',mesh); bpy.context.collection.objects.link(o); o.data.materials.append(ivory)
    for p in mesh.polygons: p.use_smooth=True

oval('Broad torso',(0,.10,.12),(.78,.44,.88),hide)
oval('Upper back',(0,.12,.65),(.83,.43,.43),hide)
oval('Neck',(0,-.20,.77),(.40,.35,.34),fur)
oval('Head',(0,-.43,1.03),(.40,.36,.43),face)
oval('Jaw',(0,-.57,.78),(.34,.28,.22),face)
oval('Nose',(0,-.77,.98),(.23,.19,.16),face)
oval('Hair',(0,-.30,1.30),(.40,.34,.15),fur)
oval('Beard',(0,-.48,.71),(.32,.24,.25),fur)
for j in range(5):
    x=(j-2)*.13
    bpy.ops.mesh.primitive_cone_add(vertices=5,radius1=.16,radius2=0,depth=.38,location=(x,-.23,1.43))
    tuft=bpy.context.object; tuft.name='Hair tuft'; tuft.rotation_euler[0]=-.40
    tuft.data.materials.append(fur)
for s in [-1,1]:
    oval('Pectoral',(s*.37,-.24,.52),(.42,.25,.30),muscle)
    oval('Shoulder',(s*.79,.02,.57),(.42,.43,.44),hide)
    limb('Arm',(s*.84,.02,.51),(s*1.09,.01,-.09),.28,hide)
    limb('Forearm',(s*1.09,.01,-.09),(s*1.22,-.20,-.70),.235,hide)
    oval('Hand',(s*1.23,-.25,-.81),(.20,.19,.25),face)
    for j in range(3):
        oval('Knuckle',(s*(1.08+j*.11),-.39,-.90),(.067,.085,.15),face)
    mesh=bpy.data.meshes.new('Pointed ear')
    mesh.from_pydata([(s*.32,-.42,.99),(s*.43,-.47,.98),(s*.67,-.39,1.39),
                     (s*.42,-.50,1.15),(s*.43,-.34,1.10)],[],
                    [(0,1,3),(1,2,3),(2,0,3),(0,4,1),(1,4,2),(2,4,0)])
    mesh.update(); ear=bpy.data.objects.new('Pointed ear',mesh)
    bpy.context.collection.objects.link(ear); ear.data.materials.append(face)
    oval('Eye rim',(s*.23,-.70,1.12),(.17,.11,.13),fur)
    oval('Eye',(s*.23,-.79,1.13),(.105,.07,.075),eye)
    brow=oval('Brow',(s*.22,-.71,1.25),(.23,.11,.10),fur)
    brow.rotation_euler[1]=s*.26
    tusk(s)
    x=s*.39
    limb('BoarLeg_%s_%s_thigh' % (x,.10),(x,.10,-.49),(s*.48,-.06,-.91),.26,hide)
    limb('BoarLeg_%s_%s_shin' % (x,.10),(s*.48,-.06,-.91),(s*.50,.02,-1.59),.20,hide)
    oval('BoarLeg_%s_%s_foot' % (x,.10),(s*.50,-.13,-1.64),(.24,.34,.16),face)
    for j in range(4):
        oval('BoarLeg_%s_%s_toe%d' % (x,.10,j),(s*(.33+j*.11),-.39,-1.66),(.067,.14,.095),face)
    for j in range(3):
        bpy.ops.mesh.primitive_cone_add(vertices=5,radius1=.13,radius2=0,depth=.30,
                                       location=(s*(.76+j*.12),.08,.88-j*.07))
        tuft=bpy.context.object; tuft.name='Shoulder tuft'; tuft.rotation_euler[1]=s*.75
        tuft.data.materials.append(muscle)
        bpy.ops.mesh.primitive_cone_add(vertices=5,radius1=.10,radius2=0,depth=.26,
                                       location=(s*(1.06+j*.07),-.08,-.40-j*.10))
        tuft=bpy.context.object; tuft.name='Forearm tuft'; tuft.rotation_euler[0]=math.pi
        tuft.data.materials.append(hide)

# A slanted, ragged tunic wraps around the torso and hips.
def tunic():
    verts=[]; faces=[]; count=32
    for ring in range(5):
        for j in range(count):
            a=2*math.pi*j/count
            top=.29-.64*math.cos(a)
            bottom=-.76-.09*(j%3==0)-.06*(j%5==0)
            t=ring/4; z=bottom*(1-t)+top*t
            w=.70*(1-t)+.85*t; d=.48*(1-t)+.55*t
            verts.append((w*math.cos(a),.10+d*math.sin(a),z))
            if ring:
                p=(ring-1)*count+j; q=(ring-1)*count+(j+1)%count
                faces.append((p,q,q+count,p+count))
    mesh=bpy.data.meshes.new('Ragged tunic'); mesh.from_pydata(verts,[],faces); mesh.update()
    o=bpy.data.objects.new('Ragged tunic',mesh); bpy.context.collection.objects.link(o); o.data.materials.append(belly)
    for p in mesh.polygons: p.use_smooth=True
tunic()
oval('Belt',(0,.09,-.43),(.66,.45,.13),cloth)
oval('Belt buckle',(0,-.38,-.43),(.15,.07,.11),ivory)

# A stylized handheld prop for the Orc's silhouette.
prop=material('Dark forged prop',(.12,.14,.17))
wrap=material('Worn grip',(.23,.12,.065))
grip=Vector((-1.23,-.25,-.81))
axis=Vector((-.48,-.12,.88)).normalized()
def prop_piece(name, center, bottom, top, depth, mat, vertices=8):
    bpy.ops.mesh.primitive_cone_add(vertices=vertices, radius1=bottom, radius2=top,
                                   depth=depth, location=center)
    obj=bpy.context.object; obj.name='Club '+name
    obj.rotation_euler=axis.to_track_quat('Z','Y').to_euler()
    obj.data.materials.append(mat)
prop_piece('grip',grip,.075,.075,.72,wrap)
prop_piece('pommel',grip-axis*.38,.11,.09,.12,prop)
prop_piece('collar',grip+axis*.37,.12,.12,.12,prop)
prop_piece('head',grip+axis*.72,.19,.25,.55,prop,6)
prop_piece('cap',grip+axis*1.02,.25,.12,.14,prop,6)
basis=axis.to_track_quat('Z','Y')
for j in range(6):
    angle=2*math.pi*j/6
    radial=basis @ Vector((math.cos(angle),math.sin(angle),0))
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1,radius=.095,
                                        location=grip+axis*.77+radial*.23)
    obj=bpy.context.object; obj.name='Club stud'; obj.data.materials.append(prop)

scene=bpy.context.scene
scene.render.engine='BLENDER_WORKBENCH'; scene.display.shading.color_type='MATERIAL'
scene.render.film_transparent=True; scene.render.image_settings.file_format='PNG'
bpy.ops.object.camera_add(location=(0,-6,3.6))
cam=bpy.context.object
cam.rotation_euler=(Vector((0,0,0))-cam.location).to_track_quat('-Z','Y').to_euler()
cam.data.type='ORTHO'; cam.data.ortho_scale=4.9; scene.camera=cam
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(root,'tools','blender','models','orc.blend'),compress=True)
