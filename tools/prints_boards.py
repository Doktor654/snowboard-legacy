"""Brädornas tryck, liggande 1560 x 300 mm. Bindningarna täcker ovansidan vid x 400-580 och 980-1160."""
from prints_art import *
W, H = 1560, 300
def bg(c): return rect(0, 0, W, H, c)
def wide(s, c, y=262, size=300, w=1330, x=780, **k): return fat(s, x, y, size, c, w, **k)
def stars(c, seed, n=40):
    R = random.Random(seed); return ''.join(star(R.uniform(0, W), R.uniform(0, H), R.uniform(3, 9), c) for _ in range(n))
B = {}
# 0 Rat Bones (Slask): rökande råtta mellan bindningarna, gnagda kanter
B[0] = (bg('#232225') + half(0, 150, W, 150, '#39363a', 11, .4, 4.6) + g(''.join(blob(i * 40, 0, 26, 17, RED, i) + blob(i * 40, 300, 26, 17, RED, i + 50) for i in range(40))) + g(rat('#c9c1ad', RED, smk='#8a8480'), 780, 150, 0, 1.12) + g(fat('RAT', 0, 0, 190, BONE, 270), 205, 218, 0, 1, None, 'grunge') + g(fat('BONES', 0, 0, 190, BONE, 300), 1360, 218, 0, 1, None, 'grunge'),
        bg(RED) + g(wide('SLASK', '#1a1919', x=690, w=1260), f='grunge') + drips(90, 1290, 262, '#1a1919', 16, 6, 38, 13, 2) + g(rat('#e8e0cc', '#1a1919', smk=BONE), 1462, 160, 0, .78))
# 1 Checkout (Hagel): böljande schack, prislapp med streckkod, kvitto under
def warp(c, n=26):
    o = ''; s = 60
    f = lambda i, j: (i * s + 26 * math.sin(j * 1.1 + i * .35), j * 50 + 22 * math.sin(i * .62 + j * .4))
    for i in range(-1, n + 1):
        for j in range(-1, 7):
            if (i + j) % 2: o += 'M' + 'L'.join('%.1f,%.1f' % f(a, b) for a, b in ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1))) + 'Z'
    return path(o, c)
B[1] = (bg('#1b1b1d') + warp(BONE) + g(rect(-185, -105, 370, 210, INK, 16) + rect(-175, -95, 350, 190, MUST, 10) + circ(-148, -66, 10, INK) + fat('HAGEL', 14, 26, 100, INK, 290) + barcode(-150, 34, 190, 44) + fat('99:-', 112, 78, 46, RED) + tag('NEVER PAID', 30, -66, 15, INK, 3.4), 780, 150, -4) + ''.join(g(rect(-60, -34, 120, 68, RED, 34, f'stroke="{INK}" stroke-width="6"') + fat('REA', 0, 21, 56, BONE), x, y, r) for x, y, r in ((190, 92, 12), (1385, 205, -9))),
        bg('#ece6d6') + ''.join(mono(a, 60, 40 + 26 * i, 24, INK, an='start') + mono(b, 470, 40 + 26 * i, 24, INK, an='end') for i, (a, b) in enumerate([('HAGEL AB', ''), ('1 BOARD', '0:-'), ('1 KORV M BRÖD', '25:-'), ('3 FOLKÖL', '36:-'), ('1 LIFTKORT', 'NEJ'), ('PLÅSTER', '19:-'), ('ATT BETALA', '80:-')])) + rect(56, 206, 420, 3, INK) + barcode(60, 232, 410, 48) + g(rect(520, 18, 1000, 264, INK, 0) + fat('CHECK', 770, 242, 262, MUST, 460) + fat('OUT', 1290, 242, 262, BONE, 400), f='rough'))
# 2 First Tracks (Knuckle): solnedgång i ränder, berg, ett ensamt spår
sun = ['#5a2a4c', '#8c3350', '#c8482a', '#e0702a', '#e8992f', '#efc25a']
def peaks(c, c2, y, seed, h=120):
    R = random.Random(seed); X = 0; o = ''; s = ''
    while X < W + 100: w = R.uniform(150, 260); t = h * R.uniform(.6, 1); o += path(f'M{X - w * .3:.0f},{y}L{X + w / 2:.0f},{y - t:.0f}L{X + w * 1.3:.0f},{y}Z', c); s += path(f'M{X + w / 2:.0f},{y - t:.0f}L{X + w * .5 - w * .24:.0f},{y - t * .70:.0f}l{w * .10:.0f},-4l{w * .07:.0f},16l{w * .09:.0f},-18l{w * .10:.0f},14l{w * .12:.0f},{t * .02:.0f}Z', c2); X += w * .8
    return o + s
B[2] = (''.join(rect(0, i * 36, W, 38, c) for i, c in enumerate(sun)) + circ(780, 178, 118, '#f6e3a4') + ''.join(rect(640, y, 280, 3 + i * 2.2, sun[min(5, i)]) for i, y in enumerate((112, 132, 150, 168, 186))) + g(peaks('#2a2140', BONE, 262, 5, 150), f='rough') + rect(0, 246, W, 60, BONE) + path('M0,296C200,240 300,300 480,272S760,250 880,280S1200,252 1560,290', 'none', '#8a9fb0', 6) + path('M0,303C200,247 300,307 480,279S760,257 880,287S1200,259 1560,297', 'none', '#8a9fb0', 3) + tag('FIRST', 205, 118, 74, BONE, 13, 4, st='#2a2140', sw=9) + tag('TRACKS', 1345, 118, 60, BONE, 13, 6, st='#2a2140', sw=9),
        bg('#2a2140') + ''.join(circ(1180, 330, r, c) for r, c in zip((760, 640, 520, 400, 280, 160), sun)) + g(wide('KNUCKLE', BONE, 240, 262, 1400, st='#2a2140', sw=22), f='grunge') + tag('UP BEFORE THE LIFTS', 1180, 294, 22, '#2a2140', 5))
# 3 Rust Never Sleeps: plåt, nitar, schablon
def rusty(c1, c2, seed): return bg(c1) + ''.join(blob(random.Random(seed + i).uniform(0, W), random.Random(seed * 3 + i).uniform(0, H), random.Random(i).uniform(30, 130), random.Random(i + 9).uniform(12, 40), c2[i % len(c2)], seed + i, 13, random.Random(i).uniform(-20, 20)) for i in range(60))
def rivets(xs, ys=(24, 276)): return ''.join(circ(x + 2, y + 3, 10, '#2a140c') + circ(x, y, 9, '#b98a62') + circ(x - 3, y - 3, 3, '#e8cfa8') for x in xs for y in ys)
def stencil(s, x, y, size, c, w): return g(fat(s, x, y, size, c, w), f='grunge')
B[3] = (g(rusty('#7d3b1f', ['#a5542a', '#64290f', '#c4753a', '#8c4522'], 3), f='rough') + ''.join(rect(x, 0, 5, H, '#33160b') for x in (392, 1168)) + rivets(list(range(30, 380, 85)) + list(range(410, 1160, 82)) + list(range(1190, 1550, 85))) + stencil('RUST', 200, 212, 170, '#efe4cc', 270) + g(flames(0, 0, 330, 150, '#e8992f', 6, 4) + flames(20, 0, 290, 105, '#f3d267', 6, 9), 615, 262, 0, 1, None, 'rough') + stencil('NEVER', 1362, 138, 104, '#efe4cc', 260) + stencil('SLEEPS', 1362, 246, 104, '#efe4cc', 260) + stencil('03', 780, 100, 70, '#33160b', 80),
        g(rusty('#2b1a12', ['#3a2216', '#1f120c', '#4d2c1a'], 11), f='rough') + g(fat('RUST', 780, 268, 320, '#d8763a', 1380), f='grunge') + ''.join(path(f'M{x},{y}l{l},{d}', 'none', '#f0d9b0', 2) for x, y, l, d in ((200, 60, 170, 8), (640, 240, 230, -12), (1100, 90, 260, 14), (380, 170, 120, 5))) + rivets(range(40, 1560, 148)))
# 4 Send Help: hand ur lavinen, SOS-remsor
def sos(c, a=-24): return ''.join(g(rect(0, -40, 52, 400, c), x, 0, 24) for x in range(-100, 1800, 128))
B[4] = (bg('#19191d') + sos(PINK) + rect(400, 0, 760, H, '#19191d') + rect(400, 0, 8, H, BONE) + rect(1152, 0, 8, H, BONE) + g(buried(INK, PINK, '#f1f4f4'), 780, 178, 0, 1.42) + g(rect(-150, -70, 300, 140, '#19191d', 0), 200, 150) + tag('SEND', 210, 200, 96, BONE, 22, 3) + g(rect(-150, -70, 300, 140, '#19191d', 0), 1370, 150) + tag('HELP', 1350, 200, 96, BONE, 22, 8),
        bg(PINK) + g(fat('SEND', 385, 252, 298, '#19191d', 660) + fat('HELP', 1165, 252, 298, BONE, 700, st='#19191d', sw=16), f='grunge') + tag('LAST SEEN: THE BAR', 780, 291, 24, '#19191d', 5))
# 5 Backwards: två halvor som speglar varandra, pilar åt fel håll
def arrows(c, d): return ''.join(path(f'M{x},{y}l{40 * d},36l{-40 * d},36l{22 * d},0l{40 * d},-36l{-40 * d},-36Z', c) for x in range(20, 760, 74) for y in (30, 114, 198))
half5 = lambda a, b: rect(0, 0, 780, H, a) + arrows(b, -1)
B[5] = (half5('#2b2350', '#3b3170') + g(half5(MUST, '#e2b849'), 1560, 0, 0, -1, 1) + fat('BACK', 200, 215, 180, MUST, 330) + g(fat('BACK', 0, 65, 180, '#2b2350', 330), 1360, 150, 180) + clip(rect(600, 0, 180, H, INK), g(can(RED, BONE, t1='BÄRS', t2='WARDS'), 780, 150, 0, 1.25)) + g(clip(rect(600, 0, 180, H, INK), g(can('#2b2350', BONE, t1='BACK', t2='WARDS'), 780, 150, 0, 1.25)), 1560, 300, 180),
        half5(MUST, '#c0922a') + g(half5('#2b2350', '#1e183c'), 1560, 0, 0, -1, 1) + g(fat('RÅTTA', 390, 262, 250, '#2b2350', 690), f='grunge') + g(g(fat('RÅTTA', 0, 112, 250, MUST, 690), f='grunge'), 1170, 150, 180))
# 6 Folköl (Hagel): hela brädan är en burk
def wheat(x, y, k, r, c): return g(''.join(ell(sg * 9, -i * 15, 5, 11, c, f'transform="rotate({sg * 28} {sg * 9} {-i * 15})"') for i in range(8) for sg in (-1, 1)) + path('M0,20L0,-118', 'none', c, 3.5), x, y, r, k)
B[6] = (bg('#1f5a3d') + rect(0, 0, W, 26, '#c9ccd0') + rect(0, 274, W, 26, '#c9ccd0') + rect(0, 32, W, 6, MUST) + rect(0, 262, W, 6, MUST) + ell(780, 150, 190, 108, MUST) + ell(780, 150, 180, 99, BONE) + ell(780, 150, 168, 88, 'none', f'stroke="{RED}" stroke-width="3"') + fat('FOLKÖL', 780, 186, 80, RED, 260) + mono('HAGEL BRYGGERI 03', 780, 212, 20, INK) + fat('LJUMMEN SEDAN START', 780, 97, 20, '#1f5a3d') + fat('3,5%', 200, 212, 170, BONE, 280, st='#123524', sw=12) + wheat(60, 230, 1.1, -14, MUST) + wheat(348, 230, 1.1, 14, MUST) + g(can('#1f5a3d', BONE), 1370, 150, 90, 1.25) + ''.join(circ(random.Random(i).uniform(1200, 1550), random.Random(i + 40).uniform(50, 250), random.Random(i + 80).uniform(3, 8), '#8fc7a6') for i in range(26)),
        bg(MUST) + ''.join(circ(random.Random(i).uniform(0, W), random.Random(i + 700).uniform(80, 300), random.Random(i + 80).uniform(3, 15), '#f0cf6c') for i in range(120)) + path('M0,0H1560V52' + ''.join(f'q-26,{40 + 22 * ((i * 7) % 3)} -52,0' for i in range(30)) + 'Z', '#f7f1de', INK, 6) + g(fat('BÄRS', 700, 282, 214, INK, 1180), f='grunge') + g(can(RED, BONE, t1='BÄRS'), 1440, 186, 8, 1.0) + fat('DRINK LATER. RIDE NOW.', 780, 38, 32, INK))
# 7 Last Smoke (Fimp): brädan är en cigarett, paketet under
B[7] = (rect(0, 0, 470, H, '#d59a4c') + ''.join(blob(random.Random(i).uniform(0, 460), random.Random(i + 5).uniform(0, 300), 9, 4, ['#b87c33', '#e6b56d'][i % 2], i, 7, i * 31) for i in range(210)) + rect(470, 0, 10, H, '#c9a227') + rect(488, 0, 4, H, '#c9a227') + rect(492, 0, 870, H, '#f3eee1') + ''.join(rect(x, 0, 1.6, H, '#dcd5c3') for x in range(520, 1350, 22)) + tag('SISTA', 780, 134, 56, INK, 9, 5) + tag('CIGGEN', 780, 208, 56, INK, 9, 7) + mono('(I PROMISE)', 780, 246, 24, RED) + g(rect(1345, -10, 60, 320, '#3b3836') + rect(1392, -10, 180, 320, '#6d6a68') + ''.join(blob(random.Random(i).uniform(1395, 1560), random.Random(i + 5).uniform(0, 300), 26, 15, ['#a7a3a0', '#d9d6d2', '#4b4846', ORNG, '#f3c04a'][i % 5], i, 9) for i in range(66)), f='rough') + g(rect(1340, -10, 16, 320, ORNG) + rect(1334, -10, 8, 320, '#f3c04a'), f='rough') + smoke(1330, 60, .9, '#b7b1a6', 7),
        bg(BONE) + path('M0,0H620L470,300H0Z', RED) + path('M640,0H680L530,300H490Z', RED) + fat('FIMP', 255, 214, 200, BONE, 370) + mono('20 HALVA', 230, 262, 34, BONE) + rect(740, 26, 780, 248, INK) + rect(750, 36, 760, 228, '#ffffff') + fat('ATT ÅKA HÄR KAN', 1130, 108, 74, INK, 700) + fat('ALLVARLIGT SKADA', 1130, 180, 74, INK, 700) + fat('DITT JOBB', 1130, 252, 74, INK, 420))
# 8 Helvete: svartmetall
B[8] = (bg('#111113') + g(''.join(path(f'M{x},300L{x + 14},{300 - h}L{x + 30},{300 - h * .55:.0f}L{x + 42},{300 - h * .9:.0f}L{x + 60},300Z', '#2b2b30') for x, h in ((i * 46, 60 + (i * 53) % 110) for i in range(35)))) + circ(780, 150, 128, '#d9d6cc') + ''.join(circ(780 + a, 150 + b, r, '#c2beb2') for a, b, r in ((-50, -40, 24), (30, 40, 34), (52, -52, 14), (-30, 60, 12))) + path('M650,278L676,178L690,278ZM694,278L722,128L754,278ZM764,278L786,196L806,278ZM812,278L842,112L876,278ZM880,278L902,190L918,278Z', '#111113') + metal('FY', 200, 195, 120, '#d9d6cc', 3) + metal('FAN', 1365, 195, 110, '#d9d6cc', 5),
        bg('#d9d6cc') + metal('HELVETE', 780, 235, 190, '#111113', 12))
# 9 Ransom: utklippta bokstäver på tidningspapper
def ransom(s, x, y, h, seed, W_=None):
    R = random.Random(seed); o = ''; X = 0; L = []
    for ch in s:
        if ch == ' ': X += h * .35; continue
        f, k = R.choice([('Impact', .52), ('Arial Black', .74), ('Courier New', .64), ('Georgia', .72), ('Times New Roman', .70), ('Comic Sans MS', .66)]); hh = h * R.uniform(.84, 1.14); w = hh * k * (.55 if ch in 'I!' else 1.3 if ch in 'MWÅ' else 1); c, b = R.choice([(INK, '#f7f3e8'), ('#f7f3e8', INK), (INK, MUST), ('#f7f3e8', RED), (INK, '#c9d3d6'), ('#f7f3e8', TEAL), (INK, '#e7a9b0')])
        L.append((X + w / 2, R.uniform(-.07, .07) * h, w, hh, ch, f, c, b, R.uniform(-7, 7))); X += w + h * .05
    for a, b_, w, hh, ch, f, c, b, r in L: o += g(path(f'M{-w / 2 - 3},{-hh / 2 + 2}L{w / 2 + 2},{-hh / 2 - 3}L{w / 2 + 4},{hh / 2 + 1}L{-w / 2 - 1},{hh / 2 + 4}Z', '#00000055', ex='transform="translate(4 5)"') + path(f'M{-w / 2 - 3},{-hh / 2 + 2}L{w / 2 + 2},{-hh / 2 - 3}L{w / 2 + 4},{hh / 2 + 1}L{-w / 2 - 1},{hh / 2 + 4}Z', b) + f'<text x="0" y="{hh * .31:.1f}" text-anchor="middle" font-family="{f}" font-weight="bold" font-size="{hh * .86:.1f}" fill="{c}">{ch}</text>', x - X / 2 + a, y + b_, r)
    return o
def news(c, c2, seed):
    R = random.Random(seed); Wd = 'SNÖKAOS I HELA LANDET POLISEN SÖKER VITTNEN LIFTEN STOD STILL RÅTTOR I VÄRMESTUGAN KORVEN SLUT ÅKARE VÄGRADE GÅ HEM INGEN VET VARFÖR'.split(); o = rect(0, 0, W, H, c)
    for x in range(8, W, 172):
        y = 10
        while y < H:
            if R.random() < .18: o += fat(' '.join(R.sample(Wd, 2)), x, y + 26, 25, c2, 158, an='start', font='Georgia'); y += 33
            else: o += f'<text x="{x}" y="{y + 9}" font-family="Georgia" font-size="9.5" fill="{c2}" textLength="158" lengthAdjust="spacingAndGlyphs">{" ".join(R.sample(Wd, 5)).lower()}</text>'; y += 11.5
    return o
B[9] = (news('#d8d0bd', '#6b655a', 4) + ransom('GIVE', 200, 85, 118, 3) + ransom('SNOW', 200, 215, 112, 5) + ransom('OR', 780, 80, 112, 8) + ransom('ELSE', 780, 210, 128, 13) + ransom('NO', 1365, 85, 118, 15) + ransom('COPS', 1365, 215, 112, 17),
        bg(RED) + g(ransom('WE HAVE YOUR LIFT PASS', 0, 0, 100, 21), 780, 84) + g(ransom('BRING 3 KORV + 1 BÄRS', 0, 0, 100, 33), 780, 216))
# 10 Tape Job: spräckt bräda lagad med silvertejp
B[10] = (bg('#c98d4a') + ''.join(path(f'M0,{y}C300,{y + 9 * math.sin(y)} 900,{y - 12 * math.cos(y)} 1560,{y + 5}', 'none', ['#a86f31', '#dba766', '#8f5b26'][int(y) % 3], 2.4) for y in range(3, 300, 8)) + path('M590,0L640,70L610,120L690,190L660,240L700,300', 'none', '#3a220d', 9) + path('M1180,0L1210,90L1175,150L1230,300', 'none', '#3a220d', 7) + tape(780, 78, 470, 92, -4, '#a9adb0', 2) + tape(790, 214, 500, 92, 5, '#9da1a5', 5) + tape(200, 150, 330, 100, -9, '#a9adb0', 7) + tape(1370, 100, 330, 88, 7, '#a9adb0', 9) + tape(1390, 226, 300, 80, -5, '#9da1a5', 12) + tag('FUNKAR ÄN', 784, 98, 38, INK, 8, 4) + tag('(TYP)', 800, 240, 44, INK, 9, 6) + tag('GNAG', 200, 176, 54, INK, 11, 9) + tag('RIDE IT', 1372, 124, 40, INK, 8, 3) + tag('TILL IT DIES', 1392, 244, 28, INK, 6, 5),
        bg('#a4a8ab') + ''.join(tape(x, 150 + 6 * (i % 2), 224, 330, 90 + (i % 3 - 1) * 2, ['#a9adb0', '#b4b8ba', '#999da1'][i % 3], i) for i, x in enumerate(range(20, 1600, 172))) + g(fat('GNAG', 780, 266, 310, INK, 1300), f='grunge') + pin(1440, 60, 1.1, 14) + pin(120, 250, 1, -30))
# 11 Duvslag: duvan med guldkedja
B[11] = (bg('#6f7f92') + ''.join(rect(x, 0, 74, H, '#7c8da1') for x in range(0, W, 148)) + half(0, 0, W, 130, '#5a687a', 12, .5, 5, False) + circ(780, 150, 142, MUST) + ''.join(path(f'M780,150L{780 + 142 * math.cos(a):.0f},{150 + 142 * math.sin(a):.0f}L{780 + 142 * math.cos(a + .16):.0f},{150 + 142 * math.sin(a + .16):.0f}Z', '#e6c063') for a in [i * .3142 for i in range(20)]) + g(pigeon(), 784, 150, 0, 1.22) + g(fat('DUV', 0, 0, 180, BONE, 270, st=INK, sw=16), 200, 214) + g(fat('SLAG', 0, 0, 180, BONE, 280, st=INK, sw=16), 1368, 214),
        bg('#3f8a63') + ''.join(g(pigeon(), 120 + i * 190, 158 + 14 * (i % 2), (-6, 5, -3, 8)[i % 4], .92) for i in range(8)) + rect(0, 262, W, 38, INK) + fat('THE PARK IS OURS  +  THE PARK IS OURS  +  THE PARK IS OURS  +  THE PARK IS OURS', 780, 292, 30, MUST, 1530))
# 12 Ej i trafik: bussens skylt i lysande prickar
def dots(s, x, y, px, c, off):  # punktskrift ur det egna alfabetet
    cols = []; F5 = {'E': '11111 10000 10000 11110 10000 10000 11111', 'J': '00111 00010 00010 00010 00010 10010 01100', 'I': '111 010 010 010 010 010 111', 'T': '11111 00100 00100 00100 00100 00100 00100', 'R': '11110 10001 10001 11110 10100 10010 10001', 'A': '01110 10001 10001 11111 10001 10001 10001', 'F': '11111 10000 10000 11110 10000 10000 10000', 'K': '10001 10010 10100 11000 10100 10010 10001', 'S': '01111 10000 10000 01110 00001 00001 11110', 'O': '01110 10001 10001 10001 10001 10001 01110', 'U': '10001 10001 10001 10001 10001 10001 01110', 'L': '10000 10000 10000 10000 10000 10000 11111', 'N': '10001 11001 10101 10011 10001 10001 10001', '4': '00010 00110 01010 10010 11111 00010 00010', '2': '01110 10001 00001 00110 01000 10000 11111', ' ': '00 00 00 00 00 00 00', '0': '01110 10001 10011 10101 11001 10001 01110', 'V': '10001 10001 10001 10001 10001 01010 00100', 'H': '10001 10001 10001 11111 10001 10001 10001', 'M': '10001 11011 10101 10101 10001 10001 10001'}
    for ch in s: r = F5[ch].split(); cols += [[r[j][i] == '1' for j in range(7)] for i in range(len(r[0]))] + [[False] * 7]
    cols = cols[:-1]; X = x - len(cols) * px / 2; on = of = ''
    for i, cc in enumerate(cols):
        for j, v in enumerate(cc): q = f'M{X + (i + .5) * px - px * .4:.1f},{y + (j - 3) * px:.1f}a{px * .4:.1f},{px * .4:.1f} 0 1 0 {px * .8:.1f},0a{px * .4:.1f},{px * .4:.1f} 0 1 0 {-px * .8:.1f},0'; on += q if v else ''; of += '' if v else q
    return path(of, off) + path(on, c)
B[12] = (bg('#c23a2a') + rect(0, 250, W, 50, BONE) + rect(0, 238, W, 8, BONE) + rect(590, 20, 380, 208, INK, 14) + dots('EJ I', 780, 74, 11, '#ffb52e', '#2c2622') + dots('TRAFIK', 780, 170, 10, '#ffb52e', '#2c2622') + rect(40, 34, 320, 190, SKY, 20, f'stroke="{INK}" stroke-width="10"') + path('M120,44L70,214M210,44L160,214', 'none', '#ffffff', 14, 'opacity=".45"') + g(pigeon(), 215, 146, 0, .72) + rect(1200, 34, 320, 190, SKY, 20, f'stroke="{INK}" stroke-width="10"') + g(rat('#8d8a86', TEAL), 1360, 138, 0, .78) + fat('SLASKTRAFIKEN', 780, 288, 34, INK, 300) + fat('LINJE 4', 200, 288, 34, INK) + fat('INGEN BILJETT', 1360, 288, 34, INK),
        bg('#19181a') + dots('SISTA TUREN HEM', 780, 105, 17, '#ffb52e', '#2a2522') + rect(0, 196, W, 104, BONE) + ''.join(g(rect(0, 0, 40, 160, '#c23a2a'), x, 190, 30) for x in range(-40, 1700, 92)) + rect(420, 206, 720, 84, BONE) + fat('NEVER ON TIME', 780, 276, 80, INK, 660))
# 13 Skitsamma: slem som rinner och en vante som säger sitt
B[13] = (bg(PURP) + half(0, 40, W, 260, '#4a3470', 13, .5, 5.4) + g(path('M0,0H1560V60' + ''.join(f'c-6,0 -8,{30 + (i * 37) % 90} -20,{30 + (i * 37) % 90}s-14,{-(30 + (i * 37) % 90)} -20,{-(30 + (i * 37) % 90)}h-12' for i in range(30)) + 'V0Z', SLIME, '#22301a', 8)) + ''.join(ell(1546 - i * 52, 40, 3, 13, '#d8f0a8') for i in range(30)) + g(finger(INK, PINK, BONE), 780, 172, 0, 1.12) + tag('SKIT', 210, 246, 84, BONE, 19, 6, st='#22182f', sw=14) + tag('SAMMA', 1345, 244, 68, BONE, 17, 9, st='#22182f', sw=14),
        bg(SLIME) + g(tag('WHATEVER', 780, 250, 200, '#22182f', 40, 2), f='rough') + splat(90, 60, 34, PURP, 3) + splat(1470, 226, 30, PURP, 8))

# ---------------- 14-18: rena brädor, en färg eller två, en tunn linje och ett litet märke
NAVY, SKYB, PINE, COBALT = '#26324c', '#8fb4cc', '#2b4a3b', '#2a4cab'
def slant(s, x, y, a=-12): return f'<g transform="translate({x} {y}) skewX({a})">{s}</g>'
# 14 Bone Line (Slask)
B[14] = (bg(BONE) + rect(0, 204, W, 6, RED) + fat('SLASK', 780, 172, 74, INK, 186),
         bg(RED) + rect(0, 232, W, 6, BONE) + fat('SLASK', 780, 192, 132, BONE, 330))
# 15 Half and Half (Hagel)
B[15] = (rect(0, 0, W, 150, SKYB) + rect(0, 150, W, 150, NAVY) + rect(0, 146, W, 8, BONE) + circ(780, 150, 62, BONE) + flake(780, 150, 43, NAVY, 8),
         bg(NAVY) + rect(0, 0, 520, H, SKYB) + rect(516, 0, 8, H, BONE) + fat('HAGEL', 1010, 184, 92, BONE, 236))
# 16 Birch (Gnag): ljust trä med svarta spetsar
def grain(c, cols, seed=5):
    R = random.Random(seed); return bg(c) + ''.join(path(f'M0,{y}C{R.uniform(300, 500):.0f},{y + R.uniform(-9, 9):.1f} {R.uniform(900, 1200):.0f},{y + R.uniform(-9, 9):.1f} {W},{y + R.uniform(-4, 4):.1f}', 'none', cols[i % len(cols)], R.uniform(1, 2.4)) for i, y in enumerate(range(6, 300, 12)))
B[16] = (grain('#dcbf92', ['#d0af7e', '#e5cca4', '#cda977']) + rect(0, 0, 210, H, INK) + rect(1350, 0, 210, H, INK) + rect(224, 0, 6, H, INK) + rect(1330, 0, 6, H, INK) + g(rect(-84, -32, 168, 64, INK, 4) + fat('GNAG', 0, 22, 56, MUST, 138), 780, 150),
         grain('#dcbf92', ['#d0af7e', '#e5cca4', '#cda977']) + rect(0, 0, W, 78, INK) + rect(0, 222, W, 78, INK) + fat('GNAG', 780, 186, 92, INK, 230))
# 17 Pine Line (Duvslag): en tunn linje runt om
B[17] = (bg(PINE) + rect(74, 62, 1412, 176, 'none', 88, f'stroke="{MUST}" stroke-width="6"') + fat('DUVSLAG', 780, 172, 58, BONE, 212),
         bg(MUST) + g(pigeon(), 772, 140, 0, 1.0))
# 18 Lights Out: svart ovansida, röd belag
B[18] = (bg('#1d1d20') + rect(733, 103, 94, 94, RED, 3) + fat('FAN', 780, 172, 56, BONE, 70),
         bg(RED) + fat('FAN VAD KALLT', 780, 188, 100, '#1d1d20', 560))
# ---------------- 19-21: en enda jättelogga längs hela brädan
# 19 Big Slask
def run(x, w, l, y=204): return path(f'M{x - w * .95},{y}C{x - w * .5},{y + l * .12:.1f} {x - w * .42},{y + l * .3:.1f} {x - w * .4},{y + l * .75:.1f}C{x - w * .7},{y + l} {x + w * .7},{y + l} {x + w * .4},{y + l * .75:.1f}C{x + w * .42},{y + l * .3:.1f} {x + w * .5},{y + l * .12:.1f} {x + w * .95},{y}Z', TEAL)
B[19] = (bg(TEAL) + fat('SLASK', 780, 268, 300, BONE, 1340),
         bg(BONE) + fat('SLASK', 780, 212, 236, TEAL, 1340) + ''.join(run(*q) for q in ((215, 21, 74), (292, 15, 44), (440, 21, 66), (524, 14, 38), (642, 21, 76), (846, 16, 46), (985, 21, 70), (1080, 15, 40), (1232, 20, 62), (1424, 15, 48))))
# 20 Big Hagel
B[20] = (bg(COBALT) + slant(fat('HAGEL', 0, 0, 296, BONE, 1280), 780 - 24, 267),
         bg(BONE) + slant(fat('HAGEL', 0, 0, 296, COBALT, 1280), 780 - 24, 267))
# 21 Big Grin (Gnag): hela belaget är läppar, med flinet tvärs över
def mouth(line, teeth, gold):
    m = 'M96,118C400,34 1160,34 1464,118C1330,262 1060,266 780,266C500,266 230,262 96,118Z'; T = lambda x, y, c: rect(x - 50, y, 100, 116, c, 20, f'stroke="{line}" stroke-width="8"')
    o = rect(60, 20, 1440, 260, line) + ''.join(T(x, 34, gold if x == 640 else teeth) for x in range(140, 1480, 100)) + ''.join(T(x, 162, teeth) for x in range(190, 1400, 100) if x != 990)
    return clip(path(m), o) + path(m, 'none', line, 11) + path('M66,96C74,116 74,132 64,150M1494,96C1486,116 1486,132 1496,150', 'none', line, 9)
B[21] = (bg(BONE) + fat('GNAG', 780, 268, 300, RED, 1290),
         bg(RED) + mouth(INK, '#f3ead0', '#e0b13a'))
# ---------------- 22-25: saker som inte är brädor
from prints_rides import R_
B.update(R_)
