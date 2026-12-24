# Зулмат-бек, двуликий: спереди золотая спокойная личина, на затылке второе лицо, тёмное. Тело из ночи и рваных полотнищ,
# в груди клетка из чёрных рёбер, а в ней сжался человек. Никакой архитектуры и никакого увеличенного горожанина (решения автора 24.12).
# Сетка и свет те же, что у остальных чудищ (mobs.py). Вперёд = -Y, вправо от него = -X. Движения с буквой d — он повернулся тёмным лицом.
import numpy as np
from math import sin, cos, pi
import body
from body import Mesh, rgb, unit, v3, rx, ry, rz, INK, HEAD, HAIRS, TORSO, SASH, ARM_R, ARM_L, LEG_R, LEG_L
from beasts import tone, ease, mix, keys, HAT, GEAR, GLOW, HOT, EMBER
SPARK = rgb("ccfff2")                                                   # эти три цвета горят и в темноте (light.gdshader)
NIGHT, VEIL, HAZE, EDGE = map(rgb, ("221a34", "33274e", "4d3d70", "7c66a8"))      # тело, полотнища, их свет, самый край
GOLDEN, WARM, OLD = map(rgb, ("e8b84a", "ffe39a", "9a6a26"))                      # личина
PALE, VIOL, STEEL, KEEN = map(rgb, ("efe4ff", "b892ff", "3a3350", "a99ad6"))      # глаза тёмного лица, клинок
SKIN, GREY, SHIRT = map(rgb, ("c99a74", "b9b4ae", "d8cdb4"))                      # человек внутри

def zulmat(anim, t, k, n):
    a = 2 * pi * k / max(1, n); s1 = sin(a); m = Mesh(); dark = anim[0] == "d" and anim != "dash" and anim != "dizzy"; what = anim[1:] if dark else anim
    # поза: наклон, поворот тела, высота, клетка в груди, поворот головы, кисти (вбок, вперёд, вверх), клинок (куда), лучи за спиной, трещины
    lean, yaw, z, cage, spin, nod, sway = .10, 0.0, 1.4 * s1, .85 if dark else .22, pi if dark else 0.0, .05, .05 * s1
    R, L = np.array([22.0, 10.0, 26 + 1.2 * s1]), np.array([21.0, 9.0, 24 - 1.2 * s1]); blade = v3(-.35, -.30, -.9); fan, crack, G, trail = 1.0, 0.0, 1.0, 0.0; grip = .35
    if what == "glide": lean = .30; z = 2.5 + 1.6 * sin(2 * a); trail = 1.0; R = np.array([23.0, -2 + 2 * s1, 25.0]); L = np.array([22.0, 5 - 2 * s1, 27.0]); blade = v3(-.45, .55, -.7); fan = .85
    elif what == "cut":                                               # занёс через плечо, на середине рубанул наискось
        up = keys(t, (0, .2), (.38, 1), (.52, -.9), (.7, -1), (1, -.3)); yaw = float(.55 * up); lean = float(.18 - .16 * up); trail = float(max(0, -up) * .5)
        R = np.array([22 + 4 * up - 26 * max(0, -up), 8 + 22 * (1 - abs(up)) + 8 * max(0, -up), 34 + 26 * up]); L = np.array([24.0, 4 + 6 * max(0, -up), 30 - 4 * up]); fan = float(1 + .15 * up)
        blade = unit(np.array(keys(t, (0, (-.4, -.1, .9)), (.38, (-.35, .75, .7)), (.5, (-.3, -1, .1)), (.62, (.95, -.5, -.35)), (1, (.6, -.4, -.7)))))
    elif what == "guard": lean = .02; R = np.array([3.0, 25.0, 38 + .6 * (k % 2)]); L = np.array([17.0, 23.0, 40.0]); blade = v3(.96, -.06, .22); fan = 1.12; z = .5
    elif what == "aim": lean = .42; yaw = -.35; z = -3 + .7 * (k % 2); R = np.array([20.0, -16.0, 40.0 + k % 2]); L = np.array([10.0, 27.0, 34.0]); blade = v3(.12, -1, .06); fan = .7
    elif what == "dash": lean = .95; z = 1 + 1.2 * s1; R = np.array([6.0, 36.0, 32.0 + s1]); L = np.array([20.0, -14.0, 30.0]); blade = v3(.05, -1, -.05); trail = 2.2; fan = .55
    elif what == "dizzy": lean = .62; z = -5 + 1.2 * s1; sway = .22 * s1; nod = .55; R = np.array([20.0, 16.0, 9.0]); L = np.array([15.0, 19.0, 8.0]); blade = v3(-.78, -.6, -.10); fan = .6; cage = max(cage, .6)
    elif what == "call":                                              # руки к потолку, потом вниз: шипы из пола
        up = keys(t, (0, 0), (.4, 1), (.62, 1), (.8, -.6), (1, -.4)); lean = float(.08 - .2 * max(0, up) + .3 * max(0, -up)); z = float(3 * max(0, up)); R = np.array([mix(24, 27, max(0, up)), 10.0, 30 + 38 * up]); L = np.array([mix(23, 27, max(0, up)), 10.0, 30 + 37 * up]); blade = v3(-.3, -.1, .95) if up > 0 else v3(-.55, -.8, -.05); fan = float(1.05 + .3 * max(0, up)); nod = float(-.25 * up)
    elif what == "turn":                                              # голова поворачивается задом наперёд, клетка раскрывается
        spin = float(pi * keys(t, (0, 0), (.3, .06), (.62, 1.06), (.75, 1), (1, 1))); up = float(keys(t, (0, 0), (.3, .3), (.6, 1), (1, .55))); cage = mix(.22, .85, up); lean = float(.10 - .28 * up); z = 4 * up; fan = 1 + .35 * up; nod = -.12 * up
        R = np.array([22 + 13 * up, 6.0, 26 + 20 * up]); L = np.array([21 + 14 * up, 6.0, 24 + 22 * up]); blade = v3(-.8, -.1, .3); sway = .05 * (-1) ** k * up
    elif what == "crack":                                             # лопается: свет изнутри, рёбра врозь, личина падает, полотнища опадают
        spin = float(mix(pi, pi * 1.5, ease(t * 1.4))); crack = float(ease(t * 1.6)); cage = float(keys(t, (0, .85), (.45, 1.5), (1, 2.6))); lean = float(keys(t, (0, .2), (.35, -.35), (1, .1))); G = float(keys(t, (0, 1), (.4, 1.04), (1, .50))); z = 0.0; fan = float(keys(t, (0, 1), (.4, 1.4), (1, .25)))
        R = np.array([24 + 10 * t, 6.0, float(keys(t, (0, 30), (.35, 50), (1, 6)))]); L = np.array([24 + 10 * t, 6.0, float(keys(t, (0, 30), (.35, 48), (1, 5)))]); blade = v3(-.7, -.3, -.6); grip = 1.0; sway = .08 * (-1) ** k * (1 - t)
    Ry = rz(-yaw); Rb = Ry @ ry(sway) @ rx(lean); O = v3(0, 0, 25 * G + z); wide = v3(1, 0, 0); r_ = lambda r: [q * G for q in r] if isinstance(r, (list, tuple)) else r * G
    at = lambda x, f, h: O + Rb @ v3(-x, -f, h) * G; hand = lambda x, f, h: Ry @ v3(-x, -f, 0) * G + v3(0, 0, h * G + z * .5)
    line = lambda p, r, c, part, **kw: m.tube(p, r if isinstance(r, (list, tuple)) else [r] * len(p), c, part, n=kw.pop("n", 9), **kw)
    back = Ry @ v3(0, 1, 0)
    # полотнища до пола: рваные, разной длины, сзади шлейф
    for b in range(18):
        w = 2 * pi * b / 18 + .17; f, s = cos(w), sin(w); longer = (b * 7) % 5; behind = max(0.0, -f)
        foot = .4 + 1.1 * (longer % 3) + (2.2 * abs(sin(a + b)) if what in ("glide", "dash") else .5 * sin(a + b * 1.9)); r1 = 17.5 + 2.6 * ((b * 5) % 4) + 11 * behind * (.5 + .5 * trail)
        p0 = at(8.2 * s, 6.6 * f, 3); p2 = Ry @ v3(-r1 * s, -r1 * .82 * f, 0) * mix(1, 1.35, 1 - G) + back * (7.5 * trail * (1 + .4 * (b % 3)) + 1.4 * sin(a + b * 1.3)) + v3(0, 0, foot); mid = (p0 + p2) * .5 - Ry @ v3(-3.4 * s, -3.0 * f, 0) - back * 1.5 * trail
        col = np.array([NIGHT, VEIL if b % 3 else HAZE, tone(VEIL, .04) if b % 2 else VEIL, EDGE if b % 4 == 0 else HAZE]); q = (p0 * .30 + mid * .70)
        m.tube([p0, q, mid * .4 + p2 * .6, p2], [4.4 * G, 4.4, 4.6, .3 + .5 * (b % 2)], col, LEG_R if b % 2 else LEG_L, side=Ry @ v3(cos(w), -s * -1, 0), n=9, flat=.34)
        if b % 3 == 1: line([mid * .55 + p2 * .45 + unit(p2 - O * v3(1, 1, 0)) * v3(1, 1, 0) * 1.4, p2 + v3(0, 0, 2.2)], [.9, .35], GOLDEN, GEAR, n=5)      # остатки золотого шитья
    m.tube([v3(0, 0, .8 + 3 * trail) + back * 9 * trail, v3(0, 0, 11 * G) + back * 4 * trail, at(0, 0, 4)], [8.0, 6.5, 6.5 * G], NIGHT * .7, SASH, n=14, cap=False)
    # стан: тонкий пояс, спина, в груди пусто
    m.tube([at(0, -1.5, 0), at(0, -2.4, 9), at(0, -4.4, 18), at(0, -4.2, 28), at(0, -1.5, 35)], r_([6.8, 5.8, 8.6, 10.2, 6.0]), np.array([VEIL, NIGHT, NIGHT, NIGHT, VEIL]), TORSO, side=Rb @ wide, n=20, flat=.62)
    line([at(8.2 * cos(w), 5.6 * sin(w) - 1.2, 3.2 + .8 * sin(2 * w)) for w in np.linspace(0, 2 * pi, 19)], r_(1.9), OLD, HAT, cap=False, n=7); m.ball(at(0, 5.0, 3.2), r_((2.9, 1.6, 2.9)), GOLDEN, GEAR, Rb, 9)
    # человек в клетке: сжался, обхватил колени
    lit = min(1.0, cage); core = at(0, 3.2, 17.5)
    if crack < .75:
        m.ball(core, r_((9.0, 3.0, 10.6)), (HOT if crack > .2 else EMBER) if cage > .5 else mix(tone(NIGHT, -.3), rgb("ffcf7a"), .22), GLOW if cage > .5 else HAIRS, Rb, 12)
        s_ = .80 * G; q = lambda x, f, h: core + Rb @ v3(-x, -f - 3.4, h) * s_
        m.ball(q(0, 1.5, 6.6), (4.0 * s_, 3.8 * s_, 4.3 * s_), SKIN, HEAD, Rb @ rx(.35), 9); m.ball(q(0, 2.9, 3.6), (3.2 * s_, 2.4 * s_, 3.4 * s_), GREY, HAIRS, Rb, 8); m.ball(q(0, -.6, 9.0), (4.2 * s_, 3.6 * s_, 2.6 * s_), GREY, HAIRS, Rb, 8)
        m.ball(q(0, -.8, -2.0), (6.0 * s_, 4.4 * s_, 7.0 * s_), SHIRT, SASH, Rb, 9)
        for s in (1, -1): line([q(s * 3.4, 1.0, -7.4), q(s * 3.8, 5.2, -.6), q(s * 2.6, 4.2, -7.8)], [2.3 * s_, 2.2 * s_, 1.7 * s_], tone(SHIRT, -.2), LEG_R if s > 0 else LEG_L, n=7); line([q(s * 5.4, 0, 1.4), q(s * 5.6, 4.6, -2.4), q(s * .8, 7.0, -3.4)], [1.7 * s_, 1.6 * s_, 1.4 * s_], SKIN, ARM_R if s > 0 else ARM_L, n=7)
    for i, h in enumerate((9.5, 14.0, 18.5, 23.0, 27.0)):             # рёбра: сомкнуты, как пальцы, потом врозь
        w = (8.4, 10.2, 11.4, 11.6, 10.4)[i]
        for s in (1, -1):
            o = cage * (1.0 + .12 * i); tip = at(s * mix(.8, w * .62 + 3.4 * o, min(1.6, o)), mix(9.6, 11.6, min(1.0, o)) - 2.4 * max(0, o - 1), h - 1.6 + 1.0 * o)
            line([at(s * w * .55, -5.0, h + 1.5), at(s * w * 1.02, 1.0, h + 2.4), at(s * (w * .86 + 1.6 * o), 7.4, h + .8), tip], r_([1.9, 2.1, 1.7, .35]), np.array([VEIL, HAZE, HAZE, EDGE]), GEAR, n=8)
    if crack > .05:                                                   # трещины светятся
        for q_ in range(7): w = q_ * 2.4; h = 4 + (q_ * 11) % 27; line([at(7.8 * cos(w), 5.8 * sin(w) + 1, h), at(9.8 * cos(w + .3), 8.0 * sin(w + .3) + 1, h + 4 * crack), at(9.0 * cos(w - .1), 7.4 * sin(w - .1) + 1, h + 9 * crack)], r_([.4, 1.5 * min(1, crack * 2), .3]), HOT, GLOW, n=6)
        for q_ in range(10): w = q_ * 2.51 + .4; d = 10 + 24 * crack * (.6 + .1 * (q_ % 5)); h = max(1.0, 30 + 22 * crack * (1 - crack) * 2 + (q_ * 5) % 14 - 38 * crack * crack); m.ball(v3(d * cos(w), d * .8 * sin(w), h), (2.6, 1.0, 3.0), (NIGHT, HAZE, GOLDEN)[q_ % 3], GEAR, rz(w + 4 * crack) @ rx(3 * crack + q_), 6)
    # чёрные лучи за плечами и головой
    for q_ in range(9):
        w = (q_ - 4) / 4.0; ln = (31 - 9.5 * abs(w) ** 1.5 + 4 * (q_ % 2)) * fan; g = w * 1.28; d = Rb @ v3(-sin(g), .30 + .05 * sin(a + q_), cos(g)); b0 = at(12.0 * w, -5.2, 30 - 5.5 * abs(w)); bow = Rb @ v3(-sin(g) * 1.0, .9, -.5) * 2.4
        m.tube([b0, b0 + d * ln * .35 * G, b0 + d * ln * .72 * G + bow * .5, b0 + d * ln * G + bow], r_([2.5, 3.0, 2.0, .15]), np.array([NIGHT, VEIL, HAZE, EDGE]), HAIRS if q_ % 2 else SASH, side=Rb @ v3(cos(g), 0, sin(g)), n=8, flat=.42)
    # плечи: полотнища поверх
    for s in (1, -1):
        m.ball(at(s * 13.0, -1, 30.5), r_((6.4, 5.6, 5.0)), VEIL, SASH if s > 0 else HAIRS, Rb, 11); line([at(s * 5.0, 5.0, 31.5), at(s * 11.5, 4.8, 32.0), at(s * 17.6, .5, 28.6)], r_([.8, 1.4, .8]), GOLDEN, GEAR, n=7)
        for q_ in range(3): p0 = at(s * (14.5 + q_ * 1.5), 2.5 - 4.0 * q_, 30); m.tube([p0, p0 + Rb @ v3(-s * 3.6, .8 * q_, -8) * G + back * trail, p0 + Rb @ v3(-s * (4.2 + q_), 1.6 * q_, -17 + 3 * q_) * G + back * 3.4 * trail], r_([3.4, 3.4, .5]), np.array([VEIL, HAZE, EDGE]), ARM_R if s > 0 else ARM_L, side=Rb @ v3(0, 1, 0), n=8, flat=.36)
    # руки: длинные, тонкие, в правой чёрный клинок, на левой пальцы как шипы
    for s, P, part in ((1, R, ARM_R), (-1, L, ARM_L)):
        top = at(s * 14.0, 0, 30); h = hand(s * P[0], P[1], P[2]); pole = Ry @ v3(-s * .85, .55, -.35); el, h = body.bend(top, h, 22 * G, 23 * G, pole)
        line([top, top * .5 + el * .5, el], r_([4.2, 3.3, 2.7]), NIGHT, part, n=10); line([el, el * .5 + h * .5, h], r_([3.0, 3.3, 2.2]), np.array([NIGHT, VEIL, NIGHT]), part, n=10)
        ax = unit(h - el); u1 = unit(np.cross(ax, v3(.3, .2, 1))); u2 = np.cross(ax, u1); p = el * .22 + h * .78; line([p + (u1 * cos(w) + u2 * sin(w)) * 3.4 * G for w in np.linspace(0, 2 * pi, 11)], r_(1.1), GOLDEN, GEAR, cap=False, n=6)
        m.ball(h, r_((3.4, 3.4, 3.2)), NIGHT, part, n=9)
        if s > 0:                                                     # сабля: широкая к концу, край светлый
            d = unit(Ry @ blade); fall = v3(0, 0, -crack * 14) if crack else v3(0, 0, 0); side = unit(np.cross(d, v3(0, 0, 1)) + v3(1e-3, 0, 0)); up = np.cross(side, d); h2 = h + fall; h2[2] = max(1.5, h2[2])
            cv = lambda u, o=0.0: h2 + d * u * G + up * (-6.5 * (u / 40) ** 2 + 2.6 * u / 40 + o) * G
            line([h2 - d * 5.0 * G, h2 + d * 2.0 * G], r_([1.5, 1.5]), OLD, GEAR, n=7); line([h2 + d * 2.6 * G - up * 4.6 * G, h2 + d * 2.6 * G + up * 4.6 * G], r_([1.2, 1.2]), GOLDEN, GEAR, n=6)
            m.tube([cv(3), cv(12), cv(24), cv(33), cv(41, .8)], r_([1.9, 2.3, 2.9, 3.3, .3]), STEEL, GEAR, side=up, n=8, flat=.34); m.tube([cv(4, 1.7), cv(14, 2.1), cv(25, 2.6), cv(34, 2.6), cv(41, .8)], r_([.5, .7, .8, .8, .2]), KEEN if not dark else PALE, GLOW if dark else GEAR, side=up, n=6, flat=.7)
        else:
            f0 = unit(ax * .6 + Ry @ v3(0, -1, 0) * .45 + v3(0, 0, -.25 if P[2] < 45 else .35)); cr = unit(np.cross(f0, v3(0, 0, 1)) + v3(1e-3, 0, 0))
            for q_ in (-1.5, -.5, .5, 1.5): b0 = h + (f0 * 2 + cr * q_ * 1.7) * G; m.tube([b0, b0 + (f0 * 5 + cr * q_ * .9) * G, b0 + (f0 * 10.5 + cr * q_ * 1.1 + v3(0, 0, -2.4)) * G], r_([1.25, 1.1, .15]), np.array([NIGHT, HAZE, EDGE]), part, n=6)
    # голова на длинной шее: два лица, спереди золото, сзади ночь
    hc = at(0, 6.4, 44.0); Rk = Rb @ rx(nod - lean * .6) @ rz(-spin) @ ry(.5 * crack); g = G * (1.0 if crack < .5 else 1.0)
    hp = lambda x, f, h: hc + Rk @ v3(-x, -f, h) * g; line([at(0, -1, 33), at(0, 3.5, 38), hc], r_([4.4, 3.4, 3.6]), NIGHT, HAIRS, n=10)
    if crack < .9:
        m.ball(hc, (6.4 * g, 5.6 * g, 8.0 * g), NIGHT, HAIRS, Rk, 13)
        drop = v3(0, 0, -30 * max(0, crack - .3) ** 1.4) + Ry @ v3(6 * crack, -10 * crack, 0); Rm = Rk @ rx(1.2 * crack); gp = lambda x, f, h: hc + drop + Rm @ v3(-x, -f, h) * g
        m.ball(gp(0, 2.0, .2), (6.3 * g, 4.8 * g, 8.4 * g), GOLDEN, HEAD, Rm, 14); m.ball(gp(0, 6.4, 2.4), (3.6 * g, .9 * g, 3.4 * g), WARM, HEAD, Rm, 8)
        for s in (1, -1): line([gp(s * 1.4, 6.9, .9), gp(s * 2.9, 6.6, .1), gp(s * 4.6, 5.4, .8)], [.75 * g, 1.0 * g, .6 * g], INK, GEAR, n=6); line([gp(s * 1.2, 7.0, 3.2), gp(s * 3.2, 6.6, 4.1), gp(s * 5.2, 4.9, 3.2)], [.5 * g, .75 * g, .4 * g], OLD, GEAR, n=6)      # веки сомкнуты
        line([gp(0, 7.0, 2.6), gp(0, 7.8, -.8), gp(0, 7.0, -1.8)], [.7 * g, 1.1 * g, .7 * g], WARM, GEAR, n=6); line([gp(x, 6.5 - .10 * x * x, -4.2 - .05 * x * x) for x in np.linspace(-2.4, 2.4, 5)], .65 * g, rgb("6a3a1a"), GEAR, n=6)
        m.ball(hp(0, -2.4, .4), (6.0 * g, 4.6 * g, 8.0 * g), tone(NIGHT, .05), HEAD, Rk, 13); up_ = .6 + .4 * abs(sin(a)) if dark or what in ("turn", "crack") else .5
        m.ball(hp(0, -6.0, -3.6), (2.5 * g, 1.7 * g, (2.0 + 1.6 * up_) * g), VIOL, GLOW, Rk, 9); m.ball(hp(0, -6.9, -3.6), (1.5 * g, 1.2 * g, (1.2 + 1.2 * up_) * g), INK, HAIRS, Rk, 7)
        for s in (1, -1): line([hp(s * 1.3, -6.7, 1.0), hp(s * 3.0, -6.4, 2.3), hp(s * 5.2, -4.6, 4.2)], [.9 * g, 1.8 * g, .5 * g], SPARK, GLOW, n=7)
        line([hp(5.9 * sin(w), 5.3 * cos(w) * .95, 5.0) for w in np.linspace(0, 2 * pi, 17)], 1.15 * g, GOLDEN, HAT, cap=False, n=6)
        for q_ in range(7):                                           # венец из шипов
            w = 2 * pi * q_ / 7 + .2; b0 = hp(5.2 * sin(w), 4.8 * cos(w) * .9, 5.2); m.tube([b0, b0 + Rk @ v3(-1.6 * sin(w), -1.4 * cos(w), 4.4) * g, b0 + Rk @ v3(-1.0 * sin(w), -.8 * cos(w), 9.5 + 4.0 * (q_ % 2)) * g], [1.7 * g, 1.3 * g, .15], np.array([OLD, NIGHT, EDGE]), HAT, n=7)
    return m

ZULMAT = {"idle": 8, "glide": 8, "cut": 9, "guard": 2, "aim": 4, "dash": 4, "dizzy": 6, "turn": 12, "didle": 8, "dglide": 8, "dcut": 9, "dguard": 2, "daim": 4, "ddash": 4, "ddizzy": 6, "dcall": 9, "crack": 12}
