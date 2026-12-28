"""Texturerna runt megahoppen: mega_pal (färgrutor), mega_sign (skyltarna de håller) och mega_snow (färg på snön). Kör: python tools/make_mega.py"""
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

sh = Image.new('RGBA', (1024, 512)); d = ImageDraw.Draw(sh)
# skyltarna som gubbarna håller upp, 512 x 512
for i, (s, sub, bg, fg) in enumerate([('HYFSAT', 'seen worse', CREAM, RED), ('VA?', 'speak up', CREAM, VIOLET)]):
    x = i * 512; d.rectangle([x, 0, x + 511, 511], fill=rgb(bg)); d.rectangle([x + 22, 22, x + 489, 489], outline=rgb(fg), width=14)
    put(sh, word(s, fg, 400, 220, rot=4), x + 256, 210); put(sh, word(sub, INK, 370, 80, PEN, rot=3), x + 256, 400)
sh.convert('RGB').save(os.path.join(OUT, 'mega_sign.png'), optimize=True)

# namnen som sprejas på hoppens ramper
sn = Image.new('RGBA', (2048, 512), (*rgb(PINK), 0))
put(sn, word('MORFAR', PINK, 1600, 236, edge=INK, thick=7), 1024, 128)
put(sn, word('GAMMELMORFAR', VIOLET, 1980, 236, edge=INK, thick=7), 1024, 384)
import random; rnd = random.Random(3); d = ImageDraw.Draw(sn) # snön lyser igenom i små fläckar, som sprejad färg
for _ in range(3500):
    x, y, r = rnd.randrange(2048), rnd.randrange(512), rnd.choice((1, 1, 2, 2, 3)); d.ellipse([x - r, y - r, x + r, y + r], fill=(*rgb(PINK), 0))
sn.save(os.path.join(OUT, 'mega_snow.png'), optimize=True)
