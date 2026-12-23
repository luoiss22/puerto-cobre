"""Prepara los coches de vinish.dev (CC BY 4.0) para el juego y escribe assets/vehicles/coches/.

De 60-80 materiales por coche pasa a cinco con el color en los vértices, separa las puertas delanteras
y las ruedas, y agrega «Lejos», una versión de una sola pieza para verlo a distancia.

blender --background --factory-startup --python tools/arma_coches.py -- CARPETA_DE_TRABAJO [coche ...]
"""
import json
import math
import os
import sys

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ARG = sys.argv[sys.argv.index("--") + 1:]
T = ARG[0]
SALIDA = os.path.join(RAIZ, "assets", "vehicles", "coches")
FUENTE = os.path.join(RAIZ, "assets", "fonts", "barlow-condensed.ttf")
V, P = os.path.join(T, "descargas", "vinish"), os.path.join(T, "listos", "alto")

# nombre: archivo de origen, color de la pintura principal (None deja la suya) y arreglo especial
COCHES = {
    "sedan": (V, "executive-sedan", "3c5f86", None),
    "electrico": (V, "electric-fastback", None, None),
    "sedan_sport": (V, "sport-sedan", None, None),
    "suv": (V, "luxury-suv", None, None),
    "limusina": (V, "luxury-limousine", None, None),
    "hatchback": (V, "hot-hatchback", None, None),
    "compacto": (V, "retro-city-car", None, None),
    "cobre_gt": (V, "rear-engine-sports-coupe", "b5551f", None),
    "superdeportivo": (V, "mid-engine-supercar", None, None),
    "bahia_gt": (V, "grand-tourer", None, None),
    "brasa_v8": (V, "muscle-coupe", None, None),
    "sierra": (V, "boxy-off-roader", None, None),
    "van": (P, "vip-luxury-van", "d9dbd8", None),
    "pickup": (P, "luxury-crew-cab-pickup", None, None),
    "pickup_todoterreno": (P, "desert-performance-pickup", None, None),
    "camion": (P, "box-delivery-truck", None, None),
    "camion_comida": (P, "food-truck", None, None),
    "ambulancia": (P, "ambulance-van", None, None),
    "taxi": (V, "executive-sedan", "efe3c4", "taxi"),
    "patrulla": (P, "police-pursuit-saloon", None, "patrulla"),
    "swat": (V, "luxury-suv", "16181b", "swat"),
    "ejercito": (V, "boxy-off-roader", "4b5233", "ejercito"),
}
# Lo que no se ve desde la cámara del juego
FUERA = ("Disc", "Damper", "Spring", "Bolt", "Caliper", "Pad", "Chassis", "Cast", "Speaker", "Screen", "Belt", "Pedal", "Nut", "Axle", "Engine", "Collision", "Steel", "Lining_", "Handle_Cup")
INTERIOR = ("Skin", "Trim", "Seat", "Headliner", "Carpet", "Lining", "Floor", "Wood", "Piano", "Ambient", "Grab")
RUEDA = ("Sidewall", "Tyre", "Tread", "Alloy", "Rim", "Cap", "Hub")
ROJOS = ("Lens_Red", "Lens_Smoke", "Lamp_Red", "LED_Red")


def lineal(h):
    v = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in v)


def principled(m):
    return next((n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None)


_medias = {}


def color_de(m):
    """Color, metal y rugosidad del material; con textura, el promedio de la imagen."""
    if m.name in _medias:
        return _medias[m.name]
    b = principled(m)
    ent = b.inputs["Base Color"]
    c = np.array(ent.default_value[:3])
    pila, vistos = [l.from_node for l in ent.links], set()
    while pila:
        n = pila.pop()
        if n in vistos:
            continue
        vistos.add(n)
        if n.type == "TEX_IMAGE" and n.image:
            px = np.array(n.image.pixels[:], np.float32).reshape(-1, 4)[::7, :3]
            media = px.mean(0)
            c = np.where(media <= 0.04045, media / 12.92, ((media + 0.055) / 1.055) ** 2.4)
            for q in vistos:
                if q.type == "MIX":
                    for e in q.inputs:
                        if e.type == "RGBA" and not e.links:
                            c = c * np.array(e.default_value[:3])
                            break
        pila += [l.from_node for e in n.inputs for l in e.links]
    _medias[m.name] = (tuple(float(x) for x in c), b.inputs["Metallic"].default_value, b.inputs["Roughness"].default_value)
    return _medias[m.name]


def grupo_nuevo(nombre, color, metal, rug, alfa=1.0, capa=0.0):
    m = bpy.data.materials.new(nombre)
    m.use_nodes = True
    b = principled(m)
    b.inputs["Base Color"].default_value = (*color, 1)
    b.inputs["Metallic"].default_value = metal
    b.inputs["Roughness"].default_value = rug
    if alfa < 1:
        b.inputs["Alpha"].default_value = alfa
        m.surface_render_method = "BLENDED"
    if capa:
        b.inputs["Coat Weight"].default_value = capa
        b.inputs["Coat Roughness"].default_value = 0.04
    m.use_backface_culling = True
    return m


def elige(o):
    for x in bpy.context.selected_objects:
        x.select_set(False)
    o.select_set(True)
    bpy.context.view_layer.objects.active = o


def tinta(me, color, alfa=1.0):
    """Color lineal a los vértices. Se guarda en sRGB porque así lo lee el renderizador de compatibilidad."""
    color = [12.92 * c if c <= 0.0031308 else 1.055 * c ** (1 / 2.4) - 0.055 for c in color]
    for a in list(me.color_attributes):
        me.color_attributes.remove(a)
    a = me.color_attributes.new("Color", "FLOAT_COLOR", "CORNER")
    d = np.empty(len(me.loops) * 4, np.float32)
    d.reshape(-1, 4)[:] = (*color, alfa)
    a.data.foreach_set("color", d)
    me.color_attributes.active_color = a


def adelgaza(o, razon):
    if len(o.data.polygons) < 60 or razon >= 1:
        return
    elige(o)
    if o.data.has_custom_normals:
        bpy.ops.mesh.customdata_custom_splitnormals_clear()
    m = o.modifiers.new("d", "DECIMATE")
    m.ratio = razon
    bpy.ops.object.modifier_apply(modifier="d")
    bpy.ops.object.shade_smooth_by_angle(angle=math.radians(38))


def junta(objs, nombre):
    objs = [o for o in objs if len(o.data.polygons)]
    if not objs:
        return None
    for x in bpy.context.selected_objects:
        x.select_set(False)
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    if len(objs) > 1:
        bpy.ops.object.join()
    objs[0].name = nombre
    objs[0].data.name = nombre
    return objs[0]


def corta(o, planos, dentro):
    """Separa de o las caras que cumplen dentro(centro), cortando antes por los planos. Devuelve la pieza."""
    bm = bmesh.new()
    bm.from_mesh(o.data)
    caras = [f for f in bm.faces if dentro(f.calc_center_median(), 0.12)]
    if not caras:
        bm.free()
        return None
    for co, no in planos:
        caras = [f for f in bm.faces if dentro(f.calc_center_median(), 0.12)]
        geo = list({v for f in caras for v in f.verts}) + list({e for f in caras for e in f.edges}) + caras
        bmesh.ops.bisect_plane(bm, geom=geo, plane_co=co, plane_no=no, dist=1e-5)
    marca = bm.faces.layers.int.new("puerta")
    n = 0
    for f in bm.faces:
        if dentro(f.calc_center_median(), 0.0):
            f[marca] = 1
            n += 1
    if n == 0:
        bm.free()
        return None
    otra = bm.copy()
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if f[marca]], context="FACES")
    m2 = otra.faces.layers.int["puerta"]
    bmesh.ops.delete(otra, geom=[f for f in otra.faces if not f[m2]], context="FACES")
    for b, me in ((bm, o.data), (otra, None)):
        if me is None:
            me = o.data.copy()
            pieza = bpy.data.objects.new(o.name + "_p", me)
            bpy.context.scene.collection.objects.link(pieza)
        b.to_mesh(me)
        if "puerta" in me.attributes:
            me.attributes.remove(me.attributes["puerta"])
        b.free()
    return pieza


def letrero(texto, alto, color, lado, y, z, arbol, laca):
    c = bpy.data.curves.new("txt", "FONT")
    c.body, c.size, c.align_x, c.align_y, c.resolution_u = texto, alto, "CENTER", "CENTER", 3
    c.font = bpy.data.fonts.load(FUENTE, check_existing=True)
    o = bpy.data.objects.new("txt", c)
    bpy.context.scene.collection.objects.link(o)
    bpy.context.view_layer.update()
    me = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    bpy.data.objects.remove(o)
    bm = bmesh.new()
    bm.from_mesh(me)
    for k in range(-5, 6):
        bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, k * 0.05, 0), plane_no=(0, 1, 0))
    for k in range(-12, 13):
        bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(k * 0.07, 0, 0), plane_no=(1, 0, 0))
    # Se lee de izquierda a derecha visto desde afuera de cada costado
    giro = Matrix(((0, 0, lado, 0), (lado, 0, 0, y), (0, 1, 0, z), (0, 0, 0, 1)))
    for v in bm.verts:
        p = giro @ v.co
        pos, *_ = arbol.ray_cast(Vector((lado * 2.5, p.y, p.z)), Vector((-lado, 0, 0)), 2.4)
        v.co = Vector(((pos.x if pos else lado * 0.95) + lado * 0.005, p.y, p.z))
    bm.normal_update()
    if sum(f.normal.x for f in bm.faces) * lado < 0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces[:])
    bm.to_mesh(me)
    bm.free()
    me.materials.clear()
    me.materials.append(laca)
    tinta(me, lineal(color))
    o = bpy.data.objects.new("txt", me)
    bpy.context.scene.collection.objects.link(o)
    return o


def bloque(nombre, tam, pos, material, color):
    bpy.ops.mesh.primitive_cube_add(size=1, location=(0, 0, 0))
    o = bpy.context.object
    o.name = nombre
    o.data.transform(Matrix.Translation(pos) @ Matrix.Diagonal((*tam, 1)))
    m = o.modifiers.new("b", "BEVEL")
    m.width, m.segments = 0.018, 2
    bpy.ops.object.modifier_apply(modifier="b")
    bpy.ops.object.shade_smooth_by_angle(angle=math.radians(40))
    o.data.materials.append(material)
    tinta(o.data, lineal(color))
    return o


def arma(nombre):
    carpeta, archivo, pintura, especial = COCHES[nombre]
    _medias.clear()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    bpy.ops.import_scene.gltf(filepath=os.path.join(carpeta, archivo + ".glb"))
    media = Matrix.Rotation(math.pi, 4, "Z")
    piezas = []
    for o in [o for o in bpy.data.objects if o.type == "MESH"]:
        m = media @ o.matrix_world
        centro = m.to_translation()
        if o.data.users > 1:
            o.data = o.data.copy()
        o.parent = None
        o.matrix_world = Matrix.Identity(4)
        o.data.transform(m)
        if m.determinant() < 0:
            o.data.flip_normals()
        piezas.append((o, o.name.split(".")[0], centro))
    # Los nombres quedan libres para las piezas terminadas
    for k, (o, n, c) in enumerate(piezas):
        o.name = "origen%d" % k
    for o in [o for o in bpy.data.objects if o.type != "MESH"]:
        bpy.data.objects.remove(o)
    G = {"pint": grupo_nuevo("Paint_Base", (.5, .5, .5), 0.25, 0.3, capa=1.0), "laca": grupo_nuevo("Laca", (1, 1, 1), 0.15, 0.25, capa=0.6),
        "metal": grupo_nuevo("Metal", (1, 1, 1), 0.9, 0.28), "mate": grupo_nuevo("Mate", (1, 1, 1), 0.0, 0.78),
        "vidrio": grupo_nuevo("Vidrio", (0.012, 0.018, 0.022), 0.1, 0.05, alfa=0.6), "rojo": grupo_nuevo("Piloto", (0.42, 0.005, 0.01), 0.0, 0.12, capa=1.0)}
    # Que pintura cubre mas
    area = {}
    for o, n, c in piezas:
        for p in o.data.polygons:
            s = o.material_slots[p.material_index].material
            if s and s.name.startswith("Paint_"):
                area[s.name] = area.get(s.name, 0) + p.area
    principal = max(area, key=area.get)
    base = lineal(pintura) if pintura else color_de(bpy.data.materials[principal])[0]
    principled(G["pint"]).inputs["Base Color"].default_value = (*base, 1)
    ruedas, cuerpo, volante, puertas, rojos = {}, [], [], {-1: [], 1: []}, []
    for o, n, centro in piezas:
        if n.startswith("Stretcher"):
            continue
        destino = "cuerpo"
        if n.startswith("Wheel"):
            destino = "rueda"
        elif n.startswith("Steering"):
            destino = "volante"
        elif n in ("Door_FL", "Door_FR", "Door_L", "Door_R"):
            destino = "puerta"
        elige(o)
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.separate(type="MATERIAL")
        bpy.ops.object.mode_set(mode="OBJECT")
        for q in list(bpy.context.selected_objects):
            if not q.data.polygons:
                continue
            orig = q.material_slots[q.data.polygons[0].material_index].material
            k = orig.name.split(".")[0]
            if k.startswith(FUERA) and not (nombre in ("camion", "camion_comida") and k.startswith("Steel")):
                continue
            color, metal, rug = color_de(orig)
            razon = 1.0
            if k.startswith(INTERIOR):
                razon = 0.3
            elif k.startswith(RUEDA):
                razon = 0.38 if destino == "rueda" else 0.3
            elif k.startswith(("Under", "Arch", "Exhaust", "Lamp", "Projector", "LED", "Mesh", "Grille", "Mirror", "Alu")):
                razon = 0.45
            elif k.startswith(("Gap", "Seal", "Frit", "Dark", "Plastic", "Chrome", "Carbon")):
                razon = 0.6
            if orig.name == principal:
                g = "pint"
            elif k.startswith("Glass"):
                g = "vidrio"
            elif k in ("Lens", "Lens_Dim"):
                g, color = "laca", (0.62, 0.68, 0.74)
            elif k.startswith(ROJOS) and k != "Lamp_RedDark":
                g = "rojo"
            elif k.startswith("Paint_"):
                g = "laca"
                if especial == "ejercito":
                    color = lineal("4b5233")
            elif k in ("Piano", "Frit", "Lamp_Black", "Lamp_Wall", "Lamp_Amber", "LED", "Plate", "Carbon"):
                g = "laca"
            elif metal >= 0.5:
                g = "metal"
            else:
                g = "mate"
            adelgaza(q, razon)
            tinta(q.data, (1, 1, 1) if g in ("pint", "vidrio", "rojo") else color)
            q.data.materials.clear()
            q.data.materials.append(G[g])
            for u in list(q.data.uv_layers):
                q.data.uv_layers.remove(u)
            q["g"], q["k"] = g, k
            if destino == "rueda":
                ruedas.setdefault((centro.y > 0, centro.x < 0), []).append((q, centro))
            elif destino == "volante":
                volante.append(q)
            elif g == "rojo" and destino == "cuerpo" and np.mean([v.co.y for v in q.data.vertices]) < 0:
                rojos.append(q)
            elif destino == "puerta":
                puertas[-1 if centro.x < 0 else 1].append(q)
            else:
                cuerpo.append(q)
    # Medidas
    pt = np.array([v.co[:] for q in cuerpo + puertas[-1] + puertas[1] if q["g"] == "pint" for v in q.data.vertices])
    todo = np.array([v.co[:] for q in cuerpo for v in q.data.vertices])
    franja = pt[(pt[:, 2] > 0.4) & (pt[:, 2] < 0.85)]
    ancho = float(np.percentile(np.abs(franja[:, 0]), 99.8)) * 2
    ejes = {}
    for clave, lista in ruedas.items():
        cs = np.array([c[:] for _, c in lista])
        vs = np.array([v.co[:] for q, _ in lista for v in q.data.vertices])
        # Ruedas dobles o de dos ejes: el cubo va al centro del grupo
        ejes[clave] = Vector((float(cs[:, 0].mean()), float((vs[:, 1].min() + vs[:, 1].max()) / 2), float((vs[:, 2].min() + vs[:, 2].max()) / 2)))
        ejes[clave, "r"] = float(vs[:, 2].max() - vs[:, 2].min()) / 2
    radio = ejes[(True, True), "r"]
    ye, yt = ejes[(True, True)].y, ejes[(False, True)].y
    batalla = ye - yt
    medidas = {"ancho": round(ancho, 3), "alto": round(float(np.percentile(todo[:, 2], 99.9)), 3), "largo": round(float(todo[:, 1].max() - todo[:, 1].min()), 3), "radio": round(radio, 3)}
    # El centro del coche queda a la mitad de su largo
    corre = -float(todo[:, 1].max() + todo[:, 1].min()) / 2
    # Arreglos de cada servicio
    extra = []
    dg = bpy.context.evaluated_depsgraph_get()
    if especial:
        vs, fs = [], []
        for q in cuerpo + puertas[-1] + puertas[1]:
            if q["g"] in ("pint", "laca"):
                b = len(vs)
                vs += [v.co.copy() for v in q.data.vertices]
                fs += [tuple(b + i for i in p.vertices) for p in q.data.polygons]
        arbol = BVHTree.FromPolygons(vs, fs)
        techo = lambda y: arbol.ray_cast(Vector((0, y, 5)), Vector((0, 0, -1)))[0].z
        letras = {}
        if especial == "taxi":
            for q in [q for q in cuerpo if q["g"] == "pint"]:
                pieza = corta(q, [(Vector((0, 0, 0.70)), Vector((0, 0, 1)))], lambda c, m: c.z < 0.70 + m)
                if pieza:
                    pieza.data.materials.clear()
                    pieza.data.materials.append(G["laca"])
                    tinta(pieza.data, lineal("a8501f"))
                    pieza["g"], pieza["k"] = "laca", "Franja"
                    cuerpo.append(pieza)
            letras = {s: letrero("TAXI", 0.30, "1c1a18", s, 0.42, 0.80, arbol, G["laca"]) for s in (-1, 1)}
            zt = techo(-0.05) + 0.1
            extra.append(bloque("Copete", (0.62, 0.17, 0.17), Vector((0, -0.05, zt)), G["laca"], "ffe9a8"))
            for s in (-1, 1):
                l = letrero("TAXI", 0.16, "1c1a18", 1, 0, 0, arbol, G["laca"])
                # El mismo letrero, acostado sobre las caras del copete
                for v in l.data.vertices:
                    v.co = Vector((-s * v.co.y, -0.05 + s * 0.089, zt + v.co.z)) if s > 0 else Vector((v.co.y, -0.05 - 0.089, zt + v.co.z))
                l.data.update()
                if np.mean([p.normal.y for p in l.data.polygons]) * s < 0:
                    l.data.flip_normals()
                extra.append(l)
        elif especial == "patrulla":
            letras = {s: letrero("POLICÍA", 0.27, "14213f", s, 0.28, 0.74, arbol, G["laca"]) for s in (-1, 1)}
        elif especial == "swat":
            letras = {s: letrero("FUERZAS ESPECIALES", 0.17, "cfd4d8", s, -0.02, 0.86, arbol, G["laca"]) for s in (-1, 1)}
        elif especial == "ejercito":
            letras = {s: letrero("EJÉRCITO", 0.2, "d9dccb", s, 0.38, 1.0, arbol, G["laca"]) for s in (-1, 1)}
        for s, l in letras.items():
            l["g"], l["k"] = "laca", "Letras"
            (puertas[s] if puertas[s] else cuerpo).append(l)
        if especial in ("patrulla", "swat"):
            y = -0.05 if especial == "patrulla" else -0.1
            zt = techo(y)
            if especial == "patrulla":
                alto = max(v.co.z for q in cuerpo for v in q.data.vertices if abs(v.co.x) < 0.5 and abs(v.co.y - y) < 0.12 and v.co.z < zt + 0.3)
                zt = max(zt, alto - 0.11)
            else:
                extra.append(bloque("Barra", (1.12, 0.26, 0.05), Vector((0, y, zt + 0.05)), G["mate"], "15171a"))
            for s, n, c in ((-1, "SirenaRoja", "ff2018"), (1, "SirenaAzul", "2050ff")):
                luz = grupo_nuevo(n, lineal(c), 0.0, 0.2)
                b = principled(luz)
                b.inputs["Emission Color"].default_value = (*lineal(c), 1)
                b.inputs["Emission Strength"].default_value = 1.0
                o = bloque(n, (0.5, 0.24, 0.11), Vector((s * 0.29, y, zt + 0.115)), luz, "ffffff")
                o["suelto"] = 1
    # Puertas de los que las traen en una sola carroceria: el mismo hueco que usa scripts/car_doors.gd
    z_ini = ye - (radio + 0.13)
    if not puertas[-1]:
        z_fin = z_ini - min(max(batalla * 0.42, 0.9), 1.35)
        adentro = ancho / 2 - 0.34
        bajo = radio * 0.78
        for s in (-1, 1):
            cand = [v.co.z for q in cuerpo if q["g"] in ("pint", "vidrio", "laca", "metal") for v in q.data.vertices if v.co.x * s > adentro and z_fin < v.co.y < z_ini]
            arriba = max(cand) - 0.015
            dentro = lambda c, m, s=s: c.x * s > adentro - m * 0.2 and z_fin - m < c.y < z_ini + m and bajo - m < c.z < arriba + m
            planos = [(Vector((0, z_ini, 0)), Vector((0, 1, 0))), (Vector((0, z_fin, 0)), Vector((0, 1, 0))), (Vector((0, 0, bajo)), Vector((0, 0, 1))), (Vector((0, 0, arriba)), Vector((0, 0, 1)))]
            for q in list(cuerpo):
                pieza = corta(q, planos, dentro)
                if pieza:
                    pieza["g"], pieza["k"] = q["g"], q["k"]
                    puertas[s].append(pieza)
        bisagra_y = z_ini
    else:
        bisagra_y = max(v.co.y for q in puertas[-1] if q["g"] == "pint" for v in q.data.vertices)
    # Version lejana
    lejos = []
    for q in cuerpo + rojos + puertas[-1] + puertas[1] + [x for x, _ in sum((v for k, v in ruedas.items() if k in ((True, True), (True, False), (False, True), (False, False))), [])]:
        if q["k"].startswith(INTERIOR) and q["g"] != "laca" or q["k"].startswith(("Gap", "Seal", "Letras", "Wiper", "Under", "LED")):
            continue
        d = q.copy()
        d.data = q.data.copy()
        sc.collection.objects.link(d)
        c = {"vidrio": (0.02, 0.028, 0.034), "rojo": (0.4, 0.01, 0.012)}.get(q["g"])
        if q["g"] == "pint":
            tinta(d.data, (1, 1, 1), 0.0)
        elif c:
            tinta(d.data, c)
        n = len(d.data.polygons)
        adelgaza(d, max(0.03, min(1.0, 60 / max(n, 1)), 0.2 if q["k"] == "Franja" else {"pint": 0.16, "vidrio": 0.12, "laca": 0.1}.get(q["g"], 0.07)))
        lejos.append(d)
    for o in extra:
        d = o.copy()
        d.data = o.data.copy()
        sc.collection.objects.link(d)
        lejos.append(d)
    lejos = junta(lejos, "Lejos")
    lejos.data.materials.clear()
    lejos.data.materials.append(grupo_nuevo("Lejos", (1, 1, 1), 0.1, 0.5))
    for p in lejos.data.polygons:
        p.material_index = 0
    hechos = [junta(cuerpo + extra, "Body"), lejos]
    if rojos:
        hechos.append(junta(rojos, "Piloto trasero"))
    for s, n in ((-1, "Puerta_L"), (1, "Puerta_R")):
        p = junta(puertas[s], n)
        eje = Vector((s * (ancho / 2 - 0.05), bisagra_y, 0))
        p.data.transform(Matrix.Translation(-eje))
        p.location = eje
        hechos.append(p)
    if volante:
        v = junta(volante, "Steering")
        hechos.append(v)
    hechos += [o for o in sc.objects if o.get("suelto")]
    for o in hechos:
        o.location.y += corre
    for clave, n in (((True, True), "FrontLeft"), ((True, False), "FrontRight"), ((False, True), "BackLeft"), ((False, False), "BackRight")):
        r = junta([q for q, _ in ruedas[clave]], "Wheel" + n)
        r.data.transform(Matrix.Translation(-ejes[clave]))
        cubo = bpy.data.objects.new(n, None)
        sc.collection.objects.link(cubo)
        cubo.location = ejes[clave] + Vector((0, corre, 0))
        r.parent = cubo
        hechos += [r, cubo]
    for x in bpy.context.selected_objects:
        x.select_set(False)
    for o in hechos:
        o.select_set(True)
    os.makedirs(SALIDA, exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(SALIDA, nombre + ".glb"), export_format="GLB", use_selection=True, export_apply=False, export_texcoords=False,
        export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_active_vertex_color_when_no_material=True, export_animations=False, export_yup=True)
    tri = lambda o: sum(len(p.vertices) - 2 for p in o.data.polygons)
    medidas["tris"] = sum(tri(o) for o in hechos if o.type == "MESH" and o.name != "Lejos")
    medidas["lejos"] = tri(lejos)
    medidas["color"] = ["%.3f" % c for c in base]
    medidas["mb"] = round(os.path.getsize(os.path.join(SALIDA, nombre + ".glb")) / 1e6, 1)
    print("COCHE", nombre, json.dumps(medidas))


if __name__ == "__main__":
    for n in (ARG[1:] or COCHES):
        arma(n)
