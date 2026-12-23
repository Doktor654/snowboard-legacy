"""Slaskköpings skyltar, neon, väggmålningar och affischer -> assets/textures/town_atlas.png + data/town_atlas.json.
Allt ritat här, inga riktiga märken. Mått i bildpunkter."""
import json, os, sys, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from prints_lib import render, ROOT, TMP
from prints_art import *
from PIL import Image
NAVY, NIGHT = '#14102b', '#0c0a1c'
HOT, CYAN, GOLD, LIME, VIOL, WARM = '#ff2f7d', '#28e0ff', '#ffc42e', '#9dff3c', '#a45bff', '#ff7a2a'
BLUR = '<defs><filter id="gl" x="-30%" y="-30%" width="160%" height="160%"><feGaussianBlur stdDeviation="16"/></filter></defs>'
OUT = f'{ROOT}/shots/town'; os.makedirs(OUT, exist_ok=True)
S = {}  # namn -> (svg, bredd, höjd)

def tube(shape, c, w=15):  # neonrör: sken, färg, vit kärna. shape(farg, tjocklek) ger svg
    return f'<g filter="url(#gl)" opacity=".75">{shape(c, w * 2.2)}</g>' + shape(c, w) + shape('#fff6ea', w * .34)
def word(s, x, y, size, c, w=None, font='Impact', t=13, an='middle'):
    f = lambda col, sw: f'<text x="{x}" y="{y}" font-family="{font}" font-size="{size}" text-anchor="{an}" fill="none" stroke="{col}" stroke-width="{sw}" stroke-linejoin="round"' + (f' textLength="{w}" lengthAdjust="spacingAndGlyphs"' if w else '') + f'>{s}</text>'
    return tube(f, c, t)
def line(d, c, w=13): return tube(lambda col, sw: path(d, 'none', col, sw), c, w)
def plate(w, h, c=NAVY, edge='#2c2456', rx=26): return rect(6, 6, w - 12, h - 12, INK, rx) + rect(16, 16, w - 32, h - 32, edge, rx - 6) + rect(26, 26, w - 52, h - 52, c, rx - 10)
def neon(n, w, h, body, **k): S[n] = (BLUR + plate(w, h, **k) + body, w, h)

SAUS = 'M-120,10C-120,-40 -80,-44 -60,-22C-20,14 30,14 66,-22C88,-44 126,-34 120,8C112,62 40,82 0,80C-50,80 -112,60 -120,10Z'
neon('grillen', 1080, 340, word('GRILLEN', 690, 236, 200, HOT, 620) + g(line(SAUS, WARM) + line('M-60,16C-40,-6 -20,46 0,24S40,-4 62,26', GOLD, 9), 200, 160))
neon('folkol', 900, 340, word('FOLKÖL', 580, 246, 190, CYAN, 540) + g(line('M-50,-90L50,-90L62,-66L62,76L48,96L-48,96L-62,76L-62,-66Z', GOLD) + line('M-62,-30L62,-52M-62,50L62,28', GOLD, 9) + line('M-34,-122C-20,-140 0,-104 14,-124S44,-128 46,-112', '#eaf7ff', 8), 150, 180))
neon('slask', 820, 340, word('SLASK', 410, 246, 200, LIME, 640) + line('M120,268l0,30M250,268l0,20M420,268l0,36M560,268l0,18M690,268l0,28', LIME, 9))
neon('hotell', 300, 1100, ''.join(word(c, 150, 250 + i * 142, 140, HOT if i % 2 == 0 else '#ff9ac4', t=11) for i, c in enumerate('HOTELL')) + g(line('M0,-50L14,-16L50,-16L22,6L32,42L0,20L-32,42L-22,6L-50,-16L-14,-16Z', GOLD, 10), 150, 90))
neon('duvan', 940, 340, word('BAR DUVAN', 560, 230, 140, VIOL, 640) + g(line('M-90,30C-60,-20 -10,-30 14,-34C10,-60 20,-88 50,-88C80,-88 90,-64 82,-40C78,20 40,70 -14,70C-50,70 -80,54 -90,30ZM84,-64L112,-54L84,-46M-20,72L-20,100M10,70L12,100', CYAN, 11) + line('M-60,20C-30,0 0,4 14,16', CYAN, 8), 140, 176))
neon('kiosk', 820, 300, word('KIOSK', 330, 214, 170, GOLD, 460) + word('24H', 690, 206, 120, HOT, 160, t=10))
neon('pizza', 900, 340, word('PIZZERIA', 600, 176, 120, WARM, 500, t=11) + word('RÅTTAN', 600, 288, 100, LIME, 440, t=9) + g(line('M-90,-70C-40,-100 40,-100 90,-70L0,100Z', GOLD) + line('M-74,-44C-30,-66 30,-66 74,-44', WARM, 9) + line('M-24,-20a14,14 0 1 0 .1,0M22,-6a14,14 0 1 0 .1,0M0,36a12,12 0 1 0 .1,0', HOT, 8), 170, 172))
neon('kebab', 340, 900, ''.join(word(c, 170, 210 + i * 156, 150, GOLD if i % 2 else WARM, t=12) for i, c in enumerate('KEBAB')))
neon('solarium', 860, 300, word('SOLARIUM', 510, 200, 130, WARM, 560) + g(line('M0,90C10,40 6,0 -4,-30M-4,-30C-30,-60 -60,-50 -76,-26M-4,-30C-20,-70 -50,-84 -70,-78M-4,-30C10,-70 40,-80 62,-68M-4,-30C24,-54 56,-44 70,-16', LIME, 11), 120, 150))
neon('video', 760, 340, word('VIDEO', 380, 200, 170, CYAN, 560) + word('HYR FILM ELLER GÅ HEM', 380, 288, 48, HOT, 600, t=5))
neon('tattoo', 760, 340, word('GNAG', 380, 180, 130, HOT, 420) + word('TATTOO', 380, 300, 100, CYAN, 440, t=9))
neon('bowling', 900, 320, word('BOWLING', 560, 220, 150, CYAN, 540) + g(line('M-22,100C-50,60 -40,20 -20,-20C-34,-60 -24,-96 0,-96C24,-96 34,-60 20,-20C40,20 50,60 22,100Z', '#f6f0ff') + line('M-20,-36L20,-36M-22,-24L22,-24', HOT, 8), 150, 160))
neon('phus', 700, 700, line('M190,560L190,150L380,150C540,150 540,380 380,380L190,380', CYAN, 40) + word('HUS', 520, 590, 150, '#f6f0ff', 230, t=12), c='#0b2a66', edge='#1a4fb0')
neon('station', 1180, 260, word('SLASKKÖPING C', 590, 182, 140, '#dfeaff', 1000, t=11), c='#0b2a66', edge='#1a4fb0')
neon('hamnen', 880, 340, word('HAMNEN', 560, 236, 170, CYAN, 540) + g(line('M0,-70L0,90M-44,-34L44,-34M-80,30C-76,80 -30,96 0,92C30,96 76,80 80,30', GOLD) + line('M0,-70a22,22 0 1 1 .1,0', GOLD, 11), 150, 176))
neon('disko', 760, 340, word('DISKO', 470, 230, 160, VIOL, 420) + word('KÄLLAREN', 470, 300, 50, GOLD, 300, t=5) + g(tube(lambda c, w: circ(0, 0, 84, 'none', f'stroke="{c}" stroke-width="{w}"'), HOT) + line('M-84,0L84,0M-72,-42L72,-42M-72,42L72,42M0,-84L0,84M0,-84C-60,-40 -60,40 0,84M0,-84C60,-40 60,40 0,84', HOT, 6), 150, 170))
neon('hagel', 900, 320, word('HAGEL', 560, 226, 180, '#d7ecff', 520) + g(tube(lambda c, w: flake(0, 0, 96, c, w), CYAN, 12), 150, 160))
neon('oppet', 420, 200, word('ÖPPET', 210, 146, 110, HOT, 320, t=9))
neon('pil', 620, 240, line('M60,120L440,120M330,50L460,120L330,190', GOLD, 22) + ''.join(circ(520 + i * 30, 120, 9, HOT) for i in range(3)))
neon('casino', 860, 340, word('LYCKAN', 540, 190, 150, GOLD, 480) + word('ENARMADE BANDITER', 540, 278, 50, HOT, 480, t=5) + g(word('7', 0, 66, 190, HOT, t=14), 160, 170))

def bulbs(s, x, y, size, c, w):  # takskyltens bokstäver med glödlampor längs kanten
    a = f'<text x="{x}" y="{y}" font-family="Impact" font-size="{size}" text-anchor="middle" textLength="{w}" lengthAdjust="spacingAndGlyphs"'
    return a + f' fill="{INK}" stroke="{INK}" stroke-width="44" stroke-linejoin="round">{s}</text>' + a + f' fill="{c}" stroke="#fff1c9" stroke-width="16" stroke-linejoin="round">{s}</text>' + a + f' fill="none" stroke="#ffffff" stroke-width="15" stroke-linecap="round" stroke-dasharray=".1 27">{s}</text>'
S['stad'] = (BLUR + bulbs('SLASKKÖPING', 1000, 330, 330, HOT, 1840) + g(f'<text font-family="Segoe Script" font-size="210" text-anchor="middle" fill="{INK}" stroke="{INK}" stroke-width="40" stroke-linejoin="round">by night</text>' + word('by night', 0, 0, 210, CYAN, font='Segoe Script', t=10), 1330, 500, -5), 2000, 560)

# ---------------- målat på vägg
AGE = '<defs><filter id="age" x="-5%" y="-5%" width="110%" height="110%"><feTurbulence type="fractalNoise" baseFrequency=".022" numOctaves="4" seed="41" result="g"/><feColorMatrix in="g" type="matrix" values="0 0 0 0 0  0 0 0 0 0  0 0 0 0 0  0 14 0 0 -3.7" result="m"/><feComposite in="SourceGraphic" in2="m" operator="in"/></filter></defs>'
def old(s): return AGE + f'<g filter="url(#age)">{s}</g>'
S['m_rat'] = (old(circ(450, 480, 420, GOLD) + ''.join(g(path('M0,-420L46,-560L-46,-560Z', GOLD), 450, 480, a) for a in range(0, 360, 20)) + g(rat(hat=HOT), 450, 540, 0, 3.0) + fat('RÅTTA', 450, 1150, 300, HOT, 800, INK, 44)), 900, 1200)
S['m_duva'] = (old(rect(0, 0, 900, 1200, '#2b9fb8') + half(0, 0, 900, 700, '#1c7c99', 34, 1, 13) + g(pigeon(), 430, 560, 0, 3.4) + fat('DUVSLAG', 450, 1130, 230, BONE, 800, INK, 40) + g(fat('SKITER PÅ ALLT', 0, 0, 90, GOLD, 640, INK, 22), 450, 150, -5)), 900, 1200)
S['m_hagel'] = (old(circ(500, 420, 400, VIOL) + g(cloud('#cfd9ff'), 500, 400, 0, 3.3) + fat('HAGEL', 500, 980, 300, CYAN, 820, INK, 44)), 1000, 1050)
S['m_nave'] = (old(''.join(g(rect(-40, -900, 80, 900, HOT if i % 2 else GOLD), 500, 520, i * 20) for i in range(18)) + g(fist(), 500, 500, -8, 3.6)), 1000, 1000)
S['m_le'] = (old(g(grin(HOT), 700, 300, 0, 4.2) + fat('LE FÖR FAN', 700, 830, 250, LIME, 1240, INK, 40)), 1400, 900)
S['m_ol'] = (old(rect(0, 0, 900, 1200, '#a8322a') + rect(40, 40, 820, 1120, 'none', 0, f'stroke="{BONE}" stroke-width="16"') + fat('DRICK', 450, 250, 170, BONE, 500) + g(can(), 450, 600, 8, 3.0) + fat('FOLKÖL', 450, 1080, 230, GOLD, 720, INK, 26)), 900, 1200)
S['m_plog'] = (old(g(plow(), 600, 360, 0, 3.6) + fat('HÅLL AVSTÅND', 600, 820, 210, GOLD, 1120, INK, 36)), 1200, 900)
for i in range(7):
    p = f'{ROOT}/assets/textures/graf_{i}.png'
    S[f'graf_{i}'] = (p, *Image.open(p).size)
for i in range(6):
    p = f'{ROOT}/assets/textures/sticker_{i}.png'
    S[f'sticker_{i}'] = (p, *Image.open(p).size)

def poster(n, c, body): S[n] = (rect(0, 0, 300, 420, c) + body + rect(5, 5, 290, 410, 'none', 0, f'stroke="{INK}" stroke-width="10"'), 300, 420)
poster('p_gig', '#f0d23c', fat('SLASK', 150, 120, 120, INK, 250) + g(fist(), 150, 220, -8, .9) + fat('LIVE I KÄLLAREN', 150, 350, 36, INK, 250) + fat('FRI ENTRÉ, DYR ÖL', 150, 390, 26, INK, 240))
poster('p_ratta', BONE, fat('BORTSPRUNGEN', 150, 70, 48, RED, 260) + g(rat(), 150, 210, 0, 1.0) + fat('LYSTRAR INTE', 150, 372, 40, INK, 230))
poster('p_lift', HOT, g(lift(), 150, 170, 0, 1.05) + fat('NO LIFT', 150, 370, 90, BONE, 250, INK, 12))
poster('p_plog', '#2b6fd0', g(plow(), 150, 180, 0, .95) + fat('PLOGBILEN', 150, 330, 54, BONE, 250) + fat('KOMMER INTE', 150, 385, 48, GOLD, 250))
poster('p_grin', LIME, g(grin(), 150, 160, 0, 1.15) + fat('TANDLÄKARE?', 150, 310, 44, INK, 250) + fat('GLÖM DET', 150, 375, 60, INK, 230))
poster('p_ol', '#1f7f7a', g(can(), 150, 180, 8, 1.4) + fat('KALL SOM FAN', 150, 385, 46, BONE, 250))

def box_sign(n, s, c, t, w=900, font='Impact'): S[n] = (rect(0, 0, w, 170, INK) + rect(12, 12, w - 24, 146, c) + rect(12, 12, w - 24, 30, '#ffffff', 0, 'opacity=".25"') + fat(s, w / 2, 126, 116, t, min(w - 90, len(s) * 62), font=font), w, 170)
for a in [('s_frisor', 'FRISÖR', '#fbe9d0', RED), ('s_kond', 'KONDITORI', '#ffd9e6', '#8a2352'), ('s_tobak', 'TOBAK', '#e33b2e', '#fff3d8'), ('s_tvatt', 'TVÄTT', '#bfe8ff', '#1650a8'), ('s_las', 'LÅS &amp; NYCKLAR', '#ffe36e', INK), ('s_begr', 'BEGRAVNINGSBYRÅ', '#2a2440', '#e9e2ff', 1100),
          ('s_tand', 'TANDLÄKARE', '#e6fff4', '#0f7a55'), ('s_livs', 'LIVS', '#37b24a', '#fff9df', 600), ('s_blom', 'BLOMMOR', '#ffb3cf', '#2c6b2f'), ('s_optik', 'OPTIK', '#dff1ff', '#22306e', 700), ('s_skor', 'SKOR', '#ffdf9a', '#7a2f12', 600), ('s_radio', 'RADIO &amp; TV', '#ff7a2a', '#fff6de')]: box_sign(*a)
S['s_skola'] = (rect(0, 0, 1500, 200, '#e9dfc6') + rect(14, 14, 1472, 172, 'none', 0, f'stroke="{INK}" stroke-width="12"') + fat('SLASKKÖPINGS SKOLA', 750, 148, 130, INK, 1340, font='Georgia'), 1500, 200)
S['s_radhus'] = (rect(0, 0, 900, 170, '#e0b13a') + rect(12, 12, 876, 146, '#5a1e2c') + fat('RÅDHUS', 450, 130, 120, '#ffd666', 560, font='Georgia'), 900, 170)
S['s_korv'] = (rect(0, 0, 1100, 190, INK) + rect(12, 12, 1076, 166, '#ffce3a') + fat('KORV MED BRÖD', 550, 144, 136, RED, 960, '#fff7df', 10), 1100, 190)
S['klocka'] = (circ(300, 300, 296, INK) + circ(300, 300, 266, '#fff0c4') + ''.join(g(rect(-9, -240, 18, 52 if i % 3 == 0 else 30, INK), 300, 300, i * 30) for i in range(12)) + g(rect(-13, -150, 26, 170, INK, 13), 300, 300, 352) + g(rect(-9, -220, 18, 245, INK, 9), 300, 300, 55) + circ(300, 300, 24, HOT), 600, 600)
S['v_rail'] = (path('M200,14L388,350L12,350Z', RED, INK, 16) + path('M200,72L336,322L64,322Z', '#ffd84a') + path('M90,300L310,250', 'none', INK, 14) + circ(196, 150, 22, INK) + path('M196,170L180,216L222,240L214,270M180,216L160,262M190,180L140,196M190,180L246,166', 'none', INK, 17), 400, 366)
S['v_forbud'] = (circ(200, 200, 194, INK) + circ(200, 200, 180, RED) + circ(200, 200, 136, '#ffe9b8') + g(lift(INK, None), 200, 206, 0, .95) + g(rect(-16, -150, 32, 300, RED), 200, 200, -45), 400, 400)
S['v_ratta'] = (rect(0, 0, 400, 400, INK, 30) + rect(14, 14, 372, 372, '#1d5fd1', 22) + path('M200,50L350,340L50,340Z', '#fff') + g(rat(), 200, 240, 0, .82), 400, 400)

K = .75  # ritas i tre fjärdedels storlek så att allt ryms på 4096 x 4096
def build():
    jobs = []; done = {}; W = H = 4096; x = y = 6; row = 0; pos = {}
    size = {n: (round(w * K), round(h * K)) for n, (_, w, h) in S.items()}
    for n in sorted(S, key=lambda n: -size[n][1]):
        w, h = size[n]
        if x + w + 12 > W: x = 6; y += row + 12; row = 0
        pos[n] = (x, y, w, h); x += w + 12; row = max(row, h)
    assert y + row < H, y + row
    for n, (b, w, h) in S.items():
        if b.startswith('<'): jobs.append((f'{OUT}/town_{n}.png', b, w, h, *size[n], None)); done[n] = f'{OUT}/town_{n}.png'
        else: done[n] = b
    render(jobs, 6)
    A = Image.new('RGBA', (W, H), (18, 14, 34, 0))
    for n, (px, py, w, h) in pos.items():
        im = Image.open(done[n]).convert('RGBA').resize((w, h), Image.LANCZOS); bg = Image.new('RGBA', im.size, (18, 14, 34, 255)); bg.alpha_composite(im); bg.putalpha(im.getchannel('A')); A.paste(bg, (px, py))
    A.save(f'{ROOT}/assets/textures/town_atlas.png')
    json.dump({n: [px / W, py / H, w / W, h / H, w / h] for n, (px, py, w, h) in pos.items()}, open(f'{ROOT}/data/town_atlas.json', 'w'), indent=0)
    print('höjd använd', y + row)
build()
