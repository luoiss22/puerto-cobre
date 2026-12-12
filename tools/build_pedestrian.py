"""Bake the character's flat materials into one skinned mesh for crowds."""
from pathlib import Path
import bpy

REPO = Path(__file__).resolve().parents[1]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(REPO / 'assets/models/luis.glb'))
meshes = []
for obj in list(bpy.context.scene.objects):
    if obj.type != 'MESH':
        continue
    if obj.name.startswith(('Lente','Montura','Patilla','Puente','Pespunte','Bordado','Reloj','Cristal','Correa')):
        bpy.data.objects.remove(obj, do_unlink=True)
        continue
    meshes.append(obj)
    if len(obj.data.polygons) > 800:
        bpy.context.view_layer.objects.active = obj
        reduce = obj.modifiers.new('Detalle de peatón', 'DECIMATE')
        reduce.ratio = .24
        bpy.ops.object.modifier_move_to_index(modifier=reduce.name, index=0)
        bpy.ops.object.modifier_apply(modifier=reduce.name)
crowd_material = bpy.data.materials.new('CrowdColors')
crowd_material.diffuse_color = (1, 1, 1, 1)
crowd_material.use_nodes = True
vertex_color = crowd_material.node_tree.nodes.new('ShaderNodeVertexColor')
vertex_color.layer_name = 'CrowdColor'
bsdf = crowd_material.node_tree.nodes.get('Principled BSDF')
crowd_material.node_tree.links.new(vertex_color.outputs['Color'], bsdf.inputs['Base Color'])
bsdf.inputs['Roughness'].default_value = 0.95
for obj in meshes:
    obj.data = obj.data.copy()
    colors = obj.data.color_attributes.new(name='CrowdColor', type='FLOAT_COLOR', domain='CORNER')
    for face in obj.data.polygons:
        material = obj.material_slots[face.material_index].material if obj.material_slots else None
        name = material.name.lower() if material else ''
        zone = 0.0
        if 'chaleco' in name:
            zone = 0.33
        elif name == 'shirt':
            zone = 0.66
        elif name == 'pants':
            zone = 1.0
        base_color = material.diffuse_color[:3] if material else (0.8, 0.8, 0.8)
        color = tuple(base_color) + (zone,)
        for loop in face.loop_indices:
            colors.data[loop].color = color
        face.material_index = 0
    obj.data.materials.clear()
    obj.data.materials.append(crowd_material)
bpy.ops.object.select_all(action='DESELECT')
for obj in meshes:
    obj.select_set(True)
bpy.context.view_layer.objects.active = meshes[0]
bpy.ops.object.join()
body = bpy.context.object
body.name = 'CrowdBody'
# Joining retains repeated material slots; collapse them to a single surface
for face in body.data.polygons:
    face.material_index = 0
body.data.materials.clear()
body.data.materials.append(crowd_material)
bpy.ops.export_scene.gltf(
    filepath=str(REPO / 'assets/models/pedestrian.glb'), export_format='GLB',
    export_animations=True, export_yup=True, export_all_vertex_colors=True,
    export_vertex_color='ACTIVE', export_vertex_color_name='CrowdColor',
)
print('CROWD_MODEL_READY', len(body.data.vertices), len(body.data.materials))
