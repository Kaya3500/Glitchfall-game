"""Render an original abstract holographic ribbon texture in Blender."""
import bpy
import math
import random
from pathlib import Path
from mathutils import Vector

out = Path(__file__).resolve().parent
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
random.seed(22)
scene = bpy.context.scene
scene.render.engine = "BLENDER_EEVEE"
scene.render.resolution_x = 512
scene.render.resolution_y = 512
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = "PNG"
scene.render.image_settings.color_mode = "RGBA"
scene.render.film_transparent = True
scene.view_settings.view_transform = "Standard"

def emission(name, color, power):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    nodes.clear()
    em = nodes.new("ShaderNodeEmission")
    em.inputs["Color"].default_value = (*color, 1)
    em.inputs["Strength"].default_value = power
    output = nodes.new("ShaderNodeOutputMaterial")
    mat.node_tree.links.new(em.outputs[0], output.inputs["Surface"])
    return mat

body = emission("Cyan glass", (0.035, 0.72, 1), 1.15)
core = emission("White filament", (0.65, 0.96, 1), 1.3)
edge = emission("Violet refraction", (0.55, 0.06, 1), 1.0)
dim = emission("Blue fragments", (0.03, 0.26, 0.65), 1.0)

def strip(radius, start, end, width, material, z):
    vertices, faces = [], []
    for i in range(65):
        t = i / 64
        a = math.radians(start + (end - start) * t)
        w = width * max(0.002, math.sin(math.pi * t) ** 0.7)
        r = radius + 0.025 * math.sin(t * math.pi * 2)
        for rr in (r-w, r+w):
            vertices.append((rr*math.cos(a), rr*math.sin(a), z))
        if i:
            faces.append((2*i-2, 2*i-1, 2*i+1, 2*i))
    mesh = bpy.data.meshes.new("Ribbon")
    mesh.from_pydata(vertices, [], faces)
    mesh.update()
    obj = bpy.data.objects.new("Tapered light ribbon", mesh)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(material)

strip(1.40, -65, 65, 0.085, body, 0)
strip(1.42, -59, 57, 0.021, core, 0.02)
strip(1.51, -56, 52, 0.019, edge, 0.01)
strip(1.30, -51, 39, 0.015, body, 0.01)
strip(1.21, -40, 24, 0.008, core, 0.01)
for i in range(9):
    start = -59 + i * 13
    strip(1.64, start, start + 6, 0.012, edge if i % 2 else body, 0)
for i in range(36):
    a = math.radians(random.uniform(-62, 62))
    r = random.uniform(1.52, 1.81)
    bpy.ops.mesh.primitive_cube_add(size=random.uniform(0.008, 0.035),
        location=(r*math.cos(a), r*math.sin(a), 0.03))
    bpy.context.object.rotation_euler.z = random.random() * math.pi
    bpy.context.object.data.materials.append(random.choice((body, core, edge, dim)))

bpy.ops.object.camera_add(location=(0, 0, 5))
camera = bpy.context.object
camera.rotation_euler = (0, 0, 0)
camera.data.type = "ORTHO"
camera.data.ortho_scale = 4
scene.camera = camera
scene.render.filepath = str(out / "ribbon_cyan.png")
bpy.ops.wm.save_as_mainfile(filepath=str(out / "ribbon_art.blend"))
bpy.ops.render.render(write_still=True)
for material, color in (
    (body, (0.55, 0.08, 1.0)),
    (core, (0.94, 0.73, 1.0)),
    (edge, (0.04, 0.8, 1.0)),
):
    material.node_tree.nodes.get("Emission").inputs["Color"].default_value = (*color, 1)
scene.render.filepath = str(out / "ribbon_violet.png")
bpy.ops.render.render(write_still=True)
