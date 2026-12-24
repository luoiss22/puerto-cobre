"""La Caleta: pueblo de pescadores en terrazas, afuera de la muralla. Casas blancas y cúbicas con azul y escaleras
por fuera, algunas de color, casetas de madera, y lo de la playa: faro, muelle, capilla, mercado, fonda y molinos."""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kit
from kit import ds, ec
from mathutils import Vector

TAU = math.tau
C = kit.Catalogo('caleta')
ds.activa('b')

# ---------------------------------------------------------------- materiales propios
M = kit.material
for n, c in (('blanca', 'e2dfd6'), ('hueso', 'ebe2cf'), ('ocre', 'dfae58'), ('rosa', 'd99a88'), ('cielo', '9cc1d2'), ('menta', 'a6cbb5'), ('coral', 'c96d50'), ('lila', 'b9a6c4'), ('limon', 'ead791')):
    M('k_' + n, c, 'cal', .92, clase=kit.MURO)
for n, c, t in (('azul', '4388d0', '5a9bdc'), ('marino', '2f64a3', '4279b8'), ('turquesa', '3aa3a8', '52b5b8'), ('verde', '3f8c6c', '55a383'), ('rojo', 'b84a38', 'cc6450'), ('mostaza', 'd09a3a', 'dfae55'),
                ('blanco', 'f0ece2', 'f4f0e6'), ('gris', '9ba3a8', 'aeb5b8')):
    M('p_' + n, c, 'liso', .55)
    M('d_' + n, t, 'madera', .7)
    M('z_' + n, c, 'cal', .9)
M('cruda', 'a98a64', 'madera', .9)
M('gastada', 'b9ae9d', 'madera', .95)
M('gastada_b', 'a69a86', 'madera', .95)
M('oscura', '6d543f', 'madera', .9)
M('lam_gris', '9aa3a4', 'lamina', .5, .25)
M('lam_roja', 'ac6450', 'lamina', .6, .15)
M('lam_azul', '5f93b3', 'lamina', .5, .2)
M('teja', 'a8593c', 'teja', .85)
M('teja_v', '8c5a44', 'teja', .85)
M('palapa', 'b3935c', 'rayado', .95, metros=(.9, 2.6))
M('piedra_c', 'b5ab98', 'piedra', .95)
M('pena_a', 'b3a893', 'cal', .97)
M('pena_b', '9a9080', 'cal', .97)
M('pena_m', '5a564e', 'cal', .7)
M('laja', 'b9b0a0', 'losa', .9)
M('cupula_azul', '3f84cf', 'liso', .4)
M('hueso_b', 'd8cdb2', 'cal', .8)
M('soga', 'a08a62', 'liso', .95)
M('red_v', '3f6f64', 'liso', .95)
M('red_n', '7b4a35', 'liso', .95)
M('corcho', 'c7683a', 'liso', .9)
M('hielo', 'dfe9ea', 'liso', .3)
M('pescado', '8fa3ad', 'liso', .3, .3)
M('pescado_r', 'c0604e', 'liso', .35)
M('luz', 'ffdf9e', 'liso', .3, clase=kit.LUZ)
for n, c in (('a', '4487c8'), ('b', 'f2eee2'), ('c', 'd8574a'), ('d', 'e2b23f'), ('e', '3c9086'), ('f', 'df8f86')):
    M('tela_' + n, c, 'liso', .95, clase=kit.TELA)

NIV = lambda: kit.NIVEL


# ---------------------------------------------------------------- piezas
def junta(P, Q, q=0, dx=0., dy=0., dz=0., ang=None):
    """Mete Q en P girada q cuartos de vuelta (o `ang` radianes) y movida; dy hacia la calle"""
    a = q * math.pi / 2 if ang is None else ang
    c, s, n = math.cos(a), math.sin(a), len(P.v)
    P.v += [(x * c - y * s + dx, x * s + y * c - dy, z + dz) for x, y, z in Q.v]
    P.f += [tuple(i + n for i in f) for f in Q.f]
    P.m += Q.m
    P.uv += Q.uv
    P.liso += Q.liso


def abre(Q, r, c, x0, x1, z0, z1, o, muro, vivo, hoja):
    """Un paño de muro con lo que diga la letra: p puerta en arco, P puerta recta, v ventana con postigos, a ventana
    en arco, c chica, j con macetas, b puerta con balcón, t portón, . liso"""
    m, z = (x0 + x1) / 2, z0
    if c == '.' or x1 - x0 < 1.1:
        Q.cara([(x0, -o, z0), (x1, -o, z0), (x1, -o, z1), (x0, -o, z1)], muro)
        return
    m += r.uniform(-.18, .18) * (1 if x1 - x0 > 2.2 else 0)
    if c in 'pPt':
        w = {'p': 1.15, 'P': 1.05, 't': 2.2}[c]
        zs = z + {'p': 1.75, 'P': 2.15, 't': 2.05}[c]
        Q.vano(x0, x1, z0, z1, o, m, w, z0, zs, muro, hoja, .28, 'recto' if c == 'P' else 'medio' if c == 'p' else 'bajo', n=2 if c == 'P' else 10)
        if c == 'p':
            Q.rosca(m, w, zs, o, .14, .035, vivo, 'medio', 10, zi=z0)
        else:
            for s in (-1, 1):
                Q.caja(m + s * (w / 2 + .07) - .07, m + s * (w / 2 + .07) + .07, o, o + .035, z0, zs, vivo, sin='ta')
            Q.caja(m - w / 2 - .14, m + w / 2 + .14, o, o + .05, zs + (.02 if c == 'P' else .3), zs + (.17 if c == 'P' else .42), vivo)
        if NIV() == 0:
            Q.caja(m - .02, m + .02, o - .28, o - .24, z0, zs, 'marco_osc')
        return
    if c == 'b':
        ec.ventana(Q, r, x0, x1, z0, z1, o, m, 1.1, z + .06, z + 2.15, muro, vivo, (2, 3), 'recto', .26, .1)
        Q.caja(m - .95, m + .95, o, o + .8, z - .12, z + .04, muro)
        if NIV() < 2:
            Q.caja(m - .95, m + .95, o + .72, o + .78, z + .9, z + .98, vivo)
            for k in range(8):
                Q.caja(m - .93 + .265 * k - .02, m - .93 + .265 * k + .02, o + .73, o + .77, z + .04, z + .9, vivo, sin='tia')
            for s in (-1, 1):
                Q.caja(m + s * .93 - .03, m + s * .93 + .03, o, o + .75, z + .9, z + .98, vivo)
        return
    w, h, zi = {'v': (.95, 1.2, .95), 'a': (.85, .95, 1.), 'c': (.55, .55, 1.65), 'j': (1.05, 1.15, .95)}[c]
    zi = min(z + zi, z1 - h - .35)
    ec.ventana(Q, r, x0, x1, z0, z1, o, m, w, zi, zi + h, muro, vivo, (2, 2) if c != 'c' else (1, 2), 'medio' if c == 'a' else 'recto', .26, .1)
    if c in 'vj' and NIV() < 2:
        for s in (-1, 1):
            u = m + s * (w * .75 + .04)
            Q.caja(u - w / 4, u + w / 4, o + .01, o + .06, zi - .04, zi + h + .04, hoja)
    if c == 'j':
        ec.jardinera(Q, r, m, w, zi + .02, o, r.choice(['flor_m', 'flor_r', 'flor_m']))


def cubo(P, r, u0, u1, o0, o1, z0, z1, muro, vivo='p_azul', hoja='d_azul', f='.', d='.', i='.', a='.', zoc=None, techo='pretil'):
    """Un volumen con sus cuatro caras: f frente, d derecha, i izquierda, a atrás (letras de `abre`)"""
    for q, spec, x0, x1, o in ((0, f, u0, u1, o1), (1, d, -o1, -o0, u1), (3, i, o0, o1, -u0), (2, a, -u1, -u0, -o0)):
        Q = kit.Pieza()
        if set(spec) == {'.'}:
            spec = '.'
        n = len(spec)
        for k, c in enumerate(spec):
            abre(Q, r, c, x0 + (x1 - x0) * k / n, x0 + (x1 - x0) * (k + 1) / n, z0, z1, o, muro, vivo, hoja)
        if zoc and NIV() < 2:
            puertas = [x0 + (x1 - x0) * (k + .5) / n for k, c in enumerate(spec) if c in 'pPt']
            x = x0 - .03
            for m in puertas + [None]:
                x9 = x1 + .03 if m is None else m - .95
                if x9 > x:
                    Q.caja(x, x9, o, o + .04, z0, z0 + .85, zoc, sin='i')
                if m is not None:
                    x = m + .95
        junta(P, Q, q)
    if techo in ('pretil', 'plano'):
        P.cara([(u0, -o1, z1), (u1, -o1, z1), (u1, -o0, z1), (u0, -o0, z1)], 'laja' if techo == 'pretil' else muro)
    if techo == 'pretil':
        h, g, b = .62, .24, .09 if NIV() == 0 else 0
        P.caja(u0 - .03, u1 + .03, o1 - g, o1 + .03, z1 - .02, z1 + h, muro, b=b)
        P.caja(u0 - .03, u1 + .03, o0 - .03, o0 + g, z1 - .02, z1 + h, muro, b=b)
        P.caja(u0 - .03, u0 + g, o0 + g, o1 - g, z1 - .02, z1 + h, muro, b=b)
        P.caja(u1 - g, u1 + .03, o0 + g, o1 - g, z1 - .02, z1 + h, muro, b=b)


def boveda(P, u0, u1, o0, o1, z, k, mat, frente=None):
    """Techo de cañón, con el arco hacia la calle"""
    n = (14, 8, 5)[NIV()]
    m, h = (u0 + u1) / 2, (u1 - u0) / 2
    A = [(m - h * math.cos(math.pi * i / n), z + h * k * math.sin(math.pi * i / n)) for i in range(n + 1)]
    P.cara([(u, -o1, q) for u, q in A[::-1]], frente or mat)
    P.cara([(u, -o0, q) for u, q in A], frente or mat)
    pts = [(u, -o, q) for u, q in A for o in (o0 - .02, o1 + .02)]
    P.malla(pts, [(2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2) for i in range(n)], mat, None, True)


def cupula(P, u, o, z, R, muro, color='cupula_azul', remate=True):
    P.torno(u, o, [(R + .1, z), (R + .1, z + R * .42), (R + .2, z + R * .45), (R + .2, z + R * .55), (R, z + R * .57)], muro, 24)
    P.torno(u, o, [(R * math.cos(t), z + R * .56 + R * .96 * math.sin(t)) for t in [math.pi / 2 * k / 8 for k in range(9)]], color, 24)
    if remate:
        P.torno(u, o, [(R * .1, z + R * 1.48), (R * .09, z + R * 1.75), (0, z + R * 1.85)], muro, 8)


def escalera(P, u0, u1, z0, z1, o0, o1, muro, canto=None, baranda=True):
    """Escalera pegada a la fachada: sube de u0 a u1"""
    n = max(2, round((z1 - z0) / .19)) if NIV() == 0 else 5 if NIV() == 1 else 1
    s = 1 if u1 > u0 else -1
    for k in range(n):
        a, b = u0 + (u1 - u0) * k / n, u0 + (u1 - u0) * (k + 1) / n
        P.caja(min(a, b), max(a, b), o0, o1, z0, z0 + (z1 - z0) * (k + 1) / n, muro, canto or 'laja', sin='a')
    if baranda:
        g = [(u0, z0), (u1, z0), (u1, z1 + .75), (u1 - s * .3, z1 + .75), (u0 + s * .3, z0 + .85), (u0, z0 + .85)]
        ec.silueta(P, g if s > 0 else g[::-1], o1, o1 + .16, muro)


def pergola(P, r, u0, u1, o0, o1, z, h=2.45, flor='flor_m', n=15):
    for x in (u0 + .1, u1 - .1):
        for o in (o0 + .1, o1 - .1):
            P.caja(x - .07, x + .07, o - .07, o + .07, z, z + h, 'cruda')
    for x in (u0 + .1, u1 - .1):
        P.caja(x - .06, x + .06, o0 - .15, o1 + .15, z + h, z + h + .14, 'cruda')
    k = max(3, round((o1 - o0) / .5))
    for q in range(k + 1):
        o = o0 + (o1 - o0) * q / k
        P.caja(u0 - .1, u1 + .1, o - .04, o + .04, z + h + .14, z + h + .24, 'cruda')
    if flor:
        for _ in range(n):
            ec.bola(P, r, r.uniform(u0, u1), r.uniform(o0, o1), z + h + r.uniform(.15, .45), r.uniform(.22, .42), flor if r.random() < .75 else 'verde', 7)


def buga(P, r, u, h, o=.12, flor='flor_m', n=36, ancho=.8):
    """Bugambilia: tronco, y mata que se abre arriba"""
    P.tubo([(u, -o, 0), (u + .1, -o - .02, h * .4), (u - .05, -o, h * .75)], [.07, .05, .03], 'tronco', 6)
    for k in range(n):
        t = r.random() ** .7
        ec.bola(P, r, u + r.gauss(0, .5) * ancho * (.25 + t), o + r.uniform(0, .18), h * (.25 + .8 * t), r.uniform(.13, .29), 'verde' if r.random() < .28 or t < .15 else flor, 6)


def macetas(P, r, lista, o=.4, z=0.):
    for u in lista:
        R, a = r.uniform(.14, .22), r.uniform(.3, .48)
        P.torno(u, o, [(R * .7, z), (R * 1.15, z + a), (R, z + a + .03)], r.choice(['barro', 'barro', 'p_azul', 'p_blanco']), 10)
        ec.bola(P, r, u, o, z + a + R * .9, R * 1.55, r.choice(['verde', 'flor_r', 'verde', 'flor_m']), 7)


def ropa(P, r, a, b, z, n=6, largo=.8):
    """Cordel con ropa de a hasta b, (u, o) cada uno"""
    f = lambda t: Vector((a[0] + (b[0] - a[0]) * t, -(a[1] + (b[1] - a[1]) * t), z - .28 * 4 * t * (1 - t)))
    P.tubo([tuple(f(k / 8)) for k in range(9)], [.012] * 9, 'soga', 3)
    t = .08
    for k in range(n):
        w = .78 / n * r.uniform(.75, 1.05)
        p, q, h = f(t), f(t + w), r.uniform(.6, 1.) * largo
        P.cara([tuple(p), tuple(q), tuple(q - Vector((0, 0, h))), tuple(p - Vector((0, 0, h * r.uniform(.9, 1.1))))], r.choice(['tela_a', 'tela_b', 'tela_b', 'tela_c', 'tela_d', 'tela_e']))
        t += w + .84 / n * .1


def teja_lado(P, u0, u1, o0, o1, z, alto, mat, muro, vuelo=.35):
    Q = kit.Pieza()
    ec.dos_aguas_lado(Q, u1 - u0, o1 - o0, z, alto, 0, vuelo, mat, muro, 'cruda')
    junta(P, Q, 0, (u0 + u1) / 2, o1)


def teja_frente(P, u0, u1, o0, o1, z, alto, mat, muro, vuelo=.35):
    Q = kit.Pieza()
    ec.dos_aguas_frente(Q, u1 - u0, o1 - o0, z, alto, 0, vuelo, mat, muro, 'cruda')
    junta(P, Q, 0, (u0 + u1) / 2, o1)


def tinaco(P, u, o, z, c='p_azul'):
    P.torno(u, o, [(.5, z), (.55, z + .1), (.55, z + .9), (.3, z + 1.1), (.2, z + 1.18), (0, z + 1.2)], c, 12)


def humo(P, u, o, z, muro):
    """Chimenea encalada"""
    P.caja(u - .3, u + .3, o - .3, o + .3, z, z + 1.1, muro)
    P.caja(u - .38, u + .38, o - .38, o + .38, z + 1.1, z + 1.22, muro)
    for s in (-1, 1):
        P.caja(u + s * .26 - .08, u + s * .26 + .08, o - .34, o + .34, z + 1.22, z + 1.5, muro)
    P.caja(u - .38, u + .38, o - .38, o + .38, z + 1.5, z + 1.6, muro)


# ---------------------------------------------------------------- casas: (P, r, ancho, muro, vivo, hoja, zócalo)
def cubos(P, r, w, m, v, h, z):
    """Dos cubos: el de arriba remetido, con escalera por fuera"""
    d, a = r.uniform(8, 9.4), r.uniform(3., 3.35)
    s = r.choice([-1, 1])
    cubo(P, r, -w / 2, w / 2, -d, 0, 0, a, m, v, h, 'vp' if w < 7 else 'vpj' if s > 0 else 'jpv', '.c.', '.v.', 'v.v', z)
    x = w * .5 - 1.35
    escalera(P, s * (w / 2 + .02) - s * 4.4, s * (w / 2 - .02), 0, a, 0, 1.05, m)
    u0, u1 = sorted((s * w / 2, -s * w * .08))
    b = a + r.uniform(2.8, 3.1)
    cubo(P, r, u0, u1, -d, -1.7, a, b, m, v, h, 'pv' if s > 0 else 'vp', 'v.', '.a', 'v', None)
    u2, u3 = sorted((-s * (w / 2 - .4), -s * w * .12))
    if r.random() < .6:
        pergola(P, r, u2, u3, -4.2, -.5, a)
    else:
        ropa(P, r, (u2, -1.4), (u3, -1.8), a + 2.1)
        macetas(P, r, [u2 + .4, u2 + 1.1], -.7, a)
    macetas(P, r, [-s * w * .3, -s * w * .42])


def bovedas(P, r, w, m, v, h, z):
    """Techo de cañón, como las casas excavadas"""
    d, a = r.uniform(8.2, 9.6), r.uniform(2.9, 3.2)
    n = 1 if w < 6.4 else 2
    for k in range(n):
        u0, u1 = -w / 2 + w * k / n, -w / 2 + w * (k + 1) / n
        o = 0 if k == 0 else -r.uniform(.9, 1.6)
        cubo(P, r, u0, u1, -d, o, 0, a + k * .35, m, v, h, ('vp' if k == 0 else 'av') if (u1 - u0) < 5 else 'jpv', '.v' if k == n - 1 else '.', 'v.' if k == 0 else '.', 'v', z, 'plano')
        boveda(P, u0, u1, -d, o, a + k * .35, .62 if u1 - u0 > 4.4 else .8, m)
        c = (u0 + u1) / 2
        P.torno(c, o, [(0, 0), (0, .01)], v, 4)
        P.cara([(c + .42 * math.cos(t), -(o + .03), a + k * .35 + .8 + .42 * math.sin(t)) for t in [TAU * i / 12 for i in range(12)]], v)
        P.cara([(c + .3 * math.cos(t), -(o + .05), a + k * .35 + .8 + .3 * math.sin(t)) for t in [TAU * i / 12 for i in range(12)]], 'vidrio')
    humo(P, -w / 2 + .7, -d * .6, a + .9, m)
    buga(P, r, w / 2 - .5, 2.7, .1 - (0 if n == 1 else .9), n=26)
    macetas(P, r, [-w / 2 + .5, -w / 2 + 1.1])


def con_cupula(P, r, w, m, v, h, z):
    d, a = r.uniform(8.6, 9.6), r.uniform(3.1, 3.4)
    s = r.choice([-1, 1])
    cubo(P, r, -w / 2, w / 2, -d, 0, 0, a, m, v, h, 'vpv' if w < 8.5 else 'vpav', 'v.', '.v', 'v.v', z)
    u0, u1 = sorted((s * w / 2, s * w * .5 - s * 4.4))
    b = a + r.uniform(2.7, 3.1)
    cubo(P, r, u0, u1, -d + .6, -2.2, a, b, m, v, h, 'pa', 'a', 'a', 'v', None, 'plano')
    cupula(P, (u0 + u1) / 2, -d / 2 - .8, b, min(1.9, (d - 3.4) / 2), m, r.choice(['cupula_azul', 'cupula_azul', 'p_turquesa']))
    u2, u3 = sorted((-s * (w / 2 - .3), s * w * .5 - s * 4.8))
    pergola(P, r, u2, u3, -5.2, -.6, a, 2.4)
    buga(P, r, -s * (w / 2 - .5), a + .4, n=24)
    macetas(P, r, [s * w * .3])


def arcada(P, r, w, m, v, h, z):
    """Portal de arcos abajo y terraza arriba"""
    d, a, n = r.uniform(8.6, 9.6), 3.3, max(2, round(w / 2.9))
    k = w / n
    for i in range(n):
        u = -w / 2 + k * i
        P.vano(u, u + k, 0, a, 0, u + k / 2, k - .75, 0, 1.55, m, 'sombra' if NIV() else None, .35, 'medio', n=10)
        P.vano(u, u + k, 0, a, -.35, u + k / 2, k - .75, 0, 1.55, m, None, .01, 'medio', n=8) if NIV() == 0 else None
    cubo(P, r, -w / 2, w / 2, -d, -2.3, 0, a, m, v, h, ('vpv' if n < 4 else 'jpvv')[:max(2, n)], '.v', 'v.', 'v.v', None, 'plano')
    for s in (-1, 1):
        u0, u1 = sorted((s * w / 2, s * (w / 2 - .3)))
        P.caja(u0, u1, -2.3, -.02, 0, a, m, sin='ft')
    P.caja(-w / 2, w / 2, -2.3, 0, a - .22, a, m, 'laja', sin='f')
    P.caja(-w / 2 - .03, w / 2 + .03, -.22, .03, a, a + .8, m, b=.08 if NIV() == 0 else 0)
    b = a + 2.95
    cubo(P, r, -w / 2, w * .22, -d, -2.6, a, b, m, v, h, 'vPa' if w > 8 else 'vP', '.v', 'v.', 'v.', None)
    P.caja(w / 2 - .25, w / 2 + .03, -d, -.22, a, a + .8, m)
    macetas(P, r, [w * .3, w * .38, w * .45], -.6, a)
    P.caja(-w * .3, -w * .3 + 1.5, -2.25, -1.8, .42, .5, h)
    P.caja(-w * .3 + .05, -w * .3 + 1.45, -2.2, -1.85, 0, .42, 'oscura')
    tinaco(P, -w * .2, -d * .6, b)
    buga(P, r, w / 2 - .4, a + .5)


def torrecita(P, r, w, m, v, h, z):
    """Angosta y alta, con mirador en la azotea"""
    d, a = r.uniform(7.6, 9), 3.1
    pisos = r.choice([2, 3])
    q = a
    cubo(P, r, -w / 2, w / 2, -d, 0, 0, a, m, v, h, 'pv' if w > 4.6 else 'p', '.v', 'v.', 'v', z, 'plano')
    for k in range(1, pisos):
        b = q + 2.85
        cubo(P, r, -w / 2, w / 2, -d + k * .4, 0, q, b, m, v, h, ('b' if k == pisos - 1 and w < 5 else 'vb' if k == pisos - 1 else 'jv')[:2 if w > 4.6 else 1], 'v.', '.v', 'v', None, 'pretil' if k == pisos - 1 else 'plano')
        q = b
    P.caja(-w / 2 - .06, w / 2 + .06, 0, .07, a - .1, a + .06, v)
    s = r.choice([-1, 1])
    u0, u1 = sorted((s * (w / 2 - .25), -s * .1))
    cubo(P, r, u0, u1, -d + 1.3, -d + 4.2, q, q + 2.3, m, v, h, 'P', '.', '.', '.', None, 'plano')
    P.caja(u0 - .12, u1 + .12, -d + 1.2, -d + 4.35, q + 2.3, q + 2.42, v)
    ropa(P, r, (-w / 2 + .4, -2.), (w / 2 - .4, -1.5), q + 1.9, 4, .7)
    macetas(P, r, [s * -.1 + w * .36])


def tejado(P, r, w, m, v, h, z):
    """Casa baja de teja, larga"""
    d, a = r.uniform(7, 8.4), r.uniform(2.9, 3.2)
    cubo(P, r, -w / 2, w / 2, -d, 0, 0, a, m, v, h, 'vpvv' if w > 9 else 'vpj', 'v', 'v', 'v.v', z, 'plano')
    teja_lado(P, -w / 2, w / 2, -d, 0, a, r.uniform(1.5, 1.9), r.choice(['teja', 'teja_v']), m)
    humo(P, w * r.choice([-.3, .3]), -d * .62, a + .9, m)
    if r.random() < .6:
        u = -w / 2 + 1.
        P.caja(w * .1, w / 2 - .3, .1, .55, .38, .46, 'cruda')
        P.caja(w * .1 + .1, w / 2 - .4, .15, .5, 0, .38, m)
    macetas(P, r, [-w / 2 + .5, -w * .06])


def escalonada(P, r, w, m, v, h, z):
    """Tres cubos que suben como la loma"""
    d = 9.6
    s = r.choice([-1, 1])
    cubo(P, r, -w / 2, w / 2, -d, 0, 0, 2.9, m, v, h, 'jpv' if w < 9 else 'vjpv', '.v', 'v.', 'v.v', z)
    u0, u1 = sorted((s * w / 2, -s * w * .22))
    cubo(P, r, u0, u1, -d, -2.8, 2.9, 5.7, m, v, h, 'vP' if s > 0 else 'Pv', 'v', 'v', 'v', None)
    u2, u3 = sorted((s * w / 2, s * w * .04))
    cubo(P, r, u2, u3, -d, -5.4, 5.7, 8.3, m, v, h, 'a', '.', '.', 'c', None)
    e0 = -s * w * .22
    escalera(P, e0 - s * .15, e0 + s * min(3.4, w * .38), 2.9, 5.7, -2.8, -1.9, m)
    buga(P, r, -s * (w / 2 - .6), 3.4, n=40)
    macetas(P, r, [e0 - s * .9, e0 - s * 1.5], -.7, 2.9)
    tinaco(P, s * w * .27, -d + 1.4, 8.3, 'p_blanco')


def patio(P, r, w, m, v, h, z):
    """Barda con zaguán, patio con árbol y casa al fondo"""
    d = 9.6
    P.vano(-w / 2, -w / 2 + 3, 0, 2.5, 0, -w / 2 + 1.5, 1.15, 0, 1.6, m, h, .22, 'medio', n=10)
    P.rosca(-w / 2 + 1.5, 1.15, 1.6, 0, .15, .04, v, 'medio', 10, zi=0)
    P.caja(-w / 2, w / 2, -.25, 0, 0, 2.5, m, sin='f')
    P.cara([(-w / 2 + 3, 0, 0), (w / 2, 0, 0), (w / 2, 0, 2.5), (-w / 2 + 3, 0, 2.5)], m)
    P.caja(-w / 2 - .04, w / 2 + .04, -.32, .06, 2.5, 2.66, z or v)
    for s in (-1, 1):
        u0, u1 = sorted((s * w / 2, s * (w / 2 - .22)))
        P.caja(u0, u1, -4.2, -.2, 0, 2.5, m)
    P.caja(-w / 2, w / 2, -4.2, -.2, 0, .06, 'laja')
    cubo(P, r, -w / 2, w / 2, -d, -4.2, 0, 3.2, m, v, h, 'vpa', '.', '.', 'v.v', None)
    s = r.choice([-1, 1])
    u0, u1 = sorted((s * w / 2, s * .3))
    cubo(P, r, u0, u1, -d, -4.8, 3.2, 6., m, v, h, 'vv' if w > 7 else 'v', 'v', 'v', 'v', None)
    x = w * .2
    P.torno(x, -2.2, [(.13, 0), (.1, 2.4)], 'tronco', 7)
    for _ in range(18):
        ec.bola(P, r, x + r.gauss(0, .75), -2.2 + r.gauss(0, .6), r.uniform(2.5, 4.2), r.uniform(.4, .7), r.choice(['verde', 'verde', 'verde_o']), 8)
    buga(P, r, w / 2 - .6, 2.9, .05, n=30, ancho=1.2)


def tienda(P, r, w, m, v, h, z):
    """Tiendita con toldo abajo y vivienda arriba"""
    d, a = 8.8, 3.3
    k = w / 3
    for i, c in enumerate(r.choice(['tPe', 'ePe', 'ePt'])):
        u = -w / 2 + k * i
        if c == 'e':
            ec.ventana(P, r, u, u + k, 0, a, 0, u + k / 2, k - .7, .8, 2.4, m, v, (3, 2), 'recto', .25, .6)
        else:
            abre(P, r, c, u, u + k, 0, a, 0, m, v, h)
    cubo(P, r, -w / 2, w / 2, -d, -.02, 0, a, m, v, h, '.', '.v', 'v.', 'v.v', None, 'pretil')
    A, B = r.choice([('tela_a', 'tela_b'), ('tela_c', 'tela_b'), ('tela_e', 'tela_b'), ('tela_d', 'tela_b')])
    ec.toldo(P, -w / 2 + .3, w / 2 - .3, 2.95, 0, 1.5, A, B)
    b = a + 2.9
    cubo(P, r, -w / 2, w * .5, -d, -1.6, a, b, m, v, h, 'vbv' if w > 7 else 'vP', '.v', 'v.', 'v', None)
    for q in range(3):
        u = -w / 2 + .8 + q * .8
        P.caja(u - .3, u + .3, .15, .65, .3, .62, 'cruda')
        P.caja(u - .25, u + .25, .2, .6, 0, .3, 'oscura')
        for _ in range(7):
            ec.bola(P, r, u + r.uniform(-.2, .2), .4 + r.uniform(-.15, .15), .66, .09, r.choice(['F1', 'F2', 'F3', 'F4']), 5)


def caseta(P, r, w, m, v, h, z):
    """Caseta de pescador: tablas de color, techo de lámina y postes"""
    d, a, p = r.uniform(5, 6.4), r.uniform(2.4, 2.8), .35
    for x in (-w / 2 + .15, w / 2 - .15):
        for o in (-.15, -d + .15):
            P.caja(x - .11, x + .11, o - .11, o + .11, -.6, p, 'oscura')
    P.caja(-w / 2 - .1, w / 2 + .1, -d - .1, 1.2, p - .12, p, 'gastada')
    P.caja(-1.1, .1, 1.2, 1.55, 0, p * .5, 'gastada')
    cubo(P, r, -w / 2, w / 2, -d, 0, p, p + a, m, v, h, r.choice(['Pv', 'vP', 'cPv']), 'v', '.', 'c', None, 'plano')
    alto = w * .28
    t = r.choice(['lam_gris', 'lam_roja', 'lam_azul'])
    teja_frente(P, -w / 2, w / 2, -d, 0, p + a, alto, t, m, .45)
    if r.random() < .5:
        P.caja(-w / 2 - .05, w / 2 + .05, 0, .03, p + a - .06, p + a + .06, v)
    for x in (-w / 2 + .1, w / 2 - .1):
        P.caja(x - .05, x + .05, 1.05, 1.15, p, p + 1., 'gastada')
    P.caja(.4, w / 2, 1.07, 1.13, p + .92, p + 1., 'gastada')
    # Boyas colgadas
    for k in range(4):
        ec.bola(P, r, w / 2 - .3 - .28 * k, .1, p + 1.7 + .12 * (k % 2), .12, r.choice(['corcho', 'p_blanco', 'p_azul']), 6)
    P.tubo([(w / 2 + .05, -.6, 0), (w / 2 + .12, -.75, 3.1)], [.025, .025], 'cruda', 4)


BLANCAS = [
    (cubos, 6.4, 'azul'), (cubos, 8.2, 'azul'), (cubos, 7.3, 'marino'), (cubos, 9., 'turquesa'), (cubos, 7.8, 'azul'),
    (bovedas, 5.4, 'azul'), (bovedas, 9.2, 'azul'), (bovedas, 8., 'turquesa'), (bovedas, 6., 'marino'),
    (con_cupula, 8.4, 'azul'), (con_cupula, 9.8, 'azul'), (con_cupula, 7.8, 'marino'),
    (arcada, 8.8, 'azul'), (arcada, 11.6, 'marino'), (arcada, 6.2, 'turquesa'),
    (torrecita, 4.4, 'azul'), (torrecita, 5.4, 'marino'), (torrecita, 5., 'azul'),
    (tejado, 9.6, 'azul'), (tejado, 7.6, 'turquesa'),
    (escalonada, 8.2, 'azul'), (escalonada, 10.2, 'azul'), (escalonada, 9.2, 'turquesa'),
    (patio, 8.8, 'azul'), (patio, 7.6, 'turquesa'), (tienda, 7.4, 'azul'), (tienda, 8.6, 'marino')]
COLOR = [
    (cubos, 7.6, 'ocre', 'marino', 'blanco'), (cubos, 8.6, 'rosa', 'verde', None), (bovedas, 5.8, 'limon', 'azul', 'azul'), (bovedas, 8.6, 'cielo', 'marino', 'blanco'),
    (con_cupula, 8.8, 'menta', 'rojo', None), (arcada, 9., 'ocre', 'verde', None), (torrecita, 4.8, 'coral', 'blanco', 'blanco'), (torrecita, 5.6, 'cielo', 'blanco', 'marino'),
    (torrecita, 4.6, 'limon', 'verde', 'verde'), (tejado, 8.8, 'rosa', 'marino', 'marino'), (tejado, 10.4, 'hueso', 'rojo', 'rojo'), (escalonada, 9., 'coral', 'marino', None),
    (escalonada, 7.8, 'limon', 'turquesa', 'turquesa'), (tienda, 8., 'cielo', 'rojo', 'rojo'), (tienda, 6.8, 'ocre', 'azul', 'azul'), (patio, 8.2, 'lila', 'marino', 'blanco')]
CASETAS = [(4.4, 'azul', 'blanco'), (5.2, 'verde', 'blanco'), (3.8, 'rojo', 'blanco'), (4.8, 'blanco', 'azul'), (4.2, 'mostaza', 'marino'), (5., 'turquesa', 'mostaza'), (4., 'gris', 'rojo'), (4.6, 'marino', 'mostaza')]


def hecha(f, sem, w, muro, vivo, hoja, zoc):
    def arma():
        r = random.Random(sem)
        P = kit.Pieza()
        f(P, r, w, muro, vivo, hoja, zoc)
        ds.enchueca(P, r, .45)
        return P
    return arma


for k, (f, w, c) in enumerate(BLANCAS):
    zoc = [None, None, 'z_' + c, None, 'z_gris'][k % 5]
    C.modelo(f'{f.__name__}_{k}', hecha(f, 300 + k, w, 'k_blanca', 'p_' + c, 'd_' + c, zoc), grupo='tienda' if f is tienda else 'baja' if f in (bovedas, tejado) else 'blanca')
for k, (f, w, m, c, zoc) in enumerate(COLOR):
    C.modelo(f'{f.__name__}_{m}_{k}', hecha(f, 400 + k, w, 'k_' + m, 'p_' + c, 'd_' + c, zoc and 'z_' + zoc), grupo='tienda' if f is tienda else 'color')
for k, (w, c, v) in enumerate(CASETAS):
    C.modelo(f'caseta_{c}', hecha(caseta, 500 + k, w, 'd_' + c, 'p_' + v, 'd_' + v, None), cimiento=None, grupo='caseta')
for w, s in ((7.6, 5301), (9.2, 5207), (8.4, 5111)):
    C.casa('b', w, s, grupo='color')
for l, w, s in (('a', 5.6, 5113), ('a', 5.2, 5406), ('t', 8.2, 5205), ('m', 7.6, 5307)):
    C.casa(l, w, s, False, grupo='otra')
ds.activa('b')


# ---------------------------------------------------------------- lugares únicos
def rot(P, x, o, z, R, mat, n=20):
    P.cara([(x + R * math.cos(TAU * i / n), -o, z + R * math.sin(TAU * i / n)) for i in range(n)], mat)


def cruz(P, u, o, z, h=1.2, mat='fierro'):
    P.caja(u - .05, u + .05, o - .05, o + .05, z, z + h, mat)
    P.caja(u - h * .28, u + h * .28, o - .05, o + .05, z + h * .6, z + h * .6 + .1, mat)


def capilla():
    r = random.Random(7)
    P = kit.Pieza()
    m, v = 'k_blanca', 'p_azul'
    # Atrio de tres escalones
    for k in range(3):
        P.caja(-5.6 + .4 * k, 5.6 - .4 * k, 0, 2.4 - .5 * k, .17 * k, .17 * (k + 1), 'laja')
    z = .5
    # Nave con bóveda y contrafuertes
    cubo(P, r, -4.1, 4.1, -13, 0, 0, 5.6, m, v, 'd_azul', '.', '.a.a.', '.a.a.', '.', None, 'plano')
    P.vano(-4.1, 4.1, 0, 5.6, .02, 0, 2., z, z + 2.5, m, 'd_azul', .5, 'medio', n=12)
    P.rosca(0, 2., z + 2.5, .02, .28, .1, 'z_azul', 'medio', 12, zi=z)
    P.caja(-.03, .03, -.48, -.44, z, z + 3.4, 'marco_osc')
    boveda(P, -4.1, 4.1, -13, -.3, 5.6, .62, m)
    for s in (-1, 1):
        for o in (-1.2, -5.2, -9.2):
            P.tronco((*sorted((s * 4.05, s * 5.3)), o - .45, o + .45), 0, (*sorted((s * 4.05, s * 4.35)), o - .45, o + .45), 4.6, m)
    # Espadaña de tres campanas
    ec.silueta(P, [(-4.3, 0), (4.3, 0), (4.3, 6.6), (3.3, 7.1), (3., 8.), (-3., 8.), (-3.3, 7.1), (-4.3, 6.6)], -.55, 0, m)
    P.caja(-4.45, 4.45, -.6, .1, 6.35, 6.6, 'z_azul')
    for u, q, a in ((-1.7, 8., 1.25), (1.7, 8., 1.25), (0, 8., 1.25)):
        P.vano(u - .85, u + .85, q, q + 2.5, 0, u, a, q + .2, q + 1.4, m, None if NIV() == 0 else 'sombra', .55, 'medio', n=10)
        P.vano(u - .85, u + .85, q, q + 2.5, -.55, u, a, q + .2, q + 1.4, m, None, .01, 'medio', n=10) if NIV() == 0 else None
        P.torno(u, -.27, [(.42, q + .75), (.33, q + .95), (.25, q + 1.35), (.1, q + 1.5), (0, q + 1.52)], 'L_cobrizo', 12)
    P.caja(-2.65, 2.65, -.6, .08, 10.45, 10.65, 'z_azul')
    ec.silueta(P, [(-2.55, 10.65), (2.55, 10.65), (1., 11.5), (0, 12.1), (-1., 11.5)], -.5, 0, m)
    cruz(P, 0, -.25, 12.05, 1.5)
    rot(P, 0, .05, 5.15, .78, 'z_azul', 18), rot(P, 0, .08, 5.15, .6, 'vidrio_luz', 18)
    # Crucero con la cúpula grande
    cubo(P, r, -5.6, 5.6, -19.5, -12.5, 0, 6.6, m, v, 'd_azul', '.', 'a', 'a', 'a.a', None, 'pretil')
    P.torno(0, -16, [(3.6, 6.6), (3.6, 8.8), (3.85, 8.9), (3.85, 9.15), (3.5, 9.2)], m, 24)
    for k in range(8):
        t = TAU * k / 8 + .39
        x, o, tx, to = 3.64 * math.cos(t), -16 + 3.64 * math.sin(t), -math.sin(t) * .32, math.cos(t) * .32
        P.cara([(x - tx, -(o - to), 7.2), (x + tx, -(o + to), 7.2), (x + tx, -(o + to), 8.4), (x - tx, -(o - to), 8.4)], 'vidrio2')
    P.torno(0, -16, [(3.5 * math.cos(t), 9.15 + 3.6 * math.sin(t)) for t in [math.pi / 2 * k / 10 * .93 for k in range(11)]], 'cupula_azul', 24)
    P.torno(0, -16, [(.62, 12.4), (.62, 13.6), (.8, 13.7), (.5, 14.2), (0, 14.7)], m, 10)
    cruz(P, 0, -16, 14.6, 1.3)
    macetas(P, r, [-3.2, -2.5, 2.5, 3.2], .5, .5)
    buga(P, r, 5., 3.2, -.5)
    return P


def faro():
    r = random.Random(3)
    P = kit.Pieza()
    P.torno(0, 0, [(6.2, -5), (5.6, 0), (5.6, .5), (0, .5)], 'piedra_c', 12)
    P.torno(0, 0, [(3.5, .5), (3.4, 2.4), (3.6, 2.5), (3.6, 2.75), (3.05, 2.8), (2.05, 18.6), (2.15, 18.8), (2.9, 19.6), (3., 19.7), (3., 19.95), (0, 19.95)], 'k_blanca', 24)
    R = lambda z: 3.07 - (z - 2.8) / 15.8 * 1.
    for z0, z1 in ((5.4, 8.), (12.2, 14.8)):
        P.torno(0, 0, [(R(z0) + .03, z0), (R(z1) + .03, z1)], 'z_azul', 24)
    P.torno(0, 0, [(1.55, 19.95), (1.55, 20.8), (1.35, 20.85)], 'k_blanca', 16)
    P.torno(0, 0, [(1.35, 20.8), (1.35, 23.)], 'vidrio_luz', 12)
    for k in range(8):
        t = TAU * k / 8
        P.caja(1.38 * math.cos(t) - .05, 1.38 * math.cos(t) + .05, 1.38 * math.sin(t) - .05, 1.38 * math.sin(t) + .05, 20.8, 23., 'p_azul')
    P.torno(0, 0, [(1.85, 22.95), (1.8, 23.15), (1.1, 24.1), (.3, 24.6), (.25, 25.), (.05, 25.2), (.04, 26.6), (0, 26.6)], 'cupula_azul', 16)
    # Balcón de fierro
    n = 20
    for k in range(n):
        t = TAU * k / n
        P.caja(2.9 * math.cos(t) - .025, 2.9 * math.cos(t) + .025, 2.9 * math.sin(t) - .025, 2.9 * math.sin(t) + .025, 19.95, 21., 'p_azul')
    for z in (20.45, 21.):
        P.torno(0, 0, [(2.93, z), (2.93, z + .06), (2.87, z + .06)], 'p_azul', 20)
    # Puerta y ventanas que suben en caracol
    Q = kit.Pieza()
    abre(Q, r, 'p', -.9, .9, .5, 3.4, 3.62, 'k_blanca', 'p_azul', 'd_azul')
    Q.caja(-.9, .9, 3., 3.6, .5, 3.4, 'k_blanca', sin='f')
    junta(P, Q)
    for k, z in enumerate((4.2, 8.6, 10.6, 15.4)):
        Q = kit.Pieza()
        o = R(z + .7) + .04
        Q.caja(-.42, .42, o - .3, o, z - .1, z + 1.35, 'p_azul'), Q.caja(-.3, .3, o - .2, o + .02, z, z + 1.25, 'vidrio')
        junta(P, Q, ang=.9 * k - .6)
    # Casa del farero
    Q = kit.Pieza()
    cubo(Q, r, -3.6, 3.6, -5, 0, 0, 3.1, 'k_blanca', 'p_azul', 'd_azul', 'vpv', 'v', 'v', '.v.', 'z_azul', 'plano')
    Q.caja(-3.6, 3.6, -5, 0, -4, 0, 'piedra_c', sin='t')
    teja_lado(Q, -3.6, 3.6, -5, 0, 3.1, 1.6, 'teja', 'k_blanca')
    humo(Q, 2.2, -3.4, 4., 'k_blanca')
    junta(P, Q, 0, -8., -1.5, .1)
    return P


def muelle():
    """86 m de tablones: empieza en la arena (o = 0) y sigue hacia el mar. z = 0 es el piso"""
    r = random.Random(9)
    P = kit.Pieza()
    L = 84.
    if NIV() < 2:
        paso = .55 if NIV() == 0 else 6.
        n = int(L / paso)
        for k in range(n):
            o = paso * k
            a, b, g = (r.uniform(-.09, .09), r.uniform(-.09, .09), r.uniform(-.02, .02)) if NIV() == 0 else (0, 0, 0)
            P.caja(-1.7 + a, 1.7 + b, o + .02, o + paso - (.03 if NIV() == 0 else 0), -.08 + g, g, r.choice(['gastada', 'gastada', 'gastada_b']) if NIV() == 0 else 'gastada', sin='ai')
    else:
        P.caja(-1.7, 1.7, 0, L, -.3, 0, 'gastada')
    for s in (-1, 1):
        P.caja(s * 1.35 - .1, s * 1.35 + .1, 0, L, -.4, -.08, 'oscura')
    for k in range(15):
        o = 1.5 + 5.8 * k
        for s in (-1, 1):
            alto = 1.05 if k % 2 == 0 else .55
            P.torno(s * 1.62, o, [(.17, -10. if k > 3 else -4.), (.15, alto), (0, alto + .04)], 'oscura', 7)
            if NIV() == 0:
                P.torno(s * 1.62, o, [(.185, .3), (.185, .45)], 'soga', 7)
        P.caja(-1.8, 1.8, o - .1, o + .1, -.62, -.4, 'oscura')
        if k > 4 and NIV() < 2:
            for s in (-1, 1):
                P.tubo([(-s * 1.55, -o, -3.6), (s * 1.55, -o, -.6)], [.07, .07], 'oscura', 4)
    # Cabeza en T, con lugar para la bodega
    P.caja(-10, 8, L, L + 9, -.12, 0, 'gastada')
    P.caja(-10, 8, L - .1, L + 9.1, -.45, -.12, 'oscura', sin='t')
    for u in (-9.6, -5.5, -1.5, 3, 7.6):
        for o in (L + .5, L + 4.5, L + 8.5):
            P.torno(u, o, [(.19, -11), (.17, .7 if o > L + 8 or u in (-9.6, 7.6) else -.1)], 'oscura', 7)
    # Un tramo de barandal que alguien reparó, y una banca
    for k in range(5):
        P.caja(-1.62 - .05, -1.62 + .05, 30.5 + 2 * k - .05, 30.5 + 2 * k + .05, 0, 1., 'd_azul')
    P.caja(-1.66, -1.58, 30.5, 38.5, .92, 1.02, 'd_azul'), P.caja(-1.65, -1.59, 30.5, 38.5, .5, .58, 'd_azul')
    P.caja(1.05, 1.5, 47.5, 49.8, .4, .47, 'd_azul'), P.caja(1.42, 1.5, 47.5, 49.8, .47, .95, 'd_azul')
    for o in (47.7, 49.6):
        P.caja(1.1, 1.45, o - .05, o + .05, 0, .4, 'oscura')
    # Escalera al agua
    for k in range(9):
        P.caja(7.9, 8.15, L + 3.2, L + 3.9, -2.8 + .32 * k, -2.73 + .32 * k, 'gastada')
    return P


def bodega_muelle():
    r = random.Random(12)
    P = kit.Pieza()
    m = 'd_rojo'
    cubo(P, r, -3.4, 3.4, -6, 0, 0, 3.2, m, 'p_blanco', 'd_blanco', 't', '.v', 'v.', 'v.v', None, 'plano')
    teja_frente(P, -3.4, 3.4, -6, 0, 3.2, 2.3, 'lam_gris', m, .5)
    P.caja(-.75, .75, .0, .08, 3.7, 4.8, 'd_blanco')
    P.caja(-.09, .09, 0, 1.5, 4.95, 5.12, 'oscura')
    P.tubo([(0, -1.35, 5.), (0, -1.35, 2.2)], [.02, .02], 'soga', 4)
    for s in (-1, 1):
        P.caja(s * 3.42 - .09, s * 3.42 + .09, -.07, .05, 0, 3.25, 'p_blanco')
        P.torno(s * 2.5, .35, [(.3, 0), (.36, .4), (.3, .8), (0, .8)], 'p_azul' if s > 0 else 'cruda', 10)
    # Salvavidas
    P.torno(0, 0, [(0, 0), (0, .01)], 'p_blanco', 4)
    for k in range(12):
        t0, t1 = TAU * k / 12, TAU * (k + 1) / 12
        P.cara([(-2.4 + R * math.cos(t), -.06, 2. + R * math.sin(t)) for R, t in ((.24, t0), (.42, t0), (.42, t1), (.24, t1))], 'p_blanco' if k % 3 else 'p_rojo')
    return P


def pez(P, u, o, z, L, mat, giro=0.):
    c, s = math.cos(giro), math.sin(giro)
    q = lambda a, b, h: (u + a * c - b * s, -(o + a * s + b * c), z + h)
    P.cara([q(-L / 2, 0, .02), q(-L * .1, L * .15, .05), q(L * .32, 0, .03), q(-L * .1, -L * .15, .05)], mat)
    P.cara([q(L * .3, 0, .03), q(L / 2, L * .12, .03), q(L / 2, -L * .12, .03)], mat)


def mercado():
    """Mercado de pescado: tres bóvedas sobre arcos, abierto por todos lados"""
    r = random.Random(21)
    P = kit.Pieza()
    W, D, a = 21., 11., 4.2
    P.caja(-W / 2 - 1, W / 2 + 1, -D - .3, 1, -1.5, .15, 'piedra_c', 'laja')
    for q, n, L, o in ((0, 6, W, 0), (2, 6, W, D), (1, 3, D, W / 2), (3, 3, D, W / 2)):
        Q = kit.Pieza()
        k = L / n
        for i in range(n):
            u = -L / 2 + k * i
            for oo in (o, o - .5) if NIV() == 0 else (o,):
                Q.vano(u, u + k, .15, a, oo, u + k / 2, k - .7, .15, 2.1, 'k_blanca', None if NIV() == 0 else 'sombra', .5 if oo == o else .01, 'medio', n=10)
            if q == 0:
                Q.rosca(u + k / 2, k - .7, 2.1, o, .16, .05, 'z_azul', 'medio', 10)
        Q.caja(-L / 2 - .06, L / 2 + .06, o - .55, o + .08, a, a + .25, 'z_azul')
        junta(P, Q, q, 0, -D / 2 if q in (1, 3) else 0)
    for k in range(3):
        u0 = -W / 2 + W / 3 * k
        boveda(P, u0 + .1, u0 + W / 3 - .1, -D, 0, a + .25, .55, 'k_blanca')
        c = u0 + W / 6
        rot(P, c, .04, a + 1., .55, 'z_azul', 16), rot(P, c, .07, a + 1., .42, 'vidrio', 16)
    P.caja(-W / 2 + .3, W / 2 - .3, -D + .3, -.3, a - .1, a, 'k_blanca')
    # Mostradores con hielo, pescado y toldillos adentro
    for u in (-6.8, 0., 6.8):
        for o in (-3.2, -7.8):
            P.caja(u - 2.2, u + 2.2, o - .55, o + .55, .15, 1., 'z_azul' if u else 'z_turquesa', 'hielo')
            if NIV() == 0:
                for k in range(9):
                    pez(P, u - 1.9 + .47 * k, o + r.uniform(-.2, .25), 1.02, r.uniform(.4, .62), r.choice(['pescado', 'pescado', 'pescado_r']), r.uniform(1.1, 1.9))
    for u in (-9.2, 9.4):
        P.caja(u - .4, u + .4, .25, .85, .15, .75, 'cruda'), P.caja(u - .35, u + .35, .3, .8, .75, 1.2, 'gastada')
    # Bacalao de lámina: la seña del mercado
    P.caja(-.05, .05, -.3, .1, a + 2.1, a + 3.7, 'p_marino')
    ec.silueta(P, [(-1.6, a + 4.1), (-.6, a + 3.6), (.5, a + 3.7), (1.3, a + 4.1), (1.9, a + 3.6), (1.8, a + 4.8), (1.3, a + 4.3), (.5, a + 4.7), (-.7, a + 4.7)], -.14, -.04, 'p_marino')
    rot(P, -1.05, -.02, a + 4.25, .08, 'p_blanco', 8)
    return P


def choque_mercado():
    W, D = 21., 11.
    lista = [[-W / 2 - 1, W / 2 + 1, -D - .3, 1, -1.5, .15], [-W / 2, W / 2, -D, 0, 4., 5.5]]
    for i in range(7):
        u = -W / 2 + 3.5 * i
        for o in (-.25, -D + .25):
            lista.append([u - .35, u + .35, o - .25, o + .25, 0, 4.2])
    for i in range(1, 3):
        for u in (-W / 2 + .25, W / 2 - .25):
            lista.append([u - .25, u + .25, -D / 3 * i - .35, -D / 3 * i + .35, 0, 4.2])
    for u in (-6.8, 0., 6.8):
        for o in (-3.2, -7.8):
            lista.append([u - 2.2, u + 2.2, o - .55, o + .55, 0, 1.])
    return lista


def fonda():
    """Fonda sobre pilotes con techo de palapa y terraza al mar. z = 0 es el piso de tablas"""
    r = random.Random(33)
    P = kit.Pieza()
    W, D = 15., 12.
    P.caja(-W / 2, W / 2, -D / 2, D / 2, -.15, 0, 'gastada')
    P.caja(-W / 2 + .1, W / 2 - .1, -D / 2 + .1, D / 2 - .1, -.42, -.15, 'oscura', sin='t')
    for i in range(6):
        for j in range(5):
            u, o = -W / 2 + .3 + (W - .6) * i / 5, -D / 2 + .3 + (D - .6) * j / 4
            P.torno(u, o, [(.17, -7.5), (.15, -.4)], 'oscura', 7)
    # Pasarela a la arena
    P.caja(-1.1, 1.1, -D / 2 - 17, -D / 2, -.14, 0, 'gastada')
    for k in range(5):
        for s in (-1, 1):
            P.caja(s * 1.05 - .08, s * 1.05 + .08, -D / 2 - 16.5 + 3.6 * k - .08, -D / 2 - 16.5 + 3.6 * k + .08, -4.5, .95, 'oscura')
    for s in (-1, 1):
        P.caja(s * 1.05 - .04, s * 1.05 + .04, -D / 2 - 16.5, -D / 2, .87, .95, 'd_turquesa')
    # Cocina y barra
    cubo(P, r, -W / 2 + .5, -W / 2 + 6., -D / 2 + .5, 2., 0, 2.9, 'd_turquesa', 'p_blanco', 'd_mostaza', 'vPv', 'v.', 'c.', 'vP', None, 'plano')
    P.caja(-W / 2 + 6., -W / 2 + 6.7, -2.5, 1.4, 0, 1.05, 'd_mostaza', 'cruda')
    # Postes y palapa a cuatro aguas
    for u in (-W / 2 + .4, -W / 6, W / 6, W / 2 - .4):
        for o in (-D / 2 + .4, 2.6):
            P.torno(u, o, [(.11, 0), (.1, 3.)], 'cruda', 7)
    P.tronco((-W / 2 - .7, W / 2 + .7, -D / 2 - .7, 3.6), 2.75, (-W / 2 + 3.3, W / 2 - 3.3, -1.75, -1.25), 6.3, 'palapa')
    P.tronco((-W / 2 - .75, W / 2 + .75, -D / 2 - .75, 3.65), 2.5, (-W / 2 - .7, W / 2 + .7, -D / 2 - .7, 3.6), 2.78, 'palapa', sin='t')
    P.tubo([(-W / 2 + 3., 1.5, 6.32), (W / 2 - 3., 1.5, 6.32)], [.24, .24], 'palapa', 8)
    # Barandal
    def baranda(a, b):
        L = math.hypot(b[0] - a[0], b[1] - a[1])
        n = max(2, round(L / 1.6))
        for k in range(n + 1):
            u, o = a[0] + (b[0] - a[0]) * k / n, a[1] + (b[1] - a[1]) * k / n
            P.caja(u - .05, u + .05, o - .05, o + .05, 0, 1., 'd_turquesa')
        for z in (.5, .95):
            P.caja(min(a[0], b[0]) - .03, max(a[0], b[0]) + .03, min(a[1], b[1]) - .03, max(a[1], b[1]) + .03, z, z + .08, 'd_turquesa')
    e = .08
    baranda((-W / 2 + e, D / 2 - e), (W / 2 - e, D / 2 - e)), baranda((W / 2 - e, -D / 2 + e), (W / 2 - e, D / 2 - e)), baranda((-W / 2 + e, 2.4), (-W / 2 + e, D / 2 - e))
    baranda((1.3, -D / 2 + e), (W / 2 - e, -D / 2 + e))
    # Mesas y focos colgados
    for k, (u, o, s) in enumerate(((-5., 4.4, True), (-1.4, 4.3, True), (2.4, 4.5, True), (5.6, 4.2, True), (2., .6, False), (5.2, .4, False), (2.6, -3.4, False), (5.6, -3.2, False))):
        junta(P, ds.mesa(random.Random(50 + k), s), 0, u, o)
    for k in range(8):
        t = k / 7
        u, z = -W / 2 + .4 + (W - .8) * t, 2.7 - .35 * math.sin(math.pi * ((t * 3) % 1))
        P.torno(u, 3.7, [(0, z - .16), (.09, z - .08), (.05, z)], 'luz', 6)
    # Letrero sin letras: una langosta roja
    P.caja(-2.2, 2.2, 3.72, 3.8, 2.9, 3.9, 'd_blanco')
    ec.silueta(P, [(-1.4, 3.3), (-.5, 3.18), (.9, 3.3), (1.5, 3.05), (1.5, 3.75), (.9, 3.5), (-.5, 3.62), (-1.4, 3.5)], 3.8, 3.86, 'p_rojo')
    return P


def casco(P, r, L, B, H, fuera, borda, dentro='cruda', x=0., y=0., z=0., bancas=3, giro=0., ladeo=0., remos=True):
    """Bote de tablas; L a lo largo de u"""
    n = (10, 6, 4)[NIV()]
    Q = kit.Pieza()
    fila = []
    for i in range(n + 1):
        t = -1 + 2 * i / n
        b = B / 2 * max(.02, 1 - abs(t) ** (2.4 if t > 0 else 5.)) * (1 if t > 0 else .96)
        if t < -.99:
            b = B * .3
        h = H * (.86 + .3 * t * t * (1.25 if t > 0 else .7))
        q = L / 2 * t
        fila.append([(q, -b, h), (q - .04 * t, -b * .74, H * .3 + .1 * H * t * t), (q - .1 * t * L * .3, 0, H * .32 * max(0, abs(t) - .55)), (q - .04 * t, b * .74, H * .3 + .1 * H * t * t), (q, b, h)])
    pts = [p for f in fila for p in f]
    Q.malla(pts, [(i * 5 + k, i * 5 + k + 1, (i + 1) * 5 + k + 1, (i + 1) * 5 + k) for i in range(n) for k in range(4)], fuera, None, True)
    Q.cara(fila[0], fuera)
    for i in range(n):
        for k, s in ((0, 1), (4, -1)):
            a, b = Vector(fila[i][k]), Vector(fila[i + 1][k])
            d = Vector((0, s * .1, 0))
            u = Vector((0, 0, .07))
            Q.cara([a - d * .4 + u, b - d * .4 + u, b + d + u, a + d + u], borda)
            Q.cara([a - d * .4 - u, b - d * .4 - u, b - d * .4 + u, a - d * .4 + u], borda)
    Q.cara([(-L * .46, -B * .26, H * .34), (L * .3, -B * .3, H * .34), (L * .3, B * .3, H * .34), (-L * .46, B * .26, H * .34)], dentro)
    for k in range(bancas):
        q = -L * .32 + L * .56 * k / max(1, bancas - 1)
        Q.caja(q - .14, q + .14, -B * .44, B * .44, H * .66, H * .72, dentro)
    if remos and NIV() == 0:
        for s in (-1, 1):
            Q.tubo([(-L * .3, s * B * .2, H * .78), (L * .3, s * B * .24, H * .8)], [.03, .03], 'gastada', 4)
            Q.caja(L * .3, L * .3 + .5, -s * B * .24 - .09, -s * B * .24 + .09, H * .78, H * .82, 'gastada')
    if ladeo:
        c, s = math.cos(ladeo), math.sin(ladeo)
        Q.v = [(a, b * c - k * s, b * s + k * c) for a, b, k in Q.v]
        b0 = min(k for _, _, k in Q.v)
        Q.v = [(a, b, k - b0) for a, b, k in Q.v]
    junta(P, Q, 0, x, y, z, ang=giro)


def astillero():
    """Cobertizo donde se arma un barco: costillas a la vista"""
    r = random.Random(41)
    P = kit.Pieza()
    W, D, a = 12., 17., 5.4
    for u in (-W / 2, W / 2):
        for k in range(5):
            o = -D + D * k / 4
            P.caja(u - .16, u + .16, o - .16, o + .16, -1., a, 'cruda')
            s = 1 if u > 0 else -1
            P.tubo([(u, -o, a - 1.4), (u - s * 1.4, -o, a)], [.08, .08], 'cruda', 4)
    for k in range(5):
        o = -D + D * k / 4
        P.caja(-W / 2, W / 2, o - .1, o + .1, a - .05, a + .22, 'cruda')
        for s in (-1, 1):
            P.tubo([(s * W / 2, -o, a + .2), (0, -o, a + 2.9)], [.09, .09], 'cruda', 4)
    teja_frente(P, -W / 2, W / 2, -D, 0, a + .2, 2.9, 'lam_roja', None, .6)
    # Atrás y un lado cerrados con tablas
    P.caja(-W / 2, W / 2, -D - .1, -D, 0, a, 'd_gris')
    P.caja(-W / 2 - .06, -W / 2 + .04, -D, -D * .45, 0, a * .6, 'gastada')
    # Quilla y costillas
    q = lambda t: 1 - abs(t) ** 2.6
    P.caja(-.14, .14, -14.6, -1.4, .75, 1.05, 'oscura')
    P.tubo([(0, 1.4, 1.), (0, .7, 1.8), (0, .1, 3.6)], [.14, .14, .11], 'oscura', 5)
    for k in range(13):
        t = -1 + 2 * k / 12
        o, b = -8 + 6.2 * t, 2.1 * max(.12, q(t))
        h = 2.6 + .8 * t * t
        for s in (-1, 1):
            P.tubo([(0, -o, .95), (s * b * .75, -o, 1.35), (s * b, -o, h * .75), (s * b * 1.04, -o, h + .4)], [.07] * 4, 'cruda', 4)
    for z, f in ((1.35, .76), (1.8, .9)):
        for s in (-1, 1):
            pts = [(s * 2.1 * f * max(.12, q(-1 + k / 5)), 8 - 6.2 * (-1 + k / 5), z + .1 * (k - 5) ** 2 / 9) for k in range(11)]
            for p0, p1 in zip(pts, pts[1:]):
                P.cara([p0, p1, (p1[0] * 1.03, p1[1], p1[2] + .38), (p0[0] * 1.03, p0[1], p0[2] + .38)], 'cruda')
    for o in (-3, -7, -11):
        P.caja(-1.7, 1.7, o - .15, o + .15, 0, .3, 'oscura'), P.caja(-.35, .35, o - .15, o + .15, .3, .75, 'oscura')
        for s in (-1, 1):
            P.tubo([(s * 2.9, -o, 0), (s * 1.9, -o, 1.8)], [.07, .07], 'gastada', 4)
    # Banco de trabajo y tablones
    P.caja(-5.4, -4.4, -13, -8.6, .8, .92, 'cruda')
    for o in (-12.6, -9.):
        P.caja(-5.3, -4.5, o - .08, o + .08, 0, .8, 'oscura')
    for k in range(5):
        P.caja(4.2 + .05 * k, 5.4, -14, -7 + .2 * k, .12 * k, .12 * k + .1, r.choice(['cruda', 'gastada']))
    return P


def molino(sem, color):
    def arma():
        r = random.Random(sem)
        P = kit.Pieza()
        h = 7.4 + .8 * (sem % 2)
        P.torno(0, 0, [(3.5, -1), (3.35, 0), (2.75, h), (2.95, h + .08), (2.95, h + .3)], 'k_blanca', 20)
        P.torno(0, 0, [(3.41, 0), (3.33, .9)], 'z_' + color, 20)
        P.torno(0, 0, [(3.35, h + .2), (2.6, h + 1.3), (.5, h + 3.6), (.12, h + 4.1), (0, h + 4.2)], 'palapa', 16)
        Q = kit.Pieza()
        abre(Q, r, 'p', -.85, .85, 0, 2.8, 3.42, 'k_blanca', 'p_' + color, 'd_' + color)
        Q.caja(-.85, .85, 2.7, 3.4, 0, 2.8, 'k_blanca', sin='f')
        for k in range(3):
            Q.caja(-1.1, 1.1, 3.4, 4.6 - .35 * k, -.5, -.17 + .17 * k, 'laja')
        junta(P, Q)
        for a, z in ((.9, 4.), (-1., 5.2), (2.4, 3.2)):
            Q = kit.Pieza()
            o = 3.4 - .6 * (z + .5) / h + .02
            Q.caja(-.42, .42, o - .4, o, z - .08, z + 1.08, 'p_' + color), Q.caja(-.32, .32, o - .3, o + .02, z, z + 1., 'vidrio')
            junta(P, Q, ang=a)
        return P
    return arma


def aspas():
    """Rueda de diez velas; va aparte para que dé vueltas"""
    P = kit.Pieza()
    P.tubo([(0, 1.4, 0), (0, -.35, 0)], [.13, .13], 'oscura', 8)
    n = 10
    for k in range(n):
        a, b = TAU * k / n, TAU * (k + .62) / n
        p, q = Vector((math.cos(a), 0, math.sin(a))), Vector((math.cos(b), 0, math.sin(b)))
        P.tubo([(0, 0, 0), tuple(p * 4.4)], [.05, .035], 'cruda', 4)
        P.cara([tuple(p * 1.3 + Vector((0, -.02, 0))), tuple(p * 4.1 + Vector((0, -.02, 0))), tuple(q * 3.3 + Vector((0, .3, 0)))], 'tela_b')
        c = Vector((math.cos(a + TAU / n), 0, math.sin(a + TAU / n)))
        P.tubo([tuple(p * 4.35), tuple(c * 4.35)], [.015, .015], 'soga', 3)
    return P


def ballena():
    """Arco de dos quijadas de ballena: la entrada a la playa"""
    P = kit.Pieza()
    for s in (-1, 1):
        P.caja(s * 3. - .6, s * 3. + .6, -.6, .6, -1.5, .7, 'piedra_c')
        pts = []
        for k in range(11):
            t = k / 10
            pts.append((s * (3.05 * math.cos(t * math.pi / 2) ** .62 + .12), .25 * math.sin(math.pi * t), .5 + 6.6 * math.sin(t * math.pi / 2)))
        P.tubo(pts, [.34 - .16 * k / 10 + .05 * math.sin(k * 1.1) for k in range(11)], 'hueso_b', 9)
    P.tubo([(-.5, 0, 7.1), (0, 0, 7.18), (.5, 0, 7.1)], [.14, .2, .14], 'hueso_b', 7)
    P.tubo([(0, 0, 7.), (0, 0, 6.1)], [.02, .02], 'soga', 4)
    P.torno(0, 0, [(0, 5.55), (.16, 5.6), (.2, 5.85), (.12, 6.1), (0, 6.12)], 'luz', 8)
    return P


def lavaderos():
    """Lavaderos del pueblo: pila larga con techito de teja y chorros"""
    r = random.Random(18)
    P = kit.Pieza()
    P.caja(-4.6, 4.6, -3.2, 1.2, -.6, .12, 'piedra_c', 'laja')
    P.caja(-4.2, 4.2, -2.7, -2.4, .12, 3., 'k_blanca')
    P.caja(-4.2, 4.2, -2.42, -2.36, .12, 1.7, 'z_azul')
    P.caja(-4., 4., -2.4, -1.2, .12, .85, 'k_blanca', 'agua')
    for s in (-1, 1):
        P.caja(-4., 4., -1.75 + s * .55 - .1, -1.75 + s * .55 + .1, .12, .98, 'piedra_c')
    for k in range(5):
        u = -3.2 + 1.6 * k
        P.tronco((u - .5, u + .5, -1.2, -.45), .7, (u - .5, u + .5, -1.2, -.45), .95, 'piedra_c')
        P.caja(u - .35, u + .35, -1., -.6, .12, .7, 'k_blanca')
        P.torno(u, -2.35, [(.1, 1.2), (.12, 1.35), (0, 1.45)], 'L_cobrizo', 6)
    for u in (-4., 0, 4.):
        P.caja(u - .1, u + .1, .1, .3, .12, 2.7, 'cruda')
    P.cara([(-4.7, 2.95, 3.6), (4.7, 2.95, 3.6), (4.7, -.75, 2.65), (-4.7, -.75, 2.65)], 'teja')
    P.cara([(-4.7, 2.95, 3.5), (4.7, 2.95, 3.5), (4.7, -.75, 2.55), (-4.7, -.75, 2.55)], 'cruda')
    P.caja(-4.7, 4.7, .68, .76, 2.5, 2.68, 'cruda')
    P.caja(1., 1.8, -.2, .4, .12, .5, 'cruda')
    ec.bola(P, r, 1.4, .1, .55, .32, 'tela_b', 7)
    return P


def kiosco():
    """Nevería redonda de la plaza"""
    r = random.Random(4)
    P = kit.Pieza()
    P.torno(0, 0, [(1.9, 0), (1.9, .12), (0, .12)], 'laja', 8)
    P.torno(0, 0, [(1.5, .12), (1.5, 1.1), (1.7, 1.12), (1.7, 1.2), (0, 1.2)], 'd_blanco', 8, giro=TAU / 16)
    for k in range(8):
        t = TAU * k / 8
        P.caja(1.42 * math.sin(t) - .05, 1.42 * math.sin(t) + .05, 1.42 * math.cos(t) - .05, 1.42 * math.cos(t) + .05, 1.2, 2.5, 'p_azul')
        P.torno(0, 0, [(2.3, 2.35), (.2, 3.5)], 'tela_a' if k % 2 else 'tela_b', 1, t, t + TAU / 8)
        P.torno(0, 0, [(2.3, 2.1), (2.3, 2.35)], 'tela_b' if k % 2 else 'tela_a', 1, t, t + TAU / 8)
    P.torno(0, 0, [(.25, 3.45), (.5, 3.9), (.42, 4.2), (0, 4.45)], 'k_rosa', 10)
    P.torno(0, 0, [(.02, 2.6), (.26, 3.5)], 'cruda', 8)
    return P


C.modelo('capilla', capilla, grupo='unico', hundido=9., choque=[[-4.3, 4.3, -13, 0, 0, 7.5], [-5.6, 5.6, -19.5, -12.5, 0, 8.5], [-5.6, 5.6, 0, 2.3, -.5, .3]])
C.modelo('faro', faro, grupo='unico', cimiento=None, choque=[[-3., 3., -3., 3., -1, 20], [-5, 5, -5, 5, -3, .5], [-11.6, -4.4, -6.5, -1.5, -2, 4]])
C.modelo('muelle', muelle, grupo='unico', cimiento=None, choque=[[-1.75, 1.75, 0, 84, -.5, 0], [-10, 8, 84, 93, -.5, 0]])
C.modelo('bodega_muelle', bodega_muelle, grupo='unico', cimiento=None)
C.modelo('mercado', mercado, grupo='unico', cimiento=None, choque=choque_mercado())
C.modelo('fonda', fonda, grupo='unico', cimiento=None, choque='malla')
C.modelo('astillero', astillero, grupo='unico', cimiento=None, choque=[[-2.2, 2.2, -14.6, -1.2, 0, 3.4], [-6.1, 6.1, -17.1, -16.9, 0, 5], [-6.2, -5.8, -17, 0, 0, 3], [5.8, 6.2, -17, 0, 0, 3]])
C.modelo('molino_azul', molino(61, 'azul'), grupo='unico', cimiento=None)
C.modelo('molino_rojo', molino(62, 'rojo'), grupo='unico', cimiento=None)
C.modelo('aspas', aspas, grupo='unico', cimiento=None, choque=None)
C.modelo('ballena', ballena, grupo='unico', cimiento=None, choque=[[-3.6, -2.4, -.6, .6, -1, 5], [2.4, 3.6, -.6, .6, -1, 5]])
C.modelo('lavaderos', lavaderos, grupo='unico', cimiento=None)
C.modelo('kiosco', kiosco, grupo='unico', cimiento=None)


# ---------------------------------------------------------------- cosas de la playa y de la calle
def suelto(nombre, f, sem, *arg, **op):
    def arma():
        r = random.Random(sem)
        P = kit.Pieza()
        f(P, r, *arg)
        return P
    op.setdefault('grupo', 'unico')
    op.setdefault('cimiento', None)
    C.modelo(nombre, arma, **op)


PINTA = [('d_azul', 'p_blanco'), ('d_blanco', 'p_azul'), ('d_rojo', 'p_blanco'), ('d_turquesa', 'p_mostaza'), ('d_mostaza', 'p_marino'), ('d_blanco', 'p_rojo'), ('d_verde', 'p_blanco'), ('d_marino', 'p_mostaza')]


def bote(P, r, k):
    a, b = PINTA[k]
    casco(P, r, r.uniform(4.6, 5.8), r.uniform(1.6, 1.95), r.uniform(.8, .95), a, b, ladeo=r.choice([-.2, .22, .12]))
    P.tubo([(2.3, 0, .8), (3.1, -.3, .1), (4.1, -.8, .03)], [.025] * 3, 'soga', 3)


def botes(P, r, k):
    """Tres botes varados juntos, uno boca abajo sobre maderos"""
    for q in range(2):
        a, b = PINTA[(k + 3 * q) % 8]
        casco(P, r, r.uniform(4.6, 5.6), 1.75, .88, a, b, x=r.uniform(-.8, .8), y=2.5 * q + r.uniform(-.2, .2), giro=r.uniform(-.1, .2) + math.pi / 2 * 0, ladeo=r.choice([-.18, .2]))
    Q = kit.Pieza()
    a, b = PINTA[(k + 5) % 8]
    casco(Q, r, 4.8, 1.7, .85, a, b, bancas=0, remos=False)
    Q.v = [(x, -y, 1.35 - z) for x, y, z in Q.v]
    junta(P, Q, 0, .4, -2.7, 0, ang=.12)
    for x in (-1.2, 1.6):
        P.caja(x - .1, x + .1, -3.5, -1.9, 0, .36, 'oscura')


def barca(P, r, k):
    """Barca de pesca a flote: caseta, mástil y redes. z = 0 es el agua"""
    a, b = PINTA[k]
    L = 8.6 + k * .5
    casco(P, r, L, 2.9, 1.75, a, b, z=-.6, bancas=0, remos=False, dentro='gastada')
    P.cara([(-L * .44, -1.05, .55), (L * .3, -1.15, .6), (L * .3, 1.15, .6), (-L * .44, 1.05, .55)], 'gastada')
    x = L * (.12 if k % 2 else -.16)
    P.caja(x - .95, x + .95, -.85, .85, .55, 2.35, 'd_blanco')
    P.caja(x - 1.15, x + 1.15, -1., 1., 2.35, 2.47, b)
    for s in (-1, 1):
        P.caja(x - .6, x + .6, s * .86 - .02, s * .86 + .02, 1.45, 2.05, 'vidrio')
        P.caja(x + s * .96 - .02, x + s * .96 + .02, -.55, .55, 1.45, 2.05, 'vidrio')
    m = x + (1.6 if k % 2 == 0 else -1.6)
    P.tubo([(m, 0, .5), (m, 0, 5.4)], [.07, .04], 'cruda', 6)
    P.tubo([(m, 0, 1.9), (m - 2.4 * (1 if m > x else -1), 0, 3.4)], [.05, .035], 'cruda', 5)
    for q in (L * .48, -L * .47):
        P.tubo([(m, 0, 5.3), (q, 0, 1.3)], [.012, .012], 'soga', 3)
    for q in range(4):
        ec.bola(P, r, -L * .3 + .3 * q, r.uniform(-.4, .4), .72, .26, r.choice(['red_v', 'red_n', 'corcho']), 6)
    for s in (-1, 1):
        for q in (-.25, .1):
            P.torno(L * q, s * 1.5, [(.05, .3), (.17, .4), (.17, .75), (.05, .85)], 'p_blanco', 7)


def malla_red(P, a, b, z0, z1, mat, paso=.42):
    """Red tendida entre dos puntos (u, o): hilos en rombo con su relinga de corchos"""
    L = math.hypot(b[0] - a[0], b[1] - a[1])
    f = lambda s, z: (a[0] + (b[0] - a[0]) * s / L, -(a[1] + (b[1] - a[1]) * s / L), z - .35 * math.sin(math.pi * s / L) * (z - z0) / (z1 - z0))
    h = z1 - z0
    g = .018
    for d in (1, -1):
        s = -h
        while s < L:
            s0, s1 = max(0, s), min(L, s + h)
            q0, q1 = z0 + (s0 - s), z0 + (s1 - s)
            if d < 0:
                q0, q1 = z1 - (s0 - s), z1 - (s1 - s)
            if s1 - s0 > .1:
                A, B = f(s0, q0), f(s1, q1)
                P.cara([A, B, (B[0], B[1], B[2] + g * 1.6), (A[0], A[1], A[2] + g * 1.6)], mat)
            s += paso
    n = 10
    for z in (z1, z0):
        P.tubo([f(L * k / n, z) for k in range(n + 1)], [.02] * (n + 1), 'soga', 3)
    if NIV() == 0:
        for k in range(1, n):
            P.torno(*(lambda p: (p[0], -p[1]))(f(L * k / n, z1)), [(.0, f(L * k / n, z1)[2] - .06), (.07, f(L * k / n, z1)[2]), (0, f(L * k / n, z1)[2] + .06)], 'corcho', 5)


def redes(P, r, k):
    """Redes a secar en palos"""
    n = 2 + k % 2
    mats = ['red_v', 'red_n', 'soga', 'red_v']
    x, o = -n * 2.1, 0.
    pts = [(x + 4.2 * q, (-.8 if q % 2 else .8) * (1 if k < 2 else .3)) for q in range(n + 1)]
    for u, o in pts:
        P.tubo([(u, -o, -.5), (u + r.uniform(-.12, .12), -o, 2.5)], [.07, .05], 'cruda', 5)
    for q, (a, b) in enumerate(zip(pts, pts[1:])):
        malla_red(P, a, b, .45, 2.3, mats[(k + q) % 4])
    for _ in range(5):
        ec.bola(P, r, x + r.uniform(0, 2), 1.2 + r.uniform(-.3, .3), .12, r.uniform(.2, .34), mats[k], 6)


def sombrillas(P, r, k):
    T = ['tela_a', 'tela_c', 'tela_d', 'tela_e', 'tela_f']
    for q in range(3):
        u, o = -3.4 + 3.4 * q + r.uniform(-.5, .5), r.uniform(-1.2, 1.2)
        c, i = T[(k + q * 2) % 5], r.uniform(-.12, .12)
        P.tubo([(u, -o, -.3), (u + i * 2.3, -o, 2.25)], [.03, .03], 'gastada', 5)
        for j in range(8):
            Q = kit.Pieza()
            Q.torno(0, 0, [(1.35, 1.88), (.7, 2.2), (0, 2.34)], c if j % 2 else 'tela_b', 1, TAU * j / 8, TAU * (j + 1) / 8)
            junta(P, Q, 0, u + i * 2.2, o)
        for s in (-1, 1):
            x, y = u + s * .75, o + .5
            if r.random() < .55:
                P.caja(x - .35, x + .35, y - .95, y + .95, .0, .03, r.choice(T))
            else:
                P.caja(x - .33, x + .33, y - .4, y + .9, .26, .32, 'd_blanco')
                P.tronco((x - .33, x + .33, y - .46, y - .4), .3, (x - .33, x + .33, y - 1., y - .94), .95, 'd_blanco')
                for e in (-.3, .3):
                    P.caja(x + e - .03, x + e + .03, y - .4, y + .85, 0, .28, 'd_blanco')


def mesas(P, r, k):
    for q in range(2 + k % 2):
        junta(P, ds.mesa(random.Random(80 + 7 * k + q), k != 1 or q == 0), 0, -2.6 + 2.7 * q, r.uniform(-.5, .5))


def tendedero(P, r, k):
    n = 2 + k % 2
    x = -n * 2.3
    for q in range(n + 1):
        P.tubo([(x + 4.6 * q, 0, -.6), (x + 4.6 * q + r.uniform(-.1, .1), 0, 2.6)], [.06, .05], 'cruda', 5)
    for q in range(n):
        ropa(P, r, (x + 4.6 * q, 0), (x + 4.6 * (q + 1), 0), 2.5, r.choice([5, 6, 7]), 1.05)


def puesto(P, r, k):
    """Puesto con toldo: pescado, cocos o canastas"""
    A = ['tela_a', 'tela_c', 'tela_e', 'tela_d'][k % 4]
    w = 2.6 + .3 * (k % 3)
    for x in (-w / 2, w / 2):
        for o, h in ((.8, 2.15), (-.8, 2.6)):
            P.caja(x - .04, x + .04, o - .04, o + .04, 0, h, 'cruda')
    ec.toldo(P, -w / 2 - .2, w / 2 + .2, 2.65, -.95, 2.2, A, 'tela_b')
    P.caja(-w / 2, w / 2, -.35, .6, 0, .85, ['d_azul', 'd_blanco', 'd_turquesa', 'cruda'][k % 4], 'hielo' if k % 2 == 0 else 'cruda')
    if NIV() == 0:
        for q in range(8):
            u = -w / 2 + w * (q + .5) / 8
            if k % 2 == 0:
                pez(P, u, r.uniform(0, .25), .87, r.uniform(.35, .6), r.choice(['pescado', 'pescado_r']), r.uniform(1.2, 1.8))
            else:
                ec.bola(P, r, u, r.uniform(0, .3), .98, .13, r.choice(['F4', 'F2', 'F3', 'F1']), 7)
    P.caja(w / 2 + .15, w / 2 + .7, -.3, .4, 0, .4, 'gastada')


def trebejos(P, r, k):
    """Cajas, barriles, cabos y nasas"""
    for q in range(4 + k % 3):
        u, o, a = r.uniform(-1.4, 1.2), r.uniform(-.7, .7), r.uniform(0, .6)
        if q % 2 == 0:
            Q = kit.Pieza()
            z = 0. if q < 3 else .45
            Q.caja(-.4, .4, -.28, .28, z, z + .42, r.choice(['cruda', 'gastada', 'd_azul']))
            junta(P, Q, 0, -1.1 + .75 * q * .8, o * .5, ang=a)
        else:
            P.torno(u, o + 1., [(.27, 0), (.34, .42), (.27, .85), (.2, .82), (0, .82)], r.choice(['p_azul', 'cruda', 'oscura']), 9)
    for q in range(3):
        P.torno(1.6, -.5, [(.34, .1 * q), (.4, .1 * q + .05), (.34, .1 * q + .1), (.2, .1 * q + .1)], 'soga', 10)


def farol(P, r, k):
    h = (3.4, 3.1, 3.7, 3.3)[k]
    if k == 2:
        # Poste de barco con dos linternas
        P.torno(0, 0, [(.14, 0), (.09, h)], 'd_blanco', 8)
        P.torno(0, 0, [(.15, 0), (.145, .8)], 'z_azul', 8)
        for s in (-1, 1):
            P.caja(*sorted((0, s * .7)), -.04, .04, h - .25, h - .17, 'd_blanco')
            P.torno(s * .65, 0, [(.0, h - .75), (.13, h - .7), (.16, h - .4), (.05, h - .28)], 'luz', 7)
        return
    c = ('p_marino', 'p_azul', '', 'fierro')[k]
    P.torno(0, 0, [(.2, 0), (.2, .25), (.07, .45), (.055, h - .1)], c, 8)
    P.torno(0, 0, [(.1, h - .1), (.17, h), (.21, h + .42)], 'luz', 6)
    P.torno(0, 0, [(.27, h + .42), (.05, h + .68), (0, h + .8)], c, 6)


def macetones(P, r, k):
    for q in range(3):
        u, R = -1.1 + 1.05 * q + r.uniform(-.1, .1), r.uniform(.26, .42)
        P.torno(u, r.uniform(-.2, .2), [(R * .65, 0), (R, R * 1.1), (R * .8, R * 1.7), (R * .9, R * 1.8)], r.choice(['barro', 'p_azul', 'p_blanco', 'barro']), 12)
        for _ in range(7):
            ec.bola(P, r, u + r.gauss(0, .16), r.gauss(0, .14), R * 1.9 + r.uniform(.0, .7), r.uniform(.17, .32), r.choice(['verde', 'verde', ['flor_m', 'flor_r', 'flor_a', 'flor_m'][k % 4]]), 7)


def banca(P, r, k):
    c = ('d_azul', 'd_blanco', 'k_blanca')[k]
    P.caja(-1.1, 1.1, -.25, .25, .4, .47, c), P.caja(-1.1, 1.1, -.3, -.23, .47, .95, c)
    for s in (-.85, .85):
        P.caja(s - .1, s + .1, -.25, .22, 0, .4, 'piedra_c')


def arco(P, r, k):
    """Cuarto que cruza un callejón: se pasa por debajo. Mide 3.4 de claro"""
    m, v = [('k_blanca', 'azul'), ('k_ocre', 'marino'), ('k_blanca', 'turquesa')][k]
    for o in (2.6, -2.6):
        P.vano(-2.5, 2.5, 0, 3.6, o, 0, 3.4, 0, 1.7, m, None, .3, 'medio', n=12)
    for s in (-1, 1):
        P.caja(*sorted((s * 1.7, s * 2.5)), -2.6, 2.6, 0, 2., m)
    boveda(P, -1.7, 1.7, -2.6, 2.6, 1.7, .98, m) if NIV() < 2 else None
    cubo(P, r, -2.5, 2.5, -2.6, 2.6, 3.55, 6.3, m, 'p_' + v, 'd_' + v, 'jv' if k else 'b', '.', '.', 'v', None)


def penas(P, r, k):
    """Peñas amontonadas: mojadas y oscuras abajo"""
    for q in range(9):
        R, u, o = r.uniform(.8, 2.3), r.uniform(-6.5, 6.5), r.uniform(-2.4, 2.4)
        n, m = 11, 6
        giro, z0 = r.uniform(0, TAU), r.uniform(-.3, .3) * R
        ax, ay, az = R * r.uniform(.9, 1.5), R * r.uniform(.8, 1.2), R * r.uniform(.5, .85)
        pts = []
        for i in range(m + 1):
            t = math.pi * i / m
            for j in range(n):
                a, e = TAU * j / n + giro, r.uniform(.8, 1.1) + .12 * math.sin(3 * (TAU * j / n) + q + i)
                pts.append((u + ax * e * math.sin(t) * math.cos(a), -(o + ay * e * math.sin(t) * math.sin(a)), z0 + az * e * math.cos(t)))
        for i in range(m):
            for j in range(n):
                P.cara([pts[i * n + j], pts[i * n + (j + 1) % n], pts[(i + 1) * n + (j + 1) % n], pts[(i + 1) * n + j]], 'pena_m' if i == m - 1 else ('pena_a', 'pena_b')[q % 2])


def matas(P, r, k):
    """Arriate con piedras a la orilla: lavanda, geranios o romero"""
    L = 2.2 + .5 * k
    for q in range(int(L / .42)):
        for s in (-1, 1):
            ec.bola(P, r, -L / 2 + .42 * q + .2, s * .62, .08, .2, 'piedra_c', 5)
    for q in range(int(9 * L / 2)):
        R = r.uniform(.26, .5)
        ec.bola(P, r, r.uniform(-L / 2, L / 2), r.uniform(-.4, .4), R * .8 + r.uniform(0, .35), R, r.choice(['verde', 'verde_o', 'verde', ['flor_m', 'flor_r', 'flor_a', 'flor_m'][k % 4]]), 7)


def tiestos(P, r, k):
    """Macetas a los dos lados de la escalinata; caben entre las alfardas"""
    for s in (-1, 1):
        R = r.uniform(.2, .27)
        u = s * 2.55
        P.torno(u, 0, [(R * .7, -.25), (R * 1.15, .42), (R, .45)], r.choice(['barro', 'p_blanco', 'p_azul']), 10)
        for _ in range(4):
            ec.bola(P, r, u + r.uniform(-.1, .1), r.uniform(-.1, .1), .62 + r.uniform(0, .3), r.uniform(.2, .3), r.choice(['flor_r', 'flor_m', 'verde']), 7)


def banderitas(P, r, k):
    """Cordeles de banderitas de lado a lado de la calle: u a lo ancho, 11.6 m"""
    for s in (-1, 1):
        P.tubo([(s * 5.8, 0, -.5), (s * 5.9, 0, 5.4)], [.08, .05], 'd_blanco', 6)
        P.torno(s * 5.9, 0, [(0, 5.35), (.12, 5.45), (0, 5.6)], 'p_azul', 6)
    for q in range(3):
        a, b = Vector((-5.9, 0, 5.3)), Vector((5.9, (q - 1) * 5.5, 5.3 if q == 1 else 4.6))
        if q != 1:
            P.tubo([tuple(b + Vector((0, 0, -5.2))), tuple(b)], [.07, .05], 'd_blanco', 6)
        f = lambda t: a.lerp(b, t) - Vector((0, 0, .75 * 4 * t * (1 - t)))
        P.tubo([tuple(f(i / 12)) for i in range(13)], [.012] * 13, 'soga', 3)
        for i in range(17):
            p, w = f((i + .6) / 18), f((i + 1.35) / 18)
            P.cara([tuple(p), tuple(w), tuple((p + w) / 2 - Vector((0, 0, .5)))], ['tela_a', 'tela_b', 'tela_c', 'tela_b', 'tela_d', 'tela_e'][(i + q + k) % 6])


for k in range(10):
    suelto(f'penas_{k}', penas, 740 + k, k, choque=[[-6, 6, -2, 2, -1, 1.]])
    if k < 6:
        suelto(f'tiestos_{k}', tiestos, 750 + k, k, choque=None)
for k in range(5):
    suelto(f'matas_{k}', matas, 760 + k, k, choque=None)
for k in range(4):
    suelto(f'banderitas_{k}', banderitas, 770 + k, k, choque=None)
for k in range(8):
    suelto(f'bote_{k}', bote, 600 + k, k)
for k in range(4):
    suelto(f'botes_{k}', botes, 620 + k, k)
    suelto(f'barca_{k}', barca, 630 + k, k)
    suelto(f'redes_{k}', redes, 640 + k, k, choque=None)
    suelto(f'mesas_{k}', mesas, 660 + k, k)
    suelto(f'tendedero_{k}', tendedero, 670 + k, k, choque=None)
    suelto(f'farol_{k}', farol, 700 + k, k)
    suelto(f'macetones_{k}', macetones, 710 + k, k)
for k in range(5):
    suelto(f'sombrillas_{k}', sombrillas, 650 + k, k, choque=None)
    suelto(f'puesto_{k}', puesto, 680 + k, k)
    suelto(f'trebejos_{k}', trebejos, 690 + k, k)
for k in range(3):
    suelto(f'banca_{k}', banca, 720 + k, k)
    suelto(f'arco_{k}', arco, 730 + k, k, choque=[[-2.5, -1.7, -2.6, 2.6, 0, 6.3], [1.7, 2.5, -2.6, 2.6, 0, 6.3], [-2.5, 2.5, -2.6, 2.6, 3.5, 6.3]])
C.guarda()
