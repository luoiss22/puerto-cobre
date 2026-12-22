"""Prepara los efectos de assets/sonidos/.

Uso: python tools/build_sonidos.py   (necesita numpy, scipy y ffmpeg en el PATH)
Baja de OpenGameArt grabaciones con licencia CC0, las recorta, les da cuerpo y las guarda en mono.
Motor, sirena, claxon, derrape y lava se sintetizan aquí: son bucles que cierran sin corte.
scripts/sonidos.gd toma <nombre>_1, <nombre>_2... como variantes y alterna entre ellas.
"""
from pathlib import Path
import json
import subprocess
import urllib.parse
import urllib.request
import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, sosfilt, resample

REPO = Path(__file__).resolve().parents[1]
CACHE = REPO / '.tools/sonidos'
OUT = REPO / 'assets/sonidos'
SR = 44100
OGA = 'https://opengameart.org/sites/default/files/'
FUENTES = {
    'guns': ('gunshot-sounds', 'sounds.zip', 'Tabasco'),
    'pistol': ('gunshots', '22%20Pistol.wav', 'kurt'),
    'chunky': ('chunky-explosion', 'Chunky%20Explosion.mp3', 'Joth'),
    'varios': ('various-sound-effects-0', 'dull_explosion.wav', 'Spring Spring'),
    'crash': ('crash-collision', 'qubodup-crash.ogg', 'qubodup'),
    'cc0': ('100-cc0-sfx', '100-CC0-SFX_0.zip', 'rubberduck'),
    'punch': ('punch', 'qubodupPunch.7z', 'qubodup'),
    'pasos': ('fantozzis-footsteps-grasssand-stone', 'Fantozzi-footsteps.7z', 'Fantozzi y qubodup'),
    'grava': ('42-snow-and-gravel-footsteps', 'corsica_s-walking_in_snow.7z', 'Corsica_S y qubodup'),
    'heli': ('helicopter-sfx', 'heli.ogg', 'WuxiaScrub'),
    'clang': ('33-metal-clang-sounds-cast-iron-pans', 'cast_iron_clangs.7z', 'bart'),
    'clink': ('metal-impact-sounds', 'clink2.wav', 'Brian MacIntosh'),
}
rng = np.random.default_rng(41)


def bajar(clave):
    slug, archivo, _ = FUENTES[clave]
    carpeta = CACHE / clave
    destino = carpeta / urllib.parse.unquote(archivo)
    if not destino.exists():
        carpeta.mkdir(parents=True, exist_ok=True)
        pedido = urllib.request.Request(OGA + archivo, headers={'User-Agent': 'Mozilla/5.0 PuertoCobreAssetImporter/1.0'})
        destino.write_bytes(urllib.request.urlopen(pedido, timeout=120).read())
        if destino.suffix in ('.zip', '.7z'):
            subprocess.run(['tar', '-xf', str(destino), '-C', str(carpeta)], check=True)
    return carpeta


def leer(clave, nombre):
    ruta = next(p for p in sorted(bajar(clave).rglob('*')) if p.name == nombre)
    crudo = subprocess.run(['ffmpeg', '-v', 'quiet', '-i', str(ruta), '-ac', '1', '-ar', str(SR), '-f', 'f32le', '-'], capture_output=True).stdout
    return np.frombuffer(crudo, np.float32).astype(np.float64)


def filtro(x, lo=None, hi=None):
    if lo:
        x = sosfilt(butter(2, lo, 'high', fs=SR, output='sos'), x)
    if hi:
        x = sosfilt(butter(2, hi, 'low', fs=SR, output='sos'), x)
    return x


def tono(x, factor):
    """Baja (factor < 1) o sube el tono cambiando la duración"""
    return resample(x, int(len(x) / factor))


def recorte(x, desde, largo, cola=0.08):
    a = int(desde * SR)
    y = x[a:a + int(largo * SR)].copy()
    n = min(len(y), int(cola * SR))
    y[-n:] *= np.cos(np.linspace(0, np.pi / 2, n)) ** 2
    y[:44] *= np.linspace(0, 1, min(44, len(y)))
    return y


def arranque(x, cerca, ventana=0.25):
    """Segundo exacto del golpe cerca de un tiempo aproximado, 4 ms antes de la subida"""
    a = max(0, int((cerca - ventana) * SR))
    tramo = np.abs(x[a:a + int(2 * ventana * SR)])
    return max(0.0, (a + int(np.argmax(tramo > tramo.max() * 0.35))) / SR - 0.004)


def mezclar(*capas):
    largo = max(len(c) for c, _ in capas)
    y = np.zeros(largo)
    for capa, g in capas:
        y[:len(capa)] += capa / (np.abs(capa).max() + 1e-9) * g
    return y


def t(segundos):
    return np.arange(int(segundos * SR)) / SR


def golpe_bajo(largo, f0, f1, caida):
    s = t(largo)
    return np.sin(2 * np.pi * np.cumsum(f1 + (f0 - f1) * np.exp(-s * 18)) / SR) * np.exp(-s * caida)


def eco(largo, caida, hi):
    s = t(largo)
    return filtro(rng.standard_normal(len(s)), 80, hi) * np.exp(-s * caida) * np.minimum(1, s / 0.02)


def guardar(nombre, x, pico=0.89, suave=1.0):
    x = x / (np.abs(x).max() + 1e-9)
    if suave > 1.0:
        x = np.tanh(x * suave) / np.tanh(suave)
    datos = (x * pico * 32767).astype(np.int16)
    OUT.mkdir(parents=True, exist_ok=True)
    wavfile.write(OUT / (nombre + '.wav'), SR, datos)
    print('%-22s %.2f s' % (nombre, len(x) / SR))


# --- Bucles: todo se filtra en frecuencia, así el final empalma con el principio -------------

def espectro(n, forma):
    f = np.fft.rfftfreq(n, 1 / SR)
    return np.fft.irfft(np.fft.rfft(rng.standard_normal(n)) * forma(f), n)


def lento(n, hasta, piso):
    """Vaivén aleatorio que también cierra el bucle, entre `piso` y 1"""
    y = espectro(n, lambda f: (f > 0) * (f < hasta) * 1.0)
    y = (y - y.min()) / (y.max() - y.min())
    return piso + (1 - piso) * y


def motor():
    largo, chispa = 2.0, 64.0
    n = int(largo * SR)
    tren = np.zeros(n)
    fuerza = np.array([1.0, 0.8, 0.93, 0.74])
    total = int(largo * chispa)
    golpes = fuerza[np.arange(total) % 4] * (1 + 0.07 * rng.standard_normal(total))
    lugar = ((np.arange(total) + 0.018 * rng.standard_normal(total)) / chispa * SR).astype(int) % n
    s = np.arange(int(0.012 * SR)) / SR
    pulso = (s / 0.0011) * np.exp(1 - s / 0.0011) - 0.42 * np.exp(-((s - 0.0052) / 0.0016) ** 2)
    for g, p in zip(golpes, lugar):
        tren[(p + np.arange(len(pulso))) % n] += pulso * g
    # Resonancias del escape y del cofre
    f = np.fft.rfftfreq(n, 1 / SR)
    cuerpo = 0.16 / (1 + (f / 260) ** 2)
    for centro, ancho, g in [(88, 26, 1.0), (172, 44, 0.8), (315, 70, 0.55), (560, 120, 0.4), (980, 210, 0.22), (1900, 520, 0.1)]:
        cuerpo = cuerpo + g / (1 + ((f - centro) / ancho) ** 2)
    escape = np.fft.irfft(np.fft.rfft(tren) * cuerpo * (f > 25), n)
    soplo = espectro(n, lambda q: (q > 350) * 1.0 / (1 + (q / 1900) ** 2))
    envolvente = np.fft.irfft(np.fft.rfft(np.abs(tren)) / (1 + (f / 120) ** 2), n)
    y = escape / np.abs(escape).max() + 0.13 * soplo / np.abs(soplo).max() * (0.35 + envolvente / envolvente.max())
    guardar('motor', y, 0.8, 1.6)


def sirena():
    largo = 4.4
    n = int(largo * SR)
    fase = np.arange(n) / n
    sube = 0.5 - 0.5 * np.cos(2 * np.pi * np.where(fase < 0.38, fase / 0.76, 0.5 + (fase - 0.38) / 1.24))
    freq = 610 + 840 * sube
    vueltas = freq.sum() / SR
    ph = 2 * np.pi * np.cumsum(freq * round(vueltas) / vueltas) / SR
    y = np.tanh(2.6 * np.sin(ph)) + 0.25 * np.sin(2 * ph)
    f = np.fft.rfftfreq(n, 1 / SR)
    bocina = 0.05 + sum(g / (1 + ((f - c) / w) ** 2) for c, w, g in [(820, 260, 0.9), (1450, 380, 1.0), (2700, 520, 0.5)])
    y = np.fft.irfft(np.fft.rfft(y) * bocina * (f > 300) / (1 + (f / 4200) ** 4), n)
    # Rebote contra los edificios
    for retraso, g in [(0.083, 0.28), (0.161, 0.2), (0.29, 0.12)]:
        y = y + g * np.roll(y, int(retraso * SR))
    guardar('sirena', y, 0.72)


def claxon():
    s = t(0.62)
    y = np.zeros(len(s))
    for f0 in (415.0, 521.0):
        for k in range(1, 16):
            q = f0 * k
            formante = 0.35 + 1.0 / (1 + ((q - 1250) / 480) ** 2) + 0.7 / (1 + ((q - 2700) / 600) ** 2)
            y += np.sin(2 * np.pi * q * s * (1 + 0.0006 * np.sin(2 * np.pi * 5 * s)) + k) * formante / k ** 0.75
    y *= np.minimum(1, s / 0.014) * np.minimum(1, (0.62 - s) / 0.07)
    guardar('claxon', mezclar((y, 1.0), (np.concatenate([np.zeros(int(0.07 * SR)), y * 0.5]), 0.16)), 0.75, 1.3)


def derrape():
    n = int(2.4 * SR)
    y = np.zeros(n)
    for centro, ancho, g in [(790, 16, 1.0), (925, 26, 0.8), (1180, 22, 0.7), (1630, 40, 0.45), (2380, 70, 0.25)]:
        banda = espectro(n, lambda f: 1 / (1 + ((f - centro) / ancho) ** 4))
        y += g * banda / np.abs(banda).max() * lento(n, 9, 0.35)
    roce = espectro(n, lambda f: (f > 400) / (1 + (f / 3000) ** 2))
    y += 0.5 * roce / np.abs(roce).max() * lento(n, 14, 0.5)
    guardar('derrape', y, 0.75, 1.4)


def hervor():
    n = int(6.0 * SR)
    fondo = espectro(n, lambda f: (f > 30) / (1 + (f / 130) ** 3))
    y = 0.55 * fondo / np.abs(fondo).max() * lento(n, 2.0, 0.45)
    for _ in range(38):
        d = rng.uniform(0.1, 0.32)
        s = t(d)
        f0 = rng.uniform(58, 125)
        burbuja = np.sin(2 * np.pi * np.cumsum(f0 * (1 + 1.5 * (s / d) ** 2)) / SR) * np.sin(np.pi * s / d) ** 1.4
        y[(int(rng.uniform(0, n)) + np.arange(len(s))) % n] += burbuja * rng.uniform(0.15, 0.6)
    for _ in range(90):
        s = t(rng.uniform(0.004, 0.016))
        y[(int(rng.uniform(0, n)) + np.arange(len(s))) % n] += rng.standard_normal(len(s)) * np.exp(-s * 420) * rng.uniform(0.03, 0.13)
    guardar('hervor', y, 0.8, 1.2)


def helicoptero():
    x = leer('heli', 'heli.ogg')
    # Diez golpes de aspa y un cruce de un cuarto de segundo entre el final y el principio
    n, c = int(3.3 * SR), int(0.25 * SR)
    x = x[int(14.0 * SR):int(14.0 * SR) + n + c]
    w = np.linspace(0, 1, c)
    y = x[:n].copy()
    y[:c] = x[:c] * np.sqrt(w) + x[n:n + c] * np.sqrt(1 - w)
    guardar('helicoptero', y, 0.8, 1.5)


# --- Golpes y tiros --------------------------------------------------------------------------

def disparos():
    cz, sks, mosin, escopeta, chica = leer('guns', 'cz.wav'), leer('guns', 'sks.wav'), leer('guns', 'mosin.wav'), leer('guns', 'shotty.wav'), leer('pistol', '22 Pistol.wav')

    def tiro(x, cerca, largo, grave, cola, factor=1.0):
        y = filtro(recorte(x, arranque(x, cerca), largo, largo * 0.6), 45, 11000)
        y = tono(y, factor)
        return mezclar((y, 1.0), (golpe_bajo(largo, 170, 48, 24), grave), (eco(cola, 9 / cola, 2600), 0.09))

    for k, cerca in enumerate([2.8, 4.04]):
        guardar('disparo_pistola_%d' % (k + 1), tiro(cz, cerca, 0.42, 0.55, 0.7), suave=1.8)
    for k, cerca in enumerate([0.12, 0.56, 0.92]):
        guardar('disparo_subfusil_%d' % (k + 1), tiro(chica, cerca, 0.24, 0.5, 0.35, 0.86), 0.8, 2.0)
    guardar('disparo_escopeta_1', tiro(escopeta, 0.05, 0.62, 0.8, 1.0, 0.86), suave=2.2)
    guardar('disparo_escopeta_2', tiro(escopeta, 0.05, 0.62, 0.8, 1.0, 0.8), suave=2.2)
    for k, cerca in enumerate([2.28, 6.0]):
        guardar('disparo_rifle_%d' % (k + 1), tiro(sks, cerca, 0.5, 0.6, 0.9), suave=2.0)
    guardar('disparo_rifle_3', tiro(mosin, 5.96, 0.5, 0.65, 0.9), suave=2.0)


def explosiones():
    a, b = leer('chunky', 'Chunky Explosion.mp3'), leer('varios', 'dull_explosion.wav')
    guardar('explosiones_1', mezclar((recorte(a, arranque(a, 0.2), 3.4, 1.6), 1.0), (golpe_bajo(1.4, 95, 30, 3.4), 0.7)), 0.95, 1.7)
    guardar('explosiones_2', mezclar((recorte(tono(b, 0.85), 0, 3.4, 1.5), 1.0), (golpe_bajo(1.4, 85, 28, 3.0), 0.7)), 0.95, 1.7)


def choques():
    for k, (portazo, lamina, vidrio, g) in enumerate([('slam_02', 'metal_12', 'glass_04', 0.3), ('slam_06', 'metal_04', 'glass_05', 0.35), ('slam_07', 'metal_10', 'glass_02', 0.22)]):
        capas = [(tono(leer('cc0', portazo + '.ogg'), 0.8), 1.0), (tono(leer('cc0', lamina + '.ogg'), 0.72), 0.55), (leer('cc0', vidrio + '.ogg'), g), (golpe_bajo(0.4, 120, 45, 16), 0.6)]
        if k != 1:
            capas.append((leer('crash', 'qubodup-crash.ogg'), 0.6))
        guardar('choque_%d' % (k + 1), recorte(mezclar(*capas), 0, 1.1, 0.4), 0.9, 1.6)


def golpes():
    for k in range(5):
        x = leer('punch', 'qubodupPunch0%d.ogg' % (k + 1))
        guardar('golpes_%d' % (k + 1), recorte(filtro(x, 40, 7000), arranque(x, 0.1), 0.34, 0.2), 0.85, 1.4)


def pasos():
    pies = [lado + str(k) for k in (1, 2, 3) for lado in ('L', 'R')]
    for k, pie in enumerate(pies):
        x = leer('pasos', 'Fantozzi-Stone%s.ogg' % pie)
        y = recorte(filtro(x, 60, 5200), max(0, arranque(x, 0.08) - 0.01), 0.24, 0.14)
        guardar('paso_pavimento_%d' % (k + 1), mezclar((y, 0.8), (golpe_bajo(0.12, 130, 62, 42), 0.5)), 0.7)
        x = leer('pasos', 'Fantozzi-Sand%s.ogg' % pie)
        guardar('paso_pasto_%d' % (k + 1), recorte(filtro(x, 120, 3600), 0, 0.28, 0.16), 0.55)
    for k, n in enumerate(['04', '05', '09', '10', '12']):
        x = leer('grava', 'Corsica_S-Walking_on_snow_covered_gravel_%s.flac' % n)
        guardar('paso_tierra_%d' % (k + 1), recorte(filtro(x, 90, 6000), arranque(x, 0.25) - 0.02, 0.32, 0.18), 0.6)


def polea():
    campana, diente = leer('clang', 'cast iron clangs - Marker #1.wav'), leer('clink', 'clink2.wav')
    y = np.zeros(int(2.6 * SR))
    c = tono(campana, 0.55)[:len(y)]
    y[:len(c)] += c / np.abs(c).max()
    for k in range(13):
        d = tono(diente, 0.62 + 0.05 * (k % 3))
        a = int((0.22 + k * 0.135) * SR)
        m = min(len(d), len(y) - a)
        y[a:a + m] += 0.42 * d[:m] / np.abs(d).max() * (0.75 + 0.25 * rng.random())
    guardar('polea', recorte(y, 0, 2.6, 0.7), 0.85, 1.2)


for paso in (motor, sirena, claxon, derrape, hervor, helicoptero, disparos, explosiones, choques, golpes, pasos, polea):
    paso()
manifiesto = {'license': 'CC0-1.0', 'source': 'https://opengameart.org', 'sounds': [{'id': s, 'archivo': urllib.parse.unquote(a), 'autor': q, 'source': 'https://opengameart.org/content/' + s} for s, a, q in FUENTES.values()]}
(OUT / 'sources.json').write_text(json.dumps(manifiesto, indent=2, ensure_ascii=False), encoding='utf-8')
