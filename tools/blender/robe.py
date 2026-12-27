"""Badrock och björnfitta. Ligger i en egen fil med samma skelett som rider.glb, plus egna ben för rockens skört och skärpets ändar.
Kör: blender -b -P tools/blender/robe.py  -> assets/models/robe.glb   (läser tyget i shots/blender/cloth, se garments.py)
Skörtet: nio kedjor runt höften med två ben var, kjol_<n>_<0|1>. Spelet flyttar dem så att skörtet ligger utanpå låren (scripts/rider/robe.gd)."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, numpy as np
from mathutils import Vector
from mathutils.kdtree import KDTree
import sdf, body, gear, tailor, build_rider as BR
from lib import reset
from skel import NP
from body import f32, left, smooth, A, E, W
from gear import un, strip, tube, surf_tree, hemmed, Yta, even, grid
from garments import tube_z, build, top_form, neck_cut, sleeve_cut, u_arm, on_arm, normals, edges, relaxed, lerp, ON, OF, AX, AX2
from tailor import part, seam, loops, uv_top, add_patch

ZB, ZM, ZH = 1.000, .795, .590  # skörtets fäste, mitt och fåll
ROWS = [(ZH - .06, .206, .345, .036), (.60, .204, .338, .034), (.70, .194, .312, .022), (.80, .184, .284, .010), (.90, .172, .252, .002), (.97, .158, .222, 0), (1.015, .149, .206, 0), (1.05, .155, .214, 0), (1.10, .172, .232, .002), (1.17, .180, .242, .004), (1.29, .164, .226, 0), (1.38, .12, .185, 0)]
SLEEVE = .285 + .228
FI = np.radians([12, 48, 84, 128])  # kedjornas vinklar på vänster sida, plus en mitt bak
R0 = lambda z: [np.interp(z, [r[0] for r in ROWS], [r[i] for r in ROWS]) for i in (1, 2, 3)]


def open_y(z):
    """Halva öppningen fram: V upptill, stängd vid skärpet, isär som ett A nedåt."""
    return np.where(z > 1.02, .006 + .078 * np.clip((z - 1.02) / .40, 0, 1.2) ** .92, .006 + .088 * np.clip((1.02 - z) / .43, 0, 1.2) ** .80)


def form(p):
    f = top_form(.036, ROWS, ([A - AX * .05, ON(.35), E, OF(.45), OF(.85), OF(1.12)], [.092, .092, .090, .090, .092, .094]), .055); return f(p)


def fi(p):
    a, b, x = R0(np.asarray(p)[:, 2]); return np.arctan2(p[:, 1] / b, (p[:, 0] - x) / a)


def folds(v, n):
    """Få, stora fall i skörtet och lite rynk vid skärpet."""
    a = fi(v); z = v[:, 2]; bal = ~on_arm(left(v)); s = np.where(v[:, 1] > 0, 1., -1.); d = smooth(.93, .62, z) * (.0085 * np.cos(np.abs(a) * 7.2 + .5 + .25 * s) + .004 * np.cos(np.abs(a) * 12.5 + 1.3 * s)) * smooth(.12, .45, np.abs(a))
    g = np.exp(-((z - 1.015) / .055) ** 2) * .0035 * np.cos(a * 27 + 1.1 * np.sin(a * 5)) * smooth(.10, .40, np.abs(a)); return v + n * ((d + g) * bal)[:, None]


# ------------------------------------------------------------------ skörtets ben

def chains():
    """-> {ben: (läge, slut)} och kedjornas vinklar."""
    o = {}; an = list(FI) + [np.pi] + [-x for x in FI[::-1]]; T = None
    for c, a in enumerate(an):
        P = []
        for z in (ZB, ZM, ZH):
            ax, b, x = R0(z); r = np.linspace(0, .5, 2001); q = np.stack([x + r * np.cos(a) * ax / .2, r * np.sin(a) * b / .2, 0 * r + z], 1); P.append(q[np.argmax(form(q) > 0)])
        o['kjol_%d_0' % c] = (P[0], P[1]); o['kjol_%d_1' % c] = (P[1], P[2])
    return o, np.array(an)


KJ, AN = chains()


def skirt_w(p, W0):
    """Viktfält: överst kroppens egna, under skärpet kedjornas."""
    p = np.asarray(p, float); a = fi(p) % (2 * np.pi); an = AN % (2 * np.pi); o = np.argsort(an); an = an[o]; n = len(an); s = smooth(1.012, .945, p[:, 2]) * (1 - W0['_arm']); s2 = smooth(ZM + .075, ZM - .075, p[:, 2]); w = {k: x * (1 - s) for k, x in W0.items() if k != '_arm'}
    i = np.clip(np.searchsorted(an, a) - 1, -1, n - 1); front = (i < 0) | (i == n - 1); j = np.where(front, np.where(a < np.pi, 0, n - 1), i); k = np.where(front, j, np.minimum(i + 1, n - 1)); t = np.where(front, 0, (a - an[j]) / np.maximum(an[k] - an[j], 1e-6)); t = .5 * t + .5 * smooth(0, 1, t)
    for c in range(n):
        h = np.where(j == c, 1 - t, 0) + np.where((k == c) & (k != j), t, 0)
        for m, x in ((0, 1 - s2), (1, s2)): w['kjol_%d_%d' % (o[c], m)] = h * x * s
    return w


def robe_w(p, am):
    p = np.asarray(p, float); a = am(p) if am else np.zeros(len(p)); o = body.weights(p, amk=a)
    for s in 'LR':
        for b in ('thigh', 'shin', 'foot'): o['hips'] = o['hips'] + o.pop('%s.%s' % (b, s))
    o['_arm'] = f32(a); return skirt_w(p, o)


# ------------------------------------------------------------------ delar

def path_front(v0, q0):
    """Framkanten från höger fåll, upp runt nacken och ned till vänster fåll. Jämnt fördelad och utjämnad."""
    L = max(loops(q0), key=lambda l: np.linalg.norm(v0[l] - v0[np.roll(l, 1)], axis=1).sum()); P = v0[L]; k = (P[:, 2] > ZH + .012) & ((P[:, 0] > .02) | (P[:, 2] > 1.3)); s = np.nonzero(~k & np.roll(k, -1))[0]; best = []
    for i in s:
        r = []; j = (i + 1) % len(P)
        while k[j]: r.append(P[j]); j = (j + 1) % len(P)
        if len(r) > len(best): best = r
    P = np.array(best); P = P[::-1] if P[0, 1] > 0 else P
    for _ in range(10): P[1:-1] = .5 * P[1:-1] + .25 * (P[:-2] + P[2:])
    d = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; u = np.linspace(0, d[-1], int(d[-1] / .0125)); P = np.stack([np.interp(u, d, P[:, i]) for i in range(3)], 1)
    for _ in range(6): P[1:-1] = .5 * P[1:-1] + .25 * (P[:-2] + P[2:])
    return P, u


def shawl(v0, q0):
    """Sjalkragen: en enda lång slå, bred över bröstet, uppstående i nacken och smal ned längs framkanterna."""
    P, u = path_front(v0, q0); T = surf_tree(v0, q0); K = KDTree(len(v0)); [K.insert(p, i) for i, p in enumerate(v0)]; K.balance(); vn = normals(v0, q0)
    def nrm(p): r = K.find_n(p, 6); w = np.array([1 / (x[2] + .004) for x in r]); return un((vn[[x[1] for x in r]] * w[:, None]).sum(0))
    z = P[:, 2]; b = smooth(1.34, 1.45, z); w = np.interp(z, [ZH, .98, 1.04, 1.24, 1.36, 1.47], [.046, .042, .044, .088, .092, .078]); t = un(np.gradient(P, axis=0)); M = 15; S = np.zeros((len(P), M, 3)); N = np.zeros_like(S)
    for i in range(len(P)):
        p = P[i]; n = nrm(p); d = un(np.cross(n, t[i])); d = -d if ((d @ [0, 1, 0]) * np.sign(p[1]) < 0 and p[0] > 0) or (p[0] <= 0 and d @ [p[0], p[1], 0] < 0) else d; S[i, 0] = p; N[i, 0] = n
        for k in range(1, M): h = T.find_nearest(Vector(p + d * w[i] / (M - 1))); p = np.array(h[0]); n = nrm(p); d = un(d - n * (d @ n)); S[i, k] = p; N[i, k] = n
    for it in range(56):  # mest i nacken, där ytan böjer sig mest. Tillbaka till ytan efter varje varv om åtta
        g = np.ones((len(P), 1, 1)) if it < 4 else smooth(1.30, 1.42, z)[:, None, None]
        for X in (S, N): X[1:-1] += g[1:-1] * (.25 * (X[:-2] + X[2:]) - .5 * X[1:-1])
        if it % 8 == 7:
            for i in np.nonzero(g[:, 0, 0] > .01)[0]:
                for k in range(M): S[i, k] = T.find_nearest(Vector(S[i, k]))[0]
    N = un(N); lo = smooth(1.06, .98, z)
    from head import spline
    def jamn(X, n, g): # jämnar ut längs kragen
        for _ in range(n): X[1:-1] += g[1:-1, None] * (.25 * (X[:-2] + X[2:]) - .5 * X[1:-1])
        return X
    def ut(X, h):  # minst h utanför rocken
        for i in range(len(X)):
            c, n_ = (np.array(y) for y in T.find_nearest(Vector(X[i]))[:2]); n_ = nrm(c); d = (X[i] - c) @ n_; X[i] += n_ * max(h[i] - d, 0)
        return X
    g = smooth(1.30, 1.40, z); A = jamn(P.copy(), 40, g); O = jamn(S[:, -1].copy(), 80, g); Nk = N[:, 0]; rad = un((A - [A[z > 1.44][:, 0].mean(), 0, 0]) * [1, 1, 0]); tj = 1 - .38 * lo
    b = jamn(b[:, None].copy(), 30, g)[:, 0]; Fo = jamn(A + Nk * (.0105 * tj * (1 - b))[:, None] + b[:, None] * ([0, 0, .036] - rad * .004), 20, g); V = [A - Nk * .004 * (1 - b)[:, None] - [0, 0, .012] * b[:, None]] + [A + (Fo - A) * x for x in (.25, .65)] + [Fo]
    for x in (.12, .3, .5, .7, .86, .95):
        Y = Fo + (O - Fo) * x + rad * (b * .007 * np.sin(np.pi * min(x * 1.3, 1)))[:, None]; h = (.0125 - .003 * x) * tj; Y = ut(Y, h); V.append(ut(jamn(ut(jamn(Y, 24, g), h), 24, g), h * .55))
    ytt = un(O - V[-2]); V += [O + Nk * 0 + (ut(O.copy(), .0072 * tj) - O) * 1, ut(O.copy(), .004 * tj) + ytt * .0022, ut(O.copy(), .0005 * tj) - ytt * .003]; V = np.stack(V); m0 = len(V); m = (m0 - 1) * 2 + 1
    V = spline(np.arange(m0), V.reshape(m0, -1), np.linspace(0, m0 - 1, m), clamp=False).reshape(m, len(P), 3).transpose(1, 0, 2)
    I = np.arange(len(P) * m).reshape(len(P), m); q = np.stack([I[:-1, :-1], I[1:, :-1], I[1:, 1:], I[:-1, 1:]], -1).reshape(-1, 4); caps = [[I[g, i], I[g, i + 1], I[g, m - 2 - i], I[g, m - 1 - i]] for g in (0, len(P) - 1) for i in range((m - 1) // 2)]; q = np.concatenate([q, [c if n < len(caps) // 2 else c[::-1] for n, c in enumerate(caps)]]); v = V.reshape(-1, 3)
    c = V[len(P) // 4, m // 3]; h = T.find_nearest(Vector(c)); nn = normals(v, q).reshape(len(P), m, 3)[len(P) // 4, m // 3]
    if nn @ np.array(h[1]) < 0: q = q[:, ::-1]
    x = np.arange(m) / 2; pip = ((x > 8.4) & (x < 11.6)) * 1.; prof = np.tile(x * .01, len(P)); uv = np.stack([np.repeat(u, m), prof], 1); return v, q, uv, np.tile(pip, len(P)), (len(P), m)


def cuff(v0, q0, sg):
    """Uppvikt ärmslut."""
    T = surf_tree(v0, q0); c0 = E * [1, sg, 1]; ax = AX2 * [1, sg, 1]; e1 = un(np.cross(ax, [1., 0, 0])); e2 = np.cross(ax, e1); n = 40; a = np.arange(n + 1) / n * 2 * np.pi; D = e1 * np.cos(a)[:, None] + e2 * np.sin(a)[:, None]; L = SLEEVE - .285
    P = [(-.040, -.0085), (-.002, -.0075), (.0025, .0005), (.0025, .0060), (-.002, .0095), (-.012, .0100), (-.040, .0096), (-.046, .0096), (-.0525, .0094), (-.0545, .0060), (-.053, .0005)]; R = []
    for d, _ in P:
        o = c0 + ax * min(L - .022, L + d); r = []
        for x in D[:-1]: h = T.ray_cast(Vector(o + x * .02), Vector(x), .2); r.append(.02 + h[3] if h[0] is not None else np.nan)
        r = np.array(r); r[np.isnan(r)] = np.nanmean(r); R.append(np.r_[r, r[0]])
    R = even(np.array(R), 4); V = np.concatenate([c0 + ax * (L + d) + D * (R[i] + o)[:, None] for i, (d, o) in enumerate(P)]); q = grid(len(P), n); nn = normals(V, q)
    if (nn[5 * (n + 1)] @ D[0]) < 0: q = q[:, ::-1]
    rib = np.repeat([0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 0], n + 1); return part(V, q, 'robe', uv=np.stack([np.tile(a * .09, len(P)), np.repeat(np.arange(len(P)) * .01, n + 1)], 1), rib=rib * 1.)


fi_ = lambda a: (a + np.pi) % (2 * np.pi) - np.pi
def vol(p):
    """Vänder en sluten del rätt: volymen ska vara positiv."""
    v, q = p['v'], np.asarray(p['q']); t = np.concatenate([q[:, [0, 1, 2]], q[:, [0, 2, 3]]])
    if (np.cross(v[t[:, 0]], v[t[:, 1]]) * v[t[:, 2]]).sum() < 0: p['q'] = q[:, ::-1]
    return p


def belt(parts):
    """Skärpet runt midjan, knuten och de två ändarna."""
    Y = Yta([(p['v'], p['q']) for p in parts]); n = 120; a = np.arange(n + 1) / n * 2 * np.pi; D = np.stack([np.cos(a), np.sin(a), 0 * a], 1); zz = 1.016 + .006 * np.cos(a) - .004 * np.sin(a * 2); hs = np.linspace(-1, 1, 5) * .023; r = Y.out(np.stack([0 * a, 0 * a, zz], 1)[:, None] + np.array([0, 0, 1.])[None, None] * hs[None, :, None], D[:, None] + np.zeros((1, 5, 1))); r = r.max(1); ok = r > .12; r = np.interp(a, a[ok], r[ok]); r = np.where(np.abs(fi_(a)) < .35, np.maximum(r, r[np.abs(fi_(a)) < .35].max() - .012 * (np.abs(fi_(a)) / .35) ** 2), r); r = even(r[None], 6, False)[0]
    G = np.stack([(r[:, None] + .0035) * D[:, None, i] if i < 2 else zz[:, None] + hs[None] for i in range(3)], -1) if False else np.stack([(r + .0035)[:, None] * D[:, :1] + 0 * hs[None], (r + .0035)[:, None] * D[:, 1:2] + 0 * hs[None], zz[:, None] + hs[None]], -1); N = np.repeat(D[:, None], 5, 1); v, q, uv = strip(G, N, .0075); O = [part(v, q, 'robe', uv=uv)]; vol(O[0])
    x = r[0] + .012; k = np.array([x, 0, 1.018])
    f = lambda p: sdf.smin(sdf.boxd(p, k, (.0125, .021, .023), .011), sdf.cap(p, k + [.004, -.016, .018], k + [.006, .017, -.018], .0115), .006); v, q = sdf.mesh(f, k - [.04, .05, .05], k + [.04, .05, .05], .0042); O.append(vol(part(v, q, 'robe', uv=v[:, 1:]))); B = {}
    for i, (sg, L) in enumerate(((1, .300), (-1, .265))):
        s = np.linspace(0, 1, 25); zc = k[2] - .012 - s * L; yc = sg * (.012 + .034 * s ** .8); a_, b_, x_ = R0(zc); xs = np.maximum(x_ + a_ * (1 - (np.abs(yc) / b_) ** 2.4) ** (1 / 2.4) + .020, x - .002); C = np.stack([xs, yc, zc], 1); C[:, 0] += .004 * np.sin(s * 5 + i); hs = np.linspace(-1, 1, 5) * .021; side = un(np.array([0, 1., .10 * sg])); t = un(np.gradient(C, axis=0)); nn = un(np.cross(side, t)); nn = nn * np.sign(nn[:, :1]); G = C[:, None] + side[None, None] * hs[None, :, None] * np.interp(s, [0, .12, 1], [.62, 1, 1])[:, None, None]; v, q, uv = strip(G, np.repeat(nn[:, None], 5, 1), .0070)
        rib = np.repeat(((s > .86) & (s < .93)) * 1., 10); p = part(v, q, 'robe', uv=uv, rib=rib); w = np.repeat(s, 10); vol(p); p['W'] = {'skarp_%d_0' % i: smooth(.62, .38, w), 'skarp_%d_1' % i: smooth(.38, .62, w)}; O.append(p); B['skarp_%d_0' % i] = (C[0], C[12]); B['skarp_%d_1' % i] = (C[12], C[-1])
    return O, B


def robe():
    """-> delar, ärmfält, skärpets ben."""
    front = lambda p: np.where(p[:, 0] > .03, np.abs(p[:, 1]) - open_y(p[:, 2]), .1); v, q = build(form, (-.26, -.80, ZH - .05), (.30, .80, 1.58), .0128, [neck_cut(.012, .096, .17), front, lambda p: p[:, 2] - ZH, sleeve_cut(SLEEVE - .010)]); v = relaxed(v.astype(float), q, 3); v = folds(v, normals(v, q)); v0, q0 = v, q
    print('  rock', len(v)); v, q, _ = hemmed(v, q, t=.0055, depth=.030); uv, I = uv_top(v, q); T = surf_tree(v0, q0); uvf = lambda a, b: uv_top(a, b)[0]; P = [part(v, q, 'robe', luv=uv, uv2=seam(v, [(np.where(I['arm'], np.inf, v[:, 2] - ZH - .024), fi(v) * .25), (np.where(np.abs(v[:, 1]) > .14, I['u'] - .014, np.inf), v[:, 0] + v[:, 2])]))]
    cv, cq, cuv, pip, dim = shawl(v0, q0); P.append(part(cv, cq, 'krage', uv=cuv, rib=pip)); kr = P[-1]; kr['dim'] = dim
    A = cv.reshape(*dim, 3)[:, 0]; A = A[A[:, 2] > 1.34]; c = P[0]['v'][P[0]['q']].mean(1); d = np.sqrt(((c[:, None] - A[None]) ** 2).sum(2).min(1)); k = ~((d < .018) & (c[:, 2] > 1.37)); P[0]['q'] = P[0]['q'][k]; P[0]['luv'] = P[0]['luv'][k]  # tyget under kragen tas bort närmast halsen, annars sticker det fram när axlarna rör sig
    for sg in (1, -1):
        d = un(np.array([-.80, -.60 * sg, .06])); add_patch(P, T, uvf, (.13, .165 * sg, .845), d, (.0, 1, 0), .150, .165, mat='robe', thick=.0060, r=.020, bulge=.005); add_patch(P, T, uvf, (.13, .165 * sg, .915), d, (0, 1, 0), .156, .030, mat='robe', thick=.0105, r=.008)
        P.append(cuff(v0, q0, sg))
    B_, bones = belt([P[0], kr]); P += B_; am = BR.sleeve_field(v0, q0, (.292, 1.205)); return P, am, bones, v0, q0, kr


def fram(name, luft=.011):
    """Det som syns av tröjan i halsöppningen, och hoodiens muddar. Tryckt innanför rockens yta."""
    P = getattr(tailor, name)('m'); p = P[0]; v = p['v'].copy(); q = p['q']; c = v[q].mean(1); am = BR.sleeve_field(v, q, BR.PIT[name]); u = u_arm(left(c)); arm = on_arm(left(c)); keep = (c[:, 0] > 0) & (np.abs(c[:, 1]) < .150) & (c[:, 2] > 1.035) & ~arm
    if name == 'hoodie': keep |= arm & (u > .40)
    W_ = tailor.hipw(v, amk=am(v)); bal = 1 - am(v)
    for _ in range(3): d = form(v) + luft; v = v - sdf.grad(form, v, .001) * (np.maximum(d, 0) * bal)[:, None]
    q = q[keep]; m = np.unique(q); ix = -np.ones(len(v), int); ix[m] = np.arange(len(m)); return dict(v=v[m], q=ix[q], mat='under_in', luv=p['luv'][keep], uv=p['uv'][m], uv2=p['uv2'][m], rib=p['rib'][m], cover=np.zeros(len(m)), n=None, W={k: x[m] for k, x in W_.items()})


def huva(v0, q0, am):
    """Huvtröjans huva, lagd utanpå rocken på samma sätt som build_rider lägger den utanpå jackan: hela huvan flyttas med ett utjämnat fält, så att formen är kvar och nederkanten ligger fri på axlarna."""
    p = next(x for x in tailor.hoodie('m')[1:] if x['v'][:, 2].max() > 1.48); T = surf_tree(relaxed(v0, q0, 14), q0); h = p['v'].copy(); m_ = len(h) // 111; L = np.repeat(np.linspace(0, 1, m_), 111); dd = .007 + .008 * smooth(.25, .5, L) * smooth(1.0, .8, L); w_ = smooth(.16, .34, L)[:, None]
    KD = KDTree(len(h)); [KD.insert(x, i) for i, x in enumerate(h)]; KD.balance(); nb = [KD.find_n(x, 70) for x in h]; ni = np.array([[x[1] for x in r] for r in nb]); nd = np.array([[x[2] for x in r] for r in nb]); gw = np.exp(-(nd / .016) ** 2); gw /= gw.sum(1, keepdims=True); D = np.zeros_like(h)
    for _ in range(22):
        out = h + D; pu = np.zeros_like(h)
        for i, x in enumerate(out):
            c, nn, _, _ = T.find_nearest(Vector(x)); s_ = (x - np.array(c)) @ np.array(nn)
            if s_ < dd[i]: pu[i] = np.array(nn) * (dd[i] - s_) * w_[i, 0]
        D = D + 1.3 * pu; D = (D[ni] * gw[..., None]).sum(1)
    G = (h + D).reshape(m_, 111, 3); H_ = h.reshape(m_, 111, 3); n = 110; G[:, 0] = .5 * (G[:, 0] + G[:, -1]); R = G[:, :n].copy(); g = smooth(.35, .75, np.linspace(0, 1, m_))[:, None, None]  # jämn nederkant: hörnen över axlarna slätas ut längs varvet
    for _ in range(26): R += g * (.25 * (np.roll(R, 1, 1) + np.roll(R, -1, 1)) - .5 * R)
    G[:, :n] = R
    G[:, -1] = R[:, 0]; print('  huvans skarv', np.abs(H_[:, 0] - H_[:, -1]).max().round(4)); v = G.reshape(-1, 3); return part(v, p['q'], 'huva_in', uv=p['uv'], luv=p['luv'], rib=p['rib'], W=robe_w(v, am))


def under_huvan(v, hv):
    """Hur långt innanför huvans nederkant en punkt ligger: 1 från två centimeter ovanför kanten. Jämnt fält, så att snittet blir en slät linje."""
    c = np.array([-.010, 0]); ha = np.arctan2(*(hv['v'][:, :2] - c).T[::-1]); hz = hv['v'][:, 2]; b = np.linspace(-np.pi, np.pi, 73)[:-1]; w = lambda x: (x + np.pi) % (2 * np.pi) - np.pi
    e = np.array([hz[np.abs(w(ha - x)) < .06].min() for x in b]); e = np.maximum(e, .5 * (np.roll(e, 1) + np.roll(e, -1)))
    hr = np.hypot(*(hv['v'][:, :2] - c).T); R = np.array([hr[np.abs(w(ha - x)) < .06].max() for x in b])  # utanför huvans radie (axlarna) göms inget
    for _ in range(3): e = .5 * e + .25 * (np.roll(e, 1) + np.roll(e, -1)); R = .5 * R + .25 * (np.roll(R, 1) + np.roll(R, -1))
    a = np.arctan2(*(v[:, :2] - c).T[::-1]); return np.clip((v[:, 2] - np.interp(a, b, e, period=2 * np.pi) - .010) / .033, 0, 1) * np.clip((np.interp(a, b, R, period=2 * np.pi) - np.hypot(*(v[:, :2] - c).T) - .008) / .030, 0, 1)


def lyft(P, am, R):
    """Tyget under armen dras in när armen lyfts, som på de andra plaggen."""
    SH = {}
    for sd, sg in (('L', 1), ('R', -1)):
        O = []
        for p in P:
            v = np.asarray(p['v'], float); l = left(v).astype(float); u = (l - A) @ AX; c1 = A + (E - A) * np.clip((l - A) @ (E - A) / ((E - A) @ (E - A)), 0, 1)[:, None]; c2 = E + (W - E) * np.clip((l - E) @ (W - E) / ((W - E) @ (W - E)), 0, 1)[:, None]; r1, r2 = l - c1, l - c2; r = np.where((np.linalg.norm(r1, axis=1) < np.linalg.norm(r2, axis=1))[:, None], r1, r2); d = np.linalg.norm(r, axis=1)
            k = (v[:, 1] * sg > 0) * am(v, -.06, .06) * smooth(.46, .36, u) * smooth(-.06, .03, u); s = r * (np.minimum(R + .12 * np.maximum(d - R, 0), d) / np.maximum(d, 1e-6) - 1)[:, None] * k[:, None]; O.append(v + s * [1, sg, 1])
        SH['lyft_' + sd] = np.concatenate(O)
    return SH


def rig(bones):
    """Samma skelett som åkaren, plus skörtets ben under root. y längs benet, z utåt."""
    import mathutils
    r = BR.armature(); bpy.context.view_layer.objects.active = r; bpy.ops.object.mode_set(mode='EDIT'); eb = r.data.edit_bones
    for n, (a, b) in bones.items():
        e = eb.new(n); e.head = a; e.tail = b; o = np.array([a[0], a[1], 0]) if n[0] == 'k' else np.array([1., 0, 0]); e.align_roll(Vector(o)); e.parent = eb['root']
    bpy.ops.object.mode_set(mode='OBJECT'); return r


def main(what):
    reset(); body.u_arm_ = lambda p: u_arm(left(p)); P, am, bones, v0, q0, kr = robe(); r = rig({**KJ, **bones}); bk = sdf.mesh(body.body, (-.20, -.80, .10), (.24, .80, 1.60), .018); bp = dict(v=bk[0], q=bk[1])
    for p in P:
        if p.get('W') is None: p['W'] = robe_w(p['v'], am)
        if p['mat'] == 'same': p['mat'] = 'robe'
    n, m = kr['dim']; g = smooth(1.24, 1.34, kr['v'][:, 2].reshape(n, m).min(1, keepdims=True))  # kragen följer med mjukt runt nacken: hela snittet lika, och utjämnat längs kragen
    for k, x in kr['W'].items():
        x = np.asarray(x, float).reshape(n, m).copy(); t = np.arange(m) / 2; x += g * smooth(6.5, 4.0, t)[None] * .8 * (x[:, t < 7].mean(1, keepdims=True) - x)
        for _ in range(60): x[1:-1] += g[1:-1] * (.15 + .85 * smooth(7.5, 4.5, t)) * (.25 * (x[:-2] + x[2:]) - .5 * x[1:-1])
        kr['W'][k] = x.ravel()
    kn = P[-3]; kn['W'] = {k: np.full(len(kn['v']), x.mean()) for k, x in robe_w(kn['v'], None).items()}
    F = [('tee_robe', [fram('tee')]), ('hoodie_robe', [fram('hoodie'), huva(v0, q0, am)])]; tailor.ao(P, [bp], n=14); g_ = am(P[0]['v'], -.20, .0) * (1 - am(P[0]['v'], .0, .20)); P[0]['ao'] = np.maximum(P[0]['ao'], .80 * smooth(0, .5, g_)); P[0]['cover'] = under_huvan(P[0]['v'], F[1][1][1]); kr['cover'] = under_huvan(kr['v'], F[1][1][1])  # göms när en huva ligger ovanpå
    BR.emit(r, 'jacket_robe', P, shapes=lyft(P, am, .066))
    me = bpy.data.objects['jacket_robe'].data; uv = me.uv_layers['UV'].data
    vg = {g.index for g in bpy.data.objects['jacket_robe'].vertex_groups if g.name[:4] in ('uarm', 'farm', 'twis', 'hand')}
    arm = [sum(g.weight for g in x.groups if g.group in vg) > .5 for x in me.vertices]  # ärmarna på v 0-0,62 och kroppen ovanför, så att shot_klipp kan skilja dem åt
    for f in me.polygons:
        y0 = -.875 if arm[f.vertices[0]] else 1.6
        k = int(np.abs(np.array(f.normal)).argmax()); i, j = [(1, 2), (0, 2), (0, 1)][k]
        for l in f.loop_indices: c = me.vertices[me.loops[l].vertex_index].co; uv[l].uv = ((c[i] + k * .37) / 1.6, (c[j] + y0 + (0 if y0 < 0 and k < 2 else k * .21)) / 1.6)
    bz = sum(len(p['v']) for p in P[:-4]); [me.materials.append(bpy.data.materials.get(x) or bpy.data.materials.new(x)) for x in ('skort', 'skarp')]; k, k2, rb = (me.materials.find(x) for x in ('skort', 'skarp', 'robe'))  # skörtet under skärpet får ett eget lager: axelremmar behöver bara gå utanpå överdelen
    for f in me.polygons:
        if f.material_index != rb: continue
        if f.vertices[0] >= bz: f.material_index = k2  # skärp, knut och ändar
        elif not arm[f.vertices[0]] and max(me.vertices[i].co.z for i in f.vertices) < 1.016: f.material_index = k
    for n, L in F:
        tailor.ao(L, [bp] + P[:2], n=14)
        for x in L: x['ao'] = np.maximum(x['ao'], .35)
        BR.emit(r, n, L)
    if what != 'rock':
        import ushanka; ushanka.make(r, bp)
    print('  längder', [round(float(np.linalg.norm(np.array(b) - a)), 3) for n, (a, b) in {**KJ, **bones}.items() if n.endswith('_1')])
    BR.export('robe.glb')


if __name__ == '__main__': main((sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else ['allt'])[0])
