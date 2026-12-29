# Четырёхрукий рыцарь, четвёртый слуга Нигоры: воронёные латы с золотом, внутри никого, только жар в щелях забрала.
# Верхними руками держит две горящие сабли, нижними щит и цепь с билом. Спина разбита: латы треснули, в проломе светится сердце — туда и бить.
# Никакой архитектуры (решение автора). Вперёд = -Y, вправо от него = -X.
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
    shield, ball = not anim.endswith("o"), True                       # «o» — щит улетел; цепь брошена — било рисует игра (knight.gd)
    if not shield: anim = anim[:-1]
    a = 2 * pi * k / max(1, n); s1, c1 = sin(a), cos(a); m = Mesh(); A3 = lambda *v: np.array(v, float); orbit = None
    if anim == "bola":                                                # било отдельно: игра водит его сама
        R_ = rz(a / 5) @ rx(a); m.ball(v3(0, 0, 9), (5.4,) * 3, IRON, HAT, n=12); m.tube([v3(0, 0, 9) + R_ @ v3(5.6 * cos(w), 5.6 * sin(w), 0) for w in np.linspace(0, 2 * pi, 21)], [1.0] * 21, GOLD, GEAR, cap=False, n=6)
        for q in range(12): w = q * 2.4; zz = 1 - 2 * (q + .5) / 12; d = R_ @ v3(cos(w) * (1 - zz * zz) ** .5, sin(w) * (1 - zz * zz) ** .5, zz); m.tube([v3(0, 0, 9) + d * 4.6, v3(0, 0, 9) + d * 9.2], [1.6, .12], KEEN, GEAR, n=6)
        m.grip = v3(0, 0, 9); return m
    if anim == "plate":                                               # щит в полёте, плашмя
        c = v3(0, 0, 14); up = unit(v3(.16 * cos(a), .16 * sin(a), 1)); side = unit(np.cross(up, v3(0, 1, 0))); fw = np.cross(up, side)
        m.ball(c, (13.4, 13.4, 2.8), IRON, HAT, np.stack([side, fw, up], 1), 16)
        for r, w_, col, f, part in ((13.0, 1.6, GOLD, .4, GEAR), (8.2, .9, OLD, 2.4, GEAR), (10.6, .8, HOT, 1.8, GLOW)): m.tube([c + up * f + (side * cos(w) + fw * sin(w)) * r for w in np.linspace(0, 2 * pi, 29)], [w_] * 29, col, part, cap=False, n=7)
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
    elif anim in ("cutr", "cutl", "tugcut"):                          # рубит наотмашь: замах кадры 0–3, удар на четвёртом
        q = -1 if anim == "cutl" else 1; w = (.35, .8, 1.0, 1.05, 0, 0, 0, 0)[k]; h = (0, 0, 0, 0, 1.0, 1.15, .7, .25)[k]; H, D = (UR, BR) if q > 0 else (UL, BL); rest, d0 = H.copy(), D.copy()
        u = min(1, h); H = rest * (1 - min(1, w + u)) + A3(33, -8, 68) * w + (A3(2, 33, 36) if k == 4 else A3(-10, 27, 25)) * u
        D = unit(d0 * (1 - min(1, w + u)) + v3(-q * .35, .75, .6) * w + (v3(q * .55, -.85, -.05) if k == 4 else v3(q * .95, -.25, -.25)) * u)
        if q > 0: UR, BR = H, D; UL += A3(3, -5 * u + 3 * w, 2 * w)
        else: UL, BL = H, D; UR += A3(3, -5 * u + 3 * w, 2 * w)
        yaw = q * (-.42 * w + .55 * h); turn = -yaw * .6; lean = .07 - .10 * w + .26 * h; (FL if q > 0 else FR)[1] += 8 * h; (FR if q > 0 else FL)[1] -= 6 * h; cape = 5 * h - 2 * w; heat = .7 + .5 * u
        if anim == "tugcut": ball = False; LL = A3(9, 27, 38); yaw *= .5
    elif anim == "cross":                                             # обе сабли над головой и в пол: кадры 0–4 замах, на пятом удар
        w = (.3, .7, 1.0, 1.05, 1.0, 0, 0, 0, 0, 0)[k]; h = (0, 0, 0, 0, 0, 1.0, 1.08, 1.0, .6, .2)[k]; u = min(1, w + h)
        for P in (UR, UL): P[:] = P * (1 - min(1, u)) + A3(9, -3, 72) * w + A3(8, 33, 17) * min(1, h)
        BR = unit(v3(-.55, -.3, .85) * (1 - min(1, u)) + v3(-.15, .8, .6) * w + v3(.12, -.95, -.25) * h); BL = unit(v3(.55, -.3, .85) * (1 - min(1, u)) + v3(.15, .8, .6) * w + v3(-.12, -.95, -.25) * h)
        lean = .07 - .20 * w + .48 * h; z = 2 * w - 6 * h; nod = -.15 * w + .1 * h; FR[1] += 10 * h; FL[1] -= 7 * h; heat = .7 + .7 * u; cape = 7 * h; LR += A3(5, -4, 3) * h; LL += A3(5, -4, 2) * h
    elif anim == "whirl":                                             # раскручивает било над головой
        LL = A3(27, 4, 60); orbit = v3(23 * cos(a), 23 * sin(a), 70); lean = -.02; yaw = .15; turn = -.15; FL[1] -= 5; FR[1] += 5; UL += A3(6, -8, -12); BL = unit(v3(.9, .1, .3))
    elif anim in ("throw", "tug"):                                    # бросил; тянет назад, а цепь не идёт
        ball = False; q = .8 * (-1) ** k; u = (.6, 1.0, 1.0)[k] if anim == "throw" else 0
        LL = A3(10, 27, 40) if anim == "throw" else A3(9 + .4 * q, 27 + q, 38); lean = .20 * u if anim == "throw" else -.20 + .03 * q; yaw = .30 * u; turn = -yaw; FR[1] += 9; FL[1] -= 8; UL += A3(5, -8, 0); UR += A3(4, -6, 0); cape = 4 * u
        if anim == "tug": z = -2; heat = 1.1
    elif anim == "bash":                                              # бежит за щитом
        for P, ph in ((FR, 0), (FL, pi)): u = a + ph; P[1] = 15 * cos(u); P[2] = 9 * max(0, -sin(u))
        LR = A3(3, 26, 33); lean = .36; nod = -.22; z = 1.8 * cos(2 * a) - 2; UR = A3(30, -8, 44); UL = A3(30, -8, 44); BR, BL = unit(v3(-.35, .9, .25)), unit(v3(.35, .9, .25)); LL = A3(24, -4, 26); swing = -9 + 2 * c1; cape = 11 + 2 * s1; heat = 1.0
    elif anim == "mill":                                              # крутится, все четыре руки в стороны
        yaw = 2 * pi * k / n; UR, UL = A3(34, 6, 46), A3(34, 6, 46); BR, BL = v3(-.98, -.15, .08), v3(.98, -.15, .08); LR = A3(25, 6, 28); LL = A3(27, 4, 32); orbit = "out"; lean = .05; z = -2; heat = 1.2; cape = 9; FR[0] += 3; FL[0] += 3
    elif anim == "disc":                                              # щит через грудь и вбок, как блюдце
        w = (.5, 1.0, 1.05, 0, 0, 0)[k]; h = (0, 0, 0, 1, 1.0, .5)[k]; LR = LR * (1 - min(1, w + h)) + A3(-12, 22, 34) * w + A3(29, 20, 36) * h; yaw = .55 * w - .5 * h; turn = -yaw; lean = .05 + .15 * h; shield = k < 3; FR[1] += 7 * h; UR += A3(5, -6 * h, 6 * w)
    elif anim == "fall":                                              # на колени, сабли гаснут, латы оседают
        u = ease(min(1.0, k / 5.0)); w = ease(max(0.0, (k - 5) / 4.0)); z = -11 * u - 5 * w; lean = .07 + .25 * u + .55 * w; nod = .3 * u + .3 * w; heat = .9 * (1 - w); FR[1] += 6 * u; FL[1] -= 9 * u
        UR = UR * (1 - u) + A3(24, 12, 24) * u - A3(0, 0, 13) * w; UL = UL * (1 - u) + A3(24, 12, 24) * u - A3(0, 0, 13) * w; BR, BL = unit(BR * (1 - u) + v3(-.7, -.7, -.12) * u), unit(BL * (1 - u) + v3(.7, -.7, -.12) * u); LR[2] -= 11 * u; LL[2] -= 11 * u; cape = 3 * u
    Ry = rz(-yaw); Rb = Ry @ rx(lean); O = v3(0, 0, 27 + z); X = v3(1, 0, 0); burn = HOT if heat > .95 else EMBER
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
    band(2.4, 11.4, 8.4, 2.4, CLOTH, SASH); band(2.4, 11.8, 8.8, .8, GOLD, GEAR); m.ball(at(0, 9.4, 2.4), (4.2, 1.8, 3.6), GOLD, GEAR, Rb, 11); m.ball(at(0, 10.8, 2.4), (1.7, 1.2, 1.7), burn, GLOW, Rb, 8)
    for s in (1, -1):                                                 # грудные пластины с золотой каймой, щели тлеют
        m.ball(at(s * 6.6, 7.0, 25.5), (7.4, 4.8, 7.6), STEEL * .82, HAT, Rb @ rz(s * .35), 13); line([at(s * .8, 11.6, 32), at(s * 1.0, 12.4, 25), at(s * 5.2, 11.6, 18.2), at(s * 11.5, 7.8, 19.6)], [.9, 1.2, 1.2, .8], GOLD, GEAR, n=7)
        for i in range(3): line([at(s * 13.0, 4.5 - 3.4 * i, 19 - 1.0 * i), at(s * 14.6, 3.6 - 3.4 * i, 23.0)], [.5, .8], burn, GLOW, n=5)
    line([at(0, 11.4, 33), at(0, 12.6, 25), at(0, 10.6, 15)], [.5, .9, .4], burn, GLOW, n=6)
    # спина: пролом в латах, края вывернуты, внутри сердце
    m.ball(at(0, -9.6, 25), (6.4, 3.0, 8.0), burn, GLOW, Rb, 12); m.ball(at(0, -11.4, 25), (3.4, 2.4, 4.6), HOT, GLOW, Rb, 10)
    for q in range(9):
        w = 2 * pi * q / 9 + .2; r = 1.0 + .16 * ((q * 5) % 3); b0 = at(6.2 * cos(w), -9.6, 25 + 8.0 * sin(w)); line([b0, b0 + Rb @ v3(-cos(w) * 1.5 * r, 2.6, sin(w) * 1.5 * r), b0 + Rb @ v3(-cos(w) * 4.6 * r, 5.4 * r, sin(w) * 4.6 * r)], [3.0, 2.2, .2], np.array([IRON, STEEL * .8, KEEN]), GEAR, side=Rb @ v3(-sin(w), 0, -cos(w)), n=7, flat=.4)
    for w, ln in ((.7, 9), (2.3, 10), (3.9, 8), (5.5, 9)): line([at(7.5 * cos(w), -9.4, 25 + 9 * sin(w)), at(10.5 * cos(w + .15), -8.4, 25 + (9 + ln * .5) * sin(w)), at(12.5 * cos(w), -6.0, 25 + (9 + ln * .8) * sin(w))], [.9, .7, .2], EMBER, GLOW, n=5)
    # обрывки плаща по бокам от пролома
    for s in (1, -1):
        for q in range(3):
            p0 = at(s * (8.5 + 3.4 * q), -7.5 + 1.2 * q, 34); p1 = at(s * (11 + 3.6 * q), -12 - .5 * cape, 18); p2 = Ry @ v3(-s * (11.5 + 4.4 * q), 13 + 1.6 * cape - 1.5 * q, 6 + 5 * q + z); line([p0, p1, p1 * .4 + p2 * .6, p2], [2.6, 4.2, 4.0, .4], np.array([WINE, CLOTH, CLOTH, WINE]), SASH if q % 2 else HAIRS, side=Rb @ X, n=9, flat=.3)
    # голова: шлем с забралом, гребень из шипов, кольчуга на шею
    hc = at(0, 2.2, 45.5); Rk = Rb @ rz(turn) @ rx(nod); hp = lambda x, f, h: hc + Rk @ v3(-x, -f, h)
    line([at(0, .5, 34), hp(0, -.5, -4)], [8.6, 7.4], DARK, HAIRS, n=16)
    for i in range(3): line([hp((8.2 + .9 * i) * cos(w), (7.6 + .9 * i) * sin(w) - .6, -3.4 - 2.4 * i) for w in np.linspace(0, 2 * pi, 21)], [1.5] * 21, STEEL * (.75 if i % 2 else .95), HAIRS if i % 2 else HAT, cap=False, n=6)
    m.ball(hp(0, -.4, 2.6), (8.4, 9.2, 8.8), IRON, HEAD, Rk, 16)
    m.ball(hp(0, 5.4, .6), (6.4, 4.4, 6.6), DARK, HAIRS, Rk, 12)
    for s in (1, -1):
        line([hp(s * 1.3, 9.6, 3.0), hp(s * 3.6, 9.0, 3.9), hp(s * 6.0, 7.2, 5.4)], [.8, 1.5, .4], HOT, GLOW, n=7)      # глаза-щели
        for i in range(3): line([hp(s * 1.8, 9.8 - .3 * i, -.6 - 1.9 * i), hp(s * 4.4, 8.2 - .3 * i, -.2 - 1.9 * i)], [.5, .5], burn, GLOW, n=5)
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
    el, h, ax = limb(1, at(12.5, 1, 20), LR, ARM_R, 12.5, 13.0, 3.9, v3(-.9, .5, -.5)); face = unit(Ry @ v3(-.30, -1, .10)); side = unit(np.cross(face, v3(0, 0, 1))); up = np.cross(side, face); Rs = np.stack([side, up, face], 1); c = h + face * 3.6
    if shield:
     m.ball(c, (13.4, 13.4, 2.8), IRON, HAT, Rs, 16); ring = lambda r, w_, col, f, part=GEAR: line([c + face * f + (side * cos(w) + up * sin(w)) * r for w in np.linspace(0, 2 * pi, 29)], [w_] * 29, col, part, cap=False, n=7)
     ring(13.0, 1.5, GOLD, .4); ring(8.2, .9, OLD, 2.4); ring(10.6, .5, burn, 1.8, GLOW)
     for q in range(8): w = 2 * pi * q / 8; m.ball(c + face * 2.0 + (side * cos(w) + up * sin(w)) * 10.6, (1.2, 1.2, 1.2), KEEN, GEAR, n=6)
     m.ball(c + face * 2.8, (4.2, 4.2, 2.8), STEEL, HAT, Rs, 11); line([c + face * 4.5, c + face * 12.5], [2.0, .15], KEEN, GEAR, n=8)
    # цепь с билом в левой нижней
    el, h, ax = limb(-1, at(-12.5, 1, 20), LL, ARM_L, 12.5, 13.0, 3.9, v3(.9, .5, -.5)); m.grip = h
    if ball:
     end = v3(h[0] + 3.5 + swing * .7, h[1] - 5 - swing, 5.6); low = 1.0
     if orbit is not None: end = h + Ry @ v3(26, -3, -1) if isinstance(orbit, str) else orbit; low = .12
     sag = [h, h * .72 + end * .28 + v3(0, 0, -4.5) * low, h * .35 + end * .65 + v3(0, 0, -5.0) * low, end + v3(0, 0, 3) * low]; P = np.array([mix(mix(sag[0], sag[1], u) * (1 - u) + mix(sag[1], sag[2], u) * u, mix(sag[1], sag[2], u) * (1 - u) + mix(sag[2], sag[3], u) * u, u) for u in np.linspace(0, 1, 11)])
     for q in range(10):
         d = unit(P[q + 1] - P[q]); s_ = unit(np.cross(d, v3(1, .2, 0) if q % 2 else v3(0, 1, .3))); mid = (P[q] + P[q + 1]) * .5; ln = np.linalg.norm(P[q + 1] - P[q]) * .72; line([mid + d * ln * cos(w) + s_ * 1.5 * sin(w) for w in np.linspace(0, 2 * pi, 11)], [.72] * 11, STEEL if q % 2 else IRON, GEAR, cap=False, n=6)
     m.ball(end, (5.4,) * 3, IRON, HAT, n=12); m.ball(end, (5.7, 5.7, 1.2), GOLD, GEAR, n=11)
     for q in range(12): w = q * 2.4; zz = 1 - 2 * (q + .5) / 12; d = v3(cos(w) * (1 - zz * zz) ** .5, sin(w) * (1 - zz * zz) ** .5, zz); line([end + d * 4.6, end + d * 9.2], [1.6, .12], KEEN, GEAR, n=6)
    # верхние руки, горящие сабли
    for s, P, part, D in ((1, UR, ARM_R, BR), (-1, UL, ARM_L, BL)):
        top = at(s * 16.0, 0, 33); el, h, ax = limb(s, top, P, part, 15.0, 15.5, 4.7, v3(-s * .9, .55, -.35)); pauldron(s, top + Rb @ v3(-s * .5, 0, 2.6), 8.6)
        d = unit(Ry @ D); side = unit(np.cross(d, v3(0, -1, .2))); cv = lambda u, o=0.0: h + d * u + side * s * (5.0 * (u / 38) ** 2 - 1.5 * u / 38 + o)
        line([h - d * 6.5, h + d * 2.0], [1.7, 1.7], OLD, GEAR, n=7); m.ball(h - d * 7.0, (2.2,) * 3, GOLD, GEAR, n=7); line([h + d * 3.0 - side * 6.0, h + d * 3.0 + side * 6.0], [1.5, 1.5], GOLD, GEAR, n=7)
        m.tube([cv(3), cv(14), cv(26), cv(35), cv(42, 1.0)], [2.3, 2.7, 3.3, 3.2, .3], np.array([OLD, EMBER, EMBER, HOT, HOT]), GLOW, side=side, n=9, flat=.32); m.tube([cv(4, -1.6), cv(15, -1.9), cv(27, -2.4), cv(35, -2.2)], [.7, .9, .9, .3], KEEN, GEAR, side=side, n=6, flat=.7)
        for q in range(6):                                            # языки пламени срываются с клинка
            u = 8 + 5.6 * q; ph = a * 2 + q * 1.9 + s; ln = 6.5 + 3.2 * sin(ph); b0 = cv(u, 2.4); line([b0, b0 + side * s * ln * .45 + v3(0, 0, 2.5), b0 + side * s * ln * .5 + d * 1.5 + v3(.8 * sin(ph), .8 * cos(ph), 3.5 + ln * .8)], [2.0, 1.4, .15], np.array([HOT, EMBER, EMBER]), GLOW, n=6, flat=.6)
    m.heart = at(0, -11.4, 25)
    return m

KNIGHT = {"idle": 10, "walk": 12, "roar": 12, "cutr": 8, "cutl": 8, "cross": 10, "whirl": 8, "throw": 3, "tug": 4, "tugcut": 8, "bash": 8, "mill": 8, "disc": 6, "walko": 12, "cutro": 8, "cutlo": 8, "crosso": 10, "fall": 10, "bola": 6, "plate": 8}
