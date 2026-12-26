
# 3-hit slash sheet, 8 frames per hit. Open nocturne/character.blend first. Does not save the .blend.
import bpy, math, os
import numpy as np
from mathutils import Vector
base = os.path.dirname(os.path.dirname(os.path.dirname(bpy.data.filepath)))
sc = bpy.context.scene
ob = bpy.data.objects
char, arm, off = ob["Character"], ob["Arm"], ob["Arm.001"]
legs = [ob["Leg"], ob["Leg.001"]]
made = []
def mat(n, c, glow=0.0):
    m = bpy.data.materials.new(n)
    m.use_nodes = True
    b = m.node_tree.nodes.get("Principled BSDF")
    b.inputs["Base Color"].default_value = (*c, 1)
    b.inputs["Emission Color"].default_value = (*c, 1)
    b.inputs["Emission Strength"].default_value = glow
    return m
hold = ob.new("SwordHold", None)
sc.collection.objects.link(hold)
hold.parent = arm
hold.location = (0, -.01, -.445)
made.append(hold)
def part(name, z, scale, m):
    h = [(x, y, k) for x in (-1, 1) for y in (-1, 1) for k in (-1, 1)]
    d = bpy.data.meshes.new(name)
    d.from_pydata(h, [], [(0,1,3,2),(4,6,7,5),(0,4,5,1),(2,3,7,6),(0,2,6,4),(1,5,7,3)])
    d.materials.append(m)
    o = ob.new(name, d)
    sc.collection.objects.link(o)
    o.parent = hold
    o.location = (0, 0, z)
    o.scale = scale
    made.append(o)
part("Grip", .02, (.03, .03, .09), mat("grip", (.05, .02, .03)))
part("Guard", -.09, (.11, .04, .025), mat("guard", (.8, .05, .1), 1))
part("Blade", -.54, (.04, .018, .44), mat("blade", (.45, .75, .8), .7))

def v(right, fwd, up):  # character space: it faces -Y, its right is -X
    return Vector((-right, -fwd, up)).normalized()

# pose: sword arm, blade, off arm, body twist, lean, front leg, back leg, crouch
def P(a, b, o, tw, ln, l1, l2, cr):
    return (v(*a), v(*b), v(*o), tw, ln, l1, l2, cr)
GUARD = P((.3,.6,-.7), (0,.8,.6), (-.3,.2,-.9), -10, 4, -14, 10, -.02)
CUTS = [
    # 1: diagonal cut, high right to low left
    (P((.7,-.2,.6), (.2,-.7,.7), (-.3,.7,-.4), -45, -4, -8, 14, -.02),
     P((.15,1,0), (-.15,1,0), (-.7,-.3,-.6), 8, 12, -34, 24, -.07),
     P((-.55,.55,-.6), (-.8,.3,-.5), (-.5,-.7,-.5), 42, 14, -34, 24, -.08)),
    # 2: rising backhand, low left to high right
    (P((-.6,.3,-.7), (-.7,-.6,-.4), (-.5,-.4,-.7), 45, 14, -26, 20, -.09),
     P((.1,1,0), (.2,1,.1), (-.7,-.4,-.6), -5, 8, -36, 26, -.05),
     P((.75,.35,.55), (.8,.1,.6), (-.6,-.6,-.5), -40, -2, -30, 22, 0)),
    # 3: overhead chop with a long step
    (P((.2,-.3,.95), (0,-.95,.3), (-.3,.6,.3), -15, -12, -6, 10, .02),
     P((.1,1,.1), (0,1,-.1), (-.6,-.6,-.5), 4, 24, -48, 38, -.14),
     P((.1,.7,-.7), (0,.75,-.65), (-.5,-.7,-.5), 6, 32, -52, 42, -.18)),
]

def mix(a, b, t):
    out = []
    for x, y in zip(a, b):
        out.append(x.lerp(y, t).normalized() if isinstance(x, Vector) else x + (y - x) * t)
    return tuple(out)

def frames(w, c, f):
    return [mix(GUARD, w, .55), w, mix(w, c, .12), mix(w, c, .6), c, f, mix(f, GUARD, .15), mix(f, GUARD, .6)]

down = Vector((0, 0, -1))
rad = math.radians
old_res = (sc.render.resolution_x, sc.render.resolution_y)
old_ortho = sc.camera.data.ortho_scale
sc.render.resolution_x = sc.render.resolution_y = 192
sc.camera.data.ortho_scale = old_ortho * 1.5
sheet = np.zeros((192*4, 192*24, 4), dtype=np.float32)
tmp = os.path.join(bpy.app.tempdir, "attack_frame.png")
try:
    for o in [arm, off, hold]:
        o.rotation_mode = "QUATERNION"
    char.rotation_mode = "XYZ"
    for direction in range(4):
        facing = [math.pi/2, 0, -math.pi/2, math.pi][direction]
        for combo, (w, c, f) in enumerate(CUTS):
            for i, (a, b, o2, tw, ln, l1, l2, cr) in enumerate(frames(w, c, f)):
                char.rotation_euler = (rad(ln), 0, facing + rad(tw))
                char.location.z = cr
                q = down.rotation_difference(a)
                arm.rotation_quaternion = q
                hold.rotation_quaternion = down.rotation_difference(q.inverted() @ b)
                off.rotation_quaternion = down.rotation_difference(o2)
                legs[0].rotation_euler = (rad(l1), 0, 0)
                legs[1].rotation_euler = (rad(l2), 0, 0)
                sc.render.filepath = tmp
                bpy.ops.render.render(write_still=True)
                img = bpy.data.images.load(tmp, check_existing=False)
                buf = np.empty(192*192*4, dtype=np.float32)
                img.pixels.foreach_get(buf)
                bpy.data.images.remove(img)
                col, row = combo*8 + i, 3 - direction
                sheet[row*192:(row+1)*192, col*192:(col+1)*192] = buf.reshape(192, 192, 4)
    old = bpy.data.images.get("nocturne_attack")
    if old:
        bpy.data.images.remove(old)
    out = bpy.data.images.new("nocturne_attack", 192*24, 192*4, alpha=True)
    out.pixels.foreach_set(sheet.ravel())
    out.filepath_raw = os.path.join(base, "assets", "sprites", "nocturne_attack.png")
    out.file_format = "PNG"
    out.save()
finally:
    for o in made:
        ob.remove(o)
    for o in [arm, off]:
        o.rotation_quaternion = (1, 0, 0, 0)
    for o in [char, arm, off] + legs:
        o.rotation_mode = "XYZ"
        o.rotation_euler = (0, 0, 0)
    char.location.z = 0
    sc.render.resolution_x, sc.render.resolution_y = old_res
    sc.camera.data.ortho_scale = old_ortho
