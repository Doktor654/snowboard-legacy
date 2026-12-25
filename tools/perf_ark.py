"""python tools/perf_ark.py fore efter hill 1 9 10   Lägger bilderna från shot perf sida vid sida: före till vänster, efter till höger.
Sparar shots/perf_ark_<bana>.png. Siffrorna är platserna (0-8 längs banan, 9-10 skogen från luften)."""
import sys
from PIL import Image, ImageDraw, ImageFont

a, b, course = sys.argv[1:4]
spots = [int(x) for x in sys.argv[4:]] or [1, 9, 10]
W, H = 960, 540
try:
    font = ImageFont.truetype("arialbd.ttf", 30)
except OSError:
    font = ImageFont.load_default()
sheet = Image.new("RGB", (W * 2, H * len(spots)), "black")
d = ImageDraw.Draw(sheet)
for row, i in enumerate(spots):
    for col, tag in enumerate([a, b]):
        img = Image.open(f"shots/perf_{tag}_{course}_{i}.png").convert("RGB").resize((W, H), Image.LANCZOS)
        sheet.paste(img, (col * W, row * H))
        label = ("FÖRE" if col == 0 else "EFTER") + f"  {course} {i}"
        d.text((col * W + 18, row * H + 14), label, font=font, fill="white", stroke_width=3, stroke_fill="black")
sheet.save(f"shots/perf_ark_{course}.png")
print(f"shots/perf_ark_{course}.png")
