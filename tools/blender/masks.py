"""Hudens masker ur huvudpunkter.npy (skrivs av build_rider.py -- huvud). blender -b -P tools/blender/masks.py
Tre RGB-bilder: a = rodnad, skugga, läpp. b = skäggstubb, hårbotten, bryn. c = mörka linjer, fräknar, ljus."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from concurrent.futures import ThreadPoolExecutor
from face import mm, smooth, lips, UPPER, LOWER, BROW, hairline, beard_mask, value_noise, fbm
D = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'shots', 'blender', 'cloth')
X = np.load(os.path.join(D, 'huvudpunkter.npy')); H, W, _ = X.shape


def row(p):
    x, z = p[:, 0], p[:, 2]; y = np.abs(p[:, 1]); s3 = np.stack([x, y, z], 1); g = lambda c, r: np.exp(-(((s3 - mm(*c)) / mm(*r)) ** 2).sum(1))
    blush = .62 * g((78, 42, 72), (26, 20, 16)) + .60 * g((112, 0, 71), (12, 16, 10)) + .25 * g((92, 0, 8), (18, 18, 12))
    deep = .34 * g((84, 17, 110), (16, 9, 9)) + .30 * g((84, 32, 112), (16, 16, 5)) + .24 * g((80, 29, 96), (16, 14, 4)) + .16 * g((60, 56, 56), (24, 14, 16)) + .22 * g((95, 0, 28), (12, 16, 4)) + .30 * smooth(.004, -.02, z) * smooth(-.02, .03, x) + .9 * g((98, 8.5, 67), (10, 4.0, 2.6))
    m, up, lo = lips(y); lip = smooth(-.0002, .0012, up - z) * smooth(-.0002, .0016, z - lo) * smooth(.0232, .0210, y) * (x > .07)
    b, _ = beard_mask(p, 'stub'); stub = b * np.clip(value_noise(p, 900, 21) * .8 + .6, 0, 1); scalp = smooth(-.003, .004, hairline(p) + .0022 * value_noise(p, 240, 31)) * (x < .095)
    bz = np.interp(y, *BROW); brow = smooth(.0040, .0008, np.abs(z - bz + .0004)) * smooth(.0085, .0125, y) * smooth(.050, .044, y) * (x > .04)
    lid = np.interp(y, *UPPER); line = np.maximum(np.exp(-((z - m) / .0008) ** 2) * smooth(.0235, .0215, y) * (x > .07) * .85, smooth(.0012, .0002, np.abs(z - np.interp(y, *LOWER))) * smooth(.018, .024, y) * smooth(.0410, .038, y) * (x > .06) * .45); lash = smooth(.0017, .0002, np.abs(z - lid - .0004)) * smooth(.0165, .020, y) * smooth(.0410, .0395, y) * (x > .06) * .16; line = np.maximum(line, lash)
    fr = smooth(.40, .70, value_noise(p, 620, 77)) * np.clip(1.3 * g((88, 24, 82), (28, 30, 13)), 0, 1)
    tone = .5 + .5 * (.12 * g((112, 0, 90), (16, 4, 16)) + .10 * g((80, 38, 88), (18, 14, 6)) + .08 * g((90, 0, 145), (20, 30, 16)) + .05 * fbm(p, 60, 3, 3) + .035 * fbm(p, 420, 2, 9)) / .25
    return np.stack([blush, deep, lip, stub, scalp, brow, line, fr, tone], 1).astype(np.float32)


with ThreadPoolExecutor(6) as ex: R = list(ex.map(row, X.reshape(H * W, 3).astype(float).reshape(24, -1, 3)))
np.save(os.path.join(D, 'masker.npy'), (np.clip(np.concatenate(R).reshape(H, W, 9), 0, 1) * 255).astype(np.uint8)[::-1]); print('masker klara')
