"""Mäter ljudfiler utan att spela dem: python tools/mat_ljud.py a.wav b.mp3 ...   LUFS, topp, slag (crest) och nivå per oktav."""
import subprocess, sys, re
import numpy as np
for f in sys.argv[1:]:
    e = subprocess.run(['ffmpeg', '-hide_banner', '-nostats', '-i', f, '-af', 'ebur128=peak=true:framelog=quiet', '-f', 'null', '-'], capture_output=True, text=True, errors='replace').stderr
    a = np.frombuffer(subprocess.run(['ffmpeg', '-v', 'error', '-i', f, '-f', 'f32le', '-ac', '1', '-ar', '44100', '-'], capture_output=True).stdout, '<f4'); n = len(a) // 4096; w = np.hanning(4096)
    p = np.mean(np.abs(np.fft.rfft(a[:n * 4096].reshape(n, 4096) * w, axis=1)) ** 2, 0); fr = np.fft.rfftfreq(4096, 1 / 44100); tot = p.sum()
    print(f"{f.split('/')[-1]:26} {re.findall(r'I: +(-?[0-9.]+)', e)[-1]:>6} LUFS  topp {re.findall(r'Peak: +(-?[0-9.inf]+)', e)[-1]:>5} dB  slag {20 * np.log10(np.abs(a).max() / np.sqrt(np.mean(a * a))):4.1f} dB  |", ' '.join(f"{c}:{10 * np.log10(p[(fr >= c / 1.41) & (fr < c * 1.41)].sum() / tot + 1e-9):5.1f}" for c in (31, 63, 125, 250, 500, 1000, 2000, 4000, 8000, 16000)))
