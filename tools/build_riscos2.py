"""Los Riscos y la Carretera Panorámica: casa club, tenis, caseta, gasolinera, restaurante y autocinema.

Uso: blender --background --factory-startup --python tools/build_riscos2.py -- <carpeta> [modelo ...]

Mismo formato que tools/build_canada.py: la carpeta debe traer el catalogo.json de assets/city/urbanas.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
import build_urbanas as bu  # noqa: E402
import build_playa as pl  # noqa: E402
from build_canada import *  # noqa: E402,F403
from build_playa import alberca, camastro, sombrilla  # noqa: E402
from colonial_piezas import *  # noqa: E402,F403
from build_modernas import MARCO, rect  # noqa: E402

bu.MODELOS.clear()
modelo = bu.modelo


def corrida(M, mu, u0, u1, z0, z1, paso=2.):
    """Cristal de piso a techo con sus perfiles."""
    M.caja(mu.p, ((u0 + u1) / 2, .02, (z0 + z1) / 2), (u1 - u0, .05, z1 - z0), 'corrida', 0, ('atras',))
    if M.det < 2:
        n = max(1, round((u1 - u0) / (paso if not M.det else paso * 2)))
        for k in range(n + 1):
            M.caja(mu.p, (u0 + (u1 - u0) * k / n, .06, (z0 + z1) / 2), (.09, .12, z1 - z0), 'metal', 0, ('atras', 'arriba', 'abajo'))
        for z in (z0, z1):
            M.caja(mu.p, ((u0 + u1) / 2, .06, z), (u1 - u0, .12, .1), 'metal', 0, ('atras',))


def losa(M, P, z, g=.35, canto='blanco', bajo='duela'):
    """Techo plano volado, con plafón de madera."""
    n = len(P)
    for i in range(n):
        mu = Muro(P[i], P[(i + 1) % n])
        M.cara([mu.p(0, 0, z), mu.p(mu.l, 0, z), mu.p(mu.l, 0, z + g), mu.p(0, 0, z + g)], canto, mu.n3)
    M.tapa(P, z + g, 'azotea')
    M.tapa(P, z, bajo, False, ao=[.7] * n)
    M.solidos.append((P, z, z + g))


def cuerpo_v(M, x0, y0, x1, y1, z0, z1, mat, cristal=(), sol=True):
    """Volumen liso con lados de cristal (0 frente, 1 derecha, 2 atrás, 3 izquierda)."""
    P = rect(x0, y0, x1, y1)
    if z0 < .1:
        base(M, P, 'concreto')
    for i in range(4):
        mu = Muro(P[i], P[(i + 1) % 4])
        M.cara([mu.p(0, 0, z0), mu.p(mu.l, 0, z0), mu.p(mu.l, 0, z1), mu.p(0, 0, z1)], mat, mu.n3, man=[0, 0, .5, .5])
        if i in cristal:
            corrida(M, mu, .5, mu.l - .5, z0 + .15, z1 - .35)
    M.tapa(P, z1, 'azotea')
    if sol:
        M.solidos.append((P, z0, z1))
    return P


@modelo(40, 24, 'unico')
def casa_club(M, r):
    """Casa club del golf: salón de cristal bajo un techo de alas, terraza al campo y torre de piedra."""
    cuerpo_v(M, -12, -4, 14, 9, 0, 4.2, 'mamposteria', (0, 1, 2))
    cuerpo_v(M, -20, 0, -12, 9, 0, 3.4, 'blanco', (0,))
    # Techo mariposa: dos alas que suben hacia los lados
    for s, a, b in ((1, 1., 18.), (-1, 1., -16.)):
        za, zb = 4.5, 7.4
        n = (-(zb - za) * s, 0, abs(b - a))
        q = [(a, -9, za), (b, -9, zb), (b, 11, zb), (a, 11, za)]
        M.cara([(x, y, z + .3) for x, y, z in q], 'cobre', n)
        M.cara(q, 'duela', tuple(-k for k in n), ao=[.75] * 4)
        for y, d in ((-9, -1), (11, 1)):
            M.cara([(a, y, za), (b, y, zb), (b, y, zb + .3), (a, y, za + .3)], 'blanco', (0, d, 0))
        M.cara([(b, -9, zb), (b, 11, zb), (b, 11, zb + .3), (b, -9, zb + .3)], 'blanco', (s, 0, 0))
        # Tímpano de cristal entre el muro y el ala
        c = 14 if s > 0 else -12
        zc = za + (zb - za) * abs(c - a) / abs(b - a)
        for y, d in ((-4, -1), (9, 1)):
            M.cara([(a, y, 4.2), (c, y, 4.2), (c, y, zc), (a, y, za)], 'corrida', (0, d, 0))
        M.cara([(c, -4, 4.2), (c, 9, 4.2), (c, 9, zc), (c, -4, zc)], 'corrida', (s, 0, 0))
        for y in (-8.4, 10.4):
            M.barra((c + s * 2.6, y, 0), (c + s * 2.6, y, za + (zb - za) * abs(c + s * 2.6 - a) / abs(b - a)), .12, 'metal', 6)
    # Torre de piedra
    volumen(M, 14, 2, 18.6, 8, 0, 3, 'mamposteria', alto=3., pret=.4)
    mt = Muro((14, 2), (18.6, 2))
    M.caja(mt.p, (2.3, .06, 7.4), (2., .1, 2.), 'blanco', 0, ('atras',))
    M.caja(mt.p, (2.3, .1, 7.4), (.24, .1, 1.5), 'verde', 0, ('atras',))
    # Terraza con sombrillas
    M.caja(MARCO, (1, -7.8, -.3), (28, 7.6, .7), 'piso', 0, ('abajo',))
    M.solidos.append((rect(-13, -11.6, 15, -4), -1.5, .05))
    for x in (-9.5, -4.5, .5, 5.5, 10.5):
        if M.det < 2:
            sombrilla(M, x, -9.6, .05, 'verde' if x in (-4.5, 5.5) else 'blanco', 1.3)
            M.torno((x, -9.6, .05), [(.08, 0), (.08, .7), (.55, .72), (.55, .78), (0, .79)], 8, 'blanco')
    m = Muro((-12, -4), (14, -4))
    entra(M, m, 13, 2.6)


@modelo(19, 37, 'unico')
def tenis(M, r):
    """Cancha de tenis de arcilla con malla alrededor."""
    M.caja(MARCO, (0, 0, -.6), (18.6, 36.6, 1.3), 'verde', 0, ('abajo',))
    M.caja(MARCO, (0, 0, .055), (10.97, 23.77, .03), 'barro', 0, ('abajo',))
    M.solidos.append((rect(-9.3, -18.3, 9.3, 18.3), -1.5, .05))
    z = .08
    for x in (-5.46, -4.11, 4.11, 5.46):
        M.caja(MARCO, (x, 0, z), (.07, 23.77, .02), 'blanco', 0, ('abajo',))
    for y in (-11.86, -6.4, 6.4, 11.86):
        M.caja(MARCO, (0, y, z), (10.97 if abs(y) > 7 else 8.23, .07, .02), 'blanco', 0, ('abajo',))
    M.caja(MARCO, (0, 0, z), (.07, 12.8, .02), 'blanco', 0, ('abajo',))
    M.caja(MARCO, (0, 0, .55), (12.4, .04, .95), 'metal' if M.det else 'negro')
    M.caja(MARCO, (0, 0, 1.03), (12.4, .06, .08), 'blanco')
    P = rect(-9.2, -18.2, 9.2, 18.2)
    for i in range(4):
        mu = Muro(P[i], P[(i + 1) % 4])
        n = round(mu.l / (3 if not M.det else 9))
        for k in range(n + 1):
            M.caja(mu.p, (mu.l * k / n, 0, 1.6), (.07, .07, 3.2), 'metal', 0, ('abajo',))
        for q in ((.1, 1.6, 3.15) if M.det else tuple(.1 + .435 * j for j in range(8))):
            M.caja(mu.p, (mu.l / 2, 0, q), (mu.l, .025, .03), 'metal')
        if i == 0:
            continue
        c0, c1 = mu.p(0, .06, 0), mu.p(mu.l, -.06, 0)
        M.solidos.append((rect(min(c0.x, c1.x), min(c0.y, c1.y), max(c0.x, c1.x), max(c0.y, c1.y)), 0, 3.2))
    for x in (-9, 9):
        for y in (-9, 9):
            M.barra((x, y, 0), (x, y, 7.4), .07, 'metal', 5)
            M.caja(MARCO, (x - math.copysign(.5, x), y, 7.4), (1.1, .5, .16), 'luz')


@modelo(7, 5, 'unico')
def caseta(M, r):
    """Caseta de vigilancia con techo volado."""
    cuerpo_v(M, -1.6, -1.4, 1.6, 1.4, 0, 2.9, 'blanco', (0, 1, 3))
    losa(M, rect(-3.4, -2.4, 3.4, 2.4), 2.9, .3)
    for x in (-3., 3.):
        M.caja(MARCO, (x, 0, 1.45), (.35, 2.2, 2.9), 'mamposteria', 0, ('abajo', 'arriba'))
        M.solidos.append((rect(x - .2, -1.1, x + .2, 1.1), 0, 2.9))


@modelo(28, 22, 'unico')
def gasolinera(M, r):
    """Gasolinera con marquesina sobre dos islas de bombas, tienda y tótem."""
    M.caja(MARCO, (0, 0, -.55), (28, 22, 1.2), 'concreto', 0, ('abajo',))
    M.solidos.append((rect(-14, -11, 14, 11), -1.5, .05))
    P = rect(-10, -10, 8, .4)
    z = 5.2
    for i in range(4):
        mu = Muro(P[i], P[(i + 1) % 4])
        M.cara([mu.p(0, 0, z), mu.p(mu.l, 0, z), mu.p(mu.l, 0, z + 1.1), mu.p(0, 0, z + 1.1)], 'blanco', mu.n3)
        M.caja(mu.p, (mu.l / 2, .04, z + .32), (mu.l, .08, .34), 'cobre', 0, ('atras',))
    M.tapa(P, z + 1.1, 'azotea')
    M.tapa(P, z, 'blanco', False)
    for x in (-6, 4):
        M.caja(MARCO, (x, -4.8, .15), (1.3, 6.4, .22), 'blanco', .03, ('abajo',))
        for y in (-7.2, -2.4):
            M.caja(MARCO, (x, y, 2.65), (.42, .42, 5.2), 'blanco', 0, ('abajo', 'arriba'))
        for y in (-5.8, -3.8):
            M.caja(MARCO, (x, y, 1.15), (.72, .95, 1.8), 'blanco', .05, ('abajo',))
            M.caja(MARCO, (x, y, 1.95), (.76, 1., .3), 'cobre', .02)
            for s in (-1, 1):
                M.caja(MARCO, (x + s * .37, y, 1.5), (.03, .6, .4), 'negro')
                if not M.det:
                    M.barra((x + s * .4, y + .4, 1.4), (x + s * .5, y + .42, .6), .025, 'negro', 4)
        M.solidos.append((rect(x - .65, -8., x + .65, -1.6), 0, 2.1))
        for y in (-7, -2.6):
            for d in (-2.4, 2.4):
                M.caja(MARCO, (x + d, y, z - .03), (1.2, .5, .06), 'luz')
    # Tienda
    q = cuerpo_v(M, -11, 4.4, 9, 10.6, 0, 3.9, 'blanco', (0,))
    mu = Muro(q[0], q[1])
    M.caja(mu.p, (10, .5, 3.65), (20.2, 1.1, .5), 'cobre', 0, ('atras',))
    entra(M, mu, 10, 2.)
    if M.det < 2:
        for k, mat in enumerate(('verde', 'cobre', 'alfombra')):
            M.caja(MARCO, (-9.6 + 1.2 * k, 4., .55), (1., .5, 1.), mat, .03, ('abajo',))
    # Tótem
    M.caja(MARCO, (12.4, -8.6, 3.6), (1.9, .5, 7.2), 'blanco', 0, ('abajo',))
    M.caja(MARCO, (12.4, -8.6, 6.2), (1.94, .56, 1.5), 'cobre')
    for k in range(3):
        M.caja(MARCO, (12.4, -8.6, 4.7 - .75 * k), (1.6, .56, .55), 'negro')
    M.solidos.append((rect(11.4, -8.9, 13.4, -8.3), 0, 7.2))


@modelo(30, 26, 'unico')
def restaurante(M, r):
    """Restaurante mirador de los sesenta: rotonda de cristal con techo de paraguas y terraza volada."""
    n = 24 if not M.det else 12
    M.torno((0, 0, -3.5), [(11.6, 0), (11.6, 3.55), (0, 3.56)], n, 'piso')
    R = 8.
    base(M, [(R * math.cos(TAU * k / 12), R * math.sin(TAU * k / 12)) for k in range(12)], 'mamposteria')
    M.torno((0, 0, .05), [(R, 0), (R, .7)], n, 'mamposteria')
    M.torno((0, 0, .75), [(R - .1, 0), (R - .1, 2.9)], n, 'corrida')
    if M.det < 2:
        for k in range(n):
            a = TAU * k / n
            M.barra((R * math.cos(a), R * math.sin(a), .75), (R * math.cos(a), R * math.sin(a), 3.65), .06, 'metal', 4)
    # Techo plegado: picos hacia afuera
    k2 = 12
    for k in range(k2 * 2):
        a, b = TAU * k / (k2 * 2), TAU * (k + 1) / (k2 * 2)
        ra, za = (11.2, 5.2) if k % 2 == 0 else (10.2, 3.7)
        rb, zb = (10.2, 3.7) if k % 2 == 0 else (11.2, 5.2)
        A, B = Vector((ra * math.cos(a), ra * math.sin(a), za)), Vector((rb * math.cos(b), rb * math.sin(b), zb))
        C = Vector((0, 0, 7.2))
        nn = (A - C).cross(B - C)
        nn = nn if nn.z > 0 else -nn
        M.cara([C + Vector((0, 0, .2)), A + Vector((0, 0, .2)), B + Vector((0, 0, .2))], 'cobre', nn)
        M.cara([C, A, B], 'blanco', -nn)
        M.cara([A, B, B + Vector((0, 0, .2)), A + Vector((0, 0, .2))], 'blanco', (A.x + B.x, A.y + B.y, 0))
    M.barra((0, 0, 7.), (0, 0, 10.5), .09, 'metal', 5)
    M.torno((0, 0, 9.6), [(0, 0), (.5, .3), (0, .9)], 6, 'luz')
    # Cocina
    cuerpo_v(M, -5, 6, 5, 12.6, 0, 3.4, 'mamposteria')
    # Barandal y mesas de la terraza
    if M.det < 2:
        m = 30 if not M.det else 10
        for k in range(m + 1):
            a = -math.pi * 1.15 + math.pi * 1.3 * k / m
            c = (11.2 * math.cos(a), 11.2 * math.sin(a))
            M.barra((*c, .05), (*c, 1.05), .03, 'metal', 4)
            if k:
                M.barra((*ant, 1.05), (*c, 1.05), .035, 'metal', 4)
                M.barra((*ant, .55), (*c, .55), .015, 'metal', 3)
            ant = c
        for k in range(6):
            a = -math.pi * 1.02 + math.pi * 1.04 * k / 5
            if k == 2:
                continue
            x, y = 9.7 * math.cos(a), 9.7 * math.sin(a)
            M.torno((x, y, .05), [(.06, 0), (.06, .7), (.5, .72), (.5, .78), (0, .79)], 8, 'blanco')
            for q in (0, 2.1, 4.2):
                M.caja(MARCO, (x + .8 * math.cos(q), y + .8 * math.sin(q), .28), (.4, .4, .46), 'cobre', .02, ('abajo',))
    for k in range(6):
        a = math.pi * k / 6
        c, s = math.cos(a) * 7.6, math.sin(a) * 7.6
    M.solidos.append(([(R * math.cos(TAU * k / 12), R * math.sin(TAU * k / 12)) for k in range(12)], 0, 4.))
    M.solidos.append(([(11.5 * math.cos(TAU * k / 12), 11.5 * math.sin(TAU * k / 12)) for k in range(12)], -3.5, .05))


@modelo(26, 7, 'unico')
def pantalla_auto(M, r):
    """Pantalla del autocinema, con su marco y contrafuertes."""
    M.caja(MARCO, (0, 0, 8.4), (24, .5, 11.2), 'blanco', 0)
    M.caja(MARCO, (0, -.29, 8.4), (22.6, .06, 9.8), 'pantalla', 0, ('atras',))
    M.caja(MARCO, (0, 0, 14.3), (25., .9, .7), 'cobre', 0)
    M.caja(MARCO, (0, .1, 1.4), (24.4, .3, 2.9), 'duela', 0, ('abajo',))
    for x in (-10.5, -3.5, 3.5, 10.5):
        M.barra((x, .4, 0), (x, .4, 14), .2, 'metal', 5)
        M.barra((x, 3.2, 0), (x, .4, 11.), .14, 'metal', 5)
        if not M.det:
            for z in (3., 6., 9.):
                M.barra((x, .4, z), (x, 3.2 * (1 - z / 11.) + .4 * z / 11., z), .07, 'metal', 4)
    M.solidos.append((rect(-12.2, -.3, 12.2, .6), 0, 14.))


@modelo(9, 7, 'unico')
def dulceria(M, r):
    """Dulcería y cabina de proyección del autocinema."""
    q = cuerpo_v(M, -4, -2.6, 4, 2.6, 0, 3.2, 'cobre', (0,))
    losa(M, rect(-4.5, -3.5, 4.5, 2.8), 3.2, .4)
    cuerpo_v(M, -1.8, -1.4, 1.8, 2., 3.6, 6., 'blanco')
    mu = Muro((-1.8, -1.4), (1.8, -1.4))
    M.caja(mu.p, (1.8, .02, 1.6), (.7, .08, .4), 'luz', 0, ('atras',)) if 0 else M.caja(mu.p, (1.8, .03, 4.9), (.8, .06, .5), 'luz', 0, ('atras',))
    entra(M, Muro(q[0], q[1]), 4, 1.6)


@modelo(26, 24, 'unico')
def villa_blanca(M, r):
    """Villa blanca mediterránea: tres cuerpos con arcos, torre redonda y alberca."""
    volumen(M, -12, 0, 2, 9, 0, 2, 'blanco', frente=[(u, 1, 1.4, 2., .3, 'marco') for u in (2.4, 7, 11.6)], izq=[(4.5, 1, 1.4, 2., .3, 'marco')], atras=[(u, k, 1.2, 1.4, 1., 'marco') for u in (3, 7, 11) for k in (0, 1)], alto=3.4, pret=.6)
    volumen(M, 2, 2, 12, 10, 0, 1, 'blanco', atras=[(5, 0, 1.4, 1.5, 1., 'marco')], der=[(4, 0, 2., 2., .4, 'marco')], alto=3.6, pret=1.)
    # Portal de arcos al frente
    p = rect(-12, -4, 2, 0)
    arcada(M, p, (0, 1, 3), 3.5, 4, 'blanco', (4, 1, 1), 2.4, False, 'medio', .5)
    M.tapa(p, 3.8, 'piso')
    M.tapa(p, 3.5, 'blanco', False)
    for a, b in ((p[0], p[1]), (p[1], p[2]), (p[3], p[0])):
        mu = Muro(a, b)
        M.caja(mu.p, (mu.l / 2, -.15, 3.95), (mu.l, .3, 1.), 'blanco', 0)
    # Torre redonda con cupulilla
    M.torno((4.4, 1.4, -1.), [(2.7, 0), (2.7, 9.4), (2.95, 9.5), (2.95, 9.8)], 18, 'blanco')
    M.torno((4.4, 1.4, 8.8), [(2.7, 0), (2.4, 1.2), (1.5, 2.2), (0, 2.7)], 18, 'cupula')
    for k in range(5):
        a = -math.pi * (.1 + .2 * k)
        x, y = 4.4 + 2.72 * math.cos(a), 1.4 + 2.72 * math.sin(a)
        M.caja(lambda u, o, z, x=x, y=y, a=a: Vector((x - u * math.sin(a) + o * math.cos(a), y + u * math.cos(a) + o * math.sin(a), z)), (0, 0, 6.4), (.7, .1, 1.7), 'corrida', 0)
    M.solidos.append((rect(2, -1, 6.8, 3.8), 0, 10.))
    M.caja(MARCO, (0, -7.6, -.7), (25, 7.4, 1.5), 'piso', 0, ('abajo',))
    M.solidos.append((rect(-12.5, -11.3, 12.5, -3.9), -2, .05))
    alberca(M, rect(-9, -10.4, 5, -6), .04)
    for x in (7.4, 9.2, 11.):
        camastro(M, x, -8, .05)
    mu = Muro((2, 0), (-12, 0))
    entra(M, Muro((-12, 0), (2, 0)), 7, 2.)


@modelo(30, 22, 'unico')
def casa_barras(M, r):
    """Tres barras largas cruzadas, una de madera, una de concreto y una de cristal."""
    cuerpo_v(M, -14, 0, 8, 7, 0, 3.4, 'concreto', (0, 2))
    cuerpo_v(M, 1, -9, 8, 9.5, 3.4, 6.8, 'duela', (0, 2))
    cuerpo_v(M, -10, 1.4, 1, 8.4, 3.4, 6.2, 'blanco', (0, 3))
    losa(M, rect(-14.6, -2.6, 1, 7.6), 3.4, .3)
    for x in (1.6, 7.4):
        M.caja(MARCO, (x, -8.2, 1.7), (.3, .3, 3.4), 'metal', 0, ('abajo', 'arriba'))
        M.solidos.append((rect(x - .15, -8.4, x + .15, -8.), 0, 3.4))
    M.tapa(rect(1, -9, 8, 0), 3.38, 'duela', False)
    M.caja(MARCO, (-3, -6., -.7), (24, 9.6, 1.5), 'piso', 0, ('abajo',))
    M.solidos.append((rect(-15, -10.8, 9, -1.2), -2, .05))
    alberca(M, rect(-14, -10, -1, -6.4), .04)
    for x in (-12, -10, -8):
        camastro(M, x, -4.4, .05)
    cuerpo_v(M, 9, 1, 15, 8, 0, 2.8, 'mamposteria')
    M.caja(Muro((9, 1), (15, 1)).p, (3, .04, 1.25), (4.8, .06, 2.5), 'duela', 0, ('atras',))
    entra(M, Muro((-14, 0), (8, 0)), 11, 2.)


if __name__ == '__main__':
    bu.main()
