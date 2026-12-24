"""Pasa las casas de tools/estilos_casas.py y tools/distritos.py al juego.

Cada distrito tiene su script (tools/ciudad/<distrito>.py) que arma un Catalogo y lo guarda en
assets/ciudad/<distrito>.bin. Se corre con Blender, sin hacer imágenes:

    bash tools/ciudad/turno.sh modelos <distrito>

Una pieza se dibuja con el frente hacia -Y de Blender: u a lo largo, o hacia la calle, z hacia arriba, con el
(0, 0, 0) a media fachada y a nivel del suelo. En el juego el frente queda hacia +Z.

Cada modelo sale en tres niveles: cerca (todo), medio (ventanas planas, sin detalles chicos) y lejos (muros,
techo y ventanas pintadas). La función que lo arma se llama tres veces, así que tiene que dar siempre lo mismo:
su propio random.Random(semilla) y nada global.
"""
import json
import math
import os
import random
import struct
import sys
import zlib

import numpy as np
from mathutils import Vector
from mathutils.geometry import tessellate_polygon

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.dirname(os.path.dirname(AQUI))
sys.path.insert(0, os.path.dirname(AQUI))
import disenos_muralla as dm
import estilos_casas as ec
import distritos as ds

NIVEL = 0
# Área mínima de una cara para que salga en cada nivel
MINIMA = (0., .10, .7)

# ---------------------------------------------------------------- materiales
# Capas de assets/ciudad/capas/: el número es el lugar en la textura del juego (ver tools/ciudad/capas.py)
CAPAS = ['liso', 'cal', 'ladrillo', 'sillar', 'piedra', 'teja', 'rayado', 'adoquin', 'hojas', 'losa', 'madera', 'lamina']
# Metros que mide cada capa a lo ancho y a lo alto
METROS = {'liso': (4, 4), 'cal': (4, 4), 'ladrillo': (1.92, 1.2), 'sillar': (4.4, 3.36), 'piedra': (2.6, 2.6), 'teja': (3.4, 3.4), 'rayado': (1.76, 3.5),
          'adoquin': (3., 3.), 'hojas': (1.6, 1.6), 'losa': (3., 3.), 'madera': (1.2, 2.4), 'lamina': (2.4, 4.8)}
NORMAL, MURO, LUZ, VIDRIO, AGUA, TELA, HOJA = range(7)


def _rgb(c):
    return tuple(int(c[i:i + 2], 16) for i in (0, 2, 4))


def material(nombre, color, capa='liso', rug=.85, metal=0., clase=NORMAL, metros=None):
    """Da de alta un material del juego. clase: MURO acepta el tinte de cada casa, LUZ prende de noche, VIDRIO,
    AGUA, TELA y HOJA (se mueven con el viento)"""
    dm._mats[nombre] = dict(color=_rgb(color), capa=CAPAS.index(capa), rug=rug, metal=metal, clase=clase, metros=metros or METROS[capa])


def _es_muro(n):
    return n.startswith(('cal', 'fach', 'cantera', 'encalado', 'enc_', 'tierra'))


def _cal(nombre, color, rug=.9):
    material(nombre, color, 'cal', rug, clase=MURO if _es_muro(nombre) else NORMAL)


def _liso(nombre, color, rug=.6, metal=0., manchas=None):
    n = nombre.lower()
    if 'madera' in n or n == 'tronco':
        return material(nombre, color, 'madera', rug)
    tela = n.startswith('lona') or (len(nombre) == 2 and nombre[0] == 'T')
    material(nombre, color, 'liso', rug, metal, TELA if tela else NORMAL)


def _ladrillo(nombre, color, junta, bw, bh, mortero=.012, var=.16, rug=.88, relieve=.02):
    capa = 'ladrillo' if bw < .4 else 'piedra' if bw < .9 else 'sillar'
    m = {'ladrillo': (8 * bw, 16 * bh), 'piedra': METROS['piedra'], 'sillar': (4 * bw, 8 * bh)}[capa]
    material(nombre, color, capa, rug, clase=MURO if _es_muro(nombre) else NORMAL, metros=m)


def _foto(nombre, archivo, metros, tinte, mezcla=.5, rug=.85, relieve=.05, luz=1.):
    capa = next((c for k, c in (('teja', 'teja'), ('piedra', 'piedra'), ('adoquin', 'adoquin'), ('pavement', 'losa'), ('concrete', 'losa')) if k in archivo), 'cal')
    material(nombre, tinte, capa, rug, metros=(metros, metros))


def _rayado(nombre, color, paso, rug=.5, metal=0., relieve=.05, manchas=None):
    if metal > .2 or paso >= .45 and 'tabla' not in nombre:
        return material(nombre, color, 'lamina', rug, min(metal, .35), metros=(4 * paso, 8 * paso))
    material(nombre, color, 'rayado', rug, metal, metros=(8 * paso, 16 * paso))


def _hojas(nombre, a, b):
    x, y = _rgb(a), _rgb(b)
    material(nombre, '%02x%02x%02x' % tuple((p * 2 + q * 3) // 5 for p, q in zip(x, y)), 'hojas', .8, clase=HOJA)


def _vidrios():
    material('vidrio', '2b3d48', rug=.12, metal=.1, clase=VIDRIO)
    material('vidrio2', '3c5059', rug=.12, metal=.1, clase=VIDRIO)
    material('vidrio_luz', '7d6a4c', rug=.2, clase=LUZ)


class _Nada:
    """Se traga las instrucciones de nodos de Blender: aquí no hacen falta"""
    def __getattr__(self, _): return _Nada()
    def __call__(self, *_, **__): return _Nada()
    def __getitem__(self, _): return _Nada()
    def __setitem__(self, *_): pass


def _base(nombre, rug=.85, metal=0.):
    material(nombre, '24443f', rug=rug, metal=metal, clase=AGUA if 'agua' in nombre else NORMAL)
    return _Nada(), _Nada()


for _n in ('cal', 'liso', 'ladrillo', 'foto', 'rayado', 'hojas', 'vidrios', 'base'):
    setattr(ec, _n, globals()['_' + _n])
ec.ruido = lambda *_, **__: _Nada()
dm.nodo = lambda *_, **__: _Nada()
dm.lin = lambda *_, **__: None


# ---------------------------------------------------------------- piezas por nivel
class Pieza(dm.Pieza):
    def torno(self, u, o, perfil, mat, n=40, a0=0., a1=math.tau, giro=0., liso=None):
        liso = n >= 16 if liso is None else liso
        tope = (24, 10, 6)[NIVEL]
        if n > tope and abs(a1 - a0) > 3:
            n = tope
        if NIVEL == 2 and len(perfil) > 5:
            # Sólo lo que da la silueta: los extremos y los quiebres más grandes
            p = [Vector(q) for q in perfil]
            peso = sorted(range(1, len(p) - 1), key=lambda i: -abs((p[i] - p[i - 1]).cross(p[i + 1] - p[i])))[:4] if len(p[0]) == 3 else \
                sorted(range(1, len(p) - 1), key=lambda i: -abs((p[i].x - p[i - 1].x) * (p[i + 1].y - p[i].y) - (p[i].y - p[i - 1].y) * (p[i + 1].x - p[i].x)))[:4]
            perfil = [perfil[i] for i in [0] + sorted(peso) + [len(p) - 1]]
        super().torno(u, o, perfil, mat, n, a0, a1, giro, liso)

    def tubo(self, pts, radios, mat, n=16, rec=None):
        if NIVEL == 2 and max(radios) < .15:
            return
        super().tubo(pts, radios, mat, min(n, (10, 5, 4)[NIVEL]), rec)

    def vano(self, u0, u1, z0, z1, o, uc, w, zi, zs, mat, fondo, hondo, arco='medio', dentro=None, n=14, sill=None):
        if NIVEL == 0:
            return super().vano(u0, u1, z0, z1, o, uc, w, zi, zs, mat, fondo, hondo, arco, dentro, 10 if arco != 'recto' else 1, sill)
        # De lejos la ventana va pintada sobre el paño entero
        q = lambda u, z, oo: (u, -oo, z)
        self.cara([q(u0, z0, o), q(u1, z0, o), q(u1, z1, o), q(u0, z1, o)], mat)
        h, sube = w / 2, {'medio': w / 2, 'ojiva': w * .866, 'bajo': w * .175}.get(arco, 0.)
        zi = max(zi, z0 + .02)
        P = [(uc - h, zi), (uc + h, zi), (uc + h, zs)]
        if sube:
            P += [(uc + h * .7, zs + sube * .7), (uc, zs + sube), (uc - h * .7, zs + sube * .7)] if NIVEL == 1 else [(uc, zs + sube)]
        P.append((uc - h, zs))
        self.cara([q(u, min(z, z1 - .02), o + .03) for u, z in P], fondo or 'sombra')

    def rosca(self, uc, w, zs, o, grueso, sale, mat, arco='medio', n=16, zi=None):
        if NIVEL == 0:
            super().rosca(uc, w, zs, o, grueso, sale, mat, arco, min(n, 12), zi)

    def objeto(self, nombre):
        return self


dm.Pieza = Pieza
def follaje(P, q, x, o, z, R, mat, aplasta=.8, hojas=1.):
    """Bola de hojas: redonda, con bultos suaves y hojas que asoman para que la orilla no salga recta. q: su propio
    azar. hojas: 0 sin puntas. Lo que no es de hojas (piedras, frutas) sale liso"""
    n, m, puntas = next(c[1:] for c in (((.13, 4, 2, 0), (.22, 5, 3, 0), (.4, 7, 4, 5), (.8, 8, 5, 8), (1.5, 9, 6, 8), (99, 10, 7, 10)),
                                        ((.8, 6, 3, 0), (1.5, 7, 4, 0), (99, 8, 5, 0)), ((99, 6, 4, 0),))[NIVEL] if R < c[0])
    verde = dm._mats[mat]['clase'] == HOJA if mat in dm._mats else False
    f = [q.uniform(0, math.tau) for _ in range(5)]
    c = (x, -o, z)

    def en(t, a, k=1.):
        d = R * k * (1 + .09 * math.sin(3 * a + f[0]) * math.sin(2 * t + f[1]) + .07 * math.sin(2 * a + f[2]) * math.sin(3 * t + f[3]))
        return (x + d * math.sin(t) * math.cos(a), -o + d * math.sin(t) * math.sin(a), z + d * aplasta * math.cos(t))

    pts, caras = [en(math.pi, 0.)], []
    for i in range(1, m):
        for k in range(n):
            pts.append(en(math.pi * (1 - i / m), math.tau * (k + .5 * (i % 2)) / n + f[4], q.uniform(.95, 1.05)))
    pts.append(en(0., 0.))
    for k in range(n):
        j = (k + 1) % n
        caras.append((0, 1 + j, 1 + k))
        for i in range(m - 2):
            a, b, s = 1 + i * n, 1 + (i + 1) * n, i % 2
            # Los anillos van corridos medio lado: triángulos parejos, sin meridianos que se noten
            caras += [(a + k, a + j, b + k), (a + j, b + j, b + k)] if s else [(a + k, a + j, b + j), (a + k, b + j, b + k)]
        caras.append((1 + (m - 2) * n + k, 1 + (m - 2) * n + j, len(pts) - 1))
    if verde:
        for _ in range(int(puntas * hojas)):
            t, a = math.acos(q.uniform(-.7, .97)), q.uniform(0, math.tau)
            b, giro, l = en(t, a, .93), q.uniform(0, math.tau), max(.1, min(.34, R * .34)) * q.uniform(.8, 1.25)
            d = Vector((math.sin(t) * math.cos(a), math.sin(t) * math.sin(a), math.cos(t)))
            e = d.orthogonal().normalized()
            e = e * math.cos(giro) + d.cross(e) * math.sin(giro)
            w = d.cross(e) * l * .42
            b, sale = Vector(b), (e * .8 + d * .6) * l
            k = len(pts)
            pts += [tuple(b + w), tuple(b + sale * 1.15), tuple(b - w)]
            caras.append((k, k + 1, k + 2))
    uvs = []
    for cara in caras:
        # Cada cara toma la textura desde donde mira, para que las hojas no se estiren
        v = [abs(sum(pts[i][e] for i in cara) / len(cara) - c[e]) * (1, 1, 1.15)[e] for e in range(3)]
        a, b = ((1, 2), (0, 2), (0, 1))[v.index(max(v))]
        uvs.append([(pts[i][a] * 1.3, pts[i][b] * 1.3) for i in cara])
    P.malla(pts, caras, mat, uvs, True)


def gasta(r, veces, a=.72, b=1.18):
    """Las bolas de antes sacaban un número por vértice: se sigue sacando para que las casas salgan iguales"""
    s = 0.
    for _ in range(veces):
        s = r.uniform(a, b)
    return random.Random(int(s * 1e9))


def _bola_nivel(P, r, x, o, z, R, mat, n=10):
    """Las matas chicas desaparecen de lejos; las grandes pierden lados. Siempre gasta el mismo azar"""
    n = 4 if R < .27 else min(n, 8)
    q = gasta(r, (n // 2 + 2) * n)
    if R >= (0, .3, .9)[NIVEL]:
        follaje(P, q, x, o, z, R * .95, mat)


ec.bola = _bola_nivel


# ---------------------------------------------------------------- de pieza a arreglos
def _arreglos(P, nivel):
    V = np.array(P.v, dtype=np.float64).reshape(-1, 3)
    pos, nor, uv, c0, c1 = [], [], [], [], []
    suaves = {}
    k = 0
    normales = []
    for f in P.f:
        n = Vector((0, 0, 0))
        p = [Vector(V[i]) for i in f]
        for i in range(1, len(p) - 1):
            n += (p[i] - p[0]).cross(p[i + 1] - p[0])
        normales.append(n)
    for f, n, s in zip(P.f, normales, P.liso):
        if s:
            for i in f:
                suaves[i] = suaves.get(i, Vector((0, 0, 0))) + n
    minima = MINIMA[nivel]
    for f, m, s, n in zip(P.f, P.m, P.liso, normales):
        uvs = P.uv[k:k + len(f)]
        k += len(f)
        area = n.length / 2
        if area < 1e-6 or (area < minima and not s) or (s and area < minima * .25):
            continue
        n = n.normalized()
        if len(f) == 3:
            tris = [(0, 1, 2)]
        elif len(f) == 4:
            tris = [(0, 1, 2), (0, 2, 3)]
        else:
            tris = tessellate_polygon([[Vector(V[i]) for i in f]])
        mat = dm._mats[m] if m in dm._mats else None
        if mat is None:
            raise KeyError(f'Falta dar de alta el material {m!r}')
        w, h = mat['metros']
        a = (*mat['color'], 255)
        b = (mat['capa'], int(mat['rug'] * 255), int(mat['metal'] * 255), mat['clase'])
        for t in tris:
            for i in t:
                x, y, z = V[f[i]]
                pos.append((x, z, -y))
                q = suaves[f[i]].normalized() if s else n
                nor.append((q.x, q.z, -q.y))
                uv.append((uvs[i][0] / w, -uvs[i][1] / h))
                c0.append(a), c1.append(b)
    if not pos:
        pos, nor, uv, c0, c1 = [(0, 0, 0)] * 3, [(0, 1, 0)] * 3, [(0, 0)] * 3, [(0, 0, 0, 255)] * 3, [(0, 0, 0, 0)] * 3
    return (np.round(np.array(pos, '<f4'), 3), np.round(np.array(nor, '<f4'), 2), np.round(np.array(uv, '<f4'), 3), np.array(c0, 'u1'), np.array(c1, 'u1'))


class Catalogo:
    def __init__(self, distrito):
        self.id, self.modelos, self.bloques, self.total = distrito, {}, [], 0

    def modelo(self, nombre, arma, choque='caja', cimiento='L_piedra', hundido=3., grupo='casa'):
        """arma() regresa una Pieza, igual cada vez que se llama.
        choque: 'caja' (la planta de la casa), 'malla' (sigue la forma: puentes, arcos, escaleras), None, o una lista
        de cajas (u0, u1, o0, o1, z0, z1). cimiento: material de la base que baja `hundido` metros para que en las
        lomas no quede en el aire; None si no lleva"""
        global NIVEL
        niveles, tris = [], []
        for NIVEL in range(3):
            random.seed(1)
            P = arma()
            if NIVEL == 0:
                v = np.array(P.v)
                bajo = v[v[:, 2] < min(3., v[:, 2].max())]
                # La planta: lo que toca el suelo, sin toldos ni macetas sueltas
                u0, u1 = np.percentile(bajo[:, 0], [.3, 99.7])
                o0, o1 = -bajo[:, 1].max(), -bajo[:, 1].min()
                if grupo != 'unico':
                    o1 = min(o1, .35)
                alto = float(v[:, 2].max())
                todo = [float(v[:, 0].min()), float(v[:, 0].max()), float(-v[:, 1].max()), float(-v[:, 1].min())]
            if cimiento:
                P.caja(u0 + .06, u1 - .06, o0 + .06, (o1 if grupo == 'unico' else min(o1, 0)) - .04, -hundido, .03, cimiento, sin='t')
            A = _arreglos(P, NIVEL)
            crudo = b''.join(a.tobytes() for a in A)
            niveles.append([self.total, len(crudo), len(A[0])])
            self.bloques.append(crudo)
            self.total += len(crudo)
            tris.append(len(A[0]) // 3)
        NIVEL = 0
        cajas = choque
        if choque == 'caja':
            cajas = [[float(u0), float(u1), float(o0), float(o1) if grupo == 'unico' else min(float(o1), .05), -.5, alto * .92]]
        self.modelos[nombre] = dict(niveles=niveles, planta=[float(u0), float(u1), float(o0), float(o1)], todo=todo, alto=alto, choque=cajas, grupo=grupo)
        print(f'MODELO {nombre} {u1 - u0:.1f}x{o1 - o0:.1f}x{alto:.1f} m, triangulos {tris}')
        return self.modelos[nombre]

    def casa(self, letra, ancho, semilla, tienda=None, grupo=None, nombre=None):
        """Una casa de tools/distritos.py: m madera, p piedra y cobre, a angosta, b blanca, t tierra, n bodega, r torre"""
        n = nombre or f'{letra}{ancho:g}_{semilla}'
        return self.modelo(n, lambda: ds.casa(letra, ancho, semilla, tienda), grupo=grupo or letra)

    def guarda(self):
        datos = b''.join(self.bloques)
        cabeza = json.dumps(dict(modelos=self.modelos, largo=len(datos)), separators=(',', ':')).encode()
        ruta = os.path.join(RAIZ, 'assets', 'ciudad', self.id + '.bin')
        with open(ruta + '.tmp', 'wb') as f:
            z = zlib.compress(datos, 9)
            f.write(b'CIUD' + struct.pack('<II', len(cabeza), len(z)) + cabeza + z)
        os.replace(ruta + '.tmp', ruta)
        t = [sum(m['niveles'][k][2] for m in self.modelos.values()) // 3 // max(1, len(self.modelos)) for k in range(3)]
        print(f'GUARDADO {self.id}: {len(self.modelos)} modelos, promedio de triangulos {t}, {os.path.getsize(ruta) / 1e6:.1f} MB')


# Los materiales comunes (piedra, oro, lonas, frutas, agua) quedan listos para todos
ds.comunes()
material('sombra', '15130f')
