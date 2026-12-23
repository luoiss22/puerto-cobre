"""Edificios del Pueblo del Valle, con las piezas y el formato de tools/build_colonial.py.

Uso: blender --background --factory-startup --python tools/build_pueblo.py -- <carpeta> [modelo ...]

La carpeta debe traer el catalogo.json de assets/city/colonial: aquí solo se le agregan estos modelos.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
import build_colonial as bc  # noqa: E402
from build_colonial import *  # noqa: E402,F403
from build_colonial import P_, B_, R_, W_  # noqa: E402
from colonial_piezas import *  # noqa: E402,F403

bc.MODELOS.clear()
modelo = bc.modelo
HONDO = bc.HONDO
SUELTO = lambda u, o, z: Vector((u, o, z))


def pie(M, x, y, h, w=.18, mat='madera', base=True):
    """Pie derecho con su basa y su zapata."""
    M.caja(SUELTO, (x, y, h / 2), (w, w, h), mat, .02 if not M.det else 0, ('abajo',))
    if not M.det:
        if base:
            M.caja(SUELTO, (x, y, .17), (w * 2, w * 2, .34), 'cantera', .03, ('abajo',))
        M.caja(SUELTO, (x, y, h - .1), (.75, w * .9, .14), mat, .02)
    M.solidos.append((rect(x - w / 2, y - w / 2, x + w / 2, y + w / 2), 0, h))


def agua(M, x0, x1, y0, y1, z0, z1, mat='teja', g=.1):
    """Techo de una sola agua: z0 al frente (y0) y z1 atrás."""
    n = (0, -(z1 - z0), y1 - y0)
    M.cara([(x0, y0, z0 + g), (x1, y0, z0 + g), (x1, y1, z1 + g), (x0, y1, z1 + g)], mat, n)
    M.cara([(x0, y0, z0), (x1, y0, z0), (x1, y1, z1), (x0, y1, z1)], 'madera_vieja', (0, z1 - z0, y0 - y1), ao=[.5] * 4)
    for x, s in ((x0, -1), (x1, 1)):
        M.cara([(x, y0, z0), (x, y1, z1), (x, y1, z1 + g), (x, y0, z0 + g)], 'madera_vieja', (s, 0, 0))
    if mat == 'teja':
        m = Muro((x0, y0), (x1, y0))
        bocas_teja(M, m.p, 0, m.l, 0, z0 + g, m.n3)
    else:
        M.cara([(x0, y0, z0), (x1, y0, z0), (x1, y0, z0 + g), (x0, y0, z0 + g)], mat, (0, -1, 0))


def chimenea(M, x, y, z, h=1.6):
    f = lambda u, o, zz: Vector((x + u, y - o, zz))
    M.caja(f, (0, 0, z + h / 2), (.7, .7, h), 'muro', .03, ('abajo',))
    M.caja(f, (0, 0, z + h), (.86, .86, .1), 'ladrillo', .02)


@modelo(13, 25, 'unico')
def parroquia_valle(M, r):
    """Iglesia de pueblo: nave de teja, portada ondulada y una sola torre con cúpula de talavera."""
    x0, x1, y0, y1 = -2.2, 6.4, -11.6, 12.4
    p = rect(x0, y0, x1, y1)
    alto = lambda us: [[V(u=u, w=1.1, z=4.2, h=2., t='ventana', arco='medio', marco='cantera', jamba=.18) for u in us]]
    al = cuerpo(M, p, [7.8], [[[P_(4.3, 2.3, 4.2, t='porton', arco='medio', jamba=.42, sale=.12, clave=True), V(u=4.3, w=1.5, z=5.5, h=1.5, t='ventana', arco='medio', marco='cantera', jamba=.2)]],
                               alto(centros(2, 22, 4)), [], alto((4., 9., 14.))], zoc='cantera', rnd=r)
    m = Muro(p[0], p[1])
    for u in (.5, 2.4, 6.2, 8.1):
        pilastra(M, m, u, 0, 7.3, .5, .16, 'cantera')
    s = Muro(p[1], p[2])
    for u in (.5, 5., 10., 15., 20., 23.5):
        M.caja(s.p, (u, .45, 2.9), (.8, .9, 5.8), 'muro', .04, ('atras', 'abajo'))
        c0, c1 = s.p(u - .4, 0, 0), s.p(u + .4, .9, 0)
        M.solidos.append((rect(min(c0.x, c1.x), min(c0.y, c1.y), max(c0.x, c1.x), max(c0.y, c1.y)), -HONDO, 5.8))
    cornisa(M, p, al, 'rica', 'cantera', cerrado=True)
    dos_aguas_y(M, x0, x1, y0 + .7, y1, al, 2.5)
    forma(M, m, al, campana(8.6, 4.4, .9), 'muro', .8, 'cantera')
    M.caja(m.p, (4.3, .02, al + 1.5), (1.2, .1, 1.2), 'cantera', .04, ('atras',))
    cruz(M, m.p(4.3, -.4, al + 4.5), 1.5)
    # Torre
    T, cx, cy = 4.4, -4.2, -9.6
    t = rect(cx - T / 2, cy - T / 2, cx + T / 2, cy + T / 2)
    a1 = cuerpo(M, t, [10.6], [[[V(u=T / 2, w=.8, z=3., h=1.7, t='ventana', arco='medio', marco='cantera', reja=True), V(u=T / 2, w=.8, z=7.4, h=1.3, t='ventana', arco='medio', marco='cantera')]], [[]], [[]], [[V(u=T / 2, w=.8, z=7.4, h=1.3, t='ventana', arco='medio', marco='cantera')]]], rnd=r)
    cornisa(M, t, 6.4, 'imposta', 'cantera', cerrado=True)
    cornisa(M, t, a1, 'rica', 'cantera', cerrado=True)
    q = 3.7
    b = rect(cx - q / 2, cy - q / 2, cx + q / 2, cy + q / 2)
    a2 = cuerpo(M, b, [4.2], [[[V(u=q / 2, w=1.5, z=.6, h=2.7, t='negro', arco='medio', marco='cantera', jamba=.2, d=.45)]] for _ in range(4)], a1 + .1, 'muro', 0, None, base=False, rnd=r)
    for i in range(4):
        mb = Muro(b[i], b[(i + 1) % 4])
        for u in (.3, q - .3):
            pilastra(M, mb, u, a1 + .1, a2 - .3, .4, .12, 'cantera')
        M.torno(mb.p(q / 2, -.12, a1 + 1.9), [(.4, 0), (.33, .16), (.25, .55), (.12, .72), (0, .74)], 12, 'bronce')
    cornisa(M, b, a2, 'rica', 'cantera', cerrado=True)
    for x, y in b:
        pinaculo(M, (cx + (x - cx) * .93, cy + (y - cy) * .93, a2 + .05), .9)
    k = q / 2 - .3
    M.torno((cx, cy, a2), [(k, 0), (k, .4)] + [(k * math.cos(w), .4 + k * 1.2 * math.sin(w)) for w in [math.pi / 2 * j / 7 for j in range(1, 8)]], 16, 'talavera')
    M.torno((cx, cy, a2 + .35 + k * 1.15), [(.28, 0), (.28, .7), (.38, .75), (.2, 1.1), (0, 1.25)], 10, 'cantera')
    cruz(M, (cx, cy, a2 + 1.5 + k * 1.15), 1.3)
    # Bautisterio con su techo de teja, detrás de la torre
    c = rect(-5.8, -1.5, x0, 7.5)
    a3 = cuerpo(M, c, [3.6], [[], 'nada', [[P_(1.6, 1.1, 2.6)]], [[W_(2.4, reja=True), W_(6.4, reja=True)]]], zoc='mamposteria', rnd=r)
    M.cara([(-6.1, -1.8, a3 - .1), (-6.1, 7.8, a3 - .1), (x0, 7.8, a3 + 1.4), (x0, -1.8, a3 + 1.4)], 'teja', (-1.5, 0, 3.9))
    for y, sg in ((-1.5, -1), (7.5, 1)):
        M.cara([(-5.8, y, a3), (x0, y, a3), (x0, y, a3 + 1.3)], 'muro', (0, sg, 0))
    for j in range(3):
        M.caja(m.p, (4.3, .7 + (2 - j) * .36, -.1 + j * .14), (5. + (2 - j) * .72, 1.4, .16), 'cantera', .025, ('atras', 'abajo'))


@modelo(24, 12, 'unico')
def presidencia(M, r):
    """Presidencia municipal: portal de siete arcos, balcones y torrecita con reloj."""
    w, g = 12., 3.2
    p = rect(-w, -6, w, 6)
    d = rect(-w, -6 + g, w, 6)
    us = [24 * (j + .5) / 7 for j in range(7)]
    cuerpo(M, d, [4.5], [[[P_(u, 1.4, 3., t='porton' if j == 3 else 'puerta') if j % 2 else W_(u, 1.2, 2., .9, reja=True) for j, u in enumerate(us)]], [[]], [[P_(4), P_(12), P_(20)]], [[]]], zoc='cantera', rnd=r)
    arcada(M, p, (0,), 4.5, g, 'cantera', (7,), 2.5, False, 'medio', .5)
    piso_portal(M, rect(-w, -6, w, -6 + g))
    M.tapa(rect(-w, -6, w, -6 + g), 4.45, 'madera_vieja', False, ao=[.5] * 4)
    for x in (-w, w):
        m = Muro((x, -6 + g), (x, -6)) if x < 0 else Muro((x, -6), (x, -6 + g))
        pared(M, m, 0, 4.5, [], 'muro')
        pared(M, m, -HONDO, 0, [], 'mamposteria')
    al = cuerpo(M, p, [4.2], [[[B_(u, 1.3, 2.8, marco='cantera') for u in us]], [[W_(3), W_(9)]], [[W_(u) for u in centros(1, 23, 6)]], [[W_(3), W_(9)]]], 4.5, 'muro', 0, None, base=False, rnd=r)
    m = Muro(p[0], p[1])
    cornisa(M, p, 4.55, 'imposta', 'cantera', cerrado=True)
    for a, b in ((.5, 6.4), (8.7, 15.3), (17.6, 23.5)):
        balcon(M, m, a, b, 4.6, .8)
    for u in (.35, 23.65):
        cadena(M, m, u, 4.8, al - .3, 1 if u < 1 else -1)
    azotea(M, p, al - .05)
    cornisa(M, p, al, 'rica', 'cantera', cerrado=True)
    pretil(M, p, al, .9, 'muro', True)
    # Cuerpo del reloj
    t = rect(-2.4, -6.1, 2.4, -2.6)
    a2 = cuerpo(M, t, [3.4], [[[]], [[]], [[]], [[]]], al, 'muro', 0, None, base=False, rnd=r)
    mt = Muro(t[0], t[1])
    cornisa(M, t, a2, 'rica', 'cantera', cerrado=True)
    n = 20 if not M.det else 10
    c = mt.p(2.4, .06, al + 1.95)
    aro = lambda R, o: [c + mt.d3 * R * math.cos(TAU * i / n) + mt.n3 * o + Vector((0, 0, R * math.sin(TAU * i / n))) for i in range(n)]
    M.cara(aro(1.12, .0), 'cantera', mt.n3)
    M.cara(aro(.95, .03), 'luz', mt.n3)
    if M.det < 2:
        for ang, l in ((1.1, .5), (2.7, .75)):
            M.barra(c + mt.n3 * .06, c + mt.n3 * .06 + mt.d3 * l * math.cos(ang) + Vector((0, 0, l * math.sin(ang))), .035, 'negro')
    b = rect(-1.3, -5.6, 1.3, -3.1)
    a3 = cuerpo(M, b, [2.5], [[[V(u=1.3 if i % 2 == 0 else 1.25, w=1.1, z=.3, h=1.8, t='negro', arco='medio', marco='cantera', jamba=.14, d=.35)]] for i in range(4)], a2, 'muro', 0, None, base=False, rnd=r)
    cornisa(M, b, a3, 'sencilla', 'cantera', cerrado=True)
    M.torno((0, -4.35, a3), [(1.2, 0), (1.2, .2), (1.0, .8), (.55, 1.25), (0, 1.4)], 12, 'talavera')
    M.barra((0, -4.35, a3 + 1.3), (0, -4.35, a3 + 4.), .05, 'hierro', 6)
    for sg in (1, -1):
        M.cara([(0, -4.35, a3 + 2.9), (1.5, -4.3, a3 + 2.8), (1.5, -4.3, a3 + 3.7), (0, -4.35, a3 + 3.8)], 'lona', (0, sg, 0))


@modelo(11, 9, 'unico')
def cantina(M, r):
    """Cantina de esquina: fachada alta ondulada y portal de madera."""
    p = rect(-5.5, -3, 5.5, 4.5)
    al = cuerpo(M, p, [4.6], [[[R_(1.8, 1.3, 2.2), P_(5.5, 2., 3.1, t='porton', arco='rebajado'), R_(9.2, 1.3, 2.2)]], [[W_(2.4, reja=True), W_(5.2, reja=True)]], [[P_(3)]], [[W_(2.4, reja=True), W_(5.2, reja=True)]]], tono=1, zoc='mamposteria', rnd=r)
    m = Muro(p[0], p[1])
    azotea(M, p, al - .05)
    cornisa(M, p, al, 'ladrillo', cerrado=True)
    pretil(M, [p[1], p[2], p[3], p[0]], al, .6)
    forma(M, m, al, ondas(11, 1.7, 3, .8), 'muro', .35, 'ladrillo')
    piso_portal(M, rect(-5.5, -4.5, 5.5, -3), .02)
    pared(M, Muro((-5.5, -4.5), (5.5, -4.5)), -HONDO, .02, [], 'mamposteria')
    for x in (-5.3, -1.9, 1.9, 5.3):
        pie(M, x, -4.35, 2.9)
    M.caja(SUELTO, (0, -4.35, 2.98), (11, .16, .18), 'madera', .015)
    agua(M, -5.8, 5.8, -4.75, -3, 2.95, 3.55)
    if not M.det:
        for x in (-3.6, 3.6):
            M.torno((x, -3.7, .02), [(.3, 0), (.38, .4), (.3, .8), (0, .82)], 12, 'madera')
            M.torno((x + .8, -3.6, .02), [(.18, 0), (.18, .45), (0, .46)], 8, 'madera_vieja')
        farol(M, m, 3.4, 3.4)
        farol(M, m, 7.6, 3.4)
    cuarto(M, 2.4, 2.4, al, 2.8, 2.6, 2.4, 1, rnd=r)


@modelo(16, 9, 'lote', 'pueblo')
def adobe_larga(M, r):
    """Casa larga de adobe con corredor de horcones y una bodeguita de lámina."""
    p = rect(-8, -2.4, 4.6, 4.5)
    al = cuerpo(M, p, [3.3], [[[P_(1.6, 1.1, 2.4, marco='moldura'), W_(4., 1., 1.3, 1., reja='madera'), P_(6.3, 1.2, 2.5, marco='moldura'), W_(8.6, 1., 1.3, 1., reja='madera'), P_(11.2, 1.1, 2.4, marco='moldura')]], [[]], [[P_(3), W_(8, h=1.2)]], [[W_(3, h=1.2)]]], zoc='mamposteria', imposta=False, rnd=r)
    m = Muro((-8, -4.4), (4.6, -4.4))
    piso_portal(M, rect(-8, -4.4, 4.6, -2.4), .02)
    pared(M, m, -HONDO, .02, [], 'mamposteria')
    for k in range(6):
        pie(M, -7.8 + 12.2 * k / 5, -4.25, 2.35, .16)
    M.caja(SUELTO, (-1.7, -4.25, 2.42), (12.6, .14, .16), 'madera', .015)
    # Una sola pendiente larga hacia la calle, como las de tejabán
    ym = 1.4
    k = (al + 1.7 - 2.4) / (ym + 4.8)
    agua(M, -8.4, 5., -4.8, ym, 2.4, al + 1.7)
    M.cara([(-8.4, 4.9, al - .1), (5., 4.9, al - .1), (5., ym, al + 1.8), (-8.4, ym, al + 1.8)], 'teja', (0, 1.8, 3.5))
    for x, s in ((-8, -1), (4.6, 1)):
        M.cara([(x, -2.4, al), (x, 4.5, al), (x, ym, al + 1.7), (x, -2.4, 2.4 + k * 2.4)], 'muro', (s, 0, 0))
    chimenea(M, 2.6, 2.8, al + .4)
    # Bodeguita
    b = rect(4.6, -1.4, 7.9, 4.2)
    a2 = cuerpo(M, b, [2.6], [[[P_(1.6, 1.6, 2.1, t='porton', marco='moldura')]], [[]], [[]], 'nada'], mat='ladrillo', zoc=None, imposta=False, rnd=r)
    agua(M, 4.5, 8.1, -1.8, 4.5, a2, a2 + .7, 'lamina', .05)
    if not M.det:
        for x in (-6.6, -2.6, 2.6):
            maceta(M, x, -4., .02, 1.3)
        M.caja(SUELTO, (-.6, -2.75, .28), (1.7, .4, .5), 'madera_vieja', .02)


@modelo(13, 12, 'lote', 'pueblo')
def adobe_ele(M, r):
    """Casa en escuadra con patio al frente, barda baja, horno y árbol."""
    a = rect(-6.5, .4, 6.5, 6)
    al = cuerpo(M, a, [3.6], [[[W_(6.2, 1., 1.5, .9, reja='madera'), P_(8.4, 1.2, 2.5), W_(11., 1., 1.5, .9, reja='madera')]], [[W_(3)]], [[P_(3), W_(9)]], [[W_(3)]]], zoc='mamposteria', imposta=False, rnd=r)
    dos_aguas(M, -6.5, 6.5, .4, 6, al, 1.5, .5, .2)
    b = rect(-6.5, -6, -2., .4)
    a2 = cuerpo(M, b, [3.2], [[[W_(2.2, 1.1, 1.6, .9, reja=True)]], [[P_(3.2, 1.1, 2.4)]], 'nada', [[W_(3.2, 1., 1.4, 1.)]]], tono=1, zoc='mamposteria', imposta=False, rnd=r)
    dos_aguas_y(M, -6.5, -2., -6, .6, a2, 1.2)
    M.cara([(-6.5, -6, a2), (-2., -6, a2), (-4.25, -6, a2 + 1.2)], 'muro', (0, -1, 0))
    for x0, x1 in ((-2., 1.2), (3.2, 6.5)):
        M.caja(SUELTO, ((x0 + x1) / 2, -5.85, .3), (x1 - x0, .28, 1.4), 'mamposteria', .03, ('abajo',))
        M.solidos.append((rect(x0, -6, x1, -5.7), -HONDO, 1.))
    pared(M, Muro((-2., -6), (6.5, -6)), -HONDO, 0, [], 'mamposteria')
    M.caja(SUELTO, (6.36, -2.8, .3), (.28, 6.4, 1.4), 'mamposteria', .03, ('abajo',))
    M.solidos.append((rect(6.2, -6, 6.5, .4), -HONDO, 1.))
    M.tapa(rect(-2., -6, 6.5, .4), .02, 'ladrillo')
    pared(M, Muro((6.5, -6), (6.5, .4)), -HONDO, 0, [], 'mamposteria')
    M.torno((5., -1.4, 0), [(1., 0), (1., .7), (.95, 1.1), (.7, 1.5), (.3, 1.75), (0, 1.8)], 12, 'barro')
    M.barra((1.6, -2.6, 0), (1.9, -2.5, 2.4), .13, 'madera_vieja', 6)
    M.torno((1.9, -2.5, 2.2), [(.9, 0), (1.4, .6), (1.1, 1.4), (0, 1.9)], 9, 'hoja')
    follaje(M, 1.9, -2.5, 2.9, 1.9, r, 34)
    if not M.det:
        for x in (-1.4, -.6, .3):
            maceta(M, x, -.1, .02, 1.2)


@modelo(9, 8, 'lote', 'pueblo')
def adobe_chica(M, r):
    """Casita de techo a un agua con enramada al frente."""
    p = rect(-4.5, -1.2, 3.3, 4)
    al = cuerpo(M, p, [2.9], [[[P_(2., 1.1, 2.3, marco='moldura'), W_(5.4, 1.1, 1.3, .9, reja='madera')]], [[W_(2.6, h=1.1)]], [[P_(3, h=2.3)]], [[]]], tono=1, zoc='mamposteria', imposta=False, rnd=r)
    agua(M, -4.9, 3.7, -1.7, 4.4, al - .14, al + 1.4)
    for x, s in ((-4.5, -1), (3.3, 1)):
        M.cara([(x, -1.2, al), (x, 4, al), (x, 4, al + 1.4), (x, -1.2, al + .1)], 'muro', (s, 0, 0))
    M.cara([(-4.5, 4, al), (3.3, 4, al), (3.3, 4, al + 1.4), (-4.5, 4, al + 1.4)], 'muro', (0, 1, 0))
    for x in (-4.3, -.6, 3.1):
        pie(M, x, -3.8, 2.4, .13, 'madera_vieja', False)
    n = 13 if not M.det else 4
    for k in range(n):
        M.caja(SUELTO, (-4.5 + 7.8 * k / (n - 1), -2.6, 2.46), (.1 if not M.det else .5, 2.9, .08), 'madera_vieja')
    follaje(M, 2., -3., 2.6, 1.1, r, 18)
    follaje(M, -3., -2.6, 2.55, .9, r, 14)
    M.tapa(rect(-4.5, -4, 3.3, -1.2), .02, 'ladrillo')
    pared(M, Muro((-4.5, -4), (3.3, -4)), -HONDO, .02, [], 'mamposteria')


@modelo(18, 9, 'unico')
def tianguis(M, r):
    """Techumbre del mercado sobre pilares, con sus puestos de fruta abajo."""
    for x in (-8.4, -4.2, 0, 4.2, 8.4):
        for y in (-3.9, 3.9):
            M.caja(SUELTO, (x, y, 1.7), (.5, .5, 3.4), 'ladrillo', .03, ('abajo',))
            M.solidos.append((rect(x - .25, y - .25, x + .25, y + .25), 0, 3.4))
    for y in (-3.9, 3.9):
        M.caja(SUELTO, (0, y, 3.5), (17.6, .24, .26), 'madera', .02)
    cuatro_aguas(M, -8.7, 8.7, -4.2, 4.2, 3.6, 2.2, .5)
    M.caja(SUELTO, (0, 0, -.45), (18, 9, .95), 'cantera', .03, ('abajo',))
    M.solidos.append((rect(-9, -4.5, 9, 4.5), -1.5, .03))
    for x in (-6.3, -2.1, 2.1, 6.3):
        for y in (-1.6, 1.6):
            M.caja(SUELTO, (x, y, .5), (2.8, 1.3, .9), 'madera_vieja', .02, ('abajo',))
            M.solidos.append((rect(x - 1.4, y - .65, x + 1.4, y + .65), 0, 1.))
            if M.det < 2:
                for k in range(4):
                    M.caja(SUELTO, (x - 1.02 + .68 * k, y - (.1 if y < 0 else -.1), 1.05), (.6, 1.1, .22), ('fruta', 'hoja', 'barro', 'lona')[(k + int(x)) % 4], .06 if not M.det else 0)


@modelo(40, 32, 'unico')
def hacienda(M, r):
    """Casco de hacienda: portal de nueve arcos, patio con fuente, capilla al lado y chacuaco de ladrillo."""
    w, y0, y1 = 14., -16., 12.
    x0, x1 = -20., 8.
    g = 3.4
    # Crujía del frente con su portal
    p = rect(x0, y0, x1, y0 + 10)
    d = rect(x0, y0 + g, x1, y0 + 10)
    us = [28 * (j + .5) / 9 for j in range(9)]
    al = cuerpo(M, d, [5.2], [[[P_(u, 2.4, 3.8, t='porton', arco='medio', clave=True) if j == 4 else (P_(u, 1.3, 2.9) if j % 2 else R_(u, 1.25, 2.4)) for j, u in enumerate(us)]], [[W_(3.2, reja=True)]], [[P_(14, 2.4, 3.6, t='arcada', arco='medio')] + [P_(u) for u in (4, 9, 19, 24)]], [[W_(3.2, reja=True)]]], zoc='cantera', rnd=r)
    arcada(M, p, (0,), 5.2, g, 'cantera', (9,), 2.4, False, 'medio', .55)
    piso_portal(M, rect(x0, y0, x1, y0 + g))
    M.tapa(rect(x0, y0, x1, y0 + g), 5.1, 'madera_vieja', False, ao=[.5] * 4)
    for x in (x0, x1):
        m = Muro((x, y0 + g), (x, y0)) if x < x1 else Muro((x, y0), (x, y0 + g))
        pared(M, m, 0, 5.2, [], 'muro')
        pared(M, m, -HONDO, 0, [], 'mamposteria')
    m = Muro(p[0], p[1])
    azotea(M, p, al - .05)
    cornisa(M, p, al, 'rica', 'cantera', cerrado=True)
    pretil(M, [p[1], p[2], p[3], p[0]], al, .8)
    forma(M, m, al, [(0, .8), (9.6, .8), (10.4, 1.5), (12., 2.), (14., 3.), (16., 2.), (17.6, 1.5), (18.4, .8), (28, .8)], 'muro', .4, 'cantera')
    for x in (x0 + .5, x1 - .5):
        pinaculo(M, (x, y0 + .4, al + .8), 1.1)
    # Alas de teja alrededor del patio
    for a, b in ((x0, x0 + 6.4), (x1 - 6.4, x1)):
        q = rect(a, y0 + 10, b, y1)
        z = cuerpo(M, q, [4.2], ['nada', [[P_(u, 1.2, 2.6) for u in centros(1, 17, 4)]], [[W_(3.2)]], [[P_(u, 1.2, 2.6) for u in centros(1, 17, 4)]]], zoc='mamposteria', imposta=False, rnd=r)
        dos_aguas_y(M, a, b, y0 + 10, y1, z, 1.7, .5)
    q = rect(x0 + 6.4, y1 - 6, x1 - 6.4, y1)
    z = cuerpo(M, q, [4.2], [[[P_(u, 1.3, 2.7) for u in centros(.8, 14.4, 4)]], 'nada', [[P_(4, 2.4, 3., t='porton'), W_(10)]], 'nada'], zoc='mamposteria', imposta=False, rnd=r)
    dos_aguas(M, x0 + 6.4, x1 - 6.4, y1 - 6, y1, z, 1.7, .5, .1)
    M.tapa(rect(x0 + 6.4, y0 + 10, x1 - 6.4, y1 - 6), .02, 'cantera')
    M.torno((-6, 0, 0), [(2.2, 0), (2.3, .6), (2.1, .7), (2., .5), (0, .48)], 16, 'cantera')
    M.torno((-6, 0, .48), [(.35, 0), (.25, .9), (1., 1.1), (1., 1.25), (.2, 1.3), (.2, 1.8), (0, 2.)], 12, 'cantera')
    # Capilla de la hacienda
    c = rect(10., y0 + 3, 17., 6)
    z = cuerpo(M, c, [6.2], [[[P_(3.5, 1.9, 3.5, t='porton', arco='medio', jamba=.32, clave=True), V(u=3.5, w=1., z=4.4, h=1., t='ventana', arco='medio', marco='cantera', jamba=.14)]], [[W_(u, .9, 1.6, 3.2, arco='medio', marco='cantera') for u in centros(2, 17, 3)]], [], [[W_(u, .9, 1.6, 3.2, arco='medio', marco='cantera') for u in centros(2, 17, 3)]]], tono=1, rnd=r)
    dos_aguas_y(M, 10., 17., y0 + 3.4, 6, z, 1.8)
    mc = Muro(c[0], c[1])
    cornisa(M, c, z, 'sencilla', 'cantera', cerrado=True)
    forma(M, mc, z, campana(7, 3.6, .7), 'muro', .5, 'cantera')
    cruz(M, mc.p(3.5, -.25, z + 3.6), 1.1)
    # Barda y zaguán entre la casa y la capilla
    M.caja(SUELTO, (9., y0 + 3.3, 1.5), (2., .5, 3.), 'muro', .03, ('abajo',))
    M.solidos.append((rect(8., y0 + 3, 10., y0 + 3.6), 0, 3.))
    # Chacuaco
    M.torno((14., 11., 0), [(2., 0), (2., 1.6), (1.6, 1.8), (1.05, 17.), (1.35, 17.3), (1.35, 18.), (.8, 18.2)], 16, 'ladrillo')
    M.solidos.append((rect(12.6, 9.6, 15.4, 12.4), -HONDO, 17.))


@modelo(22, 11, 'unico')
def troje(M, r):
    """Troje de piedra con techo de teja y portones para las carretas."""
    p = rect(-11, -5.5, 11, 5.5)
    al = cuerpo(M, p, [5.], [[[P_(4, 3., 3.8, t='porton', arco='rebajado'), P_(11, 3., 3.8, t='porton', arco='rebajado'), P_(18, 3., 3.8, t='porton', arco='rebajado')]], [[W_(5.5, .9, .9, 3.2)]], [[W_(u, .9, .9, 3.2) for u in centros(1, 21, 5)]], [[W_(5.5, .9, .9, 3.2)]]], mat='mamposteria', zoc=None, imposta=False, rnd=r)
    dos_aguas(M, -11, 11, -5.5, 5.5, al, 3., .7, .4, 'mamposteria')
    if M.det < 2:
        for x in (-7.5, 0, 7.5):
            M.caja(SUELTO, (x + 2.6, -6.2, .45), (1.2, .8, .9), 'fruta', .05, ('abajo',))


if __name__ == '__main__':
    bc.main()
