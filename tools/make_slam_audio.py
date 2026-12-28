"""Smällarna när kroppen slår i: python tools/make_slam_audio.py -> assets/audio/slam_snow1-3, slam_limb1-2, slam_wood1-2, slam_hard1-2.wav
Snö = djup duns och krasande snö, limb = lätt klatsch av en arm eller bräda, wood = trädstam, hard = plåt, sten och väggar.
Spelas av scripts/audio/slam_sound.gd."""
import sys, os
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); sys.argv = ['make_audio.py', '-']
from make_audio import *
def sweep(sec, lo, up, rate): t = T(sec); return np.sin(2 * np.pi * (lo * t + up * (1 - np.exp(-t * rate)) / rate))  # tonen faller ner mot lo
def late(a, sec, by, v): o = np.zeros(int(SR * sec)); i = int(by * SR); a = a[:len(o) - i]; o[i:i + len(a)] += a * v; return o
def snow(lo, up, dec, crunch, seed):  # bålen i snön: tryck, klatsch, kras och ett moln som lägger sig
    s = .75; n = int(SR * s)
    a = np.tanh(2.6 * sweep(s, lo, up, 22) * env(n, dec)) * .62  # små högtalare hör inte 50 Hz: klatschen och kraset bär smällen där
    a += 1.25 * nz(s, bp(150, 620)) * env(n, .050, .001) + .55 * np.tanh(2 * sweep(s, lo * 2.6, up * 2, 30) * env(n, .045))
    a += crunch * (2.2 * nz(s, bp(550, 3800)) * env(n, .070, .003) + 1.9 * crackle(s, 700, .003, bp(900, 5200)) * env(n, .11, .004))
    return np.tanh(a + .30 * nz(s, bp(1800, 8000)) * env(n, .20, .05))
def limb(f, seed): s = .28; n = int(SR * s); return .8 * sweep(s, f, f * .8, 40) * env(n, .035) + .55 * nz(s, bp(420, 3600)) * env(n, .028, .001) + .3 * crackle(s, 500, .003, bp(1200, 6000)) * env(n, .05, .004)
def knock(modes, s, thump, click): n = int(SR * s); t = T(s); return thump * .6 * np.tanh(2.2 * sweep(s, 62, 85, 26) * env(n, .085)) + 1.5 * sum(v * np.sin(2 * np.pi * f * t + f) * env(n, d, .0008) for f, v, d in modes) + click * (nz(s, bp(900, 5200)) * env(n, .012, .0004) + .9 * nz(s, bp(300, 1600)) * env(n, .030, .0006))
if __name__ == '__main__':
    for i, a in enumerate((snow(47, 62, .115, .42, 1), snow(52, 74, .095, .55, 2), snow(43, 54, .13, .36, 3))): wav(a, f'slam_snow{i + 1}')
    for i, f in enumerate((118, 146)): wav(limb(f, i), f'slam_limb{i + 1}')
    for i, k in enumerate((1., 1.13)):  # stammen är tät och dov, och så ramlar snön ner ur grenarna
        a = knock([(148 * k, .75, .055), (263 * k, .50, .034), (447 * k, .30, .020), (820 * k, .14, .010)], 1.1, 1., .8)
        wav(a + late(nz(.8, bp(900, 6500)) * env(int(SR * .8), .20, .10), 1.1, .16, .16), f'slam_wood{i + 1}')
    for i, k in enumerate((1., .86)):  # något ihåligt som skramlar till
        a = knock([(181 * k, .55, .10), (322 * k, .38, .075), (517 * k, .26, .055), (884 * k, .17, .040), (1430 * k, .10, .026)], .8, 1., 1.0)
        wav(a + late(knock([(322 * k, .5, .04), (1130 * k, .3, .03)], .3, .2, .5), .8, .085, .22), f'slam_hard{i + 1}')
