import bpy, math, os
from mathutils import Vector
bpy.context.preferences.filepaths.save_version=0

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "assets", "enemies")
os.makedirs(OUT, exist_ok=True)
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
def material(name, rgb):
    m=bpy.data.materials.new(name)
    m.diffuse_color=(*rgb,1)
    return m
dark=material("Obsidian",(.055,.035,.10))
metal=material("Armor",(.20,.17,.29))
palette={
"crawler":(.56,.20,.85),"rusher":(1,.32,.07),"striker":(.95,.08,.25),
"bulwark":(.17,.35,.95),"spitter":(.55,.85,.10),"wraith":(.05,.85,.78),
"conductor":(1,.67,.12),"glitchling":(.85,.20,.72),"elite":(1,.54,.12),
"guardian":(.65,.12,.92)}
def finish(obj, mat):
    obj.data.materials.append(mat)
    return obj
def ico(loc, scale, mat, sub=1):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=sub, radius=1, location=loc)
    o=bpy.context.object
    o.scale=scale
    return finish(o,mat)
def crystal(loc, scale, mat, tilt=0):
    bpy.ops.mesh.primitive_cone_add(vertices=5, radius1=1, radius2=0, depth=2, location=loc)
    o=bpy.context.object
    o.scale=scale
    o.rotation_euler[1]=tilt
    return finish(o,mat)
def ring(loc, radius, mat, rot=(0,0,0)):
    bpy.ops.mesh.primitive_torus_add(major_radius=radius, minor_radius=.055, major_segments=20, minor_segments=5, location=loc, rotation=rot)
    finish(bpy.context.object,mat)
def curved_tusk(side, mat):
    verts=[]; faces=[]
    for i in range(13):
        t=i/12
        center=Vector((side*(.43+.15*t),-.94-.15*math.sin(math.pi*t),-.38+.53*t))
        radius=.115*(1-t)**.75+.002
        for j in range(10):
            a=2*math.pi*j/10
            verts.append(tuple(center+Vector((radius*math.cos(a),radius*math.sin(a),0))))
        if i:
            for j in range(10):
                a=(i-1)*10+j; b=(i-1)*10+(j+1)%10
                faces.append((a,b,b+10,a+10))
    mesh=bpy.data.meshes.new('Curved tusk'); mesh.from_pydata(verts,[],faces); mesh.update()
    obj=bpy.data.objects.new('Curved tusk',mesh); bpy.context.collection.objects.link(obj); finish(obj,mat)
    for p in mesh.polygons: p.use_smooth=True
scene=bpy.context.scene
scene.render.engine="CYCLES" if False else "BLENDER_WORKBENCH"
scene.display.shading.light="STUDIO"
scene.display.shading.color_type="MATERIAL"
scene.display.shading.show_cavity=True
scene.display.shading.cavity_type="BOTH"
scene.display.shading.curvature_ridge_factor=1.5
scene.display.shading.show_shadows=True
scene.display.shading.show_specular_highlight=True
scene.render.resolution_x=192
scene.render.resolution_y=192
scene.render.resolution_percentage=100
scene.render.image_settings.file_format="PNG"
scene.render.film_transparent=True
bpy.ops.object.camera_add(location=(0,-6,4.5))
cam=bpy.context.object
cam.rotation_euler=(Vector((0,0,0))-cam.location).to_track_quat('-Z','Y').to_euler()
cam.data.type="ORTHO"
scene.camera=cam
import sys
selected = set(sys.argv[sys.argv.index('--')+1:]) if '--' in sys.argv else set()
for role,rgb in palette.items():
    if selected and role not in selected: continue
    for o in list(bpy.data.objects):
        if o != cam: bpy.data.objects.remove(o,do_unlink=True)
    glow=material(role,rgb)
    if role=="rusher":
        hide=material("Boar midnight indigo hide",(.14,.115,.30))
        ridge=material("Boar dark violet bristles",(.065,.045,.15))
        fur=material("Blue violet fur tips",(.20,.16,.38))
        hoof=material("Hooves and snout",(.055,.045,.10))
        ivory=material("Pale ivory tusks",(.95,.78,.54))
        eye=material("Frenzy crimson eyes",(1,.025,.065))
        ico((0,.18,.02),(.72,.91,.59),hide,3)
        ico((0,-.18,.20),(.69,.63,.60),hide,3)
        ico((0,-.57,-.10),(.53,.57,.43),hide,3)
        ico((0,-.91,-.25),(.38,.32,.24),hoof,2)
        for x in [-.48,.48]:
            for y in [-.43,.60]:
                leg=ico((x,y,-.43),(.22,.25,.32),hide,2)
                leg.name='BoarLeg_%s_%s_upper' % (x,y)
                foot=ico((x,y-.04,-.68),(.19,.23,.14),hoof,2)
                foot.name='BoarLeg_%s_%s_hoof' % (x,y)
            ear=ico((x*1.28,-.47,.35),(.20,.13,.28),ridge,2)
            ear.rotation_euler[1]= -0.6 if x<0 else 0.6
            ico((x*.74,-.84,.12),(.16,.10,.12),ridge,2)
            eye_obj=ico((x*.74,-.92,.14),(.115,.075,.085),eye,2)
            eye_obj.rotation_euler[1]=-.25 if x<0 else .25
            curved_tusk(-1 if x<0 else 1,ivory)
        for y in [-.43,-.17,.10,.37,.63]:
            crystal((0,y,.61),(.16,.25,.28),ridge)
            for side in [-1,1]:
                tuft=crystal((side*.20,y+.03,.58),(.12,.21,.22),fur)
                tuft.rotation_euler[0]=-.40
        # Small overlapping tufts break up the forehead and shoulder outline.
        for side in [-1,1]:
            for y,z in [(-.62,.25),(-.42,.43),(-.18,.46),(.08,.42),(.34,.35)]:
                tuft=crystal((side*.48,y,z),(.12,.20,.22),ridge,side*.55)
                tuft.rotation_euler[0]=-.30
        for x in [-.14,.14]:
            ico((x,-1.19,-.23),(.075,.035,.055),ridge,2)
        for obj in bpy.context.scene.objects:
            if obj.type=='MESH':
                for p in obj.data.polygons: p.use_smooth=True
    elif role=="crawler":
        ico((0,0,0),(.72,.65,.46),metal,2)
        for x in [-.5,.5]:
            for y in [-.4,.25,.65]:
                ico((x*1.5,y,-.28),(.22,.30,.22),dark)
        crystal((0,.1,.48),(.23,.23,.35),glow)
    elif role=="glitchling":
        ico((0,0,0),(.55,.55,.55),glow)
        for x in [-.4,.4]: crystal((x,0,.45),(.13,.13,.24),dark)
    elif role=="bulwark":
        ico((0,0,0),(.85,.68,.65),metal,2)
        ico((0,-.55,.1),(.85,.24,.64),glow)
        for x in [-.7,.7]: ico((x,.1,-.4),(.25,.5,.25),dark)
    elif role=="spitter":
        ico((0,.1,0),(.59,.62,.55),metal,2)
        ring((0,-.54,.08),.36,glow,(math.pi/2,0,0))
        ico((0,-.55,.08),(.22,.12,.22),dark)
        for x in [-.5,.5]: ico((x,0,-.4),(.23,.4,.2),glow)
    elif role in ["wraith","conductor"]:
        ico((0,0,0),(.42,.42,.60),glow)
        ring((0,0,.05),.72,metal,(.6,.3,0))
        if role=="conductor":
            ring((0,0,.55),.38,glow)
            crystal((0,0,.82),(.16,.16,.28),glow)
        else:
            for x in [-.65,.65]: crystal((x,.1,0),(.17,.22,.55),glow,x)
    else:
        ico((0,0,0),(.52,.49,.68),metal,2)
        ico((0,-.32,.35),(.40,.27,.32),glow)
        for x in [-.62,.62]:
            ico((x,0,.05),(.23,.36,.38),glow)
            ico((x*.55,0,-.58),(.23,.36,.25),dark)
        if role in ["elite","guardian"]:
            for x in [-.35,0,.35]:
                crystal((x,.08,.72),(.15,.15,.33),glow,x)
        if role=="rusher":
            for x in [-.55,.55]: crystal((x,.4,.2),(.18,.33,.45),glow)
    if role!="rusher":
        ico((-.19,-.53,.19),(.12,.09,.11),glow)
        ico((.19,-.53,.19),(.12,.09,.11),glow)
    cam.data.ortho_scale=2.65 if role!="guardian" else 2.9
    models=os.path.join(ROOT,"tools","blender","models")
    os.makedirs(models,exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(models,role+".blend"), compress=True)
    scene.render.filepath=os.path.join(OUT,role+".png")
    bpy.ops.render.render(write_still=True)
print("Enemy renders complete")
