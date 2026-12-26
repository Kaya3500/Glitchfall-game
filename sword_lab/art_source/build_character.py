import bpy
import math
import os
import tempfile
from array import array
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
SPRITES = os.path.join(ROOT, "assets", "sprites")
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
scene = bpy.context.scene
scene.render.engine = "BLENDER_EEVEE"
scene.render.resolution_x = 128
scene.render.resolution_y = 128
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = "PNG"
scene.render.image_settings.color_mode = "RGBA"
scene.render.film_transparent = True
scene.view_settings.view_transform = "AgX"

def color(hexcode):
    values = [int(hexcode[i:i+2], 16) / 255 for i in (0, 2, 4)]
    return tuple(v / 12.92 if v < 0.04045 else ((v + 0.055) / 1.055) ** 2.4 for v in values) + (1,)

def material(name, hexcode, metal=0.0, rough=0.4, emission=0.0):
    m = bpy.data.materials.new(name)
    m.diffuse_color = color(hexcode)
    m.use_nodes = True
    p = m.node_tree.nodes.get("Principled BSDF")
    p.inputs["Base Color"].default_value = color(hexcode)
    p.inputs["Metallic"].default_value = metal
    p.inputs["Roughness"].default_value = rough
    p.inputs["Emission Color"].default_value = color(hexcode)
    p.inputs["Emission Strength"].default_value = emission
    return m

ink = material("Obsidian undersuit", "202039", .25)
armor = material("Violet ceramic", "6446A1", .4)
edge = material("Pearl alloy", "A8B9DC", .65, .28)
visor = material("Smoked visor", "090F24", .65, .18)
light = material("Ion cyan", "35E7FF", .15, .25, 3.0)
cloth = material("Deep indigo cloth", "312550", .05, .8)
scarf = material("Coral fabric", "FF476D", .0, .7)
gold = material("Amber trim", "FFB653", .6, .3)

def finish(obj, name, mat):
    obj.name = name
    obj.data.materials.append(mat)
    return obj

def orb(name, pos, scale, mat, subdivisions=2):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=subdivisions, radius=1, location=pos)
    o = bpy.context.object
    o.scale = scale
    return finish(o, name, mat)

def box(name, pos, size, mat, bevel=.035):
    bpy.ops.mesh.primitive_cube_add(size=1, location=pos)
    o = bpy.context.object
    o.dimensions = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    finish(o, name, mat)
    if bevel:
        mod = o.modifiers.new("Machined edges", "BEVEL")
        mod.width = bevel
        mod.segments = 2
        o.modifiers.new("Corner normals", "WEIGHTED_NORMAL")
    return o

def segment(name, start, end, r1, r2, mat):
    a, b = Vector(start), Vector(end)
    bpy.ops.mesh.primitive_cone_add(vertices=8, radius1=r1, radius2=r2,
        depth=(b-a).length, location=(a+b)/2)
    o = bpy.context.object
    o.rotation_euler = (b-a).to_track_quat("Z", "Y").to_euler()
    return finish(o, name, mat)

def pivot(name, pos):
    o = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(o)
    o.location = pos
    return o

def attach(obj, parent):
    bpy.context.view_layer.update()
    matrix = obj.matrix_world.copy()
    obj.parent = parent
    obj.matrix_world = matrix
    return obj

body = pivot("Character", (0, 0, 0))
attach(orb("Torso", (0, 0, 1.12), (.34, .23, .43), ink), body)
attach(box("Chest plate", (0, -.18, 1.23), (.52, .20, .51), armor, .09), body)
attach(box("Chest inset", (0, -.291, 1.25), (.22, .035, .25), edge), body)
attach(orb("Core", (0, -.325, 1.27), (.075, .035, .09), light), body)
attach(box("Belt", (0, 0, .88), (.59, .38, .12), cloth), body)
attach(box("Clasp", (0, -.22, .88), (.15, .07, .12), gold), body)
attach(orb("Helmet", (0, -.01, 1.68), (.39, .34, .39), armor, 2), body)
attach(box("Visor", (0, -.283, 1.68), (.61, .17, .24), visor, .075), body)
for x in (-.15, .15):
    attach(box("Visor light", (x, -.374, 1.70), (.16, .025, .038), light, .015), body)
attach(orb("Crest", (0, .0, 1.99), (.13, .24, .10), edge), body)
attach(orb("Collar", (0, .01, 1.49), (.38, .29, .13), scarf), body)

# Faceted cape with a scalloped hem.
verts = []
for row in range(4):
    for col in range(9):
        u = col / 8
        v = row / 3
        x = (u - .5) * (.67 + .35 * v)
        y = .15 + .20 * v + .045 * math.cos(u * math.pi * 8)
        z = 1.46 - v * .91 + (.045 * math.cos(u * math.pi * 8) if row == 3 else 0)
        verts.append((x, y, z))
faces = [(r*9+c, r*9+c+1, (r+1)*9+c+1, (r+1)*9+c)
    for r in range(3) for c in range(8)]
mesh = bpy.data.meshes.new("Cape mesh")
mesh.from_pydata(verts, [], faces)
mesh.update()
cape = bpy.data.objects.new("Cape", mesh)
bpy.context.collection.objects.link(cape)
cape.data.materials.append(cloth)
attach(cape, body)

legs, arms = [], []
for side in (-1, 1):
    x = side * .19
    leg = pivot("Hip", (x, 0, .83))
    attach(leg, body)
    attach(segment("Thigh", (x, 0, .83), (x, 0, .46), .145, .12, ink), leg)
    attach(orb("Knee", (x, -.035, .46), (.14, .15, .14), edge), leg)
    attach(segment("Greave", (x, 0, .45), (x, 0, .15), .12, .105, armor), leg)
    attach(box("Boot", (x, -.08, .11), (.25, .40, .18), edge), leg)
    legs.append(leg)
    arm = pivot("Shoulder", (side * .36, 0, 1.39))
    attach(arm, body)
    attach(orb("Pauldron", (side * .38, 0, 1.37), (.19, .23, .17), edge), arm)
    attach(segment("Upper arm", (side*.4, 0, 1.32), (side*.48, 0, 1.06), .105, .09, ink), arm)
    attach(segment("Gauntlet", (side*.48, 0, 1.07), (side*.52, -.03, .86), .125, .09, armor), arm)
    attach(orb("Glove", (side*.52, -.03, .83), (.10, .11, .13), ink), arm)
    arms.append(arm)

for i in range(3):
    ribbon = box("Scarf tail", (-.20-i*.13, .24+i*.07, 1.48-i*.05),
        (.38, .055, .12-i*.018), scarf, .025)
    ribbon.rotation_euler[1] = -.16
    attach(ribbon, body)

def area(name, pos, energy, hexcode, size):
    bpy.ops.object.light_add(type="AREA", location=pos)
    o = bpy.context.object
    o.name = name
    o.data.energy = energy
    o.data.color = color(hexcode)[:3]
    o.data.shape = "DISK"
    o.data.size = size
    o.rotation_euler = (Vector((0, 0, 1)) - o.location).to_track_quat("-Z", "Y").to_euler()

area("Key", (1, -4, 5), 420, "E0E7FF", 4)
area("Cyan rim", (3, 2, 3), 320, "45DFFF", 3)
area("Coral rim", (-3, 1, 2.5), 250, "FF417B", 3)
bpy.ops.object.camera_add(location=(3.4, -6.4, 4.2))
cam = bpy.context.object
cam.rotation_euler = (Vector((0, 0, 1.0)) - cam.location).to_track_quat("-Z", "Y").to_euler()
cam.data.type = "ORTHO"
cam.data.ortho_scale = 2.85
scene.camera = cam

# Four idle poses and four running poses.
for frame in range(1, 9):
    phase = (frame - 1) * math.pi / 2
    running = frame >= 5
    for i, leg in enumerate(legs):
        leg.rotation_euler[0] = (math.sin(phase) * .72 * (-1 if i else 1)) if running else 0
        leg.keyframe_insert(data_path="rotation_euler", frame=frame)
    for i, arm in enumerate(arms):
        arm.rotation_euler[0] = (math.sin(phase) * .5 * (1 if i else -1)) if running else .025 * math.sin(phase)
        arm.keyframe_insert(data_path="rotation_euler", frame=frame)
    body.location.z = (.035 * abs(math.sin(phase)) if running else .012 * math.sin(phase))
    body.keyframe_insert(data_path="location", frame=frame)
    body.keyframe_insert(data_path="rotation_euler", frame=frame)

# Four poses for each of the three combo animations.
poses = [
    [(0, 0, 0), (-.9, 0, -.5), (-1.5, 0, .5), (-.3, 0, .2)],
    [(0, 0, 0), (-.6, 0, .6), (-1.5, 0, -.6), (-.3, 0, -.2)],
    [(0, 0, 0), (-1.7, 0, -.4), (-.9, 0, .5), (-.2, 0, .1)],
]
for attack, sequence in enumerate(poses):
    for step, rotation in enumerate(sequence):
        frame = 9 + attack * 4 + step
        for i, arm in enumerate(arms):
            arm.rotation_euler = rotation if i == 1 else (rotation[0] * .22, 0, -rotation[2] * .3)
            arm.keyframe_insert(data_path="rotation_euler", frame=frame)
        for leg in legs:
            leg.rotation_euler = (0, 0, 0)
            leg.keyframe_insert(data_path="rotation_euler", frame=frame)
        body.location.z = 0
        body.rotation_euler[2] = rotation[2] * .35
        body.keyframe_insert(data_path="location", frame=frame)
        body.keyframe_insert(data_path="rotation_euler", frame=frame)
scene.frame_start = 1
scene.frame_end = 20
scene.frame_set(1)
orientation = pivot("Facing direction", (0, 0, 0))
attach(body, orientation)
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(HERE, "Glitchfall_Duelist.blend"))
os.makedirs(SPRITES, exist_ok=True)
frame_path = os.path.join(HERE, "render_frame.png")
directions = (118, 28, -62, 208)  # screen right, down, left, up
for mode, frames in (("idle", range(1, 5)), ("run", range(5, 9)), ("attack", range(9, 21))):
    width = len(frames) * len(directions) * 128
    sheet = bpy.data.images.new("Duelist " + mode, width=width, height=128, alpha=True)
    sheet.alpha_mode = "STRAIGHT"
    pixels = [0.0] * (width * 128 * 4)
    for direction, degrees in enumerate(directions):
        orientation.rotation_euler[2] = math.radians(degrees)
        for frame_index, frame in enumerate(frames):
            cell = direction * len(frames) + frame_index
            scene.frame_set(frame)
            scene.render.filepath = frame_path
            bpy.ops.render.render(write_still=True)
            frame_image = bpy.data.images.load(scene.render.filepath, check_existing=False)
            data = list(frame_image.pixels[:])
            bpy.data.images.remove(frame_image)
            for y in range(128):
                start = y * 128 * 4
                dest = (y * width + cell * 128) * 4
                pixels[dest:dest+128*4] = data[start:start+128*4]
    sheet.pixels.foreach_set(array("f", pixels))
    sheet.filepath_raw = os.path.join(SPRITES, "duelist_v2_" + mode + ".png")
    sheet.file_format = "PNG"
    sheet.save()
if os.path.exists(frame_path):
    os.remove(frame_path)
