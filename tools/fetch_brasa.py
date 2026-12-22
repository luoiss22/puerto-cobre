"""Descarga de Poly Haven (CC0) las rocas y los suelos de la ladera del Volcán Tizón.

Uso: python tools/fetch_brasa.py
Los modelos quedan en assets/isla_brasa/rocas/<id>/<id>.gltf con sus texturas de 1K y los suelos en
assets/isla_brasa/superficies/<nombre>_diff.jpg. No vuelve a bajar lo que ya existe.
Al final reescribe assets/isla_brasa/rocas/sources.json.
"""
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import json
import urllib.request

REPO = Path(__file__).resolve().parents[1]
ROCAS = REPO / 'assets/isla_brasa/rocas'
SUELOS = REPO / 'assets/isla_brasa/superficies'
MODELS = {
    'rock_07': 'Peñas de la ladera, con óxido',
    'rock_09': 'Peñas de la ladera, con óxido',
    'moon_rock_02': 'Bloques de basalto y tezontle',
    'moon_rock_03': 'Bloques de basalto y tezontle',
    'moon_rock_04': 'Bloques de basalto y tezontle',
    'moon_rock_06': 'Bloques de basalto y tezontle',
    'dead_quiver_trunk': 'Dragos secos junto a las coladas viejas',
}
TEXTURES = {
    'terrain_red_01': ('picon', 'Ceniza negra gruesa'),
    'red_laterite_soil_stones': ('escoria', 'Escoria roja de la parte alta'),
    'rocky_trail': ('pedregal', 'Ladera seca y pedregosa'),
    'cliff_side': ('corte', 'Cortes del cerro junto al camino'),
}


def read(url):
    request = urllib.request.Request(url, headers={'User-Agent': 'PuertoCobreAssetImporter/1.0'})
    with urllib.request.urlopen(request, timeout=120) as response:
        return response.read()


def download(job):
    url, destination = job
    if destination.exists():
        return
    destination.parent.mkdir(parents=True, exist_ok=True)
    destination.write_bytes(read(url))


jobs = []
manifest = {'license': 'CC0-1.0', 'source': 'https://polyhaven.com', 'resolution': '1k', 'models': [], 'textures': []}
for asset_id, use in MODELS.items():
    files = json.loads(read('https://api.polyhaven.com/files/' + asset_id))
    model = files['gltf']['1k']['gltf']
    folder = ROCAS / asset_id
    jobs.append((model['url'], folder / (asset_id + '.gltf')))
    jobs.extend((item['url'], folder / name) for name, item in model['include'].items())
    manifest['models'].append({'id': asset_id, 'uso': use, 'source': 'https://polyhaven.com/a/' + asset_id, 'download': model['url']})
for asset_id, (name, use) in TEXTURES.items():
    files = json.loads(read('https://api.polyhaven.com/files/' + asset_id))
    image = files['Diffuse']['1k']['jpg']
    jobs.append((image['url'], SUELOS / (name + '_diff.jpg')))
    manifest['textures'].append({'id': asset_id, 'archivo': name + '_diff.jpg', 'uso': use, 'source': 'https://polyhaven.com/a/' + asset_id, 'download': image['url']})
with ThreadPoolExecutor(max_workers=6) as executor:
    list(executor.map(download, jobs))
(ROCAS / 'sources.json').write_text(json.dumps(manifest, indent=2, ensure_ascii=False), encoding='utf-8')
print(json.dumps({'models': len(MODELS), 'textures': len(TEXTURES), 'files': len(jobs)}))
