"""Build the editable Ragout Rabbit model for directional sprite rendering."""
import bpy
import os
import math
from mathutils import Vector

root = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)

def mat(name, color):
    m = bpy.data.materials.new(name)
    m.diffuse_color = (*color, 1)
    return m

fur = mat('Pearl grey fur', (.68, .63, .70))
shade = mat('Warm fur shadows', (.40, .32, .40))
pink = mat('Rose inner ears', (.78, .30, .43))
eyes = mat('Pink eyes', (1, .12, .28))
nose = mat('Nose and mouth', (.19, .08, .15))
ivory = mat('Ivory teeth', (.95, .85, .68))

def oval(name, pos, scale, material, rotation=(0, 0, 0)):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=24, ring_count=16, location=pos)
    obj = bpy.context.object
    obj.name = name
    obj.scale = scale
    obj.rotation_euler = rotation
    obj.data.materials.append(material)
    for face in obj.data.polygons:
        face.use_smooth = True
    return obj

oval('Body', (0, .20, -.03), (.53, .76, .48), fur)
oval('Chest', (0, -.32, -.09), (.45, .47, .41), fur)
oval('Head', (0, -.58, .08), (.46, .44, .42), fur)
oval('Tail', (0, .89, .07), (.24, .24, .24), fur)
for side in [-1, 1]:
    x = side * .39
    oval('Haunch', (x, .42, -.22), (.28, .39, .32), fur)
    for y in [-.45, .49]:
        oval('BoarLeg_%s_%s_upper' % (x, y), (x, y, -.36), (.16, .21, .23), fur)
        oval('BoarLeg_%s_%s_hoof' % (x, y), (x, y-.13, -.53), (.16, .25, .12), shade)
    tilt = (math.radians(-22), side * .18, 0)
    oval('RabbitEar_%s_outer' % side, (side*.24, -.26, .68), (.15, .18, .57), fur, tilt)
    oval('RabbitEar_%s_inner' % side, (side*.24, -.405, .70), (.092, .065, .43), pink, tilt)
    oval('Eye rim', (side*.32, -.87, .17), (.16, .105, .15), shade)
    oval('Eye', (side*.33, -.94, .19), (.12, .075, .11), eyes)
    oval('Eye glint', (side*.35, -.996, .23), (.035, .025, .035), ivory)
    oval('Cheek', (side*.21, -.90, -.10), (.20, .17, .16), fur)
    oval('Tooth', (side*.065, -.99, -.20), (.055, .07, .13), ivory)
oval('Nose', (0, -1.045, -.015), (.115, .085, .075), nose)
oval('Mouth', (0, -.94, -.18), (.18, .10, .13), nose)

scene = bpy.context.scene
scene.render.engine = 'BLENDER_WORKBENCH'
scene.display.shading.light = 'STUDIO'
scene.display.shading.color_type = 'MATERIAL'
scene.display.shading.show_cavity = True
scene.display.shading.cavity_type = 'BOTH'
scene.display.shading.show_shadows = True
scene.render.film_transparent = True
scene.render.image_settings.file_format = 'PNG'
bpy.ops.object.camera_add(location=(0, -6, 4.5))
cam = bpy.context.object
cam.rotation_euler = (Vector((0, 0, 0))-cam.location).to_track_quat('-Z', 'Y').to_euler()
cam.data.type = 'ORTHO'
cam.data.ortho_scale = 3.25
scene.camera = cam
folder = os.path.join(root, 'tools', 'blender', 'models')
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(folder, 'rabbit.blend'), compress=True)
