"""Märkenas egna graffitiark: python tools/graffiti_brands.py [slask hagel gnag duva fan]. Kräver Edge och Pillow.
Samma upplägg och färgmasker som paint_art.png (se make_graffiti.py), men 2048 rutor. Vilken bräda som får vilket ark står i scripts/rider/graffiti.gd."""
import numpy as np
from make_graffiti import *
from make_graffiti import circ, loop, wave, blob, tone, halo, wrap, bubbles, drops, shine, line, poly, splat
import prints_art as A
g, uid = A.g, A.uid
PX = 2048

def mask(s, m):  # byter en färdig figurs färger mot masker
    for a, b in m.items(): s = s.replace(a, b)
    return s
def outl(d, w=56): return f'<path d="{d}" fill="{K}" stroke="{K}" stroke-width="{w}" stroke-linejoin="round" stroke-linecap="round"/>'
def shape(d, c): return f'<path d="{d}" fill="{c}"/>'
def body(rnd, n, r0, r1, sp, name, dots=''): cs = bubbles(rnd, n, r0, r1, sp); return halo(cs) + blob(cs, 28) + tone(name, cs, dots) + ''.join(shine(x, y, r, 24) for x, y, r in cs if y < 512)
def throw(s, x, y, h, w, seed=4, fill=B, spark=R):
    """Throw-up: feta rundade bokstäver med tjocklek nedåt. y = underkant."""
    t = lambda c, ww, dx=0, dy=0, ex='': g(A.tag(s, x, y, h, c, ww, seed, jit=.10, smooth=True, ex=ex), dx, dy); n = 5; d = h * .085
    return ''.join(t(K, w + h * .15, d * i / n, d * i / n) for i in range(n + 1)) + ''.join(t(G, w, d * i / n, d * i / n) for i in range(1, n + 1)) + t(K, w + h * .035, h * .006, h * .006) + t(fill, w) + t(spark, w * .16, -w * .20, -w * .22, f'stroke-dasharray="{h * .2:.0f} 9999" stroke-dashoffset="{-h * .14:.0f}"') # en glansstrimma per streck
def fat3(s, x, y, size, w, c=R):  # Impact med tjocklek nedåt
    f = lambda c, dx, dy, st=None, sw=0: A.fat(s, x + dx, y + dy, size, c, w, st, sw)
    return ''.join(f(K, i * 9, i * 9, K, 62) for i in range(4)) + ''.join(f(G, i * 7, i * 7) for i in range(1, 5)) + f(K, 2, 2, K, 14) + f(c, 0, 0)
def dripd(x, y, w, l): return f'M{x - w * .95:.0f},{y}C{x - w * .5:.0f},{y + l * .12:.0f} {x - w * .42:.0f},{y + l * .3:.0f} {x - w * .4:.0f},{y + l * .75:.0f}C{x - w * .72:.0f},{y + l:.0f} {x + w * .72:.0f},{y + l:.0f} {x + w * .4:.0f},{y + l * .75:.0f}C{x + w * .42:.0f},{y + l * .3:.0f} {x + w * .5:.0f},{y + l * .12:.0f} {x + w * .95:.0f},{y}Z'
def ice(x, y, w, l): return f'M{x - w:.0f},{y}C{x - w * .5:.0f},{y + l * .3:.0f} {x - w * .2:.0f},{y + l * .7:.0f} {x:.0f},{y + l:.0f}C{x + w * .15:.0f},{y + l * .7:.0f} {x + w * .5:.0f},{y + l * .3:.0f} {x + w:.0f},{y}Z'
def ices(L): return ''.join(outl(ice(*q), 48) for q in L) + ''.join(shape(ice(*q), G) + shape(ice(q[0] - q[2] * .16, q[1], q[2] * .74, q[3] * .86), B) for q in L)
def ball(x, y, r): return circ(x, y, r + 24, K) + circ(x, y, r, G) + circ(x - r * .09, y - r * .12, r * .84, B)
def snow(x, y, r, w=40, a=0): return g(A.flake(0, 0, r, K, w + 54) + A.flake(0, 0, r, B, w), x, y, a)
def band(y, a, w): return wave(y, a, 0, w + 52, K) + wave(y, a, 0, w, G) + wave(y - 13, a, 0, w - 34, R)
def ticks(y, a, n=8): return ''.join(line(f'M{x},{y(x):.0f}L{x + 110},{y(x + 110):.0f}L{x + 220},{y(x + 220):.0f}', B, 24) + circ(x + 285, y(x + 285), 13, B) for i in range(-1, n + 1) for x in [i * W / n + a])
sway = lambda y0, a: (lambda x: y0 + math.sin(x / W * 6 * math.pi) * a)
mist = lambda r=250: halo([(x, 512, r / 1.36) for x in range(-540, W + 541, 180)])

# ---------------- Slask: det rinner
def slask0():
    rnd = random.Random(2); m = sway(420, 34); D = [(x, m(x) + 60, rnd.uniform(38, 62), rnd.uniform(170, 390) if i % 3 else rnd.uniform(130, 190)) for i in range(15) for x in [i * W / 15 + rnd.uniform(-40, 40)]]
    return mist(230) + loop(''.join(outl(dripd(*q)) for q in D)) + band(420, 34, 270) + loop(''.join(shape(dripd(*q), R) + line(f'M{x - w * .1:.0f},{y + l * .72:.0f}l0,{l * .1:.0f}', B, 13) for q in D for x, y, w, l in [q])) + ticks(sway(345, 34), 90)
def slask1():
    rnd = random.Random(5); f = mist(330) + band(560, 20, 170); w = 1700
    for i in range(-1, 3):
        c = i * 2048 + 1024; D = [(c + a, 690, v, l) for a, v, l in ((-760, 44, 230), (-640, 30, 130), (-395, 42, 200), (-265, 28, 120), (-90, 40, 220), (105, 28, 110), (330, 42, 235), (450, 28, 130), (610, 42, 190), (790, 32, 130))]
        f += ''.join(outl(dripd(*q), 50) for q in D) + fat3('SLASK', c, 742, 610, w) + ''.join(shape(dripd(*q), R) for q in D) + ''.join(line(f'M{c + a},{300}l{70},0', B, 24) + circ(c + a + 118, 300, 13, B) for a in (-720, 320))
    return f + loop(drops(rnd, 26, 360, 440))
def slask2():
    rnd = random.Random(12); f = body(rnd, 20, 165, 215, 165, 's2', 1)
    for i in range(-1, 3):
        c = i * 2048 + 1000; D = [(c + a, 660, v, l) for a, v, l in ((-690, 34, 190), (-330, 30, 150), (60, 36, 210), (400, 30, 150), (700, 34, 200))]
        f += ''.join(outl(dripd(*q), 46) + shape(dripd(*q), G) for q in D) + throw('SLASK', c, 700, 400, 118, 6)
    return f + loop(drops(rnd, 40, 400, 450))

# ---------------- Hagel: kulor och flingor
def hagel0():
    rnd = random.Random(4); m = sway(512, 40)
    return mist(220) + band(512, 40, 210) + ''.join(ball(x, m(x) + (1 if i % 2 else -1) * (178 + r * .35), r) for i in range(16) for r in [rnd.uniform(46, 84)] for x in [i * 256 + rnd.uniform(-30, 30) + 128]) + ''.join(g(A.flake(0, 0, 74, B, 17), i * 512, m(i * 512), i * 17) for i in range(-1, 10))
def hagel1():
    rnd = random.Random(9); cs = bubbles(rnd, 18, 130, 175, 110); f = halo(cs) + blob(cs, 28) + tone('h1', cs)
    for i in range(-1, 5):
        x = i * 1024 + 300; f += snow(x, 512, 300, 46, i * 13 + 8)
        for a, b, r in ((430, -165, 92), (512, 60, 150), (640, -185, 60), (610, 230, 56), (395, 215, 48)): f += ball(x + a, 512 + b, r)
    return f + loop(drops(rnd, 22, 380, 440))
def hagel2():
    rnd = random.Random(15); f = body(rnd, 20, 165, 215, 165, 'h2', 1)
    for i in range(-1, 3):
        c = i * 2048; f += snow(c, 500, 230, 40, 10) + f'<g transform="translate({c + 1040} 0) skewX(-9) translate(75 0)">' + throw('HAGEL', 0, 700, 400, 112, 7) + '</g>' + ''.join(ball(c + a, b, r) for a, b, r in ((-150, 800, 58), (130, 200, 52), (1000, 180, 46), (1150, 850, 50)))
    return f + loop(drops(rnd, 36, 410, 450))

# ---------------- Gnag: bitmärken och flin
def bitten(y0, y1, seed):
    """Band som någon bitit i: halvrunda hål med märken efter tänderna."""
    R_ = random.Random(seed); n = 6; per = W / n; bites = [[((k + .5 * e) * per + 300 + R_.uniform(-50, 50), R_.uniform(105, 160)) for k in range(n)] for e in (0, 1)]
    def edge(y, sgn, L):
        o = ''
        for a, r in sorted(((a + m * W, r) for a, r in L for m in (-1, 0, 1)), reverse=sgn < 0):
            P = [(a - sgn * r * math.cos(t * math.pi / 5), y + sgn * r * .92 * math.sin(t * math.pi / 5)) for t in range(6)]
            o += f'L{P[0][0]:.0f},{P[0][1]:.0f}' + ''.join(f'A{r * .36:.0f},{r * .36:.0f} 0 0 0 {x:.0f},{q:.0f}' for x, q in P[1:])
        return o
    return f'M{-W - 300},{y0}' + edge(y0, 1, bites[0]) + f'L{2 * W + 900},{y0}L{2 * W + 900},{y1}' + edge(y1, -1, bites[1]) + f'L{-W - 300},{y1}Z'
def gnag0():
    rnd = random.Random(6); d = bitten(300, 724, 3); i = uid()
    return mist(240) + outl(d, 54) + shape(d, G) + f'<clipPath id="{i}">{shape(d, K)}</clipPath><g clip-path="url(#{i})"><g transform="translate(-4 -40)">{shape(d, R)}</g></g>' + ''.join(line(f'M{x},512h150', B, 26) + circ(x + 215, 512, 14, B) for k in range(-1, 9) for x in [k * 512 + 140]) + loop(drops(rnd, 26, 260, 390))
def flin(x, y, k, a=0): return g(mask(A.grin(R, K, B, G), {'#fff': B, 'opacity=".5"': ''}), x, y, a, k) # guldtanden är detaljfärgen
def rim(x, y, k, a=0): return g(A.path('M-110,-18C-70,-66 -24,-54 0,-40C24,-54 70,-66 110,-18C78,54 28,66 0,66C-28,66 -78,54 -110,-18Z', K, K, 17), x, y, a, k)
def gnag1():
    rnd = random.Random(3); P = [(i * 1024 + 512, 505, 4.1, (-7, 6)[i % 2]) for i in range(-1, 5)]
    return mist(330) + band(520, 26, 190) + ''.join(rim(*p) + flin(*p) for p in P) + loop(drops(rnd, 34, 330, 440))
def gnag2():
    rnd = random.Random(18); f = body(rnd, 20, 165, 215, 165, 'g2', 1)
    for i in range(-1, 3): c = i * 2048; f += throw('GNAG', c + 1190, 700, 400, 116, 9) + rim(c + 180, 520, 2.75, -8) + flin(c + 180, 520, 2.75, -8)
    return f + loop(drops(rnd, 40, 400, 450))

# ---------------- Duvslag: duvan och spåren efter den
def foot(x, y, k=1, a=0, c=B):
    d = 'M-70,0L120,0M-6,0L86,-84M-6,0L86,84'; return g(line(d, K, 74) + line(d, c, 30), x, y, a, k)
def duva(x, y, k):
    s = mask(A.pigeon(K, G), {'#4d545e': G, '#8b95a3': R, '#a9b3bf': B, '#343a44': K, '#3f8a63': G, '#7a4c93': B, '#e3a23c': G, '#efe9dc': B, '#d4646a': G, A.ORNG: G, A.RED: G, '#d99a4a': G, '#f4efe2': B})
    return g(A.path('M-26,84L-26,112M8,84L10,112M-118,46L-78,40C-60,-8 -20,-24 14,-28C10,-52 16,-86 24,-72C26,-108 76,-112 82,-80L116,-56L84,-44C80,-26 78,-8 74,14C66,64 24,92 -18,90C-52,88 -76,76 -120,70Z', K, K, 24), x, y, 0, k) + g(s, x, y, 0, k)
def duva0():
    m = sway(512, 40); return mist(240) + band(512, 40, 330) + ''.join(foot(i * 292.57 + 100, m(i * 292.57 + 100) + (68 if i % 2 else -76), .82, (7, -7)[i % 2]) for i in range(-1, 15))
def duva1():
    rnd = random.Random(7); f = mist(340) + band(640, 0, 150)
    for i in range(-1, 5):
        x = i * 1024 + 420; f += circ(x, 505, 372, K) + circ(x, 505, 342, G) + circ(x - 8, 492, 322, R) + circ(x - 8, 492, 296, G) + foot(x + 520, 420, .8, -8) + foot(x + 520, 640, .8, 8) + duva(x + 6, 510, 2.75)
    return f + loop(drops(rnd, 22, 400, 450))
def duva2():
    rnd = random.Random(23); f = body(rnd, 20, 165, 215, 165, 'd2', 1)
    for k in (-1, 0, 1): c = k * W; f += throw('DUV', c + 600, 700, 400, 116, 5) + duva(c + 1400, 510, 2.9) + throw('SLAG', c + 2480, 700, 400, 116, 8) + duva(c + 3560, 510, 2.9)
    return f + loop(drops(rnd, 34, 410, 450))

# ---------------- Fan vad kallt: istappar
def tappar(rnd, n, y, lo, hi, w): return [(i * W / n + rnd.uniform(-16, 16), y(i * W / n) if callable(y) else y, w * rnd.uniform(.75, 1.2), rnd.uniform(lo, hi) * (1 if i % 2 else .55)) for i in range(n)]
def fan0():
    rnd = random.Random(3); return mist(230) + loop(ices(tappar(rnd, 26, sway(520, 30), 220, 360, 62))) + band(420, 30, 250) + ticks(sway(350, 30), 90)
def fan1():
    rnd = random.Random(6); f = mist(330) + band(520, 0, 150)
    for i in range(-1, 4):
        c = i * W / 3 + 500; L = [(c + a, 660, v, l) for a, v, l in ((-335, 46, 250), (-60, 40, 170), (120, 44, 260), (225, 34, 130), (400, 44, 210))]
        f += ices(L) + fat3('FAN', c, 700, 620, 860) + ''.join(shape(f'M{c + a - v},{214 + u}q{v},-52 {2 * v},0q6,36 -{v * .5:.0f},34t-{v * .5:.0f},-4t-{v * .5:.0f},4t-{v * .5:.0f},-34Z', B) for a, v, u in ((-315, 100, 26), (330, 80, 26))) + snow(c + 680, 512, 190, 34, 12)
    return f + loop(drops(rnd, 24, 380, 440))
def fan2():
    rnd = random.Random(14); f = body(rnd, 20, 165, 215, 165, 'f2', 1)
    for k in (-1, 0, 1): c = k * W; f += ices([(c + 330 + i * 245, 690, 36, 130 + (i * 71) % 120) for i in range(15)]) + throw('FAN VAD KALLT', c + 2150, 690, 372, 104, 3) + snow(c + 60, 500, 200, 36, 14)
    return f + loop(drops(rnd, 34, 410, 450))

STAMP = {'slask': lambda: g(throw('S', 0, 160, 320, 96, 6), 505, 520), 'hagel': lambda: snow(512, 512, 205, 38, 15), 'gnag': lambda: rim(512, 520, 2.35, -6) + flin(512, 520, 2.35, -6), 'duva': lambda: duva(512, 520, 1.75), 'fan': lambda: throw('FAN', 505, 610, 200, 60, 3)}
def splats2(n):
    rnd = random.Random(sum(map(ord, n))); return ''.join(f'<svg x="{i * 1024}" y="0" width="1024" height="1024" viewBox="0 0 1024 1024">{splat(rnd, 512, False)}{STAMP[n]() if i % 2 else ""}</svg>' for i in range(4))
ROWS = {'slask': (slask0, slask1, slask2), 'hagel': (hagel0, hagel1, hagel2), 'gnag': (gnag0, gnag1, gnag2), 'duva': (duva0, duva1, duva2), 'fan': (fan0, fan1, fan2)}

def proof(o, pal, size=1024, snow_=(225, 235, 248)):  # provtryck i en brädas färger
    m = np.asarray(o).astype(np.float32) / 255; c1, c2, c3 = [np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], np.float32) for h in pal]
    k = 1 - m[..., :3].sum(-1, keepdims=True).clip(0, 1); col = m[..., :1] * c1 + m[..., 1:2] * c3 + m[..., 2:3] * 255 + k * c2
    s = np.array(snow_, np.float32) * (1 - m[..., 3:]) + col * m[..., 3:]; return Image.fromarray(s.clip(0, 255).astype(np.uint8)).resize((size, size), Image.LANCZOS)

if __name__ == '__main__':
    J = []; names = [n for n in ROWS if n in (sys.argv[1:] or ROWS)]
    for n in names:
        for i, f in enumerate((*ROWS[n], lambda n=n: splats2(n))): A.reset(); J.append((os.path.join(ROOT, 'shots', f'paint_{n}_{i}.png'), FX + f(), W, H, PX, PX // 4, None))
    render(J, 4)
    for n in names:
        o = Image.new('RGBA', (PX, PX))
        for i in range(4): o.paste(Image.open(os.path.join(ROOT, 'shots', f'paint_{n}_{i}.png')), (0, i * PX // 4))
        o.save(os.path.join(TEX, f'paint_{n}.png'))
