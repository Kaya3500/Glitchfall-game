"""Build the Killer Mantis model for directional animation."""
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

green=material('Leaf green shell',(.42,.65,.07))
light=material('Lime shell edges',(.68,.79,.15))
dark=material('Deep olive joints',(.11,.19,.025))
belly=material('Pale segmented abdomen',(.64,.40,.50))
pink=material('Rose compound eyes',(.96,.12,.25))
glint=material('Eye highlights',(.99,.80,.76))

def oval(name, pos, scale, mat):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=20,ring_count=12,location=pos)
    o=bpy.context.object; o.name=name; o.scale=scale; o.data.materials.append(mat)
    for p in o.data.polygons: p.use_smooth=True
    return o

def segment(name, a, b, radius, mat, width=1):
    a,b=Vector(a),Vector(b)
    length=(b-a).length
    verts=[]; faces=[]; count=6
    for i,(z,r) in enumerate([(0,.42),(.18,1),(.66,.82),(1,.24)]):
        for j in range(count):
            angle=2*math.pi*j/count
            verts.append((radius*r*math.cos(angle),radius*r*width*math.sin(angle),(z-.5)*length))
            if i:
                p=(i-1)*count+j; q=(i-1)*count+(j+1)%count
                faces.append((p,q,q+count,p+count))
    faces.extend([tuple(range(count-1,-1,-1)),tuple(range(3*count,4*count))])
    mesh=bpy.data.meshes.new(name); mesh.from_pydata(verts,[],faces); mesh.update()
    o=bpy.data.objects.new(name,mesh); bpy.context.collection.objects.link(o)
    o.location=(a+b)*.5; o.data.materials.append(mat)
    o.rotation_euler=(b-a).to_track_quat('Z','Y').to_euler()
    return o

oval('Abdomen', (0,.48,-.23), (.38,.79,.34), green)
for j in range(4):
    oval('Abdomen plate', (0,.16+j*.21,-.40+j*.025), (.33-j*.035,.17,.18-j*.018), belly)
segment('Thorax', (0,.18,-.12), (0,-.31,.70), .23, green)
oval('Chest', (0,-.32,.58), (.35,.23,.34), green)
segment('Neck', (0,-.33,.68), (0,-.47,.94), .16, dark)
oval('Head', (0,-.52,1.02), (.48,.31,.27), green)
oval('Jaw', (0,-.68,.89), (.30,.19,.13), light)
for s in [-1,1]:
    oval('Eye rim', (s*.35,-.68,1.10), (.19,.16,.18), dark)
    oval('Eye', (s*.38,-.76,1.12), (.15,.13,.15), pink)
    oval('Eye glint', (s*.40,-.86,1.18), (.049,.038,.048), glint)
    segment('Antenna', (s*.19,-.50,1.20), (s*.35,-.42,1.55), .027, dark)
    segment('Antenna tip', (s*.35,-.42,1.55), (s*.54,-.33,1.74), .021, green)
    # Two pairs of long walking legs.
    for y in [.10,.66]:
        hip=(s*.24,y,-.20); knee=(s*.91,y+.08,.13); ankle=(s*1.12,y+.02,-.74)
        segment('MantisLeg_%s_%s_hip' % (s,y),hip,knee,.095,green)
        oval('MantisLeg_%s_%s_joint' % (s,y),knee,(.10,.10,.10),dark)
        segment('MantisLeg_%s_%s_shin' % (s,y),knee,ankle,.072,light)
        segment('MantisLeg_%s_%s_foot' % (s,y),ankle,(s*1.20,y-.16,-.79),.055,dark)
    # Folded grasping forelimbs.
    shoulder=(s*.25,-.32,.64); elbow=(s*.68,-.50,.24); wrist=(s*.72,-.83,.66)
    segment('MantisArm_%s_upper' % s,shoulder,elbow,.10,green)
    oval('MantisArm_%s_joint' % s,elbow,(.11,.11,.11),dark)
    segment('MantisArm_%s_fore' % s,elbow,wrist,.17,light,.72)
    segment('MantisArm_%s_tip' % s,wrist,(s*.48,-.98,.28),.075,dark)

scene=bpy.context.scene
scene.render.engine='BLENDER_WORKBENCH'
scene.display.shading.light='STUDIO'; scene.display.shading.color_type='MATERIAL'
scene.render.film_transparent=True; scene.render.image_settings.file_format='PNG'
bpy.ops.object.camera_add(location=(0,-6,4.5))
cam=bpy.context.object
cam.rotation_euler=(Vector((0,0,0))-cam.location).to_track_quat('-Z','Y').to_euler()
cam.data.type='ORTHO'; cam.data.ortho_scale=5
scene.camera=cam
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(root,'tools','blender','models','mantis.blend'),compress=True)
