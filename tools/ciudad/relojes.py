"""Casas de Los Relojes: el barrio viejo de madera, chueco y lleno de relojes.

Casi todas salen de vieja(), que junta planta baja, pisos que se asoman, techo y añadidos según la receta de cada
casa; la receta va escrita a mano en CASAS. Lo que se ve por todos lados (torre, iglesia, arco...) tiene su función.
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kit
from kit import ds, ec

TAU = math.tau
C = kit.Catalogo('relojes')


def _area(P, f):
    a = [P.v[i] for i in f]
    x = y = z = 0.
    for p, q in zip(a, a[1:] + a[:1]):
        x += (p[1] - q[1]) * (p[2] + q[2])
        y += (p[2] - q[2]) * (p[0] + q[0])
        z += (p[0] - q[0]) * (p[1] + q[1])
    return math.sqrt(x * x + y * y + z * z) / 2


def limita(P, tope):
    """Si la pieza se pasa de triángulos le quita las caras más chicas, que son cantos de molduras y hojas"""
    if sum(len(f) - 2 for f in P.f) <= tope:
        return P
    orden, van, deja = sorted(range(len(P.f)), key=lambda k: -_area(P, P.f[k])), 0, set()
    for k in orden:
        van += len(P.f[k]) - 2
        if van > tope:
            break
        deja.add(k)
    uv, n = [], 0
    for k, f in enumerate(P.f):
        if k in deja:
            uv += P.uv[n:n + len(f)]
        n += len(f)
    P.uv = uv
    P.f, P.m, P.liso = ([x for k, x in enumerate(l) if k in deja] for l in (P.f, P.m, P.liso))
    return P


def modelo(nombre, arma, grupo='casa', _pon=C.modelo, **op):
    topes = (11900, 5000, 890) if grupo == 'unico' else (3980, 1400, 238)
    return _pon(nombre, lambda: limita(arma(), topes[kit.NIVEL]), grupo=grupo, **op)


C.modelo = modelo
M = kit.material
MURO = kit.MURO

# ---------------------------------------------------------------- materiales propios
M('R_paja', 'b5924e', 'rayado', .95, metros=(.9, 1.6))
M('R_tejuela', '7a6a58', 'teja', .9, metros=(2.4, 2.4))
M('R_tejuela2', '56606a', 'teja', .8, metros=(2.6, 2.6))
M('R_teja_roja', 'b4532f', 'teja', .85, metros=(3.2, 3.2))
for n, c in (('v', '677d69'), ('r', '94574a'), ('z', '6f8592'), ('n', '9a7650'), ('g', '8f8a7e'), ('a', 'c99a45')):
    M('R_tabla_' + n, c, 'rayado', .85, clase=MURO, metros=(1.7, 3.4))
for n, c in (('crema', 'e3d8bd'), ('ocre', 'cfa565'), ('rosa', 'cf9d8d'), ('barro', 'b4735a'), ('salvia', 'a3ae95'), ('cielo', '9fb1b8'), ('vino', '8d5853'), ('blanco', 'e6dfcf'), ('limon', 'dac68e'), ('durazno', 'dcb798')):
    M('R_cal_' + n, c, 'cal', .9, clase=MURO)
M('R_ladrillo', '9b6350', 'ladrillo', .9, clase=MURO)
M('R_ladrillo2', 'b0906f', 'ladrillo', .9, clase=MURO)
M('R_piedra', 'b3a992', 'piedra', .9, clase=MURO)
M('R_piedra_m', 'bb9c78', 'piedra', .9, clase=MURO, metros=(2.2, 2.2))
M('R_piedra_g', 'a19d94', 'sillar', .9, clase=MURO, metros=(2.4, 2.))
M('R_piedra_o', '7d7263', 'piedra', .9, clase=MURO, metros=(3.6, 3.6))
M('R_piedra2', '948d80', 'piedra', .9, clase=MURO)
M('R_sillar', 'c9bd9f', 'sillar', .9, clase=MURO, metros=(3.2, 2.6))
for n, c in (('v', '2f5a45'), ('r', '8a2f27'), ('z', '2f5578'), ('a', 'c8912f'), ('n', '3a2b20'), ('t', '2c7a78'), ('b', 'e8e0cc')):
    M('R_pinta_' + n, c, 'liso', .55)
M('R_puerta_v', '2c5140', 'madera', .6)
M('R_puerta_r', '7a2b22', 'madera', .6)
M('R_puerta_z', '2a4a68', 'madera', .6)
M('R_puerta_n', '5b3d27', 'madera', .7)
M('R_bronce', 'b98a3a', 'liso', .35, .5)
M('R_caratula', 'f3ecd6', 'liso', .5)
M('R_farol', 'f2b765', 'liso', .3, clase=kit.LUZ)
M('R_losa', 'b7ae9c', 'losa', .85)
M('R_huevo', 'efe9dc', 'liso', .7)
for n, c, g in (('hoja_v', '54702f', '9ab356'), ('hoja_c', '6d8434', 'b4bf63'), ('hoja_o', '40602f', '7a9a4a'), ('hoja_oro', 'a8682a', 'd8a552'), ('hoja_rosa', 'b9788c', 'ecc6cf')):
    ec.hojas(n, c, g)
PUERTAS = ['R_puerta_v', 'R_puerta_r', 'R_puerta_z', 'R_puerta_n']
# Cantería de los bajos: la que toca cuando la receta no pide otra
BASES = ['R_piedra', 'R_piedra_m', 'R_piedra_g', 'R_cal_crema', 'R_piedra_o', 'R_ladrillo', 'R_sillar', 'R_cal_barro', 'R_piedra_m', 'R_ladrillo2', 'R_cal_blanco']
MAD = {'n': 'madera_e', 'c': 'madera', 'g': 'madera_a', 'v': 'madera_b', 'r': 'madera_c', 'm': 'madera_d'}
CIMIENTO = 'L_piedra'


# ---------------------------------------------------------------- ayudas
_bola = ec.bola


def bola(P, r, x, o, z, R, mat, n=10):
    """La bola de hojas de siempre, con la textura envuelta alrededor en vez de proyectada (se veía rayada)"""
    k, q = len(P.f), len(P.uv)
    _bola(P, r, x, o, z, R, mat, n)
    uv = []
    for f in P.f[k:]:
        a = [math.atan2(P.v[i][1] + o, P.v[i][0] - x) for i in f]
        a = [t + TAU if max(a) - t > math.pi else t for t in a]
        uv += [(t * R, math.atan2(P.v[i][2] - z, math.hypot(P.v[i][0] - x, P.v[i][1] + o)) * R) for t, i in zip(a, f)]
    P.uv[q:] = uv


ec.bola = bola


def gira(P, Q, ang, u=0., o=0., z=0.):
    """Pega la pieza Q girada (grados): su origen queda en (u, o, z). Con 90 su frente mira a la derecha"""
    n, c, s = len(P.v), math.cos(math.radians(ang)), math.sin(math.radians(ang))
    P.v += [(x * c - y * s + u, x * s + y * c - o, q + z) for x, y, q in Q.v]
    P.f += [tuple(i + n for i in f) for f in Q.f]
    P.m += Q.m
    P.uv += Q.uv
    P.liso += Q.liso


def palo(P, a, b, o, an, sale, mat):
    """Madero de fachada. De lejos sólo se pinta el frente, un poco más ancho para que no se pierda"""
    largo = math.hypot(b[0] - a[0], b[1] - a[1])
    if kit.NIVEL == 2:
        if largo < 2.2:
            return
        an = max(an, .74 / largo)
    dx, dz = -(b[1] - a[1]) / largo * an / 2, (b[0] - a[0]) / largo * an / 2
    e = [(a[0] - dx, a[1] - dz), (b[0] - dx, b[1] - dz), (b[0] + dx, b[1] + dz), (a[0] + dx, a[1] + dz)]
    P.cara([(u, -(o + sale), z) for u, z in e], mat, uv=[(0, 0), (0, largo), (an, largo), (an, 0)])
    if kit.NIVEL == 0:
        # Sólo los dos cantos largos: las puntas nunca se ven
        for (u0, z0), (u1, z1) in ((e[0], e[1]), (e[2], e[3])):
            P.cara([(u0, -o, z0), (u1, -o, z1), (u1, -(o + sale), z1), (u0, -(o + sale), z0)], mat)


def hiedra(P, r, w, h, o=.1, lado=None, libre=None):
    """Enredadera pegada al muro: matas aplastadas que trepan desde una orilla"""
    x0 = (lado or r.choice([-1, 1])) * w * .44
    for _ in range(46):
        z = h * r.random() ** 1.2
        x = x0 - math.copysign(abs(r.gauss(0, .13 + z / h * .13) * w), x0)
        R, g = r.uniform(.25, .52), r.uniform(.1, .26)
        if libre and libre[0] - R < x < libre[1] + R and z < libre[2] + R:
            continue
        c = (x, -(o + g), z)
        n = 7
        a = [(x + R * r.uniform(.7, 1.2) * math.cos(TAU * k / n), -(o + .02), z + R * r.uniform(.7, 1.2) * math.sin(TAU * k / n)) for k in range(n)]
        m = r.choice(['verde', 'hoja_o', 'verde_o'])
        for k in range(n):
            P.cara([a[k], a[(k + 1) % n], c], m)


def jardinera(P, r, uc, w, z, o, flor):
    P.caja(uc - w / 2, uc + w / 2, o, o + .24, z - .3, z - .08, 'barro')
    n = max(3, round(w / .27))
    for k in range(n):
        ec.bola(P, r, uc - w / 2 + w * (k + .5) / n, o + .14, z + r.uniform(0, .07), .17, r.choice([flor, flor, 'verde']), 6)


def vplana(P, r, uc, w, z0, z1, o, marco, cruz=(2, 2), luz=.13, postigo=None, repisa=True):
    """Ventana barata para los costados: vidrio al paño con su marco"""
    h = w / 2
    P.cara([(uc - h, -(o + .03), z0), (uc + h, -(o + .03), z0), (uc + h, -(o + .03), z1), (uc - h, -(o + .03), z1)], ec.vidrio(r, luz))
    for u in (uc - h, uc + h):
        palo(P, (u, z0 - .06), (u, z1 + .06), o, .13, .08, marco)
    for z in (z0, z1):
        palo(P, (uc - h, z), (uc + h, z), o, .13, .1, marco)
    for k in range(1, cruz[0]):
        palo(P, (uc - h + w * k / cruz[0], z0), (uc - h + w * k / cruz[0], z1), o + .03, .05, .03, marco)
    for k in range(1, cruz[1]):
        z = z0 + (z1 - z0) * k / cruz[1]
        palo(P, (uc - h, z), (uc + h, z), o + .03, .05, .03, marco)
    if postigo:
        for s in (-1, 1):
            u = uc + s * (h + w * .27)
            P.caja(u - w * .23, u + w * .23, o, o + .07, z0 - .03, z1 + .03, postigo)


def relleno(P, r, pat, u0, u1, z0, z1, o, mad):
    """Lo que va debajo de una ventana o en un paño ciego"""
    m, q = (u0 + u1) / 2, (z0 + z1) / 2
    g = .13
    if pat == 'x':
        palo(P, (u0, z0), (u1, z1), o, g, .06, mad), palo(P, (u0, z1), (u1, z0), o, g, .055, mad)
    elif pat == 'rombo':
        for a, b in (((u0, q), (m, z1)), ((m, z1), (u1, q)), ((u1, q), (m, z0)), ((m, z0), (u0, q))):
            palo(P, a, b, o, g, .06, mad)
    elif pat == 'espina':
        d = (u1 - u0) / 3
        for k in range(3):
            palo(P, (u0 + d * k + .04, z0), (u0 + d * (k + 1) - .04, z1), o, .11, .055, mad)
    elif pat == 'reja':
        for k in (1, 2, 3):
            u = u0 + (u1 - u0) * k / 4
            palo(P, (u, z0), (u, z1), o, .12, .055, mad)
    elif pat == 'arco':
        # Dos tornapuntas curvas que se juntan arriba
        for s in (-1, 1):
            p = [(m + s * (u1 - u0) / 2 * math.cos(t), z0 + (z1 - z0) * math.sin(t)) for t in (0, .5, 1., 1.45)]
            for a, b in zip(p, p[1:]):
                palo(P, a, b, o, g, .06, mad)
    elif pat == 'v':
        palo(P, (m, z0), (m, z1), o, g, .055, mad)


def mirador(P, r, uc, w, z0, z1, o, muro, mad, techo, sale=.75, luz=.35):
    """Ventana salediza de tres caras sobre una ménsula"""
    h, c = w / 2, w * .24
    pl = [(uc - h, o), (uc - h + c, o + sale), (uc + h - c, o + sale), (uc + h, o)]
    P.cara([(u, -q, z0) for u, q in pl], mad)
    for (a, oa), (b, ob) in zip(pl, pl[1:]):
        P.cara([(a, -oa, z0), (b, -ob, z0), (uc + (b - uc) * .25, -o, z0 - .8), (uc + (a - uc) * .25, -o, z0 - .8)], mad)
        P.cara([(a, -oa, z0), (b, -ob, z0), (b, -ob, z0 + .75), (a, -oa, z0 + .75)], muro)
        P.cara([(a, -oa, z0 + .75), (b, -ob, z0 + .75), (b, -ob, z1), (a, -oa, z1)], ec.vidrio(r, luz))
        P.cara([(a, -oa, z1), (b, -ob, z1), (uc, -o, z1 + .95)], techo)
        n = 3 if (a, oa) == pl[1] else 1
        for k in range(n + 1):
            t = k / n
            x, y = a + (b - a) * t, oa + (ob - oa) * t
            P.caja(x - .05, x + .05, y - .04, y + .05, z0 if k in (0, n) else z0 + .75, z1, mad)
        for z in (z0 + .02, z0 + .75, (z0 + z1) / 2 + .4, z1 - .04):
            P.cara([(a, -oa - .05, z - .06), (b, -ob - .05, z - .06), (b, -ob - .05, z + .06), (a, -oa - .05, z + .06)], mad)


def caratula(P, uc, zc, R, o, aro='R_bronce', horas=True, manos=()):
    """Reloj plano en una fachada. En este barrio no hay dos que marquen lo mismo: sin `manos` cada uno trae su hora"""
    if manos == ():
        manos = ((uc * 7.3 + zc * 3.1 + R * 11) % TAU, (uc * 3.7 + zc * 5.9 + o * 13) % TAU)
    n = 28 if kit.NIVEL == 0 else 12
    for q, m, s in ((R * 1.13, aro, .06), (R, 'R_caratula', .09)):
        P.cara([(uc + q * math.cos(TAU * i / n), -(o + s), zc + q * math.sin(TAU * i / n)) for i in range(n)], m)
    if kit.NIVEL == 2:
        return
    if kit.NIVEL == 0:
        P.torno(0, 0, [(R * 1.13, 0), (R * 1.13, .01)], aro, 3)
        P.cara([(uc + R * 1.02 * math.cos(TAU * i / n), -(o + .1), zc + R * 1.02 * math.sin(TAU * i / n)) for i in range(n)][:3], aro)
    if horas:
        for i in range(12):
            t = TAU * i / 12
            a, b = (R * .74 if i % 3 == 0 else R * .8), R * .93
            ec.viga(P, (uc + a * math.cos(t), zc + a * math.sin(t)), (uc + b * math.cos(t), zc + b * math.sin(t)), o + .09, R * (.09 if i % 3 == 0 else .05), .02, 'L_negro')
    if manos:
        for t, L, an in ((manos[0], .55, .1), (manos[1], .82, .065)):
            ec.viga(P, (uc - R * .15 * math.cos(t), zc - R * .15 * math.sin(t)), (uc + R * L * math.cos(t), zc + R * L * math.sin(t)), o + .11, R * an, .03, 'L_negro')


def engrane(P, uc, zc, R, o, mat, dientes=12, giro=0.):
    n = dientes * 4 if kit.NIVEL == 0 else 10
    pts = []
    for i in range(n):
        t = TAU * i / n + giro
        q = R * (1.14 if i % 4 in (1, 2) else .93) if kit.NIVEL == 0 else R
        pts.append((uc + q * math.cos(t), zc + q * math.sin(t)))
    P.cara([(u, -(o + .07), z) for u, z in pts], mat)
    if kit.NIVEL == 0:
        for a, b in zip(pts, pts[1:] + pts[:1]):
            P.cara([(a[0], -o, a[1]), (b[0], -o, b[1]), (b[0], -(o + .07), b[1]), (a[0], -(o + .07), a[1])], mat)
        for i in range(5):
            t = TAU * i / 5 + giro
            P.cara([(uc + R * .58 * math.cos(t) + R * .2 * math.cos(TAU * k / 7), -(o + .09), zc + R * .58 * math.sin(t) + R * .2 * math.sin(TAU * k / 7)) for k in range(7)], 'sombra')
        P.cara([(uc + R * .16 * math.cos(TAU * k / 8), -(o + .1), zc + R * .16 * math.sin(TAU * k / 8)) for k in range(8)], 'L_negro')


# Letreros colgados: cada figura son puntos (a lo ancho, a lo alto) alrededor de 0
def _disco(R, n=12, u=0., z=0.):
    return [(u + R * math.cos(TAU * i / n), z + R * math.sin(TAU * i / n)) for i in range(n)]


FIGURAS = {
    'reloj': [(_disco(.36), 'R_bronce'), (_disco(.29), 'R_caratula'), ([(-.02, -.03), (.03, -.03), (.02, .22), (-.02, .22)], 'L_negro'), ([(-.02, -.02), (.16, -.12), (.17, -.08), (.0, .04)], 'L_negro')],
    'llave': [(_disco(.17, 10, 0, .24), 'R_bronce'), (_disco(.08, 8, 0, .24), 'L_negro'), ([(-.04, -.4), (.04, -.4), (.04, .1), (-.04, .1)], 'R_bronce'), ([(.04, -.4), (.2, -.4), (.2, -.28), (.04, -.28)], 'R_bronce'), ([(.04, -.2), (.15, -.2), (.15, -.1), (.04, -.1)], 'R_bronce')],
    'tarro': [([(-.24, -.33), (.2, -.33), (.2, .24), (-.24, .24)], 'R_pinta_a'), ([(.2, -.2), (.34, -.2), (.34, .12), (.2, .12)], 'R_pinta_a'), (_disco(.13, 8, -.14, .27), 'R_pinta_b'), (_disco(.14, 8, .06, .29), 'R_pinta_b')],
    'pan': [(_disco(.3, 12, 0, 0), 'R_tabla_a'), ([(-.24, -.05), (.24, -.02), (.24, .03), (-.24, .0)], 'R_pinta_n'), ([(-.2, .12), (.2, .15), (.2, .19), (-.2, .16)], 'R_pinta_n')],
    'pez': [([(-.4, 0), (-.2, .15), (.05, .17), (.26, 0), (.05, -.17), (-.2, -.15)], 'R_pinta_t'), ([(.2, 0), (.44, .18), (.4, 0), (.44, -.18)], 'R_pinta_t'), (_disco(.03, 6, -.26, .04), 'R_pinta_b')],
    'bota': [([(-.1, .36), (.14, .36), (.13, -.1), (.13, -.36), (-.3, -.36), (-.32, -.22), (-.1, -.1)], 'R_puerta_n'), ([(-.12, .26), (.15, .26), (.15, .38), (-.12, .38)], 'R_pinta_a')],
    'tijera': [([(-.05, .0), (.02, .0), (.22, .4), (.16, .42)], 'L_caratula'), ([(-.02, .0), (.05, .0), (-.16, .42), (-.22, .4)], 'L_caratula'), (_disco(.12, 8, -.13, -.17), 'R_pinta_r'), (_disco(.12, 8, .13, -.17), 'R_pinta_r')],
    'luna': [([(.1, .36), (-.14, .28), (-.27, .05), (-.22, -.2), (0, -.35), (.16, -.34), (-.02, -.2), (-.07, 0), (-.01, .2)], 'R_pinta_a')],
}


def letrero(P, r, u, z, figura, o=0., tabla='R_pinta_n'):
    """Fierro con voluta y una figura que cuelga; de lejos queda la tabla"""
    P.caja(u - .025, u + .025, o, o + 1.15, z + .62, z + .67, 'fierro')
    ec.viga(P, (0, 0), (0, .01), 0, .01, .01, 'fierro')
    P.cara([(u, -o, z + .25), (u, -(o + .5), z + .62), (u, -(o + .43), z + .62), (u, -o, z + .33)], 'fierro')
    Q = kit.Pieza()
    if tabla:
        Q.caja(-.42, .42, -.03, .03, -.45, .47, tabla)
    else:
        for x in (-.2, .2):
            Q.caja(x - .01, x + .01, -.01, .01, .2, .66, 'fierro')
    if kit.NIVEL == 0:
        for k, (pts, m) in enumerate(FIGURAS[figura]):
            for s in (-1, 1):
                Q.cara([(a, s * (.035 + .006 * (k + 1)), b) for a, b in pts], m)
    gira(P, Q, 90, u, o + .68, z + .1)


def farol(P, u, z, o=0., brazo=.5):
    """Farol de pared"""
    P.caja(u - .025, u + .025, o, o + brazo, z + .52, z + .57, 'fierro')
    q = o + brazo
    P.tronco((u - .09, u + .09, q - .09, q + .09), z, (u - .15, u + .15, q - .15, q + .15), z + .38, 'R_farol')
    P.tronco((u - .19, u + .19, q - .19, q + .19), z + .38, (u - .03, u + .03, q - .03, q + .03), z + .56, 'fierro')
    P.caja(u - .1, u + .1, q - .1, q + .1, z - .04, z, 'fierro')


def barril(P, u, o, e=1.):
    P.torno(u, o, [(.27 * e, 0), (.34 * e, .3 * e), (.34 * e, .6 * e), (.27 * e, .9 * e), (0, .9 * e)], 'L_madera', 12, liso=True)
    for z in (.18, .68):
        P.torno(u, o, [(.33 * e, z * e), (.335 * e, (z + .07) * e)], 'fierro', 12)


# ---------------------------------------------------------------- techos
def medio_en(perfil, z):
    """Media anchura del techo a la altura z"""
    for (u0, z0), (u1, z1) in zip(perfil, perfil[1:]):
        if z1 <= z <= z0 and z0 > z1:
            return u0 + (u1 - u0) * (z0 - z) / (z0 - z1)
    return perfil[-1][0]


def perfil_pico(w, h, alto, alero=.55, quiebre=.8):
    """De la cumbrera al alero; abajo se abre, como en los techos viejos"""
    a = w / 2
    s = alto / (a * (quiebre + (1 - quiebre) * .55))
    zk = h + (1 - quiebre) * a * s * .55
    if quiebre >= 1:
        return [(0, h + alto), (a + alero, h - alero * alto / a)]
    return [(0, h + alto), (a * quiebre, zk), (a + alero, h - alero * s * .55)]


def perfil_mansarda(w, h, alto, alero=.4):
    a = w / 2
    return [(0, h + alto), (a * .62, h + alto * .7), (a * .97, h + .12), (a + alero, h - .2)]


def faldones(P, perfil, y0, y1, teja, canto, vence=.12, corte=0., rastra=True, der=None):
    """Techo de dos aguas con la cumbrera a lo largo de y. corte: cuánto se achaflana la punta de enfrente"""
    n = 3 if kit.NIVEL == 0 and vence else 1
    top = perfil[0][1]
    fondo = top - perfil[-1][1]
    c = 0.
    if corte:
        zc = top - corte * fondo
        uc = medio_en(perfil, zc)
        c = uc * .8
    baja = lambda z, t: z - vence * 4 * t * (1 - t) * max(0, (z - perfil[-1][1]) / fondo)
    for s in (-1, 1):
        L = der if s > 0 and der else perfil
        d = 0.
        for k, ((ua, za), (ub, zb)) in enumerate(zip(L, L[1:])):
            e = math.hypot(ub - ua, zb - za)
            ini = y0
            if k == 0 and c:
                P.cara([(s * uc, y0, zc), (s * ub, y0, zb), (s * ub, y0 + c, zb), (0, y0 + c, za)], teja, uv=[(0, -e * .4), (0, -e), (c, -e), (c, 0)])
                ini = y0 + c
            for q in range(n):
                t0, t1 = q / n, (q + 1) / n
                a, b = ini + (y1 - ini) * t0, ini + (y1 - ini) * t1
                P.cara([(s * ua, a, baja(za, t0)), (s * ub, a, baja(zb, t0)), (s * ub, b, baja(zb, t1)), (s * ua, b, baja(za, t1))], teja, uv=[(a, -d), (a, -d - e), (b, -d - e), (b, -d)])
            P.cara([(s * ua, ini, za - .2), (s * ub, y0, zb - .17), (s * ub, y1, zb - .17), (s * ua, y1, za - .2)], canto)
            d += e
        u, z = L[-1]
        P.cara([(s * u, y0, z + .01), (s * u, y1, z + .01), (s * u, y1, z - .18), (s * u, y0, z - .18)], canto)
        if rastra:
            for y, sale in ((y0, .07), (y1, -.07)):
                pts = [p for p in L if not (corte and y == y0 and p[1] > zc)]
                if corte and y == y0:
                    pts = [(uc, zc)] + pts
                for a, b in zip(pts, pts[1:]):
                    palo(P, (s * a[0], a[1] - .12), (s * b[0], b[1] - .12), -y - (0 if sale > 0 else .0), .3, sale, canto)
    if c:
        P.cara([(-uc, y0 - .02, zc), (uc, y0 - .02, zc), (0, y0 + c, top)], teja, uv=[(-uc, -c * 1.3), (uc, -c * 1.3), (0, 0)])
    cum = [(0, y0 + c, top + .04), (0, (y0 + c + y1) / 2, top + .04 - vence), (0, y1, top + .04)]
    P.tubo(cum if vence else [cum[0], cum[-1]], [.13] * (3 if vence else 2), teja, 6)


def hastial(P, perfil, h, w, o, muro, corte=0.):
    """Triángulo de muro bajo el techo, en el plano o"""
    a = w / 2
    top = perfil[0][1]
    lim = top - corte * (top - perfil[-1][1]) - .05
    der = [(u, z - .06) for u, z in perfil[::-1] if h < z - .06 < lim and u < a]
    if corte:
        der.append((medio_en(perfil, lim), lim))
        pts = [(-a, h), (a, h)] + der + [(-u, z) for u, z in der[::-1]]
    else:
        pts = [(-a, h), (a, h)] + der + ([] if der and der[-1][0] < .01 else [(0, top - .06)]) + [(-u, z) for u, z in der[::-1] if u > .01]
    P.cara([(u, -o, z) for u, z in pts], muro)


def buhardilla(P, r, u, o, z, w, h, muro, mad, teja, fondo=3.2, picuda=1.):
    """Ventana de techo con su tejadito; o es el plano de su frente"""
    Q = kit.Pieza()
    Q.caja(-w / 2, w / 2, -fondo, 0, -.6, h, muro, sin='fat')
    Q.cara([(-w / 2, 0, -.6), (w / 2, 0, -.6), (w / 2, 0, h), (-w / 2, 0, h)], muro)
    pf = perfil_pico(w, h, w * .62 * picuda, .22, 1)
    faldones(Q, pf, -.28, fondo, teja, mad, 0, rastra=kit.NIVEL == 0)
    Q.cara([(-w / 2, 0, h), (w / 2, 0, h), (0, 0, h + w * .58 * picuda)], muro)
    vplana(Q, r, 0, w * .56, .12, h - .12, 0, mad, (2, 2), .3)
    gira(P, Q, 0, u, o, z)


# ---------------------------------------------------------------- planta baja
def bajo(P, r, w, d, z, base, mad, tipo, hoja, op):
    lado = op.get('puerta', r.choice([-1, 1]))
    luz = op.get('luz', .4)
    marco = op.get('marco', mad)
    arco = r.choice(['medio', 'recto', 'bajo'])
    q = w / 2
    if tipo != 'portal':
        P.caja(-q, q, -d, 0, 0, z, base, sin='ft')

    def puerta(u0, u1, uc, an=1.15, al=2.1, ar=None, o=0.):
        ec.puerta(P, u0, u1, z, o, uc, an, al, base, hoja, ar or arco, mad)
        P.caja(uc - an / 2 - .25, uc + an / 2 + .25, o, o + .33, -.2, .14, 'L_cantera')

    if tipo == 'tienda':
        c = -q + min(2.5, w * .33)
        lo, hi = (-q, c) if lado < 0 else (-c, q)
        puerta(lo, hi, (lo + hi) / 2)
        a, b = (c, q) if lado < 0 else (-q, -c)
        n = max(3, round((b - a - .9) / .75))
        ec.ventana(P, r, a, b, 0, z, 0, (a + b) / 2, b - a - .8, .75, min(z - .55, 2.65), base, marco, (n, 2), luz=luz, sill=marco)
        P.caja(a + .3, b - .3, 0, .09, min(z - .55, 2.65) + .1, min(z - .55, 2.65) + .42, op.get('faja', marco))
        if op.get('toldo'):
            ec.toldo(P, a + .25, b - .25, min(z - .2, 3.1), 0, 1.15, *op['toldo'])
    elif tipo == 'dos':
        puerta(-1.1, 1.1, 0, 1.3)
        for s in (-1, 1):
            a, b = sorted((s * 1.1, s * q))
            ec.ventana(P, r, a, b, 0, z, 0, (a + b) / 2, min(2.2, b - a - .7), .8, 2.55, base, marco, (3, 3), r.choice(['recto', 'bajo']), luz=luz, sill=marco)
        if op.get('toldo'):
            for s in (-1, 1):
                a, b = sorted((s * 1.1, s * q))
                ec.toldo(P, a + .15, b - .15, min(z - .2, 3.), 0, .95, *op['toldo'])
    elif tipo == 'casa':
        c = lado * (q - 1.05)
        a, b = sorted((lado * q, lado * (q - 2.1)))
        puerta(a, b, c, 1.1)
        lo, hi = (-q, a) if lado > 0 else (b, q)
        n = max(1, round((hi - lo) / 2.4))
        for k in range(n):
            u0, u1 = lo + (hi - lo) * k / n, lo + (hi - lo) * (k + 1) / n
            m = (u0 + u1) / 2
            ec.ventana(P, r, u0, u1, 0, z, 0, m, .95, 1.05, 2.2, base, marco, (2, 2), luz=.2, sill='L_cantera')
            if op.get('postigo'):
                for s in (-1, 1):
                    P.caja(m + s * .74 - .23, m + s * .74 + .23, 0, .06, 1.02, 2.24, op['postigo'])
            if r.random() < .45:
                jardinera(P, r, m, .95, 1.0, 0, r.choice(['flor_r', 'flor_m', 'flor_a']))
    elif tipo == 'porton':
        c = lado * (q - 1.75)
        a, b = sorted((lado * q, lado * (q - 3.5)))
        P.vano(a, b, 0, z, 0, c, 2.4, 0, min(1.75, z - 1.5), base, hoja, .4, 'medio')
        P.rosca(c, 2.4, min(1.75, z - 1.5), 0, .26, .08, 'L_cantera', 'medio', 12, zi=0)
        for u in (c - .6, c, c + .6):
            P.caja(u - .03, u + .03, -.4, -.35, 0, 2.6, 'marco_osc')
        lo, hi = (-q, a) if lado > 0 else (b, q)
        if hi - lo > 2.4:
            m = (lo + hi) / 2
            ec.ventana(P, r, lo, hi, 0, z, 0, m, min(1.8, hi - lo - .9), .9, 2.3, base, marco, (3, 2), luz=luz, sill='L_cantera')
        else:
            P.cara([(lo, 0, 0), (hi, 0, 0), (hi, 0, z), (lo, 0, z)], base)
    elif tipo == 'portal':
        # El frente va sobre postes: abajo queda un pasillo techado
        g = 1.9
        P.caja(-q, q, -d, -g, 0, z, base, sin='ft')
        c = lado * (q - 1.4)
        a, b = sorted((lado * q, lado * (q - 2.8)))
        puerta(a, b, c, 1.15, 2.05, None, -g)
        lo, hi = (-q, a) if lado > 0 else (b, q)
        ec.ventana(P, r, lo, hi, 0, z, -g, (lo + hi) / 2, hi - lo - .7, .7, 2.45, base, marco, (max(2, round((hi - lo) / .9)), 2), luz=.7)
        for s in (-1, 1):
            P.caja(*sorted((s * q, s * (q - .3))), -g, 0, 0, z, base, sin='t')
        n = max(2, round(w / 2.4))
        for k in range(n + 1):
            u = -q + .2 + (w - .4) * k / n
            P.caja(u - .15, u + .15, -.3, 0, 0, z - .2, mad)
            P.caja(u - .22, u + .22, -.36, .05, 0, .45, 'L_cantera')
            for s in (-1, 1):
                if abs(u + s * .7) < q:
                    ec.viga(P, (u + s * .1, z - 1.05), (u + s * .75, z - .3), -.24, .15, .16, mad)
        P.caja(-q, q, -.32, .02, z - .34, z, mad)
        P.cara([(-q, g, z - .02), (q, g, z - .02), (q, 0, z - .02), (-q, 0, z - .02)], mad)


# ---------------------------------------------------------------- la casa vieja
def costado(P, r, L, zs, muro, mad, pat, ang, u, o, det):
    """Maderas y ventanas de un muro lateral o trasero, por pisos (z, alto)"""
    Q = kit.Pieza()
    n = max(2, round(L / 2.6))
    a = L / n
    for z, h in zs:
        for q in (z + .1, z + h - .1):
            palo(Q, (-L / 2, q), (L / 2, q), 0, .2, .07, mad)
        for k in range(n + 1):
            x = min(L / 2 - .1, max(-L / 2 + .1, -L / 2 + a * k))
            palo(Q, (x, z), (x, z + h), 0, .19, .06, mad)
        for k in range(n):
            m = -L / 2 + a * (k + .5)
            if r.random() < det:
                vplana(Q, r, m, .85, z + 1., z + 2.1, 0, mad, (2, 2), .16)
                relleno(Q, r, pat, m - .5, m + .5, z + .2, z + .85, 0, mad)
            else:
                s = r.choice([-1, 1])
                palo(Q, (m - s * a * .42, z + .2), (m + s * a * .42, z + h - .2), 0, .16, .055, mad)
    gira(P, Q, ang, u, o)


def vieja(sem, w, d=10., tipo='tienda', base='R_piedra', pisos=2, muro='R_cal_crema', mad='n', pat='x', techo='pico', alto=None, teja='teja1', sale=.45, hb=3.3, hp=2.65, k=1.25, lados=True, ven=1.05, n=None, **op):
    r = random.Random(sem)
    ds.activa('m')
    P = kit.Pieza()
    mad = MAD.get(mad, mad)
    if base == 'R_piedra':
        base = BASES[sem * 7 % len(BASES)]
    hoja = op.get('hoja', r.choice(PUERTAS))
    marco = op.get('marco2', op.get('marco', mad))
    bajo(P, r, w, d, hb, base, mad, tipo, hoja, op)
    z, o, W = hb, 0., w
    zs = []
    n = n or max(2, round(w / 2.1))
    muros = muro if isinstance(muro, (list, tuple)) else [muro] * 9
    lo = op.get('lado_sale', 0.)
    for p in range(pisos):
        h = hp - .08 * p
        s = sale if isinstance(sale, (int, float)) else sale[p]
        mu = muros[min(p, len(muros) - 1)]
        if s > 0:
            o += s
            m = max(3, round(w / .85))
            for i in range(m + 1):
                u = -W / 2 + .12 + (W - .24) * i / m
                P.caja(u - .09, u + .09, o - s - .1, o + .1, z - .22, z + .02, mad, sin='at')
            P.cara([(-W / 2, 0, z), (W / 2, 0, z), (W / 2, -o, z), (-W / 2, -o, z)], mad)
        P.caja(-W / 2, W / 2, -d, o, z, z + h, mu, sin='ft')
        a = W / n
        zs.append((z, h))
        banda = op.get('banda') is not None and p in op['banda']
        orn = op.get('mirador') if op.get('mirador') is not None and p == op.get('mirador_en', 0) else None
        if banda:
            # Ventanal corrido de taller, para que entre luz a las mesas
            ec.ventana(P, r, -W / 2, W / 2, z, z + h, o, 0, W - .9, z + .85, z + 2.05, mu, marco, (round((W - .9) / .55), 3), luz=.55, sill=marco)
            for i in range(n + 1):
                u = min(W / 2 - .1, max(-W / 2 + .1, -W / 2 + a * i))
                if i < n:
                    relleno(P, r, pat, u + .1, u + a - .1, z + .18, z + .72, o, mad)
                palo(P, (u, z), (u, z + (.85 if 0 < i < n else h)), o, .19, .08, mad)
        else:
            for i in range(n):
                u0 = -W / 2 + a * i
                m = u0 + a / 2
                if orn == i:
                    P.cara([(u0, -o, z), (u0 + a, -o, z), (u0 + a, -o, z + h), (u0, -o, z + h)], mu)
                    mirador(P, r, m, min(2.3, a * 1.02), z + .12, z + 2.15, o, op.get('mirador_muro', mu), mad, teja)
                elif i in op.get('ciegos', ()) or (n > 3 and r.random() < .12):
                    P.cara([(u0, -o, z), (u0 + a, -o, z), (u0 + a, -o, z + h), (u0, -o, z + h)], mu)
                    relleno(P, r, r.choice(['x', 'arco', 'espina']), u0 + .12, u0 + a - .12, z + .2, z + h - .2, o, mad)
                else:
                    g = min(ven, a - .55)
                    ec.ventana(P, r, u0, u0 + a, z, z + h, o, m, g, z + .95, z + 2.15, mu, marco, op.get('cruz', (2, 3)), luz=.17, hondo=.2)
                    for q in (z + .88, z + 2.22):
                        palo(P, (u0, q), (u0 + a, q), o, .14, .065, mad)
                    for s2 in (-1, 1):
                        palo(P, (m + s2 * (g / 2 + .07), z + .9), (m + s2 * (g / 2 + .07), z + 2.25), o, .13, .07, mad)
                    relleno(P, r, pat, u0 + .14, u0 + a - .14, z + .2, z + .84, o, mad)
                    if op.get('postigo'):
                        for s2 in (-1, 1):
                            P.caja(m + s2 * (g / 2 + .3) - .2, m + s2 * (g / 2 + .3) + .2, o + .05, o + .11, z + .95, z + 2.15, op['postigo'])
                    if r.random() < op.get('flores', .3):
                        jardinera(P, r, m, g, z + 1.02, o + .07, op.get('flor', 'flor_r'))
            for i in range(n + 1):
                u = min(W / 2 - .1, max(-W / 2 + .1, -W / 2 + a * i))
                palo(P, (u, z), (u, z + h), o, .2, .09, mad)
        for q in (z + .1, z + h - .1):
            palo(P, (-W / 2, q), (W / 2, q), o, .21, .1, mad)
        z += h
    if lados:
        L = d + o
        det = lados if isinstance(lados, float) else .4
        for ang, u in ((90, W / 2), (-90, -W / 2)):
            costado(P, r, L, [(q, h) for q, h in zs], muros[0], mad, pat if pat != 'reja' else 'v', ang, u, o - L / 2, det)
        costado(P, r, W, zs, muros[0], mad, 'v', 180, 0, -d, .55)
    mh = muros[min(pisos, len(muros) - 1)]
    alto = alto or w * .9
    vu = op.get('vuelo', .6)
    if techo in ('pico', 'mansarda', 'chaflan'):
        corte = .3 if techo == 'chaflan' else 0.
        pf = perfil_mansarda(W, z, alto) if techo == 'mansarda' else perfil_pico(W, z, alto, op.get('alero', .5), op.get('quiebre', .78))
        faldones(P, pf, -(o + vu), d + .35, teja, mad, op.get('vence', .18), corte)
        hastial(P, pf, z, W, o, mh, corte)
        Q = kit.Pieza()
        hastial(Q, pf, z, W, 0, mh)
        gira(P, Q, 180, 0, -d)
        # Entramado del hastial
        filas = [.3, .58] if alto > 5 else [.42]
        for f in filas:
            m = medio_en(pf, z + alto * f) - .1
            palo(P, (-m, z + alto * f), (m, z + alto * f), o, .18, .08, mad)
        tope = z + alto * (.62 if corte else .93)
        palo(P, (0, z + alto * filas[-1]), (0, tope), o, .18, .08, mad)
        f0 = z + alto * filas[0]
        m = medio_en(pf, f0) - .15
        if op.get('reloj') == 'hastial':
            caratula(P, 0, z + alto * .33, min(1.5, w * .15), o + .08)
        else:
            dos = m > 1.9
            g = min(.95, m * .8)
            z1 = f0 - .12
            z0 = max(z + .35, z1 - 1.35)
            for u in ((-m * .42, m * .42) if dos else (0,)):
                vplana(P, r, u, g, z0, z1, o, marco, (2, 2), .3)
            for s2 in (-1, 1):
                palo(P, (s2 * (W / 2 - .2), z + .12), (s2 * (m if dos else g / 2 + .35), f0 - .1), o, .15, .06, mad)
                if len(filas) > 1:
                    q = medio_en(pf, z + alto * filas[1]) - .15
                    palo(P, (s2 * q, z + alto * filas[1]), (s2 * .12, f0 + .1), o, .14, .055, mad)
        if op.get('grua'):
            P.caja(-.1, .1, o, o + vu + .9, z + alto * .86, z + alto * .86 + .2, mad)
            P.tubo([(0, -(o + vu + .75), z + alto * .86), (0, -(o + vu + .75), z + alto * .3)], [.02, .02], 'fierro', 4)
            P.caja(-.4, .4, o + vu + .4, o + vu + 1.1, z + alto * .3 - .7, z + alto * .3, 'L_madera')
        if op.get('buhardas'):
            # En los faldones, vistas desde el costado
            for s2 in (-1, 1):
                Q = kit.Pieza()
                zb = z + alto * .22
                buhardilla(Q, r, 0, 0, zb, 1.5, 1.35, mh, mad, teja, 2.2)
                gira(P, Q, 90 * s2, s2 * (medio_en(pf, zb) + .05), -d * .45)
    elif techo in ('lado', 'cruzado'):
        L = d + o
        pf = perfil_pico(L, z, alto, op.get('alero', .5), op.get('quiebre', .8))
        Q = kit.Pieza()
        faldones(Q, pf, -.28, W + .28, teja, mad, op.get('vence', .2))
        hastial(Q, pf, z, L, 0, mh)
        for f in (.36, .66):
            m = medio_en(pf, z + alto * f) - .1
            palo(Q, (-m, z + alto * f), (m, z + alto * f), 0, .18, .07, mad)
        palo(Q, (0, z), (0, z + alto * .92), 0, .2, .07, mad)
        for s2 in (-1, 1):
            vplana(Q, r, s2 * L * .13, .8, z + alto * .1, z + alto * .1 + 1.1, 0, mad, (2, 2), .3)
        gira(P, Q, -90, -W / 2, o - L / 2)
        Q = kit.Pieza()
        hastial(Q, pf, z, L, 0, mh)
        palo(Q, (0, z), (0, z + alto * .92), 0, .2, .07, mad)
        for s2 in (-1, 1):
            vplana(Q, r, s2 * L * .13, .8, z + alto * .1, z + alto * .1 + 1.1, 0, mad, (2, 2), .3)
        gira(P, Q, 90, W / 2, o - L / 2)
        pend = (alto) / (L / 2)
        if techo == 'cruzado':
            w2 = w * op.get('frontis', .52)
            u = op.get('frontis_en', r.choice([-1, 1])) * (W / 2 - w2 / 2)
            a2 = min(alto * .92, w2 * 1.05)
            Q = kit.Pieza()
            p2 = perfil_pico(w2, z, a2, .4, .82)
            faldones(Q, p2, -(o + .35 + vu * .6), 1.5, teja, mad, 0)
            Q.caja(-w2 / 2, w2 / 2, o - 2.5, o + .35, z, z + .02, mh, sin='t')
            hastial(Q, p2, z, w2, o + .35, mh)
            Q.cara([(-w2 / 2, -o, z), (w2 / 2, -o, z), (w2 / 2, -o - .35, z), (-w2 / 2, -o - .35, z)], mad)
            if op.get('reloj') == 'hastial':
                caratula(Q, 0, z + a2 * .36, w2 * .22, o + .4)
            else:
                vplana(Q, r, 0, min(1.3, w2 * .36), z + .45, z + min(1.75, a2 * .5), o + .35, marco, (3, 2), .4)
                m = medio_en(p2, z + a2 * .55) - .1
                palo(Q, (-m, z + a2 * .55), (m, z + a2 * .55), o + .35, .16, .07, mad)
                palo(Q, (0, z + a2 * .55), (0, z + a2 * .92), o + .35, .16, .07, mad)
                for s2 in (-1, 1):
                    palo(Q, (s2 * w2 * .44, z + .15), (s2 * w2 * .24, z + a2 * .5), o + .35, .14, .06, mad)
            palo(Q, (-w2 / 2, z + .1), (w2 / 2, z + .1), o + .35, .2, .08, mad)
            gira(P, Q, 0, u)
            us = [-u * .95] if w > 8.5 else []
        else:
            m = op.get('nbuh', max(1, int(w / 3.6)))
            us = [(i - (m - 1) / 2) * w / m for i in range(m)]
        for u in us:
            buhardilla(P, r, u, o - .75, z + .55, op.get('wbuh', 1.45), 1.3, mh, mad, teja, 3.)
    # Añadidos
    zt = z + alto
    for i, u in enumerate(op.get('chim', (r.choice([-1, 1]) * .28,))):
        ec.chimenea(P, u * w, d * (.55 if i == 0 else .25), z + .3, zt + r.uniform(.2, 1.1), op.get('mchim', r.choice(['piedra', 'R_ladrillo'])))
    if op.get('torrecilla'):
        s2, R = op['torrecilla'], op.get('rt', 1.25)
        u, c = s2 * (w / 2 - .35), .15
        zb = hb + .2
        P.torno(u, c, [(.15, zb - 1.5), (R * .7, zb - .6), (R, zb)], 'L_cantera', 14, liso=True)
        P.torno(u, c, [(R, zb), (R, z + .9), (R + .16, z + 1.), (R + .16, z + 1.15)], op.get('mt', muros[0]), 14, liso=True)
        P.torno(u, c, [(R + .45, z + 1.), (R * .62, z + 1. + R * 1.5), (.05, z + 1. + R * 3.4)], op.get('tt', teja), 14, liso=True)
        P.torno(u, c, [(.05, z + 1. + R * 3.35), (.03, z + 2. + R * 3.4)], 'fierro', 5)
        P.torno(u, c, [(0, z + 1.7 + R * 3.4), (.14, z + 1.85 + R * 3.4), (0, z + 2. + R * 3.4)], 'L_oro', 6)
        for zz, _ in zs + [(z - 1.2, 0)][:0]:
            for t in (-.75, 0, .75):
                t = math.pi / 2 - s2 * t - s2 * .5
                x, y = u + (R + .02) * math.cos(t), c + (R + .02) * math.sin(t)
                tx, ty = -math.sin(t) * .3, math.cos(t) * .3
                for g, e, mt in ((1.35, .0, mad), (1., .03, ec.vidrio(r, .3))):
                    ex = .12 if g > 1.1 else 0
                    P.cara([(x + s3 * tx * g + math.cos(t) * e, -(y + s3 * ty * g + math.sin(t) * e), q) for s3, q in ((-1, zz + .8 - ex), (1, zz + .8 - ex), (1, zz + 2.05 + ex), (-1, zz + 2.05 + ex))], mt)
    if op.get('reloj') == 'muro':
        caratula(P, op.get('reloj_u', 0.), hb + hp * .55, .78, sum([sale] * 1) if isinstance(sale, (int, float)) else sale[0])
    if op.get('letrero'):
        s2 = op.get('letrero_en', r.choice([-1, 1]))
        letrero(P, r, s2 * (w / 2 - .35), hb - .75, op['letrero'], 0, op.get('tabla', r.choice(['R_pinta_n', 'R_pinta_v', 'R_pinta_r', 'R_pinta_z', None])))
    if op.get('farol', r.random() < .45):
        farol(P, op.get('farol_en', r.choice([-1, 1]) * (w / 2 - (.35 if not op.get('letrero') else 2.4))), hb - 1.05)
    if op.get('hiedra'):
        hiedra(P, r, w, op['hiedra'], .1 + (o if op['hiedra'] > hb + 1 else 0) * .6)
    if op.get('anexo'):
        # Cobertizo pegado a un lado
        s2, wa = (1 if op['anexo'] > 0 else -1), abs(op['anexo'])
        a, b = sorted((s2 * w / 2, s2 * (w / 2 + wa)))
        P.caja(a, b, -d * .7, -.5, 0, 2.5, op.get('manexo', 'R_tabla_n'), sin='t')
        za, zb = (4.1, 2.55) if s2 > 0 else (2.55, 4.1)
        P.cara([(a - .15, .1, za), (b + .15, .1, zb), (b + .15, d * .7 + .3, zb), (a - .15, d * .7 + .3, za)], teja, uv=[(0, 0), (0, -wa * 1.1), (d * .7, -wa * 1.1), (d * .7, 0)])
        P.cara([(a, .5, 2.5), (b, .5, 2.5), (b if s2 < 0 else a, .5, 4.)], op.get('manexo', 'R_tabla_n'))
        P.cara([(a, d * .7, 2.5), (b, d * .7, 2.5), (b if s2 < 0 else a, d * .7, 4.)], op.get('manexo', 'R_tabla_n'))
        P.caja((a + b) / 2 - wa * .33, (a + b) / 2 + wa * .33, -.5, -.42, 0, 2.15, hoja)
    if op.get('escalera'):
        # Escalera de madera por fuera hasta un descanso del primer piso
        s2 = op['escalera']
        x0, x1 = sorted((s2 * w / 2, s2 * (w / 2 + 1.25)))
        m = 13
        for i in range(m):
            P.caja(x0, x1, -1. - .33 * i, -.72 - .33 * i, hb * (i + 1) / m - .09, hb * (i + 1) / m, 'L_madera')
        P.caja(x0, x1, -7., -5.2, hb - .15, hb, 'L_madera')
        for q in (-5.3, -6.9):
            u = x1 - .1 if s2 > 0 else x0 + .1
            P.caja(u - .08, u + .08, q - .08, q + .08, 0, hb + 2.4, mad)
        P.cara([(s2 * w / 2, 4.9, hb + 3.), (s2 * (w / 2 + 1.5), 4.9, hb + 2.3), (s2 * (w / 2 + 1.5), 7.3, hb + 2.3), (s2 * w / 2, 7.3, hb + 3.)], teja)
        u = s2 * (w / 2 + 1.2)
        P.tubo([(u, .8, 1.1), (u, 5.2, hb + .95), (u, 7., hb + .95)], [.045] * 3, 'L_madera', 5)
        for i in range(0, m, 3):
            P.caja(u - .035, u + .035, -1.03 - .33 * i, -.96 - .33 * i, hb * (i + 1) / m, hb * (i + 1) / m + .95, 'L_madera')
        Q = kit.Pieza()
        Q.caja(-.5, .5, 0, .06, hb, hb + 2., hoja)
        gira(P, Q, 90 * s2, s2 * w / 2, -6.1)
    if op.get('barriles'):
        for i in range(op['barriles']):
            barril(P, op.get('barriles_en', 1) * (w / 2 - .5 - .7 * i), .33, .9)
    f = r.uniform(.96, 1.05)
    P.v = [(x, y, q * f) for x, y, q in P.v]
    ds.enchueca(P, r, k)
    return P


# ---------------------------------------------------------------- las recetas, una por una
L1, L2, L3, L4, L5 = ('lona1', 'lona2'), ('lona3', 'lona2'), ('lona4', 'lona2'), ('lona5', 'lona2'), ('lona1', 'lona5')
CASAS = {
    # Tiendas: planta baja abierta, letrero y toldo
    'tienda': dict(
        relojero_chico=dict(w=6.4, pisos=3, muro='R_cal_salvia', mad='r', pat='x', teja='teja3', letrero='reloj', tabla=None, reloj='hastial', sale=.42),
        panaderia=dict(w=8.2, tipo='dos', pisos=2, muro='R_cal_ocre', mad='c', pat='arco', techo='chaflan', teja='teja5', letrero='pan', toldo=L4, chim=(.3, -.32), base='R_ladrillo'),
        botica=dict(w=5.6, pisos=3, muro=['R_cal_blanco', 'R_cal_cielo'], mad='v', pat='rombo', teja='teja3', toldo=L2, letrero='luna', faja='R_pinta_v', hb=3.5, alto=6.4),
        zapatero=dict(w=5.2, d=9, pisos=2, muro='R_cal_barro', mad='n', pat='v', teja='teja2', letrero='bota', hb=3.0, hp=2.5, sale=.55),
        cerrajero=dict(w=7.0, pisos=2, muro='R_cal_limon', mad='n', pat='x', techo='lado', teja='teja1', letrero='llave', alto=5.4, hiedra=5.),
        sastreria=dict(w=7.6, pisos=2, muro='R_cal_rosa', mad='g', pat='espina', techo='cruzado', teja='teja4', letrero='tijera', toldo=L3, alto=5.8, mirador=1, n=3),
        pescaderia=dict(w=6.8, tipo='dos', pisos=2, muro='R_tabla_z', mad='g', pat='v', teja='R_tejuela2', letrero='pez', toldo=L3, techo='mansarda', alto=5.),
        lamparas=dict(w=9.4, pisos=2, muro='R_cal_vino', mad='n', pat='rombo', techo='lado', teja='teja3', toldo=L4, alto=6.2, nbuh=3, farol=True),
        sombreros=dict(w=4.8, pisos=3, muro='R_cal_durazno', mad='r', pat='x', teja='teja2', toldo=L1, alto=5.6, n=2, sale=(.5, .3, .2)),
        libreria=dict(w=8.8, pisos=3, muro='R_cal_crema', mad='v', pat='arco', techo='cruzado', teja='teja1', letrero='luna', marco='R_pinta_v', alto=6., sale=(.5, .35, .15), hoja='R_puerta_v'),
        cafe=dict(w=10.2, tipo='portal', pisos=2, muro='R_cal_crema', mad='n', pat='x', techo='lado', teja='teja5', nbuh=3, alto=6., flores=.7, letrero='tarro'),
        quesos=dict(w=6.0, tipo='tienda', pisos=2, muro='R_cal_ocre', mad='g', pat='reja', teja='teja4', techo='chaflan', toldo=L4, alto=6.6, base='R_piedra2'),
        hilos=dict(w=7.2, tipo='tienda', pisos=3, muro=['R_cal_cielo', 'R_cal_blanco'], mad='g', pat='x', teja='teja1', toldo=L5, alto=6.8, mirador=0, mirador_en=1, n=3),
    ),
    # Talleres: ventanal corrido, portón, grúa
    'taller': dict(
        resortes=dict(w=8.6, tipo='porton', pisos=2, muro='R_tabla_n', mad='n', pat='v', banda=(0,), teja='teja3', grua=True, reloj='muro', base='R_piedra2', alto=6.4),
        engranes=dict(w=10.6, tipo='tienda', pisos=2, muro='R_cal_crema', mad='c', pat='x', banda=(1,), techo='lado', teja='teja2', nbuh=2, letrero='reloj', alto=5.6),
        carpintero=dict(w=8.0, tipo='porton', pisos=1, muro='R_tabla_r', mad='g', pat='v', banda=(0,), teja='teja4', techo='mansarda', alto=5.6, grua=True, base='R_ladrillo', anexo=2.8),
        campanero=dict(w=9.0, tipo='porton', pisos=2, muro='R_ladrillo2', mad='n', pat='x', teja='teja1', techo='chaflan', alto=7.6, chim=(.3, -.3), mchim='R_ladrillo'),
        cristalero=dict(w=6.6, tipo='tienda', pisos=2, muro='R_cal_cielo', mad='g', pat='rombo', banda=(0, 1), teja='R_tejuela2', alto=6.2, luz=.8),
        imprenta=dict(w=11.4, tipo='dos', pisos=2, muro='R_cal_blanco', mad='n', pat='reja', banda=(1,), techo='cruzado', teja='teja3', reloj='hastial', alto=5.8, frontis=.42),
        tonelero=dict(w=7.8, tipo='porton', pisos=1, hb=3.6, muro='R_cal_barro', mad='c', pat='arco', teja='teja5', alto=6.8, barriles=2, barriles_en=-1, puerta=1, techo='pico', letrero='tarro', letrero_en=1),
        herrero=dict(w=9.6, tipo='porton', base='R_piedra2', pisos=1, muro='R_piedra', mad='n', pat='v', techo='lado', teja='teja3', alto=5.2, nbuh=1, chim=(.36,), anexo=-3.),
    ),
    # Casas de vecinos: puerta, ventanas con postigos y flores
    'vieja': dict(
        abuela=dict(w=7.0, tipo='casa', pisos=2, muro='R_cal_crema', mad='n', pat='x', teja='teja1', postigo='R_pinta_v', flores=.8),
        torcida=dict(w=5.0, tipo='casa', pisos=3, muro='R_cal_salvia', mad='n', pat='espina', teja='teja2', k=2.4, sale=(.55, .45, .3), hp=2.5, alto=6.),
        tres_hermanas=dict(w=9.2, tipo='casa', pisos=2, muro='R_cal_rosa', mad='c', pat='arco', techo='lado', teja='teja5', nbuh=3, wbuh=1.6, alto=6.4, flores=.6, flor='flor_a'),
        dormida=dict(w=8.4, tipo='casa', pisos=1, muro='R_cal_ocre', mad='n', pat='x', techo='chaflan', teja='R_paja', alto=6.6, quiebre=.75, alero=.8, k=1.9, hb=2.8, flores=.7),
        viuda=dict(w=6.2, tipo='casa', pisos=3, muro='R_cal_vino', mad='n', pat='rombo', teja='teja3', techo='pico', alto=7.4, sale=(.45, .4, .0), torrecilla=1, tt='teja3'),
        esquinera=dict(w=9.0, tipo='tienda', pisos=2, muro='R_cal_limon', mad='r', pat='x', techo='cruzado', teja='teja1', torrecilla=-1, tt='patina_t', mt='R_cal_blanco', frontis_en=1, alto=6., toldo=L1, puerta=-1),
        palomar=dict(w=7.8, tipo='casa', pisos=2, muro='R_tabla_v', mad='g', pat='v', teja='R_tejuela', techo='mansarda', alto=5.4, postigo='R_pinta_b', escalera=1),
        jorobada=dict(w=6.6, tipo='casa', pisos=2, muro='R_cal_durazno', mad='c', pat='x', teja='teja4', techo='chaflan', k=2.2, alto=7.2, hiedra=6.),
        naranjo=dict(w=8.0, tipo='casa', pisos=2, muro='R_cal_barro', mad='n', pat='reja', teja='teja2', techo='pico', alto=7.2, flores=.5, flor='flor_a', escalera=-1),
        ventanuca=dict(w=4.4, d=8.5, tipo='casa', pisos=3, muro='R_cal_blanco', mad='r', pat='x', teja='teja1', n=2, ven=.8, alto=5.4, hp=2.45, sale=(.35, .35, .35)),
        marinero=dict(w=6.8, tipo='casa', pisos=2, muro='R_tabla_z', mad='g', pat='v', teja='teja3', techo='lado', postigo='R_pinta_b', nbuh=1, wbuh=2., alto=5.6),
        organista=dict(w=10.0, tipo='porton', pisos=2, muro='R_cal_crema', mad='c', pat='rombo', techo='cruzado', teja='teja4', alto=6.4, mirador=3, n=4, hiedra=7.),
        costurera=dict(w=5.8, tipo='casa', pisos=2, muro=['R_cal_cielo', 'R_cal_crema'], mad='n', pat='arco', teja='teja5', techo='pico', alto=6.8, postigo='R_pinta_z', flores=.9, flor='flor_m'),
        notario=dict(w=8.8, tipo='dos', pisos=3, muro='R_cal_crema', mad='n', pat='x', techo='lado', teja='teja2', alto=5.8, nbuh=2, sale=(.4, .3, .3), base='R_sillar'),
        pajarera=dict(w=6.0, tipo='casa', pisos=2, muro='R_cal_limon', mad='v', pat='rombo', techo='pico', teja='teja1', alto=7.6, mirador=1, n=3, postigo=None, chim=(-.3,)),
        gemela=dict(w=7.4, tipo='casa', pisos=2, muro='R_cal_barro', mad='g', pat='x', techo='cruzado', frontis=.6, teja='teja3', alto=6.),
        parra=dict(w=8.6, tipo='portal', pisos=1, hb=3., muro='R_cal_blanco', mad='c', pat='v', techo='lado', teja='teja5', alto=5.6, nbuh=2, hiedra=5.5, flores=.7),
        capitan=dict(w=7.2, tipo='casa', pisos=3, muro=['R_ladrillo', 'R_cal_crema', 'R_cal_crema'], mad='n', pat='x', teja='teja2', techo='chaflan', sale=(.0, .5, .35), alto=6.4, base='R_piedra2'),
        lechera=dict(w=6.4, tipo='casa', pisos=1, hb=2.9, muro='R_cal_blanco', mad='n', pat='x', teja='teja4', alto=6.2, anexo=2.6, manexo='R_tabla_g', flores=.8),
        escribano=dict(w=5.4, tipo='casa', pisos=3, muro='R_cal_ocre', mad='c', pat='v', teja='teja3', techo='lado', alto=5., nbuh=1, sale=(.45, .3, .3), farol=True),
    ),
    # Chaparras de las orillas: un piso, techo enorme, cobertizos
    'baja': dict(
        cabana_paja=dict(w=8.2, d=8.5, tipo='casa', pisos=0, hb=2.6, base='R_cal_blanco', muro='R_cal_blanco', mad='n', teja='R_paja', techo='lado', alto=5.2, alero=.8, nbuh=2, k=1.8, postigo='R_pinta_z'),
        cabana_hongo=dict(w=6.4, d=8, tipo='casa', pisos=0, hb=2.5, base='R_piedra', muro='R_cal_crema', mad='c', teja='R_paja', techo='chaflan', alto=6., alero=.95, k=2.),
        granero=dict(w=9.4, d=12, tipo='porton', pisos=1, hb=3.4, hp=2.2, base='R_tabla_r', muro='R_tabla_r', mad='g', pat='v', teja='teja3', techo='mansarda', alto=5.4, sale=0., grua=True, chim=()),
        establo=dict(w=11.0, d=8, tipo='porton', pisos=0, hb=3.2, base='R_piedra2', muro='R_tabla_n', mad='c', teja='teja4', techo='lado', alto=4.8, nbuh=1, chim=(), anexo=-3.4),
        hortelano=dict(w=7.2, d=8.5, tipo='casa', pisos=0, hb=2.8, base='R_cal_ocre', muro='R_cal_ocre', mad='n', teja='teja5', techo='pico', alto=5.8, postigo='R_pinta_v', hiedra=3.),
        ladrillera=dict(w=8.6, d=9, tipo='casa', pisos=0, hb=3., base='R_ladrillo', muro='R_tabla_g', mad='g', teja='teja2', techo='chaflan', alto=6.2, chim=(.34, -.34), mchim='R_ladrillo'),
        lavandera=dict(w=6.8, d=8, tipo='casa', pisos=0, hb=2.7, base='R_cal_cielo', muro='R_cal_cielo', mad='g', teja='teja1', techo='lado', alto=4.6, nbuh=1, postigo='R_pinta_b', anexo=2.4),
        panal=dict(w=7.6, d=9, tipo='portal', pisos=0, hb=3., base='R_cal_durazno', muro='R_cal_durazno', mad='c', teja='R_tejuela', techo='pico', alto=6.4, flores=.8),
        gallinero=dict(w=5.6, d=7, tipo='casa', pisos=0, hb=2.6, base='R_tabla_v', muro='R_tabla_v', mad='g', teja='teja4', techo='mansarda', alto=4.2),
    ),
    # Grandes, para esquinas y remates
    'grande': dict(
        posada=dict(w=13.4, d=12, tipo='porton', pisos=2, muro='R_cal_crema', mad='n', pat='x', techo='cruzado', teja='teja1', alto=7.2, frontis=.38, letrero='tarro', farol=True, flores=.6, base='R_piedra', chim=(.4, -.1)),
        gremio=dict(w=12.4, d=12, tipo='dos', pisos=3, muro=['R_sillar', 'R_cal_barro', 'R_cal_barro'], mad='n', pat='rombo', techo='pico', teja='teja2', alto=9.5, reloj='hastial', sale=(.0, .5, .4), base='R_sillar', chim=(.38, -.38)),
        caravana=dict(w=14.2, d=11, tipo='portal', pisos=2, muro='R_cal_ocre', mad='c', pat='arco', techo='lado', teja='teja5', nbuh=4, alto=6.6, flores=.5, chim=(.42, -.42)),
        bruja=dict(w=8.4, d=11, tipo='casa', pisos=3, muro='R_cal_vino', mad='n', pat='espina', techo='pico', teja='teja3', alto=9.6, k=2.6, torrecilla=1, rt=1.5, tt='teja3', sale=(.6, .5, .35), chim=(-.3,)),
    ),
}
SEM = 11
for g, recetas in CASAS.items():
    for nombre, e in recetas.items():
        SEM += 7
        C.modelo(nombre, lambda e=e, s=SEM: vieja(s, **e), grupo=g, cimiento=CIMIENTO)


MAS = {
    'vieja': dict(
        hojalatero=dict(w=6.6, tipo='tienda', pisos=2, muro='R_cal_crema', mad='g', pat='x', teja='R_tejuela', techo='pico', alto=7.8, base='R_cal_durazno', toldo=L2, letrero='llave', chim=(.32,)),
        partera=dict(w=7.6, tipo='casa', pisos=2, muro='R_cal_blanco', mad='g', pat='arco', teja='teja4', techo='cruzado', frontis_en=1, alto=6.2, base='R_cal_blanco', postigo='R_pinta_t', flores=.7, flor='flor_m'),
        maestro=dict(w=5.4, tipo='casa', pisos=2, muro='R_cal_durazno', mad='n', pat='reja', teja='teja2', techo='chaflan', alto=6.4, base='R_piedra2', farol=True),
        boticario_viejo=dict(w=8.0, tipo='portal', pisos=2, muro='R_cal_salvia', mad='n', pat='rombo', teja='teja1', techo='pico', alto=7.4, base='R_piedra2', sale=(.2, .4), letrero='luna'),
        musico=dict(w=6.2, tipo='casa', pisos=2, muro='R_ladrillo2', mad='c', pat='x', teja='teja3', techo='lado', alto=5.8, nbuh=1, wbuh=1.9, base='R_ladrillo2', hiedra=6.5),
        pintor=dict(w=7.0, tipo='dos', pisos=2, muro='R_cal_limon', mad='z', pat='x', teja='R_tejuela2', techo='mansarda', alto=5.2, base='R_cal_crema', banda=(1,), flores=.4),
        cochero=dict(w=8.8, tipo='porton', pisos=2, muro='R_cal_rosa', mad='c', pat='espina', teja='teja5', techo='pico', alto=8., base='R_ladrillo', buhardas=True),
        enana=dict(w=4.6, d=8, tipo='casa', pisos=1, hb=2.7, hp=2.3, muro='R_cal_cielo', mad='n', pat='x', teja='teja1', techo='pico', alto=5.6, k=2., base='R_piedra', n=2, ven=.85),
        soldado=dict(w=6.8, tipo='casa', pisos=3, muro=['R_piedra', 'R_cal_crema', 'R_cal_crema'], mad='n', pat='x', teja='teja3', techo='cruzado', alto=5.4, sale=(0., .55, .3), base='R_piedra', frontis=.7),
        gatos=dict(w=9.6, tipo='casa', pisos=1, hb=3., muro='R_cal_ocre', mad='g', pat='arco', teja='teja4', techo='lado', alto=6.4, nbuh=2, base='R_piedra', anexo=-2.6, escalera=None, flores=.6),
        tejedora=dict(w=5.8, tipo='casa', pisos=3, muro='R_cal_blanco', mad='c', pat='espina', teja='teja5', techo='pico', alto=5.8, base='R_cal_ocre', postigo='R_pinta_r', sale=(.35, .35, .35)),
        astronomo=dict(w=7.4, tipo='casa', pisos=3, muro='R_cal_cielo', mad='n', pat='rombo', teja='R_tejuela2', techo='lado', alto=5.6, nbuh=1, torrecilla=1, rt=1.6, tt='patina_t', mt='R_cal_crema', base='R_sillar'),
    ),
}
MAD['z'] = 'R_pinta_z'
for g, recetas in MAS.items():
    for nombre, e in recetas.items():
        SEM += 7
        C.modelo(nombre, lambda e=e, s=SEM: vieja(s, **e), grupo=g, cimiento=CIMIENTO)

def con_costados(P, letra, w, sem):
    """Las casas de tools/distritos.py traen los costados pelones: aquí se les abren ventanas"""
    if letra == 'r':
        # Base redonda que baja, para las lomas
        bajo = [v for v in P.v if v[2] < 1.]
        x0, x1, y0, y1 = min(v[0] for v in bajo), max(v[0] for v in bajo), min(v[1] for v in bajo), max(v[1] for v in bajo)
        R = min(x1 - x0, y1 - y0) / 2
        P.torno((x0 + x1) / 2, -(y0 + y1) / 2, [(R + .12, -3.), (R + .12, .12), (R - .3, .14)], 'L_piedra', 14)
        return P
    r = random.Random(sem)
    filas = {'a': ((1.7, 1.3), (5.2, 1.4), (8.2, 1.3)), 'p': ((1.4, 1.8), (5.2, 1.9), (8.6, 1.7)), 'n': ((1.4, 1.5), (5.2, 1.3)), 'm': ((1.4, 1.1), (4.6, 1.2), (7.4, 1.2))}[letra]
    marco = {'a': 'blanco', 'p': 'cantera_c', 'n': 'trim_a', 'm': 'madera_e'}[letra]
    for s in (-1, 1):
        Q = kit.Pieza()
        for z, h in filas:
            for u in (-3.3, 0, 3.3):
                if r.random() < .55:
                    vplana(Q, r, u, .95, z, z + h, .06, marco, (2, 3), .2, r.choice([None, 'R_pinta_v', 'R_pinta_n']))
            if letra in 'ap':
                palo(Q, (-5.6, z - .55), (5.6, z - .55), .05, .16, .05, marco)
        gira(P, Q, 90 * s, s * w / 2, -5.9)
    return P


# Los que se cuelan: angostas de colores, torres redondas, piedra y bodegas
for g, letra, casas in (('angosta', 'a', ((5, 203), (5.4, 211), (6, 219), (5.2, 228), (6.4, 236), (5.8, 247), (5, 252), (6.2, 261))), ('torre', 'r', ((4.6, 301), (5.4, 309), (5, 318), (6, 327))),
                        ('piedra', 'p', ((9.6, 402), (11, 411), (8.4, 423), (10.4, 431))), ('bodega', 'n', ((9.5, 503), (10.6, 514), (8.2, 522))), ('vieja', 'm', ((7.4, 604), (8.6, 613), (6.6, 625), (10, 633)))):
    for w, sem in casas:
        C.modelo(f'{g}_{sem}', lambda l=letra, w=w, s=sem: con_costados(ds.casa(l, w, s), l, w, s), grupo=g, cimiento=None if letra == 'r' else 'L_piedra')


# ---------------------------------------------------------------- lugares únicos
def pza():
    ds.activa('m')
    return kit.Pieza()


def cuadro(P, f, lados=(0, 90, 180, 270)):
    """Lo mismo en los cuatro lados: f(Q) dibuja el frente con el centro de la torre en (0, 0)"""
    for a in lados:
        Q = kit.Pieza()
        f(Q)
        gira(P, Q, a)


def esquinas(P, R, z0, z1, mat, paso=.8, sale=.07):
    for k in range(int((z1 - z0) / paso)):
        a = .95 if k % 2 else .6
        z = z0 + paso * k
        for sx in (-1, 1):
            for sy in (-1, 1):
                b = 1.55 - a
                P.caja(*sorted((sx * (R + sale), sx * (R - a))), *sorted((sy * (R + sale), sy * (R - b))), z, z + paso * .92, mat, sin='t')


def torre():
    """La Torre del Reloj: piedra abajo, un piso de madera que se asoma y aguja de cobre"""
    P, r = pza(), random.Random(3)
    P.caja(-5.4, 5.4, -5.4, 5.4, -1., .22, 'L_cantera')
    P.caja(-4.9, 4.9, -4.9, 4.9, .22, .44, 'L_cantera')
    P.tronco((-4.4, 4.4, -4.4, 4.4), .44, (-3.8, 3.8, -3.8, 3.8), 3.2, 'R_piedra')
    P.caja(-3.95, 3.95, -3.95, 3.95, 3.2, 3.55, 'L_cantera')
    R, h = 3.7, 25.
    P.caja(-R, R, -R, R, 3.5, h, 'R_sillar', sin='t')
    esquinas(P, R, 3.6, 15., 'L_cantera')

    def lado(Q):
        for z in (6.4, 10.4):
            Q.cara([(-.42, -(R + .03), z), (.42, -(R + .03), z), (.42, -(R + .03), z + 1.7), (0, -(R + .03), z + 2.4), (-.42, -(R + .03), z + 1.7)], 'sombra')
            if kit.NIVEL == 0:
                Q.rosca(0, .84, z + 1.7, R, .22, .1, 'L_cantera', 'ojiva', 8, zi=z)
        Q.caja(-R - .15, R + .15, R - .1, R + .18, 15., 15.45, 'L_cantera')
        # Recuadro azul con estrellas y la carátula encima
        Q.caja(-3.35, 3.35, R, R + .12, 16.1, 22.8, 'R_pinta_z')
        for s in (-1, 1):
            Q.caja(*sorted((s * 3.35, s * 3.7)), R, R + .3, 15.5, 23.2, 'L_cantera')
        Q.caja(-3.7, 3.7, R, R + .34, 23.2, 23.7, 'L_cantera')
        for sx in (-1, 1):
            for sz in (-1, 1):
                for a, b, e in ((2.75, 2.75, .32), (2.1, 3.0, .17), (3.0, 2.1, .17)):
                    x, z = sx * a, 19.45 + sz * b
                    Q.cara([(x + (e if k % 2 == 0 else e * .42) * math.cos(TAU * k / 8), -(R + .15), z + (e if k % 2 == 0 else e * .42) * math.sin(TAU * k / 8)) for k in range(8)], 'L_oro')
        caratula(Q, 0, 19.45, 2.7, R + .12, 'R_bronce', manos=None)
        # Piso de madera
        o = R + .85
        for k in range(7):
            u = -3.6 + 1.2 * k
            Q.tronco((u - .16, u + .16, R - .1, R + .1), h - 1.1, (u - .16, u + .16, R - .1, o - .05), h, 'madera_e')
        for z in (h + .12, h + 1.15, h + 2.9):
            palo(Q, (-o, z), (o, z), o, .26, .1, 'madera_e')
        n = 5
        for k in range(n + 1):
            u = min(o - .13, max(-o + .13, -o + 2 * o * k / n))
            palo(Q, (u, h), (u, h + 3.1), o, .24, .11, 'madera_e')
        for k in range(n):
            u0 = -o + 2 * o * k / n
            relleno(Q, r, 'x', u0 + .2, u0 + 2 * o / n - .2, h + .25, h + 1.05, o, 'madera_e')
            m = u0 + o / n
            Q.cara([(m - .52, -(o + .03), h + 1.3), (m + .52, -(o + .03), h + 1.3), (m + .52, -(o + .03), h + 2.75), (m - .52, -(o + .03), h + 2.75)], 'vidrio_luz' if k % 2 else 'vidrio')
            palo(Q, (m, h + 1.3), (m, h + 2.75), o + .03, .07, .04, 'madera_e')
            palo(Q, (m - .5, h + 2.05), (m + .5, h + 2.05), o + .03, .07, .04, 'madera_e')
        # Frontoncito en cada lado del techo
        z = h + 3.1
        Q.cara([(-1.5, -(o + .1), z), (1.5, -(o + .1), z), (0, -(o + .1), z + 2.7)], 'R_cal_crema')
        for s in (-1, 1):
            Q.cara([(0, -(o + .45), z + 2.95), (s * 1.9, -(o + .45), z - .3), (s * 1.9, -(o - 2.), z - .3), (0, -(o - 2.6), z + 2.95)], 'patina_t')
            palo(Q, (0, z + 2.75), (s * 1.75, z - .25), o + .42, .26, .08, 'madera_e')
        Q.cara([(.5 * math.cos(TAU * k / 10), -(o + .14), z + .95 + .5 * math.sin(TAU * k / 10)) for k in range(10)], 'vidrio_luz')
    cuadro(P, lado)
    o = R + .85
    P.caja(-o, o, -o, o, h, h + 3.1, 'R_cal_crema', sin='t')
    P.cara([(-o, -o, h), (o, -o, h), (o, o, h), (-o, o, h)], 'madera_e')
    z = h + 3.1
    P.tronco((-o - .7, o + .7, -o - .7, o + .7), z - .35, (-3., 3., -3., 3.), z + 2.6, 'patina_t')
    P.tronco((-3., 3., -3., 3.), z + 2.6, (-1.75, 1.75, -1.75, 1.75), z + 6.2, 'patina_t')
    for sx in (-1, 1):
        for sy in (-1, 1):
            x, y = sx * (o - .1), sy * (o - .1)
            P.torno(x, y, [(.2, z - 4.4), (.85, z - 3.1), (.85, z + 1.3), (1., z + 1.4)], 'R_cal_crema', 8)
            P.torno(x, y, [(1.2, z + 1.25), (.55, z + 3.2), (.03, z + 5.8)], 'patina_t', 8)
            P.torno(x, y, [(0, z + 5.7), (.17, z + 5.9), (0, z + 6.2)], 'L_oro', 6)
            t = math.atan2(sy, sx)
            for g in (-.8, .8):
                c, s = math.cos(t + g), math.sin(t + g)
                P.cara([(x + c * .87 - s * k * .22, -(y + s * .87 + c * k * .22), q) for k, q in ((-1, z - .6), (1, z - .6), (1, z + .7), (-1, z + .7))], 'sombra')
    # Campanario abierto
    q = z + 6.2
    P.caja(-1.95, 1.95, -1.95, 1.95, q, q + .3, 'madera_e')
    for sx in (-1, 1):
        for sy in (-1, 1):
            P.caja(sx * 1.6 - .17, sx * 1.6 + .17, sy * 1.6 - .17, sy * 1.6 + .17, q + .3, q + 3.4, 'madera_e')
    P.torno(0, 0, [(1.05, q + .9), (.92, q + 1.25), (.62, q + 1.9), (.5, q + 2.5), (.2, q + 2.75), (0, q + 2.8)], 'L_cobrizo', 16)
    P.caja(-1.6, 1.6, -.1, .1, q + 2.8, q + 3., 'madera_e')
    P.tronco((-2.35, 2.35, -2.35, 2.35), q + 3.3, (-1.1, 1.1, -1.1, 1.1), q + 5.2, 'patina_t')
    P.tronco((-1.1, 1.1, -1.1, 1.1), q + 5.2, (-.07, .07, -.07, .07), q + 12.5, 'patina_t')
    P.torno(0, 0, [(0, q + 12.3), (.38, q + 12.7), (0, q + 13.2)], 'L_oro', 10)
    P.torno(0, 0, [(.04, q + 13.), (.04, q + 15.)], 'fierro', 5)
    # Veleta de gallo
    P.cara([(-1.1, 0, q + 14.2), (.2, 0, q + 14.15), (1.2, 0, q + 14.2), (.8, 0, q + 14.7), (.35, 0, q + 14.75), (.0, 0, q + 15.4), (-.3, 0, q + 14.8), (-1., 0, q + 15.1)], 'L_oro')
    # Puerta con escalones
    P.vano(-1.5, 1.5, .44, 4.3, 4.35, 0, 1.7, .44, 2.3, 'R_piedra', 'R_puerta_r', .5, 'ojiva')
    P.rosca(0, 1.7, 2.3, 4.35, .3, .14, 'L_cantera', 'ojiva', 10, zi=.44)
    for s in (-1, 1):
        P.cara([(s * 1.5, -4.35, .44), (s * 1.5, -3.6, .44), (s * 1.5, -3.6, 4.3), (s * 1.5, -4.35, 4.3)], 'R_piedra')
        farol(P, s * 1.95, 2.5, 4.05, .5)
    P.cara([(-1.8, -4.7, 4.2), (1.8, -4.7, 4.2), (1.8, -3.6, 5.2), (-1.8, -3.6, 5.2)], 'patina_t')
    return P


def manecilla(L, an, cola=.22):
    """Manecilla suelta que gira en vivir(): apunta hacia arriba"""
    def arma():
        P = pza()
        ec.silueta(P, [(-an * .7, -L * cola), (an * .7, -L * cola), (an, 0), (an * .55, L * .62), (an * 1.7, L * .72), (0, L), (-an * 1.7, L * .72), (-an * .55, L * .62), (-an, 0)], -.02, .05, 'L_negro')
        P.torno(0, 0, [(0, 0), (.01, 0)], 'L_negro', 3)
        Q = kit.Pieza()
        Q.cara([(an * 1.7 * math.cos(TAU * k / 10), -.07, an * 1.7 * math.sin(TAU * k / 10)) for k in range(10)], 'R_bronce')
        gira(P, Q, 0)
        return P
    return arma


def tunel(P, W, d, a, alto_v, z1, base, o=0., uc=0.):
    """Paso abovedado que cruza la pieza de adelante hacia atrás: hueco de media anchura a, arranque alto_v"""
    n = 12 if kit.NIVEL == 0 else 6
    arc = [(uc - a * math.cos(math.pi * k / n), alto_v + a * math.sin(math.pi * k / n)) for k in range(n + 1)]
    for s in (-1, 1):
        e = s * W / 2
        x0, x1 = sorted((e, uc + s * a))
        for y in (-o, d):
            P.cara([(x0, y, 0), (x1, y, 0), (x1, y, z1), (x0, y, z1)], base)
        P.cara([(e, -o, 0), (e, d, 0), (e, d, z1), (e, -o, z1)], base)
        P.cara([(uc + s * a, -o, 0), (uc + s * a, d, 0), (uc + s * a, d, alto_v), (uc + s * a, -o, alto_v)], base)
    for (u0, q0), (u1, q1) in zip(arc, arc[1:]):
        for y in (-o, d):
            P.cara([(u0, y, q0), (u1, y, q1), (u1, y, z1), (u0, y, z1)], base)
        P.cara([(u0, -o, q0), (u1, -o, q1), (u1, d, q1), (u0, d, q0)], 'L_piedra')
    P.rosca(uc, 2 * a, alto_v, o, .42, .1, 'L_cantera', 'medio', 12, zi=0)
    Q = kit.Pieza()
    Q.rosca(-uc, 2 * a, alto_v, d, .42, .1, 'L_cantera', 'medio', 12, zi=0)
    gira(P, Q, 180)


def piso_doble(P, r, W, d, z, h, o, muro, mad, pat, n, marco=None, vent=None):
    """Un piso de madera igual de adornado por delante y por detrás"""
    P.caja(-W / 2, W / 2, -d - o, o, z, z + h, muro, sin='t')
    P.cara([(-W / 2, d + o, z), (W / 2, d + o, z), (W / 2, -o, z), (-W / 2, -o, z)], mad)
    a = W / n
    for ang, y in ((0, o), (180, -d - o)):
        Q = kit.Pieza()
        for q in (z + .1, z + .9, z + 2.25, z + h - .1):
            palo(Q, (-W / 2, q), (W / 2, q), 0, .19, .08, mad)
        for k in range(n + 1):
            u = min(W / 2 - .1, max(-W / 2 + .1, -W / 2 + a * k))
            palo(Q, (u, z), (u, z + h), 0, .2, .09, mad)
        for k in range(n):
            m = -W / 2 + a * (k + .5)
            vplana(Q, r, m, a * .55, z + .98, z + 2.15, 0, marco or mad, (2, 3), .4)
            relleno(Q, r, pat, m - a / 2 + .15, m + a / 2 - .15, z + .2, z + .82, 0, mad)
            if r.random() < .5:
                jardinera(Q, r, m, a * .55, z + 1.05, .08, r.choice(['flor_r', 'flor_m']))
        for k in range(round(W / .9) + 1):
            u = -W / 2 + .15 + (W - .3) * k / round(W / .9)
            Q.caja(u - .1, u + .1, -o - .1 if o else -.1, .1, z - .24, z, mad, sin='at')
        gira(P, Q, ang, 0, y)


def arco():
    """El Arco de la Cigüeña: una casa completa montada sobre el callejón"""
    P, r = pza(), random.Random(8)
    W, d, z = 14.6, 9., 6.9
    tunel(P, W, d, 3.75, 2.9, z, 'R_piedra')
    for s in (-1, 1):
        for zz in (1.4, 4.2):
            vplana(P, r, s * 5.6, .8, zz, zz + 1.2, 0, 'L_cantera', (2, 2), .4)
        farol(P, s * 4.6, 3.5, 0, .6)
    P.cara([(.55 * math.cos(TAU * k / 6), -.14, 6.3 + .4 * math.sin(TAU * k / 6)) for k in range(6)], 'L_oro')
    piso_doble(P, r, W, d, z, 2.75, .45, 'R_cal_crema', 'madera_e', 'x', 6)
    zz = z + 2.75
    L = d + .9
    pf = perfil_pico(L, zz, 6.6, .7, .8)
    Q = kit.Pieza()
    faldones(Q, pf, -.35, W + .35, 'teja1', 'madera_e', .35)
    hastial(Q, pf, zz, L, 0, 'R_cal_crema')
    palo(Q, (0, zz), (0, zz + 6), 0, .2, .08, 'madera_e'), palo(Q, (-3, zz + 2.2), (3, zz + 2.2), 0, .2, .08, 'madera_e')
    for u in (-1.3, 1.3):
        vplana(Q, r, u, .9, zz + .6, zz + 1.9, 0, 'madera_e', (2, 2), .4)
    gira(P, Q, -90, -W / 2, -d / 2)
    Q = kit.Pieza()
    hastial(Q, pf, zz, L, 0, 'R_cal_crema')
    palo(Q, (0, zz), (0, zz + 6), 0, .2, .08, 'madera_e'), palo(Q, (-3, zz + 2.2), (3, zz + 2.2), 0, .2, .08, 'madera_e')
    for u in (-1.3, 1.3):
        vplana(Q, r, u, .9, zz + .6, zz + 1.9, 0, 'madera_e', (2, 2), .4)
    gira(P, Q, 90, W / 2, -d / 2)
    # Un hastial grande al centro de cada cara, con reloj de un lado y ventanal del otro
    for ang, y in ((0, .45), (180, -d - .45)):
        Q = kit.Pieza()
        p2 = perfil_pico(5.6, zz, 5.2, .45, .82)
        faldones(Q, p2, -.95, 3.6, 'teja1', 'madera_e', 0)
        Q.caja(-2.8, 2.8, -1.5, .4, zz - .02, zz, 'madera_e', sin='t')
        hastial(Q, p2, zz, 5.6, .4, 'R_cal_crema')
        Q.cara([(-2.8, 0, zz), (2.8, 0, zz), (2.8, -.4, zz), (-2.8, -.4, zz)], 'madera_e')
        palo(Q, (-2.7, zz + .12), (2.7, zz + .12), .4, .22, .09, 'madera_e')
        if ang == 0:
            caratula(Q, 0, zz + 1.75, 1.1, .44)
        else:
            vplana(Q, r, 0, 1.8, zz + .7, zz + 2.2, .4, 'madera_e', (4, 3), 1)
        palo(Q, (-1.2, zz + 3.05), (1.2, zz + 3.05), .4, .16, .08, 'madera_e')
        gira(P, Q, ang, 0, y)
    for x in (-4.9, 4.6):
        ec.chimenea(P, x, d * .5, zz + 3, zz + 8.2 + (.9 if x < 0 else 0), 'piedra')
    # El nido y la cigüeña
    x, y, z = -4.9, -d * .5, zz + 9.75
    P.torno(x, y, [(.55, z - .1), (.95, z + .3), (.8, z + .42), (.3, z + .3)], 'R_paja', 9)
    P.torno(x, y, [(.02, z + .3), (.03, z + 1.)], 'R_pinta_r', 4)
    P.loft([[(x + a + q * .0, -y + w * math.cos(TAU * k / 6), z + zc + hh * math.sin(TAU * k / 6)) for k in range(6)] for a, w, hh, zc, q in ((-.6, .03, .03, 1.02, 0), (-.25, .2, .2, 1.1, 0), (.15, .22, .24, 1.2, 0), (.42, .08, .1, 1.42, 0), (.5, .06, .07, 1.8, 0), (.62, .09, .09, 1.98, 0), (.74, .02, .02, 1.96, 0))], 'R_huevo')
    P.cara([(x - .75, -y, z + .98), (x - .2, -y - .22, z + 1.12), (x - .2, -y + .22, z + 1.12)], 'L_negro')
    P.cara([(x + .7, -y, z + 1.99), (x + 1.2, -y, z + 1.85), (x + .7, -y, z + 1.93)], 'R_pinta_r')
    ds.enchueca(P, r, .8)
    return P


def puente_tablas():
    """Pasillo de madera cubierto que une dos casas por arriba del callejón"""
    P, r = pza(), random.Random(4)
    W, d, z, h = 10.6, 2.9, 4.9, 2.5
    P.caja(-W / 2, W / 2, -d, 0, z, z + h, 'R_tabla_n', sin='t')
    P.cara([(-W / 2, d, z), (W / 2, d, z), (W / 2, 0, z), (-W / 2, 0, z)], 'madera_e')
    for ang, y in ((0, 0), (180, -d)):
        Q = kit.Pieza()
        for q in (z + .1, z + .95, z + h - .1):
            palo(Q, (-W / 2, q), (W / 2, q), 0, .2, .08, 'madera_e')
        for k in range(7):
            u = -W / 2 + .1 + (W - .2) * k / 6
            palo(Q, (u, z), (u, z + h), 0, .18, .09, 'madera_e')
            if k < 6:
                m = u + (W - .2) / 12
                Q.cara([(m - .55, -.03, z + 1.08), (m + .55, -.03, z + 1.08), (m + .55, -.03, z + 2.25), (m - .55, -.03, z + 2.25)], 'vidrio_luz' if k in (1, 4) else 'vidrio')
                palo(Q, (m, z + 1.05), (m, z + 2.3), .03, .06, .04, 'madera_e'), palo(Q, (m - .55, z + 1.65), (m + .55, z + 1.65), .03, .06, .04, 'madera_e')
                if k in (1, 3, 4):
                    jardinera(Q, r, m, 1., z + 1.0, .08, 'flor_m')
        for s in (-1, 1):
            ec.viga(Q, (s * (W / 2 - .2), z - 2.1), (s * (W / 2 - 2.3), z), -.35, .26, .26, 'madera_e')
        gira(P, Q, ang, 0, y)
    for s in (-1, 1):
        P.caja(*sorted((s * W / 2, s * (W / 2 - .34))), -d, 0, 0, z, 'L_piedra')
    Q = kit.Pieza()
    pf = perfil_pico(d, z + h, 2.1, .45, .8)
    faldones(Q, pf, -.1, W + .1, 'teja4', 'madera_e', .25)
    gira(P, Q, -90, -W / 2, -d / 2)
    P.caja(-1., 1., -.02, .2, z - .95, z - .15, 'R_pinta_v')
    caratula(P, 0, z - .55, .36, .2, manos=(1.2, 2.9))
    return P


def taller():
    """El Taller del Relojero Mayor: la fachada es un reloj con sus engranes a la vista"""
    P, r = pza(), random.Random(12)
    W, d, hb = 16.4, 12., 4.1
    muro, mad = 'R_cal_crema', 'madera_e'
    P.caja(-W / 2, W / 2, -d, 0, 0, hb, 'R_sillar', sin='ft')
    for s in (-1, 1):
        for k in (0, 1):
            u0, u1 = sorted((s * (2.3 + 2.95 * k), s * (2.3 + 2.95 * (k + 1))))
            ec.ventana(P, r, u0, u1, 0, hb, 0, (u0 + u1) / 2, 2.3, .7, 2.35, 'R_sillar', 'R_pinta_z', (3, 3), 'medio', luz=.8, sill='L_cantera')
    P.vano(-2.3, 2.3, 0, hb, 0, 0, 2.2, 0, 2.3, 'R_sillar', 'R_puerta_z', .5, 'medio')
    P.rosca(0, 2.2, 2.3, 0, .3, .12, 'L_cantera', 'medio', 12, zi=0)
    P.caja(-1.7, 1.7, 0, .4, -.2, .15, 'L_cantera')
    P.caja(-W / 2 - .05, W / 2 + .05, 0, .16, hb - .25, hb, 'L_cantera')
    # Dos pisos a los lados y un cuerpo saliente al centro con la maquinaria
    z = hb
    for p, h in ((0, 3.), (1, 2.8)):
        o = .5 * (p + 1)
        P.caja(-W / 2, W / 2, -d, o, z, z + h, muro, sin='t')
        P.cara([(-W / 2, 0, z), (W / 2, 0, z), (W / 2, -o, z), (-W / 2, -o, z)], mad)
        for k in range(19):
            u = -W / 2 + .15 + (W - .3) * k / 18
            P.caja(u - .1, u + .1, o - .6, o + .12, z - .22, z, mad, sin='at')
        for q in (z + .1, z + .92, z + h - .55, z + h - .1):
            palo(P, (-W / 2, q), (W / 2, q), o, .2, .09, mad)
        for s in (-1, 1):
            for k in range(3):
                u0 = s * (3.1 + 1.7 * k)
                a, b = sorted((u0, u0 + s * 1.7))
                m = (a + b) / 2
                P.cara([(a + .15, -(o + .03), z + 1.), (b - .15, -(o + .03), z + 1.), (b - .15, -(o + .03), z + h - .62), (a + .15, -(o + .03), z + h - .62)], ec.vidrio(r, .5))
                for q in (.33, .5, .67):
                    palo(P, (a + 1.7 * q, z + 1.), (a + 1.7 * q, z + h - .62), o + .03, .05, .04, 'R_pinta_z')
                palo(P, (a + .1, z + 1.55), (b - .1, z + 1.55), o + .03, .05, .04, 'R_pinta_z')
                palo(P, (u0 + s * 1.65, z), (u0 + s * 1.65, z + h), o, .22, .1, mad)
                relleno(P, r, ('rombo', 'x')[p], a + .15, b - .15, z + .2, z + .82, o, mad)
        z += h
    zt = z
    # Cuerpo central
    w2, o = 6.2, 1.5
    P.caja(-w2 / 2, w2 / 2, 0, o, hb + .4, zt + 3.4, 'R_tabla_z', sin='t')
    P.cara([(-w2 / 2, 0, hb + .4), (w2 / 2, 0, hb + .4), (w2 / 2, -o, hb + .4), (-w2 / 2, -o, hb + .4)], mad)
    for s in (-1, 1):
        P.tronco((*sorted((s * 2.9, s * 2.5)), 0, .1), hb - 1., (*sorted((s * 2.9, s * 2.5)), 0, o - .1), hb + .4, mad)
        palo(P, (s * (w2 / 2 - .15), hb + .4), (s * (w2 / 2 - .15), zt + 3.4), o, .3, .12, mad)
    for q in (hb + .55, hb + 3.35, zt + 3.25):
        palo(P, (-w2 / 2, q), (w2 / 2, q), o, .3, .13, mad)
    # Nicho de los engranes: fondo oscuro; los que giran se ponen en vivir()
    P.cara([(-2.75, -(o + .02), hb + .75), (2.75, -(o + .02), hb + .75), (2.75, -(o + .02), hb + 3.15), (-2.75, -(o + .02), hb + 3.15)], 'sombra')
    engrane(P, 2.15, hb + 2.65, .42, o + .03, 'L_cobrizo', 9), engrane(P, -2.3, hb + 1.2, .36, o + .03, 'R_bronce', 8), engrane(P, .2, hb + 1.15, .32, o + .02, 'R_bronce', 8)
    zc = hb + 6.45
    caratula(P, 0, zc, 2.65, o + .03, 'R_bronce', manos=None)
    for s in (-1, 1):
        for q in (-2.45, 2.45):
            P.cara([(s * 2.6 + .3 * math.cos(TAU * k / 8), -(o + .05), zc + q + .3 * math.sin(TAU * k / 8)) for k in range(8)], 'L_oro')
    zt2 = zt + 3.4
    pf = perfil_pico(w2, zt2, 5.6, .6, .8)
    faldones(P, pf, -(o + .8), d * .5, 'teja3', mad, 0)
    P.caja(-w2 / 2, w2 / 2, -d * .45, 0, zt, zt2, muro, sin='t')
    hastial(P, pf, zt2, w2, o, 'R_tabla_z')
    vplana(P, r, 0, 1.5, zt2 + .7, zt2 + 2.1, o, 'R_pinta_b', (3, 3), 1)
    palo(P, (-1.7, zt2 + 2.45), (1.7, zt2 + 2.45), o, .18, .09, mad), palo(P, (0, zt2 + 2.45), (0, zt2 + 5), o, .18, .09, mad)
    # Techo largo con buhardillas
    o, L = 1., d + 1.
    pf = perfil_pico(L, zt, 6.2, .55, .8)
    for ang, u in ((-90, -W / 2), (90, W / 2)):
        Q = kit.Pieza()
        if ang < 0:
            faldones(Q, pf, -.35, W + .35, 'teja3', mad, .25)
        hastial(Q, pf, zt, L, 0, muro)
        palo(Q, (0, zt), (0, zt + 5.7), 0, .2, .08, mad), palo(Q, (-3.6, zt + 2.2), (3.6, zt + 2.2), 0, .2, .08, mad)
        for x in (-1.6, 1.6):
            vplana(Q, r, x, .95, zt + .5, zt + 1.8, 0, mad, (2, 2), .4)
        gira(P, Q, ang, u, o - L / 2)
    for s in (-1, 1):
        buhardilla(P, r, s * 5.7, o - .8, zt + .55, 1.8, 1.4, muro, mad, 'teja3')
    costado(P, r, d + .5, [(hb, 3.), (hb + 3., 2.8)], muro, mad, 'x', 90, W / 2, .5 - (d + .5) / 2, .5)
    costado(P, r, d + .5, [(hb, 3.), (hb + 3., 2.8)], muro, mad, 'x', -90, -W / 2, .5 - (d + .5) / 2, .5)
    costado(P, r, W, [(hb, 3.), (hb + 3., 2.8)], muro, mad, 'v', 180, 0, -d, .5)
    for u in (-5.4, 5.9):
        ec.chimenea(P, u, d * .55, zt + 3, zt + 8.4 + u * .08, 'R_ladrillo')
    letrero(P, r, -W / 2 + .5, 2.9, 'reloj', 0, None)
    letrero(P, r, W / 2 - .5, 2.9, 'llave', 0, 'R_pinta_z')
    for s in (-1, 1):
        farol(P, s * 2.05, 2.55)
    return P


def suelto_engrane(R, mat, dientes):
    def arma():
        P = pza()
        engrane(P, 0, 0, R, 0, mat, dientes)
        return P
    return arma


def pendulo(L, R):
    """Péndulo que cuelga del origen hacia abajo"""
    def arma():
        P = pza()
        P.caja(-.05, .05, -.03, .03, -L, 0, 'R_bronce')
        for s, m in ((.04, 'L_oro'), (-.04, 'L_oro')):
            P.cara([(R * math.cos(TAU * k / 18), -s, -L + R * math.sin(TAU * k / 18)) for k in range(18)], m)
        P.cara([(R * .6 * math.cos(TAU * k / 14), -.06, -L + R * .6 * math.sin(TAU * k / 14)) for k in range(14)], 'R_bronce')
        return P
    return arma


def cucu():
    """La Casa del Cucú: una casa hecha como reloj de pared, con hojas talladas, péndulo y pesas"""
    P, r = pza(), random.Random(21)
    W, d, hb = 8.8, 9., 3.7
    mad, muro = 'madera_c', 'R_tabla_n'
    P.caja(-W / 2, W / 2, -d, 0, 0, hb, 'R_piedra', sin='ft')
    ec.puerta(P, -W / 2, -1.6, hb, 0, -3., 1.2, 2.1, 'R_piedra', 'R_puerta_v', 'medio', mad)
    P.cara([(-1.6, 0, 0), (1.6, 0, 0), (1.6, 0, hb), (-1.6, 0, hb)], 'R_piedra')
    ec.ventana(P, r, 1.6, W / 2, 0, hb, 0, 3., 1.5, .9, 2.4, 'R_piedra', 'R_pinta_v', (3, 3), 'bajo', luz=1, sill='L_cantera')
    # Caja del péndulo
    P.caja(-1.3, 1.3, 0, .1, .5, hb - .1, 'sombra')
    for s in (-1, 1):
        P.caja(*sorted((s * 1.3, s * 1.55)), 0, .45, .25, hb, mad)
    P.caja(-1.6, 1.6, 0, .5, .1, .4, mad)
    z, h, o = hb, 4.4, .6
    P.caja(-W / 2, W / 2, -d, o, z, z + h, muro, sin='t')
    P.cara([(-W / 2, 0, z), (W / 2, 0, z), (W / 2, -o, z), (-W / 2, -o, z)], mad)
    for q in (z + .15, z + h - .1):
        palo(P, (-W / 2, q), (W / 2, q), o, .3, .12, mad)
    for s in (-1, 1):
        palo(P, (s * (W / 2 - .15), z), (s * (W / 2 - .15), z + h), o, .3, .12, mad)
        vplana(P, r, s * 3.3, .9, z + 1.4, z + 2.8, o, 'R_pinta_v', (2, 3), .6)
        jardinera(P, r, s * 3.3, 1., z + 1.4, o + .08, 'flor_r')
    caratula(P, 0, z + 2.35, 1.75, o + .05, mad, manos=None)
    zt = z + h
    pf = perfil_pico(W, zt, 7., 1.15, .78)
    faldones(P, pf, -(o + 1.3), d + .4, 'R_tejuela', mad, .2)
    hastial(P, pf, zt, W, o, muro)
    Q = kit.Pieza()
    hastial(Q, pf, zt, W, 0, muro)
    gira(P, Q, 180, 0, -d)
    # Puertitas del pájaro y su repisa
    P.caja(-.62, .62, o, o + .05, zt + .75, zt + 2., 'sombra')
    for s in (-1, 1):
        P.cara([(s * .62, -(o + .05), zt + .75), (s * .62, -(o + .05), zt + 2.), (s * 1.05, -(o + .5), zt + 2.), (s * 1.05, -(o + .5), zt + .75)], 'R_puerta_v')
    P.caja(-.95, .95, o, o + .75, zt + .58, zt + .72, mad)
    palo(P, (-2.3, zt + 2.5), (2.3, zt + 2.5), o, .24, .12, mad)
    # Hojas talladas a lo largo del alero y una cabeza de venado de hojas en la punta
    def hoja(u, q, a, e):
        c, s = math.cos(a), math.sin(a)
        pts = [(0, 0), (.35, .22), (.6, .2), (.85, .34), (1.35, 0), (.85, -.34), (.6, -.2), (.35, -.22)]
        P.cara([(u + e * (x * c - y * s), -(o + 1.42), q + e * (x * s + y * c)) for x, y in pts], mad)
        P.cara([(u + e * (x * c - y * s) * 1., -(o + 1.44), q + e * (x * s + y * c)) for x, y in [(.1, .04), (1.1, 0), (.1, -.04)]], 'R_tabla_a')
    for s in (-1, 1):
        for k in range(6):
            t = .1 + .16 * k
            (ua, za), (ub, zb) = pf[0], pf[1]
            u, q = ua + (ub - ua) * t, za + (zb - za) * t
            hoja(s * u, q - .1, math.pi / 2 + (-s) * (.5 if k % 2 else 2.2), .8)
    hoja(0, pf[0][1] - .1, math.pi / 2, 1.3), hoja(0, pf[0][1] - .1, math.pi / 2 + .7, 1.05), hoja(0, pf[0][1] - .1, math.pi / 2 - .7, 1.05)
    # Pesas de piña con cadenas
    for u, q in ((-2., .95), (2., 1.7)):
        P.tubo([(u, -(o - .2), z), (u, -(o - .2), q + .9)], [.035] * 2, 'fierro', 4)
        P.torno(u, o - .2, [(.0, q - .1), (.2, q + .15), (.24, q + .45), (.12, q + .85), (0, q + .95)], 'madera_e', 8)
    costado(P, r, d + o, [(z, h)], muro, mad, 'x', 90, W / 2, o - (d + o) / 2, .6)
    costado(P, r, d + o, [(z, h)], muro, mad, 'x', -90, -W / 2, o - (d + o) / 2, .6)
    ec.chimenea(P, 2.2, d * .6, zt + 1, zt + 7.6, 'piedra')
    return P


def pajaro():
    P = pza()
    P.loft([[(w * math.cos(TAU * k / 8), -(y + 0), zz + hh * math.sin(TAU * k / 8)) for k in range(8)] for y, w, hh, zz in ((-.35, .03, .03, .5), (-.1, .2, .2, .45), (.2, .23, .25, .5), (.42, .16, .18, .72), (.55, .13, .13, .8), (.66, .03, .03, .8))], 'R_pinta_z')
    P.cara([(-.06, -.62, .82), (.06, -.62, .82), (0, -.9, .76)], 'L_oro')
    for s in (-1, 1):
        P.cara([(s * .22, 0, .55), (s * .24, -.25, .6), (s * .55, .25, .85)], 'R_pinta_t')
    P.caja(-.03, .03, -.9, .1, .22, .28, 'L_madera')
    return P


def iglesia():
    """San Destiempo: iglesia chica con la torre recostada y la aguja torcida como sacacorchos"""
    P, r = pza(), random.Random(9)
    W, d = 10.4, 19.
    h = 7.6
    base = 'R_piedra'
    P.caja(-W / 2, W / 2, -d, 0, 0, h, base, sin='ft')
    P.caja(-W / 2 - .2, W / 2 + .2, -d - .2, .2, -.4, .7, 'L_piedra')
    ec.puerta(P, -W / 2, 1.2, h, 0, -1.8, 1.9, 2.3, base, 'R_puerta_r', 'ojiva', 'L_cantera')
    P.cara([(1.2, 0, 0), (W / 2, 0, 0), (W / 2, 0, h), (1.2, 0, h)], base)
    pf = perfil_pico(W, h, 8.6, .55, .82)
    faldones(P, pf, -.35, d + .35, 'R_tejuela', 'madera_e', .5)
    hastial(P, pf, h, W, 0, base)
    Q = kit.Pieza()
    hastial(Q, pf, h, W, 0, base)
    gira(P, Q, 180, 0, -d)
    # Rosetón
    u, zc = -1.8, 7.3
    for R, m, s in ((1.45, 'L_cantera', .1), (1.15, 'R_pinta_z', .13)):
        P.cara([(u + R * math.cos(TAU * k / 20), -s, zc + R * math.sin(TAU * k / 20)) for k in range(20)], m)
    for k in range(8):
        t = TAU * k / 8
        ec.viga(P, (u, zc), (u + 1.12 * math.cos(t), zc + 1.12 * math.sin(t)), .13, .07, .05, 'L_cantera')
        P.cara([(u + .72 * math.cos(t + .39) + .24 * math.cos(TAU * q / 7), -.15, zc + .72 * math.sin(t + .39) + .24 * math.sin(TAU * q / 7)) for q in range(7)], ('R_pinta_r', 'vidrio_luz', 'R_pinta_a', 'R_pinta_t')[k % 4])
    # Ventanas y contrafuertes a los lados
    for ang, uu in ((90, W / 2), (-90, -W / 2)):
        Q = kit.Pieza()
        for k in range(4):
            m = -d / 2 + d * (k + .5) / 4
            Q.cara([(m - .6, -.04, 2.2), (m + .6, -.04, 2.2), (m + .6, -.04, 4.8), (m, -.04, 5.9), (m - .6, -.04, 4.8)], ('R_pinta_z', 'vidrio_luz', 'R_pinta_t', 'vidrio_luz')[k])
            Q.rosca(m, 1.2, 4.8, 0, .22, .1, 'L_cantera', 'ojiva', 8, zi=2.2)
            palo(Q, (m, 2.2), (m, 5.8), .04, .08, .04, 'L_cantera')
            for q in (3.2, 4.2):
                palo(Q, (m - .6, q), (m + .6, q), .04, .06, .04, 'L_cantera')
        for k in range(5):
            m = -d / 2 + d * k / 4
            m = min(d / 2 - .4, max(-d / 2 + .4, m))
            Q.tronco((m - .4, m + .4, 0, 1.3), -.4, (m - .4, m + .4, 0, .75), 4.2, base)
            Q.tronco((m - .4, m + .4, 0, .75), 4.2, (m - .4, m + .4, 0, .1), 5.6, 'L_cantera')
        gira(P, Q, ang, uu, -d / 2)
    # Torre que se recuesta
    T = kit.Pieza()
    R, ht = 2.7, 17.5
    T.caja(-R, R, -R, R, 0, ht, base, sin='t')
    T.caja(-R - .25, R + .25, -R - .25, R + .25, -.4, 1., 'L_piedra')
    esquinas(T, R, 1., ht - 1, 'L_cantera', 1.)

    def lado(Q):
        Q.caja(-R - .12, R + .12, R - .1, R + .16, 11.6, 11.95, 'L_cantera')
        for s in (-.95, .95):
            Q.cara([(s - .55, -(R + .03), 12.6), (s + .55, -(R + .03), 12.6), (s + .55, -(R + .03), 14.9), (s, -(R + .03), 15.9), (s - .55, -(R + .03), 14.9)], 'sombra')
            Q.rosca(s, 1.1, 14.9, R, .2, .1, 'L_cantera', 'ojiva', 8, zi=12.6)
            for q in range(5):
                palo(Q, (s - .5, 12.9 + .45 * q), (s + .5, 12.9 + .45 * q), R + .03, .14, .05, 'madera_a')
        Q.cara([(-.35, -(R + .03), 4.6), (.35, -(R + .03), 4.6), (.35, -(R + .03), 6.2), (0, -(R + .03), 6.8), (-.35, -(R + .03), 6.2)], 'sombra')
    cuadro(T, lado)
    caratula(T, 0, 9.4, 1.35, R, 'L_cantera', manos=(2.9, 1.9))
    T.caja(-R - .3, R + .3, -R - .3, R + .3, ht, ht + .4, 'L_cantera')
    for sx in (-1, 1):
        for sy in (-1, 1):
            T.tronco((sx * (R - .05) - .35, sx * (R - .05) + .35, sy * (R - .05) - .35, sy * (R - .05) + .35), ht + .4, (sx * (R - .05) - .03, sx * (R - .05) + .03, sy * (R - .05) - .03, sy * (R - .05) + .03), ht + 3., 'L_cantera')
    n, m = 8, (16, 8, 6)[kit.NIVEL]
    anillos = []
    for k in range(m + 1):
        t = k / m
        q = (2.95 * (1 - t) ** .92 + .05) * (1.1 if k == 0 else 1)
        gi = 1.5 * t + math.pi / 8
        cx, cy = 1.5 * t * t, .5 * math.sin(t * 3)
        anillos.append([(cx + q * math.cos(gi + TAU * i / n), cy + q * math.sin(gi + TAU * i / n), ht + .4 + 17. * t) for i in range(n)])
    for a, b in zip(anillos, anillos[1:]):
        for i in range(n):
            j = (i + 1) % n
            L0 = 2.2
            T.cara([a[i], a[j], b[j], b[i]], 'R_tejuela2' if i % 2 else 'R_tejuela', uv=[(0, a[0][2]), (L0, a[0][2]), (L0, b[0][2]), (0, b[0][2])])
    tx, ty, tz = 1.5, .5 * math.sin(3), ht + 17.4
    T.torno(tx, -ty, [(0, tz - .2), (.28, tz + .1), (0, tz + .45)], 'L_oro', 8)
    T.caja(tx - .05, tx + .05, -ty - .05, -ty + .05, tz + .3, tz + 2., 'fierro'), T.caja(tx - .5, tx + .5, -ty - .05, -ty + .05, tz + 1.25, tz + 1.37, 'fierro')
    T.v = [(x + .062 * max(0, z), y - .012 * max(0, z), z - .062 * x * .6) for x, y, z in T.v]
    gira(P, T, 0, W / 2 + .7, -1.6)
    # Pórtico de madera
    for s in (-1, 1):
        P.caja(-1.8 + s * 1.7 - .14, -1.8 + s * 1.7 + .14, 1.7, 1.98, 0, 2.9, 'madera_e')
        farol(P, -1.8 + s * 1.7, 2.1, 1.95, .35)
    Q = kit.Pieza()
    p2 = perfil_pico(3.7, 2.9, 2.1, .35, .85)
    faldones(Q, p2, -2.2, 0, 'R_tejuela', 'madera_e', 0)
    gira(P, Q, 0, -1.8)
    return P


def pasaje():
    """Casa con un paso de carretas que da al patio escondido"""
    P, r = pza(), random.Random(17)
    W, d, z = 8.6, 9.5, 4.6
    tunel(P, W, d, 1.7, 2.3, z, 'R_piedra2', 0, 1.2)
    vplana(P, r, -2.6, 1.2, 1.1, 2.4, 0, 'madera_c', (3, 2), .5)
    farol(P, -.95, 2.7)
    letrero(P, r, 3.8, 3.4, 'luna')
    piso_doble(P, r, W, d, z, 2.7, .45, 'R_cal_salvia', 'madera_c', 'arco', 4)
    zz = z + 2.7
    pf = perfil_pico(W, zz, 7.6, .55, .78)
    faldones(P, pf, -1.05, d + 1., 'teja5', 'madera_c', .2)
    for ang, y in ((0, .45), (180, -d - .45)):
        Q = kit.Pieza()
        hastial(Q, pf, zz, W, 0, 'R_cal_salvia')
        palo(Q, (-3, zz + 2.2), (3, zz + 2.2), 0, .2, .08, 'madera_c'), palo(Q, (0, zz + 2.2), (0, zz + 6.8), 0, .2, .08, 'madera_c'), palo(Q, (-1.5, zz + 4.4), (1.5, zz + 4.4), 0, .2, .08, 'madera_c')
        for u in (-1.2, 1.2):
            vplana(Q, r, u, 1., zz + .7, zz + 2., 0, 'madera_c', (2, 2), .4)
        gira(P, Q, ang, 0, y)
    ec.chimenea(P, -2.4, d * .6, zz + 1, zz + 8, 'R_ladrillo')
    hiedra(P, r, W, 7., .3, 1, (-.7, 3.1, 4.3))
    ds.enchueca(P, r, .9)
    return P


def arbol_viejo():
    """El fresno del patio: tronco gordo y torcido, ramas largas y faroles colgados"""
    P, r = pza(), random.Random(31)
    eje = [(0, 0, -.3), (.1, .05, .7), (.35, -.05, 1.9), (.2, .15, 3.4), (.55, .1, 4.7)]
    P.tubo(eje, [1.15, .78, .62, .58, .5], 'tronco', 10)
    for k in range(6):
        a = TAU * k / 6 + .3
        P.tubo([(.0, .0, .5), (1.05 * math.cos(a), 1.05 * math.sin(a), .1), (1.7 * math.cos(a + .2), 1.7 * math.sin(a + .2), -.25)], [.5, .3, .08], 'tronco', 6)
    puntas = []
    for k in range(7):
        a = TAU * k / 7 + r.uniform(-.3, .3)
        L, z1 = r.uniform(4.2, 6.6), r.uniform(6., 8.6)
        q = (.4 + L * math.cos(a), L * math.sin(a), z1)
        P.tubo([(.45, .1, 4.3), (.4 + L * .45 * math.cos(a), L * .45 * math.sin(a), 5.2 + r.uniform(0, .8)), q], [.42, .27, .12], 'tronco', 6)
        puntas.append(q)
    for x, y, z in puntas + [(.4, 0, 9.8), (1.4, 1.2, 10.4), (-1., -.8, 10.1)]:
        for _ in range((7, 4, 2)[kit.NIVEL]):
            ec.bola(P, r, x + r.uniform(-1.5, 1.5), -y + r.uniform(-1.5, 1.5), z + r.uniform(-.7, 1.3), r.uniform(1.0, 1.7) * (1, 1.2, 1.5)[kit.NIVEL], r.choice(['hoja_v', 'hoja_o', 'hoja_o']), (8, 6, 5)[kit.NIVEL])
    for x, y, z in puntas[::2]:
        P.tubo([(x * .7, y * .7, z - .7), (x * .7, y * .7, z - 2.6)], [.012] * 2, 'fierro', 4)
        P.tronco((x * .7 - .1, x * .7 + .1, -y * .7 - .1, -y * .7 + .1), z - 3., (x * .7 - .16, x * .7 + .16, -y * .7 - .16, -y * .7 + .16), z - 2.6, 'R_farol')
    # Banca que le da la vuelta
    P.torno(.1, 0, [(1.75, .0), (1.75, .42), (2.5, .42), (2.5, .5), (1.65, .5)], 'L_madera', 10)
    for k in range(10):
        a = TAU * k / 10
        x, y = .1 + 2.35 * math.cos(a), 2.35 * math.sin(a)
        P.caja(x - .06, x + .06, y - .06, y + .06, 0, .43, 'L_madera')
    return P


def fuente_horas():
    """Fuente de las Doce Horas: pila de doce lados con una esfera de aros arriba"""
    P, r = pza(), random.Random(2)
    P.torno(0, 0, [(4.6, -.4), (4.6, .15), (3.9, .15)], 'L_cantera', 12)
    P.torno(0, 0, [(3.7, .15), (3.55, .85), (3.75, .95), (3.2, .95), (3.15, .45)], 'R_sillar', 12)
    P.torno(0, 0, [(3.2, .74), (0, .74)], 'agua', 12)
    P.torno(0, 0, [(1.1, .5), (.95, 1.5), (.6, 1.8), (.5, 2.6), (.75, 2.75), (.75, 2.95), (.35, 3.1), (.2, 3.6)], 'L_cantera', 12)
    for k in range(12):
        a = TAU * k / 12
        c, s = math.cos(a), math.sin(a)
        P.caja(3.47 * c - .2, 3.47 * c + .2, 3.47 * s - .2, 3.47 * s + .2, .95, 1.22 if k % 3 else 1.6, 'L_cantera')
        P.tubo([(.9 * c, -.9 * s, 1.35), (1.25 * c, -1.25 * s, 1.42)], [.05, .04], 'R_bronce', 5)
        P.tubo([(1.25 * c, -1.25 * s, 1.42), (1.7 * c, -1.7 * s, 1.3), (2.05 * c, -2.05 * s, .74)], [.03, .04, .06], 'agua', 4)
    zc, R = 4.75, 1.15
    P.torno(0, 0, [(.0, zc - .3), (.3, zc), (0, zc + .3)], 'L_oro', 12, liso=True)
    P.tubo([(-.55, 0, zc - 1.4), (.55, 0, zc + 1.4)], [.03, .03], 'R_bronce', 5)
    for t0, t1 in ((0, 0), (1.57, 0), (1.57, 1.57), (.45, .3), (1.1, .9)):
        n = 22 if kit.NIVEL == 0 else 10
        pts = []
        for k in range(n + 1):
            a = TAU * k / n
            x, y, z = R * math.cos(a), R * math.sin(a), 0
            y, z = y * math.cos(t0) - z * math.sin(t0), y * math.sin(t0) + z * math.cos(t0)
            x, y = x * math.cos(t1) - y * math.sin(t1), x * math.sin(t1) + y * math.cos(t1)
            pts.append((x, y, zc + z))
        P.tubo(pts, [.045] * (n + 1), 'R_bronce', 5)
    return P


def gnomon():
    """Reloj de sol: una hoja de piedra y doce mojones en el piso"""
    P = pza()
    P.torno(0, 0, [(5.4, -.5), (5.4, .16), (4.9, .16), (4.9, .3), (0, .3)], 'L_cantera', 24)
    P.torno(0, 0, [(3.6, .32), (0, .32)], 'R_losa', 24)
    # La hoja sube hacia -Y (el frente) y mira al norte
    pts = [(-3.2, .3), (2.6, .3), (2.6, 1.), (2.1, 4.4), (1.75, 4.5)]
    Q = kit.Pieza()
    ec.silueta(Q, pts, -.17, .17, 'R_sillar', 'R_bronce')
    gira(P, Q, 90)
    for k in range(13):
        a = math.pi * k / 12
        x, y = 4.35 * math.cos(a), -4.35 * math.sin(a)
        g = .3 if k % 3 == 0 else .19
        P.tronco((x - g, x + g, y - g, y + g), .3, (x - g * .7, x + g * .7, y - g * .7, y + g * .7), .95 if k % 3 == 0 else .62, 'R_piedra2')
        ec.viga(P, (0, 0), (0, .01), 0, .01, .01, 'fierro')
        P.cara([(x * .25 - .04 * math.sin(a), -y * .25 - .04 * math.cos(a), .335), (x * .9 - .04 * math.sin(a), -y * .9 - .04 * math.cos(a), .335), (x * .9 + .04 * math.sin(a), -y * .9 + .04 * math.cos(a), .335), (x * .25 + .04 * math.sin(a), -y * .25 + .04 * math.cos(a), .335)], 'R_bronce')
    return P


def pozo():
    P, r = pza(), random.Random(6)
    P.torno(0, 0, [(1.9, -.4), (1.9, .16), (1.3, .16)], 'L_cantera', 10)
    P.torno(0, 0, [(1.25, .1), (1.2, .95), (1.32, 1.), (1.32, 1.12), (.95, 1.12), (.95, .3)], 'R_piedra', 14)
    P.torno(0, 0, [(.95, .5), (0, .5)], 'sombra', 10)
    for s in (-1, 1):
        P.caja(s * 1.12 - .1, s * 1.12 + .1, -.1, .1, 1., 3.1, 'madera_e')
        ec.viga(P, (s * 1.1, 2.4), (s * .5, 3.05), -.06, .12, .12, 'madera_e')
    P.tubo([(-1.15, 0, 2.35), (1.45, 0, 2.35)], [.11, .11], 'L_madera', 7)
    P.tubo([(.1, 0, 2.35), (.1, 0, 1.35)], [.02, .02], 'R_paja', 4)
    P.torno(.1, 0, [(.14, 1.02), (.2, 1.36)], 'L_madera', 8)
    Q = kit.Pieza()
    faldones(Q, perfil_pico(2.6, 3.05, 1.7, .3, .8), -1.6, 1.6, 'R_tejuela', 'madera_e', .08)
    gira(P, Q, 90)
    return P


def lavadero():
    """Lavadero techado de la Media Luna"""
    P, r = pza(), random.Random(14)
    P.caja(-5.2, 5.2, -2.8, 2.8, -.5, .14, 'R_losa')
    P.caja(-4.2, 4.2, -.9, .9, .1, .85, 'R_piedra2')
    P.cara([(-3.95, -.65, .87), (3.95, -.65, .87), (3.95, .65, .87), (-3.95, .65, .87)], 'agua')
    for s in (-1, 1):
        for k in range(5):
            u = -3.4 + 1.7 * k
            P.tronco((u - .5, u + .5, *sorted((s * 1.35, s * .72))), .85, (u - .5, u + .5, *sorted((s * 1.2, s * .7))), 1.02 if s < 0 else 1.0, 'L_cantera')
        for u in (-4.9, -1.65, 1.65, 4.9):
            P.caja(u - .13, u + .13, s * 2.45 - .13, s * 2.45 + .13, 0, 2.9, 'madera_a')
            for q in (-1, 1):
                if abs(u + q * .8) < 4.9:
                    ec.viga(P, (u, 2.1), (u + q * .75, 2.85), s * 2.45 - .06, .12, .12, 'madera_a')
        P.caja(-5.1, 5.1, s * 2.45 - .13, s * 2.45 + .13, 2.8, 3.05, 'madera_a')
    Q = kit.Pieza()
    pf = perfil_pico(5., 3.05, 2.4, .5, .8)
    faldones(Q, pf, -.4, 10.6, 'teja5', 'madera_a', .2)
    hastial(Q, pf, 3.05, 5., -.1, 'R_tabla_g')
    gira(P, Q, -90, -5.1)
    Q = kit.Pieza()
    hastial(Q, pf, 3.05, 5., -.1, 'R_tabla_g')
    gira(P, Q, 90, 5.1)
    for k in range(7):
        u = -4.4 + 1.3 * k
        P.cara([(u, -2.45, 2.75), (u + r.uniform(.6, 1.), -2.45, 2.75), (u + .8, -2.47, 2.75 - r.uniform(.8, 1.3)), (u, -2.47, 2.75 - r.uniform(.8, 1.3))], r.choice(['T1', 'T2', 'T2', 'T5', 'T4']))
    for u, o in ((-4.6, 1.8), (3.9, -1.9), (4.6, 1.7)):
        P.torno(u, o, [(.24, .14), (.38, .5), (.34, .5), (.3, .4), (0, .4)], 'R_paja', 9)
    return P


def garita():
    """Caseta de los guardias de la puerta"""
    P, r = pza(), random.Random(5)
    P.torno(0, 0, [(2.2, -.4), (2.1, .5), (1.85, .6), (1.8, 4.2), (2.15, 4.7), (2.15, 5.5)], 'R_piedra', 12)
    P.torno(0, 0, [(2.65, 5.3), (1.4, 7.2), (.05, 10.2)], 'teja2', 12)
    P.torno(0, 0, [(0, 10.1), (.16, 10.3), (0, 10.6)], 'L_oro', 6)
    Q = kit.Pieza()
    Q.vano(-.75, .75, 0, 2.7, 1.95, 0, .95, 0, 1.8, 'L_cantera', 'R_puerta_n', .25, 'medio')
    for s in (-1, 1):
        Q.cara([(s * .75, -1.95, 0), (s * .75, -1.5, 0), (s * .75, -1.5, 2.7), (s * .75, -1.95, 2.7)], 'L_cantera')
    Q.caja(-.75, .75, 1.4, 1.95, 2.7, 2.8, 'L_cantera')
    farol(Q, 1.2, 2.6, 1.5, .5)
    gira(P, Q, 0)
    for a in (70, 180, 290):
        Q = kit.Pieza()
        vplana(Q, r, 0, .6, 2.2, 3.3, 1.85, 'L_cantera', (2, 2), .6)
        gira(P, Q, a)
    return P


def escalinata():
    """Las Doce y Media: veinticuatro escalones con un descanso, para subir al cerrito"""
    P = pza()
    n, alto, paso = 24, 5.2 / 24, .4
    o, w = 0., 2.6
    for i in range(n):
        z = 5.2 - alto * i
        a = w + .035 * i
        largo = paso if i != 12 else 2.2
        P.caja(-a, a, o, o + largo, -2.2, z - alto, 'L_cantera', 'R_losa', sin='a')
        o += largo
    for s in (-1, 1):
        # Pretiles escalonados con macetones
        o = -.6
        for i0, i1, ex in ((0, 6, .6), (6, 12, 0), (12, 13, 1.8), (13, 19, 0), (19, 24, .3)):
            L = (i1 - i0) * paso + ex
            zt = 5.2 - alto * i0 + .75
            u0, u1 = sorted((s * (w + .03 * i1), s * (w + .03 * i1 + .55)))
            P.caja(u0, u1, o, o + L, -1.6, zt, 'R_piedra')
            P.caja(u0 - .06, u1 + .06, o - .03, o + L + .05, zt, zt + .14, 'L_cantera')
            o += L
        u = s * (w + .03 * 24 + .27)
        P.torno(u, o - .5, [(.2, 2.05), (.42, 2.5), (.46, 2.55), (.3, 2.5), (0, 2.5)], 'barro', 10)
        r = random.Random(4)
        for k in range(4):
            ec.bola(P, r, u + r.uniform(-.2, .2), o - .5 + r.uniform(-.2, .2), 2.75, .33, ('flor_m', 'verde', 'flor_r', 'verde')[k], 6)
    return P


# ---------------------------------------------------------------- mercadito y muebles
def lona(P, w, o0, z0, o1, z1, a, b, fleco=.24):
    n = 8
    for k in range(n):
        x0, x1 = -w / 2 + w * k / n, -w / 2 + w * (k + 1) / n
        m = a if k % 2 else b
        P.cara([(x0, -o0, z0), (x1, -o0, z0), (x1, -o1, z1), (x0, -o1, z1)], m)
        P.cara([(x0, -o1, z1), (x1, -o1, z1), (x1, -o1 - .02, z1 - fleco), ((x0 + x1) / 2, -o1 - .02, z1 - fleco - .1), (x0, -o1 - .02, z1 - fleco)], m)


def puesto(sem, w, tipo, a, b):
    """Puestos del mercadito; cada uno vende otra cosa y tiene otro techo"""
    def arma():
        P, r = pza(), random.Random(sem)
        mad = r.choice(['L_madera', 'madera_e', 'madera_a'])
        forma = sem % 3
        for x in (-w / 2, w / 2):
            for o in (-1., 1.):
                P.caja(x - .05, x + .05, o - .05, o + .05, 0, 2.35 if forma else (2.8 if o < 0 else 2.3), mad)
        if forma == 0:
            lona(P, w + .4, -1.15, 2.88, 1.45, 2.2, a, b)
        elif forma == 1:
            lona(P, w + .3, 0, 3.05, 1.35, 2.25, a, b), lona(P, w + .3, 0, 3.05, -1.35, 2.25, a, b)
            for s in (-1, 1):
                P.cara([(s * w / 2, -1., 2.35), (s * w / 2, 1., 2.35), (s * w / 2, 0, 3.)], b)
        else:
            for k in range(8):
                P.torno(0, 0, [(w * .72, 2.2), (w * .4, 2.55), (0, 3.4)], a if k % 2 else b, 1, TAU * k / 8, TAU * (k + 1) / 8)
        P.caja(-w / 2, w / 2, -.3, .85, .0, .84, mad)
        P.caja(-w / 2 - .06, w / 2 + .06, -.36, .92, .84, .9, 'L_madera')
        if tipo in ('fruta', 'verdura'):
            for k in range(5):
                x = -w / 2 + w * (k + .5) / 5
                q = r.choice(['F1', 'F2', 'F3', 'F4', 'F5'])
                P.tronco((x - w / 11, x + w / 11, -.2, .85), .9, (x - w / 10.4, x + w / 10.4, -.25, .9), 1.08, 'R_tabla_n')
                for _ in range(7):
                    ec.bola(P, r, x + r.uniform(-.15, .15), r.uniform(-.1, .75), 1.1 + r.uniform(0, .1), .13, q, 5)
        elif tipo == 'pan':
            for k in range(14):
                x, o = r.uniform(-w / 2 + .2, w / 2 - .2), r.uniform(-.2, .75)
                P.tubo([(x - .2, -o, 1.), (x, -o, 1.04), (x + .2, -o, 1.)], [.05, .1, .05], 'R_tabla_a', 6)
        elif tipo == 'reloj':
            for k in range(6):
                x = -w / 2 + .25 + (w - .5) * k / 5
                h = r.uniform(.4, .9)
                P.caja(x - .16, x + .16, .1, .34, .9, .9 + h, r.choice(['L_madera', 'madera_c', 'madera_e']))
                caratula(P, x, .9 + h - .18, .13, .34, manos=None, horas=False)
            for k in range(4):
                Q = kit.Pieza()
                caratula(Q, 0, 0, .22, 0, horas=False)
                gira(P, Q, 0, -w / 2 + .3 + (w - .6) * k / 3, -.9, 1.9)
        elif tipo == 'flores':
            for k in range(9):
                x = -w / 2 + .2 + (w - .4) * (k % 5) / 4
                o, z = (.55, .9) if k < 5 else (1.25, 0)
                P.torno(x, o, [(.12, z), (.18, z + .32)], r.choice(['barro', 'fierro', 'R_pinta_z']), 7)
                for q in range(3):
                    ec.bola(P, r, x + r.uniform(-.1, .1), o + r.uniform(-.1, .1), z + .45 + .1 * q, .17, r.choice(['flor_r', 'flor_m', 'flor_a', 'verde']), 6)
        elif tipo == 'telas':
            for k in range(8):
                x = -w / 2 + .2 + (w - .4) * k / 7
                P.tubo([(x, .2, 1. + .16 * (k % 2)), (x, -.8, 1. + .16 * (k % 2))], [.12, .12], ('T1', 'T3', 'T5', 'T4', 'T7', 'T6')[k % 6], 7)
            for k in range(4):
                x0 = -w / 2 + w * k / 4
                P.cara([(x0 + .06, 1., 2.2), (x0 + w / 4 - .06, 1., 2.2), (x0 + w / 4 - .06, 1., .95), (x0 + .06, 1., .85)], ('T5', 'T4', 'T1', 'T3')[k])
        elif tipo == 'barro':
            for k in range(12):
                x, o = -w / 2 + .2 + (w - .4) * (k % 6) / 5, .1 + .5 * (k // 6)
                e = r.uniform(.6, 1.)
                P.torno(x, o, [(.08 * e, .9), (.2 * e, .9 + .2 * e), (.1 * e, .9 + .42 * e), (.14 * e, .9 + .5 * e)], r.choice(['barro', 'barro', 'L_turquesa', 'T4']), 8)
        elif tipo == 'queso':
            for k in range(8):
                x, o = r.uniform(-w / 2 + .3, w / 2 - .3), r.uniform(0, .6)
                P.torno(x, o, [(.22, .9), (.22, 1.05), (0, 1.05)], r.choice(['F3', 'R_tabla_a', 'R_huevo']), 9)
        for k in range(r.randint(1, 3)):
            x = -w / 2 - .4 if k % 2 else w / 2 + .45
            if r.random() < .5:
                barril(P, x, .2 + .5 * k, .8)
            else:
                P.caja(x - .28, x + .28, -.1 + .5 * k, .4 + .5 * k, 0, .45, 'R_tabla_n')
        return P
    return arma


def mesas(sem, n, sombra):
    """Mesas de fonda con bancos y a veces sombrilla"""
    def arma():
        P, r = pza(), random.Random(sem)
        for i in range(n):
            x, y = (i - (n - 1) / 2) * 2.7, r.uniform(-.4, .4)
            if sem % 2:
                P.torno(x, y, [(.05, 0), (.05, .72), (.5, .73), (.5, .78), (0, .78)], 'L_madera', 10)
                for k in range(3):
                    a = TAU * k / 3 + r.uniform(0, 1)
                    P.torno(x + .85 * math.cos(a), y + .85 * math.sin(a), [(.16, 0), (.2, .44), (0, .45)], 'madera_a', 8)
            else:
                P.caja(x - .9, x + .9, y - .38, y + .38, .68, .76, 'L_madera')
                for s in (-1, 1):
                    P.caja(x + s * .7 - .06, x + s * .7 + .06, y - .3, y + .3, 0, .7, 'L_madera')
                    P.caja(x - .9, x + .9, y + s * .72 - .14, y + s * .72 + .14, .38, .45, 'madera_a')
                    for q in (-.7, .7):
                        P.caja(x + q - .05, x + q + .05, y + s * .72 - .1, y + s * .72 + .1, 0, .4, 'madera_a')
            for k in range(3):
                a = r.uniform(0, TAU)
                P.torno(x + .25 * math.cos(a), y + .2 * math.sin(a), [(.05, .77), (.06, .92), (0, .92)], r.choice(['R_huevo', 'R_pinta_a', 'barro']), 6)
            if sombra and i % 2 == 0:
                a, b = r.sample(['T1', 'T2', 'T3', 'T4', 'T5'], 2)
                P.torno(x, y, [(.03, .7), (.03, 2.5)], 'L_madera', 5)
                for k in range(8):
                    P.torno(x, y, [(1.5, 2.05), (0, 2.65)], a if k % 2 else b, 1, TAU * k / 8, TAU * (k + 1) / 8)
        return P
    return arma


def cuerda(sem, claro, z, ropa, dz=0.):
    """Banderines o ropa tendida de casa a casa"""
    def arma():
        P, r = pza(), random.Random(sem)
        P.cara([(-.2, .1, 0), (.2, .1, 0), (0, .1, 0)], 'fierro')
        ds.tendedero(P, (-claro / 2, 0, z - dz), (claro / 2, 0, z + dz), r, ropa)
        return P
    return arma


def carreta(sem):
    def arma():
        P, r = pza(), random.Random(sem)
        P.caja(-.75, .75, -1.3, 1.3, .75, .85, 'L_madera')
        for s in (-1, 1):
            P.tronco((*sorted((s * .75, s * .69)), -1.3, 1.3), .85, (*sorted((s * .95, s * .89)), -1.35, 1.35), 1.35, 'madera_a')
            Q = kit.Pieza()
            n = 14
            for k in range(n):
                a, b = TAU * k / n, TAU * (k + 1) / n
                Q.cara([(q * math.cos(t), .0, .62 + q * math.sin(t)) for q, t in ((.62, a), (.62, b), (.52, b), (.52, a))], 'madera_e')
                Q.cara([(.62 * math.cos(a), .04, .62 + .62 * math.sin(a)), (.62 * math.cos(b), .04, .62 + .62 * math.sin(b)), (.62 * math.cos(b), -.04, .62 + .62 * math.sin(b)), (.62 * math.cos(a), -.04, .62 + .62 * math.sin(a))], 'fierro')
            for k in range(4):
                a = math.pi * k / 4
                ec.viga(Q, (-.55 * math.cos(a), .62 - .55 * math.sin(a)), (.55 * math.cos(a), .62 + .55 * math.sin(a)), -.03, .06, .06, 'madera_e')
            gira(P, Q, 90, s * .92, -.3)
            P.tubo([(s * .5, -1.3, .8), (s * .42, -2.9, .35)], [.05, .04], 'L_madera', 5)
        for k in range(16):
            if sem % 2:
                ec.bola(P, r, r.uniform(-.6, .6), r.uniform(-1.1, 1.1), 1. + r.uniform(0, .35), .3, 'R_paja', 6)
            elif k < 6:
                x, o = -.36 + .72 * (k % 2), -.95 + .62 * (k // 2 % 3)
                P.torno(x, o, [(.24, .85), (.3, 1.1), (.3, 1.35), (.24, 1.6), (0, 1.6)], 'L_madera', 9)
        return P
    return arma


def reja_jardin(sem, w, alto=2.3):
    """Barda con portón de tablas, techito y enredadera"""
    def arma():
        P, r = pza(), random.Random(sem)
        base = ('R_piedra', 'R_ladrillo', 'R_cal_crema', 'R_piedra2')[sem % 4]
        a = .75
        for s in (-1, 1):
            P.caja(*sorted((s * w / 2, s * (a + .3))), -.35, 0, 0, alto, base)
            P.caja(*sorted((s * (w / 2 + .03), s * (a + .3))), -.42, .07, alto, alto + .14, 'L_cantera' if sem % 2 else 'teja5')
            P.caja(*sorted((s * a, s * (a + .32))), -.42, .07, 0, 2.5, 'L_cantera')
        P.caja(-a, a, -.2, -.12, 0, 2.2, ('R_puerta_v', 'R_puerta_z', 'R_puerta_r', 'R_puerta_n')[sem % 4])
        Q = kit.Pieza()
        faldones(Q, perfil_pico(1.1, 2.5, .75, .15, 1), -a - .5, a + .5, 'teja5', 'madera_e', 0)
        gira(P, Q, 90, 0, -.18)
        hiedra(P, r, w, alto + .2, .05)
        for _ in range(7):
            ec.bola(P, r, r.uniform(-w / 2 + .3, w / 2 - .3), -.75, alto + r.uniform(-.2, .35), r.uniform(.35, .6), r.choice(['verde', 'verde_o', 'flor_m']), 6)
        return P
    return arma


def arbolito(sem, tipo):
    """Árboles del barrio, cada uno distinto: redondo, abierto, alto, ciprés, frutal y mata"""
    def arma():
        P, r = pza(), random.Random(sem)
        N = kit.NIVEL
        lados = (7, 6, 5)[N]
        hoja, h = {'redondo': ('hoja_v', 6.4), 'abierto': ('hoja_c', 7.4), 'alto': ('hoja_o', 9.6), 'otono': ('hoja_oro', 6.8), 'cipres': ('hoja_o', 9.), 'frutal': ('hoja_c', 4.6), 'flor': ('hoja_rosa', 5.), 'mata': ('hoja_v', 1.9)}[tipo]
        h *= r.uniform(.88, 1.15)
        if tipo == 'cipres':
            P.torno(0, 0, [(.16, -.3), (.14, 1.2)], 'tronco', 5)
            n = (8, 5, 3)[N]
            P.torno(0, 0, [(.3, .6), (.72, 1.5), (.62, h * .45), (.34, h * .8), (.03, h * 1.02)], hoja, lados, liso=True)
            for k in range(n):
                t = (k + .5) / n
                ec.bola(P, r, r.uniform(-.1, .1), r.uniform(-.1, .1), .7 + (h - .7) * t, (1.15 - .85 * t) * (1, 1.2, 1.5)[N], hoja, lados)
            return P
        if tipo == 'mata':
            for k in range((5, 3, 1)[N]):
                a, q = r.uniform(0, TAU), .7 * math.sqrt(r.random())
                ec.bola(P, r, q * math.cos(a), q * math.sin(a), r.uniform(.35, .9), r.uniform(.5, .85) * (1, 1.3, 1.8)[N], hoja if r.random() < .8 else 'hoja_c', lados)
            return P
        x1, y1 = r.uniform(-.35, .35), r.uniform(-.35, .35)
        zt = h * r.uniform(.36, .46)
        P.tubo([(0, 0, -.3), (x1 * .3, y1 * .3, .5), (x1, y1, zt)], [.36, .24, .17], 'tronco', (6, 4, 3)[N])
        ancho = {'redondo': .3, 'abierto': .46, 'alto': .2, 'otono': .33, 'frutal': .34, 'flor': .34}[tipo] * h
        if N == 2:
            for k in range(2):
                ec.bola(P, r, x1 + (k - .5) * ancho * .7, -y1, h * (.66 + .1 * k), ancho * .95, hoja, 5)
            return P
        n = {'redondo': 5, 'abierto': 6, 'alto': 5, 'otono': 5, 'frutal': 4, 'flor': 4}[tipo]
        for k in range(n):
            a = TAU * k / n + r.uniform(-.4, .4)
            L, z = ancho * r.uniform(.6, 1.), h * r.uniform(.56, .78)
            q = (x1 + L * math.cos(a), y1 + L * math.sin(a), z)
            if N == 0:
                P.tubo([(x1, y1, zt - .1), ((x1 + q[0]) / 2, (y1 + q[1]) / 2, (zt + z) / 2 + .15), q], [.15, .1, .05], 'tronco', 4)
            for _ in range((2, 1)[N]):
                ec.bola(P, r, q[0] + r.uniform(-.6, .6), -q[1] + r.uniform(-.6, .6), z + r.uniform(-.2, .7), h * r.uniform(.14, .19) * (1, 1.25)[N], hoja if r.random() < .85 or tipo in ('flor', 'otono') else 'hoja_c', lados)
        for _ in range((3, 1)[N]):
            ec.bola(P, r, x1 + r.uniform(-.6, .6), -y1 + r.uniform(-.6, .6), h * r.uniform(.82, .92), h * r.uniform(.15, .2) * (1, 1.25)[N], hoja, lados)
        return P
    return arma


def maceta(sem):
    def arma():
        P, r = pza(), random.Random(sem)
        if sem % 3 == 0:
            P.caja(-.5, .5, -.24, .24, 0, .42, 'L_madera')
            for k in range(4):
                ec.bola(P, r, -.36 + .24 * k, 0, .55, .22, r.choice(['flor_r', 'flor_a', 'verde', 'flor_m']), 6)
        else:
            P.torno(0, 0, [(.2, 0), (.32, .42), (.36, .46), (.3, .44), (0, .42)], 'barro' if sem % 3 == 1 else 'R_piedra2', 9)
            for k in range(3):
                ec.bola(P, r, r.uniform(-.1, .1), r.uniform(-.1, .1), .62 + .18 * k, .3 - .05 * k, ('verde', 'verde', 'flor_r' if sem % 2 else 'verde_o')[k], 6)
        return P
    return arma


def banca():
    P = pza()
    for s in (-.75, .75):
        P.caja(s - .09, s + .09, -.22, .24, 0, .42, 'R_piedra2')
        P.caja(s - .05, s + .05, -.27, -.2, .42, .95, 'fierro')
    for o in (-.16, 0, .16):
        P.caja(-1., 1., o - .07, o + .07, .42, .48, 'L_madera')
    for z in (.62, .82):
        P.caja(-1., 1., -.26, -.21, z, z + .13, 'L_madera')
    return P


def lena():
    P, r = pza(), random.Random(3)
    for k in range(4):
        for i in range(7 - k):
            P.tubo([(-.9 + .3 * i + .15 * k, -.45, .14 + .24 * k), (-.9 + .3 * i + .15 * k, .45, .14 + .24 * k)], [.13, .13], r.choice(['tronco', 'L_madera', 'madera_d']), 6)
    return P


def huerto(sem):
    """Huerta chica con surcos, cerca de palos y un espantapájaros o una mata de frijol"""
    def arma():
        P, r = pza(), random.Random(sem)
        w, d = r.uniform(6, 8), r.uniform(5, 6.5)
        n = 4
        for k in range(n):
            o = -d + .7 + (d - 1.4) * k / (n - 1)
            P.tronco((-w / 2 + .5, w / 2 - .5, o - .42, o + .42), -.2, (-w / 2 + .6, w / 2 - .6, o - .3, o + .3), .2, 'R_puerta_n')
            m = r.choice(['verde', 'F4', 'verde_o', 'verde'])
            for q in range(7):
                ec.bola(P, r, -w / 2 + .9 + (w - 1.8) * q / 6, o, .33, r.uniform(.2, .33), m if r.random() < .8 else 'flor_a', 6)
        for u0, o0, u1, o1 in ((-w / 2, 0, -.8, 0), (.8, 0, w / 2, 0), (w / 2, 0, w / 2, -d), (w / 2, -d, -w / 2, -d), (-w / 2, -d, -w / 2, 0)):
            L = math.hypot(u1 - u0, o1 - o0)
            for z in (.45, .85):
                P.tubo([(u0, -o0, z), (u1, -o1, z)], [.04, .04], 'madera_a', 4)
            for q in range(int(L / 1.4) + 1):
                t = q / int(L / 1.4)
                u, o = u0 + (u1 - u0) * t, o0 + (o1 - o0) * t
                P.caja(u - .06, u + .06, o - .06, o + .06, -.4, 1.05, 'madera_a')
        if sem % 2:
            P.caja(-.05, .05, -d / 2 - .05, -d / 2 + .05, 0, 1.9, 'L_madera'), P.caja(-.7, .7, -d / 2 - .05, -d / 2 + .05, 1.35, 1.43, 'L_madera')
            P.tronco((-.4, .4, -d / 2 - .1, -d / 2 + .1), .7, (-.3, .3, -d / 2 - .1, -d / 2 + .1), 1.45, 'T5')
            ec.bola(P, r, 0, -d / 2, 1.72, .19, 'R_paja', 7)
            P.torno(0, -d / 2, [(.36, 1.83), (.17, 1.86), (.1, 2.12)], 'R_puerta_n', 8)
        return P
    return arma


def farola():
    """Farol de poste, dibujado una vez y repartido por las calles"""
    P = pza()
    P.torno(0, 0, [(.24, 0), (.24, .18), (.13, .3), (.09, 1.), (.06, 3.1), (.1, 3.2)], 'fierro', 8)
    P.caja(-.32, .32, -.02, .02, 2.85, 2.9, 'fierro')
    P.tronco((-.12, .12, -.12, .12), 3.2, (-.21, .21, -.21, .21), 3.7, 'R_farol')
    P.tronco((-.27, .27, -.27, .27), 3.7, (-.05, .05, -.05, .05), 3.98, 'fierro')
    return P


def molino():
    """El Molino de las Horas: torre de piedra con capucha de madera; las aspas giran en vivir()"""
    P, r = pza(), random.Random(19)
    P.torno(0, 0, [(5.6, -.6), (5.5, .5), (5.1, .55)], 'R_piedra2', 14)
    P.torno(0, 0, [(4.6, .4), (4.3, 4.2), (3.7, 8.6), (3.3, 12.2)], 'R_cal_blanco', 14)
    P.torno(0, 0, [(4.62, .4), (4.45, 2.6), (4.35, 2.7)], 'R_piedra', 14)
    # Balcón de madera alrededor
    P.torno(0, 0, [(4.0, 5.0), (5.6, 5.4), (5.6, 5.6), (3.9, 5.6)], 'madera', 14)
    P.torno(0, 0, [(5.55, 6.45), (5.55, 6.6), (5.42, 6.6)], 'madera', 14)
    for k in range(14):
        a = TAU * k / 14
        P.caja(5.48 * math.cos(a) - .06, 5.48 * math.cos(a) + .06, 5.48 * math.sin(a) - .06, 5.48 * math.sin(a) + .06, 5.6, 6.5, 'madera')
    for a, zz, R in ((0, 2.9, 4.42), (72, 3.6, 4.35), (150, 8.6, 3.72), (215, 3.2, 4.4), (290, 9., 3.68), (20, 9.4, 3.62)):
        Q = kit.Pieza()
        vplana(Q, r, 0, .8, zz, zz + 1.2, R, 'madera_e', (2, 2), .5)
        gira(P, Q, a)
    Q = kit.Pieza()
    Q.vano(-1., 1., 0, 3., 4.75, 0, 1.4, .3, 2., 'L_cantera', 'R_puerta_r', .3, 'medio')
    for s in (-1, 1):
        Q.cara([(s, -4.75, 0), (s, -4., 0), (s, -4., 3.), (s, -4.75, 3.)], 'L_cantera')
    Q.caja(-1., 1., 4., 4.75, 3., 3.12, 'L_cantera')
    Q.caja(-1.1, 1.1, 4.5, 6.2, -.3, .3, 'L_cantera')
    gira(P, Q, 30)
    P.torno(0, 0, [(3.6, 12.1), (3.75, 12.4), (3.5, 13.2), (2.6, 15.), (1.2, 16.3), (0, 16.7)], 'R_tejuela', 14)
    caratula(P, 0, 10.9, 1.05, 3.42)
    P.tubo([(0, -2.2, 13.6), (0, -5.05, 13.75)], [.32, .24], 'madera_e', 8)
    P.torno(0, 0, [(0, 16.6), (.2, 16.8), (0, 17.2)], 'L_oro', 6)
    for x, o in ((3.6, 5.4), (4.3, 4.6), (3.9, 6.1)):
        P.torno(x, o, [(.32, 0), (.42, .3), (.34, .7), (.1, .85)], 'T2', 7)
    return P


def aspas():
    """Cuatro aspas con sus velas; giran alrededor del origen"""
    P = pza()
    P.torno(0, 0, [(0, 0), (.01, 0)], 'fierro', 3)
    for k in range(4):
        Q = kit.Pieza()
        Q.caja(-.11, .11, -.08, .1, 0, 8.4, 'madera_e')
        for q in range(8):
            Q.caja(-.1, 1.75, -.02, .04, 1.4 + .95 * q, 1.47 + .95 * q, 'madera_e')
        Q.caja(1.68, 1.76, -.03, .05, 1.35, 8.1, 'madera_e')
        for q in range(4):
            Q.cara([(.1, -.06, 1.5 + 1.62 * q), (1.7, -.06, 1.5 + 1.62 * q), (1.7, -.1, 3.05 + 1.62 * q), (.1, -.1, 3.05 + 1.62 * q)], ('T2', 'T1')[(k + q) % 2])
        a = math.pi / 2 * k
        n = len(P.v)
        P.v += [(x * math.cos(a) - z * math.sin(a), y, x * math.sin(a) + z * math.cos(a)) for x, y, z in Q.v]
        P.f += [tuple(i + n for i in f) for f in Q.f]
        P.m += Q.m
        P.uv += Q.uv
        P.liso += Q.liso
    P.cara([(.5 * math.cos(TAU * k / 10), -.16, .5 * math.sin(TAU * k / 10)) for k in range(10)], 'R_bronce')
    return P


U = dict(grupo='unico', cimiento=None)
C.modelo('torre_reloj', torre, **U)
C.modelo('mano_minuto', manecilla(2.45, .1), choque=None, **U)
C.modelo('mano_hora', manecilla(1.6, .15), choque=None, **U)
C.modelo('arco_ciguena', arco, choque='malla', **U)
C.modelo('puente_tablas', puente_tablas, choque='malla', **U)
C.modelo('taller_mayor', taller, grupo='unico', cimiento=CIMIENTO)
C.modelo('engrane_a', suelto_engrane(1.02, 'R_bronce', 16), choque=None, **U)
C.modelo('engrane_b', suelto_engrane(.72, 'L_cobrizo', 12), choque=None, **U)
C.modelo('engrane_c', suelto_engrane(.86, 'L_oro', 14), choque=None, **U)
C.modelo('casa_cucu', cucu, grupo='unico', cimiento=CIMIENTO)
C.modelo('pendulo', pendulo(2.1, .42), choque=None, **U)
C.modelo('pajaro', pajaro, choque=None, **U)
C.modelo('iglesia', iglesia, choque='malla', grupo='unico', cimiento='L_piedra')
C.modelo('pasaje_patio', pasaje, choque='malla', **U)
C.modelo('arbol_viejo', arbol_viejo, choque=[(-.8, .9, -.8, .8, -.5, 5.)], **U)
C.modelo('fuente_horas', fuente_horas, **U)
C.modelo('gnomon', gnomon, choque='malla', **U)
C.modelo('pozo', pozo, **U)
C.modelo('lavadero', lavadero, choque=[(-4.2, 4.2, -.9, .9, -.5, .95)], **U)
C.modelo('garita', garita, **U)
C.modelo('molino', molino, **U)
C.modelo('aspas', aspas, choque=None, **U)
C.modelo('escalinata', escalinata, choque='malla', **U)
for i, (w, tipo, a, b) in enumerate(((3., 'fruta', 'T1', 'T2'), (2.4, 'reloj', 'T5', 'T2'), (2.7, 'flores', 'T3', 'T2'), (3.4, 'telas', 'T4', 'T7'), (2.5, 'pan', 'T2', 'T6'), (2.9, 'barro', 'T3', 'T4'), (2.6, 'queso', 'T1', 'T4'), (3.2, 'verdura', 'T3', 'T2'), (2.3, 'reloj', 'T7', 'T2'), (2.8, 'flores', 'T6', 'T2'))):
    C.modelo(f'puesto_{i}', puesto(40 + i, w, tipo, a, b), grupo='puesto', cimiento=None, choque=[(-w / 2, w / 2, -.4, .95, 0, 1.2)])
for i, (n, s) in enumerate(((2, True), (3, False), (2, False), (3, True), (1, True), (2, True))):
    C.modelo(f'mesas_{i}', mesas(61 + i, n, s), grupo='mesa', cimiento=None, choque=[(-1.35 * n + .4, 1.35 * n - .4, -.5, .5, 0, .8)])
for i, (c, z, ropa, dz) in enumerate(((8.4, 6.6, False, .3), (8.8, 7.4, True, -.2), (9.4, 6.2, False, -.4), (8.2, 6.9, True, .3), (12.5, 7.6, False, .2), (9., 7.8, False, .1), (13.5, 8.2, False, -.3), (8.6, 5.9, True, 0.))):
    C.modelo(f'cuerda_{i}', cuerda(71 + i, c, z, ropa, dz), grupo='cuerda', cimiento=None, choque=None)
for i in range(2):
    C.modelo(f'carreta_{i}', carreta(80 + i), grupo='mueble', cimiento=None)
for i, w in enumerate((6., 7.5, 5., 9.)):
    C.modelo(f'reja_{i}', reja_jardin(90 + i, w, (2.3, 2.1, 2.5, 1.9)[i]), grupo='reja', cimiento='L_piedra')
for i in range(3):
    C.modelo(f'huerto_{i}', huerto(101 + i), grupo='huerto', cimiento=None, choque=None)
for i, t in enumerate(('redondo', 'abierto', 'alto', 'redondo', 'otono', 'cipres', 'frutal', 'flor', 'abierto', 'redondo', 'alto', 'frutal', 'cipres', 'otono', 'redondo', 'abierto')):
    C.modelo(f'arbol_{i}', arbolito(120 + i * 3, t), grupo='arbol', cimiento=None, choque=[(-.3, .3, -.3, .3, -.5, 2.6)])
for i in range(8):
    C.modelo(f'mata_{i}', arbolito(180 + i, 'mata'), grupo='mata', cimiento=None, choque=None)
for i in range(3):
    C.modelo(f'maceta_{i}', maceta(200 + i), grupo='suelto', cimiento=None, choque=None)
C.modelo('banca', banca, grupo='suelto', cimiento=None, choque=None)
C.modelo('lena', lena, grupo='suelto', cimiento=None, choque=None)
C.modelo('farola', farola, grupo='farola', cimiento=None, choque=None)
C.guarda()
