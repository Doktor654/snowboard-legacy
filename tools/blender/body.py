"""Kroppen under kläderna: byggs i vilopose, vänster sida speglas. Samma viktfält används för hud och alla plagg så att lagren följs åt."""
import numpy as np
import sdf
from skel import JN, NP, local, world, KN, F1
smooth = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
f32 = lambda p: np.asarray(p, np.float32)
A, E, W = JN['uarm.L'], JN['farm.L'], JN['hand.L']; H, K, N = JN['thigh.L'], JN['shin.L'], JN['foot.L']


def left(p): q = f32(p).copy(); q[:, 1] = np.abs(q[:, 1]); return q


def torso(q):
    d = sdf.ell(q, (-.006, 0, 1.275), (.104, .150, .185)); d = sdf.smin(d, sdf.ell(q, (.030, .062, 1.305), (.058, .078, .060)), .05)  # bröstkorg, bröst
    d = sdf.smin(d, sdf.ell(q, (-.048, .070, 1.30), (.056, .078, .115)), .05); d = sdf.smin(d, sdf.ell(q, (.0, 0, 1.08), (.092, .128, .13)), .06)  # skuldror, mage
    d = sdf.smin(d, sdf.ell(q, (-.008, 0, .955), (.106, .158, .098)), .06); d = sdf.smin(d, sdf.ell(q, (-.058, .070, .915), (.072, .078, .080)), .05)  # höft, rumpa
    d = sdf.smin(d, sdf.cap(q, (-.018, .055, 1.435), (-.012, .160, 1.408), .046, .050), .05); d = sdf.smin(d, sdf.cap(q, (-.020, 0, 1.43), (.004, 0, 1.55), .064, .056), .045); return d


def arm(q, hand_cut=True):
    m = lambda t, a=A, b=E: a + (b - a) * t
    fr = np.array([1., 0, 0]); d = sdf.cap(q, A, E, .044, .036); d = sdf.smin(d, sdf.ell(q, A + [0, .008, -.004], (.058, .054, .058)), .03)  # axel
    d = sdf.smin(d, sdf.cap(q, m(.30) + fr * .014, m(.74) + fr * .012, .036, .030), .03); d = sdf.smin(d, sdf.cap(q, m(.22) - fr * .016, m(.70) - fr * .014, .036, .028), .03)  # biceps, triceps
    w = lambda t: E + (W - E) * t
    lo = sdf.chain(q, [E, w(.22), w(.55), w(1.03)], [.0365, .0425, .0350, .0250], .006); lo = sdf.smin(lo, sdf.cap(q, w(.05) + fr * .012, w(.42) + fr * .010, .030, .026), .02); return sdf.smin(d, lo, .025)


FING = ((.0290, .0925, .0420, .0260, .0200, .0086), (.0097, .0955, .0445, .0295, .0210, .0088), (-.0098, .0920, .0420, .0275, .0200, .0084), (-.0280, .0850, .0345, .0215, .0180, .0075))  # sida, knoge, led 1-3, radie
SPRETA = ((.115, -5), (.025, -1), (-.070, 3), (-.120, 8))  # hur mycket varje finger spretar åt sidan och böjer sig extra (grader)
TUMME = [np.array(v) for v in ((.018, .012, .008), (.044, .050, .017), (.056, .078, .024), (.060, .100, .032))]
FB = [np.array(a) / np.linalg.norm(a) for a in ((0, .94, .34), (0, .70, .71), (0, .48, .88))]


def leder(i, g=0.0, mitt=False):
    """Finger i: knoge, två leder och topp, samt riktningen för varje led."""
    x, y, a, b, c, r = FING[i]; sp, cu = SPRETA[i]; k = [np.array([x * (1 + g * (46 if not mitt else 4)), y, 0])]; D = []
    for L, d in zip((a, b, c), FB): t = np.radians(cu * (.25 if mitt else 1)); e = np.array([sp * (.2 if mitt else 1), d[1] * np.cos(t) - d[2] * np.sin(t), d[1] * np.sin(t) + d[2] * np.cos(t)]); e /= np.linalg.norm(e); D.append(e); k.append(k[-1] + e * L)
    return k, D


def hand(p, grow=0.0, mitt=False):
    """p i handens rum, tummen mot +x. grow = handsketjocklek."""
    q = f32(p); d = sdf.boxd(q, (.0005, .054, .001), (.0395, .040, .0125), .012); d = sdf.smin(d, sdf.ell(q, (.024, .036, .011), (.021, .032, .014)), .014); d = sdf.smin(d, sdf.ell(q, (-.024, .040, .009), (.017, .034, .012)), .012)
    d = sdf.smin(d, sdf.cap(q, (.001, -.022, 0), (.001, .020, 0), .0225, .027), .02); g = grow; tips = []
    d = d - g; fs = None
    for i in range(4):
        (k0, k1, k2, k3), _ = leder(i, g, mitt); r = FING[i][5] + g * (.78 if mitt else .58)
        e = sdf.chain(q, [k0 - [0, .02, 0], k0, k1, k2, k3], [r * 1.04, r * 1.06, r * 1.02, r * .95, r * .84], .003); e = sdf.smin(e, sdf.ball(q, k1 - [0, 0, r * .12], r * 1.04), .003); tips.append(k3)
        if mitt: d = sdf.smin(d, e - .003, .030)
        else: fs = e if fs is None else np.minimum(fs, e)
    if not mitt: d = sdf.smin(d, fs, .007)
    e = sdf.chain(q, TUMME, [.015 + g, .0135 + g, .0112 + g * .9, .0092 + g * .8], .006); return sdf.smin(d, e, .014)


def hand_w(q, **k): h = local('hand.L', q); h = h * f32([-1, 1, 1]); return hand(h, **k)


def leg(q):
    a = lambda t: H + (K - H) * t; b = lambda t: K + (N - K) * t; fr = np.array([1., 0, 0])
    d = sdf.chain(q, [H + [-.006, -.002, .02], a(.35), a(.8), K], [.088, .080, .060, .054], .04); d = sdf.smin(d, sdf.cap(q, a(.25) + fr * .022, a(.75) + fr * .016, .062, .050), .04)
    c = sdf.chain(q, [K, b(.30), b(.62), N], [.052, .049, .038, .034], .03); c = sdf.smin(c, sdf.ell(q, b(.30) - fr * .030, (.036, .042, .090)), .03); return sdf.smin(d, c, .03)


def body(p):
    q = left(p); d = sdf.smin(torso(q), arm(q), .035); d = sdf.smin(d, leg(q), .035); return sdf.smin(d, hand_w(q), .012)


def weights(p, fingers=True, amk=None):
    """-> {ben: vikt}. Jämnt fält i rummet."""
    p = f32(p); q = left(p); n = len(p); side = p[:, 1] >= 0; o = {}
    ax = (E - A) / np.linalg.norm(E - A); u = (q - f32(A)) @ f32(ax); da = arm(q) if False else np.minimum(sdf.cap(q, A, E, .05), sdf.cap(q, E, W, .04)); dt = torso(q)
    # arm eller bål: närmast vinner, mjuk övergång över axeln och i armhålan
    am = smooth(-.045, .045, dt - da) * smooth(-.070, .035, u); am = np.maximum(am, smooth(.03, .10, u) * smooth(-.02, .03, dt - da + .02)); leg_ = np.minimum(sdf.cap(q, H, K, .075), sdf.cap(q, K, N, .05))
    if amk is not None: am = f32(amk)  # plaggen vet själva vad som är ärm och bål
    v = (q - f32(E)) @ f32((W - E) / np.linalg.norm(W - E)); fa = smooth(-.050, .050, v); wa = am * (1 - fa); wf = am * fa; tw = smooth(.03, .235, v); hd = smooth(.242, .288, v)
    z = q[:, 2]; bk = 1 - am; sh = bk * smooth(.045, .150, q[:, 1]) * smooth(1.27, 1.40, z) * .75
    hv = (K - H) / np.linalg.norm(K - H); t = (q - f32(H)) @ f32(hv); th = smooth(-.075, .085, t - .02) * bk * smooth(.98, .90, z); kn = (q - f32(K)) @ f32((N - K) / np.linalg.norm(N - K)); ks = smooth(-.060, .060, kn); ft = smooth(.375, .42, kn)
    lr = smooth(-.028, .028, p[:, 1]); up = bk * (1 - th) - sh; neck = smooth(1.445, 1.490, z) * smooth(.12, .07, q[:, 1]); hc = smooth(1.515, 1.575, z); ch = smooth(1.075, 1.225, z); hp = smooth(1.085, .955, z)
    sp = np.clip(1 - ch - hp, 0, 1); tot = ch + hp + sp; o['hips'] = up * hp / tot; o['spine'] = up * sp / tot; c = up * ch / tot; o['chest'] = c * (1 - neck); o['neck'] = c * neck * (1 - hc); o['head'] = c * neck * hc
    L = {'shoulder': sh, 'uarm': wa, 'farm': wf * (1 - tw) * (1 - hd), 'twist': wf * tw * (1 - hd), 'hand': wf * hd}
    if fingers:
        h = local('hand.L', q) * f32([-1, 1, 1]); LD = [leder(i) for i in range(4)]; df = np.stack([sdf.chain(h, k, [FING[i][5]] * 4, .001) for i, (k, _) in enumerate(LD)], 1)
        tm = smooth(-.004, .004, np.minimum(df.min(1), sdf.boxd(h, (-.004, .054, .001), (.034, .040, .012), .010)) - sdf.chain(h, TUMME[1:], [.0135, .0112, .0092], .004)) * smooth(.036, .062, h[:, 1] + .35 * h[:, 0])  # tummen är det som ligger närmare tummen än fingrarna
        w_ = np.exp(-(df - df.min(1, keepdims=True)) / .004); w_ /= w_.sum(1, keepdims=True); f1 = f2 = 0  # varje finger böjs i sina egna leder
        for i, (k, D) in enumerate(LD): x1 = smooth(-.012, .012, (h - f32(k[0])) @ f32(D[0])); f1 = f1 + w_[:, i] * x1; f2 = f2 + w_[:, i] * x1 * smooth(-.009, .009, (h - f32(k[1])) @ f32(D[1]))
        f1, f2 = f1 * (1 - tm), f2 * (1 - tm)
        hb = L['hand']; L['thumb'] = hb * tm; L['fing'] = hb * (f1 - f2); L['fing2'] = hb * f2; L['hand'] = hb * (1 - tm) * (1 - f1)
    for k, w in L.items(): o[k + '.L'] = np.where(side, w, 0); o[k + '.R'] = np.where(side, 0, w)
    for k, w in (('thigh', th * (1 - ks)), ('shin', th * ks * (1 - ft)), ('foot', th * ks * ft)): o[k + '.L'] = w * lr; o[k + '.R'] = w * (1 - lr)
    return o


def top4(o):
    """-> (n,4) index i namnlistan, (n,4) vikt."""
    names = list(o); M = np.stack([o[k] for k in names], 1); i = np.argsort(-M, 1)[:, :4]; w = np.take_along_axis(M, i, 1); w[w < .004] = 0; return names, i, w / np.maximum(w.sum(1, keepdims=True), 1e-9)
