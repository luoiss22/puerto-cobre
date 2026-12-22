"""Casas modernas de Los Riscos: la Casa del Risco, diez mansiones y el helipuerto.

Uso: blender --background --factory-startup --python tools/build_modernas.py -- <carpeta> [modelo ...]

Mismo formato que tools/build_colonial.py: <id>, <id>_lejos, <id>_fondo e <id>_solido por GLB, y los
materiales van solo con nombre. tools/bake_colonial.gd -- --modernas los convierte.

Metros, Z arriba. La vista al mar queda en -Y (en Godot +Z) y la entrada para los coches en +Y. El
nivel 0 es el de la explanada; lo que sobresale hacia -Y vuela sobre la ladera.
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
import muebles as mb  # noqa: E402

MODELOS = {}
HONDO = 7.
G = math.radians


def modelo(w, d):
    def anota(f):
        MODELOS[f.__name__] = (f, w, d)
        return f
    return anota


def rect(x0, y0, x1, y1):
    return [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]


MARCO = lambda u, o, z: Vector((u, o, z))


# ------------------------------------------------------------------ piezas rectas
def bloque(M, x0, y0, x1, y1, z0, z1, mat, arriba=None, abajo=None, solido=True):
    if arriba is None and abajo is None:
        M.caja(MARCO, ((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), (x1 - x0, y1 - y0, z1 - z0), mat, .025)
    else:
        M.caja(MARCO, ((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), (x1 - x0, y1 - y0, z1 - z0), mat, 0, ('arriba', 'abajo'))
        M.tapa(rect(x0, y0, x1, y1), z1, arriba or mat)
        M.tapa(rect(x0, y0, x1, y1), z0, abajo or mat, False, ao=[.6] * 4)
    if solido:
        M.solidos.append((rect(x0, y0, x1, y1), z0, z1))


def ventanal(M, mu, u0, u1, z0, z1, d=.12, paso=2.4):
    """Cristal de piso a techo con marco delgado y manguetes."""
    f = mu.p
    M.cara([f(u0, -d, z0), f(u1, -d, z0), f(u1, -d, z1), f(u0, -d, z1)], 'vidrio', mu.n3)
    if M.det == 2:
        return
    for z in (z0 + .05, z1 - .05):
        M.caja(f, ((u0 + u1) / 2, -d + .04, z), (u1 - u0, .1, .1), 'metal', 0, ('atras', 'der', 'izq'))
    n = max(1, round((u1 - u0) / paso))
    for k in range(n + 1):
        u = min(max(u0 + (u1 - u0) * k / n, u0 + .04), u1 - .04)
        M.caja(f, (u, -d + .04, (z0 + z1) / 2), (.07, .1, z1 - z0), 'metal', 0, ('atras', 'arriba', 'abajo'))


def pano(M, mu, z0, z1, mat, huecos, d=.3):
    """Muro con huecos [(u0, u1, abajo, arriba)] que no se enciman; cada uno lleva su cristal hundido."""
    f = mu.p
    x = 0.
    q = lambda a, b, lo, hi: M.cara([f(a, 0, lo), f(b, 0, lo), f(b, 0, hi), f(a, 0, hi)], mat, mu.n3) if b - a > .01 and hi - lo > .01 else None
    for u0, u1, a, b in sorted(huecos):
        q(x, u0, z0, z1)
        q(u0, u1, z0, a)
        q(u0, u1, b, z1)
        for P, r, s in (([f(u0, 0, a), f(u0, -d, a), f(u0, -d, b), f(u0, 0, b)], mu.d3, .8), ([f(u1, 0, a), f(u1, -d, a), f(u1, -d, b), f(u1, 0, b)], -mu.d3, .8),
                        ([f(u0, 0, b), f(u1, 0, b), f(u1, -d, b), f(u0, -d, b)], (0, 0, -1), .6), ([f(u0, 0, a), f(u1, 0, a), f(u1, -d, a), f(u0, -d, a)], (0, 0, 1), 1.)):
            M.cara(P, mat, r, ao=[s] * 4)
        ventanal(M, mu, u0, u1, a, b, d)
        x = u1
    q(x, mu.l, z0, z1)


LADOS = 'seno'  # s: vista (-Y), e: +X, n: entrada (+Y), o: -X


def volumen(M, x0, y0, x1, y1, z0, z1, mat, solido=True, **lados):
    """Cuerpo sin techo. Cada lado: 'V' todo cristal, lista de huecos, nombre de material o 'nada'."""
    p = rect(x0, y0, x1, y1)
    for i, k in enumerate(LADOS):
        mu = Muro(p[i], p[(i + 1) % 4])
        s = lados.get(k, mat)
        if s == 'V':
            ventanal(M, mu, 0, mu.l, z0, z1)
        elif isinstance(s, list):
            pano(M, mu, z0, z1, mat, s)
        elif s != 'nada':
            M.cara([mu.p(0, 0, z0), mu.p(mu.l, 0, z0), mu.p(mu.l, 0, z1), mu.p(0, 0, z1)], s, mu.n3)
    if solido:
        M.solidos.append((p, z0, z1))


def losa(M, x0, y0, x1, y1, z, g=.45, canto='blanco', arriba='azotea', abajo='duela', solido=True):
    bloque(M, x0, y0, x1, y1, z - g, z, canto, arriba, abajo, solido)
    # Gotero oscuro bajo el canto: separa la losa del plafón
    if not M.det:
        for a, b in (((x0, y0), (x1, y0)), ((x1, y0), (x1, y1)), ((x1, y1), (x0, y1)), ((x0, y1), (x0, y0))):
            mu = Muro(a, b)
            M.caja(mu.p, (mu.l / 2, .012, z - g + .03), (mu.l, .024, .05), 'metal', 0, ('atras', 'der', 'izq'))


def cables(M, P, z, h=1.02, mat='metal'):
    """Barandal de postes y cables: deja ver el mar."""
    if M.det == 2:
        return
    P = [Vector(p) for p in P]
    for a, b in zip(P, P[1:]):
        l = (b - a).length
        if l < .1:
            continue
        d = (b - a) / l
        n = max(1, round(l / 1.7))
        q = lambda u, zz: (a.x + d.x * u, a.y + d.y * u, zz)
        M.barra(q(0, z + h), q(l, z + h), .028, mat)
        if M.det:
            M.barra(q(0, z + h * .5), q(l, z + h * .5), .012, mat, 3)
            continue
        for k in range(n + 1):
            M.barra(q(l * k / n, z), q(l * k / n, z + h), .02, mat)
        for k in range(1, 6):
            M.barra(q(0, z + h * k / 6), q(l, z + h * k / 6), .006, mat, 3)


def alberca(M, X, A, z, mat='concreto', piso='piso', infinita='s'):
    """Terraza X=(x0,y0,x1,y1) con alberca A del mismo tipo. Del lado `infinita` el agua llega a la orilla."""
    (x0, y0, x1, y1), (a0, b0, a1, b1) = X, A
    p = rect(x0, y0, x1, y1)
    for i in range(4):
        mu = Muro(p[i], p[(i + 1) % 4])
        M.cara([mu.p(0, 0, -HONDO), mu.p(mu.l, 0, -HONDO), mu.p(mu.l, 0, z), mu.p(0, 0, z)], mat, mu.n3)
    for r in ((x0, y0, a0, y1), (a1, y0, x1, y1), (a0, b1, a1, y1), (a0, y0, a1, b0)):
        if r[2] - r[0] > .02 and r[3] - r[1] > .02:
            M.tapa(rect(*r), z, piso)
            M.solidos.append((rect(*r), -HONDO, z))
    M.tapa(rect(x0, y0, x1, y1), -HONDO, mat, False, ao=[.6] * 4)
    borde = 's' in infinita and b0 - y0 < .05
    w = z - (.03 if borde else .14)
    M.tapa(rect(a0, b0, a1, b1), w, 'agua')
    M.solidos.append((rect(a0, b0, a1, b1), -HONDO, z - 1.3))
    for i, mu in enumerate(Muro(q, s) for q, s in zip(rect(a0, b0, a1, b1), rect(a0, b0, a1, b1)[1:] + [(a0, b0)])):
        if i == 0 and borde:
            continue
        M.cara([mu.p(0, 0, w), mu.p(mu.l, 0, w), mu.p(mu.l, 0, z), mu.p(0, 0, z)], 'marmol', -mu.n3)
        if not M.det:
            M.caja(mu.p, (mu.l / 2, .17, z + .02), (mu.l, .34, .04), 'marmol', .012, ('abajo',))


def camastros(M, x, y, z, n=2, giro=0., paso=1.15, sombrilla=True):
    if M.det == 2:
        return
    c, s = math.cos(giro), math.sin(giro)
    f = lambda k: (lambda u, o, zz: Vector((x + (u + k * paso) * c - o * s, y + (u + k * paso) * s + o * c, z + zz)))
    for k in range(n):
        g = f(k)
        M.caja(g, (0, 0, .3), (.7, 1.3, .1), 'tela', .03)
        M.cara([g(-.35, .65, .35), g(.35, .65, .35), g(.35, 1.2, .8), g(-.35, 1.2, .8)], 'tela', g(0, -1, .8) - g(0, 0, 0))
        M.cara([g(-.35, .65, .33), g(.35, .65, .33), g(.35, 1.2, .78), g(-.35, 1.2, .78)], 'tela', g(0, 1, -.8) - g(0, 0, 0), ao=[.5] * 4)
        if not M.det:
            for u in (-.3, .3):
                for o in (-.55, .55):
                    M.barra(g(u, o, 0), g(u, o, .28), .02, 'metal')
    if sombrilla:
        g = f(-.75)
        M.barra(g(0, .3, 0), g(0, .3, 2.5), .03, 'metal', 6)
        M.torno(g(0, .3, 2.3), [(1.5, 0), (0, .45)], 8, 'tela')
        M.torno(g(0, .3, 2.29), [(0, .44), (1.5, 0)], 8, 'tela')


def jardinera(M, x0, y0, x1, y1, z, h, r, mat='concreto', mata=.42):
    bloque(M, x0, y0, x1, y1, z, z + h, mat, 'hoja')
    if M.det == 2:
        return
    n = max(1, round(max(x1 - x0, y1 - y0) / 1.1))
    for k in range(n):
        t = (k + .5) / n
        a, b = (x0 + (x1 - x0) * t, (y0 + y1) / 2) if x1 - x0 > y1 - y0 else ((x0 + x1) / 2, y0 + (y1 - y0) * t)
        bc.follaje(M, a, b, z + h + mata * .4, mata, r, 22 if not M.det else 9)


def puerta(M, mu, u, z, w=1.5, h=2.9, mat='duela'):
    f = mu.p
    M.caja(f, (u, .02, z + h / 2), (w + .16, .1, h + .1), 'metal', 0, ('atras',))
    M.caja(f, (u, .06, z + h / 2), (w, .1, h), mat, .01, ('atras',))
    if not M.det:
        M.barra(f(u + w * .36, .2, z + .5), f(u + w * .36, .2, z + h - .5), .025, 'metal', 6)


def celosia(M, mu, u0, u1, z0, z1, paso=.22, sal=.18, mat='duela', ancho=.05):
    """Duelas verticales separadas del muro."""
    n = max(2, round((u1 - u0) / (paso if not M.det else paso * (3 if M.det == 1 else 9))))
    a = ancho if not M.det else ancho * (2.4 if M.det == 1 else 6)
    for k in range(n + 1):
        M.caja(mu.p, (u0 + (u1 - u0) * k / n, sal / 2 + .05, (z0 + z1) / 2), (a, sal, z1 - z0), mat, 0, ('arriba',))


def garaje(M, x0, y0, x1, y1, h, r, mat='concreto', techo='pasto', autos=2):
    """Cochera con puertas de duela hacia +Y."""
    volumen(M, x0, y0, x1, y1, -.3, h, mat)
    losa(M, x0 - .3, y0 - .3, x1 + .3, y1 + .9, h + .35, .35, 'blanco', techo)
    mu = Muro((x1, y1), (x0, y1))
    w = (mu.l - .6 * (autos + 1)) / autos
    for k in range(autos):
        u = .6 + w / 2 + k * (w + .6)
        M.caja(mu.p, (u, -.08, h * .45), (w, .3, h * .9), 'metal', 0, ('atras',))
        n = 9 if not M.det else 1
        for j in range(n):
            H = h * .88 / n
            M.caja(mu.p, (u, .09, H * (j + .5)), (w - .1, .06, H - (.03 if n > 1 else 0)), 'duela', 0, ('atras',))


def columna_fina(M, x, y, z0, z1, r=.09, mat='metal'):
    M.torno((x, y, z0), [(r, 0), (r, z1 - z0)], 10, mat)


def pileta(M, r, x, y, z, w=2.6):
    """Espejo de agua a la entrada con piedras."""
    bloque(M, x - w, y - .9, x + w, y + .9, z - .3, z + .22, 'basalto', 'agua')


def patio(M, x0, y0, x1, y1, z=.03, mat='piso'):
    M.tapa(rect(x0, y0, x1, y1), z, mat)
    for i in range(4):
        p = rect(x0, y0, x1, y1)
        mu = Muro(p[i], p[(i + 1) % 4])
        M.cara([mu.p(0, 0, -1.2), mu.p(mu.l, 0, -1.2), mu.p(mu.l, 0, z), mu.p(0, 0, z)], 'concreto', mu.n3)
    M.solidos.append((rect(x0, y0, x1, y1), -1.2, z))


def cimiento(M, x0, y0, x1, y1, z=-.02, mat='piedra'):
    volumen(M, x0, y0, x1, y1, -HONDO, z, mat)
    M.tapa(rect(x0, y0, x1, y1), z, 'piso')


# ------------------------------------------------------------------ piezas curvas
def pa(c, r, t):
    """Punto a radio r y ángulo t medido desde la vista (-Y), positivo hacia +X."""
    return (c[0] + r * math.sin(t), c[1] - r * math.cos(t))


def pasos(M, r, t0, t1, largo=1.6):
    return max(3, round(abs(t1 - t0) * r / (largo * (1 if not M.det else 2.2 if M.det == 1 else 4.5))))


def cinta(M, c, r, t0, t1, z0, z1, mat, afuera=1, n=None, r1=None):
    """Muro curvo con normal suave. r1 es el radio de arriba, para caras inclinadas."""
    n = n or pasos(M, r, t0, t1)
    r1 = r if r1 is None else r1
    for k in range(n):
        a, b = t0 + (t1 - t0) * k / n, t0 + (t1 - t0) * (k + 1) / n
        P = [(*pa(c, q, t), z) for q, t, z in ((r, a, z0), (r, b, z0), (r1, b, z1), (r1, a, z1))]
        N = [Vector((math.sin(t), -math.cos(t), 0)) * afuera for t in (a, b, b, a)]
        m = (a + b) / 2
        # Los metros se cuentan sobre la curva: si no, la textura se corta en cada tramo
        M.cara(P, mat, (math.sin(m) * afuera, -math.cos(m) * afuera, 0), nor=N, uv=[(r * a, z0), (r * b, z0), (r * b, z1), (r * a, z1)])


def corona(M, c, r0, r1, t0, t1, z, mat, arriba=True, ao=1.):
    n = pasos(M, r1, t0, t1)
    for k in range(n):
        a, b = t0 + (t1 - t0) * k / n, t0 + (t1 - t0) * (k + 1) / n
        M.cara([(*pa(c, q, t), z) for q, t in ((r0, a), (r1, a), (r1, b), (r0, b))], mat, (0, 0, 1 if arriba else -1), ao=[ao] * 4)


def sector(M, c, r0, r1, t0, t1, z0, z1, canto, arriba=None, abajo=None, puntas=None, solido=True, dentro=None):
    cinta(M, c, r1, t0, t1, z0, z1, canto)
    cinta(M, c, r0, t0, t1, z0, z1, dentro or canto, -1)
    corona(M, c, r0, r1, t0, t1, z1, arriba or canto)
    corona(M, c, r0, r1, t0, t1, z0, abajo or canto, False, .6)
    for t, s in ((t0, -1), (t1, 1)):
        a, b = pa(c, r0, t), pa(c, r1, t)
        M.cara([(*a, z0), (*b, z0), (*b, z1), (*a, z1)], puntas or canto, (math.cos(t) * s, math.sin(t) * s, 0))
    if solido:
        solido_curvo(M, c, r0, r1, t0, t1, z0, z1)


def solido_curvo(M, c, r0, r1, t0, t1, z0, z1):
    n = max(3, round(abs(t1 - t0) * r1 / 3.))
    for k in range(n):
        a, b = t0 + (t1 - t0) * k / n, t0 + (t1 - t0) * (k + 1) / n
        M.solidos.append(([pa(c, r0, a), pa(c, r1, a), pa(c, r1, b), pa(c, r0, b)], z0, z1))


def cristal_curvo(M, c, r, t0, t1, z0, z1, paso=2.2, afuera=1):
    n = max(3, round(abs(t1 - t0) * r / (paso * (1 if M.det < 2 else 2))))
    cinta(M, c, r, t0, t1, z0, z1, 'vidrio', afuera, n)
    if M.det == 2:
        return
    for z in (z0 + .05, z1 - .05):
        cinta(M, c, r + .06 * afuera, t0, t1, z - .05, z + .05, 'metal', afuera, n)
    for k in range(n + 1):
        t = t0 + (t1 - t0) * k / n
        a, b = pa(c, r - .02, t), pa(c, r + .1 * afuera, t)
        mu = Muro(a, b)
        M.caja(mu.p, (mu.l / 2, 0, (z0 + z1) / 2), (mu.l, .07, z1 - z0), 'metal', 0, ('arriba', 'abajo'))


def cristal_real(M, c, r, t0, t1, z0, z1, paso, puertas=(), afuera=1):
    """Cristal curvo por el que se ve de verdad. `puertas` son los números de los paños abiertos."""
    if M.det:
        return cristal_curvo(M, c, r, t0, t1, z0, z1, paso, afuera)
    n = max(3, round(abs(t1 - t0) * r / paso))
    q = lambda k: t0 + (t1 - t0) * k / n
    for k in range(n):
        cinta(M, c, r + .06 * afuera, q(k), q(k + 1), z1 - .1, z1, 'metal', afuera, 1)
        cinta(M, c, r - .02 * afuera, q(k), q(k + 1), z1 - .1, z1, 'metal', -afuera, 1)
        if k in puertas:
            continue
        cinta(M.claro, c, r, q(k), q(k + 1), z0, z1, 'vidrio', afuera, 1)
        cinta(M, c, r + .06 * afuera, q(k), q(k + 1), z0, z0 + .1, 'metal', afuera, 1)
        cinta(M, c, r - .02 * afuera, q(k), q(k + 1), z0, z0 + .1, 'metal', -afuera, 1)
        M.solidos.append(([pa(c, r - .06, q(k)), pa(c, r + .06, q(k)), pa(c, r + .06, q(k + 1)), pa(c, r - .06, q(k + 1))], z0, z1))
    for k in range(n + 1):
        mu = Muro(pa(c, r - .05, q(k)), pa(c, r + .09, q(k)))
        M.caja(mu.p, (mu.l / 2, 0, (z0 + z1) / 2), (mu.l, .07, z1 - z0), 'metal', 0, ('arriba', 'abajo'))


def arreglo_risco(M, c, r):
    """Muebles, escalera y muros divisorios de la Casa del Risco."""
    en = lambda rr, g: (*pa(c, rr, G(g)), G(g))

    def pon(f, rr, g, z, *a, giro=0., **k):
        x, y, t = en(rr, g)
        f(M, x, y, z, t + giro, *a, **k)
    D = M.adentro
    # Sala, con la chimenea colgada y el librero contra el muro de atrás
    pon(mb.tapete, 18.6, 43, 0, 5., 3.4)
    pon(mb.sofa, 17.1, 43, 0, 3.2)
    for g in (36.5, 49.5):
        pon(mb.sofa, 19.9, g, 0, 1., 'tela_ocre', giro=math.pi)
    pon(mb.mesa, 18.7, 43, 0, 1.5, .8)
    pon(mb.librero, 13.75, 43, 0, 3.8, 2.6, r)
    x, y, _ = en(19.2, 27.5)
    D.barra((x, y, 4.), (x, y, 1.25), .1, 'negro', 10)
    D.torno((x, y, .55), [(.12, 0), (.55, .18), (.6, .5), (.32, .85), (.1, 1.0)], 18, 'negro')
    D.torno((x, y, .8), [(.38, 0), (.3, .22), (0, .3)], 9, 'luz')
    mb.planta(M, *en(20.2, 55)[:2], 0, r, 1.3, bc.follaje)
    # Comedor frente a la entrada y cocina al fondo
    pon(mb.comedor, 18.4, 8, 0, 3.2, 4)
    for g in (4.5, 8, 11.5):
        mb.colgante(M, *en(18.4, g)[:2], 4., 1.7)
    pon(mb.cocina, 19.1, -55.6, 0, 3.6, giro=math.pi / 2)
    pon(mb.barra, 19.2, -46, 0, 3., 3, giro=math.pi / 2)
    for rr in (18.3, 20.):
        mb.colgante(M, *en(rr, -46)[:2], 4., 1.6)
    pon(mb.tapete, 16.6, -5, 0, 2., 4.4, 'tela_azul')
    mb.planta(M, *en(14.4, -20)[:2], 0, r, 1.2, bc.follaje)
    # Escalera curva pegada al muro de atrás
    n, a, b = 25, -26., -54.
    for k in range(n):
        t0, t1 = G(a + (b - a) * k / n), G(a + (b - a) * (k + 1) / n)
        z = 4.7 * (k + 1) / n
        cinta(D, c, 17., t0, t1, z - .12, z, 'duela', 1, 1)
        cinta(D, c, 15.05, t0, t1, z - .12, z, 'duela', -1, 1)
        P = [(*pa(c, q, t), z) for q, t in ((15.05, t0), (17., t0), (17., t1), (15.05, t1))]
        D.cara(P, 'duela', (0, 0, 1))
        D.cara([(x, y, z - .12) for x, y, z in P], 'duela', (0, 0, -1), ao=[.6] * 4)
        D.cara([(*pa(c, 15.05, t0), z - .12), (*pa(c, 17., t0), z - .12), (*pa(c, 17., t0), z), (*pa(c, 15.05, t0), z)], 'duela', (math.cos(t0), math.sin(t0), 0))
        z0 = 4.7 * k / n
        mb.rampa(M, (*pa(c, 15., t0), z0), (*pa(c, 17., t0), z0), (*pa(c, 17., t1), z), (*pa(c, 15., t1), z))
        if k % 2 == 0:
            m = (t0 + t1) / 2
            D.barra((*pa(c, 16.95, m), z), (*pa(c, 16.95, m), z + .95), .016, 'metal')
    for k in range(12):
        t0, t1 = G(a + (b - a) * (k + .25) / 12), G(a + (b - a) * min(12, k + 1.25) / 12)
        z = lambda t: 4.7 * (math.degrees(t) - a) / (b - a) + 1.1
        D.barra((*pa(c, 16.95, t0), z(t0)), (*pa(c, 16.95, t1), z(t1)), .03, 'duela', 6)
    # Barandal del hueco en el piso de arriba
    P = [pa(c, 17.25, G(-54 + 29.5 * k / 6)) for k in range(7)] + [pa(c, 14.9, G(-24.5))]
    for p, q in zip(P, P[1:]):
        mb.barandal_real(M, p, q, 4.7, mat='metal')
    # Arriba: estudio con pantallas, sala de lectura y recámara
    pon(mb.mesa, 19.4, -66, 4.7, 3.2, 1.1, .76, 'negro', giro=math.pi / 2)
    for s in (-1, 0, 1):
        x, y, t = en(19.4 + s * 1.02, -66)
        f = mb.marco(x, y, 4.7, t + math.pi / 2)
        D.caja(f, (0, .3, 1.16), (.94, .04, .54), 'negro', .01)
        D.caja(f, (0, .275, 1.16), (.88, .02, .48), 'pantalla', 0)
        D.caja(f, (0, .3, .84), (.1, .06, .2), 'metal', 0)
    pon(mb.silla, 19.4, -69.4, 4.7, 'tela_ocre', giro=math.pi / 2)
    pon(mb.tapete, 19.6, -38, 4.7, 4., 2.8, 'tela_azul')
    pon(mb.sofa, 18.1, -38, 4.7, 2.6, 'tela', 'tela_azul')
    pon(mb.mesa, 19.6, -38, 4.7, 1.2, .7)
    mb.lampara(M, *en(18.3, -44)[:2], 4.7, 1.5)
    # Muro de la recámara, con su paso
    mu = Muro(pa(c, 14.9, G(-13)), pa(c, 22.5, G(-13)))
    for u0, u1, z0, z1 in ((0, 3., 4.7, 8.3), (4.3, mu.l, 4.7, 8.3), (3., 4.3, 7.1, 8.3)):
        D.caja(mu.p, ((u0 + u1) / 2, 0, (z0 + z1) / 2), (u1 - u0, .16, z1 - z0), 'blanco', 0)
        M.solidos.append(([tuple(mu.p(u, o, 0)[:2]) for u, o in ((u0, .08), (u1, .08), (u1, -.08), (u0, -.08))], z0, z1))
    pon(mb.cama, 16.7, 5, 4.7, 2.1)
    pon(mb.tapete, 18.4, 5, 4.7, 3.6, 2.4, 'tela_ocre')
    pon(mb.librero, 15.15, 16, 4.7, 2.2, 2.3, r)
    pon(mb.sofa, 20.6, 15, 4.7, 1., 'tela_ocre', giro=math.pi * .8)
    mb.planta(M, *en(21.4, -9)[:2], 4.7, r, 1.2, bc.follaje)
    for rr, g, z, k in ((18., 42, 3.3, 9.), (18., 10, 3.3, 8.), (16.5, -10, 3.3, 7.), (18.5, -44, 3.3, 8.), (18.5, -62, 7.6, 8.), (19., -34, 7.6, 8.), (18.5, 6, 7.6, 8.)):
        mb.luz(M, *en(rr, g)[:2], z, k, .9)


def cables_curvos(M, c, r, t0, t1, z):
    n = max(2, round(abs(t1 - t0) * r / 1.8))
    cables(M, [pa(c, r, t0 + (t1 - t0) * k / n) for k in range(n + 1)], z)


# =====================================================================================
#  Casa del Risco
# =====================================================================================
@modelo(56, 48)
def casa_risco(M, r):
    """Media luna de dos niveles girados entre sí, abierta al mar, con una torre de cobre donde se cruzan."""
    c = (0., 6.)
    if not M.det:
        mb.abre(M)
    # Cuerpo de abajo, metido en la roca: estudio con una franja de cristal
    sector(M, c, 12.5, 20.2, G(-52), G(52), -13., -.5, 'concreto')
    cristal_curvo(M, c, 20.5, G(-40), G(40), -3.9, -1.2)
    for t in range(-48, 53, 12):
        a, b = pa(c, 18.5, G(t)), pa(c, 24.2, G(t))
        mu = Muro(a, b)
        # Costillas que cargan la terraza
        for s in (-1, 1):
            M.cara([mu.p(0, s * .22, -9.), mu.p(1.6, s * .22, -9.), mu.p(mu.l, s * .22, -1.2), mu.p(mu.l, s * .22, -.5), mu.p(0, s * .22, -.5)], 'concreto', mu.n3 * s)
        M.cara([mu.p(1.6, -.22, -9.), mu.p(1.6, .22, -9.), mu.p(mu.l, .22, -1.2), mu.p(mu.l, -.22, -1.2)], 'concreto', mu.d3 - Vector((0, 0, .7)), ao=[.6] * 4)
        M.cara([mu.p(mu.l, -.22, -1.2), mu.p(mu.l, .22, -1.2), mu.p(mu.l, .22, -.5), mu.p(mu.l, -.22, -.5)], 'concreto', mu.d3)
    # Nivel principal
    t0, t1 = G(-64), G(64)
    sector(M, c, 12.2, 22.4, t0, t1, -.5, 0., 'blanco', 'piso', 'concreto')
    sector(M, c, 22.4, 25.6, t0, G(8), -.5, 0., 'blanco', 'piso', 'duela')
    # Alberca que sigue la curva y se derrama hacia el mar
    sector(M, c, 22.4, 23., G(8), t1, -.5, 0., 'marmol', 'marmol', 'concreto')
    cinta(M, c, 25.8, G(8), t1, -1.7, -.04, 'basalto')
    corona(M, c, 23., 25.8, G(8), t1, -.05, 'agua')
    corona(M, c, 22.4, 25.8, G(8), t1, -1.7, 'concreto', False, .6)
    solido_curvo(M, c, 23., 25.8, G(8), t1, -1.7, -1.3)
    for t, s in ((G(8), -1), (t1, 1)):
        a, b = pa(c, 22.4, t), pa(c, 25.8, t)
        M.cara([(*a, -1.7), (*b, -1.7), (*b, -.04), (*a, -.04)], 'basalto', (math.cos(t) * s, math.sin(t) * s, 0))
    cables_curvos(M, c, 25.45, t0, G(8), 0.)
    cristal_real(M, c, 21.2, G(-58), G(58), 0., 4.0, 2.4, (3, 7))
    if M.det:
        sector(M, c, 13., 13.5, G(-58), G(58), 0., 4.0, 'concreto', solido=False)
    else:
        sector(M, c, 13., 13.5, G(-58), G(-30), 0., 4.0, 'concreto')
        sector(M, c, 13., 13.5, G(6), G(58), 0., 4.0, 'concreto')
    for t in (G(-58), G(58)):
        a, b = pa(c, 12., t), pa(c, 24.6, t)
        mu = Muro(a, b)
        M.caja(mu.p, (mu.l / 2, 0, 1.6), (mu.l, .7, 5.0), 'piedra', .03)
        k = Vector((math.cos(t), math.sin(t))) * .35
        M.solidos.append(([(a[0] - k.x, a[1] - k.y), (b[0] - k.x, b[1] - k.y), (b[0] + k.x, b[1] + k.y), (a[0] + k.x, a[1] + k.y)], -.5, 4.1))
    # Entrada bajo el volado: cristal, puerta de cobre y aberturas al patio
    cristal_real(M, c, 12.9, G(-30), G(6), .02, 4., 1.8, (3,), -1)
    for a, b in ((-52, -44), (-41, -35), (24, 31), (34, 41), (44, 51)):
        cristal_curvo(M, c, 12.9, G(a), G(b), .7, 3.3, 1.8, -1)
    # Losa del nivel alto, con plafón de madera
    if M.det:
        sector(M, c, 10.4, 26.6, G(-76), G(60), 4.0, 4.7, 'blanco', 'piso', 'duela')
    else:
        # Con el hueco de la escalera
        for r0, r1, a, b in ((10.4, 26.6, -76, -54.2), (10.4, 14.95, -54.2, -25), (17.1, 26.6, -54.2, -25), (10.4, 26.6, -25, 60)):
            sector(M, c, r0, r1, G(a), G(b), 4.0, 4.7, 'blanco', 'piso', 'duela')
        solido_curvo(M, c, 26.2, 26.45, G(-75), G(59), 4.7, 5.75)
        solido_curvo(M, c, 25.35, 25.55, t0, G(8), 0., 1.05)
        arreglo_risco(M, c, r)
        # Umbral entre el patio y la puerta
        corona(M, c, 10.2, 12.3, G(-31), G(1), .035, 'piso')
        solido_curvo(M, c, 10.2, 12.3, G(-31), G(1), -.5, .035)
    # Nivel alto: gira hacia el poniente y su punta queda en el aire
    u0, u1 = G(-74), G(22)
    cristal_real(M, c, 22.6, u0, u1, 4.7, 8.3, 2.6, (8,))
    sector(M, c, 14.4, 14.9, u0, u1, 4.7, 8.3, 'blanco')
    for t, s in ((u0, -1), (u1, 1)):
        a, b = pa(c, 14.6, t), pa(c, 22.6, t)
        mu = Muro(a, b) if s > 0 else Muro(b, a)
        if not M.det:
            M.claro.cara([mu.p(0, 0, 4.7), mu.p(mu.l, 0, 4.7), mu.p(mu.l, 0, 8.3), mu.p(0, 0, 8.3)], 'vidrio', mu.n3)
            for k in range(4):
                M.caja(mu.p, (mu.l * k / 3, 0, 6.5), (.08, .1, 3.6), 'metal', 0, ('arriba', 'abajo'))
            M.solidos.append(([tuple(mu.p(u, o, 0)[:2]) for u, o in ((0, .06), (mu.l, .06), (mu.l, -.06), (0, -.06))], 4.7, 8.3))
            continue
        ventanal(M, Muro(a, b) if Muro(a, b).n.dot(Vector((math.cos(t) * s, math.sin(t) * s))) > 0 else Muro(b, a), 0, mu.l, 4.7, 8.3, 0.)
    for a, b in ((-66, -56), (-50, -40), (-32, -22), (-12, -2)):
        cristal_curvo(M, c, 14.3, G(a), G(b), 5.6, 7.6, 1.8, -1)
    # Techo que se adelgaza hacia el mar, con jardín encima
    q0, q1 = G(-82), G(29)
    corona(M, c, 13.2, 27.6, q0, q1, 8.3, 'duela', False, .7)
    cinta(M, c, 27.6, q0, q1, 8.3, 8.62, 'blanco')
    cinta(M, c, 27.6, q0, q1, 8.62, 9.05, 'blanco', r1=25.6)
    cinta(M, c, 13.2, q0, q1, 8.3, 9.05, 'blanco', -1)
    corona(M, c, 13.2, 14.4, q0, q1, 9.05, 'azotea')
    corona(M, c, 24.2, 25.6, q0, q1, 9.05, 'azotea')
    corona(M, c, 14.4, 24.2, q0, q1, 9.1, 'pasto')
    for t, s in ((q0, -1), (q1, 1)):
        a, b, d = pa(c, 13.2, t), pa(c, 27.6, t), pa(c, 25.6, t)
        M.cara([(*a, 8.3), (*b, 8.3), (*b, 8.62), (*d, 9.05), (*a, 9.05)], 'blanco', (math.cos(t) * s, math.sin(t) * s, 0))
    solido_curvo(M, c, 13.2, 26.6, q0, q1, 8.3, 9.05)
    cables_curvos(M, c, 26.3, G(-75), G(59), 4.7)
    cables(M, [pa(c, 26.3, G(59)), pa(c, 10.7, G(59))], 4.7)
    # Tira de luz en el plafón
    if M.det < 2:
        cinta(M, c, 26.2, G(-74), G(58), 3.93, 4.0, 'luz')
        cinta(M, c, 26.9, G(-80), G(27), 8.23, 8.3, 'luz')
    # Puntal en V bajo la punta volada
    for t in (-70, -62):
        a = pa(c, 20.5, G(-60))
        b = pa(c, 24.4, G(t))
        M.barra((*a, -9.), (*b, 4.05), .34, 'concreto', 8)
    # Torre de cobre: escalera y tragaluz
    e = pa(c, 13.2, G(15))
    n = 20
    for k in range(n):
        a, b = TAU * k / n, TAU * (k + 1) / n
        cinta(M, e, 3.5, a, b, -.5, 12.6, 'vidrio' if k in (0, 19) else 'cobre', n=1)
        if M.det < 2 and k not in (19,):
            mu = Muro(pa(e, 3.48, b), pa(e, 3.78, b))
            M.caja(mu.p, (mu.l / 2, 0, 6.2), (mu.l, .07, 13.2), 'cobre', 0, ())
    M.torno((*e, 12.6), [(3.9, 0), (3.9, .3), (2.3, .3), (2.3, .9), (0, 1.15)], 20, 'cobre')
    M.torno((*e, 12.55), [(0, 0), (3.9, .05)], 20, 'cobre')
    M.torno((*e, 12.93), [(2.34, 0), (2.34, .5)], 20, 'luz')
    M.solidos.append(([pa(e, 3.6, TAU * k / 8) for k in range(8)], -.5, 13.))
    # Terraza alta
    camastros(M, *pa(c, 23.6, G(40)), 4.7, 3, G(40))
    camastros(M, *pa(c, 23.6, G(30)), 4.7, 2, G(30), sombrilla=False)
    camastros(M, *pa(c, 23.7, G(-30)), 0., 2, G(-30), sombrilla=False)
    for t in (52, 47):
        x, y = pa(c, 13., G(t))
        jardinera(M, x - .7, y - .7, x + .7, y + .7, 4.7, .7, r, 'basalto', .7)
    # Patio de llegada con espejo de agua y árbol al centro
    m = 26 if not M.det else 12
    P = [pa(c, 10.4, TAU * k / m) for k in range(m)]
    M.tapa([(x, y) for x, y in P], .03, 'piso')
    M.solidos.append(([pa(c, 10.4, TAU * k / 10) for k in range(10)], -1., .03))
    M.torno((*c, 0.), [(4.2, 0), (4.2, .42), (3.9, .42), (3.9, .3)], 28, 'basalto')
    M.torno((*c, 0.), [(3.95, .3), (1.6, .3)], 28, 'agua')
    M.torno((*c, 0.), [(1.6, .2), (1.6, .55), (0, .56)], 16, 'basalto')
    M.solidos.append(([pa(c, 4.2, TAU * k / 8) for k in range(8)], 0., .42))
    # Volado sobre la puerta principal
    p = pa(c, 9.4, G(-12))
    losa(M, p[0] - 5.2, p[1] - 2.2, p[0] + 4.4, p[1] + 3.2, 3.7, .35, 'blanco', 'azotea')
    for x in (p[0] - 4.6, p[0] + 3.8):
        columna_fina(M, x, p[1] + 2.7, 0., 3.4, .12, 'cobre')
    # Cochera para tres
    garaje(M, 13.5, 8.5, 27., 17., 3.3, r, 'concreto', 'pasto', 3)
    patio(M, -7., 14.5, 27.3, 31., .024)


@modelo(20, 20)
def helipuerto(M, r):
    n = 32
    M.torno((0, 0, -HONDO), [(8.2, 0), (8.2, HONDO - 1.), (9.4, HONDO + .1)], n, 'concreto')
    M.torno((0, 0, .1), [(9.4, 0), (9.4, .25), (0, .25)], n, 'azotea')
    M.solidos.append(([pa((0, 0), 9.4, TAU * k / 14) for k in range(14)], -HONDO, .35))
    M.torno((0, 0, .36), [(7.4, 0), (6.9, 0.001)], n, 'tela')
    f = MARCO
    for x, y, w, d in ((-1.7, 0, .7, 5.), (1.7, 0, .7, 5.), (0, 0, 2.8, .7)):
        M.tapa(rect(x - w / 2, y - d / 2, x + w / 2, y + d / 2), .368, 'tela')
    for k in range(12):
        x, y = pa((0, 0), 8.9, TAU * k / 12)
        M.caja(f, (x, y, .4), (.26, .26, .1), 'luz', 0)


# =====================================================================================
#  Mansiones
# =====================================================================================
@modelo(30, 32)
def voladizo(M, r):
    """Una caja blanca atravesada sobre otra de piedra; la de arriba vuela siete metros sobre la alberca."""
    cimiento(M, -14, -6, 13, 8)
    volumen(M, -13, -5, 12, 7, 0, 3.6, 'piedra', s='V', o=[(1.5, 5, .1, 3.2)], n=[(14, 18, .1, 3.1)])
    losa(M, -14, -6.4, 13, 8, 4.0, .4, 'blanco', 'azotea')
    volumen(M, -9, -13, 0, 9, 4.0, 7.6, 'blanco', s='V', e=[(3, 9, 4.3, 7.2), (13, 18, 5.2, 7.2)], o=[(4, 12, 4.4, 6.9)], n=[(2, 7, 4.8, 7.1)])
    bloque(M, -9.6, -14.2, .6, 9.6, 7.6, 8.1, 'blanco', 'azotea', 'duela')
    bloque(M, -9.6, -14.2, .6, 9.6, 3.6, 4.0, 'blanco', None, 'duela')
    celosia(M, Muro((0, -13), (0, 9)), 13, 21.6, 4.0, 7.6)
    alberca(M, (-13, -17, 12, -6), (-7, -17, 9.5, -11.5), -.05)
    cables(M, [(-13, -6.2), (-12.95, -16.9), (-7.4, -16.9)], -.05)
    cables(M, [(9.9, -16.9), (11.9, -16.9), (11.9, -6.4)], -.05)
    cables(M, [(.8, -6.2), (12.8, -6.2), (12.8, 7.8)], 4.0)
    camastros(M, 3.6, -9.6, -.05, 3)
    camastros(M, 6, -2.5, 4.0, 2)
    puerta(M, Muro((12, 7), (-13, 7)), 8.6, 0)
    for x in (-9.2, .2):
        columna_fina(M, x, -10.9, -.05, 3.6, .11)
    garaje(M, 4, 7.4, 14, 14, 3.0, r, 'piedra', 'pasto', 2)
    jardinera(M, -13, 8.6, -4, 9.8, 0, .6, r)
    patio(M, -13, 9.8, 14, 17)


@modelo(36, 28)
def pabellon(M, r):
    """Pabellón de un piso: techo delgado enorme sobre columnas finas y muros sueltos de basalto."""
    cimiento(M, -17, -6, 17, 7, mat='basalto')
    volumen(M, -14, -3.5, 10, 5.5, 0, 3.7, 'marmol', s='V', e='V', n=[(3, 9, .1, 3.4), (14, 22, .1, 3.4)], o='V')
    bloque(M, -18, -8, 17.5, 8, 3.7, 4.05, 'blanco', 'azotea', 'duela')
    bloque(M, -8, -1, 4, 4, 4.05, 5.6, 'blanco', 'azotea', solido=False)
    ventanal(M, Muro((-8, -1), (4, -1)), .3, 11.7, 4.3, 5.4, -.03)
    for x in range(-16, 18, 8):
        columna_fina(M, x, -7.2, 0, 3.7, .08)
        columna_fina(M, x, 7.2, 0, 3.7, .08)
    bloque(M, -20, -.4, -13.4, .3, -1, 3.3, 'basalto')
    bloque(M, 9.4, 4.8, 20, 5.5, -1, 3.3, 'basalto')
    alberca(M, (-17, -15, 17, -6), (-12, -14.2, 12, -8.6), -.04, 'basalto', 'marmol', '')
    cables(M, [(-16.9, -6), (-16.9, -14.9), (16.9, -14.9), (16.9, -6)], -.04)
    camastros(M, 13.4, -10, -.04, 3, 0, 1.1)
    puerta(M, Muro((10, 5.5), (-14, 5.5)), 11.5, 0, 2.0, 3.3, 'cobre')
    pileta(M, r, -9, 9.6, 0, 5)
    garaje(M, 10.5, 6.6, 19.5, 13, 2.9, r, 'basalto', 'pasto', 2)
    patio(M, -14, 11, 19.5, 17)


@modelo(30, 28)
def mariposa(M, r):
    """Techo de mariposa: dos aguas que suben hacia afuera, madera y ladera."""
    cimiento(M, -14, -6, 14, 7)
    y0, y1 = -5, 6
    zc, za, zb = 3.0, 6.4, 5.4
    for x0, x1, z0, z1 in ((-13, 1.5, za, zc), (1.5, 13, zc, zb)):
        p = rect(x0, y0, x1, y1)
        for (a, b), mat in (((0, 1), 'vidrio'), ((2, 3), 'duela')):
            P, Q = p[a], p[b]
            h = lambda q: z0 if q[0] == x0 else z1
            M.cara([(*P, 0), (*Q, 0), (*Q, h(Q)), (*P, h(P))], mat, (0, -1 if a == 0 else 1, 0))
            if M.det < 2 and a == 0:
                mu = Muro(P, Q)
                n = 6
                for k in range(n + 1):
                    u = mu.l * k / n
                    H = z0 + (z1 - z0) * k / n
                    M.caja(mu.p, (min(max(u, .06), mu.l - .06), .03, H / 2), (.1, .12, H), 'metal', 0, ('atras', 'arriba'))
                M.caja(mu.p, (mu.l / 2, .05, 2.6), (mu.l, .1, .12), 'metal', 0, ('atras',))
        # Losa inclinada
        s = (z1 - z0) / (x1 - x0)
        e0, e1 = (x0 - 1.8, x1) if x0 < 0 else (x0, x1 + 1.8)
        k0, k1 = z0 + (e0 - x0) * s, z1 + (e1 - x1) * s
        Y0, Y1 = y0 - 3.2, y1 + 1.6
        M.cara([(e0, Y0, k0 + .4), (e1, Y0, k1 + .4), (e1, Y1, k1 + .4), (e0, Y1, k0 + .4)], 'cobre', (0, 0, 1))
        M.cara([(e0, Y0, k0), (e1, Y0, k1), (e1, Y1, k1), (e0, Y1, k0)], 'duela', (0, 0, -1), ao=[.8] * 4)
        for Y, t in ((Y0, -1), (Y1, 1)):
            M.cara([(e0, Y, k0), (e1, Y, k1), (e1, Y, k1 + .4), (e0, Y, k0 + .4)], 'blanco', (0, t, 0))
        X, K = (e0, k0) if x0 < 0 else (e1, k1)
        M.cara([(X, Y0, K), (X, Y1, K), (X, Y1, K + .4), (X, Y0, K + .4)], 'blanco', (-1 if x0 < 0 else 1, 0, 0))
        M.solidos.append((p, 0, min(z0, z1) + .3))
    volumen(M, -13, y0, 13, y1, 0, 6.4, 'piedra', solido=False, s='nada', n='nada', e='nada', o='V')
    M.cara([(13, y0, 0), (13, y1, 0), (13, y1, zb), (13, y0, zb)], 'piedra', (1, 0, 0))
    bloque(M, .4, -7.4, 2.6, 6.8, -1, 7.4, 'piedra')
    alberca(M, (-14, -15, 14, -6), (3.4, -14, 12.6, -8), -.04, 'piedra')
    cables(M, [(-13.9, -6), (-13.9, -14.9), (13.9, -14.9), (13.9, -6)], -.04)
    camastros(M, -9.5, -11.5, -.04, 4)
    puerta(M, Muro((1.5, y1), (-13, y1)), 4, 0, 1.6, 2.7, 'cobre')
    garaje(M, 4.6, 7.4, 14, 13.6, 2.9, r, 'piedra', 'pasto', 2)
    jardinera(M, -13, 8, -4.4, 9, 0, .5, r, 'piedra')
    patio(M, -13, 9, 4.4, 16)


@modelo(32, 34)
def terrazas(M, r):
    """Tres niveles que bajan la ladera; cada techo es el jardín del de arriba."""
    capas = [(-15, -14, 15, 0, -7.2, -3.7), (-12, -7.5, 15, 5, -3.4, .3), (-9, -1, 12, 9, .6, 4.4)]
    for i, (x0, y0, x1, y1, z0, z1) in enumerate(capas):
        volumen(M, x0, y0, x1, y1, z0 - (3. if i == 0 else .3), z1, 'concreto', s=[(1, x1 - x0 - 1, z0 + .05, z1 - .25)], n=[(4, 9, z0 + .3, z1 - .4)] if i == 2 else 'concreto', e=[(1.2, 6, z0 + .4, z1 - .4)], o=[(y1 - y0 - 6, y1 - y0 - 1.2, z0 + .4, z1 - .4)])
        losa(M, x0 - 1, y0 - 2, x1 + 1, y1 + .4, z1 + .3, .5, 'blanco', 'pasto')
        jardinera(M, x0 - .9, y0 - 1.9, x1 + .9, y0 - 1.1, z1 + .3, .5, r, 'blanco', .5)
    bloque(M, 9.6, 2, 13, 10, -2, 7.4, 'basalto')
    alberca(M, (-15.8, -19, 15.8, -14.5), (-11, -19, 8, -15.6), -7.3)
    cables(M, [(8.4, -18.9), (15.7, -18.9), (15.7, -14.6)], -7.3)
    camastros(M, 10.5, -17, -7.3, 3, 0, 1.2)
    camastros(M, -9.5, -5.6, .62, 2)
    puerta(M, Muro((12, 9), (-9, 9)), 14, .6)
    garaje(M, -17, 6.4, -9.6, 13, 2.9, r, 'concreto', 'pasto', 2)
    patio(M, -17, 13, 13, 17)
    bloque(M, -9, 9.4, 13, 13, -1, .05, 'concreto', 'piso')


@modelo(30, 30)
def ondas(M, r):
    """Cuerpo curvo blanco con franjas corridas y un ala recta de madera."""
    c = (-3., 5.)
    sector(M, c, 1., 13., G(-88), G(62), -HONDO, -.02, 'piedra', 'piso')
    cristal_curvo(M, c, 10.6, G(-84), G(58), 0, 3.5)
    solido_curvo(M, c, 2., 10.6, G(-84), G(58), 0, 3.5)
    sector(M, c, 1.5, 12.8, G(-90), G(64), 3.5, 4.3, 'blanco', 'piso', 'duela')
    cristal_curvo(M, c, 10., G(-74), G(40), 4.3, 7.5)
    solido_curvo(M, c, 2., 10., G(-74), G(40), 4.3, 7.5)
    sector(M, c, 1.5, 12.2, G(-80), G(46), 7.5, 8.3, 'blanco', 'azotea', 'duela')
    cables_curvos(M, c, 12.5, G(-89), G(63), 4.3)
    if M.det < 2:
        cinta(M, c, 12.5, G(-88), G(62), 3.44, 3.5, 'luz')
    volumen(M, -12.6, 4.6, 8, 11, 0, 7.5, 'duela', s='nada', n=[(3, 6, 1, 3), (8, 11, 4.6, 7), (14, 18, 4.6, 7)], e=[(1, 5, 4.6, 7.1)])
    losa(M, -13, 4.2, 8.6, 11.6, 7.95, .45, 'blanco', 'pasto')
    M.torno((8.6, 2.2, -1), [(2.3, 0), (2.3, 10.4), (0, 10.5)], 18, 'piedra')
    M.solidos.append(([pa((8.6, 2.2), 2.3, TAU * k / 8) for k in range(8)], -1, 9.4))
    alberca(M, (-13, -17, 14, -8.2), (-9, -17, 6, -12), -.04)
    cables(M, [(-12.9, -8.4), (-12.9, -16.9), (-9.3, -16.9)], -.04)
    cables(M, [(6.3, -16.9), (13.9, -16.9), (13.9, -8.4)], -.04)
    camastros(M, 9.4, -13, -.04, 3)
    puerta(M, Muro((8, 11), (-12.6, 11)), 12, 0, 1.8, 3.1, 'cobre')
    garaje(M, 6, 11.8, 15, 17.4, 2.9, r, 'blanco', 'pasto', 2)
    jardinera(M, -12.6, 11.9, -7, 12.9, 0, .5, r)
    patio(M, -13, 12.9, 5.8, 17.4)


@modelo(34, 32)
def patio_u(M, r):
    """Tres alas alrededor de la alberca, con celosías de madera."""
    cimiento(M, -16, -11, 16, 9)
    volumen(M, -15, 1, 15, 8, 0, 3.5, 'blanco', s='V', n=[(12, 18, .1, 3.2), (3, 8, 1.2, 3)])
    volumen(M, -15, -10, -8, 1, 0, 3.5, 'blanco', e='V', s='V', o=[(2, 8, .8, 3)])
    volumen(M, 8, -10, 15, 1, 0, 3.5, 'blanco', o='V', s='V', e=[(3, 9, .8, 3)])
    for a in ((-16, .2, 16, 9), (-16, -11.6, -6.8, .2), (6.8, -11.6, 16, .2)):
        losa(M, *a, 3.95, .45, 'blanco', 'azotea')
    volumen(M, -6, 2, 10, 8.4, 3.95, 7.2, 'duela', s='V', n=[(3, 7, 4.8, 6.8)], e='V')
    losa(M, -7.4, .4, 11.4, 9.4, 7.6, .4, 'blanco', 'pasto')
    celosia(M, Muro((-15, -10), (-8, -10)), 0, 7, 0, 3.5, .3)
    celosia(M, Muro((15, -10), (15, 1)), 3, 9, .6, 3.2, .26)
    celosia(M, Muro((10, 8.4), (-6, 8.4)), 0, 16, 3.95, 7.2, .34)
    alberca(M, (-6.8, -10.4, 6.8, .9), (-4.4, -10.4, 4.4, -2.6), .02, 'piedra', 'marmol')
    M.tapa(rect(-16, -16, 16, -11), -.03, 'pasto')
    M.solidos.append((rect(-16, -16, 16, -11), -HONDO, -.03))
    for a, b in (((-16, -16), (16, -16)), ((16, -16), (16, -11)), ((-16, -11), (-16, -16))):
        mu = Muro(a, b)
        M.cara([mu.p(0, 0, -HONDO), mu.p(mu.l, 0, -HONDO), mu.p(mu.l, 0, -.03), mu.p(0, 0, -.03)], 'piedra', mu.n3)
    cables(M, [(-15.9, -11), (-15.9, -15.9), (15.9, -15.9), (15.9, -11)], -.03)
    cables(M, [(-15.8, 0), (-15.8, -11.4), (-7, -11.4), (-7, 0)], 3.95)
    camastros(M, -11.5, -5, 3.95, 2)
    puerta(M, Muro((15, 8), (-15, 8)), 10, 0, 1.8, 3.0)
    garaje(M, 5, 9.6, 15.5, 15.6, 2.9, r, 'blanco', 'pasto', 2)
    pileta(M, r, -8, 11.4, 0, 4)
    patio(M, -15.5, 12.8, 4.8, 17)


@modelo(28, 30)
def torreon(M, r):
    """Torre de concreto de tres pisos con una ranura, y una barra baja de cristal a sus pies."""
    cimiento(M, -13, -5, 13, 8, mat='concreto')
    volumen(M, -12, -4, 12, 6, 0, 3.6, 'concreto', s='V', o='V', n=[(3, 9, .4, 3.1)])
    losa(M, -13.6, -6.4, 13, 7, 4.05, .45, 'blanco', 'pasto')
    volumen(M, 3, -2.5, 10.5, 7.5, 0, 12.2, 'concreto', s=[(1, 6.5, 4.4, 7.4), (1, 1.01, 8, 8.01)][:1], e=[(4.4, 5.6, 1, 11.4)], n=[(2.2, 3.1, 1, 11.4)], o=[(3, 8.5, 8.6, 11.2)])
    pano(M, Muro((3, -2.52), (10.5, -2.52)), 7.9, 12.2, 'concreto', [(1, 6.5, 8.3, 11.6)])
    for z in (4.05, 7.95):
        losa(M, 2.2, -5.4, 11.3, -2.5, z + .25, .25, 'blanco', 'piso')
        cables(M, [(2.3, -2.5), (2.3, -5.3), (11.2, -5.3), (11.2, -2.5)], z + .25)
    losa(M, 2.2, -4.6, 11.3, 8.2, 12.6, .4, 'blanco', 'piso')
    cables(M, [(2.4, 8), (2.4, -4.4), (11.1, -4.4), (11.1, 8), (2.4, 8)], 12.6)
    camastros(M, 6, 0, 12.6, 3)
    alberca(M, (-13, -16, 13, -5), (-12, -14.6, -2, -7), -.04, 'concreto', 'piso', '')
    cables(M, [(-12.9, -5), (-12.9, -15.9), (12.9, -15.9), (12.9, -5)], -.04)
    camastros(M, 3, -11.5, -.04, 4)
    jardinera(M, -12.6, 5, -4, 6.4, 4.05, .5, r, 'blanco')
    puerta(M, Muro((12, 6), (-12, 6)), 15.5, 0, 1.6, 3)
    garaje(M, -13, 7.6, -3, 14, 2.9, r, 'concreto', 'pasto', 2)
    patio(M, -2.8, 8, 13, 16)
    patio(M, -13, 14, -2.8, 16)


@modelo(36, 28)
def puente(M, r):
    """Barra de cristal que cruza como puente entre dos volúmenes de piedra; la alberca pasa por debajo."""
    cimiento(M, -17, -7, 17, 8)
    volumen(M, -16, -5, -7, 7, 0, 3.9, 'piedra', s=[(1, 8, .05, 3.4)], o=[(2, 9, .8, 3)], n=[(2, 6, .5, 3)])
    volumen(M, 7, -5, 16, 7, 0, 3.9, 'piedra', s=[(1, 8, .05, 3.4)], e=[(3, 10, .8, 3)])
    losa(M, -17.5, -3.5, 17.5, 5, 4.4, .5, 'blanco', 'piso')
    volumen(M, -14, -2.6, 14, 4, 4.4, 7.8, 'cobre', s='V', n=[(2, 7, 5, 7.4), (10, 18, 4.5, 7.6), (21, 26, 5, 7.4)], e='V', o='V')
    losa(M, -17.5, -4.6, 17.5, 5.6, 8.2, .4, 'blanco', 'pasto')
    cables(M, [(-14, -3.4), (14, -3.4)], 4.4)
    for s in (-1, 1):
        for a in ((s * 11.5 - 4.5, -5.4, s * 11.5 + 4.5, -3.5), (s * 11.5 - 4.5, 5, s * 11.5 + 4.5, 7.4)):
            losa(M, *a, 4.15, .3, 'blanco', 'pasto')
    alberca(M, (-7, -16, 7, 7), (-3.4, -16, 3.4, 2), .0, 'piedra', 'marmol')
    for s in (-1, 1):
        a, b = sorted((s * 7, s * 17))
        M.tapa(rect(a, -13, b, -7), -.05, 'piso')
        M.solidos.append((rect(a, -13, b, -7), -HONDO, -.05))
        volumen(M, a, -13, b, -7, -HONDO, -.05, 'piedra', solido=False, n='nada')
        cables(M, [(s * 7.1, -12.9), (s * 16.9, -12.9), (s * 16.9, -7)], -.05)
    cables(M, [(-3.7, -15.9), (-6.9, -15.9), (-6.9, -13)], 0)
    cables(M, [(3.7, -15.9), (6.9, -15.9), (6.9, -13)], 0)
    camastros(M, 10, -10, -.05, 3)
    camastros(M, -13, -10, -.05, 2)
    puerta(M, Muro((16, 7), (7, 7)), 6, 0)
    garaje(M, -16, 7.4, -6.5, 13.6, 2.9, r, 'piedra', 'pasto', 2)
    jardinera(M, 8, 8.4, 16, 9.4, 0, .5, r, 'piedra')
    patio(M, -6.3, 9.4, 16, 16.5)


@modelo(32, 28)
def cobertizos(M, r):
    """Tres naves de cobre con techos de una sola agua, en alturas distintas."""
    cimiento(M, -15, -6, 15, 8, mat='basalto')
    for x0, x1, y0, y1, za, zb, w in ((-14.5, -5.2, -5, 6, 3.4, 7.2, 'cobre'), (-4.6, 4.6, -7, 7, 4.2, 9.4, 'duela'), (5.2, 14.5, -4, 7, 3.2, 6.4, 'cobre')):
        ventanal(M, Muro((x0, y0), (x1, y0)), .15, x1 - x0 - .15, 0, zb - .5, .25, 2.2)
        M.cara([(x1, y1, 0), (x0, y1, 0), (x0, y1, za), (x1, y1, za)], w, (0, 1, 0))
        for x, s in ((x0, -1), (x1, 1)):
            M.cara([(x, y0 - 1.4, 0) if False else (x, y0, 0), (x, y1, 0), (x, y1, za), (x, y0, zb)], w, (s, 0, 0))
            # Aletas laterales que enmarcan el ventanal
            M.cara([(x, y0 - 1.6, -.5), (x, y0, -.5), (x, y0, zb), (x, y0 - 1.6, zb + 1.6 * (zb - za) / (y1 - y0))], w, (s, 0, 0))
            M.cara([(x - s * .3, y0 - 1.6, -.5), (x - s * .3, y0, -.5), (x - s * .3, y0, zb), (x - s * .3, y0 - 1.6, zb + 1.6 * (zb - za) / (y1 - y0))], w, (-s, 0, 0))
            M.cara([(x, y0 - 1.6, -.5), (x - s * .3, y0 - 1.6, -.5), (x - s * .3, y0 - 1.6, zb + .5), (x, y0 - 1.6, zb + .5)], w, (0, -1, 0))
        k = (zb - za) / (y1 - y0)
        a, b = y0 - 1.9, y1 + .5
        A, B = zb + 1.9 * k, za - .5 * k
        X0, X1 = x0 - .15, x1 + .15
        M.cara([(X0, a, A + .35), (X1, a, A + .35), (X1, b, B + .35), (X0, b, B + .35)], w, (0, 0, 1))
        M.cara([(X0, a, A), (X1, a, A), (X1, b, B), (X0, b, B)], 'duela', (0, 0, -1), ao=[.7] * 4)
        M.cara([(X0, a, A), (X1, a, A), (X1, a, A + .35), (X0, a, A + .35)], 'metal', (0, -1, 0))
        M.cara([(X0, b, B), (X1, b, B), (X1, b, B + .35), (X0, b, B + .35)], 'metal', (0, 1, 0))
        for x, s in ((X0, -1), (X1, 1)):
            M.cara([(x, a, A), (x, b, B), (x, b, B + .35), (x, a, A + .35)], 'metal', (s, 0, 0))
        M.solidos.append((rect(x0, y0, x1, y1), 0, za))
    volumen(M, -5.2, -3, -4.6, 5, 0, 3.2, 'vidrio', solido=False)
    volumen(M, 4.6, -3, 5.2, 5, 0, 3.2, 'vidrio', solido=False)
    alberca(M, (-15, -15.5, 15, -6), (-13, -14.6, 1, -10), -.04, 'basalto', 'piso', '')
    cables(M, [(-14.9, -6), (-14.9, -15.4), (14.9, -15.4), (14.9, -6)], -.04)
    camastros(M, 6, -12, -.04, 4)
    puerta(M, Muro((4.6, 7), (-4.6, 7)), 4.6, 0, 1.8, 3.2, 'cobre')
    garaje(M, 5.6, 8.4, 15, 14.6, 2.9, r, 'basalto', 'pasto', 2)
    jardinera(M, -14.5, 7.4, -6, 8.4, 0, .5, r, 'basalto')
    patio(M, -14.5, 8.6, 5.4, 16)


@modelo(32, 32)
def arcos(M, r):
    """Blanca y de muros gruesos, con arcos hondos y torre: la prima moderna de las casas del centro."""
    cimiento(M, -15, -7, 15, 9)
    volumen(M, -14, -3, 14, 8, 0, 4.0, 'blanco', s='nada', n=[(4, 6, 1, 3), (18, 22, 1, 3)], e=[(3, 8, .8, 3)], o=[(3, 8, .8, 3)])
    ventanal(M, Muro((-14, -3), (14, -3)), 0, 28, 0, 4.0, 0)
    # Portal de arcos al frente
    mu = Muro((-14, -6.5), (14, -6.5))
    n, w, g = 6, 3.7, .7
    paso = 28 / n
    m = 10 if not M.det else 4
    for lado_, o in ((1, 0.), (-1, -g)):
        x = 0.
        for k in range(n):
            u = paso * (k + .5)
            R = w / 2
            za = 1.5
            q = lambda a, b, lo, hi: M.cara([mu.p(a, o, lo), mu.p(b, o, lo), mu.p(b, o, hi), mu.p(a, o, hi)], 'blanco', mu.n3 * lado_)
            q(x, u - R, 0, 4.0)
            for j in range(m):
                a, b = math.pi * j / m, math.pi * (j + 1) / m
                P = [(u - R * math.cos(t), za + R * math.sin(t)) for t in (a, b)]
                M.cara([mu.p(P[0][0], o, P[0][1]), mu.p(P[1][0], o, P[1][1]), mu.p(P[1][0], o, 4.0), mu.p(P[0][0], o, 4.0)], 'blanco', mu.n3 * lado_)
                if lado_ > 0:
                    M.cara([mu.p(P[0][0], 0, P[0][1]), mu.p(P[1][0], 0, P[1][1]), mu.p(P[1][0], -g, P[1][1]), mu.p(P[0][0], -g, P[0][1])], 'blanco', mu.d3 * math.cos((a + b) / 2) - Vector((0, 0, math.sin((a + b) / 2))), ao=[.7] * 4)
            if lado_ > 0:
                for s in (-1, 1):
                    M.cara([mu.p(u + s * R, 0, 0), mu.p(u + s * R, -g, 0), mu.p(u + s * R, -g, za), mu.p(u + s * R, 0, za)], 'blanco', mu.d3 * -s, ao=[.8] * 4)
            x = u + R
        M.cara([mu.p(x, o, 0), mu.p(28, o, 0), mu.p(28, o, 4.0), mu.p(x, o, 4.0)], 'blanco', mu.n3 * lado_)
    for k in range(n + 1):
        u = min(max(paso * k, .3), 27.7)
        M.solidos.append((rect(-14 + u - .45, -6.5, -14 + u + .45, -5.8), 0, 4.0))
    bloque(M, -14.4, -6.8, 14.4, 8.4, 4.0, 4.4, 'blanco', 'piso', 'duela')
    bloque(M, -14.4, -6.8, 14.4, -6.4, 4.4, 5.2, 'blanco')
    volumen(M, -12, 0, 2, 8, 4.4, 7.8, 'blanco', s=[(1.5, 6, 4.5, 7.2), (8, 12.5, 4.5, 7.2)], e=[(2, 6, 4.5, 7.2)], n=[(3, 5, 5.4, 7), (8, 10, 5.4, 7)])
    bloque(M, -12.3, -.3, 2.3, 8.3, 7.8, 8.4, 'blanco', 'azotea')
    volumen(M, 8, 2, 13, 7, 4.4, 11.2, 'blanco', s=[(1.6, 3.4, 8, 10.4)], e=[(1.6, 3.4, 8, 10.4)], n=[(1.6, 3.4, 8, 10.4)], o=[(1.6, 3.4, 8, 10.4)])
    bloque(M, 7.7, 1.7, 13.3, 7.3, 11.2, 11.7, 'blanco', 'azotea')
    alberca(M, (-15, -17, 15, -7), (-8, -17, 8, -11), -.04, 'piedra', 'marmol')
    cables(M, [(-14.9, -7), (-14.9, -16.9), (-8.3, -16.9)], -.04)
    cables(M, [(8.3, -16.9), (14.9, -16.9), (14.9, -7)], -.04)
    camastros(M, 10.8, -12, -.04, 3)
    camastros(M, -12.6, -12, -.04, 2)
    camastros(M, 4.5, -3, 4.4, 2)
    puerta(M, Muro((14, 8), (-14, 8)), 13, 0, 2.0, 3.0)
    garaje(M, -14.5, 9, -5, 15, 2.9, r, 'blanco', 'pasto', 2)
    jardinera(M, 4, 9.2, 13, 10.4, 0, .5, r, 'blanco')
    patio(M, -4.8, 10.6, 14, 17)


# =====================================================================================
#  Exportar
# =====================================================================================
def main():
    args = sys.argv[sys.argv.index('--') + 1:]
    destino = os.path.abspath(args[0])
    os.makedirs(destino, exist_ok=True)
    ficha = os.path.join(destino, 'catalogo.json')
    datos = json.load(open(ficha, encoding='utf-8')) if os.path.exists(ficha) else {}
    for nombre in args[1:] or list(MODELOS):
        f, w, d = MODELOS[nombre]
        bpy.ops.wm.read_factory_settings(use_empty=True)
        cuenta = []
        for det, sufijo in ((0, ''), (1, '_lejos'), (2, '_fondo')):
            M = Malla(det)
            f(M, random.Random(nombre))
            cuenta.append(bc.objeto(nombre + sufijo, M)[1])
            if det == 0:
                for parte in ('adentro', 'claro'):
                    if hasattr(M, parte):
                        bc.objeto(nombre + '_' + parte, getattr(M, parte))
                luces = getattr(M, 'luces', [])
                tapa = bc.oclusor(M)
                alto = max(p.z for q in M.caras for p in q[0])
                bc.solido(nombre + '_solido', M)
        bpy.ops.export_scene.gltf(filepath=os.path.join(destino, nombre + '.glb'), export_format='GLB', export_yup=True, export_apply=False,
                                  export_materials='EXPORT', export_normals=True, export_tangents=False, export_texcoords=True, export_animations=False)
        datos[nombre] = {'ancho': w, 'fondo': d, 'alto': round(alto, 2), 'oclusor': tapa}
        if luces:
            datos[nombre]['luces'] = luces
        print(f'MODELO {nombre}: {cuenta[0]} de cerca, {cuenta[1]} de lejos, {cuenta[2]} al fondo, {alto:.1f} m')
    json.dump(datos, open(ficha, 'w', encoding='utf-8'), indent=1, ensure_ascii=False, sort_keys=True)


if __name__ == '__main__':
    main()
