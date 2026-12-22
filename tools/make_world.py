"""Ritar snöns, sprutets och materialens texturer. Allt är sömlöst och räknas fram här. Kör: python tools/make_world.py"""
import os
import numpy as np
from PIL import Image
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'textures')
rng = np.random.default_rng(11)

def spectrum(n, lo, hi, slope=1.6, sx=1.0, sy=1.0):  # sömlöst brus: slumpfaser med valda våglängder (perioder per bild)
    fy, fx = np.meshgrid(np.fft.fftfreq(n) * n * sy, np.fft.fftfreq(n) * n * sx, indexing='ij'); r = np.hypot(fx, fy); r[0, 0] = 1
    a = r ** -slope * (1 - np.exp(-(r / lo) ** 4)) * np.exp(-(r / hi) ** 4); a[0, 0] = 0
    f = np.fft.ifft2(np.fft.fft2(rng.standard_normal((n, n))) * a).real; return f / f.std()
def blur(a, s):
    n = a.shape[0]; f = np.fft.fftfreq(n); g = np.exp(-2 * (np.pi * s) ** 2 * (f[:, None] ** 2 + f[None] ** 2)); return np.fft.ifft2(np.fft.fft2(a) * g).real
def cells(n, count):  # avstånd till närmaste och näst närmaste punkt, sömlöst
    p = rng.random((count, 2)) * n; g = int(max(1, np.sqrt(count / 2))); c = n / g; b = [[[] for _ in range(g)] for _ in range(g)]
    for i, (y, x) in enumerate(p): b[int(y / c) % g][int(x / c) % g].append(i)
    d1 = np.full((n, n), 1e9); d2 = d1.copy(); idx = np.zeros((n, n), int); e = np.linspace(0, n, g + 1).astype(int)
    for j in range(g):
        for i in range(g):
            yy, xx = np.mgrid[e[j]:e[j + 1], e[i]:e[i + 1]].astype(np.float32); s = np.s_[e[j]:e[j + 1], e[i]:e[i + 1]]
            for dj in (-1, 0, 1):
                for di in (-1, 0, 1):
                    for k in b[(j + dj) % g][(i + di) % g]:
                        py = p[k, 0] + n * ((j + dj) // g); px = p[k, 1] + n * ((i + di) // g); d = np.hypot(yy - py, xx - px)
                        near = d < d1[s]; d2[s] = np.where(near, d1[s], np.minimum(d2[s], d)); idx[s] = np.where(near, k, idx[s]); d1[s] = np.where(near, d, d1[s])
    return d1, d2, idx
def step(a, lo, hi): t = np.clip((a - lo) / (hi - lo), 0, 1); return t * t * (3 - 2 * t)
def slopes(h, k):  # höjd -> lutning i r och g, 0.5 = platt
    return .5 + (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * k, .5 + (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * k
def norm(a): return (a - a.min()) / (a.max() - a.min())
def out(name, *ch, size=None):
    im = Image.fromarray((np.stack(ch, -1).clip(0, 1) * 255 + .5).astype(np.uint8))
    if size: im = im.resize((size, size), Image.LANCZOS)
    im.save(os.path.join(OUT, name), optimize=True); print(name, im.size, im.mode)
def rgb(h): return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)]) / 255
def mix(a, b, t): return rgb(a) * (1 - t[..., None]) + rgb(b) * t[..., None]

N = 1024
# ---------------- snöyta på nära håll: korn, små gropar och lätt skare
d1, d2, idx = cells(N, 5200); r = N / np.sqrt(5200)
grain = np.sqrt(np.clip(1 - (d1 / (r * .85)) ** 2, 0, 1)) * (.4 + .6 * rng.random(5200)[idx])
lump = spectrum(N, 3, 40, 1.5); crust = np.abs(spectrum(N, 4, 60, 1.4))
h = .55 * grain + .9 * lump + .5 * np.minimum(crust, 1.0) + .16 * spectrum(N, 90, 300, .4)
sx, sy = slopes(blur(h, .8), .62); out('snow_fine.png', sx, sy, norm(blur(h, 1.0)))
# ---------------- vindpackad snö: långa drivor med skarp läsida
yy = np.arange(N)[:, None] / N; warp = spectrum(N, 1, 6, 1.8) * .055
ph = yy * 9 + warp * 9 + spectrum(N, 2, 10, 1.6, 2.2, .8) * .16; saw = ph % 1.0; drift = np.where(saw < .72, (saw / .72) ** 1.5, 1 - (np.clip(saw - .72, 0, 1) / .28) ** .8)
h = drift * step(spectrum(N, 1, 6, 1.6), -.9, .9) * 1.0 + spectrum(N, 1, 14, 1.9) * .55 + spectrum(N, 10, 70, 1.5) * .06
sx, sy = slopes(blur(h, 2.6), 5.0); out('snow_wind.png', sx, sy, norm(h))
# ---------------- uppriven snö i spår: klumpar i olika storlek
def chunks(count, k):
    a, b, i = cells(N, count); w = rng.random(count)[i]; r = N / np.sqrt(count); e = np.clip((b - a) / r * 1.6, 0, 1); return np.where(w > k, step(e, .06, .62) * (.35 + .65 * w), 0)
h = 1.0 * chunks(150, .52) + .7 * chunks(700, .40) + .4 * chunks(3200, .3) + .10 * spectrum(N, 40, 200, .8)
sx, sy = slopes(blur(h, 1.4), 1.5); out('snow_broken.png', sx, sy, norm(h))

# ---------------- sprut: fyra moln och fyra klumpar. rg = normal, b = täthet, a = alfa
def sheet(f, n=256):
    s = np.zeros((n * 2, n * 2, 4))
    for i in range(4): s[i // 2 * n:(i // 2 + 1) * n, i % 2 * n:(i % 2 + 1) * n] = f(n)
    return s
def cloud(n):
    y, x = np.mgrid[0:n, 0:n] / (n - 1) * 2 - 1; h = np.zeros((n, n))
    for _ in range(44):  # många små bollar bygger ett bulligt moln
        a = rng.random() * 6.283; q = rng.random() ** .6 * .55; rad = .13 + .24 * rng.random() * (1.15 - q); d = ((x - np.cos(a) * q) ** 2 + (y - np.sin(a) * q * .9) ** 2) / rad ** 2; h = np.maximum(h, np.sqrt(np.clip(1 - d, 0, 1)) * rad * 2.2 + (.5 - q) * .5 * (d < 1))
    h = blur(h, 4) + .035 * spectrum(n, 4, 40, 1.4) * (h > 0); r = np.hypot(x, y); al = step(blur(h, 5), .03, .75) * (1 - step(r, .62, .98))
    gx = np.gradient(blur(h, 3), axis=1) * n * .11; gy = np.gradient(blur(h, 3), axis=0) * n * .11; l = np.sqrt(gx ** 2 + gy ** 2 + 1); den = norm(spectrum(n, 2, 34, 1.3))
    return np.stack([.5 - gx / l * .5, .5 - gy / l * .5, den, al], -1)
def lump_(n):
    y, x = np.mgrid[0:n, 0:n] / (n - 1) * 2 - 1; a = np.arctan2(y, x); r = np.hypot(x, y); e = .62 + sum(rng.normal() * .055 / k ** .4 * np.cos(k * a + rng.random() * 6.3) for k in range(2, 6))
    q = np.clip(1 - (r / e) ** 2, 0, 1); h = np.sqrt(q) * .8 + .035 * spectrum(n, 2, 9, 1.6) * (q > 0); al = 1 - step(r / e, .86, 1.02)
    gx = np.gradient(blur(h, 2), axis=1) * n * .24; gy = np.gradient(blur(h, 2), axis=0) * n * .24; l = np.sqrt(gx ** 2 + gy ** 2 + 1)
    return np.stack([.5 - gx / l * .5, .5 - gy / l * .5, norm(h), al], -1)
for nm, f in (('spray_cloud.png', cloud), ('spray_lump.png', lump_)): s = sheet(f); out(nm, *[s[..., i] for i in range(4)])

# ---------------- material i dubbel upplösning, samma färger som förut
n1 = norm(spectrum(N, 2, 40, 1.7)); n2 = norm(spectrum(N, 20, 160, 1.2)); fine = norm(spectrum(N, 120, 400, .4)); y, x = np.mgrid[0:N, 0:N]
fib = norm(spectrum(N, 3, 260, .9, .06, 1.0)); fib2 = norm(spectrum(N, 3, 260, .9, 1.0, .06))  # fiber längs x, längs y
def m3(name, a): out(name, *[a[..., i] for i in range(3)])
ring = .5 + .5 * np.sin((y / N * 14 + spectrum(N, 1, 5, 2, .4, 1) * .55) * 6.283)
ply = mix('a57f4e', 'd6b382', .5 * fib + .28 * ring + .22 * n1); ed = np.minimum(y % 512, 512 - y % 512); ply *= (.55 + .45 * step(ed, 1, 5))[..., None]; ply *= np.where((x % N < 4), .5, 1)[..., None]
for sy_ in (0, 512):
    for sx_ in range(64, N, 128):
        for off in (22, 490): q = np.hypot(x - sx_, y - sy_ - off); ply *= (1 - .6 * (1 - step(q, 3, 5)))[..., None]
m3('plywood.png', ply * (.84 + .26 * n1 + .08 * fine)[..., None])
rust = mix('52271a', 'b9652c', step(n1 * .7 + n2 * .3, .22, .78)); fl = step(n2 * .6 + n1 * .5, .62, .72); rust = rust * (1 - .55 * fl[..., None]) + rgb('70737a') * .55 * fl[..., None]; m3('rust.png', rust * (.82 + .34 * fine)[..., None])
steel = mix('7c8188', 'babec3', .45 * n1 + .55 * fib); scr = step(norm(spectrum(N, 6, 400, .3, .02, 1.0)), .74, .84); m3('steel.png', steel * (.95 + .22 * scr)[..., None])
bark_h = np.abs(spectrum(N, 4, 40, 1.5, 1.0, .22)); bark = mix('231a14', '65503f', step(bark_h, .1, 1.5) * .75 + .25 * fine); m3('bark.png', bark)
drip = norm(spectrum(N, 8, 200, 1.0, 1.0, .10)); rs = step(n1 * .60 + n2 * .28 + drip * .22, .70, .77)[..., None]; con = mix('b6b6b6', 'e8e8e8', n1 * .7 + fine * .3); halo = step(rs[..., 0] + blur(rs[..., 0], 9), .05, .6)[..., None]
m3('paint.png', con * (1 - .22 * halo) * (1 - rs) + rust * rs)
a, b, i = cells(N, 70); ax, ay = rng.normal(size=(2, 70)); c = N / np.sqrt(70); fac = norm(blur((ax[i] * .5 + ay[i] * .5), 3)); rid = np.abs(spectrum(N, 3, 90, 1.3, .7, 1.2))  # brutna ytor med sprickor
m3('rock.png', mix('3f3f46', '918e95', .30 * fac + .40 * n1 + .30 * n2) * (.62 + .38 * step(rid, .02, .28))[..., None] * (.82 + .34 * fine)[..., None])
