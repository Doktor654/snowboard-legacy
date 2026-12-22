"""Ritar graffitins motiv: python tools/make_graffiti.py. Kräver Edge och Pillow.
paint_art.png: rad 0-2 = spår för tre streaknivåer (börjar om i sidled), rad 3 = fyra stänk. paint_drops.png: droppar och stjärnor.
Färgerna är masker som graffiti.gdshader byter mot brädans: rött = färg, grönt = detalj, blått = vit glans, svart = kontur."""
import os, sys, math, random
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from prints_lib import render, ROOT
TEX = os.path.join(ROOT, 'assets', 'textures')
W, H = 4096, 1024
R, G, B, K = '#f00', '#0f0', '#00f', '#000'
FX = '''<defs><filter id="mist" filterUnits="userSpaceOnUse" x="-300" y="-100" width="4700" height="1250" color-interpolation-filters="sRGB"><feGaussianBlur in="SourceGraphic" stdDeviation="26" result="b"/>
<feTurbulence type="fractalNoise" baseFrequency=".22" numOctaves="2" seed="5" result="n"/><feColorMatrix in="n" type="matrix" values="0 0 0 0 1  0 0 0 0 0  0 0 0 0 0  0 9 0 0 -4.3" result="m"/>
<feComposite in="b" in2="m" operator="in"/></filter></defs>'''

def circ(x, y, r, c): return f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r:.1f}" fill="{c}"/>'
def line(d, c, w): return f'<path d="{d}" fill="none" stroke="{c}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round"/>'
def poly(p, c, s=None, w=0): return '<path d="M' + 'L'.join(f'{x:.1f},{y:.1f}' for x, y in p) + f'Z" fill="{c}"' + (f' stroke="{s}" stroke-width="{w}" stroke-linejoin="round"' if s else '') + '/>'
def loop(f):  # allt ritas i tre kopior så att skarven försvinner
    return ''.join(f'<g transform="translate({k * W},0)">{f}</g>' for k in (-1, 0, 1))
def star(x, y, r, a=0, q=.46): return [(x + math.cos(a + i * math.pi / 5) * r * (1 if i % 2 == 0 else q), y + math.sin(a + i * math.pi / 5) * r * (1 if i % 2 == 0 else q)) for i in range(10)]
def shine(x, y, r, w=20):  # serietidningsglans uppe till vänster
    p = lambda a: f'{x + math.cos(a) * r * .68:.1f},{y + math.sin(a) * r * .68:.1f}'
    return line(f'M{p(3.5)}A{r * .68:.1f},{r * .68:.1f} 0 0 1 {p(4.5)}', B, w) + circ(x + math.cos(4.85) * r * .68, y + math.sin(4.85) * r * .68, w * .55, B)
def blob(cs, o=24):  # bubblor som smälter ihop: kontur, skuggsida, färg
    return ''.join(circ(x, y, r + o, K) for x, y, r in cs) + ''.join(circ(x, y, r, G) for x, y, r in cs) + ''.join(circ(x - r * .07, y - r * .15, r * .89, R) for x, y, r in cs)
def drops(rnd, n, lo, hi):  # lösa droppar utanför kroppen
    s = ''
    for _ in range(n):
        x = rnd.uniform(0, W); y = 512 + rnd.choice((-1, 1)) * rnd.uniform(lo, hi); r = rnd.choice((9, 13, 18, 26, 34)); s += circ(x, y, r + 9, K) + circ(x, y, r, rnd.choice((R, R, G)))
        if r > 20: s += circ(x - r * .3, y - r * .35, r * .22, B)
    return s
def wave(y, a, ph, w, c, n=3):
    p = [(x, y + math.sin(x / W * 2 * math.pi * n + ph) * a) for x in range(0, W + 1, 32)]
    return line('M' + 'L'.join(f'{x},{v:.1f}' for x, v in p), c, w)
def halo(cs): return '<g filter="url(#mist)">' + ''.join(circ(x, y, r * 1.36, R) for x, y, r in cs) + '</g>'

def wrap(cs): return [(x + k * W, y, r) for x, y, r in cs for k in (-1, 0, 1) if -500 < x + k * W < W + 500]
def tone(name, cs, extra=''):  # sprejad toning mot detaljfärgen och raster, bara innanför kroppen
    dots = ''.join(circ(x + (y // 34 % 2) * 17, y, 2.5 + (y - 590) * .05, K) for x in range(-34, W + 34, 34) for y in range(590, 760, 34)) if extra else ''
    return f'<clipPath id="{name}">' + ''.join(circ(x - r * .07, y - r * .15, r * .89, R) for x, y, r in cs) + f'</clipPath><g clip-path="url(#{name})"><g filter="url(#mist)">' + ''.join(circ(x, 740, 120, G) for x in range(-100, W + 200, 120)) + '</g>' + dots + '</g>'

def trail0():  # fet rullad linje med rand och glans
    rnd = random.Random(3); w = lambda y, wd, c: wave(y, 46, 0, wd, c); mid = lambda x: math.sin(x / W * 6 * math.pi) * 46
    lump = wrap([(x, 512 + mid(x) + (1 if i % 2 else -1) * rnd.uniform(112, 150), rnd.uniform(56, 96)) for i in range(16) for x in [i * 256 + rnd.uniform(-60, 60)]])
    f = ''.join(circ(x, y, r + 26, K) for x, y, r in lump) + w(512, 392, K) + ''.join(circ(x, y, r, G) for x, y, r in lump) + w(512, 340, G) + ''.join(circ(x - 5, y - 14, r * .86, R) for x, y, r in lump) + w(498, 300, R)
    f += w(588, 66, K) + w(588, 34, G) + loop(drops(rnd, 26, 270, 400))
    for i in range(-1, 9): x = i * 512 + 90; y = lambda q: 398 + mid(q); f += line(f'M{x},{y(x):.0f}L{x + 110},{y(x + 110):.0f}L{x + 220},{y(x + 220):.0f}', B, 26) + circ(x + 285, y(x + 285), 14, B)
    return halo([(x, 512, 235) for x in range(-540, W + 541, 180)]) + f

def bubbles(rnd, n, r0, r1, sp): return wrap([(i * W / n + rnd.uniform(-35, 35), 512 + (1 if i % 2 else -1) * rnd.uniform(sp * .6, sp), rnd.uniform(r0, r1)) for i in range(n)])
def bolt(x, y, k):  # blixt på längden
    p = [(-235, 40), (40, -105), (40, -20), (235, -62), (-50, 112), (-50, 22)]
    return poly([(x + a * k, y + b * k) for a, b in p], K, K, 60) + poly([(x + a * k, y + b * k) for a, b in p], G) + poly([(x - 14 + a * k * .55, y - 8 + b * k * .45) for a, b in p], B)
def trail1():  # throw-up: bubblor och blixtar
    rnd = random.Random(8); cs = bubbles(rnd, 18, 145, 192, 122); f = blob(cs, 28) + tone('t1', cs) + ''.join(shine(x, y, r, 24) for x, y, r in cs if y < 512)
    return halo(cs) + f + ''.join(bolt(i * 1024 + 420, 530, 1.05) for i in range(-1, 5)) + loop(drops(rnd, 34, 370, 440))
def trail2():  # allt på en gång: bubblor, stjärnor, vinklar och raster
    rnd = random.Random(21); cs = bubbles(rnd, 20, 155, 210, 152); f = blob(cs, 28) + tone('t2', cs, 1) + ''.join(shine(x, y, r, 24) for x, y, r in cs if y < 512)
    for i in range(-1, 5):
        x = i * 1024 + 256; a = .3 + i % 4; p = star(x, 505, 200, a); f += poly(p, G, K, 56) + poly(p, G) + poly(star(x - 8, 492, 118, a), B)
        x += 512; ch = [f'M{x + q - 60},377L{x + q + 75},512L{x + q - 60},647' for q in (-120, 10, 140)]; f += ''.join(line(d, K, 118) for d in ch) + ''.join(line(d, c, 66) for d, c in zip(ch, (G, B, B)))
    return halo(cs) + f + loop(drops(rnd, 40, 395, 450))

def splat(rnd, cx, star_):
    cs = [(cx, 512, 235)]; f = ''; dots = ''
    n = 13
    for i in range(n):
        a = (i + rnd.uniform(-.3, .3)) / n * 6.283; d = rnd.uniform(265, 400); r = rnd.uniform(26, 58); ux, uy = math.cos(a), math.sin(a)
        for k in range(25): t = k / 24; cs.append((cx + ux * (190 + (d - 190) * t), 512 + uy * (190 + (d - 190) * t), 66 * (1 - t) ** 1.6 + r * (.55 + .45 * t ** 2)))
        if rnd.random() < .8: q = min(d + r + rnd.uniform(28, 60), 470); r2 = rnd.uniform(9, 20); dots += circ(cx + ux * q, 512 + uy * q, r2 + 8, K) + circ(cx + ux * q, 512 + uy * q, r2, rnd.choice((R, G)))
    f = f'<g filter="url(#mist)">{circ(cx, 512, 330, R)}</g>' + blob(cs, 22) + dots + shine(cx, 512, 215, 26)
    if star_: p = star(cx + 6, 530, 165, -1.4); f += poly(p, G, K, 44) + poly(p, G) + poly(star(cx, 520, 96, -1.4), B)
    return f
def splats():
    rnd = random.Random(5); return ''.join(f'<svg x="{i * 1024}" y="0" width="1024" height="1024" viewBox="0 0 1024 1024">{splat(rnd, 512, i % 2)}</svg>' for i in range(4))

def bits():  # droppar 2x2: rund, avlång, stjärna, klick
    o = circ(256, 256, 190, K) + circ(256, 256, 150, G) + circ(246, 236, 132, R) + shine(256, 256, 135, 26)
    o += blob([(860 - i * 9, 256, 122 - 100 * (i / 27) ** 1.3) for i in range(28)], 36) + shine(850, 256, 110, 24)
    p = star(256, 775, 205, -1.57, .5); o += poly(p, K, K, 56) + poly(p, G, G, 4) + poly(star(250, 768, 112, -1.57, .5), B)
    cs = [(768, 768, 105), (690, 700, 58), (850, 716, 66), (838, 840, 52), (706, 842, 44)]; return o + blob(cs, 34) + shine(768, 768, 110, 24)

if __name__ == '__main__':
    names = [os.path.join(ROOT, 'shots', f'paint_{i}.png') for i in range(4)]
    render([(n, FX + f(), W, H, W, H, None) for n, f in zip(names, (trail0, trail1, trail2, splats))] + [(os.path.join(TEX, 'paint_drops.png'), bits(), 1024, 1024, 512, 512, None)], 3)
    o = Image.new('RGBA', (W, W))
    for i, n in enumerate(names): o.paste(Image.open(n), (0, i * H))
    o.save(os.path.join(TEX, 'paint_art.png'))
    a = Image.new('RGB', (W, W), (225, 235, 248)); r, g, b, al = o.split()  # provtryck i en brädas färger
    import numpy as np
    m = np.asarray(o).astype(np.float32) / 255; c1, c2, c3 = [np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], np.float32) for h in ('ff2f70', '17131a', '2ec9ee')]
    k = 1 - m[..., :3].sum(-1, keepdims=True).clip(0, 1); col = m[..., :1] * c1 + m[..., 1:2] * c3 + m[..., 2:3] * 255 + k * c2
    s = np.array([225, 235, 248], np.float32) * (1 - m[..., 3:]) + col * m[..., 3:]; Image.fromarray(s.clip(0, 255).astype(np.uint8)).resize((1536, 1536), Image.LANCZOS).save(os.path.join(ROOT, 'shots', 'graf_ark.png'))
