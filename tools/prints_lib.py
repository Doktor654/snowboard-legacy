"""Ritverktyg: SVG -> PNG genom Edge (finns i Windows). Mått i millimeter."""
import os, time, subprocess, random, math, shutil, tempfile, hashlib
from concurrent.futures import ThreadPoolExecutor
from PIL import Image
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); TMP = os.path.join(ROOT, 'shots', 'svg'); os.makedirs(TMP, exist_ok=True)
EDGE = 'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe'

def render(jobs, workers=4):
    """jobs: [(fil ut, svg-innehåll, bredd mm, höjd mm, px bredd, px höjd, efterbehandling)]. Hoppar över oförändrade."""
    def one(j):
        out, body, w, h, pw, ph, post = j; out = os.path.abspath(out); key = hashlib.md5(repr((body, w, h, pw, ph, getattr(post, '__name__', ''))).encode()).hexdigest(); kf = os.path.join(TMP, os.path.basename(out) + '.key')
        if os.path.exists(out) and os.path.exists(kf) and open(kf).read() == key: return 0
        n = os.path.join(TMP, os.path.basename(out)[:-4]); html = f'<html><body style="margin:0;background:transparent;overflow:hidden"><svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="{pw}" height="{ph}" viewBox="0 0 {w} {h}" preserveAspectRatio="none">{DEFS}{body}</svg></body></html>'
        open(n + '.html', 'w', encoding='utf8').write('<!doctype html><meta charset="utf8">' + html); prof = tempfile.mkdtemp(prefix='edge_')
        subprocess.run([EDGE, '--headless=new', '--disable-gpu', '--no-first-run', '--disable-extensions', '--hide-scrollbars', '--force-device-scale-factor=1', f'--user-data-dir={prof}', '--default-background-color=00000000', f'--window-size={pw},{ph + 200}', f'--screenshot={os.path.abspath(n)}.png', 'file:///' + os.path.abspath(n).replace('\\', '/') + '.html'], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=60)
        for _ in range(400):  # Edge svarar innan bilden är sparad
            time.sleep(.1)
            try: im = Image.open(n + '.png'); im.load(); break
            except (FileNotFoundError, OSError, SyntaxError): pass
        else: raise RuntimeError('ingen bild: ' + n)
        shutil.rmtree(prof, ignore_errors=True); im = im.convert('RGBA').crop((0, 0, pw, ph)); im = post(im) if post else im; im.save(out); os.remove(n + '.png'); open(kf, 'w').write(key); return 1
    with ThreadPoolExecutor(workers) as ex: r = list(ex.map(one, jobs))
    print(f'{sum(r)} ritade av {len(jobs)}')

# filter: rough = ojämn schablonkant, grunge = nött tryck, spray = sprejkant, ink = handritad linje
DEFS = '''<defs>
<filter id="rough" x="-5%" y="-5%" width="110%" height="110%"><feTurbulence type="fractalNoise" baseFrequency=".035" numOctaves="4" seed="3" result="n"/><feDisplacementMap in="SourceGraphic" in2="n" scale="5" xChannelSelector="R" yChannelSelector="G"/></filter>
<filter id="ink" x="-5%" y="-5%" width="110%" height="110%"><feTurbulence type="fractalNoise" baseFrequency=".02" numOctaves="2" seed="8" result="n"/><feDisplacementMap in="SourceGraphic" in2="n" scale="6" xChannelSelector="R" yChannelSelector="G"/></filter>
<filter id="grunge" x="-5%" y="-5%" width="110%" height="110%"><feTurbulence type="fractalNoise" baseFrequency=".035" numOctaves="4" seed="3" result="n"/><feDisplacementMap in="SourceGraphic" in2="n" scale="4" xChannelSelector="R" yChannelSelector="G" result="d"/><feTurbulence type="fractalNoise" baseFrequency=".05" numOctaves="5" seed="21" result="g"/><feColorMatrix in="g" type="matrix" values="0 0 0 0 0  0 0 0 0 0  0 0 0 0 0  0 14 0 0 -4.35" result="m"/><feComposite in="d" in2="m" operator="in"/></filter>
<filter id="worn" x="-5%" y="-5%" width="110%" height="110%"><feTurbulence type="fractalNoise" baseFrequency=".03" numOctaves="5" seed="41" result="g"/><feColorMatrix in="g" type="matrix" values="0 0 0 0 0  0 0 0 0 0  0 0 0 0 0  0 14 0 0 -5.9" result="m"/><feComposite in="SourceGraphic" in2="m" operator="in"/></filter>
<filter id="spray" x="-15%" y="-15%" width="130%" height="130%"><feGaussianBlur in="SourceAlpha" stdDeviation="5" result="b"/><feTurbulence type="fractalNoise" baseFrequency=".55" numOctaves="2" seed="5" result="g"/><feColorMatrix in="g" type="matrix" values="0 0 0 0 0  0 0 0 0 0  0 0 0 0 0  0 9 0 0 -4.3" result="m"/><feComposite in="b" in2="m" operator="in" result="dust"/><feFlood flood-color="black" result="x"/><feComposite in="SourceGraphic" in2="SourceGraphic" operator="over" result="s"/><feMerge><feMergeNode in="s"/></feMerge></filter>
</defs>'''
