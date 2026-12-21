"""Rails, boxar, träd, containrar, liftstolpar, skyltar -> assets/models/props.glb och rails.glb
Kör: blender -b -P tools/blender/props.py   (efter tools/export_rails.gd)"""
import sys, os, json, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lib import *
ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
V = Vector; X, Y, Z = V((1, 0, 0)), V((0, 1, 0)), V((0, 0, 1))


def uvs(o, scale=1.0):
    """Boxprojektion i meter"""
    me = o.data; uv = me.uv_layers.get('UVMap') or me.uv_layers.new(name='UVMap')
    for p in me.polygons:
        n = p.normal; a = max(range(3), key=lambda i: abs(n[i]))
        for li in p.loop_indices:
            c = me.vertices[me.loops[li].vertex_index].co
            uv.data[li].uv = ((c.y, c.z), (c.x, c.z), (c.x, c.y))[a]; uv.data[li].uv *= scale


def done(o, ao=.6, scale=.5, flat=False):
    uvs(o, scale)
    if flat: o.data.shade_flat()
    bake_ao([o], ao, 16); return o


# ---------------------------------------------------------------- rails på sina riktiga platser
reset(); g2b = lambda p: V((p[0], -p[2], p[1]))
geo = json.load(open(os.path.join(ROOT, 'data', 'rails_geo.json')))
for r in geo:
    pts = [g2b(p) for p in r['points']]; o0 = pts[0].copy(); loc = [p - o0 for p in pts]
    if r['box']:
        bm = bmesh.new(); a, b = loc[0], loc[-1]; d = (b - a); L = d.length; dn = d.normalized(); up = X.cross(dn).normalized(); mid = (a + b) / 2
        rot = Matrix((X, dn, up)).transposed().to_4x4()
        box(bm, mid - up * .02, (.60, L, .04), rot, .006); top = obj('top', bm, mat('hdpe'))
        bm = bmesh.new()
        for s in (-1, 1): tube(bm, [a + X * s * .30 - up * .018, b + X * s * .30 - up * .018], [.026, .026], 8)
        cop = obj('coping', bm, mat('rust'))
        bm = bmesh.new()  # plywoodsidor ner i snön
        lo = min(p[3] - p[1] for p in r['posts']) - .35
        for s in (-1, 1):
            q = [a + X * s * .285 - up * .04, b + X * s * .285 - up * .04]; q += [q[1] + Z * lo, q[0] + Z * lo]
            vs = [bm.verts.new(p) for p in q] + [bm.verts.new(p - X * s * .03) for p in q]
            for f in ((0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)): bm.faces.new([vs[i] for i in f])
        for e in (a, b): box(bm, e + Z * (lo / 2 - .04) + (dn if e is a else -dn) * .02, (.56, .03, abs(lo)), None)
        for i in range(1, int(L // 1.2)):
            for s in (-1, 1): box(bm, a + dn * i * 1.2 + X * s * .30 - Z * .32, (.04, .07, .5), None)
        sd = obj('side', bm, mat('plywood'), smooth=False); o = join([top, cop, sd], 'rail_' + r['id'])
    else:
        bm = bmesh.new(); pp = [loc[0] - (loc[1] - loc[0]).normalized() * .02]
        for i, p in enumerate(loc):
            if 0 < i < len(loc) - 1:
                a = (loc[i - 1] - p).normalized(); b = (loc[i + 1] - p).normalized(); pp += [p + a * .25, p + a * .08, p + b * .08, p + b * .25]
            else: pp.append(p)
        e = (loc[-1] - loc[-2]).normalized(); pp += [loc[-1] + e * .1 - Z * .03, loc[-1] + e * .16 - Z * .14, loc[-1] + e * .17 - Z * .8]
        dwn = [q - Z * .05 for q in pp]; dwn[0] = pp[0] - Z * .8
        dwn.insert(1, pp[0] - Z * .12)
        tube(bm, dwn, [.05] * len(dwn), 12, up=(1, 0, 0)); par = obj('tube', bm, mat('rust')); bm = bmesh.new()
        for x_, y_, z_, gy in r['posts']:
            p = g2b((x_, y_, z_)) - o0; h = y_ - gy + .4
            box(bm, p - Z * (h / 2 + .07), (.06, .06, h - .04), None); box(bm, p - Z * (y_ - gy + .0), (.55, .07, .06), None)
            for s in (-1, 1): tube(bm, [p + X * s * .24 - Z * (y_ - gy), p - Z * .16], [.016, .016], 6)
        o = join([par, obj('posts', bm, mat('steel'), smooth=False)], 'rail_' + r['id'])
    done(o, .4)
export(os.path.join(ROOT, 'assets', 'models', 'rails.glb'), export_animations=False)

# ---------------------------------------------------------------- rekvisita
reset(); rnd = random.Random(11)


def tree(name, h, r, layers, seed):
    q = random.Random(seed); bm = bmesh.new(); tube(bm, [(0, 0, -.6), (0, 0, h * .3), (0, 0, h * .92)], [r * .085, r * .07, .02], 7); tr = obj('t', bm, mat('bark'))
    bg = bmesh.new(); bs = bmesh.new()
    for l in range(layers):  # hängande grenverk i lager, ojämna spetsar, snö ovanpå
        t = l / (layers - 1); z = h * (.14 + .80 * t); rr = r * (1 - t) ** .85 + .16; n = max(7, int(15 - 6 * t)); drop = rr * (.52 - .12 * t); th = h / layers * 1.35; off = q.random() * 6
        for bmx, k, dz in ((bg, 1.0, 0), (bs, .80, .05)):
            top = bmx.verts.new((0, 0, z + th + dz)); ring = []; inner = bmx.verts.new((0, 0, z + (.10 if bmx is bg else .30) * th))
            q2 = random.Random(seed * 100 + l)
            for i in range(n * 2):
                a = off + math.tau * i / (n * 2); rad = rr * k * ((1.0 if i % 2 == 0 else .62) + q2.uniform(-.13, .13))
                ring.append(bmx.verts.new((math.cos(a) * rad, math.sin(a) * rad, z - drop * (rad / rr) + dz + q2.uniform(-.05, .05) * rr)))
            for i in range(n * 2):
                j = (i + 1) % (n * 2); bmx.faces.new((top, ring[i], ring[j])); bmx.faces.new((inner, ring[j], ring[i]))
    o = join([tr, obj('g', bg, mat('needle'), smooth=False), obj('s', bs, mat('snowcap'), smooth=False)], name)
    uvs(o); bake_ao([o], 1.4, 14); return o


tree('tree_a', 9.5, 2.1, 9, 1); tree('tree_b', 6.8, 1.7, 7, 2); tree('tree_c', 12.5, 2.4, 11, 3)
for i in range(2):  # sten
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=3, radius=1.0)
    for v in bm.verts: p = v.co.copy(); v.co = V((p.x * 1.3, p.y, p.z * .75)) * (1 + .55 * fbm(p + V((i * 9, 0, 0)), .9)); v.co.z = max(v.co.z, -.5)
    done(obj(f'rock_{i}', bm, mat('rock'), smooth=False), .8)
bm = bmesh.new()  # liftstolpe
tube(bm, [(0, 0, -1), (0, 0, 5), (0, 0, 10.6)], [.30, .26, .20], 12); st = obj('p', bm, mat('paint')); bm = bmesh.new()
box(bm, (0, 0, 10.7), (5.2, .28, .30), None, .03); box(bm, (0, 0, .25), (1.1, 1.1, .5), None, .05)
for s in (-1, 1):
    box(bm, (s * 2.4, 0, 10.45), (.16, 1.9, .14), None)
    for k in range(4): tube(bm, [(s * 2.4 - .07, -.75 + k * .5, 10.36), (s * 2.4 + .07, -.75 + k * .5, 10.36)], [.17, .17], 10)
for k in range(16): box(bm, (0, -.36, 1.5 + k * .55), (.42, .03, .03), None)
for s in (-1, 1): box(bm, (s * .2, -.36, 5.6), (.03, .03, 8.6), None)
done(join([st, obj('q', bm, mat('steel'), smooth=False)], 'lift_pole'))
bm = bmesh.new(); tube(bm, [(0, 0, 0), (0, 0, -1.0), (.0, .35, -1.4), (0, .35, -2.3)], [.03] * 4, 6)  # stolslift
for s in (-1, 1): tube(bm, [(s * .85, .35, -1.75), (s * .85, .30, -2.35), (s * .85, -.30, -2.35)], [.022] * 3, 6)
tube(bm, [(-.85, .35, -1.75), (.85, .35, -1.75)], [.025] * 2, 6); fr = obj('f', bm, mat('steel')); bm = bmesh.new(); box(bm, (0, 0, -2.33), (1.7, .50, .06), None, .02); box(bm, (0, .30, -2.0), (1.7, .05, .42), None, .02)
done(join([fr, obj('s', bm, mat('plywood'), smooth=False)], 'lift_chair'))
bm = bmesh.new(); L, W_, H_ = 6.0, 2.4, 2.55  # container med korrugerad plåt
def corr(p0, d, n_, length, h, c=.05):
    k = int(length / .15); pr = None
    for i in range(k + 1):
        f = c if (i // 2) % 2 else 0; a = bm.verts.new(p0 + d * (i / k * length) + n_ * -f); b = bm.verts.new(a.co + Z * h)
        if pr: bm.faces.new((pr[0], a, b, pr[1]))
        pr = (a, b)
corr(V((-W_ / 2, -L / 2, .15)), Y, -X, L, H_ - .3); corr(V((W_ / 2, -L / 2, .15)), Y, X, L, H_ - .3); corr(V((-W_ / 2, L / 2, .15)), X, Y, W_, H_ - .3)
box(bm, (0, 0, H_ - .06), (W_ - .02, L - .02, .06)); box(bm, (0, 0, .12), (W_ - .02, L - .02, .1))
for s in (-1, 1): box(bm, (s * .59, -L / 2 + .03, H_ / 2), (1.14, .05, H_ - .34), None, .01)
sk = obj('c', bm, mat('container'), smooth=False); bm = bmesh.new()
for x in (-1, 1):
    for y in (-1, 1): box(bm, (x * (W_ / 2 - .05), y * (L / 2 - .05), H_ / 2), (.13, .13, H_), None, .01)
    for z in (.08, H_ - .08): box(bm, (x * (W_ / 2 - .05), 0, z), (.12, L, .15), None, .01)
    for q in (.25, .85): tube(bm, [(x * q, -L / 2 - .03, .3), (x * q, -L / 2 - .03, H_ - .3)], [.022] * 2, 6)
for y in (-1, 1):
    for z in (.08, H_ - .08): box(bm, (0, y * (L / 2 - .05), z), (W_, .12, .15), None, .01)
fr = obj('f', bm, mat('container_frame'), smooth=False); bm = bmesh.new(); bmesh.ops.create_grid(bm, x_segments=14, y_segments=26, size=1)
for v in bm.verts: ex = min(1 - abs(v.co.x), 1 - abs(v.co.y)); v.co = V((v.co.x * W_ / 2 * 1.02, v.co.y * L / 2 * 1.01, H_ - .02 + .20 * min(1, ex * 6) ** .5 * (1 + .5 * fbm(v.co * 2, 1))))
done(join([sk, fr, obj('s', bm, mat('snowcap'))], 'container'), .9)
bm = bmesh.new()  # skylt
for s in (-1, 1): box(bm, (s * .62, .04, .55), (.09, .07, 2.7), None, .008)
box(bm, (0, .07, .95), (1.3, .03, .10)); fr = obj('f', bm, mat('plywood'), smooth=False)
bm = bmesh.new(); box(bm, (0, -.015, 1.25), (1.66, .035, 1.10)); bk = obj('b', bm, mat('plywood'), smooth=False); done(join([fr, bk], 'sign'), .4)
bm = bmesh.new(); uvl = bm.loops.layers.uv.new('UVMap'); f = bm.faces.new([bm.verts.new((x, -.036, z)) for x, z in ((-.82, .71), (.82, .71), (.82, 1.79), (-.82, 1.79))])
for l, u in zip(f.loops, ((0, 0), (1, 0), (1, 1), (0, 1))): l[uvl].uv = u
o = obj('sign_face', bm, mat('sign_face'), smooth=False); bake_ao([o], .2, 6)
bm = bmesh.new(); prof = [(0, .29), (.02, .30), (.28, .29), (.30, .305), (.32, .29), (.58, .29), (.60, .305), (.62, .29), (.86, .30), (.88, .29)]  # oljefat
loft(bm, [(V((0, 0, z)), X, Y, r_, r_) for z, r_ in prof], 18); done(obj('barrel', bm, mat('container'), smooth=False), .4)
bm = bmesh.new()  # pallar
for k in range(4):
    z = k * .15; a = Matrix.Rotation(math.radians(rnd.uniform(-7, 7)), 4, 'Z')
    for i in range(5): box(bm, a @ V((0, -.48 + i * .24, z + .13)), (1.2, .16, .022), a)
    for i in range(3): box(bm, a @ V((-.52 + i * .52, 0, z + .06)), (.10, 1.1, .10), a)
done(obj('pallets', bm, mat('plywood'), smooth=False), .4)
bm = bmesh.new()  # högtalarstapel
for z, s in ((.5, 1.0), (1.35, .7)): box(bm, (0, 0, z), (.95, .7, s), None, .02)
bx = obj('b', bm, mat('speaker'), smooth=False); bm = bmesh.new()
for x, z, r_ in ((-.22, .30, .18), (.22, .30, .18), (-.22, .72, .18), (.22, .72, .18), (0, 1.35, .27)): tube(bm, [(x, -.345, z), (x, -.37, z), (x, -.355, z)], [r_, r_ * .96, r_ * .55], 18)
done(join([bx, obj('c', bm, mat('steel'))], 'speaker'), .4)
bm = bmesh.new()  # portal till start och mål
for s in (-1, 1):
    for y in (-.25, .25): tube(bm, [(s * 5.2, y, -1), (s * 5.2, y, 5.2)], [.045] * 2, 8)
    for k in range(9): tube(bm, [(s * 5.2, -.25, k * .6 - .2), (s * 5.2, .25, k * .6 + .4)], [.022] * 2, 6)
for z in (4.0, 5.2):
    for y in (-.25, .25): tube(bm, [(-5.2, y, z), (5.2, y, z)], [.04] * 2, 8)
done(obj('arch', bm, mat('steel')), .3)
bm = bmesh.new(); uvl = bm.loops.layers.uv.new('UVMap')
for y, fl in ((-.30, 1), (.30, -1)):
    f = bm.faces.new([bm.verts.new((x * fl, y, z)) for x, z in ((-4.9, 3.98), (4.9, 3.98), (4.9, 5.2), (-4.9, 5.2))])
    for l, u in zip(f.loops, ((0, 0), (1, 0), (1, 1), (0, 1))): l[uvl].uv = u
me = bpy.data.meshes.new('banner'); bm.to_mesh(me); me.materials.append(mat('banner')); o = bpy.data.objects.new('banner', me); bpy.context.scene.collection.objects.link(o); bake_ao([o], .2, 6)
bm = bmesh.new()  # värmestuga
box(bm, (0, 0, 1.3), (4.2, 3.2, 3.2), None, .02); w = obj('w', bm, mat('plywood'), smooth=False); bm = bmesh.new()
for s in (-1, 1): box(bm, (s * 1.25, 0, 3.35), (2.9, 3.9, .10), Matrix.Rotation(math.radians(s * 24), 4, 'Y'))
rf = obj('r', bm, mat('rust'), smooth=False); bm = bmesh.new()
for s in (-1, 1): box(bm, (s * 1.27, 0, 3.52), (2.9, 3.95, .24), Matrix.Rotation(math.radians(s * 24), 4, 'Y'), .08)
sn = obj('s', bm, mat('snowcap')); bm = bmesh.new(); box(bm, (.9, -1.62, 1.75), (1.1, .06, .8), None, .01); gl = obj('g', bm, mat('window'), smooth=False); bm = bmesh.new(); box(bm, (-.9, -1.62, 1.05), (.95, .06, 2.1), None, .01)
done(join([w, rf, sn, gl, obj('d', bm, mat('container'), smooth=False)], 'hut'), .9)
bm = bmesh.new(); tube(bm, [(0, 0, -.4), (0, 0, 1.35)], [.028, .024], 7); a = obj('a', bm, mat('bamboo')); bm = bmesh.new(); tube(bm, [(0, 0, 1.02), (0, 0, 1.3)], [.034, .031], 7); done(join([a, obj('b', bm, mat('gate'))], 'gate_pole'), .2)
bm = bmesh.new()
for k in range(3):
    n = 18; c = V((0, 0, .12 + k * .22)); ring = [(c + V((math.cos(math.tau * i / n) * .30, math.sin(math.tau * i / n) * .30, 0))) for i in range(n + 1)]; tube(bm, ring, [.11] * (n + 1), 8)
done(obj('tires', bm, mat('speaker')), .3)
export(os.path.join(ROOT, 'assets', 'models', 'props.glb'), export_animations=False)
for o in bpy.data.objects: o.data.calc_loop_triangles(); print(o.name, len(o.data.loop_triangles))
