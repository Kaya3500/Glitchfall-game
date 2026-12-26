"""Render the existing dual-visual Nocturne scene into Godot sprite sheets."""
import bpy
import math
import tempfile
from pathlib import Path
import numpy as np

base = Path(__file__).resolve().parent.parent
scene = bpy.context.scene
root = bpy.data.objects["Character"]
arms = [bpy.data.objects["Arm"], bpy.data.objects["Arm.001"]]
legs = [bpy.data.objects["Leg"], bpy.data.objects["Leg.001"]]
scene.camera.data.ortho_scale *= 1.5
scene.render.engine = "BLENDER_EEVEE"
scene.render.resolution_x = scene.render.resolution_y = 128
scene.render.resolution_percentage = 100
scene.render.film_transparent = True
scene.render.image_settings.file_format = "PNG"
scene.render.image_settings.color_mode = "RGBA"
with tempfile.TemporaryDirectory(dir=base / "sword_lab") as tmp:
    scene.render.filepath = str(Path(tmp) / "frame.png")
    for mode in ("idle", "run"):
        sheet = np.zeros((128, 2048, 4), dtype=np.float32)
        for direction, angle in enumerate((math.pi/2, 0, -math.pi/2, math.pi)):
            for frame in range(4 if mode == "run" else 1):
                root.rotation_euler[2] = angle
                phase = frame * math.pi / 2
                for index in range(2):
                    swing = math.sin(phase) * (1 if index == 0 else -1) * (.58 if mode == "run" else 0)
                    legs[index].rotation_euler[0] = swing
                    arms[index].rotation_euler[0] = -swing * .7
                root.location.z = .025 * abs(math.sin(phase)) if mode == "run" else 0
                bpy.ops.render.render(write_still=True)
                img = bpy.data.images.load(scene.render.filepath, check_existing=False)
                buf = np.empty(128*128*4, dtype=np.float32)
                img.pixels.foreach_get(buf)
                bpy.data.images.remove(img)
                pixels = buf.reshape(128, 128, 4)
                for cell in ([frame] if mode == "run" else range(4)):
                    col = direction*4 + cell
                    sheet[:, col*128:(col+1)*128] = pixels
        out = bpy.data.images.new("Nocturne dual " + mode, 2048, 128, alpha=True)
        out.pixels.foreach_set(sheet.ravel())
        out.filepath_raw = str(base / "assets" / "sprites" / ("nocturne_dual_" + mode + ".png"))
        out.file_format = "PNG"
        out.save()
