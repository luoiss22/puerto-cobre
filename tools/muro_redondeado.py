"""La muralla gris sobria con las orillas y esquinas redondeadas: un pedazo por fuera y otro por dentro.

    blender --background --factory-startup --python tools/muro_redondeado.py -- CARPETA [--ancho=1280] [--muestras=16]
"""
import math
import os
import random
import sys

import bpy
import numpy as np
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import disenos_muralla as dm

TAU, H, NIVEL, L = math.tau, 300., 4., 120.
PUERTA, PUERTA_Z = 15., 31.
# En el juego van cada 135 m (COSTILLA_CADA en scripts/muralla.gd); aquí más juntas porque el pedazo es corto
COSTILLAS = (-90., -45., 45., 90.)
MATS = ['lisa_gris', 'lisa_gris_clara', 'lisa_gris_media']
FRENTE = dm.pie(0.) + 4


def lomo(x, medio, sale, n=5.):
    """Saliente de caja con las dos orillas redondas"""
    return sale * np.clip(1 - np.abs(x / medio) ** n, 0, 1) ** (1 / n)


def esquina(u, r=5.):
    """Cuánto se mete la cara al llegar a la punta del pedazo"""
    x = np.clip((np.abs(u) - (L - r)) / r, 0, 1)
    return r * (1 - np.sqrt(1 - x * x))


def salientes(u, z):
    s = np.zeros_like(u)
    for c in COSTILLAS:
        s = np.maximum(s, lomo(u - c, 4.6, 3.4))
    return s, lomo(z - 218.7, 1.9, 2.)


def caras():
    u = np.unique(np.round(np.concatenate([np.arange(-L, L + .1, 1.)] + [np.linspace(c - 5, c + 5, 41) for c in COSTILLAS] + [s * (L - 5 + 5 * np.sin(np.linspace(0, math.pi / 2, 14))) for s in (-1, 1)]), 3))
    z = np.unique(np.round(np.concatenate([np.arange(-12, 294, 1.5), np.linspace(216.6, 220.8, 17), [294]]), 3))
    U, Z = np.meshgrid(u, z)
    return u, z, U, Z


def rejilla(nombre, X, Y, Z, V, U, mats, quitar=None, voltea=False):
    nf, nc = X.shape
    i = (np.arange(nf - 1)[:, None] * nc + np.arange(nc - 1)[None]).ravel()
    q = np.stack([i, i + 1, i + nc + 1, i + nc], 1)
    m = mats.ravel()[q].max(1)
    if quitar is not None:
        deja = ~quitar.ravel()[q].all(1)
        q, m = q[deja], m[deja]
    if voltea:
        q = q[:, ::-1]
    me = bpy.data.meshes.new(nombre)
    me.from_pydata(np.stack([X, Y, Z], -1).reshape(-1, 3).tolist(), [], q.tolist())
    for n in MATS:
        me.materials.append(dm.material(n))
    me.polygons.foreach_set('material_index', m.astype(np.int32))
    me.polygons.foreach_set('use_smooth', np.ones(len(q), bool))
    me.uv_layers.new(name='UVMap').data.foreach_set('uv', np.stack([U, V], -1).reshape(-1, 2)[q.ravel()].astype(np.float32).ravel())
    me.update()
    return me


def muro(r):
    """Una sola pieza: las dos caras, el lomo de arriba y las puntas"""
    piezas = []
    u, z, U, Z = caras()
    costilla, cornisa = salientes(U, Z)
    sale = np.maximum(costilla, cornisa)
    hueco = np.where(Z < PUERTA_Z, np.abs(U), np.hypot(U, Z - PUERTA_Z)) < PUERTA + 4
    perfil = np.array([dm.pie(k) for k in z])
    tapas = {}
    for lado in (1, -1):
        base = perfil if lado > 0 else np.full_like(perfil, 15.)
        v = np.concatenate([[0], np.cumsum(np.hypot(np.diff(base), np.diff(z)))]) - 12
        V = np.repeat(v[:, None], len(u), 1)
        O = base[:, None] + sale - esquina(U)
        mats = (sale > .4).astype(int)
        # Pocos bloques de otro tono, a la medida de la junta
        puestos = []
        while len(puestos) < 12:
            fila, col = r.randint(6, 36), r.randint(-7, 6)
            a = 16 * col + (8 if fila % 2 else 0)
            if (abs(a + 8) < 36 and fila < 19) or a + 16 > L - 6 or a < 6 - L or any(abs(a - c) < 24 and abs(fila - f) < 2 for c, f in puestos):
                continue
            puestos.append((a, fila))
            en = (U >= a) & (U <= a + 16) & (V >= 7.5 * fila) & (V <= 7.5 * fila + 7.5) & (sale < .05)
            mats[en] = r.choice([1, 2])
        # El color del bloque lo da la cara completa, no sus orillas
        piezas.append(rejilla(f'cara{lado}', U, -lado * O, Z, V, U, mats, hueco, voltea=lado < 0))
        tapas[lado] = (O[-1], O[:, 0])
    # Remate: pretiles de lomo redondo, un poco volados, y la calle hundida entre los dos
    a, b = tapas[1][0], -tapas[-1][0]
    filas = []
    for t in np.linspace(-math.pi / 2, math.pi, 22):
        k = lambda x: math.copysign(abs(x) ** .7, x)
        filas.append((a - 1. + 2.2 * k(math.cos(t)), 297. + 3. * k(math.sin(t))))
    for t in np.linspace(0, math.pi * 1.5, 22):
        filas.append((b + 1. + 2.2 * k(math.cos(t)), 297. + 3. * k(math.sin(t))))
    O = np.stack([f[0] for f in filas])
    Z3 = np.repeat(np.array([f[1] for f in filas])[:, None], len(u), 1) - .5 * esquina(u)[None]
    d = np.concatenate([[0], np.cumsum(np.hypot(np.diff(O[:, 200]), np.diff(Z3[:, 200])))])
    piezas.append(rejilla('remate', np.repeat(u[None], len(filas), 0), -O, Z3, np.repeat(d[:, None], len(u), 1), np.repeat(u[None], len(filas), 0), np.ones_like(O, int)))
    # Las dos puntas del pedazo
    for s, col in ((-1, 0), (1, -1)):
        borde = [(s * L, -o, k) for o, k in zip(tapas[1][1], z)] + [(s * L, o, k) for o, k in list(zip(tapas[-1][1], z))[::-1]]
        P = dm.Pieza()
        P.cara(borde, 'lisa_gris', uv=[(-y, k) for _, y, k in borde])
        piezas.append(P.objeto('punta'))
    return piezas


def bloque(col, mundo, contorno, o0, o1, mat, radio):
    """Silueta (u, z) con grueso de o0 a o1 y todas sus orillas redondeadas"""
    n = len(contorno)
    v = [(x, -o0, z) for x, z in contorno] + [(x, -o1, z) for x, z in contorno]
    caras = [tuple(range(n)), tuple(range(2 * n - 1, n - 1, -1))] + [(k, k + n, (k + 1) % n + n, (k + 1) % n) for k in range(n)]
    me = bpy.data.meshes.new('bloque')
    me.from_pydata(v, [], caras)
    import bmesh
    b = bmesh.new()
    b.from_mesh(me)
    bmesh.ops.recalc_face_normals(b, faces=b.faces)
    uv = b.loops.layers.uv.new('UVMap')
    for f in b.faces:
        f.smooth = True
        for l in f.loops:
            x, y, z = l.vert.co
            l[uv].uv = (x, z) if abs(f.normal.y) > .7 else ((-y, z) if abs(f.normal.x) > .7 else (x, -y))
    b.to_mesh(me)
    b.free()
    me.materials.append(dm.material(mat))
    ob = dm.poner(col, me, mundo)
    m = ob.modifiers.new('orilla', 'BEVEL')
    m.width, m.segments, m.limit_method, m.angle_limit = radio, 5, 'ANGLE', math.radians(40)
    m.harden_normals = True
    return ob


def en_u(medio, alto, abajo=-12.):
    """Silueta de portal: bloque con el vano en arco"""
    arco = [(PUERTA * math.cos(t), PUERTA_Z + PUERTA * math.sin(t)) for t in np.linspace(0, math.pi, 41)]
    return [(medio, abajo), (medio, alto), (-medio, alto), (-medio, abajo), (-PUERTA, abajo)] + arco[::-1] + [(PUERTA, abajo)]


def vestir(col, mundo):
    bloque(col, mundo, en_u(29, 62), 5., FRENTE, 'lisa_gris_clara', 2.6)
    bloque(col, mundo, en_u(21, 53), 5., -17.4, 'lisa_gris_clara', 1.2)
    # Medallón
    z = 96.
    caida = math.atan2(dm.pie(z - 6) - dm.pie(z + 6), 12.)
    eje = mundo @ Matrix.Translation((0, -dm.pie(z), z)) @ Matrix.Rotation(math.pi / 2 - caida, 4, 'X')
    P = dm.Pieza()
    P.torno(0, 0, [(13.5, -3), (13.5, .6), (13, 1.5), (12, 1.9), (0, 1.9)], 'lisa_gris_clara', 72, liso=True)
    dm.poner(col, P.objeto('disco'), eje)
    ling = bloque(col, eje @ Matrix.Rotation(-math.pi / 2, 4, 'X') @ Matrix.Translation((0, 0, 0)), [(-7.6, -4.6), (7.6, -4.6), (5, 4.6), (-5, 4.6)], 1.5, 3.4, 'cobre', .7)
    ling.matrix_world = eje @ Matrix(((1, 0, 0, 0), (0, 0, 1, 0), (0, -1, 0, 0), (0, 0, 0, 1)))
    # Por dentro: ventanas de esquinas redondas y elevador
    P = dm.Pieza()
    for k in range(-12, 12):
        u = 9.4 * (k + .5)
        if min(abs(u - q) for q in COSTILLAS) > 6:
            c = [(u + sx * .45 + .4 * math.cos(t), 15.2, 208 + sz * 2.6 + .4 * math.sin(t)) for sx, sz, t0 in ((1, 1, 0), (-1, 1, 1), (-1, -1, 2), (1, -1, 3)) for t in np.linspace(t0 * math.pi / 2, (t0 + 1) * math.pi / 2, 5)]
            P.cara(c[::-1], 'luz')
    for u in (61, 74):
        P.tubo([(u, 16., NIVEL), (u, 16., H - 4)], [.6, .6], 'hierro', 10)
    for k in range(6):
        dm.farol(P, -100 + 40 * k, 12, H - 2.5, 7)
    dm.poner(col, P.objeto('detalles'), mundo)
    bloque(col, mundo, [(60, 128), (75, 128), (75, 136), (60, 136)], -16.5, -25, 'cobre', 1.6)
    bloque(col, mundo, [(62, 130), (73, 130), (73, 134), (62, 134)], -24, -25.25, 'luz', .5)


def main():
    args = sys.argv[sys.argv.index('--') + 1:]
    op = dict(a[2:].split('=', 1) for a in args[1:] if '=' in a)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.preferences.addon_enable(module='cycles')
    ancho = int(op.get('ancho', 1280))
    sc, cam, sol = dm.escena(int(op.get('muestras', 16)), ancho, ancho * 19 // 36)
    col = bpy.data.collections.new('muro')
    sc.collection.children.link(col)
    r = random.Random(7)
    piezas = muro(r)
    X = 175
    for mundo in (Matrix.Translation((-X, 0, 0)), Matrix.Translation((X, 0, 0)) @ Matrix.Rotation(math.pi, 4, 'Z')):
        for me in piezas:
            dm.poner(col, me, mundo)
        vestir(col, mundo)
    Q = dm.Pieza()
    Q.caja(-6000, 6000, -6000, 6000, -14, NIVEL - .1, 'pasto')
    casas = [dm.casa(r, r.uniform(9, 14), r.uniform(9, 13), r.choice([7, 7, 10.5, 14]), r.choice(['cal', 'cal2', 'cal4', 'blanco']), r.choice(['teja', 'teja', 'techo'])).objeto(f'c{k}') for k in range(12)]
    for x, o0, filas in ((-X, FRENTE, (40, 66)), (X, 15, (34, 60, 86, 112))):
        Q.caja(x - 9, x + 9, -400, 700, NIVEL - .1, NIVEL + .05, 'asfalto')
        for o, lado, c in ((26, 1, 'rojo'), (70, -1, 'blanco'), (118, 1, 'azul')):
            Q.caja(x + lado * 4 - 1.3, x + lado * 4 + 1.3, o0 + o, o0 + o + 11, NIVEL + .6, NIVEL + 3.7, c)
        for o in filas:
            for lado in (-1, 1):
                for k in range(7):
                    if r.random() < .85:
                        dm.poner(col, r.choice(casas), Matrix.Translation((x + lado * (21 + 14.5 * k), -(o0 + o), NIVEL)))
    dm.poner(col, Q.objeto('suelo'), Matrix.Identity(4))
    dm.bruma(14000.)
    vistas = {'lados': ((-210, -640, 92), (4, 0, 134), 25), 'orilla': ((-330, -250, 62), (-190, 0, 84), 24)}
    for v in op.get('vistas', 'lados').split(','):
        dm.mirar(cam, *vistas[v])
        sc.render.filepath = os.path.join(os.path.abspath(args[0]), f'redondo_{v}.jpg')
        bpy.ops.render.render(write_still=True)


if __name__ == '__main__':
    main()
