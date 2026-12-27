"""Bygger Radio Skavsår: röst + ljudbild -> assets/radio/<klipp>.ogg och data/radio.json.

python tools/make_radio.py                      allt, med människolika röster från VoxCPM2 (se tools/radio/roster.py)
python tools/make_radio.py --klara              bygg bara klipp vars repliker redan är gjorda
python tools/make_radio.py --rost windows       reserv: rösterna i Windows. Får inte spridas.
python tools/make_radio.py --rost piper         reserv: rösterna i .voices/*.onnx (se ROSTER)
python tools/make_radio.py --bara r_korv,i_pist
python tools/make_radio.py --prov ut.mp3        en hel radiopaus med musik runt, till förhandslyssning

Egna inspelningar går före alla röster: tools/radio/inspelat/<klipp>_<replik>.wav (mp3, m4a, ogg går också).
Texten finns i tools/radio/manus.py. Inget spelas upp, allt skrivs till fil.
"""
import argparse, hashlib, json, os, re, subprocess, sys, wave
from xml.sax.saxutils import escape
import numpy as np
HAR = os.path.dirname(os.path.abspath(__file__)); ROT = os.path.dirname(HAR)
sys.path.insert(0, os.path.join(HAR, 'radio'))
import manus, roster
_argv, sys.argv = sys.argv, ['make_audio', '-']
sys.path.insert(0, HAR)
import make_audio as A
sys.argv = _argv
SR = A.SR
MAL_LUFS, TOPP = -17.0, 10 ** (-2.0 / 20)
CACHE = os.path.join(ROT, '.godot', 'radio_cache'); INSPELAT = os.path.join(HAR, 'radio', 'inspelat')
rng = np.random.default_rng(97)

# ------------------------------------------------------------------ röster
# (röst, storlek, takt): storlek < 1 = större kropp och mörkare, > 1 = mindre och ljusare. Takten är den man hör.
ROSTER = {
    'windows': {'dj': ('Bengt', .90, .97), 'rek': ('Bengt', 1.06, 1.20), 'korv': ('Bengt', .87, .95), 'hot': ('Bengt', 1.27, 1.02), 'gosta': ('Bengt', 1.12, .88), 'rob': ('Bengt', 1., .95), 'kor': ('Bengt', 1., .72)},
    'piper': {k: ('sv_SE-nst-medium.onnx', p, t) for k, p, t in (('dj', .88, 1.), ('rek', 1.05, 1.18), ('korv', .80, 1.), ('hot', 1.25, 1.02), ('gosta', 1.10, .92), ('rob', 1., .95), ('kor', 1., .75))}}
# Stavning efter ljud, för reservrösterna
UTTAL = {'Lo-Fi': 'låwfaj', 'by night': 'baj najt'}
PAUS = {'dj': .30, 'rek': .13, 'korv': .26, 'hot': .24, 'gosta': .30, 'rob': .30, 'kor': .1}


# Med VoxCPM2 sägs en hel tur i taget. Tonen och takten är människans egen och ändras aldrig efteråt.
def rostnamn(vem): return roster.VAL.get(vem, vem)
def linje(vem, text): return f"{vem}_{hashlib.md5((text + '|' + roster.FOLK[vem]['text']).encode()).hexdigest()[:10]}"
def linjefil(vem, text): return os.path.join(roster.ROSTER, 'cache', linje(vem, text) + '.wav')
def alla_i(vem): return roster.KOR[roster.KORVAL] if vem == 'kor' else [rostnamn(vem)]


def syntes_vox(rader, gor=True):
    """[(vem, text)] -> {(vem, text): [ljudfil, ...]}. Kören har en fil per person."""
    jobb, ut = [], {}
    for vem, text in rader:
        ut[vem, text] = [linjefil(r, text) for r in alla_i(vem)]
        for r in alla_i(vem):
            if inte_klar(linjefil(r, text)) and not any(j['namn'] == linje(r, text) for j in jobb): jobb.append({'namn': linje(r, text), 'vem': r, 'text': text})
    if jobb and gor:
        j = os.path.join(roster.ROSTER, 'cache', 'jobb.json'); os.makedirs(os.path.dirname(j), exist_ok=True); json.dump(jobb, open(j, 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
        subprocess.run([os.path.join(roster.ROSTER, 'venv', 'Scripts' if os.name == 'nt' else 'bin', 'python'), os.path.join(HAR, 'radio', 'vox.py'), j], check=True)
    return ut
def inte_klar(f): return not os.path.exists(f)


def ihop(filer, korn):
    """Flera som ropar samtidigt: skjuts i sidled tills orden möts, men aldrig exakt"""
    r = []
    for f in filer: a, sr = las(f); a = vrid(framat(putsa(a, sr), sr), sr, 1.); r.append(a / talniva(a) * .1)
    r.sort(key=len); m = r[len(r) // 2]; h = SR // 200; e = lambda a: folj(a, 5, 40)[::h]; em = e(m); o = np.zeros(1); lagen = []
    for a in r:
        ea = e(a); k = range(-50, 51); s = [np.sum(em[max(0, i):i + len(ea)][:max(0, len(ea) - max(0, -i))] * ea[max(0, -i):][:len(em[max(0, i):i + len(ea)])]) for i in k]; lagen.append(0 if a is m else k[int(np.argmax(s))] * h / SR)
    for i, a in enumerate(r): o = lagg(o, a, lagen[i] - min(lagen) + .03 * slump(korn, i), .8 + .3 * slump(korn, i, 'v'))
    return o


def slump(*a): return int(hashlib.md5('|'.join(map(str, a)).encode()).hexdigest()[:8], 16) / 0xffffffff  # samma varje gång


def meningar(t): return [m.strip() for m in re.findall(r'[^.!?:]+(?:[.!?:]+|$)', t) if m.strip()]


def uttal(t):
    for a, b in UTTAL.items(): t = re.sub(r'\b%s\b' % a, b, t)
    return t


def syntes(rader, motor):
    """[(vem, mening)] -> {(vem, mening): (ljud, takt)}. Alla nya meningar görs i ett svep och sparas i cachen."""
    os.makedirs(CACHE, exist_ok=True); jobb, ut = [], {}
    for vem, m in rader:
        namn, p, takt = ROSTER[motor][vem]
        r = takt / p * (1 + .08 * (slump(m, 'r') - .5)) if vem in ('dj', 'korv', 'gosta') else takt / p  # levande takt
        ton = 0 if vem in ('rob', 'kor') else round(14 * (slump(m, 't') - .5))
        text = uttal(m); f = os.path.join(CACHE, hashlib.md5(f'{motor}|{namn}|{r:.3f}|{ton}|{text}'.encode()).hexdigest() + '.wav')
        ut[vem, m] = f
        if os.path.exists(f) or any(j['ut'] == f for j in jobb): continue
        if motor == 'windows':
            ssml = f'<speak version="1.0" xmlns="http://www.w3.org/2001/10/synthesis" xml:lang="sv-SE"><prosody rate="{r:.2f}" pitch="{ton:+d}%">{escape(text)}</prosody></speak>'
            jobb.append({'ssml': ssml, 'rost': namn, 'ut': f})
        else:
            jobb.append({'ut': f})
            subprocess.run([sys.executable, '-m', 'piper', '-m', os.path.join(ROT, '.voices', namn), '-f', f, '--length-scale', f'{1 / r:.3f}', '--', text], check=True)
    if motor == 'windows' and jobb:
        j = os.path.join(CACHE, 'jobb.json'); json.dump(jobb, open(j, 'w', encoding='utf-8'), ensure_ascii=False)
        subprocess.run(['powershell.exe', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', os.path.join(HAR, 'radio', 'windows_rost.ps1'), j], check=True)
    return ut


def las(f):
    if not f.endswith('.wav') or INSPELAT in f:
        r = subprocess.run(['ffmpeg', '-v', 'error', '-i', f, '-f', 's16le', '-ac', '1', '-ar', str(SR), '-'], check=True, capture_output=True).stdout
        return np.frombuffer(r, '<i2') / 32768., SR
    with wave.open(f) as w: return np.frombuffer(w.readframes(w.getnframes()), '<i2') / 32768., w.getframerate()


def putsa(a, sr):  # bort med tystnaden runt om
    n = sr // 100; e = np.sqrt(np.convolve(a * a, np.ones(n) / n, 'same')); i = np.flatnonzero(e > .012 * max(e.max(), 1e-6))
    return a[max(0, i[0] - n):i[-1] + 3 * n] if len(i) else a


def framat(a, sr):  # röstmodellen drar ofta efter andan innan första ordet
    n = sr // 50; e = np.sqrt(np.mean(a[:len(a) // n * n].reshape(-1, n) ** 2, 1)); i = np.flatnonzero(e > .06 * np.percentile(e, 95))
    return a[max(0, i[0] * n - int(.09 * sr)):]


def vrid(a, sr, storlek, svaj=0.):
    """Byter storlek på rösten (ton och kropp ihop) och ger 44,1 kHz. svaj = lite på lyset."""
    k = 8; X = np.fft.rfft(a); up = np.fft.irfft(np.concatenate([X, np.zeros(len(a) * k // 2 + 1 - len(X))]), len(a) * k) * k
    n = int(len(a) / sr / storlek * SR); t = np.arange(n) / SR; f = np.full(n, storlek)
    if svaj: f = f * (1 + svaj * np.sin(2 * np.pi * (.43 * t + rng.random())) + svaj * .6 * np.sin(2 * np.pi * (1.1 * t + rng.random())))
    return np.interp(np.cumsum(f) / SR * sr * k, np.arange(len(up)), up, right=0.)


# ------------------------------------------------------------------ studion
def db(x): return 10 ** (x / 20)
def filt(a, g): return A.filt(np.concatenate([a, np.zeros(2048)]), g)[:len(a)] if len(a) else a
def band(lo, hi, s=3.): return A.bp(lo, hi, s)
def klocka_(f0, bredd, d): return lambda f: db(d * np.exp(-(np.log2(f / f0) / bredd) ** 2))
def nz(sec, f): return A.nz(sec, f)
def rms(a): return np.sqrt(np.mean(a * a)) + 1e-9
def talniva(a): e = folj(a, 5, 60); return rms(a[e > .25 * e.max()])  # bara där någon pratar


def folj(a, upp, ner):
    """Nivån över tid, i steg om 1 ms"""
    h = SR // 1000; n = len(a) // h + 1; e = np.abs(np.pad(a, (0, n * h - len(a)))).reshape(n, h).max(1); u, d = np.exp(-1 / upp), np.exp(-1 / ner); y = 0.; o = np.empty(n)
    for i, x in enumerate(e): k = u if x > y else d; y = k * y + (1 - k) * x; o[i] = y
    return np.interp(np.arange(len(a)), np.arange(n) * h + h / 2, o)


def komp(a, tr, kvot, upp=4., ner=90.):
    e = 20 * np.log10(folj(a, upp, ner) + 1e-6); return a * db(-np.maximum(e - tr, 0) * (1 - 1 / kvot))


def tak(a, topp=TOPP):  # ser 4 ms framåt, klipper aldrig
    h = SR // 1000; n = len(a) // h + 1; p = np.abs(np.pad(a, (0, n * h - len(a)))).reshape(n, h).max(1); p = np.max([np.roll(p, k) for k in range(-4, 5)], 0); g = np.minimum(1, topp / np.maximum(p, 1e-9))
    g = np.minimum(g, np.convolve(np.pad(g, 4, 'edge'), np.ones(9) / 9, 'valid')); y = 1.; o = np.empty(n)
    for i, x in enumerate(g): y = min(x, y + (1 - y) * .012); o[i] = y
    return np.clip(a * np.interp(np.arange(len(a)), np.arange(n) * h + h / 2, o), -topp, topp)


def rum(a, sek, mix, lo=250, hi=5000, fore=.012):
    n = int(sek * SR); ir = nz(sek, band(lo, hi, 1)) * np.exp(-np.arange(n) / (SR * sek / 5)); ir = np.concatenate([np.zeros(int(fore * SR)), ir / np.sqrt(np.sum(ir ** 2))])
    m = len(a) + len(ir); w = np.fft.irfft(np.fft.rfft(a, m) * np.fft.rfft(ir, m), m); return np.concatenate([a, np.zeros(len(ir))]) + mix * w


def eko(a, delar):
    o = np.concatenate([a, np.zeros(int((max(d for d, _ in delar) + .05) * SR))])
    for d, v in delar: i = int(d * SR); o[i:i + len(a)] += a * v
    return o


def vocoder(a, toner, brus=.12):
    """Rösten formar ett ackord: robot med en ton, kör med flera"""
    n = len(a); t = np.arange(n) / SR; c = np.zeros(n)
    for m in toner:
        for d in (-.004, .003): f = A.hz(m) * (1 + d); c += 2 * ((t * f + rng.random()) % 1) - 1
    c = c / len(toner) + brus * rng.normal(0, 1, n); N, H = 1024, 256; w = np.hanning(N); fr = np.fft.rfftfreq(N, 1 / SR); kant = np.geomspace(90, 9000, 27); idx = np.clip(np.searchsorted(kant, fr) - 1, 0, 25)
    P = N; a_ = np.pad(a, P); c_ = np.pad(c, P); o = np.zeros(len(a_)); cnt = np.bincount(idx, minlength=26)
    for i in range(0, len(a_) - N, H):
        S = np.fft.rfft(a_[i:i + N] * w); C = np.fft.rfft(c_[i:i + N] * w); e = np.sqrt(np.bincount(idx, np.abs(S) ** 2, 26) / cnt.clip(1)); q = np.sqrt(np.bincount(idx, np.abs(C) ** 2, 26) / cnt.clip(1)) + 1e-6
        o[i:i + N] += np.fft.irfft(C * (e / q)[idx], N) * w
    o = o[P:P + n]; o = o / rms(o) * rms(a); return o + .5 * filt(a, band(4200, 9000))


def karaktar(vem, a):
    """Ett filter per person. In: ren röst. Ut: som den låter i sändning."""
    a = a / rms(a) * .1
    if vem == 'dj': a = komp(filt(a, lambda f: band(70, 9500)(f) * klocka_(150, .8, 4)(f) * klocka_(3200, .8, 4)(f) * klocka_(480, .6, -3)(f)), -24, 4); return rum(np.tanh(a * 2.2) / 2.2, .22, .10)
    if vem == 'rek': a = komp(filt(a, lambda f: band(110, 9500)(f) * klocka_(2600, 1., 6)(f)), -24, 4, 3, 70); return rum(eko(np.tanh(a * 2) / 2, [(.021, .14)]), .35, .06, 500)
    if vem == 'hot': a = komp(filt(a, lambda f: band(180, 7500)(f) * klocka_(2800, 1, 4)(f)), -26, 5); return rum(a, .9, .10, 400)
    if vem == 'korv': a = np.tanh(komp(filt(a, lambda f: band(330, 4300)(f) * klocka_(2400, .8, 5)(f)), -26, 4, 3, 70) * 3) / 3; return rum(eko(filt(a, lambda f: band(380, 4600)(f) * klocka_(1500, .4, 3)(f)), [(.17, .11), (.36, .05)]), .6, .06, 500, 3000)  # plåttratt på en stolpe
    if vem == 'gosta':
        a = np.tanh(komp(filt(a, lambda f: band(300, 3400, 4)(f) * klocka_(2200, .8, 4)(f)), -26, 5, 3, 70) * 4) / 4; n = len(a) / SR
        return a + .006 * nz(n, band(300, 3000))[:len(a)] + .05 * A.crackle(n, 14, .001, band(500, 3000))[:len(a)]
    if vem == 'rob': a = komp(.6 * vocoder(a, (45, 57.02)) + .7 * a, -26, 6, 2, 50); return rum(eko(np.tanh(filt(a, lambda f: band(230, 6000)(f) * klocka_(2600, .9, 5)(f)) * 3) / 3, [(.13, .14)]), .6, .08, 500)
    if vem == 'kor': return rum(komp(vocoder(a, (52, 59, 64, 68, 71)) + .35 * a, -26, 5), 1.2, .15, 300)
    raise KeyError(vem)


def latt(vem, a):
    """Samma personer, men rösterna är redan bra: bara mikrofon, rum och för två av dem en telefon och en tratt."""
    a = a / rms(a) * .1; torr = a
    if vem == 'dj': a = komp(filt(a, lambda f: band(65, 15000)(f) * klocka_(140, .8, 2)(f) * klocka_(3400, 1., 1.5)(f)), -20, 2.5, 6, 120); return rum(a, .18, .045)
    if vem == 'rek': a = komp(filt(a, lambda f: band(90, 15000)(f) * klocka_(3000, 1., 2.5)(f)), -22, 3, 4, 90); return rum(a, .3, .05, 500)
    if vem == 'hot': a = komp(filt(a, lambda f: band(110, 12000)(f) * klocka_(3000, 1, 1.5)(f)), -22, 2.5, 6, 120); return rum(a, .7, .09, 400)
    if vem == 'korv': a = np.tanh(komp(filt(a, lambda f: band(230, 5600, 2)(f) * klocka_(1900, .8, 3)(f)), -24, 3, 4, 80) * 1.6) / 1.6; a = a / rms(a) * .1 + .3 * torr; return rum(eko(a, [(.17, .07), (.36, .03)]), .6, .05, 500, 3000)
    if vem == 'gosta': a = komp(filt(a, lambda f: band(230, 3900, 3)(f) * klocka_(2000, .9, 2)(f)), -24, 3, 4, 90); a = a / rms(a) * .1 + .12 * torr; n = len(a) / SR; return a + .0025 * nz(n, band(300, 3000))[:len(a)] + .012 * A.crackle(n, 9, .001, band(500, 3000))[:len(a)]
    if vem == 'rob': a = komp(filt(a, lambda f: band(240, 5200, 2)(f) * klocka_(1700, .9, 2.5)(f)), -24, 3, 4, 90); a = a / rms(a) * .1 + .25 * torr; return rum(eko(a, [(.13, .11), (.27, .05)]), .8, .07, 500, 3500)  # högtalare på en stolpe
    if vem == 'kor': return rum(komp(filt(a, band(90, 14000)), -20, 2.5, 6, 120), .9, .13, 300)
    raise KeyError(vem)


# ------------------------------------------------------------------ ljudeffekter
def T(s): return A.T(s)
def lagg(b, a, t, v=1.):
    i = int(t * SR)
    if i + len(a) > len(b): b = np.concatenate([b, np.zeros(i + len(a) - len(b))])
    b[i:i + len(a)] += a * v; return b
def svep(sek, f0, f1, puls=1.):
    b = np.zeros(int(sek * SR)); k = 24
    for i in range(k): f = f0 * (f1 / f0) ** (i / k); n = int(sek * SR * 2 / k); b = lagg(b, nz(n / SR, band(f * .75, f * 1.3))[:n] * np.hanning(n), i * sek / k * .96, np.sin(np.pi * (i + .5) / k) ** puls)
    return b
def tvatt(a, formanter): return A.norm(filt(a, lambda f: sum(np.exp(-((f - F) / B) ** 2) * v for F, B, v in formanter)))
def fx_burk(): a = lagg(np.zeros(1), nz(.05, band(1800, 9000)) * A.env(int(.05 * SR), .008, .0005), 0, .9); a = lagg(a, np.sin(2 * np.pi * 1250 * T(.09)) * A.env(int(.09 * SR), .012, .001), .004, .5); n = int(.75 * SR); a = lagg(a, nz(.75, band(2600, 11000)) * A.env(n, .13, .006), .05, .8); return lagg(a, A.crackle(.9, 260, .0012, band(2500, 9000)) * A.env(int(.9 * SR), .4, .1), .15, .35)
def fx_klunk():
    a = np.zeros(int(.2 * SR))
    for i, t0 in enumerate((0, .27, .52)): t = T(.15); a = lagg(a, np.sin(2 * np.pi * (170 * t + (900 + 120 * i) * t ** 2.2)) * np.sin(np.pi * t / .15) ** 2, t0, .8); a = lagg(a, nz(.05, band(300, 1500)) * np.hanning(int(.05 * SR)), t0 + .12, .2)
    return lagg(a, nz(.45, band(900, 5000)) * np.hanning(int(.45 * SR)) ** 2, .86, .22)  # nöjd suck
def fx_rap(): t = T(.62); f = 92 - 40 * t + 9 * np.sin(2 * np.pi * 11 * t) + 14 * nz(.62, A.bp(6, 40)); s = 2 * ((np.cumsum(f) / SR) % 1) - 1; return tvatt((s + .15 * rng.normal(0, 1, len(t))) * np.minimum(t / .03, 1) * np.clip((.62 - t) / .2, 0, 1), ((560, 130, 1), (980, 170, .7), (2400, 300, .2), (150, 80, .6)))
def fx_hosta():
    a = np.zeros(1)
    for t0, v in ((0, 1), (.33, .7), (.55, .85)): n = int(.22 * SR); t = T(.22)[:n]; a = lagg(a, tvatt(rng.normal(0, 1, n) * A.env(n, .06, .004) + .8 * (2 * ((t * 130) % 1) - 1) * A.env(n, .08, .02), ((620, 200, 1), (1250, 260, .8), (2700, 500, .4))), t0, v)
    return a
def fx_pip():
    a = np.zeros(1)
    for t0, f in ((0, 3100), (.13, 3600), (.31, 2900)): t = T(.09); a = lagg(a, np.sin(2 * np.pi * (f * t + 700 * np.sin(np.pi * t / .09) * t)) * np.sin(np.pi * t / .09), t0, .5)
    return a
def fx_duva():
    a = np.zeros(1)
    for t0, d, f in ((0, .22, 400), (.27, .62, 455), (1.0, .3, 390)): t = T(d); a = lagg(a, np.sin(2 * np.pi * (f * t + 22 * np.sin(np.pi * t / d) * t)) * np.sin(np.pi * t / d) ** .7 * (1 + .55 * np.sin(2 * np.pi * 27 * t)), t0, .6)
    return rum(a, .8, .25)
def fx_tut(): t = T(.5); return rum(filt(lagg(np.sin(2 * np.pi * 1870 * t) * np.clip(t / .3, 0, 1) ** 2 * np.clip((.5 - t) / .03, 0, 1) * .8, nz(.06, band(400, 3000)) * A.env(int(.06 * SR), .012), 0, .9), band(420, 3600)), .9, .3, 500, 3000)
def fx_fras(): return (A.crackle(1.6, 500, .0015, band(1500, 9000)) + .35 * nz(1.6, band(2500, 9500))) * np.hanning(int(1.6 * SR)) ** .4
def fx_klocka(): t = T(1.3); return sum(np.sin(2 * np.pi * f * t) * np.exp(-t * d) * v for f, d, v in ((2350, 4, 1), (2362, 4, .7), (4870, 7, .4), (6900, 12, .25))) * np.minimum(t / .001, 1)
def fx_plong():
    a = np.zeros(1)
    for i, m in enumerate((76, 72, 67)): t = T(1.1); a = lagg(a, (np.sin(2 * np.pi * A.hz(m) * t) + .3 * np.sin(4 * np.pi * A.hz(m) * t)) * np.exp(-t * 3.2) * np.minimum(t / .004, 1), i * .3)
    return rum(filt(a, band(300, 4000)), .9, .25, 500)[:int(1.5 * SR)]
def fx_klick(): return lagg(nz(.3, band(350, 3000)) * .12, nz(.03, band(700, 3000)) * A.env(int(.03 * SR), .004, .0003), .05)
def fx_tuut():
    a = np.zeros(1)
    for i in range(3): t = T(.25); a = lagg(a, np.sin(2 * np.pi * 425 * t) * np.minimum(1, np.minimum(t, .25 - t) / .006), i * .5)
    return a
def fx_vind(): return filt(nz(2.2, lambda f: band(250, 1400, 1)(f)) * A.lfo(2.2, (1, 2, 3), .2) * np.hanning(int(2.2 * SR)) ** .5, band(200, 5000))
def fx_svep(): return svep(.7, 300, 6000, 1.4)
FX = {k[3:]: v for k, v in list(globals().items()) if k.startswith('fx_')}
FX_NIVA = {'pip': .5, 'duva': .8, 'tut': .55, 'vind': .55, 'klick': .8, 'tuut': .2, 'klocka': .5, 'plong': .7, 'klunk': .9, 'svep': .7, 'fras': .6}


# ------------------------------------------------------------------ musiken under
def drag(m, sek, vib=5.2): t = T(sek); return sum(2 * ((A.hz(m) * (1 + d) * t + rng.random()) % 1) - 1 for d in (-.005, 0, .005)) / 3 * np.minimum(t / .015, 1) * np.clip((sek - t) / .03, 0, 1) * (1 + .12 * np.sin(2 * np.pi * vib * t))
def fm(m, sek): t = T(sek); f = A.hz(m); return np.sin(2 * np.pi * f * t + 1.3 * np.exp(-t * 6) * np.sin(4 * np.pi * f * t)) * np.exp(-t * 1.6) * np.minimum(t / .004, 1) * np.clip((sek - t) / .03, 0, 1)
def bas(m, sek): return A.pluck(m, sek, 1.1, 1.5)


def badd(stil, sek):
    """En låtstump som räcker sek sekunder och slutar med en smäll"""
    bpm = {'ackord': 132, 'puls': 118, 'polka': 132, 'punk': 184, 'doom': 74, 'surf': 150, 'hiss': 122}[stil]; b = 60 / bpm; slag = max(4, int(np.ceil(sek / b)))
    o = np.zeros(int((slag * b + 2.4) * SR)); K, S, H, C = A.kick(), A.snare(), A.hat(), A.crash(); L = lambda a, t, v: lagg(o, a, t, v)
    gang = {'ackord': [40, 45], 'puls': [40, 40, 43, 38], 'polka': [48, 48, 43, 48], 'punk': [40, 43, 45, 40], 'doom': [40, 40, 41, 39], 'surf': [40, 45, 47, 40], 'hiss': [48, 45, 50, 43]}[stil]
    for q in range(slag):
        t = q * b; r = gang[(q // 4) % len(gang)]; e = q % 4
        if stil == 'polka':
            L(bas(r - 12 + (7 if e == 2 else 0), b * .8) if e % 2 == 0 else S, t, .9 if e % 2 == 0 else .25)
            for m in ((60, 64, 67) if r == 48 else (59, 62, 67)): L(drag(m, b * .28), t + b * .5, .16)
            mel = [76, 79, 76, 72, 74, 76, 77, 74, 71, 74, 77, 74, 72, 76, 79, 84]; L(drag(mel[q % 16], b * .45), t, .26); L(drag(mel[q % 16] - 5, b * .4), t + b / 2, .16)
        elif stil == 'punk':
            for x in (0, .5): L(A.cab(A.chord([r, r + 7, r + 12], b * .48, 5)), t + x * b, .5); L(bas(r - 12, b * .5), t + x * b, .6); L(H, t + x * b, .3)
            L(S if q % 2 else K, t, .9)
        elif stil == 'doom':
            if e == 0: L(A.cab(A.chord([r, r + 7, r + 12], b * 3.9, 6)), t, .7); L(bas(r - 12, b * 3.8), t, .7)
            L({0: K, 2: S}.get(e, H), t, .9 if e % 2 == 0 else .3)
        elif stil == 'surf':
            for x, m in ((0, 0), (.5, 7), (.75, 12)): a = A.pluck(r + 12 + m, b * .6, 1.6, .8); L(a * (1 + .5 * np.sin(2 * np.pi * 7 * np.arange(len(a)) / SR)), t + x * b, .5)
            L(bas(r - 12, b * .9), t, .6); L(S if q % 2 else K, t, .7); L(H, t + b / 2, .3)
        elif stil == 'hiss':
            for x in ((0, 1.5, 2.5) if q % 8 == 0 else (0, 1, 2.5) if q % 8 == 4 else ()):
                for m in (0, 4 if r in (48, 43) else 3, 7, 11 if r == 48 else 10): L(fm(r + 12 + m, b * .8), t + x * b, .16)
            if e in (0, 2): L(bas(r - 12 + (7 if e == 2 else 0), b * 1.4), t, .55)
            L(H, t, .16); L(H, t + b / 2, .10); L(fm([79, 76, 74, 71, 72, 74, 76, 67][q % 8], b * .7), t + (b / 2 if q % 3 else 0), .20)
        elif stil == 'puls':
            for x in (0, .25, .5, .75): L(filt(drag(r - 12 + (12 if x == .5 else 0), b * .22), band(60, 1500, 1)), t + x * b, .6)
            L(S if q % 2 else K, t, .8); L(H, t + b / 2, .4)
        elif stil == 'ackord':
            if e == 0: L(A.cab(A.chord([r, r + 7, r + 12, r + 16], b * 3.9, 4)), t, .6); L(bas(r - 12, b * 3.8), t, .7)
            L(S if q % 2 else K, t, .85); L(H, t + b / 2, .3)
    t = slag * b; r = gang[0]
    if stil in ('hiss', 'polka'):
        for m in (0, 4, 7, 12): L((fm if stil == 'hiss' else drag)(60 + m, 1.6 if stil == 'hiss' else .3), t, .25)
        L(bas(36, .8), t, .8)
    else: L(A.cab(A.chord([r, r + 7, r + 12], 2.2, 5)), t, .45); L(bas(r - 12, 2.2), t, .5); L(K, t, .8); L(C, t, .2)
    o *= np.clip((len(o) - np.arange(len(o))) / (SR * 1.2), 0, 1) ** 1.5; return o / rms(o) * .1, t


# ------------------------------------------------------------------ mätning (ITU-R BS.1770, mono)
def lufs(a):
    f = np.fft.rfftfreq(len(a) + 4096, 1 / SR); z = np.exp(-2j * np.pi * f / SR)
    B1, A1 = (1.53084123005, -2.65097999515, 1.16907907992), (1, -1.66363794709, .712595428073); B2, A2 = (1, -2, 1), (1, -1.98916967362, .989199035787)
    g = lambda b, c: (b[0] + b[1] * z + b[2] * z * z) / (c[0] + c[1] * z + c[2] * z * z)
    y = np.fft.irfft(np.fft.rfft(a, len(a) + 4096) * g(B1, A1) * g(B2, A2), len(a) + 4096)[:len(a)]; n, h = int(.4 * SR), int(.1 * SR)
    p = np.array([np.mean(y[i:i + n] ** 2) for i in range(0, max(1, len(y) - n), h)]) + 1e-12; l = lambda x: -.691 + 10 * np.log10(x)
    p = p[l(p) > -70]; return l(np.mean(p[l(p) > l(np.mean(p)) - 10])) if len(p) else -70.


# ------------------------------------------------------------------ ett klipp
def inspelning(id, i):
    for x in ('wav', 'mp3', 'm4a', 'ogg'):
        f = os.path.join(INSPELAT, f'{id}_{i}.{x}')
        if os.path.exists(f): return f


def bygg(k, motor, ljud):
    global rng
    rng = A.rng = np.random.default_rng(int(slump(k['id']) * 1e9)); bed = k['badd']; t = .75 if bed and bed != 'ackord' else .28 if bed else .06
    tal = np.zeros(1); eff = np.zeros(1); fore = None; nr = 0
    for vem, text in k['rader']:
        if vem == '*':
            if not isinstance(text, str): t += text; continue
            a = A.norm(FX[text]()) * .5 * FX_NIVA.get(text, 1.); eff = lagg(eff, a, t); t += {'vind': .7, 'fras': .2, 'svep': .5, 'klocka': .8, 'plong': 1.25}.get(text, len(a) / SR + .08 if text not in ('tut', 'duva') else 1.45 if text == 'duva' else .6); fore = None; continue
        nr += 1; egen = inspelning(k['id'], nr)
        if fore and fore != vem: t += .12
        if motor == 'vox' and not egen:
            f = ljud[vem, text]
            if vem == 'kor': a = ihop(f, k['id'])
            else: a, sr = las(f[0]); a = vrid(framat(putsa(a, sr), sr), sr, 1.)
            u = len(a) / SR; rep = latt(vem, a); tal = lagg(tal, rep / talniva(rep) * .1 * {'kor': 1.05, 'gosta': .9}.get(vem, 1.), max(t, 0)); t += u; fore = vem; continue
        delar = [egen] if egen else [ljud[vem, m] for m in meningar(text)]
        rep = np.zeros(1); u = 0.
        for m, f in enumerate(delar):
            a, sr = las(f); a = putsa(a, sr); a = vrid(a, sr, 1. if egen else ROSTER[motor][vem][1], .012 if vem == 'dj' and not egen else 0.)
            rep = lagg(rep, a / rms(a) * .1, u); u += len(a) / SR + PAUS[vem] * (.75 + .6 * slump(k['id'], nr, m))
        rep = karaktar(vem, rep); tal = lagg(tal, rep / talniva(rep) * .1 * {'kor': 1.1, 'gosta': .95}.get(vem, 1.), t); t += u; fore = vem
    slut = t
    if bed:
        b, hit = badd(bed, slut - .05 if bed != 'ackord' else slut); n = max(len(b), len(tal), len(eff)); tal = np.pad(tal, (0, n - len(tal)))
        e = np.clip(folj(tal, 25, 260) / .08, 0, 1); b = np.pad(b, (0, n - len(b))) * (.5 - .36 * e) * np.interp(np.arange(n) / SR, [0, slut, slut + 1.7], [1, .8, 0]); mix = tal + b
    else: mix = tal
    mix = lagg(mix, eff * .8, 0); mix = filt(mix, band(65, 14000 if motor == 'vox' else 9800, 2)); mix = komp(mix, -20, 2.5, 8, 160)
    n = np.flatnonzero(np.abs(mix) > .0025 * np.abs(mix).max())[-1] + 1; mix = mix[:n]; f = int(.04 * SR); mix[-f:] *= np.linspace(1, 0, f); mix[:200] *= np.linspace(0, 1, 200)
    for _ in range(3): mix = tak(mix * db(MAL_LUFS - lufs(mix)))
    return mix


def skriv(a, f, q='3'):
    tmp = f + '.tmp.wav'; ch = 1 if a.ndim == 1 else 2
    with wave.open(tmp, 'wb') as w: w.setnchannels(ch); w.setsampwidth(2); w.setframerate(SR); w.writeframes((np.clip(a, -1, 1) * 32767).astype('<i2').tobytes())
    if f.endswith('.wav'): os.replace(tmp, f); return
    kod = {'ogg': ['-c:a', 'libvorbis', '-q:a', q], 'mp3': ['-c:a', 'libmp3lame', '-b:a', '160k']}[f.rsplit('.', 1)[1]]
    subprocess.run(['ffmpeg', '-y', '-v', 'error', '-i', tmp, *kod, f], check=True); os.remove(tmp)


def prov(ut):
    """Två minuter radio som det låter i spelet: slutet på en låt, en paus, och Ronny över introt på nästa"""
    las_ = lambda p: np.frombuffer(subprocess.run(['ffmpeg', '-v', 'error', '-i', p, '-f', 's16le', '-ac', '2', '-ar', str(SR), '-'], check=True, capture_output=True).stdout, '<i2').reshape(-1, 2) / 32768.
    m = {d['file']: d['gain'] for d in json.load(open(os.path.join(ROT, 'data', 'music.json'), encoding='utf-8'))}; lat = lambda f: las_(os.path.join(ROT, 'assets', 'music', f)) * db(m[f])
    a = lat('hagel_lofi.ogg')[-12 * SR:]; b = lat('slask.ogg')[:22 * SR]; o = np.zeros((SR * 200, 2)); a[:SR] *= np.linspace(0, 1, SR)[:, None]; o[:len(a)] += a; t = len(a) / SR + .25
    ids = ['j_sitter', 'l_hagel', 'i_gosta1', 'r_hotell', 'i_pist', 'r_gnag', 'd_unders', 'd_mandag']
    for i in ids:
        k = las_(os.path.join(ROT, 'assets', 'radio', i + '.ogg')); n = int(t * SR); o[n:n + len(k)] += k; sist = t; t += len(k) / SR + .35
    s = max(sist, t - .35 - 4.5); g = np.interp(np.arange(len(b)) / SR + s, [t - .35, t + .85], [db(-15), 1])[:, None]; b[-3 * SR:] *= np.linspace(1, 0, 3 * SR)[:, None]; n = int(s * SR); o[n:n + len(b)] += b * g; o = o[:n + len(b)]
    skriv(o * min(1, TOPP / np.abs(o).max()), ut); print(f'{len(o) / SR:.1f} s -> {ut}')


def main():
    p = argparse.ArgumentParser(); p.add_argument('--rost', default='vox', choices=['vox', *ROSTER]); p.add_argument('--klara', action='store_true', help='gör inga nya repliker'); p.add_argument('--bara', default=''); p.add_argument('--ut', default='', help='mapp för lösa mp3 i stället för spelet'); p.add_argument('--manus', default='', help='skriv manuset som md'); p.add_argument('--prov', default='', help='skriv en radiopaus med musik runt'); p.add_argument('--val', default='', help='prova ett annat förslag: hot=hot_b,rob=rob_b,kor=b'); o = p.parse_args()
    for x in filter(None, o.val.split(',')):
        a, b = x.split('=')
        if a == 'kor': roster.KORVAL = b
        else: roster.VAL[a] = b
    if o.prov: prov(o.prov); return
    if o.manus: skriv_manus(o.manus); return
    val = [k for k in manus.KLIPP if not o.bara or k['id'] in o.bara.split(',')]; langd = {}
    ut = o.ut or os.path.join(ROT, 'assets', 'radio'); os.makedirs(ut, exist_ok=True)
    rader = [(v, m) for k in val for v, t in k['rader'] if v != '*' for m in ([t] if o.rost == 'vox' else meningar(t))]; ljud = syntes_vox(rader, not o.klara) if o.rost == 'vox' else syntes(rader, o.rost)
    for k in val:
        if o.rost == 'vox' and any(inte_klar(f) for v, t in k['rader'] if v != '*' for f in ljud[v, t]): print(f"{k['id']:12} väntar på repliker"); continue
        a = bygg(k, o.rost, ljud); langd[k['id']] = round(len(a) / SR, 2)
        skriv(a, os.path.join(ut, f"v_radio_{k['id']}.mp3" if o.ut else k['id'] + '.ogg'))
        print(f"{k['id']:12} {len(a) / SR:5.1f} s  {lufs(a):6.1f} LUFS  topp {20 * np.log10(np.abs(a).max()):5.1f} dB", flush=True)
    if o.ut: return
    f = os.path.join(ROT, 'data', 'radio.json'); gammal = {c['id']: c for c in json.load(open(f, encoding='utf-8'))['clips']} if os.path.exists(f) else {}
    clips = []
    for k in manus.KLIPP:
        clips.append({'id': k['id'], 'kind': k['sort'], 'who': next(v for v, _ in k['rader'] if v != '*'), 'course': k['villkor'].get('bana', ''), 'song': k['villkor'].get('lat', ''), 'after': k['villkor'].get('efter', ''), 'len': langd.get(k['id'], gammal.get(k['id'], {}).get('len', 0))})
    json.dump({'station': manus.STATION, 'freq': manus.FREKVENS, 'voices': o.rost, 'clips': clips}, open(f, 'w', encoding='utf-8', newline='\n'), ensure_ascii=False, indent=1)


def skriv_manus(f):
    namn = {'dj': 'Ronny', 'rek': 'Reklamrösten', 'korv': 'Korv-Göte', 'hot': 'Receptionen', 'gosta': 'Gösta', 'rob': 'Pistrapporten', 'kor': 'Gänget'}; rub = {'jingel': 'Jinglar', 'prat': 'Ronny Halka', 'reklam': 'Reklam', 'info': 'Information och lyssnare'}
    o = [f'# {manus.STATION} {manus.FREKVENS}', '', '*Den sitter där den sitter.*', '', 'Programledare: Ronny Halka. Trött, kaxig, lite på lyset, och helt såld på åkarna. Bor i skidförrådet.', '', f'{len(manus.KLIPP)} klipp.', '']
    for s, r in rub.items():
        o += [f'## {r}', '']
        for k in manus.KLIPP:
            if k['sort'] != s: continue
            v = k['villkor']; o += [f"### {k['id']}" + (f"  (bara på {v['bana']})" if 'bana' in v else f"  (bara efter {'egen låt' if v['lat'] == 'own' else v['lat']})" if 'lat' in v else ''), '']
            for vem, t in k['rader']: o += [f'*({t})*  ' if vem == '*' and isinstance(t, str) else '*(paus)*  ' if vem == '*' else f'{namn[vem]}: {t}  ']
            o += ['']
    open(f, 'w', encoding='utf-8', newline='\n').write('\n'.join(o))


if __name__ == '__main__': main()
