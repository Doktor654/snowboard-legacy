"""Åkare, bräda och poser -> assets/models/rider.glb + data/poses.json
Kör: blender -b -P tools/blender/rider.py
Blender: +Y = brädans nos, +X = dit åkaren tittar (tåsidan), +Z = upp. Skala i meter.
"""
import sys, os, json, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lib import *
ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
reset()
V = Vector
STANCE = 0.265; ANKLE = 0.145; TOP = 0.035
THIGH = 0.43; SHIN = 0.40; UARM = 0.285; FARM = 0.265; HAND = 0.085
FOOT_YAW = math.radians(14)

# ------------------------------------------------------------------ skelett i vila
hip = V((0, 0, 0.93)); J = {}
J['hips'] = hip; J['spine'] = V((0, 0, 1.03)); J['chest'] = V((0.0, 0, 1.20)); J['neck'] = V((0.005, 0, 1.455)); J['head'] = V((0.02, 0, 1.54))
J['headtip'] = V((0.02, 0, 1.76))
for s, sg in (('L', 1), ('R', -1)):
    J['thigh.' + s] = V((0, 0.095 * sg, 0.91))
    J['foot.' + s] = V((-0.045, STANCE * sg, ANKLE))
    J['shoulder.' + s] = V((-0.01, 0.05 * sg, 1.40))
    J['uarm.' + s] = V((-0.01, 0.185 * sg, 1.40))


def ik(a, t, l1, l2, pole):
    """Knä-/armbågsled för en tvåbenskedja. pole = riktning leden pekar."""
    d = t - a; L = max(min(d.length, (l1 + l2) * 0.999), abs(l1 - l2) * 1.02 + 1e-4)
    dn = d.normalized(); p = pole - dn * pole.dot(dn)
    p = p.normalized() if p.length > 1e-4 else V((1, 0, 0))
    c = (l1 * l1 + L * L - l2 * l2) / (2 * l1 * L); c = max(-1, min(1, c))
    return a + dn * l1 * c + p * l1 * math.sqrt(1 - c * c), a + dn * L


def frame(o, d, hint):
    """Benmatris: y längs benet, z mot hint."""
    y = d.normalized(); z = hint - y * hint.dot(y)
    if z.length < 1e-4: z = V((0.01, 0, 1)) - y * y.z
    z.normalize(); x = y.cross(z)
    return Matrix(((x.x, y.x, z.x, o.x), (x.y, y.y, z.y, o.y), (x.z, y.z, z.z, o.z), (0, 0, 0, 1)))


F = V((1, 0, 0)); U = V((0, 0, 1))
rest = {}


def leg_pole(sg):
    return V((math.cos(FOOT_YAW), math.sin(FOOT_YAW) * sg * 1.6, 0.0))


rest['hips'] = (frame(J['hips'], U, F), 0.10); rest['spine'] = (frame(J['spine'], U, F), 0.17)
rest['chest'] = (frame(J['chest'], J['neck'] - J['chest'], F), 0.255)
rest['neck'] = (frame(J['neck'], J['head'] - J['neck'], F), 0.085); rest['head'] = (frame(J['head'], U, F), 0.22)
ARM_REST = {}
for s, sg in (('L', 1), ('R', -1)):
    k, a = ik(J['thigh.' + s], J['foot.' + s], THIGH, SHIN, leg_pole(sg))
    J['shin.' + s] = k
    rest['thigh.' + s] = (frame(J['thigh.' + s], k - J['thigh.' + s], F), THIGH)
    rest['shin.' + s] = (frame(k, a - k, F), SHIN)
    toe = V((math.cos(FOOT_YAW), math.sin(FOOT_YAW) * sg, 0))
    rest['foot.' + s] = (frame(J['foot.' + s], toe, U), 0.17)
    rest['shoulder.' + s] = (frame(J['shoulder.' + s], J['uarm.' + s] - J['shoulder.' + s], F), 0.135)
    d = V((0.05, sg * 0.72, -0.69)).normalized(); el = J['uarm.' + s] + d * UARM; d2 = V((0.16, sg * 0.70, -0.69)).normalized(); wr = el + d2 * FARM
    J['farm.' + s] = el; J['hand.' + s] = wr
    rest['uarm.' + s] = (frame(J['uarm.' + s], d, -F), UARM); rest['farm.' + s] = (frame(el, d2, -F), FARM)
    rest['hand.' + s] = (frame(wr, d2, F), HAND)
PARENT = {'hips': 'root', 'spine': 'hips', 'chest': 'spine', 'neck': 'chest', 'head': 'neck'}
ORDER = ['hips', 'spine', 'chest', 'neck', 'head']
for s in 'LR':
    PARENT.update({f'shoulder.{s}': 'chest', f'uarm.{s}': f'shoulder.{s}', f'farm.{s}': f'uarm.{s}', f'hand.{s}': f'farm.{s}',
                   f'thigh.{s}': 'hips', f'shin.{s}': f'thigh.{s}', f'foot.{s}': f'shin.{s}'})
    ORDER += [f'shoulder.{s}', f'uarm.{s}', f'farm.{s}', f'hand.{s}', f'thigh.{s}', f'shin.{s}', f'foot.{s}']

arm = bpy.data.armatures.new('Skel'); rig = bpy.data.objects.new('Skel', arm)
bpy.context.scene.collection.objects.link(rig); bpy.context.view_layer.objects.active = rig
bpy.ops.object.mode_set(mode='EDIT')
rb = arm.edit_bones.new('root'); rb.head = (0, 0, 0); rb.tail = (0, 0.2, 0)
for n in ORDER:
    m, L = rest[n]; b = arm.edit_bones.new(n)
    b.head = m.translation; b.tail = m.translation + m.col[1].to_3d() * L; b.align_roll(m.col[2].to_3d()); b.parent = arm.edit_bones[PARENT[n]]
bpy.ops.object.mode_set(mode='OBJECT')

# ------------------------------------------------------------------ kläder och kropp
M = {k: mat(k, c) for k, c in dict(jacket=(.35, .38, .2), pants=(.2, .19, .18), skin=(.8, .58, .44), gaiter=(.7, .25, .12), beanie=(.1, .1, .1),
     lens=(.9, .5, .15), frame=(.08, .08, .08), glove=(.13, .12, .12), boot=(.25, .22, .19), sole=(.7, .67, .6), lace=(.75, .7, .6)).items()}
parts = []
bm = bmesh.new()  # jacka: lång, boxig, faller över höften
X, Y, Z = V((1, 0, 0)), V((0, 1, 0)), U
T = [(.735, .165, .215, -.005), (.75, .178, .232, -.005), (.80, .176, .232, 0), (.90, .172, .226, 0), (1.0, .176, .226, .004), (1.12, .178, .228, .006),
     (1.24, .172, .232, .004), (1.34, .150, .222, 0), (1.41, .115, .175, -.004), (1.46, .085, .105, 0), (1.49, .075, .085, .004)]
loft(bm, [(V((x, 0, z)), X, Y, a, b) for z, a, b, x in T], 24, 2.5)
for s, sg in (('L', 1), ('R', -1)):
    a, e, w = J['uarm.' + s], J['farm.' + s], J['hand.' + s]
    pts = [a + V((0, -sg * .07, .0)), a + V((0, sg * .01, 0)), a.lerp(e, .35), a.lerp(e, .7), e, e.lerp(w, .35), e.lerp(w, .7), e.lerp(w, .93), e.lerp(w, 1.03)]
    tube(bm, pts, [.105, .112, .103, .098, .100, .096, .094, .098, .070], 14)
tube(bm, [V((-.05, -.13, 1.44)), V((-.125, -.075, 1.42)), V((-.155, 0, 1.40)), V((-.125, .075, 1.42)), V((-.05, .13, 1.44))], [.04, .072, .085, .072, .04], 12)  # huva
tube(bm, [V((.075, -.075, 1.455)), V((.10, 0, 1.445)), V((.075, .075, 1.455))], [.036, .04, .036], 10)
jk = obj('jacket', bm, M['jacket']); remesh(jk, .013, 5)
AX = []
for s in 'LR': AX += [(J['uarm.' + s], J['farm.' + s]), (J['farm.' + s], J['hand.' + s])]


def seg(p, a, b):
    ab = b - a; t = max(0, min(1, (p - a).dot(ab) / ab.length_squared)); return (p - (a + ab * t)).length, t


for v in jk.data.vertices:  # veck
    p = v.co.copy(); n = v.normal.copy(); near = min((seg(p, a, b) + (a, b, i) for i, (a, b) in enumerate(AX)), key=lambda q: q[0])
    d = 0.0
    if near[0] < .13 and abs(p.y) > .2:
        t = near[1]; along = (near[3] - near[2]).normalized().dot(p); low = near[4] % 2
        amp = .006 if not low else .009 + .008 * t
        d = amp * math.sin(along * 62 + 3.5 * fbm(p, 5) + n.x * 1.6)
    else:
        d = .008 * math.sin(p.z * 34 + 5 * fbm(p, 4) + p.y * 9) * (1 if p.z < 1.3 else .3)
        if p.z < .80: d += .010 * math.sin(math.atan2(p.y, p.x) * 7)
    v.co = p + n * (d + .006 * fbm(p, 9))
remesh(jk, .013, 1, 4200); parts.append(jk)

bm = bmesh.new()  # baggy byxor som staplas på bootsen
loft(bm, [(V((0, 0, z)), X, Y, a, b) for z, a, b in [(.97, .115, .150), (.92, .130, .168), (.86, .140, .182), (.80, .138, .180), (.74, .10, .14)]], 20, 2.3)
for s, sg in (('L', 1), ('R', -1)):
    a, k, f = J['thigh.' + s], J['shin.' + s], J['foot.' + s]
    pts = [a + V((0, 0, -.02)), a.lerp(k, .3), a.lerp(k, .7), k + V((.005, 0, 0)), k.lerp(f, .3), k.lerp(f, .6), k.lerp(f, .82), k.lerp(f, .97), f + V((.01, .0, -.035))]
    tube(bm, pts, [.125, .128, .122, .120, .122, .128, .136, .142, .128], 16, up=(1, 0, 0))
pn = obj('pants', bm, M['pants']); remesh(pn, .013, 4)
for v in pn.data.vertices:
    p = v.co.copy(); n = v.normal.copy(); low = max(0, min(1, (.46 - p.z) / .30))
    d = (.007 + .013 * low) * math.sin(p.z * (46 + 20 * low) + 4 * fbm(p, 4) + n.x * 2.2 + n.y * 1.5) + .006 * fbm(p, 8)
    v.co = p + n * d
remesh(pn, .013, 1, 3400); parts.append(pn)

H = J['head']
bm = bmesh.new(); ball(bm, H + V((.0, 0, .095)), (.092, .078, .115), 20, 14); ball(bm, H + V((.03, 0, .035)), (.066, .058, .062), 16, 10)
ball(bm, H + V((.098, 0, .075)), (.022, .015, .026), 10, 8)  # näsa
for sg in (1, -1): ball(bm, H + V((-.012, .079 * sg, .078)), (.022, .010, .032), 10, 8)
tube(bm, [J['neck'] + V((0, 0, -.03)), H + V((0, 0, .03))], [.055, .055], 12)
hd = obj('skin', bm, M['skin']); remesh(hd, .008, 3, 900); parts.append(hd)
bm = bmesh.new()  # halsduk uppdragen över hakan
loft(bm, [(H + V((x, 0, z)), X, Y, a, b) for z, a, b, x in [(-.115, .098, .102, .005), (-.075, .088, .088, .006), (-.03, .083, .080, .012), (.012, .088, .078, .020), (.045, .092, .080, .020), (.062, .088, .081, .016)]], 20)
gt = obj('gaiter', bm, M['gaiter']); remesh(gt, .010, 2)
for v in gt.data.vertices: v.co += v.normal * .006 * math.sin(v.co.z * 95 + 4 * fbm(v.co, 7))
remesh(gt, .010, 1, 700); parts.append(gt)
bm = bmesh.new()  # slouchig mössa som hänger bakåt
tilt = Matrix.Rotation(math.radians(-14), 4, 'Y')
def hp(x, z): return H + V((0, 0, .13)) + (tilt @ V((x, 0, z)))
tx, tz = (tilt @ X).to_3d(), (tilt @ Z).to_3d()
loft(bm, [(hp(x, z), tx, Y, a, b) for z, a, b, x in [(-.015, .100, .089, 0), (-.012, .108, .096, 0), (.040, .109, .097, 0), (.046, .101, .090, 0), (.085, .099, .090, -.012), (.125, .083, .078, -.036), (.150, .056, .056, -.066), (.158, .022, .024, -.088)]], 32)
bn = obj('beanie', bm, M['beanie'])
for v in bn.data.vertices:
    a = math.atan2(v.co.y - H.y, v.co.x - H.x); v.co += v.normal * .0022 * math.sin(a * 32) + v.normal * .006 * fbm(v.co, 9)
parts.append(bn)
bm = bmesh.new()  # goggles: böjd lins + ram
fr = bmesh.new(); rows = []; N = 14
for iz, (dz, inset) in enumerate([(-.036, .012), (-.026, 0), (.0, -.004), (.026, 0), (.036, .012)]):
    row = []
    for i in range(N + 1):
        a = math.radians(-66 + 132 * i / N); nose_ = .016 * math.exp(-(a / .22) ** 2) if dz < 0 else 0
        r = .114 - inset; row.append(bm.verts.new(H + V((-.004 + r * math.cos(a) * 1.02, r * math.sin(a) * .87, .103 + dz + nose_))))
    rows.append(row)
for a, b in zip(rows, rows[1:]):
    for i in range(N): bm.faces.new((a[i], a[i + 1], b[i + 1], b[i]))
ln = obj('lens', bm, M['lens'])
rim = [v.co.copy() for v in rows[0]] if False else None
me = ln.data; idx = [i for i in range(N + 1)]; top = [4 * (N + 1) + i for i in range(N + 1)]
loop = [me.vertices[i].co.copy() for i in idx] + [me.vertices[i].co.copy() for i in reversed(top)]; loop.append(loop[0]); loop.append(loop[1])
tube(fr, loop, [.0095] * len(loop), 8)
st = [H + V((-.004 + .101 * math.cos(math.radians(a)), .092 * math.sin(math.radians(a)), .106 + .012 * math.sin(math.radians(a - 90)) ** 2)) for a in range(64, 298, 13)]
loft(fr, [(p, V((p.x - H.x, p.y, 0)).normalized(), Z, .007, .017) for p in st], 8, 4)
parts += [ln, obj('frame', fr, M['frame'])]

for s, sg in (('L', 1), ('R', -1)):  # vantar
    m = rest['hand.' + s][0]; bm = bmesh.new()
    q = lambda x, y, z: m @ V((x, y, z))
    r3 = m.to_3x3().to_4x4()
    tube(bm, [q(0, -.05, 0), q(0, -.01, 0), q(0, .015, 0)], [.050, .046, .040], 12)
    ball(bm, q(0, .055, .004), (.046, .052, .030), 14, 10, r3); ball(bm, q(0, .105, .018), (.044, .036, .027), 14, 10, r3)
    ball(bm, q(-.044 * sg, .045, .018), (.017, .036, .018), 10, 8, r3)
    g = obj('glove' + s, bm, M['glove']); remesh(g, .008, 2, 520); parts.append(g)
for s, sg in (('L', 1), ('R', -1)):  # boots
    m = rest['foot.' + s][0]; f = m.col[1].to_3d(); side = m.col[0].to_3d(); o = J['foot.' + s]
    P = lambda a, b, z: V((o.x, o.y, 0)) + f * a + side * b + U * (z + TOP)
    bm = bmesh.new()
    loft(bm, [(P(a, 0, z), f, side, ra, rb_) for a, z, ra, rb_ in [(.045, .03, .145, .056), (.045, .06, .145, .058), (.035, .09, .125, .056), (.0, .13, .085, .056), (-.012, .20, .076, .058), (-.016, .27, .080, .062)]], 18, 2.7)
    b = obj('boot' + s, bm, M['boot']); remesh(b, .009, 2, 700); parts.append(b)
    bm = bmesh.new(); loft(bm, [(P(.045, 0, .0), f, side, .150, .060), (P(.045, 0, .034), f, side, .152, .061)], 18, 3)
    parts.append(obj('sole' + s, bm, M['sole'], smooth=False))
    bm = bmesh.new()
    for i in range(4):
        z = .085 + i * .030; a = .105 - i * .020
        tube(bm, [P(a, -.028, z), P(a + .012, 0, z + .008), P(a, .028, z)], [.005] * 3, 6)
    parts.append(obj('lace' + s, bm, M['lace']))

# vikter: avstånd till tillåtna ben
SETS = {'jacket': ['hips', 'spine', 'chest', 'shoulder.L', 'shoulder.R', 'uarm.L', 'uarm.R', 'farm.L', 'farm.R', 'thigh.L', 'thigh.R'], 'pants': ['hips', 'thigh.L', 'thigh.R', 'shin.L', 'shin.R'],
        'gaiter': ['neck', 'head', 'chest']}
for o in parts:
    nm = o.name.split('.')[0]
    if nm in SETS: names = SETS[nm]
    elif nm[:-1] in ('glove',): names = ['hand.' + nm[-1]]
    elif nm[:-1] in ('boot', 'sole', 'lace'): names = ['foot.' + nm[-1]]
    else: names = ['head']
    gs = {n: o.vertex_groups.new(name=n) for n in names}
    for v in o.data.vertices:
        w = {}
        for n in names:
            if n[-2:] == '.L' and v.co.y < -.03 or n[-2:] == '.R' and v.co.y > .03: continue
            m, L = rest[n]; a = m.translation; d, t = seg(v.co, a, a + m.col[1].to_3d() * L); r = 1.0 / (d + .015) ** 5
            if nm == 'jacket':
                if n.startswith('thigh'): r *= .35 if v.co.z < .92 else 0
                if n.startswith(('uarm', 'farm')) and abs(v.co.y) < .19 and v.co.z < 1.3: r *= .02
                if n.startswith('shoulder'): r *= .5
            w[n] = r
        top4 = sorted(w.items(), key=lambda q: -q[1])[:4]; tot = sum(q[1] for q in top4)
        for n, r in top4:
            if r / tot > .01: gs[n].add([v.index], r / tot, 'REPLACE')
# UV: framsida i vänstra halvan, baksida i högra (texturerna ritas som plagg framifrån/bakifrån)
for o in parts:
    me = o.data; uv = me.uv_layers.new(name='UVMap')
    for p in me.polygons:
        back = p.normal.x < 0
        for li in p.loop_indices:
            c = me.vertices[me.loops[li].vertex_index].co
            u = (c.y + .8) / 1.6
            uv.data[li].uv = ((.5 + (1 - u) * .5) if back else u * .5, (c.z + .0) / 1.8)
bake_ao(parts)
body = join(parts, 'Body'); body.parent = rig
md = body.modifiers.new('Armature', 'ARMATURE'); md.object = rig

# ------------------------------------------------------------------ bräda
BL = .785; BW = .148
def outline(t):  # t -1..1 -> halva bredden
    a = abs(t); w = BW * (1 - .13 * (1 - min(1, a / .72) ** 2)) if a < .72 else BW * math.sqrt(max(0, 1 - ((a - .72) / .28) ** 2.3))
    return w
def lift(t): a = abs(t); return .012 * (1 - min(1, a / .7) ** 2) * .5 + (.085 * ((a - .74) / .26) ** 2 if a > .74 else 0)
NS = 44; NW = 8; bm = bmesh.new(); uvl = bm.loops.layers.uv.new('UVMap'); grid = {}
for side in (0, 1):
    for i in range(NS + 1):
        t = -math.cos(math.pi * i / NS)
        for j in range(NW + 1):
            x = (j / NW * 2 - 1) * max(outline(t), .004); grid[side, i, j] = bm.verts.new((x, t * BL, lift(t) + (.012 if side else 0)))
def face(vs, mi, uvs=None):
    f = bm.faces.new(vs); f.material_index = mi
    for l in f.loops: l[uvl].uv = (l.vert.co.x / (2 * BW) + .5, l.vert.co.y / (2 * BL) + .5)
for i in range(NS):
    for j in range(NW):
        g = lambda s, a, b: grid[s, a, b]
        face((g(1, i, j), g(1, i, j + 1), g(1, i + 1, j + 1), g(1, i + 1, j)), 0); face((g(0, i, j), g(0, i + 1, j), g(0, i + 1, j + 1), g(0, i, j + 1)), 1)
    for j in (0, NW):
        vs = (grid[0, i, j], grid[1, i, j], grid[1, i + 1, j], grid[0, i + 1, j]); face(vs if j else vs[::-1], 2)
bd = obj('Board', bm, mat('board_top'), mat('board_base'), mat('board_edge', (.6, .6, .62)), smooth=False)
bm = bmesh.new()
for sg in (1, -1):
    r = Matrix.Rotation(FOOT_YAW * sg, 4, 'Z'); o = V((-.0, STANCE * sg, 0)); q = lambda x, y, z: o + (r @ V((x, y, z)))
    box(bm, q(0, 0, .022), (.25, .115, .022), r, .006)
    for y in (-.066, .066): box(bm, q(-.02, y, .045), (.20, .010, .055), r, .004)
    rh = r @ Matrix.Rotation(math.radians(-9), 4, 'Y')
    loft(bm, [(q(x, 0, z), (r @ V((1, 0, 0))), (r @ V((0, 1, 0))), .010, w) for x, z, w in [(-.128, .03, .062), (-.136, .12, .068), (-.150, .21, .062), (-.158, .265, .040)]], 12, 3)
    for x, z, h in ((.02, .135, .030), (.105, .092, .024)):
        pts = [q(x - .01, -.072, .05), q(x, -.068, z - .02), q(x + .012, -.035, z + .008), q(x + .015, 0, z + .014), q(x + .012, .035, z + .008), q(x, .068, z - .02), q(x - .01, .072, .05)]
        loft(bm, [(p, (r @ V((1, 0, 0))), V((0, 0, 1)) if 0 < i < 6 else V((0, 0, 1)), h * .55, .006) for i, p in enumerate(pts)], 8, 4)
        box(bm, q(x, .079, .085), (.03, .016, .045), r, .004)
bi = obj('Bindings', bm, mat('binding', (.1, .1, .1)))
bake_ao([bd, bi], .15)

# ------------------------------------------------------------------ poser
R = lambda ax, d: Matrix.Rotation(math.radians(d), 3, ax)
# hy/hp/hr: höft vrid/fram/sida, cy/cp/cr: bröst relativt höften, ly/lp: blick, L/R: handledsmål, eL/eR: armbåge
BASE = dict(p=(-.03, -.02, .80), hy=12, hp=8, hr=0, cy=22, cp=12, cr=0, ly=48, lp=0, L=(.20, .50, .86), R=(.12, -.42, .78), eL=(-.6, .5, -.3), eR=(-.7, -.5, -.2), knee=1.0)
P = {
 'idle': dict(p=(-.02, -.06, .875), hr=5, hp=0, cy=6, cp=6, cr=-7, ly=30, lp=4, L=(.215, .10, 1.00), R=(.215, -.13, .985), eL=(-.5, .9, -.2), eR=(-.5, -.9, -.2)),
 'ride': dict(cr=3, L=(.14, .46, .83), R=(.04, -.40, .74)),
 'tuck': dict(p=(-.10, -.02, .60), hp=30, cp=28, cy=20, ly=52, lp=-38, L=(.36, .34, .62), R=(.30, -.10, .60)),
 'carve_heel': dict(p=(-.17, 0, .64), hp=22, cp=18, L=(.34, .46, .72), R=(.20, -.50, .92), ly=40),
 'carve_toe': dict(p=(.10, 0, .66), hp=-6, cp=8, L=(.12, .56, .88), R=(-.16, -.48, .86), ly=52),
 'deep_heel': dict(p=(-.25, -.02, .50), hp=20, cp=14, cr=8, L=(.10, .62, .74), R=(-.42, -.34, .42), ly=44),
 'deep_toe': dict(p=(.20, .02, .50), hp=4, cp=18, cr=-6, L=(.60, .34, .32), R=(-.22, -.58, .98), ly=50),
 'crouch': dict(p=(-.11, -.03, .50), hp=28, cp=20, cy=26, lp=-26, L=(.24, .50, .50), R=(-.18, -.52, .66)),
 'pop': dict(p=(.02, .02, .90), hp=-2, cp=-2, cy=16, L=(.18, .52, 1.36), R=(.04, -.54, 1.22), eL=(-.5, .6, -.6), eR=(-.6, -.6, -.6)),
 'air': dict(p=(-.05, 0, .60), hp=16, cp=12, L=(.24, .56, .84), R=(-.10, -.58, .94), lp=-16),
 'spin_l': dict(p=(-.04, 0, .62), hy=22, cy=42, cp=14, ly=52, L=(.02, .44, .90), R=(.36, -.06, .96), lp=-14),
 'spin_r': dict(p=(-.04, 0, .62), hy=-12, cy=-38, cp=14, ly=-40, L=(.36, .06, .96), R=(-.10, -.46, .92), lp=-14),
 'flip': dict(p=(-.06, 0, .47), hp=34, cp=34, cy=4, ly=6, lp=-20, L=(.24, .34, .42), R=(.24, -.34, .42)),
 'grind': dict(p=(-.05, 0, .66), hp=10, cp=10, cy=30, L=(.12, .68, 1.02), R=(-.06, -.66, 1.06), eL=(-.3, .3, -.8), eR=(-.3, -.3, -.8)),
 'slide': dict(p=(-.07, 0, .60), hp=12, cp=16, cy=2, ly=4, L=(.26, .64, .98), R=(.20, -.64, 1.04), eL=(-.4, .3, -.8), eR=(-.4, -.3, -.8), lp=-14),
 'land': dict(p=(-.13, 0, .45), hp=32, cp=18, lp=-26, L=(.38, .52, .52), R=(.14, -.60, .64)),
 'wobble': dict(p=(-.10, .06, .62), hr=12, hp=2, cp=-6, cr=16, L=(-.10, .60, 1.42), R=(.34, -.58, 1.06), eL=(-.4, .5, -.6), eR=(-.3, -.6, -.6)),
 'getup': dict(p=(-.10, -.10, .42), hp=30, cp=22, cr=-14, ly=30, lp=-20, L=(.32, .36, .52), R=(.42, -.40, .12)),
 'stoked': dict(p=(-.03, 0, .84), hp=2, cp=-4, cy=10, ly=30, L=(.16, .36, 1.74), R=(.14, -.40, .82), eL=(.1, .9, -.1)),
}
GX = BW + .012; GZ = .055  # greppunkter vid brädans kant
G = {  # hand, punkt, kropp
 'nose': ('L', (0, .735, .085), dict(p=(-.06, .10, .47), hp=26, cp=24, cy=26, cr=-20, R=(-.22, -.62, 1.02))),
 'tail': ('R', (0, -.735, .085), dict(p=(-.06, -.10, .47), hp=26, cp=24, cy=-14, cr=20, ly=60, L=(-.06, .66, 1.02))),
 'melon': ('L', (-GX, .06, GZ), dict(p=(.04, -.02, .47), hp=20, cp=22, cy=24, cr=-14, R=(.10, -.66, 1.04), eL=(-.8, .6, .1))),
 'indy': ('R', (GX, -.05, GZ), dict(p=(-.13, .02, .46), hp=30, cp=26, cy=8, cr=8, L=(-.06, .66, .98), eR=(.2, -.9, .1))),
 'method': ('L', (-GX, .14, GZ), dict(p=(.09, .02, .43), hp=-6, hr=-10, cp=-4, cy=30, cr=-32, ly=40, R=(.24, -.62, 1.22), eL=(-.8, .6, .1))),
 'mute': ('L', (GX, .05, GZ), dict(p=(-.13, -.02, .46), hp=30, cp=26, cy=6, cr=-8, R=(-.12, -.64, 1.04), eL=(.2, .9, .1))),
 'stalefish': ('R', (-GX, -.06, GZ), dict(p=(.05, .02, .47), hp=18, cp=20, cy=-14, cr=16, ly=58, L=(.20, .66, 1.00), eR=(-.8, -.6, .1))),
 'seatbelt': ('L', (.04, -.70, .085), dict(p=(-.10, -.12, .45), hp=34, cp=30, cy=-34, cr=16, ly=70, R=(-.40, -.50, .98), eL=(.6, .4, .2))),
}


def solve(s, grab=None):
    """Mål -> matris per ben i brädans rum."""
    s = {**BASE, **s}; p = V(s['p'])
    for it in range(60):
        hr = R('Z', s['hy']) @ R('X', s['hr']) @ R('Y', s['hp']); cr = hr @ R('Z', s['cy']) @ R('X', s['cr']) @ R('Y', s['cp']); half = hr.lerp(cr, .45) if hasattr(hr, 'lerp') else cr
        half = hr.to_quaternion().slerp(cr.to_quaternion(), .45).to_matrix()
        sp = p + hr @ (J['spine'] - J['hips']); ch = sp + half @ (J['chest'] - J['spine']); f = lambda q: ch + cr @ (q - J['chest'])
        if not grab: break
        sh = f(J['uarm.' + grab[0]]); gap = (sh - V(grab[1])).length - (UARM + FARM + HAND * .55) * .985
        if gap <= 0: break
        d = V(grab[1]) - sh; p = p + d.normalized() * min(gap, .02) * .55  # sänk och luta tills handen når
        s['cp'] += 1.1 if s['cp'] > 0 else .5; s['hp'] += .8 if s['hp'] > 0 else 0
        p.z = max(p.z, .385)
    out = {'hips': frame(p, hr @ U, hr @ F), 'spine': frame(sp, half @ U, half @ F), 'chest': frame(ch, cr @ (J['neck'] - J['chest']), cr @ F)}
    look = R('Z', s['hy'] + s['cy'] + s['ly']) @ R('Y', -s['lp'] * .4 + 4)
    nk = f(J['neck']); nr = cr.to_quaternion().slerp(look.to_quaternion(), .45).to_matrix(); hd_ = nk + nr @ (J['head'] - J['neck'])
    out['neck'] = frame(nk, nr @ (J['head'] - J['neck']), nr @ F); out['head'] = frame(hd_, look @ U, look @ F)
    for k, sg in (('L', 1), ('R', -1)):
        a = p + hr @ (J['thigh.' + k] - J['hips']); t = J['foot.' + k]
        kn, an = ik(a, t, THIGH, SHIN, leg_pole(sg) + V((0, sg * .15 * s['knee'], 0)))
        fw = leg_pole(sg).normalized(); out['thigh.' + k] = frame(a, kn - a, fw + U * .8); out['shin.' + k] = frame(kn, an - kn, fw); out['foot.' + k] = rest['foot.' + k][0].copy()
        s0 = f(J['shoulder.' + k]); ua = f(J['uarm.' + k])
        tgt = V(s[k]); pole = V(s['e' + k])
        if grab and grab[0] == k:
            g = V(grab[1]); d = (g - ua).normalized(); tgt = g - d * HAND * .55
            el, wr = ik(ua, tgt, UARM, FARM, pole); hd2 = (g - wr).normalized(); hint = V((-g.x, -g.y, .0)) if abs(g.y) > .5 else V((-g.x, 0, 0)); hint = hint if hint.length > .01 else F
        else:
            el, wr = ik(ua, tgt, UARM, FARM, pole); hd2 = (wr - el).normalized(); hd2 = (hd2 + V((0, 0, -.25))).normalized(); hint = V((.2, -sg, .2))
        out['shoulder.' + k] = frame(s0, ua - s0, cr @ F); out['uarm.' + k] = frame(ua, el - ua, pole); out['farm.' + k] = frame(el, wr - el, pole); out['hand.' + k] = frame(wr, hd2, hint)
        if grab and grab[0] == k: out['_err'] = (wr + hd2 * HAND * .55 - V(grab[1])).length
    return out


def mirror_spec(s):
    """Samma stil med andra foten fram: byt sida och spegla längs brädan."""
    o = dict(s)
    if 'p' in s: o['p'] = (s['p'][0], -s['p'][1], s['p'][2])
    for a in ('hy', 'hr', 'cy', 'cr', 'ly'):
        o[a] = -{**BASE, **s}[a]
    B = {**BASE, **s}
    for a, b in (('L', 'R'), ('eL', 'eR')):
        o[a] = (B[b][0], -B[b][1], B[b][2]); o[b] = (B[a][0], -B[a][1], B[a][2])
    return o


ALL = []
for n, s in P.items(): ALL.append((n, s, None))
for n, (h, pt, s) in G.items():
    ALL.append(('grab_' + n, s, (h, pt)))
    for tn, d in (('a', 1), ('b', -1)):  # tweak: bräda och ben trycks åt ena hållet, överkroppen håller emot
        q = {**BASE, **s}; q['p'] = (q['p'][0] + (.02 if n == 'method' else 0), q['p'][1] - .15 * d, q['p'][2] + .02); q['hr'] = q['hr'] + 24 * d; q['hy'] = q['hy'] + 16 * d; q['cr'] = q['cr'] - 14 * d
        ALL.append((f'grab_{n}_{tn}', q, (h, pt)))
full = []
for n, s, g in ALL:
    full.append((n, s, g)); full.append((n + '_sw', mirror_spec(s), (('R' if g[0] == 'L' else 'L'), (g[1][0], -g[1][1], g[1][2])) if g else None))
bpy.context.scene.render.fps = 30; bpy.context.view_layer.objects.active = rig; worst = 0
bpy.context.scene.frame_start = 0; bpy.context.scene.frame_end = len(full) - 1
restm = {n: arm.bones[n].matrix_local.copy() for n in ORDER}; restm['root'] = arm.bones['root'].matrix_local.copy()
for i, (n, s, g) in enumerate(full):
    m = solve(s, g); worst = max(worst, m.get('_err', 0))
    if m.get('_err', 0) > .01: print('NÅR INTE', n, round(m['_err'], 3))
    m['root'] = restm['root']
    for b in ORDER:
        pa = PARENT[b]; pb = rig.pose.bones[b]; pb.rotation_mode = 'QUATERNION'
        basis = (restm[pa].inverted() @ restm[b]).inverted() @ (m[pa].inverted() @ m[b])
        pb.location, pb.rotation_quaternion, _ = basis.decompose()
        pb.keyframe_insert('rotation_quaternion', frame=i); pb.keyframe_insert('location', frame=i)
print('POSER', len(full), 'största handfel', round(worst, 4))
rig.animation_data.action.name = 'poses'
json.dump({'fps': 30, 'poses': [n for n, _, _ in full], 'grabs': {n: {'hand': h, 'point': [pt[0], pt[2], -pt[1]]} for n, (h, pt, _) in G.items()}, 'hand': HAND * .55}, open(os.path.join(ROOT, 'data', 'poses.json'), 'w'), indent=1)
bpy.context.scene.frame_set(0)
export(os.path.join(ROOT, 'assets', 'models', 'rider.glb'), export_animations=True, export_animation_mode='ACTIVE_ACTIONS', export_force_sampling=True, export_skins=True, export_def_bones=False, export_optimize_animation_size=False)
for o in (body, bd, bi):
    o.data.calc_loop_triangles(); print(o.name, len(o.data.loop_triangles), 'trianglar')
