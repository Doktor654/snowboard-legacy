"""Skor att välja på: två snowboardkängor och badtofflor. Kör: blender -b -P tools/blender/shoes.py -> assets/models/shoes.glb
Allt i fotens rum: x = inåt på vänster fot, y = framåt, h = höjd över bindningens platta. En yta per sko: färgerna väljs av shoe.gdshader.
COLOR: r = skuggning, g = göms i byxbenet (på plös och sula .4 = dras fram, se shoe.gdshader), b = avstånd till panelkant (.5 = kanten, 60 mm över hela skalan), a = zon/16. UV2 = märkets ruta (0-1) eller 2 + avstånd till andra panelkanten.
Måtten kommer från bindningarna (board.py): skenorna är 122 mm isär fram till y = .125, vristremmen ligger på h = .108 vid y .063-.097, tåremmen på h = .065 vid y .152-.178."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, numpy as np
import sdf, build_rider as br
from mathutils import Vector
from lib import reset
from skel import NP, TOP, local, world
from body import smooth
from gear import tube, fixq, un, surf_tree
from garments import normals
from head import spline
G0 = TOP - .145
OVER, OVER2, OVER3, SULA, SULA2, SNORE, PLOS, PLOS2, PLAST, TOM, STRUMPA, STRUMPA2, HUD, NAGEL = range(14)
P3 = lambda x, y, h: np.stack(np.broadcast_arrays(np.asarray(x, float), np.asarray(y, float), np.asarray(h, float) + G0), -1)
kurva = lambda t, k: spline(np.array([a for a, _ in k], float), np.array([[b] for _, b in k], float), np.clip(t, k[0][0], k[-1][0]), clamp=False)[..., 0]


def utat(v, q):
    """Vänder ytorna utåt i en sluten form."""
    q = np.asarray(q); c = v - v.mean(0); return q[:, ::-1] if sum((c[q[:, 0]] * np.cross(c[q[:, i]], c[q[:, i + 1]])).sum() for i in (1, 2)) < 0 else q


def del_(v, q, zon, sd=None, sd2=None, uv=None, uv2=None, n=None):
    v = np.asarray(v, float); m = len(v); q = utat(v, q) if zon != NAGEL and n is None else q; d = dict(v=v, q=np.asarray(q), mat='shoe', n=n, uv=np.stack([v[:, 1] + v[:, 0] * .5, v[:, 2] + v[:, 0] * .5], 1) if uv is None else uv, rib=np.full(m, zon / 16.), wear=np.full(m, .0) if sd is None else np.clip(.5 + np.asarray(sd) / .06, 0, 1), ruta=uv2 is not None)
    d['uv2'] = np.tile([-1., -1.], (m, 1)) if uv2 is None else uv2
    if sd2 is not None: d['uv2'] = np.stack([2 + np.clip(np.asarray(sd2), -.03, .03) / .06, np.full(m, -1.)], 1)
    return d


def glesa(v, q, f, tris):
    """Glesar ut nätet och lägger tillbaka punkterna på formen. Normalerna tas ur formen."""
    m = bpy.data.meshes.new('g'); m.from_pydata(v.tolist(), [], q.tolist()); o = bpy.data.objects.new('g', m); bpy.context.scene.collection.objects.link(o); d = o.modifiers.new('d', 'DECIMATE'); d.ratio = min(1., tris / (2 * len(q))); e = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); e.calc_loop_triangles(); v = np.array([x.co[:] for x in e.vertices]); q = np.array([[*t.vertices, t.vertices[2]] for t in e.loop_triangles]); bpy.data.objects.remove(o)
    g = sdf.grad(f, v, .0012); return v - g * np.clip(f(np.asarray(v, np.float32)), -.002, .002)[:, None], q, un(sdf.grad(f, v, .0022))


def form(W, T, yc, L, yh, Lh, n=2.7, b=.012, cx=()):
    """Skons kropp: bredd W(y), höjd T(y), rundad tå från yc och L framåt, rundad häl från yh och Lh bakåt. cx = mittlinjen."""
    def f(p):
        y, h = p[:, 1], p[:, 2] - G0; w = kurva(y, W); t = kurva(y, T) - b; x = p[:, 0] - (kurva(y, cx) if cx else 0); k = (np.abs(x) / w) ** n + (np.maximum(h - b, 0) / t) ** n + (np.maximum(y - yc, 0) / L) ** 2.4 + (np.maximum(yh - y, 0) / Lh) ** 2.4; return (np.maximum(k, 1e-9) ** (1 / n) - 1) * np.minimum(w, t) * .8
    return f


def kontur(W, y0, y1, n=88, cx=(), p=2.5):
    """Sulans kant sedd uppifrån, ordnad runt om. -> (n, 2) och normal utåt."""
    yf, yb = W[-1][0], W[0][0]; s = np.linspace(0, 1, 260); s = .5 - .5 * np.cos(np.pi * s); y = y0 + (y1 - y0) * s; w = kurva(y, W); R = .058; w = w * np.maximum(1 - np.maximum((y - (y1 - R)) / R, 0) ** p, 0) ** (1 / p) * np.maximum(1 - np.maximum((y0 + .045 - y) / .045, 0) ** p, 0) ** (1 / p); c = kurva(y, cx) if cx else 0 * y
    P = np.concatenate([np.stack([c + w, y], 1), np.stack([c - w, y], 1)[::-1][1:-1]]); d = np.r_[0, np.cumsum(np.linalg.norm(np.diff(np.vstack([P, P[:1]]), axis=0), axis=1))]; u = np.linspace(0, d[-1], n, endpoint=False); P = np.stack([np.interp(u, d, np.r_[P[:, i], P[0, i]]) for i in (0, 1)], 1)
    for _ in range(2): P = .5 * P + .25 * (np.roll(P, 1, 0) + np.roll(P, -1, 0))
    t = un(np.roll(P, -1, 0) - np.roll(P, 1, 0)); N = np.stack([t[:, 1], -t[:, 0]], 1); return P, N, u


def sula(C, prof, lyft=lambda y: 0 * y, zon=SULA, kant=None, lock=True):
    """Sula: konturen C genom en profil av (inåt, höjd). lyft = tåns uppåtböj. kant = (lägre, övre) höjd för randen."""
    P, N, u = C; n = len(P); V = []; H = []
    for i, (o, h) in enumerate(prof): r = P + N * o; V.append(P3(r[:, 0], r[:, 1], h + lyft(r[:, 1]))); H.append(np.full(n, h))
    V = np.concatenate(V); H = np.concatenate(H); m = len(prof); I = np.arange(m * n).reshape(m, n); J = np.roll(I, -1, 1); q = np.stack([I[:-1], J[:-1], J[1:], I[1:]], -1).reshape(-1, 4); sd = np.full(len(V), -.03) if kant is None else np.minimum(H - kant[0], kant[1] - H); uv = np.stack([np.tile(u, m), H], 1)
    if lock:  # locken: remsor tvärs över
        for row, fl in ((0, True), (m - 1, False)):
            r = I[row]; f = np.array([[r[i], r[(i + 1) % n], r[(n - 2 - i) % n], r[(n - 1 - i) % n]] for i in range(n // 2 - 1)]); q = np.concatenate([q, f[:, ::-1] if fl else f])
    a, b, c = V[q[n // 3 + n]][:3]
    if np.dot(np.cross(b - a, c - a), np.r_[N[n // 3], 0]) < 0: q = q[:, ::-1]
    return del_(V, q, zon, sd=sd, uv=uv)


def korv(pts, w, t, side=(1, 0, 0), n=20, p=2.5, slut=(.35, .8), zon=PLOS, tryck=None):
    """Kudde längs en bana: halv bredd w och halv tjocklek t per punkt, rundad i ändarna. tryck = (från, till, halv bredd) längs banan för märket på ovansidan."""
    k = np.linspace(0, len(pts) - 1, (len(pts) - 1) * 4 + 1); A = np.column_stack([np.asarray(pts, float), w, t]); A = spline(np.arange(len(pts)), A, k, clamp=False); C = A[:, :3]; d = un(np.gradient(C, axis=0)); s = np.broadcast_to(np.asarray(side, float), C.shape); up = un(np.cross(s, d)); L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1))]
    e = np.minimum(L / .010, 1), np.minimum((L[-1] - L) / .014, 1); r = np.sqrt(np.clip(1 - (1 - e[0]) ** 2, .02, 1)) * np.sqrt(np.clip(1 - (1 - e[1]) ** 2, .02, 1)); a = np.arange(n) / n * 2 * np.pi; ca, sa = np.cos(a), np.sin(a); X = np.sign(ca) * np.abs(ca) ** (2 / p); Y = np.sign(sa) * np.abs(sa) ** (2 / p); W, T = A[:, 3] * (.45 + .55 * r), A[:, 4] * r
    V = C[:, None] + s[:, None] * (X * W[:, None])[..., None] + up[:, None] * (Y * T[:, None])[..., None]; m = len(C); I = np.arange(m * n).reshape(m, n); J = np.roll(I, -1, 1); q = np.stack([I[:-1], J[:-1], J[1:], I[1:]], -1).reshape(-1, 4); q = np.concatenate([q] + [np.array([[R[i], R[i + 1], R[n - 2 - i], R[n - 1 - i]] for i in range(n // 2 - 1)])[:, ::o] for R, o in ((I[0], -1), (I[-1], 1))]); V = V.reshape(-1, 3)
    a_, b_, c_ = V[q[n * 3 + n // 4]][:3]
    if np.dot(np.cross(b_ - a_, c_ - a_), up[3]) < 0: q = q[:, ::-1]
    x = (X * W[:, None]).reshape(-1); l = np.repeat(L, n); uv2 = None
    if tryck: lo, hi, hw = tryck; uv2 = np.stack([.5 - x / (2 * hw), (l - lo) / (hi - lo)], 1)
    return dict(d=del_(V, q, zon, sd=None, uv=np.stack([x, l], 1), uv2=uv2), l=l, L=L[-1])


class Yta:
    def __init__(self, v, q): self.t = surf_tree(v, q)
    def __call__(self, x, y, h, d=(0, -.707, -.707)):
        """Punkten på skon under (x, y, h), sedd längs d, och normalen."""
        d = np.asarray(un(np.asarray(d, float))); p = P3(x, y, h); r = self.t.ray_cast(Vector(p - d * .10), Vector(d), .3); return (np.array(r[0]), np.array(r[1]) * (1 if np.dot(r[1], d) < 0 else -1)) if r[0] is not None else (p, -d)


def snore(Y, pts, r, lyft, flat=1., sidor=6, zon=SNORE):
    """Snöre som ligger an mot ytan längs punkter (x, y, h)."""
    k = np.linspace(0, len(pts) - 1, (len(pts) - 1) * 4 + 1); S = spline(np.arange(len(pts)), np.asarray(pts, float), k, clamp=False); H = [Y(*s) for s in S]; N = un(np.mean([h[1] for h in H], 0)); P = np.array([h[0] + h[1] * lyft for h in H]); v, q = tube(P, r, sidor, up=N, flat=flat); return del_(v, q, zon)


def skiva(c, n, r, h, zon, kuggar=0, inre=.62, upp=(0, 1, .6), marke=False):
    """Rund knapp eller ratt på ytan. c = mitten, n = utåt."""
    n = un(np.asarray(n, float)); u = un(np.cross(upp, n)); w = np.cross(n, u); m = max(28, kuggar * 4); a = np.arange(m) / m * 2 * np.pi; g = 1 + (.045 * np.cos(a * kuggar) if kuggar else 0); V = []; prof = [(1.02, -.003), (1.0, h * .55), (.96, h * .85), (.86, h), (inre, h), (inre - .04, h * .80), (0., h * .80)]
    for i, (o, z) in enumerate(prof): k = o * r * (g if i < 4 else 1); V.append(np.asarray(c) + n * z + np.stack([np.cos(a) * k, np.sin(a) * k], 1) @ np.stack([u, w]))
    V = np.concatenate(V); I = np.arange(len(prof) * m).reshape(len(prof), m); J = np.roll(I, -1, 1); q = np.stack([I[:-1], J[:-1], J[1:], I[1:]], -1).reshape(-1, 4); rr = np.repeat([o for o, _ in prof], m) * r; aa = np.tile(a, len(prof)); uv2 = np.stack([.5 + rr * np.cos(aa) / (2 * r * inre * .92), .5 + rr * np.sin(aa) / (2 * r * inre * .92)], 1) if marke else None; return del_(V, q, zon, uv2=uv2)


skaft = lambda p, r0=.050, r1=.054: sdf.cap(p * np.array([1, .96, 1], np.float32), (0, -.016, G0 + .07), (0, -.028, G0 + .27), r0, r1)


# ---------------------------------------------------------------- Hagel: modern känga med ratt
def ratt():
    CX = [(-.08, 0), (.05, 0), (.13, .003), (.21, .006)]; W = [(-.085, .046), (-.04, .049), (.02, .050), (.07, .053), (.11, .056), (.145, .058), (.21, .056)]
    T = [(-.09, .10), (.0, .108), (.045, .108), (.066, .102), (.085, .094), (.11, .080), (.14, .069), (.17, .063), (.21, .058)]
    B = form(W, T, .150, .052, -.030, .050, cx=CX); f = lambda p: np.maximum(sdf.smin(B(p), skaft(p), .030), G0 + .016 - p[:, 2]); v, q = sdf.mesh(f, (-.085, -.10, G0), (.085, .22, G0 + .27), .0034); v, q, n = glesa(v, q, f, 5200); y, h = v[:, 1], v[:, 2] - G0
    # tåhätta och en svepande sidopanel
    ta = y - (.150 + .22 * (h - .03) - 3. * np.abs(v[:, 0]) ** 2); sida = np.minimum(.074 - .22 * (y - .02) - h + .9 * np.maximum(y - .10, 0), .128 - y + .25 * (h - .02)); P = [del_(v, q, OVER, sd=sida, sd2=ta, n=n)]; Y = Yta(v, q); lyft = lambda y: .010 * smooth(.13, .215, y) ** 1.5
    C = kontur([(-.10, .050), (-.04, .053), (.03, .0550), (.10, .0555), (.12, .0563), (.145, .0610), (.17, .0615), (.23, .058)], -.083, .2065, cx=CX); P.append(sula(C, [(-.006, .0), (-.0015, .0008), (0, .0035), (.0, .0085), (-.0010, .0092), (-.0010, .0104), (.0008, .0112), (.0014, .020), (.0006, .0275), (-.0020, .0300), (-.0075, .0305)], lyft, kant=(-.01, .0100)))
    # plösen med foder
    t = korv(P3([0, .001, .002, .003, .003, .003, .003], [.150, .128, .108, .090, .079, .074, .073], [.0665, .0765, .0880, .0985, .1090, .1220, .1370]), [.026, .029, .031, .032, .033, .034, .034], [.004, .006, .007, .008, .010, .011, .011], n=18); t['d']['wear'] = np.clip(.5 + np.minimum(t['l'] - (t['L'] - .020), .02) / .06, 0, 1); P.append(t['d']); T_ = Yta(np.concatenate([v, t['d']['v']]), np.concatenate([q, t['d']['q'] + len(v)]))
    for sg in (1, -1):  # styva öglor längs plösen
        for y_, h_ in ((.140, .072), (.112, .085), (.086, .099)): p, n_ = Y(sg * .037, y_, h_, (-sg * .45, -.55, -.7)); P.append(skiva(p, n_, .0052, .0040, PLAST))
    vajer = [(.037, .140, .072), (0, .134, .080), (-.037, .112, .085), (0, .100, .098), (.037, .086, .099)]
    for sg in (1, -1): P.append(snore(T_, [(sg * x, a, b) for x, a, b in vajer], .0013, .0012, sidor=5))
    p, n_ = T_(.001, .1175, .090); P.append(skiva(p, n_, .0148, .0100, PLAST, kuggar=14, marke=True))
    return P


# ---------------------------------------------------------------- Slask: tjock skatesko med jätteplös
def tjock():
    CX = [(-.08, 0), (.05, 0), (.13, .002), (.21, .004)]; W = [(-.085, .048), (-.04, .051), (.02, .053), (.07, .0555), (.115, .0575), (.145, .062), (.21, .062)]
    T = [(-.09, .094), (.0, .100), (.04, .101), (.066, .097), (.085, .090), (.11, .080), (.135, .074), (.165, .068), (.21, .064)]
    B = form(W, T, .158, .052, -.030, .052, n=3.0, cx=CX); f0 = lambda p: np.maximum(sdf.smin(B(p), skaft(p, .052, .055), .034), G0 + .018 - p[:, 2])
    tasom = lambda p: p[:, 1] - (.146 + .10 * (p[:, 2] - G0 - .03) - 5. * np.abs(p[:, 0]) ** 2)  # tåkapp: kudde med en fåra bakom
    f = lambda p: f0(p) + .0028 * np.exp(-(tasom(p) / .0040) ** 2) * smooth(.020, .035, p[:, 2] - G0)
    v, q = sdf.mesh(f, (-.09, -.10, G0), (.09, .23, G0 + .27), .0034); v, q, n = glesa(v, q, f, 6200); y, h = v[:, 1], v[:, 2] - G0; ta = tasom(v)
    vag = np.minimum(.062 + .010 * np.sin((y - .02) * 34) - h, .128 - y); P = [del_(v, q, OVER, sd=vag, sd2=ta, n=n)]; Y = Yta(v, q); lyft = lambda y: .008 * smooth(.14, .22, y) ** 1.5
    C = kontur([(-.10, .052), (-.04, .055), (.03, .0544), (.10, .0544), (.12, .0548), (.145, .0635), (.17, .0655), (.23, .0640)], -.084, .2150, cx=CX, p=2.8); P.append(sula(C, [(-.007, .0), (-.002, .0008), (0, .004), (.0002, .0130), (.0010, .0150), (.0014, .0250), (.0008, .0330), (-.0015, .0362), (-.0080, .0368)], lyft, kant=(.0140, .0200)))
    t = korv(P3([0, .001, .002, .002, .002, .002, .002, .002], [.150, .125, .104, .088, .080, .080, .086, .093], [.0700, .0790, .0880, .0960, .1080, .1240, .1420, .1580]), [.030, .034, .037, .039, .041, .043, .044, .043], [.005, .008, .010, .011, .013, .015, .016, .014], n=22, tryck=(.108, .132, .0335)); P.append(t['d']); T_ = Yta(np.concatenate([v, t['d']['v']]), np.concatenate([q, t['d']['q'] + len(v)]))
    rad = [(.142, .076), (.126, .083), (.110, .091), (.095, .099)]
    for i, (y_, h_) in enumerate(rad):  # feta platta snören, omlott, och en ögla på var sida
        x_ = .040 + .001 * i
        for sg in (1, -1):
            p, n_ = Y(sg * x_, y_, h_, (-sg * .5, -.5, -.7)); P.append(skiva(p, n_, .0056, .0030, PLAST))
            P.append(snore(T_, [(sg * x_, y_, h_), (sg * .022, y_ - .003, h_ + .008), (0, y_ - .008, h_ + .012), (-sg * .022, y_ - .013, h_ + .012), (-sg * (x_ + .001), y_ - .0155, h_ + .008)], .0050, .0016 + .0016 * (sg > 0), flat=.36, sidor=8))
    return P


# ---------------------------------------------------------------- badtoffla, strumpa och bar fot
FOTT = [(-.09, .088), (-.02, .100), (.03, .100), (.055, .105), (.075, .100), (.10, .087), (.13, .071), (.16, .058), (.20, .050)]
FOTW = [(-.085, .032), (-.04, .036), (.02, .037), (.07, .042), (.11, .048), (.14, .050), (.17, .048), (.21, .044)]
FCX = [(-.08, 0), (.05, .001), (.13, .004), (.21, .008)]
BADD = .027
def strumpfot(p): return sdf.smin(form(FOTW, FOTT, .150, .044, -.030, .042, n=2.3, b=.036, cx=FCX)(p), sdf.cap(p, (0, -.022, G0 + .085), (0, -.030, G0 + .27), .038, .047), .035)


def toffla():
    """Sula med fotbädd och ett brett band över foten."""
    lyft = lambda y: .006 * smooth(.12, .21, y) ** 1.5 + .006 * smooth(.02, -.08, y); C = kontur([(-.10, .047), (-.04, .050), (.03, .0525), (.09, .0550), (.12, .0563), (.145, .0610), (.17, .0610), (.23, .058)], -.084, .2070, cx=[(-.08, 0), (.05, 0), (.13, .003), (.21, .006)], p=2.4)
    P = [sula(C, [(-.007, .0), (-.002, .0008), (0, .0035), (-.0006, .0075), (-.0022, .0092), (-.0022, .0108), (0, .0125), (.0010, .0200), (.0006, BADD + .002), (-.0012, BADD + .0050), (-.0040, BADD + .0055), (-.0070, BADD + .0035), (-.0130, BADD - .0005)], lyft, kant=(.0085, .0115))]
    ys = np.linspace(.078, .157, 12); a = np.linspace(0, np.pi, 41); W = kurva(ys, FOTW) + .0085; T = kurva(ys, FOTT) + .0062; b = .020; n = 2.35; c = kurva(ys, FCX); ca, sa = np.cos(a), np.sin(a); X = np.sign(ca) * np.abs(ca) ** (2 / n); H = np.abs(sa) ** (2 / n)
    bukt = .007 * (H - .5)  # framkanten sveper fram på mitten
    G = np.stack([P3(c + X[j] * np.minimum(W, np.interp(ys, [.118, .138], [.0525, .0585])), ys + bukt[j] * np.linspace(-.6, 1, 12), b + H[j] * (T - b)) for j in range(41)]); G = np.concatenate([G[:1] - [0, 0, .012], G, G[-1:] - [0, 0, .012]])
    N = un(np.cross(np.gradient(G, axis=1), np.gradient(G, axis=0))); N = N * np.sign((N * (G - np.array([0, .12, G0 + .03]))).sum(-1, keepdims=True)); from gear import strip; k = len(G); t = .0062; v, q, uv = strip(G, N, np.full(k, t)); m = 12; l = uv[:, 0] - uv[:, 0].max() / 2; y_ = np.tile(np.r_[np.arange(m), np.arange(m)[::-1]] / (m - 1), k); hw, hh = .040, .18; uv2 = np.stack([.5 + l / (2 * hw), .5 - (y_ - .5) / (2 * hh)], 1); kant = np.minimum(y_, 1 - y_) * .079; P.append(del_(v, q, PLOS, sd=np.where(np.abs(kant - .0075) < .0045, .0014 - np.abs(kant - .0075), -.03), uv=uv, uv2=uv2)); return P


def strumpa():
    """Vit tubsocka: mjuk tå, lite korv vid vristen och ribbat skaft."""
    f0 = strumpfot; f = lambda p: f0(p) - .0016 * np.sin((p[:, 2] - G0) * 300 + p[:, 1] * 160 + 1.5 * np.sin(p[:, 0] * 40)) * smooth(.060, .080, p[:, 2] - G0) * smooth(.150, .110, p[:, 2] - G0) * smooth(.095, .060, p[:, 1])
    v, q = sdf.mesh(f, (-.07, -.09, G0 + .02), (.07, .21, G0 + .27), .0034); v, q, n = glesa(v, q, f, 3600); h = v[:, 2] - G0; r = np.where((h > .150) & (h < .200), np.minimum(np.abs(h - .175) - .004, .013 - np.abs(h - .175)), -.03); return [del_(v, q, STRUMPA, sd=r, n=n)]


TAR = [(.022, .168, .0145, .190), (.0005, .170, .0110, .194), (-.0175, .164, .0102, .187), (-.0318, .155, .0094, .178), (-.0425, .145, .0086, .166)]  # x, y vid roten, radie, y vid spetsen
def barfot():
    W = [(a, b - .002) for a, b in FOTW]; B = form(W, FOTT, .120, .052, -.030, .040, n=2.2, b=.036, cx=FCX)
    def f(p):
        d = sdf.smin(B(p), sdf.cap(p, (0, -.022, G0 + .085), (0, -.030, G0 + .27), .034, .043), .035); d = sdf.smin(d, sdf.ball(p, (.024, -.014, G0 + .078), .012), .020); d = sdf.smin(d, sdf.ball(p, (-.024, -.020, G0 + .070), .012), .020); t = None
        for x, y, r, e in TAR:
            z = G0 + BADD + .001; c = sdf.chain(p, [(x * .92, y - .030, z + .017 + r * .25), (x, y, z + r * 1.05), (x, e - r * .4, z + r * .95)], [r * .95, r * .92, r], .006); t = c if t is None else np.minimum(t, c)
        return sdf.smin(d, t, .010)
    v, q = sdf.mesh(f, (-.07, -.09, G0 + .02), (.07, .21, G0 + .27), .0028); v, q, n = glesa(v, q, f, 5200); s = np.full(len(v), -.03)
    P = [del_(v, q, HUD, sd=s, n=n)]
    for x, y, r, e in TAR:  # naglar som egna små plattor, så att kanten blir skarp
        Y = Yta(v, q); c = (x, e - r * .55, BADD + r * 2); X, Z = np.meshgrid(np.linspace(-1, 1, 7), np.linspace(-1, 1, 6), indexing='ij'); g = np.sqrt(np.maximum(1 - np.maximum(np.abs(Z), 0) ** 4 * .55, 0)); w, l = r * .60, r * .62; V = np.array([Y(x + X[i] * g[i] * w, c[1] + Z[i] * l + r * .45, c[2] + .006, (0, -.35, -.94)) for i in np.ndindex(X.shape)]); I = np.arange(X.size).reshape(X.shape); q_ = np.stack([I[:-1, :-1], I[1:, :-1], I[1:, 1:], I[:-1, 1:]], -1).reshape(-1, 4); P.append(del_(V[:, 0] + V[:, 1] * .0007, q_, NAGEL, n=V[:, 1]))
    return P


# ---------------------------------------------------------------- byxbenen och hopsättning
def byxor():
    """Byxorna ur rider.glb: fållens höjd runt vristen, och ytorna att gömma skaftet i."""
    bpy.ops.import_scene.gltf(filepath=os.path.join(br.ROOT, 'assets', 'models', 'rider.glb')); R = []
    for n in ('pants', 'sag'):
        o = bpy.data.objects[n]; v = np.array([o.matrix_world @ x.co for x in o.data.vertices]); f = local('foot.L', v); q = [list(p.vertices) for p in o.data.polygons]; k = (v[:, 1] > 0) & (v[:, 2] < .42); a = np.arctan2(f[:, 1], f[:, 0]); t = np.linspace(-np.pi, np.pi, 73); h = np.array([f[k & (np.abs(np.angle(np.exp(1j * (a - x)))) < .07)][:, 2].min() for x in t]); q = [x for x in q if k[x].all()]; R.append((t, h, surf_tree(f, q)))
    for o in list(bpy.data.objects): bpy.data.objects.remove(o)
    for m in list(bpy.data.materials): bpy.data.materials.remove(m)
    return R


def gomd(v, B):
    """1 där punkten ligger ovanför fållen och innanför byxbenet i båda passformerna."""
    a = np.arctan2(v[:, 1], v[:, 0]); g = np.ones(len(v))
    for t, h, T in B: g = np.minimum(g, smooth(.034, .042, v[:, 2] - np.interp(a, t, h)))
    return g


if __name__ == '__main__':
    reset(); BYX = byxor(); rig = br.armature(); import tailor
    for namn, L in dict(boots_ratt=ratt(), boots_tjock=tjock(), boots_toffla=toffla(), boots_strumpa=strumpa(), boots_barfot=barfot()).items():
        plos = {id(p) for p in L if abs(p['rib'][0] * 16 - PLOS) < .1} if namn != 'boots_toffla' else set()
        W = [dict(p) for p in L]; tailor.ao(W, n=14, dist=.06)
        for p, w in zip(L, W):
            p['ao'] = w['ao']; p['cover'] = .4 * smooth(.112, .126, p['v'][:, 2] - G0) if id(p) in plos else np.zeros(len(p['v'])) if namn == 'boots_toffla' else gomd(p['v'], BYX); p['v'] = world('foot.L', p['v']); p['n'] = p['n'] @ NP['foot.L'][:3, :3].T if p.get('n') is not None else None
            if p['rib'][0] * 16 in (SULA, SULA2): p['cover'] = np.full(len(p['v']), .4)  # sulan ska inte sjunka ned i snön
        H = []  # märkena vänds rätt på höger fot
        for p in L: m = br.mirrored(p); u = m['uv2']; m['uv2'] = u * [-1, 1] + [1, 0] if m['ruta'] else u; H.append({**m, 'W': {'foot.R': np.ones(len(p['v']))}})
        br.emit(rig, namn, [{**p, 'W': {'foot.L': np.ones(len(p['v']))}} for p in L] + H)
    br.export('shoes.glb')
