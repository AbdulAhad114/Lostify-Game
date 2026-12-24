"""Builds the people of Paper Sea from MakeHuman's CC0 assets: the hm08 base
mesh (a realistic human body), its age / gender / muscle / weight / height
targets, and the default skeleton with its skin weights. Clothes are cut
from the base mesh's own fitting helpers (tights, skirt, hair cap), which
the targets reshape along with the body, so every garment fits.

Each person is written as a skinned glTF (godot/assets/people/NAME.glb)
with a 22-bone skeleton whose rest rotations are identity, so the game can
pose them by turning bones about world axes (see PersonKit.gd).

    python3 godot/tools/gen_people.py      (needs numpy, scipy,
                                             fast-simplification, pygltflib)

The MakeHuman files are fetched once from the project's public repository
into godot/tools/.mh_cache (git-ignored). MakeHuman assets: CC0 1.0,
(c) Data Collection AB, Joel Palmius, Jonas Hauquier, Manuel Bastioni."""
import json, os, struct, sys, urllib.request
import numpy as np
from scipy.spatial import cKDTree
import fast_simplification
import pygltflib as gl

HERE = os.path.dirname(os.path.abspath(__file__))
CACHE = os.path.join(HERE, '.mh_cache')
OUT = os.path.join(HERE, '..', 'assets', 'people')
SRC = 'https://raw.githubusercontent.com/makehumancommunity/makehuman/master/makehuman/data/'
UNIT = 0.1          # MakeHuman works in decimetres


def fetch(path):
    dst = os.path.join(CACHE, path.replace('/', '__'))
    if not os.path.exists(dst):
        os.makedirs(CACHE, exist_ok=True)
        with urllib.request.urlopen(SRC + path, timeout=60) as r:
            data = r.read()
        with open(dst, 'wb') as f:
            f.write(data)
    with open(dst, 'rb') as f:
        return f.read()


# ------------------------------------------------------------------ base mesh
def load_base():
    V, F, G = [], [], []
    g = None
    for line in fetch('3dobjs/base.obj').decode().splitlines():
        if line.startswith('v '):
            V.append([float(x) for x in line.split()[1:4]])
        elif line.startswith('g '):
            g = line.split()[1]
        elif line.startswith('f '):
            F.append([int(t.split('/')[0]) - 1 for t in line.split()[1:]])
            G.append(g)
    return np.array(V), np.array(F), np.array(G)


def load_target(path):
    try:
        txt = fetch('targets/' + path).decode()
    except Exception:
        return None
    idx, d = [], []
    for line in txt.splitlines():
        if not line or line[0] == '#':
            continue
        p = line.split()
        idx.append(int(p[0]))
        d.append([float(p[1]), float(p[2]), float(p[3])])
    if not idx:
        return None
    return np.array(idx), np.array(d)


def _pair(v, names):
    """Weights of the two neighbouring macro values for a slider in 0..1."""
    lo, mid, hi = names
    if v < 0.5:
        return {lo: 1 - v * 2, mid: v * 2}
    return {mid: 1 - (v - 0.5) * 2, hi: (v - 0.5) * 2}


def age_value(years):
    if years < 11:
        return 0.1875 * (years - 1) / 10
    if years < 25:
        return 0.1875 + 0.3125 * (years - 11) / 14
    return 0.5 + 0.5 * (years - 25) / 65


def macro(V, gender, years, muscle, weight, height):
    V = V.copy()
    gw = {'female': 1 - gender, 'male': gender}
    a = age_value(years)
    if a < 0.1875:
        aw = {'baby': 1 - a / 0.1875, 'child': a / 0.1875}
    elif a < 0.5:
        aw = {'child': 1 - (a - 0.1875) / 0.3125, 'young': (a - 0.1875) / 0.3125}
    else:
        aw = {'young': 1 - (a - 0.5) / 0.5, 'old': (a - 0.5) / 0.5}
    mw = _pair(muscle, ('minmuscle', 'averagemuscle', 'maxmuscle'))
    ww = _pair(weight, ('minweight', 'averageweight', 'maxweight'))
    hw = {'maxheight': (height - 0.5) * 2} if height > 0.5 else {'minheight': (0.5 - height) * 2}
    for g, w1 in gw.items():
        for ag, w2 in aw.items():
            for m, w3 in mw.items():
                for wt, w4 in ww.items():
                    w = w1 * w2 * w3 * w4
                    if w < 0.02:
                        continue
                    t = load_target(f'macrodetails/universal-{g}-{ag}-{m}-{wt}.target')
                    if t is not None:
                        V[t[0]] += t[1] * w
                    for hk, w5 in hw.items():
                        if w * w5 < 0.02:
                            continue
                        t = load_target(f'macrodetails/height/{g}-{ag}-{m}-{wt}-{hk}.target')
                        if t is not None:
                            V[t[0]] += t[1] * w * w5
    return V


# ------------------------------------------------------------------ skeleton
KEEP = ['root', 'spine05', 'spine03', 'spine01', 'neck01', 'head',
        'clavicle.L', 'clavicle.R', 'upperarm01.L', 'upperarm01.R', 'lowerarm01.L', 'lowerarm01.R',
        'wrist.L', 'wrist.R', 'upperleg01.L', 'upperleg01.R', 'lowerleg01.L', 'lowerleg01.R',
        'foot.L', 'foot.R', 'jaw', 'finger3-1.L', 'finger3-1.R', 'finger1-1.L', 'finger1-1.R']


def skeleton(V):
    sk = json.loads(fetch('rigs/default.mhskel'))
    bones = sk['bones']
    joints = sk['joints']

    def jpos(name):
        return V[joints[name]].mean(0)

    def kept_ancestor(b):
        # the four fingers curl together on the middle finger's bone; the thumb on its own
        if b is not None and b.startswith('finger'):
            side = b[-2:]
            return ('finger1-1' if b.startswith('finger1') else 'finger3-1') + side
        while b is not None and b not in KEEP:
            b = bones[b]['parent']
        return b

    parent = {}
    head = {}
    for b in KEEP:
        p = bones[b]['parent']
        parent[b] = kept_ancestor(p) if p else None
        head[b] = jpos(bones[b]['head'])
    tail = {b: jpos(bones[b]['tail']) for b in KEEP}
    # skin weights folded onto the kept bones
    mw = json.loads(fetch('rigs/default_weights.mhw'))['weights']
    W = np.zeros((len(V), len(KEEP)))
    for b, lst in mw.items():
        k = kept_ancestor(b)
        if k is None:
            k = 'root'
        ki = KEEP.index(k)
        for vi, w in lst:
            W[vi, ki] += w
    orig_bone_w = {b: lst for b, lst in mw.items()}
    return parent, head, tail, W, orig_bone_w


# ------------------------------------------------------------------ mesh ops
def faces_of(F, G, group):
    return F[G == group]


def compact(V, F):
    used = np.unique(F)
    remap = -np.ones(len(V), int)
    remap[used] = np.arange(len(used))
    return used, remap[F]


def quad_normals(P, Q):
    N = np.zeros_like(P)
    for a, b, c in ((0, 1, 2), (0, 2, 3)):
        n = np.cross(P[Q[:, b]] - P[Q[:, a]], P[Q[:, c]] - P[Q[:, a]])
        for k in (a, b, c):
            np.add.at(N, Q[:, k], n)
    return N / np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)


def catmull_clark(P, Q):
    """One level of Catmull-Clark on a quad mesh (open borders allowed)."""
    nv = len(P)
    fp = P[Q].mean(1)
    e = np.stack([Q, np.roll(Q, -1, 1)], 2).reshape(-1, 2)
    es = np.sort(e, 1)
    uniq, inv, cnt = np.unique(es, axis=0, return_inverse=True, return_counts=True)
    inv = inv.reshape(-1)
    face_of_e = np.repeat(np.arange(len(Q)), 4)
    efs = np.zeros((len(uniq), 3))
    np.add.at(efs, inv, fp[face_of_e])
    mid = (P[uniq[:, 0]] + P[uniq[:, 1]]) / 2
    border = cnt[np.arange(len(uniq))] == 1
    # interior edge point: (v0 + v1 + f0 + f1) / 4
    ep = np.where(border[:, None], mid, (P[uniq[:, 0]] + P[uniq[:, 1]] + efs) / 4)
    # vertex update
    Qsum = np.zeros_like(P)
    n = np.zeros(nv)
    for k in range(4):
        np.add.at(Qsum, Q[:, k], fp)
        np.add.at(n, Q[:, k], 1)
    Rsum = np.zeros_like(P)
    ne = np.zeros(nv)
    for k in range(2):
        np.add.at(Rsum, uniq[:, k], mid)
        np.add.at(ne, uniq[:, k], 1)
    on_border = np.zeros(nv, bool)
    on_border[uniq[border].ravel()] = True
    bsum = np.zeros_like(P)
    for k in range(2):
        np.add.at(bsum, uniq[border][:, k], mid[border])
    nn = np.maximum(n, 1)[:, None]
    newP = (Qsum / nn + 2 * Rsum / np.maximum(ne, 1)[:, None] + (nn - 3) * P) / nn
    bp = (P * 0.5 + bsum / 2 * 0.5)
    newP = np.where(on_border[:, None], bp, newP)
    newP = np.where((n == 0)[:, None], P, newP)
    # new quads
    base_e = nv
    base_f = nv + len(uniq)
    allP = np.vstack([newP, ep, fp])
    E = inv.reshape(-1, 4) + base_e
    out = []
    for k in range(4):
        out.append(np.stack([Q[:, k], E[:, k], np.arange(len(Q)) + base_f, E[:, (k - 1) % 4]], 1))
    return allP, np.vstack(out)


def tris(Q):
    return np.vstack([Q[:, [0, 1, 2]], Q[:, [0, 2, 3]]])


def decimate(P, T, keep):
    if keep >= 0.98:
        return P, T
    p, t = fast_simplification.simplify(P.astype(np.float32), T.astype(np.int32), target_reduction=1 - keep)
    return p.astype(np.float64), t


# ------------------------------------------------------------------ people
class Part:
    def __init__(self, name, P, T, colours=None):
        self.name, self.P, self.T = name, P, T
        self.C = colours


def edge_fade(P, T, width):
    """Per-vertex colour whose alpha rises from 0 on the open edges of a
    shell (the hairline, the edge of a beard) to 1 `width` in, so the hair
    shader can thin the strands out there instead of ending on a cut edge."""
    from collections import Counter
    e = np.sort(np.concatenate([T[:, [0, 1]], T[:, [1, 2]], T[:, [2, 0]]]), axis=1)
    cnt = Counter(map(tuple, e))
    bv = sorted({v for (a, b), c in cnt.items() if c == 1 for v in (a, b)})
    C = np.ones((len(P), 4))
    if bv:
        B = P[bv]
        d = np.full(len(P), 1e9)
        for i in range(0, len(B), 256):
            d = np.minimum(d, np.linalg.norm(P[:, None, :] - B[None, i:i + 256, :], axis=2).min(1))
        C[:, 3] = np.clip(d / width, 0, 1)
    return C


def body_weights_for(P, bodyP, bodyW, k=4):
    tree = cKDTree(bodyP)
    d, i = tree.query(P, k=k)
    w = 1 / np.maximum(d, 1e-6) ** 2
    w /= w.sum(1, keepdims=True)
    return (bodyW[i] * w[:, :, None]).sum(1)


def garment(V, F, G, group, select, thick, bodyP, bodyW, subdiv=1, keep=0.6, extra=None):
    """Cut faces of a helper group by select(face_centroid, face_bone) and push
    them off the body by `thick` metres."""
    Qall = faces_of(F, G, group)
    cent = V[Qall].mean(1)
    Wv = body_weights_for(V, bodyP, bodyW, 6)
    fb = Wv[Qall].mean(1).argmax(1)
    sel = np.array([select(c, KEEP[b]) for c, b in zip(cent, fb)])
    if not sel.any():
        return None
    used, Q = compact(V, Qall[sel])
    P = V[used].copy()
    for _ in range(subdiv):
        P, Q = catmull_clark(P, Q)
    N = quad_normals(P, Q)
    P = P + N * thick
    if extra:
        P = extra(P, N)
    P, T = decimate(P, tris(Q), keep)
    return P, T


def build_person(spec, V0, F, G):
    V = macro(V0, spec['gender'], spec['age'], spec['muscle'], spec['weight'], spec['height']) * UNIT
    V[:, 1] -= V[faces_of(F, G, 'body')].reshape(-1, 3)[:, 1].min()
    parent, head, tail, W, origw = skeleton(V)
    bodyQ = faces_of(F, G, 'body')
    bused = np.unique(bodyQ)
    bodyP = V[bused]
    bodyW = W[bused]
    bodyW = bodyW / np.maximum(bodyW.sum(1, keepdims=True), 1e-9)
    Wn = W / np.maximum(W.sum(1, keepdims=True), 1e-9)
    knee = head['lowerleg01.L'][1]
    ankle = head['foot.L'][1]
    waist = head['spine03'][1]
    eyeL = V[faces_of(F, G, 'helper-l-eye')].reshape(-1, 3).mean(0)
    eyeR = V[faces_of(F, G, 'helper-r-eye')].reshape(-1, 3).mean(0)
    parts = []
    # ---- skin: only what clothes leave showing
    cent = V[bodyQ].mean(1)
    fb = Wn[bodyQ].mean(1).argmax(1)
    covered = set(spec.get('covers', []))

    def shows(c, b):
        if b in ('head', 'jaw', 'neck01'):
            return True
        if b.startswith('wrist'):
            return 'gloves' not in covered
        if b.startswith('lowerarm'):
            return 'sleeves' not in covered
        return False
    sel = np.array([shows(c, KEEP[b]) for c, b in zip(cent, fb)])
    used, Q = compact(V, bodyQ[sel])
    P = V[used]
    T = tris(Q)
    # face colouring: lips, brows, cheeks
    C = np.tile(np.array(spec['skin'] + [1.0]), (len(P), 1))
    lip_w = np.zeros(len(V))
    for b in ('oris01', 'oris02', 'oris03.L', 'oris03.R', 'oris04.L', 'oris04.R', 'oris05', 'oris06', 'oris06.L', 'oris06.R', 'oris07.L', 'oris07.R'):
        for vi, w in origw.get(b, []):
            lip_w[vi] += w
    lw = np.clip((lip_w[used] - 0.45) * 3.0, 0, 1)
    lip = np.array(spec.get('lips', [0.62, 0.36, 0.34]) + [1.0])
    C = C * (1 - lw[:, None]) + lip * lw[:, None]
    for eye, sx in ((eyeL, 1), (eyeR, -1)):
        d = P - eye
        brow = (d[:, 1] > 0.013) & (d[:, 1] < 0.024) & (d[:, 0] * sx > -0.018) & (d[:, 0] * sx < 0.024) & (d[:, 2] > -0.012)
        arch = np.abs(d[:, 1] - (0.0185 + 0.004 * (1 - ((d[:, 0] * sx - 0.003) / 0.021) ** 2))) < 0.0045
        m = brow & arch
        C[m] = C[m] * 0.25 + np.array(spec.get('brow', [0.2, 0.15, 0.1]) + [1.0]) * 0.75
        # a little warmth on the cheek below each eye
        ck = np.exp(-((d[:, 0] * sx - 0.01) ** 2 + (d[:, 1] + 0.03) ** 2) / 0.0004) * (d[:, 2] > -0.01)
        C[:, :3] = C[:, :3] * (1 - 0.12 * ck[:, None]) + np.array([0.85, 0.45, 0.42]) * 0.12 * ck[:, None]
    # thin the mesh where it matters least: keep the face fine
    P2, T2 = decimate(P, T, 0.55)
    tree = cKDTree(P)
    _, near = tree.query(P2)
    parts.append(('Skin', P2, T2, C[near], Wn[used][near]))
    # ---- eyes: proper spheres at the helper eyes, looking ahead (+z)
    for nm, eye, grp in (('EyeL', eyeL, 'helper-l-eye'), ('EyeR', eyeR, 'helper-r-eye')):
        r = np.linalg.norm(V[faces_of(F, G, grp)].reshape(-1, 3) - eye, axis=1).mean()
        us, vs = 16, 12
        pts, tr = [], []
        for i in range(vs + 1):
            th = np.pi * i / vs
            for j in range(us):
                ph = 2 * np.pi * j / us
                # pole of the sphere points forward (+z): the iris
                pts.append(eye + r * np.array([np.sin(th) * np.cos(ph), np.sin(th) * np.sin(ph), np.cos(th)]))
        for i in range(vs):
            for j in range(us):
                a, b2 = i * us + j, i * us + (j + 1) % us
                c, d2 = a + us, b2 + us
                tr += [[a, c, b2], [b2, c, d2]]
        pts = np.array(pts)
        hw = np.zeros((len(pts), len(KEEP)))
        hw[:, KEEP.index('head')] = 1
        uv = np.array([[j / us, i / vs] for i in range(vs + 1) for j in range(us)])
        parts.append((nm, pts, np.array(tr), None, hw, uv))
    # ---- lashes
    for grp in ('helper-l-eyelashes-1', 'helper-r-eyelashes-1'):
        used, Q = compact(V, faces_of(F, G, grp))
        parts.append(('Lashes' + grp[7], V[used], tris(Q), None, Wn[used]))
    # ---- hair, beard, clothes
    for g in spec['clothes']:
        kind = g['kind']
        res = None
        if kind in ('hair', 'beanie'):
            if kind == 'hair':
                front, back, ears = g.get('hairline', 0.052), g.get('nape', -0.075), True
            else:
                front, back, ears = g.get('above_eye', 0.035), g.get('nape', -0.03), False
            E = (eyeL + eyeR) / 2
            fc = V[bodyQ].mean(1)
            d = fc - E
            t = np.clip((0.02 - d[:, 2]) / 0.12, 0, 1)
            thr = front + (back - front) * t
            ear = (np.abs(d[:, 0]) > 0.06) & (d[:, 2] > -0.065) & (d[:, 1] < 0.035)
            fbone = Wn[bodyQ].mean(1).argmax(1)
            headish = np.isin(fbone, [KEEP.index('head'), KEEP.index('neck01')])
            sel = (d[:, 1] > thr) & headish & (d[:, 2] > -0.2)
            if ears:
                sel &= ~ear
            used, Q = compact(V, bodyQ[sel])
            P = V[used].copy()
            P, Q = catmull_clark(P, Q)
            N = quad_normals(P, Q)
            th = np.full(len(P), g.get('thick', 0.006 if kind == 'hair' else 0.012))
            dv = P - E
            tv = np.clip((0.02 - dv[:, 2]) / 0.12, 0, 1)
            above = dv[:, 1] - (front + (back - front) * tv)
            if kind == 'hair':
                # fuller on the crown, thin at the hairline
                th *= 0.4 + 0.6 * np.clip(above / 0.03, 0, 1)
            else:
                # the rolled brim of a knitted hat
                th += 0.007 * np.clip(1 - above / 0.022, 0, 1)
            P = P + N * th[:, None]
            P, T = decimate(P, tris(Q), 0.85)
            res = (P, T)
            if kind == 'hair' and g.get('bun'):
                c = E + np.array([0, 0.04, -0.13])
                r = 0.042
                pts, tr = [], []
                us, vs = 14, 10
                for i in range(vs + 1):
                    th2 = np.pi * i / vs
                    for j in range(us):
                        ph = 2 * np.pi * j / us
                        pts.append(c + r * np.array([np.sin(th2) * np.cos(ph), np.cos(th2) * 0.85, np.sin(th2) * np.sin(ph)]))
                for i in range(vs):
                    for j in range(us):
                        a, b2 = i * us + j, i * us + (j + 1) % us
                        tr += [[a, b2, a + us], [b2, b2 + us, a + us]]
                pts = np.array(pts)
                hw = np.zeros((len(pts), len(KEEP)))
                hw[:, KEEP.index('head')] = 1
                parts.append(('Bun', pts, np.array(tr), None, hw))
        elif kind == 'beard':
            # a shell over the jaw and upper lip, from the skin itself
            jaw_w = np.zeros(len(V))
            for vi, w in origw.get('jaw', []):
                jaw_w[vi] += w
            mouth_y = V[[vi for vi, w in origw.get('oris01', [])]].mean(0)[1] if origw.get('oris01') else eyeL[1] - 0.07
            fc = V[bodyQ].mean(1)
            fj = jaw_w[bodyQ].mean(1)
            fl = lip_w[bodyQ].mean(1)
            selb = ((fj > 0.25) | ((fc[:, 1] < mouth_y + 0.018) & (fc[:, 1] > mouth_y - 0.012) & (np.abs(fc[:, 0]) < 0.03))) & (fl < 0.5) & (fc[:, 2] > head['neck01'][2] - 0.02) & (fc[:, 1] > head['neck01'][1] + 0.01)
            used, Q = compact(V, bodyQ[selb])
            P = V[used].copy()
            N = quad_normals(P, Q)
            P = P + N * g.get('thick', 0.004)
            res = (P, tris(Q))
        elif kind in ('coat', 'jacket', 'jumper'):
            arms = ('upperarm', 'lowerarm', 'clavicle') if g.get('sleeves', True) else ('clavicle',)
            low = g.get('hem', waist - 0.12)
            res = garment(V, F, G, 'helper-tights',
                          lambda c, b: (b.startswith(('spine', 'root', 'neck01')) or b.startswith(arms) or b.startswith('upperleg')) and c[1] > low and not b.startswith('wrist') and (c[1] < head['neck01'][1] + 0.03),
                          g['thick'], bodyP, bodyW, 1, 0.55)
            if kind == 'coat':
                parts.append((g['name'], *res, None, body_weights_for(res[0], bodyP, bodyW)))
                # the long skirt of the coat from the skirt helper, flared
                sk_low = g.get('skirt_to', knee - 0.05)

                def flare(P, N):
                    k = np.clip((waist - P[:, 1]) / max(waist - sk_low, 0.1), 0, 1)
                    c = np.array([head['root'][0], 0, head['root'][2]])
                    out = P - np.array([c[0], P[0, 1] * 0, c[2]])
                    out[:, 1] = 0
                    return P + out * (0.08 * k)[:, None]
                res = garment(V, F, G, 'helper-skirt', lambda c, b: c[1] > sk_low and c[1] < waist + 0.02, g['thick'] + 0.012, bodyP, bodyW, 1, 0.6, flare)
                g = dict(g, name=g['name'] + 'Skirt')
        elif kind == 'trousers':
            top = waist + 0.04
            res = garment(V, F, G, 'helper-tights', lambda c, b: c[1] < top and c[1] > ankle + 0.02 and (b.startswith(('upperleg', 'lowerleg', 'root', 'spine05', 'foot'))),
                          g.get('thick', 0.006), bodyP, bodyW, 1, 0.5)
        elif kind == 'boots':
            topy = g.get('top', knee - 0.06)
            res = garment(V, F, G, 'helper-tights', lambda c, b: c[1] < topy and (b.startswith(('lowerleg', 'foot', 'upperleg'))), g.get('thick', 0.012), bodyP, bodyW, 1, 0.5)
            if res is None:
                continue
            # flatten the soles onto the ground
            P, T = res
            P[:, 1] = np.maximum(P[:, 1], 0.004)
            res = (P, T)
        if res is None:
            continue
        P, T = res
        C = edge_fade(P, T, 0.014 if kind == 'hair' else 0.008) if kind in ('hair', 'beard') else None
        parts.append((g['name'], P, T, C, body_weights_for(P, bodyP, bodyW)))
    return parts, parent, head, tail


# ------------------------------------------------------------------ glTF
def write_glb(path, parts, parent, head):
    order = KEEP
    blob = bytearray()
    g = gl.GLTF2()
    g.asset = gl.Asset(version='2.0', generator='Paper Sea gen_people.py')
    g.scenes = [gl.Scene(nodes=[0])]
    g.scene = 0
    nodes = [gl.Node(name='Person', children=[])]
    # joints
    jnode = {}
    for b in order:
        jnode[b] = len(nodes)
        p = parent[b]
        t = head[b] - (head[p] if p else 0)
        nodes.append(gl.Node(name=b.replace('.', '_'), translation=[float(x) for x in t], children=[]))
    for b in order:
        p = parent[b]
        if p:
            nodes[jnode[p]].children.append(jnode[b])
        else:
            nodes[0].children.append(jnode[b])

    def add(arr, comp, typ, target=None, minmax=False):
        nonlocal blob
        a = np.ascontiguousarray(arr)
        while len(blob) % 4:
            blob += b'\0'
        off = len(blob)
        blob += a.tobytes()
        bv = gl.BufferView(buffer=0, byteOffset=off, byteLength=a.nbytes, target=target)
        g.bufferViews.append(bv)
        acc = gl.Accessor(bufferView=len(g.bufferViews) - 1, componentType=comp, count=len(a), type=typ)
        if minmax:
            acc.min = [float(x) for x in a.min(0)]
            acc.max = [float(x) for x in a.max(0)]
        g.accessors.append(acc)
        return len(g.accessors) - 1

    ibm = []
    for b in order:
        m = np.eye(4)
        m[:3, 3] = -head[b]
        ibm.append(m.T.reshape(-1))
    ibm_acc = add(np.array(ibm, np.float32), gl.FLOAT, gl.MAT4)
    g.skins = [gl.Skin(joints=[jnode[b] for b in order], inverseBindMatrices=ibm_acc, skeleton=jnode['root'])]
    for part in parts:
        name, P, T, C, Wt = part[:5]
        UV = part[5] if len(part) > 5 else None
        P = P.astype(np.float32)
        T = T.astype(np.uint32)
        # smooth normals
        N = np.zeros_like(P)
        n = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]])
        for k in range(3):
            np.add.at(N, T[:, k], n)
        N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)
        # four strongest bones
        idx = np.argsort(-Wt, 1)[:, :4]
        w = np.take_along_axis(Wt, idx, 1)
        w /= np.maximum(w.sum(1, keepdims=True), 1e-9)
        attrs = gl.Attributes(
            POSITION=add(P, gl.FLOAT, gl.VEC3, gl.ARRAY_BUFFER, True),
            NORMAL=add(N.astype(np.float32), gl.FLOAT, gl.VEC3, gl.ARRAY_BUFFER),
            JOINTS_0=add(idx.astype(np.uint16), gl.UNSIGNED_SHORT, gl.VEC4, gl.ARRAY_BUFFER),
            WEIGHTS_0=add(w.astype(np.float32), gl.FLOAT, gl.VEC4, gl.ARRAY_BUFFER))
        if UV is not None:
            attrs.TEXCOORD_0 = add(UV.astype(np.float32), gl.FLOAT, gl.VEC2, gl.ARRAY_BUFFER)
        if C is not None:
            attrs.COLOR_0 = add(C.astype(np.float32), gl.FLOAT, gl.VEC4, gl.ARRAY_BUFFER)
        ind = add(T.reshape(-1), gl.UNSIGNED_INT, gl.SCALAR, gl.ELEMENT_ARRAY_BUFFER)
        g.materials.append(gl.Material(name=name, doubleSided=True))
        g.meshes.append(gl.Mesh(name=name, primitives=[gl.Primitive(attributes=attrs, indices=ind, material=len(g.materials) - 1)]))
        nodes.append(gl.Node(name=name, mesh=len(g.meshes) - 1, skin=0))
        nodes[0].children.append(len(nodes) - 1)
    g.nodes = nodes
    g.buffers = [gl.Buffer(byteLength=len(blob))]
    g.set_binary_blob(bytes(blob))
    g.save_binary(path)
    print(f'{os.path.basename(path)}: {os.path.getsize(path) // 1024} KB, {sum(len(p[2]) for p in parts)} tris')


# ------------------------------------------------------------------ cast
PEOPLE = {
    # Old Nell, the lighthouse keeper: long oilskin coat, wool hat, grey hair
    'nell': dict(gender=0.0, age=72, muscle=0.4, weight=0.62, height=0.35,
                 skin=[0.80, 0.64, 0.56], lips=[0.6, 0.4, 0.38], brow=[0.6, 0.58, 0.55],
                 covers=['sleeves'],
                 clothes=[dict(kind='hair', name='Hair', hairline=0.045, nape=-0.06, thick=0.008, bun=True),
                          dict(kind='beanie', name='Hat', above_eye=0.06, nape=0.03, thick=0.012),
                          dict(kind='coat', name='Coat', thick=0.016),
                          dict(kind='trousers', name='Trousers', thick=0.007),
                          dict(kind='boots', name='Boots', thick=0.012)]),
    # a fisherman rowing his dinghy: knitted jumper, oilskin trousers, beard
    'rower': dict(gender=1.0, age=38, muscle=0.7, weight=0.5, height=0.55,
                  skin=[0.76, 0.56, 0.45], lips=[0.58, 0.36, 0.32], brow=[0.25, 0.17, 0.1],
                  covers=['sleeves'],
                  clothes=[dict(kind='hair', name='Hair', thick=0.005),
                           dict(kind='beard', name='Beard', thick=0.004),
                           dict(kind='beanie', name='Hat', above_eye=0.045, thick=0.012),
                           dict(kind='jumper', name='Jumper', thick=0.009, hem=None),
                           dict(kind='trousers', name='Trousers', thick=0.01),
                           dict(kind='boots', name='Boots', thick=0.013)]),
    # the launch's skipper: stocky, grey beard, short oilskin jacket
    'skipper': dict(gender=1.0, age=62, muscle=0.5, weight=0.78, height=0.45,
                    skin=[0.80, 0.58, 0.48], lips=[0.6, 0.38, 0.34], brow=[0.55, 0.52, 0.5],
                    covers=['sleeves'],
                    clothes=[dict(kind='hair', name='Hair', hairline=0.06, thick=0.004),
                             dict(kind='beard', name='Beard', thick=0.006),
                             dict(kind='beanie', name='Hat', above_eye=0.04, thick=0.012),
                             dict(kind='jacket', name='Jacket', thick=0.014),
                             dict(kind='trousers', name='Trousers', thick=0.008),
                             dict(kind='boots', name='Boots', thick=0.013)]),
    # Papa, skipper of the Kestrel: his oilskin is back in the shed, so a
    # fisherman's gansey, dark beard, no hat (the storm took it)
    'papa': dict(gender=1.0, age=41, muscle=0.65, weight=0.55, height=0.6,
                 skin=[0.78, 0.58, 0.47], lips=[0.58, 0.37, 0.33], brow=[0.16, 0.11, 0.07],
                 covers=['sleeves'],
                 clothes=[dict(kind='hair', name='Hair', hairline=0.05, thick=0.007),
                          dict(kind='beard', name='Beard', thick=0.005),
                          dict(kind='jumper', name='Jumper', thick=0.014, hem=None),
                          dict(kind='trousers', name='Trousers', thick=0.009),
                          dict(kind='boots', name='Boots', thick=0.013)]),
    # a younger deckhand on a fishing boat
    'deckhand': dict(gender=0.9, age=27, muscle=0.6, weight=0.4, height=0.6,
                     skin=[0.62, 0.45, 0.34], lips=[0.5, 0.3, 0.28], brow=[0.12, 0.08, 0.06],
                     covers=['sleeves'],
                     clothes=[dict(kind='hair', name='Hair', thick=0.008),
                              dict(kind='jacket', name='Jacket', thick=0.012),
                              dict(kind='trousers', name='Trousers', thick=0.01),
                              dict(kind='boots', name='Boots', thick=0.013)]),
    # Mira, ten: her yellow raincoat, jeans and red wellies, long dark hair
    'mira': dict(gender=0.0, age=10, muscle=0.45, weight=0.45, height=0.5,
                 skin=[0.82, 0.64, 0.54], lips=[0.68, 0.42, 0.4], brow=[0.2, 0.13, 0.08],
                 covers=['sleeves'],
                 clothes=[dict(kind='hair', name='Hair', hairline=0.04, nape=-0.09, thick=0.01),
                          dict(kind='jacket', name='Jacket', thick=0.012),
                          dict(kind='trousers', name='Trousers', thick=0.008),
                          dict(kind='boots', name='Boots', thick=0.012)]),
}


def main():
    os.makedirs(OUT, exist_ok=True)
    V0, F, G = load_base()
    only = sys.argv[1:]
    for name, spec in PEOPLE.items():
        if only and name not in only:
            continue
        for g in spec['clothes']:
            if g.get('hem', 0) is None:
                g.pop('hem')
        parts, parent, head, tail = build_person(spec, V0, F, G)
        for sd in ('L', 'R'):
            fd = tail['finger3-1.' + sd] - head['finger3-1.' + sd]
            td = tail['finger1-1.' + sd] - head['wrist.' + sd]
            ax = np.cross(fd, td)
            print(name, sd, 'finger dir', (fd / np.linalg.norm(fd)).round(3), 'curl axis', (ax / np.linalg.norm(ax)).round(3))
        write_glb(os.path.join(OUT, name + '.glb'), parts, parent, head)


if __name__ == '__main__':
    main()
