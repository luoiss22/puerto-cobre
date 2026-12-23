"""Los demás helicópteros que se pueden pilotar, hechos sobre el de vinish.dev (tools/arma_heli.py).

Cada uno cambia fuselaje, cola, tren y equipo. Mula, el carguero de dos rotores, es propio y solo toma las palas.

blender --background --factory-startup --python tools/arma_flota.py -- CARPETA_DE_TRABAJO [modelo ...]
"""
import math
import os
import sys

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector, noise
from mathutils.bvhtree import BVHTree

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import arma_coches as c  # noqa: E402
import arma_heli as h  # noqa: E402

V = Vector


def tubo(a, b, r, G, color, material="metal", lados=10):
    a, b = V(a), V(b)
    m = Matrix.Translation((a + b) / 2) @ (b - a).to_track_quat("Z", "Y").to_matrix().to_4x4()
    return h.solido("cylinder", G[material], color, m, vertices=lados, radius=r, depth=(b - a).length)


def huevo(centro, medidas, G, color, material="laca", giro=None):
    m = Matrix.Translation(centro) @ (giro or Matrix.Identity(4)) @ Matrix.Diagonal((*medidas, 1))
    return h.solido("uv_sphere", G[material], color, m, segments=24, ring_count=14, radius=1)


def malla(nombre, vs, fs, material, color):
    me = bpy.data.meshes.new(nombre)
    me.from_pydata([tuple(v) for v in vs], [], fs)
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new(nombre, me)
    bpy.context.scene.collection.objects.link(o)
    me.materials.append(material)
    c.elige(o)
    bpy.ops.object.shade_smooth_by_angle(angle=math.radians(35))
    c.tinta(me, c.lineal(color))
    return o


def placa(puntos, grosor, G, color, plano="yz", en=0.0, material="laca"):
    """Aleta plana: contorno en el plano dado, con los cantos suavizados."""
    arma = {"yz": lambda u, w, s: V((en + s, u, w)), "xy": lambda u, w, s: V((u, w, en + s))}[plano]
    n = len(puntos)
    vs = [arma(u, w, s * grosor / 2) for s in (-1, 1) for u, w in puntos]
    fs = [tuple(range(n)), tuple(range(n, 2 * n))] + [(k, (k + 1) % n, n + (k + 1) % n, n + k) for k in range(n)]
    o = malla("Placa", vs, fs, G[material], color)
    m = o.modifiers.new("b", "BEVEL")
    m.width, m.segments = grosor * 0.35, 2
    bpy.ops.object.modifier_apply(modifier="b")
    bpy.ops.object.shade_smooth_by_angle(angle=math.radians(35))
    c.tinta(o.data, c.lineal(color))
    return o


def loft(secciones, G, color, eje="y", n=32, material="laca"):
    """Cuerpo por secciones superelípticas. eje y: (y, medio ancho, z abajo, z arriba, p); eje z: (z, y centro, medio largo, medio ancho, p)."""
    vs, fs = [], []
    for s in secciones:
        for k in range(n):
            a = math.tau * (k + 0.5) / n
            ca, sa, e = math.cos(a), math.sin(a), 2 / s[4]
            u, w = math.copysign(abs(ca) ** e, ca), math.copysign(abs(sa) ** e, sa)
            vs.append((u * s[1], s[0], (s[2] + s[3]) / 2 + w * (s[3] - s[2]) / 2) if eje == "y" else (w * s[3], s[1] + u * s[2], s[0]))
    for i in range(len(secciones) - 1):
        fs += [(i * n + k, i * n + (k + 1) % n, (i + 1) * n + (k + 1) % n, (i + 1) * n + k) for k in range(n)]
    fs += [tuple(range(n)), tuple(range(len(vs) - n, len(vs)))]
    return malla("Loft", vs, fs, G[material], color)


def rueda(x, y, r, ancho, G):
    m = Matrix.Translation((x, y, r)) @ Matrix.Rotation(math.pi / 2, 4, "Y")
    llanta = h.solido("cylinder", G["mate"], "17181a", m, vertices=20, radius=r, depth=ancho)
    b = llanta.modifiers.new("b", "BEVEL")
    b.width, b.segments = ancho * 0.25, 2
    bpy.ops.object.modifier_apply(modifier="b")
    c.tinta(llanta.data, c.lineal("17181a"))
    return [llanta, h.solido("cylinder", G["metal"], "9aa0a5", m, vertices=14, radius=r * 0.55, depth=ancho + 0.02)]


def palas(partes, n, largo=1.0, punta="f2c230"):
    """Rehace las palas con otra cantidad a partir de una sola."""
    vacio, o, buje = partes
    me = o.data
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.calc_center_median().x < 0.2 or abs(f.calc_center_median().y) > 0.2], context="FACES")
    base = bm.verts[:] + bm.edges[:] + bm.faces[:]
    bmesh.ops.scale(bm, vec=(largo, 1, 1), verts=bm.verts[:])
    for k in range(1, n):
        d = bmesh.ops.duplicate(bm, geom=base)
        bmesh.ops.rotate(bm, cent=(0, 0, 0), matrix=Matrix.Rotation(math.tau * k / n, 3, "Z"), verts=[x for x in d["geom"] if isinstance(x, bmesh.types.BMVert)])
    bm.to_mesh(me)
    bm.free()
    return partes


def detalles(b, texto, tam, letra, matricula=None, letra_cola="f4ead6", y_mat=-3.75, z_mat=1.965, puertas=True, z_texto=1.37, y_texto=None):
    """Puertas marcadas, manijas, letrero y matrícula de los dos costados."""
    G, arbol, ventana = b["G"], b["arbol"], b["ventana"]
    y0, y1, z1 = ventana[:, 1].max(), ventana[:, 1].min(), ventana[:, 2].max()
    medio, piso, extra = b.get("medio", (y0 + y1) / 2), 1.02, []
    for s in (-1, 1):
        if puertas:
            extra.append(h.trazo([(medio, piso), (medio, z1 + 0.03), (y0 + 0.03, z1 + 0.03)], 0.014, s, arbol, G["laca"]))
            extra.append(h.trazo([(y0 + 0.03, piso), (medio, piso), (y1 - 0.05, piso), (y1 - 0.05, z1 + 0.03), (medio, z1 + 0.03)], 0.014, s, arbol, G["laca"]))
            for y in (medio + 0.12, y1 + 0.08):
                pos, *_ = arbol.ray_cast(V((s * 2.5, y, 1.58)), V((-s, 0, 0)), 2.4)
                if pos:
                    extra.append(c.bloque("Manija", (0.03, 0.13, 0.03), V((pos.x + s * 0.012, y, 1.58)), G["metal"], "8d9398"))
        if texto:
            extra.append(c.letrero(texto, tam, letra, s, medio if y_texto is None else y_texto, z_texto, arbol, G["laca"]))
        if matricula:
            extra.append(c.letrero(matricula, 0.17, letra_cola, s, y_mat, z_mat, arbol, G["laca"]))
    return extra


def abajo(b, y):
    return b["arbol"].ray_cast(V((0, y, 0.1)), V((0, 0, 1)))[0].z


def arriba(b, y):
    return b["arbol"].ray_cast(V((0, y, 5)), V((0, 0, -1)))[0].z


def antena(b, y, alto):
    return c.bloque("Antena", (0.012, 0.08, alto), V((0, y, arriba(b, y) + alto / 2 - 0.01)), b["G"]["mate"], "1a1c1f")


def camara(b, y, x=0.0, color="1d2024"):
    G, z = b["G"], abajo(b, y) - 0.13
    return [huevo((x, y, z), (0.18, 0.18, 0.18), G, color), h.solido("cylinder", G["laca"], "0a2a3a", Matrix.Translation((x, y + 0.15, z - 0.03)) @ Matrix.Rotation(math.radians(-100), 4, "X"), vertices=14, radius=0.075, depth=0.06)]


def faro(b, y):
    G, z = b["G"], abajo(b, y) - 0.2
    eje = Matrix.Translation((0, y + 0.02, z)) @ Matrix.Rotation(math.radians(-60), 4, "X")
    return [c.bloque("Soporte", (0.09, 0.09, 0.3), V((0, y, z + 0.13)), G["mate"], "1a1c1f"), h.solido("cylinder", G["mate"], "1d2024", eje, vertices=20, radius=0.17, depth=0.3),
        h.solido("cylinder", G["laca"], "fff4d2", eje @ Matrix.Translation((0, 0, 0.15)), vertices=20, radius=0.145, depth=0.02)]


def alarga(k, ancho=1.0, morro=1.0):
    """Estira la cabina de pasajeros k veces y recorre la cola; ensancha y afila el morro."""
    def mapa(p):
        y = p.y
        if y < 0.5:
            y = 0.5 - (0.5 - max(y, -0.95)) * k + min(0.0, y + 0.95)
        elif y > 0.75:
            y = 0.75 + (y - 0.75) * morro
        return V((p.x * ancho, y, p.z))
    return mapa


def limpia_cola(b):
    for o in b["cola"][1:]:
        bpy.data.objects.remove(o)
    bpy.data.objects.remove(b["cola"][0])
    b["cola"] = []


def ejecutivo():
    """Obsidiana: morro largo, ruedas carenadas y rotor de cola dentro de un anillo."""
    datos = dict(alto="121417", franja="b58a3c", panza="23262b", motor="121417", cola="121417", deriva="121417")
    fuera = lambda n, p: n == "Aluminium" or p.y < -5.35 or (n == "Black_Plastic" and p.z < 0.6) or (n == "Paint_White" and p.y < -5.0 and abs(p.x) > 0.3)
    b = h.prepara(datos, fuera, alarga(1.35, 1.04, 1.32), vidrio=((0.03, 0.04, 0.05), 0.55))
    G = b["G"]
    corre = -0.35 * 1.45
    yc, zc = -6.35 + corre, 2.02
    extra = [h.solido("torus", G["laca"], "121417", Matrix.Translation((0, yc, zc)) @ Matrix.Rotation(math.pi / 2, 4, "Y") @ Matrix.Diagonal((1, 1, 1.25, 1)), major_radius=0.62, minor_radius=0.115, major_segments=36, minor_segments=12)]
    extra += [h.solido("torus", G["laca"], "b58a3c", Matrix.Translation((0, yc, zc)) @ Matrix.Rotation(math.pi / 2, 4, "Y") @ Matrix.Diagonal((1, 1, 1.5, 1)), major_radius=0.55, minor_radius=0.05, major_segments=36, minor_segments=8)]
    extra.append(placa([(yc + 0.55, zc + 0.45), (yc - 0.35, zc + 1.45), (yc - 0.85, zc + 1.45), (yc - 0.62, zc + 0.3), (yc, zc + 0.6)], 0.1, G, "121417"))
    extra.append(placa([(yc + 0.3, zc - 0.5), (yc - 0.45, zc - 0.42), (yc - 0.6, zc - 0.95), (yc - 0.3, zc - 0.95)], 0.08, G, "b58a3c"))
    # La viga llega hasta el anillo
    extra.append(tubo((0, -5.2 + corre, 1.98), (0, yc + 0.6, zc), 0.115, G, "121417", "laca", 18))
    ye = -4.95 + corre
    extra.append(placa([(-1.15, ye - 0.35), (-1.15, ye - 0.05), (0, ye + 0.12), (1.15, ye - 0.05), (1.15, ye - 0.35), (0, ye - 0.35)], 0.05, G, "121417", "xy", 1.98))
    for s in (-1, 1):
        extra.append(placa([(ye + 0.05, 1.75), (ye - 0.3, 2.45), (ye - 0.52, 2.45), (ye - 0.42, 1.75)], 0.04, G, "b58a3c", en=s * 1.15))
        # Barquillas del tren principal
        extra.append(huevo((s * 0.86, -0.75, 0.62), (0.24, 0.95, 0.2), G, "121417"))
        extra += rueda(s * 0.9, -0.95, 0.27, 0.17, G)
        extra.append(tubo((s * 0.86, -0.85, 0.6), (s * 0.86, -0.95, 0.27), 0.045, G, "9aa0a5"))
    for s in (-1, 1):
        extra += rueda(s * 0.11, 1.65, 0.2, 0.1, G)
    extra.append(tubo((0, 1.55, 0.85), (0, 1.65, 0.2), 0.045, G, "9aa0a5"))
    extra += detalles(b, "OBSIDIANA", 0.2, "d9b25f", "XB-ORO", "d9b25f", y_mat=-3.9)
    extra.append(antena(b, -3.0, 0.16))
    limpia_cola(b)
    # Rotor de cola de ocho palas cortas
    vacio = bpy.data.objects.new("TailRotor", None)
    bpy.context.scene.collection.objects.link(vacio)
    vacio.location = (0, yc, zc - h.PATINES)
    aspas = []
    for k in range(8):
        a = math.tau * k / 8
        aspas.append(h.solido("cube", G["laca"], "2a2e33", Matrix.Rotation(a, 4, "X") @ Matrix.Translation((0, 0, 0.3)) @ Matrix.Rotation(0.6, 4, "Z") @ Matrix.Diagonal((0.02, 0.09, 0.44, 1)), size=1))
    aspas = c.junta(aspas, "Palas cola")
    buje = huevo((0, 0, 0), (0.13, 0.12, 0.12), G, "b58a3c")
    buje.name = "Buje cola"
    aspas.parent = buje.parent = vacio
    # Tirantes que sostienen el buje
    for a in (0.3, 0.3 + math.tau / 3, 0.3 + 2 * math.tau / 3):
        extra.append(tubo((-0.06, yc, zc), (-0.06, yc + 0.6 * math.cos(a), zc + 0.6 * math.sin(a)), 0.025, G, "3a3f45"))
    h.guarda("obsidiana", b["cuerpo"], extra, palas(b["rotores"], 5) + [vacio, aspas, buje])


def rescate():
    """Gaviota: cabina larga, flotadores de emergencia, malacate y faro."""
    datos = dict(alto="d8401f", franja="f4f5f3", panza="f4f5f3", motor="d8401f", cola="f4f5f3", deriva="d8401f")
    b = h.prepara(datos, None, alarga(1.95, 1.12))
    G = b["G"]
    atras = -0.95 * 1.45
    extra = detalles(b, "RESCATE", 0.4, "ffffff", "PC-RES 1", "d8401f", y_mat=-3.6 + atras)
    for s in (-1, 1):
        for y0, y1 in ((1.75, 0.55), (0.3, -0.9), (-1.15, -2.1)):
            extra.append(h.solido("uv_sphere", G["mate"], "f2b51d", Matrix.Translation((s * 1.26, (y0 + y1) / 2, 0.24)) @ Matrix.Diagonal((0.17, abs(y1 - y0) / 2, 0.17, 1)), segments=16, ring_count=10, radius=1))
        extra.append(c.bloque("Estribo", (0.16, 1.6, 0.022), V((s * 1.1, -0.2, 0.115)), G["mate"], "15171a"))
        # Placas en las puntas del estabilizador
        ye = -5.62 + atras
        extra.append(placa([(ye + 0.35, 1.7), (ye - 0.1, 2.5), (ye - 0.38, 2.5), (ye - 0.3, 1.7)], 0.045, G, "d8401f", en=s * 0.95))
    # Malacate sobre la puerta derecha
    x, _, _, _ = b["arbol"].ray_cast(V((2.5, -0.15, 2.3)), V((-1, 0, 0)), 2.4)
    extra += [tubo((x.x - 0.15, -0.15, 2.5), (x.x + 0.42, -0.15, 2.5), 0.055, G, "f2b51d", "laca"), tubo((x.x + 0.34, -0.42, 2.44), (x.x + 0.34, 0.12, 2.44), 0.12, G, "2a2e33", "mate", 16),
        tubo((x.x + 0.34, -0.15, 2.4), (x.x + 0.34, -0.15, 1.75), 0.012, G, "9aa0a5"), h.solido("torus", G["metal"], "9aa0a5", Matrix.Translation((x.x + 0.34, -0.15, 1.69)) @ Matrix.Rotation(math.pi / 2, 4, "Y"), major_radius=0.05, minor_radius=0.014, major_segments=14, minor_segments=6)]
    extra += faro(b, 1.55) + camara(b, 0.95) + [antena(b, -3.2, 0.2), antena(b, 0.55, 0.16)]
    h.guarda("gaviota", b["cuerpo"], extra, palas(b["rotores"], 5, 1.08) + b["cola"])


def militar():
    """Jaguar: camuflaje mate, alas cortas con cohetes, ametralladora bajo el morro y dos derivas."""
    tonos = [c.lineal(x) for x in ("4c5433", "2f3724", "6b6243")]

    def camo(n, p, color):
        if not n.startswith("Paint"):
            return color
        q = p.center
        a = noise.noise(V((q.x * 0.9 + 7, q.y * 0.75, q.z * 1.1)))
        return tonos[1] if a > 0.16 else tonos[2] if a < -0.2 else tonos[0]

    datos = dict(alto="4c5433", franja="4c5433", panza="4c5433", motor="4c5433", cola="4c5433", deriva="4c5433")
    b = h.prepara(datos, None, alarga(1.6, 1.08, 1.12), camo, ((0.05, 0.07, 0.06), 0.5))
    G = b["G"]
    laca = c.principled(G["laca"])
    laca.inputs["Coat Weight"].default_value, laca.inputs["Roughness"].default_value = 0.0, 0.75
    atras = -0.6 * 1.45
    extra = detalles(b, "EJÉRCITO", 0.22, "12150d", "EPC-301", "12150d", y_mat=-3.6 + atras, z_texto=1.5, y_texto=-0.3)
    verde, negro = "4c5433", "1a1c1a"
    for s in (-1, 1):
        extra.append(placa([(s * 0.75, 0.05), (s * 1.95, -0.2), (s * 1.95, -0.75), (s * 0.75, -0.95)], 0.09, G, verde, "xy", 1.28))
        for x, r, l in ((1.35, 0.17, 1.35), (1.8, 0.12, 1.5)):
            extra.append(c.bloque("Pilon", (0.06, 0.5, 0.16), V((s * x, -0.45, 1.18)), G["laca"], verde))
            extra.append(tubo((s * x, -0.45 - l / 2, 1.1 - r), (s * x, -0.45 + l / 2, 1.1 - r), r, G, "3a4129", "laca", 18))
            extra.append(tubo((s * x, -0.45 + l / 2 - 0.01, 1.1 - r), (s * x, -0.45 + l / 2 + 0.015, 1.1 - r), r * 0.86, G, negro, "mate", 18))
        # Bocas de los cohetes
        for k in range(7):
            a, d = math.tau * k / 6, 0.0 if k == 6 else 0.1
            p = V((s * 1.35 + d * math.cos(a), -0.45 + 0.69, 0.93 + d * math.sin(a)))
            extra.append(tubo(p, p + V((0, 0.02, 0)), 0.034, G, "8a8f86", "mate", 10))
        extra.append(c.bloque("Estribo", (0.13, 1.4, 0.022), V((s * 1.08, -0.1, 0.105)), G["mate"], "15171a"))
        ye = -5.62 + atras
        extra.append(placa([(ye + 0.3, 1.55), (ye - 0.15, 2.6), (ye - 0.45, 2.6), (ye - 0.35, 1.55)], 0.05, G, verde, en=s * 0.92))
    z = abajo(b, 1.7) - 0.12
    extra += [huevo((0, 1.7, z), (0.2, 0.24, 0.17), G, negro, "mate"), tubo((0.05, 1.8, z - 0.03), (0.05, 2.75, z - 0.06), 0.028, G, negro), tubo((-0.05, 1.8, z - 0.03), (-0.05, 2.75, z - 0.06), 0.028, G, negro)]
    extra += camara(b, 0.8) + [antena(b, -3.0, 0.24), antena(b, 0.55, 0.18), c.bloque("Cortacables", (0.02, 0.16, 0.24), V((0, 0.8, arriba(b, 0.8) + 0.1)), G["mate"], negro)]
    h.guarda("jaguar", b["cuerpo"], extra, b["rotores"] + b["cola"])


def noticias():
    """Canal 8: cámara en el morro, antena de enlace y franjas anchas."""
    def rayas(n, p, color):
        q = p.center
        if n.startswith("Paint") and q.y < -2.4 and q.z < 2.6 and abs(q.x) < 0.3 and int((q.y + 20) / 0.42) % 4 == 0 and q.y > -5.3:
            return c.lineal("e23b2e")
        return color
    datos = dict(alto="1769b5", franja="f7f7f4", panza="0f2f57", motor="f7f7f4", cola="f7f7f4", deriva="1769b5")
    b = h.prepara(datos, None, alarga(1.15, 1.03, 1.05), rayas)
    G = b["G"]
    extra = detalles(b, "CANAL 8", 0.36, "ffffff")
    # Bola de la cámara, colgada al frente
    z = abajo(b, 2.0) - 0.05
    extra += [c.bloque("Soporte", (0.12, 0.5, 0.06), V((0, 2.1, z)), G["mate"], "15171a"), huevo((0, 2.28, z - 0.2), (0.21, 0.21, 0.21), G, "e8eaea"),
        h.solido("cylinder", G["laca"], "0a2a3a", Matrix.Translation((0, 2.46, z - 0.23)) @ Matrix.Rotation(math.radians(-98), 4, "X"), vertices=18, radius=0.1, depth=0.07)]
    for s in (-1, 1):
        extra.append(c.bloque("Estribo", (0.13, 1.1, 0.022), V((s * 1.02, 0.05, 0.105)), G["mate"], "15171a"))
        ye = -5.62 - 0.22
        extra.append(placa([(ye + 0.3, 1.75), (ye - 0.1, 2.35), (ye - 0.35, 2.35), (ye - 0.3, 1.75)], 0.04, G, "e23b2e", en=s * 0.86))
    # Domo del enlace en la panza y micrófonos de parrilla
    extra += [huevo((0, -0.9, abajo(b, -0.9) - 0.06), (0.24, 0.24, 0.2), G, "f7f7f4"), antena(b, -3.0, 0.3), antena(b, -3.5, 0.2), antena(b, 0.55, 0.16)]
    h.guarda("canal8", b["cuerpo"], extra, palas(b["rotores"], 3) + b["cola"])


def ligero():
    """Mosco: solo la burbuja, con motor a la vista, dos tanques y cola de celosía."""
    corte = 0.12
    datos = dict(alto="e9b51e", franja="e9b51e", panza="2a2e33", motor="e9b51e", cola="e9b51e", deriva="e9b51e")
    # Se quitan la cola, la cubierta y las toberas; el patín y sus arcos se quedan
    fuera = lambda n, p: (n not in ("Aluminium",) and p.y < corte - 1.6) or (p.z > 2.28 and p.y < 0.45 and n in ("Paint_White", "Black_Plastic", "Exhaust", "Dark_Metal")) or n == "Exhaust"
    b = h.prepara(datos, fuera, None, None, ((0.35, 0.45, 0.48), 0.22))
    G, cuerpo = b["G"], b["cuerpo"]
    # Corte limpio de la cabina detrás de los asientos, con tapa
    bm = bmesh.new()
    bm.from_mesh(cuerpo.data)
    metal = 1
    geo = [f for f in bm.faces if f.material_index != metal]
    geo += list({e for f in geo for e in f.edges}) + list({v for f in geo for v in f.verts})
    bmesh.ops.bisect_plane(bm, geom=geo, plane_co=(0, corte, 0), plane_no=(0, 1, 0), clear_inner=True)
    borde = [v.co.copy() for v in bm.verts if abs(v.co.y - corte) < 1e-3]
    bm.to_mesh(cuerpo.data)
    bm.free()
    centro = V((0, corte, sum(v.z for v in borde) / len(borde)))
    contorno = {}
    for v in borde:
        a = round(math.atan2(v.z - centro.z, v.x) / math.tau * 48) % 48
        if a not in contorno or (v - centro).length > (contorno[a] - centro).length:
            contorno[a] = v
    ls = [contorno[k] for k in sorted(contorno)]
    extra = [malla("Tapa", [V((p.x, corte + dy, p.z)) for dy in (0.0, -0.03) for p in ls], [tuple(range(len(ls))), tuple(range(len(ls), 2 * len(ls)))] + [(k, (k + 1) % len(ls), len(ls) + (k + 1) % len(ls), len(ls) + k) for k in range(len(ls))], G["laca"], "e9b51e")]
    amarillo, gris = "e9b51e", "4a5056"
    # Motor, escape, mástil y tanques
    extra += [c.bloque("Motor", (0.62, 0.7, 0.55), V((0, -0.35, 1.22)), G["mate"], "33383d"), c.bloque("Carter", (0.42, 0.5, 0.35), V((0, -0.35, 1.62)), G["metal"], "7b8288")]
    for s in (-1, 1):
        for y in (-0.55, -0.35, -0.15):
            extra.append(tubo((s * 0.28, y, 1.3), (s * 0.5, y, 1.3), 0.085, G, "8a9197", "metal", 12))
        extra.append(tubo((s * 0.42, -0.1, 1.12), (s * 0.42, -0.95, 1.05), 0.05, G, "6b4a35", "metal"))
        m = Matrix.Translation((s * 0.52, -0.45, 2.12)) @ Matrix.Diagonal((0.27, 0.62, 0.27, 1))
        extra.append(h.solido("uv_sphere", G["laca"], amarillo, m, segments=22, ring_count=14, radius=1))
        extra.append(tubo((s * 0.52, -0.45, 1.9), (s * 0.25, -0.35, 1.55), 0.03, G, gris))
        extra.append(tubo((s * 0.6, corte, 0.8), (s * 0.32, -0.75, 0.95), 0.03, G, gris))
    extra.append(tubo((0, -0.4, 1.5), (0, -0.4, 3.05), 0.075, G, "7b8288", "metal", 14))
    # Celosía triangular de la cola
    fin = -6.45
    punto = lambda k, t: (V((-0.36, -0.55, 1.0)), V((0.36, -0.55, 1.0)), V((0, -0.55, 1.78)))[k].lerp((V((-0.06, fin, 2.28)), V((0.06, fin, 2.28)), V((0, fin, 2.42)))[k], t)
    tramos = [1 - (1 - i / 11) ** 1.12 for i in range(12)]
    for k in range(3):
        extra.append(tubo(punto(k, 0), punto(k, 1), 0.024, G, amarillo, "laca", 8))
    for i, t in enumerate(tramos[:-1]):
        for k in range(3):
            j = (k + 1) % 3
            extra.append(tubo(punto(k, t), punto(j, t), 0.014, G, amarillo, "laca", 6))
            extra.append(tubo(punto(k if i % 2 else j, t), punto(j if i % 2 else k, tramos[i + 1]), 0.012, G, amarillo, "laca", 6))
    extra.append(placa([(-0.75, -5.4), (-0.75, -5.05), (0.75, -5.05), (0.75, -5.4)], 0.035, G, "d94f2b", "xy", 2.12))
    extra.append(placa([(fin + 0.35, 1.55), (fin + 0.6, 2.2), (fin - 0.05, 2.25), (fin - 0.15, 1.6)], 0.035, G, "d94f2b"))
    extra.append(h.solido("torus", G["metal"], "9aa0a5", Matrix.Translation((0, fin + 0.25, 1.85)) @ Matrix.Rotation(math.pi / 2, 4, "Y") @ Matrix.Diagonal((1, 1.15, 1, 1)), major_radius=0.62, minor_radius=0.016, major_segments=30, minor_segments=6))
    pos, *_ = b["arbol"].ray_cast(V((2.5, 0.42, 1.35)), V((-1, 0, 0)), 2.4)
    for s in (-1, 1):
        extra.append(c.letrero("MOSCO", 0.2, "1c1a18", s, 0.42, 1.28, b["arbol"], G["laca"]))
    # Dos palas con barra estabilizadora
    rotores = palas(b["rotores"], 2)
    b["cola"][0].location = V((-0.14, fin, 2.34 - h.PATINES))
    barra = [tubo((0, -0.95, 0.12), (0, 0.95, 0.12), 0.018, G, "3a3f45", "laca", 8)] + [huevo((0, s * 0.95, 0.12), (0.05, 0.11, 0.05), G, "d94f2b") for s in (-1, 1)]
    n = rotores[2].name
    rotores[2] = c.junta([rotores[2]] + barra, n)
    h.guarda("mosco", cuerpo, extra, rotores + b["cola"])


def carguero():
    """Mula: dos rotores grandes, rampa atrás y cabina ancha."""
    b = h.prepara(dict(alto="c9862a", franja="c9862a", panza="c9862a", motor="c9862a", cola="c9862a", deriva="c9862a"))
    G = b["G"]
    bpy.data.objects.remove(b["cuerpo"])
    limpia_cola(b)
    ocre, crema, oscuro = "c9862a", "efe6d0", "2b3035"
    ys = [(5.42, 0.30, 1.05, 1.45, 2.0), (5.34, 0.58, 0.86, 1.72, 2.1), (5.15, 0.84, 0.72, 1.98, 2.3), (4.9, 1.0, 0.63, 2.2, 2.5), (4.6, 1.1, 0.57, 2.42, 2.8), (4.3, 1.16, 0.53, 2.6, 3.1), (4.0, 1.2, 0.5, 2.72, 3.4)]
    ys += [(3.7 - 0.3 * k, 1.22, 0.48, 2.78, 3.8) for k in range(23)]
    ys += [(-3.3, 1.22, 0.56, 2.8, 3.8), (-3.8, 1.2, 0.86, 2.82, 3.7), (-4.3, 1.17, 1.2, 2.84, 3.6), (-4.8, 1.12, 1.55, 2.86, 3.4), (-5.2, 1.03, 1.83, 2.86, 3.1), (-5.45, 0.9, 2.02, 2.82, 2.8)]
    casco = loft(ys, G, ocre, n=44)
    # Cortes donde cambia la pintura, para que las franjas salgan parejas en las puntas
    bm = bmesh.new()
    bm.from_mesh(casco.data)
    for co, no in [((0, 0, z), (0, 0, 1)) for z in (0.72, 0.86, 1.0, 1.32, 1.36, 1.62, 2.35, 2.42)] + [((0, y, 0), (0, 1, 0)) for y in (4.12, 4.72, 4.78)] + [((x, 0, 0), (1, 0, 0)) for x in (-0.62, -0.56, -0.04, 0.04, 0.56, 0.62)]:
        bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=co, plane_no=no, dist=1e-4)
    bm.to_mesh(casco.data)
    bm.free()

    def tono(p):
        q, nn = p.center, p.normal
        if q.y > 4.12 and nn.z < 0.93:
            # Parabrisas, ventanas laterales y las bajas, con sus marcos
            marco = abs(q.x) < 0.04 or 0.56 < abs(q.x) < 0.62 or (4.72 < q.y < 4.78 and abs(q.x) > 0.62)
            if (1.62 < q.z < 2.42 or (0.86 < q.z < 1.36 and q.y > 4.78)) and not marco:
                return c.lineal("0b1218")
            if 0.86 < q.z < 2.42:
                return c.lineal(crema if q.z > 2.35 else ocre)
        if q.z > 2.35:
            return c.lineal(crema)
        if 1.0 < q.z < 1.32 and q.y > -4.2:
            return c.lineal(crema)
        return c.lineal(oscuro if q.z < 0.72 or (nn.z < -0.35) else ocre)

    for a in list(casco.data.color_attributes):
        casco.data.color_attributes.remove(a)
    h.pinta(casco, tono)
    vs = [v.co.copy() for v in casco.data.vertices]
    b["arbol"] = arbol = BVHTree.FromPolygons(vs, [tuple(p.vertices) for p in casco.data.polygons])
    extra = [casco]
    # Torres de los dos rotores
    extra.append(loft([(2.55, 3.75, 1.45, 0.62, 2.6), (2.85, 3.72, 1.25, 0.52, 2.4), (3.08, 3.7, 0.95, 0.4, 2.2), (3.2, 3.7, 0.55, 0.28, 2.0)], G, crema, "z"))
    extra.append(loft([(2.6, -4.2, 1.35, 0.7, 2.6), (3.1, -4.35, 1.2, 0.56, 2.4), (3.7, -4.5, 1.02, 0.44, 2.3), (4.15, -4.55, 0.82, 0.34, 2.2), (4.32, -4.55, 0.5, 0.24, 2.0)], G, ocre, "z"))
    extra.append(tubo((0, 3.7, 3.15), (0, 3.7, 3.42), 0.09, G, "3a3f45"))
    extra.append(tubo((0, -4.55, 4.28), (0, -4.55, 4.55), 0.09, G, "3a3f45"))
    for s in (-1, 1):
        # Motores a los lados de la torre trasera
        extra.append(huevo((s * 0.92, -4.15, 3.2), (0.33, 1.0, 0.33), G, crema))
        extra.append(tubo((s * 0.92, -3.32, 3.2), (s * 0.92, -3.18, 3.2), 0.2, G, "15171a", "mate", 18))
        extra.append(tubo((s * 0.95, -4.95, 3.2), (s * 1.02, -5.3, 3.22), 0.19, G, "5a4a3c", "metal", 18))
        # Tanques laterales
        extra.append(huevo((s * 1.24, -0.35, 0.78), (0.3, 3.35, 0.34), G, oscuro))
        for y in (2.55, -2.95):
            extra += rueda(s * 1.18, y, 0.37, 0.26, G)
            extra.append(tubo((s * 1.1, y, 0.37), (s * 1.02, y, 0.8), 0.07, G, "9aa0a5"))
        for k in range(6):
            extra.append(h.solido("cylinder", G["laca"], "0b1218", Matrix.Translation((s * 1.215, 2.0 - k * 0.95, 1.95)) @ Matrix.Rotation(math.pi / 2, 4, "Y"), vertices=22, radius=0.19, depth=0.03))
            extra.append(h.solido("torus", G["metal"], "3a3f45", Matrix.Translation((s * 1.225, 2.0 - k * 0.95, 1.95)) @ Matrix.Rotation(math.pi / 2, 4, "Y"), major_radius=0.2, minor_radius=0.018, major_segments=22, minor_segments=6))
        extra.append(h.trazo([(3.65, 0.8), (3.65, 2.3), (2.75, 2.3), (2.75, 0.8), (3.65, 0.8)], 0.018, s, arbol, G["laca"]))
        extra.append(c.letrero("MULA", 0.42, "2b3035", s, -0.35, 1.56, arbol, G["laca"]))
        extra.append(c.letrero("CARGA ISLA BRASA", 0.17, "2b3035", s, -0.35, 1.16, arbol, G["laca"]))
    # Rampa trasera marcada y luces
    extra.append(placa([(-0.85, -3.35), (0.85, -3.35), (0.85, -3.39), (-0.85, -3.39)], 0.02, G, "15171a", "xy", 0.55))
    extra += [huevo((0, -5.5, 2.45), (0.06, 0.06, 0.06), G, "ff2418"), huevo((0, 5.44, 1.15), (0.13, 0.05, 0.09), G, "fff4d2"), antena(b, 1.6, 0.22), antena(b, -1.2, 0.22)]
    # Dos rotores principales de tres palas
    uno = palas(b["rotores"], 3, 0.98)
    uno[0].location = (0, 3.7, 3.42 - h.PATINES)
    dos = []
    for o in uno:
        q = o.copy()
        if o.data:
            q.data = o.data.copy()
        bpy.context.scene.collection.objects.link(q)
        dos.append(q)
    dos[0].name = "MainRotorB"
    dos[0].location = (0, -4.55, 4.55 - h.PATINES)
    for q, n in zip(dos[1:], ("Palas B", "Buje B")):
        q.name, q.parent = n, dos[0]
    h.guarda("mula", None, extra, uno + dos)


TODOS = {"obsidiana": ejecutivo, "gaviota": rescate, "jaguar": militar, "canal8": noticias, "mosco": ligero, "mula": carguero}
if __name__ == "__main__":
    for n in (c.ARG[1:] or TODOS):
        TODOS[n]()
