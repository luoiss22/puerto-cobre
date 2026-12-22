"""Muros con grueso real y muebles para los edificios que se pueden recorrer por dentro.

Los usan tools/build_modernas.py (Casa del Risco) y tools/build_urbanas.py (hotel_mar y g_casa). Un
modelo así lleva dos mallas más: <id>_adentro (muebles y acabados, solo de cerca) e <id>_claro (los
cristales, que el juego dibuja transparentes). Lo que choca va en M.solidos, igual que siempre.

Un mueble con giro 0 mira a -Y. Metros, Z arriba.
"""
import math
from mathutils import Vector

from colonial_piezas import *  # noqa: F403


def abre(M):
    """Prepara las mallas de adentro. Devuelve la de los muebles."""
    M.adentro, M.claro, M.luces = Malla(0), Malla(0), []
    M.rampas = getattr(M, 'rampas', [])
    return M.adentro


def marco(x, y, z=0., giro=0.):
    c, s = math.cos(giro), math.sin(giro)
    return lambda u, o, zz: Vector((x + u * c + o * s, y + u * s - o * c, z + zz))


def choca(M, f, u, o, w, d, z0, z1):
    P = [f(u - w / 2, o - d / 2, 0), f(u + w / 2, o - d / 2, 0), f(u + w / 2, o + d / 2, 0), f(u - w / 2, o + d / 2, 0)]
    base = f(0, 0, 0).z
    M.solidos.append(([(p.x, p.y) for p in P], base + z0, base + z1))


def luz(M, x, y, z, alcance=7., fuerza=1.):
    M.luces.append([round(q, 2) for q in (x, y, z, alcance, fuerza)])


def rampa(M, a, b, c, d):
    """Piso inclinado invisible bajo una escalera: a-b abajo, c-d arriba (d sobre a)."""
    M.rampas += [[a, b, c], [a, c, d]]


# ------------------------------------------------------------------ muros y losas con grueso
def muro_real(M, a, b, z0, z1, fuera, dentro, huecos=(), g=.25, cristal=None):
    """Muro de a hacia b visto desde afuera, con sus dos caras. huecos: (u0, u1, zlo, zhi, 'puerta' o 'ventana')."""
    mu = Muro(a, b)
    f = mu.p
    huecos = sorted(huecos)
    if M.det:
        M.cara([f(0, 0, z0), f(mu.l, 0, z0), f(mu.l, 0, z1), f(0, 0, z1)], fuera, mu.n3)
        for u0, u1, lo, hi, tipo in huecos:
            if tipo == 'puerta':
                M.cara([f(u0, .04, lo), f(u1, .04, lo), f(u1, .04, hi), f(u0, .04, hi)], 'madera', mu.n3)
            elif cristal:
                cristal(M, mu, u0, u1, lo, hi, .05)
        return
    D = M.adentro
    x = 0.

    def pedazo(p, q, lo, hi, solido=True):
        if q - p < .01 or hi - lo < .01:
            return
        M.cara([f(p, 0, lo), f(q, 0, lo), f(q, 0, hi), f(p, 0, hi)], fuera, mu.n3)
        p2, q2 = max(p, g if p < .01 else p), min(q, mu.l - g if q > mu.l - .01 else q)
        D.cara([f(p2, -g, lo), f(q2, -g, lo), f(q2, -g, hi), f(p2, -g, hi)], dentro, -mu.n3, ao=[.78] * 4)
        if solido:
            M.solidos.append(([tuple(f(k, o, 0)[:2]) for k, o in ((p, 0), (q, 0), (q, -g), (p, -g))], lo, hi))
    for u0, u1, lo, hi, tipo in huecos:
        pedazo(x, u0, z0, z1)
        pedazo(u0, u1, z0, lo)
        pedazo(u0, u1, hi, z1)
        for P, n, s in (([f(u0, 0, lo), f(u0, -g, lo), f(u0, -g, hi), f(u0, 0, hi)], mu.d3, .85), ([f(u1, 0, lo), f(u1, -g, lo), f(u1, -g, hi), f(u1, 0, hi)], -mu.d3, .85),
                        ([f(u0, 0, hi), f(u1, 0, hi), f(u1, -g, hi), f(u0, -g, hi)], (0, 0, -1), .6), ([f(u0, 0, lo), f(u1, 0, lo), f(u1, -g, lo), f(u0, -g, lo)], (0, 0, 1), 1.)):
            M.cara(P, dentro, n, ao=[s] * 4)
        if tipo == 'ventana':
            m = (u0 + u1) / 2
            M.claro.cara([f(u0, -g / 2, lo), f(u1, -g / 2, lo), f(u1, -g / 2, hi), f(u0, -g / 2, hi)], 'vidrio', mu.n3)
            M.solidos.append(([tuple(f(k, o, 0)[:2]) for k, o in ((u0, -g / 2 + .04), (u1, -g / 2 + .04), (u1, -g / 2 - .04), (u0, -g / 2 - .04))], lo, hi))
            for z in (lo + .03, hi - .03):
                M.caja(f, (m, -g / 2, z), (u1 - u0, .07, .06), 'madera', 0)
            for u in (u0 + .03, m, u1 - .03):
                M.caja(f, (u, -g / 2, (lo + hi) / 2), (.06, .07, hi - lo), 'madera', 0)
        else:
            # Hoja abierta contra el muro de adentro
            w = u1 - u0
            D.caja(f, (u1 + .04, -g - w / 2, (lo + hi) / 2), (.05, w * .96, hi - lo - .04), 'madera', .01)
            D.caja(f, (u1 + .0, -g - w * .88, lo + 1.02), (.12, .05, .05), 'cobre', 0)
        x = u1
    pedazo(x, mu.l, z0, z1)


def losa_hueco(M, R, hueco, z, g, arriba, abajo, orilla='blanco'):
    """Entrepiso rectangular R con un hueco rectangular para la escalera."""
    (x0, y0, x1, y1) = R
    piezas = [R]
    if hueco:
        a0, b0, a1, b1 = hueco
        piezas = [(x0, y0, a0, y1), (a1, y0, x1, y1), (a0, y0, a1, b0), (a0, b1, a1, y1)]
    D = M.adentro if not M.det else M
    for p in piezas:
        if p[2] - p[0] < .02 or p[3] - p[1] < .02:
            continue
        P = [(p[0], p[1]), (p[2], p[1]), (p[2], p[3]), (p[0], p[3])]
        D.tapa(P, z, arriba, ao=[.8] * 4)
        D.tapa(P, z - g, abajo, False, ao=[.6] * 4)
        M.solidos.append((P, z - g, z))
    if hueco:
        P = [(a0, b0), (a1, b0), (a1, b1), (a0, b1)]
        for i in range(4):
            m = Muro(P[i], P[(i + 1) % 4])
            D.cara([m.p(0, 0, z - g), m.p(m.l, 0, z - g), m.p(m.l, 0, z), m.p(0, 0, z)], orilla, -m.n3)


def tramo(M, x0, x1, y0, y1, z0, z1, mat='madera', lado_abierto=1):
    """Escalera recta de y0 a y1 entre x0 y x1, con barandal del lado abierto."""
    D = M.adentro
    n = max(3, round((z1 - z0) / .185))
    h, d = (z1 - z0) / n, (y1 - y0) / n
    for k in range(n):
        D.caja(lambda u, o, z: Vector((u, o, z)), ((x0 + x1) / 2, y0 + d * (k + .5), z0 + h * (k + .5) - .02), (x1 - x0, abs(d) + .02, h + .04), mat, 0, ('abajo',))
    rampa(M, (x0, y0 - d * .3, z0), (x1, y0 - d * .3, z0), (x1, y1, z1), (x0, y1, z1))
    x = x1 - .04 if lado_abierto > 0 else x0 + .04
    for k in range(0, n, 2):
        D.barra((x, y0 + d * (k + .5), z0 + h * (k + 1)), (x, y0 + d * (k + .5), z0 + h * (k + 1) + .9), .015, 'metal')
    D.barra((x, y0 + d * .5, z0 + h + .9), (x, y1 - d * .5, z1 + .9), .03, 'madera', 6)


def barandal_real(M, a, b, z, h=.95, mat='metal'):
    D = M.adentro
    m = Muro(a, b)
    n = max(1, round(m.l / .9))
    for k in range(n + 1):
        D.barra(m.p(m.l * k / n, 0, z), m.p(m.l * k / n, 0, z + h), .018, mat)
    for t in (.33, .66):
        D.barra(m.p(0, 0, z + h * t), m.p(m.l, 0, z + h * t), .008, mat, 3)
    D.barra(m.p(0, 0, z + h), m.p(m.l, 0, z + h), .028, 'madera', 6)
    M.solidos.append(([tuple(m.p(u, o, 0)[:2]) for u, o in ((0, .04), (m.l, .04), (m.l, -.04), (0, -.04))], z, z + h))


# ------------------------------------------------------------------ muebles
def tapete(M, x, y, z, giro, w, d, mat='alfombra'):
    f = marco(x, y, z, giro)
    M.adentro.caja(f, (0, 0, .012), (w, d, .024), mat, 0, ('abajo',))
    M.adentro.caja(f, (0, 0, .014), (w - .3, d - .3, .024), 'tela', 0, ('abajo',))
    M.adentro.caja(f, (0, 0, .016), (w - .5, d - .5, .024), mat, 0, ('abajo',))


def sofa(M, x, y, z, giro, w=2.3, mat='tela_gris', cojin='tela_ocre'):
    f, D = marco(x, y, z, giro), M.adentro
    D.caja(f, (0, 0, .2), (w, .95, .26), mat, .03)
    D.caja(f, (0, -.36, .56), (w, .24, .5), mat, .05)
    for s in (-1, 1):
        D.caja(f, (s * (w / 2 - .1), .02, .4), (.2, .9, .34), mat, .04)
    n = max(1, round((w - .4) / .85))
    for k in range(n):
        u = (w - .42) * ((k + .5) / n - .5)
        D.caja(f, (u, .1, .41), ((w - .46) / n, .72, .17), mat, .04)
    if w > 1.4:
        for s in (-1, 1):
            D.caja(f, (s * (w / 2 - .42), -.14, .66), (.42, .16, .4), cojin, .05)
    for u in (-w / 2 + .1, w / 2 - .1):
        for o in (-.38, .38):
            D.caja(f, (u, o, .04), (.06, .06, .08), 'metal', 0)
    choca(M, f, 0, 0, w, .95, 0, .5)


def mesa(M, x, y, z, giro, w=1.2, d=.7, h=.36, mat='madera', pata='metal'):
    f, D = marco(x, y, z, giro), M.adentro
    D.caja(f, (0, 0, h - .025), (w, d, .05), mat, .01)
    for u in (-w / 2 + .07, w / 2 - .07):
        for o in (-d / 2 + .07, d / 2 - .07):
            D.caja(f, (u, o, (h - .05) / 2), (.05, .05, h - .05), pata, 0, ('arriba',))
    choca(M, f, 0, 0, w, d, 0, h)
    return f


def silla(M, x, y, z, giro, mat='tela_azul', alta=0.):
    f, D = marco(x, y, z, giro), M.adentro
    h = .45 + alta
    D.caja(f, (0, 0, h), (.44, .44, .07), mat, .02)
    D.caja(f, (0, -.21, h + .32), (.42, .05, .42), mat, .02)
    for u in (-.18, .18):
        D.barra(f(u, .18, 0), f(u, .18, h), .016, 'metal')
        D.barra(f(u, -.2, 0), f(u, -.22, h + .5), .016, 'metal')


def comedor(M, x, y, z, giro, w=2.6, n=3, mat='madera'):
    f = mesa(M, x, y, z, giro, w, 1., .75, mat)
    for s in (-1, 1):
        for k in range(n):
            p = f(w * ((k + .5) / n - .5), s * .78, 0)
            silla(M, p.x, p.y, z, giro + (math.pi if s > 0 else 0.))
    florero(M, *f(0, 0, .75))


def florero(M, x, y, z):
    M.adentro.torno((x, y, z), [(.07, 0), (.1, .12), (.05, .24), (.06, .28)], 10, 'acento')
    for k in range(5):
        a = TAU * k / 5
        M.adentro.barra((x, y, z + .2), (x + .13 * math.cos(a), y + .13 * math.sin(a), z + .52), .008, 'hoja', 3)
        M.adentro.torno((x + .13 * math.cos(a), y + .13 * math.sin(a), z + .5), [(.0, 0), (.05, .04), (0, .08)], 6, 'segunda')


def cama(M, x, y, z, giro, w=1.8, colcha='tela_azul'):
    f, D = marco(x, y, z, giro), M.adentro
    D.caja(f, (0, 0, .17), (w + .1, 2.1, .22), 'madera', .02)
    D.caja(f, (0, 0, .4), (w, 2.0, .26), 'tela', .05)
    D.caja(f, (0, .35, .47), (w + .06, 1.35, .2), colcha, .05)
    D.caja(f, (0, -1.08, .65), (w + .5, .1, 1.1), 'madera', .02)
    for s in (-1, 1):
        D.caja(f, (s * w * .25, -.72, .58), (w * .42, .42, .16), 'tela', .06)
        D.caja(f, (s * (w / 2 + .34), -.85, .25), (.46, .42, .5), 'madera', .02)
        lampara(M, *f(s * (w / 2 + .34), -.85, .5))
    choca(M, f, 0, 0, w + .1, 2.1, 0, .55)


def lampara(M, x, y, z, pie=0.):
    D = M.adentro
    if pie:
        D.torno((x, y, z), [(.14, 0), (.14, .03), (0, .03)], 12, 'metal')
        D.barra((x, y, z), (x, y, z + pie), .015, 'metal', 6)
    else:
        D.torno((x, y, z), [(.07, 0), (.09, .1), (.03, .22)], 10, 'cobre')
        pie = .22
    D.torno((x, y, z + pie), [(.17, 0), (.12, .24)], 12, 'luz')
    D.torno((x, y, z + pie), [(.0, .235), (.12, .24)], 12, 'luz')


def colgante(M, x, y, techo, baja=1.1, r=.28, mat='cobre'):
    D = M.adentro
    D.barra((x, y, techo), (x, y, techo - baja), .008, 'metal', 4)
    D.torno((x, y, techo - baja - .2), [(r, 0), (r * .8, .14), (.05, .22)], 16, mat)
    D.torno((x, y, techo - baja - .19), [(0, 0), (r * .92, .0)], 16, 'luz')


LIBROS = ['acento', 'segunda', 'tela_azul', 'tela_ocre', 'blanco', 'tela_gris', 'cobre']


def librero(M, x, y, z, giro, w=2.4, h=2.2, r=None, mat='madera'):
    f, D = marco(x, y, z, giro), M.adentro
    D.caja(f, (0, -.15, h / 2), (w, .03, h), mat, 0)
    for u in (-w / 2, w / 2, 0):
        D.caja(f, (u, 0, h / 2), (.04, .32, h), mat, 0)
    n = round(h / .37)
    for k in range(n + 1):
        D.caja(f, (0, 0, .02 + (h - .04) * k / n), (w, .32, .035), mat, 0)
        if k == n:
            break
        u = -w / 2 + .07
        while r and u < w / 2 - .2:
            if abs(u) < .06 or r.random() < .16:
                u += .12
                continue
            t = r.uniform(.03, .065) * 2.4
            a = r.uniform(.2, .3)
            D.caja(f, (u + t / 2, .0, .04 + (h - .04) * k / n + a / 2), (t - .008, .2, a), r.choice(LIBROS), 0, ('abajo', 'atras'))
            u += t
    choca(M, f, 0, 0, w, .32, 0, h)


def cocina(M, x, y, z, giro, w=3.4, frente='blanco', alacena=True):
    f, D = marco(x, y, z, giro), M.adentro
    D.caja(f, (0, 0, .45), (w, .6, .8), frente, .01)
    D.caja(f, (0, .02, .89), (w + .04, .66, .06), 'marmol', .01)
    n = round(w / .6)
    for k in range(n):
        u = w * ((k + .5) / n - .5)
        D.caja(f, (u, .305, .45), (w / n - .03, .02, .74), frente, .008, ('atras',))
        D.caja(f, (u, .325, .76), (.18, .02, .02), 'metal', 0)
    D.caja(f, (w * .22, 0, .923), (.62, .5, .012), 'negro', 0)
    for a in (-.15, .15):
        for b in (-.12, .12):
            D.torno(f(w * .22 + a, b, .93), [(.09, 0), (.09, .012), (0, .012)], 10, 'metal')
    D.caja(f, (-w * .22, 0, .922), (.6, .42, .012), 'metal', 0)
    D.barra(f(-w * .22, -.22, .92), f(-w * .22, -.22, 1.2), .015, 'metal', 6)
    D.barra(f(-w * .22, -.22, 1.2), f(-w * .22, .0, 1.18), .013, 'metal', 6)
    if alacena:
        D.caja(f, (-w * .15, -.13, 1.85), (w * .7, .34, .7), frente, .01)
        D.caja(f, (w * .36, 0, 1.0), (w * .22, .64, 2.), 'metal', .02)
        D.caja(f, (w * .36, .33, 1.1), (.03, .03, .8), 'blanco', 0)
    choca(M, f, 0, 0, w, .64, 0, .92)


def barra(M, x, y, z, giro, w=3., bancos=3, frente='duela', h=1.08):
    f, D = marco(x, y, z, giro), M.adentro
    D.caja(f, (0, 0, h / 2), (w, .6, h), frente, .01)
    D.caja(f, (0, .05, h + .03), (w + .16, .8, .06), 'marmol', .015)
    choca(M, f, 0, 0, w, .7, 0, h)
    for k in range(bancos):
        p = f(w * ((k + .5) / bancos - .5), .72, 0)
        silla(M, p.x, p.y, z, giro + math.pi, 'tela_ocre', .28)
    return f


def tele(M, x, y, z, giro, w=1.7):
    f, D = marco(x, y, z, giro), M.adentro
    D.caja(f, (0, 0, .24), (w + .6, .42, .4), 'madera', .015)
    D.caja(f, (0, 0, 1.05), (w, .06, w * .56), 'negro', .01)
    D.caja(f, (0, .035, 1.05), (w - .06, .01, w * .56 - .06), 'pantalla', 0, ('atras',))
    D.caja(f, (0, 0, .52), (.3, .12, .2), 'metal', 0)
    choca(M, f, 0, 0, w + .6, .42, 0, .5)


def cuadro(M, x, y, z, giro, w=1.2, h=.8, mat='segunda'):
    f, D = marco(x, y, z, giro), M.adentro
    D.caja(f, (0, .02, 0), (w, .04, h), 'negro', 0, ('atras',))
    D.caja(f, (0, .035, 0), (w - .1, .03, h - .1), 'blanco', 0, ('atras',))
    D.caja(f, (-w * .1, .045, -h * .06), (w * .45, .03, h * .42), mat, 0, ('atras',))
    D.caja(f, (w * .16, .05, h * .1), (w * .3, .03, h * .3), 'acento', 0, ('atras',))


def planta(M, x, y, z, r, k=1., follaje=None):
    M.adentro.torno((x, y, z), [(.2 * k, 0), (.27 * k, .45 * k), (.24 * k, .45 * k), (.0, .42 * k)], 12, 'basalto')
    if follaje:
        follaje(M.adentro, x, y, z + .95 * k, .55 * k, r, 20)
        M.adentro.barra((x, y, z + .4 * k), (x, y, z + .9 * k), .03, 'madera', 5)
    choca(M, marco(x, y, z), 0, 0, .4 * k, .4 * k, 0, .6)


def elevador(M, x, y, z, giro, h=2.4):
    f, D = marco(x, y, z, giro), M.adentro
    D.caja(f, (0, .03, h / 2 + .05), (1.7, .08, h + .1), 'cobre', 0, ('atras',))
    for s in (-1, 1):
        D.caja(f, (s * .33, .07, h / 2), (.64, .05, h - .08), 'metal', .01, ('atras',))
    D.caja(f, (0, .08, h + .24), (.5, .04, .16), 'luz', 0, ('atras',))
    D.caja(f, (1.05, .03, 1.15), (.12, .04, .24), 'metal', 0, ('atras',))
