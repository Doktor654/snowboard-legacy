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
        q = q + n * ((height(k) - d) * (1 - free) + np.maximum(.004 - d, 0) * free)[:, None]; pts.append(q.copy()); ups.append(n)
        v = flow(q, k); v = v - n * ((v * n).sum(1) * (1 - free))[:, None]; q = q + un(v) * st
    P = np.stack(pts, 1); U = np.stack(ups, 1)
    for _ in range(3): P[:, 1:-1] = .5 * P[:, 1:-1] + .25 * (P[:, :-2] + P[:, 2:]); U[:, 1:-1] = .5 * U[:, 1:-1] + .25 * (U[:, :-2] + U[:, 2:])
    return P, un(U)


def locks(P, U, wid, thick, tone, col, taper, sides=10, ridge=.16):
    """Lockar med linsformat tvärsnitt och fåror. Färgen mörknar vid rot och undersida."""
    N, K = P.shape[:2]; M = sides + 1; t = un(np.gradient(P, axis=1)); s = un(np.cross(t, U)); u = un(np.cross(s, t)); a = np.arange(M) / sides * 2 * np.pi; k = np.linspace(0, 1, K); pr = np.interp(k, *taper)[None, :, None, None]
    ca = np.cos(a); sa = np.sin(a); rg = 1 + ridge * np.cos(3 * a + .6) * (sa > -.2)
    v = P[:, :, None] + s[:, :, None] * (ca * rg)[None, None, :, None] * wid[:, None, None, None] * pr + u[:, :, None] * (np.sign(sa) * np.abs(sa) ** .85 * rg)[None, None, :, None] * thick[:, None, None, None] * pr ** .6
    i, j = np.meshgrid(np.arange(K - 1), np.arange(sides), indexing='ij'); q = np.stack([i * M + j, (i + 1) * M + j, (i + 1) * M + j + 1, i * M + j + 1], -1).reshape(-1, 4)
    n = un(s[:, :, None] * (ca / wid[:, None, None] * thick[:, None, None])[..., None] * 1.5 + u[:, :, None] * sa[None, None, :, None] + .35 * U[:, :, None])
    uv = np.stack([np.broadcast_to((np.arange(N) * .37 % 1)[:, None, None] + a[None, None] / (2 * np.pi) * .5, (N, K, M)), np.broadcast_to(1 - k[None, :, None], (N, K, M))], -1)
    sh = (.58 + .52 * face.smooth(0, .75, k))[None, :, None] * (.60 + .40 * face.smooth(-.6, .7, sa))[None, None] * (1 + tone)[:, None, None]
    return dict(v=v.reshape(-1, 3), q=(q[None] + (np.arange(N) * K * M)[:, None, None]).reshape(-1, 4), uv=uv.reshape(-1, 2), col=np.clip(col * np.broadcast_to(sh, (N, K, M))[..., None], 0, 1).reshape(-1, 3), n=n.reshape(-1, 3))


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


def scatter(B, n, seed, test, gap):
    """Jämnt spridda rötter på skallen där test(p) gäller."""
    i = np.arange(n) + .5; ph = np.arccos(1 - 1.5 * i / n); th = np.pi * (1 + 5 ** .5) * i + seed; p = B.out(np.stack([np.cos(th) * np.sin(ph), np.sin(th) * np.sin(ph), np.cos(ph)], 1)); p = p[test(p)]; s = np.zeros((0, 3))
    for a in p[np.random.default_rng(seed).permutation(len(p))]:
        if not len(s) or ((s - a) ** 2).sum(1).min() > gap ** 2: s = np.vstack([s, a])
    return s[np.argsort(s[:, 2])]


UV = lambda v: np.stack([np.arctan2(v[:, 1], v[:, 0] - -.012) / (2 * np.pi) * 4, v[:, 2] * 6], 1)
TIP = ([0, .2, .45, .75, 1], [.35, .9, 1, .62, .03])


def build(F, B, style, seed=5):
    """-> lista med hårdelar."""
    rng = np.random.default_rng(seed); hc = np.array(F['hair_col']) * 1.30; sm = face.smooth; edge = lambda p: sm(-.001, .007, line(p) + .0016 * sdf.value_noise(p, 300, 5))
    if style == 'buzz': return [shell(B, lambda p, n: .0020 * edge(p) + .0006 * sdf.value_noise(p, 700, 3) * edge(p), hc * .85, lambda v: np.zeros((len(v), 2)) + .3, True)]
    if style == 'crop':  # korta sidor, kraftig lugg som sveper framåt och åt sidan
        z0 = lambda p: .152 + .010 * sm(.0, -.08, p[:, 0]) + .010 * sm(-.02, -.05, p[:, 1]); out = [shell(B, lambda p, n: edge(p) * (.0026 + .0085 * sm(-.004, .022, p[:, 2] - z0(p))), hc * .8, UV)]
        p = scatter(B, 1500, seed, lambda p: (p[:, 2] > z0(p) - .001) & (line(p) > -.001), .0128); n = len(p); r = rng.random((n, 5)); w = r[:, 0] - .5; fr = sm(-.03, .06, p[:, 0]); sd = sm(-.045, .02, p[:, 1])
        def flow(q, k):  # bena på höger sida, sveper över hjässan, fram och åt vänster
            bk = sm(-.035, -.085, q[:, 0]); return np.stack([.30 + .75 * fr - 1.3 * bk, (.95 - .55 * bk) * sm(-.075, -.045, q[:, 1]) + w * .40 + .35 * fr * k, -.75 * sm(.035, .062, np.abs(q[:, 1])) - .5 * bk], 1)
        L = (.074 + .012 * fr) * (.85 + .35 * r[:, 1]); H = .010 + .007 * r[:, 2] + .006 * fr
        P, U = walk(B, p, flow, L, lambda k: -.006 + (H + .006) * np.sin(np.minimum(k * 1.7, 1) * np.pi / 2) + (.014 * fr + .003) * r[:, 3] * k ** 2 - .004 * sm(.040, .060, np.abs(p[:, 1])), K=14)
        return out + [locks(P, U, .0080 * (.75 + .5 * r[:, 2]), .0042 + .0014 * r[:, 3], .16 * (r[:, 4] - .5) * 2, hc, TIP)]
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
            P2, U2 = walk(B, a, fringe, .066 + .016 * rr[:, 1] + .012 * np.linspace(1, 0, 11), lambda k: -.003 + (.0125 + .003 * rr[:, 2]) * min(1, (k * 4) ** .6), K=14); out.append(locks(P2, U2, .0105 * (.85 + .3 * rr[:, 3]), .0048 + 0 * g, .12 * (rr[:, 0] - .5) * 2, hc, TIP, sides=12))
        tp = ([0, .08, .5, .86, 1], [.55, .95, 1.05, .85, .10]) if style == 'bob' else ([0, .06, .5, .85, 1], [.55, .95, 1, .7, .05])
        return out + [locks(P, U, (.0135 if style == 'bob' else .0125) * (.8 + .45 * r[:, 2]), .0052 + .0015 * r[:, 3], .13 * (r[:, 4] - .5) * 2, hc, tp, sides=12)]
    if style == 'dreads':  # tjocka dreads bakåt med synliga rader
        p = scatter(B, 1600, seed, lambda p: line(p) > .001, .0150); n = len(p); r = rng.random((n, 5)); w = r[:, 0] - .5; top = sm(0.1389, 0.1845, p[:, 2]); sd = np.sign(p[:, 1])
        def flow(q, k): tp = sm(0.1223, 0.1762, q[:, 2]); return np.stack([-.75 * sm(-.09, .06, q[:, 0]) - .05, sd * (.45 * tp * sm(.010, .035, np.abs(q[:, 1])) + .03) + w * .14, -.15 - 1.0 * (1 - tp)], 1)
        L = (.085 + .105 * top) * (.85 + .3 * r[:, 1]); H = .005 + .009 * r[:, 2] + .004 * top; P, U = walk(B, p, flow, L, lambda k: -.002 + (H + .002) * min(1, (k * 4) ** .7), K=16, gravity=lambda q, k: sm(.075, .030, q[:, 2]))
        P = P + U * (.0009 * np.sin(np.arange(16) * 2.1 + r[:, 4:5] * 6))[..., None]; rad = .0056 * (.85 + .3 * r[:, 3])
        return [shell(B, lambda p, n: .0018 * edge(p), hc * .6, UV), locks(P, U, rad, rad, .2 * (r[:, 4] - .5), hc * 1.25, ([0, .1, .8, 1], [.8, 1, .88, .35]), sides=8, ridge=.05)]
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
