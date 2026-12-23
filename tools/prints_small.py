"""Byxor, vantar, huvudbonader och bågar. Mått i mm enligt Looks.MAP.
Byxor 1600 x 900: höger ben fram x 10-370 (mitt 190), vänster fram 410-780 (mitt 595), baksidor 820-1190 och 1220-1590. Benfickor ytterst y 100-300, knän y 420.
Huvud 580 x 580: x går runt och möts i pannan (0 = 580), nacke 290. Mössans kant y 215-275, kulle 390-580. Kepsens kulle 390-580, skärm x 220-380 y 0-130.
Vantar 320 x 220: vänster mitt 60, höger mitt 260, plan handrygg y 90-172, resten är fingrar och mudd.
Båge 540 x 70: runt linsen y 0-40 (upptill är ytan spegelvänd, se top), sidostycken x 0-85 y 16-63 (speglade på höger sida: ingen text där). Rem 300 x 50: syns x 12-95, 132-176 och 190-285.
Buff och huvor 580 x 400: x runt huvudet med pannan mitt i (290) och nacken i skarven, ögon y 202, näsa 232, mun 263, haka 300, hals och krage nedanför, hjässan drar ihop sig över y 80. Samma karta på alla plagg för ansiktet."""
import os
from prints_art import *
F = ('<defs>' + ''.join(f'<filter id="{i}" x="-5%" y="-5%" width="110%" height="110%"><feTurbulence type="fractalNoise" baseFrequency="{b}" numOctaves="3" seed="{s}" result="n"/><feDisplacementMap in="SourceGraphic" in2="n" scale="{k}" xChannelSelector="R" yChannelSelector="G"/></filter>' for i, b, s, k in (('sr', .11, 3, 1.8), ('sm', .06, 5, 3)))
     + '<filter id="sg" x="-5%" y="-5%" width="110%" height="110%"><feTurbulence type="fractalNoise" baseFrequency=".13" numOctaves="4" seed="21" result="g"/><feColorMatrix in="g" type="matrix" values="0 0 0 0 0  0 0 0 0 0  0 0 0 0 0  0 14 0 0 -4.6" result="m"/><feComposite in="SourceGraphic" in2="m" operator="in"/></filter>'
     + '<filter id="blr" x="-40%" y="-40%" width="180%" height="180%"><feGaussianBlur stdDeviation="22"/></filter><filter id="blm" x="-40%" y="-40%" width="180%" height="180%"><feGaussianBlur stdDeviation="5"/></filter></defs>')
def both(f, w=580): return f(0) + f(w)  # motiv över sömmen i pannan
def line(d, c, w, dash=None, op=1): return path(d, 'none', c, w, (f'stroke-dasharray="{dash}" ' if dash else '') + f'opacity="{op}"')

# ---------------- stickning: rutnät av maskor, N runt huvudet
K5 = {'A': '01110 10001 10001 11111 10001 10001 10001', 'B': '11110 10001 10001 11110 10001 10001 11110', 'E': '11111 10000 10000 11110 10000 10000 11111', 'F': '11111 10000 10000 11110 10000 10000 10000', 'H': '10001 10001 10001 11111 10001 10001 10001', 'I': '1 1 1 1 1 1 1', 'K': '10001 10010 10100 11000 10100 10010 10001', 'L': '10000 10000 10000 10000 10000 10000 11111',
      'N': '10001 11001 11101 10111 10011 10001 10001', 'R': '11110 10001 10001 11110 10100 10010 10001', 'S': '01111 10000 10000 01110 00001 00001 11110', 'T': '11111 00100 00100 00100 00100 00100 00100', 'V': '10001 10001 10001 10001 10001 01010 00100', ' ': '0 0 0 0 0 0 0', '!': '1 1 1 1 1 0 1'}
K5['Ä'] = K5['A']
CAN = ['..sssssss..', '.sssssssss.', 'aaaaaaaaaaa', 'aaaaaaaaaaa', 'bbrbrbbbbbb', 'bbbbbbbbbbb', 'bbrrrbrbbbb', 'bbrbrbrbbbb', 'bbrbrbrbbbb', 'bbrrrbrrrbb', 'bbbbbbbbbbb', 'aaaaaaaaaaa', '.sssssssss.', '..sssssss..']
FLK = ['.....b.....', '..b..b..b..', '.bb..b..bb.', '...b.b.b...', '....bbb....', 'bbbbb.bbbbb', '....bbb....', '...b.b.b...', '.bb..b..bb.', '..b..b..b..', '.....b.....']
def stamp(G, art, c, r, N=0):
    w = max(map(len, art))
    for j, row in enumerate(art):
        for i, ch in enumerate(row):
            if ch not in '. ': G[((c - w // 2 + i) % N if N else c - w // 2 + i, r + j)] = ch
def word(G, s, c, r, N, ch='b'):
    w = sum(len(K5[a].split()[0]) + 1 for a in s) - 1; X = c - w // 2
    for a in s:
        R = K5[a].split()
        for j, row in enumerate(R):
            for i, v in enumerate(row):
                if v == '1': G[((X + i) % N, r + j)] = ch
        if a == 'Ä': G[((X + 1) % N, r - 2)] = G[((X + 3) % N, r - 2)] = ch
        X += len(R[0]) + 1
def ring(G, N, r, pat, off=0):
    for i in range(N):
        ch = pat[(i + off) % len(pat)]
        if ch != '.': G[(i, r)] = ch
def knit(G, x, y, w, h, col):
    D = {}
    for (i, j), ch in G.items():
        X, Y, a = x + i * w, y + j * h, w * .48
        D[ch] = D.get(ch, '') + f'M{X:.2f},{Y:.2f}l{a:.2f},{h * .42:.2f}v{h * .96:.2f}l{-a:.2f},{-h * .42:.2f}zM{X + w:.2f},{Y:.2f}l{-a:.2f},{h * .42:.2f}v{h * .96:.2f}l{a:.2f},{-h * .42:.2f}z'
    return ''.join(path(d, col[c]) for c, d in D.items())
NK = 120; KW = 580 / NK

# ---------------- delar
def label(w, h, c, s, edge=BONE, sew=None):  # sydd lapp runt origo
    return rect(-w / 2 + 1.2, -h / 2 + 1.8, w, h, '#000000', 3, 'opacity=".35"') + rect(-w / 2, -h / 2, w, h, c, 3) + s + f'<rect x="{-w / 2 + h * .045}" y="{-h / 2 + h * .045}" width="{w - h * .09}" height="{h * .91}" rx="2" fill="none" stroke="{edge}" stroke-width="{max(1.1, h * .022)}" stroke-dasharray="{h * .085} {h * .05}"/>' + (sew or '')
def rag(w, h, seed, c):  # lapp med ojämna klippta kanter
    R = random.Random(seed); P = [(-w / 2 + w * i / 6 + R.uniform(-3, 3), -h / 2 + R.uniform(-5, 5)) for i in range(6)] + [(w / 2 + R.uniform(-5, 5), -h / 2 + h * i / 6) for i in range(6)] + [(w / 2 - w * i / 6, h / 2 + R.uniform(-5, 5)) for i in range(6)] + [(-w / 2 + R.uniform(-5, 5), h / 2 - h * i / 6) for i in range(6)]
    return 'M' + 'L'.join(f'{a:.1f},{b:.1f}' for a, b in P) + 'Z'
def sewn(w, h, seed, c, inner='', thread=BONE, n=None):  # klippt lapp med grova kaststygn
    d = rag(w, h, seed, c); R = random.Random(seed + 9); o = ''; n = n or int((w + h) / 11)
    for i in range(n):
        t = i / n * 2 * (w + h)
        if t < w: x, y, a = -w / 2 + t, -h / 2, 90
        elif t < w + h: x, y, a = w / 2, -h / 2 + t - w, 0
        elif t < 2 * w + h: x, y, a = w / 2 - (t - w - h), h / 2, 90
        else: x, y, a = -w / 2, h / 2 - (t - 2 * w - h), 0
        o += g(line(f'M-8,0L8,{R.uniform(-3, 3):.1f}', thread, 3), round(x, 1), round(y, 1), a + R.uniform(-14, 14))
    return path(d, '#000000', ex='opacity=".3" transform="translate(3 4)"') + clip(path(d, c), path(d, c) + inner) + o
def rip(w, h, seed, hole='#23252c', th='#dfe3e6', n=9):  # hål med trådar tvärs över
    R = random.Random(seed); m = 9; T = [(-w / 2 + w * i / m, -h / 2 * math.sin(math.pi * i / m) ** .6 * R.uniform(.7, 1.1)) for i in range(m + 1)]; U = [(w / 2 - w * i / m, h / 2 * math.sin(math.pi * i / m) ** .6 * R.uniform(.7, 1.1)) for i in range(1, m)]
    d = 'M' + 'L'.join(f'{a:.1f},{b:.1f}' for a, b in T + U) + 'Z'; o = path(d, hole, th, 5)
    o += clip(path(d, hole), ''.join(line(f'M{-w / 2},{(y := -h / 2 + h * (i + .7) / n):.1f}q{w / 4:.1f},{R.uniform(-3, 7):.1f} {w / 2:.1f},{R.uniform(0, 4):.1f}t{w / 2:.1f},{R.uniform(-3, 3):.1f}', th, R.uniform(1.6, 3.4)) for i in range(n) if R.random() < .8))
    return o + ''.join(line(f'M{(x := R.uniform(-w * .42, w * .42)):.1f},{h * .4 * (1 - abs(2 * x / w)):.1f}l{R.uniform(-5, 5):.1f},{R.uniform(8, 20):.1f}', th, 1.8) for _ in range(9))
def zipper(L, c='#17171a', m='#c3c7cb'): return rect(-L / 2, -9, L, 18, c, 3) + line(f'M{-L / 2 + 4},-6.5H{L / 2 - 4}M{-L / 2 + 4},6.5H{L / 2 - 4}', '#5b5750', 1.2, '5 3') + line(f'M{-L / 2 + 4},0H{L / 2 - 4}', m, 6, '2.6 1.8') + g(rect(-9, -5, 14, 10, m, 2, 'stroke="#2a2a2c" stroke-width="1.4"') + rect(3, -2.6, 20, 5.2, m, 2, 'stroke="#2a2a2c" stroke-width="1.4"') + circ(19, 0, 1.3, '#2a2a2c'), -L / 2 + 14, 0, 14)
def pin(x, y, k=1, r=0, c='#ccd0d4'):  # säkerhetsnål: fjäder till höger, hätta till vänster
    w = 'M-40,-9H32A9,9 0 1 1 25,5L-38,4'
    return g(line(w, '#161618', 8) + line(w, c, 4.4) + path('M-34,-15H-46C-58,-15 -60,10 -46,10H-34C-28,6 -28,-11 -34,-15Z', c, '#161618', 2.4) + line('M-49,-9V4', '#ffffff', 2.4, None, .7) + circ(32, 0, 2.6, '#161618'), x, y, r, k)
def buckle(c='#1b1a1c', m='#c3c7cb', L=92): return rect(-L / 2, -8, L, 16, c, 3, 'stroke="#000" stroke-width="1"') + line(f'M{-L / 2 + 4},-5H{L / 2 - 4}M{-L / 2 + 4},5H{L / 2 - 4}', '#d8d0bc', 1, '4 3') + rect(-15, -13, 26, 26, 'none', 4, f'stroke="{m}" stroke-width="4.5"') + line('M-15,0H12', m, 3.6) + ''.join(circ(x, 0, 2, m) for x in (22, 30, 38))
RAT_C = [('#2d3120', '#8b8156'), ('#8b8156', '#2d3120'), ('#6a4427', '#2d3120'), ('#3e4a2a', '#8b8156')]
def rathead(c, e):  # råtthuvud som kamouflagefläck, 200 brett
    o = path('M-58,-20C-108,-28 -106,-104 -58,-98C-34,-96 -30,-78 -30,-68C-12,-76 12,-76 30,-68C30,-80 36,-98 60,-98C106,-102 106,-28 58,-20C56,10 36,40 20,66C10,82 -10,82 -20,66C-38,38 -58,10 -58,-20Z', c)
    return o + path('M-74,-46C-82,-60 -74,-78 -62,-76C-52,-74 -50,-62 -52,-54ZM74,-46C82,-60 74,-78 62,-76C52,-74 50,-62 52,-54Z', e) + path('M-40,-18Q-24,-32 -10,-12Q-26,-4 -40,-18ZM40,-18Q24,-32 10,-12Q26,-4 40,-18ZM-9,60Q0,50 9,60Q0,72 -9,60Z', e)
def camo(w, h, k, seed, wrap=False):
    R = random.Random(seed); o = ''; H = []
    def put(s, x, y): return s(x, y) + ((s(x - w, y) if x > w - 130 * k else '') + (s(x + w, y) if x < 130 * k else '') if wrap else '')
    for i in range(int(w * h / (k * k * 9500))):  # vanliga fläckar
        x, y, a, b, sd, ro, c = R.uniform(0, w), R.uniform(0, h), R.uniform(45, 90) * k, R.uniform(18, 34) * k, R.randrange(9999), R.uniform(-28, 28), RAT_C[i % 4][0]; o += put(lambda X, Y: blob(X, Y, a, b, c, sd, 9, ro), x, y)
    nx, ny = max(2, round(w / (225 * k))), max(1, round(h / (205 * k)))
    for j in range(ny):  # råttorna ligger i glest rutnät så att de aldrig klumpar sig
        for i in range(nx):
            c, e = RAT_C[(i * 2 + j) % 4]; x = (i + .5 * (j % 2) + R.uniform(.35, .65)) * w / nx % w; y = (j + R.uniform(.4, .6)) * h / ny; r, q = R.uniform(-38, 38), k * R.uniform(.62, .84); o += put(lambda X, Y: g(rathead(c, e), round(X, 1), round(Y, 1), round(r), round(q, 3)), x, y)
    for i in range(int(w * h / (k * k * 26000))):  # några fläckar ovanpå gömmer råttorna
        x, y, a, b, sd, ro, c = R.uniform(0, w), R.uniform(0, h), R.uniform(30, 62) * k, R.uniform(12, 22) * k, R.randrange(9999), R.uniform(-28, 28), RAT_C[(i * 3) % 4][0]; o += put(lambda X, Y: blob(X, Y, a, b, c, sd, 9, ro), x, y)
    return g(o, 0, 0, 0, 1, None, 'sm' if k > .6 else 'sr')
def tartan(w, h, s, x0=0):
    o = ''
    for i in range(int(w / s) + 2):
        x = x0 + i * s; o += rect(x, 0, s * .30, h, '#141113', 0, 'opacity=".62"') + rect(x + s * .38, 0, s * .07, h, '#141113', 0, 'opacity=".62"') + rect(x + s * .62, 0, s * .035, h, '#e9dfc6', 0, 'opacity=".9"') + rect(x + s * .72, 0, s * .03, h, '#d3a22c', 0, 'opacity=".9"')
    for j in range(int(h / s) + 2):
        y = j * s; o += rect(0, y, w, s * .30, '#141113', 0, 'opacity=".62"') + rect(0, y + s * .38, w, s * .07, '#141113', 0, 'opacity=".62"') + rect(0, y + s * .62, w, s * .035, '#e9dfc6', 0, 'opacity=".9"') + rect(0, y + s * .72, w, s * .03, '#d3a22c', 0, 'opacity=".9"')
    return o
def leo(w, h, k, seed, a='#1d1512', b='#8a4f1c'):
    R = random.Random(seed); o = ''; P = []
    for _ in range(4000):
        x, y = R.uniform(0, w), R.uniform(0, h)
        if any((x - u) ** 2 + (y - v) ** 2 < (13.5 * k) ** 2 for u, v in P): continue
        P.append((x, y)); r = R.uniform(4, 5.6) * k; t = R.uniform(0, 360); o += g(blob(0, 0, r * .8, r * .7, b, R.randrange(999), 7) + ''.join(g(blob(r, 0, r * .34, r * .62, a, R.randrange(999), 7), 0, 0, q + R.uniform(-12, 12)) for q in (0, 78, 150, 236, 300)[:R.choice([4, 4, 5, 3])]), round(x, 1), round(y, 1), round(t))
    return o
def slime(x0, x1, y, c, lim, seed, s=13, lo=6, hi=22, up=1):  # rinnande kant från y, up = -1 rinner uppåt
    R = random.Random(seed); d = f'M{x0},{y - 60 * up}V{y}'; x = x0
    while x < x1: a, H = s * R.uniform(.7, 1.25), R.uniform(lo, hi) * up; d += f'c{a * .1:.1f},0 {a * .16:.1f},{H * .6:.1f} {a * .18:.1f},{H:.1f}q{a * .17:.1f},{a * .3 * up:.1f} {a * .34:.1f},0c0,{-H * .4:.1f} {a * .08:.1f},{-H:.1f} {a * .48:.1f},{-H:.1f}'; x += a
    return path(d + f'V{y - 60 * up}Z', c, lim, 2.2)
def brim(s): return clip(path('M214,84C224,-32 376,-32 386,84L382,138H218Z', INK), s)
def brimsew(c, n=4): return ''.join(line(f'M{226 + i * 2.5},{112 - i * 1.5}C{222 + i * 6},{-14 + i * 19} {378 - i * 6},{-14 + i * 19} {374 - i * 2.5},{112 - i * 1.5}', c, 1.1, '4 2.4', .75) for i in range(n))
def mesh(c, hole, x0=92, x1=488): return rect(x0, 385, x1 - x0, 195, c) + path(''.join(f'M{x0 + 3 + i * 6.2 + 3.1 * (j % 2):.1f},{y}a1.9,1.9 0 1 0 3.8,0a1.9,1.9 0 1 0 -3.8,0' for j, y in enumerate(range(392, 560, 5)) for i in range(int((x1 - x0) / 6.2) - 1)), hole)

# ---------------- byxor
def p_pins():
    red, thr = '#a8321f', '#e0b13a'
    o = ''.join(line(f'M{x},0V900', thr, 2.4, '9 5') for x in (22, 30, 760, 768, 832, 840, 1570, 1578)) + ''.join(line(f'M{x},0V900', thr, 1.8, '9 5', .8) for x in (150, 157, 632, 639))
    o += g(sewn(210, 190, 4, red, ''.join(line(f'M-120,{y}H120', '#7f2115', 3) for y in range(-90, 100, 14)), thr), 214, 430, -4)
    o += g(sewn(200, 180, 7, '#d9d0ba', checker(-110, -100, 220, 200, 8, '#1c1b1c') + g(rect(-78, -26, 156, 52, red) + tag('GNAG', 0, 18, 34, BONE, 7, 3), 0, 0, -7), red), 590, 436, 5)
    o += g(rip(120, 34, 3, '#141416', '#8d8a84', 5) + ''.join(pin(x, y, .62, r) for x, y, r in ((-34, 2, 96), (2, 0, 84), (36, 3, 92))), 226, 262, -14)  # reva som hålls ihop av nålar
    o += g(''.join(pin(0, i * 26, .74, (-5, 6, -2, 8)[i % 4], ['#c9ccd0', '#c9ccd0', '#d9a441'][i % 3]) for i in range(9)), 590, 118)
    o += g(sewn(126, 84, 12, '#17171a', fat('NO', -30, 26, 64, BONE, 40) + fat('LIFT', 26, 26, 64, red, 50), BONE), 975, 200, 3)
    o += g(rip(110, 30, 8, '#141416', '#8d8a84', 5) + pin(-20, 0, .6, 88) + pin(20, 2, .6, 97), 1010, 470, 8) + g(tag('TRASIG', 0, 0, 38, BONE, 8, 4), 1450, 218, -4) + g(tag('BUT MINE', 0, 0, 23, thr, 4.6, 6), 1450, 254, -4)
    return o + g(zipper(170), 190, 640, -12) + g(zipper(150), 600, 660, 9) + g(sewn(150, 130, 21, red, '', thr), 1404, 560, 6)
def p_painter():
    R = random.Random(12); dk, thr = '#96794d', '#e9dfc6'; C = [BONE, TEAL, RED, '#f2f0e8', MUST, SKY, '#d86f8d']
    kn = lambda x: path(f'M{x - 118},300L{x + 118},300L{x + 122},640L{x - 122},640Z', dk) + ''.join(line(f'M{x - 118 + i},{300 + i}L{x + 118 - i},{300 + i}L{x + 122 - i},{640 - i}L{x - 122 + i},{640 - i}Z', thr, 2.2, '8 5') for i in (6, 14)) + ''.join(circ(x + sx * 112, y, 5, '#b87333', 'stroke="#5a3413" stroke-width="1.6"') for sx in (-1, 1) for y in (308, 632))
    o = kn(190) + kn(595)
    sp = lambda x, y, r, c, s: splat(x, y, r, c, s, 34)
    o += sp(130, 210, 34, BONE, 1) + sp(262, 400, 40, TEAL, 5) + sp(120, 540, 30, RED, 9) + sp(560, 230, 38, RED, 4) + sp(640, 480, 46, '#f2f0e8', 8) + sp(520, 600, 27, MUST, 11) + sp(700, 330, 22, TEAL, 13) + sp(930, 470, 36, '#f2f0e8', 17) + sp(1060, 560, 30, RED, 19) + sp(1370, 420, 40, TEAL, 21) + sp(1460, 260, 26, MUST, 23) + sp(1330, 640, 28, BONE, 25)
    o += drips(100, 160, 222, BONE, 4, 30, 110, 9, 3) + drips(235, 290, 416, TEAL, 5, 40, 150, 9, 5) + drips(530, 590, 246, RED, 4, 40, 140, 9, 2) + drips(610, 672, 500, '#f2f0e8', 5, 30, 130, 9, 8) + drips(1345, 1395, 440, TEAL, 4, 30, 120, 9, 8)
    o += ''.join(circ(round(R.uniform(20, 1580)), round(R.uniform(60, 850)), round(R.uniform(1.5, 6), 1), R.choice(C)) for _ in range(210))
    hand = lambda c: blob(0, 0, 30, 34, c, 5, 10) + ''.join(g(rect(-8, -52, 15, 50, c, 7), x, y, r) for x, y, r in ((-22, -18, -16), (-7, -24, -5), (10, -24, 5), (25, -16, 16))) + g(rect(-8, -40, 15, 42, c, 7), 24, 10, 62)
    o += g(hand(BONE), 965, 222, -14, 1.2, None, 'sg') + g(hand(BONE), 1452, 226, 16, 1.2, None, 'sg')  # avtorkade händer där bak
    o += g(''.join(line(f'M{x},0c4,40 -6,80 2,{120 + 14 * i}', C[i % 3 + 1], 13) for i, x in enumerate((0, 18, 36, 54))), 640, 120, 12, 1, None, 'sg')
    loop = rect(-13, 0, 26, 132, '#c9b186', 4, 'stroke="#5f4a28" stroke-width="2.4"') + line('M-7,4V128M7,4V128', '#5f4a28', 1.6, '6 4') + rect(-24, -8, 48, 16, '#c9b186', 3, 'stroke="#5f4a28" stroke-width="2.4"') + circ(-15, 0, 4, '#b87333') + circ(15, 0, 4, '#b87333')
    o += g(loop + g(rect(-9, -30, 18, 170, '#8a5a2b', 7, 'stroke="#2b1a0c" stroke-width="3"') + path('M-38,-54H26C38,-54 40,-44 40,-34H-16L-34,-28L-46,-40Z', '#9da3a8', '#22242a', 3.5), 0, 34) + rect(-13, 74, 26, 50, '#c9b186', 0, 'stroke="#5f4a28" stroke-width="2.4"') + line('M-7,76V122M7,76V122', '#5f4a28', 1.6, '6 4'), 860, 270)
    return o + g(tag('KLADD', 0, 0, 40, '#23211f', 9.5, 5), 236, 360, -5, 1, None, 'sr') + g(label(94, 46, '#23211f', fat('KNUCKLE', 0, 3, 25, MUST, 78) + fat('PAINTS BADLY', 0, 15, 10, BONE, 74), MUST), 1450, 132, 3)
def p_denim():
    thr = '#c98a35'; fade = lambda x, y, a, b, op=.8: ell(x, y, a, b, '#c9d6e2', f'filter="url(#blr)" opacity="{op}"')
    o = fade(200, 250, 80, 170) + fade(590, 250, 80, 170) + fade(195, 470, 74, 90, .6) + fade(595, 470, 74, 90, .6) + fade(1010, 130, 84, 90, .6) + fade(1400, 130, 84, 90, .6) + fade(1010, 560, 60, 130, .4) + fade(1400, 560, 60, 130, .4)
    o += ''.join(g(line(f'M-70,0Q0,{8 + i * 3} 74,{-10 + i * 5}', '#dbe5ee', 5, None, .5), x, 128 + i * 23, r * (1 - i * .12), 1, None, 'blm') for x, r in ((215, 12), (575, -12)) for i in range(5))  # blekta veck
    o += ''.join(line(f'M{x},0V900', thr, 2.4, '9 5') for x in (356, 364, 424, 432, 1172, 1180, 1230, 1238))
    pock = lambda x: line(f'M{x - 74},10L{x + 74},10L{x + 70},128L{x},156L{x - 70},128Z', thr, 2.6, '9 5') + line(f'M{x - 66},17L{x + 66},17L{x + 62},122L{x},148L{x - 62},122Z', thr, 1.8, '9 5')
    o += pock(1000) + pock(1390) + circ(1400, 88, 36, 'none', 'stroke="#dfe8ef" stroke-width="7" opacity=".85" filter="url(#sg)"') + circ(1400, 88, 27, 'none', 'stroke="#dfe8ef" stroke-width="2.5" opacity=".5"')  # snusdosans ring i fickan
    o += line('M940,66q30,-26 60,0t60,0', RED, 4, '9 5')
    o += g(rip(150, 70, 5), 196, 440, -5) + g(rip(120, 42, 9), 214, 330, 7) + g(rip(130, 50, 12), 602, 590, 4) + g(rip(110, 34, 15), 1010, 420, -6)
    o += g(sewn(170, 150, 3, '#8a2a22', g(tartan(300, 260, 62, 0), -110, -100), BONE), 595, 440, -6)
    o += g(sewn(124, 128, 8, MUST, g(pigeon(), 2, 2, 0, .52), INK), 566, 246, 7) + g(sewn(100, 132, 14, BONE, g(can('#1f5a3d', BONE), 0, 0, 8, .56), RED), 1446, 240, -8)
    o += g(sewn(120, 80, 17, RED, fat('FIMP', 0, 25, 66, BONE, 92), BONE), 975, 232, -7) + g(sewn(110, 96, 19, '#2b2350', g(bolt(0, 0, .74, SLIME), 0, 0, 12), SLIME), 1410, 510, 8)
    kul = '#22336e'  # kulspetsklotter på låret
    return o + g(tag('TRÅKIG LEKTION', 0, 0, 15, kul, 2.2, 4) + star(-86, 26, 12, 'none', ex=f'stroke="{kul}" stroke-width="2"') + tag('SKIT', -20, 40, 22, kul, 2.6, 7) + tag('SAMMA', 52, 42, 18, kul, 2.4, 9), 222, 214, -5)
def p_tartan():
    blk = '#161417'
    o = tartan(1600, 900, 118, 20)
    o += g(zipper(210), 196, 300, -9) + g(zipper(190), 600, 330, 8) + g(zipper(180), 1010, 300, 6) + g(buckle(L=150), 196, 560, 4) + g(buckle(L=150), 600, 600, -5) + g(buckle(L=150), 1440, 270, 3) + g(buckle(L=140), 1010, 520, -3)
    o += g(sewn(196, 150, 5, blk, fat('INGEN', 0, -6, 60, BONE, 132) + fat('KUNG', 0, 57, 60, '#d23a2a', 132), BONE), 600, 452, -5)
    o += g(sewn(176, 150, 9, blk, g(finger(blk, '#d23a2a', BONE), 0, 4, 0, .58), '#d3a22c'), 222, 440, 5)
    o += g(sewn(158, 92, 15, BONE, tag('FY', 0, -4, 28, blk, 7, 3) + tag('FAN', 0, 36, 32, blk, 8, 5), '#d23a2a'), 1408, 500, 4)
    return o + ''.join(pin(x, y, .8, r, c) for x, y, r, c in ((620, 214, 12, '#c9ccd0'), (610, 238, 4, '#d9a441'), (170, 190, -16, '#c9ccd0'), (1010, 184, 8, '#c9ccd0'), (1024, 208, 14, '#d9a441')))
def p_camo():
    tab = label(120, 64, '#e8641c', fat('RÅTTJAKT', 0, 8, 34, INK, 100) + fat('SEASON NEVER ENDS', 0, 23, 11.5, INK, 98), INK)
    return camo(1600, 900, 1, 31) + g(tab, 600, 226, -4, 1.1) + g(tab, 975, 200, 3, 1.1)
def p_checker():
    s = 28; pan = lambda x, n: rect(x, 0, n * s, 900, '#141416') + checker(x, 0, n * s, 33 * s, n, BONE, 33)
    o = pan(10 - 2, 4) + pan(784 - 4 * s, 4) + pan(818, 4) + pan(1592 - 4 * s, 4) + ''.join(rect(x, 0, 7, 900, RED) for x in (8 + 4 * s, 784 - 4 * s - 7, 818 + 4 * s, 1592 - 4 * s - 7))
    o += g(fat('NO LIFT', 0, 0, 150, BONE, 560, ex='letter-spacing="4"'), 276, 400, -90, 1, None, 'sg') + g(tag('NO CRY', 0, 0, 32, RED, 6.4, 5), 322, 540, -90)
    return o + g(sewn(170, 150, 6, RED, g(lift(BONE, None), 0, 14, 0, .56), BONE), 560, 440, -5) + g(fat('NO LIFT', 0, 0, 46, BONE, 116) + tag('GÅ SJÄLV', 0, 32, 20, RED, 4.6, 3), 1000, 212, 0) + g(sewn(150, 116, 14, BONE, tag('BÄR DIN', 0, -10, 22, INK, 5, 8) + tag('BRÄDA', 0, 34, 27, INK, 6, 5), RED), 1405, 510, -5)

# rena byxor: bara det som hör till sömnaden, plus en liten lapp
def jeans(thr, lt, op, lab):
    fade = lambda x, y, a, b, o: ell(x, y, a, b, lt, f'filter="url(#blr)" opacity="{o * op}"')
    o = fade(196, 270, 70, 190, .8) + fade(594, 270, 70, 190, .8) + fade(196, 470, 66, 80, .5) + fade(594, 470, 66, 80, .5) + fade(1010, 130, 80, 84, .5) + fade(1400, 130, 80, 84, .5) + fade(1010, 520, 60, 150, .3) + fade(1400, 520, 60, 150, .3)
    pock = lambda x: line(f'M{x - 74},10L{x + 74},10L{x + 70},128L{x},156L{x - 70},128Z', thr, 2.6, '9 5') + line(f'M{x - 40},70Q{x},100 {x + 40},70', thr, 2.4, '9 5')
    return o + ''.join(line(f'M{x},0V900', thr, 2.2, '9 5') for x in (356, 364, 424, 432, 1172, 1180, 1230, 1238)) + pock(1000) + pock(1390) + rect(1300, 22, 40, 18, lab, 2)
def p_jeans(): return jeans('#c98a35', '#c9d6e2', 1, RED)
def p_bjeans(): return jeans('#4a4a4e', '#6d7077', .75, BONE)
def p_track():
    o = ''.join(rect(x, 0, 46, 900, BONE) + rect(x + (54 if s > 0 else -16), 0, 8, 900, BONE) for x, s in ((8, 1), (738, -1), (818, 1), (1546, -1)))
    return o + g(fat('HAGEL', 0, 0, 34, BONE, 92), 560, 90)
def p_pipe(): return ''.join(rect(x, 0, 9, 900, RED) for x in (24, 758, 834, 1566)) + g(rect(-24, -11, 48, 22, BONE, 2) + fat('GNAG', 0, 6, 17, INK, 40), 1400, 60)
def p_choklad(): return g(rect(-30, -13, 60, 26, BONE, 2) + fat('SLASK', 0, 9, 24, RED, 50), 1400, 60)

# ---------------- vantar: vänster ritas vid x 0-160, höger 160-320
LF, RF = (24, 47, 72, 96), (224, 248, 273, 296)
def g_letters():
    o = ''
    for X, s, r in ((LF, 'SLAS', '#c8482a'), (RF, 'KIGT', '#c8482a')):
        for i, (x, ch, dy, a) in enumerate(zip(X, s, (3, 0, -1, 1), (-5, 3, -3, 5))): o += g(fat(ch, 0, 0, 34, BONE, 18), x + (4, 2, 0, -2)[i if X is LF else 3 - i] * (1 if X is LF else -1), 101 + dy, a, 1, None, 'sr')
        m = sum(X) / 4; o += rect(min(X) - 14, 109, max(X) - min(X) + 28, 3.4, r)
    melt = lambda m: flake(m, 138, 21, BONE, 4) + ''.join(rect(m + x, 146, 3.4, h, BONE, 1.7) + circ(m + x + 1.7, 146 + h, 2.6, BONE) for x, h in ((-13, 12), (-2, 21), (8, 9), (14, 17)))
    return o + melt(60) + melt(260) + g(''.join(rect(x - 14, 8, 28, 27 + (i % 2) * 4, MUST, 5) for i, x in enumerate(LF + RF)), 0, 0, 0, 1, None, 'sr')
def g_work():
    cv = '#ddd3b8'; hand = lambda m: (rect(m - 62, 104, 124, 90, cv) + ''.join(rect(m - 62 + i * 21, 104, 7, 90, c) for i, c in enumerate((TEAL, '#2b3a63', TEAL, '#2b3a63', TEAL, '#2b3a63'))) + rect(m - 66, 84, 132, 22, '#8a4a22') + line(f'M{m - 64},88H{m + 64}M{m - 64},102H{m + 64}', '#f0d9a8', 1.5, '4.5 2.6') + rect(m - 66, 106, 132, 7, RED))
    st = g(rect(-37, -22, 74, 44, cv, 4) + rect(-37, -22, 74, 44, 'none', 4, f'stroke="{RED}" stroke-width="2.6"') + fat('KNUCKLE', 0, -8, 12.5, RED, 62) + fat('STL 10', 0, 14, 23, RED, 62), 0, 0, 0)
    s2 = g(rect(-37, -22, 74, 44, cv, 4) + rect(-37, -22, 74, 44, 'none', 4, f'stroke="{RED}" stroke-width="2.6"') + fat('EJ FÖR', 0, -4, 17, RED, 60) + fat('ARBETE', 0, 16, 19, RED, 62), 0, 0, 0)
    return hand(60) + hand(260) + g(rect(-39, -24, 78, 48, cv, 4), 58, 143, -5) + g(rect(-39, -24, 78, 48, cv, 4), 262, 143, 5) + g(g(st, 0, 0, 0, 1, None, 'sg'), 58, 143, -5) + g(g(s2, 0, 0, 0, 1, None, 'sg'), 262, 143, 5) + ''.join(ell(x, 50, 9, 13, '#8a4a22') + ell(x, 50, 6.6, 10.6, 'none', 'stroke="#f0d9a8" stroke-width="1.1" stroke-dasharray="3 2"') for x in LF + RF)
def g_checker():
    def warp(x0, sg):
        o = ''; f = lambda i, j: (x0 + (i - 6) * (12 + .5 * math.sin(j * .9)) + 5 * math.sin(j * .75) * sg, 212 - j * 12.5 + 3.5 * math.sin(i * .8 + j * .3))
        for i in range(12):
            for j in range(-1, 17):
                if (i + j) % 2: o += 'M' + 'L'.join('%.1f,%.1f' % f(a, b) for a, b in ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1))) + 'Z'
        return path(o, '#19181a')
    t = lambda s, r: g(ell(1.5, 2.5, 38, 23, '#000', 'opacity=".35"') + ell(0, 0, 38, 23, PINK, f'stroke="{INK}" stroke-width="3.4"') + ell(0, 0, 33, 18.5, 'none', f'stroke="{BONE}" stroke-width="1.4" stroke-dasharray="4 2.4"') + fat(s, 0, 11.5, 30, BONE, 46 if len(s) > 2 else 32, st=INK, sw=4), 0, 0, r)
    return warp(66, 1) + warp(254, -1) + g(t('NEJ', -8), 58, 136) + g(t('JO', 8), 262, 136)
def g_flame():
    def f(m, s): return clip(rect(m - 70, 0, 140, 220, INK), flames(m - 72, 206, 144, 132, '#c22a18', 5, s) + flames(m - 66, 208, 132, 116, '#ee7a1c', 5, s) + flames(m - 60, 210, 120, 82, '#f7cf4a', 5, s))
    return g(f(64, 3) + f(256, 8), 0, 0, 0, 1, None, 'sr') + g(tag('AJ', 0, 0, 25, BONE, 5.4, 4), 56, 92, -7) + g(tag('AJ!', 0, 0, 25, BONE, 5.4, 9), 268, 92, 6)
def g_knit():
    G = {}; w, h = 4, 4.3; col = {'b': '#eee5cf', 'a': '#1f5a3d', 's': '#c3c7c4', 'r': '#c8322a', 'k': '#17171a'}
    for m in (15, 65):
        for c in range(m - 14, m + 15):  # kanter runt handen
            for r, p in ((21, 'bb'), (22, 'b.')):
                if p[c % 2] != '.': G[(c, r)] = p[c % 2]
            for r in range(3, 20):
                if (c + r) % 4 == 0 and (c - r) % 4 == 0: G[(c, r)] = 'b'
        stamp(G, CAN, m, 24); stamp(G, FLK, m, 8)
        for sg in (-1, 1): stamp(G, ['..b..', 'b.b.b', '.bbb.', 'bb.bb', '.bbb.', 'b.b.b', '..b..'], m + sg * 10, 27)
    for (x0, x1) in ((28, 33), (47, 52)):
        for c in range(x0, x1 + 1):
            for r in range(18, 30):
                if (c + r) % 2: G[(c, r)] = 'b'
    return knit(G, 0, 8, w, h, col)
def g_tape():
    o = g(tape(0, 0, 150, 40, -7, '#a9adb0', 2) + g(tag('ANDRA', 0, 0, 20, INK, 3.8, 4), 2, 7, -7), 60, 112, 0) + g(tape(0, 0, 150, 36, 5, '#b4b8ba', 5) + g(tag('HÖGER', 0, 0, 20, INK, 3.8, 6), -4, 8, 5), 62, 150)
    o += g(tape(0, 0, 150, 44, 6, '#a9adb0', 7) + g(tag('HÖGER', 0, 0, 23, INK, 4.2, 3), 0, 9, 6), 262, 110) + g(tape(0, 0, 60, 26, 60, '#999da1', 9), 236, 156) + g(tape(0, 0, 66, 26, -52, '#b4b8ba', 3), 276, 160)
    o += ''.join(g(tape(0, 0, L, 24, r, c, i), x, y) for i, (x, y, L, r, c) in enumerate(((36, 44, 62, 12, '#b4b8ba'), (84, 62, 66, -14, '#999da1'), (122, 104, 44, 14, '#a9adb0'), (288, 58, 66, -10, '#b4b8ba'), (236, 46, 62, 16, '#a9adb0'), (198, 108, 44, -12, '#999da1'))))
    return o + g(finger(INK, '#c8482a', BONE), 258, 153, 6, .17)

# ---------------- mössor
def b_slask():
    red = '#c23a22'
    pt = label(112, 48, red, fat('SLASK', 0, 14, 36, BONE, 92), '#1a1919') + ''
    o = both(lambda x: g(pt, x, 246, -2.5)) + g(pin(0, 0, .5, 0), 76, 246, 78) + g(pin(0, 0, .5, 0, '#d9a441'), 90, 247, 92) + g(tag('ALLTID BLÖT', 0, 0, 20, BONE, 3.6, 5), 290, 254)
    darn = lambda w, h, c, s: ''.join(line(f'M{-w / 2 + random.Random(s + i).uniform(-3, 3):.1f},{y}L{w / 2 + random.Random(s + i * 7).uniform(-3, 3):.1f},{y + 1}', c, 2.1) for i, y in enumerate([-h / 2 + 4.6 * k for k in range(int(h / 4.6) + 1)])) + ''.join(line(f'M{x},{-h / 2 - 2}L{x + 1},{h / 2 + 2}', c, 2.1, '4.6 4.6') for x in [-w / 2 + 4.6 * k for k in range(int(w / 4.6) + 1)])
    return o + g(darn(44, 40, red, 3), 536, 492, 8) + g(darn(30, 30, BONE, 9), 66, 474, -10) + g(darn(50, 34, red, 5), 250, 500, -6) + g(darn(26, 26, MUST, 7), 350, 470, 12)
def b_beer():
    G = {}; col = {'b': '#ece3cc', 'a': '#c8322a', 's': '#c3c7c4', 'r': '#1d3a28', 'm': MUST}
    for i in range(5):
        stamp(G, CAN, i * 24, 16, NK); stamp(G, FLK, i * 24 + 12, 18, NK)
    for r, p in ((13, 'bb..'), (14, '..bb'), (32, 'bb..'), (33, '..bb'), (9, 'm.....'), (10, '.m...m'), (11, '..m.m.'), (5, 'b...'), (2, 'b.')): ring(G, NK, r, p)
    H = {}
    for r in (0, 11): ring(H, NK, r, 'mm')
    for i in range(4): word(H, 'BÄRS', i * 30, 3, NK); stamp(H, ['..b..', 'b.b.b', '.bbb.', 'b.b.b', '..b..'], i * 30 + 15, 4, NK)
    return knit(G, 0, 392, KW, 4.8, col) + knit(H, 0, 215, KW, 4.9, col)
def b_stripe():
    lime, sil, blk = '#d6e83a', '#d9dcde', '#1b1a1a'
    o = rect(0, 494, 580, 38, lime) + rect(0, 503, 580, 20, sil) + rect(0, 440, 580, 24, lime) + rect(0, 446, 580, 12, sil)
    o += rect(0, 205, 580, 78, lime) + ''.join(path(f'M{x},205h22l30,39l-30,39h-22l30,-39Z', blk) for x in range(0, 580, 58))
    fr = rect(-76, -30, 152, 60, lime) + rect(-76, -30, 5, 60, blk) + rect(71, -30, 5, 60, blk)
    return o + both(lambda x: g(fr + fat('UR SPÅR!', 0, 19, 38, blk, 130), x, 244)) + g(rect(-92, -30, 184, 60, lime) + rect(-92, -30, 5, 60, blk) + rect(87, -30, 5, 60, blk) + fat('DUM MEN SYNLIG', 0, 11, 30, blk, 162), 290, 242)
def b_fan():
    G, H = {}, {}; col = {'b': '#e9e0ca', 'r': '#c8322a'}
    for r in range(38):
        if (r + 2) % 9 < 4: ring(G, NK, r, 'b')
    big = {'F': ['1111111', '1111111', '11', '11', '111111', '111111', '11', '11', '11'], 'A': ['.11111.', '1111111', '11...11', '11...11', '1111111', '1111111', '11...11', '11...11', '11...11'], 'N': ['11...11', '111..11', '1111.11', '1111111', '11.1111', '11..111', '11...11', '11...11', '11...11']}
    for ch, c in zip('FAN', (-10, 0, 10)): stamp(H, [row.ljust(7, '.').replace('1', 'b') for row in big[ch]], c, 2, NK)
    word(H, 'VA KALLT', 60, 3, NK); 
    for s in (20, 25, 30, 90, 95, 100): stamp(H, ['r...r', '.r.r.', '..r..', '.r.r.', 'r...r'], s, 4, NK)
    ring(H, NK, 0, 'r'); ring(H, NK, 12, 'r')
    return knit(G, 0, 392, KW, 4.8, col) + knit(H, 0, 214, KW, 4.7, col)
def b_flame():
    G, H = {}, {}; col = {'r': '#b8261a', 'o': '#ec7a1e', 'y': '#f8d154', 'b': '#ece3cc'}; T = [(0, 25), (9, 16), (18, 24), (28, 18), (38, 26), (47, 17), (56, 24), (66, 19), (75, 26), (85, 17), (94, 24), (103, 18), (111, 23)]
    for ch, q, wd in (('r', 1, 8.6), ('o', .68, 6), ('y', .38, 3.6)):
        for c0, L in T:
            L *= q
            for r in range(38):
                t = (36 - r) / L
                if 0 <= t <= 1:
                    m = c0 + 2.3 * math.sin(t * 6.5 + c0) * t ** .7; hw = wd * (.52 * (1 - t) ** .7 + .55 * max(0, 1 - t * 3.2) ** 1.5)
                    for c in range(int(m - hw - 1), int(m + hw + 2)):
                        if abs(c - m) <= hw: G[(c % NK, r)] = ch
    for r in range(13): ring(H, NK, r, 'r')
    word(H, 'BRINN', 0, 3, NK); word(H, 'I', 31, 3, NK); word(H, 'HELVETE', 60, 3, NK)
    for s in (22, 90, 99): stamp(H, ['...y...', '..yy...', '..yyy.y', '.yyoyyy', '.yooyy.', 'yyoooyy', '.yoooy.', '..yyy..'], s, 2, NK)
    return knit(G, 0, 392, KW, 4.8, col) + knit(H, 0, 213, KW, 4.8, col)

# ---------------- kepsar
def c_ratta():
    c, d = '#c23a22', '#7c2114'; ro = rat('#8d8a86', c, smk='#8b857a', logo=rect(-30, -58, 60, 26, BONE, 3, f'stroke="{INK}" stroke-width="4"') + fat('RÅTTA', 0, -38, 20, INK))
    o = mesh(c, d) + rect(92, 385, 3, 195, d) + rect(485, 385, 3, 195, d) + rect(0, 558, 580, 22, c) + line('M0,562H580M0,576H580', BONE, 1.1, '4 2.6')
    o += both(lambda x: g(ro, x - 2, 497, 0, .37) + g(fat('SKADEDJUR', 0, 0, 19, INK, 96), x, 554))
    return o + brim(rect(210, 0, 180, 140, c) + brimsew(BONE)) + circ(195, 380, 9, c) + g(label(72, 26, BONE, fat('LOCAL PEST', 0, 7, 19, INK, 58), c), 290, 520)
def c_hagel():
    br, cr = '#4f2c17', '#efe3c6'
    o = ''.join(rect(x, 385, 4.2, 195, '#94691a', 0, 'opacity=".55"') for x in [i * 580 / 58 for i in range(58)])  # manchesterränder
    o += rect(0, 534, 580, 9, br) + rect(0, 546, 580, 9, '#c8562a') + rect(0, 558, 580, 9, cr)
    pt = ell(1.5, 2.5, 62, 40, '#000', 'opacity=".35"') + ell(0, 0, 62, 40, br) + ell(0, 0, 57, 35, cr) + ell(0, 0, 53.5, 31.5, 'none', f'stroke="{br}" stroke-width="1.6"') + fat('HAGEL', 0, 14, 32, '#b23a1e', 84) + ''.join(circ(x, y, r, '#a9c3cf', f'stroke="{br}" stroke-width="1.3"') for x, y, r in ((-9, -21, 2.6), (0, -24, 3.6), (9, -21, 2.6))) + fat('FALLER HÅRT', 0, 24, 9.5, br, 50)
    return o + both(lambda x: g(pt, x, 505)) + brim(rect(210, 0, 180, 140, br) + ''.join(rect(x, 0, 4, 140, '#6a3f22') for x in range(212, 390, 10)) + brimsew(cr, 3)) + circ(195, 380, 9, br) + g(tag('HAIL YES', 0, 0, 20, br, 3.6, 4), 290, 520)
def c_checker():
    o = rect(0, 553, 580, 27, BONE) + checker(0, 553, 580, 27, 42, '#1d1d1f', 2) + rect(0, 549, 580, 4, RED)
    o += both(lambda x: g(grin(), x, 509, -4, .55)) + g(fat('NO LIFT', 0, 0, 40, BONE, 96) + tag('NO PROBLEM', 0, 24, 14, RED, 2.8, 6), 290, 510)
    return o + brim(rect(210, 0, 180, 140, BONE) + checker(208, -4, 182, 147, 13, '#1d1d1f') + line('M220,130C214,-28 386,-28 380,130', RED, 9)) + circ(195, 380, 9, RED)
def c_camo():
    pt = label(100, 50, '#e8641c', fat('RÅTTJAKT', 0, 6, 29, INK, 84) + fat('LICENS SAKNAS', 0, 18.5, 10, INK, 78), INK)
    return clip(rect(0, 385, 580, 195, INK), g(camo(580, 200, .46, 8, True), 0, 385)) + brim(g(camo(200, 150, .46, 17), 200, 0) + brimsew('#1c1f14', 4)) + both(lambda x: g(pt, x, 512, -2)) + circ(195, 380, 9, '#e8641c')
def c_marker():
    k, r, b, v, p = '#1b1a1c', '#c22d1e', '#234fa8', '#2e7d43', '#d13f7d'; o = ''; R = random.Random(5)
    rows = ((446, 10, 1.7, (('UPP', b), ('OJ', p), ('HAHA', r), ('AV', k), ('VA?', v), ('NÄ', r), ('ÖL', b), ('JAPP', k))),
            (480, 17, 2.8, (('GNAG', b), ('FY FAN', r), ('3,5%', k), ('NO COPS', v), ('LINJE 4', p), ('NEJ', k), ('DUVSLAG', r))),
            (527, 30, 5.6, (('SKIT!', k), ('BÄRS', b), ('RÅTTA', r), ('SLASK', k), ('FIMP', v))),
            (559, 15.5, 2.8, (('HEJ MAMMA', r), ('TILL SALU', k), ('WAS HERE', p), ('SENARE', v), ('SPOLA KRÖKEN', b))))
    for y, h, w, L in rows:  # orden delar varvet mellan sig, det första mitt fram
        W = [tw(t) * h / 6 for t, _ in L]; gap = (580 - sum(W)) / len(L); x = -W[0] / 2
        for (t, c), q in zip(L, W):
            X, a, dy = x + q / 2, R.uniform(-5, 5), R.uniform(-2, 2); x += q + gap; o += ''.join(g(tag(t, 0, 0, h, c, w, len(t) + int(h)), round(z, 1), round(y + dy, 1), round(a, 1)) for z in (X - 580, X, X + 580) if -90 < z < 670)
    scr = star(262, 62, 15, 'none', ex=f'stroke="{r}" stroke-width="3"') + star(340, 58, 12, 'none', ex=f'stroke="{v}" stroke-width="3"') + line('M286,36q14,-16 30,0q-4,22 -16,30q-12,-10 -14,-30', p, 3.4) + line('M232,96q8,-12 16,0t16,0t16,0M330,92l12,-12l12,12l12,-12', b, 3) + line('M252,24q48,-20 96,0', k, 4)  # skärmen: bara klotter, ingen text (den vänds åt olika håll)
    return g(o + brim(scr), 0, 0, 0, 1, None, 'sr') + circ(195, 380, 9, k)

def p_tall(): return g(duva(BONE), 590, 200, 0, .36, .235)  # litet märke på vänster lår
def p_is(): return fat('HAGEL', 596, 210, 34, '#26324c', 88)

# ---------------- rena mössor och kepsar: en eller två lugna färger och ett litet märke
def vik(c): return rect(0, 200, 580, 88, c)  # hela uppviket
def b_ben(): return both(lambda x: g(label(72, 30, '#26324c', fat('HAGEL', 0, 8.6, 23, BONE, 56), '#8fb4cc'), x, 250))
def b_tall(): return both(lambda x: g(duva(BONE, .175), x, 250))
def b_marin(): return both(lambda x: g(label(66, 30, '#b8321f', fat('SLASK', 0, 8.6, 23, BONE, 51), BONE), x, 250))
def b_halv(): return vik('#8fb4cc') + both(lambda x: flake(x, 250, 15.5, '#26324c', 3.3))
def b_natt(): return both(lambda x: fat('GNAG', x, 261, 28, '#5a5b61', 66))
def b_rost(): return both(lambda x: g(ell(0, 0, 40, 16.5, BONE) + ell(0, 0, 36.8, 13.6, 'none', 'stroke="#8e2f1c" stroke-width="1.4"') + fat('FOLKÖL', 0, 6.6, 17.5, '#8e2f1c', 53), x, 250))
def b_senap(): return both(lambda x: g(label(64, 30, INK, fat('RÅTTA', 0, 9.2, 20, '#d3a22c', 48), '#d3a22c'), x, 250))
def b_gra(): return rect(0, 238, 580, 8, BONE) + rect(0, 253, 580, 8, '#a62a20')
def c_ben():
    p = '#2b4a3b'; return both(lambda x: g(duva(p, .36), x, 507)) + brim(rect(210, 0, 180, 140, p) + brimsew('#4d6f5e', 3)) + circ(195, 380, 9, p) + fat('DUVSLAG', 290, 524, 19, p, 62)
def c_natt(): return both(lambda x: g(grin(), x, 507, -3, .36)) + brim(brimsew('#4a4a50', 3)) + fat('GNAG', 290, 526, 26, BONE, 60)

# ---------------- bågar: (båge, rem). Motiv i sidostycket ska tåla att speglas.
def top(s, x=128, y=30): return g(s, x, y, 0, -1, 1)  # läsbart över ögonen: ytan är spegelvänd och rakt fram är x 128
def strap3(a, b=None, c=None): return g(a, 55, 25) + g(b or a, 154, 25) + g(c or a, 238, 25)  # vänster, nacke, höger
def f_hagel():
    ice = '#b9d3de'; st = lambda x, y, r: circ(x, y, r, BONE, f'stroke="{ice}" stroke-width="1.4"')
    fr = rect(85, 9, 455, 4, MUST) + top(fat('HAGEL', 0, 4.6, 11.5, BONE, 56)) + ''.join(st(x, y, r) for x, y, r in ((22, 28, 4), (36, 40, 7), (54, 30, 5), (66, 47, 6), (24, 52, 5), (47, 54, 4), (74, 30, 3.6), (12, 40, 3))) + ''.join(st(x, 25 + (i * 7) % 9, 2 + i % 3) for i, x in enumerate(range(215, 540, 14)))
    w = fat('HAGEL', 0, 11, 31, BONE, 74); return fr, rect(0, 5, 300, 5, MUST) + rect(0, 40, 300, 5, MUST) + strap3(w, fat('03', 0, 11, 31, MUST, 32), w)
def f_slask():
    red, mud, ice = '#c23a22', '#7d5a36', '#8aa3b0'; R = random.Random(2)  # lerstänk från backen
    fr = ''.join(splat(x, R.uniform(20, 40), R.uniform(5, 9), [mud, mud, INK, ice][i % 4], i, 16) for i, x in enumerate(list(range(172, 540, 21)) + [92])) + splat(24, 47, 11, mud, 3, 30) + splat(62, 32, 11, mud, 8, 30) + splat(46, 55, 4, ice, 5) + splat(10, 28, 4, INK, 6) + top(fat('SLASK', 0, 4.6, 11.5, red, 54))
    w = g(fat('SLASK', 0, 11, 29, BONE, 76), 0, 0, 0, 1, None, 'sr'); return fr, slime(-4, 305, 7, '#efebe0', mud, 9, 12, 2, 7) + ''.join(splat(x, y, 3, mud, x, 12) for x, y in ((14, 38), (100, 30), (178, 36), (286, 34), (134, 40))) + strap3(w, g(flake(0, 2, 13, BONE, 3.4), 0, 0), w)
def f_checker():
    fr = checker(-2, 0, 546, 63, 52, BONE, 6); pl = lambda s, c, w: rect(-w / 2 - 6, -21, w + 12, 42, c) + fat(s, 0, 12, 33, BONE, w)
    return fr, checker(0, 5, 300, 40, 30, '#17171a', 4) + g(pl('NO LIFT', RED, 72), 55, 25) + g(pl('NO', INK, 28), 154, 25) + g(pl('NO LIFT', RED, 72), 238, 25)
def f_tape():
    R = random.Random(4); fr = ''.join(g(tape(0, 0, 76, R.uniform(20, 32), 90 + R.uniform(-17, 17), ['#d6d9da', '#1d1d20', '#a9adb0', '#d8ab3c'][i % 4], i), x, 24) for i, x in enumerate((100, 176, 204, 262, 330, 352, 418, 470, 512))) + g(tape(0, 0, 104, 20, 1, '#d2d5d6', 3) + g(tag('LAGAD', 0, 0, 9, INK, 2, 4), 0, 3.6), 134, 30, 0, -1, 1) + g(tape(0, 0, 98, 25, 4, '#d6d9da', 6), 42, 46) + g(tape(0, 0, 60, 17, -58, '#1d1d20', 8), 30, 42) + g(tape(0, 0, 60, 15, 70, '#d8ab3c', 9), 58, 42)
    p = lambda s, w, r, c, sd: tape(0, 0, w, 33, r, c, sd) + g(tag(s, 0, 0, 19, INK, 4, sd), 0, 10, r)
    return fr, g(p('GNAG', 82, -2, '#b4b8ba', 3), 55, 25) + g(p('OJ', 42, 4, '#c3c7c9', 6), 154, 25) + g(p('HÅLL', 82, 2, '#a9adb0', 5), 238, 25)
def f_leo():
    fr = leo(540, 63, 1.05, 3); w = rect(-41, -15, 82, 30, PINK, 3, f'stroke="{INK}" stroke-width="2.6"') + fat('RÅTTA', 0, 11.5, 27, INK, 68)
    return fr, leo(300, 50, 1.05, 7) + rect(0, 5, 300, 3.4, INK) + rect(0, 41.6, 300, 3.4, INK) + strap3(w, ' ', w)
def f_drip():
    fr = slime(-4, 545, 37, SLIME, '#1f3012', 6, 14, 9, 26, -1) + ''.join(ell(x, 36, 1.6, 3.4, '#dcf3ad') for x in range(8, 540, 15)) + g(circ(0, 0, 9, SLIME, 'stroke="#1f3012" stroke-width="2"') + circ(-3.4, -1, 2, '#1f3012') + circ(3.4, -1, 2, '#1f3012') + line('M-4,4.6Q0,2 4,4.6', '#1f3012', 1.6), 44, 52, 0, 1)
    w = fat('GIFTIG', 0, 16, 25, BONE, 74, st='#150e20', sw=5); return fr, slime(-4, 305, 10, SLIME, '#1f3012', 3, 11, 4, 13) + ''.join(ell(x, 8, 1.5, 3, '#dcf3ad') for x in range(6, 300, 11)) + strap3(w, bolt(0, 6, .3, MUST, INK, 5), w)

# ---------------- kalsonger 1000 x 120: runt om, mitt fram 500, mitt bak 0 = 1000. Resår y 1-35, tyget syns ungefär y 35-70
def band(bg, words, c, edge=None, size=25, n=8, w=92):
    s = rect(-60, 0, 1120, 35.5, bg) + (rect(-60, 3, 1120, 2.6, edge) + rect(-60, 30.4, 1120, 2.6, edge) if edge else '')
    return s + ''.join(fat(words[i % len(words)], i * 1000 / n, 18 + size * .39, size, c, w) for i in range(n + 1))
def strew(f, dx, dy, y0=46, seed=1):  # motiv i förskjutna rader runt om
    R = random.Random(seed); n = round(1000 / dx); return ''.join(g(f(i + j), (i + .5 * (j % 2)) * 1000 / n, y0 + j * dy, R.uniform(-24, 24)) for j in range(int(80 / dy) + 1) for i in range(-1, n + 1))
def heart(c, k=1): return path(f'M0,{8 * k}C{-15 * k},{-2 * k} {-7 * k},{-12 * k} 0,{-4 * k}C{7 * k},{-12 * k} {15 * k},{-2 * k} 0,{8 * k}Z', c)
def x_slask():
    w = 1000 / 24; return rect(0, 0, 1000, 120, '#b9301f') + ''.join(rect(i * w, 34, w * .42, 86, '#1d2c4d', ex='opacity=".75"') + rect(i * w + w * .68, 34, 2.4, 86, BONE, ex='opacity=".85"') for i in range(24)) + ''.join(rect(0, y, 1000, 13, '#1d2c4d', ex='opacity=".6"') + rect(0, y + 21, 1000, 2.2, BONE, ex='opacity=".8"') for y in (40, 74, 108)) + band('#ece7da', ['SLASK'], '#b9301f', '#1d2c4d')
def x_hagel():
    return rect(0, 0, 1000, 120, '#ddd6c4') + strew(lambda i: circ(0, 0, 6.5, '#8fb6c6', 'stroke="#1a1919" stroke-width="1.6"') + circ(-2, -2, 1.7, '#ffffff') if i % 3 else flake(0, 0, 9, INK, 1.8), 34, 19, 47) + band(INK, ['HAGEL', 'SKYDDAR INGET'], MUST, MUST)
def x_beer():
    return rect(0, 0, 1000, 120, '#e4dcc6') + strew(lambda i: rect(-7, -12, 14, 24, '#2f6b48', 2.5, 'stroke="#1a1919" stroke-width="1.6"') + rect(-7, -5, 14, 9, BONE) + rect(-5, -13.5, 10, 3, '#c9cdd0', 1, 'stroke="#1a1919" stroke-width="1"') + fat('3,5', 0, 2.8, 8, RED), 40, 30, 52, 4) + band('#23523a', ['FOLKÖL', 'KLASS II'], BONE, MUST)
def x_fimp():
    return rect(0, 0, 1000, 120, '#86b4c6') + strew(lambda i: g(cig(90), -13, 0, 0, .30), 42, 20, 48, 7) + band('#e07f9b', ['SISTA', 'FIMPEN'], INK, BONE)
def x_gnag():
    return rect(0, 0, 1000, 120, '#c98f3a') + leo(1000, 120, .62, 11) + band(PINK, ['GNAG'], INK, INK)
def x_fan():
    return rect(0, 0, 1000, 120, '#e9e4da') + strew(lambda i: heart(RED if i % 2 else INK, .95), 32, 19, 47, 9) + band(INK, ['FAN VAD KALLT'], BONE, RED, n=6, w=140)

# ---------------- buffar och huvor
MH = 4.4  # maskans höjd
def rows_(G, h=91): return knit(G, 0, 0, KW, MH, dict(b=BONE, r='#b32a22', m=MUST, k=INK, g='#2f7f5c', o=ORNG))
def m_ran():  # stickad med kontrast: ränder på halsen, snällt ord i pannan
    G = {}; word(G, 'SNÄLL', 60, 27, NK, 'b')
    for r in (71, 72, 76, 77, 81, 82): ring(G, NK, r, 'r')
    for r in (74, 79): ring(G, NK, r, 'bb..')
    return rows_(G)
def m_slask():  # ren, bara en liten invävd lapp
    tab = lambda w=44: label(w, 17, RED, fat('SLASK', 0, 6.2, 16, BONE, w - 10)); return g(tab(), 372, 292, -4) + g(tab(), 0, 270) + g(tab(), 580, 270)
def m_hagel():
    o = ''.join(rect(0, y, 580, h, c) for y, h, c in ((322, 7, '#c4922a'), (333, 7, ORNG), (344, 7, '#5a2f1c'))) + ''.join(rect(0, y, 580, h, c) for y, h, c in ((108, 5, '#c4922a'), (116, 5, ORNG), (124, 5, '#5a2f1c')))
    return o + g(ell(0, 0, 30, 15, '#5a2f1c') + ell(0, 0, 27.5, 12.6, BONE) + fat('HAGEL', 0, 6, 16, RED, 40), 382, 288, -3) + ''.join(g(fat('HAGEL', 0, 0, 15, '#5a2f1c', 44), x, 276) for x in (0, 580))
def m_rand():  # mormors restgarn
    G = {}; P = 'bb....rrrr....mm....bb....gggg....'
    for r in range(91):
        c = P[r % len(P)]
        if c != '.': ring(G, NK, r, c)
        if P[(r - 1) % len(P)] == P[(r + 2) % len(P)] == '.' and P[r % len(P)] == '.': ring(G, NK, r, 'b...')
    return rows_(G)
def m_check(): return checker(0, 0, 580, 400, 40, BONE)
def m_pais():  # snusnäsduk med råttsvansar i stället för blad
    P = '#1b1517'
    def drop(k, r, f=1):  # droppe som slutar i en svans
        o = path('M0,34C-26,34 -34,6 -18,-14C-6,-30 14,-32 26,-52C32,-22 34,34 0,34Z', BONE) + path('M0,26C-18,26 -24,6 -12,-8C-3,-19 8,-20 18,-30C22,-8 22,26 0,26Z', P) + path('M0,18C-10,18 -13,6 -7,-1C-1,-8 6,-8 11,-13C13,2 11,18 0,18Z', BONE) + circ(1, 7, 4.2, RED) + path('M26,-52C30,-66 18,-74 10,-66C4,-59 14,-54 16,-60', 'none', BONE, 3.4)
        o += ''.join(circ(round(math.cos(a) * 41 - 1, 1), round(math.sin(a) * 41 + 3, 1), 2.3, BONE) for a in [math.radians(d) for d in range(10, 230, 22)]); return g(o, 0, 0, r, k * f, k)
    ros = lambda k: g(star(0, 0, 22, BONE, .55, 8) + circ(0, 0, 8.5, P) + circ(0, 0, 4, RED), 0, 0, 0, k); o = ''
    for j, y in enumerate((60, 128, 196, 264, 332)):
        for i in range(-1, 7):
            x = i * 96.67 + (48 if j % 2 else 0) + 48; o += g(drop(.62, 20 if (i + j) % 2 else 200, 1 if j % 2 else -1), round(x, 1), y) + g(ros(.52), round(x + 48, 1), y + 6) + flake(round(x + 48, 1), y - 28, 9, BONE, 1.8) + circ(round(x + 20, 1), y + 35, 2.2, BONE) + circ(round(x + 28, 1), y + 35, 2.2, BONE)
    return o + rect(0, 366, 580, 4, BONE) + ''.join(ell(x * 14.5 + 7, 381, 5, 7, BONE) + ell(x * 14.5 + 7, 381, 2, 4, P) for x in range(40)) + rect(0, 391, 580, 3, BONE)
def m_leo(): return leo(580, 400, 1.25, 8)
def m_flam(): return g(''.join(flames(0, 404, 580, h, c, 9, 12) for h, c in ((225, '#b3231c'), (182, ORNG), (136, '#f3c234'), (84, '#f6ebc6'))), 0, 0, 0, 1, 1, 'sm')
def m_grin(): return g(grin(), 290, 262, 0, .60) + g(tag('HE HE', 0, 0, 24, BONE, 4, 5), 8, 300) + g(tag('HE HE', 0, 0, 24, BONE, 4, 5), 588, 300)
def m_tape():
    T = lambda x, y, w, h, r, c, i: g(tape(0, 0, w, h, r, c, i), x, y); o = T(290, 262, 150, 34, 24, '#c3c7c9', 3) + T(290, 262, 156, 34, -21, '#d3d6d7', 5) + g(tag('TYST', 0, 0, 23, INK, 4, 4), 292, 272, -21)
    return o + T(410, 318, 190, 26, 8, '#b4b8ba', 8) + T(170, 330, 180, 26, -7, '#c3c7c9', 9) + T(290, 128, 210, 28, -4, '#c3c7c9', 11) + T(120, 214, 90, 24, 62, '#b4b8ba', 12) + T(470, 190, 110, 24, -48, '#d3d6d7', 13) + ''.join(T(x, 262, 120, 30, 3, '#b4b8ba', 14) for x in (0, 580))


PX = {'m': (580, 400, 1740, 1200), 'x': (1000, 120, 4000, 480), 'p': (1600, 900, 2400, 1350), 'g': (320, 220, 1280, 880), 'b': (580, 580, 1200, 1200), 'c': (580, 580, 1200, 1200)}
def jobs(out_dir):
    o = []
    for n, f in list(globals().items()):
        if n[1:2] != '_' or n[0] not in 'pgbcfxm' or not callable(f): continue
        reset(); s = f(); p = lambda e: os.path.join(out_dir, n + e)
        if n[0] == 'f': o += [(p('_map.png'), F + s[0], 540, 70, 2160, 280, None), (p('_strap_map.png'), F + s[1], 300, 50, 1800, 300, None)]
        else: o.append((p('_map.png'), F + s, *PX[n[0]], None))
    return o
