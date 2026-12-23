"""Egna figurer och bokstäver som SVG. Allt ritat här, inga hämtade bilder."""
import math, random
BONE, INK, RED, MUST, TEAL, PURP, PINK, SLIME, ORNG, SKY = '#e8e0cc', '#1a1919', '#c8482a', '#d3a22c', '#2f7f7a', '#5d4585', '#e8466e', '#8fc14a', '#e8792a', '#7fb0c4'
def g(s, x=0, y=0, r=0, k=1, ky=None, f=None, op=None): return f'<g transform="translate({x} {y}) rotate({r}) scale({k} {ky if ky is not None else k})"' + (f' filter="url(#{f})"' if f else '') + (f' opacity="{op}"' if op else '') + f'>{s}</g>'
def rect(x, y, w, h, c, rx=0, ex=''): return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="{c}" rx="{rx}" {ex}/>'
def circ(x, y, r, c, ex=''): return f'<circle cx="{x}" cy="{y}" r="{r}" fill="{c}" {ex}/>'
def ell(x, y, a, b, c, ex=''): return f'<ellipse cx="{x}" cy="{y}" rx="{a}" ry="{b}" fill="{c}" {ex}/>'
def path(d, c='none', s=None, w=0, ex=''): return f'<path d="{d}" fill="{c}"' + (f' stroke="{s}" stroke-width="{w}" stroke-linejoin="round" stroke-linecap="round"' if s else '') + f' {ex}/>'
def fat(s, x, y, size, c, w=None, st=None, sw=0, font='Impact', an='middle', ex=''):
    return f'<text x="{x}" y="{y}" font-family="{font}" font-size="{size}" text-anchor="{an}" fill="{c}"' + (f' textLength="{w}" lengthAdjust="spacingAndGlyphs"' if w else '') + (f' stroke="{st}" stroke-width="{sw}" paint-order="stroke" stroke-linejoin="round"' if st else '') + f' {ex}>{s}</text>'
def mono(s, x, y, size, c, **k): return fat(s, x, y, size, c, font='Courier New', ex='font-weight="bold"', **k)
_n = [0]
def uid(): _n[0] += 1; return f'u{_n[0]}'
def reset(): _n[0] = 0
def arc(s, r, size, c, x=0, y=0, up=True, st=None, sw=0, sp=0, font='Impact'):
    i = uid(); d = f'M{-r},0 A{r},{r} 0 0 1 {r},0' if up else f'M{-r},0 A{r},{r} 0 0 0 {r},0'
    return g(f'<path id="{i}" d="{d}" fill="none"/><text font-family="{font}" font-size="{size}" text-anchor="middle" letter-spacing="{sp}" fill="{c}"' + (f' stroke="{st}" stroke-width="{sw}" paint-order="stroke" stroke-linejoin="round"' if st else '') + f'><textPath href="#{i}" startOffset="50%">{s}</textPath></text>', x, y)
def clip(shape, s): i = uid(); return f'<clipPath id="{i}">{shape}</clipPath><g clip-path="url(#{i})">{s}</g>'

# ---------------- eget handtextat alfabet: linjer i ruta 4 x 6
A_ = {'A': [[0,6,1.7,0,4,6],[.7,3.9,3.4,3.7]], 'B': [[.3,0,.2,6],[.2,.2,2.8,.3,3.2,1.5,2.4,2.7,.3,2.8],[.3,2.8,3,3,3.6,4.4,2.7,5.8,.2,6]], 'C': [[3.8,.8,2.4,0,.8,.9,.1,3,.9,5.3,2.4,6,3.9,5.1]], 'D': [[.3,0,.2,6],[.1,.2,2.6,.6,3.8,2.8,2.8,5.4,.2,6]], 'E': [[3.7,.1,.3,.2,.2,6,3.8,5.8],[.3,3,3,2.8]], 'F': [[3.8,0,.3,.2,.2,6.1],[.3,2.9,3,2.7]],
 'G': [[3.8,.9,2.3,0,.7,1,.1,3.2,1,5.5,2.6,6,3.7,5,3.8,3.4,2.2,3.4]], 'H': [[.2,0,.3,6],[3.6,0,3.8,6],[.2,3.1,3.7,2.8]], 'I': [[.6,0,.5,6]], 'J': [[3.4,0,3.5,4.6,2.4,6,.9,5.8,.1,4.5]], 'K': [[.3,0,.2,6],[3.6,0,.4,3.3,3.9,6]], 'L': [[.4,0,.2,5.9,3.7,5.8]], 'M': [[0,6,.5,0,2.3,3.9,4.2,0,4.7,6]], 'N': [[.1,6,.4,0,3.4,5.9,3.8,0]],
 'O': [[2.1,0,.6,.9,.1,3,.8,5.2,2.2,6,3.5,5,3.9,2.8,3.2,.7,1.9,0]], 'P': [[.3,0,.2,6],[.2,.2,2.8,.2,3.6,1.6,2.6,3,.3,3.2]], 'Q': [[2.1,0,.6,.9,.1,3,.8,5.2,2.2,6,3.5,5,3.9,2.8,3.2,.7,1.9,0],[2.4,4.3,4.1,6.4]], 'R': [[.3,0,.2,6],[.2,.2,2.8,.2,3.5,1.5,2.5,2.9,.3,3.1],[1.6,3,3.9,6]], 'S': [[3.7,.7,2.2,0,.6,.7,.5,2.1,3.2,3.6,3.6,5,2.2,6,.1,5.3]],
 'T': [[0,.3,4,0],[2,.2,1.9,6.1]], 'U': [[.2,0,.3,4.6,1.7,6,3.2,5.1,3.8,0]], 'V': [[0,0,1.9,6,4,0]], 'W': [[0,0,1.1,6,2.5,2.2,3.8,6,5,0]], 'X': [[0,0,3.9,6],[3.8,0,0,6]], 'Y': [[0,0,2,3],[4,0,1.5,6.1]], 'Z': [[.1,.2,3.8,0,0,6,4,5.7]],
 '0': [[2,0,.3,1.4,.2,4.4,1.9,6,3.5,4.6,3.7,1.5,1.9,0]], '1': [[.2,1.3,1.6,0,1.5,6]], '2': [[.2,1.2,1.9,0,3.5,1.2,2.8,3.2,0,6,3.8,5.8]], '3': [[.2,.4,2.6,0,3.4,1.4,1.4,2.8,3.5,4,2.7,5.8,.1,5.7]], '4': [[2.9,6,3,0,0,4.1,3.9,4]], '5': [[3.5,0,.6,.1,.4,2.5,2.7,2.4,3.6,4.2,2.4,6,.1,5.5]], '6': [[3.2,.1,.8,2.2,.2,4.6,1.8,6,3.4,4.8,2.6,3.2,.5,3.9]], '7': [[.1,.2,3.8,0,1.4,6]], '8': [[2,2.8,.5,1.5,2,0,3.4,1.4,.3,4.4,1.9,6,3.7,4.5,2,2.8]], '9': [[3.4,2.2,1.4,3,.3,1.6,1.8,0,3.4,1.3,3,4.2,1.6,6]],
 '!': [[.5,0,.4,4],[.4,5.6,.45,5.9]], '?': [[.1,1.2,1.8,0,3.3,1.3,1.8,3,1.7,4.1],[1.7,5.6,1.75,5.9]], '.': [[.3,5.7,.4,5.9]], ',': [[.5,5.5,.1,6.6]], '-': [[.2,3.2,2.4,3]], "'": [[.4,0,.2,1.2]], '%': [[3.8,0,.2,6],[.9,.3,.2,1.2,.9,2,1.5,1.1,.9,.3],[3.1,4,2.5,5,3.2,5.8,3.8,4.9,3.1,4]], '+': [[2,1.4,2,4.8],[.2,3.1,3.8,3]], '#': [[1.4,0,.9,6],[3.1,0,2.6,6],[0,2,4,1.9],[0,4.1,3.8,4]], '(': [[1.6,-.4,.4,1.6,.3,4.2,1.5,6.5]], ')': [[.2,-.4,1.4,1.6,1.5,4.2,.3,6.5]], ':': [[.4,2,.45,2.2],[.4,4.8,.45,5]]}
for a, b, m in (('Å', 'A', [[1.7,-3.2,.7,-2.2,1.7,-1.3,2.8,-2.2,1.7,-3.2]]), ('Ä', 'A', [[.8,-1.2,.85,-1],[2.6,-1.3,2.65,-1.1]]), ('Ö', 'O', [[1.1,-1.3,1.15,-1.1],[2.9,-1.4,2.95,-1.2]])): A_[a] = A_[b] + m
def tw(s): return sum(2.2 if c == ' ' else max(p[i] for p in A_[c] for i in range(0, len(p), 2)) + 1.15 for c in s) - 1.15
def tag(s, x, y, h, c, w=None, seed=1, jit=.16, an='middle', st=None, sw=0, slant=0, smooth=False, ex=''):
    """Handtext. y = textens underkant, h = bokstavshöjd, w = linjebredd."""
    R = random.Random(seed); k = h / 6; w = w or h * .17; W = tw(s) * k; X = x - (W / 2 if an == 'middle' else (W if an == 'end' else 0)); D = ''
    for ch in s:
        if ch == ' ': X += 2.2 * k; continue
        dy = R.uniform(-.25, .25) * jit * 5; kk = 1 + R.uniform(-.08, .08)
        for p in A_[ch]:
            q = [(X + (p[i] * kk + R.uniform(-jit, jit) - (p[i + 1] - 6) * slant) * k, y + ((p[i + 1] - 6) * kk + dy + R.uniform(-jit, jit)) * k) for i in range(0, len(p), 2)]
            if smooth and len(q) > 3:
                D += f'M{q[0][0]:.1f},{q[0][1]:.1f}'
                for i in range(1, len(q) - 1): D += f'Q{q[i][0]:.1f},{q[i][1]:.1f} {(q[i][0] + q[i + 1][0]) / 2:.1f},{(q[i][1] + q[i + 1][1]) / 2:.1f}'
                D += f'L{q[-1][0]:.1f},{q[-1][1]:.1f}'
            else: D += 'M' + 'L'.join(f'{a:.1f},{b:.1f}' for a, b in q)
        X += (max(p[i] for p in A_[ch] for i in range(0, len(p), 2)) + 1.15) * k
    return (path(D, 'none', st, w + sw, ex) if st else '') + path(D, 'none', c, w, ex)
def metal(s, x, y, h, c, seed=1):
    """Taggig svartmetallstil: smalnande streck med törnen och rötter."""
    R = random.Random(seed); k = h / 6; W = tw(s) * k; X = x - W / 2; o = ''; mid = x
    def spike(ax, ay, bx, by, w, over=.5):
        L = math.hypot(bx - ax, by - ay) or 1; ux, uy = (bx - ax) / L, (by - ay) / L; nx, ny = -uy, ux; e = over * h * .3; t = .45
        mx, my = ax + (bx - ax) * t, ay + (by - ay) * t
        return f'M{ax - ux * e:.1f},{ay - uy * e:.1f}L{mx + nx * w:.1f},{my + ny * w:.1f}L{bx + ux * e:.1f},{by + uy * e:.1f}L{mx - nx * w:.1f},{my - ny * w:.1f}Z'
    for ch in s:
        for p in A_[ch]:
            q = [(X + p[i] * k, y + (p[i + 1] - 6) * k) for i in range(0, len(p), 2)]
            for (ax, ay), (bx, by) in zip(q, q[1:]):
                o += spike(ax, ay, bx, by, h * .115, .42)
                for _ in range(3): t = R.uniform(.1, .9); px, py = ax + (bx - ax) * t, ay + (by - ay) * t; an = R.uniform(0, 6.28); l = h * R.uniform(.10, .22); o += spike(px, py, px + math.cos(an) * l, py + math.sin(an) * l, h * .022, .1)
        X += (max(p[i] for p in A_[ch] for i in range(0, len(p), 2)) + 1.15) * k
    for sg in (-1, 1):  # rötter åt sidorna och ner
        for i in range(9): a = R.uniform(-.5, .9); l = h * R.uniform(.5, 1.3); px = mid + sg * W * .5; py = y - h * R.uniform(.05, .95); o += spike(px, py, px + sg * math.cos(a) * l, py + math.sin(a) * l, h * .035, .1)
    for i in range(14): px = mid + R.uniform(-.48, .48) * W; o += spike(px, y - h * .1, px + R.uniform(-.1, .1) * h, y + h * R.uniform(.2, .6), h * .025, .1)
    return path(o, c)
def drips(x0, x1, y, c, n=8, lo=8, hi=50, w=5, seed=1):
    R = random.Random(seed); return ''.join(rect(round(R.uniform(x0, x1), 1), y - w, round(w * R.uniform(.6, 1.3), 1), round(R.uniform(lo, hi), 1), c, w / 2) for _ in range(n))
def splat(x, y, r, c, seed=1, n=26):
    R = random.Random(seed); o = ''; m = 22; P = [(x + math.cos(i / m * 6.283) * r * (q := R.uniform(.45, .75) if i % 2 else R.uniform(.6, 1.15)), y + math.sin(i / m * 6.283) * r * q) for i in range(m)]
    d = f'M{(P[-1][0] + P[0][0]) / 2:.1f},{(P[-1][1] + P[0][1]) / 2:.1f}' + ''.join(f'Q{a:.1f},{b:.1f} {(a + P[(i + 1) % m][0]) / 2:.1f},{(b + P[(i + 1) % m][1]) / 2:.1f}' for i, (a, b) in enumerate(P)) + 'Z'; o = path(d, c)
    for _ in range(n): a = R.uniform(0, 6.28); d = r * R.uniform(.9, 2.1); o += circ(round(x + math.cos(a) * d, 1), round(y + math.sin(a) * d, 1), round(r * R.uniform(.02, .12), 1), c)
    return o
def blob(x, y, a, b, c, seed, m=9, rot=0):
    R = random.Random(seed); P = [(math.cos(i / m * 6.283) * a * R.uniform(.55, 1.25), math.sin(i / m * 6.283) * b * R.uniform(.55, 1.25)) for i in range(m)]
    d = f'M{(P[-1][0] + P[0][0]) / 2:.1f},{(P[-1][1] + P[0][1]) / 2:.1f}' + ''.join(f'Q{u:.1f},{v:.1f} {(u + P[(i + 1) % m][0]) / 2:.1f},{(v + P[(i + 1) % m][1]) / 2:.1f}' for i, (u, v) in enumerate(P)) + 'Z'; return g(path(d, c), round(x, 1), round(y, 1), rot)
def star(x, y, r, c, r2=.42, n=5, rot=-90, ex=''): return path('M' + 'L'.join(f'{x + math.cos(math.radians(rot + i * 180 / n)) * r * (r2 if i % 2 else 1):.1f},{y + math.sin(math.radians(rot + i * 180 / n)) * r * (r2 if i % 2 else 1):.1f}' for i in range(2 * n)) + 'Z', c, ex=ex)
def bolt(x, y, k, c, s=None, w=0): return g(path('M12,-50L-22,6L-3,6L-14,50L24,-12L4,-12Z', c, s, w), x, y, 0, k)
def checker(x, y, w, h, n, c, m=None):
    s = w / n; m = m or round(h / s); return path(''.join(f'M{x + i * s:.2f},{y + j * h / m:.2f}h{s:.2f}v{h / m:.2f}h{-s:.2f}Z' for i in range(n) for j in range(m) if (i + j) % 2), c)
def flames(x, y, w, h, c, n=7, seed=1):
    """Lågor som slår uppåt från y."""
    R = random.Random(seed); s = w / n; d = f'M{x},{y + 2}L{x},{y - h * .25:.1f}'
    for i in range(n): X = x + i * s; H = h * R.uniform(.62, 1); d += f'C{X + s * .05:.1f},{y - H * .55:.1f} {X + s * .50:.1f},{y - H * .60:.1f} {X + s * .30:.1f},{y - H:.1f}C{X + s * .85:.1f},{y - H * .72:.1f} {X + s * .95:.1f},{y - H * .45:.1f} {X + s * .74:.1f},{y - h * .22:.1f}C{X + s * .80:.1f},{y - h * .12:.1f} {X + s * .96:.1f},{y - h * .14:.1f} {X + s:.1f},{y - h * .25:.1f}'
    return path(d + f'L{x + w},{y + 2}Z', c)
def half(x, y, w, h, c, step=9, lo=.5, hi=4.2, up=True):  # rasterprickar som tonar ut
    o = ''; ny = int(h / step)
    for j in range(ny):
        t = j / max(ny - 1, 1); r = lo + (hi - lo) * (t if up else 1 - t)
        for i in range(int(w / step) + 1): o += f'M{x + (i + .5 * (j % 2)) * step - r:.1f},{y + j * step:.1f}a{r:.1f},{r:.1f} 0 1 0 {2 * r:.1f},0a{r:.1f},{r:.1f} 0 1 0 {-2 * r:.1f},0'
    return path(o, c)
def tape(x, y, w, h, r=0, c='#a9adb0', seed=1):
    R = random.Random(seed); n = 7; L = [(-w / 2 + R.uniform(0, 5), -h / 2 + h * i / n) for i in range(n + 1)]; Q = [(w / 2 - R.uniform(0, 5), h / 2 - h * i / n) for i in range(n + 1)]
    b = path('M' + 'L'.join(f'{a:.1f},{b:.1f}' for a, b in L + Q) + 'Z', c); l = path(''.join(f'M{-w / 2 + 6},{-h / 2 + h * i / 9:.1f}L{w / 2 - 6},{-h / 2 + h * i / 9 + R.uniform(-1, 1):.1f}' for i in range(1, 9)), 'none', '#ffffff', .7, 'opacity=".35"') + path(''.join(f'M{(a := R.uniform(-w / 2.3, w / 2.3)):.1f},{-h / 2}l{R.uniform(-9, 9):.1f},{h}' for _ in range(max(2, int(w / 60)))), 'none', '#5a5d60', 1.1, 'opacity=".55"'); return g(b + l, x, y, r)
def pin(x, y, k=1, r=0, c='#c9ccd0'): return g(path('M-46,4L30,4A10,10 0 1 0 30,-14L-38,-9', 'none', '#2a2a2c', 7.5) + path('M-46,4L30,4A10,10 0 1 0 30,-14L-38,-9', 'none', c, 4.6) + path('M-54,8C-60,-2 -56,-14 -40,-14L-32,-14L-32,8Z', c, '#2a2a2c', 1.6), x, y, r, k)
def stitch(x, y, w, h, c, r=4): return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" fill="none" stroke="{c}" stroke-width="1.6" stroke-dasharray="6 3.5"/>'
def barcode(x, y, w, h, c=INK, seed=3):
    R = random.Random(seed); o = ''; X = 0
    while X < w: b = R.choice([1.5, 2.5, 4, 5.5]); o += rect(round(x + X, 1), y, b, h, c); X += b + R.choice([1.5, 2.5, 4])
    return o
def wire(x0, x1, y, c, step=60, w=4): return path(f'M{x0},{y}' + ''.join(f'q{step / 4},{-8 if i % 2 else 8} {step / 2},0' for i in range(int((x1 - x0) / step * 2))), 'none', c, w) + ''.join(path(f'M{X - 11},{y - 13}L{X + 11},{y + 13}M{X + 11},{y - 13}L{X - 11},{y + 13}', 'none', c, w) for X in range(int(x0 + step / 2), int(x1), step))
def flake(x, y, r, c, w=4): return ''.join(g(path(f'M0,0L0,{-r}M0,{-r * .55}l{-r * .24},{-r * .24}M0,{-r * .55}l{r * .24},{-r * .24}M0,{-r * .8}l{-r * .14},{-r * .14}M0,{-r * .8}l{r * .14},{-r * .14}', 'none', c, w), x, y, a) for a in range(0, 360, 60))

# ---------------- figurer, ungefär 200 x 200 runt origo
def smoke(x, y, k, c, w=5): return g(path('M0,0C-14,-14 16,-24 2,-42C-14,-60 20,-70 6,-96', 'none', c, w) + path('M10,-30C0,-46 26,-52 16,-74', 'none', c, w * .7), x, y, 0, k)
def cig(L=90, line=INK, ember=ORNG): return rect(0, -7, L * .32, 14, '#d99a4a', 2, f'stroke="{line}" stroke-width="3"') + rect(L * .32, -7, L * .58, 14, '#f4efe2', 0, f'stroke="{line}" stroke-width="3"') + rect(L * .9, -7, L * .1, 14, ember, 2, f'stroke="{line}" stroke-width="3"') + circ(L * .1, -2, 1.6, line) + circ(L * .2, 3, 1.6, line)
def rat(fur='#8d8a86', hat=RED, line=INK, inner='#d98c8c', smk=BONE, logo=''):
    o = ''
    for s in (-1, 1): o += circ(s * 66, -48, 35, fur, f'stroke="{line}" stroke-width="7"') + circ(s * 67, -46, 21, inner)
    o += path('M-64,-30C-72,-88 72,-88 64,-30C62,14 40,46 24,70C14,84 -14,84 -24,70C-40,46 -62,14 -64,-30Z', fur, line, 7)
    o += path('M-40,16C-30,34 -20,48 -16,62M40,16C30,34 20,48 16,62', 'none', line, 3.5)
    for s in (-1, 1): o += ell(s * 27, -6, 20, 16, '#f6f0dc', f'stroke="{line}" stroke-width="5"') + circ(s * 24 + 4, 0, 6.5, line) + path(f'M{s * 27 - 21},-6A21,17 0 0 1 {s * 27 + 21},-6Z', '#6f6c69', line, 5) + path(f'M{s * 27 - 14},16q14,7 28,0', 'none', line, 3)
    o += rect(-13, 74, 12, 24, '#f2e6bd', 2, f'stroke="{line}" stroke-width="4"') + rect(1, 74, 12, 21, '#f2e6bd', 2, f'stroke="{line}" stroke-width="4"')
    o += ell(0, 56, 15, 11, inner, f'stroke="{line}" stroke-width="5"') + ell(-4, 52, 4, 2.6, '#ffe0e0')
    for s in (-1, 1): o += path(f'M{s * 26},56L{s * 88},42M{s * 27},63L{s * 92},64M{s * 24},69L{s * 84},84', 'none', line, 2.6)
    o += path('M-14,74C-26,78 -34,72 -36,64M14,74C24,80 30,78 36,70', 'none', line, 5) + g(cig(78, line), 26, 76, 12) + smoke(106, 86, .9, smk)
    o += path('M-66,-36C-74,-112 -30,-126 0,-126C30,-126 74,-112 66,-36Z', hat, line, 7) + path('M-40,-62L-34,-112M-14,-62L-12,-122M14,-62L12,-122M40,-62L34,-112', 'none', line, 3, 'opacity=".45"') + rect(-74, -62, 148, 34, hat, 10, f'stroke="{line}" stroke-width="7"')
    return o + (logo or rect(-24, -57, 48, 24, BONE, 3, f'stroke="{line}" stroke-width="3"') + fat('RÅTTA', 0, -38, 17, line))
def pigeon(line=INK, gold='#e0b13a'):
    o = path('M-26,84L-26,112M-26,112l-14,6M-26,112l2,9M-26,112l14,5M8,84L10,112M10,112l-14,6M10,112l2,9M10,112l14,5', 'none', '#d4646a', 7)
    o += path('M-118,46L-60,22L-50,66L-120,70Z', '#4d545e', line, 6)
    o += path('M-78,40C-60,-8 -20,-24 14,-28C10,-52 16,-86 48,-90C78,-92 92,-68 84,-44C80,-26 78,-8 74,14C66,64 24,92 -18,90C-52,88 -76,70 -78,40Z', '#8b95a3', line, 7)
    i = uid(); o += f'<clipPath id="{i}"><path d="M14,-34C10,-52 16,-86 48,-90C78,-92 92,-68 84,-44C80,-26 78,-8 74,14L20,2Z"/></clipPath><g clip-path="url(#{i})">' + rect(0, -34, 100, 16, '#3f8a63') + rect(0, -20, 100, 14, '#7a4c93') + rect(0, -8, 100, 10, '#3f8a63') + '</g>'
    o += path('M-92,44C-66,2 -26,-6 12,8C20,34 -6,62 -44,66C-64,66 -82,60 -92,44Z', '#a9b3bf', line, 6) + path('M-66,56C-58,36 -46,20 -36,8M-40,64C-32,44 -20,26 -10,12', 'none', '#343a44', 9)
    o += path('M82,-66L116,-56L82,-46Z', '#e3a23c', line, 5) + ell(80, -66, 8, 6, '#efe9dc', f'stroke="{line}" stroke-width="3"') + circ(58, -64, 12, ORNG, f'stroke="{line}" stroke-width="4"') + circ(61, -63, 5, line) + path('M44,-70L72,-62', 'none', line, 7)
    o += ''.join(ell(22 + 54 * t, 2 + 26 * math.sin(t * 3.14), 6.2, 4.8, 'none', f'stroke="{line}" stroke-width="7"') + ell(22 + 54 * t, 2 + 26 * math.sin(t * 3.14), 6.2, 4.8, 'none', f'stroke="{gold}" stroke-width="3.6"') for t in [i / 9 for i in range(10)]) + circ(50, 46, 16, gold, f'stroke="{line}" stroke-width="4"') + fat('D', 50, 55, 25, line)
    return o + path('M22,-80C26,-108 76,-112 82,-80L104,-76L102,-68L24,-72Z', RED, line, 6) + g(cig(46, line), 112, -53, 6, .8) + ''
def duva(c, k=1): return g(path('M-118,46L-60,22C-52,-6 -20,-24 14,-28C10,-52 16,-86 48,-90C66,-91 78,-83 84,-70L112,-58L86,-46C81,-28 78,-8 74,14C66,64 24,92 -18,90C-44,89 -62,80 -72,66L-120,70Z', c), 0, 0, 0, k)  # duvan i en enda färg
def can(a=TEAL, b=BONE, line=INK, t1='FOLKÖL', t2='3,5%', crushed=False):
    o = path('M-44,-84C-44,-96 44,-96 44,-84L52,-70L52,72L44,86C44,98 -44,98 -44,86L-52,72L-52,-70Z', '#c4c8cc', line, 7) + rect(-52, -68, 104, 138, a, 0, f'stroke="{line}" stroke-width="5"') + ell(0, -85, 42, 9, '#e6e9ec', f'stroke="{line}" stroke-width="4"') + ell(6, -86, 13, 3.6, '#74797e')
    return o + path('M-52,-30L52,-52L52,28L-52,50Z', b, line, 4) + g(fat(t1, 0, 14, 38, line, 92), 0, 0, -12) + fat(t2, 0, 66, 22, b) + rect(-44, -64, 9, 130, '#ffffff', 4, 'opacity=".35"')
def finger(glove=INK, cuff=RED, line=BONE, letters=''):
    o = rect(-46, 56, 92, 48, cuff, 8, f'stroke="{line}" stroke-width="6"') + rect(-46, -6, 90, 70, glove, 22, f'stroke="{line}" stroke-width="6"') + rect(-22, -112, 26, 130, glove, 13, f'stroke="{line}" stroke-width="6"')
    for i, x in enumerate((-49, 5, 31)): o += rect(x, -30, 25, 56, glove, 12, f'stroke="{line}" stroke-width="6"')
    return o + path('M-46,20C-70,10 -72,40 -52,52C-30,62 0,52 12,42C22,32 10,22 -4,28L-34,34', glove, line, 6)
def fist(skin='#d9a27c', line=INK, w='SLASK', side=1):
    o = path('M-84,30L-84,-14C-84,-30 84,-34 84,-14L84,40C84,74 50,86 0,86C-50,86 -84,70 -84,30Z', skin, line, 7)
    for i in range(4): o += rect(-84 + i * 42, -52, 42, 84, skin, 17, f'stroke="{line}" stroke-width="7"') + fat(w[i], -63 + i * 42, 2, 40, line) + path(f'M{-74 + i * 42},16q11,6 22,0', 'none', line, 3)
    return o + path('M-92,34C-98,58 -60,74 -30,66L26,58C42,54 40,32 24,34L-34,38C-54,38 -78,18 -92,34Z', skin, line, 7) + path('M12,40L28,40L28,52L14,53Z', '#f0d0b8', line, 3)
def cloud(c='#9aa7b5', line=INK, hail='#eef3f5'):
    o = ''.join(circ(x, y, r, hail, f'stroke="{line}" stroke-width="5"') + path(f'M{x - 8},{y - 40}l3,16M{x + 8},{y - 44}l2,18', 'none', line, 3.5) for x, y, r in ((-62, 92, 11), (-24, 112, 14), (18, 90, 10), (56, 110, 13)))
    o += path('M-92,34C-124,30 -122,-18 -86,-18C-92,-64 -34,-78 -16,-46C2,-84 68,-72 62,-26C104,-32 116,24 82,34Z', c, line, 7) + path('M-52,-22L-20,-10M50,-22L18,-10', 'none', line, 7) + circ(-30, -1, 6, line) + circ(28, -1, 6, line)
    return o + path('M-26,28C-26,8 26,8 26,28L18,34L-18,34Z', line) + rect(-14, 15, 8, 9, '#fff') + rect(-3, 14, 8, 9, '#fff') + rect(8, 15, 7, 8, '#fff')
def grin(lip=RED, line=INK, teeth='#efe4bd', gold='#e0b13a'):
    o = path('M-110,-18C-70,-66 -24,-54 0,-40C24,-54 70,-66 110,-18C78,54 28,66 0,66C-28,66 -78,54 -110,-18Z', lip, line, 7); i = uid(); m = 'M-90,-14C-50,-34 50,-34 90,-14C62,34 24,42 0,42C-24,42 -62,34 -90,-14Z'
    t = rect(-100, -40, 200, 90, teeth) + ''.join(path(f'M{x},-40L{x * .9},50', 'none', line, 4) for x in range(-84, 90, 21)) + path('M-90,4C-40,14 40,14 90,4', 'none', line, 5) + path('M21,-40L42,-40L40,9L20,10Z', gold, line, 4) + path('M-63,11L-42,13L-40,44L-56,44Z', line)
    return o + f'<clipPath id="{i}"><path d="{m}"/></clipPath><g clip-path="url(#{i})">{t}</g>' + path(m, 'none', line, 6) + path('M-70,-34C-50,-46 -30,-42 -18,-36', 'none', '#fff', 5, 'opacity=".5"')
def lift(line=BONE, no=RED):
    o = path('M-110,-74L110,-94', 'none', line, 6) + path('M0,-84L0,-30M-44,-30L44,-30M-44,-30L-50,44L50,44L44,-30M-50,20L50,20M-50,32L50,32M-24,-30L-26,44M24,-30L26,44M-50,44L-50,66L-20,66M50,44L50,66L80,66', 'none', line, 7) + rect(-10, -96, 20, 18, line, 4)
    return o + (circ(0, 0, 106, 'none', f'stroke="{no}" stroke-width="17"') + path('M-74,-74L74,74', 'none', no, 17) if no else '')
def plow(c=ORNG, line=INK):
    o = rect(-62, -92, 124, 92, c, 12, f'stroke="{line}" stroke-width="7"') + path('M-50,-78L50,-78L54,-36L-54,-36Z', SKY, line, 5) + path('M-30,-76L-44,-38M6,-76L-10,-38', 'none', '#fff', 5, 'opacity=".6"') + rect(-22, -112, 44, 18, MUST, 6, f'stroke="{line}" stroke-width="6"')
    for s in (-1, 1): o += circ(s * 44, -16, 12, '#fff3b8', f'stroke="{line}" stroke-width="5"') + path(f'M{s * 66},-66l{s * 26},0l0,30l{s * -22},0', 'none', line, 7)
    o += path('M-116,2L108,-16L118,54L-108,74Z', '#e6d9b2', line, 7) + ''.join(path(f'M{-96 + i * 44},1l22,-2l-14,72l-22,2Z', RED) for i in range(5)) + path('M-116,2L108,-16L118,54L-108,74Z', 'none', line, 7)
    return o + ''.join(circ(x, y, r, '#f4f6f6', f'stroke="{line}" stroke-width="4"') for x, y, r in ((-124, 78, 20), (-92, 88, 24), (-54, 86, 18), (120, 62, 20), (88, 76, 22), (52, 82, 15)))
def ashtray(line=INK):
    o = g(cig(84, line), -16, -8, -34) + smoke(58, -58, .8, line, 6) + g(rect(0, -7, 30, 14, '#d99a4a', 2, f'stroke="{line}" stroke-width="3"') + rect(30, -7, 14, 14, '#efe8d8', 0, f'stroke="{line}" stroke-width="3"'), -46, 0, -70) + g(rect(0, -7, 28, 14, '#d99a4a', 2, f'stroke="{line}" stroke-width="3"') + rect(28, -7, 9, 14, '#777', 0, f'stroke="{line}" stroke-width="3"'), -70, 6, -110)
    return o + path('M-104,4C-104,-18 104,-18 104,4L84,48C80,62 -80,62 -84,48Z', TEAL, line, 7) + path('M-104,4C-104,26 104,26 104,4', 'none', line, 6) + fat('FIMP', 0, 50, 30, BONE)
def buried(line=INK, glove=RED, snow='#f1f4f4'):
    o = path('M-26,60L-24,2C-46,-6 -58,-30 -44,-38C-34,-42 -26,-28 -20,-24C-30,-60 -24,-86 -12,-84C-2,-84 -4,-60 0,-48C2,-74 10,-98 22,-92C32,-88 22,-62 22,-46C32,-66 44,-80 52,-70C60,-60 42,-38 38,-22C36,-8 32,0 26,6L28,60Z', glove, line, 7) + rect(-32, 8, 66, 24, BONE, 7, f'stroke="{line}" stroke-width="6"')
    return o + path('M-120,84C-104,44 -64,52 -40,44C-14,34 28,36 50,48C78,46 106,52 120,84Z', snow, line, 7) + path('M-84,66q12,-8 24,-2M36,62q14,-6 26,2', 'none', line, 4)
