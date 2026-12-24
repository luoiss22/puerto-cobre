"""Propuestas para la muralla de Isla Plata: un muro liso y altísimo, sin torres, en tres versiones.

Uso: blender --background --factory-startup --python tools/disenos_muralla.py -- <carpeta> [--solo=1,3]
     [--vistas=mar,aire,dentro,puerta] [--presa=<presa.glb>] [--muestras=20] [--ancho=1280]

Solo hace imágenes: nada de esto entra al juego. Metros, Z arriba. El muro se arma derecho (u a lo largo,
o hacia afuera) y luego se dobla sobre el contorno, para que sea continuo también en las curvas.
Con --presa pone además las tres junto a la Presa del Cobre, a la misma escala.
"""
import math
import os
import random
import sys

import bpy
import numpy as np
from mathutils import Matrix, Vector

TAU = math.tau
CORONA_PRESA = 261.
# Contorno: medio ancho, medio fondo y radio de las esquinas. Es la costa de scripts/gran_plata.gd metida 55 m;
# el origen es su CENTRO (1700, -565) y las puertas quedan frente a los dos puentes y a la Calzada del Aro
MX, MY, ESQ = 845., 940., 475.
PUERTAS_XY = [(-845., -415.), (-774., -715.), (-512., -918.)]
NIVEL = 4.


# ---------------------------------------------------------------- geometría
class Pieza:
    def __init__(self):
        self.v, self.f, self.m, self.uv, self.liso = [], [], [], [], []

    def cara(self, pts, mat, uv=None, liso=False):
        n = len(self.v)
        pts = [Vector(p) for p in pts]
        self.v += [tuple(p) for p in pts]
        self.f.append(tuple(range(n, n + len(pts))))
        self.m.append(mat)
        self.liso.append(liso)
        if uv is None:
            nor = Vector((0, 0, 0))
            for i in range(1, len(pts) - 1):
                nor += (pts[i] - pts[0]).cross(pts[i + 1] - pts[0])
            if nor.length < 1e-9:
                uv = [(p.x, p.y) for p in pts]
            else:
                nor.normalize()
                if abs(nor.z) > .85:
                    uv = [(p.x, p.y) for p in pts]
                else:
                    t = Vector((-nor.y, nor.x, 0)).normalized()
                    uv = [(p.dot(t), p.z) for p in pts]
        self.uv += uv

    def malla(self, pts, caras, mat, uvs=None, liso=True):
        """Caras que comparten vértices, para que se vean redondas"""
        n = len(self.v)
        self.v += [tuple(p) for p in pts]
        for k, c in enumerate(caras):
            self.f.append(tuple(n + i for i in c))
            self.m.append(mat)
            self.liso.append(liso)
            self.uv += uvs[k] if uvs else [(pts[i][0], pts[i][2]) for i in c]

    def tronco(self, a, z0, b, z1, mat, tapa=None, sin=''):
        """De un rectángulo (u0, u1, o0, o1) abajo a otro arriba; o crece hacia afuera (-Y)"""
        A = [(a[0], -a[3], z0), (a[1], -a[3], z0), (a[1], -a[2], z0), (a[0], -a[2], z0)]
        B = [(b[0], -b[3], z1), (b[1], -b[3], z1), (b[1], -b[2], z1), (b[0], -b[2], z1)]
        for k, lado in enumerate('fdai'):
            if lado not in sin:
                j = (k + 1) % 4
                self.cara([A[k], A[j], B[j], B[k]], mat)
        if 't' not in sin:
            self.cara(B, tapa or mat)

    def caja(self, u0, u1, o0, o1, z0, z1, mat, tapa=None, sin='', b=0.):
        if b:
            self.tronco((u0, u1, o0, o1), z0, (u0, u1, o0, o1), z1 - b, mat, sin='t' + sin)
            self.tronco((u0, u1, o0, o1), z1 - b, (u0 + b, u1 - b, o0 + b, o1 - b), z1, mat, tapa, sin)
        else:
            self.tronco((u0, u1, o0, o1), z0, (u0, u1, o0, o1), z1, mat, tapa, sin)

    def torno(self, u, o, perfil, mat, n=40, a0=0., a1=TAU, giro=0., liso=None):
        """Perfil [(radio, z)] girado; con pocos lados sale un prisma"""
        liso = n >= 16 if liso is None else liso
        for (r0, z0), (r1, z1) in zip(perfil, perfil[1:]):
            pts, caras, uvs = [], [], []
            R = max(r0, r1)
            for k in range(n + 1):
                a = a0 + (a1 - a0) * k / n + giro
                c, s = math.sin(a), math.cos(a)
                pts += [(u + r0 * c, -(o + r0 * s), z0), (u + r1 * c, -(o + r1 * s), z1)]
            for k in range(n):
                caras.append((2 * k, 2 * k + 2, 2 * k + 3, 2 * k + 1))
                w0, w1 = (a1 - a0) * R * k / n, (a1 - a0) * R * (k + 1) / n
                d = z0 if abs(z1 - z0) > .3 * abs(r1 - r0) else z0
                h = math.hypot(z1 - z0, r1 - r0)
                uvs.append([(w0, d), (w1, d), (w1, d + h), (w0, d + h)])
            self.malla(pts, caras, mat, uvs, liso)

    def loft(self, anillos, mat, tapa=True):
        """Une anillos de puntos con la misma cantidad"""
        n = len(anillos[0])
        pts = [p for a in anillos for p in a]
        caras = [(i * n + k, i * n + (k + 1) % n, (i + 1) * n + (k + 1) % n, (i + 1) * n + k) for i in range(len(anillos) - 1) for k in range(n)]
        self.malla(pts, caras, mat, None, True)
        if tapa:
            self.cara(anillos[-1], mat)

    def tubo(self, pts, radios, mat, n=16, rec=None):
        anillos = []
        P = [Vector(p) for p in pts]
        for i, p in enumerate(P):
            d = (P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]).normalized()
            x = d.cross(Vector((0, 0, 1)) if abs(d.z) < .9 else Vector((1, 0, 0))).normalized()
            y = d.cross(x)
            anillos.append([tuple(p + (x * math.cos(TAU * k / n) + y * math.sin(TAU * k / n)) * radios[i]) for k in range(n)])
        self.loft(anillos, mat)

    def vano(self, u0, u1, z0, z1, o, uc, w, zi, zs, mat, fondo, hondo, arco='medio', dentro=None, n=14, sill=None):
        """Paño de muro (u0..u1, z0..z1) en el plano o con un hueco en arco: arranca en zi, impostas en zs"""
        h = w / 2
        perfil = []
        for k in range(n + 1):
            t = -1 + 2 * k / n
            if arco == 'medio':
                y = h * math.sqrt(max(0, 1 - t * t))
            elif arco == 'ojiva':
                y = math.sqrt(max(0, (2 * h) ** 2 - (h * abs(t) + h) ** 2))
            elif arco == 'bajo':
                y = h * .35 * (1 - t * t)
            else:
                y = 0
            perfil.append((uc + h * t, zs + y))
        q = lambda u, z, oo=o: (u, -oo, z)
        self.cara([q(u0, z0), q(uc - h, z0), q(uc - h, z1), q(u0, z1)], mat)
        self.cara([q(uc + h, z0), q(u1, z0), q(u1, z1), q(uc + h, z1)], mat)
        if zi > z0:
            self.cara([q(uc - h, z0), q(uc + h, z0), q(uc + h, zi), q(uc - h, zi)], mat)
            self.cara([q(uc - h, zi), q(uc + h, zi), q(uc + h, zi, o - hondo), q(uc - h, zi, o - hondo)], mat)
        for (a, za), (b, zb) in zip(perfil, perfil[1:]):
            self.cara([q(a, za), q(b, zb), q(b, z1), q(a, z1)], mat)
            self.cara([q(a, za), q(b, zb), q(b, zb, o - hondo), q(a, za, o - hondo)], dentro or mat)
            if fondo:
                self.cara([q(a, zi, o - hondo), q(b, zi, o - hondo), q(b, zb, o - hondo), q(a, za, o - hondo)], fondo)
        for s in (-1, 1):
            self.cara([q(uc + s * h, zi), q(uc + s * h, zs), q(uc + s * h, zs, o - hondo), q(uc + s * h, zi, o - hondo)], dentro or mat)

    def rosca(self, uc, w, zs, o, grueso, sale, mat, arco='medio', n=16, zi=None):
        """Arquivolta que resalta alrededor de un arco"""
        def linea(h):
            P = []
            for k in range(n + 1):
                t = -1 + 2 * k / n
                if arco == 'ojiva':
                    H = w / 2
                    R = 2 * H + (h - H)
                    y = math.sqrt(max(0, R * R - (h * abs(t) + H) ** 2))
                else:
                    a = math.pi * (1 - k / n)
                    P.append((uc + h * math.cos(a), zs + h * math.sin(a)))
                    continue
                P.append((uc + h * t, zs + y))
            return P
        A, B = linea(w / 2), linea(w / 2 + grueso)
        if zi is not None:
            A = [(A[0][0], zi)] + A + [(A[-1][0], zi)]
            B = [(B[0][0], zi)] + B + [(B[-1][0], zi)]
        for k in range(len(A) - 1):
            a, b, c, d = A[k], A[k + 1], B[k + 1], B[k]
            self.cara([(p[0], -(o + sale), p[1]) for p in (a, b, c, d)], mat)
            self.cara([(d[0], -o, d[1]), (c[0], -o, c[1]), (c[0], -(o + sale), c[1]), (d[0], -(o + sale), d[1])], mat)
            self.cara([(a[0], -o, a[1]), (b[0], -o, b[1]), (b[0], -(o + sale), b[1]), (a[0], -(o + sale), a[1])], mat)

    def ventanas(self, us, zs, o, w, h, mat='luz', marco=None, sale=.08):
        for u in us:
            for z in zs:
                if marco:
                    self.caja(u - w / 2 - .5, u + w / 2 + .5, o - .5, o + sale + .25, z - .6, z + h + .6, marco)
                    self.cara([(u - w / 2, -(o + sale + .3), z), (u + w / 2, -(o + sale + .3), z), (u + w / 2, -(o + sale + .3), z + h), (u - w / 2, -(o + sale + .3), z + h)], mat)
                else:
                    self.cara([(u - w / 2, -(o + sale), z), (u + w / 2, -(o + sale), z), (u + w / 2, -(o + sale), z + h), (u - w / 2, -(o + sale), z + h)], mat)

    def objeto(self, nombre):
        me = bpy.data.meshes.new(nombre)
        me.from_pydata(self.v, [], self.f)
        mats = sorted(set(self.m))
        for m in mats:
            me.materials.append(material(m))
        idx = {m: i for i, m in enumerate(mats)}
        me.polygons.foreach_set('material_index', np.array([idx[m] for m in self.m], dtype=np.int32))
        me.polygons.foreach_set('use_smooth', np.array(self.liso, dtype=bool))
        capa = me.uv_layers.new(name='UVMap')
        capa.data.foreach_set('uv', np.array(self.uv, dtype=np.float32).ravel())
        me.update()
        return me


def almenas(P, u0, u1, o, z, paso, w, h, grueso, mat, punta=None, pie=1.6):
    P.caja(u0, u1, o - grueso, o, z, z + pie, mat)
    n = max(1, round((u1 - u0) / paso))
    for k in range(n):
        u = u0 + (u1 - u0) * (k + .5) / n
        P.caja(u - w / 2, u + w / 2, o - grueso, o, z + pie, z + h, mat)
        if punta:
            P.tronco((u - w / 2 - .3, u + w / 2 + .3, o - grueso - .3, o + .3), z + h, (u - .1, u + .1, o - grueso / 2 - .1, o - grueso / 2 + .1), z + h + punta, mat)


def almenas_aro(P, u, o, r, z, n, w, h, grueso, mat, a0=0., a1=TAU):
    P.torno(u, o, [(r, z), (r, z + h * .4), (r - grueso, z + h * .4), (r - grueso, z)], mat, 40, a0, a1)
    for k in range(n):
        a = a0 + (a1 - a0) * (k + .5) / n
        c, s = math.sin(a), math.cos(a)
        t = (c, s)
        q = (s, -c)
        pts = [(u + t[0] * rr + q[0] * ww, -(o + t[1] * rr + q[1] * ww)) for rr, ww in ((r, -w / 2), (r, w / 2), (r - grueso, w / 2), (r - grueso, -w / 2))]
        A = [(x, y, z + h * .4) for x, y in pts]
        B = [(x, y, z + h) for x, y in pts]
        for i in range(4):
            j = (i + 1) % 4
            P.cara([A[i], A[j], B[j], B[i]], mat)
        P.cara(B, mat)


def espalda(P, a, b, H, mat, filas=(60, 120, 180, 240), luz=True, o=-15.):
    """Cara de adentro: lisa, con pilastras y ventanas de los corredores"""
    P.cara([(a, -o, -12), (b, -o, -12), (b, -o, H), (a, -o, H)], mat)
    n = max(1, round((b - a) / 20))
    for k in range(n):
        u = a + (b - a) * (k + .5) / n
        P.caja(u - 2, u + 2, o - 3, o, -12, H - 12, mat)
    for z in filas:
        P.caja(a, b, o - 1.4, o, z, z + 2.4, mat)
        if luz:
            for k in range(n * 2):
                u = a + (b - a) * (k + .5) / (n * 2)
                if abs(((u - a) / (b - a) * n) % 1 - .5) > .12:
                    P.cara([(u - .9, -o + .06, z + 7), (u + .9, -o + .06, z + 7), (u + .9, -o + .06, z + 11), (u - .9, -o + .06, z + 11)], 'luz')


def calle(P, a, b, H, o0, o1, mat='piso'):
    """Camino de ronda: se puede recorrer en coche"""
    P.cara([(a, -o0, H), (b, -o0, H), (b, -o1, H), (a, -o1, H)], mat)
    m = (o0 + o1) / 2
    P.cara([(a, -(m - 6), H + .06), (b, -(m - 6), H + .06), (b, -(m + 6), H + .06), (a, -(m + 6), H + .06)], 'asfalto')
    for k in range(max(1, round((b - a) / 8))):
        u = a + 8 * k + 2
        P.cara([(u, -(m - .15), H + .1), (u + 4, -(m - .15), H + .1), (u + 4, -(m + .15), H + .1), (u, -(m + .15), H + .1)], 'raya')


def farol(P, u, o, z, h=7.):
    P.caja(u - .12, u + .12, o - .12, o + .12, z, z + h, 'hierro')
    P.torno(u, o, [(.0, z + h - .2), (.6, z + h + .4), (.0, z + h + 1.2)], 'luz', 8, liso=False)


def paso_puerta(P, w, zs, o1, o0, mat, arco):
    """Túnel que cruza la muralla: solo sus paredes, el arco lo ponen los paños de cada cara"""
    P.cara([(-w / 2, -o1, NIVEL), (w / 2, -o1, NIVEL), (w / 2, -o0, NIVEL), (-w / 2, -o0, NIVEL)], 'asfalto')
    for s in (-1, 1):
        for k in range(4):
            u = s * w / 2
            o = o0 + (o1 - o0) * (k + .5) / 4
            P.caja(min(u, u - s * 1.2), max(u, u - s * 1.2), o - 1, o + 1, NIVEL, zs, mat)


def hojas(P, w, z0, z1, o, mat, herraje):
    """Puertas abiertas de par en par contra el muro del túnel"""
    for s in (-1, 1):
        P.caja(min(s * w / 2, s * (w / 2 - 1.6)), max(s * w / 2, s * (w / 2 - 1.6)), o - w * .46, o, z0, z1, mat)
        for k in range(5):
            z = z0 + (z1 - z0) * (k + .5) / 5
            P.caja(min(s * (w / 2 - 1.6), s * (w / 2 - 2.)), max(s * (w / 2 - 1.6), s * (w / 2 - 2.)), o - w * .45, o - .5, z - .5, z + .5, herraje)


def rastrillo(P, w, z0, z1, o, mat='hierro'):
    n = 11
    for k in range(n):
        u = -w / 2 + w * (k + .5) / n
        P.caja(u - .35, u + .35, o - .35, o + .35, z0, z1, mat)
        P.tronco((u - .35, u + .35, o - .35, o + .35), z0, (u, u, o, o), z0 - 2.4, mat)
    for k in range(4):
        z = z0 + 2 + (z1 - z0) * k / 4
        P.caja(-w / 2, w / 2, o - .3, o + .3, z - .35, z + .35, mat)


def estandarte(P, u, o, z1, w, h, mat, emblema='oro'):
    n = 10
    for k in range(n):
        a, b = z1 - h * k / n, z1 - h * (k + 1) / n
        oa, ob = o + .5 + .5 * math.sin(k * .9 + u), o + .5 + .5 * math.sin((k + 1) * .9 + u)
        P.cara([(u - w / 2, -oa, a), (u + w / 2, -oa, a), (u + w / 2, -ob, b), (u - w / 2, -ob, b)], mat)
    P.cara([(u - w / 2, -ob, b), (u + w / 2, -ob, b), (u, -ob, b - w * .5)], mat)
    zc, oo, r = z1 - h * .38, o + 1.3, w * .3
    P.cara([(u, -oo, zc + r), (u - r * .7, -oo, zc), (u, -oo, zc - r), (u + r * .7, -oo, zc)], emblema)
    P.caja(u - w / 2 - .8, u + w / 2 + .8, o, o + 1.2, z1, z1 + .8, 'hierro')


# ---------------------------------------------------------------- muralla lisa
H = 300.
FUERA, DENTRO = 15., -15.
PUERTA_W, PUERTA_H = 30., 46.
BULTO = 135.


class Lisa:
    nombre, alto, clave = 'Lisa', H, 'lisa'
    piedra, clara, costilla, saliente = 'lisa', 'lisa_clara', 0., False


class Costillas:
    nombre, alto, clave = 'Con costillas', H, 'costillas'
    piedra, clara, costilla, saliente = 'lisa_gris', 'lisa_gris_clara', 40., False


class Salientes:
    nombre, alto, clave = 'Con salientes redondos', H, 'salientes'
    piedra, clara, costilla, saliente = 'lisa', 'lisa_clara', 0., True


DISENOS = [Lisa, Costillas, Salientes]


def corona(P, D, a, b):
    P.caja(a, b, FUERA, FUERA + 1.2, H - 5, H + 1.3, D.clara, sin='di')
    P.caja(a, b, DENTRO - 1.2, DENTRO, H - 5, H + 1.3, D.clara, sin='di')
    calle(P, a, b, H, DENTRO, FUERA, D.clara)


def liso(P, D, a, b):
    """Muro sin puerta de a hasta b"""
    n = max(1, round((b - a) / 20))
    for k in range(n):
        u, v = a + (b - a) * k / n, a + (b - a) * (k + 1) / n
        P.caja(u, v, DENTRO, FUERA, -12, H, D.piedra, sin='tdi')
        corona(P, D, u, v)
    if D.costilla:
        n = max(1, round((b - a) / D.costilla))
        for k in range(n):
            u = a + (b - a) * (k + .5) / n
            P.caja(u - 3.5, u + 3.5, FUERA, FUERA + 2.6, -12, H - 5, D.piedra)
            P.caja(u - 3.5, u + 3.5, DENTRO - 2.6, DENTRO, -12, H - 5, D.piedra)


def puerta(P, D, c):
    """Paño de 80 m con la única abertura: un arco bajo y dos hojas de hierro"""
    W, zs = PUERTA_W, PUERTA_H
    Q = Pieza()
    Q.vano(-40, 40, -12, H, FUERA, 0, W, NIVEL, zs, D.piedra, None, FUERA - DENTRO, 'bajo', D.clara, 20)
    Q.vano(-40, 40, -12, H, DENTRO, 0, W, NIVEL, zs, D.piedra, None, 0, 'bajo', n=20)
    paso_puerta(Q, W, zs, FUERA, DENTRO, D.clara, 'bajo')
    for s in (-1, 1):
        a, b = sorted((s * W / 2, s * (W / 2 + 4)))
        Q.caja(a, b, FUERA, FUERA + 1.4, -12, zs + 8, D.clara)
    Q.caja(-W / 2 - 4, W / 2 + 4, FUERA, FUERA + 1.4, zs + 6, zs + 11, D.clara)
    hojas(Q, W - .2, NIVEL, zs - 1, 6, 'hierro', 'cobre')
    # Medallón liso con un lingote: el único adorno
    Q.cara([(17 * math.sin(TAU * k / 48), -(FUERA + .9), 98 - 17 * math.cos(TAU * k / 48)) for k in range(48)], D.clara)
    Q.cara([(-11, -(FUERA + 1.2), 91), (11, -(FUERA + 1.2), 91), (7, -(FUERA + 1.2), 104), (-7, -(FUERA + 1.2), 104)], 'cobre')
    for u in range(-40, 40, 20):
        corona(Q, D, u, u + 20)
    n = len(P.v)
    P.v += [(x + c, y, z) for x, y, z in Q.v]
    P.f += [tuple(i + n for i in f) for f in Q.f]
    P.m += Q.m
    P.uv += [(u + c, v) for u, v in Q.uv]
    P.liso += Q.liso


def doblar(P, camino):
    """Pasa de (u, -o, z) al contorno. camino(u) da punto y normal hacia afuera"""
    visto = {}
    for i, (u, y, z) in enumerate(P.v):
        if u not in visto:
            visto[u] = camino(u)
        p, m = visto[u]
        P.v[i] = (p.x - m.x * y, p.y - m.y * y, z)


# ---------------------------------------------------------------- materiales
PIEDRAS = {
    # base, junta, tamaño del bloque (largo, alto), variación, chorreado
    'cantera': ('c9976f', '8a6047', 5.2, 2.4, .30, .55), 'cantera_osc': ('9b6f52', '634332', 6.4, 3., .34, .6), 'cantera_clara': ('e0bd97', 'a98467', 5., 2.4, .16, .4),
    'caliza': ('c3c7ca', '868c92', 5.2, 2.4, .20, .5), 'caliza_osc': ('8d949c', '596068', 6., 2.8, .26, .6), 'caliza_clara': ('dfe1e1', 'a4a8ab', 5., 2.4, .12, .4),
    'rosa': ('cf9484', '9a6659', 6., 2.6, .26, .6), 'rosa_clara': ('e8cdb6', 'b0917c', 5.4, 2.6, .12, .45), 'basalto': ('4a4441', '262221', 7., 3.4, .42, .5),
    'marfil': ('ddd3bf', 'b9ae98', 9., 6., .07, .4), 'marfil_osc': ('b5a88f', '8b7f69', 9., 6., .1, .5),
    'arena': ('d6b684', '9d7d52', 4.6, 2.2, .24, .5), 'arena_osc': ('9a7a52', '644b2f', 5.4, 2.6, .3, .6), 'arena_clara': ('ecd8b2', 'b59c74', 4.6, 2.2, .12, .4),
    # La muralla: bloques enormes con la junta apenas marcada
    'lisa': ('c9bda6', 'a89c86', 16., 7.5, .05, .42), 'lisa_clara': ('d8cfbc', 'b8ad98', 16., 7.5, .04, .3),
    'lisa_gris': ('aeb0ad', '8f918e', 16., 7.5, .05, .45), 'lisa_gris_clara': ('c4c6c3', 'a3a5a2', 16., 7.5, .04, .3),
    'm_blanca': ('e9e6de', 'c4c0b6', 16., 7.5, .03, .28), 'm_blanca2': ('f4f2ec', 'cfcbc2', 16., 7.5, .03, .2),
    'm_terracota': ('b5623f', '8a452b', 16., 7.5, .07, .4), 'm_terracota2': ('cf8a63', 'a3623f', 16., 7.5, .05, .3),
    'm_negra': ('3b3d42', '26282c', 16., 7.5, .1, .4), 'm_negra2': ('5a5d64', '3f4247', 16., 7.5, .06, .3),
    'm_verde': ('5f9384', '426c60', 16., 7.5, .07, .45), 'm_verde2': ('8bb8a9', '648f81', 16., 7.5, .05, .3),
    'lisa_gris_osc': ('7d807e', '63665f', 16., 7.5, .07, .55), 'lisa_gris_media': ('9b9d9a', '7f817e', 16., 7.5, .05, .5),
    'piso': ('a89f90', '7c7468', 3., 3., .16, .1),
}
LISOS = {
    # color, rugosidad, metal, emisión
    'negro': ('0c0b0a', .8, 0, 0), 'sombra': ('3a2a20', .9, 0, 0), 'luz': ('ffbe6a', .5, 0, 5.), 'asfalto': ('3b3b3d', .9, 0, 0), 'raya': ('e6d9a8', .7, 0, 0),
    'hierro': ('26272a', .5, .7, 0), 'verdigris': ('5b9c8b', .55, .25, 0), 'cobre': ('b5683c', .34, .9, 0), 'oro': ('d9a441', .28, 1., 0), 'plata': ('c9d0d6', .27, .95, 0),
    'plata_osc': ('7e878f', .35, .9, 0), 'bronce': ('6d5530', .4, .9, 0), 'madera': ('5d3f28', .75, 0, 0), 'teja': ('b0603c', .8, 0, 0), 'talavera': ('2f5f95', .3, 0, 0),
    'tela_roja': ('9e2426', .8, 0, 0), 'tela_azul': ('25406f', .8, 0, 0), 'tela_blanca': ('eae6da', .8, 0, 0), 'vidrio_noche': ('1d3038', .12, .3, 0),
    'cal': ('efe6d5', .85, 0, 0), 'cal2': ('d99a6c', .85, 0, 0), 'cal3': ('8fb2ae', .85, 0, 0), 'cal4': ('e2c069', .85, 0, 0), 'hoja': ('4c6b2c', .8, 0, 0), 'hoja2': ('6b8536', .8, 0, 0),
    'flor': ('c13f7c', .8, 0, 0), 'espuma': ('eef5f6', .9, 0, .1), 'veta': ('ff9a4a', .5, 0, 9.), 'techo': ('6c7680', .55, .3, 0), 'pasto': ('74844a', .95, 0, 0), 'arena_playa': ('d3bf93', .95, 0, 0),
    'peña': ('6f6558', .95, 0, 0), 'blanco': ('ecebe6', .6, 0, 0), 'rojo': ('b3261e', .4, 0, 0), 'azul': ('2d5c9e', .4, 0, 0), 'amarillo': ('e0b02c', .4, 0, 0),
    'presa': ('d8d0c2', .8, 0, 0), 'agua_lago': ('2e6f78', .1, 0, 0), 'gente': ('d8432e', .7, 0, 0), 'papel': ('eef0ee', 1., 0, 0),
}
_mats = {}


def lin(h):
    c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return (*[x / 12.92 if x <= .04045 else ((x + .055) / 1.055) ** 2.4 for x in c], 1.)


def nodo(nt, tipo, **k):
    n = nt.nodes.new(tipo)
    for a, b in k.items():
        setattr(n, a, b)
    return n


BRUMA = [7200.]


def material(nombre):
    if nombre in _mats:
        return _mats[nombre]
    mat = bpy.data.materials.new(nombre)
    _mats[nombre] = mat
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    L = nt.links.new
    sal = nodo(nt, 'ShaderNodeOutputMaterial')
    bs = nodo(nt, 'ShaderNodeBsdfPrincipled')
    geo = nodo(nt, 'ShaderNodeNewGeometry')
    if nombre in PIEDRAS:
        base, junta, bw, bh, var, sucio = PIEDRAS[nombre]
        uv = nodo(nt, 'ShaderNodeUVMap')
        br = nodo(nt, 'ShaderNodeTexBrick')
        br.inputs['Scale'].default_value = 1.
        br.inputs['Brick Width'].default_value = bw
        br.inputs['Row Height'].default_value = bh
        br.inputs['Mortar Size'].default_value = .16 if nombre.startswith(('lisa', 'm_')) else .09
        br.inputs['Mortar Smooth'].default_value = .6
        b = lin(base)
        br.inputs['Color1'].default_value = tuple(x * (1 - var) for x in b[:3]) + (1,)
        br.inputs['Color2'].default_value = tuple(min(1, x * (1 + var * .7)) for x in b[:3]) + (1,)
        br.inputs['Mortar'].default_value = lin(junta)
        L(uv.outputs[0], br.inputs['Vector'])
        # Manchas grandes y chorreado vertical, para que se sienta la escala
        mp = nodo(nt, 'ShaderNodeMapping')
        mp.inputs['Scale'].default_value = (.11, .11, .011)
        L(geo.outputs['Position'], mp.inputs['Vector'])
        nz = nodo(nt, 'ShaderNodeTexNoise')
        nz.inputs['Scale'].default_value = 1.
        nz.inputs['Detail'].default_value = 7.
        nz.inputs['Roughness'].default_value = .62
        L(mp.outputs[0], nz.inputs['Vector'])
        rm = nodo(nt, 'ShaderNodeMapRange')
        rm.inputs['From Min'].default_value, rm.inputs['From Max'].default_value = .42, .72
        rm.inputs['To Max'].default_value = sucio
        L(nz.outputs[0], rm.inputs['Value'])
        mx = nodo(nt, 'ShaderNodeMix', data_type='RGBA', blend_type='MULTIPLY')
        L(rm.outputs[0], mx.inputs[0])
        L(br.outputs['Color'], mx.inputs[6])
        mx.inputs[7].default_value = (.42, .38, .34, 1)
        nz2 = nodo(nt, 'ShaderNodeTexNoise')
        nz2.inputs['Scale'].default_value = .03
        nz2.inputs['Detail'].default_value = 5.
        L(geo.outputs['Position'], nz2.inputs['Vector'])
        rm2 = nodo(nt, 'ShaderNodeMapRange')
        rm2.inputs['From Min'].default_value, rm2.inputs['From Max'].default_value = .35, .7
        rm2.inputs['To Min'].default_value, rm2.inputs['To Max'].default_value = .82, 1.14
        L(nz2.outputs[0], rm2.inputs['Value'])
        mv = nodo(nt, 'ShaderNodeHueSaturation')
        L(rm2.outputs[0], mv.inputs['Value'])
        L(mx.outputs[2], mv.inputs['Color'])
        # Humedad y musgo al pie
        sx = nodo(nt, 'ShaderNodeSeparateXYZ')
        L(geo.outputs['Position'], sx.inputs[0])
        rz = nodo(nt, 'ShaderNodeMapRange')
        rz.inputs['From Min'].default_value, rz.inputs['From Max'].default_value = 34., -1.
        rz.inputs['To Max'].default_value = .55
        L(sx.outputs[2], rz.inputs['Value'])
        mg = nodo(nt, 'ShaderNodeMix', data_type='RGBA')
        L(rz.outputs[0], mg.inputs[0])
        L(mv.outputs[0], mg.inputs[6])
        mg.inputs[7].default_value = lin('4a4a36')
        L(mg.outputs[2], bs.inputs['Base Color'])
        bs.inputs['Roughness'].default_value = .88
        bp = nodo(nt, 'ShaderNodeBump')
        bp.inputs['Strength'].default_value = .5
        bp.inputs['Distance'].default_value = .35
        bp.invert = True
        L(br.outputs['Fac'], bp.inputs['Height'])
        L(bp.outputs[0], bs.inputs['Normal'])
    elif nombre in ('obsidiana', 'obsidiana2'):
        bs.inputs['Base Color'].default_value = lin('1b1d22' if nombre == 'obsidiana' else '2a2d35')
        nz = nodo(nt, 'ShaderNodeTexNoise')
        nz.inputs['Scale'].default_value = .05
        nz.inputs['Detail'].default_value = 9.
        L(geo.outputs['Position'], nz.inputs['Vector'])
        rm = nodo(nt, 'ShaderNodeMapRange')
        rm.inputs['From Min'].default_value, rm.inputs['From Max'].default_value = .35, .7
        rm.inputs['To Min'].default_value, rm.inputs['To Max'].default_value = .16, .46
        L(nz.outputs[0], rm.inputs['Value'])
        L(rm.outputs[0], bs.inputs['Roughness'])
        bp = nodo(nt, 'ShaderNodeBump')
        bp.inputs['Strength'].default_value = .25
        bp.inputs['Distance'].default_value = 1.5
        L(nz.outputs[0], bp.inputs['Height'])
        L(bp.outputs[0], bs.inputs['Normal'])
        bs.inputs['Specular IOR Level'].default_value = .8
    elif nombre == 'vitral':
        vo = nodo(nt, 'ShaderNodeTexVoronoi')
        vo.inputs['Scale'].default_value = .55
        L(geo.outputs['Position'], vo.inputs['Vector'])
        cr = nodo(nt, 'ShaderNodeValToRGB')
        e = cr.color_ramp
        e.interpolation = 'CONSTANT'
        for i, (p, c) in enumerate(((0., '2a5fa8'), (.3, '4b9ad0'), (.55, 'e6a63a'), (.72, 'b8372f'), (.84, '7fc7d6'))):
            el = e.elements[i] if i < 2 else e.elements.new(p)
            el.position, el.color = p, lin(c)
        L(vo.outputs['Color'], cr.inputs[0])
        L(cr.outputs[0], bs.inputs['Base Color'])
        L(cr.outputs[0], bs.inputs['Emission Color'])
        bs.inputs['Emission Strength'].default_value = 1.1
        bs.inputs['Roughness'].default_value = .2
    elif nombre == 'mar':
        bs.inputs['Base Color'].default_value = lin('1c5661')
        bs.inputs['Roughness'].default_value = .09
        nz = nodo(nt, 'ShaderNodeTexNoise')
        nz.inputs['Scale'].default_value = .055
        nz.inputs['Detail'].default_value = 8.
        nz.inputs['Roughness'].default_value = .6
        L(geo.outputs['Position'], nz.inputs['Vector'])
        bp = nodo(nt, 'ShaderNodeBump')
        bp.inputs['Strength'].default_value = .55
        bp.inputs['Distance'].default_value = 4.
        L(nz.outputs[0], bp.inputs['Height'])
        L(bp.outputs[0], bs.inputs['Normal'])
    elif nombre == 'cascada':
        uv = nodo(nt, 'ShaderNodeUVMap')
        mp = nodo(nt, 'ShaderNodeMapping')
        mp.inputs['Scale'].default_value = (1.3, .05, 1)
        L(uv.outputs[0], mp.inputs[0])
        nz = nodo(nt, 'ShaderNodeTexNoise')
        nz.inputs['Detail'].default_value = 6.
        L(mp.outputs[0], nz.inputs['Vector'])
        cr = nodo(nt, 'ShaderNodeValToRGB')
        cr.color_ramp.elements[0].position, cr.color_ramp.elements[0].color = .38, lin('8fc3cc')
        cr.color_ramp.elements[1].position, cr.color_ramp.elements[1].color = .62, lin('fafdfd')
        L(nz.outputs[0], cr.inputs[0])
        L(cr.outputs[0], bs.inputs['Base Color'])
        bs.inputs['Roughness'].default_value = .4
    elif nombre in ('pasto', 'peña'):
        nz = nodo(nt, 'ShaderNodeTexNoise')
        nz.inputs['Scale'].default_value = .04
        nz.inputs['Detail'].default_value = 8.
        L(geo.outputs['Position'], nz.inputs['Vector'])
        cr = nodo(nt, 'ShaderNodeValToRGB')
        a, b = ('5d7038', 'a39a63') if nombre == 'pasto' else ('4c463d', '938775')
        cr.color_ramp.elements[0].position, cr.color_ramp.elements[0].color = .35, lin(a)
        cr.color_ramp.elements[1].position, cr.color_ramp.elements[1].color = .68, lin(b)
        L(nz.outputs[0], cr.inputs[0])
        L(cr.outputs[0], bs.inputs['Base Color'])
        bs.inputs['Roughness'].default_value = .95
    else:
        c, rug, met, emi = LISOS[nombre]
        bs.inputs['Base Color'].default_value = lin(c)
        bs.inputs['Roughness'].default_value = rug
        bs.inputs['Metallic'].default_value = met
        if emi:
            bs.inputs['Emission Color'].default_value = lin(c)
            bs.inputs['Emission Strength'].default_value = emi
    # Aire: lo lejano se aclara
    cam = nodo(nt, 'ShaderNodeCameraData')
    lp = nodo(nt, 'ShaderNodeLightPath')
    ex = nodo(nt, 'ShaderNodeMath', operation='DIVIDE')
    ex.inputs[1].default_value = -BRUMA[0]
    L(cam.outputs['View Distance'], ex.inputs[0])
    ep = nodo(nt, 'ShaderNodeMath', operation='EXPONENT')
    L(ex.outputs[0], ep.inputs[0])
    sb = nodo(nt, 'ShaderNodeMath', operation='SUBTRACT')
    sb.inputs[0].default_value = 1.
    L(ep.outputs[0], sb.inputs[1])
    mu = nodo(nt, 'ShaderNodeMath', operation='MULTIPLY')
    L(sb.outputs[0], mu.inputs[0])
    L(lp.outputs['Is Camera Ray'], mu.inputs[1])
    em = nodo(nt, 'ShaderNodeEmission')
    em.inputs[0].default_value = lin('c3d3df')
    em.inputs[1].default_value = .85
    ms = nodo(nt, 'ShaderNodeMixShader')
    L(mu.outputs[0], ms.inputs[0])
    L(bs.outputs[0], ms.inputs[1])
    L(em.outputs[0], ms.inputs[2])
    L(ms.outputs[0], sal.inputs[0])
    return mat


# ---------------------------------------------------------------- planta
def contorno(s, d=0.):
    """Punto a s metros sobre el eje, y su normal hacia afuera. d mete el contorno hacia adentro"""
    mx, my, r = MX - d, MY - d, max(30., ESQ - d)
    lx, ly = 2 * (mx - r), 2 * (my - r)
    q = math.pi * r / 2
    s %= 2 * (lx + ly) + 4 * q
    # Arranca al sur-poniente y sigue el lado poniente hacia el norte
    for (cx, cy), ini, dire, l, nor in (((-mx, -my + r), None, (0, 1), ly, (-1, 0)), ((-mx + r, my), None, (1, 0), lx, (0, 1)), ((mx, my - r), None, (0, -1), ly, (1, 0)), ((mx - r, -my), None, (-1, 0), lx, (0, -1))):
        if s < l:
            return Vector((cx + dire[0] * s, cy + dire[1] * s)), Vector(nor)
        s -= l
        if s < q:
            fin = Vector((cx + dire[0] * l, cy + dire[1] * l))
            n = Vector(nor)
            c = fin - n * r
            a = -s / r
            m = Vector((n.x * math.cos(a) - n.y * math.sin(a), n.x * math.sin(a) + n.y * math.cos(a)))
            return c + m * r, m
        s -= q
    return Vector((-mx, -my + r)), Vector((-1, 0))


def largo(d=0.):
    mx, my, r = MX - d, MY - d, max(30., ESQ - d)
    return 4 * (mx - r) + 4 * (my - r) + TAU * r


def marco(p, n, z=0., escala=1.):
    """La pieza mira a -Y: se gira para que mire hacia n"""
    a = math.atan2(n.x, -n.y)
    return Matrix.Translation((p.x, p.y, z)) @ Matrix.Rotation(a, 4, 'Z') @ Matrix.Diagonal((escala, 1, 1, 1))


def poner(col, me, mundo, nombre='x'):
    o = bpy.data.objects.new(nombre, me)
    o.matrix_world = mundo
    col.objects.link(o)
    return o


def cercano(x, y):
    T = largo()
    return min((k * T / 6000 for k in range(6000)), key=lambda s: (contorno(s)[0] - Vector((x, y))).length)


def muralla(D):
    col = bpy.data.collections.new(D.clave)
    bpy.context.scene.collection.children.link(col)
    T = largo()
    ss = sorted(cercano(*p) for p in PUERTAS_XY)
    P = Pieza()
    for i, s in enumerate(ss):
        puerta(P, D, s)
        liso(P, D, s + 40, (ss[i + 1] if i + 1 < len(ss) else ss[0] + T) - 40)
    # El contorno corre con el mar a la izquierda; las piezas, a la derecha
    doblar(P, lambda u: contorno(u))
    P.f = [f[::-1] for f in P.f]
    voltea(P)
    poner(col, P.objeto(D.clave), Matrix.Identity(4))
    if D.saliente:
        r = random.Random(9)
        for s in ss:
            c, m = contorno(s)
            a0 = math.atan2(m.y, m.x)
            L = math.pi * BULTO
            P = Pieza()
            puerta(P, D, L / 2)
            liso(P, D, 0, L / 2 - 40)
            liso(P, D, L / 2 + 40, L)

            def arco(u):
                a = a0 - math.pi / 2 + u / BULTO
                n = Vector((math.cos(a), math.sin(a)))
                return c + n * BULTO, n
            doblar(P, arco)
            P.cara([(*(c + Vector((math.cos(a0 + math.pi * (k / 40 - .5)), math.sin(a0 + math.pi * (k / 40 - .5)))) * BULTO), NIVEL - .1) for k in range(41)], 'pasto')
            poner(col, P.objeto('saliente'), Matrix.Identity(4))
            t = Vector((-m.y, m.x))
            for d in (34, 50, 74, 90):
                for lado in (-1, 1):
                    for k in range(8):
                        q = m * d + t * lado * (20 + 13 * k)
                        if q.length < BULTO - 28:
                            poner(col, r.choice(CASAS), marco(c + q, m * (1 if d in (34, 74) else -1), NIVEL), 'casa')
    print('CARAS', D.nombre, sum(len(o.data.polygons) for o in col.objects if o.name != 'casa'), flush=True)
    return (col,)


def voltea(P):
    """Reordena los UV igual que las caras volteadas"""
    i = 0
    for f in P.f:
        P.uv[i:i + len(f)] = P.uv[i:i + len(f)][::-1]
        i += len(f)


CASAS = []


# ---------------------------------------------------------------- ciudad provisional, mar y puentes
def casa(r, w, d, h, muro, techo):
    P = Pieza()
    P.caja(-w / 2, w / 2, -d / 2, d / 2, -2, h, muro)
    a = r.uniform(3, 5)
    e = .5
    P.cara([(-w / 2 - e, -d / 2 - e, h - .2), (w / 2 + e, -d / 2 - e, h - .2), (w / 2 + e, 0, h + a), (-w / 2 - e, 0, h + a)], techo)
    P.cara([(-w / 2 - e, d / 2 + e, h - .2), (w / 2 + e, d / 2 + e, h - .2), (w / 2 + e, 0, h + a), (-w / 2 - e, 0, h + a)], techo)
    for s in (-1, 1):
        P.cara([(s * w / 2, -d / 2, h), (s * w / 2, d / 2, h), (s * w / 2, 0, h + a)], muro)
    P.caja(w * .2, w * .2 + 1.2, -1, .2, h, h + a + 2, muro)
    for z in np.arange(1.2, h - 2, 3.4):
        for u in np.arange(-w / 2 + 1.6, w / 2 - 1, 2.8):
            for s in (-1, 1):
                y = s * (d / 2 + .04)
                P.cara([(u - .55, y, z), (u + .55, y, z), (u + .55, y, z + 1.8), (u - .55, y, z + 1.8)], 'luz' if r.random() < .16 else 'negro')
    return P


def ciudad():
    r = random.Random(22)
    col = bpy.data.collections.new('ciudad')
    bpy.context.scene.collection.children.link(col)
    casas = CASAS
    for k in range(26):
        muro = r.choice(['cal', 'cal', 'cal', 'cal2', 'cal3', 'cal4', 'blanco'])
        techo = r.choice(['teja', 'teja', 'teja', 'techo'])
        casas.append(casa(r, r.uniform(9, 14), r.uniform(9, 13), r.choice([7, 7, 10.5, 10.5, 14, 17.5]), muro, techo).objeto(f'casa{k}'))
    P = Pieza()
    P.torno(0, 0, [(.35, -1), (.25, 5)], 'madera', 5)
    P.torno(0, 0, [(1.6, 3.4), (3.6, 6), (3.2, 9), (1.4, 11.4), (0, 12)], 'hoja', 9, liso=False)
    arbol = P.objeto('arbol')
    # Manzanas en anillos paralelos a la muralla, con plazas y parques
    huecos = [(0, 0, 100), (330, 300, 90), (-330, 330, 80), (360, -330, 75), (-420, -190, 60), (30, -420, 70), (0, 430, 60), (470, 20, 65)]
    d = 62.
    fila = 0
    while d < 780:
        T = largo(d)
        s = r.uniform(0, 10)
        while s < T:
            p, n = contorno(s, d)
            paso = r.uniform(11.5, 14.5)
            s += paso
            calle_radial = (s / T * 2 * round(T / 180)) % 2 < 13 / 90
            if calle_radial or r.random() < .03:
                if r.random() < .5:
                    poner(col, arbol, Matrix.Translation((p.x, p.y, NIVEL)) @ Matrix.Rotation(r.random() * 6, 4, 'Z') @ Matrix.Scale(r.uniform(.6, 1.2), 4))
                continue
            if any((p - Vector(h[:2])).length < h[2] for h in huecos):
                continue
            poner(col, r.choice(casas), marco(p, n if fila % 2 == 0 else -n, NIVEL) @ Matrix.Scale(r.uniform(.92, 1.12) * (1.25 if d > 420 else 1), 4))
        d += 14.5 if fila % 2 == 0 else 24
        fila += 1
    for x, y, R in huecos[1:]:
        for k in range(46):
            a, q = r.random() * TAU, R * math.sqrt(r.random()) * .9
            poner(col, arbol, Matrix.Translation((x + q * math.cos(a), y + q * math.sin(a), NIVEL)) @ Matrix.Scale(r.uniform(.7, 1.4), 4))
    # Catedral al centro, solo como referencia
    P = Pieza()
    P.caja(-24, 24, -46, 46, 0, 38, 'cal')
    P.tronco((-26, 26, -48, 48), 38, (0, 0, -48, 48), 58, 'teja')
    P.torno(0, -14, [(20, 38), (20, 62), (22, 63), (21, 72), (15, 84), (6, 91), (3, 92), (3, 100), (0, 106)], 'talavera', 32)
    for s in (-1, 1):
        P.caja(s * 25 - 8, s * 25 + 8, 40, 56, 0, 74, 'cal')
        P.tronco((s * 25 - 9, s * 25 + 9, 39, 57), 74, (s * 25, s * 25, 48, 48), 104, 'techo')
    P.caja(-90, 90, -90, 90, -1, .2, 'piso')
    poner(col, P.objeto('catedral'), marco(Vector((0, 0)), Vector((-1, -.3)).normalized(), NIVEL))
    print('CASAS', len(col.objects), flush=True)
    return col


def suelo():
    col = bpy.data.collections.new('suelo')
    bpy.context.scene.collection.children.link(col)
    P = Pieza()
    P.cara([(-30000, -30000, -1.6), (30000, -30000, -1.6), (30000, 30000, -1.6), (-30000, 30000, -1.6)], 'mar')
    T = largo()
    n = 240
    borde = [contorno(T * k / n) for k in range(n)]
    P.cara([(*(p - m * 5), NIVEL) for p, m in borde], 'pasto')
    # Peñas al pie de la muralla
    r = random.Random(3)
    aros = [[], [], []]
    for p, m in borde:
        for a, (d, z) in zip(aros, ((10, 3.4), (46, 2.6), (74, -7))):
            a.append((*(p + m * (d + r.uniform(-7, 9) * (d > 20))), z + r.uniform(-1, 1.6)))
    P.malla([q for a in aros for q in a], [(i * n + k, i * n + (k + 1) % n, (i + 1) * n + (k + 1) % n, (i + 1) * n + k) for i in range(2) for k in range(n)], 'peña', liso=False)
    me = P.objeto('mar')
    poner(col, me, Matrix.Identity(4))
    rocas = []
    for k in range(5):
        P = Pieza()
        g = r.random()
        P.torno(0, 0, [(1, -.8), (r.uniform(.8, 1.1), .1), (r.uniform(.45, .8), r.uniform(.5, .8)), (0, r.uniform(.8, 1.1))], 'peña', 7, giro=g, liso=False)
        rocas.append(P.objeto(f'roca{k}'))
    for k in range(700):
        p, m = contorno(T * r.random())
        e = r.uniform(2, 8.5)
        if any((p - Vector(q)).length < 175 for q in PUERTAS_XY):
            continue
        poner(col, r.choice(rocas), Matrix.Translation((*(p + m * r.uniform(46, 78)), -1.4)) @ Matrix.Rotation(r.random() * 6, 4, 'Z') @ Matrix.Diagonal((e, e * r.uniform(.6, 1.2), e * r.uniform(.6, 1.3), 1)))
    # Puentes de piedra con arcos, coches y camiones a escala
    P = Pieza()
    for k in range(5):
        u0, u1 = 24 * k, 24 * (k + 1)
        for o in (9, -9):
            P.vano(u0, u1, -10, NIVEL + 1.4, o, u0 + 12, 17, -10, -5.2, 'cantera_clara', None, 18 if o > 0 else 0, 'medio', n=14)
    P.caja(0, 120, -9, 9, NIVEL - .3, NIVEL, 'cantera_clara', 'asfalto')
    for o in (8.4, -9):
        P.caja(0, 120, o, o + .6, NIVEL, NIVEL + 1.3, 'cantera_clara')
    for k in range(5):
        for s in (-1, 1):
            farol(P, 24 * k + 12, s * 8.1, NIVEL, 7)
    for k in range(14):
        u = 24 * (k % 5) + r.uniform(2, 20)
        s = 1 if k % 2 else -1
        o = s * 3.4
        if k % 5 == 0:
            P.caja(u, u + 12, o - 1.3, o + 1.3, NIVEL + .6, NIVEL + 3.6, r.choice(['blanco', 'amarillo']))
        else:
            c = r.choice(['rojo', 'azul', 'blanco', 'amarillo', 'hierro'])
            P.caja(u, u + 4.4, o - .95, o + .95, NIVEL + .35, NIVEL + 1., c)
            P.caja(u + .9, u + 3.5, o - .8, o + .8, NIVEL + 1., NIVEL + 1.55, 'vidrio_noche')
    puente = P.objeto('puente')
    for x, y in PUERTAS_XY:
        p, m = contorno(cercano(x, y))
        t = Vector((-m.y, m.x))
        for k in range(8 if y > -800 else 4):
            q = p + m * (38 + 120 * k)
            poner(col, puente, Matrix.Translation((q.x, q.y, 0)) @ Matrix.Rotation(math.atan2(m.y, m.x), 4, 'Z'))
    # Veleros de 22 m
    P = Pieza()
    P.tronco((-1.6, 1.6, -7, 6), -.6, (-2.4, 2.4, -8, 9), 1.6, 'madera')
    P.caja(-.15, .15, -.15, .15, 1, 22, 'madera')
    P.cara([(0, .4, 3), (0, 8, 3), (0, .4, 21)], 'tela_blanca')
    P.cara([(0, -.6, 4), (0, -8.4, 2.4), (0, -.4, 19)], 'tela_blanca')
    velero = P.objeto('velero')
    for x, y, a in ((-1055, -555, .5), (-1105, -315, 2.2), (-1000, -245, 1.2), (-1215, -525, 2.6), (-690, -1120, .8), (-1095, -845, 1.7), (-985, -45, 2.9), (-515, -1200, 2.2)):
        poner(col, velero, Matrix.Translation((x, y, -1.4)) @ Matrix.Rotation(a, 4, 'Z'))
    return col


# ---------------------------------------------------------------- cámara y luz
def escena(muestras, ancho, alto):
    sc = bpy.context.scene
    sc.render.engine = 'CYCLES'
    prefs = bpy.context.preferences.addons['cycles'].preferences
    for tipo in ('OPTIX', 'CUDA'):
        try:
            prefs.compute_device_type = tipo
            prefs.get_devices()
            usar = [d for d in prefs.devices if d.type == tipo]
            if usar:
                for d in prefs.devices:
                    d.use = d.type == tipo
                sc.cycles.device = 'GPU'
                break
        except TypeError:
            continue
    print('EQUIPO', sc.cycles.device, prefs.compute_device_type, flush=True)
    sc.cycles.samples = muestras
    sc.cycles.use_denoising = True
    sc.cycles.max_bounces = 5
    sc.cycles.diffuse_bounces = 3
    sc.cycles.sample_clamp_indirect = 6
    sc.render.use_persistent_data = True
    sc.render.resolution_x, sc.render.resolution_y = ancho, alto
    sc.render.image_settings.file_format = 'JPEG'
    sc.render.image_settings.quality = 92
    sc.view_settings.view_transform = 'AgX'
    sc.view_settings.look = 'AgX - Medium High Contrast'
    w = bpy.data.worlds.new('cielo')
    sc.world = w
    w.use_nodes = True
    nt = w.node_tree
    nt.nodes.clear()
    # Degradado propio: igual en todas las imágenes, sin depender de la versión del cielo de Blender
    tc = nodo(nt, 'ShaderNodeTexCoord')
    sx = nodo(nt, 'ShaderNodeSeparateXYZ')
    nt.links.new(tc.outputs['Generated'], sx.inputs[0])
    cr = nodo(nt, 'ShaderNodeValToRGB')
    e = cr.color_ramp
    e.elements[0].position, e.elements[0].color = 0., lin('cfdbe2')
    e.elements[1].position, e.elements[1].color = 1., lin('2f63a3')
    for p, c in ((.05, 'c9d8e3'), (.22, '8db3d6'), (.5, '4f86c0')):
        el = e.elements.new(p)
        el.color = lin(c)
    nt.links.new(sx.outputs[2], cr.inputs[0])
    # Nubes altas
    mp = nodo(nt, 'ShaderNodeMapping')
    mp.inputs['Scale'].default_value = (1.6, 1.6, 6.5)
    nt.links.new(tc.outputs['Generated'], mp.inputs[0])
    nz = nodo(nt, 'ShaderNodeTexNoise')
    nz.inputs['Scale'].default_value = 2.1
    nz.inputs['Detail'].default_value = 9.
    nz.inputs['Roughness'].default_value = .58
    nt.links.new(mp.outputs[0], nz.inputs['Vector'])
    rm = nodo(nt, 'ShaderNodeMapRange')
    rm.inputs['From Min'].default_value, rm.inputs['From Max'].default_value = .52, .74
    rm.inputs['To Max'].default_value = .85
    nt.links.new(nz.outputs[0], rm.inputs['Value'])
    mx = nodo(nt, 'ShaderNodeMix', data_type='RGBA')
    nt.links.new(rm.outputs[0], mx.inputs[0])
    nt.links.new(cr.outputs[0], mx.inputs[6])
    mx.inputs[7].default_value = lin('f6f1ea')
    bg = nodo(nt, 'ShaderNodeBackground')
    bg.inputs[1].default_value = .85
    nt.links.new(mx.outputs[2], bg.inputs[0])
    ow = nodo(nt, 'ShaderNodeOutputWorld')
    nt.links.new(bg.outputs[0], ow.inputs[0])
    sol = bpy.data.lights.new('sol', 'SUN')
    sol.energy = 4.2
    sol.angle = .012
    sol.color = (1., .86, .69)
    o = bpy.data.objects.new('sol', sol)
    sc.collection.objects.link(o)
    d = Vector((.62, .60, -.52)).normalized()  # desde el sur-poniente
    o.rotation_euler = d.to_track_quat('-Z', 'Y').to_euler()
    cam = bpy.data.cameras.new('camara')
    c = bpy.data.objects.new('camara', cam)
    sc.collection.objects.link(c)
    sc.camera = c
    cam.clip_end = 60000
    return sc, c, o


def mirar(c, de, a, mm=35.):
    c.data.type = 'PERSP'
    c.data.lens = mm
    c.location = de
    c.rotation_euler = (Vector(a) - Vector(de)).to_track_quat('-Z', 'Y').to_euler()


def bruma(d):
    BRUMA[0] = d
    for m in _mats.values():
        for n in m.node_tree.nodes:
            if n.type == 'MATH' and n.operation == 'DIVIDE':
                n.inputs[1].default_value = -d


VISTAS = {
    # Desde el estrecho, a la altura de un barco, con la puerta y el puente
    'mar': ((-1425, -785, 26), (-795, -395, 158), 25),
    'aire': ((-1950, -1690, 1090), (-60, -130, 40), 32),
    # Parado sobre un tejado de adentro, con la muralla cerrando el horizonte
    'dentro': ((-345, -105, 60), (-855, -495, 150), 22),
    'puerta': ((-1105, -487, 16), (-845, -411, 122), 22),
}


def comparativa(sc, cam, sol, carpeta, presa_glb):
    """Las seis en fila junto a la presa, vistas de frente y sin perspectiva"""
    for c in sc.collection.children:
        c.hide_render = True
    col = bpy.data.collections.new('fila')
    sc.collection.children.link(col)
    antes = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=presa_glb)
    colores = {'cobre': 'cobre', 'verdigris': 'verdigris', 'vidrio': 'vidrio_noche', 'luz': 'luz', 'metal': 'hierro', 'negro': 'negro', 'basalto': 'basalto', 'cantera': 'rosa_clara', 'piso': 'piso'}
    nuevos = [o for o in bpy.data.objects if o not in antes]
    for o in nuevos:
        for c in list(o.users_collection):
            c.objects.unlink(o)
        if o.type == 'MESH' and o.name.split('.')[0] == 'presa':
            col.objects.link(o)
            for s in o.material_slots:
                s.material = material(colores.get(s.material.name.split('.')[0], 'presa'))
            o.location.x -= 0
            print('PRESA', o.dimensions[:], o.location[:], flush=True)
    x = 350. + 50
    lugares = [(0., 'Presa del Cobre', 261)]
    for D in DISENOS:
        P = Pieza()
        puerta(P, D, 0)
        liso(P, D, -110, -40)
        liso(P, D, 40, 110)
        if D.saliente:
            P.v = [(u, y - math.sqrt(max(0, 112 ** 2 - u * u)) * .9, z) for u, y, z in P.v]
        poner(col, P.objeto(D.clave), Matrix.Translation((x + 110, 0, 0)))
        lugares.append((x + 110, D.nombre, D.alto))
        x += 270
    P = Pieza()
    P.cara([(-9000, -400, -1.6), (9000, -400, -1.6), (9000, 400, -1.6), (-9000, 400, -1.6)], 'mar')
    poner(col, P.objeto('agua'), Matrix.Identity(4))
    x0, x1 = -372., x
    sc.render.resolution_x, sc.render.resolution_y = 3200, 1130
    cam.data.type = 'ORTHO'
    cam.data.ortho_scale = x1 - x0
    alto = (x1 - x0) * 1130 / 3200
    cam.location = ((x0 + x1) / 2, -3000, alto / 2 - 48)
    cam.rotation_euler = (math.pi / 2, 0, 0)
    sol.rotation_euler = Vector((.62, .66, -.55)).normalized().to_track_quat('-Z', 'Y').to_euler()
    bruma(1e9)
    sc.render.filepath = os.path.join(carpeta, 'comparativa.jpg')
    bpy.ops.render.render(write_still=True)
    import json
    json.dump({'x0': x0, 'x1': x1, 'z0': alto / 2 - 48 - alto / 2, 'lugares': lugares}, open(os.path.join(carpeta, 'comparativa.json'), 'w'))


def pie(z):
    """A: el pie ancho se va parando hasta quedar recto"""
    return FUERA + 62 * max(0., 1 - max(z, 0.) / 235) ** 2.3


def ola(z):
    """B: recta abajo, arriba se echa hacia afuera"""
    return FUERA + 40 * max(0., (z - 90) / (H - 90)) ** 2.2


def piel(P, D, perfil, u0, u1, z0, z1):
    """Cara de afuera siguiendo el perfil, con los bloques medidos sobre la curva"""
    n = max(1, math.ceil((z1 - z0) / 6))
    zs = [z0 + (z1 - z0) * k / n for k in range(n + 1)]
    pts = [q for z in zs for q in ((u0, -perfil(z), z), (u1, -perfil(z), z))]
    v, uvs = z0, []
    for a, b in zip(zs, zs[1:]):
        w = v + math.hypot(b - a, perfil(b) - perfil(a))
        uvs.append([(u0, v), (u1, v), (u1, w), (u0, w)])
        v = w
    P.malla(pts, [(2 * k, 2 * k + 1, 2 * k + 3, 2 * k + 2) for k in range(n)], D.piedra, uvs)


def tramo_curvo(D, perfil, L=100.):
    P = Pieza()
    W, zs = PUERTA_W, PUERTA_H
    alto = zs + 16
    frente = max(perfil(NIVEL), perfil(0)) + 3
    for a, b in ((-L, -W / 2), (W / 2, L)):
        piel(P, D, perfil, a, b, -12, H)
    piel(P, D, perfil, -W / 2, W / 2, alto - 4, H)
    # Portal recto que atraviesa la curva
    M = W / 2 + 7
    P.vano(-M, M, -12, alto, frente, 0, W, NIVEL, zs, D.clara, None, frente - DENTRO, 'bajo', D.clara, 20)
    for k in (-1, 1):
        P.cara([(k * M, -FUERA, -12), (k * M, -frente, -12), (k * M, -frente, alto), (k * M, -FUERA, alto)], D.clara)
    P.cara([(-M, -frente, alto), (M, -frente, alto), (M, -FUERA, alto), (-M, -FUERA, alto)], D.clara)
    P.vano(-L, L, -12, H, DENTRO, 0, W, NIVEL, zs, D.piedra, None, 0, 'bajo', n=20)
    P.cara([(-W / 2, -frente, NIVEL + .06), (W / 2, -frente, NIVEL + .06), (W / 2, -DENTRO, NIVEL + .06), (-W / 2, -DENTRO, NIVEL + .06)], 'asfalto')
    hojas(P, W - .2, NIVEL, zs - 1, frente - 6, 'hierro', 'cobre')
    # Los dos cortes, para que se vea el perfil
    zz = [-12 + (H + 12) * k / 60 for k in range(61)]
    for k in (-1, 1):
        for a, b in zip(zz, zz[1:]):
            P.cara([(k * L, -DENTRO, a), (k * L, -perfil(a), a), (k * L, -perfil(b), b), (k * L, -DENTRO, b)], D.clara)
    o = perfil(H)
    P.caja(-L, L, o - 1, o + 1.2, H - 5, H + 1.3, D.clara)
    P.caja(-L, L, DENTRO - 1.2, DENTRO, H - 5, H + 1.3, D.clara)
    calle(P, -L, L, H, DENTRO, o, D.clara)
    return P, frente


def pedazo(sc, cam, D, carpeta):
    """Dos tramos cortados como maqueta, con casas y camiones para la escala: A a la izquierda, B a la derecha"""
    col = bpy.data.collections.new('pedazo')
    sc.collection.children.link(col)
    r = random.Random(4)
    casas = [casa(r, r.uniform(9, 14), r.uniform(9, 13), r.choice([7, 7, 10.5]), r.choice(['cal', 'cal2', 'blanco']), 'teja').objeto(f'c{k}') for k in range(10)]
    P = Pieza()
    P.caja(-4000, 4000, -4000, 4000, -14, NIVEL - .1, 'pasto')
    for x, perfil in ((-165, pie), (165, ola)):
        Q, frente = tramo_curvo(D, perfil)
        poner(col, Q.objeto('tramo'), Matrix.Translation((x, 0, 0)))
        P.caja(x - 9, x + 9, -400, 400, NIVEL - .1, NIVEL + .05, 'asfalto')
        for o, lado, c in ((24, 1, 'rojo'), (62, -1, 'blanco'), (105, 1, 'azul'), (150, -1, 'amarillo')):
            u = x + lado * 4
            P.caja(u - 1.3, u + 1.3, frente + o, frente + o + 11, NIVEL + .6, NIVEL + 3.7, c)
        for o in (22, 48, 74):
            for lado in (-1, 1):
                for k in range(5):
                    if r.random() < .85:
                        poner(col, r.choice(casas), Matrix.Translation((x + lado * (22 + 14.5 * k), -(frente + o), NIVEL)))
    poner(col, P.objeto('suelo'), Matrix.Identity(4))
    bruma(9000.)
    mirar(cam, (-560, -560, 95), (-10, 0, 132), 27)
    sc.render.filepath = os.path.join(carpeta, 'pedazo_curvo.jpg')
    bpy.ops.render.render(write_still=True)


COLORES = [('lisa', 'lisa_clara'), ('m_blanca', 'm_blanca2'), ('lisa_gris', 'lisa_gris_clara'),
           ('m_terracota', 'm_terracota2'), ('m_verde', 'm_verde2'), ('m_negra', 'm_negra2')]


def colores(sc, cam, carpeta):
    """El perfil A en seis colores, en fila"""
    from types import SimpleNamespace
    col = bpy.data.collections.new('colores')
    sc.collection.children.link(col)
    P = Pieza()
    P.caja(-6000, 6000, -6000, 6000, -14, NIVEL - .1, 'pasto')
    for k, (piedra, clara) in enumerate(COLORES):
        x = 215 * (k - 2.5)
        Q, frente = tramo_curvo(SimpleNamespace(piedra=piedra, clara=clara), pie, 75.)
        poner(col, Q.objeto(piedra), Matrix.Translation((x, 0, 0)))
        P.caja(x - 9, x + 9, -400, 500, NIVEL - .1, NIVEL + .05, 'asfalto')
        for o, c in ((30, 'rojo'), (80, 'blanco')):
            P.caja(x + 2.7, x + 5.3, frente + o, frente + o + 11, NIVEL + .6, NIVEL + 3.7, c)
    poner(col, P.objeto('suelo'), Matrix.Identity(4))
    bruma(20000.)
    sc.render.resolution_x, sc.render.resolution_y = 1600, 620
    mirar(cam, (-260, -1500, 190), (-20, 0, 122), 36)
    sc.render.filepath = os.path.join(carpeta, 'colores.jpg')
    bpy.ops.render.render(write_still=True)


def vestido(sc, cam, carpeta):
    """El pedazo gris con detalle que no rompe lo liso: costillas, piedra repuesta, musgo, elevador y cañones"""
    from types import SimpleNamespace as NS
    col = bpy.data.collections.new('vestido')
    sc.collection.children.link(col)
    r = random.Random(12)
    L = 200.
    D = NS(piedra='lisa_gris', clara='lisa_gris_clara')
    P, frente = tramo_curvo(D, pie, L)
    mas = lambda e: (lambda z: pie(z) + e)

    def parche(mat, e, u0, u1, z0, z1):
        piel(P, NS(piedra=mat), mas(e), u0, u1, z0, z1)
    libre = lambda u, z, w=0: abs(u) > 24 + w or z > 68
    # Zócalo oscuro y costillas anchas cada 80 m
    for a, b in ((-L, -22), (22, L)):
        parche('lisa_gris_media', 1.4, a, b, -12, 22)
        P.cara([(a, -pie(22), 22), (b, -pie(22), 22), (b, -pie(22) - 1.4, 22), (a, -pie(22) - 1.4, 22)][::-1], D.clara)
    for u in (-160, -80, 80, 160):
        for lado in (-1, 1):
            zz = [-12 + 6 * k for k in range(52)]
            for a, b in zip(zz, zz[1:]):
                P.cara([(u + lado * 5, -pie(a), a), (u + lado * 5, -pie(a) - 4, a), (u + lado * 5, -pie(b) - 4, b), (u + lado * 5, -pie(b), b)][::lado], D.piedra)
        parche('lisa_gris_clara', 4, u - 5, u + 5, -12, 294)
        P.caja(u - 5, u + 5, 14, 22, 294, 306, D.clara)
    # Dos cornisas delgadas; bajo la de arriba corre un pasillo con luz
    for z in (112.5, 217.5):
        P.caja(-L, L, pie(z) - 2, pie(z) + 2.2, z, z + 2.6, D.clara)
    for k in range(50):
        u = -L + 4 + 8 * k
        if min(abs(u - q) for q in (-160, -80, 80, 160)) > 7:
            P.cara([(u - .7, -pie(206) - .3, 206), (u + .7, -pie(206) - .3, 206), (u + .7, -pie(211) - .3, 211), (u - .7, -pie(211) - .3, 211)], 'luz')
    # Piedra repuesta en otras épocas, a la medida de los bloques
    puestos = []
    for k in range(70):
        u, z = 8 * r.randint(-24, 23), 7.5 * r.randint(3, 36)
        w, h = r.choice([8, 16, 16, 24]), 7.5 * r.choice([1, 1, 2])
        if libre(u, z, 26) and u + w < L and not any(u < b[1] and b[0] < u + w and z < b[3] and b[2] < z + h for b in puestos):
            puestos.append((u, u + w, z, z + h))
            parche(r.choice(['lisa_gris_media', 'lisa_gris_clara', 'lisa_gris_clara', 'lisa_gris_osc']), .25, u, u + w, z, z + h)
    # Desagües con su mancha
    for u in (-184, -136, -104, -56, 52, 104, 136, 184):
        z = r.choice([112, 217])
        P.caja(u - 1, u + 1, pie(z), pie(z) + 3.4, z - 4, z - 2.4, 'hierro')
        largo_m = r.uniform(26, 60)
        parche('lisa_gris_osc', .4, u - .9, u + .9, z - 5 - largo_m, z - 5)
    # Musgo y enredadera que suben del pie y cuelgan de la cornisa baja
    for k in range(26):
        u0, tope = r.uniform(-L + 6, L - 6), r.uniform(12, 62)
        colgado = k % 4 == 0
        for j in range(150):
            t = r.random() ** 1.7
            u = u0 + r.gauss(0, 7) * (1.1 - t)
            z = 112 - t * tope * .6 if colgado else 3 + t * tope
            if not libre(u, z, 4) or abs(u) > L - 2:
                continue
            e = r.uniform(.8, 2.6) * (1.2 - .6 * t)
            o = pie(z) + 1.6 + (4 if min(abs(u - q) for q in (-160, -80, 80, 160)) < 5 else 0)
            c = [(u + e * math.cos(a) * r.uniform(.6, 1.2), -(o + r.uniform(0, .8)), z + e * math.sin(a) * r.uniform(.6, 1.2)) for a in (0, 1.05, 2.1, 3.14, 4.19, 5.24)]
            P.cara(c, r.choice(['hoja', 'hoja', 'hoja2']))
    # Elevador por fuera, sobre rieles
    for u in (113, 127):
        piel(P, NS(piedra='hierro'), mas(2.2), u - .5, u + .5, 4, H)
    for z in range(10, 298, 12):
        P.caja(113, 127, pie(z), pie(z) + 1.6, z, z + .7, 'hierro')
    z = 152
    P.caja(111.5, 128.5, pie(z) + 1, pie(z) + 12, z - 1, z, 'hierro')
    P.caja(112.5, 127.5, pie(z) + 2, pie(z) + 11, z, z + 7, 'cobre')
    P.caja(113.5, 126.5, pie(z) + 10.6, pie(z) + 11.2, z + 1.5, z + 5.5, 'luz')
    P.caja(108, 132, 0, 24, H, H + 12, 'hierro')
    # Estandartes a los lados de la puerta, pegados a la curva
    for lado in (-1, 1):
        u = lado * 37
        parche('tela_azul', 1.6, u - 7, u + 7, 74, 168)
        parche('blanco', 2., u - 5.4, u - 4.6, 78, 164)
        parche('blanco', 2., u + 4.6, u + 5.4, 78, 164)
        parche('cobre', 2.2, u - 2.6, u + 2.6, 128, 140)
        P.caja(u - 8.4, u + 8.4, pie(168) + .4, pie(168) + 3, 168, 169.6, 'hierro')
    # Medallón
    P.cara([(13 * math.sin(TAU * k / 40), -(pie(94 - 13 * math.cos(TAU * k / 40)) + 1.2), 94 - 13 * math.cos(TAU * k / 40)) for k in range(40)], D.clara)
    P.cara([(x, -(pie(z) + 1.9), z) for x, z in ((-8.5, 88.5), (8.5, 88.5), (5.4, 99), (-5.4, 99))], 'cobre')
    # Arriba: cañones, faroles, gente y una grúa
    for k in range(17):
        u = -L + 12 + 23.5 * k
        if abs(u - 120) < 16:
            continue
        P.caja(u - 1.6, u + 1.6, 9, 14, H, H + 2, 'hierro')
        P.tubo([(u, -9, H + 2.4), (u, -21, H + 3.6)], [1., .7], 'hierro', 8)
        farol(P, u + 11, -12, H, 8)
    P.caja(-121.5, -118.5, 4, 7, H, H + 34, 'hierro')
    P.caja(-121, -119, -10, 46, H + 30, H + 32, 'hierro')
    P.caja(-120.1, -119.9, 43, 43.2, H - 60, H + 30, 'hierro')
    P.caja(-124, -116, 40, 46, H - 66, H - 60, 'madera')
    poner(col, P.objeto('muro'), Matrix.Identity(4))
    # Pueblito, camino y árboles al pie
    Q = Pieza()
    Q.caja(-6000, 6000, -6000, 6000, -14, NIVEL - .1, 'pasto')
    Q.caja(-9, 9, -400, 700, NIVEL - .1, NIVEL + .05, 'asfalto')
    for o, lado, c in ((22, 1, 'rojo'), (58, -1, 'blanco'), (96, 1, 'azul'), (140, -1, 'amarillo'), (190, 1, 'blanco')):
        Q.caja(lado * 4 - 1.3, lado * 4 + 1.3, frente + o, frente + o + 11, NIVEL + .6, NIVEL + 3.7, c)
    poner(col, Q.objeto('suelo'), Matrix.Identity(4))
    casas = [casa(r, r.uniform(9, 14), r.uniform(9, 13), r.choice([7, 7, 10.5, 14]), r.choice(['cal', 'cal2', 'cal4', 'blanco']), r.choice(['teja', 'teja', 'techo'])).objeto(f'c{k}') for k in range(12)]
    A = Pieza()
    A.torno(0, 0, [(.35, -1), (.25, 5)], 'madera', 5)
    A.torno(0, 0, [(1.6, 3.4), (3.6, 6), (3.2, 9), (1.4, 11.4), (0, 12)], 'hoja', 9, liso=False)
    arbol = A.objeto('arbol')
    for o in (24, 52, 80, 108):
        for lado in (-1, 1):
            for k in range(12):
                x = lado * (21 + 14.5 * k)
                q = Matrix.Translation((x, -(frente + o + r.uniform(-2, 2)), NIVEL))
                if r.random() < .8:
                    poner(col, r.choice(casas), q)
                else:
                    poner(col, arbol, q @ Matrix.Scale(r.uniform(.8, 1.3), 4))
    bruma(14000.)
    mirar(cam, (-250, -400, 48), (-8, 0, 137), 21)
    sc.render.filepath = os.path.join(carpeta, 'vestido.jpg')
    bpy.ops.render.render(write_still=True)


def sobrio(sc, cam, carpeta):
    """El muro gris con lo justo: costillas, una cornisa y pocos bloques de otro tono. Izquierda, por fuera; derecha, por dentro"""
    from types import SimpleNamespace as NS
    col = bpy.data.collections.new('sobrio')
    sc.collection.children.link(col)
    r = random.Random(7)
    L = 120.
    D = NS(piedra='lisa_gris', clara='lisa_gris_clara')
    P, frente = tramo_curvo(D, pie, L)
    adentro = lambda z: DENTRO

    def panel(mat, perfil, u0, u1, z0, z1, e):
        """Por fuera sigue la curva; por dentro va plano"""
        if perfil is pie:
            piel(P, NS(piedra=mat), lambda z: pie(z) + e, u0, u1, z0, z1)
        else:
            P.cara([(u1, -DENTRO + e, z0), (u0, -DENTRO + e, z0), (u0, -DENTRO + e, z1), (u1, -DENTRO + e, z1)], mat)
    for u in (-90, -45, 45, 90):
        # Costillas: por fuera siguen la curva, por dentro son pilastras
        zz = [-12 + 6 * k for k in range(52)]
        for lado in (-1, 1):
            for a, b in zip(zz, zz[1:]):
                P.cara([(u + lado * 4, -pie(a), a), (u + lado * 4, -pie(a) - 3.4, a), (u + lado * 4, -pie(b) - 3.4, b), (u + lado * 4, -pie(b), b)][::lado], D.piedra)
        panel('lisa_gris_clara', pie, u - 4, u + 4, -12, 294, 3.4)
        P.caja(u - 4, u + 4, DENTRO - 3.4, DENTRO, -12, 294, D.clara)
    # Una sola cornisa por cara
    P.caja(-L, L, pie(217.5) - 2, pie(217.5) + 1.8, 217.5, 220, D.clara)
    P.caja(-L, L, DENTRO - 1.8, DENTRO, 217.5, 220, D.clara)
    # Pocos bloques de otro tono, a la medida de la junta
    for perfil in (pie, adentro):
        puestos = []
        while len(puestos) < 13:
            u, z, w = 16 * r.randint(-7, 6), 7.5 * r.randint(5, 37), r.choice([16, 16, 32])
            if abs(u + w / 2) < 34 and z < 130 or u + w > L or any(u < b + 1 and a - 1 < u + w and abs(z - c) < 8 for a, b, c in puestos):
                continue
            puestos.append((u, u + w, z))
            panel(r.choice(['lisa_gris_media', 'lisa_gris_clara']), perfil, u, u + w, z, z + 7.5, .25)
    # Por fuera, el medallón. Por dentro, una fila de ventanas y el elevador
    P.cara([(13 * math.sin(TAU * k / 40), -(pie(94 - 13 * math.cos(TAU * k / 40)) + 1.2), 94 - 13 * math.cos(TAU * k / 40)) for k in range(40)], D.clara)
    P.cara([(x, -(pie(z) + 1.9), z) for x, z in ((-8.5, 88.5), (8.5, 88.5), (5.4, 99), (-5.4, 99))], 'cobre')
    for k in range(-12, 12):
        u = 9.4 * (k + .5)
        if min(abs(u - q) for q in (-90, -45, 45, 90)) > 6:
            P.cara([(u + .8, -DENTRO + .3, 205), (u - .8, -DENTRO + .3, 205), (u - .8, -DENTRO + .3, 211), (u + .8, -DENTRO + .3, 211)], 'luz')
    for u in (61, 74):
        P.caja(u - .5, u + .5, DENTRO - 1.6, DENTRO, NIVEL, H, 'hierro')
    P.caja(60, 75, DENTRO - 9, DENTRO - 1, 128, 135, 'cobre')
    P.caja(61.5, 73.5, DENTRO - 9.3, DENTRO - 9, 129.5, 133.5, 'luz')
    for s in (-1, 1):
        a, b = sorted((s * PUERTA_W / 2, s * (PUERTA_W / 2 + 5)))
        P.caja(a, b, DENTRO - 1.8, DENTRO, -12, PUERTA_H + 10, D.clara)
    P.caja(-PUERTA_W / 2 - 5, PUERTA_W / 2 + 5, DENTRO - 1.8, DENTRO, PUERTA_H + 7, PUERTA_H + 12, D.clara)
    for k in range(6):
        farol(P, -100 + 40 * k, 12, H, 7)
    me = P.objeto('muro')
    X = 175
    poner(col, me, Matrix.Translation((-X, 0, 0)))
    poner(col, me, Matrix.Translation((X, 0, 0)) @ Matrix.Rotation(math.pi, 4, 'Z'))
    Q = Pieza()
    Q.caja(-6000, 6000, -6000, 6000, -14, NIVEL - .1, 'pasto')
    casas = [casa(r, r.uniform(9, 14), r.uniform(9, 13), r.choice([7, 7, 10.5, 14]), r.choice(['cal', 'cal2', 'cal4', 'blanco']), r.choice(['teja', 'teja', 'techo'])).objeto(f'c{k}') for k in range(12)]
    for x, o0, filas in ((-X, frente, (40, 66)), (X, 15, (30, 56, 82, 108))):
        Q.caja(x - 9, x + 9, -400, 700, NIVEL - .1, NIVEL + .05, 'asfalto')
        for o, lado, c in ((26, 1, 'rojo'), (70, -1, 'blanco'), (118, 1, 'azul')):
            Q.caja(x + lado * 4 - 1.3, x + lado * 4 + 1.3, o0 + o, o0 + o + 11, NIVEL + .6, NIVEL + 3.7, c)
        for o in filas:
            for lado in (-1, 1):
                for k in range(7):
                    if r.random() < .85:
                        poner(col, r.choice(casas), Matrix.Translation((x + lado * (21 + 14.5 * k), -(o0 + o), NIVEL)))
    poner(col, Q.objeto('suelo'), Matrix.Identity(4))
    bruma(14000.)
    sc.render.resolution_x, sc.render.resolution_y = 1440, 760
    mirar(cam, (-210, -640, 92), (4, 0, 134), 25)
    sc.render.filepath = os.path.join(carpeta, 'sobrio.jpg')
    bpy.ops.render.render(write_still=True)


def main():
    args = sys.argv[sys.argv.index('--') + 1:]
    carpeta = os.path.abspath(args[0])
    op = dict(a[2:].split('=', 1) for a in args[1:] if '=' in a)
    os.makedirs(carpeta, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.preferences.addon_enable(module='cycles')
    ancho = int(op.get('ancho', 1920))
    sc, cam, sol = escena(int(op.get('muestras', 96)), ancho, ancho * 9 // 16)
    solo = [int(k) for k in op.get('solo', '1,2,3').split(',') if k]
    vistas = [v for v in op.get('vistas', 'mar,aire').split(',') if v]
    if op.get('pedazo') == 'sobrio':
        sobrio(sc, cam, carpeta)
        return
    if op.get('pedazo') == 'vestido':
        vestido(sc, cam, carpeta)
        return
    if op.get('pedazo') == 'colores':
        colores(sc, cam, carpeta)
        return
    if 'pedazo' in op:
        pedazo(sc, cam, DISENOS[int(op['pedazo']) - 1], carpeta)
        return
    if vistas and solo:
        suelo()
        ciudad()
    for k in solo:
        D = DISENOS[k - 1]
        col = muralla(D)[0]
        for v in vistas:
            de, a, mm = VISTAS[v]
            mirar(cam, de, a, mm)
            # De lejos, la misma bruma lavaba los colores
            bruma(30000. if v == 'aire' else 7200.)
            sc.render.filepath = os.path.join(carpeta, f'{k}_{D.clave}_{v}.jpg')
            bpy.ops.render.render(write_still=True)
            print('IMAGEN', sc.render.filepath, flush=True)
        for o in list(col.objects):
            bpy.data.objects.remove(o)
        bpy.data.collections.remove(col)
    if 'presa' in op:
        comparativa(sc, cam, sol, carpeta, op['presa'])


if __name__ == '__main__':
    main()
