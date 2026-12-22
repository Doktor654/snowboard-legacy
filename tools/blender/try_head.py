import sys, os, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lib import *; import numpy as np; import sdf, face, hair, preview
reset(); preview.stage((640, 720), .42); t = time.time(); n = sys.argv[sys.argv.index('--') + 1]; BALD = 'bald' in sys.argv; TAG = n
def mk(name, v, q, col, mat):
    me = bpy.data.meshes.new(name); me.from_pydata(v.tolist(), [], q.tolist()); me.shade_smooth(); o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o); o.data.materials.append(mat)
    a = me.color_attributes.new('C', 'FLOAT_COLOR', 'POINT'); a.data.foreach_set('color', np.concatenate([col, np.ones((len(v), 1))], 1).astype(np.float32).ravel()); return o
def nmat(n, rough, sss=0):
    m = bpy.data.materials.new(n); m.use_nodes = True; b = next(x for x in m.node_tree.nodes if x.type == 'BSDF_PRINCIPLED'); b.inputs['Roughness'].default_value = rough
    a = m.node_tree.nodes.new('ShaderNodeVertexColor'); a.layer_name = 'C'; m.node_tree.links.new(a.outputs[0], b.inputs['Base Color'])
    if sss: b.inputs['Subsurface Weight'].default_value = sss; b.inputs['Subsurface Radius'].default_value = (.01, .004, .002); b.inputs['Subsurface Scale'].default_value = .35
    return m
skin, wet, hmat, cloth = nmat('skin', .52, .15), nmat('eye', .08), nmat('hair', .5), nmat('cloth', .9)
n, _, ST = n.partition('+'); F = face.person(n); F = {**F, 'hair': ST or F['hair']}; n = TAG; B = face.Base(); W = lambda v: face.warp(F, v)
mk('head', W(B.v), B.q, face.skin(F, B) if not BALD else np.tile([.45, .36, .31], (len(B.v), 1)), skin)
C = np.array([67.25, 26.65, 104.54]) * .001; R = .01283; look = face.un(np.array([[.0125, .0010, -.0011]]))[0]
for sg in (1, -1):
    ev, eq = sdf.mesh(lambda p: sdf.ball(p, C, R), C - R - .002, C + R + .002, .00055); d = face.un(ev - C); a = np.degrees(np.arccos(np.clip(d @ look, -1, 1))); s = face.smooth; I = 25.0; ir = np.array(F['iris']); up = (ev[:, 2] - C[2]) / R
    ec = np.tile([.72, .68, .64], (len(ev), 1)); ic = ir * (.50 + 1.0 * (a / I) ** 1.6)[:, None]; mx = lambda x, y, t: x * (1 - t[:, None]) + np.asarray(y) * t[:, None]; ec = mx(ec, ic, s(I + 1, I - 1, a)); ec = mx(ec, ir * .10, s(3.2, 1.0, np.abs(a - I + .5))); ec = mx(ec, [.003] * 3, s(11.5, 10.0, a)); ec = ec * (1 - .60 * s(.08, .26, up))[:, None]
    hl = np.linalg.norm(d - face.un(look + np.array([0, .13, .13])), axis=1); ec = mx(ec, [1, 1, 1], s(.075, .055, hl)); ev[:, 1] *= sg; mk('eye', W(ev), eq if sg > 0 else eq[:, ::-1], ec, wet)
lv, lq, lc = hair.lashes(F, B); mk('lash', W(lv), lq, lc, nmat('lash', .7))
tex = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'shots', 'blender', 'hairtex.png'); im = bpy.data.images.load(os.path.abspath(tex)); im2 = bpy.data.images.load(os.path.abspath(tex.replace('hairtex', 'strands')))
def hmk(h):
    m = nmat('hair', .62); nt = m.node_tree; b = next(x for x in nt.nodes if x.type == 'BSDF_PRINCIPLED'); at = next(x for x in nt.nodes if x.type == 'VERTEX_COLOR'); t = nt.nodes.new('ShaderNodeTexImage'); t.image = im2 if h.get('alpha') else im; mx = nt.nodes.new('ShaderNodeVectorMath'); mx.operation = 'MULTIPLY'; t.extension = 'REPEAT'; s2 = nt.nodes.new('ShaderNodeVectorMath'); s2.operation = 'SCALE'; s2.inputs['Scale'].default_value = 1.35; b.inputs['Specular IOR Level'].default_value = .18
    if h.get('alpha'): nt.links.new(t.outputs[1], b.inputs['Alpha'])
    nt.links.new(at.outputs[0], mx.inputs[0]); nt.links.new(t.outputs[0], mx.inputs[1]); nt.links.new(mx.outputs[0], s2.inputs[0]); nt.links.new(s2.outputs[0], b.inputs['Base Color'])
    o = mk('hair', W(h['v']), h['q'], h['col'], m); me = o.data; uv = me.uv_layers.new(name='UV'); li = np.empty(len(me.loops), int); me.loops.foreach_get('vertex_index', li); uv.data.foreach_set('uv', h['uv'][li].astype(np.float32).ravel()); me.normals_split_custom_set_from_vertices(h['n'].tolist())
for h in [] if BALD else hair.brows(F, B) + hair.build(F, B, F['hair']) + (hair.beard(F, B, F['beard']) if F['beard'] else []):
    if h: hmk(h); pass
k = F['neck']
def tee(p):
    q = np.abs(np.asarray(p, np.float32) * np.array([0, 1, 0], np.float32)) + np.asarray(p, np.float32) * np.array([1, 0, 1], np.float32); b = sdf.ell(q, (-.030, 0, -.215), (.105, .165, .115)); b = sdf.smin(b, sdf.cap(q, (-.035, .06, -.115), (-.03, .185, -.155), .042, .055), .05); b = sdf.sub(b, sdf.cap(q, (-.034, 0, -.13), (-.014, 0, .05), .058 * k, .058 * k), .006)
    b = sdf.smin(b, sdf.ell(q, (-.070, 0, -.135), (.050, .120, .060)), .04); ring = np.hypot(np.hypot((q[:, 0] + .024) / 1.10, q[:, 1]) - .059 * k, q[:, 2] + .088 + .32 * (q[:, 0] + .03)) - .0065; return np.maximum(sdf.smin(b, ring, .004), -.24 - q[:, 2])
tv, tq = sdf.mesh(tee, (-.15, -.26, -.245), (.10, .26, -.03), .004); tv = tv + np.array([.004, 0, .052]); mk('tee', tv, tq, np.tile([.030, .032, .036], (len(tv), 1)), cloth)
for i, (e, g) in enumerate((((1.05, .10, .10), (0, 0, .088)), ((.80, .70, .12), (0, 0, .075)), ((.02, 1.06, .10), (0, 0, .075)))): preview.shot(f'head_{n}_{i}', e, g, 92)
preview.shot(f'head_{n}_6', (.70, .12, .085), (.05, 0, .075), 170); preview.shot(f'head_{n}_7', (.55, .45, .085), (.05, .01, .075), 170)
if BALD: preview.shot(f'head_{n}_3', (-.75, .75, .12), (0, 0, .088), 92); preview.shot(f'head_{n}_4', (.10, .55, .11), (-.012, .06, .095), 190); preview.shot(f'head_{n}_5', (.42, .38, .11), (-.005, .06, .092), 190)
print('klar', n, sum(len(h['q']) * 2 for h in hair.build(F, B, F['hair'])) if not BALD else 0, round(time.time() - t, 1))
