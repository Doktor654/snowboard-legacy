"""python tools/sheet.py ut.png kolumner bild1 bild2 ...  (namn i shots/, "bild:Etikett" skriver ett namn på bilden)"""
import sys
from PIL import Image, ImageDraw, ImageFont
o, c, f = sys.argv[1], int(sys.argv[2]), [a.partition(':')[::2] for a in sys.argv[3:]]
im = [Image.open(f'shots/{n}.png').convert('RGB') for n, _ in f]; w = 1920 // c; h = int(w * im[0].height / im[0].width); r = -(-len(im) // c)
s = Image.new('RGB', (w * c, h * r))
for i, m in enumerate(im):
    s.paste(m if m.size == (w, h) else m.resize((w, h), Image.LANCZOS), (i % c * w, i // c * h))
    if f[i][1]: ImageDraw.Draw(s).text((i % c * w + 14, i // c * h + 8), f[i][1], 'white', ImageFont.truetype('arialbd.ttf', 30), stroke_width=4, stroke_fill='black')
s.save(f'shots/{o}')
