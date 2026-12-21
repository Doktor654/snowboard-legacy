"""Ikonen: rått-loggan från brädan som klistermärke -> assets/icon.png och icon.ico"""
from PIL import Image, ImageDraw
b = Image.open('assets/textures/board_0_top.png').convert('RGB'); w, h = b.size
c = b.crop((0, h // 2 - w // 2, w, h // 2 + w // 2)).resize((400, 400), Image.LANCZOS)
m = Image.new('L', (512, 512), 0); ImageDraw.Draw(m).rounded_rectangle((20, 20, 492, 492), 96, fill=255)
i = Image.new('RGBA', (512, 512), (0, 0, 0, 0)); i.paste((251, 248, 238, 255), (0, 0), m)
m2 = Image.new('L', (512, 512), 0); ImageDraw.Draw(m2).rounded_rectangle((48, 48, 464, 464), 74, fill=255)
j = Image.new('RGBA', (512, 512), (196, 72, 42, 255)); p = c.convert('L').point(lambda v: 255 if v > 150 else 0); j.paste((29, 27, 28, 255), (0, 0, 512, 512)); j.paste((243, 236, 217, 255), (56, 56), p)
i.paste(j, (0, 0), m2); i.save('assets/icon.png'); i.save('assets/icon.ico', sizes=[(s, s) for s in (16, 32, 48, 64, 128, 256)])
