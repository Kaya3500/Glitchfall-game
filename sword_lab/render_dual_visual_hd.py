"""Render the existing dual-visual Nocturne scene into Godot sprite sheets."""
import bpy
import math
import tempfile
from pathlib import Path
import numpy as np

base = Path(__file__).resolve().parent.parent
exec((base / "sword_lab" / "dual_visual_attachments.py").read_text(encoding="utf-8-sig"))
exec((base / "sword_lab" / "refine_nocturne_character.py").read_text(encoding="utf-8-sig"))
exec((base / "sword_lab" / "articulate_nocturne.py").read_text(encoding="utf-8-sig"))
from mathutils import Quaternion, Vector
scene = bpy.context.scene
root = bpy.data.objects["Character"]
arms = [bpy.data.objects["Arm"], bpy.data.objects["Arm.001"]]
legs = [bpy.data.objects["Leg"], bpy.data.objects["Leg.001"]]
scene.camera.data.ortho_scale *= 1.25
joint_rest = {arm.name: bpy.data.objects[arm.name+" elbow joint"].rotation_quaternion.copy() for arm in arms}
wrist_rest = {arm.name: bpy.data.objects[arm.name+" wrist joint"].rotation_quaternion.copy() for arm in arms}
scene.render.engine = "BLENDER_EEVEE"
scene.render.resolution_x = scene.render.resolution_y = 256
scene.render.resolution_percentage = 100
scene.render.film_transparent = True
scene.render.image_settings.file_format = "PNG"
scene.render.image_settings.color_mode = "RGBA"
with tempfile.TemporaryDirectory(dir=base / "sword_lab") as tmp:
    scene.render.filepath = str(Path(tmp) / "frame.png")
    for mode in ("idle", "run"):
        sheet = np.zeros((256, 4096, 4), dtype=np.float32)
        for direction, angle in enumerate((math.pi/2, 0, -math.pi/2, math.pi)):
            for frame in range(4):
                root.rotation_euler = (0.055 if mode == "idle" else 0.025, 0, angle)
                phase = frame * math.pi / 2
                for index in range(2):
                    swing = math.sin(phase) * (1 if index == 0 else -1) * (.58 if mode == "run" else 0)
                    legs[index].rotation_euler = (swing, (0.13 if index == 0 else -0.13) if mode == "idle" else 0, 0)
                    arms[index].rotation_euler[0] = -swing * .7 + (0.035 * math.sin(phase) if mode == "idle" else 0)
                for index, arm in enumerate(arms):
                    elbow = bpy.data.objects[arm.name+" elbow joint"]
                    rest = joint_rest[arm.name]
                    elbow.rotation_mode = "QUATERNION"
                    flex = (0.035 if mode == "idle" else 0.12) * math.sin(phase + index*math.pi)
                    elbow.rotation_quaternion = rest @ Quaternion(Vector((1,0,0)), flex)
                    wrist = bpy.data.objects[arm.name+" wrist joint"]
                    wrist.rotation_quaternion = wrist_rest[arm.name] @ Quaternion(
                        Vector((1,0,0)), -flex * 0.45
                    )
                bpy.data.objects["Long coat tails"].data.shape_keys.key_blocks["Cloth sway"].value = (
                    0.12 if mode == "idle" else 0.65
                ) * math.sin(phase)
                root.location.z = .025 * abs(math.sin(phase)) if mode == "run" else 0
                bpy.ops.render.render(write_still=True)
                img = bpy.data.images.load(scene.render.filepath, check_existing=False)
                buf = np.empty(256*256*4, dtype=np.float32)
                img.pixels.foreach_get(buf)
                bpy.data.images.remove(img)
                pixels = buf.reshape(256, 256, 4)
                for cell in [frame]:
                    col = direction*4 + cell
                    sheet[:, col*256:(col+1)*256] = pixels
        out = bpy.data.images.new("Nocturne dual " + mode, 4096, 256, alpha=True)
        out.pixels.foreach_set(sheet.ravel())
        out.filepath_raw = str(base / "assets" / "sprites" / ("nocturne_dual_" + mode + ".png"))
        out.file_format = "PNG"
        out.save()






