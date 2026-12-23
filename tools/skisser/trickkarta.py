"""Trickkarta: varje nytt trick på bild och hur man gör det. Bilderna: sh tools/shot.sh tricks:grepp tricks:rail tricks:snow tricks:flip tricks:over tricks:ut
python tools/skisser/trickkarta.py  ->  shots/karta_1.png ... karta_4.png"""
import glob, math
from PIL import Image, ImageDraw, ImageFont
F = [f for f in glob.glob('assets/fonts/*.ttf') + glob.glob('assets/fonts/*.otf')]
def font(s, bold=True): return ImageFont.truetype('C:/Windows/Fonts/' + ('segoeuib.ttf' if bold else 'segoeui.ttf'), s)
BG, CARD, INK, DIM, YEL = '#14161c', '#20242e', '#f5f1e6', '#aab0bd', '#e9b23a'
S = 2; W = 1800
UP, DN, L, R, UL, UR, DL, DR = (0, -1), (0, 1), (-1, 0), (1, 0), (-.7, -.7), (.7, -.7), (-.7, .7), (.7, .7)

def icon(d, x, y, k):
    """Ritar en knapp, ger bredden. ('v', håll) = vänster spak, ('h', håll) = höger spak, annars text"""
    h = 40
    if isinstance(k, tuple):
        c = (x + 22, y + h / 2); d.ellipse((c[0] - 20, c[1] - 20, c[0] + 20, c[1] + 20), outline=INK, width=3)
        v = k[1]; e = (c[0] + v[0] * 17, c[1] + v[1] * 17)
        n = math.hypot(*v); u = (v[0] / n, v[1] / n); p = (-u[1], u[0])
        d.line((c[0] - u[0] * 9, c[1] - u[1] * 9, c[0] + u[0] * 5, c[1] + u[1] * 5), fill=YEL, width=6)
        t = (c[0] + u[0] * 15, c[1] + u[1] * 15); b = (c[0] + u[0] * 3, c[1] + u[1] * 3)
        d.polygon([t, (b[0] + p[0] * 9, b[1] + p[1] * 9), (b[0] - p[0] * 9, b[1] - p[1] * 9)], fill=YEL)
        d.text((x + 22, y + h + 8), 'V' if k[0] == 'v' else 'H', font=font(15), fill=DIM, anchor='mm'); return 44
    if k in ('A',):
        d.ellipse((x, y, x + h, y + h), fill='#4caf50'); d.text((x + h / 2, y + h / 2 - 1), k, font=font(24), fill='white', anchor='mm'); return h
    if k in ('RB', 'RT'):
        d.rounded_rectangle((x, y, x + 58, y + h), 10, fill='#4a5164'); d.text((x + 29, y + h / 2 - 1), k, font=font(23), fill='white', anchor='mm'); return 58
    w = d.textlength(k, font=font(24)); d.text((x, y + h / 2 - 1), k, font=font(24), fill=INK, anchor='lm'); return w

def pic(n, w, h, zoom, cy=.5):
    im = Image.open(f'shots/trick_{n}.png').convert('RGB'); a = w / h; ch = im.height * zoom; cw = ch * a
    if cw > im.width: cw = im.width; ch = cw / a
    x = (im.width - cw) / 2; y = min(max(im.height * cy - ch / 2, 0), im.height - ch)
    return im.crop((int(x), int(y), int(x + cw), int(y + ch))).resize((w, h), Image.LANCZOS)

def sheet(out, title, sub, cols, tiles, ph, zoom):
    g = 20; cw = (W - g * (cols + 1)) // cols; th = ph + 178; rows = -(-len(tiles) // cols)
    o = Image.new('RGB', (W, 130 + rows * (th + g)), BG); d = ImageDraw.Draw(o)
    d.text((g, 20), title, font=font(48), fill=YEL); d.text((g + 2, 82), sub, font=font(25, False), fill=DIM)
    for i, (name, pics, keys, txt) in enumerate(tiles):
        x = g + i % cols * (cw + g); y = 130 + i // cols * (th + g)
        d.rounded_rectangle((x, y, x + cw, y + th), 14, fill=CARD)
        n = len(pics); pw = (cw - (n - 1) * 4) // n
        for j, p in enumerate(pics): o.paste(pic(p, pw, ph, zoom), (x + j * (pw + 4), y))
        d.text((x + 16, y + ph + 8), name, font=font(31), fill=INK)
        kx = x + 16
        for k in keys: kx += icon(d, kx, y + ph + 56, k) + 10
        assert kx < x + cw, name
        assert d.textlength(txt, font=font(21, False)) < cw - 26, (name, d.textlength(txt, font=font(21, False)), cw)
        d.text((x + 16, y + ph + 124), txt, font=font(21, False), fill=DIM)
    o.save(f'shots/{out}.png')

s4 = lambda n, k=4: [f'{n}_{i + 1}' for i in range(k)]
sheet('karta_1', 'GRABBAR', 'Håll RB och dra höger spak (H) i luften. Utan RB får du det vanliga greppet åt samma håll.', 4, [
    ('Rocket Air', ['rocket'], ['RB', '+', ('h', UP)], 'Båda händerna på nosen'),
    ('Bloody Dracula', ['dracula'], ['RB', '+', ('h', DN)], 'Båda händerna på svansen'),
    ('Truck Driver', ['truck'], ['RB', '+', ('h', L)], 'En hand på varje kant'),
    ('Crail', ['crail'], ['RB', '+', ('h', R)], 'Bakre handen fram till nosen'),
    ('Nuclear', ['nuclear'], ['RB', '+', ('h', UL)], 'Bakre handen över till hälkanten'),
    ('Japan', ['japan'], ['RB', '+', ('h', UR)], 'Främre handen, brädan bakom ryggen'),
    ('Roast Beef', ['roast'], ['RB', '+', ('h', DL)], 'Bakre handen mellan benen')], 340, .72)
sheet('karta_2', 'FLIPPAR OCH SNURRAR', 'Vänster spak (V) i luften, för vanlig fot fram. Kör du goofy är höger och vänster tvärtom.', 1, [
    ('Rodeo', s4('rodeo', 5), ['A', 'sedan håll', ('v', DL)], 'Bakåtflip med snurr åt vänster. Bakåt + höger är Cork, som fanns förut.'),
    ('Misty', s4('misty', 5), ['A', 'sedan håll', ('v', UR), 'eller', ('v', UL)], 'Framåtflip med snurr. Släpp spaken när du har snurrat ett varv.'),
    ('McTwist 540', s4('mctwist', 5), ['A', 'sedan håll', ('v', UR), 'lite över en sekund'], 'Som Misty åt höger men ett halvt varv till. Kräver ett stort hopp.'),
    ('Shifty', s4('shifty', 3), ['Hopp, tryck', ('v', L), 'sedan', ('v', R), 'och släpp'], 'Vrid ut brädan ett kvarts varv och ta tillbaka den innan du landar.')], 320, .78)
sheet('karta_3', 'RÄCKEN', 'Vänster spak (V) fram eller bak lägger vikten på änden. RT vrider brädan på tvären. LT funkar också.', 3, [
    ('Nosepress', ['nosepress'], ['På räcket', ('v', UP)], 'Vikten på nosen, svansen i luften'),
    ('5-0', ['fiveo'], ['På räcket', ('v', DN)], 'Vikten på svansen, nosen i luften'),
    ('Noseslide', ['noseslide'], ['RT', 'sedan', ('v', UP)], 'På tvären med räcket under nosen'),
    ('Tailslide', ['tailslide'], ['RT', 'sedan', ('v', DN)], 'På tvären med räcket under svansen'),
    ('Lipslide', ['lipslide'], ['Hoppa från sidan, håll', 'RT'], 'Tryck V åt sidan du kom från'),
    ('Noseblunt', ['noseblunt'], ['Lipslide', 'sedan', ('v', UP)], 'Lipslide med vikten på nosen'),
    ('Bluntslide', ['bluntslide'], ['Lipslide', 'sedan', ('v', DN)], 'Lipslide med vikten på svansen')], 330, .74)
sheet('karta_4', 'IN OCH UT FRÅN RÄCKEN', 'Alla tre är trekvarts varv. Släpp vänster spak (V) efter ungefär en halv sekund.', 1, [
    ('270 On', s4('in270'), ['A', 'sedan håll', 'RT', '+', ('v', R), 'eller', ('v', L)], 'Snurra in och landa på tvären. Släpp inte RT förrän du är på räcket.'),
    ('270 Out', s4('ut270'), ['RT', 'på räcket, sedan', 'A', 'och', ('v', R)], 'Hoppa av och snurra vidare åt samma håll som brädan vreds.'),
    ('Pretzel 270', s4('pretzel'), ['RT', 'på räcket, sedan', 'A', 'och', ('v', L)], 'Hoppa av och snurra tillbaka åt andra hållet. Svårast av de tre.')], 330, .74)
sheet('karta_5', 'PÅ SNÖN', 'Eurocarve och Layback är tvärtom om du kör goofy.', 3, [
    ('Eurocarve', ['eurocarve'], ['RB', '+', ('v', R)], 'Lägg dig platt i svängen, i fart'),
    ('Layback', ['layback'], ['RB', '+', ('v', L)], 'Samma sak på hälkanten, bakåtlutad'),
    ('Slash', ['slash'], ['RB', '+', ('v', DN)], 'Tvärbromsa och spruta snö')], 380, .8)
sheet('karta_6', 'BONK', 'Hoppa och kom ner på en tunna, pall eller låda. Du studsar vidare av dig själv.', 1, [
    ('Bonk', s4('bonk', 3), ['A', 'och landa på en grej'], 'Styr dit hoppet, resten sköter sig självt.')], 380, .7)
