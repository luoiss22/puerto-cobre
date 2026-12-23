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
CORONA, LAGO, CAMINO, POZA = 260., 250., 34., -.9
RADIO, EJE_N, R_PIE, R_CARRIL, R_FRENTE = 640., 532., 588., 540., 532.
UMBRAL = 233.
R_CORONA = 645.  # eje de la calle de arriba
# Pasarelas del lago: ángulo de donde salen y centro (q, n) de su caseta, a medio lago
PASARELAS = [(-.43, (-200., -410.)), (-.157, (-88., -445.)), (.157, (88., -445.)), (.43, (200., -410.))]
# Explanada del norte, donde los coches dan la vuelta
PLAZA, R_PLAZA = .592, (619., 671.)
# Elevadores de coches: ángulo de su eje y medio ancho del puente que los une con la corona
ELEVADOR, MEDIO_PUENTE = .478, 5.2
PASOS = [(s * ELEVADOR - MEDIO_PUENTE / 621., s * ELEVADOR + MEDIO_PUENTE / 621.) for s in (-1, 1)]
ESPALDA = -30.  # la corona mide casi 50 m de ancho
FONDO = -7.  # hasta donde bajan pilas y machones, ya dentro del agua

FIN = .56  # medio ángulo del muro; sus orillas quedan dentro de la peña
VERTEDOR = .34
VANOS = 13
COSTILLAS = [.376, .412, .448, .484, .52]
# Perfil de la cara: (cuánto sale de la línea de la corona, cota)
CARA = [(52., 33.8), (39., 74.), (28., 116.), (19., 166.), (13.6, 212.), (11.6, 243.)]
ARCOS, PASO = 13, .98 / 13


def P(a, e, z):
    r = RADIO - e
    return Vector((r * math.sin(a), r * math.cos(a) - EJE_N, z))


def L(a, r):
    """Marco local en el ángulo a y el radio r: u a lo largo, hacia el norte, y o hacia la cara"""
    s, c = math.sin(a), math.cos(a)
    return lambda u, o, z: Vector((r * s + u * c - o * s, r * c - EJE_N - u * s - o * c, z))


def pasarela(a, fin):
    """Marco con origen en la caseta y o hacia la corona, igual de zurdo que L(), y el largo hasta la corona"""
    x0, y0, _ = P(a, RADIO - 669., 0)
    x, y = fin[0], -fin[1]
    largo = math.hypot(x0 - x, y0 - y)
    ox, oy = (x0 - x) / largo, (y0 - y) / largo
    return (lambda u, o, z: Vector((x - u * oy + o * ox, y + u * ox + o * oy, z))), largo


def orilla(f, largo, u, r):
    """Dónde cruza el costado u de la pasarela el arco de radio r"""
    o = largo - 20.
    while math.hypot(f(u, o, 0).x, f(u, o, 0).y + EJE_N) > r:
        o += .02
    return o


def sale(z):
    """Salida de la cara a la cota z"""
    for (e0, z0), (e1, z1) in zip(CARA, CARA[1:]):
        if z <= z1:
            return e0 + (e1 - e0) * (z - z0) / (z1 - z0)
    return CARA[-1][0]


def curva(M, a0, a1, e0, z0, e1, z1, mat, afuera=1, man=(0, 0), ao=(1, 1), corre=0.):
    """Franja del muro entre dos puntos del perfil, con normal suave. `afuera` dice de qué lado se ve"""
    n = max(1, round(abs(a1 - a0) * RADIO / (6., 13., 27.)[M.det]))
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
        # Cornisa de la corona en dos escalones, y la espalda que da al lago
        curva(M, a0, a1, 11.6, 243., 11.6, 251.5, 'cortina_presa', man=(.8, .8), ao=(.7, .45))
        barrido(M, a0, a1, [(11.6, 245.), (15.4, 247.6), (15.4, 251.5)], 'cortina_presa')
        barrido(M, a0, a1, [(11.6, 251.5), (19., 251.5), (19., 253.2), (20.2, 254.2), (20.2, 260.)], 'blanco')
        p0, p1 = PASOS[0 if a0 < 0 else 1]
        for b0, b1 in ((a0, p0), (p1, a1)):
            barrido(M, b0, b1, [(20.2, 260.), (20.2, 261.3), (19.4, 261.3), (19.4, 260.)], 'blanco')
        curva(M, p0, p1, 20.2, 260., 19.4, 260., 'piso')
        if M.det == 0:
            curva(M, a0, a1, 19.4, 260., ESPALDA + .8, 260., 'piso')
        else:
            # De lejos el piso se hunde bajo el asfalto: a 3 cm uno del otro parpadean
            for e0, e1, z in ((19.4, RADIO - R_CORONA + 10., 260.), (RADIO - R_CORONA + 10., RADIO - R_CORONA - 10., 258.6), (RADIO - R_CORONA - 10., ESPALDA + .8, 260.)):
                curva(M, a0, a1, e0, z, e1, z, 'piso')
        barrido(M, a0, a1, [(ESPALDA, 190.), (ESPALDA, 260.)], 'cortina_presa', -1)
    # Tapas de las puntas, por si la peña no las cubre
    canto = CARA + [(11.6, 251.5), (20.2, 253.), (20.2, 259.9)]
    for s in (-1, 1):
        for (e0, z0), (e1, z1) in zip(canto, canto[1:]):
            M.cara([P(s * FIN, e0, z0), P(s * FIN, e1, z1), P(s * FIN, ESPALDA, z1), P(s * FIN, ESPALDA, z0)], 'cortina_presa', (math.cos(FIN) * s, -math.sin(FIN), 0))
    for a in [s * a for a in COSTILLAS for s in (-1, 1)]:
        costilla(M, a, 3.4, 2.4, 243.)
    # Estribos: la pared se engruesa donde se mete en la peña
    for s in (-1, 1):
        costilla(M, s * .546, 36., 12., 251.)
    # Galerías: ventanas de tamaño normal, que junto a la pared se ven como puntos
    filas = [VERTEDOR] + COSTILLAS
    for i in range(len(filas) - 1):
        for s in (-1, 1):
            a0, a1 = filas[i] + .01, filas[i + 1] - .01
            for k in range(3):
                a = s * (a0 + (a1 - a0) * (k + .5) / 3)
                for z in (62., 90., 118., 146., 174., 202., 230.):
                    d, f = .8 / RADIO, 1.2 / RADIO
                    e0, e1 = sale(z), sale(z + 2.3)
                    if M.det < 2:
                        curva(M, a - f, a + f, e0 + .3, z - .4, e1 + .25, z + 2.7, 'blanco')
                    curva(M, a - d, a + d, e0 + .42, z, e1 + .38, z + 2.3, 'luz' if (k + i + int(z)) % 3 == 0 else 'vidrio')
    # Colisión: talud, corona y pretiles
    perfil = CARA + [(11.6, 251.5), (20.2, 252.), (20.2, 261.3), (19.4, 261.3), (19.4, 260.), (ESPALDA, 260.), (ESPALDA, 188.)]
    libre = CARA + [(11.6, 251.5), (20.2, 252.), (20.2, 260.), (ESPALDA, 260.), (ESPALDA, 188.)]
    n = 64
    cortes = sorted([-FIN + 2 * FIN * k / n for k in range(n + 1)] + [a for p in PASOS for a in p])
    for a, b in zip(cortes, cortes[1:]):
        paso = any(p0 - 1e-6 <= a and b <= p1 + 1e-6 for p0, p1 in PASOS)
        for (e0, z0), (e1, z1) in zip(libre if paso else perfil, (libre if paso else perfil)[1:]):
            M.rampas.append([P(a, e0, z0), P(b, e0, z0), P(b, e1, z1), P(a, e1, z1)])


def vertedor(M):
    """Trece vanos con compuertas de cobre. El agua cae 195 m por la rampa y pasa bajo la carretera"""
    a = VERTEDOR
    rampa = [(e - 2.4, z) for e, z in CARA[:-1]] + [(10.4, UMBRAL)]
    for (e0, z0), (e1, z1) in zip(rampa, rampa[1:]):
        curva(M, -a, a, e0, z0, e1, z1, 'cortina_presa', man=(.8, .9), ao=(.6, .8))
    curva(M, -a, a, 10.4, UMBRAL, 6., UMBRAL + .8, 'cortina_presa', man=(.9, .9), ao=(.8, .6))
    curva(M, -a, a, 6., UMBRAL + .8, ESPALDA, UMBRAL - 2., 'cortina_presa', ao=(.5, .5))
    curva(M, -a, a, ESPALDA, 190., ESPALDA, UMBRAL - 2., 'cortina_presa', -1)
    # Puente de la corona sobre los vanos
    barrido(M, -a, a, [(ESPALDA, 254.5), (ESPALDA, 260.)], 'blanco', -1)
    curva(M, -a, a, 19.4, 260., ESPALDA + .8, 260., 'piso')
    curva(M, -a, a, 20., 254.5, ESPALDA, 254.5, 'cortina_presa', -1, ao=(.4, .4))
    barrido(M, -a, a, [(20., 254.5), (20.2, 254.8), (20.2, 261.3), (19.4, 261.3), (19.4, 260.)], 'blanco')
    for k in range(VANOS + 1):
        c = -a + 2 * a * k / VANOS
        costilla(M, c, 4., 3., 232.)
        d = 2.2 / RADIO
        bloque(M, c - d, c + d, RADIO - 23., RADIO + 37., 226., 259.6, 'blanco', solido=False)
        # Remates: del lado de la ciudad con su tapa de cobre; del lago, a la altura del pretil
        bloque(M, c - d, c + d, RADIO - 23.5, RADIO - 19.2, 258., 264.6, 'blanco')
        bloque(M, c - d * 1.25, c + d * 1.25, RADIO - 24., RADIO - 18.7, 264.6, 265.2, 'cobre', solido=False)
        bloque(M, c - d, c + d, RADIO + 29.2, RADIO + 37., 258., 261.5, 'blanco')
    for k in range(VANOS):
        c, d = -a + 2 * a * (k + .5) / VANOS, a / VANOS - 2.2 / RADIO
        # Compuerta radial a medio abrir, con sus costillas
        for (e0, z0), (e1, z1) in (((7., 239.), (9.8, 246.)), ((9.8, 246.), (10.4, 254.5))):
            curva(M, c - d, c + d, e0, z0, e1, z1, 'cobre')
        if M.det < 2:
            for t in (-.84, -.6, -.36, -.12, .12, .36, .6, .84):
                curva(M, c + d * t - .25 / RADIO, c + d * t + .25 / RADIO, 7.6, 239., 11., 254.5, 'cobre')
    # Pileta donde cae el agua antes de meterse bajo la calle
    bloque(M, -.348, .348, 552., 553.4, CAMINO - .2, CAMINO + 2.6, 'blanco')
    for s in (-1, 1):
        a0, a1 = sorted((s * .348, s * .3458))
        bloque(M, a0, a1, 553.4, 594., CAMINO - .2, CAMINO + 2.6, 'blanco')


def tuberias(M):
    """Tubos gemelos que bajan por la cara, entre las costillas de los lados, con abrazaderas"""
    for s in (-1, 1):
        for t in (.388, .4, .46, .472):
            puntos = [P(s * t, e + 1.7, z) for e, z in CARA if z > 60]
            puntos = [P(s * t, sale(47.) + 1.7, 47.)] + puntos
            for a, b in zip(puntos, puntos[1:]):
                M.barra(a, b, 1.15, 'cobre', 8 if not M.det else 5)
            if M.det < 2:
                for z in range(60, 240, 18):
                    f = L(s * t, RADIO - sale(z))
                    caja(M, f, -1.7, 1.7, -.6, 3.2, z - .5, z + .5, 'cortina_presa', solido=False)


def corona(M):
    """Lo de arriba: banquetas anchas a los lados de la calle, faroles, pretiles y postes de la malla"""
    R0 = R_CORONA - 10.
    R1 = R_CORONA + 10.
    for r0, r1 in ((RADIO - 19.4, R0), (R1, RADIO + 29.2)):
        # La banqueta de la ciudad se interrumpe donde entran los coches de los elevadores
        cortes = [-.5565] + ([a for p in PASOS for a in p] if r0 < RADIO else []) + [.5565]
        for a0, a1 in zip(cortes[::2], cortes[1::2]):
            bloque(M, a0, a1, r0, r1, CORONA - .1, CORONA + .16, 'piso', solido=False)
            macizo(M, a0, a1, r0, r1, CORONA - .5, CORONA + .16)
    # Pretil del lago, abierto donde salen las pasarelas
    bordes = [-.5565]
    for a, fin in PASARELAS:
        f, largo = pasarela(a, fin)
        for s in (-1, 1):
            q = f(s * 4.6, orilla(f, largo, s * 4.6, RADIO + 29.6), 0)
            bordes.append(math.atan2(q.x, q.y + EJE_N))
    bordes.append(.5565)
    for a0, a1 in zip(bordes[::2], bordes[1::2]):
        bloque(M, a0, a1, RADIO + 29.2, RADIO + 30., CORONA - .1, CORONA + 1.3, 'blanco')
    n = 27
    for k in range(n):
        a = -.49 + .98 * k / (n - 1)
        for r in (R0 - 1.6, R1 + 1.6):
            x, y, _ = P(a, RADIO - r, 0)
            farol(M, x, y, CORONA + .16, 6.4)
    # Postes de la malla: derechos y con la punta echada hacia la calle, para el alambre de púas
    if not M.det:
        for k in range(161):
            a = -.503 + 1.006 * k / 160
            if any(p0 < a < p1 for p0, p1 in PASOS):
                continue
            M.barra(P(a, 18.9, CORONA), P(a, 18.9, 264.4), .06, 'metal')
            M.barra(P(a, 18.9, 264.4), P(a, 17.9, 265.3), .05, 'metal')


def casetas(M):
    """Casetas de toma a medio lago: ocho lados, cúpula de piedra y puerta verde, al final de una pasarela de 300 m"""
    for a, fin in PASARELAS:
        f, largo = pasarela(a, fin)
        x, y, _ = f(0, 0, 0)
        esq = lambda r, z: [f(r * math.cos(TAU * (k + .5) / 8), r * math.sin(TAU * (k + .5) / 8), z) for k in range(8)]
        prev = None
        for r, z, mat in ((16.5, 190., 'cortina_presa'), (16.5, 257.6, 'cortina_presa'), (17.6, 258.4, 'blanco'), (17.6, 260.16, 'blanco'), (13.6, 260.16, 'piso'),
                          (13.6, 270., 'blanco'), (14.7, 270.3, 'blanco'), (14.7, 272., 'blanco'), (12.7, 272., 'blanco')):
            A = esq(r, z)
            if prev:
                for k in range(8):
                    j = (k + 1) % 8
                    m = (A[k] + A[j]) / 2 - f(0, 0, z)
                    arriba = 0 if abs(z - prev[1]) > .5 else (1 if r < prev[2] else -1)
                    M.cara([prev[0][k], prev[0][j], A[j], A[k]], mat, (m.x, m.y, 0) if not arriba else (0, 0, arriba))
            prev = (A, z, r)
        M.torno((x, y, 0), [(12.9 * math.cos(math.pi / 2 * i / 8), 272. + 11.4 * math.sin(math.pi / 2 * i / 8)) for i in range(8)] + [(.5, 283.3), (.5, 285.4), (0, 286.6)], 32, 'cupula')
        M.solidos.append(([tuple(q[:2]) for q in esq(17.4, 0)][::-1], 190., 260.16))
        M.solidos.append(([tuple(q[:2]) for q in esq(13.6, 0)][::-1], 260., 278.))
        ap = 13.6 * math.cos(math.pi / 8)
        hacia = f(0, 1, 0) - f(0, 0, 0)
        q = lambda u0, u1, z0, z1, o, mat: M.cara([f(u0, o, z0), f(u1, o, z0), f(u1, o, z1), f(u0, o, z1)], mat, hacia)
        caja(M, f, -2.9, 2.9, ap - .2, ap + .4, 260.16, 267.4, 'cortina_presa', .08, solido=False)
        q(-2.2, 2.2, 260.2, 264.9, ap + .43, 'verde')
        q(-2.2, 2.2, 265.2, 266.9, ap + .43, 'negro')
        if M.det < 2:
            q(-.04, .04, 260.2, 264.9, ap + .45, 'negro')
            for s in (-1, 1):
                q(*sorted((s * .5, s * 1.4)), 263.2, 264., ap + .45, 'negro')
                q(*sorted((s * 3.4, s * 4.9)), 261.4, 263., ap + .04, 'negro')
            q(-.6, .6, 267.7, 268.3, ap + .06, 'luz')
        # Pasarela: entra un poco a la corona porque sale en diagonal. Arcos bajos sobre machones y un descanso a la mitad
        medio, piso = largo / 2, CORONA + .14
        caja(M, f, -4.6, 4.6, ap - .2, largo + 5., 258.8, piso, 'piso', 0, solido=False)
        caja(M, f, -9.4, 9.4, medio - 9., medio + 9., 258.6, piso + .01, 'piso', .05, solido=False)
        # La colisión va al nivel de la banqueta y sin juntas atravesadas: un coche topa hasta con un escalón de 1 cm
        for u0, u1, o0, o1 in ((-4.6, 4.6, ap - .2, largo + 5.), (-9.4, -4.6, medio - 9., medio + 9.), (4.6, 9.4, medio - 9., medio + 9.)):
            M.solidos.append(([tuple(f(u, o, 0)[:2]) for u, o in ((u0, o0), (u0, o1), (u1, o1), (u1, o0))], 258.6, CORONA + .16))
        n = round((largo - 16.) / 27.)
        claro = (largo - 16.) / n
        for k in range(n + 1):
            o = 16. + claro * k
            ancho = 7.6 if abs(o - medio) < 10. else 3.9
            if 0 < k < n or k == 0:
                caja(M, f, -ancho, ancho, o - 1.5, o + 1.5, 190., 258.8, 'cortina_presa', 0, solido=False)
            if k == n or M.det == 2:
                continue
            m = 8 if not M.det else 4
            alto = lambda t: 253.4 + 4.6 * math.sqrt(max(0., 1 - (2 * t - 1) ** 2))
            for i in range(m):
                t0, t1 = i / m, (i + 1) / m
                o0, o1 = o + 1.5 + (claro - 3.) * t0, o + 1.5 + (claro - 3.) * t1
                for lado in (-1, 1):
                    M.cara([f(lado * 4.2, o0, alto(t0)), f(lado * 4.2, o1, alto(t1)), f(lado * 4.2, o1, 258.8), f(lado * 4.2, o0, 258.8)], 'cortina_presa', f(lado, 0, 0) - f(0, 0, 0))
                M.cara([f(-4.2, o0, alto(t0)), f(4.2, o0, alto(t0)), f(4.2, o1, alto(t1)), f(-4.2, o1, alto(t1))], 'cortina_presa', (0, 0, -1), ao=[.6] * 4)
        # Faroles alternados y bancas en el descanso
        for k in range(1, 11):
            o = 16. + (largo - 24.) * k / 11
            u = 3.9 if k % 2 else -3.9
            if abs(o - medio) < 9.:
                u *= 2.2
            x, y, _ = f(u, o, 0)
            farol(M, x, y, piso, 5.2)
        if M.det < 2:
            for lado in (-1, 1):
                for o in (medio - 5., medio + 5.):
                    caja(M, f, *sorted((lado * 7.6, lado * 8.4)), o - 1.6, o + 1.6, piso, piso + .5, 'blanco', .04)
        # Colisión de las rejas; las dibuja scripts/presa_mundo.gd con el mismo trazo
        for lado in (-1, 1):
            linea = [(4.4, orilla(f, largo, lado * 4.4, RADIO + 29.2)), (4.4, medio + 8.8), (9.2, medio + 8.8), (9.2, medio - 8.8), (4.4, medio - 8.8), (4.4, 15.9)]
            linea += [(17.2 * math.sin(t), 17.2 * math.cos(t)) for t in (TAU * (k + .5) / 8 for k in range(4))] + [(0., -17.2 * math.cos(TAU / 16))]
            for (u0, o0), (u1, o1) in zip(linea, linea[1:]):
                p, q = f(lado * u0, o0, 0), f(lado * u1, o1, 0)
                d = (q - p).normalized() * .08
                e = Vector((-d.y, d.x, 0))
                M.solidos.append(([tuple(v[:2]) for v in (p - d - e, q + d - e, q + d + e, p - d + e)], CORONA, 262.1))


def explanada(M):
    """Fin de la calle por el norte: explanada de concreto con pretil, para dar la vuelta y ver la ciudad"""
    r0, r1 = R_PLAZA
    bloque(M, .5565, PLAZA, r0, r1, 240., CORONA, 'piso', ao=(.7, 1))
    d = .8 / 645.
    for a0, a1, b0, b1 in ((.5565, PLAZA, r0, r0 + .8), (.5565, PLAZA, r1 - .8, r1), (PLAZA - d, PLAZA, r0 + .8, r1 - .8)):
        bloque(M, a0, a1, b0, b1, CORONA - .1, CORONA + 1.3, 'blanco')
    for r in (r0 + 2.4, 645., r1 - 2.4):
        x, y, _ = P(PLAZA - 2.4 / 645., RADIO - r, 0)
        farol(M, x, y, CORONA, 6.4)
    if M.det < 2:
        for a in (.564, .572, .58):
            bloque(M, a - .0025, a + .0025, r0 + 1.6, r0 + 2.4, CORONA, CORONA + .5, 'cortina_presa')


def garitas(M):
    """Una torre en cada punta de la corona; la calle pasa por en medio"""
    for s in (-1, 1):
        f = L(s * .53, RADIO + 5.)
        caja(M, f, -16., 16., -29., 24., 238., 246., 'cortina_presa', .2, solido=False)
        for o0, o1 in ((-31., -11.4), (11.4, 26.4)):
            caja(M, f, -17., 17., o0, o1, 246., 288., 'blanco', .02)
        caja(M, f, -17., 17., -11.4, 11.4, 246., 259.9, 'blanco', .02, solido=False)
        caja(M, f, -17., 17., -11.4, 11.4, 270.5, 288., 'blanco', .02)
        for u in (-17.2, 17.2):
            caja(M, f, u - .3, u + .3, -12.6, 12.6, 270.5, 272., 'cobre', .05, solido=False)
        caja(M, f, -18.4, 18.4, -32.4, 27.8, 284.4, 288.8, 'blanco', .2, solido=False)
        for u in (-12.8, -8.5, -4.3, 0, 4.3, 8.5, 12.8):
            for z in (264., 274.):
                M.cara([f(u - 1.3, 26.46, z), f(u + 1.3, 26.46, z), f(u + 1.3, 26.46, z + 7.), f(u - 1.3, 26.46, z + 7.)], 'luz', f(0, 1, 0) - f(0, 0, 0))
        # Zócalo de piedra, ventanas altas y cornisa intermedia en los dos lados por donde entra la calle
        for u, w in ((-17., -1), (17., 1)):
            hacia = f(w, 0, 0) - f(0, 0, 0)
            uu = u + w * .06
            for o0, o1 in ((-31., -13.), (13., 26.4)):
                M.cara([f(uu, o0, 260.), f(uu, o1, 260.), f(uu, o1, 263.2), f(uu, o0, 263.2)], 'piedra', hacia)
                for k in range(3):
                    c = o0 + (o1 - o0) * (k + .5) / 3
                    for z0, z1 in ((265.6, 270.2), (275.4, 282.)):
                        M.cara([f(uu, c - 1.2, z0), f(uu, c + 1.2, z0), f(uu, c + 1.2, z1), f(uu, c - 1.2, z1)], 'luz' if k == 1 else 'vidrio', hacia)
            for o in (-7.2, -2.4, 2.4, 7.2):
                M.cara([f(uu, o - 1.2, 275.4), f(uu, o + 1.2, 275.4), f(uu, o + 1.2, 282.), f(uu, o - 1.2, 282.)], 'vidrio', hacia)
            caja(M, f, min(u, u + w * .5), max(u, u + w * .5), -31.4, 26.8, 272.4, 273.3, 'cortina_presa', .05, solido=False)
        techo_cobre(M, L(s * .53, RADIO + 7.3), 17., 28.7, 288.8, 22., 2.4)


# --------------------------------------------------------------------- plataforma y arcos
def plataforma(M):
    e = lambda r: RADIO - r
    # Patio de máquinas entre el muro y la calle; la calzada va en presa_mundo.gd
    curva(M, -.5, .5, e(545.2), CAMINO, e(592.), CAMINO, 'cortina_presa', ao=(1, .6))
    # Pasando la losa la carretera se abre y empieza a bajar: ahí el patio se hace a un lado
    for a0, a1 in ((-.535, -.5), (.5, .535)):
        curva(M, a0, a1, e(552.), CAMINO, e(592.), CAMINO, 'cortina_presa', ao=(1, .6))
        macizo(M, a0, a1, 552., 593., CAMINO - 1.6, CAMINO + .02)
    # La banqueta de adentro se abre frente a los elevadores
    d = 8. / 546.
    for r0, r1, a0, a1 in ((545., 547., -ELEVADOR + d, ELEVADOR - d), (531.8, 535., -.5, .5)):
        bloque(M, a0, a1, r0, r1, CAMINO - .1, CAMINO + .16, 'piso', solido=False)
    macizo(M, -.5, .5, 531.6, 593., CAMINO - 1.6, CAMINO + .02)
    # Pretil con pilares y faroles
    bloque(M, -.5, .5, 531.6, 532.1, CAMINO, CAMINO + 1.1, 'blanco')
    if M.det < 2:
        for k in range(26):
            a = (k - 12.5) * PASO / 2
            f = L(a, 532.)
            caja(M, f, -.6, .6, -.5, .6, CAMINO, CAMINO + 1.5, 'blanco', .06)
            x, y, _ = f(0, 0, 0)
            farol(M, x, y, CAMINO + 1.5, 4.6)
        # Defensa del lado del patio, con pasos
        for a0, a1 in ((-.455, -.365), (-.345, .345), (.365, .455)):
            n = round((a1 - a0) * 546.6 / 5)
            for k in range(n):
                p, q = P(a0 + (a1 - a0) * k / n, e(546.6), CAMINO), P(a0 + (a1 - a0) * (k + 1) / n, e(546.6), CAMINO)
                M.barra(p, p + Vector((0, 0, 1)), .07, 'metal')
                for z in (.5, .95):
                    M.barra(p + Vector((0, 0, z)), q + Vector((0, 0, z)), .05, 'metal')


def arcos(M):
    """Trece arcos de 30 m de claro sobre la poza; por los nueve del centro sale el agua"""
    luz, arranque, fondo, z1 = 30., 14., 552., 32.
    r = luz / 2
    seg = (24, 14, 8)[M.det]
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
                g, h = 1 + 2. / r, F + .7
                M.cara([P(A(a), h, arranque + za), P(A(b), h, arranque + zb), P(A(b * g), h, arranque + zb * g), P(A(a * g), h, arranque + za * g)], 'blanco', hacia)
                M.cara([P(A(a), h, arranque + za), P(A(b), h, arranque + zb), P(A(b), F, arranque + zb), P(A(a), F, arranque + za)], 'blanco', N[0] + N[1], ao=[.7] * 4)
                M.cara([P(A(a * g), h, arranque + za * g), P(A(b * g), h, arranque + zb * g), P(A(b * g), F, arranque + zb * g), P(A(a * g), F, arranque + za * g)], 'blanco', -(N[0] + N[1]))
        M.cara([P(A(-r), B, FONDO), P(A(r), B, FONDO), P(A(r), B, arranque), P(A(-r), B, arranque)], 'cortina_presa', hacia, ao=[.35, .35, .3, .3])
        if abs(k) < 5:
            # Boca por donde sale el agua que pasó bajo la carretera
            f = L(c, fondo)
            caja(M, f, -14., 14., 0, 5., 17.4, 18.8, 'blanco', .08, solido=False)
            M.cara([f(-13.6, .06, 18.8), f(13.6, .06, 18.8), f(13.6, .06, 24.5), f(-13.6, .06, 24.5)], 'negro', hacia)
        elif M.det < 2:
            # Ventanas de la galería baja
            f = L(c, fondo)
            for u in (-10., -6., -2., 2., 6., 10.):
                for z in (6., 13.):
                    M.cara([f(u - .7, .06, z), f(u + .7, .06, z), f(u + .7, .06, z + 2.), f(u - .7, .06, z + 2.)], 'luz', hacia)
    w = (PASO - luz / R_FRENTE) / 2
    for k in range(ARCOS + 1):
        c = (k - ARCOS / 2) * PASO
        bloque(M, c - w, c + w, R_FRENTE, fondo, FONDO, arranque, 'cortina_presa', ('arriba', 'atras'), ao=(.6, 1))
        curva(M, c - w, c + w, F, arranque, F, z1, 'cortina_presa', man=(.2, .8))
        # Tajamar escalonado y pilastra que sube hasta el pretil
        f = L(c, R_FRENTE)
        caja(M, f, -7., 7., -6., 4.6, FONDO, 2.6, 'piedra', .2)
        caja(M, f, -5.9, 5.9, -3., 3., 2.6, 8., 'piedra', .2)
        caja(M, f, -2.6, 2.6, -.2, 1.4, 8., 31., 'blanco', .1, ('atras',), solido=False)
        caja(M, f, -3.1, 3.1, -.2, 1.8, 30.6, 32.2, 'cobre', .08, ('atras',), solido=False)
    # Cornisa corrida bajo el pretil
    t = .5
    barrido(M, -t, t, [(F, 31.8), (F + .9, 31.9), (F + .9, 32.8), (F + 1.6, 33.), (F + 1.6, 34.), (F, 34.05)], 'blanco')
    macizo(M, -.49, .49, R_FRENTE, fondo, 28.5, 32.5)
    macizo(M, -.49, .49, fondo, fondo + 2., FONDO, 32.5)
    # Machones de las orillas, que detienen la ladera
    for s in (-1, 1):
        a0, a1 = sorted((s * .487, s * .515))
        bloque(M, a0, a1, 526., 550., FONDO, 32.4, 'piedra', ('atras',))
        a0, a1 = sorted((s * .486, s * .517))
        bloque(M, a0, a1, 525.2, 536., 32.4, 33.9, 'blanco', solido=False)
        a0, a1 = sorted((s * .5, s * .516))
        bloque(M, a0, a1, 526., 526.8, 33.9, 35.1, 'blanco')


# --------------------------------------------------------------------- patio de máquinas
def casa_maquinas(M, a):
    """Casa de máquinas de 58 m, una a cada lado de las caídas. Junto a la pared se ve como un juguete, y esa es la idea"""
    f = L(a, 571.)
    hacia = f(0, 1, 0) - f(0, 0, 0)
    h, o0, o1, z0, z1 = 29., -10., 10., CAMINO, 50.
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
    n = 11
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


def elevador(M, a):
    """Torre de un elevador de coches: cuatro columnas, celosía a los lados y el puente que llega a la corona.
    La cabina se mueve en scripts/presa_elevador.gd; el hueco mide 10.4 x 17.6 m"""
    f = L(a, 574.5)
    U, O = 6.1, 9.6  # ejes de las columnas
    alto = 274.
    for u in (-U, U):
        for o in (-O, O):
            caja(M, f, u - .9, u + .9, o - .9, o + .9, CAMINO, alto, 'blanco', .1, ao=None)
            caja(M, f, u - 1.3, u + 1.3, o - 1.3, o + 1.3, CAMINO, CAMINO + 1.2, 'piedra', .08, solido=False)
            if M.det < 2:
                # Tira de luz por afuera de cada columna
                s = 1 if u > 0 else -1
                M.cara([f(u + s * .93, o - .14, CAMINO + 4.), f(u + s * .93, o + .14, CAMINO + 4.), f(u + s * .93, o + .14, alto - 3.), f(u + s * .93, o - .14, alto - 3.)], 'luz', f(s, 0, 0) - f(0, 0, 0))
    # Anillos de cobre; el de arriba y el de abajo dejan libre el paso de los coches
    n = 16
    paso = (alto - 12. - (CAMINO + 7.4)) / n
    for k in range(n):
        z = CAMINO + 7.4 + paso * k
        for u in (-U, U):
            caja(M, f, u - .5, u + .5, -O, O, z, z + .8, 'cobre', .05, solido=False)
        for o in (-O, O):
            caja(M, f, -U, U, o - .5, o + .5, z, z + .8, 'cobre', .05, solido=False)
        if M.det < 2 and k < n - 1:
            for u in (-U, U):
                for s in (-1, 1):
                    M.barra(f(u, -s * O, z + .4), f(u, s * O, z + paso + .4), .16, 'metal', 6 if not M.det else 4)
        # Puntales al muro cada tres anillos
        if k % 3 == 1:
            hondo = 574.5 - (RADIO - sale(z)) - 1.
            for u in (-U, U):
                caja(M, f, u - .45, u + .45, hondo, -O, z, z + .8, 'cortina_presa', .05, solido=False)
    # Cabeza con las máquinas
    caja(M, f, -U - 1.8, U + 1.8, -O - 1.8, O + 1.8, 268., 274., 'blanco', .15)
    caja(M, f, -U - 2.4, U + 2.4, -O - 2.4, O + 2.4, 273.4, 274.6, 'blanco', .1, solido=False)
    for s in (-1, 1):
        for u in (-4.6, -1.6, 1.4, 4.4):
            M.cara([f(u - 1., s * (O + 1.84), 269.4), f(u + 1., s * (O + 1.84), 269.4), f(u + 1., s * (O + 1.84), 272.2), f(u - 1., s * (O + 1.84), 272.2)], 'luz', f(0, s, 0) - f(0, 0, 0))
    techo_cobre(M, L(a, 574.5), U + 1.8, O + 1.8, 274.6, 9., .6)
    # Puente a la corona: del borde de la cabina a la calle, con barandal
    w, o0, o1 = MEDIO_PUENTE, 574.5 - (RADIO - 19.6), -8.9
    caja(M, f, -w, w, o0, o1, 258.6, 260., 'piso', .02)
    for s in (-1, 1):
        u0, u1 = sorted((s * w, s * (w + .4)))
        caja(M, f, u0, u1, o0, -O + .9, 258.2, 261.3, 'blanco', .04)
        # Cartelas que lo cargan desde la pared
        if M.det < 2:
            M.barra(f(s * 4., o1 - 2., 258.6), f(s * 4., o0 + 2., 236.), .5, 'cobre', 6)


def presa(M, r):
    M.rampas = []
    muro(M)
    vertedor(M)
    tuberias(M)
    corona(M)
    explanada(M)
    garitas(M)
    plataforma(M)
    arcos(M)
    for s in (-1, 1):
        casa_maquinas(M, s * .404)
        elevador(M, s * ELEVADOR)


def main():
    destino = os.path.abspath(sys.argv[sys.argv.index('--') + 1])
    os.makedirs(destino, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    cuenta = []
    for det, sufijo in ((0, ''), (1, '_lejos'), (2, '_fondo')):
        M = Malla(det)
        presa(M, random.Random('presa'))
        cuenta.append(bc.objeto('presa' + sufijo, M)[1])
        # Las pasarelas van aparte: llegan tan lejos que moverían el centro del muro, y con él sus distancias
        N = Malla(det)
        N.rampas = []
        casetas(N)
        cuenta.append(bc.objeto('pasarelas' + sufijo, N)[1])
        if det == 0:
            alto = max(p.z for q in M.caras for p in q[0])
            bc.solido('presa_solido', M)
            bc.solido('pasarelas_solido', N)
    for pieza in ('presa', 'pasarelas'):
        for o in bpy.data.objects:
            o.select_set(o.name.startswith(pieza))
        bpy.ops.export_scene.gltf(filepath=os.path.join(destino, pieza + '.glb'), export_format='GLB', export_yup=True, export_apply=False, use_selection=True,
                                  export_materials='EXPORT', export_normals=True, export_tangents=False, export_texcoords=True, export_animations=False)
    json.dump({'presa': {'ancho': 700., 'fondo': 230., 'alto': round(alto, 2), 'oclusor': []}}, open(os.path.join(destino, 'catalogo.json'), 'w', encoding='utf-8'), indent=1)
    print(f'MODELO presa: {cuenta[0::2]} triángulos de cerca, de lejos y al fondo, {alto:.1f} m; pasarelas: {cuenta[1::2]}')


if __name__ == '__main__':
    main()
