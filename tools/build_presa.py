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
CORONA, LAGO, CAMINO, POZA = 130., 125., 34., -.9
RADIO, EJE_N, R_PIE, R_CARRIL, R_FRENTE = 320., 250., 294., 258., 250.
UMBRAL = 118.
FONDO = -7.  # hasta donde bajan pilas y machones, ya dentro del agua

FIN = .56  # medio ángulo del muro; sus orillas quedan dentro de la peña
VERTEDOR = .17
VANOS = 5
COSTILLAS = [.232, .294, .356, .418, .48]
# Perfil de la cara: (cuánto sale de la línea de la corona, cota)
CARA = [(26., 33.8), (18.5, 58.), (13., 82.), (8.8, 105.), (6.6, 121.)]
ARCOS, PASO = 9, .98 / 9


def P(a, e, z):
    r = RADIO - e
    return Vector((r * math.sin(a), r * math.cos(a) - EJE_N, z))


def L(a, r):
    """Marco local en el ángulo a y el radio r: u a lo largo, hacia el norte, y o hacia la cara"""
    s, c = math.sin(a), math.cos(a)
    return lambda u, o, z: Vector((r * s + u * c - o * s, r * c - EJE_N - u * s - o * c, z))


def sale(z):
    """Salida de la cara a la cota z"""
    for (e0, z0), (e1, z1) in zip(CARA, CARA[1:]):
        if z <= z1:
            return e0 + (e1 - e0) * (z - z0) / (z1 - z0)
    return CARA[-1][0]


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
    perfil = [(sale(z) + sobre, z) for _, z in CARA if z < z1 - 1] + [(sale(z1) + sobre * .7, z1)]
    dentro = [(e - sobre - 1.6, z) for e, z in perfil]
    for (e0, z0), (e1, z1b) in zip(perfil, perfil[1:]):
        curva(M, a - d, a + d, e0, z0, e1, z1b, mat, man=(.1, .5), ao=(.9, 1))
    for s in (-1, 1):
        for i in range(len(perfil) - 1):
            M.cara([P(a + d * s, *dentro[i]), P(a + d * s, *perfil[i]), P(a + d * s, *perfil[i + 1]), P(a + d * s, *dentro[i + 1])], mat,
                   (math.cos(a) * s, -math.sin(a) * s, 0), ao=[.5, .95, .95, .5])
    curva(M, a - d, a + d, perfil[-1][0], z1, dentro[-1][0], z1, mat)


def bloque(M, a0, a1, r0, r1, z0, z1, mat, sin=(), solido=True, ao=(1, 1)):
    """Bloque curvo entre dos ángulos y dos radios; r0 es la cara que ve a la ciudad"""
    e0, e1 = RADIO - r0, RADIO - r1
    if 'frente' not in sin:
        curva(M, a0, a1, e0, z0, e0, z1, mat, ao=ao)
    if 'atras' not in sin:
        curva(M, a0, a1, e1, z0, e1, z1, mat, -1, ao=ao)
    if 'arriba' not in sin:
        curva(M, a0, a1, e0, z1, e1, z1, mat)
    if 'lados' not in sin:
        for a, s in ((a0, -1), (a1, 1)):
            M.cara([P(a, e0, z0), P(a, e1, z0), P(a, e1, z1), P(a, e0, z1)], mat, (math.cos(a) * s, -math.sin(a) * s, 0), ao=[ao[0]] * 2 + [ao[1]] * 2)
    if solido:
        macizo(M, a0, a1, r0, r1, z0, z1)


def macizo(M, a0, a1, r0, r1, z0, z1):
    n = max(1, math.ceil((a1 - a0) * RADIO / 12))
    for k in range(n):
        a, b = a0 + (a1 - a0) * k / n, a0 + (a1 - a0) * (k + 1) / n
        M.solidos.append(([tuple(P(t, RADIO - r, 0)[:2]) for t, r in ((a, r0), (a, r1), (b, r1), (b, r0))][::-1], z0, z1))


def caja(M, f, u0, u1, o0, o1, z0, z1, mat, b=.06, sin=(), solido=True, ao=None):
    M.caja(f, ((u0 + u1) / 2, (o0 + o1) / 2, (z0 + z1) / 2), (u1 - u0, o1 - o0, z1 - z0), mat, b, sin, ao)
    if solido:
        M.solidos.append(([tuple(f(u, o, 0)[:2]) for u, o in ((u0, o0), (u0, o1), (u1, o1), (u1, o0))], z0, z1))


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


def techo_cobre(M, f, u, o, z, alto, vuelo=.5):
    """Remate en pirámide escalonada sobre el centro del marco"""
    u, o = u + vuelo, o + vuelo
    aro = lambda k, h: [f(-u * k, -o * k, h), f(u * k, -o * k, h), f(u * k, o * k, h), f(-u * k, o * k, h)]
    niveles = [(1, z), (1, z + alto * .1), (.86, z + alto * .16), (.12, z + alto)]
    M.cara(aro(1, z), 'cobre', (0, 0, -1), ao=[.5] * 4)
    c = f(0, 0, z)
    for (k0, h0), (k1, h1) in zip(niveles, niveles[1:]):
        A, B = aro(k0, h0), aro(k1, h1)
        for i in range(4):
            j = (i + 1) % 4
            m = (A[i] + A[j]) / 2 - c
            M.cara([A[i], A[j], B[j], B[i]], 'cobre', (m.x, m.y, .3))
    M.barra(f(0, 0, z + alto * .95), f(0, 0, z + alto + 2.6), .12, 'cobre')


# --------------------------------------------------------------------- muro
def muro(M):
    """La pared: casi lisa a propósito, para que se lea el tamaño y no los adornos"""
    m = len(CARA) - 1
    for a0, a1 in ((-FIN, -VERTEDOR), (VERTEDOR, FIN)):
        for i, ((e0, z0), (e1, z1)) in enumerate(zip(CARA, CARA[1:])):
            curva(M, a0, a1, e0, z0, e1, z1, 'cortina_presa', man=(.9 * i / m, .9 * (i + 1) / m), ao=(.7 if not i else 1, .75 if i == m - 1 else 1))
        # Cornisa de la corona, y la espalda que da al lago
        curva(M, a0, a1, 6.6, 121., 6.6, 125.5, 'cortina_presa', man=(.8, .8), ao=(.7, .45))
        barrido(M, a0, a1, [(6.6, 125.5), (11., 125.5), (11., 126.4), (11.6, 126.9), (11.6, 130.), (11.6, 131.2), (11., 131.2), (11., 130.)], 'blanco')
        curva(M, a0, a1, 11., 130., .6, 130., 'piso')
        barrido(M, a0, a1, [(0, 92.), (0, 131.2), (.6, 131.2), (.6, 130.)], 'cortina_presa', -1)
        # La cornisa sale en dos escalones y su sombra remata la pared
        barrido(M, a0, a1, [(6.6, 122.4), (8.6, 123.6), (8.6, 125.5)], 'cortina_presa')
    for a in [s * a for a in COSTILLAS for s in (-1, 1)]:
        costilla(M, a, 2.6, 1.8, 121.)
    # Estribos: la pared se engruesa donde se mete en la peña
    for s in (-1, 1):
        costilla(M, s * .548, 15., 4.5, 124.)
    # Galerías: ventanas de tamaño normal, que junto a la pared se ven como puntos
    filas = [VERTEDOR] + COSTILLAS
    for i in range(len(filas) - 1):
        for s in (-1, 1):
            a0, a1 = filas[i] + .01, filas[i + 1] - .01
            for k in range(4):
                a = s * (a0 + (a1 - a0) * (k + .5) / 4)
                for z in (68., 92., 113.):
                    d, f = .6 / RADIO, .9 / RADIO
                    e0, e1 = sale(z), sale(z + 1.7)
                    if M.det < 2:
                        curva(M, a - f, a + f, e0 + .25, z - .3, e1 + .2, z + 2., 'blanco')
                    curva(M, a - d, a + d, e0 + .36, z, e1 + .32, z + 1.7, 'luz' if (k + i + int(z)) % 3 == 0 else 'vidrio')
    # Colisión: talud, corona y pretiles
    perfil = CARA + [(6.6, 125.5), (11.6, 126.), (11.6, 131.2), (11., 131.2), (11., 130.), (.6, 130.), (.6, 131.2), (0, 131.2), (0, 90.)]
    n = 36
    for k in range(n):
        a, b = -FIN + 2 * FIN * k / n, -FIN + 2 * FIN * (k + 1) / n
        for (e0, z0), (e1, z1) in zip(perfil, perfil[1:]):
            M.rampas.append([P(a, e0, z0), P(b, e0, z0), P(b, e1, z1), P(a, e1, z1)])


def vertedor(M):
    """Cinco vanos con compuertas de cobre. El agua cae casi 90 m por la rampa y pasa bajo la carretera"""
    a = VERTEDOR
    rampa = [(e - 1.4, z) for e, z in CARA[:-1]] + [(5.9, UMBRAL)]
    for (e0, z0), (e1, z1) in zip(rampa, rampa[1:]):
        curva(M, -a, a, e0, z0, e1, z1, 'cortina_presa', man=(.8, .9), ao=(.6, .8))
    curva(M, -a, a, 5.9, UMBRAL, 3.4, UMBRAL + .4, 'cortina_presa', man=(.9, .9), ao=(.8, .6))
    curva(M, -a, a, 3.4, UMBRAL + .4, 0, UMBRAL - 1., 'cortina_presa', ao=(.5, .5))
    curva(M, -a, a, 0, 92., 0, UMBRAL - 1., 'cortina_presa', -1)
    # Puente de la corona sobre los vanos
    barrido(M, -a, a, [(0, 127.4), (0, 131.2), (.6, 131.2), (.6, 130.)], 'blanco', -1)
    curva(M, -a, a, 11., 130., .6, 130., 'piso')
    curva(M, -a, a, 11.4, 127.4, 0, 127.4, 'cortina_presa', -1, ao=(.4, .4))
    barrido(M, -a, a, [(11.4, 127.4), (11.6, 127.6), (11.6, 131.2), (11., 131.2), (11., 130.)], 'blanco')
    for k in range(VANOS + 1):
        c = -a + 2 * a * k / VANOS
        costilla(M, c, 2.4, 1.6, 117.)
        d = 1.3 / RADIO
        bloque(M, c - d, c + d, RADIO - 13., RADIO + 3., 113., 133., 'blanco', solido=False)
        x, y, _ = P(c, 12., 0)
        farol(M, x, y, 133., 2.4)
    for k in range(VANOS):
        c, d = -a + 2 * a * (k + .5) / VANOS, a / VANOS - 1.3 / RADIO
        # Compuerta radial a medio abrir, con sus costillas
        for (e0, z0), (e1, z1) in (((4., 121.), (5.6, 124.)), ((5.6, 124.), (5.9, 127.4))):
            curva(M, c - d, c + d, e0, z0, e1, z1, 'cobre')
        if M.det == 0:
            for t in (-.8, -.53, -.27, 0, .27, .53, .8):
                curva(M, c + d * t - .16 / RADIO, c + d * t + .16 / RADIO, 4.4, 121., 6.3, 127.4, 'cobre')
    # Pileta donde cae el agua antes de meterse bajo la calle
    bloque(M, -.185, .185, 268., 269., CAMINO - .2, CAMINO + 2.2, 'blanco')
    for s in (-1, 1):
        a0, a1 = sorted((s * .185, s * .181))
        bloque(M, a0, a1, 269., 296., CAMINO - .2, CAMINO + 2.2, 'blanco')


def tomas(M):
    """Torres de toma dentro del lago: asoman sobre la corona"""
    for s in (-1, 1):
        a = .262 * s
        x, y, _ = P(a, -18., 0)
        M.torno((x, y, 0), [(8., 92.), (8., 132.), (9.4, 133.), (9.4, 134.6), (7.4, 134.6)], 24, 'blanco')
        M.torno((x, y, 0), [(6.8, 134.6), (6.8, 144.)], 24, 'vidrio')
        for k in range(14 if M.det < 2 else 0):
            t = TAU * k / 14
            M.barra((x + 7. * math.cos(t), y + 7. * math.sin(t), 134.6), (x + 7. * math.cos(t), y + 7. * math.sin(t), 144.), .3, 'blanco')
        M.torno((x, y, 0), [(9., 143.6), (9.3, 144.6), (7.8, 147.4), (4., 151.4), (.9, 153.4), (.3, 158.), (0, 158.4)], 24, 'cobre')
        M.solidos.append(([(x + 8.2 * math.cos(TAU * k / 12), y + 8.2 * math.sin(TAU * k / 12)) for k in range(12)], 92., 145.))
        bloque(M, a - 1.8 / RADIO, a + 1.8 / RADIO, RADIO - .6, RADIO + 11., 128.8, 130., 'cortina_presa', ('lados',))
        for t in (-1, 1):
            b = a + 1.7 * t / RADIO
            bloque(M, b - .1 / RADIO, b + .1 / RADIO, RADIO, RADIO + 11., 130., 131.2, 'metal')


def garitas(M):
    """Dos casetas en las puntas de la corona"""
    for s in (-1, 1):
        f = L(s * .53, RADIO - 5.5)
        caja(M, f, -6., 6., -7.5, 6.5, 122., 142., 'blanco', .15)
        caja(M, f, -6.6, 6.6, -8.1, 7.1, 140.4, 142.2, 'blanco', .1, solido=False)
        for u in (-3.4, 0, 3.4):
            M.cara([f(u - .9, 6.55, 132.4), f(u + .9, 6.55, 132.4), f(u + .9, 6.55, 138.6), f(u - .9, 6.55, 138.6)], 'luz', f(0, 1, 0) - f(0, 0, 0))
        techo_cobre(M, L(s * .53, RADIO - 5.), 6., 7., 142.2, 9., 1.2)


# --------------------------------------------------------------------- plataforma y arcos
def plataforma(M):
    e = lambda r: RADIO - r
    # Patio de máquinas entre el muro y la calle; la calzada va en presa_mundo.gd
    curva(M, -.5, .5, e(263.2), CAMINO, e(296.), CAMINO, 'cortina_presa', ao=(1, .6))
    # Pasando la losa la carretera se abre y empieza a bajar: ahí el patio se hace a un lado
    for a0, a1 in ((-.527, -.5), (.5, .527)):
        curva(M, a0, a1, e(268.), CAMINO, e(296.), CAMINO, 'cortina_presa', ao=(1, .6))
        macizo(M, a0, a1, 268., 297., CAMINO - 1.6, CAMINO + .02)
    for r0, r1, t in ((263., 264.6, .5), (249.8, 253., .5)):
        bloque(M, -t, t, r0, r1, CAMINO - .1, CAMINO + .16, 'piso', solido=False)
    macizo(M, -.5, .5, 249.6, 297., CAMINO - 1.6, CAMINO + .02)
    # Pretil con pilares y faroles
    bloque(M, -.5, .5, 249.6, 250.1, CAMINO, CAMINO + 1.1, 'blanco')
    if M.det < 2:
        for k in range(18):
            a = (k - 8.5) * PASO / 2
            f = L(a, 250.)
            caja(M, f, -.6, .6, -.5, .6, CAMINO, CAMINO + 1.5, 'blanco', .06)
            x, y, _ = f(0, 0, 0)
            farol(M, x, y, CAMINO + 1.5, 4.6)
        # Defensa del lado del patio, con pasos
        for a0, a1 in ((-.47, -.4), (-.31, -.215), (-.18, .18), (.215, .3), (.33, .42)):
            n = round((a1 - a0) * 264 / 4)
            for k in range(n):
                p, q = P(a0 + (a1 - a0) * k / n, e(264.4), CAMINO), P(a0 + (a1 - a0) * (k + 1) / n, e(264.4), CAMINO)
                M.barra(p, p + Vector((0, 0, 1)), .07, 'metal')
                for z in (.5, .95):
                    M.barra(p + Vector((0, 0, z)), q + Vector((0, 0, z)), .05, 'metal')


def arcos(M):
    """Nueve arcos de 20 m de claro sobre la poza; por los cinco del centro sale el agua"""
    luz, arranque, fondo, z1 = 20., 17.5, 268., 32.
    r = luz / 2
    seg = (20, 12, 8)[M.det]
    F = RADIO - R_FRENTE
    B = RADIO - fondo
    for k in range(-(ARCOS // 2), ARCOS // 2 + 1):
        c = k * PASO
        A = lambda t: c + t / R_FRENTE
        hacia = Vector((-math.sin(c), -math.cos(c), 0))
        lado = Vector((math.cos(c), -math.sin(c), 0))
        arco = [(-r * math.cos(math.pi * i / seg), r * math.sin(math.pi * i / seg)) for i in range(seg + 1)]
        for (a, za), (b, zb) in zip(arco, arco[1:]):
            M.cara([P(A(a), F, arranque + za), P(A(b), F, arranque + zb), P(A(b), F, z1), P(A(a), F, z1)], 'cortina_presa', hacia, man=[.2, .2, .8, .8], ao=[.95, .95, .8, .8])
            N = [-(lado * t + Vector((0, 0, z))).normalized() for t, z in ((a, za), (b, zb), (b, zb), (a, za))]
            M.cara([P(A(a), F, arranque + za), P(A(b), F, arranque + zb), P(A(b), B, arranque + zb), P(A(a), B, arranque + za)], 'cortina_presa', N[0] + N[1], ao=[.75, .75, .25, .25], nor=N)
            M.cara([P(A(a), B, arranque + za), P(A(b), B, arranque + zb), P(A(b), B, arranque), P(A(a), B, arranque)], 'cortina_presa', hacia, ao=[.3] * 4)
            # Rosca del arco
            if M.det < 2:
                g, h = 1 + 1.7 / r, F + .55
                M.cara([P(A(a), h, arranque + za), P(A(b), h, arranque + zb), P(A(b * g), h, arranque + zb * g), P(A(a * g), h, arranque + za * g)], 'blanco', hacia)
                M.cara([P(A(a), h, arranque + za), P(A(b), h, arranque + zb), P(A(b), F, arranque + zb), P(A(a), F, arranque + za)], 'blanco', N[0] + N[1], ao=[.7] * 4)
                M.cara([P(A(a * g), h, arranque + za * g), P(A(b * g), h, arranque + zb * g), P(A(b * g), F, arranque + zb * g), P(A(a * g), F, arranque + za * g)], 'blanco', -(N[0] + N[1]))
        M.cara([P(A(-r), B, FONDO), P(A(r), B, FONDO), P(A(r), B, arranque), P(A(-r), B, arranque)], 'cortina_presa', hacia, ao=[.35, .35, .3, .3])
        if abs(k) < 3:
            # Boca por donde sale el agua que pasó bajo la carretera
            f = L(c, fondo)
            caja(M, f, -8., 8., 0, 4., 17.4, 18.8, 'blanco', .08, solido=False)
            M.cara([f(-7.6, .06, 18.8), f(7.6, .06, 18.8), f(7.6, .06, 24.), f(-7.6, .06, 24.)], 'negro', hacia)
        elif M.det < 2:
            # Ventanas de la galería baja
            f = L(c, fondo)
            for u in (-6., -2., 2., 6.):
                for z in (6., 13.):
                    M.cara([f(u - .7, .06, z), f(u + .7, .06, z), f(u + .7, .06, z + 2.), f(u - .7, .06, z + 2.)], 'luz', hacia)
    w = (PASO - luz / R_FRENTE) / 2
    for k in range(ARCOS + 1):
        c = (k - ARCOS / 2) * PASO
        bloque(M, c - w, c + w, R_FRENTE, fondo, FONDO, arranque, 'cortina_presa', ('arriba', 'atras'), ao=(.6, 1))
        curva(M, c - w, c + w, F, arranque, F, z1, 'cortina_presa', man=(.2, .8))
        # Tajamar escalonado y pilastra que sube hasta el pretil
        f = L(c, R_FRENTE)
        caja(M, f, -5., 5., -6., 3.4, FONDO, 2.6, 'piedra', .2)
        caja(M, f, -4.3, 4.3, -3., 2.2, 2.6, 7.5, 'piedra', .2)
        caja(M, f, -1.7, 1.7, -.2, 1.1, 7.5, 31., 'blanco', .1, ('atras',), solido=False)
        caja(M, f, -2.1, 2.1, -.2, 1.5, 30.6, 32.2, 'cobre', .08, ('atras',), solido=False)
    # Cornisa corrida bajo el pretil
    t = .5
    barrido(M, -t, t, [(F, 31.8), (F + .9, 31.9), (F + .9, 32.8), (F + 1.6, 33.), (F + 1.6, 34.), (F, 34.05)], 'blanco')
    macizo(M, -.49, .49, R_FRENTE, fondo, 28.5, 32.5)
    macizo(M, -.49, .49, fondo, fondo + 2., FONDO, 32.5)
    # Machones de las orillas, que detienen la ladera
    for s in (-1, 1):
        a0, a1 = sorted((s * .487, s * .528))
        bloque(M, a0, a1, 246.5, 262., FONDO, 32.4, 'piedra', ('atras',))
        a0, a1 = sorted((s * .484, s * .531))
        bloque(M, a0, a1, 245.8, 252.4, 32.4, 33.9, 'blanco', solido=False)
        a0, a1 = sorted((s * .5, s * .53))
        bloque(M, a0, a1, 246.4, 247.2, 33.9, 35.1, 'blanco')


# --------------------------------------------------------------------- patio de máquinas
def casa_maquinas(M):
    """Casa de máquinas de 66 m. Junto a la pared se ve como un juguete, y esa es la idea"""
    f = L(-.335, 279.)
    hacia = f(0, 1, 0) - f(0, 0, 0)
    h, o0, o1, z0, z1 = 33., -10., 10., CAMINO, 50.
    caja(M, f, -h, h, o0, o1, z0 - .2, z0 + 1.6, 'piedra', .08)
    caja(M, f, -h + .4, h - .4, o0, o1 - .4, z0 + 1.6, z1, 'blanco', .08)
    caja(M, f, -h - .3, h + .3, o0, o1 + .3, z1, z1 + 1.1, 'blanco', .08, solido=False)
    caja(M, f, -h + .2, h - .2, o0, o1, 44.4, 45., 'cobre', .05, solido=False)
    # Bóveda de cobre a lo largo
    alto, seg = 5., (14, 8, 5)[M.det]
    c, r = (o0 + o1) / 2, (o1 - o0) / 2 - .5
    pt = lambda i: (c - r * math.cos(math.pi * i / seg), z1 + 1.1 + alto * math.sin(math.pi * i / seg))
    nn = lambda o, z: (hacia * ((o - c) / r / r) + Vector((0, 0, (z - z1 - 1.1) / alto / alto))).normalized()
    for i in range(seg):
        (oa, za), (ob, zb) = pt(i), pt(i + 1)
        M.cara([f(-h + .5, oa, za), f(h - .5, oa, za), f(h - .5, ob, zb), f(-h + .5, ob, zb)], 'cobre', nn((oa + ob) / 2, (za + zb) / 2), nor=[nn(oa, za), nn(oa, za), nn(ob, zb), nn(ob, zb)])
    for u, s in ((-h + .5, -1), (h - .5, 1)):
        M.cara([f(u, *pt(i)) for i in range(seg + 1)], 'blanco', (f(1, 0, 0) - f(0, 0, 0)) * s)
    n = 13
    w = (2 * h - 2.) / n
    for k in range(n):
        u, a0 = -h + 1. + w * (k + .5), 1.4
        aro = [(u - a0, z0 + 2.4), (u - a0, z0 + 7.4)] + [(u - a0 * math.cos(math.pi * i / 6), z0 + 7.4 + a0 * math.sin(math.pi * i / 6)) for i in range(1, 6)] + [(u + a0, z0 + 7.4), (u + a0, z0 + 2.4)]
        M.cara([f(a, o1 - .36, z) for a, z in aro], 'vidrio', hacia)
        M.cara([f(u - a0, o1 - .36, 46.2), f(u + a0, o1 - .36, 46.2), f(u + a0, o1 - .36, 48.6), f(u - a0, o1 - .36, 48.6)], 'luz' if k % 3 else 'vidrio', hacia)
        if k < n - 1:
            caja(M, f, u + w / 2 - .4, u + w / 2 + .4, o1 - .5, o1 + .15, z0 + 1.6, z1, 'blanco', .06, ('atras',), solido=False)
        if M.det == 0:
            for t in (-.47, .47):
                caja(M, f, u + t - .04, u + t + .04, o1 - .4, o1 - .28, z0 + 2.4, z0 + 8.6, 'metal', 0, ('atras',), solido=False)
            for z in (4., 5.6, 7.2):
                caja(M, f, u - a0, u + a0, o1 - .4, o1 - .28, z0 + z, z0 + z + .08, 'metal', 0, ('atras',), solido=False)


def contenedor(M, f, u, o, z, mat, giro=0):
    """Caja de 6 m con sus costillas"""
    a, b = (3.05, 1.22) if not giro else (1.22, 3.05)
    caja(M, f, u - a, u + a, o - b, o + b, z, z + 2.6, mat, .03)
    if M.det or giro:
        return
    for k in range(-9, 10):
        caja(M, f, u + k * .3 - .07, u + k * .3 + .07, o + b, o + b + .05, z + .2, z + 2.4, mat, 0, ('atras',), solido=False)


def patio(M):
    # Transformadores con aletas y aisladores, entre la casa de máquinas y la pileta
    for k in range(4):
        f = L(-.468 + k * .021, 276.)
        caja(M, f, -1.9, 1.9, -1.4, 1.4, CAMINO, CAMINO + .4, 'cortina_presa', .04)
        caja(M, f, -1.5, 1.5, -1., 1., CAMINO + .4, CAMINO + 3.4, 'metal', .06)
        if M.det == 0:
            for i in range(7):
                caja(M, f, -1.25 + i * .4, -1.15 + i * .4, 1., 1.4, CAMINO + .7, CAMINO + 3., 'metal', 0, ('atras',), solido=False)
        for i in (-.9, 0, .9):
            x, y, _ = f(i, 0, 0)
            M.torno((x, y, CAMINO + 3.4), [(.2, 0), (.09, .15), (.2, .3), (.09, .45), (.2, .6), (.07, .75), (.05, 1.4)], 8, 'blanco')
    # Contenedores apilados, como en cualquier obra que nunca se acaba de recoger
    tonos = ['teja', 'tela_azul', 'tela_ocre', 'tela_gris']
    n = 0
    for a, r, pisos in ((.212, 284., 2), (.212, 280.6, 1), (.237, 284., 3), (.237, 280.6, 2), (.262, 284., 2), (.262, 270., 1), (.287, 284., 3), (.287, 280.6, 3),
                        (.312, 284., 1), (.312, 280.6, 2), (.4, 284., 2), (.4, 280.6, 1), (.425, 284., 3), (.425, 270.4, 1), (.45, 284., 2), (.45, 280.6, 2), (.475, 270.4, 1)):
        for k in range(pisos):
            contenedor(M, L(a, r), (n % 3 - 1) * .2, 0, CAMINO + 2.6 * k, tonos[(n * 7 + k * 3) % 4])
            n += 1
    # Grúa pórtico de cobre a mitad del patio
    f = L(.356, 279.)
    for u in (-7., 7.):
        for o in (-8., 8.):
            caja(M, f, u - .5, u + .5, o - .5, o + .5, CAMINO, CAMINO + 15., 'cobre', .05)
        caja(M, f, u - .6, u + .6, -8.5, 8.5, CAMINO, CAMINO + 1., 'metal', .05, solido=False)
        caja(M, f, u - .6, u + .6, -10., 12., CAMINO + 14., CAMINO + 15.6, 'cobre', .05, solido=False)
    caja(M, f, -7.5, 7.5, 1., 2.4, CAMINO + 15.4, CAMINO + 16.8, 'cobre', .05, solido=False)
    caja(M, f, -2., 2., .2, 3.2, CAMINO + 16.4, CAMINO + 18.6, 'blanco', .08, solido=False)
    M.barra(f(0, 1.7, CAMINO + 15.4), f(0, 1.7, CAMINO + 6.), .08, 'metal')
    contenedor(M, f, 0, 1.7, CAMINO + 3.4, 'tela_azul')


def presa(M, r):
    M.rampas = []
    muro(M)
    vertedor(M)
    tomas(M)
    garitas(M)
    plataforma(M)
    arcos(M)
    casa_maquinas(M)
    patio(M)
    if M.det < 2:
        for a in [s * t for t in (.2, .263, .325, .387, .449, .5) for s in (-1, 1)]:
            x, y, _ = P(a, 10.4, 0)
            farol(M, x, y, CORONA, 5.)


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
    json.dump({'presa': {'ancho': 350., 'fondo': 120., 'alto': round(alto, 2), 'oclusor': []}}, open(os.path.join(destino, 'catalogo.json'), 'w', encoding='utf-8'), indent=1)
    print(f'MODELO presa: {cuenta[0]} de cerca, {cuenta[1]} de lejos, {cuenta[2]} al fondo, {alto:.1f} m')


if __name__ == '__main__':
    main()
