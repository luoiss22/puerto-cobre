"""El Zoco: casas de tierra y cal, mercado con cúpula, caravasar, tinas de los curtidores, puestos y bultos.

    bash tools/ciudad/turno.sh modelos zoco
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kit
from kit import ds, ec

TAU = math.tau

# ---------------------------------------------------------------- materiales
MUROS = {'ocre': 'cfae7e', 'rosa': 'd3a48c', 'roja': 'bd8468', 'crema': 'e2d2b0', 'azafran': 'dbb576', 'palo': 'cfa794', 'cafe': 'b3907a',
         'arena': 'd8c09c', 'canela': 'c39a74', 'hueso': 'ebe0ca', 'encalada': 'efe9dc', 'cielo': 'bccbcd', 'salvia': 'c2c9b0', 'durazno': 'e3bc9c'}
TELAS = ['T1', 'T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'T8', 'T9']


def materiales():
    m = kit.material
    for n, c in MUROS.items():
        m('tierra_' + n, c, 'cal', .95, clase=kit.MURO)
    m('tierra_sillar', 'd3c09c', 'sillar', .9, clase=kit.MURO, metros=(3.6, 2.7))
    m('tierra_ladrillo', 'c29a80', 'ladrillo', .9, clase=kit.MURO, metros=(2.2, 1.4))
    m('z_piedra', 'a5967c', 'piedra', .92)
    m('z_yeso', 'e8dabd', 'cal', .92)
    m('z_cal', 'f1ece0', 'cal', .9)
    for n, c in (('z_azotea', 'cbb491'), ('z_azotea1', 'dccdb0'), ('z_azotea2', 'c4a084'), ('z_azotea3', 'b8a48a')):
        m(n, c, 'cal', .97)
    m('z_adobe', 'a67c56', 'cal', .97)
    for n, c in (('z_turquesa', '1f8a8c'), ('z_anil', '27519c'), ('z_verde', '3c7c50'), ('z_mostaza', 'd19a34'), ('z_vino', '7d2f34'), ('z_blanco', 'efe8d8')):
        m(n, c, 'liso', .28)
    for n, c in (('z_madera', '6a492f'), ('z_madera2', '946d48'), ('z_madera3', '4a3626')):
        m(n, c, 'madera', .8)
    m('z_celosia', '75502f', 'rayado', .8, metros=(.9, 1.8))
    m('z_celosia2', '3b8286', 'rayado', .7, metros=(.9, 1.8))
    m('z_carrizo', 'b99a62', 'rayado', .95, metros=(.8, 1.6))
    for n, c in (('z_p1', '2f8088'), ('z_p2', '3560a0'), ('z_p3', '944a34'), ('z_p4', '7a5233'), ('z_p5', '4f8250'), ('z_p6', 'bf8a42')):
        m(n, c, 'rayado', .65, metros=(1.7, 3.4))
    m('z_tienda', 'a8713a', 'cal', .9, clase=kit.LUZ)
    m('z_luz', 'ffcf86', 'liso', .4, clase=kit.LUZ)
    m('z_cobre', 'b5683c', 'liso', .35, .55)
    m('z_oro', 'd6a23c', 'liso', .3, .5)
    m('z_hierro', '26262a', 'liso', .5, .4)
    m('z_paja', 'cda55c', 'rayado', .95, metros=(.4, .8))
    m('z_costal', 'c2a67a', 'cal', .97, metros=(1, 1))
    m('T8', 'e0642e', 'liso', .92, clase=kit.TELA)
    m('T9', '1f8a8c', 'liso', .92, clase=kit.TELA)
    for n, c in (('z_e1', 'c8381f'), ('z_e2', 'd98b1c'), ('z_e3', 'e2bb2f'), ('z_e4', '7c4a26'), ('z_e5', '66752c'), ('z_e6', 'a3254a')):
        m(n, c, 'cal', .97, metros=(1, 1))
    for n, c in (('z_t1', '8d2a20'), ('z_t2', 'b9742a'), ('z_t3', '24406f'), ('z_t4', 'd9cdb2'), ('z_t5', '50341f'), ('z_t6', '3c6d57'), ('z_t7', 'c9a23a'), ('z_t8', '6d2a4a')):
        m(n, c, 'liso', .15)
    m('z_cuero', '9a5f38', 'cal', .9), m('z_cuero2', 'c99c63', 'cal', .9), m('z_cuero3', '6d3a26', 'cal', .9)


materiales()
SOMBRA = 'sombra'


# ---------------------------------------------------------------- ayudas
def nivel():
    return kit.NIVEL


def hijo(r):
    """Azar aparte para un pedazo: así lo que se salta un nivel no le cambia nada a lo que sigue"""
    return random.Random(r.getrandbits(40))


def propio(f):
    return lambda P, r, *a, **k: f(P, hijo(r), *a, **k)


def pieza():
    P = kit.dm.Pieza()
    P.cajas = []
    return P


def mete(P, Q, giro=0., u=0., o=0., z=0.):
    """Pega Q en P girada (radianes, contra el reloj vista desde arriba) y movida"""
    c, s, n = math.cos(giro), math.sin(giro), len(P.v)
    P.v += [(x * c - y * s + u, x * s + y * c - o, h + z) for x, y, h in Q.v]
    P.f += [tuple(i + n for i in f) for f in Q.f]
    P.m += Q.m
    P.uv += Q.uv
    P.liso += Q.liso


def perfil(uc, w, zs, tipo, n):
    """Curva de un arco, de izquierda a derecha"""
    h = w / 2
    if tipo == 'recto':
        return [(uc - h, zs), (uc + h, zs)]
    if tipo == 'herradura':
        R = h * 1.13
        zc, a0 = zs + math.sqrt(R * R - h * h), math.asin(math.sqrt(R * R - h * h) / R)
        return [(uc - R * math.cos(-a0 + (math.pi + 2 * a0) * k / n), zc + R * math.sin(-a0 + (math.pi + 2 * a0) * k / n)) for k in range(n + 1)]
    pts = []
    for k in range(n + 1):
        t = -1 + 2 * k / n
        y = {'medio': h * math.sqrt(max(0, 1 - t * t)), 'ojiva': .86 * math.sqrt(max(0, (2 * h) ** 2 - (h * abs(t) + h) ** 2)), 'bajo': h * .4 * (1 - t * t)}[tipo]
        pts.append((uc + h * t, zs + y))
    return pts


def lados_arco(tipo):
    return 1 if tipo == 'recto' else (7 if tipo == 'herradura' else 6, 6, 2)[nivel()]


def frente_arco(P, u0, u1, z0, z1, o, pts, mat):
    """Paño con un hueco en arco, sin fondo"""
    q = lambda u, z: (u, -o, z)
    (a0, s0), (a1, s1) = pts[0], pts[-1]
    i0 = min(range(len(pts)), key=lambda i: pts[i][0])
    i1 = max(range(len(pts)), key=lambda i: pts[i][0])
    ml, mr = pts[i0][0], pts[i1][0]
    if ml > u0 + 1e-4:
        P.cara([q(u0, z0), q(ml, z0), q(ml, z1), q(u0, z1)], mat)
    if mr < u1 - 1e-4:
        P.cara([q(mr, z0), q(u1, z0), q(u1, z1), q(mr, z1)], mat)
    if i0 > 0:
        P.cara([q(ml, z0), q(a0, z0)] + [q(*p) for p in pts[:i0 + 1]], mat)
        P.cara([q(a1, z0), q(mr, z0)] + [q(*p) for p in pts[i1:]], mat)
    for (a, za), (b, zb) in zip(pts[i0:i1], pts[i0 + 1:i1 + 1]):
        P.cara([q(a, za), q(b, zb), q(b, z1), q(a, z1)], mat)


def vano(P, u0, u1, z0, z1, o, uc, w, zi, zs, muro, fondo=SOMBRA, hondo=.3, arco='ojiva', marco=None, g=.15, dentro=None, repisa=None):
    """Paño de muro con una ventana, puerta o nicho; barato y con su marco de yeso o azulejo"""
    if nivel():
        P.vano(u0, u1, z0, z1, o, uc, w, zi, zs, muro, fondo, hondo, 'ojiva' if arco == 'herradura' else arco)
        return
    pts = perfil(uc, w, zs, arco, lados_arco(arco))
    q = lambda u, z, oo: (u, -oo, z)
    frente_arco(P, u0, u1, zi, z1, o, pts, muro)
    if zi > z0 + 1e-3:
        P.cara([q(u0, z0, o), q(u1, z0, o), q(u1, zi, o), q(u0, zi, o)], muro)
    borde = [(uc - w / 2, zi)] + pts + [(uc + w / 2, zi)]
    for a, b in zip(borde, borde[1:] + borde[:1]):
        P.cara([q(*a, o), q(*b, o), q(*b, o - hondo), q(*a, o - hondo)], dentro or muro)
    P.cara([q(*p, o - hondo) for p in borde], fondo)
    if marco:
        anillo(P, uc, w, zi, zs, o, arco, marco, g)
    if repisa:
        P.caja(uc - w / 2 - .15, uc + w / 2 + .15, o, o + .16, zi - .12, zi, repisa)


def anillo(P, uc, w, zi, zs, o, arco, marco, g=.15, sale=.07, canto=True):
    """Moldura alrededor de un hueco"""
    if nivel() == 2:
        return
    n = lados_arco(arco)
    A = [(uc - w / 2, zi)] + perfil(uc, w, zs, arco, n) + [(uc + w / 2, zi)]
    B = [(uc - w / 2 - g, zi)] + (perfil(uc, w + 2 * g, zs, arco, n) if arco != 'recto' else [(uc - w / 2 - g, zs + g), (uc + w / 2 + g, zs + g)]) + [(uc + w / 2 + g, zi)]
    if len(A) != len(B):
        return
    f = -(o + sale)
    for a, b, c, d in zip(A, A[1:], B[1:], B):
        P.cara([(a[0], f, a[1]), (b[0], f, b[1]), (c[0], f, c[1]), (d[0], f, d[1])], marco)
        if nivel() == 0 and canto:
            P.cara([(d[0], f, d[1]), (c[0], f, c[1]), (c[0], -o, c[1]), (d[0], -o, d[1])], marco)
            P.cara([(a[0], f, a[1]), (b[0], f, b[1]), (b[0], -o, b[1]), (a[0], -o, a[1])], marco)


def paso(P, u0, u1, z0, z1, o0, o1, uc, w, zs, mat, arco='ojiva', dentro=None, marco=None, g=.25, caras='fa', marcos='fa'):
    """Muro grueso con un arco que se atraviesa a pie: abierto también en el nivel de los choques"""
    pts = perfil(uc, w, zs, arco, 2 if nivel() == 2 and arco != 'recto' else lados_arco(arco))
    if 'f' in caras:
        frente_arco(P, u0, u1, z0, z1, o1, pts, mat)
    if 'a' in caras:
        frente_arco(P, u0, u1, z0, z1, o0, pts, mat)
    borde = [(uc - w / 2, z0)] + pts + [(uc + w / 2, z0)]
    for a, b in zip(borde, borde[1:]) if nivel() < 2 else ():
        P.cara([(a[0], -o1, a[1]), (b[0], -o1, b[1]), (b[0], -o0, b[1]), (a[0], -o0, a[1])], dentro or mat)
    if marco:
        for o, s in ((o1, 1), (o0, -1)):
            if ('f' if s > 0 else 'a') in caras and ('f' if s > 0 else 'a') in marcos:
                Q = pieza()
                anillo(Q, uc, w, z0, zs, 0, arco, marco, g, .08)
                if s < 0:
                    Q.v = [(x, -y, z) for x, y, z in Q.v]
                mete(P, Q, 0, 0, o)


def volumen(P, u0, u1, o0, o1, z0, z1, muro, pretil=.8, sin='f', techo=None):
    """Cuerpo de casa con su azotea y el pretil hueco por dentro. El frente (sin='f') lo ponen los paños"""
    t = z1 + pretil
    techo = techo or ('z_azotea', 'z_azotea1', 'z_azotea2', 'z_azotea3')[sum(map(ord, muro)) % 4]
    P.caja(u0, u1, o0, o1, z0, t, muro, sin=sin + 't')
    if 'f' in sin:
        P.cara([(u0, -o1, z1), (u1, -o1, z1), (u1, -o1, t), (u0, -o1, t)], muro)
    if nivel() == 2 or pretil < .1:
        P.cara([(u0, -o1, t), (u1, -o1, t), (u1, -o0, t), (u0, -o0, t)], techo)
        return
    g = .26
    P.cara([(u0, -o1, z1), (u1, -o1, z1), (u1, -o0, z1), (u0, -o0, z1)], techo)
    F, D = [(u0, o1), (u1, o1), (u1, o0), (u0, o0)], [(u0 + g, o1 - g), (u1 - g, o1 - g), (u1 - g, o0 + g), (u0 + g, o0 + g)]
    for i in range(4):
        j = (i + 1) % 4
        P.cara([(D[i][0], -D[i][1], z1), (D[j][0], -D[j][1], z1), (D[j][0], -D[j][1], t), (D[i][0], -D[i][1], t)], muro)
        P.cara([(F[i][0], -F[i][1], t), (F[j][0], -F[j][1], t), (D[j][0], -D[j][1], t), (D[i][0], -D[i][1], t)], muro)


@propio
def remate(P, r, u0, u1, o, z, muro, cual, claro='z_yeso', paso_=1.15):
    """Lo de arriba del pretil: almenas, picos, dientes o una faja"""
    L = u1 - u0
    if cual == 'almenas' and nivel() < 2:
        n = max(2, round(L / paso_))
        for k in range(n):
            u = u0 + L * (k + .5) / n
            P.caja(u - .33, u + .33, o - .26, o + .02, z, z + .32, muro)
            P.caja(u - .15, u + .15, o - .26, o + .02, z + .32, z + .62, muro)
    elif cual == 'picos' and nivel() < 2:
        n = max(2, round(L / .8))
        for k in range(n):
            u = u0 + L * (k + .5) / n
            P.tronco((u - .3, u + .3, o - .26, o + .02), z, (u - .04, u + .04, o - .15, o - .09), z + .6, muro)
    elif cual == 'cuernos' and nivel() < 2:
        for s in (u0 + .2, u1 - .2):
            P.tronco((s - .2, s + .2, o - .4, o + .02), z, (s - .05, s + .05, o - .24, o - .14), z + .9, claro)
    elif cual == 'faja':
        P.caja(u0 - .05, u1 + .05, o - .3, o + .1, z - .16, z + .06, claro)
    elif cual == 'dientes' and nivel() == 0:
        n = max(4, round(L / .5))
        for k in range(n):
            u = u0 + L * (k + .5) / n
            P.caja(u - .12, u + .12, o, o + .14, z - .5, z - .22, muro)
        P.caja(u0, u1, o, o + .16, z - .22, z - .08, muro)


def vigas(P, u0, u1, o, z, mat='z_madera', paso_=.95, sale=.42):
    if nivel() == 2:
        return
    n = max(2, int((u1 - u0) / paso_))
    for k in range(n):
        u = u0 + (u1 - u0) * (k + .5) / n
        P.caja(u - .08, u + .08, o, o + sale, z - .36, z - .2, mat, sin='i' if k % 2 else '')


def tapete(P, u, o, z1, w, h, r, piso=False):
    """Tapete de lana con cenefa y rombos: colgado (o es el plano) o tendido (o es el centro, z1 la altura)"""
    r = hijo(r)
    if nivel() == 2:
        return
    m = r.sample(['T1', 'T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'T8'], 4)

    def cuadro(a, b, k, mat):
        e = .012 * (k + 1)
        if piso:
            P.cara([(u - a, -(o - b), z1 + e), (u + a, -(o - b), z1 + e), (u + a, -(o + b), z1 + e), (u - a, -(o + b), z1 + e)], mat)
        else:
            c = z1 - h / 2
            P.cara([(u - a, -(o + e), c - b), (u + a, -(o + e), c - b), (u + a, -(o + e), c + b), (u - a, -(o + e), c + b)], mat)
    cuadro(w / 2, h / 2, 0, m[0])
    if nivel():
        return
    cuadro(w / 2 - .12, h / 2 - .14, 1, m[1]), cuadro(w / 2 - .22, h / 2 - .26, 2, m[2])
    n = max(1, round(h / w))
    for k in range(n):
        q = (h - .7) / n * (k + .5) - (h - .7) / 2
        a, b, e = w * .24, (h - .7) / n * .42, .05
        if piso:
            P.cara([(u - a, -(o + q), z1 + e), (u, -(o + q - b), z1 + e), (u + a, -(o + q), z1 + e), (u, -(o + q + b), z1 + e)], m[3])
        else:
            c = z1 - h / 2 + q
            P.cara([(u - a, -(o + e), c), (u, -(o + e), c - b), (u + a, -(o + e), c), (u, -(o + e), c + b)], m[3])


@propio
def toldo(P, r, u0, u1, z, o, vuelo, cae=.8, rayas=None):
    a, b = rayas or r.choice([('T1', 'T2'), ('T3', 'T2'), ('T8', 'T4'), ('T7', 'T2'), ('T5', 'T2'), ('T6', 'T6'), ('T4', 'T4'), ('T9', 'T2')])
    n = max(3, round((u1 - u0) / .5)) if a != b and nivel() == 0 else 1
    for k in range(n):
        x0, x1 = u0 + (u1 - u0) * k / n, u0 + (u1 - u0) * (k + 1) / n
        m = a if k % 2 else b
        P.cara([(x0, -o, z), (x1, -o, z), (x1, -(o + vuelo), z - cae), (x0, -(o + vuelo), z - cae)], m)
        P.cara([(x0, -(o + vuelo), z - cae), (x1, -(o + vuelo), z - cae), (x1, -(o + vuelo), z - cae - .26), (x0, -(o + vuelo), z - cae - .26)], m)
    for u in (u0 + .06, u1 - .06):
        P.tubo([(u, -o, z - cae - .1), (u, -(o + vuelo), z - cae)], [.025, .025], 'z_madera', 4)


def vasija(P, u, o, h, mat, z=0., n=8):
    if nivel() == 2:
        return
    R = h * .4
    P.torno(u, o, [(R * .5, z), (R, z + h * .45), (R * .85, z + h * .68), (R * .42, z + h * .86), (R * .55, z + h)], mat, n if nivel() == 0 else 5, liso=True)


def costal(P, u, o, R, h, mat, z=0.):
    if nivel() == 2:
        return
    P.torno(u, o, [(R * .85, z), (R, z + h * .5), (R * .94, z + h), (R * .8, z + h * .96)], 'z_costal', 9 if nivel() == 0 else 5, liso=True)
    P.torno(u, o, [(R * .86, z + h * .94), (0, z + h * 1.42)], mat, 9 if nivel() == 0 else 5, liso=True)


def linterna(P, u, o, z, e=1., mat='z_luz'):
    """Farolito de lámina calada; z es de donde cuelga"""
    if nivel() == 2:
        return
    P.torno(u, o, [(.02, z), (.03, z - .1 * e), (.15 * e, z - .2 * e)], 'z_hierro', 6)
    P.torno(u, o, [(.15 * e, z - .2 * e), (.19 * e, z - .34 * e), (.13 * e, z - .5 * e), (.0, z - .56 * e)], mat, 6)


def farolito(P, u, o, z):
    """Farol en la pared"""
    if nivel():
        return
    P.caja(u - .025, u + .025, o, o + .5, z, z + .05, 'z_hierro')
    linterna(P, u, o + .45, z)


def mata(P, r, u, o, z, R, mat='verde'):
    ec.bola(P, r, u, o, z, R, mat, 6)


@propio
def palmita(P, r, u, o, h, z=0.):
    """Palma datilera de patio"""
    x, y = u + r.uniform(-.4, .4), o + r.uniform(-.4, .4)
    P.tubo([(u, -o, z), ((u + x) / 2 + .1, -(o + y) / 2, z + h * .5), (x, -y, z + h)], [.2, .16, .13], 'tronco', 6)
    n, giro = (13, 8, 4)[nivel()], r.uniform(0, 6)
    for k in range(13):
        L, sube, cae = h * r.uniform(.34, .44), r.uniform(.15, .75), r.uniform(.55, 1.1)
        if k >= n:
            continue
        a = giro + TAU * k / n
        c, s = math.cos(a), math.sin(a)
        # La hoja sube, se dobla y cuelga; los foliolos caen a los dos lados del nervio
        tramos = 4 if nivel() == 0 else 2
        E = []
        for i in range(tramos + 1):
            t = i / tramos
            E.append((t * L * (1 - .12 * t), z + h + L * (sube * t - cae * t * t), .32 * math.sin(math.pi * (.12 + .84 * t)) * L * .55))
        for (d0, z0, w0), (d1, z1, w1) in zip(E, E[1:]):
            for w in (-1, 1):
                g = lambda d, q, zz: (x + c * d - s * w * q, -(y + s * d + c * w * q), zz)
                P.cara([g(d0, 0, z0), g(d1, 0, z1), g(d1, w1, z1 - w1 * .55), g(d0, w0, z0 - w0 * .55)], 'z_palma')


kit.material('z_palma', '8aa352', 'hojas', .85, clase=kit.HOJA)


@propio
def arbolito(P, r, u, o, h, hoja='verde'):
    """Higuera o naranjo de patio: menos hojas que el de las pruebas"""
    P.torno(u, o, [(.2, 0), (.13, h * .6)], 'tronco', 6, liso=True)
    for k in range(9):
        a, q = r.uniform(0, TAU), h * .24 * math.sqrt(r.random())
        z, R = h * r.uniform(.55, .95), h * r.uniform(.16, .23)
        if nivel() < 2 or k < 2:
            ec.bola(P, r, u + q * math.cos(a), o + q * math.sin(a), z, R * (1.5 if nivel() == 2 else 1), hoja, 7)


@propio
def buganvilia(P, r, u, o, z0, z1, flor='flor_m', n=16):
    for k in range(n):
        z = r.uniform(z0, z1)
        mata(P, r, u + r.gauss(0, .28 + .1 * z), o + r.uniform(0, .22), z, r.uniform(.2, .42), flor if r.random() < .7 else 'verde')


@propio
def ropa(P, r, a, b, n=5):
    """Tendedero entre dos puntos (u, o, z)"""
    if nivel() == 2:
        return
    f = lambda t: [p + (q - p) * t for p, q in zip(a, b)]
    c = lambda t, dz=0.: (f(t)[0], -f(t)[1], f(t)[2] - .9 * t * (1 - t) + dz)
    P.tubo([c(0), c(.33), c(.66), c(1)], [.012] * 4, 'z_hierro', 3)
    for k in range(n):
        t, w, h = .08 + .86 * k / n + r.uniform(0, .03), .72 / n, r.uniform(.6, 1.15)
        P.cara([c(t), c(t + w), c(t + w, -h), c(t, -h * r.uniform(.9, 1.1))], r.choice(['T1', 'T2', 'T2', 'T5', 'T4', 'T3', 'T6', 'T7']))


@propio
def tapanco(P, r, u0, u1, o0, o1, z, tela=None):
    """Sombra de azotea: cuatro palos y carrizo o lona"""
    h = r.uniform(2.1, 2.5)
    if nivel() < 2:
        for u in (u0, u1):
            for o in (o0, o1):
                P.caja(u - .05, u + .05, o - .05, o + .05, z, z + h + (.25 if o == o0 else 0), 'z_madera2', sin='t')
    P.cara([(u0 - .2, -(o1 + .2), z + h), (u1 + .2, -(o1 + .2), z + h), (u1 + .2, -(o0 - .2), z + h + .25), (u0 - .2, -(o0 - .2), z + h + .25)], tela or 'z_carrizo')


@propio
def torre_viento(P, r, u, o, z, alto=5.5, a=1.25, muro='tierra_ocre', claro='z_yeso'):
    P.caja(u - a, u + a, o - a, o + a, z, z + alto, muro)
    zz, h = z + alto * .5, alto * .4
    for giro in range(4):
        Q = pieza()
        for s in (-.62, 0, .62):
            Q.cara([(s * a - a * .2, -a - .03, zz), (s * a + a * .2, -a - .03, zz), (s * a + a * .2, -a - .03, zz + h), (s * a - a * .2, -a - .03, zz + h)], SOMBRA)
        if nivel() == 0:
            for s in (-.31, .31):
                Q.caja(s * a - .05, s * a + .05, a, a + .1, zz - .1, zz + h + .1, claro)
        mete(P, Q, giro * math.pi / 2, u, o)
    P.caja(u - a - .15, u + a + .15, o - a - .15, o + a + .15, z + alto, z + alto + .3, claro)
    if nivel() == 0:
        for q in (.35, .47):
            for s in (-.6, .6):
                P.caja(u + s * a - .05, u + s * a + .05, o - a - .5, o + a + .5, z + alto * q, z + alto * q + .1, 'z_madera')


def cupula(P, u, o, R, z, mat, tambor=.25, claro='z_yeso', picuda=.0, remata='z_oro'):
    """Media naranja con su tambor; picuda la estira"""
    n, m = (10, 4) if R < 1.8 else (14, 5) if R < 3 else (24, 9)
    zt = z + R * tambor
    if nivel() == 2 and R < 1.6:
        P.torno(u, o, [(R * 1.05, z), (R * .85, zt + R * .5), (0, zt + R * (1 + picuda))], mat, 4, liso=True)
        return
    if nivel() == 2:
        P.torno(u, o, [(R * 1.05, z), (R, zt), (R * .72, zt + R * .7 * (1 + picuda * .6)), (0, zt + R * (1 + picuda))], mat, 6, liso=True)
        return
    P.torno(u, o, [(R * 1.05, z), (R * 1.05, zt), (R, zt + .06)], claro, n)
    P.torno(u, o, [(R * math.cos(t) * (1 + picuda * .12 * math.sin(2 * t)), zt + R * math.sin(t) * (1 + picuda * t / 1.57)) for t in [math.pi / 2 * k / m for k in range(m + 1)]], mat, n)
    if remata and nivel() == 0:
        zc = zt + R * (1 + picuda)
        P.torno(u, o, [(.05, zc - .1), (.05, zc + .25), (.14, zc + .4), (.05, zc + .55), (.0, zc + .95)], remata, 6)


@propio
def huecos(P, r, u0, u1, o0, o1, z0, pisos, alto, lados='dia', marco='z_yeso', prob=.75):
    """Ventanas chicas en los costados y atrás: planas, para que ningún muro salga ciego"""
    for lado in lados:
        giro, L, c = {'d': (math.pi / 2, o1 - o0, u1), 'i': (-math.pi / 2, o1 - o0, -u0), 'a': (math.pi, u1 - u0, -o0)}[lado]
        cu, co = (u0 + u1) / 2, (o0 + o1) / 2
        Q = pieza()
        n = max(1, round(L / 3.2))
        for p in range(pisos):
            for k in range(n):
                if r.random() > prob:
                    continue
                x, z, w, h = -L / 2 + L * (k + .5) / n + r.uniform(-.4, .4), z0 + p * alto + r.uniform(1.2, 1.5), r.uniform(.6, .9), r.uniform(.9, 1.3)
                m = r.choice([SOMBRA, SOMBRA, 'vidrio2', 'z_celosia'])
                if nivel() == 0:
                    Q.cara([(x - w / 2 - .1, -.03, z - .1), (x + w / 2 + .1, -.03, z - .1), (x + w / 2 + .1, -.03, z + h + .1), (x - w / 2 - .1, -.03, z + h + .1)], marco)
                Q.cara([(x - w / 2, -.05, z), (x + w / 2, -.05, z), (x + w / 2, -.05, z + h), (x - w / 2, -.05, z + h)], m)
        d = {'d': (u1, co), 'i': (u0, co), 'a': (cu, o0)}[lado]
        mete(P, Q, giro, d[0], d[1])


# ---------------------------------------------------------------- tramos de fachada
@propio
def tienda(P, r, u0, u1, z1, o, muro, S):
    a, c = u1 - u0, (u0 + u1) / 2
    w = min(a - .8, r.uniform(2.3, 3.2))
    arco = r.choice(['ojiva', 'bajo', 'medio', 'recto']) if a > 2.6 else 'medio'
    zs = {'ojiva': 1.75, 'medio': 1.75, 'bajo': 2.35, 'recto': 2.7}[arco] + r.uniform(0, .2)
    if arco in ('ojiva', 'medio') and w > 2.7:
        w = 2.7
    vano(P, u0, u1, 0, z1, o, c, w, 0, zs, muro, 'z_tienda', 1.3, arco, S['marco'], .17, 'z_adobe')
    if nivel() < 2:
        # Mercancía adentro y sobre un mostrador
        fuera_, r = r, hijo(r)
        k = r.randrange(4)
        if k == 0:
            for s in (-.32, 0, .32):
                P.cara([(c + s * w - .3, -(o - 1.2), 1.1), (c + s * w + .3, -(o - 1.2), 1.1), (c + s * w + .3, -(o - 1.2), 2.2), (c + s * w - .3, -(o - 1.2), 2.2)], r.choice(TELAS))
        elif k == 1 and nivel() == 0:
            for z in (.9, 1.5):
                P.caja(c - w * .42, c + w * .42, o - 1.25, o - .95, z, z + .06, 'z_madera')
                for s in range(5):
                    vasija(P, c - w * .36 + w * .18 * s, o - 1.08, r.uniform(.3, .45), r.choice(['barro', 'z_turquesa', 'z_mostaza', 'z_anil']), z + .06, 6)
        elif k == 2 and nivel() == 0:
            for s in (-.3, 0, .3):
                linterna(P, c + s * w, o - .5, zs + r.uniform(-.1, .3), 1.1)
        if r.random() < .6:
            x = c + r.choice([-1, 1]) * w * .22
            P.caja(x - w * .24, x + w * .24, o - .9, o - .1, 0, .8, r.choice(['z_madera', 'z_madera2', S['puerta']]))
            if nivel() == 0:
                for s in range(3):
                    costal(P, x - w * .16 + w * .16 * s, o - .5, .17, .16, r.choice(['z_e1', 'z_e2', 'z_e3', 'z_e4', 'z_e5']), .8)
        for s in range(r.randint(1, 3)):
            vasija(P, c + r.choice([-1, 1]) * (w / 2 + .1 - .36 * s), o + .32, r.uniform(.4, .8), r.choice(['barro', 'barro', 'z_turquesa', 'z_adobe']))
        r = fuera_
    else:
        hijo(r)
    if r.random() < .72 and z1 > 3.5:
        toldo(P, r, c - w / 2 - .25, c + w / 2 + .25, min(z1 - .1, 3.55), o, r.uniform(1.1, 1.6), r.uniform(.5, .8))
    elif a - w > 1.5:
        tapete(P, u1 - .55, o + .02, 2.9, .85, 1.9, r)


@propio
def puerta(P, r, u0, u1, z1, o, muro, S):
    a, c = u1 - u0, (u0 + u1) / 2
    w, arco = min(a - .9, r.uniform(1.25, 1.65)), r.choice(['ojiva', 'herradura', 'medio', 'recto'])
    zs = 2.35 if arco == 'recto' else 1.75
    vano(P, u0, u1, 0, z1, o, c, w, 0, zs, muro, S['puerta'], .4, arco, S['marco'], .2)
    if nivel() == 0:
        k = r.random()
        if k < .55:
            # Alfiz: el recuadro de yeso alrededor de la puerta
            h = zs + w * .9 + .35 if arco != 'recto' else zs + .5
            for x in (-1, 1):
                P.caja(c + x * (w / 2 + .38) - .07, c + x * (w / 2 + .38) + .07, o, o + .06, 0, h, S['marco'])
            P.caja(c - w / 2 - .45, c + w / 2 + .45, o, o + .06, h, h + .14, S['marco'])
        for z in (.45, .9, 1.35):
            for x in (-.3, -.1, .1, .3):
                P.cara([(c + x * w - .03, -(o - .37), z), (c + x * w + .03, -(o - .37), z), (c + x * w + .03, -(o - .37), z + .06), (c + x * w - .03, -(o - .37), z + .06)], 'z_oro')
        P.caja(c - w / 2 - .2, c + w / 2 + .2, o - .3, o + .3, -.1, .1, 'z_piedra')
        farolito(P, c + r.choice([-1, 1]) * (w / 2 + .65), o, 2.6)


@propio
def ventana(P, r, u0, u1, z0, z1, o, muro, S, chica=False):
    c = (u0 + u1) / 2 + r.uniform(-.12, .12)
    w = r.uniform(.4, .55) if chica else min(u1 - u0 - .7, r.choice([.8, .95, 1.1]))
    arco = S['arco'] if r.random() < .8 else 'recto'
    zi = z0 + (1.7 if chica else r.choice([.9, .9, .45]))
    zs = zi + (.6 if chica else r.uniform(1.0, 1.3) + (.35 if arco == 'recto' else 0))
    fondo = r.choice([S['celosia'], S['celosia'], 'vidrio', 'vidrio2', 'vidrio_luz' if r.random() < .5 else SOMBRA])
    if chica and fondo.startswith('vidrio'):
        fondo = SOMBRA
    vano(P, u0, u1, z0, z1, o, c, w, zi, zs, muro, fondo, .26, arco, S['marco'] if r.random() < .85 else None, .12, None, None if chica else S['repisa'])
    if nivel() == 0 and not chica:
        if fondo.startswith('vidrio') or fondo == SOMBRA:
            P.caja(c - .025, c + .025, o - .24, o - .2, zi, zs + w * (.0 if arco == 'recto' else .4), S['madera'])
            P.caja(c - w / 2, c + w / 2, o - .24, o - .2, (zi + zs) / 2, (zi + zs) / 2 + .05, S['madera'])
        if S['hojas'] and arco == 'recto':
            for s in (-1, 1):
                P.caja(c + s * (w * .75) - w * .24, c + s * (w * .75) + w * .24, o, o + .06, zi, zs, S['puerta'])
        if r.random() < .2:
            tapete(P, c, o + .17, zi + .05, w * .9, 1.15, r)


@propio
def mirador(P, r, u0, u1, z0, z1, o, muro, S):
    """Balcón cerrado de celosía"""
    a, c = min(u1 - u0 - .3, r.uniform(1.8, 2.5)) / 2, (u0 + u1) / 2
    P.cara([(u0, -o, z0), (u1, -o, z0), (u1, -o, z1), (u0, -o, z1)], muro)
    v, b, t = r.uniform(.7, .95), z0 + .45, min(z1 - .35, z0 + 2.7)
    P.caja(c - a, c + a, o, o + v, b, t, S['celosia'])
    if nivel() == 0:
        for z in (b - .03, b + .75, t - .08):
            P.caja(c - a - .06, c + a + .06, o, o + v + .07, z, z + .11, S['madera'])
        for s in (-1, -.33, .33, 1):
            P.caja(c + s * a - .05, c + s * a + .05, o + v - .05, o + v + .06, b, t, S['madera'], sin='it')
        for s in (-.7, .7):
            P.tronco((c + s * a - .07, c + s * a + .07, o, o + .1), b - .6, (c + s * a - .07, c + s * a + .07, o, o + v), b, S['madera'])
    if nivel() < 2:
        P.tronco((c - a - .14, c + a + .14, o, o + v + .16), t, (c - a * .7, c + a * .7, o, o + .25), t + .4, S['madera'])


@propio
def balcon(P, r, u0, u1, z0, z1, o, muro, S):
    """Puerta con balcón de madera, a veces con su tapete asoleándose"""
    c, w = (u0 + u1) / 2, 1.05
    a = min(u1 - u0 - .2, 2.3) / 2
    vano(P, u0, u1, z0, z1, o, c, w, z0 + .12, z0 + 1.75, muro, r.choice([S['puerta'], SOMBRA, 'vidrio_luz']), .3, S['arco'], S['marco'], .13)
    P.caja(c - a, c + a, o, o + .85, z0 - .04, z0 + .1, S['madera'])
    if nivel() == 0:
        n = max(5, round(a * 2 / .26))
        for k in range(n + 1):
            u = c - a + .03 + (2 * a - .06) * k / n
            P.caja(u - .02, u + .02, o + .79, o + .83, z0 + .1, z0 + 1., S['madera'], sin='ait')
        for s in (-1, 1):
            P.caja(c + s * a - .03, c + s * a + .03, o, o + .85, z0 + .96, z0 + 1.03, S['madera'])
            P.tronco((c + s * a * .8 - .06, c + s * a * .8 + .06, o, o + .08), z0 - .6, (c + s * a * .8 - .06, c + s * a * .8 + .06, o, o + .75), z0 - .04, S['madera'])
    P.caja(c - a, c + a, o + .78, o + .85, z0 + .96, z0 + 1.03, S['madera'])
    if r.random() < .4:
        tapete(P, c + r.uniform(-.3, .3), o + .87, z0 + 1.05, .9, 1.25, r)


@propio
def logia(P, r, u0, u1, z0, z1, o, muro, S, hondo=1.9):
    """Galería abierta con arcos y barandal, y su cuarto al fondo"""
    n = max(2, round((u1 - u0) / 1.9))
    a = (u1 - u0) / n
    for k in range(n):
        x, c = u0 + a * k, u0 + a * (k + .5)
        if nivel():
            P.vano(x, x + a, z0, z1, o, c, a - .45, z0 + .1, z0 + 1.7, muro, SOMBRA, .3, 'medio')
            continue
        pts = perfil(c, a - .4, z0 + 1.65, S['arco'], lados_arco(S['arco']))
        frente_arco(P, x, x + a, z0, z1, o, pts, muro)
        borde = [(c - a / 2 + .2, z0)] + pts + [(c + a / 2 - .2, z0)]
        for p, q in zip(borde, borde[1:]):
            P.cara([(p[0], -o, p[1]), (q[0], -o, q[1]), (q[0], -(o - .3), q[1]), (p[0], -(o - .3), p[1])], muro)
        P.caja(x + .2, x + a - .2, o - .16, o - .1, z0, z0 + .9, S['celosia'])
        P.caja(x + .2, x + a - .2, o - .19, o - .07, z0 + .88, z0 + .97, S['madera'])
        P.cara([(c - .5, -(o - hondo + .03), z0), (c + .5, -(o - hondo + .03), z0), (c + .5, -(o - hondo + .03), z0 + 2.1), (c - .5, -(o - hondo + .03), z0 + 2.1)], r.choice([S['puerta'], 'z_tienda', 'vidrio_luz']))
    if nivel() == 0:
        q = o - hondo
        P.cara([(u0, -q, z0), (u1, -q, z0), (u1, -q, z1), (u0, -q, z1)], muro)
        P.cara([(u0, -o, z0 + .02), (u1, -o, z0 + .02), (u1, -q, z0 + .02), (u0, -q, z0 + .02)], 'z_azotea')
        P.cara([(u0, -o, z1 - .05), (u1, -o, z1 - .05), (u1, -q, z1 - .05), (u0, -q, z1 - .05)], S['madera'])


@propio
def ciego(P, r, u0, u1, z0, z1, o, muro, S):
    P.cara([(u0, -o, z0), (u1, -o, z0), (u1, -o, z1), (u0, -o, z1)], muro)
    if z0 < .1 and u1 - u0 > 1.7 and r.random() < .4:
        tapete(P, (u0 + u1) / 2, o + .02, 2.9, r.uniform(.9, 1.3), r.uniform(1.7, 2.1), r)


def estilo(r, claro=None):
    """Lo que comparten las ventanas y puertas de una casa"""
    marco = claro or r.choice(['z_yeso', 'z_yeso', 'z_cal', 'z_turquesa', 'z_anil', 'z_yeso', 'z_mostaza'])
    return dict(marco=marco, madera=r.choice(['z_madera', 'z_madera', 'z_madera2', 'z_madera3']), puerta=r.choice(['z_p1', 'z_p2', 'z_p3', 'z_p4', 'z_p5', 'z_p6', 'z_p4']),
                arco=r.choice(['ojiva', 'ojiva', 'medio', 'herradura', 'recto']), celosia=r.choice(['z_celosia', 'z_celosia', 'z_celosia2']), hojas=r.random() < .5,
                repisa=r.choice([None, 'z_yeso', None]))


@propio
def fachada(P, r, u0, u1, z0, z1, o, muro, S, plan):
    """Un piso: plan es una lista de tramos por nombre, repartidos parejo salvo 'x2'"""
    pesos = [2 if t.endswith('2') else 1 for t in plan]
    u = u0
    for t, p in zip(plan, pesos):
        a = (u1 - u0) * p / sum(pesos)
        n = t.rstrip('2')
        if n == 'tienda':
            tienda(P, r, u, u + a, z1, o, muro, S)
        elif n == 'puerta':
            puerta(P, r, u, u + a, z1, o, muro, S)
        elif n == 'vent':
            ventana(P, r, u, u + a, z0, z1, o, muro, S)
        elif n == 'chica':
            ventana(P, r, u, u + a, z0, z1, o, muro, S, True)
        elif n == 'mirador':
            mirador(P, r, u, u + a, z0, z1, o, muro, S)
        elif n == 'balcon':
            balcon(P, r, u, u + a, z0, z1, o, muro, S)
        elif n == 'logia':
            logia(P, r, u, u + a, z0, z1, o, muro, S)
        else:
            ciego(P, r, u, u + a, z0, z1, o, muro, S)
        u += a


@propio
def azotea(P, r, u0, u1, o0, o1, z, muro, que):
    """Vida de azotea. que: lista de cosas"""
    L = u1 - u0
    lado = r.choice([-1, 1])
    m = (u0 + u1) / 2
    base = r
    for q in que:
        r = hijo(base)
        if q == 'cuarto':
            c = m + lado * L * .22
            a = min(1.7, L * .24)
            P.caja(c - a, c + a, o0 + .4, o0 + 3.6, z, z + 2.5, muro, 'z_azotea')
            P.cara([(c - .4, -(o0 + 3.63), z), (c + .4, -(o0 + 3.63), z), (c + .4, -(o0 + 3.63), z + 1.9), (c - .4, -(o0 + 3.63), z + 1.9)], r.choice(['z_p1', 'z_p4', SOMBRA]))
            lado = -lado
        elif q == 'tapanco':
            c = m + lado * L * .22
            a = min(1.8, L * .23)
            tapanco(P, r, c - a, c + a, o1 - 4.6, o1 - 1.4, z, r.choice([None, None, 'T1', 'T4', 'T6', 'T2', 'T9']))
            if nivel() == 0:
                tapete(P, c, o1 - 3, z + .02, 1.3, 2., r, True)
                vasija(P, c + a * .7, o1 - 4.2, .7, 'barro', z)
            lado = -lado
        elif q == 'viento':
            torre_viento(P, r, m + lado * L * .24, o1 - 3.2, z, r.uniform(4.6, 6.8), min(1.3, L * .17), muro)
            lado = -lado
        elif q == 'ropa':
            y0, y1 = o0 + 4.2, o1 - .8
            for x in (y0, y1):
                P.caja(m - .04, m + .04, x - .04, x + .04, z, z + 2., 'z_madera2', sin='t')
            ropa(P, r, (m, y0, z + 1.95), (m, y1, z + 1.95), 5)
        elif q == 'cupula':
            R = min(2.4, L * .3)
            cupula(P, m, (o0 + o1) / 2, R, z, r.choice(['z_cal', 'z_yeso', 'z_turquesa', 'z_verde', 'z_cal']), .3, 'z_yeso', r.choice([0, .15]))
        elif q == 'macetas' and nivel() == 0:
            for _ in range(4):
                x, y = r.uniform(u0 + .5, u1 - .5), o1 - .6
                vasija(P, x, y, .5, 'barro', z)
                mata(P, r, x, y, z + .75, .34, r.choice(['verde', 'flor_m', 'flor_r']))


def acaba(P, r, k=.6):
    f = r.uniform(.96, 1.06)
    P.v = [(x, y, z * f if z > 0 else z) for x, y, z in P.v]
    P.cajas = [(a, b, c, d, e, g * f) for a, b, c, d, e, g in P.cajas]
    ds.enchueca(P, r, k)
    return P


# ---------------------------------------------------------------- casas del zoco
def casa_tienda(s, w, d, muro, pisos, plan, techo, rem='almenas'):
    """Tiendas abajo y vivienda arriba. plan: una lista de tramos por piso"""
    r = random.Random(s)
    P, S, z = pieza(), estilo(r), 0.
    muro = 'tierra_' + muro
    for p in range(pisos):
        h = 3.9 if p == 0 else r.choice([3., 3.2])
        fachada(P, r, -w / 2, w / 2, z, z + h, 0, muro, S, plan[min(p, len(plan) - 1)])
        z += h
        if p < pisos - 1:
            k = r.random()
            if k < .6:
                vigas(P, -w / 2 + .2, w / 2 - .2, 0, z + .1, S['madera'])
            elif k < .8:
                P.caja(-w / 2, w / 2, 0, .1, z - .12, z + .06, S['marco'])
    volumen(P, -w / 2, w / 2, -d, 0, 0, z, muro, .85)
    remate(P, r, -w / 2, w / 2, 0, z + .85, muro, rem)
    huecos(P, r, -w / 2, w / 2, -d, 0, 0, pisos, z / pisos)
    azotea(P, r, -w / 2 + .3, w / 2 - .3, -d + .3, -.3, z, muro, techo)
    P.cajas = [(-w / 2, w / 2, -d, 0, -.5, z + .5)]
    return acaba(P, r)


def casa_ciega(s, w, d, muro, alto, techo, rem='cuernos', zocalo=None):
    """Muro alto casi sin ventanas, contrafuertes y una sola puerta labrada"""
    r = random.Random(s)
    P, S = pieza(), estilo(r, r.choice(['z_yeso', 'z_turquesa', 'z_cal']))
    muro = 'tierra_' + muro
    a = r.uniform(.3, .6) * w - w / 2
    puerta(P, r, max(-w / 2, a - 1.7), min(w / 2, a + 1.7), 3.8, 0, muro, S)
    for u0, u1 in ((-w / 2, a - 1.7), (a + 1.7, w / 2)):
        if u1 - u0 > .05:
            ciego(P, r, u0, u1, 0, 3.8, 0, muro, S)
    n = max(2, round(w / 3))
    z, h = 3.8, (alto - 3.8) / max(1, round((alto - 3.8) / 3.1))
    while z < alto - .5:
        fachada(P, r, -w / 2, w / 2, z, z + h, 0, muro, S, [r.choice(['chica', 'ciego', 'chica', 'vent']) for _ in range(n)])
        z += h
    volumen(P, -w / 2, w / 2, -d, 0, 0, alto, muro, 1.)
    for u in ([-w / 2 + .35, w / 2 - .35] if r.random() < .7 else [r.uniform(-.2, .3) * w]):
        if abs(u - a) > 1.6:
            P.tronco((u - .5, u + .5, -.2, .34), 0, (u - .3, u + .3, -.2, .02), alto * .8, muro)
    if zocalo:
        for u0, u1 in ((-w / 2, a - 1.1), (a + 1.1, w / 2)):
            if u1 - u0 > .2:
                P.caja(u0, u1, 0, .04, 0, 1.15, zocalo)
                P.caja(u0, u1, 0, .06, 1.15, 1.24, 'z_yeso')
    remate(P, r, -w / 2, w / 2, 0, alto + 1., muro, rem)
    huecos(P, r, -w / 2, w / 2, -d, 0, 0, round(alto / 3.3), 3.3, prob=.5)
    azotea(P, r, -w / 2 + .3, w / 2 - .3, -d + .3, -.3, alto, muro, techo)
    if r.random() < .5:
        buganvilia(P, r, math.copysign(w / 2 - .6, -a), .08, 1.2, 4.6)
    P.cajas = [(-w / 2, w / 2, -d, 0, -.5, alto + .6)]
    return acaba(P, r)


def casa_torre(s, w, d, muro, pisos, blanco='z_cal'):
    """Casa de torre: angosta, de muchos pisos, con cenefas de yeso y vidrios de colores"""
    r = random.Random(s)
    P, S, z = pieza(), estilo(r, blanco), 0.
    S['arco'] = 'medio'
    muro = 'tierra_' + muro
    n = max(2, round(w / 2.6))
    for p in range(pisos):
        h = 3.7 if p == 0 else 3.
        m = 'tierra_sillar' if p == 0 and r.random() < .5 else muro
        plan = ['puerta'] + ['chica'] * (n - 1) if p == 0 else [r.choice(['vent', 'vent', 'mirador' if p == 2 else 'vent']) for _ in range(n)]
        fachada(P, r, -w / 2, w / 2, z, z + h, 0, m, S, plan)
        z += h
        # Cenefa: faja y dientes de sierra
        P.caja(-w / 2 - .02, w / 2 + .02, 0, .06, z - .08, z + .1, blanco)
        if nivel() == 0:
            k = round(w / .55)
            for i in range(k):
                u = -w / 2 + w * (i + .5) / k
                P.cara([(u - w / k * .42, -.05, z - .42), (u + w / k * .42, -.05, z - .42), (u, -.05, z - .1)], blanco)
    volumen(P, -w / 2, w / 2, -d, 0, 0, z, muro, .9)
    remate(P, r, -w / 2, w / 2, 0, z + .9, blanco if r.random() < .5 else muro, r.choice(['almenas', 'picos', 'cuernos']))
    huecos(P, r, -w / 2, w / 2, -d, 0, 0, pisos, 3.1, marco=blanco)
    # El mirador de arriba: cuartito con ventanas por los cuatro lados
    if r.random() < .75:
        a, b = w * .3, d * .28
        P.caja(-a, a, -d * .6 - b, -d * .6 + b, z, z + 2.7, muro, 'z_azotea')
        P.caja(-a - .08, a + .08, -d * .6 - b - .08, -d * .6 + b + .08, z + 2.6, z + 2.85, blanco)
        for u in (-a * .5, a * .5):
            P.cara([(u - .35, -(-d * .6 + b + .03), z + .8), (u + .35, -(-d * .6 + b + .03), z + .8), (u + .35, -(-d * .6 + b + .03), z + 2.), (u - .35, -(-d * .6 + b + .03), z + 2.)], 'vidrio_luz')
    P.cajas = [(-w / 2, w / 2, -d, 0, -.5, z + .6)]
    return acaba(P, r, .5)


def casa_logia(s, w, d, muro, techo, rem='faja', bajo=None):
    """Portal abajo o tiendas, y galería de arcos corrida arriba"""
    r = random.Random(s)
    P, S = pieza(), estilo(r)
    S['arco'] = r.choice(['ojiva', 'medio', 'herradura'])
    muro = 'tierra_' + muro
    n = max(2, round(w / 3.2))
    plan = bajo or ['tienda'] * (n - 1) + ['puerta']
    r.shuffle(plan)
    fachada(P, r, -w / 2, w / 2, 0, 3.9, 0, muro, S, plan)
    logia(P, r, -w / 2, w / 2, 3.9, 7., 0, muro, S)
    # El cuerpo va atrás de la galería; los costados llegan al frente
    volumen(P, -w / 2, w / 2, -d, 0, 0, 7., muro, .8)
    vigas(P, -w / 2 + .2, w / 2 - .2, 0, 4., S['madera'])
    remate(P, r, -w / 2, w / 2, 0, 7.8, muro, rem)
    huecos(P, r, -w / 2, w / 2, -d, 0, 0, 2, 3.4)
    azotea(P, r, -w / 2 + .3, w / 2 - .3, -d + .3, -.3, 7., muro, techo)
    P.cajas = [(-w / 2, w / 2, -d, 0, -.5, 7.5)]
    return acaba(P, r)


def casa_cupulas(s, w, d, muro, n, mat='z_cal'):
    """Casa baja de bóvedas: una fila de cúpulas encaladas"""
    r = random.Random(s)
    P, S = pieza(), estilo(r)
    muro = 'tierra_' + muro
    h = r.uniform(3.9, 4.4)
    k = max(2, round(w / 3.1))
    plan = [r.choice(['tienda', 'chica', 'ciego', 'tienda']) for _ in range(k)]
    plan[r.randrange(k)] = 'puerta'
    fachada(P, r, -w / 2, w / 2, 0, h, 0, muro, S, plan)
    volumen(P, -w / 2, w / 2, -d, 0, 0, h, muro, .5)
    a = w / n
    for i in range(n):
        for j in range(max(1, round(d / a) - (0 if a < 4 else 0))):
            m = max(1, round(d / a))
            R = min(a, d / m) * .43
            cupula(P, -w / 2 + a * (i + .5), -d * (j + .5) / m, R, h, mat if (i + j) % 2 == 0 or n < 3 else 'z_yeso', .3, 'z_yeso', r.choice([0, 0, .2]), 'z_cobre' if r.random() < .4 else None)
    remate(P, r, -w / 2, w / 2, 0, h + .5, muro, r.choice(['dientes', 'faja', 'cuernos']))
    huecos(P, r, -w / 2, w / 2, -d, 0, 0, 1, 3.4)
    P.cajas = [(-w / 2, w / 2, -d, 0, -.5, h + .4)]
    return acaba(P, r)


def casa_patio(s, w, d, muro, flor='flor_m', arbol='palma'):
    """Barda con portón y, detrás, la casa en escuadra con su patio"""
    r = random.Random(s)
    P, S = pieza(), estilo(r)
    muro = 'tierra_' + muro
    lado = r.choice([-1, 1])
    m = -lado * w * .1
    pa, pb = sorted((m, lado * w / 2))          # el patio
    ca, cb = sorted((m, -lado * w / 2))         # la casa
    hb, fondo_ = r.uniform(2.7, 3.2), d * .5
    c = (pa + pb) / 2
    g = 1.1
    # Barda y portón con copete
    P.caja(pa, c - g - .4, -.35, 0, 0, hb, muro), P.caja(c + g + .4, pb, -.35, 0, 0, hb, muro)
    P.cara([(c - g, .12, 0), (c + g, .12, 0), (c + g, .12, 2.9), (c - g, .12, 2.9)], S['puerta'])
    Q = pieza()
    paso(Q, c - g - .4, c + g + .4, 0, hb + .9, -.45, .1, c, 2 * g, 1.7, muro, 'ojiva' if r.random() < .5 else 'medio', None, S['marco'], .2)
    Q.caja(c - g - .55, c + g + .55, -.55, .2, hb + .9, hb + 1.1, S['marco'])
    mete(P, Q)
    # La casa de un lado (dos pisos) y la del fondo (uno)
    z = 0
    for p in range(2):
        h = 3.5 if p == 0 else 3.1
        fachada(P, r, ca, cb, z, z + h, 0, muro, S, [['vent', 'chica', 'tienda'][r.randrange(3)] if cb - ca > 2.4 else 'chica'] if p == 0 else ['mirador' if cb - ca > 2.6 else 'vent'])
        z += h
    volumen(P, ca, cb, -d, 0, 0, z, muro, .8)
    remate(P, r, ca, cb, 0, z + .8, muro, r.choice(['almenas', 'cuernos', 'faja']))
    volumen(P, pa, pb, -d, -fondo_, 0, 3.5, muro, .7, sin='')
    for u in (pa + (pb - pa) * .3, pa + (pb - pa) * .72):
        P.cara([(u - .55, fondo_ - .04, 0), (u + .55, fondo_ - .04, 0), (u + .55, fondo_ - .04, 2.2), (u - .55, fondo_ - .04, 2.2)], r.choice([S['puerta'], 'z_tienda']))
    tapanco(P, r, pa + .5, pb - .5, -d + 1.4, -fondo_ - .7, 3.5, r.choice([None, 'T4', 'T1']))
    P.cara([(pa, .3, .03), (pb, .3, .03), (pb, fondo_, .03), (pa, fondo_, .03)], 'z_azotea')
    P.cara([(pb if lado > 0 else pa, .3, 0), (pb if lado > 0 else pa, fondo_, 0), (pb if lado > 0 else pa, fondo_, hb), (pb if lado > 0 else pa, .3, hb)], muro)
    if arbol == 'palma':
        palmita(P, r, c + lado * .6, -fondo_ * .55, r.uniform(5.5, 7.5))
    else:
        arbolito(P, r, c + lado * .4, -fondo_ * .55, r.uniform(4.5, 5.6), 'verde_o' if arbol == 'higuera' else 'verde')
    buganvilia(P, r, c + r.choice([-1, 1]) * (g + 1.), -.1, hb - .5, hb + .5, flor, 14)
    huecos(P, r, ca, cb, -d, 0, 0, 2, 3.3)
    P.cajas = [(ca, cb, -d, 0, -.5, z + .5), (pa, pb, -d, -fondo_, -.5, 3.7), (pa, pb, -.45, 0, -.5, hb)]
    return acaba(P, r)


def casa_escalonada(s, w, d, muro, pisos, techo2='z_azotea'):
    """Terrazas que se van metiendo, con escalera por fuera"""
    r = random.Random(s)
    P, S = pieza(), estilo(r)
    muro = 'tierra_' + muro
    lado = r.choice([-1, 1])
    z, o, u0, u1 = 0., 0., -w / 2, w / 2
    P.cajas = []
    for p in range(pisos):
        h = 3.7 if p == 0 else 3.
        n = max(1, round((u1 - u0) / 2.9))
        plan = [r.choice(['tienda', 'vent', 'chica']) for _ in range(n)] if p == 0 else [r.choice(['vent', 'balcon', 'vent', 'ciego']) for _ in range(n)]
        plan[r.randrange(n)] = 'puerta' if p == 0 else plan[0]
        fachada(P, r, u0, u1, z, z + h, o, muro, S, plan)
        volumen(P, u0, u1, -d, o, z, z + h, muro, .75)
        P.cajas.append((u0, u1, -d, o, z - (.5 if p == 0 else 0), z + h + .4))
        if r.random() < .6:
            vigas(P, u0 + .2, u1 - .2, o, z + h, S['madera'])
        z += h
        if p < pisos - 1:
            mete_ = r.uniform(1.9, 2.8)
            if r.random() < .6:
                tapanco(P, r, u0 + .5, u0 + (u1 - u0) * .55, o - mete_ + .2, o - .5, z, r.choice([None, 'T1', 'T4', 'T9', 'T2']))
            else:
                ropa(P, r, (u0 + .4, o - .9, z + 1.9), (u1 - .4, o - .9, z + 1.9), 5)
            o -= mete_
            if lado > 0:
                u1 -= w * r.uniform(.0, .22)
            else:
                u0 += w * r.uniform(.0, .22)
            lado = -lado
    remate(P, r, u0, u1, o, z + .75, muro, r.choice(['almenas', 'picos', 'dientes', 'faja']))
    huecos(P, r, -w / 2, w / 2, -d, 0, 0, 1, 3.4)
    huecos(P, r, u0, u1, -d, o, 3.7, pisos - 1, 3.)
    return acaba(P, r)


def casa_esquina(s, w, d, muro, pisos):
    """Remate de esquina: un cuerpo redondo a un lado, con celosías y su cupulín"""
    r = random.Random(s)
    P, S, z = pieza(), estilo(r), 0.
    S['arco'] = 'medio'
    muro = 'tierra_' + muro
    R, lado = w * .27, r.choice([-1, 1])
    x = lado * (w / 2 - R)
    ua, ub = (-w / 2, x - R * .5) if lado > 0 else (x + R * .5, w / 2)
    for p in range(pisos):
        h = 3.9 if p == 0 else 3.1
        n = max(1, round((ub - ua) / 2.8))
        fachada(P, r, ua, ub, z, z + h, 0, muro, S, (['tienda'] * n if p == 0 else [r.choice(['vent', 'mirador', 'vent']) for _ in range(n)]))
        z += h
    volumen(P, -w / 2, w / 2, -d, 0, 0, z, muro, .8)
    remate(P, r, ua, ub, 0, z + .8, muro, 'almenas')
    c = -R + .25
    P.torno(x, c, [(R, 0), (R, z + 1.4), (R + .22, z + 1.5), (R + .22, z + 1.8)], muro, 18)
    cupula(P, x, c, R, z + 1.8, r.choice(['z_turquesa', 'z_cal', 'z_verde', 'z_cobre']), .12, 'z_yeso', .25)
    for zz in (3.9, z) if nivel() < 2 else ():
        P.torno(x, c, [(R + .02, zz - .14), (R + .1, zz - .1), (R + .1, zz + .06), (R + .02, zz + .1)], S['marco'], 18)
    for p in range(pisos):
        z0 = 0 if p == 0 else 3.9 + 3.1 * (p - 1)
        for k in range(4):
            t = math.pi * (k + .5) / 4
            a, o, tx, to = x + (R + .04) * math.cos(t), c + (R + .04) * math.sin(t), -math.sin(t), math.cos(t)
            for g, e, m in ((.46, .0, S['marco']), (.34, .05, S['puerta'] if p == 0 and k == 1 else S['celosia'])):
                b, h = z0 + (.05 if p == 0 else .9) + (0 if e == 0 else .1), 1.5
                P.cara([(a + tx * g * s_ + math.cos(t) * e, -(o + to * g * s_ + math.sin(t) * e), q) for s_, q in ((-1, b), (1, b), (1, b + h), (0, b + h + g * 1.3), (-1, b + h))], m)
    huecos(P, r, -w / 2, w / 2, -d, 0, 0, pisos, 3.3)
    azotea(P, r, -w / 2 + .3, w / 2 - .3, -d + .3, -2.5, z, muro, r.sample(['cuarto', 'ropa', 'tapanco'], 2))
    P.cajas = [(-w / 2, w / 2, -d, 0, -.5, z + .5)]
    return acaba(P, r, .4)


def casa_blanca(s, w, d, pisos, cual='anil'):
    """Encalada con zócalo y vanos azules, macetas en la pared"""
    r = random.Random(s)
    P, z = pieza(), 0.
    S = dict(marco='z_' + cual, madera='z_madera2', puerta={'anil': 'z_p2', 'turquesa': 'z_p1', 'verde': 'z_p5'}[cual], arco=r.choice(['medio', 'recto', 'herradura']), celosia='z_celosia2' if cual != 'anil' else 'z_p2', hojas=True, repisa='z_cal')
    muro = 'tierra_encalada'
    n = max(2, round(w / 3.))
    for p in range(pisos):
        h = 3.6 if p == 0 else 3.1
        plan = [r.choice(['vent', 'vent', 'balcon', 'chica', 'ciego']) for _ in range(n)] if p else [r.choice(['vent', 'chica', 'tienda']) for _ in range(n)]
        if p == 0:
            plan[r.randrange(n)] = 'puerta'
        fachada(P, r, -w / 2, w / 2, z, z + h, 0, muro, S, plan)
        z += h
    volumen(P, -w / 2, w / 2, -d, 0, 0, z, muro, .7, techo='z_cal')
    remate(P, r, -w / 2, w / 2, 0, z + .7, muro, r.choice(['faja', 'cuernos', 'almenas']), 'z_' + cual)
    q_ = hijo(r)
    if nivel() == 0:
        r, q_ = q_, r
        for _ in range(7):
            u, q = r.uniform(-w / 2 + .4, w / 2 - .4), r.uniform(2.4, 3.3)
            P.torno(u, .12, [(.07, q), (.12, q + .2)], r.choice(['barro', 'z_' + cual]), 6)
            mata(P, r, u, .14, q + .3, .17, r.choice(['flor_r', 'flor_m', 'verde']))
        r = q_
    if r.random() < .6:
        buganvilia(P, r, r.choice([-1, 1]) * (w / 2 - .5), .08, .8, 4.8, 'flor_m', 18)
    huecos(P, r, -w / 2, w / 2, -d, 0, 0, pisos, 3.3, marco='z_' + cual)
    azotea(P, r, -w / 2 + .3, w / 2 - .3, -d + .3, -.3, z, muro, r.choice([['cupula'], ['tapanco', 'ropa'], ['cuarto', 'macetas'], ['cupula', 'macetas']]))
    P.cajas = [(-w / 2, w / 2, -d, 0, -.5, z + .4)]
    return acaba(P, r, .5)


def casa_taller(s, w, d, muro, sombra='T4'):
    """Taller de un piso con el frente abierto y su cobertizo de lona hasta la calle"""
    r = random.Random(s)
    P, S = pieza(), estilo(r)
    muro = 'tierra_' + muro
    h, g = 4.1, min(w - 1.6, 5.)
    vano(P, -w / 2, w / 2, 0, h, 0, 0, g, 0, 2.7, muro, 'z_tienda', 2.4, 'bajo' if r.random() < .6 else 'recto', S['marco'], .22, 'z_adobe')
    volumen(P, -w / 2, w / 2, -d, 0, 0, h, muro, .6)
    remate(P, r, -w / 2, w / 2, 0, h + .6, muro, r.choice(['dientes', 'faja', 'picos']))
    q_ = hijo(r)
    if nivel() == 0:
        r, q_ = q_, r
        for k in range(4):
            u = -g * .38 + g * .25 * k
            q = r.randrange(4)
            if q == 0:
                P.caja(u - .4, u + .4, -2.2, -1.6, 0, .85, 'z_madera')
                vasija(P, u, -1.9, .5, 'z_cobre', .85)
            elif q == 1:
                tapete(P, u, -2.3, 2.4, .9, 1.6, r)
            elif q == 2:
                vasija(P, u, -1.4, r.uniform(.7, 1.2), 'barro'), vasija(P, u + .4, -1.8, .7, 'barro')
            else:
                linterna(P, u, -1., 2.7, 1.3), linterna(P, u + .3, -1.4, 2.5, 1.)
        r = q_
    toldo(P, r, -g / 2 - .3, g / 2 + .3, 3.75, 0, 1.9, .7, (sombra, sombra) if r.random() < .5 else None)
    huecos(P, r, -w / 2, w / 2, -d, 0, 0, 1, 3.4)
    azotea(P, r, -w / 2 + .3, w / 2 - .3, -d + .3, -.3, h, muro, ['tapanco', 'cuarto', 'ropa'] if w > 8 else ['tapanco'])
    P.cajas = [(-w / 2, w / 2, -d, 0, -.5, h + .4)]
    return acaba(P, r)


# ---------------------------------------------------------------- manzanas de relleno
def manzana(s, W, D, partes=6):
    """Un puño de casas pegadas que se ve desde las azoteas: volúmenes de alturas distintas, patios y torres"""
    r = random.Random(s)
    P = pieza()
    celdas = [(-W / 2, W / 2, -D / 2, D / 2)]
    while len(celdas) < partes:
        celdas.sort(key=lambda c: -(c[1] - c[0]) * (c[3] - c[2]))
        a, b, c, d = celdas.pop(0)
        t = r.uniform(.38, .62)
        if b - a > d - c:
            m = a + (b - a) * t
            celdas += [(a, m, c, d), (m, b, c, d)]
        else:
            m = c + (d - c) * t
            celdas += [(a, b, c, m), (a, b, m, d)]
    patio = r.randrange(len(celdas)) if partes > 3 else -1
    for k, (a, b, c, d) in enumerate(celdas):
        muro = 'tierra_' + r.choice(list(MUROS))
        S = estilo(r)
        if k == patio:
            P.caja(a, b, c, d, 0, 2.8, muro, sin='t'), P.cara([(a, -d, .05), (b, -d, .05), (b, -c, .05), (a, -c, .05)], 'z_azotea')
            palmita(P, r, (a + b) / 2, (c + d) / 2, r.uniform(6, 8.5))
            P.cajas.append((a, b, c, d, -.5, 2.8))
            continue
        # Cada casa se mete o sale tantito para que el conjunto no sea un cubo
        a, b, c, d = a + r.uniform(0, .5) * (a <= -W / 2), b - r.uniform(0, .5) * (b >= W / 2), c + r.uniform(0, .7) * (c <= -D / 2), d - r.uniform(0, .7) * (d >= D / 2)
        pisos = r.choice([1, 2, 2, 3, 3])
        h = 3.3 * pisos + r.uniform(0, .8)
        volumen(P, a, b, c, d, 0, h, muro, r.uniform(.5, .9), sin='')
        P.cajas.append((a, b, c, d, -.5, h + .4))
        lados = ''.join(q for q, si in (('d', b > W / 2 - .6), ('i', a < -W / 2 + .6), ('a', c < -D / 2 + .8)) if si)
        huecos(P, r, a, b, c, d, 0, pisos, 3.3, lados, S['marco'], .85)
        if d > D / 2 - .8:
            Q = pieza()
            huecos(Q, r, a, b, -.1, 0, 0, pisos, 3.3, 'a', S['marco'], .85)
            mete(P, Q, math.pi, 0, d - .1)
            u = a + (b - a) * r.uniform(.3, .7)
            P.cara([(u - .6, -d - .04, 0), (u + .6, -d - .04, 0), (u + .6, -d - .04, 2.2), (u - .6, -d - .04, 2.2)], S['puerta'])
        azotea(P, r, a + .3, b - .3, c + .3, d - .3, h, muro, r.sample(['cuarto', 'tapanco', 'ropa', 'viento' if min(b - a, d - c) > 5.5 else 'tapanco', 'cupula', 'cuarto'], r.choice([1, 2])) if b - a > 4 and d - c > 5.5 else [])
    return P


def corral(s, W, D):
    """Patio de atrás: gallinero de carrizo, higuera, leña, horno y ropa tendida"""
    r = random.Random(s)
    P = pieza()
    muro = 'tierra_' + r.choice(['ocre', 'arena', 'cafe', 'canela'])
    for a, b, c, d in ((-W / 2, W / 2, D / 2 - .3, D / 2), (-W / 2, W / 2, -D / 2, -D / 2 + .3), (-W / 2, -W / 2 + .3, -D / 2, D / 2), (W / 2 - .3, W / 2, -D / 2, D / 2)):
        P.caja(a, b, c, d, 0, 2.3, muro)
        P.cajas.append((a, b, c, d, -.5, 2.3))
    P.cara([(-.6, -D / 2 - .03, 0), (.6, -D / 2 - .03, 0), (.6, -D / 2 - .03, 1.95), (-.6, -D / 2 - .03, 1.95)], r.choice(['z_p3', 'z_p4', 'z_p1']))
    if nivel() < 2:
        tapanco(P, hijo(random.Random(s + 7)), -W / 2 + .5, -W / 2 + 3., -D / 2 + .6, -D / 2 + 3.2, 0, None)
    if r.random() < .5:
        P.torno(W * .25, -D * .25, [(.95, 0), (.9, .7), (.55, 1.3), (.2, 1.5)], 'z_adobe', 12)
        P.cara([(W * .25 - .25, D * .25 - .97, .3), (W * .25 + .25, D * .25 - .97, .3), (W * .25 + .2, D * .25 - .9, .75), (W * .25 - .2, D * .25 - .9, .75)], SOMBRA)
    if r.random() < .6:
        arbolito(P, r, W * .18, D * .1, r.uniform(4.6, 6), r.choice(['verde', 'verde_o']))
    else:
        palmita(P, r, W * .18, D * .1, r.uniform(6, 8))
    ropa(P, r, (-W / 2 + .4, D * .2, 2.1), (W * .1, D * .3, 2.1), 5)
    for _ in range(4):
        vasija(P, r.uniform(-W * .4, W * .4), -D / 2 + .7, r.uniform(.5, .9), 'barro')
    return P


# ---------------------------------------------------------------- lugares únicos
def mercado():
    """El mercado de la cúpula: sala abierta por los cuatro lados, con pórtico, cúpula de azulejo y cuatro menores"""
    r = random.Random(8)
    P = pieza()
    A, B, H = 19., 9.2, 7.6
    for k in range(4):
        Q = pieza()
        # Muro de afuera: tres arcos de cada lado y la portada en medio
        for s in (-1, 1):
            for i in range(3):
                u0, u1 = sorted((s * (5. + 4.5 * i), s * (5. + 4.5 * (i + 1))))
                paso(Q, u0, u1, 0, H, A - 1., A, (u0 + u1) / 2, 3.1, 2.7, 'z_yeso', 'ojiva', 'z_azotea', 'z_turquesa', .26, 'f' if nivel() == 2 else 'fa', 'f')
            Q.caja(*sorted((s * 18.5, s * A)), A - 1., A, 0, H, 'z_yeso')
        if nivel() < 2:
            Q.caja(-A, A, A, A + .14, H - 1., H - .75, 'z_turquesa')
        Q.caja(-A, A, A, A + .2, H - .1, H + .15, 'z_turquesa')
        if nivel() == 0:
            for i in range(24):
                u = -A + 2 * A * (i + .5) / 24
                if abs(u) > 5.2:
                    Q.cara([(u - .3, -A - .05, H - .42), (u, -A - .05, H - .68), (u + .3, -A - .05, H - .42), (u, -A - .05, H - .16)], ['z_anil', 'z_mostaza'][i % 2])
        remate(Q, r, -A, A, A, H + .15, 'z_yeso', 'almenas', paso_=2.5)
        # Portada alta
        paso(Q, -5., 5., 0, 11., A - 1.2, A + 1., 0, 5.6, 4.6, 'z_yeso', 'ojiva', 'z_azotea', 'z_turquesa', .5, 'f' if nivel() == 2 else 'fa', 'f')
        for s in (-1, 1):
            if nivel() < 2:
                Q.caja(*sorted((s * 3.7, s * 4.7)), A + 1., A + 1.08, .8, 10.2, 'z_anil')
                Q.caja(*sorted((s * 3.95, s * 4.45)), A + 1., A + 1.14, 1.1, 9.9, 'z_turquesa')
            Q.cara([(s * 5., -(A - 1.2), 0), (s * 5., -(A + 1.), 0), (s * 5., -(A + 1.), 11.), (s * 5., -(A - 1.2), 11.)], 'z_yeso')
            Q.torno(s * 5.05, A + .7, [(.55, 0), (.45, .5), (.42, 11.2), (.6, 11.5), (.6, 11.9), (.35, 12.4), (.0, 13.6)] if nivel() < 2 else [(.5, 0), (.6, 11.7), (0, 13.6)], 'z_turquesa', 8 if nivel() < 2 else 4)
        Q.caja(-4.7, 4.7, A + 1., A + 1.08, 9.7, 10.4, 'z_anil')
        Q.cara([(-5., -(A - 1.2), 11.), (5., -(A - 1.2), 11.), (5., -(A + 1.), 11.), (-5., -(A + 1.), 11.)], 'z_azotea')
        remate(Q, r, -5., 5., A + 1., 11., 'z_yeso', 'almenas')
        # Columnas y arcos que cargan la cúpula
        for i in range(3 if nivel() < 2 else 0):
            u0 = -B + 2 * B / 3 * i
            paso(Q, u0, u0 + 2 * B / 3, 0, H, B - .5, B + .5, u0 + B / 3, 4.7, 2.9, 'z_yeso', 'herradura', 'z_azotea')
            for sg in (-1, 1):
                T = pieza()
                anillo(T, u0 + B / 3, 4.7, 0, 2.9, 0, 'herradura', 'z_vino' if i != 1 else 'z_anil', .3, .03, False)
                T.v = [(x, -sg * y, z) for x, y, z in T.v]
                mete(Q, T, 0, 0, B + .5 * -sg)
        mete(P, Q, k * math.pi / 2)
    # Techo: del cuadro de afuera al aro de la cúpula
    R, n = 8.4, (32, 16, 12)[nivel()]
    pto = lambda q, a: (q * math.cos(a), q * math.sin(a))
    for k in range(n):
        a, b = TAU * k / n + math.pi / 4, TAU * (k + 1) / n + math.pi / 4
        e = lambda t: A / max(abs(math.cos(t)), abs(math.sin(t)))
        for z, m in ((H, 'z_azotea'), (H - .35, 'z_madera'))[:1 if nivel() == 2 else 2]:
            P.cara([(*pto(R, a), z), (*pto(R, b), z), (*pto(e(b), b), z), (*pto(e(a), a), z)], m)
    P.torno(0, 0, [(R, H - .35), (R, H + 3.4), (R + .5, H + 3.6), (R + .5, H + 4.1)], 'z_yeso', 32)
    P.torno(0, 0, [(R + .52, H + 3.62), (R + .52, H + 4.08)], 'z_anil', 32)
    for k in range(16 if nivel() < 2 else 0):
        a = TAU * (k + .5) / 16
        for g, e, m, z0, z1 in ((.8, .04, 'z_turquesa', H + .7, H + 2.5), (.58, .08, 'vidrio_luz', H + .85, H + 2.4)):
            for q in ((1, -1) if e > .05 else (1,)):
                x, y, tx, ty = (R + e * q) * math.cos(a), (R + e * q) * math.sin(a), -math.sin(a) * g, math.cos(a) * g
                P.cara([(x - tx, y - ty, z0), (x + tx, y + ty, z0), (x + tx, y + ty, z1), (x, y, z1 + g), (x - tx, y - ty, z1)], m)
    zc = H + 4.1
    curva = [(1., 0), (1.055, .2), (1.03, .42), (.93, .66), (.74, .9), (.5, 1.09), (.26, 1.22), (.1, 1.32), (0, 1.42)]
    P.torno(0, 0, [(R * a, zc + R * b) for a, b in curva], 'z_turquesa', 40)
    for a, b in ((.07, .24), (.5, .58)):
        # Fajas de otro azulejo sobre la cúpula
        p = lambda t: next(((x0 + (x1 - x0) * (t - z0) / (z1 - z0)) for (x0, z0), (x1, z1) in zip(curva, curva[1:]) if z0 <= t <= z1), 0)
        P.torno(0, 0, [(R * p(t) + .06, zc + R * t) for t in (a, (a + b) / 2, b)], 'z_anil' if a < .3 else 'z_mostaza', 40)
    P.torno(0, 0, [(.35, zc + R * 1.36), (.2, zc + R * 1.5), (.55, zc + R * 1.58), (.15, zc + R * 1.68), (.35, zc + R * 1.74), (0, zc + R * 2.)], 'z_oro', 10)
    for x in (-1, 1):
        for y in (-1, 1):
            cupula(P, x * 14.1, y * 14.1, 3.3, H, 'z_verde' if x * y > 0 else 'z_mostaza', .35, 'z_yeso', .25)
            P.caja(x * 18.4 - 1.1, x * 18.4 + 1.1, y * 18.4 - 1.1, y * 18.4 + 1.1, 0, 9.8, 'z_yeso')
            cupula(P, x * 18.4, y * 18.4, 1.1, 9.8, 'z_turquesa', .2, 'z_yeso', .6)
    # Candil de la cúpula y faroles en los pasillos
    P.tubo([(0, 0, zc + 3), (0, 0, 7.)], [.05, .05], 'z_hierro', 4)
    P.torno(0, 0, [(2.1, 6.9), (2.2, 7.05), (2.1, 7.2)], 'z_oro', 16)
    if nivel() == 0:
        for k in range(12):
            if k % 3:
                linterna(P, 2.1 * math.cos(TAU * k / 12), 2.1 * math.sin(TAU * k / 12), 6.95, 1.7)
            a = TAU * (k + .5) / 12
            if k % 3 == 0:
                linterna(P, 13.8 * math.cos(a), 13.8 * math.sin(a), H - .4, 2.2)
    # Suelo de lajas con su estrella
    P.cara([(-A, -A, .1), (A, -A, .1), (A, A, .1), (-A, A, .1)], 'z_laja')
    for k in range(4):
        a, b = 1.6, B - .8
        g = lambda x, y: (x * math.cos(k * math.pi / 2) - y * math.sin(k * math.pi / 2), x * math.sin(k * math.pi / 2) + y * math.cos(k * math.pi / 2), .125)
        P.cara([g(0, 0), g(a, a * 1.2), g(0, b), g(-a, a * 1.2)], 'z_turquesa')
    return P


kit.material('z_laja', 'b9a688', 'losa', .85)


def torre_alba():
    """La torre alta: cuerpo cuadrado con paños de rombos, segundo cuerpo y linterna de azulejo"""
    r = random.Random(3)
    P = pieza()
    a, h = 4.3, 33.
    P.tronco((-a - .5, a + .5, -a - .5, a + .5), 0, (-a, a, -a, a), 2.2, 'z_piedra')
    P.caja(-a, a, -a, a, 2.2, h, 'tierra_palo', sin='t')
    for k in range(4):
        Q = pieza()
        for s in (-1, 1):
            Q.caja(*sorted((s * (a - .75), s * (a + .06))), a, a + .12, 2.2, h, 'tierra_canela')
        for z in (2.6, 11., 20.4, 31.6):
            Q.caja(-a, a, a, a + .16, z, z + .55, 'z_yeso')
            Q.caja(-a + .2, a - .2, a + .16, a + .19, z + .14, z + .4, 'z_turquesa')
        # Ventanas gemelas, una altura por cara
        for z in ((5.2, 14.2), (6.6, 14.2), (4.4, 14.2), (7.2, 14.2))[k]:
            for s in (-.62, .62):
                Q.cara([(s - .42, -a - .05, z), (s + .42, -a - .05, z), (s + .42, -a - .05, z + 1.9), (s, -a - .05, z + 2.6), (s - .42, -a - .05, z + 1.9)], SOMBRA)
            Q.caja(-1.35, -1.15, a, a + .12, z - .2, z + 2.9, 'z_yeso'), Q.caja(1.15, 1.35, a, a + .12, z - .2, z + 2.9, 'z_yeso')
            Q.caja(-1.35, 1.35, a, a + .12, z + 2.8, z + 3.05, 'z_yeso'), Q.caja(-.1, .1, a, a + .1, z, z + 2., 'z_yeso')
        # Red de rombos entre las fajas de arriba
        if nivel() < 2:
            for z0, z1, n in ((21.4, 31.2, 4), (11.9, 13.4, 5)) if nivel() == 0 else ((21.4, 31.2, 3),):
                L = 2 * (a - .85) / n
                m = max(1, round((z1 - z0) / (L * 1.5)))
                T = (z1 - z0) / m
                for i in range(n):
                    for j in range(m):
                        u, z = -a + .85 + L * i, z0 + T * j
                        for p, q in (((u, z), (u + L, z + T)), ((u + L, z), (u, z + T))):
                            ec.viga(Q, p, q, a, .17, .1, 'z_yeso')
        remate(Q, r, -a - .35, a + .35, a + .35, h + 1.1, 'z_yeso', 'almenas')
        mete(P, Q, k * math.pi / 2)
    P.caja(-a - .35, a + .35, -a - .35, a + .35, h, h + 1.1, 'z_yeso', 'z_azotea')
    b, z = 2.3, h + 1.1
    P.caja(-b, b, -b, b, z, z + 7.6, 'tierra_palo')
    for k in range(4):
        Q = pieza()
        Q.cara([(-.8, -b - .04, z + .8), (.8, -b - .04, z + .8), (.8, -b - .04, z + 4.), (0, -b - .04, z + 5.1), (-.8, -b - .04, z + 4.)], 'vidrio_luz')
        anillo(Q, 0, 1.6, z + .8, z + 4., b, 'ojiva', 'z_turquesa', .3)
        Q.caja(-b, b, b, b + .1, z + 6.3, z + 7.1, 'z_anil')
        remate(Q, r, -b, b, b + .1, z + 7.6, 'z_yeso', 'picos')
        mete(P, Q, k * math.pi / 2)
    cupula(P, 0, 0, 2., z + 7.6, 'z_turquesa', .35, 'z_yeso', .5, None)
    t = z + 7.6 + .7 + 3.
    P.torno(0, 0, [(.08, t - .3), (.08, t + .3), (.5, t + .8), (.08, t + 1.2), (.36, t + 1.6), (.08, t + 1.95), (.22, t + 2.2), (0, t + 3.4)], 'z_oro', 10)
    P.cara([(-1., -a - .52, 0), (1., -a - .52, 0), (1., -a - .3, 2.6), (-1., -a - .3, 2.6)], 'z_p3')
    P.caja(-1.3, 1.3, a, a + .55, 2.6, 2.95, 'z_yeso')
    return P


def tinas(s, W, D, redondas=True):
    """Tinas de los curtidores: panal de pozos con tintes, y los andadores entre ellos"""
    r = random.Random(s)
    P = pieza()
    h = 1.
    P.caja(-W / 2, W / 2, -D / 2, D / 2, 0, h, 'z_adobe', 'z_azotea')
    n = max(2, round(W / 2.5))
    m = max(2, round(D / 2.4))
    colores = ['z_t1', 'z_t2', 'z_t3', 'z_t4', 'z_t5', 'z_t6', 'z_t7', 'z_t8', 'z_t2', 'z_t4']
    fila = [r.choice(colores) for _ in range(m)]
    for j in range(m):
        for i in range(n - (j % 2 if redondas else 0)):
            x = -W / 2 + W * (i + .5 + (.5 if redondas and j % 2 else 0)) / n
            y = -D / 2 + D * (j + .5) / m
            c = fila[j] if r.random() < .6 else r.choice(colores)
            if r.random() < .06:
                continue
            if redondas:
                R = r.uniform(.86, 1.)
                P.torno(x, y, [(R + .2, h), (R + .16, h + .28), (R, h + .28), (R, h + .02)], 'z_cal' if r.random() < .8 else 'z_yeso', (14, 8, 6)[nivel()])
                P.cara([(x + R * math.cos(TAU * k / 12), -(y + R * math.sin(TAU * k / 12)), h + .1) for k in range(12)], c)
            else:
                a, b = W / n * .4, D / m * .4
                for u0, u1, o0, o1 in ((-a - .16, a + .16, b, b + .16), (-a - .16, a + .16, -b - .16, -b), (-a - .16, -a, -b, b), (a, a + .16, -b, b)):
                    P.caja(x + u0, x + u1, y + o0, y + o1, h, h + .3, 'z_cal')
                P.cara([(x - a, -(y - b), h + .12), (x + a, -(y - b), h + .12), (x + a, -(y + b), h + .12), (x - a, -(y + b), h + .12)], c)
    # Escalones y pieles puestas a escurrir en la orilla
    for k in range(3):
        P.caja(-1.2, 1.2, D / 2, D / 2 + .35 * (3 - k), 0, h * (k + 1) / 3.5, 'z_adobe')
    if nivel() < 2:
        for k in range(round(W / 1.7)):
            u = -W / 2 + .8 + 1.7 * k
            if abs(u) > 1.6 and r.random() < .7:
                P.cara([(u - .55, -(D / 2 - .3), h + .02), (u + .55, -(D / 2 - .3), h + .02), (u + .5, -(D / 2 + .06), h - .1), (u - .5, -(D / 2 + .06), h - .1)], 'z_cuero2')
                P.cara([(u - .5, -(D / 2 + .06), h - .1), (u + .5, -(D / 2 + .06), h - .1), (u + .35, -(D / 2 + .08), .25), (u - .3, -(D / 2 + .08), .2)], r.choice(['z_cuero', 'z_cuero2', 'z_cuero3', 'z_e3']))
    return P


def tendal(s, W, filas=2):
    """Bastidores con pieles al sol"""
    r = random.Random(s)
    P = pieza()
    for f in range(filas):
        o = (f - (filas - 1) / 2) * 1.7
        n = round(W / 1.6)
        for k in range(n + 1):
            u = -W / 2 + W * k / n
            P.caja(u - .05, u + .05, o - .05, o + .05, 0, 2.5, 'z_madera2', sin='t')
        for z in (1.35, 2.4):
            P.caja(-W / 2 - .2, W / 2 + .2, o - .035, o + .035, z, z + .07, 'z_madera2')
        for k in range(n):
            for z in (1.38, 2.43):
                if r.random() < .8 and nivel() < 2:
                    u = -W / 2 + W * (k + .5) / n
                    c, a, h = r.choice(['z_cuero', 'z_cuero2', 'z_cuero3', 'z_e1', 'z_e3', 'z_cuero2']), W / n * .4, r.uniform(.75, .98)
                    for q in (-.05, .05):
                        P.cara([(u - a, -(o + q * .6), z + .05), (u + a, -(o + q * .6), z + .05), (u + a * .8, -(o + q), z - h * .8), (u + a * .2, -(o + q), z - h), (u - a * .7, -(o + q), z - h * .85)], c)
    return P


def caravasar():
    """Posada de caravanas: portada, patio con dos pisos de arcos, pozo y escalera a la galería"""
    r = random.Random(12)
    P = pieza()
    A, B, H1, H2 = 21., 12.6, 4.6, 8.8        # medio lado, medio patio, alto de cada piso
    G = B + 3.2                                # fondo de la galería
    muro, claro = 'tierra_arena', 'z_yeso'
    for k in range(4):
        Q = pieza()
        # Por fuera: muro alto con contrafuertes redondos y ventanas arriba
        n = 8
        for i in range(n):
            u0 = -A + 2 * A * i / n
            u1 = u0 + 2 * A / n
            c = (u0 + u1) / 2
            if k == 0 and abs(c) < 5.3:
                continue
            P_ = 'chica' if i % 2 else 'nicho'
            Q.cara([(u0, -A, 0), (u1, -A, 0), (u1, -A, H1), (u0, -A, H1)], muro)
            vano(Q, u0, u1, H1, H2 + .4, A, c, 1.1 if P_ == 'nicho' else .7, H1 + 1.1, H1 + 2.3, muro, 'z_celosia' if P_ == 'nicho' else SOMBRA, .3, 'ojiva', claro, .14)
        P1 = [(-A, A)] if k else [(-A, -5.25), (5.25, A)]
        for u0, u1 in P1:
            Q.cara([(u0, -A, H2 + .4), (u1, -A, H2 + .4), (u1, -A, H2 + 1.3), (u0, -A, H2 + 1.3)], muro)
            remate(Q, r, u0, u1, A, H2 + 1.3, muro, 'almenas')
            if nivel() < 2:
                Q.caja(u0, u1, A, A + .1, H1 - .1, H1 + .12, claro)
        for u in (-13, 13) if k == 0 else (-10.5, 0, 10.5):
            Q.torno(u, A, [(1.15, 0), (1.05, H2), (.6, H2 + 1.1), (0, H2 + 1.6)] if nivel() < 2 else [(1.1, 0), (0, H2 + 1.6)], muro, (7, 6, 3)[nivel()], 0, math.pi)
        # Patio: cinco arcos por lado y por piso
        m = 5 if nivel() < 2 else 3
        L = 2 * B / m
        for z0, z1, w, zs, arco in ((0, H1, 3.7, 2.1, 'ojiva'), (H1, H2, 3.5, H1 + 1.9, 'medio')):
            for i in range(m):
                u0 = -B + L * i
                abre = k == 0 and i == 2 and z0 == 0
                c = u0 + L / 2
                # El arco se ve desde el patio: de cara al centro
                paso(Q, u0, u0 + L, z0, z1, B, B + .55, c, w, min(zs, z1 - w * .21) if nivel() == 2 else zs, muro if z0 else 'tierra_sillar', 'bajo' if nivel() == 2 else arco, 'z_azotea', claro if z0 == 0 else 'z_anil', .2, 'a')
                if nivel() < 2 and not abre:
                    # Cuarto de cada huésped
                    Q.cara([(c - .6, -(G - .04), z0), (c + .6, -(G - .04), z0), (c + .6, -(G - .04), z0 + 2.2), (c - .6, -(G - .04), z0 + 2.2)], r.choice(['z_p1', 'z_p3', 'z_p4', 'z_tienda']))
                    if z0 and not (k == 1 and i == 0):
                        Q.caja(u0 + .4, u0 + L - .4, B + .1, B + .2, z0, z0 + .95, 'z_celosia')
            hueco = k == 0 and z0 == 0
            for u0, u1 in ([(-G, -2.6), (2.6, G)] if hueco else [(-G, G)]):
                Q.cara([(u0, -G, z0), (u1, -G, z0), (u1, -G, z1), (u0, -G, z1)], muro)
        if nivel() < 2:
            Q.cara([(-B, -B, H1 - .02), (B, -B, H1 - .02), (G, -G, H1 - .02), (-G, -G, H1 - .02)], 'z_madera')
        Q.cara([(-B, -B, H1 + .02), (B, -B, H1 + .02), (G, -G, H1 + .02), (-G, -G, H1 + .02)], 'z_laja')
        # Azotea y su pretil hacia el patio
        Q.cara([(-B, -B, H2), (B, -B, H2), (A, -A, H2), (-A, -A, H2)], 'z_azotea')
        Q.cara([(-A, -A + .3, H2), (A, -A + .3, H2), (A, -A + .3, H2 + 1.3), (-A, -A + .3, H2 + 1.3)], muro)
        if nivel() < 2:
            Q.caja(-B, B, B, B + .3, H2, H2 + .8, muro)
            Q.caja(-B, B, B - .08, B, H2 - .05, H2 + .2, 'z_turquesa')
        mete(P, Q, k * math.pi / 2)
        s, t = [(1, 1), (1, -1), (-1, 1), (-1, -1)][k]
        P.torno(s * A, t * A, [(2.3, 0), (2.05, H2 + 2.2), (2.35, H2 + 2.5), (2.35, H2 + 3.3), (0, H2 + 3.3)], muro, 14)
        cupula(P, s * A, t * A, 1.7, H2 + 3.3, 'z_turquesa' if s == t else 'z_yeso', .15, claro, .2)
    # Portada y túnel de entrada
    paso(P, -5.25, 5.25, 0, 13.2, A - .4, A + 1.4, 0, 4.4, 4.2, 'tierra_sillar', 'ojiva', 'z_azotea', 'z_turquesa', .5, 'fa')
    for s in (-1, 1):
        P.cara([(s * 2.6, -(A - .4), 0), (s * 2.6, -B, 0), (s * 2.6, -B, H1), (s * 2.6, -(A - .4), H1)], muro)
        P.cara([(s * 5.25, -(A - .4), 0), (s * 5.25, -(A + 1.4), 0), (s * 5.25, -(A + 1.4), 13.2), (s * 5.25, -(A - .4), 13.2)], 'tierra_sillar')
        P.torno(s * 5.25, A + 1., [(1., 0), (.85, 13.2), (1.15, 13.8), (1.15, 14.8), (.7, 15.6), (0, 16.8)], 'tierra_sillar', 10)
        for z in (3., 6.4, 9.8) if nivel() < 2 else ():
            vano(P, *sorted((s * 3.3, s * 4.4)), z, z + 2.7, A + 1.45, s * 3.85, .8, z + .3, z + 1.7, claro, 'z_anil', .12, 'ojiva')
    P.cara([(-5.25, -(A - .4), 13.2), (5.25, -(A - .4), 13.2), (5.25, -(A + 1.4), 13.2), (-5.25, -(A + 1.4), 13.2)], 'z_azotea')
    P.caja(-5.2, 5.2, A + 1.4, A + 1.55, 11.4, 12.4, 'z_anil'), P.caja(-5.2, 5.2, A + 1.4, A + 1.6, 12.4, 12.6, claro)
    remate(P, r, -5.2, 5.2, A + 1.4, 13.2, 'tierra_sillar', 'almenas')
    if nivel() == 0:
        for i in range(9):
            u = -4.6 + 1.15 * i
            P.cara([(u - .42, -(A + 1.58), 11.9), (u, -(A + 1.58), 11.5), (u + .42, -(A + 1.58), 11.9), (u, -(A + 1.58), 12.3)], ['z_turquesa', 'z_mostaza'][i % 2])
    # Escalera del patio a la galería, pegada al lado derecho
    n = 23
    for i in range(n if nivel() < 2 else 0):
        z = H1 * (i + 1) / n
        y = -B + .4 + 7.4 * i / n
        P.cara([(B - 1.9, -y, z), (B - .05, -y, z), (B - .05, -(y + 7.4 / n), z), (B - 1.9, -(y + 7.4 / n), z)], 'z_laja')
        P.cara([(B - 1.9, -y, z - H1 / n), (B - .05, -y, z - H1 / n), (B - .05, -y, z), (B - 1.9, -y, z)], 'z_yeso')
    P.cara([(B - 1.9, B - .4, 0), (B - 1.9, B - 7.8, 0), (B - 1.9, B - 7.8, H1)], muro)
    P.cara([(B - 1.9, B - 7.8, 0), (B, B - 7.8, 0), (B, B - 7.8, H1), (B - 1.9, B - 7.8, H1)], muro)
    if nivel() == 2:
        P.cara([(-G, -G, .06), (G, -G, .06), (G, G, .06), (-G, G, .06)], 'z_laja')
        return P
    # Pozo
    P.torno(0, 0, [(2.6, 0), (2.6, .3), (1.9, .3), (1.75, .95), (1.5, .95), (1.5, .5)], 'z_piedra', 8, giro=TAU / 16)
    P.torno(0, 0, [(1.52, .6), (0, .6)], 'agua', 12)
    for s in (-1, 1):
        P.caja(s * 1.65 - .1, s * 1.65 + .1, -.1, .1, .9, 3.1, 'z_madera')
    P.caja(-1.9, 1.9, -.09, .09, 3.1, 3.3, 'z_madera')
    vasija(P, 0, 0, .5, 'z_cobre', 1.9)
    P.cara([(-G, -G, .06), (G, -G, .06), (G, G, .06), (-G, G, .06)], 'z_laja')
    return P


def puerta_herreros():
    """Arco sobre la calle: dos torres de sillar, herradura de hierro y cobre, y un cuarto de guardia encima"""
    r = random.Random(21)
    P = pieza()
    a, zs, H, f = 5.4, 4.6, 12.4, 2.6          # medio claro, impostas, alto, medio fondo
    paso(P, -a - .6, a + .6, 0, H, -f, f, 0, 2 * a, zs - 1.2, 'tierra_sillar', 'medio', 'z_piedra', 'z_hierro', .55)
    for s in (-1, 1):
        u = s * (a + 2.6)
        P.tronco((u - 2.9, u + 2.9, -f - 1., f + 1.), 0, (u - 2.4, u + 2.4, -f - .6, f + .6), H + 3.4, 'tierra_sillar')
        P.caja(u - 2.75, u + 2.75, -f - .95, f + .95, H + 3.4, H + 4.3, 'z_yeso')
        for q in range(4):
            Q = pieza()
            c = 2.75 if q % 2 == 0 else f + .95
            e = f + .95 if q % 2 == 0 else 2.75
            remate(Q, r, -c, c, e, H + 4.3, 'tierra_sillar', 'almenas')
            mete(P, Q, q * math.pi / 2, u, 0)
        P.torno(u, 0, [(1.9, H + 4.3), (1.6, H + 5.6), (.8, H + 7.2), (.18, H + 8.4), (0, H + 10.4)], 'L_cobre', 8)
        for sg in (-1, 1):
            Q = pieza()
            for z in (4.6, 8.6, 12.):
                Q.cara([(-.32, -.05, z), (.32, -.05, z), (.32, -.05, z + 1.3), (0, -.05, z + 1.8), (-.32, -.05, z + 1.3)], SOMBRA)
            # Herrajes: la herradura, el martillo y las tenazas de los gremios
            Q.torno(0, 0, [(0, 0), (0, .01)], 'z_hierro', 3)
            pts = perfil(0, 1.3, 6.6, 'herradura', 8)
            for p, q in zip(pts, pts[1:]):
                ec.viga(Q, p, q, 0, .3, .16, 'z_hierro')
            linterna(Q, 1.5, .5, 4.6, 2.4)
            mete(P, Q, 0 if sg > 0 else math.pi, u, sg * (f + .86))
    for sg in (-1, 1):
        Q = pieza()
        # Cuarto de guardia: celosía corrida sobre ménsulas y clavos de hierro
        Q.caja(-4.2, 4.2, f, f + 1.1, H - 3.4, H - .5, 'z_celosia')
        for z in (H - 3.5, H - 2.4, H - .6):
            Q.caja(-4.35, 4.35, f, f + 1.2, z, z + .16, 'z_madera')
        for k in range(7):
            u = -4.2 + 1.4 * k
            Q.caja(u - .07, u + .07, f + 1.05, f + 1.18, H - 3.4, H - .5, 'z_madera')
            Q.tronco((u - .1, u + .1, f, f + .15), H - 4.4, (u - .1, u + .1, f, f + 1.05), H - 3.5, 'z_madera')
        Q.tronco((-4.5, 4.5, f, f + 1.4), H - .45, (-3.9, 3.9, f, f + .3), H + .3, 'L_cobre')
        for k in range(9):
            t = math.pi * (k + .5) / 9
            Q.torno((a + .3) * math.cos(t), f + .1, [(.0, 0), (.0, .01)], 'z_oro', 3)
            x, z = (a + .32) * math.cos(t), zs - 1.2 + (a + .32) * math.sin(t)
            Q.caja(x - .13, x + .13, f + .05, f + .2, z - .13, z + .13, 'z_cobre')
        mete(P, Q, 0 if sg > 0 else math.pi)
    P.cara([(-a - .6, f, H), (a + .6, f, H), (a + .6, -f, H), (-a - .6, -f, H)], 'z_azotea')
    for sg in (-1, 1):
        P.caja(-a, a, *sorted((sg * (f - .3), sg * f)), H, H + 1., 'tierra_sillar')
    P.tubo([(0, 0, zs + a - 1.2), (0, 0, zs + a - 2.6)], [.04, .04], 'z_hierro', 4)
    linterna(P, 0, 0, zs + a - 2.5, 3.4)
    return P


def neveria():
    """Donde se guarda el hielo: cono escalonado de adobe, con su muro de sombra y tres torres de viento"""
    r = random.Random(33)
    P = pieza()
    p, R, z, n = [], 10.5, 0., 13
    for k in range(n):
        q = 10.5 * (1 - (k / n) ** 1.35) + .9
        h = 1.15 + .35 * k / n
        p += [(q, z), (q - .12, z + h)]
        z += h
    p += [(.75, z), (.6, z + 1.2), (.0, z + 1.3)]
    if nivel() == 0:
        P.torno(0, 0, p, 'tierra_ocre', 28, liso=False)
    else:
        P.torno(0, 0, [(11.4, 0), (10.6, 3.6), (8.4, 8.4), (5., 13.2), (.9, z), (0, z + 1.3)], 'tierra_ocre', 20 if nivel() == 1 else 10, liso=True)
    # Contrafuertes en cruz que trepan el cono
    for k in range(8):
        Q = pieza()
        Q.tronco((-.45, .45, 9.6, 12.2), 0, (-.3, .3, 6.6, 7.6), 9.2, 'tierra_canela')
        mete(P, Q, TAU * (k + .5) / 8)
    # Entrada
    Q = pieza()
    vano(Q, -2.4, 2.4, 0, 5., 13.2, 0, 2.2, 0, 2.2, 'tierra_ocre', 'z_p1', .7, 'ojiva', 'z_turquesa', .3)
    Q.caja(-2.4, 2.4, 9., 13.2, 0, 5., 'tierra_ocre', 'z_azotea', sin='f')
    remate(Q, r, -2.4, 2.4, 13.2, 5., 'tierra_ocre', 'almenas')
    farolito(Q, -1.8, 13.2, 3.1), farolito(Q, 1.8, 13.2, 3.1)
    mete(P, Q)
    # Las tres torres de viento, atrás y de alturas distintas, sobre su cuarto
    P.caja(-10.5, 10.5, -19.5, -12.6, 0, 4.6, 'tierra_arena', 'z_azotea')
    Q = pieza()
    huecos(Q, r, -10.5, 10.5, -19.5, -12.6, 0, 1, 3.3, 'dia', 'z_yeso', 1.)
    mete(P, Q)
    for u, h, a, m in ((-7., 11., 1.9, 'tierra_arena'), (0., 16.5, 2.3, 'tierra_palo'), (7.2, 9., 1.7, 'tierra_ocre')):
        torre_viento(P, r, u, -16., 4.6, h, a, m)
    return P


def banos():
    """Baños de las nueve cúpulas: sala baja encalada, linternillas de vidrio y chimeneas de la caldera"""
    r = random.Random(44)
    P = pieza()
    W, D, h = 26., 20., 5.2
    S = dict(marco='z_anil', madera='z_madera2', puerta='z_p2', arco='herradura', celosia='z_celosia2', hojas=False, repisa=None)
    muro = 'tierra_encalada'
    for k, (L, F) in enumerate(((W, D / 2), (D, W / 2), (W, D / 2), (D, W / 2))):
        Q = pieza()
        n = round(L / 3.4)
        for i in range(n):
            u0 = -L / 2 + L * i / n
            if k == 0 and abs(u0 + L / n / 2) < 3.9:
                continue
            c = u0 + L / n / 2
            vano(Q, u0, u0 + L / n, 0, h, F, c, .7, 2.6, 3.3, muro, SOMBRA if i % 2 else 'z_celosia2', .3, 'herradura', 'z_anil', .16)
        Q.caja(-L / 2, -3.9 if k == 0 else L / 2, F, F + .05, 0, 1.3, 'z_anil')
        if k == 0:
            Q.caja(3.9, L / 2, F, F + .05, 0, 1.3, 'z_anil')
        remate(Q, r, -L / 2, L / 2, F, h + .6, muro, 'picos')
        mete(P, Q, k * math.pi / 2)
    volumen(P, -W / 2, W / 2, -D / 2, D / 2, h - .01, h, muro, .6, sin='', techo='z_cal')
    # Portada con su vestíbulo
    paso(P, -3.9, 3.9, 0, 7.8, D / 2 - .2, D / 2 + 1., 0, 3.6, 3., muro, 'herradura', 'z_turquesa', 'z_turquesa', .45, 'f')
    P.caja(-3.9, 3.9, D / 2 - .4, D / 2 + 1., 7.8, 8.2, 'z_anil')
    P.cara([(-1.8, -(D / 2 - .1), 0), (1.8, -(D / 2 - .1), 0), (1.8, -(D / 2 - .1), 5.4), (-1.8, -(D / 2 - .1), 5.4)], 'z_p2')
    for s in (-1, 1):
        P.cara([(s * 3.9, -(D / 2 - .4), 0), (s * 3.9, -(D / 2 + 1.), 0), (s * 3.9, -(D / 2 + 1.), 7.8), (s * 3.9, -(D / 2 - .4), 7.8)], muro)
        if nivel() == 0:
            for z in range(8):
                P.cara([(s * 3.2 - .35, -(D / 2 + 1.04), 1.2 + .8 * z), (s * 3.2, -(D / 2 + 1.04), .8 + .8 * z), (s * 3.2 + .35, -(D / 2 + 1.04), 1.2 + .8 * z), (s * 3.2, -(D / 2 + 1.04), 1.6 + .8 * z)], ['z_anil', 'z_turquesa', 'z_mostaza'][z % 3])
    remate(P, r, -3.9, 3.9, D / 2 + 1., 8.2, muro, 'almenas')
    # Las cúpulas con sus vidrios de estrella
    for u, o, R, m in ((0, 0, 4., 'z_turquesa'), (-8.4, 4.6, 2.7, 'z_cal'), (8.4, 4.6, 2.7, 'z_cal'), (-8.4, -4.6, 2.7, 'z_cal'), (8.4, -4.6, 2.7, 'z_cal'), (0, 7., 1.9, 'z_cal'), (0, -7., 1.9, 'z_cal'), (-8.6, 0, 1.4, 'z_anil'), (8.6, 0, 1.4, 'z_anil')):
        cupula(P, u, o, R, h, m, .3, 'z_yeso', .05)
        if nivel() < 2:
            for q in range(2 if R > 2 else 1):
                t = .55 + .5 * q
                for i in range(round(7 * R / 2.7) - 2 * q):
                    a = TAU * i / (round(7 * R / 2.7) - 2 * q) + q
                    x, y, z = R * math.cos(t) * math.cos(a), R * math.cos(t) * math.sin(a), h + .3 * R + R * math.sin(t)
                    P.torno(u + x, o + y, [(.2, z - .12), (.2, z + .16), (.0, z + .28)], 'z_luz', 5)
    for u, z in ((-3.4, 9.6), (3.2, 8.4)):
        P.caja(u - .55, u + .55, -D / 2 + .5, -D / 2 + 1.6, h, z, 'tierra_ladrillo')
        P.caja(u - .7, u + .7, -D / 2 + .35, -D / 2 + 1.75, z, z + .3, 'z_yeso')
    return P


def palomar():
    """Torre de palomas: cilindro de adobe lleno de nidos, con cenefa y torrecillas"""
    r = random.Random(55)
    P = pieza()
    R, h = 4.6, 11.
    P.torno(0, 0, [(R + .4, 0), (R + .1, 1.2), (R, 1.3), (R - .25, h), (R + .15, h + .5), (R + .15, h + 1.3), (R - .2, h + 1.3), (R - .2, h + .6)], 'tierra_arena', 24)
    P.torno(0, 0, [(R + .18, h + .52), (R + .18, h + 1.1)], 'z_cal', 24)
    P.torno(0, 0, [(R - .2, h + .6), (0, h + 1.)], 'z_azotea', 24)
    if nivel() < 2:
        for j in range(7):
            for i in range(22):
                if nivel() and (i + j) % 2:
                    continue
                a = TAU * (i + .5 * (j % 2)) / 22
                z = 3.6 + .98 * j
                q = R + .03 - .25 * (z - 1.3) / (h - 1.3)
                x, y, tx, ty = q * math.cos(a), q * math.sin(a), -math.sin(a) * .2, math.cos(a) * .2
                P.cara([(x - tx, y - ty, z), (x + tx, y + ty, z), (x + tx, y + ty, z + .36), (x, y, z + .56), (x - tx, y - ty, z + .36)], SOMBRA)
                if nivel() == 0 and j % 2 == 0:
                    P.caja(x * 1.02 - .03, x * 1.02 + .03, -y * 1.02 - .03, -y * 1.02 + .03, z - .12, z - .05, 'z_madera2')
    for k in range(6):
        a = TAU * k / 6
        u, o = (R - .1) * math.cos(a), (R - .1) * math.sin(a)
        P.torno(u, o, [(.55, h + 1.2), (.5, h + 2.6), (.7, h + 2.8), (.0, h + 4.4)], 'tierra_arena' if k % 2 else 'z_cal', 8)
    P.torno(0, 0, [(1.3, h + .9), (1.3, h + 3.4), (1.6, h + 3.6), (1.2, h + 4.6), (0, h + 5.8)], 'z_cal', 12)
    P.cara([(-.55, -R - .42, 0), (.55, -R - .42, 0), (.55, -R - .2, 2.), (-.55, -R - .2, 2.)], 'z_p1')
    return P


def noria():
    """La base de la rueda: pilas de piedra, estanque y el acueducto que se lleva el agua"""
    P = pieza()
    for s in (-1, 1):
        o = s * 1.7
        P.tronco((-3.4, 3.4, o - .55, o + .55), 0, (-.9, .9, o - .45, o + .45), 8., 'z_piedra')
        P.caja(-1.1, 1.1, o - .6, o + .6, 8., 8.4, 'z_yeso')
    # Estanque largo bajo la rueda
    for a, b, c, d in ((-9., 9., 1.05, 1.5), (-9., 9., -1.5, -1.05), (-9.4, -9., -1.5, 1.5), (9., 9.4, -1.5, 1.5)):
        P.caja(a, b, c, d, 0, 1., 'z_piedra')
    P.cara([(-9., -1.05, .75), (9., -1.05, .75), (9., 1.05, .75), (-9., 1.05, .75)], 'agua')
    # Acueducto: sale de lo alto de la rueda hacia el muro
    for k in range(6):
        u0 = 3.4 + 5. * k
        Q = pieza()
        paso(Q, u0, u0 + 5., 0, 11.6, -3.5, -2.3, u0 + 2.5, 3.7, 5.4, 'z_piedra' if k % 2 else 'tierra_sillar', 'medio', 'z_piedra', None)
        mete(P, Q)
    P.caja(2., 33.4, -3.7, -3.4, 11.6, 12.3, 'z_piedra'), P.caja(2., 33.4, -2.4, -2.1, 11.6, 12.3, 'z_piedra')
    P.cara([(2., 3.4, 12.05), (33.4, 3.4, 12.05), (33.4, 2.4, 12.05), (2., 2.4, 12.05)], 'agua')
    P.cara([(33.4, 3.5, 0), (33.4, 2.3, 0), (33.4, 2.3, 11.6), (33.4, 3.5, 11.6)], 'z_piedra')
    return P


def noria_rueda():
    """La rueda sola, con el eje en el origen: la mueve zoco.gd"""
    P = pieza()
    R, n = 6.7, 16
    g = lambda q, a, o: (q * math.cos(a), -o, q * math.sin(a))
    for o in (-.75, .75):
        for q0, q1 in ((R, R - .34), (R * .55, R * .55 - .24)):
            for k in range(n * 2):
                a, b = TAU * k / (2 * n), TAU * (k + 1) / (2 * n)
                P.cara([g(q0, a, o), g(q0, b, o), g(q1, b, o), g(q1, a, o)], 'z_madera2')
                P.cara([g(q0, a, o), g(q0, b, o), g(q0, b, o - math.copysign(.16, o)), g(q0, a, o - math.copysign(.16, o))], 'z_madera')
                P.cara([g(q1, a, o), g(q1, b, o), g(q1, b, o - math.copysign(.16, o)), g(q1, a, o - math.copysign(.16, o))], 'z_madera')
        for k in range(n):
            a = TAU * k / n
            t = .11
            c, s = math.cos(a), math.sin(a)
            for e in (0, -math.copysign(.12, o)):
                P.cara([(q * c - w * s, -(o + e), q * s + w * c) for q, w in ((.3, -t), (R - .2, -t), (R - .2, t), (.3, t))], 'z_madera')
    for k in range(n):
        a = TAU * (k + .5) / n
        p, q = g(R - .1, a, -.75), g(R - .1, a, .75)
        P.tubo([p, q], [.09, .09], 'z_madera', 5)
        # Cangilón de barro
        x, z = (R + .1) * math.cos(a), (R + .1) * math.sin(a)
        P.torno(x, 0, [(.0, z - .34), (.2, z - .3), (.27, z), (.17, z + .24), (.21, z + .32)], 'barro', 8)
    P.tubo([(0, 2.1, 0), (0, -2.1, 0)], [.28, .28], 'z_madera3', 8)
    return P


def aljibe():
    """Pileta en estrella con su fuente de tres platos"""
    P = pieza()
    pts = [((4.6 if k % 2 == 0 else 3.5) * math.cos(TAU * k / 16), (4.6 if k % 2 == 0 else 3.5) * math.sin(TAU * k / 16)) for k in range(16)]
    for e, z0, z1, m in ((1.08, 0, .2, 'z_piedra'), (1., .2, .85, 'z_turquesa'), (.9, .85, .55, 'z_yeso')):
        for a, b in zip(pts, pts[1:] + pts[:1]):
            P.cara([(a[0] * e, a[1] * e, z0), (b[0] * e, b[1] * e, z0), (b[0] * e, b[1] * e, z1), (a[0] * e, a[1] * e, z1)], m)
            f = {1.08: 1., 1.: .9, .9: .9}[e]
            P.cara([(a[0] * e, a[1] * e, z1), (b[0] * e, b[1] * e, z1), (b[0] * f, b[1] * f, z1), (a[0] * f, a[1] * f, z1)], 'z_yeso' if e == 1. else m)
    P.cara([(x * .9, y * .9, .68) for x, y in pts], 'agua')
    P.torno(0, 0, [(.7, .5), (.4, .9), (.32, 1.5), (1.5, 1.9), (1.55, 2.02), (1.35, 2.), (.25, 1.92), (.22, 2.7), (.8, 2.95), (.72, 3.05), (.14, 3.), (.12, 3.5), (0, 3.8)], 'z_yeso', 16)
    P.torno(0, 0, [(1.36, 1.99), (.25, 1.99)], 'agua', 14)
    return P


def fuentecita(s):
    """Fuente de barrio: arco de azulejo en su muro y pila para cántaros"""
    r = random.Random(s)
    P = pieza()
    m, n = r.sample(['z_turquesa', 'z_anil', 'z_verde', 'z_mostaza', 'z_vino'], 2)
    W = r.uniform(3.2, 4.2)
    vano(P, -W / 2, W / 2, 0, 3.9, .3, 0, W * .5, .9, 2., 'tierra_' + r.choice(['crema', 'rosa', 'ocre', 'encalada', 'arena']), m, .22, r.choice(['herradura', 'ojiva', 'medio']), n, .24)
    P.caja(-W / 2, W / 2, -.3, .3, 0, 3.9, 'z_yeso', sin='f')
    P.caja(-W / 2 - .15, W / 2 + .15, -.4, .55, 3.9, 4.1, n)
    remate(P, r, -W / 2, W / 2, .4, 4.1, 'z_yeso', r.choice(['almenas', 'picos', 'cuernos']))
    a = W * .42
    for u0, u1, o0, o1 in ((-a, a, 1.4, 1.6), (-a, -a + .2, .3, 1.4), (a - .2, a, .3, 1.4)):
        P.caja(u0, u1, o0, o1, 0, .8, 'z_piedra')
    P.cara([(-a, -.3, .62), (a, -.3, .62), (a, -1.4, .62), (-a, -1.4, .62)], 'agua')
    P.tubo([(0, -.1, 1.5), (0, -.45, 1.48), (0, -.5, 1.38)], [.05, .05, .05], 'z_cobre', 6)
    for u in (-a - .35, a + .4):
        vasija(P, u, .8, r.uniform(.5, .8), 'barro')
    return P


# ---------------------------------------------------------------- arcos sobre los pasajes
def arco_suelto(s, claro_, alto):
    """Portada de un pasaje: se pasa caminando por abajo"""
    r = random.Random(s)
    P, S = pieza(), estilo(r)
    muro = 'tierra_' + r.choice(['ocre', 'crema', 'rosa', 'arena', 'roja', 'encalada'])
    tipo = r.choice(['ojiva', 'herradura', 'medio'])
    a = claro_ / 2
    paso(P, -a - 1.3, a + 1.3, 0, alto, -.7, .7, 0, claro_, alto - claro_ * (.5 if tipo == 'medio' else .8 if tipo == 'ojiva' else .72) - 1., muro, tipo, None, S['marco'], .32)
    for x in (-1, 1):
        P.cara([(x * (a + 1.3), .7, 0), (x * (a + 1.3), -.7, 0), (x * (a + 1.3), -.7, alto), (x * (a + 1.3), .7, alto)], muro)
    P.caja(-a - 1.45, a + 1.45, -.85, .85, alto, alto + .25, S['marco'])
    for sg in (-1, 1):
        Q = pieza()
        remate(Q, r, -a - 1.4, a + 1.4, .8, alto + .25, muro, 'almenas' if s % 2 else 'picos')
        mete(P, Q, 0 if sg > 0 else math.pi)
    P.tubo([(0, 0, alto - 1.), (0, 0, alto - 1.5)], [.03, .03], 'z_hierro', 4)
    linterna(P, 0, 0, alto - 1.35, 2.)
    return P


def pasadizo(s, claro_, fondo_, alto=3.9):
    """Cuarto que cruza por encima de un pasaje, de casa a casa"""
    r = random.Random(s)
    P, S = pieza(), estilo(r)
    muro = 'tierra_' + r.choice(['ocre', 'crema', 'rosa', 'arena', 'encalada', 'canela', 'azafran'])
    a, f, z1 = claro_ / 2 + 1.1, fondo_ / 2, alto + 3.
    pts = perfil(0, claro_, alto - claro_ * .32, 'bajo', 6)
    for sg in (-1, 1):
        Q = pieza()
        frente_arco(Q, -a, a, 0, alto + .1, f, pts, muro)
        fachada(Q, r, -a, a, alto + .1, z1, f, muro, S, r.choice([['vent', 'vent'], ['mirador2'], ['vent', 'chica', 'vent'], ['logia2']]))
        Q.cara([(-a, -f, z1), (a, -f, z1), (a, -f, z1 + .6), (-a, -f, z1 + .6)], muro)
        remate(Q, r, -a, a, f, z1 + .6, muro, r.choice(['almenas', 'faja', 'picos']))
        mete(P, Q, 0 if sg > 0 else math.pi)
    borde = [(-claro_ / 2, 0)] + pts + [(claro_ / 2, 0)]
    for p, q in zip(borde, borde[1:]):
        P.cara([(p[0], -f, p[1]), (q[0], -f, q[1]), (q[0], f, q[1]), (p[0], f, p[1])], muro)
    if nivel() == 0:
        for k in range(max(2, round(fondo_ / 1.1))):
            o = -f + fondo_ * (k + .5) / max(2, round(fondo_ / 1.1))
            P.caja(-claro_ / 2 - .1, claro_ / 2 + .1, o - .1, o + .1, alto - claro_ * .13, alto - claro_ * .13 + .2, 'z_madera')
        linterna(P, 0, 0, alto - .35, 1.6)
    P.cara([(-a, -f, z1), (a, -f, z1), (a, f, z1), (-a, f, z1)], 'z_azotea')
    return P


# ---------------------------------------------------------------- puestos y bultos
@propio
def fruta(P, r, u, o, z, a, b, mat):
    """Guacal lleno"""
    P.tronco((u - a * .9, u + a * .9, o - b * .9, o + b * .9), z, (u - a, u + a, o - b, o + b), z + .2, 'z_madera2', sin='t')
    if nivel() == 0:
        for i in range(3):
            for j in range(3):
                mata(P, r, u + (i - 1) * a * .58, o + (j - 1) * b * .58, z + .2 + r.uniform(0, .07), .11, mat)
    else:
        P.cara([(u - a, -(o + b), z + .22), (u + a, -(o + b), z + .22), (u + a, -(o - b), z + .22), (u - a, -(o - b), z + .22)], mat)


@propio
def techito(P, r, w, forma, alto=2.5):
    """El toldo del puesto, con sus palos"""
    d = .95
    if forma == 'agua':
        for x in (-w / 2, w / 2):
            P.caja(x - .04, x + .04, d - .08, d, 0, alto - .35, 'z_madera2', sin='t'), P.caja(x - .04, x + .04, -d, -d + .08, 0, alto + .1, 'z_madera2', sin='t')
        toldo(P, r, -w / 2 - .15, w / 2 + .15, alto + .12, -d, 2 * d + .5, .55)
    elif forma == 'lona':
        for x in (-w / 2, w / 2):
            for o in (-d, d):
                P.caja(x - .04, x + .04, o - .04, o + .04, 0, alto + (.3 if (x > 0) == (o > 0) else 0), 'z_madera2', sin='t')
        m = r.choice(TELAS)
        E = [(-w / 2 - .2, d + .2, alto), (w / 2 + .2, d + .2, alto + .3), (w / 2 + .2, -d - .2, alto), (-w / 2 - .2, -d - .2, alto + .3)]
        for a, b in zip(E, E[1:] + E[:1]):
            P.cara([(a[0], -a[1], a[2]), (b[0], -b[1], b[2]), (0, 0, alto - .12)], m)
    elif forma == 'sombrilla':
        a, b = r.sample(['T1', 'T2', 'T3', 'T4', 'T5', 'T8'], 2)
        P.torno(0, -.3, [(.04, 0), (.04, alto + .35)], 'z_madera2', 5)
        n = 8 if nivel() == 0 else 1
        for k in range(n):
            P.torno(0, -.3, [(w * .62, alto - .15), (0, alto + .4)], a if k % 2 else b, 1 if n > 1 else 6, TAU * k / n, TAU * (k + 1) / n, liso=False)
    elif forma == 'tienda':
        a, b = r.choice([('T1', 'T2'), ('T5', 'T2'), ('T9', 'T4'), ('T7', 'T4')])
        for x in (-w / 2, w / 2):
            for o in (-d, d):
                P.caja(x - .04, x + .04, o - .04, o + .04, 0, alto - .2, 'z_madera2', sin='t')
        for s in (-1, 1):
            n = max(3, round(w / .5)) if nivel() == 0 else 1
            for k in range(n):
                x0, x1 = -w / 2 - .15 + (w + .3) * k / n, -w / 2 - .15 + (w + .3) * (k + 1) / n
                P.cara([(x0, 0, alto + .5), (x1, 0, alto + .5), (x1, s * (d + .3), alto - .25), (x0, s * (d + .3), alto - .25)], a if k % 2 else b)


def puesto(s, w, forma, que):
    r = random.Random(s)
    P = pieza()
    techito(P, r, w, forma, r.uniform(2.35, 2.6))
    if que in ('fruta', 'verdura', 'pan', 'especias', 'ollas', 'babuchas', 'cobre'):
        P.caja(-w / 2, w / 2, -.45, .6, 0, .78, r.choice(['z_madera', 'z_madera2', 'z_costal']))
        if nivel() < 2 and r.random() < .5:
            P.cara([(-w / 2 - .02, -.62, .8), (w / 2 + .02, -.62, .8), (w / 2 + .02, -.63, .12), (-w / 2 - .02, -.63, .12)], r.choice(TELAS))
    n = max(3, round(w / .7))
    U = [-w / 2 + w * (k + .5) / n for k in range(n)]
    if que in ('fruta', 'verdura'):
        for k, u in enumerate(U):
            cs = ['F1', 'F2', 'F3', 'F5', 'F1'] if que == 'fruta' else ['F4', 'verde', 'F2', 'F4', 'F1', 'F5']
            fruta(P, r, u, .3, .78, w / n * .46, .28, cs[(k + s) % len(cs)]), fruta(P, r, u, -.2, .95, w / n * .46, .24, cs[(k * 2 + s + 1) % len(cs)])
    elif que == 'especias':
        for k, u in enumerate(U):
            for j, o in enumerate((.35, -.12)):
                costal(P, u, o, w / n * .42, .22, f'z_e{(k + j * 3 + s) % 6 + 1}', .78 + .1 * j)
        for k in range(3):
            costal(P, -w / 2 + .4 + .75 * k, 1., .3, .5, f'z_e{(k + s * 2) % 6 + 1}')
    elif que == 'pan':
        for k, u in enumerate(U):
            P.torno(u, .1, [(w / n * .42, .8), (w / n * .47, .95)], 'z_paja', 8)
            for _ in range(5):
                mata(P, r, u + r.uniform(-.12, .12), .1 + r.uniform(-.2, .2), 1., .13, 'z_cuero2')
    elif que == 'ollas':
        for k, u in enumerate(U):
            vasija(P, u, .25, r.uniform(.35, .5), r.choice(['barro', 'z_turquesa', 'z_anil', 'z_mostaza', 'z_blanco']), .78)
            vasija(P, u + .1, -.2, r.uniform(.45, .65), r.choice(['barro', 'z_turquesa', 'z_verde', 'z_blanco']), .78)
        for k in range(3):
            vasija(P, -w / 2 + .3 + r.uniform(.6, .8) * k, .95, r.uniform(.6, 1.), 'barro')
    elif que == 'cobre':
        for k, u in enumerate(U):
            vasija(P, u, .2, r.uniform(.3, .5), 'z_cobre', .78)
            if nivel() == 0:
                P.torno(u, -.38, [(.0, 1.5), (.24, 1.5)], 'z_oro', 10)
                P.cara([(u + .27 * math.cos(TAU * i / 10), .42, 1.5 + .27 * math.sin(TAU * i / 10)) for i in range(10)], 'z_oro' if k % 2 else 'z_cobre')
        P.caja(-w / 2, w / 2, -.5, -.44, .78, 1.95, 'z_madera')
    elif que == 'babuchas':
        P.tronco((-w / 2, w / 2, -.45, .55), .78, (-w / 2, w / 2, -.45, -.2), 1.55, 'z_madera')
        if nivel() == 0:
            for j in range(3):
                for k in range(n * 2):
                    u, t = -w / 2 + w * (k + .5) / (2 * n), (j + .5) / 3
                    P.caja(u - .07, u + .07, .5 - .75 * t - .12, .5 - .75 * t + .14, .8 + .77 * t, .9 + .77 * t, r.choice(['F3', 'F1', 'z_turquesa', 'z_blanco', 'F2', 'F5']))
    elif que == 'telas':
        P.caja(-w / 2, w / 2, -.7, .3, 0, .6, 'z_madera')
        for k in range(n * 2):
            u = -w / 2 + w * (k + .5) / (2 * n)
            for j in range(r.randint(2, 4)):
                P.caja(u - w / n * .22, u + w / n * .22, -.6, .25, .6 + .13 * j, .72 + .13 * j, r.choice(TELAS))
        for k in range(n):
            P.cara([(U[k] - .3, .85, 2.3), (U[k] + .3, .85, 2.3), (U[k] + .3, .8, 1.), (U[k] - .3, .8, 1.)], r.choice(TELAS))
    elif que == 'tapetes':
        for k in range(5):
            P.caja(-w / 2 + .1, -.1, -.6, .7, .09 * k, .09 * (k + 1), r.choice(['T1', 'T3', 'T4', 'T5', 'T7', 'T6']))
        tapete(P, -w / 4, .05, .46, w * .42, 1.2, r, True)
        for k in range(4):
            u = .2 + .3 * k
            P.torno(u, .1 + .1 * (k % 2), [(.13, 0), (.13, 1.5 + .15 * (k % 3)), (0, 1.5 + .15 * (k % 3))], r.choice(['T1', 'T3', 'T4', 'T5', 'T6']), 7)
        tapete(P, -w / 4, -.85, 2.35, w * .4, 1.8, r), tapete(P, w / 4, -.85, 2.35, w * .4, 1.8, r)
    elif que == 'faroles':
        P.caja(-w / 2, w / 2, -.4, .2, 0, .7, 'z_madera')
        for k, u in enumerate(U):
            linterna(P, u, .1, 2.15 - .12 * (k % 3), 1.3), linterna(P, u + .15, -.35, 2.3 - .2 * (k % 2), 1.6)
            linterna(P, u, -.05, 1.27, 1.)
    elif que == 'cestas':
        for k in range(8):
            u, o = r.uniform(-w / 2 + .2, w / 2 - .2), r.uniform(-.6, .7)
            R = r.uniform(.2, .34)
            for j in range(r.randint(1, 3)):
                P.torno(u, o, [(R * .7, .3 * j), (R, .3 * j + .32), (R * .85, .3 * j + .32)], 'z_paja', 8)
        for u in U:
            P.torno(u, -.75, [(.3, 1.6), (.28, 1.72), (.0, 1.9)], 'z_paja', 9)
        P.caja(-w / 2, w / 2, -.8, -.74, 1.4, 1.46, 'z_madera2')
    return P


def bulto(s, que):
    """Lo que se queda arrimado a la pared"""
    r = random.Random(s)
    P = pieza()
    if que == 'costales':
        for k in range(r.randint(3, 5)):
            costal(P, -.8 + .5 * k + r.uniform(-.05, .05), r.uniform(-.1, .25), r.uniform(.2, .28), r.uniform(.4, .6), f'z_e{r.randint(1, 6)}')
    elif que == 'cantaros':
        for k in range(r.randint(4, 6)):
            vasija(P, -1. + .42 * k, r.uniform(-.2, .3), r.uniform(.5, 1.25), r.choice(['barro', 'barro', 'z_adobe', 'z_turquesa', 'z_anil']))
    elif que == 'tinaja':
        vasija(P, 0, 0, r.uniform(1.4, 1.7), 'barro', 0, 12), vasija(P, .75, .2, .6, 'z_turquesa')
        vasija(P, -.7, .1, .8, 'z_adobe')
    elif que == 'rollos':
        for k in range(6):
            h = r.uniform(1.3, 1.9)
            P.torno(-.8 + .3 * k, r.uniform(-.1, .1), [(.13, 0), (.13, h), (.0, h)], r.choice(['T1', 'T3', 'T4', 'T5', 'T6', 'T7']), 7)
        for k in range(4):
            P.caja(-.9, .9, .3, .95, .08 * k, .08 * (k + 1), r.choice(['T1', 'T3', 'T4', 'T5']))
    elif que == 'cestas':
        for k in range(6):
            u, o, R = r.uniform(-.8, .8), r.uniform(-.2, .4), r.uniform(.22, .36)
            for j in range(r.randint(1, 3)):
                P.torno(u, o, [(R * .7, .28 * j), (R, .28 * j + .3), (R * .85, .28 * j + .3)], 'z_paja', 8)
    elif que == 'te':
        P.caja(-1.1, 1.1, -.25, .2, .38, .46, 'z_madera2')
        for u in (-.95, .95):
            P.caja(u - .05, u + .05, -.2, .15, 0, .38, 'z_madera2')
        tapete(P, 0, -.02, .47, .5, 1., r, True)
        P.torno(.2, .8, [(.05, 0), (.05, .5), (.36, .52), (.36, .56), (0, .56)], 'z_oro', 10)
        vasija(P, .12, .8, .28, 'z_cobre', .56), vasija(P, .4, .75, .12, 'z_verde', .56)
        P.torno(-.5, .9, [(.2, 0), (.23, .3), (.0, .34)], r.choice(TELAS), 8)
    elif que == 'carreta':
        P.caja(-.9, .9, -.45, .45, .55, .65, 'z_madera2')
        for o in (-.5, .5):
            P.tubo([(-.3 + .42 * math.cos(TAU * k / 12), -o, .42 + .42 * math.sin(TAU * k / 12)) for k in range(13)], [.05] * 13, 'z_madera', 4)
            P.caja(-1.9, -.9, o * .8 - .03, o * .8 + .03, .6, .66, 'z_madera2')
            P.caja(-.9, .9, o * .9 - .03, o * .9 + .03, .65, .95, 'z_madera2')
        P.caja(.7, .76, -.3, .3, 0, .55, 'z_madera2')
        for k in range(4):
            fruta(P, r, -.62 + .42 * k, 0, .65, .2, .36, r.choice(['F1', 'F2', 'F3', 'F4']))
    elif que == 'cajas':
        for k in range(5):
            u, o, a = r.uniform(-.7, .7), r.uniform(-.2, .3), r.uniform(.22, .34)
            P.caja(u - a, u + a, o - a, o + a, 0 if k < 3 else .55, .55 if k < 3 else 1., r.choice(['z_madera2', 'z_madera', 'z_paja']))
        costal(P, 1., .1, .26, .5, 'z_e4')
    elif que == 'caballete':
        # Tapetes sobre un burro de palo
        for u in (-.9, .9):
            for o in (-.45, .45):
                P.tubo([(u, -o, 0), (u, 0, 1.6)], [.04, .04], 'z_madera2', 4)
        P.tubo([(-1.05, 0, 1.6), (1.05, 0, 1.6)], [.05, .05], 'z_madera2', 5)
        for k in range(2):
            u = -.45 + .9 * k
            m = r.sample(['T1', 'T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'T8'], 3)
            for sg in (-1, 1):
                for e, c in ((0, m[0]), (.1, m[1]), (.2, m[2])):
                    q = lambda z: sg * (.06 + (1.6 - z) * .27 + e * .1)
                    P.cara([(u - .4 + e, q(1.66 - e), 1.66 - e), (u + .4 - e, q(1.66 - e), 1.66 - e), (u + .4 - e, q(.35 + e), .35 + e), (u - .4 + e, q(.35 + e), .35 + e)], c)
    elif que == 'macetas':
        for k in range(4):
            u, h = -.9 + .6 * k, r.uniform(.4, .65)
            vasija(P, u, 0, h, r.choice(['barro', 'z_turquesa', 'z_anil', 'barro']))
            for _ in range(3):
                mata(P, r, u + r.uniform(-.12, .12), r.uniform(-.1, .1), h + r.uniform(.15, .4), r.uniform(.2, .3), r.choice(['verde', 'verde_o', 'flor_r', 'flor_m', 'flor_a']))
    elif que == 'yunque':
        P.torno(0, .3, [(.28, 0), (.25, .5), (0, .5)], 'tronco', 8)
        P.tronco((-.14, .14, .2, .4), .5, (-.3, .34, .2, .4), .78, 'z_hierro')
        P.torno(-1., 0, [(.6, 0), (.55, .8), (.35, 1.1), (.2, 2.4)], 'z_adobe', 8)
        P.cara([(-1.22, -.62, .25), (-.78, -.62, .25), (-.82, -.6, .65), (-1.18, -.6, .65)], 'z_luz')
        for k in range(4):
            P.caja(.8 + .12 * k, .84 + .12 * k, -.2, -.16, 0, r.uniform(1.2, 1.8), 'z_hierro')
        vasija(P, .9, .4, .5, 'z_cobre')
    return P


# ---------------------------------------------------------------- catálogo
C = kit.Catalogo('zoco')


def propia(nombre, arma, grupo='casa'):
    kit.NIVEL = 0
    random.seed(1)
    C.modelo(nombre, arma, choque=[list(map(float, c)) for c in arma().cajas], cimiento='z_piedra', grupo=grupo)


ds.activa('t')
TIENDAS = [
    (1, 8., 10., 'ocre', 2, [['tienda', 'puerta', 'tienda'], ['vent', 'mirador', 'vent']], ['cuarto', 'tapanco'], 'almenas'),
    (2, 6.4, 9., 'rosa', 3, [['tienda', 'puerta'], ['mirador2'], ['vent', 'vent']], ['ropa'], 'picos'),
    (3, 10.6, 11., 'crema', 2, [['tienda', 'tienda', 'puerta'], ['vent', 'balcon', 'vent', 'vent']], ['viento', 'cuarto'], 'almenas'),
    (4, 7., 10., 'azafran', 2, [['puerta', 'tienda2'], ['balcon2', 'vent']], ['tapanco', 'ropa'], 'faja'),
    (5, 9., 9., 'roja', 3, [['tienda', 'puerta', 'tienda'], ['vent', 'vent', 'vent'], ['mirador', 'vent', 'mirador']], ['cuarto', 'ropa'], 'dientes'),
    (6, 12., 12., 'arena', 2, [['tienda', 'tienda', 'puerta', 'tienda'], ['mirador', 'vent', 'vent', 'mirador']], ['cupula'], 'almenas'),
    (7, 5.6, 9., 'cielo', 3, [['tienda2', 'puerta'], ['balcon2'], ['vent', 'vent']], ['tapanco'], 'cuernos'),
    (8, 7.6, 11., 'canela', 3, [['tienda', 'puerta'], ['mirador', 'vent'], ['vent', 'mirador']], ['viento'], 'faja'),
    (9, 9.6, 10., 'durazno', 2, [['tienda', 'puerta', 'tienda'], ['vent', 'balcon2', 'vent']], ['tapanco', 'macetas', 'cuarto'], 'picos'),
    (10, 6.8, 8.5, 'salvia', 2, [['puerta', 'tienda'], ['vent', 'mirador']], ['ropa', 'macetas'], 'almenas'),
    (11, 8.6, 10., 'sillar', 3, [['tienda', 'tienda'], ['balcon', 'vent', 'balcon'], ['vent', 'vent', 'vent']], ['cuarto'], 'dientes'),
    (12, 6., 10., 'cafe', 2, [['tienda2', 'puerta'], ['vent', 'vent']], ['viento'], 'almenas'),
    (13, 11., 9., 'palo', 2, [['puerta', 'tienda', 'tienda', 'chica'], ['mirador', 'vent', 'balcon', 'vent']], ['tapanco', 'ropa', 'cuarto'], 'faja'),
    (14, 7.4, 9.5, 'hueso', 4, [['tienda', 'puerta'], ['vent', 'vent'], ['mirador2'], ['vent', 'vent']], ['tapanco'], 'almenas'),
]
for s, w, d, m, p, plan, techo, rem in TIENDAS:
    propia(f'tienda{s}', lambda s=s, w=w, d=d, m=m, p=p, plan=plan, techo=techo, rem=rem: casa_tienda(200 + s, w, d, m, p, plan, techo, rem))
for s, w, d, m, h, techo, rem, zoc in ((1, 7., 10., 'ocre', 7.4, ['cuarto', 'ropa'], 'cuernos', None), (2, 9.4, 9., 'roja', 6.6, ['tapanco'], 'almenas', 'z_turquesa'), (3, 6., 9., 'arena', 9.8, ['viento'], 'picos', None),
                                       (4, 11.4, 11., 'cafe', 7.2, ['cupula'], 'faja', 'z_anil'), (5, 8., 10., 'azafran', 6.8, ['tapanco', 'cuarto'], 'cuernos', 'z_yeso'), (6, 5.4, 8., 'canela', 7., ['ropa'], 'almenas', None)):
    propia(f'ciega{s}', lambda s=s, w=w, d=d, m=m, h=h, techo=techo, rem=rem, zoc=zoc: casa_ciega(300 + s, w, d, m, h, techo, rem, zoc))
for s, w, d, m, p, b in ((1, 6.6, 8., 'cafe', 5, 'z_cal'), (2, 7.8, 8.5, 'canela', 4, 'z_cal'), (3, 5.6, 7.5, 'roja', 5, 'z_yeso'), (4, 8.6, 9., 'ladrillo', 5, 'z_cal'), (5, 6.2, 8., 'crema', 4, 'z_mostaza')):
    propia(f'torre{s}', lambda s=s, w=w, d=d, m=m, p=p, b=b: casa_torre(400 + s, w, d, m, p, b))
for s, w, d, m, techo, rem, bajo in ((1, 9.6, 11., 'crema', ['tapanco', 'ropa'], 'almenas', None), (2, 7.2, 10., 'rosa', ['cuarto'], 'faja', None), (3, 12., 11., 'ocre', ['viento', 'tapanco'], 'picos', None),
                                     (4, 8.4, 10., 'hueso', ['macetas', 'cuarto'], 'dientes', ['vent', 'puerta', 'vent']), (5, 6.6, 9.5, 'durazno', ['ropa'], 'cuernos', ['puerta', 'chica'])):
    propia(f'logia{s}', lambda s=s, w=w, d=d, m=m, techo=techo, rem=rem, bajo=bajo: casa_logia(500 + s, w, d, m, techo, rem, list(bajo) if bajo else None))
for s, w, d, m, n, c in ((1, 9., 9., 'encalada', 2, 'z_cal'), (2, 11.4, 8., 'arena', 3, 'z_cal'), (3, 6.4, 9.6, 'ocre', 1, 'z_turquesa'), (4, 13., 9., 'crema', 4, 'z_cal'), (5, 8., 8., 'rosa', 2, 'z_verde')):
    propia(f'cupulas{s}', lambda s=s, w=w, d=d, m=m, n=n, c=c: casa_cupulas(600 + s, w, d, m, n, c))
for s, w, d, m, fl, ar in ((1, 11., 12., 'ocre', 'flor_m', 'palma'), (2, 9.4, 11., 'encalada', 'flor_m', 'higuera'), (3, 12.4, 12., 'rosa', 'flor_a', 'palma'), (4, 10., 11., 'crema', 'flor_r', 'palma'), (5, 13., 12., 'arena', 'flor_m', 'higuera')):
    propia(f'patio{s}', lambda s=s, w=w, d=d, m=m, fl=fl, ar=ar: casa_patio(700 + s, w, d, m, fl, ar))
for s, w, d, m, p in ((1, 9., 12., 'arena', 3), (2, 7.4, 11., 'ocre', 3), (3, 10.4, 12., 'hueso', 3), (4, 8., 11., 'canela', 2), (5, 11., 12., 'palo', 3)):
    propia(f'terraza{s}', lambda s=s, w=w, d=d, m=m, p=p: casa_escalonada(800 + s, w, d, m, p))
for s, w, d, m, p in ((1, 9., 9., 'crema', 2), (2, 10., 10., 'rosa', 3), (3, 8.4, 9., 'azafran', 2), (4, 9.4, 9., 'ocre', 3)):
    propia(f'esquina{s}', lambda s=s, w=w, d=d, m=m, p=p: casa_esquina(900 + s, w, d, m, p))
for s, w, d, p, c in ((1, 7., 9., 2, 'anil'), (2, 9., 9.5, 2, 'anil'), (3, 6., 9., 3, 'turquesa'), (4, 10.4, 10., 2, 'anil'), (5, 8., 9., 3, 'verde'), (6, 7.6, 8.5, 1, 'anil')):
    propia(f'blanca{s}', lambda s=s, w=w, d=d, p=p, c=c: casa_blanca(1000 + s, w, d, p, c))
for s, w, d, m, t in ((1, 7., 8., 'cafe', 'T1'), (2, 9., 9., 'arena', 'T4'), (3, 6.4, 8.5, 'roja', 'T9'), (4, 10., 9., 'ocre', 'T6')):
    propia(f'taller{s}', lambda s=s, w=w, d=d, m=m, t=t: casa_taller(1100 + s, w, d, m, t))
for s, w, d, m, p, plan, techo, rem in (
        (21, 4.8, 9., 'crema', 2, [['puerta'], ['mirador']], ['ropa'], 'almenas'), (22, 4.4, 8., 'rosa', 3, [['tienda'], ['vent'], ['balcon']], [], 'faja'),
        (23, 5.2, 9., 'ocre', 2, [['tienda2', 'puerta'], ['vent', 'vent']], ['tapanco'], 'dientes'), (24, 4.6, 9., 'encalada', 2, [['puerta'], ['balcon']], ['macetas'], 'cuernos'),
        (25, 5., 8.5, 'arena', 3, [['puerta'], ['logia2'], ['vent', 'vent']], ['cuarto'], 'picos'), (26, 4.2, 8., 'durazno', 2, [['puerta'], ['vent']], ['ropa'], 'almenas'),
        (27, 5., 9., 'azafran', 2, [['tienda'], ['mirador2']], ['tapanco'], 'faja'), (28, 4.6, 8., 'hueso', 4, [['puerta'], ['vent'], ['mirador'], ['vent']], [], 'cuernos')):
    propia(f'tienda{s}', lambda s=s, w=w, d=d, m=m, p=p, plan=plan, techo=techo, rem=rem: casa_tienda(200 + s, w, d, m, p, plan, techo, rem))
# Las de la prueba de estilos: tierra, blancas y las pocas de piedra y de colores que se cuelan
for w, s in ((7, 31), (8, 32), (9.5, 33), (10.5, 34), (6.6, 35), (11.5, 36), (7.4, 37), (8.6, 38)):
    C.casa('t', w, s)
for w, s in ((8.4, 42), (9.2, 43), (7.6, 44), (7, 45)):
    C.casa('b', w, s, grupo='blanca')
for w, s in ((8.8, 55),):
    C.casa('p', w, s, grupo='rara')
C.casa('a', 5.4, 61, grupo='rara'), C.casa('a', 5.6, 63, grupo='rara')
ds.activa('t')
for s, W, D in ((1, 22, 18), (2, 24, 20), (3, 19, 17), (4, 26, 18), (5, 21, 21), (6, 17, 15), (7, 23, 16), (8, 20, 19), (9, 16, 16), (10, 25, 21)):
    propia(f'manzana{s}', lambda s=s, W=W, D=D: manzana(1300 + s, W, D), 'unico')
for s, W, D, n in ((11, 13, 11, 2), (12, 11, 12, 2), (13, 14, 10, 3), (14, 10, 10, 2), (15, 12, 13, 3), (16, 9.5, 11, 2), (17, 15, 12, 3), (18, 11, 10, 2)):
    propia(f'manzana{s}', lambda s=s, W=W, D=D, n=n: manzana(1300 + s, W, D, n), 'unico')
for s, W, D in ((1, 11, 9), (2, 9, 8), (3, 12, 10), (4, 8, 9), (5, 10, 7.5), (6, 7, 7)):
    propia(f'corral{s}', lambda s=s, W=W, D=D: corral(1400 + s, W, D), 'unico')

U = dict(grupo='unico', cimiento=None)
C.modelo('mercado', mercado, choque='malla', **U)
C.modelo('torre_alba', torre_alba, choque=[[-4.8, 4.8, -4.8, 4.8, -1, 34]], grupo='unico', cimiento='z_piedra')
for n, s, W, D, q in (('tinas1', 1, 17., 12., True), ('tinas2', 2, 12.5, 9.6, False), ('tinas3', 3, 10., 12., True)):
    C.modelo(n, lambda s=s, W=W, D=D, q=q: tinas(1500 + s, W, D, q), choque=[[-W / 2, W / 2, -D / 2, D / 2, -.5, 1.1], [-1.2, 1.2, D / 2, D / 2 + 1., -.5, .45]], **U)
for k, W in enumerate((8., 6.4, 9.6, 5.)):
    C.modelo(f'tendal{k + 1}', lambda k=k, W=W: tendal(1550 + k, W, 1 + k % 2), choque=[[-W / 2, W / 2, -1., 1., 0, 2.4]], **U)
C.modelo('caravasar', caravasar, choque='malla', **U)
C.modelo('puerta_herreros', puerta_herreros, choque='malla', **U)
C.modelo('neveria', neveria, choque='malla', **U)
C.modelo('banos', banos, choque=[[-13, 13, -10, 10, -.5, 5.6], [-3.9, 3.9, 10, 11., -.5, 7.8]], **U)
C.modelo('palomar', palomar, choque=[[-3.6, 3.6, -3.6, 3.6, -.5, 12]], **U)
C.modelo('noria', noria, choque='malla', **U)
C.modelo('noria_rueda', noria_rueda, choque=None, **U)
C.modelo('aljibe', aljibe, choque=[[-3.7, 3.7, -3.7, 3.7, -.5, .8]], **U)
for k in range(5):
    C.modelo(f'fuentecita{k + 1}', lambda k=k: fuentecita(1600 + k), choque=[[-2., 2., -.4, .4, -.5, 4], [-1.6, 1.6, .4, 1.6, -.5, .8]], **U)
for k, (a, h) in enumerate(((5., 6.6), (5.4, 7.2), (5.6, 6.8), (6., 7.6))):
    C.modelo(f'arco{k + 1}', lambda k=k, a=a, h=h: arco_suelto(1700 + k, a, h), choque='malla', **U)
for k, (a, f) in enumerate(((5.4, 4.), (5.6, 5.4), (5.8, 3.4), (6., 6.), (6.6, 4.6), (7., 5.))):
    C.modelo(f'pasadizo{k + 1}', lambda k=k, a=a, f=f: pasadizo(1750 + k, a, f, 4.4 + .15 * k), choque='malla', **U)
for k, (w, f, q) in enumerate(((2.8, 'agua', 'fruta'), (3.2, 'lona', 'verdura'), (2.4, 'tienda', 'fruta'), (2.6, 'agua', 'especias'), (3., 'lona', 'especias'), (2.4, 'sombrilla', 'pan'), (2.8, 'tienda', 'telas'), (3.2, 'agua', 'telas'),
                               (3., 'lona', 'tapetes'), (3.4, 'tienda', 'tapetes'), (2.6, 'lona', 'faroles'), (3., 'agua', 'faroles'), (2.8, 'agua', 'ollas'), (3.2, 'sombrilla', 'ollas'), (2.6, 'lona', 'babuchas'), (2.4, 'agua', 'babuchas'),
                               (2.8, 'lona', 'cobre'), (2.4, 'tienda', 'cestas'), (3., 'sombrilla', 'cestas'), (3., 'agua', 'verdura'), (2.6, 'tienda', 'especias'), (3.4, 'lona', 'telas'))):
    C.modelo(f'puesto{k + 1}', lambda k=k, w=w, f=f, q=q: puesto(1800 + k, w, f, q), choque=[[-w / 2, w / 2, -.6, .7, 0, 1.1]], **U)
for k, q in enumerate(('costales', 'cantaros', 'tinaja', 'rollos', 'cestas', 'te', 'carreta', 'cajas', 'caballete', 'macetas', 'yunque', 'costales', 'cantaros', 'cestas', 'te', 'macetas', 'cajas', 'cantaros', 'caballete', 'macetas', 'costales', 'tinaja')):
    C.modelo(f'bulto{k + 1}_{q}', lambda k=k, q=q: bulto(1900 + k, q), choque=[[-1., 1., -.3, .5, 0, .9]], **U)
C.guarda()
