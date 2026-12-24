"""Pueblos de los Campos: cuatro pueblos y las granjas que hay entre ellos.

El Roble Viejo (r_) es de madera, Peña Gris (g_) de piedra y pizarra, Calicanto (c_) de cal y tierra, Vuelta del
Viento (v_) de colores y lámina. Las granjas llevan f_, y lo que no es casa (carretas, siembras, animales) o_.
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kit
from kit import ds, ec

TAU = math.tau
R = random.Random
C = kit.Catalogo('pueblos')
M = kit.material
PZ = lambda: kit.Pieza()

# ---------------------------------------------------------------- materiales
M('p_piedra', '9a9284', 'piedra', metros=(2.2, 2.2))
M('p_cimiento', '8b8376', 'piedra', metros=(2.6, 2.6))
M('p_losa', 'a39c8e', 'losa')
M('p_madera', '6b4c33', 'madera', .85)
M('p_madera_o', '3c2b20', 'madera', .85)
M('p_madera_v', '8a7d6c', 'madera', .9)
M('p_madera_c', 'a67c4e', 'madera', .85)
M('p_blanco', 'eeeae0', 'liso', .6)
M('p_crema', 'dccfb0', 'liso', .6)
M('p_verde', '35523f', 'liso', .6)
M('p_rojo', '8c3429', 'liso', .6)
M('p_azul', '34567a', 'liso', .6)
M('p_ocre', 'c08a35', 'liso', .6)
M('p_turq', '3b8d8a', 'liso', .55)
M('p_negro', '262523', 'liso', .6)
M('p_paja', 'c9a553', 'rayado', .95, metros=(.5, 1.))
M('p_paja_o', 'a5843f', 'rayado', .95, metros=(.5, 1.))
M('p_tierra', '7a5b40', 'cal', .97)
M('p_barro', 'a35c38', 'liso', .85)
M('p_hoja', '6d8f3c', 'hojas', .85, clase=kit.HOJA)
M('p_hoja_c', '9db756', 'hojas', .85, clase=kit.HOJA)
M('p_hoja_o', '4c6d32', 'hojas', .85, clase=kit.HOJA)
M('p_roble', '6c8c3a', 'hojas', .85, clase=kit.HOJA)
M('p_roble_o', '557434', 'hojas', .85, clase=kit.HOJA)
M('p_trigo', 'cfa94c', 'hojas', .9, clase=kit.HOJA)
M('p_trigo_c', 'e3c46c', 'hojas', .9, clase=kit.HOJA)
M('p_col', '86a872', 'hojas', .85, clase=kit.HOJA)
M('p_corteza', '5a4836', 'madera', .95, metros=(2., 3.))
for k, c in enumerate(['e2dccd', '3f3a34', '8a6a4b', 'c9b79a']):
    M(f'p_pelo{k}', c, 'liso', .95)
M('p_lana', 'e6dfcd', 'hojas', .95, metros=(.8, .8))
for k, c in enumerate(['d8452f', 'e2b63c', '3c8f56', '356aa3', 'e7e0cf', 'd7709a']):
    M(f'p_tela{k}', c, 'liso', .95, clase=kit.TELA)
M('p_vidrio_i', 'b9cbc4', 'liso', .15, .1, clase=kit.VIDRIO)
# 1. madera: tabla parada, tronco y pintura
for k, c in enumerate(['b37c4a', '94643f', 'c49658', 'a89e8b', '6f8b63', 'a8442f', '6f8996', 'd4b77e']):
    M(f'r_tabla{k}', c, 'rayado', .85, clase=kit.MURO, metros=(1.9, 3.6))
for k, c in enumerate(['ad7c4c', '966a44', '87745d']):
    M(f'r_tronco{k}', c, 'madera', .85, metros=(2.4, 1.2))
for k, c in enumerate(['e9e0cb', 'd9c9a4', 'cfd4c4']):
    M(f'r_cal{k}', c, 'cal', .9, clase=kit.MURO)
for k, c in enumerate(['7e6551', '92573f', '69765c', '9d886c', '62666f']):
    M(f'r_teja{k}', c, 'teja', .9, metros=(2.6, 2.2))
# 2. piedra gris y pizarra
for k, c in enumerate(['9a9b98', '868b8f', 'acaeac', '78797b', 'b1aca0', '8f8a7d']):
    M(f'g_muro{k}', c, 'piedra', .92, clase=kit.MURO, metros=(2.1 + .2 * (k % 3), 2.1))
M('g_cal', 'd8d5cb', 'cal', .92, clase=kit.MURO)
M('g_sillar', 'c3beb1', 'sillar', .9, metros=(3., 2.2))
M('g_jamba', 'c9c5ba', 'cal', .85)
for k, c in enumerate(['3d434b', '4a4c4e', '3b4744', '55504b']):
    M(f'g_teja{k}', c, 'teja', .6, metros=(2.2, 1.9))
M('g_musgo', '5f6f45', 'hojas', .95)
# 3. cal y tierra
for k, c in enumerate(['f1ebdc', 'e6d3b0', 'd8a873', 'c98a5e', 'e9c7a4', 'dfb95e', 'f3e9d2', 'b9795a']):
    M(f'c_muro{k}', c, 'cal', .95, clase=kit.MURO)
M('c_barro', 'b98a62', 'cal', .97, clase=kit.MURO)
for k, c in enumerate(['b4633f', 'a4573a', 'c07a50']):
    M(f'c_teja{k}', c, 'teja', .9, metros=(3., 3.))
M('c_azul', '2d6f9c', 'liso', .55)
M('c_verde', '4d7a55', 'liso', .55)
M('c_granate', '7e2f2b', 'liso', .55)
M('c_piedra', 'cdb994', 'piedra', .95, metros=(2.4, 2.4))
M('c_mosaico', '2f7f86', 'adoquin', .3, metros=(.9, .9))
# 4. colores
for k, c in enumerate(['e0663f', '2f8fa3', 'e8b13a', 'c94c74', '6fa553', '7a62a8', 'ee8f7a', '3f73b8', 'f0d98a', '9ec9c2', 'b5402f', 'eef0e6']):
    M(f'v_muro{k}', c, 'cal', .85, clase=kit.MURO)
for k, c in enumerate(['7a2f28', '274f5e', 'f1e8d4', '3b5f3c', '5a3a6b', '9b5a2b']):
    M(f'v_zoc{k}', c, 'cal', .85)
for k, c in enumerate(['b9563a', '9e4a34']):
    M(f'v_teja{k}', c, 'teja', .85, metros=(3., 3.))
for k, c in enumerate(['a7b0b3', '5c8f86', 'a5493a', '3f6a94']):
    M(f'v_lamina{k}', c, 'lamina', .45, .3, metros=(1.6, 4.))
# Granjas
for k, c in enumerate(['9c2f24', '852a22', 'a94a2f', '6f6a5e']):
    M(f'f_granero{k}', c, 'rayado', .85, clase=kit.MURO, metros=(1.9, 3.6))
for k, c in enumerate(['efeadd', 'd7dfd6', 'e6d9b0', 'a9bcc4']):
    M(f'f_tabla{k}', c, 'lamina', .8, clase=kit.MURO, metros=(4., 1.05))
M('f_lamina', '9aa1a3', 'lamina', .4, .35, metros=(1.4, 4.))
M('f_silo', 'c4c8c7', 'lamina', .35, .35, metros=(9., 1.))
M('f_oxido', '8f5a3c', 'lamina', .7, .2, metros=(1.4, 4.))

FLOR = ('flor_r', 'flor_m', 'flor_a')


# ---------------------------------------------------------------- ayudas
def mueve(P, Q, u=0., o=0., z=0., g=0., e=1.):
    """Mete Q en P; con g = 90 su frente ve hacia +u, con -90 hacia -u y con 180 hacia atrás"""
    c, s = math.cos(math.radians(g)), math.sin(math.radians(g))
    n = len(P.v)
    P.v += [((x * c - y * s) * e + u, (x * s + y * c) * e - o, h * e + z) for x, y, h in Q.v]
    P.f += [tuple(i + n for i in f) for f in Q.f]
    P.m += Q.m
    P.uv += Q.uv
    P.liso += Q.liso
    return P


def faldon(P, a, b, c, d, teja, canto='p_madera', g=.13):
    """Agua de techo: a y b arriba, c y d abajo (en ese orden, dando la vuelta). Puntos (u, o, z)"""
    q = [ec.Vector((p[0], -p[1], p[2])) for p in (a, b, c, d)]
    e = (q[1] - q[0]).normalized()
    dentro = lambda p: ((p - q[0]).dot(e), -((p - q[0]) - e * (p - q[0]).dot(e)).length)
    uv = [dentro(p) for p in q]
    P.cara(q, teja, uv=uv)
    w = [p - ec.Vector((0, 0, g)) for p in q]
    P.cara(w[::-1], canto, uv=uv[::-1])
    for i in range(4):
        j = (i + 1) % 4
        P.cara([q[i], q[j], w[j], w[i]], canto)


def hojitas(P, r, x, o, z, rad, n, mats, t=(.22, .4), aplasta=.8):
    """Hojas sueltas sobre una bola imaginaria: le quitan lo liso a las copas"""
    for _ in range(n):
        a, b = r.uniform(0, TAU), math.acos(r.uniform(-.75, 1.))
        d = ec.Vector((math.sin(b) * math.cos(a), math.sin(b) * math.sin(a), math.cos(b) * aplasta))
        c = ec.Vector((x, -o, z)) + d * rad * r.uniform(.86, 1.14)
        p = d.cross(ec.Vector((r.uniform(-1, 1), r.uniform(-1, 1), r.uniform(-.4, 1)))).normalized()
        q = (d.cross(p) + d * r.uniform(-.5, .9)).normalized()
        k, m = r.uniform(*t), r.choice(mats)
        P.cara([c - p * k, c - q * k * .6, c + p * k, c + q * k * .6], m)


def copa(P, r, x, o, z, rad, n, mats, t=(.22, .4)):
    ec.bola(P, r, x, o, z, rad * .86, mats[0], 8)
    hojitas(P, r, x, o, z, rad, n, mats, t)


def vplana(P, r, u, z, w, h, marco, o=0., postigo=None, luz=.12, repisa=None):
    """Ventana sobrepuesta, para los lados y la espalda"""
    P.caja(u - w / 2 - .09, u + w / 2 + .09, o, o + .06, z - .09, z + h + .09, marco, sin='a')
    v = ec.vidrio(r, luz)
    P.cara([(u - w / 2, -o - .07, z), (u + w / 2, -o - .07, z), (u + w / 2, -o - .07, z + h), (u - w / 2, -o - .07, z + h)], v)
    P.caja(u - .025, u + .025, o + .06, o + .1, z, z + h, marco, sin='a')
    P.caja(u - w / 2, u + w / 2, o + .06, o + .1, z + h * .55 - .025, z + h * .55 + .025, marco, sin='a')
    if repisa:
        P.caja(u - w / 2 - .14, u + w / 2 + .14, o, o + .15, z - .19, z - .08, repisa)
    if postigo:
        for s in (-1, 1):
            c = u + s * (w * .75 + .11)
            P.caja(c - w / 4, c + w / 4, o, o + .05, z - .06, z + h + .06, postigo, sin='a')


def macetas(P, r, us, o=.32):
    for u in us:
        k = r.uniform(.8, 1.2)
        P.torno(u, o, [(.15 * k, 0), (.23 * k, .4 * k), (.2 * k, .43 * k)], r.choice(['p_barro', 'p_barro', 'c_azul']), 8)
        hojitas(P, r, u, o, .62 * k, .24 * k, 16, ['p_hoja', r.choice(FLOR)], (.1, .19))


def florero(P, r, u, z, w, o, flor):
    """Jardinera de ventana"""
    P.caja(u - w / 2, u + w / 2, o, o + .22, z - .3, z - .1, 'p_madera')
    for k in range(int(w / .055)):
        x = u - w / 2 + r.uniform(0, w)
        c = ec.Vector((x, -o - r.uniform(.03, .27), z + r.uniform(-.12, .16)))
        a, k = r.uniform(0, TAU), r.uniform(.07, .12)
        P.cara([c + ec.Vector((math.cos(a) * k, -.03, math.sin(a) * k)), c + ec.Vector((-math.sin(a) * k, .02, math.cos(a) * k)), c - ec.Vector((math.cos(a) * k, .03, math.sin(a) * k)),
                c - ec.Vector((-math.sin(a) * k, .0, math.cos(a) * k))], flor if r.random() < .65 else 'p_hoja')


def enredadera(P, r, u, w, h, o=.03, flor=None, n=110):
    """Trepa por el muro: abre hacia arriba en abanico"""
    for _ in range(n):
        t = r.random() ** 1.15
        x, z = u + r.gauss(0, .16 + .3 * t) * w, h * t + r.uniform(0, .3)
        k, a = r.uniform(.12, .24), r.uniform(0, TAU)
        c = ec.Vector((x, -o - r.uniform(.02, .16), z))
        p, q = ec.Vector((math.cos(a), r.uniform(-.4, .4), math.sin(a))) * k, ec.Vector((-math.sin(a), r.uniform(-.4, .4), math.cos(a))) * k
        P.cara([c - p, c - q, c + p, c + q], flor if flor and t > .35 and r.random() < .55 else r.choice(['p_hoja', 'p_hoja_o']))


def baranda(P, u0, u1, z, o, mat, alto=.95, paso=.3, cruz=False):
    """Barandal parado sobre z a lo largo de u"""
    P.caja(u0, u1, o - .04, o + .04, z + alto - .07, z + alto, mat)
    P.caja(u0, u1, o - .025, o + .025, z + .12, z + .18, mat)
    n = max(1, round((u1 - u0) / (1.1 if cruz else paso)))
    for k in range(n + 1):
        u = u0 + (u1 - u0) * k / n
        P.caja(u - .025, u + .025, o - .025, o + .025, z, z + alto - .05, mat)
        if cruz and k < n:
            v = u + (u1 - u0) / n
            ec.viga(P, (u, z + .15), (v, z + alto - .07), o - .02, .06, .04, mat)
            ec.viga(P, (u, z + alto - .07), (v, z + .15), o - .02, .06, .04, mat)


def escalones(P, u0, u1, o, n, mat, h=.18, f=.3):
    for k in range(n):
        P.caja(u0, u1, o if k == n - 1 else o, o + f * (n - k), h * k, h * (k + 1), mat, sin='a')


def escalera_lado(P, u, s, o, z, mat, ancho=1.05, baranda_m=None):
    """Escalera pegada a la fachada: sube desde u hacia el lado s hasta z"""
    n = max(3, round(z / .19))
    for k in range(n):
        a, b = sorted((u + s * .27 * k, u + s * .27 * (k + 1)))
        P.caja(a, b, o, o + ancho, 0, z * (k + 1) / n, mat, sin='a')
    e = u + s * .27 * n
    a, b = sorted((e, e + s * 1.3))
    P.caja(a, b, o, o + ancho, 0, z, mat, sin='a')
    if baranda_m:
        ec.viga(P, (u, .95), (e, z + .95), o + ancho - .08, .06, .06, baranda_m)
        for k in range(0, n + 1, 3):
            q = u + s * .27 * k
            P.caja(q - .02, q + .02, o + ancho - .08, o + ancho - .04, z * k / n, z * k / n + .95, baranda_m)
        P.caja(a, b, o + ancho - .08, o + ancho - .02, z + .9, z + .96, baranda_m)
    return (a + b) / 2


def frente(P, r, u0, u1, z0, z1, o, tipos, muro, E, **q):
    """Un piso de fachada. Cada letra de tipos es un paño: v ventana, n ventanita, g escaparate, p puerta, P portón,
    c puerta de balcón, . liso"""
    n = len(tipos)
    a = (u1 - u0) / n
    marco, jamba, hoja = E['marco'], E.get('jamba'), q.get('hoja') or E['hoja']
    for i, t in enumerate(tipos):
        x0, x1 = u0 + a * i, u0 + a * (i + 1)
        c = (x0 + x1) / 2
        if t in 'pP':
            w = min(a - .3, 2.3 if t == 'P' else 1.1)
            zs = 2.5 if t == 'P' else 2.1
            arco = E.get('arco_p', 'recto')
            if arco == 'medio':
                zs = min(zs, z1 - w / 2 - .25)
            ec.puerta(P, x0, x1, z1, o, c, w, zs, muro, hoja, arco, jamba or marco)
        elif t == '.':
            P.cara([(x0, -o, z0), (x1, -o, z0), (x1, -o, z1), (x0, -o, z1)], muro)
        else:
            if t == 'g':
                w, zi, zs = min(a - .5, 2.4), z0 + .75, z1 - .75
            elif t == 'n':
                w, zi, zs = .6, z0 + 1.35, z0 + 2.1
            elif t == 'c':
                w, zi, zs = 1.05, z0 + .05, z0 + 2.15
            else:
                w, zi, zs = min(a - .5, E.get('vw', 1.)), z0 + .95, z0 + .95 + E.get('vh', 1.3)
            arco = E.get('arco_v', 'recto') if t in 'vn' else 'recto'
            zs = min(zs, z1 - .3 - (w / 2 if arco == 'medio' else 0))
            ec.ventana(P, r, x0, x1, z0, z1, o, c, w, zi, zs, muro, marco, (4, 2) if t == 'g' else (2, 3) if t == 'v' else (2, 2), arco, E.get('hondo', .22), .4 if t == 'g' else .14, E.get('sill') if t != 'c' else None, jamba)
            if t in 'vc' and E.get('postigo') and r.random() < E.get('p_postigo', .8):
                for s in (-1, 1):
                    P.caja(c + s * (w * .75 + .06) - w / 4, c + s * (w * .75 + .06) + w / 4, o, o + .06, zi, zs, E['postigo'], sin='a')
            if t == 'v' and r.random() < E.get('flor', .4):
                florero(P, r, c, zi, w + .1, o, r.choice(FLOR))


def lados(P, r, w, d, z, E, cual=(-1, 1), h=1.15, n=None, atras=True):
    """Ventanas de los costados y la espalda de un piso que empieza en z"""
    for s in cual:
        k = n or (1 if d < 7.5 else 2)
        Q = PZ()
        for i in range(k):
            vplana(Q, r, (i - (k - 1) / 2) * d / k + r.uniform(-.3, .3), z + 1., .85, h, E['marco'], 0., E.get('postigo') if r.random() < .5 else None, repisa=E.get('sill'))
        mueve(P, Q, s * w / 2, -d / 2, 0, 90 * s)
    if atras:
        Q = PZ()
        for i in range(max(1, round(w / 3.6))):
            vplana(Q, r, (i - (max(1, round(w / 3.6)) - 1) / 2) * 3.2, z + 1., .85, h, E['marco'])
        mueve(P, Q, 0, -d, 0, 180)


def buhardilla(P, r, u, o, z, w, h, muro, teja, marco, canto):
    Q = PZ()
    ec.dos_aguas_frente(Q, w, 2.8, h, w * .6, 0, .22, teja, muro, canto, atras=False)
    Q.caja(-w / 2, w / 2, -2.8, 0, 0, h, muro)
    vplana(Q, r, 0, h * .28, w * .42, h * .62, marco)
    mueve(P, Q, u, o, z)


def chimenea(P, u, o, z0, z1, mat, boca='p_barro', g=.42):
    P.caja(u - g, u + g, o - g * .8, o + g * .8, z0, z1, mat)
    P.caja(u - g - .08, u + g + .08, o - g * .8 - .08, o + g * .8 + .08, z1, z1 + .16, mat)
    for s in (-.18, .18):
        P.torno(u + s, o, [(.12, z1 + .16), (.09, z1 + .55)], boca, 6)


def cuatro_aguas(P, w, d, h, alto, v, teja, canto):
    """Techo a cuatro aguas con cumbrera a lo largo del lado mayor"""
    a, b, c, e = -w / 2 - v, w / 2 + v, v, -d - v
    k = min(w, d) / 2
    p, q = ((-w / 2 + k, -d / 2), (w / 2 - k, -d / 2)) if w >= d else ((0, -k), (0, -d + k))
    z, y = h - v * alto / k, h + alto
    if w >= d:
        faldon(P, (*p, y), (*q, y), (b, c, z), (a, c, z), teja, canto), faldon(P, (*q, y), (*p, y), (a, e, z), (b, e, z), teja, canto)
        for x, s in ((a, p), (b, q)):
            pts = [(s[0], -s[1], y), (x, -c, z), (x, -e, z)]
            L = math.hypot(k + v, alto)
            P.cara(pts, teja, uv=[(d / 2, 0), (-v, -L), (d + v, -L)]), P.cara([(m[0], m[1], m[2] - .13) for m in pts][::-1], canto)
    else:
        faldon(P, (*q, y), (*p, y), (b, c, z), (b, e, z), teja, canto), faldon(P, (*p, y), (*q, y), (a, e, z), (a, c, z), teja, canto)
        for x, s in ((c, p), (e, q)):
            pts = [(s[0], -s[1], y), (a, -x, z), (b, -x, z)]
            L = math.hypot(k + v, alto)
            P.cara(pts, teja, uv=[(w / 2, 0), (-v, -L), (w + v, -L)]), P.cara([(m[0], m[1], m[2] - .13) for m in pts][::-1], canto)


def porche(P, r, u0, u1, z, o, hondo, mat, teja, piso='p_madera_v', baja=.55, reja=True, paso=2.4, fleco=None, alto_piso=.0, entrada=None):
    """Portal de postes con su techo; entrada = u donde se interrumpe el barandal"""
    if alto_piso:
        P.caja(u0, u1, o, o + hondo, 0, alto_piso, piso, sin='a')
    n = max(1, round((u1 - u0) / paso))
    zt = z - baja
    for k in range(n + 1):
        u = u0 + .1 + (u1 - u0 - .2) * k / n
        P.caja(u - .075, u + .075, o + hondo - .2, o + hondo - .05, alto_piso, zt, mat)
        for s in (-1, 1):
            if (k > 0 or s > 0) and (k < n or s < 0):
                ec.viga(P, (u, zt - .55), (u + s * .5, zt - .05), o + hondo - .16, .08, .07, mat)
    P.caja(u0, u1, o + hondo - .2, o + hondo - .05, zt - .02, zt + .14, mat)
    faldon(P, (u0 - .15, o, z + .1), (u1 + .15, o, z + .1), (u1 + .15, o + hondo + .3, zt + .1), (u0 - .15, o + hondo + .3, zt + .1), teja, mat)
    if reja:
        for k in range(n):
            a, b = u0 + .1 + (u1 - u0 - .2) * k / n, u0 + .1 + (u1 - u0 - .2) * (k + 1) / n
            if entrada is None or not a - .1 < entrada < b + .1:
                baranda(P, a, b, alto_piso, o + hondo - .12, mat, .85)
    if fleco:
        m = max(6, round((u1 - u0) / .32))
        for k in range(m):
            a, b = u0 + (u1 - u0) * k / m, u0 + (u1 - u0) * (k + 1) / m
            P.cara([(a, -o - hondo - .02, zt + .1), (b, -o - hondo - .02, zt + .1), ((a + b) / 2, -o - hondo - .02, zt - .2)], fleco)


def balcon_madera(P, u0, u1, z, o, hondo, mat, cruz=False, techo=None, teja=None):
    P.caja(u0, u1, o, o + hondo, z - .14, z, mat)
    for k in range(max(2, round((u1 - u0) / 1.2)) + 1):
        u = u0 + .1 + (u1 - u0 - .2) * k / max(2, round((u1 - u0) / 1.2))
        P.caja(u - .07, u + .07, o, o + hondo + .08, z - .3, z - .14, mat)
    baranda(P, u0, u1, z, o + hondo - .06, mat, .95, .26, cruz)
    for u in (u0 + .04, u1 - .04):
        P.caja(u - .03, u + .03, o, o + hondo, z + .88, z + .95, mat)
    if techo:
        for k in range(3):
            u = u0 + .08 + (u1 - u0 - .16) * k / 2
            P.caja(u - .06, u + .06, o + hondo - .12, o + hondo, z, z + techo, mat)
        P.caja(u0, u1, o + hondo - .12, o + hondo, z + techo - .12, z + techo, mat)


def chueca(P, r, k=.7):
    ds.enchueca(P, r, k)
    return P


# ---------------------------------------------------------------- 1. El Roble Viejo: madera
def e_madera(r, muro):
    osc = muro in ('r_tabla4', 'r_tabla5', 'r_tabla6', 'r_tabla1')
    marco = r.choice(['p_blanco', 'p_crema'] if osc else ['p_blanco', 'p_verde', 'p_rojo', 'p_madera_o'])
    return dict(marco=marco, hoja=r.choice(['p_verde', 'p_rojo', 'p_azul', 'p_ocre', 'p_madera_o']), postigo=r.choice(['p_verde', 'p_rojo', 'p_azul', 'p_crema', 'p_ocre']), sill='p_madera', vw=1.05, vh=1.25, flor=.55, hondo=.18)


def cabana(semilla, w, tipo, muro=None, teja=None):
    """tipo: c de dos aguas al frente con balcón, l alargada con portal, t de troncos, g gallinero arriba de piedra,
    e en escuadra, a alta y angosta, x entramada"""
    r = R(semilla)
    P = PZ()
    muro = f'r_tabla{muro if muro is not None else r.randrange(8)}'
    teja = f'r_teja{teja if teja is not None else r.randrange(5)}'
    E = e_madera(r, muro)
    canto = r.choice(['p_madera_o', 'p_madera', E['marco']])
    d = r.uniform(7.5, 9.5)
    n = max(2, round(w / 2.6))
    pu = r.randrange(n)
    if tipo in 'cga':
        # Piedra abajo y tabla arriba, con el hastial a la calle
        z = 2.95
        bajo = 'p_piedra' if tipo != 'a' or r.random() < .5 else r.choice(['r_cal0', 'r_cal1'])
        P.caja(-w / 2, w / 2, -d, 0, 0, z, bajo, sin='f')
        frente(P, r, -w / 2, w / 2, 0, z, 0, ''.join('p' if i == pu else r.choice('vvg') for i in range(n)), bajo, E)
        lados(P, r, w, d, 0, E)
        o = .0 if tipo == 'c' else .35
        for p in range(1 if tipo != 'a' else 2):
            h = 2.7
            P.caja(-w / 2, w / 2, -d, o, z, z + h, muro, sin='f')
            P.caja(-w / 2 - .03, w / 2 + .03, o - .05, o + .06, z - .1, z + .14, canto)
            if o:
                for k in range(2 * n + 1):
                    u = -w / 2 + .12 + (w - .24) * k / (2 * n)
                    P.caja(u - .08, u + .08, 0, o + .1, z - .26, z - .06, canto)
            frente(P, r, -w / 2, w / 2, z, z + h, o, ''.join('c' if tipo == 'c' and i == n // 2 else 'v' for i in range(n)), muro, E)
            lados(P, r, w, d, z, E)
            if tipo == 'c':
                balcon_madera(P, -w / 2 + .2, w / 2 - .2, z + .02, o, 1.1, canto if canto != 'p_blanco' else 'p_madera', r.random() < .5)
            z += h
        alto = w * r.uniform(.5, .62) if tipo != 'a' else w * .8
        ec.dos_aguas_frente(P, w, d, z, alto, o, .75, teja, muro, canto)
        vplana(P, r, 0, z + alto * .28, .8, .95, E['marco'], o)
        # Cuchillo de vigas en el hastial
        ec.viga(P, (-w * .28, z + alto * .42), (w * .28, z + alto * .42), o + .68, .16, .1, canto)
        ec.viga(P, (0, z + alto * .42), (0, z + alto * .96), o + .68, .16, .1, canto)
        chimenea(P, r.choice([-1, 1]) * w * .27, -d * .6, z, z + alto + .5, 'p_piedra')
    elif tipo == 't':
        # Troncos acostados que se cruzan en las esquinas
        t = f'r_tronco{r.randrange(3)}'
        z = 3.
        P.caja(-w / 2, w / 2, -d, 0, 0, z, t, sin='f')
        tipos = ''.join('p' if i == pu else 'v' for i in range(n))
        frente(P, r, -w / 2, w / 2, 0, z, 0, tipos, t, E)
        lados(P, r, w, d, 0, E, h=1.)
        a = w / n
        for k in range(10):
            y = .15 + .3 * k
            for s in (-1, 1):
                P.caja(s * (w / 2) - .13, s * (w / 2) + .13, -.3, .34 if k % 2 else .2, y - .13, y + .13, t, b=0.)
                if k % 2:
                    x0, x1 = sorted((s * w / 2, s * (w / 2 + .34)))
                    P.caja(x0, x1, -.13, .13, y - .13, y + .13, t)
            corte = [-w / 2]
            for i, q in enumerate(tipos):
                c, m = -w / 2 + a * (i + .5), .78 if q == 'p' else .66
                if q == 'p' and y < 2.4 or q == 'v' and .85 < y < 2.35:
                    corte += [c - m, c + m]
            corte.append(w / 2)
            for x0, x1 in zip(corte[::2], corte[1::2]):
                P.tronco((x0, x1, 0, .02), y - .14, (x0, x1, 0, .13), y, t, sin='tad'), P.tronco((x0, x1, 0, .13), y, (x0, x1, 0, .02), y + .14, t, sin='tad')
        alto = 2.9
        ec.dos_aguas_lado(P, w, d, z, alto, 0, .5, teja, 'r_tabla1', canto)
        porche(P, r, -w / 2 + .1, w / 2 - .1, z + .25, 0, 2., 'p_madera', teja, alto_piso=.0, entrada=-w / 2 + a * (pu + .5), baja=.5)
        chimenea(P, r.choice([-1, 1]) * w * .3, -d * .35, z, z + alto + .9, 'p_piedra', g=.55)
    elif tipo in 'le':
        z = 2.9
        P.caja(-w / 2 - .04, w / 2 + .04, -d - .04, .04, 0, .45, 'p_piedra')
        P.caja(-w / 2, w / 2, -d, 0, .4, z, muro, sin='f')
        frente(P, r, -w / 2, w / 2, 0, z, 0, ''.join('p' if i == pu else 'v' for i in range(n)), muro, E)
        lados(P, r, w, d, 0, E)
        for u in (-w / 2, w / 2):
            P.caja(u - .1, u + .1, -.1, .06, 0, z, E['marco'])
        alto = r.uniform(2.6, 3.4)
        ec.dos_aguas_lado(P, w, d, z, alto, 0, .55, teja, muro, canto)
        e = -w / 2 + w / n * (pu + .5)
        if tipo == 'l':
            porche(P, r, -w / 2 + .2, w / 2 - .2, z + .1, 0, 1.9, E['marco'], teja, alto_piso=.0, entrada=e, fleco=E['marco'] if r.random() < .5 else None)
            for k in range(max(1, int(w / 5))):
                buhardilla(P, r, (k - (max(1, int(w / 5)) - 1) / 2) * 4., -1.1, z + .5, 1.7, 1.35, muro, teja, E['marco'], canto)
        else:
            Q = PZ()
            a = w * .46
            Q.caja(-a / 2, a / 2, -3., 1.6, 0, z + 1., muro, sin='f')
            frente(Q, r, -a / 2, a / 2, 0, z + 1., 1.6, 'g', muro, E)
            ec.dos_aguas_frente(Q, a, 3.4, z + 1., a * .55, 1.6, .5, teja, muro, canto)
            vplana(Q, r, 0, z + 1.15, .6, .7, E['marco'], 1.6)
            s = -1 if e > 0 else 1
            mueve(P, Q, s * (w / 2 - a / 2), 0)
            porche(P, r, *sorted((-s * w / 2, s * (w / 2 - a))), z + .1, 0, 1.6, E['marco'], teja, reja=False)
        chimenea(P, r.choice([-1, 1]) * w * .33, -d * .55, z + .5, z + alto + .8, 'p_piedra')
        if r.random() < .5:
            macetas(P, r, [e - 1., e + 1.])
    if r.random() < .4:
        enredadera(P, r, r.choice([-1, 1]) * w * .4, 1.2, 4.2, .05 if tipo != 'g' else .4)
    return chueca(P, r)


def molino_agua():
    """El molino: piedra, tabla y su canaleta. La rueda va aparte porque gira"""
    r = R(3)
    P = PZ()
    E = dict(marco='p_blanco', hoja='p_verde', postigo='p_verde', sill='p_madera', jamba=None, vw=1., vh=1.2, flor=.9, hondo=.2)
    w, d = 9., 11.
    P.caja(-w / 2, w / 2, -d, 0, -2.5, 3.6, 'p_piedra', sin='f')
    P.cara([(-w / 2, 0, -2.5), (w / 2, 0, -2.5), (w / 2, 0, 0), (-w / 2, 0, 0)], 'p_piedra')
    frente(P, r, -w / 2, w / 2, 0, 3.6, 0, 'vPv', 'p_piedra', E)
    lados(P, r, w, d, .4, E, cual=(-1,))
    P.caja(-w / 2 - .15, w / 2 + .15, -d - .15, .3, 3.6, 3.85, 'p_madera_o')
    P.caja(-w / 2, w / 2, -d, .2, 3.8, 6.7, 'r_tabla2', sin='f')
    frente(P, r, -w / 2, w / 2, 3.8, 6.7, .2, 'vcv', 'r_tabla2', E)
    lados(P, r, w, d, 3.8, E)
    balcon_madera(P, -1.6, 1.6, 3.85, .2, 1.1, 'p_madera_o', True)
    ec.dos_aguas_frente(P, w, d, 6.7, 5.4, .2, .8, 'r_teja3', 'r_tabla2', 'p_madera_o')
    vplana(P, r, 0, 8., 1., 1.2, 'p_blanco', .2)
    # Polea de los costales
    P.caja(-.12, .12, .2, 1.9, 11.2, 11.45, 'p_madera_o')
    P.tubo([(0, -1.6, 11.2), (0, -1.6, 9.3)], [.025, .025], 'fierro', 4)
    ec.bola(P, r, 0, 1.6, 9., .36, 'p_crema', 8)
    chimenea(P, -2.6, -7.5, 8., 12.6, 'p_piedra', g=.5)
    # Canaleta que trae el agua a la rueda, del lado +u
    x = w / 2 + 1.1
    for k in range(4):
        o = -d + 1.2 - 3. * k + 3.
        for s in (-.55, .55):
            P.caja(x + s - .09, x + s + .09, o - .09, o + .09, -2.5, 2.9, 'p_madera_o')
        ec.viga(P, (x - .55, -1.), (x + .55, 2.6), o, .1, .08, 'p_madera_o')
    P.caja(x - .6, x + .6, -d - 5.4, -5.2, 2.85, 2.97, 'p_madera')
    for s in (-.6, .52):
        P.caja(x + s, x + s + .08, -d - 5.4, -5.2, 2.97, 3.4, 'p_madera')
    P.cara([(x - .52, 5.25, 3.25), (x + .52, 5.25, 3.25), (x + .52, d + 5.4, 3.25), (x - .52, d + 5.4, 3.25)], 'agua')
    P.caja(x - 1.5, x + 1.5, -d - 8.2, -d - 5.3, -2.5, 3.5, 'p_piedra')
    P.cara([(x - 1.2, d + 5.5, 3.52), (x + 1.2, d + 5.5, 3.52), (x + 1.2, d + 7.9, 3.52), (x - 1.2, d + 7.9, 3.52)], 'agua')
    # Pilar y eje del otro lado de la rueda
    P.caja(w / 2 + 1.95, w / 2 + 2.6, -4.2, -2.4, -2.5, 1., 'p_piedra')
    macetas(P, r, [-1.7, 1.7])
    enredadera(P, r, -3.7, 1.6, 6., .05)
    # Costales y piedra de molino recargada
    for k in range(4):
        ec.bola(P, r, 3.1 + .55 * (k % 3), .55 + .35 * (k // 3), .35 + .45 * (k // 3), .36, 'p_crema', 8)
    P.torno(-3.4, .5, [(.0, .1), (.8, .1), (.8, .38), (.12, .38), (.12, .1)], 'g_sillar', 18)
    return chueca(P, r, .4)


def rueda(R0=2.9, w=1.1, paletas=14, mat='p_madera_o'):
    """Rueda de molino con el eje a lo largo de o y centrada en el origen"""
    P = PZ()
    n = paletas * 2
    for o in (-w / 2, w / 2 - .12):
        for k in range(n):
            a, b = TAU * k / n, TAU * (k + 1) / n
            for r0, r1 in ((R0 - .5, R0 - .22),):
                q = [(r0 * math.cos(a), r0 * math.sin(a)), (r1 * math.cos(a), r1 * math.sin(a)), (r1 * math.cos(b), r1 * math.sin(b)), (r0 * math.cos(b), r0 * math.sin(b))]
                P.cara([(x, -o, z) for x, z in q], mat), P.cara([(x, -o - .12, z) for x, z in q], mat)
                P.cara([(q[1][0], -o, q[1][1]), (q[2][0], -o, q[2][1]), (q[2][0], -o - .12, q[2][1]), (q[1][0], -o - .12, q[1][1])], mat)
                P.cara([(q[0][0], -o, q[0][1]), (q[3][0], -o, q[3][1]), (q[3][0], -o - .12, q[3][1]), (q[0][0], -o - .12, q[0][1])], mat)
        for k in range(4):
            a = TAU * k / 8
            ec.viga(P, (-(R0 - .3) * math.cos(a), -(R0 - .3) * math.sin(a)), ((R0 - .3) * math.cos(a), (R0 - .3) * math.sin(a)), o, .16, .11, mat)
    for k in range(paletas):
        a = TAU * k / paletas
        c, s = math.cos(a), math.sin(a)
        p = [((R0 - .62) * c, (R0 - .62) * s), (R0 * c - .12 * s, R0 * s + .12 * c)]
        P.cara([(p[0][0], w / 2, p[0][1]), (p[0][0], -w / 2, p[0][1]), (p[1][0], -w / 2, p[1][1]), (p[1][0], w / 2, p[1][1])], 'p_madera')
    P.tubo([(0, w / 2 + .6, 0), (0, -w / 2 - .6, 0)], [.16, .16], 'fierro', 8)
    return P


def roble():
    """El roble que le da nombre al pueblo, con su banca alrededor, una casita y un columpio"""
    r = R(11)
    P = PZ()
    c = 'p_corteza'
    P.tubo([(0, 0, -.6), (.1, .05, .8), (-.15, .1, 2.6), (.1, -.1, 4.4), (0, .1, 6.6)], [1.9, 1.25, 1.02, .95, .6], c, 14)
    for k in range(8):
        a = TAU * k / 8 + r.uniform(-.2, .2)
        L = r.uniform(2.3, 3.4)
        P.tubo([(.7 * math.cos(a), .7 * math.sin(a), 1.1), (1.5 * math.cos(a), 1.5 * math.sin(a), .35), (L * math.cos(a + .15), L * math.sin(a + .15), -.35)], [.42, .3, .12], c, 6)
    bultos = [(0, 0, 11.5, 3.6)]
    for k in range(9):
        a = TAU * k / 9 + r.uniform(-.2, .2)
        L, z = r.uniform(5., 7.6), r.uniform(6., 9.4)
        z0 = r.uniform(3.6, 5.6)
        m = ec.Vector((L * .5 * math.cos(a), L * .5 * math.sin(a), z0 + (z - z0) * .62 + .4))
        P.tubo([(0, 0, z0), tuple(m), (L * math.cos(a), L * math.sin(a), z)], [.52, .34, .12], c, 7)
        bultos.append((L * math.cos(a), -L * math.sin(a), z + .5, r.uniform(2.2, 3.1)))
        if k % 2:
            bultos.append((L * .5 * math.cos(a + .3), -L * .5 * math.sin(a + .3), z + 2.4, r.uniform(2.2, 2.9)))
    for x, o, z, q in bultos:
        copa(P, r, x, o, z, q, 62, ['p_roble_o', 'p_roble', 'p_roble', 'p_hoja_c'], (.6, 1.1))
    # Banca de ocho lados
    for k in range(8):
        a, b = TAU * k / 8, TAU * (k + 1) / 8
        q = [(3.3 * math.cos(a), 3.3 * math.sin(a)), (3.8 * math.cos(a), 3.8 * math.sin(a)), (3.8 * math.cos(b), 3.8 * math.sin(b)), (3.3 * math.cos(b), 3.3 * math.sin(b))]
        P.cara([(x, y, .5) for x, y in q], 'p_madera'), P.cara([(x, y, .43) for x, y in q], 'p_madera')
        P.cara([(*q[1], .43), (*q[2], .43), (*q[2], .5), (*q[1], .5)], 'p_madera')
        P.caja(3.5 * math.cos(a) - .06, 3.5 * math.cos(a) + .06, -3.5 * math.sin(a) - .06, -3.5 * math.sin(a) + .06, -.3, .43, 'p_madera_o')
    # Casita de los niños en la horqueta
    Q = PZ()
    Q.caja(-1.5, 1.5, -2.4, .6, 4.3, 4.42, 'p_madera')
    Q.caja(-1.1, 1.1, -2.2, -.2, 4.42, 6.1, 'r_tabla2')
    Q.caja(-.35, .35, -.2, -.16, 4.42, 5.8, 'p_negro')
    ec.dos_aguas_frente(Q, 2.3, -2.3, 6.1, 1., -.2, .35, 'p_tela0', 'r_tabla2', 'p_madera')
    baranda(Q, -1.5, 1.5, 4.42, .55, 'p_madera', .7, .35)
    for u in (-1.35, 1.35):
        ec.viga(Q, (u, 4.3), (u * .3, 2.6), .3, .12, .1, 'p_madera_o')
    for k in range(11):
        Q.caja(.75, 1.25, .62, .68, .35 + .38 * k, .42 + .38 * k, 'p_madera')
    for u in (.75, 1.25):
        Q.caja(u - .04, u + .04, .6, .68, 0, 4.5, 'p_madera_o')
    mueve(P, Q, .2, 1.6)
    # Columpio
    for s in (-.3, .3):
        P.tubo([(-4.6 + s, 1.6, 6.3), (-4.6 + s, 1.75, .6)], [.02, .02], 'p_crema', 4)
    P.caja(-5., -4.2, -1.95, -1.6, .55, .62, 'p_madera')
    return P


def escuela():
    r = R(21)
    P = PZ()
    E = dict(marco='p_blanco', hoja='p_rojo', postigo=None, sill='p_blanco', vw=1.2, vh=1.5, flor=.0, hondo=.18)
    w, d, z = 13., 8., 3.5
    P.caja(-w / 2, w / 2, -d, 0, 0, z, 'r_tabla7', sin='f')
    frente(P, r, -w / 2, w / 2, 0, z, 0, 'vv.vv', 'r_tabla7', E)
    lados(P, r, w, d, .1, E, h=1.4)
    ec.dos_aguas_lado(P, w, d, z, 3., 0, .5, 'r_teja1', 'r_tabla7', 'p_blanco')
    Q = PZ()
    Q.caja(-1.6, 1.6, -3., 1.5, 0, 4.4, 'r_tabla7', sin='f')
    frente(Q, r, -1.6, 1.6, 0, 4.4, 1.5, 'P', 'r_tabla7', E)
    ec.dos_aguas_frente(Q, 3.2, 3., 4.4, 1.9, 1.5, .4, 'r_teja1', 'r_tabla7', 'p_blanco')
    escalones(Q, -1.5, 1.5, 1.5, 2, 'p_losa', .14)
    mueve(P, Q)
    # Campanario
    for s in (-.85, .85):
        for o in (-4.85, -3.15):
            P.caja(s - .1, s + .1, o - .1, o + .1, 6., 9., 'p_blanco')
    P.caja(-1.05, 1.05, -5.05, -2.95, 5.4, 7.2, 'r_tabla7')
    P.caja(-1.15, 1.15, -5.15, -2.85, 7.15, 7.3, 'p_blanco')
    P.torno(0, -4., [(.42, 7.7), (.36, 7.95), (.2, 8.3), (0, 8.4)], 'L_cobrizo', 12)
    P.tronco((-1.35, 1.35, -5.35, -2.65), 9., (-.05, .05, -4.05, -3.95), 11.2, 'r_teja1')
    P.caja(-.03, .03, -4.03, -3.97, 11.2, 12.4, 'fierro')
    return P


def tienda_madera():
    """La tienda de todo, con su portal y sus cajones"""
    r = R(27)
    P = PZ()
    E = dict(marco='p_crema', hoja='p_verde', postigo=None, sill='p_madera', vw=1.1, vh=1.3, flor=.6, hondo=.2)
    w, d = 11., 9.5
    P.caja(-w / 2, w / 2, -d, 0, 0, 3.3, 'r_tabla4', sin='f')
    frente(P, r, -w / 2, w / 2, 0, 3.3, 0, 'gpg', 'r_tabla4', E)
    lados(P, r, w, d, 0, E)
    porche(P, r, -w / 2, w / 2, 3.5, 0, 2.6, 'p_crema', 'r_teja0', reja=False, baja=.4, fleco='p_crema')
    P.caja(-w / 2, w / 2, -d, 0, 3.3, 6.2, 'r_tabla4', sin='f')
    frente(P, r, -w / 2, w / 2, 3.3, 6.2, 0, 'vvvv', 'r_tabla4', E)
    lados(P, r, w, d, 3.3, E)
    P.caja(-w / 2, w / 2, -.3, .02, 6.2, 7.6, 'r_tabla4')
    P.caja(-w / 2 - .15, w / 2 + .15, -.35, .2, 7.6, 7.8, 'p_crema')
    P.caja(-3.2, 3.2, .02, .1, 6.45, 7.35, 'p_verde')
    faldon(P, (-w / 2, 0, 7.2), (w / 2, 0, 7.2), (w / 2, -d - .3, 6.1), (-w / 2, -d - .3, 6.1), 'r_teja0')
    for k in range(6):
        u = -4.6 + 1.1 * k + (2.2 if k > 2 else 0)
        P.tronco((u - .42, u + .42, .5, 1.1), .35, (u - .48, u + .48, .45, 1.25), .7, 'p_madera_c')
        P.caja(u - .4, u + .4, .5, 1.1, 0, .35, 'p_madera_o')
        for _ in range(14):
            ec.bola(P, r, u + r.uniform(-.36, .36), r.uniform(.55, 1.1), .74 + r.uniform(0, .08), .1, ('F1', 'F2', 'F4', 'F3', 'F5', 'F1')[k], 4)
    return P


# ---------------------------------------------------------------- 2. Peña Gris: piedra y pizarra
def casa_piedra(semilla, w, tipo, muro=None):
    """tipo: l cumbrera a la calle, f hastial escalonado, e escalera de fuera, t torre, b baja con arcos de bodega, h con ala"""
    r = R(semilla)
    P = PZ()
    k = muro if muro is not None else r.randrange(6)
    m, teja = f'g_muro{k}', f'g_teja{r.randrange(4)}'
    E = dict(marco=r.choice(['p_blanco', 'p_madera_o', 'p_crema']), hoja=r.choice(['p_rojo', 'p_verde', 'p_azul', 'p_madera_o', 'p_ocre']), postigo=r.choice([None, 'p_verde', 'p_rojo', 'p_azul', 'p_madera_v']),
             sill='g_jamba', jamba='g_jamba', vw=.85, vh=1.15, flor=.38, hondo=.34, arco_p=r.choice(['recto', 'medio']))
    d = r.uniform(7.2, 8.8)
    n = max(2, round(w / 2.7))
    z, h = 0., 2.95
    pisos = {'l': 2, 'f': 2, 'e': 2, 't': 3, 'b': 2, 'h': 2}[tipo] + (1 if tipo in 'fl' and r.random() < .3 else 0)
    pu = r.randrange(n)
    for p in range(pisos):
        mm = 'g_cal' if p and tipo in 'lh' and r.random() < .4 else m
        P.caja(-w / 2, w / 2, -d, 0, z, z + h, mm, sin='f')
        if p == 0:
            t = 'P' * 1 + ''.join(r.choice('n.') for _ in range(n - 1)) if tipo in 'be' else ''.join('p' if i == pu else r.choice('vvn') for i in range(n))
        else:
            t = ''.join('p' if tipo == 'e' and p == 1 and i == n - 1 else r.choice('vvvn') for i in range(n))
        if tipo == 'e' and p == 1:
            # La vivienda está arriba: la puerta da al descanso de la escalera
            a = w / n
            frente(P, r, -w / 2, w / 2 - a, z, z + h, 0, t[:-1], mm, E)
            P.vano(w / 2 - a, w / 2, z, z + h, 0, w / 2 - a / 2, 1., z, z + 2.05, mm, E['hoja'], .3, 'recto', n=2)
            P.caja(w / 2 - a / 2 - .7, w / 2 - a / 2 + .7, 0, .1, z + 2.05, z + 2.3, 'g_jamba')
        else:
            frente(P, r, -w / 2, w / 2, z, z + h, 0, t, mm, E)
        lados(P, r, w, d, z, E, h=.95, n=1 if p == 0 else None)
        z += h
        h = 2.65
        if p < pisos - 1 and r.random() < .6:
            P.caja(-w / 2 - .03, w / 2 + .03, 0, .1, z - .09, z + .09, 'g_jamba')
    # Esquinas de sillar
    for s in (-1, 1):
        for q in range(int(z / .62)):
            g = .42 if q % 2 else .26
            P.caja(*sorted((s * (w / 2 + .03), s * (w / 2 - g))), -.3 if q % 2 else -.45, .04, .62 * q + .02, .62 * q + .58, 'g_sillar', sin='ta')
    if tipo == 'e':
        a = w / n
        e = w / 2 - a / 2
        nn = max(3, round(2.95 / .19))
        escalera_lado(P, e - .65 - .27 * nn, 1, 0, 2.95, 'p_piedra', 1.15, 'fierro')
    if tipo in 'leb':
        alto = r.uniform(2.7, 3.7)
        ec.dos_aguas_lado(P, w, d, z, alto, 0, .3, teja, m, 'g_jamba' if r.random() < .4 else 'p_madera_o')
        # Chimeneas en los hastiales, como en los pueblos de frío
        for s in ((-1, 1) if r.random() < .6 else (r.choice([-1, 1]),)):
            chimenea(P, s * (w / 2 - .5), -d / 2, z + alto * .6, z + alto + 1.1, m, g=.48)
        if r.random() < .5:
            for i in range(max(1, int(w / 4.5))):
                buhardilla(P, r, (i - (max(1, int(w / 4.5)) - 1) / 2) * 3.6, -.9, z + .35, 1.5, 1.2, 'g_cal', teja, E['marco'], 'p_madera_o')
    elif tipo == 'f':
        alto = w * .55
        ec.dos_aguas_frente(P, w - .2, d - .3, z, alto - .15, -.3, 0, teja, None, 'p_madera_o', atras=False)
        q, der = 5, []
        for i in range(q):
            x = w / 2 - (w / 2 - .42) * i / (q - 1)
            der += [(x, z + (alto + .5) * i / q), (x, z + (alto + .5) * (i + 1) / q)]
        pts = [(-x, y) for x, y in der] + der[::-1]
        for o in (-.34, -d + .02):
            ec.silueta(P, pts, o, o + .34, m)
            for i in range(q):
                x, y = w / 2 - (w / 2 - .42) * i / (q - 1), z + (alto + .5) * (i + 1) / q
                L = (w / 2 - .42) / (q - 1) if i < q - 1 else .42
                for s in (-1, 1):
                    P.caja(*sorted((s * (x + .05), s * (x - L))), o - .05, o + .4, y, y + .1, 'g_jamba')
        vplana(P, r, 0, z + alto * .22, .75, 1., E['marco'], 0, repisa='g_jamba')
        chimenea(P, r.choice([-1, 1]) * w * .22, -d * .6, z + 1., z + alto + .7, m, g=.45)
    elif tipo == 't':
        P.caja(-w / 2 - .22, w / 2 + .22, -d - .22, .22, z, z + .25, 'g_sillar')
        cuatro_aguas(P, w, d, z + .3, 3.6, .4, teja, 'p_madera_o')
        chimenea(P, w * .25, -d * .7, z + .8, z + 4.1, m)
    elif tipo == 'h':
        alto = 3.2
        ec.dos_aguas_lado(P, w, d, z, alto, 0, .3, teja, m, 'p_madera_o')
        Q = PZ()
        a = w * .42
        Q.caja(-a / 2, a / 2, -4., .9, 0, z + .5, m, sin='f')
        frente(Q, r, -a / 2, a / 2, 0, 2.95, .9, 'v', m, E), frente(Q, r, -a / 2, a / 2, 2.95, z + .5, .9, 'v', m, E)
        ec.dos_aguas_frente(Q, a, 4.2, z + .5, a * .75, .9, .25, teja, m, 'p_madera_o')
        s = -1 if pu >= n / 2 else 1
        mueve(P, Q, s * (w / 2 - a / 2 - .15))
        chimenea(P, -s * (w / 2 - .5), -d / 2, z + 1.8, z + alto + 1.1, m, g=.48)
    if tipo in 'lt' and r.random() < .5:
        balcon_madera(P, -w * .3, w * .3, 3., 0, .9, 'p_madera_o', r.random() < .5)
    if r.random() < .45:
        enredadera(P, r, r.choice([-1, 1]) * w * .36, 1.5, r.uniform(3.5, 5.5), .04, r.choice([None, None, 'flor_r']))
    if r.random() < .5:
        macetas(P, r, [r.uniform(-w / 2 + .4, w / 2 - .4) for _ in range(2)], .3)
    return chueca(P, r, .45)


def iglesia():
    """San Telmo de la Peña: nave con contrafuertes, rosetón y torre de aguja"""
    r = R(31)
    P = PZ()
    m, s2, t = 'g_muro2', 'g_sillar', 'g_teja0'
    w, d, h = 9., 21., 7.2
    P.caja(-w / 2, w / 2, -d, 0, 0, h, m, sin='f')
    P.vano(-w / 2, w / 2, 0, h, 0, 0, 2.2, 0, 2.7, m, 'p_rojo', .8, 'ojiva', n=14)
    for g, sale in ((.34, .12), (.72, .3)):
        P.rosca(0, 2.2 + (g - .34) * 1.4, 2.7, 0, .34, sale, s2, 'ojiva', 12, zi=0)
    ec.dos_aguas_frente(P, w - .3, d - .4, h, 6., -.4, 0, t, None, 'p_madera_o', atras=False)
    for o in (-.45, -d):
        ec.silueta(P, [(-w / 2 - .1, h), (w / 2 + .1, h), (w / 2 + .1, h + .5), (0, h + 6.9), (-w / 2 - .1, h + .5)], o, o + .45, m, s2)
    P.torno(0, 0, [(0, 0), (0, .01)], s2, 4)
    # Rosetón
    zc = 8.1
    for a0, m0, o0 in ((1.45, s2, .06), (1.15, 'vidrio2', .1)):
        P.cara([(a0 * math.cos(TAU * i / 20), -o0, zc + a0 * math.sin(TAU * i / 20)) for i in range(20)], m0)
    for i in range(8):
        a = TAU * i / 8
        ec.viga(P, (.25 * math.cos(a), zc + .25 * math.sin(a)), (1.2 * math.cos(a), zc + 1.2 * math.sin(a)), .1, .09, .06, s2)
        P.cara([(.75 * math.cos(a + .39) + .22 * math.cos(TAU * j / 8), -.13, zc + .75 * math.sin(a + .39) + .22 * math.sin(TAU * j / 8)) for j in range(8)], ('F1', 'p_azul', 'F3', 'c_verde')[i % 4])
    P.torno(0, 0, [(0, 0), (0, .01)], s2, 4)
    for s in (-1, 1):
        Q = PZ()
        for i in range(5):
            u = -8. + 4. * i
            for g, mm, o in ((.62, s2, .05), (.42, 'vidrio' if i % 2 else 'vidrio_luz', .09)):
                Q.cara([(u - g, -o, 2.2 - (g > .5) * .2), (u + g, -o, 2.2 - (g > .5) * .2), (u + g, -o, 4.4), (u + g * .6, -o, 4.4 + g * 1.1), (u, -o, 4.4 + g * 1.73), (u - g * .6, -o, 4.4 + g * 1.1), (u - g, -o, 4.4)], mm)
            v = u + 2. if i < 4 else None
            for x in ([v] if v is not None else []) + ([-9.8] if i == 0 else []):
                Q.tronco((x - .42, x + .42, 0, 1.1), 0, (x - .42, x + .42, 0, .85), 3.6, m, s2)
                Q.tronco((x - .42, x + .42, 0, .85), 3.6, (x - .42, x + .42, 0, .15), 6.4, s2)
        mueve(P, Q, s * w / 2, -d / 2, 0, 90 * s)
    # Ábside
    P.torno(0, -d, [(3.6, 0), (3.6, 5.6), (3.85, 5.7), (3.85, 5.95)], m, 12, liso=False)
    P.torno(0, -d, [(3.95, 5.9), (.1, 9.)], t, 12, liso=False)
    # Torre a la izquierda de la fachada
    x, g = -w / 2 - 2.3, 2.5
    P.tronco((x - g - .3, x + g + .3, -5.3, .5), 0, (x - g, x + g, -5., .2), 1.6, m)
    P.caja(x - g, x + g, -5., .2, 1.6, 15.5, m)
    for z in (6., 11., 15.5):
        P.caja(x - g - .15, x + g + .15, -5.15, .35, z, z + .35, s2)
    P.caja(x - g, x + g, -5., .2, 15.85, 20.5, m)
    Q = PZ()
    for u in (-1.05, 1.05):
        Q.cara([(u - .62, -.05, 16.6), (u + .62, -.05, 16.6), (u + .62, -.05, 18.6), (u + .37, -.05, 19.3), (u, -.05, 19.7), (u - .37, -.05, 19.3), (u - .62, -.05, 18.6)], 'p_negro')
        for k in range(6):
            Q.caja(u - .6, u + .6, .05, .16, 16.8 + .33 * k, 16.88 + .33 * k, 'p_madera_v', sin='a')
    vplana(Q, r, 0, 8., .5, 1.6, s2)
    for q, (uu, oo) in enumerate(((x, .2), (x + g, -2.4), (x, -5.), (x - g, -2.4))):
        mueve(P, Q, uu, oo, 0, (0, 90, 180, -90)[q])
    # Reloj de la torre
    for a0, m0, o0 in ((1.15, 'p_negro', .27), (1., 'L_caratula', .31)):
        P.cara([(x + a0 * math.cos(TAU * i / 20), -o0, 13.4 + a0 * math.sin(TAU * i / 20)) for i in range(20)], m0)
    ec.viga(P, (x, 13.4), (x + .5, 13.75), .31, .1, .04, 'p_negro'), ec.viga(P, (x, 13.4), (x - .1, 14.2), .31, .07, .04, 'p_negro')
    P.caja(x - g - .25, x + g + .25, -5.25, .45, 20.5, 20.9, s2)
    for a in (-1, 1):
        for b in (-1, 1):
            u, o = x + a * (g - .2), -2.4 + b * (g - .1)
            P.tronco((u - .4, u + .4, o - .4, o + .4), 20.9, (u - .03, u + .03, o - .03, o + .03), 23.4, s2)
    P.torno(x, -2.4, [(2.35, 20.9), (.08, 31.5)], t, 8, giro=TAU / 16, liso=False)
    P.caja(x - .04, x + .04, -2.44, -2.36, 31.4, 33.2, 'fierro'), P.caja(x - .45, x + .45, -2.44, -2.36, 32.4, 32.5, 'fierro')
    escalones(P, -2.4, 2.4, 0, 3, 'p_losa', .15, .4)
    return P


def puerta_villa():
    """El arco por donde se entra a la loma, con su torrecita y un pedazo de muralla"""
    r = R(33)
    P = PZ()
    m, s2 = 'g_muro5', 'g_sillar'
    for o0, g in ((1., 0), (-1.6, 180)):
        Q = PZ()
        Q.vano(-6.2, 6.2, 0, 7.4, 0, 0, 8.6, 0, 2.3, m, None, 2.6, 'medio', dentro=s2, n=14)
        Q.rosca(0, 8.6, 2.3, 0, .5, .12, s2, 'medio', 14, zi=0)
        for k in range(8):
            u = -5.6 + 1.6 * k
            Q.caja(u - .45, u + .45, -.5, .05, 7.9, 8.8, m)
        Q.caja(-6.3, 6.3, -.6, .18, 7.4, 7.9, s2)
        mueve(P, Q, 0, o0, 0, g)
    P.caja(-6.2, 6.2, -1.6, 1., 7.4, 7.6, 'p_losa')
    for s in (-1, 1):
        P.caja(*sorted((s * 6.15, s * 6.2)), -1.6, 1., 0, 7.4, m)
    for s, z in ((-1, 10.5), (1, 8.6)):
        P.torno(s * 7.4, -.3, [(2.4, -1), (2.1, 1.2), (2., z), (2.35, z + .3), (2.35, z + .8)], m, 14)
        P.torno(s * 7.4, -.3, [(2.75, z + .7), (.05, z + 4.8)], 'g_teja3', 14)
        for q in range(3):
            a = .5 + q * 1.05
            x, y = s * 7.4 + 2.04 * math.cos(a), -.3 + 2.04 * math.sin(a)
            P.cara([(x - math.sin(a) * k, -(y + math.cos(a) * k), zz) for k, zz in ((-.16, 4.), (.16, 4.), (.16, 5.6), (-.16, 5.6))], 'p_negro')
    P.cara([(-.8, -1.14, 6.9), (.8, -1.14, 6.9), (.8, -1.14, 6.1), (0, -1.14, 5.5), (-.8, -1.14, 6.1)], 'p_rojo')
    enredadera(P, r, 7.4, 2., 6.5, 1.8, n=140)
    return P


def fuente_lavadero():
    """Lavadero techado con su chorro"""
    r = R(35)
    P = PZ()
    P.caja(-4., 4., -2.6, 2.6, -.4, .1, 'p_losa')
    P.caja(-4., 4., -2.9, -2.4, 0, 3., 'g_muro1')
    for u0, u1, o0, o1 in ((-3.2, 3.2, 1.1, 1.45), (-3.2, 3.2, -1.45, -1.1), (-3.2, -2.85, -1.45, 1.45), (2.85, 3.2, -1.45, 1.45)):
        P.caja(u0, u1, o0, o1, .1, .85, 'g_sillar')
    P.cara([(-2.9, 1.1, .62), (2.9, 1.1, .62), (2.9, -1.1, .62), (-2.9, -1.1, .62)], 'agua')
    for u in (-3.7, 0, 3.7):
        P.caja(u - .13, u + .13, 2.1, 2.36, .1, 2.8, 'p_madera_o')
        for s in (-1, 1):
            if abs(u + s * .6) < 3.8:
                ec.viga(P, (u, 2.2), (u + s * .6, 2.75), 2.15, .1, .1, 'p_madera_o')
    P.caja(-4., 4., 2.1, 2.36, 2.75, 2.95, 'p_madera_o')
    ec.dos_aguas_lado(P, 8., 2.8, 2.95, 1.6, 2.4, .3, 'g_teja1', 'p_madera_o', 'p_madera_o')
    for u in (-1.6, 1.6):
        P.caja(u - .35, u + .35, -2.4, -2.25, .9, 1.9, 'g_sillar')
        P.tubo([(u, 2.3, 1.45), (u, 1.75, 1.4)], [.05, .05], 'fierro', 6)
        P.tubo([(u, 1.75, 1.38), (u, 1.45, 1.1), (u, 1.35, .62)], [.04, .05, .06], 'vidrio2', 5)
    ds.tendedero(P, (-3.6, -2.2, 2.5), (3.6, -2.2, 2.5), r)
    return P


# ---------------------------------------------------------------- 3. Calicanto: cal y tierra
def casa_cal(semilla, w, tipo, muro=None, muro2=None):
    """tipo: p plana, a de dos alturas, t con teja, j patio con portada, m portal de arcos, c con cúpula, h con horno"""
    r = R(semilla)
    P = PZ()
    k = muro if muro is not None else r.choice([0, 0, 1, 2, 3, 4, 5, 6, 7])
    m = f'c_muro{k}'
    col = r.choice(['c_azul', 'p_turq', 'c_verde', 'c_granate', 'p_madera', 'p_ocre'])
    E = dict(marco=r.choice(['p_madera', col, 'p_blanco']), hoja=col, postigo=col if r.random() < .5 else None, p_postigo=.6, sill=None, jamba=None if k in (0, 6) or r.random() < .5 else 'c_muro0',
             vw=.8, vh=1.05, flor=.25, hondo=.42, arco_p=r.choice(['recto', 'medio', 'medio']), arco_v=r.choice(['recto', 'recto', 'medio']))
    d = r.uniform(7.5, 9.5)
    n = max(2, round(w / 2.9))
    h = r.uniform(3.4, 3.9)

    def volumen(u0, u1, o, a, z0, z1, tipos, mm=m, vigas=True):
        P.caja(u0, u1, a, o, z0, z1, mm, sin='f')
        if z0 == 0:
            frente(P, r, u0, u1, 0, z1, o, tipos, mm, E)
        else:
            frente(P, r, u0, u1, z0, z1, o, tipos.replace('p', 'c'), mm, E)
        # Pretil de orillas gastadas
        g, y = .28, z1 + r.uniform(.45, .7)
        for q in ((u0, u1, o - g, o + .03), (u0, u1, a, a + g), (u0, u0 + g, a + g, o - g), (u1 - g, u1, a + g, o - g)):
            P.caja(*q, z1, y, mm, b=.09)
        if vigas:
            for i in range(int((u1 - u0) / .85)):
                u = u0 + .45 + .85 * i
                P.caja(u - .08, u + .08, o, o + .42, z1 - .3, z1 - .13, 'p_madera')
        for i in range(max(1, int((u1 - u0) / 5))):
            u = u0 + (u1 - u0) * (i + .5) / max(1, int((u1 - u0) / 5)) + .6
            P.caja(u - .1, u + .1, o, o + .5, z1 + .02, z1 + .14, 'p_barro')

    pu = r.randrange(n)
    t = ''.join('p' if i == pu else r.choice('vvn') for i in range(n))
    if tipo in 'pah':
        volumen(-w / 2, w / 2, 0, -d, 0, h, t)
        lados(P, r, w, d, 0, E, h=.9)
        if tipo == 'a':
            s = r.choice([-1, 1])
            a = w * r.uniform(.45, .62)
            u0, u1 = sorted((s * w / 2, s * (w / 2 - a)))
            volumen(u0 + .02, u1 - .02, -r.choice([0., .9, 2.]), -d + .05, h, h + 3., ''.join(r.choice('vn') for _ in range(max(1, round(a / 2.9)))), f'c_muro{muro2}' if muro2 is not None else m)
            v = -s * (w / 2 - (w - a) / 2)
            for i in range(6):
                P.caja(v - (w - a) / 2 + .2, v + (w - a) / 2 - .2, -1. - .7 * i, -.9 - .7 * i, h + 2.35, h + 2.45, 'p_madera')
            for q in (-1, 1):
                for o in (-.6, -4.6):
                    P.caja(v + q * ((w - a) / 2 - .4) - .07, v + q * ((w - a) / 2 - .4) + .07, o - .07, o + .07, h, h + 2.35, 'p_madera')
            hojitas(P, r, v, -2.4, h + 2.5, 1.5, 70, ['p_hoja', 'flor_m', 'flor_m'], (.15, .3), .2)
        else:
            # Cuarto de azotea y contrafuertes
            x = r.choice([-1, 1]) * w * .22
            P.caja(x - 1.5, x + 1.5, -d + .4, -d + 3.2, h, h + 2.4, m, b=.1)
            P.caja(x - .45, x + .45, -d + 3.2, -d + 3.25, h, h + 1.9, col)
            for s in (-1, 1):
                if r.random() < .7:
                    P.tronco((s * (w / 2 - .35) - .35, s * (w / 2 - .35) + .35, 0, .75), 0, (s * (w / 2 - .35) - .3, s * (w / 2 - .35) + .3, 0, .08), h * .8, m)
        if tipo == 'h':
            u = r.choice([-1, 1]) * (w / 2 - 1.3)
            P.torno(u, 1.1, [(1.05, 0), (1.05, .55), (1., .9), (.75, 1.4), (.4, 1.7), (0, 1.8)], 'c_barro', 16)
            P.caja(u - .3, u + .3, 1.6, 2.13, .55, 1.05, 'p_negro')
            for i in range(9):
                P.tubo([(u - 1.6 + .16 * (i % 5), -.4, .1 + .15 * (i // 5)), (u - 1.6 + .16 * (i % 5), -1.5, .1 + .15 * (i // 5))], [.075, .075], 'p_madera', 5)
    elif tipo == 't':
        P.caja(-w / 2, w / 2, -d, 0, 0, h, m, sin='f')
        frente(P, r, -w / 2, w / 2, 0, h, 0, t, m, E)
        P.caja(-w / 2 - .02, w / 2 + .02, 0, .05, 0, .8, r.choice(['c_muro3', 'c_muro7', 'c_muro2']), sin='a') if r.random() < 0 else None
        lados(P, r, w, d, 0, E, h=.9)
        teja = f'c_teja{r.randrange(3)}'
        if r.random() < .5:
            ec.dos_aguas_lado(P, w, d, h, 2.1, 0, .55, teja, m, 'p_madera')
        else:
            cuatro_aguas(P, w, d, h, 2.2, .5, teja, 'p_madera')
        for i in range(int(w / .8)):
            u = -w / 2 + .4 + .8 * i
            P.caja(u - .06, u + .06, 0, .5, h - .28, h - .12, 'p_madera')
        chimenea(P, r.choice([-1, 1]) * w * .3, -d * .55, h + .6, h + 2.9, m, g=.4)
        if r.random() < .6:
            macetas(P, r, [-w / 2 + .4, -w / 2 + 1., w / 2 - .5])
    elif tipo == 'j':
        # Barda con portada y la casa al fondo del patio
        a = 4.2
        volumen(-w / 2, w / 2, -a, -d - 2.5, 0, h, t)
        for q in ((-w / 2, -1.5, -.4, 0), (1.5, w / 2, -.4, 0), (-w / 2, -w / 2 + .35, -a, -.4), (w / 2 - .35, w / 2, -a, -.4)):
            P.caja(*q, 0, 2.3, m, b=.1)
        P.vano(-1.5, 1.5, 0, 3.4, .1, 0, 1.7, 0, 1.75, m, col, .3, 'medio')
        P.caja(-1.5, 1.5, -.55, .1, 0, 3.4, m, sin='f')
        ec.silueta(P, [(-1.7, 3.4), (1.7, 3.4), (1.1, 4.), (0, 4.35), (-1.1, 4.)], -.55, .14, m)
        copa(P, r, w * .27, -2.2, 3.4, 1.5, 90, ['p_hoja_o', 'p_hoja', 'p_hoja'], (.2, .36))
        P.torno(w * .27, -2.2, [(.17, 0), (.12, 2.6)], 'tronco', 7)
        enredadera(P, r, -w * .32, 1.6, 2.4, .04, 'flor_m', 90)
    elif tipo == 'm':
        # Portal de arcos para la plaza, con cuartos arriba
        q = max(2, round(w / 3.1))
        a = w / q
        for i in range(q):
            u = -w / 2 + a * i
            P.vano(u, u + a, 0, 4., 0, u + a / 2, a - .75, 0, 1.95, m, None, .5, 'medio', n=10)
            P.rosca(u + a / 2, a - .75, 1.95, 0, .16, .05, 'c_piedra' if k not in (1,) else 'c_muro0', 'medio', 10, zi=0)
            P.cara([(u, .5, 0), (u + .37, .5, 0), (u + .37, .5, 4), (u, .5, 4)], m), P.cara([(u + a - .37, .5, 0), (u + a, .5, 0), (u + a, .5, 4), (u + a - .37, .5, 4)], m)
        P.caja(-w / 2, w / 2, -d - 1., -2.8, 0, 4., m, sin='f')
        frente(P, r, -w / 2, w / 2, 0, 4., -2.8, ''.join('p' if i == q // 2 else r.choice('gv') for i in range(q)), m, E)
        P.cara([(-w / 2, 0, 3.95), (w / 2, 0, 3.95), (w / 2, 2.8, 3.95), (-w / 2, 2.8, 3.95)], 'p_madera')
        for i in range(int(w / 1.)):
            P.caja(-w / 2 + .5 + i - .08, -w / 2 + .5 + i + .08, -2.8, -.5, 3.75, 3.95, 'p_madera')
        for s in (-1, 1):
            P.cara([(s * w / 2, 0, 3.), (s * w / 2, 2.8, 3.), (s * w / 2, 2.8, 4.), (s * w / 2, 0, 4.)], m)
        P.caja(-w / 2, w / 2, -d - 1., 0, 4., 7.1, m, sin='f')
        frente(P, r, -w / 2, w / 2, 4., 7.1, 0, ''.join('c' if i % 2 == q % 2 else 'v' for i in range(q)), m, E)
        for i in range(q):
            if i % 2 == q % 2:
                ec.balcon(P, -w / 2 + a * i + .4, -w / 2 + a * (i + 1) - .4, 4.05, 0, .6, 'fierro', 'c_piedra')
        P.caja(-w / 2 - .1, w / 2 + .1, 0, .22, 7.1, 7.35, 'c_piedra')
        faldon(P, (-w / 2 - .1, -d / 2, 9.1), (w / 2 + .1, -d / 2, 9.1), (w / 2 + .1, .5, 7.3), (-w / 2 - .1, .5, 7.3), 'c_teja0'), faldon(P, (w / 2 + .1, -d / 2, 9.1), (-w / 2 - .1, -d / 2, 9.1), (-w / 2 - .1, -d - 1.4, 7.1), (w / 2 + .1, -d - 1.4, 7.1), 'c_teja0')
        for s in (-1, 1):
            P.cara([(s * w / 2, -.0, 7.1), (s * w / 2, d + 1., 7.1), (s * w / 2, d / 2, 9.05)], m)
    elif tipo == 'c':
        volumen(-w / 2, w / 2, 0, -d, 0, h, t)
        lados(P, r, w, d, 0, E, h=.9)
        x, q = r.choice([-1, 1]) * w * .17, 2.
        P.torno(x, -d * .5, [(q + .1, h), (q + .1, h + .9), (q + .2, h + .95), (q, h + 1.1)] + [(q * math.cos(a), h + 1.1 + q * .9 * math.sin(a)) for a in (.3, .6, .9, 1.2, 1.45)] + [(0, h + 1.1 + q * .92)], m if r.random() < .6 else 'c_mosaico', 20)
        P.torno(x, -d * .5, [(.12, h + 2.8), (.12, h + 3.2), (0, h + 3.5)], 'c_piedra', 6)
        e = escalera_lado(P, -w / 2 + .3 if x > 0 else w / 2 - .3, 1 if x > 0 else -1, 0, h * .0 + 1.2, m) if r.random() < .0 else 0
        enredadera(P, r, -x * 2, 1.4, 3.6, .04, 'flor_m')
    if tipo in 'pac' and r.random() < .5:
        ec.toldo(P, *((-w / 2 + .3, -w / 2 + 3.) if pu > 0 else (w / 2 - 3., w / 2 - .3)), 2.85, 0, 1.2, r.choice(['T1', 'T3', 'T4']), 'T2')
    if tipo in 'pah' and r.random() < .6:
        macetas(P, r, [r.uniform(-w / 2 + .5, w / 2 - .5) for _ in range(3)], .4)
    return chueca(P, r, .8)


def pozo():
    r = R(41)
    P = PZ()
    P.torno(0, 0, [(2.6, -.3), (2.6, .16), (1.5, .17)], 'c_piedra', 16)
    P.torno(0, 0, [(1.25, .1), (1.2, .95), (1.38, 1.), (1.38, 1.14), (.92, 1.14), (.92, .3)], 'c_muro0', 18)
    P.torno(0, 0, [(.95, .35), (0, .35)], 'agua', 14)
    for s in (-1, 1):
        P.caja(s * 1.15 - .2, s * 1.15 + .2, -.22, .22, 1.1, 3.1, 'c_muro0')
    P.caja(-1.5, 1.5, -.16, .16, 3.05, 3.3, 'p_madera')
    ec.dos_aguas_lado(P, 3., .75, 3.3, .8, .75, .25, 'c_teja0', 'c_muro0', 'p_madera')
    P.torno(0, 0, [(0, 0), (0, .01)], 'fierro', 4)
    P.tubo([(-.9, 0, 2.6), (.9, 0, 2.6)], [.09, .09], 'p_madera', 8)
    P.tubo([(0, 0, 2.6), (0, 0, 1.55)], [.02, .02], 'p_crema', 4)
    P.torno(0, 0, [(.13, 1.2), (.19, 1.55), (.17, 1.56)], 'p_madera_o', 10)
    P.torno(.95, 1.45, [(.2, .16), (.3, .45), (.16, .7), (.2, .78)], 'p_barro', 10), P.torno(1.5, 1.15, [(.16, .16), (.24, .4), (.12, .6), (.15, .66)], 'c_azul', 10)
    return P


def noria_base():
    """Noria de sangre: andén redondo, estanque y canal. La rueda y el burro van aparte"""
    r = R(43)
    P = PZ()
    P.torno(0, 0, [(6., -2.), (6., .55), (5.7, .6), (1.6, .6)], 'c_piedra', 24)
    P.torno(0, 0, [(6., .5), (6., .9), (5.6, .9), (5.6, .6)], 'c_muro0', 24)
    P.caja(-1.3, 1.3, -2.6, 2.6, .6, .95, 'c_piedra')
    P.cara([(-.9, 2.3, .97), (.9, 2.3, .97), (.9, -2.3, .97), (-.9, -2.3, .97)], 'p_negro')
    for s in (-1, 1):
        P.caja(s * 1.25 - .22, s * 1.25 + .22, -.3, .3, .9, 3.3, 'c_muro0')
    P.caja(-1.9, 1.9, -.14, .14, 3.3, 3.6, 'p_madera_o')
    # Alberca donde cae el agua
    for q in ((5.2, 5.6, -3.4, 3.4), (11.4, 11.8, -3.4, 3.4), (5.6, 11.4, 3., 3.4), (5.6, 11.4, -3.4, -3.)):
        P.caja(*q, -2., 1.0, 'c_piedra'), P.caja(q[0] - .06, q[1] + .06, q[2] - .06, q[3] + .06, 1., 1.15, 'c_muro0')
    P.cara([(5.6, 3., .85), (11.4, 3., .85), (11.4, -3., .85), (5.6, -3., .85)], 'agua')
    P.caja(1.2, 5.3, -.3, .3, 1.5, 1.62, 'p_madera')
    for s in (-.3, .22):
        P.caja(1.2, 5.3, s, s + .08, 1.62, 1.85, 'p_madera')
    P.caja(3.2, 3.4, -.1, .1, .6, 1.5, 'p_madera_o')
    macetas(P, r, [5.4, 11.6], 3.7)
    return P


def noria_rueda():
    P = rueda(2.1, .9, 12)
    for k in range(12):
        a = TAU * (k + .5) / 12
        P.torno(2.1 * math.cos(a), 0, [(.1, 2.1 * math.sin(a) - .22), (.2, 2.1 * math.sin(a)), (.12, 2.1 * math.sin(a) + .22)], 'p_barro', 7)
    return P


def noria_brazo():
    """Palo que da vueltas, con el burro en la punta"""
    P = PZ()
    P.tubo([(0, 0, .1), (0, 0, 2.6)], [.2, .16], 'p_madera_o', 8)
    P.tubo([(-1.2, 0, 1.5), (4.3, 0, 1.25)], [.09, .07], 'p_madera', 6)
    mueve(P, cuadrupedo(2, .92, orejas=.34), 4.2, .4, 0, 180)
    return P


def palomar():
    r = R(45)
    P = PZ()
    q = 3.4
    P.torno(0, 0, [(q + .3, -.4), (q + .2, 1.), (q, 1.2), (q - .12, 8.2), (q + .3, 8.45), (q + .3, 8.7), (q - .1, 8.8)], 'c_muro0', 24)
    P.torno(0, 0, [(q + .45, 8.65), (q * .5, 10.6), (q * .45, 10.7)], 'c_teja2', 24)
    P.torno(0, 0, [(1.35, 10.5), (1.35, 11.9), (1.6, 12.), (1.6, 12.15)], 'c_muro0', 12)
    P.torno(0, 0, [(1.75, 12.1), (.05, 13.6)], 'c_teja2', 12)
    # Nidos en hileras, con su repisa
    for f in range(7):
        z = 3.1 + .72 * f
        rad = q - .12 * (z - 1.2) / 7. + .02
        P.torno(0, 0, [(rad, z - .16), (rad + .1, z - .14), (rad + .1, z - .08), (rad, z - .06)], 'c_piedra', 24) if f % 2 == 0 else None
        for k in range(22):
            a = TAU * (k + .5 * (f % 2)) / 22
            c, s = math.cos(a), math.sin(a)
            P.cara([(c * (rad + .03) - s * u, -(s * (rad + .03) + c * u), z + v) for u, v in ((-.13, 0), (.13, 0), (.13, .22), (0, .36), (-.13, .22))], 'p_negro')
    for k in range(6):
        a = TAU * k / 6
        c, s = math.cos(a) * 1.38, math.sin(a) * 1.38
        P.cara([(c - math.sin(a) * u, -(s + math.cos(a) * u), z) for u, z in ((-.25, 10.9), (.25, 10.9), (.25, 11.6), (-.25, 11.6))], 'p_negro')
    P.caja(-.6, .6, q - .6, q + .28, 0, 2.2, 'c_muro0'), P.caja(-.42, .42, q + .28, q + .32, 0, 1.95, 'c_azul')
    for _ in range(16):
        a, z = r.uniform(0, TAU), r.choice([8.78, 10.72, 12.17])
        rad = {8.78: q + .2, 10.72: 1.75, 12.17: 1.6}[z]
        paloma(P, rad * math.cos(a), rad * math.sin(a), z, r.uniform(0, 360), r)
    return P


def paloma(P, u, o, z, g, r):
    Q = PZ()
    m = r.choice(['p_blanco', 'p_blanco', 'p_pelo3', 'g_jamba'])
    Q.tubo([(0, .2, .12), (0, .06, .1), (0, -.08, .14), (0, -.12, .26)], [.02, .08, .07, .04], m, 5)
    mueve(P, Q, u, o, z, g)


def capilla():
    """Capilla de Calicanto: espadaña con tres campanas"""
    r = R(47)
    P = PZ()
    m = 'c_muro0'
    w, d, h = 8., 16., 5.6
    P.caja(-w / 2, w / 2, -d, -.4, 0, h, m, sin='f')
    P.vano(-w / 2 - .4, w / 2 + .4, 0, h, 0, 0, 1.9, 0, 2.3, m, 'c_azul', .5, 'medio')
    P.rosca(0, 1.9, 2.3, 0, .38, .1, 'c_piedra', 'medio', 12, zi=0)
    ec.silueta(P, [(-w / 2 - .4, h), (w / 2 + .4, h), (w / 2 + .4, h + .6), (3.2, h + 1.1), (2.7, h + 1.6), (2.7, h + 4.4), (2.2, h + 4.9), (1.2, h + 5.2), (0, h + 6.6), (-1.2, h + 5.2), (-2.2, h + 4.9), (-2.7, h + 4.4), (-2.7, h + 1.6), (-3.2, h + 1.1), (-w / 2 - .4, h + .6)], -.7, 0, m, 'c_piedra')
    P.caja(-w / 2 - .4, w / 2 + .4, -.7, 0, 0, h, m, sin='f')
    for u, z, g in ((-1.4, h + 2., .55), (1.4, h + 2., .55), (0, h + 3.9, .45)):
        for o in (.03, -.73):
            P.cara([(u - g, -o, z), (u + g, -o, z), (u + g, -o, z + 1.2)] + [(u + g * math.cos(a), -o, z + 1.2 + g * math.sin(a)) for a in (.8, 1.57, 2.34)] + [(u - g, -o, z + 1.2)], 'c_azul' if o > 0 else 'p_negro')
        P.torno(u, .12, [(g * .7, z + .2), (g * .6, z + .5), (g * .35, z + 1.), (0, z + 1.1)], 'L_cobrizo', 10)
    P.caja(-w / 2 - .45, w / 2 + .45, 0, .16, h - .1, h + .1, 'c_piedra')
    P.cara([(.55 * math.cos(TAU * i / 14), -.06, 4.7 + .55 * math.sin(TAU * i / 14)) for i in range(14)], 'vidrio_luz')
    P.torno(0, -d * .62, [(2.9, h), (2.9, h + 1.1), (3.05, h + 1.2), (2.8, h + 1.4)] + [(2.8 * math.cos(a), h + 1.4 + 2.7 * math.sin(a)) for a in (.3, .6, .9, 1.2, 1.45)] + [(0, h + 4.15)], 'c_mosaico', 22)
    P.torno(0, -d * .62, [(.5, h + 3.9), (.5, h + 4.9), (.62, h + 5.), (0, h + 5.7)], 'c_muro0', 8)
    for s in (-1, 1):
        for o in (-3., -7., -11.):
            P.tronco(tuple(sorted((s * w / 2, s * (w / 2 + 1.)))) + (o - .5, o + .5), 0, tuple(sorted((s * w / 2, s * (w / 2 + .15)))) + (o - .5, o + .5), 4.4, m)
        Q = PZ()
        for u in (-3., 1., 5.):
            vplana(Q, r, u, 3., .6, 1.2, 'c_piedra', luz=.6)
        mueve(P, Q, s * w / 2, -d / 2, 0, 90 * s)
    P.caja(-.05, .05, -.4, -.3, h + 6.6, h + 7.8, 'fierro'), P.caja(-.35, .35, -.4, -.3, h + 7.2, h + 7.3, 'fierro')
    escalones(P, -1.8, 1.8, 0, 2, 'c_piedra', .14, .4)
    return P


# ---------------------------------------------------------------- 4. Vuelta del Viento: colores
def casa_color(semilla, w, tipo, muro, zoc=None):
    """tipo: b baja con alero de teja, f fachada con frontón, d dos pisos con corredor, z de lámina con portal, e esquina con toldo"""
    r = R(semilla)
    P = PZ()
    m = f'v_muro{muro}'
    zo = f'v_zoc{zoc if zoc is not None else r.randrange(6)}'
    claro = 'p_blanco' if muro not in (8, 11) else r.choice(['p_turq', 'p_rojo', 'p_azul'])
    E = dict(marco=claro, hoja=r.choice(['p_verde', 'p_rojo', 'p_azul', 'p_ocre', 'p_turq', 'p_blanco'] if muro not in (8, 11) else ['p_turq', 'p_rojo', 'p_azul']), postigo=None, sill=claro, jamba=claro, vw=1., vh=1.6, flor=.35, hondo=.2, arco_p='recto')
    if tipo == 'z':
        E['postigo'], E['jamba'] = r.choice(['p_blanco', 'p_verde', 'p_turq', 'p_ocre']), None
    d = r.uniform(7.5, 9.5)
    n = max(2, round(w / 2.5))
    pu = r.randrange(n)
    h = r.uniform(3.5, 4.1)

    def zocalo(o=0., z=.95):
        a = w / n
        for i in range(n):
            if i == pu:
                continue
            P.caja(-w / 2 + a * i - (.02 if i == 0 else 0), -w / 2 + a * (i + 1) + (.02 if i == n - 1 else 0), o, o + .05, 0, z - .1, zo, sin='a')
        P.caja(-w / 2 - .03, w / 2 + .03, -d - .03, -.01, 0, z - .1, zo, sin='ft')

    t = ''.join('p' if i == pu else r.choice('vvc') for i in range(n))
    if tipo in 'bf':
        P.caja(-w / 2, w / 2, -d, 0, 0, h, m, sin='f')
        frente(P, r, -w / 2, w / 2, 0, h, 0, t.replace('c', 'v'), m, E)
        zocalo()
        lados(P, r, w, d, 0, E, h=1.3)
        teja = f'v_teja{r.randrange(2)}'
        if tipo == 'b':
            ec.dos_aguas_lado(P, w, d, h, r.uniform(1.9, 2.5), 0, .7, teja, m, 'p_madera')
            for i in range(int(w / .7)):
                u = -w / 2 + .35 + .7 * i
                P.caja(u - .05, u + .05, 0, .6, h - .25, h - .12, 'p_madera')
            for u in (-w / 2, w / 2):
                P.caja(u - .22 if u > 0 else u - .03, u + .03 if u > 0 else u + .22, 0, .07, .85, h - .02, claro, sin='a')
        else:
            q = r.choice('ceo')
            y = 1.5 if q != 'o' else 1.1
            if q == 'c':
                pts = [(-w / 2, h), (w / 2, h), (w / 2, h + .7), (w * .3, h + .8), (w * .22, h + 1.4), (w * .1, h + 2.), (0, h + 2.15), (-w * .1, h + 2.), (-w * .22, h + 1.4), (-w * .3, h + .8), (-w / 2, h + .7)]
            elif q == 'e':
                pts = [(-w / 2, h), (w / 2, h), (w / 2, h + .8), (w * .28, h + .8), (w * .28, h + 1.5), (w * .12, h + 1.5), (w * .12, h + 2.1), (-w * .12, h + 2.1), (-w * .12, h + 1.5), (-w * .28, h + 1.5), (-w * .28, h + .8), (-w / 2, h + .8)]
            else:
                pts = [(-w / 2, h), (w / 2, h), (w / 2, h + y), (-w / 2, h + y)]
            ec.silueta(P, pts, -.3, .02, m, claro)
            P.caja(-w / 2 - .08, w / 2 + .08, .0, .2, h - .1, h + .12, claro)
            if q == 'o':
                P.caja(-w / 2 - .08, w / 2 + .08, -.32, .2, h + y, h + y + .18, claro)
                for i in range(int(w / 1.1)):
                    u = -w / 2 + .55 + 1.1 * i
                    P.cara([(u + .3 * a, -.04, h + .62 + .3 * b) for a, b in ((0, -1), (1, 0), (0, 1), (-1, 0))], claro)
            else:
                P.cara([(.38 * math.cos(TAU * i / 12), -.05, h + 1.25 + .38 * math.sin(TAU * i / 12)) for i in range(12)], claro)
            faldon(P, (-w / 2, -.3, h + .55), (w / 2, -.3, h + .55), (w / 2, -d - .3, h - .05), (-w / 2, -d - .3, h - .05), teja)
            for s in (-1, 1):
                P.cara([(s * w / 2, .3, h), (s * w / 2, d, h), (s * w / 2, .3, h + .55)], m)
        if r.random() < .5:
            u = -w / 2 + w / n * (pu + .5)
            for s in (-1, 1):
                P.caja(u + s * 1. - .06, u + s * 1. + .06, 0, .16, 1.7, 2.1, 'fierro')
    elif tipo in 'de':
        h = 3.4
        P.caja(-w / 2, w / 2, -d, 0, 0, h, m, sin='f')
        if tipo == 'e':
            E['vw'] = 1.3
            frente(P, r, -w / 2, w / 2, 0, h, 0, ''.join('p' if i == pu else 'g' for i in range(n)), m, E)
            ec.toldo(P, -w / 2 + .2, w / 2 - .2, 3.2, 0, 1.4, r.choice(['T1', 'T3', 'T4', 'T5', 'T7']), 'T2')
        else:
            frente(P, r, -w / 2, w / 2, 0, h, 0, t.replace('c', 'v'), m, E)
        zocalo(z=.85)
        lados(P, r, w, d, 0, E, h=1.2)
        P.caja(-w / 2, w / 2, -d, 0, h, h + 3.1, m, sin='f')
        frente(P, r, -w / 2, w / 2, h, h + 3.1, 0, ''.join('c' if tipo == 'd' or i == n // 2 else 'v' for i in range(n)), m, dict(E, postigo=E['hoja'] if E['hoja'] != claro else 'p_verde', p_postigo=1., jamba=None))
        lados(P, r, w, d, h, E, h=1.2)
        if tipo == 'd':
            balcon_madera(P, -w / 2, w / 2, h, 0, 1.25, claro, r.random() < .5, 2.65)
            faldon(P, (-w / 2 - .2, 0, h + 3.25), (w / 2 + .2, 0, h + 3.25), (w / 2 + .2, 1.55, h + 2.7), (-w / 2 - .2, 1.55, h + 2.7), f'v_lamina{r.randrange(4)}', claro)
            for k in range(3):
                florero(P, r, -w / 2 + w * (k + .5) / 3, h + 1.15, .8, 1.25, r.choice(FLOR))
        else:
            ec.balcon(P, -w / 2 + w / n * (n // 2) + .1, -w / 2 + w / n * (n // 2 + 1) - .1, h + .02, 0, .8, 'fierro', claro)
            P.caja(-w / 2 - .06, w / 2 + .06, 0, .14, h - .08, h + .08, claro)
        if r.random() < .5:
            cuatro_aguas(P, w, d, h + 3.1, 2.1, .5, f'v_teja{r.randrange(2)}', claro)
        else:
            ec.dos_aguas_lado(P, w, d, h + 3.1, 2.2, 0, .5, f'v_lamina{r.randrange(4)}', m, claro)
    elif tipo == 'z':
        # Caribeña: hastial de lámina y portal calado
        h = 3.3
        P.caja(-w / 2, w / 2, -d, 0, 0, .55, zo)
        P.caja(-w / 2, w / 2, -d, 0, .5, h + .4, m, sin='f')
        Q = PZ()
        frente(Q, r, -w / 2, w / 2, 0, h - .1, 0, t, m, dict(E, vh=1.3))
        mueve(P, Q, 0, 0, .5)
        lados(P, r, w, d, .5, E, h=1.2)
        lam = f'v_lamina{r.randrange(4)}'
        alto = w * .45
        ec.dos_aguas_frente(P, w, d, h + .4, alto, 0, .5, lam, m, claro)
        vplana(P, r, 0, h + .4 + alto * .3, .7, .8, claro, 0)
        # Encaje del hastial
        for s in (-1, 1):
            for k in range(7):
                a, b = .08 + .13 * k, .08 + .13 * (k + 1)
                p = lambda q: (s * (w / 2 + .4) * q, h + .4 + alto - (alto + .5 * alto / (w / 2)) * q)
                x0, z0 = p(a)
                x1, z1 = p(b)
                P.cara([(x0, -.49, z0 - .1), (x1, -.49, z1 - .1), ((x0 + x1) / 2, -.49, (z0 + z1) / 2 - .5)], claro)
        porche(P, r, -w / 2, w / 2, h + .3, 0, 2., claro, lam, zo, baja=.35, entrada=-w / 2 + w / n * (pu + .5), fleco=claro, alto_piso=.5, paso=2.1)
        u = -w / 2 + w / n * (pu + .5)
        Q = PZ()
        escalones(Q, u - .7, u + .7, 2., 2, zo, .22)
        mueve(P, Q)
    if r.random() < .3:
        enredadera(P, r, r.choice([-1, 1]) * w * .4, 1.3, 3.4, .06, 'flor_m')
    if tipo in 'bfe' and r.random() < .55:
        macetas(P, r, [r.uniform(-w / 2 + .4, w / 2 - .4) for _ in range(2)], .35)
    return P


def kiosco():
    P = PZ()
    r = R(51)
    P.torno(0, 0, [(4.3, -.4), (4.3, 1.), (4.5, 1.02), (4.5, 1.18), (0, 1.18)], 'v_muro2', 8, giro=TAU / 16, liso=False)
    P.torno(0, 0, [(4.35, .0), (4.36, .45)], 'v_zoc0', 8, giro=TAU / 16, liso=False)
    for k in range(8):
        a = TAU * k / 8 + TAU / 16
        x, o = 4.05 * math.sin(a), 4.05 * math.cos(a)
        P.torno(x, o, [(.16, 1.18), (.1, 1.5), (.075, 1.6), (.075, 4.), (.16, 4.15)], 'p_blanco', 8)
        b = a + TAU / 8
        x1, o1 = 4.05 * math.sin(b), 4.05 * math.cos(b)
        Q = PZ()
        L = math.hypot(x1 - x, o1 - o)
        # Encaje de fierro entre columnas y barandal, menos en la entrada
        for q in range(9):
            u0, u1 = -L / 2 + L * q / 9, -L / 2 + L * (q + 1) / 9
            Q.cara([(u0, 0, 4.15), (u1, 0, 4.15), ((u0 + u1) / 2, 0, 3.8 - .28 * abs(q - 4) / 4)], 'p_blanco')
        Q.caja(-L / 2, L / 2, -.05, .05, 4.1, 4.25, 'p_blanco')
        if k != 7:
            baranda(Q, -L / 2, L / 2, 1.18, 0, 'p_blanco', .9, .22)
        m = (a + b) / 2
        mueve(P, Q, 4.05 * math.cos(TAU / 16) * math.sin(m), 4.05 * math.cos(TAU / 16) * math.cos(m), 0, math.degrees(m))
    for k in range(8):
        a, b = TAU * k / 8 + TAU / 16, TAU * (k + 1) / 8 + TAU / 16
        q = lambda R0, z, t: (R0 * math.sin(t), -R0 * math.cos(t), z)
        m = 'v_lamina2' if k % 2 else 'p_blanco'
        P.cara([q(4.9, 4.15, a), q(4.9, 4.15, b), q(2.2, 5.5, b), q(2.2, 5.5, a)], m)
        P.cara([q(2.2, 5.5, a), q(2.2, 5.5, b), q(.5, 7., b), q(.5, 7., a)], m)
    P.torno(0, 0, [(.5, 7.), (.65, 7.1), (.4, 7.5), (.1, 7.9), (.22, 8.1), (0, 8.7)], 'L_oro', 8)
    P.torno(0, 0, [(4.8, 4.14), (0, 4.6)], 'p_blanco', 8, giro=TAU / 16, liso=False)
    Q = PZ()
    for k in range(5):
        Q.caja(-1.2, 1.2, 0, .3 * (5 - k), .235 * k, .235 * (k + 1), 'p_losa', sin='a')
    mueve(P, Q, 0, 4.1)
    # Atriles y sillas de la banda
    for k in range(5):
        a = 2.2 + .45 * k
        P.caja(1.9 * math.sin(a) - .2, 1.9 * math.sin(a) + .2, 1.9 * math.cos(a) - .2, 1.9 * math.cos(a) + .2, 1.18, 1.62, 'p_madera')
    return P


def estacion():
    """Estación de camiones: andén con marquesina, reloj y taquilla"""
    r = R(53)
    P = PZ()
    m, b = 'v_muro9', 'p_blanco'
    E = dict(marco='p_rojo', hoja='p_rojo', postigo=None, sill=b, jamba=b, vw=1.4, vh=1.5, flor=.0, hondo=.2)
    w, d, h = 17., 8., 4.2
    P.caja(-w / 2, w / 2, -d, 0, 0, h, m, sin='f')
    frente(P, r, -w / 2, w / 2, 0, h, 0, 'vgPgv.', m, E)
    lados(P, r, w, d, 0, E, h=1.4)
    P.caja(-w / 2 - .03, w / 2 + .03, -d, .04, 0, .5, 'v_zoc1', sin='f')
    P.caja(-w / 2 - .2, w / 2 + .2, -d - .2, .2, h, h + .3, b)
    P.caja(-w / 2, w / 2, -d, 0, h + .3, h + 1., m)
    P.caja(-w / 2 - .1, w / 2 + .1, -d - .1, .1, h + 1., h + 1.15, b)
    # Torre del reloj
    x = w / 2 - 1.9
    P.caja(x - 1.6, x + 1.6, -3., .35, 0, 8.6, m)
    P.caja(x - 1.8, x + 1.8, -3.2, .55, 8.6, 8.9, b)
    P.tronco((x - 1.7, x + 1.7, -3.1, .45), 8.9, (x - .1, x + .1, -1.4, -1.2), 11., 'v_teja0')
    for a0, m0, o0 in ((1.05, b, .38), (.9, 'L_caratula', .42)):
        P.cara([(x + a0 * math.cos(TAU * i / 20), -o0, 7.1 + a0 * math.sin(TAU * i / 20)) for i in range(20)], m0)
    ec.viga(P, (x, 7.1), (x + .1, 7.75), .42, .08, .03, 'p_negro'), ec.viga(P, (x, 7.1), (x - .42, 6.9), .42, .1, .03, 'p_negro')
    for k in range(3):
        P.caja(x - 1.62, x + 1.62, .33, .4, 4.9 + .22 * k, 5. + .22 * k, 'p_rojo')
    # Marquesina
    P.caja(-w / 2 - .6, w / 2 - 3.6, .02, 4.4, 3.55, 3.8, b)
    P.caja(-w / 2 - .62, w / 2 - 3.58, 4.38, 4.46, 3.5, 3.95, 'p_rojo')
    for k in range(4):
        u = -w / 2 + .6 + 3.9 * k
        P.torno(u, 3.4, [(.24, 0), (.12, .3), (.1, 2.9), (.45, 3.55)], b, 10)
    P.caja(-w / 2 - .6, w / 2 + .3, .02, 4.7, -.3, .16, 'p_losa')
    for u in (-6.6, -3.3, 2.):
        banca_(P, u, .55, 0, .16)
    P.caja(-1.3, -.7, 4.0, 4.1, 2.6, 3.2, 'p_azul')
    for k in range(3):
        P.caja(3.6 + .5 * k, 4.0 + .5 * k, .6, 1., .16, .55 + .15 * (k % 2), ('p_madera_c', 'p_rojo', 'p_verde')[k])
    return P


def banca_(P, u, o, g, z=0.):
    Q = PZ()
    for x in (-.75, .75):
        Q.caja(x - .04, x + .04, -.22, .22, 0, .42, 'fierro'), Q.caja(x - .04, x + .04, -.26, -.2, .42, .92, 'fierro')
    for k in range(3):
        Q.caja(-.95, .95, -.2 + .15 * k, -.09 + .15 * k, .42, .46, 'p_madera_c')
    for k in range(2):
        Q.caja(-.95, .95, -.21, -.17, .58 + .18 * k, .7 + .18 * k, 'p_madera_c')
    mueve(P, Q, u, o, z, g)


def camion(color='v_muro1', franja='p_crema'):
    """Camión de pasaje de los de antes, con parrilla de equipaje"""
    r = R(55)
    P = PZ()
    L = 4.4
    for z0, z1, a, m in ((.45, 1.25, 1.18, color), (1.25, 1.45, 1.2, franja), (2.25, 2.7, 1.17, color)):
        P.caja(-L, L, -a, a, z0, z1, m)
    P.caja(-L + .1, L - .1, -1.1, 1.1, 1.45, 2.25, 'vidrio')
    for k in range(8):
        u = -L + .06 + (2 * L - .12) * k / 7
        P.caja(u - .08, u + .08, -1.16, 1.16, 1.45, 2.25, color)
    P.tronco((-L, L, -1.17, 1.17), 2.7, (-L + .4, L - .4, -.85, .85), 2.95, franja)
    # Trompa
    P.tronco((L, L + 1.5, -.95, .95), .5, (L, L + 1.4, -.8, .8), 1.45, color)
    P.caja(L + 1.45, L + 1.52, -.6, .6, .65, 1.25, 'f_silo')
    for s in (-1, 1):
        P.tubo([(L + 1.35, s * .78, 1.12), (L + 1.6, s * .78, 1.12)], [.17, .19], 'f_silo', 10)
        P.caja(L + 1.6, L + 1.62, s * .78 - .13, s * .78 + .13, 1., 1.25, 'L_caratula')
        for u in (-2.6, L + .6):
            P.tubo([(u, s * 1.22, .48), (u, s * .85, .48)], [.48, .48], 'p_negro', 14)
            P.tubo([(u, s * 1.24, .48), (u, s * 1.2, .48)], [.2, .2], 'f_silo', 8)
    P.caja(L + 1.5, L + 1.68, -1.15, 1.15, .38, .55, 'f_silo'), P.caja(-L - .18, -L, -1.15, 1.15, .38, .55, 'f_silo')
    P.caja(L - 1.1, L - .3, 1.15, 1.22, .5, 2.2, franja)
    for q in ((-3.6, 1.4, .8, .84), (-3.6, 1.4, -.84, -.8), (-3.6, -3.56, -.8, .8), (1.36, 1.4, -.8, .8)):
        P.caja(*q, 3.1, 3.16, 'fierro')
    for k in range(5):
        u = -3.1 + 1. * k
        P.caja(u, u + r.uniform(.6, .85), r.uniform(-.7, -.3), r.uniform(.2, .7), 2.95, 2.95 + r.uniform(.3, .6), r.choice(['p_madera_c', 'p_rojo', 'p_verde', 'p_crema', 'p_barro']))
    return P


def molino_viento(k):
    """Torre blanca de molino; las aspas van aparte"""
    r = R(60 + k)
    P = PZ()
    m = ('c_muro0', 'g_muro4', 'v_muro8')[k]
    H, q = (10.5, 12., 9.5)[k], (3.5, 3.7, 3.3)[k]
    P.torno(0, 0, [(q + .15, -.5), (q + .1, .9), (q, 1.), (q * .72, H), (q * .72 + .3, H + .05), (q * .72 + .3, H + .3)], m, 22)
    P.torno(0, 0, [(q * .72 + .45, H + .28), (q * .55, H + 1.9), (.15, H + 3.4), (0, H + 3.6)], ('r_teja0', 'g_teja1', 'v_lamina2')[k], 22)
    P.torno(0, 0, [(q + .16, 0), (q + .14, .85)], ('v_zoc1', 'g_sillar', 'v_zoc0')[k], 22)
    for z, a in ((3.6, .5), (3.6, 2.6), (6.6, 1.57), (6.6, 4.), (H - 1.6, .7), (H - 1.6, 2.5)):
        rad = q + (q * .72 - q) * (z + .5 - 1.) / (H - 1.) + .03
        for g, mm, e in ((.42, 'p_blanco' if k else 'p_azul', 0), (.3, 'vidrio', .05)):
            c, s = math.cos(a), math.sin(a)
            P.cara([(c * (rad + e) - s * u, -(s * (rad + e) + c * u), zz) for u, zz in ((-g, z - (g > .4) * .1), (g, z - (g > .4) * .1), (g, z + .95 + (g > .4) * .1), (-g, z + .95 + (g > .4) * .1))], mm)
    P.caja(-.8, .8, q - .8, q + .25, 0, 2.5, m), P.caja(-.55, .55, q + .25, q + .3, 0, 2.15, ('p_azul', 'p_rojo', 'p_verde')[k])
    escalones(P, -.8, .8, q + .25, 2, 'p_losa', .16)
    # Eje y palo de cola para girar el gorro
    P.tubo([(0, 1., H + 1.2), (0, -q * .72 - 1.1, H + 1.35)], [.28, .24], 'p_madera_o', 8)
    P.tubo([(0, q * .7, H + .8), (0, q * 1.7, 1.2)], [.12, .09], 'p_madera', 6)
    return P


def aspas(L=6.6, tela='p_tela4'):
    """Cuatro aspas de celosía con su lona; giran sobre o"""
    P = PZ()
    m = 'p_madera_o'
    for k in range(4):
        Q = PZ()
        Q.caja(-.09, .09, -.09, .09, 0, L, m)
        for q in (.35, 1.45):
            Q.caja(q - .04, q + .04, -.04, .04, 1.1, L, m)
        for j in range(9):
            z = 1.1 + (L - 1.1) * j / 8
            Q.caja(-.1, 1.5, -.03, .03, z - .03, z + .03, m)
        Q.cara([(.12, -.05, 1.3), (1.4, -.12, 1.3), (1.4, -.12, L - .1), (.12, -.05, L - .1)], tela)
        c, s = math.cos(TAU * k / 4), math.sin(TAU * k / 4)
        Q.v = [(x * c + z * s, y, z * c - x * s) for x, y, z in Q.v]
        mueve(P, Q)
    P.tubo([(0, .3, 0), (0, -.35, 0)], [.36, .3], m, 10)
    return P


def papalote():
    """Torre de fierro del papalote que saca agua, con su tanque"""
    P = PZ()
    H = 9.
    for a in (-1, 1):
        for b in (-1, 1):
            P.tubo([(a * 1.2, b * 1.2, -.3), (a * .2, b * .2, H)], [.06, .05], 'fierro', 5)
    for k in range(5):
        z0, z1 = H * k / 5, H * (k + 1) / 5
        q0, q1 = 1.2 - k / 5, 1.2 - (k + 1) / 5
        for g in (0, 90, 180, 270):
            Q = PZ()
            ec.viga(Q, (-q0, z0), (q1, z1), 0, .05, .04, 'fierro'), ec.viga(Q, (-q1, z1), (q1, z1), 0, .06, .04, 'fierro')
            mueve(P, Q, q1 * math.sin(math.radians(g)), q1 * math.cos(math.radians(g)), 0, g)
    P.torno(2.9, -.6, [(1.35, -.3), (1.35, 1.5), (1.42, 1.5), (1.42, 1.6), (1.25, 1.6), (1.25, 1.35)], 'f_oxido', 18)
    P.torno(2.9, -.6, [(1.28, 1.35), (0, 1.35)], 'agua', 14)
    P.tubo([(0, 0, .2), (0, 0, H - .2)], [.04, .04], 'f_silo', 5), P.tubo([(0, 0, 1.75), (2., .4, 1.75)], [.04, .04], 'f_silo', 5)
    P.tubo([(0, .2, H + .1), (0, 2., H + .1)], [.05, .04], 'fierro', 5)
    P.cara([(0, 1.6, H + .15), (0, 2.8, H + .8), (0, 2.8, H - .6), (0, 1.6, H + .0)], 'v_lamina2')
    return P


def rehilete():
    P = PZ()
    for k in range(14):
        a = TAU * k / 14
        c, s = math.cos(a), math.sin(a)
        P.cara([(.4 * c - .06 * s, -.05, .4 * s + .06 * c), (1.5 * c - .22 * s, -.12, 1.5 * s + .22 * c), (1.5 * c + .2 * s, .08, 1.5 * s - .2 * c), (.4 * c + .06 * s, .03, .4 * s - .06 * c)], 'f_silo' if k % 7 else 'p_rojo')
    P.tubo([(0, .3, 0), (0, -.15, 0)], [.13, .1], 'fierro', 8)
    return P


# ---------------------------------------------------------------- granjas
def casa_campo(semilla, w, tipo, color):
    """tipo: g de dos pisos con portal alrededor, r de una planta larga, i inglesa en ele, m cabaña de lámina"""
    r = R(semilla)
    P = PZ()
    m = f'f_tabla{color}'
    b = 'p_blanco' if color else r.choice(['p_verde', 'p_azul'])
    E = dict(marco='p_blanco', hoja=r.choice(['p_rojo', 'p_verde', 'p_azul', 'p_ocre']), postigo=r.choice(['p_verde', 'p_rojo', 'p_azul', 'p_negro']), sill='p_blanco', vw=.95, vh=1.4, flor=.3, hondo=.15)
    teja = r.choice(['r_teja1', 'r_teja4', 'v_lamina2', 'v_lamina1', 'r_teja0'])
    d = 8.5
    n = max(3, round(w / 2.6))
    pu = n // 2
    t = ''.join('p' if i == pu else 'v' for i in range(n))
    z = 3.1
    P.caja(-w / 2 - .05, w / 2 + .05, -d - .05, .05, 0, .4, 'p_piedra')
    P.caja(-w / 2, w / 2, -d, 0, .35, z, m, sin='f')
    frente(P, r, -w / 2, w / 2, 0, z, 0, t, m, E)
    lados(P, r, w, d, .1, E, h=1.3)
    for u in (-w / 2, w / 2):
        P.caja(u - .1, u + .1, -.12, .05, .3, z if tipo == 'r' else z + 2.8, 'p_blanco')
    if tipo in 'gi':
        P.caja(-w / 2, w / 2, -d, 0, z, z + 2.8, m, sin='f')
        frente(P, r, -w / 2, w / 2, z, z + 2.8, 0, 'v' * n, m, E)
        lados(P, r, w, d, z, E, h=1.3)
        if tipo == 'g':
            cuatro_aguas(P, w, d, z + 2.8, 3., .5, teja, 'p_blanco')
            buhardilla(P, r, 0, -1.2, z + 3., 2.2, 1.5, m, teja, 'p_blanco', 'p_blanco')
        else:
            ec.dos_aguas_lado(P, w, d, z + 2.8, 3.2, 0, .5, teja, m, 'p_blanco')
            Q = PZ()
            a = w * .4
            Q.caja(-a / 2, a / 2, -3., 1.8, 0, z + 2.8, m, sin='f')
            frente(Q, r, -a / 2, a / 2, 0, z, 1.8, 'g', m, E), frente(Q, r, -a / 2, a / 2, z, z + 2.8, 1.8, 'v', m, E)
            ec.dos_aguas_frente(Q, a, 4., z + 2.8, a * .62, 1.8, .4, teja, m, 'p_blanco')
            mueve(P, Q, -w / 2 + a / 2)
        top = z + 2.8 + 3.3
    else:
        ec.dos_aguas_lado(P, w, d, z, 2.7, 0, .5, teja, m, 'p_blanco')
        top = z + 3.
        for k in range(2):
            buhardilla(P, r, (k - .5) * w * .5, -1., z + .45, 1.7, 1.25, m, teja, 'p_blanco', 'p_blanco')
    u0 = -w / 2 if tipo != 'i' else -w / 2 + w * .4 + .1
    porche(P, r, u0, w / 2, z + .05, 0, 2.1, 'p_blanco', teja, 'p_madera_v', baja=.45, entrada=-w / 2 + w / n * (pu + .5), alto_piso=.36, fleco='p_blanco' if r.random() < .5 else None)
    chimenea(P, w * .32, -d * .6, z + 1., top + .6, 'c_barro' if r.random() < .3 else 'p_piedra')
    # Mecedora y tendido de leña
    for s in (-.3, .3):
        P.caja(w / 2 - 1.3 + s - .03, w / 2 - 1.3 + s + .03, .6, 1.2, .4, .82, 'p_madera')
    P.caja(w / 2 - 1.65, w / 2 - .95, .55, 1.15, .8, .86, 'p_madera'), P.caja(w / 2 - 1.65, w / 2 - .95, .5, .56, .86, 1.5, 'p_madera')
    return P


def granero(semilla, w, d, color, tipo='g'):
    """Granero de tabla con techo quebrado (g) o de dos aguas con alas (a)"""
    r = R(semilla)
    P = PZ()
    m, b = f'f_granero{color}', 'p_blanco' if color != 2 else 'p_crema'
    teja = r.choice(['f_lamina', 'r_teja4', 'f_oxido', 'f_lamina'])
    h = 4.2
    P.caja(-w / 2, w / 2, -d, 0, 0, h, m)
    P.caja(-w / 2 - .05, w / 2 + .05, -d - .05, .05, -.2, .5, 'p_piedra')
    if tipo == 'g':
        p = [(w / 2 + .35, h - .35), (w * .34, h + w * .3), (0, h + w * .45)]
        pared = [(-w / 2, h), (w / 2, h), (w * .335, h + w * .29), (0, h + w * .44), (-w * .335, h + w * .29)]
    else:
        p = [(w / 2 + .5, h - .3), (0, h + w * .5)]
        pared = [(-w / 2, h), (w / 2, h), (0, h + w * .49)]
    for o in (0, -d):
        P.cara([(u, -o, z) for u, z in pared], m)
    for s in (-1, 1):
        for (x0, z0), (x1, z1) in zip(p, p[1:]):
            faldon(P, (s * x1, .6, z1), (s * x1, -d - .5, z1), (s * x0, -d - .5, z0), (s * x0, .6, z0), teja, b)
            ec.viga(P, (s * x1, z1 - .12), (s * x0, z0 - .12), .56, .26, .06, b)
    # Portón corredizo con sus cruces, y pajar
    g = min(3.8, w * .42)
    P.caja(-g / 2 - .15, g / 2 + .15, 0, .06, 0, 3.55, b)
    abierto = r.random() < .5
    for s in (-1, 1):
        x0, x1 = sorted((0 if not abierto else s * g / 2, s * g / 2 if not abierto else s * g * .98))
        P.caja(x0 + .03, x1 - .03, .07, .15, .05, 3.4, m)
        for a, c in (((x0 + .1, .15), (x1 - .1, 3.3)), ((x0 + .1, 3.3), (x1 - .1, .15))):
            ec.viga(P, a, c, .15, .16, .04, b)
        for z in (.15, 3.3):
            ec.viga(P, (x0 + .05, z), (x1 - .05, z), .15, .18, .05, b)
        for x in (x0 + .1, x1 - .1):
            ec.viga(P, (x, .1), (x, 3.35), .15, .16, .05, b)
    if abierto:
        P.cara([(-g / 2, -.08, .02), (g / 2, -.08, .02), (g / 2, -.08, 3.4), (-g / 2, -.08, 3.4)], 'p_negro')
        for k in range(3):
            P.caja(-g / 2 + .3 + 1.1 * k, -g / 2 + 1.3 + 1.1 * k, .1, .55, .02, .55, 'p_paja')
    z = h + w * .1
    P.caja(-.85, .85, 0, .06, z, z + 1.7, b), P.caja(-.7, .7, .06, .09, z + .12, z + 1.58, 'p_negro' if r.random() < .5 else m)
    P.caja(-.65, .65, .05, .4, z + .12, z + .5, 'p_paja')
    P.caja(-.1, .1, 0, 1.2, pared[-1 if tipo != 'g' else 3][1] - .9, pared[-1 if tipo != 'g' else 3][1] - .7, 'p_madera_o')
    for s in (-1, 1):
        Q = PZ()
        for k in range(max(2, int(d / 3.2))):
            vplana(Q, r, (k - (max(2, int(d / 3.2)) - 1) / 2) * 3., 1.6, .8, .8, b)
        mueve(P, Q, s * w / 2, -d / 2, 0, 90 * s)
    for u in (-w / 2, w / 2):
        P.caja(u - .1, u + .1, -.05, .07, .4, h, b)
    if tipo == 'a':
        # Tejabán a un lado para la carreta
        x = w / 2 + 3.
        faldon(P, (w / 2, -.4, h - .3), (w / 2, -d + .4, h - .3), (x + .3, -d + .4, h - 1.5), (x + .3, -.4, h - 1.5), teja, 'p_madera')
        for k in range(3):
            P.caja(x - .1, x + .1, -.7 - (d - 1.4) * k / 2, -.5 - (d - 1.4) * k / 2, 0, h - 1.45, 'p_madera_o')
        for k in range(5):
            P.caja(w / 2 + .3 + .5 * (k % 3), w / 2 + .75 + .5 * (k % 3), -d + 1., -d + 2., .4 * (k // 3), .4 * (k // 3) + .38, 'p_paja')
    else:
        # Respiradero con veleta
        y = h + w * .45
        P.caja(-.55, .55, -d / 2 - .55, -d / 2 + .55, y - .5, y + .9, b)
        P.tronco((-.8, .8, -d / 2 - .8, -d / 2 + .8), y + .9, (-.05, .05, -d / 2 - .05, -d / 2 + .05), y + 1.7, teja)
        P.caja(-.02, .02, -d / 2 - .02, -d / 2 + .02, y + 1.7, y + 2.7, 'fierro'), P.caja(-.45, .45, -d / 2 - .02, -d / 2 + .02, y + 2.3, y + 2.36, 'fierro')
    return P


def silo(k):
    P = PZ()
    q, H, m = ((2., 9.5, 'f_silo'), (2.4, 12., 'g_muro4'), (1.7, 8., 'f_silo'))[k]
    P.torno(0, 0, [(q + .12, -.5), (q + .12, .4), (q, .4), (q, H)], m, 20)
    if k != 1:
        P.torno(0, 0, [(q + .12, H), (q * .35, H + q * .55), (.3, H + q * .62), (.3, H + q * .8), (0, H + q * .95)], 'f_silo', 20)
    else:
        P.torno(0, 0, [(q + .1, H), (q + .1, H + .2)] + [(q * math.cos(a), H + .2 + q * math.sin(a)) for a in (.3, .6, .9, 1.2, 1.5)] + [(0, H + .2 + q)], 'v_lamina2', 20)
        for z in range(1, 12, 2):
            P.torno(0, 0, [(q + .03, z), (q + .06, z + .08), (q + .03, z + .16)], 'fierro', 20)
    for u in (-.25, .25):
        P.caja(u - .03, u + .03, q + .1, q + .16, .4, H, 'fierro')
    for z in range(int(H / .5)):
        P.caja(-.25, .25, q + .11, q + .15, .7 + .5 * z, .74 + .5 * z, 'fierro')
    P.caja(-.5, .5, q - .3, q + .2, .3, 1.5, 'p_negro' if k == 1 else 'f_oxido')
    return P


def gallinero(k):
    r = R(70 + k)
    P = PZ()
    m = ('r_tabla7', 'f_tabla3')[k]
    w = (3.6, 4.6)[k]
    for u in (-w / 2 + .2, w / 2 - .2):
        for o in (-2., -.2):
            P.caja(u - .08, u + .08, o - .08, o + .08, -.3, .8, 'p_madera_o')
    P.caja(-w / 2, w / 2, -2.2, 0, .75, 2.4, m)
    P.caja(-w / 2 + .3, -w / 2 + .85, 0, .04, .8, 1.5, 'p_negro')
    vplana(P, r, .4, 1.35, 1.2, .55, 'p_blanco')
    faldon(P, (-w / 2 - .25, .35, 2.95), (w / 2 + .25, .35, 2.95), (w / 2 + .25, -2.5, 2.3), (-w / 2 - .25, -2.5, 2.3), ('f_oxido', 'r_teja1')[k], 'p_madera')
    for s in (-1, 1):
        P.cara([(s * w / 2, 0, 2.4), (s * w / 2, 2.2, 2.4), (s * w / 2, 0, 2.85)], m)
    P.cara([(-w / 2, 0, 2.4), (w / 2, 0, 2.4), (w / 2, 0, 2.85), (-w / 2, 0, 2.85)], m)
    # Rampa
    x = -w / 2 + .57
    P.cara([(x - .2, -.02, .82), (x + .2, -.02, .82), (x + .2, -1.5, .02), (x - .2, -1.5, .02)], 'p_madera')
    for i in range(6):
        P.caja(x - .2, x + .2, .2 + .22 * i, .24 + .22 * i, .7 - .118 * i, .74 - .118 * i, 'p_madera_o')
    for i in range(7):
        gallina(P, r.uniform(-w / 2, w / 2 + 1.), r.uniform(.7, 3.), r.uniform(0, 360), r)
    return P


def gallina(P, u, o, g, r):
    Q = PZ()
    m = r.choice(['p_blanco', 'p_barro', 'p_pelo2', 'p_pelo1'])
    Q.tubo([(0, .26, .36), (0, .1, .24), (0, -.1, .24), (0, -.17, .4), (0, -.2, .46)], [.03, .14, .12, .06, .045], m, 6)
    Q.caja(-.015, .015, .15, .24, .47, .54, 'F1')
    Q.caja(-.05, .05, -.02, .02, 0, .16, 'F2')
    mueve(P, Q, u, o, 0, g)


def invernadero(k):
    P = PZ()
    r = R(80 + k)
    w, d = ((5., 9.), (4.2, 7.))[k]
    n = 6
    if k == 0:
        arco = [(w / 2 * math.cos(math.pi * i / 8), .9 + 2.2 * math.sin(math.pi * i / 8)) for i in range(9)]
    else:
        arco = [(w / 2, 1.9), (0, 3.5), (-w / 2, 1.9)]
    b = 'p_blanco'
    arco = [(w / 2, .5)] + arco + [(-w / 2, .5)]
    for (x0, z0), (x1, z1) in zip(arco, arco[1:]):
        P.cara([(x0, 0, z0), (x0, d, z0), (x1, d, z1), (x1, 0, z1)], 'p_vidrio_i')
    for j in range(n + 1):
        o = -d * j / n
        for a, c in zip(arco, arco[1:]):
            ec.viga(P, a, c, o - .03, .07, .06, b)
    for x, z in arco[1:-1:2 if k == 0 else 1]:
        P.caja(x - .03, x + .03, -d, 0, z - .02, z + .04, b)
    for q in ((-w / 2 - .06, -w / 2 + .08, -d, 0), (w / 2 - .08, w / 2 + .06, -d, 0), (-w / 2, -.6, -.07, .07), (.6, w / 2, -.07, .07), (-w / 2, w / 2, -d - .07, -d + .07)):
        P.caja(*q, 0, .55, 'p_piedra')
    for o in (0, -d):
        P.cara([(x, -o + (.02 if o == 0 else 0), z) for x, z in arco], 'p_vidrio_i')
        ec.viga(P, (-w / 2, 2.1), (w / 2, 2.1), o - .02, .06, .05, b)
    P.caja(-.55, .55, .03, .08, 0, 2.05, b), P.caja(-.42, .42, .08, .1, .9, 1.95, 'p_vidrio_i')
    for i in range(4):
        macetas(P, r, [-w / 2 + .5 + (w - 1.) * i / 3], .45) if i in (0, 3) else None
    return P


def establo():
    r = R(85)
    P = PZ()
    w, d = 13., 5.
    m = 'r_tabla3'
    P.caja(-w / 2, w / 2, -d, -d + .15, 0, 3., m)
    for i in range(5):
        u = -w / 2 + w * i / 4
        P.caja(u - .1, u + .1, -d, 0, 0, 1.6 if 0 < i < 4 else 3.1, m)
        P.caja(u - .11, u + .11, -.2, .02, 0, 3.3, 'p_madera_o')
        if i < 4:
            P.caja(u + .15, u + w / 4 - .15, -.1, -.02, .1, 1.35, m)
            ec.viga(P, (u + .2, .15), (u + w / 4 - .2, 1.3), -.02, .12, .04, 'p_madera_o'), ec.viga(P, (u + .2, 1.3), (u + w / 4 - .2, .15), -.02, .12, .04, 'p_madera_o')
    P.caja(-w / 2, w / 2, -d + .15, -d + .2, 0, 2.8, 'p_negro')
    faldon(P, (-w / 2 - .3, .9, 4.), (w / 2 + .3, .9, 4.), (w / 2 + .3, -d - .4, 2.85), (-w / 2 - .3, -d - .4, 2.85), 'f_oxido', 'p_madera')
    P.caja(-w / 2, w / 2, -.15, .02, 3.3, 3.62, 'p_madera_o')
    for u, g in ((-4.8, 0), (1.7, 1)):
        Q = cuadrupedo(1 + g, 1.12, caballo=True)
        mueve(P, Q, u, -1.6, 0, 0)
    return P


# ---------------------------------------------------------------- objetos
def cuadrupedo(color, e=1., orejas=.14, caballo=False, vaca=False, manchas=False):
    """Animal de cuatro patas viendo hacia el frente"""
    P = PZ()
    m = f'p_pelo{color}'
    L = .72 if not caballo else .8
    P.tubo([(0, L + .1, 1.12), (0, L * .8, 1.1), (0, 0, 1.04), (0, -L * .7, 1.1), (0, -L, 1.2)], [.12, .33, .36 if not vaca else .42, .33, .2], m, 9)
    alto = 1.75 if caballo else 1.45 if not vaca else 1.38
    P.tubo([(0, -L * .8, 1.18), (0, -L - .28, alto)], [.21, .14], m, 7)
    P.tubo([(0, -L - .18, alto + .06), (0, -L - .42, alto - .04), (0, -L - .72, alto - .22)], [.13, .13, .08], m, 7)
    for s in (-1, 1):
        for y in (-L * .72, L * .74):
            P.tubo([(s * .19, y, .95), (s * .19, y + .03, .5), (s * .19, y, .04)], [.13, .07, .07], m, 6)
        P.cara([(s * .07, -L - .2, alto + .12), (s * .2, -L - .2, alto + .1 + orejas * .4), (s * .13, -L - .17, alto + .12 + orejas)], m)
        if vaca:
            P.tubo([(s * .1, -L - .26, alto + .14), (s * .26, -L - .28, alto + .2), (s * .28, -L - .3, alto + .34)], [.035, .03, .01], 'p_crema', 5)
    if manchas:
        for a, b, z, q in ((.34, -.35, 1.2, .24), (-.35, .2, 1.1, .28), (.36, .4, 1.05, .2), (-.33, -.45, 1.15, .18)):
            P.cara([(a * 1.13, b + q * math.cos(TAU * i / 7), z + q * .8 * math.sin(TAU * i / 7)) for i in range(7)], 'p_pelo1')
    P.tubo([(0, L + .12, 1.15), (0, L + .24, .9), (0, L + .22, .5)], [.04, .03, .06 if caballo else .04], 'p_pelo1' if caballo or manchas else m, 5)
    if caballo:
        P.cara([(0, -L * .7, 1.42), (0, -L - .2, alto + .2), (0, -L - .1, alto - .1), (0, -L * .6, 1.25)], 'p_pelo1')
    P.v = [(x * e, y * e, z * e) for x, y, z in P.v]
    return P


def oveja():
    P = PZ()
    r = R(90)
    ec.bola(P, r, 0, 0, .62, .42, 'p_lana', 8), ec.bola(P, r, 0, -.35, .6, .38, 'p_lana', 8)
    P.tubo([(0, -.35, .78), (0, -.56, .8), (0, -.72, .66)], [.13, .12, .07], 'p_pelo1', 6)
    for s in (-.16, .16):
        for y in (-.2, .5):
            P.caja(s - .04, s + .04, -y - .04, -y + .04, 0, .4, 'p_pelo1')
    return P


def rebano():
    """Cinco ovejas que pastan juntas"""
    r = R(91)
    P = PZ()
    for u, o, g in ((0, 0, 20), (1.7, .6, 80), (-1.5, 1.1, -50), (.6, -1.8, 170), (-2.3, -1., 10)):
        mueve(P, oveja(), u, o, 0, g, r.uniform(.85, 1.1))
    return P


def carreta(llena):
    r = R(92)
    P = PZ()
    P.caja(-.85, .85, -1.7, 1.3, .75, .87, 'p_madera')
    for s in (-1, 1):
        P.tronco((s * .85 - .04, s * .85 + .04, -1.7, 1.3), .87, (s * 1.05 - .04, s * 1.05 + .04, -1.8, 1.4), 1.4, 'p_madera_c')
        for o, q in ((-1.1, .62), (.8, .55)):
            Q = PZ()
            Q.tubo([(0, .06, 0), (0, -.06, 0)], [.1, .1], 'fierro', 8)
            n = 12
            for k in range(n):
                a, b = TAU * k / n, TAU * (k + 1) / n
                P0 = [((q - .09) * math.cos(a), (q - .09) * math.sin(a)), (q * math.cos(a), q * math.sin(a)), (q * math.cos(b), q * math.sin(b)), ((q - .09) * math.cos(b), (q - .09) * math.sin(b))]
                for y in (-.05, .05):
                    Q.cara([(x, y, z) for x, z in P0], 'p_madera_o')
                Q.cara([(P0[1][0], -.05, P0[1][1]), (P0[2][0], -.05, P0[2][1]), (P0[2][0], .05, P0[2][1]), (P0[1][0], .05, P0[1][1])], 'fierro')
                if k % 2 == 0:
                    ec.viga(Q, (0, 0), ((q - .05) * math.cos(a), (q - .05) * math.sin(a)), -.03, .06, .06, 'p_madera_o')
            mueve(P, Q, s * 1.15, o, q, 90)
    P.caja(-.85, .85, -1.75, -1.67, .87, 1.4, 'p_madera_c')
    P.tubo([(0, -1.3, .8), (0, -3.6, .35)], [.06, .05], 'p_madera_o', 6)
    if llena == 'paja':
        P.tronco((-.9, .9, -1.6, 1.2), .87, (-.8, .8, -1.4, 1.), 1.9, 'p_paja')
        P.tronco((-.8, .8, -1.4, 1.), 1.9, (-.3, .3, -.8, .4), 2.4, 'p_paja_o')
    elif llena == 'fruta':
        for i in range(3):
            for j in range(2):
                u, o = -.42 + .84 * j, -1.3 + .95 * i
                P.caja(u - .36, u + .36, o - .4, o + .4, .87, 1.2, 'p_madera_c')
                for _ in range(12):
                    ec.bola(P, r, u + r.uniform(-.28, .28), o + r.uniform(-.32, .32), 1.24, .11, ('F2', 'F1', 'F4')[i], 4)
    return P


def pacas(k):
    r = R(94 + k)
    P = PZ()
    if k == 0:
        for z, fila in ((0, 4), (1, 3), (2, 1)):
            for i in range(fila):
                u = (i - (fila - 1) / 2) * 1.15 + r.uniform(-.06, .06)
                P.caja(u - .54, u + .54, -.4 + r.uniform(-.05, .05), .4, z * .56, z * .56 + .54, 'p_paja' if (i + z) % 3 else 'p_paja_o', b=.04)
                for s in (-.25, .25):
                    P.caja(u + s - .015, u + s + .015, -.42, .42, z * .56, z * .56 + .555, 'p_tierra')
    else:
        # Rollos
        for u, o, g in (((0, 0, 10),) if k == 1 else ((0, 0, 0), (1.7, .4, 20), (-.4, 2., 80))):
            Q = PZ()
            Q.tubo([(0, .62, .8), (0, -.62, .8)], [.8, .8], 'p_paja', 18)
            for y in (-.63, .63):
                for q, m in ((.78, 'p_paja_o'), (.5, 'p_paja'), (.25, 'p_paja_o')):
                    Q.cara([(q * math.cos(TAU * i / 14), y * (1 + (.78 - q) * .03), .8 + q * math.sin(TAU * i / 14)) for i in range(14)], m)
            mueve(P, Q, u, o, 0, g)
    return P


def almiar():
    """Montón de paja a la antigua, con su palo"""
    P = PZ()
    P.torno(0, 0, [(1.7, -.1), (2.1, .9), (1.9, 2.), (1.2, 3.2), (.4, 4.), (.12, 4.2)], 'p_paja', 14)
    P.torno(0, 0, [(.06, 3.8), (.05, 4.9)], 'p_madera_o', 6)
    return P


def espantapajaros(k):
    r = R(97 + k)
    P = PZ()
    a, b = (('p_tela3', 'p_tela0'), ('p_tela0', 'p_tela2'))[k]
    P.caja(-.05, .05, -.05, .05, -.2, 2.3, 'p_madera_o'), P.caja(-1., 1., -.04, .04, 1.62, 1.7, 'p_madera_o')
    P.tronco((-.36, .36, -.16, .16), .75, (-.28, .28, -.15, .15), 1.8, a)
    for s in (-1, 1):
        P.tronco(tuple(sorted((s * .28, s * .85))) + (-.09, .09), 1.42, tuple(sorted((s * .28, s * .85))) + (-.1, .1), 1.78, a)
        P.cara([(s * .85, 0, 1.75), (s * 1.12, 0, 1.6), (s * 1.08, 0, 1.45), (s * .85, 0, 1.45)], 'p_paja')
        P.tronco((s * .18 - .14, s * .18 + .14, -.12, .12), .25, (s * .16 - .15, s * .16 + .15, -.13, .13), .8, b)
    ec.bola(P, r, 0, 0, 2.05, .24, 'p_crema', 8)
    P.torno(0, 0, [(.55, 2.17), (.26, 2.2), (.2, 2.5), (.0, 2.56)], 'p_paja_o', 12)
    for s in (-.09, .09):
        P.caja(s - .03, s + .03, .22, .26, 2.05, 2.11, 'p_negro')
    P.caja(-.12, .12, .2, .24, 1.9, 1.93, 'p_rojo')
    P.tubo([(1., 0, 1.7), (1.0, .02, 1.86), (.98, .12, 1.95)], [.05, .08, .03], 'p_negro', 5)
    return P


def fila_bancal(P, u0, u1, o, w, h, mat):
    P.tronco((u0, u1, o - w / 2, o + w / 2), -.25, (u0 + .1, u1 - .1, o - w * .32, o + w * .32), h, mat)


def siembra(cual, L=11., filas=6, paso=1.35, semilla=1):
    """Parcela de surcos"""
    r = R(semilla)
    P = PZ()
    for i in range(filas):
        o = (i - (filas - 1) / 2) * paso
        fila_bancal(P, -L / 2, L / 2, o, .75, .1, 'p_tierra')
        if cual == 'milpa':
            for k in range(int(L / .42)):
                u, a = -L / 2 + .25 + .42 * k, r.uniform(0, 3.1)
                h = r.uniform(1.75, 2.3)
                for q in range(3):
                    t = a + q * 2.1
                    c, s = math.cos(t), math.sin(t)
                    P.cara([(u, -o, h * .45), (u + .38 * c, -o - .38 * s, h * .85), (u + .62 * c, -o - .62 * s, h * .6), (u + .25 * c, -o - .25 * s, h * .6)], r.choice(['p_hoja', 'p_hoja_c']))
                P.cara([(u - .05, -o, .3), (u + .05, -o, .3), (u + .02, -o, h + .25), (u - .02, -o, h + .25)], 'p_trigo')
        elif cual == 'girasol':
            for k in range(int(L / .55)):
                u, h, y = -L / 2 + .3 + .55 * k + r.uniform(-.1, .1), r.uniform(1.5, 1.95), o + r.uniform(-.12, .12)
                q = r.uniform(.24, .33)
                n = ec.Vector((r.uniform(-.25, .25), -1, r.uniform(.1, .5))).normalized()
                e = n.cross(ec.Vector((0, 0, 1))).normalized()
                f = e.cross(n)
                c = ec.Vector((u, -y, h))
                P.cara([c + (e * math.cos(TAU * j / 9) + f * math.sin(TAU * j / 9)) * q * (1. if j % 2 else .84) for j in range(9)], 'flor_a')
                P.cara([c + n * .03 + (e * math.cos(TAU * j / 7) + f * math.sin(TAU * j / 7)) * q * .48 for j in range(7)], 'p_madera_o')
                P.cara([(u - .035, -y, .1), (u + .035, -y, .1), (u + .03, -y + .05, h), (u - .03, -y + .05, h)], 'p_hoja')
                for j in range(4):
                    a, zz = r.uniform(0, TAU), .35 + .27 * j
                    cc, ss, g = math.cos(a), math.sin(a), r.uniform(.26, .4)
                    P.cara([(u, -y, zz), (u + g * cc - .13 * ss, -y + g * ss + .13 * cc, zz + .16), (u + 1.7 * g * cc, -y + 1.7 * g * ss, zz + .02), (u + g * cc + .13 * ss, -y + g * ss - .13 * cc, zz + .16)], r.choice(['p_hoja', 'p_hoja_c']))
        elif cual == 'col':
            for k in range(int(L / .85)):
                ec.bola(P, r, -L / 2 + .5 + .85 * k, o, .26, .31, ('p_col', 'p_col', 'p_hoja_c', 'F5')[i % 4], 6)
        elif cual == 'calabaza':
            for _ in range(int(L * 5)):
                u, y, g, a = r.uniform(-L / 2, L / 2), o + r.uniform(-.7, .7), r.uniform(.18, .34), r.uniform(0, TAU)
                P.cara([(u + g * math.cos(a + TAU * j / 5), -y + g * math.sin(a + TAU * j / 5), .22 + .1 * (j % 2)) for j in range(5)], r.choice(['p_hoja', 'p_hoja_c', 'p_hoja_o']))
            for k in range(int(L / 1.1)):
                u, y, g = -L / 2 + .6 + 1.1 * k + r.uniform(-.25, .25), o + r.uniform(-.3, .3), r.uniform(.2, .42)
                P.torno(u, y, [(.3 * g, .05), (g, .12 + .3 * g), (.95 * g, .12 + .95 * g), (.4 * g, .12 + 1.35 * g), (0, .12 + 1.25 * g)], 'F2', 9)
                P.caja(u - .03, u + .03, y - .03, y + .03, .1 + 1.2 * g, .22 + 1.5 * g, 'p_madera_v')
        elif cual == 'flores':
            m = ('flor_r', 'flor_a', 'flor_m', 'p_blanco')[i % 4]
            P.tronco((-L / 2 + .1, L / 2 - .1, o - .3, o + .3), .1, (-L / 2 + .2, L / 2 - .2, o - .24, o + .24), .42, 'p_hoja')
            for _ in range(int(L * 9)):
                u, y, h, g = r.uniform(-L / 2 + .2, L / 2 - .2), o + r.uniform(-.3, .3), r.uniform(.45, .62), r.uniform(.09, .15)
                P.cara([(u - g, -y, h), (u, -y - g, h + .04), (u + g, -y, h), (u, -y + g, h + .04)], m)
        elif cual == 'vid':
            for k in range(int(L / 2.6) + 1):
                u = -L / 2 + .1 + (L - .2) * k / int(L / 2.6)
                P.caja(u - .05, u + .05, o - .05, o + .05, -.2, 1.75, 'p_madera_v')
            P.tronco((-L / 2, L / 2, o - .22, o + .22), .75, (-L / 2, L / 2, o - .3, o + .3), 1.35, 'p_hoja')
            P.tronco((-L / 2, L / 2, o - .3, o + .3), 1.35, (-L / 2 + .1, L / 2 - .1, o - .12, o + .12), 1.75, 'p_hoja')
            for _ in range(int(L * 10)):
                u, y, h, g, a = r.uniform(-L / 2, L / 2), o + r.choice([-1, 1]) * r.uniform(.2, .36), r.uniform(.8, 1.75), r.uniform(.12, .2), r.uniform(0, TAU)
                P.cara([(u + g * math.cos(a), -y, h + g * math.sin(a)), (u - g * math.sin(a), -y - .05, h + g * math.cos(a)), (u - g * math.cos(a), -y, h - g * math.sin(a)), (u + g * math.sin(a), -y + .05, h - g * math.cos(a))], r.choice(['p_hoja', 'p_hoja_c', 'p_hoja_o']))
            for k in range(int(L / .9)):
                u = -L / 2 + .6 + .9 * k
                P.torno(u, o + .28, [(.02, .55), (.09, .8), (.05, .92)], 'F5', 5)
    return P


def trigal(semilla):
    r = R(semilla)
    P = PZ()
    L, W = 13., 9.
    P.tronco((-L / 2, L / 2, -W / 2, W / 2), -.3, (-L / 2 + .15, L / 2 - .15, -W / 2 + .15, W / 2 - .15), .72, 'p_trigo')
    for _ in range(620):
        u, o = r.uniform(-L / 2, L / 2), r.uniform(-W / 2, W / 2)
        a, g, h = r.uniform(0, math.pi), r.uniform(.14, .3), r.uniform(.85, 1.15)
        P.cara([(u - g * math.cos(a), -o - g * math.sin(a), .5), (u + g * math.cos(a), -o + g * math.sin(a), .5), (u + g * .7 * math.cos(a) + .08, -o + g * .7 * math.sin(a), h), (u - g * .7 * math.cos(a) + .08, -o - g * .7 * math.sin(a), h)], r.choice(['p_trigo', 'p_trigo_c']))
    return P


def frutal(semilla, fruta, alto=3.4):
    """Naranjo, limonero o manzano"""
    r = R(semilla)
    P = PZ()
    P.tubo([(0, 0, -.2), (.05, .03, alto * .3), (-.05, 0, alto * .55)], [.16, .12, .08], 'tronco', 7)
    q = alto * .3
    for k in range(4):
        a = TAU * k / 4 + r.uniform(-.4, .4)
        ec.bola(P, r, q * .5 * math.cos(a), q * .5 * math.sin(a), alto * r.uniform(.52, .66), q * .78, 'p_hoja_o', 7)
    ec.bola(P, r, 0, 0, alto * .78, q * .8, 'p_hoja', 7)
    hojitas(P, r, 0, 0, alto * .65, q * 1.3, 120, ['p_hoja', 'p_hoja_o', 'p_hoja'], (.16, .3), .95)
    for _ in range(20):
        a, b = r.uniform(0, TAU), math.acos(r.uniform(-.6, .8))
        ec.bola(P, r, q * 1.32 * math.sin(b) * math.cos(a), q * 1.32 * math.sin(b) * math.sin(a), alto * .65 + q * 1.25 * math.cos(b), .1, fruta, 4)
    return P


def encino(semilla, alto):
    """Árbol de campo de copa ancha"""
    r = R(semilla)
    P = PZ()
    e = alto / 9.
    P.tubo([(0, 0, -.4), (.05, .03, 1.2 * e), (-.12, .1, 3.2 * e), (.05, 0, 5.4 * e)], [.42 * e, .3 * e, .25 * e, .12 * e], 'p_corteza', 8)
    n = r.choice((4, 5))
    for k in range(n + 1):
        a = TAU * k / n + r.uniform(-.35, .35)
        L, z = (r.uniform(1.6, 2.5) * e, r.uniform(4.2, 6.) * e) if k < n else (.3, 7.1 * e)
        P.tubo([(0, 0, 2.6 * e), (L * .55 * math.cos(a), L * .55 * math.sin(a), z * .8), (L * math.cos(a), L * math.sin(a), z)], [.17 * e, .11 * e, .05 * e], 'p_corteza', 5)
        copa(P, r, L * math.cos(a), -L * math.sin(a), z + .4 * e, r.uniform(1.5, 2.1) * e, 75, ['p_roble', 'p_roble_o', 'p_hoja', 'p_hoja_c'], (.34, .66))
    return P


def cipres(semilla, h):
    r = R(semilla)
    P = PZ()
    P.torno(0, 0, [(.14, -.2), (.12, .6)], 'tronco', 6)
    P.torno(0, 0, [(.25, .35), (h * .11, h * .22), (h * .1, h * .5), (h * .05, h * .82), (0, h)], 'p_hoja_o', 9)
    for _ in range(150):
        z = r.uniform(.05, .97)
        q = h * (.115 * min(1., z / .22) * (1 - max(0, z - .3) / .75))
        a = r.uniform(0, TAU)
        c, s, g = math.cos(a), math.sin(a), r.uniform(.12, .22)
        P.cara([(c * q - s * g, -(s * q + c * g), z * h), (c * (q + .08), -s * (q + .08), z * h - g), (c * q + s * g, -(s * q - c * g), z * h), (c * (q + .05), -s * (q + .05), z * h + g * 1.8)], r.choice(['p_hoja_o', 'p_hoja']))
    return P


def tendedero(k):
    r = R(100 + k)
    P = PZ()
    for u in (-3., 3.):
        P.caja(u - .06, u + .06, -.06, .06, -.3, 2.35, 'p_madera_o'), P.caja(u - .05, u + .05, -.5, .5, 2.2, 2.3, 'p_madera_o')
    for o in (-.4, .4):
        ds.tendedero(P, (-3., -o, 2.3), (3., -o, 2.3), r)
    return P


def farola(k):
    """Una para cada pueblo: madera, fierro, barro y colores"""
    P = PZ()
    if k == 0:
        P.caja(-.09, .09, -.09, .09, -.3, 3.3, 'p_madera_o'), P.caja(-.06, .06, 0, .8, 3.05, 3.17, 'p_madera_o')
        ec.viga(P, (-.0, 2.5), (.0, 3.), .1, .08, .4, 'p_madera_o')
        P.caja(-.14, .14, .5, .78, 2.55, 2.92, 'vidrio_luz'), P.tronco((-.2, .2, .44, .84), 2.92, (-.04, .04, .6, .68), 3.1, 'fierro')
    elif k == 1:
        ec.farola(P, 0, 0)
    elif k == 2:
        P.caja(-.22, .22, -.22, .22, -.3, 2.1, 'c_muro0', b=.05)
        P.caja(-.17, .17, -.17, .17, 2.1, 2.5, 'vidrio_luz'), P.tronco((-.3, .3, -.3, .3), 2.5, (-.05, .05, -.05, .05), 2.8, 'c_teja0')
    else:
        P.torno(0, 0, [(.2, -.2), (.2, .2), (.09, .5), (.06, 3.1), (.12, 3.2)], 'v_zoc3', 10)
        for s in (-1, 1):
            P.tubo([(0, 0, 3.1), (s * .3, 0, 3.35), (s * .55, 0, 3.2)], [.035] * 3, 'v_zoc3', 5)
            ec.bola(P, R(1), s * .55, 0, 3.05, .17, 'vidrio_luz', 8)
        P.torno(0, 0, [(.05, 3.2), (.05, 3.6), (0, 3.7)], 'v_zoc3', 6)
    return P


def puestecito(k):
    """Mesa de la fruta a la orilla del camino"""
    r = R(110 + k)
    P = PZ()
    a, b = (('p_tela0', 'p_tela4'), ('p_tela2', 'p_tela4'), ('p_tela1', 'p_tela3'))[k]
    for u in (-1.5, 1.5):
        for o, h in ((-.8, 2.7), (.8, 2.25)):
            P.caja(u - .05, u + .05, o - .05, o + .05, -.2, h, 'p_madera')
    for i in range(8):
        u0, u1 = -1.75 + 3.5 * i / 8, -1.75 + 3.5 * (i + 1) / 8
        m = a if i % 2 else b
        P.cara([(u0, 1.05, 2.78), (u1, 1.05, 2.78), (u1, -1.15, 2.18), (u0, -1.15, 2.18)], m), P.cara([(u0, -1.15, 2.18), (u1, -1.15, 2.18), (u1, -1.17, 1.95), (u0, -1.17, 1.95)], m)
    P.caja(-1.6, 1.6, -.5, .7, .72, .8, 'p_madera_c'), P.caja(-1.55, 1.55, .6, .68, .05, .75, b)
    for i in range(4):
        u = -1.2 + .8 * i
        P.tronco((u - .3, u + .3, -.1, .55), .8, (u - .34, u + .34, -.15, .62), .98, 'p_madera')
        for _ in range(12):
            ec.bola(P, r, u + r.uniform(-.24, .24), r.uniform(-.04, .5), 1.0, .095, ('F2', 'F3', 'F1', 'F4')[(i + k) % 4], 4)
    return P


def barda_puente(L=9.):
    """Pretil y arco por donde pasa el arroyo bajo la calle"""
    P = PZ()
    P.vano(-L / 2, L / 2, -3., .1, 0, 0, 3.4, -3., -1.75, 'p_piedra', 'p_negro', .6, 'medio', n=10)
    P.rosca(0, 3.4, -1.75, 0, .32, .08, 'g_sillar', 'medio', 10)
    P.caja(-L / 2, L / 2, -.45, 0, -.2, .85, 'p_piedra', sin='')
    P.caja(-L / 2 - .1, L / 2 + .1, -.52, .07, .85, 1., 'g_sillar')
    return P


def muelle():
    P = PZ()
    for k in range(18):
        P.caja(-.8, .8, .02 + .3 * k, .28 + .3 * k, .5, .56, 'p_madera_v')
    for o in (.3, 2.7, 5.1):
        for s in (-.8, .8):
            P.tubo([(s, -o, -2.), (s, -o, .95 if o > 5 else .55)], [.09, .09], 'p_madera_o', 6)
    # Lancha amarrada
    Q = PZ()
    n = 8
    borde = [(.62 * math.sin(math.pi * k / n) ** .7, -1.7 + 3.4 * k / n) for k in range(n + 1)]
    for s in (-1, 1):
        for (x0, y0), (x1, y1) in zip(borde, borde[1:]):
            Q.cara([(s * x0, y0, .62), (s * x1, y1, .62), (s * x1 * .6, y1 * .9, .08), (s * x0 * .6, y0 * .9, .08)], 'c_verde')
    Q.cara([(x * .75, y, .2) for x, y in borde] + [(-x * .75, y, .2) for x, y in borde[::-1]], 'p_madera_c')
    for y in (-.7, .5):
        Q.caja(-.5, .5, y - .12, y + .12, .42, .47, 'p_madera_c')
    mueve(P, Q, 1.75, 3.9, .02, 8)
    return P


def arco_granja():
    """Entrada de rancho: dos postes y su tabla; el nombre lo pone el juego"""
    P = PZ()
    for s in (-1, 1):
        P.tubo([(s * 4.6, 0, -.5), (s * 4.5, 0, 4.9)], [.2, .15], 'p_corteza', 8)
        P.torno(s * 4.6, 0, [(.42, -.3), (.36, .55), (.2, .62)], 'p_piedra', 8)
    P.tubo([(-5.3, 0, 4.7), (5.3, 0, 4.62)], [.16, .13], 'p_corteza', 8)
    P.caja(-2.3, 2.3, -.06, .06, 3.75, 4.42, 'p_madera_c')
    for u in (-2., 2.):
        P.caja(u - .02, u + .02, -.02, .02, 4.4, 4.65, 'fierro')
    return P


def bienvenida():
    P = PZ()
    for u in (-1.5, 1.5):
        P.caja(u - .09, u + .09, -.09, .09, -.4, 2.3, 'p_madera_o')
    P.caja(-1.75, 1.75, -.05, .07, 1.05, 2.05, 'p_madera_c')
    faldon(P, (-1.95, 0, 2.6), (1.95, 0, 2.6), (1.95, .45, 2.25), (-1.95, .45, 2.25), 'r_teja0'), faldon(P, (1.95, 0, 2.6), (-1.95, 0, 2.6), (-1.95, -.45, 2.25), (1.95, -.45, 2.25), 'r_teja0')
    P.torno(-1.5, .3, [(.35, -.1), (.42, .3), (.36, .34)], 'p_piedra', 9)
    hojitas(P, R(5), -1.5, .3, .5, .42, 40, ['p_hoja', 'flor_r', 'flor_a'], (.1, .18))
    return P


def lena():
    P = PZ()
    r = R(120)
    for f in range(5):
        for k in range(11 - f % 2):
            u, z = -1.5 + .3 * k + .15 * (f % 2), .15 + .26 * f
            q = r.uniform(.12, .15)
            P.tubo([(u, .45, z), (u, -.45, z)], [q, q], 'p_corteza', 7)
            P.cara([(u + q * .85 * math.cos(TAU * i / 7), -.46, z + q * .85 * math.sin(TAU * i / 7)) for i in range(7)], 'p_madera_c')
    faldon(P, (-1.9, -.6, 1.95), (1.9, -.6, 1.95), (1.9, .7, 1.6), (-1.9, .7, 1.6), 'r_teja0')
    for u in (-1.75, 1.75):
        P.caja(u - .05, u + .05, .5, .6, 0, 1.6, 'p_madera_o'), P.caja(u - .05, u + .05, -.55, -.45, 0, 1.9, 'p_madera_o')
    return P


def cobertizo(k):
    r = R(125 + k)
    P = PZ()
    m, te = (('r_tabla3', 'r_teja2'), ('g_muro3', 'g_teja1'), ('c_barro', 'p_paja'), ('v_muro7', 'v_lamina0'))[k]
    w, d = (3.4, 3.8, 4., 3.2)[k], 3.
    P.caja(-w / 2, w / 2, -d, 0, 0, 2.3, m)
    P.caja(-w * .3 - .5, -w * .3 + .5, 0, .06, 0, 1.95, ('p_madera_o', 'p_rojo', 'c_azul', 'p_ocre')[k])
    vplana(P, r, w * .22, 1.1, .7, .6, 'p_blanco')
    ec.dos_aguas_frente(P, w, d, 2.3, 1.3, 0, .35, te, m, 'p_madera_o')
    P.caja(w / 2 + .05, w / 2 + .6, -1.6, -.4, 0, .9, 'p_madera_o')
    for s in (.1, .3):
        P.tubo([(w / 2 - .5 - s, -.1, 0), (w / 2 - .4 - s, -.05, 1.7)], [.025, .025], 'p_madera_c', 5)
    return P


# ---------------------------------------------------------------- catálogo
if __name__ == '__main__':
    U = dict(grupo='unico')
    # 1. El Roble Viejo
    for k, (w, t, m, te) in enumerate(((7.2, 'c', 0, 0), (8.4, 'l', 4, 1), (7.8, 't', None, 0), (6.4, 'g', 2, 2), (9.6, 'e', 7, 1), (5.4, 'a', 5, 4), (8., 'c', 5, 0), (9.2, 'l', 0, 2), (6.9, 't', None, 3), (7.6, 'g', 6, 4),
                                       (8.8, 'e', 3, 0), (5.8, 'a', 1, 1), (7.4, 'l', 2, 3), (8.6, 'c', 2, 4), (6.6, 'g', 4, 1), (8.2, 't', None, 2), (6.2, 'a', 7, 0), (9., 'e', 5, 3))):
        C.modelo(f'r_{t}{k}', lambda: cabana(200 + k * 7, w, t, m, te), cimiento='p_cimiento', grupo='roble')
    for w, s in ((7.5, 411), (8.5, 418), (6.8, 431)):
        C.modelo(f'r_x{s}', lambda: ds.casa('m', w, s, False), cimiento='p_cimiento', grupo='roble')
    C.modelo('r_escuela', escuela, cimiento='p_cimiento', grupo='roble_u')
    C.modelo('r_tienda', tienda_madera, cimiento='p_cimiento', grupo='roble_u')
    C.modelo('r_molino', molino_agua, cimiento='p_cimiento', grupo='roble_u')
    C.modelo('r_rueda', rueda, choque=None, cimiento=None, **U)
    C.modelo('r_roble', roble, choque=[[-1.3, 1.3, -1.3, 1.3, -.5, 6.]], cimiento=None, **U)
    # 2. Peña Gris
    for k, (w, t, m) in enumerate(((7., 'l', 0), (6., 'f', 1), (8.6, 'e', 2), (5.4, 't', 3), (7.8, 'b', 4), (8.8, 'h', 5), (6.6, 'f', 2), (6.4, 'l', 4), (7.6, 'e', 3), (5.8, 't', 5), (7.2, 'l', 1), (6.8, 'b', 0),
                                   (5.6, 'f', 5), (8.2, 'h', 1), (6.2, 'l', 2), (7.4, 'b', 3), (6.4, 'f', 4), (8., 'e', 0), (5.8, 'l', 3), (7.8, 'h', 4))):
        C.modelo(f'g_{t}{k}', lambda: casa_piedra(300 + k * 11, w, t, m), cimiento='g_muro3', hundido=8., grupo='gris')
    C.modelo('g_iglesia', iglesia, cimiento='g_muro3', grupo='gris_u', hundido=6.)
    C.modelo('g_puerta', puerta_villa, choque='malla', cimiento=None, **U)
    C.modelo('g_lavadero', fuente_lavadero, cimiento='g_muro3', choque=[[-4, 4, -2.9, -2.4, 0, 3], [-3.2, 3.2, -1.45, 1.45, 0, .85]], **U)
    # 3. Calicanto
    for k, (w, t, m, m2) in enumerate(((8., 'p', 0, None), (9.4, 'a', 2, 0), (7.4, 't', 6, None), (10.6, 'j', 0, None), (10.2, 'm', 1, None), (8.2, 'c', 0, None), (8.8, 'h', 3, None), (7.2, 'p', 5, None), (8.6, 'a', 0, 4), (8.4, 't', 4, None),
                                       (12.6, 'm', 0, None), (9., 'j', 7, None), (7.8, 'a', 6, 6), (6.6, 'p', 2, None), (9.2, 't', 0, None), (7.6, 'c', 1, None), (9.6, 'm', 4, None), (8., 'h', 0, None), (6.8, 'a', 7, 1), (9.8, 't', 3, None))):
        C.modelo(f'c_{t}{k}', lambda: casa_cal(400 + k * 13, w, t, m, m2), cimiento='c_piedra', grupo='cal')
    C.modelo('c_capilla', capilla, cimiento='c_piedra', grupo='cal_u')
    C.modelo('c_palomar', palomar, cimiento=None, **U)
    C.modelo('c_pozo', pozo, cimiento=None, **U)
    C.modelo('c_noria', noria_base, cimiento=None, choque='malla', **U)
    C.modelo('c_noria_rueda', noria_rueda, cimiento=None, choque=None, **U)
    C.modelo('c_noria_brazo', noria_brazo, cimiento=None, choque=None, **U)
    # 4. Vuelta del Viento
    for k, (w, t, m, z) in enumerate(((7.4, 'b', 0, 2), (6.4, 'f', 1, 0), (7., 'd', 2, 1), (6.2, 'z', 9, 1), (8., 'e', 3, 2), (6.8, 'b', 4, 3), (7.6, 'f', 5, 2), (6., 'd', 6, 4), (7., 'z', 7, 2), (6.6, 'b', 8, 0), (5.8, 'f', 10, 2), (7.8, 'd', 9, 1),
                                      (6.4, 'z', 3, 4), (7.2, 'e', 11, 1), (8.2, 'b', 1, 2), (6.2, 'f', 2, 0), (6.6, 'd', 4, 3), (5.8, 'z', 0, 0), (7.4, 'b', 6, 4), (6.8, 'f', 7, 2), (7.6, 'e', 8, 5), (6.4, 'z', 2, 3), (8.4, 'f', 9, 1), (6., 'b', 5, 2))):
        C.modelo(f'v_{t}{k}', lambda: casa_color(500 + k * 17, w, t, m, z), cimiento='v_zoc2', grupo='color')
    C.modelo('v_kiosco', kiosco, cimiento=None, choque='malla', **U)
    C.modelo('v_estacion', estacion, cimiento='p_cimiento', grupo='color_u')
    C.modelo('v_camion', camion, cimiento=None, **U)
    C.modelo('v_camion2', lambda: camion('v_muro10', 'v_muro8'), cimiento=None, **U)
    for k in range(3):
        C.modelo(f'v_molino{k}', lambda: molino_viento(k), cimiento=None, **U)
    C.modelo('v_aspas', aspas, cimiento=None, choque=None, **U)
    C.modelo('v_papalote', papalote, cimiento=None, **U)
    C.modelo('v_rehilete', rehilete, cimiento=None, choque=None, **U)
    # Granjas
    for k, (w, t, m) in enumerate(((9.4, 'g', 0), (11.6, 'r', 1), (10.4, 'i', 2), (10., 'r', 3), (9., 'g', 1), (9.8, 'i', 0), (12.2, 'r', 2))):
        C.modelo(f'f_casa{k}', lambda: casa_campo(600 + k * 5, w, t, m), cimiento='p_cimiento', grupo='campo')
    for k, (w, d, m, t) in enumerate(((9., 13., 0, 'g'), (8., 11., 1, 'a'), (10., 15., 2, 'g'), (7.6, 10., 3, 'a'), (8.6, 12., 1, 'g'), (9., 12., 0, 'a'))):
        C.modelo(f'f_granero{k}', lambda: granero(640 + k * 3, w, d, m, t), cimiento='p_cimiento', grupo='campo')
    for k in range(3):
        C.modelo(f'f_silo{k}', lambda: silo(k), cimiento=None, **U)
    for k in range(2):
        C.modelo(f'f_gallinero{k}', lambda: gallinero(k), cimiento=None, grupo='campo')
        C.modelo(f'f_invernadero{k}', lambda: invernadero(k), cimiento=None, grupo='campo')
    C.modelo('f_establo', establo, cimiento='p_cimiento', grupo='campo')
    # Objetos
    C.modelo('o_vaca', lambda: cuadrupedo(0, 1.05, vaca=True, manchas=True), cimiento=None, **U)
    C.modelo('o_vaca2', lambda: cuadrupedo(2, 1., vaca=True), cimiento=None, **U)
    C.modelo('o_caballo', lambda: cuadrupedo(2, 1.12, caballo=True), cimiento=None, **U)
    C.modelo('o_burro', lambda: cuadrupedo(1, .9, orejas=.34), cimiento=None, **U)
    C.modelo('o_ovejas', rebano, cimiento=None, choque=None, **U)
    for n in ('paja', 'fruta', ''):
        C.modelo(f'o_carreta_{n or "vacia"}', lambda: carreta(n), cimiento=None, **U)
    for k in range(3):
        C.modelo(f'o_pacas{k}', lambda: pacas(k), cimiento=None, **U)
        C.modelo(f'o_puesto{k}', lambda: puestecito(k), cimiento=None, **U)
    C.modelo('o_almiar', almiar, cimiento=None, **U)
    for k in range(2):
        C.modelo(f'o_espanta{k}', lambda: espantapajaros(k), cimiento=None, choque=None, **U)
        C.modelo(f'o_tendedero{k}', lambda: tendedero(k), cimiento=None, choque=None, **U)
    for n, L, f, p, s in (('milpa', 12., 6, 1.3, 1), ('girasol', 12., 6, 1.35, 2), ('col', 9., 5, 1.1, 3), ('flores', 8., 5, 1.1, 4), ('vid', 12.5, 4, 2.3, 5), ('calabaza', 10., 4, 1.7, 6)):
        C.modelo(f'o_{n}', lambda: siembra(n, L, f, p, s), cimiento=None, choque=None, **U)
    C.modelo('o_trigo', lambda: trigal(6), cimiento=None, choque=None, **U)
    for n, f, h in (('naranjo', 'F2', 3.5), ('limon', 'F3', 3.1), ('manzano', 'F1', 4.)):
        for k in range(2):
            C.modelo(f'o_{n}{k}', lambda: frutal(130 + k + len(n) * 3, f, h * (1. - .12 * k)), cimiento=None, choque=[[-.2, .2, -.2, .2, -.2, 1.6]], **U)
    for k, h in enumerate((8.5, 6.8)):
        C.modelo(f'o_cipres{k}', lambda: cipres(140 + k, h), cimiento=None, choque=[[-.2, .2, -.2, .2, -.2, 2.]], **U)
    for k in range(4):
        C.modelo(f'o_farola{k}', lambda: farola(k), cimiento=None, choque=[[-.12, .12, -.12, .12, -.2, 3.]], **U)
        C.modelo(f'o_cobertizo{k}', lambda: cobertizo(k), cimiento='p_cimiento', grupo='cobertizo')
    for k, h in enumerate((9.5, 8., 11.)):
        C.modelo(f'o_encino{k}', lambda: encino(150 + k, h), cimiento=None, choque=[[-.35, .35, -.35, .35, -.2, 2.5]], **U)
    C.modelo('o_arco', arco_granja, cimiento=None, choque=[[-4.8, -4.4, -.2, .2, -.3, 4.8], [4.4, 4.8, -.2, .2, -.3, 4.8]], **U)
    C.modelo('o_bienvenida', bienvenida, cimiento=None, **U)
    C.modelo('o_lena', lena, cimiento=None, **U)
    C.modelo('o_muelle', muelle, cimiento=None, choque='malla', **U)
    C.modelo('o_puentecito', barda_puente, cimiento=None, **U)
    C.modelo('o_banca', lambda: (lambda P: (banca_(P, 0, 0, 0), P)[1])(PZ()), cimiento=None, **U)
    C.modelo('o_mesa', lambda: ds.mesa(R(7)), cimiento=None, **U)
    C.guarda()
