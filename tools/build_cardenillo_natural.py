"""Árboles, rocas y texturas ligeras de Isla Cardenillo a partir de modelos CC0 de Poly Haven.

Uso: python tools/build_cardenillo_natural.py <carpeta de cc0> <salida>
Los originales (hasta 1.6 millones de triángulos por árbol) se bajan con tools/fetch_cardenillo.py.
"""
import bpy, math, sys, random, os
import numpy as np, cv2
from mathutils import Vector, Matrix
CC0, OUT = sys.argv[-2], sys.argv[-1]
os.makedirs(OUT, exist_ok=True)

def limpiar(): bpy.ops.wm.read_factory_settings(use_empty=True)
def cargar(i, res):
    bpy.ops.import_scene.gltf(filepath=f'{CC0}/{i}/{i}_{res}.gltf')
    return [o for o in bpy.data.objects if o.type == 'MESH']
def verts(me):
    v = np.empty(len(me.vertices)*3, 'f4'); me.vertices.foreach_get('co', v); return v.reshape(-1, 3)
def exportar(nombre, objetos):
    bpy.ops.object.select_all(action='DESELECT')
    for o in objetos: o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=f'{OUT}/{nombre}.glb', export_format='GLB', use_selection=True, export_apply=True, export_animations=False, export_image_format='NONE', export_vertex_color='NONE')

# ------------------------------------------------ rocas
def rocas():
    limpiar(); hechas = []
    lista = [(i, '2k') for i in ('namaqualand_boulder_02', 'namaqualand_boulder_03', 'namaqualand_boulder_05', 'namaqualand_boulder_06')]
    k = 0
    for i, res in lista+[('rock_moss_set_02', '2k')]:
        antes = set(bpy.data.objects); nuevos = [o for o in cargar(i, res) if o not in antes]
        if i == 'rock_moss_set_02': nuevos = sorted(nuevos, key=lambda o: o.name)[3:5]
        for o in nuevos:
            me = o.data; me.transform(o.matrix_world); o.matrix_world = Matrix.Identity(4); v = verts(me); c = (v.max(0)+v.min(0))/2; r = np.abs(v[:, :2]-c[:2]).max()
            me.transform(Matrix.Scale(1/r, 4) @ Matrix.Translation((-c[0], -c[1], -v[:, 2].min()-.25*r))); o.parent = None
            d = o.modifiers.new('d', 'DECIMATE'); d.ratio = min(1, 420/max(1, len(me.polygons))); o.name = f'roca_{k}'
            m = bpy.data.materials.new('roca_a' if i != 'rock_moss_set_02' else 'roca_b'); m.name = f'roca_{min(k, 4)}'; me.materials.clear(); me.materials.append(m); hechas.append(o); k += 1
    exportar('rocas', hechas)
    for k, (i, res) in enumerate(lista+[('rock_moss_set_02', '2k')]):
        a = cv2.imread(f'{CC0}/{i}/textures/{i}_diff_{res}.jpg'); a = cv2.resize(a, (512, 512), interpolation=cv2.INTER_AREA)
        g = a.mean(2, keepdims=True); a = g+(a-g)*.38; a = a*(1.25 if k < 4 else 1.6)*.65+np.array([145, 172, 182])*.35
        cv2.imwrite(f'{OUT}/roca_{k}.jpg', np.clip(a, 0, 255).astype('u1'), [1, 88])

# ------------------------------------------------ árboles
def ramillete():
    """Racimo de hojas con transparencia, pintado con las hojas del modelo original."""
    a = cv2.imread(f'{CC0}/island_tree_02/textures/island_tree_02_leaves_diff_1k.jpg'); al = (a.max(2) > 14).astype('u1')*255; al = cv2.erode(al, np.ones((3, 3), 'u1'))
    n, _, st, _ = cv2.connectedComponentsWithStats(al); hojas = []
    for x, y, w, h, area in st[1:]:
        if area > 5000: hojas.append(np.dstack([a[y:y+h, x:x+w], al[y:y+h, x:x+w]]))
    S = 512; L = np.zeros((S, S, 4), 'f4'); r = random.Random(4)
    for k in range(150):
        h = r.choice(hojas); q = r.uniform(.17, .27)*S/ max(h.shape[:2]); ang = r.uniform(0, 360); d = r.random()**.55*S*.36; t = r.random()*math.tau
        M = cv2.getRotationMatrix2D((h.shape[1]/2, h.shape[0]/2), ang, q); M[:, 2] += (S/2+d*math.cos(t)-h.shape[1]/2, S/2+d*math.sin(t)-h.shape[0]/2)
        e = cv2.warpAffine(h, M, (S, S), flags=cv2.INTER_AREA).astype('f4'); luz = .55+.75*k/150; al_ = (e[..., 3:]/255)
        L[..., :3] = L[..., :3]*(1-al_)+e[..., :3]*luz*1.25*al_; L[..., 3:] = np.maximum(L[..., 3:], e[..., 3:])
    # el color se extiende fuera de la hoja para que no salga un borde negro a lo lejos
    rgb = np.clip(L[..., :3], 0, 255).astype('u1'); alf = L[..., 3].astype('u1'); base = rgb[alf > 128].mean(0); rgb[alf < 100] = base
    cv2.imwrite(f'{OUT}/hojas.png', np.dstack([rgb, alf]))
def arboles():
    limpiar(); hechos = []
    for k, i in enumerate(('island_tree_01', 'island_tree_02')):
        antes = set(bpy.data.objects); o = [q for q in cargar(i, '1k') if q not in antes][0]; me = o.data; me.transform(o.matrix_world); o.matrix_world = Matrix.Identity(4); o.parent = None
        v = verts(me); mi = np.empty(len(me.polygons), 'i4'); me.polygons.foreach_get('material_index', mi); names = [m.name for m in me.materials]
        cen = np.empty(len(me.polygons)*3, 'f4'); me.polygons.foreach_get('center', cen); cen = cen.reshape(-1, 3)
        hoja = np.isin(mi, [j for j, n in enumerate(names) if 'leaves' in n]); rama = np.isin(mi, [j for j, n in enumerate(names) if 'branches' in n]); H = cen[hoja]
        # tronco: solo la corteza, reducida
        import bmesh
        bm = bmesh.new(); bm.from_mesh(me); bm.faces.ensure_lookup_table(); bmesh.ops.delete(bm, geom=[f for f, q in zip(bm.faces, hoja | rama) if q], context='FACES'); t = bpy.data.meshes.new('t'); bm.to_mesh(t); bm.free()
        to = bpy.data.objects.new('t', t); bpy.context.scene.collection.objects.link(to); bpy.context.view_layer.objects.active = to; to.select_set(True)
        n0 = len(t.polygons); d = to.modifiers.new('d', 'DECIMATE'); d.ratio = min(1, 900/n0); dg = bpy.context.evaluated_depsgraph_get(); tm = bpy.data.meshes.new_from_object(to.evaluated_get(dg)); tm.materials.clear(); tm.materials.append(bpy.data.materials.new('corteza'))
        # copa: planos cruzados donde hay más hojas, con normales hacia afuera
        rng = np.random.default_rng(3+k); P = []; q = H[rng.permutation(len(H))]
        for p in q:
            if all((p-w).dot(p-w) > .30**2 for w in P): P.append(p)
            if len(P) >= 330: break
        P = np.array(P); C = P.mean(0)-np.array([0, 0, .6]); V = []; F = []; N = []; UV = []
        for p in P:
            out = (p-C)/np.linalg.norm(p-C); s = rng.uniform(.40, .58); a = Vector(out+rng.normal(0, .55, 3)).normalized(); u = a.orthogonal().normalized(); u.rotate(Matrix.Rotation(rng.random()*math.tau, 3, a)); w = a.cross(u); b0 = len(V)
            for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1)): V.append(Vector(p)+u*x*s+w*y*s); UV.append((x*.5+.5, y*.5+.5)); N.append(Vector(out+np.array([0, 0, .35])).normalized())
            F.append((b0, b0+1, b0+2, b0+3))
        c = bpy.data.meshes.new('c'); c.from_pydata(V, [], F); c.materials.append(bpy.data.materials.new('hojas')); l = c.uv_layers.new(name=tm.uv_layers[0].name)
        for j in range(len(V)): l.data[j].uv = UV[j]
        c.polygons.foreach_set('use_smooth', [True]*len(F)); c.normals_split_custom_set([N[lp.vertex_index] for lp in c.loops])
        co = bpy.data.objects.new('c', c); a = bpy.data.objects.new(f'arbol_{k}', tm); 
        for z in (co, a): bpy.context.scene.collection.objects.link(z)
        bpy.ops.object.select_all(action='DESELECT'); co.select_set(True); a.select_set(True); bpy.context.view_layer.objects.active = a; bpy.ops.object.join(); hechos.append(a); print(a.name, len(a.data.polygons))
    exportar('arboles', hechos)
    a = cv2.imread(f'{CC0}/island_tree_02/textures/island_tree_02_diff_1k.jpg'); cv2.imwrite(f'{OUT}/corteza.jpg', cv2.resize(a, (512, 512), interpolation=cv2.INTER_AREA), [1, 88])

# ------------------------------------------------ texturas de suelo y obra
def tinte(n, sat, val, px=512, mezcla=None):
    a = cv2.imread(f'{CC0}/tex/{n}_diff.jpg').astype('f4')
    if mezcla: b = cv2.resize(cv2.imread(f'{CC0}/tex/{mezcla[0]}_diff.jpg').astype('f4'), a.shape[1::-1]); a = a*(1-mezcla[1])+b*mezcla[1]
    a = cv2.resize(a, (px, px), interpolation=cv2.INTER_AREA); g = a.mean(2, keepdims=True); return np.clip((g+(a-g)*sat)*val, 0, 255).astype('u1')
def texturas():
    for salida, args in {'muro': ('medieval_blocks_05', .55, .84), 'losa': ('concrete_pavement', .75, 1.05), 'concreto': ('concrete_wall_008', .8, .80), 'madera': ('brown_planks_03', .8, 1.1), 'grava': ('rocky_trail', .95, 1.05),
                         'arena': ('coast_sand_01', .85, 1.45), 'pasto': ('aerial_grass_rock', .85, .85), 'pasto_seco': ('withered_grass', .95, .80)}.items(): cv2.imwrite(f'{OUT}/{salida}.jpg', tinte(*args), [1, 88])
    cv2.imwrite(f'{OUT}/acantilado.jpg', tinte('marble_cliff_05', .75, 1.05, 1024, ('marble_cliff_03', .35)), [1, 88])
    # Cobre con cardenillo, repetible: ruido en frecuencia estirado hacia abajo como los escurrimientos
    n = 512; r = np.random.default_rng(5)
    def ruido(pot, ex, ey):
        fx = np.fft.fftfreq(n)[None, :]*n*ex; fy = np.fft.fftfreq(n)[:, None]*n*ey; f = np.sqrt(fx*fx+fy*fy); f[0, 0] = 1; z = np.fft.ifft2(np.fft.fft2(r.normal(size=(n, n)))/f**pot).real; return (z-z.mean())/z.std()
    g = ruido(1.35, 1, 1)*.35+ruido(1.15, .30, 2.4)*.8; g = cv2.GaussianBlur(g, (0, 0), 1.2, borderType=cv2.BORDER_REFLECT); fino = ruido(1.05, 1, 1); f = np.clip((g+1.15)/1.0, 0, 1)[..., None]
    verde = np.array([58, 72, 44])+np.clip(fino*.28+.5, 0, 1)[..., None]*np.array([44, 52, 50]); cafe = np.array([16, 26, 50])+np.clip(ruido(1.1, .3, 2.4)*.35+.5, 0, 1)[..., None]*np.array([16, 30, 52])
    cv2.imwrite(f'{OUT}/cobre.jpg', np.clip(cafe*(1-f)+verde*f, 0, 255).astype('u1'), [1, 90])
rocas(); ramillete(); arboles(); texturas()
