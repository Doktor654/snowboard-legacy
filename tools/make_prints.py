"""Ritar alla tryck: python tools/make_prints.py [boards|wear]. Kräver Edge (finns i Windows) och Pillow."""
import os, sys, glob
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from prints_lib import render, ROOT
TEX = os.path.join(ROOT, 'assets', 'textures'); WEAR = os.path.join(TEX, 'wear'); os.makedirs(WEAR, exist_ok=True)
def scars(im, seed, n, moln=1):  # repor och matt slitage, starkast vid kanterna
    R = np.random.default_rng(seed); A = np.asarray(im).astype(np.float32); h, w = A.shape[:2]; f = np.asarray(Image.fromarray((R.random((h // 48, w // 48)) * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC), np.float32) / 255; A[..., :3] *= (1 - moln * (.045 - .07 * f))[..., None]; from PIL import ImageDraw
    im = Image.fromarray(A.clip(0, 255).astype(np.uint8)); ov = Image.new('RGBA', im.size); d = ImageDraw.Draw(ov)
    for _ in range(n): x, y = R.uniform(0, w), R.uniform(0, h); l = R.uniform(60, 700); c = (245, 243, 238) if R.random() < .6 else (30, 28, 28); d.line([(x, y), (x + l, y + R.uniform(-14, 14))], fill=(*c, int(R.uniform(50, 170))), width=int(R.integers(1, 4)))
    im.alpha_composite(ov); return im
def top_(i):
    def f(im): im = scars(im, i, 26) if i < 14 else scars(im, i, 6, .3); im.putalpha(255); return im.rotate(90, expand=True)
    f.__name__ = f't{i}'; return f
def base_(i):
    def f(im): im = scars(im, i + 50, 90) if i < 14 else scars(im, i + 50, 14, .3); im.putalpha(255); return im.rotate(90, expand=True).transpose(Image.FLIP_LEFT_RIGHT)
    f.__name__ = f'b{i}'; return f
def boards():
    import prints_boards as P
    return [j for i, (a, b) in P.B.items() for j in ((os.path.join(TEX, f'board_{i}_top.png'), a, 1560, 300, 4096, 1024, top_(i)), (os.path.join(TEX, f'board_{i}_base.png'), b, 1560, 300, 4096, 1024, base_(i)))]
if __name__ == '__main__':
    a = sys.argv[1:] or ['boards', 'wear']; J = []
    if 'boards' in a: J += boards()
    if 'wear' in a:
        import importlib
        for m in ('prints_tops', 'prints_small'):
            if os.path.exists(os.path.join(ROOT, 'tools', m + '.py')): J += importlib.import_module(m).jobs(WEAR)
    if 'boards' in a: import prints_rides; J.append((os.path.join(TEX, 'ride_fit.png'), prints_rides.swatches(), 400, 200, 512, 256, None))
    only = [x for x in a if x not in ('boards', 'wear')]  # t.ex. wear p_jeans h_l eller boards board_14: bara de som börjar så
    if only: J = [j for j in J if os.path.basename(j[0]).startswith(tuple(only))]
    render(J, 6)
