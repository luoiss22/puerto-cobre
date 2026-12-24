"""Casas y lugares del Paseo del Cobre: la parte elegante del centro.

Casi todo sale de `edificio`, que levanta una casa sobre cualquier planta (rectángulo, esquina de cualquier ángulo,
triángulo) con un estilo `E`: zócalo, pisos, cornisa y techo. Las plantas van en (u, o) y se recorren con la calle a
la izquierda del que camina; cada orilla es 'c' calle, 'p' patio o 'm' medianera.
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import kit
from kit import dm, ds, ec

TAU = math.tau
C = kit.Catalogo('paseo')
M = kit.material

# ---------------------------------------------------------------- materiales
PIEDRAS = {'pc_marfil': 'c6baa2', 'pc_crema': 'c0ad8a', 'pc_gris': 'a5a198', 'pc_miel': 'b8996a', 'pc_rosa': 'b99280', 'pc_perla': 'b3b2a8'}
for _n, _c in PIEDRAS.items():
    M(_n, _c, 'sillar', .88, clase=kit.MURO, metros=(4.6, 3.5))
    M(_n + '_z', _c, 'sillar', .92, clase=kit.MURO, metros=(6.4, 4.9))
PINTURAS = {'pc_ocre': 'c39a58', 'pc_salmon': 'bf8570', 'pc_agua': '93a998', 'pc_cielo': '8c9fa9', 'pc_barro': 'a8674f', 'pc_vainilla': 'cfbf97',
            'pc_vino': '84504a', 'pc_oliva': '8a8c66', 'pc_azul': '64798a', 'pc_nata': 'cec6b4', 'pc_lila': 'a2929e', 'pc_rosado': 'c39a8c'}
for _n, _c in PINTURAS.items():
    M(_n, _c, 'cal', .9, clase=kit.MURO)
    M(_n + '_z', _c, 'cal', .92, clase=kit.MURO)
for _n, _c in (('pc_ladrillo', '9c5641'), ('pc_ladrillo2', 'b88660'), ('pc_ladrillo3', '7d4a40')):
    M(_n, _c, 'ladrillo', .9, clase=kit.MURO)
    M(_n + '_z', _c, 'ladrillo', .9, clase=kit.MURO)
M('pc_medianera', 'c2b6a2', 'cal', .95, clase=kit.MURO)
M('pc_cantera', 'c9bfa9', 'cal', .85)
M('pc_cantera2', 'a59c8a', 'cal', .85)
M('pc_blanco', 'd8d2c3', 'liso', .6)
M('pc_oscuro', '2a2825', 'liso', .6)
M('pc_verde', '30564a', 'liso', .5)
M('pc_vinito', '5c2624', 'liso', .5)
M('pc_marino', '25394f', 'liso', .5)
M('pc_nogal', '55392a', 'madera', .7)
M('pc_negro', '1c1d1e', 'liso', .35, .2)
for _n, _c, _m in (('pc_patina', '7fae9f', .08), ('pc_patina2', '98bdaf', .08), ('pc_patina3', '5f8f83', .1), ('pc_cobre', 'b0714b', .2), ('pc_cafe', '80594a', .12)):
    M(_n, _c, 'lamina', .55, _m, metros=(2.2, 4.4))
M('pc_pizarra', '4b525b', 'teja', .8, metros=(2.6, 2.6))
M('pc_pizarra2', '5a5550', 'teja', .8, metros=(2.6, 2.6))
M('pc_teja', '9a5138', 'teja', .85)
M('pc_zinc', '8d9290', 'lamina', .6, .1, metros=(2.4, 4.8))
M('pc_azotea', '9b8a78', 'losa', .92)
M('pc_bronce', '4c7f70', 'liso', .5, .3)
M('pc_oro', 'cf9c3a', 'liso', .32, .7)
M('pc_marmol', 'dedbd2', 'liso', .35)
M('pc_marmol2', '3a4a44', 'liso', .3)
M('pc_losa', 'b5ada0', 'losa', .85)
M('pc_cristal', '7fa9a4', 'liso', .1, .15, clase=kit.VIDRIO)
M('pc_foco', 'f3dfae', 'liso', .3, clase=kit.LUZ)
M('pc_seto', '56793f', 'hojas', .85, clase=kit.HOJA)
M('pc_copa', '7a9a50', 'hojas', .85, clase=kit.HOJA)
M('pc_copa2', '5f8544', 'hojas', .85, clase=kit.HOJA)
M('pc_copa3', '95a857', 'hojas', .85, clase=kit.HOJA)
M('pc_dorada', 'b9924e', 'hojas', .85, clase=kit.HOJA)
M('pc_magnolia', 'e3b9bf', 'hojas', .85, clase=kit.HOJA)
for _n, _c in (('pc_f1', 'c23b46'), ('pc_f2', 'e3b340'), ('pc_f3', 'e9dfe0'), ('pc_f4', '9a4f8f')):
    M(_n, _c, 'hojas', .8, clase=kit.HOJA)
for _n, _c in (('TA', '2f6355'), ('TB', 'e9dfc8'), ('TC', 'a93a30'), ('TD', '34587d'), ('TE', 'd59a3a'), ('TF', '6f2f3c')):
    M(_n, _c, 'rayado', .92, clase=kit.TELA)
TOLDOS = [('TA', 'TB'), ('TC', 'TB'), ('TD', 'TB'), ('TE', 'TB'), ('TF', 'TB'), ('TA', 'TA'), ('TF', 'TF'), ('TD', 'TD')]


# ---------------------------------------------------------------- geometría de plantas
def _n(a, b):
    """Dirección de una orilla, su normal hacia afuera y su largo"""
    x, y = b[0] - a[0], b[1] - a[1]
    L = math.hypot(x, y)
    return (x / L, y / L), (-y / L, x / L), L


def desplaza(pts, offs):
    """La misma planta con cada orilla corrida hacia afuera lo que diga offs, con las esquinas a inglete"""
    k, out = len(pts), []
    for i in range(k):
        d0, n0, _ = _n(pts[i - 1], pts[i])
        d1, n1, _ = _n(pts[i], pts[(i + 1) % k])
        a, b = offs[i - 1], offs[i]
        x, y = pts[i]
        det = n0[0] * n1[1] - n0[1] * n1[0]
        if abs(det) < .02:
            out.append((x + n1[0] * b, y + n1[1] * b))
        else:
            out.append((x + (a * n1[1] - b * n0[1]) / det, y + (b * n0[0] - a * n1[0]) / det))
    return out


def pega(P, Q, a, b, z=0.):
    """Lo dibujado de frente en Q (u desde 0, o hacia afuera) sobre la orilla que va de a a b"""
    d, n, _ = _n(a, b)
    k = len(P.v)
    P.v += [(a[0] + d[0] * x - n[0] * y, -(a[1] + d[1] * x - n[1] * y), h + z) for x, y, h in Q.v]
    P.f += [tuple(i + k for i in f) for f in Q.f]
    P.m += Q.m
    P.uv += Q.uv
    P.liso += Q.liso


def moldura(P, pts, tipos, perfil, mat, cuales='c'):
    """Perfil [(o, z)] corrido por las orillas que dan a la calle, a inglete en las esquinas"""
    k = len(pts)
    A = [[(x, -y, z) for x, y in desplaza(pts, [o if t in cuales else 0. for t in tipos])] for o, z in perfil]
    for i in range(k):
        if tipos[i] not in cuales:
            continue
        j = (i + 1) % k
        for p, q in zip(A, A[1:]):
            P.cara([p[i], p[j], q[j], q[i]], mat)
        if kit.NIVEL < 2:
            if tipos[i - 1] not in cuales:
                P.cara([p[i] for p in A], mat)
            if tipos[j] not in cuales:
                P.cara([p[j] for p in A], mat)


def anillos(P, pts, tipos, capas, mats, tapa=None):
    """Techos: capas [({tipo: corrimiento}, z)] unidas una con otra; mats = {tipo: material}"""
    A = [[(x, -y, z) for x, y in desplaza(pts, [c.get(t, 0.) for t in tipos])] for c, z in capas]
    for p, q in zip(A, A[1:]):
        for i in range(len(pts)):
            j = (i + 1) % len(pts)
            P.cara([p[i], p[j], q[j], q[i]], mats.get(tipos[i], mats['c']))
    if tapa:
        P.cara(A[-1], tapa)


def rect(P, u0, u1, z0, z1, o, mat):
    P.cara([(u0, -o, z0), (u1, -o, z0), (u1, -o, z1), (u0, -o, z1)], mat)


def disco(P, u, z, o, R, mat, n=20, achata=1.):
    n = (n, 10, 6)[kit.NIVEL]
    P.cara([(u + R * math.cos(TAU * i / n), -o, z + R * achata * math.sin(TAU * i / n)) for i in range(n)], mat)


# ---------------------------------------------------------------- fachadas
def ven(P, r, u0, u1, z0, z1, uc, w, zi, zs, E, arco='recto', cruz=(2, 3), o=0., front=None, luz=.12, persianas=False, repisa=True, jamba=True):
    """Paño con su ventana. Más ligera que la de estilos_casas: hay miles"""
    cristal = ec.vidrio(r, luz)
    muro, marco, trim = E['muro'], E['marco'], E['trim']
    if kit.NIVEL == 2:
        # De muy lejos el paño lo pone piso() entero
        return rect(P, uc - w / 2, uc + w / 2, zi, zs + (w * .3 if arco == 'medio' else 0), o + .03, cristal)
    P.vano(u0, u1, z0, z1, o, uc, w, zi, zs, muro, cristal, .28, arco, dentro=trim, n=1 if arco == 'recto' else 8)
    h = w / 2
    if kit.NIVEL:
        if jamba:
            rect(P, uc - h - .17, uc - h, zi, zs, o + .04, trim), rect(P, uc + h, uc + h + .17, zi, zs, o + .04, trim)
            rect(P, uc - h - .2, uc + h + .2, zs + (h if arco == 'medio' else .0), zs + .24 + (h if arco == 'medio' else 0.), o + .05, trim)
        return
    of, g = o - .2, .065
    alza = {'recto': 0, 'medio': h * .97, 'bajo': h * .33}[arco]
    for a, b in ((uc - h, uc - h + g), (uc + h - g, uc + h)):
        rect(P, a, b, zi, zs, of, marco)
    rect(P, uc - h, uc + h, zi, zi + g, of, marco), rect(P, uc - h, uc + h, zs - g, zs, of, marco)
    for k in range(1, cruz[0]):
        u = uc - h + w * k / cruz[0]
        rect(P, u - .03, u + .03, zi, zs + alza, of + .01, marco)
    for k in range(1, cruz[1]):
        z = zi + (zs - zi) * k / cruz[1]
        rect(P, uc - h, uc + h, z - .025, z + .025, of, marco)
    if repisa:
        P.caja(uc - h - .22, uc + h + .22, o, o + .16, zi - .13, zi, trim, sin='a')
    if jamba:
        for s in (-1, 1):
            a, b = sorted((uc + s * h, uc + s * (h + .17)))
            P.caja(a, b, o, o + .07, zi, zs, trim, sin='at')
        if arco == 'recto':
            P.caja(uc - h - .2, uc + h + .2, o, o + .1, zs, zs + .24, trim, sin='a')
        elif arco == 'medio':
            P.rosca(uc, w, zs, o, .18, .08, trim, 'medio', 8)
        else:
            for a, b in ((-1, 0), (0, 1)):
                P.cara([(uc + a * (h + .2), -(o + .08), zs + (.0 if a else h * .35)), (uc + b * (h + .2), -(o + .08), zs + (0. if b else h * .35)),
                        (uc + b * (h + .2), -(o + .08), zs + .22 + (0. if b else h * .35)), (uc + a * (h + .2), -(o + .08), zs + .22 + (0. if a else h * .35))], trim)
    y = zs + .24 + (h if arco == 'medio' else 0)
    if front == 'tri':
        ec.silueta(P, [(uc - h - .38, y), (uc + h + .38, y), (uc + h + .38, y + .1), (uc, y + .55), (uc - h - .38, y + .1)], o, o + .24, trim)
    elif front == 'curvo':
        ec.silueta(P, [(uc - h - .38, y), (uc + h + .38, y), (uc + h + .3, y + .16), (uc + h * .55, y + .36), (uc, y + .44), (uc - h * .55, y + .36), (uc - h - .3, y + .16)], o, o + .22, trim)
    elif front == 'recto':
        P.caja(uc - h - .36, uc + h + .36, o, o + .26, y + .05, y + .2, trim, sin='a')
        P.caja(uc - .14, uc + .14, o, o + .16, zs - .02, y + .05, trim, sin='at')
    if persianas:
        for s in (-1, 1):
            a, b = sorted((uc + s * (h + .06), uc + s * (h * 1.92 + .02)))
            P.caja(a, b, o, o + .06, zi, zs, E['persiana'], sin='at')


def balcon(P, u0, u1, z, vuelo, trim, reja='pc_negro', macizo=False):
    P.caja(u0, u1, 0, vuelo, z - .17, z, trim, sin='a')
    if kit.NIVEL == 2:
        return
    if macizo:
        P.caja(u0, u1, vuelo - .16, vuelo, z, z + .78, trim)
        for u in (u0, u1 - .16):
            P.caja(u, u + .16, 0, vuelo - .16, z, z + .78, trim)
        return
    if kit.NIVEL == 1:
        P.caja(u0, u1, vuelo - .05, vuelo, z + .86, z + .96, reja)
        return
    o = vuelo - .04
    P.caja(u0, u1, o - .03, o + .03, z + .92, z + .98, reja)
    rect(P, u0, u1, z + .1, z + .14, o, reja), rect(P, u0, u1, z + .74, z + .77, o, reja)
    k = max(4, round((u1 - u0) / .17))
    for i in range(k + 1):
        u = u0 + .01 + (u1 - u0 - .02) * i / k
        rect(P, u - .013, u + .013, z, z + .92, o, reja)
    for u in (u0 + .02, u1 - .02):
        P.cara([(u, 0, z + .92), (u, -o, z + .92), (u, -o, z + .98), (u, 0, z + .98)], reja)
        for i in range(1, 4):
            q = o * i / 4
            P.cara([(u, -(q - .013), z), (u, -(q + .013), z), (u, -(q + .013), z + .92), (u, -(q - .013), z + .92)], reja)
    for u in (u0 + .25, u1 - .25):
        P.tronco((u - .1, u + .1, 0, .1), z - .55, (u - .1, u + .1, 0, vuelo * .75), z - .17, trim, sin='at')


def macetas(P, r, uc, w, z, o):
    f = r.choice(['pc_f1', 'pc_f1', 'pc_f2', 'pc_f3', 'pc_f4'])
    if kit.NIVEL == 0:
        P.caja(uc - w / 2, uc + w / 2, o, o + .2, z, z + .2, 'barro')
        n = max(3, round(w / .3))
        for i in range(n):
            u = uc - w / 2 + w * (i + .5) / n
            h = z + .32 + .09 * ((i * 7) % 3)
            P.torno(u, o + .1, [(.12, z + .18), (.2, h), (.0, h + .13)], f if i % 3 else 'pc_seto', 5)


def toldo(P, u0, u1, z, vuelo, ab):
    if kit.NIVEL == 2:
        return P.cara([(u0, 0, z), (u1, 0, z), (u1, -vuelo, z - .7), (u0, -vuelo, z - .7)], ab[0])
    n = max(3, round((u1 - u0) / (.5 if kit.NIVEL == 0 else 1.)))
    for k in range(n):
        a, b = u0 + (u1 - u0) * k / n, u0 + (u1 - u0) * (k + 1) / n
        P.cara([(a, 0, z), (b, 0, z), (b, -vuelo, z - .7), (a, -vuelo, z - .7)], ab[k % 2])
        P.cara([(a, -vuelo, z - .7), (b, -vuelo, z - .7), (b, -vuelo, z - .92), ((a + b) / 2, -vuelo, z - 1.), (a, -vuelo, z - .92)], ab[k % 2])
    for u in (u0, u1):
        P.cara([(u, 0, z), (u, -vuelo, z - .7), (u, 0, z - .7)], ab[0])


def bajo(P, r, w, E, entrada=True):
    """Planta baja: tiendas, arcos, portales o entrada sobria. Regresa su altura"""
    h, tipo, trim, muro = E['h0'], E['bajo'], E['trim'], E['zoc']
    n = max(1, round(w / E['vano0']))
    a = w / n
    pu = r.randrange(n) if entrada else -1
    luces = [r.random() for _ in range(n)]
    ab = E['toldo']
    F = dict(E, muro=muro)
    if kit.NIVEL == 2:
        rect(P, 0, w, 0, h, 0, muro)
        rect(P, .5, w - .5, .5, h - 1., .04, 'sombra' if tipo == 'portal' else 'vidrio_luz' if luces[0] < .5 else 'vidrio')
        if ab and tipo in ('tiendas', 'deco') and w > 5:
            toldo(P, .6, w - .6, 3.3, 1.4, ab)
        return h
    if tipo == 'portal':
        g = .85 if a > 3.3 else .7
        for i in range(n):
            u = a * i
            P.vano(u, u + a, 0, h, 0, u + a / 2, a - g, 0, h - .75 - (a - g) / 2, muro, None, .6, 'medio', n=8)
            if kit.NIVEL == 0:
                P.vano(u, u + a, 0, h, -.6, u + a / 2, a - g, 0, h - .75 - (a - g) / 2, muro, None, .01, 'medio', n=8)
                P.rosca(u + a / 2, a - g, h - .75 - (a - g) / 2, 0, .22, .07, trim, 'medio', 8)
                P.caja(u + a / 2 - .16, u + a / 2 + .16, 0, .16, h - .8, h - .3, trim, sin='at')
                # Farol colgado bajo el arco
                P.caja(u + a / 2 - .14, u + a / 2 + .14, -1.94, -1.66, h - 1.75, h - 1.3, 'pc_foco')
                rect(P, u + a / 2 - .01, u + a / 2 + .01, h - 1.3, h - .4, -1.8, 'pc_negro')
            for s in (0, a):
                q = g / 2 + .06
                P.caja(max(0, u + s - q), min(w, u + s + q), -.62, .07, 0, .5, trim)
                P.caja(max(0, u + s - q), min(w, u + s + q), -.62, .07, h - .95 - (a - g) / 2, h - .75 - (a - g) / 2, trim)
        P.cara([(0, 0, h - .35), (w, 0, h - .35), (w, 3.4, h - .35), (0, 3.4, h - .35)], 'pc_blanco')
        for i in range(n):
            u = a * i
            mat = E['tienda'] if i % 2 else E['tienda2']
            rect(P, u, u + a, 0, h, -3.4, mat)
            rect(P, u + .3, u + a - .3, .7, 2.75, -3.36, 'vidrio_luz' if luces[i] < .75 else 'vidrio')
            rect(P, u + .3, u + a - .3, 2.9, 3.3, -3.35, 'pc_oro' if i == pu else 'pc_blanco')
            rect(P, u + a / 2 - .03, u + a / 2 + .03, .7, 2.75, -3.33, mat)
        for u in (.0, w):
            P.cara([(u, 0, 0), (u, 3.4, 0), (u, 3.4, h), (u, 0, h)], muro)
    elif tipo == 'arcos':
        for i in range(n):
            u, c = a * i, a * i + a / 2
            v = min(2.1, a * .68)
            zs = h - 1.15 - v / 2
            if i == pu:
                P.vano(u, u + a, 0, h, 0, c, v, 0, zs, muro, E['porton'], .4, 'medio', n=8)
                if kit.NIVEL == 0:
                    rect(P, c - .03, c + .03, 0, zs + v * .45, -.36, 'pc_oro')
                    rect(P, c - v / 2, c + v / 2, zs - .05, zs + .08, -.35, trim)
            else:
                F2 = dict(F, marco=E['tienda'])
                ven(P, r, u, u + a, 0, h, c, v, .6, zs, F2, 'medio', (3, 2), luz=.45, jamba=False)
            if kit.NIVEL == 0:
                P.rosca(c, v, zs, 0, .3, .09, trim, 'medio', 8)
                P.caja(c - .17, c + .17, 0, .2, zs + v / 2 - .05, zs + v / 2 + .5, trim, sin='a')
            if ab and i != pu and luces[i] < .55:
                toldo(P, c - v / 2 - .15, c + v / 2 + .15, zs + .55, 1.25, ab)
    elif tipo == 'sobrio':
        for i in range(n):
            u, c = a * i, a * i + a / 2
            if i == pu:
                P.vano(u, u + a, 0, h, 0, c, 1.7, 0, 2.7, muro, E['porton'], .45, 'medio', n=8)
                if kit.NIVEL == 0:
                    P.rosca(c, 1.7, 2.7, 0, .26, .1, trim, 'medio', 8, zi=0)
                    P.caja(c - .7, c + .7, 0, .5, 0, .14, trim)
            else:
                ven(P, r, u, u + a, 0, h, c, 1.15, 1.1, 2.95, F, 'recto', (2, 3), luz=.3, front='recto')
                if kit.NIVEL == 0:
                    for k in range(7):
                        rect(P, c - .5 + k / 6 - .013, c - .5 + k / 6 + .013, 1.1, 2.95, .1, 'pc_negro')
    elif tipo == 'deco':
        rect(P, 0, w, 0, .55, .06, 'pc_marmol2')
        rect(P, 0, w, h - .95, h, 0, muro)
        for i in range(n):
            u, c = a * i, a * i + a / 2
            P.caja(u - .0, u + .32, -.3, .06, .0, h - .9, 'pc_marmol2' if E.get('pilar', True) else trim, sin='at')
            rect(P, u + .32, u + a, .55, h - .95, -.12, E['porton'] if i == pu else 'vidrio_luz' if luces[i] < .7 else 'vidrio')
            rect(P, u + .32, u + a, 2.75, 2.9, -.08, trim)
            rect(P, c - .03, c + .08, .55, 2.75, -.08, trim)
        rect(P, w - .3, w, 0, h - .9, .06, 'pc_marmol2')
        # Marquesina con su línea de luz
        P.caja(.3, w - .3, 0, 1.5, h - .95, h - .72, trim)
        rect(P, .35, w - .35, h - .9, h - .78, 1.53, 'pc_foco')
    else:
        # Tiendas con frente de madera pintada
        rect(P, 0, w, h - .7, h, 0, muro)
        for i in range(n + 1):
            u = a * i
            P.caja(max(0, u - .28), min(w, u + .28), -.3, .05, 0, h - .7, muro, sin='at')
        for i in range(n):
            u0, u1 = a * i + .28, a * (i + 1) - .28
            c = (u0 + u1) / 2
            mat = E['tienda'] if (i // 2) % 2 == 0 else E['tienda2']
            rect(P, u0, u1, 0, .6, -.1, mat)
            rect(P, u0, u1, .6, h - 1.3, -.22, 'vidrio_luz' if luces[i] < .6 else 'vidrio')
            P.caja(u0, u1, -.2, .12, h - 1.3, h - .7, mat, sin='a')
            if kit.NIVEL == 0:
                rect(P, u0 + .2, u1 - .2, h - 1.14, h - 1.1, .13, 'pc_oro'), rect(P, u0 + .2, u1 - .2, h - .9, h - .86, .13, 'pc_oro')
                for u in (u0, c - .04, u1 - .08):
                    rect(P, u, u + .08, .6, h - 1.3, -.17, mat)
                rect(P, u0, u1, h - 1.95, h - 1.87, -.17, mat)
                if i == pu:
                    rect(P, c - .5, c + .5, 0, 2.4, -.15, E['porton']), rect(P, c - .33, c + .33, 1., 2.2, -.13, 'vidrio2')
            if ab and luces[i] > .4:
                toldo(P, u0 - .1, u1 + .1, h - .72, 1.45, ab)
    return h


def piso(P, r, w, z, F, E):
    """Un piso con sus ventanas, balcones y molduras"""
    h = F['h']
    n = max(1, round(w / E['vano']))
    a = w / n
    if kit.NIVEL == 2:
        rect(P, 0, w, z, z + h, 0, E['muro'])
    v = min(F.get('w', 1.15), a * .62)
    zi, zs = z + F.get('sube', .55), z + F.get('alto', 2.45)
    arco = F.get('arco', 'recto')
    if arco == 'medio':
        zs -= v / 2
    mirador = F.get('mirador', ())
    for i in range(n):
        u, c = a * i, a * i + a / 2
        fr = F.get('front')
        if fr == 'alterna':
            fr = 'tri' if i % 2 else 'curvo'
        if F.get('tira'):
            # Ventana corrida de los años treinta
            ven(P, r, u, u + a, z, z + h, c, a - .35, zi, zs, E, 'recto', (3, 2), luz=.12, repisa=False, jamba=False)
            continue
        dentro = i - n // 2 in mirador or (i in mirador and n < 3)
        ven(P, r, u, u + a, z, z + h, c, v, zi, zs, E, arco, F.get('cruz', (2, 3)), front=None if dentro else fr, persianas=F.get('persianas', False) and a > v * 2.05,
            repisa=F.get('sube', .55) > .25, luz=.13)
        if dentro:
            # Mirador de cristales con su sombrerito
            b, s = v / 2 + .42, .95
            P.caja(c - b, c + b, 0, s, z + .05, z + .75, E['mira'], sin='a')
            P.caja(c - b, c + b, 0, s, z + h - .55, z + h + .05, E['mira'], sin='a')
            gl = ec.vidrio(r, .2)
            rect(P, c - b + .08, c + b - .08, z + .75, z + h - .55, s - .05, gl)
            for q in (-1, 1):
                P.cara([(c + q * (b - .05), 0, z + .75), (c + q * (b - .05), -s + .05, z + .75), (c + q * (b - .05), -s + .05, z + h - .55), (c + q * (b - .05), 0, z + h - .55)], gl)
            if kit.NIVEL == 0:
                for t in (-1, -.34, .34, 1):
                    rect(P, c + t * (b - .06) - .06, c + t * (b - .06) + .06, z + .75, z + h - .55, s, E['mira'])
                rect(P, c - b, c + b, z + h - 1.2, z + h - 1.1, s, E['mira'])
            if F.get('remata'):
                P.tronco((c - b - .1, c + b + .1, 0, s + .1), z + h + .05, (c - b * .4, c + b * .4, 0, .25), z + h + .85, E['techo'], sin='a')
        elif F.get('balcon') == 'ind' or (F.get('balcon') == 'salta' and i % 2 == 0):
            balcon(P, c - v / 2 - .4, c + v / 2 + .4, z + .1, .7, E['trim'], macizo=F.get('macizo', False))
        elif F.get('flores') and r.random() < .5:
            macetas(P, r, c, v + .1, zi - .02, .1)
    if F.get('balcon') == 'corr' and w > 2.2:
        balcon(P, .12, w - .12, z + .1, .85, E['trim'], macizo=F.get('macizo', False))
    return z + h


def fachada(P, r, w, E, entrada=True):
    z = bajo(P, r, w, E, entrada)
    z1 = z
    for F in E['pisos']:
        z = piso(P, r, w, z, F, E)
    k = E.get('orden')
    if k and kit.NIVEL < 2 and w > 3:
        # Pilastras de alto a bajo entre ventana y ventana, o sillares en las orillas
        n = max(1, round(w / E['vano']))
        if k == 'pilastras':
            for i in range(n + 1):
                u = min(w - .27, max(.27, w * i / n))
                P.caja(u - .25, u + .25, 0, .14, z1 + .12, z - .5, E['trim'], sin='at')
                P.caja(u - .34, u + .34, 0, .22, z - .9, z - .5, E['trim'], sin='a')
        elif k == 'sillares' and kit.NIVEL == 0:
            for u, s in ((0, 1), (w, -1)):
                q, i = z1 + .1, 0
                while q < z - .5:
                    a, b = sorted((u, u + s * (.62 if i % 2 else .4)))
                    P.caja(a, b, 0, .07, q, q + .4, E['trim'], sin='at')
                    q += .46
                    i += 1
        elif k == 'nervios':
            for i in range(n + 1):
                u = min(w - .14, max(.14, w * i / n))
                P.caja(u - .13, u + .13, 0, .3, z1 + .1, z + .5, E['trim'], sin='a')
    return z


def trasera(P, r, w, E, z):
    """La que da al patio: aplanada y con ventanas sencillas"""
    rect(P, 0, w, 0, z, 0, 'pc_medianera')
    n = max(1, round(w / 3.4))
    q = 1.1
    while q < z - 2:
        for i in range(n):
            c = w * (i + .5) / n
            m = ec.vidrio(r, .2)
            if kit.NIVEL == 0:
                rect(P, c - .62, c + .62, q - .1, q + 1.8, .03, E['marco'])
            rect(P, c - .52, c + .52, q, q + 1.7, .05, m)
        q += 3.3


# ---------------------------------------------------------------- techos
def lucarna(P, r, u, z, E, tipo, h=2.1):
    v = ec.vidrio(r, .2)
    t, m = E['trim'], E['techo']
    if tipo == 'ojo':
        P.caja(u - .62, u + .62, -1.5, -.1, z + .2, z + 1.3, m, sin='a')
        disco(P, u, z + 1.15, .0, .78, t), disco(P, u, z + 1.15, .04, .5, v)
        P.torno(u, -.75, [(.7, z + 1.3), (.45, z + 1.75), (0, z + 1.9)], m, 6)
        return
    b = .62
    P.caja(u - b, u + b, -1.9, -.06, z + .1, z + h, m, sin='a')
    rect(P, u - b - .06, u + b + .06, z + .1, z + h, -.04, t)
    rect(P, u - .42, u + .42, z + .4, z + h - .12, .0, v)
    if kit.NIVEL == 0:
        rect(P, u - .03, u + .03, z + .4, z + h - .12, .02, E['marco'])
    if tipo == 'tri':
        ec.silueta(P, [(u - b - .16, z + h), (u + b + .16, z + h), (u, z + h + .62)], -1.9, .1, t, m)
    elif tipo == 'curva':
        ec.silueta(P, [(u - b - .14, z + h), (u + b + .14, z + h), (u + b * .75, z + h + .32), (u, z + h + .48), (u - b * .75, z + h + .32)], -1.9, .1, t, m)
    else:
        P.caja(u - b - .14, u + b + .14, -1.9, .12, z + h, z + h + .16, t)


def cupula(P, u, o, R, z, tipo, mat, trim='pc_cantera', remate='pc_oro', gajos=0):
    """Remates de cobre: 'bulbo', 'campana', 'media', 'cono', 'pagoda', 'casco'"""
    perf = {
        'media': [(1., 0), (.98, .26), (.86, .55), (.66, .8), (.38, .98), (.16, 1.05)],
        'campana': [(1.14, 0), (.98, .3), (.86, .72), (.6, 1.12), (.3, 1.42), (.16, 1.8), (.1, 2.2)],
        'bulbo': [(.9, 0), (1.06, .28), (1.05, .62), (.8, 1.02), (.42, 1.35), (.18, 1.72), (.1, 2.3)],
        'cono': [(1.2, 0), (.82, .75), (.48, 1.6), (.2, 2.45), (.07, 3.1)],
        'pagoda': [(1.28, 0), (.9, .34), (.72, .8), (.66, 1.0), (.8, 1.06), (.46, 1.5), (.2, 2.1), (.08, 2.8)],
        'casco': [(1.04, 0), (1.0, .5), (.82, .95), (.5, 1.22), (.44, 1.24), (.42, 1.7), (.56, 1.76), (.3, 2.1), (.06, 2.7)],
    }[tipo]
    P.torno(u, o, [(R * a, z + R * b) for a, b in perf], mat, 24, liso=True)
    if gajos and kit.NIVEL == 0:
        for k in range(gajos):
            t = TAU * k / gajos
            for (a, b), (c, d) in zip(perf, perf[1:]):
                q = [(R * x + .05) for x in (a, c)]
                dx, dy = -math.sin(t) * .06, math.cos(t) * .06
                P.cara([(u + q[0] * math.cos(t) - dx, -(o + q[0] * math.sin(t) - dy), z + R * b + .03), (u + q[0] * math.cos(t) + dx, -(o + q[0] * math.sin(t) + dy), z + R * b + .03),
                        (u + q[1] * math.cos(t) + dx, -(o + q[1] * math.sin(t) + dy), z + R * d + .03), (u + q[1] * math.cos(t) - dx, -(o + q[1] * math.sin(t) - dy), z + R * d + .03)], trim)
    a, b = perf[-1]
    top = z + R * b
    P.torno(u, o, [(max(.1, R * a), top), (.26, top + .25), (.0, top + .55)], remate, 8)
    if kit.NIVEL < 2:
        P.torno(u, o, [(.05, top + .4), (.0, top + 1.9)], remate, 5)


def torreon(P, r, u, o, R, z0, z1, E, tipo, n_ven=8):
    """Torrecilla redonda con ventanas y cúpula"""
    t = E['trim']
    P.torno(u, o, [(R, z0), (R, z1)], E['muro'], 24, liso=True)
    for z in (z1 - .5, z1):
        P.torno(u, o, [(R, z - .1), (R + .28, z), (R + .28, z + .2), (R - .1, z + .3)], t, 24, liso=False)
    k = z0 + 1.
    while k < z1 - 2.2:
        for i in range(n_ven):
            a = TAU * (i + .5) / n_ven
            m = ec.vidrio(r, .25)
            for g, s, q, mat in ((.52, .03, .16, t), (.36, .06, 0, m)):
                if kit.NIVEL == 2 and mat == t:
                    continue
                c, d = math.cos(a), math.sin(a)
                x, y = u + (R + s) * c, o + (R + s) * d
                P.cara([(x + d * g, -(y - c * g), k - q), (x - d * g, -(y + c * g), k - q), (x - d * g, -(y + c * g), k + 1.75 + q), (x + d * g, -(y - c * g), k + 1.75 + q)], mat)
        k += 3.3
    cupula(P, u, o, R + .12, z1 + .28, tipo, E['cupula'])


def tubos(P, u, o, z, n=3):
    for i in range(n):
        P.torno(u + (i - (n - 1) / 2) * .42, o, [(.15, z), (.11, z + .75)], 'barro', 6)


def techo(P, r, pts, tipos, z, E):
    """Cornisa y techo sobre cualquier planta. Regresa la altura de arriba"""
    t, muro = E['trim'], E['muro']
    v = E.get('alero', .5)
    moldura(P, pts, tipos, [(0, z - .55), (.12, z - .5), (.16, z - .18), (v, z), (v, z + .24), (0, z + .3)] if kit.NIVEL < 2 else [(0, z - .4), (v, z), (v, z + .24), (0, z + .3)], t)
    k, tipo = len(pts), E['remate']
    if kit.NIVEL == 0 and E.get('canecillos', True):
        for i in range(k):
            if tipos[i] == 'c':
                L = _n(pts[i], pts[(i + 1) % k])[2]
                Q = dm.Pieza()
                m = int(L / .85)
                for j in range(m):
                    u = L * (j + .5) / m
                    Q.caja(u - .1, u + .1, 0, v - .08, z - .28, z - .02, t, sin='at')
                pega(P, Q, pts[i], pts[(i + 1) % k])
    z += .28
    if tipo in ('mansarda', 'mansarda2', 'panza'):
        m = E.get('mh', 3.3)
        capas = {'mansarda': [(.12, 0), (-1.15, 1.)], 'mansarda2': [(.12, 0), (-.8, .82), (-2.4, 1.05)], 'panza': [(.1, 0), (.02, .3), (-.35, .66), (-1.5, 1.)]}[tipo]
        # Las esquinas muy agudas no aguantan que se meta tanto
        lim = E.get('mete', 1.)
        anillos(P, pts, tipos, [({'c': o * (lim if o < 0 else 1), 'p': min(0, o) * lim * .9}, z + m * q) for o, q in capas], {'c': E['techo'], 'p': E['techo'], 'm': 'pc_medianera'}, 'pc_zinc')
        arriba = z + m * capas[-1][1]
        if kit.NIVEL < 2:
            q = capas[-1][0] * lim
            A = desplaza(pts, [q if x == 'c' else q * .9 if x == 'p' else 0. for x in tipos])
            moldura(P, A, tipos, [(0, arriba - .1), (.14, arriba), (.0, arriba + .2)], E.get('crestas', 'pc_cobre'))
        for i in range(k):
            L = _n(pts[i], pts[(i + 1) % k])[2]
            if tipos[i] == 'c' and L > 2.4 and E.get('lucarna'):
                Q = dm.Pieza()
                n = max(1, round(L / E['vano']))
                for j in range(n):
                    if E['lucarna'] == 'mezcla':
                        lucarna(Q, r, L * (j + .5) / n, z, E, 'ojo' if j % 2 else 'curva')
                    else:
                        lucarna(Q, r, L * (j + .5) / n, z, E, E['lucarna'])
                pega(P, Q, pts[i], pts[(i + 1) % k])
    elif tipo == 'azotea':
        # Pretil: balaustrada o macizo, y la vida de arriba
        arriba = z + 1.
        P.cara([(x, -y, z) for x, y in pts], 'pc_azotea')
        if E.get('balaustre'):
            for a, b in ((z, z + .16), (z + .8, z + 1.)):
                moldura(P, pts, tipos, [(-.32, a), (.02, a), (.02, b), (-.32, b)], t)
            for i in range(k):
                if tipos[i] != 'c':
                    continue
                L = _n(pts[i], pts[(i + 1) % k])[2]
                Q = dm.Pieza()
                n = max(1, round(L / E['vano']))
                for j in range(n + 1):
                    u = min(L - .22, max(.22, L * j / n))
                    Q.caja(u - .2, u + .2, -.36, .06, z, z + 1.1, t)
                    if kit.NIVEL == 0 and j < n:
                        for q in range(1, 6):
                            x = u + (L / n) * q / 6
                            Q.caja(x - .07, x + .07, -.24, -.08, z + .16, z + .8, t, sin='t')
                    if E.get('jarrones') and kit.NIVEL < 2 and j % 2 == 0:
                        Q.torno(u, -.15, [(.12, z + 1.1), (.09, z + 1.3), (.26, z + 1.6), (.3, z + 1.85), (.0, z + 2.05)], t, 7)
                if kit.NIVEL:
                    rect(Q, 0, L, z + .1, z + .85, -.15, t)
                pega(P, Q, pts[i], pts[(i + 1) % k])
        else:
            moldura(P, pts, tipos, [(-.3, z), (-.3, z + .95), (.06, z + .95), (.06, z + .8), (0, z + .8), (0, z - .05)], muro)
        for i in range(k):
            if tipos[i] != 'c':
                L = _n(pts[i], pts[(i + 1) % k])[2]
                Q = dm.Pieza()
                Q.caja(0, L, -.25, 0, z, z + .9, 'pc_medianera')
                pega(P, Q, pts[i], pts[(i + 1) % k])
    # Chimeneas sobre las medianeras
    for i in range(k):
        if tipos[i] == 'm' and E.get('chimenea', True):
            a, b = pts[i], pts[(i + 1) % k]
            d, n, L = _n(a, b)
            if L < 4:
                continue
            Q = dm.Pieza()
            s = random.Random(E['sem'] + i)
            f = s.uniform(.3, .62)
            alto = arriba + s.uniform(.6, 1.5)
            Q.caja(L * f - .9, L * f + .9, -.62, -.03, z, alto, 'pc_ladrillo' if E.get('chim') else 'pc_medianera')
            Q.caja(L * f - 1., L * f + 1., -.7, .0, alto, alto + .16, t)
            if kit.NIVEL < 2:
                tubos(Q, L * f, -.33, alto + .16, 4)
            pega(P, Q, a, b)
    return arriba


def edificio(P, r, pts, tipos, E, entrada=None):
    """Levanta la casa completa. entrada: orillas con puerta (todas si falta)"""
    k = len(pts)
    z = E['h0'] + sum(F['h'] for F in E['pisos'])
    for i in range(k):
        a, b = pts[i], pts[(i + 1) % k]
        L = _n(a, b)[2]
        Q = dm.Pieza()
        if tipos[i] == 'c':
            fachada(Q, r, L, E, entrada is None or i in entrada)
        elif tipos[i] == 'p':
            trasera(Q, r, L, E, z)
        else:
            rect(Q, 0, L, 0, z + .3, 0, 'pc_medianera')
        pega(P, Q, a, b)
    # Molduras de piso a piso
    q = E['h0']
    if kit.NIVEL < 2:
        moldura(P, pts, tipos, [(0, 0), (.1, 0), (.1, .42), (0, .5)] if E['bajo'] in ('arcos', 'sobrio') else [(0, q - .12), (0, q - .1)], E['trim'])
        moldura(P, pts, tipos, [(0, q - .22), (.26, q - .08), (.26, q + .06), (0, q + .12)], E['trim'])
    for j, F in enumerate(E['pisos'][:-1]):
        q += F['h']
        if kit.NIVEL == 0 or j == 0:
            moldura(P, pts, tipos, [(0, q - .1), (.13, q - .05), (.13, q + .08), (0, q + .1)], E['trim'])
    return techo(P, r, pts, tipos, z, E)


def cimenta(P, pts, hondo=3.):
    """Base que baja por el terreno siguiendo la planta: para las que no son un rectángulo"""
    k = len(pts)
    for i in range(k):
        (a, b), (c, d) = pts[i], pts[(i + 1) % k]
        P.cara([(a, -b, -hondo), (c, -d, -hondo), (c, -d, .04), (a, -b, .04)], 'pc_cantera2')


def planta(w, d):
    return [(-w / 2, 0), (w / 2, 0), (w / 2, -d), (-w / 2, -d)], ['c', 'm', 'p', 'm']


def esquina(ang, corte=4., d=12., redondo=0, tope=24.):
    """Planta de una esquina de `ang` grados: la punta en (0, 0), viendo hacia +o, con sus dos alas a escuadra para
    que la casa de junto pegue. corte: metros que se ochava la punta; redondo: en cuántas caras se redondea"""
    t = math.radians(ang) / 2
    e1, e2 = (math.sin(t), -math.cos(t)), (-math.sin(t), -math.cos(t))
    justo = d / math.tan(t)
    L = min(tope, justo + (2. if ang > 78 else 0.)) if ang < 112 else justo + 4.
    L = max(L, corte + 3.2)
    n1, n2 = (math.cos(t), math.sin(t)), (-math.cos(t), math.sin(t))
    p = lambda e, s: (e[0] * s, e[1] * s)
    if redondo:
        # Arco tangente a los dos lados
        R = corte * math.tan(t)
        c = (0., -corte / math.cos(t))
        a0, a1 = math.atan2(n2[1], n2[0]), math.atan2(n1[1], n1[0])
        punta = [(c[0] + R * math.cos(a0 + (a1 - a0) * k / redondo), c[1] + R * math.sin(a0 + (a1 - a0) * k / redondo)) for k in range(redondo + 1)]
    else:
        punta = [p(e2, corte), p(e1, corte)]
    A, B = p(e1, L), p(e2, L)
    pts, tipos = punta + [A], ['c'] * len(punta)
    if L > justo + .5:
        pts += [(A[0] - n1[0] * d, A[1] - n1[1] * d), (0., -d / math.sin(t)), (B[0] - n2[0] * d, B[1] - n2[1] * d), B]
        tipos += ['m', 'p', 'p', 'm', 'c']
    else:
        pts += [(0., -L / math.cos(t)), B]
        tipos += ['m', 'm', 'c']
    return pts, tipos


# ---------------------------------------------------------------- estilos
def _pisos(r, n, h, **primero):
    """n pisos: el noble, los de en medio y el último más bajito"""
    out = []
    for k in range(n):
        F = dict(h=h - (.35 if k == n - 1 and n > 2 else 0) + (.35 if k == 0 else 0))
        F['alto'] = F['h'] - (.75 if k else .85)
        F['sube'] = .6
        out.append(F)
    out[0].update(primero)
    return out


def e_piedra(r, n=None):
    """Piedra clara, balcones corridos y mansarda de cobre viejo"""
    m = r.choice(['pc_marfil', 'pc_marfil', 'pc_crema', 'pc_gris', 'pc_miel', 'pc_rosa', 'pc_perla'])
    n = n or r.choice([3, 4, 4, 5])
    P = _pisos(r, n, 3.25, sube=.12, balcon=r.choice(['corr', 'ind', 'ind']), front=r.choice(['tri', 'curvo', 'alterna', 'recto', None]))
    for F in P[1:-1]:
        F.update(r.choice([{}, dict(balcon='salta', sube=.12), dict(front='recto')]))
    if n > 3:
        P[-1].update(r.choice([dict(balcon='corr', sube=.12), dict(arco='medio'), {}]))
    return dict(muro=m, zoc=m + '_z', trim=r.choice(['pc_cantera', 'pc_cantera', 'pc_blanco']), marco='pc_blanco', pisos=P, h0=r.uniform(4.2, 4.9), vano=r.uniform(2.35, 2.9), vano0=r.uniform(2.7, 3.6),
                bajo=r.choice(['arcos', 'tiendas', 'tiendas', 'arcos']), techo=r.choice(['pc_patina', 'pc_patina', 'pc_patina2', 'pc_patina3', 'pc_pizarra', 'pc_cobre']),
                remate=r.choice(['mansarda', 'mansarda', 'mansarda2', 'panza']), lucarna=r.choice(['tri', 'curva', 'ojo', 'mezcla', 'recta']), orden=r.choice([None, 'sillares', 'pilastras', None]))


def e_neo(r, n=None):
    """Neoclásico: orden de pilastras, balaustrada y jarrones"""
    m = r.choice(['pc_marfil', 'pc_perla', 'pc_crema', 'pc_nata', 'pc_gris', 'pc_vainilla'])
    P = _pisos(r, n or r.choice([2, 3, 3]), 3.6, sube=.12, balcon='ind', macizo=r.random() < .5, front=r.choice(['tri', 'alterna', 'curvo']))
    P[-1].update(r.choice([{}, dict(arco='medio'), dict(front='recto')]))
    return dict(muro=m, zoc=m + '_z', trim='pc_cantera' if m != 'pc_marfil' else 'pc_blanco', marco='pc_oscuro', pisos=P, h0=4.9, vano=r.uniform(2.8, 3.4), vano0=r.uniform(3., 3.8), bajo=r.choice(['portal', 'arcos', 'sobrio', 'portal']),
                techo='pc_patina', remate='azotea', balaustre=True, jarrones=True, orden='pilastras', alero=.62)


def e_color(r, n=None):
    """Casa pintada, con persianas y macetas"""
    m = r.choice(['pc_ocre', 'pc_salmon', 'pc_agua', 'pc_cielo', 'pc_barro', 'pc_vainilla', 'pc_vino', 'pc_oliva', 'pc_azul', 'pc_lila', 'pc_rosado'])
    P = _pisos(r, n or r.choice([2, 3, 3, 4]), 3.15, sube=.12, balcon=r.choice(['ind', 'salta', 'corr']), front=r.choice(['recto', 'curvo', None]))
    for F in P[1:]:
        F.update(persianas=True, flores=True)
    if r.random() < .4:
        P[0]['persianas'] = True
    remate = r.choice(['azotea', 'mansarda', 'azotea', 'teja'])
    return dict(muro=m, zoc=r.choice([m + '_z', 'pc_cantera2', 'pc_perla_z']), trim=r.choice(['pc_blanco', 'pc_cantera']), marco=r.choice(['pc_blanco', 'pc_nogal', 'pc_verde']), pisos=P, h0=r.uniform(3.9, 4.5), vano=r.uniform(2.4, 3.1), vano0=r.uniform(2.6, 3.4),
                bajo=r.choice(['tiendas', 'tiendas', 'arcos', 'sobrio']), techo=r.choice(['pc_patina2', 'pc_cobre', 'pc_pizarra2', 'pc_teja']), remate=remate, balaustre=r.random() < .6, lucarna=r.choice(['tri', 'curva']), orden=r.choice([None, 'sillares']), chim=True)


def e_ladrillo(r, n=None):
    """Ladrillo con cantera en esquinas y ventanas"""
    m = r.choice(['pc_ladrillo', 'pc_ladrillo2', 'pc_ladrillo3'])
    P = _pisos(r, n or r.choice([3, 3, 4]), 3.25, sube=.12, balcon=r.choice(['ind', 'corr', None]), arco=r.choice(['bajo', 'recto', 'medio']))
    for F in P[1:]:
        F.update(arco=r.choice(['bajo', 'recto', 'bajo']))
    return dict(muro=m, zoc=r.choice(['pc_perla_z', 'pc_crema_z', 'pc_gris_z']), trim='pc_cantera', marco=r.choice(['pc_blanco', 'pc_oscuro', 'pc_verde']), pisos=P, h0=r.uniform(4.2, 4.7), vano=r.uniform(2.4, 3.), vano0=r.uniform(2.8, 3.6),
                bajo=r.choice(['arcos', 'tiendas']), techo=r.choice(['pc_patina', 'pc_pizarra', 'pc_cafe', 'pc_cobre']), remate=r.choice(['mansarda', 'panza', 'mansarda2']), lucarna=r.choice(['tri', 'recta', 'ojo']), orden='sillares', chim=True)


def e_deco(r, n=None):
    """Moderna de los años treinta: bandas, nervios y vidrio"""
    m = r.choice(['pc_nata', 'pc_vainilla', 'pc_perla', 'pc_rosado', 'pc_agua', 'pc_nata'])
    tira = r.random() < .55
    P = _pisos(r, n or r.choice([4, 5, 5, 6]), 3.05)
    for F in P:
        F.update(tira=tira, sube=.95 if tira else .7, alto=2.4, cruz=(2, 4))
    if tira:
        P[1].update(balcon='corr', macizo=True)
    return dict(muro=m, zoc=m, trim=r.choice(['pc_blanco', 'pc_cantera', 'pc_blanco']), marco=r.choice(['pc_verde', 'pc_oscuro', 'pc_vinito']), pisos=P, h0=4.3, vano=r.uniform(2.6, 3.4), vano0=3.2, bajo='deco', techo='pc_patina', remate='azotea', balaustre=False,
                orden=None if tira else 'nervios', alero=.3, canecillos=False, chimenea=False)


def e_nuevo(r, n=None):
    """Afrancesada: miradores de cobre, arcos rebajados, techo panzón"""
    m = r.choice(['pc_marfil', 'pc_vainilla', 'pc_rosa', 'pc_nata', 'pc_agua', 'pc_crema', 'pc_rosado'])
    n = n or r.choice([3, 4, 4])
    P = _pisos(r, n, 3.3, sube=.12, balcon='salta', arco='bajo')
    cual = r.choice([(0,), (0,), (-1, 1)])
    for k, F in enumerate(P):
        F.update(arco='bajo' if k < n - 1 else 'medio')
        if k < n - 1:
            F.update(mirador=cual, remata=k == n - 2)
    return dict(muro=m, zoc=r.choice([m + '_z', 'pc_gris_z']), trim=r.choice(['pc_cantera', 'pc_blanco']), marco='pc_nogal', pisos=P, h0=4.6, vano=r.uniform(2.6, 3.2), vano0=r.uniform(3., 3.6), bajo=r.choice(['tiendas', 'arcos']),
                techo=r.choice(['pc_patina', 'pc_patina2', 'pc_cobre']), remate='panza', lucarna=r.choice(['ojo', 'curva', 'mezcla']), orden=None)


ESTILOS = {'piedra': e_piedra, 'neo': e_neo, 'color': e_color, 'ladrillo': e_ladrillo, 'deco': e_deco, 'nuevo': e_nuevo}


def estilo(r, cual, n=None, **cambia):
    E = ESTILOS[cual](r, n)
    a, b = r.sample(['pc_verde', 'pc_vinito', 'pc_marino', 'pc_nogal', 'pc_negro', 'pc_blanco'], 2)
    E.update(sem=r.random(), tienda=a, tienda2=r.choice([a, b]), porton=r.choice(['pc_nogal', 'pc_verde', 'pc_vinito', 'pc_marino']), toldo=r.choice(TOLDOS + [None] * 3), persiana=r.choice(['pc_verde', 'pc_marino', 'pc_nogal', 'pc_blanco', 'pc_vinito']),
             mira=r.choice(['pc_patina3', 'pc_verde', 'pc_nogal', 'pc_blanco']), cupula=r.choice(['pc_patina', 'pc_patina2', 'pc_cobre', 'pc_patina3']))
    if E['bajo'] != 'tiendas' and E['bajo'] != 'arcos':
        E['toldo'] = None if E['bajo'] == 'portal' else E['toldo']
    E.update(cambia)
    if E['remate'] == 'teja':
        E['chimenea'] = False
    return E


def hiedra(P, r, w, h):
    s = random.Random(r.random())
    if kit.NIVEL == 2:
        return
    x0 = s.choice([-1, 1]) * w * .43
    for _ in range(34):
        z = h * s.random() ** 1.2
        x = x0 - math.copysign(abs(s.gauss(0, .08 + z / h * .09) * w), x0)
        if abs(x) < w / 2 - .1:
            R = s.uniform(.28, .5)
            P.torno(x, 0, [(R, z - R * .7), (R * 1.1, z), (R * .4, z + R * .7)], 'pc_seto', 5, giro=s.random())


def casa(w, semilla, cual, n=None, d=None, **cambia):
    r = random.Random(semilla)
    E = estilo(r, cual, n, **cambia)
    # Lo que se le agrega se decide antes: cada nivel gasta distinto azar en las ventanas
    adorno, verde, anuncio = r.random(), r.random(), r.random()
    lado, sube = r.choice([-1, 1]), r.uniform(6, 11)
    P = dm.Pieza()
    pts, tipos = planta(w, d)
    if E['remate'] == 'teja':
        # Techo de teja a dos aguas, con la cumbrera a lo largo
        z = E['h0'] + sum(F['h'] for F in E['pisos'])
        E2 = dict(E, remate='azotea', balaustre=False)
        Q = dm.Pieza()
        for i, t in enumerate(tipos):
            Q = dm.Pieza()
            L = _n(pts[i], pts[(i + 1) % 4])[2]
            fachada(Q, r, L, E2) if t == 'c' else trasera(Q, r, L, E2, z) if t == 'p' else rect(Q, 0, L, 0, z, 0, 'pc_medianera')
            pega(P, Q, pts[i], pts[(i + 1) % 4])
        moldura(P, pts, tipos, [(0, z - .4), (.35, z - .1), (.35, z + .05)], E['trim'])
        ec.dos_aguas_lado(P, w - .3, d, z, 2.6, 0, .55, 'pc_teja', 'pc_medianera', 'pc_nogal')
        P.caja(w * .28 - .5, w * .28 + .5, -d * .7, -d * .7 + .7, z + .8, z + 3.4, 'pc_ladrillo')
        arriba = z + 2.6
    else:
        arriba = edificio(P, r, pts, tipos, E)
    if E['remate'] == 'azotea' and cual != 'deco' and adorno < .5 and kit.NIVEL < 2:
        # Un pabellón chico en la azotea
        P.caja(-w * .22, w * .22, -d * .8, -d * .45, arriba - 1., arriba + 1.8, E['muro'])
        P.tronco((-w * .22 - .3, w * .22 + .3, -d * .8 - .3, -d * .45 + .3), arriba + 1.8, (-w * .1, w * .1, -d * .66, -d * .58), arriba + 3.1, 'pc_patina')
    if cual == 'deco':
        # Remate escalonado al centro
        for k, (q, h) in enumerate(((.34, 1.7), (.2, 3.), (.08, 4.6))):
            P.caja(-w * q, w * q, -3.4 + k * .5, -.1 + k * .06, arriba - 1., arriba - 1. + h, E['muro'] if k < 2 else E['trim'])
    if E.get('torre'):
        # Torrecilla en una orilla de la fachada
        z = E['h0'] + sum(F['h'] for F in E['pisos'])
        R = 1.75
        u = E['torre'] * (w / 2 - R + .1)
        P.torno(u, -.5, [(.15, E['h0'] + .4), (R, E['h0'] + 2.)], E['trim'], 24)
        torreon(P, r, u, -.5, R, E['h0'] + 2., z + 3.6, E, E.get('remata', 'campana'))
    if E.get('fronton') and kit.NIVEL < 3:
        z = E['h0'] + sum(F['h'] for F in E['pisos'])
        b = w * .3
        ec.silueta(P, [(-b, z + .28), (b, z + .28), (0, z + 2.5)], -.5, .25, E['trim'], E['trim'])
        disco(P, 0, z + 1.05, .3, .5, 'pc_bronce')
    if verde < .16 and E['bajo'] != 'portal':
        hiedra(P, random.Random(semilla), w, sube)
    if anuncio < .35 and kit.NIVEL == 0:
        ds.letrero(P, random.Random(semilla), lado * (w / 2 - .4))
    return P


def caja_portal(w, d, alto, h0, vano0):
    """Choques de una casa con portal: se puede caminar bajo los arcos"""
    n = max(1, round(w / vano0))
    out = [[-w / 2, w / 2, -d, -3.4, -.5, alto], [-w / 2, w / 2, -3.4, 0, h0 - .4, alto]]
    for i in range(n + 1):
        u = -w / 2 + w * i / n
        out.append([max(-w / 2, u - .42), min(w / 2, u + .42), -.6, .05, -.5, h0])
    return out


def pon_casa(nombre, w, semilla, cual, n=None, grupo='casa', **cambia):
    d = round(random.Random(semilla + .5).uniform(11, 12.6), 1)
    E = estilo(random.Random(semilla), cual, n, **cambia)
    choque = 'caja'
    if E['bajo'] == 'portal':
        choque = caja_portal(w, d, (E['h0'] + sum(F['h'] for F in E['pisos'])), E['h0'], E['vano0'])
    return C.modelo(nombre, lambda: casa(w, semilla, cual, n, d, **cambia), choque=choque, cimiento='pc_cantera2', grupo=grupo)


def pon_esquina(nombre, ang, semilla, cual, n=None, corte=4., redondo=0, torre=None, grupo=None, **cambia):
    def arma():
        r = random.Random(semilla)
        E = estilo(r, cual, n, **cambia)
        if E['remate'] == 'teja':
            E['remate'] = 'mansarda'
        if ang < 60:
            E['mete'] = .75
        E['chimenea'] = ang > 60 and E.get('chimenea', True)
        P = dm.Pieza()
        pts, tipos = esquina(ang, corte, redondo=redondo)
        arriba = edificio(P, r, pts, tipos, E, None if not redondo else [redondo])
        cimenta(P, pts)
        z = E['h0'] + sum(F['h'] for F in E['pisos'])
        c = -corte * math.cos(math.radians(ang) / 2)
        ancho = 2 * corte * math.sin(math.radians(ang) / 2)
        if torre:
            R = min(ancho * .46, 3.1)
            # La torre va sobre la ochava, volada o desde el techo
            if torre[1]:
                P.torno(0, c - R * .35, [(.2, E['h0'] + .3), (R, E['h0'] + 1.7)], E['trim'], 24)
                torreon(P, r, 0, c - R * .35, R, E['h0'] + 1.7, z + 3.4, E, torre[0])
            else:
                torreon(P, r, 0, c - R - .5, R, z, z + 4.4, E, torre[0])
        elif cual == 'deco':
            for k, (q, h) in enumerate(((3., 2.4), (2., 4.4), (.7, 7.4))):
                P.caja(-q * .7, q * .7, c - 4.6 + k * .5, c - .9 - k * .5, arriba - 1., arriba - 1. + h, E['muro'] if k < 2 else E['trim'])
        return P
    # paseo.gd necesita saber el ángulo y cuánto ocupa sobre cada calle
    pts, _ = esquina(ang, corte, redondo=redondo)
    C.modelo(nombre, arma, choque='malla', cimiento=None, grupo=grupo or 'esquina').update(ang=ang, ala=math.dist(pts[-1], (0, 0)), alto_piso=0)


# ---------------------------------------------------------------- piezas sueltas para lo único
def paso(P, u0, u1, z0, z1, o0, o1, uc, w, zs, mat, trim=None, n=12):
    """Muro grueso con un arco que se cruza de verdad en todos los niveles"""
    n = (n, 8, 5)[kit.NIVEL]
    h = w / 2
    arco = [(uc - h * math.cos(math.pi * k / n), zs + h * math.sin(math.pi * k / n)) for k in range(n + 1)]
    for o in (o0, o1):
        rect(P, u0, uc - h, z0, z1, o, mat), rect(P, uc + h, u1, z0, z1, o, mat)
        for (a, x), (b, y) in zip(arco, arco[1:]):
            P.cara([(a, -o, x), (b, -o, y), (b, -o, z1), (a, -o, z1)], mat)
    for (a, x), (b, y) in zip([(uc - h, z0)] + arco, arco + [(uc + h, z0)]):
        P.cara([(a, -o0, x), (b, -o0, y), (b, -o1, y), (a, -o1, x)], trim or mat)


def columna(P, u, o, z0, z1, R, mat='pc_cantera', n=14):
    h = z1 - z0
    P.caja(u - R * 1.3, u + R * 1.3, o - R * 1.3, o + R * 1.3, z0, z0 + R * .5, mat)
    P.torno(u, o, [(R * 1.2, z0 + R * .5), (R, z0 + R * .9), (R, z0 + h * .4), (R * .84, z1 - R * 1.9), (R * 1.02, z1 - R * 1.7), (R * 1.3, z1 - R * .5)], mat, n, liso=True)
    P.caja(u - R * 1.35, u + R * 1.35, o - R * 1.35, o + R * 1.35, z1 - R * .5, z1, mat)


def figura(P, u, o, z, h, mat, giro=0., pose=0):
    """Estatua de pie: manto, torso, cabeza y brazos"""
    k = h / 1.8
    P.torno(u, o, [(.34 * k, z), (.3 * k, z + .5 * k), (.2 * k, z + 1.0 * k), (.25 * k, z + 1.3 * k), (.2 * k, z + 1.46 * k), (.07 * k, z + 1.52 * k)], mat, 9, liso=True)
    P.torno(u, o, [(.06 * k, z + 1.5 * k), (.12 * k, z + 1.62 * k), (.11 * k, z + 1.74 * k), (0, z + 1.82 * k)], mat, 8, liso=True)
    if kit.NIVEL == 2:
        return
    c, s = math.cos(giro), math.sin(giro)
    f = lambda a, b, q: (u + (a * c - b * s) * k, -(o + (a * s + b * c) * k), z + q * k)
    der = [[(.2, 0, 1.36), (.42, .1, 1.62), (.5, .2, 2.05)], [(.2, 0, 1.36), (.36, .15, 1.08), (.2, .34, 1.06)], [(.2, 0, 1.36), (.5, .2, 1.4), (.78, .34, 1.5)]][pose % 3]
    izq = [[(-.2, 0, 1.36), (-.34, .06, 1.05), (-.26, .2, .82)], [(-.2, 0, 1.36), (-.4, .1, 1.12), (-.3, .3, 1.3)]][pose % 2]
    for b in (der, izq):
        P.tubo([f(*q) for q in b], [.08 * k, .065 * k, .05 * k], mat, 6)
    if pose % 3 == 0:
        P.torno(f(.5, .2, 0)[0], -f(.5, .2, 0)[1], [(.0, z + 2.05 * k), (.12 * k, z + 2.15 * k), (.05 * k, z + 2.35 * k), (0, z + 2.5 * k)], 'pc_oro', 6)


def caballo(P, u, o, z, k, mat, jinete=True):
    """Caballo al paso con su jinete, viendo hacia +o"""
    f = lambda a, b, q: (u + a * k, -(o + b * k), z + q * k)
    P.tubo([f(0, -1.05, 1.3), f(0, -.85, 1.35), f(0, -.3, 1.28), f(0, .4, 1.32), f(0, .75, 1.42)], [.12 * k, .4 * k, .36 * k, .4 * k, .24 * k], mat, 10)
    P.tubo([f(0, .55, 1.42), f(0, .92, 1.85), f(0, 1.02, 2.12)], [.27 * k, .18 * k, .13 * k], mat, 8)
    P.tubo([f(0, .95, 2.18), f(0, 1.2, 2.0), f(0, 1.42, 1.82)], [.13 * k, .12 * k, .07 * k], mat, 8)
    for a, b, pasos in ((-.2, .5, [(0, .0), (.32, .55), (.1, .9)]), (.2, .5, [(0, 0), (0, .6), (0, 1.25)]), (-.2, -.75, [(0, 0), (-.14, .6), (.05, 1.25)]), (.2, -.75, [(0, 0), (.1, .6), (-.12, 1.25)])):
        P.tubo([f(a, b + d, 1.25 - q) for d, q in pasos], [.15 * k, .09 * k, .07 * k], mat, 6)
    P.tubo([f(0, -1.0, 1.42), f(0, -1.3, 1.2), f(0, -1.32, .6)], [.07 * k, .1 * k, .03 * k], mat, 6)
    if jinete:
        P.torno(u, o + -.05 * k, [(.24 * k, z + 1.6 * k), (.2 * k, z + 1.95 * k), (.27 * k, z + 2.3 * k), (.1 * k, z + 2.46 * k), (.13 * k, z + 2.62 * k), (0, z + 2.82 * k)], mat, 9, liso=True)
        for s in (-1, 1):
            P.tubo([f(s * .2, 0, 1.72), f(s * .44, .2, 1.4), f(s * .44, .08, .95)], [.12 * k, .1 * k, .07 * k], mat, 6)
        P.tubo([f(.22, 0, 2.25), f(.48, .3, 2.35), f(.6, .7, 2.6)], [.08 * k, .06 * k, .05 * k], mat, 6)
        P.tubo([f(-.22, 0, 2.25), f(-.34, .2, 1.95), f(-.1, .5, 1.85)], [.08 * k, .06 * k, .05 * k], mat, 6)


# ---------------------------------------------------------------- lugares únicos
def arco_triunfo():
    """Arco del Cobre: la calle pasa por en medio y la gente por los lados"""
    P = dm.Pieza()
    W, D, H = 17.5, 4.6, 24.
    for o0, o1 in ((-D, D),):
        # Cuerpo central y dos cuerpos con paso chico
        paso(P, -10.2, 10.2, 0, H, o0, o1, 0, 17., 9.6, 'pc_marfil', 'pc_cantera')
        for s in (-1, 1):
            a, b = sorted((s * 10.2, s * W))
            paso(P, a, b, 0, H, o0, o1, s * 13.9, 3.2, 4.4, 'pc_marfil', 'pc_cantera', 8)
            P.cara([(s * W, D, 0), (s * W, -D, 0), (s * W, -D, H), (s * W, D, H)], 'pc_marfil')
    pts, t = [(-W, D), (W, D), (W, -D), (-W, -D)], ['c'] * 4
    for z, v, e in ((H, 1.1, .7), (H + 5., .75, .5), (7.2, .3, .35)):
        if z < 10:
            for s in (-1, 1):
                a, b = sorted((s * 10.4, s * W))
                moldura(P, [(a, D), (b, D), (b, -D), (a, -D)], t, [(0, z - .3), (v, z), (v, z + e), (0, z + e + .1)], 'pc_cantera')
        else:
            moldura(P, pts, t, [(0, z - 1.1), (.3, z - .9), (.35, z - .3), (v, z), (v, z + e), (-1., z + e + .1)], 'pc_cantera')
    # Ático
    P.caja(-W, W, -D, D, H + .5, H + 5., 'pc_marfil')
    P.caja(-W + 1.4, W - 1.4, -D + 1., D - 1., H + 5.4, H + 6.6, 'pc_cantera')
    for q in (-1, 1):
        o = q * D
        if kit.NIVEL < 2:
            for s in (-1, 1):
                for u in (10.9, 16.7):
                    columna(P, s * u, o + q * .75, 1.8, H - 1.2, .55, 'pc_cantera', 12)
                    P.caja(s * u - .95, s * u + .95, min(o, o + q * 1.7), max(o, o + q * 1.7), 0, 1.8, 'pc_cantera2')
                    P.caja(s * u - .8, s * u + .8, min(o, o + q * 1.5), max(o, o + q * 1.5), H - 1.2, H + .4, 'pc_cantera')
                    figura(P, s * u, o + q * .75, H + .55, 3.2, 'pc_bronce', 0 if q > 0 else math.pi, int(u + s) % 3)
                # Relieves de cobre sobre los pasos
                P.caja(s * 13.8 - 2.1, s * 13.8 + 2.1, min(o, o + q * .18), max(o, o + q * .18), 9.4, 15.6, 'pc_cantera')
                P.caja(s * 13.8 - 1.8, s * 13.8 + 1.8, min(o, o + q * .26), max(o, o + q * .26), 9.7, 15.3, 'pc_bronce')
                for k in range(5):
                    figura(P, s * 13.8 + (k - 2) * .66, o + q * .35, 10. + (k % 2) * .5, 3.4 + (k * 7 % 3) * .4, 'pc_bronce', 0 if q > 0 else math.pi, k)
                disco(P, s * 13.8, 18.7, o + q * .12, 1.45, 'pc_cantera'), disco(P, s * 13.8, 18.7, o + q * .2, 1.1, 'pc_bronce')
            # Rosca y clave del arco grande
            for k in range(17):
                a0, a1 = math.pi * k / 17 + .012, math.pi * (k + 1) / 17 - .012
                c = 8.5
                g = 1.5 if k == 8 else 1.05
                P.cara([(math.cos(t) * R, -(o + q * (.3 if k == 8 else .14)), 9.6 + math.sin(t) * R) for t, R in ((a0, c), (a1, c), (a1, c + g), (a0, c + g))], 'pc_cantera')
            # Tableros del ático
            for u, b in ((0, 7.4), (-13, 3.), (13, 3.)):
                P.caja(u - b, u + b, min(o, o + q * .12), max(o, o + q * .12), H + 1.3, H + 4.3, 'pc_cantera')
                P.caja(u - b + .35, u + b - .35, min(o, o + q * .18), max(o, o + q * .18), H + 1.65, H + 3.95, 'pc_cobre')
    # Cuadriga
    for x in (-3.4, -1.15, 1.15, 3.4):
        caballo(P, x, 1.2, H + 6.6, 1.55, 'pc_bronce', False)
    P.caja(-1.5, 1.5, -3.6, -1.6, H + 7.6, H + 9.2, 'pc_oro', b=.3)
    for s in (-1, 1):
        P.tubo([(s * 1.65, 2.6 + .9 * math.cos(TAU * k / 10), H + 7.6 + .9 * math.sin(TAU * k / 10)) for k in range(11)], [.12] * 11, 'pc_oro', 5)
    figura(P, 0, -2.5, H + 8.4, 4.6, 'pc_bronce', 0, 0)
    return P


C.modelo('arco_triunfo', arco_triunfo, cimiento=None, grupo='unico', choque=[
    [-17.5, -15.5, -4.6, 4.6, -1, 29], [-12.3, -8.5, -4.6, 4.6, -1, 29], [8.5, 12.3, -4.6, 4.6, -1, 29], [15.5, 17.5, -4.6, 4.6, -1, 29], [-17.5, 17.5, -4.6, 4.6, 19, 30]])

M('tablas_o', '4a2a1c', 'rayado', .5)


def teatro():
    """Gran Teatro del Cobre: pórtico, cúpula, y atrás la torre del escenario"""
    r = random.Random(5)
    P = ds.opera(r)
    for a, b in (('L_sillar', 'pc_marfil'), ('L_cobre', 'pc_patina'), ('L_oro', 'pc_oro'), ('L_cobrizo', 'pc_cobre'), ('L_cantera', 'pc_cantera')):
        ds.cambia(P, a, b)
    # Torre del escenario con mansarda, y remates
    P.caja(-12, 12, -44, -26, 0, 23, 'pc_marfil', sin='f')
    rect(P, -12, 12, 14, 23, -26, 'pc_marfil')
    pts, t = [(-12, -26), (12, -26), (12, -44), (-12, -44)], ['c'] * 4
    moldura(P, pts, t, [(0, 22.2), (.7, 23), (.7, 23.5), (0, 23.6)], 'pc_cantera')
    anillos(P, pts, t, [({'c': .3}, 23.5), ({'c': -1.6}, 26.6), ({'c': -4.5}, 28.)], {'c': 'pc_patina'}, 'pc_zinc')
    for s in (-1, 1):
        for k in range(4):
            u = s * 12.03
            o = -28.5 - 4.2 * k
            P.cara([(u, -o, 4), (u, -(o - 1.8), 4), (u, -(o - 1.8), 11), (u, -o, 11)], 'vidrio')
        P.caja(*sorted((s * 12, s * 24)), -40, -26, 0, 9, 'pc_marfil', 'pc_azotea', sin='f')
        # Cupulitas de las alas, copas y musas de cobre
        cupula(P, s * 21.8, -12, 4.4, 18., 'campana', 'pc_patina', remate='pc_oro')
        figura(P, s * 15.2, 1.6, 15., 4.2, 'pc_bronce', 0, 1 + (s > 0))
        caballo(P, s * 21.8, 1.6, 1.9, 1.35, 'pc_bronce', False)
        P.caja(s * 21.8 - 1.1, s * 21.8 + 1.1, -.4, 3.8, 0, 1.9, 'pc_cantera2', b=.12)
    figura(P, 0, 1.4, 20.4, 5.2, 'pc_bronce', 0, 0)
    if kit.NIVEL < 2:
        for k in range(5):
            u = -11.2 + 5.6 * k
            P.caja(u - 1.9, u + 1.9, -2.1, -1.2, 8.7, 8.95, 'pc_cantera')
            for j in range(12):
                rect(P, u - 1.85 + .336 * j - .03, u - 1.85 + .336 * j + .03, 8.95, 9.9, -1.25, 'pc_oro')
            P.caja(u - 1.9, u + 1.9, -1.3, -1.2, 9.9, 10.02, 'pc_oro')
            P.caja(u - .22, u + .22, .2, .64, 9.6, 10.6, 'pc_foco')
    return P


C.modelo('teatro', teatro, cimiento='pc_cantera2', grupo='unico', choque=[[-28.6, 28.6, -26, 0, -1, 15], [-12, 12, -44, -26, -1, 23], [-24, 24, -40, -26, -1, 9]] + [[-15 - .4 * (7 - k), 15 + .4 * (7 - k), -2, 3.5 + .42 * (7 - k), -1, .2 * (k + 1)] for k in range(7)]
         + [[-14 + 5.6 * k - .9, -14 + 5.6 * k + .9, 1.1, 2.9, 1, 13] for k in range(6)])


def banco():
    """Banco del Cobre: seis columnas gigantes entre dos pabellones y una cúpula baja"""
    r = random.Random(8)
    P = dm.Pieza()
    E = dict(muro='pc_perla', zoc='pc_perla_z', trim='pc_cantera', marco='pc_oscuro')
    W, D = 14., 15.6
    for k in range(5):
        P.caja(-8.6 - .1 * (5 - k), 8.6 + .1 * (5 - k), -3, .36 * (5 - k), .2 * k, .2 * k + .2, 'pc_marmol')
    z = 1.
    rect(P, -9, 9, 0, 13.6, -3., 'pc_perla')
    for k in range(5):
        u = -6.6 + 3.3 * k
        rect(P, u - .95, u + .95, z, 5.4, -2.94, 'tablas_o' if k == 2 else 'vidrio_luz')
        rect(P, u - .95, u + .95, 7., 10.6, -2.94, 'vidrio')
        if kit.NIVEL < 2:
            P.caja(u - 1.2, u + 1.2, -3, -2.75, 5.4, 5.8, 'pc_cantera'), P.caja(u - 1.2, u + 1.2, -3, -2.75, 10.6, 10.95, 'pc_cantera')
            P.caja(u - .9, u + .9, -3, -2.7, 6., 6.5, 'pc_oro')
    for k in range(6):
        columna(P, -8.25 + 3.3 * k, -.75, z, 12.6, .72, 'pc_cantera', 18)
    for s in (-1, 1):
        a, b = sorted((s * 9., s * W))
        c = s * 11.5
        ven(P, r, a, b, 0, 6.6, c, 2., 1.4, 4., dict(E, muro='pc_perla_z'), 'medio', (3, 3), luz=.5)
        ven(P, r, a, b, 6.6, 13.6, c, 1.7, 7.8, 10.6, E, 'recto', (2, 4), front='tri')
        if kit.NIVEL == 2:
            rect(P, a, b, 0, 13.6, 0, 'pc_perla')
        P.cara([(s * 9., 0, 0), (s * 9., 3, 0), (s * 9., 3, 13.6), (s * 9., 0, 13.6)], 'pc_perla')
        rect(P, *sorted((s * 9.1, s * 9.7)), 6.6, 13., .1, 'pc_cantera'), rect(P, *sorted((s * 13.3, s * 13.9)), 6.6, 13., .1, 'pc_cantera')
        P.cara([(s * W, 0, 0), (s * W, D, 0), (s * W, D, 17.), (s * W, 0, 17.)], 'pc_medianera')
    trasera_ = dm.Pieza()
    trasera(trasera_, r, 2 * W, E, 15.)
    pega(P, trasera_, (W, -D), (-W, -D))
    P.cara([(-9, 0, 12.6), (9, 0, 12.6), (9, 3, 12.6), (-9, 3, 12.6)], 'pc_blanco')
    pts, t = [(-W, 0), (W, 0), (W, -D), (-W, -D)], ['c', 'm', 'p', 'm']
    rect(P, -9, 9, 12.6, 14.2, 0, 'pc_cantera')
    if kit.NIVEL == 0:
        for k in range(8):
            disco(P, -7.7 + 2.2 * k, 13.45, .06, .42, 'pc_oro', 14)
    moldura(P, pts, t, [(0, 13.6), (.2, 13.9), (.85, 14.3), (.85, 14.7), (0, 14.8)], 'pc_cantera')
    rect(P, -W, W, 14.6, 17., -.4, 'pc_perla')
    P.cara([(-W, .4, 17.), (W, .4, 17.), (W, D, 17.), (-W, D, 17.)], 'pc_azotea')
    moldura(P, [(a, b - .4 if b == 0 else b) for a, b in pts], t, [(0, 16.6), (.3, 16.8), (.3, 17.1), (-.4, 17.15)], 'pc_cantera')
    P.torno(0, -8, [(6., 17), (6., 19.2), (6.4, 19.4), (6.4, 19.8)], 'pc_perla', 24, liso=True)
    cupula(P, 0, -8, 6.1, 19.8, 'media', 'pc_patina', gajos=12)
    for s in (-1, 1):
        # Leones de bronce en la escalinata y copas arriba
        P.caja(s * 9.9 - .7, s * 9.9 + .7, .1, 2.7, 0, 1.3, 'pc_marmol', b=.1)
        P.tubo([(s * 9.9, -.7, 1.7), (s * 9.9, -1.5, 1.75), (s * 9.9, -2.1, 2.1), (s * 9.9, -2.35, 2.6)], [.3, .36, .42, .34], 'pc_bronce', 8)
        P.tubo([(s * 9.9, -2.3, 2.5), (s * 9.9, -2.8, 2.4)], [.27, .16], 'pc_bronce', 7)
        for q in (-.22, .22):
            P.tubo([(s * 9.9 + q, -2., 1.9), (s * 9.9 + q, -2.3, 1.45), (s * 9.9 + q, -2.7, 1.38)], [.12, .1, .1], 'pc_bronce', 5)
        figura(P, s * 11.5, -.6, 17.1, 3.2, 'pc_bronce', 0, 1 + (s > 0))
    return P


C.modelo('banco', banco, cimiento='pc_cantera2', grupo='unico', choque=[[-14, 14, -15.6, -3, -1, 17], [-14, -9, -3, 0, -1, 17], [9, 14, -3, 0, -1, 17], [-9, 9, -3, .1, 12.6, 17], [-9, 9, -3, .3, -1, 1.], [-9, 9, -3, 1.2, -1, .5]]
         + [[-8.25 + 3.3 * k - .7, -8.25 + 3.3 * k + .7, -1.4, 0, 1, 12.6] for k in range(6)])

HOTEL = [(-18, 0), (18.2, 0), (19.55, -.25), (20.05, -1.), (19.4, -1.62), (-18, -17.0)]


def hotel():
    """Gran Hotel de la Estrella: la cuña de la plaza, con la proa redonda y su cúpula"""
    r = random.Random(77)
    E = estilo(r, 'piedra', 5, muro='pc_marfil', zoc='pc_marfil_z', trim='pc_cantera', bajo='arcos', h0=5.2, vano=2.75, vano0=3.3, techo='pc_patina', remate='mansarda', lucarna='mezcla', orden=None, toldo=('TC', 'TB'), mete=.8, mh=3.6, tienda='pc_vinito',
               tienda2='pc_vinito', cupula='pc_patina', chimenea=False)
    E['pisos'][0].update(balcon='corr', front='alterna', sube=.12, persianas=False, macizo=False)
    for F in E['pisos'][1:]:
        F.update(balcon=None, front=None, sube=.55, arco='recto', persianas=False)
    E['canecillos'] = False
    E['pisos'][2].update(balcon='salta', sube=.12, front='recto')
    E['pisos'][4].update(balcon='corr', sube=.12, arco='medio')
    P = dm.Pieza()
    arriba = edificio(P, r, HOTEL, ['c', 'c', 'c', 'c', 'c', 'm'], E, [0, 4])
    z = E['h0'] + sum(F['h'] for F in E['pisos'])
    cimenta(P, HOTEL)
    # Proa: torre con cúpula grande; dos torrecillas de atrás para que no se vea solo
    torreon(P, r, 17.6, -1.05, 2.35, z + .2, z + 5.6, dict(E, muro='pc_cantera'), 'campana', 8)
    for u, o in ((-15.4, -2.6),):
        torreon(P, r, u, o, 2., z + .2, z + 4.2, dict(E, muro='pc_cantera'), 'bulbo', 6)
    # Marquesina de vidrio y banderas
    P.caja(-3.2, 3.2, 0, 3.4, 4.1, 4.3, 'pc_patina3')
    if kit.NIVEL < 2:
        P.cara([(-3.2, 0, 5.2), (3.2, 0, 5.2), (3.2, -3.4, 4.3), (-3.2, -3.4, 4.3)], 'pc_cristal')
        for k in range(7):
            P.caja(-3.1 + 1.03 * k - .06, -3.1 + 1.03 * k + .06, 3.3, 3.42, 3.8, 4.1, 'pc_foco')
        for u in (-3.1, 3.1):
            P.tubo([(u, -3.3, 4.2), (u, 0, 6.6)], [.03, .03], 'pc_negro', 4)
        for k in range(5):
            u = -8 + 4 * k
            P.tubo([(u, 0, 9.4), (u, -1.9, 11.2)], [.035, .025], 'pc_oro', 4)
            P.cara([(u, -.7, 10.05), (u, -1.85, 11.15), (u + .1, -1.95, 9.7), (u + .1, -.8, 8.7)], ('TA', 'TC', 'TB', 'TC', 'TA')[k])
    return P


C.modelo('hotel', hotel, choque='malla', cimiento=None, grupo='unico')


def pasaje():
    """Pasaje del Comercio: calle techada de vidrio entre la avenida y la diagonal"""
    r = random.Random(12)
    P = dm.Pieza()
    L, a, b = 44.5, 3.6, 8.
    E = dict(muro='pc_crema', zoc='pc_crema_z', trim='pc_cantera', marco='pc_nogal', persiana='pc_verde')
    for o, q in ((0, 1), (-L, -1)):
        # Portada con arco grande a cada calle
        paso(P, -b, b, 0, 15.2, o, o - q * 1.4, 0, 6.6, 6.6, 'pc_marfil', 'pc_cantera')
        for s in (-1, 1):
            Q = dm.Pieza()
            ven(Q, r, 0, 3.6, 0, 5, 1.8, 1.7, .8, 3., E, 'medio', (2, 2), luz=.8)
            ven(Q, r, 0, 3.6, 5, 10, 1.8, 1.3, 5.9, 8.4, E, 'recto', front='tri')
            ven(Q, r, 0, 3.6, 10, 15, 1.8, 1.3, 10.9, 13., E, 'medio')
            u = 4.1 if s > 0 else -7.7
            if q > 0:
                pega(P, Q, (u, o + .06), (u + 3.6, o + .06))
            else:
                pega(P, Q, (u + 3.6, o - .06), (u, o - .06))
            for x in (3.8, 7.75):
                P.caja(*sorted((s * x - .28, s * x + .28)), *sorted((o, o + q * .3)), 0, 15.2, 'pc_cantera')
        if kit.NIVEL < 2:
            for k in range(13):
                t0, t1 = math.pi * k / 13 + .015, math.pi * (k + 1) / 13 - .015
                P.cara([(math.cos(t) * R, -(o + q * .2), 6.6 + math.sin(t) * R) for t, R in ((t0, 3.3), (t1, 3.3), (t1, 4.1 if k != 6 else 4.7), (t0, 4.1 if k != 6 else 4.7))], 'pc_cantera')
            disco(P, 0, 12.8, o + q * .1, 1.15, 'pc_cantera'), disco(P, 0, 12.8, o + q * .16, .9, 'pc_marmol')
            for t, R in ((1.1, .65), (2.6, .45)):
                P.tubo([(0, -(o + q * .22), 12.8), (R * math.cos(t), -(o + q * .22), 12.8 + R * math.sin(t))], [.04, .03], 'pc_negro', 4)
        P.caja(-b - .3, b + .3, *sorted((o - q * 1.4, o + q * .6)), 15.2, 15.7, 'pc_cantera')
        ec.silueta(P, [(-4.6, 15.7), (4.6, 15.7), (3.9, 16.6), (2., 17.5), (0, 17.9), (-2., 17.5), (-3.9, 16.6)], *sorted((o - q * .8, o)), 'pc_marfil', 'pc_cantera')
        for s in (-1, 1):
            cupula(P, s * 6., o - q * 2., 1.7, 15.7, 'campana', 'pc_patina')
        figura(P, 0, o - q * .4, 17.9, 2.4, 'pc_bronce', 0 if q > 0 else math.pi, 0)
    # Los dos lados por dentro: tiendas abajo y ventanas arriba
    n = 8
    for s in (-1, 1):
        Q = dm.Pieza()
        w = (L - 2.8) / n
        for k in range(n):
            u = w * k
            mat = ('pc_verde', 'pc_vinito', 'pc_marino', 'pc_nogal')[(k + (s > 0) * 2) % 4]
            rect(Q, u, u + w, 0, 4.4, 0, mat)
            rect(Q, u + .3, u + w - .3, .5, 3.3, .04, 'vidrio_luz'), rect(Q, u + .3, u + w - .3, 3.55, 3.95, .05, 'pc_oro')
            if kit.NIVEL == 0:
                rect(Q, u + w / 2 - .05, u + w / 2 + .05, 0, 3.3, .06, mat)
                Q.caja(u - .16, u + .16, 0, .18, 0, 9.2, 'pc_cantera', sin='a')
                Q.caja(u + w / 2 - .1, u + w / 2 + .1, .5, .7, 3.35, 3.75, 'pc_foco')
            ven(Q, r, u, u + w, 4.4, 9.4, u + w / 2, 1.8, 5.3, 7.3, E, 'medio', (2, 2), luz=.4)
            if kit.NIVEL == 2:
                rect(Q, u, u + w, 4.4, 9.4, 0, 'pc_crema')
        Q.caja(0, L - 2.8, 0, .4, 4.2, 4.5, 'pc_cantera'), Q.caja(0, L - 2.8, -.3, .45, 9.3, 9.7, 'pc_cantera')
        if s < 0:
            pega(P, Q, (-a, -1.4), (-a, -L + 1.4))
        else:
            pega(P, Q, (a, -L + 1.4), (a, -1.4))
        x0, x1 = sorted((s * a, s * b))
        P.cara([(x0, 1.4, 9.7), (x1, 1.4, 9.7), (x1, L - 1.4, 9.7), (x0, L - 1.4, 9.7)], 'pc_azotea')
        P.cara([(s * b, 0, 0), (s * b, L, 0), (s * b, L, 10.4), (s * b, 0, 10.4)], 'pc_medianera')
    P.cara([(-a, 0, .05), (a, 0, .05), (a, L, .05), (-a, L, .05)], 'pc_marmol')
    if kit.NIVEL == 0:
        for k in range(12):
            y = 3 + 3.2 * k
            P.cara([(-1.5, y + 1.2, .07), (0, y, .07), (1.5, y + 1.2, .07), (0, y + 2.4, .07)], 'pc_cobre' if k % 2 else 'pc_marmol2')
    # Bóveda de cristal con costillas y una cúpula al centro
    m = (10, 8, 5)[kit.NIVEL]
    R = a + .1
    arco = [(-R * math.cos(math.pi * k / m), 9.7 + R * 1.02 * math.sin(math.pi * k / m)) for k in range(m + 1)]
    for (x0, z0), (x1, z1) in zip(arco, arco[1:]):
        for y0, y1 in ((1.4, L / 2 - 3.6), (L / 2 + 3.6, L - 1.4)):
            P.cara([(x0, y0, z0), (x0, y1, z0), (x1, y1, z1), (x1, y0, z1)], 'pc_cristal')
    if kit.NIVEL < 2:
        for k in range(15):
            y = 1.6 + (L - 3.2) * k / 14
            if abs(y - L / 2) > 3.4:
                P.tubo([(x * 1.01, y, z + .03) for x, z in arco], [.07] * len(arco), 'pc_patina3', 4)
        for i in (0, 3, 5, 7, 10) if kit.NIVEL == 0 else ():
            for y0, y1 in ((1.4, L / 2 - 3.6), (L / 2 + 3.6, L - 1.4)):
                P.tubo([(arco[i][0] * 1.01, y0, arco[i][1] + .04), (arco[i][0] * 1.01, y1, arco[i][1] + .04)], [.05, .05], 'pc_patina3', 4)
    P.torno(0, -L / 2, [(4.1, 9.7), (4.1, 11.6), (4.4, 11.8)], 'pc_cantera', 12)
    P.torno(0, -L / 2, [(4.1, 11.8), (3.9, 13.4), (3., 15.), (1.4, 16.1), (.8, 16.3)], 'pc_cristal', 12)
    if kit.NIVEL < 2:
        for k in range(12):
            t = TAU * k / 12
            P.tubo([(math.sin(t) * q, L / 2 - math.cos(t) * q, z) for q, z in ((4.15, 11.8), (3.95, 13.4), (3.05, 15.05), (1.4, 16.15))], [.07] * 4, 'pc_patina3', 4)
    cupula(P, 0, -L / 2, .8, 16.2, 'campana', 'pc_patina')
    return P


C.modelo('pasaje', pasaje, cimiento=None, grupo='unico', choque=[[-8, -3.6, -44.5, 0, -1, 10], [3.6, 8, -44.5, 0, -1, 10], [-8, 8, -1.4, 0, 9.9, 17], [-8, 8, -44.5, -43.1, 9.9, 17]])


def casino():
    """Casino de la Concordia: gran ventanal entre dos torres con casco de cobre"""
    r = random.Random(21)
    P = dm.Pieza()
    muro = 'pc_nata'
    E = dict(muro=muro, zoc=muro, trim='pc_cantera', marco='pc_nogal', persiana='pc_verde')
    W, D, H = 10., 24., 13.
    for k in range(5):
        P.caja(-8. - .35 * (5 - k), 8. + .35 * (5 - k), 0, 1.2 + .4 * (5 - k), .17 * k, .17 * k + .17, 'pc_marmol')
    # Cuerpo de en medio con el arco de cristal
    paso(P, -W, W, 0, H + 3, 0, -1.2, 0, 13.4, 6.2, muro, 'pc_oro')
    rect(P, -6.7, 6.7, 0, 6.2, -1.1, 'pc_cristal')
    P.cara([(6.7 * math.cos(math.pi * k / 14), 1.1, 6.2 + 6.7 * math.sin(math.pi * k / 14)) for k in range(15)], 'vidrio_luz')
    if kit.NIVEL < 2:
        for k in range(1, 8):
            t = math.pi * k / 8
            P.tubo([(1.6 * math.cos(t), 1., 6.2 + 1.6 * math.sin(t)), (6.7 * math.cos(t), 1., 6.2 + 6.7 * math.sin(t))], [.07, .07], 'pc_patina3', 4)
        for R in (1.6, 4.2, 6.6):
            P.tubo([(R * math.cos(math.pi * k / 14), 1., 6.2 + R * math.sin(math.pi * k / 14)) for k in range(15)], [.09] * 15, 'pc_patina3', 4)
        for k in range(8):
            u = -6.7 + 13.4 * k / 7
            P.caja(u - .1, u + .1, -1.15, -.95, .85, 6.2, 'pc_patina3')
        for k in range(3):
            rect(P, -4 + 4 * k - 1.1, -4 + 4 * k + 1.1, .85, 3.9, -1., 'tablas_o'), rect(P, -4 + 4 * k - .8, -4 + 4 * k + .8, 1.6, 3.6, -.96, 'vidrio_luz')
        for k in range(17):
            t0, t1 = math.pi * k / 17 + .02, math.pi * (k + 1) / 17 - .02
            P.cara([(math.cos(t) * R, -.16, 6.2 + math.sin(t) * R) for t, R in ((t0, 6.75), (t1, 6.75), (t1, 7.7), (t0, 7.7))], 'pc_cantera' if k % 2 else 'pc_oro')
    # Marquesina de abanico
    P.torno(0, 0, [(4.2, 4.5), (4.4, 4.75), (0, 5.3)], 'pc_cristal', 14, -math.pi / 2, math.pi / 2, liso=False)
    P.torno(0, 0, [(4.2, 4.3), (4.45, 4.5), (4.45, 4.8)], 'pc_patina3', 14, -math.pi / 2, math.pi / 2, liso=False)
    ec.silueta(P, [(-W, H + 3), (W, H + 3), (W * .8, H + 4.), (W * .45, H + 5.4), (0, H + 6.), (-W * .45, H + 5.4), (-W * .8, H + 4.)], -1.2, .3, 'pc_cantera', 'pc_cantera')
    disco(P, 0, H + 4.1, .34, 1.1, 'pc_oro')
    # Alas y sala
    for s in (-1, 1):
        c = s * 13.
        a, b = c - 3., c + 3.
        Q = dm.Pieza()
        for z0, z1, zi, zs, arco, f in ((0, 5, 1.1, 3.6, 'medio', None), (5, 9.6, 5.3, 8.3, 'recto', 'curvo'), (9.6, H + 5., 10.6, 13.4, 'medio', None)):
            ven(Q, r, 0, 6, z0, z1, 3, 2., zi, zs - (1. if arco == 'medio' else 0) * .5, E, arco, (3, 3), luz=.5, front=f)
        if kit.NIVEL == 2:
            rect(Q, 0, 6, 0, H + 5, 0, muro)
        balcon(Q, 1.2, 4.8, 5.3, .8, 'pc_cantera')
        pega(P, Q, (a, .8), (b, .8))
        P.caja(a, b, -5.2, .8, 0, H + 5., muro, sin='f')
        T = [(a, .8), (b, .8), (b, -5.2), (a, -5.2)]
        for z in (5., H + 5.):
            moldura(P, T, ['c'] * 4, [(0, z - .3), (.45, z), (.45, z + .3), (-.4, z + .35)], 'pc_cantera')
        P.torno(c, -2.2, [(2.5, H + 5.2), (2.5, H + 8.), (2.9, H + 8.2), (2.9, H + 8.5)], 'pc_cantera', 16, liso=True)
        for k in range(8):
            t = TAU * k / 8
            x, o, tx, to = c + 2.55 * math.cos(t), -2.2 + 2.55 * math.sin(t), -math.sin(t) * .5, math.cos(t) * .5
            P.cara([(x - tx, -(o - to), H + 5.8), (x + tx, -(o + to), H + 5.8), (x + tx, -(o + to), H + 7.7), (x - tx, -(o - to), H + 7.7)], 'vidrio_luz')
        cupula(P, c, -2.2, 2.75, H + 8.5, 'casco', 'pc_cobre', gajos=8)
        Q = dm.Pieza()
        for k in range(4):
            ven(Q, r, 4.6 * k, 4.6 * k + 4.6, 0, H, 4.6 * k + 2.3, 2., 1.4, 5.4, E, 'medio', (3, 4), luz=.6)
        if kit.NIVEL == 2:
            rect(Q, 0, 18.4, 0, H, 0, muro)
        pega(P, Q, *(((14, -5.2), (14, -23.6)) if s > 0 else ((-14, -23.6), (-14, -5.2))))
    rect(P, -14, 14, 0, H, -D, 'pc_medianera')
    S = [(-14, -5.2), (14, -5.2), (14, -D), (-14, -D)]
    moldura(P, S, ['m', 'c', 'c', 'c'], [(0, H - .4), (.5, H), (.5, H + .35), (0, H + .4)], 'pc_cantera')
    anillos(P, S, ['m', 'c', 'c', 'c'], [({'c': .2}, H + .3), ({'c': -1.4}, H + 2.6), ({'c': -4.}, H + 3.6)], {'c': 'pc_patina', 'm': 'pc_medianera'}, 'pc_zinc')
    P.torno(0, -14.5, [(5.4, H + 3.2), (5.2, H + 4.8)], 'pc_cantera', 20, liso=True)
    P.torno(0, -14.5, [(5.3 * math.cos(math.pi / 2 * k / 7), H + 4.8 + 4.2 * math.sin(math.pi / 2 * k / 7)) for k in range(7)] + [(.5, H + 9.)], 'pc_cristal', 16)
    if kit.NIVEL < 2:
        for k in range(12):
            t = TAU * k / 12
            P.tubo([(math.sin(t) * 5.35 * math.cos(q), 14.5 - math.cos(t) * 5.35 * math.cos(q), H + 4.85 + 4.25 * math.sin(q)) for q in (0, .4, .8, 1.2, 1.5)], [.08] * 5, 'pc_cobre', 4)
    cupula(P, 0, -14.5, .7, H + 8.9, 'campana', 'pc_cobre')
    return P


C.modelo('casino', casino, cimiento='pc_cantera2', grupo='unico', choque=[[-14, 14, -24, -1.1, -1, 16], [-16, -10, -5.2, .8, -1, 18], [10, 16, -5.2, .8, -1, 18]] + [[-8 - .35 * (5 - k), 8 + .35 * (5 - k), -1.2, 1.2 + .4 * (5 - k), -1, .17 * k + .17] for k in range(5)])


def correos():
    """Palacio de Correos: ocupa la punta de la manzana y su torre lleva reloj a los cuatro lados"""
    r = random.Random(31)
    E = estilo(r, 'neo', 3, muro='pc_crema', zoc='pc_crema_z', trim='pc_blanco', bajo='arcos', toldo=None, balaustre=True, vano=3., vano0=3.4, tienda='pc_verde', tienda2='pc_verde', chimenea=False)
    P = dm.Pieza()
    pts, tipos = esquina(62, 7.2, 13)
    edificio(P, r, pts, tipos, E)
    cimenta(P, pts)
    z = E['h0'] + sum(F['h'] for F in E['pisos'])
    c = -7.2 * math.cos(math.radians(31)) - 3.6
    P.caja(-3.2, 3.2, c - 3.2, c + 3.2, z, z + 11., 'pc_crema')
    T = [(-3.2, c + 3.2), (3.2, c + 3.2), (3.2, c - 3.2), (-3.2, c - 3.2)]
    for q, v in ((z + 1.6, .3), (z + 6.6, .35), (z + 11., .8)):
        moldura(P, T, ['c'] * 4, [(0, q - .4), (v, q), (v, q + .3), (-.3, q + .35)], 'pc_blanco')
    for i in range(4):
        Q = dm.Pieza()
        for k in range(2):
            u = 1.9 + 2.6 * k
            P2 = [(u + .6 * math.cos(math.pi * j / 6), -.05, z + 5. + .6 * math.sin(math.pi * j / 6)) for j in range(7)]
            Q.cara([(u + .6, -.05, z + 2.2)] + P2 + [(u - .6, -.05, z + 2.2)], 'sombra')
        disco(Q, 3.2, z + 8.8, .06, 1.75, 'pc_cobre'), disco(Q, 3.2, z + 8.8, .12, 1.5, 'L_caratula')
        if kit.NIVEL < 2:
            for k in range(12):
                t = TAU * k / 12
                ec.viga(Q, (3.2 + 1.15 * math.cos(t), z + 8.8 + 1.15 * math.sin(t)), (3.2 + 1.4 * math.cos(t), z + 8.8 + 1.4 * math.sin(t)), .13, .09, .02, 'pc_negro')
            for t, R, g in ((2.2, .8, .13), (.6, 1.2, .09)):
                ec.viga(Q, (3.2, z + 8.8), (3.2 + R * math.cos(t), z + 8.8 + R * math.sin(t)), .15, g, .03, 'pc_negro')
        for u in (.5, 5.9):
            Q.caja(u - .4, u + .4, 0, .18, z, z + 11, 'pc_blanco', sin='a')
        pega(P, Q, T[i], T[(i + 1) % 4])
    for x in (-2.7, 2.7):
        for o in (-2.7, 2.7):
            P.torno(x, c + o, [(.36, z + 11.3), (.3, z + 12.6), (.5, z + 13.), (0, z + 14.2)], 'pc_blanco', 8)
    P.torno(0, c, [(2.5, z + 11.3), (2.5, z + 14.4), (2.9, z + 14.6), (2.9, z + 14.9)], 'pc_blanco', 8, liso=False)
    for k in range(8):
        t = TAU * (k + .5) / 8
        x, o, tx, to = 2.36 * math.cos(t), c + 2.36 * math.sin(t), -math.sin(t) * .55, math.cos(t) * .55
        P.cara([(x - tx, -(o - to), z + 11.8), (x + tx, -(o + to), z + 11.8), (x + tx, -(o + to), z + 14.), (x - tx, -(o - to), z + 14.)], 'sombra')
    cupula(P, 0, c, 2.7, z + 14.9, 'bulbo', 'pc_patina', gajos=8)
    return P


C.modelo('correos', correos, choque='malla', cimiento=None, grupo='unico').update(ang=62, ala=math.dist(esquina(62, 7.2, 13)[0][-1], (0, 0)))


def cine():
    """Cine Estelar, de los años treinta: aleta alta, curvas y marquesina de focos"""
    P = dm.Pieza()
    W, D, H = 12., 26., 15.
    m = 'pc_nata'
    a = [(-W, 0), (-4.2, 0)]
    # Fachada en curva
    pts = [(-W, -2.)] + [(-W + 3 - 3 * math.cos(t), -2. + 2. * math.sin(t)) for t in (.4, .8, 1.2, 1.57)] + [(W - 3 + 3 * math.sin(t), -2. + 2. * math.cos(t)) for t in (0, .37, .77, 1.17)] + [(W, -2.), (W, -D), (-W, -D)]
    t = ['c'] * (len(pts) - 1)
    t[-1] = 'p'
    tipos = t + ['c']
    for i in range(len(pts)):
        Q = dm.Pieza()
        L = _n(pts[i], pts[(i + 1) % len(pts)])[2]
        rect(Q, 0, L, 0, H, 0, m if tipos[i] == 'c' else 'pc_medianera')
        pega(P, Q, pts[i], pts[(i + 1) % len(pts)])
    P.cara([(x, -y, H) for x, y in pts], 'pc_azotea')
    for z in (6.4, 7.2, 8., 13.2, 14., 14.8):
        moldura(P, pts, tipos, [(0, z), (.18, z), (.18, z + .28), (0, z + .28)], 'pc_vinito' if z < 9 else 'pc_verde')
    moldura(P, pts, tipos, [(-.3, H), (-.3, H + .9), (.1, H + .9), (.1, H + .5), (0, H + .45)], m)
    # Tres ventanales y nervios
    for k in range(3):
        u = 2.6 + 2.6 * k
        rect(P, u - .8, u + .8, 9., 12.6, .05, 'vidrio')
        rect(P, u - .05, u + .05, 9., 12.6, .09, 'pc_verde')
        for z in (10.2, 11.4):
            rect(P, u - .8, u + .8, z - .05, z + .05, .09, 'pc_verde')
    # Aleta con sus focos
    ec.silueta(P, [(-5.6, 5.4), (-2.4, 5.4), (-2.4, 21.5), (-2.8, 23.4), (-3.9, 24.6), (-5.6, 25.2)], -1.2, 1.1, 'pc_vinito', 'pc_vinito')
    for k in range(5):
        rect(P, -5.2, -2.8, 9.4 + 2.5 * k, 9.7 + 2.5 * k, 1.14, 'pc_oro')
    for u in (-5.35, -2.65):
        rect(P, u - .1, u + .1, 7.6, 21.2, 1.16, 'pc_foco')
    P.torno(-4., -.05, [(.0, 27.4), (1.1, 26.3), (0, 25.2)], 'pc_oro', 5)
    # Vestíbulo hundido y marquesina
    rect(P, -7.6, 7.6, .5, 4.4, .05, 'sombra')
    for k in range(6):
        rect(P, -7.1 + 2.4 * k, -5. + 2.4 * k, .5, 3.4, .09, 'vidrio_luz'), rect(P, -6.1 + 2.4 * k, -6. + 2.4 * k, .5, 3.4, .12, 'pc_oro')
    for s in (-1, 1):
        for k in range(2):
            rect(P, s * (8.8 + 1.7 * k) - .6, s * (8.8 + 1.7 * k) + .6, 1.2, 3.6, .05, ('TC', 'TD', 'TE', 'TA')[k + (s > 0) * 2])
    P.caja(-9., 9., 0, 3., 4.4, 5.5, 'pc_blanco')
    rect(P, -8.8, 8.8, 4.6, 5.3, 3.03, 'pc_foco')
    for z in (4.4, 5.38):
        P.caja(-9.1, 9.1, 0, 3.12, z, z + .14, 'pc_vinito')
    if kit.NIVEL == 0:
        # Letras corridas: sólo renglones, sin palabras
        for a, b in ((-7.6, -5.2), (-4.8, -1.6), (-1.1, 1.8), (2.4, 5.), (5.5, 7.8)):
            rect(P, a, b, 4.86, 5.02, 3.06, 'pc_vinito')
        for k in range(18):
            P.caja(-8.5 + k - .08, -8.5 + k + .08, 2.6, 2.76, 4.28, 4.4, 'pc_foco')
        for k in range(4):
            P.caja(-W, W, 0, .5 + .0, .0, .5, 'pc_marmol2', sin='a') if k == 0 else None
    for k, (q, h) in enumerate(((8., 2.6), (5.5, 4.4))):
        P.caja(-q + 2, q, -D + 3, -6 - k * 3, H, H + h, m)
    return P


C.modelo('cine', cine, cimiento='pc_cantera2', grupo='unico', choque=[[-12, 12, -26, 0, -1, 15.5], [-9, 9, 0, 3, 4.3, 5.6]])


def invernadero():
    """Invernadero del parque: hierro color cobre y vidrio, con palmas adentro"""
    P = dm.Pieza()
    L, A = 17., 5.2
    P.caja(-L, L, -A, A, 0, .9, 'pc_cantera'), P.caja(-6.4, 6.4, -7.6, 7.6, 0, .9, 'pc_cantera')
    m = (10, 6, 4)[kit.NIVEL]

    def nave(u0, u1, R, z, eje, ribs):
        arco = [(-R, .9)] + [(-R * math.cos(math.pi * k / m), z + R * .9 * math.sin(math.pi * k / m)) for k in range(m + 1)] + [(R, .9)]
        pon = (lambda q, x, h: (x, -q, h)) if eje == 'u' else (lambda q, x, h: (q, -x, h))
        for (a, x), (b, y) in zip(arco, arco[1:]):
            P.cara([pon(a, u0, x), pon(a, u1, x), pon(b, u1, y), pon(b, u0, y)], 'pc_cristal')
        for u in (u0, u1):
            P.cara([pon(a, u, x) for a, x in arco], 'pc_cristal')
        if kit.NIVEL < 2:
            for k in range(ribs + 1):
                u = u0 + (u1 - u0) * k / ribs
                P.tubo([pon(a * 1.01, u, x + .02) for a, x in arco], [.09] * len(arco), 'pc_patina3', 4)
            for i in range(1, len(arco) - 1, 1 if kit.NIVEL == 0 else 3):
                P.tubo([pon(arco[i][0] * 1.01, u0, arco[i][1] + .03), pon(arco[i][0] * 1.01, u1, arco[i][1] + .03)], [.055, .055], 'pc_patina3', 4)
    nave(-L, -4.4, A - .2, 4.2, 'u', 7), nave(4.4, L, A - .2, 4.2, 'u', 7)
    nave(-7.6, 7.6, 4.4, 6.4, 'o', 6)
    P.torno(0, 0, [(4.7, 10.2), (4.7, 12.6), (5., 12.8)], 'pc_patina3', 12)
    P.torno(0, 0, [(4.6, 10.6), (4.6, 12.4)], 'pc_cristal', 12)
    P.torno(0, 0, [(4.8, 12.8), (4.5, 14.6), (3.4, 16.4), (1.7, 17.5), (1., 17.7)], 'pc_cristal', 12)
    if kit.NIVEL < 2:
        for k in range(12):
            t = TAU * k / 12
            P.tubo([(math.sin(t) * q, math.cos(t) * q, z) for q, z in ((4.85, 12.8), (4.55, 14.6), (3.45, 16.45), (1.7, 17.55))], [.09] * 4, 'pc_patina3', 4)
    cupula(P, 0, 0, 1., 17.7, 'bulbo', 'pc_cobre')
    for s in (-1, 1):
        paso(P, -1.9, 1.9, 0, 5.2, s * 7.6, s * 8.1, 0, 2.4, 2.8, 'pc_patina3', None, 8)
        ec.silueta(P, [(-2.3, 5.2), (2.3, 5.2), (0, 6.7)], *sorted((s * 7.6, s * 8.3)), 'pc_patina3')
    r = random.Random(4)
    for k in range(9):
        u, o, h = -14.5 + 3.6 * k, r.uniform(-2.2, 2.2), r.uniform(2.6, 5.) if abs(-14.5 + 3.6 * k) > 4 else 9.
        P.torno(u, o, [(.16, .9), (.12, h)], 'tronco', 5)
        P.torno(u, o, [(.3, h - .5), (1.5, h - .4), (1.2, h + .3), (.0, h + .8)], 'pc_copa', 7)
    return P


C.modelo('invernadero', invernadero, cimiento='pc_cantera2', grupo='unico', choque=[[-17, 17, -5.2, 5.2, -1, 8], [-5, 5, -7.6, 7.6, -1, 11]])


def mercado():
    """Mercado de las Flores: techo de hierro sobre columnas, abierto a los cuatro lados"""
    r = random.Random(41)
    P = dm.Pieza()
    W, D = 13., 8.
    P.caja(-W - .6, W + .6, -D - .6, D + .6, 0, .14, 'pc_losa')
    for k in range(6):
        for o in (-D, D):
            u = -W + 2 * W * k / 5
            P.torno(u, o, [(.24, .14), (.24, .7), (.12, .85), (.1, 4.4), (.3, 4.9)], 'pc_patina3', 8)
            if k < 5 and kit.NIVEL < 2:
                n = 8
                arco = [(u + 5.2 * j / n, 4.2 + .8 * math.sin(math.pi * j / n)) for j in range(n + 1)]
                for (a, x), (b, y) in zip(arco, arco[1:]):
                    P.cara([(a, -o, x), (b, -o, y), (b, -o, 5.2), (a, -o, 5.2)], 'pc_patina3')
    # Dos faldones con linternilla
    T = [(-W, D), (W, D), (W, -D), (-W, -D)]
    anillos(P, T, ['c'] * 4, [({'c': 1.3}, 4.9), ({'c': -3.4}, 7.4)], {'c': 'pc_patina'})
    anillos(P, T, ['c'] * 4, [({'c': -3.4}, 7.4), ({'c': -3.4}, 8.7)], {'c': 'pc_cristal'})
    anillos(P, T, ['c'] * 4, [({'c': -2.6}, 8.5), ({'c': -6.9}, 10.6)], {'c': 'pc_patina'}, 'pc_cobre')
    moldura(P, T, ['c'] * 4, [(1.3, 4.65), (1.36, 4.65), (1.36, 5.), (1.3, 5.)], 'pc_cobre')
    for u in (-W + 4, W - 4):
        cupula(P, u, 0, .8, 10.4, 'pagoda', 'pc_cobre')
    # Puestos de flores
    for i in range(5):
        for s in (-1, 1):
            u, o = -9.6 + 4.8 * i, s * 4.4
            P.caja(u - 1.7, u + 1.7, o - .9, o + .9, .14, .85, 'pc_nogal' if i % 2 else 'pc_verde')
            for k in range(6):
                f = r.choice(['pc_f1', 'pc_f2', 'pc_f3', 'pc_f4', 'pc_magnolia'])
                x, y, h = u - 1.4 + .56 * k, o + r.uniform(-.4, .4), r.uniform(1.25, 1.75)
                P.torno(x, y, [(.14, .85), (.2, 1.1), (.36, h), (.2, h + .25), (0, h + .3)], f, 6)
    return P


C.modelo('mercado_flores', mercado, cimiento=None, grupo='unico', choque=[[-13, 13, -8, 8, 5, 10]] + [[-9.6 + 4.8 * i - 1.7, -9.6 + 4.8 * i + 1.7, s * 4.4 - .9, s * 4.4 + .9, -.5, .9] for i in range(5) for s in (-1, 1)])


def kiosco_musica():
    P = dm.Pieza()
    P.torno(0, 0, [(4.8, 0), (4.8, 1.2), (5.05, 1.25), (5.05, 1.45), (0, 1.45)], 'pc_cantera', 8, liso=False)
    for k in range(5):
        P.caja(-1.3, 1.3, 4.3, 5.9 - .32 * k, .29 * k, .29 * (k + 1), 'pc_marmol')
    for k in range(8):
        t = TAU * (k + .5) / 8
        x, o = 4.3 * math.sin(t), 4.3 * math.cos(t)
        P.torno(x, o, [(.16, 1.45), (.09, 1.8), (.08, 4.4), (.24, 4.8)], 'pc_patina3', 6)
        t2 = TAU * (k + 1.5) / 8
        a, b = (x, o), (4.3 * math.sin(t2), 4.3 * math.cos(t2))
        if k != 7 and kit.NIVEL < 2:
            Q = dm.Pieza()
            L = math.dist(a, b)
            rect(Q, 0, L, 2.3, 2.38, 0, 'pc_patina3'), rect(Q, 0, L, 1.6, 1.66, 0, 'pc_patina3')
            for j in range(14):
                rect(Q, L * j / 14 - .02, L * j / 14 + .02, 1.45, 2.3, 0, 'pc_patina3')
            pega(P, Q, b, a)
        P.cara([(a[0], -a[1], 4.8), (b[0], -b[1], 4.8), (b[0], -b[1], 4.3), ((a[0] + b[0]) / 2, -(a[1] + b[1]) / 2, 4.65), (a[0], -a[1], 4.3)], 'pc_patina3')
    P.torno(0, 0, [(5.4, 4.65), (5.4, 4.9), (3.2, 6.1), (1.7, 6.7), (1.7, 7.4), (2., 7.5), (1.3, 8.3), (.5, 9.), (.2, 9.9)], 'pc_patina', 8, liso=False)
    P.torno(0, 0, [(.22, 9.8), (.42, 10.1), (0, 10.5)], 'pc_oro', 8)
    return P


C.modelo('kiosco_musica', kiosco_musica, cimiento='pc_cantera2', grupo='unico', choque=[[-4.2, 4.2, -4.6, 4.6, -1, 1.45], [-1.3, 1.3, 4.3, 5.9, -.5, .3], [-1.3, 1.3, 4.3, 5.3, -.5, .88], [-5.2, 5.2, -5.2, 5.2, 4.7, 7]])


def fuente_grande():
    """Fuente de la Estrella: tres tazas, tritones de cobre y chorros"""
    P = dm.Pieza()
    P.torno(0, 0, [(8.6, 0), (8.6, .16), (8.1, .16), (8., .7), (8.25, .82), (7.5, .82), (7.5, .4)], 'pc_cantera', 24, liso=False)
    P.torno(0, 0, [(7.55, .62), (0, .62)], 'agua', 24)
    P.torno(0, 0, [(2.1, .4), (1.8, 1.3), (1.1, 1.7), (.9, 2.9), (3.5, 3.6), (3.7, 3.85), (3.3, 3.8), (.9, 3.6), (.7, 5.), (1.8, 5.5), (1.9, 5.7), (.5, 5.6), (.45, 6.4)], 'pc_cantera', 24, liso=True)
    P.torno(0, 0, [(3.35, 3.82), (.8, 3.82)], 'agua', 20), P.torno(0, 0, [(1.7, 5.68), (.4, 5.68)], 'agua', 14)
    figura(P, 0, 0, 6.4, 3., 'pc_bronce', 0, 0)
    M('pc_chorro', 'cfe0e0', 'liso', .15, clase=kit.TELA)
    for k in range(8):
        t = TAU * k / 8
        c, s = math.cos(t), math.sin(t)
        if kit.NIVEL < 2:
            for a, b in ((3.6, 3.85),):
                P.tubo([(c * (3.6 + .25 * j), -s * (3.6 + .25 * j), 3.85 - .42 * j ** 1.55) for j in range(5)], [.05, .06, .07, .08, .1], 'pc_chorro', 4)
        if k % 2:
            continue
        x, o = 5.6 * c, 5.6 * s
        P.torno(x, o, [(.7, .4), (.6, 1.), (.4, 1.2)], 'pc_cantera2', 8)
        figura(P, x, o, 1.1, 1.7, 'pc_bronce', t - math.pi / 2, 2)
        if kit.NIVEL < 2:
            P.tubo([(x + (0 - x) * j / 7, -(o + (0 - o) * j / 7), 2.5 + 2.6 * (j / 7) * (1.1 - j / 7) * 2 - j * .02) for j in range(6)], [.05] * 6, 'pc_chorro', 4)
    return P


C.modelo('fuente_grande', fuente_grande, cimiento='pc_cantera2', grupo='unico', choque=[[-7.4, 7.4, -7.4, 7.4, -1, .8], [-1.8, 1.8, -1.8, 1.8, 0, 6]])


def fuente_chica(tipo):
    P = dm.Pieza()
    lados = (8, 6, 24)[tipo]
    P.torno(0, 0, [(3., 0), (3., .14), (2.7, .14), (2.6, .62), (2.8, .72), (2.4, .72), (2.4, .35)], ('pc_cantera', 'pc_cantera2', 'pc_marmol')[tipo], lados, liso=False)
    P.torno(0, 0, [(2.45, .55), (0, .55)], 'agua', max(12, lados))
    if tipo == 0:
        P.torno(0, 0, [(.5, .35), (.4, 1.1), (.24, 1.3), (.22, 1.9), (1.2, 2.25), (1.25, 2.4), (.2, 2.3), (.18, 2.9), (.45, 3.05), (0, 3.4)], 'pc_cantera', 14, liso=True)
        P.torno(0, 0, [(1.1, 2.36), (.2, 2.36)], 'agua', 12)
    elif tipo == 1:
        P.caja(-.6, .6, -.6, .6, .35, 1.8, 'pc_cantera2', b=.12)
        figura(P, 0, 0, 1.8, 2.2, 'pc_bronce', 0, 1)
        for s in (-1, 1):
            disco(P, s * .0, 1.25, s * .62, .28, 'pc_bronce', 10)
    else:
        for k in range(3):
            figura(P, .55 * math.cos(TAU * k / 3), .55 * math.sin(TAU * k / 3), .4, 2.1, 'pc_bronce', TAU * k / 3 - math.pi / 2, k)
        P.torno(0, 0, [(.2, 2.3), (1.5, 2.7), (1.55, 2.85), (.0, 2.8)], 'pc_bronce', 14, liso=True)
    return P


for _k in range(3):
    C.modelo(f'fuente_{_k}', lambda k=_k: fuente_chica(k), cimiento='pc_cantera2', grupo='unico', choque=[[-2.6, 2.6, -2.6, 2.6, -1, .7], [-.6, .6, -.6, .6, 0, 3]])


def estatua(tipo):
    P = dm.Pieza()
    if tipo == 'ecuestre':
        for k in range(3):
            P.caja(-2.6 + .35 * k, 2.6 - .35 * k, -3.8 + .35 * k, 3.8 - .35 * k, .2 * k, .2 * k + .2, 'pc_cantera')
        P.caja(-1.35, 1.35, -2.5, 2.5, .6, 4.1, 'pc_marmol2', b=.1)
        P.caja(-1.6, 1.6, -2.75, 2.75, 4.1, 4.5, 'pc_cantera')
        for s in (-1, 1):
            P.caja(*sorted((s * 1.35, s * 1.45)), -1.8, 1.8, 1.5, 3.3, 'pc_bronce')
        caballo(P, 0, 0, 4.5, 1.75, 'pc_bronce')
    elif tipo == 'columna':
        for k in range(4):
            P.torno(0, 0, [(4.2 - .6 * k, .2 * k), (4.2 - .6 * k, .2 * k + .2), (3.6 - .6 * k, .2 * k + .2)], 'pc_cantera', 8, liso=False)
        P.caja(-1.5, 1.5, -1.5, 1.5, .8, 4.4, 'pc_marfil', b=.15), P.caja(-1.8, 1.8, -1.8, 1.8, 4.4, 4.8, 'pc_cantera')
        for q in range(4):
            P.torno(1.9 * math.cos(TAU * q / 4 + .785), 1.9 * math.sin(TAU * q / 4 + .785), [(.5, .8), (.5, 1.6), (.3, 1.8), (0, 2.6)], 'pc_bronce', 7)
        P.torno(0, 0, [(1.3, 4.8), (1.05, 5.3), (.95, 9.), (.82, 17.4), (1.1, 17.7), (1.4, 18.6)], 'pc_marfil', 16, liso=True)
        for z in (7., 10.6, 14.2):
            P.torno(0, 0, [(1.0, z), (1.12, z + .1), (1.12, z + .5), (.98, z + .6)], 'pc_cobre', 14, liso=False)
        P.caja(-1.5, 1.5, -1.5, 1.5, 18.6, 19., 'pc_cantera')
        P.torno(0, 0, [(.9, 19), (.8, 19.6), (0, 19.7)], 'pc_cantera', 10)
        figura(P, 0, 0, 19.6, 4.4, 'pc_oro', 0, 0)
        for s in (-1, 1):
            P.cara([(s * .3, .3, 22.6), (s * 2.4, .9, 24.8), (s * 2.1, .8, 23.2), (s * 1.2, .6, 21.8)], 'pc_oro')
    elif tipo == 'obelisco':
        P.caja(-2., 2., -2., 2., 0, .5, 'pc_cantera'), P.caja(-1.3, 1.3, -1.3, 1.3, .5, 2.4, 'pc_marmol2', b=.1)
        P.tronco((-.85, .85, -.85, .85), 2.4, (-.5, .5, -.5, .5), 11.4, 'pc_miel'), P.tronco((-.5, .5, -.5, .5), 11.4, (-.02, .02, -.02, .02), 12.5, 'pc_oro')
    else:
        k = 'abcd'.index(tipo)
        P.caja(-1.1, 1.1, -1.1, 1.1, 0, .3, 'pc_cantera')
        P.torno(0, 0, [(.95, .3), (.72, .5), (.66, 1.9), (.86, 2.05), (.86, 2.25)], ('pc_marmol', 'pc_cantera2', 'pc_marmol2', 'pc_cantera')[k], (4, 8, 16, 6)[k], giro=math.pi / 4 if k == 0 else 0, liso=k == 2)
        P.cara([(x, -y, 2.25) for x, y in ((-.6, -.6), (.6, -.6), (.6, .6), (-.6, .6))], 'pc_cantera')
        figura(P, 0, 0, 2.25, 2.5 + .2 * k, 'pc_bronce' if k != 3 else 'pc_marmol', 0, k)
    return P


for _t, _q in (('ecuestre', 4.4), ('columna', 19), ('obelisco', 12), ('a', 4.6), ('b', 4.6), ('c', 4.6), ('d', 4.6)):
    _b = {'ecuestre': (1.6, 2.8), 'columna': (1.8, 1.8)}.get(_t, (1.1, 1.1))
    C.modelo(f'estatua_{_t}', lambda t=_t: estatua(t), cimiento='pc_cantera2', grupo='unico', choque=[[-_b[0], _b[0], -_b[1], _b[1], -1, _q]])


def quiosco(k):
    """Kioscos de la avenida: periódicos, flores, café y helados"""
    P = dm.Pieza()
    r = random.Random(60 + k)
    c, d = (('pc_verde', 'pc_patina'), ('pc_marino', 'pc_cobre'), ('pc_vinito', 'pc_patina2'), ('pc_verde', 'pc_pizarra'))[k]
    n = (8, 6, 8, 6)[k]
    P.torno(0, 0, [(1.7, 0), (1.7, .2), (1.6, .25), (1.6, 1.05), (1.8, 1.1), (1.8, 1.2)], c, n, liso=False)
    P.torno(0, 0, [(1.45, 1.2), (1.45, 2.6)], 'vidrio_luz' if k != 1 else 'pc_nogal', n, liso=False)
    for i in range(n):
        t = TAU * i / n
        P.torno(1.5 * math.sin(t), 1.5 * math.cos(t), [(.08, 1.2), (.08, 2.6)], c, 4)
    P.torno(0, 0, [(1.7, 2.5), (2.2, 2.65), (2.15, 2.85), (1.3, 3.4), (.8, 4.1), (.3, 4.5), (.08, 5.3)], d, n, liso=False)
    P.torno(0, 0, [(.08, 5.2), (.2, 5.4), (0, 5.7)], 'pc_oro', 6)
    if k == 1 and kit.NIVEL < 2:
        for i in range(10):
            t = TAU * i / 10
            P.torno(2.1 * math.sin(t), 2.1 * math.cos(t), [(.16, 0), (.2, .5), (.38, .8), (.3, 1.1), (0, 1.2)], r.choice(['pc_f1', 'pc_f2', 'pc_f3', 'pc_f4']), 6)
    elif kit.NIVEL < 2:
        P.cara([(-1.2, -1.5, 2.45), (1.2, -1.5, 2.45), (1.2, -2.6, 2.1), (-1.2, -2.6, 2.1)], ('TA', 'TB', 'TC', 'TE')[k])
    return P


for _k in range(4):
    C.modelo(f'quiosco_{_k}', lambda k=_k: quiosco(k), cimiento='pc_cantera2', hundido=1., grupo='unico', choque=[[-1.5, 1.5, -1.5, 1.5, -1, 3]])


def puente_parque():
    P = ds.puente(None, 11., 3.4, 1.9)
    ds.cambia(P, 'L_piedra', 'pc_gris'), ds.cambia(P, 'L_cantera', 'pc_cantera'), ds.cambia(P, 'banqueta', 'pc_losa')
    return P


C.modelo('puente', puente_parque, choque='malla', cimiento=None, grupo='unico')


def reja_jardin():
    """Entrada de un patio: dos pilares, reja de fierro y copas"""
    P = dm.Pieza()
    for s in (-1, 1):
        P.caja(s * 2.6 - .45, s * 2.6 + .45, -.45, .45, 0, 3.6, 'pc_cantera', b=.05), P.caja(s * 2.6 - .6, s * 2.6 + .6, -.6, .6, 3.6, 3.85, 'pc_cantera')
        P.torno(s * 2.6, 0, [(.15, 3.85), (.38, 4.2), (.42, 4.5), (.0, 4.8)], 'pc_bronce', 8)
        P.caja(*sorted((s * 3., s * 4.6)), -.2, .2, 0, 3.1, 'pc_marfil', 'pc_cantera')
    if kit.NIVEL < 2:
        for k in range(24):
            u = -2.1 + 4.2 * k / 23
            h = 2.7 + .8 * math.sin(math.pi * k / 23)
            rect(P, u - .02, u + .02, .1, h, 0, 'pc_negro')
        for z in (.3, 2.2):
            rect(P, -2.15, 2.15, z, z + .06, 0, 'pc_negro')
    return P


C.modelo('reja', reja_jardin, cimiento='pc_cantera2', grupo='unico')


# ---------------------------------------------------------------- mobiliario (se dibuja por montones, ver paseo.gd)
def farola(k):
    P = dm.Pieza()
    m = 'pc_patina3' if k == 1 else 'pc_negro'
    P.torno(0, 0, [(.26, 0), (.24, .35), (.12, .6), (.09, 1.2), (.065, 3.6), (.12, 3.7), (.06, 3.8)], m, 8, liso=True)
    focos = [(0, 4.1)] if k == 0 else [(-.62, 3.9), (.62, 3.9), (0, 4.6)]
    for u, z in focos:
        P.torno(u, 0, [(.1, z - .24), (.24, z), (.2, z + .22), (0, z + .32)], 'pc_foco', 8, liso=True)
        P.torno(u, 0, [(.2, z + .2), (.1, z + .36), (0, z + .5)], m, 6)
    if k and kit.NIVEL < 2:
        for s in (-1, 1):
            P.tubo([(0, 0, 3.1), (s * .4, 0, 3.15), (s * .62, 0, 3.66)], [.045, .04, .04], m, 5)
        P.torno(0, 0, [(.05, 3.8), (.05, 4.4)], m, 5)
    return P


def banca():
    P = dm.Pieza()
    for u in (-.8, .8):
        P.caja(u - .04, u + .04, -.3, .3, 0, .42, 'pc_negro'), P.caja(u - .04, u + .04, -.36, -.28, .4, .95, 'pc_negro')
    for k in range(4):
        P.caja(-.95, .95, -.26 + .15 * k, -.15 + .15 * k, .42, .47, 'pc_nogal')
    for z in (.6, .78):
        P.caja(-.95, .95, -.36, -.31, z, z + .12, 'pc_nogal')
    return P


def macetero(k):
    P = dm.Pieza()
    if k == 0:
        P.torno(0, 0, [(.4, 0), (.3, .12), (.62, .62), (.7, .72)], 'pc_cantera', 10, liso=True)
        P.torno(0, 0, [(.6, .7), (.75, 1.), (.5, 1.35), (0, 1.5)], 'pc_seto', 8)
        for i in range(7):
            t = TAU * i / 7
            P.torno(.6 * math.cos(t), .6 * math.sin(t), [(.0, .72), (.18, .88), (0, 1.05)], 'pc_f1' if i % 2 else 'pc_f3', 5)
    else:
        P.caja(-.45, .45, -.45, .45, 0, .7, 'pc_verde', b=.05)
        P.torno(0, 0, [(.06, .7), (.06, 1.)], 'tronco', 5)
        for z, R in ((1., .52), (1.7, .4), (2.3, .28)):
            P.torno(0, 0, [(.1, z), (R, z + .22), (R * .8, z + .5), (0, z + .62)], 'pc_seto', 8)
    return P


def seto(k):
    """Seto recortado de 4 m; el 1 es una mata redonda y el 2 un cono"""
    P = dm.Pieza()
    r = random.Random(k)
    if k == 0:
        n = 5
        for i in range(n):
            a, b = -2 + 4 * i / n, -2 + 4 * (i + 1) / n
            q = r.uniform(-.04, .04)
            P.tronco((a, b, -.4 + q, .4 + q), 0, (a, b, -.36, .36 + q), .85 + q, 'pc_seto')
    elif k == 1:
        P.torno(0, 0, [(.5, 0), (.72, .4), (.6, .85), (0, 1.08)], 'pc_seto', 9, liso=True)
    else:
        P.torno(0, 0, [(.62, 0), (.7, .35), (.42, 1.6), (.14, 2.7), (0, 2.95)], 'pc_seto', 9, liso=True)
    return P


def arbol(k):
    """Árboles de alineación: tilo, castaño, plátano, magnolia en flor y uno dorado. Copas de bolas de hojas suaves"""
    P = dm.Pieza()
    r = random.Random(700 + k)
    mat, h, R, bajo = (('pc_copa', 8.4, 2.6, 2.7), ('pc_copa2', 9.8, 3., 3.), ('pc_copa3', 9., 2.8, 3.), ('pc_magnolia', 6.8, 2.5, 2.1), ('pc_dorada', 8.2, 2.6, 2.7))[k]
    if kit.NIVEL == 2:
        P.torno(0, 0, [(.15, 0), (.13, bajo)], 'tronco', 3, liso=True)
        P.torno(0, 0, [(.5, bajo - .2), (R, (bajo + h) * .47), (R * .8, h * .84), (0, h)], mat, 5, liso=True)
        return P
    P.torno(0, 0, [(.26, 0), (.17, .5), (.14, bajo + .6)], 'tronco', 7, liso=True)
    if kit.NIVEL == 0:
        for i in range(3):
            t = TAU * i / 3 + r.random()
            P.tubo([(0, 0, bajo - .4), (math.cos(t) * R * .45, math.sin(t) * R * .45, bajo + 1.3)], [.1, .05], 'tronco', 4)
    s = random.Random(900 + k)
    P.torno(0, 0, [(.2, bajo + .3), (R * .72, (bajo + h) * .47), (R * .6, h * .8), (0, h * .9)], mat, 6, liso=True)
    n = 26 if kit.NIVEL == 0 else 8
    for i in range(n):
        # Bolas repartidas en espiral, chicas y encimadas para que la orilla salga rizada
        q = (i + .5) / n
        fi, t = math.acos(1 - 2 * q), i * 2.4
        x, y, z = math.sin(fi) * math.cos(t), math.sin(fi) * math.sin(t), math.cos(fi)
        b = R * (s.uniform(.3, .46) if kit.NIVEL == 0 else .52)
        fuera = s.uniform(.72, .86)
        cx, cy, cz = x * R * fuera, y * R * fuera, (bajo + h) / 2 + z * (h - bajo) * .41
        P.torno(cx, cy, [(0, cz - b * .8), (b * .8, cz - b * .42), (b, cz + b * .1), (b * .66, cz + b * .62), (0, cz + b * .86)] if kit.NIVEL == 0 else [(0, cz - b * .8), (b, cz), (0, cz + b * .8)], mat, 6 if kit.NIVEL == 0 else 5, giro=s.random() * 3, liso=True)
    return P


def cipres():
    P = dm.Pieza()
    P.torno(0, 0, [(.16, 0), (.14, .6)], 'tronco', 6)
    P.torno(0, 0, [(.3, .4), (.85, 1.4), (.95, 3.), (.7, 5.6), (.3, 7.6), (0, 8.6)], 'pc_copa2', 9, liso=True)
    return P


def mesas(k):
    """Mesa de café con sus sillas; con sombrilla o sin ella"""
    r = random.Random(80 + k)
    P = dm.Pieza()
    P.torno(0, 0, [(.24, 0), (.04, .06), (.04, .72)], 'pc_negro', 6), P.torno(0, 0, [(.42, .72), (.42, .77), (0, .77)], 'pc_marmol', 10)
    for i in range(3):
        a = TAU * i / 3 + r.uniform(-.3, .3)
        c, s = math.cos(a), math.sin(a)
        x, o = .82 * c, .82 * s
        P.torno(x, o, [(.21, .43), (.21, .47), (0, .47)], 'pc_nogal', 7)
        for q in range(4):
            t = TAU * q / 4 + a + .78
            rect(P, x + .17 * math.cos(t) - .015, x + .17 * math.cos(t) + .015, 0, .44, o + .17 * math.sin(t), 'pc_negro')
        bx, bo = x + .2 * c, o + .2 * s
        P.cara([(bx - s * g * .2, -(bo + c * g * .2), z) for g, z in ((-1, .55), (1, .55), (1, .9), (-1, .9))], 'pc_nogal')
    if k < 4:
        a, b = (('TA', 'TB'), ('TC', 'TB'), ('TD', 'TE'), ('TB', 'TB'))[k]
        P.torno(0, 0, [(.03, .75), (.03, 2.65)], 'pc_nogal', 5)
        for i in range(8):
            P.torno(0, 0, [(1.55, 1.98), (1.55, 2.14), (0, 2.7)], a if i % 2 else b, 1, TAU * i / 8, TAU * (i + 1) / 8)
    return P


def bolardo():
    P = dm.Pieza()
    P.torno(0, 0, [(.16, 0), (.12, .12), (.1, .7), (.15, .78), (0, .95)], 'pc_negro', 7)
    return P


def cartelera():
    """Columna de anuncios con su copete de cobre"""
    P = dm.Pieza()
    P.torno(0, 0, [(.75, 0), (.75, .35), (.62, .4), (.62, 3.1), (.85, 3.2), (.85, 3.4), (.7, 3.7), (.3, 4.2), (.06, 4.9)], 'pc_verde', 14, liso=True)
    for i, m in enumerate(('TC', 'TE', 'TD', 'TB', 'TF')):
        t = TAU * i / 5
        P.torno(0, 0, [(.64, .8), (.64, 2.7)], m, 3, t + .1, t + 1.1, liso=False)
    return P


MOBILIARIO = {'farola_0': lambda: farola(0), 'farola_1': lambda: farola(1), 'banca': banca, 'macetero_0': lambda: macetero(0), 'macetero_1': lambda: macetero(1), 'seto_0': lambda: seto(0), 'seto_1': lambda: seto(1), 'seto_2': lambda: seto(2),
              'cipres': cipres, 'bolardo': bolardo, 'cartelera': cartelera}
for _k in range(5):
    MOBILIARIO[f'arbol_{_k}'] = lambda k=_k: arbol(k)
    MOBILIARIO[f'mesa_{_k}'] = lambda k=_k: mesas(k)
for _n_, _f in MOBILIARIO.items():
    C.modelo(_n_, _f, cimiento=None, choque=None, grupo='mueble')

# ---------------------------------------------------------------- casas
# Nombre corto, ancho, semilla y lo que se le fija a mano; lo demás sale del estilo
for _i, (_w, _s, _kw) in enumerate((
        (13.4, 101, dict(torre=1)), (15.2, 102, {}), (11.6, 103, {}), (16.8, 104, dict(torre=-1, remata='bulbo')), (12.4, 105, dict(fronton=True)), (10.2, 106, {}), (14.4, 107, dict(techo='pc_cobre')), (17.6, 108, dict(fronton=True, techo='pc_patina')),
        (9.4, 109, {}), (12.8, 110, dict(torre=1, remata='cono')), (15.8, 111, {}), (11., 112, dict(techo='pc_pizarra')), (13.8, 113, {}), (18.4, 114, dict(techo='pc_patina2')))):
    pon_casa(f'piedra_{_i}', _w, _s, 'piedra', grupo='piedra', **_kw)
for _i, (_w, _s, _kw) in enumerate(((16.4, 201, dict(bajo='portal', fronton=True)), (14.2, 202, dict(bajo='portal')), (12.6, 203, dict(bajo='portal')), (18.2, 204, dict(bajo='portal')), (15.4, 205, dict(bajo='arcos')), (13.2, 206, dict(bajo='sobrio', fronton=True)),
                                    (11.4, 207, dict(bajo='portal', muro='pc_ocre', zoc='pc_cantera2')), (17., 208, dict(bajo='portal', muro='pc_rosado', zoc='pc_perla_z')))):
    pon_casa(f'neo_{_i}', _w, _s, 'neo', grupo='neo', **_kw)
for _i, (_w, _s, _kw) in enumerate(((8.6, 301, {}), (10.4, 302, {}), (7.4, 303, {}), (11.8, 304, {}), (9.2, 305, {}), (12.6, 306, {}), (6.6, 307, {}), (8., 308, {}), (10.8, 309, {}), (9.8, 310, dict(remate='teja')), (7.8, 311, dict(remate='teja')), (11.2, 312, dict(torre=-1, remate='mansarda')))):
    pon_casa(f'color_{_i}', _w, _s, 'color', grupo='color', **_kw)
for _i, (_w, _s, _kw) in enumerate(((11.6, 401, {}), (14.2, 402, dict(torre=1, remata='cono')), (9.8, 403, {}), (12.8, 404, {}), (10.6, 405, {}), (15.4, 406, dict(fronton=True)))):
    pon_casa(f'ladrillo_{_i}', _w, _s, 'ladrillo', grupo='ladrillo', **_kw)
for _i, (_w, _s, _kw) in enumerate(((12.8, 501, {}), (16.2, 502, {}), (10.4, 503, {}), (14.4, 504, {}), (18., 505, {}))):
    pon_casa(f'deco_{_i}', _w, _s, 'deco', grupo='deco', **_kw)
for _i, (_w, _s, _kw) in enumerate(((11.4, 601, {}), (13.8, 602, dict(torre=-1, remata='pagoda')), (9.6, 603, {}), (15.2, 604, {}), (12.2, 605, {}), (10.4, 606, {}), (16.6, 607, dict(torre=1, remata='bulbo')))):
    pon_casa(f'nuevo_{_i}', _w, _s, 'nuevo', grupo='nuevo', **_kw)
# Casas bajas para el fondo de las manzanas grandes
for _i, (_w, _s, _e, _n2, _kw) in enumerate(((9.4, 701, 'color', 1, dict(bajo='sobrio', remate='teja')), (11.2, 702, 'color', 1, dict(bajo='arcos', toldo=None)), (8.4, 703, 'ladrillo', 1, dict(bajo='arcos', toldo=None)), (12.4, 704, 'piedra', 1, dict(bajo='sobrio')),
                                             (10.2, 705, 'color', 2, dict(bajo='sobrio', remate='mansarda')), (7.6, 706, 'color', 1, dict(bajo='sobrio', remate='teja')),
                                             (10.8, 707, 'color', 1, dict(bajo='sobrio', remate='teja', muro='pc_ocre')), (9., 708, 'color', 2, dict(bajo='sobrio', remate='teja', muro='pc_rosado')), (12., 709, 'ladrillo', 1, dict(bajo='sobrio')), (8.2, 710, 'color', 1, dict(bajo='arcos', toldo=None, muro='pc_agua', remate='mansarda')),
                                             (11.6, 711, 'neo', 1, dict(bajo='sobrio', muro='pc_nata')), (9.8, 712, 'color', 1, dict(bajo='sobrio', remate='teja', muro='pc_vainilla')))):
    pon_casa(f'patio_{_i}', _w, _s, _e, _n2, grupo='patio', chimenea=False, **_kw)
# Unas cuantas de los otros barrios
for _l, _w, _s in (('a', 6., 2004), ('a', 5.6, 2011), ('b', 9., 2018), ('n', 11., 2030), ('t', 9.4, 2041), ('m', 9., 2052)):
    C.casa(_l, _w, _s, grupo='colada')

# Esquinas: ángulo de la manzana, estilo, ochava o redondeo y torre (cúpula, volada)
for _a, _s, _e, _n2, _c, _q, _t, _kw in (
        (45, 801, 'piedra', 4, 4.4, 5, ('campana', False), {}), (52, 802, 'nuevo', 4, 4.6, 0, ('bulbo', True), {}), (52, 803, 'deco', 5, 6., 6, None, {}), (60, 804, 'piedra', 4, 4.4, 0, ('cono', True), {}), (60, 805, 'color', 3, 4., 0, None, {}),
        (68, 806, 'neo', 3, 4.6, 0, ('media', False), dict(bajo='arcos')), (68, 807, 'ladrillo', 4, 4.2, 0, ('campana', True), {}), (76, 808, 'piedra', 4, 4.6, 0, ('campana', True), {}), (76, 809, 'nuevo', 4, 5., 5, ('pagoda', False), {}), (76, 810, 'deco', 5, 6., 6, None, {}),
        (84, 811, 'piedra', 5, 4.4, 0, ('bulbo', True), {}), (84, 812, 'color', 3, 3.6, 0, ('cono', True), {}), (84, 813, 'neo', 3, 5., 0, ('media', False), dict(bajo='arcos')), (84, 814, 'ladrillo', 3, 4., 0, None, {}),
        (91, 815, 'piedra', 4, 4.6, 0, ('casco', False), {}), (91, 816, 'nuevo', 4, 5., 6, ('campana', False), {}), (91, 817, 'deco', 6, 6., 6, None, {}), (91, 818, 'color', 4, 4., 0, ('bulbo', True), {}), (91, 819, 'piedra', 5, 4.4, 0, ('campana', True), dict(techo='pc_cobre')),
        (98, 820, 'neo', 3, 5., 0, ('campana', False), dict(bajo='arcos')), (98, 821, 'ladrillo', 4, 4.4, 0, ('cono', True), {}), (98, 822, 'piedra', 4, 4.8, 5, ('media', False), {}), (98, 823, 'color', 3, 4., 0, None, {}),
        (106, 824, 'nuevo', 4, 4.6, 0, ('bulbo', True), {}), (106, 825, 'piedra', 4, 5., 6, ('campana', False), {}), (106, 826, 'color', 3, 4., 0, ('campana', True), {}), (116, 827, 'piedra', 4, 4.4, 0, ('pagoda', True), {}), (116, 828, 'deco', 5, 5., 6, None, {}),
        (128, 829, 'piedra', 4, 4.2, 0, ('cono', True), {}), (128, 830, 'color', 3, 4., 0, None, {}), (142, 831, 'nuevo', 4, 4., 0, None, {}), (142, 832, 'neo', 3, 4., 0, None, dict(bajo='arcos')), (156, 833, 'piedra', 4, 4., 0, None, {}), (156, 834, 'color', 3, 4., 0, ('campana', True), {})):
    pon_esquina(f'esq{_a}_{_s}', _a, _s, _e, _n2, _c, _q, _t, **_kw)


# Cabezas de manzana: las cuñas que dan a una plaza, con fachada al frente y a los dos lados
def cabeza(ang, w, d=12., largo=13.):
    t = math.radians(ang) / 2
    s, c = math.sin(t), math.cos(t)
    A = (w / 2 + largo * s, -largo * c)
    q = A[0] / c
    if q <= d + 1.5:
        # Las dos medianeras se topan al centro
        return [(-w / 2, 0), (w / 2, 0), A, (0., A[1] - q * s), (-A[0], A[1])], ['c', 'c', 'm', 'm', 'c']
    B = (A[0] - d * c, A[1] - d * s)
    return [(-w / 2, 0), (w / 2, 0), A, B, (-B[0], B[1]), (-A[0], A[1])], ['c', 'c', 'm', 'p', 'm', 'c']


def pon_cabeza(nombre, ang, w, semilla, cual, n, remata, **cambia):
    def arma():
        r = random.Random(semilla)
        E = estilo(r, cual, n, **cambia)
        E.update(mete=.85, chimenea=False)
        P = dm.Pieza()
        pts, tipos = cabeza(ang, w)
        edificio(P, r, pts, tipos, E, [0])
        cimenta(P, pts)
        z = E['h0'] + sum(F['h'] for F in E['pisos'])
        if remata == 'gemelas':
            for s in (-1, 1):
                torreon(P, r, s * (w / 2 - 1.7), -2., 1.9, z + .2, z + 4.2, E, 'campana', 6)
        elif remata == 'frontis':
            ec.silueta(P, [(-w * .3, z + .28), (w * .3, z + .28), (0, z + 2.8)], -.6, .25, E['trim'], E['trim'])
            disco(P, 0, z + 1.25, .3, .6, 'pc_bronce')
            torreon(P, r, 0, -5.6, 2.7, z + .3, z + 4.8, E, 'media', 8)
        else:
            torreon(P, r, 0, -4.2, min(3., w * .2), z + .2, z + 5.4, E, remata, 8)
        return P
    pts, _ = cabeza(ang, w)
    C.modelo(nombre, arma, choque='malla', cimiento=None, grupo='cabeza').update(ang=ang, frente=w, lado=13.)


for _a, _w, _s, _e, _n2, _t, _kw in ((30, 12., 851, 'piedra', 4, 'bulbo', {}), (30, 16., 852, 'nuevo', 4, 'campana', {}), (30, 10., 853, 'color', 3, 'cono', dict(remate='mansarda')), (42, 14., 854, 'neo', 3, 'frontis', dict(bajo='portal')), (42, 18., 855, 'piedra', 4, 'gemelas', {}),
                                     (42, 12., 856, 'ladrillo', 4, 'pagoda', {}), (54, 16., 857, 'piedra', 4, 'casco', {}), (54, 20., 858, 'nuevo', 4, 'gemelas', {}), (54, 13., 859, 'color', 4, 'campana', dict(remate='mansarda')), (66, 18., 860, 'neo', 3, 'frontis', dict(bajo='arcos')),
                                     (66, 14., 861, 'piedra', 5, 'bulbo', {}), (18, 10., 862, 'piedra', 4, 'campana', {}), (18, 13., 863, 'ladrillo', 3, 'cono', {}),
                                     (80, 15., 864, 'piedra', 4, 'campana', {}), (80, 20., 865, 'neo', 3, 'frontis', dict(bajo='portal')), (80, 25., 866, 'nuevo', 4, 'gemelas', {}), (96, 16., 867, 'color', 4, 'bulbo', dict(remate='mansarda')), (96, 22., 868, 'piedra', 4, 'gemelas', {}),
                                     (96, 28., 869, 'neo', 3, 'frontis', dict(bajo='arcos')), (112, 17., 870, 'ladrillo', 4, 'pagoda', {}), (112, 24., 871, 'piedra', 4, 'casco', {}), (66, 23., 872, 'piedra', 4, 'gemelas', {}), (66, 28., 873, 'nuevo', 4, 'bulbo', {})):
    pon_cabeza(f'cabeza{_a}_{_s}', _a, _w, _s, _e, _n2, _t, **_kw)


# Palacetes sueltos para la calle de las embajadas
def palacete(k):
    r = random.Random(960 + k)
    cual, n, w, d, techo_, kw = ((('neo', 1, 17., 12.5, 'azotea', dict(muro='pc_marfil')), ('piedra', 2, 15., 12., 'mansarda', dict(techo='pc_patina')), ('nuevo', 2, 16., 13., 'panza', dict(muro='pc_rosado', techo='pc_cobre')), ('ladrillo', 2, 15., 12., 'mansarda2', dict(techo='pc_pizarra')),
                                  ('neo', 2, 19., 13., 'azotea', dict(muro='pc_vainilla')), ('color', 1, 14., 11., 'mansarda', dict(muro='pc_agua', techo='pc_patina3')), ('deco', 2, 17., 13., 'azotea', dict(muro='pc_nata')))[k])
    E = estilo(r, cual, n, bajo='sobrio', toldo=None, remate=techo_, chimenea=False, h0=4.4, **kw)
    E['pisos'][0]['balcon'] = 'ind'
    P = dm.Pieza()
    pts = [(-w / 2, 0), (w / 2, 0), (w / 2, -d), (-w / 2, -d)]
    arriba = edificio(P, r, pts, ['c'] * 4, E, [2])
    z = E['h0']
    if cual != 'deco':
        # Pórtico con terraza
        for s in (-1, 1):
            for x in (1.2, 3.):
                columna(P, s * x, 2.2, .5, z - .2, .26, 'pc_cantera', 9)
        P.caja(-3.5, 3.5, 0, 2.7, z - .2, z + .25, 'pc_cantera')
        balcon(P, -3.4, 3.4, z + .28, 2.6, 'pc_cantera', macizo=True)
    else:
        P.caja(-3.4, 3.4, 0, 2.8, z - .7, z - .45, 'pc_blanco'), P.torno(3., 2.4, [(.14, .5), (.14, z - .7)], 'pc_blanco', 8)
    for q in range(3):
        P.caja(-3.6 - .3 * (2 - q), 3.6 + .3 * (2 - q), 0, 2.9 + .32 * (2 - q), .17 * q, .17 * q + .17, 'pc_marmol')
    rect(P, -.95, .95, .5, 3.2, .08, E['porton'])
    if k in (1, 2):
        cupula(P, 0, -d / 2, 2.6, arriba - .2, ('campana', 'casco')[k - 1], E['techo'], gajos=8)
    elif k == 4:
        P.torno(0, -d / 2, [(3.2, arriba - 1), (3.2, arriba + 1.6), (3.5, arriba + 1.8)], 'pc_cantera', 16, liso=True)
        cupula(P, 0, -d / 2, 3.3, arriba + 1.8, 'media', 'pc_patina', gajos=10)
    elif k == 3:
        torreon(P, r, w / 2 - .6, -.6, 2., .2, arriba + 1.8, E, 'cono', 6)
    return P


for _k in range(7):
    C.modelo(f'palacete_{_k}', lambda k=_k: palacete(k), cimiento='pc_cantera2', grupo='palacete')

C.guarda()
