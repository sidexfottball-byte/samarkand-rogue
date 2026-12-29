# Четырёхрукий рыцарь, четвёртый слуга Нигоры: воронёные латы с золотом, внутри никого, только жар в щели для глаз — туда и бить.
# Верхними руками держит две стальные сабли, нижними щит и цепь с билом. Руки ему рубят по одной: правая сабля, левая, щит; цепь остаётся до конца.
# Имя движения: что делает, потом «o» (щит улетел), потом _3 _2 _1 — сколько рук осталось. Никакой архитектуры и никакого огня (решение автора 29.12).
# Вперёд = -Y, вправо от него = -X.
import numpy as np
from math import sin, cos, pi
import body
from body import Mesh, rgb, unit, v3, rx, ry, rz, INK, HEAD, HAIRS, TORSO, SASH, ARM_R, ARM_L, LEG_R, LEG_L
from beasts import tone, ease, mix, keys, HAT, GEAR, GLOW
IRON, DARK, STEEL, KEEN = map(rgb, ("3b4256", "1d2030", "6f7a94", "c4cee0"))      # воронёная сталь, тень, грани, кромка
GOLD, OLD = map(rgb, ("e6ae45", "94602a"))
CLOTH, WINE = map(rgb, ("9c2434", "5c1426"))
EMBER, HOT = v3(1, .562, .14), v3(1, .951, .362)                      # горят и в темноте (light.gdshader)

def knight(anim, t, k, n):
    if anim in ("armr", "arms"): return severed(anim, k, n)
    arms = 4                                                          # сколько рук ещё цело
    if anim[-2:-1] == "_": arms = int(anim[-1]); anim = anim[:-2]
    shield, ball = arms > 1, True                                     # цепь брошена — било рисует игра (knight.gd)
    if anim.endswith("o"): anim, shield = anim[:-1], False
    wrap, tilt, hang = False, 0.0, None
    a = 2 * pi * k / max(1, n); s1, c1 = sin(a), cos(a); m = Mesh(); A3 = lambda *v: np.array(v, float); orbit = None
    if anim == "bola":                                                # било отдельно: игра водит его сама
        R_ = rz(a / 5) @ rx(a); m.ball(v3(0, 0, 9), (5.4,) * 3, IRON, HAT, n=12); m.tube([v3(0, 0, 9) + R_ @ v3(5.6 * cos(w), 5.6 * sin(w), 0) for w in np.linspace(0, 2 * pi, 21)], [1.0] * 21, GOLD, GEAR, cap=False, n=6)
        for q in range(12): w = q * 2.4; zz = 1 - 2 * (q + .5) / 12; d = R_ @ v3(cos(w) * (1 - zz * zz) ** .5, sin(w) * (1 - zz * zz) ** .5, zz); m.tube([v3(0, 0, 9) + d * 4.6, v3(0, 0, 9) + d * 9.2], [1.6, .12], KEEN, GEAR, n=6)
        m.grip = v3(0, 0, 9); return m
    if anim == "plate":                                               # щит в полёте, плашмя
        c = v3(0, 0, 14); up = unit(v3(.16 * cos(a), .16 * sin(a), 1)); side = unit(np.cross(up, v3(0, 1, 0))); fw = np.cross(up, side)
        m.ball(c, (13.4, 13.4, 2.8), IRON, HAT, np.stack([side, fw, up], 1), 16)
        for r, w_, col, f, part in ((13.0, 1.6, GOLD, .4, GEAR), (8.2, .9, OLD, 2.4, GEAR), (10.6, .8, KEEN, 1.8, GEAR)): m.tube([c + up * f + (side * cos(w) + fw * sin(w)) * r for w in np.linspace(0, 2 * pi, 29)], [w_] * 29, col, part, cap=False, n=7)
        for q in range(8): w = 2 * pi * q / 8 + a / 8; d = side * cos(w) + fw * sin(w); m.tube([c + d * 12, c + d * 18], [1.8, .2], KEEN, GEAR, n=6)
        m.ball(c + up * 2.8, (4.2, 4.2, 2.8), STEEL, HAT, n=11); m.tube([c + up * 4.5, c + up * 10], [2.0, .15], KEEN, GEAR, n=8); m.grip = c; return m
    lean, yaw, z, nod, turn, heat = .07, 0.0, .6 * s1, .04, 0.0, .6 + .3 * s1
    # кисти (вбок, вперёд, вверх): верхние с саблями, нижние со щитом и цепью; клинки (куда); ступни
    UR, UL = np.array([25.0, 13.0, 47 + 1.2 * s1]), np.array([25.0, 13.0, 47 - 1.2 * s1]); BR, BL = v3(-.55, -.30, .85), v3(.55, -.30, .85)
    LR, LL = np.array([17.0, 17.0, 27 + .8 * c1]), np.array([22.0, 8.0, 24 + .8 * c1]); FR, FL = np.array([9.5, 3.0, 0.0]), np.array([9.5, -3.0, 0.0]); swing = 1.6 * s1; cape = 1.2 * s1
    if anim == "walk":
        for P, ph in ((FR, 0), (FL, pi)): u = a + ph; P[1] = 11 * cos(u); P[2] = 6.5 * max(0, -sin(u))
        z = 1.4 * cos(2 * a) - .6; lean = .14; turn = .05 * s1; UR[1] += 4 * c1; UL[1] -= 4 * c1; UR[2] += 1.6 * sin(2 * a); UL[2] += 1.6 * sin(2 * a); LL[1] -= 3 * c1; swing = 5 * c1; cape = 4 + 1.5 * sin(2 * a)
    elif anim == "roar":                                              # скрестил сабли над головой, искры, развёл
        u = float(keys(t, (0, 0), (.3, 1), (.5, 1), (.68, 0), (1, 0))); w = float(keys(t, (0, 0), (.5, 0), (.68, 1), (1, 1))); q = .8 * (-1) ** k * max(u, w)
        UR = UR * (1 - u) + np.array([4.0 + q, 14.0, 70.0]) * u + np.array([12.0, 0, 10.0]) * w; UL = UL * (1 - u) + np.array([4.0 - q, 16.0, 70.0]) * u + np.array([12.0, 0, 10.0]) * w
        BR = unit(v3(-.55, -.3, .85) * (1 - u) + v3(.75, -.15, .7) * u + v3(-.5, 0, 0) * w); BL = unit(v3(.55, -.3, .85) * (1 - u) + v3(-.75, -.15, .7) * u + v3(.5, 0, 0) * w)
        LR += np.array([8.0, -4, 4]) * w; LL += np.array([9.0, 0, 6]) * w; lean = .07 - .22 * w; heat = .6 + .9 * max(u, w); nod = -.2 * w; z = 1.5 * w
    elif anim in ("cutr", "cutl"):                                    # рубит наотмашь: замах кадры 0–2, удар на третьем
        q = -1 if anim == "cutl" else 1; w = (.5, 1.0, 1.08, 0, 0, 0, 0, 0)[k]; h = (0, 0, 0, 1.0, 1.15, 1.0, .6, .2)[k]; H, D = (UR, BR) if q > 0 else (UL, BL); rest, d0 = H.copy(), D.copy()
        u = min(1, h); H = rest * (1 - min(1, w + u)) + A3(33, -8, 68) * w + (A3(2, 33, 38) if k == 3 else A3(-10, 27, 25)) * u
        D = unit(d0 * (1 - min(1, w + u)) + v3(-q * .35, .75, .6) * w + (v3(q * .55, -.85, -.05) if k == 3 else v3(q * .95, -.25, -.25)) * u)
        if q > 0: UR, BR = H, D; UL += A3(3, -5 * u + 3 * w, 2 * w)
        else: UL, BL = H, D; UR += A3(3, -5 * u + 3 * w, 2 * w)
        yaw = q * (-.45 * w + .62 * h); turn = -yaw * .6; lean = .07 - .10 * w + .30 * h; (FL if q > 0 else FR)[1] += 12 * h; (FR if q > 0 else FL)[1] -= 8 * h; cape = 7 * h - 2 * w; heat = .7 + .5 * u
    elif anim in ("stabr", "stabl"):                                  # выпад: сабля у бедра, потом вся рука и всё тело вперёд
        q = -1 if anim == "stabl" else 1; w = (.6, 1.0, 1.1, 0, 0, 0, 0, 0)[k]; h = (0, 0, 0, 1.0, 1.08, 1.0, .5, .15)[k]; u = min(1, h); H, D = (UR, BR) if q > 0 else (UL, BL)
        H = H * (1 - min(1, w + u)) + A3(25, -16, 45) * w + A3(2, 31, 47) * u; D = unit(D * (1 - min(1, w + u)) + v3(q * .12, -1, .10) * w + v3(q * .05, -1, -.04) * u)
        if q > 0: UR, BR = H, D; UL += A3(5, -14 * u, 0)
        else: UL, BL = H, D; UR += A3(5, -14 * u, 0)
        yaw = q * (-.65 * w + .60 * h); turn = -yaw * .8; lean = .04 + .06 * w + .42 * h; z = -3 * w - 6 * h; (FL if q > 0 else FR)[1] += 19 * h; (FR if q > 0 else FL)[1] -= 15 * h; cape = 10 * h; heat = .8 + .4 * u
    elif anim in ("chopr", "chopl", "jabr", "jabl"):                  # сверху в пол: замах 0–3, удар 4, дальше клинок застрял и он тянет. jab: клинок в полу, бьёт щитом
        q = 1 if anim.endswith("r") else -1; jab = anim.startswith("jab"); w = 0 if jab else (.4, .85, 1.0, 1.05, 0, 0, 0, 0, 0, 0)[k]; h = 1.0 if jab else (0, 0, 0, 0, 1.0, 1.05, 1, 1, 1, 1)[k]; e = 0 if jab or k < 6 else (-1) ** k
        H, D = (UR, BR) if q > 0 else (UL, BL); H = H * (1 - min(1, w + h)) + A3(12, -6, 76) * w + A3(5, 28 - .8 * e, 25 + 1.0 * e) * min(1, h); D = unit(D * (1 - min(1, w + h)) + v3(-q * .1, .85, .5) * w + v3(q * .04, -.72, -.70) * h)
        if q > 0: UR, BR = H, D; UL += A3(7, -8 * h, 4 * w)
        else: UL, BL = H, D; UR += A3(7, -8 * h, 4 * w)
        yaw = q * (-.25 * w + .18 * h); lean = .07 - .22 * w + .50 * h - .05 * abs(e); z = 2.5 * w - 7 * h; nod = -.12 * w - .10 * h; (FL if q > 0 else FR)[1] += 12 * h; (FR if q > 0 else FL)[1] -= 8 * h; cape = 8 * h; heat = .8 + .5 * h; LL += A3(6, -5, 3) * h
        if jab: v = (.6, 1.0, 1.0, -1.0, -1.1, -.7, -.3, 0)[k]; yaw += .22 * v; LR = A3(18, 14, 28) * (1 - abs(min(1, abs(v)))) + (A3(23, -4, 33) if v > 0 else A3(4, 25, 36)) * min(1, abs(v))
    elif anim == "punch":                                             # щитом в лицо
        w = (.6, 1.0, 1.05, 0, 0, 0, 0, 0)[k]; h = (0, 0, 0, 1.0, 1.1, .9, .5, .15)[k]; u = min(1, h); LR = LR * (1 - min(1, w + u)) + A3(23, -8, 34) * w + A3(1, 25, 42) * u; yaw = -.5 * w + .55 * h; turn = -yaw * .8; lean = .05 + .30 * h; z = -2 * w
        FL[1] += 13 * h; FR[1] -= 8 * h; UR += A3(4, -4 * u, 2 * w); UL += A3(4, -8 * u, 0); cape = 6 * h; heat = .8 + .4 * u
    elif anim == "kick":                                              # ногой в живот: поджал, ударил пяткой
        w = (.5, 1.0, 1.0, 0, 0, 0, 0, 0)[k]; h = (0, 0, 0, 1.0, 1.08, .8, .4, .1)[k]; u = min(1, h); FR = FR * (1 - min(1, w + u)) + A3(9.5, 9, 14) * w + A3(3, 28, 32) * u; FL = A3(6, -3, 0); lean = .07 + .06 * w - .36 * h; yaw = .12 * w + .30 * h; turn = -yaw; z = -1 - 1.5 * w
        UR += A3(7, -7 * u, -3 * u); UL += A3(7, 3 * u, 0); LR += A3(13 * u, -12 * u, 3 * u); LL += A3(6 * u, -4 * u, 3 * u); cape = 5 * h; nod = .25 * h
    elif anim == "head":                                              # шлемом: отвёл голову, боднул рогами
        w = (.6, 1.0, 1.05, 0, 0, 0, 0, 0)[k]; h = (0, 0, 0, 1.0, 1.08, .9, .5, .15)[k]; lean = .07 - .34 * w + .72 * h; nod = -.40 * w + .45 * h; z = -2 * w - 5 * h; FL[1] += 15 * h; FR[1] -= 9 * h; cape = 9 * h - 3 * w; heat = .8 + .5 * h
        LL += A3(8, -10 * h + 4 * w, 4); LR += A3(8, -12 * h, 3); UR += A3(4, -8 * h, 0); UL += A3(4, -8 * h, 0)
    elif anim == "fist":                                              # кулак, обмотанный цепью
        wrap = True; ball = False; w = (.6, 1.0, 1.08, 0, 0, 0, 0, 0)[k]; h = (0, 0, 0, 1.0, 1.1, .9, .5, .15)[k]; u = min(1, h); LL = LL * (1 - min(1, w + u)) + A3(24, -12, 40) * w + A3(-2, 25, 43) * u; yaw = .55 * w - .70 * h; turn = -yaw * .8; lean = .05 + .32 * h; z = -2 * w
        FR[1] += 14 * h; FL[1] -= 9 * h; LR += A3(3, -6 * u, 2); cape = 6 * h; heat = .8 + .4 * u
    elif anim in ("tossr", "tossl"):                                  # подкинул щит и врезал по нему саблей: удар на шестом кадре
        q = -1 if anim == "tossl" else 1; up_ = (0, .25, .7, 1.0, 1.1, 1.0, 0, 0, 0, 0)[k]; w = (.2, .5, .8, 1.0, 1.08, 1.0, 0, 0, 0, 0)[k]; h = (0, 0, 0, 0, 0, 0, 1.0, 1.15, .7, .25)[k]; u = min(1, h); H, D = (UR, BR) if q > 0 else (UL, BL)
        H = H * (1 - min(1, w + u)) + A3(33, -10, 66) * w + (A3(2, 33, 44) if k == 6 else A3(-10, 27, 30)) * u; D = unit(D * (1 - min(1, w + u)) + v3(-q * .4, .8, .5) * w + (v3(q * .5, -.85, .1) if k == 6 else v3(q * .95, -.25, -.1)) * u)
        if q > 0: UR, BR = H, D
        else: UL, BL = H, D
        LR = A3(12, 17, 27 + 12 * min(1, up_)); hang = None if k < 2 else A3(2, 34, 38 + 22 * up_ - (8 if k == 5 else 0)); shield = k < 7; yaw = q * (-.40 * w + .60 * h); turn = -yaw * .6; nod = -.2 * up_; lean = .05 - .06 * w + .26 * h; (FL if q > 0 else FR)[1] += 11 * h; cape = 7 * h; heat = .8 + .4 * u
    elif anim == "buck":                                              # вор на плече или на шлеме: мотает его из стороны в сторону. Кадр 5 ровно, края крайние
        u = (k - 5) / 5.0; tilt = .30 * u; yaw = .22 * u; lean = .10 + .10 * abs(u); nod = -.10; turn = .15 * u; z = -2 - 3 * abs(u); UR = A3(29 - 4 * u, 6, 52 + 9 * u); UL = A3(29 + 4 * u, 6, 52 - 9 * u); BR, BL = unit(v3(-.8, .1, .55)), unit(v3(.8, .1, .55)); LR = A3(25, 8, 34 + 5 * u); LL = A3(25, 6, 34 - 5 * u)
        FR[0] += 3; FL[0] += 3; FR[2] = 4 * max(0, -u - .4); FL[2] = 4 * max(0, u - .4); swing = 9 * u; cape = 4 + 4 * abs(u); heat = 1.2
    elif anim == "lose":                                              # руку срубили: отшатнулся, схватился, выпрямился злее
        h = (.7, 1.0, 1.0, .85, .7, .4, .15, 0)[k]; e = .8 * (-1) ** k * h; lean = .07 - .42 * h; yaw = .35 * h + .05 * e; tilt = -.14 * h; nod = -.35 * h; z = -4 * h; FR[1] -= 13 * h; FL[1] += 6 * h; UL += A3(9, -8, 8) * h; LR += A3(8, 2, 10) * h; LL += A3(8, 6, 10) * h; UR += A3(9, -8, 8) * h; cape = -5 * h; heat = 1.4 * h
    elif anim == "whirl":                                             # раскручивает било над головой
        LL = A3(27, 4, 60); orbit = v3(23 * cos(a), 23 * sin(a), 70); lean = -.02; yaw = .15; turn = -.15; FL[1] -= 5; FR[1] += 5; UL += A3(6, -8, -12); BL = unit(v3(.9, .1, .3))
    elif anim in ("throw", "tug"):                                    # бросил; тянет назад, а цепь не идёт
        ball = False; q = .8 * (-1) ** k; u = (.6, 1.0, 1.0)[k] if anim == "throw" else 0
        LL = A3(10, 27, 40) if anim == "throw" else A3(9 + .4 * q, 27 + q, 38); lean = .20 * u if anim == "throw" else -.20 + .03 * q; yaw = .30 * u; turn = -yaw; FR[1] += 9; FL[1] -= 8; UL += A3(5, -8, 0); UR += A3(4, -6, 0); cape = 4 * u
        if anim == "tug": z = -2; heat = 1.1
    elif anim == "bash_off":                                              # бежит за щитом
        for P, ph in ((FR, 0), (FL, pi)): u = a + ph; P[1] = 15 * cos(u); P[2] = 9 * max(0, -sin(u))
        LR = A3(3, 26, 33); lean = .36; nod = -.22; z = 1.8 * cos(2 * a) - 2; UR = A3(30, -8, 44); UL = A3(30, -8, 44); BR, BL = unit(v3(-.35, .9, .25)), unit(v3(.35, .9, .25)); LL = A3(24, -4, 26); swing = -9 + 2 * c1; cape = 11 + 2 * s1; heat = 1.0
    elif anim == "spin":                                              # крутится, все четыре руки в стороны
        yaw = 2 * pi * k / n; UR, UL = A3(34, 6, 46), A3(34, 6, 46); BR, BL = v3(-.98, -.15, .08), v3(.98, -.15, .08); LR = A3(25, 6, 28); LL = A3(27, 4, 32); orbit = "out"; lean = .05; z = -2; heat = 1.0; cape = 9; FR[0] += 3; FL[0] += 3; LL = A3(26, 4, 34)
    elif anim == "disc":                                              # щит через грудь и вбок, как блюдце
        w = (.5, 1.0, 1.05, 0, 0, 0)[k]; h = (0, 0, 0, 1, 1.0, .5)[k]; LR = LR * (1 - min(1, w + h)) + A3(-12, 22, 34) * w + A3(29, 20, 36) * h; yaw = .55 * w - .5 * h; turn = -yaw; lean = .05 + .15 * h; shield = k < 3; FR[1] += 7 * h; UR += A3(5, -6 * h, 6 * w)
    elif anim == "fall":                                              # на колени, сабли гаснут, латы оседают
        u = ease(min(1.0, k / 5.0)); w = ease(max(0.0, (k - 5) / 4.0)); z = -11 * u - 5 * w; lean = .07 + .25 * u + .55 * w; nod = .3 * u + .3 * w; heat = .9 * (1 - w); FR[1] += 6 * u; FL[1] -= 9 * u
        UR = UR * (1 - u) + A3(24, 12, 24) * u - A3(0, 0, 13) * w; UL = UL * (1 - u) + A3(24, 12, 24) * u - A3(0, 0, 13) * w; BR, BL = unit(BR * (1 - u) + v3(-.7, -.7, -.12) * u), unit(BL * (1 - u) + v3(.7, -.7, -.12) * u); LR[2] -= 11 * u; LL[2] -= 11 * u; cape = 3 * u
    Ry = rz(-yaw); Rb = Ry @ ry(tilt) @ rx(lean); O = v3(0, 0, 27 + z); X = v3(1, 0, 0); burn = HOT if heat > .95 else EMBER
    at = lambda x, f, h: O + Rb @ v3(-x, -f, h); hand = lambda p: Ry @ v3(-p[0], -p[1], 0) + v3(0, 0, p[2] + z * .6)
    line = lambda p, r, c, part, **kw: m.tube(p, r if isinstance(r, (list, tuple)) else [r] * len(p), c, part, n=kw.pop("n", 9), **kw)
    band = lambda h, rx_, ry_, r, c, part, f0=0.0, w0=0.0, w1=2 * pi: line([at(rx_ * cos(w), f0 + ry_ * sin(w), h) for w in np.linspace(w0, w1, 25)], r, c, part, cap=w1 - w0 < 6, n=7)
    # ноги: сапоги, поножи с золотым ребром, наколенники
    for s, P, part in ((1, FR, LEG_R), (-1, FL, LEG_L)):
        hip = at(s * 7.0, 0, 0); f = Ry @ v3(-s * P[0], -P[1], 0) + v3(0, 0, P[2] + 5.5); kn, f = body.bend(hip, f, 14.5, 14.0, Ry @ v3(-s * .25, -1, .1))
        line([hip, hip * .5 + kn * .5, kn], [7.2, 6.8, 5.6], DARK, part, n=12); line([kn, kn * .6 + f * .4, f], [5.4, 6.4, 5.0], np.array([IRON, IRON, STEEL * .8]), part, n=12)
        line([kn + Ry @ v3(0, -5.2, 0), kn * .5 + f * .5 + Ry @ v3(0, -6.0, 0), f + Ry @ v3(0, -5.0, 1)], [.8, 1.2, .8], GOLD, GEAR, n=6); m.ball(kn + Ry @ v3(0, -2.6, .4), (4.8, 4.2, 4.8), STEEL, HAT, Ry, 10); m.ball(kn + Ry @ v3(0, -6.2, .4), (1.8, 1.3, 1.8), GOLD, GEAR, Ry, 7)
        m.ball(f + Ry @ v3(0, -3.6, -2.4), (5.4, 9.0, 3.6), DARK, part, Ry, 11); line([f + Ry @ v3(0, -9, -2.0), f + Ry @ v3(0, -13.5, -1.2)], [3.0, .6], STEEL, GEAR, n=7, flat=.7)
    # юбка из длинных пластин, между ними алое сукно
    for q in range(13):
        w = 2 * pi * q / 13 + pi / 2; c, s = cos(w), sin(w); ln = 15 + 2.0 * (q % 2); top = at(10.5 * c, 7.5 * s, 3.5); low = at(14.5 * c, 11.0 * s, 3.5 - ln) - Ry @ v3(0, 1, 0) * (-.25 * cape if s < 0 else 0); tang = Rb @ v3(s, -c, 0)
        line([top, top * .5 + low * .5 + Rb @ v3(-c, -s, 0) * 1.2, low], [3.6, 4.4, 3.4] if q % 2 == 0 else [3.2, 3.6, 2.2], np.array([IRON, IRON, STEEL * .8]) if q % 2 == 0 else np.array([WINE, CLOTH, CLOTH]), HAT if q % 2 == 0 else SASH, side=tang, n=9, flat=.32)
        if q % 2 == 0: line([low + tang * 3.0, low + tang * -3.0], [.9, .9], GOLD, GEAR, n=6)
    # стан: пояс, кираса, ребро по груди, чешуйчатые пояса живота
    m.tube([at(0, 0, 0), at(0, .2, 6), at(0, .8, 14), at(0, 1.2, 24), at(0, 1.0, 32), at(0, .5, 37)], [10.4, 9.6, 11.4, 15.4, 15.6, 9.0], np.array([DARK, DARK, IRON, IRON, IRON, DARK]), TORSO, side=Rb @ X, n=26, flat=.70)
    for i, h in enumerate((5.5, 9.0, 12.5)): band(h, 10.6 + .7 * i, 7.8 + .6 * i, 1.7, STEEL * .8 if i % 2 else IRON, HAT, .5)
    band(2.4, 11.4, 8.4, 2.4, CLOTH, SASH); band(2.4, 11.8, 8.8, .8, GOLD, GEAR); m.ball(at(0, 9.4, 2.4), (4.2, 1.8, 3.6), GOLD, GEAR, Rb, 11); m.ball(at(0, 10.8, 2.4), (1.7, 1.2, 1.7), CLOTH, GEAR, Rb, 8)
    for s in (1, -1):                                                 # грудные пластины с золотой каймой, щели тлеют
        m.ball(at(s * 6.6, 7.0, 25.5), (7.4, 4.8, 7.6), STEEL * .82, HAT, Rb @ rz(s * .35), 13); line([at(s * .8, 11.6, 32), at(s * 1.0, 12.4, 25), at(s * 5.2, 11.6, 18.2), at(s * 11.5, 7.8, 19.6)], [.9, 1.2, 1.2, .8], GOLD, GEAR, n=7)
        for i in range(3): line([at(s * 13.0, 4.5 - 3.4 * i, 19 - 1.0 * i), at(s * 14.6, 3.6 - 3.4 * i, 23.0)], [.5, .8], OLD, GEAR, n=5)
    line([at(0, 11.4, 33), at(0, 12.6, 25), at(0, 10.6, 15)], [.5, .9, .4], KEEN, GEAR, n=6)
    # спина: пластины внахлёст и целый алый плащ от плеч
    for q in range(3): m.ball(at(0, -8.2 + .5 * q, 31 - 7.5 * q), (11.5 - 1.5 * q, 3.2, 5.6), (STEEL * .75, IRON, STEEL * .65)[q], HAT, Rb, 13)
    band(35, 12.8, 9.4, 1.5, GOLD, GEAR)
    for q in range(7):
        o = q - 3; p0 = at(o * 3.7, -9.6 + .35 * abs(o), 34.5); p1 = at(o * 4.4, -13.5 - .5 * cape, 18); p2 = Ry @ v3(-o * 5.6, 14 + 1.7 * cape - .9 * abs(o) + 1.2 * sin(a + q * 1.4), 5 + 1.3 * (q % 2) + z)
        line([p0, p1, p1 * .4 + p2 * .6, p2], [2.5, 3.6, 4.2, 2.4], np.array([WINE, CLOTH, CLOTH, WINE]) if q % 2 else np.array([WINE, WINE, CLOTH, WINE]), SASH if q % 2 else HAIRS, side=Rb @ X, n=9, flat=.3)
    # голова: шлем с забралом, гребень из шипов, кольчуга на шею
    hc = at(0, 2.2, 45.5); Rk = Rb @ rz(turn) @ rx(nod); hp = lambda x, f, h: hc + Rk @ v3(-x, -f, h)
    line([at(0, .5, 34), hp(0, -.5, -4)], [8.6, 7.4], DARK, HAIRS, n=16)
    for i in range(3): line([hp((8.2 + .9 * i) * cos(w), (7.6 + .9 * i) * sin(w) - .6, -3.4 - 2.4 * i) for w in np.linspace(0, 2 * pi, 21)], [1.5] * 21, STEEL * (.75 if i % 2 else .95), HAIRS if i % 2 else HAT, cap=False, n=6)
    m.ball(hp(0, -.4, 2.6), (8.4, 9.2, 8.8), IRON, HEAD, Rk, 16)
    m.ball(hp(0, 5.4, .6), (6.4, 4.4, 6.6), DARK, HAIRS, Rk, 12)
    for s in (1, -1):
        line([hp(s * .2, 10.0, 2.6), hp(s * 3.4, 9.3, 3.4), hp(s * 6.2, 7.2, 4.8)], [1.3, 1.9, .7], burn, GLOW, n=7)      # щель для глаз: сюда и бить
        for i in range(3): line([hp(s * 1.8, 9.8 - .3 * i, -.6 - 1.9 * i), hp(s * 4.4, 8.2 - .3 * i, -.2 - 1.9 * i)], [.5, .5], DARK, GEAR, n=5)
        line([hp(s * .4, 10.2, 5.4), hp(s * 4.4, 9.2, 6.4), hp(s * 7.6, 5.6, 8.0), hp(s * 9.0, -1, 7.8)], [1.3, 1.9, 1.6, .6], GOLD, GEAR, n=8)      # брови
        line([hp(s * 7.0, 6.0, 4.0), hp(s * 7.2, 6.6, -1.5), hp(s * 4.0, 9.0, -7.0)], [2.0, 2.4, 1.2], STEEL, HAT, n=8, flat=.6)      # нащёчники
        line([hp(s * 7.6, -1, 6.4), hp(s * 14.5, -1.5, 9.0), hp(s * 18.0, 1.0, 16.0), hp(s * 15.6, 3.5, 23.5)], [3.2, 2.9, 1.9, .2], np.array([DARK, OLD, GOLD, KEEN]), HAT, n=10)      # рога
    line([hp(0, 10.8, 7.0), hp(0, 11.4, 1.0), hp(0, 10.0, -5.6)], [1.4, 1.5, .5], STEEL, GEAR, n=7)
    for q in range(6): w = -.55 + .42 * q; b0 = hp(0, 8.4 * cos(w + .6) * .9, 2.6 + 8.6 * sin(w + .6) if q < 3 else 2.6 + 8.6 * sin(min(1.57, w + .6))); 
    for q in range(7):                                                # гребень: алый конский волос, назад и вниз
        w = 1.05 + .32 * q; b0 = hp(0, 9.0 * cos(w), 2.6 + 8.8 * sin(w)); d = Rk @ v3(0, -cos(w) * .8 + .55, sin(w)); line([b0, b0 + d * 5.0, b0 + d * 8.0 + Rk @ v3(.5 * s1, 3.5 + .3 * cape, -1.5 - .6 * q)], [2.4, 2.2, .3], np.array([WINE, CLOTH, CLOTH]), HAIRS if q % 2 else SASH, n=8, flat=.6)
    # руки: верхняя пара из плеч, нижняя из-под рёбер
    def limb(s, top, P, part, l1, l2, r, pole):
        h = hand([s * P[0], P[1], P[2]]); el, h = body.bend(top, h, l1, l2, Ry @ pole); ax = unit(h - el)
        line([top, top * .5 + el * .5, el], [r * 1.05, r, r * .85], DARK, part, n=11); line([el, el * .55 + h * .45, h], [r * .85, r * 1.1, r * .8], np.array([IRON, IRON, STEEL * .8]), part, n=11)
        m.ball(el, (r * 1.15,) * 3, STEEL, HAT, n=9); spike = unit(el - (top + h) * .5); line([el, el + spike * r * 2.3], [r * .6, .15], GOLD, GEAR, n=7)
        u1 = unit(np.cross(ax, v3(.3, .2, 1))); u2 = np.cross(ax, u1)
        for q, w0 in ((.45, 1.18), (.86, .98)): p = el * (1 - q) + h * q; line([p + (u1 * cos(w) + u2 * sin(w)) * r * w0 for w in np.linspace(0, 2 * pi, 13)], [.8] * 13, GOLD, GEAR, cap=False, n=6)
        m.ball(h, (r * .95,) * 3, DARK, part, n=9); return el, h, ax
    def pauldron(s, c, r):
        for i in range(3): m.ball(c + Rb @ v3(-s * 1.7 * i, 0, -2.3 * i), (r - .5 * i, r * .95 - .4 * i, r * .62), (STEEL * .85, IRON, STEEL * .7)[i], HAT if i % 2 == 0 else SASH, Rb @ ry(s * (.35 + .15 * i)), 13)
        line([c + Rb @ (ry(s * .65) @ v3(cos(w) * (r - .6), sin(w) * r * .95, -4.6 - .0)) + Rb @ v3(-s * 3.0, 0, 0) for w in np.linspace(0, 2 * pi, 17)], [.8] * 17, GOLD, GEAR, cap=False, n=6)
        line([c + Rb @ v3(0, 0, r * .4), c + Rb @ v3(-s * 3.5, 0, r * .4 + 5.0), c + Rb @ v3(-s * 5.0, 0, r * .4 + 10.5)], [2.2, 1.5, .15], np.array([OLD, GOLD, KEEN]), GEAR, n=8)
    # щит в правой нижней: круглый, с шипом и кольцами
    def stump(s, p, r):                                               # рука срублена: рваная кольчуга, кромка, внутри темно и чуть тлеет
        e = p + Rb @ v3(-s * r * 1.7, 0, -r * .7); line([p, e], [r * 1.05, r * .95], DARK, HAIRS, n=11); ax = unit(e - p); u1 = unit(np.cross(ax, v3(.2, 1, .1))); u2 = np.cross(ax, u1)
        line([e + (u1 * cos(w) + u2 * sin(w)) * r * .9 for w in np.linspace(0, 2 * pi, 13)], [.9] * 13, STEEL, GEAR, cap=False, n=6); m.ball(e, (r * .72,) * 3, EMBER, GLOW, n=8)
        for q in range(5): w = 2 * pi * q / 5; b0 = e + (u1 * cos(w) + u2 * sin(w)) * r * .9; line([b0, b0 + ax * r * (.6 + .5 * (q % 2))], [r * .3, .1], STEEL * .8, GEAR, n=5)
    if arms < 2: stump(1, at(12.5, 1, 20), 3.9)
    else: el, h, ax = limb(1, at(12.5, 1, 20), LR, ARM_R, 12.5, 13.0, 3.9, v3(-.9, .5, -.5))
    if arms > 1: face = unit(Ry @ v3(-.30, -1, .10)); side = unit(np.cross(face, v3(0, 0, 1))); up = np.cross(side, face); Rs = np.stack([side, up, face], 1); c = h + face * 3.6
    if arms > 1 and hang is not None:                                  # щит подкинут: висит плашмя перед грудью
        c = O + Ry @ v3(-hang[0], -hang[1], 0); c[2] = hang[2]; w = a * 2; face = unit(Ry @ v3(.35 * sin(w), -.55, .8)); side = unit(np.cross(face, v3(0, 0, 1))); up = np.cross(side, face); Rs = np.stack([side, up, face], 1)
    if shield:
     m.ball(c, (13.4, 13.4, 2.8), IRON, HAT, Rs, 16); ring = lambda r, w_, col, f, part=GEAR: line([c + face * f + (side * cos(w) + up * sin(w)) * r for w in np.linspace(0, 2 * pi, 29)], [w_] * 29, col, part, cap=False, n=7)
     ring(13.0, 1.5, GOLD, .4); ring(8.2, .9, OLD, 2.4); ring(10.6, .5, KEEN, 1.8)
     for q in range(8): w = 2 * pi * q / 8; m.ball(c + face * 2.0 + (side * cos(w) + up * sin(w)) * 10.6, (1.2, 1.2, 1.2), KEEN, GEAR, n=6)
     m.ball(c + face * 2.8, (4.2, 4.2, 2.8), STEEL, HAT, Rs, 11); line([c + face * 4.5, c + face * 12.5], [2.0, .15], KEEN, GEAR, n=8)
    # цепь с билом в левой нижней
    el, h, ax = limb(-1, at(-12.5, 1, 20), LL, ARM_L, 12.5, 13.0, 3.9, v3(.9, .5, -.5)); m.grip = h
    if wrap:                                                          # кулак в цепи
        for q in range(4): line([h + ax * (1.8 * q - 3.0) + (unit(np.cross(ax, v3(0, .3, 1))) * cos(w) + np.cross(ax, unit(np.cross(ax, v3(0, .3, 1)))) * sin(w)) * 5.0 for w in np.linspace(0, 2 * pi, 11)], [1.3] * 11, STEEL if q % 2 else KEEN, GEAR, cap=False, n=6)
        line([h, h + v3(-2, 2, -9), h + v3(0, 3, -15)], [1.2, 1.2, 1.0], STEEL, GEAR, n=6)
    if ball:
     end = v3(h[0] + 3.5 + swing * .7, h[1] - 5 - swing, 5.6); low = 1.0
     if orbit is not None: end = h + Ry @ v3(26, -3, -1) if isinstance(orbit, str) else orbit; low = .12
     sag = [h, h * .72 + end * .28 + v3(0, 0, -4.5) * low, h * .35 + end * .65 + v3(0, 0, -5.0) * low, end + v3(0, 0, 3) * low]; P = np.array([mix(mix(sag[0], sag[1], u) * (1 - u) + mix(sag[1], sag[2], u) * u, mix(sag[1], sag[2], u) * (1 - u) + mix(sag[2], sag[3], u) * u, u) for u in np.linspace(0, 1, 11)])
     for q in range(10):
         d = unit(P[q + 1] - P[q]); s_ = unit(np.cross(d, v3(1, .2, 0) if q % 2 else v3(0, 1, .3))); mid = (P[q] + P[q + 1]) * .5; ln = np.linalg.norm(P[q + 1] - P[q]) * .72; line([mid + d * ln * cos(w) + s_ * 1.5 * sin(w) for w in np.linspace(0, 2 * pi, 11)], [.72] * 11, STEEL if q % 2 else IRON, GEAR, cap=False, n=6)
     m.ball(end, (5.4,) * 3, IRON, HAT, n=12); m.ball(end, (5.7, 5.7, 1.2), GOLD, GEAR, n=11)
     for q in range(12): w = q * 2.4; zz = 1 - 2 * (q + .5) / 12; d = v3(cos(w) * (1 - zz * zz) ** .5, sin(w) * (1 - zz * zz) ** .5, zz); line([end + d * 4.6, end + d * 9.2], [1.6, .12], KEEN, GEAR, n=6)
    # верхние руки, стальные сабли
    for s, P, part, D in ((1, UR, ARM_R, BR), (-1, UL, ARM_L, BL)):
        top = at(s * 16.0, 0, 33); m.sh = getattr(m, 'sh', {}); m.sh[s] = top + Rb @ v3(0, 0, 9)
        if arms < (4 if s > 0 else 3): pauldron(s, top + Rb @ v3(-s * .5, 0, 2.6), 8.0); stump(s, top + Rb @ v3(-s * 2.5, 0, -4.0), 4.7); continue
        el, h, ax = limb(s, top, P, part, 15.0, 15.5, 4.7, v3(-s * .9, .55, -.35)); pauldron(s, top + Rb @ v3(-s * .5, 0, 2.6), 8.6)
        d = unit(Ry @ D); side = unit(np.cross(d, v3(0, -1, .2))); cv = lambda u, o=0.0: h + d * u + side * s * (5.0 * (u / 38) ** 2 - 1.5 * u / 38 + o)
        line([h - d * 6.5, h + d * 2.0], [1.7, 1.7], OLD, GEAR, n=7); m.ball(h - d * 7.0, (2.2,) * 3, GOLD, GEAR, n=7); line([h + d * 3.0 - side * 6.0, h + d * 3.0 + side * 6.0], [1.5, 1.5], GOLD, GEAR, n=7)
        m.tube([cv(3), cv(14), cv(26), cv(36), cv(44, 1.4)], [2.6, 3.0, 3.8, 3.6, .3], np.array([STEEL, STEEL * 1.1, STEEL * 1.15, KEEN, KEEN]), GEAR, side=side, n=9, flat=.30)      # широкая стальная сабля
        m.tube([cv(4, 2.0), cv(15, 2.3), cv(27, 3.0), cv(37, 2.6)], [.9, 1.1, 1.2, .4], KEEN, GEAR, side=side, n=6, flat=.6); m.tube([cv(4, -1.9), cv(15, -2.2), cv(27, -2.8), cv(33, -2.8)], [1.0, 1.1, 1.0, .4], DARK, GEAR, side=side, n=6, flat=.7)
        if s > 0 or arms == 3: m.tip = cv(40)
    m.eyes = hp(0, 10.5, 3.0); m.crown = hp(0, 1, 14)
    return m

def severed(kind, k, n):
    """срубленная рука: летит кувырком, последний кадр лежит"""
    m = Mesh(); rest = k == n - 1; R_ = rz(k * 1.1) @ rx(0 if rest else k * .9); up = v3(0, 0, 4.5 if rest else 14); P = lambda x, y, zz: up + R_ @ v3(x, y, zz)
    line = lambda p, r, c, part, **kw: m.tube(p, r if isinstance(r, list) else [r] * len(p), c, part, n=kw.pop("n", 9), **kw)
    line([P(-22, 2, 0), P(-12, 0, 0), P(-4, -2, 0)], [4.6, 5.0, 4.2], np.array([DARK, IRON, IRON]), HAT, n=11); line([P(-4, -2, 0), P(6, 1, 0)], [4.4, 3.8], np.array([IRON, STEEL * .8]), HAT, n=11); m.ball(P(-4, -2, 0), (5.2,) * 3, STEEL, HAT, n=9); m.ball(P(-23, 2, 0), (3.6,) * 3, DARK, HAIRS, n=8); m.ball(P(8, 1.4, 0), (4.4,) * 3, DARK, HAIRS, n=9)
    for x in (0, 4): line([P(x, 0 + 4.8 * cos(w), 4.8 * sin(w)) for w in np.linspace(0, 2 * pi, 13)], [.9] * 13, GOLD, GEAR, cap=False, n=6)
    if kind == "armr":
        line([P(9, -5, 0), P(9, 8, 0)], [1.5, 1.5], GOLD, GEAR, n=7); m.tube([P(10, 1, 0), P(22, 0, 0), P(36, 2, 0), P(48, 7, 0)], [2.6, 3.2, 3.8, .3], np.array([STEEL, STEEL, KEEN, KEEN]), GEAR, side=R_ @ v3(0, 1, 0), n=9, flat=.3)
    else:
        Rs = R_; m.ball(P(11, 1, 3), (13.4, 13.4, 2.8), IRON, HAT, Rs, 16)
        for r, w_, col in ((13.0, 1.6, GOLD), (8.2, .9, OLD)): line([P(11 + r * cos(w), 1 + r * sin(w), 4.5) for w in np.linspace(0, 2 * pi, 25)], [w_] * 25, col, GEAR, cap=False, n=7)
        m.ball(P(11, 1, 6), (4.2, 4.2, 2.6), STEEL, HAT, Rs, 10)
    m.grip = m.eyes = m.tip = P(0, 0, 0); m.sh = {1: m.grip, -1: m.grip}; return m

KNIGHT = {"idle": 8, "walk": 10, "roar": 12, "cutr": 8, "cutl": 8, "stabr": 8, "chopr": 10, "jabr": 8, "punch": 8, "kick": 8, "tossr": 10, "whirl": 8, "throw": 3, "tug": 4, "buck": 11, "walko": 10, "cutlo": 8, "kicko": 8,
    "lose_3": 8, "idle_3": 8, "walk_3": 10, "cutl_3": 8, "stabl_3": 8, "chopl_3": 10, "jabl_3": 8, "punch_3": 8, "kick_3": 8, "tossl_3": 10, "whirl_3": 8, "throw_3": 3, "tug_3": 4, "buck_3": 11, "walko_3": 10, "kicko_3": 8,
    "lose_2": 8, "idle_2": 8, "walk_2": 10, "punch_2": 8, "kick_2": 8, "fist_2": 8, "head_2": 8, "spin_2": 8, "disc_2": 6, "whirl_2": 8, "throw_2": 3, "tug_2": 4, "walko_2": 10, "kicko_2": 8, "fisto_2": 8,
    "lose_1": 8, "idle_1": 8, "walk_1": 10, "kick_1": 8, "fist_1": 8, "head_1": 8, "spin_1": 8, "whirl_1": 8, "throw_1": 3, "tug_1": 4, "buck_1": 11, "fall_1": 10, "bola": 6, "plate": 8, "armr": 8, "arms": 8}
