"""Poser på en enkel docka, för att granska stilen. -- pose pose ..."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, json, numpy as np, sdf, body, preview, face, garments as g, poses
from skel import NP, PARENT, ORDER
bpy.ops.wm.read_factory_settings(use_empty=True); preview.stage((420, 420), .55); A = sys.argv[sys.argv.index('--') + 1:]; pre = A.pop(0); D = json.load(open(A.pop(0))); D = D.get('poses', D) if isinstance(D.get('poses', 0), dict) else D
def qm(q): x, y, z, w = q; return np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)], [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])
def glob(p):
    M = {'root': np.eye(4)}
    for b in ORDER:
        L = np.linalg.inv(NP[PARENT[b]] if PARENT[b] != 'root' else np.eye(4)) @ NP[b]
        if b in p['rot']: L[:3, :3] = qm(p['rot'][b])
        if b == 'hips': h = p['hips']; L[:3, 3] = [h[0], -h[2], h[1]]
        M[b] = M[PARENT[b]] @ L
    return M
def twist(M):
    for s in 'LR':
        F, H = M['farm.' + s], M['hand.' + s]; r = np.linalg.inv(NP['farm.' + s]) @ NP['hand.' + s]; q = poses.quat((np.linalg.inv(F) @ H @ np.linalg.inv(r))[:3, :3]); t = np.degrees(2 * np.arctan2(q[1], q[3])); t = (t + 180) % 360 - 180; X = np.eye(4); X[:3, :3] = poses.rot('Y', np.array(t * .5)); M['twist.' + s] = F @ np.linalg.inv(NP['farm.' + s]) @ NP['twist.' + s] @ X
    return M
def skin(v, W, M):
    names, i, w = W; T = np.stack([M[n] @ np.linalg.inv(NP[n]) for n in names]); h = np.c_[v, np.ones(len(v))]; return (np.einsum('nkij,nj->nki', T[i], h) * w[..., None]).sum(1)[:, :3]
P = []
def part(v, q, col): P.append((np.asarray(v, float), q, body.top4(body.weights(v)), col))
if __name__ == '__main__':
    part(*sdf.mesh(body.body, (-.20, -.80, .10), (.24, .80, 1.60), .009), (.45, .30, .24)); B = face.Base(); part(B.v + [.02, 0, 1.54], B.q, (.45, .30, .24)); v, q = sdf.mesh(g.boot_block, (-.2, -.45, 0), (.3, .45, .4), .012); part(v, q, (.10, .08, .07))
    if 'kl' in A:
        A.remove('kl')
        for n, c in (('hoodie', (.14, .16, .30)), ('pants', (.20, .18, .15))): d = np.load(f'{g.CACHE}/{n}.npz'); part(d['v'], d['q'], c)
    O = []
    for v, q, w, c in P: o = g.mk('d', v, q); m = bpy.data.materials.new('m'); m.use_nodes = True; b = next(x for x in m.node_tree.nodes if x.type == 'BSDF_PRINCIPLED'); b.inputs['Base Color'].default_value = (*c, 1); b.inputs['Roughness'].default_value = .8; o.data.materials.append(m); O.append(o)
    y = np.linspace(-.78, .78, 30); xx = np.array([-1, 1]); bw = .148 * np.minimum(1, np.sqrt(np.maximum(0, 1 - np.maximum(0, (np.abs(y) - .56) / .23) ** 2.3)) + .02); bv = np.array([[a * w, b, .02 + .07 * max(0, (abs(b) - .58) / .2) ** 2 + s] for s in (0, .012) for b, w in zip(y, bw) for a in xx]); bq = [[2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2] for i in range(29)]; bq += [[60 + a for a in f] for f in bq]; o = g.mk('board', bv, bq); m = bpy.data.materials.new('m'); m.use_nodes = True; next(x for x in m.node_tree.nodes if x.type == 'BSDF_PRINCIPLED').inputs['Base Color'].default_value = (.5, .12, .08, 1); o.data.materials.append(m)
    k = 0
    for n in A:
        M = twist(glob(D[n]))
        for (v, q, w, c), o in zip(P, O): o.data.vertices.foreach_set('co', skin(v, w, M).astype(np.float32).ravel()); o.data.update()
        for e in ((3.0, 1.6, 1.25), (.5, 3.5, 1.1)) if 'grab' not in n else ((3.0, 1.6, 1.25), (-2.9, 1.3, 1.5)): preview.shot(f'{pre}_{k}', e, (0, 0, .75 if 'stoked' not in n and 'pop' not in n else .9), 58); k += 1
