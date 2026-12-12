"""Blender --background --factory-startup --python tools/build_helicopter.py

Helicóptero policial propio de Puerto Cobre, en metros y hacia -Z de Godot
No importa build_models.py porque ese archivo ejecuta sus generadores al cargarse
"""
import math
from pathlib import Path

import bpy
from mathutils import Vector

REPO = Path(__file__).resolve().parents[1]


def point(godot):
    return Vector((godot[0], -godot[2], godot[1]))


def material(name, color, metallic=0.0, roughness=0.6):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*color, 1)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get('Principled BSDF')
    bsdf.inputs['Base Color'].default_value = (*color, 1)
    bsdf.inputs['Metallic'].default_value = metallic
    bsdf.inputs['Roughness'].default_value = roughness
    return mat


def empty(name, position=(0, 0, 0), parent=None):
    obj = bpy.data.objects.new(name, None)
    bpy.context.scene.collection.objects.link(obj)
    obj.parent = parent
    obj.location = point(position)
    return obj


def finish(obj, name, position, mat, parent):
    obj.name = name
    obj.parent = parent
    obj.location = point(position)
    obj.data.materials.append(mat)
    return obj


def bevel(obj, width):
    mod = obj.modifiers.new('Bordes trabajados', 'BEVEL')
    mod.width = width
    mod.segments = 2
    mod.limit_method = 'ANGLE'
    mod.harden_normals = True


def box(name, size, position, mat, parent, rounding=0.04):
    bpy.ops.mesh.primitive_cube_add(size=1)
    obj = bpy.context.object
    obj.dimensions = (size[0], size[2], size[1])
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    finish(obj, name, position, mat, parent)
    if rounding:
        bevel(obj, rounding)
    return obj


def oval(name, size, position, mat, parent):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=20, ring_count=10, radius=1)
    obj = finish(bpy.context.object, name, position, mat, parent)
    obj.scale = (size[0], size[2], size[1])
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    mod = obj.modifiers.new('Cabina redondeada', 'SUBSURF')
    mod.levels = 1
    for polygon in obj.data.polygons:
        polygon.use_smooth = True
    return obj


def tube(name, start, end, radius, mat, parent, end_radius=None):
    axis = point(end) - point(start)
    bpy.ops.mesh.primitive_cone_add(
        vertices=12, radius1=radius,
        radius2=radius if end_radius is None else end_radius, depth=axis.length,
    )
    middle = tuple((a + b) * 0.5 for a, b in zip(start, end))
    obj = finish(bpy.context.object, name, middle, mat, parent)
    obj.rotation_euler = axis.to_track_quat('Z', 'Y').to_euler()
    bevel(obj, 0.015)
    return obj


def lettering(side, mat, parent):
    data = bpy.data.curves.new('Letrero POLICÍA', 'FONT')
    data.body = 'POLICÍA'
    data.size = 0.5
    data.align_x = 'CENTER'
    data.align_y = 'CENTER'
    data.extrude = 0.002
    data.font = bpy.data.fonts.load(str(REPO / 'assets/fonts/barlow-condensed.ttf'))
    obj = bpy.data.objects.new('Policía estribor' if side > 0 else 'Policía babor', data)
    bpy.context.scene.collection.objects.link(obj)
    obj.parent = parent
    obj.location = point((side * 1.22, -0.48, 0.2))
    obj.rotation_euler = (math.pi / 2, 0, side * math.pi / 2)
    data.materials.append(mat)
    bpy.ops.object.select_all(action='DESELECT')
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.convert(target='MESH')


def build_helicopter():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.unit_settings.system = 'METRIC'
    scene.unit_settings.scale_length = 1.0
    navy = material('Azul marino policial', (0.027, 0.052, 0.11))
    white = material('Blanco marfil', (0.86, 0.83, 0.73))
    stripe = material('Franja azul claro', (0.13, 0.34, 0.47))
    glass = material('Cristal azul', (0.18, 0.49, 0.64), 0.35, 0.2)
    steel = material('Herrajes', (0.08, 0.1, 0.12), 0.5, 0.4)
    rubber = material('Palas y patines', (0.012, 0.018, 0.025))
    root = empty('PoliceHelicopter')
    root['authoring'] = 'Modelado para Puerto Cobre mediante tools/build_helicopter.py'
    oval('Fuselaje', (1.2, 1.05, 2.45), (0, 0, 0), navy, root)
    oval('Vientre blanco', (1.16, 0.66, 2.37), (0, -0.42, -0.05), white, root)
    oval('Cabina acristalada', (1.13, 0.84, 1.47), (0, 0.32, -1.45), glass, root)
    tube('Marco central parabrisas', (0, 1.04, -1.5), (0, 0.02, -2.91), 0.045, navy, root)
    oval('Cubierta de turbina', (0.72, 0.4, 1.25), (0, 1, 0.6), navy, root)
    for side in (-1, 1):
        box('Franja lateral', (0.04, 0.16, 2.7), (side * 1.16, -0.23, 0.15), stripe, root, 0.015)
        box('Ventanilla de puerta', (0.045, 0.5, 0.7), (side * 1.17, 0.38, 0.38), glass, root)
        box('Manija', (0.07, 0.06, 0.3), (side * 1.2, -0.01, 0.75), steel, root, 0.015)
        for z in (-1.1, 1.1):
            tube('Soporte de patín', (side * 0.9, -0.7, z), (side * 1.18, -1.35, z), 0.065, steel, root)
        tube('Patín', (side * 1.18, -1.35, -1.9), (side * 1.18, -1.35, 1.9), 0.085, rubber, root)
        tube('Punta curvada del patín', (side * 1.18, -1.35, -1.9), (side * 1.18, -1.07, -2.25), 0.085, rubber, root)
        lettering(side, navy, root)
    tube('Cola cónica', (0, 0.25, 2), (0, 0.8, 6.5), 0.42, navy, root, 0.13)
    fin = box('Deriva', (0.14, 1.7, 1.35), (0, 1.03, 6.22), navy, root)
    fin.rotation_euler.x = -0.25
    box('Estabilizador blanco', (2.7, 0.1, 0.65), (0, 0.61, 5.3), white, root)
    tube('Mástil', (0, 1, 0.1), (0, 1.7, 0.1), 0.12, steel, root)
    main = empty('MainRotor', (0, 1.7, 0.1), root)
    oval('Buje principal', (0.3, 0.12, 0.3), (0, 0, 0), steel, main)
    for angle in (0, math.pi / 2):
        blade = box('Pala principal', (10, 0.055, 0.26), (0, 0, 0), rubber, main, 0.01)
        blade.rotation_euler.z = angle
        for side in (-1, 1):
            tip = box('Punta blanca', (0.4, 0.06, 0.27), (side * 4.8 * math.cos(angle), 0, -side * 4.8 * math.sin(angle)), white, main, 0.01)
            tip.rotation_euler.z = angle
    tail = empty('TailRotor', (0.29, 1.05, 6.25), root)
    box('Pala de cola vertical', (0.06, 1.9, 0.16), (0, 0, 0), rubber, tail, 0.01)
    box('Pala de cola horizontal', (0.06, 0.16, 1.9), (0, 0, 0), white, tail, 0.01)
    oval('Carcasa de reflector', (0.28, 0.22, 0.32), (0, -0.9, -1.6), steel, root)
    bpy.ops.object.select_all(action='SELECT')
    bpy.context.view_layer.objects.active = root
    (REPO / 'assets/models').mkdir(parents=True, exist_ok=True)
    (REPO / 'art').mkdir(parents=True, exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=str(REPO / 'assets/models/police_heli.glb'),
        export_format='GLB', use_selection=True, export_apply=True,
        export_animations=False, export_yup=True, export_extras=True,
    )
    bpy.ops.file.pack_all()
    bpy.ops.wm.save_as_mainfile(filepath=str(REPO / 'art/police_heli.blend'))
    print('POLICE_HELICOPTER_EXPORTED MainRotor TailRotor')


if __name__ == '__main__':
    build_helicopter()
