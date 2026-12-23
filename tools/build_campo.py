"""Campo del Valle: invernadero, papalote, silos, establo y corral, para tools/bake_colonial.gd -- --urbanas.

Uso: blender --background --factory-startup --python tools/build_campo.py -- <carpeta> [modelo ...]

La carpeta debe traer el catalogo.json de assets/city/urbanas.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
import build_urbanas as bu  # noqa: E402
import build_canada as cn  # noqa: E402
from build_canada import *  # noqa: E402,F403
from build_urbanas import PISO  # noqa: E402
from colonial_piezas import *  # noqa: E402,F403
from build_modernas import MARCO, rect  # noqa: E402

bu.MODELOS.clear()
modelo = bu.modelo


@modelo(10, 26, 'campo')
def invernadero(M, r):
    """Túnel de plástico blanco sobre arcos, con la punta abierta y camas de siembra."""
    n = 9 if not M.det else 5
    R, H_ = 4.6, 4.2
    arco = [(-R * math.cos(math.pi * k / n), H_ * math.sin(math.pi * k / n) ** .8) for k in range(n + 1)]
    for (xa, za), (xb, zb) in zip(arco, arco[1:]):
        nor = (za - zb, 0, xb - xa)
        M.cara([(xa, -12, za), (xb, -12, zb), (xb, 12, zb), (xa, 12, za)], 'tela', nor)
        M.cara([(xa, -12, za - .03), (xb, -12, zb - .03), (xb, 12, zb - .03), (xa, 12, za - .03)], 'tela', tuple(-q for q in nor), ao=[.75] * 4)
        if not M.det:
            for k in range(9):
                y = -12 + 3 * k
                M.barra((xa * 1.01, y, za + .02), (xb * 1.01, y, zb + .02), .04, 'metal', 4)
    fondo = [(x, 12., z) for x, z in arco]
    M.cara(fondo, 'tela', (0, 1, 0))
    M.cara(fondo, 'tela', (0, -1, 0))
    for x in (-2.9, -1., 1., 2.9):
        M.caja(MARCO, (x, 0, .18), (1.1, 23, .36), 'madera', 0, ('abajo',))
        M.caja(MARCO, (x, 0, .5), (.9, 22.6, .5), 'hoja', 0, ('abajo',))
    M.solidos.append((rect(-4.6, -12, -4.2, 12), 0, 3.))
    M.solidos.append((rect(4.2, -12, 4.6, 12), 0, 3.))
    M.solidos.append((rect(-4.6, 11.8, 4.6, 12), 0, 4.))
    base(M, rect(-4.6, -12, 4.6, 12), 'concreto')


@modelo(4, 4, 'campo')
def papalote(M, r):
    """Molino de viento para sacar agua, con su tanque."""
    z = 11.
    for x, y in ((-1.3, -1.3), (1.3, -1.3), (1.3, 1.3), (-1.3, 1.3)):
        M.barra((x, y, 0), (x * .16, y * .16, z), .07 if not M.det else .1, 'metal', 4)
    if M.det < 2:
        for k in range(1, 6):
            t = k / 6
            q = 1.3 * (1 - .84 * t)
            Q = [(-q, -q), (q, -q), (q, q), (-q, q)]
            for i in range(4):
                M.barra((*Q[i], z * t), (*Q[(i + 1) % 4], z * t), .035, 'metal', 3)
                if not M.det and k < 6:
                    t2 = (k - 1) / 6
                    q2 = 1.3 * (1 - .84 * t2)
                    a = Q[i]
                    b = [(-q2, -q2), (q2, -q2), (q2, q2), (-q2, q2)][(i + 1) % 4]
                    M.barra((*a, z * t), (*b, z * t2), .02, 'metal', 3)
    n = 18 if not M.det else 9
    for k in range(n):
        a, b = TAU * k / n, TAU * (k + .62) / n
        for s in (1, -1):
            M.cara([(.45 * math.cos(a), -.7, z + .3 + .45 * math.sin(a)), (1.9 * math.cos(a), -.62, z + .3 + 1.9 * math.sin(a)), (1.9 * math.cos(b), -.8, z + .3 + 1.9 * math.sin(b)), (.45 * math.cos(b), -.76, z + .3 + .45 * math.sin(b))], 'balcones' if 0 else 'blanco', (0, -s, 0))
    M.barra((0, -.8, z + .3), (0, 2.6, z + .3), .05, 'metal', 4)
    for s in (1, -1):
        M.cara([(0, 1.5, z + .1), (0, 3., z - .25), (0, 3., z + 1.), (0, 1.5, z + .5)], 'alfombra', (s, 0, 0))
    M.solidos.append((rect(-1.3, -1.3, 1.3, 1.3), 0, 3.))


@modelo(12, 6, 'campo')
def silos(M, r):
    for x, R, h in ((-3.2, 2.5, 9.), (2.6, 2.5, 9.), (0, 0, 0)):
        if not R:
            continue
        M.torno((x, 0, -1.), [(R, 0), (R, h + 1), (R * .5, h + 2.2), (.3, h + 2.7), (0, h + 2.8)], 18, 'lamina')
        if not M.det:
            for k in range(8):
                M.torno((x, 0, .6 + 1.1 * k), [(R + .02, 0), (R + .07, .05), (R + .02, .1)], 18, 'metal')
        M.solidos.append((rect(x - R * .85, -R * .85, x + R * .85, R * .85), -1, h))
    if M.det < 2:
        M.barra((-3.2, 0, 11.9), (2.6, 0, 11.9), .14, 'metal', 5)
        M.barra((5.6, 0, 0), (2.8, 0, 11.6), .16, 'metal', 5)


@modelo(20, 14, 'campo')
def establo(M, r):
    """Establo rojo de tabla con portón, y corral de trancas a un lado."""
    volumen(M, -10, -3.6, 0, 6, 0, 1, 'alfombra', alto=4., pret=0, zocalo_='mamposteria')
    m = Muro((-10, -3.6), (0, -3.6))
    M.caja(m.p, (5, .04, 1.6), (3.2, .08, 3.2), 'blanco', 0, ('atras',))
    M.caja(m.p, (5, .06, 1.6), (2.9, .08, 2.9), 'madera', 0, ('atras',))
    entra(M, m, 5, 3.)
    for sg, a, b in ((-1, -10.5, -7.6), (1, .5, -2.4)):
        for za, zb, xa, xb in ((3.8, 6.4, a, b), (6.4, 7.5, b, -5)):
            nn = (-(zb - za) * (1 if xb > xa else -1), 0, abs(xb - xa))
            M.cara([(xa, -4.2, za), (xb, -4.2, zb), (xb, 6.6, zb), (xa, 6.6, za)], 'lamina', nn)
            M.cara([(xa, -4.2, za - .06), (xb, -4.2, zb - .06), (xb, 6.6, zb - .06), (xa, 6.6, za - .06)], 'madera', tuple(-q for q in nn), ao=[.5] * 4)
    for y, s in ((-3.6, -1), (6, 1)):
        M.cara([(-10, y, 4.), (0, y, 4.), (-2.4, y, 6.35), (-5, y, 7.4), (-7.6, y, 6.35)], 'alfombra', (0, s, 0))
    M.caja(m.p, (5, .05, 5.4), (1.5, .08, 1.5), 'blanco', 0, ('atras',))
    M.caja(m.p, (5, .08, 5.4), (1.2, .08, 1.2), 'negro', 0, ('atras',))
    # Corral
    P = [(0, -6.6), (10, -6.6), (10, 6), (0, 6)]
    for i in (0, 1, 2):
        mu = Muro(P[i], P[i + 1])
        k = round(mu.l / 2.4)
        for j in range(k + 1):
            M.caja(mu.p, (mu.l * j / k, 0, .3), (.16, .16, 2.2), 'madera', 0, ('abajo',))
        for z in (.5, .95, 1.35):
            M.caja(mu.p, (mu.l / 2, 0, z), (mu.l, .07, .12), 'madera', 0)
        c0, c1 = mu.p(0, .08, 0), mu.p(mu.l, -.08, 0)
        M.solidos.append((rect(min(c0.x, c1.x), min(c0.y, c1.y), max(c0.x, c1.x), max(c0.y, c1.y)), -1, 1.4))
    M.caja(MARCO, (8.6, 3.2, .35), (1., 3.4, .7), 'concreto', 0, ('abajo',))
    M.caja(MARCO, (8.6, 3.2, .71), (.8, 3.2, .02), 'agua')
    for x, y, a in ((3.2, 2.6, .3), (5.6, -1.4, 2.), (3.8, -4., 4.)):
        res(M, x, y, a, 'blanco' if x < 4 else 'madera')


def res(M, x, y, a, mat):
    """Una vaca sencilla."""
    if M.det == 2:
        M.caja(lambda u, o, z: Vector((x + u, y + o, z)), (0, 0, .8), (1.6, .6, 1.2), mat)
        return
    c, s = math.cos(a), math.sin(a)
    f = lambda u, o, z: Vector((x + u * c - o * s, y + u * s + o * c, z))
    M.caja(f, (0, 0, 1.05), (1.6, .62, .75), mat, .12)
    M.caja(f, (1.02, 0, 1.3), (.55, .34, .42), mat, .08)
    M.caja(f, (1.32, 0, 1.2), (.14, .26, .26), 'alfombra', .03)
    for u in (-.6, .6):
        for o in (-.2, .2):
            M.caja(f, (u, o, .35), (.16, .14, .7), mat, 0, ('arriba', 'abajo'))
    M.barra(f(-.8, 0, 1.3), f(-.92, 0, .6), .03, mat, 3)


@modelo(2.4, 1, 'campo')
def vaca(M, r):
    res(M, 0, 0, 0, 'blanco')
    M.solidos.append((rect(-.8, -.3, 1.2, .3), 0, 1.4))


if __name__ == '__main__':
    bu.main()
