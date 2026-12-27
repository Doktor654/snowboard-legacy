"""Sakerna på ryggen -> assets/models/back.glb.   blender -b -P tools/blender/back.py
Varje sak är ett nät med ett material och en bild (tools/make_back.py). Origo ligger mitt på den sida som vilar mot ryggen,
-X pekar ut från ryggen, +Y mot nosen, +Z uppåt, meter. Scriptet scripts/rider/back_item.gd hänger dem på åkaren.
UV = bilden. UV2.x = färgval: 0 bildens egen, .25/.5/.75 saken färgas (grund, front, accent). UV2.y = 1: bilden är en mask.
Färg: r = skuggning, g = pumpar med basen, b = lyser (kassen: burken skymtar igenom), a = fladdrar."""
import sys, os, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from lib import *
from make_back import BOX, SW
ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
V = Vector; X, Y, Z = V((1, 0, 0)), V((0, 1, 0)), V((0, 0, 1)); OUT = V((-1, 0, 0)); TAU = math.tau
def mix(a, b, t): return a + (b - a) * t
def sm(a, b, t): t = max(0, min(1, (t - a) / (b - a))); return t * t * (3 - 2 * t)


# ------------------------------------------------------------ delar med bildplats och färgkanaler
def piece(bm, uv, tint=0., mask=0., pulse=0., glow=0., flap=0., smooth=True, recalc=True):
    """uv: färgprovets nummer, eller funktion (punkt, yta) -> (x, y) i px från bildens övre vänstra hörn"""
    if recalc: bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new('d'); bm.normal_update(); bm.to_mesh(me); bm.free()
    a = me.uv_layers.new(name='UVMap'); b = me.uv_layers.new(name='UV2'); c = me.color_attributes.new('Col', 'FLOAT_COLOR', 'POINT')
    if isinstance(uv, int): x, y, w, h = SW(uv); fix = (x + w / 2, y + h / 2); uv = lambda p, f: fix
    for f in me.polygons:
        for li in f.loop_indices:
            q = uv(me.vertices[me.loops[li].vertex_index].co, f); a.data[li].uv = (q[0] / 1024, 1 - q[1] / 1024); b.data[li].uv = (tint, 1 - mask)
    val = lambda q, p: q(p) if callable(q) else q
    for v in me.vertices: c.data[v.index].color = (1, val(pulse, v.co), val(glow, v.co), val(flap, v.co))
    me.shade_smooth() if smooth else me.shade_flat()
    o = bpy.data.objects.new('d', me); bpy.context.scene.collection.objects.link(o); return o


def finish(objs, name, dist=.09, dark=1.2):
    o = join(objs, name); me = o.data; me.materials.clear(); me.materials.append(mat('back'))
    from mathutils.bvhtree import BVHTree
    t = BVHTree.FromPolygons([v.co for v in me.vertices], [list(p.vertices) for p in me.polygons]); n = 20; ds = []
    for i in range(n): z = 1 - (i + .5) / n; r = math.sqrt(1 - z * z); ds.append(V((r * math.cos(i * 2.4), r * math.sin(i * 2.4), z)))
    c = me.color_attributes['Col']
    for v in me.vertices:
        q = Z.rotation_difference(v.normal); p = v.co + v.normal * .003; hit = 0
        for d in ds:
            h = t.ray_cast(p, q @ d, dist)
            if h[0] is not None: hit += 1 - h[3] / dist
        k = c.data[v.index].color; c.data[v.index].color = (max(0, 1 - dark * hit / n), k[1], k[2], k[3])
    print('  %s: %d trianglar' % (name, sum(len(p.vertices) - 2 for p in me.polygons)), [round(v, 3) for v in (*o.bound_box[0], *o.bound_box[6])]); return o


def lathe(bm, c, axis, prof, seg=24, up=Z, cap=True):
    """prof: (längs axeln, radie)"""
    a = V(axis).normalized(); u = V(up) - a * a.dot(V(up)); u = u if u.length > .1 else X - a * a.dot(X); u.normalize(); w = a.cross(u); R = []
    for d, r in prof:
        if r < 1e-5: R.append([bm.verts.new(V(c) + a * d)]); continue
        R.append([bm.verts.new(V(c) + a * d + (u * math.cos(TAU * i / seg) + w * math.sin(TAU * i / seg)) * r) for i in range(seg)])
    for p, q in zip(R, R[1:]):
        for i in range(seg):
            j = (i + 1) % seg
            if len(p) == 1: bm.faces.new((p[0], q[j], q[i]))
            elif len(q) == 1: bm.faces.new((p[i], p[j], q[0]))
            else: bm.faces.new((p[i], p[j], q[j], q[i]))


def disc_uv(b, c, u, w, r):  # rund bild rakt på: u åt höger, w uppåt
    x, y, bw, bh = BOX[b[0]][b[1]]
    return lambda p, f: (x + bw * (.5 + .48 * (p - c).dot(u) / r), y + bh * (.5 - .48 * (p - c).dot(w) / r))


def wrap_uv(b, c, axis, lo, hi, up, rep=1.):
    """Runt en cylinder. Mitten av bilden (eller av första upprepningen) hamnar åt up."""
    x, y, bw, bh = BOX[b[0]][b[1]]; a = V(axis).normalized(); u = V(up) - a * a.dot(V(up)); u.normalize(); w = a.cross(u)
    def ang(p): q = p - c; return math.atan2(q.dot(w), q.dot(u))
    def f_(p, f):
        m = ang(f.center); d = ang(p) - m; d = (d + math.pi) % TAU - math.pi; t = ((m + d) / TAU * rep + .25 * rep if rep == 1 else (m + d) / TAU + .25)
        return (x + bw * (t % 1 if 0 <= t <= 1 else t - math.floor(t if m + d >= m else t)), y + bh * (1 - max(0, min(1, ((p - c).dot(a) - lo) / (hi - lo)))))
    return f_


# ------------------------------------------------------------ högtalaren
def speaker():
    W, H, D = .38, .60, .21; o = []; F, S = BOX['speaker']['front'], BOX['speaker']['side']
    bm = bmesh.new(); box(bm, (-D / 2, 0, 0), (D, W, H), None, .028); o.append(piece(bm, 0, .25))
    bm = bmesh.new(); box(bm, (-D - .002, 0, 0), (.012, W - .05, H - .05), None, .004)
    o.append(piece(bm, lambda p, f: (F[0] + F[2] * (.5 - p.y / W), F[1] + F[3] * (.5 - p.z / H)), .5, 1.))
    for s in (-1, 1):
        bm = bmesh.new(); box(bm, (-D / 2, s * (W / 2 + .0005), 0), (D - .056, .006, H - .06), None, .002)
        o.append(piece(bm, lambda p, f, s=s: (S[0] + S[2] * (-p.x / D if s > 0 else 1 + p.x / D), S[1] + S[3] * (.5 - p.z / H)), .25, 1.))
    for z in (-.158, .072):  # baselementen: ram, lysande ring, kant, kon, damkåpa
        c = V((-D - .006, 0, z))
        bm = bmesh.new(); lathe(bm, c, OUT, [(0, .120), (.022, .120), (.027, .116), (.027, .104), (.012, .102)], 36); o.append(piece(bm, 7))
        bm = bmesh.new(); lathe(bm, c, OUT, [(.0, .1265), (.006, .1265), (.009, .123), (.009, .119)], 36); o.append(piece(bm, 5, .75, glow=1.))
        bm = bmesh.new(); lathe(bm, c, OUT, [(.010, .104), (.020, .102), (.026, .096), (.026, .090), (.020, .085), (.016, .083)], 36)
        o.append(piece(bm, 1, pulse=lambda p: .55 * (1 - sm(.085, .104, math.hypot(p.y, p.z - z)))))
        bm = bmesh.new(); lathe(bm, c, OUT, [(.018, .086), (.010, .062), (.003, .036)], 36); o.append(piece(bm, 2, pulse=1.))
        bm = bmesh.new(); lathe(bm, c, OUT, [(.002, .038), (.010, .034), (.017, .022), (.020, 0)], 24); o.append(piece(bm, 5, .75, pulse=1.))
    for x in (-.026, -D + .026):  # hörnskydd
        for y in (-1, 1):
            for z in (-1, 1): bm = bmesh.new(); box(bm, (x, y * (W / 2 - .024), z * (H / 2 - .024)), (.062, .058, .058), None, .017); o.append(piece(bm, 8))
    bm = bmesh.new(); h = H / 2; tube(bm, [(-D / 2, -.10, h - .01), (-D / 2, -.095, h + .030), (-D / 2, -.07, h + .046), (-D / 2, .07, h + .046), (-D / 2, .095, h + .030), (-D / 2, .10, h - .01)], [.013] * 6, 10, up=(1, 0, 0)); o.append(piece(bm, 1))
    bm = bmesh.new()  # mjuk ryggplatta fyller glipan mot ryggen
    for z in (-.17, -.02): box(bm, (.030, 0, z), (.085, .21, .135), None, .03)
    o.append(piece(bm, 4)); return finish(o, 'speaker')


# ------------------------------------------------------------ plastkassen
CANS = [(-.128, .072, 6), (-.050, .068, -9), (.032, .072, 5), (.118, .070, -14), (-.092, .186, 32), (.004, .190, 84), (.098, .188, 12)]; PEEK = [(-.034, .300, -13), (.042, .308, 9)]  # y, z, lutning
def bag():
    Wd, Hg = .21, .46; r = .034; L = .117; o = []; P = BOX['bag']['print']; nx, nz = 44, 42
    def cans(y, z):  # hur långt ut en burk trycker plasten, och hur nära burken den ligger
        best = 0; k = 0
        for cy, cz, a in PEEK: q = abs((y - cy) - (z - cz) * math.tan(math.radians(-a))) ; best = max(best, .088 * (1 - sm(.026, .075, q)) * sm(.16, .25, z))
        for cy, cz, a in CANS:
            a = math.radians(a); dy, dz = y - cy, z - cz; ax = dy * math.sin(a) + dz * math.cos(a); la = dy * math.cos(a) - dz * math.sin(a)
            e = max(0, abs(ax) - L / 2 + .006); q = math.hypot(la, e * 1.6)
            if q < r: d = .074 + math.sqrt(r * r - q * q); best = max(best, d); k = max(k, sm(r, r * .55, q))
            else: best = max(best, .074 * math.exp(-((q - r) / .022) ** 2))
        return best, k
    def form(s, t):
        ear = sm(.42, .70, abs(s)); top = mix(.352 - .022 * math.cos(s * 3), Hg, ear); z = top * t
        w = Wd * mix(1, .86, sm(.45, 1, t)) * (1 - .30 * (1 - min(1, t / .13)) ** 2.2); y = s * w
        up = sm(.80, 1, t) * ear; y = mix(y, math.copysign(.128 + (abs(s) - .85) * .16, s), up)  # öronen snörps till handtag
        edge = max(0, 1 - abs(s) ** 5) ** .5 * min(1, (t / .06 + .02)) ** .5; c, k = cans(y, z)
        base = (mix(.086, .032, sm(.62, 1, t)) + .013 * sm(.2, .4, t) * (1 - sm(.6, .8, t))) * edge
        d = max(base, c * min(1, edge * 1.6)); d = d + .006 * math.exp(-((base - c) / .012) ** 2)
        ang = math.atan2(y - math.copysign(.128, y), Hg + .06 - z); d += .0065 * math.sin(ang * 21 + s * 3) * sm(.42, .78, t) * edge * (1 - k)  # veck ner från handtagen
        return y, z, d, k * sm(.4, .8, edge)
    inf = {}
    bm = bmesh.new(); G = []
    for j in range(nz + 1):
        row = []
        for i in range(nx + 1): s = mix(-1, 1, i / nx); s = math.copysign(1 - (1 - abs(s)) ** 1.25, s); y, z, d, k = form(s, j / nz); v = bm.verts.new((-.012 - d, y, z)); row.append(v); inf[(round(v.co.y, 4), round(v.co.z, 4), round(v.co.x, 4))] = (k, (1 - k) * (.25 + .75 * sm(.35, .9, j / nz)) * (.35 + .65 * abs(s)))
        G.append(row)
    B = []
    for j in range(nz + 1): B.append([G[j][i] if i in (0, nx) or j == 0 else bm.verts.new((-.004 - .006 * math.sin(i * 1.3) * (j / nz) ** 3, G[j][i].co.y, G[j][i].co.z)) for i in range(nx + 1)])
    for j in range(nz):
        for i in range(nx):
            bm.faces.new((G[j][i], G[j][i + 1], G[j + 1][i + 1], G[j + 1][i]))
            q = (B[j][i], B[j + 1][i], B[j + 1][i + 1], B[j][i + 1])
            if len(set(q)) == 4: bm.faces.new(q)
            elif len(set(q)) == 3: bm.faces.new(list(dict.fromkeys(q)))
    key = lambda p: inf.get((round(p.y, 4), round(p.z, 4), round(p.x, 4)), (0, .3))
    white = SW(0); fix = (white[0] + 24, white[1] + 24)
    def uv(p, f): return (P[0] + P[2] * (.5 - p.y / .425), P[1] + P[3] * (1 - (p.z - .004) / .485)) if f.normal.x < .25 and p.x < -.0125 or (f.center.x < -.016 and f.normal.x < .25) else fix
    o.append(piece(bm, uv, glow=lambda p: key(p)[0], flap=lambda p: key(p)[1]))
    for y, z, a, lean in ((-.034, .318, -13, .1), (.042, .326, 9, -.05)):  # två burkar som inte fick plats
        ax = V((lean * .5, math.sin(math.radians(-a)), 1)).normalized(); c = V((-.044, y, z)); prof = [(0, .026), (.006, .033), (.100, .033), (.110, .027), (.113, .027)]
        bm = bmesh.new(); lathe(bm, c - ax * .03, ax, prof, 18); o.append(piece(bm, wrap_uv(('bag', 'can'), c - ax * .03, ax, .006, .104, OUT)))
        bm = bmesh.new(); t = c + ax * .083; lathe(bm, t, ax, [(0, .027), (.0015, .025), (-.002, .023), (-.002, 0)], 18); o.append(piece(bm, disc_uv(('bag', 'lid'), t, V((0, -1, 0)), X, .027)))
    return finish(o, 'bag', .06, .9)


# ------------------------------------------------------------ flakmackan
def flak():
    R = random.Random(4); o = []; HW, HH = .205, .47; BR = BOX['flak']['bread']
    def edge(a): return 1 + .035 * math.sin(a * 5 + 1) + .025 * math.sin(a * 9 + 2.2) + .015 * math.sin(a * 17)
    def bx(y, z): s = abs(y) / HW; return -.026 - .030 * min(1.2, s) ** 2.6 - .020 * min(1.2, abs(z) / HH) ** 4 - .003 * math.sin(z * 31 + y * 9)  # brödets yta: kanterna böjer sig ut
    ring = 12; seg = 56
    def pt(k, i): a = TAU * i / seg; p = 3.4; ca, sa = math.cos(a), math.sin(a); q = (abs(ca) ** p + abs(sa) ** p) ** (-1 / p) * edge(a) * k; return ca * q * HW, sa * q * HH
    bm = bmesh.new(); T = [[bm.verts.new((bx(0, 0), 0, 0))]]; U = [[bm.verts.new((bx(0, 0) + .021, 0, 0))]]
    for k in range(1, ring + 1):
        f = (k / ring) ** .8; T.append([]); U.append([])
        for i in range(seg): y, z = pt(f, i); T[k].append(bm.verts.new((bx(y, z), y, z))); U[k].append(bm.verts.new((bx(y, z) + .021, y * .995, z * .995)))
    for L, fl in ((T, 0), (U, 1)):
        for k in range(ring):
            for i in range(seg):
                j = (i + 1) % seg; q = (L[k][0], L[1][i], L[1][j]) if k == 0 else (L[k][i], L[k + 1][i], L[k + 1][j], L[k][j]); bm.faces.new(q[::-1] if fl else q)
    for i in range(seg): j = (i + 1) % seg; bm.faces.new((T[-1][i], U[-1][i], U[-1][j], T[-1][j]))
    o.append(piece(bm, lambda p, f: (BR[0] + BR[2] * (.5 - p.y / .48), BR[1] + BR[3] * (.5 - p.z / 1.04)), flap=lambda p: sm(.30, .5, abs(p.z)) * .5))
    LF = BOX['flak']['leaf']
    def leaf(path_, wid, n, amp, seed):  # krusig salladskant: path_ = (punkt, riktning utåt)
        q = random.Random(seed); bm = bmesh.new(); rows = []; m = 4; ph = q.uniform(0, 6); info = {}
        for i in range(n + 1):
            p, d = path_(i / n); row = []; w = wid * (1 + .28 * math.sin(i * .83 + ph)) * min(1, .35 + 3 * min(i, n - i) / n)
            for j in range(m + 1): t = j / m; r_ = amp * t ** 1.3 * math.sin(i * 1.75 + ph + .5 * math.sin(i * .9)); v = bm.verts.new(p + d * (w * (t - .25)) + OUT * (.004 + .016 * t + r_)); row.append(v); info[v.co.copy().freeze()] = (i / n, t)
            rows.append(row)
        for a, b in zip(rows, rows[1:]):
            for j in range(m): bm.faces.new((a[j], b[j], b[j + 1], a[j + 1]))
        def uv(p, f): u, t = info[p.copy().freeze()]; return LF[0] + LF[2] * (.02 + .96 * u), LF[1] + LF[3] * (.98 - .96 * t)
        o.append(piece(bm, uv, flap=lambda p: info[p.copy().freeze()][1] ** 2, recalc=False))
    for s in (-1, 1):
        for k, (a, b) in enumerate(((-.42, -.13), (-.11, .13), (.15, .42))): leaf(lambda t, s=s, a=a, b=b: (V((bx(HW * .84, mix(a, b, t)) - .002, s * HW * .84, mix(a, b, t))), V((-.25, s, 0)).normalized()), .070, 26, .013, k + 5 * s + 9)
    leaf(lambda t: (V((bx(mix(-.15, .15, t), .43) - .002, mix(-.15, .15, t), .425 - .03 * abs(t - .5) * 2)), V((-.25, 0, 1)).normalized()), .072, 26, .013, 21)
    leaf(lambda t: (V((bx(mix(-.15, .15, t), -.43) - .002, mix(-.15, .15, t), -.425 + .03 * abs(t - .5) * 2)), V((-.25, 0, -1)).normalized()), .065, 26, .013, 22)
    def on(y, z, h=0.): return V((bx(y, z) - h, y, z))
    def slice_(b, y, z, r, h, tilt, rot, th=.007, rim=2):  # rund skiva med bild
        n = (Matrix.Rotation(math.radians(rot), 3, 'X') @ Matrix.Rotation(math.radians(tilt), 3, 'Y') @ OUT).normalized(); c = on(y, z, h); u = n.cross(Z).normalized() * -1; w = u.cross(n) * -1
        if w.z < 0: w = -w
        bm = bmesh.new(); lathe(bm, c, n, [(0, r), (th * .8, r), (th, r * .97), (th, 0)], 22); du = disc_uv(('flak', b), c, u, w, r); e = SW(rim); fx = (e[0] + 24, e[1] + 24)
        o.append(piece(bm, lambda p, f: du(p, f) if abs(f.normal.dot(n)) > .5 else fx))
    # nederst: rödbetssallad med köttbullar
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=4, radius=1.0); BT = BOX['flak']['beet']
    for v in bm.verts:
        p = v.co.copy(); k = 1 + .10 * fbm(p + V((3, 0, 0)), 2.6) + .05 * fbm(p, 6); y, z = p.y * .150 * k, -.285 + p.z * .128 * k; v.co = V((bx(y, z) - .002 + p.x * .034 * k, y, z))
    o.append(piece(bm, lambda p, f: (BT[0] + BT[2] * (.5 - p.y / .34), BT[1] + BT[3] * (.5 - (p.z + .285) / .30))))
    BA = BOX['flak']['ball']
    for i, (y, z, h) in enumerate(((-.094, -.225, .040), (-.012, -.215, .046), (.078, -.232, .042), (-.060, -.300, .048), (.030, -.298, .050), (.105, -.312, .036), (-.110, -.360, .034), (-.020, -.372, .044), (.062, -.370, .042))):
        r_ = R.uniform(.036, .041); bm = bmesh.new(); ball(bm, (0, 0, 0), r_, 14, 9, Matrix.Rotation(R.uniform(0, 6), 4, V((1, 1, .3))))
        for v in bm.verts: v.co *= 1 + .07 * fbm(v.co + V((i, 0, 0)), 34)
        for v in bm.verts: v.co += on(y, z, h)
        o.append(piece(bm, lambda p, f, y=y, z=z: (BA[0] + BA[2] * (.5 - (p.y - y) / .1), BA[1] + BA[3] * (.5 - (p.z - z) / .1))))
    # mitten: ägg och gurka
    for y, z, h, t, r_ in ((.148, .085, .012, 24, 30), (.150, .020, .015, 22, 5), (.146, -.050, .012, 24, -20), (-.148, .080, .012, 24, 160), (-.150, .015, .015, 22, 178), (-.146, -.052, .012, 24, 200)): slice_('cuke', y, z, .050, h, t, r_, rim=11)
    for i, (y, z) in enumerate(((-.080, .070), (.000, .078), (.080, .070), (-.076, -.022), (.004, -.014), (.084, -.024))): slice_('egg', y, z, .052, .014 + .005 * (i % 3), 6, 60 * i, .010, 2)
    bm = bmesh.new(); n = 72; tube(bm, [on(-.112 + .224 * i / n, .026 + .050 * math.sin(i / n * 5.5 * TAU), .0355 - .005 * abs(math.sin(i / n * 5.5 * TAU))) for i in range(n + 1)], [.0068] * (n + 1), 7, up=(1, 0, 0)); o.append(piece(bm, 13))  # kaviar i sicksack
    # överst: räkor, majonnäs, dill och citron
    for y, z, s in ((-.05, .24, .062), (.06, .27, .060), (0, .345, .056)):
        bm = bmesh.new(); ball(bm, on(y, z, .008), (.024, s, s * .8), 14, 8); o.append(piece(bm, 12))
    PR = BOX['flak']['prawn']
    def prawn(y, z, h, rot, tilt, k):
        bm = bmesh.new(); M = Matrix.Translation(on(y, z, h)) @ Matrix.Rotation(math.radians(rot), 4, 'X') @ Matrix.Rotation(math.radians(tilt), 4, 'Y'); n = 11; pts = []; rad = []; par = {}
        for i in range(n): t = i / (n - 1); a = mix(-.5, 3.7, t); r_ = .034 * k * mix(1, .74, t); pts.append(M @ V((-.010 * t, math.cos(a) * r_, math.sin(a) * r_))); rad.append(.0175 * k * (math.sin(math.pi * min(1, t * .80 + .20)) ** .55 * .92 + .05) * (1 + .07 * (i % 2)))
        ax = (M.to_3x3() @ X).normalized(); cen = M @ V((0, 0, 0)); tube(bm, pts, rad, 9, up=ax)
        def uv(p, f):
            i = min(range(n), key=lambda q: (pts[q] - p).length); c = pts[i]; out = (p - c).dot((c - cen).normalized()) / max(rad[i], 1e-4); return PR[0] + PR[2] * (.03 + .94 * i / (n - 1)), PR[1] + PR[3] * (.5 - .46 * max(-1, min(1, out)))
        o.append(piece(bm, uv)); bm = bmesh.new(); d = (pts[-1] - pts[-2]).normalized(); sd = d.cross(ax)  # stjärten
        for a in (-.55, 0, .55): e = (d * math.cos(a) + sd * math.sin(a)); w = e.cross(ax) * .0065 * k; b = pts[-1] - d * .004; vs = [bm.verts.new(q) for q in (b - w * .5 + ax * .002, b + w * .5 + ax * .002, b + e * .020 * k + w + ax * .003, b + e * .024 * k, b + e * .020 * k - w + ax * .003)]; bm.faces.new(vs); bm.faces.new([bm.verts.new(v.co - ax * .004) for v in reversed(vs)])
        o.append(piece(bm, 3, recalc=False))
    for q in ((-.115, .215, .022, 20, 8, 1.15), (-.035, .205, .026, 95, -10, 1.1), (.050, .212, .024, 200, 8, 1.15), (.122, .222, .020, 300, 0, 1.05), (-.080, .285, .032, 330, 10, 1.2), (.005, .272, .038, 150, -8, 1.2), (.085, .290, .032, 40, 6, 1.15),
              (-.120, .350, .020, 120, 5, 1.05), (-.040, .350, .034, 250, 12, 1.15), (.045, .358, .032, 10, -6, 1.15), (.000, .405, .018, 80, 0, 1.0)): prawn(*q)
    bm = bmesh.new()  # dillvippor
    for y, z, a in ((-.02, .312, .4), (.09, .245, 2.2), (-.09, .238, 4.0), (.075, .385, 1.2), (0, -.150, 1.8)):
        c = on(y, z, .058 if z > 0 else .030); d = V((0, math.cos(a), math.sin(a))); n_ = V((0, -d.z, d.y))
        for i in range(7):
            for s in (-1, 1): b = c + d * (i * .009 - .03); e = b + (d * .5 + n_ * s).normalized() * (.026 - .0028 * i) + OUT * .006; w = d * .0024; bm.faces.new([bm.verts.new(q) for q in (b - w, b + w, e)]); bm.faces.new([bm.verts.new(q + X * .001) for q in (e, b + w, b - w)])
    o.append(piece(bm, 11, smooth=False, recalc=False)); slice_('lemon', .112, .345, .050, .030, 34, 40, .009, 6)
    for z in (.158, -.122):  # spännbanden som håller ihop allt
        bm = bmesh.new(); pts = [(bx(y, z) - .024 + .022 * (abs(y) / .215) ** 6, y) for y in [(-.215 + .43 * i / 22) for i in range(23)]]; pts = [(.004, -.219)] + pts + [(.004, .219)]; rows = [[bm.verts.new((x + dx, y, z + dz)) for dx, dz in ((0, -.015), (-.004, -.013), (-.004, .013), (0, .015))] for x, y in pts]
        for a, b in zip(rows, rows[1:]):
            for j in range(3): bm.faces.new((a[j], b[j], b[j + 1], a[j + 1]))
        o.append(piece(bm, 9)); bm = bmesh.new(); box(bm, (bx(0, z) - .031, -.115, z), (.012, .042, .040), None, .003); o.append(piece(bm, 10)); bm = bmesh.new(); box(bm, (bx(0, z) - .038, -.115, z), (.008, .020, .024), None, .002); o.append(piece(bm, 9))
    a, b = on(-.105, .405, 0), on(-.105, .405, 0) + V((-.075, -.020, .150)); bm = bmesh.new(); tube(bm, [a, b], [.0032, .0026], 6); o.append(piece(bm, 7))  # flaggan
    bm = bmesh.new(); FL = BOX['flak']['flag']; ax = (b - a).normalized(); si = V((-.35, .93, .0)); si = (si - ax * si.dot(ax)).normalized(); wv = si.cross(ax); inf = {}; g2 = []
    for i in range(9): g2.append([bm.verts.new(b - ax * (.003 + .056 * j / 4) + si * (.088 * i / 8) + wv * .005 * math.sin(i * .9) * i / 8) for j in range(5)]); [inf.__setitem__(v.co.copy().freeze(), (i / 8, j / 4)) for j, v in enumerate(g2[-1])]
    for i in range(8):
        for j in range(4): bm.faces.new((g2[i][j], g2[i + 1][j], g2[i + 1][j + 1], g2[i][j + 1]))
    o.append(piece(bm, lambda p, f: (FL[0] + FL[2] * (.01 + .98 * inf[p.copy().freeze()][0]), FL[1] + FL[3] * (.01 + .98 * inf[p.copy().freeze()][1])), flap=lambda p: inf[p.copy().freeze()][0] * 1.0))
    bm = bmesh.new(); box(bm, (.018, 0, .02), (.050, .17, .36), None, .02); o.append(piece(bm, 9)); return finish(o, 'flak', .05, 1.1)


# ------------------------------------------------------------ ett flak folköl
def crate():
    o = []; r = .033; P = .0672; h = .115; TB = BOX['crate']['tray']; BB = BOX['crate']['band']; dp = 2 * P + .012; w = 6 * P + .012
    for lay in (0, 1):
        z0 = -.125 + lay * .126
        for i in range(6):
            for k in (0, 1):
                c = V((-.006 - P * (k + .5), (i - 2.5) * P, z0)); side = OUT if k else X
                if k == 1 or i in (0, 5) or lay == 1:
                    bm = bmesh.new(); lathe(bm, c, Z, [(0, .027), (.006, r), (h - .012, r), (h - .003, .027), (h, .027)], 16); o.append(piece(bm, wrap_uv(('crate', 'can'), c, Z, .004, h - .008, (V((-1, .0, 0)) if k else V((1, 0, 0))) if 0 < i < 5 else V((-1 if k else 1, .8 * (1 if i else -1), 0)))))
                if lay == 1: t = c + Z * h; bm = bmesh.new(); lathe(bm, t, Z, [(0, .027), (.0015, .025), (-.002, .023), (-.002, 0)], 16); o.append(piece(bm, disc_uv(('crate', 'lid'), t, V((0, -1, 0)), X, .027)))
        bm = bmesh.new(); H = .036  # papptråget
        q = [V((0, -w / 2, 0)), V((0, w / 2, 0)), V((-dp, w / 2, 0)), V((-dp, -w / 2, 0))]
        for a, b in zip(q, q[1:] + q[:1]):
            d = (b - a).normalized(); n = V((d.y, -d.x, 0)); A = [a + Z * (z0 - .004), b + Z * (z0 - .004), b + Z * (z0 + H), a + Z * (z0 + H)]; vo = [bm.verts.new(p) for p in A]; vi = [bm.verts.new(p - n * .003 * (1 if n.dot(a + b - V((-dp, 0, 0))) > 0 else -1)) for p in A]; bm.faces.new(vo); bm.faces.new(vi[::-1]); bm.faces.new((vo[3], vo[2], vi[2], vi[3]))
        bm.faces.new([bm.verts.new(p + Z * (z0 - .004)) for p in q])
        def uv(p, f, z0=z0): t = (.5 - p.y / w * .5 * (w / .42)) if abs(f.normal.x) > .5 else (.5 - (p.x + dp / 2) / .42 * .5); return TB[0] + TB[2] * max(.0, min(1, (.02 + .485 * (.5 - p.y / w)) if abs(f.normal.x) > .5 else (.05 + .33 * (p.x + dp) / dp))), TB[1] + TB[3] * (1 - max(0, min(1, (p.z - z0 + .004) / (H + .004))))
        o.append(piece(bm, uv, smooth=False))
    for y in (-.166, .166):  # två band runt om
        bm = bmesh.new(); b = .003; lo, hi = -.133, -.125 + .126 + h + .006; q = [V((b, y, lo)), V((-dp - b, y, lo)), V((-dp - b, y, hi)), V((b, y, hi))]
        rows = [[bm.verts.new(p + Y * s * .014) for s in (-1, 1)] for p in q]; [bm.faces.new((a[0], a[1], c_[1], c_[0])) for a, c_ in zip(rows, rows[1:] + rows[:1])]
        o.append(piece(bm, lambda p, f, y=y: (BB[0] + 20 + 400 * (p.z + .14), BB[1] + BB[3] * (.5 - (p.y - y) / .03)), smooth=False)); bm = bmesh.new(); box(bm, (-dp - .007, y, .05), (.010, .040, .034), None, .003); o.append(piece(bm, 5))
    bm = bmesh.new()
    for z in (-.05, .05): box(bm, (.030, 0, z), (.075, .22, .085), None, .025)
    box(bm, (-.003, 0, -.008), (.006, w - .012, .236), None, .001)  # hel rygg: tröjan syns inte mellan burkarna
    o.append(piece(bm, 6)); return finish(o, 'crate', .05, 1.1)


# ------------------------------------------------------------ hopfälld solstol
def chair():
    o = []; C, W, T = BOX['chair']['cloth'], BOX['chair']['wood'], BOX['chair']['tag']; wd = lambda p, f: (W[0] + W[2] * (.5 + ((p.y * 7.3) % 1 - .5) * .8 if abs(f.normal.y) < .5 else .5 + ((p.x * 7.3) % 1 - .5) * .8), W[1] + W[3] * (.5 - p.z / 1.0)); wx = lambda p, f: (W[0] + W[2] * (.5 + (p.z * 9 % 1 - .5) * .8), W[1] + W[3] * (.5 - p.y / 1.0))
    def rail(x, y, z0, z1, s=(.022, .030)): bm = bmesh.new(); box(bm, (x, y, (z0 + z1) / 2), (*s, z1 - z0), None, .005); o.append(piece(bm, wd))
    def bar(x, z, w, r=.012): bm = bmesh.new(); tube(bm, [(x, -w, z), (x, w, z)], [r, r], 10, up=(1, 0, 0)); o.append(piece(bm, wx))
    for s in (-1, 1): rail(-.062, s * .205, -.46, .46); rail(-.030, s * .172, -.50, .30); rail(-.012, s * .205, -.12, .28, (.018, .028)); bm = bmesh.new(); tube(bm, [(-.080, s * .19, -.02), (-.080, s * .226, -.02)], [.009, .009], 10); tube(bm, [(-.062, s * .16, -.02), (-.062, s * .226, -.02)], [.006, .006], 8); o.append(piece(bm, 2))
    bar(-.062, .440, .205); bar(-.062, -.440, .205); bar(-.030, -.480, .172); bar(-.030, .28, .172)
    bm = bmesh.new(); n = 26; L = []
    for i in range(n + 1): t = i / n; z = mix(.452, -.452, t); b = math.sin(math.pi * t) ** .8; L.append([bm.verts.new((-.076 - .020 * b * (1 - .55 * abs(u) ** 2) - .003 * math.sin(t * 40) * b, u * .178, z)) for u in [k / 5 - 1 for k in range(11)]])
    for a, b in zip(L, L[1:]):
        for k in range(10): bm.faces.new((a[k], a[k + 1], b[k + 1], b[k]))
    bm.normal_update()
    if sum(f.normal.x for f in bm.faces) > 0: bmesh.ops.reverse_faces(bm, faces=bm.faces[:])
    r_ = bmesh.ops.duplicate(bm, geom=bm.faces[:]); [setattr(v, 'co', v.co + X * .004) for v in r_['geom'] if isinstance(v, bmesh.types.BMVert)]; bmesh.ops.reverse_faces(bm, faces=[f for f in r_['geom'] if isinstance(f, bmesh.types.BMFace)])
    o.append(piece(bm, lambda p, f: (C[0] + C[2] * (.5 - p.y / .358), C[1] + C[3] * (.5 - p.z / .91)), flap=lambda p: sm(0, .1, .44 - abs(p.z)) * .5, recalc=False))
    for z in (.446, -.446): bm = bmesh.new(); tube(bm, [(-.062, -.178, z), (-.062, .178, z)], [.0165] * 2, 10, up=(1, 0, 0)); o.append(piece(bm, lambda p, f, z=z: (C[0] + C[2] * (.5 - p.y / .358), C[1] + (40 if z > 0 else C[3] - 40))))
    bm = bmesh.new(); f = bm.faces.new([bm.verts.new((-.0985 - .001, y, z)) for y, z in ((.062, -.250), (-.062, -.250), (-.062, -.178), (.062, -.178))]); o.append(piece(bm, lambda p, f: (T[0] + T[2] * (.5 - p.y / .124), T[1] + T[3] * (-.178 - p.z) / .072), recalc=False))
    bm = bmesh.new(); box(bm, (.022, 0, .02), (.05, .17, .32), None, .02); o.append(piece(bm, 3)); return finish(o, 'chair', .05, 1.1)


# ------------------------------------------------------------ ryggsäckarna
def shell(W, H, D, rc, rt, x0=0., z0=0., taper=.08, deep=.12, bulge=.014):
    """Mjuk låda med plan rygg. Ger yta(u, v) -> (punkt, normal): u runt från nossidan via utsidan, v nerifrån och upp."""
    L = math.pi * rt + H - 2 * rt
    def raw(u, v):
        a = v * L; q = math.pi * rt / 2
        if a < q: t = a / rt; e, z = rt * (1 - math.sin(t)), rt * (1 - math.cos(t))
        elif a > L - q: t = (L - a) / rt; e, z = rt * (1 - math.sin(t)), H - rt * (1 - math.cos(t))
        else: e, z = 0, rt + a - q
        k = z / H; w = W / 2 * (1 - taper * sm(.45, 1, k)) - e; d = D * (1 - deep * k) - e; r = min(rc, w * .9, d * .9)
        S = [d - r, r * math.pi / 2, 2 * (w - r), r * math.pi / 2, d - r]; b = u * sum(S)
        if b < S[0]: x, y = b, w
        elif b < S[0] + S[1]: t = (b - S[0]) / r; x, y = d - r + r * math.sin(t), w - r + r * math.cos(t)
        elif b < sum(S[:3]): x, y = d, w - r - (b - S[0] - S[1])
        elif b < sum(S[:4]): t = (b - sum(S[:3])) / r; x, y = d - r + r * math.cos(t), -(w - r) - r * math.sin(t)
        else: x, y = max(0, sum(S) - b), -w
        x += bulge * math.sin(math.pi * k) ** .7 * max(0, math.cos(math.pi * .5 * y / w)) ** .8 * (x / d); y *= 1 + .05 * math.sin(math.pi * k) * math.sin(math.pi * min(1, x / d))
        return V((x0 - x, y, z0 - H / 2 + z))
    def surf(u, v):
        h = .004; p = raw(u, v); a = raw(min(1, u + h), v) - raw(max(0, u - h), v); b = raw(u, min(1, v + h)) - raw(u, max(0, v - h)); n = a.cross(b)
        n = n.normalized() if n.length > 1e-9 else Z; m = V((x0 - D * .4, 0, z0)); return p, (n if n.dot(p - m) > 0 else -n)
    return surf


def sack(surf, b, nu=52, nv=24, cap=4):
    bm = bmesh.new(); B = BOX['pack'][b]; at = {}; G = []
    for j in range(nv + 1):
        v = .5 - .5 * math.cos(math.pi * j / nv) * (1 - .25 * math.sin(math.pi * j / nv)); G.append([])
        for i in range(nu + 1): q = bm.verts.new(surf(i / nu, v)[0]); at[q.co.copy().freeze()] = (i / nu, v); G[-1].append(q)
    for j in range(nv):
        for i in range(nu): bm.faces.new((G[j][i], G[j][i + 1], G[j + 1][i + 1], G[j + 1][i]))
        bm.faces.new((G[j][0], G[j + 1][0], G[j + 1][nu], G[j][nu]))
    for R, up in ((G[0], -1), (G[-1], 1)):  # lock: en svag kupol
        c = sum((q.co for q in R), V((0, 0, 0))) / len(R); m = [bm.verts.new(q.co.lerp(c, .5) + Z * up * .005) for q in R]; t = bm.verts.new(c + Z * up * .007)
        for q in (*m, t): at[q.co.copy().freeze()] = (.5, .999 if up > 0 else .001)
        for i in range(nu): bm.faces.new((R[i], R[i + 1], m[i + 1], m[i])); bm.faces.new((m[i], m[i + 1], t))
        bm.faces.new((R[nu], R[0], m[0], m[nu])); bm.faces.new((m[nu], m[0], t))
    return piece(bm, lambda p, f: (B[0] + B[2] * at[p.copy().freeze()][0], B[1] + B[3] * (1 - at[p.copy().freeze()][1])))


def band(surf, way, wid, th, col, n=40, sink=.002, flap=0.):
    """Band, dragkedja eller kantrem som följer ytan. way(t) -> (u, v)"""
    bm = bmesh.new(); P = [surf(*way(i / n)) for i in range(n + 1)]; rows = []
    for i, (p, m) in enumerate(P):
        a = (P[min(n, i + 1)][0] - P[max(0, i - 1)][0]).normalized(); w = m.cross(a).normalized() * wid / 2
        rows.append([bm.verts.new(q) for q in (p - w - m * sink, p - w * .86 + m * th, p + w * .86 + m * th, p + w - m * sink)])
    for a, b in zip(rows, rows[1:]):
        for j in range(3): bm.faces.new((a[j], b[j], b[j + 1], a[j + 1]))
    for r in (rows[0], rows[-1]): bm.faces.new(r)
    return piece(bm, col, flap=flap)


def stud(surf, u, v, size, col, turn=0., bev=.004, lift=0.):  # spänne eller märke: platt låda på ytan
    p, n = surf(u, v); a = (Z - n * n.z).normalized(); R = Matrix((n, a.cross(n).normalized() * -1, a)).transposed() @ Matrix.Rotation(math.radians(turn), 3, 'X')
    bm = bmesh.new(); box(bm, p + n * (size[0] / 2 - .002 + lift), size, R.to_4x4(), bev); return piece(bm, col)


def puller(surf, u, v, col, turn=0.): return [stud(surf, u, v, (.007, .010, .012), 3, turn, .002), stud(surf, u, v - .035, (.005, .009, .034), col, turn, .002, .002)]
def loop(x, h, r, w, col):
    bm = bmesh.new(); P = [V((x, w * math.cos(math.pi * i / 14), h + .036 * math.sin(math.pi * i / 14) ** .7)) for i in range(15)]; rows = [[bm.verts.new(p + X * a + V((0, 0, b))) for a, b in ((-r, 0), (-r * .8, .006), (r * .8, .006), (r, 0), (r * .8, -.004), (-r * .8, -.004))] for p in P]
    for a, b in zip(rows, rows[1:]):
        for j in range(6): k = (j + 1) % 6; bm.faces.new((a[j], b[j], b[k], a[k]))
    return piece(bm, col)
def pads(zs, h, w=.085, x=.022):
    bm = bmesh.new()
    for z in zs:
        for y in (-1, 1): box(bm, (x - .008, y * .062, z), (.050, w, h), None, .017)
    return piece(bm, 4)


def pack():
    """Vanlig skolväska: stort fack, framficka, flaskfickor, handtag."""
    o = []; H = .44; S = shell(.305, H, .155, .052, .062); o.append(sack(S, 'wrap'))
    F = shell(.250, .205, .052, .034, .034, -.143, -.095, .04, .10, .010); o.append(sack(F, 'pocket', 40, 18))
    zipv = lambda t: (mix(.235, .765, sm(0, 1, (t - .28) / .44)) if .28 < t < .72 else (.235 if t < .5 else .765), .905 - .06 * (abs(t - .5) / .22) ** 4 if .28 < t < .72 else mix(.36, .845, (t if t < .5 else 1 - t) / .28))
    o.append(band(S, zipv, .013, .0032, 1, 70)); o += puller(S, .235, .50, 2) + puller(S, .765, .42, 2)
    o.append(band(F, lambda t: (mix(.10, .90, t), .80), .012, .003, 1, 44)); o += puller(F, .84, .80, 2)
    for a, b in ((.03, .215), (.785, .97)):  # flaskficka: utanpåliggande, resår upptill
        bm = bmesh.new(); n = 8; info = {}; g_ = []
        for j in range(n + 1):
            v = mix(.10, .43, j / n); g_.append([])
            for i in range(n + 1): u = mix(a, b, i / n); p, m = S(u, v); q = bm.verts.new(p + m * (.001 + .013 * math.sin(math.pi * i / n) ** .5 * (.45 + .55 * math.sin(math.pi * min(1, .15 + j / n * .8))))); info[q.co.copy().freeze()] = (u, v); g_[-1].append(q)
        for j in range(n):
            for i in range(n): bm.faces.new((g_[j][i], g_[j][i + 1], g_[j + 1][i + 1], g_[j + 1][i]))
        o.append(piece(bm, 7)); o.append(band(lambda u, v: (S(u, v)[0] + S(u, v)[1] * (.013 * math.sin(math.pi * max(0, min(1, (u - a) / (b - a)))) ** .5), S(u, v)[1]), lambda t, a=a, b=b: (mix(a, b, t), .43), .015, .004, 1, 14))
    o.append(stud(S, .5, .735, (.006, .044, .044), 5, 45, .006)); [o.append(stud(S, .5 + k * .012, .735, (.007, .005, .020), 1, 0, .001, .001)) for k in (-1, 1)]  # trynet
    o.append(loop(-.045, H / 2 - .004, .012, .050, 6)); o.append(pads((-.12, .03), .125)); return finish(o, 'pack', .06, 1.0)


def slim():
    """Smal åkryggsäck: två remmar för brädan på utsidan, kompressionsremmar på sidorna."""
    o = []; H = .47; S = shell(.262, H, .108, .040, .040, 0, 0, .14, .22, .010); o.append(sack(S, 'wrap'))
    for s in (-1, 1):
        o.append(band(S, lambda t, s=s: (.5 + s * mix(.150, .135, t), mix(.05, .95, t)), .022, .0035, 6, 34))
        for v in (.30, .74): o.append(stud(S, .5 + s * mix(.150, .135, v), v, (.011, .034, .030), 1, 0, .004, .002)); o.append(stud(S, .5 + s * mix(.150, .135, v), v, (.013, .016, .012), 2, 0, .002, .003))
        for v in (.24, .58): o.append(band(S, lambda t, s=s, v=v: (.5 + s * mix(.485, .165, t), v + .03 * t), .017, .0032, 6, 18)); o.append(stud(S, .5 + s * .30, v + .018, (.010, .026, .026), 1, 0, .003, .001))
        o.append(band(S, lambda t, s=s: (.5 + s * mix(.40, .38, t), mix(.66, .93, t)), .011, .003, 1, 14))
    o.append(band(S, lambda t: (mix(.10, .90, t), .905 + .02 * math.sin(math.pi * t)), .012, .003, 1, 44)); o += puller(S, .30, .905, 2) + puller(S, .70, .905, 2)
    o.append(loop(-.032, H / 2 - .004, .010, .042, 6)); o.append(pads((-.14, 0, .13), .115, .080)); return finish(o, 'slim', .05, 1.0)


if __name__ == '__main__':
    reset(); [f() for f in (pack, slim, speaker, bag, flak, crate, chair)]
    export(os.path.join(ROOT, 'assets', 'models', 'back.glb'), export_animations=False)
