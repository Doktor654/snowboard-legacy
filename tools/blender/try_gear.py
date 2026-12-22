import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, numpy as np, preview, face, gear, body
bpy.ops.wm.read_factory_settings(use_empty=True); preview.stage((560, 560), .55); COL = dict(beanie=(.05, .05, .06), cap=(.35, .06, .05), lens=(.9, .35, .05), frame=(.02, .02, .02), foam=(.05, .05, .05), strap=(.75, .74, .70), buff=(.45, .06, .04), glove=(.10, .09, .08), glove_cuff=(.30, .28, .24), boot=(.22, .17, .12), sole=(.6, .57, .5), lace=(.7, .66, .55), hud=(.45, .30, .24)); M = {}
def add(p, off):
    v, q = np.asarray(p['v']) + off, p['q']; me = bpy.data.meshes.new('d'); me.from_pydata(v.tolist(), [], gear.fixq(q)); me.shade_smooth(); o = bpy.data.objects.new('d', me); bpy.context.scene.collection.objects.link(o); k = p['mat']
    if k not in M: m = bpy.data.materials.new(k); m.use_nodes = True; b = next(x for x in m.node_tree.nodes if x.type == 'BSDF_PRINCIPLED'); b.inputs['Base Color'].default_value = (*COL.get(k, COL['foam']), 1); b.inputs['Roughness'].default_value = .12 if k == 'lens' else .75; b.inputs['Metallic'].default_value = .6 if k == 'lens' else 0; M[k] = m
    me.materials.append(M[k])
B = face.Base(); H = dict(v=B.v, q=B.q, mat='hud')
R, U = gear.remmar(), gear.remmar(True)
for i, L in enumerate(([gear.beanie()] + gear.goggles(R['beanie']), [gear.beanie(gear.SLAPP)] + gear.goggles(U['slouch']), gear.cap(), gear.cap(True) + gear.goggles(U['cap_back']), [{**gear.buff(True), 'v': gear.buff(True)['v'] - gear.HEAD}] + gear.goggles(R['bar']), [gear.huva('oga')])):
    for p in [H] + L: add(p, np.array([0, i * 3., 0]))
for i, L in enumerate((gear.glove(), gear.glove(True), gear.boot())):
    for p in L: add(p, np.array([20, i * 3., 0]))
k = 0
for i in range(6):
    for e in ((.85, .55, .16), (.05, 1.02, .14)): preview.shot(f'gear_{k}', (e[0], e[1] + i * 3., e[2]), (0, i * 3., .10), 95); k += 1
for i, (e, c) in enumerate((((.10, .28, -.5), (0, .08, .01)), ((.10, .28, -.5), (0, .08, .01)), ((.75, .6, .30), (0, .04, .02)))): preview.shot(f'gear_{k}', (20 + e[0], i * 3. + e[1], e[2]), (20 + c[0], i * 3. + c[1], c[2]), 80); k += 1
