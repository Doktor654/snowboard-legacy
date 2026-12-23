"""Saker på huvud, händer och fötter plus detaljer på plaggen. Allt i åkarens rum om inget annat sägs. Del = dict(v, q, mat, ben|None, rib, uv)."""
import os
import numpy as np
import sdf, body, face
from body import f32, left, smooth
from skel import JN, NP, local, world, TOP
from garments import tube_z, mk, normals, un, lerp, border, edges, relaxed, A, E, W, AX, AX2, H, K, N
HEAD = np.array([.02, 0, 1.54])
bump = lambda x, c, w: np.exp(-((x - c) / w) ** 2)


def tube(pts, rad, sides=10, up=(0, 0, 1), flat=1.0, closed=False, cap=True):
    """Rör längs punkter. -> v, q, uv i meter."""
    P = np.asarray(pts, float); n = len(P); rad = np.broadcast_to(rad, n); d = un(np.roll(P, -1, 0) - np.roll(P, 1, 0)) if closed else un(np.gradient(P, axis=0)); U = np.broadcast_to(np.asarray(up, float), P.shape); s = un(np.cross(d, U)); u = np.cross(s, d); a = np.arange(sides) / sides * 2 * np.pi
    v = P[:, None] + (s[:, None] * np.cos(a)[None, :, None] + u[:, None] * np.sin(a)[None, :, None] * flat) * rad[:, None, None]; v = v.reshape(-1, 3); q = []
    for i in range(n if closed else n - 1):
        j = (i + 1) % n; q += [[i * sides + k, i * sides + (k + 1) % sides, j * sides + (k + 1) % sides, j * sides + k] for k in range(sides)]
    if cap and not closed:
        for r in (0, n - 1): c = len(v); v = np.vstack([v, P[r]]); q += [[c, r * sides + k, r * sides + (k + 1) % sides, r * sides + (k + 1) % sides] if r else [c, (k + 1) % sides, k, k] for k in range(sides)]
    return v, np.array(q)


def fixq(q): return [[a for i, a in enumerate(f) if a not in f[:i]] for f in np.asarray(q).tolist()]


def surf_tree(v, q):
    from mathutils.bvhtree import BVHTree
    return BVHTree.FromPolygons(np.asarray(v, float).tolist(), np.asarray(q).tolist())


def patch(T, c, d, right, w, h, thick=.004, r=.012, n=14, lift=.0012, shape=None, bulge=0.0, even=4):
    """Lapp, ficka eller lucka som ligger an mot ytan. c mitt, d riktning in mot ytan, right = lappens x. shape(u, v) -> kantavstånd i meter (>0 inne)."""
    from mathutils import Vector
    d = un(np.asarray(d, float)); right = un(np.asarray(right, float) - d * (np.asarray(right, float) @ d)); up = np.cross(right, -d) * -1; up = up * np.sign(up[2] + 1e-6); nx, ny = max(5, int(w / .009)), max(5, int(h / .009)); x = np.linspace(-w / 2, w / 2, nx + 1); y = np.linspace(-h / 2, h / 2, ny + 1); X, Y = np.meshgrid(x, y, indexing='ij')
    pts = np.asarray(c) + right * X[..., None] + up * Y[..., None]; o = pts - d * .12; V = np.zeros((nx + 1, ny + 1, 3)); Nn = np.zeros_like(V); ok = np.zeros((nx + 1, ny + 1), bool)
    for i in range(nx + 1):
        for j in range(ny + 1):
            hit = T.ray_cast(Vector(o[i, j]), Vector(d), .30)
            if hit[0] is not None: V[i, j] = hit[0]; Nn[i, j] = hit[1]; ok[i, j] = True
    djup = ((V - o) @ d)[ok]; ok &= (V - o) @ d < (np.median(djup) + .060 if len(djup) else 0)  # strålar som gick förbi och träffade andra benet räknas inte
    for i, j in np.argwhere(~ok): hit = T.find_nearest(Vector(pts[i, j] + d * ((np.median(djup) if len(djup) else .12) - .12))); V[i, j], Nn[i, j] = hit[0], hit[1]; ok[i, j] = True  # utanför ytan: närmaste punkt på den, så att inga hörn sticker ut
    V[~ok] = pts[~ok]; Nn = np.where((Nn @ d)[..., None] > 0, -Nn, Nn); Nn[~ok] = -d
    for _ in range(even): V[1:-1, 1:-1] = .4 * V[1:-1, 1:-1] + .15 * (V[:-2, 1:-1] + V[2:, 1:-1] + V[1:-1, :-2] + V[1:-1, 2:]); Nn[1:-1, 1:-1] = Nn[1:-1, 1:-1] + .5 * (Nn[:-2, 1:-1] + Nn[2:, 1:-1] + Nn[1:-1, :-2] + Nn[1:-1, 2:]); Nn = un(Nn)
    e = np.minimum(w / 2 - np.abs(X), h / 2 - np.abs(Y)); q_ = np.hypot(np.maximum(np.abs(X) - w / 2 + r, 0), np.maximum(np.abs(Y) - h / 2 + r, 0)); e = np.where((np.abs(X) > w / 2 - r) & (np.abs(Y) > h / 2 - r), r - q_, e)
    if shape is not None: e = np.minimum(e, shape(X, Y))
    t = np.where(e > -.0005, lift + thick * np.sqrt(np.clip(e / .006, 0, 1)) + bulge * np.clip(e / (min(w, h) / 2), 0, 1) ** .6 * (4 * np.clip(e / (min(w, h) / 2), 0, 1) ** 0), -.006); v = (V + Nn * t[..., None]).reshape(-1, 3); I = np.arange((nx + 1) * (ny + 1)).reshape(nx + 1, ny + 1); q = np.stack([I[:-1, :-1], I[1:, :-1], I[1:, 1:], I[:-1, 1:]], -1).reshape(-1, 4); k = (e.reshape(-1)[q] > -.006).any(1) & ok.reshape(-1)[q].all(1); q = q[k]
    if np.cross(right, up) @ d > 0: q = q[:, ::-1]
    m = np.unique(q); mm_ = -np.ones(len(v), int); mm_[m] = np.arange(len(m)); uv = np.stack([X + w / 2, Y + h / 2], -1).reshape(-1, 2)[m]; return dict(v=v[m], q=mm_[q], uv=uv, edge=np.clip(e.reshape(-1)[m], -.03, .03))


def hemmed(v, q, t=.0028, depth=.022):
    """Ger plagget tjocklek vid öppningarna: kanten viks inåt."""
    b = border(q); n = normals(v, q); bi = np.unique(b); e = edges(q); inn = np.zeros((len(v), 3)); c = np.zeros(len(v)); bs = np.zeros(len(v), bool); bs[bi] = True
    for a, d in ((0, 1), (1, 0)): k = bs[e[:, a]] & ~bs[e[:, d]]; np.add.at(inn, e[k, a], v[e[k, d]] - v[e[k, a]]); np.add.at(c, e[k, a], 1)
    t_ = un(inn); m = -np.ones(len(v), int); m[bi] = np.arange(len(bi)); L = [v]; Q = [q]; o = len(v); r1 = v[bi] - n[bi] * t; r2 = r1 + t_[bi] * depth - n[bi] * .002; L += [r1, r2]
    he = {}
    for f in q.tolist():
        for i in range(4): he[(f[i], f[(i + 1) % 4])] = 1
    D = np.array([(a, d) if (a, d) in he else (d, a) for a, d in b.tolist()]); A_, B_ = m[D[:, 0]], m[D[:, 1]]; k = len(bi); Q += [np.stack([D[:, 1], D[:, 0], o + A_, o + B_], 1), np.stack([o + B_, o + A_, o + k + A_, o + k + B_], 1)]; return np.concatenate(L), np.concatenate(Q), np.concatenate([np.arange(len(v)), bi, bi])


# ---------------------------------------------------------------- mössa, keps, goggles (huvudets rum)
def tilt(p, a, c): q = f32(p) - f32(c); s, k = np.sin(np.radians(a)), np.cos(np.radians(a)); return np.stack([q[:, 0] * k + q[:, 2] * s, q[:, 1], -q[:, 0] * s + q[:, 2] * k], 1)
def untilt(q, a, c): s, k = np.sin(np.radians(a)), np.cos(np.radians(a)); return np.stack([q[:, 0] * k - q[:, 2] * s, q[:, 1], q[:, 0] * s + q[:, 2] * k], 1) + np.asarray(c)
HC = (-.002, 0, .131); HA = 18.0  # mössans mitt och lutning: högre fram, lägre bak
def ring_rows(rows, n=72, cap=True):
    """Varv av ellipser: (z, a, b, x). -> v, q, uv."""
    a = np.arange(n + 1) / n * 2 * np.pi; V = np.concatenate([np.stack([r[3] + r[1] * np.cos(a), r[2] * np.sin(a), np.full(n + 1, r[0])], 1) for r in rows]); m = len(rows); q = grid(m, n); rr = np.array(rows); L = np.concatenate([[0], np.cumsum(np.hypot(np.diff(rr[:, 0]), np.diff(rr[:, 1])))]); uv = np.stack([np.tile(a / (2 * np.pi) * .58, m), np.repeat(L, n + 1)], 1); return V, q, uv


def grid(m, n):
    i, j = np.meshgrid(np.arange(m - 1), np.arange(n), indexing='ij'); return np.stack([i * (n + 1) + j, i * (n + 1) + j + 1, (i + 1) * (n + 1) + j + 1, (i + 1) * (n + 1) + j], -1).reshape(-1, 4)


def dense(rows, k=4):
    r = np.array(rows, float); t = np.arange(len(r)); u = np.linspace(0, len(r) - 1, (len(r) - 1) * k + 1); from head import spline
    return spline(t, r, u, clamp=False)


class Yta:
    """Det som något ska ligga utanpå. Mäter avstånd utifrån och in, så att allt sitter an mot rätt lager i stället för att gissas."""
    def __init__(self, parts, to=None):
        V, Q, o = [], [], 0
        for v, q in parts: v = np.asarray(v, float); V.append(v if to is None else to(v)); Q += [[i + o for i in f] for f in fixq(q)]; o += len(v)
        from mathutils.bvhtree import BVHTree
        self.v = np.concatenate(V); self.t = BVHTree.FromPolygons(self.v.tolist(), [f for f in Q if len(f) > 2])

    def out(self, O, D, far=.30):
        """Yttersta träffen från O åt hållet D, i meter (0 = ingen)."""
        from mathutils import Vector
        O, D = np.broadcast_arrays(np.asarray(O, float), np.asarray(D, float)); r = np.zeros(D.shape[:-1])
        for i in np.ndindex(r.shape):
            h = self.t.ray_cast(Vector(O[i] + D[i] * far), Vector(-D[i]), far); r[i] = 0 if h[0] is None else far - h[3]
        return r


_S = {}
def skalle():
    """Alla fem huvuden på en gång, utan öron: (v, q) i huvudets rum."""
    if 'sk' not in _S: B = face.Base(1); _S['sk'] = [(face.warp(face.person(n), B.flat), B.q) for n in face.PEOPLE]; _S['B'] = B
    return _S['sk']


def even(R, k, rows=True):
    """Jämnar ut ett radiefält [varv, vinkel] där sista vinkeln är samma som första."""
    R = R[:, :-1].copy()
    for _ in range(k):
        R = .5 * R + .25 * (np.roll(R, 1, 1) + np.roll(R, -1, 1))
        if rows: R[1:-1] = .5 * R[1:-1] + .25 * (R[:-2] + R[2:])
    return np.concatenate([R, R[:, :1]], 1)


class Kupol:
    """Varv runt huvudet: vågräta upp till mitten, sedan som en jordglob upp till hjässan."""
    def __init__(self, Y, zs, els, cz, cx=0., n=96, k=6):
        self.n = n; self.a = a = np.arange(n + 1) / n * 2 * np.pi; self.z = np.r_[zs, np.full(len(els), cz)]; self.el = e = np.radians(np.r_[np.zeros(len(zs)), els]); self.cx = np.broadcast_to(cx, len(self.z)) if np.ndim(cx) == 0 else np.r_[cx, np.full(len(els), cx[-1])]
        self.O = np.stack([self.cx, 0 * self.z, self.z], 1)[:, None] + np.zeros((1, n + 1, 1)); self.D = np.stack([np.cos(e)[:, None] * np.cos(a), np.cos(e)[:, None] * np.sin(a), np.broadcast_to(np.sin(e)[:, None], (len(e), n + 1))], -1); self.R = even(Y.out(self.O, self.D), k); self.q = grid(len(e), n)
        L = np.linalg.norm(np.diff(self.O[:, 0] + self.D[:, 0] * self.R[:, :1], axis=0), axis=1); self.L = np.r_[0, np.cumsum(L)]
    def at(self, off): return self.O + self.D * (self.R + off)[..., None]


EAR = lambda a, z: np.exp(-((np.abs(np.abs((a + np.pi) % (2 * np.pi) - np.pi) - 1.72)) / .30) ** 2) * smooth(.004, -.022, z)  # tyget buktar lite över örats topp
def beanie(slouch=0.0):
    """Stickad mössa: ligger an mot skallen med ett par mm tyg, uppvikt kant på 4-5 cm. slouch = meter tyg som hänger bakåt."""
    t = lambda v: tilt(v, HA, HC); Y = Yta(skalle(), t); el = np.r_[np.linspace(4, 84, 21), 88, 90]; K = Kupol(Y, np.linspace(-.024, .018, 9), el, .018); a = K.a[None]; e = np.degrees(K.el)[:, None]; z = K.z[:, None]
    off = np.interp(e, [0, 12, 30, 55, 75, 90], [.0062, .0088, .0125, .0170, .0205, .0225]) + .0008 * smooth(-.02, .018, z)
    if slouch: off = off + slouch * smooth(0, 34, e) * smooth(92, 55, e) * (.34 - .30 * np.cos(a)) - slouch * .20 * smooth(60, 90, e)
    P = K.at(off); s = smooth(8, 90, e) ** 1.2; P[..., 0] -= (.007 + slouch * 2.05) * s; P[..., 2] += slouch * (.40 * bump(P[..., 0], -.015, .05) - 1.75 * smooth(-.030, -.140, P[..., 0]) * (1 - .55 * smooth(66, 88, e))) * smooth(4, 50, e)
    v = P.reshape(-1, 3); n = normals(v, K.q); w = np.broadcast_to(smooth(0, 25, e), K.R.shape).reshape(-1); aa = np.tile(K.a, len(K.z)); wv = sdf.value_noise(v * [1, 1, 1.6], 26, 3)
    v = v + n * ((.0011 + slouch * .055) * np.sin(v[:, 2] * 150 + 3.0 * wv + .8 * np.cos(aa)) * w + .0016 * sdf.fbm(v, 26, 2, 5) * w - .0014 * smooth(66, 86, np.broadcast_to(e, K.R.shape).reshape(-1)) * (.5 + .5 * np.cos(aa * 8)))[:, None]; v[-K.n - 1:] = v[-K.n - 1:].mean(0)
    uv = np.stack([aa / (2 * np.pi) * .58, np.repeat(K.L / K.L[-1] * .1925, K.n + 1)], 1)
    prof = np.array([(-.0290, .0036), (-.0325, .0052), (-.0330, .0080), (-.0290, .0100), (-.0200, .0107), (-.004, .0108), (.0060, .0109), (.0108, .0104), (.0132, .0086), (.0112, .0056)]); old = np.interp(np.r_[0, np.cumsum(np.hypot(*np.diff(prof, axis=0).T))], [0, .0055, .0535, .061], [.3, .3085, .3490, .3575]); R = even(Y.out(np.stack([0 * prof[:, 0], 0 * prof[:, 0], prof[:, 0]], 1)[:, None] + np.zeros((1, 97, 1)), np.stack([np.cos(K.a), np.sin(K.a), 0 * K.a], 1)[None] + np.zeros((len(prof), 1, 1))), 6)
    r = R + prof[:, 1:] + .0030 * EAR(a, prof[:, :1]) + .0007 * np.sin(a * 5 + 1.1) * smooth(.002, .009, prof[:, 1:]); cv = np.stack([r * np.cos(a), r * np.sin(a), np.broadcast_to(prof[:, :1] + .0010 * np.sin(a * 3 + .6), r.shape)], -1).reshape(-1, 3); cq = grid(len(prof), K.n); cuv = np.stack([np.tile(K.a / (2 * np.pi) * .58, len(prof)), np.repeat(old, K.n + 1)], 1)
    lin = [(-.0290, .0036), (-.0270, .0016), (-.006, .0008)]; r = R[[0, 0, 5]] + np.array(lin)[:, 1:] + .0030 * EAR(a, np.array(lin)[:, :1]); sv = np.stack([r * np.cos(a), r * np.sin(a), np.broadcast_to(np.array(lin)[:, :1], r.shape)], -1).reshape(-1, 3); sq = grid(3, K.n)[:, ::-1]
    V = np.concatenate([v, cv, sv]); Q = np.concatenate([K.q, cq + len(v), sq + len(v) + len(cv)]); return dict(v=untilt(V, HA, HC), q=Q, uv=np.concatenate([uv, cuv, np.stack([np.tile(K.a / (2 * np.pi) * .58, 3), np.repeat([.40, .405, .42], K.n + 1)], 1)]), rib=np.ones(len(V)), mat='beanie')


def cap(back=False):
    """Keps: styv framsida, resten följer skallen. Bakvänd ligger den an mot pannan i stället."""
    A_ = HA * (.7 if back else 1); sg = -1 if back else 1; t = lambda v: tilt(v, A_, HC) * [sg, sg, 1]; Y = Yta(skalle(), t); K = Kupol(Y, np.linspace(-.018, .020, 8), np.r_[np.linspace(5, 85, 19), 90], .020); a = K.a[None]; e = np.degrees(K.el)[:, None]; f = np.broadcast_to(np.maximum(np.cos(a), 0) ** 1.5, K.R.shape)
    off = np.interp(e, [0, 25, 55, 90], [.0052, .0080, .0125, .0140]) + (.0100 if not back else .0075) * f * smooth(-.004, .020, K.z[:, None]) * np.interp(e, [0, 22, 48, 80], [.35, .95, 1, 0]); v = K.at(off).reshape(-1, 3); q = K.q; aa = np.tile(K.a, len(K.z)); uv = np.stack([aa / (2 * np.pi) * .58, np.repeat(K.L / K.L[-1] * .1845, K.n + 1)], 1)
    seam = np.abs((aa / (np.pi / 3) + .5) % 1 - .5); v = v - normals(v, q) * (.0011 * np.exp(-(seam / .018) ** 2) * smooth(-.010, .0, v[:, 2]))[:, None]; v[-K.n - 1:] = v[-K.n - 1:].mean(0); P = [dict(v=v, q=q, uv=uv, mat='cap')]; r0 = K.R[0]
    s = [(-.018, .0052), (-.0188, .0024), (.006, .0010)]; sv = np.concatenate([np.stack([(r0 + o) * np.cos(K.a), (r0 + o) * np.sin(K.a), 0 * K.a + z], 1) for z, o in s]); P.append(dict(v=sv, q=grid(3, K.n)[:, ::-1], uv=np.stack([np.tile(K.a / (2 * np.pi) * .58, 3), np.repeat([0, .003, .028], K.n + 1)], 1), mat='cap'))
    n, m = 34, 10; t = np.radians(np.linspace(-62, 62, n)); rr = np.interp(t % (2 * np.pi), K.a, r0) + .0040; R, G = [], []
    for lay in (0, 1):  # skärm med tjocklek
        for j in range(m):
            k = j / (m - 1); ex = .074 * np.cos(t * .90) ** .62 * k; x = rr * np.cos(t) + ex * (1 - .06 * np.sin(t) ** 2); y = rr * np.sin(t) * (1 + .10 * k * np.cos(t)); z = -.0165 - .018 * k - 2.6 * y ** 2 * k + (.0030 if lay else 0) * (1 - k ** 8); R.append(np.stack([x, y, z], 1)); G.append(np.stack([.0860 * np.sin(t) * (1 + .10 * k * np.cos(t)) + .3, .1000 * np.cos(t) + ex / .074 * .078 * (1 - .06 * np.sin(t) ** 2) + .4], 1))
    R = np.concatenate(R); I = np.arange(2 * m * n).reshape(2, m, n); q = [np.stack([I[1, :-1, :-1], I[1, 1:, :-1], I[1, 1:, 1:], I[1, :-1, 1:]], -1).reshape(-1, 4), np.stack([I[0, :-1, :-1], I[0, :-1, 1:], I[0, 1:, 1:], I[0, 1:, :-1]], -1).reshape(-1, 4), np.stack([I[0, -1, :-1], I[0, -1, 1:], I[1, -1, 1:], I[1, -1, :-1]], -1)]; P.append(dict(v=R, q=np.concatenate(q), uv=np.concatenate(G), mat='cap'))
    top = v[-1]; bv, bq = sdf.mesh(lambda p: sdf.ell(p, (0, 0, 0), (.0072, .0072, .0036)), (-.011, -.011, -.006), (.011, .011, .006), .0016); P.append(dict(v=bv + top, q=bq, uv=bv[:, :2] + .2, mat='cap'))
    for p in P: p['v'] = untilt(p['v'] * [sg, sg, 1], A_, HC)  # vriden ett halvt varv, så att texten går åt rätt håll
    return P


def strip(G, Nn, t):
    """Platt band med rundade kanter. G = [längs, tvärs, 3] mitt i bandet, Nn utåt, t tjocklek per punkt."""
    k, m = G.shape[:2]; t = np.broadcast_to(t, k)[:, None, None]; e = np.sqrt(np.clip(1 - np.abs(np.linspace(-1, 1, m)) ** 8, .10, 1))[None, :, None]; V = np.concatenate([G + Nn * t * .5 * e, (G - Nn * t * .5 * e)[:, ::-1]], 1); r = 2 * m; L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(G[:, m // 2], axis=0), axis=1))]; h = np.linalg.norm(G[:, -1] - G[:, 0], axis=1); x = np.linspace(-.5, .5, m); x = np.r_[x, x[::-1]]
    I = np.arange(k * r).reshape(k, r); J = np.roll(I, -1, 1); q = np.stack([I[:-1], J[:-1], J[1:], I[1:]], -1).reshape(-1, 4); caps = [[I[g, i], I[g, i + 1], I[g, r - 2 - i], I[g, r - 1 - i]] for g in (0, k - 1) for i in range(m - 1)]
    q = np.concatenate([q, [c[::-1] if n >= m - 1 else c for n, c in enumerate(caps)]]); T = G[1, 0] - G[0, 0]
    if np.dot(np.cross(G[0, -1] - G[0, 0], Nn[0, 0]), T) < 0: q = q[:, ::-1]
    return V.reshape(-1, 3), q, np.stack([np.repeat(L, r), np.tile(x, k) * np.repeat(h, r)], 1)


def spann(r, a, k=1.0):
    """Tyg eller band under spänning: går rakt över gropar i stället för att följa dem. r = radier runt om vid vinklarna a (helt varv)."""
    c = np.cos(a[:, None] - a[None]); sup = (r[None] * c).max(1); H = np.min(np.where(c > .15, sup[None] / np.maximum(c, .15), 9), 1); return r + (H - r) * k


def spline_ring(e):
    for _ in range(40): e = .5 * e + .25 * (np.roll(e, 1) + np.roll(e, -1))
    return e


CZ = .1050; RX, RY = .1210, .0880; RC = np.array([-.006, 0, CZ])
class Rem:
    """Glasögonens band runt det de sitter på: öppet hår, mössa, keps eller huva. Räknas i bågens eget rum, som är tippat när de sitter uppe."""
    def __init__(self, parts, up=False, gap=.0002, dx=0., back=-.010, ang=25., lift=.027):
        self.up = up; self.dx = dx; self.ang = ang; self.c1 = np.array([-.002, 0, CZ + lift]) if up else RC; Y = Yta(parts, self.to); self.a = a = np.radians(np.arange(0, 360, 3.)); A = np.abs((np.degrees(a) + 180) % 360 - 180); D = np.stack([np.cos(a), np.sin(a), 0 * a], 1)
        if up:  # skummet vilar mot tyget
            h = np.linspace(-.030, .024, 9); w = np.radians(np.linspace(-40, 40, 17)); W = np.stack([np.cos(w), np.sin(w), 0 * w], 1); r = Y.out(RC[None, None] + np.array([0, 0, 1.]) * h[:, None, None], W[None] + np.zeros((9, 1, 1))) * np.cos(w); f = (1 / np.sqrt((np.cos(w) / (RX - .034)) ** 2 + (np.sin(w) / (RY - .034)) ** 2)) * np.cos(w); self.dx = float(np.percentile((r - f)[r > 0], 88)) - .003 if (r > 0).any() else 0.; Y = Yta(parts, self.to)
        self.e = e = np.interp(A, [0, 55, 100, 140, 180], [0, 0, .013, .006 + back * .5, back]) if not up else np.interp(A, [0, 55, 100, 180], [0, 0, -.001, back]); self.e = e = spline_ring(e); self.h = h = np.linspace(-1, 1, 9) * .019; S = Y.out(RC[None, None] + np.stack([0 * e, 0 * e, e], 1)[:, None] + np.array([0, 0, 1.])[None, None] * h[None, :, None], D[:, None] + np.zeros((1, 9, 1)))
        m = S.max(1, keepdims=True); S = np.where(S > m - .013, S, m); S = np.where(S > .03, S, .08);  # nedanför hattens kant ligger bandet rakt
        T = np.stack([spann(S[:, j], a) for j in range(9)], 1); u = np.linspace(0, 1, 9)[None]; l = T[:, :1] * (1 - u) + T[:, -1:] * u; v = np.max(T - l, 1, keepdims=True).clip(0); r = np.maximum(l + v * (1 - (2 * u - 1) ** 2) ** .5, T)
        for _ in range(4): r = .5 * r + .25 * (np.roll(r, 1, 0) + np.roll(r, -1, 0))
        self.r = np.maximum(r, S) + gap
    def to(self, v):  # huvudets rum -> bågens
        v = np.asarray(v, float); return v - [self.dx, 0, 0] if not self.up else tilt(v, self.ang, self.c1) + RC - [self.dx, 0, 0]
    def fro(self, v): v = np.asarray(v, float) + [self.dx, 0, 0]; return v if not self.up else untilt(v - RC, self.ang, self.c1)
    def rad(self, a, u):
        """Bandets radie vid vinkel a (rad) och läge u tvärs (-1..1)."""
        a = np.asarray(a) % (2 * np.pi); i = a / np.radians(3); i0 = np.floor(i).astype(int) % 120; t = i - np.floor(i); j = np.clip((np.asarray(u) + 1) * 4, 0, 7.999); j0 = j.astype(int); s = j - j0; f = lambda x: self.r[x, j0] * (1 - s) + self.r[x, j0 + 1] * s; return f(i0) * (1 - t) + f((i0 + 1) % 120) * t
    def mid(self, a): return np.interp(np.asarray(a) % (2 * np.pi), np.r_[self.a, 2 * np.pi], np.r_[self.e, self.e[0]])
    def band(self, a, w, lift=0., m=9):
        """[längs, tvärs, 3] och normaler. Närmast bågen glider bandet över i bågens egen form."""
        a = np.asarray(a, float); A = np.abs((a + np.pi) % (2 * np.pi) - np.pi); u = np.linspace(-1, 1, m); w = np.broadcast_to(w, len(a)); R = self.rad(a[:, None], u[None] * (w / .038)[:, None]) + .0014; el = 1 / np.sqrt((np.cos(a) / (RX - .010)) ** 2 + (np.sin(a) / (RY - .0035)) ** 2); k = smooth(np.radians(60), np.radians(94), A)[:, None]; r = el[:, None] * (1 - k) + R * k; d = R - r; r = r + np.where(d > 0, d * smooth(np.radians(52), np.radians(64), A)[:, None], 0)
        G = np.stack([RC[0] + r * np.cos(a)[:, None], r * np.sin(a)[:, None], CZ + self.mid(a)[:, None] + u[None] * w[:, None] * .5], -1); T = np.gradient(G, axis=0); X = np.gradient(G, axis=1); N = un(np.cross(T, X)); N = N * np.sign((N * np.stack([np.cos(a), np.sin(a), 0 * a], 1)[:, None]).sum(-1, keepdims=True)); return G + N * lift, N


def goggles(rem):
    """Skidglasögon: stor välvd lins i tunn båge, ram med luftspalter, skum i två lager, armar och ett band som ligger an mot det rem mätt upp."""
    P = []; A_ = np.radians(61); M = 132
    def P3(s, h, o): a = s * A_; return np.stack([-.006 + (RX + o) * np.cos(a) - .0012 * (h / .04) ** 2, (RY + o) * np.sin(a), CZ + h], -1)
    # linsens kontur: rundad, bredast lite ovanför mitten, urtag för näsan
    t = np.linspace(0, 2 * np.pi, 720, endpoint=False); cs, sn = np.cos(t), np.sin(t); s = np.sign(cs) * np.abs(cs) ** (2 / 2.9); h = np.sign(sn) * np.abs(sn) ** (2 / 2.55); h = np.where(h > 0, .0350 * h, .0375 * h); s = s * (1 - .10 * smooth(.0, -.042, h)); h = h + np.where(sn < 0, .0215 * np.exp(-(s / .185) ** 2) + .0030 * np.exp(-((np.abs(s) - .85) / .25) ** 2), -.0025 * s ** 2)
    o_ = np.stack([s * A_ * .108, h], 1); L = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(np.vstack([o_, o_[:1]]), axis=0), axis=1))]); u = np.linspace(0, L[-1], M, endpoint=False); C = np.stack([np.interp(u, L, np.append(o_[:, i], o_[0, i])) for i in (0, 1)], 1)
    for _ in range(5): C = .5 * C + .25 * (np.roll(C, 1, 0) + np.roll(C, -1, 0))
    T = un(np.roll(C, -1, 0) - np.roll(C, 1, 0)); O = np.stack([T[:, 1], -T[:, 0]], 1)  # utåt i ytan
    at = lambda oo, d: P3((C[:, 0] + O[:, 0] * oo) / (A_ * .108), C[:, 1] + O[:, 1] * oo, d)
    def ring(prof): V = np.stack([at(np.broadcast_to(a, M), np.broadcast_to(b, M)) for a, b in prof], 1); r = len(prof); I = np.arange(M * r).reshape(M, r); J = np.roll(I, -1, 0); q = np.stack([I[:, :-1], J[:, :-1], J[:, 1:], I[:, 1:]], -1).reshape(-1, 4); return V.reshape(-1, 3), q, np.stack([np.repeat(u, r), np.tile(np.arange(r) * .003, M)], 1)
    n = 15; rho = np.linspace(0, 1, n) ** .8; mid = np.array([0, .004]); V = [P3(np.zeros(1), np.full(1, mid[1]), np.full(1, .0085))]; UV = [np.array([[.5, .5]])]
    for r in rho[1:]: c = mid + (C - O * .0022 - mid) * r; V.append(P3(c[:, 0] / (A_ * .108), c[:, 1], np.full(M, .0020 + .0065 * (1 - r ** 2.4)))); UV.append(np.stack([.5 + c[:, 0] / .28, .5 + c[:, 1] / .10], 1))
    V = np.concatenate(V); UV = np.concatenate(UV); q = [[0, 1 + i, 1 + (i + 1) % M, 1 + (i + 1) % M] for i in range(M)] + [[1 + (k - 1) * M + i, 1 + k * M + i, 1 + k * M + (i + 1) % M, 1 + (k - 1) * M + (i + 1) % M] for k in range(1, n - 1) for i in range(M)]
    P.append(dict(v=V, q=np.array(q), uv=UV, mat='lens', uv2=np.stack([np.concatenate([[1.], np.repeat(1 - rho[1:], M)]), np.zeros(len(V))], 1)))
    side = smooth(.80, .95, np.abs(C[:, 0]) / (A_ * .108)); slot = (np.abs(((u / .0125) % 1) - .5) < .33) * (1 - side) * (np.abs(C[:, 0]) > .022); vent = -.0030 * slot
    v, q, uv = ring([(-.0035, .0008), (-.0030, .0034), (-.0012, .0046), (.0012, .0044), (.0030, .0030), (.0036, .0006), (.0034, -.0030), (.0026, -.0052), (.0026 + vent, -.0056), (.0022 + vent, -.0128), (.0022, -.0132), (.0030, -.0150), (.0032, -.0178), (.0010, -.0192)]); P.append(dict(v=v, q=q, uv=uv, mat='frame'))
    v, q, uv = ring([(.0004, -.0184), (.0030, -.0200), (.0038, -.0225), (.0030, -.0252), (.0014, -.0258)]); P.append(dict(v=v, q=q, uv=uv, mat='foam_a'))
    v, q, uv = ring([(.0014, -.0256), (.0034, -.0270), (.0036, -.0300), (.0010, -.0335), (-.0050, -.0345), (-.0090, -.0320), (-.0085, -.0100)]); P.append(dict(v=v, q=q, uv=uv, mat='foam'))
    for sg in (1, -1):
        f = np.linspace(0, 1, 22); w = .046 + (.040 - .046) * smooth(.15, .75, f)
        def bit(a, w, t, lift, mat, m=9, uv0=(0, 0), L=None):
            a = np.radians(a); G, N = rem.band(a if sg > 0 else 2 * np.pi - a, w, lift, m); v, q, uv = strip(G, N, t); P.append(dict(v=v, q=q, uv=uv * ([1, 1] if L is None else [L / uv[:, 0].max(), 1]) + uv0, mat=mat))
        bit(np.linspace(53, 97, 22), w, .0062 - .0024 * f, .0008, 'frame', L=.085); bit(np.linspace(93, 96.2, 5), .0435, .0040, .0016, 'frame'); bit(np.linspace(150, 155, 6), .0425, .0038, .0012, 'frame')  # arm, fäste, spänne
    sg = 1; bit(np.linspace(96, 264, 90), .038, .0022, 0, 'strap', L=.2998); bit(np.linspace(155, 169, 12), .0370, .0020, .0019, 'strap', uv0=(0, .2))  # band och lös ände
    for p in P: p['v'] = rem.fro(p['v'])
    return P


def strap_press(v, rem):
    """Trycker in hår under glasögonbandet. v i huvudets rum."""
    w = rem.to(v); d = w - RC; a = np.arctan2(d[:, 1], d[:, 0]); z = d[:, 2] - rem.mid(a); R = rem.rad(a, np.clip(z / .019, -1, 1)) - .0012; r = np.hypot(d[:, 0], d[:, 1]); t = smooth(.040, .0215, np.abs(z)) * smooth(np.radians(45), np.radians(62), np.abs(a)); f = np.where(r > R, 1 + (R / np.maximum(r, 1e-6) - 1) * t, 1); w[:, :2] = RC[:2] + d[:, :2] * f[:, None]; return rem.fro(w)


HUDHAR = .0030  # hoptryckt hår under bandet
def remmar(up=False):
    """Bandets väg över allt det kan sitta på: {namn: Rem}. Bart huvud heter ''."""
    sk = [(v, q) for v, q in skalle()]; b, s, c, k = beanie(), beanie(SLAPP), cap(), cap(True); h = huva('hal')['v'] * 1.; hq = huva('hal')['q']; D = dict(bar=sk, beanie=[(b['v'], b['q'])], slouch=[(s['v'], s['q'])], cap=[(c[0]['v'], c[0]['q'])], cap_back=[(k[0]['v'], k[0]['q'])], huva=[(h, hq)])
    dx = dict(beanie=.0060, slouch=.0060, cap=.0015, cap_back=.0045, huva=.0030); return {n: Rem(x, up, gap=HUDHAR if n == 'bar' else .0002, dx=dx.get(n, 0.), back=dict(bar=-.004, huva=-.004, cap_back=.004).get(n, -.014) if not up else dict(cap=.022, cap_back=.030, bar=.004, huva=.004).get(n, .014)) for n, x in D.items()}
SLAPP = .032


def bandana_form():
    """Startform för duken: hänger rakt ner från det som sticker ut mest, så att ansiktet inte ritas av."""
    B = face.Base(1); th = np.linspace(-np.pi, np.pi, 97)[:-1]; ath = np.abs(np.degrees(th)); top = np.interp(ath, [0, 9, 18, 34, 60, 84, 100, 140, 180], [.0905, .0880, .0780, .0700, .0610, .0530, .0500, .0480, .0470]); bot = np.interp(ath, [0, 40, 80, 120, 180], [-.062, -.060, -.062, -.060, -.058]); m = 28; from mathutils import Vector
    zs = np.linspace(.095, -.095, 60); R = np.zeros((60, 96)); D = np.stack([np.cos(th), np.sin(th)], 1)
    for i, z in enumerate(zs):
        for j in range(96):
            h = B.tree.ray_cast(Vector((D[j, 0] * .25, D[j, 1] * .25, max(z, -.080))), Vector((-D[j, 0], -D[j, 1], 0)))[0]; R[i, j] = np.hypot(h[0], h[1]) if h is not None else .06
        R[i][zs[i] > top + .004] = 0
    S = np.zeros((m, 96, 3)); C = np.maximum.accumulate(R, 0); fall = np.clip((top[None] - zs[:, None]) / .15, 0, 1); bk = smooth(70, 130, ath); C = C * (1 - bk) + np.maximum(R, C * .86) * bk
    H = np.zeros_like(C)
    for i in range(60):  # utspänt mellan näsa och kinder
        p = D * C[i][:, None]; sup = (p @ D.T).max(0); H[i] = np.min(np.where(D @ D.T > .2, sup[None] / np.maximum(D @ D.T, .2), 9), 1)
    for j in range(96): z = top[j] + (bot[j] - top[j]) * np.linspace(0, 1, m); r = np.interp(-z, -zs, H[:, j]) + .0050 + .017 * np.linspace(0, 1, m) ** .8 * (1 - .5 * bk[j]); S[:, j] = np.stack([D[j, 0] * r, D[j, 1] * r, z], 1)
    I = np.arange(m * 96).reshape(m, 96); J = np.roll(I, -1, 1); q = np.stack([I[1:], J[1:], J[:-1], I[:-1]], -1).reshape(-1, 4); f = np.repeat(np.linspace(0, 1, m), 96); pin = np.clip(smooth(.10, .02, f) + .0, 0, 1); return S.reshape(-1, 3), q, pin, face.Base(0), np.stack([np.tile(th * .095, m), np.concatenate([S[k, :, 2] for k in range(m)])], 1)


# ---------------------------------------------------------------- tyg för hals och ansikte. Alla delar samma tryckyta: x runt huvudet (nacke-panna-nacke 0-.58 m), y uppåt (kant 0, mun .137, ögon .198, hjässa .36)
def krage(v, J, luft=.007):
    """Hur duken ska flyttas för att få plats innanför en öppen jackkrage. J = jackans (v, q) i huvudets rum."""
    from mathutils import Vector
    from mathutils.kdtree import KDTree
    T = Yta(J).t; c = np.array([-.010, 0]); d = v[:, :2] - c; r = np.hypot(d[:, 0], d[:, 1]); a = d / r[:, None]; mv = np.zeros(len(v))
    for i in range(len(v)):
        h = T.ray_cast(Vector((*(c + a[i] * .045), v[i, 2])), Vector((*a[i], 0)), .12)
        if h[0] is not None: mv[i] = max(0., r[i] - (.045 + h[3] - luft))
    K = KDTree(len(v)); [K.insert(p, i) for i, p in enumerate(v)]; K.balance(); N = [[(x[1], np.exp(-(x[2] / .014) ** 2)) for x in K.find_n(p, 40)] for p in v]; ix = np.array([[x[0] for x in n] for n in N]); w = np.array([[x[1] for x in n] for n in N]); m = mv
    for _ in range(6): m = np.maximum((m[ix] * w).sum(1) / w.sum(1), mv)
    m = (m[ix] * w).sum(1) / w.sum(1); return np.c_[-a * np.minimum(m, r - .050)[:, None], 0 * m]


def varv(th, y, q):
    """Hörnvis tryckyta som inte smetas ut över skarven i nacken."""
    q = np.asarray(q); a = np.asarray(th)[q]; a = np.where((a.max(1) - a.min(1) > np.pi)[:, None] & (a < 0), a + 2 * np.pi, a); return np.stack([(a / (2 * np.pi) + .5) * .58, np.asarray(y)[q]], -1) / 1.6 + 2


def klipp(v, q, sd, extra):
    """Behåller ytan där sd > 0, med snittet exakt längs nollinjen. extra = {namn: värden per punkt}."""
    V = [*v]; X = {k: [*x] for k, x in extra.items()}; O = []; E_ = {}
    def cut(i, j):
        k = (min(i, j), max(i, j))
        if k not in E_: t = sd[k[0]] / (sd[k[0]] - sd[k[1]]); E_[k] = len(V); V.append(v[k[0]] + (v[k[1]] - v[k[0]]) * t); [X[n].append(x[k[0]] + (x[k[1]] - x[k[0]]) * t) for n, x in extra.items()]
        return E_[k]
    for f in fixq(q):
        s = [sd[i] > 0 for i in f]
        if all(s): O.append((f + f[-1:])[:4]); continue
        if not any(s): continue
        P = []
        for n, i in enumerate(f):
            j = f[(n + 1) % len(f)]
            if s[n]: P.append(i)
            if s[n] != s[(n + 1) % len(f)]: P.append(cut(i, j))
        O += [[P[0], P[k], P[k + 1], P[k + 1]] for k in range(1, len(P) - 1)]
    O = np.array(O); u = np.unique(O); m = -np.ones(len(V), int); m[u] = np.arange(len(u)); return np.array(V)[u], m[O], {k: np.array(x)[u] for k, x in X.items()}


def oval(y, z, c, r, p=2.0):
    """Ungefärligt avstånd till en rundad ruta i ansiktet (y, z), positivt utanför. c mitt, r halva måtten, p = hur kantig."""
    d = (np.abs((y - c[0]) / r[0]) ** p + np.abs((z - c[1]) / r[1]) ** p) ** (1 / p); return (d - 1) * min(r)
HAL = dict(huva=[], oga=[((0, .1035), (.0530, .0185), 2.7)], ran=[((.0300, .1035), (.0200, .0150), 2.1), ((-.0300, .1035), (.0200, .0150), 2.1), ((0, .0415), (.0290, .0125), 2.3)], haka=[((0, .0680), (.0600, .0790), 2.4)])
TUB = lambda a: np.interp(np.degrees(np.abs((a + np.pi) % (2 * np.pi) - np.pi)), [0, 8, 22, 45, 70, 92, 115, 150, 180], [.0900, .0885, .0800, .0780, .0900, .1190, .1040, .0740, .0660])  # tubens överkant: näsrygg, kinder, över öronen, nacke
HEM = lambda a: np.interp(np.degrees(np.abs((a + np.pi) % (2 * np.pi) - np.pi)), [0, 35, 80, 110, 145, 180], [-.112, -.106, -.086, -.074, -.060, -.057])  # nederkanten: innanför kragen fram, kortare i nacken
def huva(kind):
    """Stickad huva runt hela huvudet. oga = en öppning, ran = rånarluva med tre hål, haka = nerdragen under hakan, tub = rör över näsa och mun, hal = hel (för mått)."""
    if kind in _S: return {k: (v.copy() if isinstance(v, np.ndarray) else v) for k, v in _S[kind].items()}
    if 'hf' not in _S:
        skalle(); B = _S['B']; tv, tq = sdf.mesh(body.torso, (-.20, -.20, 1.36), (.22, .20, 1.56), .006); Y = Yta([(B.flat, B.q), (tv - HEAD, tq)]); zs = np.linspace(-.124, .110, 53); K = Kupol(Y, zs, np.r_[np.linspace(4, 84, 19), 90], .110, cx=np.interp(zs, [-.09, .02], [-.020, -.004]), n=112, k=0); a = K.a; raw = K.R.copy(); raw[:53] = np.where(zs[:, None] < -.05, np.minimum(raw[:53], np.interp(zs, [-.12, -.085, -.07], [.092, .078, .074])[:, None]), raw[:53]); dl = raw.copy(); dl[1:-1] = np.maximum(raw[1:-1], np.maximum(raw[:-2], raw[2:])); dl = dl[:, :-1]; dl = np.maximum(dl, np.maximum(np.roll(dl, 1, 1), np.roll(dl, -1, 1)) - .002); raw = np.maximum(raw, even(np.c_[dl, dl[:, :1]], 4)); S = raw  # näsan får en mjuk övergång
        H = np.array([np.r_[spann(r[:-1], a[:-1]), 0] for r in S]); H[:, -1] = H[:, 0]; H = S + (H - S) * (.80 * (K.el < .5))[:, None]
        for j in range(K.n + 1):  # rakt mellan panna, näsa, haka och krage
            r = H[:53, j]; z = zs; up = np.array([max([r[i] + (r[k] - r[i]) * (z[m] - z[i]) / (z[k] - z[i]) for i in range(max(0, m - 14), m) for k in range(m + 1, min(53, m + 15))] + [r[m]]) for m in range(53)]); H[:53, j] = r + (up - r) * .62
        _S['hf'] = (K, S, np.maximum(even(H, 5), raw), raw)
    K, S, H, raw = _S['hf']; a = np.broadcast_to(K.a[None], S.shape); th = (a + np.pi) % (2 * np.pi) - np.pi; P = K.at(H - K.R); y, z = P[..., 1], P[..., 2]; fr = P[..., 0] > .0; e = np.degrees(K.el)[:, None]
    sd = np.full(S.shape, .1)
    for c, r, p in HAL.get(kind, []): sd = np.where(fr, np.minimum(sd, oval(y, z, c, r, p)), sd)
    near = smooth(.016, .001, sd); base = np.maximum(H + (S - H) * near, raw); wv = sdf.value_noise((P * [1, 1, .8]).reshape(-1, 3), 24, 12).reshape(S.shape); nk = smooth(.012, -.030, z); ears = np.exp(-((np.abs(th) - 1.62) / .20) ** 2 - ((z - .086) / .020) ** 2)
    fold = .0026 * nk * np.sin(z * 260 + 2.4 * wv + 1.1 * np.cos(th * 2)) + .0009 * np.sin(z * 120 + 4 * wv + 3 * np.abs(th)) * (1 - nk) * (1 - near) * smooth(60, 20, e); off = .0024 + .0014 * (1 - near) * smooth(70, 0, e) + .0028 * ears + fold + .0022 * nk + np.interp(e, [0, 25, 60, 90], [0, .0012, .0050, .0085]) + .0012 * np.sin(z * 95 + 3.2 * wv + 1.3 * np.cos(th)) * smooth(0, 30, e) * smooth(90, 70, e) + .0013 * np.sin(z * 210 - 5 * np.abs(th) + 4 * wv) * np.exp(-((np.abs(th) - 1.0) / .35) ** 2 - ((z - .02) / .03) ** 2)
    if kind == 'tub': off = off - .0002 + .0010 * np.sin(z * 170 + 3 * wv + 2 * np.cos(th * 2)) * smooth(.086, .06, z)
    P = K.O + K.D * (base + off)[..., None]; P[..., 0] -= .006 * smooth(20, 90, e); hk = smooth(-.050, -.030, tilt(P.reshape(-1, 3), HA, HC)[:, 2]).reshape(S.shape); tr = ((K.O + K.D * (np.minimum(raw, base) + np.minimum(off, .0014))[..., None] - P) * hk[..., None]).reshape(-1, 3); v = P.reshape(-1, 3); q = K.q; t_ = th.reshape(-1).copy(); t_[K.a.size - 1::K.a.size] = 0; j_ = np.tile(np.arange(K.n + 1), len(K.z)); t_ = np.where(j_ == K.n, 0., t_); hoj = np.where(np.arange(len(K.z)) < 53, K.z + .095, 0); L = K.L; top = L[53:] - L[52] + .110 + .095; hoj[53:] = top; h_ = np.repeat(hoj, K.n + 1); q = np.where(q % (K.n + 1) == K.n, q - K.n, q)  # sluten ring
    cut = sd.reshape(-1).copy(); hz = v[:, 2] - HEM(t_); cut = np.minimum(cut, hz)
    if kind == 'tub': cut = np.minimum(cut, np.where(np.repeat(np.arange(len(K.z)), K.n + 1) < 53, TUB(t_) - v[:, 2], -1))
    if kind == 'hal': cut = cut * 0 + 1
    v, q, X = klipp(v, q, cut, dict(th=t_, h=h_, s=np.where(P[..., 2] > .10, np.abs(P[..., 1]), np.where(np.abs(th) > 1.6, np.abs(P[..., 1]), .06)).reshape(-1) + .06 * smooth(.150, .143, P[..., 2]).reshape(-1) * (P[..., 0] > 0).reshape(-1), l=K.L.repeat(K.n + 1), x=tr[:, 0], y=tr[:, 1], z=tr[:, 2])); n = normals(v, q); T = Yta([(v, q)]); rims = []
    if kind != 'hal':
        for c, r, p in HAL.get(kind, []):  # stickad kant runt öppningen
            u = np.linspace(0, 2 * np.pi, 65 if r[0] < .04 else 97)[:-1]; cs, sn = np.cos(u), np.sin(u); yy = c[0] + r[0] * np.sign(cs) * np.abs(cs) ** (2 / p); zz = c[1] + r[1] * np.sign(sn) * np.abs(sn) ** (2 / p); L_ = np.r_[0, np.cumsum(np.hypot(np.diff(np.r_[yy, yy[0]]), np.diff(np.r_[zz, zz[0]])))]; g = np.linspace(0, L_[-1], len(u), endpoint=False); yy, zz = np.interp(g, L_, np.r_[yy, yy[0]]), np.interp(g, L_, np.r_[zz, zz[0]])
            a_ = np.arctan2(yy, .090); D = Yta([(P.reshape(-1, 3), K.q)]); x = D.out(np.stack([0 * yy, yy, zz], 1), np.tile([1., 0, 0], (len(yy), 1))); C = np.stack([x, yy, zz], 1)
            for _ in range(3 if kind != 'haka' else 5): C = .5 * C + .25 * (np.roll(C, 1, 0) + np.roll(C, -1, 0))
            C[:, 0] = np.where(np.abs(yy) < .046, np.maximum(C[:, 0], x + .0004), C[:, 0])
            rims.append((C, .0030 if kind != 'haka' else .0042, np.stack([np.ones(len(C)), .7 * np.sign(yy) * (np.abs(yy) > .03), 0 * yy], 1)))
        for f, r in ((HEM, .0030),) + (((TUB, .0022),) if kind == 'tub' else ()):
            zz = f(K.a[:-1]); C = np.array([[np.interp(zz[j], K.z[:53], P[:53, j, i]) for i in range(3)] for j in range(K.n)]); rims.append((C, r, un(C * [1, 1, 0] + [.01, 0, 0])))
    V, Q, TH, HH, RI, SO = [v], [q], [X['th']], [X['h']], [np.zeros(len(v))], [np.stack([np.minimum(X['s'], .03) if kind != 'tub' else 0 * X['s'] + .03, X['l']], 1)]; o = len(v); DV = [np.stack([X['x'], X['y'], X['z']], 1)]
    for C, r, up in rims:
        tv, tq = tube(C, r, 8, up=up, closed=True); V.append(tv); Q.append(tq + o); o += len(tv); TH.append(np.arctan2(tv[:, 1], tv[:, 0])); HH.append(tv[:, 2] + .095); DV.append(DV[0][np.argmin(((tv[:, None] - v[None]) ** 2).sum(-1), 1)]); RI.append(np.ones(len(tv))); SO.append(np.tile([.03, 0.], (len(tv), 1)))
    TH, HH, Q = np.concatenate(TH), np.concatenate(HH), np.concatenate(Q); _S[kind] = dict(v=np.concatenate(V), tryckt=np.concatenate(DV), q=Q, luv=varv(TH, HH, Q), rib=np.concatenate(RI), uv2=np.concatenate(SO), mat='buff'); return huva(kind)


def buff(up=False):
    if not up:
        rows = [(1.432, .112, .118, -.016), (1.445, .108, .110, -.015), (1.468, .097, .094, -.009), (1.492, .088, .083, .000), (1.512, .086, .080, .006), (1.524, .083, .077, .010), (1.526, .078, .072, .011), (1.505, .074, .069, .008)]
        v, q, uv = ring_rows(dense(rows, 4), 84); a = np.arctan2(v[:, 1], v[:, 0]); n = normals(v, q); d = .0052 * np.sin(v[:, 2] * 210 + 1.6 * np.sin(a * 2 + 1) + 2.2 * sdf.value_noise(v, 18, 3)) + .0030 * sdf.fbm(v, 30, 2, 8); v = v + n * d[:, None]; return dict(v=v, q=q, luv=varv(np.where(np.arange(len(v)) % 85 == 84, 0, (a + np.pi) % (2 * np.pi) - np.pi), v[:, 2] - 1.432 + .07, q), mat='buff')
    d = np.load(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'shots', 'blender', 'cloth', 'bandana.npz')); from head import spline
    m, k, f = 28, 96, 2; V = np.concatenate([d['v'], d['uv']], 1).astype(float).reshape(m, k, 5); u0 = V[..., 3].copy(); V = np.concatenate([V[:, -4:], V, V[:, :5]], 1); V = np.stack([spline(np.arange(k + 9), r, np.linspace(4, 4 + k, k * f + 1)[:-1], clamp=False) for r in V]); V = spline(np.arange(m), V.reshape(m, -1), np.linspace(0, m - 1, (m - 1) * f + 1), clamp=False).reshape(-1, k * f, 5); M = len(V); k *= f
    P_ = V[..., :3]; Tn = np.stack([np.roll(P_[..., i], -1, 1) - np.roll(P_[..., i], 1, 1) for i in range(3)], -1); O_ = un(np.stack([Tn[..., 1], -Tn[..., 0], 0 * Tn[..., 0]], -1)); ang = np.linspace(-np.pi, np.pi, k + 1)[:-1][None]; tt = np.linspace(0, 1, M)[:, None]; wob = sdf.value_noise((P_ * [1, 1, .6]).reshape(-1, 3), 26, 9).reshape(M, k); fr = smooth(1.75, .9, np.abs(ang)); amp = smooth(.03, .30, tt) * (.55 + .45 * smooth(1, .8, tt)); ph = 2 * np.pi * (tt * 2.7 + .50 * (ang - .10) ** 2 + .05 * ang) + .9 * wob; sw = (.5 + .5 * np.cos(ph + .55 * np.sin(ph))) ** 1.5 - .3; pl = np.sin(ang * 13 + 4 * wob + 1.2 * tt); V[..., :3] = P_ + O_ * (amp * (.0062 * sw * fr * (.75 + .5 * wob) + .0022 * pl * (.15 + .85 * (1 - fr)) + .0025 * (wob - .4)))[..., None]; V[..., 2] -= .006 * fr * amp * np.sin(ph * .5) ** 2
    I = np.arange(M * k).reshape(M, k); J = np.roll(I, -1, 1); q = np.stack([I[1:], J[1:], J[:-1], I[:-1]], -1).reshape(-1, 4); v = V[..., :3].reshape(-1, 3); th = np.linspace(-np.pi, np.pi, k + 1)[:-1]; uv = np.stack([np.tile(th * .095, M), np.repeat(np.linspace(.17, 0, M), k)], 1); e = np.repeat(np.arange(M), k); v, q, src = hemmed(v, q, t=.0014, depth=.008)
    return dict(v=v + HEAD, q=q, uv=uv[src], luv=varv(uv[src, 0] / .095, uv[src, 1] + .0155, q), uv2=np.stack([np.minimum(e, M - 1 - e)[src] * .0031 - .0085, uv[src, 0]], 1), mat='buff')


# ---------------------------------------------------------------- händer och fötter
def glove(mitt=False):
    """Vänster handske: läderhand, tygrygg, sömmar och krage."""
    g = .0052 if not mitt else .0075; f = lambda p: body.hand(p, grow=g, mitt=mitt)
    v, q = sdf.mesh(f, (-.075, -.028, -.05), (.10, .235, .13), .0030 if not mitt else .0034); k = v[:, 1] > -.020; m = -np.ones(len(v), int); m[k] = np.arange(k.sum()); q = m[q]; q = q[(q >= 0).all(1)]; v = v[k]
    n = normals(v, q); wr = smooth(.030, .010, v[:, 1]) * smooth(-.012, .004, v[:, 1]); v = v - n * (wr * .0035)[:, None]; crease = np.zeros(len(v))
    for y in (.098, .131, .160): crease += np.exp(-((v[:, 1] + v[:, 2] * .3 - y) / .0030) ** 2) * (v[:, 0] < .042)
    v = v + n * (.0010 * sdf.fbm(v, 90, 2, 4) - .0012 * crease * (n[:, 2] > -.3))[:, None]; P = [dict(v=v, q=q, uv=np.stack([v[:, 0] + .1, v[:, 1]], 1), mat='glove', palm=smooth(-.15, .25, n[:, 2]))]
    rows = [(-.050, .0370, .0330, 0), (-.046, .0400, .0355, 0), (-.030, .0395, .0350, 0), (-.012, .0370, .0320, 0), (.006, .0355, .0270, 0), (.012, .0335, .0245, 0)]; cv, cq, cuv = ring_rows(dense(rows, 3), 48); n = normals(cv, cq); cv = cv + n * (.0012 * np.sin(cv[:, 2] * 420) * smooth(.0, -.02, cv[:, 2]))[:, None]; cv = cv[:, [0, 2, 1]] * [1, -1 * -1, 1]; P.append(dict(v=cv, q=cq[:, ::-1], uv=cuv, mat='glove_cuff'))
    v, q = sdf.mesh(lambda p: sdf.boxd(p, (.0, .0, -.0305), (.017, .0085, .0022), .002), (-.022, -.012, -.036), (.022, .012, -.026), .0018); P.append(dict(v=v, q=q, uv=v[:, :2] + .05, mat='glove_cuff')); return P


def boot():
    """Vänster boot i fotens rum: x = sida, y = framåt, z upp. Marken vid z = TOP - ankelhöjd."""
    z0 = TOP - .145; P = []
    def shell(p):
        q = f32(p); d = sdf.boxd(q, (0, .045, z0 + .048), (.049, .140, .036), .034); d = sdf.smin(d, sdf.ell(q, (0, .125, z0 + .046), (.050, .066, .042)), .02); d = sdf.smin(d, sdf.cap(q, (0, .055, z0 + .080), (0, .0, z0 + .150), .046, .054), .05); d = sdf.smin(d, sdf.cap(q, (0, -.012, z0 + .09), (0, -.026, z0 + .30), .056, .062), .04)
        d = np.maximum(d, q[:, 2] - (z0 + .285 - .25 * (q[:, 1] + .03))); return np.maximum(d, z0 + .020 - q[:, 2])
    v, q = sdf.mesh(shell, (-.09, -.12, z0), (.09, .21, z0 + .34), .0052); n = normals(v, q); se = np.exp(-((np.abs(v[:, 0]) - .026 - .06 * np.maximum(v[:, 1] - .02, 0)) / .0030) ** 2) * (n[:, 1] + n[:, 2] > .2) * smooth(z0 + .05, z0 + .07, v[:, 2]); toe = np.exp(-((v[:, 1] - .125) / .0030) ** 2) * (v[:, 2] < z0 + .10); hl = np.exp(-((v[:, 1] + .045 - .25 * (v[:, 2] - z0 - .1)) / .003) ** 2) * (v[:, 2] < z0 + .2)
    P.append(dict(v=v - n * (.0020 * np.maximum(np.maximum(se, toe), hl))[:, None] + n * (.0006 * sdf.fbm(v, 60, 2, 2))[:, None], q=q, uv=np.stack([v[:, 1], v[:, 2]], 1), mat='boot'))
    v, q = sdf.mesh(lambda p: np.maximum(sdf.boxd(p, (0, .045, z0 + .014), (.0500, .1435, .014), .012), -(np.minimum(np.abs(((p[:, 1] + .2) % .022) - .011) - .003, .02 * 0 + .1)) * (p[:, 2] < z0 + .007) - 1 * (p[:, 2] >= z0 + .007)), (-.07, -.12, z0 - .006), (.07, .21, z0 + .034), .0050); P.append(dict(v=v, q=q, uv=np.stack([v[:, 1], v[:, 2]], 1), mat='sole'))
    T = surf_tree(P[0]['v'], P[0]['q'])
    from mathutils import Vector
    S = lambda x, y, z: np.array(T.ray_cast(Vector((x, y + .10, z + .10)), Vector((0, -.707, -.707)))[0] or (x, y, z))
    for i in range(7):
        y = .098 - i * .0165; z = z0 + .105 + i * .024
        for sg in (1, -1): p = np.array([S(x, y, z + dz) for x, dz in ((-.024 * sg, 0), (-.010 * sg, .008), (.006 * sg, .016), (.023 * sg, .022))]) + [0, .003, .0025]; P.append(dict(zip('vq', tube(p, .0023, 6, up=(0, 1, 1))), mat='lace')); P[-1]['uv'] = np.zeros((len(P[-1]['v']), 2))
    return P
