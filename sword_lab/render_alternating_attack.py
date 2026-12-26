"""Render the off-hand second cut using the existing Nocturne scene.

Run on character_dual_visual.blend, as with render_dual_attack_hd.py.
Only the second cut is replaced in the existing atlas.
"""
import bpy
import math
import json
import tempfile
from pathlib import Path
from mathutils import Vector
from bpy_extras.object_utils import world_to_camera_view
import numpy as np

base = Path(__file__).resolve().parent.parent
for name in ("dual_visual_attachments.py", "refine_nocturne_character.py", "articulate_nocturne.py"):
    exec((base / "sword_lab" / name).read_text(encoding="utf-8-sig"))
scene = bpy.context.scene
root = bpy.data.objects["Character"]
right = bpy.data.objects["Arm"]
left = bpy.data.objects["Arm.001"]
left_visual = bpy.data.objects["Glacier | character visual"]
legs = [bpy.data.objects["Leg"], bpy.data.objects["Leg.001"]]
down = Vector((0, 0, -1))
up = Vector((0, 0, 1))
rad = math.radians
source = (base / "sword_lab" / "polish_nocturne.py").read_text(encoding="utf-8-sig")
exec(source[source.index("def pose("):source.index("directions =")])
scene.camera.data.ortho_scale *= 1.25
scene.render.engine = "BLENDER_EEVEE"
scene.render.resolution_x = scene.render.resolution_y = 384
scene.render.resolution_percentage = 100
scene.render.film_transparent = True
scene.render.image_settings.file_format = "PNG"
scene.render.image_settings.color_mode = "RGBA"
atlas_path = base / "assets" / "sprites" / "nocturne_dual_attack.png"
original = bpy.data.images.load(str(atlas_path), check_existing=False)
atlas = np.empty(9216 * 1536 * 4, dtype=np.float32)
original.pixels.foreach_get(atlas)
atlas = atlas.reshape(1536, 9216, 4)
points_path = base / "data" / "nocturne_blade_points.json"
points = json.loads(points_path.read_text(encoding="utf-8"))
with tempfile.TemporaryDirectory(dir=base / "sword_lab") as tmp:
    scene.render.filepath = str(Path(tmp) / "frame.png")
    for direction, facing in enumerate((math.pi/2, 0, -math.pi/2, math.pi)):
        cut_points = []
        for index, values in enumerate(samples(*cuts[1])):
            a, b, off, twist, lean, front, back, crouch = values
            # Mirror the loaded and striking arm across the torso.
            def mirror(v):
                return Vector((-v.x, v.y, v.z))
            root.rotation_euler = (rad(lean), 0, facing - rad(twist))
            root.location.z = crouch
            right.rotation_mode = left.rotation_mode = "QUATERNION"
            right.rotation_quaternion = down.rotation_difference(mirror(off))
            left.rotation_quaternion = down.rotation_difference(mirror(a))
            left_visual.rotation_mode = "QUATERNION"
            left_visual.rotation_quaternion = up.rotation_difference(
                left.rotation_quaternion.inverted() @ mirror(b))
            legs[0].rotation_euler = (rad(back), 0, 0)
            legs[1].rotation_euler = (rad(front), 0, 0)
            bpy.data.objects["Long coat tails"].data.shape_keys.key_blocks["Cloth sway"].value = 0.55 * math.sin(index * math.pi / 7)
            bpy.context.view_layer.update()
            pair = []
            for z in (0.48, 3.46):
                uv = world_to_camera_view(scene, scene.camera, left_visual.matrix_world @ Vector((0, 0, z)))
                pair.append([round((uv.x-.5)*96, 3), round((.5-uv.y)*96, 3)])
            cut_points.append(pair)
            bpy.ops.render.render(write_still=True)
            img = bpy.data.images.load(scene.render.filepath, check_existing=False)
            buf = np.empty(384*384*4, dtype=np.float32)
            img.pixels.foreach_get(buf)
            bpy.data.images.remove(img)
            row, col = 3-direction, 8+index
            atlas[row*384:(row+1)*384, col*384:(col+1)*384] = buf.reshape(384,384,4)
        points[direction][1] = cut_points
out = bpy.data.images.new("Alternating attack", 9216, 1536, alpha=True)
out.pixels.foreach_set(atlas.ravel())
out.filepath_raw = str(atlas_path)
out.file_format = "PNG"
out.save()
points_path.write_text(json.dumps(points), encoding="utf-8")
