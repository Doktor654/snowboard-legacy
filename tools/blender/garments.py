"""Plagg: grundform som avståndsfält med rörelsevidd, sedan tygsimulering mot kroppen så att vecken blir äkta.
Kör: blender -b -P tools/blender/garments.py -- namn [namn ...]  -> shots/blender/cloth/<namn>.npz"""
import os, sys, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
import sdf, body
from body import left, f32, smooth, A, E, W, H, K, N
from skel import JN, NP, local, world, ANKLE, TOP
CACHE = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'shots', 'blender', 'cloth')); os.makedirs(CACHE, exist_ok=True)
un = lambda v: v / (np.linalg.norm(v, axis=-1, keepdims=True) + 1e-9)
AX = un(E - A); AX2 = un(W - E); lerp = lambda a, b, t: a + (b - a) * t


def tube_z(q, rows, pw=2.4):
    """Superelliptisk tub längs z: rows = (z, a, b, x)."""
    r = np.array(rows, float)[::1]; z = q[:, 2]; a, b, x = (np.interp(z, r[:, 0], r[:, i]).astype(np.float32) for i in (1, 2, 3)); u = np.abs(q[:, 0] - x) / a; v = np.abs(q[:, 1]) / b
    d = ((u ** pw + v ** pw) ** (1 / pw) - 1) * np.minimum(a, b); return np.maximum(d, np.maximum(r[0, 0] - z, z - r[-1, 0]))


def edges(q): return np.unique(np.sort(np.concatenate([q[:, [0, 1]], q[:, [1, 2]], q[:, [2, 3]], q[:, [3, 0]]]), 1), axis=0)


def border(q):
    e = np.sort(np.concatenate([q[:, [0, 1]], q[:, [1, 2]], q[:, [2, 3]], q[:, [3, 0]]]), 1); u, n = np.unique(e, axis=0, return_counts=True); return u[n == 1]


def build(f, lo, hi, h, cuts):
    """Nät av ytan med rena öppningar. cuts: funktioner c(p) > 0 = behåll."""
    v, q = sdf.mesh(f, lo, hi, h); v = f32(v)
    for c in cuts:
        k = c(v) > -h * .55; m = -np.ones(len(v), int); m[k] = np.arange(k.sum()); v = v[k]; q = m[q]; q = q[(q >= 0).all(1)]
        e = np.sort(np.concatenate([q[:, [0, 1]], q[:, [1, 2]], q[:, [2, 3]], q[:, [3, 0]]]), 1); e, n = np.unique(e, axis=0, return_counts=True); b = np.unique(e[n == 1]); cv = c(v[b]); near = np.abs(cv) < h * 1.6; b = b[near]
        for _ in range(3): v[b] = v[b] - sdf.grad(c, v[b], .001) * c(v[b])[:, None]
    # jämna ut rutorna längs ytan så att vecken inte följer rutnätet
    bs = np.zeros(len(v), bool); bs[border(q).ravel()] = True; e = edges(q); dg = np.maximum(np.bincount(e.ravel(), minlength=len(v)), 1)[:, None]
    for i in range(14):
        s = np.zeros_like(v); np.add.at(s, e[:, 0], v[e[:, 1]]); np.add.at(s, e[:, 1], v[e[:, 0]]); t = f32(np.where(bs[:, None], v, v + .6 * (s / dg - v))); g_ = sdf.grad(f, t, .001); v = f32(np.where(bs[:, None], v, t - g_ * np.clip(f(t), -.01, .01)[:, None]))
    # släng lösa bitar
    lab = np.arange(len(v))
    while True:
        l2 = lab.copy(); m = lab[q].min(1)
        for i in range(4): np.minimum.at(l2, q[:, i], m)
        if (l2 == lab).all(): break
        lab = l2
    u, n = np.unique(lab, return_counts=True); k = lab == u[n.argmax()]; m = -np.ones(len(v), int); m[k] = np.arange(k.sum()); q = m[q]; return v[k], q[(q >= 0).all(1)]


def mk(name, v, q):
    me = bpy.data.meshes.new(name); me.from_pydata(np.asarray(v, float).tolist(), [], np.asarray(q).tolist()); me.shade_smooth(); o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o); return o


def simulate(v, q, pin, coll, frames=34, grow=.06, bend=.6, stiff=14, mass=.25, selfc=True, gravity=1.0, relax=2):
    """Tyget får växa lite så att det veckar sig, och faller sedan mot kroppen."""
    sc = bpy.context.scene; o = mk('tyg', v, q); g = o.vertex_groups.new(name='pin')
    for i in np.nonzero(pin > .01)[0]: g.add([int(i)], float(pin[i]), 'REPLACE')
    c = mk('kropp', *coll); cm = c.modifiers.new('k', 'COLLISION'); c.collision.thickness_outer = .004; c.collision.cloth_friction = 12; c.collision.damping = .6
    m = o.modifiers.new('t', 'CLOTH'); s = m.settings; s.quality = 7; s.mass = mass; s.tension_stiffness = s.compression_stiffness = stiff; s.shear_stiffness = stiff * .5; s.bending_stiffness = bend; s.tension_damping = s.compression_damping = 8; s.bending_damping = .6; s.air_damping = 2
    s.vertex_group_mass = 'pin'; s.pin_stiffness = 1.0; s.shrink_min = -grow; s.effector_weights.gravity = gravity; k = m.collision_settings; k.collision_quality = 3; k.distance_min = .004; k.use_self_collision = selfc; k.self_distance_min = .005
    sc.frame_start = 1; sc.frame_end = frames; m.point_cache.frame_start = 1; m.point_cache.frame_end = frames
    for i in range(1, frames + 1): sc.frame_set(i)
    e = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); r = np.empty(len(v) * 3, np.float32); e.vertices.foreach_get('co', r); r = r.reshape(-1, 3)
    bpy.data.objects.remove(o); bpy.data.objects.remove(c); return relaxed(r, q, relax)


def relaxed(v, q, n, keep=True):
    v = np.array(v, float); e = edges(q); b = border(q); bs = np.zeros(len(v), bool); bs[b.ravel()] = True; dg = np.bincount(e.ravel(), minlength=len(v))[:, None]; db = np.bincount(b.ravel(), minlength=len(v))[:, None]
    for i in range(n * 2):
        s = np.zeros_like(v); np.add.at(s, e[:, 0], v[e[:, 1]]); np.add.at(s, e[:, 1], v[e[:, 0]]); t = s / np.maximum(dg, 1); sb = np.zeros_like(v); np.add.at(sb, b[:, 0], v[b[:, 1]]); np.add.at(sb, b[:, 1], v[b[:, 0]]); tb = sb / np.maximum(db, 1); t = np.where(bs[:, None], tb, t); v = v + (t - v) * (.50 if i % 2 == 0 else -.52)
    for i in range(8):  # rena kanter
        sb = np.zeros_like(v); np.add.at(sb, b[:, 0], v[b[:, 1]]); np.add.at(sb, b[:, 1], v[b[:, 0]]); v = np.where(bs[:, None], v + .5 * (sb / np.maximum(db, 1) - v), v)
        s = np.zeros_like(v); np.add.at(s, e[:, 0], v[e[:, 1]]); np.add.at(s, e[:, 1], v[e[:, 0]]); nb = np.zeros(len(v), bool); nb[e[bs[e[:, 0]], 1]] = True; nb[e[bs[e[:, 1]], 0]] = True; nb &= ~bs; v = np.where(nb[:, None], v + .3 * (s / np.maximum(dg, 1) - v), v)
    return v


def normals(v, q):
    n = np.cross(v[q[:, 2]] - v[q[:, 0]], v[q[:, 3]] - v[q[:, 1]]); o = np.zeros_like(v)
    for i in range(4): np.add.at(o, q[:, i], n)
    return un(o)


# ---------------------------------------------------------------- former i vila
def u_arm(q): return np.where((q - f32(E)) @ f32(AX2) > 0, .285 + (q - f32(E)) @ f32(AX2), (q - f32(A)) @ f32(AX))
def on_arm(q): return np.minimum(sdf.cap(q, A, E, .06), sdf.cap(q, E, W + AX2 * .1, .05)) < body.torso(q)
def neck_cut(dz=0, r=.105, tilt=.27):  # rund halsringning som sluttar framåt
    return lambda p: (lambda c, z: np.where(p[:, 2] > 1.38, np.maximum(c, z), .1))(np.hypot((p[:, 0] - .004) / 1.06, p[:, 1]) - r, (1.462 + dz - tilt * (p[:, 0] + .004)) - p[:, 2])
def sleeve_cut(L): return lambda p: (lambda q: np.where(on_arm(q), L - u_arm(q), .1))(left(p))
hem_cut = lambda z, dip=0.0: (lambda p: p[:, 2] - z + dip * np.clip(p[:, 0] / .15, -1, 1))


def top_form(off, rows, sl, k=.05):
    def f(p):
        q = left(p); d = sdf.smin(body.torso(q) - off, tube_z(q, rows), .05); return sdf.smin(d, sdf.chain(q, sl[0], sl[1], .012), k)
    return f


ON = lambda t: lerp(A, E, t); OF = lambda t: lerp(E, W, t)
def collider(off=0.0, h=.018, boots=False):
    f = (lambda p: np.minimum(body.body(p), np.maximum(pants_form(p) + off - .006, p[:, 2] - 1.02))) if not boots else (lambda p: np.minimum(underkropp(p) if boots == 'sag' else body.body(p), boot_block(p))); return sdf.mesh(lambda p: f(p) - off, (-.26, -.80, .0 if boots else .30), (.30, .80, 1.60), h)


def boot_block(p):
    q = left(p); m = local('foot.L', q); return sdf.smin(sdf.boxd(m, (0, .045, -.085), (.056, .145, .032), .03), sdf.cap(m, (0, -.01, -.07), (0, -.028, .14), .062, .064), .04)


G = {}
def garment(fn): G[fn.__name__] = fn; return fn


HEM = dict(tee_s=.880, tee_m=.810, tee_l=.745, hoodie_s=.885, hoodie_m=.830, hoodie_l=.775, jacket_s=.880, jacket_m=.805, jacket_l=.735)  # fållens höjd: kort, normal, lång
def sized(fn):  # samma plagg i tre längder
    for c in 'sml': n = fn.__name__ + '_' + c; G[n] = (lambda h: lambda: fn(h))(HEM[n])
    return fn


@sized
def tee(h):
    n = smooth(.76, .88, h) * .012  # korta plagg hänger lite smalare
    f = top_form(.022, [(h - .065, .176 - n, .240 - n, 0), (h + .12, .175 - n, .237 - n, 0), (1.14, .174, .236, .003), (1.28, .156, .216, 0), (1.37, .11, .175, 0)], ([A - AX * .04, ON(.3), ON(.7), ON(1.02)], [.074, .078, .083, .088]))
    v, q = build(f, (-.24, -.52, h - .065), (.24, .52, 1.56), .0095, [neck_cut(-.020, .086), hem_cut(h), sleeve_cut(.268)])
    pin = np.maximum(smooth(.026, .008, np.abs(neck_cut(-.020, .086)(v))) * (v[:, 2] > 1.38), .6 * smooth(h + .030, h + .010, v[:, 2]) * ~on_arm(left(v)))  # fållen hålls nere, annars kryper tröjan upp
    return v, q, dict(pin=pin, off=0, grow=.006, bend=48, stiff=22, mass=.33, relax=18, gravity=.7, frames=28)


@garment
def bandana():
    import gear; v, q, pin, B, uv = gear.bandana_form(); return v, q, dict(uv=uv, pin=pin, grow=.035, bend=2.2, relax=3, stiff=16, gravity=1.0, mass=.22, frames=26, selfc=False, coll=(B.v, B.q))


@sized
def hoodie(h):
    k = smooth(.79, .88, h); w = lambda a, b: a + (b - a) * k  # muddens vidd: korta sitter tajtare på höften
    f = top_form(.024, [(h - .015, w(.150, .146), w(.222, .206), 0), (h + .040, w(.152, .148), w(.222, .208), 0), (h + .080, w(.174, .168), w(.238, .230), 0), (1.15, .172, .234, .004), (1.28, .154, .216, 0), (1.37, .11, .175, 0)], ([A - AX * .04, ON(.35), E, OF(.45), OF(.80), OF(.86), OF(1.12)], [.082, .079, .070, .068, .064, .040, .037]))
    v, q = build(f, (-.24, -.78, h - .055), (.24, .78, 1.56), .0098, [neck_cut(.006, .086), hem_cut(h), sleeve_cut(.285 + .272)]); u = u_arm(left(v)); oa = on_arm(left(v))
    pin = np.maximum(smooth(.030, .010, np.abs(neck_cut(.006, .086)(v))) * (v[:, 2] > 1.38), np.maximum(smooth(h + .065, h + .045, v[:, 2]) * ~oa, smooth(.505, .520, u) * oa)); return v, q, dict(pin=pin, off=.004, grow=.010, bend=36, relax=6, stiff=22, gravity=.7, mass=.35, frames=28)


@sized
def jacket(h):
    n = smooth(.78, .88, h) * .016
    f = top_form(.040, [(h - .035, .188 - n, .256 - n, 0), (h + .15, .187 - n, .255 - n, 0), (1.15, .186, .250, .004), (1.29, .168, .230, 0), (1.38, .12, .185, 0)], ([A - AX * .05, ON(.35), E, OF(.45), OF(.85), OF(1.12)], [.100, .096, .086, .082, .074, .066]))
    v, q = build(f, (-.28, -.80, h - .055), (.28, .80, 1.58), .0100, [neck_cut(.012, .098, .17), hem_cut(h, -.012 * (h < .78)), sleeve_cut(.285 + .290)]); u = u_arm(left(v)); oa = on_arm(left(v))
    pin = np.maximum(smooth(.050, .015, np.abs(neck_cut(.012, .098, .17)(v))) * (v[:, 2] > 1.38), smooth(.555, .570, u) * oa * .8); return v, q, dict(pin=pin, off=.016, grow=.010, bend=70, relax=5, stiff=26, gravity=.7, mass=.35, frames=28)


def pants_form(p):
        fr = np.array([1., 0, 0]); a = lambda t: lerp(H, K, t); b = lambda t: lerp(K, N, t); q = left(p); d = tube_z(q, [(.80, .135, .185, -.004), (.92, .134, .184, -.004), (.985, .120, .164, 0), (1.035, .110, .150, 0)]); return sdf.smin(d, sdf.chain(q, [H + [-.004, .006, 0], a(.4), a(.85), K + fr * .006, b(.35), b(.72), b(1.0), b(1.0) + np.array([.004, .006, -.10])], [.112, .112, .106, .104, .104, .109, .114, .118], .02), .04)


def fot(p): return local('foot.L', left(p))  # fotens rum: y framåt, z upp
def hem_z(p):
    """Byxfållens höjd: nära sulan bak, uppe på vristen fram, så att kängan sticker ut under i stället för igenom."""
    y = fot(p)[:, 1]; return .046 + .066 * smooth(-.010, .105, y)


@garment
def pants():
    v, q = build(pants_form, (-.26, -.48, .02), (.30, .48, 1.05), .0098, [lambda p: 1.018 - p[:, 2], lambda p: p[:, 2] - hem_z(p)]); pin = smooth(.975, .995, v[:, 2])
    return v, q, dict(pin=pin, off=0, boots=True, grow=.014, bend=60, relax=4, stiff=20, mass=.40, frames=30)


def underkropp(p):
    """Kroppen som ett plagg med häng sitter an mot: höft och lår i en sluten form, där tyget går rakt från rumpan ned mot låret i stället för in i vecket.
    Kalsonger och linning räknas båda ur den här ytan och kan därför aldrig glipa mot varandra."""
    q = left(p); d = sdf.smin(sdf.smin(body.torso(q), body.leg(q), .035), sdf.cap(q, (-.056, .070, .905), (.022, .118, .725), .070, .076), .02)
    return sdf.smin(d, tube_z(q, [(.690, .034, .150, .000), (.745, .056, .175, .006), (.80, .088, .196, .012), (.86, .100, .200, .002), (.94, .096, .180, -.004), (1.00, .080, .140, 0)]), .03)


def sag_form(p):
    """Vanliga byxor som dragits ned: linningen sitter åt mot kroppen runt om, högre fram än bak. Under den hänger sätet lite löst och benen är två vida ben."""
    fr = np.array([1., 0, 0]); a = lambda t: lerp(H, K, t); b = lambda t: lerp(K, N, t); q = left(p); u = SAG_W(q) - q[:, 2]  # u = hur långt under linningen
    d = np.maximum(underkropp(p) - .0110 - .014 * smooth(.035, .11, u), (.692 + .36 * np.clip(q[:, 0], -.06, .12)) - q[:, 2]); d = sdf.smin(d, np.maximum(sdf.cap(q, (-.020, .092, .722), a(.62), .082, .100), .012 - u), .035)  # sätet
    return sdf.smin(d, np.maximum(sdf.chain(q, [a(.34), a(.48), a(.85), K + fr * .006, b(.35), b(.72), b(1.0), b(1.0) + np.array([.004, .006, -.10])], [.092, .103, .106, .104, .105, .113, .122, .128], .02), .020 - u), .035)


SAG_W = lambda p: .798 + .24 * p[:, 0]  # linningens höjd: fram där den alltid suttit, bak fem centimeter lägre


@garment
def sag():
    """Byxor med häng: låg midja, lågt gren och tyg som samlas över kängorna."""
    v, q = build(sag_form, (-.28, -.52, .02), (.32, .52, .95), .0104, [lambda p: SAG_W(p) - p[:, 2], lambda p: p[:, 2] - hem_z(p)]); pin = smooth(-.055, -.025, v[:, 2] - SAG_W(v))
    return v, q, dict(pin=pin, off=0, boots='sag', grow=.016, bend=70, relax=4, stiff=20, mass=.42, frames=34)


def run(n):
    t = time.time(); v, q, s = G[n](); print(n, 'form', len(v), round(time.time() - t, 1), flush=True); uv = s.pop('uv', np.zeros((len(v), 2))); coll = s.pop('coll', None) or collider(s.pop('off'), boots=s.pop('boots', False)); pin = s.pop('pin')
    r = simulate(v, q, pin, coll, **s); np.savez(os.path.join(CACHE, n + '.npz'), v0=v, v=r.astype(np.float32), q=q, pin=pin, uv=uv); print(n, 'klar', round(time.time() - t, 1), 'flytt', np.abs(r - v).max().round(3), flush=True)


if __name__ == '__main__':
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for n in sys.argv[sys.argv.index('--') + 1:]: run(n)
