"""Render the halfway poses between Nocturne's existing attack frames.

Open character_dual_visual.blend before running this script in Blender.
"""
import bpy
import math
import tempfile
from pathlib import Path
from mathutils import Vector
import numpy as np

base = Path(__file__).resolve().parent.parent
for name in ("dual_visual_attachments.py", "refine_nocturne_character.py", "articulate_nocturne.py"):
    exec((base / "sword_lab" / name).read_text(encoding="utf-8-sig"))
scene = bpy.context.scene
root = bpy.data.objects["Character"]
right = bpy.data.objects["Arm"]
left = bpy.data.objects["Arm.001"]
right_visual = bpy.data.objects["Obsidian | character visual"]
left_visual = bpy.data.objects["Glacier | character visual"]
visual_rest = [obj.rotation_quaternion.copy() for obj in (right_visual, left_visual)]
legs = [bpy.data.objects["Leg"], bpy.data.objects["Leg.001"]]
down, up = Vector((0, 0, -1)), Vector((0, 0, 1))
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
atlas = np.zeros((1536, 8064, 4), dtype=np.float32)
with tempfile.TemporaryDirectory(dir=base / "sword_lab") as tmp:
    scene.render.filepath = str(Path(tmp) / "frame.png")
    for direction, facing in enumerate((math.pi/2, 0, -math.pi/2, math.pi)):
        for combo, cut in enumerate(cuts):
            poses = samples(*cut)
            for index in range(7):
                for obj, rotation in zip((right_visual, left_visual), visual_rest):
                    obj.rotation_mode = "QUATERNION"
                    obj.rotation_quaternion = rotation
                a, b, off, twist, lean, front, back, crouch = blend(poses[index], poses[index + 1], 0.5)
                root.rotation_euler = (rad(lean), 0, facing + rad(-twist if combo == 1 else twist))
                root.location.z = crouch
                right.rotation_mode = left.rotation_mode = "QUATERNION"
                if combo == 1:
                    def mirror(v):
                        return Vector((-v.x, v.y, v.z))
                    right.rotation_quaternion = down.rotation_difference(mirror(off))
                    left.rotation_quaternion = down.rotation_difference(mirror(a))
                    left_visual.rotation_mode = "QUATERNION"
                    left_visual.rotation_quaternion = up.rotation_difference(left.rotation_quaternion.inverted() @ mirror(b))
                    legs[0].rotation_euler = (rad(back), 0, 0)
                    legs[1].rotation_euler = (rad(front), 0, 0)
                    sway = 0.55 * math.sin((index + 0.5) * math.pi / 7)
                else:
                    right.rotation_quaternion = down.rotation_difference(a)
                    left.rotation_quaternion = down.rotation_difference(off)
                    right_visual.rotation_mode = "QUATERNION"
                    right_visual.rotation_quaternion = up.rotation_difference(right.rotation_quaternion.inverted() @ b)
                    legs[0].rotation_euler = (rad(front), 0, 0)
                    legs[1].rotation_euler = (rad(back), 0, 0)
                    sway = 0.0
                bpy.data.objects["Long coat tails"].data.shape_keys.key_blocks["Cloth sway"].value = sway
                bpy.ops.render.render(write_still=True)
                img = bpy.data.images.load(scene.render.filepath, check_existing=False)
                buf = np.empty(384*384*4, dtype=np.float32)
                img.pixels.foreach_get(buf)
                bpy.data.images.remove(img)
                row, col = 3-direction, combo*7 + index
                atlas[row*384:(row+1)*384, col*384:(col+1)*384] = buf.reshape(384,384,4)
out = bpy.data.images.new("Nocturne attack inbetweens", 8064, 1536, alpha=True)
out.pixels.foreach_set(atlas.ravel())
out.filepath_raw = str(base / "assets" / "sprites" / "nocturne_attack_inbetweens.png")
out.file_format = "PNG"
out.save()
