"""Edificios modernos de la ciudad: torres, hoteles, departamentos, lofts, injertos y casas de barrio.

Uso: blender --background --factory-startup --python tools/build_urbanas.py -- <carpeta> [modelo ...]

Mismo formato que tools/build_colonial.py y los mismos materiales que tools/build_modernas.py.
tools/bake_colonial.gd -- --urbanas los guarda en assets/city/urbanas/. Los `usos` dicen dónde caben:
  torre    29 x 29, una manzana completa
  esquina  18 x 11.4, cuatro por manzana (calle al frente y a la izquierda)
  lote     fachada corrida de los barrios con calles torcidas
  casa     residencial con jardín      nave  bodegas y talleres      canada  casas de La Cañada

Metros, Z arriba, la fachada mira a -Y.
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
import build_modernas as bm  # noqa: E402
import muebles as mb  # noqa: E402
from build_colonial import B_, P_, R_, W_, arcada, centros, cuerpo, piso_portal  # noqa: E402
from colonial_piezas import *  # noqa: E402,F403
from build_modernas import MARCO, bloque, camastros, celosia, rect  # noqa: E402

MODELOS = {}
HONDO = 3.2
PISO = [0., 3.9]  # nivel del primer piso y alto de cada uno: el cuarto que se ve tras el cristal los sigue
LADO = {(1, 0): 3, (-1, 0): 11, (0, 1): 23, (0, -1): 37}


def modelo(w, d, *usos):
    def anota(f):
        MODELOS[f.__name__] = (f, w, d, usos)
        return f
    return anota


# ------------------------------------------------------------------ cristal y muros
def cristal(M, mu, u0, u1, z0, z1, o=0., mat='vidrio'):
    zb, h = PISO
    s = 5.2 * LADO.get((round(mu.d.x), round(mu.d.y)), 5)
    v = lambda z: (z - zb) / h * 3.9
    M.cara([mu.p(u0, o, z0), mu.p(u1, o, z0), mu.p(u1, o, z1), mu.p(u0, o, z1)], mat, mu.n3,
           uv=[(s + u0, v(z0)), (s + u1, v(z0)), (s + u1, v(z1)), (s + u0, v(z1))])


def ventanal(M, mu, u0, u1, z0, z1, d=.12, paso=1.5, mat='vidrio'):
    cristal(M, mu, u0, u1, z0, z1, -d, mat)
    if M.det:
        return
    f = mu.p
    for z in (z0 + .04, z1 - .04):
        M.caja(f, ((u0 + u1) / 2, -d + .04, z), (u1 - u0, .08, .08), 'metal', 0, ('atras', 'der', 'izq', 'arriba' if z > z0 + 1 else 'abajo'))
    n = max(1, round((u1 - u0) / paso))
    for k in range(n + 1):
        u = min(max(u0 + (u1 - u0) * k / n, u0 + .03), u1 - .03)
        M.caja(f, (u, -d + .04, (z0 + z1) / 2), (.06, .08, z1 - z0), 'metal', 0, ('atras', 'arriba', 'abajo'))


bm.ventanal = ventanal


def muro(M, mu, z0, z1, mat, huecos, d=.24):
    if not M.det:
        bm.pano(M, mu, z0, z1, mat, huecos, d)
        return
    M.cara([mu.p(0, 0, z0), mu.p(mu.l, 0, z0), mu.p(mu.l, 0, z1), mu.p(0, 0, z1)], mat, mu.n3)
    for u0, u1, a, b in huecos:
        cristal(M, mu, u0, u1, a, b, .05)


def vanos(l, n, w, a, b, m=.6):
    """n ventanas iguales de ancho w entre las alturas a y b del piso."""
    return lambda z: [(u - w / 2, u + w / 2, z + a, z + b) for u in centros(m, l - m, n)]


def pisos(M, x0, y0, x1, y1, z, n, h, mat, s=None, e=None, t=None, o=None, solido=True):
    """Volumen de n pisos. Cada lado: función de vanos(), 'V' cristal corrido, 'C' muro cortina, 'nada' o None."""
    PISO[:] = [z, h]
    p = rect(x0, y0, x1, y1)
    for i, spec in enumerate((s, e, t, o)):
        mu = Muro(p[i], p[(i + 1) % 4])
        if spec == 'nada':
            continue
        if spec in ('V', 'C'):
            cristal(M, mu, 0, mu.l, z, z + n * h, 0, 'corrida' if spec == 'V' else 'cortina')
        elif spec is None:
            M.cara([mu.p(0, 0, z), mu.p(mu.l, 0, z), mu.p(mu.l, 0, z + n * h), mu.p(0, 0, z + n * h)], mat, mu.n3)
        else:
            for k in range(n):
                muro(M, mu, z + k * h, z + (k + 1) * h, mat, spec(z + k * h))
    if solido:
        M.solidos.append((p, z, z + n * h))
    return z + n * h


def losa(M, x0, y0, x1, y1, z, g=.32, canto='blanco', arriba='azotea', abajo='blanco', solido=False):
    bloque(M, x0, y0, x1, y1, z - g, z, canto, arriba, abajo, solido)


def base(M, P, mat='basalto'):
    for i in range(len(P)):
        mu = Muro(P[i], P[(i + 1) % len(P)])
        M.cara([mu.p(0, 0, -HONDO), mu.p(mu.l, 0, -HONDO), mu.p(mu.l, 0, 0), mu.p(0, 0, 0)], mat, mu.n3)
    M.solidos.append((P, -HONDO, 0.))


def entra(M, mu, u, w=2.):
    c = mu.p(u, 0, 0)
    M.puertas.append([round(q, 3) for q in (c.x, c.y, mu.n.x, mu.n.y, w)])


def bandas(M):
    if not hasattr(M, 'bandas'):
        M.bandas, M.rotulo = [], []
    return M.bandas


def vitrina(M, mu, u0, u1, z1, d, puerta):
    """Paño de cristal de verdad, con un paso libre al centro si es la puerta."""
    f = mu.p
    n = max(3, round((u1 - u0) / 1.7) // 2 * 2 + 1)
    q = lambda k: u0 + (u1 - u0) * k / n
    for k in range(n):
        abierto = puerta and k == n // 2
        alto = 2.6 if abierto else 0.
        M.claro.cara([f(q(k), -d, alto), f(q(k + 1), -d, alto), f(q(k + 1), -d, z1), f(q(k), -d, z1)], 'vidrio', mu.n3)
        M.solidos.append(([tuple(f(u, o, 0)[:2]) for u, o in ((q(k), -d + .06), (q(k + 1), -d + .06), (q(k + 1), -d - .06), (q(k), -d - .06))], alto, z1))
        for z in ((2.6,) if abierto else (.05,)) + (z1 - .05,):
            M.caja(f, ((q(k) + q(k + 1)) / 2, -d, z), (q(k + 1) - q(k), .12, .1), 'metal', 0)
    for k in range(n + 1):
        M.caja(f, (min(max(q(k), u0 + .04), u1 - .04), -d, z1 / 2), (.08, .12, z1), 'metal', 0, ('arriba', 'abajo'))


def comercio(M, mu, u0, u1, z1, r, techo='marquesina', d=.4, abierto=False):
    """Planta baja abierta a la calle: cristal hundido, banda para el letrero y techito."""
    f = mu.p
    PISO[:] = [0., z1]
    if abierto and not M.det:
        vitrina(M, mu, u0, u1, z1 - .75, d, abierto == 'puerta')
    else:
        ventanal(M, mu, u0, u1, .12, z1 - .75, d, 2.1, 'escaparate')
        M.cara([f(u0, -d, 0), f(u1, -d, 0), f(u1, -d, .12), f(u0, -d, .12)], 'basalto', mu.n3)
    if M.det < 2:
        M.cara([f(u0, 0, .01), f(u1, 0, .01), f(u1, -d, .01), f(u0, -d, .01)], 'piso', (0, 0, 1), ao=[.8] * 4)
        M.cara([f(u0, 0, z1 - .75), f(u1, 0, z1 - .75), f(u1, -d, z1 - .75), f(u0, -d, z1 - .75)], 'blanco', (0, 0, -1), ao=[.5] * 4)
        for u, s in ((u0, 1), (u1, -1)):
            M.cara([f(u, 0, 0), f(u, -d, 0), f(u, -d, z1 - .75), f(u, 0, z1 - .75)], 'concreto', mu.d3 * s, ao=[.7] * 4)
    M.caja(f, ((u0 + u1) / 2, .06, z1 - .38), (u1 - u0, .12, .74), 'acento' if r.random() < .6 else 'metal', 0, ('atras',))
    entra(M, mu, (u0 + u1) / 2, min(3., u1 - u0))
    c = f((u0 + u1) / 2, .13, 0)
    bandas(M).append([round(q, 2) for q in (c.x, c.y, mu.n.x, mu.n.y, z1 - .38, u1 - u0)])
    if techo == 'marquesina':
        M.caja(f, ((u0 + u1) / 2, .7, z1 - .86), (u1 - u0 - .2, 1.4, .12), 'metal', 0, ('atras',))
    elif techo == 'toldo' and M.det < 2:
        n = max(1, round((u1 - u0) / 3.4))
        for k in range(n):
            toldo(M, mu, u0 + (u1 - u0) * k / n + .15, u0 + (u1 - u0) * (k + 1) / n - .15, z1 - .72, 1.3, 'acento')


def azotea(M, x0, y0, x1, y1, z, r, mat='blanco', h=.95, piso='azotea', cuarto=True, aire=2, verde=0, pergola=False):
    bandas(M)
    if not M.rotulo:
        M.rotulo = [round(q, 2) for q in ((x0 + x1) / 2, y0, z + h, x1 - x0)]
    P = rect(x0, y0, x1, y1)
    M.tapa(P, z + .02, piso)
    pretil(M, P, z, h, mat, True, .22, mat)
    if M.det == 2:
        if cuarto:
            bloque(M, x1 - 4.2, y1 - 3.8, x1 - .8, y1 - .8, z, z + 2.6, mat, solido=False)
        return
    if cuarto:
        bloque(M, x1 - 4.2, y1 - 3.8, x1 - .8, y1 - .8, z, z + 2.6, mat, 'azotea')
    f = lambda a, b: (lambda u, o, zz: Vector((a + u, b - o, zz)))
    for k in range(aire):
        a, b = r.uniform(x0 + 1.4, x1 - 5.), r.uniform(y0 + (y1 - y0) * .5, y1 - 1.4)
        M.caja(f(a, b), (0, 0, z + .55), (1.3, .9, .9), 'metal', .03, ('abajo',))
        if not M.det:
            M.torno((a, b, z + 1.0), [(.36, 0), (.36, .06), (.1, .06)], 10, 'negro')
    for k in range(verde):
        w = (x1 - x0 - 1.4) / verde
        jardin(M, x0 + .5 + w * k, y0 + .4, x0 + .2 + w * (k + .85), y0 + 1.3, z, .55, r)
    if pergola:
        a0, a1, b0, b1 = x0 + 1., x0 + 1. + (x1 - x0) * .45, y0 + 1.6, y0 + 5.2
        for a in (a0, a1):
            for b in (b0, b1):
                M.caja(MARCO, (a, b, z + 1.35), (.12, .12, 2.7), 'duela', 0, ('abajo', 'arriba'))
        for k in range(9 if not M.det else 3):
            a = a0 + (a1 - a0) * k / (8 if not M.det else 2)
            M.caja(MARCO, (a, (b0 + b1) / 2, z + 2.76), (.08 if not M.det else .3, b1 - b0 + .5, .14), 'duela', 0)
        camastros(M, a0 + 1., b0 + 1., z + .02, 2, sombrilla=False)


def jardin(M, x0, y0, x1, y1, z, h, r, mat='concreto'):
    bloque(M, x0, y0, x1, y1, z, z + h, mat, 'hoja', solido=False)
    if M.det:
        M.caja(MARCO, ((x0 + x1) / 2, (y0 + y1) / 2, z + h + .22), ((x1 - x0) * .92, (y1 - y0) * .9, .45), 'hoja', 0, ('abajo',))
        return
    n = max(1, round((x1 - x0) / 1.5))
    for k in range(n):
        bc.follaje(M, x0 + (x1 - x0) * (k + .5) / n, (y0 + y1) / 2, z + h + .15, .55, r, 9)


def antepecho(M, mu, u0, u1, z, o, tipo='vidrio', h=1.):
    """Barandal de un balcón a distancia o del muro, con sus dos costados."""
    if M.det == 2:
        return
    f = mu.p
    tramos = [(f(u0, o, 0), f(u1, o, 0)), (f(u0, 0, 0), f(u0, o, 0)), (f(u1, o, 0), f(u1, 0, 0))]
    for k, (a, b) in enumerate(tramos):
        m = Muro(a, b)
        if m.l < .1:
            continue
        if tipo == 'vidrio':
            for s in (0,) if k else (0, 1):
                M.cara([m.p(0, 0, z), m.p(m.l, 0, z), m.p(m.l, 0, z + h), m.p(0, 0, z + h)], 'baranda', m.n3 if s == 0 else -m.n3)
            if not M.det:
                M.caja(m.p, (m.l / 2, 0, z + h), (m.l, .05, .05), 'metal', 0, ('der', 'izq'))
        elif tipo == 'muro':
            M.caja(m.p, (m.l / 2, 0, z + h / 2), (m.l, .12, h), 'blanco', 0, ('abajo',))
        else:
            n = max(1, round(m.l / (.14 if not M.det else 1.1)))
            for q in range(n + 1):
                M.barra(m.p(m.l * q / n, 0, z), m.p(m.l * q / n, 0, z + h), .012 if not M.det else .03, 'metal', 3)
            M.caja(m.p, (m.l / 2, 0, z + h), (m.l, .05, .04), 'metal', 0, ('der', 'izq'))


def volado(M, mu, u0, u1, z, o, tipo='vidrio', canto='blanco', g=.2):
    M.caja(mu.p, ((u0 + u1) / 2, o / 2, z - g / 2), (u1 - u0, o, g), canto, 0, ('atras',))
    antepecho(M, mu, u0 + .05, u1 - .05, z, o - .05, tipo)


def aletas(M, mu, u0, u1, z0, z1, n, sal=.35, w=.16, mat='blanco'):
    n = n if M.det < 2 else max(2, n // 3)
    for k in range(n + 1):
        M.caja(mu.p, (u0 + (u1 - u0) * k / n, sal / 2, (z0 + z1) / 2), (w * (1 + M.det), sal, z1 - z0), mat, 0, ('atras', 'abajo'))


def reticula(M, P, z, n, h, vanos_, sal=.55, w=.35, mat='blanco', lados=(0, 1, 2, 3)):
    """Marcos profundos: una losa por piso y pilares corridos sobre el cristal."""
    for i in lados:
        mu = Muro(P[i], P[(i + 1) % len(P)])
        m = vanos_[i % len(vanos_)]
        if M.det == 2:
            continue
        for k in range(m + 1):
            u = min(max(mu.l * k / m, w / 2), mu.l - w / 2)
            M.caja(mu.p, (u, sal / 2, z + n * h / 2), (w, sal, n * h), mat, 0, ('atras', 'abajo'))
        for k in range(n + 1):
            M.caja(mu.p, (mu.l / 2, sal / 2, z + k * h), (mu.l + (2 * sal if k in (0, n) else 0), sal + .01, w), mat, 0, ('atras',))


def poligono(M, P, z0, z1, mat, h, zb=None, solido=True):
    PISO[:] = [z0 if zb is None else zb, h]
    u = 0.
    for i in range(len(P)):
        mu = Muro(P[i], P[(i + 1) % len(P)])
        v = lambda z: (z - PISO[0]) / h * 3.9
        M.cara([mu.p(0, 0, z0), mu.p(mu.l, 0, z0), mu.p(mu.l, 0, z1), mu.p(0, 0, z1)], mat, mu.n3, uv=[(u, v(z0)), (u + mu.l, v(z0)), (u + mu.l, v(z1)), (u, v(z1))])
        u += mu.l
    if solido:
        M.solidos.append((P, z0, z1))


def placa(M, P, z, g, canto='blanco', arriba='piso', abajo='blanco'):
    for i in range(len(P)):
        mu = Muro(P[i], P[(i + 1) % len(P)])
        M.cara([mu.p(0, 0, z - g), mu.p(mu.l, 0, z - g), mu.p(mu.l, 0, z), mu.p(0, 0, z)], canto, mu.n3)
    M.tapa(P, z, arriba)
    M.tapa(P, z - g, abajo, False, ao=[.6] * len(P))


def crece(P, d):
    """Planta convexa agrandada d metros."""
    C, _, sal = bc._ingletes_pub(P)
    return [(c.x + m.x * d, c.y + m.y * d) for c, m in zip(C, sal)]


def podio(M, r, w=14.5, h=5., mat='piedra', techo='marquesina', n=1, h2=4., abierto=False):
    """Dos plantas comerciales que llenan la manzana y su terraza."""
    P = rect(-w, -w, w, w)
    base(M, P)
    for i in range(4):
        mu = Muro(P[i], P[(i + 1) % 4])
        for a, b in ((0, 1.2), (mu.l - 1.2, mu.l), (mu.l / 2 - .6, mu.l / 2 + .6)):
            M.cara([mu.p(a, 0, 0), mu.p(b, 0, 0), mu.p(b, 0, h), mu.p(a, 0, h)], mat, mu.n3)
        comercio(M, mu, 1.2, mu.l / 2 - .6, h, r, techo, abierto=('puerta' if i in (0, 3) else 'fijo') if abierto else False)
        comercio(M, mu, mu.l / 2 + .6, mu.l - 1.2, h, r, techo, abierto=('puerta' if i == 0 else 'fijo') if abierto else False)
        if abierto and not M.det:
            for a, b in ((0, 1.2), (mu.l - 1.2, mu.l), (mu.l / 2 - .6, mu.l / 2 + .6)):
                M.caja(mu.p, ((a + b) / 2, -.3, h / 2 - .2), (b - a - .02, .56, h - .4), mat, 0, ('frente',))
                M.solidos.append(([tuple(mu.p(u, o, 0)[:2]) for u, o in ((a, 0), (b, 0), (b, -.58), (a, -.58))], 0, h))
            M.cara([mu.p(.5, -.45, h - .8), mu.p(mu.l - .5, -.45, h - .8), mu.p(mu.l - .5, -.45, h - .3), mu.p(.5, -.45, h - .3)], 'blanco', -mu.n3, ao=[.7] * 4)
    M.solidos.append((P, h - .3 if abierto and not M.det else 0, h))
    z = h
    if n:
        z = pisos(M, -w, -w, w, w, h, n, h2, mat, *[vanos(2 * w, 6, 3.6, .7, h2 - .6, .8)] * 4)
    return z


def terraza(M, r, w, z, alberca=None, verde=True):
    """Azotea del podio con jardineras en la orilla y alberca."""
    bandas(M)
    M.rotulo = [0., -w, z + .5, 2 * w]
    P = rect(-w, -w, w, w)
    M.tapa(P, z + .01, 'piso')
    pretil(M, P, z, .5, 'blanco', True, .25, 'blanco')
    if M.det < 2:
        for i in range(4):
            mu = Muro(P[i], P[(i + 1) % 4])
            M.cara([mu.p(.3, -.12, z + .5), mu.p(mu.l - .3, -.12, z + .5), mu.p(mu.l - .3, -.12, z + 1.15), mu.p(.3, -.12, z + 1.15)], 'baranda', mu.n3)
    if verde:
        for a, b in ((-w + 1., -w + 7.), (w - 7., w - 1.)):
            jardin(M, a, -w + .7, b, -w + 1.9, z, .5, r)
            jardin(M, a, w - 1.9, b, w - .7, z, .5, r)
    if alberca:
        x0, y0, x1, y1 = alberca
        bloque(M, x0 - .5, y0 - .5, x1 + .5, y1 + .5, z, z + .35, 'marmol', solido=False)
        M.tapa(rect(x0, y0, x1, y1), z + .37, 'agua')
        camastros(M, x0 + .6, y1 + 1.4, z + .02, 4, sombrilla=False)


# =====================================================================================
#  Torres: una manzana cada una
# =====================================================================================
def apila(M, planta, n, h, z, vuelo=1.3, tipo='vidrio', canto='blanco', g=.28):
    """Pisos con losa volada alrededor. planta(k) da la planta del cristal en el piso k."""
    if M.det == 2:
        paso = 4
        for k in range(0, n, paso):
            q = min(paso, n - k)
            P = crece(planta(k + q / 2), vuelo * .8)
            poligono(M, P, z + k * h, z + (k + q) * h, 'balcones', h, z)
            M.tapa(P, z + (k + q) * h, 'azotea')
        return z + n * h
    for k in range(n):
        P = planta(k)
        poligono(M, P, z + k * h, z + (k + 1) * h - g, 'corrida', h, z + k * h)
        Q = crece(planta(k + .5 if k < n - 1 else k), vuelo)
        placa(M, Q, z + (k + 1) * h, g, canto, 'piso' if k < n - 1 else 'azotea', 'blanco')
        if k < n - 1:
            u = 0
            R = crece(Q, -.08)
            for i in range(len(R)):
                mu = Muro(R[i], R[(i + 1) % len(R)])
                M.cara([mu.p(0, 0, z + (k + 1) * h), mu.p(mu.l, 0, z + (k + 1) * h), mu.p(mu.l, 0, z + (k + 1) * h + 1.), mu.p(0, 0, z + (k + 1) * h + 1.)], 'baranda', mu.n3)
    return z + n * h


@modelo(29, 29, 'torre', 'hotel')
def t_vela(M, r):
    """Hotel en forma de vela: la fachada al frente se curva y un costado se recoge hacia arriba."""
    z = podio(M, r, 14.5, 5.4, 'marmol', 'marquesina', 1, 4.2)
    terraza(M, r, 14.5, z, (-12., -11.5, 3., -8.5))
    n, h = 17, 3.5

    def planta(k):
        t = max(0., min(1., k / (n + 1)))
        xr = 11.5 - 9. * t ** 2.3
        xl = -11.5 + 1.2 * t
        m = 8
        P = [(xl + (xr - xl) * j / m, -1. - 4.6 * math.sin(math.pi * (j + .35) / (m + .7)) * (1 - .25 * t)) for j in range(m + 1)]
        return P + [(xr, 9.), (xl, 9.)]
    a = apila(M, planta, n, h, z, .9)
    P = planta(n)
    poligono(M, crece(P, -.8), a, a + 3., 'cortina', 3.9)
    placa(M, P, a + 3.3, .3)
    # El mástil del costado alto
    bloque(M, -13.2, 1., -11.4, 8., z, a + 8., 'blanco')
    M.caja(MARCO, (-12.3, .97, (z + a) / 2 + 3), (.3, .06, a - z), 'luz', 0, ('atras', 'der', 'izq'))
    M.barra((-12.3, 4.5, a + 8), (-12.3, 4.5, a + 17), .12, 'metal', 6)


@modelo(29, 29, 'torre', 'oficina')
def t_prisma(M, r):
    """Oficinas: cuadrada abajo, girada 45 grados arriba; ocho triángulos de cristal."""
    P = rect(-13, -13, 13, 13)
    base(M, P)
    z = 7.
    PISO[:] = [0, 7.]
    q = 10.5
    pisos(M, -q, -q, q, q, 0, 1, z, 'vidrio', 'V', 'V', 'V', 'V')
    M.tapa(P, z - .02, 'duela', False, ao=[.7] * 4)
    M.tapa(P, .02, 'piso')
    for a in (-12.2, -4.1, 4.1, 12.2):
        for b in (-12.2, 12.2):
            for x, y in ((a, b), (b, a)):
                M.torno((x, y, 0), [(.42, 0), (.42, z)], 12, 'blanco')
    for i in range(4):
        entra(M, Muro(P[i], P[(i + 1) % 4]), 13., 5.)
    H = 3.9 * 19
    T = [(0, -13.), (13., 0), (0, 13.), (-13., 0)]
    v = lambda p: (p[2] - z)
    for i in range(4):
        a, b = P[i], P[(i + 1) % 4]
        t0, t1 = T[i], T[(i + 1) % 4]
        mu = Muro(a, b)
        u = 26. * i
        M.cara([(*a, z), (*b, z), (*t0, z + H)], 'cortina', mu.n3, uv=[(u, 0), (u + 26, 0), (u + 13, H)])
        c = Vector((b[0], b[1], 0))
        M.cara([(*b, z), (*t1, z + H), (*t0, z + H)], 'cortina', c, uv=[(u + 13, 0), (u + 13 + 9.2, H), (u + 13 - 9.2, H)])
        for s, e in (((*a, z), (*t0, z + H)), ((*b, z), (*t0, z + H))):
            M.barra(s, e, .16, 'blanco', 4)
    poligono(M, T, z + H, z + H + 4.5, 'cortina', 3.9)
    M.tapa(T, z + H + 2., 'azotea')
    M.tapa(T, z + H + 4.5, 'azotea') if M.det == 2 else None
    M.solidos.append((P, 0, z + H * .55))
    M.solidos.append((T, z + H * .55, z + H + 2.))
    M.barra((0, 0, z + H + 2.), (0, 0, z + H + 17.), .22, 'metal', 6)


@modelo(29, 29, 'torre', 'depas')
def t_balcones(M, r):
    """Departamentos blancos con balcones ondulados."""
    z = podio(M, r, 14.5, 4.8, 'blanco', 'toldo', 0)
    terraza(M, r, 14.5, z, (-13., 9., -3., 12.4))
    n, h = 15, 3.3
    x, y0, y1 = 11.8, -8., 5.
    PISO[:] = [z, h]
    a = pisos(M, -x, y0, x, y1, z, n, h, 'blanco', 'V', vanos(13, 2, 1.8, .9, 2.6, 1.5), 'V', vanos(13, 2, 1.8, .9, 2.6, 1.5))
    m = 14 if not M.det else 7
    for k in range(1, n + 1) if M.det < 2 else ():
        zz = z + k * h
        for s in (-1, 1):
            Y = y0 if s < 0 else y1
            on = [(-x - .3 + (2 * x + .6) * j / m, Y + s * (1.35 + .85 * math.sin(TAU * j / m * 1.5 + k * .8))) for j in range(m + 1)]
            P = on + [(x + .3, Y - s * .02), (-x - .3, Y - s * .02)]
            if s > 0:
                P = P[::-1]
            placa(M, P, zz, .24, 'blanco', 'piso' if k < n else 'azotea', 'blanco')
            for p, q in zip(on, on[1:]) if k < n else ():
                mu = Muro(p, q) if s < 0 else Muro(q, p)
                M.cara([mu.p(0, -.05, zz), mu.p(mu.l, -.05, zz), mu.p(mu.l, -.05, zz + 1.), mu.p(0, -.05, zz + 1.)], 'baranda', mu.n3)
    if M.det == 2:
        for s, Y in ((-1, y0), (1, y1)):
            mu = Muro((-x, Y - 1.2), (x, Y - 1.2)) if s < 0 else Muro((x, Y + 1.2), (-x, Y + 1.2))
            PISO[:] = [z, h]
            cristal(M, mu, 0, mu.l, z, a, 0, 'balcones')
    azotea(M, -x, y0, x, y1, a, r, pergola=True, verde=2)


@modelo(29, 29, 'torre', 'depas', 'hotel')
def t_gemela(M, r):
    """Dos placas de distinta altura con marcos profundos sobre un podio con alberca."""
    z = podio(M, r, 14.5, 5., 'basalto', 'marquesina', 1, 4.)
    terraza(M, r, 14.5, z, (-2.2, -10., 2.2, 8.))
    for x0, x1, n in ((-13.4, -4.4, 15), (4.4, 13.4, 11)):
        P = rect(x0, -12., x1, 12.)
        h = 3.4
        lad = 'V' if M.det < 2 else 'nada'
        a = pisos(M, x0, -12., x1, 12., z, n, h, 'blanco', lad, lad, lad, lad)
        if M.det == 2:
            poligono(M, P, z, a, 'reticula', h, z, False)
        reticula(M, P, z, n, h, (3, 7, 3, 7), .7, .32)
        azotea(M, x0, -12., x1, 12., a + .16, r, aire=3, verde=1)


@modelo(29, 29, 'torre', 'oficina')
def t_cobre(M, r):
    """Oficinas con aletas de cobre y remate escalonado."""
    P = rect(-13.5, -13.5, 13.5, 13.5)
    base(M, P)
    M.tapa(P, .02, 'piso')
    for i in range(4):
        mu = Muro(rect(-11, -11, 11, 11)[i], rect(-11, -11, 11, 11)[(i + 1) % 4])
        comercio(M, mu, 0, mu.l, 5.6, r, 'marquesina', 0.)
    M.solidos.append((rect(-11, -11, 11, 11), 0, 5.6))
    z = 5.6
    for w, n in ((11., 9), (8.4, 4)):
        a = pisos(M, -w, -w, w, w, z, n, 3.9, 'vidrio', 'C', 'C', 'C', 'C')
        Q = rect(-w, -w, w, w)
        for i in range(4):
            mu = Muro(Q[i], Q[(i + 1) % 4])
            aletas(M, mu, .1, mu.l - .1, z, a + (1.1 if w > 9 else 3.), round(w * 1.3), .55, .1, 'cobre')
        M.tapa(Q, a + .02, 'piso' if w > 9 else 'azotea')
        if w > 9 and M.det < 2:
            for s in (-1, 1):
                jardin(M, -8, s * 9.9 - .5, 8, s * 9.9 + .5, a, .5, r)
        z = a
    bloque(M, -4, -4, 4, 4, z, z + 3.4, 'cobre')


@modelo(29, 29, 'torre', 'hotel')
def t_hotel(M, r, abierto=False):
    """Hotel en L de nueve pisos, con balcones de colores alternados y alberca en la terraza."""
    z = podio(M, r, 14.5, 5., 'blanco', 'toldo', 0, abierto=abierto)
    terraza(M, r, 14.5, z, (-10., -9., 2., -4.))
    h, n = 3.4, 9
    a = z
    for (x0, y0, x1, y1), caras in (((-14, 4, 14, 14), (0, 2)), ((5, -14, 14, 4), (1, 3))):
        a = pisos(M, x0, y0, x1, y1, z, n, h, 'blanco', 'V' if 0 in caras else vanos(x1 - x0, 2, 1.6, .9, 2.6), 'V' if 1 in caras else vanos(y1 - y0, 2, 1.6, .9, 2.6),
                  'V' if 2 in caras else 'nada', 'V' if 3 in caras else vanos(y1 - y0, 2, 1.6, .9, 2.6))
        P = rect(x0, y0, x1, y1)
        for i in caras:
            mu = Muro(P[i], P[(i + 1) % 4])
            l = mu.l - (10 if i == 0 else 0)
            m = round(l / 3.6)
            if M.det == 2:
                PISO[:] = [z, h]
                cristal(M, mu, 0, mu.l, z, a, .9, 'balcones')
                continue
            for k in range(n):
                zz = z + k * h
                M.caja(mu.p, (l / 2, .7, zz), (l, 1.4, .2), 'blanco', 0, ('atras',))
                for j in range(m):
                    u0, u1 = l * j / m, l * (j + 1) / m
                    if (j * 2 + k * 3) % 5 < 2:
                        M.cara([mu.p(u0 + .1, 1.36, zz + .1), mu.p(u1 - .1, 1.36, zz + .1), mu.p(u1 - .1, 1.36, zz + 1.1), mu.p(u0 + .1, 1.36, zz + 1.1)], 'acento', mu.n3)
                    else:
                        M.cara([mu.p(u0 + .1, 1.36, zz + .1), mu.p(u1 - .1, 1.36, zz + .1), mu.p(u1 - .1, 1.36, zz + 1.1), mu.p(u0 + .1, 1.36, zz + 1.1)], 'baranda', mu.n3)
            for j in range(m + 1):
                M.caja(mu.p, (min(max(l * j / m, .1), l - .1), .7, z + n * h / 2), (.2, 1.4, n * h), 'blanco', 0, ('atras', 'abajo', 'arriba'))
            M.caja(mu.p, (l / 2, .7, a), (l + .2, 1.5, .3), 'blanco', 0, ('atras',))
    azotea(M, -14, 4, 14, 14, a, r, aire=4)
    azotea(M, 5, -14, 14, 4, a, r, aire=2, cuarto=False, pergola=True)
    bloque(M, 11, 8, 14.4, 14.4, z, a + 5., 'acento')
    return z, a


@modelo(29, 29, 'unico')
def hotel_mar(M, r):
    """El mismo hotel con vestíbulo recorrible, elevador a la alberca y a la azotea."""
    if not M.det:
        mb.abre(M)
    z, a = t_hotel(M, r, True)
    if M.det:
        return
    D, w, h = M.adentro, 14., 5.
    follaje = bc.follaje
    D.tapa(rect(-w, -w, w, w), .03, 'marmol', ao=[.85] * 4)
    D.tapa(rect(-w, -w, w, w), h - .31, 'blanco', False, ao=[.75] * 4)
    M.solidos.append((rect(-w, -w, w, w), -.5, .03))
    # Núcleo de servicio con los elevadores
    for (x0, y0, x1, y1), mat in (((3., 4.4, 13.4, 13.4), 'duela'), ((-13.4, 11.6, 3., 13.4), 'duela')):
        P = rect(x0, y0, x1, y1)
        for i in range(4):
            mu = Muro(P[i], P[(i + 1) % 4])
            D.cara([mu.p(0, 0, 0), mu.p(mu.l, 0, 0), mu.p(mu.l, 0, h - .3), mu.p(0, 0, h - .3)], mat, mu.n3, ao=[.8] * 4)
        M.solidos.append((P, 0, h - .3))
    mb.elevador(M, 5.2, 4.4, .03, 0.)
    mb.elevador(M, 7.6, 4.4, .03, 0.)
    M.paradas = [[5.2, 3.5, .1, -3., 1.6, z + .1, 'Elevador a la alberca'], [-3., 1.6, z + .1, 5.2, 3.5, .1, 'Elevador al vestíbulo'],
                 [7.6, 3.5, .1, 2., 8.5, a + .1, 'Elevador a la azotea'], [2., 8.5, a + .1, 7.6, 3.5, .1, 'Elevador al vestíbulo']]
    # Caseta del elevador en la terraza
    bloque(M, -4.2, 2.2, -1.8, 3.9, z, z + 2.8, 'blanco', 'azotea')
    mb.elevador(M, -3., 2.2, z + .02, 0.)
    bloque(M, .8, 9.2, 3.2, 11., a, a + 2.8, 'blanco', 'azotea')
    mb.elevador(M, 2., 9.2, a + .02, 0.)
    # Los pretiles de la terraza y de la azotea sí detienen
    for P, zz, hh in ((rect(-14.5, -14.5, 14.5, 14.5), z, 1.15), (rect(-14, 4, 14, 14), a, .95), (rect(5, -14, 14, 4), a, .95)):
        for i in range(4):
            mu = Muro(P[i], P[(i + 1) % 4])
            if zz == a and i == (0 if P[0][1] > 0 else 2):
                # Las dos alas de la azotea se comunican
                if i == 0:
                    M.solidos.append((rect(-14, 4, 5, 4.2), a, a + .95))
                continue
            M.solidos.append(([tuple(mu.p(u, o, 0)[:2]) for u, o in ((0, 0), (mu.l, 0), (mu.l, -.24), (0, -.24))], zz, zz + hh))
    # Recepción
    f = mb.barra(M, -7., 8.6, .03, 0., 6., 0, 'marmol')
    for u in (-1.8, 0., 1.8):
        D.caja(f, (u, -.1, 1.28), (.5, .05, .34), 'negro', .01)
        mb.silla(M, *f(u, -.8, 0)[:2], .03, 0., 'tela_gris', .2)
    bm.celosia(D, Muro((-12.8, 11.58), (-1.2, 11.58)), 0, 11.6, .3, 4.2, .3, .12, 'madera')
    for u in (-2., 0., 2.):
        mb.colgante(M, -7. + u, 8.6, h - .3, 1.7, .24)
    # Dos salas de espera, tapetes y plantas
    for x, y, tela, alf in ((-8., -4.5, 'tela_azul', 'tela_ocre'), (-8., 2.2, 'tela_gris', 'alfombra')):
        mb.tapete(M, x, y, .03, 0., 5.2, 4., alf)
        mb.sofa(M, x, y + 1.5, .03, 0., 2.8, tela)
        mb.sofa(M, x, y - 1.6, .03, math.pi, 2.8, tela)
        mb.mesa(M, x, y, .03, 0., 1.4, .8, .36, 'marmol', 'cobre')
        mb.florero(M, x, y, .39)
        for s in (-1, 1):
            mb.lampara(M, x + s * 2.1, y + 1.6, .03, 1.5)
    # Bar y desayunador del lado de la calle
    mb.barra(M, 10.6, -.8, .03, math.pi, 5., 5, 'duela')
    mb.librero(M, 10.6, 1.4, .03, 0., 5., 2.6, r)
    for k in range(5):
        mb.colgante(M, 8.6 + k, -.8, h - .3, 1.6, .16)
    for x, y in ((5.4, -9.6), (9.2, -9.6), (12., -6.6), (5.4, -5.6)):
        mb.mesa(M, x, y, .03, .4, .8, .8, .74, 'marmol', 'cobre')
        for k in range(3):
            t = TAU * k / 3 + x
            mb.silla(M, x + .8 * math.sin(t), y - .8 * math.cos(t), .03, t + math.pi, ('tela_azul', 'tela_ocre')[k % 2])
    # Columnas forradas de cobre y la lámpara grande
    for x, y in ((-2.2, -8.), (-2.2, 1.5), (2.4, -8.)):
        D.torno((x, y, 0), [(.34, 0), (.34, h - .3)], 16, 'cobre')
        mb.choca(M, mb.marco(x, y), 0, 0, .6, .6, 0, h)
    for k, rr in enumerate((1.5, 1.05, .6)):
        zz = h - 1.1 - .32 * k
        D.torno((0, -4.2, zz), [(rr, 0), (rr, .1), (rr - .08, .1), (rr - .08, 0)], 28, 'cobre')
        D.torno((0, -4.2, zz - .01), [(rr - .07, 0), (rr - .01, 0)], 28, 'luz')
        for q in range(3):
            t = TAU * q / 3
            D.barra((rr * math.cos(t), -4.2 + rr * math.sin(t), zz + .1), (0, -4.2, h - .3), .006, 'metal', 3)
    for x, y in ((-12.6, -12.6), (12.6, -12.6), (-12.6, 6.), (1.8, 3.2), (-1.2, -12.8), (1.2, -12.8)):
        mb.planta(M, x, y, .03, r, 1.4, follaje)
    mb.tapete(M, 0, -10.4, .03, 0., 2.6, 5.4, 'alfombra')
    for x, y in ((-8., -4.), (-7., 6.), (0, -4.), (9., -6.), (6.4, 2.)):
        mb.luz(M, x, y, 3.6, 10., 1.)


@modelo(29, 29, 'torre', 'depas', 'oficina')
def t_terrazas(M, r):
    """Escalonado: cada dos pisos se recoge y deja una terraza plantada."""
    z = podio(M, r, 14.5, 4.8, 'piedra', 'toldo', 0)
    h = 3.5
    x0, y0, x1, y1 = -14.5, -14.5, 14.5, 14.5
    for k in range(5):
        M.tapa(rect(x0, y0, x1, y1), z + .02, 'piso')
        if M.det < 2:
            jardin(M, x0 + .2, y0 + .2, x1 - .2, y0 + 1.1, z, .7, r, 'blanco')
            jardin(M, x0 + .2, y0 + 1.2, x0 + 1.1, y1 - 1.2, z, .7, r, 'blanco') if k % 2 else jardin(M, x1 - 1.1, y0 + 1.2, x1 - .2, y1 - .3, z, .7, r, 'blanco')
        else:
            M.caja(MARCO, ((x0 + x1) / 2, y0 + .6, z + .55), (x1 - x0, 1., 1.1), 'hoja', 0, ('abajo',))
        x0 += 2.6 if k % 2 else 1.6
        x1 -= 1.5 if k % 2 else 2.7
        y0 += 2.9
        y1 -= .5
        a = pisos(M, x0, y0, x1, y1, z, 2, h, 'blanco', 'V', 'V', vanos(x1 - x0, 5, 1.8, .8, 2.7), 'V')
        P = rect(x0, y0, x1, y1)
        reticula(M, P, z, 2, h, (6, 5, 6, 5), .45, .28, 'blanco', (0, 1, 3))
        z = a + .14
    azotea(M, x0, y0, x1, y1, z, r, aire=2, verde=1)


@modelo(29, 29, 'torre', 'lofts', 'centro')
def t_ladrillo(M, r):
    """Manzana de ladrillo de seis pisos con ventanas de taller, esquina de cristal y patio."""
    w, d = 14.5, 10.
    P = rect(-w, -w, w, w)
    base(M, P)
    h0, h, n = 5., 3.6, 5
    M.tapa(rect(-w, -w, w, w), .02, 'piso')
    top = h0 + n * h
    for i in range(4):
        mu = Muro(P[i], P[(i + 1) % 4])
        for a, b in ((0, .8), (mu.l - .8, mu.l), (9.4, 10.2), (18.8, 19.6)):
            M.cara([mu.p(a, 0, 0), mu.p(b, 0, 0), mu.p(b, 0, h0), mu.p(a, 0, h0)], 'ladrillo', mu.n3)
        for a, b in ((.8, 9.4), (10.2, 18.8), (19.6, mu.l - .8)):
            comercio(M, mu, a, b, h0, r, 'toldo' if i % 2 else 'marquesina')
        PISO[:] = [h0, h]
        for k in range(n):
            muro(M, mu, h0 + k * h, h0 + (k + 1) * h, 'ladrillo', vanos(mu.l, 7, 2.7, .7, 3.1, .5)(h0 + k * h), .3)
        if M.det < 2:
            for u in [.35] + [mu.l * q / 7 for q in range(1, 7)] + [mu.l - .35]:
                pilastra(M, mu, u, h0, top - .5, .55, .14, 'ladrillo', False)
            for k in range(n):
                M.caja(mu.p, (mu.l / 2, .04, h0 + k * h + .6), (mu.l - .4, .1, .18), 'cantera', 0, ('atras',))
        cornisa(M, [P[i], P[(i + 1) % 4]], top, 'ladrillo', 'ladrillo')
    q = w - d
    Q = [(-q, q), (q, q), (q, -q), (-q, -q)]
    for i in range(4):
        mu = Muro(Q[i], Q[(i + 1) % 4])
        PISO[:] = [h0, h]
        cristal(M, mu, 0, mu.l, h0, top, 0, 'corrida')
    for x0, y0, x1, y1 in ((-w, -w, w, -q), (-w, q, w, w), (-w, -q, -q, q), (q, -q, w, q)):
        M.tapa(rect(x0, y0, x1, y1), top + .02, 'azotea')
        M.solidos.append((rect(x0, y0, x1, y1), 0, top))
    pretil(M, P, top, .8, 'ladrillo', True, .3, 'cantera')
    pretil(M, Q, top, .7, 'ladrillo', True, .3, 'cantera')
    M.tapa(rect(-q, -q, q, q), h0, 'pasto')
    pisos(M, -12., -12.5, -3., -6., top, 1, 3.6, 'metal', 'V', 'V', 'V', 'V')
    losa(M, -12.6, -13.1, -2.4, -5.4, top + 3.9, .3, 'metal')
    for x, y in ((9., 9.), (4., 10.)):
        M.torno((x, y, top + 1.6), [(1.25, 0), (1.25, 2.4), (0, 3.3)], 12, 'duela')
        for a, b in ((-.8, -.8), (.8, -.8), (.8, .8), (-.8, .8)):
            M.barra((x + a, y + b, top), (x + a, y + b, top + 1.7), .07, 'metal')


# =====================================================================================
#  Esquinas de manzana: 18 x 11.4, calle al frente y a la izquierda
# =====================================================================================
X, Y = 9., 5.7
E = rect(-X, -Y, X, Y)


def planta_baja(M, r, h, mat, techo='marquesina', partes=3, P=E, d=.4):
    """Comercios al frente y a la izquierda; muro atrás y del lado del vecino."""
    base(M, P)
    m0, m3 = Muro(P[0], P[1]), Muro(P[3], P[0])
    for mu, n in ((m0, partes), (m3, max(1, partes - 1))):
        w = .5
        for k in range(n + 1):
            u = min(max(mu.l * k / n, w / 2), mu.l - w / 2)
            M.cara([mu.p(u - w / 2, 0, 0), mu.p(u + w / 2, 0, 0), mu.p(u + w / 2, 0, h), mu.p(u - w / 2, 0, h)], mat, mu.n3)
        for k in range(n):
            a = max(mu.l * k / n + w / 2, w)
            b = min(mu.l * (k + 1) / n - w / 2, mu.l - w)
            comercio(M, mu, a, b, h, r, techo, d)
    for i in (1, 2):
        mu = Muro(P[i], P[i + 1])
        PISO[:] = [0, h]
        muro(M, mu, 0, h, mat, [] if i == 1 else [(u - .7, u + .7, 1., 2.8) for u in centros(1, mu.l - 1, 3)])
    M.solidos.append((P, 0, h))


@modelo(18, 11.4, 'esquina', 'moderno', 'oficina')
def e_vidrio(M, r):
    """Caja de cristal dentro de un marco blanco."""
    planta_baja(M, r, 4.8, 'blanco', partes=2)
    z = pisos(M, -X, -Y, X, Y, 4.8, 5, 3.9, 'concreto', 'C', vanos(11.4, 3, 1.8, 1., 3.), vanos(18, 5, 1.8, 1., 3.), 'C')
    m0, m3 = Muro(E[0], E[1]), Muro(E[3], E[0])
    for mu in (m0, m3):
        for u in (.3, mu.l - .3):
            M.caja(mu.p, (u, .3, (4.8 + z) / 2), (.6, .6, z - 4.8 + .6), 'blanco', 0, ('atras',))
        for q in (4.8, z):
            M.caja(mu.p, (mu.l / 2, .3, q), (mu.l + .6, .6, .6), 'blanco', 0, ('atras',))
    aletas(M, m0, 6.2, 11.8, 5.1, z - .3, 7, .35, .08, 'metal')
    azotea(M, -X, -Y, X, Y, z + .3, r, aire=3)


@modelo(18, 11.4, 'esquina', 'moderno', 'depas')
def e_marcos(M, r):
    planta_baja(M, r, 4.6, 'blanco', 'toldo')
    n, h = 6, 3.3
    fr = 'V' if M.det < 2 else 'nada'
    z = pisos(M, -X, -Y, X, Y, 4.6, n, h, 'blanco', fr, vanos(11.4, 3, 1.6, .9, 2.6), vanos(18, 5, 1.7, .9, 2.6), fr)
    if M.det == 2:
        PISO[:] = [4.6, h]
        for a, b in ((E[0], E[1]), (E[3], E[0])):
            mu = Muro(a, b)
            cristal(M, mu, 0, mu.l, 4.6, z, .4, 'reticula')
    reticula(M, E, 4.6, n, h, (5, 3, 5, 3), .8, .3, 'blanco', (0, 3))
    m0 = Muro(E[0], E[1])
    for k in range(n):
        for j in range(5):
            if (j + k * 2) % 4 == 0 and M.det < 2:
                celosia(M, m0, 18 * j / 5 + .3, 18 * (j + .55) / 5, 4.6 + k * h + .16, 4.6 + (k + 1) * h - .16, .2, .1)
    azotea(M, -X, -Y, X, Y, z + .15, r, verde=2, pergola=True)


@modelo(18, 11.4, 'esquina', 'moderno', 'lofts', 'aduana', 'centro')
def e_lofts(M, r):
    """Ladrillo con ventanas de taller, losas de concreto a la vista y tanque de agua."""
    planta_baja(M, r, 4.8, 'ladrillo', 'marquesina')
    z = 4.8
    h, n = 3.7, 4
    top = pisos(M, -X, -Y, X, Y, z, n, h, 'ladrillo', vanos(18, 5, 2.7, .5, 3.1, .4), vanos(11.4, 3, 1.6, .9, 2.9), vanos(18, 4, 2.2, .7, 3.), vanos(11.4, 3, 2.7, .5, 3.1, .4))
    for i, m in ((0, 5), (3, 3)):
        mu = Muro(E[i], E[(i + 1) % 4])
        for k in range(n + 1):
            M.caja(mu.p, (mu.l / 2, .05, z + k * h), (mu.l + .1, .12, .34), 'concreto', 0, ('atras',))
        if M.det < 2:
            for q in range(m + 1):
                pilastra(M, mu, min(max(mu.l * q / m, .2), mu.l - .2), z, top, .4, .1, 'ladrillo', False)
    azotea(M, -X, -Y, X, Y, top, r, 'ladrillo', aire=2)
    M.torno((-5.5, 1.8, top + 2.2), [(1.4, 0), (1.4, 2.6), (0, 3.7)], 14, 'duela')
    for a, b in ((-.95, -.95), (.95, -.95), (.95, .95), (-.95, .95)):
        M.barra((-5.5 + a, 1.8 + b, top), (-5.5 + a, 1.8 + b, top + 2.3), .09, 'metal')


@modelo(18, 11.4, 'esquina', 'moderno', 'depas', 'malecon')
def e_balcones(M, r):
    """Departamentos altos con balcones que cambian de lado en cada piso."""
    planta_baja(M, r, 4.6, 'concreto', 'marquesina', 2)
    n, h, z = 7, 3.2, 4.6
    top = pisos(M, -X, -Y, X, Y, z, n, h, 'blanco', vanos(18, 4, 3.4, .1, 2.6, .5), vanos(11.4, 3, 1.5, .9, 2.5), vanos(18, 5, 1.6, .9, 2.5), vanos(11.4, 2, 3.4, .1, 2.6, .8))
    m0, m3 = Muro(E[0], E[1]), Muro(E[3], E[0])
    for k in range(n) if M.det < 2 else range(0, n, 2):
        q = z + k * h + .1
        a, b = (.4, 10.4) if k % 2 else (7.6, 17.6)
        volado(M, m0, a, b, q, 1.5, 'vidrio')
        volado(M, m3, *((.6, 6.4) if k % 2 else (5., 10.8)), q, 1.4, 'vidrio')
        if M.det < 2:
            u = 12.2 if k % 2 else 1.
            celosia(M, m0, u, u + 4.6, q, q + h - .25, .24, .08)
    azotea(M, -X, -Y, X, Y, top, r, verde=3, pergola=True)


@modelo(18, 11.4, 'esquina', 'injerto', 'centro', 'moderno')
def e_injerto(M, r):
    """Casona de dos plantas conservada con tres pisos de cristal retraídos encima."""
    al = cuerpo(M, E, [5., 4.4], [
        [[P_(u, 1.5, 3.4, t='puerta_vidrio', arco='rebajado', cejilla=True) for u in centros(.3, 17.7, 6)], [B_(u, balcon=True, cejilla=True) for u in centros(.3, 17.7, 6)]],
        None, [[P_(3), P_(14)], [W_(u) for u in centros(1, 17, 4)]],
        [[P_(u, 1.5, 3.4, t='puerta_vidrio', arco='rebajado', cejilla=True) for u in centros(.3, 11.1, 4)], [B_(u, balcon=True, cejilla=True) for u in centros(.3, 11.1, 4)]]], rnd=r)
    cornisa(M, [E[3], E[0], E[1]], al, 'rica', 'cantera', denticulos=True)
    pretil(M, E, al, .5, 'muro', True)
    M.tapa(E, al + .02, 'piso')
    g = 1.7
    top = pisos(M, -X + g, -Y + g, X - .4, Y - .4, al, 3, 3.6, 'metal', 'C', 'V', 'V', 'C')
    m0, m3 = Muro((-X + g, -Y + g), (X - .4, -Y + g)), Muro((-X + g, Y - .4), (-X + g, -Y + g))
    for k in (1, 2, 3):
        for mu in (m0, m3):
            M.caja(mu.p, (mu.l / 2 , .15, al + 3.6 * k), (mu.l + .6, .3, .22), 'metal', 0, ('atras',))
    aletas(M, m0, .1, m0.l - .1, al, top, 9, .3, .07, 'cobre')
    aletas(M, m3, .1, m3.l - .1, al, top, 5, .3, .07, 'cobre')
    azotea(M, -X + g, -Y + g, X - .4, Y - .4, top, r, 'metal', .8, aire=2, cuarto=False)


@modelo(18, 11.4, 'esquina', 'injerto', 'centro', 'moderno', 'aduana')
def e_injerto2(M, r):
    """Fachada vieja de una planta y, detrás, cajas blancas encimadas que salen al frente."""
    al = cuerpo(M, E, [5.4], [
        [[R_(2.), P_(5., 2., 3.7, t='porton', arco='medio', clave=True), R_(8.), P_(11., t='puerta_vidrio', arco='medio', w=1.7, h=3.4), P_(14., t='puerta_vidrio', arco='medio', w=1.7, h=3.4), R_(16.6)]],
        None, [[P_(3), W_(8), P_(14)]], [[R_(2.2), P_(5.7, 1.6, 3.4, t='puerta_vidrio', arco='medio'), R_(9.2)]]], mat='sillar', rnd=r)
    cornisa(M, [E[3], E[0], E[1]], al, 'sencilla', 'cantera')
    pretil(M, E, al, .6, 'sillar', True)
    M.tapa(E, al + .02, 'piso')
    z = al + .5
    for k, (x0, x1, y0) in enumerate(((-7.6, 5.4, -4.4), (-5., 8.7, -5.9), (-8.4, 3., -4.9))):
        a = pisos(M, x0, y0, x1, 5.3, z, 1, 3.5, 'blanco', [vanos(x1 - x0, 3, 3., .5, 2.9), lambda q, w=x1 - x0: [(.7, w - .7, q + .5, q + 2.9)], vanos(x1 - x0, 2, 4., .5, 2.9)][k],
                  vanos(5.3 - y0, 2, 2., .7, 2.8), vanos(x1 - x0, 3, 1.8, .7, 2.6), vanos(5.3 - y0, 2, 2., .7, 2.8))
        losa(M, x0 - .05, y0 - .05, x1 + .05, 5.35, a + .12, .3, 'blanco', 'piso', 'duela')
        M.tapa(rect(x0, y0, x1, 5.3), z, 'duela', False, ao=[.6] * 4)
        z = a + .12
    azotea(M, -8.4, -4.9, 3., 5.3, z, r, cuarto=True, aire=1)


@modelo(18, 11.4, 'esquina', 'moderno', 'barrio')
def e_cajas(M, r):
    """Cajas de color encimadas y corridas."""
    planta_baja(M, r, 4.4, 'concreto', 'toldo')
    z, h = 4.4, 3.3
    for k, (a, b, c, m) in enumerate(((0, .0, 0, 'muro'), (.9, 1.3, .3, 'blanco'), (0, .3, 1.2, 'acento'), (2.4, 0, .4, 'blanco'))):
        x0, x1, y0 = -X + a, X - b, -Y + c
        w, d = x1 - x0, Y - y0
        t = pisos(M, x0, y0, x1, Y, z, 1, h, m, vanos(w, 3 + k % 2, 2.8 - .5 * (k % 2), .6, 2.7), vanos(d, 2, 1.7, .8, 2.6), vanos(w, 4, 1.7, .8, 2.6), vanos(d, 2, 2.8, .6, 2.7))
        M.tapa(rect(x0, y0, x1, Y), t, 'piso')
        M.tapa(rect(x0, y0, x1, Y), z, 'blanco', False, ao=[.6] * 4)
        z = t
    azotea(M, -X + 2.4, -Y + .4, X, Y, z, r, pergola=True)


@modelo(18, 11.4, 'esquina', 'moderno', 'hotel', 'malecon', 'loma')
def e_arcos(M, r):
    """Hotel de cinco pisos con arcos lisos en todas las plantas: lenguaje viejo, dibujo nuevo."""
    M.tono = 0
    n0, n3 = 6, 4
    ar = lambda l, n, w, h, z, t: [V(u=u, w=w, z=z, h=h, arco='medio', t=t, marco='plano', d=.45) for u in centros(.35, l - .35, n)]
    fre = [ar(18, n0, 2.2, 4., 0., 'liso')] + [ar(18, n0, 1.9, 2.75, .15, 'liso') for _ in range(4)]
    izq = [ar(11.4, n3, 2.2, 4., 0., 'liso')] + [ar(11.4, n3, 1.9, 2.75, .15, 'liso') for _ in range(4)]
    tr = [[P_(4), P_(14)]] + [[W_(u, 1.3, 1.6, marco='plano') for u in centros(1, 17, 5)] for _ in range(4)]
    de = [[]] + [[W_(u, 1.3, 1.6, marco='plano') for u in centros(1, 10.4, 3)] for _ in range(4)]
    al = cuerpo(M, E, [5., 3.5, 3.5, 3.5, 3.5], [fre, de, tr, izq], zoc=None, rnd=r)
    for i, m in ((0, n0), (3, n3)):
        mu = Muro(E[i], E[(i + 1) % 4])
        entra(M, mu, mu.l / 2, mu.l * .5)
        for v in [v for fila in (fre if i == 0 else izq) for v in fila]:
            PISO[:] = [v.z, 3.5]
            cristal(M, mu, v.u - v.w / 2, v.u + v.w / 2, v.z, v.z + v.h - v.w / 2, -.45 if M.det < 2 else .03)
        for k in range(4) if M.det < 1 else ():
            for u in centros(.35, mu.l - .35, m):
                antepecho(M, mu, u - .95, u + .95, 5.15 + 3.5 * k, .12, 'fierro')
    azotea(M, -X, -Y, X, Y, al, r, 'muro', 1.1, verde=2, pergola=True)


# =====================================================================================
#  Lotes de fachada corrida
# =====================================================================================
def lote_pb(M, w, d, h, mat, r, techo='toldo', puerta_u=None, atras=True):
    P = rect(-w / 2, -d / 2, w / 2, d / 2)
    base(M, P)
    m = Muro(P[0], P[1])
    for a, b in ((0, .4), (w - .4, w)):
        M.cara([m.p(a, 0, 0), m.p(b, 0, 0), m.p(b, 0, h), m.p(a, 0, h)], mat, m.n3)
    comercio(M, m, .4, w - .4, h, r, techo)
    PISO[:] = [0, h]
    for i in (1, 2, 3):
        mu = Muro(P[i], P[(i + 1) % 4])
        muro(M, mu, 0, h, mat, [(mu.l / 2 - .8, mu.l / 2 + .8, 1., 2.7)] if i == 2 else [])
    M.solidos.append((P, 0, h))
    return P


@modelo(7.4, 10, 'lote', 'moderno', 'loma', 'barrio')
def l_cubo(M, r):
    """Casa angosta de tres pisos: cochera de duela, caja blanca volada y terraza."""
    w, d = 3.7, 5.
    P = rect(-w, -d, w, d)
    base(M, P)
    m = Muro(P[0], P[1])
    PISO[:] = [0, 3.2]
    muro(M, m, 0, 3.2, 'concreto', [(5.6, 6.7, .1, 2.7)])
    M.caja(m.p, (2.7, .04, 1.35), (4.4, .1, 2.7), 'duela', 0, ('atras',))
    entra(M, m, 6.1, 1.2)
    for i in (1, 2, 3):
        mu = Muro(P[i], P[(i + 1) % 4])
        muro(M, mu, 0, 3.2, 'concreto', [(2, 5.4, .3, 2.7)] if i == 2 else [])
    M.solidos.append((P, 0, 3.2))
    a = pisos(M, -w, -d - .7, w, d, 3.2, 1, 3.4, 'blanco', lambda z: [(.5, 5., z + .4, z + 2.9)], vanos(10.7, 2, 1.2, 1., 2.5), vanos(7.4, 2, 1.6, .8, 2.6), vanos(10.7, 2, 1.2, 1., 2.5))
    M.tapa(rect(-w, -d - .7, w, d), 3.2, 'duela', False, ao=[.6] * 4)
    M.tapa(rect(-w, -d - .7, w, d), a + .02, 'piso')
    mm = Muro((-w, -d - .7), (w, -d - .7))
    celosia(M, mm, 5.2, 7.2, 3.2, a, .2, .08)
    antepecho(M, mm, .1, 7.3, a, -.08, 'vidrio')
    b = pisos(M, -w, -d + 2.4, w - 1.6, d, a, 1, 3.1, 'blanco', 'V', vanos(7.6, 2, 1.2, .9, 2.4), vanos(5.8, 2, 1.2, .9, 2.4), vanos(7.6, 2, 1.2, .9, 2.4))
    losa(M, -w - .05, -d + 1.2, w - 1.2, d + .05, b + .25, .25, 'blanco', 'azotea', 'duela')
    jardin(M, w - 1.4, -d, w - .3, d - .5, a, .5, r) if M.det < 2 else None


@modelo(11, 10.4, 'lote', 'moderno', 'depas', 'malecon')
def l_depas(M, r):
    w, d = 11, 10.4
    lote_pb(M, w, d, 4., 'blanco', r)
    n, h = 4, 3.1
    a = pisos(M, -w / 2, -d / 2, w / 2, d / 2, 4., n, h, 'blanco', lambda z: [(.5, 5.2, z + .1, z + 2.5), (6.6, 8., z + .8, z + 2.4), (8.7, 10.3, z + .8, z + 2.4)], vanos(d, 3, 1.2, .9, 2.3), vanos(w, 4, 1.4, .8, 2.4), vanos(d, 3, 1.2, .9, 2.3))
    m = Muro((-w / 2, -d / 2), (w / 2, -d / 2))
    for k in range(n) if M.det < 2 else ():
        volado(M, m, .2, 5.5, 4.1 + k * h, 1.4, ('vidrio', 'fierro')[k % 2])
    M.caja(m.p, (6., .1, 4 + n * h / 2), (.7, .2, n * h), 'acento', 0, ('atras',))
    azotea(M, -w / 2, -d / 2, w / 2, d / 2, a, r, verde=1, aire=2)


@modelo(10, 10.4, 'lote', 'moderno', 'lofts', 'centro', 'aduana')
def l_loft(M, r):
    w, d = 10, 10.4
    lote_pb(M, w, d, 4.5, 'ladrillo', r, 'marquesina')
    n, h = 3, 3.6
    a = pisos(M, -w / 2, -d / 2, w / 2, d / 2, 4.5, n, h, 'ladrillo', vanos(w, 3, 2.5, .5, 3., .3), vanos(d, 2, 1.4, 1., 2.6), vanos(w, 3, 2., .6, 2.8), vanos(d, 2, 1.4, 1., 2.6))
    m = Muro((-w / 2, -d / 2), (w / 2, -d / 2))
    for k in range(n + 1):
        M.caja(m.p, (w / 2, .05, 4.5 + k * h), (w, .12, .3), 'concreto', 0, ('atras',))
    cornisa(M, [(-w / 2, -d / 2), (w / 2, -d / 2)], a, 'ladrillo', 'ladrillo')
    b = pisos(M, -w / 2 + .6, -d / 2 + 2.6, w / 2 - .6, d / 2 - .2, a, 1, 3.2, 'metal', 'V', 'V', 'V', 'V')
    M.tapa(rect(-w / 2, -d / 2, w / 2, d / 2), a + .02, 'piso')
    pretil(M, rect(-w / 2, -d / 2, w / 2, d / 2), a, .9, 'ladrillo', True, .25, 'concreto')
    losa(M, -w / 2 + .2, -d / 2 + 1.8, w / 2 - .2, d / 2, b + .3, .3, 'metal', 'azotea', 'duela')


@modelo(9, 10, 'lote', 'moderno', 'oficina', 'malecon')
def l_vidrio(M, r):
    w, d = 9, 10
    lote_pb(M, w, d, 4.2, 'concreto', r, 'marquesina')
    a = pisos(M, -w / 2, -d / 2, w / 2, d / 2, 4.2, 3, 3.6, 'concreto', 'C', vanos(d, 2, 1.4, 1., 2.7), vanos(w, 3, 1.6, .9, 2.7), vanos(d, 2, 1.4, 1., 2.7))
    m = Muro((-w / 2, -d / 2), (w / 2, -d / 2))
    for u in (.25, w - .25):
        M.caja(m.p, (u, .25, (4.2 + a) / 2 + .3), (.5, .5, a - 4.2 + .6), 'concreto', 0, ('atras',))
    M.caja(m.p, (w / 2, .25, a + .3), (w, .5, .6), 'concreto', 0, ('atras',))
    aletas(M, m, .6, w - .6, 4.2, a, 10, .3, .07, 'duela')
    azotea(M, -w / 2, -d / 2, w / 2, d / 2, a, r, 'concreto')


@modelo(10, 10, 'lote', 'injerto', 'centro', 'moderno')
def l_injerto(M, r):
    """Casa vieja de una planta con un cristal de dos pisos encima, metido un poco."""
    w, d = 5., 5.
    P = rect(-w, -d, w, d)
    al = cuerpo(M, P, [5.], [[[R_(1.8, cejilla=True), P_(5., 1.7, 3.5, t='porton', arco='medio', clave=True), R_(8.2, cejilla=True)]], None, [[P_(3), W_(7)]], None], rnd=r)
    cornisa(M, [P[0], P[1]], al, 'sencilla', 'cantera')
    pretil(M, P, al, .55, 'muro', True)
    M.tapa(P, al + .02, 'piso')
    a = pisos(M, -w + .5, -d + 1.5, w - .5, d - .3, al, 2, 3.3, 'metal', 'V', vanos(8.2, 2, 1.5, .8, 2.5), 'V', vanos(8.2, 2, 1.5, .8, 2.5))
    m = Muro((-w + .5, -d + 1.5), (w - .5, -d + 1.5))
    volado(M, m, 0, m.l, al + 3.3, .9, 'vidrio', 'metal', .15)
    losa(M, -w + .2, -d + .5, w - .2, d, a + .3, .3, 'metal', 'azotea', 'duela')


@modelo(8, 10, 'lote', 'moderno', 'depas', 'barrio')
def l_marco(M, r):
    w, d = 4., 5.
    lote_pb(M, 8, 10, 3.9, 'concreto', r)
    n, h = 3, 3.2
    fr = 'V' if M.det < 2 else 'nada'
    a = pisos(M, -w, -d, w, d, 3.9, n, h, 'concreto', fr, vanos(10, 2, 1.3, .9, 2.4), vanos(8, 3, 1.3, .9, 2.4), vanos(10, 2, 1.3, .9, 2.4))
    P = rect(-w, -d, w, d)
    if M.det == 2:
        PISO[:] = [3.9, h]
        cristal(M, Muro(P[0], P[1]), 0, 8, 3.9, a, .3, 'reticula')
    reticula(M, P, 3.9, n, h, (2,), .7, .26, 'concreto', (0,))
    m = Muro(P[0], P[1])
    for k in range(n) if M.det < 2 else ():
        antepecho(M, m, .3, 3.8, 3.9 + k * h + .13, .55, 'fierro')
        celosia(M, m, 4.3, 7.8, 3.9 + k * h + .15, 3.9 + (k + 1) * h - .15, .22, .1) if k % 2 == 0 else antepecho(M, m, 4.2, 7.7, 3.9 + k * h + .13, .55, 'fierro')
    azotea(M, -w, -d, w, d, a + .13, r, 'concreto', verde=1)


@modelo(8.4, 10, 'lote', 'moderno', 'barrio', 'centro')
def l_color(M, r):
    """Casa de color con un cuerpo volado y ventanas de distinto tamaño."""
    w, d = 4.2, 5.
    lote_pb(M, 8.4, 10, 3.8, 'muro', r)
    f1 = lambda z: [(.8, 3.4, z + .5, z + 2.6), (4.6, 5.6, z + 1.4, z + 2.4), (6.4, 7.6, z + .2, z + 2.5)]
    f2 = lambda z: [(.8, 1.9, z + .2, z + 2.5), (3., 6., z + 1., z + 2.5)]
    a = pisos(M, -w, -d, w, d, 3.8, 1, 3.2, 'muro', f1, vanos(10, 2, 1.2, .9, 2.3), vanos(8.4, 3, 1.3, .9, 2.4), vanos(10, 2, 1.2, .9, 2.3))
    b = pisos(M, -w, -d, w, d, a, 1, 3.2, 'muro', f2, vanos(10, 2, 1.2, .9, 2.3), vanos(8.4, 3, 1.3, .9, 2.4), vanos(10, 2, 1.2, .9, 2.3))
    m = Muro((-w, -d), (w, -d))
    volado(M, m, 5.9, 8.1, a + .1, .95, 'fierro')
    volado(M, m, 6.1, 7.9, 3.9, .8, 'fierro')
    M.caja(m.p, (2.1, .2, 5.4), (3., .4, 2.5), 'acento', 0, ('atras',))
    PISO[:] = [3.8, 3.2]
    cristal(M, m, .85, 3.35, 4.4, 6.4, .42)
    azotea(M, -w, -d, w, d, b, r, 'muro', aire=1, verde=1)


@modelo(6.2, 9, 'lote', 'moderno', 'barrio', 'loma', 'poco_fondo')
def l_angosta(M, r):
    w, d = 3.1, 4.5
    P = rect(-w, -d, w, d)
    base(M, P)
    m = Muro(P[0], P[1])
    PISO[:] = [0, 3.1]
    muro(M, m, 0, 3.1, 'muro', [(.5, 3.6, .9, 2.5), (4.5, 5.6, .05, 2.5)])
    entra(M, m, 5., 1.2)
    for i in (1, 2, 3):
        muro(M, Muro(P[i], P[(i + 1) % 4]), 0, 3.1, 'muro', [])
    M.solidos.append((P, 0, 3.1))
    a = pisos(M, -w, -d, w, d, 3.1, 2, 3., 'muro', lambda z: [(.7, 5.5, z + .3, z + 2.5)], vanos(9, 2, 1., 1., 2.2), vanos(6.2, 2, 1.2, .9, 2.3), vanos(9, 2, 1., 1., 2.2))
    if M.det < 2:
        celosia(M, m, .7, 3., 3.3, a - .5, .2, .1)
        volado(M, m, 3.1, 5.7, 3.3, .8, 'fierro')
    M.tapa(P, a + .02, 'piso')
    pretil(M, P, a, .9, 'muro', True, .2, 'blanco')
    bloque(M, 0., 1., w, d, a, a + 2.5, 'blanco', 'azotea')
    jardin(M, -w + .3, -d + .3, w - .3, -d + 1., a, .4, r) if M.det < 2 else None


# =====================================================================================
#  Casas con jardín: Las Curvas y Lomas del Mar
# =====================================================================================
@modelo(15, 11, 'casa')
def c_volado(M, r):
    base(M, rect(-7, -5, 7, 5), 'piedra')
    a = pisos(M, -7, -3.4, 5, 5, 0, 1, 3.2, 'piedra', lambda z: [(4.6, 11.4, .1, 2.8)], vanos(8.4, 2, 1.8, .6, 2.6), vanos(12, 3, 2., .6, 2.6), vanos(8.4, 2, 1.8, .6, 2.6))
    m = Muro((-7, -3.4), (5, -3.4))
    M.caja(m.p, (2.4, .05, 1.35), (3.6, .1, 2.7), 'duela', 0, ('atras',))
    entra(M, m, 6., 2.)
    losa(M, -7.3, -5.2, 7.4, 5.2, 3.5, .35, 'blanco', 'piso', 'duela', True)
    b = pisos(M, -4.5, -5, 7.2, 4.6, 3.5, 1, 3.2, 'blanco', lambda z: [(.8, 10.9, z + .2, z + 2.8)], vanos(9.6, 2, 2.4, .6, 2.6), vanos(11.7, 3, 1.8, .8, 2.5), vanos(9.6, 2, 2.4, .6, 2.6))
    losa(M, -5., -5.9, 7.7, 5., b + .4, .4, 'blanco', 'azotea', 'duela', True)
    M.tapa(rect(-7, -5, 7, 5), .02, 'piso')
    for x in (5.8, 7.):
        bm.columna_fina(M, x, -4.6, 0, 3.2, .08)


@modelo(14, 11, 'casa')
def c_dos_aguas(M, r):
    """Dos naves de techo inclinado, una de duela y otra blanca, unidas por un cristal."""
    base(M, rect(-7, -5, 7, 5), 'piedra')
    M.tapa(rect(-7, -5, 7, 5), .02, 'piso')
    for x0, x1, y0, h, s, mat in ((-6.8, -1.4, -4.8, 5.4, 2.6, 'duela'), (1.4, 6.8, -3.2, 3.4, 2.6, 'blanco')):
        w = x1 - x0
        a = pisos(M, x0, y0, x1, 5, 0, 1, h, mat, 'V', vanos(5 - y0, 3, 1.4, .8, 2.5), vanos(w, 2, 1.4, .8, 2.5), vanos(5 - y0, 3, 1.4, .8, 2.5))
        xm = (x0 + x1) / 2
        for y, sg in ((y0, -1), (5, 1)):
            M.cara([(x0, y, h), (x1, y, h), (xm, y, h + s)], 'vidrio' if sg < 0 else mat, (0, sg, 0))
        for a_, sg in ((x0, -1), (x1, 1)):
            e = a_ + sg * .25
            ze = h - s * .25 / (w / 2)
            for dz, n in ((.2, 1), (0, -1)):
                M.cara([(e, y0 - .5, ze + dz), (e, 5.3, ze + dz), (xm, 5.3, h + s + dz), (xm, y0 - .5, h + s + dz)], 'metal' if n > 0 else 'duela', (sg * s * n, 0, w / 2 * n))
            M.cara([(e, y0 - .5, ze), (xm, y0 - .5, h + s), (xm, y0 - .5, h + s + .2), (e, y0 - .5, ze + .2)], 'metal', (0, -1, 0))
            M.cara([(e, y0 - .5, ze), (e, 5.3, ze), (e, 5.3, ze + .2), (e, y0 - .5, ze + .2)], 'metal', (sg, 0, 0))
    pisos(M, -1.4, -2, 1.4, 4.4, 0, 1, 3., 'vidrio', 'V', 'nada', 'V', 'nada')
    losa(M, -1.6, -3.4, 1.6, 4.6, 3.2, .2, 'metal', 'azotea', 'duela')
    entra(M, Muro((-1.4, -5), (1.4, -5)), 1.4, 2.2)


@modelo(15, 12, 'casa')
def c_cubos(M, r):
    base(M, rect(-7.2, -5.6, 7.2, 5.6), 'concreto')
    M.tapa(rect(-7.2, -5.6, 7.2, 5.6), .02, 'piso')
    a = pisos(M, -7, -3, 7, 5.4, 0, 1, 3.1, 'blanco', lambda z: [(.8, 5.4, .1, 2.7), (8.4, 13.2, .1, 2.7)], vanos(8.4, 2, 1.6, .7, 2.5), vanos(14, 4, 1.8, .7, 2.5), vanos(8.4, 2, 1.6, .7, 2.5))
    M.tapa(rect(-7, -3, 7, 5.4), a + .02, 'piso')
    pretil(M, rect(-7, -3, 7, 5.4), a, .35, 'blanco', True, .2, 'blanco')
    pisos(M, -7.2, -4.8, -.6, 3, a, 1, 3.3, 'muro', lambda z: [(.9, 5.7, z + .5, z + 2.8)], vanos(7.8, 2, 1.6, .7, 2.5), vanos(6.6, 2, 1.4, .7, 2.5), vanos(7.8, 2, 1.6, .7, 2.5))
    M.tapa(rect(-7.2, -4.8, -.6, 3), a, 'duela', False, ao=[.7] * 4)
    azotea(M, -7.2, -4.8, -.6, 3, a + 3.3, r, 'muro', .3, cuarto=False, aire=1)
    pisos(M, 2.4, 0, 7, 5.4, a, 1, 2.9, 'duela', 'V', vanos(5.4, 1, 2., .7, 2.4), vanos(4.6, 1, 2., .7, 2.4), vanos(5.4, 1, 2., .7, 2.4))
    losa(M, 2.1, -1.4, 7.3, 5.6, a + 3.2, .3, 'blanco', 'azotea', 'duela')
    entra(M, Muro((-7, -5.6), (7, -5.6)), 7., 2.)


@modelo(16, 11, 'casa')
def c_patio(M, r):
    """Una planta en L alrededor de un árbol, techo delgado y muro de piedra a la calle."""
    base(M, rect(-7.8, -5.2, 7.8, 5.2), 'piedra')
    M.tapa(rect(-7.8, -5.2, 7.8, 5.2), .02, 'piso')
    pisos(M, -7.6, 0, 7.6, 5, 0, 1, 3.2, 'blanco', 'V', vanos(5, 1, 2.4, .7, 2.6), vanos(15.2, 4, 1.8, .7, 2.5), vanos(5, 1, 2.4, .7, 2.6))
    pisos(M, 2.6, -5, 7.6, 0, 0, 1, 3.2, 'blanco', vanos(5, 1, 3.2, .5, 2.7), vanos(5, 2, 1.2, .8, 2.5), 'nada', 'V')
    losa(M, -8., -1.4, 8., 5.4, 3.55, .35, 'blanco', 'pasto', 'duela', True)
    losa(M, 1.8, -5.6, 8., -1.4, 3.55, .35, 'blanco', 'pasto', 'duela', True)
    bloque(M, -7.8, -5.2, -1.6, -4.8, 0, 1.9, 'piedra')
    if M.det < 2:
        M.barra((-3.4, -2.8, 0), (-3.2, -2.7, 2.6), .11, 'duela', 6)
        bc.follaje(M, -3.2, -2.7, 3.6, 1.7, r, 34)
    entra(M, Muro((-7.8, -5.2), (7.8, -5.2)), 8., 2.)


# =====================================================================================
#  Bodegas y talleres
# =====================================================================================
@modelo(20, 13, 'nave', 'aduana')
def n_sierra(M, r):
    """Taller de ladrillo con techo de diente de sierra."""
    x, y = 10., 6.5
    P = rect(-x, -y, x, y)
    base(M, P, 'ladrillo')
    h = 6.
    PISO[:] = [0, h]
    m = Muro(P[0], P[1])
    muro(M, m, 0, h, 'ladrillo', [(1., 5., 1., 4.8), (7.6, 12.4, .05, 4.6), (15., 19., 1., 4.8)], .35)
    entra(M, m, 10., 4.6)
    for i in (1, 2, 3):
        mu = Muro(P[i], P[(i + 1) % 4])
        muro(M, mu, 0, h, 'ladrillo', vanos(mu.l, 3 if i != 2 else 4, 2.6, 1.6, 4.6)(0), .35)
    M.solidos.append((P, 0, h))
    n = 4
    for k in range(n):
        a, b = -x + 20 * k / n, -x + 20 * (k + 1) / n
        M.cara([(a, -y, h), (a, y, h), (a, y, h + 2.4), (a, -y, h + 2.4)], 'corrida', (-1, 0, 0))
        M.cara([(a, -y - .2, h + 2.45), (a, y + .2, h + 2.45), (b, y + .2, h + .1), (b, -y - .2, h + .1)], 'lamina', (2.4, 0, 5))
        for yy, s in ((-y, -1), (y, 1)):
            M.cara([(a, yy, h), (b, yy, h), (a, yy, h + 2.4)], 'ladrillo', (0, s, 0))
            M.barra((a, yy + s * .05, h + 2.4), (b, yy + s * .05, h + .05), .12, 'concreto', 4)
    M.caja(m.p, (10, .8, 5.), (6, 1.6, .16), 'metal', 0, ('atras',))
    for u in (.2, 6.3, 13.7, 19.8):
        pilastra(M, m, u, 0, h - .1, .5, .16, 'ladrillo', False)
    M.torno((7.5, 4.4, h), [(.9, 0), (.65, 11.), (.85, 11.2), (.85, 11.8)], 12, 'ladrillo')


@modelo(18, 11.4, 'esquina', 'aduana', 'nave')
def n_lofts(M, r):
    """Bodega de piedra convertida: arcos abajo y dos pisos de lámina negra y cristal arriba."""
    al = cuerpo(M, E, [5.6], [
        [[P_(u, 2.5, 4.3, t='puerta_vidrio', arco='rebajado', jamba=.3, sale=.07, clave=True) for u in centros(.4, 17.6, 4)]], None,
        [[P_(4), P_(14)]], [[P_(u, 2.5, 4.3, t='puerta_vidrio', arco='rebajado', jamba=.3, sale=.07, clave=True) for u in centros(.4, 11, 2)]]], mat='mamposteria', zoc=None, rnd=r)
    M.tapa(E, al + .02, 'piso')
    cornisa(M, [E[3], E[0], E[1]], al, 'ladrillo', 'ladrillo')
    x0, x1 = -X + .9, X - .5
    a = pisos(M, x0, -Y + .9, x1, Y - .3, al, 2, 3.4, 'lamina', vanos(x1 - x0, 4, 3.2, .4, 2.9, .4), vanos(10.2, 3, 1.8, .8, 2.7), vanos(x1 - x0, 4, 2., .8, 2.7), vanos(10.2, 2, 3.2, .4, 2.9))
    m = Muro((x0, -Y + .9), (x1, -Y + .9))
    for k in (0, 2):
        volado(M, m, 1. + k * 4.2, 4.6 + k * 4.2, al + 3.4, 1.1, 'fierro', 'metal', .14)
    ym = .3
    for y, s in ((-Y + .4, -1), (Y, 1)):
        M.cara([(x0 - .3, y, a), (x1 + .3, y, a), (x1 + .3, ym, a + 2.3), (x0 - .3, ym, a + 2.3)], 'lamina', (0, s * 2.3, 5.5))
    for x, s in ((x0, -1), (x1, 1)):
        M.cara([(x, -Y + .4, a), (x, Y, a), (x, ym, a + 2.2)], 'lamina', (s, 0, 0))


@modelo(12.4, 9, 'nave', 'aduana', 'lote', 'moderno')
def n_contenedores(M, r):
    """Mercadito y oficinas hechos con contenedores."""
    base(M, rect(-6.2, -4.5, 6.2, 4.5), 'concreto')
    M.tapa(rect(-6.2, -4.5, 6.2, 4.5), .02, 'piso')
    H = 2.75
    lista = [(-6.1, -3.2, 0, 'acento', 1), (-6.1, .4, 0, 'lamina', 1), (-3.6, -4.3, 1, 'muro', 1), (-6.1, .6, 1, 'acento', 1), (-1.4, -2., 2, 'lamina', 1)]
    for x, y, k, mat, _ in lista:
        z = .05 + H * k
        l = 9.4 if k == 1 and mat == 'muro' else (7.4 if k == 2 else 12.2)
        PISO[:] = [z, 3.4]
        P = rect(x, y, x + l, y + 2.9)
        for i in range(4):
            mu = Muro(P[i], P[(i + 1) % 4])
            hu = [(1., 4., z + .3, z + 2.3), (l - 3.6, l - .8, z + .3, z + 2.3)] if i == 0 else ([(.3, 2.6, z + .25, z + 2.4)] if i in (1, 3) else [])
            if M.det:
                muro(M, mu, z, z + H - .05, mat, hu)
            else:
                bm.pano(M, mu, z, z + H - .05, mat, hu, .1)
        M.tapa(P, z + H - .05, mat)
        M.tapa(P, z, 'metal', False, ao=[.5] * 4)
        M.solidos.append((P, z, z + H - .05))
        if M.det < 2:
            for a, b in ((x + .06, y + .06), (x + l - .06, y + .06)):
                M.caja(MARCO, (a, b - .04, z + H / 2), (.14, .14, H), 'metal', 0, ('atras',))
    if M.det < 2:
        bm.cables(M, [(-6., 3.4), (-6., -4.2 + 1.1), (-3.7, -3.1)], 2 * H - H + .05)
        for k in range(12 if not M.det else 4):
            M.caja(MARCO, (5.4, -4.2 + 3.4 * k / 12, .12 + 2.7 * k / 12), (1., .3, .06), 'metal', 0)
    entra(M, Muro((-6.2, -4.5), (6.2, -4.5)), 6.2, 4.)


# =====================================================================================
#  La Cañada: casas chicas de color, pensadas para encimarse en la ladera
# =====================================================================================
def ventana_g(M, mu, u, z, w=.95, h=1.35, balcon_=False):
    """Vano chico con marco de cantera y, a veces, balconcito."""
    f = mu.p
    if M.det:
        cristal(M, mu, u - w / 2, u + w / 2, z, z + h, .05)
        return
    PISO[:] = [z - .8, 2.8]
    cristal(M, mu, u - w / 2, u + w / 2, z, z + h, .02)
    for a, b, l, k in ((u, z + h + .07, w + .3, .14), (u, z - .06, w + .36, .12)):
        M.caja(f, (a, .06, b), (l, .12, k), 'cantera', .01, ('atras',))
    for s in (-1, 1):
        M.caja(f, (u + s * (w / 2 + .06), .05, z + h / 2), (.12, .1, h), 'cantera', 0, ('atras', 'arriba', 'abajo'))
    M.caja(f, (u, .04, z + h / 2), (.05, .05, h), 'madera', 0, ('atras', 'arriba', 'abajo'))
    if balcon_:
        volado(M, mu, u - w / 2 - .35, u + w / 2 + .35, z - .04, .55, 'fierro', 'cantera', .12)


def casa_g(M, r, cuerpos, puerta_u):
    """cuerpos: [(x0, y0, x1, y1, z0, alto, material, tono)] de abajo hacia arriba."""
    for n, (x0, y0, x1, y1, z0, h, mat) in enumerate(cuerpos):
        P = rect(x0, y0, x1, y1)
        if n == 0 or z0 < .1:
            base(M, P, 'mamposteria')
        n_pisos = max(1, round(h / 2.9))
        for i in range(4):
            mu = Muro(P[i], P[(i + 1) % 4])
            M.cara([mu.p(0, 0, z0), mu.p(mu.l, 0, z0), mu.p(mu.l, 0, z0 + h), mu.p(0, 0, z0 + h)], mat, mu.n3, man=[0, 0, .5, .5])
            m = max(1, round(mu.l / 2.4))
            for k in range(n_pisos):
                for u in centros(.3, mu.l - .3, m):
                    if i == 0 and z0 < .1 and k == 0 and abs(u - puerta_u) < 1.3:
                        continue
                    if i and r.random() < .35:
                        continue
                    ventana_g(M, mu, u, z0 + k * 2.9 + (.95 if not (k and i == 0) else .3), 1. if i == 0 else .8, 1.35 if not (k and i == 0) else 2.1, k > 0 and i == 0 and r.random() < .6)
        M.tapa(P, z0 + h + .01, 'azotea')
        pretil(M, P, z0 + h, .55, mat, True, .18, 'cantera')
        M.solidos.append((P, z0, z0 + h))
    x0, y0, x1, y1 = cuerpos[0][:4]
    mu = Muro((x0, y0), (x1, y0))
    M.caja(mu.p, (puerta_u, .03, 1.15), (1.05, .08, 2.3), 'madera', 0, ('atras',))
    for s in (-1, 1):
        M.caja(mu.p, (puerta_u + s * .62, .06, 1.2), (.18, .14, 2.4), 'cantera', 0, ('atras',))
    M.caja(mu.p, (puerta_u, .06, 2.46), (1.5, .16, .22), 'cantera', 0, ('atras',))
    entra(M, mu, puerta_u, 1.3)


def techo_g(M, r, x, y, z):
    if M.det == 2:
        return
    if r.random() < .6:
        M.torno((x, y, z), [(.5, 0), (.5, 1.), (.2, 1.2), (0, 1.22)], 10, 'negro')
    if not M.det:
        for k in range(3):
            maceta(M, x + .9 + .5 * k, y - .6, z, 1.1)


@modelo(6.4, 7.4, 'canada', 'lote', 'barrio', 'poco_fondo')
def g_torre(M, r):
    casa_g(M, r, [(-3.2, -3.7, 3.2, 3.7, 0, 5.8, 'muro'), (-3.2, -1.2, 1.2, 3.7, 5.8, 2.9, 'muro')], 1.4)
    techo_g(M, r, 2.2, 2.4, 5.85)


@modelo(7.6, 7.2, 'canada', 'lote', 'barrio', 'poco_fondo')
def g_doble(M, r):
    casa_g(M, r, [(-3.8, -3.6, .6, 3.6, 0, 8.7, 'muro'), (.6, -3.1, 3.8, 3.6, 0, 5.8, 'segunda')], 1.2)
    mu = Muro((.6, -3.1), (3.8, -3.1))
    M.caja(mu.p, (1.6, .03, 1.1), (1., .08, 2.2), 'madera', 0, ('atras',))
    techo_g(M, r, 2., 2.2, 5.85)


@modelo(5.4, 7, 'canada', 'lote', 'barrio', 'poco_fondo')
def g_angosta(M, r):
    casa_g(M, r, [(-2.7, -3.5, 2.7, 3.5, 0, 8.7, 'muro')], 1.2)
    techo_g(M, r, -1.2, 1.6, 8.72)


@modelo(8.2, 7.4, 'canada', 'lote', 'barrio')
def g_ele(M, r):
    casa_g(M, r, [(-4.1, -3.7, 4.1, 3.7, 0, 2.9, 'muro'), (-4.1, -3.7, -.3, 3.7, 2.9, 5.8, 'muro'), (-.3, .4, 4.1, 3.7, 2.9, 2.9, 'segunda')], 6.6)
    techo_g(M, r, 1.8, -1.4, 2.92)


@modelo(6.8, 7, 'canada', 'lote', 'barrio')
def g_teja(M, r):
    """Dos pisos con techo de teja a un agua y terraza chica."""
    casa_g(M, r, [(-3.4, -3.5, 3.4, 3.5, 0, 5.8, 'muro')], 1.3)
    f = 6.35
    M.cara([(-3.7, -3.9, f - .1), (3.7, -3.9, f - .1), (3.7, 1.2, f + 1.5), (-3.7, 1.2, f + 1.5)], 'teja', (0, -1.6, 5.1))
    M.cara([(-3.7, -3.9, f - .2), (3.7, -3.9, f - .2), (3.7, 1.2, f + 1.4), (-3.7, 1.2, f + 1.4)], 'madera', (0, 1.6, -5.1), ao=[.5] * 4)
    M.cara([(-3.4, 1.2, 5.8), (3.4, 1.2, 5.8), (3.4, 1.2, f + 1.45), (-3.4, 1.2, f + 1.45)], 'muro', (0, 1, 0))
    for x, s in ((-3.4, -1), (3.4, 1)):
        M.cara([(x, -3.5, 5.8), (x, 1.2, 5.8), (x, 1.2, f + 1.4), (x, -3.5, f)], 'muro', (s, 0, 0))


@modelo(9, 7.6, 'canada', 'lote', 'barrio')
def g_escalera(M, r):
    """Tres cubos de colores distintos con escalera por fuera."""
    casa_g(M, r, [(-4.5, -3.8, -.4, 3.8, 0, 5.8, 'muro'), (-.4, -2.4, 4.5, 3.8, 0, 2.9, 'segunda'), (1., -.6, 4.5, 3.8, 2.9, 2.9, 'acento')], 1.2)
    if M.det < 2:
        for k in range(14 if not M.det else 5):
            t = (k + .5) / (14 if not M.det else 5)
            M.caja(MARCO, (-.2 + 4.2 * t, -3.1, 1.45 * t + .02), (4.3 / (14 if not M.det else 5), 1.2, 2.9 * t + .04), 'cantera', 0, ('abajo',))
    techo_g(M, r, .3, 2.4, 2.92)


@modelo(8, 7.6, 'unico')
def g_casa(M, r):
    """Casa de dos pisos que se recorre: cocina y comedor abajo, recámara arriba y azotea con ropa tendida."""
    x, y, h, g = 4., 3.8, 2.9, .25
    P = rect(-x, -y, x, y)
    base(M, P, 'mamposteria')
    if not M.det:
        mb.abre(M)
    V_, D_ = 'ventana', 'puerta'
    abajo = [[(1.1, 2.4, .95, 2.25, V_), (4.6, 5.75, .02, 2.3, D_)], [(1.2, 2.2, 1., 2.2, V_)], [(2.2, 3.4, 1., 2.2, V_), (5., 6.2, 1., 2.2, V_)], [(2.6, 3.8, 1., 2.2, V_)]]
    alto = [[(1.2, 2.3, .3, 2.35, V_), (4.6, 5.7, .3, 2.35, V_)], [(1.4, 2.4, 1., 2.2, V_)], [(1.8, 3., .9, 2.2, V_)], [(1.3, 2.4, 1., 2.2, V_)]]
    for k, spec in enumerate((abajo, alto)):
        z = h * k
        PISO[:] = [z, 3.9]
        for i in range(4):
            mb.muro_real(M, P[i], P[(i + 1) % 4], z, z + h, 'muro', 'blanco' if k == 0 else 'segunda', [(a, b, z + c, z + d, t) for a, b, c, d, t in spec[i]], g, cristal)
            mu = Muro(P[i], P[(i + 1) % 4])
            for a, b, c, d, t in spec[i]:
                if M.det == 2:
                    continue
                m = (a + b) / 2
                M.caja(mu.p, (m, .05, z + d + .09), (b - a + .4, .12, .18), 'cantera', .01, ('atras',))
                for s in (a - .09, b + .09):
                    M.caja(mu.p, (s, .04, z + (c + d) / 2), (.18, .1, d - c), 'cantera', 0, ('atras', 'arriba', 'abajo'))
                if t == V_:
                    M.caja(mu.p, (m, .07, z + c - .06), (b - a + .46, .16, .12), 'cantera', .01, ('atras',))
    mu = Muro(P[0], P[1])
    for a, b in ((1.2, 2.3), (4.6, 5.7)):
        volado(M, mu, a - .35, b + .35, h + .28, .6, 'fierro', 'cantera', .12)
    entra(M, mu, 5.17, 1.3)
    t = 2 * h
    pretil(M, P, t, .9, 'muro', True, .2, 'cantera')
    if M.det:
        M.tapa(P, t, 'azotea')
        M.solidos.append((P, 0, t))
        return
    D, xi, yi = M.adentro, x - g, y - g
    D.tapa(rect(-xi, -yi, xi, yi), .02, 'barro', ao=[.85] * 4)
    M.solidos.append((rect(-xi, -yi, xi, yi), -.4, .02))
    sube1 = (xi - 1.05, -1.7, xi, 2.75)
    sube2 = (-xi, -1.7, -xi + 1.05, 2.75)
    mb.losa_hueco(M, (-xi, -yi, xi, yi), sube1, h, .2, 'duela', 'madera')
    mb.losa_hueco(M, (-x, -y, x, y), sube2, t, .22, 'azotea', 'madera')
    mb.tramo(M, xi - 1.05, xi, -1.65, 2.75, .02, h, 'madera', -1)
    mb.tramo(M, -xi, -xi + 1.05, 2.7, -1.7, h, t, 'madera', 1)
    mb.barandal_real(M, (xi - 1.1, -1.75), (xi - 1.1, 2.6), h)
    mb.barandal_real(M, (xi - 1.1, -1.75), (xi, -1.75), h)
    mb.barandal_real(M, (-xi + 1.1, 2.8), (-xi + 1.1, -1.55), t)
    mb.barandal_real(M, (-xi, 2.8), (-xi + 1.1, 2.8), t)
    for i in range(4):
        q = Muro(P[i], P[(i + 1) % 4])
        M.solidos.append(([tuple(q.p(u, o, 0)[:2]) for u, o in ((0, 0), (q.l, 0), (q.l, -.2), (0, -.2))], t, t + .95))
    for k in range(7):
        for z in (h - .2, t - .22):
            D.caja(MARCO, (-xi + 7.4 * (k + .5) / 7, 0, z - .07), (.1, 2 * yi, .14), 'madera', 0, ('arriba',)) if not (k == 6 and z < h) and not (k == 0 and z > h) else None
    # Planta baja
    mb.cocina(M, -1.1, yi - .34, .02, 0., 3., 'segunda')
    mb.comedor(M, -1.4, -.2, .02, 0., 1.6, 2)
    mb.colgante(M, -1.4, -.2, h - .2, .9, .2)
    mb.tapete(M, -1.4, -.2, .02, 0., 2.6, 2.2)
    mb.cuadro(M, -xi + .01, -.6, 1.75, math.pi / 2, 1., .7)
    mb.planta(M, -3.2, -3., .02, r, .9, bc.follaje)
    mb.mesa(M, 1.1, yi - .25, .02, 0., .9, .36, .8)
    mb.florero(M, 1.1, yi - .25, .82)
    # Recámara
    mb.cama(M, .6, yi - 1.15, h, 0., 1.5, 'tela_ocre')
    mb.tapete(M, .6, .4, h, 0., 2.4, 1.6, 'tela_azul')
    mb.librero(M, 1.2, -yi + .2, h, math.pi, 1.3, 1.9, r)
    mb.mesa(M, -1.1, -yi + .35, h, math.pi, 1.2, .5, .74)
    mb.silla(M, -1.1, -yi + 1., h, 0.)
    mb.lampara(M, -1.5, -yi + .3, h + .74)
    mb.cuadro(M, .6, yi - .01, h + 1.8, 0., 1.1, .7, 'tela_azul')
    mb.colgante(M, .6, .2, t - .22, .5, .22)
    # Azotea: tinaco, lavadero, macetas y tendedero
    techo_g(M, r, 2.8, 2.6, t + .01)
    D.torno((3., 2.8, t), [(.5, 0), (.5, 1.), (.2, 1.2), (0, 1.22)], 12, 'negro')
    mb.choca(M, mb.marco(3., 2.8, t), 0, 0, 1., 1., 0, 1.2)
    for a in (-1.6, 2.6):
        D.barra((a, -2.6, t), (a, -2.6, t + 1.9), .03, 'metal', 6)
    for o in (0., .35):
        D.barra((-1.6, -2.6 + o, t + 1.85), (2.6, -2.6 + o, t + 1.85), .006, 'metal', 3)
    for k, tela in enumerate(('tela', 'tela_azul', 'tela_ocre', 'tela', 'alfombra')):
        u = -1.3 + .78 * k
        for s in (-1, 1):
            D.cara([(u, -2.6, t + 1.84), (u + .62, -2.6, t + 1.84), (u + .62, -2.6 + .02 * s, t + .95), (u, -2.6 + .02 * s, t + .95)], tela, (0, s, 0))
    for k in range(6):
        maceta(D, -2.2 + .8 * k, -3.35, t + .01, 1.3)
    for z in (h - .6, t - .7):
        mb.luz(M, -.8, 0., z, 6.5, .9)


# =====================================================================================
#  Locales chicos: llenan los tramos de calle donde no cabe una casa
# =====================================================================================
def localito(M, r, w, d, h, mat, cortina=True):
    P = rect(-w / 2, -d / 2, w / 2, d / 2)
    base(M, P, 'concreto')
    m = Muro(P[0], P[1])
    for i in range(4):
        mu = Muro(P[i], P[(i + 1) % 4])
        M.cara([mu.p(0, 0, 0), mu.p(mu.l, 0, 0), mu.p(mu.l, 0, h), mu.p(0, 0, h)], mat, mu.n3, man=[0, 0, .6, .6])
    if cortina:
        M.caja(m.p, (w * .36, .02, 1.25), (w * .52, .06, 2.5), 'lamina', 0, ('atras',))
        PISO[:] = [0, 3.]
        cristal(M, m, w * .7, w * .92, .9, 2.4, .03)
    else:
        PISO[:] = [0, 3.]
        cristal(M, m, .3, w * .62, .7, 2.5, .03, 'escaparate')
        M.caja(m.p, (w * .8, .02, 1.15), (.95, .06, 2.3), 'madera', 0, ('atras',))
    M.caja(m.p, (w / 2, .05, 2.86), (w - .2, .1, .56), 'acento', 0, ('atras',))
    bandas(M).append([0., round(-d / 2 - .11, 2), 0., -1., 2.86, w - .3])
    entra(M, m, w * .5, w * .6)
    M.tapa(P, h, 'azotea')
    pretil(M, P, h, .45, mat, True, .16, 'cantera')
    M.solidos.append((P, 0, h))


@modelo(4.6, 3.2, 'relleno')
def k_abarrotes(M, r):
    localito(M, r, 4.6, 3.2, 3.3, 'muro')
    if M.det < 2:
        toldo(M, Muro((-2.3, -1.6), (2.3, -1.6)), .2, 4.4, 2.55, 1., 'acento')


@modelo(5.8, 3.4, 'relleno')
def k_taqueria(M, r):
    localito(M, r, 5.8, 3.4, 3.4, 'segunda', False)


@modelo(4.2, 3., 'relleno')
def k_taller(M, r):
    localito(M, r, 4.2, 3., 3.2, 'ladrillo')


@modelo(5, 3.4, 'relleno')
def k_cafe(M, r):
    """Barra de duela con techo volado."""
    P = rect(-2.5, -1.7, 2.5, 1.7)
    base(M, P, 'concreto')
    a = pisos(M, -2.5, -.9, 2.5, 1.7, 0, 1, 2.9, 'duela', lambda z: [(.3, 3.4, .9, 2.4), (3.8, 4.7, .05, 2.4)])
    M.tapa(P, .02, 'piso')
    losa(M, -2.6, -2., 2.6, 1.8, 3.15, .25, 'metal', 'azotea', 'duela')
    entra(M, Muro(P[0], P[1]), 2.5, 3.)
    bandas(M).append([0., -2.02, 0., -1., 3.02, 3.4])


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
        f, w, d, usos = MODELOS[nombre]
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
                puertas, tapa = M.puertas, bc.oclusor(M)
                letras = getattr(M, 'bandas', []), getattr(M, 'rotulo', [])
                paradas = getattr(M, 'paradas', [])
                alto = max(p.z for c in M.caras for p in c[0])
                bc.solido(nombre + '_solido', M)
        bpy.ops.export_scene.gltf(filepath=os.path.join(destino, nombre + '.glb'), export_format='GLB', export_yup=True, export_apply=False,
                                  export_materials='EXPORT', export_normals=True, export_tangents=False, export_texcoords=True, export_animations=False)
        datos[nombre] = {'ancho': w, 'fondo': d, 'alto': round(alto, 2), 'usos': list(usos), 'puertas': puertas, 'oclusor': tapa, 'bandas': letras[0], 'rotulo': letras[1]}
        if luces:
            datos[nombre]['luces'] = luces
            datos[nombre]['paradas'] = paradas
        print(f'MODELO {nombre}: {cuenta[0]} de cerca, {cuenta[1]} de lejos, {cuenta[2]} al fondo, {alto:.1f} m')
    json.dump(datos, open(ficha, 'w', encoding='utf-8'), indent=1, ensure_ascii=False, sort_keys=True)


if __name__ == '__main__':
    main()
