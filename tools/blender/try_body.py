import sys, os, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, numpy as np, sdf, body, preview, face
from skel import local, world
bpy.ops.wm.read_factory_settings(use_empty=True); preview.stage((620, 900), .5); t = time.time()
def mk(name, v, q, col=(.45, .36, .31)):
    me = bpy.data.meshes.new(name); me.from_pydata(np.asarray(v).tolist(), [], q.tolist()); me.shade_smooth(); o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o); m = bpy.data.materials.new(name); m.use_nodes = True; b = next(x for x in m.node_tree.nodes if x.type == 'BSDF_PRINCIPLED'); b.inputs['Base Color'].default_value = (*col, 1); b.inputs['Roughness'].default_value = .6; me.materials.append(m); return o
v, q = sdf.mesh(body.body, (-.20, -.80, .10), (.24, .80, 1.60), .008); mk('b', v, q); print('kropp', len(v), time.time() - t)
B = face.Base(0); mk('h', B.v + [.02, 0, 1.54], B.q)
hv, hq = sdf.mesh(lambda p: body.hand(p), (-.06, -.05, -.03), (.09, .22, .12), .0022); mk('hand', hv * [-1, 1, 1] + [3, 0, 0], hq[:, ::-1])
preview.shot('kropp_0', (4.2, 1.2, 1.2), (0, 0, .87), 85); preview.shot('kropp_1', (.1, 4.4, 1.2), (0, 0, .87), 85); preview.shot('kropp_2', (-3.9, -1.9, 1.2), (0, 0, .87), 85)
c = (3, .06, .02); preview.shot('kropp_3', (3.05, .06, .62), c, 85); preview.shot('kropp_4', (2.6, .1, -.42), c, 85); preview.shot('kropp_5', (3.5, .1, .25), c, 85); print('klar', time.time() - t)
