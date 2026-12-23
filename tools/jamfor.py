"""python tools/jamfor.py fore efter   Jämför stillbilderna från shot jamfor och ritar en karta över skillnaderna."""
import sys, glob, os
import numpy as np
from PIL import Image
a, b = sys.argv[1:3]; rows = []
for f in sorted(glob.glob(f"shots/jmf_{a}_*.png")):
    g = f.replace(f"_{a}_", f"_{b}_")
    x = np.asarray(Image.open(f).convert("RGB")).astype(int); y = np.asarray(Image.open(g).convert("RGB")).astype(int)
    d = np.abs(x - y).max(2); rows.append(((d > 24).mean() * 100, os.path.basename(f)[4 + len(a) + 1:-4], d, f, g))
rows.sort(key=lambda r: -r[0])
for r in rows: print(f"  {r[1]:12s} {r[0]:.2f}% av bildpunkterna skiljer synligt")
s = Image.new("RGB", (1920, 1080 // 2 * 3))
for i, r in enumerate(rows[:3]):
    s.paste(Image.open(r[3]).convert("RGB").resize((960, 540)), (0, i * 540)); s.paste(Image.open(r[4]).convert("RGB").resize((960, 540)), (960, i * 540))
s.save("shots/jmf_ark.png")
r = rows[0]; Image.fromarray(np.clip(r[2] * 3, 0, 255).astype("uint8")).resize((1280, 720)).save("shots/jmf_diff.png")
