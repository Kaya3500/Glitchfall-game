"""Create an original blue/red low-poly character in Blender.
Run with Blender's Python console or blender --background --python character_blue_red.py
"""
import bpy
import math
from mathutils import Vector
from pathlib import Path

out = Path(__file__).resolve().parent / "blue_red_character"
out.mkdir(exist_ok=True)
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)

def material(name, color, metallic=0.0):
    m = bpy.data.materials.new(name)
    m.diffuse_color = (*color, 1)
    m.use_nodes = True
    p = m.node_tree.nodes.get("Principled BSDF")
    p.inputs["Base Color"].default_value = (*color, 1)
    p.inputs["Metallic"].default_value = metallic
    p.inputs["Roughness"].default_value = 0.48
    return m

blue = material("Azure enamel", (0.025, 0.22, 0.72), 0.45)
red = material("Crimson enamel", (0.65, 0.025, 0.055), 0.4)
dark = material("Midnight cloth", (0.025, 0.032, 0.065))
trim = material("Pale brass", (0.72, 0.48, 0.19), 0.6)
skin = material("Warm skin", (0.65, 0.37, 0.24))
hair = material("Silver hair", (0.46, 0.57, 0.68), 0.15)

def shape(name, pos, scale, mat, cube=False):
    if cube:
        bpy.ops.mesh.primitive_cube_add(size=2, location=pos)
    else:
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=1, location=pos)
    ob = bpy.context.object
    ob.name = name
    ob.scale = scale
    ob.data.materials.append(mat)
    if cube:
        bevel = ob.modifiers.new("Edge bevel", "BEVEL")
        bevel.width = 0.16
        bevel.segments = 1
        ob.modifiers.new("Weighted normals", "WEIGHTED_NORMAL")
    return ob

shape("Torso", (0, 0, 1.22), (0.32, 0.20, 0.39), dark, True)
shape("Chest plate", (0, -0.15, 1.32), (0.29, 0.11, 0.27), blue, True)
shape("Chest emblem", (0, -0.27, 1.37), (0.07, 0.035, 0.09), trim)
shape("Belt", (0, 0, 0.94), (0.33, 0.22, 0.07), trim, True)
shape("Head", (0, -0.01, 1.78), (0.23, 0.22, 0.26), skin)
shape("Hair crown", (0, 0.02, 1.94), (0.27, 0.25, 0.21), hair)
shape("Hair back", (0, 0.18, 1.75), (0.25, 0.15, 0.30), hair)
for i in range(5):
    shape("Hair tuft", ((i-2)*0.09, -0.17, 1.94-0.025*(i%2)),
          (0.075, 0.09, 0.14), hair)
for side in [-1, 1]:
    enamel = blue if side < 0 else red
    shape("Eye", (side*0.085, -0.211, 1.80), (0.045, 0.024, 0.043), dark)
    shape("Shoulder", (side*0.37, 0, 1.45), (0.21, 0.23, 0.18), enamel)
    shape("Upper sleeve", (side*0.40, 0, 1.23), (0.13, 0.15, 0.22), dark, True)
    shape("Forearm armor", (side*0.42, -0.02, 1.05), (0.14, 0.16, 0.18), enamel, True)
    shape("Hand", (side*0.42, -0.03, 0.89), (0.12, 0.13, 0.13), dark)
    shape("Leg", (side*0.16, 0, 0.68), (0.13, 0.16, 0.25), dark, True)
    shape("Greave", (side*0.16, 0, 0.36), (0.13, 0.16, 0.19), enamel, True)
    shape("Boot", (side*0.16, -0.07, 0.14), (0.15, 0.24, 0.13), dark, True)
shape("Mantle", (0, 0.18, 1.24), (0.38, 0.10, 0.40), red, True)

def aim(obj, target):
    obj.rotation_euler = (Vector(target)-obj.location).to_track_quat("-Z", "Y").to_euler()

bpy.ops.object.camera_add(location=(3, -5, 3.1))
cam = bpy.context.object
aim(cam, (0, 0, 1.04))
cam.data.type = "ORTHO"
cam.data.ortho_scale = 2.7
bpy.context.scene.camera = cam
for pos, power, color, radius in [
    ((-3,-4,5), 450, (0.65,0.8,1), 4),
    ((3,-2,3), 300, (1,0.55,0.45), 3),
    ((0,3,4), 500, (0.4,0.65,1), 3)]:
    bpy.ops.object.light_add(type="AREA", location=pos)
    light = bpy.context.object
    light.data.energy = power
    light.data.color = color
    light.data.shape = "DISK"
    light.data.size = radius
    aim(light, (0,0,1))
scene = bpy.context.scene
scene.render.engine = "BLENDER_EEVEE"
scene.render.resolution_x = 256
scene.render.resolution_y = 256
scene.render.resolution_percentage = 100
scene.render.film_transparent = True
scene.render.image_settings.file_format = "PNG"
scene.render.filepath = str(out / "preview.png")
bpy.ops.wm.save_as_mainfile(filepath=str(out / "character.blend"))
bpy.ops.render.render(write_still=True)