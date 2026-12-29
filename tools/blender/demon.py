# Нигора в истинном облике: летающий демон, последняя в подземелье. Перепончатые крылья на полэкрана, витые рога с золотыми кольцами, когти, хвост с жалом,
# волосы-змеи; от прежней Нигоры остались лицо, косы, лиловое платье с розовой каймой и золотой пояс: платье истлело и внизу переходит в дым. Ног на земле нет никогда.
# Никакой архитектуры (решение автора). Вперёд = -Y, вправо от неё = -X, вверх = Z.
import numpy as np
from math import sin, cos, pi
import body
from body import Mesh, rgb, unit, v3, rx, ry, rz, INK, HEAD, HAIRS, TORSO, SASH, ARM_R, ARM_L, LEG_R, LEG_L
from beasts import tone, ease, mix, keys, HAT, GEAR, GLOW
SKIN, SHADE, LIP = map(rgb, ("b9a0b4", "80647e", "7a1c34"))            # пепельно-лиловая кожа
ROBE, DEEP, TRIM, GOLD, OLD = map(rgb, ("6a3f8a", "38204e", "e79ab0", "e6ae45", "94602a"))
HAIR, LOCK = map(rgb, ("1c1424", "4a2a54"))
WING, WEB, EDGE, BONE = map(rgb, ("3a2442", "8e2546", "d8405a", "5e4660"))
HORN, TIP = map(rgb, ("3a2a38", "d8c4a8"))
RED, CORE = v3(1, .1733, .2511), v3(1, .6733, .5844)                   # алые чары горят и в темноте

# Хвостик имени — сколько от неё осталось: без него оба крыла целы, _3 правое изорвано, _2 изорваны оба и держит её одна алая сила (нити-лапы за спиной)
def demon(name, t, k, n):
    anim, _, wide = name.partition("_"); wide = int(wide or 4); torn = {1: wide < 4, -1: wide < 3}
    a = 2 * pi * k / max(1, n); s1, c1 = sin(a), cos(a); m = Mesh(); A3 = lambda *v: np.array(v, float)
    # высота над полом, наклон вперёд, поворот; крыло: взмах (вверх плюс), складка 0..1, назад; руки (вбок, вперёд, вверх от груди); голова; жар
    z = 50 + 2.6 * s1; lean = .16; yaw = 0.0; flap = .30 * s1 + .06; bend_ = .22 * c1; fold = 0.0; sweep = .12
    R, L = A3(17, 9, -13 + 1.2 * c1), A3(17, 9, -13 - 1.2 * c1); open_ = .55; nod, turn = .05, .05 * s1; heat = .55 + .25 * s1; grin = .35; tail = .5 * s1; blow = 1.0; roll = .03 * s1
    if anim == "fly":                                                  # летит: сильный взмах, тело стелется
        flap = .62 * s1 + .05; bend_ = .5 * c1; z = 52 - 4.5 * c1; lean = .62 + .05 * s1; nod = -.34; sweep = .3; R = A3(13, -4, -17 + c1); L = A3(13, -4, -17 - c1); blow = 2.3; tail = .3 * s1; heat = .75
    elif anim == "roar":                                               # раскрылась: крылья во всю ширь, руки в стороны, крик
        u = float(keys(t, (0, 0), (.3, 1), (.82, 1), (1, .15))); w = float(keys(t, (0, 0), (.22, 1), (.36, 0), (1, 0))); q = (-1) ** k * u
        fold = .75 * w; flap = -.35 * w + .50 * u + .05 * q; bend_ = -.25 * u; z = 50 + 11 * u - 6 * w; lean = .16 + .25 * w - .34 * u; nod = .25 * w - .42 * u; R = A3(17, 9, -13) * (1 - u) + A3(30 + q, 6, 13) * u - A3(6, -5, 0) * w; L = A3(17, 9, -13) * (1 - u) + A3(30 - q, 6, 13) * u - A3(6, -5, 0) * w
        open_ = .55 + .45 * u; grin = .35 + .9 * u; heat = .6 + .75 * u; blow = 1 + u; tail = .4 * q
    kf = lambda *q: np.array(keys(t, *q), float); hang = 0.0; sting = 0.0; web = .7 + .3 * s1; shut = 0.0; rest_ = A3(17, 9, -13)
    if wide == 3 and anim in ("idle", "fly", "tow"): roll += .16 + .05 * s1; z += 2.0 * sin(2 * a)      # летит криво
    if wide < 3 and anim in ("idle", "fly"): heat += .2
    if anim == "dive":                                                 # пикирует: взвилась, упала когтями вперёд, вышла вверх
        u = float(kf((0, 0), (.32, 1), (.44, 0), (1, 0))); w = float(kf((0, 0), (.32, 0), (.46, 1), (.72, 1), (1, .2))); q = (-1) ** k * w
        z = 52 + 12 * u - 14 * w; lean = .16 - .30 * u + .92 * w; flap = .75 * u - .30 * w + .05 * q; fold = .10 * u + .52 * w; sweep = .12 + .75 * w; nod = -.25 * u - .30 * w; blow = 1 + 2.4 * w
        R = rest_ * (1 - u - w) + A3(22, -10, 6) * u + A3(8, 27 + q, -2) * w; L = rest_ * (1 - u - w) + A3(22, -10, 6) * u + A3(8, 27 - q, -5) * w; open_ = .7 + .3 * w; grin = .4 + .9 * w; heat = .7 + .6 * w; tail = 0
    elif anim == "claw":                                               # когти крест-накрест
        R = kf((0, (17, 9, -13)), (.30, (23, -9, 14)), (.46, (4, 27, -2)), (.62, (-10, 20, -14)), (1, (17, 9, -13))); L = kf((0, (17, 9, -13)), (.42, (24, -8, 12)), (.62, (24, -6, 14)), (.78, (0, 26, -6)), (1, (17, 9, -13)))
        yaw = float(kf((0, 0), (.30, -.6), (.48, .55), (.62, .5), (.78, -.45), (1, 0))); lean = .16 + float(kf((0, 0), (.3, -.15), (.5, .35), (.8, .35), (1, 0))); z = 48; flap = .25 * sin(pi * t); open_ = 1.0; grin = 1.0; heat = 1.0; blow = 1.6
    elif anim == "sting":                                              # хвост жалом из-под подола
        u = float(kf((0, 0), (.36, 1), (.5, 0), (1, 0))); sting = float(kf((0, 0), (.36, -.35), (.52, 1), (.72, .95), (1, 0))); w = max(0, sting)
        lean = .16 + .22 * u - .55 * w; z = 52 + 7 * w; R = rest_ + A3(6, -8, 10) * w; L = R.copy(); flap = .5 * w - .2 * u; nod = .3 * w; heat = .7 + .4 * w; blow = 1.0 + .8 * w; grin = .9; tail = 0
    elif anim == "hurl":                                               # поднимает камни чарами и мечет
        u = float(kf((0, 0), (.32, 1), (.56, 1), (.70, 0), (1, 0))); w = float(kf((0, 0), (.56, 0), (.70, 1), (.85, .8), (1, 0))); q = (-1) ** k * u
        R = rest_ * (1 - u - w) + A3(21, 10 + q, 21) * u + A3(9, 26, 0) * w; L = rest_ * (1 - u - w) + A3(21, 10 - q, 21) * u + A3(9, 26, -3) * w; lean = .16 - .28 * u + .42 * w; z = 52 + 8 * u - 3 * w; flap = .45 * u - .2 * w; nod = -.2 * u + .1 * w; heat = .7 + .7 * max(u, w); grin = .4 + .8 * w; open_ = 1.0
    elif anim == "cast":                                               # рука вперёд, пальцы веером: алые иглы
        u = float(kf((0, 0), (.30, 1), (.42, 0), (1, 0))); w = float(kf((0, 0), (.30, 0), (.44, 1), (.8, 1), (1, 0))); q = (-1) ** k * w
        R = rest_ * (1 - u - w) + A3(8, -7, 12) * u + A3(12, 27 + q, 7) * w; L = rest_ + A3(5, -14, 6) * max(u, w); yaw = -.55 * u + .35 * w; lean = .16 - .1 * u + .18 * w; flap = .2 * u; heat = .7 + .7 * w; grin = .5 + .5 * w; open_ = 1.0; nod = -.1
    elif anim == "gust":                                               # хлопок крыльями вперёд
        u = float(kf((0, 0), (.34, 1), (.48, 0), (1, 0))); w = float(kf((0, 0), (.34, 0), (.50, 1), (.66, 1), (1, 0)))
        flap = .85 * u - .55 * w; bend_ = -.35 * u + .5 * w; sweep = .12 + .6 * u - 1.5 * w; lean = .16 - .25 * u + .40 * w; z = 50 + 9 * u - 2 * w; R = rest_ + A3(8, -12, 12) * u + A3(8, 6, 10) * w; L = R.copy(); blow = 1 + 1.6 * u - 1.2 * w; heat = .7 + .5 * w; grin = .4 + .7 * w
    elif anim == "whirl":                                              # волчок: крыло и хвост как коса
        yaw = 2 * pi * k / n; flap = -.12; bend_ = -.1; sweep = -.1; lean = .10; z = 40; R = A3(28, 4, -1); L = A3(28, 4, -1); grin = 1.0; heat = 1.0; blow = .8; open_ = 1.0; tail = 1.0
    elif anim == "tow":                                                # вор висит на хвосте: тянет вниз, она рвётся вверх
        flap = .62 * s1 + .12; bend_ = .5 * c1; z = 62 - 4.5 * c1; lean = .46 + .05 * s1; turn = .65; nod = -.05; sweep = .25; hang = 1.0; R = A3(17, 2, -14 + 2 * c1); L = A3(17, 8, -8 - 2 * c1); blow = 1.8; heat = .85; grin = .9; roll = .10 * s1
    elif anim == "buck":                                               # бьётся, пока вор режет крыло: x от -1 до 1 — куда рвёт
        x = 2 * k / max(1, n - 1) - 1; roll = .42 * x; yaw = .25 * x; z = 58 + 5 * abs(x); lean = .40; turn = .9 if wide == 4 else -.9; nod = .1; flap = .22 - .1 * abs(x); sweep = .2; R = A3(18, 0, 2 + 10 * x); L = A3(18, 0, 2 - 10 * x); grin = 1.1; heat = 1.0; blow = 1.6; tail = x; open_ = 1.0
    elif anim == "pull":                                               # кукловод: пальцы дёргают нити
        R = A3(19 + 2 * s1, 14, 15 + 6 * s1); L = A3(19 - 2 * s1, 14, 15 - 6 * s1); lean = .10; z = 56 + 2.6 * c1; nod = .22; turn = .16 * s1; heat = .95 + .2 * c1; open_ = 1.0; grin = .8; tail = .8 * s1
    elif anim == "hug":                                                # вор вцепился в грудь: сдирает его когтями
        x = 2 * k / max(1, n - 1) - 1; roll = .34 * x; yaw = .2 * x; z = 56 + 4 * abs(x); lean = -.24; nod = .42; turn = -.2 * x; R = A3(15, 17, 2 + 9 * x); L = A3(15, 17, 2 - 9 * x); open_ = .8; grin = 1.2; heat = 1.35; blow = 1.3; tail = x
    elif anim == "lose":                                               # крыло оторвано: рухнула боком, корчится, рванулась вверх
        u = float(kf((0, 0), (.22, 1), (.62, .9), (1, 0))); q = (-1) ** k; z = 50 - 13 * u; roll = (.62 if wide == 3 else -.62) * u + .05 * q * u; lean = .16 + .35 * u; nod = -.55 * u; flap = .5 * u + .08 * q * u; bend_ = -.3 * u; sg = 1 if wide == 3 else -1
        cl = A3(-3, 7, 3); R = rest_ * (1 - u) + (cl if sg < 0 else A3(24, 4, 12 + 2 * q)) * u; L = rest_ * (1 - u) + (cl if sg > 0 else A3(24, 4, 12 - 2 * q)) * u; grin = .4 + 1.1 * u; heat = .7 + .7 * u; blow = 1 + u; open_ = 1.0
    elif anim == "fall":                                               # конец: выгнулась, сила рвётся из груди, оседает дымом
        u = float(kf((0, 0), (.30, 1), (.55, .9), (.75, .2), (1, 0))); w = float(kf((0, 0), (.55, 0), (1, 1))); q = (-1) ** k * u; web = 1.4 * (1 - w); shut = w
        z = 52 + 12 * u - 30 * w; lean = .16 - .55 * u + .85 * w; nod = -.6 * u + .7 * w; R = rest_ * (1 - u) + A3(26 + q, -4, 10) * u - A3(8, 0, 8) * w; L = rest_ * (1 - u) + A3(26 - q, -4, 10) * u - A3(8, 0, 8) * w; grin = .3 + 1.2 * u; heat = max(.1, 1.0 + .6 * u - 1.0 * w); fold = .7 * w; flap = .3 * u - .4 * w; blow = 1 + .6 * u - .8 * w
    if anim == "wing": w = min(1, k / 6); z = 22 - 4 * (k >= 6); lean = -.9 - .62 * w if k >= 6 else -.4 * k; roll = .9 * k if k < 6 else .25; yaw = .5 * k if k < 6 else .6; flap = .5 - .6 * (k >= 6); fold = .12; heat = .5; torn = {1: False, -1: False}
    B = rz(yaw) @ ry(roll) @ rx(lean); O = v3(0, 0, z)                 # O — пояс
    c = lambda x, f, h: O + B @ v3(-x, -f, h)
    def line(p, r, col, part, **kw): m.tube(p, r if isinstance(r, (list, tuple, np.ndarray)) else [r] * len(p), col, part, n=kw.pop("n", 8), **kw)
    hot = lambda p, r: line(p, [max(.3, q * (.65 + .5 * min(1.2, heat))) for q in r], RED if heat < 1.1 else CORE, GLOW, n=6)
    chest = c(0, 1.5, 17); neck = c(0, 2.5, 25.5)
    # ---------- крылья ----------
    if anim == "wing": c = lambda x, f, h: O + B @ v3(-x - 34, -f, h - 14)
    for s in ((1,) if anim == "wing" else (1, -1)):
        S = c(s * 4.5, -5.5, 20)
        Fl = flap
        def W(out, back, up, tipw=0.0):                                # точка крыла: взмах тем сильнее, чем дальше от плеча
            o = out * (1 - .62 * fold); u = up * (1 - .15 * fold) - 10 * fold * (out / 78.0); b = back + sweep * out * .55 + 16 * fold * (out / 78.0)
            q = Fl + bend_ * (out / 78.0) ** 1.5; o, u = o * cos(q) - u * sin(q) * .55, u * cos(q) + o * sin(q)
            return S + B @ v3(-s * o, b, u)
        E, H = W(21, 5, 15), W(40, 6, 29)
        tr = torn[s]
        tips = [W(84, 12, 31), W(82, 15, 0), W(64, 17, -25), W(40, 16, -35)]; mids = [W(63, 8, 38), W(64, 11, 18), W(54, 12, 2), W(41, 12, -5)]
        if tr: tips = [H + (x - H) * q for x, q in zip(tips, (.52, .30, .62, .40))]; mids = [H + (x - H) * .5 + v3(0, 0, .5) for x in tips]
        q2 = lambda p0, p1, p2, u: p0 * (1 - u) ** 2 + p1 * 2 * u * (1 - u) + p2 * u * u
        bones = [(H, mids[j], tips[j]) for j in range(4)] + [(E, W(21, 11, -8), W(18, 14, -31)), (S, W(5, 6, -9), W(5, 7, -20))]
        U = np.linspace(0, 1, 15); V = np.linspace(0, 1, 11); back_ = B @ v3(0, .5, 0)
        for j in range(5):
            A, Z = bones[j], bones[j + 1]; P, C = [], []
            for u in U:
                pa, pz = q2(*A, u), q2(*Z, u); row, cr = [], []
                for v in V:
                    cut = (.62 + .34 * abs(sin(v * 13 + j * 1.7)) if tr else 0) + .26 * sin(pi * v) + (.10 * abs(sin(v * 19 + j * 2.1)) if u > .6 else 0)      # фестон и рванина по краю
                    uu = u * (1 - min(.93, cut) * u); p = q2(*A, uu) * (1 - v) + q2(*Z, uu) * v + B @ v3(0, 2.6 * sin(pi * v) * u, 0)
                    row.append(p); g_ = .55 * u + .16 * sin(v * 24 + u * 5) * (u > .1); vein = abs(sin(v * pi * 3 + 1.2 * u)) < .16
                    cr.append(tone(EDGE if u > .93 else WING * (1 - max(0, min(1, g_))) + WEB * max(0, min(1, g_)), .22 if vein and u < .9 else 0))
                P.append(row + [x + back_ for x in row[::-1]]); C.append(cr + [tone(x, -.18) for x in cr[::-1]])
            m.grid(np.array(P), np.array(C), HAIRS); rim = P[-1][:len(V)]; hot([x - back_ for x in rim], [.25 + .5 * sin(pi * v) + .25 * (q_ % 3 == j % 3) for q_, v in enumerate(V)])      # край тлеет
        for j, (p0, p1, p2) in enumerate(bones[:5]):                   # кости пальцев поверх перепонки, на концах когти
            line([q2(p0, p1, p2, u) - back_ * 1.2 for u in np.linspace(0, .97, 8)], np.linspace(1.9, .5, 8), BONE, LEG_R, n=7)
            d = unit(p2 - p1); line([p2 - d * 1.5, p2 + d * 2.5, p2 + d * 5.5 + v3(0, 0, -1.4)], [.95, .7, .08], TIP, GEAR, n=6)
        line([S, E], [4.2, 3.2], BONE, LEG_R, n=10); line([E, H], [3.1, 2.5], BONE, LEG_R, n=10); m.ball(E, (3.7,) * 3, tone(BONE, .1), LEG_R, n=9); m.ball(H, (3.1,) * 3, tone(BONE, .1), LEG_R, n=9)
        up_ = unit(H - E); line([H, H + up_ * 4 + v3(0, -1, 2), H + up_ * 6 + v3(0, -4.5, 6), H + up_ * 5 + v3(0, -8.5, 6.5)], [2.0, 1.7, 1.1, .1], np.array([HORN, HORN, TIP, TIP]), GEAR, n=8)      # большой коготь на сгибе
        hot([q2(*bones[1], u) - back_ * 2.2 for u in (.12, .3, .5, .66)], (.3, .9, .8, .2)); hot([q2(*bones[2], u) - back_ * 2.2 for u in (.16, .36, .58)], (.3, .9, .2))
    if anim == "wing": return m
    if wide < 3 and web > .05:                                         # алая сила вместо крыльев: шесть нитей-лап
        for s in (1, -1):
            for q in range(3):
                g_ = a + q * 1.9 + (0 if s > 0 else 1.0); S = c(s * 3.6, -5.5, 18 - 4 * q); far = (40 - 4 * q) * web; up_ = (34 - 27 * q) * web
                P_ = [S, S + v3(-s * far * .34, 7, up_ * .62 + 5 + 2 * sin(g_)), S + v3(-s * far * .80, 8, up_ * 1.0 + 5 + 3 * sin(g_ + .8)), S + v3(-s * far * 1.12, 4, up_ * .9 - 2 + 3.5 * sin(g_ + 1.6)), S + v3(-s * far * 1.22, -1, up_ * .55 - 10 + 4 * sin(g_ + 2.2))]
                P_ = B @ (np.array(P_) - S).T if False else np.array(P_)
                line(P_, [2.0, 1.7, 1.4, .95, .12], np.array([WING, DEEP, WEB, EDGE, EDGE]), LEG_R, n=6)
                hot([x + v3(0, -1.5, .6) for x in P_[1:]], (.5, 1.25, .9, .15))
    # ---------- хвост ----------
    p = [c(0, -4, -2)]; d0 = B @ v3(0, .8, -.55)
    for q in range(1, 15): w = q / 14; p.append(p[0] + v3(9 * sin(w * 3.4 + tail * 1.6 + a * .0) * w * 1.3, 0, 0) + d0 * (28 * w) + v3(6 * sin(w * 5 + a) * w, 6 * w * blow, -14 * w + 20 * w * w))
    if hang: p = [p[0] + d0 * (30 * q / 14) + v3(2.0 * sin(q * .35 + a) * q / 14, 3 * q / 14 * (1 - q / 28), -52 * (q / 14) ** 1.3) for q in range(15)]
    if sting: g0 = c(0, 7, -17); g1 = c(0, 45, -12); w_ = max(0, sting); p = [p[0] * (1 - w_) ** 1 + p[0] * 0 + (p[q] - p[0]) * (1 - w_) + w_ * ((1 - q / 14) ** 2 * c(0, -5, -4) + 2 * (q / 14) * (1 - q / 14) * c(0, -4, -36) + (q / 14) ** 2 * g1) + (B @ v3(0, 8, 6)) * max(0, -sting) * q / 14 for q in range(15)]
    line(p, np.linspace(2.7, .9, 15), np.array([tone(SHADE, -.35 * q / 14) for q in range(15)]), LEG_L, n=8); e = unit(p[-1] - p[-2]); sd = unit(np.cross(e, v3(0, 1, .2)))
    line([p[-1] - e, p[-1] + e * 3.5, p[-1] + e * 9.5], [1.2, 4.0, .1], np.array([HORN, HORN, TIP]), GEAR, side=sd, n=8, flat=.35)
    # ---------- платье: от пояса вниз, рвётся и тает дымом ----------
    N = 34; rows = 15; P, C = [], []
    for j in range(rows):
        w = j / (rows - 1); r = 6.2 + 12.5 * w ** .8; row, cr = [], []
        for q in range(N):
            b = 2 * pi * q / N; rag = (3.5 * abs(sin(b * 4.5 + .6)) + 4.5 * abs(sin(b * 2.5 + 1.1))) * w ** 3; wave = 1.8 * w * sin(b * 5 + a + w * 3)
            row.append(O + B @ v3((r + wave) * cos(b), (r * .82 + wave) * sin(b), 0) * 1.0 + v3(1.6 * w * sin(a + w * 2), (3.0 + 6 * w) * w * blow, 0) + (B @ v3(0, 0, -1)) * (40 * w - rag) * .6 + v3(0, 0, -(40 * w - rag) * .4))
            fold_ = .14 * sin(b * 9 + w * 2); slit = min(abs(b - 1.5 * pi - .55), abs(b - 1.5 * pi + .55)) < .13 and w > .12      # розовая кайма по запаху
            cr.append(TRIM * (1 - w * .5) if slit else tone(ROBE * (1 - w ** 1.4) + DEEP * w ** 1.4, fold_ - .25 * w))
        P.append(row); C.append(cr)
    m.grid(np.array(P), np.array(C), SASH)
    for q in range(13):                                                # языки дыма под подолом, в них алые искры
        b = q * 2.4; r = 12.5 * ((q + 1) / 13) ** .5; p0 = O + B @ v3(r * cos(b), r * .8 * sin(b), -26) + v3(0, 6 * blow, -11); ln = 10 + 4 * ((q * 5) % 4) + 2 * sin(a + q)
        line([p0, p0 + v3(2 * sin(a + q), 2.5 * blow, -ln * .45), p0 + v3(3.4 * sin(a + q * 1.7), 5.5 * blow, -ln)], [4.4, 3.0, .15], np.array([DEEP, tone(DEEP, -.35), rgb("140c1c")]), SASH, n=7)
        if q % 4 == 1: hot([p0 + v3(0, -3.4, 0), p0 + v3(2 * sin(a + q), 2.5 * blow - 2.6, -ln * .5)], (.9, .2))
    # ---------- стан: корсет из костяных пластин ----------
    m.tube([c(0, 0, -2), c(0, .2, 3), c(0, .6, 9), c(0, 1.2, 15), c(0, 1.0, 20), c(0, 1.4, 23)], [6.6, 5.9, 6.6, 8.0, 7.6, 4.2], np.array([ROBE, ROBE, ROBE, ROBE, ROBE, DEEP]), TORSO, side=B @ v3(1, 0, 0), n=22, flat=.78)
    for q in range(4): line([c(6.8 * cos(w) * (1 + .05 * q), 1 + 6.6 * sin(w), 5.4 + 3.6 * q + 1.8 * abs(cos(w))) for w in np.linspace(.12, pi - .12, 11)], 1.15 - .08 * q, HORN if q % 2 else tone(HORN, .14), HAT, n=6)
    hot([c(0, 6.9, 19), c(.9, 8.2, 14.5), c(-.7, 7.6, 10), c(.3, 6.6, 5.5)], (.4, 1.3, 1.1, .3))
    line([c(6.9 * cos(w), 5.6 * sin(w), .4) for w in np.linspace(0, 2 * pi, 25)], 1.7, GOLD, GEAR, cap=False, n=7); m.ball(c(0, 6.4, .2), (3.0, 1.6, 3.0), GOLD, GEAR, B, 10); m.ball(c(0, 7.8, .2), (1.6, .9, 1.6), RED, GLOW, B, 8)
    for q in range(-2, 3): line([c(q * 2.6, 6.2 - abs(q) * .5, -1), c(q * 2.8, 7.4 - abs(q) * .5, -7 - (2 - abs(q)) * 2.2)], [.6, .8], OLD if q % 2 else GOLD, GEAR, n=6)
    for s in (1, -1):                                                  # плечи: стоячий ворот и шипы
        for q in range(3): p0 = c(s * (7.0 + 1.7 * q), -1.5, 21.5 - 1.4 * q); dd = B @ v3(-s * (.45 + .28 * q), .25, 1.0 - .22 * q); line([p0, p0 + dd * 4.5, p0 + dd * 9 + B @ v3(s * .8, 0, .8)], [1.9, 1.4, .1], np.array([HORN, HORN, TIP]), GEAR, n=7)
    # ---------- руки: длинные, с когтями и золотыми браслетами ----------
    for s, Q, part in ((1, R, ARM_R), (-1, L, ARM_L)):
        top = c(s * 8.4, .8, 20.5); hand = c(s * Q[0], Q[1], 20.5 + Q[2]); el, hand = body.bend(top, hand, 13.5, 14.0, B @ v3(-s * .9, .7, -.35)); sk = SKIN if s > 0 else tone(SKIN, -.10); ax = unit(hand - el)
        m.ball(top, (3.7, 3.7, 3.9), ROBE, part, n=9); line([top, top * .45 + el * .55, el], [3.6, 3.4, 4.3], np.array([ROBE, ROBE, TRIM]), part, n=11); line([el - ax * .5, el * .5 + hand * .5, hand], [2.3, 2.5, 1.9], np.array([sk, sk, tone(sk, -.3)]), part, n=9)
        for q in range(5): b = q * 1.3 + 2; dd = v3(cos(b) * .4, sin(b) * .4 + .25 * blow, -1); line([el + dd * 1.5, el + dd * (6 + q % 3 * 2.5)], [2.0, .15], DEEP if q % 2 else ROBE, part, n=5)      # рваный рукав
        for u in (.72, .84): line([el * (1 - u) + hand * u + (unit(np.cross(ax, v3(0, 0, 1)) + v3(1e-3, 0, 0)) * cos(w) + np.cross(ax, unit(np.cross(ax, v3(0, 0, 1)) + v3(1e-3, 0, 0))) * sin(w)) * 2.6 for w in np.linspace(0, 2 * pi, 13)], .75, GOLD, GEAR, cap=False, n=5)
        d = ax; cr = unit(np.cross(d, v3(0, 0, 1)) + v3(1e-3, 0, 0)); dn = np.cross(d, cr); dn = dn if dn[2] < 0 else -dn; m.ball(hand + d * 1.2, (2.5, 2.5, 2.3), tone(sk, -.3), part, n=8)
        for q in (-1.5, -.5, .5, 1.5): b0 = hand + d * 2.8 + cr * q * 1.35; line([b0, b0 + d * 3.6 + cr * q * 1.2 * open_ - dn * .8, b0 + d * 6.4 + cr * q * 1.7 * open_ + dn * .8, b0 + d * 9.4 + cr * q * 1.8 * open_ + dn * 3.4], [1.05, .95, .8, .08], np.array([tone(sk, -.4), HORN, HORN, TIP]), GEAR, n=6)
        th = hand + cr * s * 2.0 * (1 if cr[0] * -s < 0 else -1) + d; line([th, th + d * 3 - cr * 0 + dn * 1.6, th + d * 5 + dn * 3.6], [1.0, .8, .08], np.array([tone(sk, -.4), HORN, TIP]), GEAR, n=6)
    # ---------- голова ----------
    Hd = B @ rx(-lean * .75 + nod) @ rz(turn); hc = neck + B @ v3(0, 0, 1) * 5.6 + Hd @ v3(0, -1.6, 2.2); h = lambda x, f, u: hc + Hd @ v3(-x, -f, u)
    line([c(0, 1.2, 21.5), neck, hc], [2.7, 2.4, 2.4], tone(SKIN, -.18), HEAD, n=9)
    m.ball(hc, (6.5, 6.9, 7.4), SKIN, HEAD, Hd, 18); m.ball(h(0, 3.0, -3.8), (4.2, 3.9, 4.0), SKIN, HEAD, Hd, 12)      # лицо сердечком
    for s in (1, -1):
        m.ball(h(s * 4.0, 4.0, -1.9), (2.0, 1.8, 1.4), tone(SKIN, .10), HEAD, Hd, 8)                                    # скулы
        m.ball(h(s * 2.85, 5.75, .5), (2.3, 1.1, 1.6), rgb("2a1226"), HEAD, Hd @ ry(s * .30), 9); m.ball(h(s * 2.8, 6.55, .4), (1.65, .8, .95), CORE if heat > 1 else RED, GLOW, Hd @ ry(s * .34), 9); m.ball(h(s * 2.6, 7.1, .45), (.55, .5, .8), CORE, GLOW, Hd, 6)
        line([h(s * .9, 6.9, 1.7), h(s * 2.9, 6.6, 2.9), h(s * 5.2, 4.9, 4.0)], [.5, .75, .2], HAIR, HAT, n=5)          # злые брови
        line([h(s * 3.0, 6.0, -1.2), h(s * 3.3, 5.9, -3.2), h(s * 2.7, 5.6, -5.0)], [.42, .38, .1], rgb("2a1226"), HEAD, n=5)      # чёрные слёзы
        # рога: из висков вверх, назад и концами вперёд; на каждом два золотых кольца
        A_ = [h(s * 4.4, .6, 5.0), h(s * 8.0, -1.6, 9.2), h(s * 11.4, -4.6, 14.8), h(s * 11.6, -5.4, 21.4), h(s * 8.4, -2.4, 26.6), h(s * 5.2, 1.4, 28.6)]
        line(A_, [2.7, 2.6, 2.2, 1.6, .95, .08], np.array([HORN, HORN, HORN, tone(HORN, .16), TIP, TIP]), GEAR, n=10)
        for j in (1, 2): dd = unit(A_[j + 1] - A_[j - 1]); u_ = unit(np.cross(dd, v3(0, 1, 0))); w_ = np.cross(dd, u_); line([A_[j] + (u_ * cos(w) + w_ * sin(w)) * (2.9 - .3 * j) for w in np.linspace(0, 2 * pi, 13)], .75, GOLD, GEAR, cap=False, n=5)
        line([h(s * 6.0, .4, -.6), h(s * 8.6, -1.2, .8), h(s * 10.8, -2.8, 2.6)], [1.5, 1.1, .1], SKIN, HEAD, n=7)        # острые уши, серьги
        m.ball(h(s * 7.0, .2, -3.2), (.9, .9, 1.4), GOLD, GEAR, n=6)
    line([h(0, 6.9, 1.2), h(0, 7.9, -1.4), h(0, 7.2, -2.0)], [.6, .95, .5], tone(SKIN, .08), HEAD, n=6)
    g_ = max(.0, grin); m.ball(h(0, 6.0, -4.4 - .9 * g_), (2.1 + .6 * g_, 1.2, .55 + 1.7 * g_), rgb("3a0c1c"), HEAD, Hd, 9); line([h(-2.6 - .5 * g_, 5.9, -3.6), h(0, 7.2, -4.0), h(2.6 + .5 * g_, 5.9, -3.6)], [.25, .55, .25], LIP, HEAD, n=5)
    for s in (1, -1): line([h(s * 1.4, 7.0, -4.0), h(s * 1.4, 7.1, -5.9 - .5 * g_)], [.5, .08], v3(1, 1, .96), GEAR, n=5)
    # венец прежней Нигоры и волосы: чёлка, две косы и живые пряди, что тянутся назад
    m.ball(h(0, -1.2, 2.2), (7.1, 6.7, 7.0), HAIR, HAIRS, Hd, 14)
    for q in range(9): w = -1.25 + q * .3125; line([h(1.0 * sin(w), 3.6, 8.4), h(5.6 * sin(w), 6.3 - 1.6 * abs(w), 5.4), h(6.9 * sin(w), 5.9 - 2.4 * abs(w), 2.6 - 2.2 * abs(w))], [1.7, 1.5, .1], HAIR if q % 2 else LOCK, HAIRS, n=6)
    line([h(7.0 * sin(w), 6.9 * cos(w) - .2, 5.6 + .5 * cos(w)) for w in np.linspace(-1.4, 1.4, 15)], .8, GOLD, GEAR, n=6); m.ball(h(0, 7.3, 6.5), (1.3, .9, 1.6), RED, GLOW, Hd, 7)
    for q in range(13):
        w = (q - 6) / 6.0; p0 = h(5.6 * sin(w * 1.5), -3.6 - 1.6 * cos(w), 4.0 - 5.0 * abs(w)); ln = 23 + 6 * ((q * 3) % 4); ph = a + q * 1.3; pts = [p0]
        for j in range(1, 8): u = j / 7; pts.append(p0 + v3(-w * 15 * u + 3.6 * u * sin(ph + 4.5 * u), (.65 + .28 * blow) * ln * u ** .9 * .75, ln * (.10 - .62 * u * (1.5 - .3 * blow)) * u + 2.4 * u * cos(ph + 4 * u)))
        line(pts, [2.6, 2.7, 2.5, 2.1, 1.7, 1.2, .8, .12], np.array([HAIR if q % 3 else LOCK] * 5 + [LOCK, tone(LOCK, .1), WEB]), HAIRS, n=6)
    for s in (1, -1):                                                  # косы спереди, перевиты золотом
        pts = [h(s * 5.9, 1.6, .5)]
        for j in range(1, 9): pts.append(pts[0] + v3(-s * (1.4 * j * .5) + .5 * sin(a + j * .8), -1.2 + .30 * j * blow - .4 * j * 0, -2.9 * j))
        line(pts, [1.7 + .55 * (j % 2) for j in range(9)], HAIR, HAIRS, n=7)
        for j in (3, 6): m.ball(pts[j], (2.1, 2.1, .9), GOLD, GEAR, n=7)
        line([pts[-1], pts[-1] + v3(0, .6, -4)], [1.5, .1], TRIM, HAT, n=6)
    m.tip = p[-1]; m.root = c(5.5, -8, 21) if wide == 4 else c(-5.5, -8, 21); m.heart = c(0, 8.4, 14.5); m.hr = c(R[0], R[1], 20.5 + R[2]); m.hl = c(-L[0], L[1], 20.5 + L[2]); m.back = p[0]
    m.head = hc; m.face = h(0, 7, 0); m.grip = c(R[0], R[1], 20 + R[2]); m.other = c(-L[0], L[1], 20 + L[2]); m.core = chest
    return m

_A = {"idle": 10, "fly": 10, "dive": 9, "claw": 9, "sting": 7, "cast": 9, "lose": 10}
_B = {"hurl": 10, "gust": 8, "tow": 10, "buck": 11}
DEMON = {"roar": 14, "roar_2": 14, "whirl_3": 8, "whirl_2": 8, "pull_2": 10, "hug_2": 11, "fall_2": 12, "wing": 8}
for w_, extra in (("", _B), ("_3", _B), ("_2", {})):
    DEMON.update({q + w_: f for q, f in {**_A, **extra}.items() if not (q == "lose" and w_ == "")})
