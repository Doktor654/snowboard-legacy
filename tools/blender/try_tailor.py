import sys, os, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, numpy as np, sdf, body, preview, face, garments as g, gear, tailor
bpy.ops.wm.read_factory_settings(use_empty=True); preview.stage((620, 860), .5); A = sys.argv[sys.argv.index('--') + 1:]; pre = A.pop(0)
COL = dict(under=(.42, .42, .38) if 'tee' in A else (.10, .12, .24), jacket=(.10, .15, .06), pants=(.13, .11, .09), cord=(.8, .78, .7), metal=(.5, .5, .52), zip=(.02, .02, .02), hud=(.45, .30, .24), boot=(.22, .17, .12), sole=(.6, .57, .5), lace=(.7, .66, .55), glove=(.06, .055, .05), glove_cuff=(.2, .18, .15)); M = {}
def add(p):
    k = p['mat']; k = A[0] if k == 'same' and A[0] != 'tee' and A[0] != 'hoodie' else ('under' if k == 'same' else k); me = bpy.data.meshes.new('d'); me.from_pydata(np.asarray(p['v'], float).tolist(), [], gear.fixq(p['q'])); me.shade_smooth(); o = bpy.data.objects.new('d', me); bpy.context.scene.collection.objects.link(o)
    if k not in M: m = bpy.data.materials.new(k); m.use_nodes = True; b = next(x for x in m.node_tree.nodes if x.type == 'BSDF_PRINCIPLED'); b.inputs['Base Color'].default_value = (*COL[k], 1); b.inputs['Roughness'].default_value = .8; M[k] = m
    me.materials.append(M[k])
from skel import NP, world
v, q = sdf.mesh(body.body, (-.20, -.80, .10), (.24, .80, 1.60), .010); add(dict(v=v, q=q, mat='hud')); B = face.Base(); add(dict(v=B.v + gear.HEAD, q=B.q, mat='hud'))
for p in gear.boot(): x = world('foot.L', p['v']); add({**p, 'v': x}); add({**p, 'v': x * [1, -1, 1], 'q': p['q'][:, ::-1]})
for n in A:
    t = time.time(); P = tailor.TOPS[n](); print(n, len(P), sum(len(p['q']) for p in P) * 2, round(time.time() - t, 1))
    cur = n
    for p in P: add({**p, 'mat': {'tee': 'under', 'hoodie': 'under'}.get(n, n) if p['mat'] == 'same' else p['mat']})
z = .95
preview.shot(pre + '_0', (3.6, .8, 1.3), (0, 0, z), 72); preview.shot(pre + '_1', (2.4, 2.8, 1.3), (0, 0, z), 72); preview.shot(pre + '_2', (-3.2, -1.8, 1.5), (0, 0, z), 72); preview.shot(pre + '_3', (2.0, .7, 1.55), (0, 0, 1.25), 95)
