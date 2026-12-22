"""Ansikten byggda av tvärsnitt. Lokalt rum: origo i huvudleden, +x framåt, +y åkarens vänster, +z upp. Meter."""
import numpy as np
from sdf import *

BASE = dict(jaw=0.0, chin=0.0, cheek=0.0, hollow=0.0, fat=0.0, brow=0.0, temple=0.0, eye=1.02, open=1.0, tilt=.10, nose_l=1.0, nose_w=1.0, hump=0.0, lip=1.0, mouth=1.0, long=-.02, ear=1.0, neck=1.0,
            brow_th=1.0, brow_z=0.0, brow_arch=1.0, lash=.40, fem=0.0, smirk=1.0, round=0.0, iris=(.16, .30, .36), skin=0, hair='crop', hair_col=(.10, .055, .03), beard='', stub=.35, freckles=0.0)
FACES = {  # påhittade personer; mått i mm där inget annat sägs
    'Nisse': dict(jaw=.5, cheek=.5, chin=.5, neck=.96, mouth=.96, lip=1.08, eye=1.04, hair='crop', hair_col=(.26, .145, .065), stub=.35),
    'Räkan': dict(jaw=1.0, chin=1.5, cheek=1.2, hollow=.6, nose_l=1.08, nose_w=1.0, hump=.0012, long=0.0, mouth=.98, lip=1.05, eye=1.02, hair='long', hair_col=(.060, .034, .022), iris=(.12, .075, .04), beard='goatee', stub=.75, brow=.6),
    'Tjocke': dict(jaw=5.0, fat=5.0, chin=-1.0, nose_w=1.16, nose_l=.94, open=.90, hair='buzz', hair_col=(.42, .17, .06), beard='full', iris=(.17, .33, .22), neck=1.14, long=-.03, freckles=.5, brow_th=1.05),
    'Vega': dict(jaw=-1.5, chin=-2.0, cheek=1.2, brow=-2.0, eye=1.12, open=1.12, tilt=.17, nose_l=.82, nose_w=.80, lip=1.42, mouth=.84, long=-.05, neck=.86, brow_th=.72, brow_z=.0015, brow_arch=1.6, lash=1.3, fem=1.0, stub=0, hair='bob', hair_col=(.36, .022, .045), iris=(.14, .32, .20), freckles=.35),
    'Dizzy': dict(jaw=2.0, cheek=1.5, nose_w=1.30, nose_l=.95, lip=1.42, mouth=1.05, skin=3, hair='dreads', hair_col=(.022, .015, .012), iris=(.10, .05, .025), beard='chin', stub=.3, neck=1.04, brow_th=1.15),
}
AX = -.012  # lodrät axel som snitten mäts från
# Vågräta snitt, framifrån och bakåt: höjd: [(x, y) ...] i mm
CUT = {  # proportioner uppmätta från ett verkligt huvud, avrundade
    200.5: None,
    184: [(60.5, 0), (57.7, 12), (49, 23), (38, 32.5), (27, 39), (16, 43), (4, 45.5), (-8, 45.5), (-20, 44), (-32.5, 39), (-46.5, 27), (-56, 0)],
    166: [(80, 0), (76, 17), (67, 31.5), (52, 44), (36, 52), (21.5, 58.5), (5.5, 62.5), (-11, 62.5), (-28, 59.5), (-44, 52), (-62, 36), (-73.5, 0)],
    147: [(87.5, 0), (84.5, 17.5), (75.5, 35), (58.5, 49), (41, 58.5), (24, 65), (6.5, 69), (-12, 70), (-30.5, 67), (-50, 59.5), (-69.5, 41), (-82.5, 0)],
    128: [(92, 0), (90, 18), (81, 37), (61.5, 52), (43, 60.5), (24, 67), (6.5, 71.5), (-13, 73.5), (-32.5, 70), (-52, 61.5), (-73.5, 43), (-86.5, 0)],
    118: [(90, 0), (88, 13), (85, 25), (80.5, 37), (62, 52), (43, 60.5), (24, 67), (6.5, 71.5), (-13, 73.5), (-32.5, 70.5), (-52, 62), (-73.5, 43), (-87.5, 0)],
    109: [(86.5, 0), (83, 12), (80, 24), (77, 36.5), (62, 52), (43, 60.5), (24, 66), (6.5, 70.5), (-13, 72.5), (-32.5, 70), (-52, 62), (-73.5, 43), (-87.5, 0)],
    98: [(87, 0), (84, 13), (80, 25), (76.5, 36.5), (62.5, 52), (43, 61), (24, 65), (5.5, 69), (-13, 70), (-32, 67), (-50, 60.5), (-71.5, 42), (-85.5, 0)],
    89: [(89, 0), (86.5, 14), (82, 25), (77.5, 36.5), (64, 53.5), (43.5, 62), (23, 65), (5.5, 67), (-12, 67), (-30.5, 64), (-48, 57.5), (-69.5, 40), (-82.5, 0)],
    79: [(93, 0), (89.5, 14), (85, 25.5), (79.5, 37), (64, 53), (43, 61), (23, 64), (5.5, 64.5), (-11, 63), (-29, 60), (-44.5, 54), (-65, 37), (-76, 0)],
    67: [(96.5, 0), (92, 13), (86.5, 25), (79.5, 36.5), (62, 51.5), (42, 59.5), (22, 62), (5.5, 61.5), (-10, 59), (-26, 56), (-41, 49), (-58.5, 33.5), (-69.5, 0)],
    56: [(96.5, 0), (92.5, 12), (86, 24), (78, 35.5), (60.5, 50), (41, 58), (21.5, 60), (5, 58), (-10, 56), (-25, 53), (-38, 45.5), (-55, 31.5), (-66, 0)],
    42: [(93.5, 0), (90.5, 11), (84.5, 22), (75.5, 33.5), (58, 47.5), (39, 55), (20.5, 56.5), (4.5, 55), (-9, 53), (-23, 50), (-36, 43.5), (-52, 30), (-63, 0)],
    30: [(91, 0), (87.5, 12), (81.5, 22.5), (72, 32), (54.5, 43.5), (35.5, 49.5), (18.5, 50.5), (4.5, 50), (-9, 48), (-20, 45), (-33, 39), (-48, 26), (-58, 0)],
    16: [(93, 0), (89, 11), (80, 20.5), (67, 29.5), (48.5, 38), (31, 43), (16, 44.5), (3, 47), (-9, 50), (-23, 49), (-36, 43.5), (-52, 30), (-62, 0)],
    4: [(88, 0), (83, 10), (73, 18), (60, 25.5), (43, 32.5), (28, 36.5), (14, 38), (3, 44), (-9, 49.5), (-23, 49.5), (-37, 44.5), (-53, 31), (-63.5, 0)],
    -8: [(76, 0), (72, 9), (62, 16), (50, 22), (37, 27), (24, 30), (12, 31), (3, 42), (-9, 49), (-23, 50), (-38, 45.5), (-55, 31.5), (-65.5, 0)],
}


def spline(x, y, xi, clamp=True):
    """Kubisk spline med vågräta ändar (clamp) längs axel 0."""
    x = np.asarray(x, float); y = np.asarray(y, float); n = len(x); h = np.diff(x); A = np.zeros((n, n)); B = np.zeros(y.shape); dy = np.diff(y, axis=0) / h.reshape(-1, *[1] * (y.ndim - 1))
    for i in range(1, n - 1): A[i, i - 1] = h[i - 1]; A[i, i] = 2 * (h[i - 1] + h[i]); A[i, i + 1] = h[i]; B[i] = 6 * (dy[i] - dy[i - 1])
    if clamp: A[0, 0] = 2 * h[0]; A[0, 1] = h[0]; B[0] = 6 * dy[0]; A[-1, -1] = 2 * h[-1]; A[-1, -2] = h[-1]; B[-1] = -6 * dy[-1]
    else: A[0, 0] = A[-1, -1] = 1
    M = np.linalg.solve(A, B.reshape(n, -1)).reshape(y.shape); xi = np.asarray(xi, float); i = np.clip(np.searchsorted(x, xi) - 1, 0, n - 2)
    sh = (-1, *[1] * (y.ndim - 1)); a = ((x[i + 1] - xi) / h[i]).reshape(sh); b = 1 - a; hh = (h[i] ** 2 / 6).reshape(sh)
    return a * y[i] + b * y[i + 1] + ((a ** 3 - a) * M[i] + (b ** 3 - b) * M[i + 1]) * hh


TH = np.linspace(0, np.pi, 361); ZZ = np.arange(-8, 200.51, .5)


def _table():
    zs = sorted(CUT); rows = []
    for z in zs:
        if CUT[z] is None: rows.append(np.zeros(len(TH))); continue
        c = np.array(CUT[z], float); c[:, 0] -= AX * 1000; th = np.arctan2(c[:, 1], c[:, 0]); rows.append(spline(th, np.hypot(*c.T), TH) ** 2)
    return spline(zs, np.array(rows), ZZ, False)  # radien i kvadrat: hjässan blir rund


_R2 = _table(); _DZ = np.gradient(_R2, .5, axis=0) * 1e-3  # (mm^2 per mm) -> m
smooth = lambda a, b, v: (lambda t: t * t * (3 - 2 * t))(np.clip((v - a) / (b - a), 0, 1))
bump = lambda v, c, w: np.exp(-((v - c) / w) ** 2)


def both(p, F=None):
    q = p.copy()
    if F: y = q[:, 1]; q[:, 2] = q[:, 2] - F['smirk'] * (.0017 * smooth(.010, .030, y) * bump(q[:, 2], .041, .010) + .0017 * smooth(-.012, -.034, y) * bump(q[:, 2], .1245, .0075)) * smooth(.03, .06, q[:, 0])
    q[:, 1] = np.abs(q[:, 1]); return q


def params(name_or_dict): return {**BASE, **(FACES[name_or_dict] if isinstance(name_or_dict, str) else name_or_dict)}


def unlong(F, z):  # verklig höjd -> höjden som snitten, näsan och munnen är ritade i
    z = np.where(z < .10, .10 - (.10 - z) / (1 + F['long']), z); z = np.where(z > .118, .118 + (z - .118) / 1.08, z); return np.interp(z, [-.20, -.020, -.004, .012, .0255, .0405, .0565, .071, .086, .104, .3], [-.197, -.015, .001, .016, .034, .0478, .0665, .079, .0895, .104, .3])


def eye(F): R = .0140 * F['eye']; return np.array([.0815 - R, .0322, .1090], np.float32), R


def upper(F, az):
    u = np.clip((az + .98) / 2.02, 0, 1); return .37 * F['open'] * np.maximum(np.sin(np.pi * u ** .80), 0) ** .66 - .07


def lids(F, q):
    """(avstånd till ögonspringan, vinkel, höjdvinkel, övre och undre lockkant)."""
    c, R = eye(F); e = q - c; az = np.arctan2(e[:, 1], np.maximum(e[:, 0], 1e-4)); el = np.arctan2(e[:, 2], np.maximum(np.hypot(e[:, 0], e[:, 1]), 1e-4)) - F['tilt'] * az
    az = az.astype(float); el = el.astype(float); u = np.clip((az + .98) / 2.02, 0, 1); sn = lambda k: np.maximum(np.sin(np.pi * u ** k), 0)  # 0 = inre ögonvrån, 1 = yttre
    up = upper(F, az); lo = -.34 * F['open'] ** .5 * sn(1.22) ** .85 - .07 + .03 * u
    out = np.maximum(-.98 - az, az - 1.04); d = np.maximum(np.maximum(el - up, lo - el), out) * R
    return d, az, el, up, lo, u


def mouth(F, y, z):
    """Läpparnas gränser: mittlinje, över- och underkant, halva bredden."""
    w = .0262 * F['mouth']; t = np.clip(np.abs(y) / w, 0, 1); L = F['lip']
    m = .0478 + .0006 * np.cos(np.clip(np.abs(y) / .009, 0, 1) * np.pi) * -1 + .0007 * t ** 3
    hu = (.0060 * L) * (1 - t ** 2.0) ** .85 * (1 + .13 * bump(np.abs(y), .0055, .0034) - .16 * bump(y, 0, .0030)); hl = .0088 * L ** .8 * (1 - t ** 2.6) ** .9
    return m, m + hu, m - hl, w, t


def relief(F, y, z):
    """Det som skjuter framåt ur grundformen: näsa, läppar, bryn. y >= 0."""
    d = 0
    # ögonbrynsbågen
    by = .1245 + .006 * smooth(0, .030, y) - .010 * smooth(.034, .055, y); d = d + (.0020 + .0011 * F['brow']) * bump(z, by, .0085) * smooth(.004, .016, y) * smooth(.058, .044, y)
    # näsan: höjd över ansiktet och bredd nedåt
    s = np.clip((.1215 - z) / (.1215 - .0660), 0, 1); L = F['nose_l']
    H = np.interp(s, [0, .10, .22, .38, .55, .70, .80, .87, .93, .97, 1], np.array([0, .0022, .0052, .0092, .0136, .0174, .0192, .0186, .0142, .0075, 0]))
    H = _soft(s, L, F['hump']); W = np.interp(s, [0, .2, .45, .7, .85, 1], [.0085, .0098, .0125, .0158, .0172, .0165]) * (.45 + .55 * F['nose_w']); top = np.interp(s, [0, .25, .55, .78, .9, 1], [.0030, .0026, .0030, .0046, .0048, .0040]) * (.6 + .4 * F['nose_w'])
    u = np.clip((y - top * .45) / (W - top * .45), 0, 1); prof = 1 - u ** 1.35 * (2.35 - 1.35 * u ** .9) ** 1.0; prof = np.clip(1 - u, 0, 1) ** .15 * np.exp(-(np.maximum(y - top * .15, 0) / (W * .60)) ** 2 * 1.0) * smooth(1.35, .80, y / (W * 1.15))
    d = d + H * prof
    # filtrum och överläppens volym
    d = d - .0011 * bump(y, 0, .0030) * smooth(.0535, .0575, z) * smooth(.068, .063, z) + .0008 * bump(y, .0060, .0030) * smooth(.052, .056, z) * smooth(.068, .062, z)
    # läpparna
    m, a, b, w, t = mouth(F, y, z); K = F['lip'] ** .6
    v = np.clip((z - m) / np.maximum(a - m, 1e-5), 0, 1); on = (z >= m) & (z <= a) & (t < 1); up = np.sqrt(np.clip(1 - ((v - .42) / .60) ** 2, 0, 1)); d = d + np.where(on, .0032 * K * np.sin(np.pi * np.clip(.22 + .78 * v, 0, 1)) ** .9 * (1 - t ** 2.2), 0)
    v = np.clip((m - z) / np.maximum(m - b, 1e-5), 0, 1); on = (z < m) & (z >= b) & (t < 1); lo = np.sqrt(np.clip(1 - ((v - .46) / .56) ** 2, 0, 1)); d = d + np.where(on, .0044 * K * np.sin(np.pi * np.clip(.20 + .80 * v, 0, 1)) ** .85 * (1 - t ** 2.4), 0)
    d = d - .0026 * np.exp(-((z - m) / .0011) ** 2) * smooth(1.06, .92, np.abs(y) / w)
    d = d - .0007 * bump(np.abs(y), w + .0014, .0038) * bump(z, .0476, .0050)  # mungipa
    # skrattlinje, mjuk
    ny = .0195 + (.075 - z) * .42; d = d - .0005 * bump(y, ny, .0045) * smooth(.050, .058, z) * smooth(.080, .072, z)
    return d


_S = np.linspace(0, 1, 401)
_H0 = np.interp(_S, [0, .09, .2, .36, .54, .70, .79, .86, .915, .955, 1], np.array([0, 1.4, 4.2, 8.6, 13.4, 17.6, 19.6, 19.2, 15.8, 8.8, 1.0]) * .001)
_k = np.exp(-(np.arange(-14, 15) / 6.0) ** 2); _H0 = np.convolve(np.pad(_H0, 14, 'edge'), _k / _k.sum(), 'valid')


def _soft(s, L, hump): return np.interp(s, _S, _H0 * (1 + (L - 1) * smooth(.15, .8, _S)) + hump * bump(_S, .36, .16))


def curve(P, n):
    """Mjuk kurva genom punkterna, n prov."""
    P = np.asarray(P, float); t = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; return spline(t, P, np.linspace(0, t[-1], n), False)


class Ear:
    """Ytteröra i mm: u framåt, v utåt, w uppåt. Läget och lutningen mäts från huvudets yta så att det växer ur den."""
    HELIX = [(2, 2.0, -1), (7, 1.0, 5), (10.5, 1.0, 12), (9.5, 2.2, 20), (3.5, 3.8, 26), (-5, 4.8, 28), (-13, 5.4, 24.5), (-17.5, 5.6, 16), (-18, 5.2, 6), (-15.5, 4.4, -4), (-11.5, 3.2, -13), (-7, 2.2, -20)]
    ANTI = [(3.5, 1.6, 15), (-3, 3.0, 13), (-8.5, 4.0, 6), (-9.5, 4.2, -2), (-7.5, 3.8, -9), (-2.5, 3.0, -13.5)]

    def __init__(self, f, F):
        self.s = F['ear'] * 1.0; x0, z0 = -.0060, .0880

        def y(x, z):
            a, b = .02, .12
            for _ in range(22): m = (a + b) / 2; a, b = (m, b) if f(np.array([[x, m, z]], np.float32))[0] < 0 else (a, m)
            return a
        up = np.array([-.17, np.clip((y(x0, z0 + .024) - y(x0, z0 - .020)) / .044 + .06, -.1, .45), 1.0]); up /= np.linalg.norm(up); sl = np.clip((y(x0 + .012, z0) - y(x0 - .012, z0)) / .024, -.4, .4); g = np.arctan(sl) - .40
        fw = np.array([np.cos(g), np.sin(g), 0]); fw -= up * (fw @ up); fw /= np.linalg.norm(fw); self.B = np.stack([fw, np.cross(up, fw), up], 1).astype(np.float32); self.o = np.array([x0, y(x0, z0) + .0002, z0], np.float32)
        self.h = curve(self.HELIX, 30); self.a = curve(self.ANTI, 16)

    def add(self, q, d):
        m = np.linalg.norm(q - self.o, axis=1) < .046
        if not m.any(): return d
        p = ((q[m] - self.o) @ self.B / self.s * 1000).astype(np.float32); tube = lambda c, r: np.min([cap(p, c[i], c[i + 1], r[i], r[i + 1]) for i in range(len(c) - 1)], axis=0)
        e = ell(p, (-3.8, 2.6, 8.5), (14.0, 2.6, 18.6)); e = smin(e, ell(p, (-4.0, 2.0, -7), (11.0, 1.9, 13.0)), 4)  # brosket
        e = smin(e, ell(p, (-2.5, -3.5, 2.0), (10.5, 7.5, 17.0)), 4)  # fästet mot skallen
        e = smin(e, ell(p, (-1.5, 1.0, -21.0), (6.8, 2.9, 7.8)), 5)  # örsnibb
        e = sub(e, ell(p, (-3.5, 7.4, 13.0), (11.0, 3.5, 11.0)), 2.5)  # fåran innanför kanten
        e = smin(e, tube(self.a, np.linspace(1.5, 2.2, len(self.a))), 3.0); e = sub(e, ell(p, (.2, 5.2, -3.0), (6.6, 7.0, 8.6)), 2.0)  # öronmusslan
        e = smin(e, tube(self.h, np.interp(np.linspace(0, 1, len(self.h)), [0, .25, .6, 1], [1.5, 2.1, 2.2, 1.7])), 1.6)
        e = smin(e, ell(p, (8.2, 2.0, -4.5), (3.0, 2.8, 4.8)), 2.5); e = smin(e, ell(p, (-1.0, 3.0, -13.5), (3.4, 2.0, 2.4)), 2.5)
        e = sub(e, ell(p, (4.0, .5, -5.0), (2.6, 6.0, 3.2)), 1.5)  # hörselgången
        d = d.copy(); d[m] = smin(d[m], e * self.s * .001, .0042); return d


def head_sdf(F, ears=True):
    F = params(F); c, R = eye(F); w = F['nose_w']

    ear = Ear(head_sdf(F, False)[0], F) if ears else None

    def f(p):
        p = np.asarray(p, np.float32); q = both(p, F); q[:, 2] = unlong(F, q[:, 2]); x, y, z = q.T.astype(float)
        front = smooth(.045, .065, x); X = x - relief(F, y, z) * front
        r = np.hypot(X - AX, y); th = np.arctan2(y, X - AX); zi = np.clip((z * 1000 + 8) * 2, 0, len(ZZ) - 1.001); ti = th / np.pi * 360; i = zi.astype(int); j = np.clip(ti.astype(int), 0, 359); a = zi - i; b = ti - j
        R2 = (_R2[i, j] * (1 - a) + _R2[i + 1, j] * a) * (1 - b) + (_R2[i, j + 1] * (1 - a) + _R2[i + 1, j + 1] * a) * b
        g = np.degrees(th); mm = z * 1000; rr = np.sqrt(np.maximum(R2, 0))
        rr = rr - 1.0 * bump(g, 30, 13) * bump(mm, 26, 20) + .8 * bump(g, 38, 16) * bump(mm, 92, 15) + F['round'] * bump(g, 50, 24) * bump(mm, 50, 24) + F['jaw'] * bump(g, 62, 34) * smooth(78, 40, mm) + F['chin'] * bump(g, 0, 16) * bump(mm, 14, 16) + F['cheek'] * bump(g, 38, 17) * bump(mm, 94, 11) - F['hollow'] * bump(g, 40, 17) * bump(mm, 62, 16)
        rr = rr + F['fat'] * (bump(g, 42, 30) * bump(mm, 52, 30) + .7 * bump(g, 70, 34) * bump(mm, 30, 26)) + F['fem'] * (1.6 * bump(g, 28, 16) * bump(mm, 80, 13) + 1.2 * bump(g, 0, 40) * bump(mm, 152, 20))
        rq = np.where(R2 > 0, rr * rr, R2) * 1e-6; d = (r * r - rq) / np.sqrt(4 * np.maximum(r * r, np.maximum(rq, 0)) + _DZ[i, j] ** 2 + 1e-8); d = d + (ell(q, (.0024, 0, .1300), (.0885, .0725, .0706)) - d) * smooth(.1800, .1910, z)
        jl = np.interp(x, [-.06, -.030, -.004, .012, .035, .060, .080, .1], [-.25, -.10, .030, .0205, .0110, .0035, .0010, .0020]) - F['fat'] * .0007
        d = smax(d, (jl - z) * np.interp(x, [-.05, -.004, .01], [.25, .45, .92]), .020)  # käklinjen
        # ögonhåla, ögonlock med veck, springa
        d = sub(d, ell(q, (.0920, .0315, .1125), (.0135, .0190, .0100)), .010)
        op, az, el, up, lo, u = lids(F, q); ball_ = ball(q, c, R + .0019).astype(float)
        shell = np.maximum(ball_, c[0] + .0015 - x); d = smin(d, shell, .0050)
        fold = np.maximum(np.maximum(np.abs(el - up - .30 - .04 * u) * R - .0006, np.abs(ball_) - .0012), np.abs(az) * R - .0130); d = sub(d, fold, .0042)
        bag = np.maximum(np.maximum(np.abs(el - lo + .34) * R - .0002, np.abs(ball_) - .0006), np.abs(az) * R - .0110); d = sub(d, bag, .0) if False else d
        d = np.where(x > c[0] + .001, sub(d, np.maximum(op, ball(q, c, R + .008)), .0009), d)
        # näsvingar och näsborrar
        L = F['nose_l']; al = ell(q, (.0935 + .003 * (L - 1) * 5, .0122 * (.35 + .65 * w), .0735), (.0112, .0068 * (.5 + .5 * w), .0076)); d = np.where(x > .06, smin(d, al, .0085 + .009 * max(w - 1, 0)), d)
        tip = ell(q, (.1035 + .0170 * (L - 1), 0, .0775), (.0095, .0088 * (.5 + .5 * w), .0082)); d = np.where(x > .06, smin(d, tip, .010), d); nb = ell(q, (.0990 + .012 * (L - 1), .0066 * w, .0655), (.0072, .0032 * w, .0046)); d = sub(d, nb, .0030)
        if ears: d = ear.add(q, d)
        # hals
        k = F['neck']; nk = cap(q * np.array([1, 1.12, 1], np.float32), (-.024, 0, -.13), (-.013, 0, .045), .0565 * k, .0555 * k); nk = smin(nk, cap(q, (-.022, .0500 * k, .058), (.0220, .0140, -.092), .0120 * k - .0035 * F['fem'], .0095 * k - .0035 * F['fem']), .018 + .008 * F['fem'])
        nk = smin(nk, cap(q, (-.040, .012, .060), (-.070, .080, -.125), .026 * k, .028 * k), .050)  # kappmuskeln
        nk = smin(nk, cap(q, (-.038, 0, .055), (-.066, 0, -.125), .034 * k, .034 * k), .040)
        if not F['fem']: nk = smin(nk, ell(q, (.0300 * k, 0, -.034), (.0085, .0075, .0120)), .016)
        return smin(d, nk, .014 + .0012 * F['fat'])
    return f, F


_SK = {}


def _skull(F):
    k = repr(sorted((a, b) for a, b in F.items() if a not in ('hair_col', 'iris')))
    if k not in _SK: _SK[k] = head_sdf(F, False)[0]
    return _SK[k]


SKIN = [(.66, .385, .265), (.58, .325, .205), (.52, .29, .175), (.27, .135, .078), (.13, .062, .038)]


def paint(F, p):
    """Målad hud: linjär färg per punkt plus masker för skäggstubb och hårbotten."""
    F = params(F); q = both(np.asarray(p, np.float32), F); q[:, 2] = unlong(F, q[:, 2]); x, y, z = q.T.astype(float); pn = np.asarray(p)
    base = np.array(SKIN[F['skin']]); dark = F['skin'] >= 3; g = lambda c, r: np.exp(-(((q - np.array(c)) / np.array(r)) ** 2).sum(1)); mix = lambda a, b, t: a * (1 - t[:, None]) + np.asarray(b) * t[:, None]
    c, R = eye(F); op, az, el, up, lo, u = lids(F, q); near = smooth(.0050, .0026, np.linalg.norm(q - c, axis=1) - R) * (x > c[0])
    col = np.tile(base, (len(q), 1)); warm = base * np.array([1.02, .62, .55]); deep = base * np.array([.62, .44, .38])
    red = .55 * g((.076, .040, .080), (.03, .020, .017)) + .65 * g((.108, 0, .076), (.014, .014, .011)) + .6 * g((-.02, .085, .095), (.03, .02, .04)) + .30 * g((.088, 0, .014), (.02, .02, .012))
    col = mix(col, warm, np.clip(red, 0, 1) * (.8 if not dark else .5))
    sh = .42 * g((.080, .020, .1135), (.02, .010, .009)) + .34 * g((.082, .034, .1195), (.02, .020, .0050)) + .20 * g((.082, .030, .0965), (.02, .016, .0040)) + .30 * g((.095, .0185, .076), (.014, .0030, .010)) + .34 * g((.092, 0, .0355), (.014, .017, .0036)) + .50 * g((.058, .048, .064), (.026, .014, .015)) + .26 * g((.06, .034, .022), (.03, .012, .014)) + .45 * smooth(.012, -.012, z) * smooth(-.03, .02, x) + .22 * g((.05, .06, .13), (.03, .014, .025))
    col = mix(col, deep, np.clip(sh, 0, .8)); hi = .22 * g((.112, 0, .094), (.02, .0032, .016)) + .16 * g((.078, .036, .0905), (.02, .014, .005)) + .14 * g((.092, 0, .150), (.02, .03, .016)); col = col * (1 + hi[:, None]) * (1 + .045 * fbm(pn, 60, 3, 3) + .05 * fbm(pn, 420, 2, 9))[:, None]
    if F['freckles']: col = mix(col, base * np.array([.60, .42, .34]), F['freckles'] * smooth(.35, .75, value_noise(pn, 330, 77)) * np.clip(g((.085, .025, .086), (.03, .032, .014)), 0, 1))
    m, a, b, w, t = mouth(F, y, z); lip = smooth(0, .0010, a - z) * smooth(0, .0014, z - b) * smooth(1.0, .93, y / w) * (x > .06); lc = base * np.array([.80, .50, .48]) if not F['fem'] else base * np.array([.82, .36, .38]); lc = lc if not dark else base * np.array([1.05, .72, .74])
    col = mix(col, lc * 1.0, lip * .85); col = mix(col, deep * .35, np.exp(-((z - m) / .0009) ** 2) * smooth(1.03, .94, y / w) * (x > .06) * .9)
    # ögonbryn: strån som lutar utåt
    ar = F['brow_arch']; t = np.clip((y - .0105) / .0415, 0, 1); line = .1238 + F['brow_z'] + .0052 * ar * np.sin(np.pi * t ** 1.05 * .82) - .0010 * ar * t; th = .0046 * F['brow_th'] * np.interp(t, [0, .12, .55, 1], [.75, 1, .85, .22])
    wob = .0009 * value_noise(pn, 420, 41); st = .62 + .38 * np.sin((y * .55 + (z - line) * (1.6 - 2.4 * t)) * 5200 + 3 * value_noise(pn, 260, 4)); e = np.abs(z - line + wob) / th
    brow = smooth(1.12, .62, e + .22 * (1 - st)) * smooth(.0092, .0128, y + wob) * smooth(.0530, .0505, y) * (x > .035); hc = np.array(F['hair_col']); bc = np.minimum(hc * .45, .085)
    col = mix(col, bc, np.clip(brow * (.72 + .28 * st), 0, 1) * .94)
    # mörk franskant
    lash = near * (smooth(.0020, .0004, op) * smooth(.0, .06, el - (up + lo) / 2) * smooth(-.95, -.4, az)); col = mix(col, (.018, .012, .010), np.clip(lash * (.62 + .3 * F['lash']), 0, 1)); col = mix(col, deep * .7, near * smooth(.0014, .0002, op) * .55); col = mix(col, deep * .72, near * np.exp(-((el - up - .32) / .07) ** 2) * smooth(.75, .5, np.abs(az)) * .6)
    # stubb och hårbotten
    jaw = smooth(.040, .032, z - .55 * np.maximum(y - .022, 0) - .0 * x); mus = smooth(.0670, .0630, z) * smooth(.034, .026, y) * smooth(.040, .046, z); side = smooth(.105, .080, z) * smooth(.050, .056, y) * smooth(-.012, .002, x) * smooth(.036, .024, x)
    und = -.022 + .92 * np.maximum(.055 - x, 0)  # halslinjen följer käken
    ck = .036 + .46 * np.maximum(y - .024, 0) + 1.0 * np.maximum(y - .046, 0); jaw = smooth(ck + .005, ck - .004, z) * smooth(-.002, .010, x - .10 * (z - .02)); side = smooth(.106, .094, z) * smooth(.050, .056, y) * smooth(-.001, .005, x) * smooth(.025, .016, x - .30 * np.maximum(.075 - z, 0)) * (z > .03)
    mus = smooth(.0672, .0640, z + .10 * np.maximum(y - .010, 0)) * smooth(.036, .031, y) * smooth(.030, .040, z) * smooth(.024 * (z < .046), .024 * (z < .046) + .002, y)
    beard = np.maximum(np.maximum(jaw, mus), side) * smooth(und - .006, und + .006, z) * (1 - lip); n = np.clip(value_noise(pn, 900, 21) * 1.2 + .55, 0, 1); col = mix(col, bc * .8 + base * .12, beard * F['stub'] * n * .8)
    g_ = np.degrees(np.arctan2(y, x - AX)); hl = np.interp(g_, [0, 22, 38, 50, 60, 70, 78, 88, 98, 110, 125, 150, 180], [0.1646, 0.1663, 0.1621, 0.1513, 0.1397, 0.1181, 0.096, 0.104, 0.1, 0.076, 0.05, 0.032, 0.028]); scalp = smooth(.0040, .0015, _skull(F)(p)) * smooth(-.0035, .0055, z - hl + .0030 * value_noise(pn, 240, 31))
    col = mix(col, hc * .40 + base * .03, scalp * .94)
    return dict(col=np.clip(col, 0, 1), beard=beard, scalp=scalp, lip=lip)
