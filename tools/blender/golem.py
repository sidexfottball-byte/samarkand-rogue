# Голем из простого обожжённого кирпича, стянут железом: в груди топка, в спине жаркий кирпич, на нём всё и держится.
# Ни куполов, ни изразцов: архитектуру Узбекистана в персонажах не показываем (решение автора, 23.12).
# Каждый кирпич отдельный: так он собирается из груды и рассыпается обратно. Движения: см. MOVES внизу.
import numpy as np
from math import sin, cos, pi
from body import Mesh, rgb, unit, v3, rx, ry, rz, bend, HEAD, TORSO, SASH, ARM_R, ARM_L, LEG_R, LEG_L
HAT, GEAR, GLOW = 12, 14, 15
CLAY, PALE, DARK, MORTAR, SOOT = map(rgb, ("c78850", "deb27a", "a2603a", "7a5644", "4a2c2a"))
IRON, RUST = map(rgb, ("5f6672", "7c5548"))
EMBER, HOT = v3(1, .562, .14), v3(1, .951, .362)                       # эти два цвета light.gdshader оставляет гореть в темноте: на картинке 1/0.6/0.2 и 1/0.95/0.4
SEED = 3                                                              # расклад груды: жаркий кирпич на виду
CORNER = np.array([[-1, -1], [1, -1], [1, 1], [-1, 1]], float)

def tone(c, k): return c + (np.array([.13, .07, .21]) - c) * -k if k < 0 else c + (np.array([1, .94, .74]) - c) * k
def ease(x): x = np.clip(x, 0, 1); return x * x * (3 - 2 * x)

class Heap(Mesh):
    """сетка, где каждый кирпич помнит себя: kind говорит, куда ему лечь в груде"""
    def __init__(self): super().__init__(); self.kind = []; self.rim = []; self.seat = None; self.sway = 0; self.rng = np.random.default_rng(11)
    def grid(self, P, col, part, kind=""): super().grid(P, col, part); self.kind.append(kind)
    def box(self, at, half, col, part, R=np.eye(3), kind=""):
        half = np.array(half, float); P, N, k = [], [], 0
        for ax in range(3):
            for s in (-1, 1):
                q = np.zeros((4, 3)); q[:, ax] = s; q[:, [(ax + 1) % 3, (ax + 2) % 3]] = CORNER ; P.append(q * half); n = np.zeros(3); n[ax] = s; N += [n] * 4
        P = np.concatenate(P); self.v.append(P @ R.T + at); self.n.append(np.array(N) @ R.T); self.c.append(np.repeat(np.asarray(col, float)[None], 24, 0)); self.i.append(np.full(24, part))
        self.f.append(np.arange(24).reshape(6, 4) + self.k); self.k += 24; self.kind.append(kind)
    def clay(self):
        """кирпичи все немного разные: обожжённые, бледные, с копотью"""
        u = self.rng.random(2); c = CLAY if u[0] < .62 else (PALE if u[0] < .82 else DARK); return tone(c, (u[1] - .5) * .24)

def frame(u, ref):
    """оси вдоль руки: третья смотрит по u"""
    x = unit(np.cross(ref, u)); return np.stack([x, np.cross(u, x), u], 1)

def wall(m, at, Rc, z, h, w, d, part, i, hole=None, back=None, col=None):
    """ряд кладки: раствор внутри, кирпичи по кругу со сдвигом через ряд"""
    m.box(at(0, 0, z), (w - .5, d - .5, h * .52), MORTAR, part, Rc, "core")
    n = max(2, int(round(w * 2 / 5.4))); step = w * 2 / n
    for side in (1, -1):
        xs = [-w + step * (q + .5) for q in range(n)] if i % 2 else [-w + step * q for q in range(n + 1)]
        for x in xs:
            a, b = max(-w, x - step / 2), min(w, x + step / 2); x, half = (a + b) / 2, (b - a) / 2
            if side > 0 and hole and abs(x) < hole + half * .4: continue
            hot = side < 0 and back is not None and abs(x) < 4.6
            m.box(at(x, side * (d - .7), z), (half - .28, 1.0, h / 2 - .26), col if col is not None else (tone(m.clay(), -.45) if hot else m.clay()), part, Rc)
    k = max(1, int(round(d * 2 / 5.8))); step = d * 2 / k
    for side in (1, -1):
        for q in range(k): m.box(at(side * (w - .7), -d + step * (q + .5), z), (1.0, step / 2 - .28, h / 2 - .26), col if col is not None else m.clay(), part, Rc)

def right_arm(m, part, elbow, u, F):
    # сторожевая башня: кладка расширяется, железный пояс, зубцы вместо костяшек
    for q, w in ((.8, 3.9), (4.2, 4.3), (7.6, 4.7)): m.box(elbow + u * q, (w, w, 1.6), m.clay(), part, F @ rz(.16 * (1 if q != 4.2 else -1)), "" if q < 1 else "drum1")
    m.box(elbow + u * 9.9, (5.1, 5.1, .7), IRON, part, F, "drum2"); g = elbow + u * 13.0; m.box(g, (5.7, 5.7, 2.5), tone(CLAY, -.04), part, F, "drum2")
    for ax in range(4):                                              # бойницы и пояс под зубцами
        Rq = F @ rz(ax * pi / 2)
        for x in (-2.6, 2.6): m.box(g + Rq @ v3(x, -5.75, 0), (.6, .25, 1.6), SOOT, GEAR, Rq, "drum2")
    m.box(elbow + u * 16.0, (6.5, 6.5, .75), RUST, part, F, "drum2")
    for x in (-1, 0, 1):
        for y in (-1, 0, 1):
            if x or y: m.box(elbow + u * 18.0 + F @ v3(x * 5.0, y * 5.0, 0), (1.45, 1.45, 1.5), m.clay(), part, F, "drum2")
    m.box(elbow + u * 17.2, (4.6, 4.6, .6), SOOT, part, F, "drum2")

def eyes(m, p, Rk, hp, f):
    for s in (1, -1): m.box(hp(s * 2.7, f, 1.6), (1.75, .8, .55), HOT if p["heat"] > .6 else EMBER, GLOW, Rk @ ry(-s * .38), "head")

def head(m, p, Rk, hp):
    # крепостная башня: щель под козырьком, железный пояс, зубцы, один отбит
    K = 1.18; at = hp; hp = lambda x, f, z: at(x * K, f * K, z * K); box = lambda c, half, *a: m.box(c, np.array(half) * K, *a)
    b = lambda z, w, d, h, c, part=HEAD, kind="head": box(hp(0, 0, z), (w, d, h), c, part, Rk, kind)
    b(-1.0, 5.6, 5.4, 1.0, tone(CLAY, -.05)); b(1.6, 5.1, 4.8, 1.7, SOOT); b(4.2, 6.2, 6.0, 1.0, tone(PALE, -.02)); eyes(m, p, Rk, hp, 5.0)
    for s in (1, -1): box(hp(s * 5.0, .4, 1.6), (.9, 5.0, 1.7), tone(CLAY, .05), HEAD, Rk, "head"); box(hp(0, -4.6, 1.6), (5.4, .8, 1.7), tone(CLAY, -.06), HEAD, Rk, "head")
    for i in range(3):                                               # три ряда кирпича со сдвигом
        for q in range(4):
            Rq = Rk @ rz(q * pi / 2); o = hp(0, 0, 0)
            for x in ((-3.9, 0, 3.9) if i % 2 else (-2.0, 2.0)): box(o + Rq @ v3(x, -5.3, 6.4 + i * 2.0) * K, (1.75, .7, .82), m.clay(), HAT, Rq, "tower")
    b(8.4, 5.4, 5.4, 3.0, MORTAR, HAT, "tower"); b(12.0, 6.5, 6.5, .8, IRON, HAT, "tower"); b(13.0, 5.0, 5.0, .4, SOOT, HAT, "tower")
    for x in (-1, 0, 1):
        for y in (-1, 0, 1):
            if (x or y) and (x, y) != (1, -1): m.rim.append(len(m.v)); box(hp(x * 5.1, y * 5.1, 14.2), (1.4, 1.4, 1.5), m.clay(), HAT, Rk, "tower")
    m.rim.append(len(m.v)); box(hp(5.1, -5.1, 13.2), (1.4, 1.4, .5), DARK, HAT, Rk @ rx(.3), "tower")
    m.seat = hp(0, -1.4, 13.2)                                       # вор стоит на башне между зубцами


# ---------- вор сверху: клинок в башне, по кладке пошли трещины ----------
def hilt(m, Rk, hp):
    """торчит рукоять: какой бы клинок ни был, над полом башни видно только её"""
    b = lambda z, half, c, part=GEAR: (m.rim.append(len(m.v)), m.box(hp(0, 2.6, z), half, c, part, Rk))
    b(15.9, (.5, .42, 2.3), rgb("5a2e2a")); b(18.6, (.8, .7, .55), rgb("f6bc55")); b(13.9, (2.3, .6, .45), rgb("f6bc55")); b(13.3, (1.1, .5, .5), rgb("dfeef2"))
    for x, y, l, q in ((3.4, 3.2, 1.7, .9), (-3.2, 3.6, 1.8, -.8), (2.6, .2, 1.4, 2.1), (-2.8, .6, 1.5, -2.0)): m.box(hp(x, y, 13.5), (l, .36, .3), HOT, GLOW, Rk @ rz(q))

SPLIT = ((-5.6, 15.4, 1.5, .8), (6.4, 17.2, 1.7, -.7), (-8.4, 18.4, 1.3, -.3), (8.0, 12.6, 1.4, .5), (-9.6, 13.4, 1.4, .7), (2.2, 17.6, 1.6, .2), (5.0, 3.2, 1.3, -.6), (-4.6, 2.6, 1.3, .5))
def cracks(m, at, Rc, deep):
    """трещины по корпусу: на второй ступени их вдвое больше и они белеют"""
    for q, (x, z, l, a) in enumerate(SPLIT):
        if q % 2 and not deep: continue
        i = min(6, int((z - .6) / 3.05 + .5)); d = (6.6, 7.2, 8.0, 9.0, 9.8, 10.0, 9.2)[i]; w = (7.6, 8.4, 9.6, 11.2, 12.6, 13.4, 13.0)[i]; k = 1.45 if deep else 1.0; c = HOT if deep and q % 3 else EMBER
        for side in (1, -1): m.box(at(x * side, side * (d + .35), z), (.42 * k, .35, l * k), c, GLOW, Rc @ ry(a * side)); m.box(at(x * side + .9, side * (d + .35), z + l * k * 1.2), (.36 * k, .35, l * .7 * k), c, GLOW, Rc @ ry(-a * side))
        if q < 5:
            for side in (1, -1): m.box(at(side * (w + .3), (q - 2) * 2.6, z), (.35, .42 * k, l * k), c, GLOW, Rc @ rx(a))

def veins(m, base, u, F, w, part, deep):
    """и по рукам"""
    for ax in range(4):
        Rq = F @ rz(ax * pi / 2 + .1)
        for h, x, a in (((2.0, .8, .6), (6.0, -1.0, -.5), (9.0, 1.4, .4)) if deep else ((4.4, .6, .55),)): m.box(base + u * h + Rq @ v3(x, -w - .25, 0), (.42, .4, 1.5), HOT if deep and ax % 2 else EMBER, GLOW, Rq @ ry(a))

# ---------- позы: плечи, кулаки и ступни в точках тела ----------
def base(): return dict(z=0, lean=.10, twist=0, roll=0, hr=(17.5, 3.5, -5.0), hl=(-17.5, 3.5, -5.0), fr=(6.2, .5, 0), fl=(-6.2, .5, 0), nod=0, look=0, heat=0)
def mix(a, b, k): return {q: (tuple(x + (y - x) * k for x, y in zip(a[q], b[q])) if isinstance(a[q], tuple) else a[q] + (b[q] - a[q]) * k) for q in a}
def key(path, t):
    """поза между опорными кадрами: путь из (время, поза)"""
    for (t0, a), (t1, b) in zip(path, path[1:]):
        if t <= t1: return mix(a, b, ease((t - t0) / (t1 - t0)))
    return dict(path[-1][1])
def of(**kw): p = base(); p.update(kw); return p
UP_ = of(z=1.4, lean=-.20, hr=(11.5, -1.0, 36.0), hl=(-11.5, -1.0, 36.0), nod=-.25, fr=(7.0, 2.5, 0), fl=(-7.0, -1.5, 0), heat=1)
DIP = of(z=-2.6, lean=.34, hr=(18.5, -2.5, -3.0), hl=(-18.5, -2.5, -3.0), nod=.1, fr=(7, 2, 0), fl=(-7, -1, 0))
FORE = of(z=-2.0, lean=.55, hr=(10.5, 25.0, 17.0), hl=(-10.5, 25.0, 17.0), nod=-.15, fr=(7, 3, 0), fl=(-7, -2, 0), heat=1)
DOWN = of(z=-5.0, lean=.86, hr=(9.0, 24.0, 12.5), hl=(-9.0, 24.0, 12.5), nod=-.35, fr=(7.6, 5.0, 0), fl=(-7.6, -6.0, 0), heat=1)
SLAM = [(0, of()), (.14, DIP), (.36, UP_), (.50, UP_), (.57, FORE), (.64, DOWN), (.80, DOWN), (1.0, of())]

def pose(anim, t, k, n):
    a = 2 * pi * k / max(1, n)
    if anim == "walk":                                                # шаг тяжёлый: переваливается, опирается на руки
        s, c = sin(a), cos(a); return of(z=-.4 - 1.0 * abs(c), roll=.09 * s, twist=.13 * c, lean=.18, nod=.05 * sin(2 * a), fr=(6.4, 5.5 * c, 3.4 * max(0, -s)), fl=(-6.4, -5.5 * c, 3.4 * max(0, s)),
                                      hr=(17.5, 4 - 7 * c, -5.0 + 2.5 * max(0, s)), hl=(-17.5, 4 + 7 * c, -5.0 + 2.5 * max(0, -s)))
    if anim == "idle": return of(z=-.5 + .5 * sin(a), hr=(17.5, 3.5, -4.6 + .5 * sin(a)), hl=(-17.5, 3.5, -4.6 + .5 * sin(a + .5)), nod=.03 * sin(a), heat=.5 + .5 * sin(a))
    if anim == "slam": return key(SLAM, t)
    if anim == "stuck": p = dict(DOWN); p.update(hr=(9, 24, 12.5 + .6 * max(0, sin(a))), hl=(-9, 24, 12.5 + .6 * max(0, -sin(a))), roll=.05 * sin(a), z=-5.0 + .5 * abs(sin(a)), heat=.5 + .5 * cos(a)); return p      # кулаки увязли, тянет
    if anim == "buck":                                                # сбрасывает вора: кренится, хватает руками воздух. Кадр — крен от -1 до 1
        q = 2 * t - 1; return of(z=-1.6 + 1.2 * abs(q), lean=.02, hr=(21 - 2 * q, 1, 10 + 9 * max(0, q) - 5 * max(0, -q)), hl=(-21 - 2 * q, 1, 10 + 9 * max(0, -q) - 5 * max(0, q)), fr=(8, 1.5, 0), fl=(-8, -1, 0), nod=-.12, heat=1)
    if anim == "hurt": s = [1, .8, .35][k % 3]; return of(lean=.10 - .34 * s, twist=.22 * s, roll=-.10 * s, z=-1.2 * s, nod=-.25 * s, hr=(19 + 2 * s, 1 - 2 * s, -2 + 8 * s), hl=(-19 - 2 * s, 1, -2 + 4 * s), fr=(7, 1 - 2 * s, 0), heat=1)
    return of()

def golem(anim, t, k, n):
    heat = 2 if anim.endswith("2") else (1 if anim[1:] in RIDDEN and anim[0] == "r" else 0); full = anim; anim = anim.rstrip("2")[1:] if heat else anim      # rwalk, rwalk2: под вором
    p = pose(anim, t, k, n); m = Heap(); pel = v3(0, 0, 13.0 + p["z"]); Rc = rx(p["lean"]) @ ry(p["roll"]) @ rz(p["twist"]); at = lambda x, f, z: pel + Rc @ v3(-x, -f, z); I = np.eye(3)
    # ноги: короткие столбы
    for part, s, foot in ((LEG_R, 1, p["fr"]), (LEG_L, -1, p["fl"])):
        hip = pel + rz(p["twist"] * .4) @ v3(-s * 5.6, 0, -1.0); sole = v3(-foot[0], -foot[1], foot[2])
        for q, (w, d, h) in ((.12, (3.7, 3.7, 1.9)), (.46, (4.1, 4.2, 1.9))): m.box(hip * (1 - q) + (sole + v3(0, 0, 2)) * q, (w, d, h), m.clay(), part, rz(.12 * s * (1 if q < .3 else -1)))
        m.box(hip * .28 + (sole + v3(0, 0, 2)) * .72, (4.35, 4.4, .75), IRON, part, I); m.box(sole + v3(0, -.9, 1.7), (4.7, 5.6, 1.75), tone(m.clay(), -.08), part, rz(-.1 * s))
    # корпус: семь рядов кладки, книзу уже
    H = 3.05; W = (7.6, 8.4, 9.6, 11.2, 12.6, 13.4, 13.0); D = (6.6, 7.2, 8.0, 9.0, 9.8, 10.0, 9.2)
    for i in range(7): wall(m, at, Rc, .6 + H * i, H, W[i], D[i], TORSO, i, hole=4.6 if 0 < i < 4 else None, back=i if 3 <= i <= 5 else None)
    m.box(at(0, 0, .6), (W[0] + .5, D[0] + .5, .8), IRON, SASH, Rc)                 # железный обруч
    # топка в груди: закопчённый проём с железной дверцей-решёткой, из него жар, вокруг трещины
    m.box(at(0, 6.4, 7.6), (4.6, 2.6, 3.7), SOOT, GEAR, Rc, "core"); m.box(at(0, 8.5, 7.4), (3.9, .7, 3.0), EMBER, GLOW, Rc); m.box(at(0, 8.8, 6.6), (2.6, .7, 1.5), HOT if p["heat"] > .6 else EMBER, GLOW, Rc)
    for x in (-1.4, 1.4): m.box(at(x, 9.8, 7.5), (.36, .4, 3.3), SOOT, GEAR, Rc)
    m.box(at(0, 9.6, 3.8), (4.9, .9, .8), RUST, SASH, Rc); m.box(at(0, 9.7, 11.4), (5.3, 1.0, .9), IRON, SASH, Rc)
    for s in (1, -1): m.box(at(s * 4.6, 9.4, 7.6), (.8, .8, 3.2), RUST, SASH, Rc)
    for x, z, l, q in ((5.6, 13.6, 1.8, .7), (-3.4, 14.4, 1.9, -.5), (-6.4, 10.6, 1.4, .6)): m.box(at(x, 10.0, z), (.36, .4, l), EMBER, GLOW, Rc @ ry(q), "spark")
    # спина: жаркий кирпич, вокруг копоть и трещины со светом
    if anim != "bare":
        m.box(at(0, -10.5, 12.7), (3.3, 1.5, 2.0), EMBER, GLOW, Rc, "key"); m.box(at(0, -11.7, 12.7), (2.1, .6, 1.1), HOT, GLOW, Rc, "key")
        for x, z, l, q in ((4.6, 15.2, 2.0, .9), (6.8, 17.0, 1.3, .3), (-4.4, 14.8, 1.5, -.5), (-4.4, 9.8, 2.0, .8), (-6.6, 7.4, 1.4, .3), (3.6, 9.4, 1.7, -.4)): m.box(at(x, -10.1, z), (.38, .4, l), EMBER, GLOW, Rc @ ry(q), "spark")
    # плечи и руки
    for part, s, h in ((ARM_R, 1, p["hr"]), (ARM_L, -1, p["hl"])):
        sh, hand = at(s * 15.0, 0, 16.0), at(*h) if anim != "walk" else at(*h); elbow, hand = bend(sh, hand, 10.5, 13.5, Rc @ v3(-s * 1.0, .75, -.2))
        Rs = Rc @ ry(-s * .16); m.box(sh + Rs @ v3(0, 0, 1.4), (5.0, 5.4, 2.4), m.clay(), part, Rs); m.box(sh + Rs @ v3(0, 0, 4.4), (5.5, 5.9, .9), IRON, part, Rs)
        m.box(sh + Rs @ v3(-s * .6, 0, 6.2), (3.7, 4.2, 1.1), m.clay(), part, Rs @ rz(.2)); m.box(sh + Rs @ v3(0, 0, -2.0), (4.2, 4.6, 1.4), m.clay(), part, Rs @ rz(.12))
        u = unit(elbow - sh); F = frame(u, v3(0, 1, .15)); m.box(sh + u * 5.6, (3.4, 3.5, 1.7), m.clay(), part, F); m.box(sh + u * 9.2, (3.7, 3.8, 1.7), tone(m.clay(), -.1), part, F @ rz(.3))
        u = unit(hand - elbow); F = frame(u, v3(0, 1, .15))
        if heat: veins(m, elbow, u, F, 4.7, part, heat > 1); w = unit(elbow - sh); veins(m, sh + w * 4.5, w, frame(w, v3(0, 1, .15)), 3.7, part, False)
        setattr(m, "tool" if s > 0 else "tool2", [(sh, 4.4, CLAY), (elbow, 3.9, tone(CLAY, -.08)), (elbow + u * 8, 4.8, tone(CLAY, .05)), (elbow + u * 11, 5.4, IRON), (elbow + u * 18, 6.4, PALE)])      # для маха: smear.py
        if s > 0:
            right_arm(m, part, elbow, u, F)
        else:                                                        # левая: кирпичный кулак в заклёпках
            for q, w in ((1.0, 3.8), (4.6, 4.3), (8.2, 4.8)): m.box(elbow + u * q, (w, w, 1.65), m.clay(), part, F @ rz(.22 * (1 if q != 4.6 else -1)))
            m.box(elbow + u * 10.7, (5.3, 5.3, .75), IRON, part, F); g = elbow + u * 14.8; m.box(g, (5.9, 5.9, 3.3), tone(CLAY, .02), part, F, "fist")
            for ax in range(4):
                Rq = F @ rz(ax * pi / 2)
                for x in (-1, 1): m.box(g + Rq @ v3(x * 3.6, -6.0, 0), (.9, .3, .9), IRON, GEAR, Rq, "fist")
            m.box(elbow + u * 18.4, (4.9, 4.9, .7), DARK, part, F, "fist")
    # голова
    Rk = Rc @ rx(p["nod"] - p["lean"] * .55) @ rz(p["look"]); o = at(0, 3.4, 20.6); hp = lambda x, f, z: o + Rk @ v3(-x, -f, z)
    head(m, p, Rk, hp)
    if anim == "buck": m.sway = (2 * t - 1) * .36
    if heat: hilt(m, Rk, lambda x, f, z: hp(x * 1.18, f * 1.18, z * 1.18)); cracks(m, at, Rc, heat > 1)
    if anim == "cold":                                                # остыл: кирпич вынут, жар погас
        for q in range(len(m.v)):
            if m.i[q][0] == GLOW: m.c[q] = m.c[q] * 0 + SOOT; m.i[q] = m.i[q] * 0 + GEAR
            if m.kind[q] == "key": m.v[q] = m.v[q] * 0 + m.v[q].mean(0)
    if anim in ("heap", "cold", "rise", "fall"): scatter(m, anim, t, k)
    return m

def scatter(m, anim, t, k):
    """кирпичи врозь: в груде каждый лежит на своём месте, при сборке снизу вверх летят по местам"""
    rng = np.random.default_rng(SEED); top = 48.0; tilt = {"tower": (v3(-7.5, -5.5, 6.0), rx(.5) @ ry(.75)), "head": (v3(5.5, 1.5, 6.5), rx(.9) @ rz(.5)), "fist": (v3(12.5, -5.0, 3.6), rz(.5) @ rx(.25)), "drum1": (v3(-14.5, -1.0, 4.4), rz(.6) @ rx(1.4)), "drum2": (v3(14.0, 4.5, 6.0), rz(-.3) @ rx(-1.3))}; whole = {}
    for q, name in enumerate(m.kind):
        if name in tilt or name == "key": whole.setdefault(name, []).append(m.v[q])
    whole = {a: np.concatenate(b).mean(0) for a, b in whole.items()}
    for q in range(len(m.v)):
        v, name = m.v[q], m.kind[q]; c = v.mean(0); u = rng.random(7); size = np.ptp(v, axis=0).max()
        if name in tilt: hub = whole[name]; goal, R = tilt[name]; goal = goal + R @ (c - hub)
        elif name == "key": hub = whole[name]; R = rx(-.35) @ rz(pi + .25); goal = v3(.5, -10.6, 6.6) + R @ (c - hub)
        else:
            r = u[0] ** .55; g = 2 * pi * u[1]; goal = v3(19.5 * r * cos(g), 11.0 * r * sin(g), 1.2 + 12.5 * (1 - r) ** .8 * (.25 + .75 * u[2])); R = rz(6 * u[3]) @ rx((u[4] - .5) * 1.5) @ ry((u[5] - .5) * 1.2)
            if name in ("spark", "core"): goal[2] = 1.0
        low = np.clip(c[2] / top, 0, 1)
        if anim in ("heap", "cold"): far = 1.0
        elif anim == "rise": far = 1 - ease((t * 1.05 - .52 * low - .08 * u[6]) / .42)
        else: far = np.clip((t * 1.12 - .22 * low - .10 * u[6]) / .62, 0, 1)
        if anim == "fall":                                           # падение: сперва вниз, раскатывается у пола, раз подскочив
            z = max(goal[2], c[2] - (c[2] - goal[2]) * min(1, far * 1.45) ** 2) + 3.4 * sin(pi * np.clip((far - .69) / .31, 0, 1)) * u[2]; w = far ** 1.4
            here = np.array([c[0] + (goal[0] * 1.0 - c[0]) * w, c[1] + (goal[1] - c[1]) * w, z])
        else: here = c * (1 - far) + goal * far + v3(6 * sin(pi * far) * (1 if c[0] > 0 else -1), 0, (6 + 8 * u[2]) * sin(pi * far))
        lone = name in ("spark", "core"); turn = np.eye(3) * (1 - far) + R * far if not lone else np.eye(3) * max(.01, 1 - far * (1 if name == "spark" else 2))
        if not lone and 0 < far < 1: a, _, b = np.linalg.svd(turn); turn = a @ b
        jit = v3(.5 * (1 if (q + k) % 2 else -1) * (k % 2), 0, 0) if anim == "heap" and k < 2 else 0
        m.v[q] = (v - c) * (1 + (.22 * far if not name else 0)) @ turn.T + here + jit; m.n[q] = m.n[q] @ turn.T
RIDDEN = ("idle", "walk", "slam")
MOVES = {"idle": 8, "walk": 12, "slam": 15, "stuck": 6, "hurt": 3, "rise": 14, "fall": 12, "heap": 2, "cold": 1, "buck": 11, "ridle": 8, "rwalk": 12, "rslam": 15, "ridle2": 8, "rwalk2": 12, "rslam2": 15}
