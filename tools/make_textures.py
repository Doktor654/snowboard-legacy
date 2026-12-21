"""Ritar alla texturer: kläder, brädor, graffiti, skyltar, material. Kör: python tools/make_textures.py"""
import os, math, random
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageChops
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'textures'); os.makedirs(OUT, exist_ok=True)
F = 'C:/Windows/Fonts/'
def font(n, s):
    for c in ({'fat': ['impact.ttf'], 'pen': ['segoescb.ttf', 'comicbd.ttf'], 'type': ['courbd.ttf'], 'sans': ['ariblk.ttf', 'arialbd.ttf']}[n]):
        if os.path.exists(F + c): return ImageFont.truetype(F + c, s)
    return ImageFont.load_default(s)
rnd = random.Random(4); rng = np.random.default_rng(4)

def noise(w, h, cell, oct=4):
    a = np.zeros((h, w), np.float32); amp = 1; tot = 0
    for o in range(oct):
        c = max(1, cell >> o); g = rng.random((h // c + 2, w // c + 2)).astype(np.float32)
        im = Image.fromarray((g * 255).astype(np.uint8)).resize(((w // c + 2) * c, (h // c + 2) * c), Image.BICUBIC).crop((0, 0, w, h))
        a += np.asarray(im, np.float32) / 255 * amp; tot += amp; amp *= .55
    return a / tot
def tile(a, m=64):  # gör kanterna sömlösa
    h, w = a.shape[:2]; t = np.linspace(0, 1, m)
    for ax in (0, 1):
        a = np.swapaxes(a, 0, ax); tt = t.reshape(-1, *([1] * (a.ndim - 1)))
        a = a.copy(); a[-m:] = a[-m:] * (1 - tt) + a[:m][::1] * tt * 1.0; a = np.swapaxes(a, 0, ax)
    return a
def rgb(h): return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))
def save(im, n): im.save(os.path.join(OUT, n), optimize=True)
def text(s, f, fill, stroke=0, sf=(0, 0, 0, 255)):
    b = f.getbbox(s, stroke_width=stroke); im = Image.new('RGBA', (b[2] - b[0] + 8, b[3] - b[1] + 8)); ImageDraw.Draw(im).text((4 - b[0], 4 - b[1]), s, font=f, fill=fill, stroke_width=stroke, stroke_fill=sf); return im
def paste(im, t, c, rot=0, w=None, sx=1.0):
    if w: t = t.resize((int(w), max(1, int(t.height * w / t.width))), Image.LANCZOS)
    t = t.rotate(rot, expand=True, resample=Image.BICUBIC)
    if sx != 1: t = t.resize((max(1, int(t.width * sx)), t.height), Image.LANCZOS)
    im.alpha_composite(t, (max(0, int(c[0] - t.width / 2)), max(0, int(c[1] - t.height / 2))))
def wear(im, amt, cell=24):  # slitage i alfan
    a = np.asarray(im).copy(); n = noise(im.width, im.height, cell); a[..., 3] = (a[..., 3] * (n > amt)).astype(np.uint8); return Image.fromarray(a)
def skull(s, col, eye):  # råttskalle, eget märke
    im = Image.new('RGBA', (s, s)); d = ImageDraw.Draw(im); u = s / 100
    for sg in (-1, 1): d.ellipse([(50 + sg * 30 - 15) * u, 6 * u, (50 + sg * 30 + 15) * u, 36 * u], fill=col); d.ellipse([(50 + sg * 30 - 7) * u, 14 * u, (50 + sg * 30 + 7) * u, 28 * u], fill=eye)
    d.polygon([(18 * u, 38 * u), (30 * u, 20 * u), (70 * u, 20 * u), (82 * u, 38 * u), (62 * u, 82 * u), (38 * u, 82 * u)], fill=col); d.ellipse([18 * u, 18 * u, 82 * u, 62 * u], fill=col)
    for sg in (-1, 1): d.polygon([((50 + sg * 8) * u, 48 * u), ((50 + sg * 26) * u, 36 * u), ((50 + sg * 24) * u, 54 * u)], fill=eye)
    d.polygon([(45 * u, 66 * u), (55 * u, 66 * u), (50 * u, 73 * u)], fill=eye); d.rectangle([42 * u, 80 * u, 49 * u, 96 * u], fill=col); d.rectangle([51 * u, 80 * u, 58 * u, 96 * u], fill=col); return im
def spray(pts, w, col, size, drip=True):
    im = Image.new('RGBA', size); d = ImageDraw.Draw(im); d.line(pts, fill=col, width=w, joint='curve')
    for p in (pts[0], pts[-1]): d.ellipse([p[0] - w / 2, p[1] - w / 2, p[0] + w / 2, p[1] + w / 2], fill=col)
    if drip:
        for p in rnd.sample(pts, min(3, len(pts))): d.line([p, (p[0], p[1] + rnd.randint(20, 90))], fill=col, width=max(2, w // 6))
    a = np.asarray(im.filter(ImageFilter.GaussianBlur(w * .08))).copy(); return Image.fromarray(a)

def mask(im):  # alfa 128 = färgas av spelaren, 255 = tryck
    a = np.asarray(im).copy(); a[..., 3] = 128 + a[..., 3] // 2; return Image.fromarray(a)
# ---------------- kläder. u: vänster halva fram, höger bak. 1 halva = 1.6 m, höjd = 1.8 m
S = 2048
def cl(y, z, back=False): u = (y + .8) / 1.6; return ((.5 + (1 - u) * .5 if back else u * .5) * S, (1 - z / 1.8) * S)
AX = .5625
def cloth(seed_amt=.22):
    n = noise(S, S, 128, 5); g = 200 + (n - .5) * 255 * seed_amt; im = np.stack([g, g, g * .985, np.zeros_like(g)], -1); return Image.fromarray(im.clip(0, 255).astype(np.uint8))
def seam(d, pts, back=False, w=3, c=(96, 96, 98, 0)):
    q = [cl(*p, back) for p in pts]; d.line(q, fill=c, width=w); d.line([(x + 5, y + 5) for x, y in q], fill=(228, 228, 226, 0), width=1)
jk = cloth(); d = ImageDraw.Draw(jk)
for bk in (0, 1):
    for y in (-.2, .2): seam(d, [(y, .74), (y * .98, 1.1), (y * .9, 1.42)], bk)
    seam(d, [(-.24, 1.33), (0, 1.31), (.24, 1.33)], bk); seam(d, [(-.24, .775), (.24, .775)], bk, 4)
    for s in (-1, 1):  # muddar
        a, b = cl(s * .53, 1.07, bk), cl(s * .60, 1.0, bk); d.line([a, b], fill=(150, 150, 150, 0), width=8)
d.line([cl(.012, .74), cl(.012, 1.5)], fill=(70, 70, 72, 0), width=9); d.line([cl(.012, .74), cl(.012, 1.5)], fill=(205, 205, 205, 0), width=2)
for s in (-1, 1):
    a, b = cl(s * .125 - .058, .95), cl(s * .125 + .058, .83); d.rounded_rectangle([a[0], a[1], b[0], b[1]], 10, outline=(92, 92, 94, 0), width=4)
    b2 = cl(s * .125 + .058, .915); d.rounded_rectangle([a[0], a[1], b2[0], b2[1]], 8, fill=(182, 182, 182, 0), outline=(86, 86, 88, 0), width=4)
a, b = cl(-.15, 1.29), cl(-.06, 1.245); d.rectangle([a[0], a[1], b[0], b[1]], fill=(170, 170, 170, 0), outline=(90, 90, 90, 0), width=3)
bone = (232, 224, 204, 255)
paste(jk, wear(text('SLASK', font('fat', 90), bone), .2), cl(.115, 1.255), -3, 120, AX)
paste(jk, wear(skull(520, bone, (30, 28, 26, 255)), .27), cl(0, 1.17, True), 0, 260, AX)
paste(jk, wear(text('SLASK', font('fat', 200), bone), .27), cl(0, 1.0, True), 0, 380, AX)
paste(jk, wear(text('SNOW CREW 03', font('type', 70), bone), .2), cl(0, .925, True), 0, 380, AX)
paste(jk, text('RÅTTA', font('fat', 60), (240, 236, 220, 255), 6, (170, 60, 34, 255)), cl(.40, 1.20), 44, 105, AX)
save(mask(jk), 'jacket.png')
pn = cloth(.3); d = ImageDraw.Draw(pn)
for bk in (0, 1):
    for s in (-1, 1):
        seam(d, [(s * .05, .84), (s * .16, .5), (s * .27, .16)], bk); seam(d, [(s * .20, .92), (s * .28, .6), (s * .36, .2)], bk)
        a, b = cl(s * .235 - .05, .70, bk), cl(s * .235 + .05, .55, bk); d.rounded_rectangle([min(a[0], b[0]), a[1], max(a[0], b[0]), b[1]], 8, outline=(100, 100, 100, 0), width=4)
        d.line([(min(a[0], b[0]), a[1] + 38), (max(a[0], b[0]), a[1] + 38)], fill=(105, 105, 105, 0), width=4)
A = np.asarray(pn).astype(np.float32).copy(); z = (1 - np.arange(S) / S) * 1.8; wet = np.clip((.36 - z) / .26, 0, 1)[:, None] * (.5 + .7 * noise(S, S, 60)); A[..., :3] = A[..., :3] * (1 - .35 * wet[..., None]) + 235 * .35 * wet[..., None] * (noise(S, S, 14)[..., None] > .55); pn = Image.fromarray(A.clip(0, 255).astype(np.uint8))
paste(pn, wear(text('HAGEL', font('fat', 120), bone), .2), cl(.20, .42), 72, 150, AX); save(mask(pn), 'pants.png')

# ---------------- brädor 512x2048
BW, BH = 512, 2048
def board(bg, f, i, side):
    im = Image.new('RGBA', (BW, BH), (*rgb(bg), 255)); f(im, ImageDraw.Draw(im)); n = noise(BW, BH, 40)[..., None]; A = np.asarray(im).astype(np.float32).copy(); A[..., :3] *= .9 + .18 * n
    im = Image.fromarray(A.clip(0, 255).astype(np.uint8)); d = ImageDraw.Draw(im)
    for _ in range(70 if side == 'base' else 26): x = rnd.randint(0, BW); y = rnd.randint(0, BH); d.line([(x, y), (x + rnd.randint(-14, 14), y + rnd.randint(30, 260))], fill=(240, 240, 238, 255) if rnd.random() < .5 else (40, 40, 40, 255), width=1)
    if side == 'base': im = im.transpose(Image.FLIP_LEFT_RIGHT)
    A = np.asarray(im).copy(); A[..., 3] = 255; save(Image.fromarray(A), f'board_{i}_{side}.png')
def vt(im, s, c, y, w, fn='fat', rot=90, x=BW / 2, st=0, sf=(0, 0, 0, 255)): paste(im, text(s, font(fn, 300), c, st * 3, sf), (x, y), rot, w)
def b0t(im, d): paste(im, skull(420, (232, 224, 204, 255), (24, 22, 22, 255)), (256, 1024), 0); vt(im, 'RAT BONES', (200, 72, 40, 255), 420, 560); vt(im, 'SLASK', (232, 224, 204, 255), 1640, 480)
def b0b(im, d): vt(im, 'SLASK', (24, 22, 22, 255), 1024, 1700)
def chk(c1, n=8):
    def f(im, d):
        s = BW // n
        for y in range(BH // s + 1):
            for x in range(n):
                if (x + y) % 2: d.rectangle([x * s, y * s, x * s + s, y * s + s], fill=(*rgb(c1), 255))
    return f
def b1t(im, d): chk('e8e0cc')(im, d); d.rectangle([0, 760, BW, 1290], fill=(168, 50, 38, 255)); vt(im, 'HAGEL', (240, 234, 216, 255), 1024, 470)
def b1b(im, d): chk('1b1b1d', 4)(im, d); vt(im, 'HAGEL', (240, 234, 216, 255), 1024, 1500, st=5)
def b2t(im, d):
    for i in range(14): y = i * 150; d.line([(x, y + 60 * math.sin(x / 70 + i)) for x in range(0, BW + 1, 8)], fill=(*rgb(['e9d9a8', 'd98a1f', '2f6f73'][i % 3]), 255), width=34)
    vt(im, 'FIRST', (24, 30, 34, 255), 620, 460, st=5, sf=(240, 234, 216, 255)); vt(im, 'TRACKS', (24, 30, 34, 255), 1440, 540, st=5, sf=(240, 234, 216, 255))
def b2b(im, d):
    for r in range(900, 60, -110): d.ellipse([256 - r, 1024 - r, 256 + r, 1024 + r], fill=(*rgb('d98a1f' if (r // 110) % 2 else 'e9d9a8'), 255))
    vt(im, 'KNUCKLE', (24, 30, 34, 255), 1024, 1500)
def b3t(im, d):
    n = noise(BW, BH, 90); A = np.zeros((BH, BW, 4), np.uint8); c = np.array(rgb('7a3a1e')) * (1 - n[..., None]) + np.array(rgb('d07a3a')) * n[..., None]; A[..., :3] = c; A[..., 3] = 255; im.paste(Image.fromarray(A))
    vt(im, 'RUST', (30, 22, 18, 255), 640, 560); vt(im, 'NEVER SLEEPS', (235, 225, 205, 255), 1450, 760, 'pen')
def b3b(im, d): vt(im, 'RUST', (208, 110, 52, 255), 1024, 1500)
def b4t(im, d): vt(im, 'SEND', (232, 70, 110, 255), 560, 700); vt(im, 'HELP', (240, 234, 216, 255), 1480, 700); paste(im, skull(260, (232, 70, 110, 255), (20, 20, 24, 255)), (256, 1024), 90)
def b4b(im, d):
    for i in range(-4, 24): d.polygon([(0, i * 130), (BW, i * 130 - 300), (BW, i * 130 - 235), (0, i * 130 + 65)], fill=(20, 20, 24, 255))
    vt(im, 'SEND HELP', (240, 234, 216, 255), 1024, 1700, st=6)
def b5t(im, d): d.rectangle([0, 1024, BW, BH], fill=(*rgb('d3a22c'), 255)); vt(im, 'BACKWARDS', (*rgb('d3a22c'), 255), 510, 860); vt(im, 'SDRAWKCAB', (*rgb('2b2350'), 255), 1540, 860, rot=270)
def b5b(im, d): d.rectangle([0, 1024, BW, BH], fill=(*rgb('2b2350'), 255)); vt(im, 'RÅTTA', (*rgb('2b2350'), 255), 520, 860); vt(im, 'RÅTTA', (*rgb('d3a22c'), 255), 1530, 860, rot=270)
for i, (a, fa, b, fb) in enumerate([('26262a', b0t, 'c4482a', b0b), ('1b1b1d', b1t, 'e8e0cc', b1b), ('e7e0cf', b2t, '2f6f73', b2b), ('7a3a1e', b3t, '221a16', b3b), ('18181c', b4t, 'e8466e', b4b), ('2b2350', b5t, 'd3a22c', b5b)]):
    board(a, fa, i, 'top'); board(b, fb, i, 'base')

# ---------------- material 512, kaklade
def m3(a, n): save(Image.fromarray(tile(a).clip(0, 255).astype(np.uint8)), n)
W = 512; n1 = noise(W, W, 90); n2 = noise(W, W, 14); x = np.arange(W)[None].repeat(W, 0); y = x.T
def mix(c1, c2, t): return np.array(rgb(c1)) * (1 - t[..., None]) + np.array(rgb(c2)) * t[..., None]
grain = np.asarray(Image.fromarray((rng.random((W, 24)) * 255).astype(np.uint8)).resize((W, W), Image.BICUBIC), np.float32) / 255
ply = mix('b08a58', 'd2ae78', .55 * grain + .45 * n1); ply[(y % 256) < 3] *= .45; ply[(x % 512) < 3] *= .45; ply *= (.82 + .3 * n1)[..., None]; m3(ply, 'plywood.png')
rust = mix('5b2c18', 'b4622c', np.clip(n1 * 1.5 - .25, 0, 1)); st = np.clip((n2 - .55) * 5, 0, 1); rust = rust * (1 - st[..., None] * .5) + np.array(rgb('6d6f74')) * st[..., None] * .5; m3(rust, 'rust.png')
steel = mix('7c8188', 'b4b8bd', .5 * n1 + .5 * np.roll(grain.T, 9)); m3(steel, 'steel.png')
bark = mix('2e241d', '5a4636', .6 * grain + .4 * n2); m3(bark, 'bark.png')
con = mix('bdbdbd', 'e6e6e6', n1); rs = np.clip((n1 * .6 + n2 * .5 + np.clip((y / W - .75) * 1.2, 0, .4) - .66) * 7, 0, 1)[..., None]; con = con * (1 - rs) + rust * rs; m3(con, 'paint.png')
rock = mix('4a4a50', '85828a', .5 * n1 + .5 * n2); m3(rock, 'rock.png')

# ---------------- graffiti och klistermärken
def tag(s, cols, n, fn='fat', w=1024, h=512, rot=4):
    im = Image.new('RGBA', (w, h)); f = font(fn, 300)
    for off, c, st in ((14, (20, 20, 22, 255), 34), (0, (*rgb(cols[1]), 255), 22), (0, (*rgb(cols[0]), 255), 0)):
        t = text(s, f, c, st, c); k = min(w * .86 / t.width, h * .72 / t.height); t = t.resize((int(t.width * k), int(t.height * k)), Image.LANCZOS).rotate(rot, expand=True, resample=Image.BICUBIC); im.alpha_composite(t, (max(0, (w - t.width) // 2 + off), max(0, (h - t.height) // 2 + off)))
    d = ImageDraw.Draw(im)
    for _ in range(9): px = rnd.randint(150, w - 150); py = rnd.randint(h // 2, int(h * .72)); d.line([(px, py), (px, py + rnd.randint(30, 130))], fill=(*rgb(cols[1]), 230), width=rnd.randint(4, 9))
    save(wear(im, .16, 30), n)
for i, (s, c, fn, r) in enumerate([('SLASK', ('e8466e', '2b2350'), 'fat', 5), ('RÅTTA', ('d3a22c', '1b1b1d'), 'fat', -4), ('no lift', ('efe7d2', 'a5442a'), 'pen', 6), ('SEND IT', ('2fa39a', 'efe7d2'), 'fat', 2), ('hagel 4 ever', ('ef8420', '1b1b1d'), 'pen', 3), ('GNAG', ('8fc14a', '2f3f2a'), 'fat', -6)]): tag(s, c, f'graf_{i}.png', fn, rot=r)
im = Image.new('RGBA', (512, 512)); paste(im, skull(440, (30, 28, 28, 255), (0, 0, 0, 0)), (256, 256)); save(wear(im, .2), 'graf_6.png')
def stick(s, bg, fg, shape, n, sub=''):
    im = Image.new('RGBA', (512, 256)); d = ImageDraw.Draw(im)
    f = (lambda b, c: d.rounded_rectangle(b, 46, fill=c)) if shape == 'r' else (lambda b, c: d.ellipse(b, fill=c)); f([8, 8, 504, 248], (246, 242, 230, 255)); f([22, 22, 490, 234], (*rgb(bg), 255))
    t = text(s, font('fat', 200), (*rgb(fg), 255)); k = min(380 / t.width, (110 if sub else 140) / t.height); paste(im, t, (256, 112 if sub else 128), 0, t.width * k)
    if sub: paste(im, text(sub, font('type', 60), (*rgb(fg), 255)), (256, 196), 0, 260)
    save(wear(im, .1, 40), n)
for i, a in enumerate([('SLASK', 'c4482a', 'f3ecd9', 'r'), ('HAGEL', '1b1b1d', 'd3a22c', 'e'), ('RÅTTA', 'd3a22c', '1b1b1d', 'r'), ('KNUCKLE', '2fa39a', 'f3ecd9', 'e'), ('GNAG', '5d4585', 'f3ecd9', 'r'), ('NO LIFT', 'f3ecd9', 'a83226', 'r')]): stick(*a, f'sticker_{i}.png', 'since never' if i in (0, 3) else '')

# ---------------- skyltar
def plank(w, h):
    p = Image.open(os.path.join(OUT, 'plywood.png')).convert('RGBA'); im = Image.new('RGBA', (w, h))
    for yy in range(0, h, 512):
        for xx in range(0, w, 512): im.paste(p, (xx, yy))
    return im
def wrap(s, f, w):
    L = ['']
    for k in s.split():
        t = (L[-1] + ' ' + k).strip()
        if f.getlength(t) <= w: L[-1] = t
        else: L.append(k)
    return L
CH = [('tracks', 'First Tracks', 'Top to bottom. No bails.'), ('warm', 'Warmed Up', 'Clean 360 off the small jump'), ('rusty', 'Rusty', '50-50 the whole first rail'), ('sideways', 'Sideways', 'Boardslide a box, land clean'),
      ('send', 'Send It', '720 + grab off the big jump'), ('method', 'Method Acting', 'Tweak a method for 1 second'), ('backwards', 'Backwards Day', 'Land switch, chain another'), ('longway', 'The Long Way', 'One combo: big jump to long rail')]
cols = ['c4482a', '2f6f73', 'a5442a', '5d4585', 'e8466e', 'd98a1f', '2b2350', '3f7d3a']
for (i, (k, t, s)) in enumerate(CH):
    im = plank(768, 512); d = ImageDraw.Draw(im); tt = text(t, font('fat', 200), (*rgb(cols[i]), 255), 10, (243, 236, 217, 255)); paste(im, tt, (384, 150), rnd.uniform(-4, 4), min(660, tt.width * .75))
    f = font('pen', 56); L = wrap(s, f, 660)
    for j, l in enumerate(L): d.text((384 - f.getlength(l) / 2, 285 + j * 76), l, font=f, fill=(28, 24, 22, 255))
    d.line([(90, 262), (680, 250)], fill=(*rgb(cols[i]), 255), width=9); save(im, f'sign_{k}.png')
im = Image.new('RGBA', (2048, 256), (28, 26, 27, 255)); chk('e8e0cc', 16)(im.crop((0, 0, 512, 256)), ImageDraw.Draw(im.crop((0, 0, 512, 256)))); d = ImageDraw.Draw(im)
for xx in range(0, 2048, 64):
    for yy in (0, 224): d.rectangle([xx + (32 if yy else 0), yy, xx + (32 if yy else 0) + 32, yy + 32], fill=(232, 224, 204, 255))
paste(im, text('SNOWBOARD LEGACY', font('fat', 160), (239, 132, 32, 255)), (1024, 128), 0, 1300); paste(im, skull(170, (232, 224, 204, 255), (28, 26, 27, 255)), (230, 128)); paste(im, skull(170, (232, 224, 204, 255), (28, 26, 27, 255)), (1818, 128)); save(im, 'banner.png')
print(len(os.listdir(OUT)), 'texturer')
