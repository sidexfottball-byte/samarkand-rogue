# Аждаха, третий слуга Нигоры: огромный огненный змей без лап. Голова на поднятой шее снимается как все чудища (mobs.py),
# а тело лежит на полу отдельными кусками в шестнадцать поворотов: в игре они тянутся за головой цепочкой (ajdaha.gd).
# Никакой архитектуры (решение автора). Вперёд = -Y, вправо от змея = -X.
import numpy as np
from math import sin, cos, pi
from body import Mesh, rgb, unit, v3, rx, ry, rz, INK, HEAD, HAIRS, TORSO, SASH, ARM_L
from beasts import tone, mix, keys, HAT, GEAR, GLOW
SCALE, DEEP, MOSS, BACK = map(rgb, ("235446", "102a2b", "4a8650", "18242a"))
GOLD, OLD, BELLY, BONE = map(rgb, ("e8a93c", "9a5a26", "d9923e", "f6e6c0"))
GUM, TONGUE = map(rgb, ("5a1420", "d8424a"))
EMBER, HOT = v3(1, .562, .14), v3(1, .951, .362)                      # горят и в темноте (light.gdshader)

def line(m, p, r, c, part, **kw): m.tube(p, r if isinstance(r, (list, tuple)) else [r] * len(p), c, part, n=kw.pop("n", 9), **kw)
def curve(p, n):
    """гладкая линия через точки"""
    p = np.array(p, float); q = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]]); out = []
    for t in np.linspace(0, len(p) - 1, n):
        i = min(int(t), len(p) - 2); u = t - i; a, b, c, d = q[i:i + 4]
        out.append(.5 * (2 * b + (c - a) * u + (2 * a - 5 * b + 4 * c - d) * u * u + (3 * b - a - 3 * c + d) * u ** 3))
    return np.array(out)

def fin(m, p0, up, back, h, r, heat):
    """гребень: костяной плавник, край тлеет"""
    a, b, c = p0, p0 + up * h * .6 + back * h * .35, p0 + up * h + back * h * .95
    line(m, [a, b, c], [r, r * .7, .2], np.array([OLD, GOLD, HOT if heat > .6 else GOLD]), GEAR, n=7, flat=.45)

def ajdaha(anim, t, k, n):
    a = 2 * pi * k / max(1, n); s1, c1 = sin(a), cos(a); m = Mesh()
    # шея (вперёд, вверх) от пола до затылка; наклон морды, поворот, пасть, капюшон, жар в горле, язык
    N = np.array([[-34, 9.0], [-20, 9.5], [-7, 20], [-7, 39], [3, 53]], float); nod, turn, jaw, hood, heat, lick = .10, 0.0, .10, .35, .35 + .15 * s1, 0.0; sway = 1.6 * s1
    N[3] += (.8 * s1, .6 * c1); N[4] += (1.5 * s1, 1.0 * c1)
    if anim == "idle": lick = max(0.0, sin(2 * a)) if k >= n // 2 else 0.0
    elif anim == "crawl":                                             # ползёт: шея ниже, голова ходит из стороны в сторону
        N = np.array([[-36, 9.0], [-22, 9.5], [-8, 15], [-1, 28], [12, 37]], float); N[3:, 1] += 1.2 * s1; sway = 5.0 * s1; turn = -.16 * c1; nod = .05; lick = max(0.0, sin(3 * a)) * .8; hood = .15
    elif anim == "roar":                                              # вырос, раскрыл капюшон, ревёт огнём
        u = float(keys(t, (0, 0), (.3, 1), (.85, 1), (1, .7))); q = .8 * (-1) ** k * u
        N = np.array([[-34, 9.0], [-20, 9.5], [mix(-7, -9, u), 22 + 3 * u], [mix(-7, -14, u), 39 + 9 * u], [mix(3, -3, u) + q, 53 + 13 * u]], float); nod = mix(.1, -.55, u); jaw = mix(.1, 1.15, u); hood = mix(.35, 1.0, u); heat = mix(.35, 1.2, u); sway = q
    elif anim == "coil":                                              # подобрался перед броском
        u = float(keys(t, (0, 0), (.8, 1), (1, 1))); q = .9 * (-1) ** k * u
        N = np.array([[-34, 9.0], [-20, 9.5], [mix(-7, -10, u), 20 + 2 * u], [mix(-7, -22, u), mix(39, 37, u)], [mix(3, -14, u) + q, mix(53, 44, u)]], float); nod = mix(.1, .02, u); jaw = mix(.1, .62, u); hood = mix(.35, 1.0, u); heat = mix(.35, .95, u); sway = 0
    elif anim == "lunge":                                             # выстрелил головой вперёд, щёлкнул пастью
        u = float(keys(t, (0, 0), (.22, 1), (.6, 1), (1, .25))); jaw = float(keys(t, (0, .7), (.2, 1.2), (.42, 1.1), (.52, .02), (1, .1))); hood = mix(.8, .1, u); heat = .9; nod = .06; sway = 0
        N = np.array([[-34, 9.0], [-20, 9.5], [mix(-10, 3, u), mix(20, 15, u)], [mix(-14, 21, u), mix(34, 20, u)], [mix(-4, 38, u), mix(42, 23, u)]], float)
    elif anim == "blow":                                              # огонь из пасти: шею трясёт
        q = .9 * (-1) ** k; N = np.array([[-34, 9.0], [-20, 9.5], [-7, 21], [-2, 36 + .5 * q], [11 + q, 44]], float); nod = .22; jaw = 1.15; hood = .9 + .1 * s1; heat = 1.25; sway = 1.5 * s1
    elif anim == "spit":                                              # набрал огня и швырнул комья вверх
        u = float(keys(t, (0, 0), (.45, 1), (.6, -1), (.75, -.8), (1, 0))); w = max(0.0, u); v = max(0.0, -u)
        N = np.array([[-34, 9.0], [-20, 9.5], [-7 - 4 * w + 3 * v, 21], [-7 - 11 * w + 9 * v, 39 + 2 * w - 4 * v], [3 - 13 * w + 19 * v, 53 + 3 * w - 8 * v]], float); nod = .1 - .5 * w - .15 * v; jaw = .1 + .1 * w + 1.05 * v; hood = .4 + .6 * abs(u); heat = .4 + .85 * abs(u); sway = 0
    elif anim == "buck":                                              # вор на загривке: кадр это крен от -1 до 1
        x = 2 * k / (n - 1) - 1; N = np.array([[-34, 9.0], [-20, 9.5], [-9, 22], [-9, 42 - 3 * x * x], [2, 56 - 7 * x * x]], float); sway = 17 * x; turn = -.32 * x; nod = -.12; jaw = .75; hood = .25; heat = .95; s1 = x
    elif anim == "fall":                                              # огонь гаснет, шея валится на пол
        u = float(keys(t, (0, 0), (.25, 0), (.8, 1), (1, 1))); r = float(keys(t, (0, 0), (.2, 1), (.45, 0), (1, 0)))
        N = np.array([[-34, 9.0], [-20, 9.5], [mix(-7, -4, u) - 3 * r, mix(20, 10, u)], [mix(-7, 11, u) - 7 * r, mix(39, 9.5, u) + 5 * r], [mix(3, 26, u) - 6 * r, mix(53, 10, u) + 8 * r]], float); nod = .1 - .5 * r + .05 * u; jaw = .1 + .9 * r + .25 * u; hood = mix(.5, 0, u); heat = mix(.5, 0, min(1, u * 1.2)) + .6 * r; sway = 9 * u; turn = -.25 * u
    elif anim == "dive":                                              # нырнул: шея дугой, голова уходит в пол
        u = float(keys(t, (0, 0), (1, 1))); N = np.array([[-34, 9.0], [-20, mix(9.5, 14, u)], [mix(-7, -4, u), mix(20, 34, min(1, u * 1.6)) - 8 * max(0, u - .6)], [mix(-7, 11, u), mix(39, 14, u) + 14 * sin(pi * u)], [mix(3, 19, u), mix(53, -34, u) + 12 * sin(pi * u)]], float); nod = mix(.1, 1.25, u); jaw = mix(.1, .3, u); hood = mix(.4, 0, u); heat = 1.2; sway = 0
    elif anim == "burst":                                             # вырвался из пола столбом, пасть вверх
        u = float(keys(t, (0, 0), (.55, 1), (1, .92))); q = .7 * (-1) ** k; N = np.array([[-3, -34], [-2, -14], [0, mix(-16, 14, u)], [q, mix(-22, 40, u)], [2, mix(-26, 66, u)]], float); nod = -.75; jaw = 1.2; hood = .9; heat = 1.3; sway = q
    m.pose = None
    sp = curve(N, 15); side = lambda i: sway * (i / 14) ** 1.6
    P = np.array([v3(side(i), -f, h) for i, (f, h) in enumerate(sp)]); T = np.gradient(P, axis=0); T /= np.linalg.norm(T, axis=1)[:, None]
    rad = np.interp(np.arange(15), [0, 4, 8, 11, 14], [11.0, 11.0, 10.2, 8.8, 7.6])
    X = v3(1, 0, 0); back = [unit(np.cross(X, q)) for q in T]; back = [q if q.dot(v3(0, 1, .4)) > 0 else -q for q in back]
    band = np.array([DEEP if i % 2 else SCALE for i in range(15)])
    m.tube(P, rad, band, TORSO, side=X, n=22, cap=True)
    for i in range(14):                                               # чешуйчатые пояса по спине
        b = back[i]; pts = [P[i] + (X * cos(w) + b * sin(w)) * (rad[i] + .35) for w in np.linspace(-.35, pi + .35, 13)]
        line(m, pts, [.5] + [1.25] * 11 + [.5], MOSS if i % 2 else tone(SCALE, .12), HAT, n=6, flat=.7)
    for i in range(1, 15):                                            # брюхо: широкие пластины, между ними жар
        b = -back[i]; pts = [P[i] + (X * sin(w) + b * cos(w)) * (rad[i] + .5) for w in np.linspace(-.85, .85, 9)]
        line(m, pts, [.6] + [2.1] * 7 + [.6], BELLY if i % 2 else tone(BELLY, .25), GEAR, n=7, flat=.6)
        if i > 3 and heat > .3:
            q = P[i] + T[i] * 1.9; pts = [q + (X * sin(w) + b * cos(w)) * (rad[i] + .6) for w in np.linspace(-.5, .5, 5)]
            line(m, pts, [.2, .5 + .6 * heat, .7 + .8 * heat, .5 + .6 * heat, .2], EMBER if heat < .9 else HOT, GLOW, n=5)
    for i in range(0, 14): fin(m, P[i] + back[i] * (rad[i] - .8), back[i], -T[i], 7.5 + 4.5 * sin(pi * i / 14) + 1.0 * (i % 2), 2.6, heat)
    # трещины огня по бокам шеи
    for s in (1, -1):
        for i in (3, 6, 9, 12):
            q = [P[i + d] + (X * s * cos(w) - back[i] * sin(w)) * (rad[i] + .9) for d, w in ((-1, .05), (0, -.35), (0, .2), (1, -.1))]; line(m, q, [.3, .7 + .5 * heat, .6 + .5 * heat, .2], EMBER if heat < .9 else HOT, GLOW, n=5)
    # голова: лепится отдельно и потом растёт, иначе на такой шее она мелкая
    neck = m; m = Mesh()
    hc = P[-1] + v3(0, -3.5, 3.0); Rk = rz(turn) @ rx(nod); hp = lambda x, f, h: hc + Rk @ v3(-x, -f, h)
    for s in (1, -1):                                                 # капюшон из шипастых перьев
        for q in range(6):
            w = -.75 + q * .42; ln = (13, 18, 22, 21, 17, 12)[q] * (.55 + .6 * hood); d = Rk @ unit(v3(-s * (.55 + .5 * hood) * cos(w * .6), .75 - .35 * hood, sin(w) * .95 + .12)); b0 = hp(s * 7.5, -3 - .5 * q, 1.5 + 2.6 * (q - 2.2))
            line(m, [b0, b0 + d * ln * .5 + v3(0, 0, .8), b0 + d * ln], [2.7, 2.3, .15], np.array([DEEP, SCALE if q % 2 else MOSS, GOLD]), HAIRS if q % 2 else SASH, n=7, flat=.5)
            if hood > .6: line(m, [b0 + d * ln * .35, b0 + d * ln * .8], [.9, .3], EMBER, GLOW, n=5)
    m.ball(hp(0, 0, 1.5), (10.0, 10.5, 8.2), SCALE, HEAD, Rk, 15)
    for s in (1, -1): m.ball(hp(s * 7.0, 1.5, -2.0), (5.4, 8.0, 5.2), tone(SCALE, -.12), HEAD, Rk, 11)      # щёки
    m.tube([hp(0, 4, 2.2), hp(0, 13, 1.0), hp(0, 22, -.4), hp(0, 27, -.8)], [9.2, 7.6, 6.2, 4.6], np.array([SCALE, SCALE, tone(SCALE, .1), MOSS]), HEAD, side=Rk @ X, n=18, flat=.62)      # верхняя челюсть
    for q in range(5): line(m, [hp(-3.4 + .3 * q, 4 + 4.6 * q, 8.0 - 1.35 * q), hp(0, 2.6 + 4.6 * q, 9.2 - 1.4 * q), hp(3.4 - .3 * q, 4 + 4.6 * q, 8.0 - 1.35 * q)], [.7, 1.5, .7], GOLD if q % 2 == 0 else OLD, GEAR, n=6, flat=.6)      # золотые щитки на морде
    for s in (1, -1): m.ball(hp(s * 2.6, 27.0, 1.9), (1.9, 2.2, 1.5), MOSS, HEAD, Rk, 8); m.ball(hp(s * 2.8, 28.7, 1.9), (1.0, .9, .9), INK if heat < .8 else EMBER, HAIRS if heat < .8 else GLOW, Rk, 6)
    # глаза: щель зрачка в огне, над ними золотая бровь
    for s in (1, -1):
        m.ball(hp(s * 7.1, 8.6, 4.4), (2.9, 3.7, 3.0), INK, HAIRS, Rk, 9); m.ball(hp(s * 7.9, 9.2, 4.5), (2.5, 2.9, 2.4), EMBER, GLOW, Rk, 9); m.ball(hp(s * 9.2, 10.0, 4.6), (1.3, 1.7, 1.5), HOT, GLOW, Rk, 7); m.ball(hp(s * 10.2, 10.6, 4.6), (.7, .55, 1.7), INK, HAIRS, Rk, 6)
        line(m, [hp(s * 3.2, 14.5, 5.6), hp(s * 7.0, 11.2, 8.0), hp(s * 9.8, 4.5, 8.6), hp(s * 11.0, -2, 9.4)], [1.1, 2.3, 2.2, .3], np.array([OLD, GOLD, GOLD, HOT]), GEAR, n=8)
        w0 = [hp(s * 5.4, -2, 8.0), hp(s * 9.5, -9, 14.0), hp(s * 13.0, -19, 17.0), hp(s * 13.0, -28, 23.0), hp(s * 9.5, -32, 31.0)]; line(m, curve(w0, 9), [3.9, 3.8, 3.5, 3.2, 2.8, 2.3, 1.7, 1.0, .15], np.array([DEEP, BACK, OLD, OLD, GOLD, GOLD, BONE, BONE, BONE]), HAT, n=10)      # рога назад
        line(m, curve([hp(s * 4.6, 25, -1.8), hp(s * 13, 27, 1 + 1.5 * s1), hp(s * 20, 20, -4 + 2 * c1), hp(s * 25, 10, -9 - 2 * s1)], 8), [1.5, 1.4, 1.3, 1.2, 1.0, .8, .6, .15], np.array([GOLD] * 5 + [HOT] * 3), GEAR, n=6)      # усы
    # пасть
    Rj = Rk @ rx(jaw * .8); jp = lambda x, f, h: hp(0, 3, -3.6) + Rj @ v3(-x, -f, h)
    m.tube([jp(0, -2, -1), jp(0, 8, -1.8), jp(0, 17, -1.4), jp(0, 21.5, -.8)], [7.6, 6.6, 5.0, 3.2], np.array([DEEP, BELLY, BELLY, OLD]), SASH, side=Rk @ X, n=14, flat=.46)
    m.tube([hp(0, 6, -2.6), hp(0, 22, -3.6)], [6.4, 4.4], GUM, HAIRS, side=Rk @ X, n=10, flat=.3)
    if jaw > .3 or heat > .8: m.ball(hp(0, 5.0, -5 - 3 * jaw), (5.4, 6.5, 2.4 + 3 * jaw), HOT if heat > .9 else EMBER, GLOW, Rk, 10)
    for s in (1, -1):
        for x, f, ln, r in ((2.8, 25.0, 9.5, 1.6), (4.8, 19.0, 4.8, 1.2), (5.9, 14.0, 6.2, 1.3), (6.6, 9.0, 4.4, 1.1)): b0 = hp(s * x, f, -2.6); line(m, [b0, b0 + Rk @ v3(-s * .5, .4, -ln * .55), b0 + Rk @ v3(-s * .1, 1.6, -ln)], [r, r * .8, .12], BONE, GEAR, n=6)
        for x, f, ln, r in ((2.2, 20.0, 6.0, 1.3), (4.6, 14.5, 4.4, 1.1), (5.6, 9.5, 4.8, 1.1)): b0 = jp(s * x, f, .6); line(m, [b0, b0 + Rj @ v3(-s * .7, .2, ln * .55), b0 + Rj @ v3(-s * .4, 1.0, ln)], [r, r * .8, .12], BONE, GEAR, n=6)
    if lick > .05 or jaw > .6:                                        # раздвоенный язык
        ln = 8 + 15 * max(lick, .8 if jaw > .6 else 0); z = 1.5 * sin(3 * a); r0 = jp(0, 9, 1.6 + 1.5 * jaw); r1 = r0 + Rj @ v3(0, -ln, 1.0 + z); line(m, [r0, r0 * .5 + r1 * .5 + v3(0, 0, .8), r1], [2.0, 1.4, 1.1], TONGUE, ARM_L, n=7, flat=.5)
        for s in (1, -1): line(m, [r1, r1 + Rj @ v3(-s * 2.6, -4, 1.0), r1 + Rj @ v3(-s * 4.6, -8, .2 + z)], [1.0, .8, .15], TONGUE, ARM_L, n=6)
    for s in (1, -1):                                                 # бородка
        for q in range(3): b0 = jp(s * (1.0 + 1.6 * q), 17 - 4.5 * q, -3.4); line(m, [b0, b0 + v3(0, 1.0, -4), b0 + v3(s1 * .8, 3, -8 + q)], [1.5, 1.1, .15], GOLD if q % 2 else OLD, GEAR, n=6)
    big = 1.34
    for q in range(len(m.v)): neck.v.append((m.v[q] - hc) * big + hc + v3(0, -1, 2)); neck.n.append(m.n[q]); neck.c.append(m.c[q]); neck.i.append(m.i[q]); neck.f.append(m.f[q] + neck.k)
    neck.k += m.k
    if anim in ("dive", "burst"): neck.v = [np.column_stack([q[:, 0], q[:, 1], np.maximum(q[:, 2], 0)]) for q in neck.v]      # что ниже пола, не видно
    up = lambda p: (p - hc) * big + hc + v3(0, -1, 2)
    neck.nape, neck.mouth = up(hp(0, -7, 8.5)), up(hp(0, 24, -5))     # где сидит вор и откуда бьёт огонь (tools/blender/ajdaha_spots.py)
    return neck

AJDAHA = {"idle": 12, "crawl": 12, "roar": 12, "coil": 8, "lunge": 10, "blow": 8, "spit": 12, "buck": 11, "fall": 14, "dive": 8, "burst": 8}

# ---------- куски тела: шестнадцать поворотов, семь толщин; через один темнее ----------
GIRTH = (11.0, 10.4, 9.4, 8.0, 6.4, 4.8, 3.4)
def trunk(anim, t, k, n):
    m = Mesh(); X = v3(1, 0, 0)
    if anim == "tip":                                                 # кончик: костяное жало
        for q in range(4): r = 3.0 - .45 * q; line(m, [v3(0, -4 + 5 * q, 3.2), v3(0, 0 + 5 * q, 3.4)], [r, r * .85], OLD if q % 2 else GOLD, GEAR if q % 2 else HAT, n=10)
        for s in (1, -1): line(m, [v3(0, 8, 3.4), v3(s * 5, 14, 5), v3(s * 6, 21, 8)], [2.0, 1.4, .15], np.array([GOLD, GOLD, BONE]), GEAR, n=7)
        line(m, [v3(0, 14, 3.6), v3(0, 22, 5), v3(0, 30, 9)], [2.2, 1.5, .15], np.array([GOLD, BONE, BONE]), GEAR, n=8); return m
    r = GIRTH[int(anim[1])]; L = r * .80; z = r * .86; dark = k % 2
    c = DEEP if dark else SCALE
    m.tube([v3(0, -L, z), v3(0, 0, z), v3(0, L, z)], [r * .97, r, r * .97], np.array([c, c, c]), TORSO, side=X, n=24, cap=True)
    for j, y in enumerate((-L * 1.0, -L * .5, 0.0, L * .5, L * 1.0)):      # чешуя ромбами, ряд за рядом
        col = (MOSS, tone(SCALE, .1), tone(SCALE, -.25), tone(SCALE, .16), MOSS)[(j + 2 * dark) % 5]
        for w in np.linspace(-.1, pi + .1, 8) + (j % 2) * .2: d = X * cos(w) + v3(0, 0, sin(w)); line(m, [v3(0, y - L * .28, z) + d * r * .99, v3(0, y, z) + d * (r + .75), v3(0, y + L * .42, z) + d * r * 1.0], [r * .05, r * .17, r * .04], col, HAT, n=6, flat=.8)
    for s in (1, -1):                                                 # край брюха тлеет у пола
        line(m, [v3(s * r * .93, -L * .8, z * .52), v3(s * r * .93, L * .8, z * .52)], [r * .14, r * .14], BELLY, GEAR, n=7)
        line(m, [v3(s * r * .99, -L * .32, z * .56), v3(s * r * .99, L * .32, z * .56)], [r * .09, r * .09], EMBER, GLOW, n=6)
    fin(m, v3(0, -L * .1, z + r * .86), v3(0, 0, 1), v3(0, 1, 0), r * (.95 if not dark else .7), max(1.0, r * .26), .3)
    return m
TRUNK = {"b%d" % q: 2 for q in range(len(GIRTH))} | {"tip": 1}
