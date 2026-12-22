"""Baja de Poly Haven (CC0) las texturas PBR de los edificios coloniales y las calles.

Uso: python tools/fetch_colonial.py <carpeta>

Deja <nombre>_diff.jpg, <nombre>_nor.jpg y <nombre>_rough.jpg en 1K. tools/bake_colonial.gd las
junta en dos Texture2DArray dentro de assets/city/colonial/. Cada archivo se compara con el MD5
que publica Poly Haven.
"""
import concurrent.futures as cf
import hashlib
import json
import pathlib
import sys
import urllib.request

# El orden es el número de capa que usan tools/bake_colonial.gd y shaders/colonial.gdshader
EDIFICIOS = ["white_plaster_rough_01", "red_brick_plaster_patch_02", "seaworn_sandstone_brick", "coral_stone_wall",
             "distressed_painted_planks", "clay_roof_tiles_02", "concrete_floor_worn_001", "weathered_planks"]
CALLES = ["cobblestone_05", "rock_tile_floor", "grassy_cobblestone"]
MAPAS = {"diff": "Diffuse", "nor": "nor_gl", "rough": "Rough"}


def leer(url):
    pedido = urllib.request.Request(url, headers={"User-Agent": "puerto-cobre-build"})
    with urllib.request.urlopen(pedido, timeout=90) as r:
        return r.read()


def bajar(nombre, destino):
    archivos = json.loads(leer(f"https://api.polyhaven.com/files/{nombre}"))
    for corto, largo in MAPAS.items():
        ficha = archivos[largo]["1k"]["jpg"]
        salida = destino / f"{nombre}_{corto}.jpg"
        if salida.exists() and hashlib.md5(salida.read_bytes()).hexdigest() == ficha["md5"]:
            continue
        datos = leer(ficha["url"])
        if hashlib.md5(datos).hexdigest() != ficha["md5"]:
            raise SystemExit(f"{salida.name}: el MD5 no coincide")
        salida.write_bytes(datos)
    return nombre


if __name__ == "__main__":
    destino = pathlib.Path(sys.argv[1])
    destino.mkdir(parents=True, exist_ok=True)
    with cf.ThreadPoolExecutor(6) as grupo:
        for listo in grupo.map(lambda n: bajar(n, destino), EDIFICIOS + CALLES):
            print(listo)
