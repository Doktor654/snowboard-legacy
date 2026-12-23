"""python tools/make_menu.py   Ritar huvudmenyns färg, vägg och affischer till assets/textures/menu/.
Affischernas bilder tas ur spelet först: sh tools/shot.sh affisch:hill affisch:street affisch:berget"""
import os, sys, math, random
import numpy as np
from PIL import Image, ImageFilter, ImageEnhance
os.chdir(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))); sys.path.insert(0, 'tools')
from prints_lib import render
from prints_art import *
OUT = 'assets/textures/menu/'; os.makedirs(OUT, exist_ok=True)
HOT, CYAN, YEL, LIME, PAP = '#ff2f7d', '#28e0ff', '#ffc42e', '#9dff3c', '#f3ecd9'
rgb = lambda c: np.array([int(c[i:i + 2], 16) for i in (1, 3, 5)], float)
def noise(w, h, cell, seed, oct=3):
    R = np.random.default_rng(seed); o = np.zeros((h, w)); a = 1; s = 0
    for _ in range(oct):
        n = Image.fromarray(R.random((int(h / cell) + 3, int(w / cell) + 3)).astype('f4')).resize((w, h), Image.BICUBIC); o += np.asarray(n) * a; s += a; a *= .5; cell = max(2, cell / 2)
    return o / s
smin = lambda a, b, k: np.minimum(a, b) - np.maximum(k - np.abs(a - b), 0) ** 2 / (4 * k)

def splat_sdf(w, h, cx, cy, ax, ay, seed, spikes=15, reach=(1.2, 1.9), neck=.07, drops=16, k=None, reach2=2.1):
    """Avstånd till kanten av en färgfläck: en knölig kropp, strålar med droppe längst ut och lösa stänk. Under 0 = färg."""
    R = random.Random(seed); y, x = np.mgrid[0:h, 0:w].astype('f4'); m = min(ax, ay); k = k or m * .22
    d = np.full((h, w), 1e6, 'f4')
    for i in range(9):  # kroppen
        a = i / 9 * 6.283 + R.uniform(-.2, .2); q = R.uniform(.35, .58); r = m * R.uniform(.42, .62)
        d = smin(d, np.hypot(x - cx - math.cos(a) * ax * q, y - cy - math.sin(a) * ay * q) - r, k)
    d = smin(d, (np.hypot((x - cx) / ax, (y - cy) / ay) - .62) * m, k)
    for i in range(spikes):
        a = (i + R.uniform(-.35, .35)) / spikes * 6.283; q = R.uniform(*reach); bx, by = cx + math.cos(a) * ax * .5, cy + math.sin(a) * ay * .5
        tx, ty = cx + math.cos(a) * (ax + m * (q - 1)), cy + math.sin(a) * (ay * q); L2 = (tx - bx) ** 2 + (ty - by) ** 2
        t = np.clip(((x - bx) * (tx - bx) + (y - by) * (ty - by)) / L2, 0, 1); dist = np.hypot(x - bx - t * (tx - bx), y - by - t * (ty - by))
        d = smin(d, dist - (m * .20 * (1 - t) ** 2 + m * neck * R.uniform(.5, 1)), k * .5); d = smin(d, np.hypot(x - tx, y - ty) - m * R.uniform(.07, .16), k * .28)
    for _ in range(drops):
        a = R.uniform(0, 6.283); q = R.uniform(1.25, reach2); d = np.minimum(d, np.hypot(x - cx - math.cos(a) * (ax + m * (q - 1)), y - cy - math.sin(a) * ay * q) - m * R.choice([.02, .03, .045, .07, .10]))
    return d

def paint(d, c, scale=1.0, dark=.70, ink=0):
    """Platt serietidningsfärg: mörkare kant nere till höger, vit glans uppe till vänster."""
    gy, gx = np.gradient(d); n = np.hypot(gx, gy) + 1e-6; low = (gx * .55 + gy * .83) / n; a = np.clip(.5 - d, 0, 1); C = np.broadcast_to(rgb(c), d.shape + (3,)).copy(); s = scale
    sm = lambda v, lo, hi: np.clip((v - lo) / (hi - lo), 0, 1)
    e = sm(d, -11 * s, -9 * s) * sm(low, .15, .4); C = C * (1 - e[..., None]) + rgb(c) * dark * e[..., None]
    gl = sm(d, -19 * s, -18 * s) * sm(-d, 10 * s, 11 * s) * sm(-low, .80, .88); C = C * (1 - gl[..., None]) + 255 * gl[..., None]
    if ink: C = C * (1 - sm(d, -ink - .5, -ink + .5)[..., None]) + np.array([16, 12, 32.]) * sm(d, -ink - .5, -ink + .5)[..., None]
    return Image.fromarray(np.dstack([C, a * 255]).clip(0, 255).astype('uint8'), 'RGBA')

def save(im, n): im.save(OUT + n + '.png'); print(n, im.size)

# ---------------- fläckarna bakom den valda raden (vita glansdagrar, färgen är inbakad)
for i, (sd, c) in enumerate(((5, HOT), (12, HOT), (23, HOT))):
    save(paint(splat_sdf(900, 380, 420, 180, 330, 92, sd, 13, (1.05, 1.75), .06, 18), c), f'splat_{i}')

# ---------------- den stora fläcken bakom åkaren
W, H = 1500, 1400; base = Image.new('RGBA', (W, H))
pink = paint(splat_sdf(W, H, 750, 700, 440, 420, 8, 19, (1.12, 1.55), .05, 30, reach2=1.62), HOT, 1.8); yel = paint(splat_sdf(W, H, 800, 640, 270, 260, 31, 15, (1.15, 1.6), .06, 18), '#ffb52a', 1.6, .82)
base.alpha_composite(pink); y, x = np.mgrid[0:H, 0:W]; g_ = 26; u, v = (x + y) / 1.4142 / g_, (x - y) / 1.4142 / g_; r = np.hypot(u % 1 - .5, v % 1 - .5) * g_
t = np.clip((y - 520) / 620, 0, 1); dots = np.clip(r * -1 + 12.5 * t + .5, 0, 1) * (np.asarray(pink)[..., 3] / 255); base.alpha_composite(Image.fromarray(np.dstack([np.broadcast_to([190, 14, 96], (H, W, 3)), dots * 255]).astype('uint8'), 'RGBA'))
base.alpha_composite(yel); t = np.clip((760 - y) / 420, 0, 1); dots = np.clip(-r + 11 * t + .5, 0, 1) * (np.asarray(yel)[..., 3] / 255); base.alpha_composite(Image.fromarray(np.dstack([np.broadcast_to([255, 148, 26], (H, W, 3)), dots * 255]).astype('uint8'), 'RGBA'))
save(base, 'back')

# ---------------- penseldrag bakom valda rader i listorna (sträcks på mitten)
w, h = 420, 110; R = np.random.default_rng(4); y, x = np.mgrid[0:h, 0:w]
streak = np.asarray(Image.fromarray(R.random((h // 3 + 1, 1)).astype('f4')).resize((1, h), Image.BICUBIC))[:, 0]; body = np.clip(np.minimum(y - 10 - 5 * noise(w, h, 60, 7), h - 10 - 5 * noise(w, h, 50, 8) - y), 0, 1)
L = 8 + 34 * streak + 10 * noise(w, h, 7, 2, 1)[:, 0]; Rr = w - 10 - 70 * streak[::-1] ** 1.5 - 12 * noise(w, h, 7, 3, 1)[:, 0]
a = body * np.clip(x - L[:, None], 0, 1) * np.clip(Rr[:, None] - x, 0, 1); shade = np.where((streak[:, None] > .72), .86, 1.0) * np.where(y > h - 26, .82, 1.0)
save(Image.fromarray(np.dstack([np.broadcast_to(rgb(HOT), (h, w, 3)) * shade[..., None], a * 255]).clip(0, 255).astype('uint8'), 'RGBA'), 'brush')

# ---------------- sprejramen runt vald affisch: 940 x 970, affischen är 660 x 690 i mitten
w, h = 940, 970; y, x = np.mgrid[0:h, 0:w].astype('f4'); qx, qy = np.abs(x - w / 2) - 345, np.abs(y - h / 2) - 360
d = np.hypot(np.maximum(qx, 0), np.maximum(qy, 0)) + np.minimum(np.maximum(qx, qy), 0) - 26 + (noise(w, h, 150, 3) - .5) * 34; R = np.random.default_rng(9)
solid = np.clip(3 - d / 5, 0, 1); dust = np.exp(-np.maximum(d, 0) / 26) * .85; grain = Image.fromarray((R.random((h, w)) * 255).astype('uint8')).filter(ImageFilter.GaussianBlur(.8)); gr = np.asarray(grain).astype(float) / 255
a = np.maximum(solid, np.clip((dust - (gr - .25) * 1.7) * 3, 0, 1) * (d < 95)); inner = np.clip((-d - 22) / 24, 0, 1)
save(Image.fromarray(np.dstack([rgb(HOT) * (1 - .14 * inner[..., None]) + 18 * (gr[..., None] - .5), a * 255]).clip(0, 255).astype('uint8'), 'RGBA'), 'spray')

# ---------------- tejp, stjärna, råtta
def soft_shadow(im):  # hård slagskugga som på klistermärken
    o = Image.new('RGBA', im.size); s = Image.new('RGBA', im.size, (12, 10, 28, 150)); s.putalpha(im.getchannel('A').point(lambda v: v * 150 // 255)); o.paste(s, (6, 8)); o.alpha_composite(im); return o
INKS = f'stroke="{INK}" stroke-width="9" stroke-linejoin="round"'
render([(OUT + 'tape_0.png', tape(100, 40, 170, 52, 0, '#d9c98a', 2), 200, 80, 400, 160, soft_shadow), (OUT + 'tape_1.png', tape(100, 40, 160, 52, 0, '#28c8e6', 6), 200, 80, 400, 160, soft_shadow),
        (OUT + 'star.png', star(100, 104, 84, YEL, .45, ex=INKS) + path('M78,62L88,88L64,92', 'none', '#fff6cf', 7), 200, 200, 200, 200, soft_shadow), (OUT + 'rat.png', g(rat(), 118, 118, 0, 1), 270, 240, 540, 480, None)], 3)

# ---------------- väggen i banväljaren
W, H = 2240, 1260; R = random.Random(3); lum = np.zeros((H, W, 3)) + rgb('#21153f'); bh, bw = 52, 134; N = noise(W, H, 9, 11, 3); big = noise(W, H, 420, 5, 2)
for j in range(H // bh + 1):
    for i in range(-1, W // bw + 2):
        x0 = int(i * bw + (bw / 2 if j % 2 else 0) + R.uniform(-2, 2)); y0 = j * bh; c = rgb(R.choice(['#46337c', '#3f2d72', '#4c3888', '#3a2968', '#503a8c', '#432f78'])) * R.uniform(.92, 1.06)
        X0, X1, Y0, Y1 = max(x0 + 4, 0), min(x0 + bw - 3, W), y0 + 4, min(y0 + bh - 3, H)
        if X1 <= X0 or Y1 <= Y0: continue
        lum[Y0:Y1, X0:X1] = c; lum[Y0:min(Y0 + 4, Y1), X0:X1] = c * 1.22; lum[max(Y1 - 6, Y0):Y1, X0:X1] = c * .74; lum[Y0:Y1, max(X1 - 5, X0):X1] = c * .80
        for (px, py) in ((X0, Y0), (X1 - 3, Y0), (X0, Y1 - 3), (X1 - 3, Y1 - 3)): lum[py:py + 3, px:px + 3] = rgb('#21153f')
lum *= (.90 + .20 * N + .25 * (big - .5))[..., None]; y, x = np.mgrid[0:H, 0:W]; g_ = 13; u, v = (x + y) / 1.4142 / g_, (x - y) / 1.4142 / g_; r = np.hypot(u % 1 - .5, v % 1 - .5) * g_
edge = np.clip(np.hypot((x - W / 2) / (W * .56), (y - H * .46) / (H * .62)) - .55, 0, 1); lum *= (1.18 - .75 * edge)[..., None]; dots = np.clip(6.4 * np.clip(edge * 1.5, 0, 1) - r + .5, 0, 1); lum = lum * (1 - .55 * dots[..., None]) + rgb('#140c2c') * .55 * dots[..., None]
def tagg(s, x, y, size, c, w): return fat(s, x + 9, y + 11, size, INK, w, INK, size * .22, an='start') + fat(s, x, y, size, PAP, w, PAP, size * .17, an='start') + fat(s, x, y, size, INK, w, INK, size * .085, an='start') + fat(s, x, y, size, c, w, an='start')
render([(OUT + 'gnag.png', g(tagg('GNAG', 0, 0, 150, LIME, 350) + drips(20, 330, 0, LIME, 8, 30, 110, 7, 3), 34, 180, 7, 1, f='rough'), 440, 350, 880, 700, None)], 1)
ov = g(tag('SLASK', 0, 0, 74, CYAN, 9, 5, slant=.2), 250, 1130, -6, 1, op=.55) + g(tag('RÅTTA 03', 0, 0, 44, HOT, 6, 7, slant=.1), 1180, 72, 3, 1, op=.55) + g(tag('FOLKÖL', 0, 0, 52, YEL, 7, 9, slant=.15), 1960, 640, 8, 1, op=.45)
ov += g(path('M-60,30L-66,-34L-30,-4L0,-48L30,-4L66,-34L60,30Z', 'none', YEL, 9), 1690, 90, -14, .6, op=.8) + g(path('M-90,0L70,0M30,-34L74,0L30,34', 'none', PAP, 9), 120, 680, -78, .7, op=.35) + g(flake(0, 0, 70, CYAN, 8), 1140, 1130, 12, 1, op=.4)
ov += splat(1700, 1180, 60, HOT, 5, 30).replace('/>', ' opacity=".55"/>') + splat(90, 330, 50, CYAN, 8, 26).replace('/>', ' opacity=".45"/>')
os.makedirs('shots/menu', exist_ok=True); render([('shots/menu/klotter.png', g(ov, f='rough'), W, H, W, H, None)], 1)
wall = Image.fromarray(lum.clip(0, 255).astype('uint8')).convert('RGBA'); k = np.asarray(Image.open('shots/menu/klotter.png')).astype(float); k[..., 3] *= np.clip(.62 + .9 * (N - .28), 0, 1) * (1 - .25 * (np.asarray(wall).astype(float)[..., :3].sum(2) < 110))
wall.alpha_composite(Image.fromarray(k.clip(0, 255).astype('uint8'), 'RGBA')); save(wall.convert('RGB'), 'wall')

# ---------------- bilderna på affischerna
for n in ('hill', 'street', 'berget'):
    f = f'shots/affisch_{n}.png'
    if os.path.exists(f):
        im = Image.open(f).convert('RGB'); hh = im.height; ww = int(hh * 620 / 440); cx = {'hill': .50, 'street': .46, 'berget': .50}[n]; x0 = int((im.width - ww) * cx); save(ImageEnhance.Color(im.crop((x0, 0, x0 + ww, hh)).resize((1240, 880), Image.LANCZOS)).enhance(1.05), 'post_' + n)
    else: print('saknar', f)
