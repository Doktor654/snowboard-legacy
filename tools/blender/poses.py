"""Poser: önskad stil per pose, sedan optimeras hela kroppen så att lederna håller sig inom JointLimits, handen når greppet
och armar, ben och bål inte går in i varandra. Kör: blender -b -P tools/blender/poses.py [-- namn ...] -> data/poses.json"""
import sys, os, json, math, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from skel import J, JN, NP, PARENT, ORDER, THIGH, SHIN, UARM, FARM, FOOT_YAW, STANCE
ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
D = math.pi / 180; X, Y, Z = np.eye(3); BW = .148
un = lambda v: v / (np.linalg.norm(v, axis=-1, keepdims=True) + 1e-9)
R0 = {n: m[:3, :3] for n, m in NP.items()}; O0 = {n: m[:3, 3] for n, m in NP.items()}
GRIP = np.array([0, .088, .024])  # brädkanten i handen, i handens rum


def rot(ax, a):
    a = np.asarray(a) * D; c, s = np.cos(a), np.sin(a); o, i = np.zeros_like(c), np.ones_like(c)
    r = {'X': [i, o, o, o, c, -s, o, s, c], 'Y': [c, o, s, o, i, o, -s, o, c], 'Z': [c, -s, o, s, c, o, o, o, i]}[ax]; return np.stack(r, -1).reshape(*c.shape, 3, 3)


def rotv(v):
    """Rotationsvektor i grader -> matris."""
    a = np.linalg.norm(v, axis=-1) * D; k = v * D / (a[..., None] + 1e-9); K = np.zeros((*a.shape, 3, 3)); K[..., 0, 1] = -k[..., 2]; K[..., 0, 2] = k[..., 1]; K[..., 1, 0] = k[..., 2]; K[..., 1, 2] = -k[..., 0]; K[..., 2, 0] = -k[..., 1]; K[..., 2, 1] = k[..., 0]
    return np.eye(3) + np.sin(a)[..., None, None] * K + (1 - np.cos(a))[..., None, None] * K @ K


def fr(y, hint):
    y = un(y); z = un(hint - y * (hint * y).sum(-1, keepdims=True)); return np.stack([np.cross(y, z), y, z], -1)


def quat(m):
    """Matris -> (x, y, z, w), batch."""
    t = np.stack([1 + m[..., 0, 0] - m[..., 1, 1] - m[..., 2, 2], 1 - m[..., 0, 0] + m[..., 1, 1] - m[..., 2, 2], 1 - m[..., 0, 0] - m[..., 1, 1] + m[..., 2, 2], 1 + m[..., 0, 0] + m[..., 1, 1] + m[..., 2, 2]], -1); i = t.argmax(-1)
    a, b, c = m[..., 2, 1] - m[..., 1, 2], m[..., 0, 2] - m[..., 2, 0], m[..., 1, 0] - m[..., 0, 1]; d, e, f = m[..., 1, 0] + m[..., 0, 1], m[..., 0, 2] + m[..., 2, 0], m[..., 2, 1] + m[..., 1, 2]
    q = np.stack([np.stack([t[..., 0], d, e, a], -1), np.stack([d, t[..., 1], f, b], -1), np.stack([e, f, t[..., 2], c], -1), np.stack([a, b, c, t[..., 3]], -1)], -2); q = np.take_along_axis(q, i[..., None, None], -2)[..., 0, :]; return un(q)


# ---------------------------------------------------------------- leder, samma mått som scripts/rider/joint_limits.gd (y upp i spelet, z upp här: måtten är relativa och blir desamma)
JOINTS = {'spine': ('hips', 'chest', 42, 45), 'neck': ('chest', 'head', 48, 68)}
for s in 'LR': JOINTS.update({'shoulder_' + s: ('chest', 'uarm.' + s, 88, 80), 'hip_' + s: ('hips', 'thigh.' + s, 68, 50), 'ankle_' + s: ('board', 'shin.' + s, 44, 38)})
B0 = np.stack([Y * 0 + [1, 0, 0], [0, 0, 1], [0, -1, 0]], -1)  # brädans rum: spelets axlar uttryckta i Blender
def arc(a, b): v = np.cross(a, b); return rotv(un(v) * np.degrees(np.arctan2(np.linalg.norm(v), a @ b)))
CEN = {}
for n, (a, b, _, _) in JOINTS.items():
    pr = R0[a] if a != 'board' else B0; rel = pr.T @ R0[b]
    if n == 'spine': rel = rot('X', 17.) @ rel
    if n == 'neck': rel = rot('X', 4.) @ rel
    if n[:3] == 'hip': rel = rot('X', -55.) @ rel
    if n[:3] == 'sho': d = rel @ Y; rel = arc(d, un(np.array([np.sign(d[0]) * .62, -.42, .66]))) @ rel
    CEN[n] = rel


# ---------------------------------------------------------------- böjd bräda i en press, samma kurva som scripts/rider/board_flex.gd
BEND = 70; FLAT = {s: (np.eye(3), O0['foot.' + s]) for s in 'LR'}; FEET = dict(FLAT)


def press_feet(end, deg=BEND, flex=1.0):
    """end: 1 = nosen (+Y) pressas, -1 = svansen. Ger brädans vridning vid varje fot och vristens plats."""
    def turn(u): x = np.clip((u - .62) / .62, -1, 1); return .5 * (1 + x + np.sin(x * np.pi) / np.pi)
    o = {}
    for s, sg in (('L', 1), ('R', -1)):
        d1 = -.265 * sg * end; d = np.linspace(-.425, d1, 200); a = flex * deg * D * (turn((d[1:] + d[:-1]) / 2 + .785) - turn(.36)); st = np.diff(d); y = -.425 + (np.cos(a) * st).sum(); z = (np.sin(a) * st).sum()
        R = rot('X', -end * flex * deg * (turn(d1 + .785) - turn(.36))); o[s] = (R, np.array([0, -y * end, z]) + R @ (O0['foot.' + s] - [0, .265 * sg, 0]))
    return o


def measure(n, M):
    a, b, _, _ = JOINTS[n]; P = M[a] if a != 'board' else FEET[n[-1]][0] @ B0; q = quat(CEN[n].T @ np.swapaxes(P, -1, -2) @ M[b]); q = q * np.sign(q[..., 3:] + 1e-12); t = 2 * np.arctan2(q[..., 1], q[..., 3]); sw = np.sqrt(q[..., 3] ** 2 + q[..., 1] ** 2); return 2 * np.arccos(np.clip(sw, 0, 1)) / D, np.abs((t + np.pi) % (2 * np.pi) - np.pi) / D


# ---------------------------------------------------------------- kropp ur parametrar
KEYS = ['px', 'py', 'pz', 'hy', 'hp', 'hr', 'cy', 'cp', 'cr', 'ly', 'lp', 'lr'] + [k + s for s in 'LR' for k in ('ax', 'ay', 'az', 'sw', 'up', 'fw', 'wf', 'wd', 'wt', 'kn')]
IX = {k: i for i, k in enumerate(KEYS)}


def fk(T, hand=None):
    """T: (B, n) -> matriser och ledpunkter. hand: (sida, handens matris, handledens punkt) låser greppet."""
    g = lambda k: T[:, IX[k]]; M, P = {}, {}; B = len(T); vec = lambda m, v: (m @ np.asarray(v)[..., None])[..., 0]
    p = np.stack([g('px'), g('py'), g('pz')], -1); hr = rot('Z', g('hy')) @ rot('X', g('hr')) @ rot('Y', g('hp')); rel = lambda k: rot('Z', g('cy') * k) @ rot('X', g('cr') * k) @ rot('Y', g('cp') * k); half = hr @ rel(.45); cr = hr @ rel(1.0)
    M['hips'] = hr @ R0['hips']; P['hips'] = p; P['spine'] = p + vec(hr, O0['spine'] - O0['hips']); M['spine'] = half @ R0['spine']; P['chest'] = P['spine'] + vec(half, O0['chest'] - O0['spine']); M['chest'] = cr @ R0['chest']; f = lambda q: P['chest'] + vec(cr, q - O0['chest'])
    look = rot('Z', g('ly')) @ rot('Y', g('lp')) @ rot('X', g('lr')); rl = quat(np.swapaxes(cr, -1, -2) @ look); rl = rl * np.sign(rl[..., 3:] + 1e-12); an = 2 * np.arccos(np.clip(rl[..., 3:], -1, 1)); hv = un(rl[..., :3]) * an * .45 / D; nr = cr @ rotv(hv)
    P['neck'] = f(O0['neck']); M['neck'] = nr @ R0['neck']; P['head'] = P['neck'] + vec(nr, O0['head'] - O0['neck']); M['head'] = look @ R0['head']; P['top'] = P['head'] + vec(look, [0, 0, .10])
    for s, sg in (('L', 1), ('R', -1)):
        a = p + vec(hr, O0['thigh.' + s] - O0['hips']); t = FEET[s][1]; pole = np.stack([np.cos(g('kn' + s) * D), sg * np.sin(g('kn' + s) * D), 0 * a[:, 0]], -1); k, e = two(a, np.broadcast_to(t, a.shape), THIGH, SHIN, pole)
        P['thigh.' + s] = a; P['shin.' + s] = k; P['foot.' + s] = np.broadcast_to(t, a.shape); M['thigh.' + s] = fr(k - a, e); M['shin.' + s] = fr(t - k, e); M['foot.' + s] = np.broadcast_to(FEET[s][0] @ R0['foot.' + s], (B, 3, 3))
        cl = cr @ rot('Z', sg * g('fw' + s)) @ rot('X', sg * g('up' + s)); s0 = f(O0['shoulder.' + s]); ua = s0 + vec(cl, O0['uarm.' + s] - O0['shoulder.' + s]); P['shoulder.' + s] = s0; M['shoulder.' + s] = cl @ R0['shoulder.' + s]; P['uarm.' + s] = ua
        locked = hand is not None and hand[0] == s
        w = np.broadcast_to(hand[2], a.shape) if locked else np.stack([g('ax' + s), g('ay' + s), g('az' + s)], -1)
        # armbågens riktning: runt linjen axel-handled, 0 = rakt ner, + = utåt/bakåt
        ln = un(w - ua); dn = -Z - ln * (ln @ -Z)[:, None]; bk = -(cr @ X); bk = bk - ln * (bk * ln).sum(-1, keepdims=True); e0 = un(dn * .8 + bk * .8); e1 = np.cross(ln, e0) * sg; sw = g('sw' + s)[:, None] * D; pole = e0 * np.cos(sw) + e1 * np.sin(sw)
        el, e = two(ua, w, UARM, FARM, pole); L = np.linalg.norm(w - ua, axis=-1); wr = ua + un(w - ua) * np.minimum(L, (UARM + FARM) * .997)[:, None]; P['gap.' + s] = np.maximum(L - (UARM + FARM) * .985, 0); P['farm.' + s] = el; P['hand.' + s] = wr; M['uarm.' + s] = fr(el - ua, e); M['farm.' + s] = fr(wr - el, e)
        H0 = R0['farm.' + s].T @ R0['hand.' + s]
        if locked: M['hand.' + s] = np.broadcast_to(hand[1], (B, 3, 3)) @ rotv(np.stack([g('wf' + s), 0 * L, g('wd' + s)], -1) * .35); q = quat(H0.T @ np.swapaxes(M['farm.' + s], -1, -2) @ M['hand.' + s])
        else: M['hand.' + s] = M['farm.' + s] @ rot('Y', g('wt' + s)) @ H0 @ rot('Z', g('wd' + s)) @ rot('X', g('wf' + s)); q = quat(H0.T @ np.swapaxes(M['farm.' + s], -1, -2) @ M['hand.' + s])
        q = q * np.sign(q[..., 3:] + 1e-12); P['wtw.' + s] = np.abs(2 * np.arctan2(q[..., 1], q[..., 3])) / D; P['wsw.' + s] = 2 * np.arccos(np.clip(np.hypot(q[..., 1], q[..., 3]), 0, 1)) / D; P['palm.' + s] = wr + vec(M['hand.' + s], [0, .075, .01])
    return M, P


def two(a, t, l1, l2, pole):
    d = t - a; L = np.clip(np.linalg.norm(d, axis=-1), abs(l1 - l2) * 1.02, (l1 + l2) * .999); dn = un(d); e = un(pole - dn * (pole * dn).sum(-1, keepdims=True)); c = np.clip((l1 * l1 + L * L - l2 * l2) / (2 * l1 * L), -1, 1); return a + dn * (l1 * c)[:, None] + e * (l1 * np.sqrt(1 - c * c))[:, None], e


def segdist(a, b, c, d):
    """Minsta avstånd mellan två sträckor, batch."""
    u, v, w = b - a, d - c, a - c; A, B_, C, D_, E_ = (u * u).sum(-1), (u * v).sum(-1), (v * v).sum(-1), (u * w).sum(-1), (v * w).sum(-1); den = A * C - B_ * B_ + 1e-9; s = np.clip((B_ * E_ - C * D_) / den, 0, 1); t = np.clip((B_ * s + E_) / (C + 1e-9), 0, 1); s = np.clip((B_ * t - D_) / (A + 1e-9), 0, 1); return np.linalg.norm(a + u * s[:, None] - c - v * t[:, None], axis=-1)


def cost(T, T0, W, hand):
    M, P = fk(T, hand); c = (((T - T0) / W) ** 2).sum(-1); pen = 0
    for n, (_, _, a, b) in JOINTS.items():
        s, t = measure(n, M); pen = pen + np.maximum(0, s - a + 3) ** 2 + np.maximum(0, t - b + 3) ** 2
    for s in 'LR':
        pen = pen + np.maximum(0, P['wsw.' + s] - 48) ** 2 + .5 * np.maximum(0, P['wtw.' + s] - 70) ** 2 + (P['gap.' + s] * 900) ** 2
        for a, b, d_ in (('thigh.', 'shin.', 'k'), ('uarm.', 'farm.', 'e')): cs = (M[a + s][..., 1] * M[b + s][..., 1]).sum(-1); an = np.arccos(np.clip(cs, -1, 1)) / D; pen = pen + np.maximum(0, an - (132 if d_ == 'k' else 128)) ** 2 + np.maximum(0, (14 if d_ == 'k' else 10) - an) ** 2
    col = 0; hit = lambda a, b, c_, d, r: np.maximum(0, r - segdist(a, b, c_, d)) ** 2
    chest = (P['chest'] - (P['neck'] - P['chest']) * .1, P['chest'] + (P['neck'] - P['chest']) * .62); belly = (P['hips'], P['chest'])
    for s, o in (('L', 'R'), ('R', 'L')):
        fa = (P['farm.' + s] + (P['hand.' + s] - P['farm.' + s]) * .3, P['palm.' + s])
        for q in 'LR': th = (P['thigh.' + q] + (P['shin.' + q] - P['thigh.' + q]) * .25, P['shin.' + q]); col = col + hit(*fa, *th, .150) + hit(*fa, P['shin.' + q], P['foot.' + q], .135) + .5 * hit(*th, *chest, .205 if False else .185)
        col = col + hit(*fa, *chest, .205) + hit(*fa, *belly, .195) + hit(P['uarm.' + s] + (P['farm.' + s] - P['uarm.' + s]) * .5, P['farm.' + s], *chest, .19) + hit(*fa, P['head'], P['top'], .165)
    col = col + hit(P['farm.L'], P['palm.L'], P['farm.R'], P['palm.R'], .13) + hit(P['shin.L'], (P['shin.L'] + P['foot.L']) / 2, P['shin.R'], (P['shin.R'] + P['foot.R']) / 2, .20)
    return c + .25 * pen + 9000 * col * 4


def solve(T0, W, hand=None, it=260):
    T = T0.copy(); m = np.zeros_like(T); v = np.zeros_like(T); n = len(T); st = W * .045; I = np.eye(n); best = (1e18, T)
    for i in range(it):
        h = W * .01; c = cost(np.concatenate([T[None], T + I * h, T - I * h]), T0, W, hand)
        if c[0] < best[0]: best = (c[0], T.copy())
        g = (c[1:n + 1] - c[n + 1:]) / (2 * h) * W; m = .85 * m + .15 * g; v = .95 * v + .05 * g * g; T = T - st * (1 - i / it) ** .7 * 2.2 * m / (np.sqrt(v) + 1e-6)
    return best[1], best[0]


# ---------------------------------------------------------------- stil. a = handledens mål, sw = armbågens läge, up/fw = axel upp/fram, wf/wd/wt = handled, kn = knäets riktning utåt
BASE = dict(p=(-.03, -.02, .77), h=(10, 10, 0), c=(16, 14, 0), l=(68, 2, 0), L=(.17, .42, .86), R=(.06, -.40, .84), swL=20, swR=20, wfL=8, wfR=8, wdL=0, wdR=0, wtL=10, wtR=10, upL=0, upR=0, fwL=6, fwR=6, kn=22, f=.45)
P_ = {
 'idle': dict(p=(-.045, -.05, .865), h=(4, 2, 4), c=(4, 8, -5), l=(24, 4, 0), L=(.13, .20, .86), R=(.12, -.27, .865), kn=16, f=.5),
 'ride': dict(),
 'tuck': dict(p=(-.13, -.01, .60), h=(14, 34, 0), c=(16, 26, 0), l=(72, -4, 0), L=(.34, .32, .66), R=(.26, -.20, .62), swL=30, swR=30, f=.7),
 'carve_heel': dict(p=(-.15, .0, .66), h=(14, 22, 0), c=(20, 14, 0), l=(66, 0, 0), L=(.24, .48, .80), R=(.12, -.46, .92), swR=35),
 'carve_toe': dict(p=(.05, 0, .68), h=(6, 0, 0), c=(12, 12, 0), l=(72, 2, 0), L=(.20, .50, .92), R=(-.02, -.46, .90)),
 'deep_heel': dict(p=(-.21, -.02, .52), h=(18, 26, 0), c=(22, 16, 6), l=(70, -2, 0), L=(.22, .58, .74), R=(-.14, -.52, .62), swR=40, f=.3),
 'deep_toe': dict(p=(.13, .02, .53), h=(4, 10, 0), c=(14, 20, -4), l=(74, -4, 0), L=(.46, .40, .46), R=(-.08, -.56, .92), f=.25),
 'crouch': dict(p=(-.13, -.03, .52), h=(12, 32, 0), c=(18, 18, 0), l=(72, -6, 0), L=(.28, .44, .60), R=(.04, -.50, .68), f=.6),
 'pop': dict(p=(.0, .03, .875), h=(10, 0, 0), c=(12, 4, 0), l=(68, 4, 0), L=(.20, .50, 1.24), R=(.06, -.52, 1.14), upL=10, upR=10, f=.3),
 'air': dict(p=(-.07, 0, .60), h=(10, 24, 0), c=(14, 14, 0), l=(66, 6, 0), L=(.20, .56, .92), R=(-.04, -.56, .94), f=.35),
 'spin_l': dict(p=(-.06, 0, .60), h=(18, 24, 0), c=(30, 12, 0), l=(92, 4, 0), L=(.04, .50, .92), R=(.36, -.10, .86), f=.55),
 'spin_r': dict(p=(-.06, 0, .60), h=(-8, 24, 0), c=(-28, 12, 0), l=(-70, 4, 0), L=(.36, .10, .86), R=(-.06, -.50, .92), f=.55),
 'flip': dict(p=(-.09, 0, .47), h=(4, 40, 0), c=(4, 30, 0), l=(20, 20, 0), L=(.28, .36, .52), R=(.28, -.36, .52), f=.7),
 'grind': dict(p=(-.06, 0, .66), h=(8, 20, 0), c=(18, 12, 0), l=(70, 6, 0), L=(.10, .62, 1.02), R=(-.04, -.60, 1.04), swL=45, swR=45, f=.25),
 'slide': dict(p=(-.09, 0, .61), h=(4, 24, 0), c=(4, 14, 0), l=(6, 8, 0), L=(.20, .60, .98), R=(.16, -.60, 1.0), swL=45, swR=45, f=.25),
 'land': dict(p=(-.15, 0, .48), h=(8, 34, 0), c=(12, 16, 0), l=(66, 0, 0), L=(.32, .50, .62), R=(.10, -.56, .70), f=.3),
 'wobble': dict(p=(-.09, .04, .64), h=(12, 8, 0), c=(14, 0, 10), l=(58, 8, 0), L=(.02, .60, 1.30), R=(.26, -.54, 1.06), swL=50, swR=50, upL=12, f=.05),
 'getup': dict(p=(-.13, -.08, .46), h=(6, 36, 0), c=(8, 20, -12), l=(36, 6, 0), L=(.34, .34, .56), R=(.38, -.46, .22), f=.1),
 # press: höften över änden som ligger mot snön, andra benet långt. press = vilken ände (1 = nos, -1 = svans)
 'nose_press': dict(press=1, p=(-.09, .60, .60), h=(20, 14, -16), c=(18, 10, -4), l=(82, -4, 0), L=(.16, 1.14, .66), R=(-.16, -.06, 1.22), swR=40, upR=12, kn=30, f=.3),
 'tail_press': dict(press=-1, p=(-.09, -.60, .60), h=(2, 12, 18), c=(6, 8, 10), l=(74, 2, 0), L=(.10, -.02, 1.24), R=(-.02, -1.14, .66), swL=40, upL=12, kn=30, f=.3),
 'stoked': dict(p=(-.045, 0, .82), h=(8, 6, 0), c=(8, 2, 0), l=(40, -4, 0), L=(.16, .30, 1.66), R=(.10, -.38, .86), upL=22, swL=30, f=1.0),
}
GX = BW + .006; GZ = .062
def edge(sx, sy=0): return un(np.array([-sx * .42, -sy * .42, -.90])), un(np.array([-sx * .9, -sy * .9, -.42]))  # fingrarna ner, handflatan mot brädan
G = {  # hand, punkt, stil
 'nose': ('L', (0, .752, .098), (0, 1), dict(p=(-.06, .07, .50), h=(12, 30, -10), c=(14, 24, -14), l=(66, 6, 0), R=(-.10, -.58, 1.06), f=.3)),
 'tail': ('R', (0, -.752, .098), (0, -1), dict(p=(-.06, -.07, .50), h=(-2, 30, 10), c=(-10, 24, 14), l=(62, 4, 0), L=(.04, .62, 1.10), f=.3)),
 'melon': ('L', (-GX, .07, GZ), (-1, 0), dict(p=(.01, -.03, .50), h=(20, 18, -4), c=(22, 14, -14), l=(78, 4, 0), R=(.10, -.62, 1.10), kn=18, f=.3)),
 'indy': ('R', (GX, -.06, GZ), (1, 0), dict(p=(-.13, .0, .49), h=(6, 36, 0), c=(4, 24, 8), l=(66, 4, 0), L=(-.02, .62, 1.06), kn=30, f=.3)),
 'method': ('L', (-GX, .15, GZ), (-1, 0), dict(p=(.10, .0, .47), h=(20, -8, -6), c=(26, -4, -22), l=(70, -6, 0), R=(.22, -.56, 1.30), upR=14, kn=14, f=.2)),
 'mute': ('L', (GX, .07, GZ), (1, 0), dict(p=(-.13, .0, .49), h=(10, 36, 0), c=(8, 24, -8), l=(68, 4, 0), R=(-.08, -.62, 1.08), kn=30, f=.3)),
 'stalefish': ('R', (-GX, -.08, GZ), (-1, 0), dict(p=(.02, .03, .50), h=(-14, 18, 4), c=(-18, 14, 14), l=(52, 4, 0), L=(.18, .62, 1.08), kn=18, f=.3)),
 'seatbelt': ('L', (.150, -.42, .070), (1, 0), dict(p=(-.12, -.10, .48), h=(-12, 38, 6), c=(-24, 26, 8), l=(10, 8, 0), R=(-.24, -.52, .98), kn=30, f=.3)),
}
WT = dict(px=.05, py=.05, pz=.05, hy=12, hp=14, hr=10, cy=12, cp=12, cr=10, ly=16, lp=10, lr=12); WA = dict(ax=.09, ay=.09, az=.09, sw=30, up=10, fw=10, wf=22, wd=14, wt=35, kn=14)


def vec_of(s):
    s = {**BASE, **s}; T = np.zeros(len(KEYS)); W = np.zeros(len(KEYS))
    for k, v in zip(KEYS[:12], [*s['p'], *s['h'], *s['c'], *s['l']]): T[IX[k]] = v; W[IX[k]] = WT[k]
    for S in 'LR':
        for k, v in dict(ax=s[S][0], ay=s[S][1], az=s[S][2], sw=s['sw' + S], up=s['up' + S], fw=s['fw' + S], wf=s['wf' + S], wd=s['wd' + S], wt=s['wt' + S], kn=s['kn']).items(): T[IX[k + S]] = v; W[IX[k + S]] = WA[k]
    return T, W, s


def fingers(f):  # 0 = öppen, 1 = knuten näve (grader för knoge, led, tumme)
    return -12 + 78 * f, -14 + 86 * f, -6 + 34 * f


def make(name, spec, grab=None):
    T0, W, s = vec_of(spec); hand = None; FEET.update(press_feet(s['press']) if 'press' in s else FLAT)
    if grab: h, pt, (sx, sy) = grab; y, z = edge(sx, sy); H = fr(y[None], z[None])[0]; hand = (h, H, np.array(pt) - H @ (GRIP * [1, 1, 1]))
    T, c = solve(T0, W, hand); M, P = fk(T[None], hand); M = {k: v[0] for k, v in M.items()}; worst = max(max(a - l[2], b - l[3]) for n, l in JOINTS.items() for a, b in [[float(v[0]) for v in measure(n, {k: v[None] for k, v in M.items()})]])
    err = max(float(P['gap.' + S][0]) for S in 'LR'); f = {S: (.80 if grab and grab[0] == S else s['f']) for S in 'LR'}
    print(f'{name:18s} kostnad {c:7.1f}  led {worst:6.1f}  glapp {err * 1000:4.0f} mm  höft {P["hips"][0].round(2)}  handled {float(P["wsw.L"][0]):.0f}/{float(P["wsw.R"][0]):.0f} vrid {float(P["wtw.L"][0]):.0f}/{float(P["wtw.R"][0]):.0f}', flush=True)
    return dict(M=M, hips=P['hips'][0], f=f)


def mirror(o):
    S = np.diag([1., -1, 1]); N = np.diag([-1., 1, 1]); sw = lambda n: n[:-1] + {'L': 'R', 'R': 'L'}[n[-1]] if n[-2] == '.' else n
    return dict(M={sw(k): S @ v @ N for k, v in o['M'].items()}, hips=o['hips'] * [1, -1, 1], f={'L': o['f']['R'], 'R': o['f']['L']})


def out(o):
    M = {**o['M'], 'root': np.eye(3)}; r = {}
    for b in ORDER:
        if b[:4] in ('fing', 'thum', 'twis'): continue
        r[b] = [round(float(x), 5) for x in quat(M[PARENT[b]].T @ M[b])]
    for S in 'LR':
        a, b, t = fingers(o['f'][S]); L = lambda c: R0[PARENT[c]].T @ R0[c]; sg = 1 if S == 'L' else -1
        r['fing.' + S] = [round(float(x), 5) for x in quat(L('fing.' + S) @ rot('X', a - 0.))]; r['fing2.' + S] = [round(float(x), 5) for x in quat(L('fing2.' + S) @ rot('X', b))]; r['thumb.' + S] = [round(float(x), 5) for x in quat(L('thumb.' + S) @ rotv(np.array([t, 0, -sg * t * .7])))]
    h = o['hips']; return dict(hips=[round(float(v), 5) for v in (h[0], h[2], -h[1])], rot=r)


def specs():
    A = [(n, s, None) for n, s in P_.items()]
    for n, (h, pt, e, s) in G.items():
        A.append(('grab_' + n, s, (h, pt, e)))
        for tn, d in (('a', 1), ('b', -1)):  # tweak: brädan och benen trycks åt ena hållet, överkroppen håller emot
            q = {**BASE, **s}; q['p'] = (q['p'][0], q['p'][1] - .13 * d, q['p'][2] + .03); q['h'] = (q['h'][0] + 14 * d, q['h'][1], q['h'][2] + 16 * d); q['c'] = (q['c'][0], q['c'][1], q['c'][2] - 14 * d); A.append((f'grab_{n}_{tn}', q, (h, pt, e)))
    return A


if __name__ == '__main__':
    want = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []; t = time.time(); path = os.path.join(ROOT, 'data', 'poses.json'); res = {}
    part = next((w for w in want if w.startswith('del')), None); want = [w for w in want if not w.startswith('del')]; A = [a for a in specs() if not want or any(a[0].startswith(w) for w in want)]
    if part: i, n = map(int, part[3:].split('/')); A = A[i::n]
    for n, s, g in A: o = make(n, s, g); res[n] = out(o); res[n + '_sw'] = out(mirror(o))
    if part: json.dump(res, open(os.path.join(ROOT, 'shots', f'poser_{part[3:].replace("/", "_")}.json'), 'w'))
    print('TID', round(time.time() - t, 1), len(A))
