"""Run with Blender --background --python tools/build_models.py -- <preview-folder>"""
import bpy
import bmesh
import math
import sys
from pathlib import Path
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
from ual_retarget import add_ual_actions

REPO = Path(__file__).resolve().parents[1]
PREVIEWS = Path(sys.argv[sys.argv.index('--') + 1]) if '--' in sys.argv else REPO / 'art' / 'previews'
PREVIEWS.mkdir(parents=True, exist_ok=True)
ONLY_CHARACTER = '--character' in sys.argv
ONLY_CAR = '--car' in sys.argv
ONLY_WORKSHOP = '--workshop' in sys.argv


def material(name, color, metallic=0.0, roughness=0.6, emission=0.0):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*color, 1)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get('Principled BSDF')
    bsdf.inputs['Base Color'].default_value = (*color, 1)
    bsdf.inputs['Metallic'].default_value = metallic
    bsdf.inputs['Roughness'].default_value = roughness
    if emission:
        bsdf.inputs['Emission Color'].default_value = (*color, 1)
        bsdf.inputs['Emission Strength'].default_value = emission
    return mat


def empty(name, location=(0, 0, 0), parent=None):
    obj = bpy.data.objects.new(name, None)
    bpy.context.scene.collection.objects.link(obj)
    obj.location = location
    obj.parent = parent
    return obj


def mesh(name, vertices, faces, mat, parent=None):
    data = bpy.data.meshes.new(name)
    data.from_pydata(vertices, [], faces)
    data.update()
    bm = bmesh.new()
    bm.from_mesh(data)
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    bm.to_mesh(data)
    bm.free()
    obj = bpy.data.objects.new(name, data)
    bpy.context.scene.collection.objects.link(obj)
    obj.parent = parent
    if mat:
        data.materials.append(mat)
    return obj


def activate(obj):
    bpy.ops.object.select_all(action='DESELECT')
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj


def bevel(obj, width=0.015, segments=2):
    mod = obj.modifiers.new('Bordes trabajados', 'BEVEL')
    mod.width = width
    mod.segments = segments
    mod.limit_method = 'ANGLE'
    mod.harden_normals = True


def box(name, size, position, mat, parent=None, rounding=0.0, rotation=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(size=1)
    obj = bpy.context.object
    obj.name = name
    obj.dimensions = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    obj.location = position
    obj.rotation_euler = rotation
    obj.parent = parent
    obj.data.materials.append(mat)
    if rounding:
        bevel(obj, rounding)
    return obj


def cylinder(name, radius, depth, position, mat, parent=None, rotation=(0, 0, 0), vertices=48):
    bpy.ops.mesh.primitive_cylinder_add(vertices=vertices, radius=radius, depth=depth)
    obj = bpy.context.object
    obj.name = name
    obj.location = position
    obj.rotation_euler = rotation
    obj.parent = parent
    obj.data.materials.append(mat)
    bevel(obj, 0.005, 3)
    return obj


def line(name, points, radius, mat, parent=None):
    data = bpy.data.curves.new(name, 'CURVE')
    data.dimensions = '3D'
    data.bevel_depth = radius
    data.bevel_resolution = 1
    spline = data.splines.new('POLY')
    spline.points.add(len(points) - 1)
    for point, co in zip(spline.points, points):
        point.co = (*co, 1)
    obj = bpy.data.objects.new(name, data)
    bpy.context.scene.collection.objects.link(obj)
    obj.parent = parent
    obj.data.materials.append(mat)
    return obj


def text_mesh(name, text, size, location, rotation, mat, parent=None):
    data = bpy.data.curves.new(name, 'FONT')
    data.body = text
    data.size = size
    data.align_x = 'CENTER'
    data.align_y = 'CENTER'
    data.extrude = 0.0005
    data.font = bpy.data.fonts.load(str(REPO / 'assets/fonts/barlow-condensed.ttf'))
    obj = bpy.data.objects.new(name, data)
    bpy.context.scene.collection.objects.link(obj)
    obj.location = location
    obj.rotation_euler = rotation
    obj.parent = parent
    obj.data.materials.append(mat)
    activate(obj)
    bpy.ops.object.convert(target='MESH')
    return bpy.context.object


def select_hierarchy(root):
    bpy.ops.object.select_all(action='DESELECT')
    root.select_set(True)
    for obj in root.children_recursive:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = root


def export_model(root, filename, animated=False):
    select_hierarchy(root)
    bpy.ops.export_scene.gltf(
        filepath=str(REPO / 'assets/models' / filename),
        export_format='GLB', use_selection=True, export_apply=True,
        export_animations=animated, export_animation_mode='ACTIONS',
        export_yup=True, export_extras=True,
    )


def studio(camera_position, target, orthographic_size):
    scene = bpy.context.scene
    scene.unit_settings.system = 'METRIC'
    scene.render.engine = 'CYCLES'
    scene.cycles.samples = 32
    scene.cycles.use_denoising = True
    scene.render.resolution_x = 1200
    scene.render.resolution_y = 800
    scene.render.resolution_percentage = 100
    scene.world = bpy.data.worlds.new('Estudio Puerto Cobre')
    scene.world.color = (0.2, 0.2, 0.2)
    floor = material('Suelo del estudio', (0.045, 0.065, 0.075), roughness=0.85)
    box('Suelo del estudio', (200, 200, 0.1), (0, 0, -0.07), floor)
    for name, pos, power, size in [('Principal', (-3, 4, 6), 1150, 5), ('Relleno', (4, 1, 3), 700, 4), ('Contorno', (0, -4, 4), 1200, 3)]:
        data = bpy.data.lights.new(name, 'AREA')
        data.energy = power
        data.shape = 'DISK'
        data.size = size
        obj = bpy.data.objects.new(name, data)
        scene.collection.objects.link(obj)
        obj.location = pos
        obj.rotation_euler = (Vector(target) - obj.location).to_track_quat('-Z', 'Y').to_euler()
    data = bpy.data.cameras.new('Cámara del estudio')
    camera = bpy.data.objects.new('Cámara del estudio', data)
    scene.collection.objects.link(camera)
    camera.location = camera_position
    camera.rotation_euler = (Vector(target) - camera.location).to_track_quat('-Z', 'Y').to_euler()
    data.type = 'ORTHO'
    data.ortho_scale = orthographic_size
    scene.camera = camera
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type == 'VIEW_3D':
                area.spaces.active.region_3d.view_perspective = 'CAMERA'
                area.spaces.active.shading.type = 'MATERIAL'
                area.spaces.active.overlay.show_overlays = False


def soften(obj, levels=1):
    # Reunir las costuras de sombreado que separa glTF antes de subdividir.
    activate(obj)
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bmesh.ops.remove_doubles(bm, verts=list(bm.verts), dist=0.00001)
    for face in bm.faces:
        face.smooth = True
    for edge in bm.edges:
        edge.smooth = True
    bm.to_mesh(obj.data)
    bm.free()
    if obj.data.has_custom_normals:
        bpy.ops.mesh.customdata_custom_splitnormals_clear()
    mod = obj.modifiers.new('Curvatura continua', 'SUBSURF')
    mod.levels = mod.render_levels = levels
    bpy.ops.object.modifier_move_to_index(modifier=mod.name, index=0)
    bpy.ops.object.modifier_apply(modifier=mod.name)


def build_car():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    root = empty('CobreGT')
    root['authoring'] = 'Carrocería creada para Puerto Cobre con tools/build_models.py'
    paint = material('Cobre quemado', (0.31, 0.037, 0.012), 0.62, 0.235)
    glass = material('Cristal azul ahumado', (0.008, 0.024, 0.031), 0.54, 0.12)
    rubber = material('Goma y juntas', (0.012, 0.017, 0.019), 0.0, 0.85)
    chrome = material('Aluminio cepillado', (0.43, 0.49, 0.48), 0.8, 0.26)
    dark = material('Plástico oscuro', (0.025, 0.035, 0.04), 0.1, 0.55)
    warm = material('Faros de vidrio', (0.8, 0.67, 0.39), 0.1, 0.22, 0.25)
    red = material('Pilotos rojos', (0.45, 0.013, 0.009), 0.1, 0.26, 0.15)
    amber = material('Intermitentes', (0.65, 0.2, 0.012), 0.1, 0.3)
    white = material('Marfil de matrícula', (0.7, 0.72, 0.62), roughness=0.5)
    stations = [(-2.16,.78,.77),(-1.94,.88,.91),(-1.4,.94,.98),(-.65,.94,.98),(.55,.93,.98),(1.3,.92,.94),(1.97,.86,.85),(2.17,.78,.78)]
    vertices = []
    for y, width, top in stations:
        vertices.extend([(-width*.84,y,.36),(-width,y,.49),(-width,y,top-.12),(-width*.91,y,top),(width*.91,y,top),(width,y,top-.12),(width,y,.49),(width*.84,y,.36)])
    faces = []
    for row in range(len(stations)-1):
        for i in range(8):
            faces.append((row*8+i,row*8+(i+1)%8,(row+1)*8+(i+1)%8,(row+1)*8+i))
    faces.extend([tuple(reversed(range(8))),tuple((len(stations)-1)*8+i for i in range(8))])
    body = mesh('Carrocería continua', vertices, faces, paint, root)
    soften(body, 2)
    for y in [-1.34, 1.34]:
        bpy.ops.mesh.primitive_cylinder_add(vertices=64, radius=.365, depth=3, location=(0,y,.34), rotation=(0,math.pi/2,0))
        cutter = bpy.context.object
        mod = body.modifiers.new('Paso de rueda', 'BOOLEAN')
        mod.operation = 'DIFFERENCE'
        mod.solver = 'EXACT'
        mod.object = cutter
        activate(body)
        bpy.ops.object.modifier_apply(modifier=mod.name)
        bpy.data.objects.remove(cutter, do_unlink=True)
    bevel(body, .012, 3)
    # Anillos de la cabina, con los cristales integrados en la misma superficie.
    # Cada tramo recorre la luneta, el pilar C, el lateral, el pilar A y el parabrisas.
    profile = [
        (.857, .848, -1.55, 1.16), (.933, .842, -1.45, 1.08),
        (.964, .833, -1.41, 1.04), (.976, .827, -1.39, 1.02),
        (1.003, .818, -1.353, .977), (1.165, .772, -1.112, .722),
        (1.316, .696, -.878, .472), (1.351, .674, -.823, .409),
        (1.368, .659, -.791, .377), (1.405, .602, -.69, .274),
        (1.432, .471, -.52, .14), (1.447, .252, -.34, -.055)]
    rings = []
    for z, w, rear, front in profile:
        span = front - rear
        side = [(0,rear),(.57,rear+.008),(.79,rear+.024),(.83,rear+.035),
                (.905,rear+.062),(.963,rear+.10*span),(.989,rear+.155*span),
                (.995,rear+.18*span),(1,rear+.39*span),(1,rear+.434*span),
                (1,rear+.477*span),(1,rear+.51*span),(.998,rear+.85*span),
                (.988,rear+.91*span),(.97,rear+.94*span),(.887,front-.032),
                (.851,front-.018),(.55,front-.003),(0,front)]
        rings.append([(x*w,y,z) for x,y in side]+[(-x*w,y,z) for x,y in side[-2:0:-1]])
    stride = len(rings[0])
    faces = []
    surfaces = []
    for row in range(len(rings)-1):
        for j in range(stride):
            a = row*stride + j
            b = row*stride + (j+1)%stride
            faces.append((a,b,b+stride,a+stride))
            segment = min(j,stride-1-j)
            pane = segment in (0,1,2,6,7,8,10,11,12,15,16,17)
            index = 0
            if 3 <= row <= 7 and pane:
                index = 1 if 4 <= row <= 6 else 2
            elif 3 <= row <= 7 and segment in (5,9,13,14):
                index = 2
            elif row == 2:
                index = 3
            surfaces.append(index)
    faces += [tuple(reversed(range(stride))),tuple(range((len(rings)-1)*stride,len(rings)*stride))]
    cabin = mesh('Techo panorámico y luneta', [v for ring in rings for v in ring], faces, paint, root)
    for mat in (glass, rubber, chrome):
        cabin.data.materials.append(mat)
    for face, index in zip(cabin.data.polygons, surfaces):
        face.material_index = index
    soften(cabin, 2)
    for side in [-1,1]:
        line('Junta puerta'+str(side),[(.943*side,-.82,.84),(.943*side,-.82,.49),(.943*side,.79,.49),(.943*side,.79,.86)],.005,rubber,root)
        line('Moldura lateral'+str(side),[(.934*side,-1.76,.77),(.956*side,-.8,.78),(.952*side,.7,.78),(.916*side,1.75,.72)],.017,dark,root)
        box('Manija'+str(side),(.027,.17,.035),(.958*side,-.54,.88),chrome,root,.012)
        box('Retrovisor'+str(side),(.19,.27,.13),(1.008*side,.62,1.04),paint,root,.04)
        box('Vidrio retrovisor'+str(side),(.017,.19,.08),(1.108*side,.62,1.045),glass,root,.012)
        box('Faro'+str(side),(.52,.06,.22),(.58*side,2.153,.716),chrome,root,.025)
        box('Cristal faro'+str(side),(.46,.025,.17),(.58*side,2.191,.716),warm,root,.012)
        for offset in [-.12,0,.12]:
            box('Relieve faro',(.008,.027,.15),(.58*side+offset,2.208,.716),white,root,.002)
        box('Piloto trasero'+str(side),(.42,.045,.16),(.52*side,-2.161,.66),red,root,.02)
        box('Intermitente trasero'+str(side),(.10,.047,.12),(.68*side,-2.173,.66),amber,root,.008)
    box('Panel óptico trasero',(1.56,.07,.208),(0,-2.132,.665),rubber,root,.034)
    box('Alerón sutil',(1.52,.135,.038),(0,-2.086,.826),paint,root,.018)
    for side in [-1,1]:
        for height in [.62,.66,.70]:
            box('Líneas del piloto',(.285,.009,.008),(.48*side,-2.186,height),amber,root,.003)
    box('Paragolpes delantero',(1.76,.16,.15),(0,2.13,.425),dark,root,.04)
    box('Paragolpes trasero',(1.76,.16,.16),(0,-2.14,.425),dark,root,.04)
    box('Rejilla',(0.48,.065,.22),(0,2.159,.716),rubber,root,.015)
    for x in [-.18,-.12,-.06,0,.06,.12,.18]:
        box('Lámina de rejilla',(.013,.018,.18),(x,2.201,.716),chrome,root,.003)
    box('Matrícula',(0.42,.025,.145),(0,-2.237,.493),white,root,.007)
    text_mesh('Texto matrícula','CBR  01',.10,(0,-2.253,.491),(math.pi/2,0,0),dark,root)
    text_mesh('Emblema Cobre GT','COBRE  GT',.085,(.35,-2.194,.565),(math.pi/2,0,0),chrome,root)
    for x in [-.54,.54]:
        line('Junta capó',[(x,1.03,.961),(x*.92,1.95,.87)],.004,rubber,root)
    cylinder('Escape',.045,.25,(-.59,-2.17,.29),chrome,root,(math.pi/2,0,0),16)
    box('Asiento izquierdo',(.5,.5,.65),(-.39,-.25,.91),dark,root,.10)
    box('Asiento derecho',(.5,.5,.65),(.39,-.25,.91),dark,root,.10)
    for name,x,y in [('FrontLeft',-.885,1.34),('FrontRight',.885,1.34),('BackLeft',-.885,-1.34),('BackRight',.885,-1.34)]:
        pivot=empty(name,(x,y,.34),root)
        parts=[]
        bpy.ops.mesh.primitive_torus_add(major_segments=56,minor_segments=16,major_radius=.256,minor_radius=.074,rotation=(0,math.pi/2,0))
        tire=bpy.context.object
        tire.data.materials.append(rubber)
        for polygon in tire.data.polygons: polygon.use_smooth=True
        parts.append(tire)
        direction=-1 if x<0 else 1
        parts.append(cylinder('Rin',.222,.145,(0,0,0),dark,rotation=(0,math.pi/2,0)))
        parts.append(cylinder('Aro de aluminio',.214,.018,(direction*.085,0,0),chrome,rotation=(0,math.pi/2,0)))
        parts.append(cylinder('Centro del rin',.065,.022,(direction*.105,0,0),chrome,rotation=(0,math.pi/2,0)))
        parts.append(cylinder('Fondo del rin',.187,.02,(direction*.1,0,0),dark,rotation=(0,math.pi/2,0)))
        for index in range(10):
            angle=index*math.tau/10
            parts.append(box('Radio del rin',(.029,.021,.172),(direction*.119,-math.sin(angle)*.11,math.cos(angle)*.11),chrome,rounding=.01,rotation=(angle,0,0)))
        for part in parts:
            activate(part)
            for modifier in list(part.modifiers): bpy.ops.object.modifier_apply(modifier=modifier.name)
            bpy.ops.object.transform_apply(location=False,rotation=True,scale=True)
        bpy.ops.object.select_all(action='DESELECT')
        for part in parts: part.select_set(True)
        bpy.context.view_layer.objects.active=tire
        bpy.ops.object.join()
        tire.name='Wheel'+name
        tire.parent=pivot
        tire.location=(0,0,0)
    export_model(root,'cobre_gt.glb')
    studio((-5.8,7,3.9),(0,0,.7),6.6)
    bpy.ops.wm.save_as_mainfile(filepath=str(REPO/'art/cobre_gt.blend'))
    bpy.context.scene.render.filepath=str(PREVIEWS/'cobre-gt-blender.png')
    if '--export-only' not in sys.argv:
        bpy.ops.render.render(write_still=True)
    print('CAR_AUTHORED_AND_EXPORTED')


def bind_rigid(obj, armature, bone):
    activate(obj)
    if obj.type!='MESH': bpy.ops.object.convert(target='MESH')
    bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
    transform=obj.matrix_world.copy()
    obj.parent=armature
    obj.matrix_world=transform
    group=obj.vertex_groups.new(name=bone)
    group.add(list(range(len(obj.data.vertices))),1.0,'REPLACE')
    modifier=obj.modifiers.new('Esqueleto del personaje','ARMATURE')
    modifier.object=armature


def build_trousers(armature, mat, parent):
    vertices=[]
    faces=[]
    rings=[(.92,-.005,.10,.12),(.73,.03,.093,.105),(.54,.06,.083,.10),(.43,.045,.078,.09),(.23,.01,.07,.078),(.095,-.015,.063,.07)]
    for side in [-1,1]:
        start=len(vertices)
        center=-.118 if side<0 else .124
        for z,y,rx,ry in rings:
            for index in range(12):
                angle=index*math.tau/12
                vertices.append((center+rx*math.cos(angle),y+ry*math.sin(angle),z))
        for row in range(len(rings)-1):
            for index in range(12):
                a=start+row*12+index
                b=start+row*12+(index+1)%12
                faces.append((a,b,b+12,a+12))
    obj=mesh('Pantalón largo modelado',vertices,faces,mat,parent)
    soften(obj, 2)
    bind_rigid(obj,armature,'Hips')
    groups={name:obj.vertex_groups.get(name) or obj.vertex_groups.new(name=name) for name in ['Hips','UpperLeg.L','LowerLeg.L','UpperLeg.R','LowerLeg.R']}
    for vertex in obj.data.vertices:
        for group in obj.vertex_groups: group.remove([vertex.index])
        suffix='L' if vertex.co.x<0 else 'R'
        hip=max(0,min(.7,(vertex.co.z-.84)/.08*.7))
        upper=max(0,min(1,(vertex.co.z-.42)/.20))*(1-hip)
        lower=1-hip-upper
        for name,weight in [('Hips',hip),('UpperLeg.'+suffix,upper),('LowerLeg.'+suffix,lower)]:
            if weight>0: groups[name].add([vertex.index],weight,'REPLACE')
    for polygon in obj.data.polygons: polygon.use_smooth=True


def build_character():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(REPO/'art/reference/man_base.glb'))
    imported=list(bpy.data.objects)
    root=empty('Luis')
    for obj in imported:
        if obj.parent is None:
            transform=obj.matrix_world.copy()
            obj.parent=root
            obj.matrix_world=transform
    bpy.context.view_layer.update()
    base=next(obj for obj in imported if obj.type=='MESH' and obj.name.startswith('BaseHuman'))
    armature=next(obj for obj in imported if obj.type=='ARMATURE')
    slots={mat.name:index for index,mat in enumerate(base.data.materials)}
    colors={'Shirt':(.64,.6,.49),'Skin':(.34,.185,.095),'Pants':(.023,.052,.095),'Eyes':(.012,.016,.02),'Socks':(.023,.052,.095),'Hair':(.022,.013,.009)}
    for mat in base.data.materials:
        bsdf=mat.node_tree.nodes.get('Principled BSDF')
        bsdf.inputs['Base Color'].default_value=(*colors[mat.name],1)
        bsdf.inputs['Roughness'].default_value=.85
        bsdf.inputs['Metallic'].default_value=0
    jacket=material('Chaleco verde petróleo',(.012,.045,.04),roughness=.8)
    collar=material('Cuello y costuras del chaleco',(.025,.075,.064),roughness=.8)
    leather=material('Cuero del cinturón',(.035,.022,.016),roughness=.73)
    metal=material('Acero del reloj',(.35,.4,.39),.75,.3)
    dial=material('Esfera del reloj',(.015,.04,.045),.25,.2)
    cream=material('Bordado Cobre',(.67,.59,.37),roughness=.9)
    vest_vertices=[]
    vest_faces=[]
    for side in [-1,1]:
        offset=len(vest_vertices)
        rings = [(1.007,.179,.139,.145),(1.048,.184,.142,.146),
                 (1.17,.193,.144,.148),(1.33,.209,.14,.149),
                 (1.41,.211,.132,.157),(1.47,.192,.113,.159),
                 (1.541,.185,.079,.159),(1.577,.145,.035,.137)]
        for z,width,front,back in rings:
            for x,y in [(.059,front),(.55*width,front),(.91*width,front*.68),
                        (width,0),(.86*width,-back*.77),(.48*width,-back),(0,-back)]:
                vest_vertices.append((side*x, y, z - max(0, z - 1.46)*.28*(x/width)**2))
        for row in range(len(rings)-1):
            for column in range(6):
                i=offset+row*7+column
                vest_faces.append((i,i+1,i+8,i+7))
    vest=mesh('Chaleco modelado',vest_vertices,vest_faces,jacket,root)
    soften(vest, 2)
    bind_rigid(vest,armature,'Torso')
    solid=vest.modifiers.new('Grosor del chaleco','SOLIDIFY')
    solid.thickness=.008
    build_trousers(armature,base.data.materials[slots['Pants']],root)
    for side in [-1,1]:
        points=[(side*.055,.065,1.535),(side*.19,.055,1.50),(side*.105,.17,1.39),(side*.055,.16,1.46)]
        flap=mesh('Solapa del chaleco'+str(side),points,[(0,1,2,3)],collar,root)
        bind_rigid(flap,armature,'Torso')
        seam=line('Costura solapa'+str(side),[points[0],points[3],points[2]],.002,cream,root)
        bind_rigid(seam,armature,'Torso')
    belt=mesh('Cinturón',[(.18*math.cos(i*math.tau/24),.135*math.sin(i*math.tau/24),z) for z in [.991,1.025] for i in range(24)],[(i,(i+1)%24,(i+1)%24+24,i+24) for i in range(24)],leather,root)
    bind_rigid(belt,armature,'Hips')
    buckle=box('Hebilla',(.065,.02,.043),(0,.148,1.009),metal,root,.005)
    bind_rigid(buckle,armature,'Hips')
    wrist=armature.matrix_world @ armature.data.bones['Palm.L'].head_local
    band=cylinder('Correa del reloj',.041,.042,(wrist.x+.025,wrist.y,wrist.z),leather,root,(0,math.pi/2,0),16)
    bind_rigid(band,armature,'LowerArm.L')
    watch=box('Reloj',(.045,.035,.012),(wrist.x+.025,wrist.y,wrist.z+.041),metal,root,.005)
    bind_rigid(watch,armature,'LowerArm.L')
    face=box('Cristal del reloj',(.034,.026,.003),(wrist.x+.025,wrist.y,wrist.z+.049),dial,root,.002)
    bind_rigid(face,armature,'LowerArm.L')
    for sign in (-1, 1):
        for x in [.088, .098]:
            stitching = line('Pespunte de espalda', [(sign*x,-.15,1.035), (sign*x,-.153,1.24),
                             (sign*x,-.158,1.36), (sign*x,-.162,1.46), (sign*x,-.157,1.505)],.0014,collar,root)
            bind_rigid(stitching,armature,'Torso')
    logo=text_mesh('Bordado espalda','COBRE',.064,(0,-.154,1.36),(math.pi/2,0,0),cream,root)
    bind_rigid(logo,armature,'Torso')
    hair_indices={index for polygon in base.data.polygons if polygon.material_index==slots['Hair'] for index in polygon.vertices}
    for index in hair_indices:
        vertex=base.data.vertices[index]
        point=base.matrix_world @ vertex.co
        if point.z>1.75:
            crown = min(1.0, max(0.0, (point.z-1.805)/.075))
            point.z += .012*crown - .008*(1-crown)
            point.x += .01*crown
            if point.y > .033:
                point.y += .006
            vertex.co=base.matrix_world.inverted() @ point
    # Las gafas siguen el hueso de la cabeza al girar.
    lenses = material('Cristal polarizado', (.012,.023,.029), .48, .14)
    frame = material('Acetato carey', (.037,.022,.014), .13, .27)
    for sign in [-1,1]:
        rim = []
        for step in range(32):
            angle = step * math.tau / 32
            u = math.copysign(abs(math.cos(angle))**.73, math.cos(angle))
            v = math.copysign(abs(math.sin(angle))**.72, math.sin(angle))
            rim.append((sign*(.045+.033*u),.094-.011*u,1.74+.023*v+.003*u))
        lens = mesh('Lente',rim,[tuple(range(32))],lenses,root)
        solid = lens.modifiers.new('Espesor','SOLIDIFY')
        solid.thickness=.002
        bind_rigid(lens,armature,'Head')
        border = line('Montura',rim+[rim[0]],.003,frame,root)
        bind_rigid(border,armature,'Head')
        temple = line('Patilla',[(sign*.076,.083,1.748),(sign*.088,.064,1.748),
                                 (sign*.095,-.013,1.751),(sign*.094,-.045,1.736)],.0034,frame,root)
        bind_rigid(temple,armature,'Head')
    bridge = line('Puente',[(-.014,.104,1.746),(0,.107,1.749),(.014,.104,1.746)],.003,frame,root)
    bind_rigid(bridge,armature,'Head')
    bm = bmesh.new()
    bm.from_mesh(base.data)
    under_pants = [face for face in bm.faces if face.material_index == slots['Skin']
                   and all((base.matrix_world @ v.co).z < .7 for v in face.verts)]
    bmesh.ops.delete(bm, geom=under_pants, context='FACES')
    bm.to_mesh(base.data)
    bm.free()
    soften(base, 2)
    for track in armature.animation_data.nla_tracks: track.mute=True
    add_ual_actions(armature)
    idle=bpy.data.actions.get('HumanArmature|Man_Idle')
    armature.animation_data.action=idle
    if idle.slots: armature.animation_data.action_slot=idle.slots[0]
    bpy.context.scene.frame_set(1)
    root['authoring']='Vestuario, perneras, solapas, cinturón, reloj y peinado adaptados en Blender'
    export_model(root,'luis.glb',animated=True)
    studio((3.5,5.5,2.6),(0,0,.95),3.6)
    bpy.ops.file.pack_all()
    bpy.ops.wm.save_as_mainfile(filepath=str(REPO/'art/luis.blend'))
    bpy.context.scene.render.filepath=str(PREVIEWS/'luis-blender.png')
    if '--export-only' not in sys.argv:
        bpy.ops.render.render(write_still=True)
    print('CHARACTER_CUSTOMIZED_AND_EXPORTED')


def build_workshop():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for filename,label,position in [('cobre_gt.glb','Cobre GT',(1.3,0,0)),('luis.glb','Mensajero',(-1.25,1.4,0))]:
        before=set(bpy.context.scene.objects)
        bpy.ops.import_scene.gltf(filepath=str(REPO/'assets/models'/filename))
        imported=set(bpy.context.scene.objects)-before
        holder=empty(label)
        for obj in imported:
            if obj.parent is None:
                transform=obj.matrix_world.copy()
                obj.parent=holder
                obj.matrix_world=transform
        holder.location=position
        for obj in imported:
            if obj.type=='ARMATURE' and obj.animation_data:
                for track in obj.animation_data.nla_tracks: track.mute=True
                idle=bpy.data.actions.get('HumanArmature|Man_Idle')
                obj.animation_data.action=idle
                if idle and idle.slots: obj.animation_data.action_slot=idle.slots[0]
    bpy.context.scene.frame_set(1)
    studio((-6,9,4.4),(.4,0,.7),7.5)
    bpy.ops.file.pack_all()
    bpy.ops.wm.save_as_mainfile(filepath=str(REPO/'art/puerto_cobre.blend'))
    bpy.context.scene.render.filepath=str(PREVIEWS/'puerto-cobre-modelos-blender.png')
    if '--export-only' not in sys.argv:
        bpy.ops.render.render(write_still=True)
    print('WORKSHOP_READY')


if not ONLY_CHARACTER and not ONLY_WORKSHOP:
    build_car()
if not ONLY_CAR and not ONLY_WORKSHOP:
    build_character()
if '--export-only' not in sys.argv:
    build_workshop()
