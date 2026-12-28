# Зверь за железной дверью (в сюжете это заколдованный отец вора). Огромный, сгорбленный, ходит на кулаках: костяная морда,
# пепельная грива, хребет в костяных шипах, под шкурой алые трещины чар Нигоры. На руках кандалы, одна цепь оборвана и волочится.
# Человека выдают две вещи: левый глаз живой, как у вора, и бирюзовая тряпица на правом запястье. Никакой архитектуры (решение автора).
# Сетка и свет те же, что у остальных чудищ (mobs.py). Вперёд = -Y, вправо от зверя = -X.
import numpy as np
from math import sin, cos, pi
import body
from body import Mesh, rgb, unit, v3, rx, ry, rz, INK, HEAD, HAIRS, TORSO, SASH, ARM_R, ARM_L, LEG_R, LEG_L
from beasts import tone, ease, mix, keys, HAT, GEAR, GLOW
HIDE, DARK, ASH, SOOT, PALE = map(rgb, ("4a3944", "2a2030", "9a8f96", "1c1622", "c9c0c2"))      # шкура, шерсть, седая грива
BONE, OLD, GUM, TONGUE = map(rgb, ("efe2c4", "b39b78", "4a1420", "b8404c"))
HORN = rgb("5a4c50")
IRON, STEEL, RUST = map(rgb, ("59606e", "98a2b0", "7a4a36"))
CLOTH, STRIPE, TEAL, TEALD = map(rgb, ("6a4a34", "a87c4a", "2f9f96", "1b625e"))
RED, CORE = v3(1, .1733, .2511), v3(1, .6733, .5844)                  # алые чары: горят и в темноте (light.gdshader)
EYE = rgb("7ff0dc")

def captive(anim, t, k, n):
    a = 2 * pi * k / max(1, n); s1 = sin(a); m = Mesh()
    # поза: грудь (вперёд, вверх), таз, голова (вперёд, вверх от груди), наклон морды, поворот, пасть; кулаки и ступни (вбок, вперёд, вверх); жар чар; цепь
    ch, hp_ = np.array([9.0, 46 + 1.0 * s1]), np.array([-15.0, 28 + .5 * s1]); hd = np.array([22.0, 6 + 1.1 * s1]); nod, turn, jaw, roll = -.04, 0.0, .34 + .06 * s1, 0.0
    R, L = np.array([24.0, 25.0, 0.0]), np.array([23.0, 19.0, 0.0]); FR, FL = np.array([12.0, -12.0, 0.0]), np.array([12.0, -17.0, 0.0]); heat = .55 + .25 * s1; open_ = 0.0; mane = .06 * s1; yaw = 0.0
    if anim == "walk":                                                # тяжёлая поступь на кулаках
        ch = np.array([10.0, 44 + 1.6 * sin(2 * a)]); hp_[1] = 27 + 1.2 * sin(2 * a + 1); hd[1] = 1 + 1.5 * sin(2 * a - .6); roll = .07 * sin(a); turn = -.10 * sin(a)
        for P, ph, r in ((R, 0, 13), (L, pi, 13), (FR, pi * .9, 10), (FL, -pi * .1, 10)): u = a + ph; P[1] += r * cos(u) - (2 if P is R else 0); P[2] = 7 * max(0, -sin(u))
        mane = .15 * sin(2 * a)
    elif anim == "roar":                                              # встал, раскинул руки, заревел в потолок
        u = float(keys(t, (0, 0), (.35, 1), (.8, 1), (1, .8))); q = .9 * (-1) ** k * u
        ch = np.array([mix(9, -2, u), mix(46, 58, u)]); hp_ = np.array([mix(-15, -10, u), mix(28, 31, u)]); hd = np.array([mix(21, 17, u), mix(3, 13, u)]); nod = mix(.1, -.55, u); jaw = mix(.2, 1.15, u); heat = mix(.55, 1.2, u)
        R = np.array([24 + 16 * u + q, 25 - 14 * u, 46 * u]); L = np.array([23 + 17 * u - q, 19 - 9 * u, 40 * u]); open_ = u; mane = .2 * u + .05 * q
    m.pose = None
    Ry = rz(-yaw); lean = np.arctan2(ch[0] - hp_[0], ch[1] - hp_[1]); C = Ry @ v3(0, -ch[0], ch[1]); H = Ry @ v3(0, -hp_[0], hp_[1]); Rb = Ry @ ry(roll) @ rx(float(lean) * .55)
    c = lambda x, f, h: C + Rb @ v3(-x, -f, h); world = lambda P: Ry @ v3(-P[0] if False else P[0], -P[1], P[2])
    line = lambda p, r, col, part, **kw: m.tube(p, r if isinstance(r, (list, tuple)) else [r] * len(p), col, part, n=kw.pop("n", 9), **kw)
    def spike(p0, d, ln, r, col=(OLD, BONE), curl=v3(0, 0, 0), part=GEAR, nn=8): d = unit(d); line([p0, p0 + d * ln * .4 + curl * .3, p0 + d * ln * .75 + curl * .7, p0 + d * ln + curl * 1.3], [r, r * .8, r * .45, .15], np.array([col[0], col[1], col[1], tone(col[1], .3)]), part, n=nn)
    def fur(p0, d, ln, r, col, part=HAIRS, drop=.35): d = unit(d); line([p0, p0 + d * ln * .5 + v3(0, 0, -ln * drop * .25), p0 + d * ln + v3(0, 0, -ln * drop)], [r, r * .75, .15], col, part, n=6, flat=.6)
    hot = lambda p, r: line(p, [max(.3, q * (.7 + .5 * min(1.2, heat))) for q in r], RED if heat < .95 else CORE, GLOW, n=6)
    # туловище: узкий таз, впалый живот, горб и огромная грудь
    mid = (C + H) * .5
    m.tube([H + Rb @ v3(0, 6, -2), H, mid + v3(0, 1, -1), C + Rb @ v3(0, 6, -3), C + Rb @ v3(0, -3, 0), C + Rb @ v3(0, -10, 1)], [8.0, 11.0, 11.5, 17.5, 18.5, 12.0], np.array([DARK, HIDE, HIDE, HIDE, HIDE, HIDE]), TORSO, side=Ry @ v3(1, 0, 0), n=26, flat=.92)
    m.ball(c(0, -8, 9), (17.0, 14.0, 11.0), DARK, HAIRS, Rb, 14)      # горб в шерсти
    for s in (1, -1): m.ball(c(s * 7.5, 11.5, -3.5), (8.6, 6.4, 8.6), tone(HIDE, .07), TORSO, Rb, 12)      # грудные мышцы
    # рёбра наружу, между ними алый жар
    for s in (1, -1):
        for q in range(4):
            y = -4.0 - 5.2 * q; r0 = 16.4 - 1.7 * q
            p = [mid * 0 + C + (H - C) * (.16 + .17 * q) + Rb @ v3(-s * r0 * sin(w), -r0 * .92 * cos(w), -1.0 * q - 3) for w in (.35, .8, 1.25, 1.7)]
            line(p, [.9, 1.7, 1.6, .7], BONE if q % 2 else OLD, GEAR, n=7)
            if q < 3: hot([x + Rb @ v3(0, 0, -2.6) - Rb @ v3(-s * .9, 0, 0) for x in p[:3]], (.7, 1.25, .5))
    hot([c(0, 15.2, 5), c(1.6, 17.0, 0), c(-1.2, 16.6, -5), c(1.0, 14.2, -11)], (.6, 1.5, 1.2, .4)); hot([c(1.6, 17.0, 0), c(6.5, 17.2, 2.5), c(10.5, 15.0, 1.5)], (1.1, .9, .3)); hot([c(-1.2, 16.6, -5), c(-6.0, 16.6, -6.5), c(-9.5, 14.0, -4.5)], (1.0, .8, .3))
    for q in range(26):                                                # мохнатый горб
        w = q * 2.4; rr = (q / 26) ** .5; d = Rb @ v3(cos(w) * rr, .55 + sin(w) * rr * .7, 1.05 - rr * .6); fur(c(0, -8, 9) + d * 11.5, d + v3(0, .7, -.2), 11 + q % 4, 4.2, (DARK, SOOT, HIDE, tone(ASH, -.4))[q % 4], HAIRS, .4)
    # хребет: костяные шипы вразнобой
    for q in range(8):
        u = q / 7; b0 = (C + Rb @ v3(0, 1 + 3 * u, 17.0 - 1.5 * u)) * (1 - u) + (H + Rb @ v3(0, 7, 8.5)) * u; big = (11, 16, 19, 15, 16, 11, 9, 6)[q]
        spike(b0, Rb @ v3((-1) ** q * .28, .75 + .3 * u, 1.0 - .5 * u), big, 3.6 - .22 * q, curl=v3(0, 2.6, -1.0))
    for s in (1, -1):
        for q in range(3): spike(c(s * (15 + 3.2 * q), -5 + 1.5 * q, 13.0 - 2.4 * q), Rb @ v3(-s * (.5 + .25 * q), .55, .9 - .25 * q), (12, 14, 9)[q], 2.9 - .4 * q, curl=v3(-s * 1.0, 1.6, .5))
    # шерсть по бокам и на животе
    for q in range(11):
        w = -1.35 + q * .27; p0 = mid + (H - mid) * (.1 * (q % 3)) + v3(-11.0 * sin(w), 1 - 4 * cos(w), -7.5); fur(p0, v3(-.35 * sin(w), -.1, -1), 8 + 3 * (q % 3), 2.7, DARK if q % 2 else tone(HIDE, -.15), SASH)
    # лохмотья человечьей одежды и верёвка на поясе
    line([H + Ry @ v3(12.0 * cos(w), 11.0 * sin(w), 1.5 + sin(3 * w)) for w in np.linspace(0, 2 * pi, 19)], 2.3, STRIPE, HAT, cap=False, n=7)
    for q in range(10):
        w = 2 * pi * q / 10 + .2; p0 = H + Ry @ v3(11.0 * cos(w), 10.0 * sin(w), 0); ln = 11 + 5 * ((q * 3) % 4) / 3 + s1
        m.tube([p0, p0 + v3(1.5 * cos(w), 1.6 * sin(w), -ln * .5), p0 + v3(2.5 * cos(w), 3.0 * sin(w) + sin(a + q), -ln)], [4.2, 4.4, 1.0 + (q % 2)], np.array([CLOTH, CLOTH if q % 3 else STRIPE, tone(CLOTH, -.25)]), SASH, side=v3(-sin(w), cos(w), 0), n=8, flat=.28)
    # ноги: короткие, пальцеходящие
    for s, P, part in ((1, FR, LEG_R), (-1, FL, LEG_L)):
        cc = HIDE if s > 0 else tone(HIDE, -.14); top = H + Ry @ v3(-s * 9, 0, -2); foot = Ry @ v3(-s * P[0], -P[1], 2.8 + P[2]); hock = foot + Ry @ v3(0, 7.0, 9.0); knee, hock = body.bend(top, hock, 14.5, 12.5, Ry @ v3(-s * .5, -1, .15))
        m.ball(top + v3(-s * 1.0, 0, -2), (8.2, 10.2, 10.0), tone(cc, .04), part, n=11); line([top, knee], [9.0, 6.8], cc, part, n=12); line([knee, hock, foot], [6.6, 4.4, 4.2], np.array([cc, DARK, DARK]), part, n=10)
        fur(knee + Ry @ v3(-s * 3, 3, 2), Ry @ v3(-s * .4, 1, -.4), 8, 3.2, DARK, part)
        m.ball(foot + Ry @ v3(0, -2.6, -.2), (6.0, 7.6, 3.3), DARK, part, n=10)
        for x in (-3.6, 0, 3.6): b0 = foot + Ry @ v3(x, -8.4 + abs(x) * .3, -.4); line([b0, b0 + Ry @ v3(x * .15, -4.0, .8), b0 + Ry @ v3(x * .25, -7.0, -2.0)], [1.9, 1.5, .2], np.array([OLD, BONE, BONE]), GEAR, n=7)
    # руки: плечи горой, предплечья толще бёдер, кулаки до пола
    for s, P, part in ((1, R, ARM_R), (-1, L, ARM_L)):
        cc = HIDE if s > 0 else tone(HIDE, -.12); top = c(s * 18.5, 1, 4); up = P[2]; hand = Ry @ v3(-s * P[0], -P[1], 6.5 + up); el, hand = body.bend(top, hand, 25.0, 26.0, Ry @ v3(-s * .85, .75, .1))
        m.ball(top + Rb @ v3(-s * 1.0, 0, 2.5), (12.0, 12.2, 13.0), tone(cc, .05), part, Rb, 13)
        line([top, top * .5 + el * .5, el], [10.5, 9.4, 7.4], cc, part, n=13); ax = unit(hand - el); line([el - ax * 1.5, el * .66 + hand * .34, el * .25 + hand * .75, hand], [7.0, 10.2, 7.6, 6.2], np.array([cc, tone(cc, .05), cc, DARK]), part, n=13)
        for q in range(5): u = .1 + q * .16; pp = el * (1 - u) + hand * u; out = unit(Ry @ v3(-s * .9, .8, .2) - ax * ax.dot(Ry @ v3(-s * .9, .8, .2))); fur(pp + out * 6.5, out * .8 - ax * .55, 10 - q, 3.4, DARK if q % 2 else SOOT, part, .2)      # грива на локтях
        for q in range(4): w = -.9 + .62 * q; fur(top + Rb @ v3(-s * 9.0 * cos(w), -9.5 * sin(w), 7), Rb @ v3(-s * 1.0, -.6 * sin(w), -.35), 11, 3.8, ASH if q % 3 == 1 else DARK, HAIRS, .5)
        spike(el + unit(el - (top + hand) * .5) * 5, unit(el - (top + hand) * .5) + v3(0, .2, .3), 10, 3.0)                       # костяной шип на локте
        side = unit(np.cross(ax, v3(0, 0, 1)) + v3(1e-3, 0, 0)); fr = unit(np.cross(side, ax)); fr = fr if fr.dot(Ry @ v3(0, -1, .3)) > 0 else -fr      # трещины по предплечью
        q0 = [el * (1 - u) + hand * u + fr * r + side * d for u, r, d in ((.10, 7.8, 0), (.30, 9.9, 2.4), (.48, 9.2, -1.6), (.62, 7.9, .8))]; hot(q0, (.5, 1.5, 1.4, .4)); hot([q0[1], q0[1] + side * 5 - fr * 1.2 + ax * 2], (1.0, .3)); hot([q0[2], q0[2] - side * 5 - fr * 1.6 + ax * 1.5], (1.0, .3))
        # кандалы
        cuff = el * .16 + hand * .84; line([cuff - ax * 2.6, cuff + ax * 2.6], [8.2, 8.0], IRON, GEAR, cap=False, n=16)
        for d in (-2.7, 2.7): line([cuff + ax * d + (side * cos(w) + fr * sin(w)) * 7.9 for w in np.linspace(0, 2 * pi, 17)], 1.1, STEEL, HAT, cap=False, n=6)
        # кулак: на полу костяшками, в замахе раскрыт
        flat = min(1.0, max(0.0, up / 10)) if anim != "roar" else max(open_, .0); d = unit(mix(Ry @ v3(0, -1, -.15), ax, flat)); cr = unit(np.cross(d, v3(0, 0, 1)) + v3(1e-3, 0, 0)); dn = np.cross(d, cr); dn = dn if dn[2] < 0 else -dn
        m.ball(hand + d * 2.0, (7.6, 7.6, 6.6), DARK, part, n=11)
        for q in (-1.5, -.5, .5, 1.5):
            b0 = hand + d * (6.0 - .5 * abs(q)) + cr * q * 4.0 * (1 + .25 * flat); ln = (13.5 - 1.4 * abs(q)); m.ball(b0, (2.7, 2.7, 2.7), tone(DARK, .08), part, n=7)
            line([b0, b0 + d * ln * .45 + cr * q * .9 - dn * 1.4, b0 + d * ln * .8 + cr * q * 1.0 + dn * .6, b0 + d * ln + dn * 4.0], [2.3, 2.1, 1.4, .15], np.array([OLD, BONE, BONE, v3(1, 1, .98)]), GEAR, n=8)
        th = hand - cr * s * 6.0 * (1 if cr[0] * -s < 0 else -1) + d * 1.5; line([th, th + d * 5 + dn * 1.0, th + d * 8.5 + dn * 4], [2.3, 1.7, .15], np.array([OLD, BONE, BONE]), GEAR, n=7)
        if s > 0:      # бирюзовая тряпица, как повязка у вора
            w0 = el * .34 + hand * .66
            for q in (-1.3, 1.0): line([w0 + ax * q + (side * cos(w) + fr * sin(w)) * 8.7 for w in np.linspace(0, 2 * pi, 15)], 1.5, TEAL if q < 0 else TEALD, HAT, cap=False, n=6)
            e0 = w0 + unit(Ry @ v3(-1, .4, 0)) * 8.6; m.tube([e0, e0 + v3(-4, 3 + s1, -4), e0 + v3(-6, 7 + 2 * s1, -11)], [2.0, 2.3, .6], np.array([TEAL, TEAL, TEALD]), HAT, n=7, flat=.35)
        else:         # оборванная цепь
            p0 = cuff + Ry @ v3(6.5, 4.5, -3); floor = 1.8; pts = [p0]; dirc = unit(Ry @ v3(.55, 1, 0) + v3(.12 * s1, 0, 0))
            for q in range(1, 12): pts.append(np.array([*(p0 + dirc * (1.6 * min(q, 3) + 3.7 * max(0, q - 3)) + v3(1.6 * sin(q * 1.1), 0, 0))[:2], max(floor, p0[2] - 4.0 * q)]))
            for q in range(len(pts) - 1):
                A_, B_ = pts[q], pts[q + 1]; x = unit(B_ - A_); o = unit(np.cross(x, v3(0, 0, 1) if q % 2 else v3(0, 1, .2)) + v3(1e-3, 0, 0)); cc_ = (A_ + B_) * .5
                line([cc_ + x * 2.9 * cos(w) + o * 1.9 * sin(w) for w in np.linspace(0, 2 * pi, 11)], .95, STEEL if q % 2 else IRON, GEAR if q % 2 else HAT, cap=False, n=5)
    # шея, грива, ошейник
    nb = c(0, 9, 7); hc = nb + Ry @ rz(-turn) @ v3(0, -float(hd[0]) + 6, float(hd[1])); Rk = Ry @ rz(-turn) @ ry(roll * -.6) @ rx(float(nod)); hp = lambda x, f, h: hc + Rk @ v3(-x, -f, h)
    line([c(0, 0, 6), nb, hp(0, -4, 0)], [14.0, 12.5, 9.5], DARK, SASH, n=16)
    for ring, (rr, ln, sh) in enumerate(((11.5, 13, .0), (13.5, 16, .5), (15.5, 17, .25))):
        for q in range(15):
            w = 2 * pi * (q + sh) / 15; low = -sin(w); b0 = mix(hc + Rk @ v3(0, 3, 0), c(0, 3, 7), .18 + .36 * ring) + Rb @ v3(rr * cos(w), 0, rr * .92 * sin(w)); dd = Rb @ v3(cos(w) * .75, .85 - .25 * ring + mane * cos(q * 2.0), sin(w) * .75)
            col = (ASH, DARK, tone(ASH, -.35), SOOT, PALE)[(q * 2 + ring * 3) % 5]; fur(b0, dd, ln * (1.0 + .22 * ((q * 5) % 3) / 2 + .25 * max(0, low)), 4.0, col, HAIRS, .25 + .25 * max(0, low))
    cq = nb * .45 + hc * .55 + Rk @ v3(0, 3, -1.5); line([cq + Rk @ v3(11.8 * cos(w), 1.5 * sin(w), 11.4 * sin(w)) for w in np.linspace(0, 2 * pi, 25)], 2.5, IRON, GEAR, cap=False, n=8); rg = cq + Rk @ v3(0, -2.2, -13.0)
    line([rg + v3(2.6 * cos(w), 0, 3.0 * sin(w) - 2) for w in np.linspace(0, 2 * pi, 11)], 1.0, STEEL, HAT, cap=False, n=6)
    # голова: тёмный череп, сверху костяная личина, слева она отколота
    m.ball(hp(0, 0, 1), (10.4, 11.0, 9.4), DARK, HEAD, Rk, 15)
    for s in (1, -1): m.ball(hp(s * 7.4, 3.0, -2.6), (4.8, 7.0, 5.6), HIDE, HEAD, Rk, 10)
    m.tube([hp(0, 5, -.4), hp(0, 13, -1.4), hp(0, 21, -2.6)], [8.4, 7.0, 5.6], np.array([HIDE, HIDE, DARK]), HEAD, side=Rk @ v3(1, 0, 0), n=16, flat=.78)
    m.tube([hp(.3, -3, 7.2), hp(.6, 5, 6.6), hp(.4, 13, 4.0), hp(.2, 22.6, 1.4)], [8.6, 8.0, 5.4, 3.6], np.array([OLD, BONE, BONE, BONE]), GEAR, side=Rk @ v3(1, 0, 0), n=16, flat=.42)      # костяная пластина
    m.ball(hp(7.4, 6.4, 2.2), (4.0, 5.6, 3.6), BONE, GEAR, Rk, 10); line([hp(9.0, 8, .5), hp(9.6, 2, -3), hp(8.6, -4, -4)], [2.4, 2.3, 1.2], OLD, GEAR, n=8)      # правая скула костяная
    line([hp(-1.0, 16, 4.4), hp(-2.6, 11, 6.2), hp(-1.6, 6, 8.6), hp(-3.6, 1, 10.0)], [.5, .9, .8, .3], INK, HAIRS, n=5); line([hp(3.4, 9, 7.0), hp(5.0, 4, 8.6), hp(4.2, 0, 10)], [.3, .7, .3], INK, HAIRS, n=5)      # трещины в кости
    for s in (1, -1): m.ball(hp(s * 2.0, 24.6, -.2), (1.5, 1.9, 1.4), INK, HAIRS, Rk, 7)
    # глаза: правый в глазнице горит алым, левый человечий
    m.ball(hp(6.2, 10.0, 3.0), (3.7, 3.2, 3.1), INK, HAIRS, Rk, 9); m.ball(hp(6.4, 11.6, 3.0), (2.4, 2.0, 2.0), RED, GLOW, Rk, 8); m.ball(hp(6.5, 13.0, 3.1), (1.1, .9, 1.1), CORE, GLOW, Rk, 6)
    m.ball(hp(-6.4, 9.0, 2.4), (3.2, 2.9, 2.5), SOOT, HAIRS, Rk, 9); m.ball(hp(-6.7, 10.6, 2.4), (2.2, 1.7, 1.5), PALE, GEAR, Rk, 8); m.ball(hp(-6.9, 12.0, 2.3), (1.25, .8, 1.3), rgb("2f8f86"), HAT, Rk, 7)
    line([hp(-2.6, 13.0, 5.0), hp(-6.0, 11.4, 5.6), hp(-10.0, 6.0, 4.2)], [1.4, 2.2, 1.2], DARK, HAIRS, n=8); line([hp(2.4, 14.0, 5.0), hp(6.6, 12.0, 7.0), hp(11.0, 5.5, 7.4)], [1.6, 2.4, 1.4], BONE, GEAR, n=8)
    # пасть
    Rj = Rk @ rx(jaw * .8); jp = lambda x, f, h: hp(0, 2.5, -5.2) + Rj @ v3(-x, -f, h)
    m.tube([jp(0, -2, -1), jp(0, 8, -2.6), jp(0, 18.0, -1.8)], [7.0, 6.4, 4.6], np.array([DARK, HIDE, DARK]), SASH, side=Rk @ v3(1, 0, 0), n=14, flat=.55)
    m.tube([hp(0, 6, -5.0), hp(0, 19, -6.4)], [6.2, 4.6], GUM, HAIRS, side=Rk @ v3(1, 0, 0), n=10, flat=.4); m.ball(hp(0, 5.0, -7 - 2 * jaw), (5.6, 5.0, 2.5 + 2.5 * jaw), RED if heat > .4 else GUM, GLOW if heat > .4 else GEAR, Rk, 9)
    if jaw > .15: m.tube([jp(0, 3, 1.4), jp(0, 11, 1.8 + 1.5 * jaw), jp(.8, 17.5, 1.2 + jaw)], [3.8, 3.5, 1.6], TONGUE, ARM_L, side=Rk @ v3(1, 0, 0), n=10, flat=.4)
    for s in (1, -1):
        for x, f, ln, r in ((2.0, 22.0, 5.0, 1.2), (4.4, 20.0, 10.5, 1.9), (5.8, 16.0, 6.0, 1.4), (6.4, 12.4, 6.8, 1.4), (7.0, 8.8, 4.8, 1.2)): b0 = hp(s * x, f, -4.0); line([b0, b0 + Rk @ v3(-s * .4, -.8, -ln * .55), b0 + Rk @ v3(-s * .1, .4, -ln)], [r, r * .8, .12], BONE, GEAR, n=6)
        for x, f, ln, r in ((1.6, 18.6, 4.0, 1.1), (3.6, 17.2, 8.5, 1.7), (5.2, 13.4, 5.0, 1.3), (5.8, 9.6, 5.4, 1.2)): b0 = jp(s * x, f, .4); line([b0, b0 + Rj @ v3(-s * 1.0, -.6, ln * .55), b0 + Rj @ v3(-s * .8, .3, ln)], [r, r * .8, .12], BONE, GEAR, n=6)
    # рога: правый целый, загнут назад и вперёд; левый обломан
    w0 = [hp(6.5, -2, 7.5), hp(15.0, -6, 15.5), hp(25.0, -5, 19.0), hp(32.0, 3.0, 17.0), hp(32.0, 13.0, 20.0), hp(27.0, 18.0, 28.0)]; line(w0, [5.8, 5.6, 4.8, 3.7, 2.3, .2], np.array([SOOT, HORN, HORN, tone(HORN, .25), OLD, BONE]), HAT, n=11)
    for q in range(8): u = .4 + q * .47; i = int(u); p = w0[i] * (1 - u % 1) + w0[i + 1] * (u % 1); d = unit(w0[i + 1] - w0[i]); o1 = unit(np.cross(d, v3(0, .3, 1))); o2 = np.cross(d, o1); r = 6.3 - .85 * u; line([p + (o1 * cos(w) + o2 * sin(w)) * r for w in np.linspace(0, 2 * pi, 11)], .75, SOOT, GEAR, cap=False, n=5)
    w1 = [hp(-6.5, -2, 7.5), hp(-14.0, -5.5, 14.5), hp(-20.0, -5.5, 17.5)]; line(w1, [5.8, 5.5, 4.9], np.array([SOOT, HORN, HORN]), HAT, n=11); bd = unit(w1[2] - w1[1]); b1 = unit(np.cross(bd, v3(0, .3, 1))); b2 = np.cross(bd, b1); m.ball(w1[2] + bd * 1.2, (3.6, 3.6, 3.6), BONE, GEAR, Rk, 8)
    for u in (.15, .55, .95): line([w1[1] * (1 - u) + w1[2] * u + (b1 * cos(w) + b2 * sin(w)) * (5.9 - .5 * u) for w in np.linspace(0, 2 * pi, 11)], .75, SOOT, GEAR, cap=False, n=5)
    for q in range(5): w = q * 1.26; spike(w1[2] + bd * .5 + (b1 * cos(w) + b2 * sin(w)) * 3.4, bd + (b1 * cos(w) + b2 * sin(w)) * .15, (5, 2.5, 6.5, 3, 4)[q], 1.9)
    spike(w1[2], Rk @ v3(1, .1, .9), 6.0, 3.4); spike(w1[2] + Rk @ v3(0, 1.8, -1.5), Rk @ v3(1, .3, .0), 4.5, 2.6)
    # уши рваные
    for s in (1, -1): e0 = hp(s * 9.5, -2, 3); m.tube([e0, e0 + Rk @ v3(-s * 5, 3, 1.5), e0 + Rk @ v3(-s * 10, 6 - 1.0 * s1, -.5)], [3.2, 2.8, .3], np.array([DARK, HIDE, HIDE]), HEAD, n=8, flat=.5)
    return m

CAPTIVE = {"idle": 8, "walk": 12, "roar": 10}
