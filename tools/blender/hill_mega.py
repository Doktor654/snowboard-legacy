"""Megahoppens figurer -> assets/models/hill_mega.glb: Morfar och Gammelmorfar i var sin fåtölj, och en uppblåst båge.
Kör: python tools/make_mega.py, sedan blender -b -P tools/blender/hill_mega.py [-- bild.png]"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lib import *
ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
V = Vector; X, Y, Z = V((1, 0, 0)), V((0, 1, 0)), V((0, 0, 1))
SKIN, WHITE, BROWN, BLUE, RED, INK, GOLD, PINK, TEAL, GREEN, GREY, NOSE, VIOLET, CREAM, SKY, DARK = range(16) # samma ordning som PAL i make_mega.py
reset(); parts = []


def part(bm, col, smooth=True, m='mega_pal'):
    o = obj('d', bm, mat(m), smooth=smooth); uv = o.data.uv_layers.new(name='UVMap')
    for l in uv.data: l.uv = ((col % 8 + .5) / 8, 1 - (col // 8 + .5) / 2)
    parts.append(o); return o


def blob(col, c, r, rot=None, segs=16, rings=10):
    bm = bmesh.new(); ball(bm, c, r, segs, rings, rot); return part(bm, col)


def pipe(col, pts, radii, segs=12, flat=1.0, up=(0, 0, 1)):  # rundad i ändarna
    bm = bmesh.new(); pts = [V(p) for p in pts]; q = []; r = []
    for i in range(len(pts) - 1):  # mjuk kurva genom punkterna
        a = pts[max(i - 1, 0)]; b = pts[i]; c = pts[i + 1]; d = pts[min(i + 2, len(pts) - 1)]
        for k in range(5):
            t = k / 5; q.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3)); r.append(radii[i] + (radii[i + 1] - radii[i]) * t)
    q.append(pts[-1]); r.append(radii[-1])
    s = (q[1] - q[0]).normalized(); e = (q[-1] - q[-2]).normalized()
    q = [q[0] - s * r[0] * .75, q[0] - s * r[0] * .45] + q + [q[-1] + e * r[-1] * .45, q[-1] + e * r[-1] * .75]; r = [r[0] * .35, r[0] * .82] + r + [r[-1] * .82, r[-1] * .35]
    tube(bm, q, r, segs, up, flat); return part(bm, col)


def cushion(col, c, size, rot=None, bev=.09):
    bm = bmesh.new(); m = Matrix.Translation(V(c)) @ (rot or Matrix.Identity(4)) @ Matrix.Diagonal((*size, 1)); bmesh.ops.create_cube(bm, size=1.0, matrix=m)
    bmesh.ops.bevel(bm, geom=list(bm.edges), offset=min(bev, min(size) * .45), segments=2, affect='EDGES', profile=.6); return part(bm, col)


def ring(col, c, r, t, rot):
    bm = bmesh.new(); m = Matrix.Translation(V(c)) @ rot; k = 16
    P = [[m @ V(((r + t * math.cos(b)) * math.cos(a), (r + t * math.cos(b)) * math.sin(a), t * math.sin(b))) for b in (0, math.tau / 5, math.tau * 2 / 5, math.tau * 3 / 5, math.tau * 4 / 5)] for a in [math.tau * i / k for i in range(k)]]
    vs = [[bm.verts.new(p) for p in q] for q in P]
    for i in range(k):
        for j in range(5): bm.faces.new((vs[i][j], vs[(i + 1) % k][j], vs[(i + 1) % k][(j + 1) % 5], vs[i][(j + 1) % 5]))
    return part(bm, col)


RX = lambda a: Matrix.Rotation(a, 4, 'X'); RY = lambda a: Matrix.Rotation(a, 4, 'Y'); RZ = lambda a: Matrix.Rotation(a, 4, 'Z')


def old_man(old):
    """Sitter i fåtöljen vänd mot -Y. Mått som en människa, spelet gör honom stor."""
    parts.clear(); chair, dot = (TEAL, GOLD) if not old else (VIOLET, GOLD)
    # fåtöljen
    cushion(chair, (0, .10, .26), (1.10, .95, .34), bev=.10); cushion(chair, (0, -.02, .47), (.70, .78, .18), bev=.08)
    cushion(chair, (0, .52, .92), (1.02, .26, 1.18), RX(-.16), .12)
    for s in (-1, 1):
        cushion(chair, (s * .50, .02, .48), (.24, .98, .56), bev=.11); pipe(chair, [(s * .50, -.42, .74), (s * .50, .40, .78)], [.135, .135])
        cushion(chair, (s * .47, .40, 1.18), (.18, .34, .52), RX(-.16) @ RZ(-s * .35), .09); blob(dot, (s * .50, -.555, .74), .05)
        for y in (-.30, .46): pipe(DARK, [(s * .46, y, .12), (s * .48, y, .0)], [.05, .035], 8)
    for i in (-1, 0, 1):
        for j in (0, 1): blob(dot, (i * .24 + (.12 if j else -.0) - .06 * j, .385 + j * .045, 1.22 + j * .20), .028, segs=10, rings=6)
    # benen
    trouser = BLUE if not old else BROWN
    for s in (-1, 1):
        pipe(trouser, [(s * .15, .16, .66), (s * .20, -.22, .68), (s * .21, -.44, .62), (s * .21, -.47, .40), (s * .21, -.47, .20)], [.155, .150, .135, .118, .112], up=(1, 0, 0))
        pipe(WHITE, [(s * .21, -.47, .20), (s * .21, -.48, .10)], [.075, .075], up=(1, 0, 0)); foot = RED if not old else TEAL
        pipe(foot, [(s * .21, -.42, .075), (s * .23, -.60, .075), (s * .245, -.72, .07)], [.085, .10, .085], flat=.8)
        blob(WHITE, (s * .245, -.75, .15), .045, segs=10, rings=7)
    # kroppen, kofta med knappar
    wool = RED if not old else GREEN
    blob(wool, (0, .12, .92), (.36, .30, .42)); blob(CREAM, (0, -.03, 1.02), (.20, .19, .30))
    for i in range(3): blob(GOLD, (0, -.185 + .012 * i * i, .74 + i * .10), .026, segs=10, rings=6)
    for s in (-1, 1): cushion(PINK if not old else GOLD, (s * .065, -.215, 1.235), (.12, .04, .085), RY(s * .28), .02)
    blob(INK, (0, -.225, 1.235), .028, segs=10, rings=6)
    # armarna: höger håller upp skylten, vänster kaffekoppen
    pipe(wool, [(-.30, .10, 1.17), (-.50, -.05, 1.20), (-.60, -.22, 1.42), (-.58, -.30, 1.62)], [.135, .125, .105, .095]); blob(SKIN, (-.575, -.355, 1.74), (.085, .08, .10))
    pipe(DARK, [(-.575, -.405, 1.55), (-.575, -.405, 2.02)], [.024, .024], 8, up=(1, 0, 0))
    pipe(wool, [(.30, .10, 1.17), (.47, -.02, .98), (.46, -.26, .88), (.34, -.42, .95)], [.135, .125, .105, .095]); blob(SKIN, (.29, -.47, .985), (.09, .08, .085))
    bm = bmesh.new(); loft(bm, [((.27, -.55, .96), X, Y, .055, .055), ((.27, -.55, .985), X, Y, .075, .075), ((.27, -.55, 1.10), X, Y, .085, .085)], 14); part(bm, WHITE)
    bm = bmesh.new(); loft(bm, [((.27, -.55, 1.101), X, Y, .072, .072), ((.27, -.55, 1.106), X, Y, .070, .070)], 14); part(bm, DARK)
    ring(WHITE, (.27, -.645, 1.03), .04, .012, RY(math.pi / 2))
    # huvudet
    h = V((0, .02, 1.53)); pipe(SKIN, [(0, .08, 1.26), (0, .05, 1.38)], [.12, .11])
    blob(SKIN, h, (.215, .215, .245), segs=24, rings=16); blob(SKIN, h + V((0, -.05, -.10)), (.19, .18, .15))
    blob(NOSE, h + V((0, -.245, -.01)), (.062, .075, .062)); 
    for s in (-1, 1):
        blob(SKIN, h + V((s * .215, .02, -.01)), (.045, .06, .085)); blob(NOSE, h + V((s * .115, -.185, -.055)), (.058, .035, .045), segs=14, rings=8)
        blob(WHITE, h + V((s * .083, -.178, .055)), (.052, .042, .058), segs=14, rings=8); blob(INK, h + V((s * .078, -.218, .050 if not old else .060)), (.022, .014, .026), segs=10, rings=6)
        if old: blob(SKIN, h + V((s * .083, -.186, .083)), (.056, .042, .036), RX(.25), 14, 8) # tunga ögonlock
        ring(INK if not old else GOLD, h + V((s * .085, -.228, .052)), .068, .010, RX(math.pi / 2 - .06) @ RZ(0)); pipe(INK if not old else GOLD, [h + V((s * .152, -.215, .055)), h + V((s * .215, .0, .05))], [.009, .009], 6)
        pipe(WHITE, [h + V((s * .035, -.215, .128)), h + V((s * .10, -.225, .146)), h + V((s * .165, -.18, .118))], [.024, .032, .018], 8)
        pipe(WHITE, [h + V((s * .01, -.245, -.085)), h + V((s * .085, -.250, -.095)), h + V((s * .165, -.205, -.130)), h + V((s * .215, -.17, -.105))], [.048, .052, .036, .014], 10)
    pipe(INK if not old else GOLD, [h + V((-.02, -.238, .06)), h + V((.02, -.238, .06))], [.009, .009], 6)
    if not old: # keps av tyg
        for s in (-1, 1): pipe(WHITE, [h + V((s * .195, .02, .08)), h + V((s * .195, .08, -.02)), h + V((s * .15, .15, -.09))], [.035, .045, .04], 8)
        blob(GREEN, h + V((0, .03, .185)), (.258, .268, .105), RX(.10)); blob(GREEN, h + V((0, -.215, .150)), (.175, .145, .028), RX(.24)); blob(GOLD, h + V((0, .03, .292)), .024, segs=10, rings=6)
    else: # skägg ner i knät, nattmössa med tofs
        bm = bmesh.new(); loft(bm, [(h + V((0, -.12, -.09)), X, Y, .150, .11), (h + V((0, -.185, -.17)), X, Y, .195, .11), (h + V((0, -.21, -.32)), X, Y, .185, .095), (h + V((0, -.24, -.50)), X, Y, .145, .08), (h + V((.02, -.27, -.68)), X, Y, .09, .06), (h + V((.05, -.29, -.80)), X, Y, .025, .02)], 16); part(bm, WHITE)
        bm = bmesh.new(); loft(bm, [(h + V((0, .01, .10)), X, Y, .235, .235), (h + V((0, .01, .17)), X, Y, .235, .235)], 20); part(bm, WHITE)
        pipe(PINK, [h + V((0, .03, .18)), h + V((.03, .06, .34)), h + V((.15, .08, .45)), h + V((.30, .08, .40)), h + V((.37, .06, .24))], [.215, .165, .11, .07, .04], 14); blob(WHITE, h + V((.385, .05, .16)), .068, segs=14, rings=8)
        for s in (-1, 1): blob(WHITE, h + V((s * .20, .05, .03)), (.055, .09, .10), segs=12, rings=8)
    body = join(list(parts), 'gammelmorfar' if old else 'morfar'); parts.clear()
    # skylten: egen bild
    bm = bmesh.new(); m = Matrix.Translation(V((-.575, -.43, 2.32))) @ RX(-.05); bmesh.ops.create_cube(bm, size=1.0, matrix=m @ Matrix.Diagonal((.72, .035, .72, 1)))
    s = obj('sign', bm, mat('mega_sheet'), smooth=False); uv = s.data.uv_layers.new(name='UVMap'); k = 1 if old else 0
    for p in s.data.polygons:
        front = p.normal.y < -.9
        for li in p.loop_indices:
            c = m.inverted() @ s.data.vertices[s.data.loops[li].vertex_index].co
            uv.data[li].uv = ((k * 512 + (c.x / .72 + .5) * 512) / 2048, 1 - (1280 + (.5 - c.z / .72) * 512) / 2048) if front else ((k * 512 + 8) / 2048, 1 - 1290 / 2048)
    bake_ao([body, s], .35, 20); return join([body, s], body.name)


def arch():
    """Uppblåst båge i randiga korvar, 2 bred och 1 hög (skalas i spelet). Banderollen sitter under toppen."""
    parts.clear(); n = 15
    f = lambda t: V((-math.cos(t * math.pi) * (1.0 if abs(math.cos(t * math.pi)) < 1 else 1), 0, 1.0 * math.sin(t * math.pi) ** .62))
    for i in range(n):
        a, b = i / n, (i + 1) / n; pts = [f(a + (b - a) * k / 6) for k in range(7)]; r = [.052 + .016 * math.sin(math.pi * k / 6) for k in range(7)]
        bm = bmesh.new(); tube(bm, pts, r, 14, (0, 1, 0)); part(bm, (PINK, CREAM)[i % 2])
    o = join(list(parts), 'arch'); parts.clear(); bake_ao([o], .1, 12); return o


M, G, A = old_man(False), old_man(True), arch()
export(os.path.join(ROOT, 'assets', 'models', 'hill_mega.glb'), export_animations=False)
for o in (M, G, A): o.data.calc_loop_triangles(); print('mega', o.name, len(o.data.loop_triangles))
if '--' in sys.argv: # provbild med riktiga texturer
    for n in ('mega_pal', 'mega_sheet'):
        m = mat(n); m.use_nodes = True; t = m.node_tree.nodes.new('ShaderNodeTexImage'); t.image = bpy.data.images.load(os.path.join(ROOT, 'assets', 'textures', n + '.png')); t.interpolation = 'Closest' if n == 'mega_pal' else 'Linear'
        b = next(q for q in m.node_tree.nodes if q.type == 'BSDF_PRINCIPLED'); m.node_tree.links.new(t.outputs[0], b.inputs['Base Color']); b.inputs['Roughness'].default_value = .7
    M.location.x = -1.1; G.location.x = 1.1; A.location = (0, 1.5, 0); A.scale = (2.6, 2.6, 2.9)
    s = bpy.context.scene; w = bpy.data.worlds.new('w'); s.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.55, .68, .9, 1); w.node_tree.nodes['Background'].inputs[1].default_value = .8
    l = bpy.data.objects.new('l', bpy.data.lights.new('l', 'SUN')); l.data.energy = 3; l.rotation_euler = (.8, .3, .4); s.collection.objects.link(l)
    c = bpy.data.objects.new('c', bpy.data.cameras.new('c')); c.location = (.0, -7.4, 1.9); c.rotation_euler = (1.51, 0, 0); c.data.lens = 48; s.collection.objects.link(c); s.camera = c
    s.render.engine = 'BLENDER_EEVEE' if 'BLENDER_EEVEE' in [e.identifier for e in s.render.bl_rna.properties['engine'].enum_items] else 'BLENDER_EEVEE_NEXT'
    s.render.resolution_x, s.render.resolution_y = 1400, 900; s.view_settings.view_transform = 'Standard'; s.render.filepath = sys.argv[-1]; bpy.ops.render.render(write_still=True)
