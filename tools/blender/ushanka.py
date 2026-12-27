"""Björnfittan: tygkulle, uppvikt pannlucka och öronlappar i tjock päls. Anropas från robe.py.
Pälsen är tofsar: små böjda blad i rader ovanpå en mörk grundform. Färgen ligger per punkt: r = från rot till topp, g = slump per tofs, b = fläckar, a = skugga (shaders/fur.gdshader)."""
import numpy as np
import sdf, gear, tailor
import build_rider as BR
from body import smooth
from gear import HEAD, HA, HC, Kupol, Yta, tilt, untilt, un, tube, grid, even
from garments import normals
from tailor import part

RIM = -.030; ORA = np.radians(97)  # kanten i mössans rum, öronlappens mitt
K = None
TB = None  # rummets tabell: radie [båglängd, vinkel]


def setup():
    """Skallens yta som (vinkel, båglängd från kanten uppåt). Nedanför kanten rakt ned från det som sticker ut mest."""
    global K, TB
    Y = Yta(gear.skalle(), lambda v: tilt(v, HA, HC)); K = Kupol(Y, np.linspace(-.170, .018, 38), np.r_[np.linspace(5, 85, 17), 90], .018, n=96, k=8); R = K.R.copy(); z = K.z[:38]; i0 = np.argmin(np.abs(z - RIM))
    for i in range(i0 - 1, -1, -1): R[i] = np.maximum(R[i], .72 * R[i + 1] + .28 * R[i0] - .0002)  # lapparna hänger rakt ned
    TB = even(R, 3); P = K.O + K.D * TB[..., None]; L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P[:, 24], axis=0), axis=1))]; setup.L = L - L[i0]


def surf(a, l, off):
    """Punkt på hattens yta: a vinkel (0 = fram), l båglängd från kanten, off utåt."""
    a, l, off = np.broadcast_arrays(np.asarray(a, float), l, off); j = (a % (2 * np.pi)) / (2 * np.pi) * K.n; j0 = np.floor(j).astype(int) % K.n; t = j - np.floor(j); i = np.interp(l, setup.L, np.arange(len(setup.L))); i0 = np.minimum(np.floor(i).astype(int), len(setup.L) - 2); s = i - i0
    g = lambda X: (X[i0, j0].T * ((1 - s) * (1 - t)).T + X[i0, j0 + 1].T * ((1 - s) * t).T + X[i0 + 1, j0].T * (s * (1 - t)).T + X[i0 + 1, j0 + 1].T * (s * t).T).T
    D = un(g(K.D)); return g(K.O) + D * (g(TB) + off)[..., None]


def nrm(a, l, off, e=.02):
    da = surf(a + e, l, off) - surf(a - e, l, off); dl = surf(a, l + .003, off) - surf(a, l - .003, off); n = un(np.cross(da, dl)); return n, un(da), un(dl)


LT = lambda: setup.L[-1]
def crown_off(l): return np.interp(l, [-.03, 0, .03, .07, .11, .15, LT()], [.010, .012, .019, .026, .031, .034, .034])


def kulle():
    """Tygkullen: fyra kilar med sydda skarvar, lite platt upptill."""
    l = np.r_[np.linspace(-.002, .10, 13), np.linspace(.112, LT(), 11)]; a = np.arange(97) / 96 * 2 * np.pi; L, A_ = np.meshgrid(l, a, indexing='ij'); s = np.abs(((A_ / (np.pi / 2) + .5) % 1) - .5) * np.pi / 2; P = surf(A_, L, crown_off(L) - .0018 * np.exp(-(s / .030) ** 2) * smooth(.01, .03, L)); P[..., 2] -= .010 * smooth(.10, LT(), L); P[-1] = P[-1].mean(0); v = P.reshape(-1, 3); q = grid(len(l), 96)
    p = part(v, q, 'hatt', uv=np.stack([A_.ravel() * .085, L.ravel()], 1), uv2=np.stack([np.clip((s * np.interp(L, [0, .1, LT()], [.10, .08, .002])).ravel(), 0, .03), L.ravel()], 1)); return tailor.part(p['v'], p['q'], 'hatt', uv=p['uv'], uv2=p['uv2'])


def tofsar(a, l, off, dl, da, L, w, lean=.42, seed=1, curl=.55, sprid=0., tj=1., ut=None):
    """Tofsar från punkter på ytan. dl, da = riktning (uppåt längs ytan, runt huvudet)."""
    R = np.random.default_rng(seed); n = len(a); N, Ta, Tl = nrm(a, l, off); P = surf(a, l, off)
    if ut is not None: N = un(Tl * ut[0][:, None] + Ta * ut[1][:, None]); P = P + N * ut[2][:, None]  # på kanten: ytan vetter utåt från lappen, så att tofsarnas bredsida syns framifrån
    P = P - N * .002; F = un(Tl * dl[:, None] + Ta * da[:, None]); S = un(np.cross(F, N)); L = np.broadcast_to(L, n) * R.uniform(.82, 1.22, n); w = np.broadcast_to(w, n) * R.uniform(.85, 1.2, n); le = np.broadcast_to(lean, n) * R.uniform(.7, 1.35, n) + R.uniform(-1, 1, n) * sprid; sk = R.uniform(-.22, .22, n)
    V, Q, T, NN, U = [], [], [], [], []
    for t, k, h in ((0, .80, .26), (.36, 1.0, .36), (.72, .62, .26)):
        c = P + (F * (t * np.cos(le * .8))[:, None] + S * (sk * t * t)[:, None] + N * (t * np.sin(le) * 1.25 - curl * .5 * t * t * np.sin(le))[:, None]) * L[:, None]
        for x, y in ((-.5, 0), (0, 1), (.5, 0)): V.append(c + S * (x * k * w)[:, None] + N * (y * h * w * tj)[:, None]); T.append(np.full(n, t)); NN.append(un(N + S * x * .75)); U.append(np.full(n, x * k))
    V.append(P + (F * np.cos(le * .8)[:, None] + S * sk[:, None] + N * (np.sin(le) * 1.25 - curl * .5 * np.sin(le))[:, None]) * L[:, None]); T.append(np.ones(n)); NN.append(N); U.append(np.zeros(n)); i = np.arange(n)
    for r in (0, 3):
        for c in (0, 1): Q.append(np.stack([i + (r + c) * n, i + (r + c + 1) * n, i + (r + c + 4) * n, i + (r + c + 3) * n], 1))
    for c in (0, 1): Q.append(np.stack([i + (6 + c) * n, i + (7 + c) * n, i + 9 * n, i + 9 * n], 1))
    v = np.concatenate(V); q = np.concatenate(Q); nn = np.concatenate(NN); f = np.cross(v[q[:, 1]] - v[q[:, 0]], v[q[:, 2]] - v[q[:, 0]])
    if (f * nn[q[:, 0]]).sum() < 0: q = q[:, ::-1]; q = q[:, [1, 2, 3, 0]]
    q = np.where((q[:, :1] == q[:, 1:2]), q[:, [1, 2, 3, 3]], q); g = np.tile(R.uniform(0, 1, n), 10); base = np.tile(P, (10, 1)); return dict(v=v, q=q, n=nn, t=np.concatenate(T), g=g, at=base, u=np.concatenate(U))


def pals(D, flack=30.):
    v = D['v']; sp = sdf.value_noise(D['at'], 62, 5) + .35 * sdf.value_noise(D['at'], 130, 9); p = part(v, D['q'], 'pals', n=D['n'], cover=D['g'], rib=np.full(len(v), 1.), uv=np.stack([D['u'], D['t']], 1)); p['ao'] = .20 + .80 * D['t']; p['wear'] = smooth(.10, .22, sp); return p


def rader(area, dx, dy, amax=np.pi, lmin=-.02, lmax=.2, seed=3):
    """Punkter i förskjutna rader där area(a, l) > 0. -> a, l, kantavstånd."""
    R = np.random.default_rng(seed); A_, L_ = [], []
    for r, l in enumerate(np.arange(lmin, lmax, dy)):
        rad = np.linalg.norm((surf(np.zeros(1), np.full(1, l), .02) - surf(np.full(1, np.pi), np.full(1, l), .02))[0, :2]) / 2; m = max(3, int(2 * amax * rad / dx)); a = (np.arange(m) + .5 * (r % 2)) / m * 2 * amax - amax; A_.append(a + R.uniform(-.25, .25, m) * dx / rad); L_.append(l + R.uniform(-.25, .25, m) * dy)
    a, l = np.concatenate(A_), np.concatenate(L_); e = area(a, l); k = e > 0; return a[k], l[k], e[k]


wrap = lambda a: (a + np.pi) % (2 * np.pi) - np.pi
def rh(l): return np.interp(l, [-.17, 0, .05, .09, .13, .16, LT()], [.088, .096, .092, .078, .052, .028, .001])


def front_e(a, l):
    """Pannluckans kantavstånd i meter: en rundad ruta som smalnar lite nedåt."""
    x = np.abs(wrap(a)) * .100; w = .086 + .10 * np.clip(l, 0, .08); y = l - .0365; r = .026; dx, dy = x - w + r, np.abs(y) - .0445 + r; return -(np.hypot(np.maximum(dx, 0), np.maximum(dy, 0)) + np.minimum(np.maximum(dx, dy), 0) - r)


def up_e(a, l):
    """Uppfällda öronlappar och nackstycke."""
    a = np.abs(wrap(a)); d = (a - ORA) * rh(l); w = np.interp(l, [-.01, .02, .06, .10, .135, .150], [.075, .070, .058, .041, .020, .004]); flap = np.minimum(w - np.abs(d), .150 - l); bak = np.minimum((a - ORA) * .09, .052 - .006 * np.cos(a * 2) - l); return np.minimum(np.maximum(flap, bak), np.minimum(l + .010, (a - .93) * .095))


def vol(e, th, r=.018): return th * np.sqrt(np.clip(1 - (1 - np.clip(e / r, 0, 1)) ** 2, 0, 1))


def grund(e_, th, bas, la, lb, n=192, m=34):
    """Mörk grundform under tofsarna: en kudde där e_ > 0."""
    l = np.linspace(la, lb, m); a = np.arange(n + 1) / n * 2 * np.pi - np.pi; L, A_ = np.meshgrid(l, a, indexing='ij'); e = e_(A_, L); P = surf(A_, L, bas(L) + np.where(e > 0, vol(e, th), -.006)); v = P.reshape(-1, 3); q = grid(m, n); q = q[(e.reshape(-1)[q] > -.001).any(1)]; u = np.unique(q); ix = -np.ones(len(v), int); ix[u] = np.arange(len(u)); v, q = v[u], ix[q]; c = np.array([0, 0, .03])
    N = normals(v, q); q = q[:, ::-1] if (N * (v - c)).sum() < 0 else q; p = part(v, q, 'pals', cover=.5, rib=1.); p['ao'] = np.full(len(v), .42); p['n'] = normals(v, q); p['wear'] = np.zeros(len(v)); return p


def fur_on(e_, th, bas, la, lb, dx=.0104, dy=.0094, seed=3, upp=True, L=.034, w=.0128):
    a, l, e = rader(e_, dx, dy, lmin=la, lmax=lb, seed=seed); top = np.full(len(a), 9.)
    if e_ is front_e:
        c_, _, ta, tl = mitt(.032); d_ = surf(a, l, .032) - c_; x, y = d_ @ ta, d_ @ tl; k = np.hypot(x, y) > MR - .0025; a, l, e, x, y = a[k], l[k], e[k], x[k], y[k]; inn = -np.sqrt(np.maximum(MR ** 2 - x ** 2, 0)); top = np.where((np.abs(x) < MR) & (y < 0), np.maximum(inn - y, 0) + .0085, 9.)
    off = np.maximum(bas(l) + vol(e, th) - .001, crown_off(l) * smooth(.0, .02, l) + .001); R = np.random.default_rng(seed + 7); ed = smooth(.020, .003, e); h = 1e-3; ga = (e_(a + h / .09, l) - e_(a - h / .09, l)) / (2 * h); gl = (e_(a, l + h) - e_(a, l - h)) / (2 * h)  # inåt från kanten
    dl = np.where(upp, 1., -1.) * (1 - .3 * ed) - gl * ed * 1.6 + R.uniform(-.12, .12, len(a)); da = -ga * ed * 1.6 + .38 * np.sin(a * 5 + l * 40) + R.uniform(-.14, .14, len(a)); return tofsar(a, l, off, dl, da, np.minimum(L, top) * (1 - .12 * ed - .34 * ed * smooth(.02, .0, l) * (np.abs(wrap(a)) < .95)), w, lean=.30 + .16 * ed, seed=seed)


MR = .0205; ML = .036  # märkets radie och höjd på luckan


def mitt(off):
    """Märkets mitt och dess riktningar."""
    c = surf(np.zeros(1), np.full(1, ML), off)[0]; N, Ta, _ = (x[0] for x in nrm(np.zeros(1), np.full(1, ML), off)); return c, N, Ta, np.cross(N, Ta)


def lucka(X, Y_, top):
    """Meter från märkets mitt -> plats på luckan. Så blir märket runt trots att ytan buktar."""
    c, N, Ta, Tl = mitt(top); P = c + Ta * X[:, None] + Tl * Y_[:, None]; a, l = X / .12, ML + Y_
    for _ in range(12):
        d = P - surf(a, l, top); da = (surf(a + .01, l, top) - surf(a - .01, l, top)) / .02; dl = (surf(a, l + .002, top) - surf(a, l - .002, top)) / .004; a = a + (d * da).sum(1) / (da * da).sum(1); l = l + (d * dl).sum(1) / (dl * dl).sum(1)
    return a, l


def runt_market(bas, th):
    """Tofsar runt märkets nederkant och sidor vars spetsar går upp över kanten, så att märket sitter nere i pälsen."""
    R = np.random.default_rng(41); f = np.radians([184, 212, 238, 276, 301, 329, 357]) + R.uniform(-.07, .07, 7); d = MR + R.uniform(.0072, .0088, 7); a, l = lucka(np.cos(f) * d, np.sin(f) * d, bas(np.array(ML)) + th); u = np.where(np.sin(f) < -.3, .15, .75)
    return pals(tofsar(a, l, bas(l) + vol(front_e(a, l), th) + .0008, -np.sin(f) + u, -np.cos(f) + R.uniform(-.25, .25, 7), .0135, .0098, lean=np.full(7, .82), seed=42))


def badge(bas, th):
    """Emaljmärke nedtryckt i pannluckan. Varje punkt läggs på luckans egen yta, så att det följer buktningen, och kanten går in under pälsen."""
    n = 36; f = np.arange(n + 1) / n * 2 * np.pi; O = [(0, .0030), (.45, .0029), (.84, .0022), (.88, .0030), (.95, .0030), (1.0, .0016), (1.0, -.0080)]
    X = np.concatenate([np.cos(f) * r * MR for r, h in O]); Y_ = np.concatenate([np.sin(f) * r * MR for r, h in O]); H = np.repeat([h for r, h in O], n + 1); top = bas(np.array(ML)) + th; N = mitt(top)[1]; a, l = lucka(X, Y_, top)
    flat = bas(l) + vol(front_e(a, l), th); V = surf(a, l, .65 * flat + .35 * top + H + .0012); q = grid(len(O), n); uv = np.stack([.5 + .485 * X / MR, .5 + .485 * Y_ / MR], 1)
    if (normals(V, q)[2 * (n + 1)] @ N) < 0: q = q[:, ::-1]
    return part(V, q, 'marke', luv=uv[q]), V[:n + 1].mean(0)


def snoren(upp):
    P = []
    if upp:  # knuten på hjässan
        top = surf(np.array([ORA, -ORA]), np.full(2, .140), crown_off(.140) + .012); mid = surf(np.zeros(1), np.full(1, LT()), .046)[0] + [0, 0, -.008]
        for p, s in zip(top, (1, -1)): t = np.linspace(0, 1, 9)[:, None]; P.append(tube(p * (1 - t) + mid * t + np.array([0, 0, .006]) * np.sin(np.pi * t), .0030, 7, up=(1, 0, 0)))
        for s in (1, -1):
            t = np.linspace(0, 1, 17); w = np.sin(np.pi * t); P.append(tube(mid + np.stack([.020 * np.sin(2 * np.pi * t) * w * .9 + .004 * s, s * .032 * w, .010 * w + .001], 1), .0029, 7, up=(0, 0, 1)))
            t = np.linspace(0, 1, 9); P.append(tube(mid + np.stack([.034 * t + .004 * np.sin(4 * t), s * (.006 + .016 * t), .004 + .006 * np.sin(np.pi * t) - .010 * t * t], 1), .0027, 7, up=(0, 0, 1)))
        v, q = sdf.mesh(lambda p: sdf.ell(p, mid + [0, 0, .003], (.0075, .0070, .0058)), mid - .014, mid + .016, .0024); P.append((v, q))
    else:  # hänger ned från lapparna
        for s in (1, -1):
            p = surf(np.array([s * ORA]), np.full(1, -.128), .016)[0]; t = np.linspace(0, 1, 15); c = p + np.stack([.006 * np.sin(5 * t) + .012 * t, s * (.006 * t + .003 * np.sin(6 * t)), -.080 * t], 1); P.append(tube(c, .0027, 7, up=(1, 0, 0))); v, q = sdf.mesh(lambda x: sdf.ell(x, c[-1], (.0058, .0058, .0075)), c[-1] - .012, c[-1] + .012, .0024); P.append((v, q))
    return [part(v, q, 'hatt', rib=1.) for v, q in P]


def ned():
    """Nedfällda lappar: tyg utåt, päls inåt och runt hela kanten."""
    def e_(a, l):  # kantavstånd, nedåt från kanten
        a = np.abs(wrap(a)); d = (a - ORA) * .094; b = -l; w = np.interp(b, [-.02, .03, .08, .115, .135], [.058, .054, .046, .034, .012]); flap = np.minimum(w - np.abs(d), .136 - b); bak = np.minimum((a - ORA) * .09, .058 + .004 * np.cos(a * 2) - b); k = .012; h = np.maximum(k - np.abs(flap - bak), 0) / k; return np.minimum(np.maximum(flap, bak) + h * h * k / 4, .012 - l)
    P = []; bas = lambda l: .010 + .10 * np.clip(-l, 0, .2) * .10
    for lay in (0, 1):  # utsida i tyg, insida i päls
        l = np.linspace(-.138, .012, 34); a = np.arange(193) / 192 * 2 * np.pi - np.pi; L, A_ = np.meshgrid(l, a, indexing='ij'); e = e_(A_, L); t = np.where(e > 0, vol(e, .0105 if lay == 0 else .006, .012), -.0005); X = surf(A_, L, bas(L) + .010 + t) if lay == 0 else surf(A_, L, bas(L) + .010 - t * 1.0); v = X.reshape(-1, 3); q = grid(34, 192); q = q[(e.reshape(-1)[q] > .001).any(1)]; u = np.unique(q); ix = -np.ones(len(v), int); ix[u] = np.arange(len(u)); v, q = v[u], ix[q]; n = normals(v, q); s = (n * (v - [0, 0, v[:, 2].mean()])).sum() > 0
        if s != (lay == 0): q = q[:, ::-1]
        if lay == 0: P.append(part(v, q, 'hatt', uv=np.stack([A_.reshape(-1)[u] * .09, L.reshape(-1)[u]], 1), uv2=np.stack([np.clip(e.reshape(-1)[u] - .015, -.03, .03), A_.reshape(-1)[u] * .09], 1)))
        else: p = part(v, q, 'pals', cover=.5, rib=1.); p['ao'] = np.full(len(v), .42); p['n'] = normals(v, q); p['wear'] = np.zeros(len(v)); P.append(p)
    # en rulle av päls runt hela kanten, så att lappen är tjock och hel även sedd rakt från kanten
    l = np.linspace(-.150, .004, 50); a = np.arange(289) / 288 * 2 * np.pi - np.pi; L, A_ = np.meshgrid(l, a, indexing='ij'); e = e_(A_, L); RR = .0085; ok = (np.abs(e - .001) < RR) & (.012 - L > e + .004); h_ = np.sqrt(np.clip(RR ** 2 - (e - .001) ** 2, 0, None))
    for sg in (1, -1):
        X = surf(A_, L, bas(L) + .012 + sg * h_).reshape(-1, 3); q = grid(50, 288); q = q[ok.reshape(-1)[q].sum(1) >= 2]; u = np.unique(q); ix = -np.ones(len(X), int); ix[u] = np.arange(len(u)); v, q = X[u], ix[q]; n = normals(v, q)
        if ((n * (v - [0, 0, 0] * v - np.c_[0 * v[:, :2], v[:, 2]])).sum() > 0) != (sg > 0): q = q[:, ::-1]
        p = part(v, q, 'pals', cover=.5, rib=1.); p['ao'] = np.full(len(v), .42); p['n'] = normals(v, q); p['wear'] = np.zeros(len(v)); P.append(p)
    # kanten: två varv tofsar som pekar utåt från lappen
    R = np.random.default_rng(12); a, l = np.meshgrid(np.linspace(-np.pi, np.pi, 1500), np.linspace(-.14, .0, 260)); a, l = a.ravel(), l.ravel(); e = e_(a, l); h = 1e-3
    for djup, off, L_, lean, dx, seed in ((.0045, .020, .029, .10, .0068, 21), (.0050, .010, .031, -.20, .0076, 22), (.0105, .018, .024, .50, .0088, 23), (.0140, .003, .028, -.45, .0092, 24), (.0260, .003, .028, -.40, .0105, 25)):
        k = np.nonzero((np.abs(e - djup) < .0012) & (.012 - l > e + .006))[0]; k = R.permutation(k); X = surf(a[k], l[k], 0.); T = []
        for i in range(len(k)):
            if all(((X[i] - X[j]) ** 2).sum() > dx * dx for j in T): T.append(i)
        k = k[T]; A_, L__ = a[k], l[k]; ga = (e_(A_ + h / .09, L__) - e_(A_ - h / .09, L__)) / (2 * h); gl = (e_(A_, L__ + h) - e_(A_, L__ - h)) / (2 * h); P.append(pals(tofsar(A_, L__, bas(L__) + off + R.uniform(-.0035, .0035, len(k)), -gl + R.uniform(-.2, .2, len(k)), -ga + R.uniform(-.2, .2, len(k)), L_, .0128, lean=lean, seed=seed, sprid=.42, tj=2.0)))
    # päls som ligger omlott nedåt över själva kanten
    for off, dx, seed in ((.0045, .0098, 31), (.0120, .0090, 32), (.0195, .0098, 33)):
        k = np.nonzero((np.abs(e - .0015) < .0010) & (.012 - l > e + .004))[0]; ga = (e_(a[k] + h / .09, l[k]) - e_(a[k] - h / .09, l[k])) / (2 * h); gl = (e_(a[k], l[k] + h) - e_(a[k], l[k] - h)) / (2 * h); m = np.abs(ga) > .55 * np.hypot(ga, gl); k = k[m]; o = R.permutation(len(k)); k = k[o]; ga = ga[m][o]; gl = gl[m][o]; X = surf(a[k], l[k], 0.); T = []
        for i in range(len(k)):
            if all(((X[i] - X[j]) ** 2).sum() > dx * dx for j in T): T.append(i)
        k = k[T]; ga = ga[T]; gl = gl[T]; o = R.uniform(-.0015, .0015, len(k)); P.append(pals(tofsar(a[k], l[k], bas(l[k]) + off + o, np.full(len(k), -1.), -.35 * ga + R.uniform(-.1, .1, len(k)), .027, .0150, lean=.38, seed=seed, sprid=.15, ut=(-gl, -ga, np.sqrt(np.clip(RR ** 2 - (off + o - .012) ** 2, 0, None))))))
    return P, e_


def make(rig, bodyp):
    setup(); band = lambda l: crown_off(l) * .55 + .004; res = {}
    front = lambda: [grund(front_e, .017, band, -.012, .090), pals(fur_on(front_e, .017, band, -.012, .090, seed=3)), badge(band, .017)[0], runt_market(band, .017)]
    kant = lambda: pals(tofsar(*(lambda n: (np.arange(n) / n * 2 * np.pi, np.full(n, -.004) + .004 * (np.arange(n) % 2), np.full(n, .012), np.full(n, -1.), np.random.default_rng(5).uniform(-.3, .3, n)))(84), .022, .0125, lean=.5, seed=31))  # nederkanten hela varvet
    d, _ = ned(); res['ushanka'] = [kulle()] + front() + [grund(up_e, .015, band, -.014, .155), pals(fur_on(up_e, .015, band, -.012, .152, seed=5)), kant()] + snoren(True); res['ushanka_down'] = [kulle()] + front() + d + snoren(False)
    for nm, L in res.items():
        cl = [p for p in L if p['mat'] != 'pals']; x = [dict(v=p['v'], q=p['q']) for p in L if p['mat'] == 'pals']; hp = [dict(v=untilt(p['v'], HA, HC) + HEAD, q=p['q']) for p in x]
        for p in L:
            p['v'] = untilt(p['v'], HA, HC) + HEAD
            if p['n'] is not None: p['n'] = untilt(p['n'], HA, (0, 0, 0))
        tailor.ao(cl, hp, n=12, dist=.05)
        fr = [p for p in L if p['mat'] == 'pals']; sh = [dict(v=p['v'], q=p['q'], n=p['n']) for p in fr]; tailor.ao(sh, [], n=8, dist=.03)
        mc = untilt(badge(band, .017)[1][None], HA, HC)[0] + HEAD
        for p, s in zip(fr, sh): p['rib'] = (.35 + .65 * s['ao']) * (1 - .55 * smooth(MR + .011, MR - .001, np.linalg.norm(p['v'] - mc, axis=1)))  # skugga runt märket
        BR.emit(rig, nm, L, BR.ONE('head'))
    # glasögonen uppskjutna utanpå pälsen
    H = [(p['v'] - HEAD, p['q']) for p in res['ushanka'] if p['mat'] in ('hatt',) or p['cover'].min() == .5 and p['cover'].max() == .5]; H2 = [(p['v'] - HEAD, p['q']) for p in res['ushanka_down'] if p['mat'] == 'hatt' or p['cover'].min() == .5 and p['cover'].max() == .5][:3]
    for nm, x in (('gog_up_b', H), ('gog_up_n', H2)):
        r = gear.Rem(x, True, gap=.004, dx=.0, back=.016, ang=22., lift=.030); L = gear.goggles(r)
        for p in L: p['v'] = np.asarray(p['v']) + HEAD
        tailor.ao(L, [bodyp], n=10, dist=.05); BR.emit(rig, nm, L, BR.ONE('head'))
