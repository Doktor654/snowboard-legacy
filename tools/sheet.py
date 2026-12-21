"""python tools/sheet.py ut.png kolumner bild1 bild2 ...  (namn i shots/)"""
import sys
from PIL import Image
o, c, f = sys.argv[1], int(sys.argv[2]), sys.argv[3:]
im = [Image.open(f'shots/{n}.png').convert('RGB') for n in f]; w = 1920 // c; h = int(w * im[0].height / im[0].width); r = -(-len(im) // c)
s = Image.new('RGB', (w * c, h * r))
for i, m in enumerate(im): s.paste(m.resize((w, h), Image.LANCZOS), (i % c * w, i // c * h))
s.save(f'shots/{o}')
