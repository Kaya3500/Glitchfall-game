"""Add articulated local joints and a flexible coat surface to Nocturne."""
import bpy
import math
from mathutils import Vector, Matrix

def segment_matrix(start, end):
    direction = Vector(end) - Vector(start)
    rotation = Vector((0, 0, -1)).rotation_difference(direction.normalized())
    return Matrix.Translation(Vector(start)) @ rotation.to_matrix().to_4x4()

def joint(name, parent, transform):
    obj = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(obj)
    obj.empty_display_type = "PLAIN_AXES"
    obj.empty_display_size = .06
    obj.parent = parent
    obj.rotation_mode = "QUATERNION"
    obj.matrix_basis = transform
    return obj

def sleeve_segment(name, parent, length, radii, material):
    vertices, faces = [], []
    count = 16
    for fraction, rx, ry in radii:
        for i in range(count):
            angle = math.tau * i / count
            vertices.append((rx*math.cos(angle), ry*math.sin(angle), -length*fraction))
    faces.append(tuple(range(count)))
    for row in range(len(radii)-1):
        for i in range(count):
            a = row*count+i
            b = row*count+(i+1)%count
            faces.append((a,a+count,b+count,b))
    faces.append(tuple(reversed(range((len(radii)-1)*count,len(radii)*count))))
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(vertices, [], faces)
    mesh.update()
    mesh.materials.append(material)
    for face in mesh.polygons:
        face.use_smooth = len(face.vertices) == 4
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.parent = parent
    return obj

for arm_name, sleeve_name, side in (("Arm","Sleeve",-1),("Arm.001","Sleeve.001",1)):
    arm = bpy.data.objects[arm_name]
    sleeve = bpy.data.objects[sleeve_name]
    material = sleeve.data.materials[0]
    shoulder = Vector((0,0,-.035))
    elbow = Vector((side*.016,.050,-.225))
    wrist = Vector((0,-.01,-.445))
    upper_matrix = segment_matrix(shoulder, elbow)
    lower_matrix = segment_matrix(elbow, wrist)
    upper = joint(arm_name+" upper sleeve joint", arm, upper_matrix)
    lower = joint(arm_name+" elbow joint", upper, upper_matrix.inverted() @ lower_matrix)
    hand_matrix = Matrix.Translation(wrist)
    hand = joint(arm_name+" wrist joint", lower, lower_matrix.inverted() @ hand_matrix)
    sleeve_segment(arm_name+" upper sleeve", upper, (elbow-shoulder).length,
                   [(0,.085,.09),(.35,.081,.086),(.8,.071,.075),(1,.069,.073)], material)
    sleeve_segment(arm_name+" forearm sleeve", lower, (wrist-elbow).length,
                   [(0,.069,.073),(.3,.074,.077),(.75,.067,.071),(1,.061,.066)], material)
    # Keep the original hand, cuffs and any attached visual at the same rest transform.
    for obj in list(arm.children):
        if not (obj.name.startswith(("Hand", "Cuff")) or "| character visual" in obj.name):
            continue
        if obj.type in {"MESH","EMPTY"}:
            original = obj.matrix_basis.copy()
            obj.parent = hand
            obj.matrix_basis = hand_matrix.inverted() @ original
    bpy.data.objects.remove(sleeve, do_unlink=True)

coat = bpy.data.objects["Long coat tails"]
if coat.data.shape_keys is None:
    coat.shape_key_add(name="Basis")
    sway = coat.shape_key_add(name="Cloth sway")
    for point in sway.data:
        weight = max(0, min(1, (1.06-point.co.z)/.8))
        point.co.x += .075 * weight * weight
    sway.slider_min = -1
    sway.slider_max = 1

