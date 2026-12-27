"""Graffitiark för sakerna man åker på: python tools/graffiti_rides.py [tray door iron sign]. Kräver Edge och Pillow.
Samma upplägg och färgmasker som graffiti_brands.py. Vilken sak som får vilket ark står i scripts/rider/graffiti.gd."""
from graffiti_brands import *
import prints_rides as P
A.A_['|'] = [[.2, .1, 2.6, 0], [1.4, .1, 1.3, 6], [.1, 6, 2.6, 5.9]]  # I med klackar, annars försvinner det mellan de feta bokstäverna

def shp(d, w=52): return A.path(d, K, K, w)
def fill(d, c): return A.path(d, c)
def thick(d, x, y, k=1, a=0, c=R, w=44, s=9): return g(A.path(d, K, K, w) + ''.join(g(A.path(d, G), i * s / 3, i * s / 3) for i in (3, 2, 1)) + A.path(d, c), x, y, a, k)
def scat(rnd, n, lo=370, hi=440): return loop(drops(rnd, n, lo, hi))

# ---------------- brickan: matsalsblommor och koppar
def bloom(x, y, r, a=0, n=8, c1=R, c2=G):
    pet = lambda q, w, c, o=0: ''.join(g(A.path(f'M0,0C{-w},{-q * .45:.0f} {-w:.0f},{-q:.0f} 0,{-q:.0f}C{w:.0f},{-q:.0f} {w},{-q * .45:.0f} 0,0Z', c, K if o else None, o), 0, 0, i * 360 / n) for i in range(n))
    return g(pet(r, r * .44, K, 54) + pet(r, r * .44, c1) + pet(r * .74, r * .28, c2) + pet(r * .5, r * .13, B) + circ(0, 0, r * .25, K) + circ(0, 0, r * .15, c1), x, y, a)
def mug(x, y, k=1, a=0):
    b = 'M-105,-90H85V60C85,110 60,125 25,125H-45C-80,125 -105,110 -105,60Z'; h = 'M85,-50C170,-60 170,70 85,60'
    st = ''.join(line(f'M{q},-125c-34,-34 34,-54 0,-92', K, 62) for q in (-60, 0, 60)) + ''.join(line(f'M{q},-125c-34,-34 34,-54 0,-92', B, 24) for q in (-60, 0, 60))
    return g(st + line(h, K, 92) + A.path(b, K, K, 52) + line(h, G, 40) + A.path(b, R) + rect_(-105, -10, 190, 44, G) + line('M-74,-60V30', B, 20), x, y, a, k)
def rect_(x, y, w, h, c): return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="{c}"/>'
def tray0():
    m = sway(512, 36); f = mist(230) + band(512, 36, 180)
    return f + ''.join(bloom(i * 512 + 128, m(i * 512 + 128), 200, i * 20, 8, *((R, G) if i % 2 else (G, R))) + bloom(i * 512 + 384, m(i * 512 + 384), 118, i * 31, 6, *((G, R) if i % 2 else (R, G))) for i in range(-1, 9))
def tray1():
    rnd = random.Random(5); cs = bubbles(rnd, 18, 125, 165, 105); f = halo(cs) + blob(cs, 28) + tone('b1', cs)
    for i in range(-1, 5): f += bloom(i * 1024 + 256, 512, 300, i * 14, 10, R, G) + mug(i * 1024 + 790, 560, 1.32, (-10, 8)[i % 2])
    return f + scat(rnd, 26)
def tray2():
    rnd = random.Random(11); f = body(rnd, 20, 165, 215, 165, 'b2', 1)
    for i in range(-1, 3): c = i * 2048; f += bloom(c, 512, 290, 12, 10, G, R) + throw('F|KA', c + 965, 690, 370, 96, 5) + mug(c + 1610, 560, 1.12, 8) + bloom(c + 330, 820, 120, 8, 6, R, G)
    return f + scat(rnd, 34, 410, 450)

# ---------------- dörren: nycklar och knack knack
def key(x, y, k=1, a=0, c=R):
    d = 'M-60,-24H232V62H188V24H160V74H112V24H-60Z'; o = circ(-150, 0, 152, K) + A.path(d, K, K, 54) + g(circ(-150, 0, 124, G) + A.path(d, G), 7, 9) + A.path(d, c) + circ(-150, 0, 122, c) + circ(-150, 0, 56, K) + line('M-226,-46A92,92 0 0 1 -166,-92', B, 22) + line('M-20,-6H150', B, 13)
    return g(o, x, y, a, k)
def keyhole(x, y, k=1): return g(A.path('M-86,-190H86Q110,-190 110,-166V166Q110,190 86,190H-86Q-110,190 -110,166V-166Q-110,-190 -86,-190Z', G, K, 30) + A.path('M-30,-6L-48,110H48L30,-6A58,58 0 1 0 -30,-6Z', K) + circ(-78, -156, 13, B) + circ(78, 156, 13, B), x, y, 0, k)
def door0():
    m = sway(512, 40); return mist(230) + band(512, 40, 200) + ''.join(key(i * 512 + 200, m(i * 512 + 200) + (34 if i % 2 else -34), .86, (14, -14)[i % 2] + (180 if i % 2 else 0), (R, B)[0]) for i in range(-1, 9))
def door1():
    rnd = random.Random(4); f = mist(330) + band(560, 22, 170)
    for i in range(-1, 5): c = i * 1024 + 420; f += fat3('KNACK', c, 720, 480, 780) + ''.join(line(f'M{c + 462 + a},{330 + b}l{u},{v}', K, 66) + line(f'M{c + 462 + a},{330 + b}l{u},{v}', B, 28) for a, b, u, v in ((0, 60, 78, -54), (18, 170, 92, 0), (0, 280, 78, 54)))
    return f + scat(rnd, 24)
def door2():
    rnd = random.Random(16); f = body(rnd, 20, 165, 215, 165, 'n2', 1)
    for i in range(-1, 3): c = i * 2048; f += throw('DONG' if i % 2 else 'D|NG', c + 1040, 695, 380, 98, 4) + keyhole(c + 20, 505, 1.35) + key(c + 560, 190, .5, -8) + key(c + 1650, 842, .5, 172)
    return f + scat(rnd, 34, 410, 450)

# ---------------- strykbrädan: strykjärn och ånga
SULA = 'M-250,120H232C252,20 180,-60 60,-70H-70C-160,-66 -236,10 -250,120Z'
def jarn(x, y, k=1, a=0):
    h = 'M-150,-60C-160,-170 -60,-176 20,-172C100,-168 120,-130 104,-76'
    return g(line(h, K, 104) + A.path(SULA, K, K, 54) + line(h, G, 50) + A.path(SULA, R) + A.path('M-262,86H246V128H-262Z', B, K, 14) + circ(20, 10, 44, K) + circ(20, 10, 28, G) + line('M-176,40C-160,0 -130,-24 -96,-30', B, 22), x, y, a, k)
def anga(x, y, r): return ''.join(circ(x + a * r, y + b * r, q * r + 24, K) for a, b, q in PUF) + ''.join(circ(x + a * r, y + b * r, q * r, G) for a, b, q in PUF) + ''.join(circ(x + a * r - 5, y + b * r - 12, q * r * .86, B) for a, b, q in PUF)
PUF = ((0, 0, .62), (.62, .12, .46), (-.60, .14, .44), (.22, -.42, .42), (-.30, -.36, .38))
def iron0():
    m = sway(512, 34); return mist(230) + band(512, 34, 250) + ''.join(anga(i * 512 + 300, m(i * 512 + 300) + (1 if i % 2 else -1) * 150, 104) + bloom(i * 512 + 60, m(i * 512 + 60) + (-1 if i % 2 else 1) * 40, 112, i * 24, 5, G, R) for i in range(-1, 9))
def iron1():
    rnd = random.Random(8); cs = bubbles(rnd, 18, 130, 170, 110); f = halo(cs) + blob(cs, 28) + tone('j1', cs)
    for i in range(-1, 5): c = i * 1024; f += anga(c + 90, 440, 150) + anga(c + 180, 640, 110) + jarn(c + 560, 520, 1.28, (-7, 5)[i % 2])
    return f + scat(rnd, 26)
def iron2():
    rnd = random.Random(19); f = body(rnd, 20, 165, 215, 165, 'j2', 1)
    for i in range(-1, 3): c = i * 2048; f += throw('STRYK', c + 1290, 690, 360, 98, 7) + anga(c + 540, 240, 90) + jarn(c + 250, 540, 1.0, -8) + bloom(c + 1990, 820, 90, 0, 5, G, R)
    return f + scat(rnd, 34, 410, 450)

# ---------------- skylten: vägpilar och älgen
def pil(x, y, k=1, c=R): return thick('M-150,-150H-20L130,0L-20,150H-150L0,0Z', x, y, k, 0, c, 48)
def alg(x, y, k, c=R):
    e = P.elk(); m = lambda s, a: re.sub(r'#[0-9a-fA-F]{3,6}', a, s)
    s = mask(e, {'#141313': c, P.YEL: K, P.SRED: G, '#f5f0e2': B, '#fff': B}); rim = re.sub(r'stroke="[^"]*" stroke-width="([\d.]+)"', lambda q: f'stroke="{K}" stroke-width="{float(q[1]) + 26:.0f}"', re.sub(r'fill="(?!none)[^"]*"/?', lambda q: q[0], m(e, K)))
    rim = re.sub(r'<(path|circle|rect)([^>]*fill="#000"(?![^>]*stroke=)[^>]*)/>', rf'<\1\2 stroke="{K}" stroke-width="26" stroke-linejoin="round"/>', rim)
    return ('' if c == K else g(rim, x, y, 0, k)) + g(s, x, y, 0, k)
def sign0():
    m = sway(512, 36); return mist(230) + band(512, 36, 330) + ''.join(pil(i * 341.33 + 170, m(i * 341.33 + 170), .92, (B, R, G)[i % 3]) for i in range(-1, 13))
def sign1():
    rnd = random.Random(6); f = mist(330) + band(560, 0, 200)
    for i in range(-1, 5):
        c = i * 1024 + 330; q = 'M-330,-330H330Q352,-330 352,-308V308Q352,330 330,330H-330Q-352,330 -352,308V-308Q-352,-330 -330,-330Z'
        f += g(A.path(q, K, K, 50) + A.path(q, G) + A.path(q, R, None, 0, 'transform="scale(.86)"') + alg(-34, 20, 1.62, K), c, 512) + pil(c + 520, 512, .84, B)
    return f + scat(rnd, 24, 400, 450)
def sign2():
    rnd = random.Random(13); f = body(rnd, 20, 165, 215, 165, 'v2', 1)
    for i in range(-1, 3): c = i * 2048; f += throw('ÄLG', c + 1390, 740, 400, 116, 6) + alg(c + 430, 510, 2.35, B)
    return f + scat(rnd, 34, 410, 450)

import re
STAMP.update({'tray': lambda: bloom(512, 512, 235, 10, 10, G, R), 'door': lambda: key(560, 512, 1.0, -28, G), 'iron': lambda: jarn(512, 530, .85, -8), 'sign': lambda: alg(490, 520, 1.45, B)})
NEW = {'tray': (tray0, tray1, tray2), 'door': (door0, door1, door2), 'iron': (iron0, iron1, iron2), 'sign': (sign0, sign1, sign2)}
if __name__ == '__main__':
    J = []; names = [n for n in NEW if n in (sys.argv[1:] or NEW)]
    for n in names:
        for i, f in enumerate((*NEW[n], lambda n=n: splats2(n))): A.reset(); J.append((os.path.join(ROOT, 'shots', f'paint_{n}_{i}.png'), FX + f(), W, H, PX, PX // 4, None))
    render(J, 4)
    for n in names:
        o = Image.new('RGBA', (PX, PX))
        for i in range(4): o.paste(Image.open(os.path.join(ROOT, 'shots', f'paint_{n}_{i}.png')), (0, i * PX // 4))
        o.save(os.path.join(TEX, f'paint_{n}.png'))
