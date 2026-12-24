# Боссы-чудища: сторожевой зверь начальника стражи. Никакой архитектуры на телах (решение автора, 23.12 и 24.12).
# Сетка и свет те же, что у остальных чудищ (mobs.py). Вперёд = -Y, вправо от зверя = -X.
import numpy as np
from math import sin, cos, pi
import body
from body import Mesh, rgb, unit, v3, rx, ry, rz, INK, GOLD, HEAD, HAIRS, TORSO, SASH, ARM_R, ARM_L, LEG_R, LEG_L
HAT, GEAR, GLOW = 12, 14, 15
EMBER, HOT = v3(1, .562, .14), v3(1, .951, .362)                      # эти цвета горят и в темноте (light.gdshader)

def tone(c, k): return c + (np.array([.13, .07, .21]) - c) * -k if k < 0 else c + (np.array([1, .94, .74]) - c) * k
def ease(x): x = min(1.0, max(0.0, x)); return x * x * (3 - 2 * x)
def mix(a, b, t): return a + (b - a) * t
def keys(t, *row):
    """row: (когда, число или вектор)… между ними плавно"""
    for (t0, a), (t1, b) in zip(row, row[1:]):
        if t <= t1: return mix(np.array(a, float), np.array(b, float), ease((t - t0) / max(1e-6, t1 - t0)))
    return np.array(row[-1][1], float)
def tuft(m, a, b, r, c, part=HAIRS, n=6): m.tube([a, a * .45 + b * .55, b], [r, r * .72, .15], c, part, n=n)

# ---------- сторожевой зверь ----------
FUR, BACK, PALE, SKIN = map(rgb, ("2c2744", "1b1730", "565072", "4a3a44"))
IRON, RUST, BONE, GUM, TONGUE = map(rgb, ("8a929c", "5c4a48", "f6ecd2", "5a1c26", "c8505a"))

def hound(anim, t, k, n):
    a = 2 * pi * k / max(1, n); s1 = sin(a)
    # поза: высота груди и таза, вынос головы (вперёд, вверх), наклон морды, пасть, лапы (вперёд, вверх, вбок): пр. перед, лев. перед, пр. зад, лев. зад
    chest, hip, fwd = 36 + .7 * s1, 34.0 + .4 * s1, 0.0
    head, nod, jaw, turn = np.array([15.0, 7.0 + .8 * s1]), .12, .12, 0.0
    paws = [np.array([0.0, 0.0, 0.0]) for _ in range(4)]; paws[1][0] = -3; paws[2][0] = -2; paws[3][0] = 3
    ears, tail, swing, blaze, shut, tongue = 0.0, 3 * sin(a), .18 * sin(a), 0.0, 0.0, 0.0
    if anim == "walk":                                                # крадётся: голова ниже плеч, лопатки ходят
        chest, hip = 34 + .8 * sin(2 * a), 33 + .6 * sin(2 * a + 1); head = np.array([17.0, 1.5 + 1.2 * sin(2 * a)]); nod = .06; ears = -.5
        for i, ph in enumerate((0, pi, pi * 1.5, pi * .5)): u = a + ph; paws[i] = np.array([10 * cos(u), 5.5 * max(0, -sin(u)), 0])
        swing = .35 * sin(2 * a)
    elif anim == "run":                                               # скачет: сжался и растянулся
        u = sin(a); chest, hip = 36 + 5 * cos(a), 35 - 4 * cos(a); head = np.array([18.0 + 3 * u, 5 - 2 * u]); nod, jaw, ears = -.05, .5, -1.0; fwd = 0
        for i, (ph, far) in enumerate(((.0, 1), (.35, 1), (pi - .2, -1), (pi + .15, -1))): v = a + ph; paws[i] = np.array([(6 if i < 2 else -4) + 21 * sin(v), 3 + 12 * max(0, cos(v)), 0])
        swing = .7 * cos(a); tail = 0
    elif anim == "aim":                                               # припал к полу, дрожит
        chest, hip = 22 + .5 * (k % 2), 35; head = np.array([17.0, 5.0]); nod, jaw, ears = -.02, .55, -1.0; paws = [np.array([9.0, 0, 3]), np.array([12.0, 0, 3]), np.array([-2.0, 0, 1]), np.array([5.0, 0, 1])]; swing = .1 * (-1) ** k
    elif anim == "swipe":                                             # лапой наотмашь: поднял, хлестнул поперёк
        lift = keys(t, (0, 0), (.36, 1), (.5, .62), (.66, 0), (1, 0)); out = keys(t, (0, 0), (.36, 1), (.54, -1), (.7, -.7), (1, 0))
        reach = keys(t, (0, 0), (.36, .1), (.52, 1), (.72, .6), (1, 0)); chest = 36 + 7 * lift - 4 * reach; fwd = float(6 * reach); turn = float(-.35 * out)
        head = np.array([14.0 + 3 * reach, 8.0 + 2 * lift - 4 * reach]); jaw = float(.2 + .6 * lift + .3 * reach); ears = -1.0
        paws[0] = np.array([4 + 21 * reach + 9 * lift, 30 * lift, 15 * out]); paws[1] = np.array([4.0, 0, 1]); paws[2] = np.array([-6.0, 0, 0]); paws[3] = np.array([2.0, 0, 0]); swing = float(.6 * out)
    elif anim == "bite":                                              # присел и рванул пастью
        back = keys(t, (0, 0), (.36, 1), (.5, -.9), (.66, -1), (1, 0)); fwd = float(-8 * back); chest = 36 - 6 * max(0, back) - 3 * max(0, -back); head = np.array([15 - 6 * back, 7 + 5 * max(0, back) - 6 * max(0, -back)])
        jaw = float(keys(t, (0, .2), (.36, 1), (.48, 1), (.56, 0), (.8, .1), (1, .12))); nod = float(.12 - .2 * max(0, back)); ears = -1.0
        paws[0] = np.array([4 + 6 * max(0, -back), 0, 1]); paws[1] = np.array([1 + 6 * max(0, -back), 0, 1]); paws[2][0] = -6; swing = float(-.5 * back)
    elif anim == "howl":                                              # вой: морда к потолку, фонарь полыхает
        u = ease(t * 3) if n > 4 else 1; chest, hip = 36 + 4 * u, 34 - 5 * u; head = np.array([15 - 5 * u, 7 + 9 * u]); nod = float(.1 - 1.05 * u); jaw = float(.15 + .55 * u + .08 * sin(a * 3)); blaze = float(u); ears = -.8 * u; swing = .25 * sin(a * 2); paws[0][0] = 3
    elif anim == "dizzy":
        chest, hip = 31 + 1.2 * sin(a), 32 - 1.0 * sin(a); head = np.array([14.0, -4 + 1.5 * sin(a)]); nod, jaw, turn, tongue, ears = .35, .45, .45 * sin(a), 1.0, .8; paws = [np.array([5.0, 0, 5]), np.array([0.0, 0, 6]), np.array([-4.0, 0, 4]), np.array([3.0, 0, 4])]; swing = .3 * cos(a)
    elif anim == "sniff":                                             # тянется фонарём к светильнику
        chest, hip = 39, 32; head = np.array([17.0, 13 + .8 * sin(2 * a)]); nod = -.35; jaw = .05; paws[0] = np.array([5.0, 0, 0]); swing = .5 * sin(a)
    elif anim == "lie":                                               # лёг, морда на лапах
        chest, hip = 15 + .6 * s1, 14.5; head = np.array([17.0, -4.4 + .3 * s1]); nod, jaw, ears, shut = .06, .0, .7, .55; paws = [np.array([17.0, 0, 3]), np.array([17.0, 0, 3]), np.array([9.0, 0, 6]), np.array([9.0, 0, 6])]; tail = 1.5 * s1; swing = 0
    chest, hip, fwd = float(chest), float(hip), float(fwd)
    m = Mesh(); C = v3(0, -15 - fwd, chest); H = v3(0, 17 - fwd * .5, hip); line = lambda p, r, c, part, **kw: m.tube(p, r if isinstance(r, (list, tuple)) else [r] * len(p), c, part, n=kw.pop("n", 9), **kw)
    mid = (C + H) * .5 + v3(0, 0, 1.5 if anim != "run" else 4 * cos(a))
    # туловище: грудь бочкой, поджарый живот
    m.tube([H + v3(0, 5, 0), H, mid + v3(0, 5, .5), mid + v3(0, -6, -.5), C, C + v3(0, -7, 1)], [6.5, 10.0, 9.8, 12.0, 14.2, 10.5], np.array([BACK, FUR, FUR, FUR, FUR, FUR]), TORSO, side=v3(1, 0, 0), n=22, flat=1.06)
    m.ball(C + v3(0, -5, -5), (9.0, 8.0, 9.5), tone(FUR, .05), TORSO, n=12)
    # лапы
    for i, (sx, part) in enumerate(((1, ARM_R), (-1, ARM_L), (1, LEG_R), (-1, LEG_L))):
        f, up, side = paws[i]; c = FUR if sx > 0 else tone(FUR, -.18)
        if i < 2:
            top = C + v3(-sx * 9.5, 1, -1); foot = v3(-sx * (10.5 + side), -17 - fwd * .4 - f, 2.6 + up); knee, foot = body.bend(top, foot, 17.5, 17.5, v3(-sx * .15, 1, .1))
            m.ball(top + v3(0, 0, 1), (6.6, 8.6, 9.6), tone(c, .06), part, n=11); line([top, top * .4 + knee * .6, knee, foot], [7.0, 6.0, 4.6, 3.9], c, part, n=12); joint = knee
        else:
            top = H + v3(-sx * 7.5, -1, -1); foot = v3(-sx * (9.5 + side), 18 - f, 2.6 + up); hock = foot + v3(0, 5.5, 10.5 if anim != "lie" else 2.5); knee, hock = body.bend(top, hock, 15.5, 14.5, v3(-sx * .25, -1, .2))
            m.ball(top + v3(-sx * 1.0, -1, -1), (6.4, 9.6, 10.2), tone(c, .05), part, n=11); line([top, knee], [8.4, 6.0], c, part, n=12); line([knee, hock], [5.8, 3.8], c, part); line([hock, foot], [3.8, 3.5], c, part); joint = hock
        dirf = unit(v3(0, -1, -.0 if up < 1 else -.45)); m.ball(foot + dirf * 2.2 + v3(0, 0, -.2), (5.2, 6.6, 3.1), tone(c, .10), part, n=10)
        for x in (-3, -1, 1, 3): b = foot + dirf * 7.2 + v3(x * 1.05, abs(x) * .5, -.7); line([b, b + dirf * 3.4 + v3(0, 0, -1.3)], [1.15, .2], BONE, GEAR, n=6)
        tuft(m, joint + v3(-sx * 1, 3, 2), joint + v3(-sx * 2, 8.5, -3), 3.0, tone(c, -.12), part)
    # хвост: толстая метла
    r0 = H + v3(0, 8, 4); line([r0, r0 + v3(tail * .5, 8, 1.5 if anim not in ("dizzy", "lie") else -5), r0 + v3(tail, 15, -3 if anim not in ("dizzy", "lie") else -10)], [4.6, 5.0, 1.0], BACK, body.TAIL, n=10)
    # шея и голова
    base = C + v3(0, -6, 6); face = base + rz(turn) @ v3(0, -float(head[0]), float(head[1])); Rk = rz(turn) @ rx(-nod if False else nod); hp = lambda x, f, z: face + Rk @ v3(-x, -f, z)
    line([base + v3(0, 5, -1), base * .5 + face * .5 + v3(0, 1, 1), hp(0, -4, 0)], [12.0, 10.6, 8.6], FUR, SASH, n=16)
    m.ball(hp(0, 0, 1), (9.2, 8.8, 8.2), tone(FUR, .05), HEAD, Rk, 14)                                # череп
    for s in (1, -1): m.ball(hp(s * 6.2, 1.0, -2.2), (4.2, 6.0, 5.4), tone(FUR, .08), HEAD, Rk, 10)   # скулы
    m.tube([hp(0, 4, .2), hp(0, 10, -.8), hp(0, 16.5, -1.6)], [6.8, 5.7, 4.8], np.array([tone(FUR, .06), PALE, PALE]), HEAD, side=Rk @ v3(1, 0, 0), n=14, flat=.82)
    m.ball(hp(0, 19.4, .6), (2.7, 1.9, 2.0), INK, HAIRS, Rk, 8)
    Rj = Rk @ rx(jaw * .75); jp = lambda x, f, z: hp(0, 3.0, -4.0) + Rj @ v3(-x, -f, z)
    m.tube([jp(0, -1, -.4), jp(0, 6, -1.2), jp(0, 12.6, -1.0)], [5.0, 4.6, 3.3], np.array([FUR, tone(PALE, -.15), tone(PALE, -.15)]), ARM_R + 20 - 20, side=Rk @ v3(1, 0, 0), n=12, flat=.6)
    if jaw > .08:
        m.tube([hp(0, 5, -3.6), hp(0, 14, -4.6)], [4.6, 3.6], GUM, HAIRS, side=Rk @ v3(1, 0, 0), n=10, flat=.5); m.tube([jp(0, 2, 1.0), jp(0, 11, 1.1)], [3.6, 2.4], TONGUE if jaw > .3 else GUM, GEAR, side=Rk @ v3(1, 0, 0), n=10, flat=.35)
    if tongue: line([jp(1.5, 10, 1.6), jp(3.6, 13, -1.5), jp(4.2, 13, -7)], [2.2, 2.4, 1.6], TONGUE, GEAR, n=8, flat=.5)
    for s in (1, -1):
        line([hp(s * 3.7, 15.4, -3.6), hp(s * 3.9, 16.2, -9.4)], [1.5, .2], BONE, GEAR, n=7)          # клыки
        for f in (12.6, 10.0, 7.4): line([hp(s * 4.4, f, -3.8), hp(s * 4.6, f + .2, -6.2)], [.95, .15], BONE, GEAR, n=5)
        if jaw > .08: line([jp(s * 2.7, 12.0, .6), jp(s * 2.9, 12.8, 5.2)], [1.2, .2], BONE, GEAR, n=6); line([jp(s * 3.6, 8.6, .6), jp(s * 3.8, 8.8, 3.0)], [.9, .15], BONE, GEAR, n=5)
        line([hp(s * 1.6, 9.6, 5.0), hp(s * 7.6, 5.6, 6.6 - 2 * shut)], [1.7, 1.3], BACK, HAIRS, n=7)   # брови
        m.ball(hp(s * 4.4, 8.0, 3.0), (2.3, 1.7, 1.9 * (1 - shut)), EMBER, GLOW, Rk, 8); m.ball(hp(s * 4.3, 9.4, 3.0), (.95, .7, 1.5 * (1 - shut)), HOT, GLOW, Rk, 6)
        # уши: левое порвано
        e0 = hp(s * 6.4, -2.5, 6.6); tip = hp(s * (9.6 + 2.5 * max(0, ears) - 1.5 * min(0, ears)), -4 + 5 * min(0, ears), 15.5 + 4 * min(0, ears) - 9 * max(0, ears)) if s > 0 else hp(s * (9.0 + 2 * max(0, ears)), -4 + 4 * min(0, ears), 12 + 3 * min(0, ears) - 7 * max(0, ears))
        m.tube([e0, e0 * .5 + tip * .5 + Rk @ v3(-s * .8, -.6, 0), tip], [3.6, 2.9, .3 if s > 0 else 1.6], np.array([FUR, BACK, BACK]), HAT, n=9, flat=.55)
        for q in range(3): tuft(m, hp(s * (7.5 + q * .4), -1.5 - q * 2.5, -2 - q * 1.5), hp(s * (12.5 + q), -6 - q * 3, -7 - q * 2), 3.0, tone(FUR, -.1 - .06 * q))      # баки
    line([hp(-5.8, 6.6, 6.2), hp(-3.2, 9.2, .6)], [.7, .5], rgb("a8707a"), GEAR, n=5)                  # шрам через глаз
    # грива: клочья от лба до крупа, на загривке дыбом
    spine = [hp(0, -2, 8), hp(0, -6, 6)] + [base + v3(0, 3, 9)] + [C * (1 - q) + H * q + v3(0, 0, mix(14.0, 9.0, q) + 2.5 * sin(q * pi)) for q in (0, .18, .36, .54, .72, .9)]
    rise = 1.35 if anim in ("aim", "howl", "swipe", "bite", "run") else (.6 if anim in ("lie", "dizzy") else 1.0)
    for i, p in enumerate(spine):
        h = (8.5, 9.5, 11, 11, 10, 8, 6.5, 5.5, 5)[i] * rise
        for s in (-1, 0, 1): tuft(m, p + v3(s * (3.4 if i > 1 else 2.4), 0, -2 - abs(s)), p + v3(s * 6.0, 6.5 + (s + i) % 2, h * (1 - .25 * abs(s)) * .8), 3.4, BACK if s == 0 else tone(BACK, .05))
    for q in range(5): b = -1.1 + .55 * q; tuft(m, C + v3(8 * sin(b), -9 + 1.5 * abs(b), -4), C + v3(10 * sin(b), -12, -14 - 2 * cos(b * 2)), 3.4, tone(FUR, -.05 if q % 2 else .08), TORSO)      # грудь
    # железный ошейник с шипами
    nk = base * .55 + face * .45 + v3(0, 1, .6); ax = unit(face - base); u = v3(1, 0, 0); w = np.cross(ax, u); w = w if w[2] > 0 else -w
    ring = lambda r, b, o=0: nk + (u * cos(b) + w * sin(b)) * r + ax * o
    line([ring(11.6, b) for b in np.linspace(0, 2 * pi, 29)], 2.3, IRON * .8, GEAR, cap=False, n=8)
    for q in range(10): b = 2 * pi * q / 10 + .3; line([ring(12.4, b), ring(17.2, b)], [1.5, .2], tone(IRON, .15), HAT, n=6)
    # оборванная цепь волочится за зверем
    c0 = ring(12.6, .15); floor = 1.4; path = [c0, c0 + v3(5, 3, -10), v3(17 + swing * 5, -10 - fwd * .5, max(floor, chest - 27)), v3(20 + 2 * sin(a), 2, floor), v3(18, 13, floor), v3(21 - 2 * sin(a), 24, floor)]
    P = []
    for p0, p1 in zip(path, path[1:]):
        L = max(2, int(np.linalg.norm(p1 - p0) / 3.1)); P += [p0 + (p1 - p0) * q / L for q in range(L)]
    for i, p in enumerate(P): m.ball(p, (1.9, 1.9, 1.5) if i % 2 else (1.2, 1.7, 2.0), tone(IRON, .1 if i % 2 else -.25), GEAR, n=5)
    # фонарь под горлом; у лежачего стоит на полу у лап
    Rs = ry(swing) @ rx(.15 * swing); o = nk - w * 12.5 - v3(0, 1.5, 0) if anim != "lie" else v3(17, -34, 16); lp = lambda x, f, z: o + Rs @ v3(-x, -f, z - 1.5); g = 1 + .5 * blaze
    line([o if anim != 'lie' else lp(0, 0, -1), lp(0, 0, -1.5)], .8, IRON, GEAR, n=5); m.tube([lp(0, 0, -1.2), lp(0, 0, -3.0), lp(0, 0, -4.2)], [1.2, 5.0, 5.8], RUST * 1.2, HAT, side=v3(1, 0, 0), n=10); m.tube([lp(0, 0, -11.4), lp(0, 0, -12.8)], [5.6, 5.2], RUST, HAT, side=v3(1, 0, 0), n=10)
    m.ball(lp(0, 0, -7.7), (4.7 * g, 4.7 * g, 4.3 * g), EMBER, GLOW, n=10); [m.ball(lp(2.6 * g * sin(b), 2.6 * g * cos(b), -7.7), (2.8 * g, 2.8 * g, 3.0 * g), HOT, GLOW, n=8) for b in (0, 2.1, 4.2)]
    if not blaze:
        for b in np.linspace(0, 2 * pi, 4, endpoint=False) + pi / 4: line([lp(5.0 * sin(b), 5.0 * cos(b), -3.8), lp(5.0 * sin(b), 5.0 * cos(b), -11.6)], .6, RUST, HAT, n=5)
    # связка ключей
    o = ring(12.8, pi * 1.18) + v3(0, -1, -2); line([o + v3(3.0 * cos(b), -.6, 3.0 * sin(b) - 2.4) for b in np.linspace(0, 2 * pi, 15)], .65, GOLD * .9, GEAR, cap=False, n=6)
    for q in (-1, 0, 1):
        d = unit(v3(.42 * q + swing * .8, -.15, -1)); e = o + v3(q * 1.7, -.8, -5); line([e, e + d * 8.0], .8, GOLD * (1 - .08 * abs(q)), GEAR, n=6); f = e + d * 7.4; line([f, f + v3(2.4, 0, .3)], .75, GOLD, GEAR, n=5); f = e + d * 5.4; line([f, f + v3(1.8, 0, .2)], .7, GOLD, GEAR, n=5); m.ball(e + d * .3, (1.7, .8, 1.7), GOLD, GEAR, n=6)
    return m

MOVES = {"idle": 8, "walk": 12, "run": 8, "aim": 4, "swipe": 9, "bite": 9, "howl": 8, "dizzy": 6, "sniff": 6, "lie": 6}
