"""Distritos de la Isla Amurallada: una escena por barrio, acomodada a mano, para escoger antes de construir.

    blender --background --factory-startup --python tools/distritos.py -- CARPETA --distrito=relojes
        [--ancho=1440] [--muestras=16]

Sólo hace imágenes. Las casas salen de tools/estilos_casas.py, pero cada una se arma aparte: ancho, pisos,
colores, techo e inclinación propios. Ninguna se repite en primer plano. En las listas de casas cada letra es
un tipo y el número su ancho: m madera, p piedra y cobre, a angosta, b blanca, t tierra, n bodega de ladrillo,
r torre redonda, _ hueco con barda y árbol.
"""
import glob
import math
import os
import random
import sys

import bpy
from mathutils import Matrix, Vector

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
import disenos_muralla as dm
import estilos_casas as ec
import muro_redondeado as mr

TAU = math.tau
COL = None


# ---------------------------------------------------------------- colores extra de cada tipo
def x_madera():
    ec.m_madera()
    for n, c in (('madera_a', '6b6256'), ('madera_b', '2f4a40'), ('madera_c', '7a3428'), ('madera_d', '94683f'), ('madera_e', '2b2320')):
        ec.liso(n, c, .8, manchas=(.7, 1.2))
    for n, c in (('cal5', 'cf9d8b'), ('cal6', 'a9b8a4'), ('cal7', '9fb0b8'), ('cal8', 'd7a955'), ('cal9', 'b8654a'), ('cal10', 'f0eadc')):
        ec.cal(n, c)
    ec.ladrillo('cal11', '9a5a44', 'bdb0a0', .24, .075, .009, .2, relieve=.008)
    ec.foto('teja3', 'assets/city/kits/surfaces/teja_diff.jpg', 3., '454a50', .95, luz=.9)
    ec.foto('teja4', 'assets/city/kits/surfaces/teja_diff.jpg', 3.4, '6f6a45', .8, luz=.8)
    ec.foto('teja5', 'assets/city/kits/surfaces/teja_diff.jpg', 3.8, 'b06a48', .7, luz=.9)
    ec.liso('lona3', '2f6a5c', .9)
    ec.liso('lona4', '31557a', .9)
    ec.liso('lona5', 'd09a3a', .9)


def x_cobre():
    ec.m_cobre()
    for n, c in (('cantera4', 'd8cdb8'), ('cantera5', 'b58f78'), ('cantera6', '8f9a98')):
        ec.ladrillo(n, c, '7a746a', 1.1, .42, .01, .07)
    ec.ladrillo('cantera7', '99513d', 'c0b2a0', .24, .075, .009, .18, relieve=.008)
    ec.foto('techo_p', 'assets/city/kits/surfaces/teja_diff.jpg', 2.6, '3e444c', .97, luz=.9)
    ec.rayado('techo_c', '9a5a3a', .55, .42, .7, .05, (.7, 1.2))
    for n, c in (('tablas_a', '6a2a24'), ('tablas_b', '27324a'), ('tablas_c', '5a4028')):
        ec.rayado(n, c, .3, .5, relieve=.02)


def x_canal():
    ec.m_canal()
    for n, c in (('fach10', 'ece6d8'), ('fach11', 'b9cdd0'), ('fach12', 'e0b9a4'), ('fach13', '3c4a45'), ('fach14', 'c98a3c')):
        ec.cal(n, c)
    ec.ladrillo('fach15', 'c9ad84', 'a89a84', .24, .075, .009, .16, relieve=.008)
    ec.liso('trim_a', '2c2a28', .6)
    ec.liso('trim_b', 'c9bea6', .6)


def x_blanca():
    ec.m_blanca()
    for n, c in (('enc_a', 'e8c9a8'), ('enc_b', 'e6b3a0'), ('enc_c', 'c4d6d2'), ('enc_d', 'ecd48c'), ('enc_e', 'f2efe8')):
        ec.cal(n, c)
    for n, c in (('azul_a', '2e7d6b'), ('azul_b', '8a4a32'), ('azul_c', '3c6f94'), ('azul_d', 'c9a13e')):
        ec.liso(n, c, .5)


def x_tierra():
    ec.m_medina()
    for n, c in (('tierra5', 'e6d6bc'), ('tierra6', 'c7826a'), ('tierra7', '9a7458'), ('tierra8', 'e0c8a0')):
        ec.cal(n, c, .95)
    for n, c in (('tablas_a', '7a3a24'), ('tablas_b', '274a7a'), ('tablas_c', '3f6a3c')):
        ec.rayado(n, c, .3, .6, relieve=.02)
    ec.liso('azul_z', '2b549a', .25)
    ec.liso('verde_z', '3f7d4a', .25)


GRUPOS = {'m': x_madera, 'r': x_madera, 'p': x_cobre, 'a': x_canal, 'n': x_canal, 'b': x_blanca, 't': x_tierra}
_hechos = {}


def activa(letra):
    f = GRUPOS[letra]
    if f not in _hechos:
        antes = dict(dm._mats)
        f()
        _hechos[f] = {k: v for k, v in dm._mats.items() if antes.get(k) is not v}
    dm._mats.update(_hechos[f])


# ---------------------------------------------------------------- casas únicas
def cambia(P, desde, hasta):
    P.m = [hasta if m == desde else m for m in P.m]


def enchueca(P, r, k):
    """Las casas viejas no están a plomo: se recuestan, panzean y se les vencen los techos"""
    a, b, f1, f2 = r.uniform(-.011, .011) * k, r.uniform(-.006, .006) * k, r.uniform(0, 6), r.uniform(0, 6)
    P.v = [(x + a * z + .05 * k * math.sin(z * .55 + f1) * min(1, z / 3), y + b * z + .05 * k * math.sin(x * .5 + z * .3 + f2) * min(1, z / 3),
            z + .07 * k * math.sin(x * .45 + f1) * min(1, z / 4)) for x, y, z in P.v]


def letrero(P, r, u):
    z = r.uniform(2.75, 3.1)
    P.caja(u - .03, u + .03, 0, 1.15, z + .62, z + .68, 'fierro')
    P.caja(u - .03, u + .03, .25, 1.05, z - .1, z + .55, r.choice(['L_verde', 'L_rojo', 'L_azul', 'L_negro']))
    for s in (-1, 1):
        P.cara([(u + s * .04, -(.65 + .19 * math.cos(t)), z + .22 + .19 * math.sin(t)) for t in [TAU * i / 14 for i in range(14)]], 'L_oro')


def hiedra(P, r, w, h, o=.1):
    x0 = r.choice([-1, 1]) * w * .42
    for _ in range(150):
        z = h * r.random() ** 1.25
        x = x0 - math.copysign(abs(r.gauss(0, .16 + z / h * .1) * w), x0)
        if abs(x) < w / 2:
            ec.bola(P, r, x, o, z, r.uniform(.1, .24), 'verde', 6)


def torre_redonda(P, r, w):
    R, h = w / 2, r.uniform(9, 12.5)
    muro, teja = r.choice(['cal0', 'cal3', 'cal5', 'cal10', 'cal11']), r.choice(['teja1', 'teja3', 'teja4', 'patina_t'])
    c = -R
    P.torno(0, c, [(R, 0), (R, 3.4)], 'piedra', 28)
    P.torno(0, c, [(R, 3.4), (R + .25, 3.5), (R + .25, 3.7), (R - .05, 3.75), (R - .05, h - 1.2), (R + .35, h - .4), (R + .35, h)], muro, 28)
    P.torno(0, c, [(R + .85, h - .25), (R * .55, h + R * 1.5), (.08, h + R * 3.1)], teja, 28)
    P.torno(0, c, [(.06, h + R * 3.1), (.06, h + R * 3.1 + 1.1), (.0, h + R * 3.1 + 1.2)], 'fierro', 6)
    for z in (4.6, 7.4, h - 3.2 if h > 11 else 99):
        for t in (.6, 1.55, 2.5):
            if z > h - 2:
                continue
            x, o, tx, to = (R + .02) * math.cos(t), c + (R + .02) * math.sin(t), -math.sin(t), math.cos(t)
            for g, k, m in ((.62, .0, 'madera'), (.45, .05, ec.vidrio(r, .3))):
                e = .17 if g > .5 else 0
                P.cara([(x + tx * s * g + math.cos(t) * k, -(o + to * s * g + math.sin(t) * k), q) for s, q in ((-1, z - e), (1, z - e), (1, z + 1.35 + e), (-1, z + 1.35 + e))], m)
    P.vano(-.9, .9, 0, 3., .06, 0, 1.2, 0, 1.9, 'piedra', 'tablas', .3, 'medio')


def bodega(P, r, w):
    d, h, k = 13., r.uniform(7, 9), r.choice([0, 1, 2, 3, 15])
    muro = f'fach{k}'
    n = 3 if w > 9 else 2
    a = w / n
    for i in range(n):
        u0 = -w / 2 + a * i
        c = u0 + a / 2
        if i == n // 2:
            P.vano(u0, u0 + a, 0, 4.6, 0, c, 2.5, 0, 2.6, muro, r.choice(['tablas', 'tablas2', 'tablas3']), .4, 'bajo')
            P.vano(u0, u0 + a, 4.6, h, 0, c, 1.7, 5., 6.6, muro, 'tablas2', .35, 'bajo')
        else:
            ec.ventana(P, r, u0, u0 + a, 0, 4.6, 0, c, 1.7, 1.2, 2.7, muro, 'trim_a', (4, 4), 'medio', .35, .3, 'piedra')
            ec.ventana(P, r, u0, u0 + a, 4.6, h, 0, c, 1.5, 5.3, 6.4, muro, 'trim_a', (4, 3), 'medio', .3, .3, 'piedra')
    P.caja(-w / 2, w / 2, -d, 0, 0, h, muro, sin='f')
    alto = w * .42
    ec.dos_aguas_frente(P, w - .1, d, h, alto - .1, -.3, 0, r.choice(['teja1', 'teja2']), None, 'madera')
    ec.silueta(P, [(-w / 2, h), (-w / 2, h + .7), (-w * .3, h + .7), (-w * .12, h + alto + .3), (w * .12, h + alto + .3), (w * .3, h + .7), (w / 2, h + .7), (w / 2, h)], -.35, 0, muro)
    P.caja(-w / 2, w / 2, 0, .08, h - .55, h + .15, r.choice(['trim_b', 'fach8', 'fach5']))
    P.torno(0, 0, [(0, 0), (0, .01)], 'fierro', 4)
    P.cara([(.75 * math.cos(t), -.05, h + alto * .5 + .75 * math.sin(t)) for t in [TAU * i / 24 for i in range(24)]], 'vidrio2')
    P.caja(-.12, .12, 0, 1.5, h + alto - .4, h + alto - .16, 'madera')
    P.tubo([(0, -1.3, h + alto - .4), (0, -1.3, 5.6)], [.025, .025], 'fierro', 5)
    P.caja(-.35, .35, .95, 1.65, 4.9, 5.55, 'madera')


def casa(letra, w, semilla, tienda=None):
    """Una casa que no sale dos veces"""
    r = random.Random(semilla)
    activa(letra)
    P = dm.Pieza()
    if letra == 'm':
        ec.c_madera(P, r, w)
        muros = [m for m in set(P.m) if m.startswith('cal')]
        for m in muros:
            cambia(P, m, f'cal{r.randrange(12)}')
        cambia(P, 'madera', r.choice(['madera', 'madera_a', 'madera_b', 'madera_c', 'madera_d', 'madera_e', 'madera_e']))
        t = r.choice(['teja1', 'teja2', 'teja3', 'teja4', 'teja5'])
        cambia(P, 'teja1', t), cambia(P, 'teja2', t)
        cambia(P, 'lona1', r.choice(['lona1', 'lona3', 'lona4', 'lona5']))
        cambia(P, 'flor_r', r.choice(['flor_r', 'flor_m', 'flor_a']))
        k = 1.25
    elif letra == 'r':
        torre_redonda(P, r, w)
        k = .6
    elif letra == 'p':
        ec.c_cobre(P, r, w)
        q = r.randrange(8)
        if q > 3:
            for i in range(4):
                cambia(P, f'cantera{i}', f'cantera{q}')
        t = r.choice(['patina', 'patina', 'techo_p', 'techo_p', 'techo_c'])
        cambia(P, 'patina', t), cambia(P, 'patina2', t)
        cambia(P, 'tablas', r.choice(['tablas', 'tablas_a', 'tablas_b', 'tablas_c']))
        k = .15
    elif letra == 'a':
        ec.c_canal(P, r, w)
        q = r.randrange(16)
        for m in [m for m in set(P.m) if m.startswith('fach')]:
            cambia(P, m, f'fach{q}')
        cambia(P, 'blanco', r.choice(['blanco', 'blanco', 'blanco', 'trim_a', 'trim_b']))
        k = .8
    elif letra == 'n':
        bodega(P, r, w)
        k = .35
    elif letra == 'b':
        ec.c_blanca(P, r, w)
        for m in ('encalado', 'encalado2', 'encalado3'):
            cambia(P, m, r.choice(['encalado', 'enc_a', 'enc_b', 'enc_c', 'enc_d', 'enc_e']))
        c = r.choice(['azul', 'azul_a', 'azul_b', 'azul_c', 'azul_d'])
        cambia(P, 'azul', c), cambia(P, 'tablas', c)
        cambia(P, 'cupula', r.choice(['cupula', 'azul_a', 'encalado', 'azul_b']))
        k = .5
    else:
        ec.c_medina(P, r, w)
        q = r.randrange(9)
        for i in range(5):
            cambia(P, f'tierra{i}', f'tierra{q}')
        cambia(P, 'tablas', r.choice(['tablas', 'tablas_a', 'tablas_b', 'tablas_c']))
        cambia(P, 'azulejo', r.choice(['azulejo', 'azul_z', 'verde_z', 'yeso']))
        k = .7
    if letra in 'mnapt' and (tienda if tienda is not None else r.random() < .4):
        letrero(P, r, r.choice([-1, 1]) * (w / 2 - .5))
    if letra in 'mpan' and r.random() < .24:
        hiedra(P, r, w, r.uniform(4, 8), .1 if letra != 'm' else .3)
    f = r.uniform(.93, 1.1) if letra not in 'p' else r.uniform(.97, 1.05)
    P.v = [(x, y, z * f) for x, y, z in P.v]
    enchueca(P, r, k)
    return P.objeto(f'{letra}{semilla}')


# ---------------------------------------------------------------- acomodo
def pon(me, x, y, giro=0., z=0.):
    return dm.poner(COL, me, Matrix.Translation((x, y, z)) @ Matrix.Rotation(giro, 4, 'Z'))


def hacia(dx, dy):
    """Giro para que el frente de una casa vea hacia ahí"""
    return math.atan2(dy, dx) + math.pi / 2


class Calle:
    """Curva suave por los puntos dados: [x, y, medio ancho]"""
    def __init__(self, pts):
        P = [Vector(p) for p in pts]
        P = [P[0] * 2 - P[1]] + P + [P[-1] * 2 - P[-2]]
        self.p = []
        for a, b, c, d in zip(P, P[1:], P[2:], P[3:]):
            for i in range(16):
                t = i / 16
                self.p.append(.5 * ((2 * b) + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
        self.s = [0.]
        for a, b in zip(self.p, self.p[1:]):
            self.s.append(self.s[-1] + (b - a).xy.length)
        self.largo = self.s[-1]

    def en(self, s):
        i = max(0, min(len(self.s) - 2, next((k for k, q in enumerate(self.s) if q > s), len(self.s)) - 1))
        t = (s - self.s[i]) / max(1e-6, self.s[i + 1] - self.s[i])
        d = (self.p[i + 1] - self.p[i]).xy.normalized()
        return self.p[i].lerp(self.p[i + 1], t), d

    def orilla(self, s, lado, mete=0.):
        """Punto junto a la fachada y giro para verla de frente a la calle"""
        p, d = self.en(s)
        n = Vector((d.y, -d.x)) * lado
        q = p.xy + n * (p.z - mete)
        return q.x, q.y, hacia(-n.x, -n.y)


def hilera(calle, lado, lista, semilla, s=0., r=None):
    r = r or random.Random(semilla)
    for k, item in enumerate(lista.split()):
        letra, w = item[0], float(item[1:])
        x, y, g = calle.orilla(s + w / 2, lado, r.uniform(-.55, .1) if letra != 'p' else 0)
        if letra == '_':
            P = dm.Pieza()
            P.caja(-w / 2, w / 2, -.35, 0, 0, 2.1, 'L_piedra')
            P.caja(-w / 2 - .05, w / 2 + .05, -.42, .07, 2.1, 2.25, 'L_piedra')
            ec.arbol(P, r, 0, -2.6, r.uniform(5.5, 7.5), r.choice(['verde', 'verde_o', 'otono']))
            hiedra(P, r, w, 2.4, .05)
            pon(P.objeto('barda'), x, y, g)
        else:
            pon(casa(letra, w, semilla * 100 + k), x, y, g + r.uniform(-.03, .03), r.uniform(0, .05))
        s += w + .04
    return s


def fondo(lista, semilla, zona, evita=None):
    """Techos que se asoman atrás, de varios tipos y en desorden"""
    r = random.Random(semilla)
    x0, x1, y0, y1 = zona
    y, k = y0, 0
    items = lista.split()
    hechas = [casa(i[0], float(i[1:]), semilla * 100 + 50 + n) for n, i in enumerate(items)]
    while y < y1:
        x = x0 + r.uniform(0, 6)
        while x < x1:
            if not evita or not evita(x, y):
                pon(r.choice(hechas), x, y, r.choice([0, 0, math.pi / 2, -math.pi / 2, math.pi]) + r.uniform(-.25, .25), r.uniform(-.6, .8))
            x += r.uniform(9.5, 13)
        y += r.uniform(12, 15)


# ---------------------------------------------------------------- utilería
def comunes():
    ec.comunes()
    ec.ladrillo('L_piedra', 'aaa394', '6f695e', .75, .34, .015, .14, relieve=.03)
    ec.ladrillo('L_sillar', 'c6bba4', '857c6c', 1.2, .5, .012, .08)
    ec.cal('L_cantera', 'cdc3ae')
    ec.rayado('L_cobre', '64988a', .6, .5, .3, .05, (.7, 1.2))
    ec.rayado('patina_t', '64988a', .6, .5, .3, .05, (.7, 1.2))
    ec.foto('L_teja', 'assets/city/kits/surfaces/teja_diff.jpg', 3.4, '8a4a34', .6, luz=.85)
    for n, c, g, m in (('L_oro', 'd6a23c', .3, 1.), ('L_cobrizo', 'b5683c', .35, .9), ('L_verde', '27493b', .5, 0), ('L_rojo', '7c2a24', .5, 0), ('L_azul', '26415f', .5, 0),
                       ('L_negro', '20201f', .5, 0), ('L_caratula', 'f1ead6', .4, 0), ('L_madera', '6a4a30', .8, 0), ('L_turquesa', '2c8c8a', .25, 0)):
        ec.liso(n, c, g, m)
    for n, c in (('T1', 'b23b30'), ('T2', 'e9dfc8'), ('T3', '2f6d62'), ('T4', 'd89b36'), ('T5', '3a5f8c'), ('T6', 'c9684a'), ('T7', '7c4a7e')):
        ec.liso(n, c, .92)
    for n, c in (('F1', 'c93a2c'), ('F2', 'e39a2e'), ('F3', 'e3c53a'), ('F4', '6d9a3a'), ('F5', '6b2f55')):
        ec.liso(n, c, .5)
    ec.hojas('flor_a', 'd9a527', 'f0d060')
    ec.hojas('verde_o', '223d24', '4c6c35')
    ec.hojas('otono', '8f4a22', 'd08a35')
    nt, bs = ec.base('agua', .06)
    bs.inputs['Base Color'].default_value = dm.lin('24443f')
    bp = dm.nodo(nt, 'ShaderNodeBump')
    bp.inputs['Strength'].default_value, bp.inputs['Distance'].default_value = .35, .12
    nt.links.new(ec.ruido(nt, 1.1, 4., 0., 1., (1.5, .6, 1)), bp.inputs['Height'])
    nt.links.new(bp.outputs[0], bs.inputs['Normal'])
    ec.cal('arena', 'd9c39a', .97)


def puesto(r, w=2.5):
    P = dm.Pieza()
    a, b = r.sample(['T1', 'T2', 'T3', 'T4', 'T5', 'T6', 'T7'], 2)
    for x in (-w / 2, w / 2):
        for o in (-.75, .75):
            P.caja(x - .04, x + .04, o - .04, o + .04, 0, 2.2 if o > 0 else 2.6, 'L_madera')
    n = 8
    for k in range(n):
        x0, x1 = -w / 2 - .15 + (w + .3) * k / n, -w / 2 - .15 + (w + .3) * (k + 1) / n
        m = a if k % 2 else b
        P.cara([(x0, .85, 2.62), (x1, .85, 2.62), (x1, -1.15, 2.12), (x0, -1.15, 2.12)], m)
        P.cara([(x0, -1.15, 2.12), (x1, -1.15, 2.12), (x1, -1.17, 1.9), (x0, -1.17, 1.9)], m)
    P.caja(-w / 2, w / 2, -.35, .7, .0, .82, 'L_madera')
    for k in range(4):
        x = -w / 2 + w * (k + .5) / 4
        q = r.choice(['F1', 'F2', 'F3', 'F4', 'F5', 'barro'])
        P.tronco((x - w / 9.5, x + w / 9.5, -.1, .72), .82, (x - w / 9, x + w / 9, -.15, .78), 1., 'L_madera')
        for _ in range(16):
            ec.bola(P, r, x + r.uniform(-.2, .2), r.uniform(0, .62), 1.02 + r.uniform(0, .1), .085, q, 6)
    return P.objeto('puesto')


def mesa(r, sombrilla=True):
    P = dm.Pieza()
    P.torno(0, 0, [(.25, 0), (.04, .05), (.04, .72), (.42, .73), (.42, .77), (0, .77)], 'L_negro', 16)
    for k in range(3):
        a = TAU * k / 3 + r.uniform(-.3, .3)
        x, o = .78 * math.cos(a), .78 * math.sin(a)
        P.torno(x, o, [(.2, .43), (.21, .47), (0, .47)], 'L_madera', 12)
        for q in range(4):
            t = TAU * q / 4 + .8
            P.caja(x + .15 * math.cos(t) - .015, x + .15 * math.cos(t) + .015, o + .15 * math.sin(t) - .015, o + .15 * math.sin(t) + .015, 0, .45, 'L_negro')
        bx, bo = x + .2 * math.cos(a), o + .2 * math.sin(a)
        P.cara([(bx - math.sin(a) * s * .19, -(bo + math.cos(a) * s * .19), z) for s, z in ((-1, .5), (1, .5), (1, .88), (-1, .88))], 'L_madera')
    if sombrilla:
        a, b = r.sample(['T1', 'T2', 'T3', 'T4', 'T5'], 2)
        P.torno(0, 0, [(.03, .7), (.03, 2.5)], 'L_madera', 8)
        for k in range(8):
            P.torno(0, 0, [(1.45, 2.05), (.0, 2.6)], a if k % 2 else b, 1, TAU * k / 8, TAU * (k + 1) / 8)
    return P.objeto('mesa')


def tendedero(P, a, b, r, ropa=True):
    a, b = Vector(a), Vector(b)
    f = lambda t: a.lerp(b, t) - Vector((0, 0, .5 * 4 * t * (1 - t)))
    n = 14
    P.tubo([tuple(f(k / n)) for k in range(n + 1)], [.012] * (n + 1), 'L_negro', 4)
    t = .12
    while t < .86:
        w = r.uniform(.05, .09) if ropa else .035
        p, q = f(t), f(t + w)
        if ropa:
            h = r.uniform(.6, 1.1)
            P.cara([tuple(p), tuple(q), tuple(q - Vector((0, 0, h))), tuple(p - Vector((0, 0, h * r.uniform(.9, 1.1))))], r.choice(['T1', 'T2', 'T2', 'T5', 'T4', 'T3']))
        else:
            P.cara([tuple(p), tuple(q), tuple((p + q) / 2 - Vector((0, 0, .32)))], r.choice(['T1', 'T2', 'T3', 'T4', 'T5']))
        t += w + (r.uniform(.02, .06) if ropa else .012)


def fuente(r):
    P = dm.Pieza()
    for a, b in (((3.1, 0), (3.1, .2)), ):
        P.torno(0, 0, [(3.5, 0), (3.5, .16), (3.1, .16), (3.0, .75), (3.15, .85), (2.7, .85), (2.7, .5)], 'L_sillar', 8, giro=TAU / 16)
    P.torno(0, 0, [(2.72, .66), (0, .66)], 'agua', 24)
    P.torno(0, 0, [(.6, .5), (.45, 1.2), (.32, 1.4), (.3, 2.1), (1.25, 2.4), (1.3, 2.52), (1.1, 2.5), (.2, 2.42), (.18, 3.2), (.55, 3.35), (.5, 3.45), (.1, 3.4), (.12, 3.8), (0, 4.)], 'L_cantera', 24)
    P.torno(0, 0, [(1.12, 2.5), (.2, 2.5)], 'agua', 20)
    return P.objeto('fuente')


def torre_reloj(r):
    """La torre que se ve desde todo el barrio"""
    P = dm.Pieza()
    h = 21.
    P.tronco((-3.4, 3.4, -3.4, 3.4), 0, (-3., 3., -3., 3.), 1.6, 'L_piedra')
    P.caja(-3., 3., -3., 3., 1.6, h, 'L_piedra')
    for q in range(4):
        c, s = [(1, 0), (0, 1), (-1, 0), (0, -1)][q]
        g = lambda u, o, z: (u * c + o * s, -(o * c - u * s), z)
        for x in (-2.75, 2.75):
            for k in range(26):
                a = .5 if k % 2 else .34
                P.cara([g(x - a, 3.07, 1.6 + .74 * k), g(x + a, 3.07, 1.6 + .74 * k), g(x + a, 3.07, 2.28 + .74 * k), g(x - a, 3.07, 2.28 + .74 * k)], 'L_cantera')
        for z in (6., 10.):
            P.cara([g(-.4, 3.03, z), g(.4, 3.03, z), g(.4, 3.03, z + 1.8), g(0, 3.03, z + 2.4), g(-.4, 3.03, z + 1.8)], 'L_negro')
        # Carátula con sus horas y manecillas
        disco = lambda R, o, m, zc=16.6: P.cara([g(R * math.cos(t), o, zc + R * math.sin(t)) for t in [TAU * i / 36 for i in range(36)]], m)
        disco(2.15, 3.1, 'L_cobrizo'), disco(1.9, 3.14, 'L_caratula')
        for i in range(12):
            t = TAU * i / 12
            d, e = Vector((math.cos(t), math.sin(t))), Vector((-math.sin(t), math.cos(t))) * .06
            P.cara([g(*(d * a + e * b).to_tuple()[:1], 3.17, 16.6 + (d * a + e * b).y) for a, b in ((1.45, -1), (1.75, -1), (1.75, 1), (1.45, 1))], 'L_negro')
        for t, L, an in ((2.3, 1.05, .11), (.9, 1.5, .07)):
            d, e = Vector((math.cos(t), math.sin(t))), Vector((-math.sin(t), math.cos(t))) * an
            P.cara([g((d * a + e * b).x, 3.2, 16.6 + (d * a + e * b).y) for a, b in ((-.25, -1), (L, -.3), (L, .3), (-.25, 1))], 'L_negro')
    P.caja(-3.5, 3.5, -3.5, 3.5, h, h + .5, 'L_cantera')
    for x in (-2.6, 2.6):
        for o in (-2.6, 2.6):
            P.caja(x - .45, x + .45, o - .45, o + .45, h + .5, h + 4.2, 'L_cantera')
    P.torno(0, 0, [(1.05, h + 1.4), (.95, h + 1.8), (.6, h + 2.6), (.3, h + 2.9), (0, h + 2.95)], 'L_cobrizo', 20)
    P.caja(-3.4, 3.4, -3.4, 3.4, h + 4.2, h + 4.7, 'L_cantera')
    P.tronco((-3.9, 3.9, -3.9, 3.9), h + 4.7, (-1.5, 1.5, -1.5, 1.5), h + 9, 'L_cobre')
    P.tronco((-1.5, 1.5, -1.5, 1.5), h + 9, (-.08, .08, -.08, .08), h + 16, 'L_cobre')
    P.torno(0, 0, [(.0, h + 15.9), (.35, h + 16.3), (.0, h + 16.8)], 'L_oro', 12)
    return P.objeto('torre_reloj')


def puente(r, claro=13., ancho=4.6, alto=2.5):
    """Puente de piedra de un arco: cruza en x, con el agua en z = -1.5"""
    P = dm.Pieza()
    n = 24
    lomo = lambda x: alto * max(0, 1 - (x / (claro * .5 + 3)) ** 2) ** 1.1
    arco = lambda x: -1.6 + (alto + .9) * math.sqrt(max(0, 1 - (x / (claro * .5 - .6)) ** 2))
    X = [-claro / 2 - 3 + (claro + 6) * k / n for k in range(n + 1)]
    for a, b in zip(X, X[1:]):
        P.cara([(a, -ancho / 2, lomo(a) + .06), (b, -ancho / 2, lomo(b) + .06), (b, ancho / 2, lomo(b) + .06), (a, ancho / 2, lomo(a) + .06)], 'banqueta')
        for s in (-1, 1):
            y = s * ancho / 2
            P.cara([(a, y, arco(a)), (b, y, arco(b)), (b, y, lomo(b) + 1.), (a, y, lomo(a) + 1.)], 'L_piedra')
            y2 = s * (ancho / 2 - .32)
            P.cara([(a, y2, lomo(a)), (b, y2, lomo(b)), (b, y2, lomo(b) + 1.), (a, y2, lomo(a) + 1.)], 'L_piedra')
            P.cara([(a, y + s * .06, lomo(a) + 1.), (b, y + s * .06, lomo(b) + 1.), (b, y2 - s * .06, lomo(b) + 1.), (a, y2 - s * .06, lomo(a) + 1.)], 'L_cantera')
        if abs(a) < claro / 2 and abs(b) < claro / 2:
            P.cara([(a, -ancho / 2, arco(a)), (b, -ancho / 2, arco(b)), (b, ancho / 2, arco(b)), (a, ancho / 2, arco(a))], 'L_piedra')
    return P.objeto('puente')


def cupula_zoco(r):
    """Mercado techado: una cúpula de azulejo grande, seis chicas y una torre delgada"""
    P = dm.Pieza()
    P.caja(-11, 11, -22, 0, 0, 7.5, 'L_cantera', sin='f')
    for k in range(5):
        u = -11 + 4.4 * k
        P.vano(u, u + 4.4, 0, 7.5, 0, u + 2.2, 3., 0, 2.8, 'L_cantera', 'sombra', 2.2, 'ojiva')
        P.rosca(u + 2.2, 3., 2.8, 0, .28, .1, 'L_turquesa', 'ojiva', 16, zi=0)
    P.caja(-11.2, 11.2, 0, .25, 7.2, 7.7, 'L_turquesa')
    for k in range(20):
        P.caja(-10.9 + 1.12 * k, -10.4 + 1.12 * k, -.3, .1, 7.7, 8.5, 'L_cantera')

    def domo(x, o, R, z, m):
        P.torno(x, o, [(R + .15, z), (R + .15, z + R * .5), (R + .3, z + R * .55), (R, z + R * .6)], 'L_cantera', 32)
        P.torno(x, o, [(R * a, z + R * .6 + R * b) for a, b in ((1., 0), (1.06, .25), (1.02, .5), (.86, .78), (.6, 1.02), (.3, 1.2), (.05, 1.36), (0, 1.5))], m, 40)
        P.torno(x, o, [(0, z + R * 2.05), (R * .06, z + R * 2.12), (0, z + R * 2.35)], 'L_oro', 10)
    domo(0, -11, 6., 7.5, 'L_turquesa')
    for x in (-8.4, 8.4):
        for o in (-3.4, -18.6):
            domo(x, o, 2.1, 7.5, 'L_cantera')
    x, o = -2., -27.
    P.caja(x - 2., x + 2., o - 2., o + 2., 0, 17, 'L_cantera')
    P.torno(x, o, [(1.7, 17), (1.6, 27), (2.3, 27.6), (2.3, 28.6), (1.25, 28.6), (1.2, 31.4), (1.5, 31.6), (1.35, 32.6), (.8, 34), (.1, 35.2), (0, 36.4)], 'L_cantera', 24)
    P.torno(x, o, [(1.52, 31.55), (1.4, 32.65), (.84, 34.05), (.12, 35.25)], 'L_turquesa', 24)
    for z in (19.5, 22.5, 25.4):
        P.torno(x, o, [(1.76, z), (1.76, z + .5)], 'L_turquesa', 24)
    return P.objeto('zoco')


def opera(r):
    """Teatro del Cobre: columnas, frontón y cúpula"""
    P = dm.Pieza()
    for k in range(7):
        P.caja(-15 - .4 * (7 - k), 15 + .4 * (7 - k), -2, 3.5 + .42 * (7 - k), .2 * k, .2 * (k + 1), 'L_cantera')
    z = 1.4
    for s in (-1, 1):
        for k in range(4):
            a = 15 + 3.4 * k
            u0, u1 = sorted((s * a, s * (a + 3.4)))
            ec.ventana(P, r, u0, u1, 0, 7, 0, (u0 + u1) / 2, 1.9, 1.6, 4.4, 'L_sillar', 'L_negro', (3, 4), 'medio', .5, .5, 'L_cantera', 'L_cantera')
            ec.ventana(P, r, u0, u1, 7, 14, 0, (u0 + u1) / 2, 1.5, 8.6, 11.8, 'L_sillar', 'L_negro', (2, 4), 'recto', .4, .3, 'L_cantera', 'L_cantera')
        P.caja(*sorted((s * 15, s * 28.6)), -26, 0, 0, 14, 'L_sillar', sin='f')
        P.caja(*sorted((s * 14.8, s * 28.9)), -26, .5, 14, 14.8, 'L_cantera')
        P.tronco((*sorted((s * 15, s * 28.7)), -26, .1), 14.8, (*sorted((s * 17, s * 26.7)), -24, -2), 18.4, 'L_cobre')
        P.caja(*sorted((s * 15, s * 28.6)), 0, .2, 6.8, 7.2, 'L_cantera')
    P.caja(-15, 15, -26, -2.2, 0, 15.6, 'L_sillar')
    for k in range(5):
        u = -11.2 + 5.6 * k
        P.vano(u - 2.8, u + 2.8, z, 12.6, -2.15, u, 2.7, z, 5.6, 'L_sillar', 'vidrio_luz' if k % 2 == 0 else 'tablas_o', .4, 'medio')
    for k in range(6):
        u = -14 + 5.6 * k
        P.torno(u, 2., [(1., z), (1., z + .3), (.82, z + .45), (.8, z + .6), (.76, z + 6), (.66, z + 10.2), (.72, z + 10.3), (.95, z + 10.9)], 'L_cantera', 24)
        P.caja(u - 1.05, u + 1.05, .95, 3.05, z + 10.9, z + 11.2, 'L_cantera')
    P.caja(-15.4, 15.4, -2.2, 3.1, 12.6, 14.4, 'L_cantera')
    P.caja(-15.9, 15.9, -2.2, 3.7, 14.4, 14.9, 'L_cantera')
    ec.silueta(P, [(-15.6, 14.9), (15.6, 14.9), (0, 20.4)], -2., 3., 'L_sillar', 'L_cobre')
    for a, b in (((-15.9, 14.95), (0, 20.7)), ((0, 20.7), (15.9, 14.95))):
        ec.viga(P, a, b, 3., .6, .6, 'L_cantera')
    P.torno(0, 3.2, [(0, 0), (0, .01)], 'L_oro', 4)
    P.cara([(1.7 * math.cos(t), -3.1, 17. + 1.7 * math.sin(t)) for t in [TAU * i / 32 for i in range(32)]], 'L_cobrizo')
    P.cara([(-1, -3.2, 16.4), (1, -3.2, 16.4), (.65, -3.2, 17.5), (-.65, -3.2, 17.5)], 'L_oro')
    c = -15.
    P.torno(0, c, [(9.2, 15), (9.2, 17), (8.4, 17.1), (8.4, 23.4), (9., 23.6), (9., 24.4)], 'L_cantera', 48)
    for k in range(20):
        t = TAU * k / 20
        x, o, tx, to = 8.45 * math.cos(t), c + 8.45 * math.sin(t), -math.sin(t) * .6, math.cos(t) * .6
        P.cara([(x - tx, -(o - to), 18.2), (x + tx, -(o + to), 18.2), (x + tx, -(o + to), 22.2), (x - tx, -(o - to), 22.2)], 'vidrio2')
    P.torno(0, c, [(8.7 * math.cos(t), 24.4 + 9.6 * math.sin(t)) for t in [math.pi / 2 * k / 14 * .9 for k in range(15)]], 'L_cobre', 48)
    P.torno(0, c, [(1.7, 33.6), (1.6, 36.4), (1.9, 36.6), (1.5, 37.6), (.4, 38.8), (0, 41)], 'L_oro', 20)
    return P.objeto('opera')


def monumento(r):
    P = dm.Pieza()
    for k in range(3):
        P.torno(0, 0, [(4.6 - .7 * k, .22 * k), (4.6 - .7 * k, .22 * (k + 1)), (3.9 - .7 * k, .22 * (k + 1))], 'L_cantera', 8, giro=TAU / 16)
    P.caja(-1.3, 1.3, -1.3, 1.3, .66, 3.4, 'L_sillar', b=.2)
    P.torno(0, 0, [(.95, 3.4), (.8, 3.8), (.72, 11.6), (.8, 11.8), (1.15, 12.3), (1.15, 12.6), (0, 12.6)], 'L_cantera', 24)
    P.tronco((-1.1, 1.1, -.6, .6), 12.6, (-.75, .75, -.38, .38), 13.7, 'L_oro')
    for k in range(10):
        t = TAU * k / 10
        for _ in range(5):
            ec.bola(P, r, 5.6 * math.cos(t) + r.uniform(-.6, .6), 5.6 * math.sin(t) + r.uniform(-.6, .6), .3, .4, r.choice(['flor_r', 'flor_a', 'verde', 'flor_m']), 7)
    return P.objeto('monumento')


def faro(r):
    P = dm.Pieza()
    P.torno(0, 0, [(3., -3), (2.8, 0), (2., 13), (2.7, 13.4), (2.7, 13.7), (1.4, 13.7)], 'L_caratula', 32)
    for z0, z1 in ((3, 5.6), (8.4, 11)):
        R = lambda z: 2.83 - .8 * z / 13
        P.torno(0, 0, [(R(z0), z0), (R(z1), z1)], 'T1', 32)
    P.torno(0, 0, [(1.35, 13.7), (1.35, 15.8)], 'vidrio_luz', 16)
    P.torno(0, 0, [(1.7, 15.8), (1.1, 16.7), (.1, 17.4), (.05, 18.6)], 'T1', 24)
    return P.objeto('faro')


# ---------------------------------------------------------------- gente y cosas del juego
def modelo(archivo, largo, eje=None):
    c, lo, hi = ec.importa(archivo)
    return (c, lo, hi), largo, eje


def suelta(m, x, y, giro, z=0.):
    n = len(COL.objects)
    ec.copia(COL, m[0], m[1], x, y, giro, m[2])
    COL.objects[n].matrix_world = Matrix.Translation((0, 0, z - .06)) @ COL.objects[n].matrix_world


def trae_gente(n, r):
    """Peatones del juego ya posados: unos parados y otros caminando"""
    fs = [f for f in sorted(glob.glob(os.path.join(ec.RAIZ, 'assets/gente/*.glb'))) if not any(k in f for k in ('swat', 'ejercito', 'policia', 'deporte', 'medica'))]
    r.shuffle(fs)
    parados, andando = [], []
    for f in fs[:n]:
        antes = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=f)
        nuevos = [o for o in bpy.data.objects if o not in antes]
        arm = next(o for o in nuevos if o.type == 'ARMATURE')
        mallas = [o for o in nuevos if o.type == 'MESH' and o.parent and (o.parent == arm or o.parent.parent == arm)]
        bpy.context.scene.frame_set(r.randint(1, 30))
        if arm.animation_data:
            arm.animation_data.action = None

        def saca():
            bpy.context.view_layer.update()
            dg = bpy.context.evaluated_depsgraph_get()
            out = []
            for o in mallas:
                e = o.evaluated_get(dg)
                out.append((bpy.data.meshes.new_from_object(e, depsgraph=dg), e.matrix_world.copy()))
            return out
        parados.append(saca())
        for nombre, g in (('UpperLeg.L', 24), ('UpperLeg.R', -20), ('LowerLeg.L', 6), ('LowerLeg.R', 28), ('UpperArm.L', -16), ('UpperArm.R', 18)):
            b = arm.pose.bones.get(nombre)
            if b:
                # Gira sobre el eje de lado a lado del cuerpo, sin importar cómo venga el hueso
                eje = (arm.matrix_world.to_3x3() @ b.matrix.to_3x3()).inverted() @ Vector((1, 0, 0))
                b.matrix_basis = b.matrix_basis @ Matrix.Rotation(math.radians(g), 4, eje.normalized())
                bpy.context.view_layer.update()
        andando.append(saca())
        for o in nuevos:
            bpy.data.objects.remove(o)
    return parados, andando


_turno = []


def persona(x, y, giro, grupo, r, z=0.):
    base = Matrix.Translation((x, y, z)) @ Matrix.Rotation(giro, 4, 'Z') @ Matrix.Scale(r.uniform(.94, 1.03), 4)
    # Por turnos: nadie se repite hasta que salieron todos
    _turno.append(0)
    for me, m in grupo[len(_turno) % len(grupo)]:
        dm.poner(COL, me, base @ m)


# ---------------------------------------------------------------- los distritos
def muralla(y, afuera=False, dx=0.):
    mr.L, mr.COSTILLAS = 480., tuple(s * 135. * k for k in (1, 2, 3) for s in (-1, 1))
    m = Matrix.Translation((dx, y, -4)) @ Matrix.Rotation(0 if afuera else math.pi, 4, 'Z')
    for me in mr.muro(random.Random(7)):
        dm.poner(COL, me, m)
    mr.vestir(COL, m)


def paseantes(calle, n, r, gente, s0, s1, z=0.):
    for _ in range(n):
        p, d = calle.en(r.uniform(s0, s1))
        q = r.uniform(-.72, .72) * p.z
        s = r.choice([-1, 1])
        x, y = p.x + d.y * q, p.y - d.x * q
        if r.random() < .7:
            persona(x, y, hacia(d.x * s, d.y * s) + r.uniform(-.2, .2), gente[1], r, z)
        else:
            a = r.uniform(0, TAU)
            persona(x, y, a, gente[0], r, z)
            persona(x + .75 * math.cos(a - math.pi / 2), y + .75 * math.sin(a - math.pi / 2), a + math.pi + r.uniform(-.3, .3), gente[0], r, z)


def relojes(r, S):
    """Barrio de los Relojes: callejón torcido que se abre en una plaza chica"""
    ec.foto('suelo', 'assets/isla_brasa/superficies/adoquin_diff.jpg', 2.8, 'b9ab96', .8, relieve=.035, luz=1.6)
    S.caja(-200, 200, -240, 80, -.6, 0, 'suelo')
    c = Calle([(-3, -46, 4.4), (-1, -26, 4.1), (3.5, -8, 3.7), (5., 8, 4.6), (2, 24, 9), (0, 42, 12.5), (-6, 60, 10), (-15, 78, 4), (-20, 110, 4)])
    hilera(c, -1, 'm8 a5.2 m6 r4.6 m11.5 _4 m7 n10 m6.5 a6 m9', 11)
    hilera(c, 1, 'n9.5 m6.4 m9 a5 m12.5 p10 m7.5 r5 m8.5 a5.4 m7', 12)
    dm.poner(COL, torre_reloj(r), Matrix.Translation((11.5, 63, 0)) @ Matrix.Rotation(-.12, 4, 'Z') @ Matrix.Scale(1.2, 4))
    pon(fuente(r), -1.5, 38)
    fondo('m8 a6 m11 p11 m7 n11 r5 m9.5', 13, (-95, 95, 88, 200), lambda x, y: abs(x + 18) < 9 and y < 112)
    fondo('m8 m10 a6', 14, (-80, -26, -20, 70)), fondo('m9 a6 m7', 15, (32, 85, -20, 80))
    for x, y, g in ((-7.5, 30, .9), (-8.6, 35, 1.2), (6.8, 34, -1.1), (7.6, 39.5, -1.3), (4.2, 47, -.4)):
        pon(puesto(r, r.uniform(2.1, 2.9)), x, y, g)
    for x, y in ((-3.6, -20.5), (-4.1, -17.4), (-6.4, 41), (-8, 44)):
        pon(mesa(r), x, y, r.uniform(0, 3))
    T = dm.Pieza()
    tendedero(T, (-3.8, -10, 7.2), (6.4, -7, 6.8), r)
    tendedero(T, (-2, 3, 8.6), (9, 5, 8.2), r, False)
    tendedero(T, (-9, 24, 8), (11, 27, 8.4), r, False)
    tendedero(T, (-5, -27, 7.6), (3.6, -23, 7.4), r, False)
    pon(T.objeto('cuerdas'), 0, 0)
    for x, y in ((2.6, -20), (-1.2, -2), (8.3, 14), (-6.6, 22), (5.2, 52)):
        ec.farola(S, x, -y)
    b1, b2 = modelo('assets/city/landmarks/barrel_03/barrel_03.gltf', .95, 2), modelo('assets/city/opciones/painted_wooden_bench/painted_wooden_bench.gltf', 1.7)
    for x, y in ((2.9, -27), (3.3, -26.2), (2.8, -25.5), (7.4, 3), (-.6, 8.8)):
        suelta(b1, x, y, r.uniform(0, 6))
    suelta(b2, -5.4, 33.6, .4), suelta(b2, 3.4, 36.2, 2.)
    return dict(calle=c, gente=(24, 8, 92), cam=((-1.6, -35.5, 2.35), (2.6, 10, 8.4), 23), muro=250, luz=1.35)


def canales(r, S):
    """Los Canales: agua en vez de calle, puentes y bodegas revueltas con casas angostas"""
    ec.foto('suelo', 'assets/isla_brasa/superficies/adoquin_diff.jpg', 2.4, 'a8866f', .85, relieve=.03, luz=1.7)
    c = Calle([(3, -50, 11), (0, -25, 11), (-2, 0, 11.4), (1, 25, 11), (7, 50, 10.6), (17, 80, 10.6), (30, 115, 10.6)])
    A = dm.Pieza()
    A.caja(-200, 200, -240, 80, -3, -1.5, 'agua')
    pon(A.objeto('agua'), 0, 0)
    n = 60
    for lado in (-1, 1):
        for k in range(n):
            q = []
            for s in (c.largo * k / n, c.largo * (k + 1) / n):
                p, d = c.en(s)
                v = Vector((d.y, -d.x)) * lado
                q.append([(p.x + v.x * m, p.y + v.y * m) for m in (5.8, 6.25, 60)])
            (a0, a1, a2), (b0, b1, b2) = q
            S.cara([(*a1, .0), (*b1, .0), (*b2, .0), (*a2, .0)], 'suelo')
            S.cara([(*a0, .1), (*b0, .1), (*b1, .1), (*a1, .1)], 'L_cantera')
            S.cara([(*a0, -2.5), (*b0, -2.5), (*b0, .1), (*a0, .1)], 'L_piedra', uv=[(k * 2.8, -2.5), (k * 2.8 + 2.8, -2.5), (k * 2.8 + 2.8, .1), (k * 2.8, .1)])
    hilera(c, -1, 'a5.4 n12 a5 a6.4 m7.5 a5.2 _5 p10.5 a5.8 n9.5 a5 a6.2 m8 a5.6 n11 a5 a6 a5.4', 21)
    hilera(c, 1, 'n10.5 a6 a5 p11 a5.6 a6.6 n12.5 _4 a5.2 m9 a5.8 a5 n10 a6.4 a5.2 a5.8 m8 a5', 22)
    for s, a in ((62, 2.4), (112, 2.7)):
        p, d = c.en(s)
        pon(puente(r, 12.6, 4.4, a), p.x, p.y, math.atan2(d.y, d.x) - math.pi / 2)
    bote, vela = modelo('assets/isla/barcos/Boat.glb', 5.2), modelo('assets/isla/barcos/BoatWSail.glb', 6.)
    for s, l, m, g in ((18, -4.3, bote, .05), (26, 4.2, bote, 3.2), (34, -4.2, bote, .1), (45, 4.1, vela, 0), (52, .6, bote, 3.0), (72, -4., bote, 0), (84, 3.9, bote, 3.1)):
        p, d = c.en(s)
        suelta(m, p.x + d.y * l, p.y - d.x * l, math.atan2(d.y, d.x) - math.pi / 2 + g, -1.72)
    for k, (s, l) in enumerate(((58, -1), (37, 1), (44, -1), (55, 1), (75, -1), (80, 1), (95, -1), (100, 1), (122, -1))):
        p, d = c.en(s)
        ec.arbol(S, r, p.x + d.y * l * 7.3, -(p.y - d.x * l * 7.3), r.uniform(4.8, 7.4), ['verde', 'otono', 'verde_o', 'verde'][k % 4])
    for k in range(9):
        s, l = 15 + 13 * k, 1 if k % 2 else -1
        p, d = c.en(s)
        ec.farola(S, p.x + d.y * l * 6.7, -(p.y - d.x * l * 6.7))
    for s, l in ((29, 1), (32.5, 1), (66, -1), (69, -1)):
        p, d = c.en(s)
        pon(mesa(r), p.x + d.y * l * 8.6, p.y - d.x * l * 8.6, r.uniform(0, 3))
    fondo('a6 n11 a5.4 p11 m8 a5.8', 23, (-90, 120, 118, 205), lambda x, y: abs(x - 34) < 14 and y < 135)
    fondo('a6 m9 n10', 24, (-85, -26, -10, 110)), fondo('a6 p11 n10', 25, (38, 110, -10, 100))
    b1 = modelo('assets/city/landmarks/barrel_03/barrel_03.gltf', .95, 2)
    for s, l in ((40, -7), (40.9, -7.3), (41.4, -6.8), (24, 7.2), (24.8, 7.4)):
        p, d = c.en(s)
        suelta(b1, p.x + d.y * l, p.y - d.x * l, 0)
    return dict(calle=c, orillas=True, gente=(26, 14, 120), cam=((-2.2, -37, 3.3), (.5, 20, 6.4), 23), muro=255, luz=.95)


def zoco(r, S):
    """El Zoco: pasaje angosto que se tuerce, lonas chuecas y la cúpula del mercado"""
    ec.foto('suelo', 'assets/isla_brasa/superficies/adoquin_diff.jpg', 3.2, 'd0b48e', .9, relieve=.02, luz=1.7)
    S.caja(-200, 200, -240, 80, -.6, 0, 'suelo')
    c = Calle([(4, -46, 4.6), (2.5, -28, 4.4), (-2, -10, 4.), (-3, 8, 4.6), (1, 24, 8), (3, 42, 13), (16, 60, 6), (30, 84, 4)])
    hilera(c, -1, 't8 t6.5 b7 t10.5 t7 _3 t9 t6.8 t11 b8 t7.4', 31)
    hilera(c, 1, 't9.5 b7.4 t7 t6.6 t11.5 t8 b8.4 t7 t9 t8', 32)
    pon(cupula_zoco(r), -4, 58, .1)
    fondo('t8 t10 b8 t7 t11 t9', 33, (-95, 95, 90, 205), lambda x, y: abs(x - 30) < 8 and y < 100)
    fondo('t8 t10 b8', 34, (-80, -26, -20, 70)), fondo('t9 t7 b8', 35, (32, 85, -20, 80))
    for s, l, g in ((16, -1, 0), (20, 1, 0), (24.5, -1, 0), (33, 1, 0), (37, 1, 0), (41, -1, 0), (52, 1, 0), (60, -1, 0), (66, 1, 0), (71, -1, 0)):
        x, y, a = c.orilla(s, l, 1.15)
        pon(puesto(r, r.uniform(2., 3.2)), x, y, a + r.uniform(-.12, .12))
    for k, s in enumerate((23, 33, 41, 50, 58)):
        p, d = c.en(s)
        n, w, z = 8, r.uniform(2.2, 4.4), r.uniform(4.2, 5.2)
        a, dz = r.uniform(-.35, .35), r.uniform(-.5, .5)
        g = lambda i, m: (p.x + d.y * p.z * (2 * i / n - 1) + d.x * m, p.y - d.x * p.z * (2 * i / n - 1) + d.y * m + a * p.z * (2 * i / n - 1), z + dz * (2 * i / n - 1) - .9 * (1 - (2 * i / n - 1) ** 2) + (.25 if m else 0))
        for i in range(n):
            S.cara([g(i, 0), g(i + 1, 0), g(i + 1, w), g(i, w)], ['T1', 'T4', 'T2', 'T6', 'T3', 'T7'][k])
    palma = modelo('assets/city/palms/palm_tree.glb', 8., 2)
    for x, y, h in ((-7, 33, 0), (12.6, 38, 1), (-9.5, 44, 2)):
        suelta(palma, x, y, h)
    pon(fuente(r), 5, 38)
    for _ in range(26):
        s, l = r.uniform(12, 74), r.choice([-1, 1])
        x, y, a = c.orilla(s, l, r.uniform(.35, .7))
        q = r.uniform(.6, 1.2)
        S.torno(x, -y, [(.1 * q, 0), (.26 * q, .25 * q), (.17 * q, .55 * q), (.13 * q, .62 * q)], r.choice(['barro', 'L_turquesa', 'barro', 'T4']), 14)
    # Tapetes colgados
    for s, l, z in ((19, 1, 3.6), (30, -1, 3.8), (44, 1, 3.7), (45.6, 1, 3.7)):
        x, y, a = c.orilla(s, l, .12)
        P = dm.Pieza()
        m = r.sample(['T1', 'T4', 'T3', 'T7', 'T5', 'T6'], 3)
        for i, (g1, h) in enumerate(((.75, 1.9), (.58, 1.6), (.3, 1.1))):
            P.cara([(-g1, -.04 * (i + 1), z - 1. - h / 2), (g1, -.04 * (i + 1), z - 1. - h / 2), (g1, -.04 * (i + 1), z - 1. + h / 2), (-g1, -.04 * (i + 1), z - 1. + h / 2)], m[i])
        pon(P.objeto('tapete'), x, y, a)
    return dict(calle=c, gente=(30, 8, 86), cam=((3.6, -35.5, 2.35), (-1.2, 6, 7.4), 23), muro=245)


def paseo(r, S):
    """Paseo del Cobre: avenida ancha y arbolada que remata en el teatro"""
    ec.foto('suelo', 'assets/isla_brasa/superficies/adoquin_diff.jpg', 3.2, 'a9a9a6', .92, relieve=.02, luz=1.7)
    S.caja(-200, 200, -240, 80, -.6, 0, 'suelo')
    c = Calle([(0, -60, 21), (0, -20, 21), (0, 20, 21), (0, 60, 24), (0, 80, 30), (0, 120, 34)])
    S.caja(-7.5, 7.5, -50, 60, 0, .16, 'banqueta')
    for s in (-1, 1):
        S.caja(*sorted((s * 16, s * 30)), -50, 60, 0, .16, 'banqueta')
        for a in (7.5, 16):
            S.caja(s * a - .12, s * a + .12, -50, 60, 0, .2, 'L_cantera')
    hilera(c, -1, 'p13 p9.6 a6 p14.5 n11 p10.5 p12.6 _5 p11', 41)
    hilera(c, 1, 'p10 a6.2 p13.6 p11 r6 p12 n12 p14 p10', 42)
    pon(opera(r), 0, 92)
    pon(monumento(r), 0, 26, z=.16)
    fondo('p11 p13 n11 a6 p10 r6', 43, (-110, 110, 128, 210)), fondo('p11 p13 a6', 44, (-95, -44, -20, 120)), fondo('p12 n11 p10', 45, (44, 98, -20, 120))
    for k in range(9):
        for s in (-1, 1):
            y = -38 + 10.5 * k + (3 if s > 0 else 0)
            if abs(y - 26) > 8 and y > -24:
                ec.arbol(S, r, s * 6., -y, r.uniform(4.4, 6.), r.choice(['verde', 'verde', 'verde_o', 'otono']))
            if k % 2:
                ec.farola(S, s * 16.8, -y)
    for x, y in ((-17.6, -30), (-18.4, -26.6), (-17.8, -23), (18, -12), (17.7, -8.4), (-1.8, -28), (2.4, -24), (-1.4, -19), (1.8, -15)):
        pon(mesa(r), x, y, r.uniform(0, 3), .16)
    # Kiosco
    K = dm.Pieza()
    K.torno(0, 0, [(1.6, 0), (1.6, 1.05), (1.75, 1.1), (1.75, 1.2)], 'L_verde', 8)
    K.torno(0, 0, [(1.4, 1.2), (1.4, 2.5)], 'vidrio_luz', 8)
    K.torno(0, 0, [(2.3, 2.45), (2.2, 2.65), (1.2, 3.3), (.7, 3.9), (.25, 4.2), (.05, 5.)], 'L_cobre', 8)
    pon(K.objeto('kiosco'), 3.2, -5, 0, .16)
    banca = modelo('assets/city/opciones/painted_wooden_bench/painted_wooden_bench.gltf', 1.8)
    for x, y, g in ((-3.6, -10, 1.57), (3.7, -20, -1.57), (-3.6, 4, 1.57), (3.6, 9, -1.57)):
        suelta(banca, x, y, g, .16)
    for f, x, y, g in (('blue-sedan-car', -11.6, -24, math.pi), ('yellow-taxi-cab', 11.8, -14, 0), ('brown-hatchback-car', 11.6, 12, 0), ('yellow-taxi-cab', -11.7, 14, math.pi)):
        suelta(modelo(f'assets/vehicles/{f}.glb', 4.7), x, y, g)
    c2 = Calle([(0, -44, 5), (0, 10, 5), (0, 60, 8), (0, 76, 14)])
    return dict(calle=c2, gente=(34, 12, 118), z=.16, cam=((-1.2, -43, 5.2), (.6, 40, 12.5), 23), muro=265)


def caleta(r, S):
    """La Caleta: pueblo de pescadores en terrazas, por fuera, entre la playa y la muralla"""
    A = dm.Pieza()
    A.caja(-900, 900, 26, 900, -2, -.55, 'mar')
    pon(A.objeto('mar'), 0, 0)
    n = 60
    for k in range(n):
        x0, x1 = -150 + 300 * k / n, -150 + 300 * (k + 1) / n
        f = lambda x: -30 + 5 * math.sin(x * .05 + 1) + 2.4 * math.sin(x * .13)
        S.cara([(x0, f(x0) - 14, -2.4), (x1, f(x1) - 14, -2.4), (x1, f(x1), -.25), (x0, f(x0), -.25)], 'arena')
        S.cara([(x0, f(x0), -.25), (x1, f(x1), -.25), (x1, -8, .9), (x0, -8, .9)], 'arena')
    # Terrazas de piedra con sus escaleras
    niveles = [(-8., .9), (9., 4.2), (25., 9.4), (41., 15.4)]
    for (y, z), (y2, z2) in zip(niveles, niveles[1:] + [(76., 16.)]):
        S.caja(-160, 160, -y2, -y, -3, z, 'L_piedra', 'banqueta')
    for (x, y, z0, z1) in ((-3.5, 9., .9, 4.2), (7, 25., 4.2, 9.4), (-6, 41., 9.4, 15.4), (24, 9., .9, 4.2), (-27, 25, 4.2, 9.4)):
        m = 14
        for i in range(m):
            S.caja(x - 1.5, x + 1.5, -y, -y + .34 * (m - i), z0, z0 + (z1 - z0) * (i + 1) / m, 'L_cantera')
    filas = [(14.6, 4.2, 'b9 b7.4 _4 b8 _3 b7.4 b10 _4 a5.4 b7 b9.4 b7.6 _4 b8.6 b7.4 b9', 51, -64), (30.5, 9.4, 'b8 t7 _4 b7 b9.6 t8 _3 b7.4 b8.8 _5 b10 a5.6 b7.4 b9 _4 b7.6 t8', 52, -66), (46.5, 15.4, 'b7.4 _4 b9 b7.6 _4 b8 m8 b10 b7.2 _3 b8.8 t8.4 b7.6 _4 b9 b8', 53, -62)]
    for y, z, lista, sem, x in filas:
        q = random.Random(sem)
        for k, item in enumerate(lista.split()):
            w = float(item[1:])
            yy = y + q.uniform(-1.6, 2.)
            if item[0] == '_':
                P = dm.Pieza()
                ec.arbol(P, q, 0, 0, q.uniform(4.5, 6.5), q.choice(['verde', 'verde_o', 'flor_m']))
                pon(P.objeto('arbol'), x + w / 2, yy + 3, 0, z)
            else:
                pon(casa(item[0], w, sem * 100 + k, False), x + w / 2, yy, q.uniform(-.14, .14), z)
            x += w + q.uniform(.1, 1.3)
    # Cobertizos de madera en la arena
    for x, y, g, w, color in ((-20, -4, .2, 4.4, 'T5'), (15.5, -3, -.15, 6., 'T3')):
        P = dm.Pieza()
        P.caja(-w / 2, w / 2, -5, 0, 0, 2.6, color, sin='')
        P.caja(-.9, .9, 0, .06, 0, 2.1, 'L_madera')
        ec.dos_aguas_frente(P, w, 5, 2.6, 1.7, 0, .4, 'L_teja', 'T2', 'L_madera')
        pon(P.objeto('cobertizo'), x, y, g, .5)
    pon(faro(r), 37, -13, 0, .6)
    bote, vela = modelo('assets/isla/barcos/Boat.glb', 5.4), modelo('assets/isla/barcos/BoatWSail.glb', 6.6)
    for x, y, g, m, z in ((-9, -20, .5, bote, -.15), (-3.6, -18.4, .3, bote, .0), (4.6, -20, -.4, bote, -.1), (-14, -45, 1.2, vela, -.75), (17, -52, -1., vela, -.75), (1, -40, .9, bote, -.7), (30, -38, .2, bote, -.7)):
        suelta(m, x, y, g, z)
    # Muelle
    for k in range(18):
        S.caja(9.3, 11.9, 18 + 1.6 * k, 19.45 + 1.6 * k, .5, .62, 'L_madera')
        if k % 3 == 0:
            for x in (9.4, 11.8):
                S.torno(x, 18.7 + 1.6 * k, [(.13, -3), (.13, 1.3)], 'L_madera', 8)
    T = dm.Pieza()
    for a, b in (((-15, -7, 3.3), (-7, -6.5, 3.4)), ((-7, -6.5, 3.4), (0, -7, 3.2))):
        tendedero(T, a, b, r)
    for x in (-15, -7, 0):
        T.caja(x - .06, x + .06, 6.6, 6.75, .3, 3.4, 'L_madera')
    pon(T.objeto('cuerdas'), 0, 0)
    b1 = modelo('assets/city/landmarks/barrel_03/barrel_03.gltf', .95, 2)
    for x, y in ((11, -11), (11.8, -10.4), (12.2, -11.4), (-17, -8)):
        suelta(b1, x, y, 0, .7)
    c = Calle([(-24, -13, 3), (-8, -14, 4), (6, -13, 4), (28, -11, 3)])
    return dict(calle=c, gente=(15, 0, 50), z=.45, cam=((-9, -54, 6.), (1., 20, 16.5), 25), muro=152, afuera=True, dx=88., luz=.4)


DISTRITOS = {'relojes': relojes, 'canales': canales, 'zoco': zoco, 'paseo': paseo, 'caleta': caleta}


def main():
    global COL
    args = sys.argv[sys.argv.index('--') + 1:]
    op = dict(a[2:].split('=', 1) for a in args[1:] if '=' in a)
    nombre = op['distrito']
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for m in ('cycles', 'io_scene_gltf2'):
        bpy.ops.preferences.addon_enable(module=m)
    ancho = int(op.get('ancho', 1440))
    sc, cam, sol = dm.escena(int(op.get('muestras', 16)), ancho, ancho * 9 // 16)
    sol.rotation_euler = Vector((.55, .34, -.88) if nombre != 'caleta' else (.5, .62, -.62)).to_track_quat('-Z', 'Y').to_euler()
    sc.view_settings.exposure = float(op.get('luz', .75))
    COL = bpy.data.collections.new('distrito')
    sc.collection.children.link(COL)
    r = random.Random(5)
    comunes()
    ec.rayado('tablas_o', '4a2a1c', .35, .5, relieve=.02)
    gente = trae_gente(int(op.get('personas', 14)), r)
    S = dm.Pieza()
    d = DISTRITOS[nombre](r, S)
    # La gente, después del acomodo: por la calle o por las dos orillas del canal
    n, s0, s1 = d['gente']
    if d.get('orillas'):
        for _ in range(n):
            s, l = r.uniform(s0, s1), r.choice([-1, 1])
            p, t = d['calle'].en(s)
            q = l * r.uniform(7.9, 9.9)
            v = r.choice([-1, 1])
            persona(p.x + t.y * q, p.y - t.x * q, hacia(t.x * v, t.y * v), r.choice([gente[1], gente[1], gente[0]]), r)
    else:
        paseantes(d['calle'], n, r, gente, s0, min(s1, d['calle'].largo), d.get('z', 0.))
    muralla(d['muro'], d.get('afuera', False), d.get('dx', 0.))
    S.caja(-1500, 1500, -1200, -200 if not d.get('afuera') else -75, -3, -.08 if not d.get('afuera') else 15.9, 'pasto')
    dm.poner(COL, S.objeto('suelo'), Matrix.Identity(4))
    if 'luz' not in op:
        sc.view_settings.exposure = d.get('luz', .75)
    dm.bruma(9000.)
    dm.mirar(cam, *d['cam'])
    sc.render.filepath = os.path.join(os.path.abspath(args[0]), f'{nombre}.jpg')
    bpy.ops.render.render(write_still=True)


if __name__ == '__main__':
    main()
