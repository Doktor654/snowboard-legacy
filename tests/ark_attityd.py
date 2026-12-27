"""Sätter ihop bilderna från --shot attityd:ark till ett ark med alla åtta. python tests/ark_attityd.py fart|still ut.png"""
import sys
from PIL import Image, ImageDraw, ImageFont
W, H = 470, 500
crew = [("RAGGE", "Hands in pockets", "e0702e"), ("GUN-BRITT", "Ballet on snow", "f08fb0"), ("SLASKEN", "Barely in control", "b9e03a"), ("LILL-JOCKE", "Tuck. Always tuck", "4fb4ff"),
        ("DORIS", "One hand behind her back", "a77bff"), ("BETTAN", "Low, wide, angry", "35d0a0"), ("KEBAB-KENT", "Rides it like a moped", "ffb02e"), ("NISSE P", "Floats", "e8e2d2")]
idle = ["Too tired for this", "Judging your outfit", "Itchy", "Revving", "Unimpressed", "Warming up the fists", "Where's the food", "Praying to the butter"]
kind = sys.argv[1]
fat = ImageFont.truetype("C:/Windows/Fonts/impact.ttf", 44); pen = ImageFont.truetype("C:/Windows/Fonts/segoeprb.ttf", 22)
out = Image.new("RGB", (W * 4 + 40, (H + 20) * 2 + 20), "#1d1b1c"); d = ImageDraw.Draw(out)
for i, (n, t, c) in enumerate(crew):
    m = Image.open(f"shots/ark_{kind}{i}.png").convert("RGB"); w = int(890 * W / H)
    m = m.crop((960 - w // 2, 170, 960 + w // 2, 1060)).resize((W, H), Image.LANCZOS)
    x, y = 8 + (i % 4) * (W + 8), 12 + (i // 4) * (H + 20); out.paste(m, (x, y))
    tw = int(d.textlength(n, font=fat)); t = idle[i] if kind == "still" else t; pw = int(d.textlength(t, font=pen))
    d.rectangle((x, y, x + tw + 30, y + 62), fill="#1d1b1c"); d.rectangle((x + 5, y + 5, x + tw + 25, y + 57), fill="#" + c); d.text((x + 15, y + 3), n, font=fat, fill="#1d1b1c")
    d.rectangle((x, y + H - 40, x + pw + 24, y + H), fill="#1d1b1c"); d.text((x + 12, y + H - 39), t, font=pen, fill="#f3ecd9")
out.save(sys.argv[2])
