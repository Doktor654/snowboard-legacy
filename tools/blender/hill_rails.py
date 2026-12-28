"""The Hills räcken och boxar -> assets/models/hill_rails.glb, samma stil som props.py.
Kör: python tools/make_hill.py, sh tools/godot.sh --headless -s tools/export_rails.gd, sedan blender -b -P tools/blender/hill_rails.py"""
import sys, os, json
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lib import *
ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
V = Vector; X, Y, Z = V((1, 0, 0)), V((0, 1, 0)), V((0, 0, 1))


def uvs(o, scale=1.0):  # boxprojektion i meter
    me = o.data; uv = me.uv_layers.get('UVMap') or me.uv_layers.new(name='UVMap')
    for p in me.polygons:
        n = p.normal; a = max(range(3), key=lambda i: abs(n[i]))
        for li in p.loop_indices:
            c = me.vertices[me.loops[li].vertex_index].co
            uv.data[li].uv = ((c.y, c.z), (c.x, c.z), (c.x, c.y))[a]; uv.data[li].uv *= scale


reset(); g2b = lambda p: V((p[0], -p[2], p[1]))
for r in json.load(open(os.path.join(ROOT, 'data', 'hill_rails_geo.json'))):
    pts = [g2b(p) for p in r['points']]; o0 = pts[0].copy(); loc = [p - o0 for p in pts]
    if r['box']:
        bm = bmesh.new(); a, b = loc[0], loc[-1]; d = b - a; L = d.length; dn = d.normalized(); up = X.cross(dn).normalized(); mid = (a + b) / 2
        rot = Matrix((X, dn, up)).transposed().to_4x4()
        box(bm, mid - up * .02, (.60, L, .04), rot, .006); top = obj('top', bm, mat('hdpe'))
        bm = bmesh.new()
        for s in (-1, 1): tube(bm, [a + X * s * .30 - up * .018, b + X * s * .30 - up * .018], [.026, .026], 8)
        cop = obj('coping', bm, mat('rust'))
        bm = bmesh.new(); lo = min(p[3] - p[1] for p in r['posts']) - .35  # plywoodsidor ner i snön
        for s in (-1, 1):
            q = [a + X * s * .285 - up * .04, b + X * s * .285 - up * .04]; q += [q[1] + Z * lo, q[0] + Z * lo]
            vs = [bm.verts.new(p) for p in q] + [bm.verts.new(p - X * s * .03) for p in q]
            for f in ((0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)): bm.faces.new([vs[i] for i in f])
        for e in (a, b): box(bm, e + Z * (lo / 2 - .04) + (dn if e is a else -dn) * .02, (.56, .03, abs(lo)), None)
        for i in range(1, int(L // 1.2)):
            for s in (-1, 1): box(bm, a + dn * i * 1.2 + X * s * .30 - Z * .32, (.04, .07, .5), None)
        o = join([top, cop, obj('side', bm, mat('plywood'), smooth=False)], 'rail_' + r['id'])
    else:
        bm = bmesh.new(); pp = [loc[0] - (loc[1] - loc[0]).normalized() * .02]; long = len(loc) > 8
        for i, p in enumerate(loc):
            if 0 < i < len(loc) - 1 and not long:
                a = (loc[i - 1] - p).normalized(); b = (loc[i + 1] - p).normalized(); pp += [p + a * .25, p + a * .08, p + b * .08, p + b * .25]
            elif not long or i in (0, len(loc) - 1) or i % 2 == 0: pp.append(p)  # det följsamma räcket har en punkt per meter, varannan räcker för ögat
        e = (loc[-1] - loc[-2]).normalized(); pp += [loc[-1] + e * .1 - Z * .03, loc[-1] + e * .16 - Z * .14, loc[-1] + e * .17 - Z * .8]
        dwn = [q - Z * .05 for q in pp]; dwn[0] = pp[0] - Z * .8
        dwn.insert(1, pp[0] - Z * .12)
        tube(bm, dwn, [.05] * len(dwn), 10 if long else 12, up=(1, 0, 0)); par = obj('tube', bm, mat('rust')); bm = bmesh.new()
        for x_, y_, z_, gy in r['posts']:
            p = g2b((x_, y_, z_)) - o0; h = y_ - gy + .4
            box(bm, p - Z * (h / 2 + .07), (.06, .06, h - .04), None); box(bm, p - Z * (y_ - gy + .0), (.55, .07, .06), None)
            for s in (-1, 1): tube(bm, [p + X * s * .24 - Z * (y_ - gy), p - Z * .16], [.016, .016], 6)
        o = join([par, obj('posts', bm, mat('steel'), smooth=False)], 'rail_' + r['id'])
    uvs(o, .5); bake_ao([o], .4, 16)
export(os.path.join(ROOT, 'assets', 'models', 'hill_rails.glb'), export_animations=False)
for o in bpy.data.objects: o.data.calc_loop_triangles(); print(o.name, len(o.data.loop_triangles))
