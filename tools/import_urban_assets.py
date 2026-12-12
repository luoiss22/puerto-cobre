"""Blender --background --python tools/import_urban_assets.py -- <download-cache>"""
from pathlib import Path
import json
import math
import struct
import sys
import bpy
import numpy as np
from mathutils import Matrix, Vector

REPO=Path(__file__).resolve().parents[1]
CACHE=Path(sys.argv[sys.argv.index('--')+1]).resolve()
OUT=REPO/'assets/city'
OUT.mkdir(parents=True,exist_ok=True)
MODULES={
    'modular_urban_apartments_facade':{
        'ApartmentWindowLarge':['wall_window_centered_large_01','window_centered_large_01'],
        'ApartmentWindowDouble':['wall_window_centered_double_02','window_centered_double_02'],
        'ApartmentWindowSmall':['wall_window_centered_small_02','window_centered_small_02'],
        'ApartmentDoor':['wall_door_centered_large_01','door_centered_large_01'],
        'ApartmentWall':['wall_standard_standard_01'],
        'ApartmentCornice':['cornice_standard_standard_01'],
    },
    'modular_factory_facade':{
        'BrickWindowLarge':['wall_window_centered_large_01','window_centered_large_01'],
        'BrickWindowMedium':['wall_window_centered_medium_02','window_centered_medium_02'],
        'BrickWindowTall':['wall_window_tall_large_01','window_tall_large_01'],
        'BrickDoor':['wall_door_centered_small_01','door_centered_small_01'],
        'BrickGarage':['wall_door_garage_door_01','door_garage_door_01'],
        'BrickWall':['wall_standard_standard_01'],
        'BrickCornice':['cornice01_standard_standard_01'],
    },
}


def import_modules():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    root=bpy.data.objects.new('BuildingModules',None)
    bpy.context.scene.collection.objects.link(root)
    module_info={}
    for kit,modules in MODULES.items():
        before=set(bpy.context.scene.objects)
        bpy.ops.import_scene.gltf(filepath=str(CACHE/kit/(kit+'.gltf')))
        source_objects=set(bpy.context.scene.objects)-before
        by_name={obj.name:obj for obj in source_objects}
        bpy.context.view_layer.update()
        for name,parts in modules.items():
            wall=by_name[parts[0]]
            points=[wall.matrix_world@Vector(corner) for corner in wall.bound_box]
            anchor=Vector([min(p[i] for p in points) for i in range(3)])
            module=bpy.data.objects.new(name,None)
            bpy.context.scene.collection.objects.link(module)
            module.parent=root
            module.location=(len(module_info)%5*8,len(module_info)//5*7,0)
            for index,part in enumerate(parts):
                original=by_name[part]
                data=original.data.copy()
                data.transform(Matrix.Translation(-anchor)@original.matrix_world)
                instance=bpy.data.objects.new(name+'Part'+str(index),data)
                bpy.context.scene.collection.objects.link(instance)
                instance.parent=module
            module_info[name]={'width':round(max(p.x for p in points)-anchor.x,3),'height':round(max(p.z for p in points)-anchor.z,3)}
        for obj in source_objects:
            bpy.data.objects.remove(obj,do_unlink=True)
    bpy.ops.object.select_all(action='DESELECT')
    root.select_set(True)
    for obj in root.children_recursive:obj.select_set(True)
    bpy.context.view_layer.objects.active=root
    bpy.ops.export_scene.gltf(filepath=str(OUT/'urban_modules.glb'),export_format='GLB',use_selection=True,export_animations=False,export_yup=True)
    bpy.ops.file.pack_all()
    bpy.ops.wm.save_as_mainfile(filepath=str(REPO/'art/urban_modules.blend'))
    (OUT/'modules.json').write_text(json.dumps(module_info,indent=2),encoding='utf-8')
    print('MODULE_LIBRARY_READY',len(module_info))


def read_glb(path):
    content=path.read_bytes()
    length=struct.unpack_from('<I',content,12)[0]
    document=json.loads(content[20:20+length])
    binary=content[28+length:]
    return document,binary


def accessor(document,binary,index):
    entry=document['accessors'][index]
    view=document['bufferViews'][entry['bufferView']]
    components={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[entry['type']]
    dtype={5126:'<f4',5125:'<u4',5123:'<u2',5121:'u1'}[entry['componentType']]
    size=np.dtype(dtype).itemsize
    return np.ndarray((entry['count'],components),dtype=dtype,buffer=binary,offset=view.get('byteOffset',0)+entry.get('byteOffset',0),strides=(view.get('byteStride',components*size),size)).copy()


def save_glb(path,document,binary):
    document['buffers'][0]['byteLength']=len(binary)
    encoded=json.dumps(document,separators=(',',':')).encode()
    encoded+=b' '*((-len(encoded))%4)
    binary=bytes(binary)+b'\0'*((-len(binary))%4)
    path.write_bytes(struct.pack('<III',0x46546c67,2,28+len(encoded)+len(binary))+struct.pack('<II',len(encoded),0x4e4f534a)+encoded+struct.pack('<II',len(binary),0x004e4942)+binary)


def convert_vehicle(slug,title,length,radius,top_speed,acceleration,mass_kg):
    from copy import deepcopy
    document,original_binary=read_glb(CACHE/(slug+'.glb'))
    assert len(document['meshes'])==1 and len(document['meshes'][0]['primitives'])==1,slug
    primitive=document['meshes'][0]['primitives'][0]
    points=accessor(document,original_binary,primitive['attributes']['POSITION'])
    normals=accessor(document,original_binary,primitive['attributes']['NORMAL'])
    indices=accessor(document,original_binary,primitive['indices']).reshape(-1,3)
    minimum=points.min(axis=0)
    maximum=points.max(axis=0)
    scale=length/(maximum[2]-minimum[2])
    points=(points-np.array([(minimum[0]+maximum[0])/2,minimum[1],(minimum[2]+maximum[2])/2]))*scale
    points[:,[0,2]]*=-1
    normals[:,[0,2]]*=-1
    blob=bytearray(original_binary)
    def append(values,component=5126):
        while len(blob)%4:blob.append(0)
        offset=len(blob)
        values=values.astype('<f4' if component==5126 else '<u4')
        blob.extend(values.tobytes())
        view_index=len(document['bufferViews'])
        document['bufferViews'].append({'buffer':0,'byteOffset':offset,'byteLength':values.nbytes})
        index=len(document['accessors'])
        entry={'bufferView':view_index,'componentType':component,'count':len(values),'type':'VEC3' if len(values.shape)>1 else 'SCALAR'}
        if component==5126:entry.update(min=values.min(axis=0).tolist(),max=values.max(axis=0).tolist())
        document['accessors'].append(entry)
        return index
    normal_index=append(normals)
    groups=np.zeros(len(indices),dtype=int)
    centers=points[indices].mean(axis=1)
    width=float(np.ptp(points[:,0]))
    wheels=[]
    for axle,zsign in [('Front',-1),('Back',1)]:
        for side,xsign in [('Left',-1),('Right',1)]:
            low=points[(points[:,0]*xsign>width*.29)&(points[:,2]*zsign>0)&(points[:,1]<radius*.48)]
            assert len(low)>5,(slug,axle,side)
            center=np.array([np.median(low[:,0]),radius,np.mean(low[:,2])])
            wheels.append((axle+side,center))
            mask=((centers[:,1]-radius)**2+(centers[:,2]-center[2])**2<(radius*1.09)**2)&(centers[:,0]*xsign>width*.29)
            groups[mask]=len(wheels)
    document['meshes']=[]
    document['nodes']=[{'name':'VehicleModel','children':[]}]
    for group in range(5):
        part=deepcopy(primitive)
        part['attributes']['NORMAL']=normal_index
        part['indices']=append(indices[groups==group].reshape(-1),5125)
        if group:
            name,center=wheels[group-1]
            part['attributes']['POSITION']=append(points-center)
            pivot=len(document['nodes'])
            document['nodes'][0]['children'].append(pivot)
            document['nodes'].append({'name':name,'translation':center.tolist(),'children':[pivot+1]})
            document['nodes'].append({'name':'Wheel'+name,'mesh':group})
        else:
            part['attributes']['POSITION']=append(points)
            document['nodes'][0]['children'].append(len(document['nodes']))
            document['nodes'].append({'name':'Body','mesh':0})
        document['meshes'].append({'primitives':[part]})
    document['scenes']=[{'name':'VehicleScene','nodes':[0]}]
    document['scene']=0
    target=REPO/'assets/vehicles'
    target.mkdir(exist_ok=True)
    save_glb(target/(slug+'.glb'),document,blob)
    dimensions=[round(min(width,2.1),3),round(float(points[:,1].max()),3),length]
    spec='''[gd_resource type="Resource" script_class="VehicleDefinition" format=3]

[ext_resource type="Script" path="res://scripts/vehicle_definition.gd" id="1"]
[ext_resource type="PackedScene" path="res://assets/vehicles/%s.glb" id="2"]

[resource]
script = ExtResource("1")
title = "%s"
model = ExtResource("2")
collision_size = Vector3(%s)
wheel_radius = %s
top_speed = %s
acceleration = %s
mass_kg = %s
'''%(slug,title,', '.join(str(v) for v in dimensions),radius,top_speed,acceleration,mass_kg)
    (target/(slug+'.tres')).write_text(spec,encoding='utf-8')
    print('VEHICLE_READY',slug,dimensions)


import_modules()
for vehicle in [
    ('blue-sedan-car','COSTA S',4.6,.34,31.0,16.0,1460.0),
    ('brown-hatchback-car','BAHÍA',4.1,.31,27.0,19.0,1110.0),
    ('compact-cargo-van','FURGÓN COSTA',4.8,.35,23.0,12.0,2050.0),
    ('yellow-taxi-cab','TAXI COBRE',4.9,.34,28.0,16.0,1580.0),
]:convert_vehicle(*vehicle)
manifest=json.loads((CACHE/'manifest.json').read_text())
for records in [manifest['kits'],manifest['vehicles']]:
    for entry in records:entry.pop('model',None)
(OUT/'sources.json').write_text(json.dumps(manifest,indent=2),encoding='utf-8')
