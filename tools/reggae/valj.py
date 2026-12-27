"""Mäter de färdiga förslagen och mastrar de valda. Ingenting spelas upp.

  $P tools/reggae/valj.py mat    stolslift            en rad per förslag: tempo, baktakt, bas, tystnad, slut, röster
  $P tools/reggae/valj.py master stolslift a 3 ut.wav jämn styrka (-14 LUFS, topp under -1 dB), tyst svans bort, mjukt slut. Blir wav, ogg och mp3"""
import json, re, subprocess, sys
from pathlib import Path
import numpy as np, soundfile as sf
sys.path.insert(0, str(Path(__file__).parent))
from latar import LATAR, BAND
UT = Path("C:/Users/Vikto/snowboard-music/ut")


def mat(f, bpm):
    import librosa
    from scipy.signal import butter, sosfilt
    x, sr = sf.read(f, always_2d=True); mono = x.mean(1).astype(np.float32); m = {"langd": len(mono) / sr}
    m["klipp"] = int(np.sum((np.abs(x[1:]) >= 0.9995) & (np.abs(x[:-1]) >= 0.9995)))
    # spektrum: hur stor del av energin som är bas
    P = np.abs(librosa.stft(mono, n_fft=8192, hop_length=4096)) ** 2; fr = librosa.fft_frequencies(sr=sr, n_fft=8192); tot = P.sum()
    band = lambda a, b: 10 * np.log10(P[(fr >= a) & (fr < b)].sum() / tot + 1e-9)
    m["sub"] = band(30, 60); m["bas"] = band(60, 160); m["grums"] = band(160, 400); m["mitt"] = band(400, 3000); m["topp"] = band(5000, 16000)
    # tystnad och slut
    n = int(sr * 0.5); r = np.sqrt(np.mean(mono[:len(mono) // n * n].reshape(-1, n) ** 2, 1)); db = 20 * np.log10(r + 1e-6); ref = np.median(db); tyst = db < ref - 30
    langst = nu = 0
    for t in tyst[:len(tyst) - int(np.argmax(~tyst[::-1]))]: nu = nu + 1 if t else 0; langst = max(langst, nu)
    m["tyst"] = langst / 2; m["svans"] = int(np.argmax(~tyst[::-1])) / 2; m["slut"] = float(db[-2:].mean() - ref)
    # tempo nära det beställda, och hur jämnt slaget ligger
    y = librosa.resample(mono, orig_sr=sr, target_sr=22050); hop = 256; fps = 22050 / hop
    env = librosa.onset.onset_strength(y=y, sr=22050, hop_length=hop); ac = librosa.autocorrelate(env - env.mean(), max_size=int(fps * 4)); ac /= ac[0] + 1e-9
    kand = np.arange(bpm * 0.88, bpm * 1.12, 0.1); styrka = [np.interp(fps * 60 / b, np.arange(len(ac)), ac) + 0.5 * np.interp(fps * 120 / b, np.arange(len(ac)), ac) for b in kand]
    m["bpm"] = float(kand[int(np.argmax(styrka))]); m["puls"] = float(max(styrka))
    # baktakten: anslag i gitarr- och orgelregistret mitt emellan slagen jämfört med på slagen
    med = sosfilt(butter(4, [500, 2500], "band", fs=22050, output="sos"), y); em = librosa.onset.onset_strength(y=med, sr=22050, hop_length=hop)
    lag = sosfilt(butter(4, 150, "low", fs=22050, output="sos"), y); el = librosa.onset.onset_strength(y=lag, sr=22050, hop_length=hop, fmax=300, n_mels=16)
    T = fps * 60 / m["bpm"]; kvot = []; one = []
    for a in range(0, int(len(em) - T * 16), int(T * 16)): # fas per fyra takter, tempot får glida lite
        fas = np.arange(0, T / 2, 1.0); v = lambda e, o: np.mean([e[int(a + o + k * T / 2)] for k in range(30) if a + o + k * T / 2 < len(e)][::1])
        b = max(fas, key=lambda o: v(em, o)); par = [np.mean([em[min(len(em) - 1, int(a + b + j * T / 2 + k * T))] for k in range(15)]) for j in (0, 1)]
        kvot.append(max(par) / (min(par) + 1e-6)); one.append(1)
    m["baktakt"] = float(np.median(kvot)) if kvot else 0.0
    h = f.parent / (f.stem + ".hort.json")
    if h.exists():
        d = json.loads(h.read_text(encoding="utf-8")); m["ord"] = d.get("ord", 0); m["sprak"] = d.get("language"); m["hort_bpm"] = d.get("bpm"); m["hort_ton"] = d.get("keyscale")
    return m


def rad(namn, m, takt):
    fel = []
    if m["klipp"] > 40: fel.append("klipp")
    if m["tyst"] > 2.5: fel.append("tyst parti")
    if m["slut"] > -6: fel.append("tvärt slut")
    if not takt[0] <= m["bpm"] <= takt[1]: fel.append("fel tempo")
    if m["sub"] + 0 < -14 and m["bas"] < -6: fel.append("tunn bas")
    if m.get("ord"): fel.append("RÖST")
    print(f"{namn:18} {m['langd']:4.0f}s bpm {m['bpm']:5.1f} puls {m['puls']:.2f} baktakt {m['baktakt']:.2f} | sub {m['sub']:5.1f} bas {m['bas']:5.1f} grums {m['grums']:5.1f} mitt {m['mitt']:5.1f} topp {m['topp']:5.1f} | tyst {m['tyst']:.1f} svans {m['svans']:.1f} slut {m['slut']:5.1f} klipp {m['klipp']} | ord {m.get('ord', '?')} {m.get('sprak')} hörde {m.get('hort_bpm')} {m.get('hort_ton')} {' '.join(fel)}", flush=True)


def ff(*a): return subprocess.run(["ffmpeg", "-hide_banner", "-nostats", "-y", *a], capture_output=True, text=True, errors="replace").stderr


def master(f, ut, titel=""):
    x, sr = sf.read(f, always_2d=True); n = int(sr * 0.1); r = np.sqrt(np.mean(x[:len(x) // n * n].reshape(-1, n * x.shape[1]) ** 2, 1)); lev = 20 * np.log10(r + 1e-6); ljud = np.where(lev > np.median(lev) - 38)[0]
    a, b = max(0, ljud[0] / 10 - 0.05), min(len(x) / sr, ljud[-1] / 10 + 0.6); langt = np.median(lev[max(0, ljud[-1] - 10):ljud[-1] + 1]) > np.median(lev) - 8
    ton = 5.0 if langt else 0.8 # slutar den mitt i musiken tonas den ut längre
    grund = f"atrim={a:.2f}:{b:.2f},asetpts=PTS-STARTPTS,highpass=f=28,afade=t=in:d=0.03,afade=t=out:st={b - a - ton:.2f}:d={ton}"
    i = float(re.findall(r"I: +(-?[0-9.]+)", ff("-i", str(f), "-af", grund + ",ebur128=framelog=quiet", "-f", "null", "-"))[-1]); g = -14.0 - i
    for _ in range(3): # begränsaren äter lite styrka, så det justeras två gånger. 4x översampling ger rätt sann topp, och marginalen behövs: ogg lägger på nästan 1 dB.
        ff("-i", str(f), "-af", f"{grund},volume={g:.2f}dB,aresample=192000,alimiter=limit=0.76:attack=4:release=80:level=false,aresample=48000", "-c:a", "pcm_s24le", str(ut))
        e = ff("-i", str(ut), "-af", "ebur128=peak=true:framelog=quiet", "-f", "null", "-"); i = float(re.findall(r"I: +(-?[0-9.]+)", e)[-1]); topp = float(re.findall(r"Peak: +(-?[0-9.]+)", e)[-1])
        if abs(i + 14) < 0.2: break
        g += -14.0 - i
    ogg, mp3 = ut.with_suffix(".ogg"), ut.with_suffix(".mp3")
    ff("-i", str(ut), "-c:a", "libvorbis", "-q:a", "4", str(ogg)); ff("-i", str(ut), "-c:a", "libmp3lame", "-q:a", "2", "-metadata", f"title={titel}", "-metadata", f"artist={BAND}", str(mp3))
    topp = max(float(re.findall(r"Peak: +(-?[0-9.]+)", ff("-i", str(u), "-af", "ebur128=peak=true:framelog=quiet", "-f", "null", "-"))[-1]) for u in (ogg, mp3))
    print(f"{ut}: {b - a:.1f} s, {i} LUFS, topp {topp} dBTP, uttoning {ton} s")


if __name__ == "__main__":
    steg, lat = sys.argv[1:3]
    if steg == "mat":
        for v, s in LATAR[lat]["versioner"].items():
            for f in sorted(UT.glob(f"{lat}_{v}_*.wav")): rad(f.stem, mat(f, s["bpm"]), LATAR[lat]["takt"])
    else: master(UT / f"{lat}_{sys.argv[3]}_{sys.argv[4]}.wav", Path(sys.argv[5]), LATAR[lat]["titel"])
