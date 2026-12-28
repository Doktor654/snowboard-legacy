"""Snötyngda granar och snön ovanpå stenarna -> assets/models/trees.glb
Kör: blender -b -P tools/blender/trees.py   (sedan tools/make_impostors.tscn, så att bilderna på avstånd stämmer)
Barren och stammen är samma form som i props.py. Snön är tjocka kuddar som ligger på varje varv av grenar. Kuddarnas UV bär
ett slumptal per kudde (u) och höjden där kudden göms mellan barren (v): treeload.gdshaderinc drar in den när granen har mindre snö."""
import sys, os, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lib import *
ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
V = Vector
reset()


def uvs(o, scale=.5):
    me = o.data; uv = me.uv_layers.get('UVMap') or me.uv_layers.new(name='UVMap')
    for p in me.polygons:
        n = p.normal; a = max(range(3), key=lambda i: abs(n[i]))
        for li in p.loop_indices:
            c = me.vertices[me.loops[li].vertex_index].co
            uv.data[li].uv = ((c.y, c.z), (c.x, c.z), (c.x, c.y))[a]; uv.data[li].uv *= scale


def wave(k, seed):  # mjuk slumpkurva runt varvet, 0-1, med k toppar
    q = random.Random(seed); v = [q.random() for _ in range(k)]
    def f(a):
        x = (a / math.tau * k) % k; i = int(x); t = x - i; t = t * t * (3 - 2 * t); return v[i % k] * (1 - t) + v[(i + 1) % k] * t
    return f


def tree(name, h, r, layers, seed):
    q = random.Random(seed); bm = bmesh.new(); tube(bm, [(0, 0, -.6), (0, 0, h * .3), (0, 0, h * .92)], [r * .085, r * .07, .02], 7); tr = obj('t', bm, mat('bark'))
    bg = bmesh.new(); bs = bmesh.new(); melt = []; soft = []
    for l in range(layers):
        t = l / (layers - 1); z = h * (.14 + .80 * t); rr = r * (1 - t) ** .85 + .16; n = max(7, int(15 - 6 * t)); drop = rr * (.52 - .12 * t); th = h / layers * 1.35; off = q.random() * 6
        top = bg.verts.new((0, 0, z + th)); ring = []; inner = bg.verts.new((0, 0, z + .10 * th)); q2 = random.Random(seed * 100 + l)
        for i in range(n * 2):
            a = off + math.tau * i / (n * 2); rad = rr * ((1.0 if i % 2 == 0 else .62) + q2.uniform(-.13, .13))
            ring.append(bg.verts.new((math.cos(a) * rad, math.sin(a) * rad, z - drop * (rad / rr) + q2.uniform(-.05, .05) * rr)))
        for i in range(n * 2):
            j = (i + 1) % (n * 2); bg.faces.new((top, ring[i], ring[j])); bg.faces.new((inner, ring[j], ring[i]))
        # snökudden: följer grenarnas lutning, tjockast ute på grenen och rund i kanten, med några stora lober runt om
        if l == layers - 1: continue  # toppen har en egen mössa
        near = t < .5; k = max(3, round(6.2 - 3 * t)); m = k * (5 if near else 4) if l < layers - 2 else 9; lobe = random.Random(seed * 31 + l).random() * 6.28
        size = wave(k, seed * 7 + l); fall = wave(k, seed * 13 + l); T = .14 + .12 * rr; rows = []
        # tvärsnittet inifrån och ut: (hur långt ut, hur högt över barren, normalens lutning i grader). Kanten är rund och hänger lite.
        prof = ((.40, .15, 62), (.68, .88, 62), (.86, .98, 48), (.96, .62, 24), (1.0, .05, -8), (.965, -.52, -46), (.86, -.95, -74)) if near else ((.40, .2, 60), (.74, .98, 52), (.96, .45, 14), (.97, -.35, -38), (.86, -.8, -72))
        for f, up, tilt in prof:
            row = []
            for i in range(m):
                a = lobe + math.tau * i / m; bump = 1 - (.5 - .5 * math.cos((a - lobe) * k)) ** 2
                R = rr * (.585 + .225 * bump + .10 * size(a))  # så långt ut når kudden
                rad = R * f; slope = z + th - (th + drop) * rad / rr
                tk = T * (.50 + .50 * bump) * (.8 + .4 * size(a + 1))
                row.append(bs.verts.new((math.cos(a) * rad, math.sin(a) * rad, slope + tk * up - .02)))
                melt.append((fall(a), z + th * .75 - (th * .55 + drop) * .3 * f)); e = math.radians(tilt); soft.append(V((math.cos(a) * math.cos(e), math.sin(a) * math.cos(e), math.sin(e))))
            rows.append(row)
        for a, b in zip(rows, rows[1:]):
            for i in range(m): j = (i + 1) % m; bs.faces.new((a[i], b[i], b[j], a[j]))
    # toppen: en liten mössa av snö
    z = h * .94 + h / layers * 1.35; tip = []; m = 7; q = h / layers * 1.35
    for f, rad in ((-1.0, .08), (-.95, .20), (-.78, .195), (-.52, .135), (-.27, .105), (-.07, .065)):
        tip.append([bs.verts.new((math.cos(math.tau * i / m) * rad * (1 + .14 * math.sin(i * 2.6 + f * 9 + seed)) + .05 * (1 + f), math.sin(math.tau * i / m) * rad, z + f * q + .05 * math.sin(i * 1.8 + seed))) for i in range(m)]); melt += [(.30, z + f * q * .8 - .2)] * m; soft += [None] * m
    p = bs.verts.new((.055, 0, z + .03)); melt.append((.30, z - .25)); soft.append(None)
    for a, b in zip(tip, tip[1:]):
        for i in range(m): bs.faces.new((a[i], a[(i + 1) % m], b[(i + 1) % m], b[i]))
    for i in range(m): bs.faces.new((tip[-1][i], tip[-1][(i + 1) % m], p))
    g = obj('g', bg, mat('needle'), smooth=False); s = obj('s', bs, mat('snowcap')); uvs(tr); uvs(g)
    uv = s.data.uv_layers.new(name='UVMap')
    for lp in s.data.loops: uv.data[lp.index].uv = (melt[lp.vertex_index][0], 1 - melt[lp.vertex_index][1])  # glTF vänder v
    bake_ao([tr, g, s], 1.4, 14)
    first = len(tr.data.vertices) + len(g.data.vertices); sn = [v.normal.copy() for v in s.data.vertices]
    o = join([tr, g, s], name); me = o.data; nn = []
    for p in me.polygons:  # snöns normaler dras mot en jämn rundning, så att gränsen mellan sol och skugga blir mjuk och inte följer trianglarna
        for li in p.loop_indices:
            i = me.loops[li].vertex_index - first
            nn.append((sn[i] if soft[i] is None else sn[i].lerp(soft[i], .68).normalized()) if i >= 0 else (p.normal if not p.use_smooth else me.vertices[i + first].normal))
    me.normals_split_custom_set(nn)
    print(name, 'trianglar', sum(len(p.vertices) - 2 for p in o.data.polygons)); return o


tree('tree_a', 9.5, 2.1, 9, 1); tree('tree_b', 6.8, 1.7, 7, 2); tree('tree_c', 12.5, 2.4, 11, 3)


# ---------------------------------------------------------------- snön på backens stenar
from mathutils.bvhtree import BVHTree
for i in range(2):
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=3, radius=1.0)  # samma sten som i props.py
    for v in bm.verts: p = v.co.copy(); v.co = V((p.x * 1.3, p.y, p.z * .75)) * (1 + .55 * fbm(p + V((i * 9, 0, 0)), .9)); v.co.z = max(v.co.z, -.5)
    rock = BVHTree.FromBMesh(bm); bm.free(); down = lambda x, y: rock.ray_cast(V((x, y, 3)), V((0, 0, -1)))
    M = 20; top = down(0, 0)[0].z; far = []; droop = wave(4, 71 + i)
    for k in range(M):  # hur långt ut snön når: tills stenen blir brant
        a = math.tau * k / M; r = .2
        while r < 1.6:
            h = down(math.cos(a) * r, math.sin(a) * r)
            if h[0] is None or h[1].z < .50 or h[0].z < top * .30: break
            r += .02
        far.append(r)
    far = [(far[k - 2] + 2 * far[k - 1] + 3 * far[k] + 2 * far[(k + 1) % M] + far[(k + 2) % M]) / 9 * (.94 + .16 * droop(math.tau * k / M)) for k in range(M)]
    bm = bmesh.new(); rows = []; T = .17
    for f, up in ((.35, 1.0), (.68, .98), (.88, .80), (.98, .42), (1.0, .02), (.93, -.35)):
        row = []
        for k in range(M):
            a = math.tau * k / M; r = far[k] * f; h = None
            while h is None: h = down(math.cos(a) * r, math.sin(a) * r)[0]; r -= .02
            row.append(bm.verts.new((math.cos(a) * far[k] * f, math.sin(a) * far[k] * f, h.z + T * up)))
        rows.append(row)
    c = bm.verts.new((0, 0, top + T * 1.02))
    for k in range(M):
        bm.faces.new((c, rows[0][k], rows[0][(k + 1) % M]))
        for a, b in zip(rows, rows[1:]): bm.faces.new((a[k], b[k], b[(k + 1) % M], a[(k + 1) % M]))
    for _ in range(2): bmesh.ops.smooth_vert(bm, verts=[c] + rows[0] + rows[1], factor=.5, use_axis_x=True, use_axis_y=True, use_axis_z=True)
    o = obj(f'rock_snow_{i}', bm, mat('snowcap')); uvs(o); bake_ao([o], .4, 8)
export(os.path.join(ROOT, 'assets', 'models', 'trees.glb'), export_animations=False)
