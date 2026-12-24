"""Las Quintas y el Palacio: casonas sueltas de once familias, sus dependencias, jardines y el Palacio del Cobre.

Todo se ve por los cuatro lados, así que las paredes se arman con muros() (ventanas en cada cara) y cada casa trae
su terraza con cimiento. El frente queda hacia o+.
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kit
from kit import dm, ds, ec, material

TAU = math.tau
Liso = kit.Pieza.__bases__[0]
C = kit.Catalogo('quintas')
ds.activa('m')

# ---------------------------------------------------------------- materiales
for n, c, capa in (('crema', 'f0e2c4', 'cal'), ('ocre', 'dcae6a', 'cal'), ('rosa', 'dca491', 'cal'), ('terra', 'bf7256', 'cal'), ('blanco', 'f4f0e7', 'cal'), ('salvia', 'b3bfa3', 'cal'),
                   ('oxido', 'a9482f', 'cal'), ('anil', '3a648f', 'cal'), ('maiz', 'e3b859', 'cal'), ('perla', 'd8d6cc', 'cal'), ('cantera', 'cfc3ab', 'sillar'), ('cantera2', 'bda88b', 'sillar'),
                   ('rosada', 'cda593', 'sillar'), ('gris', 'aeb0aa', 'sillar'), ('campo', 'b3a88f', 'piedra'), ('campo2', 'a39c92', 'piedra'), ('ladrillo', 'a45a45', 'ladrillo'), ('ladrillo2', 'c08a66', 'ladrillo'),
                   ('tabla_b', 'ebe7da', 'rayado'), ('tabla_v', '6a8571', 'rayado'), ('tabla_a', '7b95a6', 'rayado'), ('tabla_r', '91433a', 'rayado'), ('tabla_o', 'cfa45f', 'rayado'), ('tabla_m', '8d6a48', 'rayado')):
    material('w_' + n, c, capa, .9, clase=kit.MURO)
for n, c, capa, rug, metal in (('teja', 'a95c40', 'teja', .85, 0), ('teja2', '8b4b3a', 'teja', .85, 0), ('teja3', '4d5359', 'teja', .7, 0), ('teja4', 'c48058', 'teja', .85, 0), ('teja5', '6b6f52', 'teja', .8, 0),
                               ('patina', '64998b', 'lamina', .5, .2), ('patina2', '7fab9b', 'lamina', .5, .2), ('cobre', 'b0643a', 'lamina', .4, .3), ('cobre2', '8e4f33', 'lamina', .45, .3),
                               ('trim', 'f3eee2', 'liso', .7, 0), ('trim2', 'cfc4ad', 'cal', .85, 0), ('piedra', 'aaa08d', 'piedra', .9, 0), ('sillar', 'c2b69d', 'sillar', .88, 0), ('madera', '7d5638', 'madera', .8, 0),
                               ('madera_o', '46332a', 'madera', .8, 0), ('madera_c', 'ab7e52', 'madera', .75, 0), ('verde', '2f5143', 'liso', .6, 0), ('azul', '2c5580', 'liso', .6, 0), ('rojo', '7f2d26', 'liso', .6, 0),
                               ('gris', '5d676b', 'liso', .6, 0), ('fierro', '1f2224', 'liso', .5, .4), ('oro', 'dcaa42', 'liso', .32, .6), ('concreto', 'c4c1b8', 'losa', .8, 0), ('losa', 'bcb3a1', 'losa', .85, 0),
                               ('losa2', 'c9a487', 'losa', .85, 0), ('barro', 'a8603d', 'liso', .85, 0), ('marmol', 'ece8de', 'cal', .5, 0), ('bronce', '4c6a5e', 'liso', .5, .3), ('tierra', '6b4f38', 'cal', 1., 0),
                               ('blanco', 'f1eee6', 'liso', .6, 0), ('paja', 'c7a868', 'rayado', .95, 0), ('arcilla', 'b86a48', 'cal', .95, 0)):
    material('q_' + n, c, capa, rug, metal)
material('q_agua', '2f8f98', clase=kit.AGUA, rug=.08)
material('q_agua_o', '24504c', clase=kit.AGUA, rug=.08)
material('q_chorro', 'd9eef0', rug=.2)
material('q_inv', 'a9c9c4', rug=.12, metal=.1, clase=kit.VIDRIO)
material('q_inv2', '86aeaa', rug=.12, metal=.1, clase=kit.VIDRIO)
material('q_cristal', '3f5a66', rug=.1, metal=.15, clase=kit.VIDRIO)
material('q_luz', 'f3d59c', rug=.3, clase=kit.LUZ)
material('q_lona', 'efe6d2', rug=.95, clase=kit.TELA)
material('q_bandera', 'b5683c', rug=.9, clase=kit.TELA)
for n, c in (('encino', '668c3e'), ('encino2', '7a9c4a'), ('encino3', '587d3c'), ('cipres', '4d7746'), ('cipres2', '5c8651'), ('alamo', '6b8a3e'), ('alamo2', '7f9a48'), ('olivo', '7f8d6a'), ('olivo2', '8f9c78'),
             ('pino', '55823f'), ('pino2', '648f43'), ('jaca', 'ab8cbf'), ('jaca2', 'c3a5d3'), ('magno', 'edc3cd'), ('magno2', 'e09bb0'), ('sauce', '86a04e'), ('sauce2', '74913f'), ('naranjo', '558a39'),
             ('seto', '5b8a44'), ('seto2', '6b9c4c'), ('seto3', '558240'), ('rosal', 'c23b4c'), ('rosal2', 'e58a94'), ('rosal3', 'f1e3c6'), ('lavanda', '7d6cae'), ('buga', 'b33a86'), ('amarilla', 'e2b43c'), ('otono', 'b8692f'), ('otono2', 'cf8b38'),
             ('vid', '6f963f'), ('hortensia', '7f95c9')):
    material('h_' + n, c, 'hojas', .85, clase=kit.HOJA)
material('q_naranja', 'e08a2a', rug=.6)

# Tipos de tronco
material('q_tronco', '5a4634', 'madera', .95)
material('q_tronco2', '8a8272', 'madera', .95)


# ---------------------------------------------------------------- herramientas
CAJAS = []


def choca(u0, u1, o0, o1, z0, z1):
    if kit.NIVEL == 0:
        CAJAS.append([round(float(k), 2) for k in (u0, u1, o0, o1, z0, z1)])


def une(P, Q, u=0., o=0., z=0., giro=0.):
    """Mete una pieza en otra, girada `giro` grados: 90 la voltea hacia u+"""
    c, s = [(1, 0), (0, 1), (-1, 0), (0, -1)][round(giro / 90) % 4] if giro % 90 == 0 else (math.cos(math.radians(giro)), math.sin(math.radians(giro)))
    n = len(P.v)
    P.v += [(c * x - s * y + u, s * x + c * y - o, w + z) for x, y, w in Q.v]
    P.f += [tuple(i + n for i in f) for f in Q.f]
    P.m += Q.m
    P.uv += Q.uv
    P.liso += Q.liso


def redondo(P, u, o, perfil, mat, n=(24, 16, 12), a0=0., a1=TAU, giro=0., liso=True):
    """Torno con los lados que se piden en cada nivel"""
    k = n[kit.NIVEL] if isinstance(n, tuple) else n
    Liso.torno(P, u, o, perfil, mat, k, a0, a1, giro, liso)


def domo(R, z, alto, n=7, r1=0.):
    """Perfil de media naranja que cierra en r1"""
    t1 = math.acos(r1 / R)
    n = n if kit.NIVEL < 2 else min(n, 4)
    return [(R * math.cos(t1 * k / n), z + alto * math.sin(t1 * k / n)) for k in range(n + 1)]


def quad(P, u0, u1, z0, z1, o, mat):
    P.cara([(u0, -o, z0), (u1, -o, z0), (u1, -o, z1), (u0, -o, z1)], mat)


ESTILO = dict(paso=3.2, w=1.2, zi=.95, zs=2.45, arco='recto', marco='q_trim', cruz=(2, 3), postigo=None, jamba=None, sill='q_trim2', luz=.12, hondo=.2)


def est(**k):
    return dict(ESTILO, **k)


def hueco(P, r, u0, u1, z0, z1, uc, w, zi, zs, muro, e, fondo=None, sill=True):
    """Paño con ventana o puerta. De lejos sólo pinta el hueco: el paño entero lo pone muros()"""
    arco, hondo = e['arco'], e['hondo']
    v = ec.vidrio(r, e['luz'])
    fondo = fondo or e.get('fondo') or v
    h = w / 2
    sube = {'recto': 0, 'medio': h, 'bajo': h * .35, 'ojiva': h * 1.73}[arco]
    if kit.NIVEL:
        p = [(uc - h, zi), (uc + h, zi), (uc + h, zs)]
        if sube:
            p += [(uc + h * .7, zs + sube * .7), (uc, zs + sube), (uc - h * .7, zs + sube * .7)] if kit.NIVEL == 1 else [(uc, zs + sube)]
        p.append((uc - h, zs))
        P.cara([(u, -.04, z) for u, z in p], fondo)
        if kit.NIVEL == 2:
            return
    else:
        P.vano(u0, u1, z0, z1, 0, uc, w, zi, zs, muro, fondo, hondo, arco)
        if fondo.startswith('vidrio') or fondo == 'q_cristal':
            of, g, m = -hondo + .05, .07, e['marco']
            quad(P, uc - h, uc - h + g, zi, zs, of, m), quad(P, uc + h - g, uc + h, zi, zs, of, m)
            quad(P, uc - h, uc + h, zi, zi + g, of, m), quad(P, uc - h, uc + h, zs - g, zs, of, m)
            for k in range(1, e['cruz'][0]):
                u = uc - h + w * k / e['cruz'][0]
                quad(P, u - .03, u + .03, zi, zs + sube * .93, of, m)
            for k in range(1, e['cruz'][1]):
                z = zi + (zs - zi) * k / e['cruz'][1]
                quad(P, uc - h, uc + h, z - .022, z + .022, of, m)
        if sill and e['sill']:
            P.caja(uc - h - .12, uc + h + .12, 0, .12, zi - .13, zi, e['sill'], sin='a')
    if e['jamba']:
        j = e['jamba']
        for s in (-1, 1):
            P.caja(*sorted((uc + s * h, uc + s * (h + .17))), 0, .06, zi, zs, j, sin='a')
        if arco == 'recto':
            P.caja(uc - h - .24, uc + h + .24, 0, .11, zs, zs + .24, j, sin='a')
        elif kit.NIVEL == 0:
            P.rosca(uc, w, zs, 0, .17, .07, j, 'ojiva' if arco == 'ojiva' else 'medio', 10)
    if e['postigo'] and sill and w < 1.7:
        for s in (-1, 1):
            P.caja(*sorted((uc + s * (h + .04), uc + s * (h + .04 + w * .46))), 0, .05, zi, zs, e['postigo'], sin='a')


def muros(P, r, u0, u1, o0, o1, z0, h, muro, e, lados='fdai', puertas=None, ciego='', n=None):
    """Cuatro paredes con sus ventanas. puertas: {lado: (lugar o None al centro, ancho, alto, hoja, arco)}; ciego: lados sin ventanas"""
    puertas = puertas or {}
    choca(u0, u1, o0, o1, z0, z0 + h)
    for lado in 'fdai':
        if lado not in lados:
            continue
        L = u1 - u0 if lado in 'fa' else o1 - o0
        q = dm.Pieza()
        k = max(1, round(L / e['paso'])) if not n or lado not in n else n[lado]
        if lado in puertas and puertas[lado][0] is None and k % 2 == 0:
            k += 1 if L / (k + 1) > e['w'] + .7 else -1
        a = L / k
        if kit.NIVEL or lado in ciego:
            quad(q, -L / 2, L / 2, z0, z0 + h, 0, muro)
        if lado not in ciego:
            for i in range(k):
                x0 = -L / 2 + a * i
                x = x0 + a / 2
                if lado in puertas and i == (k // 2 if puertas[lado][0] is None else puertas[lado][0] % k):
                    _, w, alto, hoja, arco = puertas[lado]
                    hueco(q, r, x0, x0 + a, z0, z0 + h, x, min(w, a - .3), z0, z0 + alto, muro, dict(e, arco=arco, hondo=.3), hoja, False)
                    if kit.NIVEL == 0 and not hoja.startswith('vidrio'):
                        quad(q, x - .02, x + .02, z0, z0 + alto, -.27, 'q_fierro')
                else:
                    hueco(q, r, x0, x0 + a, z0, z0 + h, x, min(e['w'], a - .4), z0 + e['zi'], z0 + min(e['zs'], h - .35), muro, e)
        um, om = (u0 + u1) / 2, (o0 + o1) / 2
        une(P, q, *{'f': (um, o1, 0, 0), 'd': (u1, om, 0, 90), 'a': (um, o0, 0, 180), 'i': (u0, om, 0, -90)}[lado])


def cornisa(P, u0, u1, o0, o1, z, h, sale, mat):
    P.caja(u0 - sale, u1 + sale, o0 - sale, o1 + sale, z, z + h, mat)
    if sale > .2 and kit.NIVEL < 2:
        P.cara([(u0 - sale, -(o1 + sale), z), (u1 + sale, -(o1 + sale), z), (u1 + sale, -(o0 - sale), z), (u0 - sale, -(o0 - sale), z)], mat)


def terraza(P, u0, u1, o0, o1, z=.3, mat='q_piedra', piso='q_losa', hondo=3.):
    P.caja(u0, u1, o0, o1, -hondo, z, mat, piso)
    choca(u0, u1, o0, o1, -hondo, z)


def gradas(P, u0, u1, o, z, mat='q_trim2', n=None, base=0.):
    """Escalones que bajan hacia el frente desde (o, z) hasta el nivel base"""
    n = n or max(1, round((z - base) / .17))
    for k in range(n):
        P.caja(u0, u1, o, o + .32 * (n - k), base - .6 if k == 0 else base + (z - base) * k / n, base + (z - base) * (k + 1) / n, mat, sin='a')
    choca(u0, u1, o, o + .32 * n * .5, base - .5, base + (z - base) * .5)


def faldon(P, a, b, c, d, mat):
    """Agua de un techo: a-b es el alero y d-c la cumbre; la teja corre cuesta abajo"""
    V = dm.Vector
    A, B, K, D = V(a), V(b), V(c), V(d)
    e = (B - A).normalized()
    alto = lambda q: ((q - A) - e * (q - A).dot(e)).length
    P.cara([A, B, K, D] if (K - D).length > .01 else [A, B, K], mat, uv=[((q - A).dot(e), -alto(q)) for q in ([A, B, K, D] if (K - D).length > .01 else [A, B, K])])


def cuatro_aguas(P, u0, u1, o0, o1, z, alto, vuelo, teja, canto='q_madera_o', cumbre='', remate=None):
    """Techo de cuatro aguas; `cumbre` material del caballete"""
    a0, a1, b0, b1 = u0 - vuelo, u1 + vuelo, -(o1 + vuelo), -(o0 - vuelo)
    L, W = a1 - a0, b1 - b0
    zt, um, om = z + alto, (a0 + a1) / 2, (b0 + b1) / 2
    if L >= W:
        k0, k1 = (a0 + W / 2, om, zt), (a1 - W / 2, om, zt)
        faldon(P, (a0, b0, z), (a1, b0, z), k1, k0, teja), faldon(P, (a1, b1, z), (a0, b1, z), k0, k1, teja)
        faldon(P, (a1, b0, z), (a1, b1, z), k1, k1, teja), faldon(P, (a0, b1, z), (a0, b0, z), k0, k0, teja)
    else:
        k0, k1 = (um, b0 + L / 2, zt), (um, b1 - L / 2, zt)
        faldon(P, (a1, b0, z), (a1, b1, z), k1, k0, teja), faldon(P, (a0, b1, z), (a0, b0, z), k0, k1, teja)
        faldon(P, (a0, b0, z), (a1, b0, z), k0, k0, teja), faldon(P, (a1, b1, z), (a0, b1, z), k1, k1, teja)
    if kit.NIVEL < 2:
        P.caja(a0, a1, -b1, -b0, z - .18, z, canto, sin='t')
        P.cara([(a0, b0, z - .18), (a1, b0, z - .18), (a1, b1, z - .18), (a0, b1, z - .18)], canto)
    if kit.NIVEL == 0:
        m = cumbre or teja
        if (dm.Vector(k0) - dm.Vector(k1)).length > .2:
            P.tubo([k0, k1], [.13, .13], m, 6)
        for q, c in (((a0, b0, z), k0), ((a1, b1, z), k1), ((a1, b0, z), k1 if L >= W else k0), ((a0, b1, z), k0 if L >= W else k1)):
            P.tubo([q, c], [.11, .11], m, 6)
    if remate:
        redondo(P, um, -om, [(.05, zt), (.22, zt + .5), (.05, zt + .8), (.0, zt + 1.5)], remate, 6)


def dos_aguas(P, u0, u1, o0, o1, z, alto, vuelo, teja, muro, eje='u', canto='q_madera_o', ventana=None):
    """Techo de dos aguas con la cumbre a lo largo de u, o de o ('o': el hastial da al frente)"""
    q = dm.Pieza()
    um, om = (u0 + u1) / 2, (o0 + o1) / 2
    L, W = (u1 - u0, o1 - o0) if eje == 'u' else (o1 - o0, u1 - u0)
    k = (W / 2 + vuelo) / (W / 2)
    b = z + alto - alto * k
    for s in (-1, 1):
        faldon(q, (-s * (L / 2 + vuelo), s * W / 2 * k, b), (s * (L / 2 + vuelo), s * W / 2 * k, b), (s * (L / 2 + vuelo), 0, z + alto), (-s * (L / 2 + vuelo), 0, z + alto), teja)
        q.cara([(s * L / 2, -W / 2, z), (s * L / 2, W / 2, z), (s * L / 2, 0, z + alto)], muro)
        if kit.NIVEL < 2:
            # Canto y tabla del alero
            for e in (-1, 1):
                x = e * (L / 2 + vuelo)
                q.cara([(x, 0, z + alto), (x, s * W / 2 * k, b), (x, s * W / 2 * k, b - .24), (x, 0, z + alto - .24)], canto)
            q.cara([(-L / 2 - vuelo, s * W / 2 * k, b), (L / 2 + vuelo, s * W / 2 * k, b), (L / 2 + vuelo, s * W / 2 * k, b - .2), (-L / 2 - vuelo, s * W / 2 * k, b - .2)], canto)
            q.cara([(-L / 2 - vuelo, s * W / 2 * k, b - .2), (L / 2 + vuelo, s * W / 2 * k, b - .2), (L / 2 + vuelo, 0, z + alto - .2), (-L / 2 - vuelo, 0, z + alto - .2)], canto)
        if ventana and alto > 2.:
            w = .5 if alto < 3 else .65
            p = [(s * (L / 2 + .04), y * s, z + h) for y, h in ((-w, alto * .18), (w, alto * .18), (w, alto * .18 + 1.3), (0, alto * .18 + 1.3 + w), (-w, alto * .18 + 1.3))]
            q.cara(p, ventana)
    if kit.NIVEL == 0:
        q.tubo([(-L / 2 - vuelo, 0, z + alto + .03), (L / 2 + vuelo, 0, z + alto + .03)], [.13, .13], teja, 6)
    une(P, q, um, om, 0, 0 if eje == 'u' else 90)


def tejaban(P, u0, u1, o0, o1, z0, z1, teja, canto='q_madera', lado='f'):
    """Techo de un agua: alto junto al muro (o0, z1) y bajo afuera (o1, z0)"""
    faldon(P, (u0, -o1, z0), (u1, -o1, z0), (u1, -o0, z1), (u0, -o0, z1), teja)
    if kit.NIVEL < 2:
        P.cara([(u0, -o1, z0 - .14), (u1, -o1, z0 - .14), (u1, -o0, z1 - .14), (u0, -o0, z1 - .14)], canto)
        P.cara([(u0, -o1, z0), (u1, -o1, z0), (u1, -o1, z0 - .22), (u0, -o1, z0 - .22)], canto)
        for u in (u0, u1):
            P.cara([(u, -o1, z0), (u, -o0, z1), (u, -o0, z1 - .2), (u, -o1, z0 - .2)], canto)


def columna(P, u, o, z, h, R, mat='q_marmol', n=(8, 5, 4)):
    if kit.NIVEL == 2:
        return P.caja(u - R, u + R, o - R, o + R, z, z + h, mat, sin='ta')
    redondo(P, u, o, [(R * 1.3, z), (R * 1.3, z + R * .5), (R, z + R * .8), (R * .84, z + h - R * 1.1), (R * 1.35, z + h - R * .35)], mat, n)
    if kit.NIVEL < 2:
        P.caja(u - R * 1.45, u + R * 1.45, o - R * 1.45, o + R * 1.45, z + h - R * .35, z + h, mat)


def poste(P, u, o, z0, z1, g=.16, mat='q_trim'):
    P.caja(u - g / 2, u + g / 2, o - g / 2, o + g / 2, z0, z1, mat, sin='t')


def baranda(P, a, b, z, mat='q_trim', h=.95, paso=.64, gruesa=True):
    """Balaustrada o barandal de a (u, o) a b"""
    (u0, o0), (u1, o1) = a, b
    L = math.hypot(u1 - u0, o1 - o0)
    q = dm.Pieza()
    g = .13 if gruesa else .04
    q.caja(-L / 2, L / 2, -g, g, z + h - .13, z + h, mat)
    if gruesa:
        q.caja(-L / 2, L / 2, -g, g, z, z + .13, mat)
        if kit.NIVEL:
            quad(q, -L / 2, L / 2, z, z + h * .8, 0, mat)
    if kit.NIVEL == 0:
        n = max(2, round(L / paso))
        w = .08 if gruesa else .022
        for k in range(n):
            u = -L / 2 + L * (k + .5) / n
            q.caja(u - w, u + w, -w, w, z, z + h - .1, mat, sin='ta' if gruesa else 'tia')
        for s in (-1, 1):
            q.caja(s * L / 2 - g * 1.2, s * L / 2 + g * 1.2, -g * 1.2, g * 1.2, z, z + h + .08, mat)
    une(P, q, (u0 + u1) / 2, (o0 + o1) / 2, 0, -math.degrees(math.atan2(o1 - o0, u1 - u0)))


def arqueria(P, u0, u1, o, z0, z1, n, mat, zs, grueso=.5, w=None, rosca=None, arco='medio', giro=0, uc=0., oc=0., fondo_lejos='sombra'):
    """Portal de arcos por los que se pasa. Con giro va en otro lado: u0..u1 a lo largo y o hacia afuera desde (uc, oc)"""
    q = dm.Pieza()
    a = (u1 - u0) / n
    w = w or a - .7
    for k in range(n):
        x = u0 + a * k
        if kit.NIVEL == 0:
            q.vano(x, x + a, z0, z1, o, x + a / 2, w, z0, zs, mat, None, grueso, arco)
            quad(q, x, x + a / 2 - w / 2, z0, z1, o - grueso, mat), quad(q, x + a / 2 + w / 2, x + a, z0, z1, o - grueso, mat)
            quad(q, x + a / 2 - w / 2, x + a / 2 + w / 2, zs + w / 2 * (1 if arco == 'medio' else .35), z1, o - grueso, mat)
            if rosca:
                q.rosca(x + a / 2, w, zs, o, .2, .06, rosca, 'medio', 10)
        else:
            quad(q, x, x + a, z0, z1, o, mat)
            h = w / 2
            sube = h if arco == 'medio' else h * .35
            q.cara([(x + a / 2 + du, -(o + .03), z) for du, z in ((-h, z0), (h, z0), (h, zs), (h * .7, zs + sube * .7), (0, zs + sube), (-h * .7, zs + sube * .7), (-h, zs))], fondo_lejos)
    une(P, q, uc, oc, 0, giro)


def fronton(P, u0, u1, o0, o1, z, alto, muro, canto, techo):
    """Frontón triangular con su cornisa"""
    um = (u0 + u1) / 2
    P.cara([(u0, -o1, z), (u1, -o1, z), (um, -o1, z + alto)], muro)
    for s, u in ((-1, u0 - .3), (1, u1 + .3)):
        a, b = (u, -(o1 + .25), z), (um, -(o1 + .25), z + alto + .3)
        faldon(P, (u, -(o1 + .25), z), (u, -o0, z), (um, -o0, z + alto + .3), (um, -(o1 + .25), z + alto + .3), techo)
        ec.viga(P, (u, z + .12), (um, z + alto + .12), o1, .36, .26, canto)
    P.caja(u0 - .3, u1 + .3, o0, o1 + .3, z - .3, z, canto)


def pergola(P, u0, u1, o0, o1, z, h, mat='q_madera', flor=None, r=None, n=None):
    for u in (u0 + .15, u1 - .15):
        for o in (o0 + .15, o1 - .15):
            poste(P, u, o, z, z + h, .18, mat)
    for o in (o0 + .15, o1 - .15):
        P.caja(u0 - .2, u1 + .2, o - .08, o + .08, z + h, z + h + .2, mat)
    n = n or max(3, round((u1 - u0) / .7))
    for k in range(n):
        u = u0 + (u1 - u0) * (k + .5) / n
        P.caja(u - .045, u + .045, o0 - .3, o1 + .3, z + h + .2, z + h + .34, mat, sin='a')
    if flor:
        for k in range(round((u1 - u0) * (o1 - o0) * .42)):
            mata(P, r, r.uniform(u0, u1), r.uniform(o0, o1), z + h + .34, r.uniform(.35, .6), flor if k % 3 else 'h_seto2', .5)


def mata(P, r, u, o, z, R, mat, aplasta=.8, n=None, pelos=0):
    """Bola de hojas abollada; de lejos pierde lados y las chicas desaparecen"""
    s = r.randrange(1 << 30)
    if R < (0, .34, 1.1)[kit.NIVEL]:
        return
    q = random.Random(s)
    n = n or ((5 if R < .7 else 7), 5, 5 if R > 2 else 4)[kit.NIVEL]
    m = ((3 if R < .7 else 4), 3, 3 if R > 2 else 2)[kit.NIVEL]
    f = q.uniform(0, TAU)
    pts, caras = [(u, -o, z - R * aplasta)], []
    for i in range(1, m):
        t = math.pi * i / m
        for k in range(n):
            a = TAU * k / n + f + i * .5
            d = R * q.uniform(.78, 1.16)
            pts.append((u + d * math.sin(t) * math.cos(a), -(o + d * math.sin(t) * math.sin(a)), z - d * aplasta * math.cos(t)))
    pts.append((u, -o, z + R * aplasta))
    for k in range(n):
        j = (k + 1) % n
        caras.append((0, 1 + j, 1 + k))
        for i in range(m - 2):
            caras.append((1 + i * n + k, 1 + i * n + j, 1 + (i + 1) * n + j, 1 + (i + 1) * n + k))
        caras.append((1 + (m - 2) * n + k, 1 + (m - 2) * n + j, len(pts) - 1))
    uvs = []
    for c in caras:
        # Cada cara toma la textura desde donde mira, para que las hojas no se estiren
        n = [sum(pts[i][e] for i in c) / len(c) - (u, -o, z)[e] for e in range(3)]
        e = max(range(3), key=lambda e: abs(n[e]) * (1, 1, 1.15)[e])
        a, b = ((1, 2), (0, 2), (0, 1))[e]
        uvs.append([(pts[i][a] * 1.3, pts[i][b] * 1.3) for i in c])
    P.malla(pts, caras, mat, uvs, True)
    if kit.NIVEL == 0:
        # Ramitas sueltas en la orilla para que la copa no parezca piedra
        for _ in range(pelos):
            t, h = q.uniform(0, TAU), q.uniform(-.75, 1.)
            c = math.sqrt(max(0, 1 - h * h))
            d = (c * math.cos(t), -c * math.sin(t), h * aplasta)
            b = R * q.uniform(.86, .96)
            m = (u + b * d[0], -o + b * d[1], z + b * d[2])
            g, w, l = q.uniform(0, TAU), min(.3, R * q.uniform(.09, .16)), min(.42, R * q.uniform(.13, .25))
            e = (-math.sin(t) * math.cos(g) * w, -math.cos(t) * math.cos(g) * w, math.sin(g) * w)
            x = (q.uniform(-.5, .5) * l, q.uniform(-.5, .5) * l, q.uniform(-.5, .3) * l)
            P.malla([(m[0] - e[0], m[1] - e[1], m[2] - e[2]), (m[0] + e[0], m[1] + e[1], m[2] + e[2]), (m[0] + d[0] * l + x[0], m[1] + d[1] * l + x[1], m[2] + d[2] * l + x[2])], [(0, 1, 2)], mat, [[(0, 0), (w * 2, 0), (w, l)]], False)


def enreda(P, r, u, o, z0, z1, ancho, flor='h_buga', lado='f', n=20):
    """Enredadera pegada a un muro que ve hacia el frente ('f') o al costado ('d', 'i')"""
    for _ in range(n):
        t = r.random()
        z, x = z0 + (z1 - z0) * t, r.uniform(-.5, .5) * ancho * (.45 + t)
        R, m = r.uniform(.22, .48), 'h_seto2' if t < .3 or r.random() < .35 else flor
        mata(P, r, u + (x if lado == 'f' else .08), o + (.08 if lado == 'f' else x), z, R, m, .8)


def maceta(P, r, u, o, z, R=.3, mat='q_barro', planta='h_seto2'):
    redondo(P, u, o, [(R * .65, z), (R, z + R * 1.5), (R * 1.12, z + R * 1.6), (R * .8, z + R * 1.6)], mat, (8, 5, 4))
    mata(P, r, u, o, z + R * 2.3, R * 1.15, planta)


def chimenea(P, u, o, z0, z1, mat='w_campo', w=.9, d=.7):
    P.caja(u - w / 2, u + w / 2, o - d / 2, o + d / 2, z0, z1, mat)
    P.caja(u - w / 2 - .1, u + w / 2 + .1, o - d / 2 - .1, o + d / 2 + .1, z1, z1 + .2, 'q_trim2')
    if kit.NIVEL == 0:
        for s in (-.22, .22):
            P.torno(u + s, o, [(.13, z1 + .2), (.1, z1 + .65)], 'q_barro', 6)


def buhardilla(P, r, u, o, z, muro, teja, w=1.5, hondo=2.4, h=1.5, marco='q_trim'):
    """Ventana de techo que ve al frente"""
    q = dm.Pieza()
    q.caja(-w / 2, w / 2, -hondo, 0, 0, h, muro, sin='t')
    quad(q, -w / 2 + .3, w / 2 - .3, .3, h - .1, .04, ec.vidrio(r, .2))
    if kit.NIVEL == 0:
        quad(q, -.03, .03, .3, h - .1, .06, marco), quad(q, -w / 2 + .3, w / 2 - .3, .8, .85, .06, marco)
    dos_aguas(q, -w / 2, w / 2, -hondo, 0, h, w * .42, .15, teja, muro, 'o', marco)
    une(P, q, u, o, z)


def torre_redonda(P, r, u, o, R, z0, pisos, h, muro, techo, alto, e, vuelo=.35, remate='q_oro', n=(20, 12, 8), cupula=False):
    z = z0 + pisos * h
    redondo(P, u, o, [(R, z0 - .3), (R, z)], muro, n)
    choca(u - R * .8, u + R * .8, o - R * .8, o + R * .8, z0, z)
    if kit.NIVEL < 2:
        for k in range(1, pisos):
            redondo(P, u, o, [(R + .1, z0 + k * h - .1), (R + .1, z0 + k * h + .12)], 'q_trim2', n)
        redondo(P, u, o, [(R, z - .35), (R + vuelo, z), (R * .3, z + .02)], 'q_trim2', n)
    m = 5 if R < 2.2 else 6
    for p in range(pisos):
        for k in range(m):
            t = TAU * k / m + math.pi / 2
            v = ec.vidrio(r, .22)
            c, s = math.cos(t), math.sin(t)
            for g, a, z1, z2, mm in ((.55, .03, .75, 2.5, e['marco']), (.42, .07, .88, 2.38, v)):
                if g == .55 and kit.NIVEL:
                    continue
                x, y = u + (R + a) * c, o + (R + a) * s
                P.cara([(x - s * q * g, -(y + c * q * g), z0 + p * h + w) for q, w in ((-1, z1), (1, z1), (1, z2), (-1, z2))], mm)
    if cupula:
        redondo(P, u, o, [(R + vuelo, z + .03)] + [(a * 1.0, b) for a, b in domo(R + .05, z + .03, alto, 6, .25)] + [(.0, z + alto + 1.6)], techo, n)
    else:
        redondo(P, u, o, [(R + vuelo + .2, z - .05), (R * .55, z + alto * .42), (.07, z + alto)], techo, n)
    if remate and kit.NIVEL < 2:
        redondo(P, u, o, [(.05, z + alto - .1), (.05, z + alto + .7), (.16, z + alto + .85), (0, z + alto + 1.5)], remate, 6)


def farolito(P, u, o, z, mat='q_fierro'):
    if kit.NIVEL == 0:
        P.caja(u - .12, u + .12, o, o + .24, z, z + .34, 'q_luz')
        P.tronco((u - .17, u + .17, o - .02, o + .29), z + .34, (u - .04, u + .04, o + .08, o + .18), z + .52, mat)


def recorta(P, tope):
    """Quita lo más chico hasta caber en el presupuesto: de lejos no se nota, y de cerca sólo suelta ramitas y molduras"""
    tri = [len(f) - 2 for f in P.f]
    sobra = sum(tri) - tope
    if sobra <= 0:
        return
    chico = 2. if kit.NIVEL == 2 else .05
    areas = []
    for k, f in enumerate(P.f):
        if kit.NIVEL == 0 and P.m[k] in ('q_oro', 'q_fierro'):
            continue
        q = [dm.Vector(P.v[i]) for i in f]
        areas.append((sum((q[i] - q[0]).cross(q[i + 1] - q[0]).length for i in range(1, len(q) - 1)) / 2, k))
    fuera = set()
    for a, k in sorted(areas):
        if sobra <= 0 or a > chico:
            break
        fuera.add(k)
        sobra -= tri[k]
    f, m, uv, liso, n = [], [], [], [], 0
    for k, c in enumerate(P.f):
        if k not in fuera:
            f.append(c), m.append(P.m[k]), liso.append(P.liso[k]), uv.extend(P.uv[n:n + len(c)])
        n += len(c)
    P.f, P.m, P.uv, P.liso = f, m, uv, liso


def casona(nombre, arma, **k):
    """Da de alta una casa: `arma(P, r)` y sus choques salen de los volúmenes que levantó"""
    cajas = []
    semilla = sum(ord(c) * (i + 3) for i, c in enumerate(nombre))

    def hace():
        global CAJAS
        CAJAS = cajas if kit.NIVEL == 0 else []
        CAJAS.clear()
        P = dm.Pieza()
        arma(P, random.Random(semilla))
        if kit.NIVEL != 1 and not nombre.startswith(('palacio', 'lugar')):
            recorta(P, 4000 if kit.NIVEL == 0 else 250)
        return P
    C.modelo(nombre, hace, choque=cajas, cimiento=None, grupo='unico', **k)


# ---------------------------------------------------------------- 1. villa de campo con torreón
def villa(P, r, muro='w_ocre', teja='q_teja', w=14., d=9.6, s=1, torre=3, T=5., portal='pergola', postigo='q_verde', base='w_campo', jamba=None, arco='recto', flor='h_buga', ala=6.5, canto='q_madera_o'):
    z, h = .4, 3.25
    e = est(postigo=postigo, jamba=jamba, arco=arco, w=1.05, zs=2.35)
    u0, u1 = -w / 2, w / 2
    terraza(P, u0 - (ala if s > 0 else T) - 1., u1 + (T if s > 0 else ala) + 1., -d - 2., 4.6, z)
    gradas(P, -1.7, 1.7, 4.6, z)
    muros(P, r, u0, u1, -d, 0, z, h, base, est(w=1.2, arco='medio', zs=2., luz=.3), puertas={'f': (None, 1.6, 2., 'q_madera', 'medio'), 'a': (None, 2.2, 2.4, 'vidrio', 'recto')})
    cornisa(P, u0, u1, -d, 0, z + h, .16, .1, 'q_trim2')
    muros(P, r, u0, u1, -d, 0, z + h + .16, h - .3, muro, e)
    zt = z + 2 * h - .14
    cuatro_aguas(P, u0, u1, -d, 0, zt, d * .27, .75, teja, canto)
    # Torreón con mirador de arcos
    a, b = (u1, u1 + T) if s > 0 else (u0 - T, u0)
    muros(P, r, a, b, -T + 1.4, 1.4, z, h, base, est(w=.9, arco='medio', zs=2., paso=T, luz=.3))
    for k in range(1, torre):
        muros(P, r, a, b, -T + 1.4, 1.4, z + h * k, h, muro, est(postigo=postigo if k < torre - 1 else None, w=.95, paso=T, jamba=jamba))
    zm = z + h * torre
    cornisa(P, a, b, -T + 1.4, 1.4, zm, .25, .18, 'q_trim2')
    muros(P, r, a, b, -T + 1.4, 1.4, zm + .25, 2.9, muro, est(paso=T / 3 + .1, w=1.05, zi=.75, zs=1.75, arco='medio', fondo='sombra', sill='q_trim2', hondo=.5))
    cuatro_aguas(P, a, b, -T + 1.4, 1.4, zm + 3.15, T * .32, .6, teja, canto, remate='q_oro')
    # Ala baja del otro lado
    a, b = (u0 - ala, u0) if s > 0 else (u1, u1 + ala)
    muros(P, r, a, b, -d + .8, -1.8, z, h - .2, muro, est(w=1.9, zi=.1, zs=2.3, cruz=(4, 3), paso=3.4, sill=None, jamba=jamba, luz=.35))
    cuatro_aguas(P, a, b, -d + .8, -1.8, z + h - .2, 1.7, .55, teja, canto)
    chimenea(P, u0 + 2.2, -d * .72, zt, zt + d * .27 + .9, base)
    if portal == 'pergola':
        pergola(P, u0 + .2, u1 - .2 if s < 0 else u1 - .4, .1, 3.4, z, 2.6, 'q_madera', flor, r)
    elif portal == 'arcos':
        arqueria(P, u0, u1 - .1, 3.1, z, z + 2.95, 5, base, 1.5 + z, .45)
        tejaban(P, u0 - .3, u1 + (0 if s > 0 else .3), 0, 3.5, z + 2.95, z + 3.75, teja, canto)
    for q in (-1, 1):
        maceta(P, r, q * 1.5, 4.1, z, .36)
    if flor:
        enreda(P, r, (u1 if s > 0 else u0) + s * T * .5, 1.4, z, z + 6.5, 2.6, flor)


for k, a in enumerate((dict(), dict(muro='w_crema', teja='q_teja4', w=16., s=-1, torre=2, T=5.6, portal='arcos', postigo='q_azul', base='w_crema', jamba='q_trim2'),
                       dict(muro='w_terra', teja='q_teja2', w=12.5, d=9., torre=4, T=4.4, postigo='q_madera_c', flor='h_rosal3', ala=8.), dict(muro='w_campo', teja='q_teja', w=15., s=-1, torre=3, portal='', postigo=None, jamba='q_trim2', arco='medio', flor='h_seto2'),
                       dict(muro='w_rosa', teja='q_teja5', w=13.5, s=-1, torre=2, T=4.8, postigo='q_gris', base='w_ladrillo2', flor='h_lavanda'), dict(muro='w_salvia', teja='q_teja3', w=17., d=10.5, torre=3, T=5.4, portal='arcos', postigo='q_trim', base='w_campo2', flor='h_rosal2', ala=5.))):
    casona(f'villa_{k + 1}', lambda P, r, a=a: villa(P, r, **a))


# ---------------------------------------------------------------- 2. cantera con pórtico
def porticada(P, r, muro='w_cantera', techo='q_patina', w=13., d=11.5, ala=7.5, cols=4, cupula=0., alas=2, balaustrada=True, jamba='q_trim', R=.5, columnas='q_marmol', puerta='q_verde'):
    z, h1, h2 = 1.05, 4.1, 3.5
    e1, e2 = est(w=1.35, zi=.55, zs=2.9, jamba=jamba, cruz=(2, 4), luz=.25), est(w=1.25, zi=.6, zs=2.5, jamba=jamba)
    u0, u1, pd = -w / 2, w / 2, 3.7
    pw = min(w * .86, cols * 2.7)
    terraza(P, u0 - ala - .8, u1 + ala + .8, -d - 1.2, .9, z, 'q_sillar')
    terraza(P, -pw / 2 - .7, pw / 2 + .7, .9, pd + .5, z, 'q_sillar')
    gradas(P, -pw / 2 + .3, pw / 2 - .3, pd + .5, z)
    muros(P, r, u0, u1, -d, 0, z, h1, muro, e1, puertas={'f': (None, 1.9, 3., puerta, 'medio'), 'a': (None, 1.9, 3., 'vidrio', 'medio')})
    muros(P, r, u0, u1, -d, 0, z + h1, h2, muro, e2)
    zt = z + h1 + h2
    cornisa(P, u0, u1, -d, 0, zt, .4, .38, 'q_trim')
    # Pórtico
    for k in range(cols):
        columna(P, -pw / 2 + pw * k / (cols - 1), pd - .5, z, h1 + h2 - .9, R, columnas)
    P.caja(-pw / 2 - R * 1.6, pw / 2 + R * 1.6, 0, pd + .15, zt - .9, zt - .05, 'q_trim')
    P.cara([(-pw / 2 - R, 0, zt - .92), (pw / 2 + R, 0, zt - .92), (pw / 2 + R, -pd, zt - .92), (-pw / 2 - R, -pd, zt - .92)], 'q_trim')
    fronton(P, -pw / 2 - R * 1.4, pw / 2 + R * 1.4, -.5, pd, zt + .25, pw * .2, muro, 'q_trim', techo)
    redondo(P, 0, pd, [(0, 0), (0, .01)], 'q_oro', 4)
    P.cara([(.62 * math.cos(t), -(pd + .05), zt + .25 + pw * .075 + .62 * math.sin(t)) for t in [TAU * i / 16 for i in range(16)]], 'q_cobre2')
    cuatro_aguas(P, u0, u1, -d, 0, zt + .4, 2.3, .2, techo, 'q_trim')
    # Alas
    for s in (-1, 1) if ala else ():
        a, b = sorted((s * w / 2, s * (w / 2 + ala)))
        muros(P, r, a, b, -d + 1.6, -1.4, z, h1, muro, e1)
        za = z + h1
        if alas == 2:
            muros(P, r, a, b, -d + 1.6, -1.4, za, h2 - .5, muro, e2)
            za += h2 - .5
        cornisa(P, a, b, -d + 1.6, -1.4, za, .3, .28, 'q_trim')
        if balaustrada:
            x0, x1 = (b - .1, a) if s > 0 else (a + .1, b)
            baranda(P, (a, -1.25), (b, -1.25), za + .3, 'q_trim')
            baranda(P, (a, -d + 1.45), (b, -d + 1.45), za + .3, 'q_trim')
            baranda(P, (x0, -1.3), (x0, -d + 1.5), za + .3, 'q_trim')
        else:
            cuatro_aguas(P, a, b, -d + 1.6, -1.4, za + .3, 1.9, .15, techo, 'q_trim')
    for s in (-1, 1):
        chimenea(P, s * (w / 2 - 1.2), -d + 1.4, zt, zt + 3., muro)
        maceta(P, r, s * (pw / 2 + .1), pd + 1., z - .45, .42, 'q_marmol')
    if cupula:
        R = cupula
        q = -d / 2
        redondo(P, 0, q, [(R + .5, zt + 1.4), (R + .5, zt + 2.6), (R, zt + 2.7), (R, zt + 4.7), (R + .35, zt + 4.9), (R + .35, zt + 5.2)], 'q_trim', (24, 16, 10))
        for k in range(12):
            t = TAU * (k + .5) / 12
            c, s = math.cos(t), math.sin(t)
            P.cara([((R + .04) * c - s * g, -(q + (R + .04) * s + c * g), zz) for g, zz in ((-.38, zt + 3.), (.38, zt + 3.), (.38, zt + 4.4), (-.38, zt + 4.4))], ec.vidrio(r, .3))
        redondo(P, 0, q, domo(R + .15, zt + 5.2, R * 1.05, 7, .45), techo, (24, 16, 10))
        redondo(P, 0, q, [(.5, zt + 5.1 + R), (.45, zt + 6.2 + R), (.6, zt + 6.3 + R), (.05, zt + 7.2 + R), (0, zt + 8. + R)], 'q_oro', (10, 6, 4))


for k, a in enumerate((dict(), dict(muro='w_rosada', techo='q_cobre', w=15., cols=6, ala=6., alas=1, columnas='q_trim', puerta='q_rojo', R=.42), dict(muro='w_blanco', techo='q_teja3', w=12., ala=9., alas=1, balaustrada=False, puerta='q_azul', jamba=None),
                       dict(muro='w_cantera2', techo='q_patina2', w=16., d=14., ala=6.5, cols=6, cupula=3.6, puerta='q_madera_o'), dict(muro='w_ladrillo', techo='q_patina', w=13., ala=0., cols=4, puerta='q_verde', d=13.),
                       dict(muro='w_maiz', techo='q_cobre2', w=14., d=10.5, ala=5.5, alas=2, balaustrada=False, puerta='q_madera', cols=4, R=.46))):
    casona(f'portico_{k + 1}', lambda P, r, a=a: porticada(P, r, **a))


# ---------------------------------------------------------------- 3. blanca con terrazas
def terrazas(P, r, V, muro='w_blanco', color='q_azul', cupulas=(), pergolas=(), flor='h_buga', gradas_en=(), piso='q_losa2', puerta=0):
    """V: volúmenes (u0, u1, o0, o1, z, alto); los de arriba se apoyan en los de abajo"""
    a, b = min(v[0] for v in V) - 2., max(v[1] for v in V) + 2.
    c, d = min(v[2] for v in V) - 1.5, max(v[3] for v in V) + 3.6
    terraza(P, a, b, c, d, .35, 'w_blanco', piso)
    gradas(P, V[puerta][0] + .6, V[puerta][0] + 3.6, d, .35, 'q_trim')
    for k, (u0, u1, o0, o1, z, h) in enumerate(V):
        z += .35
        chico = est(paso=2.9, w=r.choice([.9, 1., 1.2]), zi=.9, zs=2.1, marco=color, postigo=color if r.random() < .7 else None, sill=None, hondo=.3, cruz=(2, 2), arco=r.choice(['recto', 'recto', 'medio']))
        muros(P, r, u0, u1, o0, o1, z, h, muro, chico, puertas={'f': (0 if k == puerta else r.randrange(4), 1.3, 1.9, color, 'medio')} if k == puerta or z > 1 else {'f': (r.randrange(3), 2.4, 2.3, 'vidrio', 'recto')})
        P.cara([(u0, -o1, z + h), (u1, -o1, z + h), (u1, -o0, z + h), (u0, -o0, z + h)], piso)
        if kit.NIVEL == 2:
            P.caja(u0, u1, o0, o1, z + h, z + h + .7, muro, piso)
            continue
        for x0, x1, y0, y1 in ((u0, u1, o1 - .28, o1), (u0, u1, o0, o0 + .28), (u0, u0 + .28, o0, o1), (u1 - .28, u1, o0, o1)):
            P.caja(x0, x1, y0, y1, z + h, z + h + .7, muro, b=.07 if kit.NIVEL == 0 else 0.)
    for u, o, z, R in cupulas:
        z += .35
        redondo(P, u, o, [(R + .1, z), (R + .1, z + .9), (R + .2, z + .95), (R + .2, z + 1.15)], muro, (20, 12, 8))
        redondo(P, u, o, domo(R, z + 1.1, R * .95, 6, .12) + [(.12, z + 1.6 + R), (0, z + 2. + R)], color if r.random() < .6 else 'q_cobre', (20, 12, 8))
    for u0, u1, o0, o1, z in pergolas:
        pergola(P, u0, u1, o0, o1, z + .35, 2.5, 'q_madera_c', flor, r)
    for u, o0, o1, z in gradas_en:
        # Escalera de afuera, pegada al muro
        n = 12
        for k in range(n):
            y0, y1 = sorted((o0 + (o1 - o0) * k / n, o0 + (o1 - o0) * (k + 1) / n))
            P.caja(u - .6, u + .6, y0, y1, .3, .35 + z * (k + 1) / n, muro)
    v = V[0]
    enreda(P, r, v[1] - 1., v[3], .4, 4.4, 1.6, flor)
    for k in range(4):
        maceta(P, r, r.uniform(v[0], v[1]), v[3] + r.uniform(.6, 3), .35, r.uniform(.25, .4), r.choice(['q_barro', color]))


for k, a in enumerate((
        dict(V=[(-9, 4, -9, 0, 0, 3.4), (4, 10, -11, -3, 0, 3.4), (-9, -1, -9, -2, 3.4, 3.1), (-7.5, -2.5, -8, -3.5, 6.5, 2.7)], cupulas=[(7, -7, 3.4, 2.2)], pergolas=[(-.6, 3.8, -6, -.4, 3.4), (4.4, 9.8, -2.8, .6, 0)]),
        dict(V=[(-5, 8, -8, 0, 0, 3.5), (-11, -5, -10, 2, 0, 4.3), (0, 8, -8, -1.5, 3.5, 3.1)], muro='w_crema', color='q_verde', cupulas=[(-8, -4, 4.3, 2.4)], pergolas=[(-4.8, -.2, -5.5, -.3, 3.5)], flor='h_rosal3'),
        dict(V=[(-10, 0, -7, 0, 0, 3.3), (0, 9, -10, -2.5, 0, 3.3), (-4, 4, -9, -3, 3.3, 3.1), (4, 9, -10, -5, 3.3, 3.)], muro='w_blanco', color='q_cobre2', pergolas=[(-9.8, -4.4, -5, -.3, 3.3), (.6, 8.8, -2.3, 1.2, 0)], gradas_en=[(-10.7, -6.8, -.6, 3.3)], flor='h_buga'),
        dict(V=[(-7, 7, -9, 0, 0, 3.5), (-7, 2, -9, -1.8, 3.5, 3.1), (-3, 2, -9, -4.5, 6.6, 3.), (7, 12, -7, 1.5, 0, 3.2)], muro='w_perla', color='q_azul', cupulas=[(9.5, -3, 3.2, 1.9)], pergolas=[(2.4, 6.8, -7, -.5, 3.5)], flor='h_hortensia'),
        dict(V=[(-9, 9, -7, 0, 0, 3.6), (-9, -3, -13, -7, 0, 3.6), (3, 9, -7, 0, 3.6, 3.2), (-9, -4, -11, -4, 3.6, 3.)], muro='w_rosa', color='q_trim', cupulas=[(6, -3.5, 6.8, 2.)], pergolas=[(-3, 2.6, -5, -.4, 3.6)], flor='h_amarilla', piso='q_losa'),
        dict(V=[(-6, 6, -10, 0, 0, 3.4), (-6, 6, -10, -3.2, 3.4, 3.1), (-6, 1, -10, -5.8, 6.5, 2.9), (-11, -6, -8, -1, 0, 3.2)], muro='w_blanco', color='q_rojo', pergolas=[(1.4, 5.8, -9, -6, 6.5), (-10.8, -6.2, -6, -1.4, 3.2)], flor='h_buga', gradas_en=[(6.7, -9.6, -3.4, 3.4)]))):
    casona(f'blanca_{k + 1}', lambda P, r, a=a: terrazas(P, r, **a))


# ---------------------------------------------------------------- 4. de madera con porche
def porche(P, r, muro='w_tabla_b', teja='q_teja3', w=13., d=9., s=1, torre=True, trim='q_trim', puerta='q_rojo', hastial='w_tabla_a', postigo='q_verde', costado=True):
    z, h = .75, 3.2
    e = est(w=1.05, zs=2.45, postigo=postigo, jamba=trim, paso=2.9)
    u0, u1, pv = -w / 2, w / 2, 2.8
    a, b = (u0 - (pv if s < 0 and costado else 0), u1 + (pv if s > 0 and costado else 0))
    terraza(P, u0 - .2, u1 + .2, -d - .2, 0, z, 'q_piedra', 'q_madera_c')
    terraza(P, a, b, -d * .7 if costado else 0, pv, z, 'q_piedra', 'q_madera_c')
    gradas(P, -1.3, 1.3, pv, z, 'q_madera_c')
    muros(P, r, u0, u1, -d, 0, z, h, muro, e, puertas={'f': (None, 1.3, 2.4, puerta, 'recto'), 'a': (None, 1.4, 2.4, 'vidrio', 'recto')})
    P.caja(u0 - .06, u1 + .06, -d - .06, .06, z + h - .1, z + h + .14, trim)
    muros(P, r, u0, u1, -d, 0, z + h + .14, h - .3, muro, e)
    zt = z + 2 * h - .16
    # Techo cruzado: uno a lo largo y un hastial al frente
    dos_aguas(P, u0, u1, -d, 0, zt, d * .42, .5, teja, hastial, 'u', trim)
    g = w * .42
    c = -s * (w / 2 - g / 2 - .3)
    muros(P, r, c - g / 2, c + g / 2, -3, 1.1, z + h + .14, h - .3, muro, est(w=1.9, cruz=(3, 3), paso=g, jamba=trim, luz=.4), lados='fdi', ciego='di')
    dos_aguas(P, c - g / 2, c + g / 2, -d / 2, 1.1, zt, g * .55, .4, teja, hastial, 'o', trim, ec.vidrio(r, .4))
    # Porche corrido
    postes = [(-w / 2 + .2 + (w - .4) * k / 5, pv - .15) for k in range(6)]
    zp = z + 2.55
    tejaban(P, a - .3, b + .3, 0, pv + .35, zp, zp + .75, teja, trim)
    if costado:
        q = dm.Pieza()
        L = d * .7
        tejaban(q, -L / 2, L / 2, 0, pv + .35, zp, zp + .75, teja, trim)
        une(P, q, s * w / 2, -L / 2, 0, 90 * s)
        postes += [(s * (w / 2 + pv - .15), pv - .15), (s * (w / 2 + pv - .15), -L * .5), (s * (w / 2 + pv - .15), -L + .2)]
        baranda(P, (s * (w / 2 + pv - .15), pv - .2), (s * (w / 2 + pv - .15), -L), z, trim, .85, .3, False)
    for u, o in postes:
        poste(P, u, o, z, zp, .17, trim)
        if kit.NIVEL == 0 and o > 0:
            for q in (-1, 1):
                ec.viga(P, (u, zp - .5), (u + q * .42, zp - .04), o - .04, .09, .08, trim)
    baranda(P, (a, pv - .15), (-1.4, pv - .15), z, trim, .85, .3, False)
    baranda(P, (1.4, pv - .15), (b, pv - .15), z, trim, .85, .3, False)
    if torre:
        torre_redonda(P, r, s * (w / 2 - .3), .1, 1.95, z, 3, 3.05, muro, teja, 4.2, dict(marco=trim))
    chimenea(P, -s * w * .22, -d * .62, zt, zt + d * .42 + 1., 'w_ladrillo')
    for k in range(3):
        mata(P, r, r.uniform(u0, u1), pv + .7, .4, r.uniform(.45, .7), r.choice(['h_hortensia', 'h_seto2', 'h_rosal2']))


for k, a in enumerate((dict(), dict(muro='w_tabla_v', teja='q_teja2', s=-1, hastial='w_tabla_b', puerta='q_madera_c', postigo=None, w=14.), dict(muro='w_tabla_a', torre=False, hastial='w_tabla_b', puerta='q_oro', postigo='q_trim', w=12.),
                       dict(muro='w_tabla_o', teja='q_teja5', s=-1, hastial='w_tabla_r', puerta='q_verde', w=15., d=10.), dict(muro='w_tabla_r', teja='q_teja3', torre=False, s=-1, hastial='w_tabla_r', postigo=None, puerta='q_trim', costado=False, w=13.5),
                       dict(muro='w_tabla_b', teja='q_patina', hastial='w_tabla_v', puerta='q_azul', postigo='q_azul', w=16., d=9.5))):
    casona(f'porche_{k + 1}', lambda P, r, a=a: porche(P, r, **a))


# ---------------------------------------------------------------- 5. moderna de vidrio
def vidriera(P, u0, u1, o0, o1, z, h, lados='fdai', marco='q_fierro', paso=1.7):
    choca(u0, u1, o0, o1, z, z + h)
    for lado in lados:
        L = u1 - u0 if lado in 'fa' else o1 - o0
        q = dm.Pieza()
        n = max(1, round(L / paso))
        for k in range(n):
            quad(q, -L / 2 + L * k / n, -L / 2 + L * (k + 1) / n, z, z + h, 0, 'vidrio_luz' if (k * 7 + int(L * 3)) % 5 == 0 and lado == 'f' else 'q_cristal')
        if kit.NIVEL < 2:
            for k in range(n + 1):
                u = -L / 2 + L * k / n
                q.caja(u - .04, u + .04, 0, .07, z, z + h, marco, sin='ta')
            for zz in (z, z + h - .08, z + 2.25):
                quad(q, -L / 2, L / 2, zz, zz + .08, .05, marco)
        um, om = (u0 + u1) / 2, (o0 + o1) / 2
        une(P, q, *{'f': (um, o1, 0, 0), 'd': (u1, om, 0, 90), 'a': (um, o0, 0, 180), 'i': (u0, om, 0, -90)}[lado])


def losa(P, u0, u1, o0, o1, z, g=.38, mat='q_blanco', plafon='q_madera_c'):
    P.caja(u0, u1, o0, o1, z, z + g, mat, 'q_concreto')
    P.cara([(u0 + .05, -o1 + .05, z), (u1 - .05, -o1 + .05, z), (u1 - .05, -o0 - .05, z), (u0 + .05, -o0 - .05, z)], plafon)


def muro_solo(P, u0, u1, o0, o1, z0, z1, mat):
    P.caja(u0, u1, o0, o1, z0, z1, mat)
    choca(u0, u1, o0, o1, z0, z1)


def moderna_1(P, r):
    # Dos losas largas cruzadas y un muro de piedra que las amarra
    terraza(P, -13, 11, -11, 5, .35, 'q_concreto', 'q_losa')
    gradas(P, -2, 4, 5, .35, 'q_concreto')
    vidriera(P, -11, 5, -8, 0, .35, 2.9)
    muro_solo(P, 5, 9.5, -9, -.5, .35, 3.25, 'w_campo')
    losa(P, -12.5, 10.5, -9.5, 2.2, 3.25)
    muro_solo(P, -3.6, -3., -10, 4, .35, 7.4, 'w_campo2')
    vidriera(P, -3, 7.5, -7.5, 1.4, 3.63, 2.9)
    muro_solo(P, 7.5, 7.9, -7.5, 1.4, 3.63, 6.53, 'w_blanco')
    losa(P, -4.5, 9.2, -8.7, 3., 6.53)
    baranda(P, (-12.3, 2.), (-3.8, 2.), 3.63, 'q_fierro', .95, .9, False)
    for u in (-11.8, 10):
        poste(P, u, 1.8, .35, 3.25, .2, 'q_fierro')
    for u in (-10, -8, -6):
        maceta(P, r, u, 3.4, .35, .42, 'q_concreto', 'h_lavanda')


def moderna_2(P, r):
    # Caja de madera en voladizo sobre un zócalo de concreto
    terraza(P, -10, 12, -11, 4, .3, 'q_concreto', 'q_losa')
    muro_solo(P, -8, 0, -9, -1.5, .3, 3.2, 'w_perla')
    vidriera(P, 0, 9, -9, -2.5, .3, 2.9)
    losa(P, -8.4, 10.5, -10, 0, 3.2, .3, 'q_concreto', 'q_blanco')
    muros(P, r, -4, 11, -8, 3.2, 3.5, 3.1, 'w_tabla_m', est(w=2.3, zi=.3, zs=2.7, cruz=(3, 1), paso=3.7, marco='q_fierro', sill=None, luz=.3), lados='dai')
    q = dm.Pieza()
    vidriera(P, -4, 11, -8, 3.2, 3.5, 3.1, 'f')
    losa(P, -4.4, 11.4, -8.4, 4.1, 6.6, .32, 'q_blanco', 'q_madera')
    for u in (3, 8.5):
        poste(P, u, 2.4, .3, 3.5, .26, 'q_concreto')
    baranda(P, (-8.2, -.2), (-4.2, -.2), 3.5, 'q_fierro', .95, .9, False)
    pergola(P, -8.2, -4.2, -8, -.6, 3.5, 2.4, 'q_madera_c', 'h_seto2', r)


def moderna_3(P, r):
    # Pabellón de vidrio con techo de alas de cobre
    terraza(P, -12, 12, -9.5, 5, .5, 'w_campo', 'q_losa')
    gradas(P, -3, 3, 5, .5, 'q_losa')
    vidriera(P, -9, 9, -6.5, 1, .5, 3.4, paso=2.)
    muro_solo(P, -2, 2, -5.5, -3.5, .5, 5.6, 'w_campo')
    for s in (-1, 1):
        faldon(P, (s * 11.5, -3.4 if s < 0 else 8.5, 5.4), (s * 11.5, 8.5 if s < 0 else -3.4, 5.4), (0, 8.5 if s < 0 else -3.4, 4.1), (0, -3.4 if s < 0 else 8.5, 4.1), 'q_cobre')
        P.cara([(s * 11.5, -3.4, 5.15), (s * 11.5, 8.5, 5.15), (0, 8.5, 3.9), (0, -3.4, 3.9)], 'q_madera_c')
        for o in (-8.5, 3.4):
            P.cara([(s * 11.5, -o, 5.4), (0, -o, 4.1), (0, -o, 3.85), (s * 11.5, -o, 5.1)], 'q_cobre2')
        P.cara([(s * 11.5, -3.4, 5.4), (s * 11.5, 8.5, 5.4), (s * 11.5, 8.5, 5.12), (s * 11.5, -3.4, 5.12)], 'q_cobre2')
        for o in (-7.6, 2.6):
            poste(P, s * 10.4, o, .5, 5.15, .22, 'q_fierro')
        P.cara([(s * 9, -1, 3.9), (s * 9, -1, 5.), (0, -1, 3.95)], 'q_cristal')
        P.cara([(s * 9, 6.5, 3.9), (s * 9, 6.5, 5.), (0, 6.5, 3.95)], 'q_cristal')


def moderna_4(P, r):
    # Tres pisos escalonados con terrazas verdes
    terraza(P, -10, 10, -12, 4, .3, 'q_concreto', 'q_losa')
    for k, (u0, u1, o0, o1) in enumerate(((-8.5, 8.5, -10.5, 0), (-8.5, 4, -10.5, -2.6), (-3, 4, -10.5, -5))):
        z = .3 + 3.3 * k
        vidriera(P, u0, u1, o0, o1, z, 2.95, 'fdi')
        quad_atras = dm.Pieza()
        quad(quad_atras, -(u1 - u0) / 2, (u1 - u0) / 2, z, z + 2.95, 0, 'w_ladrillo2')
        une(P, quad_atras, (u0 + u1) / 2, o0, 0, 180)
        losa(P, u0 - .7, u1 + .7, o0 - .3, o1 + 1.3, z + 2.95, .35)
        for _ in range(12 if k < 2 else 0):
            u = r.uniform(u0, u1)
            mata(P, r, u, o1 + .9, z + 3.5, r.uniform(.3, .5), r.choice(['h_seto2', 'h_alamo', 'h_lavanda']))
    muro_solo(P, 4, 5.6, -10.5, -5, 3.6, 10.6, 'w_ladrillo2')


def moderna_5(P, r):
    # Casa redonda alrededor de un patio, con muro de barro y celosía
    terraza(P, -11, 11, -20, 4, .35, 'w_campo', 'q_losa')
    gradas(P, -2, 2, 4, .35, 'q_concreto')
    redondo(P, 0, -8.5, [(9.6, .3), (9.6, 3.6)], 'q_cristal', (28, 18, 12), liso=False)
    choca(-6.6, 6.6, -15.2, -1.9, .3, 3.6)
    choca(-9.2, 9.2, -11.5, -5.5, .3, 3.6)
    redondo(P, 0, -8.5, [(9.66, .3), (9.66, 3.6)], 'w_terra', (14, 9, 6), .9, 3.4)
    redondo(P, 0, -8.5, [(10.9, 3.35), (11.1, 3.6), (11.1, 3.9), (3.4, 4.7), (3.4, 4.3)], 'q_blanco', (28, 18, 12))
    redondo(P, 0, -8.5, [(9.6, 3.55), (10.9, 3.35)], 'q_madera_c', (28, 18, 12))
    redondo(P, 0, -8.5, [(3.4, 4.7), (0, 5.8)], 'q_inv', (16, 10, 8), liso=False)
    if kit.NIVEL < 2:
        for k in range(28):
            t = TAU * k / 28
            P.caja(9.72 * math.cos(t) - .06, 9.72 * math.cos(t) + .06, -8.5 + 9.72 * math.sin(t) - .06, -8.5 + 9.72 * math.sin(t) + .06, .3, 3.5, 'q_madera_o', sin='t')


for k, f in enumerate((moderna_1, moderna_2, moderna_3, moderna_4, moderna_5)):
    casona(f'moderna_{k + 1}', f)


# ---------------------------------------------------------------- 6. hacienda de arcos
def hacienda(P, r, muro='w_oxido', teja='q_teja', w=20., d=7.5, alas=(1, 1), espadana=0, torre=0, pretil=False, jamba='q_trim2', arcos=7, puerta='q_madera', flor='h_buga', zoclo='q_piedra', L=8.):
    z, h, p = .45, 4.3, 3.2
    e = est(w=1.15, zi=.7, zs=2.7, jamba=jamba, cruz=(3, 5), marco='q_madera_o', paso=3.4)
    u0, u1 = -w / 2, w / 2
    terraza(P, u0 - 6.5 * alas[0] - .8, u1 + 6.5 * alas[1] + .8, -d - 1., L + 1.2 if any(alas) else p + 1.4, z, 'q_piedra', 'q_losa2')
    gradas(P, -2, 2, L + 1.2 if any(alas) else p + 1.4, z)
    muros(P, r, u0, u1, -d, 0, z, h, muro, e, puertas={'f': (None, 2., 2.7, puerta, 'medio'), 'a': (None, 2.4, 2.7, 'vidrio', 'recto')})
    quad(P, u0, u1, z, z + .8, .03, zoclo)
    # Portal
    arqueria(P, u0, u1, p, z, z + (3.7 if pretil else 3.52), arcos, muro if r.random() < .5 else 'w_blanco', z + 2.1, .5, rosca=jamba)
    P.cara([(u0, -p + .1, z + 3.5), (u1, -p + .1, z + 3.5), (u1, 0, z + 3.5), (u0, 0, z + 3.5)], 'q_madera')
    if pretil:
        cornisa(P, u0, u1, -d, p, z + h, .2, .12, jamba)
        P.caja(u0, u1, p - .4, p, z + 3.7, z + h, muro)
        for a, b, c, g in ((u0, u1, p - .35, p), (u0, u1, -d, -d + .35), (u0, u0 + .35, -d, p), (u1 - .35, u1, -d, p)):
            P.caja(a, b, c, g, z + h + .2, z + h + 1., muro)
        for k in range(arcos + 1):
            u = u0 + .3 + (w - .6) * k / arcos
            redondo(P, u, p - .18, [(.2, z + h + 1.), (.28, z + h + 1.3), (.1, z + h + 1.6), (0, z + h + 1.8)], jamba, 6)
        zt = z + h
    else:
        zt = z + h
        dos_aguas(P, u0, u1, -d, 0, zt, d * .27, .5, teja, muro)
        tejaban(P, u0 - .4, u1 + .4, 0, p + .5, z + 3.6, z + h + .05, teja, 'q_madera_o')
    # Alas hacia el patio de enfrente
    for s, hay in zip((-1, 1), alas):
        if not hay:
            continue
        a, b = sorted((s * w / 2, s * (w / 2 + 6.5)))
        muros(P, r, a, b, -d, L, z, h - .2, muro, e, puertas={'i' if s > 0 else 'd': (1, 1.3, 2.3, puerta, 'recto')})
        if pretil:
            cornisa(P, a, b, -d, L, z + h - .2, .2, .12, jamba)
            for x0, x1, y0, y1 in ((a, b, L - .35, L), (a, b, -d, -d + .35), (a, a + .35, -d, L), (b - .35, b, -d, L)):
                P.caja(x0, x1, y0, y1, z + h, z + h + .7, muro)
        else:
            dos_aguas(P, a, b, -d, L, z + h - .2, 1.8, .5, teja, muro, 'o')
    if espadana:
        # Remate con campanas sobre la entrada
        o = p if pretil else -.1
        zz = zt + (1. if pretil else .2)
        for u in {1: (0,), 2: (-.75, .75), 3: (-1.5, 0, 1.5)}[espadana]:
            if kit.NIVEL == 0:
                q = dm.Pieza()
                q.vano(-.75, .75, zz, zz + 3., 0, 0, .8, zz + .8, zz + 1.7, muro, None, .6, 'medio')
                une(P, q, u, o)
                q = dm.Pieza()
                q.vano(-.75, .75, zz, zz + 3., 0, 0, .8, zz + .8, zz + 1.7, muro, None, .0, 'medio')
                une(P, q, u, o - .6, 0, 180)
            else:
                P.caja(u - .75, u + .75, o - .6, o, zz, zz + 3., muro)
                quad(P, u - .4, u + .4, zz + .8, zz + 2., o + .03, 'sombra')
            redondo(P, u, o - .3, [(.3, zz + 1.1), (.24, zz + 1.45), (.1, zz + 1.7), (0, zz + 1.72)], 'q_oro', (8, 5, 4))
        m = {1: .75, 2: 1.5, 3: 2.25}[espadana]
        ec.silueta(P, [(-m - .2, zz + 3.), (m + .2, zz + 3.), (m * .6, zz + 3.6), (0, zz + 4.3), (-m * .6, zz + 3.6)], o - .7, o + .1, jamba)
        for s in (-1, 1):
            P.caja(s * (m + .3) - .3, s * (m + .3) + .3, o - .65, o + .05, zz - .2, zz + 1.4, muro)
    if torre:
        s = torre
        a, b = sorted((s * (w / 2 + .2), s * (w / 2 + 6.3)))
        muros(P, r, a, b, -d + .2, -d + 5.9, z + h - .3, 3.6, muro, est(w=1., paso=6, jamba=jamba, marco='q_madera_o'))
        cornisa(P, a, b, -d + .2, -d + 5.9, z + h + 3.3, .25, .2, jamba)
        muros(P, r, a, b, -d + .2, -d + 5.9, z + h + 3.55, 3., muro, est(paso=2.05, w=1.2, zi=.8, zs=1.7, arco='medio', fondo='sombra', hondo=.5))
        cuatro_aguas(P, a, b, -d + .2, -d + 5.9, z + h + 6.55, 1.9, .5, teja, 'q_madera_o', remate='q_oro')
    # Fuente del patio
    if all(alas):
        redondo(P, 0, 6.2, [(1.7, z), (1.7, z + .6), (1.4, z + .6), (1.4, z + .4)], jamba, (12, 8, 6))
        redondo(P, 0, 6.2, [(1.42, z + .5), (0, z + .5)], 'q_agua', (12, 8, 6))
        redondo(P, 0, 6.2, [(.3, z + .3), (.18, z + 1.3), (.75, z + 1.6), (.7, z + 1.7), (0, z + 1.6)], jamba, (10, 6, 4))
    for k in range(4):
        maceta(P, r, u0 + w * (k + .5) / 4, p + .8, z, .34)
    enreda(P, r, u0 + w / arcos, p, z + .2, z + 3.9, 1.7, flor)


for k, a in enumerate((dict(espadana=3), dict(muro='w_maiz', teja='q_teja4', alas=(1, 0), torre=-1, flor='h_rosal3', jamba='q_trim'), dict(muro='w_anil', w=22., arcos=9, pretil=True, jamba='q_trim', alas=(0, 0), espadana=1, flor='h_amarilla', d=9.),
                       dict(muro='w_blanco', teja='q_teja2', w=18., arcos=5, alas=(1, 1), torre=1, flor='h_buga', L=6.5), dict(muro='w_rosa', w=17., arcos=5, alas=(0, 1), pretil=True, jamba='q_trim2', espadana=2, flor='h_jaca', puerta='q_verde'),
                       dict(muro='w_campo', teja='q_teja5', w=24., arcos=8, alas=(0, 0), flor='h_seto2', d=8.5, puerta='q_rojo'))):
    casona(f'hacienda_{k + 1}', lambda P, r, a=a: hacienda(P, r, **a))


# ---------------------------------------------------------------- 7. casona de vigas
def entramado(P, u0, u1, z0, z1, o, madera, n, tipo=0):
    """Vigas sobre un paño que ve al frente"""
    if kit.NIVEL > 1:
        return
    g = .2
    for z in (z0 + .1, z1 - .1, (z0 + z1) / 2 if tipo else z0 + .1):
        ec.viga(P, (u0, z), (u1, z), o, g, .08, madera)
    for k in range(n + 1):
        u = u0 + (u1 - u0) * k / n
        ec.viga(P, (u, z0), (u, z1), o, g, .08, madera)
    if kit.NIVEL == 0:
        for k in (0, n - 1):
            a, b = u0 + (u1 - u0) * k / n, u0 + (u1 - u0) * (k + 1) / n
            ec.viga(P, (a, z0) if k else (b, z0), (b, z1) if k else (a, z1), o, .16, .06, madera)


def vigas(P, r, bajo='w_campo', muro='w_crema', teja='q_teja3', madera='q_madera_o', w=15., d=9.5, s=1, hastiales=2, torre=False, puerta='q_madera'):
    z, h = .4, 3.3
    e = est(w=1.5, zs=2.4, marco='q_madera_o', cruz=(3, 3), paso=3., sill=None, luz=.25)
    u0, u1 = -w / 2, w / 2
    terraza(P, u0 - 1.2, u1 + 1.2, -d - 1.2, 4., z)
    gradas(P, -s * 1. - 1.4, -s * 1. + 1.4, 4., z)
    muros(P, r, u0, u1, -d, 0, z, h, bajo, e, puertas={'a': (None, 1.8, 2.4, 'vidrio', 'recto')})
    muros(P, r, u0 - .25, u1 + .25, -d - .25, .25, z + h, h - .3, muro, e)
    for giro, o, L in ((0, .25, w + .5), (180, d + .25, w + .5), (90, w / 2 + .25, d + .5), (-90, w / 2 + .25, d + .5)):
        q = dm.Pieza()
        entramado(q, -L / 2, L / 2, z + h, z + 2 * h - .3, 0, madera, max(2, round(L / 3.)) * 2)
        une(P, q, *((0, o if giro == 0 else -o) if giro in (0, 180) else (math.copysign(o, giro), -d / 2)), 0, giro)
    zt = z + 2 * h - .3
    dos_aguas(P, u0 - .25, u1 + .25, -d - .25, .25, zt, d * .62, .5, teja, muro, 'u', madera)
    # Hastiales al frente, de tamaños distintos
    for k in range(hastiales):
        g = (5.6, 4.2, 3.6)[k]
        c = s * (w / 2 - g / 2) if k == 0 else (-s * (w / 2 - g / 2) if k == 1 else 0)
        f = (2.2, 1.2, .9)[k]
        muros(P, r, c - g / 2, c + g / 2, -2, f, z, h, bajo, est(w=2.2, zs=2.4, zi=.6, cruz=(4, 3), marco='q_madera_o', paso=g, luz=.4, sill='q_trim2'), lados='fdi', ciego='di')
        muros(P, r, c - g / 2 - .15, c + g / 2 + .15, -2, f + .25, z + h, h - .3, muro, est(w=1.8, zs=2.3, cruz=(3, 3), marco='q_madera_o', paso=g + .3, sill=None), lados='fdi', ciego='di')
        entramado(P, c - g / 2 - .15, c + g / 2 + .15, z + h, zt, f + .25, madera, 4)
        dos_aguas(P, c - g / 2 - .15, c + g / 2 + .15, -d / 2, f + .25, zt, g * .82, .45, teja, muro, 'o', madera, ec.vidrio(r, .4))
        if kit.NIVEL == 0:
            for a, b in (((c - g * .3, zt + g * .32), (c + g * .3, zt + g * .32)), ((c, zt + g * .32), (c, zt + g * .78))):
                ec.viga(P, a, b, f + .25, .17, .08, madera)
    # Portalito de la entrada
    c = -s * 1.
    hoja = dm.Pieza()
    P.caja(c - .75, c + .75, 0, .06, z, z + 2.4, puerta, sin='a')
    P.caja(c - .95, c + .95, 0, .04, z, z + 2.6, 'q_trim2', sin='a')
    for q in (-1.3, 1.3):
        poste(P, c + q, 2.2, z, z + 2.6, .2, madera)
    dos_aguas(P, c - 1.5, c + 1.5, -.2, 2.4, z + 2.6, 1.4, .25, teja, muro, 'o', madera)
    chimenea(P, -s * (w / 2 + .3), -d * .45, -.5, zt + d * .62 + 1.6, 'w_ladrillo', 1.2, 1.9)
    chimenea(P, s * w * .12, -d * .6, zt + 2, zt + d * .62 + 1.2, 'w_ladrillo')
    if torre:
        torre_redonda(P, r, -s * (w / 2 - .2), .4, 2.3, z, 3, 3.2, bajo, teja, 5.4, dict(marco='q_madera_o'))
    enreda(P, r, s * w * .1, .02, z, z + 4.5, 2.2, 'h_seto2')


for k, a in enumerate((dict(), dict(bajo='w_ladrillo', muro='w_blanco', teja='q_teja2', s=-1, hastiales=3, w=17., madera='q_madera_o'), dict(bajo='w_campo2', muro='w_ocre', teja='q_teja', madera='q_rojo', torre=True, hastiales=1, w=14.),
                       dict(bajo='w_cantera2', muro='w_salvia', teja='q_teja3', madera='q_madera', s=-1, w=16., d=10.5), dict(bajo='w_campo', muro='w_blanco', teja='q_teja5', madera='q_verde', hastiales=2, torre=True, w=15.5, s=-1))):
    casona(f'vigas_{k + 1}', lambda P, r, a=a: vigas(P, r, **a))


# ---------------------------------------------------------------- 8. castillito de mansarda
def mansarda(P, r, muro='w_cantera', techo='q_patina', w=14., d=10.5, torres=(1, 1), R=2.3, jamba='q_trim', punta='', pisos=2, ladrillo=False, cupula=False):
    z, h = .9, 3.6
    e1, e2 = est(w=1.3, zi=.3, zs=2.8, jamba=jamba, cruz=(2, 4), arco='medio' if ladrillo else 'recto', luz=.25, paso=2.8), est(w=1.2, zi=.5, zs=2.6, jamba=jamba, cruz=(2, 4), paso=2.8)
    u0, u1 = -w / 2, w / 2
    terraza(P, u0 - 2 * R, u1 + 2 * R, -d - 1., 3.8, z, 'q_sillar')
    gradas(P, -2.2, 2.2, 3.8, z)
    for s in (-1, 1):
        baranda(P, (s * 2.3, 3.6), (s * (w / 2 + 2 * R - .2), 3.6), z, 'q_trim')
    muros(P, r, u0, u1, -d, 0, z, h, muro, e1, puertas={'f': (None, 1.8, 2.7, 'q_madera_o', 'medio'), 'a': (None, 1.8, 2.7, 'vidrio', 'medio')})
    zt = z + h
    for _ in range(pisos - 1):
        P.caja(u0 - .1, u1 + .1, -d - .1, .1, zt - .12, zt + .1, jamba)
        muros(P, r, u0, u1, -d, 0, zt, h - .2, muro, e2)
        zt += h - .2
    # Cuerpo del centro, un poco salido
    c = 2.4
    muros(P, r, -c, c, -1, .7, z + h, h - .2, muro, est(w=1.7, zi=.15, zs=2.6, jamba=jamba, cruz=(2, 4), paso=9, arco='medio'), lados='fdi', ciego='di')
    ec.balcon(P, -1.5, 1.5, z + h + .12, .7, .9, 'q_fierro', 'q_trim2') if kit.NIVEL == 0 else P.caja(-1.5, 1.5, .7, 1.6, z + h - .05, z + h + .9, 'q_fierro')
    cornisa(P, u0, u1, -d, 0, zt, .35, .4, 'q_trim')
    zt += .35
    m = 3.3
    P.tronco((u0 - .15, u1 + .15, -d - .15, .15), zt, (u0 + .9, u1 - .9, -d + .9, -.9), zt + m, techo)
    P.tronco((u0 + .75, u1 - .75, -d + .75, -.75), zt + m, (u0 + 3, u1 - 3, -d / 2 - .3, -d / 2 + .3), zt + m + 1.1, techo)
    P.caja(u0 + .8, u1 - .8, -d + .8, -.8, zt + m - .06, zt + m + .14, 'q_cobre2')
    n = max(2, round(w / 3.6))
    for k in range(n):
        u = u0 + w * (k + .5) / n
        if abs(u) > c:
            buhardilla(P, r, u, -.05, zt + .15, jamba, techo, 1.4, 1.6, 1.7)
            q = dm.Pieza()
            buhardilla(q, r, 0, 0, zt + .15, jamba, techo, 1.4, 1.6, 1.7)
            une(P, q, u, -d + .05, 0, 180)
    P.caja(-c - .1, c + .1, -2, .8, zt - .35, zt + .1, 'q_trim')
    muros(P, r, -c + .4, c - .4, -2.4, .7, zt, 2.6, muro, est(w=1.4, zi=.5, zs=1.5, arco='medio', paso=9, jamba=jamba), lados='fdi', ciego='di')
    dos_aguas(P, -c + .2, c - .2, -3., .8, zt + 2.6, 1.7, .3, techo, jamba, 'o', 'q_trim')
    for s, hay in zip((-1, 1), torres):
        if hay:
            torre_redonda(P, r, s * (w / 2 + R * .35), -.6, R, z, pisos + (1 if hay > 1 else 0), h, muro, techo, 5.8 if not cupula else 3.6, dict(marco=jamba), cupula=cupula)
            torre_redonda(P, r, s * (w / 2 + R * .35), -d + .6, R * .85, z, pisos, h, muro, techo, 4.8 if not cupula else 3., dict(marco=jamba), cupula=cupula)
        chimenea(P, s * w * .27, -d * .55, zt + m - 1, zt + m + 2.6, 'w_ladrillo', 1.5, .8)


for k, a in enumerate((dict(), dict(muro='w_ladrillo', techo='q_teja3', w=15., torres=(1, 0), R=2.6, ladrillo=True), dict(muro='w_rosada', techo='q_cobre', w=13., torres=(0, 2), R=2.4, cupula=True), dict(muro='w_perla', techo='q_teja3', w=18., d=11., torres=(0, 0), pisos=2),
                       dict(muro='w_gris', techo='q_patina2', w=16., torres=(2, 1), R=2.5), dict(muro='w_crema', techo='q_cobre2', w=14.5, torres=(1, 1), R=2.2, cupula=True))):
    casona(f'mansarda_{k + 1}', lambda P, r, a=a: mansarda(P, r, **a))


# ---------------------------------------------------------------- 9. chalet de montaña
def chalet(P, r, madera='w_tabla_m', piedra='w_campo', teja='q_teja3', w=13., d=11., balcones=1, flor='h_rosal', ventanal=True):
    z, h = .5, 3.1
    u0, u1 = -w / 2, w / 2
    terraza(P, u0 - 1.8, u1 + 1.8, -d - 1., 4.4, z, 'q_piedra', 'q_losa')
    gradas(P, u1 - 3.6, u1 - .6, 4.4, z, 'q_piedra')
    e = est(w=1.2, marco='q_trim', postigo='q_madera_o', sill='q_madera', paso=3.1, zs=2.3)
    muros(P, r, u0, u1, -d, 0, z, h, piedra, est(w=1.7, zs=2.3, cruz=(3, 2), paso=3.3, sill='q_trim2', luz=.3), puertas={'f': (3, 1.4, 2.2, 'q_madera', 'recto')})
    muros(P, r, u0 - .3, u1 + .3, -d - .3, .3, z + h, h, madera, e, puertas={'f': (1, 1.8, 2.3, 'vidrio_luz', 'recto')})
    zt, alto = z + 2 * h, w * .36
    dos_aguas(P, u0 - .3, u1 + .3, -d - .3, .3, zt, alto, 1.5, teja, madera, 'o', 'q_madera_o')
    if ventanal:
        o = .36
        P.cara([(x, -o, y) for x, y in ((-w * .27, zt - .4), (w * .27, zt - .4), (w * .27, zt + alto * .4), (0, zt + alto * .84), (-w * .27, zt + alto * .4))], 'q_cristal')
        if kit.NIVEL == 0:
            for x in (-w * .27, -w * .135, 0, w * .135, w * .27):
                ec.viga(P, (x, zt - .4), (x, zt + alto * (.84 - abs(x) / (w * .27) * .44)), o, .12, .08, 'q_madera_o')
            ec.viga(P, (-w * .27, zt + .8), (w * .27, zt + .8), o, .12, .08, 'q_madera_o')
    for k in range(balcones + 1):
        zb = z + h + k * 3. if k == 0 else zt - .5
        a = w / 2 if k == 0 else w * .32
        if k > balcones - 1 and k:
            break
        P.caja(-a, a, .3, 1.75, zb - .18, zb, 'q_madera')
        baranda(P, (-a, 1.65), (a, 1.65), zb, 'q_madera', .95, .28, False)
        for s in (-1, 1):
            baranda(P, (s * a, .3), (s * a, 1.65), zb, 'q_madera', .95, .28, False)
        for q in range(7):
            mata(P, r, -a + 2 * a * (q + .5) / 7, 1.8, zb + 1., .36, flor)
    for s in (-1, 1):
        poste(P, s * (w / 2 - .2), 1.5, z, z + h, .24, 'q_madera_o')
    chimenea(P, u0 + 2, -d * .6, zt, zt + alto + 1.5, piedra, 1.3, 1.1)
    P.caja(u1 + .5, u1 + 1.4, -d + 1, -d + 5, z, z + 1.5, 'q_madera')


for k, a in enumerate((dict(), dict(madera='w_tabla_o', teja='q_teja2', w=15., piedra='w_blanco', flor='h_buga', ventanal=False), dict(madera='w_tabla_r', teja='q_teja5', w=12., piedra='w_campo2', flor='h_rosal3'))):
    casona(f'chalet_{k + 1}', lambda P, r, a=a: chalet(P, r, **a))


# ---------------------------------------------------------------- 10. casa de la rotonda
def rotonda(P, r, muro='w_blanco', techo='q_patina', R=6.4, brazo=6., cols=10, piedra='q_trim'):
    z, h, o = 1., 3.7, -R - 2.8
    terraza(P, -R - brazo - 1, R + brazo + 1, o - R * .8 - 1.2, 0, z, 'q_sillar')
    terraza(P, -4.2, 4.2, 0, 1.2, z, 'q_sillar')
    gradas(P, -3.6, 3.6, 1.2, z)
    for s in (-1, 1):
        a, b = sorted((s * (R - 1.2), s * (R + brazo)))
        muros(P, r, a, b, o - 3.8, o + 3.8, z, h, muro, est(w=1.4, zi=.4, zs=2.8, jamba=piedra, cruz=(2, 4)))
        cornisa(P, a, b, o - 3.8, o + 3.8, z + h, .3, .3, piedra)
        cuatro_aguas(P, a, b, o - 3.8, o + 3.8, z + h + .3, 1.7, .15, techo, piedra)
    e = dict(marco=piedra)
    redondo(P, 0, o, [(R, z), (R, z + 2 * h), (R + .5, z + 2 * h + .1), (R + .5, z + 2 * h + .6), (R - .4, z + 2 * h + .7), (R - .4, z + 2 * h + 1.5), (R - .1, z + 2 * h + 1.6)], muro, (28, 18, 12))
    choca(-R * .8, R * .8, o - R * .8, o + R * .8, z, z + 2 * h)
    for p in range(2):
        for k in range(12):
            t = TAU * k / 12 + math.pi / 2
            c, s = math.cos(t), math.sin(t)
            if p == 0 and k == 0:
                continue
            for g, a, m in ((.78, .03, piedra), (.6, .07, ec.vidrio(r, .3))):
                if g > .7 and kit.NIVEL:
                    continue
                e = .16 if g > .7 else 0
                P.cara([((R + a) * c - s * q * g, -(o + (R + a) * s + c * q * g), z + p * h + zz) for q, zz in ((-1, .6 - e), (1, .6 - e), (1, 2.8 + e), (-1, 2.8 + e))], m)
    P.caja(-.8, .8, o + R - .3, o + R + .06, z, z + 2.8, 'q_verde')
    # Corredor de columnas alrededor del frente
    for k in range(cols):
        t = math.pi * (k + .5) / cols
        columna(P, (R + 2.3) * math.cos(t), o + (R + 2.3) * math.sin(t), z, h - .4, .26, 'q_marmol', (8, 5, 4))
    redondo(P, 0, o, [(R, z + h + .1), (R + 2.7, z + h + .1), (R + 2.7, z + h - .4), (R, z + h - .4)], piedra, (24, 16, 10), -math.pi / 2, math.pi / 2, liso=False)
    redondo(P, 0, o, domo(R - .1, z + 2 * h + 1.5, R * .82, 8, .9), techo, (28, 18, 12))
    zz = z + 2 * h + 1.3 + R * .82
    redondo(P, 0, o, [(.95, zz), (.9, zz + 1.4), (1.15, zz + 1.5), (.1, zz + 2.6), (0, zz + 3.4)], 'q_oro', (12, 8, 5))
    for s in (-1, 1):
        maceta(P, r, s * 4., .6, z, .45, 'q_marmol')


casona('rotonda_1', lambda P, r: rotonda(P, r))
casona('rotonda_2', lambda P, r: rotonda(P, r, 'w_rosada', 'q_cobre', 5.6, 7.5, 9))


# ---------------------------------------------------------------- 11. de galerías
def galerias(P, r, muro='w_ladrillo', techo='q_teja3', w=15., d=10., hierro='q_verde', columnas=7, atras=True, postigo='q_verde', dos=True, buhardas=3, flor='h_seto2'):
    z, h = .8, 3.7
    e = est(w=1.25, zi=.1, zs=2.8, postigo=postigo, cruz=(2, 4), sill=None, paso=w / columnas * 1.3, jamba='q_trim')
    u0, u1, g = -w / 2, w / 2, 2.6
    terraza(P, u0 - .3, u1 + .3, -d - (g if atras else .5), g + .2, z, 'q_piedra', 'q_losa')
    gradas(P, -1.7, 1.7, g + .2, z)
    for p in range(2):
        muros(P, r, u0, u1, -d, 0, z + h * p, h, muro, e, puertas={'f': (None, 1.4, 2.8, 'q_madera_o' if p == 0 else 'vidrio', 'recto')})
    zt = z + 2 * h
    for lado in (0, 1) if atras else (0,):
        q = dm.Pieza()
        for p in range(2 if dos else 1):
            zz = z + h * p
            if p:
                q.caja(u0 - .2, u1 + .2, 0, g, zz - .16, zz, 'q_trim')
                baranda(q, (u0, g - .12), (u1, g - .12), zz, hierro, .95, .22 if lado == 0 else .5, False)
            for k in range(columnas + 1):
                u = u0 + w * k / columnas
                poste(q, u, g - .12, zz, zz + h - .15, .13, hierro)
                if kit.NIVEL == 0 and k < columnas and lado == 0:
                    a = w / columnas
                    # Guardapolvo de hierro calado, en arco
                    for i in range(6):
                        x0, x1 = u + a * i / 6, u + a * (i + 1) / 6
                        f = lambda x: zz + h - .22 - .55 * abs(2 * (x - u) / a - 1) ** 2
                        q.cara([(x0, -(g - .12), f(x0)), (x1, -(g - .12), f(x1)), (x1, -(g - .12), f(x1) + .14), (x0, -(g - .12), f(x0) + .14)], hierro)
            quad(q, u0, u1, zz + h - .2, zz + h - .02, g - .1, hierro)
        une(P, q, 0, 0 if lado == 0 else -d, 0, 180 * lado)
    if not dos:
        for lado in (0, 1) if atras else (0,):
            q = dm.Pieza()
            tejaban(q, u0 - .3, u1 + .3, 0, g + .3, z + h - .2, z + h + .7, techo, 'q_trim')
            une(P, q, 0, 0 if lado == 0 else -d, 0, 180 * lado)
    a, b = (-d - (g if atras and dos else 0), g if dos else 0)
    cuatro_aguas(P, u0, u1, a, b, zt, (b - a) * .3, .5, techo, 'q_trim')
    for k in range(buhardas):
        u = (k - (buhardas - 1) / 2) * 4.2
        buhardilla(P, r, u, b - 1.3, zt + .55, 'q_trim', techo, 1.5, 2.6, 1.5)
    for s in (-1, 1):
        chimenea(P, s * (w / 2 - .6), -d / 2, zt, zt + (b - a) * .3 + 1.3, muro, .9, 1.4)
    if flor:
        enreda(P, r, u0 + .6, g, z, z + 6.4, 1.2, flor)
        for k in range(6):
            mata(P, r, u0 + 1.2 + k * (w - 2.4) / 5, g + .1, z + h + .4 if dos else .6, .34, flor)


for k, a in enumerate((dict(), dict(muro='w_crema', techo='q_teja2', hierro='q_fierro', postigo='q_azul', w=17., columnas=8, flor='h_buga'), dict(muro='w_salvia', techo='q_patina', hierro='q_trim', postigo='q_trim', w=13., columnas=5, atras=False, flor='h_rosal2', buhardas=1),
                       dict(muro='w_terra', techo='q_teja', hierro='q_azul', postigo='q_azul', w=16., dos=False, columnas=6, flor='h_amarilla', buhardas=2), dict(muro='w_tabla_b', techo='q_teja3', hierro='q_trim', postigo='q_fierro', w=18., d=11., columnas=7, flor='h_jaca'))):
    casona(f'galeria_{k + 1}', lambda P, r, a=a: galerias(P, r, **a))


# ---------------------------------------------------------------- dependencias
def suelto(nombre, arma, choque='caja', **k):
    semilla = sum(ord(c) * (i + 5) for i, c in enumerate(nombre))

    def hace():
        P = dm.Pieza()
        arma(P, random.Random(semilla))
        return P
    C.modelo(nombre, hace, choque=choque, cimiento=None, grupo='unico', **k)


def caballeriza(P, r, muro, teja, puertas, w=17., d=6.5, cupula=True, alto=2.6):
    z, h = .2, 3.
    terraza(P, -w / 2 - .4, w / 2 + .4, -d - .4, 2.4, z, 'q_piedra', 'q_losa2')
    n = round(w / 3.2)
    a = w / n
    muros(P, r, -w / 2, w / 2, -d, 0, z, h, muro, est(w=.9, zi=1.3, zs=2.2, cruz=(2, 2), jamba='q_trim'), lados='dai')
    q = dm.Pieza()
    quad(P, -w / 2, w / 2, z, z + h, 0, muro)
    for k in range(n):
        u = -w / 2 + a * (k + .5)
        if k == n // 2:
            P.caja(u - 1.35, u + 1.35, 0, .06, z, z + 2.8, 'q_trim', sin='a'), quad(P, u - 1.2, u + 1.2, z, z + 2.65, .08, 'sombra')
            continue
        # Media puerta abierta arriba
        P.caja(u - .8, u + .8, 0, .06, z, z + 2.45, 'q_trim', sin='a'), quad(P, u - .65, u + .65, z + 1.3, z + 2.3, .08, 'sombra')
        P.caja(u - .68, u + .68, .06, .13, z + .05, z + 1.3, puertas, sin='a')
        if kit.NIVEL == 0:
            for t0, t1 in (((-.6, .15), (.6, 1.2)), ((-.6, 1.2), (.6, .15))):
                ec.viga(P, (u + t0[0], z + t0[1]), (u + t1[0], z + t1[1]), .13, .1, .03, 'q_trim')
    dos_aguas(P, -w / 2, w / 2, -d, 0, z + h, alto, .6, teja, muro, 'u', 'q_trim', 'sombra')
    dos_aguas(P, -a / 2 - .5, a / 2 + .5, -d / 2, .5, z + h, alto * .8, .3, teja, muro, 'o', 'q_trim', 'q_madera_o')
    if cupula:
        P.caja(-.8, .8, -d / 2 - .8, -d / 2 + .8, z + h + alto - .5, z + h + alto + .9, 'q_trim')
        cuatro_aguas(P, -.8, .8, -d / 2 - .8, -d / 2 + .8, z + h + alto + .9, .9, .25, 'q_patina', 'q_trim', remate='q_oro')
    for u in (-w * .36, w * .3):
        redondo(P, u, 1.4, [(.75, z), (.75, z + 1.2), (0, z + 1.2)], 'q_paja', (10, 6, 4))


casona('caballeriza_1', lambda P, r: caballeriza(P, r, 'w_tabla_r', 'q_teja3', 'q_verde'))
casona('caballeriza_2', lambda P, r: caballeriza(P, r, 'w_campo', 'q_teja', 'q_azul', 20., 7., False, 2.2))
casona('caballeriza_3', lambda P, r: caballeriza(P, r, 'w_tabla_b', 'q_patina', 'q_rojo', 14.))


def invernadero(P, r, w, d, h, fierro='q_trim', base='w_ladrillo', cupula=False):
    """De vidrio con costillas; techo curvo"""
    z = .7
    P.caja(-w / 2, w / 2, -d, 0, -2.5, z, base)
    choca(-w / 2, w / 2, -d, 0, -2, z + h)
    perfil = [(-d / 2, z), (-d / 2, z + h * .62), (-d * .42, z + h * .8), (-d * .25, z + h * .95), (0, z + h)]
    perfil += [(-a, b) for a, b in perfil[-2::-1]]
    n = max(3, round(w / 1.5))
    for (a, b), (c, e) in zip(perfil, perfil[1:]):
        if kit.NIVEL == 2:
            P.cara([(-w / 2, d / 2 + a, b), (w / 2, d / 2 + a, b), (w / 2, d / 2 + c, e), (-w / 2, d / 2 + c, e)], 'q_inv')
            continue
        for k in range(n):
            u0, u1 = -w / 2 + w * k / n, -w / 2 + w * (k + 1) / n
            P.cara([(u0, d / 2 + a, b), (u1, d / 2 + a, b), (u1, d / 2 + c, e), (u0, d / 2 + c, e)], 'q_inv' if (k + int(b * 7)) % 3 else 'q_inv2')
    for s in (-1, 1):
        P.cara([(s * w / 2, d / 2 + a, b) for a, b in perfil], 'q_inv')
    if kit.NIVEL < 2:
        for k in range(n + 1):
            u = -w / 2 + w * k / n
            P.tubo([(u, d / 2 + a * 1.012, b + .02) for a, b in perfil], [.05] * len(perfil), fierro, 4)
        for a, b in perfil[1:-1]:
            P.tubo([(-w / 2, d / 2 + a * 1.012, b + .02), (w / 2, d / 2 + a * 1.012, b + .02)], [.05, .05], fierro, 4)
        P.caja(-.9, .9, -.05, .5, 0, 2.6, fierro), quad(P, -.7, .7, .05, 2.4, .52, 'q_inv2')
        gradas(P, -.9, .9, .5, .5, 'q_trim2')
        for k in range(8):
            mata(P, r, r.uniform(-w / 2 + .6, w / 2 - .6), -d - .5 if k % 2 else .6, .4, r.uniform(.4, .7), r.choice(['h_seto2', 'h_rosal', 'h_lavanda']))
    if cupula:
        o = -d / 2
        redondo(P, 0, o, [(d * .26, z + h * .85), (d * .26, z + h * 1.2)], 'q_inv', (12, 10, 6), liso=False)
        redondo(P, 0, o, domo(d * .28, z + h * 1.2, d * .24, 5, .1), 'q_inv2', (12, 10, 6), liso=False)
        redondo(P, 0, o, [(d * .29, z + h * 1.17), (d * .29, z + h * 1.23)], fierro, (12, 10, 6), liso=False)
        redondo(P, 0, o, [(.1, z + h * 1.2 + d * .24), (.05, z + h * 1.2 + d * .24 + 1.2)], fierro, 5)


casona('invernadero_1', lambda P, r: invernadero(P, r, 9., 5., 3.6))
casona('invernadero_2', lambda P, r: invernadero(P, r, 12., 6., 4., 'q_verde', 'w_campo', True))
casona('invernadero_3', lambda P, r: invernadero(P, r, 7., 4.4, 3.2, 'q_fierro', 'w_blanco'))


def cochera(P, r, muro, teja, hoja, w=9., estilo=0):
    z, d, h = .15, 6.5, 2.9
    terraza(P, -w / 2 - .2, w / 2 + .2, -d - .2, 1., z)
    muros(P, r, -w / 2, w / 2, -d, 0, z, h, muro, est(w=.9, zi=1.2, zs=2.1), lados='dai')
    a = w / 3
    for k in range(3):
        u = -w / 2 + a * (k + .5)
        if kit.NIVEL == 0:
            P.vano(u - a / 2, u + a / 2, z, z + h, 0, u, 2.4, z, z + 1.9, muro, hoja, .3, 'bajo')
        else:
            quad(P, u - a / 2, u + a / 2, z, z + h, 0, muro), quad(P, u - 1.2, u + 1.2, z, z + 2.2, .04, hoja)
    if estilo:
        cuatro_aguas(P, -w / 2, w / 2, -d, 0, z + h, 2., .5, teja, 'q_trim')
        redondo(P, 0, -d / 2, [(.5, z + h + 1.6), (.5, z + h + 2.6), (.75, z + h + 2.6), (0, z + h + 3.6)], 'q_trim', (8, 6, 4))
    else:
        dos_aguas(P, -w / 2, w / 2, -d, 0, z + h, 2.6, .45, teja, muro, 'u', 'q_trim')
        buhardilla(P, r, 0, -.8, z + h + .5, muro, teja)


casona('cochera_1', lambda P, r: cochera(P, r, 'w_ladrillo2', 'q_teja3', 'q_verde'))
casona('cochera_2', lambda P, r: cochera(P, r, 'w_crema', 'q_teja', 'q_madera', 9.6, 1))
casona('cochera_3', lambda P, r: cochera(P, r, 'w_campo', 'q_teja2', 'q_azul', 8.7))


def casita(P, r, muro, teja, postigo, w=7.5, d=5.5, modo=0):
    z, h = .3, 2.8
    terraza(P, -w / 2 - .5, w / 2 + .5, -d - .5, 2.6, z)
    muros(P, r, -w / 2, w / 2, -d, 0, z, h, muro, est(w=1., zs=2.1, postigo=postigo, paso=2.5), puertas={'f': (None, 1.1, 2.2, postigo, 'recto')})
    if modo == 0:
        dos_aguas(P, -w / 2, w / 2, -d, 0, z + h, 2.8, .45, teja, muro, 'u')
    elif modo == 1:
        dos_aguas(P, -w / 2, w / 2, -d, 0, z + h, 3.2, .5, teja, muro, 'o', ventana='vidrio')
    else:
        cuatro_aguas(P, -w / 2, w / 2, -d, 0, z + h, 2.2, .6, teja)
    for u in (-w / 2 + .2, w / 2 - .2):
        poste(P, u, 2.1, z, z + 2.3, .15, 'q_madera')
    tejaban(P, -w / 2 - .1, w / 2 + .1, 0, 2.3, z + 2.2, z + 2.75, teja)
    chimenea(P, w * .28, -d * .5, z + h + .6, z + h + 3.6, 'w_campo')
    enreda(P, r, -w / 2 + .4, 0, z, z + 2.6, 1.4, r.choice(['h_buga', 'h_rosal', 'h_seto2']), n=16)


casona('casita_1', lambda P, r: casita(P, r, 'w_blanco', 'q_teja', 'q_azul'))
casona('casita_2', lambda P, r: casita(P, r, 'w_campo', 'q_teja3', 'q_rojo', 6.8, 6.5, 1))
casona('casita_3', lambda P, r: casita(P, r, 'w_maiz', 'q_teja2', 'q_verde', 8.2, 6., 2))
casona('casita_4', lambda P, r: casita(P, r, 'w_tabla_a', 'q_teja3', 'q_trim', 7., 5.5, 1))


def quiosco(P, r, R=2.6, lados=8, techo='q_patina', col='q_trim', piso='q_losa', alto=1.9, z=.55, celosia=True):
    redondo(P, 0, 0, [(R + .35, -2.), (R + .35, z), (0, z)], 'q_piedra' if piso == 'q_losa' else 'q_madera', lados, giro=TAU / lados / 2, liso=False)
    for k in range(lados):
        t = TAU * (k + .5) / lados + math.pi / 2 + TAU / lados / 2 * 0
        u, o = R * math.cos(t), R * math.sin(t)
        poste(P, u, o, z, z + 2.7, .16, col)
        t2 = TAU * (k + 1.5) / lados + math.pi / 2
        if celosia and k != lados - 1:
            baranda(P, (u, o), (R * math.cos(t2), R * math.sin(t2)), z, col, .85, .24, False)
    redondo(P, 0, 0, [(R + .1, z + 2.45), (R + .1, z + 2.75)], col, lados, giro=TAU / lados / 2, liso=False)
    redondo(P, 0, 0, [(R + .55, z + 2.7), (R * .5, z + 2.7 + alto * .62), (.12, z + 2.7 + alto)], techo, lados, giro=TAU / lados / 2, liso=False)
    redondo(P, 0, 0, [(.12, z + 2.6 + alto), (.22, z + 2.95 + alto), (0, z + 3.7 + alto)], 'q_oro', 5)
    gradas(P, -.8, .8, R * .95, z)


suelto('quiosco_1', lambda P, r: quiosco(P, r))
suelto('quiosco_2', lambda P, r: quiosco(P, r, 2.3, 6, 'q_teja3', 'q_madera_o', 'q_madera', 2.4))
suelto('quiosco_3', lambda P, r: quiosco(P, r, 3.1, 8, 'q_cobre', 'q_verde', 'q_losa', 2.2))


def templete(P, r, R=3., n=8, h=3.8, techo='q_patina'):
    for k in range(3):
        redondo(P, 0, 0, [(R + 1.3 - .4 * k, .2 * k - (1.5 if k == 0 else 0)), (R + 1.3 - .4 * k, .2 * (k + 1)), (0, .2 * (k + 1))], 'q_marmol', (20, 14, 8), liso=False)
    for k in range(n):
        t = TAU * (k + .5) / n
        columna(P, R * math.cos(t), R * math.sin(t), .6, h, .24, 'q_marmol', (8, 6, 4))
    redondo(P, 0, 0, [(R - .4, .6 + h), (R + .45, .6 + h), (R + .45, 1.2 + h), (R + .1, 1.3 + h)], 'q_marmol', (20, 14, 8))
    redondo(P, 0, 0, domo(R + .15, 1.25 + h, R * .85, 6, .2), techo, (20, 14, 8))
    redondo(P, 0, 0, [(.2, 1.2 + h + R * .85), (.3, 1.6 + h + R * .85), (0, 2.3 + h + R * .85)], 'q_oro', 6)


suelto('templete_1', lambda P, r: templete(P, r), 'malla')
suelto('templete_2', lambda P, r: templete(P, r, 2.4, 6, 3.3, 'q_cobre'), 'malla')


def en_pergola(P, r, w, d, mat, flor):
    P.caja(-w / 2, w / 2, -d / 2, d / 2, -1.5, .12, 'q_piedra', 'q_losa')
    for k in range(3):
        for o in (-d / 2 + .3, d / 2 - .3):
            poste(P, -w / 2 + .3 + (w - .6) * k / 2, o, .1, 2.7, .26, mat)
    for o in (-d / 2 + .3, d / 2 - .3):
        P.caja(-w / 2 - .3, w / 2 + .3, o - .1, o + .1, 2.7, 2.95, 'q_madera')
    for k in range(round(w / .6)):
        u = -w / 2 + .3 + .6 * k
        P.caja(u - .05, u + .05, -d / 2 - .4, d / 2 + .4, 2.95, 3.1, 'q_madera', sin='a')
    for _ in range(round(w * d * .5)):
        mata(P, r, r.uniform(-w / 2, w / 2), r.uniform(-d / 2, d / 2), 3.1, r.uniform(.35, .65), flor if r.random() < .6 else 'h_seto2', .5)
    P.caja(-1.1, 1.1, -.5, .5, .72, .8, 'q_madera_c')
    for s in (-.8, .8):
        P.caja(s - .06, s + .06, -.35, .35, .1, .72, 'q_madera')
    for o in (-.9, .9):
        P.caja(-1., 1., o - .16, o + .16, .42, .5, 'q_madera_c')


suelto('pergola_1', lambda P, r: en_pergola(P, r, 7., 3.6, 'q_marmol', 'h_buga'), None)
suelto('pergola_2', lambda P, r: en_pergola(P, r, 5.5, 3.4, 'q_madera_o', 'h_jaca'), None)
suelto('pergola_3', lambda P, r: en_pergola(P, r, 8.5, 3.2, 'q_piedra', 'h_rosal3'), None)


# ---------------------------------------------------------------- portones (el paso mide 4.4 m; o es hacia la calle)
def hoja_reja(P, s, w=2.1, h=2.2, mat='q_fierro', abre=65):
    """Hoja de reja abierta hacia adentro"""
    q = dm.Pieza()
    q.caja(0, w, -.03, .03, .15, .22, mat), q.caja(0, w, -.03, .03, 1.1, 1.15, mat)
    if kit.NIVEL == 0:
        for k in range(12):
            u = w * k / 11
            q.caja(u - .015, u + .015, -.015, .015, .1, h - .35 * abs(1 - k / 11) + .25 * (k / 11), mat, sin='tia')
    q.caja(0, w, -.03, .03, h - .3, h - .24, mat)
    t = math.radians(abre)
    q.v = [(x * math.cos(t), x * math.sin(t) + y, z) for x, y, z in q.v]
    if s > 0:
        q.v = [(-x, y, z) for x, y, z in q.v]
    une(P, q, -s * 0 + s * 2.2, 0)


def pilar(P, u, o, h, g, mat, tapa='q_trim2', bola=None, luz=False):
    P.caja(u - g / 2, u + g / 2, o - g / 2, o + g / 2, -1., h, mat)
    P.caja(u - g / 2 - .1, u + g / 2 + .1, o - g / 2 - .1, o + g / 2 + .1, h, h + .18, tapa)
    if bola:
        redondo(P, u, o, [(.12, h + .18), (.14, h + .3), (.32, h + .55), (.34, h + .72), (.2, h + .95), (0, h + 1.)], bola, (8, 6, 4))
    if luz:
        P.caja(u - .16, u + .16, o - .16, o + .16, h + .2, h + .62, 'q_luz')
        P.tronco((u - .26, u + .26, o - .26, o + .26), h + .62, (u - .05, u + .05, o - .05, o + .05), h + .9, 'q_fierro')


def porton_1(P, r):
    for s in (-1, 1):
        pilar(P, s * 2.65, 0, 2.9, .85, 'q_sillar', 'q_trim', 'q_trim'), hoja_reja(P, s)


def porton_2(P, r):
    # Arco encalado con tejas
    if kit.NIVEL == 0:
        q = dm.Pieza()
        q.vano(-3.3, 3.3, 0, 4.2, .35, 0, 4.4, 0, 1.75, 'q_blanco', None, .7, 'medio')
        P.v, P.f, P.m, P.uv, P.liso = q.v, q.f, q.m, q.uv, q.liso
        q = dm.Pieza()
        q.vano(-3.3, 3.3, 0, 4.2, .35, 0, 4.4, 0, 1.75, 'q_blanco', None, 0, 'medio')
        une(P, q, 0, 0, 0, 180)
        for s in (-1, 1):
            quad_ = dm.Pieza()
            quad(quad_, -.35, .35, 0, 4.2, 3.3, 'q_blanco')
            une(P, quad_, 0, 0, 0, 90 * s)
    else:
        for s in (-1, 1):
            P.caja(*sorted((s * 2.2, s * 3.3)), -.35, .35, 0, 4.2, 'q_blanco')
        P.caja(-2.2, 2.2, -.35, .35, 3.6, 4.2, 'q_blanco')
    dos_aguas(P, -3.4, 3.4, -.35, .35, 4.2, .45, .3, 'q_teja', 'q_blanco', 'u', 'q_madera')
    for s in (-1, 1):
        hoja_reja(P, s, 2.1, 2.1, 'q_madera_o', 80)
        farolito(P, s * 2.75, .36, 2.2)


def porton_3(P, r):
    for s in (-1, 1):
        pilar(P, s * 2.65, 0, 2.5, .8, 'w_ladrillo', 'q_trim2', None, True), hoja_reja(P, s, 2.1, 1.9)


def porton_4(P, r):
    # De rancho: dos postes de tronco y una viga con herradura
    for s in (-1, 1):
        redondo(P, s * 2.7, 0, [(.24, -1.), (.21, 4.4), (0, 4.45)], 'q_madera', (8, 6, 4))
        q = dm.Pieza()
        q.caja(0, 2.2, -.04, .04, 1.2, 1.32, 'q_blanco'), q.caja(0, 2.2, -.04, .04, .3, .42, 'q_blanco'), q.caja(0, .12, -.05, .05, .1, 1.5, 'q_blanco'), q.caja(2.08, 2.2, -.05, .05, .1, 1.5, 'q_blanco')
        ec.viga(q, (.1, .36), (2.1, 1.26), .04, .12, .03, 'q_blanco')
        t = 1.2
        q.v = [((x * math.cos(t)) * -s, x * math.sin(t) + y, z) for x, y, z in q.v]
        une(P, q, s * 2.5, 0)
    P.tubo([(-3.3, 0, 3.9), (3.3, 0, 3.9)], [.17, .17], 'q_madera', 7)
    P.caja(-.9, .9, -.05, .05, 2.75, 3.45, 'q_madera_c')
    for u in (-.7, .7):
        P.caja(u - .02, u + .02, -.02, .02, 3.4, 3.8, 'q_fierro')
    if kit.NIVEL == 0:
        for k in range(9):
            t = math.pi * (-.15 + 1.3 * k / 8)
            P.caja(.24 * math.cos(t) - .04, .24 * math.cos(t) + .04, .05, .09, 3.08 + .24 * math.sin(t) - .04, 3.08 + .24 * math.sin(t) + .04, 'q_oro')


def porton_5(P, r):
    P.caja(-7.2, -2.3, -.18, .18, -1., 2.7, 'q_concreto'), P.caja(2.3, 3.2, -.5, .5, -1., 3.1, 'w_ladrillo2')
    P.caja(-3.4, 3.4, -.9, 1.1, 3.1, 3.34, 'q_blanco')
    P.caja(-6.6, -1.9, -.32, -.22, .1, 2.4, 'q_cobre2')
    quad(P, -5.6, -4.6, 1.5, 1.9, .2, 'q_luz')
    for u in (-6.4, -5.6, -4.8, -4., -3.2):
        mata(P, r, u, .8, .35, .5, 'h_lavanda' if u != -4.8 else 'h_seto2')


def porton_6(P, r):
    # Portada de cantera
    for s in (-1, 1):
        P.caja(*sorted((s * 2.2, s * 3.7)), -.5, .5, -1., 4.6, 'w_cantera')
        for u in (2.55, 3.35):
            columna(P, s * u, .75, .5, 3.7, .2, 'q_trim2', (8, 5, 4))
        P.caja(*sorted((s * 2.2, s * 3.75)), .4, 1.05, -1., .5, 'q_piedra')
        redondo(P, s * 3.3, .1, [(.3, 5.4), (.42, 5.8), (.15, 6.3), (0, 6.9)], 'q_trim2', (8, 6, 4))
        hoja_reja(P, s, 2.1, 3., 'q_fierro', 75)
    P.caja(-3.9, 3.9, -.6, 1.05, 4.6, 5.3, 'q_trim2')
    ec.silueta(P, [(-2.4, 5.3), (2.4, 5.3), (1.6, 6.1), (.8, 6.4), (0, 6.9), (-.8, 6.4), (-1.6, 6.1)], -.4, .5, 'w_cantera', 'q_trim2')
    P.cara([(.45 * math.cos(t), -.55, 6. + .45 * math.sin(t)) for t in [TAU * i / 12 for i in range(12)]], 'q_cobre2')


def porton_7(P, r):
    # Arco de seto
    for s in (-1, 1):
        P.caja(*sorted((s * 2.3, s * 3.4)), -.6, .6, 0, 3., 'h_seto')
        for k in range(5):
            mata(P, r, s * 2.85, r.uniform(-.3, .3), .5 + .6 * k, .8, 'h_seto2', .8, 6)
        hoja_reja(P, s, 2., 1.5, 'q_blanco', 70)
    for k in range(7):
        t = math.pi * k / 6
        mata(P, r, 2.7 * math.cos(t), 0, 3.1 + 1.5 * math.sin(t), .8, r.choice(['h_seto2', 'h_seto', 'h_rosal2']), .9, 6)


for k, f in enumerate((porton_1, porton_2, porton_3, porton_4, porton_5, porton_6, porton_7)):
    x = {4: [(-7.2, -2.3, -.18, .18, -1, 2.7), (2.3, 3.2, -.5, .5, -1, 3.1)], 5: [(-3.7, -2.2, -.5, .9, -1, 5), (2.2, 3.7, -.5, .9, -1, 5)]}.get(k, [(-3.2, -2.25, -.4, .4, -1, 2.8), (2.25, 3.2, -.4, .4, -1, 2.8)])
    suelto(f'porton_{k + 1}', f, [list(map(float, c)) for c in x])


# ---------------------------------------------------------------- bardas en tramos de 4 m (se cosen a lo largo de una línea)
def tramo_piedra(P, r):
    P.caja(-2, 2, -.22, .22, -1.2, 1.75, 'q_piedra', sin='t'), P.caja(-2, 2, -.3, .3, 1.75, 1.92, 'q_trim2')


def tramo_blanco(P, r):
    P.caja(-2, 2, -.18, .18, -1.2, 2., 'q_blanco', sin='t')
    for s in (-1, 1):
        P.cara([(-2, s * .36, 1.98), (2, s * .36, 1.98), (2, 0, 2.24), (-2, 0, 2.24)], 'q_teja')


def tramo_reja(P, r):
    P.caja(-2, 2, -.2, .2, -1.2, .6, 'q_sillar', sin='t'), P.caja(-2, 2, -.26, .26, .6, .72, 'q_trim2')
    P.caja(-2.28, -1.72, -.28, .28, -1.2, 2.2, 'q_sillar'), P.caja(-2.36, -1.64, -.36, .36, 2.2, 2.34, 'q_trim2')
    for z in (.95, 1.95):
        P.caja(-1.72, 1.72, -.025, .025, z, z + .05, 'q_fierro', sin='ta')
    if kit.NIVEL == 0:
        for k in range(17):
            u = -1.6 + .2 * k
            P.caja(u - .014, u + .014, -.014, .014, .7, 2.2 + (.1 if k % 2 else 0), 'q_fierro', sin='tia')


def tramo_ladrillo(P, r):
    P.caja(-2, 2, -.16, .16, -1.2, 1.45, 'w_ladrillo', sin='t'), P.caja(-2, 2, -.22, .22, 1.45, 1.58, 'q_trim2')
    P.caja(-2.26, -1.74, -.26, .26, -1.2, 1.8, 'w_ladrillo'), P.caja(-2.34, -1.66, -.34, .34, 1.8, 1.95, 'q_trim2')


def tramo_seto(P, r, h=1.7, g=.5, a='h_seto', b='h_seto2'):
    k = (6, 2, 1)[kit.NIVEL]
    pts, caras = [], []
    forma = [(-g, -.3), (-g * 1.08, h * .5), (-g * .9, h * .93), (-g * .4, h), (g * .4, h), (g * .9, h * .93), (g * 1.08, h * .5), (g, -.3)]
    for i in range(k + 1):
        for x, z in forma:
            f = 1 + (r.uniform(-.09, .09) if 0 < i < k else 0)
            pts.append((-2 + 4 * i / k, x * f, z * (f if z > 0 else 1)))
    m = len(forma)
    for i in range(k):
        for j in range(m - 1):
            caras.append((i * m + j, (i + 1) * m + j, (i + 1) * m + j + 1, i * m + j + 1))
    P.malla(pts, caras, a, [[(pts[i][0], pts[i][1] + pts[i][2]) for i in c] for c in caras], True)
    P.cara(pts[:m], a), P.cara(pts[-m:], a)
    if kit.NIVEL == 0:
        for _ in range(9):
            mata(P, r, r.uniform(-1.8, 1.8), r.choice([-1, 1]) * g * r.uniform(.3, .85), h * r.uniform(.5, .95), r.uniform(.28, .4), b, .7, 5)


def tramo_cerca(P, r, mat='q_blanco', h=1.25):
    P.caja(-2.08, -1.92, -.08, .08, -.6, h + .1, mat), P.caja(-.07, .07, -.07, .07, -.6, h, mat)
    for z in (h * .25, h * .58, h * .9):
        P.caja(-2, 2, -.03, .03, z - .07, z + .07, mat)


pared = lambda h, g=.22: [[-2., 2., -g, g, -1.2, h]]
suelto('b_piedra', tramo_piedra, pared(1.9))
suelto('b_blanca', tramo_blanco, pared(2.1))
suelto('b_reja', tramo_reja, pared(2.2))
suelto('b_ladrillo', tramo_ladrillo, pared(1.6))
suelto('b_seto', tramo_seto, pared(1.7, .45))
suelto('b_seto_alto', lambda P, r: tramo_seto(P, r, 2.7, .6, 'h_seto3', 'h_seto'), pared(2.7, .55))
suelto('b_boj', lambda P, r: tramo_seto(P, r, .6, .32, 'h_seto2', 'h_seto'), pared(.55, .3))
suelto('b_cerca', tramo_cerca, pared(1.3, .08))
suelto('b_cerca_o', lambda P, r: tramo_cerca(P, r, 'q_madera', 1.15), pared(1.2, .08))


# ---------------------------------------------------------------- cosas del jardín
def vaso(P, R, z0, h, lados=(16, 10, 8), mat='q_trim2', agua='q_agua', liso=False, giro=0.):
    redondo(P, 0, 0, [(R + .12, z0 - 1.), (R + .12, z0 + h - .12), (R + .25, z0 + h - .12), (R + .25, z0 + h), (R - .15, z0 + h), (R - .15, z0 + h * .5)], mat, lados, giro=giro, liso=liso)
    redondo(P, 0, 0, [(R - .12, z0 + h * .75), (0, z0 + h * .75)], agua, lados, giro=giro)


def chorro(P, u, o, z, h, R=.06):
    if kit.NIVEL < 2:
        redondo(P, u, o, [(R * 1.5, z), (R * .6, z + h * .5), (R * .8, z + h * .85), (R * 1.7, z + h), (0, z + h * 1.05)], 'q_chorro', 6)


def fuente_1(P, r):
    vaso(P, 2.6, 0, .7)
    redondo(P, 0, 0, [(.5, .3), (.35, 1.), (.28, 1.6), (1.2, 1.95), (1.25, 2.08), (1., 2.02), (.2, 1.95), (.17, 2.7), (.5, 2.85), (.42, 2.95), (0, 2.9)], 'q_marmol', (14, 8, 5))
    chorro(P, 0, 0, 2.9, .7)


def fuente_2(P, r):
    vaso(P, 2., 0, .55, (8, 8, 8), 'q_piedra', giro=TAU / 16)
    redondo(P, 0, 0, [(.7, .2), (.55, .9), (.6, 1.4), (.45, 1.8), (0, 2.)], 'q_piedra', (6, 6, 4), liso=False)
    for k in range(4):
        t = TAU * k / 4
        chorro(P, 1.1 * math.cos(t), 1.1 * math.sin(t), .4, .8, .04)


def fuente_3(P, r):
    vaso(P, 3.4, 0, .5, (24, 14, 8), 'q_trim')
    redondo(P, 0, 0, [(1.3, .2), (1.3, .8), (1.05, .8), (.7, 1.2), (.4, 1.9), (0, 2.)], 'q_trim', (16, 10, 6))
    # Garza de cobre
    P.tubo([(0, 0, 1.9), (.05, 0, 2.5), (0, 0, 2.9)], [.05, .05, .3], 'q_bronce', 6)
    P.tubo([(-.6, 0, 2.7), (0, 0, 3.), (.45, 0, 3.2), (.5, 0, 3.8), (.7, 0, 4.1), (1.15, 0, 4.05)], [.04, .34, .16, .08, .12, .01], 'q_bronce', 7)
    for k in range(6):
        t = TAU * k / 6
        chorro(P, 2.1 * math.cos(t), 2.1 * math.sin(t), .35, 1.1, .05)


def fuente_4(P, r):
    # De pared, con azulejo
    P.caja(-1.6, 1.6, -.25, .15, -1., 2.2, 'q_blanco')
    ec.silueta(P, [(-1.6, 2.2), (1.6, 2.2), (1.1, 2.7), (.5, 3.), (-.5, 3.), (-1.1, 2.7)], -.25, .15, 'q_blanco', 'q_barro')
    P.caja(-1.1, 1.1, .15, .2, .9, 2.1, 'q_azul', sin='a')
    P.caja(-1.5, 1.5, .15, 1.4, -1., .65, 'q_blanco', 'q_agua')
    P.caja(-1.6, 1.6, 1.3, 1.5, -1., .75, 'q_barro')
    P.tubo([(0, -.2, 1.5), (0, -.6, 1.45), (0, -.75, .7)], [.06, .05, .05], 'q_chorro', 5)


def fuente_5(P, r):
    # Bola de granito que gira en el agua
    vaso(P, 1.7, 0, .45, (4, 4, 4), 'q_concreto', giro=TAU / 8)
    redondo(P, 0, 0, [(.0, .3), (.5, .45), (.78, .95), (.82, 1.2), (.6, 1.75), (.0, 1.95)], 'q_marmol', (14, 9, 6))


for k, (f, R) in enumerate(((fuente_1, 2.8), (fuente_2, 2.2), (fuente_3, 3.6), (fuente_4, 1.6), (fuente_5, 1.6))):
    suelto(f'fuente_{k + 1}', f, [[-R * .85, R * .85, -R * .85, R * .85, -.5, .7]])


def figura(P, z, mat, k):
    """Figura de pie, envuelta en un manto"""
    redondo(P, 0, 0, [(.36, z), (.3, z + .5), (.27, z + .95), (.33, z + 1.35), (.2, z + 1.55), (.1, z + 1.62)], mat, (8, 6, 4))
    redondo(P, 0, 0, [(.0, z + 1.58), (.14, z + 1.68), (.15, z + 1.82), (.0, z + 1.97)], mat, (8, 5, 4))
    if k == 0:
        P.tubo([(.28, 0, z + 1.4), (.55, -.1, z + 1.7), (.6, -.1, z + 2.25)], [.09, .07, .05], mat, 5)
    elif k == 1:
        P.tubo([(-.28, 0, z + 1.4), (-.45, -.25, z + 1.1), (-.15, -.4, z + 1.05)], [.09, .07, .05], mat, 5)
        redondo(P, -.1, .42, [(.12, z + .95), (.2, z + 1.2), (.1, z + 1.4)], mat, 6)
    else:
        for s in (-1, 1):
            P.cara([(s * .15, .1, z + 1.4), (s * .9, .35, z + 1.9), (s * .75, .3, z + .9)], mat)


def estatua(P, r, k, pie='q_trim2', mat='q_marmol'):
    P.caja(-.65, .65, -.65, .65, -1., .25, pie), P.caja(-.45, .45, -.45, .45, .25, 1.35, pie), P.caja(-.58, .58, -.58, .58, 1.35, 1.5, pie)
    figura(P, 1.5, mat, k)


suelto('estatua_1', lambda P, r: estatua(P, r, 0))
suelto('estatua_2', lambda P, r: estatua(P, r, 1, 'q_piedra', 'q_bronce'))
suelto('estatua_3', lambda P, r: estatua(P, r, 2))


def urna(P, r):
    P.caja(-.4, .4, -.4, .4, -.8, .8, 'q_trim2')
    redondo(P, 0, 0, [(.18, .8), (.14, 1.), (.42, 1.3), (.5, 1.6), (.58, 1.65), (.4, 1.65)], 'q_marmol', (10, 6, 4))
    mata(P, r, 0, 0, 1.85, .48, 'h_rosal2')


def farola(P, r):
    redondo(P, 0, 0, [(.2, -.5), (.2, .25), (.09, .5), (.06, 3.1), (.14, 3.2)], 'q_verde', (8, 5, 3))
    if kit.NIVEL < 2:
        P.tronco((-.13, .13, -.13, .13), 3.2, (-.21, .21, -.21, .21), 3.7, 'q_luz')
        P.tronco((-.28, .28, -.28, .28), 3.7, (-.05, .05, -.05, .05), 4., 'q_verde')


def banca(P, r, mat='q_madera_c'):
    for u in (-.75, .75):
        P.caja(u - .05, u + .05, -.25, .25, -.2, .42, 'q_fierro'), P.caja(u - .05, u + .05, -.28, -.2, .4, .95, 'q_fierro')
    for k in range(3):
        P.caja(-.95, .95, -.22 + .16 * k, -.09 + .16 * k, .42, .47, mat)
    for z in (.6, .8):
        P.caja(-.95, .95, -.2, -.16, z, z + .13, mat)


def tumbona(P, r):
    for s in (-1, 1):
        u = s * 1.15
        P.caja(u - .35, u + .35, -.4, 1.1, .22, .34, 'q_madera_c'), P.cara([(u - .33, .4, .34), (u + .33, .4, .34), (u + .33, 1.05, .8), (u - .33, 1.05, .8)], 'q_lona')
        P.cara([(u - .33, -1.05, .36), (u + .33, -1.05, .36), (u + .33, .4, .36), (u - .33, .4, .36)], 'q_lona')
    P.tubo([(0, .3, -.3), (0, .3, 2.5)], [.035, .035], 'q_madera', 5)
    for k in range(8):
        a, b = TAU * k / 8, TAU * (k + 1) / 8
        P.cara([(1.7 * math.cos(a), .3 + 1.7 * math.sin(a), 2.1), (1.7 * math.cos(b), .3 + 1.7 * math.sin(b), 2.1), (0, .3, 2.65)], 'q_lona' if k % 2 else 'q_bandera')


def mesa_sombra(P, r, a='q_lona', b='q_bandera'):
    redondo(P, 0, 0, [(.3, -.2), (.3, .04), (.05, .08), (.05, .72), (.6, .73), (.6, .78), (0, .78)], 'q_blanco', (12, 8, 4))
    for k in range(4):
        t = TAU * k / 4 + .5
        u, o = 1.05 * math.cos(t), 1.05 * math.sin(t)
        P.caja(u - .2, u + .2, o - .2, o + .2, .42, .47, 'q_blanco')
        for x, y in ((-.17, -.17), (.17, -.17), (.17, .17), (-.17, .17)):
            P.caja(u + x - .018, u + x + .018, o + y - .018, o + y + .018, -.2, .42, 'q_blanco')
        uu, oo = u + .2 * math.cos(t), o + .2 * math.sin(t)
        P.cara([(uu - .2 * math.sin(t), -(oo + .2 * math.cos(t)), .47), (uu + .2 * math.sin(t), -(oo - .2 * math.cos(t)), .47), (uu + .2 * math.sin(t), -(oo - .2 * math.cos(t)), .92), (uu - .2 * math.sin(t), -(oo + .2 * math.cos(t)), .92)], 'q_blanco')
    P.tubo([(0, 0, .7), (0, 0, 2.55)], [.03, .03], 'q_madera', 5)
    for k in range(8):
        t, v = TAU * k / 8, TAU * (k + 1) / 8
        P.cara([(1.6 * math.cos(t), 1.6 * math.sin(t), 2.1), (1.6 * math.cos(v), 1.6 * math.sin(v), 2.1), (0, 0, 2.7)], a if k % 2 else b)


def pozo(P, r):
    redondo(P, 0, 0, [(1., -1.), (1., .85), (.75, .85), (.75, .2)], 'q_piedra', (12, 8, 6), liso=False)
    redondo(P, 0, 0, [(.75, .3), (0, .3)], 'q_agua_o', (12, 8, 6))
    for s in (-1, 1):
        P.caja(s * .95 - .08, s * .95 + .08, -.08, .08, .4, 2.3, 'q_madera')
    P.tubo([(-.95, 0, 1.9), (.95, 0, 1.9)], [.07, .07], 'q_madera', 6)
    dos_aguas(P, -1.15, 1.15, -.7, .7, 2.2, .7, .15, 'q_teja', 'q_madera', 'u')


def arco_rosas(P, r):
    for u in (-1.1, 1.1):
        for o in (-.35, .35):
            P.caja(u - .04, u + .04, o - .04, o + .04, -.4, 1.9, 'q_blanco')
    for o in (-.35, .35):
        P.tubo([(1.1 * math.cos(t), o, 1.9 + 1.1 * math.sin(t)) for t in [math.pi * k / 8 for k in range(9)]], [.04] * 9, 'q_blanco', 4)
    for k in range(20):
        t = math.pi * (-.35 + 1.7 * k / 19)
        c, s = 1.12 * math.cos(t), 1.9 + 1.1 * math.sin(t)
        if t < 0 or t > math.pi:
            c, s = math.copysign(1.1, c), 1.9 - 1.9 * (abs(t) if t < 0 else t - math.pi) / (.35 * math.pi)
        mata(P, r, c, r.uniform(-.3, .3), s, r.uniform(.28, .42), r.choice(['h_rosal', 'h_seto2', 'h_rosal2']))


def rosales(P, r, colores, L=4., a=.9):
    P.caja(-L / 2, L / 2, -a / 2, a / 2, -.6, .12, 'q_tierra')
    n = round(L / .55)
    for k in range(n):
        u = -L / 2 + L * (k + .5) / n
        mata(P, r, u, r.uniform(-.12, .12), .38, .38, 'h_seto2')
        for _ in range(2 if kit.NIVEL == 0 else 1):
            mata(P, r, u + r.uniform(-.15, .15), r.uniform(-.25, .25), .62, .24 if kit.NIVEL == 0 else .36, r.choice(colores), .7, 5)


def hileras(P, r, mat, L=4., alto=.5, tierra=True):
    """Surco sembrado"""
    if tierra:
        P.caja(-L / 2, L / 2, -.45, .45, -.6, .1, 'q_tierra')
    n = (7, 3, 1)[kit.NIVEL]
    if kit.NIVEL == 2:
        P.caja(-L / 2, L / 2, -.35, .35, 0, alto, mat)
        return
    for k in range(n):
        mata(P, r, -L / 2 + L * (k + .5) / n, 0, .1 + alto * .5, max(.36, alto * .62) if kit.NIVEL else alto * .72, mat, .85)


def vid(P, r):
    """Tramo de viña de 4 m"""
    for u in (-2., 0):
        P.caja(u - .05, u + .05, -.05, .05, -.5, 1.55, 'q_madera')
    n = (6, 3, 1)[kit.NIVEL]
    if kit.NIVEL == 2:
        P.caja(-2, 2, -.3, .3, .55, 1.5, 'h_vid')
        return
    for k in range(n):
        mata(P, r, -2 + 4 * (k + .5) / n, 0, 1.12, .5 if kit.NIVEL == 0 else .75, 'h_vid' if k % 3 else 'h_encino2', .85)


def bote(P, r):
    n = 7
    f = [(-2., .1), (-1.4, .55), (-.6, .75), (.4, .75), (1.3, .5), (2.1, .06)]
    for (a, x), (b, y) in zip(f, f[1:]):
        for s in (-1, 1):
            P.cara([(a, s * x * .6, -.1), (b, s * y * .6, -.1), (b, s * y, .45), (a, s * x, .45)], 'q_blanco')
        P.cara([(a, -x * .6, -.02), (b, -y * .6, -.02), (b, y * .6, -.02), (a, x * .6, -.02)], 'q_madera_c')
    for u in (-.8, .5):
        P.caja(u - .15, u + .15, -.68, .68, .2, .27, 'q_madera_c')


for n, f, ch in (('urna', urna, 'caja'), ('farola', farola, [[-.15, .15, -.15, .15, -.5, 3.2]]), ('banca', banca, 'caja'), ('tumbona', tumbona, None), ('mesa', mesa_sombra, None), ('pozo', pozo, 'caja'), ('arco_rosas', arco_rosas, None),
                 ('rosal_rojo', lambda P, r: rosales(P, r, ['h_rosal', 'h_rosal', 'h_rosal2']), None), ('rosal_claro', lambda P, r: rosales(P, r, ['h_rosal3', 'h_rosal2', 'h_amarilla']), None), ('hortensias', lambda P, r: rosales(P, r, ['h_hortensia', 'h_hortensia', 'h_jaca2']), None),
                 ('lavandas', lambda P, r: hileras(P, r, 'h_lavanda'), None), ('hortalizas', lambda P, r: hileras(P, r, 'h_alamo', 4., .38), None), ('vid', vid, None), ('bote', bote, 'caja')):
    suelto(n, f, ch)


def obstaculo(P, r):
    for s in (-1, 1):
        P.caja(s * 1.9 - .06, s * 1.9 + .06, -.35, .35, -.2, 1.5, 'q_blanco')
    for k in range(3):
        for i in range(5):
            u = -1.85 + 3.7 * i / 5
            P.caja(u, u + 3.7 / 5, -.05, .05, .35 + .4 * k, .45 + .4 * k, 'q_rojo' if (i + k) % 2 else 'q_blanco')


def red_tenis(P, r):
    for s in (-1, 1):
        P.caja(s * 5.5 - .06, s * 5.5 + .06, -.06, .06, -.3, 1.1, 'q_verde')
    P.caja(-5.5, 5.5, -.02, .02, .95, 1.02, 'q_blanco')
    if kit.NIVEL == 0:
        for k in range(24):
            quad(P, -5.4 + .45 * k, -5.37 + .45 * k, .1, .95, 0, 'q_fierro')
        for k in range(4):
            quad(P, -5.5, 5.5, .15 + .2 * k, .17 + .2 * k, 0, 'q_fierro')


def paca(P, r):
    for u, o, z, g in ((-.8, 0, 0, 0), (.7, .1, 0, .2), (0, 0, .6, -.1)):
        q = dm.Pieza()
        q.caja(-.65, .65, -.35, .35, z - (.3 if z == 0 else 0), z + .58, 'q_paja')
        une(P, q, u, o, 0, math.degrees(g))


suelto('poste_polo', lambda P, r: redondo(P, 0, 0, [(.22, -.5), (.2, 1.6), (.12, 1.7), (.08, 6.), (0, 6.1)], 'q_blanco', (8, 5, 4)))
suelto('obstaculo', obstaculo), suelto('red_tenis', red_tenis, None), suelto('pacas', paca)


# ---------------------------------------------------------------- árboles
def copa(P, r, bolas, mats, aplasta=.82):
    """bolas: por nivel, lista de (u, o, z, R)"""
    for k, (u, o, z, R) in enumerate(bolas[kit.NIVEL]):
        mata(P, r, u, o, z, R, mats[k % len(mats)], aplasta, pelos=30)


def follaje(r, R, z, alto, n, k=.5):
    """Bolas repartidas en un huevo de radio R y alto dados, y sus versiones de lejos"""
    q = random.Random(r.randrange(1 << 30))
    a = [(0, 0, z + alto * .12, R * .62)]
    for i in range(n):
        t, h = TAU * i * .382 + q.uniform(-.3, .3), (i + .5) / n
        d = R * (1 - k) * math.sqrt(max(.05, 1 - (2 * h - .85) ** 2)) * q.uniform(.9, 1.15)
        a.append((d * math.cos(t), d * math.sin(t), z + alto * (h - .35), R * k * q.uniform(.85, 1.12)))
    b = [(0, 0, z + alto * .1, R * .78)] + [(R * .45 * math.cos(t), R * .45 * math.sin(t), z + alto * h, R * .56) for t, h in ((.5, -.1), (2.6, .12), (4.6, .02))]
    return a, b, [(0, 0, z + alto * .06, R * 1.02)]


def tronco(P, pts, radios, mat='q_tronco'):
    if kit.NIVEL == 2:
        P.caja(-radios[0], radios[0], -radios[0], radios[0], -.5, pts[-1][2], mat, sin='ta')
    else:
        P.tubo(pts, radios, mat, 7)


def encino(P, r, h, R, mats, n=9, troncal='q_tronco', k=.5):
    a = r.uniform(-.35, .35)
    tronco(P, [(0, 0, -.8), (a * .3, 0, h * .2), (a, a * .5, h * .42), (a * .6, 0, h * .66)], [R * .12, R * .09, R * .075, .06], troncal)
    if kit.NIVEL == 0:
        for t in (.4, 2.4, 4.3):
            P.tubo([(a, a * .5, h * .4), (R * .5 * math.cos(t), R * .5 * math.sin(t), h * .62)], [R * .05, .04], troncal, 5)
    copa(P, r, follaje(r, R, h * .66, h * .5, n, k), mats)


def cipres(P, r, h, R, mat):
    tronco(P, [(0, 0, -.6), (0, 0, h * .15)], [.16, .13])
    f = [(.35, .06), (.92, .16), (1., .32), (.86, .52), (.62, .72), (.34, .88), (.0, 1.)]
    redondo(P, 0, 0, [(R * a * r.uniform(.93, 1.07), h * b) for a, b in f], mat, (9, 6, 4))
    if kit.NIVEL == 0:
        # Mechones que suben pegados al fuste
        for _ in range(46):
            t, k = r.uniform(0, TAU), r.uniform(.1, .9)
            q = R * (.9 if k < .5 else 1.75 * (1.02 - k)) + .02
            c, s, w, l = math.cos(t), math.sin(t), R * r.uniform(.12, .22), h * r.uniform(.05, .1)
            P.cara([(q * c - s * w, q * s + c * w, h * k), (q * c + s * w, q * s - c * w, h * k), ((q + .16) * c, (q + .16) * s, h * k + l)], mat)


def alamo(P, r, h, R, mats):
    tronco(P, [(0, 0, -.6), (.05, 0, h * .3), (0, 0, h * .6)], [.22, .17, .08])
    v = random.Random(r.randrange(9999))
    A = [(v.uniform(-.25, .25) * R, v.uniform(-.25, .25) * R, h * (.24 + .115 * k), R * (.72, .95, 1., .95, .82, .62, .4)[k]) for k in range(7)]
    copa(P, r, (A, [(0, 0, h * .33, R), (0, 0, h * .55, R * 1.05), (0, 0, h * .78, R * .72)], [(0, 0, h * .55, R * 1.05)]), mats, 1.25 if kit.NIVEL < 2 else h * .4 / (R * 1.05))


def pino(P, r, h, R, mats):
    a = r.uniform(-.8, .8)
    tronco(P, [(0, 0, -.8), (a * .5, .1, h * .35), (a, 0, h * .7), (a * 1.1, 0, h * .86)], [.3, .24, .18, .1])
    if kit.NIVEL == 0:
        for t in (.3, 1.7, 3.1, 4.8):
            P.tubo([(a, 0, h * .66), (a + R * .55 * math.cos(t), R * .55 * math.sin(t), h * .84)], [.12, .05], 'q_tronco', 5)
    v = random.Random(r.randrange(9999))
    A = [(a, 0, h * .92, R * .6)] + [(a + R * .62 * math.cos(t), R * .62 * math.sin(t), h * v.uniform(.84, .9), R * v.uniform(.38, .5)) for t in [TAU * k / 8 + v.uniform(-.2, .2) for k in range(8)]]
    copa(P, r, (A, [(a, 0, h * .92, R * .7)] + [(a + R * .5 * math.cos(t), R * .5 * math.sin(t), h * .87, R * .55) for t in (0, 2.1, 4.2)], [(a, 0, h * .89, R)]), mats, .42)


def sauce(P, r, h, R, mats):
    tronco(P, [(0, 0, -.8), (.3, 0, h * .3), (.1, 0, h * .62)], [.38, .28, .14])
    copa(P, r, ([(R * .4 * math.cos(t), R * .4 * math.sin(t), h * .78, R * .55) for t in (0, 1.6, 3.2, 4.7)] + [(0, 0, h * .9, R * .5)], [(0, 0, h * .82, R * .8)], [(0, 0, h * .6, R)]), mats)
    if kit.NIVEL < 2:
        n = (24, 9)[kit.NIVEL]
        for k in range(n):
            t = TAU * k / n + r.uniform(-.1, .1)
            c, s, z0, w = math.cos(t), math.sin(t), h * r.uniform(.06, .34), R * (.13 if n > 9 else .32)
            q = [(R * .72, h * .8), (R * .98, h * .62), (R * 1.05, h * .4), (R * 1.0, z0)]
            for (a, za), (b, zb) in zip(q, q[1:]):
                P.cara([(a * c - s * w, a * s + c * w, za), (a * c + s * w, a * s - c * w, za), (b * c + s * w * .9, b * s - c * w * .9, zb), (b * c - s * w * .9, b * s + c * w * .9, zb)], mats[k % 2])


def naranjo(P, r, h, R, fruta='q_naranja', mats=('h_naranjo', 'h_encino3')):
    tronco(P, [(0, 0, -.5), (.05, 0, h * .45)], [.13, .1])
    copa(P, r, ([(0, 0, h * .66, R)] + [(R * .5 * math.cos(t), R * .5 * math.sin(t), h * .62, R * .6) for t in (.3, 2.3, 4.4)], [(0, 0, h * .64, R * 1.05)], [(0, 0, h * .6, R * 1.05)]), mats, .9)
    if fruta and kit.NIVEL == 0:
        for k in range(16):
            t, v = r.uniform(0, TAU), r.uniform(-.5, .75)
            c = math.sqrt(1 - v * v) * R * 1.12
            x, y, z = c * math.cos(t), c * math.sin(t), h * .66 + v * R * .95
            P.cara([(x - .1 * math.sin(t), y + .1 * math.cos(t), z), (x, y, z + .1), (x + .1 * math.sin(t), y - .1 * math.cos(t), z), (x, y, z - .1)], fruta)


def recorte(P, r, forma):
    """Boj recortado: bola, cono, espiral"""
    if forma == 'bola':
        tronco(P, [(0, 0, -.4), (0, 0, 1.4)], [.08, .07])
        mata(P, random.Random(3), 0, 0, 1.75, .72, 'h_seto2', .95, (10, 7, 5)[kit.NIVEL])
    elif forma == 'cono':
        redondo(P, 0, 0, [(.7, .1), (.82, .35), (.45, 1.8), (.12, 3.), (0, 3.1)], 'h_seto', (10, 7, 4))
    else:
        tronco(P, [(0, 0, -.4), (0, 0, 2.9)], [.08, .05])
        for z, R in ((.55, .78), (1.55, .58), (2.4, .4), (3., .24)):
            redondo(P, 0, 0, [(0, z - R * .5), (R * .85, z - R * .3), (R, z), (R * .7, z + R * .42), (0, z + R * .55)], 'h_seto2', (10, 6, 4))


T = [[-.22, .22, -.22, .22, -.5, 3.]]
for n, f in (('encino_1', lambda P, r: encino(P, r, 9.5, 4.6, ('h_encino', 'h_encino2', 'h_encino3'))), ('encino_2', lambda P, r: encino(P, r, 11.5, 5.2, ('h_encino2', 'h_encino'), 10)), ('encino_3', lambda P, r: encino(P, r, 7.5, 3.6, ('h_encino3', 'h_encino'), 7)),
             ('haya_1', lambda P, r: encino(P, r, 12.5, 4., ('h_alamo', 'h_encino2', 'h_alamo2'), 10, 'q_tronco2')), ('arce_1', lambda P, r: encino(P, r, 8.5, 3.8, ('h_otono', 'h_otono2'), 8)),
             ('jacaranda_1', lambda P, r: encino(P, r, 8.8, 4.7, ('h_jaca', 'h_jaca2'), 9, k=.46)), ('jacaranda_2', lambda P, r: encino(P, r, 7.4, 3.9, ('h_jaca2', 'h_jaca'), 8, k=.46)), ('magnolia_1', lambda P, r: encino(P, r, 6.4, 2.9, ('h_magno', 'h_magno2', 'h_magno'), 8, 'q_tronco2')),
             ('magnolia_2', lambda P, r: encino(P, r, 5.6, 2.6, ('h_magno2', 'h_magno'), 7, 'q_tronco2')), ('olivo_1', lambda P, r: encino(P, r, 5.2, 2.7, ('h_olivo', 'h_olivo2'), 7, 'q_tronco2')), ('olivo_2', lambda P, r: encino(P, r, 4.5, 2.3, ('h_olivo2', 'h_olivo'), 6, 'q_tronco2')),
             ('cipres_1', lambda P, r: cipres(P, r, 11.5, 1.05, 'h_cipres')), ('cipres_2', lambda P, r: cipres(P, r, 9., .9, 'h_cipres2')), ('alamo_1', lambda P, r: alamo(P, r, 15., 1.9, ('h_alamo', 'h_alamo2'))), ('alamo_2', lambda P, r: alamo(P, r, 12.5, 1.6, ('h_alamo2', 'h_alamo'))),
             ('pino_1', lambda P, r: pino(P, r, 13., 5., ('h_pino', 'h_pino2'))), ('pino_2', lambda P, r: pino(P, r, 10.5, 4.2, ('h_pino2', 'h_pino'))), ('sauce_1', lambda P, r: sauce(P, r, 8.5, 4.2, ('h_sauce', 'h_sauce2'))),
             ('naranjo_1', lambda P, r: naranjo(P, r, 3.6, 1.45)), ('naranjo_2', lambda P, r: naranjo(P, r, 3.1, 1.25, None, ('h_encino', 'h_encino2')))):
    suelto('t_' + n, f, T)
for f in ('bola', 'cono', 'espiral'):
    suelto('t_' + f, lambda P, r, f=f: recorte(P, r, f), [[-.4, .4, -.4, .4, -.4, 2.]])


def arbusto(P, r, mats, R=.9):
    for k in range(4):
        t = TAU * k / 4 + r.uniform(-.4, .4)
        mata(P, r, R * .5 * math.cos(t), R * .5 * math.sin(t), R * .55, R * r.uniform(.6, .8), mats[k % len(mats)], pelos=14)


for n, m in (('verde', ('h_seto2', 'h_encino')), ('blanco', ('h_seto2', 'h_rosal3', 'h_rosal3')), ('morado', ('h_seto2', 'h_lavanda', 'h_jaca2')), ('rosa', ('h_buga', 'h_seto2', 'h_magno2')), ('amarillo', ('h_seto2', 'h_amarilla'))):
    suelto('m_' + n, lambda P, r, m=m: arbusto(P, r, m), None)



# ---------------------------------------------------------------- lugares únicos
def invernadero_real(P, r):
    """Palacio de cristal del Jardín Botánico: nave larga, crucero y cúpula de vidrio"""
    z, f = .8, 'q_trim'
    terraza(P, -27, 27, -17, 8, z, 'q_sillar')
    gradas(P, -4, 4, 8, z)

    def nave(u0, u1, o0, o1, h, alto, eje, n):
        """Bóveda de vidrio de paredes derechas"""
        choca(u0, u1, o0, o1, z, z + h)
        q = dm.Pieza()
        L, W = (u1 - u0, o1 - o0) if eje == 'u' else (o1 - o0, u1 - u0)
        q.caja(-L / 2, L / 2, -W / 2, W / 2, z, z + .7, 'q_sillar')
        m = (6, 4, 3)[kit.NIVEL]
        perfil = [(-W / 2, z + .7), (-W / 2, z + h)] + [(-W / 2 * math.cos(math.pi * k / 2 / m), z + h + alto * math.sin(math.pi * k / 2 / m)) for k in range(1, m + 1)]
        perfil += [(-a, b) for a, b in perfil[-2::-1]]
        n = n if kit.NIVEL < 2 else 1
        for (a, b), (c, e) in zip(perfil, perfil[1:]):
            for k in range(n):
                x0, x1 = -L / 2 + L * k / n, -L / 2 + L * (k + 1) / n
                q.cara([(x0, a, b), (x1, a, b), (x1, c, e), (x0, c, e)], 'q_inv' if (k + int(abs(b) * 3)) % 4 else 'q_inv2')
        for s in (-1, 1):
            q.cara([(s * L / 2, a, b) for a, b in perfil], 'q_inv')
        if kit.NIVEL < 2:
            for k in range(n + 1):
                x = -L / 2 + L * k / n
                q.tubo([(x, a * 1.008, b + .04) for a, b in perfil], [.09] * len(perfil), f, 4)
            for a, b in (perfil[1], perfil[len(perfil) // 2], perfil[-2]):
                q.tubo([(-L / 2, a * 1.01, b + .04), (L / 2, a * 1.01, b + .04)], [.12, .12], f, 4)
            for s in (-1, 1):
                for k in range(1, 6):
                    y = -W / 2 + W * k / 6
                    q.caja(s * (L / 2 + .03) - .04, s * (L / 2 + .03) + .04, -y - .04, -y + .04, z + .7, z + h + alto * math.sqrt(max(0, 1 - (2 * y / W) ** 2)), f, sin='t')
                q.caja(s * (L / 2 + .04) - .05, s * (L / 2 + .04) + .05, -W / 2, W / 2, z + h - .08, z + h + .08, f)
        une(P, q, (u0 + u1) / 2, (o0 + o1) / 2, 0, 0 if eje == 'u' else 90)
    nave(-24, 24, -14, -2, 4.4, 4.6, 'u', 22)
    nave(-7.5, 7.5, -17, 3.5, 6.2, 5.2, 'o', 9)
    # Cúpula en el crucero
    o = -8.
    redondo(P, 0, o, [(6.4, z + 10.4), (6.4, z + 14.2)], 'q_inv2', (20, 14, 8), liso=False)
    redondo(P, 0, o, [(6.7, z + 10.2), (6.7, z + 10.6)], f, (20, 14, 8)), redondo(P, 0, o, [(6.4, z + 14.1), (6.9, z + 14.1), (6.9, z + 14.6), (6.4, z + 14.7)], f, (20, 14, 8))
    redondo(P, 0, o, domo(6.4, z + 14.6, 5.6, 6, .8), 'q_inv', (20, 14, 8), liso=False)
    redondo(P, 0, o, [(.95, z + 20.), (.95, z + 21.6), (1.2, z + 21.6), (.1, z + 23.2), (0, z + 25.)], 'q_patina', (10, 8, 5))
    if kit.NIVEL < 2:
        for k in range(20):
            t = TAU * k / 20 + math.pi / 2
            c, s = math.cos(t), math.sin(t)
            P.tubo([((R + .05) * c, -(o + (R + .05) * s), b) for R, b in [(6.4, z + 10.5)] + domo(6.4, z + 14.6, 5.6, 6, .8)], [.08] * 8, f, 4)
    # Pabellones de las puntas y entrada
    for s in (-1, 1):
        redondo(P, s * 24, -8, [(4.6, z), (4.6, z + 5.2)], 'q_inv', (14, 10, 8), liso=False), redondo(P, s * 24, -8, domo(4.7, z + 5.2, 3.6, 5, .3), 'q_inv2', (14, 10, 8), liso=False)
        redondo(P, s * 24, -8, [(4.8, z + 5.05), (4.8, z + 5.35)], f, (14, 10, 8))
        redondo(P, s * 24, -8, [(.3, z + 8.7), (.35, z + 9.4), (0, z + 10.6)], 'q_patina', 6)
        choca(s * 24 - 3.6, s * 24 + 3.6, -11.6, -4.4, z, z + 5)
    arqueria(P, -3.3, 3.3, 4.4, z, z + 4.6, 3, f, z + 2.6, .4, 1.5, None, fondo_lejos='q_inv2')
    P.caja(-3.6, 3.6, 3.4, 4.7, z + 4.6, z + 5.1, f)
    for k in range(18):
        u = r.uniform(-22, 22)
        if abs(u) > 8:
            mata(P, r, u, -1.2 + r.uniform(0, 1.2), z + .5, r.uniform(.5, 1.), r.choice(['h_seto2', 'h_buga', 'h_rosal3', 'h_jaca2']))
    for s in (-1, 1):
        for k in range(3):
            maceta(P, r, s * (5 + 3.2 * k), 6.8, z, .5, 'q_marmol', 'h_naranjo')


def capilla(P, r):
    z, h = .6, 6.2
    terraza(P, -8, 8, -22, 5, z, 'q_piedra', 'q_losa')
    gradas(P, -2.4, 2.4, 5, z)
    muros(P, r, -4.6, 4.6, -18, 0, z, h, 'w_blanco', est(w=1.1, zi=2., zs=4., arco='medio', paso=3.6, jamba='q_trim2', cruz=(2, 4), marco='q_madera_o'), lados='dai', ciego='a')
    dos_aguas(P, -4.6, 4.6, -18, 0, z + h, 3.8, .5, 'q_teja', 'w_blanco', 'o')
    for k in range(5):
        for s in (-1, 1):
            P.tronco(tuple(sorted((s * 4.6, s * 5.7))) + (-3.4 - 3.6 * k - .35, -3.4 - 3.6 * k + .35), z, tuple(sorted((s * 4.6, s * 4.9))) + (-3.4 - 3.6 * k - .35, -3.4 - 3.6 * k + .35), z + 4.6, 'w_blanco') if k < 4 else None
    # Ábside redondo
    redondo(P, 0, -18, [(3.6, z), (3.6, z + 5)], 'w_blanco', (16, 10, 8)), redondo(P, 0, -18, [(4., z + 4.9), (0, z + 7.4)], 'q_teja', (16, 10, 8))
    # Fachada con espadaña y torre
    pts = [(-5, 0), (5, 0), (5, 6.6), (3.6, 7.4), (3., 9.), (1.9, 9.4), (1.9, 11.6), (0, 13), (-1.9, 11.6), (-1.9, 9.4), (-3., 9.), (-3.6, 7.4), (-5, 6.6)]
    ec.silueta(P, [(u, z + v) for u, v in pts], -.1, .5, 'w_blanco', 'q_trim2')
    for (a, b), (c, e) in zip(pts[2:], pts[3:]):
        ec.viga(P, (a, z + b), (c, z + e), .5, .3, .15, 'q_trim2')
    P.caja(-1.35, 1.35, .5, .6, z, z + 3.2, 'q_trim2', sin='a')
    q = [(-1, z), (1, z), (1, z + 2.6), (.7, z + 3.3), (0, z + 3.6), (-.7, z + 3.3), (-1, z + 2.6)]
    P.cara([(u, -.64, v) for u, v in q], 'q_madera'), quad(P, -.03, .03, z, z + 3.6, .66, 'q_fierro')
    for R, o, m in ((1.15, .55, 'q_trim2'), (.92, .6, 'vidrio2')):
        P.cara([(R * math.cos(t), -o, z + 6. + R * math.sin(t)) for t in [TAU * k / 16 for k in range(16)]], m)
    for k in range(4):
        t = math.pi * k / 4
        ec.viga(P, (-.92 * math.cos(t), z + 6. - .92 * math.sin(t)), (.92 * math.cos(t), z + 6. + .92 * math.sin(t)), .6, .07, .04, 'q_trim2')
    quad(P, -.75, .75, z + 9.5, z + 11.2, .52, 'sombra')
    redondo(P, 0, .55, [(.55, z + 9.8), (.42, z + 10.4), (.2, z + 10.9), (0, z + 10.95)], 'q_oro', (10, 7, 5))
    P.caja(-.07, .07, .1, .24, z + 13., z + 14.6, 'q_fierro'), P.caja(-.45, .45, .1, .24, z + 13.9, z + 14.05, 'q_fierro')
    # Campanario
    u, o, T = 6.6, -3.4, 1.9
    choca(u - T, u + T, o - T, o + T, z, z + 12)
    P.caja(u - T, u + T, o - T, o + T, z, z + 11.5, 'w_blanco')
    cornisa(P, u - T, u + T, o - T, o + T, z + 11.5, .35, .25, 'q_trim2')
    muros(P, r, u - T, u + T, o - T, o + T, z + 11.85, 4., 'w_blanco', est(w=1.6, paso=9, zi=.6, zs=2.2, arco='medio', fondo='sombra', hondo=.6))
    cornisa(P, u - T, u + T, o - T, o + T, z + 15.85, .35, .3, 'q_trim2')
    redondo(P, u, o, [(1.8, z + 16.2), (1.8, z + 17.)], 'w_blanco', (8, 8, 8), giro=TAU / 16, liso=False)
    redondo(P, u, o, domo(1.95, z + 17., 2.2, 5, .15) + [(.12, z + 19.8), (.2, z + 20.1), (0, z + 20.6)], 'q_azul', (14, 10, 6))
    P.caja(u - .06, u + .06, o - .06, o + .06, z + 20.4, z + 22., 'q_fierro'), P.caja(u - .4, u + .4, o - .06, o + .06, z + 21.2, z + 21.35, 'q_fierro')
    enreda(P, r, -5.05, -7, z, z + 4.5, 3., 'h_buga', 'i')


def club(P, r):
    """Casa club: larga, con galería de dos pisos hacia el campo y torrecita con reloj"""
    z, h = .7, 3.7
    w, d, g = 34., 11., 3.4
    e = est(w=1.4, zi=.1, zs=2.8, cruz=(2, 4), sill=None, postigo=None, jamba='q_trim', paso=3.4, luz=.3)
    terraza(P, -w / 2 - 6.5, w / 2 + 6.5, -d - 1.5, g + 2.4, z, 'q_piedra', 'q_madera_c')
    for u in (-9, 0, 9):
        gradas(P, u - 1.6, u + 1.6, g + 2.4, z, 'q_madera_c')
    muros(P, r, -w / 2, w / 2, -d, 0, z, h, 'w_tabla_b', e), muros(P, r, -w / 2, w / 2, -d, 0, z + h, h - .3, 'w_tabla_b', e)
    zt = z + 2 * h - .3
    P.caja(-w / 2 - .3, w / 2 + .3, 0, g, z + h - .2, z + h, 'q_trim')
    for p in range(2):
        zz = z + h * p
        for k in range(11):
            u = -w / 2 + w * k / 10
            poste(P, u, g - .2, zz, zz + h - .2, .2, 'q_trim')
            if kit.NIVEL == 0 and k < 10:
                for a, b in ((u + .1, u + .8), (u + 3.3, u + 2.6)):
                    ec.viga(P, (a, zz + h - .9), (b, zz + h - .25), g - .16, .1, .08, 'q_trim')
        if p:
            baranda(P, (-w / 2, g - .2), (w / 2, g - .2), zz, 'q_trim', .95, .3, False)
    cuatro_aguas(P, -w / 2, w / 2, -d, g, zt, 4., .7, 'q_teja3', 'q_trim')
    for u in (-11, -5.5, 5.5, 11):
        buhardilla(P, r, u, 1.6, zt + .9, 'q_trim', 'q_teja3', 1.7, 3., 1.5)
    # Hastial y reloj al centro
    muros(P, r, -3.4, 3.4, -2, g + .3, z + h, h + .6, 'w_tabla_b', est(w=1.5, zi=.2, zs=2.7, cruz=(2, 3), paso=2.2, jamba='q_trim', arco='medio'), lados='fdi', ciego='di')
    dos_aguas(P, -3.4, 3.4, -5, g + .3, z + 2 * h + .6, 2.8, .6, 'q_teja3', 'w_tabla_v', 'o', 'q_trim')
    P.caja(-1.5, 1.5, -6.8, -3.8, zt + 3, zt + 7, 'w_tabla_b'), cornisa(P, -1.5, 1.5, -6.8, -3.8, zt + 7, .25, .25, 'q_trim')
    for giro, uu, oo in ((0, 0, -3.75), (180, 0, -6.85), (90, 1.55, -5.3), (-90, -1.55, -5.3)):
        q = dm.Pieza()
        for R, a, m in ((1.05, 0, 'q_trim'), (.9, .03, 'L_caratula')):
            q.cara([(R * math.cos(t), -a, zt + 5.6 + R * math.sin(t)) for t in [TAU * k / 16 for k in range(16)]], m)
        ec.viga(q, (0, zt + 5.6), (.35, zt + 6.1), .05, .09, .02, 'q_fierro'), ec.viga(q, (0, zt + 5.6), (-.2, zt + 6.3), .05, .07, .02, 'q_fierro')
        une(P, q, uu, oo, 0, giro)
    redondo(P, 0, -5.3, [(1.9, zt + 7.2), (1.3, zt + 8.2), (.4, zt + 9.4), (.1, zt + 10.8), (0, zt + 12.)], 'q_patina', (8, 8, 6), giro=TAU / 16, liso=False)
    P.tubo([(0, 5.3, zt + 11.5), (0, 5.3, zt + 14.2)], [.05, .04], 'q_blanco', 5)
    P.cara([(0, 5.3, zt + 14.1), (1.7, 5.3, zt + 13.8), (1.7, 5.3, zt + 13.), (0, 5.3, zt + 13.1)], 'q_bandera')
    for s in (-1, 1):
        a, b = sorted((s * w / 2, s * (w / 2 + 5.5)))
        muros(P, r, a, b, -d + 1.5, -1, z, h, 'w_tabla_b', est(w=2.2, zi=.4, zs=2.8, cruz=(4, 3), paso=3.4, jamba='q_trim', sill=None))
        cuatro_aguas(P, a, b, -d + 1.5, -1, z + h, 1.9, .5, 'q_teja3', 'q_trim')
        chimenea(P, s * 13.5, -d * .55, zt + 1, zt + 5.4, 'w_ladrillo', 1.2, 1.)
    for k in range(8):
        mata(P, r, -15 + 30 * k / 7, g + 2.9, .55, .7, r.choice(['h_hortensia', 'h_seto2', 'h_rosal2']))


def tribuna(P, r):
    n, w = 6, 26.
    for k in range(n):
        P.caja(-w / 2, w / 2, -1.1 * (k + 1), -1.1 * k, -1. if k == 0 else 0, .55 + .5 * k, 'q_blanco' if kit.NIVEL else 'q_trim')
        if kit.NIVEL == 0:
            for i in range(4):
                a = -w / 2 + .4 + i * 6.4
                P.caja(a, a + 5.8, -1.1 * k - .7, -1.1 * k - .3, .85 + .5 * k, .93 + .5 * k, 'q_verde')
                for q in (a + .3, a + 2.9, a + 5.5):
                    P.caja(q - .04, q + .04, -1.1 * k - .55, -1.1 * k - .45, .55 + .5 * k, .85 + .5 * k, 'q_fierro')
    P.cara([(-w / 2, 6.6, 0), (w / 2, 6.6, 0), (w / 2, 6.6, 6.4), (-w / 2, 6.6, 6.4)], 'w_tabla_v')
    for s in (-1, 1):
        P.cara([(s * w / 2, 0, 0), (s * w / 2, 6.6, 0), (s * w / 2, 6.6, 6.4), (s * w / 2, 5.5, 6.), (s * w / 2, 0, 1.)], 'w_tabla_v')
    m = 9
    for k in range(m):
        a, b = -w / 2 - .5 + (w + 1) * k / m, -w / 2 - .5 + (w + 1) * (k + 1) / m
        t = 'q_lona' if k % 2 else 'q_bandera'
        P.cara([(a, -.6, 5.6), (b, -.6, 5.6), (b, 7., 6.9), (a, 7., 6.9)], t), P.cara([(a, -.6, 5.6), (b, -.6, 5.6), (b, -.6, 5.15), ((a + b) / 2, -.6, 4.95), (a, -.6, 5.15)], t)
    for k in range(6):
        u = -w / 2 + .1 + (w - .2) * k / 5
        poste(P, u, .2, .3, 5.7, .14, 'q_blanco')
        P.tubo([(u, 6.7, 6.8), (u, 6.7, 9.)], [.04, .03], 'q_blanco', 4), P.cara([(u, 6.7, 9.), (u + 1.3, 6.7, 8.75), (u, 6.7, 8.4)], 'q_bandera')


def mirador(P, r):
    """Torre de piedra con escalera que la rodea y terraza cubierta"""
    redondo(P, 0, 0, [(7.6, -2.5), (7.4, .5), (0, .5)], 'q_piedra', (24, 16, 10), liso=False)
    R, H = 3.1, 18.
    redondo(P, 0, 0, [(R + .5, .5), (R + .2, 1.6), (R, 2.), (R - .15, H)], 'w_campo', (20, 14, 8))
    n = (56, 14, 7)[kit.NIVEL]
    paso = 2.25 * TAU
    for k in range(n):
        a, b = paso * k / n + math.pi / 2, paso * (k + 1) / n + math.pi / 2
        z = .5 + (H - .5) * (k + 1) / n
        A, B = [(q * math.cos(a), -q * math.sin(a)) for q in (R - .1, R + 1.5)], [(q * math.cos(b), -q * math.sin(b)) for q in (R - .1, R + 1.5)]
        z0 = z - (H - .5) / n
        P.cara([(*A[0], z), (*A[1], z), (*B[1], z), (*B[0], z)], 'q_trim2'), P.cara([(*A[0], z - .5), (*A[1], z - .5), (*B[1], z - .5), (*B[0], z - .5)], 'q_piedra')
        P.cara([(*A[0], z - .5), (*A[1], z - .5), (*A[1], z), (*A[0], z)], 'q_trim2')
        P.cara([(*A[1], z - .5), (*B[1], z - .5), (*B[1], z + .85), (*A[1], z + .85)], 'w_campo')
    redondo(P, 0, 0, [(R - .15, H - 2.2), (R + 2.2, H - .3), (R + 2.2, H + .3), (0, H + .3)], 'q_trim2', (20, 14, 8), liso=False)
    m = 12
    for k in range(m):
        t, v = TAU * (k + .5) / m, TAU * (k + 1.5) / m
        q = R + 1.95
        baranda(P, (q * math.cos(t), q * math.sin(t)), (q * math.cos(v), q * math.sin(v)), H + .3, 'q_trim', 1., .5)
        if k % 2 == 0:
            columna(P, (R + .6) * math.cos(t), (R + .6) * math.sin(t), H + .3, 3.4, .2, 'q_marmol', (8, 5, 4))
    redondo(P, 0, 0, [(R + 1.1, H + 3.7), (R + 1.1, H + 4.1), (0, H + 4.1)], 'q_trim', (20, 14, 8), liso=False), redondo(P, 0, 0, domo(R + 1., H + 4.1, 3.4, 6, .3), 'q_cobre', (20, 14, 8))
    redondo(P, 0, 0, [(.35, H + 7.3), (.45, H + 8.1), (.1, H + 8.8), (0, H + 11.)], 'q_oro', 6)


def molino(P, r):
    redondo(P, 0, 0, [(5.6, -2), (5.5, .6), (0, .6)], 'q_piedra', (18, 12, 8), liso=False)
    redondo(P, 0, 0, [(4.1, .5), (3.7, 4), (3.1, 9.6)], 'w_blanco', (18, 12, 8))
    redondo(P, 0, 0, [(3.7, 9.3), (3.75, 9.7), (2.6, 11.4), (.2, 13.), (0, 13.6)], 'q_paja', (18, 12, 8))
    q = [(-.65, .6), (.65, .6), (.65, 2.3), (0, 2.95), (-.65, 2.3)]
    P.cara([(u, -4.15, z) for u, z in q], 'q_azul')
    P.caja(-.9, .9, 3.8, 4.1, .6, 3.1, 'q_trim')
    for z, R in ((4.6, 3.72), (7.2, 3.44)):
        P.caja(-.4, .4, R - .3, R + .05, z, z + 1.1, 'q_azul'), quad(P, -.3, .3, z + .1, z + 1., R + .07, 'vidrio')
    P.tubo([(0, -2.4, 10.4), (0, -4.6, 10.7)], [.24, .2], 'q_madera_o', 6)
    for k in range(4):
        a = TAU * k / 4 + .35
        c, s = math.cos(a), math.sin(a)
        f = lambda x, y, o=4.45: (x * c - y * s, -o, 10.7 + x * s + y * c)
        P.cara([f(0, -.09), f(7.4, -.07), f(7.4, .07), f(0, .09)], 'q_madera_o')
        P.cara([f(1.2, .1), f(7.2, .1), f(7.2, 1.5), f(1.2, 1.2)], 'q_lona')
        if kit.NIVEL == 0:
            for i in range(9):
                x = 1.2 + 6 * i / 8
                P.cara([f(x - .03, 0, 4.5), f(x + .03, 0, 4.5), f(x + .03, 1.45, 4.5), f(x - .03, 1.45, 4.5)], 'q_madera_o')
    gradas(P, -1, 1, 5.4, .6)


def bodega_vino(P, r):
    """Casa de la viña: nave de piedra con arcos, patio de barricas y torre chata"""
    z, h = .3, 4.6
    terraza(P, -14, 14, -12, 6, z, 'q_piedra', 'q_losa2')
    muros(P, r, -12, 7, -10, 0, z, h, 'w_campo', est(w=2.2, zi=0, zs=2.1, arco='medio', paso=3.8, fondo='q_madera', jamba='q_trim2', sill=None))
    dos_aguas(P, -12, 7, -10, 0, z + h, 3.4, .7, 'q_teja2', 'w_campo', 'u', 'q_madera_o', 'vidrio2')
    muros(P, r, 7, 12.5, -9, 1.6, z, h + 3.6, 'w_ocre', est(w=1.1, zi=1., zs=2.4, arco='medio', paso=3.2, jamba='q_trim2'), puertas={'f': (None, 1.5, 2.3, 'q_madera', 'medio')})
    cuatro_aguas(P, 7, 12.5, -9, 1.6, z + h + 3.6, 1.7, .7, 'q_teja2')
    pergola(P, -11.6, 3, .2, 4.4, z, 2.9, 'q_madera_o', 'h_vid', r)
    for k in range(7):
        u, o = -10.5 + 2. * k, 1.2
        q = dm.Pieza()
        redondo(P, u, o, [(.42, z), (.55, z + .5), (.42, z + 1.05), (0, z + 1.05)], 'q_madera_c', (9, 6, 4))
    for k in range(3):
        redondo(P, 9 + k * 1.3, 4., [(.42, z), (.55, z + .5), (.42, z + 1.05), (0, z + 1.05)], 'q_madera', (9, 6, 4))


def observatorio(P, r):
    z = 1.
    terraza(P, -9, 13.5, -9, 9, z, 'q_sillar')
    gradas(P, -2, 2, 9, z)
    R = 6.
    redondo(P, 0, 0, [(R + .3, z), (R + .3, z + .8), (R, z + .9), (R, z + 6.4), (R + .4, z + 6.5), (R + .4, z + 7.)], 'w_cantera', (28, 18, 12))
    choca(-R * .8, R * .8, -R * .8, R * .8, z, z + 7)
    for k in range(10):
        t = TAU * k / 10 + math.pi / 2
        c, s = math.cos(t), math.sin(t)
        for g, a, m, z0, z1 in ((.8, .04, 'q_trim', 1.4, 5.4), (.58, .08, 'q_verde' if k == 0 else ec.vidrio(r, .2), 1.6 if k else .05, 5.2)):
            if g > .7 and (kit.NIVEL or k == 0):
                continue
            P.cara([((R + a) * c - s * q * g, -((R + a) * s + c * q * g), z + zz) for q, zz in ((-1, z0), (1, z0), (1, z1), (-1, z1))], m)
    # Cúpula de cobre con su rendija y el telescopio
    redondo(P, 0, 0, [(R + .1, z + 7.), (R + .1, z + 8.)] + domo(R + .1, z + 8., R * .95, 8, .2), 'q_cobre', (28, 18, 12))
    m = 7
    for k in range(m):
        a, b = math.pi * .52 * k / m + .12, math.pi * .52 * (k + 1) / m + .12
        q = [(1.02 * (R + .1) * math.cos(a), z + 8. + (R * .95 + .1) * math.sin(a)), (1.02 * (R + .1) * math.cos(b), z + 8. + (R * .95 + .1) * math.sin(b))]
        P.cara([(-.85, -q[0][0], q[0][1]), (.85, -q[0][0], q[0][1]), (.85, -q[1][0], q[1][1]), (-.85, -q[1][0], q[1][1])], 'sombra')
        for s in (-1, 1):
            P.cara([(s * .85, -q[0][0], q[0][1]), (s * 1.1, -q[0][0], q[0][1]), (s * 1.1, -q[1][0] * 1.02, q[1][1] + .1), (s * .85, -q[1][0] * 1.02, q[1][1] + .1)], 'q_cobre2')
    P.tubo([(0, -2, z + 9.6), (0, -6.8, z + 13.4)], [.6, .5], 'q_blanco', 10), P.tubo([(0, -6.6, z + 13.25), (0, -7., z + 13.55)], [.62, .62], 'q_oro', 10)
    muros(P, r, 5, 12.5, -4, 4, z, 3.9, 'w_cantera', est(w=1.3, zi=.6, zs=2.8, jamba='q_trim', cruz=(2, 4), paso=2.6))
    cornisa(P, 5, 12.5, -4, 4, z + 3.9, .35, .3, 'q_trim'), cuatro_aguas(P, 5, 12.5, -4, 4, z + 4.25, 1.8, .1, 'q_patina', 'q_trim')


def embarcadero(P, r):
    """Casita del lago sobre pilotes; o+ entra al agua"""
    P.caja(-4, 4, -5, 1.5, .1, .35, 'q_madera_c'), P.caja(-1.1, 1.1, 1.5, 11, .1, .35, 'q_madera_c'), P.caja(-3.4, 3.4, 9, 11, .1, .35, 'q_madera_c')
    for u, o in ((-3.8, 1.3), (3.8, 1.3), (-3.8, -4.8), (3.8, -4.8), (-1, 5), (1, 5), (-3.2, 10.8), (3.2, 10.8), (-1, 8.8), (1, 8.8)):
        poste(P, u, o, -4.5, .35 if o < 2 else 1.1, .22, 'q_madera_o')
    muros(P, r, -3., 3., -4.4, -.6, .35, 2.6, 'w_tabla_v', est(w=1., zi=.8, zs=1.9, jamba='q_trim', cruz=(2, 2), paso=2.4), puertas={'f': (None, 1.5, 2., 'q_madera', 'recto'), 'a': (None, 1.1, 2., 'q_madera', 'recto')})
    cuatro_aguas(P, -3., 3., -4.4, -.6, 2.95, 2.2, 1.3, 'q_patina', 'q_trim', remate='q_oro')
    for s in (-1, 1):
        baranda(P, (s * 3.9, -4.8), (s * 3.9, 1.4), .35, 'q_trim', .9, .4, False), poste(P, s * 3.8, 1.2, .35, 2.95, .16, 'q_trim')


def puente_lago(P, r):
    """Puente curvo de madera, 18 m"""
    L, A, n = 18., 1.5, (18, 9, 5)[kit.NIVEL]
    f = lambda u: .25 + 1.9 * (1 - (2 * u / L) ** 2)
    for k in range(n):
        a, b = -L / 2 + L * k / n, -L / 2 + L * (k + 1) / n
        P.cara([(a, -A, f(a)), (b, -A, f(b)), (b, A, f(b)), (a, A, f(a))], 'q_madera_c'), P.cara([(a, -A, f(a) - .3), (b, -A, f(b) - .3), (b, A, f(b) - .3), (a, A, f(a) - .3)], 'q_madera')
        for s in (-1, 1):
            P.cara([(a, s * A, f(a) - .3), (b, s * A, f(b) - .3), (b, s * A, f(b)), (a, s * A, f(a))], 'q_rojo')
            for z in (.45, .9):
                P.cara([(a, s * A, f(a) + z), (b, s * A, f(b) + z), (b, s * A, f(b) + z + .1), (a, s * A, f(a) + z + .1)], 'q_rojo')
            poste(P, a, s * A, f(a) - .3, f(a) + 1.05, .14, 'q_rojo')
    for u in (-L / 2, L / 2):
        P.caja(u - .8, u + .8, -A - .2, A + .2, -3., .24, 'q_piedra')


def torre_laberinto(P, r):
    """El premio del centro del laberinto: glorieta alta a la que se sube"""
    redondo(P, 0, 0, [(3.4, -1.5), (3.4, 2.6), (0, 2.6)], 'q_piedra', (8, 8, 8), giro=TAU / 16, liso=False)
    gradas(P, -1, 1, 3.1, 2.6, 'q_trim2')
    q = dm.Pieza()
    quiosco(q, random.Random(2), 2.7, 8, 'q_cobre', 'q_trim', 'q_losa', 2.4, .1)
    une(P, q, 0, 0, 2.6)
    for k in range(8):
        t = TAU * (k + .5) / 8
        mata(P, r, 3.7 * math.cos(t), 3.7 * math.sin(t), .5, .8, 'h_buga' if k % 2 else 'h_seto2') if k not in (1, 2) else None


def escalera(P, r):
    """Escalinata de jardín para los desniveles: baja 3 m desde (o=0, z=0); lo que sobra queda bajo tierra"""
    n = 18
    for k in range(n):
        P.caja(-2, 2, .32 * k, .32 * (k + 1), -4., -3. * k / n, 'q_trim2', sin='a')
    for s in (-1, 1):
        a, b = sorted((s * 2, s * 2.45))
        P.cara([(a, 0, -4.2), (a, 0, .6), (a, -5.8, -2.4), (a, -5.8, -4.2)], 'q_piedra'), P.cara([(b, 0, -4.2), (b, 0, .6), (b, -5.8, -2.4), (b, -5.8, -4.2)], 'q_piedra')
        P.cara([(a, 0, .6), (b, 0, .6), (b, -5.8, -2.4), (a, -5.8, -2.4)], 'q_trim2'), P.cara([(a, -5.8, -4.2), (b, -5.8, -4.2), (b, -5.8, -2.4), (a, -5.8, -2.4)], 'q_piedra')


suelto('escalera', escalera, 'malla')
casona('lugar_invernadero', invernadero_real)
casona('lugar_capilla', capilla)
casona('lugar_club', club)
casona('lugar_observatorio', observatorio)
casona('lugar_bodega', bodega_vino)
suelto('lugar_tribuna', tribuna, 'malla')
suelto('lugar_mirador', mirador, 'malla')
suelto('lugar_molino', molino, [[-3.4, 3.4, -3.4, 3.4, -1., 12.], [-5., 5., -5., 5., -1.5, .6]])
suelto('lugar_embarcadero', embarcadero, 'malla')
suelto('lugar_puente', puente_lago, 'malla')
suelto('lugar_torre_laberinto', torre_laberinto, 'malla')


# ---------------------------------------------------------------- el Palacio del Cobre
# Cabe en un círculo de 50 m: la glorieta le da la vuelta. El frente (o+) es el patio de honor
PM, PT, PC = 'w_cantera', 'q_trim', 'q_patina'
ZP = 1.4
ventanal = dict(w=1.7, zi=.5, zs=3.9, arco='medio', jamba=PT, cruz=(2, 3), luz=.3, hondo=.35, sill=None)
noble = dict(w=1.55, zi=.45, zs=4.1, jamba=PT, cruz=(2, 4), luz=.22, hondo=.3, sill=None)
alta = dict(w=1.4, zi=.5, zs=2.9, jamba=PT, cruz=(2, 2), luz=.2, hondo=.25, sill=PT)


def cuerpo_palacio(P, r, u0, u1, o0, o1, lados='fdai', paso=3.9, ciego='', puertas=None, pisos=(5.6, 5.8, 4.2), bajo='q_sillar', arco='medio'):
    z = ZP
    for k, h in enumerate(pisos):
        muros(P, r, u0, u1, o0, o1, z, h, bajo if k == 0 else PM, est(paso=paso, **(dict(ventanal, arco=arco), noble, alta)[k]), lados, puertas if k == 0 else None, ciego)
        z += h
        s = (.3, .2, .75)[k] if k < len(pisos) - 1 else .75
        P.caja(u0 - s, u1 + s, o0 - s, o1 + s, z - (.35 if s < .5 else .1), z + (.12 if s < .5 else .55), PT)
    return z + .55


def palacio_centro(P, r):
    z = ZP
    terraza(P, -24, 24, -27, 5, z, 'q_sillar', 'q_losa')
    zt = cuerpo_palacio(P, r, -15, 15, -15, 5, paso=4.2)
    zn = z + 5.6
    # Pórtico: arcos abajo y columnas de dos pisos arriba
    arqueria(P, -12, 12, 10.5, z - 1.4, zn, 7, 'q_sillar', z + 2.1, 1., 2.1, PT, fondo_lejos='sombra')
    for s in (-1, 1):
        muro_solo(P, *sorted((s * 11, s * 12)), 5, 10.5, 0, zn, 'q_sillar')
    P.caja(-12.4, 12.4, 5, 10.9, zn - .3, zn, PT, 'q_losa')
    choca(-12, 12, 5, 10.5, zn - .4, zn)
    H = 10.
    for k in range(8):
        u = -11 + 22 * k / 7
        columna(P, u, 9.7, zn, H, .78, 'q_marmol', (12, 8, 4))
        if k < 7:
            baranda(P, (u + .9, 9.9), (u + 22 / 7 - .9, 9.9), zn, PT, 1.05, .5)
    P.caja(-12.6, 12.6, 5, 10.9, zn + H, zn + H + 1.6, PT)
    fronton(P, -12.6, 12.6, -2, 10.9, zn + H + 1.6, 4.4, PM, PT, PC)
    # Sol de cobre en el frontón
    zf = zn + H + 3.1
    P.cara([(1.25 * math.cos(t), -11., zf + 1.25 * math.sin(t)) for t in [TAU * k / 20 for k in range(20)]], 'q_oro')
    if kit.NIVEL < 2:
        for k in range(16):
            t = TAU * k / 16
            P.cara([(1.4 * math.cos(t - .1), -11., zf + 1.4 * math.sin(t - .1)), (1.4 * math.cos(t + .1), -11., zf + 1.4 * math.sin(t + .1)), (2.1 * math.cos(t), -11., zf + 1.2 * math.sin(t) * 1.4)], 'q_cobre2')
    # Escalinata doble que abraza el patio
    n = 16
    for s in (-1, 1):
        for k in range(n):
            a = s * (4.4 + 9.2 * k / n)
            b = s * (4.4 + 9.2 * (k + 1) / n)
            P.caja(*sorted((a, b)), 11., 14.4, -.6, zn * (1 - (k + .5) / n), 'q_trim2')
        quad(P, *sorted((s * 4.4, s * 13.6)), -.6, 0, 14.4, 'q_sillar')
        for k in range(4):
            a, b = 4.4 + 9.2 * k / 4, 4.4 + 9.2 * (k + 1) / 4
            za, zb = zn * (1 - k / 4), zn * (1 - (k + 1) / 4)
            P.cara([(s * a, -14.45, max(0, za - .1)), (s * b, -14.45, max(0, zb - .1)), (s * b, -14.45, zb + 1.), (s * a, -14.45, za + 1.)], PT)
            P.cara([(s * a, -14.15, za + 1.), (s * b, -14.15, zb + 1.), (s * b, -14.45, zb + 1.), (s * a, -14.45, za + 1.)], PT)
        urn = dm.Pieza()
        urna(urn, r)
        une(P, urn, s * 14.3, 14.6)
    P.caja(-4.4, 4.4, 10.5, 14.4, -.6, zn, 'q_sillar', 'q_losa')
    baranda(P, (-4.4, 14.25), (4.4, 14.25), zn, PT, 1.05, .5)
    # Fuente de pared bajo el descanso
    P.caja(-3.2, 3.2, 14.4, 16.8, -.8, .8, 'q_trim2', 'q_agua'), quad(P, -1.4, 1.4, 1.1, 3.9, 14.46, 'q_azul')
    P.caja(-3.4, 3.4, 16.6, 17., -.8, .95, PT)
    for u in (-.8, 0, .8):
        P.tubo([(u, -14.4, 3.), (u, -15.1, 2.8), (u, -15.4, .8)], [.07, .08, .1], 'q_chorro', 5)
    # Base de la torre
    zb = zt + 7.6
    P.caja(-12.6, 12.6, -13.4, 3.4, zt - .3, zt + .7, PT)
    muros(P, r, -9.6, 9.6, -14.6 + 1.4, 3., zt + .5, 6.4, PM, est(w=2., zi=1.2, zs=3.9, arco='medio', paso=4.8, jamba=PT, cruz=(2, 4), luz=.4))
    cornisa(P, -9.6, 9.6, -13.2, 3., zt + 6.9, .7, .6, PT)
    for s in (-1, 1):
        for o in (-13., 2.8):
            redondo(P, s * 9.6, o, [(.9, zb), (.9, zb + 1.2), (.5, zb + 1.5), (1.15, zb + 2.5), (.8, zb + 3.3), (0, zb + 4.4)], PC, (10, 7, 5))
    # Tambor de columnas y cúpula de cobre
    R, o = 7.6, -5.1
    N = (36, 24, 16)
    redondo(P, 0, o, [(R + 1.6, zb - .2), (R + 1.6, zb + 1.), (R, zb + 1.1), (R, zb + 12.4), (R + 1.7, zb + 12.5), (R + 1.7, zb + 13.6), (R + .4, zb + 13.8), (R + .4, zb + 15.6), (R + .7, zb + 15.7), (R + .7, zb + 16.1)], PT, N)
    m = 16
    for k in range(m):
        t = TAU * k / m
        c, s = math.cos(t), math.sin(t)
        columna(P, (R + 1.05) * c, o + (R + 1.05) * s, zb + 1., 11.5, .46, 'q_marmol', (7, 5, 4))
        t += TAU / m / 2
        c, s = math.cos(t), math.sin(t)
        P.cara([((R + .05) * c - s * q * .7, -(o + (R + .05) * s + c * q * .7), zb + zz) for q, zz in ((-1, 2.4), (1, 2.4), (1, 9.7), (.6, 10.6), (-.6, 10.6), (-1, 9.7))], 'vidrio_luz' if k % 3 == 0 else 'vidrio2')
    zc = zb + 16.1
    A = 12.8
    perfil = domo(R + .55, zc, A, 9, 1.9)
    redondo(P, 0, o, perfil, PC, N)
    if kit.NIVEL < 2:
        for k in range(12):
            t = TAU * k / 12
            P.tubo([((q + .06) * math.cos(t), -(o + (q + .06) * math.sin(t)), b) for q, b in perfil], [.2] * len(perfil), 'q_cobre', 4)
            t += TAU / 24
            if k % 2 == 0:
                q, b = perfil[3]
                redondo(P, (q - .1) * math.cos(t), o + (q - .1) * math.sin(t), [(.75, b - .9), (.75, b + .5), (.4, b + 1.1), (0, b + 1.4)], 'q_cobre2', (8, 5, 4))
    # Linterna y aguja
    zl = zc + A * math.sin(math.acos(1.9 / (R + .55)))
    redondo(P, 0, o, [(2.5, zl - .3), (2.5, zl + .5), (1.35, zl + .5), (1.35, zl + 4.4), (2.3, zl + 4.6), (2.3, zl + 5.)], PT, (16, 10, 8))
    for k in range(8):
        t = TAU * k / 8
        columna(P, 1.95 * math.cos(t), o + 1.95 * math.sin(t), zl + .5, 4.1, .2, 'q_marmol', (7, 5, 4))
    redondo(P, 0, o, domo(2.2, zl + 5., 2.3, 6, .3), 'q_cobre', (16, 10, 8))
    redondo(P, 0, o, [(.32, zl + 7.1), (.5, zl + 7.8), (.75, zl + 8.3), (.5, zl + 8.9), (.18, zl + 9.3), (.12, zl + 15.5), (0, zl + 16.5)], 'q_oro', (10, 7, 5))
    # Salón de cristal hacia el jardín
    q = 7.4
    redondo(P, 0, -15, [(q, ZP), (q, ZP + .8)], 'q_sillar', (24, 16, 12), math.pi / 2, math.pi * 1.5), redondo(P, 0, -15, [(q, ZP + .8), (q, ZP + 6.4)], 'q_inv', (24, 16, 12), math.pi / 2, math.pi * 1.5, liso=False)
    redondo(P, 0, -15, [(q + .4, ZP + 6.4), (q + .4, ZP + 7.)], PT, (24, 16, 12), math.pi / 2, math.pi * 1.5), redondo(P, 0, -15, domo(q + .3, ZP + 7., 4., 6), PC, (24, 16, 12), math.pi / 2, math.pi * 1.5)
    choca(-6, 6, -21, -15, ZP, ZP + 7)
    if kit.NIVEL < 2:
        for k in range(13):
            t = math.pi + math.pi * k / 12
            poste(P, (q + .08) * math.cos(t), -15 + (q + .08) * math.sin(t), ZP + .8, ZP + 6.4, .2, PT)
    # Terraza del jardín con su balaustrada y dos escaleras
    for a, b in (((-24, -26.8), (-7, -26.8)), ((7, -26.8), (24, -26.8)), ((-24, -26.8), (-24, -14)), ((24, -26.8), (24, -14))):
        baranda(P, a, b, z, PT, 1., .9)
    g = dm.Pieza()
    gradas(g, -7, 7, 0, z, 'q_trim2')
    une(P, g, 0, -27, 0, 180)


def palacio_ala(P, r, s):
    """Ala, pabellón de la punta y brazo del patio; s: -1 izquierda, 1 derecha"""
    z = ZP
    a, b = sorted((s * 15, s * 34))
    terraza(P, *sorted((s * 15, s * 45)), -14, 6, z, 'q_sillar', 'q_losa')
    zt = cuerpo_palacio(P, r, a, b, -10, 2, 'fa', paso=4.7, arco='recto')
    for o, g in ((1.6, 0), (-9.6, 180)):
        baranda(P, (a, o + (.7 if g == 0 else -.7)), (b, o + (.7 if g == 0 else -.7)), zt, PT, 1.05, .95)
    # Mansarda de cobre
    P.tronco((a, b, -9.6, 1.6), zt, (a + .2, b - .2, -7.9, -.1), zt + 4.2, PC), P.tronco((a, b, -8.1, .1), zt + 4.2, (a, b, -4.3, -3.7), zt + 5.4, 'q_cobre')
    for k in range(4):
        u = a + 19 * (k + .5) / 4
        buhardilla(P, r, u, 1.2, zt + .7, PT, PC, 1.7, 2., 2.)
        q = dm.Pieza()
        buhardilla(q, r, 0, 0, zt + .7, PT, PC, 1.7, 2., 2.)
        une(P, q, u, -9.2, 0, 180)
    for u in (a + 6, b - 5):
        chimenea(P, u, -4, zt + 4.6, zt + 8.2, PM, 1.8, 1.1)
    # Pabellón alto de la punta
    a, b = sorted((s * 33.4, s * 44.4))
    zp = cuerpo_palacio(P, r, a, b, -12.5, 4.5, 'fdai', paso=4.2, ciego='i' if s > 0 else 'd', arco='recto')
    um = (a + b) / 2
    muros(P, r, a + .6, b - .6, -11.9, 3.9, zp - .1, 3.4, PM, est(w=1.2, zi=.7, zs=2.3, paso=3.6, jamba=PT, luz=.3))
    cornisa(P, a + .6, b - .6, -11.9, 3.9, zp + 3.3, .4, .5, PT)
    zp += 3.7
    # Techo hinchado como cúpula cuadrada
    f = [(0, 0), (.25, 1.6), (.9, 3.4), (2.2, 5.2), (3.7, 6.4)]
    for (i, h0), (j, h1) in zip(f, f[1:]):
        P.tronco((a + .5 + i, b - .5 - i, -12 + i, 4 - i), zp + h0, (a + .5 + j, b - .5 - j, -12 + j, 4 - j), zp + h1, PC, sin='' if j == 3.7 else 't')
    P.caja(a + 4.2, b - 4.2, -8.3, .3, zp + 6.4, zp + 6.9, 'q_cobre2')
    redondo(P, um, -4, [(1.3, zp + 6.8), (1.3, zp + 9.), (1.7, zp + 9.1), (1.2, zp + 10.1), (.3, zp + 11.), (.12, zp + 13.6), (0, zp + 14.)], 'q_cobre', (10, 7, 5))
    # Brazo bajo del patio de honor, con azotea
    a, b = sorted((s * 34.4, s * 42.4))
    z1 = z + 5.6
    terraza(P, a - .8, b + .8, 4.5, 23.4, z, 'q_sillar', 'q_losa')
    muros(P, r, a, b, 4.5, 22, z, 5.6, 'q_sillar', est(paso=3.5, **ventanal), 'fdi', puertas={'d' if s < 0 else 'i': (2, 2.2, 4., 'q_verde', 'medio')})
    P.caja(a - .5, b + .5, 4.5, 22.5, z1, z1 + .55, PT, 'q_losa')
    for p, q in (((a, 22.1), (b, 22.1)), ((a, 4.8), (a, 22.1)), ((b, 4.8), (b, 22.1))):
        baranda(P, p, q, z1 + .55, PT, 1.05, .95)
    for o in (10, 16):
        maceta(P, r, um, o, z1 + .55, .6, 'q_marmol', 'h_naranjo')
    g = dm.Pieza()
    gradas(g, -2.2, 2.2, 0, z, 'q_trim2')
    une(P, g, (b if s < 0 else a) + (.8 if s < 0 else -.8), 13.3, 0, 90 if s < 0 else -90)


def palacio_reja(P, r):
    """Reja del patio de honor: pilares, lanzas y el portón dorado"""
    R, n = 46.5, 22
    for k in range(n + 1):
        t = math.pi / 2 + (k - n / 2) / n * 1.62
        u, o = R * math.cos(t), R * math.sin(t)
        if abs(u) < 5:
            continue
        P.caja(u - .45, u + .45, o - .45, o + .45, -1., 3.2, 'q_sillar'), P.caja(u - .6, u + .6, o - .6, o + .6, 3.2, 3.45, PT)
        if k % 2 == 0:
            redondo(P, u, o, [(.2, 3.4), (.45, 3.8), (.3, 4.3), (0, 4.6)], 'q_oro', (8, 5, 4))
        t2 = math.pi / 2 + (k + 1 - n / 2) / n * 1.62
        u2, o2 = R * math.cos(t2), R * math.sin(t2)
        if k == n or abs(u2) < 5:
            continue
        q = dm.Pieza()
        L = math.hypot(u2 - u, o2 - o)
        q.caja(-L / 2, L / 2, -.25, .25, -1., .5, 'q_sillar')
        for z in (.75, 2.6):
            q.caja(-L / 2, L / 2, -.04, .04, z, z + .08, 'q_fierro')
        if kit.NIVEL < 2:
            m = (8, 4)[kit.NIVEL]
            for i in range(m):
                x = -L / 2 + L * (i + .5) / m
                q.caja(x - .022, x + .022, -.022, .022, .5, 3.1, 'q_fierro', sin='tia'), q.caja(x - .05, x + .05, -.02, .02, 3., 3.25, 'q_oro', sin='tia')
        une(P, q, (u + u2) / 2, (o + o2) / 2, 0, -math.degrees(math.atan2(o2 - o, u2 - u)))
    for s in (-1, 1):
        P.caja(s * 5.2 - .8, s * 5.2 + .8, 45.4, 47., -1., 5., 'q_sillar'), P.caja(s * 5.2 - 1.05, s * 5.2 + 1.05, 45.15, 47.25, 5., 5.4, PT)
        q = dm.Pieza()
        figura(q, 5.4, 'q_oro', 2 if s > 0 else 0)
        une(P, q, s * 5.2, 46.2)
        hoja = dm.Pieza()
        hoja_reja(hoja, s, 4., 3.9, 'q_fierro', 70)
        une(P, hoja, s * 2.1, 46.2)
    P.tubo([(-4.4 * math.cos(t), -46.2, 4.4 + 1.6 * math.sin(t)) for t in [math.pi * k / 12 for k in range(13)]], [.08] * 13, 'q_fierro', 5)
    P.tubo([(-4.4 * math.cos(t), -46.2, 4.4 + 2.2 * math.sin(t)) for t in [math.pi * k / 12 for k in range(13)]], [.06] * 13, 'q_oro', 5)
    redondo(P, 0, 46.2, [(.2, 6.5), (.6, 7.), (.5, 7.6), (0, 8.2)], 'q_oro', 8)


casona('palacio_centro', palacio_centro)
casona('palacio_izq', lambda P, r: palacio_ala(P, r, -1))
casona('palacio_der', lambda P, r: palacio_ala(P, r, 1))
suelto('palacio_reja', palacio_reja, 'malla')


C.guarda()
