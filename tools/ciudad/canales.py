"""Los Canales: casas angostas de colores, bodegas, puentes, botes y lo único del barrio.

    bash tools/ciudad/turno.sh modelos canales

Las casas propias salen de alta(): se escoge planta baja, ventanas y remate de cada una, a mano, en la lista CASAS.
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kit
from kit import dm, ds, ec

TAU = math.tau
C = kit.Catalogo('canales')
ds.activa('a')

# ---------------------------------------------------------------- colores del barrio
for n, c in (('k_coral', 'cf5638'), ('k_mostaza', 'dca238'), ('k_azul', '3d7596'), ('k_botella', '2e5545'), ('k_rosa', 'd99c88'), ('k_agua', '74aaa0'),
             ('k_crema', 'ece0c2'), ('k_lila', '9c8ca6'), ('k_vino', '7c2f35'), ('k_noche', '33434f'), ('k_arena', 'cbb288'), ('k_cielo', 'a9c4cc'), ('k_oliva', '7f8550')):
    kit.material(n, c, 'cal', .9, clase=kit.MURO)
for n, c in (('k_lad_rojo', '9c4632'), ('k_lad_cafe', '6b4334'), ('k_lad_miel', 'b98b58'), ('k_lad_gris', '77706a')):
    kit.material(n, c, 'ladrillo', .88, clase=kit.MURO)
for n, c in (('k_tab_verde', '3f6b57'), ('k_tab_azul', '46708a'), ('k_tab_negra', '2f3230'), ('k_tab_roja', '8a3c2f'), ('k_tab_miel', 'a97b4c'), ('k_tab_blanca', 'd9d6c9')):
    kit.material(n, c, 'rayado', .8, clase=kit.MURO)
for n, c in (('k_post_v', '2d5a48'), ('k_post_r', '8b2f28'), ('k_post_a', '2f4f73'), ('k_post_n', '26282a'), ('k_post_o', 'c48a34'), ('k_post_t', '3f8a86')):
    kit.material(n, c, 'rayado', .5)
for n, c in (('casco_r', 'a23a2c'), ('casco_a', '2d5e80'), ('casco_v', '2f6652'), ('casco_n', '2b2a28'), ('casco_m', '7b5434'), ('casco_o', 'd39a36'), ('casco_b', 'dcd6c6')):
    kit.material(n, c, 'liso', .55, clase=kit.MURO)
kit.material('k_mojada', '6d6a5e', 'piedra', .7)
kit.material('k_duela', '86623f', 'madera', .8)
kit.material('k_duela_v', '6e6455', 'madera', .85)
kit.material('k_lona', 'd9cfb6', 'liso', .95, clase=kit.TELA)
kit.material('k_espuma', 'cfdcd6', 'cal', .5, clase=kit.AGUA)
kit.material('k_paja', 'b59a5e', 'hojas', .95)
kit.material('sauce_a', '6f8f3f', 'hojas', .8, clase=kit.HOJA)
kit.material('sauce_b', '87a34a', 'hojas', .8, clase=kit.HOJA)
kit.material('sauce_c', '55762f', 'hojas', .8, clase=kit.HOJA)
kit.material('olmo_a', '5f7d3a', 'hojas', .8, clase=kit.HOJA)
kit.material('olmo_b', '7a9347', 'hojas', .8, clase=kit.HOJA)
kit.material('olmo_c', '4d6b35', 'hojas', .8, clase=kit.HOJA)
kit.material('k_pato', 'e8e4d6', 'liso', .8)
kit.material('k_pato2', '5e4a37', 'liso', .8)
kit.material('k_teja_r', 'b4633f', 'teja', .9)
kit.material('k_pizarra', '5d6772', 'teja', .7)
# Las tejas de las casas angostas, menos negras: desde los techos se veía todo del mismo color
kit.material('teja1', 'a0533a', 'teja', .9)
kit.material('teja2', '646a70', 'teja', .85)
ds._hechos[ds.x_canal].update({n: dm._mats[n] for n in ('teja1', 'teja2')})


# ---------------------------------------------------------------- casas
def ventana_pintada(P, r, x, y0, y1, z0, z1, lado, marco):
    """Ventana sencilla en un costado de la casa"""
    a, b = sorted((x, x + lado * .06))
    P.caja(a, b, y0 - .1, y1 + .1, z0 - .12, z1 + .1, marco)
    a, b = sorted((x + lado * .05, x + lado * .09))
    P.caja(a, b, y0, y1, z0, z1, ec.vidrio(r, .2))


def enredadera(P, r, w, h, n=46):
    x0 = r.choice([-1, 1]) * w * .4
    for _ in range(n):
        z = h * r.random() ** 1.2
        x = x0 - math.copysign(abs(r.gauss(0, .13 + z / h * .1) * w), x0)
        if abs(x) < w / 2:
            ec.bola(P, r, x, .1, z, r.uniform(.17, .26), 'verde', 4)


# La de distritos.py gasta tres mil triángulos en cada casa
ds.hiedra = lambda P, r, w, h, o=.1: enredadera(P, r, w, h)

# Las casas de distritos.py traen lisos los costados y la espalda: aquí llevan ventanas, porque se ven desde
# los andadores y los techos
_enchueca = ds.enchueca
_ventanea = [None]


def enchueca(P, r, k):
    if _ventanea[0]:
        w, d, marco, semilla = _ventanea[0]
        g = random.Random(semilla)
        # Hasta dónde sube el muro: arriba de ahí ya es techo
        alero = max([v[2] for v in P.v if abs(abs(v[0]) - w / 2) < .08 and abs(v[1] - d) < .12], default=0.)
        for s in (-1, 1):
            for y in (-3.6, -8.):
                for z in (4.7, 7.6, 10.2):
                    if g.random() < .5 and z + 1.7 < alero:
                        ventana_pintada(P, g, s * w / 2, y - .45, y + .45, z, z + 1.3, s, marco)
        n = max(1, round(w / 2.8))
        for i in range(n):
            c = -w / 2 + w * (i + .5) / n
            for z in (1., 4.2, 7.2, 10.):
                if z + 1.7 > alero:
                    continue
                P.caja(c - .5, c + .5, -d - .06, -d, z - .1, z + 1.35, marco)
                P.caja(c - .4, c + .4, -d - .08, -d - .05, z, z + 1.25, ec.vidrio(g, .2))
    _enchueca(P, r, k)


ds.enchueca = enchueca


def planta_baja(P, r, w, n, z0, z, muro, marco, clase, puerta, lona):
    a = w / n
    if clase == 'escalera':
        pu = r.choice([0, n - 1])
        for i in range(n):
            u0 = -w / 2 + a * i
            c = u0 + a / 2
            if i == pu:
                P.vano(u0, u0 + a, z0, z, 0, c, 1.1, z0, z0 + 2.6, muro, puerta, .3, 'recto', n=2)
                P.caja(c - .5, c + .5, -.24, -.2, z0 + 2.1, z0 + 2.5, 'vidrio_luz')
                for s in (-1, 1):
                    P.caja(c + s * .66 - .11, c + s * .66 + .11, 0, .1, z0, z0 + 2.65, marco)
                P.caja(c - .9, c + .9, 0, .24, z0 + 2.65, z0 + 2.9, marco)
                e = max(1, round(z0 / .2))
                for k in range(e):
                    P.caja(c - .85, c + .85, .3 * k, .3 * (k + 1) + .15, 0, z0 - z0 / e * k, 'piedra')
            else:
                ec.ventana(P, r, u0, u0 + a, z0, z, 0, c, min(1.35, a - .4), z0 + .6, z0 + 2.7, muro, marco, (2, 3), luz=.35, sill=marco)
    elif clase == 'tienda':
        # Aparador de madera de lado a lado, con su letrero corrido y toldo
        P.caja(-w / 2, w / 2, -.4, 0, z0, z, muro)
        P.caja(-w / 2 + .15, w / 2 - .15, 0, .1, z0, z0 + 2.95, puerta)
        c = r.choice([-1, 1]) * (w / 2 - .95)
        s = -1 if c > 0 else 1
        P.caja(c - .5, c + .5, .1, .13, z0 + .1, z0 + 2.3, 'marco_osc')
        P.caja(c - .38, c + .38, .13, .15, z0 + .9, z0 + 2.15, 'vidrio_luz')
        u0, u1 = sorted((c + s * .75, s * (w / 2 - .35)))
        m = max(1, round((u1 - u0) / 1.2))
        for k in range(m):
            b0, b1 = u0 + (u1 - u0) * k / m + .06, u0 + (u1 - u0) * (k + 1) / m - .06
            P.caja(b0, b1, .1, .14, z0 + .6, z0 + 2.3, r.choice(['vidrio_luz', 'vidrio2']))
        P.caja(-w / 2 + .1, w / 2 - .1, .1, .24, z0 + 2.45, z0 + 2.95, r.choice(['L_verde', 'L_negro', 'L_azul', 'L_rojo']))
        P.caja(-w / 2 + .6, w / 2 - .6, .24, .27, z0 + 2.66, z0 + 2.76, 'L_oro')
        if lona:
            ec.toldo(P, u0 - .1, u1 + .1, z0 + 2.5, .1, 1.35, *lona)
        if z0 > .2:
            P.caja(c - .7, c + .7, 0, .45, 0, z0, 'piedra')
    elif clase == 'porton':
        P.vano(-w / 2, w / 2, 0, z, 0, 0, min(2.5, w * .42), 0, 2.5, muro, puerta, .4, 'bajo')
        P.rosca(0, min(2.5, w * .42), 2.5, 0, .0, .0, muro, 'medio', 2)
        for s in (-1, 1):
            q = w * .36
            P.caja(s * q - .4, s * q + .4, 0, .05, 1.1, 2.5, marco)
            P.caja(s * q - .3, s * q + .3, .05, .07, 1.2, 2.4, ec.vidrio(r, .4))
    else:  # café: arcos grandes con luz adentro
        for i in range(n):
            u0 = -w / 2 + a * i
            c = u0 + a / 2
            ec.ventana(P, r, u0, u0 + a, 0, z, 0, c, min(a - .6, 2.), .15 if i else 0., 2., muro, 'marco_osc', (3, 3), 'medio', .3, .75, jamba='piedra')
        if lona:
            ec.toldo(P, -w / 2 + .2, w / 2 - .2, 3.35, .05, 1.7, *lona)
        for s in (-1, 1):
            P.caja(s * (w / 2 - .2) - .09, s * (w / 2 - .2) + .09, 0, .28, 2.5, 2.85, 'vidrio_luz')


def alta(semilla, w, muro, remate, bajo='escalera', pisos=3, marco='blanco', teja='teja1', arco='recto', post=None, carga=False, d=12., puerta='tablas', lona=None, inclina=.8, balcon=False, flor=None, verde=False, alto=None):
    r = random.Random(semilla)
    ds.activa('a')
    P = dm.Pieza()
    n = 1 if w < 3.6 else 2 if w < 5.4 else 3 if w < 8.4 else 4 if w < 10.6 else 5
    a = w / n
    z0 = {'escalera': r.choice([.4, .6, .8]), 'tienda': .2}.get(bajo, 0.)
    z = z0 + r.uniform(3.3, 3.7)
    if z0:
        P.caja(-w / 2, w / 2, -d, .05, 0, z0, 'piedra')
    P.caja(-w / 2, w / 2, -d, 0, z0, z, muro, sin='f')
    planta_baja(P, r, w, n, z0, z, muro, marco, bajo, puerta, lona)
    ladrillo = 'lad' in muro or muro in ('fach0', 'fach1', 'fach2', 'fach3', 'fach15')
    if r.random() < .6:
        P.caja(-w / 2, w / 2, 0, .1, z - .16, z, marco if not ladrillo else 'piedra')
    for p in range(pisos):
        h = 3.1 - .16 * p
        P.caja(-w / 2, w / 2, -d, 0, z, z + h, muro, sin='f')
        for i in range(n):
            u0 = -w / 2 + a * i
            c = u0 + a / 2
            if carga and i == n // 2:
                # Puerta de carga, una sobre otra hasta el gancho
                P.vano(u0, u0 + a, z, z + h, 0, c, 1.35, z + .1, z + 2.15, muro, puerta, .25, 'bajo', n=2)
                P.caja(c - .85, c + .85, 0, .28, z - .04, z + .08, 'madera')
                continue
            v = min(1.15, a - .5)
            ec.ventana(P, r, u0, u0 + a, z, z + h, 0, c, v, z + (.35 if p == 0 and pisos > 2 else .6), z + h - .45, muro, marco, (2, 3), arco, .15, .18, marco)
            if arco == 'recto':
                P.caja(c - v / 2 - .1, c + v / 2 + .1, 0, .06, z + h - .45, z + h - .24, marco if not ladrillo else 'piedra')
            if post:
                for s in (-1, 1):
                    q = c + s * (v * .75 + .06)
                    P.caja(q - v / 4, q + v / 4, 0, .06, z + .58, z + h - .45, post)
            if flor and r.random() < .55:
                ec.jardinera(P, r, c, v, z + .62, .1, flor)
        if balcon and p == 0:
            ec.balcon(P, -a * .75, a * .75, z + .08, 0, .8, 'fierro', 'piedra')
        z += h
    # Costados y espalda
    for s in (-1, 1):
        for y in (-3.4, -8.2):
            for p in range(1, pisos + 1):
                if r.random() < .55:
                    ventana_pintada(P, r, s * w / 2, y - .45, y + .45, z0 + 3.4 + 2.85 * (p - 1) + .7, z0 + 3.4 + 2.85 * (p - 1) + 2., s, marco)
    for p in range(pisos + 1):
        for i in range(max(1, n - 1)):
            c = -w / 2 + w * (i + .5) / max(1, n - 1)
            P.caja(c - .5, c + .5, -d - .06, -d, .9 + 3. * p, 2.3 + 3. * p, marco)
            P.caja(c - .4, c + .4, -d - .08, -d - .05, 1. + 3. * p, 2.2 + 3. * p, ec.vidrio(r, .2))
    P.caja(-w / 2 + .3, -w / 2 + 1.3, -d - .1, -d, 0, 2.2, puerta)
    # Techo y remate
    t = alto or min(w * .82, 5.4)
    viga_z = z + t * .74
    if remate in ('escalon', 'campana', 'cuello', 'punta', 'medio', 'trapecio'):
        ec.dos_aguas_frente(P, w - .1, d, z - .1, t - .2, -.4 if remate != 'punta' else 0, 0 if remate != 'punta' else .45, teja, None, 'madera' if remate != 'punta' else marco)
        P.cara([(-w / 2 + .05, d, z - .05), (w / 2 - .05, d, z - .05), (0, d, z + t - .3)], muro)
        m = w / 2
        if remate == 'escalon':
            k = 5 if w > 5 else 4
            der = []
            for i in range(k):
                x = m - (m - .5) * i / (k - 1)
                der += [(x, z + (t + .6) * i / k), (x, z + (t + .6) * (i + 1) / k)]
                l = (m - .5) / (k - 1) if i < k - 1 else .5
                for s in (-1, 1):
                    P.caja(min(s * x, s * (x - l)) - .06, max(s * x, s * (x - l)) + .06, -.38, .08, z + (t + .6) * (i + 1) / k, z + (t + .6) * (i + 1) / k + .12, marco)
        elif remate == 'punta':
            der = [(m, z), (0, z + t)]
            viga_z = z + t * .7
        elif remate == 'medio':
            der = [(m, z), (m, z + .5)] + [(m * .82 * math.cos(q), z + .5 + (t * .8) * math.sin(q)) for q in [math.pi / 2 * i / 7 for i in range(8)]]
            P.rosca(0, m * 1.64, z + .5, 0, .0, .0, marco, 'medio', 3)
            for p0, p1 in zip(der[2:], der[3:]):
                for s in (-1, 1):
                    ec.viga(P, (s * p0[0], p0[1]), (s * p1[0], p1[1]), 0, .22, .1, marco)
            P.torno(0, -.15, [(.0, z + .5 + t * .8), (.2, z + .75 + t * .8), (.16, z + .95 + t * .8), (0, z + 1.1 + t * .8)], marco, 8)
        elif remate == 'trapecio':
            der = [(m, z), (m, z + .35), (m * .42, z + t * .92), (m * .42, z + t + .5)]
            P.caja(-m * .42 - .12, m * .42 + .12, -.4, .14, z + t + .5, z + t + .66, marco)
            for s in (-1, 1):
                ec.viga(P, (s * m, z + .35), (s * m * .42, z + t * .92), -.02, .2, .12, marco)
        else:
            curva = [(1, 0), (1, .1), (.93, .2), (.72, .34), (.54, .5), (.45, .7), (.42, .86)] if remate == 'campana' else [(1, 0), (1, .12), (.46, .17), (.46, .86)]
            der = [(m * x, z + (t + .5) * y) for x, y in curva]
            q, y = der[-1]
            P.caja(-q - .15, q + .15, -.38, .16, y, y + .16, marco)
            ec.silueta(P, [(-q - .1, y + .16), (q + .1, y + .16)] + [((q + .1) * math.cos(g), y + .16 + .75 * math.sin(g)) for g in [math.pi * i / 8 for i in range(1, 8)]], -.3, .1, marco)
            for s in (-1, 1):
                for p0, p1 in zip(der[1:], der[2:]):
                    ec.viga(P, (s * p0[0], p0[1]), (s * p1[0], p1[1]), 0, .24, .1, marco)
                if remate == 'cuello':
                    # Volutas a los lados del cuello
                    ec.silueta(P, sorted([(s * m, z + .55), (s * m * .46, z + .55), (s * m * .46, z + t * .62), (s * m * .62, z + t * .38), (s * m * .86, z + t * .24)][::s], key=lambda _: 0), -.28, .04, marco)
        pts = [(-x, y) for x, y in der] + der[::-1]
        ec.silueta(P, pts, -.35, 0, muro)
        if w > 4 and carga:
            P.caja(-.62, .62, 0, .04, z + t * .14, z + t * .14 + 1.5, marco)
            P.caja(-.5, .5, .04, .07, z + t * .14 + .08, z + t * .14 + 1.42, puerta)
        elif w > 3.4:
            P.caja(-.5, .5, 0, .05, z + t * .2, z + t * .2 + 1.25, marco)
            P.caja(-.42, .42, .05, .07, z + t * .2 + .08, z + t * .2 + 1.17, ec.vidrio(r, .3))
    elif remate == 'cornisa':
        P.caja(-w / 2 - .1, w / 2 + .1, -d, .45, z, z + .3, marco)
        for i in range(int(w / .7)):
            u = -w / 2 + .35 + .7 * i
            P.caja(u - .1, u + .1, 0, .36, z - .32, z, marco)
        P.tronco((-w / 2, w / 2, -d, .1), z + .3, (-w / 2 + min(1.6, w * .3), w / 2 - min(1.6, w * .3), -d + 3.2, -3.), z + .3 + min(3.4, w * .5), teja)
        P.caja(-.65, .65, -2.2, -.1, z + .3, z + 2., muro)
        P.caja(-.45, .45, -.1, -.05, z + .5, z + 1.75, puerta if carga else ec.vidrio(r, .3))
        ec.silueta(P, [(-.85, z + 1.95), (.85, z + 1.95), (0, z + 2.6)], -2.4, .1, marco)
        viga_z = z + 1.98
    elif remate == 'doble':
        for s in (-1, 1):
            Q = dm.Pieza()
            ec.dos_aguas_frente(Q, w / 2, d, z - .05, w * .42, 0, .3, teja, muro, marco)
            Q.caja(-.4, .4, 0, .05, z + w * .1, z + w * .1 + 1.1, marco)
            Q.caja(-.3, .3, .05, .07, z + w * .1 + .1, z + w * .1 + 1., ec.vidrio(r, .3))
            ec.une(P, Q, s * w / 4)
        viga_z = None
    else:  # mansarda
        P.caja(-w / 2 - .06, w / 2 + .06, -d, .4, z, z + .26, marco)
        P.tronco((-w / 2, w / 2, -d, .15), z + .26, (-w / 2 + .3, w / 2 - .3, -d + 1.4, -1.2), z + 3.1, teja)
        for i in range(max(1, n - 1)):
            u = -w / 2 + w * (i + .5) / max(1, n - 1)
            P.caja(u - .65, u + .65, -1.7, -.12, z + .5, z + 2.2, marco)
            P.caja(u - .45, u + .45, -.12, -.07, z + .7, z + 2., ec.vidrio(r, .3))
            ec.silueta(P, [(u - .8, z + 2.2), (u + .8, z + 2.2), (u, z + 2.8)], -1.8, 0, marco)
        viga_z = None
    if viga_z:
        # El gancho para subir muebles
        P.caja(-.08, .08, -.3, 1.15, viga_z, viga_z + .18, 'madera')
        P.tubo([(0, -1., viga_z), (0, -1., viga_z - .6)], [.02, .02], 'fierro', 4)
        P.caja(-.09, .09, .92, 1.08, viga_z - .78, viga_z - .58, 'fierro')
    ec.chimenea(P, r.choice([-1, 1]) * w * .22, d * .6, z + .5, z + t + r.uniform(.2, 1.), 'piedra' if not ladrillo else muro)
    if verde:
        enredadera(P, r, w, r.uniform(4.5, 8.))
    if bajo in ('tienda', 'cafe', 'porton') and r.random() < .7:
        ds.letrero(P, r, r.choice([-1, 1]) * (w / 2 - .4))
    f = r.uniform(.94, 1.08)
    P.v = [(x, y, q * f) for x, y, q in P.v]
    ds.enchueca(P, r, inclina)
    return P


# nombre, ancho, muro, remate, y lo demás de alta()
CASAS = [
    ('coral', 5.6, 'k_coral', 'escalon', dict(pisos=4, lona=None, flor='flor_a')),
    ('canario', 6.2, 'k_mostaza', 'cuello', dict(pisos=3, bajo='tienda', puerta='k_post_v', lona=('T3', 'T2'))),
    ('marina', 5., 'k_azul', 'campana', dict(pisos=3, marco='blanco', teja='teja2')),
    ('botella', 5.2, 'k_botella', 'escalon', dict(pisos=4, marco='trim_b', teja='k_pizarra')),
    ('rosada', 7.4, 'k_rosa', 'cornisa', dict(pisos=3, balcon=True, post='k_post_v', teja='k_pizarra')),
    ('menta', 4.4, 'k_agua', 'medio', dict(pisos=3, flor='flor_r')),
    ('crema', 6.4, 'k_crema', 'campana', dict(pisos=3, post='k_post_r', verde=True)),
    ('lila', 4.8, 'k_lila', 'trapecio', dict(pisos=3, teja='teja2')),
    ('vino', 5.8, 'k_vino', 'cornisa', dict(pisos=4, teja='k_pizarra', arco='bajo')),
    ('noche', 4.2, 'k_noche', 'punta', dict(pisos=4, teja='k_pizarra')),
    ('arena', 8.8, 'k_arena', 'mansarda', dict(pisos=2, bajo='cafe', lona=('T1', 'T2'), balcon=True, teja='k_pizarra')),
    ('cielo', 5.4, 'k_cielo', 'medio', dict(pisos=3, bajo='tienda', puerta='k_post_a', lona=('T5', 'T2'))),
    ('oliva', 6.8, 'k_oliva', 'trapecio', dict(pisos=2, post='k_post_o', flor='flor_m')),
    ('almacen_rojo', 7.6, 'k_lad_rojo', 'trapecio', dict(pisos=4, bajo='porton', carga=True, arco='bajo', puerta='k_post_v', marco='trim_b')),
    ('almacen_cafe', 8.2, 'k_lad_cafe', 'punta', dict(pisos=3, bajo='porton', carga=True, arco='bajo', puerta='k_post_r', marco='trim_a', teja='teja2')),
    ('almacen_miel', 6.6, 'k_lad_miel', 'escalon', dict(pisos=4, bajo='porton', carga=True, arco='bajo', puerta='k_post_a')),
    ('almacen_gris', 9.4, 'k_lad_gris', 'doble', dict(pisos=3, bajo='porton', carga=True, arco='bajo', puerta='k_post_o', marco='trim_b')),
    ('almacen_negro', 5.6, 'k_tab_negra', 'punta', dict(pisos=3, bajo='porton', carga=True, puerta='k_post_r', teja='k_teja_r')),
    ('tablas_verde', 5.8, 'k_tab_verde', 'punta', dict(pisos=2, bajo='tienda', puerta='k_post_r', lona=('T4', 'T2'), teja='k_teja_r')),
    ('tablas_azul', 4.6, 'k_tab_azul', 'cuello', dict(pisos=2, teja='k_teja_r', flor='flor_a')),
    ('tablas_roja', 6.2, 'k_tab_roja', 'punta', dict(pisos=2, teja='teja2', post='k_post_n')),
    ('tablas_miel', 7.2, 'k_tab_miel', 'doble', dict(pisos=1, bajo='tienda', puerta='k_post_t', lona=('T6', 'T2'), teja='k_teja_r')),
    ('tablas_blanca', 5., 'k_tab_blanca', 'campana', dict(pisos=2, post='k_post_t', teja='k_teja_r', verde=True)),
    ('ladrillo_flores', 6., 'k_lad_rojo', 'campana', dict(pisos=3, flor='flor_r', post='k_post_n')),
    ('ladrillo_tienda', 7., 'k_lad_cafe', 'escalon', dict(pisos=3, bajo='tienda', puerta='k_post_o', lona=('T1', 'T2'), teja='k_teja_r')),
    ('ladrillo_miel', 5.2, 'k_lad_miel', 'medio', dict(pisos=3, post='k_post_v')),
    ('casona_vino', 10.8, 'k_vino', 'cornisa', dict(pisos=3, balcon=True, teja='k_pizarra', arco='recto')),
    ('casona_crema', 11.4, 'k_crema', 'mansarda', dict(pisos=2, bajo='escalera', post='k_post_a', balcon=True, teja='k_pizarra')),
    ('casona_ladrillo', 10.2, 'k_lad_rojo', 'doble', dict(pisos=3, bajo='cafe', lona=('T3', 'T2'), teja='teja1')),
    ('cafe_coral', 7.8, 'k_coral', 'medio', dict(pisos=2, bajo='cafe', lona=('T4', 'T2'), flor='flor_m')),
    ('cafe_azul', 8.6, 'k_azul', 'cornisa', dict(pisos=2, bajo='cafe', lona=('T2', 'T5'), balcon=True, teja='k_teja_r')),
    ('chata_mostaza', 6.6, 'k_mostaza', 'mansarda', dict(pisos=1, bajo='tienda', puerta='k_post_n', lona=('T7', 'T2'), teja='k_pizarra')),
    ('chata_rosa', 5.6, 'k_rosa', 'punta', dict(pisos=1, teja='k_teja_r', verde=True, flor='flor_r')),
    ('chata_agua', 7., 'k_agua', 'trapecio', dict(pisos=1, bajo='escalera', teja='k_teja_r', post='k_post_o')),
    ('flaca_roja', 3.4, 'k_lad_rojo', 'cuello', dict(pisos=3, teja='teja2')),
    ('flaca_mostaza', 3.3, 'k_mostaza', 'escalon', dict(pisos=4)),
]
for k, (nombre, w, muro, remate, op) in enumerate(CASAS):
    C.modelo(nombre, lambda k=k, w=w, muro=muro, remate=remate, op=op: alta(700 + k * 13, w, muro, remate, **op),
             grupo='almacen' if 'almacen' in nombre else 'cafe' if 'cafe' in nombre else 'casona' if 'casona' in nombre else 'chata' if 'chata' in nombre or 'tablas' in nombre else 'canal')
for letra, medidas in (('a', ((5, 301), (5.4, 305), (5.8, 309), (6.2, 313), (6.6, 317), (5.2, 321), (5.6, 325), (6, 329), (6.4, 333), (4.8, 337), (7, 341), (5, 345), (5.7, 349), (6.3, 353), (5.3, 357), (6.1, 361))),
                       ('m', ((6.5, 401), (7.5, 404), (8, 407), (9, 410), (7, 413), (8.5, 416), (10, 419))),
                       ('n', ((9.5, 431), (10.5, 434), (11.5, 437), (12.5, 440), (9, 443))),
                       ('p', ((9.6, 451),)),
                       ('r', ((4.6, 471), (5.4, 474)))):
    for w, s in medidas:
        def arma(letra=letra, w=w, s=s):
            _ventanea[0] = {'a': (w, 12., 'blanco', s), 'm': (w, 11., 'madera', s), 'n': (w, 13., 'trim_a', s)}.get(letra)
            P = ds.casa(letra, w, s)
            _ventanea[0] = None
            return P
        C.modelo(f'{letra}{w:g}_{s}', arma, grupo=letra)


# ---------------------------------------------------------------- lo único
def angosta():
    """La casa más angosta de la isla: dos metros y medio de frente, cinco pisos y se recarga en la de junto"""
    r = random.Random(4)
    P = alta(17, 2.5, 'k_mostaza', 'cuello', pisos=5, marco='blanco', puerta='k_post_r', flor='flor_r', inclina=.4, alto=2.6)
    P.caja(-1.05, 1.05, .02, .1, 3.62, 3.95, 'L_azul')
    P.caja(-.85, .85, .1, .12, 3.74, 3.82, 'L_oro')
    return P


def campanario():
    """San Telmo: torre de ladrillo y piedra con los pies en el agua, algo ladeada"""
    ds.activa('a')
    P = dm.Pieza()
    P.tronco((-4., 4., -4., 4.), -4, (-3.5, 3.5, -3.5, 3.5), 2., 'L_piedra')
    P.caja(-3.3, 3.3, -3.3, 3.3, 2., 25., 'k_lad_rojo')
    P.vano(-1.6, 1.6, 0, 4.4, 3.52, 0, 1.6, .2, 2.4, 'L_cantera', 'k_post_v', .35, 'medio')
    P.rosca(0, 1.6, 2.4, 3.52, .3, .12, 'L_sillar', 'medio', 12, zi=.2)
    for q in range(4):
        c, s = [(1, 0), (0, 1), (-1, 0), (0, -1)][q]
        g = lambda u, o, z: (u * c + o * s, -(o * c - u * s), z)
        for x in (-2.95, 2.95):
            P.cara([g(x - .4, 3.38, 2), g(x + .4, 3.38, 2), g(x + .4, 3.38, 25), g(x - .4, 3.38, 25)], 'L_cantera')
        for z in (8.2, 13.6):
            P.cara([g(-.9, 3.34, z - .5), g(.9, 3.34, z - .5), g(.9, 3.34, z + 3.), g(-.9, 3.34, z + 3.)], 'L_cantera')
            P.cara([g(-.5, 3.37, z), g(.5, 3.37, z), g(.5, 3.37, z + 1.8), g(0, 3.37, z + 2.4), g(-.5, 3.37, z + 1.8)], 'vidrio')
        # Reloj que ve a los cuatro canales
        disco = lambda R, o, m, zc=20.4: P.cara([g(R * math.cos(t), o, zc + R * math.sin(t)) for t in [TAU * i / 28 for i in range(28)]], m)
        disco(1.95, 3.42, 'L_cobrizo'), disco(1.7, 3.46, 'L_caratula')
        for i in range(12):
            t = TAU * i / 12
            a, b = 1.32 if i % 3 else 1.2, 1.6
            nx, nz = -math.sin(t) * .06, math.cos(t) * .06
            P.cara([g(math.cos(t) * k + nx * e, 3.49, 20.4 + math.sin(t) * k + nz * e) for k, e in ((a, -1), (b, -1), (b, 1), (a, 1))], 'L_negro')
        for t, L, an in ((2.2, .95, .1), (.5, 1.35, .06)):
            nx, nz = -math.sin(t) * an, math.cos(t) * an
            P.cara([g(math.cos(t) * k + nx * e, 3.52, 20.4 + math.sin(t) * k + nz * e) for k, e in ((-.2, -1), (L, -.3), (L, .3), (-.2, 1))], 'L_negro')
        # Campanas a la vista: dos arcos por lado
        for x in (-1.35, 1.35):
            P.cara([g(x - .8, 3.28, 26.2), g(x + .8, 3.28, 26.2), g(x + .8, 3.28, 29.4), g(x + .55, 3.28, 30.), g(x, 3.28, 30.25), g(x - .55, 3.28, 30.), g(x - .8, 3.28, 29.4)], 'sombra')
            P.cara([g(x - .38, 3.31, 27.3), g(x + .38, 3.31, 27.3), g(x + .25, 3.31, 28.3), g(x, 3.31, 28.6), g(x - .25, 3.31, 28.3)], 'L_cobrizo')
    P.caja(-3.7, 3.7, -3.7, 3.7, 25., 25.5, 'L_cantera')
    P.caja(-3.2, 3.2, -3.2, 3.2, 25.5, 31.2, 'L_cantera')
    P.caja(-3.8, 3.8, -3.8, 3.8, 31.2, 31.7, 'L_sillar')
    for x in (-3.3, 3.3):
        for o in (-3.3, 3.3):
            P.tronco((x - .4, x + .4, o - .4, o + .4), 31.7, (x - .05, x + .05, o - .05, o + .05), 34., 'L_cantera')
    # Bulbo de cobre verde
    P.torno(0, 0, [(3., 31.7), (2.7, 32.6), (2.75, 33.4), (3.05, 34.4), (2.7, 35.8), (1.6, 36.9), (.95, 37.6), (.9, 39.4), (1.2, 39.7), (.8, 40.6), (.2, 41.8), (.07, 44.4)], 'L_cobre', 16)
    P.torno(0, 0, [(0, 44.2), (.32, 44.5), (0, 44.9)], 'L_oro', 8)
    P.caja(-.6, .6, -.03, .03, 45.2, 45.3, 'L_oro')
    P.caja(-.04, .04, -.03, .03, 44.8, 46., 'L_oro')
    P.v = [(x + .032 * max(0, z), y, z) for x, y, z in P.v]
    return P


def aduana():
    """La Aduana Vieja: bodegón de piedra con arcos frente a la dársena, techo de cobre y torrecilla"""
    r = random.Random(8)
    ds.activa('p')
    P = dm.Pieza()
    w, d, n = 34., 15., 11
    a = w / n
    P.caja(-w / 2, w / 2, -d, 0, 0, 5.4, 'L_sillar', sin='f')
    for i in range(n):
        u0 = -w / 2 + a * i
        P.vano(u0, u0 + a, 0, 5.4, 0, u0 + a / 2, 2.1, 0, 2.9, 'L_sillar', ('tablas', 'vidrio_luz', 'tablas_a')[(i * 7) % 3], .7, 'medio')
        P.rosca(u0 + a / 2, 2.1, 2.9, 0, .28, .1, 'cantera_c', 'medio', 10, zi=0)
    P.caja(-w / 2 - .1, w / 2 + .1, -d, .3, 5.4, 5.8, 'cantera_c')
    P.caja(-w / 2, w / 2, -d, 0, 5.8, 10., 'cantera4', sin='f')
    for i in range(n):
        u0 = -w / 2 + a * i
        ec.ventana(P, r, u0, u0 + a, 5.8, 10., 0, u0 + a / 2, 1.3, 6.7, 9.1, 'cantera4', 'blanco', (2, 3), 'recto', .3, .25, 'cantera_c', 'cantera_c')
    P.caja(-w / 2 - .4, w / 2 + .4, -d - .3, .6, 10., 10.5, 'cantera_c')
    P.tronco((-w / 2 - .2, w / 2 + .2, -d - .2, .4), 10.5, (-w / 2 + 5.4, w / 2 - 5.4, -d * .5 - .5, -d * .5 + .5), 16.4, 'L_cobre')
    # Cuerpo del centro con frontón y reloj de sol
    P.caja(-5.2, 5.2, -4, .9, 0, 10.5, 'L_sillar', sin='f')
    for i in range(3):
        u0 = -5.2 + 10.4 / 3 * i
        P.vano(u0, u0 + 10.4 / 3, 0, 5.6, .9, u0 + 10.4 / 6, 2.2, 0, 3., 'L_sillar', 'tablas' if i == 1 else 'vidrio_luz', .6, 'medio')
        P.vano(u0, u0 + 10.4 / 3, 5.6, 10.5, .9, u0 + 10.4 / 6, 1.5, 6.5, 8.6, 'cantera4', 'vidrio', .35, 'medio')
    P.caja(-5.5, 5.5, .9, 1.3, 5.3, 5.8, 'cantera_c')
    ec.balcon(P, -4.6, 4.6, 6.2, .9, 1.1)
    P.caja(-5.6, 5.6, -4, 1.4, 10.5, 11., 'cantera_c')
    ec.silueta(P, [(-5.4, 11.), (5.4, 11.), (0, 14.2)], -7., 1.1, 'L_sillar', 'L_cobre')
    P.cara([(.95 * math.cos(t), -1.16, 12.2 + .95 * math.sin(t)) for t in [TAU * i / 24 for i in range(24)]], 'L_caratula')
    P.cara([(.05, -1.2, 12.2), (.1, -1.2, 12.2), (-.3, -1.2, 11.5)], 'L_negro')
    # Torrecilla del vigía
    P.torno(0, -d * .5, [(2.1, 14.8), (2.1, 17.6), (2.4, 17.7), (2.4, 18.)], 'cantera_c', 8, giro=TAU / 16)
    for k in range(8):
        t = TAU * k / 8
        x, o, tx, to = 1.98 * math.cos(t), -d * .5 + 1.98 * math.sin(t), -math.sin(t) * .45, math.cos(t) * .45
        P.cara([(x - tx, -(o - to), 15.9), (x + tx, -(o + to), 15.9), (x + tx, -(o + to), 17.4), (x - tx, -(o - to), 17.4)], 'vidrio_luz')
    P.torno(0, -d * .5, [(2.5, 18.), (1.9, 19.2), (.6, 20.2), (.1, 22.6), (.04, 24.6)], 'L_cobre', 8, giro=TAU / 16)
    P.cara([(0, d * .5, 23.6), (1.5, d * .5, 23.9), (1.5, d * .5, 24.4), (0, d * .5, 24.5)], 'T1')
    return P


def cubierto():
    """Puente de los Sombrereros: dos arcos de piedra con tienditas de madera encima y un pasillo por en medio.
    u va a lo largo del puente; el agua queda a -1"""
    r = random.Random(21)
    ds.activa('a')
    P = dm.Pieza()
    L, an = 20., 8.4       # largo con sus rampas, ancho
    claro, n = 13.4, 20
    lomo = lambda x: 1.15 * max(0, 1 - (abs(x) / (L / 2)) ** 2.4)

    def arco(x):
        q = abs(abs(x) - claro / 4) / (claro / 4 - .55)
        return -3.4 if q >= 1 or abs(x) > claro / 2 else -1.4 + 1.9 * math.sqrt(1 - q * q)
    X = [-L / 2 + L * k / n for k in range(n + 1)]
    X = sorted(set(X + [s * q for s in (-1, 1) for q in (.55, 1., claro / 2 - .55, claro / 2 - 1., claro / 2)]))
    for a, b in zip(X, X[1:]):
        P.cara([(a, -an / 2, lomo(a) + .06), (b, -an / 2, lomo(b) + .06), (b, an / 2, lomo(b) + .06), (a, an / 2, lomo(a) + .06)], 'banqueta')
        for s in (-1, 1):
            y = s * an / 2
            P.cara([(a, y, arco(a)), (b, y, arco(b)), (b, y, lomo(b) + .06), (a, y, lomo(a) + .06)], 'L_piedra')
        if abs(a) <= claro / 2 and abs(b) <= claro / 2:
            P.cara([(a, -an / 2, arco(a)), (b, -an / 2, arco(b)), (b, an / 2, arco(b)), (a, an / 2, arco(a))], 'L_piedra')
    for s in (-1, 1):
        # Tajamar en la pila de en medio
        P.tronco((-.6, .6, *sorted((s * an / 2, s * (an / 2 + .9)))), -3.4, (-.5, .5, *sorted((s * an / 2, s * (an / 2 + .5)))), -.1, 'L_sillar')
        # Cuatro tiendas por lado, voladas sobre el agua
        colores = ['k_mostaza', 'k_coral', 'k_agua', 'k_crema'] if s > 0 else ['k_tab_azul', 'k_rosa', 'k_tab_verde', 'k_mostaza']
        m = 3.35
        for k in range(4):
            u0 = -2 * m + m * k
            u1, z = u0 + m, 1.2
            h = z + 2.7 + .25 * ((k * 3 + (s > 0)) % 3)
            y0, y1 = s * 1.75, s * (an / 2 + .75)
            P.caja(u0 + .02, u1 - .02, *sorted((-y0, -y1)), z - .15, h, colores[k])
            for q in (u0 + .3, u1 - .3):
                P.tronco((q - .1, q + .1, *sorted((-s * an / 2, -s * (an / 2 + .1)))), z - .95, (q - .1, q + .1, *sorted((-s * an / 2, -s * (an / 2 + .7)))), z - .15, 'madera')
            # Hacia el agua: ventanas y macetas
            for q in (u0 + m * .3, u0 + m * .7):
                a, b = sorted((-y1, -y1 - s * .06))
                P.caja(q - .5, q + .5, a, b, z + .85, z + 2.2, 'blanco')
                a, b = sorted((-y1 - s * .05, -y1 - s * .09))
                P.caja(q - .4, q + .4, a, b, z + .95, z + 2.1, ec.vidrio(r, .55))
            if k % 2 == (s > 0):
                a, b = sorted((-y1 - s * .06, -y1 - s * .32))
                P.caja(u0 + .5, u1 - .5, a, b, z + .5, z + .75, 'barro')
                for q in range(8):
                    ec.bola(P, r, u0 + .7 + (m - 1.4) * q / 7, -y1 - s * .19, z + .82, .19, r.choice(['flor_r', 'flor_a', 'verde']), 4)
            # Hacia el pasillo: aparador, puerta y letrero
            a, b = sorted((-y0, -y0 + s * .07))
            P.caja(u0 + .25, u0 + 1.15, a, b, z, z + 2.15, r.choice(['k_post_v', 'k_post_r', 'k_post_a']))
            P.caja(u0 + 1.4, u1 - .25, a, b, z + .65, z + 2.1, 'vidrio_luz')
            a, b = sorted((-y0, -y0 + s * .2))
            P.caja(u0 + .2, u1 - .2, a, b, z + 2.2, z + 2.55, r.choice(['L_verde', 'L_rojo', 'L_azul', 'L_negro']))
            # Techito hacia el agua
            P.cara([(u0 - .05, y0 * .96, h + .75), (u1 + .05, y0 * .96, h + .75), (u1 + .05, y1 + s * .35, h - .25), (u0 - .05, y1 + s * .35, h - .25)], 'k_teja_r' if k % 2 else 'teja1')
            for q in (u0 + .02, u1 - .02):
                P.cara([(q, y0, h - .3), (q, y0, h + .73), (q, y1, h - .14), (q, y1, h - .3)], colores[k])
            P.cara([(u0, y0, h - .1), (u1, y0, h - .1), (u1, y0, h + .74), (u0, y0, h + .74)], colores[k])
    # Techo del pasillo con linternilla
    for k in range(8):
        x = -6.5 + 13. * k / 7
        for s in (-1, 1):
            ec.viga(P, (x, 0), (x, 0.01), 0, .01, .01, 'madera')
            P.cara([(x - .07, s * 1.85, 4.45), (x + .07, s * 1.85, 4.45), (x + .07, 0, 5.55), (x - .07, 0, 5.55)], 'madera')
        P.caja(x - .07, x + .07, -1.8, 1.8, 4.35, 4.5, 'madera')
    for s in (-1, 1):
        P.cara([(-6.9, s * 2.15, 4.4), (6.9, s * 2.15, 4.4), (6.9, 0, 5.65), (-6.9, 0, 5.65)], 'k_pizarra')
    P.torno(0, 0, [(1., 5.2), (1., 6.6), (1.25, 6.65)], 'blanco', 8, giro=TAU / 16)
    P.torno(0, 0, [(1.35, 6.65), (.9, 7.5), (.1, 8.2), (.04, 9.4)], 'L_cobre', 8, giro=TAU / 16)
    # Arcos de entrada
    for s in (-1, 1):
        x = s * 6.9
        P.caja(x - .2, x + .2, -2.2, -1.5, .6, 4.5, 'L_cantera')
        P.caja(x - .2, x + .2, 1.5, 2.2, .6, 4.5, 'L_cantera')
        P.cara([(x + s * .22, -2.4, 3.6), (x + s * .22, 2.4, 3.6), (x + s * .22, 2.4, 4.45), (x + s * .22, 0, 6.), (x + s * .22, -2.4, 4.45)], 'L_cantera')
        P.cara([(x - s * .1, -2.4, 3.6), (x - s * .1, 2.4, 3.6), (x - s * .1, 2.4, 4.45), (x - s * .1, 0, 6.), (x - s * .1, -2.4, 4.45)], 'L_cantera')
        P.cara([(x + s * .25, -.7, 4.5), (x + s * .25, .7, 4.5), (x + s * .25, .7, 4.75), (x + s * .25, 0, 5.2), (x + s * .25, -.7, 4.75)], 'L_oro')
    return P


def molino():
    """Molino de la Noria: casa de piedra y madera junto a la caída. La rueda va aparte (gira)"""
    r = random.Random(31)
    ds.activa('m')
    P = dm.Pieza()
    w, d = 11., 10.
    P.caja(-w / 2, w / 2, -d, 0, -3, 4.2, 'L_piedra')
    for u in (-3.6, 3.4):
        P.caja(u - .6, u + .6, 0, .06, 1.2, 2.7, 'madera'), P.caja(u - .45, u + .45, .06, .09, 1.35, 2.55, 'vidrio_luz')
    P.caja(-.9, .9, 0, .1, 0, 2.6, 'madera'), P.caja(-.72, .72, .1, .14, 0, 2.4, 'tablas')
    P.caja(-w / 2 - .4, w / 2 + .4, -d - .4, .5, 4.2, 4.5, 'madera')
    P.caja(-w / 2 - .3, w / 2 + .3, -d - .3, .4, 4.5, 7.4, 'k_tab_miel')
    for u in (-3.8, -1.3, 1.3, 3.8):
        P.caja(u - .55, u + .55, .4, .47, 5.2, 6.7, 'blanco'), P.caja(u - .42, u + .42, .47, .5, 5.32, 6.58, ec.vidrio(r, .3))
    for u in (-w / 2 - .2, 0, w / 2 + .2):
        P.caja(u - .12, u + .12, .4, .5, 4.5, 7.4, 'madera')
    Q = dm.Pieza()
    ec.dos_aguas_lado(P, w + .6, d + .3, 7.4, 4.6, .4, .7, 'k_paja', 'k_tab_miel')
    P.caja(-.9, .9, -1.2, 1.4, 8.6, 10.6, 'k_tab_miel')
    ec.silueta(P, [(-1.2, 10.5), (1.2, 10.5), (0, 11.7)], -2.4, 1.7, 'k_paja')
    P.caja(-.55, .55, 1.4, 1.46, 8.7, 10.2, 'tablas')
    P.caja(-.1, .1, 1.2, 2.5, 10.4, 10.6, 'madera')
    ec.chimenea(P, -3.2, 6.5, 8., 13., 'L_piedra')
    # Costales y ruedas de moler en la entrada
    P.torno(2., .3, [(.75, 0), (.75, .22), (.12, .22)], 'L_sillar', 14)
    for k in range(5):
        ec.bola(P, r, -2.2 - .5 * (k % 3), .55 + .1 * (k % 2), .3 + .42 * (k // 3), .36, 'k_lona', 6)
    return P


def rueda(R=2.9, ancho=1.3):
    """Rueda de cangilones; gira sobre el eje u"""
    P = dm.Pieza()
    n = 12
    for s in (-1, 1):
        x = s * ancho / 2
        for k in range(n):
            a, b = TAU * k / n, TAU * (k + 1) / n
            for r0, r1 in ((R - .28, R), (R * .52, R * .6)):
                P.cara([(x, r0 * math.cos(a), r0 * math.sin(a)), (x, r1 * math.cos(a), r1 * math.sin(a)), (x, r1 * math.cos(b), r1 * math.sin(b)), (x, r0 * math.cos(b), r0 * math.sin(b))], 'madera')
        for k in range(n // 2):
            a = TAU * k / n
            c, q = math.cos(a), math.sin(a)
            P.cara([(x, -R * c - .09 * q, -R * q + .09 * c), (x, R * c - .09 * q, R * q + .09 * c), (x, R * c + .09 * q, R * q - .09 * c), (x, -R * c + .09 * q, -R * q - .09 * c)], 'k_duela_v')
    for k in range(n * 2):
        a = TAU * k / (n * 2)
        c, q = math.cos(a), math.sin(a)
        e = .16
        P.cara([(-ancho / 2, (R - .75) * c, (R - .75) * q), (ancho / 2, (R - .75) * c, (R - .75) * q), (ancho / 2, R * math.cos(a + e), R * math.sin(a + e)), (-ancho / 2, R * math.cos(a + e), R * math.sin(a + e))], 'k_duela')
    P.tubo([(-ancho / 2 - 1.3, 0, 0), (ancho / 2 + 1.3, 0, 0)], [.16, .16], 'fierro', 8)
    return P


def molino_viento():
    """Molino de viento con su balcón; las aspas van aparte (giran)"""
    r = random.Random(33)
    ds.activa('a')
    P = dm.Pieza()
    P.torno(0, 0, [(4.6, -2), (4.4, 0), (4., 6.), (4.1, 6.2)], 'k_lad_miel', 8, giro=TAU / 16)
    P.torno(0, 0, [(3.9, 6.2), (2.5, 16.), (2.75, 16.2), (2.75, 16.5)], 'k_tab_verde', 8, giro=TAU / 16)
    P.torno(0, 0, [(4., 5.7), (5.7, 6.1), (5.7, 6.3), (3.8, 6.3)], 'madera', 8, giro=TAU / 16)
    for k in range(24):
        a = TAU * k / 24 + TAU / 16
        x, o = 5.5 * math.cos(a), 5.5 * math.sin(a)
        P.caja(x - .05, x + .05, o - .05, o + .05, 6.3, 7.3, 'blanco')
    P.torno(0, 0, [(5.5, 7.2), (5.62, 7.25), (5.5, 7.32)], 'blanco', 8, giro=TAU / 16, liso=False)
    P.torno(0, 0, [(2.9, 16.5), (2.8, 17.6), (2.2, 18.8), (1.1, 19.7), (0, 20.)], 'k_paja', 12)
    P.vano(-1.6, 1.6, 0, 4., 4.22, 0, 1.5, 0, 2.1, 'k_lad_miel', 'k_post_r', .3, 'medio')
    for z, R in ((3.6, 4.05), (8.6, 3.5), (12.2, 2.98)):
        for k in range(8):
            if z < 4 and k == 1:
                continue
            t = TAU * k / 8 + TAU / 8
            c = math.cos(TAU / 16)
            x, o, tx, to = R * c * math.cos(t), R * c * math.sin(t), -math.sin(t), math.cos(t)
            if k % 2 == (z < 10):
                for g, e, m in ((.62, .08, 'blanco'), (.46, .12, 'vidrio_luz' if k == 2 else 'vidrio')):
                    P.cara([(x + tx * s * g + math.cos(t) * e, -(o + to * s * g + math.sin(t) * e), q) for s, q in ((-1, z - g), (1, z - g), (1, z + g * 1.6), (-1, z + g * 1.6))], m)
    P.tubo([(0, 0, 17.4), (0, -4., 17.7)], [.28, .24], 'madera', 8)
    # Cola para orientarlo
    for s in (-1, 1):
        P.tubo([(s * 1.6, 2., 17.6), (s * .3, 6.6, 8.2)], [.11, .1], 'blanco', 5)
    return P


def aspas():
    P = dm.Pieza()
    L = 9.2
    for k in range(4):
        a = TAU * k / 4 + .35
        c, s = math.cos(a), math.sin(a)
        g = lambda x, y, o=0.: (x * c - y * s, -o, x * s + y * c)
        P.cara([g(0, -.12, .06), g(L, -.07, .06), g(L, .07, .06), g(0, .12, .06)], 'blanco')
        for i in range(9):
            x = 1.7 + (L - 1.8) * i / 8
            P.cara([g(x - .03, -.25), g(x + .03, -.25), g(x + .03, 1.7), g(x - .03, 1.7)], 'madera')
        for y in (-.22, .75, 1.66):
            P.cara([g(1.6, y - .035, .02), g(L, y - .035, .02), g(L, y + .035, .02), g(1.6, y + .035, .02)], 'madera')
        P.cara([g(1.7, -.2, -.05), g(L - .1, -.2, -.05), g(L - .1, 1.66, -.05), g(1.7, 1.66, -.05)], 'k_lona' if k % 2 else 'T1')
    P.torno(0, 0, [(0, -.35), (.4, -.3), (.4, .3), (0, .35)], 'fierro', 8)
    return P


def barquera():
    """La Barquera: columna con farol en medio de la dársena"""
    P = dm.Pieza()
    P.torno(0, 0, [(3.4, -3.5), (3.2, .5), (3.4, .6), (3.4, .85), (2.2, .85)], 'L_piedra', 8, giro=TAU / 16)
    P.torno(0, 0, [(2.2, .85), (2.1, 1.3), (1.5, 1.35), (1.4, 2.2), (1.05, 2.3)], 'L_sillar', 8, giro=TAU / 16)
    P.torno(0, 0, [(.8, 2.3), (.72, 2.7), (.6, 9.2), (.95, 9.7), (.95, 10.)], 'L_cantera', 14)
    # Figura con su remo y un farol en alto
    P.torno(0, 0, [(.62, 10.), (.5, 10.8), (.34, 11.5), (.42, 12.1), (.3, 12.5), (.1, 12.6)], 'L_cobre', 10)
    P.torno(0, 0, [(0, 12.5), (.2, 12.65), (.22, 12.85), (.12, 13.05), (0, 13.1)], 'L_cobre', 8)
    P.tubo([(.38, 0, 12.2), (.75, -.25, 12.9), (.8, -.3, 13.7)], [.1, .08, .07], 'L_cobre', 6)
    P.caja(.62, .98, .12, .48, 13.7, 14.2, 'vidrio_luz')
    P.torno(.8, .3, [(.3, 14.2), (.05, 14.5), (0, 14.6)], 'L_cobre', 6)
    P.tubo([(-.55, -.3, 10.), (-.75, -.2, 14.6)], [.05, .05], 'L_cobrizo', 5)
    P.cara([(-.95, .18, 14.2), (-.6, .18, 14.2), (-.62, .18, 15.4), (-.92, .18, 15.4)], 'L_cobrizo')
    for k in range(8):
        a = TAU * k / 8
        P.torno(2.8 * math.cos(a), 2.8 * math.sin(a), [(.12, .85), (.12, 1.4), (.17, 1.45), (0, 1.55)], 'L_negro', 6)
    return P


def grua():
    """Grúa vieja de rueda, techada, para sacar barriles de las barcazas"""
    ds.activa('a')
    P = dm.Pieza()
    P.torno(0, 0, [(2.7, -2), (2.6, 0), (2.4, 3.2), (2.55, 3.3)], 'L_piedra', 8, giro=TAU / 16)
    P.caja(-2.3, 2.3, -3., 2.2, 3.3, 7., 'k_tab_negra')
    for s in (-1, 1):
        P.cara([(s * .0 - 2.7, 2.6 * -s + .4, 6.7), (2.7, 2.6 * -s + .4, 6.7), (2.7, .4, 9.6), (-2.7, .4, 9.6)], 'k_pizarra')
        P.cara([(s * 2.3, -2.2, 6.9), (s * 2.3, 3., 6.9), (s * 2.3, .4, 9.5)], 'k_tab_negra')
        a, b = sorted((s * 2.3, s * 2.5))
        P.torno(0, 0, [(0, 0), (0, .01)], 'fierro', 4)
        P.cara([(s * 2.36, .3 + 1.5 * math.cos(t), 5.1 + 1.5 * math.sin(t)) for t in [TAU * i / 16 for i in range(16)]], 'madera')
        P.cara([(s * 2.4, .3 + 1.2 * math.cos(t), 5.1 + 1.2 * math.sin(t)) for t in [TAU * i / 16 for i in range(16)]], 'sombra')
    P.tubo([(0, -1.6, 5.4), (0, -5., 9.4), (0, -7.2, 11.2)], [.3, .26, .2], 'madera', 6)
    P.tubo([(0, 1., 8.8), (0, -6.8, 11.)], [.09, .09], 'fierro', 5)
    P.tubo([(0, -7.1, 11.), (0, -7.1, 3.4)], [.035, .035], 'fierro', 4)
    P.torno(0, 7.1, [(.0, 3.4), (.36, 3.3), (.45, 2.7), (.36, 2.1), (0, 2.05)], 'k_duela', 10)
    P.caja(-.6, .6, 2.45, 2.6, 0, 2.1, 'k_post_r')
    return P


def suspiros():
    """Pasadizo techado de casa a casa sobre el Canal del Duende. u cruza el agua; ancho libre de 9 m"""
    r = random.Random(3)
    ds.activa('a')
    P = dm.Pieza()
    L, z = 9.6, 4.2
    n = 12
    f = lambda x: z + .1 - 1.5 * (abs(x) / (L / 2)) ** 2
    X = [-L / 2 + L * k / n for k in range(n + 1)]
    for s in (-1, 1):
        y = s * 1.25
        for a, b in zip(X, X[1:]):
            P.cara([(a, y, f(a)), (b, y, f(b)), (b, y, z + 3.1), (a, y, z + 3.1)], 'L_cantera')
            P.cara([(a, y + s * .08, f(a) - .0), (b, y + s * .08, f(b)), (b, y + s * .08, f(b) + .3), (a, y + s * .08, f(a) + .3)], 'L_sillar')
        for u in (-2.6, 0, 2.6):
            a, b = sorted((-y, -y - s * .07))
            P.caja(u - .62, u + .62, a, b, z + .95, z + 2.5, 'L_sillar')
            a, b = sorted((-y - s * .06, -y - s * .1))
            P.caja(u - .48, u + .48, a, b, z + 1.08, z + 2.36, 'vidrio_luz')
            for q in (-.24, 0, .24):
                P.caja(u + q - .02, u + q + .02, a, b + .02, z + 1.08, z + 2.36, 'fierro')
        P.cara([(-L / 2, s * 1.6, z + 3.), (L / 2, s * 1.6, z + 3.), (L / 2, 0, z + 4.4), (-L / 2, 0, z + 4.4)], 'k_teja_r')
    for a, b in zip(X, X[1:]):
        P.cara([(a, -1.25, f(a)), (b, -1.25, f(b)), (b, 1.25, f(b)), (a, 1.25, f(a))], 'L_cantera')
    return P


def astillero():
    """Cobertizo abierto con un barco a medio hacer"""
    ds.activa('m')
    P = dm.Pieza()
    w, d = 9., 17.
    for u in (-w / 2, w / 2):
        for k in range(5):
            o = -.4 - (d - .8) * k / 4
            P.caja(u - .16, u + .16, o - .16, o + .16, 0, 5.2, 'madera')
            s = -1 if u > 0 else 1
            ec.viga(P, (u, 4.), (u + s * 1.5, 5.3), o, .16, .12, 'madera')
    for k in range(5):
        o = -.4 - (d - .8) * k / 4
        P.caja(-w / 2, w / 2, o - .12, o + .12, 5., 5.3, 'madera')
    ec.dos_aguas_frente(P, w, d, 5.2, 3.6, 0, .6, 'k_teja_r', None)
    P.caja(-w / 2, w / 2, -d, -d + .2, 0, 5.2, 'k_tab_miel')
    # Quilla, cuadernas y las primeras tablas
    q = lambda t: (1 - abs(2 * t - 1) ** 2.6)
    P.caja(-.14, .14, -14.8, -1.6, .75, 1.05, 'k_duela')
    for k in range(13):
        t = (k + .7) / 13.4
        o, b = -1.8 - 12.8 * t, 1.75 * q(t) + .12
        pts = [(s * b * math.sin(a), -o, 1. + 2.3 * (1 - math.cos(a))) for s, a in [(-1, 1.45), (-1, 1.), (-1, .5), (0, 0), (1, .5), (1, 1.), (1, 1.45)]]
        P.tubo(pts, [.09] * 7, 'k_duela', 4)
    for z0, a in ((1.15, .55), (1.45, .78), (1.85, 1.)):
        for s in (-1, 1):
            for k in range(8):
                t0, t1 = .06 + .88 * k / 8, .06 + .88 * (k + 1) / 8
                f = lambda t, e: (s * ((1.75 * q(t) + .16) * math.sin(a + e)), 1.8 + 12.8 * t, 1. + 2.3 * (1 - math.cos(a + e)))
                P.cara([f(t0, 0), f(t1, 0), f(t1, .2), f(t0, .2)], 'k_duela_v')
    for k in range(3):
        o = -3. - 5. * k
        for s in (-1, 1):
            P.caja(s * 1.9 - .12, s * 1.9 + .12, o - .12, o + .12, 0, 2., 'madera')
    r = random.Random(2)
    for k in range(7):
        P.caja(-4.1 + .32 * (k % 3), -3.85 + .32 * (k % 3), -13., -7.5 + r.uniform(-.6, .6), .02 + .2 * (k // 3), .2 + .2 * (k // 3), 'k_duela')
    return P


def kiosco():
    ds.activa('a')
    P = dm.Pieza()
    P.torno(0, 0, [(3.4, 0), (3.4, .7), (3.5, .75), (0, .75)], 'L_piedra', 8, giro=TAU / 16)
    for k in range(3):
        P.caja(-.9, .9, 3. + .3 * k, 3.45 + .3 * k, 0, .56 - .19 * k, 'L_sillar')
    for k in range(8):
        a = TAU * k / 8 + TAU / 16
        x, o = 3. * math.cos(a), 3. * math.sin(a)
        P.torno(x, o, [(.12, .75), (.07, 1.1), (.07, 3.5), (.16, 3.7)], 'L_verde', 8)
        b = a + TAU / 8
        if k != 1:
            x2, o2 = 3. * math.cos(b), 3. * math.sin(b)
            for z in (1.05, 1.6):
                P.tubo([(x, -o, z), (x2, -o2, z)], [.035, .035], 'L_verde', 4)
    P.torno(0, 0, [(3.6, 3.6), (3.6, 3.85), (2.2, 4.7), (1.1, 5.2), (.7, 5.8), (.75, 6.), (.1, 6.8), (.04, 7.6)], 'L_cobre', 8, giro=TAU / 16)
    return P


# ---------------------------------------------------------------- puentes
def puente_piedra(claro, ancho, alto, muro='L_piedra', farol=True):
    r = random.Random(5)
    P = ds.puente(r, claro, ancho, alto)
    P.m = [muro if m == 'L_piedra' else m for m in P.m]
    if farol:
        for s in (-1, 1):
            for x in (-claro / 2 + .4, claro / 2 - .4):
                z = alto * max(0, 1 - (x / (claro * .5 + 3)) ** 2) ** 1.1 + 1.
                o = s * (ancho / 2 - .16)
                P.torno(x, o, [(.1, z), (.05, z + .3), (.04, z + 1.7)], 'fierro', 6)
                P.caja(x - .15, x + .15, o - .15, o + .15, z + 1.7, z + 2.1, 'vidrio_luz')
                P.torno(x, o, [(.25, z + 2.1), (.03, z + 2.4)], 'fierro', 6)
    return P


def puente_madera(claro, ancho, alto, color='madera'):
    ds.activa('a')
    P = dm.Pieza()
    L = claro + 3.2
    n = 16
    f = lambda x: alto * max(0, 1 - (2 * x / L) ** 2) + .08
    X = [-L / 2 + L * k / n for k in range(n + 1)]
    for a, b in zip(X, X[1:]):
        P.cara([(a, -ancho / 2, f(a)), (b, -ancho / 2, f(b)), (b, ancho / 2, f(b)), (a, ancho / 2, f(a))], 'k_duela', uv=[(0, a), (0, b), (ancho, b), (ancho, a)])
        for s in (-1, 1):
            y = s * ancho / 2
            for d0, d1 in ((-.35, .02), (.95, 1.07), (.5, .56)):
                P.cara([(a, y, f(a) + d0), (b, y, f(b) + d0), (b, y, f(b) + d1), (a, y, f(a) + d1)], color)
                P.cara([(a, y - s * .09, f(a) + d1), (b, y - s * .09, f(b) + d1), (b, y, f(b) + d1), (a, y, f(a) + d1)], color)
    for k in range(0, n + 1, 2):
        x = X[k]
        for s in (-1, 1):
            o = s * (ancho / 2 - .05)
            P.caja(x - .06, x + .06, o - .06, o + .06, f(x) - .2, f(x) + 1.15, color)
    for x in (-claro * .22, claro * .22):
        for s in (-1, 1):
            o = s * (ancho / 2 - .2)
            P.torno(x, o, [(.14, -4.2), (.12, f(x) - .3)], 'k_duela_v', 7)
        P.caja(x - .1, x + .1, -ancho / 2, ancho / 2, f(x) - .5, f(x) - .25, 'k_duela_v')
    return P


def levadizo(claro, ancho):
    """Puente levadizo blanco con sus balancines"""
    ds.activa('a')
    P = dm.Pieza()
    L = claro + 2.6
    P.caja(-L / 2, L / 2, -ancho / 2, ancho / 2, .0, .2, 'k_duela')
    for s in (-1, 1):
        o = s * ancho / 2
        a, b = sorted((o, o - s * .12))
        P.caja(-L / 2, L / 2, a, b, 1.05, 1.17, 'blanco')
        for k in range(9):
            x = -L / 2 + L * k / 8
            P.caja(x - .05, x + .05, a, b, .2, 1.05, 'blanco')
        for k in range(8):
            x0, x1 = -L / 2 + L * k / 8, -L / 2 + L * (k + 1) / 8
            P.cara([(x0, -o, .25), (x0 + .12, -o, .25), (x1, -o, 1.02), (x1 - .12, -o, 1.02)], 'blanco')
    for x in (-claro * .27,):
        for s in (-1, 1):
            o = s * (ancho / 2 + .22)
            P.caja(x - .16, x + .16, o - .16, o + .16, -4, 5.6, 'blanco')
            P.caja(x - 3.6, x + 5.2, o - .13, o + .13, 5.6, 5.9, 'blanco')
            P.tubo([(x + 5., -o, 5.6), (x + 5., -o, .3)], [.03, .03], 'fierro', 4)
            P.caja(x - 4.2, x - 3., o - .3, o + .3, 5.3, 6.1, 'k_post_r')
        P.caja(x - .14, x + .14, -ancho / 2 - .2, ancho / 2 + .2, 5.3, 5.62, 'blanco')
    P.caja(claro * .2 - .3, claro * .2 + .3, -ancho / 2, ancho / 2, -4., 0, 'k_duela_v')
    return P


# ---------------------------------------------------------------- bajadas al agua. El malecón queda en o = 0 y el agua hacia +o
def bajada(ancho, largo, descanso, hondo, escalones, mat='L_piedra'):
    P = dm.Pieza()
    x0, x1 = -largo / 2, largo / 2
    n = round(hondo / .2) if escalones and kit.NIVEL == 0 else 1
    P.caja(x1, x1 + descanso, 0, ancho, -hondo - .8, .0, mat, tapa='banqueta')
    if n == 1:
        P.cara([(x0, 0, -hondo), (x1, 0, 0), (x1, -ancho, 0), (x0, -ancho, -hondo)], 'banqueta')
        P.cara([(x0, -ancho, -hondo), (x1, -ancho, 0), (x1, -ancho, -hondo - .8), (x0, -ancho, -hondo - .8)], mat)
    else:
        for k in range(n):
            P.caja(x0 + largo * k / n, x0 + largo * (k + 1) / n, 0, ancho, -hondo - .8, -hondo + hondo * (k + 1) / n, mat, tapa='L_sillar')
    # Pretil bajo del lado del agua
    if escalones:
        P.tubo([(x0 + largo * .3, -ancho + .1, -hondo * .7 + .95), (x1, -ancho + .1, .95), (x1 + descanso, -ancho + .1, .95)], [.04] * 3, 'fierro', 5)
        for x, z in ((x0 + largo * .3, -hondo * .7), (x0 + largo * .65, -hondo * .35), (x1, 0), (x1 + descanso - .1, 0)):
            P.caja(x - .035, x + .035, ancho - .14, ancho - .07, z, z + .95, 'fierro')
    else:
        P.caja(x1, x1 + descanso, ancho - .3, ancho, 0, .35, 'L_sillar')
    return P


def embarcadero(L, ancho, semilla):
    """Muelle de tablas pegado al malecón, a medio metro del agua: z = 0 es el nivel de la calle"""
    r = random.Random(semilla)
    P = dm.Pieza()
    z = -.55
    n = max(4, round(L / .5))
    for k in range(n):
        u = -L / 2 + L * k / n
        P.caja(u + .02, u + L / n - .02, .05, ancho + r.uniform(-.05, .08), z - .08, z + r.uniform(-.01, .02), r.choice(['k_duela', 'k_duela_v']))
    for u in (-L / 2 + .2, 0, L / 2 - .2):
        P.torno(u, ancho - .1, [(.13, -4), (.12, z + r.uniform(.5, .95)), (0, z + 1.)], 'k_duela_v', 7)
    P.caja(-.6, .6, .0, .5, z - .1, z + .28, 'k_duela_v')
    return P


# ---------------------------------------------------------------- botes. z = 0 es el agua
def casco(P, L, B, H, mat, orilla='k_duela', fondo=.35, punta=2.2, popa=.6, adentro=.35, proa=.35):
    """Casco abierto a lo largo de u, con la proa hacia +u"""
    n = 12 if kit.NIVEL == 0 else 7
    med, bor = [], []
    for i in range(n + 1):
        t = 2 * i / n - 1
        b = B / 2 * (1 - max(0, t) ** punta) if t > 0 else B / 2 * (1 - (1 - popa) * (-t) ** 2.4)
        b = max(b, .05)
        z = H + proa * max(0, t) ** 2.2 + proa * .5 * max(0, -t) ** 2.2
        med.append((t * L / 2, b, z))
    for a, c in zip(med, med[1:]):
        for s in (-1, 1):
            P.cara([(a[0] * .94, s * a[1] * .72, -fondo), (c[0] * .94, s * c[1] * .72, -fondo), (c[0], s * c[1], c[2]), (a[0], s * a[1], a[2])], mat)
            P.cara([(a[0], s * a[1], a[2]), (c[0], s * c[1], c[2]), (c[0] * .98, s * c[1] * .88, c[2]), (a[0] * .98, s * a[1] * .88, a[2])], orilla)
            P.cara([(a[0] * .97, s * a[1] * .86, a[2]), (c[0] * .97, s * c[1] * .86, c[2]), (c[0] * .95, s * c[1] * .78, adentro), (a[0] * .95, s * a[1] * .78, adentro)], 'k_duela_v')
        P.cara([(a[0] * .95, -a[1] * .8, adentro), (c[0] * .95, -c[1] * .8, adentro), (c[0] * .95, c[1] * .8, adentro), (a[0] * .95, a[1] * .8, adentro)], 'k_duela')
    a = med[0]
    P.cara([(a[0] * .94, -a[1] * .72, -fondo), (a[0] * .94, a[1] * .72, -fondo), (a[0], a[1], a[2]), (a[0], -a[1], a[2])], mat)
    return med


def bote(semilla, mat, carga=None):
    r = random.Random(semilla)
    P = dm.Pieza()
    L = r.uniform(4.6, 5.8)
    casco(P, L, r.uniform(1.6, 1.9), .55, mat, r.choice(['k_duela', 'blanco', 'k_duela_v']), adentro=.15)
    for x in (-L * .27, L * .02, L * .25):
        P.caja(x - .14, x + .14, -.66, .66, .38, .44, 'k_duela')
    for s in (-1, 1):
        P.tubo([(-L * .3, s * .3, .5), (L * .22, s * .42, .56)], [.035, .035], 'k_duela', 5)
    if carga == 'red':
        for _ in range(8):
            ec.bola(P, r, -L * .3 + r.uniform(-.4, .4), r.uniform(-.4, .4), .4, .3, 'k_lona' if r.random() < .3 else 'otono', 5)
    elif carga == 'flores':
        for _ in range(16):
            ec.bola(P, r, r.uniform(-L * .36, L * .3), r.uniform(-.5, .5), .55, r.uniform(.2, .32), r.choice(['flor_r', 'flor_a', 'flor_m', 'verde']), 5)
    elif carga == 'cajas':
        for k in range(5):
            x = -L * .2 + .6 * (k % 3)
            P.caja(x - .26, x + .26, -.3 + .1 * k, .25 + .1 * k, .3 + .45 * (k // 3), .74 + .45 * (k // 3), 'k_duela')
    return P


def velero(semilla, mat, vela):
    r = random.Random(semilla)
    P = dm.Pieza()
    casco(P, 7.6, 2.3, .8, mat, 'blanco', adentro=.3)
    P.caja(-.2, 1.9, -.7, .7, .3, 1.35, 'blanco')
    P.caja(-.3, 2., -.8, .8, 1.35, 1.43, 'k_duela')
    P.tubo([(1., 0, .3), (1., 0, 8.4)], [.09, .05], 'k_duela', 6)
    P.tubo([(1., 0, 1.9), (-2.9, 0, 1.75)], [.06, .05], 'k_duela', 5)
    # Vela recogida sobre la botavara
    P.tubo([(.9, 0, 2.05), (0, 0, 2.12), (-1.4, 0, 2.02), (-2.8, 0, 1.87)], [.1, .2, .17, .07], vela, 6)
    for a, b in (((1., 0, 8.2), (3.7, 0, 1.1)), ((1., 0, 8.2), (-3.6, 0, .95))):
        P.tubo([a, b], [.02, .02], 'fierro', 3)
    return P


def barcaza(semilla, mat, carga):
    r = random.Random(semilla)
    P = dm.Pieza()
    casco(P, 13.5, 3.5, .85, mat, 'k_duela_v', punta=5, popa=.9, adentro=.35, proa=.25)
    P.caja(-6., -3.6, -1.2, 1.2, .35, 2.3, 'k_tab_verde' if semilla % 2 else 'k_tab_roja')
    P.caja(-6.2, -3.4, -1.4, 1.4, 2.3, 2.42, 'casco_b')
    for s in (-1, 1):
        a, b = sorted((s * 1.2, s * 1.25))
        P.caja(-5.3, -4.3, a, b, 1.2, 1.95, 'vidrio_luz')
    P.torno(-5.6, .7, [(.1, 2.4), (.1, 3.2), (.16, 3.25)], 'fierro', 6)
    if carga == 'barriles':
        for k in range(12):
            x, o, z = -2.4 + .85 * (k % 6), -.55 + 1.1 * (k // 6), .35
            P.torno(x, o, [(.28, z), (.36, z + .4), (.28, z + .85), (0, z + .85)], 'k_duela', 9)
    elif carga == 'cajas':
        for k in range(11):
            x, o, z = -2.6 + 1.15 * (k % 5), -.6 + 1.15 * ((k // 5) % 2), .35 + (.75 if k > 9 else 0)
            q = r.uniform(.36, .5)
            P.caja(x - q, x + q, o - q, o + q, z, z + r.uniform(.6, .95), r.choice(['k_duela', 'k_duela_v', 'k_post_o']))
    elif carga == 'arena':
        P.tronco((-2.9, 4., -1.2, 1.2), .35, (-1.8, 3., -.3, .3), 1.35, 'arena')
    else:
        for k in range(26):
            ec.bola(P, r, r.uniform(-2.8, 4.2), r.uniform(-1., 1.), .75 + r.uniform(0, .3), r.uniform(.3, .46), r.choice(['F2', 'F4', 'F1', 'verde', 'F3']), 5)
    return P


def casa_bote(semilla, mat, cabina, techo, L=14.):
    r = random.Random(semilla)
    ds.activa('a')
    P = dm.Pieza()
    casco(P, L, 3.9, .8, mat, 'blanco', punta=6, popa=.92, adentro=.5, proa=.2)
    a, b = -L * .38, L * .24
    h = 3.
    P.caja(a, b, -1.45, 1.45, .5, h, cabina)
    if techo == 'curvo':
        for k in range(6):
            t0, t1 = math.pi * k / 6, math.pi * (k + 1) / 6
            P.cara([(a - .25, -1.7 * math.cos(t0), h + .75 * math.sin(t0)), (b + .25, -1.7 * math.cos(t0), h + .75 * math.sin(t0)), (b + .25, -1.7 * math.cos(t1), h + .75 * math.sin(t1)), (a - .25, -1.7 * math.cos(t1), h + .75 * math.sin(t1))], 'k_pizarra')
        for x in (a, b):
            P.cara([(x, -1.45 * math.cos(math.pi * k / 6), h + .7 * math.sin(math.pi * k / 6)) for k in range(7)], cabina)
    elif techo == 'terraza':
        P.caja(a - .2, b + .2, -1.6, 1.6, h, h + .12, 'k_duela')
        for x in [a + (b - a) * k / 5 for k in range(6)]:
            for s in (-1, 1):
                P.caja(x - .03, x + .03, s * 1.5 - .03, s * 1.5 + .03, h + .1, h + .95, 'blanco')
        for s in (-1, 1):
            P.caja(a, b, s * 1.5 - .04, s * 1.5 + .04, h + .92, h + 1., 'blanco')
        for k in range(7):
            x, s = a + .6 + (b - a - 1.2) * k / 6, 1 if k % 2 else -1
            P.torno(x, s * 1.05, [(.16, h + .12), (.24, h + .5), (.2, h + .52)], 'barro', 8)
            ec.bola(P, r, x, s * 1.05, h + .8, .34, r.choice(['verde', 'flor_r', 'flor_a', 'flor_m']), 6)
    else:
        for s in (-1, 1):
            P.cara([(a - .3, s * 1.8, h - .1), (b + .3, s * 1.8, h - .1), (b + .3, 0, h + 1.1), (a - .3, 0, h + 1.1)], techo)
        for x in (a, b):
            P.cara([(x, -1.45, h), (x, 1.45, h), (x, 0, h + 1.)], cabina)
    n = 5
    for s in (-1, 1):
        for k in range(n):
            u = a + (b - a) * (k + .5) / n
            o0, o1 = sorted((s * 1.45, s * 1.5))
            P.caja(u - .42, u + .42, o0, o1, 1.35, 2.45, 'blanco')
            o0, o1 = sorted((s * 1.49, s * 1.53))
            P.caja(u - .34, u + .34, o0, o1, 1.43, 2.37, ec.vidrio(r, .4))
    P.caja(b, b + .05, -.4, .4, .5, 2.4, r.choice(['k_post_r', 'k_post_a', 'k_post_o']))
    P.torno(a + .9, .6, [(.12, h), (.12, h + 1.7), (.2, h + 1.75), (0, h + 1.95)], 'fierro', 7)
    for k in range(4):
        x, o = L * .3 + .5 * (k % 2), -.9 + .6 * k
        P.torno(x, o, [(.15, .5), (.22, .85), (.18, .87)], 'barro', 7)
        ec.bola(P, r, x, o, 1.05, .28, r.choice(['verde', 'flor_r', 'flor_m']), 5)
    return P


def trajinera(semilla, mat, lona):
    """Chalupa de paseo con portada de flores"""
    r = random.Random(semilla)
    P = dm.Pieza()
    casco(P, 9., 2.2, .5, mat, 'k_post_o', punta=8, popa=.95, adentro=.2, proa=.3)
    for x in (-3.2, -1.1, 1., 3.1):
        for s in (-1, 1):
            P.caja(x - .05, x + .05, s * .95 - .05, s * .95 + .05, .2, 2.25, mat)
    n = 6
    for k in range(n):
        t0, t1 = math.pi * k / n, math.pi * (k + 1) / n
        P.cara([(-3.5, -1.15 * math.cos(t0), 2.2 + .6 * math.sin(t0)), (3.3, -1.15 * math.cos(t0), 2.2 + .6 * math.sin(t0)), (3.3, -1.15 * math.cos(t1), 2.2 + .6 * math.sin(t1)), (-3.5, -1.15 * math.cos(t1), 2.2 + .6 * math.sin(t1))], lona if k % 2 else 'T2')
    # La portada: arco pintado y lleno de flores
    P.cara([(3.4, -1.3, 2.), (3.4, 1.3, 2.), (3.4, 1.3, 2.5), (3.4, .8, 3.2), (3.4, 0, 3.45), (3.4, -.8, 3.2), (3.4, -1.3, 2.5)], mat)
    for k in range(17):
        t = math.pi * k / 16
        ec.bola(P, r, 3.45, 1.25 * math.cos(t), 2.35 + 1.05 * math.sin(t), .2, r.choice(['flor_r', 'flor_a', 'flor_m', 'flor_a']), 5)
    P.caja(-2.9, 2.6, -.25, .25, .2, .72, 'k_post_o')
    for s in (-1, 1):
        P.caja(-2.9, 2.6, s * .72 - .14, s * .72 + .14, .2, .5, 'k_duela')
    return P


# ---------------------------------------------------------------- verde y muebles
def copa(P, r, x, o, z, R, mat, n=10):
    """Como ec.bola, pero la textura le da la vuelta: con la proyección plana los costados salían rayados"""
    m = n // 2 + 1
    pts, caras, uvs = [], [], []
    for i in range(m + 1):
        t = math.pi * i / m
        for k in range(n):
            a, q = TAU * k / n, R * r.uniform(.74, 1.16)
            pts.append((x + q * math.sin(t) * math.cos(a), -(o + q * math.sin(t) * math.sin(a)), z + q * .8 * math.cos(t)))
    for i in range(m):
        for k in range(n):
            caras.append((i * n + k, i * n + (k + 1) % n, (i + 1) * n + (k + 1) % n, (i + 1) * n + k))
            u, v = TAU * R / n, math.pi * R / m
            uvs.append([(k * u, -i * v), (k * u + u, -i * v), (k * u + u, -i * v - v), (k * u, -i * v - v)])
    P.malla(pts, caras, mat, uvs, True)


def sauce(semilla, h):
    r = random.Random(semilla)
    P = dm.Pieza()
    lx, ly = r.uniform(-.7, .7), r.uniform(-.5, .5)
    P.tubo([(0, 0, -.6), (lx * .3, ly * .3, h * .22), (lx, ly, h * .5)], [.42, .3, .22], 'tronco', 8)
    ramas = []
    for k in range(6):
        a = TAU * k / 6 + r.uniform(-.3, .3)
        R = h * r.uniform(.2, .3)
        q = (lx + R * math.cos(a), ly + R * math.sin(a), h * r.uniform(.78, .95))
        P.tubo([(lx, ly, h * .47), ((lx + q[0]) / 2, (ly + q[1]) / 2, h * .74), q], [.17, .12, .06], 'tronco', 5)
        ramas.append(q)
    for q in ramas + [(lx, ly, h * .97)]:
        copa(P, r, q[0], -q[1], q[2], h * r.uniform(.13, .17), r.choice(['sauce_a', 'sauce_b', 'sauce_c']), 8)
    # Cortinas de hojas que caen casi hasta el suelo
    n = 150 if kit.NIVEL == 0 else 70 if kit.NIVEL == 1 else 15
    for k in range(n):
        g = random.Random(semilla * 1000 + k)
        a = g.uniform(0, TAU)
        R = h * (.12 + .3 * math.sqrt(g.random()))
        z1 = h * g.uniform(.74, .98) - R * .22
        z0 = max(1.5, z1 - h * g.uniform(.3, .72))
        w = h * g.uniform(.03, .055) * (1, 1.6, 2.6)[kit.NIVEL]
        x, y = lx + R * math.cos(a), ly + R * math.sin(a)
        t = a + math.pi / 2 + g.uniform(-.6, .6)
        dx, dy = math.cos(t) * w, math.sin(t) * w
        s = 1.12 + .1 * g.random()
        m = g.choice(['sauce_a', 'sauce_b', 'sauce_a', 'sauce_c'])
        x2, y2 = lx + (x - lx) * s, ly + (y - ly) * s
        zm = z0 * .45 + z1 * .55
        P.cara([(x - dx, y - dy, z1), (x + dx, y + dy, z1), (x2 + dx * 1.2, y2 + dy * 1.2, zm), (x2 - dx * 1.2, y2 - dy * 1.2, zm)], m)
        P.cara([(x2 - dx * 1.2, y2 - dy * 1.2, zm), (x2 + dx * 1.2, y2 + dy * 1.2, zm), (x2 + dx * .2, y2 + dy * .2, z0)], m)
    return P


def olmo(semilla, h):
    """Árbol de copa redonda y dispareja, de los que se plantan a la orilla de los canales"""
    r = random.Random(semilla * 7 + 3)
    P = dm.Pieza()
    x, y = r.uniform(-.4, .4), r.uniform(-.4, .4)
    P.tubo([(0, 0, -.6), (x * .4, y * .4, h * .2), (x, y, h * .46)], [.3, .21, .15], 'tronco', 7 if kit.NIVEL == 0 else 4)
    hojas = r.sample(['olmo_a', 'olmo_b', 'olmo_c'], 2) if semilla % 3 else ['sauce_a', 'sauce_b']
    copa(P, r, x, -y, h * .74, h * .25, hojas[0], [9, 7, 6][kit.NIVEL])
    for k in range(6):
        a = TAU * k / 6 + r.uniform(-.4, .4)
        R = h * r.uniform(.15, .23)
        q = (x + R * math.cos(a), y + R * math.sin(a), h * r.uniform(.52, .72))
        if kit.NIVEL == 0:
            P.tubo([(x, y, h * .4), q], [.1, .05], 'tronco', 4)
        copa(P, r, q[0], -q[1], q[2], h * r.uniform(.12, .18), r.choice(hojas), [7, 5, 4][kit.NIVEL])
    for k in range(3):
        a = TAU * k / 3 + r.uniform(-.5, .5)
        copa(P, r, x + h * .11 * math.cos(a), -y - h * .11 * math.sin(a), h * r.uniform(.82, .92), h * r.uniform(.09, .14), hojas[1], [7, 5, 4][kit.NIVEL])
    return P


def cafe(semilla):
    """Dos o tres mesas juntas con sus sillas, alguna con sombrilla"""
    r = random.Random(semilla)
    P = dm.Pieza()
    for x, o, s in ((-1.7, .1, True), (1.5, -.2, semilla % 3 == 0)):
        Q = ds.mesa(r, s)
        ec.une(P, Q, x)
    return P


def puesto(semilla, w):
    return ds.puesto(random.Random(semilla), w)


def barriles(semilla):
    r = random.Random(semilla)
    P = dm.Pieza()
    m = r.choice(['k_duela', 'k_duela', 'casco_a'])
    for k, (x, o) in enumerate(((0, 0), (.78, .1), (.36, -.68), (1.6, -.3))):
        P.torno(x - .6, o, [(.28, 0), (.36, .42), (.28, .88), (0, .88)], m if k % 2 else 'k_duela', 10)
        P.torno(x - .6, o, [(.345, .24), (.36, .3)], 'fierro', 10)
    if r.random() < .6:
        P.torno(-.2, -.25, [(.28, .88), (.36, 1.3), (.28, 1.72), (0, 1.72)], 'k_duela', 10)
    return P


def cajas(semilla):
    r = random.Random(semilla)
    P = dm.Pieza()
    for k in range(6):
        x, o, z = -.9 + .85 * (k % 3), -.35 + .8 * ((k // 3) % 2), 0
        q = r.uniform(.33, .42)
        h = r.uniform(.5, .8)
        P.caja(x - q, x + q, o - q, o + q, z, z + h, r.choice(['k_duela', 'k_duela_v']))
        if k == 1:
            P.caja(x - .3, x + .3, o - .3, o + .3, h, h + .55, 'k_duela')
        if k == 4:
            for _ in range(6):
                ec.bola(P, r, x + r.uniform(-.2, .2), o + r.uniform(-.2, .2), h + .06, .13, 'F2', 4)
    return P


def redes(semilla):
    """Redes a secar en un tendedero de palos"""
    r = random.Random(semilla)
    P = dm.Pieza()
    for x in (-2.2, 0, 2.2):
        P.caja(x - .06, x + .06, -.06, .06, 0, 2.3, 'k_duela_v')
    P.caja(-2.4, 2.4, -.05, .05, 2.2, 2.3, 'k_duela_v')
    for k in range(8):
        x0, x1 = -2.2 + 4.4 * k / 8, -2.2 + 4.4 * (k + 1) / 8
        c = lambda x: .9 + .5 * math.sin(x * 1.7 + semilla)
        P.cara([(x0, -.09, 2.24), (x1, -.09, 2.24), (x1, -.25, c(x1)), (x0, -.25, c(x0))], 'k_lona' if semilla % 2 else 'casco_v')
    for k in range(5):
        ec.bola(P, r, -2 + k, .3, c(-2 + k), .13, 'F2', 5)
    return P


def banca(semilla):
    P = dm.Pieza()
    for x in (-.8, .8):
        P.caja(x - .05, x + .05, -.25, .25, 0, .45, 'fierro')
        P.caja(x - .04, x + .04, -.28, -.2, .45, .95, 'fierro')
    m = ('k_post_v', 'k_duela', 'k_post_r', 'k_post_a', 'k_post_o', 'k_duela_v')[semilla % 6]
    for k in range(3):
        P.caja(-1., 1., -.24 + .17 * k, -.1 + .17 * k, .45, .5, m)
        P.caja(-1., 1., -.3, -.26, .55 + .15 * k, .66 + .15 * k, m)
    return P


def jardinera(semilla, L):
    r = random.Random(semilla)
    P = dm.Pieza()
    P.caja(-L / 2, L / 2, -.4, .4, 0, .5, ('L_piedra', 'k_duela', 'L_sillar', 'k_lad_rojo')[semilla % 4], b=.06)
    q = ['flor_r', 'flor_a', 'flor_m'][semilla % 3]
    for k in range(int(L * 4)):
        ec.bola(P, r, -L / 2 + .25 + (L - .5) * r.random(), r.uniform(-.2, .2), .55 + r.uniform(0, .2), r.uniform(.17, .29), r.choice(['verde', 'verde', q, 'verde_o']), 5)
    return P


def patos(semilla):
    r = random.Random(semilla)
    P = dm.Pieza()
    for k in range(4):
        x, y, m = r.uniform(-1.4, 1.4), r.uniform(-1.2, 1.2), 'k_pato' if k % 2 else 'k_pato2'
        ec.bola(P, r, x, y, .08, .28, m, 6)
        P.torno(x + .22, y, [(.07, .1), (.06, .38), (.1, .46), (0, .56)], m if m == 'k_pato' else 'L_verde', 6)
        P.caja(x + .3, x + .42, y - .03, y + .03, .43, .47, 'F2')
    return P


def compuerta(w, h):
    """Hojas de la esclusa, en ángulo contra la corriente, con sus palancas. u cruza el canal; z = 0 es la calle"""
    P = dm.Pieza()
    for s in (-1, 1):
        a, b = (s * w / 2, 0.), (0., 1.5)
        for z0, z1, g, m in ((-h, -.15, .0, 'k_duela_v'), (-.35, .1, .1, 'k_duela'), (-1.4, -1.15, .1, 'k_duela'), (-2.5, -2.25, .1, 'k_duela')):
            for e in (.16 + g, -.16 - g):
                P.cara([(a[0], -a[1] + e, z0), (b[0], -b[1] + e, z0), (b[0], -b[1] + e, z1), (a[0], -a[1] + e, z1)], m)
            P.cara([(a[0], -a[1] - .16 - g, z1), (b[0], -b[1] - .16 - g, z1), (b[0], -b[1] + .16 + g, z1), (a[0], -a[1] + .16 + g, z1)], m)
        # Palanca larga sobre el malecón
        P.tubo([(s * .4, -1.45, .55), (s * (w / 2 + 3.6), 1.35, .75)], [.13, .2], 'blanco', 4)
        P.caja(s * (w / 2) - .18, s * (w / 2) + .18, -.25, .2, -.4, .75, 'k_duela')
        P.caja(s * w * .25 - .06, s * w * .25 + .06, .6, .75, .0, 1.2, 'fierro')
        P.torno(s * w * .25, .68, [(.25, 1.15), (.25, 1.22), (0, 1.22)], 'fierro', 8)
        # Pasarela con barandal
        P.cara([(a[0], -.25, .12), (b[0], -1.75, .12), (b[0], -2.3, .12), (a[0], -.8, .12)], 'k_duela')
        P.tubo([(a[0], -.85, 1.05), (b[0], -2.32, 1.05)], [.035, .035], 'fierro', 4)
    return P


U = dict(grupo='unico', cimiento=None)


def mueble(nombre, arma, grupo, choque='caja', planta=None):
    """Lo que no es casa: se mide completo (a las casas se les quitan toldos y macetas de la planta)"""
    m = C.modelo(nombre, arma, choque, grupo='unico', cimiento=None)
    m['grupo'] = grupo
    if planta:
        m['planta'] = planta


C.modelo('angosta', angosta, grupo='rara')
C.modelo('campanario', campanario, grupo='unico', cimiento=None)
C.modelo('aduana', aduana, grupo='unico', cimiento='L_piedra', choque=[(-17, 17, -15, 0, -.5, 12), (-5.2, 5.2, -4, .9, -.5, 13)])
C.modelo('cubierto', cubierto, choque='malla', **U)
C.modelo('molino', molino, grupo='unico', cimiento=None, choque=[(-5.6, 5.6, -10.2, .1, -3, 10)])
C.modelo('rueda', rueda, choque=None, **U)
C.modelo('molino_viento', molino_viento, grupo='unico', cimiento=None, choque=[(-3.8, 3.8, -3.8, 3.8, -.5, 17)])
C.modelo('aspas', aspas, choque=None, **U)
C.modelo('barquera', barquera, **U)
C.modelo('grua', grua, grupo='unico', cimiento=None, choque=[(-2.3, 2.3, -2.3, 2.3, -.5, 9)])
C.modelo('suspiros', suspiros, choque='malla', **U)
C.modelo('astillero', astillero, grupo='unico', choque=[(-4.7, -4.3, -17, 0, 0, 5), (4.3, 4.7, -17, 0, 0, 5), (-4.5, 4.5, -17, -16.7, 0, 5), (-1.6, 1.6, -14.8, -1.6, 0, 3)])
C.modelo('kiosco', kiosco, choque='malla', grupo='unico', cimiento='L_piedra', hundido=1.)
for n, a in (('piedra_a', (12.4, 4.4, 2.1)), ('piedra_b', (13.4, 5., 2.3, 'L_sillar')), ('piedra_c', (12.4, 3.8, 1.7, 'k_lad_miel', False)), ('piedra_d', (10.4, 4.2, 1.9)), ('piedra_e', (7.6, 3.4, 1.5, 'L_sillar', False)), ('piedra_f', (13.4, 4., 1.9, 'k_lad_rojo'))):
    mueble('puente_' + n, lambda a=a: puente_piedra(*a), 'puente', 'malla')
for n, a in (('madera_a', (12.4, 2.8, 1.5)), ('madera_b', (13.4, 3., 1.3, 'blanco')), ('madera_c', (7.6, 2.2, .9, 'k_post_r')), ('madera_d', (10.4, 2.6, 1.2, 'k_post_v'))):
    mueble('puente_' + n, lambda a=a: puente_madera(*a), 'puente', 'malla')
mueble('levadizo', lambda: levadizo(13.4, 3.6), 'puente', 'malla')
mueble('levadizo_b', lambda: levadizo(12.4, 3.2), 'puente', 'malla')
for k, a in enumerate(((1.7, 6., 1.4, 3.3, True), (1.5, 5.4, 1.2, 3.3, True, 'k_lad_miel'), (1.9, 6.4, 1.5, 3.3, True, 'L_sillar'))):
    mueble(f'escalera_{k}', lambda a=a: bajada(*a), 'bajada', 'malla')
for k, m in enumerate(('L_piedra', 'L_sillar', 'k_lad_gris')):
    mueble(f'rampa_{k}', lambda m=m: bajada(3.9, 11.5, 6.5, 3.3, False, m), 'bajada', 'malla')
for k, (L, a) in enumerate(((6., 1.7), (9., 2.), (4.5, 1.5), (12., 2.2))):
    mueble(f'embarcadero_{k}', lambda L=L, a=a, k=k: embarcadero(L, a, k), 'embarcadero', 'malla')
for k, (m, q) in enumerate((('casco_m', None), ('casco_r', 'red'), ('casco_a', None), ('casco_v', 'cajas'), ('casco_b', 'flores'), ('casco_o', None), ('casco_n', 'red'), ('casco_a', 'flores'), ('casco_m', 'cajas'), ('casco_v', None))):
    mueble(f'bote_{k}', lambda m=m, q=q, k=k: bote(k + 3, m, q), 'bote', 'malla')
for k, (m, v) in enumerate((('casco_b', 'k_lona'), ('casco_a', 'T1'), ('casco_n', 'T2'))):
    mueble(f'velero_{k}', lambda m=m, v=v, k=k: velero(k, m, v), 'velero', 'malla')
for k, (m, q) in enumerate((('casco_n', 'barriles'), ('casco_r', 'cajas'), ('casco_v', 'arena'), ('casco_a', 'fruta'))):
    mueble(f'barcaza_{k}', lambda m=m, q=q, k=k: barcaza(k, m, q), 'barcaza', 'malla')
for k, a in enumerate((('casco_n', 'k_tab_verde', 'curvo'), ('casco_a', 'k_tab_blanca', 'terraza'), ('casco_r', 'k_mostaza', 'teja1', 12.), ('casco_v', 'k_tab_roja', 'curvo', 16.), ('casco_n', 'k_tab_azul', 'terraza', 15.), ('casco_m', 'k_tab_miel', 'k_pizarra', 13.))):
    mueble(f'casa_bote_{k}', lambda a=a, k=k: casa_bote(k + 40, *a), 'casa_bote', 'malla')
for k, (m, l) in enumerate((('casco_r', 'T4'), ('casco_a', 'T1'), ('casco_v', 'T7'), ('casco_o', 'T3'))):
    mueble(f'trajinera_{k}', lambda m=m, l=l, k=k: trajinera(k, m, l), 'trajinera', 'malla')
for k, h in enumerate((7.5, 9., 8.2, 10., 6.6, 8.8, 9.6)):
    mueble(f'sauce_{k}', lambda k=k, h=h: sauce(k + 1, h), 'sauce', [(-.4, .4, -.4, .4, -.5, 3.)], [-1., 1., -1., 1.])
for k, h in enumerate((7.6, 8.8, 9.6, 7., 8.2, 10.4, 6.6, 9.)):
    mueble(f'olmo_{k}', lambda k=k, h=h: olmo(k + 1, h), 'olmo', [(-.3, .3, -.3, .3, -.5, 3.)], [-1., 1., -1., 1.])
for k in range(7):
    mueble(f'cafe_{k}', lambda k=k: cafe(k), 'mesas', [(-2.6, -.7, -.9, 1., -.2, .8), (.6, 2.4, -1.1, .8, -.2, .8)])
for k, w in enumerate((2.4, 3., 2.7, 3.2, 2.2)):
    mueble(f'puesto_{k}', lambda k=k, w=w: puesto(k + 2, w), 'puesto')
for k in range(4):
    mueble(f'barriles_{k}', lambda k=k: barriles(k), 'tiliches')
    mueble(f'cajas_{k}', lambda k=k: cajas(k), 'tiliches')
for k in range(3):
    mueble(f'redes_{k}', lambda k=k: redes(k), 'redes')
for k in range(6):
    mueble(f'banca_{k}', lambda k=k: banca(k), 'bancas')
for k, L in enumerate((2.2, 3., 1.8, 2.6, 3.4, 2.)):
    mueble(f'jardinera_{k}', lambda k=k, L=L: jardinera(k, L), 'jardineras')
for k in range(4):
    mueble(f'patos_{k}', lambda k=k: patos(k), 'patos', choque=None)
C.modelo('compuerta', lambda: compuerta(11., 4.4), choque='malla', **U)
C.modelo('compuerta_b', lambda: compuerta(11.02, 4.6), choque='malla', **U)
C.guarda()
