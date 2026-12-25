# Жители нижних ярусов: летучая мышь, жук-каменщик, гуль, паук, аджина. Повадки у них в depths.gd.
# Архитектуры на чудищах нет (решение автора): только шкура, панцирь и тряпки.
import numpy as np
from math import sin, cos, pi
import body, moves
from body import Mesh, rgb, unit, v3, rx, ry, rz, INK, GOLD, HEAD, HAIRS, TORSO, SASH, ARM_R, ARM_L, LEG_R, LEG_L
GLOW, HAT, BEARD, GEAR = 15, 13, 14, 11

def tone(c, k):
    c = np.asarray(c, float); return c + (np.array([.13, .07, .21]) - c) * -k if k < 0 else c + (np.array([1, .94, .74]) - c) * k
def line(m, pts, r, c, part, **kw): m.tube(pts, r if isinstance(r, (list, tuple)) else [r] * len(pts), c, part, n=kw.pop("n", 9), **kw)


# ---------- летучая мышь ----------
def bat(anim, t, k, n):
    m = Mesh(); a = 2 * pi * k / n; fur, skin, rim = rgb("6a4a5c"), rgb("a8505a"), rgb("3c2838"); z = 30 + 1.8 * cos(a)
    dive = anim == "swoop"; flap = (.75 * sin(a) if not dive else .55 + .10 * sin(a)); lean = .15 if not dive else .75; Rb = rx(lean)
    at = lambda x, f, h: v3(0, 0, z) + Rb @ v3(-x, -f, h)
    m.ball(at(0, 0, 0), (4.6, 4.4, 5.6), fur, TORSO, Rb, 12); m.ball(at(0, 2.2, 1.6), (3.6, 3.0, 3.0), tone(fur, .22), TORSO, Rb, 10)
    hc = at(0, 1.8, 7.0); hp = lambda x, f, h: hc + rx(lean * .3) @ v3(-x, -f, h)
    m.ball(hc, (4.7, 4.4, 4.2), tone(fur, .06), HEAD, n=12)
    for s in (1, -1):
        m.tube([hp(s * 2.6, -.6, 2.4), hp(s * 4.4, -.6, 6.0), hp(s * 5.4, -.2, 10.2)], [2.2, 1.9, .3], np.array([fur, skin, fur]), HAT, n=8, flat=.55)
        m.ball(hp(s * 2.1, 3.9, .7), (1.5, 1.0, 1.4), rgb("ffd24a"), GLOW, n=8); m.ball(hp(s * 2.0, 4.8, .6), (.6, .5, .8), INK, GLOW, n=5)
        line(m, [hp(s * 1.1, 4.5, -1.6), hp(s * 1.1, 4.9, -3.6)], [.7, .15], rgb("fff6e0"), GEAR, n=5)
        # крыло: плечо, запястье и три пальца, между ними кожа
        part = ARM_R if s > 0 else ARM_L; sh = at(s * 3.6, .2, 3.4); up = flap
        wr = at(s * (12 + 2 * cos(up)), .8, 5.5 + 13 * up); tips = [at(s * (25 - 6 * abs(up)), -1.0, 3.5 + 21 * up), at(s * 20.5, -2.0, -4.0 + 13 * up), at(s * 12.5, -2.6, -7.5 + 6 * up), at(s * 3.0, -2.0, -6.0)]
        fan = [sh, wr] + tips
        for q in range(1, len(fan) - 1):
            p0, p1 = fan[q], fan[q + 1]; mid = (p0 + p1) * .5 * .80 + sh * .20; back = v3(0, .8, 0)
            m.grid(np.array([[sh, sh, sh + back, sh + back], [p0 * .5 + sh * .5, mid * .6 + sh * .4, mid * .6 + sh * .4 + back, p0 * .5 + sh * .5 + back], [p0, mid, mid + back, p0 + back]]), tone(skin, -.10 * (q % 2)), part)
            m.grid(np.array([[sh, sh, sh + back, sh + back], [mid * .6 + sh * .4, p1 * .5 + sh * .5, p1 * .5 + sh * .5 + back, mid * .6 + sh * .4 + back], [mid, p1, p1 + back, mid + back]]), tone(skin, -.10 * (q % 2) - .06), part)
        line(m, [sh, wr], [1.5, 1.1], rim, part)
        for q in tips[:3]: line(m, [wr, q], [.95, .4], rim, part, n=6)
        line(m, [wr, wr + v3(0, -1, 2.6)], [.9, .1], rgb("fff6e0"), GEAR, n=5)
        line(m, [at(s * 1.6, -.4, -4.6), at(s * 1.8, .4, -8.0 if not dive else -7)], [.9, .6], rim, LEG_R, n=6)
    return m


# ---------- жук-каменщик: панцирь спереди и сверху, брюхо мягкое ----------
SHELL, HORN, SOFT = rgb("2f8f86"), rgb("e0a848"), rgb("e8b890")
def beetle(anim, t, k, n):
    m = Mesh(); a = 2 * pi * k / max(1, n)
    curl = {"walk": 0.0, "curl": t, "roll": 1.0, "flip": 0.0}[anim]
    if curl >= .99:                                                  # шар: полосы панциря крутятся
        z = 14.0; R_ = rx(a); u = np.linspace(.02, pi - .02, 17); q = np.linspace(0, 2 * pi, 36, endpoint=False)
        P = np.array([[R_ @ (14.0 * v3(cos(w), sin(w) * sin(x), sin(w) * cos(x))) + v3(0, 0, z) for x in q] for w in u])
        C = np.array([[(tone(HORN, -.1) if j % 9 == 0 else tone(SHELL, .16 if j // 9 % 2 else -.10)) if 2 < i < 14 else tone(SHELL, -.3) for j in range(36)] for i in range(17)]); m.grid(P, C, TORSO)
        for j in range(4):
            x = j * pi / 2 + .4; line(m, [R_ @ v3(6 * s, 14.2 * sin(x), 14.2 * cos(x)) + v3(0, 0, z) for s in (-1, 0, 1)], [.5, 1.7, .5], HORN, GEAR, n=7)
        return m
    z = 9.5 + .6 * abs(sin(a)) * (anim == "walk") + 4 * curl; L = 13.0 * (1 - .3 * curl)
    at = lambda x, f, h: v3(-x, -f, z + h)
    q = np.linspace(0, 2 * pi, 32, endpoint=False); P, C = [], []     # надкрылья: купол с рёбрами
    for w in np.linspace(.04, pi / 2 + .25, 9):
        P.append([at(11.6 * sin(w) * cos(x), L * sin(w) * sin(x) - 1.5, 10.5 * cos(w) + .5) for x in q]); C.append([tone(SHELL, .18 if int((x / (2 * pi) * 32)) % 8 < 1 else (.06 if cos(x) > 0 else -.06)) if w < pi / 2 else HORN * .9 for x in q])
    m.grid(np.array(P), np.array(C), TORSO); line(m, [at(0, -L - .8, 1.5), at(0, -8, 9.3), at(0, 3, 10.9), at(0, 8, 8.6)], .7, tone(SHELL, -.5), SASH, n=6)
    for f, r in ((-7, 6.5), (-1.5, 7.4), (4, 6.6)):
        for s in (1, -1): m.ball(at(s * r, f, 7.2 - abs(f) * .12), (1.6, 1.6, .9), HORN, GEAR, n=7)
    m.ball(at(0, -1, -1.8), (9.8, L * .84, 4.6), SOFT, HAIRS, n=12)
    for f in (-6, -2, 2, 6): line(m, [at(s, f, -6.2 + abs(s) * .12) for s in (-7, 0, 7)], .55, tone(SOFT, -.35), SASH, n=5)
    hc = at(0, L + .5 - 5 * curl, -.2 - 3 * curl); m.ball(hc, (6.4, 5.0, 5.4), tone(SHELL, -.22), HEAD, n=12); m.ball(hc + v3(0, 1.5, 3.4), (7.4, 4.8, 3.4), tone(SHELL, .06), HAT, n=11)
    line(m, [hc + v3(0, -2, 3.5), hc + v3(0, -7.5, 7), hc + v3(0, -8.5, 12.5)], [2.4, 1.8, .3], HORN, HAT)
    for s in (1, -1):
        m.ball(hc + v3(-s * 3.8, -3.4, .4), (1.7, 1.4, 1.7), rgb("ffce5a"), GLOW, n=8); m.ball(hc + v3(-s * 3.7, -4.6, .3), (.7, .6, .9), INK, GLOW, n=6)
        line(m, [hc + v3(-s * 2.4, -4, -2.6), hc + v3(-s * 4.4, -7.6, -3.0), hc + v3(-s * 1.4, -9.6, -3.0)], [1.5, 1.3, .3], HORN, GEAR, n=7)
        for i, f in enumerate((7.5, 0, -7.5)):
            u = a + (i * 2.1 + (pi if s > 0 else 0)); wave = anim == "flip"; st = 3.2 * cos(u) if anim == "walk" else (3 * sin(a * 2 + i * 2 + s) if wave else 0); up = max(0, -sin(u)) * 3.0 if anim == "walk" else 0
            hip = at(s * 7.5, f * .8, -3.0); foot = at(s * 14.5 * (1 - .4 * curl), f * 1.25 + st, -z + 1 + up) if not wave else at(s * (12 + 2 * sin(a * 2 + i)), f * 1.2 + st, -12.5); knee = (hip + foot) * .5 + v3(-s * 2.5, 0, 4.5 if not wave else -3)
            line(m, [hip, knee, foot], [1.7, 1.4, .8], tone(SHELL, -.35), LEG_R if s > 0 else LEG_L, n=7)
    if anim == "flip":                                               # на спине: лапы в воздух, качается
        F = ry(pi + .16 * sin(a)); c = v3(0, 0, z)
        for i in range(len(m.v)): m.v[i] = (m.v[i] - c) @ F.T + v3(0, 0, 11.6); m.n[i] = m.n[i] @ F.T
    return m


# ---------- гуль: длиннорукий, в земле и тряпках ----------
FLESH, RAG = rgb("93a87c"), rgb("5c4a54")
def ghoul(anim, t, k, n):
    a = 2 * pi * k / max(1, n); import mobs
    if anim == "walk": p = mobs.gait("prowl", k, n); p.update(lean=.62, nod=-.30, hand_r=(8.6, 6.5 + 5 * sin(a), -14), hand_l=(-8.6, 6.5 - 5 * sin(a), -14))
    elif anim == "claw":
        w = min(1, t / .45); s = 0 if t < .45 else min(1, (t - .45) / .2); p = moves.base(); p.update(lean=.30 - .35 * w * (1 - s) + .55 * s, nod=-.15, hand_r=(11 - 12 * s, -2 + 16 * s, 8 - 16 * s), hand_l=(-11 + 12 * s, -2 + 16 * s, 8 - 16 * s), foot_r=(4, 5, 0, 0), foot_l=(-4, -4, 0, 0), pz=-1.5)
    elif anim == "rise": p = moves.base(); p.update(lean=.55 - .25 * t, nod=-.5 * t, hand_r=(9, 7 + 3 * t, 6 - 17 * t), hand_l=(-9, 7 + 3 * t, 6 - 17 * t), pz=-1)
    else: p = mobs.rest(k, n); p.update(lean=.42 + .04 * sin(a), nod=-.2, hand_r=(8.5, 7, -11 + sin(a)), hand_l=(-8.5, 7, -11 - sin(a)), pz=-1.5)
    m = Mesh(); pel, Rh, Rc, at = body.skeleton(p); dark = tone(FLESH, -.28); claw = rgb("f0e4c0")
    for part, s, foot in ((LEG_R, 1, p["foot_r"]), (LEG_L, -1, p["foot_l"])):
        hip = pel + Rh @ v3(-s * 3.4, 0, .4); ankle = Rh @ v3(-foot[0] * 1.15, 0, 0) + v3(0, -foot[1], foot[2] + 2.6); knee, ankle = body.bend(hip, ankle, 8.0, 8.0, Rh @ v3(-s * .6, -1, .1)); c = FLESH if s > 0 else tone(FLESH, -.1)
        m.tube([hip, hip * .5 + knee * .5, knee, ankle], [3.4, 3.2, 2.3, 1.7], c, part); m.tube([hip + v3(0, 0, 1.5), hip * .4 + knee * .6], [4.4, 4.6], RAG, SASH, n=10)
        line(m, [ankle + v3(0, 1.4, -1.2), ankle + v3(0, -4.6, -1.6)], [1.9, 1.7], c, part)
        for x in (-1.3, 0, 1.3): line(m, [ankle + v3(x, -5.4, -1.6), ankle + v3(x * 1.3, -7.8, -2.1)], [.7, .15], claw, GEAR, n=5)
    m.tube([at(0, 0, -1.5), at(0, -.4, 3), at(0, -1.6, 7.5), at(0, -1.8, 11), at(0, -.4, 13)], [5.2, 4.6, 7.2, 7.4, 3.6], FLESH, TORSO, side=Rc @ v3(1, 0, 0), n=18, flat=.78)
    for z in (4.6, 6.4, 8.2):
        for s in (1, -1): line(m, [at(s * 5.8, 1.0, z + .6), at(s * 3.6, 4.0, z), at(s * .8, 4.6, z - .6)], .55, dark, SASH, n=5)
    for i in range(5): m.ball(at(0, -6.6 + .25 * abs(i - 2), 2.5 + i * 2.4), (1.3, 1.5, 1.2), tone(FLESH, .22), TORSO, Rc, 7)
    m.tube([at(-6.6, .5, 11.8), at(0, 3.4, 8.8), at(6.4, 1.4, 5.0), at(5.6, -2.8, 1.0)], [2.0, 2.5, 2.4, 1.4], RAG, SASH, flat=.5); m.tube([at(0, 5.0, -.6), at(.8 + .6 * sin(a), 5.2, -7)], [2.8, 1.5], tone(RAG, -.12), SASH, flat=.35)
    for part, s, h in ((ARM_R, 1, p["hand_r"]), (ARM_L, -1, p["hand_l"])):
        sh, hand = at(s * 7.6, -.4, 10.4), at(h[0], h[1], 10 + h[2]); elbow, hand = body.bend(sh, hand, 11.5, 11.5, Rc @ v3(-s * .9, .9, .5)); c = FLESH if s > 0 else tone(FLESH, -.08)
        m.ball(sh, (3.0, 3.0, 2.8), c, part, Rc, 9); m.tube([sh, elbow, elbow * .35 + hand * .65, hand], [2.6, 1.9, 2.2, 1.9], c, part); m.ball(hand, (3.0, 2.8, 2.5), tone(c, -.08), part, n=9); u = unit(hand - elbow)
        for q in (-1.9, -.6, .7, 2.0): e = hand + u * 2.2 + Rc @ v3(q, 0, 0); line(m, [hand + Rc @ v3(q * .7, 0, 0), e, e + u * 3.4 + Rc @ v3(0, -1.6, -.6)], [1.0, .9, .1], np.array([c, claw, claw]), GEAR, n=6)
    neck = at(0, .6, 12); Rk = rx(p["nod"] + p["lean"] * .5); hc = neck + rx(p["lean"] * .8) @ v3(0, -2.6, 7.4); hp = lambda x, f, z: hc + Rk @ v3(-x, -f, z)
    line(m, [neck, hp(0, -2, -3)], 2.4, dark, TORSO); m.ball(hc, (6.6, 6.8, 6.4), FLESH, HEAD, Rk, 14); open_ = 2.6 if anim in ("claw", "rise") else 1.2
    m.ball(hp(0, 3.2, -4.4 - open_), (4.8, 4.2, 2.2), tone(FLESH, -.08), HEAD, Rk, 10); m.ball(hp(0, 5.0, -3.2 - open_ * .3), (4.2, 2.4, 1.0 + open_ * .7), rgb("3a1220"), HAIRS, Rk, 9)
    for q in (-2.7, -.9, .9, 2.7): line(m, [hp(q, 7.0, -2.6), hp(q, 7.2, -4.4)], [.75, .1], claw, GEAR, n=5); line(m, [hp(q * .9, 6.8, -4.0 - open_), hp(q * .9, 7.1, -2.6 - open_)], [.7, .1], claw, GEAR, n=5)
    for s in (1, -1):
        m.ball(hp(s * 2.9, 5.2, .9), (2.4, 1.6, 2.2), rgb("26301e"), HAIRS, Rk, 8); m.ball(hp(s * 2.9, 6.3, .9), (1.4, .9, 1.4), rgb("f6ff7a"), GLOW, Rk, 7)
        m.tube([hp(s * 5.8, -.4, .6), hp(s * 9.2, -2.2, 3.4), hp(s * 11.2, -3.6, 7.0)], [1.9, 1.7, .2], tone(FLESH, .10), HAT, n=8, flat=.55)
    for i in range(7): b = i * .45 - 1.35; line(m, [hp(5.4 * sin(b), -2.4, 4.6), hp(7.2 * sin(b), -6.4, 1.8 + sin(a + i)), hp(7.4 * sin(b), -7.8, -4)], [1.0, .8, .15], rgb("3c3a34"), BEARD, n=6)
    if anim == "rise":                                               # вылезает: всё, что ниже пола, ещё в земле
        sink = (1 - t) * 36
        for i in range(len(m.v)): m.v[i] = m.v[i] - v3(0, 0, sink); low = m.v[i][:, 2] < 0; m.v[i][low, 2] = 0; m.v[i][low, :2] *= .75
        rng = np.random.default_rng(5)
        for i in range(16): b = i * 2 * pi / 16; r = 11 + 3 * rng.random(); m.ball(v3(r * cos(b), r * .8 * sin(b), 1.2 + 1.4 * (1 - t)), (2.6 + 1.6 * rng.random(),) * 3, tone(rgb("6a5a58"), .2 * rng.random() - .1), GEAR, n=6)
    return m


# ---------- паук ----------
def spider(anim, t, k, n):
    m = Mesh(); a = 2 * pi * k / max(1, n); hair, mark, joint = rgb("5a3a4c"), rgb("e8543c"), rgb("d89a5a"); leap = anim == "leap"; spit = anim == "spit"
    z = 13 + (.8 * sin(a * 2) if anim == "walk" else .5 * sin(a)) + (3 if leap else 0); tip = -.5 * sin(pi * t) if spit else (.35 if leap else 0)
    at = lambda x, f, h: v3(0, 0, z) + rx(tip) @ v3(-x, -f, h)
    bc = at(0, -11.5, 4.5); m.ball(bc, (10.6, 12.0, 9.6), hair, TORSO, n=16)
    for f, h, r in ((-18, 11.0, 3.4), (-12, 13.9, 4.6), (-6, 12.7, 3.2)): m.ball(at(0, f, h - .8), (r, 2.4, 1.5), mark, SASH, n=8)
    for s in (1, -1): m.ball(at(s * 7.2, -13.5, 10.6), (2.0, 4.2, 1.8), tone(mark, -.12), SASH, n=8)
    line(m, [at(0, -22, 3), at(0, -25.5, 1.5)], [2.2, .6], tone(hair, -.2), TORSO)
    m.ball(at(0, 3.0, 2.5), (8.0, 7.6, 6.4), tone(hair, .10), HEAD, n=13)
    for x, h, r in ((2.3, 4.0, 2.1), (5.4, 4.6, 1.5), (2.2, 7.6, 1.2), (5.0, 7.4, 1.0)):
        for s in (1, -1): m.ball(at(s * x, 12.2 - x * .42 - h * .42, h), (r, r * .8, r), rgb("ffb03a") if r > 1.3 else rgb("fff0a0"), GLOW, n=7)
    for s in (1, -1): g = 1.5 if spit else 0; m.ball(at(s * 2.6, 9.6, -1.2), (2.2, 2.2, 3.0), tone(hair, -.12), HEAD, n=8); line(m, [at(s * 2.6, 11.0, -3.2), at(s * (1.8 + g), 11.8, -7.6)], [1.4, .2], rgb("fff0c8"), GEAR, n=6)
    for s in (1, -1):
        for i in range(4):
            b = (.95, .30, -.35, -1.0)[i]; u = a + i * pi * .5 * 1.0 + (pi if s > 0 else 0) + (pi if i % 2 else 0); st = (3.6 * cos(u), max(0, -sin(u)) * 5.5) if anim == "walk" else (0, 0)
            hip = at(s * 5.0, 1.5 + 3.6 * sin(b), .4); reach = (27 + (2 if i in (0, 3) else 0)) * (1.0 if not leap else .86); foot = v3(-s * reach * cos(b * .82), -(reach * sin(b * .82) + st[0] + 1), 1 + st[1] + (7 if leap else 0))
            if spit and i == 0: foot = foot + v3(0, -2, 12 * sin(pi * t))
            knee = hip * .52 + foot * .48 + v3(0, 0, 14.5 - (3 if leap else 0)); ankle = knee * .34 + foot * .66 + v3(-s * 1.4, 0, 1.6); part = LEG_R if s > 0 else LEG_L
            line(m, [hip, knee], [2.2, 1.7], hair, part, n=8); m.ball(knee, (2.1, 2.1, 2.1), joint, GEAR, n=7); line(m, [knee, ankle, foot], [1.6, 1.3, .5], np.array([hair, joint, tone(hair, -.2)]), part, n=8)
    if spit and t > .3: m.ball(at(0, 11.5, -2), (1.2 + 3.0 * t,) * 3, rgb("f4f0ff"), GLOW, n=9)
    return m


# ---------- аджина: женщина-тень в рваном покрывале; лицо закрыто ладонями, пока на неё смотрят ----------
def ajina(anim, t, k, n):
    m = Mesh(); a = 2 * pi * k / max(1, n); veil, inner, pale = rgb("74649c"), rgb("3c2f5e"), rgb("dcd4ec"); run, strike, melt = anim == "run", anim == "strike", anim == "melt"
    lean = .5 if run else (.1 + .45 * max(0, min(1, (t - .4) / .2)) if strike else .06); z = 3 + (1.2 * sin(a * 2) if run else 0); wave = lambda f, s=0: (1.6 if run else .7) * sin(a + f + s) if anim != "stand" else .6 * sin(f + s)
    base = lambda h: v3(0, -sin(lean) * h * .55, z + h * cos(lean * .45)); q = np.linspace(0, 2 * pi, 36, endpoint=False); P, C = [], []
    for i, h in enumerate(np.linspace(0, 36, 12)):
        u = h / 36; r = 10.5 * (1 - u) ** .7 + 4.6 + 2.2 * np.exp(-((u - .80) / .12) ** 2); ring = []
        for j, x in enumerate(q):
            rip = (1 + .13 * sin(x * 7 + i * .5)) if h < 24 else 1.0; low = (2.2 * sin(x * 9) + 1.6 * wave(x * 2)) * (1 - u) ** 3; drag = 7 * (1 - u) ** 2 if run else 0
            ring.append(base(h) + v3(r * rip * cos(x) + wave(h * .15) * (1 - u), r * .8 * rip * sin(x) + drag, low))
        P.append(ring); C.append([tone(veil, (-.42 if sin(x * 7 + i * .5) < -.55 else .12 * u - .05)) if i > 0 else inner for x in q])
    m.grid(np.array(P), np.array(C), TORSO)
    hc = base(42) + v3(0, -1.5 - 2 * lean, 0); hp = lambda x, f, h: hc + rx(lean * .35) @ v3(-x, -f, h)
    P = [[hp(r * cos(x), .8 * r * sin(x) - 1.2 - (.9 * max(0, 6 - abs(h)) if sin(x) > .55 else 0), h) for x in q] for h, r in ((-9, 8.2), (-6, 7.0), (-2, 8.0), (3, 8.4), (7, 6.6), (9.4, 3.4), (10.2, .3))]
    m.grid(np.array(P), np.array([[tone(veil, .10 - .3 * (sin(x * 5) < -.7)) for x in q] for _ in range(7)]), HAT)
    m.ball(hp(0, 4.6, -.6), (5.4, 2.6, 6.2), pale, HEAD, n=12)
    show = strike or run or melt
    if show:
        for s in (1, -1): m.ball(hp(s * 2.3, 6.8, .8), (1.7, .9, 2.0), INK, HAIRS, n=8); m.ball(hp(s * 2.3, 7.5, .7), (1.0, .6, 1.1), rgb("f07aff"), GLOW, n=7)
        m.ball(hp(0, 6.9, -4.0), (1.5 + .6 * strike, .9, 1.6 + 1.6 * strike), INK, HAIRS, n=8)
    for i in range(6): b = (i - 2.5) * .5; line(m, [hp(4.6 * sin(b), 5.2, 5.4), hp(6.4 * sin(b), 5.6, -3), hp(7.6 * sin(b) + wave(i), 4.4, -12 - i % 3 * 2)], [1.0, .9, .2], rgb("241a38"), BEARD, n=6)
    for s in (1, -1):
        part = ARM_R if s > 0 else ARM_L; sh = base(31) + v3(-s * 6.4, 0, 0)
        if strike: w = max(0, min(1, (t - .4) / .2)); hand = base(31) + v3(-s * (13 - 7 * w), 3 - 21 * w, 15 - 18 * w)
        elif run: hand = base(31) + v3(-s * (6 + wave(0, s)), -18, 1 + 2 * wave(0, s))
        elif melt: hand = hp(s * (6 + 2 * sin(a)), 7, 7)
        else: hand = hp(s * 2.4, 8.2, -.4)
        elbow, hand = body.bend(sh, hand, 10.5, 10.5, v3(-s, .2, -.8)); m.tube([sh, elbow, elbow * .5 + hand * .5], [3.0, 3.4, 4.0], tone(veil, .02), part, n=10); line(m, [elbow, hand], [1.4, 1.2], pale, part, n=8); u = unit(hand - elbow)
        side = unit(np.cross(u, v3(0, -1, .2)));
        for g in (-1.6, -.5, .6, 1.7): e = hand + u * 3.4 + side * g * (1.3 if show else 1); line(m, [hand + side * g * .6, e, e + u * (3.2 if show else 1.2)], [.9, .75, .15], np.array([pale, pale, rgb("6a5a80")]), GEAR if show else part, n=5)
    return m
