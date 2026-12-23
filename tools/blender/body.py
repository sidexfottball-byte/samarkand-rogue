# Тело вора: из позы собирается 3D-сетка. Единица = 1 точка спрайта, вперёд = -Y, вверх = Z.
import numpy as np
from math import sin, cos, pi, sqrt, radians, atan2

def rgb(h): return np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)])
INK, SILK, JADE, DEEP, GOLD = map(rgb, ("20192c", "36cfc3", "138987", "115064", "f6bc55"))
SKIN, SHADE, HAIR, LOCK, GLINT = map(rgb, ("e6a16c", "b76747", "2c1b26", "472630", "7a3f2e"))
BOOT, EDGE, LINEN, PANTS, VEST, NIGHT, RED = map(rgb, ("77403a", "af633b", "f1d8a4", "4a4e6b", "3f4c86", "262a50", "b8323c"))
HEAD, HAIRS, TORSO, ARM_R, ARM_L, LEG_R, LEG_L, SCARF, SASH, POUCH, TAIL, BRAND = range(1, 13)
LEGS = (LEG_R, LEG_L)

def rx(a): c, s = cos(a), sin(a); return np.array([[1, 0, 0], [0, c, -s], [0, s, c]])
def ry(a): c, s = cos(a), sin(a); return np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])
def rz(a): c, s = cos(a), sin(a); return np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])
def unit(v): return v / max(1e-6, np.linalg.norm(v))
def v3(*a): return np.array(a, float)


class Mesh:
    def __init__(self): self.v, self.n, self.c, self.i, self.f, self.k = [], [], [], [], [], 0

    def grid(self, P, col, part):
        """P: кольца × точки × 3; кольца замкнуты по второму индексу"""
        a, b, _ = P.shape
        du = np.roll(P, -1, 1) - np.roll(P, 1, 1)
        dv = np.empty_like(P); dv[1:-1] = P[2:] - P[:-2]; dv[0] = P[1] - P[0]; dv[-1] = P[-1] - P[-2]
        N = np.cross(du, dv); L = np.linalg.norm(N, axis=2, keepdims=True); N = N / np.maximum(L, 1e-6)
        out = P - P.mean(axis=1, keepdims=True)
        if (N[1:-1] * out[1:-1]).sum() < 0: N = -N
        for e, o in ((0, 1), (a - 1, a - 2)):
            if np.linalg.norm(P[e] - P[e].mean(0), axis=1).max() < 0.2: N[e] = unit(P[e].mean(0) - P[o].mean(0))
        C = np.broadcast_to(col, P.shape) if np.ndim(col) == 1 else col
        self.v.append(P.reshape(-1, 3)); self.n.append(N.reshape(-1, 3)); self.c.append(np.array(C).reshape(-1, 3))
        self.i.append(np.full(a * b, part))
        r, q = np.meshgrid(np.arange(a - 1), np.arange(b), indexing="ij"); q2 = (q + 1) % b
        self.f.append(np.stack([r * b + q, r * b + q2, (r + 1) * b + q2, (r + 1) * b + q], -1).reshape(-1, 4) + self.k)
        self.k += a * b

    def ball(self, at, r, col, part, R=np.eye(3), n=12):
        t = np.linspace(0.02, pi - 0.02, n); a = np.linspace(0, 2 * pi, 2 * n, endpoint=False)
        P = np.stack([np.outer(np.sin(t), np.cos(a)), np.outer(np.sin(t), np.sin(a)), np.outer(np.cos(t), np.ones(2 * n))], -1) * np.array(r, float)
        self.grid(P @ R.T + at, col, part)

    def tube(self, pts, rad, col, part, side=None, n=12, cap=True, flat=1.0):
        """труба по точкам; flat<1 сплющивает поперёк side"""
        pts = np.array(pts, float); rad = np.array(rad, float)
        cols = np.array(col, float); cols = np.repeat(cols[None], len(pts), 0) if cols.ndim == 1 else cols
        if cap:
            d0, d1 = unit(pts[0] - pts[1]), unit(pts[-1] - pts[-2])
            q = [(0.02, 1.0), (0.6, 0.8)]
            pts = np.vstack([[pts[0] + d0 * rad[0] * h for _, h in q], pts, [pts[-1] + d1 * rad[-1] * h for _, h in q[::-1]]])
            rad = np.concatenate([[rad[0] * w for w, _ in q], rad, [rad[-1] * w for w, _ in q[::-1]]])
            cols = np.vstack([cols[:1], cols[:1], cols, cols[-1:], cols[-1:]])
        T = np.gradient(pts, axis=0); a = np.linspace(0, 2 * pi, n, endpoint=False); P = []
        ref = v3(1, 0, 0) if side is None else side
        for p, t, r in zip(pts, T, rad):
            t = unit(t); u = ref - t * ref.dot(t)
            u = unit(u) if np.linalg.norm(u) > 0.05 else unit(np.cross(t, v3(0, 1, 0.3)))
            w = np.cross(t, u); P.append(p + r * (np.outer(np.cos(a), u) + flat * np.outer(np.sin(a), w)))
        self.grid(np.array(P), np.repeat(cols[:, None], n, 1), part)

    def done(self): return [np.concatenate(x) for x in (self.v, self.n, self.c, self.i, self.f)]


def bend(a, b, l1, l2, pole):
    """локоть или колено: где согнётся конечность"""
    d = b - a; L = np.linalg.norm(d); m = l1 + l2 - 0.05
    if L > m: b = a + d / L * m; d = b - a; L = m
    x = (l1 * l1 - l2 * l2 + L * L) / (2 * L); h = sqrt(max(0.0, l1 * l1 - x * x)); u = d / L
    q = pole - u * pole.dot(u)
    return a + u * x + unit(q) * h, b


def skeleton(p):
    """таз, поворот бёдер, поворот корпуса и точка корпуса: x вправо от человека, f вперёд, z от таза"""
    pel = v3(p["px"], -p["fwd"], 17.0 + p["pz"])
    Rh = rz(p["hips"]); Rc = rx(p["lean"]) @ ry(p["roll"]) @ rz(p["twist"])
    return pel, Rh, Rc, lambda x, f, z: pel + Rc @ v3(-x, -f, z)

def legs(m, p, pel, Rh, PANTS, BOOT, EDGE):
    """возвращает точки ног: по ним расходится подол"""
    bones = []
    for part, sgn, foot in ((LEG_R, 1, p["foot_r"]), (LEG_L, -1, p["foot_l"])):
        hip = pel + Rh @ v3(-sgn * 3.3, 0, 0.5)
        f = Rh @ v3(-foot[0], 0, 0) * 1.0 + v3(0, -foot[1], foot[2])
        ankle = f + v3(0, 0, 3.4)
        yaw = Rh @ rz(sgn * -0.12)
        knee, ankle = bend(hip, ankle, 7.8, 7.8, yaw @ v3(-sgn * (0.25 + p["splay"]), -1, 0.1))
        tint = 1.0 if part == LEG_R else 0.9
        m.tube([hip + v3(0, 0, 1), hip * .5 + knee * .5, knee, knee * .55 + ankle * .45], [3.9, 4.3, 3.9, 3.1], PANTS * tint, part)
        shin = unit(ankle - knee)
        top = ankle - shin * 5.0
        m.tube([top, ankle], [3.0, 2.8], BOOT * tint, part)
        m.tube([top - shin * .4, top + shin * .9], [3.5, 3.5], EDGE * tint, part, cap=False)
        Rf = yaw @ rx(foot[3])
        sole = ankle - v3(0, 0, 0.6)
        m.tube([sole + Rf @ v3(0, 1.6, -1.2), sole + Rf @ v3(0, -2.4, -1.4), sole + Rf @ v3(0, -5.2, -1.3), sole + Rf @ v3(0, -6.8, 0.3)], [2.5, 2.6, 1.9, 0.7], BOOT * tint, part)
        bones.append((hip, knee, ankle, sole + Rf @ v3(0, -5.2, -1.3)))
    return bones

def arms(m, p, Rc, at, SLEEVE, EDGE, SKIN, pad=None, wide=7.0, rad=(2.7, 2.6, 2.5, 2.1)):
    """возвращает правую ладонь"""
    grip = None
    for part, sgn, h in ((ARM_R, 1, p["hand_r"]), (ARM_L, -1, p["hand_l"])):
        sh = at(sgn * wide, 0.2, 9.6)
        hand = at(h[0], h[1], 10.0 + h[2])
        elbow, hand = bend(sh, hand, 7.0, 7.0, Rc @ v3(-sgn * 0.75, 0.9, -0.8))
        tint = 1.0 if part == ARM_R else 0.94
        m.tube([sh, sh * .4 + elbow * .6, elbow, elbow * .3 + hand * .7], rad, SLEEVE * tint, part)
        if pad is not None: m.ball(sh + v3(0, 0, .6), (3.4, 3.4, 2.6), pad, part)
        c = elbow * .28 + hand * .72; u = unit(hand - elbow)
        m.tube([c - u * .9, c + u * .9], [2.7, 2.6], EDGE, part, cap=False)
        m.ball(hand + u * 0.6, (2.35, 2.35, 2.35), SKIN * tint, part)
        if part == ARM_R: grip = hand + u * 0.6
        else: m.left = hand + u * 0.6
    return grip

def lay(mesh, grip, face, p):
    if p.get("bank"):
        # бежит по стене: тело отклонено вбок вокруг подошв
        a = p["bank"]; R = np.array([[cos(a), 0, sin(a)], [0, 1, 0], [-sin(a), 0, cos(a)]]); by = v3(-10.0 * np.sign(a), 0, 0)      # подошвы у стены, голова в кадре
        mesh[0] = mesh[0] @ R.T + by; mesh[1] = mesh[1] @ R.T; grip = R @ grip + by
        for k in {"nose", "mouth", "tip"} & face.keys(): face[k] = (R @ face[k][0] + by, R @ face[k][1])
        face["eyes"] = [(R @ q + by, R @ d) for q, d in face["eyes"]]
    if p["flip"]:
        # кувырок: всё тело вокруг живота; перекат ещё и лежит на земле
        R = rx(p["flip"]); c = v3(0, -p["fwd"], p["axis"]); mesh[0] = (mesh[0] - c) @ R.T + c; mesh[1] = mesh[1] @ R.T
        up = v3(0, 0, .6 - mesh[0][:, 2].min()) if p["ground"] else v3(0, 0, max(0, .6 - mesh[0][:, 2].min())); mesh[0] = mesh[0] + up
        at = lambda q: R @ (q - c) + c + up
        grip = at(grip)
        for k in {"nose", "mouth", "tip"} & face.keys(): face[k] = (at(face[k][0]), R @ face[k][1])
        face["eyes"] = [(at(q), R @ d) for q, d in face["eyes"]]
    if p["fall"]:
        # падает навзничь: всё тело поворачивается вокруг пяток
        R = rx(-p["fall"]); up = v3(0, -25 * sin(p["fall"]), 5.5 * sin(p["fall"]))
        mesh[0] = mesh[0] @ R.T + up; mesh[1] = mesh[1] @ R.T; grip = R @ grip + up
        for k in {"nose", "mouth", "tip"} & face.keys(): face[k] = (R @ face[k][0] + up, R @ face[k][1])
        face["eyes"] = [(R @ q + up, R @ d) for q, d in face["eyes"]]
    return mesh, grip, face

# одежда: цвет корпуса, рукава, длина полы
COAT, PLATE, HIDE = rgb("1f7383"), rgb("7f9fae"), rgb("96502f")
LOOKS = {"": (VEST, LINEN, -4.6), "doppi": (VEST, LINEN, -4.6), "chapan": (COAT, COAT * 1.05, -11.0), "lamellar": (PLATE, rgb("657e93"), -7.0), "leather": (HIDE, rgb("bb7345"), -7.0)}

def build(p, look=""):
    VEST, SLEEVE, LOW = LOOKS[look]; plates = look in ("lamellar", "leather")
    """p — поза из moves.py. Возвращает сетку и точки: ладонь, глаза"""
    m = Mesh()
    pel, Rh, Rc, at = skeleton(p)
    legs(m, p, pel, Rh, PANTS, BOOT, EDGE)
    # --- туловище: жилет, в вырезе рубаха, золотая тесьма
    zs = np.linspace(-2.0, 12.2, 22); a = np.linspace(0, 2 * pi, 40, endpoint=False)
    w = np.interp(zs, [-2, 1, 3.5, 8, 10.5, 12.2], [6.6, 6.3, 5.8, 7.5, 6.6, 3.2]); d = np.interp(zs, [-2, 1, 3.5, 8, 10.5, 12.2], [4.9, 4.7, 4.3, 5.1, 4.5, 2.8])
    P = np.empty((22, 40, 3)); C = np.empty((22, 40, 3))
    for i, z in enumerate(zs):
        for j, q in enumerate(a):
            P[i, j] = at(w[i] * sin(q), d[i] * cos(q), z)
            off = abs((q + pi) % (2 * pi) - pi); cut = np.interp(z, [3, 5, 12], [0.0, 0.16, 0.62])
            C[i, j] = LINEN if off < cut else (GOLD if off < cut + 0.2 and z > 3 else VEST)
            if plates: C[i, j] = VEST * (0.55 if i % 4 == 0 else (1.18 if (j // 3 + i // 4) % 2 else 0.92))
    m.grid(P, C, TORSO)
    # полы жилета ниже пояса, качаются
    zs = np.linspace(2.6, LOW, 7); P = np.empty((7, 40, 3)); C = np.empty((7, 40, 3))
    for i, z in enumerate(zs):
        k = i / 6
        for j, q in enumerate(a):
            P[i, j] = at((5.9 + (1.9 if LOW > -9 else 2.8) * k) * sin(q), (4.4 + (1.6 if LOW > -9 else 3.6) * k) * cos(q) - p["drift"] * k * 1.6, z)
            C[i, j] = GOLD if i == 5 and j % 3 else (VEST * 0.92 if i < 6 else NIGHT)
    m.grid(P, C, TORSO)
    ring = lambda z, wx, wy: [at(wx * sin(q), wy * cos(q), z) for q in np.linspace(0, 2 * pi, 25)]
    m.tube(ring(3.4, 6.2, 4.7), [1.35] * 25, RED, SASH, cap=False, n=8)
    m.ball(at(0.6, 5.4, 3.4), (1.9, 1.2, 1.7), GOLD, SASH, Rc)
    dr = p["drift"]
    m.tube([at(-2.2, 5.0, 2.6), at(-2.8, 5.6 - dr * .6, 0.0), at(-3.0, 5.4 - dr * 1.6, -3.4)], [1.1, 1.2, 1.3], RED, SASH, flat=0.6)
    m.tube([at(-6.2, 1.0, 9.8), at(-2.5, 5.4, 7.6), at(2.8, 5.2, 5.0), at(6.0, 1.0, 3.4)], [0.9] * 4, BOOT, TORSO, n=8)
    m.tube([at(-6.2, -1.0, 9.8), at(-2, -5.3, 8.0), at(3, -5.0, 5.0), at(6.0, -1.0, 3.4)], [0.9] * 4, BOOT, TORSO, n=8)
    bag = at(-7.2, 0.6, 1.2 + p["bag"])
    m.ball(bag, (1.9, 2.9, 3.0), BOOT * 1.1, POUCH, Rc); m.ball(bag + Rc @ v3(0.4, 0, 1.4), (1.8, 3.0, 1.6), EDGE, POUCH, Rc)
    m.ball(bag + Rc @ v3(1.9, -0.4, 0.8), (0.7, 0.8, 0.8), GOLD, POUCH)
    if p.get("torch"):                       # факел в левой: рука поднята и чуть живёт вместе с движением
        q = p["hand_l"]; p = dict(p, hand_l=(-13.4 + .10 * (q[0] + 8.8), 9.6 + .12 * (q[1] - 1.6), 6.4 + .12 * (q[2] + 10.8)))
    grip = arms(m, p, Rc, at, SLEEVE, EDGE, SKIN, VEST * 1.1 if plates else None)
    wick = m.left
    if p.get("torch"):
        d = Rc @ unit(v3(.40, -.40, 1)); wick = m.left + d * 11.5; wood = rgb("6b4426")
        m.tube([m.left - d * 5.5, m.left + d * 6.5], [1.15, 1.35], wood, BRAND, n=8)
        m.tube([m.left + d * 5.4, m.left + d * 8.0, m.left + d * 10.6], [2.3, 2.8, 2.2], np.array([rgb("7a4a34"), rgb("3a2226"), rgb("b0502a")]), BRAND, n=10)
    # --- шея, голова
    neck = at(0, 0.3, 11.6)
    Rk = rz(p["look"]) @ rx(p["nod"]) @ rx(p["lean"] * 0.35)
    head = neck + rx(p["lean"] * 0.7) @ v3(0, -0.8, 11.0)
    hp = lambda x, f, z: head + Rk @ v3(-x, -f, z)
    m.tube([neck - v3(0, 0, 1), head], [2.7, 2.7], SHADE, HEAD)
    m.ball(hp(0, 0.8, -0.8), (9.2, 8.5, 8.9), SKIN, HEAD, Rk, 16)
    m.ball(hp(0, 9.3, -2.6), (1.3, 1.5, 1.2), SKIN * 1.08, HEAD, Rk, 6)
    for sgn in (1, -1):
        m.ball(hp(sgn * 9.4, -0.2, -2.2), (1.3, 1.9, 2.5), SKIN * 0.95, HEAD, Rk, 8)
    m.ball(hp(-9.9, 0.2, -5.2), (0.9, 0.9, 1.0), GOLD, HEAD, n=6)
    # --- волосы: густая копна, вихры торчат вверх и назад
    m.ball(hp(0, -1.3, 1.6), (10.0, 9.4, 9.6), HAIR, HAIRS, Rk, 18)
    sway = p["sway"]
    for k in range(56):
        el = 0.25 + 1.25 * ((k * 0.618) % 1.0); az = k * 2.39996
        dirv = v3(sin(az) * cos(el), cos(az) * cos(el), sin(el))
        if dirv[1] < -0.25 and el < 0.75: continue            # лицо открыто
        base = hp(0, -1.3, 1.6) + Rk @ (dirv * 8.0)
        up = 0.10 + 0.25 * sin(k * 1.7)
        lean = Rk @ unit(dirv * v3(0.7, 1, 1) + v3(0.55 * sin(k * 3.1), 0.30 * cos(k * 2.3) + 0.14 * sway, up))
        long = (3.2 + 1.9 * ((k * 0.37) % 1.0)) * (1.0 if el < 1.0 else 0.35)
        tip = base + lean * long + v3(0, sway * 0.8, 0)
        c = [LOCK, HAIR * 1.15, HAIR, LOCK, HAIR, GLINT][k % 6]
        m.tube([base, base * .5 + tip * .5, tip], [2.5, 1.7, 0.3], np.array([HAIR, c, c]), HAIRS, n=8)
    for x, l, c in ((-7.4, 6.4, HAIR * 1.1), (-4.6, 5.2, LOCK), (-1.8, 4.0, GLINT * 0.9), (1.4, 5.0, LOCK), (4.6, 4.0, HAIR * 1.1), (7.4, 6.4, LOCK)):
        b = hp(x * 0.8, 5.6, 8.2 if look != "doppi" else 4.6); q = 8.9 - x * x * 0.055
        m.tube([b, hp(x, q - .4, 7.0 if look != "doppi" else 4.4), hp(x + 1.0 + sway * 0.4, q, 7.4 - l)], [2.6, 2.0, 0.4], np.array([HAIR, c, c]), HAIRS, n=8)
    if look == "doppi":
        # тюбетейка: золотой кант, бирюзовый узор, гранёный верх
        zc = (4.6, 5.6, 6.6, 7.6, 8.6, 10.4, 12.0, 12.6); rc = (10.9, 10.9, 10.8, 10.7, 10.5, 9.4, 6.0, 1.0)
        a = np.linspace(0, 2 * pi, 32, endpoint=False); P = np.empty((8, 32, 3)); C = np.empty((8, 32, 3))
        for i in range(8):
            for j, q in enumerate(a):
                P[i, j] = hp(rc[i] * sin(q), -0.6 + rc[i] * 1.0 * cos(q), zc[i])
                C[i, j] = GOLD if i < 2 else (SILK if i in (3, 4) and (j + i) % 4 < 2 else DEEP * (1.35 if j % 8 == 0 else 1.0))
        m.grid(P, C, HAIRS)
    # --- шарф: ворот и два конца по ветру
    n0 = at(0, 0.4, 11.2)
    for z, r, c in ((0.0, 5.1, JADE), (1.5, 4.6, SILK)):
        m.tube([n0 + Rc @ v3(r * sin(q), r * 0.86 * cos(q), z) for q in np.linspace(0, 2 * pi, 25)], [1.55] * 25, c, SCARF, cap=False, n=8)
    for t, (long, col) in enumerate(((13.0, JADE), (9.5, SILK))):
        pts = []
        for j in range(8):
            s = j / 7
            flow = p["flow"]                      # 0 висит, 1 летит назад
            wave = sin(p["wave"] - s * 4.2 - t) * s * (1.0 + 2.4 * flow)
            pts.append(at(-3.2 + t * 2.4, -4.2, 10.8) + v3(wave * 0.8, s * long * (0.18 + 0.78 * flow), -s * long * (0.92 - 0.72 * flow) + wave * flow))
        cs = np.repeat(col[None], 8, 0); cs[-1] = GOLD
        m.tube(pts, [1.5, 1.7, 1.8, 1.9, 2.0, 2.0, 1.9, 1.7], cs, TAIL, side=v3(0, 0, 1) if p["flow"] > .5 else v3(1, 0, 0), flat=0.45, n=10)
    eyes = [(hp(sgn * 4.1, 7.0, -0.8), Rk @ unit(v3(-sgn * 0.55, -1, 0))) for sgn in (1, -1)]
    face = {"eyes": eyes, "nose": (hp(0, 9.3, -2.4), Rk @ v3(0, -1, 0)), "mouth": (hp(0, 7.8, -6.2), Rk @ v3(0, -1, 0)), "tip": (wick, v3(0, 0, 1)), "blink": p["blink"]}
    return lay(m.done(), grip, face, p)
