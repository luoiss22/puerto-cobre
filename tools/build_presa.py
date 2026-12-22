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
CORONA, LAGO, CAMINO, POZA = 42.4, 39.0, 23.4, 8.4
RADIO, EJE_N, FRENTE = 126.36, 104.36, 18.0
UMBRAL = 38.4

MARCO = lambda u, o, z: Vector((u, o, z))
PUNTA = .485  # ángulo donde empiezan las torres
VERTEDOR = .107
COSTILLAS = [.2, .29, .38, .462]
# Perfil de la cara: (cuánto sale de la línea de la corona, cota)
CARA = [(14., 23.2), (11.6, 28.6), (8.6, 34.0), (5.4, 39.6)]


def P(a, e, z):
    r = RADIO - e
    return Vector((r * math.sin(a), r * math.cos(a) - EJE_N, z))


def sale(z):
    """Salida de la cara a la cota z"""
    for (e0, z0), (e1, z1) in zip(CARA, CARA[1:]):
        if z <= z1:
            return e0 + (e1 - e0) * (z - z0) / (z1 - z0)
    return CARA[-1][0]


def pie(q, e=14.):
    """n donde la superficie que sale e corta la altura q"""
    return EJE_N - math.sqrt((RADIO - e) ** 2 - q * q)


def curva(M, a0, a1, e0, z0, e1, z1, mat, afuera=1, man=(0, 0), ao=(1, 1), corre=0.):
    """Franja del muro entre dos puntos del perfil, con normal suave. `afuera` dice de qué lado se ve"""
    n = max(1, round(abs(a1 - a0) * RADIO / (3.2, 7., 13.)[M.det]))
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


def costilla(M, a, w, sobre, z1, mat='cortina_presa', hasta=None):
    """Contrafuerte que baja por la cara con su mismo talud"""
    d = w / 2 / RADIO
    perfil = [(sale(z) + sobre, z) for z in (23.2, 28.6, 34.0)] + [(sale(z1) + sobre * .55, z1)]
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
    franjas = [(-PUNTA - .03, -VERTEDOR), (VERTEDOR, PUNTA + .03)]
    for a0, a1 in franjas:
        for i, ((e0, z0), (e1, z1)) in enumerate(zip(CARA, CARA[1:])):
            curva(M, a0, a1, e0, z0, e1, z1, 'cortina_presa', man=((0, .2), (.2, .45), (.45, .9))[i], ao=((.72, 1), (1, 1), (1, .72))[i])
        # Cornisa de la corona sobre ménsulas, y la espalda que da al lago
        curva(M, a0, a1, 5.4, 39.6, 5.4, 41.0, 'cortina_presa', man=(.8, .8), ao=(.7, .45))
        barrido(M, a0, a1, [(5.4, 41.0), (7.4, 41.0), (7.4, 41.35), (7.6, 41.5), (7.6, 42.4), (7.6, 43.45), (7.2, 43.45), (7.2, 42.4)], 'blanco')
        curva(M, a0, a1, 7.2, 42.4, .4, 42.4, 'piso')
        barrido(M, a0, a1, [(0, 30.), (0, 43.45), (.4, 43.45), (.4, 42.4)], 'cortina_presa', -1)
        # Molduras que marcan los pisos de galerías
        for z in (28.6, 34.0):
            e = sale(z)
            barrido(M, a0, a1, [(e - .1, z - .35), (e + .55, z - .2), (e + .55, z + .2), (e - .2, z + .35)], 'blanco', puntas=False)
        if M.det < 2:
            n = round((a1 - a0) * RADIO / (2.3 if M.det == 0 else 4.6))
            for k in range(n):
                a = a0 + (a1 - a0) * (k + .5) / n
                d = .3 / RADIO
                for s in (-1, 1):
                    M.cara([P(a + d * s, 5.3, 39.7), P(a + d * s, 7.2, 41.), P(a + d * s, 5.3, 41.)], 'blanco', (math.cos(a) * s, -math.sin(a) * s, 0), ao=[.6] * 3)
                curva(M, a - d, a + d, 5.4, 39.7, 7.2, 41., 'blanco', ao=(.6, .5))
    lados = [s * a for a in COSTILLAS for s in (-1, 1)]
    for a in lados:
        costilla(M, a, 1.7, 1.5, 39.6)
    # Galerías: una hilera de ventanas chicas entre costillas, prendidas de noche
    filas = [VERTEDOR + .012] + COSTILLAS
    for i in range(len(filas) - 1):
        for s in (-1, 1):
            a0, a1 = filas[i] + .012, filas[i + 1] - .012
            n = 4 if a1 - a0 > .06 else 3
            for k in range(n):
                a = s * (a0 + (a1 - a0) * (k + .5) / n)
                for z, h in ((36.1, 1.9), (30.6, 1.2)):
                    d, f = .55 / RADIO, .8 / RADIO
                    e0, e1 = sale(z), sale(z + h)
                    if M.det < 2:
                        curva(M, a - f, a + f, e0 + .12 + .2, z - .28, e1 + .12 - .1, z + h + .28, 'blanco')
                    curva(M, a - d, a + d, e0 + .2, z, e1 + .2, z + h, 'luz' if (k + i) % 3 == 0 else 'vidrio')
    # Colisión: talud, corona y pretiles
    M.rampas = []
    n = 24
    for k in range(n):
        a, b = -PUNTA - .03 + (2 * PUNTA + .06) * k / n, -PUNTA - .03 + (2 * PUNTA + .06) * (k + 1) / n
        m = abs(a + b) / 2
        for (e0, z0), (e1, z1) in ((CARA[0], (5.4, 39.6)), ((5.4, 39.6), (7.6, 41.2)), ((7.6, 41.2), (7.6, 43.5)), ((7.6, 43.5), (7.2, 43.5)),
                                   ((7.2, 43.5), (7.2, 42.4)), ((7.2, 42.4), (.4, 42.4)), ((.4, 42.4), (.4, 43.5)), ((.4, 43.5), (0, 43.5)), ((0, 43.5), (0, 26.))):
            M.rampas.append([P(a, e0, z0), P(b, e0, z0), P(b, e1, z1), P(a, e1, z1)])


def vertedor(M):
    """Tres vanos con compuertas de cobre. El agua corre por la rampa y pasa bajo la carretera"""
    a = VERTEDOR
    for (e0, z0), (e1, z1) in zip(CARA, CARA[1:-1] + [(6.0, UMBRAL)]):
        curva(M, -a, a, e0 - .5, z0, e1 - .5, z1, 'cortina_presa', man=(.8, .9), ao=(.6, .8))
    curva(M, -a, a, 5.5, UMBRAL, 3.4, UMBRAL + .25, 'cortina_presa', man=(.9, .9), ao=(.8, .6))
    curva(M, -a, a, 3.4, UMBRAL + .25, 0, UMBRAL - .6, 'cortina_presa', ao=(.5, .5))
    curva(M, -a, a, 0, 30., 0, UMBRAL - .6, 'cortina_presa', -1)
    # Puente de la corona sobre los vanos
    barrido(M, -a, a, [(0, 41.4), (0, 43.45), (.4, 43.45), (.4, 42.4)], 'blanco', -1)
    curva(M, -a, a, 7.2, 42.4, .4, 42.4, 'piso')
    curva(M, -a, a, 7.4, 41.4, 0, 41.4, 'cortina_presa', -1, ao=(.4, .4))
    barrido(M, -a, a, [(7.4, 41.4), (7.6, 41.5), (7.6, 43.45), (7.2, 43.45), (7.2, 42.4)], 'blanco')
    for k in (-1.5, -.5, .5, 1.5):
        c = k * a / 1.5
        costilla(M, c, 1.5, 1.7, 38.6)
        d = .85 / RADIO
        curva(M, c - d, c + d, 8.3, 36.5, 8.3, 44.2, 'blanco')
        curva(M, c - d, c + d, 8.3, 44.2, -1.2, 44.2, 'blanco')
        curva(M, c - d, c + d, -1.2, 34., -1.2, 44.2, 'blanco', -1)
        for s in (-1, 1):
            M.cara([P(c + d * s, 8.3, 36.5), P(c + d * s, 8.3, 44.2), P(c + d * s, -1.2, 44.2), P(c + d * s, -1.2, 34.)], 'cortina_presa', (math.cos(c) * s, -math.sin(c) * s, 0), ao=[.6, 1, 1, .6])
        x, y, _ = P(c, 7.6, 0)
        farol(M, x, y, 44.2, 1.4)
    for k in (-1, 0, 1):
        c, d = k * a / 1.5, a / 3 - .95 / RADIO
        # Compuerta radial a medio abrir, con sus costillas
        for (e0, z0), (e1, z1) in (((3.9, 39.7), (4.5, 40.6)), ((4.5, 40.6), (4.6, 41.4))):
            curva(M, c - d, c + d, e0, z0, e1, z1, 'cobre')
        if M.det == 0:
            for t in (-.7, -.35, 0, .35, .7):
                curva(M, c + d * t - .12 / RADIO, c + d * t + .12 / RADIO, 4.15, 39.65, 4.85, 41.4, 'cobre')
    # Pileta donde cae el agua antes de meterse bajo la calle
    caja(M, -14.6, 14.6, 1.6, 2.3, 23.2, 25.0, 'blanco')
    for s in (-1, 1):
        q0, q1 = sorted((s * 14.6, s * 13.9))
        caja(M, q0, q1, pie(14) + .2, 1.6, 23.2, 25.0, 'blanco')


def tomas(M):
    """Torres de toma dentro del lago: asoman sobre la corona"""
    for s in (-1, 1):
        a = .245 * s
        x, y, _ = P(a, -9., 0)
        M.torno((x, y, 0), [(3.1, 27.), (3.1, 43.6), (3.7, 44.0), (3.7, 44.6), (2.9, 44.6)], 20, 'blanco')
        M.torno((x, y, 0), [(2.8, 44.6), (2.8, 48.2)], 20, 'vidrio')
        for k in range(8 if M.det < 2 else 0):
            t = TAU * k / 8
            M.barra((x + 2.85 * math.cos(t), y + 2.85 * math.sin(t), 44.6), (x + 2.85 * math.cos(t), y + 2.85 * math.sin(t), 48.2), .16, 'blanco')
        M.torno((x, y, 0), [(3.6, 48.1), (3.7, 48.5), (3.0, 49.3), (1.2, 50.6), (.25, 51.2), (.12, 53.2), (0, 53.3)], 20, 'cobre')
        M.solidos.append(([(x + 3.2 * math.cos(TAU * k / 10), y + 3.2 * math.sin(TAU * k / 10)) for k in range(10)], 27., 48.5))
        d = 1. / RADIO
        curva(M, a - d, a + d, .4, 42.4, -6.4, 42.4, 'piso')
        curva(M, a - d, a + d, .4, 41.9, -6.4, 41.9, 'cortina_presa', -1, ao=(.5, .5))
        for t in (-1, 1):
            M.cara([P(a + d * t, .4, 41.9), P(a + d * t, -6.4, 41.9), P(a + d * t, -6.4, 43.3), P(a + d * t, .4, 43.3)], 'metal', (math.cos(a) * t, -math.sin(a) * t, 0))
            M.cara([P(a + d * t, .4, 41.9), P(a + d * t, -6.4, 41.9), P(a + d * t, -6.4, 43.3), P(a + d * t, .4, 43.3)], 'metal', (-math.cos(a) * t, math.sin(a) * t, 0))


def torres(M):
    for s in (-1, 1):
        q0, q1 = sorted((s * 53.2, s * 64.5))
        n0, n1 = -10.5, 4.4
        caja(M, q0, q1, n0, n1, 12., 25.2, 'piedra', .1)
        caja(M, q0 + .5, q1 - .5, n0, n1 - .5, 25.2, 44.0, 'cortina_presa', .1)
        caja(M, q0 + .1, q1 - .1, n0, n1 - .1, 40.4, 41.2, 'blanco', .06, solido=False)
        caja(M, q0 + 1.4, q1 - 1.4, n0 + 5.5, n1 - 1.4, 44.0, 49.4, 'blanco', .1)
        caja(M, q0 + 1.0, q1 - 1.0, n0 + 5.1, n1 - 1.0, 48.6, 49.4, 'blanco', .06, solido=False)
        techo_cobre(M, q0 + 1.4, q1 - 1.4, n0 + 5.5, n1 - 1.4, 49.4, 5.6)
        c = (q0 + q1) / 2
        # Estrías y ventana alta en la cara
        for u in (-3.6, -1.5, 1.5, 3.6):
            caja(M, c + u - .45, c + u + .45, n1 - .5, n1 - .05, 25.2, 40.4, 'blanco', .05, ('atras',), solido=False)
        for u in (-2.55, 0., 2.55):
            w = .75 if u else 1.05
            M.cara([(c + u - w, -(n1 - .46), 28.), (c + u + w, -(n1 - .46), 28.), (c + u + w, -(n1 - .46), 39.), (c + u - w, -(n1 - .46), 39.)], 'vidrio', (0, -1, 0))
            for z in (30.6, 33.4, 36.2):
                caja(M, c + u - w, c + u + w, n1 - .46, n1 - .34, z, z + .14, 'metal', 0, ('atras',), solido=False)
        for u in (-2.2, 0, 2.2):
            caja(M, c + u - .7, c + u + .7, n1 - 1.4, n1 - 1.36, 45., 48., 'luz', 0, ('atras',), solido=False)


# --------------------------------------------------------------------- plataforma y arcos
def plataforma(M):
    dq = (3., 6., 12.)[M.det]
    fin = 54.
    n = round(2 * fin / dq)
    for k in range(n):
        q0, q1 = -fin + 2 * fin * k / n, -fin + 2 * fin * (k + 1) / n
        # Patio de máquinas entre el muro y la calle; la calzada va en presa_mundo.gd
        M.cara([(q0, -min(5.7, pie(q0) - .3), CAMINO), (q1, -min(5.7, pie(q1) - .3), CAMINO), (q1, -5.7, CAMINO), (q0, -5.7, CAMINO)], 'cortina_presa', (0, 0, 1), ao=[.6, .6, 1, 1])
    for q0, q1, n0, n1 in ((-54, 54, 5.0, 5.9), (-54, 54, 16.1, 17.5)):
        caja(M, q0, q1, n0, n1, CAMINO - .1, CAMINO + .16, 'piso', .03, ('abajo',))
    M.solidos.append(([(-51, -17.9), (51, -17.9), (51, 9), (-51, 9)], CAMINO - 1.2, CAMINO + .02))
    # Pretil con pilares y faroles
    caja(M, -48.5, 48.5, 17.45, 17.85, CAMINO, CAMINO + 1.0, 'blanco', .05)
    if M.det < 2:
        for k in range(-4, 5):
            for q in ([k * 11.6 - 5.8] if k > -4 else []) + ([k * 11.6 + 5.8] if k == 4 else []):
                caja(M, q - .55, q + .55, 17.2, 18.1, CAMINO, CAMINO + 1.35, 'blanco', .06)
                farol(M, q, -17.65, CAMINO + 1.35, 4.2)
    if M.det < 2:
        # Defensa del lado del patio, con pasos
        for q0, q1 in ((-50, -39.5), (-13.5, 13.5), (39.5, 50)):
            for q in range(math.ceil(q0), int(q1) + 1, 3):
                caja(M, q - .09, q + .09, 5.05, 5.25, CAMINO, CAMINO + .95, 'metal', 0, solido=False)
            for z in (.5, .9):
                M.barra((q0, -5.15, CAMINO + z), (q1, -5.15, CAMINO + z), .05, 'metal')


def arcos(M):
    """Nueve arcos hacia la poza; por los tres del centro sale el agua"""
    paso, luz, arranque, fondo = 11.6, 8.8, 12.9, 5.
    r, z1 = luz / 2, 22.2
    seg = (14, 8, 6)[M.det]
    q0, q1 = -4.5 * paso, 4.5 * paso
    for k in range(-4, 5):
        c = k * paso
        arco = [(c + r * math.cos(math.pi - math.pi * i / seg), arranque + r * math.sin(math.pi - math.pi * i / seg)) for i in range(seg + 1)]
        # Frente sobre el arco
        for (a, za), (b, zb) in zip(arco, arco[1:]):
            M.cara([(a, -FRENTE, za), (b, -FRENTE, zb), (b, -FRENTE, z1), (a, -FRENTE, z1)], 'cortina_presa', (0, -1, 0), man=[.2, .2, .8, .8], ao=[.95, .95, .8, .8])
            m = Vector((c - (a + b) / 2, 0, arranque - (za + zb) / 2)).normalized()
            N = [Vector((c - t, 0, arranque - z)).normalized() for t, z in ((a, za), (b, zb), (b, zb), (a, za))]
            M.cara([(a, -FRENTE, za), (b, -FRENTE, zb), (b, -fondo, zb), (a, -fondo, za)], 'cortina_presa', m, ao=[.75, .75, .2, .2], nor=N)
            M.cara([(a, -fondo, za), (b, -fondo, zb), (b, -fondo, arranque), (a, -fondo, arranque)], 'cortina_presa', (0, -1, 0), ao=[.15] * 4)
        # Rosca del arco
        if M.det < 2:
            for (a, za), (b, zb) in zip(arco, arco[1:]):
                f = lambda t, z, e: (c + (t - c) * (1 + e / r), arranque + (z - arranque) * (1 + e / r))
                A, B = f(a, za, .9), f(b, zb, .9)
                M.cara([(a, -FRENTE - .3, za), (b, -FRENTE - .3, zb), (B[0], -FRENTE - .3, B[1]), (A[0], -FRENTE - .3, A[1])], 'blanco', (0, -1, 0))
                m = Vector((c - (a + b) / 2, 0, arranque - (za + zb) / 2))
                M.cara([(a, -FRENTE - .3, za), (b, -FRENTE - .3, zb), (b, -FRENTE, zb), (a, -FRENTE, za)], 'blanco', m, ao=[.7] * 4)
                M.cara([(A[0], -FRENTE - .3, A[1]), (B[0], -FRENTE - .3, B[1]), (B[0], -FRENTE, B[1]), (A[0], -FRENTE, A[1])], 'blanco', -m)
        M.cara([(c - r, -fondo, 2.), (c + r, -fondo, 2.), (c + r, -fondo, arranque), (c - r, -fondo, arranque)], 'cortina_presa', (0, -1, 0), ao=[.15] * 4)
        if abs(k) < 2:
            # Boca por donde sale el agua que pasó bajo la carretera
            caja(M, c - 3.6, c + 3.6, fondo, fondo + 3., 12.6, 13.2, 'blanco', .05, solido=False)
            M.cara([(c - 3.4, -fondo - .05, 13.2), (c + 3.4, -fondo - .05, 13.2), (c + 3.4, -fondo - .05, 16.), (c - 3.4, -fondo - .05, 16.)], 'negro', (0, -1, 0))
    for k in range(-5, 5):
        c = (k + .5) * paso
        w = (paso - luz) / 2
        caja(M, c - w, c + w, fondo, FRENTE, 1., arranque, 'cortina_presa', 0, ('arriba', 'abajo', 'atras'), ao=[.55, .55, 1, 1])
        M.cara([(c - w, -FRENTE, arranque), (c + w, -FRENTE, arranque), (c + w, -FRENTE, z1), (c - w, -FRENTE, z1)], 'cortina_presa', (0, -1, 0), man=[.2, .2, .8, .8])
        # Tajamar y pilastra
        caja(M, c - 1.75, c + 1.75, FRENTE - .2, FRENTE + 1.1, 1., 10.2, 'piedra', .12)
        caja(M, c - 1.05, c + 1.05, FRENTE - .2, FRENTE + .6, 10.2, 21.4, 'blanco', .08, solido=False)
        caja(M, c - 1.3, c + 1.3, FRENTE - .2, FRENTE + .85, 21.4, 22.2, 'cobre', .05, solido=False)
    # Cornisa corrida bajo el pretil
    caja(M, q0 - 1.4, q1 + 1.4, FRENTE - .6, FRENTE + .7, z1, 22.7, 'blanco', .05, solido=False)
    caja(M, q0 - 1.4, q1 + 1.4, FRENTE - .6, FRENTE + 1., 22.7, 23.3, 'blanco', .08, solido=False)
    M.solidos.append(([(q0, -FRENTE), (q1, -FRENTE), (q1, -fondo), (q0, -fondo)], 17.4, 22.2))
    # Machones de las orillas, que detienen la ladera
    for s in (-1, 1):
        a, b = sorted((s * 51.5, s * 60.5))
        caja(M, a, b, 17.2, 22.6, 1., 22.2, 'piedra', .14)
        caja(M, a - .3, b + .3, 17.2, 22.9, 22.2, 23.3, 'blanco', .08)
        caja(M, a, b, 22.1, 22.6, 23.3, 24.4, 'blanco', .06)


# --------------------------------------------------------------------- patio de máquinas
def casa_maquinas(M):
    q0, q1, n0, n1, z0, z1 = -38., -15.5, -7.5, 3.6, CAMINO, 30.2
    caja(M, q0, q1, n0, n1, z0 - .2, z0 + 1.1, 'piedra', .06)
    caja(M, q0 + .25, q1 - .25, n0, n1 - .25, z0 + 1.1, z1, 'blanco', .06)
    caja(M, q0 - .2, q1 + .2, n0, n1 + .2, z1, z1 + .55, 'blanco', .06, solido=False)
    # Bóveda de cobre a lo largo
    c, r, seg = -(n0 + n1) / 2 + .2, (n1 - n0) / 2 - .4, (12, 7, 4)[M.det]
    pt = lambda i: (c - r * math.cos(math.pi * i / seg), z1 + .55 + 2.7 * math.sin(math.pi * i / seg))
    for i in range(seg):
        (ya, za), (yb, zb) = pt(i), pt(i + 1)
        nn = lambda y, z: Vector((0, (y - c) / r / r, (z - z1 - .55) / 2.7 / 2.7)).normalized()
        M.cara([(q0 + .5, ya, za), (q1 - .5, ya, za), (q1 - .5, yb, zb), (q0 + .5, yb, zb)], 'cobre', nn((ya + yb) / 2, (za + zb) / 2), nor=[nn(ya, za), nn(ya, za), nn(yb, zb), nn(yb, zb)])
    for q, s in ((q0 + .5, -1), (q1 - .5, 1)):
        M.cara([(q, *pt(i)) for i in range(seg + 1)], 'blanco', (s, 0, 0))
    y = -(n1 - .25)
    n = 7
    w = (q1 - q0 - 1.6) / n
    for k in range(n):
        u = q0 + .8 + w * (k + .5)
        h = 4.6
        aro = [(u - 1.05, z0 + 1.5), (u - 1.05, z0 + h)] + [(u - 1.05 * math.cos(math.pi * i / 6), z0 + h + 1.05 * math.sin(math.pi * i / 6)) for i in range(1, 6)] + [(u + 1.05, z0 + h), (u + 1.05, z0 + 1.5)]
        M.cara([(a, y - .04, z) for a, z in aro], 'vidrio', (0, -1, 0))
        if k < n - 1:
            caja(M, u + w / 2 - .3, u + w / 2 + .3, n1 - .3, n1 + .08, z0 + 1.1, z1, 'blanco', .05, ('atras',), solido=False)
        if M.det == 0:
            for t in (-.35, .35):
                caja(M, u + t - .03, u + t + .03, n1 - .25, n1 - .15, z0 + 1.5, z0 + h + .95, 'metal', 0, ('atras',), solido=False)
            for z in (2.6, 3.7, 4.7):
                caja(M, u - 1.05, u + 1.05, n1 - .25, n1 - .15, z0 + z, z0 + z + .06, 'metal', 0, ('atras',), solido=False)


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
        q, n = 18.5 + k * 5.2, .2
        caja(M, q - 1.7, q + 1.7, n - 1.2, n + 1.2, CAMINO, CAMINO + .4, 'cortina_presa', .04)
        caja(M, q - 1.3, q + 1.3, n - .8, n + .8, CAMINO + .4, CAMINO + 2.9, 'metal', .06)
        if M.det == 0:
            for i in range(7):
                caja(M, q - 1.2 + i * .4 - .05, q - 1.2 + i * .4 + .05, n + .8, n + 1.15, CAMINO + .7, CAMINO + 2.6, 'metal', 0, ('atras',), solido=False)
        for i in (-.8, 0, .8):
            M.torno((q + i, -n, CAMINO + 2.9), [(.2, 0), (.09, .15), (.2, .3), (.09, .45), (.2, .6), (.07, .75), (.05, 1.2)], 8, 'blanco')
    # Contenedores, como en cualquier obra que nunca se acaba de recoger
    for q, n, z, mat, g in ((35.6, -.5, 0, 'tela_azul', 0), (35.9, -.5, 2.6, 'tela_ocre', 0), (42.3, 2.4, 0, 'teja', 0), (35.4, 2.4, 0, 'tela_gris', 0), (-43.5, 2.6, 0, 'teja', 0), (-43.2, 2.6, 2.6, 'tela_azul', 0)):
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
        for a in [s * t for t in (.155, .245, .335, .42) for s in (-1, 1)]:
            x, y, _ = P(a, 6.9, 0)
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
    json.dump({'presa': {'ancho': 130., 'fondo': 45., 'alto': round(alto, 2), 'oclusor': []}}, open(os.path.join(destino, 'catalogo.json'), 'w', encoding='utf-8'), indent=1)
    print(f'MODELO presa: {cuenta[0]} de cerca, {cuenta[1]} de lejos, {cuenta[2]} al fondo, {alto:.1f} m')


if __name__ == '__main__':
    main()
