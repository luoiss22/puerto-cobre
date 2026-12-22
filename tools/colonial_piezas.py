"""Piezas con las que tools/build_colonial.py arma cada edificio: muros con vanos hundidos, marcos,
carpintería, herrería, balcones, cornisas, pretiles y techos.

Metros, Z arriba, la fachada mira a -Y. Cada cara guarda su material por nombre, sus coordenadas en
metros (UV) y dos datos de desgaste (UV2): mancha de escurrimiento y tono de pintura + sombra.
Con det=1 las mismas funciones hacen la versión lejana, de pocas caras.
"""
import math
from mathutils import Vector

TAU = math.tau


class Malla:
    def __init__(s, det=0):
        s.det = det
        s.caras = []  # (puntos, material, uv, uv2, normales)
        s.solidos = []  # (polígono, z0, z1)
        s.puertas = []  # (x, y, nx, ny, ancho) de lo que se abre a la calle
        s.tono = 0

    def cara(s, P, mat, ref=None, man=None, ao=None, nor=None, uv=None):
        P = [Vector(p) for p in P]
        n = Vector((0, 0, 0))
        for i, a in enumerate(P):
            b = P[(i + 1) % len(P)]
            n += a.cross(b)
        if n.length < 1e-7:
            return
        # det=2 es la silueta: muros, techos y huecos, sin nada que mida menos de un metro cuadrado
        if s.det == 2 and (n.length < 1.5 or mat in ("hierro", "luz", "hoja", "barro", "lona", "mamposteria") and n.length < 9):
            return
        n.normalize()
        if ref is not None and n.dot(Vector(ref)) < 0:
            P.reverse()
            n = -n
            man = man[::-1] if man else man
            ao = ao[::-1] if ao else ao
            nor = nor[::-1] if nor else nor
            uv = uv[::-1] if uv else uv
        if uv is None:
            if abs(n.z) > .94:
                uv = [(p.x, p.y) for p in P]
            else:
                t = Vector((-n.y, n.x, 0)).normalized()
                b = n.cross(t)
                uv = [(p.dot(t), p.dot(b)) for p in P]
        man = man or [0.] * len(P)
        ao = ao or [1.] * len(P)
        s.caras.append((P, mat, uv, [(min(max(m, 0), 1), s.tono + .05 + .9 * min(max(a, 0), 1)) for m, a in zip(man, ao)], nor))

    # ---------------------------------------------------------- cuerpos sueltos
    def caja(s, f, c, t, mat, b=0., sin=(), ao=None):
        """Caja de tamaño t centrada en c, en el marco f(u, o, z). `sin` quita caras: 'atras', 'abajo'..."""
        (cu, co, cz), (u, o, z) = c, (q / 2 for q in t)
        q = lambda a, d, e: f(cu + a, co + d, cz + e)
        o0 = Vector(f(0, 0, 0))
        eje = [Vector(f(1, 0, 0)) - o0, Vector(f(0, 1, 0)) - o0, Vector(f(0, 0, 1)) - o0]
        b = 0. if s.det else min(b, u * .45, o * .45, z * .45)
        lados = {'frente': (1, 1), 'atras': (1, -1), 'der': (0, 1), 'izq': (0, -1), 'arriba': (2, 1), 'abajo': (2, -1)}
        for nom, (k, sg) in lados.items():
            if nom in sin:
                continue
            if k == 1:
                P = [q(-u + b, sg * o, -z + b), q(u - b, sg * o, -z + b), q(u - b, sg * o, z - b), q(-u + b, sg * o, z - b)]
            elif k == 0:
                P = [q(sg * u, -o + b, -z + b), q(sg * u, o - b, -z + b), q(sg * u, o - b, z - b), q(sg * u, -o + b, z - b)]
            else:
                P = [q(-u + b, -o + b, sg * z), q(u - b, -o + b, sg * z), q(u - b, o - b, sg * z), q(-u + b, o - b, sg * z)]
            s.cara(P, mat, eje[k] * sg, ao=ao)
        if b <= 0:
            return
        # Aristas del frente y de arriba, que son las que se ven
        for sg in (-1, 1):
            if ('der' if sg > 0 else 'izq') not in sin:
                s.cara([q(sg * (u - b), o, -z + b), q(sg * u, o - b, -z + b), q(sg * u, o - b, z - b), q(sg * (u - b), o, z - b)], mat, eje[1] + eje[0] * sg)
                if 'arriba' not in sin:
                    s.cara([q(sg * u, -o + b, z - b), q(sg * u, o - b, z - b), q(sg * (u - b), o - b, z), q(sg * (u - b), -o + b, z)], mat, eje[2] + eje[0] * sg)
                    s.cara([q(sg * (u - b), o, z - b), q(sg * u, o - b, z - b), q(sg * (u - b), o - b, z)], mat, eje[0] * sg + eje[1] + eje[2])
            if ('arriba' if sg > 0 else 'abajo') not in sin:
                s.cara([q(-u + b, o, sg * (z - b)), q(u - b, o, sg * (z - b)), q(u - b, o - b, sg * z), q(-u + b, o - b, sg * z)], mat, eje[1] + eje[2] * sg)

    def barra(s, a, b, r, mat='hierro', n=4, giro=0.):
        if s.det == 2:
            return
        a, b = Vector(a), Vector(b)
        d = (b - a).normalized()
        x = d.cross(Vector((0, 0, 1)) if abs(d.z) < .9 else Vector((0, 1, 0))).normalized()
        y = d.cross(x)
        an = [(x * math.cos(TAU * (k + .5) / n + giro) + y * math.sin(TAU * (k + .5) / n + giro)) for k in range(n)]
        for k in range(n):
            p, q = an[k], an[(k + 1) % n]
            s.cara([a + p * r, a + q * r, b + q * r, b + p * r], mat, p + q)

    def torno(s, c, perf, n, mat, a0=0., a1=TAU):
        """Pieza torneada: perf = [(radio, z)] de abajo hacia arriba."""
        c = Vector(c)
        if s.det == 2 and max(r for r, _ in perf) < .8:
            return
        n = max(4, n // 3) if s.det else n
        cerrado = abs(a1 - a0 - TAU) < 1e-6
        ang = [a0 + (a1 - a0) * k / n for k in range(n + 1)]
        nz = []
        for j in range(len(perf) - 1):
            (r0, z0), (r1, z1) = perf[j], perf[j + 1]
            l = math.hypot(r1 - r0, z1 - z0) or 1
            nz.append(((z1 - z0) / l, (r0 - r1) / l))
        for j in range(len(perf) - 1):
            (r0, z0), (r1, z1) = perf[j], perf[j + 1]
            for k in range(n):
                p, q = ang[k], ang[k + 1]
                P = [c + Vector((r * math.cos(t), r * math.sin(t), z)) for r, z, t in ((r0, z0, p), (r0, z0, q), (r1, z1, q), (r1, z1, p))]
                N = [Vector((nz[j][0] * math.cos(t), nz[j][0] * math.sin(t), nz[j][1])) for t in (p, q, q, p)]
                if r0 < 1e-5:
                    P, N = P[1:], N[1:]
                elif r1 < 1e-5:
                    P, N = P[:3], N[:3]
                m = (p + q) / 2
                s.cara(P, mat, (nz[j][0] * math.cos(m), nz[j][0] * math.sin(m), nz[j][1]), nor=N)
        return cerrado

    def tapa(s, poly, z, mat, arriba=True, ao=None):
        s.cara([(x, y, z) for x, y in poly], mat, (0, 0, 1 if arriba else -1), ao=ao)


# --------------------------------------------------------------------- planta
def lado(a, b):
    d = Vector((b[0] - a[0], b[1] - a[1]))
    l = d.length
    return d / l, Vector((d.y, -d.x)) / l, l


class Muro:
    """Un lado de la planta visto de frente: u a la derecha, o hacia afuera, z arriba."""
    def __init__(s, a, b):
        s.a = Vector((a[0], a[1]))
        s.b = Vector((b[0], b[1]))
        s.d, s.n, s.l = lado(a, b)
        s.n3 = Vector((s.n.x, s.n.y, 0))
        s.d3 = Vector((s.d.x, s.d.y, 0))

    def p(s, u, o, z):
        q = s.a + s.d * u + s.n * o
        return Vector((q.x, q.y, z))


def _ingletes(C, izquierda=True, cerrado=False):
    """Para cada punto de una línea, hacia dónde se corre al separarse una unidad."""
    C = [Vector(c) for c in C]
    k = len(C)
    seg = []
    for i in range(k if cerrado else k - 1):
        d = (C[(i + 1) % k] - C[i]).normalized()
        seg.append(Vector((-d.y, d.x)) if izquierda else Vector((d.y, -d.x)))
    sal = []
    for i in range(k):
        a = seg[i - 1] if (i > 0 or cerrado) else seg[0]
        b = seg[i] if i < len(seg) else seg[-1]
        den = 1 + a.dot(b)
        sal.append((a + b) / den if den > .2 else b)
    return C, seg, sal


def moldura(M, camino, z, perf, mat, cerrado=False, tapas=True, man=0., mats=None):
    """Barre un perfil [(salida, alto)] siguiendo la planta. El perfil va de abajo hacia afuera y arriba."""
    C, seg, sal = _ingletes(camino, False, cerrado)
    k = len(C)
    for i, n in enumerate(seg):
        a, b = C[i], C[(i + 1) % k]
        ma, mb = sal[i], sal[(i + 1) % k]
        for j in range(len(perf) - 1):
            (o0, z0), (o1, z1) = perf[j], perf[j + 1]
            P = [(a + ma * o0, z0), (b + mb * o0, z0), (b + mb * o1, z1), (a + ma * o1, z1)]
            dz, do = z1 - z0, o1 - o0
            som = .62 if do > 0 and dz < do else 1.
            M.cara([(q.x, q.y, z + h) for q, h in P], mats[j] if mats else mat, (n.x * dz, n.y * dz, -do), man=[man] * 4, ao=[som] * 4)
    if tapas and not cerrado:
        for i, m, n in ((0, sal[0], seg[0]), (k - 1, sal[-1], seg[-1])):
            d = Vector((-n.y, n.x)) * (-1 if i == 0 else 1)
            M.cara([(C[i].x + m.x * o, C[i].y + m.y * o, z + h) for o, h in perf], mat, (d.x, d.y, 0))


def filos(poly, r=.045):
    """Mata las esquinas salientes de la planta. Devuelve [(a, b, índice del lado o None)]."""
    k = len(poly)
    P = [Vector(p) for p in poly]
    ini, fin = {}, {}
    chaf = []
    for i in range(k):
        a, b, c = P[i - 1], P[i], P[(i + 1) % k]
        d0, d1 = (b - a).normalized(), (c - b).normalized()
        giro = d0.x * d1.y - d0.y * d1.x
        if giro > .3 and r > 0:
            p, q = b - d0 * r, b + d1 * r
            chaf.append((i, p, q))
        else:
            p = q = b
        fin[(i - 1) % k] = p
        ini[i] = q
    lados = [(ini[i], fin[i], i) for i in range(k)]
    return lados, [(p, q) for _, p, q in chaf]


# --------------------------------------------------------------------- vanos
class V(dict):
    """Vano: u (centro), w, z (base), h, arco ('', 'medio', 'rebajado'), t (tipo de hoja), marco, y extras."""
    __getattr__ = dict.get


def contorno(v, n=8):
    a, b, z0, z1 = v.u - v.w / 2, v.u + v.w / 2, v.z, v.z + v.h
    if v.arco == 'medio':
        r = v.w / 2
        pts = [(v.u - r * math.cos(math.pi * k / n), z1 - r + r * math.sin(math.pi * k / n)) for k in range(n + 1)]
    elif v.arco == 'rebajado':
        f = v.w * .17
        R = (v.w ** 2 / 4 + f * f) / (2 * f)
        t = math.asin(v.w / 2 / R)
        n = max(3, n // 2 + 1)
        pts = [(v.u + R * math.sin(-t + 2 * t * k / n), z1 - R + R * math.cos(-t + 2 * t * k / n)) for k in range(n + 1)]
    else:
        pts = [(a, z1), (b, z1)]
    return [(a, z0)] + pts + [(b, z0)]


def barre_vano(M, mu, C, perf, mats, extremos=False):
    """Barre [(separación, salida)] alrededor del vano: derrame, filo y jamba en una sola pasada."""
    C, seg, sal = _ingletes(C, True)
    for i, n in enumerate(seg):
        for j in range(len(perf) - 1):
            (w0, o0), (w1, o1) = perf[j], perf[j + 1]
            dw, do = w1 - w0, o1 - o0
            P = []
            for c, m, w, o in ((C[i], sal[i], w0, o0), (C[i + 1], sal[i + 1], w0, o0), (C[i + 1], sal[i + 1], w1, o1), (C[i], sal[i], w1, o1)):
                q = c + m * w
                P.append(mu.p(q.x, o, q.y))
            ref = (mu.d3 * n.x + Vector((0, 0, n.y))) * -do + mu.n3 * dw
            som = .55 if (dw == 0 and do > .1 and n.y > .3) else (.8 if dw == 0 and do > .1 else 1.)
            M.cara(P, mats[j], ref, ao=[som * .7, som * .7, som, som] if dw == 0 and do > .1 else None)
    if extremos:
        for c, sg in ((C[0], -1), (C[-1], 1)):
            m = Vector((sg, 0))
            M.cara([mu.p(c.x + m.x * w, o, c.y) for w, o in perf], mats[-1], (0, 0, -1))


def pared(M, mu, z0, z1, vanos, mat, u0=0., u1=None, alero=.55):
    """Muro entre z0 y z1 con los huecos de `vanos`. Reparte la sombra del remate y los escurrimientos."""
    u1 = mu.l if u1 is None else u1
    vanos = sorted((v for v in vanos if v.u), key=lambda v: v.u)
    filas = [z0, z1 - alero, z1] if (z1 - z0 > 1.6 and not M.det) else [z0, z1]

    def paño(a, b, abajo, arriba, m0=0., m1=0., s1=1.):
        if b - a < 1e-4 or arriba - abajo < 1e-4:
            return
        M.cara([mu.p(a, 0, abajo), mu.p(b, 0, abajo), mu.p(b, 0, arriba), mu.p(a, 0, arriba)], mat, mu.n3, man=[m0, m0, m1, m1], ao=[1, 1, s1, s1])

    def macizo(a, b, desde, hasta):
        for lo, hi in zip(filas, filas[1:]):
            p, q = max(lo, desde), min(hi, hasta)
            if q > p + 1e-4:
                f = lambda z: max(0., (z - filas[-2]) / max(.01, z1 - filas[-2])) if len(filas) > 2 else 0.
                paño(a, b, p, q, f(p) * .75, f(q) * .75, 1 - .38 * f(q))

    x = u0
    for v in vanos:
        C = contorno(v, 4 if M.det else 8)
        g = 0. if v.marco and v.marco != 'plano' else .03
        if g and not M.det:
            C0, _, sal = _ingletes(C, True)
            C = [(c.x + m.x * g, c.y + (m.y * g if 0 < i < len(C0) - 1 else 0)) for i, (c, m) in enumerate(zip(C0, sal))]
        a, b = C[0][0], C[-1][0]
        macizo(x, a, z0, z1)
        if v.z > z0 + .02:
            # Bajo la repisa: la mancha arranca oscura y se pierde hacia abajo
            medio = max(z0, v.z - 1.25)
            macizo(a, b, z0, medio) if medio > z0 else None
            paño(a, b, medio, v.z, 0., .9 if not v.sin_repisa else .4, .8)
        T = C[1:-1]
        for p, q in zip(T, T[1:]):
            zt = z1
            M.cara([mu.p(p[0], 0, p[1]), mu.p(q[0], 0, q[1]), mu.p(q[0], 0, zt), mu.p(p[0], 0, zt)], mat, mu.n3, man=[.1, .1, .6, .6], ao=[1, 1, .7, .7])
        x = b
    macizo(x, u1, z0, z1)


# --------------------------------------------------------------------- carpintería
def tablero(M, f, a, b, z0, z1, o, mat, g=.03):
    """Hoja entablerada: fondo, largueros, peinazos y tableros realzados."""
    M.cara([f(a, o, z0), f(b, o, z0), f(b, o, z1), f(a, o, z1)], mat, f(0, 1, 0) - f(0, 0, 0), ao=[.8] * 4)
    if M.det:
        return
    w = b - a
    t = min(.11, w * .16)
    alto = z1 - z0
    n = max(2, round(alto / .8))
    zs = [z0] + [z0 + alto * (k / n) ** .9 for k in range(1, n)] + [z1]
    for c in (a + t / 2, b - t / 2):
        M.caja(f, (c, o + g / 2, (z0 + z1) / 2), (t, g, alto), mat, 0, ('atras', 'arriba', 'abajo'))
    for k, z in enumerate(zs):
        h = .16 if k == 0 else .1
        zc = z + h / 2 if k == 0 else (z - h / 2 if k == n else z)
        M.caja(f, ((a + b) / 2, o + g / 2, zc), (w - 2 * t, g, h), mat, 0, ('atras', 'der', 'izq'))
    for lo, hi in zip(zs, zs[1:]):
        lo, hi = lo + .15, hi - .11
        if hi - lo > .12:
            M.caja(f, ((a + b) / 2, o + g * .4, (lo + hi) / 2), (w - 2 * t - .09, g * .8, hi - lo), mat, .02, ('atras',))


def vidriera(M, f, a, b, z0, z1, o, mat, nu=2, nz=4, g=.03):
    M.cara([f(a, o, z0), f(b, o, z0), f(b, o, z1), f(a, o, z1)], 'vidrio', f(0, 1, 0) - f(0, 0, 0))
    t = .07
    if M.det:
        return
    for c in (a + t / 2, b - t / 2):
        M.caja(f, (c, o + g / 2, (z0 + z1) / 2), (t, g, z1 - z0), mat, 0, ('atras', 'arriba', 'abajo'))
    for c in (z0 + t / 2, z1 - t / 2):
        M.caja(f, ((a + b) / 2, o + g / 2, c), (b - a - 2 * t, g, t), mat, 0, ('atras', 'der', 'izq'))
    for k in range(1, nu):
        M.caja(f, (a + (b - a) * k / nu, o + g * .35, (z0 + z1) / 2), (.026, g * .7, z1 - z0 - 2 * t), mat, 0, ('atras', 'arriba', 'abajo'))
    for k in range(1, nz):
        M.caja(f, ((a + b) / 2, o + g * .35, z0 + (z1 - z0) * k / nz), (b - a - 2 * t, g * .7, .026), mat, 0, ('atras', 'der', 'izq'))


def persiana(M, f, a, b, z0, z1, o, mat, g=.045):
    """Hoja de persiana con tablillas inclinadas."""
    if M.det:
        M.cara([f(a, o + g, z0), f(b, o + g, z0), f(b, o + g, z1), f(a, o + g, z1)], mat, f(0, 1, 0) - f(0, 0, 0), ao=[.72] * 4)
        return
    t = .065
    eje = f(0, 1, 0) - f(0, 0, 0)
    M.cara([f(a, o, z0), f(b, o, z0), f(b, o, z1), f(a, o, z1)], mat, eje, ao=[.35] * 4)
    M.cara([f(a, o, z0), f(b, o, z0), f(b, o, z1), f(a, o, z1)], mat, -eje, ao=[.6] * 4)
    for c in (a + t / 2, b - t / 2):
        M.caja(f, (c, o + g / 2, (z0 + z1) / 2), (t, g, z1 - z0), mat, 0, ('atras', 'arriba', 'abajo'))
    zm = z0 + (z1 - z0) * .42
    for c in (z0 + .05, zm, z1 - .04):
        M.caja(f, ((a + b) / 2, o + g / 2, c), (b - a - 2 * t, g, .09), mat, 0, ('atras', 'der', 'izq'))
    for lo, hi in ((z0 + .1, zm - .05), (zm + .05, z1 - .09)):
        n = max(3, round((hi - lo) / .085))
        for k in range(n):
            z = lo + (hi - lo) * k / n
            M.cara([f(a + t, o + g * .95, z), f(b - t, o + g * .95, z), f(b - t, o + g * .2, z + .07), f(a + t, o + g * .2, z + .07)], mat, eje + Vector((0, 0, .8)), ao=[1, 1, .6, .6])


def montante(M, mu, v, C, zs, o, mat):
    """Medio punto o rebajado sobre las hojas: vidrio con rayos de madera."""
    T = [c for c in C[1:-1] if c[1] >= zs - 1e-4]
    P = [mu.p(x, o, z) for x, z in T]
    if v.arco:
        M.cara(P if abs(T[0][1] - zs) < .02 else P + [mu.p(T[-1][0], o, zs), mu.p(T[0][0], o, zs)], 'vidrio', mu.n3)
    if M.det:
        return
    if v.arco == 'medio':
        for k in range(1, len(T) - 1, 2 if len(T) > 8 else 1):
            M.barra(mu.p(v.u, o + .015, zs), mu.p(T[k][0], o + .015, T[k][1]), .016, mat)
    if v.arco:
        barre_vano(M, mu, [(T[0][0], zs)] + T[(1 if abs(T[0][1] - zs) < .02 else 0):] + ([(T[-1][0], zs)] if abs(T[-1][1] - zs) > .02 else []), [(-.06, o), (-.06, o + .03), (0, o + .03)], [mat] * 2)


def hojas(M, mu, v, rnd):
    """Lo que cierra el vano, según v.t."""
    d = -(v.d or .24)
    a, b, z0, z1 = v.u - v.w / 2, v.u + v.w / 2, v.z, v.z + v.h
    C = contorno(v, 4 if M.det else 8)
    zs = C[1][1] if v.arco else z1
    f = mu.p
    t = v.t or 'puerta'
    mat = v.mat or 'madera'
    if v.arco:
        montante(M, mu, v, C, zs, d, mat)
        if not M.det:
            M.caja(f, (v.u, d + .03, zs), (v.w, .06, .1), mat, .01, ('atras', 'der', 'izq'))
    if t == 'negro':
        M.cara([f(x, d, z) for x, z in C], 'negro', mu.n3)
        return
    if t in ('porton', 'puerta', 'puerta_vidrio'):
        tope = zs
        if not v.arco and v.h > 2.9:
            tope = z1 - .62
            vidriera(M, f, a, b, tope, z1, d, mat, 4, 1)
        n = 2 if v.w > 1.05 else 1
        for k in range(n):
            p, q = a + v.w * k / n, a + v.w * (k + 1) / n
            if t == 'puerta_vidrio':
                zm = z0 + .75
                tablero(M, f, p, q, z0, zm, d, mat)
                vidriera(M, f, p, q, zm, tope, d, mat, 2, 3)
            else:
                tablero(M, f, p + .005, q - .005, z0, tope, d, mat)
        if t == 'porton' and not M.det:
            for k in range(2):
                for j in range(4):
                    for i in range(3):
                        M.caja(f, (a + v.w * (k + .5) / 2 + (i - 1) * v.w * .13, d + .045, z0 + .3 + j * .62), (.045, .03, .045), 'hierro', .012, ('atras',))
    elif t == 'zaguan':
        # Pasillo hondo con cancel de hierro: se ve la profundidad del muro y el patio al fondo
        h = 1.5
        fo = d - h
        M.cara([f(a, fo, z0), f(b, fo, z0), f(b, fo, z1), f(a, fo, z1)], 'negro', mu.n3)
        M.cara([f(a, d, z0), f(a, fo, z0), f(a, fo, z1), f(a, d, z1)], 'moldura', mu.d3, ao=[.6, .25, .2, .5])
        M.cara([f(b, d, z0), f(b, fo, z0), f(b, fo, z1), f(b, d, z1)], 'moldura', -mu.d3, ao=[.6, .25, .2, .5])
        M.cara([f(a, d, z1), f(b, d, z1), f(b, fo, z1), f(a, fo, z1)], 'moldura', (0, 0, -1), ao=[.4, .4, .2, .2])
        M.cara([f(a, 0, z0 + .01), f(b, 0, z0 + .01), f(b, fo, z0 + .01), f(a, fo, z0 + .01)], 'cantera', (0, 0, 1), ao=[.9, .9, .3, .3])
        reja_plana(M, mu, a, b, z0 + .04, z1 - .02, d - .25)
    elif t == 'balcon':
        # Puertas de vidrio y persianas abiertas contra el muro
        for k in range(2):
            p, q = a + v.w * k / 2, a + v.w * (k + 1) / 2
            tablero(M, f, p, q, z0, z0 + .55, d, mat)
            vidriera(M, f, p, q, z0 + .55, zs, d, mat, 2, 3)
        if v.persiana:
            w = v.w / 2
            sep = (v.jamba or .16) + .02
            for sg in (-1, 1):
                u = v.u + sg * (v.w / 2 + sep + w / 2)
                persiana(M, f, u - w / 2, u + w / 2, z0 + .02, zs, .05, mat)
    elif t == 'persiana':
        for k in range(2):
            persiana(M, f, a + v.w * k / 2, a + v.w * (k + 1) / 2, z0, zs, d + .03, mat)
    elif t == 'ventana':
        vidriera(M, f, a, v.u, z0, zs, d, mat, 2, 4)
        vidriera(M, f, v.u, b, z0, zs, d, mat, 2, 4)
    elif t == 'tapiado':
        M.cara([f(x, d + .1, z) for x, z in C], 'ladrillo', mu.n3, ao=[.75] * len(C))
    elif t == 'oculo':
        vidriera(M, f, a, b, z0, zs, d, mat, 2, 2)


def reja_plana(M, mu, a, b, z0, z1, o):
    f = mu.p
    paso = .12 if not M.det else .45
    n = max(3, round((b - a) / paso))
    r = .011 if not M.det else .016
    for k in range(n + 1):
        u = a + .02 + (b - a - .04) * k / n
        M.barra(f(u, o, z0), f(u, o, z1), r, n=4 if not M.det else 3)
    for z in (z0 + .12, z0 + (z1 - z0) * .36, z0 + (z1 - z0) * .8, z1 - .08):
        M.caja(f, ((a + b) / 2, o, z), (b - a, .012, .045), 'hierro', 0, ('der', 'izq'))


def reja(M, mu, v, sal=.2, mat='hierro'):
    """Reja volada con repisa moldurada y guardapolvo, como en las casas bajas de los puertos."""
    a, b, z0, z1 = v.u - v.w / 2 - .07, v.u + v.w / 2 + .07, v.z, v.z + v.h + .02
    f = mu.p
    hierro = mat == 'hierro'
    paso = (.115 if hierro else .13) * (1 if not M.det else 4.2)
    n = max(3, round((b - a) / paso))
    r = .011 if hierro else .022
    for k in range(n + 1):
        u = a + (b - a) * k / n
        M.barra(f(u, sal, z0), f(u, sal, z1), r * (1.5 if M.det else 1), mat, 4 if not M.det else 3)
    if not M.det:
        for u in (a, b):
            M.barra(f(u, sal * .5, z0), f(u, sal * .5, z1), r, mat)
    for z in ([z0 + .1, z0 + (z1 - z0) * .33, z0 + (z1 - z0) * .66, z1 - .1] if not M.det else [z0 + (z1 - z0) * .5]):
        t = .012 if hierro else .035
        M.caja(f, ((a + b) / 2, sal, z), (b - a + .02, t, .04 if hierro else .06), mat, 0)
        for u in (a, b):
            M.caja(f, (u, sal / 2, z), (t, sal, .04), mat, 0, ('atras', 'frente'))
    # Repisa: tres escalones que se recogen contra el muro
    m = v.piedra or 'moldura'
    for k, (h, s, e) in enumerate(((.09, sal + .09, .1), (.1, sal * .72, .02), (.14, sal * .4, -.08)) if not M.det else ((.16, sal + .09, .08),)):
        z = z0 - sum((.09, .1, .14)[:k]) - h / 2
        M.caja(f, ((a + b) / 2, s / 2, z), (b - a + 2 * e, s, h), m, .018, ('atras',))
    M.caja(f, ((a + b) / 2, sal / 2 + .05, z1 + .05), (b - a + .16, sal + .1, .1), m, .02, ('atras',))
    if v.tejadillo:
        tejadillo(M, mu, a - .12, b + .12, z1 + .1, sal + .22, .3)


def tejadillo(M, mu, a, b, z, sal, sube, canes=True):
    f = mu.p
    n = Vector(mu.n3) * sube + Vector((0, 0, sal))
    M.cara([f(a, sal, z), f(b, sal, z), f(b, 0, z + sube), f(a, 0, z + sube)], 'teja', n)
    M.cara([f(a, sal, z - .03), f(b, sal, z - .03), f(b, 0, z + sube - .05), f(a, 0, z + sube - .05)], 'madera_vieja', -n, ao=[.6, .6, .3, .3])
    for u, sg in ((a, -1), (b, 1)):
        M.cara([f(u, sal, z - .03), f(u, 0, z + sube - .05), f(u, 0, z + sube), f(u, sal, z)], 'madera_vieja', mu.d3 * sg)
    bocas_teja(M, f, a, b, sal, z, mu.n3)
    if canes and not M.det:
        k = max(2, round((b - a) / .7))
        for i in range(k + 1):
            u = a + .08 + (b - a - .16) * i / k
            M.barra(f(u, 0, z + sube - .1), f(u, sal - .06, z - .06), .04, 'madera_vieja')


def bocas_teja(M, f, a, b, o, z, n3):
    """Canales de la primera hilera de tejas: el borde ondulado del alero."""
    if M.det == 2:
        return
    if M.det:
        M.cara([f(a, o, z - .05), f(b, o, z - .05), f(b, o, z + .04), f(a, o, z + .04)], 'teja', n3)
        return
    k = max(2, round((b - a) / .235))
    w = (b - a) / k
    n = 4
    for i in range(k):
        c = a + w * (i + .5)
        ar = [(c - w * .47 * math.cos(math.pi * j / n), z - .035 + w * .5 * math.sin(math.pi * j / n)) for j in range(n + 1)]
        M.cara([f(x, o + .035, y) for x, y in ar], 'negro_teja', n3)
        for p, q in zip(ar, ar[1:]):
            M.cara([f(p[0], o + .04, p[1]), f(q[0], o + .04, q[1]), f(q[0], o - .3, q[1] + .1), f(p[0], o - .3, p[1] + .1)], 'teja', Vector((0, 0, 1)) + Vector(n3) * .2, uv=[(p[0], 0), (q[0], 0), (q[0], .34), (p[0], .34)])


def vano(M, mu, v, rnd):
    """Un vano completo: derrame, jamba, hojas, repisa y lo que lleve afuera."""
    d = -(v.d or .24)
    C = contorno(v, 4 if M.det else 8)
    m = v.marco or 'plano'
    muro = v.muro or 'muro'
    if v.t == 'arcada':
        d = -(v.d or .5)
    if m == 'plano':
        barre_vano(M, mu, C, [(0, d), (0, -.03), (.03, 0)] if not M.det else [(0, d), (0, 0)], [muro, muro])
    else:
        w = v.jamba or .16
        p = v.sale or .045
        if M.det:
            barre_vano(M, mu, C, [(0, d), (0, p), (w, p), (w, 0)], [m] * 3)
        else:
            barre_vano(M, mu, C, [(0, d), (0, p - .015), (.015, p), (w * .6, p), (w * .66, p - .02), (w - .012, p - .02), (w, p - .032), (w, 0)], [m] * 7)
    if v.t != 'arcada':
        hojas(M, mu, v, rnd)
    f = mu.p
    a, b = v.u - v.w / 2, v.u + v.w / 2
    z1 = v.z + v.h
    w = v.jamba or .16
    if v.repisa or (v.t in ('ventana', 'persiana') and v.z > .3 and not v.reja):
        M.caja(f, (v.u, .02, v.z - .055), (v.w + 2 * w + .1, .3, .11), 'moldura' if m == 'plano' else m, .02, ('atras',))
    if v.umbral and v.z < .01:
        c = mu.p(v.u, 0, 0)
        M.puertas.append([round(q, 3) for q in (c.x, c.y, mu.n.x, mu.n.y, v.w + 2 * w)])
    if v.umbral:
        M.caja(f, (v.u, .1, v.z - .07 + .0), (v.w + 2 * w + .1, .62, .16), 'cantera', .025, ('atras',))
    if v.cejilla:
        # Cornisa corta sobre el marco
        o = .16
        for h, s, z in ((.06, o * .6, z1 + w + .05), (.07, o, z1 + w + .11), (.03, o * 1.25, z1 + w + .16)) if not M.det else ((.14, o, z1 + w + .1),):
            M.caja(f, (v.u, s / 2, z), (v.w + 2 * w + s * 1.4, s, h), m if m != 'plano' else 'moldura', .012, ('atras',))
    if v.fronton and not M.det:
        z = z1 + w + .18
        L = v.w / 2 + w + .16
        P = [(-L, z), (L, z), (0, z + L * .42)]
        M.cara([f(v.u + x, .07, y) for x, y in P], muro, mu.n3)
        barre_vano(M, mu, [(v.u - L, z), (v.u, z + L * .42), (v.u + L, z)], [(-.09, .07), (-.09, .13), (0, .19), (.03, .19), (.03, 0)], ['moldura' if m == 'plano' else m] * 4)
    if v.clave:
        M.caja(f, (v.u, .05, z1 + w * .55), (.24, .13, w * 1.35), m if m != 'plano' else 'cantera', .02, ('atras',))
    if v.reja:
        reja(M, mu, v, .2, 'madera' if v.reja == 'madera' else 'hierro')
    if v.balcon:
        L = v.w / 2 + (v.vuelo or .42) + (.35 if v.persiana else 0)
        balcon(M, mu, v.u - L, v.u + L, v.z, .72)
    if v.toldo:
        toldo(M, mu, a - .35, b + .35, z1 + .3, 1.35, v.toldo)
    if v.farol:
        farol(M, mu, b + w + .3, z1 - .35)


# --------------------------------------------------------------------- balcones y herrería
def barandal(M, P, z, h=.95, aros=False):
    """Barandal de hierro sobre una línea de puntos en planta."""
    r = .009 if not M.det else .022
    P = [Vector(p) for p in P]
    for i in range(len(P) - 1):
        a, b = P[i], P[i + 1]
        l = (b - a).length
        if l < .05:
            continue
        n = max(1, round(l / (.115 if not M.det else .95)))
        d = (b - a) / l
        q = lambda u, zz: Vector((a.x + d.x * u, a.y + d.y * u, zz))
        f = lambda u, o, zz: Vector((a.x + d.x * u + d.y * o, a.y + d.y * u - d.x * o, zz))
        for k in range(n + (1 if i == len(P) - 2 else 0)):
            M.barra(q(l * k / n, z + .06), q(l * k / n, z + h), r, n=4 if not M.det else 3)
        M.caja(f, (l / 2, 0, z + h + .012), (l + .04, .05, .026), 'hierro', 0)
        if not M.det:
            M.caja(f, (l / 2, 0, z + .07), (l, .025, .014), 'hierro', 0)
            M.caja(f, (l / 2, 0, z + h - .17), (l, .02, .012), 'hierro', 0)
            if aros:
                for k in range(0, n, 2):
                    c = q(l * (k + .5) / n, z + h - .085)
                    for j in range(6):
                        t0, t1 = TAU * j / 6, TAU * (j + 1) / 6
                        M.barra(c + Vector((d.x * math.cos(t0), d.y * math.cos(t0), math.sin(t0))) * .055, c + Vector((d.x * math.cos(t1), d.y * math.cos(t1), math.sin(t1))) * .055, .007, n=3)


def mensula(M, mu, u, z, sal=.55, h=.42, w=.17, mat='cantera'):
    f = mu.p
    P = [(0, 0), (sal, 0), (sal, -h * .22), (sal * .82, -h * .34), (sal * .6, -h * .4), (sal * .42, -h * .62), (sal * .3, -h * .92), (0, -h)]
    if M.det:
        P = [(0, 0), (sal, 0), (sal, -h * .3), (0, -h)]
    for sg in (-1, 1):
        M.cara([f(u + sg * w / 2, o, z + y) for o, y in P], mat, mu.d3 * sg, ao=[.7] * len(P))
    for (o0, y0), (o1, y1) in zip(P[1:], P[2:]):
        M.cara([f(u - w / 2, o0, z + y0), f(u + w / 2, o0, z + y0), f(u + w / 2, o1, z + y1), f(u - w / 2, o1, z + y1)], mat, mu.n3 * (y0 - y1 + .01) + Vector((0, 0, -(o0 - o1) - .01)), ao=[.85] * 4)


def losa(M, P, z, mat='cantera', g=.17):
    """Losa de balcón con canto moldurado; P es la línea por fuera, de pared a pared."""
    perf = [(-.06, -g), (-.02, -g + .02), (-.02, -g + .06), (.03, -.05), (.03, -.012), (.018, 0), (-.05, 0)] if not M.det else [(-.05, -g), (.03, -.05), (.03, 0), (-.05, 0)]
    moldura(M, P, z, perf, mat, tapas=False)
    C, _, sal = _ingletes(P, False)
    Q = [(c.x - m.x * .05, c.y - m.y * .05) for c, m in zip(C, sal)]
    M.tapa(Q, z, mat)
    M.tapa([(c.x - m.x * .06, c.y - m.y * .06) for c, m in zip(C, sal)], z - g, mat, False, ao=[.5] * len(Q))


def balcon(M, mu, a, b, z, sal=.72, tipo='hierro', cada=1.5, aros=False):
    pl = lambda u, o: Vector(mu.p(u, o, 0)[:2])
    losa(M, [pl(a, -.02), pl(a, sal), pl(b, sal), pl(b, -.02)], z)
    barandal(M, [pl(a + .05, .0), pl(a + .05, sal - .05), pl(b - .05, sal - .05), pl(b - .05, .0)], z, aros=aros)
    k = max(1, round((b - a - .5) / (cada * (1 if not M.det else 2.6))))
    for i in range(k + 1):
        mensula(M, mu, a + .25 + (b - a - .5) * i / k, z - .17)


BALAUSTRE = [(.032, 0), (.032, .1), (.018, .14), (.036, .34), (.02, .5), (.032, .56), (.032, .74)]


def galeria(M, mu, a, b, z, alto, sal=1.15, techo=True, extremos=(True, True)):
    """Balcón corrido de madera con balaustres, pies derechos y tejadillo."""
    f = mu.p
    pl = lambda u, o: Vector(mu.p(u, o, 0)[:2])
    n = max(1, round((b - a) / .62))
    M.caja(f, ((a + b) / 2, sal / 2, z - .04), (b - a, sal, .07), 'madera_vieja', .0, ('atras',))
    M.caja(f, ((a + b) / 2, sal - .03, z - .1), (b - a + .04, .1, .2), 'madera', .015, ())
    if not M.det:
        for i in range(n + 1):
            u = a + .08 + (b - a - .16) * i / n
            M.caja(f, (u, sal / 2 + .06, z - .16), (.11, sal + .16, .15), 'madera', .015, ('atras', 'arriba'))
    k = max(1, round((b - a) / 1.9))
    for i in range(k + 1):
        u = a + .07 + (b - a - .14) * i / k
        M.caja(f, (u, sal - .08, z + (alto if techo else 1.) / 2), (.11, .11, alto if techo else 1.), 'madera', .018, ('arriba', 'abajo'))
        if techo and not M.det:
            M.caja(f, (u, sal - .08, z + alto - .2), (.42, .07, .1), 'madera', .02)
    tramos = [(pl(a + .07, sal - .08), pl(b - .07, sal - .08))]
    if extremos[0]:
        tramos.append((pl(a + .07, 0.), pl(a + .07, sal - .08)))
    if extremos[1]:
        tramos.append((pl(b - .07, 0.), pl(b - .07, sal - .08)))
    for p, q in tramos:
        l = (q - p).length
        d = (q - p) / l
        g = lambda u, o, zz, p=p, d=d: Vector((p.x + d.x * u + d.y * o, p.y + d.y * u - d.x * o, zz))
        M.caja(g, (l / 2, 0, z + .97), (l, .09, .07), 'madera', .012, ('der', 'izq'))
        M.caja(g, (l / 2, 0, z + .13), (l, .07, .06), 'madera', 0, ('der', 'izq'))
        m = max(2, round(l / (.17 if not M.det else .8)))
        for i in range(m):
            c = p + d * (l * (i + .5) / m)
            if M.det:
                M.barra((c.x, c.y, z + .16), (c.x, c.y, z + .94), .035, 'madera', 3)
            else:
                M.torno((c.x, c.y, z + .16), [BALAUSTRE[q_] for q_ in (0, 2, 3, 4, 6)] if l > 6 else BALAUSTRE, 5, 'madera')
    if techo:
        M.caja(f, ((a + b) / 2, sal - .08, z + alto + .05), (b - a, .12, .14), 'madera', .015)
        tejadillo(M, mu, a - .15, b + .15, z + alto + .14, sal + .22, .52)


def farol(M, mu, u, z):
    if M.det:
        return
    f = mu.p
    M.barra(f(u, 0, z + .3), f(u, .42, z + .3), .014)
    M.barra(f(u, 0, z + .02), f(u, .3, z + .28), .01)
    M.barra(f(u, .42, z + .3), f(u, .42, z + .2), .01)
    c = f(u, .42, z - .22)
    M.torno(c, [(.05, 0), (.105, .32)], 4, 'luz')
    M.torno(c + Vector((0, 0, .32)), [(.14, 0), (.05, .1), (.0, .16)], 4, 'hierro')
    M.torno(c - Vector((0, 0, .05)), [(.02, 0), (.065, .05)], 4, 'hierro')


def toldo(M, mu, a, b, z, sal, mat):
    f = mu.p
    n = mu.n3 * .55 + Vector((0, 0, 1.))
    k = 1 if M.det else 5
    for i in range(k):
        t0, t1 = i / k, (i + 1) / k
        g = lambda t: (sal * t, z - .55 * t - .06 * math.sin(math.pi * t))
        (o0, z0), (o1, z1) = g(t0), g(t1)
        M.cara([f(a, o0, z0), f(b, o0, z0), f(b, o1, z1), f(a, o1, z1)], mat, n)
        M.cara([f(a, o0, z0 - .01), f(b, o0, z0 - .01), f(b, o1, z1 - .01), f(a, o1, z1 - .01)], mat, -n, ao=[.5] * 4)
    m = 1 if M.det else max(3, round((b - a) / .3))
    for i in range(m):
        u0, u1 = a + (b - a) * i / m, a + (b - a) * (i + 1) / m
        P = [f(u0, sal, z - .55), f(u1, sal, z - .55), f(u1, sal + .01, z - .7), f((u0 + u1) / 2, sal + .01, z - .78), f(u0, sal + .01, z - .7)]
        M.cara(P, mat, mu.n3)
        M.cara(P, mat, -mu.n3)
    if not M.det:
        for u in (a, b):
            M.barra(f(u, 0, z - .75), f(u, sal, z - .56), .012)


# --------------------------------------------------------------------- remates
CORNISAS = {
    'sencilla': [(0, -.42), (.05, -.42), (.05, -.34), (.09, -.3), (.16, -.2), (.2, -.12), (.2, -.03), (.17, 0), (0, .04)],
    'rica': [(0, -.72), (.05, -.72), (.05, -.6), (.03, -.58), (.03, -.36), (.08, -.33), (.12, -.24), (.24, -.2), (.24, -.12), (.3, -.05), (.33, 0), (.33, .05), (0, .12)],
    'ladrillo': [(0, -.36), (.04, -.36), (.04, -.27), (.09, -.27), (.09, -.18), (.14, -.18), (.14, -.09), (.19, -.09), (.19, 0), (0, .02)],
    'imposta': [(0, -.17), (.05, -.15), (.05, -.05), (.08, -.02), (.08, .03), (0, .07)],
}


def cornisa(M, camino, z, tipo='sencilla', mat='moldura', cerrado=False, denticulos=False):
    perf = CORNISAS[tipo]
    if M.det:
        s = max(o for o, _ in perf)
        perf = [(0, perf[0][1]), (s, -.06), (s, .02), (0, .06)]
    moldura(M, camino, z, perf, mat, cerrado)
    if denticulos and not M.det:
        for a, b in zip(camino, camino[1:]):
            mu = Muro(a, b)
            n = round(mu.l / .26)
            for k in range(n):
                M.caja(mu.p, (mu.l * (k + .5) / n, .08, z - .27), (.12, .12, .11), mat, 0, ('atras', 'arriba'))


def pretil(M, camino, z, h, mat='muro', cerrado=False, g=.3, albardilla='moldura'):
    moldura(M, camino, z, [(0, 0), (0, h)], mat, cerrado, False, man=.35)
    moldura(M, camino, z, [(-g, h), (-g, -.05)], mat, cerrado, False)
    moldura(M, camino, z + h, [(0, 0), (.05, 0), (.05, .05), (.03, .08), (-g - .02, .08), (-g - .02, 0)] if not M.det else [(0, 0), (.04, .07), (-g, .07)], albardilla, cerrado)


def forma(M, mu, z, T, mat='muro', g=.32, coronamiento='moldura', u0=0.):
    """Pretil con silueta: T = [(u, alto)]. Sirve para espadañas, remates mixtilíneos y muros rotos."""
    f = mu.p
    for (a, h0), (b, h1) in zip(T, T[1:]):
        if b - a < 1e-4:
            continue
        for o, sg in ((0, 1), (-g, -1)):
            M.cara([f(a, o, z - .02), f(b, o, z - .02), f(b, o, z + h1), f(a, o, z + h0)], mat, mu.n3 * sg, man=[.1, .1, .8, .8])
    C = [(u, z + h) for u, h in T]
    limpio = [C[0]]
    for c in C[1:]:
        if math.dist(c, limpio[-1]) > .02:
            limpio.append(c)
    if coronamiento:
        perf = [(0, .0), (0, .07), (.05, .07), (.1, .03), (.1, -g - .03), (0, -g - .03), (0, -g)] if not M.det else [(0, 0), (.07, .05), (.07, -g)]
        barre_forma(M, mu, limpio, perf, coronamiento)
    else:
        barre_forma(M, mu, limpio, [(0, 0), (0, -g)], 'ladrillo')
    for (u, h), sg in ((T[0], -1), (T[-1], 1)):
        if h > .05:
            M.cara([f(u, 0, z), f(u, -g, z), f(u, -g, z + h), f(u, 0, z + h)], mat, mu.d3 * sg)


def barre_forma(M, mu, C, perf, mat):
    C, seg, sal = _ingletes(C, True)
    for i, n in enumerate(seg):
        for (w0, o0), (w1, o1) in zip(perf, perf[1:]):
            P = []
            for c, m, w, o in ((C[i], sal[i], w0, o0), (C[i + 1], sal[i + 1], w0, o0), (C[i + 1], sal[i + 1], w1, o1), (C[i], sal[i], w1, o1)):
                q = c + m * w
                P.append(mu.p(q.x, o, q.y))
            dw, do = w1 - w0, o1 - o0
            nor = (mu.d3 * n.x + Vector((0, 0, n.y)))
            # El remate se recorre de la cara de la calle hacia atrás: afuera es arriba
            M.cara(P, mat, nor * -do + mu.n3 * dw if abs(do) + abs(dw) > 0 else None)


def pinaculo(M, c, k=1., mat='cantera'):
    x, y, z = c
    f = lambda u, o, zz: Vector((x + u, y - o, zz))
    M.caja(f, (0, 0, z + .13 * k), (.36 * k, .36 * k, .26 * k), mat, .02, ('abajo',))
    M.torno((x, y, z + .26 * k), [(.1 * k, 0), (.06 * k, .07 * k), (.15 * k, .2 * k), (.17 * k, .3 * k), (.12 * k, .42 * k), (.05 * k, .5 * k), (.035 * k, .62 * k), (0, .78 * k)], 8, mat)


def balaustrada(M, camino, z, h=.82, mat='cantera', cada=2.3):
    pts = [Vector(p) for p in camino]
    for a, b in zip(pts, pts[1:]):
        mu = Muro(a, b)
        n = max(1, round(mu.l / cada))
        M.caja(mu.p, (mu.l / 2, -.14, z + .06), (mu.l, .28, .12), mat, .02, ('abajo', 'der', 'izq'))
        M.caja(mu.p, (mu.l / 2, -.14, z + h - .06), (mu.l, .3, .12), mat, .025, ('der', 'izq'))
        for k in range(n + 1):
            u = min(max(mu.l * k / n, .17), mu.l - .17)
            M.caja(mu.p, (u, -.14, z + h / 2 + .03), (.34, .34, h + .06), mat, .02, ('abajo',))
        for k in range(n):
            u0, u1 = mu.l * k / n + .3, mu.l * (k + 1) / n - .3
            m = max(2, round((u1 - u0) / (.25 if not M.det else .72)))
            for i in range(m):
                c = mu.p(u0 + (u1 - u0) * (i + .5) / m, -.14, z + .12)
                H = h - .24
                M.torno(c, [(.06, 0), (.045, H * .12), (.085, H * .36), (.04, H * .72), (.06, H)] if not M.det else [(.06, 0), (.06, H)], 6 if not M.det else 4, mat)


def columna(M, c, h, r=.2, mat='cantera'):
    x, y, z = c
    f = lambda u, o, zz: Vector((x + u, y - o, zz))
    M.caja(f, (0, 0, z + .1), (r * 2.9, r * 2.9, .2), mat, .025, ('abajo',))
    M.torno((x, y, z + .2), [(r * 1.32, 0), (r * 1.36, .05), (r * 1.1, .11), (r, .17), (r * 1.02, h * .3), (r * .86, h - .62), (r * .98, h - .58), (r * .98, h - .53), (r * .86, h - .5), (r * .9, h - .42), (r * 1.25, h - .33)] if not M.det else [(r, 0), (r * .9, h - .35)], 14, mat)
    M.caja(f, (0, 0, z + h - .07), (r * 2.8, r * 2.8, .14), mat, .02, ())


def pilastra(M, mu, u, z0, z1, w=.42, sal=.09, mat='moldura', base=True):
    f = mu.p
    M.caja(f, (u, sal / 2, (z0 + z1) / 2), (w, sal, z1 - z0), mat, .015, ('atras', 'abajo'))
    if base and not M.det:
        M.caja(f, (u, sal * .75, z0 + .28), (w + .1, sal * 1.5, .56), mat, .02, ('atras', 'abajo'))
        M.caja(f, (u, sal * .8, z1 - .16), (w + .12, sal * 1.6, .1), mat, .015, ('atras',))
        M.caja(f, (u, sal * .65, z1 - .34), (w + .05, sal * 1.3, .05), mat, .01, ('atras',))


def cadena(M, mu, u, z0, z1, sg, mat='cantera'):
    """Sillares de esquina, largos y cortos."""
    if M.det:
        M.caja(mu.p, (u + sg * .22, .015, (z0 + z1) / 2), (.44, .03, z1 - z0), mat, 0, ('atras', 'abajo'))
        return
    z, k = z0, 0
    while z < z1 - .2:
        h = min(.4, z1 - z)
        w = .58 if k % 2 else .36
        M.caja(mu.p, (u + sg * w / 2, .02, z + h / 2), (w, .04, h - .025), mat, .014, ('atras',))
        z += h
        k += 1


def zocalo(M, mu, vanos, h=.85, sal=.035, mat='cantera', u0=0., u1=None):
    u1 = mu.l if u1 is None else u1
    x = u0
    cortes = sorted((v.u - v.w / 2 - (v.jamba or .16) * (0 if (v.marco or 'plano') == 'plano' else 1), v.u + v.w / 2 + (v.jamba or .16) * (0 if (v.marco or 'plano') == 'plano' else 1)) for v in vanos if v.z < h - .05)
    for a, b in cortes + [(u1, u1)]:
        if a - x > .06:
            M.caja(mu.p, ((x + a) / 2, sal / 2, h / 2), (a - x, sal, h), mat, .015, ('atras', 'abajo'))
        x = b


# --------------------------------------------------------------------- techos
def techo_plano(M, poly, z, mat='azotea'):
    M.tapa(poly, z, mat, ao=[.8] * len(poly))


def dos_aguas(M, x0, x1, y0, y1, z, sube, vuela=.45, lados=.22, hastial='muro', frente=True, atras=True):
    """Techo de teja con la cumbrera paralela a la calle."""
    ym = (y0 + y1) / 2
    fr, tr = Muro((x0, y0), (x1, y0)), Muro((x1, y1), (x0, y1))
    pend = sube / (ym - y0)
    zc = z + sube
    for mu, si in ((fr, frente), (tr, atras)):
        f = mu.p
        ve = vuela if si else 0.
        zb = z - ve * pend
        a, b = -lados, mu.l + lados
        n = mu.n3 * sube + Vector((0, 0, ym - y0))
        hondo = ym - y0
        M.cara([f(a, ve, zb + .1), f(b, ve, zb + .1), f(b, -hondo, zc + .1), f(a, -hondo, zc + .1)], 'teja', n)
        if si:
            M.cara([f(a, ve, zb + .04), f(b, ve, zb + .04), f(b, -.05, z + .04 + .05 * pend), f(a, -.05, z + .04 + .05 * pend)], 'madera_vieja', -n, ao=[.6, .6, .25, .25])
            bocas_teja(M, f, a, b, ve, zb + .1, mu.n3)
            if not M.det:
                k = round(mu.l / .62)
                for i in range(k + 1):
                    u = .1 + (mu.l - .2) * i / k
                    M.barra(f(u, -.05, z - .03), f(u, ve - .08, zb - .02), .05, 'madera_vieja')
        for u, sg in ((a, -1), (b, 1)):
            M.cara([f(u, ve, zb), f(u, -hondo, zc), f(u, -hondo, zc + .1), f(u, ve, zb + .1)], 'madera_vieja', mu.d3 * sg)
    # Cumbrera de tejas boca abajo
    n = 1 if M.det else 4
    for i in range(n):
        t0, t1 = math.pi * i / n, math.pi * (i + 1) / n
        r = .13
        M.cara([(x0 - lados, ym - r * math.cos(t0), zc + .08 + r * math.sin(t0)), (x1 + lados, ym - r * math.cos(t0), zc + .08 + r * math.sin(t0)), (x1 + lados, ym - r * math.cos(t1), zc + .08 + r * math.sin(t1)), (x0 - lados, ym - r * math.cos(t1), zc + .08 + r * math.sin(t1))], 'teja', (0, -math.cos((t0 + t1) / 2), math.sin((t0 + t1) / 2) + .01))
    if hastial:
        for x, sg in ((x0, -1), (x1, 1)):
            M.cara([(x, y0, z), (x, y1, z), (x, ym, zc)], hastial, (sg, 0, 0), man=[0, 0, .7])


def cuatro_aguas(M, x0, x1, y0, y1, z, sube, vuela=.5):
    r = min(x1 - x0, y1 - y0) / 2
    xm0, xm1 = (x0 + r, x1 - r) if x1 - x0 > y1 - y0 else ((x0 + x1) / 2,) * 2
    ym0, ym1 = (y0 + r, y1 - r) if y1 - y0 > x1 - x0 else ((y0 + y1) / 2,) * 2
    p = sube / r
    zb = z - vuela * p
    A = [(x0 - vuela, y0 - vuela), (x1 + vuela, y0 - vuela), (x1 + vuela, y1 + vuela), (x0 - vuela, y1 + vuela)]
    R = [(xm0, ym0), (xm1, ym0), (xm1, ym1), (xm0, ym1)]
    for i in range(4):
        j = (i + 1) % 4
        mu = Muro(A[i], A[j])
        M.cara([(*A[i], zb + .1), (*A[j], zb + .1), (*R[j], z + sube + .1), (*R[i], z + sube + .1)] if math.dist(R[i], R[j]) > .01 else [(*A[i], zb + .1), (*A[j], zb + .1), (*R[i], z + sube + .1)], 'teja', mu.n3 * p + Vector((0, 0, 1)))
        bocas_teja(M, mu.p, .05, mu.l - .05, 0., zb + .1, mu.n3)
        if not M.det:
            k = round(mu.l / .66)
            for q in range(1, k):
                M.barra(mu.p(mu.l * q / k, -vuela - .05, z - .02), mu.p(mu.l * q / k, -.08, zb - .02), .05, 'madera_vieja')
        M.barra((*A[i], zb + .14), (*R[i], z + sube + .14), .11, 'teja', 6 if not M.det else 4)
    M.tapa(A, zb + .03, 'madera_vieja', False, ao=[.45] * 4)
    if math.dist(R[0], R[1]) + math.dist(R[1], R[2]) > .02:
        a, b = (R[0], R[1]) if math.dist(R[0], R[1]) > .01 else (R[1], R[2])
        M.barra((*a, z + sube + .14), (*b, z + sube + .14), .12, 'teja', 6)


def tinaco(M, x, y, z):
    M.torno((x, y, z + .5), [(.42, 0), (.45, .06), (.45, .75), (.36, .92), (.14, .98), (.14, 1.04), (0, 1.05)], 14, 'tinaco')
    f = lambda u, o, zz: Vector((x + u, y - o, zz))
    for u in (-.4, .4):
        M.caja(f, (u, 0, z + .25), (.18, 1., .5), 'ladrillo', 0, ('abajo',))


def maceta(M, x, y, z, k=1.):
    M.torno((x, y, z), [(.13 * k, 0), (.2 * k, .3 * k), (.23 * k, .3 * k), (.23 * k, .36 * k), (.18 * k, .36 * k), (.17 * k, .3 * k), (0, .3 * k)], 8, 'barro')
    if not M.det:
        for i in range(7):
            t = TAU * i / 7 + x * 3
            c, q = math.cos(t), math.sin(t)
            b = Vector((x, y, z + .3 * k))
            p = b + Vector((c * .16, q * .16, .3)) * k
            e = b + Vector((c * .36, q * .36, .34 + .12 * (i % 3))) * k
            w = Vector((-q, c, 0)) * .06 * k
            for sg in (1, -1):
                M.cara([b, p - w, e, p + w], 'hoja', (0, 0, sg))


def bajante(M, mu, u, z0, z1):
    f = mu.p
    M.barra(f(u, .075, z0), f(u, .075, z1), .05, 'barro', 6 if not M.det else 4)
    if not M.det:
        for z in (z0 + .6, (z0 + z1) / 2, z1 - .4):
            M.caja(f, (u, .05, z), (.14, .1, .04), 'hierro', 0, ('atras',))


def gargola(M, mu, u, z, mat='cantera'):
    f = mu.p
    M.caja(f, (u, .3, z), (.2, .62, .07), mat, .012, ('atras',))
    for sg in (-1, 1):
        M.caja(f, (u + sg * .08, .3, z + .075), (.045, .62, .09), mat, .01, ('atras',))
