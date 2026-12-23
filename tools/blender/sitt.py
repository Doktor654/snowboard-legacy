"""Fållar som lägger sig utanpå låren: tre former per tröja och jacka som spelet drar på när höften böjs: sitt_L och sitt_R trycker ut fållen, djup lyfter framkanten.
Räknas fram ur riktiga poser: plagget ställs i posen, det som hamnat inne i byxan trycks ut och jämnas till, och formerna anpassas till alla poser på en gång.
Nya poser: sh tools/shot.sh klipp:matriser och sedan python tools/blender/sitt.py (väljer 44 olika -> poser.json)."""
import os, json, hashlib
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.abspath(os.path.join(HERE, '..', '..'))
G2B = np.array([[1., 0, 0], [0, 0, -1], [0, 1, 0]])  # spelets axlar -> Blenders
smooth = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))


def mats(d):
    """{ben: (3x3, läge)} i Blenders rum, från vila till pose."""
    return {k: (G2B @ np.array(m[:9]).reshape(3, 3).T @ G2B.T, G2B @ np.array(m[9:])) for k, m in d.items()}


def flex(M, s, u0, a=.30, b=1.80):
    """Hur mycket höften är böjd, 0-1. Samma formler som i rider_visual.gd (_commit)."""
    return smooth(a, b, np.arccos(np.clip((M['hips'][0].T @ M['thigh.' + s][0] @ u0) @ u0, -1, 1)))


def djup(M, s, u0): return flex(M, s, u0, 1.40, 1.95)


def solve(name, v, q, W, inner, sleeve, u0, margin=.010):
    """v, q, W = tyget och dess vikter. inner = lista av (v, q, W) att ligga utanpå. -> {'sitt_L': förskjutning, 'sitt_R': ...}"""
    from mathutils import Vector
    from mathutils.bvhtree import BVHTree
    from garments import edges
    if os.environ.get('UTAN_SITT'): return {}  # snabb provbygge när bara byxorna ändras
    if os.environ.get('BARA') and name not in os.environ['BARA'].split(','): return {}  # räkna formerna för några plagg i taget, i flera processer, innan det riktiga bygget
    raw = open(os.path.join(HERE, 'poser.json')).read(); h = hashlib.md5(raw.encode() + open(os.path.abspath(__file__), 'rb').read())
    for a in [v] + [x[0] for x in inner]: h.update(np.round(a, 5).tobytes())
    for w in [W] + [x[2] for x in inner]:
        for k in sorted(w): h.update(k.encode() + np.round(w[k], 4).astype(np.float32).tobytes())
    f = os.path.join(ROOT, 'shots', 'blender', 'cloth', f'sitt_{name}_{h.hexdigest()[:10]}.npz')
    if os.path.exists(f): z = np.load(f); return {k: z[k] for k in z.files}
    P = [mats(d) for d in json.loads(raw).values()]; e = edges(q); g = np.maximum(np.bincount(e.ravel(), minlength=len(v)), 1)[:, None]; lim = smooth(1.12, 1.00, v[:, 2]) * (1 - sleeve); ix = np.nonzero(lim > .02)[0]
    def skin(p, w, M):
        L = np.zeros((len(p), 3, 3)); t = np.zeros((len(p), 3))
        for k, x in w.items():
            if x.any(): L += x[:, None, None] * M[k][0]; t += x[:, None] * M[k][1]
        return np.einsum('nij,nj->ni', L, p) + t, L
    def lap(D, n):
        for _ in range(n): s = np.zeros_like(D); np.add.at(s, e[:, 0], D[e[:, 1]]); np.add.at(s, e[:, 1], D[e[:, 0]]); D = D + .5 * (s / g - D)
        return D
    # framkanten åker upp mot magen i djupa grabbar, annars kläms den in mellan låret och magen och sticker ut under grenen
    lo = v[:, 2].min(); up = np.zeros_like(v); up[:, 2] = min(max(0., 1.045 - lo), .22) * smooth(1.24, lo, v[:, 2]) * smooth(-.12, .06, v[:, 0]) * lim
    Dp = []; C = []; before = after = 0
    for M in P:
        T = [BVHTree.FromPolygons(skin(a, w, M)[0].tolist(), [[i for j, i in enumerate(r) if i not in r[:j]] for r in np.asarray(b).tolist()]) for a, b, w in inner]
        x0, L = skin(v, W, M); U, _, Vt = np.linalg.svd(L[ix]); R = U @ Vt; c = [flex(M, s, u0 * [1, sg, 1]) for s, sg in (('L', 1), ('R', -1))]; D0 = up * max([djup(M, s, u0 * [1, sg, 1]) for s, sg in (('L', 1), ('R', -1))]); D = np.zeros_like(v)
        for it in range(9):
            x = x0[ix] + np.einsum('nij,nj->ni', L[ix], (D0 + D)[ix]); pu = np.zeros((len(ix), 3)); n_in = 0
            for tr in T:
                for i, p in enumerate(x):
                    hit, n, _, dist = tr.find_nearest(Vector(p), .12)
                    if hit is None: continue
                    s = (p - np.array(hit)) @ np.array(n)
                    if s < margin and dist < .10:
                        o = np.array(n) * (margin - s)
                        if np.abs(o).sum() > np.abs(pu[i]).sum(): pu[i] = o
                        n_in += s < 0
            if it == 0: before += n_in
            if it == 8: after += n_in; break
            D[ix] += np.einsum('nji,nj->ni', R, np.clip(pu, -.05, .05)) * 1.15; D = lap(D, max(14 - 2 * it, 6)) * lim[:, None]
        Dp.append(D); C.append(c)
    Dp = np.array(Dp); C = np.array(C); o = {}; lam = np.stack([.10 + 6 * smooth(.0, .16, -v[:, 1] * sg) for sg in (1, -1)], 1); A = np.einsum('pi,pj->ij', C, C)[None] + lam[:, :, None] * np.eye(2); B = np.einsum('pi,pnk->nik', C, Dp); S = np.linalg.solve(A, B) * 1.15
    S = np.stack([lap(S[:, i], 16) * lim[:, None] for i in (0, 1)]); res = np.abs(np.einsum('pi,ink->pnk', C, S) - Dp).max(-1).mean() * 1000
    print(f'  sitt {name}: inne i byxan {before} -> {after} punkter, formerna missar {res:.1f} mm i snitt, störst {np.abs(S).max() * 1000:.0f} mm', flush=True)
    o = dict(sitt_L=S[0], sitt_R=S[1], djup=up); np.savez(f, **o); return o


if __name__ == '__main__':
    D = json.load(open(os.path.join(ROOT, 'shots', 'blender', 'poser_alla.json'))); K = list(D); H = np.array([np.array(D[k]['hips'][:9]).reshape(3, 3) for k in K])
    X = np.array([np.concatenate([(np.array(D[k][b][:9]).reshape(3, 3) @ H[i].T).ravel() * w for b, w in (('thigh.L', 1.), ('thigh.R', 1.), ('spine', 1.), ('chest', .6))]) for i, k in enumerate(K)]); pick = [0]; d = np.linalg.norm(X - X[0], axis=1)
    while len(pick) < 44: i = int(d.argmax()); pick.append(i); d = np.minimum(d, np.linalg.norm(X - X[i], axis=1))
    json.dump({K[i]: {b: D[K[i]][b] for b in ('hips', 'spine', 'chest', 'neck', 'head', 'shoulder.L', 'shoulder.R', 'uarm.L', 'uarm.R', 'farm.L', 'farm.R', 'twist.L', 'twist.R', 'hand.L', 'hand.R', 'thumb.L', 'thumb.R', 'fing.L', 'fing.R', 'fing2.L', 'fing2.R', 'thigh.L', 'thigh.R', 'shin.L', 'shin.R', 'foot.L', 'foot.R')} for i in sorted(pick)}, open(os.path.join(HERE, 'poser.json'), 'w'), separators=(',', ':')); print(len(pick), 'poser, största avstånd kvar', d.max().round(2), [K[i] for i in pick])
