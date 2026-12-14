"""Descarga de Poly Haven (CC0) el mobiliario de plaza y las piezas de puerto de assets/city/landmarks.

Uso: python tools/fetch_landmarks.py
Cada modelo queda en assets/city/landmarks/<id>/<id>.gltf con su .bin y texturas de 1K.
No vuelve a bajar lo que ya existe. Al final reescribe assets/city/landmarks/sources.json.
"""
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import json
import urllib.request

REPO = Path(__file__).resolve().parents[1]
TARGET = REPO / 'assets/city/landmarks'
MODELS = {
    'modular_wooden_pier': 'Muelle de madera del malecón',
    'lateral_sea_marker': 'Marca lateral en la bocana',
    'ocean_buoy': 'Boyas de la bahía',
    'lifebuoy': 'Salvavidas del muelle',
    'barrel_03': 'Barriles del muelle',
    'CoffeeCart_01': 'Carritos de café en las plazas',
    'plastic_monobloc_chair_01': 'Sillas de plástico junto a los carritos',
    'outdoor_table_chair_set_01': 'Mesita con dos sillas junto a los carritos',
    'modular_street_seating': 'Bancas de las plazas y del malecón',
    'metal_trash_can': 'Botes de basura de las plazas y del malecón',
    'planter_pot_clay': 'Macetas de barro alrededor de las fuentes',
    'utility_box_02': 'Gabinete de luz en la esquina de cada plaza',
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
manifest = {'license': 'CC0-1.0', 'source': 'https://polyhaven.com', 'resolution': '1k', 'models': []}
for asset_id, use in MODELS.items():
    files = json.loads(read('https://api.polyhaven.com/files/' + asset_id))
    model = files['gltf']['1k']['gltf']
    folder = TARGET / asset_id
    jobs.append((model['url'], folder / (asset_id + '.gltf')))
    jobs.extend((item['url'], folder / name) for name, item in model['include'].items())
    manifest['models'].append({
        'id': asset_id, 'uso': use, 'source': 'https://polyhaven.com/a/' + asset_id,
        'download': model['url'], 'model': 'res://assets/city/landmarks/%s/%s.gltf' % (asset_id, asset_id),
    })
with ThreadPoolExecutor(max_workers=6) as executor:
    list(executor.map(download, jobs))
(TARGET / 'sources.json').write_text(json.dumps(manifest, indent=2, ensure_ascii=False), encoding='utf-8')
print(json.dumps({'models': len(MODELS), 'files': len(jobs)}))
