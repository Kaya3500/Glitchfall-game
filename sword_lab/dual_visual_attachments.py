"""Place the decorative collection instances in character-local coordinates."""
from mathutils import Vector
for name, arm_name, side in (
    ("Obsidian | character visual", "Arm", -1),
    ("Glacier | character visual", "Arm.001", 1),
):
    visual = bpy.data.objects[name]
    visual.parent = bpy.data.objects[arm_name]
    visual.location = (0, -0.015, -0.445)
    visual.rotation_mode = "QUATERNION"
    visual.rotation_quaternion = Vector((0, 0, 1)).rotation_difference(
        Vector((side * 0.48, -0.40, 0.78)).normalized()
    )
    visual.scale = (0.37, 0.37, 0.37)

