"""Gör repliker med VoxCPM2. Körs med pythonmiljön i rostmappen, startas av make_radio.py --rost vox.

venv/Scripts/python.exe tools/radio/vox.py <jobb.json>     [{"namn", "vem", "text"}], läses om mellan replikerna
Varje replik görs två gånger, tre om de inte är överens (korta fem). Den som ligger närmast förlagan i ton, klang och takt, och säger samma sak som de andra, vinner.
Varje försök sparas direkt i <rostmappen>/cache, så det går att avbryta och fortsätta. Bara en i taget får köra. Spelar aldrig upp något.
"""
import json, os, sys, time, warnings; warnings.filterwarnings('ignore')
os.environ.update(HF_HUB_OFFLINE='1', PYTHONUTF8='1', TQDM_DISABLE='1')
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np, soundfile as sf, librosa
from roster import FOLK, ROSTER
CACHE = os.path.join(ROSTER, 'cache')


def tonhojd(y, sr, n=1024):
    """Tonen i de klara vokalerna. Egen autokorrelation: librosas pyin hittar ingen ton alls i hesa röster."""
    w = np.hanning(2 * n); ak = lambda a: np.fft.irfft(np.abs(np.fft.rfft(a, 4 * n)) ** 2)[:n]; kw = ak(w); lo, hi = sr // 420, sr // 60; o = []; topp = np.abs(y).max()
    for i in range(0, len(y) - 2 * n, 320):
        a = y[i:i + 2 * n]
        if np.sqrt(np.mean(a * a)) < .03 * topp: continue
        r = ak(a * w); r = r / (r[0] + 1e-9) / (kw / kw[0]); k = lo + int(np.argmax(r[lo:hi])); c = [j for j in range(lo, hi) if r[j] > .88 * r[k] and r[j] >= r[j - 1] and r[j] >= r[j + 1]]; k = c[0] if c else k
        if r[k] > .6: o.append(sr / k)
    return np.array(o)


def matt(f):
    """Det som går att mäta på en röst: längd, luckor, slut, ton och klangfärg"""
    y, sr = librosa.load(f, sr=16000); h = 160; e = np.sqrt(np.convolve(y * y, np.ones(400) / 400, 'same'))[::h] + 1e-9; p = np.percentile(e, 95); tal = e > p * .045; i = np.flatnonzero(tal)
    if len(i) < 10: return {'s': 0.}
    lucka = np.max(np.diff(i)) * h / sr; q = tonhojd(y, sr)
    m = librosa.feature.mfcc(y=y, sr=sr, n_mfcc=20, hop_length=h)[1:, :len(tal)][:, tal[:1 + len(y) // h]]
    return {'s': round((i[-1] - i[0]) * h / sr, 2), 'lucka': round(float(lucka), 2), 'slut': round(float(20 * np.log10(e[-4:].mean() / p)), 1), 'ton': round(float(np.median(q)), 1) if len(q) else 0., 'sv': round(float(np.std(12 * np.log2(q / np.median(q)))), 1) if len(q) else 0., 'mfcc': [round(float(x), 2) for x in m.mean(1)], 'mstd': [round(float(x), 2) for x in m.std(1)]}


def fel(m, ref, text, reftext):
    """0 = som förlagan. Över 1 = gör om."""
    if m['s'] <= 0: return 99., 'tyst'
    takt = (m['s'] / len(text)) / (ref['s'] / len(reftext)); ton = 12 * np.log2(max(m['ton'], 1) / ref['ton']) if m['ton'] else 0.
    klang = float(np.sqrt(np.mean(((np.array(m['mfcc']) - ref['mfcc']) / ref['mstd']) ** 2))); kort = len(text) < 25
    d = {'takt': abs(np.log2(takt)) / (.95 if kort else .6), 'ton': abs(ton) / (6. if kort else 4.), 'klang': klang / (.62 if kort else .45), 'lucka': m['lucka'] / 1.5, 'slut': 1.5 if m['slut'] > -16 else 0.}
    v = max(d, key=d.get); return round(float(d[v]), 2), f"{v} | takt {takt:.2f} ton {ton:+.1f} klang {klang:.2f} lucka {m['lucka']:.2f} slut {m['slut']:.0f}"


def drag(f):
    y, sr = librosa.load(f, sr=16000); m = librosa.feature.mfcc(y=y, sr=sr, n_mfcc=13, hop_length=160, n_fft=512)[1:]; e = librosa.feature.rms(y=y, hop_length=160, frame_length=512)[0]; n = min(len(e), m.shape[1]); m, e = m[:, :n], e[:n]
    m = m[:, e > .06 * np.percentile(e, 95)]; return (m - m.mean(1, keepdims=True)) / (m.std(1, keepdims=True) + 1e-6)


def glapp(a, b):
    """Samma ord i två försök? Tappade eller upprepade ord blir ett hopp när de läggs mot varandra, fel ord blir dyra. Över 1 = de skiljer sig."""
    D, w = librosa.sequence.dtw(a, b, metric='cosine', step_sizes_sigma=np.array([[1, 1], [1, 0], [0, 1]]), weights_mul=np.array([1., 1.3, 1.3])); w = w[::-1]
    i, j = w[:, 0] * .01, w[:, 1] * .01 * a.shape[1] / b.shape[1]; n = len(w); s = 0.
    for x in range(0, n, 3):
        for p, q in ((i, j), (j, i)): y = min(np.searchsorted(p, p[x] + .12), n - 1); s = max(s, q[y] - q[x] - .12)
    na = a / (np.linalg.norm(a, axis=0) + 1e-9); nb = b / (np.linalg.norm(b, axis=0) + 1e-9); c = 1 - np.sum(na[:, w[:, 0]] * nb[:, w[:, 1]], 0); lokal = np.max(np.convolve(c, np.ones(30) / 30, 'valid')) if n > 30 else c.mean()
    return round(float(max(s / .34, D[-1, -1] / n / .34, lokal / .85)), 2)


def main():
    os.makedirs(CACHE, exist_ok=True); las = os.path.join(CACHE, 'kor.lock')
    try: fd = os.open(las, os.O_CREAT | os.O_EXCL | os.O_WRONLY); os.write(fd, str(os.getpid()).encode()); os.close(fd)
    except FileExistsError: sys.exit('en annan körning är igång: ' + open(las).read() + '  (ta bort ' + las + ' om den har dött)')
    try: kor(sys.argv[1])
    finally: os.remove(las)


def kor(jobbfil):
    import torch
    from voxcpm import VoxCPM
    try: import ctypes; ctypes.windll.kernel32.SetPriorityClass(ctypes.windll.kernel32.GetCurrentProcess(), 0x4000)  # släpp fram spelet
    except Exception: pass
    t = time.time(); modell = VoxCPM.from_pretrained(os.path.join(ROSTER, 'VoxCPM2'), load_denoiser=False, local_files_only=True, optimize=False, device='cuda'); sr = modell.tts_model.sample_rate; print(f'laddad {time.time() - t:.0f} s', flush=True)
    refs = {}

    def saga(ut, seed, **k):
        torch.manual_seed(seed); np.random.seed(seed); t = time.time(); a = np.asarray(modell.generate(cfg_value=2., inference_timesteps=10, **k)).squeeze()
        sf.write(ut + '.tmp.wav', np.clip(a, -1, 1), sr, subtype='PCM_16'); os.replace(ut + '.tmp.wav', ut); torch.cuda.empty_cache(); return time.time() - t  # lämna tillbaka minnet, kortet delas

    def forlaga(vem):
        if vem in refs: return refs[vem]
        p = FOLK[vem]; f = os.path.join(ROSTER, p.get('ref', f'forlaga/{vem}.wav'))
        if not os.path.exists(f): os.makedirs(os.path.dirname(f), exist_ok=True); s = saga(f, p.get('seed', 97), text=f"({p['hur']}){p['text']}"); print(f'förlaga {vem}: {matt(f)["s"]:.1f} s ljud på {s:.0f} s', flush=True)
        refs[vem] = f, p['text'], matt(f); return refs[vem]
    klar = set()
    while True:
        kvar = [j for j in json.load(open(jobbfil, encoding='utf-8')) if j['namn'] not in klar and not os.path.exists(os.path.join(CACHE, j['namn'] + '.wav'))]
        if not kvar: print('allt klart', flush=True); return
        j = kvar[0]; f, rt, rm = forlaga(j['vem']); bas = os.path.join(CACHE, j['namn']); klar.add(j['namn'])
        if j['text'] == rt: import shutil; shutil.copy(f, bas + '.wav'); print(f"{j['namn']}: förlagan själv", flush=True); continue
        if j['text'] in FOLK[j['vem']].get('bitar', {}): p, q = FOLK[j['vem']]['bitar'][j['text']]; a, r = sf.read(f); sf.write(bas + '.wav', a[int(p * r):int(q * r)], r, subtype='PCM_16'); print(f"{j['namn']}: en bit av förlagan", flush=True); continue
        tag = []; antal = j.get("tag", 5 if len(j["text"]) < 25 else 3)
        for n in range(antal):
            u = f'{bas}__{n}.wav'; s = 0.
            if not os.path.exists(u): s = saga(u, 97 + 1000 * n + j.get('fro', 0), text=j['text'], reference_wav_path=f, **({} if j.get('satt') == 'ref' else dict(prompt_wav_path=f, prompt_text=rt)))
            m = matt(u); x, vad = fel(m, rm, j['text'], rt); print(f"{j['namn']} #{n}: {m['s']:.1f} s på {s:.0f} s, fel {x} {vad}", flush=True)
            tag.append([x, u, vad, drag(u) if m['s'] > 0 else None])
            if n == 1 and antal == 3 and all(q[3] is not None and q[0] < .9 for q in tag) and glapp(tag[0][3], tag[1][3]) < .75: break  # två som är överens räcker
        ok = [q for q in tag if q[3] is not None and q[3].shape[1] > 12]
        for q in ok: g = [glapp(q[3], p[3]) for p in ok if p is not q]; q.append(float(np.min(g)) if g else 1.); q.append(q[0] + .8 * q[4] + 2. * (q[0] > 1.05) + 1.2 * max(0, .95 - float(q[2].split('takt ')[-1].split()[0])))  # hellre lugn än jäktad
        b = min(ok, key=lambda q: q[5]); bast = (max(b[0], b[4]), b[1], b[2] + f' | mot de andra {b[4]:.2f}'); print(f"   -> {os.path.basename(b[1])}  {'OBS' if bast[0] > 1.05 else 'ok'}  {bast[2]}", flush=True)
        a, r = sf.read(bast[1]); sf.write(bas + '.tmp.wav', a, r, subtype='PCM_16'); json.dump({**j, 'fel': bast[0], 'vad': bast[2], 'fil': os.path.basename(bast[1])}, open(bas + '.json', 'w', encoding='utf-8'), ensure_ascii=False); os.replace(bas + '.tmp.wav', bas + '.wav')


if __name__ == '__main__': main()
