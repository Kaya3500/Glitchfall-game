import bpy, math, os
from mathutils import Vector

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "duelist_out")
os.makedirs(OUT, exist_ok=True)
PAL = {"ink":"0F0C1B", "dark":"25183A", "purple":"482D6E", "bright":"7A42C4", "armor":"283044", "steel":"51607A", "edge":"8DA0BF", "cyan":"00F0FF", "mint":"A1FFE8", "gold":"FFB703"}
def rgba(h):
    return tuple(int(h[i:i+2],16)/255 for i in (0,2,4))+(1,)

bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete(use_global=False)
scene=bpy.context.scene
scene.render.engine='BLENDER_EEVEE'
scene.eevee.taa_render_samples=1
scene.render.resolution_x=64; scene.render.resolution_y=64; scene.render.resolution_percentage=100
scene.render.image_settings.file_format='PNG'; scene.render.image_settings.color_mode='RGBA'; scene.render.film_transparent=True
scene.render.filter_size=0.01
scene.view_settings.view_transform='Standard'; scene.view_settings.look='None'; scene.view_settings.exposure=0; scene.view_settings.gamma=1
scene.world.color=(0,0,0)

def mat(name,h,emission=False):
    m=bpy.data.materials.new(name); m.diffuse_color=rgba(h); m.use_nodes=True
    n=m.node_tree.nodes; n.clear(); l=m.node_tree.links
    out=n.new('ShaderNodeOutputMaterial')
    if emission:
        e=n.new('ShaderNodeEmission'); e.inputs['Color'].default_value=rgba(h); e.inputs['Strength'].default_value=2.0; l.new(e.outputs[0],out.inputs['Surface'])
    else:
        d=n.new('ShaderNodeBsdfDiffuse'); d.inputs['Color'].default_value=rgba(h); d.inputs['Roughness'].default_value=0
        s=n.new('ShaderNodeShaderToRGB'); r=n.new('ShaderNodeValToRGB'); r.color_ramp.interpolation='CONSTANT'
        r.color_ramp.elements.remove(r.color_ramp.elements[1]); e0=r.color_ramp.elements[0]; e0.position=0.18; e0.color=rgba(PAL['ink'])
        for pos,key in ((0.4,'dark'),(0.62,'purple'),(0.82,h)):
            e=r.color_ramp.elements.new(pos); e.color=rgba(PAL[key] if key in PAL else key)
        em=n.new('ShaderNodeEmission'); l.new(d.outputs[0],s.inputs[0]); l.new(s.outputs[0],r.inputs[0]); l.new(r.outputs[0],em.inputs[0]); l.new(em.outputs[0],out.inputs['Surface'])
    return m
M={k:mat(k,v,k in ('cyan','mint','gold')) for k,v in PAL.items()}

def assign(o,m): o.data.materials.append(M[m]); return o
def cube(name,loc,scale,m,bevel=0):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc); o=bpy.context.object; o.name=name; o.dimensions=scale; bpy.ops.object.transform_apply(location=False,rotation=False,scale=True); assign(o,m)
    if bevel:
        mod=o.modifiers.new('small_facets','BEVEL'); mod.width=bevel; mod.segments=1
        o.modifiers.new('weighted_normals','WEIGHTED_NORMAL')
    return o
def ico(name,loc,scale,m,sub=1):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=sub,radius=1,location=loc); o=bpy.context.object; o.name=name; o.scale=scale; assign(o,m); return o
def beam(name,a,b,r,m,vertices=6):
    a,b=Vector(a),Vector(b); d=b-a
    bpy.ops.mesh.primitive_cone_add(vertices=vertices, radius1=r, radius2=r*.55, depth=d.length, location=(a+b)/2)
    o=bpy.context.object; o.name=name; o.rotation_mode='QUATERNION'; o.rotation_quaternion=Vector((0,0,1)).rotation_difference(d); assign(o,m); return o

bpy.ops.object.light_add(type='SUN', location=(2,-4,7)); sun=bpy.context.object; sun.data.energy=2.2; sun.rotation_euler=(math.radians(22),math.radians(-28),math.radians(-22))
bpy.ops.object.camera_add(location=(4.2,-7.8,9.0)); cam=bpy.context.object; cam.rotation_euler=(Vector((0,0,1.55))-cam.location).to_track_quat('-Z','Y').to_euler(); cam.data.type='ORTHO'; cam.data.ortho_scale=3.75; scene.camera=cam

def build(kind,i):
    for o in list(scene.objects):
        if o.type in {'MESH'} and o.name not in {'Camera','Sun'}: bpy.data.objects.remove(o,do_unlink=True)
    run=kind=='run'; phase=(i-1.5)/1.5
    bob=(0.045*math.cos(i*math.pi/2) if not run else 0.10*(1 if i%2==0 else -1))
    z=1.0+bob
    # Split, ragged hooded cloak silhouette and armored torso.
    ico('tattered cloak',(0,0.13,z+0.34),(0.47,0.28,0.78),'dark',1)
    for x,zz in ((-.34,.08),(-.1,-.02),(.18,.03),(.39,.1)):
        beam('ragged hem',(x,0.10,z+zz),(x+(.035 if x<0 else -.03),0.11,z-0.22+zz),.15,'purple',5)
    cube('chest armor',(0,-.19,z+.42),(.59,.25,.68),'steel',.06)
    cube('armor inset',(0,-.33,z+.44),(.31,.035,.39),'armor',.025)
    ico('collar',(0,-.34,z+.68),(.32,.13,.17),'edge',1)
    # Hood, shadowed face, bright eyes.
    ico('hood',(0,-.13,z+1.00),(.46,.39,.48),'purple',2)
    cube('face shadow',(0,-.49,z+1.00),(.48,.06,.28),'ink')
    for x in (-.13,.13):
        cube('glowing eye',(x,-.535,z+1.02),(.10,.035,.045),'mint')
    ico('hood peak',(0,-.31,z+1.30),(.18,.17,.15),'bright',1)
    # Shoulder plates, gauntlets, twin plasma blades.
    for side in (-1,1):
        x=side*.38
        ico('pauldron',(x,-.12,z+.66),(.21,.24,.22),'edge',1)
        elbow=(side*.62,-.2,z+.44+(phase*.08 if run else 0))
        ico('gauntlet',elbow,(.14,.14,.15),'armor',1)
        beam('arm',(x,-.16,z+.62),elbow,.12,'steel',5)
        tip=(side*(1.28 if run else 1.18),-.25,z+.65+(phase*.14 if run else 0))
        beam('plasma blade',(elbow[0],elbow[1]-.02,elbow[2]),tip,.105,'cyan',5)
        ico('blade guard',(elbow[0],elbow[1]-.04,elbow[2]),(.16,.12,.12),'mint',1)
    # Split armored legs with alternating running stride.
    for side in (-1,1):
        stride=(phase*.22*side if run else .025*math.sin(i*math.pi/2)*side)
        hip=(side*.20,0,z-.20); knee=(side*.25+stride,0,z-.53); foot=(side*.28+stride*1.35,-.10,z-.77)
        beam('leg',hip,knee,.16,'armor',5); ico('knee',knee,(.16,.14,.14),'steel',1); beam('boot',knee,foot,.14,'steel',5)
        cube('boot toe',(foot[0],foot[1]-.06,foot[2]-.04),(.25,.28,.13),'edge',.025)
    # A small gold belt clasp.
    cube('belt clasp',(0,-.37,z+.08),(.12,.04,.12),'gold')

def save_sheet(kind):
    frames=[]
    for i in range(4):
        build(kind,i); scene.render.filepath=os.path.join(OUT,'frame.png'); bpy.ops.render.render(write_still=True)
        src=bpy.data.images.load(scene.render.filepath,check_existing=False); frames.append(list(src.pixels[:]))
    os.remove(scene.render.filepath)
    # Compose 4 cells and add a one-pixel dark outline to opaque pixels.
    w,h=256,64; pix=[0.0]*(w*h*4)
    for fi,data in enumerate(frames):
        for y in range(64):
            for x in range(64):
                si=(y*64+x)*4; di=(y*w+fi*64+x)*4
                pix[di:di+4]=data[si:si+4]
    alpha=[pix[q+3]>.5 for q in range(0,len(pix),4)]
    for q,opaque in zip(range(3,len(pix),4),alpha): pix[q]=1.0 if opaque else 0.0
    original=list(pix)
    for y in range(64):
        for x in range(w):
            q=(y*w+x)*4
            if original[q+3]>.5: continue
            if any(0<=x+dx<w and 0<=y+dy<64 and alpha[(y+dy)*w+x+dx] for dx,dy in ((1,0),(-1,0),(0,1),(0,-1))):
                pix[q:q+4]=rgba(PAL['ink'])
    img=bpy.data.images.new(kind+' sheet',width=w,height=h,alpha=True); img.pixels[:]=pix; img.file_format='PNG'; img.filepath_raw=os.path.join(OUT,'duelist_'+kind+'.png'); img.save()
    # 8x nearest-neighbour previews on a dark background, packed then saved.
    pw,ph=w*8,h*8; pp=[0.0]*(pw*ph*4); bg=rgba('171325')
    for y in range(ph):
        sy=y//8
        for x in range(pw):
            sx=x//8; q=(sy*w+sx)*4; d=(y*pw+x)*4
            pp[d:d+4]=pix[q:q+4] if pix[q+3]>.5 else bg
    preview=bpy.data.images.new(kind+' preview',width=pw,height=ph,alpha=True); preview.pixels[:]=pp; preview.file_format='PNG'; preview.filepath_raw=os.path.join(OUT,'duelist_'+kind+'_preview.png'); preview.save()
    return img.filepath_raw, preview.filepath_raw

for mode in ('idle','run'):
    print('OUTPUT',*save_sheet(mode))
