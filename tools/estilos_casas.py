"""Estilos para la ciudad de la Isla Amurallada: la misma calle, con la muralla al fondo, en cinco versiones.

    blender --background --factory-startup --python tools/estilos_casas.py -- CARPETA --estilo=madera
        [--vistas=calle,techos] [--ancho=1280] [--muestras=24]

Sólo hace imágenes: nada de esto entra al juego. Cada casa se arma de frente (u a lo largo, o hacia la calle).
"""
import math
import os
import random
import sys

import bpy
from mathutils import Matrix, Vector

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
import disenos_muralla as dm
import muro_redondeado as mr

RAIZ = os.path.dirname(AQUI)
TAU = math.tau


# ---------------------------------------------------------------- materiales
def base(nombre, rug=.85, metal=0.):
    mat = bpy.data.materials.new(nombre)
    dm._mats[nombre] = mat
    mat.use_nodes = True
    nt = mat.node_tree
    bs = nt.nodes['Principled BSDF']
    bs.inputs['Roughness'].default_value = rug
    bs.inputs['Metallic'].default_value = metal
    return nt, bs


def ruido(nt, escala, detalle, a, b, estira=(1, 1, 1)):
    """Ruido en el mundo, llevado de a hasta b"""
    geo = dm.nodo(nt, 'ShaderNodeNewGeometry')
    mp = dm.nodo(nt, 'ShaderNodeMapping')
    mp.inputs['Scale'].default_value = estira
    nt.links.new(geo.outputs['Position'], mp.inputs[0])
    nz = dm.nodo(nt, 'ShaderNodeTexNoise')
    nz.inputs['Scale'].default_value, nz.inputs['Detail'].default_value = escala, detalle
    nt.links.new(mp.outputs[0], nz.inputs['Vector'])
    rm = dm.nodo(nt, 'ShaderNodeMapRange')
    rm.inputs['From Min'].default_value, rm.inputs['From Max'].default_value = .32, .68
    rm.inputs['To Min'].default_value, rm.inputs['To Max'].default_value = a, b
    nt.links.new(nz.outputs[0], rm.inputs['Value'])
    return rm.outputs[0]


def acaba(nt, bs, color, alto=None, relieve=.02, manchas=(.8, 1.1), chorro=True):
    """Manchas grandes y escurrimientos sobre el color, y relieve"""
    L = nt.links.new
    v = ruido(nt, .5, 6., *manchas)
    if chorro:
        mu = dm.nodo(nt, 'ShaderNodeMath', operation='MULTIPLY')
        L(v, mu.inputs[0])
        L(ruido(nt, 1., 5., 1.05, .84, (1.7, 1.7, .13)), mu.inputs[1])
        v = mu.outputs[0]
    hs = dm.nodo(nt, 'ShaderNodeHueSaturation')
    L(v, hs.inputs['Value'])
    if isinstance(color, str):
        hs.inputs['Color'].default_value = dm.lin(color)
    else:
        L(color, hs.inputs['Color'])
    L(hs.outputs[0], bs.inputs['Base Color'])
    bp = dm.nodo(nt, 'ShaderNodeBump')
    bp.inputs['Strength'].default_value, bp.inputs['Distance'].default_value = .6, relieve
    L(alto if alto is not None else ruido(nt, 9., 6., 0., 1.), bp.inputs['Height'])
    L(bp.outputs[0], bs.inputs['Normal'])


def cal(nombre, color, rug=.9):
    nt, bs = base(nombre, rug)
    acaba(nt, bs, color)


def liso(nombre, color, rug=.6, metal=0., manchas=(.88, 1.06)):
    nt, bs = base(nombre, rug, metal)
    acaba(nt, bs, color, relieve=.004, manchas=manchas, chorro=False)


def ladrillo(nombre, color, junta, bw, bh, mortero=.012, var=.16, rug=.88, relieve=.02):
    nt, bs = base(nombre, rug)
    uv = dm.nodo(nt, 'ShaderNodeUVMap')
    br = dm.nodo(nt, 'ShaderNodeTexBrick')
    c = dm.lin(color)
    for k, x in (('Scale', 1.), ('Brick Width', bw), ('Row Height', bh), ('Mortar Size', mortero), ('Mortar Smooth', .3),
                 ('Color1', tuple(q * (1 - var) for q in c[:3]) + (1,)), ('Color2', tuple(min(1, q * (1 + var)) for q in c[:3]) + (1,)), ('Mortar', dm.lin(junta))):
        br.inputs[k].default_value = x
    nt.links.new(uv.outputs[0], br.inputs['Vector'])
    inv = dm.nodo(nt, 'ShaderNodeMath', operation='SUBTRACT')
    inv.inputs[0].default_value = 1.
    nt.links.new(br.outputs['Fac'], inv.inputs[1])
    acaba(nt, bs, br.outputs['Color'], inv.outputs[0], relieve)


def foto(nombre, archivo, metros, tinte, mezcla=.5, rug=.85, relieve=.05, luz=1.):
    """Textura del juego teñida"""
    nt, bs = base(nombre, rug)
    L = nt.links.new
    uv = dm.nodo(nt, 'ShaderNodeUVMap')
    mp = dm.nodo(nt, 'ShaderNodeMapping')
    mp.inputs['Scale'].default_value = (1 / metros,) * 3
    L(uv.outputs[0], mp.inputs[0])
    im = dm.nodo(nt, 'ShaderNodeTexImage')
    im.image = bpy.data.images.load(os.path.join(RAIZ, archivo), check_existing=True)
    L(mp.outputs[0], im.inputs[0])
    gris = dm.nodo(nt, 'ShaderNodeRGBToBW')
    L(im.outputs[0], gris.inputs[0])
    k = dm.nodo(nt, 'ShaderNodeMath', operation='MULTIPLY')
    L(gris.outputs[0], k.inputs[0])
    k.inputs[1].default_value = 5. * luz
    te = dm.nodo(nt, 'ShaderNodeMix', data_type='RGBA', blend_type='MULTIPLY')
    te.inputs[0].default_value = 1.
    L(k.outputs[0], te.inputs[6])
    te.inputs[7].default_value = dm.lin(tinte)
    mx = dm.nodo(nt, 'ShaderNodeMix', data_type='RGBA')
    mx.inputs[0].default_value = mezcla
    L(im.outputs[0], mx.inputs[6])
    L(te.outputs[2], mx.inputs[7])
    acaba(nt, bs, mx.outputs[2], gris.outputs[0], relieve, chorro=False)


def rayado(nombre, color, paso, rug=.5, metal=0., relieve=.05, manchas=(.75, 1.15)):
    """Lámina engargolada, tablas o celosía: rayas a lo largo de la pieza"""
    nt, bs = base(nombre, rug, metal)
    uv = dm.nodo(nt, 'ShaderNodeUVMap')
    sx = dm.nodo(nt, 'ShaderNodeSeparateXYZ')
    nt.links.new(uv.outputs[0], sx.inputs[0])
    pp = dm.nodo(nt, 'ShaderNodeMath', operation='PINGPONG')
    pp.inputs[1].default_value = paso / 2
    nt.links.new(sx.outputs[0], pp.inputs[0])
    rm = dm.nodo(nt, 'ShaderNodeMapRange')
    rm.inputs['From Max'].default_value = .05
    nt.links.new(pp.outputs[0], rm.inputs['Value'])
    acaba(nt, bs, color, rm.outputs[0], relieve, manchas, chorro=False)


def vidrios():
    for n, c, e in (('vidrio', '1b2a33', 0), ('vidrio2', '2c3d45', 0), ('vidrio_luz', 'e8a55c', .45)):
        nt, bs = base(n, .07)
        bs.inputs['Base Color'].default_value = dm.lin(c)
        bs.inputs['Specular IOR Level'].default_value = .9
        if e:
            bs.inputs['Emission Color'].default_value = dm.lin(c)
            bs.inputs['Emission Strength'].default_value = e


def hojas(nombre, a, b):
    nt, bs = base(nombre, .7)
    v = ruido(nt, 3.2, 4., 0., 1.)
    mx = dm.nodo(nt, 'ShaderNodeMix', data_type='RGBA')
    nt.links.new(v, mx.inputs[0])
    mx.inputs[6].default_value, mx.inputs[7].default_value = dm.lin(a), dm.lin(b)
    nt.links.new(mx.outputs[2], bs.inputs['Base Color'])
    bp = dm.nodo(nt, 'ShaderNodeBump')
    bp.inputs['Strength'].default_value, bp.inputs['Distance'].default_value = 1., .25
    nt.links.new(ruido(nt, 7., 5., 0., 1.), bp.inputs['Height'])
    nt.links.new(bp.outputs[0], bs.inputs['Normal'])


def comunes():
    vidrios()
    liso('fierro', '1d1f21', .45, .6)
    liso('lampara', 'e9dfc4', .25)
    liso('tronco', '4a3a2b', .9)
    liso('blanco', 'ece8de', .55)
    liso('marco_osc', '2b2621', .6)
    hojas('verde', '2f4a22', '6f8a3c')
    hojas('flor_r', 'a8243a', 'e0566a')
    hojas('flor_m', 'a3246e', 'd9559f')
    liso('barro', 'a45a38', .8)
    foto('banqueta', 'assets/city/coast/concrete_pavement_02_diff_4k.jpg', 3., '8f8a80', .6, relieve=.01)


# ---------------------------------------------------------------- piezas de casa
def viga(P, p, q, o, an, sale, mat):
    """Madero entre dos puntos (u, z) de la fachada"""
    a, b = Vector(p), Vector(q)
    d = (b - a).normalized()
    n = Vector((-d.y, d.x)) * an / 2
    c = [a - n, b - n, b + n, a + n]
    L = (b - a).length
    P.cara([(k.x, -(o + sale), k.y) for k in c], mat, uv=[(0, 0), (0, L), (an, L), (an, 0)])
    for i in range(4):
        j = (i + 1) % 4
        P.cara([(c[i].x, -o, c[i].y), (c[j].x, -o, c[j].y), (c[j].x, -(o + sale), c[j].y), (c[i].x, -(o + sale), c[i].y)], mat)


def silueta(P, pts, o0, o1, mat, canto=None):
    """Hastial de cualquier perfil, con grueso"""
    P.cara([(u, -o1, z) for u, z in pts], mat, uv=list(pts))
    P.cara([(u, -o0, z) for u, z in pts][::-1], mat, uv=list(pts)[::-1])
    for (a, b), (c, d) in zip(pts, pts[1:] + pts[:1]):
        P.cara([(a, -o0, b), (c, -o0, d), (c, -o1, d), (a, -o1, b)], canto or mat)


def vidrio(r, luz=.13):
    return 'vidrio_luz' if r.random() < luz else r.choice(['vidrio', 'vidrio2'])


def ventana(P, r, u0, u1, z0, z1, o, uc, w, zi, zs, muro, marco, cruz=(2, 3), arco='recto', hondo=.24, luz=.13, sill=None, jamba=None):
    """Paño de muro con su ventana remetida, marco, cruceros, repisa y jambas"""
    n = 2 if arco == 'recto' else 12
    P.vano(u0, u1, z0, z1, o, uc, w, zi, zs, muro, vidrio(r, luz), hondo, arco, dentro=marco if jamba is None else muro, n=n)
    of = o - hondo + .07
    h, g = w / 2, .07
    alza = {'recto': 0, 'medio': h, 'ojiva': h * 1.73, 'bajo': h * .35}[arco]
    P.caja(uc - h, uc - h + g, of - .06, of, zi, zs, marco)
    P.caja(uc + h - g, uc + h, of - .06, of, zi, zs, marco)
    P.caja(uc - h, uc + h, of - .06, of, zi, zi + g, marco)
    P.caja(uc - h, uc + h, of - .06, of, zs - g, zs, marco)
    for k in range(1, cruz[0]):
        u = uc - h + w * k / cruz[0]
        P.caja(u - .025, u + .025, of - .05, of - .01, zi, zs + alza * .93, marco)
    for k in range(1, cruz[1]):
        z = zi + (zs - zi) * k / cruz[1]
        P.caja(uc - h, uc + h, of - .05, of - .01, z - .025, z + .025, marco)
    if sill:
        P.caja(uc - h - .12, uc + h + .12, o, o + .14, zi - .12, zi, sill)
    if jamba:
        P.caja(uc - h - .16, uc - h, o, o + .06, zi, zs, jamba)
        P.caja(uc + h, uc + h + .16, o, o + .06, zi, zs, jamba)
        if arco == 'recto':
            P.caja(uc - h - .2, uc + h + .2, o, o + .1, zs, zs + .22, jamba)
        else:
            P.rosca(uc, w, zs, o, .18, .07, jamba, 'ojiva' if arco == 'ojiva' else 'medio', 14)


def puerta(P, u0, u1, z1, o, uc, w, zs, muro, hoja, arco='recto', marco=None):
    P.vano(u0, u1, 0, z1, o, uc, w, 0, zs, muro, hoja, .35, arco, n=2 if arco == 'recto' else 14)
    P.caja(uc - .03, uc + .03, o - .35, o - .3, 0, zs, 'marco_osc')
    P.caja(uc + .1, uc + .16, o - .35, o - .27, 1., 1.25, 'fierro')
    if marco:
        P.caja(uc - w / 2 - .18, uc - w / 2, o, o + .08, 0, zs, marco)
        P.caja(uc + w / 2, uc + w / 2 + .18, o, o + .08, 0, zs, marco)
        if arco == 'recto':
            P.caja(uc - w / 2 - .25, uc + w / 2 + .25, o, o + .14, zs, zs + .25, marco)
        else:
            P.rosca(uc, w, zs, o, .2, .09, marco, 'ojiva' if arco == 'ojiva' else 'medio', 14)


def bola(P, r, x, o, z, R, mat, n=10):
    """Mata de hojas: esfera abollada"""
    pts, caras = [], []
    m = n // 2 + 1
    for i in range(m + 1):
        t = math.pi * i / m
        for k in range(n):
            a = TAU * k / n
            q = R * r.uniform(.72, 1.18)
            pts.append((x + q * math.sin(t) * math.cos(a), -(o + q * math.sin(t) * math.sin(a)), z + q * .8 * math.cos(t)))
    for i in range(m):
        for k in range(n):
            caras.append((i * n + k, i * n + (k + 1) % n, (i + 1) * n + (k + 1) % n, (i + 1) * n + k))
    P.malla(pts, caras, mat, None, True)


def jardinera(P, r, uc, w, z, o, flor):
    P.caja(uc - w / 2, uc + w / 2, o, o + .24, z - .3, z - .08, 'barro')
    for k in range(int(w / .16)):
        bola(P, r, uc - w / 2 + .1 + .16 * k, o + .13, z - .02 + r.uniform(0, .08), .13, r.choice([flor, flor, 'verde']), 6)


def arbol(P, r, x, o, h, mat='verde'):
    P.torno(x, o, [(.2, 0), (.13, h * .55)], 'tronco', 8, liso=True)
    for _ in range(26):
        a, q, z = r.uniform(0, TAU), h * .3 * math.sqrt(r.random()), r.uniform(.48, 1.)
        bola(P, r, x + q * math.cos(a) * (1.25 - z * .5), o + q * math.sin(a) * (1.25 - z * .5), h * z, h * r.uniform(.09, .15), mat, 9)


def dos_aguas_frente(P, w, d, h, alto, o, vuelo, teja, muro=None, canto='madera', atras=True):
    """Cumbrera hacia la calle: dos faldones a los lados"""
    pend = math.hypot(w / 2, alto)
    k = (w / 2 + vuelo) / (w / 2)
    for s in (-1, 1):
        a, b = (0, h + alto), (s * w / 2 * k, h + alto - alto * k)
        for g, m in ((.0, teja), (-.16, canto)):
            P.cara([(a[0], -(o + vuelo), a[1] + g), (b[0], -(o + vuelo), b[1] + g), (b[0], d, b[1] + g), (a[0], d, a[1] + g)], m, uv=[(0, 0), (0, -pend * k), (d + o + vuelo, -pend * k), (d + o + vuelo, 0)])
        viga(P, a, b, o + vuelo - .02, .3, .07, canto)
    P.tubo([(0, -(o + vuelo), h + alto + .04), (0, d, h + alto + .04)], [.13, .13], teja, 8)
    if muro:
        P.cara([(-w / 2, -o, h), (w / 2, -o, h), (0, -o, h + alto)], muro)
    if atras:
        P.cara([(-w / 2, d - .3, h), (w / 2, d - .3, h), (0, d - .3, h + alto)], muro or canto)


def dos_aguas_lado(P, w, d, h, alto, o, vuelo, teja, muro, canto='madera'):
    """Cumbrera a lo largo de la calle"""
    m = (d + o) / 2
    k = (m + vuelo) / m
    pend = math.hypot(m, alto)
    cy = d - m
    for s in (-1, 1):
        y, z = cy + s * m * k, h + alto - alto * k
        for g, mt in ((0, teja), (-.16, canto)):
            P.cara([(-w / 2 - .15, cy, h + alto + g), (w / 2 + .15, cy, h + alto + g), (w / 2 + .15, y, z + g), (-w / 2 - .15, y, z + g)], mt, uv=[(0, 0), (w, 0), (w, -pend * k), (0, -pend * k)])
        P.cara([(-w / 2 - .15, y, z + .02), (w / 2 + .15, y, z + .02), (w / 2 + .15, y, z - .2), (-w / 2 - .15, y, z - .2)], canto)
    P.tubo([(-w / 2 - .15, cy, h + alto + .04), (w / 2 + .15, cy, h + alto + .04)], [.13, .13], teja, 8)
    for s in (-1, 1):
        P.cara([(s * w / 2, -o, h), (s * w / 2, d, h), (s * w / 2, cy, h + alto)], muro)


def chimenea(P, u, y, z0, z1, mat, boca='barro'):
    P.caja(u - .45, u + .45, -y - .35, -y + .35, z0, z1, mat)
    P.caja(u - .53, u + .53, -y - .43, -y + .43, z1, z1 + .18, mat)
    for s in (-.2, .2):
        P.torno(u + s, -y, [(.13, z1 + .18), (.1, z1 + .65)], boca, 8)


def toldo(P, u0, u1, z, o, vuelo, a, b):
    n = max(4, round((u1 - u0) / .45))
    for k in range(n):
        x0, x1 = u0 + (u1 - u0) * k / n, u0 + (u1 - u0) * (k + 1) / n
        m = a if k % 2 else b
        P.cara([(x0, -o, z), (x1, -o, z), (x1, -(o + vuelo), z - .75), (x0, -(o + vuelo), z - .75)], m)
        P.cara([(x0, -(o + vuelo), z - .75), (x1, -(o + vuelo), z - .75), (x1, -(o + vuelo), z - 1.), (x0, -(o + vuelo), z - 1.)], m)


def balcon(P, u0, u1, z, o, vuelo=.75, mat='fierro', piso='cantera_c'):
    P.caja(u0, u1, o, o + vuelo, z - .16, z, piso)
    P.caja(u0, u1, o + vuelo - .06, o + vuelo - .01, z + .98, z + 1.04, mat)
    P.caja(u0, u1, o + vuelo - .05, o + vuelo - .02, z + .1, z + .13, mat)
    for u in (u0 + .03, u1 - .03):
        P.caja(u - .025, u + .025, o, o + vuelo, z + .98, z + 1.04, mat)
    n = max(3, round((u1 - u0) / .14))
    for k in range(n + 1):
        u = u0 + .02 + (u1 - u0 - .04) * k / n
        P.caja(u - .012, u + .012, o + vuelo - .05, o + vuelo - .02, z, z + 1., mat)


# ---------------------------------------------------------------- 1. madera y teja
def m_madera():
    for k, c in enumerate(['e6dcc3', 'd9c49a', 'cdb9a0', 'e9e3d6', 'c9a07c']):
        cal(f'cal{k}', c)
    liso('madera', '573b28', .8, manchas=(.7, 1.2))
    rayado('tablas', '5a3b25', .22, .8, relieve=.02)
    foto('teja1', 'assets/city/kits/surfaces/teja_diff.jpg', 3.6, '8e4a33', .55, luz=.8)
    foto('teja2', 'assets/city/kits/surfaces/teja_diff.jpg', 3.6, '6e4436', .75, luz=.8)
    foto('piedra', 'assets/city/kits/surfaces/piedra_diff.jpg', 2.6, 'c4b9a6', .85, luz=1.9)
    liso('lona1', 'a83c30', .9)
    liso('lona2', 'e8dcc0', .9)
    foto('suelo', 'assets/isla_brasa/superficies/adoquin_diff.jpg', 3., 'c2b7a4', .8, relieve=.03, luz=1.7)


def c_madera(P, r, w):
    d, z, o = 11., 3.5, 0.
    muro, teja = f'cal{r.randrange(5)}', r.choice(['teja1', 'teja1', 'teja2'])
    # Planta baja de piedra: puerta y escaparate
    corte = -w / 2 + 2.6
    puerta(P, -w / 2, corte, z, 0, -w / 2 + 1.4, 1.25, 2.1, 'piedra', 'tablas', r.choice(['medio', 'recto']), 'madera')
    ventana(P, r, corte, w / 2, 0, z, 0, (corte + w / 2) / 2, w / 2 - corte - 1., .8, 2.7, 'piedra', 'madera', (4, 2), luz=.5, sill='madera')
    P.caja(-w / 2, w / 2, -d, 0, 0, z, 'piedra', sin='f')
    if r.random() < .5:
        toldo(P, corte + .3, w / 2 - .3, 3.1, 0, 1.3, 'lona1', 'lona2')
    pisos = r.choice([2, 2, 3])
    n = max(3, round(w / 2.1))
    for p in range(pisos):
        # Cada piso se asoma un poco más; lo cargan las cabezas de las vigas
        o += .5
        for k in range(2 * n + 1):
            u = -w / 2 + .1 + (w - .2) * k / (2 * n)
            P.caja(u - .09, u + .09, o - .55, o + .12, z - .24, z, 'madera')
        h = 2.85
        P.caja(-w / 2, w / 2, -d, o, z, z + h, muro, sin='f')
        a = w / n
        for k in range(n):
            u0 = -w / 2 + a * k
            ventana(P, r, u0, u0 + a, z, z + h, o, u0 + a / 2, 1.05, z + 1., z + 2.3, muro, 'madera', (2, 3), luz=.16)
            for q in (z + .92, z + 2.38):
                viga(P, (u0, q), (u0 + a, q), o, .16, .07, 'madera')
            m = u0 + a / 2
            if k in (0, n - 1) or r.random() < .35:
                viga(P, (u0 + .1, z + .15), (u0 + a - .1, z + .85), o, .14, .06, 'madera')
                viga(P, (u0 + .1, z + .85), (u0 + a - .1, z + .15), o, .14, .06, 'madera')
            else:
                viga(P, (m, z), (m, z + .9), o, .14, .06, 'madera')
                if r.random() < .5:
                    jardinera(P, r, m, 1.05, z + 1.12, o + .08, 'flor_r')
            for s in (-1, 1):
                viga(P, (m + s * .6, z + .9), (m + s * .6, z + 2.4), o, .13, .07, 'madera')
        for k in range(n + 1):
            u = min(w / 2 - .1, max(-w / 2 + .1, -w / 2 + a * k))
            viga(P, (u, z), (u, z + h), o, .2, .09, 'madera')
        for q in (z + .1, z + h - .1):
            viga(P, (-w / 2, q), (w / 2, q), o, .2, .1, 'madera')
        z += h
    if r.random() < .62:
        alto = w * .8
        dos_aguas_frente(P, w, d, z, alto, o, .55, teja, muro)
        for q, m in ((.32, .68), (.62, .38)):
            viga(P, (-w / 2 * m, z + alto * q), (w / 2 * m, z + alto * q), o, .18, .08, 'madera')
        viga(P, (0, z), (0, z + alto * .95), o, .2, .08, 'madera')
        for s in (-1, 1):
            viga(P, (s * w * .32, z + .1), (s * .1, z + alto * .32), o, .16, .07, 'madera')
            viga(P, (s * w * .17, z), (s * w * .17, z + alto * .62), o, .16, .07, 'madera')
            P.caja(s * w * .085 - .38, s * w * .085 + .38, o, o + .05, z + alto * .37, z + alto * .57, vidrio(r, .3))
    else:
        alto = 6.
        dos_aguas_lado(P, w, d, z, alto, o, .6, teja, muro)
        for k in range(max(1, int(w / 4))):
            u = (k - (max(1, int(w / 4)) - 1) / 2) * 3.6
            Q = dm.Pieza()
            dos_aguas_frente(Q, 1.9, 2.6, z + 1.9, 1.5, o - 1.1, .25, teja, muro)
            Q.caja(-.95, .95, o - 3.6, o - 1.1, z + .3, z + 1.9, muro)
            Q.caja(-.5, .5, o - 1.1, o - 1.03, z + .75, z + 1.75, vidrio(r, .3))
            for s in (-1, 1):
                Q.caja(s * .86 - .1, s * .86 + .1, o - 1.12, o - 1.02, z + .3, z + 1.95, 'madera')
            une(P, Q, u)
    chimenea(P, r.choice([-1, 1]) * w * .28, d * .55, z + 1, z + alto + r.uniform(.4, 1.2), 'piedra')


def une(P, Q, u):
    n = len(P.v)
    P.v += [(x + u, y, z) for x, y, z in Q.v]
    P.f += [tuple(i + n for i in f) for f in Q.f]
    P.m += Q.m
    P.uv += Q.uv
    P.liso += Q.liso


# ---------------------------------------------------------------- 2. piedra y cobre
def m_cobre():
    for k, c in enumerate(['b9b1a1', 'a8a69d', 'c4b698', '9d9c97']):
        ladrillo(f'cantera{k}', c, '7a746a', 1.1, .42, .01, .07)
        ladrillo(f'zocalo{k}', c, '4b463f', 1.5, .55, .05, .05, relieve=.06)
    cal('cantera_c', 'cfc8b8')
    rayado('patina', '5b8a7c', .55, .5, .25, .05, (.7, 1.2))
    rayado('patina2', '78a092', .55, .5, .25, .05, (.7, 1.2))
    liso('cobre_v', 'a65f3b', .38, .85)
    rayado('tablas', '23443d', .3, .5, relieve=.02)
    liso('lona1', '2f5c50', .9)
    liso('lona2', 'e8dcc0', .9)
    foto('suelo', 'assets/isla_brasa/superficies/adoquin_diff.jpg', 3., 'b3b2ae', .9, relieve=.03, luz=1.7)


def c_cobre(P, r, w):
    d, k = 12., r.randrange(4)
    muro, bajo, teja = f'cantera{k}', f'zocalo{k}', r.choice(['patina', 'patina', 'patina2'])
    n = max(3, round(w / 2.7))
    a = w / n
    pu = r.randrange(n)
    z = 4.2
    for i in range(n):
        u0 = -w / 2 + a * i
        if i == pu:
            puerta(P, u0, u0 + a, z, 0, u0 + a / 2, 1.5, 2.6, bajo, 'tablas', 'medio', 'cantera_c')
        else:
            ventana(P, r, u0, u0 + a, 0, z, 0, u0 + a / 2, 1.8, .5, 2.6, bajo, 'marco_osc', (3, 2), 'medio', .4, .5, jamba='cantera_c')
    P.caja(-w / 2, w / 2, -d, 0, 0, z, bajo, sin='f')
    P.caja(-w / 2 - .02, w / 2 + .02, 0, .3, z - .1, z + .16, 'cantera_c')
    pisos = r.choice([2, 3, 3, 4])
    for p in range(pisos):
        h = 3.5 if p == 0 else 3.1
        P.caja(-w / 2, w / 2, -d, 0, z, z + h, muro, sin='f')
        for i in range(n):
            u0 = -w / 2 + a * i
            alto_v = 2.75 if p == 0 else 2.45
            ventana(P, r, u0, u0 + a, z, z + h, 0, u0 + a / 2, 1.15, z + (.12 if p == 0 else .55), z + alto_v, muro, 'blanco', (2, 4), 'recto', .3, .16, 'cantera_c', 'cantera_c')
            if p == 0:
                P.caja(u0 + a / 2 - .85, u0 + a / 2 + .85, 0, .26, z + alto_v + .32, z + alto_v + .44, 'cantera_c')
                balcon(P, u0 + a / 2 - .95, u0 + a / 2 + .95, z + .1, 0)
        z += h
        P.caja(-w / 2, w / 2, 0, .12, z - .1, z + .08, 'cantera_c')
    # Cornisa con canecillos y mansarda de cobre viejo
    P.caja(-w / 2 - .05, w / 2 + .05, -d, .5, z, z + .28, 'cantera_c')
    for i in range(int(w / .6)):
        u = -w / 2 + .3 + .6 * i
        P.caja(u - .1, u + .1, 0, .4, z - .3, z, 'cantera_c')
    z += .28
    m = 3.4
    P.tronco((-w / 2, w / 2, -d, .2), z, (-w / 2 + .1, w / 2 - .1, -d + 1.5, -1.3), z + m, teja)
    P.caja(-w / 2 + .05, w / 2 - .05, -1.45, -1.15, z + m - .05, z + m + .16, 'cobre_v')
    for i in range(n):
        u = -w / 2 + a * (i + .5)
        P.caja(u - .8, u + .8, -1.8, -.05, z + .2, z + 2.1, teja)
        P.caja(u - .5, u + .5, -.05, .0, z + .45, z + 1.95, vidrio(r, .2))
        for s in (-1, 1):
            P.caja(u + s * .65 - .15, u + s * .65 + .15, -.05, .08, z + .2, z + 2.05, 'cantera_c')
        silueta(P, [(u - .95, z + 2.05), (u + .95, z + 2.05), (u, z + 2.75)], -1.9, .12, 'cantera_c', teja)
    for s in (-1, 1):
        P.caja(s * (w / 2 - .25) - .25, s * (w / 2 - .25) + .25, -d * .7, -d * .3, z, z + m + 1.5, muro)
        for q in range(4):
            P.torno(s * (w / 2 - .25), -d * (.36 + .09 * q), [(.14, z + m + 1.5), (.1, z + m + 2.1)], 'barro', 8)
    if r.random() < .4:
        # Torreón con cúpula
        u, R = r.choice([-1, 1]) * (w / 2 - 1.5), 1.7
        P.torno(u, -1., [(R, z - 6.5), (R, z + 3.6), (R + .3, z + 3.7), (R + .3, z + 4.)], 'cantera_c', 24)
        P.torno(u, -1., [(.2, z - 7.6), (R, z - 6.5)], 'cantera_c', 24)
        P.torno(u, -1., [(R + .25, z + 4.), (R + .1, z + 5.2), (R * .72, z + 6.4), (.45, z + 7.3), (.35, z + 8.1), (.0, z + 9.6)], teja, 24)
        for q in range(5):
            t = -.2 + (math.pi + .4) * q / 4
            for zz in (z - 5.6, z - 2.4, z + .9):
                x, y = u + (R + .03) * math.cos(t), -1. + (R + .03) * math.sin(t)
                tx, ty = -math.sin(t) * .33, math.cos(t) * .33
                P.cara([(x - tx, -(y - ty), zz), (x + tx, -(y + ty), zz), (x + tx, -(y + ty), zz + 1.9), (x - tx, -(y - ty), zz + 1.9)], vidrio(r, .25))


# ---------------------------------------------------------------- 3. blanca del mar
def m_blanca():
    cal('encalado', 'f0ede4')
    cal('encalado2', 'e7dfd0')
    cal('encalado3', 'f3efe9')
    liso('azul', '1f5fa0', .5)
    liso('cupula', '2467ad', .4)
    rayado('tablas', '1d5a98', .25, .55, relieve=.02)
    liso('madera', '8a6a48', .8)
    liso('lona1', '2c6fae', .9)
    liso('lona2', 'f0ede4', .9)
    foto('suelo', 'assets/city/coast/concrete_pavement_02_diff_4k.jpg', 4., 'd6cfbf', .85, relieve=.01, luz=.85)


def c_blanca(P, r, w):
    d, muro = 10., r.choice(['encalado', 'encalado', 'encalado2', 'encalado3'])

    def volumen(u0, u1, o, z0, z1, puerta_en=None):
        P.caja(u0, u1, -d, o, z0, z1, muro, sin='f')
        n = max(1, round((u1 - u0) / 2.9))
        a = (u1 - u0) / n
        for i in range(n):
            x = u0 + a * i
            if puerta_en == i:
                P.vano(x, x + a, z0, z1, o, x + a / 2, 1.2, z0, z0 + 1.9, muro, 'tablas', .3, 'medio')
                P.rosca(x + a / 2, 1.2, z0 + 1.9, o, .14, .03, 'azul', 'medio', 14, zi=z0)
            else:
                g = r.choice([.8, .9, 1.1])
                c = x + a / 2 + r.uniform(-.25, .25)
                ventana(P, r, x, x + a, z0, z1, o, c, g, z0 + 1., z0 + 2.15, muro, 'azul', (2, 2), r.choice(['recto', 'recto', 'medio']), .32, .12)
                if r.random() < .6:
                    for s in (-1, 1):
                        P.caja(c + s * (g * .75 + .05) - g / 4, c + s * (g * .75 + .05) + g / 4, o, o + .05, z0 + .95, z0 + 2.2, 'tablas')
                if r.random() < .4:
                    jardinera(P, r, c, g, z0 + 1., o, 'flor_m')
        # Pretil suave
        P.caja(u0, u1, o - .25, o + .04, z1, z1 + .75, muro, b=.1)
        P.caja(u0, u0 + .25, -d, o - .25, z1, z1 + .75, muro, b=.1)
        P.caja(u1 - .25, u1, -d, o - .25, z1, z1 + .75, muro, b=.1)

    h1 = r.uniform(3.2, 3.7)
    n = max(1, round(w / 2.9))
    volumen(-w / 2, w / 2, 0, 0, h1, r.randrange(n))
    s = r.choice([-1, 1])
    m = s * w * r.uniform(-.05, .12)
    u0, u1 = (-w / 2, m) if s > 0 else (m, w / 2)
    o2 = r.choice([0, -.02, -1.8])
    h2 = h1 + r.uniform(3., 3.4)
    volumen(u0, u1, o2, h1, h2, 0 if o2 < -1 else None)
    v0, v1 = (m, w / 2) if s > 0 else (-w / 2, m)
    q = r.random()
    if q < .4:
        # Terraza con pérgola
        for x in (v0 + .4, v1 - .4):
            for o in (-.4, -3.6):
                P.caja(x - .09, x + .09, o - .09, o + .09, h1, h1 + 2.7, 'madera')
        for k in range(9):
            o = -.2 - 3.6 * k / 8
            P.caja(v0 + .1, v1 - .1, o - .05, o + .05, h1 + 2.7, h1 + 2.85, 'madera')
        for _ in range(26):
            bola(P, r, r.uniform(v0, v1), -r.uniform(0, 3.4), h1 + r.uniform(2.6, 3.), r.uniform(.2, .42), r.choice(['flor_m', 'flor_m', 'verde']), 8)
    else:
        volumen(v0, v1, -3.4, h1, h1 + 2.9, 0)
    if r.random() < .45:
        x, R = (u0 + u1) / 2, min(2., (u1 - u0) / 2 - .3)
        P.torno(x, -d * .45, [(R + .1, h2), (R + .1, h2 + 1.), (R + .2, h2 + 1.05), (R + .2, h2 + 1.2)], muro, 28)
        P.torno(x, -d * .45, [(R * math.cos(t), h2 + 1.2 + R * .95 * math.sin(t)) for t in [math.pi / 2 * k / 9 for k in range(10)]], 'cupula', 28)
        P.torno(x, -d * .45, [(.16, h2 + 1.1 + R), (.16, h2 + 1.6 + R), (0, h2 + 1.8 + R)], muro, 10)
    elif r.random() < .5:
        volumen(u0 + .8, u1 - .4, o2 - 2.6, h2, h2 + 2.7)
    # Enredadera que trepa por una orilla
    if r.random() < .55:
        x = r.choice([-1, 1]) * (w / 2 - .5)
        for k in range(34):
            z = r.uniform(.3, h1 + .6)
            bola(P, r, x + r.uniform(-.35, .35) * (.6 + z / 3), .12, z, r.uniform(.16, .34), 'verde' if z < 1.3 or r.random() < .3 else 'flor_m', 8)
    for _ in range(r.randint(1, 3)):
        x = r.uniform(-w / 2 + .5, w / 2 - .5)
        P.torno(x, .45, [(.16, 0), (.25, .42), (.21, .46)], r.choice(['barro', 'azul']), 12)
        bola(P, r, x, .45, .72, .3, 'verde', 8)


# ---------------------------------------------------------------- 4. medina de tierra
def m_medina():
    for k, c in enumerate(['c9a47e', 'bb8f6c', 'd8ba95', 'b08061', 'dcc6a6']):
        cal(f'tierra{k}', c, .95)
    cal('yeso', 'e3cfae')
    liso('madera', '4d3220', .8, manchas=(.7, 1.2))
    rayado('celosia', '5d3d27', .13, .8, relieve=.05)
    rayado('tablas', '2b6a70', .3, .6, relieve=.02)
    liso('azulejo', '1f7f86', .25)
    for n, c in (('lona1', 'c65a2e'), ('lona2', 'e4c48a'), ('lona3', 'a8323a'), ('lona4', '2d7a80')):
        liso(n, c, .95)
    foto('suelo', 'assets/isla_brasa/superficies/adoquin_diff.jpg', 3.4, 'd0b48e', .92, relieve=.02, luz=1.8)


def c_medina(P, r, w):
    d, muro = 11., f'tierra{r.randrange(5)}'
    pisos = r.choice([2, 3, 3, 4])
    z, n = 0., max(2, round(w / 3.))
    a = w / n
    pu = r.randrange(n)
    for p in range(pisos):
        h = 3.9 if p == 0 else 3.2
        P.caja(-w / 2, w / 2, -d, 0, z, z + h, muro, sin='f')
        mira = r.randrange(n) if p and r.random() < .75 else -1
        for i in range(n):
            u0 = -w / 2 + a * i
            c = u0 + a / 2
            if p == 0 and i == pu:
                puerta(P, u0, u0 + a, z + h, 0, c, 1.5, 1.8, muro, 'tablas', 'ojiva', 'azulejo')
                P.caja(c - 1.25, c - 1.08, 0, .06, 0, 3.55, 'yeso')
                P.caja(c + 1.08, c + 1.25, 0, .06, 0, 3.55, 'yeso')
                P.caja(c - 1.25, c + 1.25, 0, .06, 3.4, 3.55, 'yeso')
            elif p == 0:
                if r.random() < .6:
                    ventana(P, r, u0, u0 + a, 0, h, 0, c, 2., .0, 1.5, muro, 'madera', (1, 1), 'ojiva', 1.1, .75, jamba='yeso')
                    q = r.sample(['lona1', 'lona2', 'lona3', 'lona4'], 2)
                    toldo(P, c - 1.3, c + 1.3, 3.5, 0, 1.5, *q)
                    for s in (-.6, 0, .6):
                        P.torno(c + s, .3, [(.1, 0), (.24, .25), (.16, .5), (.12, .55)], r.choice(['barro', 'azulejo', 'barro']), 12)
                else:
                    ventana(P, r, u0, u0 + a, 0, h, 0, c, .7, 1.7, 2.4, muro, 'madera', (3, 4), 'ojiva', .4, .2)
            elif i == mira:
                # Balcón cerrado de celosía
                P.cara([(u0, 0, z), (u0 + a, 0, z), (u0 + a, 0, z + h), (u0, 0, z + h)], muro)
                P.caja(c - .95, c + .95, 0, .85, z + .5, z + 2.7, 'celosia')
                for q in (.5, 1.25, 2.6):
                    P.caja(c - 1.02, c + 1.02, 0, .92, z + q, z + q + .12, 'madera')
                for s in (-.95, -.32, .32, .95):
                    P.caja(c + s - .05, c + s + .05, .8, .92, z + .5, z + 2.7, 'madera')
                P.tronco((c - 1.05, c + 1.05, 0, .98), z + 2.72, (c - .7, c + .7, 0, .3), z + 3.1, 'madera')
                for s in (-.7, .7):
                    viga(P, (c + s, z - .1), (c + s, z + .5), .2, .14, .4, 'madera')
            else:
                g = r.choice([.65, .8, .95])
                ventana(P, r, u0, u0 + a, z, z + h, 0, c, g, z + 1., z + 1.85, muro, 'madera', (3, 4), 'ojiva', .35, .25, jamba=r.choice(['yeso', 'yeso', 'azulejo']))
        z += h
        # Cabezas de viga
        if p < pisos - 1 or r.random() < .7:
            for k in range(int(w / .75)):
                u = -w / 2 + .4 + .75 * k
                P.torno(u, .0, [(.0, 0), (.0, .01)], 'madera', 6)
                P.caja(u - .08, u + .08, -.1, .42, z - .35, z - .19, 'madera')
    P.caja(-w / 2, w / 2, -.35, .06, z, z + .8, muro)
    for s in (-1, 1):
        P.caja(s * (w / 2 - .17) - .17, s * (w / 2 - .17) + .17, -d, -.35, z, z + .8, muro)
    q = r.random()
    for k in range(int(w / 1.1)):
        u = -w / 2 + .55 + 1.1 * k
        if q < .6:
            P.caja(u - .36, u + .36, -.35, .06, z + .8, z + 1.1, muro)
            P.caja(u - .17, u + .17, -.35, .06, z + 1.1, z + 1.4, muro)
    # Cuarto de azotea, y a veces torre de viento
    x = r.choice([-1, 1]) * w * .2
    P.caja(x - 1.7, x + 1.7, -d * .85, -d * .45, z, z + 2.6, muro)
    if r.random() < .38:
        x, y = -x, -3.2
        P.caja(x - 1.35, x + 1.35, y - 1.35, y + 1.35, z, z + 7., muro)
        for zz in (z + 3.8,):
            for s in (-.8, 0, .8):
                P.caja(x + s - .24, x + s + .24, y + 1.3, y + 1.38, zz, zz + 2.6, 'sombra')
                P.caja(x + 1.3, x + 1.38, y + s - .24, y + s + .24, zz, zz + 2.6, 'sombra')
                P.caja(x - 1.38, x - 1.3, y + s - .24, y + s + .24, zz, zz + 2.6, 'sombra')
        P.caja(x - 1.5, x + 1.5, y - 1.5, y + 1.5, z + 7., z + 7.35, 'yeso')
        for zz in (z + 1.5, z + 3.2):
            for s in (-.9, 0, .9):
                P.caja(x + s - .06, x + s + .06, y - 1.9, y + 1.9, zz, zz + .12, 'madera')


# ---------------------------------------------------------------- 5. angostas de colores
def m_canal():
    for k, (c, j) in enumerate([('8c3f2e', 'b9a99a'), ('6d352b', 'a08f82'), ('a65a3a', 'c4b3a0'), ('4e3a36', '8d8078')]):
        ladrillo(f'fach{k}', c, j, .24, .075, .009, .2, relieve=.008)
    for k, c in enumerate(['d9a441', '2f5d73', 'c5583c', '6f8f7a', 'e2d6bd', '8a3b46'], 4):
        cal(f'fach{k}', c)
    foto('teja1', 'assets/city/kits/surfaces/teja_diff.jpg', 3.2, '5b3a33', .85, luz=.75)
    foto('teja2', 'assets/city/kits/surfaces/teja_diff.jpg', 3.2, '3f4247', .95, luz=.8)
    for n, c in (('tablas', '1f3f38'), ('tablas2', '7d2a26'), ('tablas3', '223a5c')):
        rayado(n, c, .5, .35, relieve=.015)
    cal('piedra', 'a9a294')
    liso('madera', '4a3323', .8)
    liso('lona1', '27566b', .9)
    liso('lona2', 'eee6d6', .9)
    foto('suelo', 'assets/isla_brasa/superficies/adoquin_diff.jpg', 2.6, 'b58f7c', .88, relieve=.03, luz=1.7)


def c_canal(P, r, w):
    d, muro, teja = 12., f'fach{r.randrange(10)}', r.choice(['teja1', 'teja2'])
    n = 2 if w < 5.6 else 3
    a = w / n
    pie = .75
    P.caja(-w / 2, w / 2, -d, .06, 0, pie, 'piedra')
    pu = r.choice([0, n - 1])
    z = pie + 3.5
    P.caja(-w / 2, w / 2, -d, 0, pie, z, muro, sin='f')
    for i in range(n):
        u0 = -w / 2 + a * i
        c = u0 + a / 2
        if i == pu:
            P.vano(u0, u0 + a, pie, z, 0, c, 1.1, pie, pie + 2.7, muro, r.choice(['tablas', 'tablas2', 'tablas3']), .3, 'recto', n=2)
            P.caja(c - .5, c + .5, -.24, -.2, pie + 2.15, pie + 2.6, 'vidrio_luz')
            P.caja(c - .55, c + .55, -.27, -.18, pie + 2.05, pie + 2.14, 'blanco')
            for s in (-1, 1):
                P.caja(c + s * .66 - .11, c + s * .66 + .11, 0, .1, pie, pie + 2.75, 'blanco')
            P.caja(c - .9, c + .9, 0, .22, pie + 2.75, pie + 3., 'blanco')
            for k in range(4):
                P.caja(c - .8, c + .8, .45 + .3 * (k - 1) if k else .06, .45 + .3 * k, 0, pie - .19 * k, 'piedra')
            for s in (-1, 1):
                viga(P, (c + s * .78, 0), (c + s * .78, pie + 1.), .3, .05, .05, 'fierro')
                P.tubo([(c + s * .78, -.32, pie + 1.), (c + s * .78, -1.35, .95), (c + s * .78, -1.35, 0)], [.03] * 3, 'fierro', 6)
        else:
            ventana(P, r, u0, u0 + a, pie, z, 0, c, min(1.35, a - .45), pie + .6, pie + 2.8, muro, 'blanco', (2, 3), luz=.35, sill='blanco')
    for p in range(r.choice([2, 3, 3])):
        h = 3.05 - .15 * p
        P.caja(-w / 2, w / 2, -d, 0, z, z + h, muro, sin='f')
        for i in range(n):
            u0 = -w / 2 + a * i
            ventana(P, r, u0, u0 + a, z, z + h, 0, u0 + a / 2, 1.12, z + .6, z + h - .42, muro, 'blanco', (2, 3), r.choice(['recto', 'recto']), .14, .2, 'blanco')
            P.caja(u0 + a / 2 - .72, u0 + a / 2 + .72, 0, .05, z + h - .42, z + h - .18, 'blanco' if int(muro[4:]) > 3 else 'piedra')
        z += h
    alto = w * .82
    dos_aguas_frente(P, w - .1, d, z - .1, alto - .2, -.4, 0, teja, None, 'madera')
    tipo = r.choice(['escalon', 'campana', 'cuello', 'escalon'])
    m = w / 2
    if tipo == 'escalon':
        k = 5
        der = []
        for i in range(k):
            x = m - (m - .55) * i / (k - 1)
            der += [(x, z + (alto + .6) * i / k), (x, z + (alto + .6) * (i + 1) / k)]
        pts = [(-x, y) for x, y in der] + der[::-1]
        for i in range(k):
            x, y = m - (m - .55) * i / (k - 1), z + (alto + .6) * (i + 1) / k
            for s in (-1, 1):
                largo = (m - .55) / (k - 1) if i < k - 1 else .55
                P.caja(min(s * x, s * (x - largo)) - .06, max(s * x, s * (x - largo)) + .06, -.38, .08, y, y + .12, 'blanco')
    else:
        curva = [(m, 0), (m, .1), (m * .93, .22), (m * .74, .36), (m * .56, .52), (m * .46, .72), (m * .42, .88)] if tipo == 'campana' else [(m, 0), (m, .1), (m * .46, .16), (m * .46, .86)]
        der = [(x, z + (alto + .5) * y) for x, y in curva]
        pts = [(-x, y) for x, y in der] + der[::-1]
        t = der[-1][0]
        P.caja(-t - .15, t + .15, -.38, .16, der[-1][1], der[-1][1] + .16, 'blanco')
        silueta(P, [(-t - .1, der[-1][1] + .16), (t + .1, der[-1][1] + .16)] + [((t + .1) * math.cos(q), der[-1][1] + .16 + .75 * math.sin(q)) for q in [math.pi * i / 10 for i in range(1, 10)]], -.3, .1, 'blanco')
        for s in (-1, 1):
            for p0, p1 in zip(der[1:], der[2:]):
                viga(P, (s * p0[0], p0[1]), (s * p1[0], p1[1]), 0, .24, .1, 'blanco')
    silueta(P, pts, -.35, 0, muro)
    P.caja(-.5, .5, 0, .05, z + alto * .28, z + alto * .28 + 1.25, 'blanco')
    P.caja(-.42, .42, .05, .07, z + alto * .28 + .08, z + alto * .28 + 1.17, vidrio(r, .3))
    P.caja(-.08, .08, 0, 1.1, z + alto * .72, z + alto * .72 + .18, 'madera')
    P.tubo([(0, -.95, z + alto * .72), (0, -.95, z + alto * .72 - .5)], [.02, .02], 'fierro', 6)
    chimenea(P, r.choice([-1, 1]) * w * .2, d * .6, z + 1.5, z + alto + .9, 'fach1')


# ---------------------------------------------------------------- escena
def farola(P, x, o):
    """Farol de cuatro vidrios, apagado: es de día"""
    P.torno(x, o, [(.2, 0), (.2, .25), (.09, .5), (.06, 3.5), (.12, 3.6)], 'fierro', 10, liso=True)
    P.tronco((x - .12, x + .12, o - .12, o + .12), 3.6, (x - .2, x + .2, o - .2, o + .2), 4.15, 'lampara')
    P.tronco((x - .27, x + .27, o - .27, o + .27), 4.15, (x - .05, x + .05, o - .05, o + .05), 4.45, 'fierro')


ESTILOS = {
    # anchos, materiales, casa, árbol, separación entre faroles
    'madera': ((7., 9.6), m_madera, c_madera),
    'cobre': ((9.5, 13.5), m_cobre, c_cobre),
    'blanca': ((7.5, 10.5), m_blanca, c_blanca),
    'medina': ((7., 11.), m_medina, c_medina),
    'canal': ((5., 6.6), m_canal, c_canal),
}
CALLE = 7.6
MURO_Y = 320.


def importa(archivo):
    antes = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(RAIZ, archivo))
    nuevos = [o for o in bpy.data.objects if o not in antes]
    cajas = [o.matrix_world @ Vector(c) for o in nuevos if o.type == 'MESH' for c in o.bound_box]
    lo, hi = [Vector([f(c[i] for c in cajas) for i in range(3)]) for f in (min, max)]
    col = bpy.data.collections.new(os.path.basename(archivo))
    for o in nuevos:
        for c in list(o.users_collection):
            c.objects.unlink(o)
        col.objects.link(o)
    return col, lo, hi


def copia(col, modelo, largo, x, y, giro, eje=None):
    """Pone un modelo a su tamaño real; `largo` es la medida del eje pedido"""
    c, lo, hi = modelo
    t = hi - lo
    k = largo / (max(t.x, t.y) if eje is None else t[eje])
    if eje is None and t.x > t.y:
        giro += math.pi / 2
    o = bpy.data.objects.new('copia', None)
    o.instance_type, o.instance_collection = 'COLLECTION', c
    m = (lo + hi) / 2
    o.matrix_world = Matrix.Translation((x, y, .06)) @ Matrix.Rotation(giro, 4, 'Z') @ Matrix.Scale(k, 4) @ Matrix.Translation((-m.x, -m.y, -lo.z))
    col.objects.link(o)


def main():
    args = sys.argv[sys.argv.index('--') + 1:]
    op = dict(a[2:].split('=', 1) for a in args[1:] if '=' in a)
    nombre = op['estilo']
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for m in ('cycles', 'io_scene_gltf2'):
        bpy.ops.preferences.addon_enable(module=m)
    ancho = int(op.get('ancho', 1280))
    sc, cam, sol = dm.escena(int(op.get('muestras', 24)), ancho, ancho * 9 // 16)
    sol.rotation_euler = Vector((.55, .34, -.88)).to_track_quat('-Z', 'Y').to_euler()
    sc.view_settings.exposure = float(op.get('luz', .95 if nombre == 'madera' else .6))
    col = bpy.data.collections.new('calle')
    sc.collection.children.link(col)
    r = random.Random(11)
    (w0, w1), mats, casa = ESTILOS[nombre]
    comunes()
    mats()
    # La muralla de fondo, por dentro y con su puerta al final de la calle
    mr.L, mr.COSTILLAS = 480., tuple(s * 135. * k for k in (1, 2, 3) for s in (-1, 1))
    mundo = Matrix.Translation((0, MURO_Y, -4)) @ Matrix.Rotation(math.pi, 4, 'Z')
    for me in mr.muro(random.Random(7)):
        dm.poner(col, me, mundo)
    mr.vestir(col, mundo)
    # Doce casas distintas, repetidas en cinco calles
    casas = []
    for k in range(14):
        w = w0 + (w1 - w0) * ((k * 5) % 14) / 13
        P = dm.Pieza()
        casa(P, r, w)
        casas.append((w, P.objeto(f'casa{k}')))
    S = dm.Pieza()
    S.caja(-900, 900, -MURO_Y - 200, 400, -1, -.02, 'pasto')
    for c in range(-3, 4):
        x = c * 44.
        S.caja(x - CALLE, x + CALLE, -290, 75, -.5, .0, 'suelo')
        for s in (-1, 1):
            a, b = sorted((x + s * CALLE, x + s * (CALLE - 2.1)))
            S.caja(a, b, -290, 75, 0, .16, 'banqueta')
            y, antes = -72., None
            while y < 285:
                w, me = r.choice([q for q in casas if q[1] is not antes])
                antes = me
                giro = math.pi / 2 if s < 0 else -math.pi / 2
                dm.poner(col, me, Matrix.Translation((x + s * CALLE, y + w / 2, .1)) @ Matrix.Rotation(giro, 4, 'Z'))
                y += w + (r.choice([0, 0, 0, 2.2]) if nombre in ('blanca', 'medina') else .02)
                # Una bocacalle cada tanto
                if r.random() < .06 and y > -20:
                    y += 7
    for k in range(18):
        for s in (-1, 1):
            y = -64 + 20 * k + (10 if s > 0 else 0)
            farola(S, s * (CALLE - 1.8), -y)
    # Árboles o palmas en la banqueta
    palma = importa('assets/city/palms/palm_tree.glb') if nombre in ('blanca', 'medina') else None
    for k in range(7):
        s = 1 if k % 2 else -1
        y = -38 + 23 * k
        if palma:
            copia(col, palma, r.uniform(7, 9), s * (CALLE - 1.6), y, r.uniform(0, 6), 2)
        else:
            arbol(S, r, s * (CALLE - 1.5), -y, r.uniform(4.6, 6.2))
    if nombre == 'medina':
        # Lonas de lado a lado de la calle
        for k in range(6):
            y, n = -28 + 15 * k + r.uniform(-2, 2), 10
            for i in range(n):
                x0, x1 = [-CALLE + 2 * CALLE * q / n for q in (i, i + 1)]
                z0, z1 = [6.4 - 1.1 * (1 - (x / CALLE) ** 2) for x in (x0, x1)]
                S.cara([(x0, y, z0), (x1, y, z1), (x1, y + 3.6, z1 + .5), (x0, y + 3.6, z0 + .5)], ['lona1', 'lona2', 'lona3', 'lona4'][k % 4])
    dm.poner(col, S.objeto('suelo'), Matrix.Identity(4))
    for f, x, y, g in (('blue-sedan-car', -2.6, -39, math.pi), ('yellow-taxi-cab', 2.7, -16, 0), ('brown-hatchback-car', 2.7, 22, 0)):
        copia(col, importa(f'assets/vehicles/{f}.glb'), 4.7, x, y, g)
    dm.bruma(14000.)
    vistas = {'calle': ((-1.7, -61, 2.5), (.9, 40, 14.5), 22), 'techos': ((-19, -84, 36), (9, 60, 20), 24), 'fachada': ((-3.8, -24, 2.6), (7.6, -8, 6.6), 20)}
    for v in op.get('vistas', 'calle,techos').split(','):
        dm.mirar(cam, *vistas[v])
        sc.render.filepath = os.path.join(os.path.abspath(args[0]), f'{nombre}_{v}.jpg')
        bpy.ops.render.render(write_still=True)


if __name__ == '__main__':
    main()
