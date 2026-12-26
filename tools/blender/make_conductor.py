"""Build the twin-helmeted, four-armed Conductor."""
import bpy, os, math
from mathutils import Vector

root=os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
bpy.context.preferences.filepaths.save_version=0
bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete(use_global=False)

def mat(name,c):
    m=bpy.data.materials.new(name); m.diffuse_color=(*c,1); return m
steel=mat('Weathered steel',(.26,.34,.35))
edge=mat('Pale metal edges',(.52,.59,.54))
dark=mat('Dark iron',(.065,.10,.12))
skin=mat('Blue scaled hide',(.12,.22,.23))
cloth=mat('Faded mantle',(.12,.17,.16))
glow=mat('Amber signal',(.96,.53,.10))

def oval(name,pos,scale,m):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=20,ring_count=12,location=pos)
    o=bpy.context.object; o.name=name; o.scale=scale; o.data.materials.append(m)
    for p in o.data.polygons: p.use_smooth=True
    return o

def limb(name,a,b,r,m):
    a,b=Vector(a),Vector(b)
    bpy.ops.mesh.primitive_cone_add(vertices=8,radius1=r,radius2=r*.70,depth=(b-a).length,location=(a+b)*.5)
    o=bpy.context.object; o.name=name; o.data.materials.append(m)
    o.rotation_euler=(b-a).to_track_quat('Z','Y').to_euler(); return o

def cone(name,pos,r1,r2,depth,m):
    bpy.ops.mesh.primitive_cone_add(vertices=12,radius1=r1,radius2=r2,depth=depth,location=pos)
    o=bpy.context.object; o.name=name; o.data.materials.append(m); return o

torso=cone('Torso',(0,.10,.30),.37,.62,1.03,skin)
torso.scale.y=.70
plate=cone('Breastplate',(0,-.14,.43),.28,.57,.82,steel)
plate.scale.y=.53
oval('Signal core',(0,-.42,.45),(.10,.045,.14),glow)
oval('Belt',(0,.08,-.25),(.43,.30,.11),dark)
mantle=cone('Hanging mantle',(0,.12,-.54),.54,.34,.52,cloth)
mantle.scale.y=.74
for s in [-1,1]:
    # Offset helmets make the paired heads readable from every direction.
    x=-.18 if s<0 else .36; y=-.17 if s<0 else .45
    z=1.13 if s<0 else 1.22
    oval('Neck',(x,y,z-.31),(.16,.16,.20),dark)
    cone('Helm rim',(x,y,z-.15),.26,.25,.09,edge)
    cone('Helm',(x,y,z+.06),.24,.19,.39,steel)
    cone('Helm crown',(x,y,z+.28),.19,.12,.10,steel)
    for j in [-1,0,1]:
        oval('Visor slit',(x+j*.10,y-.21,z+.06),(.025,.027,.075),dark)
    for row in [0,1]:
        # The second pair emerges behind the first.
        y=.02 if row==0 else .36
        shoulder=(s*(.49 if row==0 else .43),y,.72 if row==0 else .66)
        elbow=(s*(.80 if row==0 else 1.02),y-.02,.04 if row==0 else .78)
        hand=(s*(.96 if row==0 else 1.36),y-.22,-.64 if row==0 else .66)
        prefix='CArm_%s_%s_' % (s,row)
        pauldron=cone(prefix+'pauldron',shoulder,.32,.18,.27,steel)
        pauldron.rotation_euler[1]=s*.30
        trim=cone(prefix+'rim',(shoulder[0],shoulder[1],shoulder[2]-.13),.33,.32,.045,edge)
        trim.rotation_euler[1]=s*.30
        limb(prefix+'upper',shoulder,elbow,.13,skin)
        oval(prefix+'joint',elbow,(.12,.12,.12),dark)
        limb(prefix+'bracer',elbow,hand,.13,steel)
        oval(prefix+'hand',hand,(.12,.12,.15),dark)
        # Stylized fantasy prop silhouettes grouped with each arm.
        h=Vector(hand)
        if row==0:
            axis=Vector((s*.70,-.08,.71)).normalized()
            for label,offset,r1,r2,length,material in [
                ('grip',.02,.055,.055,.45,dark),
                ('crown',.42,.13,.20,.48,steel),
                ('cap',.70,.20,.03,.15,edge)]:
                prop=cone(prefix+label,h+axis*offset,r1,r2,length,material)
                prop.rotation_euler=axis.to_track_quat('Z','Y').to_euler()
            rotation=axis.to_track_quat('Z','Y')
            for j in range(5):
                a=2*math.pi*j/5
                radial=rotation @ Vector((math.cos(a),math.sin(a),0))
                oval(prefix+'stud',h+axis*.44+radial*.17,(.065,.065,.085),edge)
        else:
            limb(prefix+'grip',h-Vector((0,0,.18)),h+Vector((0,0,.18)),.055,dark)
            verts=[]; faces=[]
            for j in range(13):
                t=j/12; x=s*(.04+.40*t); z=.13+.83*t
                width=.12*math.sin(math.pi*t)+.008
                verts.extend([tuple(h+Vector((x,-.04,z-width))),tuple(h+Vector((x,-.06,z+width)))])
                if j: faces.append((2*j-2,2*j-1,2*j+1,2*j))
            mesh=bpy.data.meshes.new('Crescent silhouette'); mesh.from_pydata(verts,[],faces); mesh.update()
            prop=bpy.data.objects.new(prefix+'crescent',mesh); bpy.context.collection.objects.link(prop)
            prop.data.materials.append(edge)
    x=s*.27
    limb('BoarLeg_%s_%s_thigh' % (x,.1),(x,.1,-.36),(s*.36,-.07,-.88),.19,steel)
    limb('BoarLeg_%s_%s_shin' % (x,.1),(s*.36,-.07,-.88),(s*.37,.03,-1.28),.15,steel)
    oval('BoarLeg_%s_%s_foot' % (x,.1),(s*.37,-.10,-1.33),(.17,.28,.14),dark)

scene=bpy.context.scene
scene.render.engine='BLENDER_WORKBENCH'; scene.display.shading.color_type='MATERIAL'
scene.render.film_transparent=True; scene.render.image_settings.file_format='PNG'
bpy.ops.object.camera_add(location=(0,-6,3.6))
cam=bpy.context.object; cam.rotation_euler=(Vector((0,0,0))-cam.location).to_track_quat('-Z','Y').to_euler()
cam.data.type='ORTHO'; cam.data.ortho_scale=4.5; scene.camera=cam
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(root,'tools','blender','models','conductor.blend'),compress=True)
