"""Skulpterade frisyrer: ett heltäckande hårskal plus tjocka, formade lockar som ligger på exakt avstånd från skallen."""
import numpy as np
import sdf, face

un = lambda v: v / (np.linalg.norm(v, axis=-1, keepdims=True) + 1e-9)
line = face.hairline


def walk(B, p, flow, length, height, K=13, gravity=None):
    """Går längs skallen i riktningen flow(q, k); height(k) är exakt avstånd ut från skallen."""
    st = (length / (K - 1))[:, None]; q = p.copy(); pts = []; ups = []
    for i in range(K):
        k = i / (K - 1); d, n = B.dist(q); free = np.zeros(len(q)) if gravity is None else gravity(q, k)
        q = q + n * (((height(k, q) if height.__code__.co_argcount > 1 else height(k)) - d) * (1 - free) + np.maximum(.004 - d, 0) * free)[:, None]; pts.append(q.copy()); ups.append(n)
        v = flow(q, k); v = v - n * ((v * n).sum(1) * (1 - free))[:, None]; q = q + un(v) * st
    P = np.stack(pts, 1); U = np.stack(ups, 1)
    for _ in range(3): P[:, 1:-1] = .5 * P[:, 1:-1] + .25 * (P[:, :-2] + P[:, 2:]); U[:, 1:-1] = .5 * U[:, 1:-1] + .25 * (U[:, :-2] + U[:, 2:])
    return P, un(U)


def locks(P, U, wid, thick, tone, col, taper, sides=10, ridge=.16, N=None, tip=None):
    """Lockar med linsformat tvärsnitt och fåror. Färgen mörknar vid rot och undersida."""
    P, U = thin(P), thin(U); N = None if N is None else thin(N); sides = max(5, round(sides * .65)) if LITE else sides; G = U if N is None else N; N, K = P.shape[:2]; M = sides + 1; col = np.asarray(col, float)[None, None] if tip is None else np.asarray(col)[None, None] + (np.asarray(tip) - col)[None, None] * face.smooth(.35, .80, np.linspace(0, 1, K))[None, :, None]; t = un(np.gradient(P, axis=1)); s = un(np.cross(t, U)); u = un(np.cross(s, t)); a = np.arange(M) / sides * 2 * np.pi; k = np.linspace(0, 1, K); pr = np.interp(k, *taper)[None, :, None, None]
    ca = np.cos(a); sa = np.sin(a); rg = 1 + ridge * np.cos(3 * a + .6) * (sa > -.2)
    v = P[:, :, None] + s[:, :, None] * (ca * rg)[None, None, :, None] * wid[:, None, None, None] * pr + u[:, :, None] * (np.sign(sa) * np.abs(sa) ** .85 * rg)[None, None, :, None] * thick[:, None, None, None] * pr ** .6
    i, j = np.meshgrid(np.arange(K - 1), np.arange(sides), indexing='ij'); q = np.stack([i * M + j, (i + 1) * M + j, (i + 1) * M + j + 1, i * M + j + 1], -1).reshape(-1, 4)
    n = un(s[:, :, None] * (ca / wid[:, None, None] * thick[:, None, None])[..., None] * 1.5 + u[:, :, None] * sa[None, None, :, None] * .8 + .75 * G[:, :, None])
    uv = np.stack([np.broadcast_to((np.arange(N) * .37 % 1)[:, None, None] + a[None, None] / (2 * np.pi) * .5, (N, K, M)), np.broadcast_to(1 - k[None, :, None], (N, K, M))], -1)
    sh = (.50 + .60 * face.smooth(0, .75, k))[None, :, None] * (.60 + .40 * face.smooth(-.6, .7, sa))[None, None] * (1 + tone)[:, None, None]
    return dict(v=v.reshape(-1, 3), q=(q[None] + (np.arange(N) * K * M)[:, None, None]).reshape(-1, 4), uv=uv.reshape(-1, 2), col=np.clip(col[:, :, None] * np.broadcast_to(sh, (N, K, M))[..., None], 0, 1).reshape(-1, 3), n=n.reshape(-1, 3), tipk=np.broadcast_to((0 * k if tip is None else face.smooth(.35, .80, k))[None, :, None], (N, K, M)).reshape(-1))


def wisps(P, U, wid, thick, tone, col, taper, rng, per=2, ext=.12, w=.75, strip=(0, 6), N=None, tip=None, splay=.0035):
    """Tunna slingor med genomskinliga hårstrån ovanpå lockarna: mjuka toppar och finare yta."""
    P, U = thin(P), thin(U); N = None if N is None else thin(N); P = np.repeat(P, per, 0); G = np.repeat(U if N is None else N, per, 0); U = np.repeat(U, per, 0); wid = np.repeat(wid, per); thick = np.repeat(thick, per); tone = np.repeat(tone, per); n, K = P.shape[:2]; k = np.linspace(0, 1, K); pr = np.interp(k, *taper)[None, :, None]
    t = un(np.gradient(P, axis=1)); s = un(np.cross(t, U)); u = un(np.cross(s, t)); o = rng.uniform(-.75, .75, n)[:, None, None]; c = P + s * o * wid[:, None, None] * pr + u * (thick[:, None, None] * pr ** .6 * np.sqrt(1 - o ** 2) * 1.04 + .0005) + s * o * splay * k[None, :, None] ** 2
    c = np.concatenate([c, c[:, -1:] + t[:, -1:] * (ext * np.linalg.norm(np.diff(P, axis=1), axis=2).sum(1))[:, None, None]], 1); e = lambda x: np.concatenate([x, x[:, -1:]], 1); s, u, G = e(s), e(u), e(G); K += 1; k = np.linspace(0, 1, K); a = np.array([-1., 0, 1.]); ww = wid[:, None, None, None] * w * rng.uniform(.7, 1.2, n)[:, None, None, None] * np.interp(k, [0, .15, .7, 1], [.5, 1, 1, .7])[None, :, None, None]
    v = c[:, :, None] + s[:, :, None] * a[None, None, :, None] * ww - u[:, :, None] * (np.abs(a)[None, None, :, None] * ww * .38)
    i, j = np.meshgrid(np.arange(K - 1), np.arange(2), indexing='ij'); q = np.stack([i * 3 + j, i * 3 + j + 1, (i + 1) * 3 + j + 1, (i + 1) * 3 + j], -1).reshape(-1, 4); st = rng.integers(strip[0], strip[1], n)
    uv = np.stack([np.broadcast_to((st[:, None, None] + .5 + a[None, None] * .47) / 8, (n, K, 3)), np.broadcast_to(k[None, :, None], (n, K, 3))], -1); cc = np.asarray(col, float)[None] if tip is None else np.asarray(col)[None] + (np.asarray(tip) - col)[None] * face.smooth(.3, .75, k)[:, None]
    sh = (.58 + .62 * face.smooth(0, .8, k))[None, :] * (1 + tone * 1.3 + rng.uniform(-.13, .13, n))[:, None]; cl = np.broadcast_to((cc[None] * sh[..., None])[:, :, None], v.shape); nn = un(G[:, :, None] + s[:, :, None] * a[None, None, :, None] * .35)
    return dict(v=v.reshape(-1, 3), q=(q[None] + (np.arange(n) * K * 3)[:, None, None]).reshape(-1, 4), uv=uv.reshape(-1, 2), col=np.clip(cl, 0, 1).reshape(-1, 3), n=np.broadcast_to(nn, v.shape).reshape(-1, 3), alpha=True, tipk=np.broadcast_to((0 * k if tip is None else face.smooth(.3, .75, k))[None, :, None], (n, K, 3)).reshape(-1))


def both(P, U, wid, thick, tone, col, taper, rng, sides=10, per=2, **k):
    lk = {a: b for a, b in k.items() if a in ('N', 'tip')}
    return [locks(P, U, wid, thick, tone, col, taper, sides, **lk), wisps(P, U, wid, thick, tone, col, taper, rng, per, **k)]


def shell(B, thick, col, uv, fuzz=False):
    """Heltäckande hårlager direkt på huvudets yta."""
    v, q, n, t = B.layer(thick); c = np.clip(col * np.clip(.62 + .25 * n[:, 2:3], .4, 1), 0, 1)
    if fuzz: c = c * (1 + .40 * sdf.value_noise(v, 640, 12) + .15 * sdf.value_noise(v, 150, 13))[:, None]
    return dict(v=v, q=q, uv=uv(v), col=np.clip(c, 0, 1), n=n)


def texture(path, w=512, h=512, seed=3):
    """Upprepningsbar strådragning, ljusstyrka."""
    from PIL import Image
    rng = np.random.default_rng(seed); x = np.arange(w); y = np.arange(h)[:, None] / h; L = np.zeros((h, w))
    for f_, a in ((7, .20), (17, .22), (41, .24), (97, .20), (181, .14)):
        c = np.fft.irfft(np.fft.rfft(rng.normal(size=w)) * np.exp(-((np.arange(w // 2 + 1) - f_) / (f_ * .35)) ** 2), w); c /= c.std()
        sx = (x[None] + 5 * np.sin(2 * np.pi * (y + rng.random())) * (30 / (f_ + 20))) % w; i = sx.astype(int); t = sx - i; L += a * (c[i] * (1 - t) + c[(i + 1) % w] * t)
    L = np.clip(.78 + .20 * L, .3, 1); Image.fromarray((np.dstack([L] * 3) * 255).astype(np.uint8)).save(path)


def rim(B, deg, n, up=.002):
    """Rötter precis längs hårfästet, från -deg till +deg."""
    out = []
    for a in np.radians(np.linspace(-deg, deg, n)):
        e = np.radians(np.linspace(-30, 85, 60)); p = B.out(np.stack([np.cos(a) * np.cos(e), np.sin(a) * np.cos(e), np.sin(e)], 1)); out.append(p[np.argmax(line(p) > up)])
    return np.array(out)


def strands(path, w=2048, h=1024, seed=8):
    """Åtta remsor med hårstrån på genomskinlig botten. 0-5 raka, 6-7 krusiga. Roten är nederst."""
    from PIL import Image, ImageDraw, ImageFilter
    rng = np.random.default_rng(seed); S = 2; A = Image.new('L', (w * S, h * S), 0); L = Image.new('L', (w * S, h * S), 175); da, dl = ImageDraw.Draw(A), ImageDraw.Draw(L); sw = w * S / 8
    for k in range(8):
        cur = k >= 6
        for i in range(120 if not cur else 85):
            x0 = rng.normal(0, .26 if not cur else .20); x0 = np.clip(x0, -.46, .46); end = np.clip(1 - rng.exponential(.10) - abs(x0) * .55 * rng.random(), .35, .995); st = 0 if rng.random() < .8 else rng.uniform(0, .3); t = np.linspace(st, end, 60)
            x = x0 * (1 - .25 * t ** 2) + .035 * np.sin(t * rng.uniform(2, 6) + rng.uniform(0, 6)) * t + (rng.normal(0, .05) * np.maximum(t - .6, 0) * 2.5)
            if cur: x = x + rng.uniform(.05, .12) * np.sin(t * rng.uniform(16, 30) + rng.uniform(0, 6))
            x = np.clip(x, -.485, .485); wd = rng.uniform(2.0, 5.5) * S; b = int(np.clip(rng.normal(180, 34), 80, 255)); X = (k + .5 + x) * sw; Y = (1 - t) * h * S
            for j in range(59):
                q = wd * (1 - max(0, (t[j] - end + .22) / .22) ** 1.5 * .8); l = [(X[j], Y[j]), (X[j + 1], Y[j + 1])]; da.line(l, 255, max(1, round(q))); dl.line(l, b, max(1, round(q)))
    A = A.resize((w, h), Image.LANCZOS); L = L.resize((w, h), Image.LANCZOS); Image.merge('RGBA', (L, L, L, A)).save(path)


def scatter(B, n, seed, test, gap):
    """Jämnt spridda rötter på skallen där test(p) gäller."""
    i = np.arange(n) + .5; ph = np.arccos(1 - 1.5 * i / n); th = np.pi * (1 + 5 ** .5) * i + seed; p = B.out(np.stack([np.cos(th) * np.sin(ph), np.sin(th) * np.sin(ph), np.cos(ph)], 1)); p = p[test(p)]; s = np.zeros((0, 3))
    for a in p[np.random.default_rng(seed).permutation(len(p))]:
        if not len(s) or ((s - a) ** 2).sum(1).min() > gap ** 2: s = np.vstack([s, a])
    return s[np.argsort(s[:, 2])]


FLAT = lambda v: np.zeros((len(v), 2)) + .3
UV = lambda v: np.stack([np.arctan2(v[:, 1], v[:, 0] - -.012) / (2 * np.pi) * 4, v[:, 2] * 6], 1)
LITE = False


def thin(P):
    """Glesar ut lockens punkter för spelet."""
    K = P.shape[1]; return P if not LITE or K < 11 else P[:, np.unique(np.round(np.linspace(0, K - 1, K if K >= 24 else (K + 2) // 2 + 1)).astype(int))]


STYLES = ['buzz', 'crop', 'spikes', 'slick', 'mohawk', 'mullet', 'shag', 'curls', 'afro', 'bob', 'long', 'bun', 'braids', 'dreads']
TIP = ([0, .2, .45, .75, 1], [.35, .9, 1, .62, .03])


def build(F, B, style, seed=5):
    """-> lista med hårdelar."""
    rng = np.random.default_rng(seed); hc = np.array(F['hair_col']) * 1.30; sm = face.smooth; edge = lambda p: sm(-.001, .007, line(p) + .0016 * sdf.value_noise(p, 300, 5))
    if style == 'buzz': return [shell(B, lambda p, n: .0020 * edge(p) + .0006 * sdf.value_noise(p, 700, 3) * edge(p), hc * .85, lambda v: np.zeros((len(v), 2)) + .3, True)]
    if style == 'crop':  # korta sidor, kraftig lugg som sveper framåt och åt sidan
        z0 = lambda p: .152 + .010 * sm(.0, -.08, p[:, 0]) + .010 * sm(-.02, -.05, p[:, 1]); out = [shell(B, lambda p, n: edge(p) * (.0026 + .0085 * sm(-.004, .022, p[:, 2] - z0(p))), hc * .72, FLAT, True)]
        p = scatter(B, 1500, seed, lambda p: (p[:, 2] > z0(p) - .001) & (line(p) > -.001), .0128); n = len(p); r = rng.random((n, 5)); w = r[:, 0] - .5; fr = sm(-.03, .06, p[:, 0]); sd = sm(-.045, .02, p[:, 1])
        def flow(q, k):  # bena på höger sida, sveper över hjässan, fram och åt vänster
            bk = sm(-.035, -.085, q[:, 0]); return np.stack([.30 + .75 * fr - 1.3 * bk, (.95 - .55 * bk) * sm(-.075, -.045, q[:, 1]) + w * .40 + .35 * fr * k, -.75 * sm(.035, .062, np.abs(q[:, 1])) - .5 * bk], 1)
        L = (.074 + .012 * fr) * (.85 + .35 * r[:, 1]); H = .010 + .007 * r[:, 2] + .006 * fr
        P, U = walk(B, p, flow, L, lambda k: -.006 + (H + .006) * np.sin(np.minimum(k * 1.7, 1) * np.pi / 2) + (.014 * fr + .003) * r[:, 3] * k ** 2 - .004 * sm(.040, .060, np.abs(p[:, 1])), K=14)
        return out + both(P, U, .0072 * (.75 + .5 * r[:, 2]), .0036 + .0012 * r[:, 3], .13 * (r[:, 4] - .5) * 2, hc, TIP, rng, per=3)
    if style in ('bob', 'long'):
        px = .020 if style == 'bob' else .003; end = .022 if style == 'bob' else -.105; base = .0085 if style == 'bob' else .0070
        out = [shell(B, lambda p, n: edge(p) * (base * .62) * (1 - .75 * np.exp(-((p[:, 1] - px) / .0028) ** 2) * sm(0.143, 0.1596, p[:, 2]) * sm(-.07, -.03, p[:, 0])), hc * .62, UV)]
        t = np.linspace(-1.05, .93, 18); C = np.array([-.012, 0, .125]); a = B.out(np.stack([np.sin(t), np.full(18, (px + .006) / .095), np.cos(t)], 1)); b = B.out(np.stack([np.sin(t + .05), np.full(18, (px - .006) / .095), np.cos(t + .05)], 1)); m_ = lambda p: p[line(p) > -.004]
        low = scatter(B, 900, seed, lambda p: (line(p) > .006) & (line(p) < .060) & (p[:, 2] < .152), .021); p = np.vstack([low, m_(a), m_(b)]); top = np.r_[np.zeros(len(low)), np.ones(len(p) - len(low))]; n = len(p); r = rng.random((n, 5)); w = r[:, 0] - .5; sd = np.where(p[:, 1] > px, 1.0, -1.0); fr = sm(.015, .055, p[:, 0]) * top
        def flow(q, k):
            tp = sm(0.1181, 0.1804, q[:, 2]); back = -.55 * sm(.03, .07, q[:, 0]) * (1 - .55 * fr * (style == 'bob')) - .10
            inn = -.30 * sd * sm(.70, 1, k) * (style == 'bob'); return np.stack([back * (.5 + .5 * tp) + .16 * fr * (1 - tp), sd * (1.1 * tp + .03) + w * .10 + inn, -.18 - .95 * (1 - tp)], 1)
        L = np.maximum(.03, (p[:, 2] - end) + top * (.052 if style == 'bob' else .050)) * (1 + .05 * w) * (1 - (.10 if style == 'bob' else .04) * fr); H = base * (.75 + .55 * top) + .0035 * r[:, 2]
        grav = lambda q, k: sm(.070, .030, q[:, 2]) * (.93 if style == 'bob' else 1.0)
        P, U = walk(B, p, flow, L, lambda k: -.004 + (H + .004) * np.minimum(1, (k * 5) ** .6) + (.004 * np.sin(np.pi * min(k * 1.15, 1)) if style == 'bob' else 0), K=18, gravity=grav)
        if style == 'long':  # vågor som ökar nedåt
            kk = np.linspace(0, 1, 18)[None]; S = un(np.cross(np.gradient(P, axis=1), U)); ph = 5.5 * np.arctan2(p[:, 1:2], p[:, :1] + .02) + 1.3 * r[:, :1]; P = P + S * (.0075 * kk * np.sin(kk * 10 + ph))[..., None] + U * (.0045 * sm(.15, .5, kk) * np.sin(kk * 9 + ph + 1.4))[..., None]
        else:  # lugg som sveper över pannan
            g = np.radians(np.linspace(-44, 30, 11)); a = B.out(np.stack([np.cos(g) * .8, np.sin(g) * .8 + .06, np.full(11, .72)], 1)); rr = rng.random((11, 4))
            def fringe(q, k): return np.stack([.75 * (1 - k) + 0 * q[:, 0], -.55 + .25 * (rr[:, 0] - .5) - .3 * k, -.55 - .8 * k + 0 * q[:, 0]], 1)
            P2, U2 = walk(B, a, fringe, .066 + .016 * rr[:, 1] + .012 * np.linspace(1, 0, 11), lambda k: -.003 + (.0125 + .003 * rr[:, 2]) * min(1, (k * 4) ** .6), K=14); out += both(P2, U2, .0095 * (.85 + .3 * rr[:, 3]), .0040 + 0 * g, .12 * (rr[:, 0] - .5) * 2, hc, TIP, rng, per=4)
        tp = ([0, .08, .5, .86, 1], [.55, .95, 1.05, .85, .10]) if style == 'bob' else ([0, .06, .5, .85, 1], [.55, .95, 1, .7, .05])
        return out + both(P, U, (.0130 if style == 'bob' else .0120) * (.8 + .45 * r[:, 2]), .0046 + .0015 * r[:, 3], .11 * (r[:, 4] - .5) * 2, hc, tp, rng, per=4, w=.62, ext=.05)
    if style == 'dreads':  # tjocka dreads bakåt med synliga rader
        p = scatter(B, 1600, seed, lambda p: line(p) > .001, .0150); n = len(p); r = rng.random((n, 5)); w = r[:, 0] - .5; top = sm(0.1389, 0.1845, p[:, 2]); sd = np.sign(p[:, 1])
        def flow(q, k): tp = sm(0.1223, 0.1762, q[:, 2]); return np.stack([-.75 * sm(-.09, .06, q[:, 0]) - .05, sd * (.45 * tp * sm(.010, .035, np.abs(q[:, 1])) + .03) + w * .14, -.15 - 1.0 * (1 - tp)], 1)
        L = (.085 + .105 * top) * (.85 + .3 * r[:, 1]); H = .005 + .009 * r[:, 2] + .004 * top; P, U = walk(B, p, flow, L, lambda k: -.002 + (H + .002) * min(1, (k * 4) ** .7), K=16, gravity=lambda q, k: sm(.075, .030, q[:, 2]))
        P = P + U * (.0009 * np.sin(np.arange(16) * 2.1 + r[:, 4:5] * 6))[..., None]; rad = .0056 * (.85 + .3 * r[:, 3])
        return [shell(B, lambda p, n: .0018 * edge(p), hc * .6, UV), locks(P, U, rad, rad, .2 * (r[:, 4] - .5), hc * 1.25, ([0, .1, .8, 1], [.8, 1, .88, .35]), sides=8, ridge=.05)]
    # ---- nya frisyrer
    def free(p, d0, L, K=9, bend=0):  # fria lockar rakt ut från roten
        k = np.linspace(0, 1, K); d = np.repeat(d0[:, None], K, 1) + np.asarray(bend) * k[None, :, None] ** 1.5; d = un(d); st = np.concatenate([np.zeros((len(p), 1, 3)), np.cumsum(d[:, :-1], 1)], 1) * (L / (K - 1))[:, None, None]; return p[:, None] + st
    short = lambda t: shell(B, lambda p, n: t * edge(p) + .0005 * sdf.value_noise(p, 700, 3) * edge(p), hc * .78, lambda v: np.zeros((len(v), 2)) + .3, True)
    ztop = lambda p: .150 + .012 * sm(.0, -.08, p[:, 0]); CR = np.array([-.045, .006, .19])
    if style == 'spikes':  # taggigt med ljusa toppar
        p = scatter(B, 2600, seed, lambda p: (p[:, 2] > ztop(p)) & (line(p) > -.001), .0098); n = len(p); r = rng.random((n, 5)); _, nn = B.dist(p); fr = sm(-.02, .07, p[:, 0]); d0 = un(nn + np.stack([.25 + .55 * fr, 0 * fr, .35 + 0 * fr], 1) + (r[:, :3] - .5) * .62)
        L = (.030 + .013 * fr + .009 * r[:, 3]) * sm(ztop(p) - .025, ztop(p) + .010, p[:, 2]); P = free(p - nn * .003, d0, L, 8, np.array([.12, 0, .1])); K = P.shape[1]; U = np.repeat(un(np.cross(d0, rng.normal(size=(n, 3))))[:, None], K, 1); N = np.repeat(un(nn + .5 * d0)[:, None], K, 1)
        tp = ([0, .35, .7, 1], [1.0, .85, .5, .03]); frost = np.minimum(hc * 1.2 + np.array([.36, .27, .13]), .85); return [shell(B, lambda p, n: edge(p) * (.0024 + .0062 * sm(-.004, .02, p[:, 2] - ztop(p))), hc * .68, FLAT, True)] + both(P, U, .0060 * (.8 + .4 * r[:, 4]), .0040 + 0 * L, .14 * (r[:, 3] - .5) * 2, hc, tp, rng, per=3, w=.8, ext=.10, N=N, tip=frost, splay=.002)
    if style == 'slick':  # bakåtkammat med rakade sidor
        p = scatter(B, 2200, seed, lambda p: (p[:, 2] > ztop(p) + .002) & (line(p) > -.001), .0115); n = len(p); r = rng.random((n, 5)); w = r[:, 0] - .5; fr = sm(.0, .075, p[:, 0]); sd = np.sign(p[:, 1])
        a = rim(B, 52, 17); p = np.vstack([a, a + [-.004, 0, .003], p]); n = len(p); r = rng.random((n, 5)); w = r[:, 0] - .5; fr = sm(.0, .075, p[:, 0]); sd = np.sign(p[:, 1])
        flow = lambda q, k: np.stack([-1 + 0 * w, w * .22 - q[:, 1] * 3.2 * k, -.20 * sm(-.03, -.09, q[:, 0])], 1)
        L = (.070 + .030 * fr) * (.85 + .3 * r[:, 1]); H = .0085 + .0085 * fr + .003 * r[:, 2]; P, U = walk(B, p, flow, L, lambda k: -.003 + (H + .003) * np.sin(min(1, k * 2.0) * np.pi / 2) * (1 - .45 * sm(.6, 1, k)), K=15)
        return [shell(B, lambda p, n: edge(p) * (.0016 + .0075 * sm(-.002, .016, p[:, 2] - ztop(p))), hc * .60, FLAT, True)] + both(P, U, .0078 * (.8 + .4 * r[:, 2]), .0034 + .001 * r[:, 3], .10 * (r[:, 4] - .5) * 2, hc, TIP, rng, per=3, w=.75)
    if style == 'mohawk':
        t = np.linspace(.86, -2.05, 62); t = t + rng.uniform(-.015, .015, 62); a = np.concatenate([B.out(np.stack([np.sin(t), np.full(62, y / .095), np.cos(t)], 1)) for y in (-.0085, 0, .0085)]); a = a[line(a) > 0]; n = len(a); r = rng.random((n, 5)); _, nn = B.dist(a); u_ = np.arctan2(a[:, 0] + .01, a[:, 2] - .11); L = np.interp(u_, [-2.4, -1.5, 0, .7, 1.0], [.024, .044, .064, .060, .046]) * (.88 + .22 * r[:, 1]); d0 = nn * np.array([1, .12, 1]) + np.stack([-.22 + .30 * (r[:, 2] - .5), .20 * (r[:, 3] - .5) - a[:, 1] * 12, .10 + 0 * L], 1); d0 = un(d0)
        P = free(a - nn * .003, d0, L, 9); K = 9; U = np.repeat(np.tile([[0., 1., 0]], (n, 1))[:, None], K, 1) * np.where(a[:, 1] < 0, -1, 1)[:, None, None]; N = un(U * .8 + np.repeat(nn[:, None], K, 1) * .6)
        return [short(.0014)] + both(P, U, .0072 * (.8 + .4 * r[:, 4]), .0040 + 0 * L, .13 * (r[:, 0] - .5) * 2, hc, ([0, .3, .75, 1], [.9, 1, .75, .04]), rng, per=3, N=N)
    if style in ('shag', 'mullet', 'curls'):
        mu, cu = style == 'mullet', style == 'curls'; gap = .0165 if cu else .0140; keep = lambda p: (line(p) > (.004 if cu else .002)) & ((p[:, 2] > .126) | (p[:, 0] < -.028) if mu else True)
        p = scatter(B, 1500, seed, keep, gap); n = len(p); r = rng.random((n, 5)); w = r[:, 0] - .5; fr = sm(.0, .06, p[:, 0]); bk = sm(-.02, -.055, p[:, 0]) * sm(.176, .150, p[:, 2]); dc = p - CR; dc[:, 2] = 0; dc = un(dc + (r[:, 1:4] - .5) * np.array([.02, .02, 0]))
        def flow(q, k):
            tp = sm(.120, .182, q[:, 2]); sw = fr * (.75 if not cu else .25); o = np.stack([dc[:, 0] * (tp + .12) * (1 - .35 * sw) + (.30 * fr * k if not mu else 0), dc[:, 1] * (tp + .08) + .65 * sw * (1 - .4 * k) + w * .30, -.12 - (1.0 - .35 * fr) * (1 - tp)], 1)
            _, nn = B.dist(q); return o + nn * (.42 * sm(.66, 1, k) if not cu else .10) * np.array([1, 1, .2])
        if mu: L = .050 + .012 * r[:, 1] + bk * np.maximum(0, p[:, 2] + .040 - .05) * 1.0
        elif cu: L = (.062 + .022 * r[:, 1]) * (1 - .15 * fr)
        else: L = (.072 + .020 * r[:, 1]) * (1 - .12 * fr) + .012 * bk
        K = 26 if cu else 16; H = (.0135 if cu else .0100) + .0045 * r[:, 2]; P, U = walk(B, p, flow, L, lambda k: -.004 + (H + .004) * min(1, (k * 3.2) ** .65), K=K, gravity=lambda q, k: sm(.078, .040, q[:, 2]))
        base = [shell(B, lambda p, n: edge(p) * ((.0022 + .0050 * sm(.128, .146, p[:, 2]) + .0040 * sm(-.015, -.040, p[:, 0])) if mu else .0060), hc * .62, UV)]
        if cu:
            k = np.linspace(0, 1, K)[None]; S = un(np.cross(np.gradient(P, axis=1), U)); ph = k * L[:, None] * 340 * (.85 + .3 * r[:, 3:4]) + r[:, 4:5] * 6.28; am = .0064 * sm(0, .30, k); P = P + S * (am * np.cos(ph))[..., None] + U * (am * .85 * (np.sin(ph) + .6))[..., None]
            return base + [locks(P, U, .0036 * (.85 + .4 * r[:, 2]), .0030 + 0 * L, .15 * (r[:, 4] - .5) * 2, hc, ([0, .1, .8, 1], [.8, 1, .8, .15]), sides=6, ridge=.10), wisps(P, U, .0050 + 0 * L, .0030 + 0 * L, .1 * w, hc, ([0, .1, .8, 1], [.8, 1, .8, .3]), rng, 1, w=1.0, strip=(6, 8), ext=.03)]
        return base + both(P, U, .0082 * (.8 + .45 * r[:, 2]), .0034 + .0012 * r[:, 3], .13 * (r[:, 4] - .5) * 2, hc, TIP, rng, per=3)
    if style == 'afro':
        rnd = lambda p: np.sqrt(np.clip(line(p) / .030, 0, 1) * (2 - np.clip(line(p) / .030, 0, 1))); vol = lambda p: (.036 + .010 * sm(.12, .19, p[:, 2])) * rnd(p)
        curl = lambda q: .0034 * (np.abs(sdf.value_noise(q, 135, 4)) + .55 * np.abs(sdf.value_noise(q, 290, 9)))
        b = shell(B, lambda p, n: vol(p) + curl(p + n * vol(p)[:, None]) * 2.0 * rnd(p), hc * .95, lambda v: np.zeros((len(v), 2)) + .3); g = curl(b['v']) / .0034; b['col'] = np.clip(b['col'] * (.55 + .95 * g + .35 * sdf.value_noise(b['v'], 800, 12))[:, None], 0, 1)
        p = scatter(B, 2600, seed, lambda p: line(p) > .006, .0085); n = len(p); r = rng.random((n, 5)); _, nn = B.dist(p); q = p + nn * (vol(p) - .003)[:, None]; d0 = un(nn + rng.normal(size=(n, 3)) * .5); P = free(q, d0, .011 + .008 * r[:, 1], 4); U = np.repeat(un(np.cross(d0, rng.normal(size=(n, 3))))[:, None], 4, 1); N = np.repeat(nn[:, None], 4, 1)
        return [b, wisps(P, U, .0072 + 0 * r[:, 0], .0010 + 0 * r[:, 0], .2 * (r[:, 2] - .5), hc * 1.05, ([0, 1], [1, 1]), rng, 1, w=1.1, strip=(6, 8), N=N)]
    if style in ('bun', 'braids'):
        br = style == 'braids'; T = np.array([-.088, 0, .172]); px = .002
        if br:  # mittbena, två flätor
            t = np.linspace(-1.75, .93, 24); a = np.concatenate([B.out(np.stack([np.sin(t), np.full(24, (px + s_ * .005) / .095), np.cos(t)], 1)) for s_ in (1, -1)]); low = scatter(B, 1200, seed, lambda p: (line(p) > .001) & (line(p) < .05) & (p[:, 2] < .16) & (np.abs(p[:, 1]) > .012), .016); p = np.vstack([a[line(a) > -.003], low]); sd = np.where(p[:, 1] > px, 1., -1.); T = np.stack([np.full(len(p), -.040), sd * .066, np.full(len(p), .046)], 1); rad = .0075
        else: p = scatter(B, 1800, seed, lambda p: (line(p) > -.001) & (np.linalg.norm(p - T, axis=1) > .034), .0135); T = np.tile(T, (len(p), 1)); rad = .012
        n = len(p); r = rng.random((n, 5)); d = np.linalg.norm(T - p, axis=1); L = np.maximum(d * (1.16 + .22 * sm(.08, .17, d)), .012); off = rng.normal(size=(n, 3)) * rad * .5
        if br: a = rim(B, 78, 27); a = a[np.abs(a[:, 1]) > .006]; p = np.vstack([a, p]); n = len(p); r = rng.random((n, 5)); sd = np.where(p[:, 1] > px, 1., -1.); T = np.stack([np.full(n, -.040), sd * .066, np.full(n, .046)], 1); d = np.linalg.norm(T - p, axis=1); L = np.maximum(d * (1.16 + .22 * sm(.08, .17, d)), .012); off = rng.normal(size=(n, 3)) * rad * .5
        P, U = walk(B, p, lambda q, k: un(T + off - q) + np.array([0, 0, -.25 * (1 - k) * br]), L, lambda k, q=None: -.002 + (.0055 + .0030 * r[:, 2] + .002) * min(1, (k * 5) ** .6) + (.006 * sm(.75, 1, k)) + (0 if q is None or not br else .0155 * np.exp(-((q[:, 0] + .018) / .024) ** 2 - ((q[:, 2] - .090) / .026) ** 2)), K=15)
        out = [shell(B, lambda p, n: edge(p) * .0040 * (1 - (.75 * np.exp(-((p[:, 1] - px) / .0026) ** 2) * sm(.13, .15, p[:, 2]) if br else 0)), hc * .66, FLAT, True)] + both(P, U, .0082 * (.8 + .4 * r[:, 2]), .0028 + .001 * r[:, 3], .11 * (r[:, 4] - .5) * 2, hc, ([0, .1, .5, .85, 1], [.5, .95, 1, .7, .35]), rng, per=3, w=.7, ext=0, splay=0)
        if not br:
            c = np.array([-.104, 0, .186]); m = 9; k = np.linspace(0, 1, 26); ax = un(np.array([-.72, 0, .69])); e1 = np.array([0, 1., 0]); e2 = np.cross(ax, e1); r2 = rng.random((m, 3)); Q = []; V_ = []
            for i in range(m):
                ph = i / m * 2 * np.pi + k * (2.6 + 1.2 * r2[i, 0]); la = np.radians(-50 + 122 * k ** .9); rr = .0250 * (1 + .07 * np.sin(5 * k + i)); o = np.cos(la)[:, None] * (np.cos(ph)[:, None] * e1 + np.sin(ph)[:, None] * e2) + np.sin(la)[:, None] * ax * .80; Q.append(c + o * rr[..., None]); V_.append(un(o))
            Q, V_ = np.array(Q), np.array(V_); out += both(Q, V_, .0105 * (.85 + .3 * r2[:, 1]), .0052 + 0 * r2[:, 0], .13 * (r2[:, 2] - .5) * 2, hc, ([0, .1, .8, 1], [.6, 1, .9, .3]), rng, per=3, w=.7, ext=.1, splay=.004)
        else:
            K = 64; k = np.linspace(0, 1, K); cl = np.stack([np.interp(k, [0, .22, .5, 1], [-.040, -.028, .014, .050]), np.interp(k, [0, .22, .5, 1], [.064, .074, .080, .070]), np.interp(k, [0, .22, .5, 1], [.052, .0, -.058, -.180])], 1)
            for _ in range(60): cl[1:-1] = .5 * cl[1:-1] + .25 * (cl[:-2] + cl[2:])
            t = un(np.gradient(cl, axis=0)); up = un(np.cross(np.cross(t, [.8, .6, .1]), t)); si = np.cross(t, up); om = 2 * np.pi * 5.2; sz = np.interp(k, [0, .1, .8, 1], [.9, 1.1, .85, .7]); Q = np.stack([cl + si * (.0088 * np.sin(om * k + i * 2.0944) * sz)[:, None] + up * (.0050 * np.sin(2 * (om * k + i * 2.0944)) * sz)[:, None] for i in range(3)]); V_ = np.repeat(up[None], 3, 0); th = np.array([.0058] * 3); tn = np.array([-.05, .05, 0.]); ti = ([0, .9, 1], [1, .85, .7]); a = both(Q, V_, .0080 + 0 * th, th, tn, hc, ti, rng, sides=10, per=2, w=.7, ext=0, splay=0)
            tuft = np.repeat(cl[-1:][None], 14, 0) + rng.normal(size=(14, 1, 3)) * .0025; td = un(t[-1] + rng.normal(size=(14, 3)) * .16); a += both(free(tuft[:, 0], td, .034 + .01 * rng.random(14), 6), np.repeat(np.repeat(up[-1:][None], 14, 0), 6, 1), .0050 + 0 * td[:, 0], .0034 + 0 * td[:, 0], .1 * td[:, 1], hc, ([0, .2, .6, 1], [.7, 1, .8, .05]), rng, per=2)
            z = np.linspace(-.006, .006, 5)[None, :, None]; a.append({**locks(cl[-1][None, None] + t[-1][None, None] * z, up[-1][None, None] + 0 * z, np.array([.0092]), np.array([.0080]), np.zeros(1), np.array([.03, .03, .035]), ([0, .2, .8, 1], [.8, 1, 1, .8]), sides=12, ridge=0), 'tie': True})
            for h in a:
                m = {k_: (v_.copy() if isinstance(v_, np.ndarray) else v_) for k_, v_ in h.items()}; m['v'][:, 1] *= -1; m['n'][:, 1] *= -1; m['q'] = m['q'][:, ::-1]; out += [h, m]
        return out
    return []


def beard(F, B, kind):
    """Skägg direkt på huden, med fåror nedåt."""
    hc = np.array(F['hair_col']) * 1.05; s = face.smooth
    def thick(p, n):
        z = p[:, 2]; r, mus = face.beard_mask(p, kind); t = (.0022 + .0085 * s(.034, .004, z) * s(.03, .08, p[:, 0])) if kind == 'full' else .0020 + .0052 * s(.026, .002, z)
        g = .5 + .5 * np.sin(np.arctan2(p[:, 1], p[:, 0] - .01) * 80 + 150 * z + 2.2 * sdf.value_noise(p, 95, 4)); return np.where(mus > r * .98, mus * .0034, r * t) * (.55 + .70 * g + .10 * sdf.value_noise(p, 420, 8))
    v, q, n, t = B.layer(thick); g = .5 + .5 * np.sin(np.arctan2(v[:, 1], v[:, 0] - .01) * 80 + 150 * v[:, 2] + 2.2 * sdf.value_noise(v, 95, 4)); c = np.clip(hc * ((.50 + 95 * np.minimum(t, .005)) * (.72 + .4 * g))[:, None], 0, 1)
    return [dict(v=v, q=q, uv=np.stack([np.arctan2(v[:, 1], v[:, 0]) * 1.6, v[:, 2] * 9], 1), col=c, n=n)]


def brows(F, B):
    """Ögonbryn av små strån längs brynbågen."""
    rng = np.random.default_rng(3); n = 64; t = np.sort(rng.random(n)); y = .0112 + .0365 * t; th = np.interp(t, [0, .15, .55, 1], [.0026, .0036, .0030, .0008]) * (.62 if F['fem'] else 1.0); z = (np.interp(y, *face.BROW) if F['fem'] else np.interp(y, np.array([9.5, 16, 24, 33, 41, 49]) * .001, np.array([118.0, 119.6, 121.0, 121.9, 121.0, 118.0]) * .001)) + th * rng.uniform(-1, 1, n) + (.0010 if F['fem'] else 0); out = []
    p = B.cast(y, z)
    def flow(q, k): u = np.interp(np.abs(q[:, 1]), [.010, .022, .035, .050], [1.0, .40, .02, -.55]); return np.stack([0 * u, 1 + 0 * u, u - .5 * k], 1)
    P, U = walk(B, p, flow, np.interp(t, [0, .3, 1], [.0065, .0100, .0080]) * rng.uniform(.8, 1.2, n), lambda k: .0002 + .0011 * np.sin(np.pi * min(1, k * 1.2 + .1)), K=6)
    d = locks(P, U, .00085 + 0 * t, .00055 + 0 * t, .35 * (rng.random(n) - .5), np.array(F['hair_col']) * min(.62, .17 / max(F['hair_col'])) * np.array([1.05, .90, .92]), ([0, .3, .7, 1], [.6, 1, .8, .1]), sides=5, ridge=0)
    m = {k: v.copy() for k, v in d.items()}; m['v'][:, 1] *= -1; m['n'][:, 1] *= -1; m['q'] = m['q'][:, ::-1]; return [d, m]


def lashes(F, B):
    """Mörk franskant längs övre ögonlocket. -> (v, q, färg)."""
    n = 26; y = np.linspace(.0172, .0402, n); i = np.linspace(0, 1, n); z = np.interp(y, *face.UPPER); z = np.convolve(np.pad(z, 2, 'edge'), np.ones(5) / 5, 'valid'); p = B.cast(y, z + .0006); c = np.array([.06725, .02665, .1045]); out = face.un(p - c); L = .75 if F['fem'] else .0
    up = np.interp(i, [0, .3, .85, 1], [.0002, .0009, .0013, .0004]) * (.25 + .85 * L); ln = np.interp(i, [0, .35, .85, 1], [.0002, .0012, .0026, .0014]) * (.4 + L); wing = np.stack([0 * i, 1.6 * i ** 3 * ln, .35 * ln], 1)
    R = [p + out * .0003 + np.array([0, 0, 1]) * up[:, None], p + out * (.0006 + .5 * ln)[:, None] - np.array([0, 0, .0002]), p + out * (.0004 + ln)[:, None] + wing, p - np.array([0, 0, .0014]) - out * .0010]; V = []; Q = []; o = 0
    for sg in (1, -1):
        for a, b in ((0, 1), (1, 2), (1, 3)): V.append(np.concatenate([R[a], R[b]]) * np.array([1, sg, 1])); Q += [[o + j, o + j + 1, o + n + j + 1, o + n + j] for j in range(n - 1)]; o += 2 * n
    v = np.concatenate(V); return v, np.array(Q), np.tile([.012, .009, .008], (len(v), 1))
