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
    bg = bmesh.new(); bs = bmesh.new(); melt = []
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
        k = max(3, round(6.2 - 3 * t)); m = k * 4 if l < layers - 2 else 9; lobe = random.Random(seed * 31 + l).random() * 6.28
        size = wave(k, seed * 7 + l); fall = wave(k, seed * 13 + l); T = .13 + .115 * rr; rows = []
        prof = ((.40, .15), (.68, .90), (.88, .95), (.985, .15), (.87, -.95)) if l < layers - 3 else ((.40, .2), (.76, 1.0), (.98, .30), (.86, -.8))
        for f, up in prof:
            row = []
            for i in range(m):
                a = lobe + math.tau * i / m; bump = .5 + .5 * math.cos(a * k - lobe * k)
                R = rr * (.58 + .27 * bump ** .38 + .10 * size(a))  # så långt ut når kudden
                rad = R * f; slope = z + th - (th + drop) * rad / rr
                tk = T * (.55 + .45 * bump) * (.8 + .4 * size(a + 1))
                row.append(bs.verts.new((math.cos(a) * rad, math.sin(a) * rad, slope + tk * up - .02)))
                melt.append((fall(a), z + th * .75 - (th * .55 + drop) * .3 * f))
            rows.append(row)
        for a, b in zip(rows, rows[1:]):
            for i in range(m): j = (i + 1) % m; bs.faces.new((a[i], b[i], b[j], a[j]))
    # toppen: en liten mössa av snö
    z = h * .94 + h / layers * 1.35; tip = []; m = 7
    for dz, rad in ((-1.02, .05), (-.94, .155), (-.66, .175), (-.34, .135), (-.10, .085)):
        tip.append([bs.verts.new((math.cos(math.tau * i / m) * rad * (1 + .16 * math.sin(i * 2.6 + dz * 5 + seed)) + .05 * (1 + dz), math.sin(math.tau * i / m) * rad, z + dz + .05 * math.sin(i * 1.8 + seed))) for i in range(m)]); melt += [(.30, z + dz - .2)] * m
    p = bs.verts.new((.055, 0, z + .03)); melt.append((.30, z - .25))
    for a, b in zip(tip, tip[1:]):
        for i in range(m): bs.faces.new((a[i], a[(i + 1) % m], b[(i + 1) % m], b[i]))
    for i in range(m): bs.faces.new((tip[-1][i], tip[-1][(i + 1) % m], p))
    g = obj('g', bg, mat('needle'), smooth=False); s = obj('s', bs, mat('snowcap')); uvs(tr); uvs(g)
    uv = s.data.uv_layers.new(name='UVMap')
    for lp in s.data.loops: uv.data[lp.index].uv = (melt[lp.vertex_index][0], 1 - melt[lp.vertex_index][1])  # glTF vänder v
    bake_ao([tr, g, s], 1.4, 14)
    o = join([tr, g, s], name); print(name, 'trianglar', sum(len(p.vertices) - 2 for p in o.data.polygons)); return o


tree('tree_a', 9.5, 2.1, 9, 1); tree('tree_b', 6.8, 1.7, 7, 2); tree('tree_c', 12.5, 2.4, 11, 3)
export(os.path.join(ROOT, 'assets', 'models', 'trees.glb'), export_animations=False)
