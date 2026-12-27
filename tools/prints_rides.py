"""Bilderna på sakerna man åker på i stället för bräda: brickan, dörren, strykbrädan och vägskylten. Samma ruta som brädorna, liggande 1560 x 300 mm:
nosen åt höger, hälsidan uppåt. Fötterna täcker x 400-580 och 980-1160. Formerna byggs av tools/blender/rides.py."""
from prints_art import *
W, H = 1560, 300
def bg(c): return rect(0, 0, W, H, c)
def grain(c, cols, seed=5, step=12, w=2.4, x=0, y=0, ww=W, hh=H):
    R = random.Random(seed); return clip(rect(x, y, ww, hh, INK), rect(x, y, ww, hh, c) + ''.join(path(f'M{x},{q}C{x + ww * .3:.0f},{q + R.uniform(-9, 9):.1f} {x + ww * .7:.0f},{q + R.uniform(-9, 9):.1f} {x + ww},{q + R.uniform(-4, 4):.1f}', 'none', cols[i % len(cols)], R.uniform(1, w)) for i, q in enumerate(range(y + 4, y + hh, step))))
def up(s, x, y, k=1): return g(s, x, y, 90, k)  # läses när saken står på bakänden
def outline(f, inset=0, n=900):
    """Kontur ur en bredd per läge. f(y) = halva bredden i meter, y = -.785 .. .785"""
    P = [(-.785 + 1.57 * i / n, max(0, f(-.785 + 1.57 * i / n) - inset)) for i in range(n + 1)]; P = [p for p in P if abs(p[0]) <= .785 - inset]
    q = lambda y, x: f'{780 + y * 993.6:.1f},{150 + x * 1013.5:.1f}'
    return 'M' + 'L'.join([q(y, -x) for y, x in P] + [q(y, x) for y, x in P[::-1]]) + 'Z'
def rr(w, r): return lambda y: w - r + math.sqrt(max(0, r * r - max(0, abs(y) - .785 + r) ** 2))
def ironw(y): return .146 * max(0, 1 - ((y - .26) / .525) ** 2.35) ** .6 if y > .26 else rr(.146, .045)(y)
R_ = {}

# ---------------------------------------------------------------- brickan: matsalens blommor
CREAM, ORA, MUS, BRO, OLI = '#ecdfc2', '#d8602a', '#dfa62e', '#56301f', '#74803d'
def flower(r, a, c1, c2, c3, n=8):
    pet = lambda rr_, w, c: ''.join(g(path(f'M0,0C{-w},{-rr_ * .45:.1f} {-w * .9:.1f},{-rr_:.1f} 0,{-rr_:.1f}C{w * .9:.1f},{-rr_:.1f} {w},{-rr_ * .45:.1f} 0,0Z', c), 0, 0, a + i * 360 / n) for i in range(n))
    return pet(r, r * .43, c1) + pet(r * .74, r * .27, c2) + pet(r * .50, r * .13, c3) + circ(0, 0, r * .25, BRO) + circ(0, 0, r * .15, c2) + circ(0, 0, r * .06, BRO)
def leaf(x, y, a, k=1): return g(path('M0,0C16,-20 16,-46 0,-66C-16,-46 -16,-20 0,0Z', OLI) + path('M0,-4L0,-54M0,-18L8,-28M0,-18L-8,-28M0,-32L7,-41M0,-32L-7,-41', 'none', CREAM, 2.4), x, y, a, k)
def blooms():
    o = ''
    for i in range(-1, 9):
        x = 780 + (i - 3.5) * 208 + 104; big = i % 2 == 1; y = 150
        o += ''.join(leaf(x + 104, 150, a, .92) for a in (0, 180)) + ''.join(leaf(x + 104 + dx, 150 + dy, a, .55) for dx, dy, a in ((0, 0, 90), (0, 0, -90)))
        o += g(flower(104 if big else 92, 0, *((ORA, MUS, CREAM) if big else (MUS, ORA, CREAM)), 10 if big else 8), x, y) + ''.join(g(flower(27, 10, BRO, ORA, MUS, 6), x + 104, yy) for yy in (62, 238)) + ''.join(circ(x + s * 60, 150 + t * 118, 7, c) for s in (-1, 1) for t, c in ((-1, ORA), (1, OLI)))
    return o
def cup(x, y, r, op=.5, a=20): return g(circ(0, 0, r, 'none', f'stroke="#6b3d1c" stroke-width="5" opacity="{op}" stroke-dasharray="{r * 4.6:.0f} 26 {r:.0f} 9"') + circ(1, -2, r - 5, 'none', f'stroke="#6b3d1c" stroke-width="1.6" opacity="{op * .8}"'), x, y, a, f='ink')
R_[22] = (bg(CREAM) + blooms() + path(outline(rr(.146, .085), .017), 'none', BRO, 5) + path(outline(rr(.146, .085), .0245), 'none', ORA, 2.4) + cup(676, 112, 40) + cup(905, 196, 40, .38, 120) + cup(1246, 176, 40, .42, 60) + splat(708, 206, 11, '#7a4a22', 5, 14) + ''.join(path(f'M{x},{y}l{l},{d}', 'none', '#fbf5e4', 2) for x, y, l, d in ((610, 70, 150, 26), (820, 230, 120, -20), (190, 90, 160, 30), (1250, 86, 130, -18), (330, 214, 60, 14))),
          grain('#6e3c22', ['#7d4829', '#5f321b', '#86502f', '#683820'], 8, 7, 4) + path(outline(rr(.146, .085), .030), 'none', '#4a2614', 4) + g(fat('TILLHÖR MATSALEN', 780, 172, 128, CREAM, 1080), f='grunge') + g(fat('FÅR EJ ÅKAS PÅ', 780, 236, 50, MUS, 400), f='grunge') + g(circ(0, 0, 54, 'none', f'stroke="{ORA}" stroke-width="7"') + path('M-20,-34V-6M-28,-34V-14Q-20,-4 -12,-14V-34M-20,-6V36M16,36V-34Q34,-20 28,4H16', 'none', ORA, 6), 130, 150, 90, f='grunge') + g(circ(0, 0, 54, 'none', f'stroke="{ORA}" stroke-width="7"') + path('M-20,-34V-6M-28,-34V-14Q-20,-4 -12,-14V-34M-20,-6V36M16,36V-34Q34,-20 28,4H16', 'none', ORA, 6), 1430, 150, 90, f='grunge'))

# ---------------------------------------------------------------- dörren
DOOR, DARK, LITE, BRASS, PAPER = '#1f6a6c', '#15494b', '#2f8283', '#c79a3e', '#f4eedd'
Y = lambda y: 780 + y * 993.6
PAN = [(-.725, -.395), (-.135, .135), (.395, .725)]
def panels(c, d, l):  # tunna skuggor i fasen så att speglarna syns även långt bort
    o = ''
    for a, b in PAN:
        x, w = Y(a), Y(b) - Y(a); o += rect(x, 56.8, w, 186.4, d) + rect(x + 10, 67, w - 20, 166, l) + rect(x + 32, 90, w - 64, 120, c) + rect(x, 56.8, w, 186.4, 'none', 0, f'stroke="{d}" stroke-width="3"')
    return o
def worn(seed, n, c, lo, hi):  # avskavd färg: mest längs kanterna
    R = random.Random(seed); return ''.join(blob(R.uniform(0, W), R.choice((R.uniform(-2, 7), R.uniform(293, 302))), R.uniform(lo, hi), R.uniform(3, 9), c, seed + i) for i in range(n)) + ''.join(blob(R.choice((R.uniform(-4, 10), R.uniform(1550, 1564))), R.uniform(0, H), R.uniform(5, 12), R.uniform(8, 30), c, seed + 90 + i) for i in range(14))
boards_ = ''.join(rect(0, y, W, 1.6, DARK) for y in (56, 243)) + ''.join(rect(x, 0, 1.6, H, DARK) for x in (Y(-.755), Y(.755)))
R_[23] = (bg(DOOR) + ''.join(path(f'M0,{y}C400,{y + 3} 1100,{y - 3} 1560,{y + 1}', 'none', c, 1.3) for y, c in zip(range(6, 300, 9), [LITE, DARK] * 20)) + boards_ + panels(DOOR, DARK, LITE) + g(worn(4, 46, '#d9d2bf', 14, 60) + worn(4, 46, '#b07a45', 8, 44), f='rough') + g(blob(790, 236, 44, 12, '#b07a45', 3) + blob(742, 178, 9, 12, '#d9d2bf', 6), f='rough')
          + up(rect(-76, -33.5, 152, 67, BRASS, 3) + rect(-71, -28.5, 142, 57, 'none', 2, 'stroke="#7c5b1c" stroke-width="2"') + fat('Familjen', 0, -7, 17, '#3b2a0c', font='Georgia', ex='font-style="italic"') + fat('VURPELIUS', 0, 19, 27, '#2c1f08', 112, font='Georgia', ex='font-weight="bold"'), Y(.56), 150)
          + up(g(rect(-62, -23, 124, 46, PAPER, 2) + rect(-62, -23, 124, 46, 'none', 2, 'stroke="#b3a98f" stroke-width="1.5"') + fat('INGEN REKLAM', 0, -1, 20, RED, 112) + tag('ÖL GÅR BRA', 0, 16, 11, INK, 2.2, 3), 0, 0, -3), Y(-.452), 150)
          + g(circ(0, 0, 21, MUST) + circ(0, 0, 21, 'none', f'stroke="{INK}" stroke-width="2"') + path('M-9,-6v4M8,-7v4M-10,5Q0,15 11,4', 'none', INK, 3), Y(-.675), 206, 78),
          bg('#e6dfcd') + ''.join(path(f'M0,{y}C400,{y + 3} 1100,{y - 3} 1560,{y + 1}', 'none', c, 1.2) for y, c in zip(range(6, 300, 9), ['#f0eadb', '#d6cebb'] * 20)) + panels('#ddd5c1', '#b9b09a', '#f1ebdc') + g(worn(9, 40, '#b07a45', 8, 44), f='rough')
          + g(tag('KNACK', 385, 226, 150, RED, 23, 4) + tag('KNACK', 1175, 226, 150, RED, 23, 9), f='rough')
          + g(rect(-44, -52, 88, 104, '#f7e37a') + ''.join(tag(s, 0, y, 13, INK, 2.4, i) for i, (s, y) in enumerate((('NYCKLAR', -26), ('SNUS', -4), ('BÄRS', 18), ('DÖRREN', 40)))) + path('M-38,-34L38,-30M-30,-12L30,-9', 'none', RED, 3), 782, 150, 84, 1.12))

# ---------------------------------------------------------------- strykbrädan: tant-tyg och ett bränt märke
CLO, ROS, ROD, GRN = '#a9cfd6', '#e88aa0', '#c43f5c', '#4f8457'
def rose(k=1, c=ROS, d=ROD): return ''.join(g(path('M0,-6C-26,-14 -28,-40 0,-42C28,-40 26,-14 0,-6Z', c, d, 2.4), 0, 0, i * 72, k) for i in range(5)) + circ(0, 0, 19 * k, d) + g(path('M-9,2A9,9 0 1 1 8,5M-4,3A5,5 0 1 1 4,3', 'none', c, 3.4), 0, 0, 0, k)
def lf(a, k=1): return g(path('M0,-34C15,-46 15,-68 0,-80C-15,-68 -15,-46 0,-34Z', GRN) + path('M0,-38V-72', 'none', '#cfe3c6', 2), 0, 0, a, k)
def roses():
    o = ''; k = 0
    for i, x in enumerate(range(-20, 1640, 122)):
        for j, y in enumerate((34, 150, 266)):
            xx = x + (61 if j % 2 else 0); k += 1; big = (i + j) % 2 == 0
            o += g(''.join(lf(a, .78 if big else .5) for a in (40, 160, 280)) + (rose(.82) if big else rose(.50, '#fbf3e6', '#e2b23c')), xx, y, k * 47)
            o += ''.join(circ(xx + dx, y + dy, 3.4, '#fbf3e6') for dx, dy in ((58, -20), (66, 8), (50, 30)))
    return o
SOLE = 'M-104,-50C-20,-60 78,-46 112,0C78,46 -20,60 -104,50C-112,20 -112,-20 -104,-50Z'
burn = g(path(SOLE, '#7a4a22', '#b98a5a', 22, 'opacity=".55"') + path(SOLE, '#5a3216', '#7b4b24', 9) + path('M-84,-34C-20,-42 58,-32 86,0C58,32 -20,42 -84,34C-90,14 -90,-14 -84,-34Z', '#43230f') + ''.join(circ(x, y, 5.5, '#8a5a30') for x, y in ((-62, -20), (-62, 20), (-30, -25), (-30, 25), (4, -23), (4, 23), (36, -14), (36, 14), (60, 0), (-46, 0), (-12, 0), (22, 0))), 790, 150, -9, .98, f='rough')
hem = ''.join(path(f'M{780 + y * 993.6:.0f},{150 + s * (ironw(y) - .001) * 1013.5:.1f}L{780 + y * 993.6 + 5:.0f},{150 + s * (ironw(y) - .024 - (i % 3) * .004) * 1013.5:.1f}', 'none', '#6d9aa4', 2.2) for i, y in enumerate(-.77 + k * .0135 for k in range(110)) for s in (-1, 1) if ironw(y) > .04)
def care(kind):
    c, w = INK, 9
    if kind == 'tub': return path('M-46,-26L-36,34H36L46,-26M-46,-22Q-34,-34 -23,-22T0,-22T23,-22T46,-22', 'none', c, w) + fat('40', 0, 26, 44, c)
    if kind == 'iron': return path('M-46,30H46L36,-22H-14M-46,30Q-46,-6 -14,-4H40', 'none', c, w) + ''.join(circ(x, 14, 5.5, c) for x in (-14, 4, 22))
    if kind == 'tri': return path('M0,-38L42,32H-42Z', 'none', c, w) + path('M-44,-36L44,36M44,-36L-44,36', 'none', RED, w)
    return rect(-38, -38, 76, 76, 'none', 0, f'stroke="{c}" stroke-width="{w}"') + circ(0, 0, 26, 'none', f'stroke="{c}" stroke-width="{w}"') + circ(0, 0, 6, c)
R_[24] = (bg(CLO) + ''.join(rect(x, 0, 11, H, '#9ec5cd') for x in range(0, W, 26)) + roses() + path(outline(ironw, .010), 'none', '#fbf3e6', 7) + path(outline(ironw, .010), 'none', ROD, 2.4, 'stroke-dasharray="9 8"') + burn + rect(Y(-.752), 60, Y(-.640) - Y(-.752), 180, '#c9cdd0', 10) + rect(Y(-.752), 60, Y(-.640) - Y(-.752), 180, 'none', 10, 'stroke="#83898e" stroke-width="3"'),
          bg(CLO) + ''.join(rect(x, 0, 11, H, '#9ec5cd') for x in range(0, W, 26)) + hem + path(outline(ironw, .030), '#dfe8e2', '#8fa39c', 5) + clip(path(outline(ironw, .040), INK), ''.join(circ(x + (j % 2) * 11, y, 4.2, '#a9bab3') for x in range(20, 1540, 22) for j, y in enumerate(range(40, 270, 19)))) + g(rect(-520, -47, 1040, 94, '#dfe8e2', 12) + fat('STRYK MIG MEDHÅRS', 0, 40, 106, ROD, 990), 740, 150)
          + g(rect(-56, -56, 112, 112, '#dfe8e2', 14) + care('tub'), 118, 150, 0, .95) + g(rect(-56, -56, 112, 112, '#dfe8e2', 14) + care('iron'), 1335, 150, 0, .95))

# ---------------------------------------------------------------- vägskylten: älg med bärs
YEL, SRED = '#f7c31c', '#c9281e'
def elk():
    """Älg i profil, nosen åt höger, med en burk i lyftad klöv."""
    k = '#141313'; leg = lambda P, w=15: path('M' + 'L'.join(f'{a},{b}' for a, b in P), 'none', k, w)
    o = path('M-128,-12C-128,-40 -104,-52 -70,-50C-36,-48 -18,-62 10,-74C36,-84 58,-82 78,-74C92,-84 106,-90 120,-86C132,-80 150,-62 168,-46C178,-36 174,-22 160,-22C148,-22 136,-30 124,-32C112,-20 102,-6 92,6C80,22 62,30 40,30C4,30 -40,22 -72,28C-108,34 -128,18 -128,-12Z', k)
    o += path('M104,-24C108,-8 104,8 96,18C90,6 88,-8 92,-22Z', k)  # skägget
    o += leg([(-106, 6), (-116, 42), (-98, 72), (-106, 112)], 17) + leg([(-82, 18), (-74, 52), (-62, 78), (-68, 112)], 15) + leg([(34, 20), (32, 66), (34, 112)], 15) + path('M-122,112h24l4,8h-32zM-84,112h24l4,8h-32zM20,112h24l4,8h-32z', k)
    o += leg([(70, 16), (112, 44), (146, 22)], 15)  # benet som håller burken
    o += path('M-126,-30C-140,-26 -140,-14 -134,-8Z', k)  # svansen
    # hornen: två breda skovlar
    o += path('M112,-84C108,-98 98,-106 84,-106C62,-104 44,-108 34,-124C44,-124 48,-126 50,-132C58,-126 64,-126 70,-134C76,-126 84,-126 90,-136C96,-126 104,-124 112,-130C116,-118 120,-102 120,-86Z', k) + path('M122,-84C124,-98 132,-106 146,-106C160,-106 170,-112 176,-126C168,-126 164,-128 162,-134C154,-128 148,-128 144,-136C138,-128 130,-126 124,-130C120,-116 116,-100 116,-86Z', k)
    o += path('M86,-78C74,-90 64,-90 58,-84C66,-78 76,-72 88,-72Z', k)  # örat
    o += path('M124,-66l10,8M134,-66l-10,8', 'none', YEL, 3.6)  # kryssögat
    can = rect(-15, -24, 30, 48, '#f5f0e2', 4, f'stroke="{k}" stroke-width="5"') + rect(-12.5, -8, 25, 18, SRED) + path('M-15,-24C-24,-34 -10,-42 -4,-36C2,-46 18,-40 14,-32C22,-30 20,-22 15,-22Z', '#fff', k, 4)
    return o + g(can, 158, 8, 14) + g(circ(0, 0, 6, 'none', f'stroke="{k}" stroke-width="4"') + circ(16, -16, 4, 'none', f'stroke="{k}" stroke-width="3.4"'), 190, -52)
BORD = rr(.146, .038)
def dents(seed, xs, back=False):
    R = random.Random(seed); return ''.join(g(circ(0, 0, 13, '#7f858a' if back else '#8f2018' if i % 3 == 0 else '#c99a10') + circ(0, 0, 9, '#b9bdc0') + circ(1, 1, 5.5, '#26262a'), x, R.uniform(60, 240)) for i, x in enumerate(xs))
R_[25] = (bg(SRED) + path(outline(BORD, .003), 'none', '#f3efe4', 5) + path(outline(rr(.146, .038), .024), YEL, INK, 0) + g(elk(), 775, 158, 0, .92) + fat('VILT', 212, 212, 172, INK, 300) + fat('PÅ LYSET', 1338, 199, 134, INK, 316) + dents(6, (372, 604, 968, 1128)) + splat(1010, 82, 12, '#6b4a26', 9, 12)
          + g(rect(-58, -18, 116, 36, '#efe8d4', 3) + fat('SLASK', 0, 13, 34, INK, 100), 330, 76 - 26, -7, .62),
          bg('#a4a9ad') + ''.join(blob(random.Random(i).uniform(0, W), random.Random(i + 300).uniform(0, H), random.Random(i + 5).uniform(20, 70), random.Random(i + 9).uniform(14, 40), ['#9aa0a5', '#aeb3b7', '#a9aeb2'][i % 3], i, 7, i * 40) for i in range(90)) + path(outline(BORD, .006), 'none', '#7f858a', 6)
          + g(tag('LÅNAD AV KOMMUNEN', 780, 186, 52, SRED, 11, 5), f='rough') + g(fat('VI', 0, 0, 150, INK, 90), 118, 204, f='grunge') + g(fat('SES', 0, 0, 150, INK, 150), 1436, 204, f='grunge') + dents(6, (372, 604, 968, 1128), True))

# ---------------------------------------------------------------- det som håller fötterna: åtta rutor om 100 x 100, samma ordning som i rides.py
def swatches():
    c = lambda i, s: g(clip(rect(0, 0, 100, 100, INK), s), i % 4 * 100, i // 4 * 100)
    wood = rect(0, 0, 100, 100, '#dcb27a') + ''.join(path(f'M0,{y}C30,{y + 3} 60,{y - 3} 100,{y + 1}', 'none', ['#c99a5f', '#e6c391'][i % 2], 1.6) for i, y in enumerate(range(3, 100, 6))) + ''.join(path(f'M{x},{y}l{l},{d}', 'none', '#a97a45', 1) for x, y, l, d in ((10, 20, 40, 14), (50, 70, 30, -18), (30, 50, 50, 8)))
    tape = rect(0, 0, 100, 100, '#8b9197') + ''.join(rect(0, y, 100, 1.1, '#7d838a') for y in range(2, 100, 5)) + ''.join(rect(x, 0, .9, 100, '#979da3') for x in range(1, 100, 4)) + ''.join(path(f'M{x},0L{x + d},100', 'none', '#b9bec3', 1.6) for x, d in ((22, 9), (61, -8), (84, 5)))
    cord = rect(0, 0, 100, 100, '#d8372c') + ''.join(path(f'M{x},0l100,100M{x + 100},0l-100,100', 'none', c_, 7) for x, c_ in ((-50, '#f3c92e'), (0, '#1c2a5c'), (50, '#f3c92e')))
    steel = rect(0, 0, 100, 100, '#b4babf') + ''.join(rect(0, y, 100, 2, ['#c6ccd0', '#a5abb0'][i % 2]) for i, y in enumerate(range(0, 100, 4)))
    rub = rect(0, 0, 100, 100, '#26262a') + ''.join(rect(x, 0, 5, 100, '#1b1b1e') for x in range(0, 100, 12))
    lea = rect(0, 0, 100, 100, '#7a4a28') + rect(0, 8, 100, 3, '#d9b98a') + rect(0, 89, 100, 3, '#d9b98a')
    return c(0, rect(0, 0, 100, 100, '#1c1c1f')) + c(1, wood) + c(2, tape) + c(3, cord) + c(4, steel) + c(5, rub) + c(6, lea) + c(7, rect(0, 0, 100, 100, '#c9a04a'))
