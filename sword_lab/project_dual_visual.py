"""Project the rendered Nocturne visual onto the Godot sprite coordinates."""
import bpy
import math
import json
from pathlib import Path
from mathutils import Vector
from bpy_extras.object_utils import world_to_camera_view

base = Path(__file__).resolve().parent.parent
exec((base / "sword_lab" / "dual_visual_attachments.py").read_text(encoding="utf-8-sig"))
scene = bpy.context.scene
scene.camera.data.ortho_scale *= 1.25
root = bpy.data.objects["Character"]
arm = bpy.data.objects["Arm"]
off = bpy.data.objects["Arm.001"]
legs = [bpy.data.objects["Leg"], bpy.data.objects["Leg.001"]]
visual = bpy.data.objects["Obsidian | character visual"]
down = Vector((0, 0, -1))
rad = math.radians
source = (base / "sword_lab" / "polish_nocturne.py").read_text(encoding="utf-8-sig")
exec(source[source.index("def pose("):source.index("directions =")])
result = []
for facing in (math.pi/2, 0, -math.pi/2, math.pi):
    directions = []
    for cut in cuts:
        points = []
        for a,b,o,tw,lean,front,back,crouch in samples(*cut):
            root.rotation_euler = (rad(lean), 0, facing+rad(tw))
            root.location.z = crouch
            for obj, vec in ((arm,a),(off,o)):
                obj.rotation_mode = "QUATERNION"
                obj.rotation_quaternion = down.rotation_difference(vec)
            visual.rotation_quaternion = Vector((0, 0, 1)).rotation_difference(
                arm.rotation_quaternion.inverted() @ b
            )
            legs[0].rotation_euler = (rad(front),0,0)
            legs[1].rotation_euler = (rad(back),0,0)
            bpy.context.view_layer.update()
            pair = []
            for z in (0.48, 3.46):
                world = visual.matrix_world @ Vector((0, 0, z))
                uv = world_to_camera_view(scene, scene.camera, world)
                pair.append([round((uv.x-.5)*96, 3), round((.5-uv.y)*96, 3)])
            points.append(pair)
        directions.append(points)
    result.append(directions)
(base / "data" / "nocturne_blade_points.json").write_text(json.dumps(result), encoding="utf-8")
