"""Casas, patios y cancha de La Cañada, con las piezas y el formato de tools/build_urbanas.py.

Uso: blender --background --factory-startup --python tools/build_canada.py -- <carpeta> [modelo ...]

La carpeta debe traer el catalogo.json de assets/city/urbanas: aquí solo se le agregan estos modelos.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
import build_urbanas as bu  # noqa: E402
from build_urbanas import *  # noqa: E402,F403
from build_urbanas import PISO  # noqa: E402
from colonial_piezas import *  # noqa: E402,F403
from build_modernas import MARCO, rect  # noqa: E402

bu.MODELOS.clear()
modelo = bu.modelo
HONDO = bu.HONDO
H = 2.9
TELAS = ('tela', 'tela_azul', 'tela_ocre', 'alfombra', 'tela_gris')


# ------------------------------------------------------------------ piezas
def ventana(M, mu, u, z, w=1., h=1.3, tipo='marco'):
    """Vano de casa: 'marco' de cantera, 'aluminio' corrida, 'reja' con protección o 'celosia' de block."""
    f = mu.p
    if M.det:
        cristal(M, mu, u - w / 2, u + w / 2, z, z + h, .05)
        return
    PISO[:] = [z - .8, 2.8]
    if tipo == 'celosia':
        M.caja(f, (u, .03, z + h / 2), (w, .08, h), 'concreto', 0, ('atras',))
        n, k = max(2, round(w / .3)), max(2, round(h / .3))
        for i in range(n):
            for j in range(k):
                a, b = u - w / 2 + w * (i + .5) / n, z + h * (j + .5) / k
                M.cara([f(a - .09, .075, b - .09), f(a + .09, .075, b - .09), f(a + .09, .075, b + .09), f(a - .09, .075, b + .09)], 'negro', mu.n3)
        return
    cristal(M, mu, u - w / 2, u + w / 2, z, z + h, .02)
    mat = 'metal' if tipo == 'aluminio' else 'blanco' if tipo == 'reja' else 'cantera'
    g = .07 if tipo == 'aluminio' else .13
    for a, b, l, k in ((u, z + h + g / 2, w + 2 * g, g), (u, z - g / 2, w + 2 * g + .06, g)):
        M.caja(f, (a, .05, b), (l, .1, k), mat, 0, ('atras',))
    for s in (-1, 1):
        M.caja(f, (u + s * (w + g) / 2, .05, z + h / 2), (g, .1, h), mat, 0, ('atras', 'arriba', 'abajo'))
    n = max(1, round(w / .8))
    for k in range(1, n + 1):
        if k < n or tipo != 'aluminio':
            M.caja(f, (u - w / 2 + w * k / (n + (tipo != 'aluminio')), .04, z + h / 2), (.05, .05, h), 'metal' if tipo == 'aluminio' else 'madera', 0, ('atras', 'arriba', 'abajo'))
    if tipo == 'reja':
        for k in range(round(w / .14) + 1):
            a = u - w / 2 + w * k / round(w / .14)
            M.barra(f(a, .16, z - .05), f(a, .16, z + h + .05), .011, 'metal', 3)
        for b in (z, z + h / 2, z + h):
            M.caja(f, (u, .16, b), (w + .1, .03, .04), 'metal', 0)


def volumen(M, x0, y0, x1, y1, z0, n, mat, frente=(), izq=(), der=(), atras=(), zocalo_=None, techo='azotea', pret=.5, alto=H):
    """n pisos. Cada lado: [(u, piso, ancho, alto, antepecho, tipo)]."""
    P = rect(x0, y0, x1, y1)
    z1 = z0 + n * alto
    if z0 < .1:
        base(M, P, 'mamposteria')
    for i, vs in enumerate((frente, der, atras, izq)):
        mu = Muro(P[i], P[(i + 1) % 4])
        M.cara([mu.p(0, 0, z0), mu.p(mu.l, 0, z0), mu.p(mu.l, 0, z1), mu.p(0, 0, z1)], mat, mu.n3, man=[0, 0, .5, .5])
        if zocalo_ and z0 < .1:
            M.caja(mu.p, (mu.l / 2, .015, .55), (mu.l + .03, .05, 1.1), zocalo_, 0, ('atras', 'abajo'))
        for u, k, w, h, a, tipo in vs:
            ventana(M, mu, u, z0 + k * alto + a, w, h, tipo)
    M.tapa(P, z1 + .01, techo)
    if pret:
        pretil(M, P, z1, pret, mat, True, .16, 'cantera')
    M.solidos.append((P, z0, z1))
    return z1


def puerta(M, mu, u, w=1., h=2.25, mat='madera', marco='cantera', z=0., sale=True):
    M.caja(mu.p, (u, .03, z + h / 2), (w, .08, h), mat, 0, ('atras',))
    if marco:
        for s in (-1, 1):
            M.caja(mu.p, (u + s * (w / 2 + .08), .05, z + h / 2), (.16, .12, h), marco, 0, ('atras',))
        M.caja(mu.p, (u, .05, z + h + .09), (w + .4, .14, .18), marco, 0, ('atras',))
    if sale:
        entra(M, mu, u, w + .3)


def cochera(M, mu, u, w=2.7):
    M.caja(mu.p, (u, .02, 1.2), (w, .06, 2.4), 'lamina', 0, ('atras',))
    if not M.det:
        for k in range(8):
            M.caja(mu.p, (u, .06, .2 + .29 * k), (w - .1, .03, .05), 'metal', 0, ('atras',))


def tinaco_g(M, x, y, z, torre=0.):
    if torre and M.det < 2:
        M.caja(MARCO, (x, y, z + torre / 2), (1.15, 1.15, torre), 'ladrillo', 0, ('abajo',))
    M.torno((x, y, z + torre), [(.52, 0), (.55, .08), (.55, 1.), (.4, 1.2), (.16, 1.27), (0, 1.28)], 12, 'negro')


def tendedero(M, x0, x1, y, z, r):
    """Dos postes, un lazo y la ropa del día."""
    if M.det == 2:
        return
    for x in (x0, x1):
        M.barra((x, y, z), (x, y, z + 1.95), .035, 'metal', 4)
    if not M.det:
        M.barra((x0, y, z + 1.85), (x1, y, z + 1.85), .008, 'metal', 3)
    x = x0 + .2
    while x < x1 - .5:
        w, h = r.uniform(.35, .95), r.uniform(.5, 1.2)
        w = min(w, x1 - x - .1)
        mat = r.choice(TELAS)
        for s in (1, -1):
            M.cara([(x, y, z + 1.84 - h), (x + w, y, z + 1.84 - h * r.uniform(.92, 1.)), (x + w, y, z + 1.84), (x, y, z + 1.84)], mat, (0, s, 0))
        x += w + r.uniform(.08, .5)


def lamina_g(M, x0, y0, x1, y1, z0, z1, postes=True, mat='lamina', suelo=0.):
    """Techito de una agua: z0 en y0 y z1 en y1."""
    M.cara([(x0, y0, z0 + .05), (x1, y0, z0 + .05), (x1, y1, z1 + .05), (x0, y1, z1 + .05)], mat, (0, -(z1 - z0), y1 - y0))
    M.cara([(x0, y0, z0), (x1, y0, z0), (x1, y1, z1), (x0, y1, z1)], 'metal', (0, z1 - z0, y0 - y1), ao=[.5] * 4)
    if postes and M.det < 2:
        for x in (x0 + .15, x1 - .15):
            M.caja(MARCO, (x, y0 + .15, (suelo + z0) / 2), (.1, .1, z0 - suelo), 'metal', 0, ('abajo', 'arriba'))


def varillas(M, P, z, h=.9):
    """Castillos con la varilla de fuera: el piso que se hará algún día."""
    if M.det:
        return
    for x, y in P:
        M.caja(MARCO, (x, y, z + .2), (.22, .22, .5), 'concreto', 0, ('abajo',))
        for a, b in ((-.06, -.06), (.06, -.06), (.06, .06), (-.06, .06)):
            M.barra((x + a, y + b, z + .4), (x + a * 1.4, y + b * 1.4, z + .4 + h), .012, 'cobre', 3)


def antena(M, x, y, z):
    if M.det:
        return
    M.barra((x, y, z), (x, y, z + 2.4), .025, 'metal', 4)
    for k in range(5):
        l = .55 - .07 * k
        M.barra((x - l, y, z + 1.5 + .2 * k), (x + l, y, z + 1.5 + .2 * k), .01, 'metal', 3)


def plato(M, x, y, z):
    if M.det < 2:
        M.barra((x, y, z), (x, y, z + .7), .04, 'metal', 4)
        M.caja(MARCO, (x, y - .12, z + .95), (.75, .08, .6), 'tela_gris', .1)


def macetas(M, x0, x1, y, z, n, k=1.2):
    if not M.det:
        for i in range(n):
            maceta(M, x0 + (x1 - x0) * (i + .5) / n, y, z, k)


def bugambilia(M, mu, u, z, w, h, r):
    """Enredadera pegada al muro."""
    for k in range(3 if not M.det else 1):
        c = mu.p(u + r.uniform(-w, w) * .3, .25, z + h * (k + .5) / 3)
        bc.follaje(M, c.x, c.y, c.z, w * .55, r, 16)


def mural(M, mu, z0, z1, tema=0):
    """Pintura sobre una barda ciega: cerros, sol, franjas y agaves de colores."""
    f = lambda u, z, o=.03: mu.p(u, o, z)
    L, A = mu.l, z1 - z0
    e = .25
    cara = lambda Q, mat, o: M.cara([f(e + (L - 2 * e) * a, z0 + A * b, o) for a, b in Q], mat, mu.n3)
    cara([(0, 0), (1, 0), (1, 1), (0, 1)], 'tela_azul' if tema == 0 else 'segunda', .02)
    n = 16 if not M.det else 8
    asp = (L - 2 * e) / A
    sol = lambda R, cx, cy: [(cx + R * math.cos(TAU * i / n) / asp, cy + R * math.sin(TAU * i / n)) for i in range(n)]
    if tema == 0:
        cara(sol(.24, .68, .66), 'tela_ocre', .03)
        cara(sol(.17, .68, .66), 'acento', .035)
        cara([(0, 0), (.62, 0), (.34, .62)], 'teja', .04)
        cara([(.3, 0), (1, 0), (1, .3), (.74, .5)], 'alfombra', .045)
        cara([(0, 0), (1, 0), (1, .13), (.5, .2), (0, .1)], 'verde', .05)
    else:
        for k, mat in enumerate(('acento', 'blanco', 'teja', 'tela_azul')):
            cara([(0, .12 * k), (1, .12 * k + .16), (1, .12 * k + .28), (0, .12 * k + .12)], mat, .03)
        cara(sol(.2, .3, .74), 'blanco', .035)
        cara(sol(.13, .3, .74), 'tela_azul', .04)
        cara(sol(.06, .3, .74), 'negro', .045)
        for k in range(5):
            a = .5 + .09 * k
            cara([(a, .5), (a + .05, .5), (a + (k - 2) * .05 + .02, .92 - abs(k - 2) * .08)], 'verde', .04)


def escalera(M, x0, x1, y0, y1, z0, z1, mat='concreto'):
    """Escalera maciza que sube de x0 a x1."""
    n = 15 if not M.det else 5
    for k in range(n):
        t = (k + .5) / n
        M.caja(MARCO, (x0 + (x1 - x0) * t, (y0 + y1) / 2, z0 + (z1 - z0) * t / 2), (abs(x1 - x0) / n, y1 - y0, (z1 - z0) * (t + .5 / n)), mat, 0, ('abajo',))


def balcon_g(M, mu, u0, u1, z, sal=.8, tipo='fierro'):
    volado(M, mu, u0, u1, z, sal, tipo, 'cantera', .14)


def copa(M, x, y, z, q, r):
    """Copa de árbol: centro macizo y hojas alrededor."""
    M.torno((x, y, z - q * .35), [(q * .5, 0), (q * .74, q * .3), (q * .62, q * .72), (q * .3, q * .98), (0, q * 1.02)], 9, 'hoja')
    if not M.det:
        bc.follaje(M, x, y, z, q, r, 34)


# ------------------------------------------------------------------ casas
@modelo(8.4, 8.2, 'canada', 'canada_calle')
def g_tienda(M, r):
    """Tiendita en la planta baja y casa atrás, con terraza techada de lámina."""
    a = volumen(M, -4.2, -4.1, 4.2, 4.1, 0, 1, 'muro', der=[(2, 0, 1., 1.2, 1., 'reja')], izq=[(6, 0, 1., 1.2, 1., 'reja')], zocalo_='acento', alto=3.3)
    mu = Muro((-4.2, -4.1), (4.2, -4.1))
    comercio(M, mu, .5, 5.4, 3.1, r, 'toldo', .35)
    puerta(M, mu, 7.1, 1., 2.3, 'metal')
    b = volumen(M, -4.2, -.6, 1.8, 4.1, a, 1, 'segunda', [(1.4, 0, 1.4, 1.3, .9, 'aluminio'), (4.4, 0, 1., 2.1, .1, 'aluminio')], izq=[(2.4, 0, 1., 1.2, 1., 'marco')])
    lamina_g(M, 1.8, -1.2, 4.3, 4.1, a + 2.1, a + 2.7, suelo=a)
    tendedero(M, -3.8, 1.2, -2.2, a, r)
    tinaco_g(M, .6, 3., b, .7)
    macetas(M, 1.6, 4., -3.6, a, 4)


@modelo(9, 8, 'canada', 'canada_calle')
def g_portalito(M, r):
    """Una planta de teja a cuatro aguas con portalito de postes."""
    P = rect(-4.5, -2.2, 4.5, 4)
    volumen(M, -4.5, -2.2, 4.5, 4, 0, 1, 'muro', [(1.6, 0, 1.1, 1.4, .9, 'marco'), (7.4, 0, 1.1, 1.4, .9, 'marco')], [(3, 0, 1., 1.2, 1., 'marco')], [(3, 0, 1., 1.2, 1., 'marco')], zocalo_='segunda', pret=0, alto=3.1)
    puerta(M, Muro(P[0], P[1]), 4.5, 1.1)
    cuatro_aguas(M, -4.5, 4.5, -2.2, 4, 3.1, 1.7, .4)
    piso = rect(-4.5, -4, 4.5, -2.2)
    base(M, piso, 'mamposteria')
    M.tapa(piso, .02, 'piso')
    for k in range(4):
        x = -4.3 + 8.6 * k / 3
        M.caja(MARCO, (x, -3.8, 1.2), (.15, .15, 2.4), 'madera', 0, ('abajo',))
        M.solidos.append((rect(x - .1, -3.9, x + .1, -3.7), 0, 2.4))
    M.cara([(-4.9, -4.3, 2.35), (4.9, -4.3, 2.35), (4.9, -2.2, 3.05), (-4.9, -2.2, 3.05)], 'teja', (0, -.7, 2.1))
    M.cara([(-4.9, -4.3, 2.28), (4.9, -4.3, 2.28), (4.9, -2.2, 2.98), (-4.9, -2.2, 2.98)], 'madera', (0, .7, -2.1), ao=[.5] * 4)
    macetas(M, -3.9, -1.2, -3.4, .02, 3)
    macetas(M, 1.6, 4., -3.4, .02, 3)


@modelo(7.2, 9, 'canada', 'canada_calle')
def g_hastial(M, r):
    """Dos pisos con el techo de teja de frente a la calle y balcón corrido de madera."""
    x, y0, y1 = 3.6, -3.6, 4.5
    volumen(M, -x, y0, x, y1, 0, 2, 'muro', [(1.4, 0, 1., 1.4, .9, 'marco'), (1.6, 1, 1., 2.1, .1, 'marco'), (5.6, 1, 1., 2.1, .1, 'marco')], [(2.4, 1, 1., 1.3, .9, 'marco')], [(5., 1, 1., 1.3, .9, 'marco'), (2., 0, 1., 1.3, .9, 'marco')], zocalo_='mamposteria', pret=0)
    m = Muro((-x, y0), (x, y0))
    puerta(M, m, 5., 1.1)
    z = 2 * H
    for sg in (-1, 1):
        M.cara([(sg * (x + .45), y0 - 1., z - .25), (sg * (x + .45), y1 + .3, z - .25), (0, y1 + .3, z + 1.75), (0, y0 - 1., z + 1.75)], 'teja', (sg * 2., 0, 4.05))
        M.cara([(sg * (x + .45), y0 - 1., z - .33), (sg * (x + .45), y1 + .3, z - .33), (0, y1 + .3, z + 1.67), (0, y0 - 1., z + 1.67)], 'madera', (-sg * 2., 0, -4.05), ao=[.5] * 4)
    for y, s in ((y0, -1), (y1, 1)):
        M.cara([(-x, y, z), (x, y, z), (0, y, z + 1.65)], 'segunda', (0, s, 0))
    if M.det < 2:
        galeria(M, m, .1, 7.1, H + .05, 2.4, .95, False)


@modelo(7.6, 7.8, 'canada')
def g_azotea(M, r):
    """Dos pisos y azotea vivida: cuarto de lavado, tendedero, tinaco y varillas."""
    z = volumen(M, -3.8, -3.9, 3.8, 3.9, 0, 2, 'muro', [(1.9, 0, 1.6, 1.2, 1., 'reja'), (2.1, 1, 2.2, 1.3, .9, 'aluminio'), (6., 1, 1., 2.1, .1, 'aluminio')], [(2., 0, .9, .8, 1.5, 'celosia'), (5.5, 1, 1.4, 1.2, 1., 'aluminio')], [(3., 1, 1.4, 1.2, 1., 'aluminio')], [(4, 1, 1.6, 1.2, 1., 'aluminio')], 'acento')
    mu = Muro((-3.8, -3.9), (3.8, -3.9))
    puerta(M, mu, 5.9, 1.05, 2.3, 'metal', None)
    balcon_g(M, mu, 4.9, 7.2, H)
    volumen(M, .8, .8, 3.8, 3.9, z, 1, 'segunda', [(1.5, 0, 1., 2., .05, 'aluminio')], pret=0, alto=2.4)
    lamina_g(M, -1.6, .2, .8, 3.8, z + 2., z + 2.3, suelo=z)
    tendedero(M, -3.4, .6, -1.6, z, r)
    tinaco_g(M, 2.6, 2.7, z + 2.4)
    varillas(M, [(-3.6, -3.7), (3.6, -3.7), (-3.6, 3.7)], z)
    antena(M, 1.2, 3.4, z + 2.4)


@modelo(6.4, 7.6, 'canada', 'canada_calle')
def g_mirador(M, r):
    """Cuatro niveles angostos que se van remetiendo, con pérgola arriba."""
    a = volumen(M, -3.2, -3.8, 3.2, 3.8, 0, 2, 'muro', [(1.6, 0, 1.2, 1.4, .9, 'marco'), (1.8, 1, 1., 2.1, .1, 'marco'), (4.6, 1, 1., 2.1, .1, 'marco')], [(3, 1, 1., 1.3, .9, 'marco'), (5.8, 0, 1., 1.3, .9, 'marco')], [(4, 1, 1., 1.3, .9, 'marco')], [(2.4, 1, 1., 1.3, .9, 'marco')], 'segunda')
    mu = Muro((-3.2, -3.8), (3.2, -3.8))
    puerta(M, mu, 4.8, 1.05)
    balcon_g(M, mu, .9, 5.6, H)
    b = volumen(M, -3.2, -2., 3.2, 3.8, a, 1, 'muro', [(1.6, 0, 2., 2.1, .1, 'aluminio'), (4.8, 0, 1., 1.3, .9, 'marco')], [(3, 0, 1.4, 1.2, 1., 'marco')], [(2, 0, 1., 1.2, 1., 'marco')])
    volumen(M, .2, .4, 3.2, 3.8, b, 1, 'acento', [(1.5, 0, 1., 2., .1, 'aluminio')], alto=2.6, pret=.3)
    if M.det < 2:
        for x in (-2.9, .1):
            M.caja(MARCO, (x, -1.6, b + 1.15), (.1, .1, 2.3), 'duela', 0, ('abajo',))
        for k in range(7 if not M.det else 3):
            M.caja(MARCO, (-2.9 + 3. * k / (6 if not M.det else 2), .8, b + 2.36), (.09 if not M.det else .3, 5., .12), 'duela')
    macetas(M, -2.8, 2.8, -3.4, a, 6)
    macetas(M, -2.8, 2.6, -1.7, b, 4)


@modelo(11, 9.6, 'canada', 'canada_calle')
def g_patio(M, r):
    """Casa en escuadra alrededor de un patio con portón, árbol y bugambilia."""
    volumen(M, -5.5, -4.8, -1.3, 4.8, 0, 2, 'muro', [(2.1, 0, 1.4, 1.4, .9, 'marco'), (2.1, 1, 1., 2.1, .1, 'marco')], [(4., 1, 1., 1.3, .9, 'marco')], [(3, 0, 1., 2.1, .1, 'marco'), (3, 1, 1., 1.3, .9, 'marco'), (6.5, 1, 1., 1.3, .9, 'marco')], zocalo_='acento', pret=0)
    cuatro_aguas(M, -5.5, -1.3, -4.8, 4.8, 2 * H, 1.2, .35)
    balcon_g(M, Muro((-5.5, -4.8), (-1.3, -4.8)), 1.1, 3.1, H)
    volumen(M, -1.3, 1.4, 5.5, 4.8, 0, 1, 'segunda', [(1.6, 0, 1., 2.2, .02, 'marco'), (4.4, 0, 1.6, 1.3, .9, 'marco')], alto=3.)
    base(M, rect(-1.3, -4.8, 5.5, 1.4), 'mamposteria')
    M.tapa(rect(-1.3, -4.8, 5.5, 1.4), .02, 'piso')
    for x0, x1 in ((-1.3, .5), (3., 5.5)):
        M.caja(MARCO, ((x0 + x1) / 2, -4.68, 1.1), (x1 - x0, .24, 2.2), 'muro', 0, ('abajo',))
        M.caja(MARCO, ((x0 + x1) / 2, -4.68, 2.26), (x1 - x0, .4, .12), 'teja', 0)
        M.solidos.append((rect(x0, -4.8, x1, -4.56), 0, 2.2))
    M.caja(MARCO, (5.38, -1.7, 1.1), (.24, 6.2, 2.2), 'muro', 0, ('abajo',))
    M.solidos.append((rect(5.26, -4.8, 5.5, 1.4), 0, 2.2))
    entra(M, Muro((-5.5, -4.8), (5.5, -4.8)), 7.2, 2.2)
    if M.det < 2:
        M.barra((3.4, -1.4, 0), (3.6, -1.3, 3.), .14, 'madera', 6)
    copa(M, 3.6, -1.3, 3.9, 2.1, r)
    macetas(M, -.8, 2.2, 1., .02, 4)


@modelo(9, 7.4, 'canada')
def g_mural(M, r):
    """Tres pisos con las bardas ciegas pintadas de mural."""
    z = volumen(M, -4.5, -3.7, 1.7, 3.7, 0, 3, 'blanco', [(1.6, 0, 1.4, 1.3, .9, 'reja')] + [(u, k, 1.2, 1.4, .8, 'aluminio') for k in (1, 2) for u in (1.6, 4.6)], atras=[(2, 1, 1.2, 1.2, 1., 'aluminio'), (4, 2, 1.2, 1.2, 1., 'aluminio')], zocalo_='acento')
    P = rect(-4.5, -3.7, 1.7, 3.7)
    mural(M, Muro(P[1], P[2]), 3.4, z - .3, 0)
    mural(M, Muro(P[3], P[0]), 1.4, z - .3, 1)
    mu = Muro(P[0], P[1])
    puerta(M, mu, 4.7, 1.05, 2.3, 'metal')
    b = volumen(M, 1.7, -2.7, 4.5, 3.7, 0, 1, 'segunda', alto=3.)
    cochera(M, Muro((1.7, -2.7), (4.5, -2.7)), 1.4, 2.3)
    tendedero(M, 2., 4.2, 1.4, b, r)
    tinaco_g(M, -3.4, 2.6, z, .6)
    tinaco_g(M, -1.9, 2.6, z, .6)
    lamina_g(M, -1., -.4, 1.6, 3.6, z + 2., z + 2.4, suelo=z)


@modelo(8, 7.6, 'canada')
def g_obra(M, r):
    """Casa a medio terminar: abajo pintada, arriba el tabique pelón y la varilla."""
    a = volumen(M, -4, -3.8, 4, 3.8, 0, 1, 'muro', [(1.6, 0, 1.4, 1.3, .9, 'reja')], [(4, 0, 1., 1.2, 1., 'reja')], zocalo_='segunda', pret=0, alto=3.)
    mu = Muro((-4, -3.8), (4, -3.8))
    puerta(M, mu, 3.6, 1., 2.3, 'metal', None)
    cochera(M, mu, 6.3, 2.6)
    M.caja(MARCO, (0, 0, a + .1), (8.2, 7.8, .24), 'concreto')
    b = volumen(M, -4, -2.4, 1.6, 3.8, a + .2, 1, 'ladrillo', [(1.4, 0, 1.4, 1.3, .9, 'aluminio'), (4.2, 0, 1., 2.1, .05, 'aluminio')], [(3, 0, 1.2, 1.2, 1., 'aluminio')], [(4, 0, 1., 1., 1.1, 'celosia')], pret=0)
    if not M.det:
        for x in (-3.9, -1.2, 1.5):
            M.caja(MARCO, (x, -2.42, a + 1.65), (.24, .1, 2.9), 'concreto', 0, ('atras',))
        M.caja(MARCO, (-1.2, -2.42, b - .12), (5.6, .1, .24), 'concreto', 0)
    varillas(M, [(-3.8, -2.2), (1.4, -2.2), (1.4, 3.6), (-3.8, 3.6)], b)
    varillas(M, [(3.8, -3.6), (3.8, 3.6)], a + .2, 1.2)
    lamina_g(M, 1.6, -.4, 4.1, 3.8, a + 2.3, a + 2.8, suelo=a + .2)
    tinaco_g(M, -2.6, 2.4, b, 0)
    macetas(M, -3.6, 1., -3.3, a + .22, 4)
    if not M.det:
        for k in range(3):
            M.caja(MARCO, (3.2, -2.6 + .1 * k, a + .36 + .22 * k), (1.1 - .2 * k, .5, .2), 'ladrillo')


@modelo(8.4, 8.2, 'canada', 'canada_calle')
def g_curva(M, r):
    """Esquina redonda con franjas, de los años cuarenta."""
    n = 7 if not M.det else 3
    R = 3.
    arco = [(4.2 - R + R * math.sin(math.pi / 2 * k / n), -4.1 + R - R * math.cos(math.pi / 2 * k / n)) for k in range(n + 1)]
    P = [(-4.2, -4.1)] + arco + [(4.2, 4.1), (-4.2, 4.1)]
    base(M, P, 'mamposteria')
    z = 6.2
    for i in range(len(P)):
        mu = Muro(P[i], P[(i + 1) % len(P)])
        curvo = 0 < i <= n
        M.cara([mu.p(0, 0, 0), mu.p(mu.l, 0, 0), mu.p(mu.l, 0, z), mu.p(0, 0, z)], 'muro', mu.n3)
        if i <= n + 1:
            for b, g in ((2.95, .16), (3.35, .1), (5.55, .16), (.45, .9)):
                M.caja(mu.p, (mu.l / 2, .05, b), (mu.l + .05, .12, g), 'blanco' if g < .5 else 'segunda', 0, ('atras',))
        if curvo:
            PISO[:] = [3.2, 2.9]
            cristal(M, mu, .0, mu.l, 4.1, 5.35, .03)
    f = Muro(P[0], P[1])
    ventana(M, f, 1.5, 4.1, 2., 1.25, 'aluminio')
    ventana(M, f, 1.5, 1.1, 1.6, 1.3, 'reja')
    puerta(M, f, 4., 1.1, 2.3)
    q = Muro(P[n + 1], P[n + 2])
    for u in (1.6, 3.9):
        ventana(M, q, u, 4.1, 1.3, 1.25, 'aluminio')
        ventana(M, q, u, 1.1, 1.3, 1.25, 'reja')
    M.tapa(P, z + .01, 'azotea')
    pretil(M, P, z, .7, 'muro', True, .18, 'blanco')
    M.solidos.append((P, 0, z))
    volumen(M, -4.2, .8, -1., 4.1, z, 1, 'segunda', [(1.6, 0, 1., 2., .05, 'aluminio')], alto=2.5, pret=.2)
    tendedero(M, -.6, 3.6, 2.6, z, r)
    antena(M, -3.6, 3.6, z + 2.5)


@modelo(8.2, 10.4, 'canada')
def g_terrazas(M, r):
    """Tres cuerpos blancos en escalón, cada techo es la terraza del de atrás."""
    a = volumen(M, -4.1, -5.2, 4.1, 5.2, 0, 1, 'blanco', [(2., 0, 1.8, 1.3, .9, 'marco')], [(4, 0, 1., 1.2, 1., 'marco'), (8, 0, 1., 1.2, 1., 'marco')], [(4, 0, 1., 1.2, 1., 'marco')], zocalo_='tela_azul', alto=3.)
    mu = Muro((-4.1, -5.2), (4.1, -5.2))
    puerta(M, mu, 5.8, 1.1, 2.3, 'tela_azul')
    b = volumen(M, -4.1, -1.8, 4.1, 5.2, a, 1, 'blanco', [(1.6, 0, 1.2, 2.1, .08, 'marco'), (4.4, 0, 1.2, 2.1, .08, 'marco'), (6.9, 0, 1., 1.2, .9, 'marco')], [(4, 0, 1., 1.2, 1., 'marco')], [(4, 0, 1., 1.2, 1., 'marco')])
    volumen(M, -4.1, 1.6, 1., 5.2, b, 1, 'muro', [(1.5, 0, 1., 2.1, .08, 'marco'), (3.8, 0, 1., 1.2, .9, 'marco')])
    if M.det < 2:
        for x in (-3.8, 3.8):
            M.caja(MARCO, (x, -4.8, a + 1.2), (.11, .11, 2.4), 'duela', 0, ('abajo',))
        for k in range(8 if not M.det else 3):
            M.caja(MARCO, (-3.8 + 7.6 * k / (7 if not M.det else 2), -3.3, a + 2.45), (.09 if not M.det else .3, 3.4, .12), 'duela')
    bc.follaje(M, -3., -3.4, a + 2.7, 1.2, r, 20)
    macetas(M, -3.6, 3.6, -4.7, a, 6)
    macetas(M, -3.6, 3.6, -1.4, b, 5)
    tinaco_g(M, 2.8, 4., b, .5)


@modelo(7, 6.6, 'canada')
def g_lamina(M, r):
    """Casita baja con techo de lámina de una agua y cocina de humo."""
    P = rect(-3.5, -1.8, 2.3, 3.3)
    volumen(M, -3.5, -1.8, 2.3, 3.3, 0, 1, 'segunda', [(1.4, 0, 1., 1.2, .9, 'marco')], [(2.5, 0, .9, 1., 1., 'celosia')], pret=0, zocalo_='muro', alto=2.6)
    puerta(M, Muro(P[0], P[1]), 3.7, 1., 2.15)
    M.cara([(-3.9, -2.4, 2.6), (2.7, -2.4, 2.6), (2.7, 3.7, 3.7), (-3.9, 3.7, 3.7)], 'lamina', (0, -1.1, 6.1))
    M.cara([(-3.9, -2.4, 2.55), (2.7, -2.4, 2.55), (2.7, 3.7, 3.65), (-3.9, 3.7, 3.65)], 'metal', (0, 1.1, -6.1), ao=[.5] * 4)
    for x, s in ((-3.5, -1), (2.3, 1)):
        M.cara([(x, -1.8, 2.6), (x, 3.3, 2.6), (x, 3.3, 3.6)], 'segunda', (s, 0, 0))
    M.cara([(-3.5, 3.3, 2.6), (2.3, 3.3, 2.6), (2.3, 3.3, 3.6), (-3.5, 3.3, 3.6)], 'segunda', (0, 1, 0))
    base(M, rect(-3.5, -3.3, 3.5, -1.8), 'concreto')
    M.tapa(rect(-3.5, -3.3, 3.5, -1.8), .02, 'concreto')
    lamina_g(M, 2.3, -.6, 3.6, 3., 2., 2.2, suelo=0)
    tendedero(M, -3.3, 1.4, -2.9, .02, r)
    tinaco_g(M, 3., 2.4, 0, 1.3)
    macetas(M, -3.2, -.8, -2.1, .02, 3)


@modelo(15, 9.4, 'canada', 'canada_calle')
def g_vecindad(M, r):
    """Vecindad de dos pisos con corredores de herrería, escalera al centro y puertas de colores."""
    w = 7.5
    d = rect(-w, -2.7, w, 4.7)
    us = [1.6, 4.4, 10.6, 13.4]
    z = volumen(M, -w, -2.7, w, 4.7, 0, 2, 'muro', [(u + 1.25, k, .8, 1.1, 1., 'marco') for u in us for k in (0, 1)], [(3.7, 1, 1., 1.2, 1., 'marco')], [(u, k, 1., 1., 1.2, 'marco') for u in us for k in (0, 1)], [(3.7, 1, 1., 1.2, 1., 'marco')], 'acento')
    mu = Muro(d[0], d[1])
    for k in (0, 1):
        for i, u in enumerate(us):
            puerta(M, mu, u - .2, .95, 2.15, ('verde', 'tela_azul', 'madera', 'alfombra')[(i + k) % 4], 'cantera', k * H + .04, False)
    entra(M, mu, 4.2, 1.3)
    piso = rect(-w, -4.7, w, -2.7)
    base(M, piso, 'mamposteria')
    M.tapa(piso, .02, 'piso')
    M.caja(mu.p, (w, .95, H - .08), (15, 1.9, .18), 'concreto', 0, ('atras',))
    antepecho(M, mu, .05, 14.95, H, 1.85, 'fierro')
    for k in range(6):
        u = .2 + 14.6 * k / 5
        M.caja(mu.p, (u, 1.75, H), (.16, .16, 2 * H), 'madera' if not M.det else 'metal', 0, ('abajo',))
        c = mu.p(u, 1.75, 0)
        M.solidos.append((rect(c.x - .1, c.y - .1, c.x + .1, c.y + .1), 0, 2 * H))
    M.caja(mu.p, (w, 1., 2 * H + .1), (15.4, 2.3, .14), 'teja', 0, ('atras',))
    escalera(M, -1.6, 1.6, -4.6, -3.6, 0, H)
    for x in (-5.5, -4., 4.6, 6.):
        tinaco_g(M, x, 3.4, z)
    tendedero(M, -6.6, -1., .6, z, r)
    tendedero(M, 1., 6.8, .2, z, r)
    macetas(M, -7., -2.4, -4.3, H + .02, 5)
    macetas(M, 2.4, 7., -4.3, H + .02, 5)


# ------------------------------------------------------------------ hileras
def casa_t(M, r, x0, x1, n, mat, zoc, techo, puerta_u=None, y0=-3.8, y1=4.2, balcon=False, vecino=(9, 9)):
    """Una casa de la hilera: muros medianeros a los lados y fachada con zócalo, cornisa y vanos.

    vecino: pisos de la casa de cada lado; lo que asoma por encima lleva su ventana."""
    from traspatio import traspatio
    traspatio(M, x0, x1, y1, n, H, techo)
    w = x1 - x0
    pu = puerta_u if puerta_u is not None else r.choice((1.1, w - 1.1))
    libre = (1.9, w - .5) if pu < w / 2 else (.5, w - 1.9)
    k = 2 if libre[1] - libre[0] > 4.2 else 1
    frente = [(libre[0] + (libre[1] - libre[0]) * (i + .5) / k, 0, 1., 1.35, .9, 'marco') for i in range(k)]
    for piso in range(1, n):
        m = 2 if w > 5.4 else 1
        for i in range(m):
            u = w * (i + .5) / m
            frente.append((u, piso, 1., 2.1, .1, 'marco') if balcon and piso == 1 else (u, piso, 1.05, 1.3, .85, 'marco'))
    lados = [[(2.4, q, 1., 1.2, 1., 'marco')] if q >= v else [] for q, v in ((n - 1, vecino[0]), (n - 1, vecino[1]))]
    z = volumen(M, x0, y0, x1, y1, 0, n, mat, frente, izq=lados[0], der=lados[1], zocalo_=zoc, pret=.55 if techo in ('azotea', 'parra', 'cuarto') else 0)
    mu = Muro((x0, y0), (x1, y0))
    puerta(M, mu, pu, 1.05, 2.25, r.choice(('madera', 'verde', 'tela_azul', 'alfombra')))
    if balcon and n > 1:
        balcon_g(M, mu, .5, w - .5, H, .75)
    for q in range(1, n):
        M.caja(mu.p, (w / 2, .04, q * H + .02), (w, .08, .12), 'cantera', 0, ('atras',))
    from cubiertas import ladera
    if ladera(M,x0,x1,y0,y1,z,n,techo,mat):
        return z
    if techo == 'teja':
        dos_aguas(M, x0, x1, y0, y1, z, 1.75, .5, .06, mat)
    elif techo == 'agua':
        f, a = (x0 - .06, y0 - .5, z - .1), (x1 + .06, y1, z + 1.7)
        nor = (0, -(a[2] - f[2]), a[1] - f[1])
        M.cara([(f[0], f[1], f[2] + .1), (a[0], f[1], f[2] + .1), (a[0], a[1], a[2] + .1), (f[0], a[1], a[2] + .1)], 'teja', nor)
        M.cara([(f[0], f[1], f[2]), (a[0], f[1], f[2]), (a[0], a[1], a[2]), (f[0], a[1], a[2])], 'madera', tuple(-q for q in nor), ao=[.5] * 4)
        M.cara([(x0, y1, z), (x1, y1, z), (x1, y1, z + 1.7), (x0, y1, z + 1.7)], mat, (0, 1, 0))
        for x, sg in ((x0, -1), (x1, 1)):
            M.cara([(x, y0, z), (x, y1, z), (x, y1, z + 1.7)], mat, (sg, 0, 0))
    elif techo == 'cuatro':
        cuatro_aguas(M, x0 + .1, x1 - .1, y0, y1, z, 1.7, .35)
    elif techo == 'cuarto':
        # Cuarto de atrás con su teja y terraza al frente
        volumen(M, x0, .6, x1, y1, z, 1, mat, [(w * .35, 0, 1., 2., .05, 'marco'), (w * .75, 0, 1., 1.2, .9, 'marco')], pret=0, alto=2.5)
        dos_aguas(M, x0, x1, .6, y1, z + 2.5, 1., .35, .06, mat)
        macetas(M, x0 + .5, x1 - .5, y0 + .5, z, 5)
    elif techo == 'parra':
        for x in (x0 + .4, x1 - .4):
            for y in (-2.6, 1.2):
                M.caja(MARCO, (x, y, z + 1.15), (.11, .11, 2.3), 'madera', 0, ('abajo',))
        M.caja(MARCO, (x0 + w / 2, -.7, z + 2.34), (w - .5, 4.2, .1), 'hoja')
        if not M.det:
            for i in range(4):
                bc.follaje(M, x0 + 1. + (w - 2.) * i / 3, -.7 + r.uniform(-1., 1.), z + 2.3, .75, r, 12)
        tinaco_g(M, x1 - 1.1, 3.2, z, .7)
    else:
        tendedero(M, x0 + .5, x1 - .5, -.8, z, r)
        tinaco_g(M, x0 + 1.1, 3., z, .8)
        volumen(M, x1 - 2.8, 1.4, x1, y1, z, 1, mat, [(1.4, 0, .9, 1.95, .05, 'marco')], pret=0, alto=2.3)
    return z


def macizo(M, x0, x1, r):
    """Jardinera corrida de mampostería con flores frente a la casa."""
    M.caja(MARCO, ((x0 + x1) / 2, -4.02, .2), (x1 - x0, .4, .45), 'mamposteria', 0, ('abajo',))
    n = max(2, round((x1 - x0) / .5)) if not M.det else 1
    for i in range(n):
        if M.det:
            M.caja(MARCO, ((x0 + x1) / 2, -4.02, .55), (x1 - x0, .4, .3), 'hoja', 0, ('abajo',))
        else:
            bc.follaje(M, x0 + (x1 - x0) * (i + .5) / n, -4.02, .58, .3, r, 5)


@modelo(20.4, 8.4, 'hilera')
def tira_a(M, r):
    """Teja de una planta, dos aguas de dos y terraza con parra."""
    casa_t(M, r, -10.2, -3.4, 1, 'muro', 'segunda', 'teja', 5.6)
    casa_t(M, r, -3.4, 3.6, 2, 'segunda', 'acento', 'teja', 1.1, balcon=True, vecino=(1, 9))
    casa_t(M, r, 3.6, 10.2, 1, 'acento', 'mamposteria', 'parra', 1.1)
    bugambilia(M, Muro((-3.4, -3.8), (3.6, -3.8)), 6.2, 0, 1.2, 3.4, r)
    macizo(M, 5.6, 9.8, r)


@modelo(19.6, 8.4, 'hilera')
def tira_b(M, r):
    """Tres alturas: cuarto con terraza, teja baja y dos pisos a un agua."""
    casa_t(M, r, -9.8, -3.4, 2, 'acento', 'segunda', 'cuarto', 1.1, balcon=True, vecino=(1, 1))
    casa_t(M, r, -3.4, 3.4, 1, 'muro', 'mamposteria', 'teja', 5.7)
    casa_t(M, r, 3.4, 9.8, 2, 'segunda', 'muro', 'agua', 5.2, vecino=(1, 1))
    macizo(M, -3., .9, r)


@modelo(14., 8.4, 'hilera')
def tira_c(M, r):
    """Par de casas: dos pisos de teja y una planta con azotea vivida."""
    casa_t(M, r, -7., .2, 2, 'muro', 'acento', 'teja', 1.1, balcon=True, vecino=(1, 1))
    casa_t(M, r, .2, 7., 1, 'segunda', 'mamposteria', 'azotea', 5.6)
    bugambilia(M, Muro((.2, -3.8), (7., -3.8)), 2.6, 0, 1.4, 2.8, r)


@modelo(20.8, 8.4, 'hilera')
def tira_d(M, r):
    """Dos aguas bajas, tres pisos angostos con teja y dos pisos a un agua."""
    casa_t(M, r, -10.4, -2.6, 1, 'segunda', 'acento', 'cuatro', 6.6)
    casa_t(M, r, -2.6, 3.2, 3, 'muro', 'mamposteria', 'teja', 1.1, balcon=True, vecino=(2, 2))
    casa_t(M, r, 3.2, 10.4, 2, 'acento', 'segunda', 'agua', 6.1, vecino=(9, 1))
    macizo(M, -10., -5.4, r)


@modelo(13.2, 8.4, 'hilera')
def tira_e(M, r):
    """Par bajo: teja corrida y terraza con parra."""
    casa_t(M, r, -6.6, .8, 1, 'acento', 'segunda', 'teja', 6.2)
    casa_t(M, r, .8, 6.6, 2, 'muro', 'segunda', 'cuarto', 1.1, vecino=(1, 1))
    macizo(M, -6.2, -1.8, r)


@modelo(7.4, 8.4, 'hilera')
def tira_f(M, r):
    """Casa sola de dos aguas para los pedazos cortos."""
    casa_t(M, r, -3.7, 3.7, 2, 'muro', 'acento', 'teja', 1.1, balcon=True, vecino=(1, 1))


@modelo(7., 8.4, 'hilera')
def tira_g(M, r):
    """Casa sola de dos plantas con azotea vivida."""
    casa_t(M, r, -3.5, 3.5, 2, 'segunda', 'acento', 'azotea', 5.8, balcon=True, vecino=(1, 1))


@modelo(7.2, 8.4, 'hilera')
def tira_h(M, r):
    """Casa sola: terraza al frente y cuarto de teja atrás."""
    casa_t(M, r, -3.6, 3.6, 2, 'acento', 'mamposteria', 'cuarto', 1.1, vecino=(1, 1))
    bugambilia(M, Muro((-3.6, -3.8), (3.6, -3.8)), 5.9, 0, 1.2, 4., r)


@modelo(9., 7., 'unico')
def lavaderos(M, r):
    """Lavaderos del barrio: pila larga con sus tallas, bajo un techo de teja sobre postes."""
    P = rect(-4.5, -3.5, 4.5, 3.5)
    base(M, P, 'mamposteria')
    M.tapa(P, .02, 'piso')
    M.caja(MARCO, (0, 0, .45), (7.4, 1.3, .9), 'cantera', 0, ('abajo',))
    M.tapa(rect(-3.5, -.45, 3.5, .45), .92, 'vidrio')
    M.solidos.append((rect(-3.7, -1.5, 3.7, 1.5), 0, .85))
    for s in (-1, 1):
        for k in range(6):
            x = -3.05 + 1.22 * k
            M.caja(MARCO, (x, s * 1.05, .42), (1., .8, .84), 'segunda' if k % 2 else 'concreto', 0, ('abajo',))
    for x in (-4.1, 0, 4.1):
        for y in (-3.1, 3.1):
            M.caja(MARCO, (x, y, 1.45), (.2, .2, 2.9), 'madera', 0, ('abajo',))
            M.solidos.append((rect(x - .12, y - .12, x + .12, y + .12), 0, 2.9))
    dos_aguas(M, -4.4, 4.4, -3.3, 3.3, 2.9, 1.5, .5, .3, None)
    tendedero(M, -3.6, 3.6, 2.4, .02, r)


# ------------------------------------------------------------------ patios que llenan los huecos
def patio(M, w, d, suelo='concreto', h=1.7, mat='muro', abierto=1.4):
    P = rect(-w / 2, -d / 2, w / 2, d / 2)
    base(M, P, 'mamposteria')
    M.tapa(P, .02, suelo)
    for i in range(4):
        mu = Muro(P[i], P[(i + 1) % 4])
        tramos = [(0, mu.l)] if i else [(0, mu.l / 2 - abierto / 2), (mu.l / 2 + abierto / 2, mu.l)]
        for a, b in tramos:
            M.caja(mu.p, ((a + b) / 2, -.09, h / 2), (b - a, .18, h), mat, 0, ('abajo',))
            M.caja(mu.p, ((a + b) / 2, -.09, h + .04), (b - a, .26, .08), 'cantera', 0, ('abajo',))
            c0, c1 = mu.p(a, 0, 0), mu.p(b, -.18, 0)
            M.solidos.append((rect(min(c0.x, c1.x), min(c0.y, c1.y), max(c0.x, c1.x), max(c0.y, c1.y)), 0, h))


@modelo(6.4, 5.6, 'patio')
def patio_lavadero(M, r):
    patio(M, 6.4, 5.6)
    M.caja(MARCO, (-2.1, 1.9, .5), (1.6, 1., .9), 'concreto', .03, ('abajo',))
    M.solidos.append((rect(-2.9, 1.4, -1.3, 2.4), 0, 1.))
    tinaco_g(M, 2.3, 2., 0, 1.2)
    tendedero(M, -2.8, 1.4, .3, .02, r)
    tendedero(M, -2.8, 2.6, -1.2, .02, r)
    lamina_g(M, -3.1, 1.1, -.9, 2.7, 2.1, 2.4, suelo=0)
    macetas(M, .6, 1.8, 2.3, .02, 2)


@modelo(6.8, 6.2, 'patio')
def patio_enramada(M, r):
    patio(M, 6.8, 6.2, 'piso', 1.2, 'mamposteria', 1.8)
    for x in (-2.7, 1.1):
        for y in (-1.8, 2.):
            M.caja(MARCO, (x, y, 1.2), (.12, .12, 2.4), 'madera', 0, ('abajo',))
    for k in range(9 if not M.det else 3):
        M.caja(MARCO, (-2.8 + 4. * k / (8 if not M.det else 2), .1, 2.45), (.08 if not M.det else .3, 4.4, .1), 'madera')
    for x, y, q in ((-1.8, .8, 1.3), (.2, 1.2, 1.1), (-1., -.9, 1.)):
        bc.follaje(M, x, y, 2.55, q, r, 18)
    M.caja(MARCO, (-.8, .1, .72), (1.8, .9, .08), 'madera')
    M.caja(MARCO, (-.8, .1, .35), (.2, .6, .7), 'madera', 0, ('abajo',))
    for s in (-1, 1):
        M.caja(MARCO, (-.8, .1 + s * .85, .4), (1.7, .28, .07), 'madera')
    if M.det < 2:
        M.barra((2.4, 1.8, 0), (2.5, 1.9, 2.6), .12, 'madera', 6)
    copa(M, 2.5, 1.9, 3.3, 1.5, r)


@modelo(7.6, 5.8, 'patio')
def patio_huerta(M, r):
    patio(M, 7.6, 5.8, 'hoja', .9, 'mamposteria', 1.2)
    M.tapa(rect(-.7, -2.7, .7, 2.7), .04, 'piso')
    for x in (-2.9, -1.7, 1.7, 2.9):
        M.caja(MARCO, (x, .1, .1), (.7, 4.6, .24), 'teja', 0, ('abajo',))
        for k in range(6 if not M.det else 2):
            bc.follaje(M, x, -1.8 + 3.8 * k / (5 if not M.det else 1), .4, .42 if not M.det else .7, r, 7)
    if M.det < 2:
        M.barra((-3.1, 2.3, 0), (-3., 2.3, 2.2), .1, 'madera', 5)
    copa(M, -3., 2.2, 2.9, 1.4, r)


@modelo(18, 27, 'unico')
def cancha(M, r):
    """Cancha de barrio con techo de lámina en arco, gradas y porterías con tablero."""
    P = rect(-9, -13.5, 9, 13.5)
    base(M, P, 'concreto')
    M.tapa(P, .02, 'concreto')
    M.tapa(rect(-7, -12.2, 5.6, 12.2), .035, 'verde')
    raya = lambda x0, y0, x1, y1: M.tapa(rect(x0, y0, x1, y1), .05, 'blanco')
    if M.det < 2:
        for y in (-12.2, 12.1, -.05):
            raya(-7, y, 5.6, y + .1)
        for x in (-7, 5.5):
            raya(x, -12.2, x + .1, 12.2)
        for s in (-1, 1):
            M.tapa(rect(-2.6, min(s * 12.1, s * 6.8), 1.2, max(s * 12.1, s * 6.8)), .045, 'acento')
        n = 20
        for k in range(n if not M.det else 0):
            a, b = TAU * k / n, TAU * (k + 1) / n
            M.cara([(-.7 + R * math.cos(t), R * math.sin(t), .055) for R, t in ((1.8, a), (1.8, b), (1.7, b), (1.7, a))], 'blanco', (0, 0, 1))
    for s in (-1, 1):
        y = s * 12.7
        M.caja(MARCO, (-.7, y, 1.6), (.16, .16, 3.2), 'metal', 0, ('abajo',))
        M.caja(MARCO, (-.7, y - s * .5, 3.2), (.12, 1.1, .12), 'metal')
        M.caja(MARCO, (-.7, y - s * 1.05, 3.4), (1.7, .07, 1.05), 'blanco')
        if not M.det:
            M.torno((-.7, y - s * 1.35, 3.05), [(.24, 0), (.26, .02), (.24, .04)], 12, 'teja')
        for x in (-2.2, .8):
            M.caja(MARCO, (x, y, 1.05), (.1, .1, 2.1), 'blanco', 0, ('abajo',))
        M.caja(MARCO, (-.7, y, 2.1), (3.1, .1, .1), 'blanco')
        M.solidos.append((rect(-.85, y - .15, -.55, y + .15), 0, 3.2))
    for k in range(4):
        x = 6.3 + .7 * k
        M.caja(MARCO, (x, 0, .22 + .2 * k), (.7, 20, .44 + .4 * k), 'concreto' if k % 2 else 'segunda', 0, ('abajo',))
    M.solidos.append((rect(5.95, -10, 8.8, 10), 0, 1.2))
    # Techo en arco
    n = 10 if not M.det else 5
    arc = [(-8.9 + 17.8 * k / n, 6.4 + 2.6 * math.sin(math.pi * k / n)) for k in range(n + 1)]
    for (xa, za), (xb, zb) in zip(arc, arc[1:]):
        nor = (za - zb, 0, xb - xa)
        M.cara([(xa, -13.4, za), (xb, -13.4, zb), (xb, 13.4, zb), (xa, 13.4, za)], 'acento', nor)
        M.cara([(xa, -13.4, za - .06), (xb, -13.4, zb - .06), (xb, 13.4, zb - .06), (xa, 13.4, za - .06)], 'blanco', tuple(-q for q in nor), ao=[.6] * 4)
        if not M.det:
            for y in (-13.2, -6.6, 0, 6.6, 13.2):
                M.barra((xa, y, za - .15), (xb, y, zb - .15), .06, 'metal', 4)
                M.barra((xa, y, 6.2), (xb, y, 6.2), .04, 'metal', 4)
    for x in (-8.8, 8.8):
        for y in (-13.2, -6.6, 0, 6.6, 13.2):
            M.caja(MARCO, (x, y, 3.2), (.22, .22, 6.4), 'metal', 0, ('abajo', 'arriba'))
            M.solidos.append((rect(x - .12, y - .12, x + .12, y + .12), 0, 6.4))


if __name__ == '__main__':
    bu.main()
