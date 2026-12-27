"""Frottén i badrocken: python tools/make_terry.py -> assets/textures/rider/v_terry.png (r, g = lutning, b = höjd, som de andra v_-bilderna)."""
import os
import numpy as np
from PIL import Image
N = 512; R = np.random.default_rng(4); M = 46; H = np.zeros((N, N)); y, x = np.mgrid[0:N, 0:N].astype(float)
for i in range(M):  # små öglor i förskjutna rader, runt kanten så att bilden går att upprepa
    for j in range(M):
        s = N / M; cx = (j + .5 * (i % 2) + R.uniform(-.28, .28)) * s; cy = (i + R.uniform(-.28, .28)) * s; a = R.uniform(0, np.pi); r = s * R.uniform(.50, .72); h = R.uniform(.6, 1)
        X = np.arange(int(cx - 2 * s), int(cx + 2 * s)); Y = np.arange(int(cy - 2 * s), int(cy + 2 * s)); dx, dy = np.meshgrid(X - cx, Y - cy); u = dx * np.cos(a) + dy * np.sin(a); v = -dx * np.sin(a) + dy * np.cos(a); k = h * np.exp(-((u / r) ** 2 + (v / (r * .62)) ** 2) ** 1.4); ix = np.ix_(Y % N, X % N); H[ix] = np.maximum(H[ix], k)
gx = (np.roll(H, -1, 1) - np.roll(H, 1, 1)) * 2.2; gy = (np.roll(H, -1, 0) - np.roll(H, 1, 0)) * 2.2; l = np.sqrt(gx * gx + gy * gy + 1)
Image.fromarray(np.clip(np.stack([.5 - .5 * gx / l, .5 + .5 * gy / l, .25 + .62 * H], -1) * 255, 0, 255).astype(np.uint8)).save(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'textures', 'rider', 'v_terry.png'))
