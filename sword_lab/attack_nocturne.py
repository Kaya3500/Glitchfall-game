
# Renders the 3-hit slash sheet. Open nocturne/character.blend first. Does not save the .blend.
import bpy, math, os
import numpy as np
base = os.path.dirname(os.path.dirname(os.path.dirname(bpy.data.filepath)))
sc = bpy.context.scene
ob = bpy.data.objects
char, arm, arm2 = ob["Character"], ob["Arm"], ob["Arm.001"]
legs = [ob["Leg"], ob["Leg.001"]]

def mat(n, c, glow=0.0):
    m = bpy.data.materials.new(n)
    m.use_nodes = True
    b = m.node_tree.nodes.get("Principled BSDF")
    b.inputs["Base Color"].default_value = (*c, 1)
    b.inputs["Emission Color"].default_value = (*c, 1)
    b.inputs["Emission Strength"].default_value = glow
    return m

made = []
def part(name, loc, scale, m):
    h = [(x, y, z) for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]
    d = bpy.data.meshes.new(name)
    d.from_pydata(h, [], [(0,1,3,2),(4,6,7,5),(0,4,5,1),(2,3,7,6),(0,2,6,4),(1,5,7,3)])
    d.materials.append(m)
    o = ob.new(name, d)
    sc.collection.objects.link(o)
    o.parent = hold
    o.location = loc
    o.scale = scale
    made.append(o)

hold = ob.new("SwordHold", None)
sc.collection.objects.link(hold)
hold.parent = arm
hold.location = (0, -.01, -.445)
hold.rotation_euler = (math.radians(-25), 0, 0)
made.append(hold)
part("Grip", (0, 0, .02), (.03, .03, .09), mat("grip", (.05, .02, .03)))
part("Guard", (0, 0, -.09), (.13, .04, .025), mat("guard", (.8, .05, .1), 1))
part("Blade", (0, 0, -.52), (.05, .018, .42), mat("blade", (.05, .75, .8), 1.5))

# per frame: arm raise, arm sweep, body twist, lean, lead leg, rear leg, crouch
POSES = [
    [(-75,-95,-40,-4,-10,8,0), (-90,-5,8,10,-35,28,-.05), (-85,75,38,12,-35,28,-.05), (-55,50,18,6,-18,14,-.02)],
    [(-80,75,38,-4,-10,8,0), (-90,0,-8,10,-30,25,-.05), (-85,-90,-38,12,-30,25,-.05), (-55,-55,-18,6,-15,12,-.02)],
    [(-175,0,-15,-12,-10,10,.02), (-105,0,0,16,-45,35,-.10), (-35,0,8,28,-50,40,-.14), (-30,0,4,14,-25,20,-.06)],
]
rad = math.radians
old_res, old_ortho = (sc.render.resolution_x, sc.render.resolution_y), sc.camera.data.ortho_scale
sc.render.resolution_x = sc.render.resolution_y = 192
sc.camera.data.ortho_scale = old_ortho * 1.5
sheet = np.zeros((192*4, 192*12, 4), dtype=np.float32)
tmp = os.path.join(bpy.app.tempdir, "attack_frame.png")
clipped = []
for direction in range(4):
    facing = [math.pi/2, 0, -math.pi/2, math.pi][direction]
    for combo in range(3):
        for f, (raise_, sweep, twist, lean, l1, l2, crouch) in enumerate(POSES[combo]):
            char.rotation_euler = (rad(lean), 0, 0)
            char.rotation_euler.rotate_axis("Z", 0)
            char.rotation_mode = "ZYX"
            char.rotation_euler = (rad(lean), 0, facing + rad(twist))
            char.location.z = crouch
            arm.rotation_euler = (rad(raise_), 0, rad(sweep))
            arm2.rotation_euler = (rad(-25), rad(-20), 0)
            legs[0].rotation_euler = (rad(l1), 0, 0)
            legs[1].rotation_euler = (rad(l2), 0, 0)
            sc.render.filepath = tmp
            bpy.ops.render.render(write_still=True)
            img = bpy.data.images.load(tmp, check_existing=False)
            buf = np.empty(192*192*4, dtype=np.float32)
            img.pixels.foreach_get(buf)
            bpy.data.images.remove(img)
            a = buf.reshape(192, 192, 4)
            if max(a[0,:,3].max(), a[-1,:,3].max(), a[:,0,3].max(), a[:,-1,3].max()) > .5:
                clipped.append((direction, combo, f))
            col = combo*4 + f
            row = 3 - direction  # Blender images start at the bottom row
            sheet[row*192:(row+1)*192, col*192:(col+1)*192] = a

out = bpy.data.images.new("nocturne_attack", 192*12, 192*4, alpha=True)
out.pixels.foreach_set(sheet.ravel())
out.filepath_raw = os.path.join(base, "assets", "sprites", "nocturne_attack.png")
out.file_format = "PNG"
out.save()

for o in made:
    ob.remove(o)
char.rotation_mode = "XYZ"
char.rotation_euler = (0, 0, 0)
char.location.z = 0
for o in [arm, arm2] + legs:
    o.rotation_euler = (0, 0, 0)
sc.render.resolution_x, sc.render.resolution_y = old_res
sc.camera.data.ortho_scale = old_ortho
result = {"saved": out.filepath_raw, "clipped": clipped}
