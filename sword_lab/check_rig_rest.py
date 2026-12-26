import bpy
from pathlib import Path
base = Path(__file__).resolve().parent.parent
exec((base / "sword_lab/dual_visual_attachments.py").read_text(encoding="utf-8-sig"))
exec((base / "sword_lab/refine_nocturne_character.py").read_text(encoding="utf-8-sig"))
bpy.context.view_layer.update()
names = ["Hand","Hand.001","Cuff","Cuff.001","Obsidian | character visual","Glacier | character visual"]
before = {n: bpy.data.objects[n].matrix_world.copy() for n in names}
exec((base / "sword_lab/articulate_nocturne.py").read_text(encoding="utf-8-sig"))
bpy.context.view_layer.update()
for n in names:
    after = bpy.data.objects[n].matrix_world
    error = max(abs(before[n][i][j]-after[i][j]) for i in range(4) for j in range(4))
    print("REST TRANSFORM", n, error)
    if error > .0001:
        raise RuntimeError("Rest transform changed: " + n)
