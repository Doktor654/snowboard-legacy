"""Megahoppens texturer: mega_pal (färgrutor), mega_sheet (banderoller, flaggor, skyltar) och mega_snow (färg på snön). Kör: python tools/make_mega.py"""
import os, math
from PIL import Image, ImageDraw, ImageFont
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'textures')
rgb = lambda h: tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))
FAT = 'C:/Windows/Fonts/impact.ttf'; PEN = 'C:/Windows/Fonts/segoescb.ttf'
INK, CREAM, PINK, TEAL, GOLD, RED, VIOLET = '1c1a1b', 'f3ecd9', 'e8466e', '2fa39a', 'd3a22c', 'c4482a', '5d4585'


def word(s, col, w, h, font=FAT, edge=None, thick=0, rot=0, slant=0.0):
    f = ImageFont.truetype(font, 300); b = f.getbbox(s, stroke_width=thick)
    im = Image.new('RGBA', (b[2] - b[0] + 20, b[3] - b[1] + 20)); d = ImageDraw.Draw(im)
    d.text((10 - b[0], 10 - b[1]), s, font=f, fill=(*rgb(col), 255), stroke_width=thick, stroke_fill=(*rgb(edge or col), 255))
    if slant: im = im.transform((int(im.width + abs(slant) * im.height), im.height), Image.AFFINE, (1, slant, -slant * im.height if slant > 0 else 0, 0, 1, 0), Image.BICUBIC)
    k = min(w / im.width, h / im.height); im = im.resize((int(im.width * k), int(im.height * k)), Image.LANCZOS)
    return im.rotate(rot, expand=True, resample=Image.BICUBIC)


def put(im, t, cx, cy): im.alpha_composite(t, (int(cx - t.width / 2), int(cy - t.height / 2)))


# färgrutor, 8 x 2. Ordningen används av tools/blender/hill_mega.py
PAL = ['e9b48f', 'f2efe6', '7a4a2e', '34506b', 'c4482a', '2c2a30', 'd3a22c', 'e8466e', '2fa39a', '5b6b3a', '8b8f99', 'd98a6a', '5d4585', 'f3ecd9', 'a9cfe0', '3a2a22']
pal = Image.new('RGB', (512, 128)); d = ImageDraw.Draw(pal)
for i, c in enumerate(PAL): d.rectangle([i % 8 * 64, i // 8 * 64, i % 8 * 64 + 63, i // 8 * 64 + 63], fill=rgb(c))
pal.save(os.path.join(OUT, 'mega_pal.png'), optimize=True)

sh = Image.new('RGBA', (2048, 2048), (*rgb(INK), 255)); d = ImageDraw.Draw(sh)
for k, (name, bg, fg, edge) in enumerate([('MORFAR', PINK, CREAM, INK), ('GAMMELMORFAR', INK, GOLD, CREAM)]):
    y = k * 256; d.rectangle([0, y, 2048, y + 255], fill=rgb(bg))
    for x in range(0, 2048, 64):
        for r, off in ((y, 0), (y + 224, 32)): d.rectangle([x + off, r, x + off + 31, r + 31], fill=rgb(CREAM if k == 0 else GOLD))
    put(sh, word(name, fg, 1150 if k == 0 else 1500, 165, edge=edge, thick=16), 1024, y + 128)
    for x in ((250, 1798) if k == 0 else (120, 1928)): # flugor på sidorna
        q = 62; d.polygon([(x, y + 128), (x - q, y + 128 - 42), (x - q, y + 128 + 42)], fill=rgb(fg)); d.polygon([(x, y + 128), (x + q, y + 128 - 42), (x + q, y + 128 + 42)], fill=rgb(fg)); d.ellipse([x - 17, y + 111, x + 17, y + 145], fill=rgb(INK if k == 0 else RED))
# fjäderflaggor 256 x 768
for i, (s, bg, fg, st) in enumerate([('HAGEL', INK, GOLD, TEAL), ('SLASK', RED, CREAM, INK), ('GNAG', VIOLET, CREAM, GOLD), ('RÅTTA', GOLD, INK, RED), ('FOLKÖL', CREAM, RED, TEAL), ('KLADD', PINK, CREAM, INK), ('DUVSLAG', TEAL, CREAM, INK), ('SEND IT', 'ef8420', INK, CREAM)]):
    x = i * 256; d.rectangle([x, 512, x + 255, 1279], fill=rgb(bg))
    for j in range(3): d.polygon([(x, 1130 + j * 46), (x + 255, 1070 + j * 46), (x + 255, 1092 + j * 46), (x, 1152 + j * 46)], fill=rgb(st))
    t = word(s, fg, 520, 170).rotate(90, expand=True, resample=Image.BICUBIC); put(sh, t, x + 128, 512 + 300)
# skyltarna som gubbarna håller upp, 512 x 512
for i, (s, sub, bg, fg) in enumerate([('HYFSAT', 'seen worse', CREAM, RED), ('VA?', 'speak up', CREAM, VIOLET)]):
    x = i * 512; d.rectangle([x, 1280, x + 511, 1791], fill=rgb(bg)); d.rectangle([x + 22, 1302, x + 489, 1769], outline=rgb(fg), width=14)
    put(sh, word(s, fg, 400, 220, rot=4), x + 256, 1490); put(sh, word(sub, INK, 370, 80, PEN, rot=3), x + 256, 1680)
sh.convert('RGB').save(os.path.join(OUT, 'mega_sheet.png'), optimize=True)

# färg på snön: siffror 30 till 110 (256 x 256, fyra per rad) och namnen
sn = Image.new('RGBA', (2048, 1024), (*rgb(PINK), 0))
for i, n in enumerate(range(30, 120, 10)):
    if i < 8: put(sn, word(str(n), PINK if n < 80 else VIOLET, 230, 220, slant=.12), i * 256 + 128, 128)
    else: put(sn, word(str(n), VIOLET, 230, 220, slant=.12), 128, 384)
put(sn, word('MORFAR', PINK, 1600, 236, edge=INK, thick=7), 1130, 384)
put(sn, word('GAMMELMORFAR', VIOLET, 1980, 236, edge=INK, thick=7), 1024, 640)
a = sn.load()
import random; rnd = random.Random(3); d = ImageDraw.Draw(sn) # snön lyser igenom i små fläckar, som sprejad färg
for _ in range(5200):
    x, y, r = rnd.randrange(2048), rnd.randrange(768), rnd.choice((1, 1, 2, 2, 3)); d.ellipse([x - r, y - r, x + r, y + r], fill=(*rgb(PINK), 0))
d.rectangle([0, 800, 2047, 1023], fill=(*rgb(PINK), 235)); d.rectangle([1024, 800, 2047, 1023], fill=(*rgb(VIOLET), 235)) # hela fält för strecken
sn.save(os.path.join(OUT, 'mega_snow.png'), optimize=True)
