"""Baja de Poly Haven (CC0) los originales que usa tools/build_cardenillo_natural.py.

Uso: python tools/fetch_cardenillo.py <carpeta>
Son unos 200 MB y no se guardan en el repo. Lo que ya existe no se vuelve a bajar.
Se toman de la copia pública github.com/zuujis-cc0, que conserva los archivos y la licencia.
"""
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import json
import sys
import urllib.error
import urllib.request

RAIZ = 'https://raw.githubusercontent.com/zuujis-cc0/'
SALIDA = Path(sys.argv[1])
MODELOS = {
    'island_tree_01': ('nature-2', '1k'), 'island_tree_02': ('nature-2', '1k'), 'rock_moss_set_02': ('nature-5', '2k'),
    'namaqualand_boulder_02': ('nature-3', '2k'), 'namaqualand_boulder_03': ('nature-3', '2k'),
    'namaqualand_boulder_05': ('nature-3', '2k'), 'namaqualand_boulder_06': ('nature-3', '2k'),
}
TEXTURAS = {
    'medieval_blocks_05': '*', 'brown_planks_03': '*', 'rocky_trail': '*', 'concrete_wall_008': 'concrete',
    'concrete_pavement': 'brick-and-block-2', 'coast_sand_01': 'ground-and-terrain', 'withered_grass': 'ground-and-terrain-5',
    'aerial_grass_rock': 'stone', 'marble_cliff_05': 'stone-2', 'marble_cliff_03': 'stone-2',
}
DONDE = ['stone', 'stone-2', 'stone-3', 'stone-4', 'stone-5', 'brick-and-block', 'brick-and-block-2', 'brick-and-block-3',
         'brick-and-block-4', 'ground-and-terrain', 'ground-and-terrain-2', 'ground-and-terrain-3', 'ground-and-terrain-4',
         'ground-and-terrain-5', 'wood', 'wood-2', 'wood-3', 'wood-4']


def bajar(url, destino):
    if destino.exists():
        return
    destino.parent.mkdir(parents=True, exist_ok=True)
    with urllib.request.urlopen(url, timeout=120) as respuesta:
        destino.write_bytes(respuesta.read())


def modelo(nombre):
    repo, tamano = MODELOS[nombre]
    base = f'{RAIZ}polyhaven-models-{repo}/main/{nombre}/{tamano}/'
    gltf = SALIDA / nombre / f'{nombre}_{tamano}.gltf'
    bajar(base + gltf.name, gltf)
    datos = json.loads(gltf.read_text(encoding='utf-8'))
    for pieza in datos['buffers'] + datos.get('images', []):
        bajar(base + pieza['uri'], SALIDA / nombre / pieza['uri'])
    return nombre


def textura(nombre):
    lugares = DONDE if TEXTURAS[nombre] == '*' else [TEXTURAS[nombre]]
    for lugar in lugares:
        try:
            bajar(f'{RAIZ}polyhaven-textures-{lugar}/main/{nombre}/2k/{nombre}_diff_2k.jpg', SALIDA / 'tex' / f'{nombre}_diff.jpg')
            return nombre
        except urllib.error.HTTPError:
            continue
    raise SystemExit('No se encontró ' + nombre)


with ThreadPoolExecutor(max_workers=6) as grupo:
    print(list(grupo.map(modelo, MODELOS)) + list(grupo.map(textura, TEXTURAS)))
