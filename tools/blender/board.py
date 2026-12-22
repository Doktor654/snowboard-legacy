"""Brädan och bindningarna."""
import math
from lib import *
from skel import STANCE, FOOT_YAW, U
V = Vector
HB = [(-.136, .03, .064), (-.152, .12, .070), (-.172, .21, .064), (-.184, .265, .042)]  # ryggstödet: bakåt, höjd, halv bredd


def make():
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
        loft(bm, [(q(x, 0, z), (r @ V((1, 0, 0))), (r @ V((0, 1, 0))), .010, w) for x, z, w in HB], 12, 3)
        for x, z, h in ((.02, .135, .030), (.105, .092, .024)):
            pts = [q(x - .01, -.072, .05), q(x, -.068, z - .02), q(x + .012, -.035, z + .008), q(x + .015, 0, z + .014), q(x + .012, .035, z + .008), q(x, .068, z - .02), q(x - .01, .072, .05)]
            loft(bm, [(p, (r @ V((1, 0, 0))), V((0, 0, 1)) if 0 < i < 6 else V((0, 0, 1)), h * .55, .006) for i, p in enumerate(pts)], 8, 4)
            box(bm, q(x, .079, .085), (.03, .016, .045), r, .004)
    bi = obj('Bindings', bm, mat('binding', (.1, .1, .1)))
    bake_ao([bd, bi], .15)
    return bd, bi
