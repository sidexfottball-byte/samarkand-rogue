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
    roll, yaw = 0.0, 0.0                                              # всё тело: крен вокруг хребта и разворот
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
    elif anim == "paw2":                                              # то же левой лапой: вторая половина связки
        lift = keys(t, (0, 0), (.34, 1), (.5, .62), (.66, 0), (1, 0)); out = keys(t, (0, 0), (.34, 1), (.54, -1), (.7, -.7), (1, 0))
        reach = keys(t, (0, 0), (.34, .1), (.52, 1), (.72, .6), (1, 0)); chest = 36 + 7 * lift - 4 * reach; fwd = float(6 * reach); turn = float(.35 * out)
        head = np.array([14.0 + 3 * reach, 8.0 + 2 * lift - 4 * reach]); jaw = float(.2 + .6 * lift + .3 * reach); ears = -1.0
        paws[1] = np.array([4 + 21 * reach + 9 * lift, 30 * lift, 15 * out]); paws[0] = np.array([4.0, 0, 1]); paws[3] = np.array([-6.0, 0, 0]); paws[2] = np.array([2.0, 0, 0]); swing = float(-.6 * out)
    elif anim == "leap":                                              # присел, взвился вытянутым, приземлился на передние
        u = float(keys(t, (0, 0), (.2, 0), (.34, 1), (.72, 1), (.86, 0), (1, 0))); c = float(keys(t, (0, .7), (.16, 1), (.3, 0), (.8, 0), (.88, 1), (1, .45)))
        chest, hip = 36 - 14 * c + 6 * u, 34 - 5 * c + 7 * u; head = np.array([15.0 + 5 * u, 6 + 3 * u - 3 * c]); nod = .08 * c - .2 * u; jaw = .3 + .6 * u; ears = -1.0
        paws = [np.array([8 * c + 22 * u, 14 * u, 2.0]), np.array([10 * c + 17 * u, 10 * u, 2.0]), np.array([-2 * c - 19 * u, 9 * u, 1.0]), np.array([4 * c - 15 * u, 13 * u, 1.0])]; swing = float(-.5 * u); tail = 0
    elif anim == "rear":                                              # вскинулся для укуса и тянет: обман
        u = float(ease(t * 2)); chest, hip = 36 + 16 * u, 34 - 4 * u; head = np.array([15 - 6 * u, 7 + 10 * u]); nod = -.3 * u; jaw = .2 + .75 * u; ears = -1.0
        paws[0] = np.array([4 + 6 * u, 24 * u + 1.5 * (k % 2), 4.0]); paws[1] = np.array([2 + 8 * u, 20 * u - 1.5 * (k % 2), 4.0]); paws[2] = np.array([2.0, 0, 3]); paws[3] = np.array([4.0, 0, 3]); swing = .15 * (-1) ** k
    elif anim == "yank":                                              # цепь натянулась: вздёрнуло на задние, опрокинуло, бьётся на боку
        u = float(keys(t, (0, 0), (.14, 1), (1, 1))); down = float(keys(t, (0, 0), (.22, 0), (.55, 1), (1, 1))); kick = sin(k * 2.2) * down
        chest, hip = 36 + 16 * u * (1 - down) - 14 * down, 34 - 4 * u - 8 * down; head = np.array([15 - 9 * u * (1 - down) - 1 * down, 8 + 11 * u * (1 - down) - 7 * down]); nod = -.55 * u * (1 - down) + .2 * down; jaw = .9 * u - .35 * down; tongue = down; ears = -.8 + 1.4 * down
        paws = [np.array([8 * u + 9 * kick, 22 * u * (1 - down) + 9 * down + 4 * kick, 6.0]), np.array([6 * u - 9 * kick, 17 * u * (1 - down) + 9 * down - 4 * kick, 6.0]), np.array([6 - 8 * kick, 8 * down + 4 * kick, 5.0]), np.array([10 + 8 * kick, 8 * down - 4 * kick, 5.0])]; swing = .7 * (1 - down) * u; tail = 2 * kick
        roll = 1.62 * down + .06 * kick
    elif anim == "shake":                                             # отряхивается всем телом
        chest, hip = 30 + 2 * abs(s1), 30; roll = .42 * sin(2 * a); turn = .55 * sin(2 * a + 1.2); head = np.array([16.0, 4.0]); nod = .1; jaw = .45; ears = -.3 + .9 * sin(4 * a); tail = 5 * sin(2 * a + 2); swing = .8 * sin(2 * a); paws = [np.array([8.0, 0, 6]), np.array([8.0, 0, 6]), np.array([-4.0, 0, 5]), np.array([2.0, 0, 5])]
    elif anim == "tear":                                              # упёрся, тянет головой вниз и назад, рывком вырывает кольцо
        pull = float(keys(t, (0, 0), (.2, 1), (.55, 1), (.66, 0), (1, 0))); up = float(keys(t, (0, 0), (.55, 0), (.68, 1), (.86, .8), (1, .1)))
        chest, hip = 36 - 14 * pull + 14 * up, 34 - 6 * up; fwd = float(-9 * pull + 1.6 * pull * (k % 2)); head = np.array([15 + 3 * pull - 7 * up, 7 - 9 * pull + 12 * up]); nod = .35 * pull - .7 * up; jaw = .25 + .2 * pull + .65 * up; ears = -1.0
        paws = [np.array([4 + 15 * pull + 6 * up, 22 * up, 4.0]), np.array([1 + 17 * pull, 14 * up, 4.0]), np.array([-2 - 5 * pull, 0, 3]), np.array([3 - 4 * pull, 0, 3])]; swing = float(.5 * up * sin(a * 2)); blaze = float(.8 * up)
    elif anim == "snarl":                                             # перед хваткой: припал, пасть растёт, уши назад
        u = float(ease(min(1.0, t * 1.4))); chest, hip = 36 - 13 * u, 34 + 2 * u; head = np.array([15.0 + 2 * u, 7 - 3 * u]); nod = -.12 * u; jaw = .2 + .8 * u + .06 * (k % 2); ears = -1.0
        paws = [np.array([8 * u, 0, 6 * u]), np.array([11 * u, 0, 6 * u]), np.array([-4 * u, 0, 2]), np.array([2 * u, 0, 2])]; swing = .18 * (-1) ** k; blaze = float(.6 * u)
    elif anim == "lunge":                                             # бросок с раскрытой пастью
        u = float(keys(t, (0, 0), (.3, 1), (1, 1))); chest, hip = 23 + 9 * u, 36 - 2 * u; fwd = float(6 * u); head = np.array([17.0 + 8 * u, 4 + 3 * u]); nod = -.22 * u; jaw = 1.05; ears = -1.0
        paws = [np.array([9 + 17 * u, 9 * u, 5.0]), np.array([12 + 13 * u, 7 * u, 5.0]), np.array([-2 - 16 * u, 3 * u, 2.0]), np.array([4 - 12 * u, 5 * u, 2.0])]; swing = float(-.6 * u); tail = 0
    elif anim == "worry":                                             # держит в зубах и мотает головой из стороны в сторону
        sw = sin(a); turn = .95 * sw; chest, hip = 29 + 1.5 * abs(sw), 34; head = np.array([17.0 + 3 * abs(sw), 7.0 + 8.0 * sw]); nod = .12 - .42 * sw; jaw = .42; ears = -1.0
        yaw = .26 * sw; roll = -.12 * sin(a - .7); paws = [np.array([10.0, 0, 9]), np.array([10.0, 0, 9]), np.array([-5.0, 0, 6]), np.array([1.0, 0, 6])]; swing = float(.8 * sin(a - 1.2)); tail = float(-7 * sin(a - .9))
    elif anim == "toss":                                              # рванул головой вбок и разжал пасть
        sw = float(keys(t, (0, 0), (.25, -.6), (.55, 1.15), (.8, 1.0), (1, .2))); turn = 1.0 * sw; chest, hip = 32 + 4 * max(0, sw), 33; head = np.array([16.0, 8.0 + 6 * max(0, sw)]); nod = -.3 * max(0, sw); jaw = float(keys(t, (0, .42), (.4, .42), (.55, 1.0), (.85, .7), (1, .2))); ears = -1.0
        yaw = .3 * sw; paws = [np.array([8.0, 0, 7]), np.array([8.0 + 4 * max(0, sw), 8 * max(0, sw), 7]), np.array([-4.0, 0, 5]), np.array([2.0, 0, 5])]; swing = float(-.9 * sw)
    elif anim == "reel":                                              # получил по носу: отшатнулся, мотает мордой, пятится
        u = float(keys(t, (0, 0), (.18, 1), (.55, .7), (1, .2))); sh = sin(k * 2.4) * u; chest, hip = 36 + 6 * u, 34 - 8 * u; fwd = float(-9 * u); head = np.array([14.0 - 5 * u, 8 + 8 * u]); turn = .5 * sh; nod = -.35 * u + .1 * sh; jaw = .25 + .55 * u; shut = .5 * u; ears = -.8 + 1.4 * u; tongue = .6 * u
        paws = [np.array([4 + 4 * sh, 15 * u * max(0, sin(k * 2.4)), 8.0]), np.array([4 - 4 * sh, 12 * u * max(0, -sin(k * 2.4)), 8.0]), np.array([-6 * u, 0, 7.0]), np.array([2 - 5 * u, 0, 7.0])]; swing = .7 * sh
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
    m.mouth = hp(0, 12.5, -4.5)                                          # где держит добычу (tools/blender/mouth.py)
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
    if roll or yaw:
        T = rz(yaw) @ ry(roll); c = v3(0, 0, 22.0)
        m.v = [(v - c) @ T.T + c for v in m.v]; m.n = [n_ @ T.T for n_ in m.n]; m.mouth = (m.mouth - c) @ T.T + c
        low = min(v[:, 2].min() for v in m.v)
        if low < 0: m.v = [v - v3(0, 0, low) for v in m.v]; m.mouth = m.mouth - v3(0, 0, low)
    return m

# ---------- Звездочёт: сова, на крыльях ночное небо, глаза как две луны ----------
NIGHT, DUSK, VIOLET, MIST, SILVER, MOON, CRATER = map(rgb, ("141938", "28306a", "33225c", "7476b8", "d2d0ec", "fff6dc", "dcc690"))
STAR = (HOT, v3(.86, .93, 1.0), HOT, v3(1, .98, .9))

def owl(anim, t, k, n):
    a = 2 * pi * k / max(1, n); m = Mesh(); line = lambda p, r, c, part, **kw: m.tube(p, r if isinstance(r, (list, tuple)) else [r] * len(p), c, part, n=kw.pop("n", 9), **kw)
    # поза: высота, наклон тела, раскрытие крыльев, взмах вверх, поворот и наклон головы, глаза: 0 смотрит, 1 полыхает, веки
    z, lean, open_, up, turn, nod, blaze, lid, legs = 0.0, .04, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0
    sweep, talons = 0.0, 0.0                                          # крылья вперёд; когти выставлены
    if anim == "rise": z = float(keys(t, (0, -6), (.3, -7), (.6, 4), (1, 13))); open_ = float(keys(t, (0, .35), (.3, .8), (1, 1))); up = float(keys(t, (0, -.3), (.35, 1.0), (.65, -.9), (1, .2))); lean = float(keys(t, (0, .5), (.4, .35), (1, .2))); nod = float(-.3 * t); legs = float(t > .5)
    elif anim == "dive": z = 6; open_ = .62 + .03 * sin(a); up = .55 + .08 * sin(a); lean = 1.12; nod = -.75; blaze = 1.0; talons = 1.0; sweep = -.35
    elif anim == "gust": open_ = 1.0; up = float(keys(t, (0, .3), (.3, 1.05), (.55, -.15), (.75, -.45), (1, -.2))); sweep = float(keys(t, (0, 0), (.3, -.35), (.55, 1.0), (.75, 1.1), (1, .25))); lean = float(keys(t, (0, .1), (.3, -.12), (.55, .5), (1, .2))); z = float(keys(t, (0, 3), (.3, 7), (.6, 2), (1, 3))); nod = float(keys(t, (.3, -.2), (.55, .2), (1, 0))); blaze = 0.0
    elif anim == "crash": u = float(keys(t, (0, 0), (.45, 1), (1, 1))); z = 9 - 9 * u + (2.0 * sin(3 * pi * max(0, t - .45)) if t > .45 else 0); open_ = .92; up = -.15 - .42 * u; lean = .2 + .45 * u; nod = .7 * u; lid = u; turn = .25 * u
    elif anim == "idle": turn = .5 * sin(a); z = .5 * sin(a); lid = 1.0 if k == n - 1 else 0.0
    elif anim == "fly": z = 11 + 3.5 * sin(a + 2.2); open_ = 1.0; up = .95 * sin(a); lean = .34; nod = -.28; legs = 1.0
    elif anim == "glare": open_ = .62 + .04 * sin(a); up = .10 + .05 * sin(a); lean = .95; nod = .06; blaze = 1.0; z = -5 + .4 * sin(2 * a)
    elif anim == "call": u = ease(t * 2.2) if n > 4 else 1; open_ = float(.25 + .75 * u); up = float(-.4 + 1.25 * u + .06 * sin(3 * a)); nod = float(-.55 * u); lean = float(.04 - .12 * u); z = float(2 * u)
    elif anim == "dizzy": open_ = .5; up = -.95 + .05 * sin(a); lean = .30 + .05 * sin(a); turn = .55 * sin(a); nod = .35; lid = .55; z = -3
    elif anim == "lie": open_ = .10; up = -.6; lean = .62 + .02 * sin(a); nod = .75; lid = 1.0; z = -7 + .4 * sin(a)
    lift = max(0.0, z) if anim == "fly" else 0.0; O = v3(0, 0, 14 + z); Rb = rx(lean); at = lambda x, f, h: O + Rb @ v3(-x, -f, h - 14)
    # лапы
    for s, part in ((1, LEG_R), (-1, LEG_L)):
        hip = at(s * 6.5, 0, 15); foot = v3(-s * 7.0, -1.5 if not legs else 7, 2.0 + lift * (.9 if legs else 0))
        if talons: foot = v3(-s * 8.0, -21.0, 8.0 + z)                     # когти вперёд
        line([hip, foot + v3(0, 0, 3.5)], [6.2, 3.4], tone(DUSK, -.1), part, n=11)
        for x, f in ((-2.6, 4.6), (0, 5.8), (2.6, 4.6), (0, -4.4)): p = foot + v3(x, -f * (1 if not legs else .4), -.2 if not legs else -3); line([foot + v3(0, 0, 1.6), p], [1.9, 1.3], GOLD * .9, part, n=7); line([p, p + v3(x * .35, -f * .8, -1.6)], [1.5, .2], rgb("1c1828"), GEAR, n=6)
    # хвост веером
    for q in (-2, -1, 0, 1, 2): b = at(q * 1.6, -9, 15); line([b, b + Rb @ v3(-q * 3.6, 9, -11)], [3.4, 3.0], NIGHT if q % 2 else DUSK, body.TAIL if q % 2 else SASH, n=8, flat=.4)
    # тело яйцом и грудь чешуёй из перьев
    m.tube([at(0, 0, 8), at(0, .5, 14), at(0, 1.2, 24), at(0, .8, 34), at(0, 0, 42), at(0, -.4, 48)], [8.0, 13.6, 16.4, 15.8, 13.0, 9.0], np.array([NIGHT, NIGHT, DUSK, DUSK, DUSK, DUSK]), TORSO, side=Rb @ v3(1, 0, 0), n=26, flat=.88)
    for i, h in enumerate(np.linspace(41, 13, 8)):
        w = np.interp(h, [10, 16, 26, 36, 44], [8.6, 13.6, 15.4, 14.0, 10.5]); cnt = 7 if i % 2 else 6
        for q in range(cnt):
            b = (q - (cnt - 1) / 2) * .27; c = (SILVER, MIST, MIST, SILVER)[(q + i) % 4] if abs(b) < .75 else MIST
            m.ball(at((w + .4) * sin(b), (w * .88 + 1.3) * cos(b) * 1.0, h), (2.5, 1.2, 3.3), tone(c, -.04 * i), GEAR if (q + i) % 2 else SCALE, Rb @ rz(-b) @ rx(.25), 7)
    for i, h in enumerate(np.linspace(44, 15, 9)):                    # спина и бока: перо на перо
        w = np.interp(h, [10, 16, 26, 36, 44], [8.6, 13.8, 15.8, 15.0, 11.5]); cnt = 9 if i % 2 else 8
        for q in range(cnt): b = pi + (q - (cnt - 1) / 2) * .36; m.ball(at((w + .3) * sin(b), (w * .88 + .4) * cos(b), h), (3.3, 1.3, 4.2), (tone(DUSK, .10), NIGHT, tone(VIOLET, .06))[(q * 2 + i) % 3], GEAR if (q + i) % 2 else SCALE, Rb @ rz(-b) @ rx(.22), 7)
    # крылья
    for s in (1, -1):
        o = open_; A, B = ARM_R if s > 0 else ARM_L, SASH if s > 0 else HAIRS; ang = up * 1.0
        sh = at(s * 13.0, -1.5, 40); fold_e, fold_w = at(s * 18.4, -3, 27), at(s * 17.0, 4.5, 39); r1 = v3(-s * cos(.35 + ang * .8), .10 - .75 * sweep, sin(.35 + ang * .8)); r2 = v3(-s * cos(.10 + ang * 1.1) * (1 - .35 * max(0, sweep)), .04 - 1.15 * sweep, sin(.10 + ang * 1.1))
        el = fold_e * (1 - o) + (sh + r1 * 21) * o; wr = fold_w * (1 - o) + (el + r2 * 24) * o; N = 13
        for i in range(N):
            u = i / (N - 1); base = el * (1 - min(1, u * 1.5)) + wr * min(1, u * 1.5) if u < .667 else wr
            th = mix(-1.62, .28, u ** 1.15) + ang * (.55 + .45 * u); wide = v3(-s * cos(th), .22 - .1 * u, sin(th)); shut = unit(v3(-s * (.10 - .16 * u), .30 - .22 * u, -1))
            d = unit(shut * (1 - o) + wide * o) if o < .98 else unit(wide); L = mix(26, 43, u) * mix(.80, 1, o) * (1 if u < .9 else .92) * mix(.92 if u > .5 else .8, 1, o); nrm = unit(np.cross(d, v3(-s * .2, 1, .15) if o < .3 else v3(0, 1, .12))); side = nrm
            cols = [tone(DUSK, .06), DUSK, NIGHT, tone(VIOLET, -.1), tone(VIOLET, .10)]; P = [base + d * L * q for q in (0, .25, .55, .85, 1.0)]; lay = v3(0, .5 * (i % 2) - .2 * i * (1 - o), 0)
            m.tube([p + lay for p in P], [3.4, 4.3, 4.3, 3.6, 1.4], np.array(cols), A if i % 2 else B, side=side, n=9, flat=.28)
            back = unit(np.cross(d, side))
            for w, q in enumerate((.42, .66, .86)):
                if (i * 2 + w * 3) % 5 in (0, 1, 3) and (o > .3 or w > 0):
                    rr = (1.05, .75, .9, .7)[(i + w) % 4]
                    for g in (1, -1): m.ball(base + d * L * q + lay + side * (1.4 * ((i + w) % 3 - 1)) + back * g * 1.35, (rr, rr, rr), STAR[(i + w) % 4], GLOW, n=5)
        line([sh, el, wr], [6.4, 5.4, 4.2], tone(DUSK, .10), A, n=11)
        for q in range(7): p = sh * (1 - q / 6) + el * (q / 6) if q < 4 else el * (1 - (q - 3) / 3) + wr * ((q - 3) / 3); m.ball(p + v3(0, -3.6 if o < .5 else -3.0, -1.6), (3.1, 1.6, 3.6), tone(MIST, -.25 - .05 * (q % 2)), GEAR, n=7)
        if o > .8:                                                    # месяц на изнанке крыла
            c = el * .45 + wr * .55 + v3(-s * 2, 0, -13); 
            for g in (1, -1): line([c + v3(5.0 * cos(b) * s, g * 2.4, 5.0 * sin(b)) for b in np.linspace(.9, 5.0, 11)], [.3, .9, 1.4, 1.8, 2.0, 2.1, 2.0, 1.8, 1.4, .9, .3], HOT, GLOW, n=6, cap=False)
    # медальон-астролябия на цепочке
    c = at(0, 15.6, 32); line([at(9 * sin(q), 13.4 * cos(q) + .8, 45 - 11 * cos(q) ** 2) for q in np.linspace(-1.2, 1.2, 13)], .55, GOLD, HAT, n=5)
    line([c + Rb @ v3(4.2 * cos(q), -.8, 4.2 * sin(q)) for q in np.linspace(0, 2 * pi, 19)], .95, GOLD, HAT, cap=False, n=6); m.ball(c, (2.9, .9, 2.9), rgb("2a6f8f"), HAT, Rb, 9); line([c + Rb @ v3(-3, -1.4, -2), c + Rb @ v3(3, -1.4, 2.4)], .5, GOLD, HAT, n=5)
    # голова: диск лица, две луны, клюв, перья-рога
    hc = at(0, 3.0, 55); Rk = Rb @ rx(-lean) @ rz(turn) @ rx(nod); hp = lambda x, f, h: hc + Rk @ v3(-x, -f, h)
    m.ball(at(0, .5, 47), (12.0, 11.0, 7.0), tone(MIST, -.3), SASH, Rb, 12); m.ball(hc, (15.6, 13.6, 13.4), DUSK, HEAD, Rk, 18)
    for i, h in enumerate((11.5, 7.5, 3.0, -1.5, -6.0)):
        w = (7.2, 11.8, 14.6, 15.4, 14.2)[i]; cnt = (5, 7, 9, 10, 9)[i]
        for q in range(cnt): b = pi + (q - (cnt - 1) / 2) * (2 * pi * .66 / max(1, cnt - 1)); m.ball(hp((w + .2) * sin(b), (w * .87 + .2) * cos(b), h), (3.1, 1.2, 3.4), (NIGHT, tone(DUSK, .10), DUSK)[(q + i * 2) % 3], GEAR if (q + i) % 2 else SCALE, Rk @ rz(-b) @ rx(.2 + .1 * (2 - i)), 6)
    for s in (1, -1):
        Rf = Rk @ rz(s * .36); d = Rf @ v3(0, -1, 0); c = hp(s * 6.1, 9.4, -.6)
        m.ball(c, (8.7, 3.0, 9.2), tone(VIOLET, -.2), HAIRS, Rf, 13); m.ball(c + d * .9, (7.8, 2.9, 8.3), SILVER, HEAD, Rf, 13)
        for q in np.linspace(0, 2 * pi, 12, endpoint=False): line([c + d * 3.0 + Rf @ v3(5.4 * cos(q), 0, 5.8 * sin(q)), c + d * 2.0 + Rf @ v3(7.6 * cos(q), 0, 8.0 * sin(q))], [.5, .7], tone(MIST, -.05), GEAR, n=4)
        e = c + d * 2.2; big = 5.1 + .5 * blaze; m.ball(e, (big + .9, 2.4, big + .9), INK, HAIRS, Rf, 12)
        if lid < 1:
            m.ball(e + d * 1.0, (big, 2.5, big * (1 - lid)), HOT if blaze else MOON, GLOW, Rf, 12)
            if not blaze and not lid: m.ball(e + d * 3.3 + Rf @ v3(s * .4, 0, 0), (1.7, .7, 2.0), INK, GLOW, Rf, 7); [m.ball(e + d * 3.1 + Rf @ v3(x, 0, y), (r, .6, r), CRATER, GLOW, Rf, 5) for x, y, r in ((2.8, 1.8, .9), (-2.6, -2.2, 1.1), (-2.2, 2.4, .7))]
            if blaze: m.ball(e + d * 2.0, (3.2, 2.2, 3.2), v3(1, 1, .96), GLOW, Rf, 9)
        else: line([e + d * 2.4 + Rf @ v3(x, 0, -1.6 + .05 * x * x), e + d * 2.4 + Rf @ v3(x + 1.6, 0, -1.6 + .05 * (x + 1.6) ** 2)] if False else [e + d * 2.6 + Rf @ v3(x, 0, -1.8 + .10 * x * x) for x in np.linspace(-4, 4, 7)], .7, INK, GEAR, n=5)
        line([hp(s * 1.2, 13.6, 3.2), hp(s * 6.0, 12.0, 7.6), hp(s * 11.5, 7.2, 12.4), hp(s * 17.5, 1.0, 21.0 - 6 * (lid if anim in ("dizzy", "lie") else 0))], [2.2, 3.4, 3.6, .3], np.array([SILVER, MIST, DUSK, NIGHT]), HAT, n=9)
        line([hp(s * 1.0, 15.4, 1.6), hp(s * 5.6, 14.8, 5.4), hp(s * 12.2, 10.2, 8.2)], [1.6, 2.6, 1.8], NIGHT, HAIRS, n=8)      # насупленная бровь режет глаз сверху
        line([hp(s * 8, 5, 11), hp(s * 13, 0, 17.5)], [3.4, .3], NIGHT, HAIRS, n=8)
    line([hp(0, 13.2, 1.4), hp(0, 16.6, -1.2), hp(0, 16.4, -5.4)], [2.6, 2.4, .3], np.array([GOLD, GOLD * .95, rgb("8a5a24")]), GEAR, n=9)
    return m

SCALE = 13
OWL = {"idle": 8, "fly": 8, "glare": 6, "call": 8, "dizzy": 6, "lie": 4, "rise": 8, "dive": 4, "gust": 9, "crash": 7}
# ---------- Кара-Буран, чёрная буря: чудище, что ходило в шкуре атамана ----------
MURK, SOOT, DUST, SAND, GOLDS = map(rgb, ("75556a", "3e2c42", "a0704e", "dca264", "f6d294"))
COAT, WOOL, FACE, BEARD, SASHR = map(rgb, ("7c7a78", "98928a", "c08a62", "8a3424", "b03a30"))

def buran(anim, t, k, n):
    a = 2 * pi * k / max(1, n); m = Mesh(); G = 1.0
    # поза: рост, наклон, поворот тела, высота, пасть, правая и левая кисть (вбок, вперёд, вверх), смерч: ширина и скорость
    lean, yaw, z, jaw, fat, man, sway = .32, 0.0, 1.2 * sin(a), .25, 1.0, 0.0, .10 * sin(a)
    R, L = np.array([25.0, 9.0, 15.0 + 1.5 * sin(a)]), np.array([25.0, 6.0, 17.0 - 1.5 * sin(a)])
    if anim == "glide": lean = .62; z = 2 + 1.5 * sin(2 * a); R = np.array([22.0, -6 + 3 * sin(a), 22.0]); L = np.array([22.0, -8 - 3 * sin(a), 24.0]); sway = .2 * sin(a); fat = .9
    elif anim == "wind": lean = .10; yaw = -.55; z = -4 + .7 * (k % 2); jaw = .8; R = np.array([24.0, -20.0, 58.0 + k % 2]); L = np.array([12.0, 27.0, 26.0]); fat = 1.15
    elif anim == "dash": lean = 1.12; z = 5 + 1.0 * sin(a); jaw = 1.0; R = np.array([9.0, 46.0, 24.0 + 2 * sin(a)]); L = np.array([12.0, 44.0, 19.0 - 2 * sin(a)]); fat = .75
    elif anim == "spin": lean = .15; yaw = 2 * pi * k / n; z = 1; jaw = .9; R = np.array([42.0, 6.0, 30.0]); L = np.array([42.0, -4.0, 34.0]); fat = 1.3
    elif anim == "dizzy": lean = .95; z = -6 + 1.5 * sin(a); jaw = .1; R = np.array([13.0, 31.0, 5.0]); L = np.array([15.0, 28.0, 5.0]); sway = .35 * sin(a); fat = .8
    elif anim == "burst":                                             # согнулся человек, хрустнул, и вылезло
        G = float(keys(t, (0, .50), (.25, .54), (.52, 1.10), (.66, .97), (1, 1))); man = float(keys(t, (0, 1), (.28, 1), (.46, 0), (1, 0))); up = float(keys(t, (0, 0), (.24, 0), (.5, 1), (.85, 1), (1, .55)))
        lean = float(keys(t, (0, .35), (.25, .8), (.52, -.12), (.85, -.05), (1, .25))); jaw = float(keys(t, (0, 0), (.4, .4), (.58, 1.15), (1, .7))); fat = mix(.5, 1.25, up); z = 0.0
        R = np.array([mix(8, 37, up), mix(9, 8, up), mix(12, 63, up)]); L = np.array([mix(8, 37, up), mix(9, 4, up), mix(12, 60, up)]); sway = .10 * (-1) ** k * (1 if t < .4 else .3)
    elif anim == "fall":                                              # осыпается песком
        G = float(keys(t, (0, 1), (.3, .95), (1, .22))); lean = float(keys(t, (0, -.1), (.3, .5), (1, 1.3))); jaw = float(1 - t); fat = 1 + .5 * t; z = 0; R = np.array([20 + 12 * t, 14.0, mix(40, 5, ease(t * 1.6))]); L = np.array([20 + 12 * t, 6.0, mix(46, 5, ease(t * 1.3))])
    claw = float(keys(t, (0, 0), (.12, 0), (.30, .7), (.5, 1), (1, 1))) if anim == "burst" else 1.0
    Ry = rz(-yaw); Rb = Ry @ ry(sway) @ rx(lean); O = v3(0, 0, 27 * G + z); r_ = lambda r: [q * G for q in r] if isinstance(r, (list, tuple)) else r * G
    at = lambda x, f, h: O + Rb @ v3(-x, -f, h) * G; hand = lambda x, f, h: Ry @ v3(-x, -f, 0) * G + v3(0, 0, h * G + z * .5)
    line = lambda p, r, c, part, **kw: m.tube(p, r if isinstance(r, (list, tuple)) else [r] * len(p), c, part, n=kw.pop("n", 9), **kw)
    # смерч вместо ног: ленты песка, внизу тоньше
    if man < .6:
        tilt = Ry @ v3(0, -1, 0) * (-9 * min(1.0, max(0.0, lean)) if anim in ("glide", "dash") else 0)
        flat = mix(1, .25, ease(t * 1.2)) if anim == "fall" else 1.0
        for b in range(17):
            u = b / 16; h = mix(1.6, 31, u ** .9) * G * flat; rr = mix(7.0, 21.0, u ** .75) * fat * (G if anim != "fall" else 1) * (1 + .10 * sin(b * 2.7)); ph = -a * (1 if b % 3 else 2) + b * 2.4; c0 = tilt * (1 - u) + v3(1.6 * cos(ph + 1), 1.2 * sin(ph + 1), 0) * (1 - u)
            col = (DUST, SAND, SOOT, GOLDS, tone(DUST, -.2), SAND)[b % 6]; q = np.linspace(0, 2 * pi * (.36 + .10 * (b % 3)), 12); big = 3.3 if b % 6 != 3 else 2.2
            line([c0 + v3(rr * (1 - .22 * i / 11) * cos(ph + w), rr * .92 * (1 - .22 * i / 11) * sin(ph + w), h + 4.6 * i / 11 * flat - 1.5) for i, w in enumerate(q)], [max(.25, big * sin(pi * (i + .5) / 12.2) ** .8) for i in range(12)], col, LEG_R if b % 2 else LEG_L, n=8)
        if anim == "fall" and t > .3: m.ball(v3(0, 0, 0), (26 * t, 22 * t, 7.5 * t), DUST, SASH, n=16); m.ball(v3(3, -4, 1.5), (17 * t, 14 * t, 7.5 * t), SAND, SASH, n=14)
        m.tube([v3(0, 0, .8) + tilt, v3(0, 0, 12 * G) + tilt * .6, v3(0, 0, 30 * G + z)], r_([4.5, 8.5, 12.0]), tone(SOOT, .02), SASH, n=14)
        for b in range(9): w = -a * (1 if b % 2 else 2) + b * 2.4; h = 4 + (b * 7) % 27; d = (21 + b % 4 * 4.0) * mix(.7, 1.1, h / 30) * fat; m.ball(tilt * (1 - h / 30) + v3(d * cos(w), d * .9 * sin(w), h * G), (1.5, 1.3, 1.2) if b % 3 else (1.9, 1.9, .8), (DUST, GOLDS, SAND)[b % 3], GEAR, n=5)
    else:
        for s, part in ((1, LEG_R), (-1, LEG_L)): line([v3(-s * 5, 1, 26 * .9), v3(-s * 6, -3, 13), v3(-s * 6, 1, 3)], [6.0, 5.0, 4.0], SOOT * 1.3, part, n=10); m.ball(v3(-s * 6, -2, 2.4), (4.2, 6.2, 2.8), rgb("3a2c28"), part, n=9)
    # туловище: узкий пояс, горб и плечи
    m.tube([at(0, 0, -2), at(0, .5, 7), at(0, 2, 18), at(0, 2, 28), at(0, 0, 36)], r_([9.5, 10.0, 14.5, 16.5, 10.0]), np.array([SOOT, MURK, MURK, MURK, tone(MURK, -.2)]), TORSO, side=Rb @ v3(1, 0, 0), n=24, flat=.80)
    m.ball(at(0, -6, 30), r_((14.0, 9.5, 10.5)), tone(MURK, -.15), TORSO, Rb, 13)
    for i, h in enumerate((8, 13, 18.5, 24)):                         # рёбра, между ними жар
        w = np.interp(h, [7, 18, 28], [8.0, 11.5, 12.5])
        for s in (1, -1): line([at(s * 1.6, w * .98 + 1.8, h - 1.5), at(s * w * .62, w * .84 + 1.8, h + .8), at(s * w * 1.08, w * .22 + 1.0, h + 3.2)], r_([1.0, 1.7, .9]), SAND if i % 2 else DUST, GEAR, n=7)
    line([at(0, 9.6, 6), at(0, 13.2, 14), at(0, 14.8, 23)], r_([.6, 1.7, .7]), EMBER, GLOW, n=7)
    for q in range(6): h = 14 + 4.2 * q; b0 = at(0, -8.5 - 3.4 * sin(q / 5 * pi), h + 2); tuft(m, b0, b0 + Rb @ v3((-1) ** q * 1.5, 8.5, 4.5) * G, 3.4 * G, SAND if q % 2 else SOOT, HAIRS)
    # лопнувшая куртка атамана на плечах и красный кушак
    for s in (1, -1):
        for q in range(4): w = .55 + q * .52; p0 = at(s * 14.5 * sin(w), 12 * cos(w) + 1, 31); flap = Rb @ v3(-s * (3.5 + q), -3.5 * cos(w), -13 - 2.5 * (q % 2)) * G + Ry @ v3(0, 3.0 * (lean if anim in ("glide", "dash") else 0) * 3, 1.5 * sin(a + q)); m.tube([p0, p0 + flap * .5 + Rb @ v3(-s * 2.2, 0, 0) * G, p0 + flap], r_([4.6, 4.2, .8]), np.array([COAT, COAT, tone(COAT, -.25)]), SASH if q % 2 else HAIRS, side=Rb @ v3(cos(w), s * sin(w), 0), n=8, flat=.32)
        m.ball(at(s * 14.5, 1, 32), r_((7.6, 7.4, 6.4)), COAT, HAIRS if s > 0 else SASH, Rb, 11)
    line([at(11.0 * cos(w), 9.6 * sin(w) + .6, 5 + 1.2 * sin(3 * w)) for w in np.linspace(0, 2 * pi, 21)], r_(2.6), SASHR, HAT, cap=False, n=8)
    e = at(7, 8.5, 4); line([e, e + v3(-3, 2, -8) * G, e + v3(-6 - 3 * sin(a), 6, -14 + 2 * cos(a)) * G], r_([2.6, 2.4, .5]), SASHR, HAT, n=7)
    # руки: длинные, на каждой по три сабли
    for s, P, part in ((1, R, ARM_R), (-1, L, ARM_L)):
        top = at(s * 15.0, 0, 31); h = hand(s * P[0], P[1], P[2]); pole = Ry @ v3(-s * .75, .75, -.15); el, h = body.bend(top, h, 24 * G, 25 * G, pole)
        line([top, top * .5 + el * .5, el], r_([6.8, 5.6, 4.4]), MURK, part, n=11); line([el, el * .55 + h * .45, h], r_([4.8, 6.0, 4.0]), np.array([MURK, tone(MURK, .05), SOOT]), part, n=11)
        tuft(m, el, el + unit(el - (top + h) * .5) * 8 * G, 3.0 * G, SAND, part)
        for q in (.35, .6): p = el * (1 - q) + h * q; ax = unit(h - el); u1 = unit(np.cross(ax, v3(.3, .2, 1))); u2 = np.cross(ax, u1); line([p + (u1 * cos(w) + u2 * sin(w)) * 6.0 * G for w in np.linspace(0, 2 * pi, 11)], r_(1.3), DUST if q < .5 else SAND, GEAR, cap=False, n=6)
        d = unit(h - el); fw = Ry @ v3(0, -1, 0); down = v3(0, 0, -1)
        if anim in ("idle", "glide", "burst", "fall") and P[2] < 50: d = unit(d * .5 + fw * .5 + down * .35)
        cr = unit(np.cross(d, v3(0, 0, 1)) + v3(1e-3, 0, 0)); bow = unit(fw * .5 + down * .8) if anim != "spin" else unit(np.cross(v3(0, 0, 1), d)) * s * -1
        m.ball(h, r_((5.2, 5.2, 4.8)), SOOT, part, n=10)
        for q in (-1, 0, 1) if claw > .05 else (): b0 = h + (d * 2.5 + cr * q * 3.8) * G; ln = (17.5 - 1.5 * abs(q)) * G * claw; m.tube([b0, b0 + d * ln * .45 + cr * q * 1.2 * G - bow * 1.6 * G, b0 + d * ln * .8 + cr * q * 1.4 * G, b0 + d * ln + bow * 3.4 * G], r_([2.1, 2.0, 1.4, .15]), np.array([DUST, BONE, BONE, v3(1, 1, .98)]), GEAR, n=8)
    # голова: низко между плеч, четыре глаза, пасть до ушей, рога из закрученного песка
    if man < .5:
        hc = at(0, 13.5, 36 + 1.5 * jaw); Rk = Ry @ ry(sway * 1.5) @ rx(lean * .45 - .22 * jaw + (.35 if anim == "dizzy" else 0)); hp = lambda x, f, h: hc + Rk @ v3(-x, -f, h) * G
        line([at(0, 2, 33), hc], r_([10.0, 8.0]), SOOT, HAIRS, n=12); m.ball(hc, r_((10.2, 10.0, 9.0)), MURK, HEAD, Rk, 15); m.ball(hp(0, 8, -1.5), r_((7.4, 6.4, 4.6)), tone(MURK, .10), HEAD, Rk, 12)
        jp = lambda x, f, h: hc + Rk @ rx(.85 * jaw) @ v3(-x, -f, h) * G
        m.ball(hp(0, 6, -5 - 3.5 * jaw), r_((6.4, 5.8, 2.0 + 3.6 * jaw)), EMBER if jaw > .5 else GUM, GLOW if jaw > .5 else GEAR, Rk, 10)
        line([jp(-7.8, 1, -6), jp(-5.6, 9, -7.2), jp(0, 13.4, -7.4), jp(5.6, 9, -7.2), jp(7.8, 1, -6)], r_([2.6, 2.9, 3.1, 2.9, 2.6]), tone(MURK, -.1), HAIRS, n=9)
        for x in (-5.4, -2.8, 0, 2.8, 5.4): f = 13.6 - .19 * x * x; line([hp(x, f, -3.8), hp(x * .97, f + .3, -8.4)], r_([1.35, .15]), BONE, GEAR, n=6); line([jp(x + 1.2, f - .9, -6.0), jp(x + 1.2, f - .4, -2.4)], r_([1.2, .15]), BONE, GEAR, n=6)
        for s in (1, -1):
            for x, f, h, r in ((4.3, 9.2, 3.0, 2.5), (7.8, 5.2, 5.0, 1.8)): m.ball(hp(s * x, f - .6, h), r_((r + 1.0, r + .4, r + .7)), INK, HAIRS, Rk, 8); m.ball(hp(s * x, f + .9, h), r_((r, r * .8, r * .72)), HOT, GLOW, Rk @ ry(s * .35), 8)
            line([hp(s * 1.6, 11.0, 4.2), hp(s * 6.0, 9.4, 7.4), hp(s * 10.4, 4.0, 8.8)], r_([1.4, 2.3, 1.2]), SOOT, HAIRS, n=8)
            w0 = [hp(s * 7, 0, 6), hp(s * 12.5, -3, 12), hp(s * 13, -8 - sin(a), 19), hp(s * 8, -12, 23.5 + sin(a))]; line(w0, r_([4.0, 3.6, 2.5, .2]), np.array([SOOT, DUST, SAND, GOLDS]), HAT, n=9)
    # лицо атамана: было на голове, теперь болтается на плече пустой личиной
    hung = at(-13.5, 17.0, 23); worn = at(0, 6, 40); c = worn * man + hung * (1 - man); g = mix(.95, 1.0 / G * 1.15, man) * G; Rm = Rb @ rx(-.8 * man) @ ry((1 - man) * .55 + .12 * sin(a) * (1 - man)); mp = lambda x, f, h: c + Rm @ v3(-x, -f, h) * g; deep = mix(.55, 1, man)
    m.ball(c, (9.0 * g, 8.4 * g * deep, 9.4 * g), FACE, HEAD, Rm, 14); m.ball(mp(0, 2.2 * deep, -5.6), (8.0 * g, 7.4 * g * deep, 5.6 * g), BEARD, HAIRS, Rm, 12)
    line([mp(8.6 * cos(w), 7.8 * deep * sin(w), 5.4) for w in np.linspace(0, 2 * pi, 17)], 4.0 * g, WOOL, HAT, cap=False, n=8); m.ball(mp(0, 0, 9), (8.2 * g, 7.4 * g * deep, 4.4 * g), COAT, HAT, Rm, 11)
    for s in (1, -1): m.ball(mp(s * 3.6, 8.2 * deep, .2), (2.1 * g, 1.2 * g, 1.7 * g), HOT if man > .5 and t > .1 else INK, GLOW if man > .5 and t > .1 else HAIRS, Rm, 7); line([mp(s * 1.6, 8.8 * deep, 2.0), mp(s * 6.0, 7.4 * deep, 3.2)], .9 * g, BEARD, GEAR, n=6)
    return m

BURAN = {"idle": 8, "glide": 8, "wind": 4, "dash": 4, "spin": 8, "dizzy": 6, "burst": 12, "fall": 8}
MOVES = {"idle": 8, "walk": 12, "run": 8, "aim": 4, "swipe": 9, "bite": 9, "howl": 8, "dizzy": 6, "sniff": 6, "lie": 6, "paw2": 9, "leap": 10, "rear": 6, "yank": 14, "shake": 8, "tear": 12, "snarl": 6, "lunge": 8, "worry": 12, "toss": 8, "reel": 10}
