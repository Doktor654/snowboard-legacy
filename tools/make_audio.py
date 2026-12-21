"""Syntar allt ljud. python tools/make_audio.py sfx | slask | hagel | ratta"""
import sys, os, wave, subprocess
import numpy as np
SR = 44100; R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets'); rng = np.random.default_rng(3)
def wav(a, n, d='audio'):
    p = os.path.join(R, d, n + '.wav'); a = np.asarray(a); a = a / max(1e-6, np.abs(a).max()) * .89; ch = 1 if a.ndim == 1 else a.shape[1]
    with wave.open(p, 'wb') as w: w.setnchannels(ch); w.setsampwidth(2); w.setframerate(SR); w.writeframes((a * 32767).astype('<i2').tobytes())
    return p
def shaped(sec, f):  # sömlös loop: brus format i frekvensplanet
    n = int(SR * sec); fr = np.fft.rfftfreq(n, 1 / SR); return np.fft.irfft(f(np.maximum(fr, 1)) * np.exp(2j * np.pi * rng.random(len(fr))), n)
def bp(lo, hi, s=2.): return lambda f: 1 / (1 + (lo / f) ** (2 * s)) / (1 + (f / hi) ** (2 * s))
def filt(a, g): n = len(a); return np.fft.irfft(np.fft.rfft(a, axis=0) * (g(np.maximum(np.fft.rfftfreq(n, 1 / SR), 1)) if a.ndim == 1 else g(np.maximum(np.fft.rfftfreq(n, 1 / SR), 1))[:, None]), n, axis=0)
def norm(a): return a / np.abs(a).max()
def lfo(sec, k, lo): n = int(SR * sec); t = np.arange(n) / n; a = sum(np.sin(2 * np.pi * (t * f + rng.random())) for f in k) / len(k); return lo + (1 - lo) * (a * .5 + .5)
def crackle(sec, rate, dec, f): n = int(SR * sec); a = np.zeros(n); i = rng.integers(0, n, int(rate * sec)); a[i] = rng.normal(0, 1, len(i)) * rng.random(len(i)) ** 2; k = np.exp(-np.arange(n) / (SR * dec)) * rng.normal(0, 1, n); return norm(np.fft.irfft(np.fft.rfft(a) * np.fft.rfft(k) * f(np.maximum(np.fft.rfftfreq(n, 1 / SR), 1)), n))
def env(n, d, at=.002): t = np.arange(n) / SR; return np.minimum(t / at, 1) * np.exp(-t / d)
def nz(sec, f): return norm(shaped(sec, f))
def T(sec): return np.arange(int(SR * sec)) / SR
def sfx():
    wav(nz(3, lambda f: bp(180, 2600, 1)(f) / f ** .35) * lfo(3, (3, 7, 11), .75) + .10 * crackle(3, 90, .002, bp(1500, 6000)), 'glide')
    wav(nz(3, lambda f: bp(500, 5200, 1.2)(f) / f ** .2) * lfo(3, (17, 29, 41), .55) + .5 * crackle(3, 420, .003, bp(900, 7000)) + .35 * nz(3, bp(90, 260)), 'carve')
    wav(nz(3, lambda f: bp(900, 9500, 1.2)(f)) * lfo(3, (23, 37, 61, 83), .35) + .45 * crackle(3, 900, .002, bp(1800, 10000)) + .3 * nz(3, bp(140, 420)), 'skid')
    wav(nz(5, lambda f: bp(120, 900, 1)(f) / f ** .5) * lfo(5, (1, 2, 3, 5), .35) + .25 * nz(5, bp(1200, 3200)) * lfo(5, (2, 3), .1), 'wind')
    g = nz(2, bp(300, 7000)) * .35; t = T(2)
    for f in (411, 923, 1580, 2467, 3391, 4720): g = g + np.sin(2 * np.pi * round(f * 2) / 2 * t + 2 * nz(2, bp(3, 30))) * .16 * lfo(2, (13, 21, 34), .3)
    wav(np.tanh(g * 1.6), 'grind_rail'); wav(nz(2, bp(160, 1500)) + .5 * nz(2, bp(2200, 5200)) * lfo(2, (9, 15), .5) + .25 * np.sin(2 * np.pi * 196 * T(2) + 3 * nz(2, bp(3, 20))), 'grind_box')
    t = T(.35); wav(np.sin(2 * np.pi * (150 * t + 60 * (1 - np.exp(-t * 40)) / 40)) * env(len(t), .06) + .6 * nz(.35, bp(900, 6000)) * env(len(t), .018) + .3 * np.sin(2 * np.pi * 620 * t) * env(len(t), .02), 'pop')
    t = T(.7); wav(np.sin(2 * np.pi * (62 * t + 40 * (1 - np.exp(-t * 25)) / 25)) * env(len(t), .10) + .55 * nz(.7, bp(250, 3500)) * env(len(t), .12, .006) + .2 * nz(.7, bp(2500, 9000)) * env(len(t), .22, .03), 'land')
    t = T(1.0); wav(np.tanh(2 * np.sin(2 * np.pi * (45 * t + 55 * (1 - np.exp(-t * 18)) / 18)) * env(len(t), .16)) + .8 * nz(1, bp(200, 3000)) * env(len(t), .17, .004) + .3 * nz(1, bp(2000, 9000)) * env(len(t), .35, .04), 'land_hard')
    a = np.zeros(int(SR * 1.6))
    for o, v in ((0, 1), (.21, .6), (.47, .8), (.80, .4)): n = int(SR * .6); t = T(.6)[:n]; i = int(o * SR); a[i:i + n] += v * (np.sin(2 * np.pi * (55 * t + 50 * (1 - np.exp(-t * 20)) / 20)) * env(n, .09) + .7 * nz(.6, bp(200, 2600)) * env(n, .10, .004))
    wav(a + .25 * nz(1.6, bp(600, 5000)) * env(len(a), .6, .05), 'bail')
    wav(nz(.3, bp(1400, 7500)) * env(int(SR * .3), .05, .012), 'grab'); wav(nz(.45, bp(700, 6500)) * np.sin(np.pi * T(.45) / .45) ** 1.5, 'revert')
    t = T(.22); wav(nz(.22, bp(300, 5000)) * env(len(t), .02, .001) + np.sin(2 * np.pi * 170 * t) * env(len(t), .035), 'slap')
    t = T(.08); wav(nz(.08, bp(1200, 5000)) * env(len(t), .010, .0005) + .5 * np.sin(2 * np.pi * 880 * t) * env(len(t), .012), 'tick')
    t = T(.4); wav(np.sign(np.sin(2 * np.pi * 220 * t)) * env(len(t), .07) * .4 + nz(.4, bp(800, 4000)) * env(len(t), .03), 'marker')
    a = np.zeros(int(SR * 2.2))
    for i, m in enumerate((52, 59, 64, 68, 71)): c = chord([m], 1.6, 3.5); j = int(i * .085 * SR); a[j:j + len(c)] += c[:len(a) - j]
    wav(a, 'complete')
_c = {}
def hz(m): return 440 * 2 ** ((m - 69) / 12)
def pluck(m, sec, bright=1., dec=1.):
    k = (m, sec, bright, dec)
    if k not in _c:
        t = T(sec); a = np.zeros(len(t))
        for h in range(1, 22):
            f = hz(m) * h * (1 + .00012 * h * h)
            if f < 9000: a += np.sin(2 * np.pi * f * t + h) * h ** (-1.1 / bright) * abs(np.sin(np.pi * h * .23)) * np.exp(-t * (1.2 + .55 * h) / dec)
        _c[k] = a * np.minimum(t / .001, 1) * np.clip((sec - t) / .012, 0, 1)
    return _c[k]
def chord(ms, sec, drive, bright=1.3, dec=2.5): return np.tanh(sum(pluck(m, sec, bright, dec) for m in ms) * drive)
def cab(a): return filt(a, lambda f: bp(95, 4300, 1.6)(f) * (1 + .7 * np.exp(-((np.log2(f / 1900)) / .8) ** 2)))
def kick(): t = T(.32); return np.tanh(2.2 * np.sin(2 * np.pi * (48 * t + 110 * (1 - np.exp(-t * 34)) / 34)) * env(len(t), .11)) + .25 * nz(.32, bp(2500, 7000)) * env(len(t), .004)
def snare(b=.10): t = T(.3); return .7 * np.sin(2 * np.pi * (185 * t + 60 * (1 - np.exp(-t * 60)) / 60)) * env(len(t), .06) + .85 * nz(.3, bp(900, 9500)) * env(len(t), b)
def hat(d=.03): return nz(.35, bp(6500, 15000)) * env(int(SR * .35), d, .0008)
def crash(): return nz(2.2, bp(2800, 13000)) * env(int(SR * 2.2), .55)
class Mix:
    def __init__(s, sec): s.n = int(sec * SR); s.b = {}
    def add(s, bus, a, t, v=1., pan=0.):
        i = int(t * SR) % s.n; B = s.b.setdefault(bus, np.zeros((s.n, 2))); g = np.stack([a * v * np.sqrt((1 - pan) / 2), a * v * np.sqrt((1 + pan) / 2)], 1); e = min(s.n - i, len(a)); B[i:i + e] += g[:e]
        if len(a) > e: B[:len(a) - e] += g[e:]  # svansen läggs i början: sömlös loop
def ogg(m, n):
    a = filt(m, lambda f: 1 / (1 + (32 / f) ** 4)); a = np.tanh(a / np.percentile(np.abs(a), 99.7) * .95); p = wav(a, n, 'music')
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', p, '-c:a', 'libvorbis', '-q:a', '4', p[:-4] + '.ogg'], check=True); os.remove(p)
def punk(name, bpm, sect, seed):
    r = np.random.default_rng(seed); b = 60 / bpm; bars = sum(len(p) * k for p, k, _ in sect); M = Mix(bars * 4 * b); K, S, H, O, C = kick(), snare(), hat(), hat(.11), crash(); at = 0
    for prog, reps, st in sect:
        for q in range(reps):
            for root in prog:
                t0 = at * 4 * b; h = lambda: r.normal(0, .003)
                if at % 4 == 0: M.add('cym', C, t0, .35, .2)
                pat = {'v': ([0, 1.5, 2, 3.5], [1, 3]), 'c': ([0, .5, 2, 2.5], [1, 3]), 'h': ([0, 2.5], [2]), 'f': ([0, .5, 1, 1.5, 2, 2.5, 3], [1, 3])}[st]
                for x in pat[0]: M.add('dr', K, t0 + x * b + h(), .95)
                for x in pat[1]: M.add('dr', S, t0 + x * b + h(), .85)
                for x in range(8): M.add('cym', O if st == 'c' else H, t0 + x * b / 2 + h(), .30 if x % 2 == 0 else .18, -.25)
                for x in range(8): M.add('bass', np.tanh(pluck(root - 12, b * .5, 1.1, 1.5) * 1.6), t0 + x * b / 2, .60)
                if st in 'cf':
                    for x, L in ((0, 1.5), (1.5, 1.), (2.5, 1.5)):
                        for pan, d in ((-.8, 0), (.8, .1)): M.add('gtr', chord([root + d, root + 7 + d, root + 12 + d], b * L, 5), t0 + x * b + h(), .42, pan)
                elif st == 'v':
                    for x in range(8):
                        for pan in (-.8, .8): M.add('gtr', chord([root, root + 7], b * .28, 4, 1.0, .7), t0 + x * b / 2 + h(), .36, pan)
                else:
                    for pan in (-.7, .7): M.add('gtr', chord([root, root + 7, root + 12], b * 3.9, 4), t0, .40, pan)
                if st in 'ch':  # enkel melodislinga
                    sc = [0, 3, 5, 7, 10, 12]
                    for x in range(4):
                        if r.random() < .75: M.add('lead', chord([57 + sc[int(r.integers(0, 6))]], b * .9, 3, 1.4), t0 + x * b, .20, .15)
                at += 1
    ogg(M.b['dr'] * 1.0 + M.b['cym'] * .8 + filt(M.b['bass'], bp(45, 1400, 1.5)) * 1.0 + cab(M.b['gtr']) * 1.0 + cab(M.b.get('lead', M.b['gtr'] * 0)) * .9, name)
def lofi():
    bpm = 82; b = 60 / bpm; pr = [([57, 60, 64, 67], 45), ([53, 57, 60, 64], 41), ([50, 53, 57, 60], 38), ([52, 56, 59, 62], 40)]; M = Mix(32 * 4 * b); r = np.random.default_rng(8); K = filt(kick(), bp(30, 2500, 1)); S = filt(snare(.07), bp(200, 4200, 1)); H = hat(.022)
    def keys(m, s): t = T(s); return sum(np.sin(2 * np.pi * hz(m) * (1 + dt) * t + 1.4 * np.exp(-t * 5) * np.sin(2 * np.pi * hz(m) * 2 * t)) for dt in (-.0014, .0014)) * np.exp(-t * .9) * np.minimum(t / .006, 1) * np.clip((s - t) / .08, 0, 1)
    for bar in range(32):
        ch, bs = pr[bar % 4]; t0 = bar * 4 * b; full = 4 <= bar < 30
        for i, m in enumerate(ch): M.add('keys', keys(m, b * 3.6), t0 + i * .018, .22, -.3 + i * .2); M.add('keys', keys(m, b * 1.2), t0 + 2.66 * b + i * .012, .12, .3 - i * .2)
        for x, L in ((0, 1.4), (1.66, .7), (2.5, 1.2)): M.add('bass', np.sin(2 * np.pi * hz(bs) * T(b * L)) * env(int(SR * b * L), .5, .01), t0 + x * b, .62)
        if full:
            for x in (0, 1.66, 2.5) if bar % 2 else (0, 2.5): M.add('dr', K, t0 + x * b, .8)
            for x in (1, 3): M.add('dr', S, t0 + x * b + .012, .55)
            for x in range(8): M.add('dr', H, t0 + (x // 2 + (.62 if x % 2 else 0)) * b, .16 + .06 * r.random(), .2)
        if bar >= 8:
            for x in range(4):
                if r.random() < .5: M.add('keys', keys([69, 72, 74, 76, 79, 81][int(r.integers(0, 6))], b * 1.4), t0 + (x + (.62 if r.random() < .4 else 0)) * b, .15, .35)
    n = M.n; vin = np.stack([crackle(n / SR, 14, .0008, bp(1000, 7000))[:n], crackle(n / SR, 14, .0008, bp(1000, 7000))[:n]], 1); ogg(filt(M.b['keys'], bp(120, 3200, 1)) + M.b['bass'] * .8 + M.b['dr'] * .9 + vin * .10, 'hagel_lofi')
os.makedirs(R + '/audio', exist_ok=True); os.makedirs(R + '/music', exist_ok=True); w = sys.argv[1]
if w == 'sfx': sfx()
if w == 'slask': punk('slask', 172, [([40, 40, 43, 45], 2, 'v'), ([45, 40, 47, 43], 2, 'c'), ([40, 40, 43, 45], 2, 'v'), ([45, 40, 47, 43], 2, 'c'), ([36, 43, 38, 45], 2, 'h'), ([45, 40, 47, 43], 3, 'c'), ([40, 40, 40, 40], 1, 'f')], 1)
if w == 'ratta': punk('ratta', 148, [([45, 41, 43, 40], 2, 'h'), ([45, 45, 41, 43], 3, 'v'), ([41, 43, 45, 48], 2, 'c'), ([45, 45, 41, 43], 2, 'v'), ([41, 43, 45, 48], 4, 'c')], 5)
if w == 'hagel': lofi()
