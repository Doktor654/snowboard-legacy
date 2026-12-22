"""Ansikten: ett grundhuvud (base_head.npz) som formas om mjukt till olika personer. +x framåt, +y vänster, +z upp, meter."""
import os
import numpy as np
import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from sdf import value_noise, fbm
from head import smooth, bump, spline

HERE = os.path.dirname(os.path.abspath(__file__)); un = lambda v: v / (np.linalg.norm(v, axis=-1, keepdims=True) + 1e-9); mm = lambda *a: np.array(a, float) * .001
# Omformningar i mm: push = (mitt, räckvidd, flytt), size = (mitt, räckvidd, skala). Allt speglas.
EYE = (68, 28, 103); NOSE = (100, 0, 74); LIPS = (92, 0, 41)
PEOPLE = {
    'Nisse': dict(eye=1.13, push=[((20, 56, 22), (34, 26, 22), (0, 1.8, 0)), ((92, 0, 4), (16, 18, 14), (1.5, 0, -.5))], size=[(NOSE, (22, 20, 24), (.93, .97, .97)), (LIPS, (18, 30, 14), (1.05, .98, 1.10))],
                  skin=(.60, .335, .225), hair='crop', hair_col=(.26, .145, .065), iris=(.13, .27, .36), beard='', stub=.30),
    'Räkan': dict(eye=1.08, push=[((62, 46, 52), (24, 20, 20), (0, -2.6, 0)), ((94, 0, 2), (18, 20, 18), (1.5, 0, -4.5)), ((104, 0, 92), (16, 10, 15), (2.0, 0, 0)), ((66, 46, 86), (20, 18, 13), (1, 1.4, 0))], size=[(NOSE, (24, 20, 28), (1.12, .98, 1.08))],
                  skin=(.56, .32, .215), hair='long', hair_col=(.060, .034, .022), iris=(.12, .075, .04), beard='goatee', stub=.75),
    'Tjocke': dict(eye=1.06, push=[((45, 54, 40), (44, 30, 32), (0, 6.0, 0)), ((70, 34, 58), (26, 20, 24), (2.5, 1.5, 0)), ((50, 0, -14), (40, 40, 18), (3, 0, -5)), ((0, 58, 20), (50, 30, 34), (0, 4.5, 0))], size=[(NOSE, (24, 22, 22), (.98, 1.16, .98))], neck=1.12,
                   skin=(.64, .355, .25), hair='buzz', hair_col=(.42, .17, .06), iris=(.15, .30, .20), beard='full', stub=.2, freckles=.5),
    'Vega': dict(eye=1.20, push=[((30, 54, 16), (44, 30, 26), (0, -4.0, 1.5)), ((94, 0, 0), (18, 26, 16), (-2.0, 0, 3.0)), ((92, 24, 118), (16, 24, 10), (-1.6, 0, 1.0)), ((80, 36, 74), (22, 16, 16), (1.6, .8, 1.0)), ((90, 0, 150), (24, 40, 24), (1.5, 0, 0))], size=[(NOSE, (24, 22, 24), (.84, .82, .90)), (LIPS, (18, 28, 13), (1.18, .94, 1.30))], neck=.86, fem=1.0,
                 skin=(.64, .37, .265), hair='bob', hair_col=(.36, .022, .045), iris=(.12, .30, .18), beard='', stub=0, freckles=.35),
    'Dizzy': dict(eye=1.10, push=[((64, 48, 86), (22, 20, 13), (1.2, 1.6, 0)), ((20, 56, 20), (34, 26, 22), (0, 1.6, 0))], size=[(NOSE, (22, 24, 20), (.94, 1.24, .97)), (LIPS, (20, 32, 15), (1.14, 1.05, 1.32))],
                  skin=(.215, .105, .060), hair='dreads', hair_col=(.022, .015, .012), iris=(.10, .05, .025), beard='chin', stub=.3),
}
BASE = dict(eye=1.1, push=[], size=[], neck=1.0, fem=0.0, smirk=1.0, freckles=0.0, stub=0.0)


def person(n): return {**BASE, **PEOPLE[n]} if isinstance(n, str) else {**BASE, **n}


def warp(P, p):
    """Grundens punkter -> personens. Gäller även hår, skägg, ögon och fransar."""
    p = np.asarray(p, float); o = p.copy(); q = p.copy(); sg = np.sign(p[:, 1]); q[:, 1] = np.abs(q[:, 1]); d = np.zeros_like(q)
    g = lambda c, r: np.exp(-(((q - mm(*c)) / mm(*r)) ** 2).sum(1))[:, None]
    for c, r, m in P['push']: d += g(c, r) * mm(*m)
    for c, r, s in P['size']: d += g(c, r) * (np.array(s) - 1) * (q - mm(*c))
    e = np.linalg.norm((q - mm(*EYE)) / mm(26, 17, 14), axis=1); d += (smooth(1.55, .75, e) * (P['eye'] - 1))[:, None] * (q - mm(*EYE))
    k = smooth(.012, -.030, p[:, 2]) * smooth(.075, .045, p[:, 0]); d[:, 1] += (P['neck'] - 1) * k * q[:, 1]; d[:, 0] += (P['neck'] - 1) * k * (q[:, 0] + .012)
    d[:, 1] *= sg; o = p + d; o[:, 2] += P['smirk'] * .0014 * smooth(.008, .024, p[:, 1]) * bump(p[:, 2], .0415, .011) * smooth(.05, .07, p[:, 0]); o[:, 2] += P['smirk'] * .0012 * smooth(-.012, -.032, p[:, 1]) * bump(p[:, 2], .121, .008) * smooth(.04, .06, p[:, 0]); return o


class Base:
    def __init__(self, level=1):
        d = np.load(os.path.join(HERE, 'base_head.npz')); f = [[i for i in r if i >= 0] for r in d['q'].tolist()]
        me = bpy.data.meshes.new('bas'); me.from_pydata(d['v'].tolist(), [], f); o = bpy.data.objects.new('bas', me); bpy.context.scene.collection.objects.link(o); m = o.modifiers.new('S', 'SUBSURF'); m.levels = m.render_levels = level
        e = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); n = len(e.vertices); self.v = np.empty(n * 3, np.float32); e.vertices.foreach_get('co', self.v); self.v = self.v.reshape(-1, 3).astype(float); self.n = np.empty(n * 3, np.float32); e.vertex_normals.foreach_get('vector', self.n); self.n = self.n.reshape(-1, 3).astype(float)
        q = np.empty(len(e.loops), np.int32); e.loops.foreach_get('vertex_index', q); self.q = q.reshape(-1, 4) if level else np.array([r if len(r) == 4 else r + r[-1:] for r in f]); bpy.data.objects.remove(o); self.tree = BVHTree.FromPolygons(self.v.tolist(), self.q.tolist())
        # öronen: det som sticker ut utanför skallens sida
        x, y, z = self.v.T; side = np.interp(z, [.045, .060, .079, .089, .098, .109, .118], [.0590, .0605, .0650, .0680, .0705, .0735, .0745]); self.ear = (x < .014) & (x > -.036) & (z > .050) & (z < .116) & (np.abs(y) > side)

        w = self.v.copy(); w[self.ear, 1] = np.sign(w[self.ear, 1]) * side[self.ear] * .99; self.flat = w; self.skull = BVHTree.FromPolygons(w.tolist(), self.q.tolist())

    def dist(self, p):
        """Avstånd och riktning ut från skallen (utan öron)."""
        p = np.asarray(p, float); r = [self.skull.find_nearest(Vector(a)) for a in p]; c = np.array([a[0][:] for a in r]); fn = np.array([a[1][:] for a in r]); o = p - np.stack([np.zeros(len(p)) - .005, 0 * p[:, 1], np.minimum(p[:, 2], .115)], 1); o /= np.linalg.norm(o, axis=1, keepdims=True) + 1e-9
        fn *= np.sign((fn * o).sum(1, keepdims=True) + 1e-9); d = p - c; s = np.where((d * o).sum(1) < 0, -1.0, 1.0); L = np.linalg.norm(d, axis=1); n = d * s[:, None] / np.maximum(L, 1e-9)[:, None]; k = np.clip(L / .003, 0, 1)[:, None]; n = n * k + fn * (1 - k); return L * s, n / (np.linalg.norm(n, axis=1, keepdims=True) + 1e-9)

    def out(self, d, c=(-.004, 0, .112)):
        """Skallens yta i riktningen d från mitten."""
        return np.array([self.skull.ray_cast(Vector(np.array(c) + np.array(a) / np.linalg.norm(a) * .25), Vector(-np.array(a)))[0][:] for a in np.asarray(d, float)])

    def cast(self, y, z):
        """Ytans läge rakt framifrån."""
        return np.array([self.tree.ray_cast(Vector((.2, a, b)), Vector((-1, 0, 0)))[0][:] for a, b in zip(y, z)])

    def near(self, p):
        r = [self.tree.find_nearest(Vector(a)) for a in p]; return np.array([a[0][:] for a in r]), np.array([a[1][:] for a in r])

    def layer(self, thick, keep=.0005):
        """Skal ovanpå huden: thick(p, n) i meter. -> (v, q, n, tjocklek)."""
        t = np.where(self.ear, 0, thick(self.v, self.n)); k = t > keep; f = self.q[k[self.q].any(1)]; u = np.unique(f); m = -np.ones(len(self.v), int); m[u] = np.arange(len(u)); return self.v[u] + self.n[u] * (np.maximum(t[u], 0) - .0004)[:, None], m[f], self.n[u], t[u]


def lips(y):
    """Läpparnas kanter i grunden: (mittlinje, överkant, underkant). y >= 0."""
    m = np.interp(y, mm(0, 8, 16, 22), mm(42.6, 42.8, 42.2, 41.4)); t = np.clip(y / .0225, 0, 1)
    return m, m + (.0052 + .0009 * bump(y, .0050, .0032) - .0004 * bump(y, 0, .0025)) * (1 - t ** 2.2) ** .8, m - .0092 * (1 - t ** 2.4) ** .85


UPPER = (mm(16.4, 18, 21, 25, 28.5, 32, 35.5, 38, 40.0), mm(102.0, 104.0, 106.0, 107.2, 107.5, 107.0, 105.6, 103.9, 102.3)); LOWER = (mm(16.4, 20, 25, 30, 35, 40.0), mm(101.6, 100.4, 99.6, 99.4, 100.2, 102.3))
BROW = (mm(9.5, 16, 24, 33, 41, 49), mm(118.8, 121.0, 122.8, 123.8, 122.3, 118.2))
HAIR = ([0, 22, 38, 50, 60, 70, 78, 88, 98, 110, 125, 150, 180], [.1660, .1672, .1628, .1520, .1400, .1160, .0960, .1090, .1120, .0900, .0540, .0360, .0320])


def hairline(p): return p[:, 2] - np.interp(np.degrees(np.arctan2(np.abs(p[:, 1]), p[:, 0] + .012)), *HAIR)


def beard_mask(p, kind='full'):
    x, y, z = p[:, 0], np.abs(p[:, 1]), p[:, 2]; m, up, lo = lips(y); lip = smooth(0, .0018, np.maximum(z - up, lo - z) + .9 * np.maximum(y - .0225, 0))
    mz = .0522 - .13 * y - 14 * np.maximum(y - .010, 0) ** 2; mus = smooth(1.05, .35, np.abs(z - mz) / (.0056 * smooth(.0330, .004, y) ** .6 + 1e-5)) * smooth(.0300, .0220, y) * (1 - .45 * bump(y, 0, .0022))
    if kind in ('full', 'stub'):
        ck = .0390 + .0080 * bump(y, .0300, .0080) + .85 * np.maximum(y - .034, 0) + .9 * np.maximum(y - .054, 0); und = -.012 + .62 * np.maximum(.055 - x, 0); jaw = smooth(ck + .005, ck - .004, z) * smooth(und - .005, und + .007, z) * smooth(.002, .012, x) * smooth(-.030, -.006, z)
        side = smooth(.100, .066, z) * smooth(.052, .058, y) * smooth(.004, .010, x) * smooth(.034, .022, x) * (z > .045); r = np.maximum(jaw, side * .85)
    else:
        rx, rz, cz = (.0235, .0225, .0125) if kind == 'goatee' else (.0165, .0190, .0070); e = np.hypot(y / rx, (z - cz) / rz) + .10 * value_noise(p, 260, 6); r = smooth(1.05, .35, e) * smooth(.050, .066, x)
        if kind == 'chin': mus = mus * 0
    return np.maximum(r, mus) * lip * (x > 0), mus


def skin(P, B):
    """Målad hud på grundens punkter."""
    p = B.v; x, z = p[:, 0], p[:, 2]; y = np.abs(p[:, 1]); base = np.array(P['skin']); dark = base[0] < .3; g = lambda c, r: np.exp(-(((np.stack([x, y, z], 1) - mm(*c)) / mm(*r)) ** 2).sum(1)); mix = lambda a, b, t: a * (1 - np.clip(t, 0, 1)[:, None]) + np.asarray(b) * np.clip(t, 0, 1)[:, None]
    warm = base * np.array([1.06, .66, .60]); deep = base * np.array([.60, .43, .37]); c = np.tile(base, (len(p), 1))
    c = mix(c, warm, (.55 * g((78, 42, 72), (26, 20, 16)) + .55 * g((112, 0, 71), (12, 16, 10)) + .55 * B.ear + .25 * g((92, 0, 8), (18, 18, 12))) * (.55 if dark else .85))
    c = mix(c, deep, .34 * g((84, 17, 110), (16, 9, 9)) + .30 * g((84, 32, 112), (16, 16, 5)) + .24 * g((80, 29, 96), (16, 14, 4)) + .16 * g((60, 56, 56), (24, 14, 16)) + .22 * g((95, 0, 28), (12, 16, 4)) + .30 * smooth(.004, -.02, z) * smooth(-.02, .03, x) + .9 * g((98, 8.5, 67), (10, 4.0, 2.6)))
    c = c * (1 + .12 * g((112, 0, 90), (16, 4, 16)) + .10 * g((80, 38, 88), (18, 14, 6)) + .08 * g((90, 0, 145), (20, 30, 16)))[:, None] * (1 + .05 * fbm(p, 60, 3, 3) + .035 * fbm(p, 420, 2, 9))[:, None]
    if P['freckles']: c = mix(c, base * np.array([.58, .40, .32]), P['freckles'] * .8 * smooth(.40, .70, value_noise(p, 620, 77)) * np.clip(1.3 * g((88, 24, 82), (28, 30, 13)), 0, 1))
    m, up, lo = lips(y); lip = smooth(-.0002, .0012, up - z) * smooth(-.0002, .0016, z - lo) * smooth(.0232, .0210, y) * (x > .07); lc = base * (np.array([1.02, .70, .70]) if dark else np.array([.84, .40, .41]) if P['fem'] else np.array([.86, .56, .54]))
    c = mix(c, lc, lip * .88); c = mix(c, deep * .30, np.exp(-((z - m) / .0008) ** 2) * smooth(.0235, .0215, y) * (x > .07) * .85)
    hc = np.array(P['hair_col']); bz = np.interp(y, *BROW); c = mix(c, np.minimum(hc * .5, .09), .55 * smooth(.0040, .0008, np.abs(z - bz + .0004)) * smooth(.0085, .0125, y) * smooth(.050, .044, y) * (x > .04) * (.6 if P['fem'] else 1))
    lid = np.interp(y, *UPPER); c = mix(c, (.03, .018, .014), smooth(.0017, .0002, np.abs(z - lid - .0004)) * smooth(.0165, .020, y) * smooth(.0410, .0395, y) * (x > .06) * (.8 if P['fem'] else .30)); c = mix(c, deep * .6, smooth(.0012, .0002, np.abs(z - np.interp(y, *LOWER))) * smooth(.018, .024, y) * smooth(.0410, .038, y) * (x > .06) * .7)
    if P['stub']: b, _ = beard_mask(p, 'stub'); c = mix(c, hc * .5 + base * .10, b * P['stub'] * np.clip(value_noise(p, 900, 21) * .8 + .6, 0, 1) * .8)
    return np.clip(mix(c, hc * .40 + base * .03, smooth(-.003, .004, hairline(p) + .0022 * value_noise(p, 240, 31)) * (~B.ear) * (x < .095) * .94), 0, 1)
