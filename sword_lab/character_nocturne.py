import bpy, math
from mathutils import Vector
from pathlib import Path
import numpy as np
import tempfile

out = Path(__file__).resolve().parent / "nocturne"
out.mkdir(exist_ok=True)
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)

def mat(n,c,metal=0):
    m=bpy.data.materials.new(n)
    m.diffuse_color=(*c,1)
    m.use_nodes=True
    p=m.node_tree.nodes.get("Principled BSDF")
    p.inputs["Base Color"].default_value=(*c,1)
    p.inputs["Metallic"].default_value=metal
    p.inputs["Roughness"].default_value=.65
    return m
coat=mat("Obsidian leather",(.024,.029,.040))
panel=mat("Coat panels",(.037,.045,.057))
trim=mat("Brushed silver",(.29,.34,.39),.65)
cloth=mat("Charcoal weave",(.018,.021,.029))
hair=mat("Ink black hair",(.015,.020,.029))
shine=mat("Hair highlights",(.043,.052,.068))
skin=mat("Warm skin",(.66,.39,.27))
eye=mat("Eyes",(.035,.058,.075))
root=bpy.data.objects.new("Character",None)
bpy.context.collection.objects.link(root)

def group(n,loc,parent):
    o=bpy.data.objects.new(n,None)
    bpy.context.collection.objects.link(o)
    o.parent=parent
    o.location=loc
    return o

def box(n,loc,scale,m,parent=root):
    bpy.ops.mesh.primitive_cube_add(size=2)
    o=bpy.context.object
    o.name=n
    o.parent=parent
    o.location=loc
    o.scale=scale
    o.data.materials.append(m)
    b=o.modifiers.new("Soft edge","BEVEL")
    b.width=.12
    b.segments=2
    o.modifiers.new("Normals","WEIGHTED_NORMAL")
    return o

def oval(n,loc,scale,m,parent=root):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=16,ring_count=10)
    o=bpy.context.object
    o.name=n
    o.parent=parent
    o.location=loc
    o.scale=scale
    o.data.materials.append(m)
    for f in o.data.polygons: f.use_smooth=True
    return o

def mesh(n,verts,faces,m,parent=root):
    data=bpy.data.meshes.new(n)
    data.from_pydata(verts,[],faces)
    data.update()
    o=bpy.data.objects.new(n,data)
    bpy.context.collection.objects.link(o)
    o.parent=parent
    o.data.materials.append(m)
    return o

def line(n,a,b,r,m,parent=root):
    a,b=Vector(a),Vector(b)
    bpy.ops.mesh.primitive_uv_sphere_add(segments=10,ring_count=6)
    o=bpy.context.object
    o.name=n
    o.parent=parent
    o.location=(a+b)/2
    o.rotation_euler=(b-a).to_track_quat("Z","Y").to_euler()
    o.scale=(r,r,(b-a).length/2+r)
    o.data.materials.append(m)

box("Body",(0,0,1.27),(.22,.14,.30),cloth)
box("Belt",(0,0,1.01),(.22,.15,.045),panel)
box("Buckle",(0,-.16,1.01),(.065,.025,.04),trim)
box("Coat back",(0,.13,1.28),(.245,.06,.29),coat)
# Open, flared coat skirt wrapping the back and sides.
verts=[]
for z,rx,ry in [(1.06,.23,.16),(.70,.30,.20),(.26,.37,.24)]:
    for i in range(13):
        a=-.20+ (math.pi+0.40)*i/12
        verts.append((rx*math.cos(a),ry*math.sin(a),z))
faces=[]
for j in range(2):
    for i in range(12):
        k=j*13+i
        faces.append((k,k+1,k+14,k+13))
mesh("Long coat tails",verts,faces,coat)
for s in [-1,1]:
    line("Coat piping",(s*.23,-.035,1.06),(s*.37,-.047,.26),.013,trim)
    box("Lapel",(s*.16,-.135,1.37),(.05,.035,.20),panel)
    line("Lapel trim",(s*.19,-.18,1.55),(s*.09,-.18,1.19),.012,trim)
    box("Collar",(s*.14,.015,1.60),(.07,.15,.10),coat)
oval("Neck",(0,0,1.58),(.085,.085,.12),skin)
oval("Face",(0,-.015,1.79),(.165,.15,.21),skin)
for s in [-1,1]:
    oval("Ear",(s*.158,0,1.79),(.037,.04,.07),skin)
    oval("Eye",(s*.066,-.151,1.80),(.040,.018,.025),eye)
    line("Brow",(s*.035,-.154,1.842),(s*.105,-.138,1.85),.012,hair)
oval("Hair crown",(0,.015,1.93),(.18,.17,.15),hair)
oval("Hair back",(0,.105,1.83),(.17,.09,.20),hair)
for i in range(7):
    x=(i-3)*.045
    o=oval("Swept fringe",(x,-.118,1.93-.018*(i%3)),(.045,.065,.105),shine if i==1 else hair)
    o.rotation_euler[1]=-.45

arms=[]
legs=[]
for s in [-1,1]:
    arm=group("Arm",(s*.245,0,1.48),root)
    arms.append(arm)
    oval("Shoulder",(0,0,-.035),(.095,.105,.11),coat,arm)
    box("Sleeve",(0,0,-.19),(.075,.085,.17),coat,arm)
    box("Cuff",(0,-.008,-.35),(.08,.09,.055),panel,arm)
    box("Cuff trim",(0,-.008,-.39),(.081,.091,.012),trim,arm)
    oval("Hand",(0,-.01,-.445),(.055,.065,.075),skin,arm)
    leg=group("Leg",(s*.115,0,1.00),root)
    legs.append(leg)
    box("Trouser",(0,0,-.24),(.09,.10,.25),cloth,leg)
    box("Boot",(0,0,-.70),(.093,.105,.22),coat,leg)
    box("Boot cuff",(0,0,-.52),(.10,.11,.05),panel,leg)
    box("Foot",(0,-.055,-.93),(.095,.17,.07),coat,leg)
line("Chest strap",(-.18,-.172,1.45),(.16,-.172,1.22),.028,panel)
oval("Clasp",(0,-.19,1.34),(.045,.025,.045),trim)

def aim(o,p):
    o.rotation_euler=(Vector(p)-o.location).to_track_quat("-Z","Y").to_euler()
bpy.ops.object.camera_add(location=(3,-6,3.6))
cam=bpy.context.object
aim(cam,(0,0,1.04))
cam.data.type="ORTHO"
cam.data.ortho_scale=2.48
bpy.context.scene.camera=cam
for pos,power,color in [((-3,-4,5),480,(.75,.85,1)),((3,-2,4),350,(1,.8,.65)),((0,3,4),550,(.6,.75,1))]:
    bpy.ops.object.light_add(type="AREA",location=pos)
    o=bpy.context.object
    o.data.energy=power
    o.data.color=color
    o.data.size=4
    aim(o,(0,0,1))
sc=bpy.context.scene
sc.render.engine="BLENDER_EEVEE"
sc.render.resolution_x=128
sc.render.resolution_y=128
sc.render.resolution_percentage=100
sc.render.film_transparent=True
sc.render.image_settings.file_format="PNG"
sc.render.image_settings.color_mode="RGBA"
sc.view_settings.view_transform="Standard"
bpy.ops.wm.save_as_mainfile(filepath=str(out/"character.blend"))
temp = out
for mode in ["idle","run"]:
    pixels=np.zeros((128,128*16,4),dtype=np.float32)
    for direction in range(4):
        for frame in range(4):
            root.rotation_euler[2]=[math.pi/2,0,-math.pi/2,math.pi][direction]
            phase=frame*math.pi/2
            amp=.58 if mode=="run" else .025
            for idx in range(2):
                swing=math.sin(phase)*(1 if idx==0 else -1)*amp
                legs[idx].rotation_euler[0]=swing
                arms[idx].rotation_euler[0]=-swing*.7
            root.location.z=.025*abs(math.sin(phase)) if mode=="run" else 0
            sc.render.filepath=str(temp/"frame_tmp.png")
            bpy.ops.render.render(write_still=True)
            frame_img=bpy.data.images.load(sc.render.filepath,check_existing=False)
            buf=np.empty(128*128*4,dtype=np.float32)
            frame_img.pixels.foreach_get(buf)
            bpy.data.images.remove(frame_img)
            k=direction*4+frame
            pixels[:,k*128:(k+1)*128,:]=buf.reshape(128,128,4)
    im=bpy.data.images.new(mode,width=2048,height=128,alpha=True)
    im.pixels.foreach_set(pixels.ravel())
    im.filepath_raw=str(out/(mode+".png"))
    im.file_format="PNG"
    im.save()
