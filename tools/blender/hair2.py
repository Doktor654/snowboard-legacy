"""Snowboardfrisyrer med krull i nacken. Kör: blender -b -P tools/blender/hair2.py [-- namn ...] -> assets/models/hair2.glb
Varje lock är en enda bit: kammas längs skallen till en släpphöjd och svänger sedan ut i en krull.
Samma lockar byggs en gång till med mössa på (formen hat): då släpper de under mössans kant och krullen viker sig ut runt den."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, numpy as np
import sdf, face, gear, hair, build_rider as br
from hair import un, line, scatter, rim
from gear import HEAD
from lib import reset
sm = face.smooth
HC = np.array([1.24] * 3) * .95
STYLES = ['backslick', 'mittbena', 'surf', 'hockey']
tilt = lambda v: gear.tilt(v, gear.HA, gear.HC).astype(float)


def comb(B, p, flow, height, stop, lmax, K, ds=.0032):
    """Kammar från rötterna p längs flow(q, s) på avståndet height(q, s) från skallen tills stop(q, s). -> [lock, K, 3], uppåt, längd."""
    n = len(p); q = p.copy(); end = np.full(n, -1); Q, N = [], []; m = int(np.max(lmax) / ds) + 1
    for i in range(m):
        s = np.full(n, i * ds); d, nn = B.dist(q); q = q + nn * (height(q, s) - d)[:, None]; Q.append(q.copy()); N.append(nn)
        done = (stop(q, s) & (i > 5)) | (s >= lmax); end = np.where((end < 0) & done, i, end)
        if (end >= 0).all(): break
        v = flow(q, s); v = v - nn * (v * nn).sum(1)[:, None]; q = q + un(v) * ds
    Q, N = np.stack(Q, 1), np.stack(N, 1); end = np.where(end < 0, len(Q[0]) - 1, end); P = np.zeros((n, K, 3)); U = np.zeros((n, K, 3)); u = np.linspace(0, 1, K)
    for i in range(n):
        for j in range(3): x = u * end[i]; P[i, :, j] = np.interp(x, np.arange(Q.shape[1]), Q[i, :, j]); U[i, :, j] = np.interp(x, np.arange(Q.shape[1]), N[i, :, j])
    return P, un(U), end * ds


def krull(P, U, side, L, phi, K, pitch=0., shrink=.45, down=.5, fall=0., start=0.):
    """Fortsätter varje lock i en båge ut från huvudet: phi radianer på längden L, vriden åt sidan med side (radianer), start = hur mycket utåt den pekar från början, pitch = glider i sidled per meter."""
    t = un(P[:, -1] - P[:, -2]); down = (down * np.ones(len(P)))[:, None]; t = un(t * (1 - down) + np.array([0, 0, -1.]) * down); o = U[:, -1] * [1, 1, .15]; o = un(o - t * (o * t).sum(1)[:, None]); b = np.cross(t, o); o = o * np.cos(side)[:, None] + b * np.sin(side)[:, None]; ax = np.cross(t, o)
    k = np.linspace(0, 1, K + 1)[None]; start = (start * np.ones(len(P)))[:, None]; f = start + (phi[:, None] - start) * ((1 - shrink) * k + shrink * k ** 2); d = np.cos(f)[..., None] * t[:, None] + np.sin(f)[..., None] * o[:, None] + (np.asarray(pitch) * np.ones(len(P)))[:, None, None] * ax[:, None] + np.array([0, 0, -1.]) * fall
    m = .5 * (d[:, 1:] + d[:, :-1]); C = P[:, -1:] + np.cumsum(m, 1) * (L / K)[:, None, None]; Uc = -np.sin(f)[:, 1:, None] * t[:, None] + np.cos(f)[:, 1:, None] * o[:, None]
    P = np.concatenate([P, C], 1); U = np.concatenate([U, Uc], 1); g = np.r_[np.zeros(U.shape[1] - K), np.linspace(1 / K, 1, K)]
    for _ in range(2): P[:, 1:-1] = .5 * P[:, 1:-1] + .25 * (P[:, :-2] + P[:, 2:]); U[:, 1:-1] = .5 * U[:, 1:-1] + .25 * (U[:, :-2] + U[:, 2:])
    return P, un(U), g


def lockar(P, U, wid, thick, tone, prof, g=None, sides=7, ridge=.13, rund=.75, mork=.52):
    """Tjocka lockar med linsformat tvärsnitt. g = 0 på huvudet, 0-1 längs krullen: där är de runda och ljusa på utsidan."""
    n, K = P.shape[:2]; g = np.zeros(K) if g is None else g; f = sm(0, .35, g)[None, :, None]; M = sides + 1; t = un(np.gradient(P, axis=1)); s = un(np.cross(t, U)); u = un(np.cross(s, t)); a = np.arange(M) / sides * 2 * np.pi; k = np.linspace(0, 1, K)
    pr = np.interp(k, *prof)[None, :, None]; ca, sa = np.cos(a)[None, None], np.sin(a)[None, None]; rg = 1 + ridge * np.cos(3 * a + .6) * (np.sin(a) > -.2); w = wid[:, None, None] * pr; h = thick[:, None, None] * pr ** .6 * (1 + f * .45); h = np.minimum(h, w * 1.1)
    v = P[:, :, None] + s[:, :, None] * (ca * rg * w)[..., None] + u[:, :, None] * (np.sign(sa) * np.abs(sa) ** .85 * rg * h)[..., None]
    nn = un(s[:, :, None] * (ca * h / np.maximum(w, 1e-5))[..., None] * 1.6 + u[:, :, None] * (sa * .9)[..., None] + (rund * (1 - f))[..., None] * U[:, :, None])
    i, j = np.meshgrid(np.arange(K - 1), np.arange(sides), indexing='ij'); q = np.stack([i * M + j, (i + 1) * M + j, (i + 1) * M + j + 1, i * M + j + 1], -1).reshape(-1, 4)
    uv = np.stack([np.broadcast_to((np.arange(n) * .37 % 1)[:, None, None] + a[None, None] / (2 * np.pi) * .5, (n, K, M)), np.broadcast_to(1 - k[None, :, None], (n, K, M))], -1)
    c = (mork + (1.08 - mork) * sm(0, .35, k))[None, :, None] * ((.60 + .40 * sm(-.6, .7, sa)) * (1 - f) + (1.10 - .42 * sm(-.3, .9, sa)) * f) * (1 + tone)[:, None, None] * np.ones((n, K, M))
    return dict(v=v.reshape(-1, 3), q=(q[None] + (np.arange(n) * K * M)[:, None, None]).reshape(-1, 4), uv=uv.reshape(-1, 2), col=np.clip(HC * c.reshape(-1, 1), 0, 1), n=nn.reshape(-1, 3), g=np.broadcast_to(g[None, :, None], (n, K, M)).reshape(-1), tipk=np.broadcast_to(sm(.45, .9, k)[None, :, None], (n, K, M)).reshape(-1), dim=(n, K, M, int((g == 0).sum()) - 1))


def slingor(P, U, wid, thick, tone, prof, seed, per=1, w=.7):
    """Tunna strån ovanpå lockarna, bara där de ligger mot huvudet."""
    d = hair.wisps(P, U, wid, thick, tone, HC, prof, np.random.default_rng(seed), per=per, ext=.02, w=w, splay=.001); n = per * len(P); K = len(d['v']) // 3 // n; d['g'] = np.zeros(len(d['v'])); d['dim'] = (n, K, 3, K - 1); k = np.linspace(0, 1, K); d['tipk'] = np.broadcast_to((sm(.45, .9, k) * .6)[None, :, None], (n, K, 3)).reshape(-1); return d


def inne(L, fri=False):
    """Lockarna som göms helt av en mössa. fri = undantagen."""
    for d in L: d['fri'] = fri
    return L


def skal(B, thick, col=.62, fuzz=False):
    d = hair.shell(B, thick, HC * col, hair.FLAT if fuzz else hair.UV, fuzz); d['g'] = np.zeros(len(d['v'])); d['skal'] = True; return d


edge = lambda p: sm(-.001, .007, line(p) + .0016 * sdf.value_noise(p, 300, 5))
KP = ([0, .06, .30, .62, .84, 1], [.40, .85, 1, .95, .62, .06])  # lockens bredd längs hela längden


def slapp(zr, hat, under):
    """Släpphöjd: utan mössa vid z = zr, med mössa också strax under kanten (under = hur långt)."""
    return (lambda q, s: q[:, 2] < zr) if not hat else (lambda q, s: (q[:, 2] < zr) & (tilt(q)[:, 2] < -.033 - under))


def bakkeps(v):
    """1 = innanför den bakvända kepsen, som sitter rakare än de andra mössorna."""
    return sm(-.018, -.013, gear.tilt(v, gear.HA * .7, gear.HC).astype(float)[:, 2])


def tak(q, h, hat):
    """Med mössa ligger håret platt tills det kommit ut under kanten."""
    if not hat: return h
    h = np.minimum(h, .0024 + .5 * np.clip(-.030 - tilt(q)[:, 2], 0, .1)); return h if hat != 'bak' else h - (h + .004) * bakkeps(q)


def kort(hat, zr, r):
    """De kammade lockarna slutar ovanför krullen. Med mössa slutar de inne i den, så att bara krullen syns."""
    return (lambda q, s: q[:, 2] < zr) if not hat else (lambda q, s: tilt(q)[:, 2] < -.016 - .003 * r)


def tofs(B, rng, az, z0, zr, hat, bredd=.0125, L=(.085, .105), phi=(3.9, 5.0), h0=.0145, under=.002, down=.45, ut=1.15, bak=.40, fall=0., K1=8, K2=15, sida=1., hs=.85, hl=.68, st=.45):
    """Stora krull i nacken. az = grader från rakt fram, z0 = rot, zr = släpphöjd. De i mitten viker sig åt sidorna, de vid öronen bakåt."""
    n = len(az); a = np.radians(az); r = rng.random((n, 6)); p = B.out(np.stack([np.cos(a), np.sin(a), (np.broadcast_to(z0, n) - .112) / .085], 1)); sg = np.where(np.sin(a) >= 0, 1., -1.)
    P, U, _ = comb(B, p, lambda q, s: np.stack([-.15 + 0 * s, -q[:, 1] * 1.5, -1 + 0 * s], 1), lambda q, s: tak(q, .004 + (h0 - .004) * sm(0, .025, s), hat), slapp(zr + .008 * (r[:, 0] - .5), hat, under + .005 * r[:, 0]), np.full(n, .20), K1)
    mitt = sm(120, 165, np.abs(az)); side = sg * (ut * mitt * np.where(np.arange(n) % 2, 1., .30) - bak * (1 - mitt)) * (np.abs(az) < 175) + .35 * (r[:, 1] - .5)
    ph = phi[0] + (phi[1] - phi[0]) * r[:, 2]; sk = sm(126, 150, np.abs(az)) if hat == 'bak' else np.zeros(n); liten = sida + (1 - sida) * sm(98, 126, np.abs(az)); ph = ph * (.35 + .65 * liten); P, U, g = krull(P, U, side, (L[0] + (L[1] - L[0]) * r[:, 3]) * liten * (hl if hat else 1) * (1 - .55 * sk), ph * (.92 if hat else 1) * (1 - .62 * sk), K2, pitch=.12 * sg * (r[:, 4] - .2), shrink=.40, down=down, fall=fall * .5 if hat else fall, start=(hs if hat else st) * (1 - sk))
    W = bredd * (.82 + .36 * r[:, 5]) * (.6 + .4 * liten); return lockar(P, U, W, W * .50, .12 * (r[:, 4] - .5) * 2, ([0, .18, .45, .75, .92, 1], [.12, .85, 1, .80, .42, .05]), g, sides=8, ridge=.16, mork=.62)


def build(B, st, hat=False):
    rng = np.random.default_rng(11)
    if st == 'backslick':
        a = rim(B, 60, 17); a = a[np.argsort(a[:, 1])]; a2 = B.out(un(a - [-.004, 0, .112]) + [-.12, 0, .10]) + [0, .004, 0]; sd_ = np.concatenate([B.out(np.stack([x, np.full(5, s * .95), z], 1)) for s in (1, -1) for x, z in ((np.linspace(.42, -.30, 5), np.linspace(.22, .16, 5)), (np.linspace(.55, -.40, 5), np.linspace(.44, .36, 5)))])
        p = np.vstack([a, a2, sd_]); n = len(p); r = rng.random((n, 8)); w = r[:, 0] - .5
        def flow(q, s):
            x, z = q[:, 0] + .008, q[:, 2] - .105; R = np.hypot(x, z) + 1e-6; side = sm(.044, .064, np.abs(q[:, 1])) * sm(-.050, -.020, q[:, 0]); f = np.stack([-z / R, -.9 * q[:, 1] / .08 * sm(-.03, -.09, q[:, 0]) * .25 + w * .16, x / R], 1)
            return f * (1 - side)[:, None] + np.array([-1, 0, -.10]) * side[:, None]
        H = .0075 + .0060 * r[:, 1]
        h = lambda q, s: tak(q, -.003 + (H + .003 + .0050 * np.exp(-((q[:, 0] - .040) / .035) ** 2) * sm(.13, .17, q[:, 2])) * sm(0, .030, s) ** .6, hat)
        P, U, _ = comb(B, p, flow, h, kort(hat, .086 + .016 * (r[:, 2] - .5), r[:, 2]), np.full(n, .34), 15)
        sg = np.sign(P[:, -1, 1]); W = .0105 * (.80 + .4 * r[:, 5]); T = .0046 + .0016 * r[:, 6]; tone = .13 * (r[:, 1] - .5) * 2
        P2, U2, g = krull(P, U, .5 * sg * (r[:, 4] - .3), (.018 + .010 * r[:, 7]) * (.4 if hat else 1), 1.0 + .6 * r[:, 3], 4)
        return [skal(B, lambda p, n: edge(p) * (.0022 + .0050 * sm(.0, .02, line(p))), .60), *inne([lockar(P2, U2, W, T, tone, KP, g, sides=6), slingor(P, U, W, T, tone, ([0, .1, .8, 1], [.5, 1, 1, .8]), 5, 1)]),
                tofs(B, rng, np.array([-114, -131, -148, -166, 174, 157, 140, 122]), .124, .090, hat, L=(.104, .132), bredd=.0140), tofs(B, rng, np.array([-122, -139, -157, 180, 166, 149, 131, 114]), .100, .070, hat, L=(.080, .105), under=.009, st=.15, hs=.35, hl=.95, bredd=.0115, h0=.010)]
    if st == 'mittbena':  # luftiga gardiner: långa ojämna slingor fram, uppbrutna sidor så att örat syns, krull i nacken
        px = .002; t = np.linspace(.93, -1.15, 19); rows = [B.out(np.stack([np.sin(t + o), np.full(19, (px + s * off) / .095), np.cos(t + o)], 1)) for s in (1, -1) for o, off in ((0, .0045), (.05, .015))]; p = np.concatenate(rows); kn = np.tile(np.arange(19) // 2, 4) + 20 * (np.arange(76) // 38); kv = line(p) > -.004; p, kn = p[kv], kn[kv]
        n = len(p); r = rng.random((n, 8)); rk = np.random.default_rng(4).random((40, 3)); rk[:, 1] = (np.arange(40) * .382 + .25 * rk[:, 1]) % 1; rk = rk[kn]; w = .35 * (r[:, 0] - .5) + 2.0 * (rk[:, 0] - .5); sd = np.where(p[:, 1] > px, 1., -1.); fr = sm(.050, .066, p[:, 0]); mal = np.stack([.051 - .55 * (.092 - p[:, 0]), sd * .060, .108 + 0 * fr], 1)
        def flow(q, s):
            tp = sm(.125, .185, q[:, 2]); b = sm(-.02, -.08, p[:, 0]); f = np.stack([-.75 * b * tp - .20 * (1 - tp), sd * (1.1 * tp + .02) * (1 - .55 * b) + w * .16, -.12 - 1.0 * (1 - tp)], 1)
            k = (sm(.018, .060, s) * fr)[:, None]; g = un(mal - q) * sm(.106, .122, q[:, 2])[:, None] + np.array([-.15, 0, -1.]) * (1 - sm(.106, .122, q[:, 2]))[:, None]; f0 = np.stack([.25 * fr + (1 - fr) * f[:, 0], (1 - fr) * f[:, 1] + fr * sd, (1 - fr) * f[:, 2] - .50 * fr], 1); return f0 * (1 - k) + g * k
        H = .0090 + .0055 * rk[:, 0] + .0020 * r[:, 1]
        h = lambda q, s: tak(q, -.003 + (H + .003 + .0110 * fr * np.sin(np.pi * np.clip(s / .11, 0, 1)) + .0065 * np.sin(np.pi * np.clip(s / .065, 0, 1))) * sm(-.002, .024, s) ** .6, hat)
        fram = fr > .5; sid = (~fram) & (p[:, 0] > -.040); lag = (~fram) & (~sid) & (rk[:, 2] > .55)
        z1 = np.where(fram, .062 + .046 * rk[:, 1], np.where(sid, .086 + .050 * rk[:, 1], np.where(lag, .126, .092))) + .007 * (r[:, 2] - .5); ls, lk = slapp(z1, hat, .002 * r[:, 2]), kort(hat, z1, r[:, 2])
        P, U, _ = comb(B, p, flow, h, lambda q, s: np.where(fram, ls(q, s), lk(q, s)), np.full(n, .30), 17)
        ut = sid | lag; sg = np.sign(P[:, -1, 1]); W = .0110 * (.80 + .4 * r[:, 5]) * np.where(fram | ut, 1.28, 1.); T = .0044 + .0014 * r[:, 6]; tone = .13 * (r[:, 1] - .5) * 2
        P2, U2, g = krull(P, U, np.where(fram, -sg * (.25 + .4 * r[:, 4]), .5 * sg * (r[:, 4] - .3) - .5 * sg * sid), np.where(fram, .040 + .022 * r[:, 7], (.018 + .010 * r[:, 7] + .016 * ut) * (.4 if hat else 1)), np.where(fram, 1.5 + .7 * r[:, 3], 1.0 + .6 * r[:, 3] + .5 * ut), 8, shrink=.35)
        bas = skal(B, lambda p, n: edge(p) * .0058 * (1 - .7 * np.exp(-((p[:, 1] - px) / .0028) ** 2) * sm(.143, .16, p[:, 2]) * sm(-.085, -.05, p[:, 0])), .60); bas['col'] = bas['col'] * (1 - .55 * np.exp(-((bas['v'][:, 1] - px) / .006) ** 2) * sm(.14, .155, bas['v'][:, 2]))[:, None]
        return [bas, *inne([lockar(P2, U2, W, T, tone, KP, g, sides=6), slingor(P, U, W, T, tone, ([0, .1, .8, 1], [.5, 1, 1, .8]), 5, 1)], fram),
                tofs(B, rng, np.array([-113, -130, -148, -165, 174, 158, 141, 124, 108]), .128, .092, hat, L=(.100, .130), h0=.0165, sida=.42, bredd=.0140), tofs(B, rng, np.array([-120, 180, -139, -157, 166, 149, 131, 115]), .105, .072, hat, L=(.080, .105), under=.009, st=.15, hs=.35, hl=.95, bredd=.0115, h0=.011, sida=.55)]
    if st == 'surf':  # rufsigt och uppskavt, sidbena, toppar som viker sig ut på alla höjder
        CR = np.array([-.040, -.014, .19]); a = rim(B, 58, 13); p = np.vstack([a, scatter(B, 1500, 7, lambda p: (line(p) > .006) & (p[:, 2] > .100), .0215)]); n = len(p); r = rng.random((n, 8)); w = r[:, 0] - .5; fr = sm(.0, .06, p[:, 0]); dc = p - CR; dc[:, 2] = 0; dc = un(dc + (r[:, 1:4] - .5) * [.03, .03, 0]); hop = np.where(p[:, 1] > -.022, 1., -1.)
        def flow(q, s):
            tp = sm(.120, .182, q[:, 2]); return np.stack([dc[:, 0] * (tp + .12) * (1 - .8 * fr) + .10 * fr - .75 * fr * sm(.02, .055, s), dc[:, 1] * (tp + .08) * (1 - fr) + hop * fr * (.9 * tp + .1) + .45 * np.cos(s * 85 + r[:, 6] * 6.3) + w * .3, -.12 - (1.0 - .35 * fr) * (1 - tp)], 1)
        H = .0110 + .0065 * r[:, 1] + .004 * fr
        h = lambda q, s: tak(q, -.003 + (H + .003 + .0032 * np.sin(s * 85 + r[:, 6] * 6.3 + 1.2)) * sm(-.002, .022, s) ** .6, hat)
        P, U, _ = comb(B, p, flow, h, (lambda k: lambda q, s: k(q, s) | ((q[:, 0] > (.028 if not hat else 9.)) & (q[:, 2] < .116 + .02 * r[:, 2])))(kort(hat, .092 + .014 * (r[:, 2] - .5), r[:, 2])), .070 + .050 * r[:, 3] - .012 * fr, 13); lag = sm(.150, .112, P[:, -1, 2])
        sg = np.where(P[:, -1, 1] >= 0, 1., -1.); W = .0140 * (.78 + .45 * r[:, 5]); T = .0050 + .0014 * r[:, 6]; tone = .15 * (r[:, 1] - .5) * 2
        P2, U2, g = krull(P, U, 1.2 * (r[:, 4] - .5), (.018 + (.018 + .018 * r[:, 7]) * lag) * (.4 if hat else 1), .25 + (1.5 + 1.2 * r[:, 3]) * lag, 7, shrink=.3, down=.45 * lag)
        return [skal(B, lambda p, n: edge(p) * .0065, .60), *inne([lockar(P2, U2, W, T, tone, KP, g, sides=6), slingor(P, U, W, T, tone, ([0, .1, .8, 1], [.5, 1, 1, .8]), 5, 1)]),
                tofs(B, rng, np.array([-82, -99, -116, -133, -150, -167, 172, 156, 139, 121, 105, 89]), .128, .094, hat, L=(.092, .122), phi=(3.4, 4.8), h0=.0165, sida=.45, bredd=.0145), tofs(B, rng, np.array([-107, -125, 180, -142, -160, 164, 147, 130, 113, 97]), .108, .074, hat, L=(.070, .095), phi=(3.0, 4.6), under=.009, st=.15, hs=.35, hl=.95, bredd=.0120, h0=.012, sida=.55)]
    if st == 'hockey':  # korta sidor, tjocka korkskruvar på hjässan och en stor lockig svans i nacken
        zt = lambda p: .150 + .012 * sm(.0, -.08, p[:, 0]) - .050 * sm(-.045, -.075, p[:, 0]); a = rim(B, 46, 9); p = np.vstack([a, scatter(B, 2200, 5, lambda p: (p[:, 2] > zt(p)) & (line(p) > .004), .0165)]); n = len(p); r = rng.random((n, 8)); fr = sm(-.01, .07, p[:, 0]); dc = p - [-.040, .004, .19]; dc[:, 2] = 0; dc = un(dc + (r[:, 1:4] - .5) * [.05, .05, 0]); bk = sm(-.03, -.07, p[:, 0])
        flow = lambda q, s: np.stack([dc[:, 0] + .4 * fr, dc[:, 1], -.4 * (1 - sm(.120, .182, q[:, 2]))], 1)
        P, U, _ = comb(B, p, flow, lambda q, s: tak(q, -.002 + (.0125 + .004 * r[:, 1]) * sm(-.002, .014, s) ** .7, hat), lambda q, s: s > .5, .020 + .010 * r[:, 2], 6)
        P2, U2, g = krull(P, U, np.where(r[:, 3] < .5, -1, 1) * (.5 + .7 * r[:, 4]), .046 + .016 * r[:, 5], 4.6 + 1.6 * r[:, 6], 13, pitch=.35 * np.where(r[:, 3] < .5, -1, 1), shrink=.2, down=.25); W = .0088 * (.85 + .35 * r[:, 7])
        kl = ([0, .12, .5, .8, 1], [.6, 1, 1, .8, .12]); T3 = dict(phi=(5.6, 7.6), fall=.20)
        return [skal(B, lambda p, n: edge(p) * (.0024 + .0075 * sm(-.006, .018, p[:, 2] - zt(p)) + .004 * sm(-.045, -.07, p[:, 0])), .62, True), *inne([lockar(P2, U2, W, W * .62, .15 * (r[:, 1] - .5) * 2, kl, g, ridge=.10)]),
                tofs(B, rng, np.array([-122, -139, -156, -173, 170, 153, 136, 119]), .118, .090, hat, L=(.115, .145), h0=.013, bredd=.0110, hl=.66, K2=20, **T3), tofs(B, rng, np.array([-130, -147, -165, 178, 161, 144, 128]), .100, .076, hat, L=(.100, .125), under=.007, st=.15, hs=.35, hl=.80, bredd=.0105, h0=.010, K2=20, **T3)]
    return []


def fri(m):
    """Vilka lockar som släpper nedanför mössans kant: bara deras krull får synas utanpå den."""
    N, K, M, j = m['dim']; return np.repeat(np.broadcast_to(m.get('fri', True), N), K * M)


def bygg(rig, B, st, RE):
    A, H, S = build(B, st), build(B, st, True), build(B, st, 'bak'); O = []; SH = dict(hat=[], hat_bak=[], strap=[], strap_up=[])
    for h, m, m2 in zip(A, H, S):
        v = h['v']; assert len(v) == len(m['v']); d, n = B.dist(v)
        if h.get('skal'): be = tilt(v)[:, 2] + .022; ca = be - .010; lim = .0009 + np.clip(-be - .014, 0, .2) * .55; hv = v - n * (np.maximum(d - lim, 0) * sm(.085, .03, -be))[:, None]
        else: hv = m['v']; be = tilt(hv)[:, 2] + .022; ca = be - .010; k = m['g'] > 0; f_ = fri(m); be, ca = (np.where(f_, np.where(k, np.minimum(x, -.010), x), .02) for x in (be, ca))
        SH['hat'].append(hv + HEAD); SH['hat_bak'].append(v + (-n * (.0035 * bakkeps(v))[:, None] if h.get('skal') else m2['v'] - m['v']) + HEAD)  # läggs ovanpå hat: under den bakvända kepsens skärm
        for nm, rem in (('strap', RE[0]), ('strap_up', RE[1])):
            sv = gear.strap_press(v, rem)
            if 'dim' in h:  # krullen följer med roten i stället för att plattas
                N, K, M, j = h['dim']; D = (sv - v).reshape(N, K, M, 3); D[:, j + 1:] = D[:, j:j + 1].mean(2, keepdims=True); sv = v + D.reshape(-1, 3)
            SH[nm].append(sv + HEAD)
        w = sm(-.10, .02, v[:, 2]); w = np.where(h['g'] > 0, 1., w); fall = gear.HEM(np.arctan2(v[:, 1], v[:, 0])) - v[:, 2]; fram = sm(.030, .050, v[:, 0]) * sm(.152, .146, v[:, 2])
        O.append(dict(v=v + HEAD, q=h['q'], mat='hair_a' if h.get('alpha') else 'hair', uv=h['uv'], uv2=np.stack([be, ca], 1), n=h['n'], rgba=np.stack([np.clip(h['col'][:, 0], 0, 1), h.get('tipk', np.zeros(len(v))), fram, np.clip(.5 + fall * 12, 0, 1)], 1), W={'head': w, 'neck': (1 - w) * .5, 'chest': (1 - w) * .5}))
    br.emit(rig, 'hair_' + st, O, None, {k: np.concatenate(x) for k, x in SH.items()})


if __name__ == '__main__':
    reset(); A = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []; rig = br.armature(); B = face.Base(1); RE = [gear.Rem(gear.skalle(), up, gap=gear.HUDHAR, back=.004 if up else -.004) for up in (False, True)]
    for st in STYLES:
        if not A or st in A: bygg(rig, B, st, RE)
    br.export('hair2.glb')
