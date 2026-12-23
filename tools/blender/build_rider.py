"""Sätter ihop åkaren. Kör: blender -b -P tools/blender/build_rider.py -- kropp|huvud|har
-> assets/models/rider.glb (skelett, hud, plagg, bräda), heads.glb (huvud, ögon, bryn, skägg), hair.glb (frisyrer)"""
import sys, os, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, numpy as np
import sdf, body, gear, tailor, face, hair
from lib import reset
from skel import NP, PARENT, ORDER, rest, local, world
from body import smooth, f32
from gear import HEAD, fixq, un
from garments import normals, edges
ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')); T0 = time.time()


def armature():
    a = bpy.data.armatures.new('Skel'); rig = bpy.data.objects.new('Skel', a); bpy.context.scene.collection.objects.link(rig); bpy.context.view_layer.objects.active = rig; bpy.ops.object.mode_set(mode='EDIT'); rb = a.edit_bones.new('root'); rb.head = (0, 0, 0); rb.tail = (0, .2, 0)
    for n in ORDER: m, L = rest[n]; b = a.edit_bones.new(n); b.head = m.translation; b.tail = m.translation + m.col[1].to_3d() * L; b.align_roll(m.col[2].to_3d()); b.parent = a.edit_bones[PARENT[n]]
    bpy.ops.object.mode_set(mode='OBJECT'); return rig


PLAIN = ('face', 'skin', 'eye', 'lash', 'brow', 'brow_a', 'beard', 'beard_a', 'hair', 'hair_a', 'tie')


PIT = dict(jacket=(.300, 1.205), hoodie=(.255, 1.225), tee=(.240, 1.250))  # armhålans läge (utåt, höjd) på varje plagg
def sleeve_field(v, q, pit):
    """Hur mycket ärm varje punkt är, mätt längs tyget från ärmsömmen. Bålens sida ska inte följa med underarmen bara för att den ligger nära."""
    from garments import edges
    from mathutils.kdtree import KDTree
    import heapq
    l = body.left(v); a = l[:, 1] > np.where(l[:, 2] > pit[1], .21 + (pit[0] - .21) * (1.46 - l[:, 2]) / (1.46 - pit[1]), pit[0] + .5 * (pit[1] - l[:, 2])); e = edges(q); d = np.linalg.norm(v[e[:, 0]] - v[e[:, 1]], axis=1); G = [[] for _ in v]
    for (i, j), x in zip(e.tolist(), d.tolist()): G[i].append((j, x)); G[j].append((i, x))
    b = np.unique(e[a[e[:, 0]] != a[e[:, 1]]]); D = np.full(len(v), 9.); D[b] = 0; h = [(0., int(i)) for i in b]
    while h:
        x, i = heapq.heappop(h)
        if x > D[i] or x > .2: continue
        for j, w in G[i]:
            if x + w < D[j]: D[j] = x + w; heapq.heappush(h, (x + w, j))
    s = np.where(a, D, -D); print('  ärm', a.sum(), 'söm', len(b), 'z', v[b][:, 2].min().round(3), v[b][:, 2].max().round(3)); K_ = KDTree(len(v)); [K_.insert(p, i) for i, p in enumerate(v)]; K_.balance()
    def at(p, lo=-.085, hi=.065):
        N = [K_.find_n(x, 4) for x in p]; ix = np.array([[y[1] for y in r] for r in N]); w = 1 / (np.array([[y[2] for y in r] for r in N]) + .002); return (smooth(lo, hi, s)[ix] * w).sum(1) / w.sum(1)
    return at


def tryck(P, luv):
    """Plan yta för trycken på bröst och rygg, så att vecken inte trycker ihop bokstäver. Ärmarna behåller sin."""
    m = luv.mean(1) * 1.6; bak = m[:, :1] > .72; t = np.stack([np.where(bak, 1.08 - 1.5 * P[..., 1], .36 + 1.5 * P[..., 1]), P[..., 2] + .10], -1) / 1.6; return np.where((m[:, 1] > .80)[:, None, None], t, luv)


def emit(rig, name, parts, W=None, shapes=None):
    """Slår ihop delar till ett objekt. COLOR = skuggning, täckning, slitage/hudton, ribb. W(v) -> viktfält."""
    V = np.concatenate([p['v'] for p in parts]); F, S, MI, UV, UT = [], [], [], [], []; mats = []; o = 0; top = name.split('_')[0] in ('tee', 'hoodie', 'jacket')
    for p in parts:
        if p['mat'] not in mats: mats.append(p['mat'])
        q = np.asarray(p['q']); luv = p.get('luv'); u = np.asarray(p.get('uv', np.zeros((len(p['v']), 2))), float); u = u if p['mat'] in PLAIN else u / 1.6 + 2; t = tryck(np.asarray(p['v'])[q], luv) if luv is not None and top else None
        for i, f in enumerate(q.tolist()):
            k = [j for j in range(len(f)) if f[j] not in f[:j]]
            if len(k) < 3: continue
            F.append([f[j] + o for j in k]); MI.append(mats.index(p['mat'])); UV += [luv[i, j] if luv is not None else u[f[j]] for j in k]; UT += [t[i, j] if t is not None else u[f[j]] for j in k]
        o += len(p['v'])
    me = bpy.data.meshes.new(name); me.from_pydata(V.tolist(), [], F); me.shade_smooth(); me.polygons.foreach_set('material_index', np.array(MI, np.int32))
    for m in mats: me.materials.append(bpy.data.materials.get(m) or bpy.data.materials.new(m))
    li = np.empty(len(me.loops), int); me.loops.foreach_get('vertex_index', li); g = lambda k, d: np.concatenate([np.broadcast_to(np.asarray(p[k], float) if p.get(k) is not None else d, (len(p['v']), *np.shape(d))) for p in parts])
    me.uv_layers.new(name='UV').data.foreach_set('uv', np.array(UV, np.float32).ravel()); me.uv_layers.new(name='UV2').data.foreach_set('uv', g('uv2', np.array([.03, 0.]))[li].astype(np.float32).ravel())
    if top: me.uv_layers.new(name='UV3').data.foreach_set('uv', np.array(UT, np.float32).ravel())
    col = np.stack([g('ao', np.array(1.)), g('cover', np.array(0.)), g('wear', np.array(.5)), g('rib', np.array(0.))], 1) if parts[0].get('rgba') is None else np.concatenate([p['rgba'] for p in parts]); a = me.color_attributes.new('Col', 'FLOAT_COLOR', 'POINT'); a.data.foreach_set('color', np.clip(col, 0, 1).astype(np.float32).ravel()); me.color_attributes.active_color = a
    if any(p.get('n') is not None for p in parts): me.normals_split_custom_set_from_vertices(np.concatenate([p['n'] if p.get('n') is not None else normals(p['v'], p['q']) for p in parts]).tolist())
    ob = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(ob); ob.parent = rig; ob.modifiers.new('A', 'ARMATURE').object = rig
    ws = [(p['W'] if p.get('W') is not None else (W or body.weights)(p['v'])) for p in parts]; names = sorted({k for w in ws for k in w}); M = np.zeros((len(V), len(names))); o = 0
    for p, w in zip(parts, ws):
        for k, x in w.items(): M[o:o + len(p['v']), names.index(k)] = x
        o += len(p['v'])
    i = np.argsort(-M, 1)[:, :4]; w = np.take_along_axis(M, i, 1); w[w < .004] = 0; w /= np.maximum(w.sum(1, keepdims=True), 1e-9)
    for k, nm in enumerate(names):
        r, c = np.nonzero((i == k) & (w > 0))
        if not len(r): continue
        vg = ob.vertex_groups.new(name=nm); x = np.round(w[r, c], 2)
        for val in np.unique(x):
            if val > 0: vg.add(r[x == val].tolist(), float(val), 'REPLACE')
    if shapes:
        ob.shape_key_add(name='Basis')
        for nm, sv in shapes.items(): sk = ob.shape_key_add(name=nm); sk.data.foreach_set('co', np.asarray(sv, np.float32).ravel()); sk.value = 0
    tri = sum(len(f) - 2 for f in F); print(f'  {name:16s} {len(V):6d} punkter {tri:6d} trianglar  {time.time() - T0:.0f} s', flush=True); return ob


ONE = lambda b: (lambda v: {b: np.ones(len(v))})
def mirrored(p): q = {**p, 'v': p['v'] * [1, -1, 1], 'q': np.asarray(p['q'])[:, ::-1]}; q['n'] = p['n'] * [1, -1, 1] if p.get('n') is not None else None; return q


def export(name):
    if os.environ.get('BARA'): return print('bara former, inget skrivs')  # se sitt.py
    bpy.ops.export_scene.gltf(filepath=os.path.join(ROOT, 'assets', 'models', name), export_format='GLB', export_yup=True, export_vertex_color='ACTIVE', export_all_vertex_colors=False, export_materials='EXPORT', export_image_format='NONE', export_animations=False, export_skins=True, export_def_bones=False, export_morph=True, export_morph_normal=True, export_tangents=False)
    print(name, round(os.path.getsize(os.path.join(ROOT, 'assets', 'models', name)) / 1e6, 1), 'MB', round(time.time() - T0), 's')


def kropp():
    rig = armature(); bk = sdf.mesh(body.body, (-.20, -.80, .10), (.24, .80, 1.60), .016); bodyp = dict(v=bk[0], q=bk[1])
    # armar och händer
    f = lambda p: np.maximum(sdf.smin(body.arm(f32(p)), body.hand_w(p), .012), .16 - body.u_arm_(p)); v, q = sdf.mesh(f, (-.09, .28, .82), (.16, .80, 1.36), .0032); n = normals(v, q); h = local('hand.L', v) * [-1, 1, 1]; pal = smooth(-.2, .6, n @ NP['hand.L'][:3, 2]) * smooth(-.01, .03, h[:, 1])
    m = bpy.data.meshes.new('a'); m.from_pydata(v.tolist(), [], q.tolist()); o = bpy.data.objects.new('a', m); bpy.context.scene.collection.objects.link(o); d = o.modifiers.new('d', 'DECIMATE'); d.ratio = .30; e = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); e.calc_loop_triangles(); v = np.array([x.co[:] for x in e.vertices]); q = np.array([[*t.vertices, t.vertices[2]] for t in e.loop_triangles]); bpy.data.objects.remove(o); v = v + -sdf.grad(f, v, .001) * np.clip(f(f32(v)), -.002, .002)[:, None]
    n = normals(v, q); h = local('hand.L', v) * [-1, 1, 1]; pal = smooth(-.2, .6, n @ NP['hand.L'][:3, 2]) * smooth(-.01, .03, h[:, 1]); kn = np.zeros(len(v)); nail = np.zeros(len(v))
    for i_ in range(4):
        (k0, k1, k2, k3), D_ = body.leder(i_); bk_ = un(np.cross(D_[2], np.cross([0, 0, -1.], D_[2])))
        for k in (k0 - [0, 0, .012], k1 - [0, .002, .008], k2 - [0, .002, .008]): kn = np.maximum(kn, np.exp(-(np.linalg.norm(h - k, axis=1) / .008) ** 2))
        nail = np.maximum(nail, smooth(.0072, .0058, np.linalg.norm((h - (k3 + bk_ * .0055 - D_[2] * .001)) / [1, 1.1, 1.1], axis=1)))
    arm = dict(v=v, q=q, mat='skin', n=n, cover=np.clip(body.u_arm_(v) / .6, 0, 1), wear=np.clip(.5 + .35 * kn + .28 * pal, 0, 1), rib=nail); tailor.ao([arm], [bodyp], n=12, dist=.05); emit(rig, 'arms', [arm, mirrored(arm)])
    f = lambda p: np.maximum(body.torso(p), np.maximum(np.hypot(p[:, 0] - .01, p[:, 1]) - .182, 1.31 - p[:, 2])); v, q = sdf.mesh(f, (-.20, -.20, 1.30), (.22, .20, 1.52), .006); n = normals(v, q); k = (v[q][..., 2].mean(1) > 1.316) & (np.hypot(v[q][..., 0].mean(1) - .01, v[q][..., 1].mean(1)) < .179) & (v[q][..., 2].mean(1) < 1.522); bust = dict(v=v, q=q[k], mat='bust', n=n, wear=.5); tailor.ao([bust], [bodyp], n=12, dist=.05); emit(rig, 'bust', [bust])
    P = {}
    TOP = [a + '_' + c for a in ('tee', 'hoodie', 'jacket') for c in 'sml']
    for n_ in TOP + ['pants', 'sag']:
        base = n_.split('_')[0]; L = tailor.TOPS[base](n_[-1]) if n_ in TOP else tailor.pants(n_)
        for p in L:
            if p['mat'] == 'same': p['mat'] = {'jacket': 'jacket', 'pants': 'pants', 'sag': 'pants'}.get(base, 'under')
        P[n_] = L
    from board import HB; from skel import STANCE, FOOT_YAW; hx, hz, _ = np.array(HB).T
    for p in P['pants'] + P['sag']:  # byxbenen ligger framför bindningarnas ryggstöd
        l = p['v'] * [1, 1, 1]; sg = np.where(l[:, 1] > 0, 1., -1.); a, b = np.cos(FOOT_YAW), np.sin(FOOT_YAW); x, y = l[:, 0], l[:, 1] * sg - STANCE; f, s = a * x + b * y, -b * x + a * y
        d = np.maximum(np.interp(l[:, 2], hz, hx) + .021 + .0035 * (np.arange(len(l)) >= p.get('m', len(l))) - f, 0) * smooth(.105, .075, np.abs(s)) * smooth(.34, .27, l[:, 2]); p['v'] = np.stack([x + a * d, (l[:, 1] * sg + b * d) * sg, l[:, 2]], 1)
    P['boxers'] = tailor.boxers(P['sag'])
    for n_ in P:
        base = n_.split('_')[0]
        ex = [bodyp] + ([P['pants'][0]] if n_ in TOP else [P['jacket_m'][0]] if n_ == 'pants' else [P['sag'][0]] if n_ == 'boxers' else [])
        hid = [p for p in P[n_] if n_ in ('pants', 'sag') and p['cover'].min() > .9]; rest = [p for p in P[n_] if not any(p is h for h in hid)]; tailor.ao(rest, ex, n=14)
        if hid: tailor.ao(hid, ex + rest, n=14)  # benfickor som kan döljas får inte skugga byxan
        if n_ in ('pants', 'sag', 'boxers'): emit(rig, n_, P[n_], lambda p, s=n_ != 'pants': tailor.hipw(p, s)); continue
        if base in ('tee', 'hoodie'):  # döljs under jackan: allt utom luva och halslinning
            for i, p in enumerate(P[n_]): p['cover'] = np.where(p['cover'] < -.5, 0, 1. if not (base == 'tee' and i == 1) else 0.)
        SH = None
        if base == 'hoodie':  # huvan läggs utanpå jackan
            from gear import surf_tree
            T = surf_tree(tailor.relaxed(P['jacket_m'][0]['v'], P['jacket_m'][0]['q'], 14), P['jacket_m'][0]['q']); sv = [p['v'].copy() for p in P[n_]]; hi = next(i for i, p in enumerate(P[n_]) if i and p['v'][:, 2].max() > 1.48); h = sv[hi]; hq = P[n_][hi]['q']; m_ = len(h) // 111; L = np.repeat(np.linspace(0, 1, m_), 111); dd = .008 + .010 * smooth(.25, .5, L) * smooth(1.0, .8, L); out = h.copy(); w_ = smooth(.16, .34, L)[:, None]
            # flytta ut huvan med ett utjämnat förskjutningsfält, så att formen och sömmarna är kvar
            from mathutils import Vector
            from mathutils.kdtree import KDTree
            KD = KDTree(len(h)); [KD.insert(p, i) for i, p in enumerate(h)]; KD.balance(); nb = [KD.find_n(p, 70) for p in h]; ni = np.array([[x[1] for x in r] for r in nb]); nd = np.array([[x[2] for x in r] for r in nb]); gw = np.exp(-(nd / .016) ** 2); gw /= gw.sum(1, keepdims=True); D = np.zeros_like(h)
            for it in range(16):  # grannar i rummet, så att in- och utsida följs åt
                out = h + D; pu = np.zeros_like(h)
                for i, p in enumerate(out):
                    c, nn, _, _ = T.find_nearest(Vector(p)); s_ = (p - np.array(c)) @ np.array(nn)
                    if s_ < dd[i]: pu[i] = np.array(nn) * (dd[i] - s_) * w_[i, 0]
                D = D + 1.3 * pu; D = (D[ni] * gw[..., None]).sum(1)
            out = h + D
            sv[hi] = out; SH = {'over': np.concatenate(sv)}
        am = sleeve_field(P[n_][0]['v'], P[n_][0]['q'], PIT[base])
        for p in P[n_]: p['W'] = tailor.hipw(p['v'], amk=am(p['v'])); g_ = am(p['v'], -.20, .0) * (1 - am(p['v'], .0, .20)); p['ao'] = np.maximum(p['ao'], .80 * smooth(0, .5, g_)) if p.get('ao') is not None else None  # armhålan öppnar sig när armen rör sig
        if base in ('jacket', 'hoodie', 'tee'):  # löst tyg under armen dras in när armen lyfts
            SH = SH or {}
            for sd, sg in (('L', 1), ('R', -1)):
                O_ = []
                for p in P[n_]:
                    v = np.asarray(p['v'], float); l = body.left(v).astype(float); A_, E_, W_ = (np.asarray(x, float) for x in (tailor.A, tailor.E, tailor.W)); u = (l - A_) @ (E_ - A_) / np.linalg.norm(E_ - A_); R = .054 if base == 'jacket' else .050
                    c1 = A_ + (E_ - A_) * np.clip((l - A_) @ (E_ - A_) / ((E_ - A_) @ (E_ - A_)), 0, 1)[:, None]; c2 = E_ + (W_ - E_) * np.clip((l - E_) @ (W_ - E_) / ((W_ - E_) @ (W_ - E_)), 0, 1)[:, None]; r1, r2 = l - c1, l - c2; r = np.where((np.linalg.norm(r1, axis=1) < np.linalg.norm(r2, axis=1))[:, None], r1, r2); d = np.linalg.norm(r, axis=1)
                    k = (v[:, 1] * sg > 0) * am(v, -.06, .06) * smooth(.46, .36, u) * smooth(-.06, .03, u); s = r * (np.minimum(R + .12 * np.maximum(d - R, 0), d) / np.maximum(d, 1e-6) - 1)[:, None] * k[:, None]; O_.append(v + s * [1, sg, 1])
                SH['lyft_' + sd] = np.concatenate(O_)
            import sitt  # fållen lägger sig utanpå låren när höften böjs
            v0_ = P[n_][0]['v']; inner = [(np.concatenate([p['v'] for p in ps]), [[i + o for i in f] for p, o in zip(ps, np.cumsum([0] + [len(p['v']) for p in ps])) for f in np.asarray(p['q']).tolist()]) for ps in ([P['pants'], P['sag'] + P['boxers'][:1]] if n_[-1] != 'l' else [P['pants']])]
            S_ = sitt.solve(n_, v0_, P[n_][0]['q'], P[n_][0]['W'], [(a, b, tailor.hipw(a, i == 1)) for i, (a, b) in enumerate(inner)], am(v0_), un(tailor.K - tailor.H)); from mathutils.kdtree import KDTree
            KD = KDTree(len(v0_)); [KD.insert(p, i) for i, p in enumerate(v0_)]; KD.balance(); al = np.concatenate([p['v'] for p in P[n_]]); nb = [KD.find_n(p, 4) for p in al]; ni = np.array([[x[1] for x in r] for r in nb]); gw = 1 / (np.array([[x[2] for x in r] for r in nb]) + .003); gw /= gw.sum(1, keepdims=True)
            for k_, D_ in S_.items(): SH[k_] = al + (D_[ni] * gw[..., None]).sum(1)
        emit(rig, n_, P[n_], shapes=SH)
    for nm, mitt in (('gloves', False), ('mittens', True)):
        L = [dict(p) for p in gear.glove(mitt)]
        for p in L: p['wear'] = p.get('palm', np.full(len(p['v']), .3)); p['v'] = world('hand.L', p['v'] * [-1, 1, 1]); p['q'] = np.asarray(p['q'])[:, ::-1]
        def wg(v): w = body.weights(v); s = sum(x for k, x in w.items() if k[:4] in ('hand', 'fing', 'thum')); h = local('hand.L', v)[:, 1]; k = h < .03; w = {a: np.where(k, 0, x) for a, x in w.items()}; w['hand.L'] = np.where(k, 1, w['hand.L']); w['farm.L'] = 0 * s; w['twist.L'] = 0 * s; return w
        for p in L: p['W'] = wg(p['v']); p['cover'] = smooth(.545, .535, body.u_arm_(p['v']))  # skaftet göms när ärmen ligger utanpå
        tailor.ao(L, n=12, dist=.05); wr = L[0]['wear'].copy(); L[0]['wear'] = gear.smooth(-.15, .25, normals(L[0]['v'], L[0]['q']) @ NP['hand.L'][:3, 2]); R = [{**mirrored(p), 'W': {k.replace('.L', '.R'): x for k, x in p['W'].items() if k.endswith('.L')}} for p in L]
        for p in R: p['uv'] = np.asarray(p['uv'], float) * [-1, 1] + [.4 if p['mat'] == 'glove' else .58, 0]  # egen yta för höger hand, så att text går åt rätt håll
        for p in L: p['W'] = {k: x for k, x in p['W'].items() if k.endswith('.L')}
        emit(rig, nm, L + R)
    L = [dict(p) for p in gear.boot()]
    for p in L: p['v'] = world('foot.L', p['v'])
    C_ = lambda v: np.arctan2(v[:, 1] - NP['foot.L'][1, 3], v[:, 0] - NP['foot.L'][0, 3]); bn = np.linspace(-np.pi, np.pi, 73); fall_ = np.full(73, 0.)  # byxfållens höjd runt vristen, den högsta av båda passformerna
    for n_ in ('pants', 'sag'):
        p = P[n_][0]; m_ = p['m']; b = np.unique(np.concatenate([l for l in tailor.loops(p['q'][(p['q'] < m_).all(1)]) if p['v'][l][:, 2].mean() < .3])); h = p['v'][b]; h = h[h[:, 1] > 0]; fall_ = np.maximum(fall_, [h[np.abs(np.angle(np.exp(1j * (C_(h) - t)))) < .12][:, 2].max(initial=0) for t in bn])
    for p in L: p['cover'] = np.maximum.reduce([smooth(.165, .185, p['v'][:, 2]), smooth(.010, .016, p['v'][:, 2] - np.interp(C_(p['v']), bn, fall_) - .022 * np.clip(np.cos(C_(p['v'])), 0, 1)), smooth(-.058, -.072, local('foot.L', p['v'])[:, 1]) * (p['mat'] == 'boot')])  # allt ovanför byxfållen göms i byxbenet
    tailor.ao(L, n=12, dist=.08); emit(rig, 'boots', [{**p, 'W': {'foot.L': np.ones(len(p['v']))}} for p in L] + [{**mirrored(p), 'W': {'foot.R': np.ones(len(p['v']))}} for p in L])
    huvud_(rig, P, bodyp)
    import board
    for o in board.make(): o.parent = rig; md = o.modifiers.new('A', 'ARMATURE'); md.object = rig; vg = o.vertex_groups.new(name='root'); vg.add(list(range(len(o.data.vertices))), 1.0, 'REPLACE')
    export('rider.glb')


def huvud_(rig, P, bodyp):
    """Allt på huvudet: mössor, kepsar, glasögon och tyg för ansiktet."""
    for nm, L in dict(beanie=[gear.beanie()], slouch=[gear.beanie(gear.SLAPP)], cap=gear.cap(), cap_back=gear.cap(True)).items():
        for p in L: p['v'] = np.asarray(p['v']) + HEAD
        tailor.ao(L, [bodyp], n=10, dist=.05); emit(rig, nm, L, ONE('head'))
    for nm, up in (('gog', False), ('gog_up', True)):  # samma glasögon, bandet har en form för varje sak det kan sitta på
        R = {k: gear.goggles(r) for k, r in gear.remmar(up).items()}; L = R.pop('bar'); co = lambda L: np.concatenate([p['v'] for p in L]) + HEAD; SH = {k: co(x) for k, x in R.items()}
        for p in L: p['v'] = np.asarray(p['v']) + HEAD
        tailor.ao(L, [bodyp], n=10, dist=.05); emit(rig, nm, L, ONE('head'), SH)
    N = list(face.PEOPLE); tv = np.concatenate([x['v'] for x in P['tee_m']]); tv = tv[(np.hypot(tv[:, 0] - .01, tv[:, 1]) < .125) & (tv[:, 2] > 1.36)]; ta = np.arctan2(tv[:, 1], tv[:, 0] - .01); bn = np.linspace(-np.pi, np.pi, 37); zc = np.array([tv[np.abs(np.angle(np.exp(1j * (ta - b)))) < .12][:, 2].max(initial=1.36) for b in bn]); print('  krage', zc.round(3)[::4])
    for nm, u in (('buff', False), ('buff_up', True), ('tube', 'tub'), ('bala', 'oga'), ('robber', 'ran'), ('bala_down', 'haka')):
        hu = isinstance(u, str); p = gear.huva(u) if hu else gear.buff(u); SH = None
        if hu: SH = {'f%d' % i: face.warp(face.person(n), p['v']) + HEAD for i, n in enumerate(N)}; SH['hat'] = p['v'] + p['tryckt'] + HEAD; p['v'] = p['v'] + HEAD
        if u is True: SH = {'over': p['v'] + gear.krage(p['v'] - HEAD, [(x['v'] - HEAD, x['q']) for x in P['jacket_m']])}
        a_ = np.arctan2(p['v'][:, 1], p['v'][:, 0] - .01); p['cover'] = smooth(.004, .016, np.interp(a_, bn, zc) - p['v'][:, 2]) * (smooth(1.15, 1.45, np.abs(a_)) if u is True else 1)  # nederkanten göms innanför kragen, men duken hänger utanpå fram
        tailor.ao([p], [bodyp], n=12, dist=.05); emit(rig, nm, [p], None, SH)


def ora(B, v, kant):
    """Öronen trycks in mot skallen under mössa eller band. kant(v) = 0-1 hur mycket."""
    k = B.ear * kant; return v + (B.flat + B.n * .0012 - v) * k[:, None]


EYE_C = np.array([67.25, 26.65, 104.54]) * .001
def eyeball(sg):
    """Öga med ringar runt blickriktningen: skarp iris utan textur."""
    R = .01283; look = un(np.array([.0125, .0010, -.0011])); t = un(np.cross([0, 0, 1.], look)); b = np.cross(look, t); an = np.array([0, 9.6, 11.6, 14, 18, 22, 24.2, 25.8, 27.5, 34, 48, 66, 90, 118]); m = 36; ph = np.arange(m) / m * 2 * np.pi; A = np.radians(an)[:, None]; d = look * np.cos(A)[..., None] + (t * np.cos(ph)[None, :, None] + b * np.sin(ph)[None, :, None]) * np.sin(A)[..., None]; v = EYE_C + d * R; v = v.reshape(-1, 3); I = np.arange(len(an) * m).reshape(len(an), m); J = np.roll(I, -1, 1); q = np.stack([I[:-1], I[1:], J[1:], J[:-1]], -1).reshape(-1, 4)
    kind = np.interp(an, [0, 9.6, 11.6, 14, 24.2, 25.8, 27.5, 118], [0, 0, .28, .45, .60, .45, 1, 1]); rgba = np.stack([np.repeat(kind, m), np.tile(ph / (2 * np.pi), len(an)), np.clip(.5 + d.reshape(-1, 3)[:, 2] * .5, 0, 1), np.repeat(an / 120, m)], 1)
    if sg < 0: v = v * [1, -1, 1]; q = q[:, ::-1]
    return dict(v=v, q=q, mat='eye', rgba=rgba)


def huvud():
    rig = armature(); B = face.Base(0); B1 = face.Base(1); P = [face.person(n) for n in face.PEOPLE]; N = list(face.PEOPLE); names = ['f%d' % i for i in range(5)]; W = lambda v: (lambda s: {n: face.warp(P[i], v) + HEAD for i, n in enumerate(names)})(0); hw = lambda v: body.weights(v)
    keep = B.v[:, 2] > -.084; q = B.q[keep[B.q].all(1)]; u = np.unique(q); m = -np.ones(len(B.v), int); m[u] = np.arange(len(u)); q = m[q]; v = B.v[u]; bd = sdf.mesh(body.torso, (-.20, -.30, 1.2), (.24, .30, 1.60), .016)
    v = v - B.n[u] * (.0035 * smooth(-.066, -.084, v[:, 2]))[:, None]; p = dict(v=v + HEAD, q=q, mat='face', uv=np.stack([np.arctan2(v[:, 1], v[:, 0] + .012) / (2 * np.pi) + .5, (v[:, 2] + .09) / .30], 1)); a = p['uv'][q][..., 0]; luv = p['uv'][q].copy(); wrap = (a.max(1) - a.min(1)) > .5; luv[..., 0] = np.where(wrap[:, None] & (a < .5), a + 1, a); p['luv'] = luv; tailor.ao([p], n=24, dist=.05); p['wear'] = B.ear[u] * 1.; p['cover'] = np.clip((v[:, 2] + .09) / .30, 0, 1); p['n'] = None; SH = W(v); hz = gear.tilt(B.v, gear.HA, gear.HC)[:, 2]
    for k_, w_ in (('hat', smooth(-.056, -.032, hz)), ('strap', smooth(.084, .099, B.v[:, 2]))): SH[k_] = v + (ora(B, B.v, w_) - B.v)[u] + HEAD
    emit(rig, 'face', [p], hw, SH)
    # masker till hudens färg
    TW, TH = 1536, 768; from mathutils import Vector; th = ((np.arange(TW) + .5) / TW - .5) * 2 * np.pi; zz = (np.arange(TH) + .5) / TH * .30 - .09; X = np.zeros((TH, TW, 3)); lastv = None
    for j, z in enumerate(zz):
        for i, t in enumerate(th):
            c = np.cos(t); s = np.sin(t); h = B1.tree.ray_cast(Vector((-.012 + .22 * c, .22 * s, z)), Vector((-c, -s, 0)))[0]
            if h is None: h = B1.tree.find_nearest(Vector((-.012 + .02 * c, .02 * s, z)))[0]
            X[j, i] = h[:]
    np.save(os.path.join(ROOT, 'shots', 'blender', 'cloth', 'huvudpunkter.npy'), X.astype(np.float32)); print('  masker', round(time.time() - T0), 's')
    L = [eyeball(1), eyeball(-1)]; vv = np.concatenate([p['v'] for p in L])
    for p in L: p['v'] = p['v'] + HEAD
    emit(rig, 'eyes', L, ONE('head'), W(vv))
    for nm, fem in (('lash', 0.), ('lash_f', 1.)): lv, lq, _ = hair.lashes(dict(fem=fem), B1); emit(rig, nm, [dict(v=lv + HEAD, q=lq, mat='lash')], ONE('head'), W(lv))
    G = dict(hair_col=(1 / 1.3,) * 3)
    def hp(h, k): return dict(v=h['v'] + HEAD, q=h['q'], mat=k if not h.get('alpha') else k + '_a', uv=h['uv'], n=h['n'], rgba=np.concatenate([h['col'][:, :1], h.get('tipk', np.zeros(len(h['v'])))[:, None], np.zeros((len(h['v']), 2))], 1))
    for nm, fem in (('brow', 0.), ('brow_f', 1.)): L = hair.brows(dict(hair_col=(.27,) * 3, fem=fem), B1); emit(rig, nm, [hp({**h, 'col': np.clip(h['col'] * 5, 0, 1)}, 'brow') for h in L], ONE('head'), W(np.concatenate([h['v'] for h in L])))
    for k in ('full', 'goatee', 'chin'):
        h = hair.beard(dict(hair_col=(.95,) * 3), B1, k)[0]; emit(rig, 'beard_' + k, [hp(h, 'beard')], hw, W(h['v']))
    export('heads.glb')


def har(pick=None):
    rig = armature(); hair.LITE = True; B = face.Base(1); RE = [gear.Rem(gear.skalle(), up, gap=gear.HUDHAR, back=.004 if up else -.004) for up in (False, True)]; G = dict(hair_col=(1 / 1.3 * .95,) * 3, fem=0.)
    for st in hair.STYLES:
        if pick and st not in pick: continue
        L = hair.build(G, B, st); O = []; SV = []; S1 = []; S2 = []; S3 = []
        for h in L:
            v = h['v']; d, n = B.dist(v); t = gear.tilt(v, gear.HA, gear.HC); r = np.hypot(t[:, 0] / .1045, t[:, 1] / .090); be = t[:, 2] + .022; ca = t[:, 2] + .012
            lim = np.clip(.0026 + np.clip(-be, 0, .2) * .55, .0026, 1); new = v - n * np.maximum(d - lim, 0)[:, None] * smooth(.075, .02, -be)[:, None]; SV.append(new + HEAD); S1.append(gear.strap_press(v, RE[0]) + HEAD); S2.append(gear.strap_press(v, RE[1]) + HEAD)
            fall = gear.HEM(np.arctan2(v[:, 1], v[:, 0])) - v[:, 2]; S3.append(v - n * np.maximum(d - .0075 - np.clip(fall, 0, .2) * .5, 0)[:, None] * smooth(.055, .012, fall)[:, None] + HEAD)  # det som sticker ut under huvan
            w = smooth(-.10, .02, v[:, 2]); w = np.maximum(w, .0); c = np.clip(h['col'][:, :1], 0, 1)
            O.append(dict(v=v + HEAD, q=h['q'], mat='tie' if h.get('tie') else ('hair_a' if h.get('alpha') else 'hair'), uv=h['uv'], uv2=np.stack([be, ca], 1), n=h['n'], rgba=np.concatenate([c, h.get('tipk', np.zeros(len(v)))[:, None], (smooth(.030, .050, v[:, 0]) * smooth(.152, .146, v[:, 2]))[:, None], np.clip(.5 + fall * 12, 0, 1)[:, None]], 1), W={'head': w, 'neck': (1 - w) * .5, 'chest': (1 - w) * .5}))
        v0_ = np.concatenate([p['v'] for p in O]); SH = {'hat': np.concatenate(SV)}
        for k_, S_ in (('strap', S1), ('strap_up', S2)):
            x_ = np.concatenate(S_); mv = (np.linalg.norm(x_ - v0_, axis=1) > .003).mean(); print('  ', st, k_, round(mv, 3))
            if mv > .002: SH[k_] = x_
        if (np.concatenate(S3)[:, 2] < HEAD[2] - .070).mean() > .02: SH['huva'] = np.concatenate(S3); print('  ', st, 'syns under huvan')
        emit(rig, 'hair_' + st, O, None, SH)
    export('hair.glb' if not pick else 'hair_test.glb')


if __name__ == '__main__':
    reset(); A = sys.argv[sys.argv.index('--') + 1:]; body.u_arm_ = lambda p: __import__('garments').u_arm(body.left(p)); dict(kropp=kropp, huvud=huvud, har=har)[A[0]](*([A[1:]] if len(A) > 1 else []))
