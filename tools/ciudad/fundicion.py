"""Modelos de La Fundición: naves de ladrillo con diente de sierra, casitas obreras, fondas, talleres, bodegas vueltas
departamentos, y lo del cobre: el horno, las chimeneas, la rotonda del tren, los tanques y las tuberías."""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kit
from kit import ds, ec, material

TAU = math.tau
C = kit.Catalogo('fundicion')
SOLO = [a for a in sys.argv if a.startswith('--solo=')]

# ---------------------------------------------------------------- materiales
LADRILLOS = ['8d5c49', '704d41', 'a5745c', '94604d', 'b38c6e', '574640', 'bca081', '7f695d', 'a1684f', '6b5449',
             'cdc3b2', '7d8d82', '6e7f8c', 'b9a99a']  # los últimos cuatro, tabique pintado
for k, c in enumerate(LADRILLOS):
    material(f'f_l{k}', c, 'ladrillo', .9, clase=kit.MURO)
for k, c in enumerate(['d9ab5e', '86aba4', 'cb6d4d', 'e6dac0', '5b7d98', 'a3b887', 'd99a88', 'b8463a', 'f0e6d2', '3f6d66', 'c98b3c', '8f86a8']):
    material(f'f_c{k}', c, 'cal', .9, clase=kit.MURO)
for k, c in enumerate(['8a4c32', '8e9494', '4d6b5c', '48637a', 'c8bb98', '6d2f29', 'a9aeab', '9c6b3f']):
    material(f'f_m{k}', c, 'lamina', .55, .25, metros=(1.1, 4.))
    material(f'f_mh{k}', c, 'rayado', .55, .2, metros=(1.4, 3.5))
material('f_zinc', '9ba1a1', 'lamina', .45, .35, metros=(2., 4.))
material('f_oxido', '7e4229', 'lamina', .8, .1, metros=(1.1, 4.))
material('f_oxl', '84472c', 'cal', .85, .1)
material('f_teja', '9a4e36', 'teja')
material('f_pizarra', '4a4e55', 'teja', metros=(2.6, 2.6))
material('f_patina', '649a8b', 'lamina', .5, .2, metros=(2., 4.))
material('f_cobre', 'b8683e', 'liso', .32, .55)
material('f_conc', 'a8a297', 'losa', .92)
material('f_brea', '56534f', 'losa', .95)
material('f_piedra', 'a19a8b', 'piedra', .9)
material('f_sillar', 'c1b59d', 'sillar', .9)
material('f_acero', '34383b', 'liso', .5, .4)
material('f_verde', '2f4c40', 'liso', .5)
material('f_rojo', '7d2c23', 'liso', .5)
material('f_azul', '2c4a66', 'liso', .5)
material('f_crema', 'ddd1b4', 'liso', .6)
material('f_ama', 'd49a2e', 'liso', .55)
material('f_blanco', 'e4dfd2', 'liso', .6)
material('f_gris', '7f8482', 'liso', .5, .2)
material('f_tubo', 'a07a55', 'cal', .6, .15)
material('f_tubo2', '5f7f72', 'cal', .6, .15)
material('f_tubo3', '999d98', 'cal', .5, .2)
material('f_tabla', '6d4c33', 'rayado', .85, metros=(1.4, 3.))
material('f_viejo', '7d6b56', 'rayado', .9, metros=(1.8, 3.))
material('f_dur', '55402f', 'madera', .9)
material('f_carbon', '24221f', 'hojas', .95, metros=(2.5, 2.5))
material('f_escoria', '5c5148', 'hojas', .95, metros=(3., 3.))
material('f_lingote', 'c27a48', 'liso', .3, .6)
material('f_brasa', 'ff7a2a', clase=kit.LUZ)
material('f_foco', 'f4d79a', clase=kit.LUZ)
material('f_agua', '2a5750', rug=.06, clase=kit.AGUA)
material('f_pasto', '6c8443', 'hojas', .95, metros=(3., 3.))
for k, c in enumerate(['2f4c40', '7d2c23', '2c4a66', '8a5a34', '3d3a37', 'b98a3a', '5b7f86']):
    material(f'f_p{k}', c, 'rayado', .6, metros=(.9, 3.))
MARCOS = ['f_verde', 'f_acero', 'f_rojo', 'f_crema', 'f_azul', 'f_blanco']
FLORES = ['flor_r', 'flor_m', 'flor_a']


# ---------------------------------------------------------------- piezas
def nueva():
    return kit.Pieza()


def enchueca(P, r, k):
    """Las casas viejas no están a plomo. Aquí todo se ladea en línea recta: con las ondas de ds.enchueca se abren
    rendijas donde un paño entero toca a otro partido por ventanas"""
    a, b, c, d = (r.uniform(-1, 1) * k * q for q in (.013, .009, .004, .0016))
    P.v = [(x + a * z, y + b * z + d * x * z, z + c * x * z) for x, y, z in P.v]


def recorta(P, tope, fijos=()):
    """Quita los pedacitos más chicos hasta que el arreglo quepa en `tope` triángulos"""
    total, peso, fuera = 0, [], set()
    for i, f in enumerate(P.f):
        o, area = P.v[f[0]], 0.
        for a, b in zip(f[1:], f[2:]):
            u, w = [P.v[a][k] - o[k] for k in range(3)], [P.v[b][k] - o[k] for k in range(3)]
            area += math.sqrt((u[1] * w[2] - u[2] * w[1]) ** 2 + (u[2] * w[0] - u[0] * w[2]) ** 2 + (u[0] * w[1] - u[1] * w[0]) ** 2) / 2
        if area < kit.MINIMA[kit.NIVEL] * (.25 if P.liso[i] else 1.):
            fuera.add(i)  # el kit de todos modos la tira
            continue
        total += len(f) - 2
        if P.m[i] not in fijos:
            peso.append((area / (len(f) - 2), i))
    if total <= tope:
        return
    for _, i in sorted(peso):
        if total <= tope:
            break
        fuera.add(i)
        total -= len(P.f[i]) - 2
    uv, k = [], 0
    for i, f in enumerate(P.f):
        if i not in fuera:
            uv += P.uv[k:k + len(f)]
        k += len(f)
    P.uv = uv
    P.f, P.m, P.liso = ([q for i, q in enumerate(l) if i not in fuera] for l in (P.f, P.m, P.liso))


def copa(P, r, x, o, z, R, mats, n=60):
    """Mata de hojas sueltas alrededor de un corazón oscuro"""
    if kit.NIVEL == 2 and R < .5:
        return
    ec.bola(P, r, x, o, z, R * .8, 'verde_o', 6)
    for _ in range(n if kit.NIVEL == 0 else n // 4):
        t, q = r.uniform(0, TAU), math.asin(r.uniform(-.75, 1.))
        d = (math.cos(t) * math.cos(q), math.sin(t) * math.cos(q), math.sin(q))
        e = (-math.sin(t), math.cos(t), 0.)
        g = (d[1] * e[2] - d[2] * e[1], d[2] * e[0] - d[0] * e[2], d[0] * e[1] - d[1] * e[0])
        c = [(x, -o, z)[k] + d[k] * R * r.uniform(.78, 1.08) for k in range(3)]
        giro, l = r.uniform(0, TAU), R * r.uniform(.24, .4) * (1 if kit.NIVEL == 0 else 1.7)
        hoja = []
        for a, m in ((0, 1.), (1.9, .55), (math.pi, .9), (-1.9, .55)):
            u, w = math.cos(a + giro) * l * m, math.sin(a + giro) * l * m
            hoja.append(tuple(c[k] + e[k] * u + g[k] * w + d[k] * .18 * l * math.cos(a) for k in range(3)))
        P.cara(hoja, r.choice(mats))


def mete(P, Q, giro=0., u=0., o=0., z=0.):
    """Agrega Q girada (giro 90: el frente de Q queda hacia la derecha) y movida"""
    a = math.radians(giro)
    c, s, n = math.cos(a), math.sin(a), len(P.v)
    P.v += [(x * c - y * s + u, x * s + y * c - o, q + z) for x, y, q in Q.v]
    P.f += [tuple(i + n for i in f) for f in Q.f]
    P.m += Q.m
    P.uv += Q.uv
    P.liso += Q.liso


def cil(P, a, b, R, mat, n=14, R1=None, tapa=True):
    """Cilindro entre dos puntos (u, o, z), con sus dos tapas"""
    V = kit.Vector
    A, B = V((a[0], -a[1], a[2])), V((b[0], -b[1], b[2]))
    R1 = R if R1 is None else R1
    if kit.NIVEL == 2 and max(R, R1) < .16:
        return
    n = min(n, (24, 9, 5)[kit.NIVEL])
    d = (B - A).normalized()
    x = d.cross(V((0, 0, 1)) if abs(d.z) < .9 else V((1, 0, 0))).normalized()
    y = d.cross(x)
    aro = lambda p, r: [tuple(p + (x * math.cos(TAU * k / n) + y * math.sin(TAU * k / n)) * r) for k in range(n)]
    P.loft([aro(A, R), aro(B, R1)], mat, tapa)
    if tapa:
        P.cara(aro(A, R)[::-1], mat)


def barra(P, a, b, g, mat):
    """Perfil de fierro cuadrado entre dos puntos (u, o, z)"""
    if g < (0, .1, .33)[kit.NIVEL]:
        return
    V = kit.Vector
    A, B = V((a[0], -a[1], a[2])), V((b[0], -b[1], b[2]))
    d = (B - A).normalized()
    x = d.cross(V((0, 0, 1)) if abs(d.z) < .9 else V((1, 0, 0))).normalized() * g / 2
    y = d.cross(x.normalized()) * g / 2
    e = [x + y, y - x, -x - y, x - y]
    L = (B - A).length
    for i in range(4):
        j = (i + 1) % 4
        P.cara([tuple(A + e[i]), tuple(A + e[j]), tuple(B + e[j]), tuple(B + e[i])], mat, uv=[(0, 0), (g, 0), (g, L), (0, L)])


def celosia(P, a, b, alto, g, mat, n=8, abre=0.):
    """Armadura plana entre a y b (cordón de abajo), con montantes y diagonales"""
    V = kit.Vector
    A, B, Z = V(a), V(b), V((0, 0, alto))
    if kit.NIVEL == 2:
        P.cara([(p.x, -p.y, p.z) for p in (A + Z * .3, B + Z * .3, B + Z * .7, A + Z * .7)], mat)
        return
    barra(P, A, B, g, mat), barra(P, A + Z, B + Z, g, mat)
    for k in range(n):
        p, q = A.lerp(B, k / n), A.lerp(B, (k + 1) / n)
        barra(P, *((p, q + Z) if k % 2 else (p + Z, q)), g * .7, mat)
        barra(P, p, p + Z, g * .7, mat)
    barra(P, B, B + Z, g, mat)


def aro(P, u, o, z, R, g, alto, mat, n=24):
    """Cincho de fierro"""
    if kit.NIVEL == 2:
        return
    P.torno(u, o, [(R, z), (R + g, z), (R + g, z + alto), (R, z + alto)], mat, n)


def plana(P, uc, w, zi, zs, o, marco, r=None, fondo=None, cruz=(2, 2)):
    """Ventana barata, sólo resaltada: para costados y traseras"""
    P.cara([(uc - w / 2 - .1, -(o + .03), zi - .1), (uc + w / 2 + .1, -(o + .03), zi - .1), (uc + w / 2 + .1, -(o + .03), zs + .1), (uc - w / 2 - .1, -(o + .03), zs + .1)], marco)
    P.cara([(uc - w / 2, -(o + .06), zi), (uc + w / 2, -(o + .06), zi), (uc + w / 2, -(o + .06), zs), (uc - w / 2, -(o + .06), zs)], fondo or ec.vidrio(r, .12))
    if kit.NIVEL == 0:
        for k in range(1, cruz[0]):
            u = uc - w / 2 + w * k / cruz[0]
            P.cara([(u - .025, -(o + .08), zi), (u + .025, -(o + .08), zi), (u + .025, -(o + .08), zs), (u - .025, -(o + .08), zs)], marco)
        for k in range(1, cruz[1]):
            z = zi + (zs - zi) * k / cruz[1]
            P.cara([(uc - w / 2, -(o + .08), z - .025), (uc + w / 2, -(o + .08), z - .025), (uc + w / 2, -(o + .08), z + .025), (uc - w / 2, -(o + .08), z + .025)], marco)


def ventana(P, r, u0, u1, z0, z1, o, uc, w, zi, zs, muro, marco, cruz=(2, 3), arco='recto', hondo=.24, luz=.13, sill=None):
    """Como la de estilos_casas, pero con los cruceros planos: gasta la quinta parte"""
    P.vano(u0, u1, z0, z1, o, uc, w, zi, zs, muro, ec.vidrio(r, luz), hondo, arco, dentro=muro, n=2 if arco == 'recto' else 12)
    if sill:
        P.caja(uc - w / 2 - .12, uc + w / 2 + .12, o, o + .14, zi - .12, zi, sill, sin='a')
    if kit.NIVEL == 2:
        return
    h, g, y = w / 2, .075, -(o - hondo + .06) if kit.NIVEL == 0 else -(o + .05)
    alza = {'recto': 0, 'medio': h, 'ojiva': h * 1.73, 'bajo': h * .35}[arco]
    q = lambda a, b, c, d: P.cara([(a, y, c), (b, y, c), (b, y, d), (a, y, d)], marco)
    q(uc - h, uc - h + g, zi, zs), q(uc + h - g, uc + h, zi, zs), q(uc - h, uc + h, zi, zi + g)
    if arco == 'recto':
        q(uc - h, uc + h, zs - g, zs)
    for k in range(1, cruz[0]):
        t = 2 * k / cruz[0] - 1
        q(uc + h * t - .025, uc + h * t + .025, zi, zs + alza * (1 - t * t if arco == 'bajo' else math.sqrt(1 - t * t)))
    for k in range(1, cruz[1]):
        z = zi + (zs - zi) * k / cruz[1]
        q(uc - h, uc + h, z - .025, z + .025)
    if alza > .5:
        q(uc - h, uc + h, zs - .03, zs + .03)


def hiedra(P, r, w, h, o=.1):
    """Enredadera: manchones de hojas pegados al muro, tupidos abajo y ralos arriba"""
    s, giro = r.choice([-1, 1]), r.uniform(0, 6)
    for k in range(230):
        z = h * (k / 230) ** 1.15
        an = (.16 - .07 * z / h) * w + .3
        x = s * (w * .43 - an * .5) + .35 * math.sin(z * .8 + giro) + r.uniform(-an, an) * .8
        x = max(-w / 2 + .35, min(w / 2 - .35, x))
        R, y = r.uniform(.14, .31), o + r.uniform(-.05, .12)
        a0, n = r.uniform(0, 6), 4
        P.cara([(x + R * r.uniform(.6, 1.) * math.cos(a0 + TAU * i / n), -(y + r.uniform(-.05, .09)), z + .25 + R * r.uniform(.6, 1.) * math.sin(a0 + TAU * i / n)) for i in range(n)],
               r.choice(['verde', 'verde', 'verde_o']))


def anuncio(P, r, w, d, z0, z1):
    """Anuncio viejo pintado en un costado: fondo deslavado, marco y la insignia"""
    F = nueva()
    g, h = min(d * .55, 8.), z1 - z0
    u = r.uniform(-.15, .15) * d
    a, b, c = r.choice([('f_c3', 'f_c7', 'f_c9'), ('f_c4', 'f_c8', 'f_c0'), ('f_c9', 'f_c3', 'f_c2'), ('f_c0', 'f_c7', 'f_c4'), ('f_c8', 'f_c4', 'f_c7')])
    F.cara([(u - g / 2, -.03, z0), (u + g / 2, -.03, z0), (u + g / 2, -.03, z1), (u - g / 2, -.03, z1)], b)
    F.cara([(u - g / 2 + .2, -.05, z0 + .2), (u + g / 2 - .2, -.05, z0 + .2), (u + g / 2 - .2, -.05, z1 - .2), (u - g / 2 + .2, -.05, z1 - .2)], a)
    q = r.randrange(3)
    if q == 0:
        engrane(F, u, (z0 + z1) / 2, .07, h * .34, b, c, 12)
    elif q == 1:
        for k in range(5):
            F.cara([(u - g / 2 + .2 + (g - .4) * (k + .5) / 5 - .25, -.07, z0 + .2), (u - g / 2 + .2 + (g - .4) * (k + .5) / 5 + .25, -.07, z0 + .2), (u, -.07, z0 + h * .5)], c)
        F.cara([(u + h * .22 * math.cos(t), -.09, z0 + h * .5 + h * .22 * math.sin(t)) for t in [TAU * k / 16 for k in range(16)]], b)
    else:
        # Una olla de colada con su chorro
        x, z = u - g * .1, z0 + h * .55
        F.cara([(x - h * .2, -.07, z + h * .2), (x + h * .24, -.07, z + h * .06), (x + h * .1, -.07, z - h * .18), (x - h * .16, -.07, z - h * .1)], b)
        F.cara([(x + h * .2, -.08, z + h * .08), (x + h * .27, -.08, z + h * .04), (x + h * .3, -.08, z0 + .3), (x + h * .24, -.08, z0 + .3)], c)
    s = r.choice([-1, 1])
    mete(P, F, 90 * s, s * w / 2 + s * .07, -d / 2)


def balcon(P, u0, u1, z, o, vuelo=.75, mat='f_acero', piso='f_conc'):
    P.caja(u0, u1, o, o + vuelo, z - .14, z, piso)
    y = -(o + vuelo - .03)
    for q in (.12, .5, .98):
        P.cara([(u0, y, z + q), (u1, y, z + q), (u1, y, z + q + .05), (u0, y, z + q + .05)], mat)
        for u in (u0 + .02, u1 - .02):
            P.cara([(u, -o, z + q), (u, y, z + q), (u, y, z + q + .05), (u, -o, z + q + .05)], mat)
    n = max(3, round((u1 - u0) / .24))
    for k in range(n + 1):
        u = u0 + (u1 - u0) * k / n
        P.cara([(u - .015, y, z), (u + .015, y, z), (u + .015, y, z + 1.), (u - .015, y, z + 1.)], mat)


def traseras(P, r, w, d, pisos, marco, lados=True, cruz=(2, 2)):
    """pisos: lista de (z de abajo de la ventana, alto, ancho)"""
    B, S = nueva(), nueva()
    for zi, h, g in pisos:
        n = max(1, round(w / 3.4))
        for k in range(n):
            plana(B, -w / 2 + w * (k + .5) / n, g, zi, zi + h, 0, marco, r, None, cruz)
        n = max(1, round(d / 4.5))
        for k in range(n):
            plana(S, -d / 2 + d * (k + .5) / n, g, zi, zi + h, 0, marco, r, None, cruz)
    mete(P, B, 180, 0, -d)
    if lados:
        mete(P, S, 90, w / 2, -d / 2), mete(P, S, -90, -w / 2, -d / 2)


def dintel(P, uc, w, zs, o, mat, arco='recto', g=.3):
    """Hilada de tabiques parados sobre el vano"""
    if arco == 'recto':
        P.caja(uc - w / 2 - .18, uc + w / 2 + .18, o, o + .04, zs, zs + g, mat)
        return
    h, n = w / 2, 6
    alza = (lambda t: h * .35 * (1 - t * t)) if arco == 'bajo' else (lambda t: h * math.sqrt(max(0, 1 - t * t)))
    if arco == 'medio':
        return P.rosca(uc, w, zs, o, g, .05, mat, 'medio', 10)
    for k in range(n):
        a, b = -1 + 2 * k / n, -1 + 2 * (k + 1) / n
        p, q = (uc + h * a * 1.04, zs + alza(a)), (uc + h * b * 1.04, zs + alza(b))
        P.cara([(p[0], -(o + .04), p[1]), (q[0], -(o + .04), q[1]), (q[0], -(o + .04), q[1] + g), (p[0], -(o + .04), p[1] + g)], mat)


def cornisa(P, u0, u1, z, o, mat, diente=.42, alto=.34):
    P.caja(u0, u1, o, o + .18, z, z + alto * .5, mat)
    P.caja(u0, u1, o, o + .28, z + alto * .5, z + alto, mat)
    if diente and kit.NIVEL == 0:
        n = int((u1 - u0) / diente)
        for k in range(n):
            u = u0 + (u1 - u0) * (k + .5) / n
            P.caja(u - .08, u + .08, o, o + .15, z - .2, z, mat, sin='at')


def engrane(P, u, z, o, R, mat, centro='f_crema', dientes=10):
    """Insignia de taller: un engrane"""
    pts = []
    for k in range(dientes):
        for f, q in ((-.3, .8), (-.2, 1.), (.2, 1.), (.3, .8)):
            a = TAU * (k + f) / dientes
            pts.append((u + R * q * math.cos(a), -o, z + R * q * math.sin(a)))
    P.cara(pts, mat)
    P.cara([(u + R * .42 * math.cos(TAU * k / 14), -(o + .02), z + R * .42 * math.sin(TAU * k / 14)) for k in range(14)], centro)


def cortina(P, u0, u1, z0, z1, o, mat):
    """Cortina de fierro, con las rayas acostadas"""
    P.cara([(u0, -o, z0), (u1, -o, z0), (u1, -o, z1), (u0, -o, z1)], mat, uv=[(z0, 0), (z0, u1 - u0), (z1, u1 - u0), (z1, 0)])


def acostado(P, u0, u1, z0, z1, o, mat):
    cortina(P, u0, u1, z0, z1, o, mat)


def tinaco(P, r, u, o, z, mat='f_acero', R=.55):
    """Tinaco sobre su base de tabique"""
    P.caja(u - R - .1, u + R + .1, o - R - .1, o + R + .1, z, z + .5, 'f_l1')
    P.torno(u, o, [(R, z + .5), (R, z + 1.5), (R * .55, z + 1.75), (R * .5, z + 1.9), (0, z + 1.92)], mat, 10, liso=True)


def tanque_madera(P, u, o, z, R=1.35, h=2.7):
    for s in (-1, 1):
        for t in (-1, 1):
            P.caja(u + s * R * .65 - .07, u + s * R * .65 + .07, o + t * R * .65 - .07, o + t * R * .65 + .07, z, z + 1.6, 'f_acero')
    P.caja(u - R, u + R, o - R, o + R, z + 1.6, z + 1.75, 'f_acero')
    P.torno(u, o, [(R, z + 1.75), (R * .94, z + 1.75 + h)], 'f_viejo', 14, liso=True)
    for k in range(4):
        aro(P, u, o, z + 1.95 + k * h * .27, R * (1 - .015 * k), .03, .06, 'f_acero', 14)
    P.torno(u, o, [(R + .15, z + 1.7 + h), (0, z + 2.7 + h)], 'f_oxido', 14)


def jardin_azotea(P, r, u0, u1, o0, o1, z, pergola=True):
    """Plantas, bancas y sombra en la azotea"""
    for k in range(int((u1 - u0) / 1.5)):
        u = u0 + .8 + 1.5 * k
        if u > u1 - .5:
            break
        P.caja(u - .55, u + .55, o1 - .75, o1 - .2, z, z + .55, r.choice(['f_dur', 'barro', 'f_conc']))
        R = r.uniform(.35, .7)
        ec.bola(P, r, u, o1 - .45, z + .55 + R * .6, R, r.choice(['verde', 'verde', 'verde_o', r.choice(FLORES)]), 5)
    if pergola:
        a, b = (u0 + .6, u0 + 4.6) if r.random() < .5 else (u1 - 4.6, u1 - .6)
        for u in (a, b):
            for o in (o1 - 1.4, o1 - 4.4):
                P.caja(u - .07, u + .07, o - .07, o + .07, z, z + 2.5, 'f_dur')
        for k in range(7):
            o = o1 - 1.2 - 3.4 * k / 6
            P.caja(a - .3, b + .3, o - .05, o + .05, z + 2.5, z + 2.62, 'f_dur')
        for _ in range(7):
            ec.bola(P, r, r.uniform(a, b), o1 - r.uniform(1.4, 4.4), z + 2.75, r.uniform(.4, .7), r.choice(['verde', 'verde_o', 'flor_m']), 5)
    for _ in range(3):
        u, o = r.uniform(u0 + 1, u1 - 1), r.uniform(o0 + 1, o1 - 5) if o1 - 5 > o0 + 1 else o0 + 1
        P.torno(u, o, [(.3, z), (.42, z + .55), (.36, z + .55)], 'barro', 8)
        ec.bola(P, r, u, o, z + 1.25, .75, 'verde', 6)


def ropa(P, r, a, b, z, n=6):
    """Ropa tendida entre dos puntos (u, o)"""
    A, B = kit.Vector((a[0], -a[1], z)), kit.Vector((b[0], -b[1], z))
    for p in (A, B):
        P.caja(p.x - .04, p.x + .04, -p.y - .04, -p.y + .04, z - 1.9, z + .05, 'f_acero')
    for k in range(n):
        t, w = (k + .5) / n, r.uniform(.3, .55)
        c = A.lerp(B, t)
        d = (B - A).normalized() * w / 2
        h = r.uniform(.6, 1.1)
        P.cara([tuple(c - d), tuple(c + d), tuple(c + d - kit.Vector((0, 0, h))), tuple(c - d - kit.Vector((0, 0, h)))], r.choice(['T1', 'T2', 'T2', 'T3', 'T4', 'T5', 'T6']))


def pretil(P, w, d, z, h, muro, tapa, o=0.):
    """Pretil en tres lados, con su remate"""
    P.caja(-w / 2, w / 2, o - .28, o, z, z + h, muro)
    P.caja(-w / 2 - .04, w / 2 + .04, o - .34, o + .07, z + h, z + h + .12, tapa)
    for s in (-1, 1):
        a, b = sorted((s * w / 2, s * (w / 2 - .25)))
        P.caja(a, b, -d, o - .28, z, z + h * .8, muro)
    P.caja(-w / 2, w / 2, -d, -d + .25, z, z + h * .8, muro)


def farolito(P, u, z, o):
    P.caja(u - .03, u + .03, o, o + .5, z + .3, z + .35, 'f_acero')
    P.torno(u, o + .45, [(.22, z + .1), (.05, z + .32)], 'f_acero', 8)
    P.torno(u, o + .45, [(.0, z), (.1, z + .04), (.1, z + .12)], 'f_foco', 6)


# ---------------------------------------------------------------- 1. casita obrera
def casita(sem, w, pisos=1, l=0, guarda=None, techo='lado', cubre='f_oxido', marco='f_crema', hoja=0, arco='bajo'):
    r = random.Random(sem)
    P = nueva()
    d, muro = r.uniform(8., 10.), f'f_l{l}'
    otro = f'f_l{(l + 5) % 10}'
    n = 2 if w < 6.2 else 3
    a, z = w / n, 0.
    pu = r.choice([0, n - 1])
    alto = r.uniform(3.2, 3.5)
    for p in range(pisos):
        h = alto if p == 0 else 3.
        P.caja(-w / 2, w / 2, -d, 0, z, z + h, muro, sin='ft')
        for i in range(n):
            u0 = -w / 2 + a * i
            c = u0 + a / 2
            if p == 0 and i == pu:
                ec.puerta(P, u0, u0 + a, h, 0, c, 1.05, 2.25, muro, f'f_p{hoja}', arco)
                P.caja(c - .8, c + .8, .0, .42, 0, .16, 'f_conc')
                dintel(P, c, 1.05, 2.25, 0, otro, arco)
                if guarda:
                    P.caja(u0, c - .53, 0, .035, 0, .95, guarda, sin='a'), P.caja(c + .53, u0 + a, 0, .035, 0, .95, guarda, sin='a')
                if r.random() < .6:
                    farolito(P, c + .85 * (1 if pu == 0 else -1), 2.3, 0)
            else:
                g = min(1.15, a - .6)
                ventana(P, r, u0, u0 + a, z, z + h, 0, c, g, z + 1., z + 2.25, muro, marco, (2, 3), arco, .22, .2, 'f_conc')
                dintel(P, c, g, z + 2.25, 0, otro, arco)
                if p == 0 and guarda:
                    P.caja(u0, u0 + a, 0, .035, 0, .86, guarda, sin='a')
                if r.random() < .42:
                    ec.jardinera(P, r, c, g, z + 1.05, .02, r.choice(FLORES))
                elif r.random() < .3:
                    for s in (-1, 1):
                        P.caja(c + s * (g * .75 + .02) - g / 4, c + s * (g * .75 + .02) + g / 4, .0, .05, z + .98, z + 2.28, f'f_p{hoja}')
        z += h
        if p < pisos - 1:
            P.caja(-w / 2, w / 2, 0, .07, z - .1, z + .12, otro)
    cornisa(P, -w / 2, w / 2, z - .3, 0, otro, .5 if techo != 'frente' else 0)
    if techo == 'lado':
        al = r.uniform(1.7, 2.6)
        ec.dos_aguas_lado(P, w - .3, d, z, al, 0, .35, cubre, muro, 'f_dur')
        ec.chimenea(P, r.choice([-1, 1]) * w * .3, d / 2 + .5, z + al * .5, z + al + .9, muro)
    elif techo == 'frente':
        al = w * r.uniform(.36, .5)
        ec.dos_aguas_frente(P, w, d, z, al, 0, .3, cubre, muro, 'f_dur')
        P.caja(-.35, .35, 0, .04, z + al * .3, z + al * .3 + .7, 'sombra')
        ec.chimenea(P, r.choice([-1, 1]) * w * .25, d * .6, z + .8, z + al + .7, muro)
    elif techo == 'agua':
        # Un agua de lámina que baja hacia atrás, escondida por el pretil
        P.cara([(-w / 2, .1, z + .9), (w / 2, .1, z + .9), (w / 2, d + .3, z - .1), (-w / 2, d + .3, z - .1)], cubre, uv=[(0, 0), (w, 0), (w, d), (0, d)])
        for s in (-1, 1):
            P.cara([(s * w / 2, 0, z), (s * w / 2, d, z), (s * w / 2, 0, z + .9)], muro)
        P.caja(-w / 2, w / 2, -.28, 0, z, z + 1.2, muro), P.caja(-w / 2 - .04, w / 2 + .04, -.33, .06, z + 1.2, z + 1.32, 'f_conc')
        ec.chimenea(P, w * .25, d * .5, z, z + 1.7, muro)
    else:
        P.caja(-w / 2, w / 2, -d, 0, z - .1, z, 'f_brea', sin='f')
        pretil(P, w, d, z, r.uniform(.5, .9), muro, 'f_conc')
        tinaco(P, r, r.choice([-1, 1]) * w * .28, -d * .7, z, r.choice(['f_acero', 'f_gris', 'f_azul']))
        ropa(P, r, (-w * .36, -d * .35), (w * .36, -d * .45), z + 1.9, 5)
        for _ in range(3):
            u = r.uniform(-w * .4, w * .4)
            P.torno(u, -.65, [(.2, z), (.28, z + .4)], 'barro', 7), ec.bola(P, r, u, -.65, z + .8, .42, r.choice(['verde', 'flor_r', 'flor_m']), 6)
    traseras(P, r, w, d, [(1., 1.2, 1.)] + ([(alto + 1., 1.2, 1.)] if pisos > 1 else []), marco)
    if r.random() < .5:
        P.caja(-w * .2 * (1 if pu else -1) - .75, -w * .2 * (1 if pu else -1) + .75, .12, .5, .4, .47, 'f_dur')
        for s in (-.6, .6):
            u = -w * .2 * (1 if pu else -1) + s
            P.caja(u - .05, u + .05, .14, .48, 0, .4, 'f_dur')
    if r.random() < .35:
        hiedra(P, r, w, z * .8, .06)
    enchueca(P, r, .3)
    P.medida = w, d
    return P


# ---------------------------------------------------------------- 2. nave de diente de sierra
def sierra(sem, w, d, dientes, h=6.5, l=0, marco='f_verde', cubre='f_zinc', arco='medio', puerta=None, hoja=0, invierte=False, banda='f_conc'):
    r = random.Random(sem)
    P = nueva()
    muro, otro = f'f_l{l}', f'f_l{(l + 5) % 10}'
    a, sube = w / dientes, 2.7
    puerta = dientes // 2 if puerta is None else puerta
    for i in range(dientes):
        u0 = -w / 2 + a * i
        c = u0 + a / 2
        g = min(a - 1.5, 3.4)
        if i == puerta:
            zs = 3.6 if arco != 'medio' else 4.2 - g / 2 + .8
            P.vano(u0, u0 + a, 0, h, 0, c, g, 0, zs, muro, 'sombra' if hoja is None else f'f_p{hoja}', .45, arco, dentro=otro)
            dintel(P, c, g, zs, 0, otro, arco, .4)
            for s in (-1, 1):
                P.torno(c + s * (g / 2 + .15), .15, [(.18, 0), (.15, .5), (.05, .6)], 'f_acero', 6)
            if hoja is not None:
                P.caja(c - .04, c + .04, -.42, -.36, 0, zs, 'f_acero')
        else:
            zs = 4.3 - (g / 2 if arco == 'medio' else 0) + .5
            ventana(P, r, u0, u0 + a, 0, h, 0, c, g, 1.3, zs, muro, marco, (max(3, round(g / .7)), 4), arco, .3, .16, 'f_conc')
            dintel(P, c, g, zs, 0, otro, arco, .34)
        # Pilastra y zoclo
        P.caja(u0 - (.28 if i else 0), u0 + .28, 0, .16, 0, h - .1, muro)
        if i != puerta:
            P.caja(u0 + .28, u0 + a - .28, 0, .09, 0, .7, 'f_piedra', sin='a')
        # El diente: vidriera parada de un lado y faldón del otro
        v, b = (u0 + a, u0) if not invierte else (u0, u0 + a)
        pts = [(u0, h), (u0 + a, h), (v, h + sube)]
        for oo, m in ((0, muro), (-d, muro)):
            P.cara([(x, -oo, z) for x, z in pts], m)
        L = math.hypot(a, sube)
        k = .25 / a
        P.cara([(b, -.12, h + .06), (v, -.12, h + sube + .06), (v, d + .12, h + sube + .06), (b, d + .12, h + .06)], cubre, uv=[(0, 0), (0, L), (d, L), (d, 0)])
        ec.viga(P, (b, h + .06), (v, h + sube + .06), .0, .22, .1, banda)
        s = 1 if v > b else -1
        q = v - s * .02
        P.cara([(q, 0, h), (q, d, h), (q, d, h + sube), (q, 0, h + sube)], 'vidrio2')
        m = round(d / 2.2)
        for j in range(m + 1):
            y = d * j / m
            P.caja(q - .04, q + .06 if s > 0 else q + .04, -y - .05, -y + .05, h, h + sube, marco)
        P.caja(q - .05, q + .07, -d, 0, h + sube * .5, h + sube * .5 + .08, marco)
        P.caja(q - .1, q + .1, -d, 0, h + .0, h + .3, muro)
    P.caja(w / 2 - .28, w / 2, 0, .16, 0, h - .1, muro)
    P.caja(-w / 2, w / 2, 0, .2, h - .35, h + .02, banda)
    P.caja(-w / 2, w / 2, -d, 0, 0, h, muro, sin='ft')
    S, B = nueva(), nueva()
    n = round(d / 5)
    for j in range(n):
        u = -d / 2 + d * (j + .5) / n
        plana(S, u, 2.4, 1.7, 4.8, 0, marco, r, None, (4, 4))
        S.caja(u - d / n / 2, u - d / n / 2 + .4, 0, .12, 0, h, muro, sin='a')
    n = round(w / 5)
    for j in range(n):
        plana(B, -w / 2 + w * (j + .5) / n, 2.4, 1.7, 4.8, 0, marco, r, None, (4, 4))
    mete(P, S, 90, w / 2, -d / 2), mete(P, S, -90, -w / 2, -d / 2), mete(P, B, 180, 0, -d)
    # Un respiradero y una bajante
    u = -w / 2 + a * (.45 if dientes < 3 else 1.45)
    for f in (.3, .7):
        zb = h + sube * .5
        P.torno(u, -d * f, [(.35, zb - .3), (.35, zb + 1.), (.62, zb + 1.05), (.62, zb + 1.5), (0, zb + 1.8)], 'f_oxido', 10, liso=True)
    P.tubo([(w / 2 - .5, -.2, h - .4), (w / 2 - .5, -.2, 0)], [.09, .09], 'f_oxl', 6)
    for i in range(dientes):
        if i != puerta and r.random() < .5:
            farolito(P, -w / 2 + a * i + .1, 4.4, .15)
    if r.random() < .5:
        hiedra(P, r, w, h * .8, .1)
    P.medida = w, d
    return P


# ---------------------------------------------------------------- 3. bodega con hastial
def bodega(sem, w, d, h=6., l=0, remate='escalon', marco='f_acero', cubre='f_zinc', hoja=1, linterna=True, franja=None):
    r = random.Random(sem)
    P = nueva()
    muro, otro = f'f_l{l}', f'f_l{(l + 5) % 10}'
    n = 3 if w < 15 else 5
    a = w / n
    al = w * .28
    for i in range(n):
        u0 = -w / 2 + a * i
        c = u0 + a / 2
        g = min(a - 1.2, 3.2)
        if i == n // 2:
            P.vano(u0, u0 + a, 0, h, 0, c, g, 0, 3.4, muro, f'f_p{hoja}', .4, 'bajo', dentro=otro)
            dintel(P, c, g, 3.4, 0, otro, 'bajo', .4)
            P.caja(c - .04, c + .04, -.37, -.3, 0, 3.5, 'f_acero')
            for z in (.9, 2.4):
                P.caja(c - g / 2, c + g / 2, -.38, -.33, z, z + .16, 'f_acero')
        else:
            ventana(P, r, u0, u0 + a, 0, h, 0, c, min(g, 2.2), 1.4, 3.9, muro, marco, (3, 4), 'bajo', .3, .18, 'f_conc')
            dintel(P, c, min(g, 2.2), 3.9, 0, otro, 'bajo')
            P.caja(u0, u0 + a, 0, .08, 0, .75, 'f_piedra', sin='a')
        if i:
            P.caja(u0 - .25, u0 + .25, 0, .18, 0, h, muro)
    P.caja(-w / 2, w / 2, -d, 0, 0, h, muro, sin='ft')
    m, t = w / 2, h + al
    if remate == 'escalon':
        k, der = 4, []
        for i in range(k):
            x = m - (m - 1.2) * i / (k - 1)
            der += [(x, h + (al + .9) * i / k), (x, h + (al + .9) * (i + 1) / k)]
            if i < k:
                x1 = m - (m - 1.2) * (i + 1) / (k - 1) if i < k - 1 else 0
                for s in (-1, 1):
                    P.caja(min(s * x, s * x1) - .06, max(s * x, s * x1) + .06, -.42, .1, der[-1][1], der[-1][1] + .16, 'f_conc')
    elif remate == 'curva':
        der = [(m, h), (m, h + .9)] + [(m * math.cos(q) * .82, h + .9 + (al + .1) * math.sin(q)) for q in [math.pi / 2 * k / 7 for k in range(7)]]
        for p, q in zip(der[1:], der[2:] + [(0, der[-1][1] + .06)]):
            for s in (-1, 1):
                ec.viga(P, (s * p[0], p[1]), (s * q[0], q[1]), .0, .24, .1, 'f_conc')
    else:
        der = [(m, h), (m, h + .8), (m * .78, h + .8), (1.6, t + .5), (1.6, t + 1.3)]
        P.caja(-1.75, 1.75, -.42, .12, t + 1.3, t + 1.48, 'f_conc')
        for s in (-1, 1):
            ec.viga(P, (s * m * .78, h + .85), (s * 1.6, t + .55), .0, .24, .1, 'f_conc')
            P.caja(min(s * m, s * m * .78) - .05, max(s * m, s * m * .78) + .05, -.4, .1, h + .8, h + .95, 'f_conc')
    ec.silueta(P, [(-x, z) for x, z in der] + der[::-1], -.38, 0, muro)
    P.caja(-m, m, 0, .12, h - .3, h + .05, franja or 'f_conc')
    ec.dos_aguas_frente(P, w, d, h, al, -.38, .0, cubre, None, 'f_dur', False)
    P.cara([(-m, d, h), (m, d, h), (0, d, t)], muro)
    P.cara([(1. * math.cos(q), -.04, h + al * .5 + 1. * math.sin(q)) for q in [TAU * i / 20 for i in range(20)]], otro)
    P.cara([(.75 * math.cos(q), -.07, h + al * .5 + .75 * math.sin(q)) for q in [TAU * i / 20 for i in range(20)]], 'vidrio2')
    if linterna:
        P.caja(-1.1, 1.1, -d + 2, -3, t - .7, t + .7, marco, sin='t')
        for s in (-1, 1):
            for j in range(round((d - 5) / 2)):
                y = 3.2 + 2 * j
                P.cara([(s * 1.12, y, t - .1), (s * 1.12, y + 1.75, t - .1), (s * 1.12, y + 1.75, t + .6), (s * 1.12, y, t + .6)], 'vidrio')
            P.cara([(0, 2.8, t + 1.25), (s * 1.5, 2.8, t + .6), (s * 1.5, d - 1.8, t + .6), (0, d - 1.8, t + 1.25)], cubre, uv=[(0, 0), (0, 1.6), (d, 1.6), (d, 0)])
        for y in (3, d - 2):
            P.cara([(-1.1, y, t + .6), (1.1, y, t + .6), (0, y, t + 1.2)], marco)
    if r.random() < .45:
        traseras(P, r, w, d, [(1.8, 2.4, 2.)], marco, False, (3, 4))
        anuncio(P, r, w, d, 1.2, h - .5)
    else:
        traseras(P, r, w, d, [(1.8, 2.4, 2.)], marco, True, (3, 4))
    if r.random() < .6:
        # Marquesina de carga
        z = 4.45
        P.cara([(-a / 2 - .5, 0, z + .3), (a / 2 + .5, 0, z + .3), (a / 2 + .5, -1.5, z), (-a / 2 - .5, -1.5, z)], cubre, uv=[(0, 0), (a, 0), (a, 1.5), (0, 1.5)])
        for s in (-1, 1):
            barra(P, (s * a / 2, 1.45, z), (s * a / 2, 0, z + 1.), .06, 'f_acero')
    if r.random() < .4:
        hiedra(P, r, w, h, .1)
    enchueca(P, r, .12)
    P.medida = w, d
    return P


# ---------------------------------------------------------------- 4. bodega vuelta departamentos
def loft(sem, w, d, pisos, l=0, marco='f_acero', arco='recto', bajo='cafe', techo='jardin', escalera=False, banda='f_conc', toldo=('T3', 'T2')):
    r = random.Random(sem)
    P = nueva()
    muro, otro = f'f_l{l}', f'f_l{(l + 5) % 10}'
    n = max(2, round(w / 3.9))
    a, z = w / n, 0.
    pu = r.randrange(n)
    for p in range(pisos + 1):
        h = 4.4 if p == 0 else 3.5
        P.caja(-w / 2, w / 2, -d, 0, z, z + h, muro, sin='ft')
        for i in range(n):
            u0 = -w / 2 + a * i
            c, g = u0 + a / 2, a - 1.05
            if p == 0 and i == pu:
                P.vano(u0, u0 + a, 0, h, 0, c, 1.7, 0, 2.5, muro, f'f_p{r.randrange(7)}', .5, 'recto', n=2)
                P.caja(c - .85, c + .85, -.42, -.36, 2.05, 2.5, 'vidrio_luz')
                P.caja(c - .03, c + .03, -.46, -.38, 0, 2.05, 'f_acero')
                P.caja(c - 1.25, c + 1.25, 0, 1.1, 2.9, 3.05, 'f_acero')
                farolito(P, c - 1.15, 2.2, 0)
            elif p == 0:
                ventana(P, r, u0, u0 + a, 0, h, 0, c, g, .55, 3.35, muro, marco, (max(3, round(g / .85)), 2), 'recto', .35, .5 if bajo == 'cafe' else .2, 'f_conc')
                P.caja(u0 + .5, u0 + a - .5, 0, .05, 3.5, 3.95, r.choice(['f_verde', 'f_acero', 'f_rojo']) if bajo == 'cafe' else otro)
                if bajo == 'cafe' and r.random() < .7:
                    ec.toldo(P, u0 + .4, u0 + a - .4, 3.5, 0, 1.3, *toldo)
            else:
                ventana(P, r, u0, u0 + a, z, z + h, 0, c, g, z + .75, z + (2.95 if arco == 'recto' else 2.6), muro, marco, (max(3, round(g / .8)), 4), arco, .28, .2, 'f_conc')
                if arco == 'recto':
                    P.caja(c - g / 2 - .15, c + g / 2 + .15, 0, .05, z + 2.95, z + 3.2, banda)
                else:
                    dintel(P, c, g, z + 2.6, 0, otro, arco)
                q = r.random()
                if q < .2 and not escalera:
                    balcon(P, c - g / 2, c + g / 2, z + .7, 0, .9, 'f_acero', 'f_acero')
                    for _ in range(3):
                        ec.bola(P, r, c + r.uniform(-g / 2, g / 2) * .8, .55, z + 1.05, .3, r.choice(['verde', 'flor_m', 'verde_o']), 5)
                elif q < .38:
                    for k in range(3):
                        ec.bola(P, r, c - g * .3 + g * .3 * k, .1, z + .7 - r.uniform(0, .5), .3, 'verde', 5)
        z += h
        if p == 0:
            P.caja(-w / 2 - .02, w / 2 + .02, 0, .2, z - .25, z + .05, banda)
    for i in range(n + 1):
        u = max(-w / 2 + .2, min(w / 2 - .2, -w / 2 + a * i))
        P.caja(u - .2, u + .2, 0, .14, 4.45, z, muro)
    cornisa(P, -w / 2, w / 2, z - .4, .14, banda if r.random() < .5 else otro, .55, .5)
    P.caja(-w / 2, w / 2, -d, 0, z - .1, z, 'f_conc', sin='f')
    pretil(P, w, d, z, 1.05, muro, banda, .14)
    # Caseta de la escalera
    s = r.choice([-1, 1])
    P.caja(s * w * .26 - 1.6, s * w * .26 + 1.6, -d + .8, -d + 4.4, z, z + 2.7, r.choice([muro, 'f_m1', 'f_m2']))
    P.caja(s * w * .26 - .5, s * w * .26 + .5, -d + 4.4, -d + 4.45, z, z + 2.1, 'f_rojo')
    if techo == 'jardin':
        jardin_azotea(P, r, -w / 2 + .3, w / 2 - .3, -d + 1, -.2, z)
    elif techo == 'vidrio':
        # Cuarto de vidrio en la azotea
        u0, u1 = -w * .36, w * .36
        P.caja(u0, u1, -d * .72, -2.6, z, z + 2.9, 'vidrio', 'f_acero')
        for k in range(8):
            u = u0 + (u1 - u0) * k / 7
            P.caja(u - .05, u + .05, -2.6, -2.52, z, z + 2.9, marco)
        P.caja(u0 - .5, u1 + .5, -d * .75, -1.6, z + 2.9, z + 3.12, 'f_acero')
        jardin_azotea(P, r, -w / 2 + .3, w / 2 - .3, -2.4, -.2, z, False)
    else:
        jardin_azotea(P, r, -w / 2 + .3, 0, -d + 5, -.2, z, False)
    if techo != 'vidrio':
        tanque_madera(P, -s * w * .27, -d * .62, z)
    traseras(P, r, w, d, [(4.4 + 3.5 * k + .8, 2.1, 2.2) for k in range(pisos - 1)], marco, True, (3, 3))
    if r.random() < .75:
        anuncio(P, r, w, d, z - 3.4, z - .1)
    if escalera:
        i = (pu + 1) % n
        u0, u1 = -w / 2 + a * i + .1, -w / 2 + a * (i + 1) - .1
        for p in range(1, pisos + 1):
            q = 4.4 + 3.5 * (p - 1) + .45
            P.caja(u0, u1, .14, 1.25, q, q + .07, 'f_acero')
            for zz in (.5, 1.):
                P.cara([(u0, -1.23, q + zz), (u1, -1.23, q + zz), (u1, -1.23, q + zz + .05), (u0, -1.23, q + zz + .05)], 'f_acero')
            for k in range(6):
                u = u0 + (u1 - u0) * k / 5
                P.cara([(u - .02, -1.22, q), (u + .02, -1.22, q), (u + .02, -1.22, q + 1.), (u - .02, -1.22, q + 1.)], 'f_acero')
            if p < pisos:
                e, f = (u0 + .3, u1 - .3) if p % 2 else (u1 - .3, u0 + .3)
                for o in (.45, 1.05):
                    barra(P, (e, o, q + .07), (f, o, q + 3.5), .08, 'f_acero')
                for k in range(11):
                    t = (k + .5) / 11
                    u = e + (f - e) * t
                    zz = q + .1 + 3.43 * t
                    P.cara([(u - .14, -.45, zz), (u + .14, -.45, zz), (u + .14, -1.05, zz), (u - .14, -1.05, zz)], 'f_acero')
    if r.random() < .45:
        hiedra(P, r, w, z * .7, .16)
    P.medida = w, d
    return P


# ---------------------------------------------------------------- 5. taller
def taller(sem, w, d, h=4.6, piso='f_c0', cubre='f_m1', cierra=0, frente='recto', l=3):
    r = random.Random(sem)
    P = nueva()
    muro = piso
    n = max(2, round(w / 4.2))
    a = w / n
    chico = r.choice([0, n - 1])
    for i in range(n):
        u0 = -w / 2 + a * i
        c = u0 + a / 2
        if i == chico and n > 2:
            ec.puerta(P, u0, u0 + a * .5, h, 0, u0 + a * .25, 1., 2.2, muro, f'f_p{(cierra + 2) % 7}')
            ventana(P, r, u0 + a * .5, u0 + a, 0, h, 0, u0 + a * .74, a * .34, 1.2, 2.3, muro, 'f_acero', (2, 3), 'recto', .2, .4, 'f_conc')
            continue
        g, zs = a - .9, 3.2
        P.vano(u0, u0 + a, 0, h, 0, c, g, 0, zs, muro, 'sombra', 2.4, 'recto', n=2)
        P.caja(c - g / 2, c + g / 2, -2.4, .02, -.3, .03, 'f_conc')
        q = r.choice([0., 0., .55, .8])
        cortina(P, c - g / 2, c + g / 2, zs * q, zs, -.22, f'f_mh{(cierra + i) % 8}')
        P.caja(c - g / 2, c + g / 2, -.28, -.16, zs * q - .12 if q else 0, zs * q + .04 if q else .12, 'f_acero')
        if q:
            # Lo que se alcanza a ver adentro: banco, llantas, tambos
            P.caja(c - g * .42, c + g * .1, -2.2, -1.5, 0, .9, 'f_dur')
            P.torno(c + g * .3, -1.4, [(.3, 0), (.3, .9), (0, .9)], r.choice(['f_azul', 'f_rojo', 'f_oxl']), 10, liso=True)
            P.caja(c - .5, c + .5, -2.35, -2.3, 2.4, 2.55, 'f_foco')
    P.caja(-w / 2, w / 2, -d, 0, 0, h, f'f_l{l}', sin='ft')
    P.caja(-w / 2, w / 2, 0, .04, 0, .0 + .01, 'f_conc')
    al = 1.5
    if frente == 'recto':
        P.caja(-w / 2, w / 2, -.25, .0, h, h + 1.3, muro), P.caja(-w / 2 - .05, w / 2 + .05, -.3, .1, h + 1.3, h + 1.45, 'f_conc')
        P.caja(-w * .33, w * .33, 0, .06, h + .25, h + 1.1, r.choice(['f_blanco', 'f_ama', 'f_azul', 'f_verde']))
        engrane(P, r.choice([-1, 1]) * w * .27, h + .67, .08, .36, 'f_rojo')
    elif frente == 'arco':
        m = w / 2
        pts = [(m * math.cos(q), h + 1.7 * math.sin(q)) for q in [math.pi * k / 12 for k in range(13)]]
        ec.silueta(P, pts, -.25, 0, muro, 'f_conc')
        engrane(P, 0, h + .75, .05, .6, 'f_rojo')
    else:
        ec.silueta(P, [(-w / 2, h), (w / 2, h), (w / 2, h + .5), (0, h + w * .2), (-w / 2, h + .5)], -.25, 0, muro, 'f_conc')
        engrane(P, 0, h + w * .09, .05, .5, 'f_azul')
    k = 5
    P.cara([(-w / 2, .2, h + al * .7), (w / 2, .2, h + al * .7), (w / 2, d + .3, h - .1), (-w / 2, d + .3, h - .1)], cubre, uv=[(0, 0), (w, 0), (w, d), (0, d)])
    for s in (-1, 1):
        P.cara([(s * w / 2, 0, h - .01), (s * w / 2, d, h - .01), (s * w / 2, .2, h + al * .7)], f'f_l{l}')
    for u in (-w * .2, w * .22):
        P.torno(u, -d * .55, [(.25, h), (.25, h + 1.7), (.45, h + 1.75), (0, h + 2.1)], 'f_oxido', 8, liso=True)
    traseras(P, r, w, d, [(1.6, 1.4, 1.6)], 'f_acero', True, (3, 3))
    for _ in range(r.randint(1, 3)):
        u = r.choice([-1, 1]) * (w / 2 - .4) + r.uniform(-.1, .1)
        P.torno(u, .3, [(.28, 0), (.28, .85), (0, .85)], r.choice(['f_azul', 'f_rojo', 'f_ama', 'f_oxl']), 10, liso=True)
        break
    enchueca(P, r, .15)
    P.medida = w, d
    return P


# ---------------------------------------------------------------- 6. fonda
def fonda(sem, w, muro, bajo, toldo, pisos=1, techo='plano', marco='f_verde'):
    r = random.Random(sem)
    P = nueva()
    d, h = r.uniform(8.5, 10.5), 3.9
    n = max(2, round(w / 3.1))
    a = w / n
    pu = r.randrange(n)
    P.caja(-w / 2, w / 2, -d, 0, 0, h, muro, sin='ft')
    for i in range(n):
        u0 = -w / 2 + a * i
        c, g = u0 + a / 2, a - .7
        if i == pu:
            P.vano(u0, u0 + a, 0, h, 0, c, 1.3, 0, 2.4, muro, f'f_p{r.randrange(7)}', .3, 'bajo')
            P.caja(c - .5, c + .5, -.27, -.22, 1.2, 2.1, 'vidrio_luz')
        else:
            # Ventana abierta con barra: se ve la cocina
            P.vano(u0, u0 + a, 0, h, 0, c, g, .95, 2.65, muro, 'vidrio_luz', 1.4, 'recto', dentro='f_c3', n=2)
            P.caja(c - g / 2 - .1, c + g / 2 + .1, -.3, .3, .9, 1., 'f_dur')
            for k in range(3):
                P.torno(c - g * .3 + g * .3 * k, -.05, [(.1, 1.), (.15, 1.2), (.12, 1.28)], r.choice(['barro', 'f_cobre', 'f_blanco', 'F4']), 8)
            P.caja(u0 + .1, u0 + a - .1, 0, .04, 0, .85, bajo, sin='a')
            for k in range(2):
                u = c - g * .25 + g * .5 * k
                P.torno(u, .62, [(.05, 0), (.04, .62), (.19, .64), (.19, .7), (0, .7)], 'f_rojo', 7)
    q = max(4, round(w / .5))
    P.caja(-w / 2, w / 2, 0, .06, 3.05, 3.7, bajo)
    ec.toldo(P, -w / 2 + .2, w / 2 - .2, 3.1, 0, 1.5, *toldo)
    z = h
    for p in range(pisos):
        P.caja(-w / 2, w / 2, -d, 0, z, z + 3.1, muro, sin='ft')
        for i in range(n):
            u0 = -w / 2 + a * i
            c = u0 + a / 2
            ventana(P, r, u0, u0 + a, z, z + 3.1, 0, c, 1.05, z + .3, z + 2.35, muro, marco, (2, 4), r.choice(['recto', 'bajo']), .22, .3)
            if r.random() < .6:
                balcon(P, c - .85, c + .85, z + .2, 0, .65, 'f_acero', 'f_conc')
                for k in range(3):
                    ec.bola(P, r, c - .5 + .5 * k, .5, z + .75, .24, r.choice(FLORES + ['verde']), 6)
        z += 3.1
        P.caja(-w / 2, w / 2, 0, .1, z - 3.2, z - 3.05, 'f_blanco')
    if techo == 'plano':
        P.caja(-w / 2, w / 2, -d, 0, z - .1, z, 'f_brea', sin='f')
        pretil(P, w, d, z, .9, muro, 'f_blanco')
        tinaco(P, r, w * .3, -d * .75, z, 'f_gris')
        jardin_azotea(P, r, -w / 2 + .3, w / 2 - .3, -d + 1, -.2, z, w > 7)
    else:
        ec.dos_aguas_lado(P, w - .3, d, z, 2.2, 0, .5, techo, muro, 'f_dur')
        # Tiro de la cocina
        P.torno(w * .28, -d * .7, [(.3, z), (.3, z + 3.4), (.5, z + 3.45), (0, z + 3.9)], 'f_oxido', 8, liso=True)
    traseras(P, r, w, d, [(1.1, 1.2, 1.1)] + [(h + 3.1 * k + .9, 1.4, 1.) for k in range(pisos)], marco)
    # Olla o cazuela pintada como seña
    u = (w / 2 - .35) * (1 if pu == 0 else -1)
    P.caja(u - .03, u + .03, 0, 1., 3.95, 4., 'f_acero')
    P.torno(u, .75, [(.05, 3.25), (.3, 3.4), (.34, 3.6), (.26, 3.75), (.3, 3.8)], 'f_cobre', 12, liso=True)
    enchueca(P, r, .35)
    P.medida = w, d
    return P


# ---------------------------------------------------------------- 7. casa de lámina
def lamina(sem, w, m, l=1, pisos=2, marco='f_blanco', techo='agua', cubre='f_oxido', hoja=0, volado=.6):
    r = random.Random(sem)
    P = nueva()
    d, h = r.uniform(7.5, 9.5), 3.1
    muro, piel = f'f_l{l}', f'f_m{m}'
    n = 2 if w < 6.5 else 3
    a = w / n
    pu = r.randrange(n)
    P.caja(-w / 2, w / 2, -d, 0, 0, h, muro, sin='ft')
    for i in range(n):
        u0 = -w / 2 + a * i
        c = u0 + a / 2
        if i == pu:
            ec.puerta(P, u0, u0 + a, h, 0, c, 1.05, 2.2, muro, f'f_p{hoja}')
        else:
            ventana(P, r, u0, u0 + a, 0, h, 0, c, 1.25, 1., 2.2, muro, marco, (3, 2), 'recto', .2, .25, 'f_conc')
    z, o = h, 0.
    for p in range(1, pisos):
        o += volado
        if volado:
            for k in range(2 * n + 1):
                u = -w / 2 + .12 + (w - .24) * k / (2 * n)
                P.caja(u - .07, u + .07, o - volado - .1, o + .04, z - .16, z, 'f_dur')
        P.caja(-w / 2, w / 2, -d, o, z, z + 2.9, piel, sin='ft')
        P.cara([(-w / 2, -o, z), (w / 2, -o, z), (w / 2, d, z), (-w / 2, d, z)], 'f_dur')
        for i in range(n):
            u0 = -w / 2 + a * i
            c = u0 + a / 2
            P.cara([(u0, -o, z), (u0 + a, -o, z), (u0 + a, -o, z + 2.9), (u0, -o, z + 2.9)], piel)
            g = r.choice([1., 1.3, 1.6]) if a > 2.4 else 1.
            P.caja(c - g / 2 - .09, c + g / 2 + .09, o, o + .07, z + .85, z + 2.25, marco, sin='a')
            P.cara([(c - g / 2, -(o + .09), z + .95), (c + g / 2, -(o + .09), z + .95), (c + g / 2, -(o + .09), z + 2.15), (c - g / 2, -(o + .09), z + 2.15)], ec.vidrio(r, .25))
            for k in range(1, 3):
                u = c - g / 2 + g * k / 3
                P.caja(u - .025, u + .025, o + .09, o + .12, z + .95, z + 2.15, marco, sin='a')
            P.caja(c - g / 2, c + g / 2, o + .09, o + .12, z + 1.75, z + 1.8, marco, sin='a')
            # Visera
            P.cara([(c - g / 2 - .25, -o, z + 2.6), (c + g / 2 + .25, -o, z + 2.6), (c + g / 2 + .25, -(o + .55), z + 2.35), (c - g / 2 - .25, -(o + .55), z + 2.35)], cubre)
            if r.random() < .4:
                ec.jardinera(P, r, c, g, z + 1.05, o + .08, r.choice(FLORES))
        for s in (-1, 1):
            P.caja(s * (w / 2 - .06) - .06, s * (w / 2 - .06) + .06, o, o + .05, z, z + 2.9, marco)
        z += 2.9
    if techo == 'agua':
        P.cara([(-w / 2 - .25, -(o + .5), z + 1.3), (w / 2 + .25, -(o + .5), z + 1.3), (w / 2 + .25, d + .3, z - .05), (-w / 2 - .25, d + .3, z - .05)], cubre, uv=[(0, 0), (w, 0), (w, d), (0, d)])
        P.cara([(-w / 2, -o, z), (w / 2, -o, z), (w / 2, -o, z + 1.25), (-w / 2, -o, z + 1.25)], piel)
        for s in (-1, 1):
            P.cara([(s * w / 2, -o, z), (s * w / 2, d, z), (s * w / 2, -o, z + 1.25)], piel)
    elif techo == 'frente':
        ec.dos_aguas_frente(P, w, d, z, w * .34, o, .4, cubre, piel, 'f_dur')
        P.caja(-.4, .4, o, o + .05, z + w * .1, z + w * .1 + .8, 'sombra')
    else:
        ec.dos_aguas_lado(P, w - .3, d, z, 1.9, o, .4, cubre, piel, 'f_dur')
    P.tubo([(w * .3, d * .6, z), (w * .3, d * .6, z + 2.6)], [.13, .13], 'f_oxl', 7)
    P.torno(w * .3, -d * .6, [(.26, z + 2.55), (0, z + 2.85)], 'f_oxl', 7)
    traseras(P, r, w, d, [(1., 1.1, 1.)] + ([(h + 1., 1.1, 1.)] if pisos > 1 else []), marco)
    enchueca(P, r, .4)
    P.medida = w, d
    return P


# ---------------------------------------------------------------- 8. vecindad con corredores
def vecindad(sem, w, pisos=3, l=2, barandal='f_verde', cubre='f_teja', pinta=3):
    r = random.Random(sem)
    P = nueva()
    d, k0 = 11., 1.7
    muro, claro = f'f_l{l}', f'f_c{pinta}'
    n = max(3, round(w / 2.9))
    a = w / n
    z = 0.
    esc = r.choice([0, n - 1])
    for p in range(pisos):
        h = 3.3 if p == 0 else 3.
        P.caja(-w / 2, w / 2, -d, -k0, z, z + h, muro, sin='ft')
        for i in range(n):
            u0 = -w / 2 + a * i
            c = u0 + a / 2
            F = nueva()
            if (i + p) % 2 == 0:
                ec.puerta(F, u0, u0 + a, h, 0, c, 1., 2.15, claro if p else muro, f'f_p{r.randrange(7)}')
            else:
                ventana(F, r, u0, u0 + a, 0, h, 0, c, 1.15, .95, 2.2, claro if p else muro, barandal, (2, 3), 'recto', .2, .3, 'f_conc')
            mete(P, F, 0, 0, -k0, z)
            # Arcos del corredor
            P.caja(u0 - .14 if i else u0, u0 + .14, -.3, 0, z, z + h - .3, muro if p == 0 else 'f_dur')
            if p == 0:
                P.vano(u0, u0 + a, h - 1.3, h, 0, c, a - .3, h - 1.3, h - 1.28, muro, None, .3, 'bajo', n=6)
        P.caja(w / 2 - .14, w / 2, -.3, 0, z, z + h - .3, muro if p == 0 else 'f_dur')
        P.caja(-w / 2, w / 2, -k0, .06, z + h - .22, z + h, 'f_dur' if p else 'f_conc')
        if p:
            P.caja(-w / 2, w / 2, -.12, -.05, z + .92, z + 1., barandal)
            for q in range(int(w / .3)):
                u = -w / 2 + .15 + .3 * q
                P.caja(u - .015, u + .015, -.1, -.07, z, z + .95, barandal, sin='t')
            for i in range(n):
                if r.random() < .55:
                    c = -w / 2 + a * (i + .5)
                    P.torno(c, -.32, [(.13, z), (.2, z + .32)], 'barro', 7), ec.bola(P, r, c, -.28, z + .62, .3, r.choice(FLORES + ['verde']), 6)
                elif r.random() < .5:
                    c = -w / 2 + a * (i + .5)
                    for q in range(3):
                        x = c - .6 + .5 * q
                        P.cara([(x, -.02, z + 1.02), (x + .4, -.02, z + 1.02), (x + .4, -.02, z + .25), (x, -.02, z + .25)], r.choice(['T1', 'T2', 'T4', 'T5', 'T6']))
        for s in (-1, 1):
            P.cara([(s * w / 2, k0, z), (s * w / 2, .3, z), (s * w / 2, .3, z + h), (s * w / 2, k0, z + h)], muro)
        z += h
    ec.dos_aguas_lado(P, w - .3, d, z, 2.4, 0, .35, cubre, muro, 'f_dur')
    for s in (-1, 1):
        ec.chimenea(P, s * w * .32, d * .55, z + 1., z + 3.4, muro)
    traseras(P, r, w, d, [(1., 1.2, 1.)] + [(3.3 + 3 * k + .9, 1.2, 1.) for k in range(pisos - 1)], barandal)
    enchueca(P, r, .25)
    P.medida = w, d
    return P


# ---------------------------------------------------------------- 9. esquina con ochava
def esquina(sem, w, d, pisos, l=0, marco='f_verde', bajo='f_verde', remate='torre', lado=1, cubre='f_patina', toldo=None):
    """Edificio de dos fachadas (el frente y el costado `lado`) con la esquina cortada, donde va la entrada"""
    r = random.Random(sem)
    P = nueva()
    muro, otro, e = f'f_l{l}', f'f_l{(l + 5) % 10}', 2.6
    z = 0.
    F1, F2, F3 = nueva(), nueva(), nueva()
    L1, L2, L3 = w - e, d - e, e * math.sqrt(2)
    for p in range(pisos + 1):
        h = 4.2 if p == 0 else 3.4
        for F, L in ((F1, L1), (F2, L2)):
            n = max(2, round(L / 3.2))
            a = L / n
            for i in range(n):
                u0, c = -L / 2 + a * i, -L / 2 + a * (i + .5)
                if p == 0:
                    ventana(F, r, u0, u0 + a, 0, h, 0, c, a - .8, .7, 3., muro, marco, (3, 2), 'recto', .3, .5, 'f_conc')
                    F.caja(u0 + .1, u0 + a - .1, 0, .06, 0, .68, bajo, sin='a'), F.caja(u0 + .1, u0 + a - .1, 0, .09, 3.15, 3.75, bajo, sin='a')
                    if toldo and r.random() < .75:
                        ec.toldo(F, u0 + .2, u0 + a - .2, 3.2, 0, 1.2, *toldo)
                else:
                    ventana(F, r, u0, u0 + a, z, z + h, 0, c, 1.35, z + .7, z + 2.5, muro, marco, (2, 4), 'bajo', .25, .2, 'f_conc')
                    dintel(F, c, 1.35, z + 2.5, 0, otro, 'bajo')
            cornisa(F, -L / 2, L / 2, z + h - .35, 0, otro if p else 'f_conc', .5 if p == pisos else 0)
        if p == 0:
            F3.vano(-L3 / 2, L3 / 2, 0, h, 0, 0, 1.6, 0, 2.4, muro, 'f_p3', .5, 'medio')
            F3.rosca(0, 1.6, 2.4, 0, .25, .08, 'f_conc', 'medio', 10, zi=0)
        else:
            ventana(F3, r, -L3 / 2, L3 / 2, z, z + h, 0, 0, 1.4, z + .3, z + 2.4, muro, marco, (2, 4), 'medio', .25, .4)
            balcon(F3, -1.2, 1.2, z + .2, 0, .8, 'f_acero', 'f_conc')
        z += h
    s = lado
    mete(P, F1, 0, -s * e / 2, 0)
    mete(P, F2, 90 * s, s * w / 2, -e - L2 / 2)
    mete(P, F3, 45 * s, s * (w / 2 - e / 2), -e / 2)
    planta = [(-s * w / 2, 0), (s * (w / 2 - e), 0), (s * w / 2, -e), (s * w / 2, -d), (-s * w / 2, -d)]
    P.cara([(u, -o, z) for u, o in planta], 'f_brea')
    P.cara([(-s * w / 2, 0, 0), (-s * w / 2, d, 0), (-s * w / 2, d, z), (-s * w / 2, 0, z)], muro)
    P.cara([(-w / 2, d, 0), (w / 2, d, 0), (w / 2, d, z), (-w / 2, d, z)], muro)
    for (u0, o0), (u1, o1) in zip(planta, planta[1:] + planta[:1]):
        # Pretil corrido
        V = kit.Vector
        A, B = V((u0, -o0, z)), V((u1, -o1, z))
        P.cara([tuple(A), tuple(B), tuple(B + V((0, 0, .9))), tuple(A + V((0, 0, .9)))], muro)
        c = V((0, d / 2, z))
        Ai, Bi = A.lerp(c, .3 / max(1, (A - c).length)), B.lerp(c, .3 / max(1, (B - c).length))
        P.cara([tuple(Ai), tuple(Bi), tuple(Bi + V((0, 0, .9))), tuple(Ai + V((0, 0, .9)))], muro)
        P.cara([tuple(A + V((0, 0, .9))), tuple(B + V((0, 0, .9))), tuple(Bi + V((0, 0, .9))), tuple(Ai + V((0, 0, .9)))], 'f_conc')
    u, o = s * (w / 2 - e * .75), -e * .75
    if remate == 'torre':
        P.torno(u, o, [(1.7, z - 1.), (1.7, z + 3.), (2.05, z + 3.1), (2.05, z + 3.4)], muro, 8, giro=TAU / 16)
        for k in range(8):
            a = TAU * k / 8
            x, y = u + 1.6 * math.sin(a), o + 1.6 * math.cos(a)
            tx, ty = math.cos(a) * .4, -math.sin(a) * .4
            P.cara([(x - tx, -(y - ty), z + 1.), (x + tx, -(y + ty), z + 1.), (x + tx, -(y + ty), z + 2.6), (x - tx, -(y - ty), z + 2.6)], 'vidrio2')
        P.torno(u, o, [(2.15, z + 3.4), (1.5, z + 4.6), (.5, z + 6.), (.12, z + 7.6), (0, z + 8.)], cubre, 8, giro=TAU / 16)
    elif remate == 'tanque':
        tanque_madera(P, u - s * 1., o - 1., z, 1.6, 3.)
    else:
        jardin_azotea(P, r, -w / 2 + .4, w / 2 - .4 - 1.5, -d + 1, -.4, z)
    B = nueva()
    for p in range(pisos + 1):
        for k in range(3):
            plana(B, -w / 3 + w / 3 * k, 1.2, 1. + 3.5 * p, 2.5 + 3.5 * p, 0, marco, r)
    mete(P, B, 180, 0, -d)
    P.caja(-s * w * .2 - 1.4, -s * w * .2 + 1.4, -d + .6, -d + 3.6, z, z + 2.6, muro)
    P.medida = w, d
    return P


# ================================================================ lugares únicos
def chimenea(sem, h, R0, R1, l=0, anillos=3, base=True, corona=True):
    r = random.Random(sem)
    P = nueva()
    muro, claro = f'f_l{l}', 'f_l6'
    z0 = 0.
    if base:
        # Pedestal de ocho lados con arcos ciegos
        B, z0 = R0 * 1.42, h * .13
        P.torno(0, 0, [(B * 1.1, 0), (B * 1.1, 1.1), (B, 1.4), (B, z0 - .8), (B * 1.1, z0 - .5), (B * 1.1, z0), (R0 * 1.1, z0 + 1.)], muro, 8, giro=TAU / 16)
        P.torno(0, 0, [(B * 1.12, 0), (B * 1.12, 1.)], 'f_piedra', 8, giro=TAU / 16)
        ap = B * math.cos(TAU / 16)
        for k in range(8):
            F = nueva()
            pts = [(-.9, 1.9), (.9, 1.9), (.9, z0 - 2.6)] + [(.9 * math.cos(q), z0 - 2.6 + .9 * math.sin(q)) for q in [math.pi * i / 6 for i in range(1, 6)]] + [(-.9, z0 - 2.6)]
            F.cara([(u, -.04, z) for u, z in pts], 'f_l5' if k else 'sombra')
            mete(P, F, 45 * k, ap * math.sin(math.radians(45 * k)), ap * math.cos(math.radians(45 * k)))
    R = lambda z: R0 + (R1 - R0) * (z - z0) / (h - z0)
    # Fuste por tramos: tabique oscuro y anillos claros
    cortes = [z0]
    for k in range(anillos):
        z = z0 + (h - z0) * (.28 + .52 * k / max(1, anillos - 1))
        cortes += [z, z + h * .018]
    cortes.append(h * .93 if corona else h)
    for k, (a, b) in enumerate(zip(cortes, cortes[1:])):
        P.torno(0, 0, [(R(a) + (.05 if k % 2 else 0), a), (R(b) + (.05 if k % 2 else 0), b)], claro if k % 2 else muro, 20)
    if corona:
        a = h * .93
        P.torno(0, 0, [(R(a), a), (R(a) * 1.12, a + h * .012), (R(a) * 1.12, a + h * .02), (R(a) * 1.3, a + h * .035), (R(a) * 1.3, a + h * .05), (R(a) * 1.12, a + h * .055), (R(a) * 1.08, h), (R(a) * .8, h), (R(a) * .8, h - 2)], muro, 20)
        aro(P, 0, 0, a + h * .036, R(a) * 1.3, .06, h * .012, claro, 20)
    else:
        P.torno(0, 0, [(R1, h), (R1 * 1.15, h + .1), (R1 * 1.15, h + .8), (R1 * .8, h + .8), (R1 * .8, h - 1)], claro, 20)
    # Cinchos y escalera marina
    for k in range(int(h / 5)):
        z = z0 + 2.5 + 5 * k
        if z < h * .9:
            aro(P, 0, 0, z, R(z), .05, .14, 'f_acero', 20)
    for s in (-.22, .22):
        P.tubo([(s, -(R(z0) + .22), z0 * .4), (s, -(R(h) + .22), h * .94)], [.035, .035], 'f_acero', 4)
    if kit.NIVEL == 0:
        for k in range(int(h * .9 / .8)):
            z = z0 * .4 + .8 * k
            P.caja(-.22, .22, R(z) + .2, R(z) + .24, z, z + .05, 'f_acero')
    return P


def horno():
    """El horno alto: cuerpo, estufas de cobre, puente de carga, bajante y la nave de colada"""
    r = random.Random(77)
    P = nueva()
    # Cuerpo, al centro
    P.torno(0, 0, [(5.2, 0), (5.2, 2.2), (4.3, 2.4), (4.3, 7.), (5.9, 11.5), (6., 14.), (4.2, 26.), (3.4, 28.5), (3.4, 30.)], 'f_oxl', 24)
    for z in (3.4, 5.4, 9.2, 12.8, 16, 19, 22, 25):
        R = 4.3 if z < 7 else 4.3 + 1.6 * (z - 7) / 4.5 if z < 11.5 else 6. if z < 14 else 6 - 1.8 * (z - 14) / 12
        aro(P, 0, 0, z, R, .12, .35, 'f_acero', 24)
    P.torno(0, 0, [(5.2, 6.3), (6., 6.6), (6., 7.3), (5.2, 7.6)], 'f_cobre', 24)
    for k in range(10):
        a = TAU * k / 10
        cil(P, (5.6 * math.cos(a), 5.6 * math.sin(a), 6.6), (4.2 * math.cos(a), 4.2 * math.sin(a), 4.6), .22, 'f_cobre', 8)
    # Columnas y plataformas
    for k in range(8):
        a = TAU * (k + .5) / 8
        x, o = 6.9 * math.cos(a), 6.9 * math.sin(a)
        barra(P, (x, o, 0), (x, o, 20.4), .4, 'f_acero')
    for z, R in ((12, 8.3), (20.4, 8.), (28.6, 6.)):
        P.torno(0, 0, [(3.4, z), (R, z), (R, z + .25), (3.4, z + .25)], 'f_acero', 20)
        for q in (.7, 1.25):
            aro(P, 0, 0, z + q, R - .1, .06, .06, 'f_ama', 20)
        if kit.NIVEL == 0:
            for k in range(20):
                a = TAU * k / 20
                P.caja((R - .07) * math.cos(a) - .03, (R - .07) * math.cos(a) + .03, (R - .07) * math.sin(a) - .03, (R - .07) * math.sin(a) + .03, z + .2, z + 1.3, 'f_ama')
    # Tragante y bajante de gases
    P.torno(0, 0, [(3.4, 30), (2.2, 32.), (2.2, 33.5), (2.8, 33.6), (2.8, 34.6), (1., 36.2)], 'f_oxl', 16)
    for s in (-1, 1):
        cil(P, (s * 2.4, 0, 29.), (s * 2.4, 0, 38.), .7, 'f_tubo', 12)
    cil(P, (-2.9, 0, 38), (2.9, 0, 38.), .85, 'f_tubo', 12)
    cil(P, (0, 0, 38), (0, -8, 41.), .95, 'f_tubo', 12), cil(P, (0, -8, 41), (0, -15.5, 19.), .95, 'f_tubo', 12)
    P.torno(0, -15.5, [(.95, 20), (3.2, 17.5), (3.2, 10), (.9, 6.4), (.9, 5.2)], 'f_tubo', 16)
    for k in range(4):
        a = TAU * (k + .5) / 4
        barra(P, (2.9 * math.cos(a), -15.5 + 2.9 * math.sin(a), 0), (2.9 * math.cos(a), -15.5 + 2.9 * math.sin(a), 12), .35, 'f_acero')
    cil(P, (0, -15.5, 14), (-13, -13, 14.5), .8, 'f_tubo', 12)
    # Estufas: cuatro torres con cúpula de cobre
    for k in range(4):
        u, o = -13.5 - 7.4 * k, -9.5
        P.torno(u, o, [(3.3, 0), (3.3, .9), (3., 1.), (3., 21.5)], 'f_oxl' if k % 2 else 'f_tubo2', 20)
        P.torno(u, o, [(3.15 * math.cos(q), 21.5 + 2.8 * math.sin(q)) for q in [math.pi / 2 * j / 6 for j in range(7)]], 'f_patina' if k != 2 else 'f_cobre', 20)
        for z in (5, 9, 13, 17, 21.2):
            aro(P, u, o, z, 3., .1, .3, 'f_acero', 20)
        cil(P, (u, o + 2.6, 4), (u, 1.2, 4), .45, 'f_cobre', 10)
        P.torno(u, o, [(.55, 24.2), (.55, 25.4), (.8, 25.5), (0, 26)], 'f_oxl', 10)
        P.caja(u - .6, u + .6, o + 2.9, o + 3.25, 1., 3., 'f_acero')
    cil(P, (-37.5, 1.2, 4), (-5.6, 1.2, 4), .75, 'f_cobre', 12), cil(P, (-5.6, 1.2, 4), (-5.2, .8, 6.9), .75, 'f_cobre', 12)
    for a, b in zip(range(4), range(1, 4)):
        P.caja(-13.5 - 7.4 * b, -13.5 - 7.4 * a, -10.2, -8.8, 22, 22.2, 'f_acero')
    for k in range(5):
        barra(P, (-9 - 7. * k, 1.2, 0), (-9 - 7. * k, 1.2, 3.4), .3, 'f_acero')
    # Puente de carga inclinado, con su carrito
    A, B = (33., -1., .8), (3.6, 0., 33.6)
    for o in (-1.4, 1.4):
        a, b = (A[0], A[1] + o, A[2]), (B[0], B[1] + o, B[2])
        barra(P, a, b, .34, 'f_oxl'), barra(P, (a[0], a[1], a[2] + 2.4), (b[0], b[1], b[2] + 2.4), .3, 'f_oxl')
        n = 14
        for k in range(n):
            p = [a[i] + (b[i] - a[i]) * k / n for i in range(3)]
            q = [a[i] + (b[i] - a[i]) * (k + 1) / n for i in range(3)]
            barra(P, (p[0], p[1], p[2] + (2.4 if k % 2 else 0)), (q[0], q[1], q[2] + (0 if k % 2 else 2.4)), .2, 'f_oxl')
    P.cara([(A[0], -A[1] - 1.4, A[2] + .2), (A[0], -A[1] + 1.4, A[2] + .2), (B[0], -B[1] + 1.4, B[2] + .2), (B[0], -B[1] - 1.4, B[2] + .2)], 'f_acero')
    for t in (.34, .66):
        x, z = A[0] + (B[0] - A[0]) * t, A[2] + (B[2] - A[2]) * t
        for o in (-1.9, .9):
            barra(P, (x - 1.2, o * 1.3 - .4, 0), (x, o, z), .38, 'f_oxl'), barra(P, (x + 1.8, o * 1.3 - .4, 0), (x, o, z), .38, 'f_oxl')
        barra(P, (x - .6, -2.6, z * .5), (x - .6, 1., z * .5), .25, 'f_oxl')
    P.tronco((17.6, 19.6, -1.6, .8), 18.4, (17.2, 20.2, -1.9, 1.1), 20.6, 'f_cobre')
    P.caja(31, 36, -3.6, 2.2, 0, 3.4, 'f_l1', 'f_oxido'), P.caja(32, 35, 2.2, 2.25, 0, 2.4, 'sombra')
    # Nave de colada: arcos con la lumbre adentro
    w, h = 24., 8.
    for i in range(5):
        u0 = 4.6 * i - 11.5
        P.vano(u0, u0 + 4.6, 0, h, 17, u0 + 2.3, 3., 0, 3.6, 'f_l0', 'f_brasa' if i in (1, 3) else 'sombra', 2.6, 'medio')
        P.rosca(u0 + 2.3, 3., 3.6, 17, .4, .1, 'f_l6', 'medio', 10, zi=0)
        P.caja(u0 - .3, u0 + .3, 17, 17.3, 0, h, 'f_l0')
        P.cara([(u0 + 2.3 + .8 * math.cos(q), -17.05, 6.6 + .8 * math.sin(q)) for q in [TAU * k / 14 for k in range(14)]], 'vidrio_luz')
    P.caja(11.2, 11.8, 17, 17.3, 0, h, 'f_l0')
    P.caja(-11.5, 11.5, 6.2, 17, 0, h, 'f_l0', sin='ft'), P.caja(-11.8, 11.8, 17, 17.35, h - .4, h, 'f_conc')
    ec.silueta(P, [(-11.5, h), (11.5, h), (11.5, h + .8), (4.5, h + 3.2), (4.5, h + 4.6), (-4.5, h + 4.6), (-4.5, h + 3.2), (-11.5, h + .8)], 16.6, 17, 'f_l0', 'f_conc')
    engrane(P, 0, h + 2.4, 17.06, 1.5, 'f_cobre', 'f_l5', 14)
    for s in (-1, 1):
        P.cara([(s * 11.9, -16.6, h + .1), (s * 4., -16.6, h + 3.), (s * 4., -6.2, h + 3.), (s * 11.9, -6.2, h + .1)], 'f_oxido', uv=[(0, 0), (0, 8.4), (10.4, 8.4), (10.4, 0)])
        P.cara([(s * 4.4, -16.6, h + 4.), (0, -16.6, h + 5.4), (0, -6.2, h + 5.4), (s * 4.4, -6.2, h + 4.)], 'f_oxido', uv=[(0, 0), (0, 4.6), (10.4, 4.6), (10.4, 0)])
        P.cara([(s * 4., -16.6, h + 2.9), (s * 4., -6.2, h + 2.9), (s * 4., -6.2, h + 4.1), (s * 4., -16.6, h + 4.1)], 'vidrio_luz')
        F = nueva()
        for k in range(2):
            plana(F, -2.6 + 5.2 * k, 3.4, 1.6, 5.4, 0, 'f_acero', r, None, (5, 5))
        mete(P, F, 90 * s, s * 11.5, 11.6)
    P.cara([(-11.5, -6.2, h), (11.5, -6.2, h), (4., -6.2, h + 3.), (4., -6.2, h + 4.), (0, -6.2, h + 5.4), (-4., -6.2, h + 4.), (-4., -6.2, h + 3.)], 'f_l0')
    return P


def rotonda():
    """Casa redonda de locomotoras: nueve cocheras alrededor de la tornamesa, que queda en el (0, 0)"""
    r = random.Random(31)
    P = nueva()
    n, paso, R0, R1 = 9, math.radians(15.), 20.5, 38.
    muro = 'f_l0'
    pol = lambda R, a, z: (R * math.sin(a), R * math.cos(a), z)
    for k in range(n):
        a0 = -n * paso / 2 + k * paso
        a = a0 + paso / 2
        w = 2 * R0 * math.sin(paso / 2)
        F = nueva()
        abierta = k in (1, 2, 4, 7)
        F.vano(-w / 2, w / 2, 0, 7.4, 0, 0, 3.9, 0, 3.7, muro, 'sombra', 6. if abierta else .5, 'medio')
        F.rosca(0, 3.9, 3.7, 0, .35, .08, 'f_l6', 'medio', 10, zi=0)
        F.caja(-w / 2, -w / 2 + .35, 0, .25, 0, 7.4, muro), F.caja(w / 2 - .35, w / 2, 0, .25, 0, 7.4, muro)
        F.caja(-w / 2, w / 2, 0, .2, 6.7, 7.1, 'f_conc')
        F.cara([(.42 * math.cos(q), -.05, 6.15 + .42 * math.sin(q) + .02) for q in [TAU * j / 12 for j in range(12)]], 'f_l6')
        if abierta:
            for s in (-1, 1):
                F.caja(min(s * 1.95, s * 2.05), max(s * 1.95, s * 2.05), .05, 1.9, 0, 4.6, 'f_p0')
        else:
            F.vano(-1.95, 1.95, 0, 5.65, -.35, 0, .01, 0, .01, 'f_p0', None, 0, 'recto', n=2) if False else None
            F.cara([(-1.95, .3, 0), (1.95, .3, 0), (1.95, .3, 3.7)] + [(1.95 * math.cos(q), .3, 3.7 + 1.95 * math.sin(q)) for q in [math.pi * j / 8 for j in range(1, 8)]] + [(-1.95, .3, 3.7)], 'f_p0')
            F.caja(-.05, .05, -.3, -.22, 0, 5.4, 'f_acero')
        rc = R0 * math.cos(paso / 2)
        mete(P, F, 180 - math.degrees(a), rc * math.sin(a), -rc * math.cos(a))
        # Paredes de atrás y de los lados, techo en tres faldones
        w1 = 2 * R1 * math.sin(paso / 2)
        G = nueva()
        G.cara([(-w1 / 2, 0, 0), (w1 / 2, 0, 0), (w1 / 2, 0, 6.4), (-w1 / 2, 0, 6.4)], muro)
        plana(G, 0, 5., 1.6, 5., 0, 'f_verde', r, None, (6, 5))
        G.caja(-w1 / 2, -w1 / 2 + .5, 0, .3, 0, 6.4, muro)
        rc1 = R1 * math.cos(paso / 2)
        mete(P, G, -math.degrees(a), rc1 * math.sin(a), -rc1 * math.cos(a))
        q = lambda R, aa, z: (R * math.sin(aa), R * math.cos(aa), z)
        for Ra, za, Rb, zb, m in ((R0 - .3, 7.6, 27.5, 8.8, 'f_zinc' if k % 3 else 'f_oxido'), (30.5, 10.2, R1 + .4, 6.4, 'f_oxido' if k % 4 == 1 else 'f_zinc'), (27.2, 10.6, 30.7, 10.2, 'f_zinc')):
            P.cara([q(Ra, a0, za), q(Ra, a0 + paso, za), q(Rb, a0 + paso, zb), q(Rb, a0, zb)], m, uv=[(0, 0), (Ra * paso, 0), (Rb * paso, Rb - Ra), (0, Rb - Ra)])
        P.cara([q(27.5, a0, 8.8), q(27.5, a0 + paso, 8.8), q(27.5, a0 + paso, 10.5), q(27.5, a0, 10.5)], 'vidrio2')
        for j in range(4):
            b = a0 + paso * j / 4
            barra(P, (27.4 * math.sin(b), -27.4 * math.cos(b), 8.7), (27.4 * math.sin(b), -27.4 * math.cos(b), 10.5), .09, 'f_verde')
        # Tiro de humo de cada cochera
        b, R = a, 25.
        P.torno(R * math.sin(b), -R * math.cos(b), [(.5, 8), (.5, 10.6), (.85, 10.7), (.2, 11.3)], 'f_oxl', 10, liso=True)
        # Vía de la fosa a la cochera
        for s in (-.72, .72):
            c, d = math.cos(a), math.sin(a)
            p = [(R * d + s * c, -(R * c - s * d)) for R in (9.9, 27.)]
            barra(P, (p[0][0], p[0][1], .1), (p[1][0], p[1][1], .1), .1, 'f_acero')
    for s in (-1, 1):
        a = s * n * paso / 2
        q = lambda R, z: (R * math.sin(a), R * math.cos(a), z)
        P.cara([q(R0, 0), q(R1, 0), q(R1, 6.4), q(30.5, 10.2), q(27.5, 10.5), q(27.5, 8.8), q(R0, 7.5)], muro)
        P.cara([q(R0 - .3, 7.6), q(R0 - .3, 7.), q(R0, 7.), q(R0, 7.6)], 'f_conc')
    return P


def tornamesa():
    P = nueva()
    P.torno(0, 0, [(10.2, 0), (10.2, .14), (9.6, .14), (9.5, .06)], 'f_piedra', 24)
    P.torno(0, 0, [(9.55, .07), (0, .07)], 'f_escoria', 24)
    aro(P, 0, 0, .07, 8.9, .1, .08, 'f_acero', 24)
    for o in (-1.5, 1.5):
        P.caja(-9.3, 9.3, o - .14, o + .14, .07, .5, 'f_oxl')
        for q in (.95, 1.4):
            P.caja(-9.3, 9.3, o * 1.25 - .03, o * 1.25 + .03, q, q + .05, 'f_ama')
        for k in range(9):
            u = -9.2 + 2.3 * k
            P.caja(u - .03, u + .03, o * 1.25 - .03, o * 1.25 + .03, .4, 1.42, 'f_ama')
        barra(P, (0, o, .4), (0, o * .9, 5.2), .22, 'f_oxl')
        for s in (-1, 1):
            barra(P, (0, o * .9, 5.1), (s * 8.8, o, .5), .07, 'f_acero')
    barra(P, (0, -1.4, 5.1), (0, 1.4, 5.1), .22, 'f_oxl')
    P.caja(-9.3, 9.3, -1.9, 1.9, .36, .42, 'f_viejo')
    for s in (-.72, .72):
        P.caja(-9.3, 9.3, s - .05, s + .05, .42, .52, 'f_acero')
    P.caja(6.6, 8.6, -3.4, -2., .4, 2.7, 'f_p1', 'f_oxido')
    for o in (-2., -3.4):
        P.caja(6.8, 8.4, o - .02, o + .02, 1.4, 2.3, 'vidrio')
    return P


def ruedas(P, us, R, mat='f_acero', ancho=.72, eje=True):
    for u in us:
        for s in (-1, 1):
            cil(P, (u, s * ancho - .06, R + .1), (u, s * ancho + .06, R + .1), R, mat, 14)
        if eje:
            cil(P, (u, -ancho, R + .1), (u, ancho, R + .1), .07, mat, 6, tapa=False)


def locomotora():
    """Máquina de vapor de patio, ya sin uso, pintada de negro y cobre"""
    P = nueva()
    ruedas(P, (-1.9, -.4, 1.1), .62, 'f_rojo')
    ruedas(P, (2.9,), .4, 'f_rojo')
    for s in (-1, 1):
        barra(P, (-1.9, s * .86, .55), (1.1, s * .86, .55), .1, 'f_gris')
        cil(P, (2.2, s * .95, .8), (3.3, s * .95, .8), .28, 'f_acero', 10)
        P.caja(-3.9, 1.6, s * .7 - .28, s * .7 + .28, 1.35, 1.5, 'f_acero')
        P.caja(-.9, 1.4, s * .95 - .3, s * .95 + .3, 1.5, 2.3, 'f_verde', b=.08)
    P.caja(-4.2, 3.9, -.55, .55, .75, 1.35, 'f_acero')
    cil(P, (-1.8, 0, 2.15), (3.5, 0, 2.15), .82, 'f_acero', 16), cil(P, (3.5, 0, 2.15), (3.75, 0, 2.15), .86, 'f_oxl', 16, .7)
    for u in (-1., .4, 1.8, 3.2):
        cil(P, (u, 0, 2.15), (u + .1, 0, 2.15), .85, 'f_cobre', 16)
    P.torno(3., 0, [(.25, 2.9), (.22, 3.7), (.36, 3.95), (.36, 4.05), (.25, 4.05)], 'f_acero', 12)
    P.torno(1.5, 0, [(.4, 2.85), (.38, 3.25), (.2, 3.5), (0, 3.55)], 'f_cobre', 12)
    P.torno(.1, 0, [(.3, 2.85), (.28, 3.15), (.1, 3.4), (0, 3.42)], 'f_cobre', 12)
    for s in (-1, 1):
        P.caja(-4., -1.8, min(s * .98, s * 1.05), max(s * .98, s * 1.05), 1.35, 2.35, 'f_verde')
        P.caja(-4., -3.7, min(s * .98, s * 1.05), max(s * .98, s * 1.05), 2.35, 3.4, 'f_verde'), P.caja(-2.1, -1.8, min(s * .98, s * 1.05), max(s * .98, s * 1.05), 2.35, 3.4, 'f_verde')
    P.caja(-1.86, -1.8, -1., 1., 1.35, 3.4, 'f_verde'), P.caja(-4.2, -1.6, -1.2, 1.2, 3.4, 3.52, 'f_rojo')
    P.caja(-1.79, -1.75, .3, .75, 2.75, 3.2, 'vidrio'), P.caja(-1.79, -1.75, -.75, -.3, 2.75, 3.2, 'vidrio')
    P.tronco((3.9, 4.5, -.9, .9), .2, (3.9, 4., -.6, .6), 1., 'f_rojo')
    cil(P, (3.7, 0, 2.95), (3.95, 0, 2.95), .16, 'f_foco', 10)
    for s in (-.6, .6):
        cil(P, (-4.2, s, 1.05), (-4.5, s, 1.05), .16, 'f_acero', 8)
    return P


def vagon(tipo, m='f_m5', sem=1):
    r = random.Random(sem)
    P = nueva()
    L = 8.6 if tipo != 'cisterna' else 8.
    P.caja(-L / 2, L / 2, -1.05, 1.05, .85, 1.1, 'f_acero')
    ruedas(P, (-L / 2 + 1., -L / 2 + 2.2, L / 2 - 2.2, L / 2 - 1.), .4, 'f_oxl')
    for s in (-1, 1):
        P.caja(s * (L / 2 - 1.6) - 1.1, s * (L / 2 - 1.6) + 1.1, -.85, .85, .45, .6, 'f_acero')
        cil(P, (s * L / 2, .55, .98), (s * (L / 2 + .35), .55, .98), .16, 'f_acero', 8), cil(P, (s * L / 2, -.55, .98), (s * (L / 2 + .35), -.55, .98), .16, 'f_acero', 8)
    if tipo == 'cubierto':
        P.caja(-L / 2, L / 2, -1.3, 1.3, 1.1, 3.3, m)
        ec.silueta(P, [(0, 0), (.01, 0), (0, .01)], 0, .01, 'f_acero')
        for s in (-1, 1):
            P.caja(-1.1, 1.1, min(s * 1.3, s * 1.38), max(s * 1.3, s * 1.38), 1.15, 3.2, 'f_p3')
            for u in (-L / 2 + .06, -2.6, -1.2, 1.2, 2.6, L / 2 - .06):
                P.caja(u - .06, u + .06, min(s * 1.3, s * 1.37), max(s * 1.3, s * 1.37), 1.1, 3.3, 'f_oxl')
        pts = [(1.45, 3.3), (1., 3.75), (0, 3.92), (-1., 3.75), (-1.45, 3.3)]
        for (a, b), (c, d) in zip(pts, pts[1:]):
            P.cara([(-L / 2 - .1, a, b), (L / 2 + .1, a, b), (L / 2 + .1, c, d), (-L / 2 - .1, c, d)], 'f_oxido', uv=[(0, 0), (L, 0), (L, 1), (0, 1)])
        for s in (-1, 1):
            P.cara([(s * L / 2, a, b) for a, b in pts], m)
    elif tipo == 'gondola':
        P.caja(-L / 2, L / 2, -1.3, 1.3, 1.1, 2.3, m, 'f_escoria' if sem % 2 else 'f_carbon')
        for s in (-1, 1):
            for k in range(7):
                u = -L / 2 + .1 + (L - .2) * k / 6
                P.caja(u - .07, u + .07, min(s * 1.3, s * 1.42), max(s * 1.3, s * 1.42), 1., 2.45, 'f_oxl')
            P.caja(-L / 2, L / 2, s * 1.33 - .06, s * 1.33 + .06, 2.3, 2.48, 'f_oxl')
        for _ in range(7):
            ec.bola(P, r, r.uniform(-L / 2 + 1, L / 2 - 1), r.uniform(-.5, .5), 2.3, r.uniform(.6, .95), 'f_escoria' if sem % 2 else 'f_carbon', 7)
    elif tipo == 'cisterna':
        cil(P, (-L / 2 + .3, 0, 2.2), (L / 2 - .3, 0, 2.2), 1.08, m, 16)
        for s in (-1, 1):
            cil(P, (s * (L / 2 - .3), 0, 2.2), (s * (L / 2 + .02), 0, 2.2), 1.08, m, 16, .6)
        for u in (-2.6, 0, 2.6):
            cil(P, (u - .07, 0, 2.2), (u + .07, 0, 2.2), 1.12, 'f_acero', 16)
        P.torno(0, 0, [(.5, 3.15), (.5, 3.65), (.58, 3.7), (.3, 3.85), (0, 3.85)], m, 12)
        for s in (-1, 1):
            barra(P, (.7, s * 1.05, 1.1), (.7, s * .5, 3.2), .06, 'f_acero')
    elif tipo == 'plano':
        for k in range(3):
            for j in range(3 - k):
                cil(P, (-3.8, -.75 + .75 * j + .37 * k, 1.5 + .64 * k), (3.8, -.75 + .75 * j + .37 * k, 1.5 + .64 * k), .36, 'f_cobre' if (k + j) % 2 else 'f_tubo2', 12)
        for u in (-3.4, 0, 3.4):
            for s in (-1, 1):
                P.caja(u - .06, u + .06, s * 1.22 - .05, s * 1.22 + .05, 1.1, 2.6, 'f_acero')
    else:
        # Coche de pasajeros vuelto fonda
        P.caja(-L / 2, L / 2, -1.3, 1.3, 1.1, 2., 'f_c10', sin='t'), P.caja(-L / 2, L / 2, -1.3, 1.3, 2., 3.3, 'f_c3')
        for s in (-1, 1):
            for k in range(6):
                u = -L / 2 + .9 + (L - 1.8) * k / 5
                P.caja(u - .5, u + .5, min(s * 1.3, s * 1.34), max(s * 1.3, s * 1.34), 2.05, 3., 'f_rojo')
                P.caja(u - .43, u + .43, min(s * 1.34, s * 1.36), max(s * 1.34, s * 1.36), 2.12, 2.93, 'vidrio_luz' if k % 2 else 'vidrio')
        pts = [(1.45, 3.3), (1., 3.7), (0, 3.85), (-1., 3.7), (-1.45, 3.3)]
        for (a, b), (c, d) in zip(pts, pts[1:]):
            P.cara([(-L / 2 - .1, a, b), (L / 2 + .1, a, b), (L / 2 + .1, c, d), (-L / 2 - .1, c, d)], 'f_patina', uv=[(0, 0), (L, 0), (L, 1), (0, 1)])
        ec.toldo(P, -3.4, 3.4, 3.2, 1.3, 1.6, 'T1', 'T2')
        for k in range(2):
            P.caja(-1.2, 1.2, 1.3, 1.65 + .35 * k, 0, .85 - .4 * k, 'f_dur')
    return P


def torre_agua():
    """El tinaco del barrio: ocho patas y un tanque de lámina con sombrero"""
    P = nueva()
    H, R = 21., 5.2
    for k in range(6):
        a, b = TAU * k / 6, TAU * (k + 1) / 6
        p = lambda q, z: ((R + 1.6 - 1.7 * z / H) * math.cos(q), (R + 1.6 - 1.7 * z / H) * math.sin(q), z)
        cil(P, p(a, -1.5), p(a, H + 1), .3, 'f_oxl', 8, tapa=False)
        P.caja(p(a, 0)[0] - .8, p(a, 0)[0] + .8, p(a, 0)[1] - .8, p(a, 0)[1] + .8, -1.5, .7, 'f_conc')
        for z0, z1 in ((1., 7.), (7., 14.), (14., 20.6)):
            barra(P, p(a, z1), p(b, z1), .22, 'f_oxl')
            barra(P, p(a, z0), p(b, z1), .09, 'f_acero'), barra(P, p(b, z0), p(a, z1), .09, 'f_acero')
    P.torno(0, 0, [(.35, 0), (.35, H - 1.8)], 'f_tubo', 10, liso=True)
    P.torno(0, 0, [(.5, H - 2.2), (2.8, H - 1.4), (4.6, H - .2), (R, H + 1.2)], 'f_tubo2', 24)
    P.torno(0, 0, [(R, H + 1.2), (R, H + 8.4)], 'f_patina', 24)
    P.torno(0, 0, [(R + .03, H + 3.8), (R + .03, H + 5.8)], 'f_crema', 24)
    for z in (1.2, 3.5, 6., 8.3):
        aro(P, 0, 0, H + z, R, .1, .22, 'f_acero', 24)
    P.torno(0, 0, [(R + .5, H + 8.3), (R + .5, H + 8.5), (.5, H + 11.4), (.5, H + 12.3), (.8, H + 12.4), (0, H + 13.1)], 'f_oxido', 24)
    P.torno(0, 0, [(R, H + 1.1), (R + 1.1, H + 1.1), (R + 1.1, H + 1.3), (R, H + 1.3)], 'f_acero', 24)
    for q in (.6, 1.1):
        aro(P, 0, 0, H + 1.2 + q, R + 1., .05, .05, 'f_ama', 24)
    if kit.NIVEL == 0:
        for k in range(24):
            a = TAU * k / 24
            P.caja((R + 1.03) * math.cos(a) - .025, (R + 1.03) * math.cos(a) + .025, (R + 1.03) * math.sin(a) - .025, (R + 1.03) * math.sin(a) + .025, H + 1.2, H + 2.3, 'f_ama')
    for k in range(4):
        F = nueva()
        engrane(F, 0, H + 4.8, .02, .75, 'f_rojo', 'f_crema')
        mete(P, F, 45 + 90 * k, (R + .06) * math.sin(math.radians(45 + 90 * k)), (R + .06) * math.cos(math.radians(45 + 90 * k)))
    # Casa de bombas
    P.torno(0, 0, [(3.1, 0), (3.1, 3.2), (3.35, 3.3), (3.35, 3.6)], 'f_l2', 8, giro=TAU / 16)
    P.torno(0, 0, [(3.6, 3.55), (.4, 5.2)], 'f_oxido', 8, giro=TAU / 16)
    for k in range(4):
        F = nueva()
        if k == 0:
            F.caja(-.6, .6, 0, .06, 0, 2.3, 'f_p0')
        else:
            plana(F, 0, 1.2, 1., 2.4, 0, 'f_verde', random.Random(k))
        mete(P, F, 90 * k, 2.88 * math.sin(math.radians(90 * k)), 2.88 * math.cos(math.radians(90 * k)))
    return P


def gasometro():
    """Del tanque de gas quedó el armazón: adentro hay un jardín redondo con gradas"""
    P = nueva()
    R, H, n = 20., 23., 16
    for k in range(n):
        a = TAU * k / n
        x, o = R * math.cos(a), R * math.sin(a)
        P.torno(x, o, [(.85, -1.), (.85, 1.3), (.5, 1.6), (.42, H), (.75, H + .2), (.75, H + .6), (0, H + 1.4)], 'f_oxl', 8, liso=True)
        b = TAU * (k + 1) / n
        y, q = R * math.cos(b), R * math.sin(b)
        for z in (8., 15.5, H - .9):
            celosia(P, (x, o, z), (y, q, z), .9, .16, 'f_oxl' if z < 20 else 'f_acero', 4)
        barra(P, (x, o, 8.9), (y, q, 15.5), .07, 'f_acero'), barra(P, (y, q, 8.9), (x, o, 15.5), .07, 'f_acero')
        # Bardita entre columnas, con cuatro entradas
        if k % 4 != 1:
            m = kit.Vector((y - x, q - o))
            e = m.normalized() * .8
            f = kit.Vector((-e.y, e.x)) * .3
            p1, p2 = kit.Vector((x, o)) + e, kit.Vector((y, q)) - e
            c = [p1 - f, p2 - f, p2 + f, p1 + f]
            for i in range(4):
                j = (i + 1) % 4
                P.cara([(c[i].x, -c[i].y, -1.), (c[j].x, -c[j].y, -1.), (c[j].x, -c[j].y, 1.1), (c[i].x, -c[i].y, 1.1)], 'f_l2')
            P.cara([(v.x, -v.y, 1.1) for v in c], 'f_conc')
    # Gradas en media luna y pasto
    P.torno(0, 0, [(18.2, .06), (0, .06)], 'f_pasto', 24)
    for k in range(4):
        P.torno(0, 0, [(10.5 + 1.5 * k, .06), (10.5 + 1.5 * k, .45 * (k + 1)), (12. + 1.5 * k, .45 * (k + 1))], 'f_conc', 18, .15 * math.pi, .85 * math.pi + math.pi * .0)
    P.torno(0, 0, [(16.5, 1.8), (16.5, 0)], 'f_l2', 18, .15 * math.pi, .85 * math.pi)
    for a in (.15 * math.pi, .85 * math.pi):
        for k in range(4):
            c, s = math.sin(a), math.cos(a)
            r0, r1, z = 10.5 + 1.5 * k, 12. + 1.5 * k, .45 * (k + 1)
            P.cara([(r0 * c, -r0 * s, 0), (r1 * c, -r1 * s, 0), (r1 * c, -r1 * s, z), (r0 * c, -r0 * s, z)], 'f_conc')
    P.torno(0, 0, [(5.4, .06), (5.4, .5), (0, .5)], 'f_conc', 20)
    P.torno(0, 0, [(5.5, .3), (5.5, .52), (5.2, .55)], 'f_cobre', 20)
    return P


def mercado():
    """Nave abierta: columnas de fierro, hastiales de ladrillo con tres arcos y linternilla"""
    P = nueva()
    w, d, h, al = 26., 44., 7.6, 5.4
    r = random.Random(12)
    for lado in (0, 1):
        F = nueva()
        for i, (a, b, g) in enumerate(((-13., -4.6, 5.4), (-4.6, 4.6, 6.4), (4.6, 13., 5.4))):
            c = (a + b) / 2
            zs = 3. if i != 1 else 3.7
            F.vano(a, b, 0, 9.4, 0, c, g, 0, zs, 'f_l0', None, .7, 'medio')
            F.rosca(c, g, zs, 0, .5, .1, 'f_l6', 'medio', 12, zi=0)
        for u in (-13, -4.6, 4.6, 13):
            u = max(-12.6, min(12.6, u))
            F.caja(u - .4, u + .4, 0, .25, 0, 9.4, 'f_l0')
            F.caja(u - .5, u + .5, 0, .35, 0, .9, 'f_piedra')
        F.cara([(-13, .7, 0)] + [(-13, .7, 9.4), (13, .7, 9.4), (13, .7, 0)] + [(9.7, .7, 0), (9.7, .7, 5.6), (-9.7, .7, 5.6), (-9.7, .7, 0)], 'f_l0') if False else None
        ec.silueta(F, [(-13, 9.4), (13, 9.4), (13, 10.2), (5.4, 13.2), (5.4, 14.6), (2.4, 14.6), (2.2, 15.6), (-2.2, 15.6), (-2.4, 14.6), (-5.4, 14.6), (-5.4, 13.2), (-13, 10.2)], -.7, 0, 'f_l0', 'f_conc')
        F.caja(-13.1, 13.1, 0, .3, 9.1, 9.5, 'f_conc')
        F.cara([(1.7 * math.cos(q), -.05, 12. + 1.7 * math.sin(q)) for q in [TAU * k / 24 for k in range(24)]], 'f_l6')
        F.cara([(1.4 * math.cos(q), -.09, 12. + 1.4 * math.sin(q)) for q in [TAU * k / 24 for k in range(24)]], 'f_crema')
        engrane(F, 0, 12., .12, .95, 'f_cobre', 'f_l5')
        for s in (-1, 1):
            F.caja(s * 9 - .8, s * 9 + .8, 0, .06, 6.9, 8.5, 'f_verde')
        # Cara de adentro
        F.cara([(-13, .7, 9.4), (13, .7, 9.4), (13, .7, 6.9), (-13, .7, 6.9)], 'f_l0')
        mete(P, F, 180 * lado, 0, -d * lado)
    n = 8
    for k in range(n + 1):
        y = .8 + (d - 1.6) * k / n
        for u in (-12.5, -5., 5., 12.5):
            z = h if abs(u) > 9 else h + 1.6
            if 0 < k < n:
                P.torno(u, -y, [(.32, 0), (.32, .5), (.17, .7), (.15, z - .7), (.36, z)], 'f_verde', 8, liso=True)
        if 0 < k < n:
            for s in (-1, 1):
                barra(P, (s * 12.5, -y, h), (s * 4.4, -y, h + 3.4), .2, 'f_verde'), barra(P, (s * 5, -y, h + 1.6), (s * 5, -y, h + 3.3), .14, 'f_verde')
                barra(P, (s * 12.5, -y, h), (s * 5, -y, h + 1.6), .12, 'f_verde')
                barra(P, (s * 4.4, -y, h + 4.6), (0, -y, h + al + .6), .16, 'f_verde'), barra(P, (s * 4.4, -y, h + 3.4), (s * 4.4, -y, h + 4.6), .14, 'f_verde')
            barra(P, (-5, -y, h + 1.6), (5, -y, h + 1.6), .14, 'f_verde'), barra(P, (-5, -y, h + 1.6), (0, -y, h + al + .4), .1, 'f_verde'), barra(P, (5, -y, h + 1.6), (0, -y, h + al + .4), .1, 'f_verde')
            P.torno(0, -y, [(.4, h + .5), (.08, h + .9), (.03, h + 1.6)], 'f_acero', 8), P.torno(0, -y, [(0, h + .35), (.2, h + .42), (.2, h + .52)], 'f_foco', 8)
    for s in (-1, 1):
        a, b = (s * 13.4, h - .1), (s * 4.3, h + 3.5)
        P.cara([(a[0], .7, a[1]), (b[0], .7, b[1]), (b[0], d - .7, b[1]), (a[0], d - .7, a[1])], 'f_zinc', uv=[(0, 0), (0, 9.8), (d, 9.8), (d, 0)])
        P.cara([(s * 4.9, .7, h + 4.5), (0, .7, h + al + .8), (0, d - .7, h + al + .8), (s * 4.9, d - .7, h + 4.5)], 'f_patina', uv=[(0, 0), (0, 5.1), (d, 5.1), (d, 0)])
        for k in range(16):
            y = 1. + (d - 2.) * k / 16
            P.cara([(s * 4.4, y, h + 3.5), (s * 4.4, y + 2.4, h + 3.5), (s * 4.4, y + 2.4, h + 4.6), (s * 4.4, y, h + 4.6)], 'vidrio')
        # Friso de vidrio y baranda baja en los costados
        for k in range(n):
            y = .8 + (d - 1.6) * k / n
            P.caja(min(s * 12.5, s * 12.7), max(s * 12.5, s * 12.7), -(y + (d - 1.6) / n), -y, h - 1.4, h, 'f_verde' if k % 2 else 'f_ama', sin='')
            if k not in (2, 5):
                P.caja(s * 12.5 - .15, s * 12.5 + .15, -(y + (d - 1.6) / n) + .4, -y - .4, 0, 1., 'f_l2', 'f_conc')
    return P


def puente_tubos():
    """Tubería que cruza la ronda por arriba: claro de 25 m, libre 7.4 m, con pasarela"""
    P = nueva()
    z, L = 7.5, 21.
    for s in (-1, 1):
        # Torres de fierro sobre dados
        for du in (0, 4.6):
            for o in (-2., 2.):
                u = s * (13. + du)
                P.caja(u - .6, u + .6, o - .6, o + .6, -2, .8, 'f_conc')
                barra(P, (u, o, .6), (u, o, z + 5.4), .42, 'f_oxl')
        for du in (0, 4.6):
            u = s * (13. + du)
            for a, b in ((1., 4.2), (4.2, z)):
                barra(P, (u, -2, a), (u, 2, b), .12, 'f_oxl'), barra(P, (u, 2, a), (u, -2, b), .12, 'f_oxl')
            barra(P, (u, -2, z), (u, 2, z), .3, 'f_oxl'), barra(P, (u, -2, z + 5.4), (u, 2, z + 5.4), .3, 'f_oxl')
        for o in (-2, 2):
            for a, b in ((1., 4.2), (4.2, z)):
                barra(P, (s * 13, o, a), (s * 17.6, o, b), .12, 'f_oxl'), barra(P, (s * 17.6, o, a), (s * 13, o, b), .12, 'f_oxl')
    for o in (-2., 2.):
        n = 14
        barra(P, (-17.6, o, z), (17.6, o, z), .34, 'f_oxl'), barra(P, (-17.6, o, z + 2.6), (17.6, o, z + 2.6), .28, 'f_oxl')
        for k in range(n):
            a, b = -17.6 + 35.2 * k / n, -17.6 + 35.2 * (k + 1) / n
            barra(P, (a, o, z + (2.6 if k % 2 else 0)), (b, o, z + (0 if k % 2 else 2.6)), .16, 'f_oxl')
            barra(P, (a, o, z), (a, o, z + 2.6), .13, 'f_oxl')
    # Los tubos: dos gordos arriba, tres chicos abajo. Bajan al suelo en las dos puntas
    for o, R, q, m in ((-1.05, .75, 3.7, 'f_cobre'), (.95, .85, 3.8, 'f_tubo2'), (-1.3, .3, .6, 'f_tubo3'), (-.5, .3, .6, 'f_oxl'), (.2, .22, .55, 'f_ama')):
        cil(P, (-L, o, z + q), (L, o, z + q), R, m, 14)
        for s in (-1, 1):
            P.torno(s * L, o, [(R, -1.5), (R, z + q)], m, 12, liso=True)
            P.torno(s * L, o, [(R * 1.02 * math.cos(t), z + q + R * 1.02 * math.sin(t)) for t in [math.pi / 2 * k / 4 for k in range(5)]], m, 12, liso=True)
            aro(P, s * L, o, 1.2, R, .1, .25, 'f_acero', 12)
        for u in (-17.6, -9, 0, 9, 17.6):
            cil(P, (u - .1, o, z + q), (u + .1, o, z + q), R + .08, 'f_acero', 14)
    for u in (-17.6, -9, 0, 9, 17.6):
        barra(P, (u, -2, z + 2.75), (u, 2, z + 2.75), .22, 'f_oxl'), barra(P, (u, -2, z + .1), (u, 2, z + .1), .18, 'f_oxl')
    # Pasarela por un lado
    P.caja(-17.6, 17.6, 2.2, 3.4, z - .1, z, 'f_acero')
    for q in (.5, 1.05):
        P.caja(-17.6, 17.6, 3.36, 3.41, z + q, z + q + .05, 'f_ama')
    for k in range(17):
        u = -17.6 + 2.2 * k
        P.caja(u - .03, u + .03, 3.36, 3.41, z, z + 1.1, 'f_ama')
    # Farol colgado a medio puente
    for u in (-5.5, 5.5):
        P.torno(u, 0, [(.5, z - .75), (.1, z - .35), (.05, z)], 'f_acero', 8), P.torno(u, 0, [(0, z - .95), (.25, z - .85), (.25, z - .72)], 'f_foco', 8)
    return P


def paso_tubos():
    """Portal más chico para las calles de atrás"""
    P = nueva()
    z, L = 6.6, 9.5
    for s in (-1, 1):
        for o in (-.9, .9):
            P.caja(s * 8.6 - .4, s * 8.6 + .4, o - .4, o + .4, -2, .5, 'f_conc')
            barra(P, (s * 8.6, o, .3), (s * 8.6, o, z + .3), .28, 'f_tubo2')
            barra(P, (s * 8.6, o, z - 1.6), (s * 6.8, o, z), .16, 'f_tubo2')
        barra(P, (s * 8.6, -.9, 1.), (s * 8.6, .9, 3.6), .1, 'f_tubo2'), barra(P, (s * 8.6, .9, 1.), (s * 8.6, -.9, 3.6), .1, 'f_tubo2')
    for o in (-.9, .9):
        celosia(P, (-8.6, o, z), (8.6, o, z), 1., .18, 'f_tubo2', 10)
    for o, R, q, m in ((-.45, .42, 1.55, 'f_oxl'), (.5, .34, 1.45, 'f_cobre'), (0, .18, .4, 'f_tubo3')):
        cil(P, (-L, o, z + q), (L, o, z + q), R, m, 12)
        for s in (-1, 1):
            P.torno(s * L, o, [(R, -1.5), (R, z + q), (R * .7, z + q + R * .7), (0, z + q + R)], m, 10, liso=True)
    return P


def grua():
    """Grúa de pórtico con el cazo colgando"""
    P = nueva()
    H, w = 13.5, 25.
    for s in (-1, 1):
        for o in (-3.4, 3.4):
            barra(P, (s * w / 2, o, .9), (s * (w / 2 - .4), o * .42, H), .5, 'f_ama')
        barra(P, (s * w / 2, -3.4, 1.), (s * w / 2, 3.4, 1.), .5, 'f_ama'), barra(P, (s * (w / 2 - .2), -2.2, 7.), (s * (w / 2 - .2), 2.2, 7.), .3, 'f_ama')
        barra(P, (s * w / 2, -3.2, 1.), (s * (w / 2 - .2), 2.2, 7.), .16, 'f_ama')
        for o in (-2.9, 2.9):
            cil(P, (s * w / 2 - .14, o, .45), (s * w / 2 + .14, o, .45), .4, 'f_acero', 12)
        P.caja(s * w / 2 - .09, s * w / 2 + .09, -13, 13, 0, .14, 'f_acero')
        P.caja(s * w / 2 - .5, s * w / 2 + .5, -13, 13, -1.5, .03, 'f_conc')
    for o in (-1.4, 1.4):
        celosia(P, (-w / 2 - 4.5, o, H), (w / 2 + 4.5, o, H), 1.9, .26, 'f_ama', 16)
    for k in range(9):
        u = -w / 2 - 4.5 + (w + 9) * k / 8
        barra(P, (u, -1.4, H + 1.9), (u, 1.4, H + 1.9), .16, 'f_ama')
    # Carro, cabina y gancho
    P.caja(2.5, 5.5, -1.7, 1.7, H + 2., H + 2.35, 'f_acero'), P.caja(3., 5., -1., 1., H + 2.35, H + 3.7, 'f_m5')
    P.caja(-w / 2 + .8, -w / 2 + 3.2, 1.6, 3.8, H - 2.4, H, 'f_ama'), P.caja(-w / 2 + .95, -w / 2 + 3.05, 3.8, 3.84, H - 1.6, H - .4, 'vidrio'), P.caja(-w / 2 + 3.2, -w / 2 + 3.24, 1.8, 3.6, H - 1.6, H - .4, 'vidrio')
    for s in (-.5, .5):
        cil(P, (4 + s, 0, 6.6), (4 + s * .6, 0, H + 2), .05, 'f_acero', 5)
    barra(P, (2.6, 0, 6.5), (5.4, 0, 6.5), .35, 'f_acero')
    for s in (-1, 1):
        barra(P, (4 + s * 1.3, 0, 6.5), (4 + s * 1.35, 0, 4.6), .16, 'f_acero')
    P.torno(4, 0, [(0, 3.), (.95, 3.05), (1.25, 5.2), (1.35, 5.2), (1.35, 5.4), (1.15, 5.4), (1., 4.4), (0, 4.4)], 'f_oxl', 16)
    return P


def botella(sem, h, R, l=0):
    """Horno de botella para tabique y tejas"""
    r = random.Random(sem)
    P = nueva()
    muro = f'f_l{l}'
    perfil = [(R, 0), (R, h * .16), (R * 1.07, h * .22), (R * 1.03, h * .34), (R * .86, h * .5), (R * .6, h * .66), (R * .4, h * .8), (R * .32, h * .92), (R * .31, h * .96), (R * .4, h * .97), (R * .4, h), (R * .25, h), (R * .25, h - 1.)]
    P.torno(0, 0, perfil, muro, 24)
    for f, q in ((.17, 1.02), (.28, 1.07), (.42, .97), (.56, .78)):
        aro(P, 0, 0, h * f, R * q, .06, .2, 'f_acero', 24)
    P.torno(0, 0, [(R * 1.06, 0), (R * 1.06, .7), (R, .8)], 'f_piedra', 24)
    for k in range(6):
        a = TAU * k / 6
        F = nueva()
        w = 1.5 if k == 0 else .9
        zs = 2. if k == 0 else 1.3
        F.caja(-w / 2 - .35, w / 2 + .35, -.6, .22, 0, zs + w * .5 + .5, muro)
        pts = [(-w / 2, 0), (w / 2, 0), (w / 2, zs)] + [(w / 2 * math.cos(q), zs + w / 2 * math.sin(q)) for q in [math.pi * j / 6 for j in range(1, 6)]] + [(-w / 2, zs)]
        F.cara([(u, -.26, z) for u, z in pts], 'f_brasa' if k == 0 and sem % 2 else 'sombra')
        F.rosca(0, w, zs, .22, .22, .05, 'f_l6', 'medio', 8, zi=0)
        mete(P, F, math.degrees(a), R * math.sin(a), R * math.cos(a))
    return P


def capilla():
    """Capilla de San Eloy, el de los que trabajan el metal"""
    r = random.Random(9)
    P = nueva()
    w, d, h = 10., 19., 8.
    P.vano(-w / 2, w / 2, 0, h, 0, 0, 2.4, 0, 3., 'f_l3', 'f_p3', .7, 'medio')
    for k in range(3):
        P.rosca(0, 2.4 + .5 * k, 3., -.02 * k, .26, .16 - .05 * k, ['f_conc', 'f_l6', 'f_l5'][k], 'medio', 12, zi=0)
    P.caja(-w / 2, w / 2, -d, 0, 0, h, 'f_l3', sin='ft')
    al = 4.6
    ec.silueta(P, [(-w / 2, h), (w / 2, h), (w / 2, h + .7), (2., h + al - .4), (2., h + al + 1.2), (-2., h + al + 1.2), (-2., h + al - .4), (-w / 2, h + .7)], -.6, 0, 'f_l3', 'f_conc')
    P.cara([(1.35 * math.cos(q), -.05, h + .7 + 1.35 * math.sin(q)) for q in [TAU * k / 24 for k in range(24)]], 'f_conc')
    P.cara([(1.1 * math.cos(q), -.08, h + .7 + 1.1 * math.sin(q)) for q in [TAU * k / 24 for k in range(24)]], 'vidrio_luz')
    for k in range(6):
        a = math.pi * k / 6
        ec.viga(P, (-1.1 * math.cos(a), h + .7 - 1.1 * math.sin(a)), (1.1 * math.cos(a), h + .7 + 1.1 * math.sin(a)), .08, .07, .04, 'f_acero')
    # Espadaña con dos campanas de cobre
    z = h + al + 1.2
    for u0, u1 in ((-2., -1.6), (-.2, .2), (1.6, 2.)):
        P.caja(u0, u1, -.6, 0, z, z + 2.4, 'f_l3')
    for c in (-.9, .9):
        P.vano(c - .7, c + .7, z + 1.4, z + 2.4, 0, c, 1.4, z + 1.4, z + 1.42, 'f_l3', None, .6, 'bajo', n=6)
        P.torno(c, -.3, [(.45, z + .6), (.36, z + .8), (.26, z + 1.4), (.05, z + 1.6)], 'f_cobre', 12, liso=True)
    ec.silueta(P, [(-2.2, z + 2.4), (2.2, z + 2.4), (0, z + 3.7)], -.7, .1, 'f_l3', 'f_conc')
    P.caja(-.06, .06, -.36, -.24, z + 3.6, z + 5.2, 'f_acero'), P.caja(-.4, .4, -.36, -.24, z + 4.5, z + 4.62, 'f_acero')
    ec.dos_aguas_frente(P, w, d, h, al - .6, -.6, 0., 'f_pizarra', None, 'f_dur', False)
    P.cara([(-w / 2, d, h), (w / 2, d, h), (0, d, h + al - .6)], 'f_l3')
    for s in (-1, 1):
        F = nueva()
        for k in range(4):
            u = -d / 2 + d * (k + .5) / 4
            pts = [(-.55, 2.6), (.55, 2.6), (.55, 5.)] + [(.55 * math.cos(q), 5 + .55 * math.sin(q)) for q in [math.pi * j / 6 for j in range(1, 6)]] + [(-.55, 5.)]
            F.cara([(u + x * 1.25, -.03, 3.9 + (z - 3.9) * 1.12) for x, z in pts], 'f_conc'), F.cara([(u + x, -.06, z) for x, z in pts], 'vidrio_luz' if k % 2 else 'vidrio2')
            F.tronco((u - d / 8 - .4, u - d / 8 + .4, 0, 1.2), 0, (u - d / 8 - .4, u - d / 8 + .4, 0, .3), 6.4, 'f_l3')
        mete(P, F, 90 * s, s * w / 2, -d / 2)
    P.caja(-2.4, 2.4, 0, 1.6, 0, .18, 'f_conc'), P.caja(-1.9, 1.9, 0, 1.1, .18, .36, 'f_conc')
    return P


def fuente_cazo():
    """El Cazo: una olla de colada ladeada que echa cobre a una pila"""
    P = nueva()
    P.torno(0, 0, [(5.2, 0), (5.2, .16), (4.6, .16), (4.5, .75), (4.65, .85), (4.65, .95), (4.05, .95), (4.05, .4)], 'f_sillar', 12, giro=TAU / 24)
    P.torno(0, 0, [(4.1, .74), (0, .74)], 'f_agua', 20)
    P.torno(.0, 0, [(1.6, .3), (1.5, 1.05), (.9, 1.25), (0, 1.25)], 'f_piedra', 10)
    for s in (-1, 1):
        o = s * 1.95
        P.caja(-3.2, -.2, o - .45, o + .45, .3, 1.3, 'f_piedra')
        barra(P, (-2.9, o, 1.2), (-1.7, o, 6.), .34, 'f_acero'), barra(P, (-.5, o, 1.2), (-1.7, o, 6.), .34, 'f_acero')
        barra(P, (-2.35, o, 3.4), (-1.05, o, 3.4), .2, 'f_acero')
        cil(P, (-1.7, o - .3, 6.), (-1.7, o + .3, 6.), .42, 'f_cobre', 12)
    cil(P, (-1.7, -1.9, 6.), (-1.7, 1.9, 6.), .2, 'f_acero', 8)
    Q = nueva()
    Q.torno(0, 0, [(0, -1.9), (1.05, -1.85), (1.2, -1.6), (1.55, 1.3), (1.68, 1.3), (1.68, 1.55), (1.4, 1.55), (1.1, -.6), (0, -.6)], 'f_oxl', 20)
    Q.torno(0, 0, [(1.42, .95), (0, .95)], 'f_brasa', 18)
    for z in (-1., .1):
        Q.torno(0, 0, [(1.28 + .12 * (z + 1), z), (1.38 + .12 * (z + 1), z), (1.38 + .12 * (z + 1), z + .2), (1.28 + .12 * (z + 1), z + .2)], 'f_cobre', 20)
    a = math.radians(52)
    c, s = math.cos(a), math.sin(a)
    Q.v = [(x * c + z * s, y, -x * s + z * c) for x, y, z in Q.v]
    mete(P, Q, 0, -1.7, 0, 6.)
    P.tubo([(.25, 0, 5.75), (.75, 0, 5.5), (1.05, 0, 4.6), (1.15, 0, 2.6), (1.15, 0, .75)], [.34, .32, .26, .22, .3], 'f_brasa', 10)
    P.tubo([(.25, .25, 5.7), (.8, .3, 5.4), (1.15, .3, 4.2), (1.3, .3, .75)], [.14, .13, .1, .12], 'f_brasa', 8)
    return P


def caseta():
    """Caseta del guardavía, en alto"""
    P = nueva()
    P.caja(-2.2, 2.2, -1.8, 1.8, 0, 3.2, 'f_l3')
    P.caja(-.5, .5, 1.8, 1.85, 0, 2.1, 'f_p1')
    P.caja(-2.6, 2.6, -2.2, 2.2, 3.2, 3.4, 'f_dur')
    P.caja(-2.4, 2.4, -2., 2., 3.4, 4.2, 'f_p0'), P.caja(-2.35, 2.35, -1.95, 1.95, 4.2, 5.6, 'vidrio')
    for u in (-2.4, -.8, .8, 2.4):
        for o in (-2., 2.):
            P.caja(u - .07, u + .07, o - .07, o + .07, 3.4, 5.7, 'f_crema')
    for u in (-2.4, 2.4):
        P.caja(u - .07, u + .07, -.07, .07, 3.4, 5.7, 'f_crema')
    P.tronco((-3., 3., -2.6, 2.6), 5.7, (-1.2, 1.2, -.3, .3), 7.3, 'f_oxido')
    for k in range(10):
        P.caja(2.6 + .32 * (9 - k), 2.95 + .32 * (9 - k), -.6, .6, .34 * k, .34 * (k + 1), 'f_dur')
    ec.chimenea(P, -1.4, .6, 5.8, 8., 'f_l3')
    return P


def tanque(R, L, m, sem=1):
    """Tanque acostado sobre silletas"""
    P = nueva()
    z = R + 1.1
    cil(P, (-L / 2, 0, z), (L / 2, 0, z), R, m, 18)
    for s in (-1, 1):
        cil(P, (s * L / 2, 0, z), (s * (L / 2 + R * .35), 0, z), R, m, 18, R * .5)
        P.caja(s * L * .32 - .3, s * L * .32 + .3, -R * .85, R * .85, 0, z - R * .55, 'f_conc')
    for k in range(4):
        u = -L / 2 + L * (k + .5) / 4
        cil(P, (u - .05, 0, z), (u + .05, 0, z), R + .05, 'f_acero', 18)
    P.torno(0, 0, [(.45, z + R - .1), (.45, z + R + .5), (.6, z + R + .55), (0, z + R + .6)], m, 10)
    P.tubo([(L * .4, -R * .5, z), (L * .4, -R - .6, z), (L * .4, -R - .6, 0)], [.12] * 3, 'f_cobre', 7)
    for s in (-.25, .25):
        P.tubo([(-L * .3 + s, -R - .15, 0), (-L * .3 + s, -R - .15, z + .6), (-L * .3 + s, -R * .5, z + R)], [.03] * 3, 'f_acero', 4)
    return P


def silos(sem=1):
    P = nueva()
    for k in range(3):
        u, m = -5.6 + 5.6 * k, ['f_oxido', 'f_m6', 'f_m7'][k]
        P.torno(u, 0, [(.5, 2.2), (2.5, 5.2)], 'f_oxl', 16)
        P.torno(u, 0, [(2.5, 5.2), (2.5, 14.)], m, 16)
        P.torno(u, 0, [(2.65, 14), (.5, 15.8), (.5, 16.4), (0, 16.6)], 'f_zinc', 16)
        for z in (5.2, 8, 11, 13.8):
            aro(P, u, 0, z, 2.5, .07, .2, 'f_acero', 16)
        for a in range(4):
            q = TAU * (a + .5) / 4
            barra(P, (u + 2.4 * math.cos(q), 2.4 * math.sin(q), -1), (u + 2.4 * math.cos(q), 2.4 * math.sin(q), 6), .3, 'f_acero')
        P.torno(u, 0, [(.5, 1.6), (.5, 2.3)], 'f_acero', 10)
    P.caja(-8, 8, -.8, .8, 16.6, 16.75, 'f_acero')
    for o in (-.8, .8):
        for q in (.5, 1.):
            P.caja(-8, 8, o - .025, o + .025, 16.7 + q, 16.75 + q, 'f_ama')
    barra(P, (8, 0, 16.6), (19, 0, 0), .9, 'f_oxl')
    barra(P, (13.5, -.9, 0), (13.5, 0, 8), .25, 'f_acero'), barra(P, (13.5, .9, 0), (13.5, 0, 8), .25, 'f_acero')
    return P


def tuberia(L, sem=1):
    """Tramo de tubos sobre caballetes, a ras de patio"""
    r = random.Random(sem)
    P = nueva()
    for k in range(int(L / 4) + 1):
        u = -L / 2 + .6 + (L - 1.2) * k / int(L / 4)
        for o in (-.8, .8):
            barra(P, (u, o, -1), (u, o, 3.1), .16, 'f_acero')
        barra(P, (u, -.95, 1.9), (u, .95, 1.9), .16, 'f_acero'), barra(P, (u, -.95, 3.1), (u, .95, 3.1), .16, 'f_acero')
    m = ['f_cobre', 'f_tubo2', 'f_oxl', 'f_tubo3', 'f_ama', 'f_tubo']
    r.shuffle(m)
    for i, (o, z, R) in enumerate(((-.45, 3.55, .38), (.5, 3.5, .32), (-.5, 2.2, .22), (.05, 2.16, .16), (.55, 2.2, .24))):
        cil(P, (-L / 2, o, z), (L / 2, o, z), R, m[i % 6], 12)
        for s in (-1, 1):
            P.torno(s * L / 2, o, [(R, -.6), (R, z), (R * .7, z + R * .7), (0, z + R)], m[i % 6], 10, liso=True)
    u = L * r.uniform(-.2, .2)
    P.torno(u, .5, [(.05, 3.8), (.05, 4.3), (.3, 4.32), (.3, 4.38), (0, 4.4)], 'f_rojo', 10)
    return P


def monton(tipo, sem):
    r = random.Random(sem)
    P = nueva()
    if tipo in ('carbon', 'escoria'):
        m = 'f_' + tipo
        n, R, h = 14, r.uniform(3.4, 4.6), r.uniform(1.9, 2.7)
        an = []
        for f, z in ((1., 0), (.82, .3), (.55, .68), (.25, .93)):
            an.append([(R * f * r.uniform(.88, 1.12) * math.cos(TAU * k / n), .8 * R * f * r.uniform(.88, 1.12) * math.sin(TAU * k / n), h * z) for k in range(n)])
        P.loft(an, m)
        P.torno(0, 0, [(.01, h * .99), (.0, h)], m, 4)
        P.caja(-R - .3, R + .3, -.8 * R - .5, -.8 * R - .2, 0, 1.5, 'f_viejo'), P.caja(-R - .5, -R - .2, -.8 * R - .5, .3 * R, 0, 1.4, 'f_viejo'), P.caja(R + .2, R + .5, -.8 * R - .5, .1 * R, 0, 1.4, 'f_viejo')
    elif tipo == 'lingotes':
        for x in range(2 + sem % 2):
            u = -1.6 + 1.7 * x
            for k in range(5 - x % 2):
                for j in range(4):
                    a = -.6 + .38 * j
                    if k % 2:
                        P.tronco((u - .72, u + .72, a - .16, a + .16), .14 + .2 * k, (u - .68, u + .68, a - .11, a + .11), .33 + .2 * k, 'f_lingote')
                    else:
                        P.tronco((u + a * .95 - .16, u + a * .95 + .16, -.75, .72), .14 + .2 * k, (u + a * .95 - .11, u + a * .95 + .11, -.7, .67), .33 + .2 * k, 'f_lingote')
            P.caja(u - .8, u + .8, -.8, .8, 0, .13, 'f_dur')
    elif tipo == 'tubos':
        for k in range(4):
            for j in range(5 - k):
                cil(P, (-3.2, -1.3 + .62 * j + .31 * k, .32 + .54 * k), (3.2, -1.3 + .62 * j + .31 * k, .32 + .54 * k), .3, r.choice(['f_oxl', 'f_cobre', 'f_tubo2', 'f_tubo3']), 10)
        for u in (-2., 2.):
            for o in (-1.7, 1.6):
                P.caja(u - .07, u + .07, o - .07, o + .07, 0, 1.6, 'f_dur')
    elif tipo == 'tambos':
        for k in range(r.randint(5, 8)):
            u, o = r.uniform(-1.4, 1.4), r.uniform(-.9, .9)
            u, o = -1.3 + .66 * (k % 4) + r.uniform(-.05, .05), -.4 + .66 * (k // 4) + r.uniform(-.05, .05)
            P.torno(u, o, [(.3, 0), (.3, .28), (.32, .3), (.3, .32), (.3, .6), (.32, .62), (.3, .64), (.3, .9), (.27, .88), (0, .88)], r.choice(['f_azul', 'f_rojo', 'f_oxl', 'f_ama', 'f_tubo2']), 12, liso=True)
    elif tipo == 'cajas':
        for k in range(6):
            s = r.uniform(.7, 1.05)
            u, o, z = [(-1., 0, 0), (.1, -.1, 0), (1.1, .1, 0), (-.5, 0, 1.0), (.55, -.1, 1.0), (1.9, .3, 0)][k]
            Q = nueva()
            Q.caja(-s / 2, s / 2, -s / 2, s / 2, 0, s if z == 0 else s * .8, 'f_viejo')
            for a in (-s / 2, s / 2 - .1):
                Q.caja(a, a + .1, s / 2, s / 2 + .03, 0, s * .8, 'f_dur')
            mete(P, Q, r.uniform(-12, 12), u, o, z)
    elif tipo == 'ruedas':
        for k in range(5):
            cil(P, (-1.6 + .8 * k, -.07, .5), (-1.6 + .8 * k + .15, .07, .52), .5, 'f_oxl', 14)
            cil(P, (-1.6 + .8 * k, .1, .5), (-1.6 + .8 * k + .15, .24, .52), .14, 'f_acero', 8)
        P.caja(-2.2, 2.2, -.4, -.2, 0, .3, 'f_dur')
    else:
        # Durmientes apilados
        for k in range(5):
            for j in range(5):
                if k % 2:
                    P.caja(-1.2, 1.2, -1. + .44 * j, -.76 + .44 * j, .2 * k, .2 * k + .19, 'f_dur')
                else:
                    P.caja(-1.1 + .46 * j, -.86 + .46 * j, -1.15, 1.1, .2 * k, .2 * k + .19, 'f_dur')
    return P


def farol(k):
    """Alumbrado de fundición: cuello de ganso, dos brazos, columna, y de muro en poste de madera"""
    P = nueva()
    m = ['f_verde', 'f_acero', 'f_verde', 'f_dur'][k % 4]
    if k % 4 == 3:
        P.torno(0, 0, [(.14, 0), (.1, 6.4)], m, 7, liso=True)
        P.caja(-.9, .9, -.05, .05, 5.7, 5.82, m)
        for u in (-.8, -.4, .4, .8):
            P.torno(u, 0, [(.05, 5.82), (.05, 5.95)], 'f_crema', 5)
        P.tubo([(0, 0, 4.6), (0, -.7, 4.9), (0, -1.1, 4.7)], [.03] * 3, 'f_acero', 5)
        P.torno(0, 1.1, [(.32, 4.35), (.06, 4.68)], 'f_acero', 10), P.torno(0, 1.1, [(0, 4.24), (.14, 4.3), (.14, 4.38)], 'f_foco', 8)
        return P
    P.torno(0, 0, [(.26, 0), (.26, .3), (.14, .55), (.12, 1.2), (.07, 1.3), (.06, 4.6), (.0, 4.7)], m, 8, liso=True)
    if k % 4 == 1:
        brazos = (-1, 1)
    else:
        brazos = (1,)
    for s in brazos:
        P.tubo([(0, 0, 4.5), (0, -s * .25, 5.), (0, -s * .75, 5.1), (0, -s * 1., 4.8)], [.04] * 4, m, 6)
        P.torno(0, s * 1., [(.36, 4.4), (.3, 4.52), (.07, 4.75), (.05, 4.85)], m, 10), P.torno(0, s * 1., [(0, 4.25), (.16, 4.32), (.16, 4.45)], 'f_foco', 8)
    if k % 4 == 2:
        P.torno(0, 0, [(.1, 3.2), (.22, 3.3), (.1, 3.4)], 'f_cobre', 8)
    return P


def portada(sem, m='f_l0', claro=7.4):
    """Entrada de patio: dos pilares y un arco de fierro con engrane"""
    P = nueva()
    c = claro / 2
    for s in (-1, 1):
        u = s * (c + .55)
        P.caja(u - .55, u + .55, -.55, .55, -1.5, 5., m), P.caja(u - .72, u + .72, -.72, .72, 5., 5.25, 'f_conc'), P.caja(u - .68, u + .68, -.68, .68, -1.5, .8, 'f_piedra')
        P.torno(u, 0, [(.4, 5.25), (.45, 5.6), (.2, 5.9), (0, 5.95)], 'f_cobre', 10, liso=True)
        # Hoja de reja abierta
        for k in range(9):
            o = -.6 - .38 * k
            P.caja(s * c - .02 if s > 0 else s * c - .02, s * c + .02, o - .02, o + .02, .1, 2.7, 'f_acero')
        for z in (.25, 1.4, 2.5):
            P.caja(s * c - .025, s * c + .025, -3.7, -.55, z, z + .06, 'f_acero')
    n = 10
    for r0 in (0, .7):
        pts = [(c * -math.cos(math.pi * k / n), 0, 5. + r0 + 1.1 * math.sin(math.pi * k / n)) for k in range(n + 1)]
        for a, b in zip(pts, pts[1:]):
            barra(P, a, b, .12, 'f_acero')
        for p in pts[1:-1]:
            if r0 == 0:
                barra(P, p, (p[0], 0, p[2] + .7), .06, 'f_acero')
    engrane(P, 0, 6.6, .08, .75, 'f_cobre', 'f_l5'), engrane(P, 0, 6.6, -.08, .75, 'f_cobre', 'f_l5')
    return P


def cruza(sem, L, tipo='ropa'):
    """Cuerda de lado a lado de la calle: ropa, banderines o focos"""
    r = random.Random(sem)
    P = nueva()
    P.cara([(-.01, 0, 0), (.01, 0, 0), (0, .01, 0)], 'f_acero')
    if tipo in ('ropa', 'banderas'):
        ds.tendedero(P, (-L / 2, 0, 6.2), (L / 2, 0, 5.8), r, tipo == 'ropa')
    else:
        f = lambda t: (-L / 2 + L * t, 0, 5.8 - 3.4 * t * (1 - t))
        P.tubo([f(k / 12) for k in range(13)], [.012] * 13, 'f_acero', 4)
        for k in range(1, 12):
            u, _, z = f(k / 12)
            P.torno(u, 0, [(0, z - .26), (.09, z - .18), (.05, z - .02)], 'f_foco', 6)
    return P


def maceton(k):
    r = random.Random(k * 7 + 3)
    P = nueva()
    verdes = ['verde', 'verde', 'verde_o']
    if k % 3 == 0:
        P.caja(-.9, .9, -.3, .3, 0, .55, ['f_dur', 'f_oxl', 'f_conc'][k // 3 % 3])
        for i in range(4):
            copa(P, r, -.64 + .43 * i, 0, .72, r.uniform(.26, .38), verdes + ([FLORES[k // 3 % 3]] if i % 2 else []), 34)
    elif k % 3 == 1:
        # Media olla de colada con un arbolito
        P.torno(0, 0, [(.34, 0), (.42, .55), (.48, .57), (.48, .64), (.37, .64), (.37, .52), (0, .52)], ['f_oxl', 'f_cobre', 'f_acero'][k // 3 % 3], 12, liso=True)
        P.torno(0, 0, [(.05, .5), (.035, 1.6)], 'tronco', 6, liso=True)
        copa(P, r, 0, 0, 1.75, .42, verdes, 90)
        copa(P, r, .16, .1, 2.08, .26, verdes, 40)
        copa(P, r, 0, 0, .6, .3, verdes + [FLORES[k // 3 % 3]], 26)
    else:
        for i in range(3):
            u, o, q = [(-.45, .05, .27), (.2, -.1, .32), (.62, .25, .2)][i]
            P.torno(u, o, [(q * .7, 0), (q, q * 1.5), (q * 1.1, q * 1.55), (q * .9, q * 1.6), (0, q * 1.5)], ['barro', 'f_azul', 'f_ama'][i], 10, liso=True)
            copa(P, r, u, o, q * 2.2, q * 1.15, verdes + [FLORES[(k + i) % 3]] * (i % 2 + 1), 34)
    return P


def banca(k):
    """Banca de durmientes y fierro"""
    P = nueva()
    m = ['f_dur', 'f_viejo', 'f_tabla'][k % 3]
    for q in range(3):
        P.caja(-.95, .95, -.2 + .15 * q, -.07 + .15 * q, .42, .48, m)
    for q in range(2):
        P.caja(-.95, .95, -.27, -.22, .62 + .17 * q, .74 + .17 * q, m)
    for u in (-.8, .8):
        P.caja(u - .04, u + .04, -.25, .25, 0, .42, 'f_acero'), P.caja(u - .04, u + .04, -.3, -.25, 0, .95, 'f_acero')
    return P


def senal():
    """Semáforo de brazo para el tren"""
    P = nueva()
    P.torno(0, 0, [(.2, 0), (.2, .3), (.09, .5), (.07, 6.4), (0, 6.6)], 'f_blanco', 8, liso=True)
    P.caja(-.05, 1.5, .08, .14, 5.7, 5.98, 'f_rojo'), P.caja(1.1, 1.25, .14, .16, 5.7, 5.98, 'f_blanco')
    P.caja(-.05, 1.2, .08, .14, 4.7, 4.95, 'f_ama')
    P.caja(-.35, -.05, .02, .2, 5.65, 6.05, 'f_acero')
    for k in range(10):
        P.caja(-.2, .2, -.14, -.1, .8 + .45 * k, .84 + .45 * k, 'f_acero')
    return P


def puesto(sem, w):
    """Puesto de mercado: fruta, o mostrador de herrería, pan u ollas; ds.puesto gasta 2,000 triángulos en fruta"""
    r = random.Random(sem)
    P = nueva()
    a, b = r.sample(['T1', 'T2', 'T3', 'T4', 'T5', 'T6', 'T7'], 2)
    for x in (-w / 2, w / 2):
        for o in (-.75, .75):
            P.caja(x - .04, x + .04, o - .04, o + .04, 0, 2.2 if o > 0 else 2.6, 'f_dur')
    n = 6 if sem % 2 else 1
    for k in range(n):
        x0, x1 = -w / 2 - .15 + (w + .3) * k / n, -w / 2 - .15 + (w + .3) * (k + 1) / n
        P.cara([(x0, .85, 2.62), (x1, .85, 2.62), (x1, -1.15, 2.12), (x0, -1.15, 2.12)], a if k % 2 else b)
        P.cara([(x0, -1.15, 2.12), (x1, -1.15, 2.12), (x1, -1.17, 1.9), (x0, -1.17, 1.9)], a if k % 2 else b)
    P.caja(-w / 2, w / 2, -.35, .7, 0, .82, r.choice(['f_dur', 'f_viejo', 'f_c9', 'f_c10', 'f_c4']))
    tipo = sem % 4
    for k in range(4):
        x = -w / 2 + w * (k + .5) / 4
        if tipo < 2:
            P.tronco((x - w / 9.5, x + w / 9.5, -.1, .72), .82, (x - w / 9, x + w / 9, -.15, .78), 1., 'f_viejo')
            q = r.choice(['F1', 'F2', 'F3', 'F4', 'F5', 'barro'])
            for i in range(6):
                ec.bola(P, r, x - .12 + .24 * (i % 2), .08 + .24 * (i // 2), 1.05, .15, q, 5)
        elif tipo == 2:
            P.torno(x, .3, [(.1, .82), (.2, .95), (.16, 1.15), (.12, 1.2), (.17, 1.25)], r.choice(['f_cobre', 'barro', 'f_cobre', 'f_patina']), 10, liso=True)
            P.torno(x, -.05, [(.0, 1.5), (.19, 1.55), (.2, 1.75), (.17, 1.75), (0, 1.62)], 'f_cobre', 10, liso=True)
        else:
            P.caja(x - .24, x + .24, -.1, .55, .82, .82 + r.uniform(.1, .4), r.choice(['f_c3', 'f_c0', 'f_tabla', 'f_c7']))
    return P


def tope():
    P = nueva()
    for s in (-.72, .72):
        barra(P, (1.6, s, 0), (0, s, 1.15), .2, 'f_oxl'), barra(P, (-.1, s, 0), (-.1, s, 1.25), .22, 'f_oxl')
    P.caja(-.35, -.1, -1.3, 1.3, .8, 1.25, 'f_rojo')
    return P


# ================================================================ catálogo
ELEGIR = [a[7:].split(',') for a in SOLO]


def alta(nombre, arma, **op):
    medida = []

    def con_medida():
        P = arma()
        medida[:] = getattr(P, 'medida', ())
        casa = op.get('grupo', 'unico') != 'unico'
        recorta(P, ((4000, 2200, 300) if casa else (12000, 5000, 900))[kit.NIVEL], ('verde', 'verde_o', *FLORES))
        return P
    m = C.modelo(nombre, con_medida, **op)
    if medida:
        # La planta es la de los muros, sin contar macetas, toldos ni enredaderas
        w, d = medida
        m['planta'] = [-w / 2, w / 2, -d, .15]
        m['choque'] = [[-w / 2, w / 2, -d, .05, -.5, m['choque'][0][5]]]


for k, (w, p, l, g, t, cub, mc, hj, ar) in enumerate([
        (5.2, 1, 0, 'f_c4', 'lado', 'f_oxido', 'f_blanco', 2, 'bajo'), (5.6, 2, 3, None, 'lado', 'f_teja', 'f_crema', 0, 'bajo'),
        (4.8, 1, 2, 'f_c0', 'plano', '', 'f_verde', 1, 'recto'), (6.4, 2, 1, 'f_c3', 'frente', 'f_pizarra', 'f_blanco', 3, 'bajo'),
        (5.4, 2, 4, 'f_c9', 'plano', '', 'f_crema', 2, 'bajo'), (7., 1, 7, 'f_c7', 'lado', 'f_m1', 'f_blanco', 5, 'bajo'),
        (5., 2, 10, 'f_c4', 'agua', 'f_oxido', 'f_verde', 0, 'recto'), (6., 1, 5, 'f_c10', 'frente', 'f_oxido', 'f_crema', 5, 'bajo'),
        (5.8, 2, 6, 'f_c2', 'lado', 'f_teja', 'f_rojo', 1, 'recto'), (4.6, 2, 0, None, 'frente', 'f_teja', 'f_crema', 4, 'bajo'),
        (6.8, 2, 11, 'f_c8', 'plano', '', 'f_blanco', 6, 'bajo'), (5.5, 1, 3, 'f_c8', 'agua', 'f_m7', 'f_azul', 2, 'bajo'),
        (6.2, 2, 12, 'f_c3', 'agua', 'f_m1', 'f_blanco', 1, 'bajo'), (5.1, 1, 8, 'f_c5', 'lado', 'f_pizarra', 'f_verde', 0, 'recto'),
        (7.4, 2, 7, None, 'lado', 'f_oxido', 'f_crema', 3, 'recto'), (5.3, 2, 13, 'f_c7', 'plano', '', 'f_crema', 5, 'recto')]):
    alta(f'casita_{k}', lambda k=k, w=w, p=p, l=l, g=g, t=t, cub=cub, mc=mc, hj=hj, ar=ar: casita(200 + k * 3, w, p, l, g, t, cub, mc, hj, ar), grupo='casita')

for k, a in enumerate([
        (15.6, 20., 3, 6.2, 0, 'f_verde', 'f_zinc', 'medio', None, 0, False), (21., 22., 4, 6.8, 1, 'f_acero', 'f_oxido', 'bajo', 1, 1, True),
        (26.5, 24., 5, 7., 3, 'f_crema', 'f_zinc', 'medio', 2, 3, False), (11.2, 17., 2, 5.8, 2, 'f_azul', 'f_m1', 'recto', 0, 2, True),
        (18.6, 19., 3, 7.4, 10, 'f_verde', 'f_patina', 'recto', 0, 0, False), (23., 18., 5, 5.6, 8, 'f_acero', 'f_zinc', 'bajo', 3, 4, True),
        (16.8, 24., 3, 6.6, 9, 'f_blanco', 'f_oxido', 'bajo', 2, 5, True)]):
    alta(f'sierra_{k}', lambda k=k, a=a: sierra(300 + k * 7, *a[:4], l=a[4], marco=a[5], cubre=a[6], arco=a[7], puerta=a[8], hoja=a[9], invierte=a[10], banda=['f_conc', 'f_l6', 'f_l5'][k % 3]), grupo='sierra')

for k, a in enumerate([
        (11.5, 17., 5.6, 1, 'escalon', 'f_acero', 'f_oxido', 1, True), (13.6, 21., 6.2, 0, 'curva', 'f_verde', 'f_zinc', 0, True),
        (17.5, 22., 6.8, 2, 'chato', 'f_crema', 'f_m2', 2, True), (10.2, 15., 5.2, 6, 'curva', 'f_rojo', 'f_oxido', 3, False),
        (12.4, 18., 7.2, 12, 'chato', 'f_acero', 'f_zinc', 5, False), (19.5, 20., 6., 3, 'escalon', 'f_azul', 'f_oxido', 4, True),
        (14.4, 16., 5.4, 7, 'curva', 'f_blanco', 'f_teja', 6, False)]):
    alta(f'bodega_{k}', lambda k=k, a=a: bodega(400 + k * 11, *a), grupo='bodega')

for k, a in enumerate([
        (15.5, 14., 4, 0, 'f_acero', 'recto', 'cafe', 'jardin', False, 'f_conc', ('T3', 'T2')), (12., 13., 3, 4, 'f_verde', 'bajo', 'cafe', 'tanque', True, 'f_l6', ('T1', 'T2')),
        (19.4, 15., 3, 1, 'f_crema', 'bajo', 'taller', 'vidrio', False, 'f_conc', ('T5', 'T2')), (11.2, 14., 5, 3, 'f_acero', 'recto', 'taller', 'jardin', True, 'f_l5', ('T4', 'T2')),
        (16.4, 13., 4, 10, 'f_acero', 'recto', 'cafe', 'vidrio', True, 'f_l5', ('T4', 'T3')), (23., 15., 2, 8, 'f_azul', 'bajo', 'cafe', 'jardin', False, 'f_sillar', ('T5', 'T2')),
        (13.4, 14., 4, 5, 'f_crema', 'recto', 'cafe', 'jardin', False, 'f_l6', ('T6', 'T2')), (15., 12., 3, 9, 'f_rojo', 'bajo', 'taller', 'tanque', True, 'f_conc', ('T3', 'T2'))]):
    alta(f'loft_{k}', lambda k=k, a=a: loft(500 + k * 13, *a), grupo='loft')

for k, a in enumerate([
        (9.2, 10., 4.4, 'f_c1', 'f_m1', 0, 'recto', 3), (13., 12., 4.8, 'f_c0', 'f_oxido', 2, 'recto', 1), (8., 9., 4.3, 'f_c7', 'f_m1', 4, 'arco', 0),
        (11.6, 11., 5., 'f_c3', 'f_m7', 5, 'pico', 2), (16., 12., 4.6, 'f_c9', 'f_oxido', 1, 'recto', 5), (8.8, 10., 4.6, 'f_c4', 'f_zinc', 6, 'pico', 7), (12.2, 10., 4.4, 'f_c10', 'f_m1', 3, 'arco', 4)]):
    alta(f'taller_{k}', lambda k=k, a=a: taller(600 + k * 5, *a), grupo='taller')

for k, a in enumerate([
        (7.6, 'f_c2', 'f_c9', ('T3', 'T2'), 1, 'plano', 'f_verde'), (6.4, 'f_c0', 'f_c7', ('T1', 'T2'), 0, 'f_teja', 'f_rojo'), (9.4, 'f_c1', 'f_c3', ('T5', 'T2'), 1, 'f_oxido', 'f_blanco'),
        (6.8, 'f_c6', 'f_c4', ('T4', 'T1'), 1, 'plano', 'f_azul'), (8.6, 'f_c3', 'f_c2', ('T6', 'T2'), 0, 'plano', 'f_verde'), (7.2, 'f_c5', 'f_c10', ('T3', 'T4'), 1, 'f_teja', 'f_crema')]):
    alta(f'fonda_{k}', lambda k=k, a=a: fonda(700 + k * 5, *a), grupo='fonda')

for k, a in enumerate([
        (5.6, 3, 1, 2, 'f_blanco', 'agua', 'f_oxido', 1, .5), (7., 2, 0, 2, 'f_crema', 'frente', 'f_zinc', 0, .0), (6.2, 5, 2, 2, 'f_blanco', 'agua', 'f_m1', 2, .7),
        (5.2, 4, 3, 3, 'f_verde', 'agua', 'f_oxido', 3, .35), (7.6, 0, 8, 2, 'f_crema', 'lado', 'f_m6', 4, .6), (6.6, 6, 5, 2, 'f_rojo', 'frente', 'f_oxido', 1, .5), (5.8, 7, 6, 3, 'f_blanco', 'lado', 'f_zinc', 0, .3)]):
    alta(f'lamina_{k}', lambda k=k, a=a: lamina(800 + k * 7, *a), grupo='lamina')

for k, a in enumerate([(14., 3, 2, 'f_verde', 'f_teja', 3), (10.6, 3, 0, 'f_azul', 'f_oxido', 0), (17.4, 2, 7, 'f_rojo', 'f_teja', 8), (12.2, 4, 4, 'f_acero', 'f_oxido', 1)]):
    alta(f'vecindad_{k}', lambda k=k, a=a: vecindad(900 + k * 9, *a), grupo='vecindad')

for k, a in enumerate([
        (13., 12., 2, 0, 'f_verde', 'f_verde', 'torre', 1, 'f_patina', ('T3', 'T2')), (13., 12., 2, 3, 'f_crema', 'f_rojo', 'torre', -1, 'f_oxido', ('T1', 'T2')),
        (12., 13., 3, 6, 'f_acero', 'f_acero', 'jardin', 1, '', ('T5', 'T2')), (12., 11., 3, 13, 'f_acero', 'f_azul', 'tanque', -1, '', None),
        (14., 12., 1, 8, 'f_verde', 'f_ama', 'jardin', -1, '', ('T4', 'T2')), (11.5, 12., 2, 5, 'f_crema', 'f_verde', 'tanque', 1, '', ('T6', 'T2'))]):
    alta(f'esquina_{"d" if a[7] > 0 else "i"}{k}', lambda k=k, a=a: esquina(1000 + k * 9, *a), grupo='esquina')

# Lo que se cuela de otros barrios
for letra, w, s in (('a', 5.4, 41), ('a', 6.2, 44), ('a', 5.8, 52), ('n', 10.5, 61), ('n', 12.5, 66), ('p', 11., 71), ('m', 7.5, 81), ('n', 9.5, 77)):
    C.casa(letra, w, s, grupo='otra')

U = dict(grupo='unico')
alta('chimenea_abuela', lambda: chimenea(1, 74., 3.5, 2.05, 0, 4), **U)
alta('chimenea_b', lambda: chimenea(2, 52., 2.7, 1.6, 1, 3), **U)
alta('chimenea_c', lambda: chimenea(3, 41., 2.2, 1.35, 8, 2, False), **U)
alta('chimenea_d', lambda: chimenea(4, 33., 1.9, 1.3, 5, 1, True, False), **U)
alta('chimenea_e', lambda: chimenea(5, 46., 2.4, 1.4, 3, 5, False), **U)
alta('horno', horno, choque=[(-5.5, 5.5, -5.5, 5.5, 0, 34), (-39.5, -10, -13, -6, 0, 24), (-11.6, 11.6, 6, 17.2, 0, 12), (30.9, 36.1, -3.7, 2.3, 0, 3.5), (-3, 3, -18.6, -12.5, 0, 18), (20, 24, -4, 2, 0, 12)], cimiento=None, **U)
alta('rotonda', rotonda, choque='malla', cimiento=None, **U)
alta('tornamesa', tornamesa, choque=[(-9.3, 9.3, -1.9, 1.9, -.5, .5)], cimiento=None, **U)
alta('locomotora', locomotora, cimiento=None, **U)
for n, t, m, s in (('vagon_rojo', 'cubierto', 'f_m5', 1), ('vagon_verde', 'cubierto', 'f_m2', 2), ('vagon_crema', 'cubierto', 'f_m4', 3), ('gondola_a', 'gondola', 'f_oxl', 4), ('gondola_b', 'gondola', 'f_tubo2', 5),
                   ('gondola_c', 'gondola', 'f_rojo', 6), ('cisterna_a', 'cisterna', 'f_oxl', 7), ('cisterna_b', 'cisterna', 'f_tubo3', 8), ('plano', 'plano', '', 9), ('coche_fonda', 'coche', '', 10)):
    alta(n, lambda t=t, m=m, s=s: vagon(t, m, s), choque=[(-4.4, 4.4, -1.35, 1.35, -.5, 3.6)], cimiento=None, **U)
alta('torre_agua', torre_agua, choque='malla', cimiento=None, **U)
alta('gasometro', gasometro, choque='malla', cimiento=None, **U)
alta('mercado', mercado, choque='malla', cimiento=None, **U)
alta('puente_tubos', puente_tubos, choque='malla', cimiento=None, **U)
alta('paso_tubos', paso_tubos, choque='malla', cimiento=None, **U)
alta('grua', grua, choque='malla', cimiento=None, **U)
for k, (h, R, l) in enumerate([(18., 5.2, 0), (14.5, 4.4, 2), (16., 4.6, 7)]):
    alta(f'botella_{k}', lambda k=k, h=h, R=R, l=l: botella(20 + k, h, R, l), **U)
alta('capilla', capilla, **U)
alta('fuente_cazo', fuente_cazo, cimiento=None, **U)
alta('caseta', caseta, **U)
for k, (R, L, m) in enumerate([(1.7, 8., 'f_oxl'), (1.3, 6.4, 'f_tubo2'), (2., 9., 'f_tubo3'), (1.4, 7., 'f_cobre')]):
    alta(f'tanque_{k}', lambda k=k, R=R, L=L, m=m: tanque(R, L, m, k), cimiento=None, **U)
alta('silos', silos, choque=[(-8.2, 8.2, -2.6, 2.6, 0, 17)], cimiento=None, **U)
for k, L in enumerate((14., 20., 26.)):
    alta(f'tuberia_{k}', lambda k=k, L=L: tuberia(L, k + 1), cimiento=None, **U)
for t, n in (('carbon', 2), ('escoria', 3), ('lingotes', 4), ('tubos', 3), ('tambos', 6), ('cajas', 5), ('ruedas', 2), ('durmientes', 3)):
    for k in range(n):
        alta(f'{t}_{k}', lambda t=t, k=k: monton(t, 40 + k * 3 + len(t)), cimiento=None, **U)
for k in range(8):
    alta(f'farol_{k}', lambda k=k: farol(k), cimiento=None, choque=[(-.15, .15, -.15, .15, 0, 4.5)], **U)
for k in range(2):
    alta(f'portada_{k}', lambda k=k: portada(k, ['f_l0', 'f_l7'][k], [8., 7.][k]), choque='malla', cimiento=None, **U)
for k, (L, t) in enumerate([(12.4, 'ropa'), (11.6, 'banderas'), (12.4, 'focos'), (14.6, 'banderas'), (14.6, 'focos'), (11.6, 'ropa')]):
    alta(f'cruza_{k}', lambda k=k, L=L, t=t: cruza(60 + k, L, t), choque=None, cimiento=None, **U)
for k in range(26):
    alta(f'puesto_{k}', lambda k=k: puesto(70 + k, 2.2 + .14 * (k % 6)), cimiento=None, **U)
for k in range(16):
    alta(f'mesa_{k}', lambda k=k: ds.mesa(random.Random(90 + k), k % 4 != 3), cimiento=None, choque=[(-.4, .4, -.4, .4, 0, .8)], **U)
for k in range(9):
    alta(f'maceton_{k}', lambda k=k: maceton(k), cimiento=None, **U)
for k in range(6):
    alta(f'banca_{k}', lambda k=k: banca(k), cimiento=None, **U)
alta('senal', senal, cimiento=None, choque=[(-.2, .2, -.2, .2, 0, 6)], **U)
alta('tope', tope, cimiento=None, **U)
C.guarda()
