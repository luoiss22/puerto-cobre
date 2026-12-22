"""Edificios coloniales de Puerto Cobre.

Uso: blender --background --factory-startup --python tools/build_colonial.py -- <carpeta> [modelo ...]

Escribe un GLB por edificio con cuatro mallas: <id> (de cerca), <id>_lejos (pocas caras), <id>_fondo (la
pura silueta) e <id>_solido
(volúmenes lisos para la colisión). Los materiales van solo con nombre; tools/bake_colonial.gd los
convierte en capas de un solo material. La fachada mira a -Y, que en Godot es +Z.

Los de esquina miden 18 x 11.4 m y tienen calle al frente y a la izquierda: cuatro de ellos en rehilete
llenan una manzana de la cuadrícula. Los demás son lotes sueltos para las calles torcidas.
"""
import json
import math
import os
import random
import sys

import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
from colonial_piezas import *  # noqa: E402,F403

MODELOS = {}
HONDO = 3.2  # lo que baja el cimiento, para que en una ladera no quede hueco


def modelo(w, d, *usos):
    def anota(f):
        MODELOS[f.__name__] = (f, w, d, usos)
        return f
    return anota


def rect(x0, y0, x1, y1):
    return [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]


def centros(a, b, n):
    return [a + (b - a) * (k + .5) / n for k in range(n)]


def cuerpo(M, poly, pisos, lados, z0=0., mat='muro', tono=0, zoc='cantera', imposta=True, base=True, solido=True, rnd=None, filo=.045):
    """Levanta un volumen. `lados[i]` es la lista de vanos por piso del lado i; None deja el lado ciego
    y un número lo deja ciego y lo arranca a esa altura, porque el vecino tapa lo de abajo."""
    M.tono = tono
    alto = z0 + sum(pisos)
    k = len(poly)
    ls, chaf = filos(poly, filo if not M.det else 0)
    for a, b, i in ls:
        mu = Muro(poly[i], poly[(i + 1) % k])
        u0 = (Vector(a) - mu.a).length
        u1 = (Vector(b) - mu.a).length
        spec = lados[i] if i < len(lados) else None
        if spec == 'nada':
            continue
        if spec is None or isinstance(spec, (int, float)):
            desde = spec if spec else z0
            pared(M, mu, desde, alto, [], mat, u0, u1)
            costado(M, mu, desde, alto, mat, rnd)
        else:
            z = z0
            for n, h in enumerate(pisos):
                vs = spec[n] if n < len(spec) else []
                for v in vs:
                    if not v.puesto:
                        v['z'] = (v.z or 0.) + z
                        v['puesto'] = True
                pared(M, mu, z, z + h, vs, mat, u0, u1, .55 if n == len(pisos) - 1 else .3)
                for v in vs:
                    v.setdefault('muro', mat)
                    vano(M, mu, v, rnd)
                if isinstance(spec, Lat):
                    if n:
                        moldura(M, [mu.p(u0, 0, 0)[:2], mu.p(u1, 0, 0)[:2]], z, CORNISAS['imposta'] if not M.det else [(0, -.1), (.07, 0), (0, .05)], 'moldura')
                    nv = max(1, len(vs))
                    for q in range(nv + 1):
                        pilastra(M, mu, min(max(mu.l * q / nv, .25), mu.l - .25), z + (.1 if n else 0), z + h - (.5 if n == len(pisos) - 1 else .2), .36, .06, mat, False)
                if n == 0 and zoc and z0 < .1:
                    zocalo(M, mu, vs, .8, .035, zoc, u0, u1)
                z += h
        if base and z0 < .1:
            pared(M, mu, -HONDO, z0, [], 'mamposteria', u0, u1)
    for p, q in chaf:
        mu = Muro(p, q)
        pared(M, mu, z0 if not base or z0 > .1 else -HONDO, alto, [], mat)
    if solido:
        M.solidos.append((poly, -HONDO if z0 < .1 else z0, alto))
    return alto


def costado(M, mu, z0, z1, mat, rnd):
    """Medianero: contrafuertes, respiraderos y una bajante para que no quede liso."""
    if mu.l < 3 or z1 - z0 < 1.5:
        return
    n = max(2, round(mu.l / 3.4))
    for k in range(1, n):
        u = mu.l * k / n + (rnd.uniform(-.4, .4) if rnd else 0)
        pilastra(M, mu, u, z0, z1 - .5 - (k % 2) * .5, .5, .1, mat, False)
    if not M.det and rnd:
        for k in range(n):
            u = mu.l * (k + .5) / n
            if rnd.random() < .7:
                z = z1 - rnd.uniform(1.3, 1.9)
                v = V(u=u, w=.55, z=z, h=.7, t='negro', d=.2)
                M.caja(mu.p, (u, .01, z - .05), (.75, .12, .09), 'cantera', .01, ('atras',))
                M.caja(mu.p, (u, .012, z + .35), (.55, .03, .7), 'negro', 0, ('atras',))
                for j in range(4):
                    M.barra(mu.p(u - .2 + j * .13, .04, z), mu.p(u - .2 + j * .13, .04, z + .7), .012)
    bajante(M, mu, mu.l - .5, max(z0, .1), z1 - .2)
    # Ventanas chicas: el vecino tapa las que le tocan y las demás dejan de ser muro ciego
    desde = max(z0, 0.)
    filas = [z for z in (desde + 1.25 + 3.9 * k for k in range(4)) if z + 1.7 < z1 - .9]
    for z in filas or ([max(desde + .5, z1 - 2.6)] if z1 - desde > 3.2 else []):
        for k in range(n):
            u = mu.l * (k + .5) / n
            if rnd and (k * 7 + round(z * 3)) % 5 == 0:
                continue
            f = mu.p
            M.cara([f(u - .42, .03, z), f(u + .42, .03, z), f(u + .42, .03, z + 1.35), f(u - .42, .03, z + 1.35)], 'vidrio', mu.n3)
            if M.det == 2:
                continue
            for a, b, w, h in ((0, -.05, 1.16, .1), (0, 1.42, 1.1, .14)):
                M.caja(f, (u + a, .05, z + b), (w, .1, h), 'moldura', 0, ('atras',))
            for s in (-1, 1):
                M.caja(f, (u + s * .48, .04, z + .68), (.12, .08, 1.36), 'moldura', 0, ('atras', 'arriba', 'abajo'))
            if not M.det:
                M.caja(f, (u, .045, z + .68), (.05, .04, 1.36), 'madera', 0, ('atras', 'arriba', 'abajo'))
                M.caja(f, (u, .045, z + .8), (.84, .04, .05), 'madera', 0, ('atras', 'der', 'izq'))


def linea(poly, ids):
    return [poly[i % len(poly)] for i in ids]


def azotea(M, poly, z, g=.3):
    M.tono = M.tono
    C, _, sal = _ingletes_pub(poly)
    techo_plano(M, [(c.x - m.x * g, c.y - m.y * g) for c, m in zip(C, sal)], z)


def _ingletes_pub(poly):
    from colonial_piezas import _ingletes
    return _ingletes(poly, False, True)


def remate_recto(M, poly, z, h=.75, corn='sencilla', cmat='moldura', frente=None, mat='muro', dent=False):
    """Azotea con pretil en todo el contorno y cornisa en los lados de calle."""
    azotea(M, poly, z - .05)
    pretil(M, poly, z, h, mat, True)
    if frente:
        cornisa(M, linea(poly, frente), z, corn, cmat, denticulos=dent)


# ---- vanos de uso frecuente
def P_(u, w=1.35, h=3.05, **k):
    k.setdefault('t', 'puerta')
    k.setdefault('marco', 'cantera')
    return V(u=u, w=w, z=0., h=h, umbral=True, **k)


def B_(u, w=1.2, h=2.75, **k):
    """Puerta de balcón en un piso alto."""
    k.setdefault('t', 'balcon')
    k.setdefault('marco', 'moldura')
    return V(u=u, w=w, z=.12, h=h, **k)


def R_(u, w=1.15, h=2.45, z=.62, **k):
    """Ventana de reja casi hasta el piso, la de las casas bajas."""
    k.setdefault('t', 'ventana')
    k.setdefault('marco', 'moldura')
    k.setdefault('reja', True)
    return V(u=u, w=w, z=z, h=h, **k)


def W_(u, w=1.05, h=1.7, z=1.0, **k):
    k.setdefault('t', 'ventana')
    k.setdefault('marco', 'moldura')
    return V(u=u, w=w, z=z, h=h, **k)


# ---- siluetas de pretil: [(u, alto)]
def campana(L, h, base=.55):
    T = [(0, base), (L * .2, base)]
    T += [(L * (.2 + .13 * t), base + (h - base) * .55 * (1 - math.cos(t * math.pi / 2))) for t in (.33, .66, 1.)]
    T += [(L * .335, base + (h - base) * .62)]
    T += [(L * (.5 - .165 * math.cos(math.pi * t)), base + (h - base) * (.62 + .38 * math.sin(math.pi * t))) for t in (.12, .25, .38, .5, .62, .75, .88)]
    T += [(L * .665, base + (h - base) * .62)]
    T += [(L - x, y) for x, y in reversed(T[:5])]
    return T


def escalonado(L, h, base=.6):
    return [(0, base + .35), (L * .1, base + .35), (L * .1 + .01, base), (L * .3, base), (L * .3 + .01, base + (h - base) * .5), (L * .4, base + (h - base) * .5), (L * .4 + .01, h), (L * .6, h), (L * .6 + .01, base + (h - base) * .5), (L * .7, base + (h - base) * .5), (L * .7 + .01, base), (L * .9, base), (L * .9 + .01, base + .35), (L, base + .35)]


def ondas(L, h, n=3, base=.45):
    T = []
    for k in range(n):
        for j in range(7):
            t = j / 6
            T.append((L * (k + t) / n, base + (h - base) * math.sin(math.pi * t) ** .8))
    return T


def roto(L, h, rnd, base=.0):
    T, u = [], 0.
    y = h * rnd.uniform(.5, 1)
    while u < L - .3:
        T.append((u, max(base, y)))
        u += rnd.uniform(.25, .8)
        if rnd.random() < .35:
            T.append((min(u, L) - .02, max(base, y)))
        y = h * max(0, min(1, rnd.gauss(.5 + .4 * math.sin(u * .9 + h), .22)))
    return T + [(L, max(base, y))]


def cuarto(M, x, y, z, w=2.6, d=2.4, h=2.3, tono=None, rnd=None):
    t = M.tono
    poly = rect(x - w / 2, y - d / 2, x + w / 2, y + d / 2)
    cuerpo(M, poly, [h], [[[V(u=w * .35, w=.8, z=0., h=1.95, t='puerta', d=.12)]], None, [], [[W_(d / 2, .7, .7, 1.1, d=.12)]]], z, 'muro', t if tono is None else tono, None, base=False, rnd=rnd)
    techo_plano(M, rect(x - w / 2 - .12, y - d / 2 - .12, x + w / 2 + .12, y + d / 2 + .12), z + h + .1)
    moldura(M, rect(x - w / 2, y - d / 2, x + w / 2, y + d / 2), z + h, [(0, 0), (.12, 0), (.12, .1)], 'moldura', True)
    M.tono = t


def tragaluz(M, x, y, z):
    f = lambda u, o, zz: Vector((x + u, y - o, zz))
    M.caja(f, (0, 0, z + .2), (1.5, 1.1, .4), 'moldura', .02, ('abajo',))
    for a, b, n in (((-.7, -.5), (.7, -.5), (0, -1)), ((.7, .5), (-.7, .5), (0, 1))):
        M.cara([(x + a[0], y + a[1], z + .4), (x + b[0], y + b[1], z + .4), (x + b[0], y, z + .85), (x + a[0], y, z + .85)], 'vidrio', (0, n[1], .8))
    for u in (-.7, .7):
        M.cara([(x + u, y - .5, z + .4), (x + u, y + .5, z + .4), (x + u, y, z + .85)], 'vidrio', (u, 0, 0))


def follaje(M, x, y, z, r, rnd, n=26):
    n = int(n * 1.7)
    """Mata que sale de una ruina o de un patio."""
    if M.det:
        n = 12
    for i in range(n):
        a, b = rnd.uniform(0, TAU), rnd.uniform(-.2, 1.2)
        c = Vector((x + math.cos(a) * math.cos(b) * r * rnd.uniform(.4, 1), y + math.sin(a) * math.cos(b) * r * rnd.uniform(.4, 1), z + math.sin(b) * r * .8))
        t = Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-.4, .6))).normalized() * r * (.21 if not M.det else .4)
        s = t.cross(Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), 1))).normalized() * r * (.13 if not M.det else .26)
        for sg in (1, -1):
            M.cara([c - t, c - s, c + t, c + s], 'hoja', (0, 0, sg))


def arcada(M, poly_ext, lados, h, hondo, mat, n_por_lado, ancho=2.25, columnas=False, arco='medio', grueso=.55):
    """Portal: arcos en los lados dados. El muro de adentro lo pone quien llama."""
    k = len(poly_ext)
    for i, n in zip(lados, n_por_lado):
        mu = Muro(poly_ext[i], poly_ext[(i + 1) % k])
        paso = mu.l / n
        w = min(ancho, paso - (.5 if columnas else .62))
        alto = h - .75
        vs = [V(u=paso * (j + .5), w=w, z=0., h=alto, arco=arco, t='arcada', d=grueso, marco=mat if not columnas else 'plano', jamba=.13, sale=.035, muro=mat) for j in range(n)]
        desde = 0.
        if columnas:
            r = w / 2 if arco == 'medio' else w * .17
            desde = alto - r
        for cara in (0, 1):
            m = mu if cara == 0 else Muro(mu.p(mu.l, -grueso, 0)[:2], mu.p(0, -grueso, 0)[:2])
            q = vs if cara == 0 else [V(v, u=mu.l - v.u) for v in vs]
            pared(M, m, desde, h, [V(v, z=desde, h=v.h - desde) for v in q] if columnas else q, mat, 0, m.l)
        for v in vs:
            if columnas:
                w_ = V(v, z=desde, h=v.h - desde)
                vano(M, mu, w_, None)
            else:
                vano(M, mu, v, None)
                if not M.det:
                    C = contorno(v)
                    zs = C[1][1]
                    for sg in (-1, 1):
                        M.caja(mu.p, (v.u + sg * (w / 2 + .1), -grueso / 2 + .04, zs), (.34, grueso + .2, .15), mat, .03)
                    M.caja(mu.p, (v.u, .03, v.h + .12), (.26, .14, .42), mat, .025, ('atras',))
        for j in range(n + 1):
            u = min(max(paso * j, grueso / 2), mu.l - grueso / 2)
            if columnas:
                for lo in ([u]):
                    columna(M, mu.p(lo, -grueso / 2, 0), desde, .19, mat)
                c = mu.p(u, -grueso / 2, 0)
                M.solidos.append((rect(c.x - .22, c.y - .22, c.x + .22, c.y + .22), -HONDO, h))
            else:
                a, b = max(0, paso * j - (paso - w) / 2), min(mu.l, paso * j + (paso - w) / 2)
                P = [mu.p(a, 0, 0)[:2], mu.p(b, 0, 0)[:2], mu.p(b, -grueso, 0)[:2], mu.p(a, -grueso, 0)[:2]]
                M.solidos.append((P, -HONDO, h))
                if not M.det:
                    M.caja(mu.p, ((a + b) / 2, -grueso / 2 + .03, .24), (b - a + .12, grueso + .14, .48), mat, .03, ('abajo',))
        # Fondo del cimiento bajo el portal
        pared(M, mu, -HONDO, .0, [], 'mamposteria')


def piso_portal(M, poly, z=.015):
    M.tapa(poly, z, 'cantera', ao=[.85] * len(poly))


# =====================================================================================
#  Piezas de manzana: 18 x 11.4, calle al frente (lado 0) y a la izquierda (último lado)
# =====================================================================================
X, Y = 9., 5.7
R = rect(-X, -Y, X, Y)


@modelo(18, 11.4, 'esquina', 'centro', 'malecon')
def portal_esquina(M, r):
    h0, h1, g = 5.1, 4.6, 3.3
    dentro = rect(-X + g, -Y + g, X, Y)
    cuerpo(M, dentro, [h0], [[[P_(u, 1.5, 3.2, t=t, arco='rebajado') for u, t in zip(centros(.6, 14.2, 5), ('puerta_vidrio', 'porton', 'puerta_vidrio', 'puerta', 'puerta_vidrio'))]],
                             None, None, [[P_(u, 1.4, 3.1, t='puerta_vidrio') for u in centros(.4, 7.7, 3)]]], rnd=r)
    M.tono = 0
    arcada(M, R, (0, 3), h0, g, 'cantera', (6, 4))
    piso_portal(M, [(-X, -Y), (X, -Y), (X, -Y + g), (-X + g, -Y + g), (-X + g, Y), (-X, Y)])
    M.tapa([(-X, -Y), (X, -Y), (X, -Y + g), (-X + g, -Y + g), (-X + g, Y), (-X, Y)], h0 - .12, 'madera_vieja', False, ao=[.35] * 6)
    for x in (X,):
        pared(M, Muro((x, -Y), (x, -Y + g)), 0, h0, [], 'cantera')
    pared(M, Muro((-X + g, Y), (-X, Y)), 0, h0, [], 'cantera')
    cornisa(M, linea(R, (3, 0, 1)), h0 + .02, 'imposta', 'cantera')
    alto = cuerpo(M, R, [h1], [[[B_(u, balcon=True, cejilla=True, persiana=False) for u in centros(0, 18, 6)]], None,
                               [[W_(u) for u in centros(1, 17, 4)]], [[B_(u, balcon=True, cejilla=True) for u in centros(0, 11.4, 4)]]], h0, rnd=r, zoc=None)
    azotea(M, R, alto - .05)
    cornisa(M, linea(R, (3, 0, 1)), alto, 'rica', 'cantera', denticulos=True)
    balaustrada(M, linea(R, (3, 0, 1)), alto + .1, .85)
    pretil(M, linea(R, (1, 2, 3)), alto, .6)
    for c in ((-X + .2, -Y + .2), (X - .2, -Y + .2), (-X + .2, Y - .2)):
        pinaculo(M, (*c, alto + .95), .9)
    cuarto(M, 4.5, 2.6, alto, rnd=r)


@modelo(18, 11.4, 'esquina', 'centro', 'barrio')
def ochavo(M, r):
    c = 3.1
    p = [(-X + c, -Y), (X, -Y), (X, Y), (-X, Y), (-X, -Y + c)]
    h0, h1 = 4.9, 4.4
    alto = cuerpo(M, p, [h0, h1], [
        [[P_(1.55, t='puerta_vidrio', cejilla=True), P_(4.5, t='porton', w=1.9, h=3.5, arco='rebajado', clave=True), R_(7.6), R_(10.2), P_(13.2, t='puerta', cejilla=True)],
         [B_(u, persiana=True, cejilla=True) for u in (1.55, 4.5, 7.6, 10.2, 13.2)]],
        None, [[], [W_(u) for u in centros(1, 17, 4)]],
        [[P_(1.6), R_(4.1), R_(6.6)], [B_(u, balcon=True, cejilla=True) for u in (1.6, 4.1, 6.6)]],
        [[P_(c * .707, 1.9, 3.6, t='puerta_vidrio', arco='medio', clave=True)], [B_(c * .707, 1.5, 3.0, arco='medio', cejilla=False)]]], rnd=r)
    cornisa(M, [p[3], p[4], p[0], p[1]], h0 - .12, 'imposta')
    # Balcón corrido que dobla en el ochavo
    q = [(-X, -Y + c + .2), (-X - .75, -Y + c + .2), (-X - .75, -Y + c - .31), (-X + c - .31, -Y - .75), (X - 1.2, -Y - .75), (X - 1.2, -Y)]
    losa(M, q, h0 + .12)
    barandal(M, [(a * .994, b * .994) for a, b in q], h0 + .12, aros=True)
    mu = Muro(p[0], p[1])
    for u in centros(0, 13.4, 9):
        mensula(M, mu, u, h0 - .05)
    m4 = Muro(p[4], p[0])
    for u in (.7, 3.7):
        mensula(M, m4, u, h0 - .05)
    azotea(M, p, alto - .05)
    cornisa(M, [p[3], p[4], p[0], p[1]], alto, 'rica', denticulos=True)
    pretil(M, [p[0], p[1], p[2], p[3], p[4]], alto + .1, .7)
    forma(M, m4, alto + .1, campana(m4.l, 1.9, .7))
    for q_ in (p[4], p[0]):
        pinaculo(M, (q_[0] * .98, q_[1] * .98, alto + .85), .85)
    cuarto(M, 5, 3, alto, 3.2, 2.6, rnd=r)
    tragaluz(M, -2, 1, alto)


@modelo(18, 11.4, 'esquina', 'centro', 'barrio', 'loma')
def casona_y_casa(M, r):
    x = 1.6
    p = [(-X, -Y), (x, -Y), (x, .6), (-X + 4.4, .6), (-X + 4.4, Y), (-X, Y)]
    alto = cuerpo(M, p, [5.7], [
        [[R_(1.7, tejadillo=False), R_(3.9), V(u=6.6, w=1.95, z=0., h=3.7, t='zaguan', marco='cantera', jamba=.3, sale=.09, umbral=True, clave=True, cejilla=True, farol=True), R_(9.3)]],
        'nada', [[P_(3), W_(5)]], [[P_(2.4)]], [], [[R_(2.0), R_(4.6), P_(7.6, t='puerta'), R_(10)]]], rnd=r)
    mu = Muro(p[0], p[1])
    for u in (5.0, 8.2):
        pilastra(M, mu, u, 0, 5.5, .4, .14, 'cantera')
    cadena(M, mu, .05, .8, 5.3, 1)
    cadena(M, Muro(p[5], p[0]), 11.35, .8, 5.3, -1)
    azotea(M, p, alto - .05)
    cornisa(M, [p[5], p[0], p[1]], alto, 'sencilla')
    pretil(M, [p[1], p[2], p[3], p[4], p[5], p[0]], alto, .7)
    forma(M, mu, alto, [(0, .7), (4.6, .7)] + [(4.6 + a, b) for a, b in campana(4., 2.1, .7)] + [(8.6, .7), (mu.l, .7)])
    for u in (4.9, 8.3):
        pinaculo(M, mu.p(u, -.16, alto + .75), .8)
    for u in (2.3, 9.6):
        gargola(M, mu, u, alto - .55)
    q = rect(x, -Y, X, Y)
    a2 = cuerpo(M, q, [4.5, 4.1], [
        [[P_(1.2, t='puerta'), P_(3.7, 2.0, 3.3, t='porton', arco='rebajado'), W_(6.2, 1.1, 1.9, 1.1, reja=True)],
         [B_(1.3, t='persiana'), B_(3.7, t='persiana'), B_(6.1, t='persiana')]],
        None, [[], [W_(2), W_(5)]], 5.4], tono=1, zoc='mamposteria', rnd=r)
    m2 = Muro(q[0], q[1])
    galeria(M, m2, .12, m2.l - .12, 4.62, 2.95)
    azotea(M, q, a2 - .05)
    cornisa(M, [q[0], q[1]], a2, 'ladrillo')
    pretil(M, q, a2, .55, cerrado=True)
    follaje(M, -2.4, 3.4, 4.3, 2.0, r, 60)


@modelo(18, 11.4, 'esquina', 'malecon', 'centro')
def hotel_esquina(M, r):
    rr, n = 3.6, 3
    arc = [(-X + rr - rr * math.cos(t), -Y + rr - rr * math.sin(t)) for t in [math.pi / 2 * k / n for k in range(n + 1)]]
    p = [arc[-1], (X, -Y), (X, Y), (-X, Y)] + arc[:-1]
    pisos = [5.2, 4.5, 4.0]
    arr = lambda t, **k: [B_(u, t=t, cejilla=True, **k) for u in centros(.3, 14.1, 6)]
    lad = lambda **k: [B_(u, cejilla=True, **k) for u in centros(.3, 7.5, 3)]
    esq = [[[P_(.94, 1.35, 3.5, t='puerta_vidrio', arco='medio')], [B_(.94, 1.1, 2.8)], [B_(.94, 1.1, 2.4)]] for _ in range(n)]
    lados = [[[P_(u, 1.7, 3.6, t='puerta_vidrio', arco='medio', clave=True) for u in centros(.3, 14.1, 6)], arr('balcon', balcon=True), arr('balcon', h=2.4)],
             None, [[], [W_(u) for u in centros(1, 17, 5)], [W_(u) for u in centros(1, 17, 5)]],
             [[P_(u, 1.7, 3.6, t='puerta_vidrio', arco='medio', clave=True) for u in centros(.3, 7.5, 3)], lad(balcon=True), lad(h=2.4)]] + esq
    alto = cuerpo(M, p, pisos, lados, rnd=r)
    calle = [p[3]] + arc + [p[1]]
    cornisa(M, calle, 5.1, 'imposta', 'cantera')
    cornisa(M, calle, 9.6, 'imposta', 'cantera')
    # Balcón corrido del segundo piso
    m = Muro(p[0], p[1])
    fuera = [(-X, 3.0), (-X - .7, 3.0)] + [(-X + rr - (rr + .7) * math.cos(t), -Y + rr - (rr + .7) * math.sin(t)) for t in [math.pi / 2 * k / 6 for k in range(7)]] + [(X - 1.2, -Y - .7), (X - 1.2, -Y)]
    losa(M, fuera, 9.82)
    barandal(M, [(a * .995, b * .995) for a, b in fuera], 9.82)
    for u in centros(0, 13.4, 9):
        mensula(M, m, u, 9.65, .5, .36)
    for u in (0.1, 14.2):
        pilastra(M, m, u, 0, alto - .7, .5, .1, 'cantera')
    azotea(M, p, alto - .05)
    cornisa(M, calle, alto, 'rica', 'cantera', denticulos=True)
    balaustrada(M, [arc[-1], p[1]], alto + .1, .9)
    balaustrada(M, [p[3], arc[0]], alto + .1, .9)
    pretil(M, [p[1], p[2], p[3]], alto, .8)
    # Torreón con cúpula en la esquina
    c = (-X + rr, -Y + rr)
    M.torno((c[0], c[1], alto), [(rr - .25, 0), (rr - .25, .5), (rr - .7, .55), (rr - .7, 2.3), (rr - .35, 2.45), (rr - .3, 2.62), (rr - .75, 2.7)], 20, 'moldura')
    for k in range(8 if not M.det else 0):
        t = TAU * k / 8 + .39
        f = lambda u, o, z, t=t: Vector((c[0] + math.cos(t) * (rr - .72 + o) - math.sin(t) * u, c[1] + math.sin(t) * (rr - .72 + o) + math.cos(t) * u, z))
        M.caja(f, (0, .02, alto + 1.4), (.9, .08, 1.35), 'negro', 0, ('atras',))
        M.caja(f, (0, .05, alto + 2.12), (1.1, .14, .1), 'cantera', .02, ('atras',))
        for sg in (-1, 1):
            M.caja(f, (sg * .52, .05, alto + 1.4), (.12, .12, 1.4), 'cantera', .015, ('atras',))
    M.torno((c[0], c[1], alto + 2.68), [((rr - .72) * math.cos(t), (rr - .72) * .92 * math.sin(t)) for t in [math.pi / 2 * k / 7 for k in range(8)]], 20, 'teja_v')
    pinaculo(M, (c[0], c[1], alto + 5.2), 1.0)
    cuarto(M, 4, 2.5, alto, 3, 2.6, rnd=r)


@modelo(18, 11.4, 'esquina', 'centro', 'barrio', 'loma')
def bajas(M, r):
    x = .8
    p, q = rect(-X, -Y, x, Y), rect(x, -Y, X, Y)
    a1 = cuerpo(M, p, [5.3], [[[R_(1.5, cejilla=True), P_(4.0, 1.5, 3.3, t='porton', cejilla=True), R_(6.2, cejilla=True), R_(8.4, cejilla=True)]], 'nada', [[P_(3), W_(6)]],
                               [[R_(1.6, cejilla=True), R_(4.2, cejilla=True), P_(7.0, t='puerta', cejilla=True), R_(9.8, cejilla=True)]]], rnd=r)
    a2 = cuerpo(M, q, [6.2], [[[R_(1.4, h=2.7, reja='madera', tejadillo=True), V(u=4.1, w=1.9, z=0., h=3.7, t='zaguan', arco='medio', marco='cantera', jamba=.28, sale=.08, umbral=True, clave=True), R_(6.8, h=2.7, reja='madera', tejadillo=True)]],
                               None, [[P_(3), W_(6)]], 5.2], tono=1, zoc='mamposteria', rnd=r)
    m1, m2 = Muro(p[0], p[1]), Muro(q[0], q[1])
    cadena(M, m1, .05, .8, 5.0, 1)
    cadena(M, Muro(p[3], p[0]), 11.35, .8, 5.0, -1)
    M.tono = 0
    azotea(M, p, a1 - .05)
    cornisa(M, [p[3], p[0], p[1]], a1, 'sencilla')
    pretil(M, [p[1], p[2], p[3], p[0]], a1, .6)
    forma(M, m1, a1, escalonado(m1.l, 1.35, .6))
    M.tono = 1
    azotea(M, q, a2 - .05)
    cornisa(M, [q[0], q[1]], a2, 'ladrillo')
    pretil(M, [q[1], q[2], q[3], q[0]], a2, .5)
    forma(M, m2, a2, ondas(m2.l, 1.15, 3, .5))
    for u in (.2, m2.l - .2):
        pinaculo(M, m2.p(u, -.16, a2 + .5), .75)
    for u in (3.0, 7.3):
        gargola(M, m1, u, a1 - .55)
    follaje(M, 5, 2, a2 - .6, 1.2, r, 20)


@modelo(18, 11.4, 'esquina', 'centro', 'malecon', 'loma')
def balcon_madera(M, r):
    h0, h1 = 4.6, 4.0
    al = cuerpo(M, R, [h0, h1], [
        [[P_(1.7, t='puerta'), W_(4.0, 1.2, 2.0, 1.1, reja='madera'), P_(6.7, 2.1, 3.5, t='porton', arco='medio', clave=True, farol=True), W_(9.4, 1.2, 2.0, 1.1, reja='madera'), P_(12.0, t='puerta_vidrio'), P_(14.2, t='puerta_vidrio'), P_(16.4, t='puerta_vidrio')],
         [B_(u, 1.25, 2.7, t='persiana', marco='madera') for u in centros(.4, 17.6, 7)]],
        None, [[], [W_(u) for u in centros(1, 17, 4)]],
        [[P_(2.0), W_(4.6, 1.2, 2.0, 1.1, reja='madera'), W_(7.0, 1.2, 2.0, 1.1, reja='madera'), P_(9.6)], [B_(u, 1.25, 2.7, t='persiana', marco='madera') for u in centros(.4, 11, 4)]]], zoc='mamposteria', rnd=r)
    m0, m3 = Muro(R[0], R[1]), Muro(R[3], R[0])
    galeria(M, m0, -1.12, m0.l - .3, h0 + .12, 2.8, 1.2, True, (False, True))
    galeria(M, m3, .3, m3.l + 1.12, h0 + .12, 2.8, 1.2, True, (True, False))
    cadena(M, m0, .05, .3, h0, 1)
    cadena(M, m3, 11.35, .3, h0, -1)
    cuatro_aguas(M, -X, X, -Y, Y, al, 2.5, .5)
    # Chimenea de cocina
    f = lambda u, o, z: Vector((5.5 + u, 2.6 - o, z))
    M.caja(f, (0, 0, al + 1.6), (.7, .7, 2.6), 'muro', .03, ('abajo',))
    M.caja(f, (0, 0, al + 2.95), (.9, .9, .12), 'moldura', .02)


@modelo(18, 11.4, 'esquina', 'aduana')
def bodega_hastiales(M, r):
    n, L = 3, 6.
    h = 5.4
    vs = []
    for u in centros(0, 18, n):
        vs.append(P_(u, 2.7, 4.1, t='porton', arco='rebajado', jamba=.3, sale=.07, clave=True))
    al = cuerpo(M, R, [h], [[vs], None, [[W_(u, 1.3, 1.2, 3.4, marco='ladrillo', reja=True) for u in centros(1, 17, 4)]],
                            [[W_(1.9, 1.4, 1.5, 3.0, arco='rebajado', marco='ladrillo'), P_(5.7, 2.4, 3.9, t='porton', arco='rebajado', jamba=.28), W_(9.5, 1.4, 1.5, 3.0, arco='rebajado', marco='ladrillo')]]], mat='mamposteria', zoc=None, rnd=r)
    m = Muro(R[0], R[1])
    for k in range(n + 1):
        pilastra(M, m, min(max(L * k, .3), 17.7), 0, h + .5, .6, .22, 'cantera')
    for k in range(n):
        T = [(0, .35), (.3, .35), (L / 2, 2.3), (L - .3, .35), (L, .35)]
        mu = Muro((-X + L * k, -Y), (-X + L * (k + 1), -Y))
        forma(M, mu, h, T, 'mamposteria', .4, 'cantera')
        if not M.det:
            M.torno(mu.p(L / 2, .0, h + .95) + Vector((0, 0, -0.)), [(0, 0)] * 2, 6, 'cantera')
            f = mu.p
            for j in range(12):
                t0, t1 = TAU * j / 12, TAU * (j + 1) / 12
                a, b = (L / 2 + .42 * math.cos(t0), h + 1.0 + .42 * math.sin(t0)), (L / 2 + .42 * math.cos(t1), h + 1.0 + .42 * math.sin(t1))
                c, d = (L / 2 + .6 * math.cos(t0), h + 1.0 + .6 * math.sin(t0)), (L / 2 + .6 * math.cos(t1), h + 1.0 + .6 * math.sin(t1))
                M.cara([f(a[0], .07, a[1]), f(b[0], .07, b[1]), f(d[0], .07, d[1]), f(c[0], .07, c[1])], 'cantera', m.n3)
                M.cara([f(c[0], .07, c[1]), f(d[0], .07, d[1]), f(d[0], 0, d[1]), f(c[0], 0, c[1])], 'cantera', m.d3 * math.cos(t0) + Vector((0, 0, math.sin(t0))))
                M.cara([f(L / 2, .02, h + 1.0), f(a[0], .02, a[1]), f(b[0], .02, b[1])], 'negro', m.n3)
        x0, x1, xm = -X + L * k, -X + L * (k + 1), -X + L * (k + .5)
        for a, sg in ((x0, -1), (x1, 1)):
            M.cara([(a, -Y + .4, h + .1), (a, Y + .3, h + .1), (xm, Y + .3, h + 1.95), (xm, -Y + .4, h + 1.95)], 'teja', (sg * 1.85, 0, 3))
        M.barra((xm, -Y + .3, h + 1.98), (xm, Y + .35, h + 1.98), .13, 'teja', 6)
        M.cara([(x0, Y, h), (x1, Y, h), (xm, Y, h + 1.9)], 'mamposteria', (0, 1, 0))
    pretil(M, [R[3], R[0]], h, .35, 'mamposteria', albardilla='cantera')


@modelo(18, 11.4, 'esquina', 'aduana')
def bodega_larga(M, r):
    h = 6.2
    al = cuerpo(M, R, [h], [
        [[P_(3.0, 2.6, 4.2, t='porton', arco='medio', jamba=.3, sale=.08, clave=True), W_(6.6, 1.5, 1.7, 3.3, arco='medio', marco='ladrillo', reja=True), W_(9.0, 1.5, 1.7, 3.3, arco='medio', marco='ladrillo', reja=True), W_(11.4, 1.5, 1.7, 3.3, arco='medio', marco='ladrillo', reja=True), P_(15.0, 2.6, 4.2, t='porton', arco='medio', jamba=.3, sale=.08, clave=True)]],
        None, [[W_(u, 1.2, 1.2, 4.0, marco='ladrillo') for u in centros(1, 17, 5)]],
        [[W_(2.2, 1.5, 1.7, 3.3, arco='medio', marco='ladrillo', reja=True), P_(5.7, 2.4, 3.9, t='porton', arco='medio', jamba=.28, sale=.07), W_(9.2, 1.5, 1.7, 3.3, arco='medio', marco='ladrillo', reja=True)]]], mat='muro', zoc='mamposteria', rnd=r)
    m = Muro(R[0], R[1])
    for u in (.35, 5.2, 7.8, 10.2, 12.8, 17.65):
        f = m.p
        M.caja(f, (u, .16, h * .36), (.62, .32, h * .72), 'mamposteria', .03, ('atras', 'abajo'))
        M.cara([f(u - .31, .32, h * .72), f(u + .31, .32, h * .72), f(u + .31, 0, h * .84), f(u - .31, 0, h * .84)], 'cantera', m.n3 + Vector((0, 0, 1)))
        for sg in (-1, 1):
            M.cara([f(u + sg * .31, .32, h * .72), f(u + sg * .31, 0, h * .84), f(u + sg * .31, 0, h * .72)], 'mamposteria', m.d3 * sg)
    cornisa(M, linea(R, (3, 0, 1)), h - .02, 'ladrillo', 'ladrillo')
    dos_aguas(M, -X, X, -Y, Y, h, 2.6, .35)
    # Linternilla corrida para ventilar
    q = rect(-5, -1.1, 5, 1.1)
    cuerpo(M, q, [1.1], [[[V(u=u, w=.9, z=.25, h=.6, t='persiana', d=.08) for u in centros(.2, 9.8, 7)]], [], [[V(u=u, w=.9, z=.25, h=.6, t='persiana', d=.08) for u in centros(.2, 9.8, 7)]], []], h + 2.0, 'madera', 0, None, base=False, solido=False, rnd=r)
    dos_aguas(M, -5, 5, -1.1, 1.1, h + 3.1, .6, .3, hastial='madera')


@modelo(18, 11.4, 'esquina', 'centro', 'barrio', 'aduana')
def ruina_y_angosta(M, r):
    x1, x2 = -.4, 5.4
    # Fachada en ruinas: el muro sigue de pie, sin techo
    p = rect(-X, -Y, x1, Y)
    M.tono = 0
    calle = [(Muro(p[0], p[1]), [[V(u=1.9, w=1.3, z=.9, h=2.3, t='nada', marco='cantera', d=.55), V(u=4.4, w=1.9, z=0., h=3.6, t='nada', arco='medio', marco='cantera', jamba=.28, sale=.08, d=.55, clave=True), V(u=6.9, w=1.3, z=.9, h=2.3, t='tapiado', marco='cantera')]], 4.6, 1.9),
             (Muro(p[3], p[0]), [[V(u=2.2, w=1.2, z=0., h=3.0, t='tapiado', marco='cantera'), V(u=5.4, w=1.3, z=.9, h=2.2, t='nada', marco='plano', d=.55), V(u=8.8, w=1.3, z=.9, h=2.2, t='nada', marco='cantera', d=.55)]], 3.7, 1.7)]
    for mu, vs, h, extra in calle:
        dentro = Muro(mu.p(mu.l, -.55, 0)[:2], mu.p(0, -.55, 0)[:2])
        pared(M, mu, 0, h, vs[0], 'muro')
        pared(M, dentro, 0, h, [V(v, u=mu.l - v.u) for v in vs[0]], 'ladrillo')
        pared(M, mu, -HONDO, 0, [], 'mamposteria')
        for v in vs[0]:
            if v.t == 'nada':
                C = contorno(v, 4 if M.det else 8)
                w = v.jamba or .16
                if v.marco == 'plano':
                    barre_vano(M, mu, C, [(0, -.55), (0, -.03), (.03, 0)], ['ladrillo'] * 2)
                else:
                    barre_vano(M, mu, C, [(0, -.55), (0, .045), (w, .045), (w, 0)], ['ladrillo', 'cantera', 'cantera'])
                if v.z > .1:
                    M.cara([mu.p(v.u - v.w / 2, 0, v.z), mu.p(v.u + v.w / 2, 0, v.z), mu.p(v.u + v.w / 2, -.55, v.z), mu.p(v.u - v.w / 2, -.55, v.z)], 'ladrillo', (0, 0, 1))
            else:
                vano(M, mu, v, r)
        T = roto(mu.l, extra, random.Random(4 + int(h * 10)))
        forma(M, mu, h, T, 'muro', .55, None)
        zocalo(M, mu, vs[0], .8, .035, 'cantera')
        M.solidos.append(([mu.p(0, 0, 0)[:2], mu.p(mu.l, 0, 0)[:2], mu.p(mu.l, -.55, 0)[:2], mu.p(0, -.55, 0)[:2]], -HONDO, h))
    cadena(M, calle[0][0], .05, .8, 3.4, 1)
    M.tapa(rect(-X + .5, -Y + .5, x1, Y), .05, 'azotea')
    pared(M, Muro(p[2], p[3]), -HONDO, 3.2, [], 'ladrillo')
    pared(M, Muro(p[3], p[2]), 0, 3.2, [], 'ladrillo')
    M.solidos.append((rect(-X, Y - .4, x1, Y), -HONDO, 3.2))
    for q in ((-6.2, 1.6, 2.0, 1.9), (-3.0, 2.8, 2.6, 2.1), (-4.6, 3.6, 4.2, 1.7)):
        follaje(M, *q, r, 46)
    M.barra((-4.6, 3.2, 0), (-4.4, 3.4, 3.6), .16, 'madera_vieja', 6)
    # Casa angosta y alta
    q = rect(x1, -Y, x2, Y)
    a2 = cuerpo(M, q, [4.7, 4.2, 3.6], [
        [[P_(1.5, t='puerta'), P_(4.2, 1.6, 3.3, t='puerta_vidrio', arco='rebajado')], [B_(1.6, balcon=True, cejilla=True, persiana=False), B_(4.2, balcon=True, cejilla=True)], [B_(1.6, h=2.2, t='persiana'), B_(4.2, h=2.2, t='persiana')]],
        [[], [], [W_(4, .9, 1.2, 1.2), W_(8, .9, 1.2, 1.2)]], [[], [W_(3)], [W_(3)]], [[], [], [W_(3, .9, 1.2, 1.2), W_(7, .9, 1.2, 1.2)]]], tono=1, rnd=r)
    mu = Muro(q[0], q[1])
    cornisa(M, [q[0], q[1]], 4.6, 'imposta')
    cornisa(M, [q[0], q[1]], 8.8, 'imposta')
    azotea(M, q, a2 - .05)
    cornisa(M, [q[0], q[1]], a2, 'rica')
    pretil(M, [q[1], q[2], q[3], q[0]], a2 + .1, .6)
    forma(M, mu, a2 + .1, ondas(mu.l, 1.4, 1, .55))
    # Accesoria de una planta
    s = rect(x2, -Y, X, Y)
    a3 = cuerpo(M, s, [4.3], [[[P_(1.8, 2.0, 3.1, t='porton', toldo='lona')]], None, [[W_(1.8)]], 'nada'], tono=2, zoc='mamposteria', rnd=r)
    azotea(M, s, a3 - .05)
    cornisa(M, [s[0], s[1]], a3, 'ladrillo')
    pretil(M, [s[0], s[1], s[2], s[3]], a3, .8)


@modelo(18, 11.4, 'esquina', 'barrio', 'centro')
def vecindad(M, r):
    h0, h1 = 4.1, 3.8
    us = centros(.3, 17.7, 8)
    pb = [P_(u, 1.1, 2.7, t='puerta', marco='moldura') if k % 2 == 0 else W_(u, 1.0, 1.7, 1.0, reja=True) for k, u in enumerate(us)]
    pb[3] = V(u=(us[3] + us[4]) / 2, w=2.2, z=0., h=3.3, t='zaguan', arco='medio', marco='cantera', jamba=.26, sale=.07, umbral=True, clave=True)
    pb.pop(4)
    pa = [B_(u, 1.05, 2.4, t='persiana' if k % 3 else 'balcon', balcon=(k % 2 == 0), vuelo=.22) for k, u in enumerate(us)]
    al = cuerpo(M, R, [h0, h1], [[pb, pa], None, [[], [W_(u) for u in centros(1, 17, 5)]],
                                 [[P_(1.6, 1.1, 2.7, marco='moldura'), W_(4.0, 1.0, 1.7, 1.0, reja=True), W_(6.6, 1.0, 1.7, 1.0, reja=True), P_(9.6, 1.1, 2.7, marco='moldura')], [B_(u, 1.05, 2.4, t='persiana', balcon=(k == 1), vuelo=.22) for k, u in enumerate((1.6, 4.0, 6.6, 9.6))]]], zoc='mamposteria', rnd=r)
    cornisa(M, linea(R, (3, 0, 1)), h0 - .05, 'imposta')
    azotea(M, R, al - .05)
    cornisa(M, linea(R, (3, 0, 1)), al, 'sencilla')
    pretil(M, linea(R, (3, 0, 1, 2)), al, .5)
    m = Muro(R[0], R[1])
    forma(M, m, al, [(0, .5), (6.2, .5)] + [(6.2 + a, b) for a, b in escalonado(4.6, 1.7, .55)] + [(10.8, .5), (18, .5)])
    cuarto(M, -5.5, 1.5, al, 3.4, 2.6, rnd=r)
    cuarto(M, 4.0, 2.4, al, 2.6, 2.4, 2.5, 1, rnd=r)
    tinaco(M, 7.2, 3.6, al)
    for u in (4.9, 13.0):
        bajante(M, m, u, .3, al - .5)


@modelo(18, 11.4, 'esquina', 'centro', 'malecon', 'loma')
def mirador(M, r):
    h0, h1 = 4.8, 4.3
    al = cuerpo(M, R, [h0, h1], [
        [[P_(2.3, 1.9, 3.5, t='porton', arco='rebajado', jamba=.24, clave=True), R_(5.2), R_(7.4), R_(9.6), P_(12.2, t='puerta_vidrio'), P_(14.4, t='puerta_vidrio'), P_(16.6, t='puerta_vidrio')],
         [B_(u, cejilla=True, persiana=(k % 2 == 0)) for k, u in enumerate((2.3, 5.2, 7.4, 9.6, 12.2, 14.4, 16.6))]],
        None, [[], [W_(u) for u in centros(1, 17, 4)]],
        [[R_(1.8), R_(4.4), P_(7.2), R_(9.4)], [B_(u, balcon=True, cejilla=True) for u in (1.8, 4.4, 7.2, 9.4)]]], rnd=r)
    m = Muro(R[0], R[1])
    balcon(M, m, .6, 17.6, h0 + .12, .8, cada=1.7, aros=True)
    cadena(M, m, .05, .8, al - .5, 1)
    cadena(M, Muro(R[3], R[0]), 11.35, .8, al - .5, -1)
    azotea(M, R, al - .05)
    cornisa(M, linea(R, (3, 0, 1)), al, 'rica')
    pretil(M, R, al + .1, .75, cerrado=True)
    # La torre desde donde se veían llegar los barcos
    t = rect(-X + .1, -Y + .1, -X + 4.5, -Y + 4.5)
    arcos = lambda: [[V(u=1.35, w=1.05, z=.95, h=1.9, t='persiana', arco='medio', marco='moldura', jamba=.12), V(u=3.05, w=1.05, z=.95, h=1.9, t='persiana', arco='medio', marco='moldura', jamba=.12)]]
    a2 = cuerpo(M, t, [3.7], [arcos(), arcos(), arcos(), arcos()], al, 'muro', 0, None, base=False, rnd=r)
    cornisa(M, t, al + .85, 'imposta', cerrado=True)
    cornisa(M, t, a2, 'sencilla', cerrado=True)
    cuatro_aguas(M, t[0][0], t[1][0], t[0][1], t[2][1], a2 + .02, 1.5, .42)
    pinaculo(M, (-X + 2.3, -Y + 2.3, a2 + 1.5), .6)
    tragaluz(M, 3, 1, al)


@modelo(18, 11.4, 'esquina', 'barrio', 'loma')
def tejas(M, r):
    xs = (-X, -2.6, 3.6, X)
    hs = (4.0, 3.5, 4.4)
    for k in range(3):
        x0, x1 = xs[k], xs[k + 1]
        L = x1 - x0
        y0 = -Y + (1.9 if k == 1 else 0)
        q = rect(x0, y0, x1, Y - 1.2)
        izq = [[W_(2.3, 1.0, 1.6, 1.0, reja='madera'), P_(5.2, 1.15, 2.6, marco='moldura'), W_(8.0, 1.0, 1.6, 1.0, reja='madera')]] if k == 0 else (None if k == 2 else 'nada')
        fr = [[W_(1.4, 1.05, 1.7, .95, reja='madera'), P_(L / 2 + .1, 1.25, 2.65, marco='moldura' if k else 'cantera', t='puerta'), W_(L - 1.4, 1.05, 1.7, .95, reja='madera')]]
        al = cuerpo(M, q, [hs[k]], [fr, None, [[P_(2), W_(4.4)]], izq], tono=k, zoc='mamposteria', rnd=r, base=True)
        dos_aguas(M, x0 + (.0 if k else .0), x1, y0, Y - 1.2, al, 1.75 if k != 1 else 1.5, .5, .04 if k == 1 else .16)
        if k == 1:
            # Corredor al frente con pies derechos
            m = Muro((x0, -Y), (x1, -Y))
            piso_portal(M, rect(x0, -Y, x1, y0), .02)
            pared(M, m, -HONDO, .02, [], 'mamposteria')
            for u in centros(-.4, L + .4, 4):
                M.caja(m.p, (u, -.12, 1.35), (.15, .15, 2.7), 'madera', .02, ('abajo',))
                M.caja(m.p, (u, -.12, .12), (.3, .3, .24), 'cantera', .02, ('abajo',))
                M.caja(m.p, (u, -.12, 2.62), (.6, .12, .12), 'madera', .02)
            M.caja(m.p, (L / 2, -.12, 2.76), (L, .14, .16), 'madera', .015)
            m2 = Muro((x0, y0), (x1, y0))
            tejadillo(M, m2, -.05, L + .05, 2.85, 2.1, .62)
    f = lambda u, o, z: Vector((-6 + u, 1.5 - o, z))
    M.caja(f, (0, 0, 5.4), (.65, .65, 1.8), 'muro', .03, ('abajo',))
    pared(M, Muro((X, Y), (-X, Y)), -HONDO, 2.6, [], 'mamposteria')
    pared(M, Muro((-X, Y), (-X, Y - 1.2)), -HONDO, 2.6, [], 'mamposteria')
    M.solidos.append((rect(-X, Y - .3, X, Y), -HONDO, 2.6))


@modelo(18, 11.4, 'esquina', 'aduana', 'centro', 'malecon')
def aduana(M, r):
    h0, h1 = 5.2, 4.9
    us = centros(.4, 17.6, 7)
    al = cuerpo(M, R, [h0, h1], [
        [[P_(u, 2.0, 3.9, t='porton', arco='medio', jamba=.26, sale=.08, clave=True) if k == 3 else W_(u, 1.35, 2.7, .9, arco='medio', marco='cantera', reja=True, jamba=.2) for k, u in enumerate(us)],
         [B_(u, 1.35, 3.1, marco='cantera', cejilla=True, fronton=(k in (1, 3, 5)), balcon=(k != 3), jamba=.2) for k, u in enumerate(us)]],
        None, [[], [W_(u, marco='cantera') for u in centros(1, 17, 5)]],
        [[W_(u, 1.35, 2.7, .9, arco='medio', marco='cantera', reja=True, jamba=.2) for u in centros(.4, 11, 4)], [B_(u, 1.35, 3.1, marco='cantera', cejilla=True, balcon=True, jamba=.2) for u in centros(.4, 11, 4)]]], mat='sillar', zoc='cantera', rnd=r)
    m, m3 = Muro(R[0], R[1]), Muro(R[3], R[0])
    for a, b in ((0, h0 - .15), (h0 + .1, al - .75)):
        for u in [.3] + [(p + q) / 2 for p, q in zip(us, us[1:])] + [17.7]:
            pilastra(M, m, u, a, b, .46, .12, 'cantera')
        for u in (.3, 3.05, 5.7, 8.35, 11.1):
            pilastra(M, m3, u, a, b, .46, .12, 'cantera')
    cornisa(M, linea(R, (3, 0, 1)), h0, 'sencilla', 'cantera')
    balcon(M, m, us[3] - 1.6, us[3] + 1.6, h0 + .12, .95, aros=True)
    azotea(M, R, al - .05)
    cornisa(M, linea(R, (3, 0, 1)), al, 'rica', 'cantera', denticulos=True)
    balaustrada(M, linea(R, (3, 0)), al + .1, .85)
    balaustrada(M, [R[0], (us[3] - X - 2.2, -Y)], al + .1, .85)
    balaustrada(M, [(us[3] - X + 2.2, -Y), R[1]], al + .1, .85)
    mu = Muro((us[3] - X - 2.2, -Y), (us[3] - X + 2.2, -Y))
    forma(M, mu, al + .1, campana(4.4, 2.6, 1.0), 'sillar', .4, 'cantera')
    M.torno(mu.p(2.2, .02, al + 1.45), [(0, 0)] * 2, 5, 'cantera')
    if not M.det:
        for j in range(16):
            t0, t1 = TAU * j / 16, TAU * (j + 1) / 16
            q = lambda rr, t: (2.2 + rr * math.cos(t), al + 1.45 + rr * math.sin(t))
            for a, b, o, mt in ((0, .5, .05, 'moldura'), (.5, .62, .1, 'cantera')):
                P = [mu.p(*q(a, t0)[:1], o, q(a, t0)[1]), mu.p(q(b, t0)[0], o, q(b, t0)[1]), mu.p(q(b, t1)[0], o, q(b, t1)[1]), mu.p(q(a, t1)[0], o, q(a, t1)[1])]
                M.cara(P if a else [P[0], P[1], P[2]], mt, mu.n3)
            M.cara([mu.p(q(.62, t0)[0], .1, q(.62, t0)[1]), mu.p(q(.62, t1)[0], .1, q(.62, t1)[1]), mu.p(q(.62, t1)[0], 0, q(.62, t1)[1]), mu.p(q(.62, t0)[0], 0, q(.62, t0)[1])], 'cantera', mu.d3 * math.cos(t0) + Vector((0, 0, math.sin(t0))))
        M.barra(mu.p(2.2, .07, al + 1.45), mu.p(2.2, .07, al + 1.85), .02)
        M.barra(mu.p(2.2, .07, al + 1.45), mu.p(2.45, .07, al + 1.35), .025)
    pretil(M, linea(R, (1, 2, 3)), al, .7, 'sillar')
    for c in ((-X + .2, -Y + .2), (X - .2, -Y + .2), (us[3] - X - 2.2, -Y + .16), (us[3] - X + 2.2, -Y + .16)):
        pinaculo(M, (*c, al + .95), .95)


@modelo(18, 11.4, 'esquina', 'centro', 'barrio', 'malecon')
def tienda_toldos(M, r):
    h0 = 5.0
    us = centros(.4, 17.6, 6)
    al = cuerpo(M, R, [h0], [
        [[P_(u, 1.9, 3.3, t=('puerta_vidrio', 'porton', 'puerta_vidrio')[k % 3], arco='rebajado', marco='moldura', toldo=('lona' if k in (0, 1, 3, 4) else None)) for k, u in enumerate(us)]],
        None, [[W_(u) for u in centros(1, 17, 4)]],
        [[P_(1.9, 1.9, 3.3, t='puerta_vidrio', arco='rebajado', marco='moldura', toldo='lona'), P_(5.2, 1.3, 3.0), R_(7.8), R_(10.1)]]], rnd=r)
    m = Muro(R[0], R[1])
    for u in [.25] + [(a + b) / 2 for a, b in zip(us, us[1:])] + [17.75]:
        pilastra(M, m, u, 0, h0 - .45, .36, .08, 'moldura')
    azotea(M, R, al - .05)
    cornisa(M, linea(R, (3, 0, 1)), al, 'rica')
    pretil(M, linea(R, (1, 2, 3, 0)), al + .1, .7)
    forma(M, m, al + .1, [(0, .7), (4.0, .7)] + [(4 + a, b) for a, b in escalonado(10, 1.9, .7)] + [(14, .7), (18, .7)])
    # Segundo piso remetido con terraza
    q = rect(-3.5, -1.6, X, Y)
    a2 = cuerpo(M, q, [3.7], [[[B_(u, h=2.5, t='persiana') for u in centros(.5, 12, 4)]], None, [[W_(u) for u in centros(1, 11, 3)]], [[B_(2.2, h=2.5, t='persiana'), W_(5)]]], al, 'muro', 1, None, base=False, rnd=r)
    dos_aguas(M, -3.5, X, -1.6, Y, a2, 1.6, .5, .16)
    for x, y in ((-7.5, -4.4), (-7.9, -2.0), (-7.7, 1.5), (-5.0, 4.6)):
        maceta(M, x, y, al, 1.3)


# =====================================================================================
#  Lotes sueltos para calles torcidas
# =====================================================================================
class Lat(list):
    """Costado de un lote: lleva imposta entre pisos y pilastras en los extremos."""


def lat(L, n=2, alto=1, **k):
    """Costado con ventanas, por si el vecino no lo tapa."""
    return Lat([[W_(u, 1.0, 1.6, 1.3, reja=True, **k) for u in centros(.6, L - .6, n)]] + [[W_(u, **k) for u in centros(.6, L - .6, n)] for _ in range(alto - 1)])


@modelo(8, 10, 'lote', 'centro', 'barrio')
def baja_a(M, r):
    p = rect(-4, -5, 4, 5)
    al = cuerpo(M, p, [5.0], [[[R_(1.5, cejilla=True), P_(4.0, 1.45, 3.15, t='porton', cejilla=True, farol=True), R_(6.5, cejilla=True)]], lat(10), [[P_(2.5), W_(5.5)]], lat(10)], rnd=r)
    m = Muro(p[0], p[1])
    azotea(M, p, al - .05)
    cornisa(M, p, al, 'sencilla', cerrado=True)
    pretil(M, [p[1], p[2], p[3], p[0]], al, .55)
    forma(M, m, al, ondas(8, 1.2, 1, .55))
    cadena(M, m, .05, .8, 4.7, 1)
    cadena(M, m, 7.95, .8, 4.7, -1)
    gargola(M, m, 2.75, al - .5)
    gargola(M, m, 5.25, al - .5)
    follaje(M, 1, 3.4, al - .4, 1.1, r, 16)


@modelo(10.6, 11, 'lote', 'centro', 'barrio')
def baja_b(M, r):
    p = rect(-5.3, -5.5, 5.3, 5.5)
    al = cuerpo(M, p, [5.7], [[[R_(1.5, h=2.7, reja='madera', tejadillo=True), R_(3.6, h=2.7, reja='madera', tejadillo=True), V(u=6.4, w=2.0, z=0., h=3.8, t='zaguan', arco='medio', marco='cantera', jamba=.3, sale=.09, umbral=True, clave=True), R_(9.2, h=2.7, reja='madera', tejadillo=True)]], lat(11), [[P_(3), W_(6)]], lat(11)], zoc='mamposteria', rnd=r)
    m = Muro(p[0], p[1])
    for u in (4.95, 7.85):
        pilastra(M, m, u, 0, 5.3, .36, .13, 'cantera')
    azotea(M, p, al - .05)
    cornisa(M, p, al, 'ladrillo', cerrado=True)
    pretil(M, [p[1], p[2], p[3], p[0]], al, .5)
    forma(M, m, al, [(0, .5), (4.4, .5)] + [(4.4 + a, b) for a, b in campana(4, 1.9, .5)] + [(8.4, .5), (10.6, .5)])
    cuarto(M, -2, 3, al, rnd=r)


@modelo(6.2, 11, 'lote', 'centro')
def angosta(M, r):
    p = rect(-3.1, -5.5, 3.1, 5.5)
    al = cuerpo(M, p, [4.8, 4.2, 3.7], [
        [[P_(1.55, 1.3, 3.2, t='puerta'), P_(4.4, 1.6, 3.4, t='puerta_vidrio', arco='rebajado')], [B_(1.7, balcon=True, cejilla=True, fronton=True), B_(4.5, balcon=True, cejilla=True, fronton=True)], [B_(1.7, h=2.3, t='persiana', balcon=True, vuelo=.2), B_(4.5, h=2.3, t='persiana', balcon=True, vuelo=.2)]],
        [[], [W_(3), W_(8)], [W_(3), W_(8)]], [[P_(3)], [W_(2), W_(4.4)], [W_(2), W_(4.4)]], [[], [W_(3), W_(8)], [W_(3), W_(8)]]], rnd=r)
    m = Muro(p[0], p[1])
    for z in (4.7, 8.9):
        cornisa(M, [p[0], p[1]], z, 'imposta')
    for u in (.2, 6.0):
        pilastra(M, m, u, 0, al - .6, .34, .08)
    azotea(M, p, al - .05)
    cornisa(M, p, al, 'rica', cerrado=True)
    pretil(M, [p[1], p[2], p[3], p[0]], al + .1, .6)
    forma(M, m, al + .1, campana(6.2, 2.0, .6))
    cuarto(M, 1, 3.6, al, 2.4, 2.4, rnd=r)


@modelo(12.4, 11, 'lote', 'centro', 'malecon')
def corrido(M, r):
    p = rect(-6.2, -5.5, 6.2, 5.5)
    us = centros(.4, 12, 5)
    al = cuerpo(M, p, [4.9, 4.5], [
        [[P_(us[0], t='puerta_vidrio', cejilla=True), P_(us[1], t='puerta_vidrio', cejilla=True), P_(us[2], 1.8, 3.6, t='porton', arco='medio', clave=True, jamba=.24), P_(us[3], t='puerta', cejilla=True), W_(us[4], 1.2, 2.1, 1.0, reja=True)], [B_(u, cejilla=True, persiana=True) for u in us]],
        lat(11, 3, 2), [[P_(3)], [W_(u) for u in centros(1, 11, 3)]], lat(11, 3, 2)], rnd=r)
    m = Muro(p[0], p[1])
    balcon(M, m, .35, 12.05, 5.02, .85, cada=1.45, aros=True)
    azotea(M, p, al - .05)
    cornisa(M, p, al, 'rica', cerrado=True, denticulos=True)
    balaustrada(M, [p[0], p[1]], al + .1, .85)
    pretil(M, [p[1], p[2], p[3], p[0]], al + .1, .7)
    for u in (.2, 12.2):
        pinaculo(M, m.p(u, -.16, al + .95), .85)
    tragaluz(M, 1, 1, al)


@modelo(13.6, 12, 'lote', 'plaza')
def portal_alto(M, r):
    h0, h1, g = 4.9, 4.4, 3.1
    p = rect(-6.8, -6, 6.8, 6)
    d = rect(-6.8, -6 + g, 6.8, 6)
    cuerpo(M, d, [h0], [[[P_(u, 1.5, 3.2, t=t, arco='rebajado') for u, t in zip(centros(.3, 13.3, 5), ('puerta_vidrio', 'puerta_vidrio', 'porton', 'puerta_vidrio', 'puerta'))]], lat(8.9), [[P_(3), W_(8)]], lat(8.9)], rnd=r)
    arcada(M, p, (0,), h0, g, 'cantera', (5,), 2.1)
    fr = rect(-6.8, -6, 6.8, -6 + g)
    piso_portal(M, fr)
    M.tapa(fr, h0 - .1, 'madera_vieja', False, ao=[.35] * 4)
    for x, sg in ((-6.8, -1), (6.8, 1)):
        mu = Muro((x, -6 + g), (x, -6)) if sg < 0 else Muro((x, -6), (x, -6 + g))
        v = V(u=g / 2, w=1.7, z=0., h=3.6, arco='medio', t='arcada', d=.45, marco='cantera', jamba=.13)
        pared(M, mu, 0, h0, [v], 'cantera')
        vano(M, mu, v, r)
        pared(M, mu, -HONDO, 0, [], 'mamposteria')
    cornisa(M, [p[3], p[0], p[1], p[2]], h0 + .02, 'imposta', 'cantera')
    al = cuerpo(M, p, [h1], [[[B_(u, balcon=True, cejilla=True) for u in centros(0, 13.6, 5)]], lat(12, 3)[:0] + [[W_(u) for u in centros(1, 11, 3)]], [[W_(u) for u in centros(1, 12, 4)]], [[W_(u) for u in centros(1, 11, 3)]]], h0, zoc=None, rnd=r)
    azotea(M, p, al - .05)
    cornisa(M, p, al, 'rica', 'cantera', cerrado=True, denticulos=True)
    pretil(M, [p[1], p[2], p[3], p[0]], al + .1, .7)
    m = Muro(p[0], p[1])
    forma(M, m, al + .1, escalonado(13.6, 1.7, .7))
    for u in (.3, 5.5, 8.1, 13.3):
        pinaculo(M, m.p(u, -.16, al + (1.05 if u in (.3, 13.3) else 1.72)), .8)


@modelo(11, 11.4, 'lote', 'plaza', 'barrio')
def portal_teja(M, r):
    h, g = 3.9, 2.9
    p = rect(-5.5, -5.7, 5.5, 5.7)
    d = rect(-5.5, -5.7 + g, 5.5, 5.7)
    al = cuerpo(M, d, [4.6], [[[P_(1.8, 1.3, 2.8), W_(4.1, 1.2, 1.9, .95, reja='madera'), P_(6.7, 1.7, 3.0, t='porton', arco='rebajado'), W_(9.3, 1.2, 1.9, .95, reja='madera')]], lat(8.5), [[P_(3), W_(7)]], lat(8.5)], zoc='mamposteria', rnd=r)
    arcada(M, p, (0,), 3.45, g, 'muro', (4,), 2.15, True, 'medio', .4)
    fr = rect(-5.5, -5.7, 5.5, -5.7 + g)
    piso_portal(M, fr)
    for x in (-5.5, 5.5):
        mu = Muro((x, -5.7 + g), (x, -5.7)) if x < 0 else Muro((x, -5.7), (x, -5.7 + g))
        pared(M, mu, 2.7, 3.45, [], 'muro')
        pared(M, mu, -HONDO, 0, [], 'mamposteria')
    m2 = Muro(d[0], d[1])
    tejadillo(M, m2, -.15, 11.15, 3.5, g + .35, .95)
    dos_aguas(M, -5.5, 5.5, d[0][1], 5.7, al, 1.9, .35, .16)


@modelo(17, 16, 'lote', 'centro', 'quinta')
def casona_patio(M, r):
    w, d = 8.5, 8.
    p = [(-w, -d), (w, -d), (w, d), (w - 5, d), (w - 5, -d + 6), (-w + 5, -d + 6), (-w + 5, d), (-w, d)]
    h0, h1 = 5.2, 4.4
    us = centros(.5, 16.5, 6)
    pb = [R_(us[0]), R_(us[1]), V(u=8.5, w=2.4, z=0., h=4.0, t='zaguan', arco='medio', marco='cantera', jamba=.34, sale=.1, umbral=True, clave=True), R_(us[4]), R_(us[5])]
    pa = [B_(u, cejilla=True, balcon=True) for u in (us[0], us[1])] + [B_(8.5, 1.5, 3.1, cejilla=True, fronton=True, marco='cantera', jamba=.22)] + [B_(u, cejilla=True, balcon=True) for u in (us[4], us[5])]
    al = cuerpo(M, p, [h0, h1], [[pb, pa], lat(16, 4, 2), [], [[P_(3), P_(7)], [W_(3), W_(7)]], [[P_(3.5)], [B_(3.5)]], [[P_(3), P_(7)], [W_(3), W_(7)]], [], lat(16, 4, 2)], rnd=r)
    m = Muro(p[0], p[1])
    balcon(M, m, 6.9, 10.1, h0 + .12, .95, aros=True)
    for u in (6.45, 10.55):
        pilastra(M, m, u, 0, h0 - .1, .46, .16, 'cantera')
        pilastra(M, m, u, h0 + .1, al - .6, .4, .12, 'cantera')
    cadena(M, m, .05, .8, al - .5, 1)
    cadena(M, m, 16.95, .8, al - .5, -1)
    cornisa(M, [p[7], p[0], p[1], p[2]], h0, 'imposta', 'cantera')
    azotea(M, p, al - .05)
    cornisa(M, [p[7], p[0], p[1], p[2]], al, 'rica', 'cantera')
    pretil(M, p, al + .1, .7, cerrado=True)
    forma(M, m, al + .1, [(0, .7), (5.6, .7)] + [(5.6 + a, b) for a, b in campana(5.8, 2.7, .7)] + [(11.4, .7), (17, .7)])
    for u in (.2, 5.9, 11.1, 16.8):
        pinaculo(M, m.p(u, -.16, al + .8), .9)
    # El patio asoma por atrás con sus árboles
    pared(M, Muro((w - 5, d), (-w + 5, d)), -HONDO, 3.2, [], 'muro')
    pared(M, Muro((-w + 5, d), (w - 5, d)), 0, 3.2, [], 'muro')
    M.solidos.append((rect(-w + 5, d - .3, w - 5, d), -HONDO, 3.2))
    M.tapa(rect(-w + 5, -d + 6, w - 5, d), .05, 'cantera')
    M.barra((0, 3.4, 0), (.2, 3.5, 5.6), .2, 'madera_vieja', 6)
    for q in ((0, 3.4, 6.4, 2.4), (-1.2, 4.4, 7.4, 1.8), (1.3, 2.6, 7.6, 1.9)):
        follaje(M, *q, r, 60)


@modelo(11, 11, 'lote', 'centro', 'barrio')
def ochavo_chico(M, r):
    c, w = 2.6, 5.5
    p = [(-w + c, -w), (w, -w), (w, w), (-w, w), (-w, -w + c)]
    al = cuerpo(M, p, [5.0], [[[P_(1.7, t='puerta_vidrio', cejilla=True), R_(4.2, cejilla=True), R_(6.7, cejilla=True)]], lat(11), [[P_(3), W_(7)]], [[P_(1.6, cejilla=True), R_(4.2, cejilla=True), R_(6.8, cejilla=True)]],
                              [[P_(c * .707, 1.8, 3.4, t='puerta_vidrio', arco='medio', clave=True)]]], rnd=r)
    azotea(M, p, al - .05)
    cornisa(M, p, al, 'rica', cerrado=True)
    m = Muro(p[4], p[0])
    pretil(M, [p[0], p[1], p[2], p[3], p[4]], al + .1, .65)
    forma(M, m, al + .1, campana(m.l, 1.8, .65))
    for q in (p[4], p[0]):
        pinaculo(M, (q[0] * .97, q[1] * .97, al + .8), .8)
    cuarto(M, 2, 2.6, al, 3, 2.6, rnd=r)


@modelo(9.6, 9, 'lote', 'centro', 'barrio')
def ruina(M, r):
    w, d = 4.8, 4.5
    p = rect(-w, -d, w, d)
    M.tono = 0
    esp = [(0, 4.4, 1.5, [V(u=1.7, w=1.25, z=.8, h=2.3, t='nada', marco='cantera'), V(u=4.7, w=1.8, z=0., h=3.5, t='nada', arco='medio', marco='cantera', jamba=.26, sale=.08), V(u=7.9, w=1.25, z=.8, h=2.3, t='tapiado', marco='cantera')]),
           (1, 3.0, 1.6, []), (2, 2.4, 1.0, []), (3, 3.4, 1.5, [V(u=4.5, w=1.2, z=.9, h=1.8, t='nada', marco='plano')])]
    for i, h, extra, vs in esp:
        mu = Muro(p[i], p[(i + 1) % 4])
        pared(M, mu, 0, h, vs, 'muro' if i in (0, 3) else 'ladrillo')
        pared(M, Muro(mu.p(mu.l, -.5, 0)[:2], mu.p(0, -.5, 0)[:2]), 0, h, [V(v, u=mu.l - v.u) for v in vs], 'ladrillo')
        pared(M, mu, -HONDO, 0, [], 'mamposteria')
        for v in vs:
            if v.t == 'nada':
                C = contorno(v, 4 if M.det else 8)
                j = v.jamba or .16
                barre_vano(M, mu, C, [(0, -.5), (0, .045), (j, .045), (j, 0)], ['ladrillo', v.marco if v.marco != 'plano' else 'ladrillo', v.marco if v.marco != 'plano' else 'ladrillo'])
                if v.z > .1:
                    M.cara([mu.p(v.u - v.w / 2, 0, v.z), mu.p(v.u + v.w / 2, 0, v.z), mu.p(v.u + v.w / 2, -.5, v.z), mu.p(v.u - v.w / 2, -.5, v.z)], 'ladrillo', (0, 0, 1))
            else:
                vano(M, mu, v, r)
        forma(M, mu, h, roto(mu.l, extra, random.Random(11 + i)), 'muro' if i in (0, 3) else 'ladrillo', .5, None)
        M.solidos.append(([mu.p(0, 0, 0)[:2], mu.p(mu.l, 0, 0)[:2], mu.p(mu.l, -.5, 0)[:2], mu.p(0, -.5, 0)[:2]], -HONDO, h))
    zocalo(M, Muro(p[0], p[1]), esp[0][3], .8, .035, 'cantera')
    cadena(M, Muro(p[0], p[1]), .05, .8, 3.6, 1)
    M.tapa(rect(-w + .4, -d + .4, w - .4, d - .4), .05, 'azotea')
    M.barra((1, 1, 0), (1.2, 1.2, 4), .17, 'madera_vieja', 6)
    for q in ((1.2, 1.2, 4.6, 2.2), (.2, 2.0, 5.4, 1.7), (-2.6, -.5, .6, 1.3), (3.2, -1.6, .5, 1.1)):
        follaje(M, *q, r, 50)


@modelo(9.2, 10, 'lote', 'centro', 'loma', 'malecon')
def alta_madera(M, r):
    p = rect(-4.6, -5, 4.6, 5)
    al = cuerpo(M, p, [4.4, 3.9], [
        [[P_(1.5, t='puerta'), P_(4.6, 1.9, 3.3, t='porton', arco='rebajado', farol=True), W_(7.6, 1.2, 1.9, 1.1, reja='madera')], [B_(u, 1.2, 2.6, t='persiana', marco='madera') for u in (1.6, 4.6, 7.6)]],
        lat(10, 2, 2), [[P_(3)], [W_(3), W_(6)]], lat(10, 2, 2)], zoc='mamposteria', rnd=r)
    galeria(M, Muro(p[0], p[1]), .1, 9.1, 4.52, 2.75, 1.15)
    dos_aguas(M, -4.6, 4.6, -5, 5, al, 2.2, .3, .16)


@modelo(10.4, 11, 'lote', 'centro', 'malecon', 'loma')
def vigia(M, r):
    p = rect(-5.2, -5.5, 5.2, 5.5)
    al = cuerpo(M, p, [4.7, 4.2], [
        [[P_(1.7, 1.7, 3.4, t='porton', arco='rebajado'), R_(4.4), R_(6.6), P_(8.9)], [B_(u, balcon=True, cejilla=True, persiana=False) for u in (1.7, 4.4, 6.6, 8.9)]],
        lat(11, 3, 2), [[P_(3)], [W_(3), W_(7)]], lat(11, 3, 2)], rnd=r)
    azotea(M, p, al - .05)
    cornisa(M, [p[0], p[1]], 4.6, 'imposta')
    cornisa(M, p, al, 'sencilla', cerrado=True)
    pretil(M, p, al, .75, cerrado=True)
    t = rect(1.4, -5.4, 5.1, -1.7)
    arcos = lambda: [[V(u=1.85, w=1.5, z=.95, h=1.9, t='persiana', arco='medio', marco='moldura', jamba=.13)]]
    a2 = cuerpo(M, t, [3.5], [arcos() for _ in range(4)], al, 'muro', 0, None, base=False, rnd=r)
    cornisa(M, t, a2, 'sencilla', cerrado=True)
    cuatro_aguas(M, 1.4, 5.1, -5.4, -1.7, a2 + .02, 1.3, .38)
    for x, y in ((-4.2, -4.3), (-2.6, -4.5), (-4.4, -1.4)):
        maceta(M, x, y, al, 1.2)


@modelo(9, 8.6, 'lote', 'barrio', 'loma')
def teja_chica(M, r):
    p = rect(-4.5, -4.3, 4.5, 4.3)
    al = cuerpo(M, p, [3.8], [[[W_(1.5, 1.05, 1.75, .9, reja='madera'), P_(4.3, 1.25, 2.7, t='puerta', marco='moldura'), W_(7.2, 1.05, 1.75, .9, reja='madera')]], lat(8.6), [[P_(2), W_(6)]], lat(8.6)], zoc='mamposteria', rnd=r)
    dos_aguas(M, -4.5, 4.5, -4.3, 4.3, al, 1.9, .5, .2)
    f = lambda u, o, z: Vector((2.6 + u, 1.8 - o, z))
    M.caja(f, (0, 0, al + 1.5), (.65, .65, 1.9), 'muro', .03, ('abajo',))
    M.caja(f, (0, 0, al + 2.5), (.8, .8, .1), 'ladrillo', .02)


@modelo(12.4, 10, 'lote', 'barrio', 'loma', 'quinta')
def teja_corredor(M, r):
    w = 6.2
    g = 2.2
    d = rect(-w, -5 + g, w, 5)
    al = cuerpo(M, d, [4.1], [[[P_(1.8, 1.2, 2.7, marco='moldura'), W_(4.2, 1.1, 1.8, .9, reja='madera'), P_(6.6, 1.5, 2.8, t='porton', marco='cantera'), W_(9.0, 1.1, 1.8, .9, reja='madera'), P_(11.0, 1.1, 2.7, marco='moldura')]], lat(7.8), [[P_(3), W_(8)]], lat(7.8)], zoc='mamposteria', rnd=r)
    m = Muro((-w, -5), (w, -5))
    piso_portal(M, rect(-w, -5, w, -5 + g), .02)
    pared(M, m, -HONDO, .02, [], 'mamposteria')
    for x in (-w, w):
        pared(M, Muro((x, -5 + g), (x, -5)) if x < 0 else Muro((x, -5), (x, -5 + g)), -HONDO, .02, [], 'mamposteria')
    for k in range(6):
        u = .2 + 12 * k / 5
        M.caja(m.p, (u, -.14, 1.45), (.17, .17, 2.5), 'madera', .025, ('abajo',))
        M.caja(m.p, (u, -.14, .16), (.36, .36, .32), 'cantera', .03, ('abajo',))
        M.caja(m.p, (u, -.14, 2.66), (.7, .13, .13), 'madera', .02)
        c = m.p(u, -.14, 0)
        M.solidos.append((rect(c.x - .12, c.y - .12, c.x + .12, c.y + .12), 0, 2.7))
    M.caja(m.p, (w, -.14, 2.82), (12.4, .15, .18), 'madera', .015)
    tejadillo(M, Muro(d[0], d[1]), -.2, 12.6, 2.92, g + .3, .75)
    dos_aguas(M, -w, w, -5 + g, 5, al, 1.8, .25, .2)


@modelo(9.8, 10, 'lote', 'centro', 'barrio')
def sesgada(M, r):
    # El frente va torcido, como si la casa siguiera la calle vieja
    p = [(-4.9, -5), (4.9, -3.7), (4.9, 5), (-4.9, 5)]
    m = Muro(p[0], p[1])
    al = cuerpo(M, p, [4.6, 4.0], [
        [[P_(1.6, t='puerta'), W_(4.0, 1.2, 2.0, 1.0, reja=True), P_(6.4, 1.7, 3.3, t='puerta_vidrio', arco='rebajado', toldo='lona'), P_(8.7, 1.1, 2.9)], [B_(1.6, balcon=True), B_(4.0, t='persiana'), B_(6.4, balcon=True), B_(8.7, t='persiana', w=1.0)]],
        lat(8.7, 2, 2), [[P_(3)], [W_(3), W_(6)]], lat(10, 2, 2)], rnd=r)
    cornisa(M, [p[0], p[1]], 4.5, 'imposta')
    azotea(M, p, al - .05)
    cornisa(M, p, al, 'ladrillo', cerrado=True)
    pretil(M, [p[1], p[2], p[3], p[0]], al, .6)
    forma(M, m, al, [(0, .6), (m.l * .55, .6), (m.l * .55 + .01, 1.15), (m.l, 1.15)])
    cuarto(M, -2, 2.6, al, 3.2, 2.8, 2.6, 1, rnd=r)


@modelo(7, 6.2, 'lote', 'centro', 'barrio', 'poco_fondo')
def accesoria(M, r):
    p = rect(-3.5, -3.1, 3.5, 3.1)
    al = cuerpo(M, p, [4.7], [[[P_(1.4, 1.2, 2.9), R_(3.6, h=2.3, cejilla=True), P_(5.7, 1.3, 2.9, t='puerta_vidrio')]], lat(6.2, 1), [[P_(3)]], lat(6.2, 1)], rnd=r)
    m = Muro(p[0], p[1])
    azotea(M, p, al - .05)
    cornisa(M, p, al, 'ladrillo', cerrado=True)
    pretil(M, [p[1], p[2], p[3], p[0]], al, .5)
    forma(M, m, al, escalonado(7, 1.25, .5))
    gargola(M, m, 2.5, al - .5)


@modelo(6.4, 6.6, 'lote', 'centro', 'loma', 'malecon', 'poco_fondo')
def accesoria_alta(M, r):
    p = rect(-3.2, -3.3, 3.2, 3.3)
    al = cuerpo(M, p, [4.3, 3.9], [[[P_(1.6, 1.5, 3.1, t='porton', arco='rebajado'), P_(4.6, 1.4, 3.0, t='puerta_vidrio')], [B_(1.7, balcon=True, cejilla=True), B_(4.7, balcon=True, cejilla=True)]],
                                  lat(6.6, 1, 2), [[P_(3)], [W_(3)]], lat(6.6, 1, 2)], tono=1, zoc='mamposteria', rnd=r)
    cornisa(M, [p[0], p[1]], 4.2, 'imposta')
    dos_aguas(M, -3.2, 3.2, -3.3, 3.3, al, 1.7, .45, .14)


@modelo(9.4, 6.4, 'lote', 'centro', 'barrio', 'malecon', 'poco_fondo')
def tendajon(M, r):
    p = rect(-4.7, -3.2, 4.7, 3.2)
    al = cuerpo(M, p, [4.9], [[[P_(1.8, 1.8, 3.2, t='puerta_vidrio', arco='rebajado', marco='moldura', toldo='lona'), P_(4.7, 1.8, 3.2, t='porton', arco='rebajado', marco='moldura'), P_(7.6, 1.8, 3.2, t='puerta_vidrio', arco='rebajado', marco='moldura', toldo='lona')]],
                               lat(6.4, 1), [[P_(3), W_(6)]], lat(6.4, 1)], tono=1, rnd=r)
    m = Muro(p[0], p[1])
    for u in (.2, 3.25, 6.15, 9.2):
        pilastra(M, m, u, 0, al - .5, .3, .07)
    azotea(M, p, al - .05)
    cornisa(M, p, al, 'sencilla', cerrado=True)
    pretil(M, [p[1], p[2], p[3], p[0]], al, .55)
    forma(M, m, al, ondas(9.4, 1.0, 3, .5))
    cuarto(M, 2, 1, al, 2.6, 2.4, 2.3, 2, rnd=r)


@modelo(16, 14, 'lote', 'quinta')
def quinta(M, r):
    g = 2.6
    w, d = 8., 7.
    q = rect(-w + g, -d + g, w - g, d - g)
    fr = [[W_(1.6, 1.2, 2.2, .7, t='persiana'), W_(3.6, 1.2, 2.2, .7, t='persiana'), P_(5.4, 1.7, 3.0, t='puerta_vidrio', arco='medio', clave=True), W_(7.2, 1.2, 2.2, .7, t='persiana'), W_(9.2, 1.2, 2.2, .7, t='persiana')]]
    al = cuerpo(M, q, [4.6], [fr, [[B_(2, t='persiana'), B_(4.4, t='persiana'), B_(6.8, t='persiana')]], [[P_(3), W_(6), W_(9)]], [[B_(2, t='persiana'), B_(4.4, t='persiana'), B_(6.8, t='persiana')]]], rnd=r, base=False)
    p = rect(-w, -d, w, d)
    arcada(M, p, (0, 1, 3), 3.5, g, 'muro', (6, 5, 5), 2.1, True, 'medio', .36)
    pared(M, Muro(p[2], p[3]), -HONDO, 0, [], 'mamposteria')
    piso_portal(M, p)
    M.solidos.append((p, -HONDO, .015))
    # Faldón sobre el corredor y techo central más alto
    for i in (0, 1, 3):
        mu = Muro(q[i], q[(i + 1) % 4])
        n = mu.n3 * .9 + Vector((0, 0, g + .4))
        s = g + .4
        f = mu.p
        a0, a1 = -s, mu.l + s
        if i == 1:
            a1 = mu.l + g + .4
        M.cara([f(a0, s, 3.55), f(a1, s, 3.55), f(mu.l, 0, 4.45), f(0, 0, 4.45)], 'teja', n)
        M.cara([f(a0, s, 3.5), f(a1, s, 3.5), f(mu.l, 0, 4.4), f(0, 0, 4.4)], 'madera_vieja', -n, ao=[.5, .5, .25, .25])
        bocas_teja(M, f, a0 + .05, a1 - .05, s, 3.55, mu.n3)
    cuatro_aguas(M, q[0][0], q[1][0], q[0][1], q[2][1], al, 2.3, .45)
    for x in (-6.9, -4, 4, 6.9):
        maceta(M, x, -d + .7, .02, 1.4)


@modelo(8.4, 15, 'lote', 'capilla')
def capilla(M, r):
    w, d = 4.2, 7.5
    p = rect(-w, -d, w, d)
    al = cuerpo(M, p, [6.2], [[[P_(4.2, 2.0, 3.7, t='porton', arco='medio', jamba=.34, sale=.1, clave=True), V(u=4.2, w=1.1, z=4.6, h=1.1, t='ventana', marco='cantera', jamba=.14)]],
                               [[W_(u, .9, 1.6, 3.4, arco='medio', marco='cantera') for u in centros(1, 14, 4)]], [], [[W_(u, .9, 1.6, 3.4, arco='medio', marco='cantera') for u in centros(1, 14, 4)]]], rnd=r)
    m = Muro(p[0], p[1])
    for u in (.3, 2.5, 5.9, 8.1):
        pilastra(M, m, u, 0, 5.9, .42, .13, 'cantera')
    for i in (1, 3):
        s = Muro(p[i], p[(i + 1) % 4])
        for u in (.4, 4.2, 7.5, 10.8, 14.6):
            pilastra(M, s, u, 0, 5.2, .7, .4, 'muro', False)
    cornisa(M, p, al, 'sencilla', 'cantera', cerrado=True)
    dos_aguas_y(M, -w, w, -d + .4, d, al, 1.9)
    # Espadaña con dos campanas
    T = [(0, .4), (.9, .4), (.91, 1.5), (1.6, 1.5), (1.61, 3.3), (2.3, 3.3), (3.2, 3.9), (4.2, 4.7), (5.2, 3.9), (6.1, 3.3), (6.79, 3.3), (6.8, 1.5), (7.49, 1.5), (7.5, .4), (8.4, .4)]
    forma(M, m, al, T, 'muro', .6, 'cantera')
    for u in (3.1, 5.3):
        for o in (.02, -.62):
            v = V(u=u, w=1.1, z=al + 1.0, h=1.8, arco='medio')
            C = contorno(v)
            M.cara([m.p(a, o, z) for a, z in C], 'negro', m.n3 * (1 if o > 0 else -1))
        barre_vano(M, m, contorno(V(u=u, w=1.1, z=al + 1.0, h=1.8, arco='medio')), [(0, .02), (0, .08), (.14, .08), (.14, 0)], ['cantera'] * 3)
        M.torno(m.p(u, .1, al + 1.35), [(.33, 0), (.27, .12), (.2, .45), (.1, .6), (0, .62)], 12, 'bronce')
    for u in (.5, 7.9):
        pinaculo(M, m.p(u, -.3, al + .45), .9)
    cruz(M, m.p(4.2, -.3, al + 4.75), 1.1)


def cruz(M, c, k=1.):
    x, y, z = c
    f = lambda u, o, zz: Vector((x + u, y - o, zz))
    M.caja(f, (0, 0, z + .6 * k), (.09 * k, .09 * k, 1.2 * k), 'hierro', .01)
    M.caja(f, (0, 0, z + .8 * k), (.62 * k, .08 * k, .09 * k), 'hierro', .01)


def dos_aguas_y(M, x0, x1, y0, y1, z, sube, vuela=.35):
    xm = (x0 + x1) / 2
    p = sube / (xm - x0)
    for a, sg in ((x0 - vuela, -1), (x1 + vuela, 1)):
        zb = z - vuela * p
        M.cara([(a, y0, zb + .1), (a, y1 + .2, zb + .1), (xm, y1 + .2, z + sube + .1), (xm, y0, z + sube + .1)], 'teja', (sg * p, 0, 1))
        mu = Muro((a, y1 + .2), (a, y0)) if sg < 0 else Muro((a, y0), (a, y1 + .2))
        bocas_teja(M, mu.p, 0, mu.l, 0, zb + .1, mu.n3)
    M.barra((xm, y0, z + sube + .12), (xm, y1 + .2, z + sube + .12), .13, 'teja', 6)
    M.cara([(x0, y1, z), (x1, y1, z), (xm, y1, z + sube)], 'muro', (0, 1, 0))


@modelo(21, 34, 'templo')
def templo(M, r):
    """Parroquia de dos torres con portada de cantera, contrafuertes y cúpula sobre el crucero."""
    n, d = 5.2, 17.
    T = 5.0
    nave = rect(-n, -d + 1, n, d)
    al = cuerpo(M, nave, [11.], ['nada', [[V(u=u, w=1.3, z=6., h=2.6, t='ventana', arco='medio', marco='cantera', jamba=.2) for u in centros(5, 32, 5)]], [[]], [[V(u=u, w=1.3, z=6., h=2.6, t='ventana', arco='medio', marco='cantera', jamba=.2) for u in centros(1, 28, 5)]]], rnd=r)
    for i in (1, 3):
        s = Muro(nave[i], nave[(i + 1) % 4])
        for u in centros(5, 32, 5) if i == 1 else centros(1, 28, 5):
            u += 2.7
            f = s.p
            M.caja(f, (u, .6, 4.), (1.1, 1.2, 8.), 'muro', .04, ('atras', 'abajo'))
            M.cara([f(u - .55, 1.2, 8), f(u + .55, 1.2, 8), f(u + .55, 0, 9.4), f(u - .55, 0, 9.4)], 'cantera', s.n3 + Vector((0, 0, 1)))
            for sg in (-1, 1):
                M.cara([f(u + sg * .55, 1.2, 8), f(u + sg * .55, 0, 9.4), f(u + sg * .55, 0, 8)], 'muro', s.d3 * sg)
            c0, c1 = f(u - .55, 0, 0), f(u + .55, 1.2, 0)
            M.solidos.append((rect(min(c0.x, c1.x), min(c0.y, c1.y), max(c0.x, c1.x), max(c0.y, c1.y)), -HONDO, 8.))
    azotea(M, nave, al - .05)
    cornisa(M, linea(nave, (1, 2, 3, 0)), al, 'rica', 'cantera')
    pretil(M, linea(nave, (1, 2, 3, 0)), al + .1, .8)
    # Portada en tres cuerpos
    fr = rect(-n, -d, n, -d + 1.2)
    cuerpo(M, fr, [7.0, 5.2], [[[P_(5.2, 2.9, 5.2, t='porton', arco='medio', jamba=.5, sale=.14, clave=True, d=.6)], [V(u=5.2, w=1.8, z=1.2, h=2.7, t='ventana', arco='medio', marco='cantera', jamba=.3, sale=.09, d=.4)]], 'nada', 'nada', 'nada'], rnd=r)
    m = Muro(fr[0], fr[1])
    for z0, z1, us in ((0, 6.6, (.9, 2.5, 7.9, 9.5)), (7.2, 11.8, (.9, 2.5, 7.9, 9.5))):
        for u in us:
            c = m.p(u, .32, z0)
            M.caja(m.p, (u, .3, z0 + .5), (.86, .66, 1.), 'cantera', .04, ('atras', 'abajo'))
            columna(M, (c.x, c.y, z0 + 1.), z1 - z0 - 1., .25)
    cornisa(M, [fr[0], fr[1]], 7.0, 'rica', 'cantera', denticulos=True)
    M.caja(m.p, (5.2, .3, 6.72), (9.9, .62, .28), 'cantera', .04, ('atras',))
    M.caja(m.p, (5.2, .3, 11.95), (9.9, .62, .28), 'cantera', .04, ('atras',))
    cornisa(M, [fr[0], fr[1]], 12.2, 'rica', 'cantera', denticulos=True)
    forma(M, m, 12.3, campana(10.4, 4.2, 1.), 'muro', 1.0, 'cantera')
    for u in (2.6, 7.8):
        for z in (2.6, 8.6):
            pass
    for u in (1.7, 8.7):
        for z in (2.4, 8.7):
            v = V(u=u, w=.72, z=z, h=1.8, arco='medio', t='negro', d=.02)
            M.cara([m.p(a, .01, zz) for a, zz in contorno(v)], 'cantera', m.n3, ao=[.45] * len(contorno(v)))
            barre_vano(M, m, contorno(v), [(0, .01), (0, .07), (.1, .07), (.1, 0)], ['cantera'] * 3)
            c = m.p(u, .16, z)
            M.torno(c, [(.2, 0), (.2, .12), (.13, .2), (.17, .7), (.2, 1.05), (.08, 1.2), (.12, 1.32), (.1, 1.46), (0, 1.52)], 8, 'cantera')
    cruz(M, m.p(5.2, -.5, 16.6), 1.6)
    # Torres
    for sg in (-1, 1):
        x0, x1 = (-n - T + .2, -n + .2) if sg < 0 else (n - .2, n + T - .2)
        t = rect(x0, -d - .25, x1, -d + T - .25)
        a1 = cuerpo(M, t, [12.2], [[[V(u=T / 2, w=.95, z=3.2, h=1.8, t='ventana', arco='medio', marco='cantera', reja=True), V(u=T / 2, w=.95, z=8.4, h=1.5, t='ventana', arco='medio', marco='cantera')]]] + [[[V(u=T / 2, w=.9, z=8.4, h=1.5, t='ventana', arco='medio', marco='cantera')]] for _ in range(3)], rnd=r)
        mt = Muro(t[0], t[1])
        cadena(M, mt, .05, .8, 11.6, 1)
        cadena(M, mt, T - .05, .8, 11.6, -1)
        cornisa(M, t, 6.6, 'imposta', 'cantera', cerrado=True)
        cornisa(M, t, a1, 'rica', 'cantera', cerrado=True)
        z = a1 + .1
        lado_ = T - .7
        for h, s, k in ((4.6, lado_, 1.), (3.4, lado_ - 1.1, .75)):
            if sg > 0 and k < 1:
                break  # la torre del oriente se quedó sin su segundo cuerpo
            cx, cy = (x0 + x1) / 2, -d + T / 2 - .25
            b = rect(cx - s / 2, cy - s / 2, cx + s / 2, cy + s / 2)
            w = 1.7 * k
            vs = lambda: [[V(u=s / 2, w=w, z=.7, h=h - 1.6, t='negro', arco='medio', marco='cantera', jamba=.2 * k, d=.45)]]
            a2 = cuerpo(M, b, [h], [vs() for _ in range(4)], z, 'muro', 0, None, base=False, rnd=r)
            for i in range(4):
                mb = Muro(b[i], b[(i + 1) % 4])
                for u in (.32, s - .32):
                    pilastra(M, mb, u, z, a2 - .3, .42, .12, 'cantera')
                M.torno(mb.p(s / 2, -.12, z + h * .42), [(.42 * k, 0), (.34 * k, .16 * k), (.26 * k, .56 * k), (.12 * k, .74 * k), (0, .76 * k)], 12, 'bronce')
            cornisa(M, b, a2, 'rica' if k == 1. else 'sencilla', 'cantera', cerrado=True)
            for q in b:
                pinaculo(M, (cx + (q[0] - cx) * .93, cy + (q[1] - cy) * .93, a2 + .05), .95 * k)
            z = a2 + .1
            s1 = s
        rr = s1 / 2 - .35
        M.torno((cx, cy, z - .05), [(rr, 0), (rr, .35)] + [(rr * math.cos(q), .35 + rr * 1.15 * math.sin(q)) for q in [math.pi / 2 * k / 7 for k in range(1, 8)]], 16, 'talavera')
        M.torno((cx, cy, z + .3 + rr * 1.1), [(.3, 0), (.3, .7), (.4, .75), (.2, 1.1), (0, 1.25)], 10, 'cantera')
        cruz(M, (cx, cy, z + 1.5 + rr * 1.1), 1.3)
    # Cúpula
    c = (0, 9.5)
    q = [(c[0] + 4.4 * math.cos(TAU * (k + .5) / 8), c[1] + 4.4 * math.sin(TAU * (k + .5) / 8)) for k in range(8)]
    a3 = cuerpo(M, q, [3.2], [[[V(u=1.68, w=1.1, z=.8, h=1.7, t='ventana', arco='medio', marco='cantera')]] for _ in range(8)], al + .1, 'muro', 0, None, base=False, rnd=r)
    cornisa(M, q, a3, 'rica', 'cantera', cerrado=True)
    M.torno((c[0], c[1], a3 + .1), [(4.0 * math.cos(t), 4.1 * math.sin(t)) for t in [math.pi / 2 * k / 9 for k in range(10)]], 24, 'talavera')
    M.torno((c[0], c[1], a3 + 3.95), [(.95, 0), (.95, .3), (.7, .4), (.7, 1.9), (.95, 2.05), (.8, 2.2), (.4, 2.8), (0, 3.0)], 12, 'cantera')
    cruz(M, (c[0], c[1], a3 + 6.9), 1.4)
    # Gradas del atrio
    for k in range(3):
        f = m.p
        M.caja(f, (5.2, .75 + (2 - k) * .36, -.1 + k * .14), (7.4 + (2 - k) * .72, 1.5 + 0 * k, .16), 'cantera', .025, ('atras', 'abajo'))


# =====================================================================================
#  Utilería
# =====================================================================================
def caja_en(M, x=0., y=0.):
    return lambda u, o, z: Vector((x + u, y - o, z))


@modelo(.6, .6, 'prop')
def farola(M, r):
    """Farola de fundición con linterna de cuatro vidrios."""
    f = caja_en(M)
    M.torno((0, 0, 0), [(.2, 0), (.2, .1), (.15, .16), (.15, .5), (.11, .58), (.085, .66), (.06, .74), (.048, 1.5), (.062, 1.54), (.045, 1.6), (.036, 2.75), (.06, 2.82), (.03, 2.88)], 10, 'hierro')
    M.caja(f, (0, 0, 2.62), (.62, .03, .03), 'hierro', 0)
    M.torno((0, 0, 2.88), [(.05, 0), (.1, .06), (.165, .5)], 4, 'luz')
    for k in range(4):
        t = TAU * k / 4
        M.barra((.1 * math.cos(t), .1 * math.sin(t), 2.94), (.172 * math.cos(t), .172 * math.sin(t), 3.38), .012)
    M.torno((0, 0, 3.38), [(.21, 0), (.2, .03), (.1, .15), (.06, .17), (.06, .22), (.02, .3), (0, .34)], 4, 'hierro')
    M.solidos.append((rect(-.12, -.12, .12, .12), 0, 2.6))


@modelo(1.9, .7, 'prop')
def banca(M, r):
    """Banca de cantera con respaldo de hierro."""
    f = caja_en(M)
    for u in (-.7, .7):
        M.caja(f, (u, 0, .2), (.22, .46, .4), 'cantera', .03)
    M.caja(f, (0, 0, .44), (1.8, .52, .1), 'cantera', .03)
    for k in range(13):
        u = -.84 + .14 * k
        M.barra((u, .2, .49), (u, .27, .92), .009)
    M.barra((-.86, .27, .93), (.86, .27, .93), .016)
    M.barra((-.86, .22, .6), (.86, .22, .6), .011)
    M.solidos.append((rect(-.9, -.26, .9, .26), 0, .5))


@modelo(2.6, 2.2, 'prop')
def puesto(M, r):
    """Puesto de mercado: madera vieja, toldo de lona cruda y canastos."""
    f = caja_en(M)
    for u in (-1.2, 1.2):
        for o, h in ((.9, 2.15), (-.9, 2.5)):
            M.caja(f, (u, o, h / 2), (.08, .08, h), 'madera_vieja', .01)
    n = 1 if M.det else 4
    for i in range(n):
        g = lambda t: (1.2 - 2.4 * t, 2.12 + .42 * t - .1 * math.sin(math.pi * t))
        (a, za), (b, zb) = g(i / n), g((i + 1) / n)
        P = [(-1.42, -a, za), (1.42, -a, za), (1.42, -b, zb), (-1.42, -b, zb)]
        M.cara(P, 'lona', (0, -.2, 1))
        M.cara(P, 'lona', (0, .2, -1), ao=[.5] * 4)
    M.cara([(-1.42, -1.2, 2.12), (1.42, -1.2, 2.12), (1.42, -1.21, 1.9), (-1.42, -1.21, 1.9)], 'lona', (0, -1, 0))
    M.caja(f, (0, .35, .82), (2.4, .95, .06), 'madera_vieja', .01)
    M.caja(f, (0, .78, .45), (2.4, .04, .68), 'madera_vieja', 0)
    if not M.det:
        for k in range(4):
            x = -.9 + .6 * k
            M.torno((x, -.35, .85), [(.17, 0), (.25, .18), (.27, .19), (.23, .13), (0, .15)], 9, 'barro' if k % 2 else 'madera_vieja')
            for j in range(6):
                t = TAU * j / 6 + k
                M.torno((x + .12 * math.cos(t), -.35 + .12 * math.sin(t), .95), [(.0, 0), (.065, .05), (.05, .11), (0, .13)], 6, ('fruta', 'hoja', 'barro', 'fruta')[k])
        M.torno((-1.55, .1, 0), [(.22, 0), (.3, .3), (.31, .32), (.26, .25), (0, .27)], 10, 'madera_vieja')
    M.solidos.append((rect(-1.25, -.85, 1.25, .2), 0, 1.0))


@modelo(6, 6, 'prop')
def fuente(M, r):
    """Fuente de cantera de ocho lados con dos platos."""
    oct_ = [(2.9 * math.cos(TAU * (k + .5) / 8), 2.9 * math.sin(TAU * (k + .5) / 8)) for k in range(8)]
    moldura(M, oct_, 0, [(.12, -.4), (.12, .1), (0, .16), (0, .55), (.1, .62), (.1, .74), (-.32, .74), (-.32, .3)], 'cantera', True)
    M.tapa([(x * .9, y * .9) for x, y in oct_], .52, 'agua')
    M.torno((0, 0, .3), [(.5, 0), (.5, .3), (.3, .42), (.22, .8), (.3, 1.1), (1.15, 1.32), (1.2, 1.42), (1.1, 1.42), (1.0, 1.36), (.0, 1.34)], 16, 'cantera')
    M.torno((0, 0, 1.64), [(.98, .0), (0, .0)], 16, 'agua')
    M.torno((0, 0, 1.6), [(.2, 0), (.13, .2), (.13, .55), (.6, .72), (.62, .8), (.5, .8), (.1, .74), (.12, .95), (.2, 1.1), (.05, 1.3), (0, 1.32)], 14, 'cantera')
    M.solidos.append((oct_, -.4, .74))
    M.solidos.append((rect(-.5, -.5, .5, .5), 0, 2.6))


@modelo(11, 11, 'prop')
def kiosco(M, r):
    """Kiosco de ocho lados: base de cantera, columnas de fundición y techo de lámina con linternilla."""
    P = lambda R, z=None: [(R * math.cos(TAU * (k + .5) / 8), R * math.sin(TAU * (k + .5) / 8)) for k in range(8)]
    b = P(4.6)
    moldura(M, b, 0, [(.14, -.8), (.14, .18), (.03, .24), (.03, .95), (.12, 1.0), (.12, 1.12), (0, 1.14)], 'cantera', True)
    M.tapa(b, 1.13, 'azotea')
    for i in range(8):
        mu = Muro(b[i], b[(i + 1) % 8])
        M.caja(mu.p, (mu.l / 2, .02, .6), (mu.l * .62, .08, .5), 'sillar', .02, ('atras',))
        c = P(4.3)[i]
        M.torno((*c, 1.13), [(.16, 0), (.16, .12), (.09, .2), (.06, .3), (.05, 1.5), (.075, 1.54), (.05, 1.6), (.05, 2.7), (.11, 2.86), (.11, 2.92)], 8, 'hierro')
        q0, q1 = P(4.3)[i], P(4.3)[(i + 1) % 8]
        m2 = Muro(q0, q1)
        if i != 5:
            barandal(M, [q0, q1], 1.13, .92, aros=True)
        M.caja(m2.p, (m2.l / 2, 0, 4.02), (m2.l, .07, .16), 'hierro', 0)
        if not M.det:
            C = [(.1 + (m2.l - .2) * t, 3.92 - .55 * (abs(2 * t - 1)) ** 2.4) for t in [k / 10 for k in range(11)]]
            for p, q in zip(C, C[1:]):
                M.barra(m2.p(p[0], 0, p[1]), m2.p(q[0], 0, q[1]), .014)
            for k in range(1, 10):
                M.barra(m2.p(C[k][0], 0, C[k][1]), m2.p(C[k][0], 0, 3.95), .008, n=3)
    a, c, d = P(5.1), P(2.6), P(1.1)
    for i in range(8):
        j = (i + 1) % 8
        for (A, za), (B, zb) in (((a, 3.98), (c, 5.1)), ((c, 5.1), (d, 5.75))):
            M.cara([(*A[i], za), (*A[j], za), (*B[j], zb), (*B[i], zb)], 'lamina', (A[i][0] + A[j][0], A[i][1] + A[j][1], 6))
            M.cara([(*A[i], za - .05), (*A[j], za - .05), (*B[j], zb - .05), (*B[i], zb - .05)], 'madera_vieja', (0, 0, -1), ao=[.5, .5, .3, .3])
        M.barra((*a[i], 4.0), (*c[i], 5.13), .035)
        M.barra((*c[i], 5.13), (*d[i], 5.78), .035)
        mu = Muro(a[i], a[j])
        for k in range(1 if M.det else 9):
            w = mu.l / (1 if M.det else 9)
            M.cara([mu.p(w * k, 0, 3.98), mu.p(w * (k + 1), 0, 3.98), mu.p(w * (k + .5), 0, 3.74)], 'hierro', mu.n3)
    M.torno((0, 0, 5.7), [(1.0, 0), (.85, .1), (.85, .7), (1.1, .78), (.6, 1.2), (.15, 1.45), (.12, 1.7), (.02, 2.2), (0, 2.25)], 8, 'lamina')
    m = Muro(b[5], b[6])
    for k in range(6):
        M.caja(m.p, (m.l / 2, .15 + .3 * (5 - k) , .19 * k + .0), (2.2, .34, .22), 'cantera', .02, ('atras',))
    M.solidos.append((b, -.8, 1.13))
    f0, f1 = m.p(m.l / 2 - 1.1, 0, 0), m.p(m.l / 2 + 1.1, 0, 0)
    M.rampas = [[tuple(m.p(m.l / 2 - 1.1, 0, 1.13)), tuple(m.p(m.l / 2 + 1.1, 0, 1.13)), tuple(m.p(m.l / 2 + 1.1, 1.95, -.05)), tuple(m.p(m.l / 2 - 1.1, 1.95, -.05))]]
    for q in P(4.3):
        M.solidos.append((rect(q[0] - .1, q[1] - .1, q[0] + .1, q[1] + .1), 1.13, 4.))


@modelo(30, 30, 'manzana')
def mercado(M, r):
    """Mercado municipal de una manzana: arcos en los cuatro lados y nave central con linternilla."""
    w = 15.
    h, g = 5.4, 3.4
    p = rect(-w, -w, w, w)
    d = rect(-w + g, -w + g, w - g, w - g)
    us = centros(.3, 22.9, 6)
    lad = lambda: [[P_(u, 2.1, 3.7, t='porton' if k in (2, 3) else 'puerta_vidrio', arco='rebajado') for k, u in enumerate(us)]]
    al = cuerpo(M, d, [7.4], [lad() for _ in range(4)], mat='muro', rnd=r)
    arcada(M, p, (0, 1, 2, 3), h, g, 'cantera', (9, 9, 9, 9), 2.35)
    piso_portal(M, p)
    M.solidos.append((p, -HONDO, .015))
    cornisa(M, p, h, 'sencilla', 'cantera', cerrado=True)
    pretil(M, p, h, .45, 'cantera', cerrado=True)
    for i in range(4):
        a, b = Vector(p[i]), Vector(p[(i + 1) % 4])
        c, e = Vector(d[i]), Vector(d[(i + 1) % 4])
        n = Muro(p[i], p[(i + 1) % 4]).n3
        M.cara([(*a, h + .1), (*b, h + .1), (*e, h + 1.1), (*c, h + 1.1)], 'teja', n * .3 + Vector((0, 0, 1)))
        M.cara([(*a, h - .1), (*b, h - .1), (*e, h - .1), (*c, h - .1)], 'madera_vieja', (0, 0, -1), ao=[.35] * 4)
        mu = Muro(p[i], p[(i + 1) % 4])
        forma(M, mu, h + .02, [(0, .45), (10.5, .45)] + [(10.5 + a_, b_) for a_, b_ in campana(9, 3.0, .45)] + [(19.5, .45), (30, .45)], 'muro', .4, 'cantera')
        for u in (10.4, 19.6):
            pinaculo(M, mu.p(u, -.2, h + .5), 1.0)
        for u in (.3,):
            pinaculo(M, mu.p(u, -.3, h + .5), 1.1)
    cornisa(M, d, al, 'sencilla', cerrado=True)
    cuatro_aguas(M, d[0][0], d[1][0], d[0][1], d[2][1], al, 3.6, .4)
    q = rect(-3.4, -3.4, 3.4, 3.4)
    a2 = cuerpo(M, q, [2.0], [[[V(u=u, w=1.5, z=.5, h=1.1, t='persiana', d=.1) for u in centros(.3, 6.5, 3)]] for _ in range(4)], al + 2.4, 'madera', 0, None, base=False, rnd=r)
    cuatro_aguas(M, -3.4, 3.4, -3.4, 3.4, a2, 1.6, .5)


@modelo(31, 28, 'manzana')
def palacio(M, r):
    """Palacio de Gobierno: dos pisos de cantera, portal al centro con galería arriba, torreta y cúpula."""
    x, y0, y1 = 15.5, -8., 14.
    h0, h1 = 5.8, 5.4
    p = rect(-x, y0, x, y1)
    us = centros(.6, 10.2, 3) + centros(20.8, 30.4, 3)
    al = cuerpo(M, p, [h0, h1], [
        [[W_(u, 1.5, 3.0, .9, arco='medio', marco='cantera', reja=True, jamba=.22) for u in us] + [P_(15.5, 2.5, 4.4, t='porton', arco='medio', jamba=.34, sale=.1, clave=True), P_(12.3, 1.6, 3.7, t='puerta_vidrio', arco='medio'), P_(18.7, 1.6, 3.7, t='puerta_vidrio', arco='medio')],
         [B_(u, 1.45, 3.3, marco='cantera', cejilla=True, balcon=True, fronton=True, jamba=.22) for u in us] + [B_(u, 1.6, 3.4, marco='cantera', arco='medio') for u in (12.3, 15.5, 18.7)]],
        [[W_(u, 1.3, 2.4, 1.2, marco='cantera', reja=True) for u in centros(.8, 21.2, 5)], [B_(u, 1.35, 3.0, marco='cantera', cejilla=True, balcon=True) for u in centros(.8, 21.2, 5)]],
        [[P_(6), P_(25)], [W_(u, marco='cantera') for u in centros(1, 30, 7)]],
        [[W_(u, 1.3, 2.4, 1.2, marco='cantera', reja=True) for u in centros(.8, 21.2, 5)], [B_(u, 1.35, 3.0, marco='cantera', cejilla=True, balcon=True) for u in centros(.8, 21.2, 5)]]], mat='sillar', rnd=r)
    for i in range(4):
        mu = Muro(p[i], p[(i + 1) % 4])
        for a, b in ((0, h0 - .15), (h0 + .1, al - .75)):
            for u in ([.35] + [(q + s) / 2 for q, s in zip(us, us[1:])][:2] + [10.35, 20.65] + [(q + s) / 2 for q, s in zip(us[3:], us[4:])] + [30.65] if i == 0 else [mu.l * k / 5 + (.35 if k == 0 else -.35 if k == 5 else 0) for k in range(6)]):
                pilastra(M, mu, u, a, b, .55, .13, 'cantera')
    cornisa(M, p, h0, 'sencilla', 'cantera', cerrado=True)
    azotea(M, p, al - .05)
    cornisa(M, p, al, 'rica', 'cantera', cerrado=True, denticulos=True)
    balaustrada(M, [p[3], p[0], p[1], p[2]], al + .1, .9)
    pretil(M, [p[2], p[3]], al, .8, 'sillar')
    # Portal y galería al centro
    q = rect(-5.1, y0 - 3.6, 5.1, y0)
    arcada(M, q, (0, 1, 3), h0, 3.6, 'cantera', (3, 1, 1), 2.55)
    piso_portal(M, q)
    M.solidos.append((q, -HONDO, .015))
    M.tapa(q, h0 - .1, 'madera_vieja', False, ao=[.35] * 4)
    M.tapa(q, h0 + .1, 'azotea')
    M.solidos.append((q, h0 - .1, h0 + .1))
    cornisa(M, [q[3], q[0], q[1], q[2]], h0 + .02, 'sencilla', 'cantera')
    balaustrada(M, [q[3], q[0], q[1], q[2]], h0 + .12, .9, cada=3.4)
    for u in (-4.75, -1.7, 1.7, 4.75):
        columna(M, (u, y0 - 3.3, h0 + .1), h1 - .1, .27)
    f = lambda u, o, z: Vector((u, y0 - o, z))
    M.caja(f, (0, 1.8, al + .3), (10.6, 3.9, .7), 'cantera', .05)
    m = Muro((-5.1, y0 - 3.6), (5.1, y0 - 3.6))
    cornisa(M, [(-5.3, y0), (-5.3, y0 - 3.75), (5.3, y0 - 3.75), (5.3, y0)], al + .75, 'sencilla', 'cantera')
    forma(M, Muro((-5.2, y0 - 3.6), (5.2, y0 - 3.6)), al + .75, [(0, .1), (5.2, 2.4), (10.4, .1)], 'sillar', .5, 'cantera')
    for s, z in ((9.4, .16), (8.4, .32)):
        pass
    for k in range(3):
        M.caja(f, (0, 3.9 + .36 * (2 - k), -.1 + .05 * k), (11 + .7 * (2 - k), .7, .2), 'cantera', .02, ('atras', 'abajo'))
    # Tambor y cúpula
    c = (0, 2.5)
    o8 = [(c[0] + 4.6 * math.cos(TAU * (k + .5) / 8), c[1] + 4.6 * math.sin(TAU * (k + .5) / 8)) for k in range(8)]
    a3 = cuerpo(M, o8, [4.2], [[[V(u=1.76, w=1.3, z=1.1, h=2.3, t='ventana', arco='medio', marco='cantera', cejilla=False)]] for _ in range(8)], al, 'sillar', 0, None, base=False, rnd=r)
    for i in range(8):
        mu = Muro(o8[i], o8[(i + 1) % 8])
        pilastra(M, mu, .22, al + .1, a3 - .3, .36, .12, 'cantera')
    cornisa(M, o8, a3, 'rica', 'cantera', cerrado=True, denticulos=True)
    M.torno((c[0], c[1], a3 + .1), [(4.2 * math.cos(t), 4.6 * math.sin(t)) for t in [math.pi / 2 * k / 10 for k in range(11)]], 28, 'talavera')
    M.torno((c[0], c[1], a3 + 4.5), [(1.05, 0), (1.05, .3), (.8, .4), (.8, 2.0), (1.05, 2.2), (.85, 2.4), (.4, 3.0), (0, 3.2)], 14, 'cantera')
    M.barra((c[0], c[1], a3 + 7.6), (c[0], c[1], a3 + 12.5), .06, 'hierro', 6)
    for u in (-x + .2, x - .2):
        for v in (y0 + .2,):
            pinaculo(M, (u, v, al + 1.0), 1.3)


@modelo(31, 28, 'manzana')
def hospital(M, r):
    """Hospital de tres pisos con portal para las ambulancias. La azotea queda libre para el helicóptero."""
    x, y0, y1 = 15.5, -5., 14.
    hs = [5.2, 4.4, 4.2]
    p = rect(-x, y0, x, y1)
    us = centros(.6, 30.4, 9)
    al = cuerpo(M, p, hs, [
        [[P_(u, 2.0, 3.8, t='puerta_vidrio', arco='medio', clave=True) if 2 < k < 6 else W_(u, 1.5, 2.7, 1.0, arco='rebajado', marco='cantera', reja=True) for k, u in enumerate(us)],
         [B_(u, 1.35, 2.9, cejilla=True, balcon=(k % 2 == 0)) for k, u in enumerate(us)], [B_(u, 1.35, 2.7, t='persiana', balcon=True, vuelo=.15) for u in us]],
        [[W_(u, reja=True) for u in centros(1, 18, 5)], [W_(u, h=2.0) for u in centros(1, 18, 5)], [W_(u, h=2.0) for u in centros(1, 18, 5)]],
        [[P_(6), P_(25)], [W_(u) for u in centros(1, 30, 8)], [W_(u) for u in centros(1, 30, 8)]],
        [[W_(u, reja=True) for u in centros(1, 18, 5)], [W_(u, h=2.0) for u in centros(1, 18, 5)], [W_(u, h=2.0) for u in centros(1, 18, 5)]]], rnd=r)
    m = Muro(p[0], p[1])
    for u in [.35] + [(a + b) / 2 for a, b in zip(us, us[1:])] + [30.65]:
        pilastra(M, m, u, 0, al - .7, .4, .1, 'cantera')
    for z in (hs[0], hs[0] + hs[1]):
        cornisa(M, p, z - .02, 'imposta', 'cantera', cerrado=True)
    azotea(M, p, al - .05)
    cornisa(M, p, al, 'rica', 'cantera', cerrado=True)
    pretil(M, p, al, .5, cerrado=True)
    forma(M, m, al + .02, [(0, .5), (11, .5)] + [(11 + a, b) for a, b in campana(9, 2.4, .5)] + [(20, .5), (31, .5)], coronamiento='cantera')
    q = rect(-10, y0 - 8.4, 10, y0)
    arcada(M, q, (0, 1, 3), 4.6, 4., 'cantera', (5, 2, 2), 3.1)
    piso_portal(M, q, .03)
    M.solidos.append((q, -HONDO, .03))
    M.tapa(q, 4.5, 'madera_vieja', False, ao=[.35] * 4)
    M.tapa(q, 4.62, 'azotea')
    M.solidos.append((q, 4.4, 4.62))
    cornisa(M, [q[3], q[0], q[1], q[2]], 4.6, 'sencilla', 'cantera')
    balaustrada(M, [q[3], q[0], q[1], q[2]], 4.7, .85, cada=4.)


# =====================================================================================
#  Exportar
# =====================================================================================
def objeto(nombre, M):
    pts, caras, mats, idx, uvs, uv2 = [], [], [], [], [], []
    nor = []
    for P, mat, uv, u2, N in M.caras:
        if mat not in mats:
            mats.append(mat)
        k = len(pts)
        pts += [tuple(p) for p in P]
        caras.append(tuple(range(k, k + len(P))))
        idx.append(mats.index(mat))
        uvs += uv
        uv2 += u2
        n = Vector((0, 0, 0))
        for i, a in enumerate(P):
            n += a.cross(P[(i + 1) % len(P)])
        n.normalize()
        nor += [tuple(v.normalized()) if v.length > 1e-6 else tuple(n) for v in N] if N else [tuple(n)] * len(P)
    me = bpy.data.meshes.new(nombre)
    me.from_pydata(pts, [], caras)
    for m in mats:
        me.materials.append(bpy.data.materials.get(m) or bpy.data.materials.new(m))
    me.polygons.foreach_set('material_index', idx)
    a, b = me.uv_layers.new(name='metros'), me.uv_layers.new(name='desgaste')
    a.data.foreach_set('uv', [c for q in uvs for c in q])
    b.data.foreach_set('uv', [c for q in uv2 for c in q])
    me.normals_split_custom_set(nor)
    o = bpy.data.objects.new(nombre, me)
    bpy.context.scene.collection.objects.link(o)
    return o, sum(len(c) - 2 for c in caras)


def solido(nombre, M):
    S = Malla(1)
    for poly, z0, z1 in M.solidos:
        k = len(poly)
        for i in range(k):
            mu = Muro(poly[i], poly[(i + 1) % k])
            S.cara([mu.p(0, 0, z0), mu.p(mu.l, 0, z0), mu.p(mu.l, 0, z1), mu.p(0, 0, z1)], 'solido', mu.n3)
        S.tapa(poly, z1, 'solido')
        if z0 > .1:
            S.tapa(poly, z0, 'solido', False)
    for P in getattr(M, 'rampas', []):
        S.cara(P, 'solido', (0, 0, 1))
    return objeto(nombre, S)


def _dentro(poly, x, y):
    signo = 0
    for i in range(len(poly)):
        (ax, ay), (bx, by) = poly[i][:2], poly[(i + 1) % len(poly)][:2]
        c = (bx - ax) * (y - ay) - (by - ay) * (x - ax)
        if abs(c) > 1e-4:
            if signo and (c > 0) != (signo > 0):
                return False
            signo = c
    return True


def oclusores(solidos, tope=4, margen=.28):
    """Las cajas más grandes que caben en los volúmenes, para tapar lo que queda atrás.
    Un volumen con esquinas cortadas o curvo da la mayor caja que le cabe adentro; una planta
    cóncava no entra, porque la prueba de adentro solo vale para polígonos convexos."""
    cajas = []
    for poly, z0, z1 in solidos:
        z0 = max(z0, 0)
        if z1 - z0 < 2.4 or len(poly) < 4:
            continue
        xs, ys = [p[0] for p in poly], [p[1] for p in poly]
        cx, cy, hx, hy = (min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2, (max(xs) - min(xs)) / 2, (max(ys) - min(ys)) / 2
        if not all(_dentro(poly, (p[0] + cx) / 2, (p[1] + cy) / 2) for p in poly):
            continue
        mejor = None
        for i in range(11):
            for j in range(11):
                a, b = hx * (1 - i * .05), hy * (1 - j * .05)
                if (mejor is None or a * b > mejor[0]) and all(_dentro(poly, cx + sx * a * .999, cy + sy * b * .999) for sx in (-1, 1) for sy in (-1, 1)):
                    mejor = (a * b, a, b)
        if mejor and min(mejor[1:]) > 1.3:
            cajas.append([cx - mejor[1] + margen, cy - mejor[2] + margen, z0, cx + mejor[1] - margen, cy + mejor[2] - margen, z1 - .1])

    # Pisos apilados con la misma planta forman una sola torre
    cajas.sort(key=lambda q: q[2])
    juntas = []
    for q in cajas:
        for e in juntas:
            comun = [max(e[0], q[0]), max(e[1], q[1]), min(e[3], q[3]), min(e[4], q[4])]
            a = max(0, comun[2] - comun[0]) * max(0, comun[3] - comun[1])
            if -.2 <= q[2] - e[5] < .7 and a > .9 * max((e[3] - e[0]) * (e[4] - e[1]), (q[3] - q[0]) * (q[4] - q[1])):
                e[:] = [comun[0], comun[1], e[2], comun[2], comun[3], q[5]]
                break
        else:
            juntas.append(list(q))
    cajas = juntas

    def volumen(q):
        return max(0, q[3] - q[0]) * max(0, q[4] - q[1]) * max(0, q[5] - q[2])

    def comun(p, q):
        return volumen([max(p[0], q[0]), max(p[1], q[1]), max(p[2], q[2]), min(p[3], q[3]), min(p[4], q[4]), min(p[5], q[5])])
    elegidas = []
    while cajas and len(elegidas) < tope:
        # Cuenta lo que cada caja tapa de más sobre las que ya están
        peso = [volumen(q) - sum(comun(q, e) for e in elegidas) for q in cajas]
        k = max(range(len(cajas)), key=peso.__getitem__)
        if peso[k] < 40:
            break
        elegidas.append(cajas.pop(k))
    return [[round(q, 2) for q in e] for e in elegidas]


def oclusor(M):
    return oclusores(M.solidos)


def main():
    args = sys.argv[sys.argv.index('--') + 1:]
    destino = os.path.abspath(args[0])
    os.makedirs(destino, exist_ok=True)
    pedidos = args[1:] or list(MODELOS)
    ficha = os.path.join(destino, 'catalogo.json')
    datos = json.load(open(ficha, encoding='utf-8')) if os.path.exists(ficha) else {}
    for nombre in pedidos:
        f, w, d, usos = MODELOS[nombre]
        bpy.ops.wm.read_factory_settings(use_empty=True)
        cuenta = []
        for det, sufijo in ((0, ''), (1, '_lejos'), (2, '_fondo')):
            M = Malla(det)
            f(M, random.Random(nombre))
            o, n = objeto(nombre + sufijo, M)
            cuenta.append(n)
            if det == 0:
                puertas, tapa = M.puertas, oclusor(M)
                alto = max(p.z for c in M.caras for p in c[0])
                solido(nombre + '_solido', M)
        bpy.ops.export_scene.gltf(filepath=os.path.join(destino, nombre + '.glb'), export_format='GLB', export_yup=True, export_apply=False,
                                  export_materials='EXPORT', export_normals=True, export_tangents=False, export_texcoords=True, export_animations=False)
        datos[nombre] = {'ancho': w, 'fondo': d, 'alto': round(alto, 2), 'usos': list(usos), 'puertas': puertas, 'oclusor': tapa}
        print(f'MODELO {nombre}: {cuenta[0]} de cerca, {cuenta[1]} de lejos, {cuenta[2]} al fondo, {alto:.1f} m')
    json.dump(datos, open(ficha, 'w', encoding='utf-8'), indent=1, ensure_ascii=False, sort_keys=True)


if __name__ == '__main__':
    main()
