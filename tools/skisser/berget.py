"""Skiss av bana 3, det opistade berget. Kör: python tools/skisser/berget.py -> shots/berget_skiss.png"""
import sys, random, os
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
from prints_lib import render
R = random.Random(7); K = '#0b0a14'; S = '#eef5ff'; SH = '#b9d0f5'; P = '#ff2f70'; C = '#12a5d8'; Y = '#ffc52e'; B = '#1d7fe0'; O = '#e08a00'; G = '#5d6480'; o = ''
pt = lambda p: ' L'.join(f'{x:.0f},{y:.0f}' for x, y in p)
def line(p, c, w, e=''): return f'<path d="M{pt(p)}" fill="none" stroke="{c}" stroke-width="{w}" stroke-linejoin="round" stroke-linecap="round" {e}/>'
def poly(p, f, st=5): return f'<path d="M{pt(p)}Z" fill="{f}" stroke="{K}" stroke-width="{st}" stroke-linejoin="round"/>'
def path(d, f='none', c=K, w=5, e=''): return f'<path d="{d}" fill="{f}" stroke="{c}" stroke-width="{w}" stroke-linejoin="round" stroke-linecap="round" {e}/>'
def text(t, x, y, s, f='#fff', fam='Impact', e='', a='start'): return f'<text x="{x}" y="{y}" font-family="{fam}" font-size="{s}" fill="{f}" text-anchor="{a}" {e}>{t}</text>'
def num(n, x, y, c=P): return f'<circle cx="{x}" cy="{y}" r="20" fill="{c}" stroke="#fff" stroke-width="4"/>' + text(n, x, y + 9, 26, a='middle')
def tree(x, y, h): return poly([(x - h * .30, y), (x, y - h), (x + h * .30, y)], '#1f5a4c', 4) + poly([(x - h * .13, y - h * .56), (x, y - h), (x + h * .13, y - h * .56), (x + h * .03, y - h * .62)], S, 3)
def hut(x, y, w=92): return poly([(x, y), (x, y - w * .45), (x + w, y - w * .45), (x + w, y)], '#a3392c') + poly([(x - 12, y - w * .42), (x + w * .5, y - w * .95), (x + w + 12, y - w * .42)], S) + f'<rect x="{x + w * .36}" y="{y - w * .34}" width="{w * .26}" height="{w * .22}" fill="{Y}" stroke="{K}" stroke-width="4"/>'
def smooth(p):
    d = f'M{p[0][0]},{p[0][1]}'
    for i in range(len(p) - 1):
        a, b, c, e = p[max(i - 1, 0)], p[i], p[i + 1], p[min(i + 2, len(p) - 1)]; d += f' C{b[0] + (c[0] - a[0]) / 6:.0f},{b[1] + (c[1] - a[1]) / 6:.0f} {c[0] - (e[0] - b[0]) / 6:.0f},{c[1] - (e[1] - b[1]) / 6:.0f} {c[0]},{c[1]}'
    return d
o += '<defs><linearGradient id="g" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#1f6fd0"/><stop offset=".6" stop-color="#8fc9f2"/><stop offset="1" stop-color="#ffd9a0"/></linearGradient></defs><rect width="1920" height="1200" fill="url(#g)"/>'
# bergen bakom
for x, h in ((560, 210), (820, 270), (1110, 200), (1380, 250), (1660, 190), (1900, 240)): o += poly([(x - 420, 880), (x, 500 - h), (x + 420, 880)], '#8aa6d8', 4) + poly([(x - 68, 590 - h), (x, 500 - h), (x + 68, 590 - h), (x + 26, 568 - h), (x - 4, 596 - h), (x - 32, 570 - h)], S, 3)
# profilen
g = [(0, 205), (150, 200), (196, 212), (200, 262), (250, 300), (420, 372), (560, 414), (600, 418), (622, 448), (668, 452), (690, 484), (738, 488), (764, 520), (860, 540), (905, 590), (990, 606), (1050, 560), (1082, 552), (1086, 668), (1150, 716), (1330, 752), (1500, 786), (1560, 782), (1660, 800), (1920, 806)]
o += poly(g + [(1920, 860), (0, 860)], S, 7)
o += path('M1086,560 L1086,664 L1062,650 L1070,600 Z', G) + path('M200,216 L200,260 L184,246 Z', G, w=4)
o += ''.join(path(f'M{x},{y} q22,-34 46,0', SH, w=4) for x, y in ((604, 440), (672, 474), (742, 510)))
o += line([(250, 330), (400, 396), (560, 440)], SH, 7) + line([(300, 380), (470, 440)], SH, 7)
for x, y, h in ((1180, 728, 96), (1226, 736, 120), (1275, 744, 88), (1318, 752, 128), (1362, 760, 100), (1406, 768, 116), (1448, 778, 84)): o += tree(x, y, h)
o += hut(1530, 790)
o += path('M1700,802 L1920,806 L1920,822 L1690,820 Z', '#7cc6ea', w=4) + text('SJÖN', 1782, 794, 24, K)
# helikoptern som släpper av
o += path('M70,120 h70 q34,4 34,28 q0,22 -40,22 h-50 q-34,0 -34,-26 Z', P) + line([(60, 140), (6, 128)], K, 9) + line([(110, 118), (110, 98)], K, 7) + line([(30, 96), (190, 96)], K, 7) + path('M132,128 q26,4 28,20 h-28 Z', '#bfe6ff', w=3) + line([(70, 182), (160, 182)], K, 6)
# grottan, streckad genom berget
o += line([(930, 612), (990, 672), (1090, 720), (1168, 730)], '#6a3fd0', 9, 'stroke-dasharray="4 18"')
# åkare som flyger ut från klippan
o += line([(1082, 548), (1140, 520), (1210, 548), (1262, 610)], P, 6, 'stroke-dasharray="16 12"')
for i, (x, y) in enumerate(((250, 226), (420, 330), (690, 424), (950, 548), (1050, 508), (1318, 588), (1576, 672))): o += num(i + 1, x, y)
o += num('?', 1030, 746, '#6a3fd0')
o += text('BERGET', 250, 100, 92, '#fff', e=f'stroke="{K}" stroke-width="12" paint-order="stroke"') + text('ny bana 3, skiss 1. ca 1 400 m, helt opistat', 256, 146, 30, K, 'Segoe Print')
# ---------------------------------------------------------------- kartan uppifrån
o += '<rect x="0" y="832" width="1920" height="368" fill="#15132e"/>'
top = [(0, 905), (240, 884), (520, 872), (800, 890), (1000, 902), (1220, 876), (1500, 880), (1920, 908)]; bot = [(1920, 1094), (1500, 1112), (1220, 1120), (1000, 1088), (800, 1104), (520, 1122), (240, 1112), (0, 1090)]
o += path(smooth(top) + ' L1920,1094' + smooth(bot)[len('M1920,1094'):] + 'Z', S, w=7)
o += path('M196,892 C214,950 186,1030 204,1106', c=G, w=13)
for x, y, r in ((610, 930, 23), (662, 914, 28), (716, 938, 25), (770, 918, 21), (646, 966, 19), (742, 974, 22)): o += f'<ellipse cx="{x}" cy="{y}" rx="{r * 1.25}" ry="{r}" fill="{SH}" stroke="{K}" stroke-width="4"/>'
o += path('M880,1004 C930,966 1000,968 1052,1000', c=G, w=8) + path('M880,1052 C930,1030 1000,1030 1052,1050', c=G, w=8)
o += path('M1092,884 L1104,940 L1090,984 L1106,1012', c=G, w=16)
for _ in range(90): x, y = R.uniform(1190, 1470), R.uniform(900, 1090); o += f'<circle cx="{x:.0f}" cy="{y:.0f}" r="{R.choice((9, 11, 13))}" fill="#1f5a4c" stroke="{K}" stroke-width="3"/>' if abs(y - (994 + 12 * ((x - 1190) / 280))) > 24 and y < 1066 else ''
o += f'<rect x="1540" y="958" width="62" height="50" fill="#a3392c" stroke="{K}" stroke-width="5"/>' + line([(1540, 983), (1602, 983)], K, 4)
o += path('M1720,930 q110,-34 200,-10 v160 q-110,30 -200,0 q-36,-70 0,-150Z', '#7cc6ea', w=4)
dash = 'stroke-dasharray="22 13"'
o += path(smooth([(90, 948), (300, 926), (540, 928), (690, 930), (880, 928), (1060, 934), (1200, 928), (1330, 946), (1480, 930), (1700, 960)]), c=P, w=7, e=dash)
o += path(smooth([(90, 995), (320, 1004), (560, 1000), (800, 1012), (960, 1012), (1100, 1030), (1240, 996), (1450, 1004), (1570, 984), (1720, 990)]), c=B, w=7, e=dash)
o += path(smooth([(90, 1044), (190, 1050), (270, 1084), (350, 1040), (440, 1090), (530, 1044), (620, 1092), (710, 1046), (800, 1084), (930, 1068), (1060, 1070), (1170, 1098), (1280, 1078), (1390, 1096), (1500, 1062), (1610, 1080), (1720, 1036)]), c=O, w=7, e=dash)
o += line([(930, 1010), (1000, 1050), (1090, 1052), (1170, 1040)], '#6a3fd0', 8, 'stroke-dasharray="3 15"')
for i, (x, y) in enumerate(((150, 995), (420, 966), (700, 966), (965, 988), (1100, 960), (1330, 996), (1571, 940))): o += num(i + 1, x, y)
o += num('?', 1120, 1062, '#6a3fd0')
for x, t, u in ((26, 'Toppen', 'droppa från kanten'), (262, 'Stora fältet', 'orörd snö, fri carving'), (536, 'Kuddarna', 'studsa från sten till sten'), (806, 'Ravinen', 'naturlig halfpipe'), (1036, 'Klippan', 'största hoppet i spelet'), (1290, 'Skogen', 'smalt mellan granarna'), (1536, 'Stugan', 'hoppa över taket'), (1752, '? Grottan', 'hemlig genväg')): o += text(t, x, 1158, 29, '#fff' if t[0] != '?' else '#b79bff') + text(u, x, 1183, 18, '#b9c6ff', 'Segoe UI')
o += text('UPPIFRÅN', 26, 868, 27) + ''.join(line([(x, 859), (x + 54, 859)], c, 8) + text(t, x + 66, 866, 20, '#fff', 'Segoe UI') for x, c, t in ((1010, P, 'galet: klippor'), (1290, B, 'mitten: ravin och stuga'), (1636, O, 'lugnt: carva hela vägen')))
render([(os.path.abspath('shots/berget_skiss.png'), o, 1920, 1200, 1920, 1200, None)])
