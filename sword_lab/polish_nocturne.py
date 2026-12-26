"""Build an animated copy of Nocturne and export the Godot attack atlas.
Run with Blender in background from the project root.
"""
import bpy
import math
import sys
import tempfile
from pathlib import Path
from mathutils import Vector
import numpy as np

base = Path(__file__).resolve().parent.parent
scene = bpy.context.scene
objects = bpy.data.objects
root = objects["Character"]
arm = objects["Arm"]
off = objects["Arm.001"]
legs = [objects["Leg"], objects["Leg.001"]]
down = Vector((0, 0, -1))
rad = math.radians

def material(name, color, emission):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    p = m.node_tree.nodes.get("Principled BSDF")
    p.inputs["Base Color"].default_value = (*color, 1)
    p.inputs["Emission Color"].default_value = (*color, 1)
    p.inputs["Emission Strength"].default_value = emission
    return m

grip = material("Dark grip", (.06, .025, .04), 0)
guard = material("Crimson guard", (.8, .045, .09), .5)
steel = material("Pale steel", (.5, .8, .85), .45)
hold = bpy.data.objects.new("Sword pivot", None)
scene.collection.objects.link(hold)
hold.parent = arm
hold.location = (0, -.01, -.445)
for name, z, scale, mat in [
    ("Sword grip", .02, (.03, .03, .09), grip),
    ("Sword guard", -.09, (.11, .04, .025), guard),
    ("Sword blade", -.54, (.04, .018, .44), steel),
]:
    bpy.ops.mesh.primitive_cube_add(size=2)
    obj = bpy.context.object
    obj.name = name
    obj.parent = hold
    obj.location = (0, 0, z)
    obj.scale = scale
    obj.data.materials.append(mat)

def pose(a, blade, offarm, twist, lean, front, back, crouch):
    def vec(v):
        return Vector((-v[0], -v[1], v[2])).normalized()
    return (vec(a), vec(blade), vec(offarm), twist, lean, front, back, crouch)

guard_pose = pose((.3,.6,-.7),(0,.8,.6),(-.3,.2,-.9),-10,4,-14,10,-.02)
# Each cut has a loaded pose, impact, and extended follow-through.
cuts = [
    (pose((.8,-.35,.65),(.3,-.75,.7),(-.3,.7,-.4),-53,-7,-12,18,-.055),
     pose((.15,1,0),(-.15,1,0),(-.7,-.3,-.6),12,15,-38,28,-.09),
     pose((-.65,.5,-.7),(-.9,.25,-.5),(-.5,-.7,-.5),48,18,-38,30,-.10)),
    (pose((-.7,.2,-.8),(-.8,-.6,-.4),(-.5,-.4,-.7),52,16,-30,25,-.10),
     pose((.1,1,.1),(.2,1,.1),(-.7,-.4,-.6),-8,10,-40,30,-.07),
     pose((.85,.3,.65),(.8,.1,.7),(-.6,-.6,-.5),-48,-4,-34,25,-.025)),
    (pose((.2,-.4,1),(0,-1,.3),(-.3,.6,.3),-22,-15,-9,15,.015),
     pose((.1,1,.1),(0,1,-.1),(-.6,-.6,-.5),5,28,-52,40,-.16),
     pose((.1,.7,-.8),(0,.7,-.7),(-.5,-.7,-.5),8,36,-57,45,-.20)),
]

def blend(a, b, t):
    return tuple(x.lerp(y, t).normalized() if isinstance(x, Vector)
                 else x + (y-x)*t for x,y in zip(a,b))

def samples(wind, impact, finish):
    return [blend(guard_pose, wind, .38), blend(guard_pose, wind, .83),
            wind, blend(wind, impact, .55), impact, finish,
            blend(finish, guard_pose, .32), blend(finish, guard_pose, .82)]

directions = [math.pi/2, 0, -math.pi/2, math.pi]
frames = [1, 4, 7, 10, 12, 15, 19, 24]
for direction, facing in enumerate(directions):
    for combo, cut in enumerate(cuts):
        start = (direction*3 + combo)*24
        scene.timeline_markers.new(f"Direction {direction+1} Cut {combo+1}", frame=start+1)
        for frame, values in zip(frames, samples(*cut)):
            a,b,o,tw,lean,front,back,crouch = values
            root.rotation_mode = "XYZ"
            root.rotation_euler = (rad(lean), 0, facing+rad(tw))
            root.location.z = crouch
            arm.rotation_mode = off.rotation_mode = hold.rotation_mode = "QUATERNION"
            q = down.rotation_difference(a)
            arm.rotation_quaternion = q
            hold.rotation_quaternion = down.rotation_difference(q.inverted() @ b)
            off.rotation_quaternion = down.rotation_difference(o)
            legs[0].rotation_euler = (rad(front),0,0)
            legs[1].rotation_euler = (rad(back),0,0)
            for obj in [root, arm, off, hold, *legs]:
                obj.keyframe_insert(data_path="rotation_quaternion" if obj in [arm,off,hold] else "rotation_euler", frame=start+frame)
            root.keyframe_insert(data_path="location", frame=start+frame)

scene.frame_start = 1
scene.frame_end = 288
scene.frame_set(1)
scene.render.resolution_x = scene.render.resolution_y = 192
scene.render.resolution_percentage = 100
scene.camera.data.ortho_scale *= 1.5
scene.render.image_settings.file_format = "PNG"
scene.render.image_settings.color_mode = "RGBA"
scene.render.film_transparent = True
out = base / "sword_lab" / "nocturne" / "character_polished.blend"
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(out))
if "--source-only" in sys.argv:
    sys.exit(0)

atlas = np.zeros((768, 4608, 4), dtype=np.float32)
with tempfile.TemporaryDirectory(dir=base / "sword_lab") as tmp:
    path = str(Path(tmp) / "frame.png")
    scene.render.filepath = path
    for direction in range(4):
        for combo in range(3):
            for index, frame in enumerate(frames):
                scene.frame_set((direction*3+combo)*24 + frame)
                bpy.ops.render.render(write_still=True)
                img = bpy.data.images.load(path, check_existing=False)
                buf = np.empty(192*192*4, dtype=np.float32)
                img.pixels.foreach_get(buf)
                bpy.data.images.remove(img)
                col = combo*8 + index
                row = 3-direction
                atlas[row*192:(row+1)*192, col*192:(col+1)*192] = buf.reshape(192,192,4)
image = bpy.data.images.new("Nocturne polished", 4608, 768, alpha=True)
image.pixels.foreach_set(atlas.ravel())
image.filepath_raw = str(base / "assets" / "sprites" / "nocturne_attack_polished.png")
image.file_format = "PNG"
image.save()
