"""Egna grindljud för sakerna man åker på: python tools/make_ride_audio.py -> assets/audio/grind_tray|door|iron|sign.wav
Sömlösa loopar på två sekunder, lika starka som grind_rail.wav. Slås på med MATERIAL_SOUND i scripts/rider/rides.gd."""
import sys, os, wave
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); sys.argv = ['make_audio.py', '-']
from make_audio import *
def level(n):
    with wave.open(os.path.join(R, 'audio', n + '.wav')) as w: return np.sqrt(np.mean((np.frombuffer(w.readframes(w.getnframes()), '<i2') / 32768.) ** 2))
def ring(f, q, seed): return np.sin(2 * np.pi * round(f * 2) / 2 * T(2) + q * nz(2, bp(3, 30))) * lfo(2, (11, 19, 31), .3)
def knocks(rate, f, dec): return crackle(2, rate, dec, bp(f * .6, f * 1.7))  # ojämna slag som ringer runt f
S = {'tray': nz(2, bp(700, 5200)) * .55 * lfo(2, (17, 29), .5) + .55 * knocks(46, 1350, .012) + .25 * knocks(20, 2900, .008) + .22 * nz(2, bp(200, 520)),  # tunn laminat som skallrar
     'door': nz(2, bp(110, 900)) + .75 * knocks(26, 240, .030) + .30 * nz(2, bp(1200, 3200)) * lfo(2, (7, 13), .4) + .16 * knocks(9, 3300, .030),  # ihåligt trä, och handtaget som skramlar
     'iron': nz(2, bp(900, 6000)) * .30 + sum(.22 * ring(f, 1.6, 0) for f in (523, 1187, 1910, 2840)) + .60 * knocks(34, 2100, .022) + .3 * knocks(12, 760, .045),  # tunna rör som ringer
     'sign': nz(2, bp(260, 6500)) * .40 + sum(a * ring(f, 3.2, 0) for f, a in ((187, .34), (431, .30), (977, .24), (1733, .20), (3120, .12))) + .4 * knocks(16, 300, .06)}  # plåt som sjunger och skräller
if __name__ == '__main__':
    L = level('grind_rail')
    for n, a in S.items():
        a = norm(a); a = np.tanh(a * 1.4 * L / np.sqrt(np.mean(a ** 2)) * 1.2) ; k = L / np.sqrt(np.mean(a ** 2)); a = a * min(k, .89 / np.abs(a).max())
        with wave.open(os.path.join(R, 'audio', f'grind_{n}.wav'), 'wb') as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((a * 32767).astype('<i2').tobytes())
        print(n, 'styrka', round(level('grind_' + n), 3), 'mot', round(L, 3), 'topp', round(np.abs(a).max(), 2), 'skarv', round(abs(a[0] - a[-1]), 3))
