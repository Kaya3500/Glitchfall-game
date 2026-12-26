"""Render four directional animation frames from the editable rusher scene."""
import bpy
import math
import os
import sys
from mathutils import Matrix, Vector

root = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
animal = next((name for name in ['rabbit', 'minotaur', 'mantis', 'orc', 'wraith', 'conductor'] if '--' in sys.argv and name in sys.argv[sys.argv.index('--')+1:]), 'boar')
model = animal if animal != 'boar' else 'rusher'
bpy.ops.wm.open_mainfile(filepath=os.path.join(root, 'tools', 'blender', 'models', model + '.blend'))
scene = bpy.context.scene
objects = [o for o in scene.objects if o.type == 'MESH']
base = {o.name: o.matrix_world.copy() for o in objects}
scene.render.resolution_x = 192 if animal in ['minotaur', 'mantis', 'orc', 'wraith', 'conductor'] else 128
scene.render.resolution_y = scene.render.resolution_x
scene.render.resolution_percentage = 100
scene.camera.data.ortho_scale = {'minotaur': 5.1, 'mantis': 4.5, 'orc': 4.9, 'wraith': 4.7, 'conductor': 5.6}.get(animal, 3.25)
if animal in ['minotaur', 'mantis', 'orc', 'wraith', 'conductor']:
    # Quantized world-space lighting gives the boss a readable cel-shaded finish.
    scene.render.engine = 'CYCLES'
    scene.cycles.samples = 8
    scene.view_settings.view_transform = 'Standard'
    for mat in bpy.data.materials:
        if not mat.users: continue
        color = tuple(mat.diffuse_color)
        mat.use_nodes = True
        nodes = mat.node_tree.nodes
        links = mat.node_tree.links
        nodes.clear()
        geom = nodes.new('ShaderNodeNewGeometry')
        dot = nodes.new('ShaderNodeVectorMath'); dot.operation = 'DOT_PRODUCT'
        dot.inputs[1].default_value = (-.35, -.48, .80)
        links.new(geom.outputs['Normal'], dot.inputs[0])
        ramp = nodes.new('ShaderNodeValToRGB')
        ramp.color_ramp.interpolation = 'CONSTANT'
        ramp.color_ramp.elements.remove(ramp.color_ramp.elements[1])
        ramp.color_ramp.elements[0].position = 0
        ramp.color_ramp.elements[0].color = tuple(c*.40 for c in color[:3]) + (1,)
        mid = ramp.color_ramp.elements.new(.32)
        mid.color = tuple(c*.74 for c in color[:3]) + (1,)
        light = ramp.color_ramp.elements.new(.70)
        light.color = tuple(min(1,c*1.18) for c in color[:3]) + (1,)
        links.new(dot.outputs['Value'], ramp.inputs[0])
        emission = nodes.new('ShaderNodeEmission')
        links.new(ramp.outputs['Color'], emission.inputs['Color'])
        output = nodes.new('ShaderNodeOutputMaterial')
        links.new(emission.outputs[0], output.inputs['Surface'])
out = os.path.join(root, 'assets', 'enemies', animal)
os.makedirs(out, exist_ok=True)

for direction, angle in [('down', 0), ('right', 90), ('up', 180), ('left', -90)]:
    for mode, count in [('idle', 2), ('run', 4), ('attack', 3)]:
        for frame in range(count):
            phase = 2 * math.pi * frame / count
            if mode == 'run':
                bob = .045 * abs(math.sin(phase))
                pitch = .045 * math.cos(phase * 2)
            elif mode == 'attack':
                pitch = [-.10, .20, .06][frame]
                bob = [0, -.04, 0][frame]
            else:
                bob = .012 * math.sin(phase)
                pitch = 0
            turn = Matrix.Rotation(math.radians(angle), 4, 'Z')
            body = Matrix.Translation((0, 0, bob)) @ Matrix.Rotation(pitch, 4, 'X')
            for obj in objects:
                local = Matrix.Identity(4)
                if obj.name.startswith('BoarLeg_') and mode == 'run':
                    _, x, y, _ = obj.name.split('_')
                    diagonal = (float(x) > 0) == (float(y) > 0)
                    swing = .42 * math.cos(phase) * (1 if diagonal else -1)
                    pivot = Vector((float(x), float(y), -.36 if animal == 'conductor' else (-.49 if animal == 'orc' else (-.60 if animal == 'minotaur' else -.26))))
                    local = Matrix.Translation(pivot) @ Matrix.Rotation(swing, 4, 'X') @ Matrix.Translation(-pivot)
                if animal == 'rabbit' and obj.name.startswith('RabbitEar_'):
                    side = float(obj.name.split('_')[1])
                    pivot = Vector((side*.24, -.26, .30))
                    sway = (.18 * math.sin(phase) if mode == 'run' else .035 * math.sin(phase))
                    if mode == 'attack': sway = [-.20, .28, .08][frame]
                    local = Matrix.Translation(pivot) @ Matrix.Rotation(sway, 4, 'X') @ Matrix.Translation(-pivot)
                if animal == 'minotaur' and obj.name.startswith(('Arm', 'Hand', 'Shoulder', 'Biceps', 'Forearm', 'Bracer', 'Knuckle')):
                    side = 1 if base[obj.name].translation.x > 0 else -1
                    pivot = Vector((side*.76, .03, .79))
                    swing = .16 * math.cos(phase) * side if mode == 'run' else 0
                    if mode == 'attack': swing = [-.65, .85, .22][frame]
                    local = Matrix.Translation(pivot) @ Matrix.Rotation(swing, 4, 'X') @ Matrix.Translation(-pivot)
                if animal == 'mantis' and obj.name.startswith('MantisLeg_'):
                    _, side, y, _ = obj.name.split('_')
                    pivot = Vector((float(side)*.24, float(y), -.20))
                    swing = .24*math.cos(phase)*(1 if (float(side)>0)==(float(y)>.4) else -1) if mode=='run' else 0
                    local = Matrix.Translation(pivot) @ Matrix.Rotation(swing, 4, 'X') @ Matrix.Translation(-pivot)
                if animal == 'mantis' and obj.name.startswith('MantisArm_'):
                    side = float(obj.name.split('_')[1])
                    pivot = Vector((side*.25,-.32,.64))
                    swing = [-.65,.80,.20][frame] if mode=='attack' else .07*math.sin(phase)
                    local = Matrix.Translation(pivot) @ Matrix.Rotation(swing, 4, 'X') @ Matrix.Translation(-pivot)
                if animal == 'orc' and obj.name.startswith(('Arm', 'Forearm', 'Hand', 'Shoulder', 'Knuckle', 'Club')):
                    side = 1 if base[obj.name].translation.x > 0 else -1
                    pivot = Vector((side*.79,.02,.57))
                    swing = .18*math.cos(phase)*side if mode=='run' else 0
                    if mode=='attack': swing = [-.65,.85,.20][frame]
                    local = Matrix.Translation(pivot) @ Matrix.Rotation(swing,4,'X') @ Matrix.Translation(-pivot)
                if animal == 'wraith' and obj.name.startswith(('Sleeve','Bracer','Gloved','Sword','Shield')):
                    side = 1 if base[obj.name].translation.x > 0 else -1
                    if obj.name.startswith('Sword'): side = 1
                    if obj.name.startswith('Shield'): side = -1
                    pivot = Vector((side*.47,.02,.63))
                    swing = .12*math.cos(phase)*side if mode=='run' else 0
                    if mode=='attack': swing = [-.40,.55,.12][frame] if side>0 else -.12
                    local = Matrix.Translation(pivot) @ Matrix.Rotation(swing,4,'X') @ Matrix.Translation(-pivot)
                if animal == 'conductor' and obj.name.startswith('CArm_'):
                    _, side, row, _ = obj.name.split('_')
                    side, row = float(side), int(row)
                    pivot = Vector((side*(.49 if row==0 else .43), .02 if row==0 else .36, .72 if row==0 else .66))
                    swing = .15*math.cos(phase)*(1 if (side>0)==(row==0) else -1) if mode=='run' else 0
                    if mode=='attack': swing = [-.35,.50,.15][frame] * (1 if row==0 else -1)
                    local = Matrix.Translation(pivot) @ Matrix.Rotation(swing,4,'X') @ Matrix.Translation(-pivot)
                obj.matrix_world = turn @ body @ local @ base[obj.name]
            scene.render.filepath = os.path.join(out, f'{mode}_{direction}_{frame}.png')
            bpy.ops.render.render(write_still=True)
print('Boar directional frames rendered')
