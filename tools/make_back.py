"""Bilderna till sakerna på ryggen: python tools/make_back.py -> assets/textures/back/<sak>.png (1024 x 1024 px)
Rutorna (x, y, b, h i px) delas med tools/blender/back.py genom BOX. Kräver Edge och Pillow, som make_prints.py."""
import os, sys, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from prints_art import *
N = 1024
# färgprover längs nederkanten: 16 st i varje bild
SW = lambda i: (8 + 63 * i, 966, 48, 48)
BOX = {
    'pack': {'wrap': (8, 8, 1008, 640), 'pocket': (8, 660, 640, 286)},  # väskornas bilder: en per färg, pack_<id>.png
    'speaker': {'front': (8, 8, 570, 900), 'side': (600, 8, 330, 900)},
    'bag': {'print': (8, 8, 700, 800), 'lid': (730, 8, 200, 200), 'can': (730, 230, 280, 240)},
    'flak': {'bread': (8, 8, 420, 930), 'egg': (440, 8, 240, 240), 'cuke': (700, 8, 240, 240), 'ball': (440, 264, 200, 200), 'prawn': (660, 264, 340, 90), 'leaf': (660, 370, 340, 170), 'beet': (440, 480, 200, 200), 'lemon': (440, 700, 220, 220), 'flag': (690, 560, 300, 190), 'dill': (690, 770, 300, 160)},
    'crate': {'can': (8, 8, 640, 520), 'lid': (670, 8, 260, 260), 'tray': (8, 550, 1000, 180), 'band': (8, 750, 1000, 90)},
    'chair': {'cloth': (8, 8, 480, 920), 'wood': (500, 8, 120, 920), 'tag': (640, 8, 340, 200)},
}
COL = {
    'speaker': ['#ffffff', '#1b1b1e', '#2c2c31', '#b9bcc2', '#26262a', '#ffffff', '#ffffff', '#3a3a40', '#0f0f11'],
    'bag': ['#f4f1e8', '#c4c8cc', '#1f5a3d', '#d7d3c6', '#e6e9ec', '#8d9094', '#c22a1c', '#26262a'],
    'flak': ['#6fae3a', '#4f8f2c', '#f7f1dc', '#ee7f55', '#5b3320', '#b8325f', '#e8a13a', '#d9b36c', '#1f3f8f', '#26262a', '#c9ccd0', '#3f7a2a', '#fff6e0', '#f58a5e', '#a3541f'],
    'crate': ['#c4c8cc', '#1f5a3d', '#b98a4c', '#96692f', '#e6e9ec', '#74797e', '#26262a', '#d3a22c', '#e8e0cc'],
    'chair': ['#c08a4a', '#9a6a34', '#b9bcc2', '#26262a', '#e8e0cc', '#c8482a'],
}


def at(b, s): return clip(rect(*b[:2], b[2], b[3], '#fff'), g(s, b[0], b[1]))
def swatches(k): return ''.join(rect(8 + 63 * i - 7, 958, 62, 64, c) for i, c in enumerate(COL[k]))


def speaker():
    """Mask, inte färg: röd = märket (accentfärg), grön = mörkt, blå = lyser."""
    R, G, B = '#ff0000', '#00ff00', '#0000ff'; o = ''
    f = rect(0, 0, 570, 900, '#000')
    f += rect(50, 48, 290, 96, G, 12) + fat('BRÖL', 195, 134, 86, R, 256)  # märket högst upp
    f += fat('3000 W BAS', 438, 76, 27, R, 150) + fat('INGEN GRANNE SOVER', 438, 98, 15, R, 150)
    for i in range(8): f += rect(364 + i * 19.2, 112, 12, 26, B if i < 6 else G, 3)
    f += ''.join(circ(x, y, 9, G) + rect(x - 6, y - 1.4, 12, 2.8, '#000') for x in (58, 512) for y in (172, 846))
    s = rect(0, 0, 330, 900, '#000') + g(fat('BRÖL', 0, 0, 280, R, 560), 262, 425, -90)
    s += rect(40, 16, 250, 10, G, 5) + fat('BASLÅDA', 165, 806, 40, R, 190)
    return at(BOX['speaker']['front'], f) + at(BOX['speaker']['side'], s) + swatches('speaker')


def bag():
    w, h = 700, 800; r = '#c8241c'
    p = rect(0, 0, w, h, '#f6f3ea')
    p += rect(0, 700, w, 100, r) + rect(0, 684, w, 8, r)
    p += ell(350, 452, 300, 200, '#f0b81e') + ell(350, 452, 286, 187, 'none', f'stroke="{r}" stroke-width="7"')
    p += fat('KLADD', 350, 484, 184, r, 450, st='#fffdf4', sw=16) + fat('LIVS', 350, 582, 84, r, 190)
    p += fat('TACK OCH HEJ, LEVERPASTEJ', 350, 765, 46, '#fffdf4', 560)
    c = rect(0, 0, 280, 240, '#1f5a3d') + rect(0, 0, 280, 14, '#d3a22c') + rect(0, 226, 280, 14, '#d3a22c') + ell(140, 120, 124, 74, '#d3a22c') + ell(140, 120, 114, 65, BONE) + fat('FOLKÖL', 140, 144, 66, RED, 180)
    return at(BOX['bag']['print'], p) + at(BOX['bag']['lid'], lid(200)) + at(BOX['bag']['can'], c) + swatches('bag')


def lid(d):
    c = d / 2; return rect(0, 0, d, d, '#c4c8cc') + circ(c, c, c * .98, '#aeb3b8') + circ(c, c, c * .90, '#dfe3e6') + circ(c, c, c * .80, '#c9cdd1') + ell(c, c + d * .15, d * .13, d * .17, '#8f959a') + ell(c, c - d * .08, d * .10, d * .15, '#eceff1', f'stroke="#7c8287" stroke-width="{d * .02}"') + circ(c, c + d * .02, d * .04, '#7c8287')


def flak():
    B = BOX['flak']; R = random.Random(5); o = ''
    w, h = B['bread'][2:]; p = rect(0, 0, w, h, '#ecd2a0')
    for _ in range(150):  # gräddade bubblor
        x, y, a = R.uniform(0, w), R.uniform(0, h), R.uniform(5, 20); p += ell(round(x), round(y), round(a), round(a * R.uniform(.6, 1)), R.choice(['#c98d49', '#b87838', '#d9a868', '#d9a868', '#e0b679']), f'opacity="{R.uniform(.55, .95):.2f}" transform="rotate({R.randint(0, 90)} {x:.0f} {y:.0f})"')
    p += ''.join(circ(round(R.uniform(0, w)), round(R.uniform(0, h)), round(R.uniform(1.5, 4), 1), '#8a4f22') for _ in range(120))
    o += at(B['bread'], p)
    c = 120; e = rect(0, 0, 240, 240, '#fbf8ef') + circ(c, c, 118, '#fffdf6') + circ(c, c, 66, '#e8a41c') + circ(c, c, 60, '#f7c330') + ell(c - 14, c - 16, 26, 18, '#fbd865')
    o += at(B['egg'], e)
    k = rect(0, 0, 240, 240, '#2f7a2c') + circ(c, c, 106, '#b9dc86') + circ(c, c, 96, '#d6ecaa') + circ(c, c, 58, '#c3e08e')
    for i in range(12): a = i * math.tau / 12; k += g(ell(0, 0, 13, 5, '#f2f7d8', 'stroke="#9cc266" stroke-width="2"'), round(c + math.cos(a) * 40, 1), round(c + math.sin(a) * 40, 1), round(math.degrees(a)))
    o += at(B['cuke'], k)
    b = rect(0, 0, 200, 200, '#7a4526') + ''.join(blob(R.uniform(0, 200), R.uniform(0, 200), R.uniform(8, 26), R.uniform(6, 18), R.choice(['#5b3018', '#93582f', '#693a1e', '#a86a3c']), i) for i in range(46))
    o += at(B['ball'], b)
    p = rect(0, 0, 340, 90, '#f7a684') + rect(0, 0, 340, 34, '#f07a50') + ''.join(rect(i * 34 + 6, 0, 13, 90, '#e4572f', 5) for i in range(10)) + rect(0, 66, 340, 24, '#fde3d2')
    o += at(B['prawn'], p)
    l = rect(0, 0, 340, 170, '#79b93c') + rect(0, 0, 340, 40, '#a8d95a') + rect(0, 120, 340, 50, '#d3e8a0') + ''.join(path(f'M{x},170C{x + 6},110 {x - 10},60 {x + R.uniform(-20, 20):.0f},0', 'none', '#e3f0b8', 5) for x in range(12, 340, 42))
    o += at(B['leaf'], l)
    t = rect(0, 0, 200, 200, '#c22f68') + ''.join(rect(R.uniform(0, 190), R.uniform(0, 190), R.uniform(12, 30), R.uniform(10, 24), R.choice(['#8f1744', '#a31d52', '#e35c93', '#f3a3c4', '#8f1744']), 4, f'transform="rotate({R.randint(0, 90)} 100 100)"') for _ in range(60))
    o += at(B['beet'], t)
    c = 110; m = rect(0, 0, 220, 220, '#f2c31d') + circ(c, c, 98, '#fff3bd') + ''.join(g(path('M0,-12L-19,-84Q0,-98 19,-84Z', '#fbdc4a', '#fbdc4a', 5), c, c, i * 40) for i in range(9))
    o += at(B['lemon'], m)
    o += at(B['flag'], rect(0, 0, 300, 190, '#1f5fae') + rect(86, 0, 38, 190, '#f7cb1c') + rect(0, 76, 300, 38, '#f7cb1c'))
    o += at(B['dill'], rect(0, 0, 300, 160, '#4f8f2c') + rect(0, 0, 300, 60, '#6fae3a'))
    return o + swatches('flak')


def crate():
    B = BOX['crate']; w, h = B['can'][2:]
    c = rect(0, 0, w, h, '#1f5a3d') + rect(0, 0, w, 22, '#c9ccd0') + rect(0, h - 22, w, 22, '#c9ccd0') + rect(0, 34, w, 14, MUST) + rect(0, h - 48, w, 14, MUST)
    for x in (160, 480): c += ell(x, 262, 150, 126, MUST) + ell(x, 262, 140, 116, BONE) + ell(x, 262, 130, 106, 'none', f'stroke="{RED}" stroke-width="5"') + fat('FOLKÖL', x, 290, 88, RED, 214) + fat('3,5%', x, 334, 38, INK) + fat('LJUMMEN SEDAN START', x, 104, 22, BONE, 200) + fat('33 CL', x, 436, 34, BONE)
    t = rect(0, 0, 1000, 180, '#c4934f') + rect(0, 0, 1000, 10, '#a97a3c') + ''.join(fat('FOLKÖL', x, 140, 124, '#1f5a3d', 240) + fat('ETT FLAK', x + 173, 88, 36, RED, 90) + fat('24 VÄNNER', x + 173, 132, 32, '#1f5a3d', 90) for x in (205, 695))
    b = rect(0, 0, 1000, 90, '#26262a') + rect(0, 10, 1000, 6, '#d3a22c') + rect(0, 74, 1000, 6, '#d3a22c')
    return at(B['can'], c) + at(B['lid'], lid(260)) + at(B['tray'], t) + at(B['band'], b) + swatches('crate')


def chair():
    B = BOX['chair']; w, h = B['cloth'][2:]; cs = ['#e8e0cc', '#e8662a', '#e8e0cc', '#2f7f7a', '#e8e0cc', '#e9b92e', '#e8e0cc', '#e8662a', '#e8e0cc', '#2f7f7a', '#e8e0cc']
    k = ''.join(rect(i * w / 11, 0, w / 11 + 1, h, c) for i, c in enumerate(cs)) + rect(0, 0, w, 12, '#d8cfb8') + rect(0, h - 12, w, 12, '#d8cfb8')
    R = random.Random(2); d = rect(0, 0, 120, 920, '#c08a4a') + ''.join(path(f'M{x},0C{x + R.uniform(-14, 14):.0f},300 {x + R.uniform(-14, 14):.0f},600 {x + R.uniform(-6, 6):.0f},920', 'none', R.choice(['#a9743a', '#d09a58', '#b27c3e']), R.uniform(3, 8)) for x in range(4, 120, 12))
    t = rect(0, 0, 340, 200, '#c8482a') + rect(12, 12, 316, 176, 'none', 0, f'stroke="{BONE}" stroke-width="6"') + fat('DUVSLAG', 170, 108, 78, BONE, 270) + fat('CAMPING', 170, 160, 44, BONE, 180)
    return at(B['cloth'], k) + at(B['wood'], d) + at(B['tag'], t) + swatches('chair')


# väskorna: grund, sidor, botten, märkesfärg, dragkedja, mjuk rygg, flaskficka
PACKS = {
    'hagel': ('#2a2a2e', '#232327', '#18181a', '#dcd5c4', '#111113', '#3a3a40', '#1d1d20'),
    'ratta': ('#b8321f', '#a62a1b', '#232326', '#efe8d6', '#1a1a1c', '#3a3a40', '#8c2215'),
    'halv': ('#26324c', '#26324c', '#1a2338', '#f4efe2', '#141a29', '#33415f', '#1f2b45'),
    'gnag': ('#5a3d2c', '#4f3527', '#33221a', '#d3a22c', '#1f1611', '#3a2a20', '#432d20'),
    'duva': ('#2b4a3b', '#254134', '#1a2e25', '#dcd5c4', '#14211b', '#31463c', '#1f372c'),
    'ben': ('#dcd5c4', '#cfc7b4', '#26262a', '#e8662a', '#1c1c1f', '#3a3a40', '#26262a'),
}
PULL = {'hagel': '#dcd5c4', 'ratta': '#efe8d6', 'halv': '#ff7a1c', 'gnag': '#d3a22c', 'duva': '#c9982f', 'ben': '#e8662a'}
WEB = {'hagel': '#18181a', 'ratta': '#232326', 'halv': '#8fb4cc', 'gnag': '#2a1d16', 'duva': '#c9982f', 'ben': '#26262a'}


def pack(k):
    main, side, base, ink, zip_, soft, net = PACKS[k]; tall = k in ('gnag', 'duva', 'ben'); x, y, w, h = BOX['pack']['wrap']
    sk = .70 if not tall else .60  # bilden är tätare på bredden än på höjden: så här mycket trycks märkena ihop
    line = '#000" opacity=".30'; dash = f'stroke-dasharray="9 6" opacity=".45"'
    p = rect(0, 0, w, h, side) + rect(w * .235, 0, w * .53, h, main)
    if k == 'halv': p += rect(w / 2, 0, w / 2, h, '#8fb4cc')
    if tall:
        p += rect(0, h * .80, w, h * .2, base) + rect(0, h * .80, w, 4, line)  # förstärkt botten
        p += path(f'M{w * .37},{h * .80}L{w * .37},{h * .46}Q{w * .37},{h * .40} {w * .41},{h * .40}L{w * .59},{h * .40}Q{w * .63},{h * .40} {w * .63},{h * .46}L{w * .63},{h * .80}Z', side, zip_, 7)  # lavinficka
        p += rect(0, h * .16, w, 3, line)
    else:
        p += rect(0, h * .84, w, h * .16, base) + rect(0, h * .84, w, 4, line) + path(f'M0,{h * .815}H{w}', 'none', ink, 2, dash)
        for a in (.225, .775): p += rect(w * a, 0, 4, h, line)
    f = lambda s_, x_, y_, k_=1.: g(s_, x_, y_, 0, k_, k_ * sk)
    if k == 'gnag': p += f(grin(), w / 2, h * .285, .92) + f(fat('GNAG', 0, 0, 84, ink, 170), w / 2, h * .62)
    if k == 'duva': p += f(duva(ink), w / 2, h * .285, .85) + f(fat('DUVSLAG', 0, 0, 72, ink, 196), w / 2, h * .62)
    if k == 'ben': p += f(flake(0, 0, 78, '#26262a', 13), w / 2, h * .285) + f(fat('HAGEL', 0, 0, 84, ink, 190), w / 2, h * .62)
    x2, y2, w2, h2 = BOX['pack']['pocket']; c2 = main if k != 'halv' else '#8fb4cc'
    q = rect(0, 0, w2, h2, c2) + (rect(w2 / 2, 0, w2 / 2, h2, '#26324c') if k == 'halv' else '') + rect(0, h2 * .90, w2, h2 * .1, base) + path(f'M0,{h2 * .29}H{w2}', 'none', ink, 2, dash)
    r2 = lambda s_, y_, k_=1.: g(s_, w2 / 2, h2 * y_, 0, k_, k_ * .62)
    if k == 'hagel': q += r2(flake(-128, 0, 40, ink, 7), .59) + r2(fat('HAGEL', 34, 34, 92, ink, 210), .59)
    if k == 'ratta': q += r2(fat('RÅTTA', 0, 40, 104, ink, 250), .60)
    if k == 'halv': q += r2(rect(-122, -50, 244, 100, '#ff7a1c', 10) + fat('SLASK', 0, 32, 84, '#f4efe2', 196), .59)
    global COL
    COL['pack'] = [main, zip_, PULL[k], '#b9bcc2', soft, base if k != 'hagel' else '#3a3a40', WEB[k], net]
    return rect(0, 0, N, N, side) + at(BOX['pack']['wrap'], p) + at(BOX['pack']['pocket'], q) + swatches('pack')


IMPORT = '''[remap]

importer="texture"
type="CompressedTexture2D"

[deps]

source_file="res://assets/textures/back/%s.png"

[params]

compress/mode=2
compress/high_quality=true
mipmaps/generate=true
process/fix_alpha_border=false
detect_3d/compress_to=0
'''
if __name__ == '__main__':
    from PIL import Image
    from prints_lib import render, ROOT
    D = os.path.join(ROOT, 'assets', 'textures', 'back'); os.makedirs(D, exist_ok=True)
    def solid(im): return Image.alpha_composite(Image.new('RGBA', im.size, (255, 255, 255, 255)), im).convert('RGB')
    render([(os.path.join(D, k + '.png'), f(), N, N, N, N, solid) for k, f in (('speaker', speaker), ('bag', bag), ('flak', flak), ('crate', crate), ('chair', chair))] + [(os.path.join(D, f'pack_{k}.png'), pack(k), N, N, N, N, solid) for k in PACKS], 3)
    for k in [b for b in BOX if b != 'pack'] + ['pack_' + b for b in PACKS]:
        p = os.path.join(D, k + '.png.import')
        if not os.path.exists(p): open(p, 'w', encoding='utf-8', newline='\n').write(IMPORT % k)
