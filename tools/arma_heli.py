"""Prepara el helicóptero de vinish.dev (CC BY 4.0) y escribe assets/vehicles/heli/cobre.glb y policia.glb.

El origen queda a 1.44 m sobre la base de los patines (FlyableHelicopter.SKIDS) y el morro hacia -Z de Godot.
Los rotores salen como MainRotor y TailRotor, cada uno con Palas y Buje.

blender --background --factory-startup --python tools/arma_heli.py -- CARPETA_DE_TRABAJO
"""
import math
import os
import sys

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import arma_coches as c  # noqa: E402

SALIDA = os.path.join(c.RAIZ, "assets", "vehicles", "heli")
PATINES = 1.44
# Pintura de cada zona, letrero de la puerta y matrícula de la cola
VERSIONES = {
    "cobre": dict(alto="b5551f", franja="f0e4c8", panza="1f3f46", motor="1f3f46", cola="b5551f", deriva="1f3f46", texto="PUERTO COBRE", tam=0.25, letra="f4ead6", matricula="XB-CBR", letra_cola="f4ead6"),
    "policia": dict(alto="14213f", franja="eceff1", panza="eceff1", motor="14213f", cola="eceff1", deriva="14213f", texto="POLICÍA", tam=0.36, letra="eceff1", matricula="PC-07", letra_cola="14213f"),
}
MATE = ("Interior", "Black_Plastic", "Seat", "Panel", "Exhaust")


def srgb(color):
    return [12.92 * v if v <= 0.0031308 else 1.055 * v ** (1 / 2.4) - 0.055 for v in color]


def pinta(o, elegir):
    """Color por cara, guardado en sRGB como en los coches."""
    me = o.data
    a = me.color_attributes.new("Color", "FLOAT_COLOR", "CORNER")
    for p in me.polygons:
        color = (*srgb(elegir(p)), 1)
        for k in p.loop_indices:
            a.data[k].color = color
    me.color_attributes.active_color = a


def trazo(puntos, ancho, lado, arbol, laca, color="0d0f11"):
    """Línea pegada al fuselaje que pasa por los puntos (y, z) de un costado."""
    bm = bmesh.new()
    for (y0, z0), (y1, z1) in zip(puntos, puntos[1:]):
        largo = math.hypot(y1 - y0, z1 - z0)
        n = max(1, round(largo / 0.04))
        ny, nz = -(z1 - z0) / largo * ancho / 2, (y1 - y0) / largo * ancho / 2
        antes = None
        for k in range(n + 1):
            y, z = y0 + (y1 - y0) * k / n, z0 + (z1 - z0) * k / n
            par = []
            for s in (-1, 1):
                pos, *_ = arbol.ray_cast(Vector((lado * 2.5, y + ny * s, z + nz * s)), Vector((-lado, 0, 0)), 2.4)
                par.append(bm.verts.new(((pos.x if pos else 0) + lado * 0.004, y + ny * s, z + nz * s)))
            if antes and all(abs(v.co.x) > 0.02 for v in antes + par):
                bm.faces.new((antes[0], antes[1], par[1], par[0]))
            antes = par
    bm.normal_update()
    for f in bm.faces:
        if f.normal.x * lado < 0:
            f.normal_flip()
    me = bpy.data.meshes.new("trazo")
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new("trazo", me)
    bpy.context.scene.collection.objects.link(o)
    me.materials.append(laca)
    c.tinta(me, c.lineal(color))
    return o


def solido(tipo, material, color, matriz, **k):
    getattr(bpy.ops.mesh, "primitive_%s_add" % tipo)(location=(0, 0, 0), **k)
    o = bpy.context.object
    o.data.transform(matriz)
    bpy.ops.object.shade_smooth_by_angle(angle=math.radians(40))
    for u in list(o.data.uv_layers):
        o.data.uv_layers.remove(u)
    o.data.materials.append(material)
    c.tinta(o.data, c.lineal(color))
    return o


def rotor(o, nombre, radial, laca, puntas):
    """Separa el buje de las palas, pinta las puntas y deja el giro en el centro."""
    centro = o.matrix_world.translation.copy()
    centro.y, centro.x, centro.z = -centro.y, -centro.x, centro.z - PATINES
    me = o.data
    me.transform(Matrix.Rotation(math.pi, 4, "Z"))
    vacio = bpy.data.objects.new(nombre, None)
    bpy.context.scene.collection.objects.link(vacio)
    vacio.location = centro
    palas = {i for i, s in enumerate(o.material_slots) if s.material.name.startswith("Paint")}
    buje = bpy.data.objects.new("Buje", me.copy())
    bpy.context.scene.collection.objects.link(buje)
    for pieza, son in ((o, True), (buje, False)):
        bm = bmesh.new()
        bm.from_mesh(pieza.data)
        bmesh.ops.delete(bm, geom=[f for f in bm.faces if (f.material_index in palas) != son], context="FACES")
        if son:
            for eje in radial:
                for r in puntas:
                    for s in (-1, 1):
                        bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=eje * r * s, plane_no=eje)
        bm.to_mesh(pieza.data)
        bm.free()
        pieza.data.materials.clear()
        pieza.data.materials.append(laca)
        for p in pieza.data.polygons:
            p.material_index = 0
        pieza.matrix_world = Matrix.Identity(4)
        pieza.parent = vacio
    o.name = "Palas"
    negro, claro, metal = c.lineal("16181b"), c.lineal("f2c230"), c.lineal("3a3f45")
    lejos = lambda p: max(abs(p.center.dot(e)) for e in radial)
    pinta(o, lambda p: claro if puntas[0] < lejos(p) < puntas[1] else negro)
    pinta(buje, lambda p: metal)
    return [vacio, o, buje]


def prepara(datos, quita=None, mapa=None, color_extra=None, vidrio=((0.16, 0.24, 0.28), 0.3)):
    """Modelo base ya pintado y en cinco materiales, con los patines en z = 0 y el morro hacia +Y.

    quita(material, centro) descarta caras, mapa(punto) deforma, color_extra(material, cara, color) repinta.
    """
    v = {k: (c.lineal(x) if isinstance(x, str) and k in ("alto", "franja", "panza", "motor", "cola", "deriva") else x) for k, x in datos.items()}
    c._medias.clear()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=os.path.join(c.T, "descargas", "helicopter.glb"))
    G = {"laca": c.grupo_nuevo("Laca", (1, 1, 1), 0.15, 0.25, capa=0.7), "metal": c.grupo_nuevo("Metal", (1, 1, 1), 0.85, 0.35),
        "mate": c.grupo_nuevo("Mate", (1, 1, 1), 0.0, 0.7), "vidrio": c.grupo_nuevo("Vidrio", vidrio[0], 0.1, 0.04, alfa=vidrio[1])}
    cuerpo = bpy.data.objects["Helicopter"]
    principal, cola = bpy.data.objects["Main_Rotor"], bpy.data.objects["Tail_Rotor"]
    bpy.context.view_layer.update()
    for o in (principal, cola):
        m = o.matrix_world.copy()
        o.parent = None
        o.matrix_world = m
    rotores = rotor(principal, "MainRotor", (Vector((1, 0, 0)), Vector((0, 1, 0))), G["laca"], (4.65, 4.85))
    piezas_cola = rotor(cola, "TailRotor", (Vector((0, 0, 1)),), G["laca"], (0.5, 0.72))
    piezas_cola[1].name, piezas_cola[2].name = "Palas cola", "Buje cola"
    cuerpo.data.transform(Matrix.Rotation(math.pi, 4, "Z") @ cuerpo.matrix_world)
    cuerpo.parent = None
    cuerpo.matrix_world = Matrix.Identity(4)
    # Aquí todo sigue con los patines en z = 0 y el morro hacia +Y
    me = cuerpo.data
    nombres = [s.material.name.split(".")[0] for s in cuerpo.material_slots]
    tono = [c.color_de(s.material)[0] for s in cuerpo.material_slots]
    if quita:
        bm = bmesh.new()
        bm.from_mesh(me)
        bmesh.ops.delete(bm, geom=[f for f in bm.faces if quita(nombres[f.material_index], f.calc_center_median())], context="FACES")
        bm.to_mesh(me)
        bm.free()

    def color(p):
        n, q = nombres[p.material_index], p.center
        if n == "Paint_Red":
            return v["deriva"] if q.y < -5.9 else v["alto"]
        if n == "Paint_White":
            if q.z > 2.28 and -1.8 < q.y < 0.4 and abs(q.x) < 0.45:
                return v["motor"]
            if q.y < -2.3:
                return v["cola"]
            return v["panza"] if p.normal.z < -0.45 else v["franja"]
        return {"Glass_Dark": (0.006, 0.010, 0.014), "Lamp_White": (1, 0.95, 0.85), "Screen": (0.02, 0.16, 0.2), "Seat": (0.09, 0.06, 0.045)}.get(n, tono[p.material_index])

    pinta(cuerpo, (lambda p: color_extra(nombres[p.material_index], p, color(p))) if color_extra else color)
    if mapa:
        for x in me.vertices:
            x.co = mapa(x.co)
        for vacio in (rotores[0], piezas_cola[0]):
            q = mapa(vacio.location + Vector((0, 0, PATINES)))
            vacio.location = q - Vector((0, 0, PATINES))
        me.update()
    vs = [x.co.copy() for x in me.vertices]
    lados = [p for p in me.polygons if nombres[p.material_index] in ("Paint_Red", "Paint_White", "Glass_Dark", "Canopy")]
    arbol = BVHTree.FromPolygons(vs, [tuple(p.vertices) for p in lados])
    ventana = np.array([vs[i][:] for p in me.polygons if nombres[p.material_index] == "Glass_Dark" for i in p.vertices])
    orden = ["laca", "metal", "mate", "vidrio"]
    destino = [orden.index("vidrio" if n == "Canopy" else "mate" if n in MATE else "metal" if n in ("Aluminium", "Dark_Metal") else "laca") for n in nombres]
    cual = [destino[p.material_index] for p in me.polygons]
    me.materials.clear()
    for k in orden:
        me.materials.append(G[k])
    for p, k in zip(me.polygons, cual):
        p.material_index = k
    return dict(v=v, G=G, cuerpo=cuerpo, rotores=rotores, cola=piezas_cola, arbol=arbol, ventana=ventana)


def arma(version):
    b = prepara(VERSIONES[version])
    v, G, cuerpo, arbol, ventana = b["v"], b["G"], b["cuerpo"], b["arbol"], b["ventana"]
    # Puertas, letreros y matrícula
    y0, y1 = ventana[:, 1].max(), ventana[:, 1].min()
    z1 = ventana[:, 2].max()
    medio = (y0 + y1) / 2
    piso = 1.02
    extra = []
    for s in (-1, 1):
        extra.append(trazo([(medio, piso), (medio, z1 + 0.03), (y0 + 0.03, z1 + 0.03)], 0.014, s, arbol, G["laca"]))
        extra.append(trazo([(y0 + 0.03, piso), (medio, piso), (y1 - 0.05, piso), (y1 - 0.05, z1 + 0.03), (medio, z1 + 0.03)], 0.014, s, arbol, G["laca"]))
        for y in (medio + 0.12, y1 + 0.08):
            pos, *_ = arbol.ray_cast(Vector((s * 2.5, y, 1.58)), Vector((-s, 0, 0)), 2.4)
            extra.append(c.bloque("Manija", (0.03, 0.13, 0.03), Vector((pos.x + s * 0.012, y, 1.58)), G["metal"], "8d9398"))
        extra.append(c.letrero(v["texto"], v["tam"], v["letra"], s, medio, 1.37, arbol, G["laca"]))
        extra.append(c.letrero(v["matricula"], 0.17, v["letra_cola"], s, -3.75, 1.965, arbol, G["laca"]))
        # Estribo antiderrapante sobre el patín
        extra.append(c.bloque("Estribo", (0.13, 1.0, 0.022), Vector((s * 1.0, 0.1, 0.105)), G["mate"], "15171a"))
    abajo = lambda y: arbol.ray_cast(Vector((0, y, 0.1)), Vector((0, 0, 1)))[0].z
    arriba = lambda y: arbol.ray_cast(Vector((0, y, 4)), Vector((0, 0, -1)))[0].z
    for y, alto in ((-2.75, 0.2), (0.55, 0.16)):
        extra.append(c.bloque("Antena", (0.012, 0.08, alto), Vector((0, y, arriba(y) + alto / 2 - 0.01)), G["mate"], "1a1c1f"))
    if version == "policia":
        # Faro buscador donde nace el haz de scripts/police_heli.gd, y la cámara térmica junto al morro
        z = 0.54
        techo = abajo(1.6)
        extra.append(c.bloque("Soporte", (0.09, 0.09, techo - z + 0.05), Vector((0, 1.6, (techo + z) / 2 + 0.03)), G["mate"], "1a1c1f"))
        eje = Matrix.Translation((0, 1.62, z)) @ Matrix.Rotation(math.radians(-60), 4, "X")
        extra.append(solido("cylinder", G["mate"], "1d2024", eje, vertices=20, radius=0.17, depth=0.3))
        extra.append(solido("cylinder", G["laca"], "fff4d2", eje @ Matrix.Translation((0, 0, 0.15)), vertices=20, radius=0.145, depth=0.02))
        z = abajo(0.95) - 0.12
        extra.append(solido("uv_sphere", G["laca"], "1d2024", Matrix.Translation((0.0, 0.95, z)), segments=18, ring_count=10, radius=0.17))
        extra.append(solido("cylinder", G["laca"], "0a2a3a", Matrix.Translation((0.0, 1.10, z - 0.03)) @ Matrix.Rotation(math.radians(-100), 4, "X"), vertices=14, radius=0.07, depth=0.05))
        # Cortacables
        extra.append(c.bloque("Cortacables", (0.02, 0.16, 0.24), Vector((0, 0.75, arriba(0.75) + 0.1)), G["mate"], "1a1c1f"))
    guarda(version, cuerpo, extra, b["rotores"] + b["cola"])


def guarda(version, cuerpo, extra, hechos):
    cuerpo = c.junta(([cuerpo] if cuerpo else []) + extra, "Body")
    cuerpo.data.transform(Matrix.Translation((0, 0, -PATINES)))
    hechos = hechos + [cuerpo]
    for x in bpy.context.selected_objects:
        x.select_set(False)
    for o in hechos:
        o.select_set(True)
    os.makedirs(SALIDA, exist_ok=True)
    ruta = os.path.join(SALIDA, version + ".glb")
    bpy.ops.export_scene.gltf(filepath=ruta, export_format="GLB", use_selection=True, export_apply=False, export_texcoords=False,
        export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_active_vertex_color_when_no_material=True, export_animations=False, export_yup=True)
    tris = sum(len(p.vertices) - 2 for o in hechos if o.type == "MESH" for p in o.data.polygons)
    print("DATO", version, "triangulos", tris, "MB", round(os.path.getsize(ruta) / 1e6, 2))


if __name__ == "__main__":
    for n in VERSIONES:
        arma(n)
