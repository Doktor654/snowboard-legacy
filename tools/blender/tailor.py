"""Gör plaggen färdiga: sömmar, kragar, luva, fickor, UV (i meter / 1.6), skuggning och slitage."""
import os
import numpy as np
from mathutils import Vector
import sdf, body
from body import f32, left, smooth
from skel import JN, NP, local, world
from gear import patch, tube, surf_tree, hemmed, ring_rows, dense, fixq, un, bump
from garments import normals, border, edges, relaxed, on_arm, u_arm, CACHE, A, E, W, AX, AX2, H, K, N, lerp, HEM, hem_z, fot
ATLAS = 1.6
VECK = dict(tee=.30, hoodie=.18, jacket=.22)  # hur mycket av de fina vecken som är kvar


def loops(q):
    """Öppningarnas kanter som ordnade varv."""
    nx = {}
    he = {(f[i], f[(i + 1) % 4]) for f in q.tolist() for i in range(4)}
    for a, b in he:
        if (b, a) not in he: nx[a] = b
    out = []
    while nx:
        a = next(iter(nx)); l = [a]; b = nx.pop(a)
        while b in nx: l.append(b); b = nx.pop(b)
        out.append(l)
    return out


def ell_arc(phi, a, b):
    """Båglängd längs en ellips från framkanten."""
    t = np.linspace(0, np.pi, 181); s = np.concatenate([[0], np.cumsum(np.hypot(b * np.cos((t[1:] + t[:-1]) / 2), a * np.sin((t[1:] + t[:-1]) / 2)) * np.diff(t))]); return np.interp(np.abs(phi), t, s) * np.sign(phi), s[90], s[-1]


def uv_top(v, q):
    """Per hörn i varje ruta: fram | bak | vänster ärm | höger ärm. -> (Q,4,2), sömavstånd per punkt (2)."""
    c = v[q].mean(1); lc = left(c); arm = on_arm(lc) & (u_arm(lc) > -.01) & (np.abs(c[:, 1]) > .16); P = v[q]; uv = np.zeros((*q.shape, 2)); phi = np.arctan2(P[..., 1] / .25, P[..., 0] / .185); pc = np.arctan2(c[:, 1] / .25, c[:, 0] / .185); s, quart, half = ell_arc(phi, .185, .25); front = np.abs(pc) < np.pi / 2; z = .80 + (P[..., 2] - .70)
    sb = np.where(phi > 0, half - s, -half - s); uv[..., 0] = np.where(front[:, None], .36 + s, 1.08 + sb * -1 * -1 if False else 1.08 + np.where(phi > 0, -(half - np.abs(s)), half - np.abs(s))); uv[..., 1] = z
    L = left(P.reshape(-1, 3)); ua = u_arm(L).reshape(q.shape); ax = np.where((ua > .285)[..., None], AX2, AX); o = np.where((ua > .285)[..., None], E, A); r = L.reshape(P.shape) - o; r = r - ax * (r * ax).sum(-1, keepdims=True); up = un(np.array([0, .69, .72])); fr = np.array([1., 0, 0]); ps = np.arctan2((r * fr).sum(-1), (r * up).sum(-1)); pm = np.arctan2(np.sin(ps).mean(1), np.cos(ps).mean(1)); ps = pm[:, None] + (ps - pm[:, None] + np.pi) % (2 * np.pi) - np.pi
    su = np.where(c[:, 1:2] > 0, .36, 1.08) + ps * .095; uv[arm] = np.stack([su, .74 - ua], -1)[arm]
    q_ = left(v); u = u_arm(q_); oa = on_arm(q_) & (u > -.02); ph = np.arctan2(v[:, 1] / .25, v[:, 0] / .185); side = (np.abs(ph) - np.pi / 2) * .20; return uv / ATLAS, dict(u=u, arm=oa, side=side)


def uv_pants(v, q):
    c = v[q].mean(1); P = v[q]; sg = np.where(c[:, 1:2] >= 0, 1., -1.); L = P * [1, 1, 1]; y = L[..., 1] * sg; t1 = np.clip((np.stack([L[..., 0], y, L[..., 2]], -1) - H) @ un(K - H), 0, .43)[..., None]; t2 = np.clip((np.stack([L[..., 0], y, L[..., 2]], -1) - K) @ un(N - K), 0, .5)[..., None]; X = np.stack([L[..., 0], y, L[..., 2]], -1); c1 = H + un(K - H) * t1; c2 = K + un(N - K) * t2; w = smooth(-.05, .05, (X - K) @ un(N - K))[..., None]; C = c1 + w * (c2 - c1); d = X - C; ps = np.arctan2(d[..., 1], d[..., 0]); pm = np.arctan2(np.sin(ps).mean(1), np.cos(ps).mean(1)); ps = pm[:, None] + (ps - pm[:, None] + np.pi) % (2 * np.pi) - np.pi; fr = np.abs(pm) < np.pi / 2
    s = ps * .112; bk = np.where(pm[:, None] > 0, (ps - np.pi), (ps + np.pi)) * .112; col = np.where(c[:, 1] >= 0, np.where(fr, 1, 2), np.where(fr, 0, 3)); u = .20 + .40 * col[:, None] + np.where(fr[:, None], s, bk) * sg; uv = np.stack([u, P[..., 2]], -1); return uv / ATLAS


def seam(v, lst):
    """Närmaste söm per punkt: lst = (avstånd, längsmått). -> (n,2) i meter."""
    D = np.stack([np.where(np.isfinite(a), a, .03) for a, _ in lst]); S = np.stack([np.broadcast_to(b, len(v)) for _, b in lst]); i = np.abs(D).argmin(0); r = np.arange(len(v)); return np.stack([np.clip(D[i, r], -.03, .03), S[i, r]], 1)


def part(v, q, mat, uv=None, uv2=None, rib=0.0, cover=0.0, n=None, W=None, luv=None):
    v = np.asarray(v, float); m = len(v); z = np.zeros((m, 2)); return dict(v=v, q=np.asarray(q), mat=mat, uv=z if uv is None else uv, luv=luv, uv2=z + [.03, 0] if uv2 is None else uv2, rib=np.broadcast_to(np.asarray(rib, float), m).copy(), cover=np.broadcast_to(np.asarray(cover, float), m).copy(), n=n, W=W)


def add_patch(P, T, uvf, *a, mat='same', cover=0.0, **k):
    p = patch(T, *a, **k); P.append(part(p['v'], p['q'], mat, uv=p['uv'], luv=uvf(p['v'], p['q']), uv2=np.stack([p['edge'] - .0065, p['uv'].sum(1)], 1), cover=cover)); return p


def load(n):
    d = np.load(os.path.join(CACHE, n + '.npz')); v, q = d['v'].astype(float), d['q']; b = n.split('_')[0]
    if b in VECK: s = relaxed(v, q, 80); v = s + VECK[b] * (v - s)
    else: v = byxveck(slap(d['v0'].astype(float), v, q), q, n == 'sag')
    v0 = v; v, q, src = hemmed(v, q)
    if b not in VECK:  # uppviket i fållen hålls innanför tyget
        T = surf_tree(v0, d['q']); m = len(v0)
        for i in range(m, len(v)):
            h = T.find_nearest(Vector(v[i])); k = (Vector(v[i]) - h[0]).dot(h[1])
            if k > -.0032: v[i] -= np.array(h[1]) * (k + .0032)
    return v, q, v0, d['q']


def slap(v0, v, q, n=150):
    """Grundformen plus tygets stora fall: simuleringens småveck jämnas bort, men hur tyget hänger är kvar."""
    D = v - v0; e = edges(q); g = np.maximum(np.bincount(e.ravel(), minlength=len(v)), 1)[:, None]
    for _ in range(n): s = np.zeros_like(D); np.add.at(s, e[:, 0], D[e[:, 1]]); np.add.at(s, e[:, 1], D[e[:, 0]]); D = D + .5 * (s / g - D)
    return v0 + D


def benmatt(v):
    """-> (läge längs benet från höften, vinkel runt benet: 0 = fram, pi/2 = utsida, pi = bak)."""
    L = left(v).astype(float); t = (L - H) @ un(K - H); kn = (L - K) @ un(N - K); w = smooth(-.05, .05, kn)[:, None]; C = (1 - w) * (H + un(K - H) * np.clip(t, 0, .43)[:, None]) + w * (K + un(N - K) * np.clip(kn, 0, .5)[:, None]); w = w[:, 0]; d = L - C; return (1 - w) * t + w * (.43 + kn), np.arctan2(d[:, 1], d[:, 0])


def byxveck(v, q, sag):
    """Få, stora och medvetna veck: mjuka valkar som samlas över kängan, veck ut från knävecket och ett par fall i grenen."""
    s, a = benmatt(v); n = normals(v, q); h = np.zeros(len(v)); sd = np.where(v[:, 1] > 0, 1., -1.); z = v[:, 2]; y = np.abs(v[:, 1]); bak = np.pi - np.abs(a)
    valk = lambda x: smooth(-1.7, .15, x) * smooth(1.05, .20, x)  # rundad ovansida, skarpare undersida
    # valkar över kängan, var och en bara halva varvet: (läge, höjd, bredd, lutning, mitt, halv vidd)
    for s0, A_, w, lu, c, hw in ((.618, .010, .036, .034, 1.0, 1.9), (.686, .015, .040, -.036, -.6, 2.1), (.752, .015, .040, .026, .5, 2.4)) if sag else ((.672, .006, .034, .030, .9, 1.9), (.732, .009, .036, -.030, -.6, 2.1), (.786, .007, .030, .020, .5, 2.3)):
        u = np.abs((a - c + np.pi) % (2 * np.pi) - np.pi); h += A_ * smooth(hw, hw * .35, u) * valk((s - s0 - lu * np.sin(a - c + .3 * sd) - .022 * (1 - np.cos(u))) / w)
    for k_, A_ in ((-.070, .007), (.012, .008), (.085, .007)):  # ut från knävecket
        h += .8 * A_ * smooth(.05, .75, bak) * smooth(np.where(a < 0, 1.35, 1.6), .65, bak) * np.exp(-((s - .435 - k_ * bak) / (.022 + .010 * bak)) ** 2)
    # drag från grenen ned mot knät, inte en påse mellan benen
    for t0, k_, A_ in ((.235, .070, .006), (.305, .055, .005)) if sag else ((.10, .055, .005), (.165, .050, .005)): h += A_ * smooth(1.75, .7, np.abs(a + .9)) * valk((s - t0 - k_ * (a + 1.1)) / .028)
    kant = smooth(.004, .060, z - hem_z(v) + .008 * sag) * (smooth(.0, .06, .824 + .04 * v[:, 0] - z) if sag else 1); return v + n * (h * kant)[:, None]


def collar_ring(v0, q0, rows, mat, uvv, T=None, sub=96, wave=None, gapf=None):
    """Krage/luva: från halsringningens kant. rows(th, base, rad) -> lista (radiellt, höjd)."""
    L = max(loops(q0), key=lambda l: v0[l][:, 2].mean()); p = v0[L]; c = p.mean(0); th = np.arctan2(p[:, 1], p[:, 0] - c[0]); o = np.argsort(th); a = np.linspace(-np.pi, np.pi, sub + 1); b = np.stack([np.interp(a, np.r_[th[o] - 2 * np.pi, th[o], th[o] + 2 * np.pi], np.tile(p[o, i], 3)) for i in range(3)], 1)
    for _ in range(6): b[:-1] = .5 * b[:-1] + .25 * (np.roll(b[:-1], 1, 0) + np.roll(b[:-1], -1, 0)); b[-1] = b[0]
    rad = np.stack([np.cos(a), np.sin(a), 0 * a], 1); prof = rows(a); prof = np.array(prof); m = prof.shape[0]  # (m, 2, sub+1)
    V = b[None] + rad[None] * prof[:, 0][..., None] + np.array([0, 0, 1.]) * prof[:, 1][..., None]; V = V.reshape(-1, 3); i, j = np.meshgrid(np.arange(m - 1), np.arange(sub), indexing='ij'); s = sub + 1; q = np.stack([i * s + j, i * s + j + 1, (i + 1) * s + j + 1, (i + 1) * s + j], -1).reshape(-1, 4); ln = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(V.reshape(m, s, 3), axis=0), axis=-1).mean(1))]); uv = np.stack([np.tile((a + np.pi) * .085 + .0, m), np.repeat(ln, s)], 1); return V, q, uv, a


def sprof(keys, k=4):
    """Mjuk profil: keys = lista av (r(a), h(a))."""
    from head import spline
    R = np.array([np.stack(np.broadcast_arrays(*x)) for x in keys]); n = len(R); return list(spline(np.arange(n), R, np.linspace(0, n - 1, (n - 1) * k + 1), clamp=False))


def push_out(V, T, d=.004):
    o = V.copy()
    for i, p in enumerate(V):
        h = T.find_nearest(Vector(p)); s = (Vector(p) - h[0]).dot(h[1])
        if s < d: o[i] = np.array(h[0]) + np.array(h[1]) * d
    return o


def uv_low(h, h0):
    """Som uv_top, men mönstrets nederkant följer med till fållen på kortare plagg."""
    def f(a, b):
        r, I = uv_top(a, b); m = r[..., 1].mean(1) * ATLAS > .76; r[m, :, 1] -= (h - h0) * smooth(1.14, h, np.asarray(a)[b][..., 2][m]) / ATLAS; return r, I
    return f


def tee(c):
    h_ = HEM['tee_' + c]; v, q, v0, q0 = load('tee_' + c); uv, I = uv_low(h_, .745)(v, q); T = surf_tree(v0, q0); hem = v[:, 2] - h_ - .018; sl = .268 - .018 - I['u']; P = [part(v, q, 'under', luv=uv, uv2=seam(v, [(np.where(I['arm'], np.inf, hem), np.arctan2(v[:, 1], v[:, 0]) * .2), (np.where(I['arm'], sl, np.inf), v[:, 0]), (np.where(np.abs(v[:, 1]) > .13, I['u'] - .012, np.inf), v[:, 0] + v[:, 2])]))]
    r = sprof([(0., -.006), (.0022, .002), (.0005, .011), (-.0050, .0165), (-.0085, .0150), (-.0075, .004), (-.004, -.006)]); V, Q, U_, a = collar_ring(v0, q0, lambda a: [np.stack([np.full(97, x[0]), np.full(97, x[1])]) for x in r], 'under', None); P.append(part(V, Q, 'under', uv=U_ + [.02, .02], rib=1)); return P


def hoodie(c):
    h_ = HEM['hoodie_' + c]; up_ = uv_low(h_, .775); v, q, v0, q0 = load('hoodie_' + c); uv, I = up_(v, q); T = surf_tree(v0, q0); z = v[:, 2]; wb = z - h_ - .051; cu = I['u'] - .508; rib = np.maximum(smooth(h_ + .057, h_ + .051, z) * ~I['arm'], smooth(.502, .508, I['u']) * I['arm']); cov = np.ones(len(v)); uvf = lambda a, b: up_(a, b)[0]
    P = [part(v, q, 'under', luv=uv, rib=rib, uv2=seam(v, [(np.where(I['arm'], np.inf, wb), np.arctan2(v[:, 1], v[:, 0]) * .2), (np.where(I['arm'], cu, np.inf), v[:, 0]), (np.where(np.abs(v[:, 1]) > .13, I['u'] - .012, np.inf), v[:, 0] + v[:, 2])]))]
    trap = lambda X, Y: np.minimum(.030 - Y * 0 + .10 - np.abs(X) * 1.0 + np.maximum(-Y, 0) * .9 - .012, 1) * .75; add_patch(P, T, uvf, (.10, 0, h_ + .160), (-1, 0, 0), (0, 1, 0), .30, .185, thick=.0045, r=.012, shape=lambda X, Y: (.150 - np.abs(X) - np.maximum(Y - .005, 0) * .62) * .85, bulge=.004)
    bk = lambda a: smooth(.6, 2.75, np.abs(a)); s = lambda a: 1 - .0 * a; wob = lambda a: .004 * np.sin(a * 5 + 1) + .003 * np.sin(a * 11)
    keys = lambda a: [(0 * a - .002, 0 * a - .012), (.001 + 0 * a, .004 + .012 * bk(a)), (.006 + .004 * bk(a), .017 + .026 * bk(a)), (.018 + .020 * bk(a), .021 + .034 * bk(a) + wob(a) * .5), (.031 + .046 * bk(a), .010 + .020 * bk(a) + wob(a)), (.036 + .068 * bk(a), -.012 - .035 * bk(a)), (.034 + .078 * bk(a), -.026 - .100 * bk(a) - .020 * bk(a) * np.cos(a * 3) ** 2), (.024 + .066 * bk(a), -.034 - .140 * bk(a)), (.004 + .040 * bk(a), -.030 - .120 * bk(a))]
    V, Q, U_, a = collar_ring(v0, q0, lambda a: [np.stack([x[0], x[1]]) for x in sprof(keys(a))], 'under', None, sub=110); n = normals(V, Q); V = V + n * (.0040 * sdf.fbm(V, 16, 3, 4) + .0016 * np.sin(V[:, 2] * 90 + V[:, 1] * 40 + 2 * sdf.value_noise(V, 14, 2)))[:, None]; V = push_out(V, T, .0035); V = relaxed(V, Q, 1); P.append(part(V, Q[:, ::-1], 'under', uv=U_, uv2=np.stack([np.minimum(np.abs(U_[:, 1] - .030), .03) - .002, U_[:, 0]], 1), cover=-1))
    for sg in (1, -1):  # dragsnoddar
        y0 = .030 * sg; pts = []
        for i in range(22): k = i / 21; y = y0 + sg * (.012 * k + .003 * np.sin(k * 7 + sg)); h = T.ray_cast(Vector((.4, y, 1.432 - .012 - .200 * k * (1 + .1 * sg))), Vector((-1, 0, 0))); pts.append(np.array(h[0]) + np.array(h[1]) * .0042 if h[0] is not None else pts[-1])
        t, tq = tube(pts, .0026, 7, up=(1, 0, 0)); P.append(part(t, tq, 'cord', uv=np.zeros((len(t), 2)), cover=.5)); e = pts[-1]; t, tq = tube([e + [0, 0, .004], e, e - [0, 0, .016]], [.0034, .0036, .0034], 8, up=(1, 0, 0)); P.append(part(t, tq, 'metal', cover=.5))
    return P


def jacket(c):
    h_ = HEM['jacket_' + c]; up_ = uv_low(h_, .735); k_ = smooth(.80, .88, h_); pz, ph, pf = h_ + lerp(.165, .108, k_), lerp(.150, .112, k_), lerp(.072, .054, k_); v, q, v0, q0 = load('jacket_' + c); uv, I = up_(v, q); T = surf_tree(v0, q0); z = v[:, 2]; uvf = lambda a, b: up_(a, b)[0]; yoke = np.where(I['arm'], np.inf, z - 1.315 - .02 * np.abs(v[:, 1]) / .2)
    P = [part(v, q, 'jacket', luv=uv, uv2=seam(v, [(np.where(I['arm'], np.inf, z - h_ - .025), np.arctan2(v[:, 1], v[:, 0]) * .2), (np.where(I['arm'], I['u'] - .552, np.inf), v[:, 0]), (np.where(np.abs(v[:, 1]) > .15, I['u'] - .014, np.inf), v[:, 0] + v[:, 2]), (yoke, v[:, 1]), (np.where(I['arm'], I['u'] - .285, np.inf), v[:, 0])]))]
    h = lambda a: .040 + .008 * np.cos(a); keys = lambda a: [(0 * a, 0 * a - .010), (.0035 + 0 * a, .006 + 0 * a), (.0010 + 0 * a, h(a) * .5), (-.002 + 0 * a, h(a) * .92), (-.0055 + 0 * a, h(a)), (-.0095 + 0 * a, h(a) * .92), (-.0090 + 0 * a, h(a) * .4), (-.007 + 0 * a, -.02 + 0 * a)]
    V, Q, U_, a = collar_ring(v0, q0, lambda a: [np.stack([x[0], x[1]]) for x in sprof(keys(a))], 'jacket', None, sub=100); V = V + normals(V, Q) * (.0016 * sdf.fbm(V, 28, 2, 4))[:, None]; P.append(part(V, Q, 'jacket', uv=U_, cover=1)); Tc = surf_tree(np.concatenate([v0, V]), np.concatenate([q0, Q + len(v0)]))
    zt, zb = 1.476, h_ + .017; add_patch(P, Tc, uvf, (.12, 0, (zt + zb) / 2), (-1, 0, 0), (0, 1, 0), .052, zt - zb, thick=.0030, r=.004, even=16); add_patch(P, Tc, uvf, (.12, -.0315, (zt + zb) / 2), (-1, 0, 0), (0, 1, 0), .014, zt - zb, thick=.0010, r=.002, mat='zip', even=16, lift=.0042); e = T.ray_cast(Vector((.5, -.0315, 1.432)), Vector((-1, 0, 0))); 
    if e[0] is not None: c = np.array(e[0]) + np.array(e[1]) * .006; t, tq = tube([c, c - [0, 0, .012], c - [0, 0, .034]], [.0035, .0042, .0030], 8, up=(1, 0, 0), flat=.5); P.append(part(t, tq, 'metal'))
    for sg in (1, -1):
        f = un(np.array([-.88, -.47 * sg, 0])); add_patch(P, T, uvf, (.13, .125 * sg, pz), f, (.0, 1, .18 * sg), .150, ph, thick=.0035, r=.014, bulge=.006); add_patch(P, T, uvf, (.135, .125 * sg, pz + pf), f, (.0, 1, .18 * sg), .160, .052, thick=.0085, r=.010)
    add_patch(P, T, uvf, (.13, .100, 1.215), (-.95, -.30, 0), (0, 1, 0), .125, .135, thick=.0035, r=.012, bulge=.005); add_patch(P, T, uvf, (.13, .100, 1.278), (-.95, -.30, 0), (0, 1, 0), .134, .046, thick=.0080, r=.008)
    for sg in (1, -1):  # kardborre vid handleden
        w = lerp(E, W, 1.075); d = np.array([-.35, -.62, -.70]); c = (w - un(d) * .07) * [1, sg, 1]; add_patch(P, T, uvf, c, d * [1, sg, 1], AX2 * [1, sg, 1], .032, .060, thick=.0045, r=.008)
    r0 = np.hypot(P[0]['v'][:, 0], P[0]['v'][:, 1]); P[0]['cover'] = np.maximum(P[0]['cover'], smooth(.132, .120, r0) * smooth(1.432, 1.445, P[0]['v'][:, 2]))
    for p in P: p['cover'] = np.maximum(p['cover'], (p['v'][:, 2] > 1.436) * 1. * (np.hypot(p['v'][:, 0], p['v'][:, 1]) < .135) * (p is not P[0]))  # kragen göms när en huva ligger ovanpå
    return P


def pants(n='pants'):
    sag = n == 'sag'; up = lambda z: .055 * smooth(.20, .824, z) * sag * 1.35  # linningens mönster ska hamna på linningen även när den sitter lågt
    def uvf(a, b):
        r = uv_pants(a, b)
        if sag:  # plan yta över gren och rumpa, så att mönstret inte kröker sig runt låret
            p = np.asarray(a)[b]; y = p[..., 1] * np.where(p[..., 1].mean(1, keepdims=True) >= 0, 1., -1.); col = np.floor(r[..., 0].mean(1) * ATLAS / .40)[:, None]; sg = np.where((col == 1) | (col == 2), 1., -1.); fr = np.where(col < 2, 1., -1.); s = .20 + .40 * col + (y - .125) * 1.35 * fr * sg; k = smooth(.52, .74, p[..., 2]); r[..., 0] += k * (s / ATLAS - r[..., 0])
        r[..., 1] += up(np.asarray(a)[b][..., 2]) / ATLAS; return r
    v, q, v0, q0 = load(n); uv = uvf(v, q); T = surf_tree(v0, q0); t, ps = benmatt(v); fall_ = hem_z(v) - .008 * sag; out = (np.abs(ps) - np.pi / 2) * .112
    P = [part(v, q, 'pants', luv=uv, cover=0, uv2=seam(v, [(out, v[:, 2]), (np.where(t > .1, v[:, 2] - fall_ - .024, np.inf), ps * .11), (np.where((np.abs(ps) < 1.5) & (t > .2), np.abs(t - (.465 if sag else .43)) - (.07 if sag else .105), np.inf), ps * .11), (np.where(t < .1, v[:, 1], np.inf), v[:, 2])]))]; k = v[:, 2]; 
    P[0]['m'] = len(v0); ro = .16 if sag else .10  # punkter från m och uppåt är uppviket i fållen
    for sg in (1, -1):  # lårfickor med lock och bakfickor
        c = lerp(H, K, .74 if sag else .60) * [1, sg, 1]; d = un(np.array([.10, -1 * sg, -.05])); r = un(np.cross(d, K * [1, sg, 1] - H * [1, sg, 1])) * -sg; add_patch(P, T, uvf, c - d * ro, d, r, .150, .180, cover=1., thick=.004, r=.014, bulge=.011); u_ = un(H - K) * [1, sg, 1]; add_patch(P, T, uvf, c - d * ro + u_ * .088, d, r, .158, .060, cover=1., thick=.011 if sag else .017, r=.010, even=10)
        add_patch(P, T, uvf, (-.20, .118 * sg, .752) if sag else (-.16, .080 * sg, .855), un(np.array([.97, -.15 * sg, .15])), (0, 1, 0), .108 if sag else .125, .100 if sag else .120, thick=.0035, r=.016)
    if sag: w = v[:, 2] - .824 - .04 * v[:, 0]; k = np.abs(w + .036) < np.abs(P[0]['uv2'][:, 0]); P[0]['uv2'][k] = np.stack([np.clip(w + .036, -.03, .03), np.arctan2(v[:, 1], v[:, 0]) * .2], 1)[k]; return P
    for p in P: kq = p['v'][p['q']][..., 2].max(1) < .955; p['q'] = p['q'][kq]; p['luv'] = p['luv'][kq]
    return P


RUNT = 1.0  # kalsongernas tryck är 1 m runt om och 0.12 m högt
def boxers(P):
    """Kalsonger efter kroppen, ovanför byxornas linning, med resår överst. Ovanför dem sitter ett foder i tröjans färg, så att ingen hud syns."""
    m = 144; th = np.linspace(-np.pi, np.pi, m + 1); S = -.0185; Z = np.r_[np.linspace(.826, .868, 8), .8695, np.linspace(.8705, .9035, 7), .905, .9045] + S; ZS = np.linspace(.903 + S, 1.03, 8); X, Y = np.meshgrid(np.linspace(-.25, .25, 126), np.linspace(-.35, .35, 176)); d = np.stack([np.cos(th), np.sin(th)], 1)
    def ring(z): p = np.stack([X.ravel(), Y.ravel(), np.full(X.size, z)], 1); b = p[body.body(p) < 0][:, :2]; b = b[np.abs(b[:, 1]) < .24]; h = (b @ np.stack([np.cos(A2), np.sin(A2)])).max(0); return np.min(np.where((c := d @ np.stack([np.cos(A2), np.sin(A2)])) > .05, h / np.maximum(c, .05), 9.), 1)
    A2 = np.linspace(-np.pi, np.pi, 180, endpoint=False); zz = np.linspace(.74, 1.04, 16); R = np.stack([ring(z) for z in zz])
    for _ in range(3): R[1:-1] = .5 * R[1:-1] + .25 * (R[2:] + R[:-2])
    at = lambda z: np.stack([np.interp(z, zz, R[:, i]) for i in range(m + 1)], 1); pv = P[0]['v']; pa = np.arctan2(pv[:, 1], pv[:, 0]); pr = np.hypot(pv[:, 0], pv[:, 1]); w = np.abs(pv[:, 2] - .815) < .012; rp = np.array([pr[w & (np.abs(np.angle(np.exp(1j * (pa - t)))) < .06)].min(initial=.4) for t in th]); rp = np.stack([np.roll(rp[:-1], k) for k in range(-3, 4)]).min(0); rp = np.r_[rp, rp[0]]
    band = smooth(.8690, .8705, Z - S); r = at(Z) + .010 + .0028 * band[:, None]; r[-1] -= .006; r = np.where(Z[:, None] < .832, np.minimum(r, rp - .008 - .030 * smooth(.826, .806, Z)[:, None]), r); grid = lambda r, Z: np.stack([r * d[:, 0], r * d[:, 1], np.broadcast_to((Z)[:, None] + .04 * r * d[:, 0], r.shape)], -1).reshape(-1, 3)
    def quads(n): i, j = np.meshgrid(np.arange(n - 1), np.arange(m), indexing='ij'); s = m + 1; return np.stack([i * s + j, i * s + j + 1, (i + 1) * s + j + 1, (i + 1) * s + j], -1).reshape(-1, 4)
    v = grid(r, Z); f = np.repeat(1 - band, m + 1) * smooth(.77, .83, v[:, 2]); a = np.tile(th, len(Z)); v[:, :2] += (d[None].repeat(len(Z), 0).reshape(-1, 2)) * (.0022 * f * (np.sin(a * 23 + 2 * np.sin(a * 5)) + .6 * np.sin(a * 37 + v[:, 2] * 60)))[:, None]
    g = np.hypot(*(np.diff(v[:m + 1, :2], axis=0)).T); u = np.r_[0, np.cumsum(g)] / g.sum() * RUNT; uv = np.stack([np.tile(u, len(Z)), np.repeat(Z - S - .785, m + 1)], 1); e = np.repeat(Z - S, m + 1)
    vs = grid(at(ZS) + .004, ZS); return [part(v, quads(len(Z)), 'boxer', uv=uv, rib=np.repeat(band, m + 1), uv2=np.stack([np.clip(np.where(e > .8695, np.minimum(e - .8735, .9010 - e), e - .8735), -.03, .03), uv[:, 0]], 1)), part(vs, quads(len(ZS)), 'lining')]


def hipw(p, sag=False, **k):
    """Vikter där linning, kalsonger och fåll följer höften mer än låren."""
    p = np.asarray(p, float); o = body.weights(p + np.array([0, 0, 1.]) * (.085 * smooth(.64, .84, p[:, 2]) * smooth(1.0, .92, p[:, 2]))[:, None], **k)
    # tyget viker sig i en större båge i knävecket än benet gör, annars går det in i sig självt
    kn = (left(p) - K) @ un(N - K); w = .060 + .060 * smooth(2.3, .9, np.pi - np.abs(benmatt(p)[1])); ks = smooth(-w, w, kn)
    ft = np.maximum(smooth(.16, .44, kn), smooth(.200, .030, p[:, 2] - hem_z(p)) * smooth(.12, .26, kn))  # hela fållen följer kängan, inte bara sidorna
    for s in 'LR': a = o['thigh.' + s] + o['shin.' + s] + o['foot.' + s]; o['thigh.' + s], o['shin.' + s], o['foot.' + s] = a * (1 - ks), a * ks * (1 - ft), a * ks * ft
    # tyget i grenen följer båda låren, annars delar det sig eller skrynklar ihop sig på mitten
    w = .028 + .035 * (smooth(.67, .72, p[:, 2]) if sag else smooth(.735, .775, p[:, 2])); lr = smooth(-w, w, p[:, 1])
    for b in ('thigh', 'shin'): a = o[b + '.L'] + o[b + '.R']; o[b + '.L'], o[b + '.R'] = a * lr, a * (1 - lr)
    return o


def ao(parts, extra=(), n=20, dist=.22):
    """Skuggning och slitage per punkt."""
    V, Q, o = [], [], 0
    for p in list(parts) + list(extra): V.append(np.asarray(p['v'], float)); Q += [[a + o for a in f] for f in np.asarray(p['q']).tolist()]; o += len(p['v'])
    T = surf_tree(np.concatenate(V), Q) if False else __import__('mathutils.bvhtree', fromlist=['BVHTree']).BVHTree.FromPolygons(np.concatenate(V).tolist(), Q); i = np.arange(n); z = 1 - (i + .5) / n; a = i * 2.399963; r = np.sqrt(1 - z * z); D = np.stack([r * np.cos(a), r * np.sin(a), z], 1)
    for p in parts:
        nn = normals(p['v'], p['q']) if p.get('n') is None else p['n']; t = un(np.cross(nn, np.where(np.abs(nn[:, 2:]) < .9, [[0, 0, 1.]], [[1., 0, 0]]))); b = np.cross(nn, t); hit = np.zeros(len(nn)); pos = p['v'] + nn * .003
        for d in D:
            w = t * d[0] + b * d[1] + nn * d[2]
            for j in range(len(nn)):
                h = T.ray_cast(pos[j], w[j], dist)
                if h[3] is not None: hit[j] += 1 - h[3] / dist
        p['ao'] = np.clip(1 - 1.35 * hit / n, 0, 1); e = edges(np.asarray(p['q'])); s = np.zeros_like(p['v']); np.add.at(s, e[:, 0], p['v'][e[:, 1]]); np.add.at(s, e[:, 1], p['v'][e[:, 0]]); g = np.maximum(np.bincount(e.ravel(), minlength=len(nn)), 1)[:, None]; c = ((p['v'] - s / g) * nn).sum(1); 
        for _ in range(4): s = np.bincount(e[:, 0], c[e[:, 1]], len(c)) + np.bincount(e[:, 1], c[e[:, 0]], len(c)); c = .4 * c + .6 * s / g[:, 0]
        p['wear'] = np.clip(.5 + .5 * np.tanh(c * 420), 0, 1)
    return parts


TOPS = dict(tee=tee, hoodie=hoodie, jacket=jacket, pants=pants)
