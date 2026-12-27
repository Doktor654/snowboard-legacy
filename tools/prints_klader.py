"""Tryck till badrockarna och märken till björnfittan: python tools/prints_klader.py. Mått i mm, samma verktyg som de andra trycken.
r_<namn>_a = bröstet, _b = ryggen (bredden dras ihop 1,5 gånger på plagget). u_<namn>_map = runt emaljmärke, 100 x 100."""
import os
from prints_lib import render, ROOT
from prints_art import *
OUT = os.path.join(ROOT, 'assets', 'textures', 'wear'); NAVY, GULD = '#26324c', '#d3a33c'


def vapen(c, bg):  # sköld med snöslask, stjärnor över
    sk = 'M-26,-24H26V4C26,20 12,28 0,34C-12,28 -26,20 -26,4Z'
    return path(sk, bg, c, 3.4) + clip(path(sk, c), rect(-30, 6, 60, 40, c) + path('M-30,8q6,-9 12,0t12,0t12,0t12,0t12,0V20H-30Z', c)) + flake(0, -9, 11, c, 2.6) + ''.join(star(x, -33 - (3 if x == 0 else 0), 5, c) for x in (-15, 0, 15))


A = {'hotell': (75, 90, g(vapen(NAVY, '#ffffff'), 0, -7, 0, .92) + fat('HOTELL SLASK', 0, 40, 11.5, NAVY, 68)), 'vin': (90, 30, fat('DIREKTÖR', 0, 8, 22, GULD, 78)), 'duva': (75, 60, g(duva('#ffffff', .27), 0, 4))}
B = {'hotell': (280, 210, fat('HOTELL', 0, -26, 66, NAVY, 168) + fat('SLASK', 0, 60, 98, NAVY, 226) + rect(-113, 72, 226, 4, NAVY) + fat('RUM 304', 0, 98, 21, NAVY, 74)),
     'folk': (300, 170, ell(0, 0, 146, 80, '#ddd4c0') + ell(0, 0, 137, 71.5, 'none', f'stroke="{RED}" stroke-width="4"') + fat('FOLKÖL', 0, 24, 74, RED, 214) + fat('3,5%', 0, 52, 23, '#2b4a3b'))}


def emalj(bg, kant, s): return circ(0, 0, 50, kant) + circ(0, 0, 43.5, bg) + s + circ(0, 0, 43.5, 'none', 'stroke="#000000" stroke-opacity=".25" stroke-width="2"')


M = {'slask': emalj('#b8321f', GULD, fat('SLASK', 0, 13, 36, '#f1ead9', 74)), 'hagel': emalj(NAVY, '#cfd4d8', flake(0, 0, 33, '#f1ead9', 7)), 'grin': emalj('#1a1a1c', GULD, g(grin(), 0, 0, -4, .40))}
if __name__ == '__main__':
    J = [(os.path.join(OUT, f'r_{n}_{k}.png'), g(s, w / 2, h / 2), w, h, round(w * 3.4), round(h * 3.4), None) for k, D in (('a', A), ('b', B)) for n, (w, h, s) in D.items()]
    render(J + [(os.path.join(OUT, f'u_{n}_map.png'), g(s, 50, 50), 100, 100, 256, 256, None) for n, s in M.items()], 3)
