"""Skelettet i vila. +Y = brädans nos, +X = dit åkaren tittar (tåsidan), +Z = upp, meter."""
import math
import numpy as np
from mathutils import Vector, Matrix
V = Vector
STANCE = 0.265; ANKLE = 0.145; TOP = 0.035
THIGH = 0.43; SHIN = 0.40; UARM = 0.285; FARM = 0.265; HAND = 0.085
FOOT_YAW = math.radians(14)
F = V((1, 0, 0)); U = V((0, 0, 1))
J = {'hips': V((0, 0, 0.93)), 'spine': V((0, 0, 1.03)), 'chest': V((0, 0, 1.20)), 'neck': V((0.005, 0, 1.455)), 'head': V((0.02, 0, 1.54))}
KN = .092; F1 = .040  # knogar och fingrets första led, från handleden


def ik(a, t, l1, l2, pole):
    d = t - a; L = max(min(d.length, (l1 + l2) * 0.999), abs(l1 - l2) * 1.02 + 1e-4)
    dn = d.normalized(); p = pole - dn * pole.dot(dn); p = p.normalized() if p.length > 1e-4 else V((1, 0, 0))
    c = max(-1, min(1, (l1 * l1 + L * L - l2 * l2) / (2 * l1 * L)))
    return a + dn * l1 * c + p * l1 * math.sqrt(1 - c * c), a + dn * L


def frame(o, d, hint):
    """Benmatris: y längs benet, z mot hint."""
    y = d.normalized(); z = hint - y * hint.dot(y)
    if z.length < 1e-4: z = V((0.01, 0, 1)) - y * y.z
    z.normalize(); x = y.cross(z)
    return Matrix(((x.x, y.x, z.x, o.x), (x.y, y.y, z.y, o.y), (x.z, y.z, z.z, o.z), (0, 0, 0, 1)))


def leg_pole(sg): return V((math.cos(FOOT_YAW), math.sin(FOOT_YAW) * sg * 1.6, 0.0))


for s, sg in (('L', 1), ('R', -1)):
    J['thigh.' + s] = V((0, 0.095 * sg, 0.91)); J['foot.' + s] = V((-0.045, STANCE * sg, ANKLE))
    J['shoulder.' + s] = V((-0.01, 0.05 * sg, 1.40)); J['uarm.' + s] = V((-0.01, 0.185 * sg, 1.40))
rest = {'hips': (frame(J['hips'], U, F), .10), 'spine': (frame(J['spine'], U, F), .17), 'chest': (frame(J['chest'], J['neck'] - J['chest'], F), .255),
        'neck': (frame(J['neck'], J['head'] - J['neck'], F), .085), 'head': (frame(J['head'], U, F), .22)}
PARENT = {'hips': 'root', 'spine': 'hips', 'chest': 'spine', 'neck': 'chest', 'head': 'neck'}
ORDER = ['hips', 'spine', 'chest', 'neck', 'head']
for s, sg in (('L', 1), ('R', -1)):
    k, a = ik(J['thigh.' + s], J['foot.' + s], THIGH, SHIN, leg_pole(sg)); J['shin.' + s] = k
    rest['thigh.' + s] = (frame(J['thigh.' + s], k - J['thigh.' + s], F), THIGH); rest['shin.' + s] = (frame(k, a - k, F), SHIN)
    rest['foot.' + s] = (frame(J['foot.' + s], V((math.cos(FOOT_YAW), math.sin(FOOT_YAW) * sg, 0)), U), .17)
    rest['shoulder.' + s] = (frame(J['shoulder.' + s], J['uarm.' + s] - J['shoulder.' + s], F), .135)
    d = V((0.05, sg * 0.72, -0.69)).normalized(); el = J['uarm.' + s] + d * UARM; d2 = V((0.16, sg * 0.70, -0.69)).normalized(); wr = el + d2 * FARM
    J['farm.' + s] = el; J['hand.' + s] = wr
    rest['uarm.' + s] = (frame(J['uarm.' + s], d, -F), UARM); rest['farm.' + s] = (frame(el, d2, -F), FARM)
    h = frame(wr, d2, V((0, -sg * .7, -.7))); rest['hand.' + s] = (h, HAND)  # handflatan (z) in mot kroppen, tummen framåt
    rest['twist.' + s] = (frame(el + d2 * FARM * .5, d2, -F), FARM * .5)
    hl = lambda x, y, z: h @ V((x, y, z)); R = h.to_3x3()
    rest['fing.' + s] = (frame(hl(0, KN, 0), R @ V((0, .94, .34)), R @ V((0, -.34, .94))), F1)
    rest['fing2.' + s] = (frame(hl(0, KN + F1 * .94, F1 * .34), R @ V((0, .70, .71)), R @ V((0, -.71, .70))), .038)
    rest['thumb.' + s] = (frame(hl(-sg * .030, .030, .010), R @ V((-sg * .52, .80, .25)), R @ V((0, -.3, .95))), .055)
    PARENT.update({f'shoulder.{s}': 'chest', f'uarm.{s}': f'shoulder.{s}', f'farm.{s}': f'uarm.{s}', f'twist.{s}': f'farm.{s}', f'hand.{s}': f'farm.{s}', f'fing.{s}': f'hand.{s}', f'fing2.{s}': f'fing.{s}', f'thumb.{s}': f'hand.{s}',
                   f'thigh.{s}': 'hips', f'shin.{s}': f'thigh.{s}', f'foot.{s}': f'shin.{s}'})
    ORDER += [f'{b}.{s}' for b in ('shoulder', 'uarm', 'farm', 'twist', 'hand', 'fing', 'fing2', 'thumb', 'thigh', 'shin', 'foot')]
NP = {n: np.array(m) for n, (m, _) in rest.items()}; JN = {n: np.array(v) for n, v in J.items()}


def local(n, p): m = NP[n]; return (np.asarray(p, np.float32) - m[:3, 3].astype(np.float32)) @ m[:3, :3].astype(np.float32)
def world(n, p): m = NP[n]; return np.asarray(p) @ m[:3, :3].T + m[:3, 3]
