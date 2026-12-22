"""Åkarens texturer: hudmasker, hår, tygstrukturer. python tools/rider_textures.py (efter build_rider huvud + masks.py)"""
import os, sys, types
import numpy as np
from PIL import Image
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'); O = os.path.join(R, 'assets', 'textures', 'rider'); os.makedirs(O, exist_ok=True)
sys.path.insert(0, os.path.join(R, 'tools', 'blender'))
rng = np.random.default_rng(4)


def save(n, a): Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)).save(os.path.join(O, n + '.png'))


def smoothn(n, f, seed):  # sömlöst brus
    r = np.random.default_rng(seed); F = np.fft.fft2(r.normal(size=(n, n))); k = np.hypot(*np.meshgrid(np.fft.fftfreq(n) * n, np.fft.fftfreq(n) * n)); a = np.fft.ifft2(F * np.exp(-(k / f) ** 2)).real; return a / a.std()


def pack(name, h, k):  # rg = lutning, b = höjd/ljus
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * k; dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * k; z = 1 / np.sqrt(1 + dx * dx + dy * dy); save(name, np.dstack([.5 - .5 * dx * z, .5 + .5 * dy * z, h]))


def weaves(n=512):
    y, x = np.mgrid[0:n, 0:n] / n; tau = 2 * np.pi; fz = lambda f, s, a: a * smoothn(n, f, s)
    c = 32; u = x * c; v = y * c; over = ((np.floor(u) + np.floor(v)) % 2); wu = np.abs(np.sin(np.pi * u)); wv = np.abs(np.sin(np.pi * v)); pack('v_canvas', np.clip(np.where(over > 0, wu * (.55 + .45 * wv), wv * (.55 + .45 * wu)) * .8 + .1 + fz(120, 1, .06) + fz(6, 2, .03), 0, 1), 1.4)
    w = 28; p = (x * w + y * w * 2) % 1; t = np.sin(np.pi * p) ** .7 * (.72 + .28 * np.abs(np.sin(np.pi * (y * w * 4 + np.floor(x * w + y * w * 2) * .5)))); pack('v_twill', np.clip(t * .8 + .1 + fz(140, 3, .07) + fz(5, 4, .04), 0, 1), 1.5)
    w = 26; k = x * w; j = y * w * 1.3; s = np.abs((k % 1) - .5) * 2; ch = np.abs(np.sin(np.pi * (j - s * .75))) ** .6 * np.sin(np.pi * np.clip(s, .02, .98)) ** .5; pack('v_knit', np.clip(ch * .75 + .12 + fz(110, 5, .06), 0, 1), 1.3)
    w = 14; k = x * w; s = np.abs((k % 1) - .5) * 2; j = np.round(w * 1.7) * y; rib = np.sin(np.pi * np.clip(k % 1, 0, 1)) ** .8; ch = np.abs(np.sin(np.pi * (j - s * .8))) ** .7; pack('v_rib', np.clip(rib * (.55 + .4 * ch) + .04 + fz(110, 6, .05), 0, 1), 2.2)
    a = smoothn(n, 34, 7); b = smoothn(n, 70, 8); pack('v_leather', np.clip(.62 - .22 * np.exp(-(a / .20) ** 2) - .12 * np.exp(-(b / .25) ** 2) + fz(140, 9, .03), 0, 1), 2.0)
    a = smoothn(n, 95, 10); b = smoothn(n, 48, 11); pack('v_pore', np.clip(.62 - .30 * np.clip(a - 1.0, 0, 1) - .10 * np.exp(-(b / .3) ** 2) + fz(8, 12, .02), 0, 1), 1.2)
    # slitage: fläckar, repor, smuts i stora mjuka sjok
    g = smoothn(n, 9, 13); h = smoothn(n, 60, 14); f = smoothn(n, 150, 15); save('wear', np.dstack([np.clip(.5 + .22 * g + .10 * h, 0, 1), np.clip(.5 + .30 * h + .15 * f, 0, 1), np.clip(.5 + .25 * smoothn(n, 4, 16), 0, 1)]))


if __name__ == '__main__':
    m = np.load(os.path.join(R, 'shots', 'blender', 'cloth', 'masker.npy')); [Image.fromarray(m[..., i:i + 3]).save(os.path.join(O, f'face_{n}.png')) for i, n in ((0, 'a'), (3, 'b'), (6, 'c'))]
    weaves()
    s = open(os.path.join(R, 'tools', 'blender', 'hair.py'), encoding='utf8').read(); i = s.index('def texture('); j = s.index('def rim('); k = s.index('def strands('); l = s.index('def scatter('); ns = dict(np=np); exec(s[i:j] + s[k:l], ns); ns['texture'](os.path.join(O, 'hair.png')); ns['strands'](os.path.join(O, 'strands.png'))
    print(sorted(os.listdir(O)))
