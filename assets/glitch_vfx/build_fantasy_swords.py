"""Build the stylized Riftglass and Voidglass art props in Blender."""
import bpy
import math
from pathlib import Path
from mathutils import Vector

out = Path(__file__).resolve().parent
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
scene = bpy.context.scene
scene.render.engine = "BLENDER_EEVEE"
scene.render.resolution_x = 1200
scene.render.resolution_y = 900
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = "PNG"
scene.view_settings.view_transform = "AgX"

def material(name, color, metallic=0, roughness=0.35, emission=0):
    m = bpy.data.materials.new(name)
    m.diffuse_color = (*color, 1)
    m.use_nodes = True
    p = m.node_tree.nodes.get("Principled BSDF")
    p.inputs["Base Color"].default_value = (*color, 1)
    p.inputs["Metallic"].default_value = metallic
    p.inputs["Roughness"].default_value = roughness
    p.inputs["Emission Color"].default_value = (*color, 1)
    p.inputs["Emission Strength"].default_value = emission
    return m

obsidian = material("Obsidian | enamel", (0.025, 0.032, 0.055), .8, .24)
silver = material("Titanium | bevel", (0.3, 0.39, 0.49), .85, .22)
inlay = material("Dark woven grip", (0.055, 0.032, 0.085), .35, .48)
cyan = material("Riftglass | cyan", (.015, .65, .95), .35, .18, 1.3)
violet = material("Voidglass | violet", (.43, .035, .85), .4, .2, 1.3)
ice = material("Riftglass | core", (.5, .95, 1), .15, .2, 3)
pink = material("Voidglass | core", (.85, .3, 1), .15, .2, 2)
deep_cyan = material("Riftglass | deep facets", (.008, .19, .36), .5, .22, .5)
deep_violet = material("Voidglass | deep facets", (.18, .012, .4), .5, .22, .5)
dark_blade = material("Obsidian | dark blade", (.018, .022, .03), .85, .19)
dark_facet = material("Obsidian | reflected facet", (.065, .075, .09), .8, .23)
pale_blade = material("Glacier | pale blade", (.62, .91, .94), .4, .21, .5)
teal_blade = material("Glacier | teal facet", (.035, .47, .48), .5, .22, .6)
teal_core = material("Glacier | luminous teal", (.05, .85, .75), .2, .24, 2)
black_wrap = material("Black leather", (.018, .014, .015), .2, .48)

def mesh(name, verts, faces, mats, indices=None):
    data = bpy.data.meshes.new(name)
    data.from_pydata(verts, [], faces)
    data.update()
    obj = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(obj)
    for m in mats:
        data.materials.append(m)
    if indices:
        for face, index in zip(data.polygons, indices):
            face.material_index = index
    return obj

def gem(name, pos, scale, mat):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=1, location=pos)
    obj = bpy.context.object
    obj.name = name
    obj.scale = scale
    obj.data.materials.append(mat)
    return obj

def tube(name, points, radius, mat):
    curve = bpy.data.curves.new(name, "CURVE")
    curve.dimensions = "3D"
    curve.resolution_u = 16
    curve.bevel_depth = radius
    curve.bevel_resolution = 2
    spline = curve.splines.new("POLY")
    spline.points.add(len(points)-1)
    for p, co in zip(spline.points, points):
        p.co = (*co, 1)
    obj = bpy.data.objects.new(name, curve)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(mat)
    return obj

for index, (name, glow, core) in enumerate((("Obsidian", dark_blade, dark_facet), ("Glacier", pale_blade, teal_core))):
    collection = bpy.data.collections.new(name)
    scene.collection.children.link(collection)
    bpy.context.view_layer.active_layer_collection = bpy.context.view_layer.layer_collection.children[name]
    x = -1.15 if index == 0 else 1.15
    # Faceted, asymmetric crystal silhouette with a bright inset spine.
    sections = [(0.10, .055, 0), (.28, .095, 0), (.65, .082, 0),
                (2.55, .065, 0), (2.78, .048, 0), (2.98, .001, 0)]
    verts, faces, ids = [], [], []
    for z, width, bend in sections:
        verts.extend([(x+bend-width, 0, z), (x+bend, -.045*width/.095, z),
                      (x+bend+width, 0, z), (x+bend, .045*width/.095, z)])
    for j in range(len(sections)-1):
        for k in range(4):
            a, b = j*4+k, j*4+(k+1)%4
            faces.extend([(a, b, b+4), (a, b+4, a+4)])
            ids.extend([0 if k % 2 else 1, 1 if j % 2 else 0])
    mesh(name+" | blade facets", verts, faces, [glow, core if index == 0 else teal_blade], ids)
    # Narrow reflective edge lines and a small visual mark near the tip.
    for side in (-1, 1):
        tube(name+" | edge highlight", [(x+b+side*w, 0, z) for z,w,b in sections],
             .005, silver if index == 0 else ice)
    if index == 0:
        gem(name+" | silver mark", (x, -.043, 2.63), (.022,.01,.04), silver)
    else:
        tube(name+" | teal inset", [(x,-.05,.30),(x,-.049,.85),(x,-.038,1.65)], .018, teal_core)
    # Angular silver ornament, matching the reference's compact silhouette.
    outline = [(-.35,.03),(-.15,.055),(-.08,.17),(0,.09),(.08,.17),
               (.15,.055),(.35,.03),(.17,-.035),(.08,-.095),(0,-.06),
               (-.08,-.095),(-.17,-.035)]
    vv = [(x+dx, y, z) for y in (-.045,.045) for dx,z in outline]
    n = len(outline)
    ff = [tuple(range(n-1,-1,-1)), tuple(range(n,2*n))]
    ff.extend((j,(j+1)%n,(j+1)%n+n,j+n) for j in range(n))
    mesh(name+" | pointed silver ornament", vv, ff, [silver if index == 0 else teal_core])
    gem(name+" | central jewel", (x,-.055,.035), (.06,.035,.075), silver if index == 0 else ice)
    # Small decorative curves on the dark version.
    if index == 0:
        for side in (-1, 1):
            tube(name+" | silver flourish", [(x+side*.10,-.04,.02),
                 (x+side*.18,-.04,.14),(x+side*.16,-.04,.25)], .022, silver)
    tube(name+" | grip", [(x, 0, -.83), (x, 0, -.08)], .065, black_wrap if index == 0 else teal_blade)
    for j in range(7):
        z = -.80 + j*.10
        points = [(x+.068*math.cos(a*math.tau/24), .068*math.sin(a*math.tau/24),
                   z+.028*math.sin(a*math.tau/24)) for a in range(25)]
        tube(name+" | grip detail", points, .008, dark_facet if index == 0 else teal_core)
    gem(name+" | terminal accent", (x, 0, -.86), (.07,.065,.085), silver if index == 0 else teal_blade)

bpy.context.view_layer.active_layer_collection = bpy.context.view_layer.layer_collection
def aim(obj, target):
    obj.rotation_euler = (Vector(target)-obj.location).to_track_quat("-Z", "Y").to_euler()

bpy.ops.object.camera_add(location=(.8, -10, 2.3))
camera = bpy.context.object
aim(camera, (0, 0, 1.0))
camera.data.type = "ORTHO"
camera.data.ortho_scale = 6.0
scene.camera = camera
for loc, energy, color, size in [
    ((-3,-4,5), 650, (.55,.82,1), 4),
    ((3,-2,3), 550, (.8,.5,1), 3),
    ((0,2,4), 800, (.3,.65,1), 3)]:
    bpy.ops.object.light_add(type="AREA", location=loc)
    light = bpy.context.object
    light.data.energy = energy
    light.data.color = color
    light.data.shape = "DISK"
    light.data.size = size
    aim(light, (0,0,1))
scene.world.color = (.025,.025,.045)
scene.render.filepath = str(out / "fantasy_swords_preview.png")
for area in bpy.context.screen.areas:
    if area.type == "VIEW_3D":
        area.spaces.active.region_3d.view_perspective = "CAMERA"
        area.spaces.active.shading.type = "MATERIAL"
bpy.ops.wm.save_as_mainfile(filepath=str(out / "fantasy_swords.blend"))
bpy.ops.render.render(write_still=True)
