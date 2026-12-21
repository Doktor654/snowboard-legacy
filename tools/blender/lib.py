"""Gemensamma hjälpare för modellscripten (Blender 5.x, headless)."""
import bpy, bmesh, math
from mathutils import Vector, Matrix, noise


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def mat(name, color=(0.8, 0.8, 0.8)):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.diffuse_color = (*color, 1)
    return m


def obj(name, bm, *mats, smooth=True):
    me = bpy.data.meshes.new(name)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me); bm.free()
    for m in mats:
        me.materials.append(m)
    o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    if smooth:
        me.shade_smooth()
    return o


def loft(bm, rings, segs=16, power=2.0, cap=True):
    """rings: (center, u, v, ru, rv). Superellips, sluten i ändarna."""
    prev = None; first = None
    for c, u, v, ru, rv in rings:
        ring = []
        for i in range(segs):
            a = math.tau * i / segs
            ca, sa = math.cos(a), math.sin(a)
            x = math.copysign(abs(ca) ** (2 / power), ca); y = math.copysign(abs(sa) ** (2 / power), sa)
            ring.append(bm.verts.new(Vector(c) + Vector(u) * x * ru + Vector(v) * y * rv))
        if prev:
            for i in range(segs):
                j = (i + 1) % segs
                bm.faces.new((prev[i], prev[j], ring[j], ring[i]))
        else:
            first = ring
        prev = ring
    if cap:
        bm.faces.new(list(reversed(first))); bm.faces.new(prev)


def tube(bm, pts, radii, segs=12, up=(0, 0, 1), flat=1.0, power=2.0):
    """Rör längs punkter. radii per punkt; flat = v-radie / u-radie."""
    pts = [Vector(p) for p in pts]; rings = []
    for i, p in enumerate(pts):
        d = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        u = d.cross(Vector(up))
        if u.length < 1e-3:
            u = d.cross(Vector((1, 0, 0)))
        u.normalize(); v = u.cross(d).normalized()
        rings.append((p, u, v, radii[i], radii[i] * flat))
    loft(bm, rings, segs, power)


def ball(bm, c, r, segs=16, rings=10, rot=None):
    m = Matrix.Translation(Vector(c)) @ (rot or Matrix.Identity(4)) @ Matrix.Diagonal((*((r, r, r) if isinstance(r, (int, float)) else r), 1))
    bmesh.ops.create_uvsphere(bm, u_segments=segs, v_segments=rings, radius=1.0, matrix=m)


def box(bm, c, size, rot=None, bevel=0.0):
    m = Matrix.Translation(Vector(c)) @ (rot or Matrix.Identity(4)) @ Matrix.Diagonal((*size, 1))
    r = bmesh.ops.create_cube(bm, size=1.0, matrix=m)
    if bevel > 0:
        es = list({e for v in r['verts'] for e in v.link_edges})
        bmesh.ops.bevel(bm, geom=es, offset=bevel, segments=2, affect='EDGES', profile=0.6)


def apply_mods(o):
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(o.evaluated_get(dg))
    old = o.data; o.modifiers.clear(); o.data = me
    bpy.data.meshes.remove(old)


def remesh(o, voxel, smooth=4, tris=None):
    """Slår ihop överlappande former till en mjuk yta och glesar ut den."""
    m = o.modifiers.new('r', 'REMESH'); m.mode = 'VOXEL'; m.voxel_size = voxel
    s = o.modifiers.new('s', 'SMOOTH'); s.iterations = smooth; s.factor = 0.5
    apply_mods(o)
    if tris:
        o.data.calc_loop_triangles()
        d = o.modifiers.new('d', 'DECIMATE'); d.ratio = min(1.0, tris / max(1, len(o.data.loop_triangles)))
        apply_mods(o)
    o.data.shade_smooth()


def fbm(p, f):
    return noise.fractal(Vector(p) * f, 1.0, 2.0, 3)


def join(objs, name):
    for o in bpy.context.selected_objects:
        o.select_set(False)
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    if len(objs) > 1:
        bpy.ops.object.join()
    objs[0].name = name; objs[0].data.name = name
    return objs[0]


def bake_ao(objs, dist=0.35, samples=24):
    """Skuggning i vertexfärg med egna strålar mot alla objekt i listan."""
    from mathutils.bvhtree import BVHTree
    verts = []; polys = []
    for o in objs:
        base = len(verts); mw = o.matrix_world
        verts += [mw @ v.co for v in o.data.vertices]
        polys += [[base + i for i in p.vertices] for p in o.data.polygons]
    tree = BVHTree.FromPolygons(verts, polys)
    dirs = []
    for i in range(samples):
        z = 1 - (i + 0.5) / samples; a = i * 2.399963; r = math.sqrt(1 - z * z)
        dirs.append(Vector((r * math.cos(a), r * math.sin(a), z)))
    for o in objs:
        me = o.data; mw = o.matrix_world; nm = mw.to_3x3()
        col = me.color_attributes.get('Col') or me.color_attributes.new('Col', 'BYTE_COLOR', 'POINT')
        for v in me.vertices:
            n = (nm @ v.normal).normalized(); p = mw @ v.co + n * 0.006
            q = Vector((0, 0, 1)).rotation_difference(n); hit = 0.0
            for d in dirs:
                h = tree.ray_cast(p, q @ d, dist)
                if h[0] is not None:
                    hit += 1.0 - h[3] / dist
            c = max(0.0, 1.0 - 1.25 * hit / samples)
            col.data[v.index].color_srgb = (c, c, c, 1)


def export(path, **kw):
    bpy.ops.export_scene.gltf(filepath=path, export_format='GLB', export_yup=True, export_apply=False,
                              export_vertex_color='ACTIVE', export_all_vertex_colors=False,
                              export_materials='EXPORT', export_image_format='NONE', **kw)
