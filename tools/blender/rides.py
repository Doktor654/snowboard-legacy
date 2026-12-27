"""Saker man åker på i stället för bräda: serveringsbricka, dörr, strykbräda och vägskylt -> assets/models/rides.glb
Kör: blender -b -P tools/blender/rides.py
Varje sak är två objekt: <namn> (sitter i brädans plats, ytorna board_top, board_base, board_edge) och <namn>_fit (det som håller fötterna, ytan binding).
Undersidan ligger på z = 0 och fötterna står på z = .035, precis som på brädorna. +Y = nosen, +X = tåsidan."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lib import *
from skel import STANCE, FOOT_YAW
import board
ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
V = Vector; BL = .785; BW = .148; TOP, BASE, EDGE = 0, 1, 2
sm = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(min(1, max(0, (x - a) / (b - a))))


def rrect(x, y, w, l, r):  # avstånd in från kanten på en rektangel med runda hörn
    ax, ay = abs(x) - w + r, abs(y) - l + r
    return r - (math.hypot(max(ax, 0), max(ay, 0)) + min(max(ax, ay), 0))
def rwidth(y, w, l, r):
    a = max(0, abs(y) - l + r); return w - r + math.sqrt(max(0, r * r - a * a))


def slab(bm, ys, xs, top, base, side=TOP, mats=(TOP, BASE), at=0):
    """Sluten platta. xs(y) -> tvärsnittets x-värden, top/base(x, y) -> höjd."""
    G = []
    for y in ys: X = xs(y); G.append([[bm.verts.new((x + at, y, f(x, y))) for x in X] for f in (top, base)])
    F = lambda vs, m: setattr(bm.faces.new(vs), 'material_index', m); n = len(G[0][0])
    for a, b in zip(G, G[1:]):
        for j in range(n - 1): F((a[0][j], a[0][j + 1], b[0][j + 1], b[0][j]), mats[0]); F((a[1][j], b[1][j], b[1][j + 1], a[1][j + 1]), mats[1])
        F((a[1][0], a[0][0], b[0][0], b[1][0]), side); F((a[1][-1], b[1][-1], b[0][-1], a[0][-1]), side)
    for g, r in ((G[0], 1), (G[-1], 0)):
        for j in range(n - 1): q = (g[1][j], g[1][j + 1], g[0][j + 1], g[0][j]); F(q[::-1] if r else q, side)


def part(bm, m, f):  # det som f ritar får ytan m
    old = set(bm.faces); f()
    for q in bm.faces:
        if q not in old: q.material_index = m


def body(name, bm, lift, sharp=32, thick=0):
    for v in bm.verts: v.co.z += lift(v.co.x, v.co.y)
    uv = bm.loops.layers.uv.new('UVMap'); bm.normal_update()
    for f in bm.faces:
        n = f.normal; wrap = f.material_index != EDGE and abs(n.z) < .5  # smala sidor får kantens bild vikt nedåt
        for l in f.loops:
            c = l.vert.co; d = (lift(c.x, c.y) + thick - c.z) if wrap and thick else 0; x = c.x - math.copysign(d, c.x) * (abs(n.x) > .5); y = c.y - math.copysign(d, c.y) * (abs(n.y) > .5)
            l[uv].uv = (x / (2 * BW) + .5, y / (2 * BL) + .5)
    o = obj(name, bm, mat('board_top'), mat('board_base'), mat('board_edge'))
    o.data.set_sharp_from_angle(angle=math.radians(sharp)); return o


def steps(a, b, n): return [a + (b - a) * i / n for i in range(n + 1)]
def rows(*extra, n=36, ends=0.):  # rader längs saken, tätare mot ändarna om de är runda
    r = steps(-BL, BL, n); r += [s * (BL - ends * k) for s in (-1, 1) for k in (.02, .08, .18, .32, .5, .75)] if ends else []
    r = sorted(r + list(extra)); o = [r[0]]
    for y in r[1:]:
        if y - o[-1] > .0025: o.append(y)
        elif y in extra: o[-1] = y
    return o


# ---------------------------------------------------------------- bilden för fästena: åtta rutor, se tools/prints_boards.py
PLASTIC, WOOD, TAPE, CORD, STEEL, RUBBER, LEATHER, BRASS = range(8)
class Fit:
    """Samlar det som håller fötterna. Allt ritas i fotens eget rum: x mot tårna, y åt sidan, z upp."""
    def __init__(s): s.bm = bmesh.new(); s.uv = s.bm.loops.layers.uv.new('UVMap'); s.feet = []
    def draw(s, kind, f, scale=.12, along=None):
        for sg in (1, -1):
            r = Matrix.Rotation(FOOT_YAW * sg, 4, 'Z'); o = V((0, STANCE * sg, 0)); q = lambda x, y, z: o + (r @ V((x, y, z)))
            old = set(s.bm.faces); f(q, r, sg); s.bm.normal_update()
            for p in s.bm.faces:
                if p in old: continue
                n = p.normal; a = max(range(3), key=lambda i: abs(n[i]))
                for l in p.loops:
                    c = r.inverted() @ (l.vert.co - o); u = ((c.y, c.z), (c.x, c.z), (c.x, c.y))[a]; t = [abs((k / scale + .5) % 2 - 1) for k in u]
                    l[s.uv].uv = ((kind % 4 + .06 + .88 * t[0]) / 4, 1 - (kind // 4 + .06 + .88 * t[1]) / 2)
    def done(s, name): o = obj(name + '_fit', s.bm, mat('binding')); o.data.set_sharp_from_angle(angle=math.radians(38)); return o


def band(bm, q, r, x, z, half, thick, w=.0725, foot=.03, floor=.034, slant=0., b0=.070):
    """Band över foten som går ner på båda sidor och ut på ytan"""
    P = [(x, -w - foot, floor), (x, -w - .008, floor + .002), (x, -w, floor + .014), (x, -b0, z * .62), (x + .003, -.052, z - .008), (x + .008, -.026, z + .010), (x + .011, 0, z + .014)]
    P = [(a, b, c, -1) for a, b, c in P] + [(a, -b, c, 1) for a, b, c in P[-2::-1]]; pts = [q(a + slant * b, b, c) for a, b, c, _ in P]; rings = []
    for i, p in enumerate(pts): d = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized(); u = (r @ V((1, 0, 0)) + d * 0).normalized(); u = (u - d * u.dot(d)).normalized(); rings.append((p, u, d.cross(u), half, thick))
    loft(bm, rings, 8, 6)


def screws(F, spots, z, r=.0055, kind=STEEL):
    def f(q, R, sg):
        for x, y in spots: loft(F.bm, [(q(x, y, z - .004), R @ V((1, 0, 0)), R @ V((0, 1, 0)), r, r), (q(x, y, z + .0012), R @ V((1, 0, 0)), R @ V((0, 1, 0)), r, r), (q(x, y, z + .0024), R @ V((1, 0, 0)), R @ V((0, 1, 0)), r * .7, r * .7)], 8)
    F.draw(kind, f)


# ---------------------------------------------------------------- brickan
def tray():
    W, R = .146, .085; bm = bmesh.new()
    rim = lambda d: .024 * (1 - sm(.004, .036, d)); D = (0, .005, .012, .020, .029, .038, .075)
    def xs(y): w = rwidth(y, W, BL, R); k = min(1, w / .080); return [-(w - d * k) for d in D] + [0] + [w - d * k for d in D[::-1]]
    top = lambda x, y: .0085 + rim(rrect(x, y, W, BL, R)); base = lambda x, y: top(x, y) - (.0085 if rrect(x, y, W, BL, R) > .036 else .0065)
    slab(bm, rows(ends=R, *[s * (BL - k) for s in (-1, 1) for k in (.005, .012, .02, .029, .038)]), xs, top, base, side=EDGE)
    o = body('tray', bm, lambda x, y: .058 * max(0, (abs(y) - .55) / .235) ** 2, 50)
    F = Fit(); F.draw(WOOD, lambda q, r, sg: box(F.bm, q(.006, 0, .0225), (.206, .134, .024), r, .005), .24)  # skärbrädor
    screws(F, [(x, y) for x in (-.086, .098) for y in (-.055, .055)], .0345)
    F.draw(TAPE, lambda q, r, sg: [band(F.bm, q, r, x, z, h, .0011, foot=f, floor=.0355, slant=s, w=.0655, b0=.0635) for x, z, h, f, s in ((.018, .137, .027, .012, .10), (.026, .1385, .024, .012, -.16), (.098, .096, .022, .012, .04))], .10)
    return o, F.done('tray')


# ---------------------------------------------------------------- dörren
def door():
    W = .141; bm = bmesh.new(); P = [(-.725, -.395), (-.135, .135), (.395, .725)]; wx = .092
    def deep(x, y, h):  # speglarna är nedsänkta med en fasad list runt om
        for a, b in P: d = min(wx - abs(x), y - a, b - y); h = h - .0075 * sm(0, .010, d) + .0045 * sm(.018, .034, d) if d > 0 else h
        return h
    X = (W, W - .003, wx, wx - .005, wx - .010, wx - .018, wx - .026, wx - .034); E = [s * k for a, b in P for s, c in ((1, a), (-1, b)) for k in [c * s + d for d in (0, .005, .010, .018, .026, .034)]]
    xs = lambda y: [-x for x in X] + [0] + list(X[::-1]); f = lambda x, y: .003 if abs(x) > W - .001 or abs(y) > BL - .001 else 0
    slab(bm, rows(*E, *[s * (BL - .003) for s in (-1, 1)], n=30), xs, lambda x, y: deep(x, y, .0285) - f(x, y), lambda x, y: .0285 - deep(x, y, .0285) + f(x, y))
    def brass():
        rod = lambda p, r, s=10, **k: tube(bm, p, r if isinstance(r, list) else [r] * len(p), s, **k)
        box(bm, (.030, 0, .0285), (.036, .150, .006), None, .0022)  # låsskylten
        rod([(.030, .028, .028), (.030, .028, .058)], .0095, 12); rod([(.034, .028, .060), (.015, .028, .062), (-.030, .026, .061), (-.062, .022, .058)], [.0085, .0088, .0078, .0070])  # handtaget
        rod([(.030, -.036, .028), (.030, -.036, .036)], .0125, 14); box(bm, (.030, -.036, .0365), (.004, .015, .0015))  # låscylindern
        for y in (-.545,):  # brevinkastet
            box(bm, (0, y, .0255), (.176, .066, .007), None, .0025); box(bm, (0, y + .003, .0295), (.140, .036, .004), None, .0018); rod([(-.070, y + .020, .0305), (.070, y + .020, .0305)], .0032, 8)
        rod([(0, .655, .022), (0, .655, .0295)], .0105, 14); rod([(0, .655, .026), (0, .655, .0302)], .0060, 10)  # titthålet
        for y in (-.62, .62): rod([(-W - .001, y - .042, .026), (-W - .001, y + .042, .026)], .0062, 8); box(bm, (-W + .012, y, .0288), (.026, .078, .0022), None, .0008)  # gångjärn
    part(bm, EDGE, brass)
    part(bm, TOP, lambda: box(bm, (0, .560, .0265), (.150, .066, .006), None, .002))  # namnskylten, texten finns i bilden
    def nails():
        for x in (-.066, .066): tube(bm, [(x, .560, .028), (x, .560, .0308)], [.0042, .0036], 8)
    part(bm, EDGE, nails)
    o = body('door', bm, lambda x, y: .056 * max(0, (abs(y) - .47) / .315) ** 2, 24, .0285)
    a, b = board.make(); bpy.data.objects.remove(a)  # riktiga bindningar rakt i dörren
    F = Fit(); F.bm.from_mesh(b.data); bpy.data.objects.remove(b); F.uv = F.bm.loops.layers.uv.verify()
    for p in F.bm.faces:
        for l in p.loops: l[F.uv].uv = ((PLASTIC + .5) / 4, 1 - .25)
    screws(F, [(x, y) for x in (-.105, .105) for y in (-.047, .047)], .0345, .0085)
    return o, F.done('door')


# ---------------------------------------------------------------- strykbrädan
def iron():
    W = .146; bm = bmesh.new(); N0 = .26
    def width(y):
        if y > N0: return W * max(0, 1 - ((y - N0) / (BL - N0)) ** 2.35) ** .60
        return rwidth(y, W, BL, .045)
    D = (0, .0035, .010, .019, .032, .055)
    def xs(y): w = max(width(y), .012); k = min(1, w / .070); return [-(w - d * k) for d in D] + [0] + [w - d * k for d in D[::-1]]
    def inn(x, y): return min(width(y) - abs(x), (BL - y) * .8 if y > 0 else y + BL)
    puff = lambda d: math.sqrt(max(0, 1 - (1 - min(1, max(0, d) / .020)) ** 2))
    slab(bm, rows(ends=.045, *[BL - k for k in (.0015, .006, .014, .026, .042, .062)]), xs, lambda x, y: .0205 + .0125 * puff(inn(x, y)), lambda x, y: .0205 - .0075 * puff(inn(x, y) * 1.6))
    def steel():
        T = lambda p, r=.0056, s=8: tube(bm, p, [r] * len(p), s)
        def U(x, a, b, c=.030):  # ben: två rör som möts i en rundad fot
            d = 1 if b > a else -1; line = steps(a, b - d * c, 14); arc = [(x - c + c * math.cos(t), b - d * c + d * c * math.sin(t)) for t in (.4, .8, 1.2, 1.57)]
            pts = [(x, y) for y in line] + arc; T([(p, y, .0062) for p, y in pts] + [(-p, y, .0062) for p, y in pts[::-1]])
        U(.072, -.30, .47); U(.050, .33, -.55)
        for y in (-.06, .20): T([(-.092, y, .0095), (.092, y, .0095)], .0040, 6)
        for s in (-1, 1): T([(s * .078, -.012, .0066), (s * .044, -.012, .0066)], .0058, 8)  # nitarna där benen korsas
        # stället för strykjärnet längst bak
        z = .0345; T([(-.088, -.640, z), (-.088, -.735, z), (-.074, -.752, z), (.074, -.752, z), (.088, -.735, z), (.088, -.640, z), (-.088, -.640, z)], .0032, 6)
        for x in (-.052, -.018, .018, .052): T([(x, -.642, z), (x, -.750, z)], .0024, 6)
    part(bm, EDGE, steel)
    o = body('iron', bm, lambda x, y: .060 * max(0, (abs(y) - .50) / .285) ** 2, 50)
    F = Fit()
    def cords(q, r, sg):
        for s in (1, -1):
            P = [(-.128, -.092 * s, .030), (-.105, -.090 * s, .036), (-.055, -.079 * s, .060), (-.012, -.066 * s, .112), (.010, -.036 * s, .147), (.030, 0, .1535 + .003 * s), (.047, .034 * s, .141), (.066, .064 * s, .103), (.092, .079 * s, .060), (.118, .090 * s, .038), (.134, .092 * s, .030)]
            tube(F.bm, [q(*p) for p in P], [.0058] * len(P), 8)
        P = [(.112, -.094, .032), (.108, -.080, .044), (.104, -.068, .075), (.106, -.040, .100), (.110, 0, .110), (.106, .040, .100), (.104, .068, .075), (.108, .080, .044), (.112, .094, .032)]; tube(F.bm, [q(*p) for p in P], [.0052] * len(P), 8)
    F.draw(CORD, cords, .030)
    def hooks(q, r, sg):  # krokarna greppar om kanten eller tyget
        for x, y, d in ((-.128, -.092, -1), (-.128, .092, -1), (.134, -.092, 1), (.134, .092, 1)):
            p = q(x, y, 0); e = (BW - .001) * d; tube(F.bm, [(p.x, p.y, .031), (p.x + (e - p.x) * .55, p.y, .034), (e, p.y, .024), (e - d * .002, p.y, .010), (e - d * .016, p.y, .0085)], [.0062, .0036, .0030, .0030, .0026], 6)
        for y in (-.094, .094): tube(F.bm, [q(.112, y, .038), q(.113, y * 1.03, .030)], [.0066, .0076], 8)
    F.draw(STEEL, hooks)
    return o, F.done('iron')


# ---------------------------------------------------------------- vägskylten
def sign():
    W, R = .146, .038; bm = bmesh.new(); D = (0, .0022, .0045, .0065, .050)
    xs = lambda y: (lambda w: [-(w - d) for d in D] + [0] + [w - d for d in D[::-1]])(rwidth(y, W, BL, R)); d_ = lambda x, y: rrect(x, y, W, BL, R)
    slab(bm, rows(ends=R, *[s * k for s in (-1, 1) for k in (.590, .600, .610, BL - .0022, BL - .0045, BL - .0065)]), xs, lambda x, y: .0290 - .0022 * (1 - sm(0, .0022, d_(x, y))), lambda x, y: .0055 + .0195 * sm(.0040, .0062, d_(x, y)), side=EDGE)
    for x in (-.062, .062):  # skenorna på baksidan, öppna nedåt
        prof = [(-.021, .0245), (-.021, .0015), (-.018, 0), (-.0065, 0), (-.0065, .012), (.0065, .012), (.0065, 0), (.018, 0), (.021, .0015), (.021, .0245)]; ys = steps(-.560, .560, 26)
        def rail(x=x):
            G = [[bm.verts.new((x + a, y, b)) for a, b in prof] for y in ys]
            for a, b in zip(G, G[1:]):
                for j in range(len(prof) - 1): bm.faces.new((a[j], a[j + 1], b[j + 1], b[j]))
            for g in (G[0], G[-1]): bm.faces.new(g[:5] + [g[4]][:0] + g[5:])
        part(bm, EDGE, rail)
    def bolts():
        for x in (-.062, .062):
            for y in (-.50, -.13, .13, .50): tube(bm, [(x, y, .027), (x, y, .0318), (x, y, .0330)], [.0085, .0082, .0050], 6); tube(bm, [(x, y, .027), (x, y, .0296)], [.0125, .0122], 12)
    part(bm, EDGE, bolts)
    def lift(x, y):  # ändarna är uppbockade i ett skarpt veck, och ett hörn har fått sig en smäll
        a = abs(y); z = .33 * max(0, a - .600) if a > .610 else .33 * .25 * max(0, a - .590) ** 2 / .010
        return z + (.018 * sm(.06, .19, (x - .02) + (y - .66)) if y > .60 else 0) - (.010 * sm(.05, .17, (-x - .03) + (-y - .66)) if y < -.60 else 0)
    o = body('sign', bm, lift, 30)
    F = Fit(); F.draw(RUBBER, lambda q, r, sg: box(F.bm, q(.012, 0, .0318), (.262, .118, .0064), r, .002), .06)
    F.draw(STEEL, lambda q, r, sg: [band(F.bm, q, r, x, z, .0085, .0012, foot=.020, floor=.0315) for x, z in ((.012, .1385), (.036, .1355), (.104, .094))], .10)
    def clamp(q, r, sg):  # slangklämmornas skruvhus och vinklarna runt hälen
        for x, z in ((.012, .125), (.036, .122), (.104, .080)): t = r @ Matrix.Rotation(math.radians(-62), 4, 'X'); box(F.bm, q(x + .003, .0605, z), (.022, .030, .013), t, .002); loft(F.bm, [(q(x + .003, .0605, z) + (t @ V((0, y, .008))), r @ V((1, 0, 0)), t @ V((0, 0, 1)), .0055, .0055) for y in (-.022, .022)], 6)
        for y in (-.071, .071): box(F.bm, q(-.055, y, .056), (.050, .0030, .050), r, .001); box(F.bm, q(-.055, y * 1.19, .0325), (.050, .028, .0030), r, .001)
    F.draw(STEEL, clamp, .10); screws(F, [(-.068, -.088), (-.042, -.088), (-.068, .088), (-.042, .088)], .0350, .0048)
    return o, F.done('sign')


if __name__ == '__main__':
    reset()
    for f in (tray, door, iron, sign):
        o = f(); bake_ao(o, .12, 20)
        for p in o: p.data.calc_loop_triangles(); print('  ', p.name, len(p.data.loop_triangles), 'trianglar, z', round(min(v.co.z for v in p.data.vertices), 4), round(max(v.co.z for v in p.data.vertices), 4), 'x', round(max(abs(v.co.x) for v in p.data.vertices), 3))
    bpy.ops.export_scene.gltf(filepath=os.path.join(ROOT, 'assets', 'models', 'rides.glb'), export_format='GLB', export_yup=True, export_vertex_color='ACTIVE', export_all_vertex_colors=False, export_materials='EXPORT', export_image_format='NONE', export_animations=False, export_skins=False)
