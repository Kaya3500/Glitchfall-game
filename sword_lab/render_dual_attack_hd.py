"""Render Nocturne's existing dual-model scene using the project's attack poses."""
import bpy
import math
import tempfile
from pathlib import Path
from mathutils import Vector
import numpy as np

base = Path(__file__).resolve().parent.parent
exec((base / "sword_lab" / "dual_visual_attachments.py").read_text(encoding="utf-8-sig"))
exec((base / "sword_lab" / "refine_nocturne_character.py").read_text(encoding="utf-8-sig"))
exec((base / "sword_lab" / "articulate_nocturne.py").read_text(encoding="utf-8-sig"))
scene = bpy.context.scene
root = bpy.data.objects["Character"]
arm = bpy.data.objects["Arm"]
off = bpy.data.objects["Arm.001"]
legs = [bpy.data.objects["Leg"], bpy.data.objects["Leg.001"]]
down = Vector((0, 0, -1))
rad = math.radians
source = (base / "sword_lab" / "polish_nocturne.py").read_text(encoding="utf-8-sig")
exec(source[source.index("def pose("):source.index("directions =")])
scene.render.engine = "BLENDER_EEVEE"
scene.render.resolution_x = scene.render.resolution_y = 384
scene.render.resolution_percentage = 100
scene.camera.data.ortho_scale *= 1.25
scene.render.film_transparent = True
scene.render.image_settings.file_format = "PNG"
scene.render.image_settings.color_mode = "RGBA"
atlas = np.zeros((1536, 9216, 4), dtype=np.float32)
with tempfile.TemporaryDirectory(dir=base / "sword_lab") as tmp:
    scene.render.filepath = str(Path(tmp) / "frame.png")
    for direction, facing in enumerate((math.pi/2, 0, -math.pi/2, math.pi)):
        for combo, cut in enumerate(cuts):
            for index, values in enumerate(samples(*cut)):
                a,b,o,tw,lean,front,back,crouch = values
                root.rotation_euler = (rad(lean), 0, facing+rad(tw))
                root.location.z = crouch
                bpy.data.objects["Long coat tails"].data.shape_keys.key_blocks["Cloth sway"].value = 0.55 * math.sin(index * math.pi / 7) * (-1 if combo == 1 else 1)
                for obj, vec in ((arm,a),(off,o)):
                    obj.rotation_mode = "QUATERNION"
                    obj.rotation_quaternion = down.rotation_difference(vec)
                visual = bpy.data.objects["Obsidian | character visual"]
                visual.rotation_quaternion = Vector((0, 0, 1)).rotation_difference(
                    arm.rotation_quaternion.inverted() @ b
                )
                legs[0].rotation_euler = (rad(front),0,0)
                legs[1].rotation_euler = (rad(back),0,0)
                bpy.ops.render.render(write_still=True)
                img = bpy.data.images.load(scene.render.filepath, check_existing=False)
                buf = np.empty(384*384*4, dtype=np.float32)
                img.pixels.foreach_get(buf)
                bpy.data.images.remove(img)
                col, row = combo*8+index, 3-direction
                atlas[row*384:(row+1)*384,col*384:(col+1)*384] = buf.reshape(384,384,4)
out = bpy.data.images.new("Nocturne dual attack", 9216, 1536, alpha=True)
out.pixels.foreach_set(atlas.ravel())
out.filepath_raw = str(base / "assets" / "sprites" / "nocturne_dual_attack.png")
out.file_format = "PNG"
out.save()





