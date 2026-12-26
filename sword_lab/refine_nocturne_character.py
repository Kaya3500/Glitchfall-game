"""Refine Nocturne's clothing and body surfaces for the game sprites."""
import bpy
import math

def ring_surface(obj, rings, segments=16):
    # Rings are (height, x radius, y radius, y offset) in object coordinates.
    verts = []
    for z, rx, ry, cy in rings:
        for i in range(segments):
            a = math.tau * i / segments
            verts.append((rx * math.cos(a), cy + ry * math.sin(a), z))
    faces = [tuple(reversed(range(segments)))]
    for j in range(len(rings)-1):
        for i in range(segments):
            a = j*segments+i
            b = j*segments+(i+1)%segments
            faces.append((a,b,b+segments,a+segments))
    faces.append(tuple((len(rings)-1)*segments+i for i in range(segments)))
    mesh = bpy.data.meshes.new(obj.name + " tailored")
    mesh.from_pydata(verts, [], faces)
    mesh.update()
    for material in obj.data.materials:
        mesh.materials.append(material)
    obj.data = mesh
    for modifier in list(obj.modifiers):
        obj.modifiers.remove(modifier)
    for face in mesh.polygons:
        face.use_smooth = len(face.vertices) == 4

def named_parts(prefix):
    return [o for o in bpy.data.objects if o.type == "MESH" and
            (o.name == prefix or (o.name.startswith(prefix + ".") and o.name[len(prefix)+1:].isdigit()))]

for name, rings in {
    "Body": [(-1,.84,.88,0),(-.5,.85,.90,0),(.35,1,1,0),(.82,.98,.92,0),(1,.64,.78,0)],
    "Coat back": [(-1,.77,.72,0),(-.35,.86,.90,0),(.55,1,1,0),(1,.82,.75,0)],
    "Sleeve": [(-1,.86,.86,0),(-.65,.90,.94,.20),(-.22,1,1,.58),(.30,1,1,.40),(.75,.95,.95,.12),(1,.88,.9,0)],
    "Trouser": [(-1,.82,.82,0),(-.55,.92,.9,0),(.25,1,1,0),(1,.92,.9,0)],
    "Boot": [(-1,.83,.82,0),(-.4,.88,.88,0),(.75,1,1,0),(1,.96,.96,0)],
    "Foot": [(-1,.95,.97,0),(-.35,1,1,0),(.45,.94,.91,.04),(1,.70,.68,.13)],
    "Cuff": [(-1,.92,.92,0),(0,1,1,0),(1,.96,.96,0)],
    "Collar": [(-1,.9,.85,0),(0,1,1,0),(1,.92,.92,0)],
}.items():
    for obj in named_parts(name):
        ring_surface(obj, rings)

root = bpy.data.objects["Character"]
skin = bpy.data.materials.get("Warm skin") or bpy.data.materials.get("Skin")
if skin is None:
    skin = bpy.data.objects["Face"].data.materials[0]
hair = bpy.data.objects["Hair crown"].data.materials[0]
panel = bpy.data.objects["Belt"].data.materials[0]

def oval_detail(name, location, scale, material, parent=root):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=10)
    obj = bpy.context.object
    obj.name = name
    obj.parent = parent
    obj.location = location
    obj.scale = scale
    obj.data.materials.append(material)
    for polygon in obj.data.polygons:
        polygon.use_smooth = True
    return obj

oval_detail("Nose bridge", (0,-.158,1.775), (.027,.034,.055), skin)
oval_detail("Nose tip", (0,-.181,1.756), (.035,.031,.027), skin)
oval_detail("Lower lip", (0,-.150,1.706), (.047,.012,.012), skin)
for side in (-1,1):
    oval_detail("Cheek", (side*.093,-.133,1.757), (.049,.025,.044), skin)
    # Dark hair locks at the temples soften the helmet-like outline.
    lock = oval_detail("Temple lock", (side*.15,-.055,1.85), (.043,.066,.13), hair)
    lock.rotation_euler[1] = side * -.22
for obj in named_parts("Foot"):
    oval_detail("Boot sole", (0,-.055,-.982), (.095,.167,.026), panel, obj.parent)

# Reduce the oversized head slightly while preserving the facial features.
head_parts = ("Face", "Ear", "Eye", "Brow", "Hair crown", "Hair back",
              "Swept fringe", "Nose bridge", "Nose tip", "Lower lip",
              "Cheek", "Temple lock")
pivot = (0, 0, 1.63)
for name in head_parts:
    for obj in named_parts(name):
        if obj.parent != root:
            continue
        for axis in range(3):
            obj.location[axis] = pivot[axis] + (obj.location[axis] - pivot[axis]) * .90
        obj.scale *= .90
