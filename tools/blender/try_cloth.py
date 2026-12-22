import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, numpy as np, sdf, body, preview, face, garments as g
bpy.ops.wm.read_factory_settings(use_empty=True); preview.stage((620, 860), .5); A = sys.argv[sys.argv.index('--') + 1:]
def mk(name, v, q, col):
    o = g.mk(name, v, q); m = bpy.data.materials.new(name); m.use_nodes = True; b = next(x for x in m.node_tree.nodes if x.type == 'BSDF_PRINCIPLED'); b.inputs['Base Color'].default_value = (*col, 1); b.inputs['Roughness'].default_value = .8; o.data.materials.append(m); return o
v, q = sdf.mesh(body.body, (-.20, -.80, .10), (.24, .80, 1.60), .010); mk('b', v, q, (.45, .30, .24)); B = face.Base(); mk('h', B.v + [.02, 0, 1.54], B.q, (.45, .30, .24)); v, q = sdf.mesh(g.boot_block, (-.2, -.45, 0), (.3, .45, .4), .012); mk('bo', v, q, (.10, .08, .07))
C = dict(tee=(.55, .55, .52), hoodie=(.14, .16, .30), jacket=(.16, .22, .10), pants=(.20, .18, .15))
for n in A: d = np.load(f'{g.CACHE}/{n}.npz'); mk(n, d['v'], d['q'], C.get(n, (.3, .3, .3)))
z = .95; preview.shot('tyg_0', (3.6, .8, 1.3), (0, 0, z), 72); preview.shot('tyg_1', (2.4, 2.8, 1.3), (0, 0, z), 72); preview.shot('tyg_2', (-3.2, -1.8, 1.3), (0, 0, z), 72)
