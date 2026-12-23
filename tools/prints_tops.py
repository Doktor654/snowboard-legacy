"""Tröjornas och jackornas tryck. map = hela plagget 1600 x 1800 mm, a = skarpt tryck fram, b = bak (origo i mitten).
Fram: mitt x 360, syns 130-590. Bak: mitt x 1085, syns 830-1340. Ärmar: utsidan runt x 320 (vänster, spegelvänd) och 990.
Tyget är ihopdraget på bredden: 1,5 mm på kartan är 1 mm på kroppen. Allt som ska vara runt ritas därför genom W15 eller slv."""
import os
import numpy as np
from PIL import Image
from prints_art import *
MW, MH = 1600, 1800
SLUSH, MUD, ICE, SILV = '#a5cdd2', '#75644d', '#bfe0e6', '#b4b9bc'
MAP, A, B = {}, {}, {}   # A/B: (mitt x, mitt y, bredd, höjd, skala, bredd mot rätt proportion, svg). rects() ger rutorna till looks.gd.
XS = 1.5

# ---------------- hjälp
def front(s): return clip(rect(0, 0, 720, 1000, INK), s)
def back(s): return clip(rect(720, 0, 720, 1000, INK), s)
def slv(l, r=None, top=28):
    """Ärmar: egna koordinater med x 0 = utsidan (syns -55..55), y 0 = axeln, 560 = muddens kant. Börjar vid axelsömmen om inte top anges."""
    return clip(rect(0, 1030 + top, 600, 800, INK), g(l, 320, 1030, 0, -XS, 1)) + clip(rect(660, 1030 + top, 700, 800, INK), g(l if r is None else r, 990, 1030, 0, XS, 1))
def W15(s): return g(s, 0, 0, 0, XS, 1)   # x 0-480 fram, 480-960 bak; mitt 240 och 723
def at(s, x, y, r=0, k=1): return g(g(s, 0, 0, r, k), x, y, 0, XS, 1)
def hoop(y, h, c): return rect(-340, y, 680, h, c)
def along(s, x=0, y=290, r=90): return g(s, x, y, r)
def letters(s, size, w=None): return f'<text x="0" y="0" font-family="Impact" font-size="{size}" text-anchor="middle"' + (f' textLength="{w}" lengthAdjust="spacingAndGlyphs"' if w else '') + f'>{s}</text>'
def filled(s, size, w, c, inside, st=None, sw=0):
    """Text med ett mönster inuti bokstäverna."""
    return (fat(s, 0, 0, size, st, w, st, sw) if st else '') + fat(s, 0, 0, size, c, w) + clip(letters(s, size, w), inside)
def drip(x, y, w, l, c): return path(f'M{x - w * .9:.1f},{y}C{x - w * .5:.1f},{y + l * .1:.1f} {x - w * .42:.1f},{y + l * .3:.1f} {x - w * .40:.1f},{y + l * .75:.1f}C{x - w * .62:.1f},{y + l:.1f} {x + w * .62:.1f},{y + l:.1f} {x + w * .40:.1f},{y + l * .75:.1f}C{x + w * .42:.1f},{y + l * .3:.1f} {x + w * .5:.1f},{y + l * .1:.1f} {x + w * .9:.1f},{y}Z', c)
def pour(x0, x1, y, lo, hi, step, seed, top=0):
    """Något som runnit ner: kant med dropp, som sökväg."""
    R = random.Random(seed); d = f'M{x0},{top}L{x0},{y}'; X = x0; n = round((x1 - x0) / step); s = (x1 - x0) / n
    for i in range(n):
        l = R.uniform(lo, hi) if i % 2 == 0 else R.uniform(lo * .3, lo); w = s * R.uniform(.42, .55); a = (s - w) / 2
        d += f'q{a * .8:.1f},0 {a:.1f},{a:.1f}l0,{l:.1f}a{w / 2:.1f},{w / 2:.1f} 0 0 0 {w:.1f},0l0,{-l:.1f}q{a * .2:.1f},{-a:.1f} {a:.1f},{-a:.1f}'
    return d + f'L{x1},{top}Z'
def patchy(s, w, h, c, edge, r=8, thread=None): return rect(-w / 2, -h / 2, w, h, c, r, f'stroke="{edge}" stroke-width="7"') + stitch(-w / 2 + 8, -h / 2 + 8, w - 16, h - 16, thread or edge, r) + s
def rocker(s, r, th, size, c, edge, tx, span=62, up=True, sp=2):
    """Böjt tygmärke med text."""
    a = math.radians(span); X, Y = r * math.sin(a), r * math.cos(a) * (-1 if up else 1); d = f'M{-X:.1f},{Y:.1f}A{r},{r} 0 0 {1 if up else 0} {X:.1f},{Y:.1f}'
    return path(d, 'none', edge, th + 13, 'style="stroke-linecap:butt"') + path(d, 'none', c, th, 'style="stroke-linecap:butt"') + arc(s, r - size * .36 if up else r + size * .36, size, tx, 0, 0, up, sp=sp)
def warpf(i, scale, freq, blur=0, seed=4): return f'<filter id="{i}" x="-5%" y="-5%" width="110%" height="110%"><feTurbulence type="fractalNoise" baseFrequency="{freq}" numOctaves="3" seed="{seed}" result="n"/><feDisplacementMap in="SourceGraphic" in2="n" scale="{scale}" xChannelSelector="R" yChannelSelector="G"/>' + (f'<feGaussianBlur stdDeviation="{blur}"/>' if blur else '') + '</filter>'
def scatter(x0, y0, x1, y1, n, gap, seed, no=()):
    R = random.Random(seed); P = []
    for _ in range(n * 40):
        x, y = R.uniform(x0, x1), R.uniform(y0, y1)
        if any(a < x < c and b < y < d for a, b, c, d in no) or any((x - u) ** 2 + (y - v) ** 2 < gap * gap for u, v in P): continue
        P.append((x, y))
        if len(P) >= n: break
    return P
def paw(x, y, r, k, c): return g(ell(0, 4, 11, 9, c) + ''.join(g(ell(0, -19, 4, 8, c), 0, 2, a) for a in (-48, -17, 17, 48)), x, y, r, k)

def spikes(s, x, y, h, c, seed=1, roots=True):
    """Svartmetall som går att läsa: raka stammar med spetsar, rötter bara utåt."""
    R = random.Random(seed); k = h / 6; W = tw(s) * k; X = x - W / 2; o = ''; core = ''
    def thorn(ax, ay, bx, by, w): L = math.hypot(bx - ax, by - ay) or 1; nx, ny = -(by - ay) / L * w, (bx - ax) / L * w; return f'M{ax + nx:.1f},{ay + ny:.1f}L{bx:.1f},{by:.1f}L{ax - nx:.1f},{ay - ny:.1f}Z'
    for ch in s:
        for p in A_[ch]:
            q = [(X + p[i] * k, y + (p[i + 1] - 6) * k) for i in range(0, len(p), 2)]; core += 'M' + 'L'.join(f'{a:.1f},{b:.1f}' for a, b in q)
            for (ax, ay), (bx, by) in ((q[1], q[0]), (q[-2], q[-1])): L = math.hypot(bx - ax, by - ay) or 1; o += thorn(bx, by, bx + (bx - ax) / L * h * .26, by + (by - ay) / L * h * .26, h * .068)
            for (ax, ay), (bx, by) in zip(q, q[1:]):
                L = math.hypot(bx - ax, by - ay) or 1
                for t in (.3, .7): sg = R.choice((-1, 1)); px, py = ax + (bx - ax) * t, ay + (by - ay) * t; o += thorn(px, py, px - (by - ay) / L * sg * h * .13 + (bx - ax) / L * h * .06, py + (bx - ax) / L * sg * h * .13 + (by - ay) / L * h * .06, h * .035)
        X += (max(p[i] for p in A_[ch] for i in range(0, len(p), 2)) + 1.15) * k
    if roots:
        for sg in (-1, 1):
            for i in range(7): a = -.7 + i * .24; px = x + sg * (W / 2 + h * .06); py = y - h * (.95 - i * .15); l = h * R.uniform(.45, .95); o += thorn(px, py, px + sg * math.cos(a) * l, py + math.sin(a) * l, h * .035)
    return path(core, 'none', c, h * .135, 'style="stroke-linejoin:miter;stroke-linecap:butt"') + path(o, c)

# ================ T-SHIRTS
# SLASK: smält logga full av smutsig snö, stövelavtryck på ryggen, stänk från fållen
def boot(c):
    sole = '<path d="M-60,-196C-24,-226 44,-216 62,-170C80,-120 66,-60 48,-14C40,10 38,26 42,46L-46,46C-44,16 -58,-20 -70,-66C-82,-116 -86,-172 -60,-196Z"/><path d="M-46,66L44,66C54,120 48,196 0,200C-50,200 -58,124 -46,66Z"/>'
    lugs = ''.join(path(f'M-100,{y}L0,{y - 24}L100,{y}L100,{y + 20}L0,{y - 4}L-100,{y + 20}Z', c) for y in range(-180, 60, 31)) + ''.join(rect(-90, y, 180, 17, c) for y in range(76, 190, 29))
    return clip(sole, lugs) + path('M-60,-196C-24,-226 44,-216 62,-170C80,-120 66,-60 48,-14C40,10 38,26 42,46L-46,46C-44,16 -58,-20 -70,-66C-82,-116 -86,-172 -60,-196ZM-46,66L44,66C54,120 48,196 0,200C-50,200 -58,124 -46,66Z', 'none', c, 9)
def splash(seed): R = random.Random(seed); return ''.join(blob(x, 880 - R.uniform(0, 40), R.uniform(40, 84), R.uniform(24, 90), c, seed + i, 11) for i, (x, c) in enumerate((R.uniform(0, 1440), R.choice([MUD, '#8f7e65', '#5f5140'])) for _ in range(46))) + W15(''.join(splat(R.uniform(14, 946), R.uniform(690, 830), R.uniform(9, 22), R.choice([MUD, '#8f7e65']), seed + i, 12) for i in range(20)))
MAP['t_slask'] = splash(3) + slv(hoop(186, 60, INK))
A['t_slask'] = (360, 455, 400, 300, 0.8, 1, g(g(''.join(drip(x, 28, w, l, INK) for x, w, l in ((-168, 13, 74), (-112, 9, 42), (-61, 14, 98), (10, 10, 60), (62, 8, 34), (112, 14, 84), (166, 9, 52))) + g(filled('SLASK', 200, 380, SLUSH, rect(-240, -220, 480, 90, '#eef4f2') + ''.join(path(f'M-240,{y}' + ''.join(f'q20,{-13 if i % 2 else 13} 40,0' for i in range(12)) + 'V80H-240Z', c) for y, c in ((-128, SLUSH), (-52, '#86a3a4'), (-26, MUD))), INK, 15), 0, 34), 0, 0, -3), 0, 10, f='rough') + tag('SLIPPERY SINCE 2003', 30, 134, 23, INK, 5, 3))
B['t_slask'] = (1085, 535, 420, 450, 0.95, 0.8, g(fat('WET SOCKS', 0, -84, 150, INK, 404) + fat('CLUB', 0, 218, 150, INK, 404), f='grunge') + g(g(boot('#6b4423'), 0, 0, 83, .98), 0, 6, 0, 1, 1.06, 'rough'))
# HAGEL: argt moln, hela tröjan hagelskur
def hails(P, seed):
    R = random.Random(seed); o = ''
    for x, y in P: r = R.choice([4, 5, 6, 8, 11, 15]); o += path(f'M{x + r * 1.5:.0f},{y - r * 2.6:.0f}l{r * 1.1:.0f},{-r * 2.9:.0f}M{x + r * .4:.0f},{y - r * 2.4:.0f}l{r * .8:.0f},{-r * 2.1:.0f}', 'none', '#6d7780', max(2, r * .28)) + circ(f'{x:.0f}', f'{y:.0f}', r, '#e6ecec') + path(f'M{x - r * .2:.1f},{y + r:.1f}A{r},{r} 0 0 0 {x + r:.1f},{y - r * .1:.1f}A{r * 1.4:.1f},{r * 1.4:.1f} 0 0 1 {x - r * .2:.1f},{y + r:.1f}Z', '#94a7b0')
    return o
MAP['t_hagel'] = W15(hails(scatter(0, 120, 960, 880, 150, 40, 5, ((84, 318, 398, 632), (560, 330, 890, 724))), 2)) + slv(hails(scatter(-200, -20, 230, 260, 46, 36, 9), 7), hails(scatter(-200, -20, 230, 260, 46, 36, 12), 8), 0)
A['t_hagel'] = (360, 470, 410, 380, 0.8, 1, bolt(-120, 88, 1.15, MUST, INK, 5) + bolt(126, 80, 1.0, MUST, INK, 5) + g(cloud('#8fa0ae', '#101012'), 4, -40, 0, 1.72) + '')
B['t_hagel'] = (1085, 530, 400, 400, 1, 0.82, g(fat('SKY FULL', 0, -58, 132, BONE, 380) + fat('OF SHIT', 0, 90, 168, MUST, 380), f='grunge') + ''.join(ell(x, y, r * 1.2, r, '#e6ecec', f'stroke="{INK}" stroke-width="6"') + path(f'M{x - r * .5:.1f},{y + r * .62:.1f}Q{x + r * .9:.1f},{y + r * .7:.1f} {x + r * .86:.1f},{y - r * .3:.1f}Q{x + r * .5:.1f},{y + r * .4:.1f} {x - r * .5:.1f},{y + r * .62:.1f}Z', '#94a7b0') + path(f'M{x + r * 1.1:.0f},{y - r * 1.5:.0f}l{r * .5:.0f},{-r * 1.1:.0f}M{x + r * .3:.0f},{y - r * 1.6:.0f}l{r * .4:.0f},{-r * .8:.0f}', 'none', '#e6ecec', 5) for x, y, r in ((-118, -108, 24), (150, -50, 19), (26, 28, 30), (-160, 86, 17))) + tag('HAGEL VÄDERTJÄNST', 0, 142, 24, '#94a7b0', 4.6, 4))
# RÅTTA: jätteråtta, svansen går runt sidan
def bitten(s, holes): i = uid(); return f'<mask id="{i}" maskUnits="userSpaceOnUse" x="-900" y="-900" width="1800" height="1800"><rect x="-900" y="-900" width="1800" height="1800" fill="#fff"/>' + ''.join(circ(x, y, r, '#000') for x, y, r in holes) + f'</mask><g mask="url(#{i})">{s}</g>'
tail = 'M313,792C373,842 427,828 480,806S573,752 640,790S780,850 836,790S842,684 800,690S764,744 800,752'
MAP['t_ratta'] = W15(path(tail, 'none', INK, 30) + path(tail, 'none', '#d98c8c', 18) + path(tail, 'none', '#b56a6c', 18, 'style="stroke-linecap:butt" stroke-dasharray="4 15"')) + slv(''.join(paw(-44 + 40 * (i % 2) + i * 5, 50 + i * 32, 170, .95, INK) for i in range(6))) + W15(''.join(paw(655 + i * 34, 262 + 26 * (i % 2), 80, .8, INK) for i in range(5)))
A['t_ratta'] = (364, 490, 384, 440, 0.86, 1, g(rat('#b8b0a2', TEAL, '#141313', smk=BONE), -10, 14, -4, 1.68))
B['t_ratta'] = (1085, 505, 410, 350, 0.98, 0.82, g(bitten(fat('LOCAL', 0, -6, 178, BONE, 390) + fat('PEST', 0, 142, 178, BONE, 390), [(198, -150, 26), (176, -138, 18), (204, -118, 20), (-196, 140, 30), (-168, 150, 17), (-200, 104, 17), (62, 148, 15), (82, 150, 13)]), f='grunge') + rect(-152, 150, 304, 24, INK) + mono('PLEASE DO NOT FEED', 0, 168, 21, MUST))
# FIMP: ärmarna är cigaretter, askkopp fram, alla brutna löften bak
butt = hoop(0, 74, '#d39545') + ''.join(ell(R_.uniform(-280, 280), R_.uniform(4, 70), 5, 2.6, '#b27728') for R_ in [random.Random(4)] for _ in range(110)) + hoop(74, 5, '#c9a227') + hoop(84, 3, '#c9a227') + hoop(87, 92, '#f3eee1') + g(hoop(176, 12, '#2f2b29') + hoop(186, 18, ORNG) + hoop(202, 60, '#8d8883') + ''.join(blob(random.Random(i).uniform(-280, 280), random.Random(i + 9).uniform(204, 240), 16, 8, ['#c9c5be', '#5b5754', ORNG][i % 3], i) for i in range(44)), f='rough')
def burn(x, y, r, s): return blob(x, y, r * 2.1, r * 1.4, '#b98352', s, 13) + blob(x, y, r * 1.6, r * 1.1, '#4a2f22', s, 13) + blob(x, y, r * 1.1, r * .7, '#171313', s, 13)
MAP['t_fimp'] = slv(butt) + ''.join(burn(*q) for q in ((196, 690, 13, 1), (520, 742, 17, 5), (560, 660, 8, 7), (930, 742, 15, 9), (1244, 770, 10, 12), (170, 300, 9, 15)))
A['t_fimp'] = (360, 490, 400, 400, 0.9, 0.9, g(fat('RÖKPAUS', 0, -74, 118, INK, 384), f='grunge') + g(ashtray(), 0, 72, 0, 1.6, 1.45) + fat('15 MIN (45)', 0, 194, 36, RED, 190))
days = ['MÅNDAG', 'TISDAG', 'ONSDAG', 'TORSDAG', 'FREDAG']
B['t_fimp'] = (1085, 540, 400, 460, 0.95, 0.86, g(rect(-196, -224, 392, 78, INK) + fat('JAG SLUTAR PÅ', 0, -160, 52, '#e8b5b6', 360), f='rough') + ''.join(tag(d, -180, -84 + i * 54, 36, INK, 7.5, i + 2, an='start') + path(f'M-192,{-98 + i * 54}L{40 + (i * 37) % 60},{-108 + i * 54}', 'none', RED, 9) for i, d in enumerate(days)) + tag('ALDRIG', -176, 206, 54, RED, 12, 5, an='start') + path('M-190,150C-120,112 60,120 72,170C78,222 -60,230 -150,220C-206,212 -206,170 -176,152', 'none', RED, 6) + g(cig(120), 124, 96, -78, 1.35) + smoke(160, -66, .8, INK, 8))
# FAN VAD KALLT: så stort det går, istappar, minusgrader
def icicles(x0, x1, y, seed, lo, hi, c=ICE, e=INK, n=None):
    R = random.Random(seed); X = x0; o = ''
    while X < x1: w = R.uniform(9, 24); l = R.uniform(lo, hi) * (w / 24 + .3); o += path(f'M{X:.0f},{y}C{X + w * .2:.0f},{y + l * .4:.0f} {X + w * .4:.0f},{y + l * .7:.0f} {X + w / 2:.0f},{y + l:.0f}C{X + w * .6:.0f},{y + l * .7:.0f} {X + w * .8:.0f},{y + l * .4:.0f} {X + w:.0f},{y}Z', c, e, 3.4) + path(f'M{X + w * .36:.0f},{y + 5}l{w * .10:.0f},{l * .45:.0f}', 'none', '#ffffff', 2.4); X += w * R.uniform(.9, 1.5)
    return o
def thermo(c): return rect(-19, -196, 38, 320, '#ffffff', 19, f'stroke="{INK}" stroke-width="8"') + circ(0, 140, 42, c, f'stroke="{INK}" stroke-width="8"') + rect(-9, 74, 18, 60, c) + rect(-9, 66, 18, 40, c, 9) + circ(-13, 128, 8, '#ffffff') + ''.join(path(f'M28,{-170 + i * 27}h{26 if i % 3 == 0 else 14}', 'none', INK, 6) for i in range(10))
MAP['t_fan'] = W15(half(0, 610, 960, 270, '#5f9fb4', 14, .3, 7.8)) + slv(hoop(150, 30, '#5f9fb4') + icicles(-290, 290, 178, 4, 20, 46))
A['t_fan'] = (360, 500, 430, 430, 0.95, 0.76, g(fat('FAN', 0, -56, 184, INK, 414), f='rough') + g(fat('VAD', 0, 58, 128, INK, 414), f='rough') + icicles(-200, 182, 178, 11, 16, 44) + fat('KALLT', 0, 186, 156, '#5f9fb4', 408, INK, 11) + ''.join(path(f'M{x},{y}q{w * .25},-15 {w * .5},-11q{w * .3},-3 {w * .5},11q-{w * .16},13 -{w * .3},5q-{w * .2},11 -{w * .38},3q-{w * .2},8 -{w * .32},-8Z', '#ffffff', INK, 4) for x, y, w in ((-116, 62, 72), (96, 62, 92))))
B['t_fan'] = (1085, 530, 400, 430, 0.95, 0.86, g(thermo(RED), -148, 6, 0, 1.02) + tag('-27', 66, -66, 120, INK, 26, 5, jit=.1) + tag('KÄNNS SOM', 64, -8, 30, INK, 6.6, 3) + g(fat('SKIT', 62, 176, 190, RED, 256), f='grunge'))
# BÄRS: matchtröja med ölsponsor
def crest(k=1): return g(path('M-46,-52H46V4C46,40 16,56 0,66C-16,56 -46,40 -46,4Z', BONE, INK, 6) + path('M-46,-52H0V66C-16,56 -46,40 -46,4Z', RED) + path('M-46,-52H46V4C46,40 16,56 0,66C-16,56 -46,40 -46,4Z', 'none', INK, 6) + g(can('#1f5a3d', BONE, t1='BÄRS', t2='03'), 0, -2, 8, .44), 0, 0, 0, k)
GRN = '#1d4a30'
def shirt(x0): return ''.join(rect(x0 + i * 120 - 30, 0, 60, 1000, GRN) + rect(x0 + i * 120 - 38, 0, 6, 1000, MUST) + rect(x0 + i * 120 + 32, 0, 6, 1000, MUST) for i in range(7))
MAP['t_bars'] = front(shirt(0)) + back(shirt(720)) + rect(0, 806, 1440, 70, BONE) + rect(0, 794, 1440, 7, MUST) + slv(rect(-320, -20, 640, 400, BONE) + hoop(120, 26, '#2d6a45') + hoop(152, 10, MUST) + hoop(168, 60, '#2d6a45'))
A['t_bars'] = (360, 470, 410, 360, 1, 0.8, g(crest(), 128, -104, 0, 1.2, 1) + fat('03', -118, -82, 92, BONE, None, INK, 10) + g(rect(-198, -8, 396, 138, BONE, 0, f'stroke="{INK}" stroke-width="7"') + fat('BÄRS', 0, 116, 132, RED, 360), 0, 10, 0) + fat('SLÄCKER TÖRSTEN', 0, 174, 34, BONE, 340, INK, 9))
B['t_bars'] = (1085, 530, 410, 440, 0.98, 0.82, arc('TÖRSTIG', 470, 72, BONE, 0, 318, True, INK, 12, 8) + g(fat('03', 12, 176, 320, INK, 316) + fat('03', 0, 166, 320, BONE, 316, RED, 26), 0, 0) + ''.join(rect(-160, y, 320, 5, '#2d6a45', 0, 'opacity=".55"') for y in ()) + fat('3,5 %  VOL', 0, 212, 34, MUST, 200, INK, 8))
# GNAG: batikspiral, bitihop
def spiral(cx, cy, cols, n, tw_, rmax=760, turn=0):
    o = ''
    for i in range(n):
        P = []
        for s in (0, 1):
            q = [(cx + math.cos(a) * r, cy + math.sin(a) * r) for r in range(0, rmax, 24) for a in [turn + (i + s * 1.06) / n * 6.2832 + tw_ * math.log(1 + r / 60) + .10 * math.sin(r / 31 + i * 2 + s)]]; P += q if s == 0 else q[::-1]
        o += path('M' + 'L'.join(f'{a:.0f},{b:.0f}' for a, b in P) + 'Z', cols[i % len(cols)])
    return o
dye = [PURP, PINK, MUST, '#efe0b4', TEAL, '#3b2a63']
MAP['t_gnag'] = warpf('dye', 46, .022, 2.2) + warpf('dye2', 30, .05, 5, 9) + front(W15(g(rect(-60, 0, 640, 1000, PURP) + spiral(240, 470, dye, 18, 1.75), f='dye'))) + back(W15(g(rect(420, 0, 640, 1000, PURP) + spiral(723, 520, dye, 18, 1.75), f='dye'))) + slv(g(rect(-400, -100, 800, 500, PURP) + ''.join(path(f'M-400,{y}Q-200,{y - 50} 0,{y + 14}T400,{y - 10}V{y + 32}Q200,{y - 10} 0,{y + 46}T-400,{y + 32}Z', dye[(i * 5 + 1) % 6]) for i, y in enumerate(range(-60, 300, 30))), f='dye'))
A['t_gnag'] = (360, 480, 410, 270, 0.8, 1, g(grin(RED), 0, 0, -3, 1.72))
B['t_gnag'] = (1085, 520, 430, 400, 0.97, 0.8, g(fat('BIT', 0, -14, 190, BONE, 300, INK, 24) + fat('IHOP', 0, 158, 190, BONE, 390, INK, 24), 0, 6, -3) + g(tag('GNAG', 0, 0, 40, MUST, 9, 3, st=INK, sw=14), 150, -140, 12, .9))

# ================ HOODTRÖJOR
# SLASK: snöslask hälld över axlarna, loggan nerför båda ärmarna
MAP['h_slask'] = W15(path(pour(-20, 500, 318, 50, 180, 37, 5, 60), SLUSH, INK, 6)) + slv(path(pour(-240, 240, 20, 16, 54, 36, 8, -60), SLUSH, INK, 6) + along(g(fat('SLASK', 0, 46, 122, SLUSH, 400), f='grunge'), 0, 326), top=-40)
A['h_slask'] = (360, 570, 260, 90, 1, 0.9, g(fat('SLASK', 0, 36, 92, BONE, 230), f='grunge'))
B['h_slask'] = (1085, 560, 430, 500, 1, 0.75, g(fat('SLASK', 0, 0, 270, SLUSH, 420), 0, 34, 0, 1, 1.16) + ''.join(drip(x, y, w, l, SLUSH) for x, y, w, l in ((-176, 26, 20, 150), (-104, 28, 15, 86), (-74, 28, 19, 200), (-38, 28, 13, 60), (22, 28, 17, 120), (98, 26, 20, 176), (154, 28, 13, 70), (196, 28, 17, 206))) + ''.join(ell(x, y, 6, 24, '#ffffff', 'opacity=".75"') for x, y in ((-182, -168), (-98, -160), (8, -20), (92, -164), (150, -156))))
# GNAG: två halvor som bitit ihop, tandraden är sömmen
def leo(x0, y0, x1, y1, seed): return ''.join(g(path('M-15,4C-20,-12 -4,-18 4,-15M12,-11C22,-2 18,12 8,14M-4,16C-10,16 -14,12 -15,9', 'none', INK, 9) + ell(0, 0, 8, 7, '#a8701f'), x, y, (x * 7 + y * 3) % 360, .9 + (x * 13 % 7) / 14) for x, y in scatter(x0, y0, x1, y1, 260, 46, seed))
def zipteeth(cx, y0, y1):
    o = rect(cx - 50, y0, 100, y1 - y0, '#b9435a') + path(f'M{cx - 50},{y0}V{y1}M{cx + 50},{y0}V{y1}', 'none', INK, 7) + rect(cx - 34, y0, 68, y1 - y0, INK)
    for i, y in enumerate(range(y0, y1, 34)): o += path(f'M{cx - 40},{y + 2}h30q10,0 9,14q0,14 -9,14h-30q-7,-14 0,-28Z', '#e0b13a' if i % 9 == 4 else '#efe4bd', INK, 4.5) + path(f'M{cx + 40},{y + 15}h-30q-10,0 -9,14q0,14 9,14h30q7,-14 0,-28Z', '#efe4bd', INK, 4.5)
    return o
bars_ = lambda x, y0, w, y1: rect(x, y0, w, y1 - y0, '#1d1c1f') + ''.join(rect(x, y, w, 17, BONE) for y in range(y0 + 10, y1, 52))
MAP['h_gnag'] = bars_(0, 0, 360, 960) + bars_(1085, 0, 520, 960) + rect(360, 0, 720, 960, MUST) + W15(leo(240, 60, 720, 900, 3)) + g(zipteeth(0, 180, 900), 360, 0, 0, 1.36, 1) + g(zipteeth(0, 180, 900), 1085, 0, 0, 1.36, 1) + slv(rect(-340, -40, 680, 700, '#1d1c1f') + ''.join(hoop(y, 17, BONE) for y in range(10, 600, 52)), rect(-340, -40, 680, 700, MUST) + leo(-230, -30, 230, 600, 8))
A['h_gnag'] = (360, 500, 430, 150, 0.93, 0.83, fat('GN', -138, 60, 140, RED, 124, INK, 18) + fat('AG', 138, 60, 140, '#1d1c1f', 124, BONE, 18))
B['h_gnag'] = (1085, 530, 440, 400, 0.95, 0.8, fat('GN', -142, 16, 218, '#1d1c1f', 138, BONE, 20) + fat('AG', 142, 16, 218, RED, 138, INK, 20) + g(rect(-72, -46, 144, 92, BONE, 4, f'stroke="{INK}" stroke-width="8"') + fat('HALV', 0, 34, 84, INK, 124), -138, 120, -5) + g(rect(-72, -46, 144, 92, MUST, 4, f'stroke="{INK}" stroke-width="8"') + fat('FULL', 0, 34, 84, INK, 128), 138, 120, 4))
# HAGEL: collegetröja för dåligt väder
def felt(s, r, size, y, sp=4): return arc(s, r, size, INK, 0, y, True, INK, size * .30, sp) + arc(s, r, size, RED, 0, y, True, RED, size * .19, sp) + arc(s, r, size, BONE, 0, y, True, sp=sp)
MAP['h_hagel'] = rect(0, 400, 1440, 172, '#1f2a44') + ''.join(rect(0, y, 1440, 12, BONE) for y in (386, 574)) + slv(rect(-340, -60, 680, 720, BONE) + hoop(180, 26, '#1f2a44') + hoop(216, 26, RED) + hoop(252, 26, '#1f2a44') + hoop(470, 100, '#1f2a44') + hoop(482, 12, BONE) + fat('03', 0, 420, 122, RED, None, '#1f2a44', 13))
A['h_hagel'] = (360, 488, 500, 250, 0.84, 0.78, felt('HAGEL', 470, 160, 512, 8))
B['h_hagel'] = (1085, 515, 420, 420, 0.8, 1, circ(0, 0, 204, INK) + circ(0, 0, 196, BONE) + circ(0, 0, 186, '#1f2a44') + circ(0, 0, 118, MUST, f'stroke="{BONE}" stroke-width="7"') + arc('DÅLIGT VÄDER', 134, 46, BONE, 0, 0, True, sp=5) + arc('LAG 03', 166, 46, BONE, 0, 0, False, sp=8) + star(-150, 30, 14, RED) + star(150, 30, 14, RED) + g(cloud('#e6ebee', INK, '#ffffff'), 0, -14, 0, .95))
# DUVSLAG: fjäderdräkt på ärmarna, tryckt guldkedja, duvskit på axlarna
def feathers(y0, y1):
    o = ''; cols = ['#6d7681', '#a3abb4', '#565e69', '#8d96a1']; n = 0
    for y in range(y1, y0 - 1, -46):
        n += 1; c = cols[n % 4] if y > y0 + 92 else ('#3f8a63' if n % 2 else '#7a4c93')
        o += ''.join(path(f'M{x - 35},{y - 30}V{y + 14}C{x - 35},{y + 62} {x + 35},{y + 62} {x + 35},{y + 14}V{y - 30}Z', c, '#2e333b', 5) + path(f'M{x},{y - 6}V{y + 36}', 'none', '#2e333b', 3.4) for x in range(-350 + 35 * (n % 2), 380, 70))
    return o
def poop(x, y, k, s): R = random.Random(s); return blob(x, y, 20 * k, 13 * k, '#f3f1e6', s, 11) + ''.join(drip(x + d * k, y + 2, 7 * k, l * k, '#f3f1e6') for d, l in ((-9, R.uniform(26, 60)), (3, R.uniform(50, 96)), (12, R.uniform(18, 40)))) + blob(x + 1, y - 1, 8 * k, 5 * k, '#4b4a3f', s + 3, 8) + ''.join(circ(x + R.uniform(-40, 40) * k, y + R.uniform(-26, 40) * k, R.uniform(1.5, 4.5) * k, '#f3f1e6') for _ in range(9))
MAP['h_duva'] = slv(feathers(20, 480)) + ''.join(at(poop(0, 0, k, sd), x, y) for x, y, k, sd in ((176, 282, 1.5, 1), (556, 300, 1.1, 4), (238, 610, .8, 9), (912, 330, 1.5, 12), (1266, 352, 1.2, 15), (1296, 640, .8, 22), (880, 700, .7, 18)))
def chain(P, k=1):  # länkar längs punkter
    o = ''
    for i, ((a, b), (c, d)) in enumerate(zip(P, P[1:])): r = math.degrees(math.atan2(d - b, c - a)); o += g(ell(0, 0, 17 * k, (11 if i % 2 else 7) * k, 'none', f'stroke="{INK}" stroke-width="{13 * k}"') + ell(0, 0, 17 * k, (11 if i % 2 else 7) * k, 'none', f'stroke="#e0b13a" stroke-width="{7.5 * k}"') + path(f'M{-9 * k},{-9 * k}h{12 * k}', 'none', '#f8e29a', 2.6 * k), (a + c) / 2, (b + d) / 2, r)
    return o
U = [(-150 * math.cos(t) * (1 - .12 * math.sin(t)), -170 + 215 * math.sin(t)) for t in [i / 22 * math.pi for i in range(23)]]
A['h_duva'] = (360, 425, 400, 400, 0.8, 1, chain(U) + circ(0, 104, 66, INK) + circ(0, 104, 60, '#e0b13a') + circ(0, 104, 49, 'none', f'stroke="{INK}" stroke-width="4"') + ''.join(circ(54.5 * math.cos(a), 104 + 54.5 * math.sin(a), 3.4, '#f8e29a') for a in [i * .3927 for i in range(16)]) + fat('D', 0, 142, 98, INK) + path('M-40,72Q-30,56 -12,52', 'none', '#fff4c4', 6))
B['h_duva'] = (1085, 525, 384, 440, 0.87, 1, g(pigeon(), -18, -62, 0, 1.36) + fat('SKITER PÅ', 0, 137, 66, BONE, 330, INK, 14) + fat('ALLT', 0, 212, 74, RED, 230, INK, 14))
# KNUCKLE: knogar och schackrutor
def rays(r, c, n=22): return path('M' + 'L'.join(f'{math.cos(i / n * 3.14159) * r * (1 if i % 2 else .74) * (1.18 if i % 4 == 1 else 1):.1f},{math.sin(i / n * 3.14159) * r * .82 * (1 if i % 2 else .74):.1f}' for i in range(2 * n)) + 'Z', c)
MAP['h_knuckle'] = slv(rect(-340, -60, 680, 640, BONE) + checker(-240, -40, 480, 600, 12, INK, 15) + hoop(500, 100, '#6d2430')) + rect(0, 790, 1440, 80, BONE) + checker(0, 790, 1440, 80, 24, INK, 2)
A['h_knuckle'] = (360, 470, 400, 260, 0.93, 0.83, g(fat('KNUCKLE', 0, 12, 120, BONE, 380, INK, 16), 0, 0, -4) + tag('FALLER JU ÄNDÅ', 6, 70, 30, MUST, 7, 4, st=INK, sw=9))
B['h_knuckle'] = (1085, 520, 440, 420, 0.8, 0.92, rays(206, MUST) + rays(158, '#e8d08a') + g(fist(w='KNUC'), -104, -20, 5, 1.12) + g(g(fist(w='    '), 0, 0, 0, -1, 1) + ''.join(fat(c, -63 + i * 42, 2, 40, INK) for i, c in enumerate('KLES')), 104, -20, -5, 1.12) + g(fat('SLÅSS MED BACKEN', 0, 0, 74, BONE, 424, INK, 15), 0, 178, -2))
# HELVETE: blekmedel och svartmetall. Hel vete, fullkorn.
def bleach(P, seed):
    """Klorin som slungats på: fläckar i klungor med stänk åt ett håll."""
    R = random.Random(seed); B_ = []; D = []
    for x, y, r in P:
        a = R.uniform(0, 6.283); B_ += [(x + R.uniform(-.75, .75) * r, y + R.uniform(-.6, .6) * r, r * R.uniform(.34, .72), R.randrange(999)) for _ in range(5)]
        for _ in range(24): t = r * R.uniform(1, 3.1); b = a + R.gauss(0, .42); D.append((x + math.cos(b) * t, y + math.sin(b) * t, r * R.uniform(.025, .12), math.degrees(b)))
    return g(''.join(g(''.join(blob(x, y, r * d + m, r * d + m, c, sd, 11) for x, y, r, sd in B_) + ''.join(g(ell(0, 0, r * 2.1 * d + m * .5, r * d + m * .5, c), x, y, b) for x, y, r, b in D)) for d, m, c in ((1.04, 5, '#6a4f2c'), (1, 0, '#c4935c'), (.74, -2, '#ead4ac'))).replace('rx="-', 'rx="0" data-n="-').replace('ry="-', 'ry="0" data-m="-'), f='blx')
def wheat(x, y, k, r, c): return g(''.join(path(f'M0,{-i * 17}C{sg * 6},{-i * 17 - 16} {sg * 22},{-i * 17 - 18} {sg * 26},{-i * 17 - 40}C{sg * 8},{-i * 17 - 34} {sg * 2},{-i * 17 - 22} 0,{-i * 17}ZM{sg * 24},{-i * 17 - 36}l{sg * 13},-26l{sg * -8},24Z', c) for i in range(8) for sg in (-1, 1)) + path('M-3,70L0,-170L3,70Z', c), x, y, r, k)
MAP['h_helvete'] = warpf('blx', 34, .024, .7, 6) + W15(bleach([(90, 340, 50), (400, 350, 34), (150, 690, 76), (360, 760, 50), (470, 620, 60), (610, 800, 52), (900, 400, 34), (920, 700, 56), (800, 830, 40), (20, 500, 34)], 5)) + slv(bleach([(-70, 120, 50), (60, 330, 78), (-60, 520, 60), (130, 60, 30)], 11), bleach([(50, 70, 58), (-70, 260, 48), (40, 470, 84), (-120, 400, 26)], 17))
A['h_helvete'] = (360, 450, 440, 190, 0.93, 0.8, spikes('HELVETE', 0, 26, 64, BONE, 12))
B['h_helvete'] = (1085, 530, 440, 440, 0.95, 0.8, spikes('HEL', 0, -58, 124, BONE, 4) + spikes('VETE', 0, 112, 118, BONE, 9, False) + fat('100% FULLKORN', 0, 206, 46, '#ead4ac', 250) + wheat(-140, 188, .42, -90, '#ead4ac') + wheat(140, 188, .42, 90, '#ead4ac'))

# ================ JACKOR
OLV, OLD = '#3a3f22', '#2a2d1a'
# Slasks armé: råttkompaniet
def chev(y, c, e): return path(f'M-78,{y + 44}L0,{y}L78,{y + 44}V{y + 70}L0,{y + 26}L-78,{y + 70}Z', c, e, 5)
MAP['j_army'] = rect(0, 60, 1440, 232, '#4a5029') + path('M0,292H1440', 'none', '#c9b873', 2.4, 'stroke-dasharray="7 4"') + g(fat('03', 0, 0, 120, BONE, 150), 212, 690, 0, 1, None, 'grunge') + at(patchy(g(can(TEAL, BONE), -46, 0, -10, .44) + fat('BÄRS', 26, -2, 38, BONE) + fat('VAKT', 26, 34, 38, MUST), 170, 104, RED, INK, 6, BONE), 205, 452, -5, .72) + slv(
    g(circ(0, 0, 74, INK) + circ(0, 0, 66, MUST) + g(finger(INK, RED, BONE), 0, 2, 0, .46) + stitch(-56, -56, 112, 112, INK, 56), 0, 116, 0, .8) + g(chev(0, MUST, INK) + chev(36, MUST, INK) + chev(72, MUST, INK), 0, 196, 0, .72) + rect(-66, 330, 132, 104, OLV, 36) + stitch(-59, 337, 118, 90, '#c9b873', 30),
    along(g(fat('SLASK 03', 0, 34, 88, BONE, 260), f='grunge'), 0, 186) + rect(-66, 330, 132, 104, OLV, 36) + stitch(-59, 337, 118, 90, '#c9b873', 30))
A['j_army'] = (466, 362, 170, 60, 0.8, 1, patchy(fat('SNORVALP', 0, 15, 42, BONE, 134), 160, 50, INK, '#8d8a4a', 3, '#8d8a4a'))
B['j_army'] = (1085, 525, 440, 440, 0.77, 1, circ(0, 6, 140, INK) + circ(0, 6, 133, RED) + circ(0, 6, 122, '#d8ccaa') + stitch(-126, -120, 252, 252, INK, 126) + g(rat('#8a857b', OLV, INK, smk='#6f6a60', logo=star(0, -45, 13, MUST)), -2, 20, 0, .98) + rocker('RÅTTKOMPANIET', 178, 54, 44, INK, MUST, BONE, 66, True, 3) + rocker('LOST SINCE 2003', 184, 54, 36, INK, MUST, BONE, 62, False, 3))
# Ingen lift: reflexremsor
def refl(x, y, w, h, v=False):
    st = 13; i = path(''.join(f'M{x + a - h},{y + h}l{h},{-h}' for a in range(0, int(w + h), st)) + ''.join(f'M{x + a - h},{y}l{h},{h}' for a in range(0, int(w + h), st)), 'none', '#8b9195', 1.6) if not v else path(''.join(f'M{x},{y + a}l{w},{-w}M{x},{y + a - w}l{w},{w}' for a in range(0, int(h + w), st)), 'none', '#8b9195', 1.6)
    e = 6; return rect(x - (e if v else 0), y - (0 if v else e), w + (2 * e if v else 0), h + (0 if v else 2 * e), RED) + clip(rect(x, y, w, h, INK), rect(x, y, w, h, '#c3c8cb') + i)
MAP['j_nolift'] = refl(126, 60, 62, 640, True) + refl(536, 60, 62, 640, True) + refl(790, 60, 62, 660, True) + refl(1318, 60, 62, 660, True) + refl(0, 690, 1440, 48) + slv(refl(-340, 96, 680, 36) + refl(-340, 440, 680, 44) + along(fat('NO LIFT', 0, 36, 92, '#c3c8cb', 250), 0, 286), refl(-340, 96, 680, 36) + refl(-340, 440, 680, 44) + along(fat('NO SHIT', 0, 36, 92, '#c3c8cb', 250), 0, 286))
A['j_nolift'] = (452, 470, 104, 104, 0.75, 1, g(lift('#c3c8cb'), 0, 0, 0, .43))
B['j_nolift'] = (1085, 498, 330, 370, 0.95, 1, g(lift('#d5d9db'), 0, -48, 0, 1.18) + fat('GÅ UPP SJÄLV', 0, 146, 62, '#d5d9db', 316) + fat('LATA JÄVEL', 0, 178, 26, RED, 170))
# Flanell
def tartan(x, y, w, h):
    o = ''; s = 150
    for i in range(int(w / s) + 1): X = x + i * s; o += rect(X, y, 62, h, '#1c1414', 0, 'opacity=".62"') + rect(X + 87, y, 8, h, '#e3b04a', 0, 'opacity=".9"') + rect(X + 112, y, 18, h, '#1c1414', 0, 'opacity=".45"') + rect(X + 28, y, 6, h, BONE, 0, 'opacity=".75"')
    for i in range(int(h / s) + 1): Y = y + i * s; o += rect(x, Y, w, 62, '#1c1414', 0, 'opacity=".62"') + rect(x, Y + 87, w, 8, '#e3b04a', 0, 'opacity=".9"') + rect(x, Y + 112, w, 18, '#1c1414', 0, 'opacity=".45"') + rect(x, Y + 28, w, 6, BONE, 0, 'opacity=".75"')
    return clip(rect(x, y, w, h, INK), o)
den = lambda w, h: rect(-w / 2, -h / 2, w, h, '#4c6079', 10) + path(''.join(f'M{-w / 2 + a},{-h / 2}l{-14},{h}' for a in range(8, int(w), 9)), 'none', '#63788f', 2.4) + stitch(-w / 2 + 7, -h / 2 + 7, w - 14, h - 14, MUST, 6)
MAP['j_flannel'] = W15(tartan(0, 60, 960, 840)) + slv(tartan(-360, -120, 720, 720) + g(den(124, 150), 0, 318, 4), top=-40) + at(den(130, 110) + tag('GNAG', 0, 14, 30, BONE, 7, 3) + pin(44, -50, .8, -40), 205, 680, -7, .9)
def pack(): return ''.join(g(cig(74), x, y, -90 + r) for x, y, r in ((-24, -8, -5), (4, -20, 2), (28, -4, 9))) + rect(-44, -16, 88, 90, BONE, 4, f'stroke="{INK}" stroke-width="5"') + path('M-44,-16H44V14L-44,34Z', RED, INK, 4) + fat('FIMP', 0, 64, 34, INK, 70)
A['j_flannel'] = (452, 372, 110, 150, 0.72, 1, clip(rect(-55, -75, 110, 119, INK), g(pack(), 0, 30, -4)))
B['j_flannel'] = (1085, 525, 430, 430, 0.78, 1, g(rect(-190, -190, 380, 380, '#1f5a3d', 14, f'stroke="{INK}" stroke-width="8"') + stitch(-176, -176, 352, 352, MUST, 8) + circ(0, -20, 122, MUST) + ''.join(path(f'M0,-20L{122 * math.cos(a):.0f},{-20 + 122 * math.sin(a):.0f}L{122 * math.cos(a + .2):.0f},{-20 + 122 * math.sin(a + .2):.0f}Z', '#e8c768') for a in [i * .3927 for i in range(16)]) + g(can(RED, BONE, t1='BÄRS', t2='3,5%'), -44, -14, -14, 1.02) + g(can('#2b3f6b', BONE, t1='BÄRS', t2='3,5%'), 48, -8, 13, 1.02) + arc('EN TILL?', 136, 60, BONE, 0, -2, True, INK, 11, 5) + g(rect(-150, -34, 300, 62, BONE, 4, f'stroke="{INK}" stroke-width="5"') + fat('GÅR HEM SEN', 0, 18, 50, INK, 270), 0, 142, -2), 0, 0, -3))
# Druvläsk 93
def zig(x0, x1, y, h, amp, step, c, e=None): 
    n = int((x1 - x0) / step) + 1; up = [(x0 + i * step, y + (amp if i % 2 else 0)) for i in range(n + 1)]; return path('M' + 'L'.join(f'{a},{b}' for a, b in up + [(a, b + h) for a, b in up[::-1]]) + 'Z', c, e, 6 if e else 0)
def confetti(x0, y0, x1, y1, n, seed, cols, no=()):
    o = ''
    for i, (x, y) in enumerate(scatter(x0, y0, x1, y1, n, 74, seed, no)): c = cols[i % len(cols)]; r = (i * 67) % 360; o += g([path('M-26,0q6,-16 13,0t13,0t13,0t13,0', 'none', c, 8), path('M-15,13L0,-15L16,12Z', 'none', c, 7), circ(0, 0, 9, c), path('M-14,-9L14,-9M-14,3L14,3', 'none', c, 7)][i % 4], x, y, r)
    return o
TL, PK, YL, PU = '#1fa39a', '#f0508c', '#f2c53d', '#5d4585'
MAP['j_grape'] = W15(rect(0, 60, 960, 330, TL) + confetti(14, 190, 950, 356, 46, 4, [PK, YL, '#1d1a3a']) + zig(-40, 1000, 372, 74, 62, 60, PK, '#1d1a3a') + zig(-40, 1000, 446, 34, 62, 60, YL, '#1d1a3a') + path('M0,650L480,590L960,650V960H0Z', '#1d1a3a') + path('M0,650L480,590L960,650', 'none', TL, 18) + confetti(10, 690, 950, 880, 40, 9, [TL, PK, YL, '#efe8ff'])) + slv(rect(-340, -60, 680, 270, PK) + confetti(-300, 0, 300, 170, 30, 3, ['#1d1a3a', YL, '#efe8ff']) + zig(-360, 360, 190, 60, 50, 60, YL, '#1d1a3a') + zig(-360, 360, 250, 180, 50, 60, TL, '#1d1a3a') + zig(-360, 360, 420, 40, 50, 60, PU, '#1d1a3a') + zig(-360, 360, 460, 200, 50, 60, '#1d1a3a'), rect(-340, -60, 680, 270, YL) + confetti(-300, 0, 300, 170, 30, 3, ['#1d1a3a', PK, TL]) + zig(-360, 360, 190, 60, 50, 60, PK, '#1d1a3a') + zig(-360, 360, 250, 180, 50, 60, PU, '#1d1a3a') + zig(-360, 360, 420, 40, 50, 60, TL, '#1d1a3a') + zig(-360, 360, 460, 200, 50, 60, '#1d1a3a'))
def retro(s, size, w): return fat(s, 14, 14, size, '#1d1a3a', w, '#1d1a3a', 20) + fat(s, 7, 7, size, TL, w, TL, 9) + fat(s, 0, 0, size, '#fff4e0', w, PK, 5)
A['j_grape'] = (452, 462, 120, 110, 0.68, 1, g(path('M-52,40L0,-48L52,40Z', YL, '#1d1a3a', 6) + fat('93', 0, 34, 50, '#1d1a3a')))
B['j_grape'] = (1085, 540, 430, 330, 0.82, 0.92, path('M-190,130L10,-160L206,130Z', YL, '#1d1a3a', 9) + circ(-132, -66, 56, PK, 'stroke="#1d1a3a" stroke-width="9"') + path(''.join(f'M{-186},{y}H-78' for y in ()), 'none') + g(retro('HAGEL', 172, 384), 0, 74, -5) + g(tag('FREESTYLE 93', 0, 0, 40, YL, 10, 5, st='#1d1a3a', sw=14, slant=.2), 10, 140, -5))
# Plogbil: varselväst
LIME = '#d6e02e'
def rband(x, y, w, h): return rect(x, y - 16, w, h + 32, LIME) + rect(x, y, w, h, '#c9cdcf') + path(''.join(f'M{x + a},{y}l{h},{h}M{x + a + h},{y}l{-h},{h}' for a in range(-50, int(w), 16)), 'none', '#a6abae', 1.6)
def vband(x, y, h, w): return rect(x - 14, y, w + 28, h, LIME) + rect(x, y, w, h, '#c9cdcf') + path(''.join(f'M{x},{y + a}l{w},{w}M{x + w},{y + a}l{-w},{w}' for a in range(0, int(h) - w, 16)), 'none', '#a6abae', 1.6)
haz = lambda x, y, w, h: clip(rect(x, y, w, h, INK), rect(x, y, w, h, MUST) + ''.join(path(f'M{X},{y + h}l{h},{-h}h34l{-h},{h}Z', INK) for X in range(int(x - h), int(x + w), 68)))
MAP['j_plog'] = rect(0, 60, 1440, 258, LIME) + vband(140, 60, 600, 62) + vband(520, 60, 600, 62) + rband(0, 640, 1440, 50) + W15(haz(0, 780, 960, 120)) + slv(rect(-340, -60, 680, 180, LIME) + rband(-340, 200, 680, 46) + rband(-340, 400, 680, 46) + haz(-340, 486, 680, 100), top=-40)
A['j_plog'] = (452, 470, 120, 90, 0.75, 1, g(rect(-54, -36, 108, 72, BONE, 6, f'stroke="{INK}" stroke-width="5"') + rect(-54, -36, 108, 22, '#2b4c86', 4) + fat('SNÖRÖJ', 0, -19, 17, BONE) + g(rat(hat=ORNG), -28, 14, 0, .19) + mono('NR 03', 20, 4, 15, INK) + mono('TRÖTT', 20, 24, 15, RED)))
B['j_plog'] = (1085, 480, 420, 360, 0.84, 0.95, g(plow(LIME), 0, -28, 0, 1.18) + g(rect(-204, 106, 408, 68, INK, 6) + fat('HÅLL AVSTÅND', 0, 164, 56, LIME, 346), 0, 0))
# Nerklottrad
def crown(c): return path('M-34,20L-40,-20L-18,2L0,-28L18,2L40,-20L34,20Z', 'none', c, 7)
def smiley(c): return circ(0, 0, 34, 'none', f'stroke="{c}" stroke-width="7"') + path('M-18,-14l10,10M-8,-14l-10,10M8,-14l10,10M18,-14l-10,10M-18,10q18,18 36,0', 'none', c, 6) + path('M4,17v12q6,6 12,0v-16', RED, c, 4)
def beer(c): return path('M-24,-24H18V34H-24ZM18,-10H34V20H18M-10,-10V22M4,-10V22', 'none', c, 6.5) + path('M-28,-24C-36,-44 -14,-50 -8,-40C0,-54 20,-48 18,-36C30,-34 26,-24 18,-24Z', 'none', c, 6)
def bubble(s, size, c, e, w=None): return fat(s, 0, 0, size, c, w, e, size * .13, font='Arial Black')
def tags(boxes, seed, items, sizes=(1, .8, .62, .46, .34)):
    """Packar klotter tätt utan överlapp. items: (funktion(färg), bredd, höjd). boxes: (x0, y0, x1, y1), stop: redan upptaget."""
    R = random.Random(seed); o = ''; cols = [INK] * 7 + [RED, '#2b4c9b', '#2b4c9b', PINK, '#2f7f4a', PURP]
    for (x0, y0, x1, y1), no in boxes:
        T = list(no); D = []
        for size in sizes:
            for _ in range(700):
                f, w, h = items[R.randrange(len(items))]; r = R.uniform(-22, 22); k = size * R.uniform(.9, 1.1); a = math.radians(abs(r)); W_, H_ = (w * math.cos(a) + h * math.sin(a)) * k / 2, (h * math.cos(a) + w * math.sin(a)) * k / 2; x, y = R.uniform(x0, x1), R.uniform(y0, y1)
                if any(abs(x - (p + q) / 2) < W_ + (q - p) / 2 and abs(y - (s + t) / 2) < H_ + (t - s) / 2 for p, s, q, t in T): continue
                if any(abs(x - u) + abs(y - v) < 190 and n == f for u, v, n in D): continue
                T.append((x - W_ * .94, y - H_ * .9, x + W_ * .94, y + H_ * .9)); D.append((x, y, f)); o += g(f(R.choice(cols)), round(x), round(y), round(r), round(k, 2))
    return o
def tg(s, h=44, w=8, **k): L = tw(s) * h / 6; sd = len(s) * 7 + ord(s[0]); return (lambda c: tag(s, 0, h / 2, h, c, w, sd, **k), L + w, h * 1.25 + w)
mark = [tg(*a) for a in (('SLASK', 50, 10), ('RÅTTA', 44), ('GNAG', 54, 11), ('FY FAN', 46, 9), ('FIMP', 46), ('SKIT', 56, 12), ('KORV', 44), ('BÄRS', 52, 10), ('HAGEL', 42), ('NEJ', 58, 12), ('ÅKA', 48), ('NO LIFT', 38), ('2003', 42), ('PUCKO', 42), ('MER ÖL', 40), ('SEND IT', 40, 7), ('DUVSLAG', 34, 7))] + [
        (crown, 84, 54), (smiley, 76, 76), (beer, 74, 86), (lambda c: star(0, 0, 36, 'none', ex=f'stroke="{c}" stroke-width="7" stroke-linejoin="round"'), 74, 74), (lambda c: bolt(0, 0, .8, 'none', c, 8), 46, 90), (lambda c: path('M-40,0H34M14,-20L36,0L14,20', 'none', c, 9), 88, 48), (lambda c: path('M0,0C4,-9 14,-4 9,5C2,16 -16,8 -13,-6C-9,-24 20,-24 25,-2C28,22 -4,34 -22,20', 'none', c, 7), 56, 60), (lambda c: g(cig(76, c, c), -38, 0) + smoke(42, -8, .5, c, 10), 96, 60), (lambda c: path('M-30,-26L30,26M30,-26L-30,26', 'none', c, 12), 74, 66), (lambda c: path('M0,26C-50,-8 -30,-40 0,-16C30,-40 50,-8 0,26Z', 'none', c, 8), 84, 64)]
MAP['j_tagged'] = W15(tags([((20, 170, 470, 880), [(262, 414, 342, 530)]), ((490, 300, 950, 890), [(566, 356, 880, 676)])], 6, mark)) + slv(tags([((-180, 0, 190, 600), [])], 8, mark, (.7, .6, .5, .4, .32)), tags([((-180, 0, 190, 600), [])], 13, mark, (.7, .6, .5, .4, .32)), 0)
A['j_tagged'] = (452, 470, 130, 110, 0.72, 1, g(rat('none', 'none', INK, 'none', smk=INK, logo=path('M-20,-46h40', 'none', INK, 6)), -8, 2, 6, .42))
B['j_tagged'] = (1085, 520, 430, 350, 0.86, 0.9, g(fat('FY', -86, 0, 178, INK, None, INK, 40, 'Arial Black') + fat('FAN', 14, 142, 170, INK, None, INK, 40, 'Arial Black') + fat('FY', -86, 0, 178, PINK, None, BONE, 15, 'Arial Black') + fat('FAN', 14, 142, 170, '#35a0a0', None, BONE, 15, 'Arial Black') + ''.join(drip(x, y, 9, l, INK) for x, y, l in ((-140, 158, 40), (-30, 160, 26), (110, 158, 46))) + ''.join(path(f'M{x},{y}q8,-14 24,-16', 'none', '#fff', 8) for x, y in ((-168, -108), (-60, -112), (-142, 36), (-8, 52), (104, 36))) + g(crown(INK), -128, -152, -14, .0) + star(118, -72, 58, MUST, ex=f'stroke="{INK}" stroke-width="10" stroke-linejoin="round"') + g(smiley(INK), 118, -70, 10, .62), 0, 0, -4, .92))

# ---------------- rena plagg: enfärgade med ett litet märke på vänster bröst
def small(x, y, w, h, svg, k=.90): return (x, y, w, h, k, 1, svg)
A['t_lslask'] = small(448, 400, 150, 60, fat('SLASK', 0, 20, 54, BONE, 136))
A['t_lfimp'] = small(448, 400, 130, 50, g(cig(110, INK, INK), -55, 0))
A['t_lgnag'] = small(448, 400, 120, 90, g(grin(RED), 0, 0, -3, .5))
A['h_lhagel'] = small(448, 410, 130, 110, flake(0, 0, 44, INK, 8))
A['h_lrat'] = small(448, 410, 120, 120, circ(0, 0, 54, BONE) + g(rat('#8a857b', RED, INK), -4, 6, 0, .36))
A['h_lduva'] = small(448, 410, 160, 60, fat('DUVSLAG', 0, 18, 48, BONE, 150))
A['h_lfan'] = small(448, 400, 140, 70, fat('FAN', 0, 24, 64, INK, 120))
A['j_lslask'] = small(452, 470, 130, 50, rect(-60, -22, 120, 44, RED, 3) + fat('SLASK', 0, 15, 38, BONE, 104))
A['j_lhagel'] = small(452, 470, 110, 110, flake(0, 0, 44, BONE, 8))
A['j_lgnag'] = small(452, 470, 130, 50, rect(-60, -22, 120, 44, INK, 3) + fat('GNAG', 0, 15, 38, MUST, 96))

# ---------------- rena huvtröjor med ett enda tydligt tryck, och några nästan enfärgade
A['h_brun'] = (360, 492, 290, 150, 1.06, 1, arc('SLASK', 420, 104, BONE, 0, 438, True, st=RED, sw=11, sp=5) + fat('SLIPPERY SINCE 2003', 0, 66, 22, MUST, 176))
A['h_vitratt'] = small(500, 400, 130, 50, fat('RÅTTA', 0, 17, 46, INK, 112))
B['h_vitratt'] = (1085, 525, 330, 380, 0.98, 1, g(rat('#8d8a86', RED, INK, smk='#a9a39a'), -8, -48, 0, 1.12) + fat('RÅTTA', 0, 178, 104, INK, 270))
A['h_svartduva'] = small(500, 400, 60, 60, circ(0, 0, 27, MUST) + fat('D', 0, 16, 42, INK))
B['h_svartduva'] = (1085, 530, 340, 380, 0.98, 1, circ(0, 34, 140, MUST) + g(pigeon(), 0, 34, 0, 1.12) + arc('DUVSLAG', 157, 54, BONE, 0, 34, True, sp=7))
A['h_folk'] = (360, 512, 310, 180, 0.98, 1, ell(0, 0, 150, 84, MUST) + ell(0, 0, 141, 76, BONE) + ell(0, 0, 131, 67, 'none', f'stroke="{RED}" stroke-width="3.5"') + fat('FOLKÖL', 0, 24, 76, RED, 222) + fat('3,5%', 0, 52, 24, INK))
A['h_rodfan'] = small(500, 400, 110, 56, fat('FAN', 0, 18, 48, BONE, 86))
B['h_rodfan'] = (1085, 520, 340, 360, 0.98, 1, flake(0, -48, 118, BONE, 15) + fat('FAN VAD KALLT', 0, 160, 76, BONE, 316))
A['h_lila'] = small(508, 404, 150, 100, g(grin(RED), 0, 0, -3, .60))
MAP['h_salvia'] = slv(along(fat('HAGEL', 0, 34, 88, BONE, 290), 0, 300) + flake(0, 84, 30, BONE, 6), '')
MAP['h_kol'] = slv(hoop(376, 28, BONE) + hoop(414, 28, ORNG))
A['h_kol'] = small(510, 400, 130, 50, rect(-60, -21, 120, 42, ORNG, 3) + fat('PLOGBIL', 0, 14, 36, INK, 104))
A['t_kladd'] = (360, 470, 310, 150, 1, 1, tag('KLADD', 0, 26, 72, INK, 14, 11, jit=.12) + path('M-140,56C-60,42 60,46 142,38', 'none', RED, 9))
MAP['j_block'] = rect(0, 625, 1440, 14, RED) + rect(0, 639, 1440, 361, '#ddd5c2')  # skarven ligger under ärmhålet, annars blir den taggig
B['j_block'] = (1085, 482, 310, 120, 1, 1, fat('HAGEL', 0, 40, 104, BONE, 280))

# ---------------- rena plagg som hör ihop med brädorna och mössorna
A['h_ben'] = small(500, 400, 110, 44, fat('HAGEL', 0, 14, 38, '#26324c', 96))
B['h_ben'] = (1085, 525, 300, 300, 0.98, 1, flake(0, 0, 138, '#26324c', 19))
A['h_tall'] = small(500, 400, 90, 60, g(duva(BONE, .32), 0, 0))
B['h_tall'] = (1085, 525, 330, 300, 0.98, 1, g(duva(BONE, 1.12), 0, -36) + fat('DUVSLAG', 0, 142, 62, BONE, 236))
A['h_rost'] = small(500, 400, 120, 60, ell(0, 0, 57, 26, BONE) + ell(0, 0, 52, 21.5, 'none', 'stroke="#8e2f1c" stroke-width="2.2"') + fat('FOLKÖL', 0, 10, 27, '#8e2f1c', 76))
MAP['j_halv'] = rect(0, 625, 1440, 14, BONE) + rect(0, 639, 1440, 361, '#26324c')
B['j_halv'] = (1085, 482, 310, 120, 1, 1, fat('HAGEL', 0, 40, 104, '#26324c', 280))
B['j_natt'] = (1085, 482, 310, 120, 1, 1, fat('GNAG', 0, 40, 104, '#54555b', 262))
A['t_marin'] = small(448, 400, 110, 50, rect(-50, -21, 100, 42, '#b8321f', 3) + fat('SLASK', 0, 14, 37, BONE, 82))
B['t_marin'] = (1085, 510, 330, 160, .85, 1, rect(-155, -68, 310, 136, '#b8321f', 8) + fat('SLASK', 0, 46, 124, BONE, 268))

def fold(im):
    """Tyget veckar sig mest i kanterna: ge de yttre bokstäverna mer plats och mitten lite mindre."""
    A = np.asarray(im).astype(np.float32); A[..., :3] *= A[..., 3:] / 255; w = A.shape[1]; x = np.linspace(-1, 1, w); s = np.clip((x * (1.15 - .15 * x * x) + 1) / 2 * (w - 1), 0, w - 1); i = s.astype(int); f = (s - i)[None, :, None]
    A = A[:, i] * (1 - f) + A[:, np.minimum(i + 1, w - 1)] * f; A[..., :3] /= np.maximum(A[..., 3:], 1) / 255; return Image.fromarray(A.clip(0, 255).round().astype(np.uint8), 'RGBA')
LOW = {'t_slask', 't_fimp', 't_ratta'}  # mjuka mönster klarar halv storlek
def jobs(out_dir):
    J = []
    for i, s in MAP.items(): k = 1 if i in LOW else 2; J.append((os.path.join(out_dir, i + '_map.png'), s, MW, MH, 1024 * k, 1152 * k, None))
    for n, D in (('a', A), ('b', B)):
        for i, (_, _, w, h, k, q, s) in D.items(): W_, H_ = w * k * XS * q, h * k; J.append((os.path.join(out_dir, f'{i}_{n}.png'), g(s, w / 2, h / 2), w, h, min(1024, round(W_ * 2)), min(1024, round(H_ * 2.6)), fold if W_ > 330 else None))
    return J
def rects():
    """Rutorna så som de ska stå i scripts/rider/looks.gd."""
    return {i: {n: 'Vector4(%.3f, %.3f, %.3f, %.3f)' % (D[i][0] / 1000, 1.8 - D[i][1] / 1000, D[i][2] * D[i][4] * XS * D[i][5] / 1000, D[i][3] * D[i][4] / 1000) for n, D in (('a', A), ('b', B)) if i in D} for i in {**MAP, **A, **B}}
