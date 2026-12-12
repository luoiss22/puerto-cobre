"""Download the public CC0 sources used by the neighborhood importer."""
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import json
import re
import sys
import urllib.request

CACHE = Path(sys.argv[1]).resolve()
CACHE.mkdir(parents=True, exist_ok=True)
KITS = ['modular_urban_apartments_facade', 'modular_factory_facade']
VEHICLES = ['blue-sedan-car', 'brown-hatchback-car', 'compact-cargo-van', 'yellow-taxi-cab']


def read(url):
    request = urllib.request.Request(url, headers={'User-Agent': 'PuertoCobreAssetImporter/1.0'})
    with urllib.request.urlopen(request, timeout=90) as response:
        return response.read()


def download(job):
    url, destination = job
    if destination.exists():
        return
    destination.parent.mkdir(parents=True, exist_ok=True)
    destination.write_bytes(read(url))


manifest = {'license': 'CC0-1.0', 'kits': [], 'vehicles': []}
jobs = []
for kit in KITS:
    files = json.loads(read('https://api.polyhaven.com/files/' + kit))
    model = files['gltf']['1k']['gltf']
    folder = CACHE / kit
    target = folder / (kit + '.gltf')
    jobs.append((model['url'], target))
    jobs.extend((asset['url'], folder / filename) for filename, asset in model['include'].items())
    manifest['kits'].append({'id': kit, 'source': 'https://polyhaven.com/a/' + kit, 'model': str(target), 'resolution': '1k'})
for slug in VEHICLES:
    page_url = 'https://mint.gg/free-3d-models/' + slug
    page = read(page_url).decode('utf-8')
    url = re.search(r'https://cdn\.mint\.gg/owned-artifacts/[a-f0-9]+', page).group(0)
    target = CACHE / (slug + '.glb')
    jobs.append((url, target))
    manifest['vehicles'].append({'id': slug, 'source': page_url, 'download': url, 'model': str(target)})
with ThreadPoolExecutor(max_workers=6) as executor:
    list(executor.map(download, jobs))
(CACHE / 'manifest.json').write_text(json.dumps(manifest, indent=2), encoding='utf-8')
print(json.dumps({'kits': KITS, 'vehicles': VEHICLES, 'files': len(jobs)}))
