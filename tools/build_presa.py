"""Presa del Cobre: muro en arco, vertedores, casa de máquinas, plataforma con la carretera y arcos.

Uso: blender --background --factory-startup --python tools/build_presa.py -- <carpeta>

Mismo formato que tools/build_modernas.py. Lo convierte tools/bake_colonial.gd -- --presa --glb=<carpeta>.

Metros, Z arriba y en cotas del juego (el mar está en -1.6). X es q, a lo largo de la presa, y -Y es n,
hacia la cara: las mismas coordenadas que scripts/presa.gd. El agua la dibuja scripts/presa_mundo.gd.
"""
import json
import math
import os
import random
import sys

import bpy
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
import build_colonial as bc  # noqa: E402
from colonial_piezas import *  # noqa: E402,F403

# Iguales a las de scripts/presa.gd
CORONA, LAGO, CAMINO, POZA = 100., 95., 40., -.9
RADIO, EJE_N, FRENTE = 180., 149., 22.
UMBRAL = 90.
FONDO = -7.  # hasta donde bajan pilas y machones, ya dentro del agua

MARCO = lambda u, o, z: Vector((u, o, z))
PUNTA = .46  # ángulo donde empiezan las torres
VERTEDOR = .125
VANOS = 5
COSTILLAS = [.19, .255, .32, .385, .447]
# Perfil de la cara: (cuánto sale de la línea de la corona, cota)
CARA = [(16., 39.8), (11.5, 58.), (8., 76.), (5.4, 93.)]


def P(a, e, z):
    r = RADIO - e
    return Vector((r * math.sin(a), r * math.cos(a) - EJE_N, z))


def sale(z):
    """Salida de la cara a la cota z"""
    for (e0, z0), (e1, z1) in zip(CARA, CARA[1:]):
        if z <= z1:
            return e0 + (e1 - e0) * (z - z0) / (z1 - z0)
    return CARA[-1][0]


def pie(q, e=16.):
    """n donde la superficie que sale e corta la altura q"""
    return EJE_N - math.sqrt((RADIO - e) ** 2 - q * q)


def curva(M, a0, a1, e0, z0, e1, z1, mat, afuera=1, man=(0, 0), ao=(1, 1), corre=0.):
    """Franja del muro entre dos puntos del perfil, con normal suave. `afuera` dice de qué lado se ve"""
    n = max(1, round(abs(a1 - a0) * RADIO / (4.5, 9., 18.)[M.det]))
    de, dz = e1 - e0, z1 - z0
    l = math.hypot(de, dz) or 1
    ne, nz = dz / l * afuera, -de / l * afuera
    nor = lambda a: Vector((-math.sin(a) * ne, -math.cos(a) * ne, nz))
    for k in range(n):
        a, b = a0 + (a1 - a0) * k / n, a0 + (a1 - a0) * (k + 1) / n
        u = lambda t: t * RADIO
        v0, v1 = (z0, z0 + l) if abs(dz) > .01 else (e0, e1)
        M.cara([P(a, e0, z0), P(b, e0, z0), P(b, e1, z1), P(a, e1, z1)], mat, nor((a + b) / 2), man=[man[0]] * 2 + [man[1]] * 2,
               ao=[ao[0]] * 2 + [ao[1]] * 2, nor=[nor(a), nor(b), nor(b), nor(a)],
               uv=[(u(a), v0 + corre), (u(b), v0 + corre), (u(b), v1 + corre), (u(a), v1 + corre)])


def barrido(M, a0, a1, perfil, mat, afuera=1, puntas=True):
    """Moldura cerrada que sigue la curva: perfil = [(sale, cota)] por fuera, de abajo hacia arriba"""
    for (e0, z0), (e1, z1) in zip(perfil, perfil[1:]):
        curva(M, a0, a1, e0, z0, e1, z1, mat, afuera, ao=(.7, .7) if e1 > e0 + .05 and z1 - z0 < .3 else (1, 1))
    if puntas:
        for a, s in ((a0, -1), (a1, 1)):
            M.cara([P(a, e, z) for e, z in perfil], mat, (math.cos(a) * s, -math.sin(a) * s, 0))


def costilla(M, a, w, sobre, z1, mat='cortina_presa'):
    """Contrafuerte que baja por la cara con su mismo talud"""
    d = w / 2 / RADIO
    perfil = [(sale(z) + sobre, z) for z in (39.8, 58., 76.)] + [(sale(z1) + sobre * .55, z1)]
    dentro = [(e - sobre - .3, z) for e, z in perfil]
    for (e0, z0), (e1, z1b) in zip(perfil, perfil[1:]):
        curva(M, a - d, a + d, e0, z0, e1, z1b, mat, man=(.1, .5), ao=(.9, 1))
    for s in (-1, 1):
        for i in range(3):
            M.cara([P(a + d * s, *dentro[i]), P(a + d * s, *perfil[i]), P(a + d * s, *perfil[i + 1]), P(a + d * s, *dentro[i + 1])], mat,
                   (math.cos(a) * s, -math.sin(a) * s, 0), ao=[.5, .95, .95, .5])
    M.cara([P(a - d, *dentro[3]), P(a + d, *dentro[3]), P(a + d, *perfil[3]), P(a - d, *perfil[3])], mat, (0, 0, 1))


def caja(M, q0, q1, n0, n1, z0, z1, mat, b=.06, sin=(), solido=True, ao=None):
    M.caja(MARCO, ((q0 + q1) / 2, -(n0 + n1) / 2, (z0 + z1) / 2), (q1 - q0, n1 - n0, z1 - z0), mat, b, sin, ao)
    if solido:
        M.solidos.append(([(q0, -n1), (q1, -n1), (q1, -n0), (q0, -n0)], z0, z1))


def farol(M, x, y, z, h=5.2, brazo=None):
    if M.det == 2:
        return
    M.barra((x, y, z), (x, y, z + h), .09, 'metal', 6 if not M.det else 4)
    M.torno((x, y, z), [(.24, 0), (.2, .3), (.1, .5)], 8, 'metal')
    if brazo:
        bx, by = brazo
        M.barra((x, y, z + h), (x + bx, y + by, z + h + .35), .06, 'metal', 4)
        M.caja(MARCO, (x + bx, y + by, z + h + .3), (.7, .7, .16), 'luz')
        M.caja(MARCO, (x + bx, y + by, z + h + .44), (.8, .8, .12), 'metal')
    else:
        M.torno((x, y, z + h), [(.12, 0), (.27, .12), (.3, .5), (.2, .66)], 8, 'luz')
        M.torno((x, y, z + h + .66), [(.36, 0), (.1, .22), (0, .3)], 8, 'cobre')


def techo_cobre(M, q0, q1, n0, n1, z, alto, vuelo=.5):
    """Remate en pirámide escalonada"""
    c, d = (q0 + q1) / 2, -(n0 + n1) / 2
    u, o = (q1 - q0) / 2 + vuelo, (n1 - n0) / 2 + vuelo
    aro = lambda k, h: [(c - u * k, d - o * k, h), (c + u * k, d - o * k, h), (c + u * k, d + o * k, h), (c - u * k, d + o * k, h)]
    niveles = [(1, z), (1, z + alto * .1), (.86, z + alto * .16), (.12, z + alto)]
    M.cara(aro(1, z), 'cobre', (0, 0, -1), ao=[.5] * 4)
    for (k0, h0), (k1, h1) in zip(niveles, niveles[1:]):
        A, B = aro(k0, h0), aro(k1, h1)
        for i in range(4):
            j = (i + 1) % 4
            m = (Vector(A[i]) + Vector(A[j])) / 2 - Vector((c, d, h0))
            M.cara([A[i], A[j], B[j], B[i]], 'cobre', (m.x, m.y, .3))
    M.barra((c, d, z + alto * .95), (c, d, z + alto + 2.6), .12, 'cobre')
    M.torno((c, d, z + alto * .98), [(0, 0), (.5, .3), (.5, .7), (0, 1.)], 8, 'cobre')


# --------------------------------------------------------------------- muro
def muro(M):
    franjas = [(-PUNTA - .04, -VERTEDOR), (VERTEDOR, PUNTA + .04)]
    for a0, a1 in franjas:
        for i, ((e0, z0), (e1, z1)) in enumerate(zip(CARA, CARA[1:])):
            curva(M, a0, a1, e0, z0, e1, z1, 'cortina_presa', man=((0, .2), (.2, .45), (.45, .9))[i], ao=((.72, 1), (1, 1), (1, .72))[i])
        # Cornisa de la corona sobre ménsulas, y la espalda que da al lago
        curva(M, a0, a1, 5.4, 93., 5.4, 96.6, 'cortina_presa', man=(.8, .8), ao=(.7, .45))
        barrido(M, a0, a1, [(5.4, 96.6), (9., 96.6), (9., 97.3), (9.4, 97.6), (9.4, 100.), (9.4, 101.1), (8.9, 101.1), (8.9, 100.)], 'blanco')
        curva(M, a0, a1, 8.9, 100., .5, 100., 'piso')
        barrido(M, a0, a1, [(0, 68.), (0, 101.1), (.5, 101.1), (.5, 100.)], 'cortina_presa', -1)
        # Molduras que marcan las juntas de colado
        for z in (58., 76.):
            e = sale(z)
            barrido(M, a0, a1, [(e - .2, z - .7), (e + 1.1, z - .4), (e + 1.1, z + .4), (e - .4, z + .7)], 'blanco', puntas=False)
        if M.det < 2:
            n = round((a1 - a0) * RADIO / (4. if M.det == 0 else 8.))
            for k in range(n):
                a = a0 + (a1 - a0) * (k + .5) / n
                d = .55 / RADIO
                for s in (-1, 1):
                    M.cara([P(a + d * s, 5.3, 93.4), P(a + d * s, 8.8, 96.6), P(a + d * s, 5.3, 96.6)], 'blanco', (math.cos(a) * s, -math.sin(a) * s, 0), ao=[.6] * 3)
                curva(M, a - d, a + d, 5.4, 93.4, 8.8, 96.6, 'blanco', ao=(.6, .5))
    for a in [s * a for a in COSTILLAS for s in (-1, 1)]:
        costilla(M, a, 3., 2.6, 93.)
    # Galerías: hileras de ventanas chicas entre costillas, prendidas de noche. Chicas a propósito: dan la escala
    filas = [VERTEDOR + .02] + COSTILLAS
    for i in range(len(filas) - 1):
        for s in (-1, 1):
            a0, a1 = filas[i] + .014, filas[i + 1] - .014
            n = 3
            for k in range(n):
                a = s * (a0 + (a1 - a0) * (k + .5) / n)
                for z, h in ((86., 3.2), (80.5, 1.6), (64., 1.6), (48., 1.6)):
                    d, f = .75 / RADIO, 1.15 / RADIO
                    e0, e1 = sale(z), sale(z + h)
                    if M.det < 2:
                        curva(M, a - f, a + f, e0 + .32, z - .4, e1 + .12, z + h + .4, 'blanco')
                    curva(M, a - d, a + d, e0 + .4, z, e1 + .3, z + h, 'luz' if (k + i) % 3 == 0 else 'vidrio')
    # Colisión: talud, corona y pretiles
    M.rampas = []
    n = 30
    t = PUNTA + .04
    for k in range(n):
        a, b = -t + 2 * t * k / n, -t + 2 * t * (k + 1) / n
        for (e0, z0), (e1, z1) in ((CARA[0], CARA[1]), (CARA[1], CARA[2]), (CARA[2], CARA[3]), ((5.4, 93.), (5.4, 96.6)), ((5.4, 96.6), (9.4, 97.)), ((9.4, 97.), (9.4, 101.2)),
                                   ((9.4, 101.2), (8.9, 101.2)), ((8.9, 101.2), (8.9, 100.)), ((8.9, 100.), (.5, 100.)), ((.5, 100.), (.5, 101.2)), ((.5, 101.2), (0, 101.2)), ((0, 101.2), (0, 66.))):
            M.rampas.append([P(a, e0, z0), P(b, e0, z0), P(b, e1, z1), P(a, e1, z1)])


def vertedor(M):
    """Cinco vanos con compuertas de cobre. El agua corre por la rampa y pasa bajo la carretera"""
    a = VERTEDOR
    for (e0, z0), (e1, z1) in zip(CARA, CARA[1:-1] + [(6.4, UMBRAL)]):
        curva(M, -a, a, e0 - .5, z0, e1 - .5, z1, 'cortina_presa', man=(.8, .9), ao=(.6, .8))
    curva(M, -a, a, 5.9, UMBRAL, 3.4, UMBRAL + .4, 'cortina_presa', man=(.9, .9), ao=(.8, .6))
    curva(M, -a, a, 3.4, UMBRAL + .4, 0, UMBRAL - 1., 'cortina_presa', ao=(.5, .5))
    curva(M, -a, a, 0, 68., 0, UMBRAL - 1., 'cortina_presa', -1)
    # Puente de la corona sobre los vanos
    barrido(M, -a, a, [(0, 97.8), (0, 101.1), (.5, 101.1), (.5, 100.)], 'blanco', -1)
    curva(M, -a, a, 8.9, 100., .5, 100., 'piso')
    curva(M, -a, a, 9.2, 97.8, 0, 97.8, 'cortina_presa', -1, ao=(.4, .4))
    barrido(M, -a, a, [(9.2, 97.8), (9.4, 98.), (9.4, 101.1), (8.9, 101.1), (8.9, 100.)], 'blanco')
    for k in range(VANOS + 1):
        c = -a + 2 * a * k / VANOS
        costilla(M, c, 2., 2.4, 90.)
        d = 1.1 / RADIO
        curva(M, c - d, c + d, 10.6, 86., 10.6, 102.6, 'blanco')
        curva(M, c - d, c + d, 10.6, 102.6, -2., 102.6, 'blanco')
        curva(M, c - d, c + d, -2., 74., -2., 102.6, 'blanco', -1)
        for s in (-1, 1):
            M.cara([P(c + d * s, 10.6, 86.), P(c + d * s, 10.6, 102.6), P(c + d * s, -2., 102.6), P(c + d * s, -2., 74.)], 'cortina_presa', (math.cos(c) * s, -math.sin(c) * s, 0), ao=[.6, 1, 1, .6])
        x, y, _ = P(c, 9.6, 0)
        farol(M, x, y, 102.6, 2.)
    for k in range(VANOS):
        c, d = -a + 2 * a * (k + .5) / VANOS, a / VANOS - 1.2 / RADIO
        # Compuerta radial a medio abrir, con sus costillas
        for (e0, z0), (e1, z1) in (((4., 92.4), (5.2, 95.)), ((5.2, 95.), (5.4, 97.8))):
            curva(M, c - d, c + d, e0, z0, e1, z1, 'cobre')
        if M.det == 0:
            for t in (-.75, -.38, 0, .38, .75):
                curva(M, c + d * t - .16 / RADIO, c + d * t + .16 / RADIO, 4.4, 92.3, 5.7, 97.8, 'cobre')
    # Pileta donde cae el agua antes de meterse bajo la calle
    caja(M, -25., 25., 5., 6., CAMINO - .2, CAMINO + 2., 'blanco')
    for s in (-1, 1):
        q0, q1 = sorted((s * 25., s * 24.))
        caja(M, q0, q1, pie(24.) + .2, 5., CAMINO - .2, CAMINO + 2., 'blanco')


def tomas(M):
    """Torres de toma dentro del lago: asoman sobre la corona"""
    for s in (-1, 1):
        a = .255 * s
        x, y, _ = P(a, -14., 0)
        M.torno((x, y, 0), [(4.6, 66.), (4.6, 101.5), (5.5, 102.2), (5.5, 103.2), (4.4, 103.2)], 20, 'blanco')
        M.torno((x, y, 0), [(4.2, 103.2), (4.2, 109.)], 20, 'vidrio')
        for k in range(10 if M.det < 2 else 0):
            t = TAU * k / 10
            M.barra((x + 4.3 * math.cos(t), y + 4.3 * math.sin(t), 103.2), (x + 4.3 * math.cos(t), y + 4.3 * math.sin(t), 109.), .22, 'blanco')
        M.torno((x, y, 0), [(5.4, 108.8), (5.6, 109.4), (4.5, 110.8), (1.8, 113.), (.4, 114.), (.18, 117.4), (0, 117.6)], 20, 'cobre')
        M.solidos.append(([(x + 4.8 * math.cos(TAU * k / 10), y + 4.8 * math.sin(TAU * k / 10)) for k in range(10)], 66., 110.))
        d = 1.4 / RADIO
        curva(M, a - d, a + d, .5, 100., -10., 100., 'piso')
        curva(M, a - d, a + d, .5, 99.2, -10., 99.2, 'cortina_presa', -1, ao=(.5, .5))
        for t in (-1, 1):
            for v in (-1, 1):
                M.cara([P(a + d * t, .5, 99.2), P(a + d * t, -10., 99.2), P(a + d * t, -10., 101.1), P(a + d * t, .5, 101.1)], 'metal', (math.cos(a) * v, -math.sin(a) * v, 0))


def torres(M):
    """Estribos: dos torres de 90 m que detienen el muro contra la sierra"""
    for s in (-1, 1):
        q0, q1 = sorted((s * 78.5, s * 97.5))
        n0, n1 = -24., 5.6
        c = (q0 + q1) / 2
        caja(M, q0 - .8, q1 + .8, n0, n1 + .6, 20., 47., 'piedra', .2)
        caja(M, q0, q1, n0, n1 - .6, 47., 104., 'cortina_presa', .2)
        for z in (58., 76., 98.):
            caja(M, q0 - .5, q1 + .5, n0, n1 - .1, z, z + 1.4, 'blanco', .1, solido=False)
        caja(M, q0 + 1.6, q1 - 1.6, n0 + 9., n1 - 2.2, 104., 116., 'blanco', .15)
        caja(M, q0 + 1., q1 - 1., n0 + 8.4, n1 - 1.6, 114.6, 116.2, 'blanco', .1, solido=False)
        techo_cobre(M, q0 + 1.6, q1 - 1.6, n0 + 9., n1 - 2.2, 116.2, 11., 1.)
        # Estrías y ventanal corrido en la cara
        for u in (-7.4, -2.6, 2.6, 7.4):
            caja(M, c + u - .9, c + u + .9, n1 - .6, n1 + .3, 47., 98., 'blanco', .08, ('atras',), solido=False)
        for u in (-5., 0., 5.):
            w = 1.2 if u else 1.5
            M.cara([(c + u - w, -(n1 - .54), 52.), (c + u + w, -(n1 - .54), 52.), (c + u + w, -(n1 - .54), 95.), (c + u - w, -(n1 - .54), 95.)], 'vidrio', (0, -1, 0))
            for z in range(56, 95, 4 if M.det == 0 else 8):
                caja(M, c + u - w, c + u + w, n1 - .54, n1 - .3, z, z + .5, 'cortina_presa', 0, ('atras',), solido=False)
        for u in (-5., -2.5, 0, 2.5, 5.):
            caja(M, c + u - .8, c + u + .8, n1 - 2.2, n1 - 2.14, 106., 112.5, 'luz', 0, ('atras',), solido=False)


# --------------------------------------------------------------------- plataforma y arcos
def plataforma(M):
    dq = (4., 8., 16.)[M.det]
    fin = 86.
    n = round(2 * fin / dq)
    for k in range(n):
        q0, q1 = -fin + 2 * fin * k / n, -fin + 2 * fin * (k + 1) / n
        # Patio de máquinas entre el muro y la calle; la calzada va en presa_mundo.gd
        M.cara([(q0, -min(9.7, pie(q0) - .3), CAMINO), (q1, -min(9.7, pie(q1) - .3), CAMINO), (q1, -9.7, CAMINO), (q0, -9.7, CAMINO)], 'cortina_presa', (0, 0, 1), ao=[.6, .6, 1, 1])
    for q0, q1, n0, n1 in ((-86, 86, 9.0, 9.9), (-86, 86, 20.1, 21.5)):
        caja(M, q0, q1, n0, n1, CAMINO - .1, CAMINO + .16, 'piso', .03, ('abajo',))
    M.solidos.append(([(-85, -21.9), (85, -21.9), (85, 24), (-85, 24)], CAMINO - 1.6, CAMINO + .02))
    # Pretil con pilares y faroles
    caja(M, -84., 84., 21.45, 21.9, CAMINO, CAMINO + 1.05, 'blanco', .05)
    if M.det < 2:
        for k in range(-7, 9):
            q = (k - .5) * 10.5
            caja(M, q - .6, q + .6, 21.2, 22.2, CAMINO, CAMINO + 1.4, 'blanco', .06)
            farol(M, q, -21.7, CAMINO + 1.4, 4.6)
        # Defensa del lado del patio, con pasos
        for q0, q1 in ((-83, -68), (-23, 23), (70, 83)):
            for q in range(q0, q1 + 1, 3):
                caja(M, q - .09, q + .09, 9.05, 9.25, CAMINO, CAMINO + .95, 'metal', 0, solido=False)
            for z in (.5, .9):
                M.barra((q0, -9.15, CAMINO + z), (q1, -9.15, CAMINO + z), .05, 'metal')


def arcos(M):
    """Siete arcos de 37 m sobre la poza; por los tres del centro sale el agua"""
    paso, luz, arranque, fondo = 21., 16., 27.4, 4.
    r, z1 = luz / 2, 38.
    seg = (18, 10, 7)[M.det]
    q0, q1 = -3.5 * paso, 3.5 * paso
    for k in range(-3, 4):
        c = k * paso
        arco = [(c + r * math.cos(math.pi - math.pi * i / seg), arranque + r * math.sin(math.pi - math.pi * i / seg)) for i in range(seg + 1)]
        for (a, za), (b, zb) in zip(arco, arco[1:]):
            M.cara([(a, -FRENTE, za), (b, -FRENTE, zb), (b, -FRENTE, z1), (a, -FRENTE, z1)], 'cortina_presa', (0, -1, 0), man=[.2, .2, .8, .8], ao=[.95, .95, .8, .8])
            m = Vector((c - (a + b) / 2, 0, arranque - (za + zb) / 2)).normalized()
            N = [Vector((c - t, 0, arranque - z)).normalized() for t, z in ((a, za), (b, zb), (b, zb), (a, za))]
            M.cara([(a, -FRENTE, za), (b, -FRENTE, zb), (b, -fondo, zb), (a, -fondo, za)], 'cortina_presa', m, ao=[.75, .75, .25, .25], nor=N)
            M.cara([(a, -fondo, za), (b, -fondo, zb), (b, -fondo, arranque), (a, -fondo, arranque)], 'cortina_presa', (0, -1, 0), ao=[.3] * 4)
            # Rosca del arco
            if M.det < 2:
                f = lambda t, z, e: (c + (t - c) * (1 + e / r), arranque + (z - arranque) * (1 + e / r))
                A, B = f(a, za, 1.5), f(b, zb, 1.5)
                M.cara([(a, -FRENTE - .5, za), (b, -FRENTE - .5, zb), (B[0], -FRENTE - .5, B[1]), (A[0], -FRENTE - .5, A[1])], 'blanco', (0, -1, 0))
                m = Vector((c - (a + b) / 2, 0, arranque - (za + zb) / 2))
                M.cara([(a, -FRENTE - .5, za), (b, -FRENTE - .5, zb), (b, -FRENTE, zb), (a, -FRENTE, za)], 'blanco', m, ao=[.7] * 4)
                M.cara([(A[0], -FRENTE - .5, A[1]), (B[0], -FRENTE - .5, B[1]), (B[0], -FRENTE, B[1]), (A[0], -FRENTE, A[1])], 'blanco', -m)
        M.cara([(c - r, -fondo, FONDO), (c + r, -fondo, FONDO), (c + r, -fondo, arranque), (c - r, -fondo, arranque)], 'cortina_presa', (0, -1, 0), ao=[.35, .35, .3, .3])
        if abs(k) < 2:
            # Boca por donde sale el agua que pasó bajo la carretera
            caja(M, c - 6.6, c + 6.6, fondo, fondo + 5., 25., 26.2, 'blanco', .08, solido=False)
            M.cara([(c - 6.2, -fondo - .05, 26.2), (c + 6.2, -fondo - .05, 26.2), (c + 6.2, -fondo - .05, 31.), (c - 6.2, -fondo - .05, 31.)], 'negro', (0, -1, 0))
        elif M.det < 2:
            # Ventanas de la galería baja
            for u in (-4., 0, 4.):
                for z in (10., 20.):
                    M.cara([(c + u - .8, -fondo - .06, z), (c + u + .8, -fondo - .06, z), (c + u + .8, -fondo - .06, z + 2.), (c + u - .8, -fondo - .06, z + 2.)], 'luz', (0, -1, 0))
    for k in range(-4, 4):
        c = (k + .5) * paso
        w = (paso - luz) / 2
        caja(M, c - w, c + w, fondo, FRENTE, FONDO, arranque, 'cortina_presa', 0, ('arriba', 'abajo', 'atras'), ao=[.6, .6, 1, 1])
        M.cara([(c - w, -FRENTE, arranque), (c + w, -FRENTE, arranque), (c + w, -FRENTE, z1), (c - w, -FRENTE, z1)], 'cortina_presa', (0, -1, 0), man=[.2, .2, .8, .8])
        # Tajamar escalonado y pilastra que sube hasta el pretil
        caja(M, c - 3.6, c + 3.6, FRENTE - 6., FRENTE + 2.4, FONDO, 3.2, 'piedra', .2)
        caja(M, c - 3.1, c + 3.1, FRENTE - 3., FRENTE + 1.6, 3.2, 12., 'piedra', .2)
        caja(M, c - 1.6, c + 1.6, FRENTE - .2, FRENTE + 1., 12., 37., 'blanco', .1, solido=False)
        caja(M, c - 2., c + 2., FRENTE - .2, FRENTE + 1.4, 36.6, 38.2, 'cobre', .08, solido=False)
    # Cornisa corrida bajo el pretil
    caja(M, q0 - 2.4, q1 + 2.4, FRENTE - .6, FRENTE + .8, z1, 38.9, 'blanco', .06, solido=False)
    caja(M, q0 - 2.4, q1 + 2.4, FRENTE - .6, FRENTE + 1.3, 38.9, 39.9, 'blanco', .1, solido=False)
    M.solidos.append(([(q0, -FRENTE), (q1, -FRENTE), (q1, -fondo), (q0, -fondo)], 35.4, 38.4))
    M.solidos.append(([(q0, -fondo), (q1, -fondo), (q1, -fondo + 2.), (q0, -fondo + 2.)], FONDO, 38.4))
    # Machones de las orillas, que detienen la ladera
    for s in (-1, 1):
        a, b = sorted((s * 74.5, s * 88.))
        caja(M, a, b, 3., 26., FONDO, 38.2, 'piedra', .3, ('atras',))
        caja(M, a - .5, b + .5, 21., 26.6, 38.2, 39.9, 'blanco', .1)
        caja(M, a, b, 25.4, 26.2, 39.9, 41.1, 'blanco', .06)
        if M.det < 2:
            for z in (12., 25.):
                caja(M, a - .4, b + .4, 20., 26.4, z, z + 1.2, 'blanco', .08, solido=False)


# --------------------------------------------------------------------- patio de máquinas
def casa_maquinas(M):
    q0, q1, n0, n1, z0, z1 = -66., -28., -14., 5., CAMINO, 53.
    caja(M, q0, q1, n0, n1, z0 - .2, z0 + 1.6, 'piedra', .08)
    caja(M, q0 + .4, q1 - .4, n0, n1 - .4, z0 + 1.6, z1, 'blanco', .08)
    caja(M, q0 - .3, q1 + .3, n0, n1 + .3, z1, z1 + 1., 'blanco', .08, solido=False)
    # Bóveda de cobre a lo largo
    alto = 4.6
    c, r, seg = -(n0 + n1) / 2, (n1 - n0) / 2 - .5, (14, 8, 5)[M.det]
    pt = lambda i: (c - r * math.cos(math.pi * i / seg), z1 + 1. + alto * math.sin(math.pi * i / seg))
    for i in range(seg):
        (ya, za), (yb, zb) = pt(i), pt(i + 1)
        nn = lambda y, z: Vector((0, (y - c) / r / r, (z - z1 - 1.) / alto / alto)).normalized()
        M.cara([(q0 + .5, ya, za), (q1 - .5, ya, za), (q1 - .5, yb, zb), (q0 + .5, yb, zb)], 'cobre', nn((ya + yb) / 2, (za + zb) / 2), nor=[nn(ya, za), nn(ya, za), nn(yb, zb), nn(yb, zb)])
    for q, s in ((q0 + .5, -1), (q1 - .5, 1)):
        M.cara([(q, *pt(i)) for i in range(seg + 1)], 'blanco', (s, 0, 0))
    y = -(n1 - .4)
    n = 8
    w = (q1 - q0 - 2.) / n
    for k in range(n):
        u = q0 + 1. + w * (k + .5)
        h, a0 = 8.6, 1.5
        aro = [(u - a0, z0 + 2.4), (u - a0, z0 + h)] + [(u - a0 * math.cos(math.pi * i / 6), z0 + h + a0 * math.sin(math.pi * i / 6)) for i in range(1, 6)] + [(u + a0, z0 + h), (u + a0, z0 + 2.4)]
        M.cara([(a, y - .04, z) for a, z in aro], 'vidrio', (0, -1, 0))
        if k < n - 1:
            caja(M, u + w / 2 - .5, u + w / 2 + .5, n1 - .5, n1 + .15, z0 + 1.6, z1, 'blanco', .06, ('atras',), solido=False)
        if M.det == 0:
            for t in (-.5, .5):
                caja(M, u + t - .04, u + t + .04, n1 - .4, n1 - .28, z0 + 2.4, z0 + h + 1.3, 'metal', 0, ('atras',), solido=False)
            for z in (4., 5.6, 7.2, 8.6):
                caja(M, u - a0, u + a0, n1 - .4, n1 - .28, z0 + z, z0 + z + .08, 'metal', 0, ('atras',), solido=False)


def contenedor(M, q, n, z, mat, giro=0):
    """Caja de 6 m con sus costillas y cantoneras"""
    a, b = (3.05, 1.22) if not giro else (1.22, 3.05)
    caja(M, q - a, q + a, n - b, n + b, z, z + 2.6, mat, .03)
    if M.det:
        return
    for k in range(-9, 10):
        t = k * .3
        if giro:
            for s in (-1, 1):
                caja(M, *sorted((q + s * a, q + s * (a + .05))), n + t - .07, n + t + .07, z + .2, z + 2.4, mat, 0, solido=False)
        else:
            caja(M, q + t - .07, q + t + .07, n + b, n + b + .05, z + .2, z + 2.4, mat, 0, ('atras',), solido=False)


def patio(M):
    # Transformadores con aletas y aisladores
    for k in range(3):
        q, n = 31.5 + k * 5.6, 3.6
        caja(M, q - 1.7, q + 1.7, n - 1.2, n + 1.2, CAMINO, CAMINO + .4, 'cortina_presa', .04)
        caja(M, q - 1.3, q + 1.3, n - .8, n + .8, CAMINO + .4, CAMINO + 2.9, 'metal', .06)
        if M.det == 0:
            for i in range(7):
                caja(M, q - 1.2 + i * .4 - .05, q - 1.2 + i * .4 + .05, n + .8, n + 1.15, CAMINO + .7, CAMINO + 2.6, 'metal', 0, ('atras',), solido=False)
        for i in (-.8, 0, .8):
            M.torno((q + i, -n, CAMINO + 2.9), [(.2, 0), (.09, .15), (.2, .3), (.09, .45), (.2, .6), (.07, .75), (.05, 1.2)], 8, 'blanco')
    # Contenedores, como en cualquier obra que nunca se acaba de recoger
    for q, n, z, mat, g in ((52., 5.6, 0, 'teja', 0), (52.3, 5.6, 2.6, 'tela_azul', 0), (59., 6.2, 0, 'tela_ocre', 0), (52., 2.8, 0, 'tela_gris', 0),
                            (65.6, 6.4, 0, 'tela_azul', 0), (-70.6, 6.8, 0, 'teja', 0), (30., -6.5, 0, 'tela_ocre', 1), (33.5, -6., 0, 'teja', 1), (33.5, -6., 2.6, 'tela_gris', 1)):
        contenedor(M, q, n, CAMINO + z, mat, g)


def presa(M, r):
    M.rampas = []
    muro(M)
    vertedor(M)
    tomas(M)
    torres(M)
    plataforma(M)
    arcos(M)
    casa_maquinas(M)
    patio(M)
    if M.det < 2:
        for a in [s * t for t in (.155, .215, .285, .35, .415) for s in (-1, 1)]:
            x, y, _ = P(a, 8.6, 0)
            farol(M, x, y, CORONA, 4.6)


def main():
    destino = os.path.abspath(sys.argv[sys.argv.index('--') + 1])
    os.makedirs(destino, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    cuenta = []
    for det, sufijo in ((0, ''), (1, '_lejos'), (2, '_fondo')):
        M = Malla(det)
        presa(M, random.Random('presa'))
        cuenta.append(bc.objeto('presa' + sufijo, M)[1])
        if det == 0:
            alto = max(p.z for q in M.caras for p in q[0])
            bc.solido('presa_solido', M)
    bpy.ops.export_scene.gltf(filepath=os.path.join(destino, 'presa.glb'), export_format='GLB', export_yup=True, export_apply=False,
                              export_materials='EXPORT', export_normals=True, export_tangents=False, export_texcoords=True, export_animations=False)
    json.dump({'presa': {'ancho': 197., 'fondo': 60., 'alto': round(alto, 2), 'oclusor': []}}, open(os.path.join(destino, 'catalogo.json'), 'w', encoding='utf-8'), indent=1)
    print(f'MODELO presa: {cuenta[0]} de cerca, {cuenta[1]} de lejos, {cuenta[2]} al fondo, {alto:.1f} m')


if __name__ == '__main__':
    main()
