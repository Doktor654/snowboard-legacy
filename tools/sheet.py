"""python tools/sheet.py ut.png kolumner bild bild ...   Klistrar ihop bilder ur shots/"""
import sys
from PIL import Image
out, n, names = sys.argv[1], int(sys.argv[2]), sys.argv[3:]
w = 1920 // n; h = w * 9 // 16; o = Image.new('RGB', (1920, h * -(-len(names) // n)))
for i, k in enumerate(names): o.paste(Image.open(f'shots/{k}.png').convert('RGB').resize((w, h), Image.LANCZOS), (i % n * w, i // n * h))
o.save(f'shots/{out}')
