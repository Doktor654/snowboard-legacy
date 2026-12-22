"""Modellering med avståndsfält: former smälts ihop mjukt och görs om till nät (surface nets, numpy)."""
import numpy as np


def _p(v): return np.asarray(v, dtype=np.float32)


def ell(p, c, r, rot=None):
    q = p - _p(c)
    if rot is not None: q = q @ np.asarray(rot, dtype=np.float32)  # rot: kolumner = axlar
    r = _p(r); k0 = np.linalg.norm(q / r, axis=1); k1 = np.linalg.norm(q / (r * r), axis=1)
    return np.where(k1 > 1e-6, k0 * (k0 - 1) / np.maximum(k1, 1e-6), -r.min())


def ball(p, c, r): return np.linalg.norm(p - _p(c), axis=1) - r


def cap(p, a, b, ra, rb=None):
    a = _p(a); b = _p(b); rb = ra if rb is None else rb
    ab = b - a; t = np.clip(((p - a) @ ab) / (ab @ ab), 0, 1)
    return np.linalg.norm(p - a - t[:, None] * ab, axis=1) - (ra + (rb - ra) * t)


def chain(p, pts, rs, k=.01):
    d = None
    for i in range(len(pts) - 1):
        e = cap(p, pts[i], pts[i + 1], rs[i], rs[i + 1]); d = e if d is None else smin(d, e, k)
    return d


def boxd(p, c, h, r=0.0, rot=None):
    q = p - _p(c)
    if rot is not None: q = q @ np.asarray(rot, dtype=np.float32)
    q = np.abs(q) - _p(h) + r
    return np.linalg.norm(np.maximum(q, 0), axis=1) + np.minimum(q.max(axis=1), 0) - r


def smin(a, b, k):
    if k <= 0: return np.minimum(a, b)
    h = np.maximum(k - np.abs(a - b), 0) / k
    return np.minimum(a, b) - h * h * h * k / 6


def smax(a, b, k): return -smin(-a, -b, k)
def sub(a, b, k): return smax(a, -b, k)


def mesh(f, lo, hi, h, chunk=400000):
    """Naiva surface nets -> (verts, quads). f: (N,3) -> avstånd."""
    lo = np.asarray(lo, float); n = np.ceil((np.asarray(hi, float) - lo) / h).astype(int) + 1
    ax = [lo[i] + h * np.arange(n[i]) for i in range(3)]
    g = np.stack(np.meshgrid(*ax, indexing='ij'), -1).reshape(-1, 3).astype(np.float32)
    d = np.concatenate([f(g[i:i + chunk]) for i in range(0, len(g), chunk)]).reshape(n)
    s = d < 0; m = n - 1
    acc = np.zeros((*m, 3)); cnt = np.zeros(m, int)
    cs = [(i, j, k) for i in (0, 1) for j in (0, 1) for k in (0, 1)]
    sl = lambda o: tuple(slice(o[a], o[a] + m[a]) for a in range(3))
    for a in cs:
        for ax_ in range(3):
            if a[ax_]: continue
            b = list(a); b[ax_] = 1; da = d[sl(a)]; db = d[sl(b)]; x = (da < 0) != (db < 0)
            t = np.where(x, da / np.where(x, da - db, 1), 0)
            for q in range(3): acc[..., q] += np.where(x, a[q] + (t if q == ax_ else 0), 0)
            cnt += x
    on = cnt > 0; idx = -np.ones(m, int); idx[on] = np.arange(on.sum())
    base = np.stack(np.nonzero(on), -1); v = lo + h * (base + acc[on] / cnt[on][:, None])
    quads = []
    for ax_ in range(3):
        u, w = (ax_ + 1) % 3, (ax_ + 2) % 3
        a = [slice(None)] * 3; b = [slice(None)] * 3
        a[ax_] = slice(0, m[ax_]); b[ax_] = slice(1, m[ax_] + 1)
        for q in (u, w): a[q] = slice(1, m[q]); b[q] = slice(1, m[q])
        sa = s[tuple(a)]; x = sa != s[tuple(b)]; c = np.stack(np.nonzero(x), -1); inside = sa[x]
        c[:, u] += 1; c[:, w] += 1
        def at(du, dw):
            e = c.copy(); e[:, u] -= du; e[:, w] -= dw; return idx[e[:, 0], e[:, 1], e[:, 2]]
        f4 = np.stack([at(1, 1), at(0, 1), at(0, 0), at(1, 0)], -1); f4[~inside] = f4[~inside][:, ::-1]; quads.append(f4)
    return v, np.concatenate(quads)


def grad(f, p, e=.0006):
    p = np.asarray(p, np.float32); g = np.stack([f(p + np.eye(3, dtype=np.float32)[i] * e) - f(p - np.eye(3, dtype=np.float32)[i] * e) for i in range(3)], -1)
    return g / np.maximum(np.linalg.norm(g, axis=1, keepdims=True), 1e-9)


def project(f, p, n=4):
    p = np.asarray(p, np.float32).copy()
    for _ in range(n): p -= grad(f, p) * f(p)[:, None]
    return p


def value_noise(p, freq, seed=0):
    q = np.asarray(p) * freq + 100.0; i = np.floor(q).astype(np.int64); f = q - i; f = f * f * (3 - 2 * f)
    def h(o):
        a = (i[:, 0] + o[0]) * 374761393 + (i[:, 1] + o[1]) * 668265263 + (i[:, 2] + o[2]) * 2147483647 + seed * 144665
        a = (a ^ (a >> 13)) * 1274126177; return ((a ^ (a >> 16)) & 0xffff) / 32767.5 - 1
    r = 0
    for x in (0, 1):
        for y in (0, 1):
            for z in (0, 1): r = r + h((x, y, z)) * np.where(x, f[:, 0], 1 - f[:, 0]) * np.where(y, f[:, 1], 1 - f[:, 1]) * np.where(z, f[:, 2], 1 - f[:, 2])
    return r


def fbm(p, freq, oct=3, seed=0): return sum(value_noise(p, freq * 2 ** i, seed + i) * .5 ** i for i in range(oct))
