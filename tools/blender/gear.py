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
    a = np.arange(n + 1) / n * 2 * np.pi; V = np.concatenate([np.stack([r[3] + r[1] * np.cos(a), r[2] * np.sin(a), np.full(n + 1, r[0])], 1) for r in rows]); m = len(rows); i, j = np.meshgrid(np.arange(m - 1), np.arange(n), indexing='ij'); q = np.stack([i * (n + 1) + j, i * (n + 1) + j + 1, (i + 1) * (n + 1) + j + 1, (i + 1) * (n + 1) + j], -1).reshape(-1, 4); rr = np.array(rows); L = np.concatenate([[0], np.cumsum(np.hypot(np.diff(rr[:, 0]), np.diff(rr[:, 1])))]); uv = np.stack([np.tile(a / (2 * np.pi) * .58, m), np.repeat(L, n + 1)], 1); return V, q, uv


def dense(rows, k=4):
    r = np.array(rows, float); t = np.arange(len(r)); u = np.linspace(0, len(r) - 1, (len(r) - 1) * k + 1); from head import spline
    return spline(t, r, u, clamp=False)


def beanie(slouch=0.0):
    f = lambda z, a, b, x: (z, a, b, x); top = [f(-.030, .1045, .0900, 0), f(.010, .1065, .0915, -.001), f(.040, .1030, .0880, -.004), f(.066, .0880 + slouch * .3, .0760 + slouch * .2, -.012 - slouch * .5), f(.084 + slouch * .3, .0600 + slouch * .4, .0530 + slouch * .3, -.018 - slouch), f(.093 + slouch * .5, .030, .027, -.022 - slouch * 1.6), f(.0955 + slouch * .55, .002, .002, -.024 - slouch * 1.8)]
    v, q, uv = ring_rows(dense(top, 5)); a = np.arctan2(v[:, 1], v[:, 0]); n = normals(v, q); v = v + n * (.0016 * np.sin(v[:, 2] * 130 + 2.5 * sdf.value_noise(v, 30, 3)) * smooth(.005, .03, v[:, 2]) + .0022 * sdf.fbm(v, 26, 2, 5) * smooth(.0, .03, v[:, 2]))[:, None]
    cu = [f(-.030, .1085, .0940, 0), f(-.034, .1115, .0970, 0), f(-.0335, .1145, .1000, 0), f(-.026, .1160, .1015, 0), f(.006, .1168, .1022, 0), f(.0135, .1155, .1010, 0), f(.0155, .1125, .0980, 0), f(.0120, .1080, .0935, 0)]; cv, cq, cuv = ring_rows(cu); cq = cq[:, ::1]
    s = [f(-.030, .1045, .0900, 0), f(-.028, .1005, .0865, 0), f(-.005, .0990, .0850, 0)]; sv, sq, suv = ring_rows(s); sq = sq[:, ::-1]
    V = np.concatenate([v, cv, sv]); Q = np.concatenate([q, cq + len(v), sq + len(v) + len(cv)]); return dict(v=untilt(V, HA, HC), q=Q, uv=np.concatenate([uv, cuv + [0, .3], suv + [0, .4]]), rib=np.ones(len(V)), mat='beanie')


def cap(back=False):
    f = lambda z, a, b, x: (z, a, b, x); top = [f(-.018, .1030, .0885, 0), f(.010, .1045, .0900, 0), f(.040, .1025, .0880, -.001), f(.066, .0880, .0760, -.003), f(.086, .0600, .0530, -.004), f(.0955, .0250, .0230, -.004), f(.0970, .001, .001, -.004)]; v, q, uv = ring_rows(dense(top, 5)); a = np.arctan2(v[:, 1], v[:, 0]); sg = -1 if back else 1
    seam = np.abs((a / (np.pi / 3) + .5) % 1 - .5); v = v - normals(v, q) * (.0011 * np.exp(-(seam / .018) ** 2) * smooth(-.010, .0, v[:, 2]))[:, None]; P = [dict(v=v, q=q, uv=uv, mat='cap')]
    s = [f(-.018, .1030, .0885, 0), f(-.019, .0995, .0850, 0), f(.010, .0990, .0845, 0)]; sv, sq, suv = ring_rows(s); P.append(dict(v=sv, q=sq[:, ::-1], uv=suv, mat='cap'))
    n, m = 34, 10; t = np.radians(np.linspace(-62, 62, n)); R = []
    for lay in (0, 1):  # skärm med tjocklek
        for j in range(m):
            k = j / (m - 1); ex = .078 * np.cos(t * .90) ** .62 * k; x = .1000 * np.cos(t) + ex * (1 - .06 * np.sin(t) ** 2); y = .0860 * np.sin(t) * (1 + .10 * k * np.cos(t)); z = -.0165 - .020 * k - 1.9 * y ** 2 * k + (.0030 if lay else 0) * (1 - k ** 8); R.append(np.stack([x, y, z], 1))
    R = np.concatenate(R); I = np.arange(2 * m * n).reshape(2, m, n); q = [np.stack([I[1, :-1, :-1], I[1, 1:, :-1], I[1, 1:, 1:], I[1, :-1, 1:]], -1).reshape(-1, 4), np.stack([I[0, :-1, :-1], I[0, :-1, 1:], I[0, 1:, 1:], I[0, 1:, :-1]], -1).reshape(-1, 4), np.stack([I[0, -1, :-1], I[0, -1, 1:], I[1, -1, 1:], I[1, -1, :-1]], -1)]; P.append(dict(v=R, q=np.concatenate(q), uv=np.stack([R[:, 1] + .3, R[:, 0] + .4], 1), mat='cap'))
    bv, bq = sdf.mesh(lambda p: sdf.ell(p, (-.004, 0, .0975), (.0075, .0075, .0040)), (-.015, -.012, .09), (.008, .012, .105), .0016); P.append(dict(v=bv, q=bq, uv=bv[:, :2] + .2, mat='cap'))
    for p in P: p['v'] = untilt(p['v'] * [sg, 1, 1] if back else p['v'], HA if not back else HA * .7, HC); p['q'] = p['q'][:, ::-1] if back else p['q']
    return P


def strip(P, N, w, t, up=(0, 0, 1), m=7):
    """Platt band med rundade kanter längs punkterna P med utåtriktning N. w = bredd, t = tjocklek (per punkt)."""
    P, N = np.asarray(P, float), un(np.asarray(N, float)); k = len(P); w, t = np.broadcast_to(w, k), np.broadcast_to(t, k); up = np.broadcast_to(np.asarray(up, float), P.shape); x = np.linspace(-1, 1, m); e = np.sqrt(np.clip(1 - np.abs(x) ** 8, .10, 1))
    prof = [(a, .5 * b) for a, b in zip(x, e)] + [(a, -.5 * b) for a, b in zip(x[::-1], e[::-1])]; r = len(prof); V = np.stack([P + up * (w * .5 * a)[:, None] + N * (t * b)[:, None] for a, b in prof], 1); L = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))])
    I = np.arange(k * r).reshape(k, r); J = np.roll(I, -1, 1); q = np.stack([I[:-1], J[:-1], J[1:], I[1:]], -1).reshape(-1, 4); caps = [[I[g, i], I[g, i + 1], I[g, r - 2 - i], I[g, r - 1 - i]] for g in (0, k - 1) for i in range(m - 1)]
    q = np.concatenate([q, [c[::-1] if n >= m - 1 else c for n, c in enumerate(caps)]]); V = V.reshape(-1, 3); T = un(np.gradient(P, axis=0))
    if np.dot(np.cross(up[0], N[0]), T[0]) < 0: q = q[:, ::-1]
    return V, q, np.stack([np.repeat(L, r), np.tile([a for a, _ in prof], k) * np.repeat(w, r) * .5], 1)


def goggles(up=False, hat=False):
    """Skidglasögon: stor välvd lins i tunn båge, ram med luftspalter, skum i två lager, armar och brett band."""
    P = []; RX, RY = .1210, .0880; CZ = .1050; A_ = np.radians(61); M = 132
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
    out = .0235 if hat else .004  # bandet ligger utanpå mössan
    def way(a): a_ = np.minimum(a, 2 * np.pi - a); k = smooth(np.radians(58), np.radians(100), a_); rx = RX - .010 + ((.1015 + out) - (RX - .010)) * k; ry = RY - .0035 + ((.0935 + .0065 * (out > .01) + .0015) - (RY - .0035)) * k; e = .010 * smooth(np.radians(100), np.radians(180), a_); return np.stack([-.006 + rx * np.cos(a), ry * np.sin(a), CZ + e], -1), un(np.stack([np.cos(a) / rx, np.sin(a) / ry, 0 * a], -1))
    for sg in (1, -1):
        a = np.radians(np.linspace(53, 97, 22)); a = a if sg > 0 else 2 * np.pi - a; p, nn = way(a); f = np.linspace(0, 1, 22); w = .047 + (.041 - .047) * smooth(.15, .75, f); v, q, uv = strip(p + nn * .0006, nn, w, .0075 - .0025 * f); P.append(dict(v=v, q=q, uv=uv, mat='frame'))
        a = np.radians(np.linspace(93, 96.5, 5)); a = a if sg > 0 else 2 * np.pi - a; p, nn = way(a); v, q, uv = strip(p + nn * .0022, nn, .047, .0062); P.append(dict(v=v, q=q, uv=uv, mat='frame'))
        a = np.radians(np.linspace(150, 156, 6)); a = a if sg > 0 else 2 * np.pi - a; p, nn = way(a); v, q, uv = strip(p + nn * .0014, nn, .046, .0060); P.append(dict(v=v, q=q, uv=uv, mat='frame'))  # spänne
    a = np.linspace(np.radians(96), np.radians(264), 90); p, nn = way(a); v, q, uv = strip(p, nn, .040, .0024, m=9); P.append(dict(v=v, q=q, uv=uv, mat='strap'))
    a = np.radians(np.linspace(156, 171, 12)); p, nn = way(a); v, q, uv = strip(p + nn * .0024, nn, .0385, .0022); P.append(dict(v=v, q=q, uv=uv + [0, .2], mat='strap'))  # lös ände
    if hat:
        for p in P: p['v'] = (p['v'] - [0, 0, CZ]) * [1, 1.03, 1.0] + [.0165, 0, CZ - .004]
    if up:  # uppe på mössan
        for p in P: v = p['v'] * [1.03, 1.05, .96]; p['v'] = untilt(v - [-.006, 0, CZ * .96], 25, (-.004, 0, .157))
    return P


def strap_press(v, up):
    """Trycker in hår under glasögonbandet. v i huvudets rum."""
    c = np.array([-.006, 0, .1050]); w = np.array(v, float)
    if up: w = untilt(w - np.array([-.004, 0, .157]), -25, (0, 0, 0)) / [1.03, 1.05, .96] + c * [1, 1, 1]
    d = w - c; a = np.arctan2(d[:, 1], d[:, 0]); a_ = np.abs(a); k = smooth(np.radians(58), np.radians(100), a_); rx = .111 + (.1055 - .111) * k; ry = .0845 + (.0990 - .0845) * k; e = .010 * smooth(np.radians(100), np.radians(180), a_)
    R = 1 / np.sqrt((np.cos(a) / rx) ** 2 + (np.sin(a) / ry) ** 2) - .0035; r = np.hypot(d[:, 0], d[:, 1]); t = smooth(.040, .0235, np.abs(d[:, 2] - e)) * smooth(np.radians(45), np.radians(62), a_); f = np.where(r > R, 1 + (R / np.maximum(r, 1e-6) - 1) * t, 1); w[:, :2] = c[:2] + d[:, :2] * f[:, None]
    if up: w = untilt((w - c) * [1.03, 1.05, .96], 25, (-.004, 0, .157))
    return w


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


def buff(up=False):
    if not up:
        rows = [(1.432, .112, .118, -.016), (1.445, .108, .110, -.015), (1.468, .097, .094, -.009), (1.492, .088, .083, .000), (1.512, .086, .080, .006), (1.524, .083, .077, .010), (1.526, .078, .072, .011), (1.505, .074, .069, .008)]
        v, q, uv = ring_rows(dense(rows, 4), 84); a = np.arctan2(v[:, 1], v[:, 0]); n = normals(v, q); d = .0052 * np.sin(v[:, 2] * 210 + 1.6 * np.sin(a * 2 + 1) + 2.2 * sdf.value_noise(v, 18, 3)) + .0030 * sdf.fbm(v, 30, 2, 8); return dict(v=v + n * d[:, None], q=q, uv=uv, mat='buff')
    d = np.load(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'shots', 'blender', 'cloth', 'bandana.npz')); from head import spline
    m, k, f = 28, 96, 2; V = np.concatenate([d['v'], d['uv']], 1).astype(float).reshape(m, k, 5); u0 = V[..., 3].copy(); V = np.concatenate([V[:, -4:], V, V[:, :5]], 1); V = np.stack([spline(np.arange(k + 9), r, np.linspace(4, 4 + k, k * f + 1)[:-1], clamp=False) for r in V]); V = spline(np.arange(m), V.reshape(m, -1), np.linspace(0, m - 1, (m - 1) * f + 1), clamp=False).reshape(-1, k * f, 5); M = len(V); k *= f
    P_ = V[..., :3]; Tn = np.stack([np.roll(P_[..., i], -1, 1) - np.roll(P_[..., i], 1, 1) for i in range(3)], -1); O_ = un(np.stack([Tn[..., 1], -Tn[..., 0], 0 * Tn[..., 0]], -1)); ang = np.linspace(-np.pi, np.pi, k + 1)[:-1][None]; tt = np.linspace(0, 1, M)[:, None]; wob = sdf.value_noise((P_ * [1, 1, .6]).reshape(-1, 3), 26, 9).reshape(M, k); fr = smooth(1.75, .9, np.abs(ang)); amp = smooth(.03, .30, tt) * (.55 + .45 * smooth(1, .8, tt)); ph = 2 * np.pi * (tt * 2.7 + .50 * (ang - .10) ** 2 + .05 * ang) + .9 * wob; sw = (.5 + .5 * np.cos(ph + .55 * np.sin(ph))) ** 1.5 - .3; pl = np.sin(ang * 13 + 4 * wob + 1.2 * tt); V[..., :3] = P_ + O_ * (amp * (.0062 * sw * fr * (.75 + .5 * wob) + .0022 * pl * (.15 + .85 * (1 - fr)) + .0025 * (wob - .4)))[..., None]; V[..., 2] -= .006 * fr * amp * np.sin(ph * .5) ** 2
    I = np.arange(M * k).reshape(M, k); J = np.roll(I, -1, 1); q = np.stack([I[1:], J[1:], J[:-1], I[:-1]], -1).reshape(-1, 4); v = V[..., :3].reshape(-1, 3); th = np.linspace(-np.pi, np.pi, k + 1)[:-1]; uv = np.stack([np.tile(th * .095, M), np.repeat(np.linspace(.17, 0, M), k)], 1); e = np.repeat(np.arange(M), k); v, q, src = hemmed(v, q, t=.0014, depth=.008)
    return dict(v=v + HEAD, q=q, uv=uv[src], uv2=np.stack([np.minimum(e, M - 1 - e)[src] * .0031 - .0085, uv[src, 0]], 1), mat='buff')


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
