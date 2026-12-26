"""Attach visual collection instances to the current Blender character scene."""
import bpy
from mathutils import Matrix, Vector
from pathlib import Path

folder = Path(__file__).resolve().parent
library = folder / "fantasy_swords.blend"
hands = [bpy.data.objects.get("Hand"), bpy.data.objects.get("Hand.001")]
if not all(hands):
    raise RuntimeError("Expected character hand objects were not found.")

with bpy.data.libraries.load(str(library), link=False) as (source, target):
    target.collections = ["Obsidian", "Glacier"]

for side, (hand, collection) in enumerate(zip(hands, target.collections)):
    collection.instance_offset = (-1.15 if side == 0 else 1.15, 0, -.48)
    prop = bpy.data.objects.new(collection.name + " | character visual", None)
    bpy.context.scene.collection.objects.link(prop)
    prop.instance_type = "COLLECTION"
    prop.instance_collection = collection
    prop.empty_display_size = .08
    bpy.context.view_layer.update()
    hand_position = hand.matrix_world.translation.copy()
    side_sign = -1 if side == 0 else 1
    rotation = Matrix.Rotation(side_sign * .52, 4, "Y")
    world = Matrix.Translation(hand_position + Vector((0, -.07, 0))) @ rotation @ Matrix.Scale(.52, 4)
    prop.parent = hand
    prop.matrix_parent_inverse = hand.matrix_world.inverted()
    prop.matrix_world = world

bpy.context.view_layer.update()
area = bpy.context.area
if area and area.type == "CONSOLE":
    area.type = "VIEW_3D"
bpy.ops.wm.save_as_mainfile(filepath=str(folder.parents[1] / "sword_lab" / "nocturne" / "character_dual_visual.blend"))
