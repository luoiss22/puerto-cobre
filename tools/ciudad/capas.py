"""Capas de textura de la ciudad: 512 x 512, en gris, con promedio de medio tono para que el color lo ponga
cada material. python tools/ciudad/capas.py"""
import os

import numpy as np
from PIL import Image, ImageFilter

RAIZ = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SALE = os.path.join(RAIZ, 'assets', 'ciudad', 'capas')
N = 512
rng = np.random.default_rng(3)


def ruido(octavas, x=1, y=1):
    """Ruido que empata en las orillas"""
    s = np.zeros((N, N))
    for k, peso in octavas:
        g = rng.random((max(1, k * y), max(1, k * x)))
        g = np.pad(g, 2, mode='wrap')
        im = Image.fromarray((g * 255).astype('u1'))
        cx, cy = N / (k * x), N / (k * y)
        im = im.resize((round(g.shape[1] * cx), round(g.shape[0] * cy)), Image.BICUBIC)
        a = np.asarray(im, float)[round(2 * cy):round(2 * cy) + N, round(2 * cx):round(2 * cx) + N] / 255
        s += peso * (a - .5)
    return s


def bloques(cols, filas, junta, var, oscuro=.55, orilla=0.):
    """Hiladas cuatrapeadas; cada pieza con su tono"""
    y, x = np.mgrid[0:N, 0:N]
    h, w = N / filas, N / cols
    f = (y // h).astype(int)
    u = (x + (f % 2) * w / 2) % N
    c = (u // w).astype(int) % cols
    tono = rng.normal(0, var, (filas, cols))[f, c]
    d = np.minimum(np.minimum(u % w, w - u % w), np.minimum(y % h, h - y % h))
    m = np.clip(d / junta, 0, 1)
    a = 1 + tono + .18 * ruido([(8, .6), (32, .6), (96, .5)])
    if orilla:
        a += orilla * (np.clip(d / (junta * 4), 0, 1) - 1)
    return a * m + (oscuro + .1 * ruido([(32, 1)])) * (1 - m)


def foto(ruta, contraste=1.):
    a = np.asarray(Image.open(os.path.join(RAIZ, ruta)).convert('L').resize((N, N), Image.LANCZOS), float)
    # Quita las manchas grandes, que se notan al repetirse
    im = Image.fromarray(np.tile(a, (3, 3)).astype('u1')).filter(ImageFilter.GaussianBlur(70))
    g = np.asarray(im, float)[N:2 * N, N:2 * N]
    return 1 + (a / np.maximum(g, 8) - 1) * contraste


def rayas(cols, junta, var, veta):
    y, x = np.mgrid[0:N, 0:N]
    w = N / cols
    c = (x // w).astype(int)
    d = np.minimum(x % w, w - x % w)
    m = np.clip(d / junta, 0, 1)
    return (1 + rng.normal(0, var, cols)[c] + veta) * (.45 + .55 * m)


capas = {
    'liso': 1 + .10 * ruido([(4, .7), (16, .4), (64, .3)]),
    'cal': 1 + .20 * ruido([(3, .7), (9, .5), (40, .5), (128, .5)]),
    'ladrillo': bloques(8, 16, 2.6, .10, .72),
    'sillar': bloques(4, 8, 2.4, .05, .55, .05),
    'piedra': foto('assets/city/kits/surfaces/piedra_diff.jpg', .9),
    'teja': foto('assets/city/kits/surfaces/teja_diff.jpg', .95),
    'rayado': rayas(8, 3.5, .08, .28 * ruido([(4, .5), (10, .5), (24, .4)], 6, 1)),
    'adoquin': foto('assets/isla_brasa/superficies/adoquin_diff.jpg', .8),
    'hojas': 1 + .95 * ruido([(12, .5), (28, .8), (64, .7)]),
    'losa': foto('assets/city/coast/concrete_pavement_02_diff_4k.jpg', .9),
    'madera': 1 + .34 * ruido([(3, .5), (8, .6), (20, .5)], 8, 1),
    'lamina': rayas(4, 5., .035, .16 * ruido([(4, .8), (14, .5)], 1, 2)),
}
os.makedirs(SALE, exist_ok=True)
for n, a in capas.items():
    a = np.clip(a / a.mean() * 127, 0, 255).astype('u1')
    Image.fromarray(a).save(os.path.join(SALE, n + '.png'))
print('capas', len(capas))
