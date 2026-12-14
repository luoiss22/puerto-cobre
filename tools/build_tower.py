"""Blender --background --factory-startup --python tools/build_tower.py

Torre Cobre: rascacielos de unos 920 m que ocupa una manzana completa
La malla tiene pocos cientos de triángulos. Ventanas, pisos y luces los dibuja
shaders/tower.gdshader a partir de la coordenada U (metros a lo largo de cada cara)
y de la altura en el mundo. Prepara art/torre_cobre.blend y assets/city/torre_cobre.glb
"""
import math
from pathlib import Path

import bmesh
import bpy

REPO = Path(__file__).resolve().parents[1]

# Material de cada cara. El nombre llega a Godot y decide el shader que recibe
GLASS, COPPER, CONCRETE, PODIUM = range(4)
MATERIALS = [
    ('Cristal', (0.07, 0.12, 0.15), 0.4, 0.15),
    ('Cobre', (0.62, 0.33, 0.2), 0.75, 0.35),
    ('Concreto', (0.72, 0.7, 0.65), 0.0, 0.8),
    ('Podio', (0.78, 0.74, 0.66), 0.0, 0.7),
]

PODIUM_TOP = 16.0
CROWN = 6.0
# Tramos del tronco: base, cima, semiancho abajo y arriba, chaflán de las esquinas
SECTIONS = [
    (PODIUM_TOP, 230.0, 13.0, 12.0, 2.6),
    (230.0, 430.0, 10.8, 9.6, 2.2),
    (430.0, 610.0, 8.4, 7.2, 1.8),
    (610.0, 760.0, 6.0, 4.8, 1.4),
]
SPIRE_TOP = 920.0


def ring(z, half, chamfer):
    """Ocho esquinas en sentido antihorario visto desde arriba. Las caras pares son
    los lados largos y las impares los chaflanes"""
    a, b = half, half - chamfer
    corners = [(a, -b), (a, b), (b, a), (-b, a), (-a, b), (-a, -b), (-b, -a), (b, -a)]
    return [(x, y, z) for x, y in corners]


class Builder:
    def __init__(self):
        self.bm = bmesh.new()
        self.uv = self.bm.loops.layers.uv.new('UVMap')

    def quad(self, p, mat):
        """p: abajo izquierda, abajo derecha, arriba derecha, arriba izquierda,
        vistos desde fuera. U corre en metros desde el centro de la cara"""
        verts = [self.bm.verts.new(v) for v in p]
        face = self.bm.faces.new(verts)
        face.material_index = mat
        bottom = math.dist(p[0][:2], p[1][:2])
        top = math.dist(p[3][:2], p[2][:2])
        us = [-bottom / 2, bottom / 2, top / 2, -top / 2]
        for loop, u, v in zip(face.loops, us, p):
            loop[self.uv].uv = (u, v[2])
        return face

    def band(self, z0, z1, half0, half1, chamfer, long_mat, corner_mat):
        low, high = ring(z0, half0, chamfer), ring(z1, half1, chamfer)
        for i in range(8):
            j = (i + 1) % 8
            mat = long_mat if i % 2 == 0 else corner_mat
            self.quad([low[i], low[j], high[j], high[i]], mat)

    def ledge(self, z, outer, inner, mat):
        """Terraza horizontal entre dos anillos a la misma altura"""
        for i in range(8):
            j = (i + 1) % 8
            self.quad([outer[i], outer[j], inner[j], inner[i]], mat)

    def fins(self, z0, z1, half0, half1, chamfer):
        """Dos aletas de cobre por lado largo, a un tercio y dos tercios de la cara"""
        low, high = ring(z0, half0, chamfer), ring(z1, half1, chamfer)
        for i in range(0, 8, 2):
            j = i + 1
            for t in (1 / 3, 2 / 3):
                base = lerp(low[i], low[j], t)
                tip = lerp(high[i], high[j], t)
                along = normalized(sub(low[j], low[i]))
                out = (along[1], -along[0], 0.0)
                self.fin(base, tip, along, out)

    def fin(self, base, tip, along, out, width=0.45, depth=0.7):
        def corner(p, s, d):
            return (p[0] + along[0] * s + out[0] * d, p[1] + along[1] * s + out[1] * d, p[2])

        w = width / 2
        bl, br = corner(base, -w, 0), corner(base, w, 0)
        blo, bro = corner(base, -w, depth), corner(base, w, depth)
        tl, tr = corner(tip, -w, 0), corner(tip, w, 0)
        tlo, tro = corner(tip, -w, depth), corner(tip, w, depth)
        self.quad([blo, bro, tro, tlo], COPPER)
        self.quad([bro, br, tr, tro], COPPER)
        self.quad([bl, blo, tlo, tl], COPPER)

    def cap(self, points, mat):
        verts = [self.bm.verts.new(v) for v in points]
        face = self.bm.faces.new(verts)
        face.material_index = mat
        for loop in face.loops:
            loop[self.uv].uv = (loop.vert.co.x, loop.vert.co.y)

    def spire(self, z0, z1, radius, mat, sides=8):
        top = self.bm.verts.new((0, 0, z1))
        base = [(math.cos(a) * radius, math.sin(a) * radius, z0)
                for a in (2 * math.pi * k / sides + math.pi / sides for k in range(sides))]
        edge = 2 * radius * math.sin(math.pi / sides)
        for i in range(sides):
            j = (i + 1) % sides
            face = self.bm.faces.new([self.bm.verts.new(base[i]), self.bm.verts.new(base[j]), top])
            face.material_index = mat
            for loop, u, v in zip(face.loops, (-edge / 2, edge / 2, 0), (z0, z0, z1)):
                loop[self.uv].uv = (u, v)


def lerp(a, b, t):
    return tuple(x + (y - x) * t for x, y in zip(a, b))


def sub(a, b):
    return tuple(x - y for x, y in zip(a, b))


def normalized(v):
    length = math.sqrt(sum(x * x for x in v))
    return tuple(x / length for x in v)


def material(name, color, metallic, roughness):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*color, 1)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get('Principled BSDF')
    bsdf.inputs['Base Color'].default_value = (*color, 1)
    bsdf.inputs['Metallic'].default_value = metallic
    bsdf.inputs['Roughness'].default_value = roughness
    return mat


def build_tower():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.unit_settings.system = 'METRIC'
    scene.unit_settings.scale_length = 1.0
    b = Builder()

    # Podio de 30 x 30 m: deja libre la banqueta por donde caminan los peatones
    b.band(0.0, PODIUM_TOP, 15.0, 15.0, 3.5, PODIUM, PODIUM)
    b.ledge(PODIUM_TOP, ring(PODIUM_TOP, 15.0, 3.5), ring(PODIUM_TOP, SECTIONS[0][2], SECTIONS[0][4]), CONCRETE)

    for index, (z0, z1, half0, half1, chamfer) in enumerate(SECTIONS):
        crown_z = z1 - CROWN
        crown_half = half0 + (half1 - half0) * (crown_z - z0) / (z1 - z0)
        b.band(z0, crown_z, half0, crown_half, chamfer, GLASS, COPPER)
        b.fins(z0, crown_z, half0, crown_half, chamfer)
        b.band(crown_z, z1, crown_half, half1, chamfer, CONCRETE, CONCRETE)
        if index + 1 < len(SECTIONS):
            nxt = SECTIONS[index + 1]
            b.ledge(z1, ring(z1, half1, chamfer), ring(z1, nxt[2], nxt[4]), CONCRETE)
        else:
            b.cap(ring(z1, half1, chamfer), CONCRETE)

    b.spire(SECTIONS[-1][1], SPIRE_TOP, 2.2, COPPER)

    mesh = bpy.data.meshes.new('TorreCobre')
    b.bm.to_mesh(mesh)
    b.bm.free()
    for name, color, metallic, roughness in MATERIALS:
        mesh.materials.append(material(name, color, metallic, roughness))
    obj = bpy.data.objects.new('TorreCobre', mesh)
    obj['authoring'] = 'Modelado para Puerto Cobre mediante tools/build_tower.py'
    scene.collection.objects.link(obj)
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    print('TOWER_TRIANGLES', sum(len(p.vertices) - 2 for p in mesh.polygons))

    (REPO / 'assets/city').mkdir(parents=True, exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=str(REPO / 'assets/city/torre_cobre.glb'),
        export_format='GLB', use_selection=True, export_apply=True,
        export_animations=False, export_yup=True, export_extras=True,
    )
    bpy.ops.wm.save_as_mainfile(filepath=str(REPO / 'art/torre_cobre.blend'))
    print('TORRE_COBRE_EXPORTED')


if __name__ == '__main__':
    build_tower()
