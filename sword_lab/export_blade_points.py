import bpy
import json
from pathlib import Path
from bpy_extras.object_utils import world_to_camera_view
from mathutils import Vector

scene = bpy.context.scene
blade = bpy.data.objects["Sword blade"]
frames = [1, 4, 7, 10, 12, 15, 19, 24]
result = []
for direction in range(4):
    cuts = []
    for combo in range(3):
        points = []
        for frame in frames:
            scene.frame_set((direction * 3 + combo) * 24 + frame)
            bpy.context.view_layer.update()
            pair = []
            for z in (0.75, -1.0):
                world = blade.matrix_world @ Vector((0, 0, z))
                uv = world_to_camera_view(scene, scene.camera, world)
                pair.append([round((uv.x - .5) * 96, 3), round((.5 - uv.y) * 96, 3)])
            points.append(pair)
        cuts.append(points)
    result.append(cuts)
out = Path(__file__).resolve().parent.parent / "data" / "nocturne_blade_points.json"
out.write_text(json.dumps(result), encoding="utf-8")
