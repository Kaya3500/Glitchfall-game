"""Render Nocturne's existing dual-model scene using the project's attack poses."""
import bpy
import math
import tempfile
from pathlib import Path
from mathutils import Vector
import numpy as np

base = Path(__file__).resolve().parent.parent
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
scene.render.resolution_x = scene.render.resolution_y = 192
scene.render.resolution_percentage = 100
scene.camera.data.ortho_scale *= 1.5
scene.render.film_transparent = True
scene.render.image_settings.file_format = "PNG"
scene.render.image_settings.color_mode = "RGBA"
atlas = np.zeros((768, 4608, 4), dtype=np.float32)
with tempfile.TemporaryDirectory(dir=base / "sword_lab") as tmp:
    scene.render.filepath = str(Path(tmp) / "frame.png")
    for direction, facing in enumerate((math.pi/2, 0, -math.pi/2, math.pi)):
        for combo, cut in enumerate(cuts):
            for index, values in enumerate(samples(*cut)):
                a,b,o,tw,lean,front,back,crouch = values
                root.rotation_euler = (rad(lean), 0, facing+rad(tw))
                root.location.z = crouch
                for obj, vec in ((arm,a),(off,o)):
                    obj.rotation_mode = "QUATERNION"
                    obj.rotation_quaternion = down.rotation_difference(vec)
                legs[0].rotation_euler = (rad(front),0,0)
                legs[1].rotation_euler = (rad(back),0,0)
                bpy.ops.render.render(write_still=True)
                img = bpy.data.images.load(scene.render.filepath, check_existing=False)
                buf = np.empty(192*192*4, dtype=np.float32)
                img.pixels.foreach_get(buf)
                bpy.data.images.remove(img)
                col, row = combo*8+index, 3-direction
                atlas[row*192:(row+1)*192,col*192:(col+1)*192] = buf.reshape(192,192,4)
out = bpy.data.images.new("Nocturne dual attack", 4608, 768, alpha=True)
out.pixels.foreach_set(atlas.ravel())
out.filepath_raw = str(base / "assets" / "sprites" / "nocturne_dual_attack.png")
out.file_format = "PNG"
out.save()
