"""Playa Poniente: hotel bajo con alberca, club de playa, palapas, marisquería y torre de salvavidas.

Uso: blender --background --factory-startup --python tools/build_playa.py -- <carpeta> [modelo ...]

Mismo formato que tools/build_canada.py: la carpeta debe traer el catalogo.json de assets/city/urbanas.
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


def alberca(M, P, z):
    M.tapa(P, z + .04, 'agua')
    for i in range(len(P)):
        mu = Muro(P[i], P[(i + 1) % len(P)])
        M.caja(mu.p, (mu.l / 2, .18, z + .05), (mu.l + .3, .36, .14), 'blanco', 0, ('abajo',))


def camastro(M, x, y, z, yaw=0.):
    if M.det == 2:
        return
    c, s = math.cos(yaw), math.sin(yaw)
    f = lambda u, o, zz: Vector((x + u * c - o * s, y + u * s + o * c, zz))
    M.caja(f, (0, 0, z + .3), (.7, 1.3, .1), 'tela', 0)
    M.cara([f(-.35, .65, z + .3), f(.35, .65, z + .3), f(.35, 1.2, z + .8), f(-.35, 1.2, z + .8)], 'tela', f(0, -.55, 1) - f(0, 0, 0))
    M.caja(f, (0, 0, z + .13), (.6, 1.1, .24), 'duela', 0, ('abajo',))


def sombrilla(M, x, y, z, mat='tela', q=1.5):
    M.barra((x, y, z), (x, y, z + 2.4), .04, 'duela', 4)
    M.torno((x, y, z + 2.05), [(q, 0), (q * .55, .32), (0, .55)], 8, mat)


def cono_palma(M, x, y, z, R, h, n=12):
    """Techo de palma con dos faldones y su remate."""
    M.torno((x, y, z), [(R, 0), (R * 1.01, .12), (R * .55, h * .5), (R * .57, h * .46), (R * .12, h * .97), (0, h)], n, 'palma')
    if M.det < 2:
        m = n if not M.det else n // 3
        for k in range(m):
            a, b = TAU * k / m, TAU * (k + 1) / m
            M.cara([(x + R * math.cos(a), y + R * math.sin(a), z), (x + R * math.cos(b), y + R * math.sin(b), z), (x, y, z + h * .8)], 'madera', (0, 0, -1), ao=[.4] * 3)


def palma_dos(M, x0, x1, y0, y1, z, h):
    """Palapa larga: techo de palma a cuatro aguas."""
    r = (y1 - y0) / 2
    ym = (y0 + y1) / 2
    A = [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]
    R = [(x0 + r * .7, ym), (x1 - r * .7, ym)]
    for i, Q in enumerate(([A[0], A[1], R[1], R[0]], [A[1], A[2], R[1]], [A[2], A[3], R[0], R[1]], [A[3], A[0], R[0]])):
        k = 2
        m = Muro(Q[0], Q[1])
        M.cara([(*p, z if j < k else z + h) for j, p in enumerate(Q)], 'palma', m.n3 * h + Vector((0, 0, r)))
        M.cara([(*p, z - .12 if j < k else z + h - .12) for j, p in enumerate(Q)], 'madera', -(m.n3 * h + Vector((0, 0, r))), ao=[.45] * len(Q))
        M.cara([(*Q[0], z - .22), (*Q[1], z - .22), (*Q[1], z + .02), (*Q[0], z + .02)], 'palma', m.n3)
    M.caja(MARCO, ((x0 + x1) / 2, ym, z + h), (x1 - x0 - 1.2 * r, .7, .3), 'palma')


def poste(M, x, y, h, w=.2, solido=True):
    M.caja(MARCO, (x, y, h / 2), (w, w, h), 'madera', 0, ('abajo', 'arriba'))
    if solido:
        M.solidos.append((rect(x - w / 2, y - w / 2, x + w / 2, y + w / 2), 0, h))


def mesa(M, x, y, z, tono='madera'):
    if M.det == 2:
        return
    M.torno((x, y, z), [(.28, 0), (.05, .05), (.05, .7), (.5, .72), (.5, .77), (0, .78)], 9, tono)
    if not M.det:
        for k in range(4):
            a = TAU * k / 4 + .4
            M.caja(MARCO, (x + .85 * math.cos(a), y + .85 * math.sin(a), z + .24), (.38, .38, .48), 'blanco', 0, ('abajo',))


@modelo(48, 30, 'unico')
def hotel_playa(M, r):
    """Hotel de tres pisos en U abierta al mar: arcos abajo, balcones de madera, alberca y palapa.
    La fachada (-Y) da a la playa; se llega en coche por atrás."""
    piso = rect(-24, -15, 24, 15)
    base(M, piso, 'concreto')
    M.tapa(piso, .02, 'piso')
    h = 3.2
    for x0, y0, x1, y1, n in ((-24, 5, 24, 15, 3), (-24, -9, -15, 5, 2), (15, -9, 24, 5, 2)):
        P = rect(x0, y0, x1, y1)
        z1 = n * h + .4
        for i in range(4):
            mu = Muro(P[i], P[(i + 1) % 4])
            M.cara([mu.p(0, 0, 0), mu.p(mu.l, 0, 0), mu.p(mu.l, 0, z1), mu.p(0, 0, z1)], 'blanco', mu.n3, man=[.2, .2, 0, 0])
            frente = i == 0 or (i == 1 and x1 < 0) or (i == 3 and x0 > 0) or (i == 1 and x0 > 0 and n == 2) or (i == 3 and x1 < 0)
            m = max(1, round(mu.l / 4.))
            for k in range(n):
                for u in centros(0, mu.l, m):
                    a, b = mu.p(u - 1.6, .1, 0), mu.p(u + 1.6, .1, 0)
                    if n == 3 and i == 0 and k < 2 and (abs(a.x) > 14.6 or abs(b.x) > 14.6):
                        continue
                    z = k * h + .4 * (k > 0)
                    if frente or i == 0:
                        PISO[:] = [z, h]
                        w = 1.3
                        if k == 0:
                            arco = [(u - w, 0), (u + w, 0)] + [(u + w * math.cos(t), 1.7 + w * .75 * math.sin(t)) for t in [math.pi * j / (8 if not M.det else 4) for j in range((8 if not M.det else 4) + 1)]]
                            M.cara([mu.p(p, .03, q) for p, q in arco], 'vidrio', mu.n3)
                        else:
                            cristal(M, mu, u - w, u + w, z + .05, z + 2.4, .03)
                            volado(M, mu, u - 1.6, u + 1.6, z, 1.25, 'fierro', 'duela', .16)
                            if not M.det:
                                for s in (-1, 1):
                                    M.caja(mu.p, (u + s * 1.5, 1.15, z + 1.3), (.1, .1, 2.6), 'duela', 0, ('abajo',))
                                M.caja(mu.p, (u, .7, z + 2.65), (3.4, 1.4, .1), 'duela', 0, ('atras',))
                    elif k or r.random() < .7:
                        ventana(M, mu, u, z + 1., 1.2, 1.2, 'marco')
        M.solidos.append((P, 0, z1))
        cuatro_aguas(M, x0, x1, y0, y1, z1, 2. if n == 3 else 1.7, .6)
    # Lobby hacia la calle
    m = Muro((24, 15), (-24, 15))
    M.caja(m.p, (24, 2.2, 3.5), (11, 4.4, .3), 'duela', 0, ('atras',))
    for u in (19.2, 28.8):
        M.caja(m.p, (u, 4., 1.7), (.4, .4, 3.4), 'blanco', 0, ('abajo',))
    PISO[:] = [0, 3.4]
    ventanal(M, m, 20, 28, .1, 3.1, -.03, 2.)
    M.caja(m.p, (24, .1, 11.6), (15, .16, 1.2), 'tela_azul', 0, ('atras',))
    M.rotulo = []
    bandas(M).append([0., 15.22, 0., 1., 11.6, 14.])
    entra(M, m, 24, 3.)
    # Alberca de riñón con barra y camastros
    n = 22 if not M.det else 10
    P = [(1. + (7.4 + 1.6 * math.sin(2 * t + .6)) * math.cos(t), -3.6 + 4.1 * math.sin(t)) for t in [TAU * k / n for k in range(n)]]
    alberca(M, P, 0.)
    M.solidos.append((rect(9.7, -13.6, 13.7, -9.8), 0, 1.1))
    cono_palma(M, 11.7, -11.7, 2.6, 3.3, 2.3)
    for k in range(6):
        a = TAU * k / 6
        poste(M, 11.7 + 2.5 * math.cos(a), -11.7 + 2.5 * math.sin(a), 2.7, .16)
    M.torno((11.7, -11.7, 0), [(1.7, 0), (1.7, 1.05), (2., 1.08), (2., 1.16), (0, 1.17)], 12, 'duela')
    for k in range(9):
        x = -13. + 2.5 * k
        camastro(M, x, -11.6, .02, math.pi)
        if k % 2 == 0:
            sombrilla(M, x + 1.2, -11.2, 0, 'tela_azul' if k % 4 else 'tela')
    for x, y in ((-12.6, 2.6), (12.6, 2.6), (-12.6, -6.), (13., -5.6)):
        M.torno((x, y, 0), [(1.1, 0), (1.2, .5), (1.05, .5), (0, .45)], 10, 'blanco')
        copa(M, x, y, 1.3, 1.1, r)
    for i in range(4):
        mu = Muro(piso[i], piso[(i + 1) % 4])
        if i == 0:
            for a, b in ((0, 20), (28, 48)):
                M.caja(mu.p, ((a + b) / 2, -.15, .35), (b - a, .3, .7), 'blanco', 0, ('abajo',))


@modelo(26, 17, 'unico')
def club_playa(M, r):
    """Club sobre una tarima de madera: barra larga, palapa, terraza con velas y salitas."""
    P = rect(-13, -8.5, 13, 8.5)
    base(M, P, 'duela')
    M.tapa(P, .05, 'duela')
    M.solidos.append((P, -.5, .05))
    volumen(M, -12.4, 3.4, 5., 8., 0, 1, 'blanco', [(3., 0, 3.6, 1.2, 1., 'aluminio'), (8., 0, 3.6, 1.2, 1., 'aluminio'), (13.6, 0, 2.4, 1.2, 1., 'aluminio')], atras=[(4, 0, 1., 1., 1.4, 'celosia'), (12, 0, 1., 1., 1.4, 'celosia')], alto=3.4, pret=.6)
    M.caja(MARCO, (-3.7, 2.6, .55), (15.4, .7, 1.1), 'tela_azul', 0, ('abajo',))
    M.caja(MARCO, (-3.7, 2.55, 1.13), (15.7, .95, .1), 'duela')
    M.solidos.append((rect(-11.4, 2.2, 4., 3.), 0, 1.1))
    m = Muro((-12.4, 3.4), (5., 3.4))
    M.caja(m.p, (8.7, .08, 3.35), (12, .16, 1.), 'acento', 0, ('atras',))
    bandas(M).append([-3.7, 3.22, 0., -1., 3.35, 11.])
    entra(M, Muro(P[0], P[1]), 13, 5.)
    palma_dos(M, -12.6, 5.4, -4.6, 3.4, 2.9, 2.6)
    for x in (-12, -6.2, -.4, 4.8):
        for y in (-4., 2.):
            poste(M, x, y, 3., .2)
    for x in (-9.8, -6.6, -3.4, -.2, 3.):
        mesa(M, x, -.6, .05)
        mesa(M, x + .4, -3., .05)
    # Velas sobre la terraza
    if M.det < 2:
        for a, b, c in (((6., 6.5, 4.4), (12.6, 7.6, 3.2), (12.4, -1., 4.6)), ((6., 6.5, 4.4), (12.4, -1., 4.6), (6.2, -5., 3.2))):
            for s in (1, -1):
                M.cara([a, b, c], 'tela', (0, 0, s))
        for x, y, h in ((12.6, 7.6, 3.3), (12.4, -1., 4.7), (6.2, -5., 3.3), (6., 6.5, 4.5)):
            M.caja(MARCO, (x, y, h / 2), (.14, .14, h), 'blanco', 0, ('abajo',))
    for x, y in ((8., 5.), (10.6, 2.4), (8.2, -.6), (10.8, -3.6)):
        M.caja(MARCO, (x, y, .28), (2.2, .9, .46), 'tela', .06, ('abajo',))
        M.caja(MARCO, (x, y + .5, .6), (2.2, .25, .6), 'tela_azul', .06)
        M.caja(MARCO, (x, y - 1.1, .24), (.9, .6, .38), 'duela', 0, ('abajo',))
    for k in range(7):
        camastro(M, -11.4 + 2.2 * k, -7., .05, math.pi)
    for x in (-12.6, 12.6):
        M.torno((x, -8., 0), [(.5, 0), (.55, .8), (.4, .8), (0, .7)], 8, 'blanco')
        copa(M, x, -8., 1.4, .8, r)


@modelo(6, 6, 'playa')
def palapa(M, r):
    cono_palma(M, 0, 0, 2.3, 2.7, 1.7, 14)
    poste(M, 0, 0, 3.2, .18)
    M.torno((0, 0, .72), [(.7, 0), (.7, .06), (0, .07)], 10, 'duela')
    for k in range(3):
        camastro(M, -1.9 + 1.9 * k, -.6, .0, math.pi)


@modelo(12, 10, 'unico')
def marisqueria(M, r):
    """Puesto de mariscos de tablas pintadas, con palapa de mesas al frente."""
    volumen(M, -6, 1.2, 6, 5, 0, 1, 'tela_azul', [(3., 0, 3.2, 1.1, 1.1, 'aluminio'), (7.4, 0, 3.2, 1.1, 1.1, 'aluminio')], alto=2.9, pret=0)
    m = Muro((-6, 1.2), (6, 1.2))
    puerta(M, m, 10.8, .95, 2.1, 'blanco')
    M.caja(m.p, (5.2, .35, 1.02), (8., .7, .1), 'blanco')
    M.caja(m.p, (6, .1, 3.35), (11.6, .16, .95), 'acento', 0, ('atras',))
    bandas(M).append([0., 1.02, 0., -1., 3.35, 11.])
    lamina_g(M, -6.3, .9, 6.3, 5.3, 3.4, 2.95, False)
    palma_dos(M, -6.4, 6.4, -5, 1., 2.6, 2.1)
    for x in (-5.8, 0, 5.8):
        for y in (-4.5, .2):
            poste(M, x, y, 2.7, .17)
    base(M, rect(-6, -5, 6, 1.2), 'concreto')
    M.tapa(rect(-6, -5, 6, 1.2), .03, 'concreto')
    for x in (-4.2, -1.5, 1.5, 4.2):
        mesa(M, x, -3.2, .03, 'tela_ocre')
        mesa(M, x + .3, -1.1, .03, 'tela_ocre')
    tinaco_g(M, 4.4, 3.6, 3.1, .3)


@modelo(3.4, 4, 'playa')
def salvavidas(M, r):
    """Torre de salvavidas con rampa y bandera."""
    for x in (-1.2, 1.2):
        for y in (-1., 1.4):
            M.caja(MARCO, (x, y, .7), (.16, .16, 2.4), 'duela', 0, ('abajo',))
    M.caja(MARCO, (0, 0, 1.9), (3.2, 3.6, .14), 'duela')
    bloque(M, -1.2, -.6, 1.2, 1.5, 1.97, 4., 'blanco', solido=False)
    PISO[:] = [1.9, 2.2]
    cristal(M, Muro((-1.2, -.6), (1.2, -.6)), .2, 2.2, 2.8, 3.7, .03)
    M.cara([(-1.7, -1.7, 4.4), (1.7, -1.7, 4.4), (1.7, 1.9, 4.), (-1.7, 1.9, 4.)], 'alfombra', (0, .1, 1))
    M.cara([(-1.7, -1.7, 4.33), (1.7, -1.7, 4.33), (1.7, 1.9, 3.93), (-1.7, 1.9, 3.93)], 'blanco', (0, -.1, -1))
    M.caja(MARCO, (0, -1.75, 2.8), (3.2, .06, .08), 'alfombra')
    M.barra((1.4, 1.6, 4.), (1.4, 1.6, 6.2), .03, 'metal', 4)
    for s in (1, -1):
        M.cara([(1.4, 1.6, 5.5), (2.4, 1.6, 5.5), (2.4, 1.6, 6.1), (1.4, 1.6, 6.1)], 'tela_ocre', (0, s, 0))
    M.solidos.append((rect(-1.6, -1.8, 1.6, 1.8), 0, 4.))


if __name__ == '__main__':
    bu.main()
