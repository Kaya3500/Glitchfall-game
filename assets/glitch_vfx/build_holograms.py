"""Run with Blender in background to generate the abstract VFX study."""
import bpy
import math
import random
from mathutils import Vector
from pathlib import Path

bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)
random.seed(14)

def glow(name, color, strength):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*color, 1)
    mat.use_nodes = True
    shader = mat.node_tree.nodes.get('Principled BSDF')
    shader.inputs['Base Color'].default_value = (*color, 1)
    shader.inputs['Emission Color'].default_value = (*color, 1)
    shader.inputs['Emission Strength'].default_value = strength
    return mat

def ribbon(collection, center, radius, start, sweep, width, material, height):
    verts, faces = [], []
    for i in range(65):
        u = i / 64
        a = start + sweep * u
        w = width * max(0.015, math.sin(math.pi * u))
        for r in (radius-w, radius+w):
            verts.append((center[0]+r*math.cos(a), r*math.sin(a), height+0.13*math.sin(a*2)))
        if i:
            faces.append((2*i-2, 2*i-1, 2*i+1, 2*i))
    mesh = bpy.data.meshes.new('Ribbon')
    mesh.from_pydata(verts, [], faces)
    mesh.update()
    obj = bpy.data.objects.new('Luminous ribbon', mesh)
    collection.objects.link(obj)
    obj.data.materials.append(material)

for index, (name, color) in enumerate((('Cyan', (0.03, 0.8, 1.0)), ('Violet', (0.7, 0.07, 1.0)))):
    collection = bpy.data.collections.new(name + ' hologram')
    bpy.context.scene.collection.children.link(collection)
    mat = glow(name, color, 3.0)
    core = glow(name + ' pale core', tuple(0.65+0.35*c for c in color), 4.0)
    center = ((index*4)-2, 0)
    for j in range(6):
        ribbon(collection, center, 1.35, j*math.tau/6, 0.82, 0.025, mat, 0)
    for j in range(2):
        ribbon(collection, center, 1.05, j*math.pi+0.5, 1.9, 0.065, core, 0.18)
    for j in range(28):
        a = random.random()*math.tau
        r = random.uniform(0.95, 1.65)
        bpy.ops.mesh.primitive_cube_add(size=random.uniform(0.025, 0.07), location=(center[0]+r*math.cos(a), r*math.sin(a), random.uniform(-0.12, 0.3)))
        obj = bpy.context.object
        for old in list(obj.users_collection):
            old.objects.unlink(obj)
        collection.objects.link(obj)
        obj.data.materials.append(mat)

scene = bpy.context.scene
scene.world.color = (0.025, 0.025, 0.05)
for area in bpy.context.screen.areas:
    if area.type == 'VIEW_3D':
        area.spaces.active.region_3d.view_perspective = 'ORTHO'
        area.spaces.active.region_3d.view_location = (0, 0, 0)
        area.spaces.active.region_3d.view_distance = 9
        area.spaces.active.shading.type = 'MATERIAL'
bpy.ops.wm.save_as_mainfile(filepath=str(Path(__file__).resolve().parent / 'holographic_study.blend'))
