# Чудища: ожившие воины, малый джинн, дэвы, марид, джинн из кувшина. Скелет и позы те же, что у вора, тела свои.
# Снимаются со всех пяти сторон; джинн и куча костей — только спереди. zoom — во сколько раз крупнее человека.
import numpy as np
from math import sin, cos, pi
from moves import keys
import body, moves, golem as brick, beasts, zulmat, depths
import captive
import ajdaha, knight, arena, demon
from body import Mesh, rgb, unit, v3, rx, ry, rz, INK, GOLD, HEAD, HAIRS, TORSO, SASH, ARM_R, ARM_L, LEG_R, LEG_L
from people import tone, HAT, BEARD, GEAR
GLOW = 15                                                             # светится само: тени не ложатся
FIVE = ["down", "se", "right", "ne", "up"]

def act(name, t):
    """поза удара в любой момент t от 0 до 1"""
    n = 121; was = moves.ACTS.get(name); old = moves.FRAMES[name]
    moves.FRAMES[name] = n
    if was: moves.ACTS[name] = (n, was[1])
    p = moves.pose(name, int(round(t * (n - 1))))
    moves.FRAMES[name] = old
    if was: moves.ACTS[name] = was
    return p

def gait(name, k, n): return moves.pose(name, k * 12 // n)
def rest(k, n): return moves.pose("breathe", k * 16 // n)
def line(m, pts, r, c, part, **kw): m.tube(pts, r if isinstance(r, (list, tuple)) else [r] * len(pts), c, part, n=kw.pop("n", 10), **kw)
def glow_eyes(m, hp, Rk, x, f, z, r, c, core=None):
    for s in (1, -1):
        m.ball(hp(s * x, f, z), r, c, GLOW, Rk, 8)
        if core is not None: m.ball(hp(s * x * .92, f + r[1] * .75, z - .1), (r[0] * .42, r[1] * .5, r[2] * .55), core, GLOW, Rk, 6)

def head_of(p, at, up=11.0, f=.8):
    neck = at(0, 0.3, 11.6); Rk = rz(p["look"]) @ rx(p["nod"]) @ rx(p["lean"] * 0.35)
    head = neck + rx(p["lean"] * 0.7) @ v3(0, -f, up)
    return neck, Rk, lambda x, f, z: head + Rk @ v3(-x, -f, z)


# ---------- оживший воин ----------
BONE = rgb("fbf3dc")                                                  # та же кость, что разлетается в fx.py
EYE, SPARK = rgb("33ffd9"), rgb("ccfff2")                             # этот цвет light.gdshader оставляет гореть в темноте
def bones(anim, t, k, n, gear="sabre"):
    drum = gear == "drum"; wv = 2 * pi * k / max(1, n)
    if drum and anim != "walk":                                       # барабанщик: руки над нагорой, в ударе бьют по очереди
        up = (max(0, sin(wv)), max(0, -sin(wv))) if anim == "beat" else (.25, .25); p = rest(k, n) if anim != "beat" else rest(0, 8)
        p.update(lean=.10 + (.10 * abs(cos(wv)) if anim == "beat" else 0), nod=.12 * cos(wv * 2) if anim == "beat" else .05, hand_r=(5.0, 9.0, -4.4 + 10 * up[0]), hand_l=(-5.0, 9.0, -4.4 + 10 * up[1]))
    elif drum: p = gait("stroll", k, n); p.update(lean=.10, hand_r=(5.0, 9.0, -3.0), hand_l=(-5.0, 9.0, -3.0))
    elif anim == "walk": p = gait("stride", k, n); p["lean"] = .22
    elif anim == "idle": p = rest(k, n)
    elif anim == "slash": p = act("slash", .06 + .9 * t)
    else: p = rest(0, 8)
    m = Mesh(); pel, Rh, Rc, at = body.skeleton(p); bone, steel, rust = BONE, rgb("4f6470"), rgb("9a4a2c"); dark = tone(bone, -.35)
    for part, s, foot in ((LEG_R, 1, p["foot_r"]), (LEG_L, -1, p["foot_l"])):
        hip = pel + Rh @ v3(-s * 3.2, 0, .5); ankle = Rh @ v3(-foot[0], 0, 0) + v3(0, -foot[1], foot[2] + 2.4)
        knee, ankle = body.bend(hip, ankle, 8.2, 8.2, Rh @ v3(-s * .3, -1, .1)); c = bone if s > 0 else tone(bone, -.08)
        line(m, [hip, knee], [1.8, 1.5], c, part); m.ball(knee, (2.2, 2.2, 2.0), c, part, n=7); line(m, [knee, ankle], [1.5, 1.35], c, part)
        line(m, [ankle + v3(0, 1.5, -1), ankle + v3(0, -4.8, -1.3)], [1.5, 1.2], c, part)
        line(m, [knee * .55 + ankle * .45, knee * .15 + ankle * .85], [2.5, 2.1], tone(steel, -.1), GEAR, side=None)
    line(m, [at(0, -.6, -.5), at(0, -1.2, 5), at(0, -.6, 11.5)], 1.3, dark, TORSO)
    for z, w in ((5.0, 4.6), (6.9, 5.4), (8.8, 5.7), (10.5, 5.0)):
        line(m, [at(w * sin(q), 4.0 * cos(q) + .2, z - .9 * cos(q)) for q in np.linspace(0, 2 * pi, 25)], .84, bone, TORSO, cap=False, n=7)
    a = np.linspace(0, 2 * pi, 28, endpoint=False); P, C = [], []                    # обрывок доспеха и юбка из пластин
    for i, z in enumerate((3.6, 2.2, 0.4, -1.8, -4.4)):
        P.append([at((5.3 + i * .55) * sin(q), (4.4 + i * .5) * cos(q), z - (1.2 if i == 4 and j % 4 < 2 else 0)) for j, q in enumerate(a)])
        C.append([rust if i == 0 else tone(steel, (.12 if (j // 2 + i) % 2 else -.14)) for j in range(28)])
    m.grid(np.array(P), np.array(C), SASH)
    for s in (1, -1): m.ball(at(s * 7.0, .2, 10.4), (3.1, 3.2, 2.3), tone(steel, .1), GEAR, Rc, 9)
    grip = None
    for part, s, h in ((ARM_R, 1, p["hand_r"]), (ARM_L, -1, p["hand_l"])):
        sh, hand = at(s * 7.0, .2, 9.6), at(h[0], h[1], 10 + h[2]); elbow, hand = body.bend(sh, hand, 7.2, 7.2, Rc @ v3(-s * .75, .9, -.8))
        line(m, [sh, elbow], [1.75, 1.5], bone, part); m.ball(elbow, (1.9, 1.9, 1.9), bone, part, n=7); line(m, [elbow, hand], [1.5, 1.4], bone, part); m.ball(hand, (2.1, 2.1, 2.0), bone, part, n=8)
        if s > 0: grip, fore = hand, unit(hand - elbow)
        if drum:                                                      # палочки с красными шишками
            tip = hand + Rc @ v3(s * 2.4, -6.2, -1.2); line(m, [hand - Rc @ v3(s * .6, -1.6, 0), tip], .85, rgb("a9683c"), GEAR, n=6); m.ball(tip, (1.7, 1.7, 1.7), rgb("d8443a"), GEAR, n=7)
    if drum:
        c0 = at(0, 9.6, -1.6); R_ = Rc @ rx(-.35); q = np.linspace(0, 2 * pi, 28, endpoint=False); copper = rgb("b8703e")
        for s in (1, -1):                                             # нагора: два горшка под кожей
            c1 = c0 + R_ @ v3(-s * 4.3, 0, 0); r1 = 4.9 if s > 0 else 4.2
            P = [[c1 + R_ @ v3(r * cos(u), r * sin(u), h) for u in q] for h, r in ((-6.4, .4), (-5.4, r1 * .55), (-3.0, r1 * .9), (0, r1), (1.2, r1 * 1.04), (1.3, r1 * .1))]
            C = [[tone(copper, (.10 if j % 7 < 3 else -.10)) if i < 3 else (rgb("d8443a") if i == 3 else rgb("f2e2bc")) for j in range(28)] for i in range(6)]; m.grid(np.array(P), np.array(C), SASH)
        line(m, [at(6.2, 2, 10), at(4.6, 7.2, 3), c0 + R_ @ v3(-4, 0, 0)], .9, rgb("7a3a2a"), GEAR, n=6)
    if not drum:
     # сабля: в покое опущена вперёд, в ударе продолжает руку
     swing = 1.0 if anim == "slash" else 0.0; d = unit(fore * (.35 + .9 * swing) + v3(0, -.9, .75) * (1 - .55 * swing) + unit(grip - at(0, 0, 9)) * swing)
     bend_ = v3(0, 0, 1); steel2 = rgb("cfdde4")
     line(m, [grip + d * q + bend_ * (q * q * .012) for q in (1, 5, 10, 15, 19)], [.9, 1.15, 1.2, 1.0, .3], steel2, GEAR, side=bend_, flat=.45); line(m, [grip - d * 1.6, grip + d * 1.2], 1.0, rust, GEAR); m.ball(grip + d * 1.6, (1.5, 1.5, 1.5), GOLD, GEAR, n=6)
     off = at(p["hand_l"][0], p["hand_l"][1], 10 + p["hand_l"][2])                       # щит на левой
     if True:
         Rs = Rc @ rz(-.9); m.ball(off + Rs @ v3(1.4, -.6, 0), (4.9, 1.0, 5.4), rgb("7a4a30"), GEAR, Rs, 12); m.ball(off + Rs @ v3(1.4, -1.5, 0), (1.9, 1.0, 2.0), rgb("c8a050"), GEAR, Rs, 8)
    neck, Rk, hp = head_of(p, at, 9.2)
    line(m, [neck - v3(0, 0, 1), hp(0, -1, -4)], 1.2, dark, TORSO)
    m.ball(hp(0, .2, 0), (7.6, 7.4, 7.2), bone, HEAD, Rk, 14); m.ball(hp(0, 3.4, -5.4), (4.8, 4.4, 2.9), tone(bone, -.06), HEAD, Rk, 10)
    for q in (-2.2, 0, 2.2): line(m, [hp(q, 7.7, -4.4), hp(q, 7.5, -6.9)], .42, INK, HEAD, n=5)
    for s in (1, -1): m.ball(hp(s * 3.2, 6.1, -.6), (2.7, 1.7, 2.8), INK, HAIRS, Rk, 8)
    glow_eyes(m, hp, Rk, 3.2, 7.3, -.6, (1.8, .9, 1.9), EYE, SPARK); m.ball(hp(0, 7.4, -2.9), (.9, .7, 1.0), INK, HAIRS, Rk, 6)
    P = [[hp(r * sin(q), .1 + r * .98 * cos(q), z) for q in a] for z, r in ((2.3, 8.3), (3.4, 8.4), (5.2, 7.9), (7.4, 6.0), (10.0, 3.0), (12.6, 1.1), (14.6, .1))]
    m.grid(np.array(P), np.array([[GOLD * .85 if i == 0 else tone(steel, .16 if j % 7 == 0 else 0) for j in range(28)] for i in range(7)]), HAT)
    line(m, [hp(0, 8.4, 3), hp(0, 8.6, -1.4)], [1.1, .6], steel, HAT)
    if drum:                                                          # красная повязка с хвостом поверх шлема: видно, кого бить первым
        line(m, [hp(8.7 * sin(u), .1 + 8.6 * cos(u), 3.4) for u in np.linspace(0, 2 * pi, 25)], 1.5, rgb("d8343a"), SASH, cap=False, n=8)
        m.tube([hp(2, -8.4, 3.2), hp(4, -10.4, -1 + sin(wv)), hp(4.6 + sin(wv), -11.4, -7)], [1.5, 1.9, .5], rgb("b82a34"), SASH, flat=.4)
    if anim == "heap" or anim == "rise": scatter(m, 1.0 if anim == "heap" else 1 - t, k if anim == "heap" else 0)
    return m

def scatter(m, far, shake):
    """кости по отдельности едут к своим местам в куче"""
    rng = np.random.default_rng(7); far = far * far * (3 - 2 * far)
    for q in range(len(m.v)):
        v = m.v[q]; c = v.mean(0); size = np.ptp(v, axis=0).max(); u = rng.random(5); r = 3 + 11 * u[0] ** .6; g = u[1] * 2 * pi
        skull = m.i[q][0] in (HEAD, HAIRS, HAT, GLOW) or c[2] > 37
        goal = v3(1.5 + (c[0]), -2.5, 7.5 + (c[2] - 40) * .9) + v3(0, c[1] * .9, 0) if skull else v3(r * cos(g), r * .55 * sin(g), 1.6 + 2.6 * u[2] * (1 - r / 16))
        R = np.eye(3) if skull else rx(far * (1.2 + u[3])) @ rz(far * 5 * (u[4] - .5))
        lift = v3(0, 0, 7 * sin(pi * far) * u[2])
        m.v[q] = (v - c) @ R.T + c * (1 - far) + goal * far + lift + v3(.6 * (shake % 2) * (1 if q % 2 else -1), 0, 0) * (0 if skull else 1); m.n[q] = m.n[q] @ R.T


# ---------- малый джинн из огня ----------
def spark(anim, t, k, n):
    m = Mesh(); fire, hot, deep = rgb("ea6a2c"), rgb("ffd24a"), rgb("a83420"); a = 2 * pi * t; cast = anim == "cast"
    puff = 1 + (.16 * t if cast else .03 * sin(a)); z0 = 20 + 1.2 * sin(a)
    pts = [v3(3.4 * sin(a + s * 4.5) * s, 2.0 * cos(a + s * 3) * s, z0 - 2 - s * 17) for s in np.linspace(0, 1, 9)]
    m.tube(pts, [7.2, 6.8, 6.0, 5.2, 4.2, 3.2, 2.3, 1.4, .3], np.array([tone(fire, .05)] * 3 + [fire] * 2 + [deep] * 2 + [tone(deep, -.2)] * 2), TORSO, n=14)
    for q in range(5): b = 2 * pi * q / 5 + a; line(m, [v3(5.5 * cos(b), 5.5 * sin(b), z0 - 5), v3(7.6 * cos(b + .5), 7.6 * sin(b + .5), z0 - 10 - 2 * sin(a + q))], [1.8, .2], hot, GLOW, n=6)
    m.ball(v3(0, 0, z0), (8.0 * puff, 6.6 * puff, 6.4), fire, TORSO, n=14); m.ball(v3(0, -4.4, z0 - 1), (4.0, 3.0, 3.6), tone(hot, -.05), GEAR, n=9)
    hc = v3(0, -.6, z0 + 10.5); hp = lambda x, f, z: hc + v3(-x, -f, z)
    m.ball(hc, (8.2, 7.6, 7.6), tone(fire, .1), HEAD, n=16)
    for q in range(7):                                                # волосы-пламя
        b = 2 * pi * q / 7; tip = 9.5 + 3.2 * sin(a + q * 2.1) + (3 if q == 0 else 0)
        line(m, [hp(4.6 * sin(b), 4.2 * cos(b) - 1, 5.5), hp(3.4 * sin(b) + sin(a + q), 2.6 * cos(b) - 2.6, 5.5 + tip)], [2.8, .2], hot if q % 2 else rgb("ff9a3a"), GLOW if q % 2 else HAIRS, n=8)
    for s in (1, -1):
        line(m, [hp(s * 6, 1, 4.6), hp(s * 9.6, 1.4, 7.4), hp(s * 10.6, 2.2, 11.6)], [2.0, 1.5, .3], rgb("ffe6b4"), HAT); m.ball(hp(s * 8.4, 0, -.6), (1.2, 2.4, 2.8), fire, HEAD, n=7)
        hand = v3(-s * (10 + (2.5 if cast else .6 * sin(a))), -5 if cast else -3.2, z0 + (9 + 3 * t if cast else -4.4 + sin(a + s)))
        elbow = v3(-s * 10.4, 1.0, z0 + (.6 if cast else 0)); line(m, [v3(-s * 6.4, 0, z0 + 2.4), elbow, hand], [2.6, 2.2, 1.9], fire, ARM_R if s > 0 else ARM_L); m.ball(hand, (2.5, 2.5, 2.5), tone(fire, .2), ARM_R if s > 0 else ARM_L, n=8)
        if cast: m.ball(hand + v3(0, -1, 3.6), (2.0 + 1.8 * t,) * 3, hot, GLOW, n=9); m.ball(hand + v3(0, -3.0, 3.8), (1 + t,) * 3, rgb("fffbe0"), GLOW, n=7)
        line(m, [hp(s * 1.2, 7.2, 2.6), hp(s * 5.4, 5.9, 4.6)], .9, deep, HAIRS, n=6)
    glow_eyes(m, hp, np.eye(3), 3.3, 6.0, .4, (2.3, 1.9, 2.0), rgb("fff6b0"), INK)
    if cast: m.ball(hp(0, 6.4, -4.2), (2.8, 1.8, 2.2), rgb("4a1010"), HAIRS, n=8)
    else: line(m, [hp(-3, 6.4, -3.4), hp(0, 7.2, -4.2), hp(3, 6.4, -3.4)], .7, rgb("4a1010"), HAIRS, n=6)
    return m


# ---------- дэв ----------
def dev(anim, t, k, n):
    a = 2 * pi * k / max(1, n)
    if anim == "walk": p = gait("stroll", k, n); p["lean"] = .12
    elif anim == "dash": p = gait("dash", k, n); p.update(lean=.62, nod=.35)
    elif anim == "aim": p = act("retreat", .25); p.update(lean=.5 + .05 * sin(a), nod=.3); p["foot_r"] = (4, 1 - 7 * max(0, sin(a)), 3 * max(0, cos(a)), .3)
    elif anim == "lift": p = act("crush", .02 + .70 * t)
    elif anim == "dizzy": p = rest(k, n); p.update(lean=-.10 + .12 * sin(a), roll=.18 * cos(a), px=2.0 * cos(a), nod=.2 * sin(a), pz=-2.2)
    elif anim == "drink": p = rest(0, 8); p.update(lean=.04 - .26 * t, nod=-.22 * t, hand_r=(1.2, 9.6, .6 + 1.6 * t), hand_l=(-3.0, 9.4, .2 + 1.6 * t), pz=-1.5)
    elif anim == "sleep": p = rest(0, 8); p.update(hand_r=(9, 2, -9), hand_l=(-6, 6.5 + .8 * sin(a), -7), foot_r=(5, 1.5, 0, -.5), foot_l=(-5, .5, 0, -.5), lean=0)
    elif anim == "fall": p = act("hurt", 0); p.update(lean=-.15 + .1 * sin(a), hand_r=(8 + 2 * sin(a), 3, 9), hand_l=(-8 - 2 * cos(a), 3, 9), foot_r=(5, 3 * sin(a), 3 + 3 * cos(a), .5), foot_l=(-5, -3 * sin(a), 3 - 3 * cos(a), .5), pz=1)
    else: p = rest(k, n)
    m = Mesh(); pel, Rh, Rc, at = body.skeleton(p); skin, cloth, iron = rgb("a84c3c"), rgb("3f7060"), rgb("7a5230")
    light = tone(skin, .16); bone = rgb("e8dcbc")
    for part, s, foot in ((LEG_R, 1, p["foot_r"]), (LEG_L, -1, p["foot_l"])):
        hip = pel + Rh @ v3(-s * 5.6, 0, -1); ankle = Rh @ v3(-foot[0] * 1.9, 0, 0) + v3(0, -foot[1] * 1.05, foot[2] + 3.6)
        knee, ankle = body.bend(hip, ankle, 7.4, 7.4, Rh @ v3(-s * .5, -1, .1)); c = cloth if s > 0 else tone(cloth, -.12)
        m.tube([hip + v3(0, 0, 2), hip * .5 + knee * .5, knee, knee * .4 + ankle * .6], [6.2, 7.0, 6.4, 3.9], c, part, n=14)
        line(m, [knee * .4 + ankle * .6 + v3(0, 0, .8), knee * .4 + ankle * .6 - v3(0, 0, .4)], 4.1, GOLD, GEAR, cap=False)
        m.tube([knee * .35 + ankle * .65, ankle], [3.6, 3.8], skin, part, n=12); Rf = rx(foot[3]) @ rz(-s * .2)
        m.tube([ankle + Rf @ v3(0, 2.4, -1.4), ankle + Rf @ v3(0, -5.0, -1.8)], [3.3, 3.5], tone(skin, -.1), part, n=12, flat=.8)
        for x in (-2, 0, 2): line(m, [ankle + Rf @ v3(x, -7.4, -1.9), ankle + Rf @ v3(x * 1.15, -9.8, -2.6)], [1.1, .3], bone, GEAR, n=6)
    # туловище: спина, грудь, брюхо
    m.tube([at(0, -.5, -2.5), at(0, .6, 2), at(0, 1.0, 6), at(0, .2, 10.5), at(0, -.4, 13.5)], [9.4, 11.6, 11.8, 10.6, 5.0], skin, TORSO, side=Rc @ v3(1, 0, 0), n=22, flat=.84)
    m.ball(at(0, 5.2, 3.0), (8.8, 7.2 + (1.5 * sin(a) if anim == 'sleep' else 0), 6.8), light, TORSO, Rc, 14); m.ball(at(0, 12.2, 1.8), (.8, .5, .9), tone(skin, -.5), TORSO, Rc, 6)
    for s in (1, -1): m.ball(at(s * 4.6, 6.4, 10.2), (4.8, 3.4, 3.4), tone(skin, .10), TORSO, Rc, 10)
    for q in range(7): x = -4.5 + 1.5 * q; line(m, [at(x, 9.3 - abs(x) * .22, 10.4 - (q % 2)), at(x * 1.05, 9.8 - abs(x) * .22, 8.0 - (q % 2))], .5, tone(skin, -.45), HAIRS, n=5)
    line(m, [at(11.4 * sin(q), 1.0 + 9.9 * cos(q), -1.4 - 1.2 * cos(q)) for q in np.linspace(0, 2 * pi, 31)], 1.9, rgb("6a3a22"), SASH, cap=False)
    m.ball(at(0, 10.8, -2.4), (3.6, 1.6, 3.1), GOLD, SASH, Rc, 10); m.ball(at(0, 12.1, -2.4), (1.7, 1.0, 1.5), rgb("d04030"), SASH, Rc, 8)
    for q in range(5): x = -6 + 3 * q; m.tube([at(x, 10.2 - abs(x) * .3, -3.6), at(x, 10.8 - abs(x) * .3, -9.0 + abs(x) * .4)], [1.6, 1.3], [GOLD, rgb("a83a30"), GOLD, rgb("a83a30"), GOLD][q] * .95, GEAR, n=8, flat=.4)
    line(m, [at(8.2 * sin(q), .6 + 8.4 * cos(q), 12.4 - 3.0 * cos(q)) for q in np.linspace(0, 2 * pi, 25)], .9, GOLD * .9, GEAR, cap=False, n=7)
    for q in (-.5, 0, .5): m.ball(at(8.2 * sin(q), .9 + 8.4 * cos(q), 8.6), (1.1, 1.0, 1.6), bone, GEAR, Rc, 7)
    grip = None
    for part, s, h in ((ARM_R, 1, p["hand_r"]), (ARM_L, -1, p["hand_l"])):
        sh = at(s * 11.6, .2, 10.4); hand = at(h[0] * 1.75, h[1] * 1.35 + 1.0, 10 + h[2] * 1.45); elbow, hand = body.bend(sh, hand, 10.0, 10.0, Rc @ v3(-s * .8, .8, -.7)); c = skin if s > 0 else tone(skin, -.05)
        m.ball(sh + v3(0, 0, .4), (5.2, 5.2, 4.8), tone(c, .1), part, Rc, 11); m.tube([sh, sh * .4 + elbow * .6, elbow, elbow * .35 + hand * .65, hand], [4.6, 4.7, 3.9, 4.1, 3.1], c, part, n=12)
        q = elbow * .25 + hand * .75; u = unit(hand - elbow); line(m, [q - u * 1.5, q + u * 1.5], 4.1, GOLD, GEAR, cap=False); m.ball(hand + u * 1.2, (3.9, 3.9, 3.7), tone(c, .05), part, n=10)
        for x in (-1, 0, 1): line(m, [hand + u * 3.4 + Rc @ v3(x * 2.1, -1.5, -.6), hand + u * 5.2 + Rc @ v3(x * 2.2, -2.6, -1.6)], [.8, .2], bone, GEAR, n=5)
        if s > 0: grip = hand + u * 1.2
    # дубина: на плече, в замахе летит за руками
    power = min(1, max(0, (t - .05) * 4)) if anim == "lift" else 0; d = unit(v3(-.30, .15, 1) * (1 - power) + (Rc @ unit(unit(grip - at(0, 0, 8)) + v3(0, .0, .25))) * power * 1.4)
    if anim == "dash": d = unit(v3(-.35, .75, .55))
    low = (grip + d * 26)[2]
    if low < 5 and anim != "sleep": d = unit(d * v3(1, 1, 0) * max(.35, np.linalg.norm(d[:2])) / max(.01, np.linalg.norm(d[:2])) + v3(0, 0, (5 - grip[2]) / 26))
    if anim == "drink":                                              # кувшин вина у пасти
        o = grip + v3(4.0, -1.6, 2.4); u = unit(v3(0, .35 + 1.1 * t, 1 - .5 * t))
        m.tube([o - u * 5.5, o - u * 3, o + u * .5, o + u * 4, o + u * 6.4], [3.0, 5.4, 6.0, 2.6, 3.4], np.array([rgb("a85c34"), rgb("bb6a3c"), rgb("e0b060"), rgb("bb6a3c"), rgb("2f8f9a")]), GEAR, n=12)
    elif anim != "fall":
        m.tube([grip - d * 5, grip + d * 6, grip + d * 16, grip + d * 23, grip + d * 26], [1.8, 2.2, 4.2, 5.2, 3.6], np.array([iron * .85, iron, tone(iron, .08), tone(iron, .12), iron]), GEAR, n=12)
        m.tool = [(at(11.6, .2, 10.4), 4.2, skin), (grip - d * 3, 3.6, skin), (grip + d * 7, 2.8, iron), (grip + d * 15, 5.0, tone(iron, .08)), (grip + d * 27.5, 6.6, tone(iron, .12))]      # для маха: smear.py
        u = unit(np.cross(d, v3(0, 1, .2))); w = np.cross(d, u)
        for q in range(9): b = q * 2.4; o = u * cos(b) + w * sin(b); c = grip + d * (14 + q * 1.1); line(m, [c + o * 3.6, c + o * 7.6], [1.1, .2], rgb("cfd8e0"), HAT, n=6)
        line(m, [grip + d * 9.4, grip + d * 10.6], 3.5, rgb("5c6670"), HAT, cap=False)
    # голова
    neck, Rk, hp = head_of(p, at, 6.6, 4.6)
    m.ball(hp(0, 0, 0), (9.4, 8.6, 8.2), tone(skin, .06), HEAD, Rk, 16); m.ball(hp(0, 4.2, -4.2), (7.6, 6.0, 4.8), tone(skin, .10), HEAD, Rk, 12)
    line(m, [hp(-6.2, 6.3, 2.7), hp(0, 9.0, 2.0), hp(6.2, 6.3, 2.7)], [1.5, 1.9, 1.5], tone(skin, -.4), HAIRS); m.ball(hp(0, 10.0, -1.6), (2.7, 2.2, 1.9), tone(skin, -.06), HEAD, Rk, 9)
    m.ball(hp(0, 8.9, -5.4), (4.8, 1.8, 1.3 if anim != "dizzy" else 2.2), rgb("3a1010"), HAIRS, Rk, 9)
    for s in (1, -1):
        m.ball(hp(s * 1.2, 11.7, -2.0), (.55, .5, .6), INK, HAIRS, Rk, 5); line(m, [hp(s * 3.9, 9.4, -5.8), hp(s * 4.5, 10.3, -1.8)], [1.05, .25], rgb("fff6e0"), GEAR, n=7)
        line(m, [hp(s * 6.4, 0, 5.2), hp(s * 11.6, -.4, 7.0), hp(s * 15.2, .6, 11.0), hp(s * 14.2, 2.0, 16.4)], [2.9, 2.5, 1.7, .3], np.array([rgb("b8a884"), rgb("d8ccac"), rgb("e8dfc6"), rgb("fff6dc")]), HAT)
        m.ball(hp(s * 10.0, -.6, -.8), (1.5, 2.4, 3.2), tone(skin, -.05), HEAD, Rk @ ry(-s * .5), 8); line(m, [hp(s * (11.2 + 1.5 * sin(q)), .3, -4.8 + 1.5 * cos(q)) for q in np.linspace(0, 2 * pi, 13)], .55, GOLD, GEAR, cap=False, n=6)
    glow_eyes(m, hp, Rk, 3.4, 7.0, .2, (2.0, 1.5, 1.7), rgb("fff0b0"), rgb("8a2020") if anim == "dizzy" else INK)
    for q in range(5): line(m, [hp(-2 + q, -1 - q % 2, 7.4), hp(-3 + q * 1.5, -3.5, 11.0 + q % 2)], [1.3, .2], rgb("2a1a18"), HAIRS, n=6)
    if anim == "sleep":                                              # храпит на спине: веки закрыты, пузо ходит
        for s in (1, -1): m.ball(hp(s * 3.4, 7.6, .4), (2.4, 1.6, 2.0), tone(skin, -.06), HEAD, Rk, 8)
        R = rx(-1.5); m.v = [(v - v3(0, 0, 26)) @ R.T + v3(0, 0, 12.5) for v in m.v]; m.n = [q @ R.T for q in m.n]
    return m


# ---------- марид и джинн из кувшина ----------
def smoke(m, z, a, c, wide=11.0, long=30.0, wind=7.0):
    pts, r, cs = [], [], []
    for s in np.linspace(0, 1, 16):
        pts.append(v3(wind * sin(a - s * 5.5) * s ** 1.2, wind * .6 * cos(a - s * 5.5) * s ** 1.2, z - s * long)); r.append(wide * (1 - s) ** .8 * (1 + .10 * sin(s * 14 - a)) + .5); cs.append(tone(c, .10 - s * .38))
    m.tube(pts, r, np.array(cs), TORSO, n=18)
    for q in range(3):
        b = a + q * 2.1; line(m, [v3((wide - 1) * cos(b + s * 3) * (1 - s * .7), (wide - 1) * sin(b + s * 3) * (1 - s * .7), z - 1 - s * long * .62) for s in np.linspace(0, 1, 7)], [2.4, 2.6, 2.3, 1.9, 1.4, .9, .2], tone(c, .28), GEAR)

def genie(anim, t, k, n, c, turban, horns, sash):
    a = 2 * pi * k / max(1, n); cast, tired = anim == "cast", anim == "tired"; m = Mesh(); z = 32 + (0 if not tired else -4); sw = .05 * sin(a) + (.0 if not tired else .22)
    at = lambda x, f, h: v3(0, 0, z) + rx(sw) @ v3(-x, -f, h)
    smoke(m, z + 1, a, c); beard = rgb("1c2440")
    m.tube([at(0, 0, -1), at(0, .3, 4), at(0, .4, 9), at(0, 0, 13.5), at(0, -.3, 16)], [8.0, 9.0, 11.6, 10.6, 5.0], c, TORSO, side=v3(1, 0, 0), n=22, flat=.74)
    for s in (1, -1): m.ball(at(s * 4.4, 5.0, 10.4), (5.0, 3.6, 3.8), tone(c, .16), TORSO, n=11)
    for x, h in ((2, 4.6), (-2, 4.6), (2, 1.8), (-2, 1.8)): m.ball(at(x, 6.0, h), (2.1, 1.6, 1.6), tone(c, .10), TORSO, n=7)
    line(m, [at(9.6 * sin(q), 8.2 * cos(q), -.6) for q in np.linspace(0, 2 * pi, 31)], 2.1, sash, SASH, cap=False); line(m, [at(9.9 * sin(q), 8.5 * cos(q), 1.6) for q in np.linspace(0, 2 * pi, 31)], .6, GOLD, SASH, cap=False, n=6)
    m.ball(at(0, 9.6, -.6), (2.6, 1.6, 2.4), GOLD, SASH, n=9); m.ball(at(0, 10.8, -.6), (1.2, .8, 1.1), rgb("d8343a"), SASH, n=7); m.tube([at(3, 9.6, -2), at(3.8, 11, -7), at(3.2 + sin(a), 10.4, -12)], [1.7, 1.9, 1.5], sash, SASH, flat=.5)
    for s in (1, -1):
        sh = at(s * 11.6, 0, 12.0); part = ARM_R if s > 0 else ARM_L
        if cast: elbow, hand = at(s * 18, 1, 15 + sin(a)), at(s * 17.5, 4, 26 + 1.5 * sin(a))
        elif tired: elbow, hand = at(s * 15, 2, 3), at(s * 13, 6, -5 + .5 * sin(a))
        else: elbow, hand = at(s * 14.6, 5.0, 3.6), at(-s * 5.4, 11.0 + (1.6 if s > 0 else 0), 6.4 + (1.4 if s > 0 else 0))
        m.ball(sh, (4.9, 4.7, 4.6), tone(c, .12), part, n=11); m.tube([sh, sh * .45 + elbow * .55, elbow, elbow * .45 + hand * .55, hand], [4.0, 4.2, 3.4, 3.5, 2.6], tone(c, .02 if s > 0 else -.05), part, n=12)
        q = elbow * .28 + hand * .72; u = unit(hand - elbow); line(m, [q - u * 1.8, q + u * 1.8], 3.7, GOLD, GEAR, cap=False); m.ball(hand + u, (3.3, 3.3, 3.2), tone(c, .14), part, n=10)
        q = sh * .4 + elbow * .6; u = unit(elbow - sh); line(m, [q - u * .8, q + u * .8], 4.6, GOLD * .92, GEAR, cap=False)
        if cast:
            o = hand + u * 0 + v3(0, 0, 7.5); f1, f2 = (rgb("8ae0ff"), rgb("f0fcff")) if not horns else (rgb("ffa030"), rgb("fff0a0")); r = 4.2 + .8 * sin(a * 2)
            m.ball(o, (r, r, r), f1, GLOW, n=12); m.ball(o + v3(0, -r * .7, .4), (r * .55,) * 3, f2, GLOW, n=8)
            for w in range(4): b = a + w * pi / 2; line(m, [o + v3(r * cos(b), 0, r * .6), o + v3(r * 1.3 * cos(b + .6), 0, r + 3)], [1.2, .1], f1, GLOW, n=5)
    hc = at(0, 1.0, 23.6); Rk = rx(sw * 1.4 + (.12 if tired else 0)); hp = lambda x, f, h: hc + Rk @ v3(-x, -f, h)
    line(m, [at(0, 0, 14), hp(0, -1, -4)], 3.8, tone(c, -.1), HEAD); m.ball(hp(0, 0, 0), (8.2, 7.8, 8.2), tone(c, .12), HEAD, Rk, 16)
    m.ball(hp(0, 3.0, -5.0), (7.2, 5.4, 3.8), beard, BEARD, Rk, 11); m.tube([hp(0, 6.0, -6.6), hp(0, 7.4, -11), hp(.8 * sin(a), 7.2, -16)], [4.4, 3.0, .3], beard, BEARD, side=v3(1, 0, 0), flat=.7)
    line(m, [hp(-3, 7.3, -4.6), hp(0, 7.9, -4.9), hp(3, 7.3, -4.6)], 1.0 if not cast else 1.6, rgb("f8f0e0") if not cast else rgb("40101c"), HEAD if cast else GEAR, n=7)
    for s in (1, -1): line(m, [hp(s * .6, 8.2, -2.9), hp(s * 3.4, 7.8, -3.3), hp(s * 7.6, 6.0, -1.6)], [1.1, 1.2, .3], beard, BEARD, n=7); line(m, [hp(s * 1.4, 7.6, 1.9), hp(s * 5.6, 6.0, 3.6 if not tired else 1.6)], [1.0, .8], beard, HAIRS, n=6)
    m.ball(hp(0, 8.4, -1.6), (1.6, 1.6, 1.9), tone(c, .02), HEAD, Rk, 8); glow_eyes(m, hp, Rk, 3.2, 6.4, .3, (1.9, 1.5, 1.35 if not tired else .8), rgb("fff6b0"), INK)
    for s in (1, -1):
        line(m, [hp(s * 7, -.4, .2), hp(s * 12.0, -1.6, 4.4)], [2.3, .3], tone(c, .02), HEAD, side=v3(0, 0, 1), flat=.6); m.ball(hp(s * 8.6, .6, -3.4), (1.0, 1.0, 1.5), GOLD, GEAR, n=6)
        if horns: line(m, [hp(s * 7.2, .5, 7.0), hp(s * 13.4, .6, 9.6), hp(s * 15.6, 1.6, 16.6)], [2.3, 1.8, .3], np.array([rgb("d8ccac"), rgb("e8dcc0"), rgb("fff6dc")]), HAIRS)
    N = 40; q = np.linspace(0, 2 * pi, N, endpoint=False); zc = np.linspace(3.0, 11.6, 11); rc = np.interp(np.linspace(0, 1, 11), [0, .15, .45, .75, 1], [7.9, 9.4, 10.2, 8.6, 3.6]); P, C = [], []
    for h, r in zip(zc, rc):
        P.append([hp(r * sin(u), -.4 + r * .97 * cos(u), h) for u in q]); w = [(u * 9 + h * 2.4) % 9 for u in q]; C.append([tone(turban, -.28) if x < 1.7 else (tone(turban, .28) if x < 3.2 else turban) for x in w])
    m.grid(np.array(P), np.array(C), HAT); m.ball(hp(0, -.4, 11.6), (4.2, 4.2, 2.4), tone(turban, .2), HAT, Rk, 9)
    m.ball(hp(0, 9.4, 6.8), (2.2, 1.3, 2.5), GOLD, HAT, Rk, 9); m.ball(hp(0, 10.4, 6.8), (1.2, .9, 1.4), rgb("d8343a"), HAT, Rk, 7); m.tube([hp(0, 9.6, 9), hp(.3, 9.4, 14), hp(1.6 + .5 * sin(a), 7.6, 18.4)], [.7, 1.6, .4], rgb("8ae0ff") if not horns else rgb("d8443a"), HAT, n=8)
    return m

def marid(anim, t, k, n):
    if anim != "jug": return genie(anim, t, k, n, rgb("58a0dc"), rgb("ece4d4"), False, rgb("b03c4c"))
    m = Mesh(); clay = rgb("b8703e"); q = np.linspace(0, 2 * pi, 44, endpoint=False); a = 2 * pi * k / n
    prof = [(0, 9), (2, 13), (7, 19), (13, 21.5), (19, 20.5), (25, 15), (29, 10.5), (32, 9.6), (34.5, 11.6), (36, 11.8), (36.1, 9.4), (33, 8.6)]
    P = np.array([[v3(r * sin(u), -r * cos(u), h) for u in q] for h, r in prof])
    def paint(i, j):
        if i in (4,): return GOLD * .95 if j % 2 else rgb("2f8f9a")
        if i == 3: return rgb("2f8f9a") if j % 4 < 2 else rgb("f0e0b0")
        if i in (10, 11): return rgb("100c1c")
        return tone(clay, .06 if i % 2 else -.02)
    m.grid(P, np.array([[paint(i, j) for j in range(44)] for i in range(12)]), TORSO)
    for s in (1, -1): line(m, [v3(s * 10, 0, 32), v3(s * 18, 0, 31), v3(s * 20.5, 0, 25), v3(s * 19, 0, 20)], [1.8, 1.9, 1.8, 1.6], tone(clay, .1), GEAR)
    top = 36.4 + 1.6 * sin(a); m.ball(v3(0, 0, top), (8.0, 7.6, 6.0), tone(rgb("58a0dc"), .14), HEAD, n=14)
    for s in (1, -1): m.ball(v3(s * 3.2, -6.2, top + .9), (2.1, 1.6, 1.9 if k != n - 1 else .4), rgb("fff6b0"), GLOW, n=8); m.ball(v3(s * 3.0, -7.5, top + .8), (.9, .7, 1.0 if k != n - 1 else .2), INK, GLOW, n=6)
    m.ball(v3(0, 0, top + 5.4), (8.4, 8.2, 3.8), rgb("ece4d4"), HAT, n=12); m.ball(v3(0, -7.6, top + 5.8), (1.7, 1.0, 1.7), GOLD, HAT, n=7)
    return m
def jinn(anim, t, k, n): return genie(anim, t, k, n, rgb("3f7fd0"), rgb("eeb83e"), True, rgb("b03830"))

# ---------- животные: осёл, верблюд, овца, воздушный змей ----------
KINDS = {   # высота спины, длина, толщина, ноги, шея (вперёд, вверх), морда, цвета
    "donkey": dict(back=18.5, long=9.5, fat=5.6, leg=1.7, neck=(6.5, 9.0), head=3.9, muzzle=6.2, fur="8c8078", belly="d8cfc0", dark="4a3f3c", ears=7.5),
    "camel": dict(back=27, long=13, fat=7.4, leg=2.2, neck=(13, 13), head=4.2, muzzle=6.8, fur="c08a4e", belly="d9b27a", dark="7a4e28", ears=2.6),
    "horse": dict(back=22, long=11.0, fat=5.7, leg=1.55, neck=(8.0, 12.0), head=3.7, muzzle=7.0, fur="9a5230", belly="b0683e", dark="2c1c1a", ears=3.4),
    "sheep": dict(back=10.5, long=6.4, fat=5.6, leg=1.4, neck=(4.6, 3.6), head=3.4, muzzle=3.8, fur="efe6d2", belly="ddd0b4", dark="3a2c28", ears=3.4),
    "goat": dict(back=13.5, long=6.8, fat=4.3, leg=1.25, neck=(4.4, 6.4), head=2.9, muzzle=4.8, fur="7a5238", belly="e6d6ba", dark="2e2220", ears=3.2),
    "goatw": dict(back=13.5, long=6.8, fat=4.3, leg=1.25, neck=(4.4, 6.4), head=2.9, muzzle=4.8, fur="e8dcc8", belly="fbf4e6", dark="6a5648", ears=3.2),
    "donkey_f": dict(back=18.5, long=9.5, fat=5.8, leg=1.7, neck=(6.5, 9.0), head=3.9, muzzle=6.2, fur="77706c", belly="e2dace", dark="3c3332", ears=7.5),      # свои, в комнате животных: без седла и мешков
    "camel_f": dict(back=27, long=13, fat=7.6, leg=2.2, neck=(13, 13), head=4.2, muzzle=6.8, fur="cfa066", belly="e6c896", dark="8a5c34", ears=2.6),
    "horse_f": dict(back=22, long=11.0, fat=6.0, leg=1.6, neck=(8.0, 12.0), head=3.7, muzzle=7.0, fur="c98a4a", belly="dca566", dark="f0e2c4", hoof="5a4438", ears=3.4),
    "cow": dict(back=20.5, long=11.6, fat=7.2, leg=1.9, neck=(6.8, 3.2), head=4.4, muzzle=6.6, fur="a8623a", belly="efe2ca", dark="3a2622", ears=3.8),
}
KINDS |= {k[:-1] + "s": KINDS[k] for k in ("donkey_f", "camel_f", "horse_f")}      # они же под седлом, когда вор вывел их из комнаты
# осёл лягает: (подъём крупа, копыта назад, копыта вверх, присел)
BUCK = [(0, (0, 0, 0, 0)), (.15, (-.08, -2.0, 0, 1.6)), (.30, (.30, -1.0, 7.0, 0)), (.44, (.52, 19.0, 17.0, 0)), (.60, (.50, 19.5, 16.5, 0)), (.74, (.26, 6.0, 8.0, 0)), (.88, (-.05, 1.0, 0, 1.0)), (1, (0, 0, 0, 0))]
def beast(kind, anim, t, k, n):
    q = KINDS[kind]; bare = kind.endswith("_f"); kind = kind.removesuffix("_f").removesuffix("_s"); a = 2 * pi * k / max(1, n); m = Mesh(); fur, belly, dark = (rgb(q[x]) for x in ("fur", "belly", "dark")); walk = "walk" in anim; graze = anim == "graze"
    bob = (.7 * abs(sin(a)) if walk else .25 * sin(a)); z = q["back"] + bob; L = q["long"]; F = q["fat"]; y = lambda f: -f                # вперёд = -Y
    if anim == "lie": z = F + .6 + .3 * sin(a)
    down = k / max(1, n - 1) if anim == "kneel" else 0.0      # верблюд ложится: сперва перед, потом зад
    fold = lambda f: max(0.0, min(1.0, down * 1.7 - (0 if f > 0 else .7)))
    if anim == "kneel": z = q["back"] + (F + .6 - q["back"]) * (fold(1) + fold(-1)) * .5
    buck = keys(k / max(1, n - 1), BUCK) if anim == "kick" else ((fold(1) - fold(-1)) * .30, 0, 0, 0) if anim == "kneel" else None; hoofs = []      # лягает: круп вверх, обе задние назад, стоит на передних
    if buck: z -= buck[3]
    heave = rx(buck[0]) if buck else None; axis = v3(0, y(L * .72), z * .5); up_ = lambda p: heave @ (p - axis) + axis
    m.tube([v3(0, y(f), z - F * d) for f, d in ((-L - 1, 1.15), (-L * .55, .98), (0, 1.12), (L * .55, 1.0), (L + 1, .95))], [F * .72, F, F * .98, F * 1.02, F * .74], np.array([fur] * 5), TORSO, side=v3(1, 0, 0), n=18)
    m.ball(v3(0, 0, z - F * 1.35), (F * .82, L * .8, F * .78), belly, TORSO, n=12)
    for i, (sx, f) in enumerate(((1, L * .72), (-1, L * .72), (1, -L * .72), (-1, -L * .72))):
        u = a + (0, pi, pi, 0)[i]; step = (L * .42 * cos(u), max(0, -sin(u)) * z * .14) if walk else (0, 0); top = v3(-sx * F * .5, y(f), z - F * 1.05); foot = v3(-sx * F * .52, y(f + step[0]), 1.1 + step[1])
        if anim == "paw" and i == 0: foot = foot + v3(0, *[(0, 0), (-1.5, 4.5), (-5.0, 6.0), (-6.5, 3.0), (-4.0, .2), (0, 0), (2.0, .3), (0, 0)][k % 8])
        if buck: hoofs.append(len(m.v)); hoofs.append(len(m.v) + 1); top = up_(top); foot = foot + (v3(0, buck[1], buck[2]) if f < 0 else 0)
        if anim == "lie": foot = v3(-sx * F * .95, y(f + (4 if f > 0 else 2)), 1.0); knee = v3(-sx * F * 1.0, y(f + (6.5 if f > 0 else 6)), 1.8)
        else: far = z * .44 if kind == "sheep" else np.linalg.norm(top - foot) * .515; knee, foot = body.bend(top, foot, far, far, v3(0, -1 if f > 0 else 1, .1))
        if anim == "kneel":
            w = fold(f); far = np.linalg.norm(v3(0, 0, q["back"] - F * 1.05 - 1.1)) * .515; stand = v3(-sx * F * .52, y(f), 1.1); laid = v3(-sx * F * .95, y(f + (4 if f > 0 else 2)), 1.0); foot = stand * (1 - w) + laid * w
            d_ = max(.5, np.linalg.norm(top - foot)); knee = body.bend(top, foot, far, far, v3(0, -1 if f > 0 else 1, .1))[0] if d_ < far * 1.98 else (top + foot) * .5; knee = knee * (1 - w) + v3(-sx * F * 1.0, y(f + (6.5 if f > 0 else 6)), 1.8) * w; knee[2] = max(1.6, knee[2])
        c = fur if sx > 0 else tone(fur, -.14); m.tube([top, knee, foot], [q["leg"] * 2.0 if f < 0 else q["leg"] * 1.7, q["leg"] * 1.1, q["leg"]], c, (LEG_R, LEG_L, ARM_R, ARM_L)[i], n=10); line(m, [foot + v3(0, 0, .5), foot - v3(0, .6, .7)], [q["leg"] * 1.15, q["leg"] * 1.3], rgb(q["hoof"]) if "hoof" in q else dark, (LEG_R, LEG_L, ARM_R, ARM_L)[i])
    if buck: legs_ = set(hoofs)
    nf, nu = q["neck"]; base = v3(0, y(L * .9), z - F * .7); nod = .8 * sin(a if not walk else 2 * a); head = base + v3(0, y(nf), nu + nod)
    if graze: head = base + v3(0, y(nf + 2.5), -z * .55 + 1.2 * abs(sin(a)))
    if anim == "bray": cry = [0, .6, 1, .8, 1, .8, 1, .5][k % 8]; head = base + v3(0, y(nf + 2.6 * cry), nu + 1.4 * cry + .5 * (k % 2) * cry)
    if anim == "paw": head = head + v3(1.1 * sin(2 * a), y(1.0), -1.6 * abs(sin(a)))
    mid = (base + head) * .5 + (v3(0, y(1.5), -4.5) if kind == "camel" and not graze else v3(0, 0, 0)); m.tube([base, mid, head], [F * .66, F * (.46 if kind != "sheep" else .7), q["head"] * .9], fur, HEAD, n=14)
    fr = unit(v3(0, -1, -.35 if anim != "bray" else .55 * cry - .2)) if not graze else unit(v3(0, -1, -1.4)); side = v3(1, 0, 0); up = np.cross(fr, side) * (1 if np.cross(fr, side)[2] > 0 else -1); H_ = lambda x, f, u: head + side * -x + fr * f + up * u
    face = fur if kind != "sheep" else rgb("5a463c")
    m.tube([H_(0, -1.5, 0), H_(0, 1, .2), H_(0, q["muzzle"] * .75, -.3), H_(0, q["muzzle"] * 1.15, -.5)], [q["head"], q["head"] * 1.04, q["head"] * .72, q["head"] * .62], np.array([face, face, belly if kind != "sheep" else face, belly if kind != "sheep" else face]), HEAD, n=12)
    if anim == "bray" or anim == "graze" and bare:      # нижняя губа: орёт или жуёт
        open_ = 2.6 * cry if anim == "bray" else .5 + .5 * sin(2 * a); m.tube([H_(0, .6, -1.6), H_(0, q["muzzle"] * .95, -1.8 - open_)], [q["head"] * .55, q["head"] * .42], belly, HEAD, n=9)
        if anim == "bray" and cry > .4: line(m, [H_(0, q["muzzle"] * .5, -1.2), H_(0, q["muzzle"] * 1.1, -1.0 - open_ * .55)], [1.0, .8], rgb("b04a4a"), GEAR, n=6)
    for s in (1, -1):
        m.ball(H_(s * q["head"] * .86, 1.4, .9), (.95, 1.05, 1.2), INK, GLOW, n=7); m.ball(H_(s * (q["head"] * .86 + .55), 1.7, 1.3), (.4, .4, .45), rgb("fff6e0"), GLOW, n=5); m.ball(H_(s * .9, q["muzzle"] * 1.6, -.2), (.4, .4, .4), dark, HAIRS, n=5)
        e = q["ears"]; swing = .5 * sin(a + s)
        ear = [H_(s * q["head"] * .5, -1.2, q["head"] * .7), H_(s * (q["head"] * .7 + e * .18), -2.0 + swing, q["head"] * .7 + e * .6), H_(s * (q["head"] * .8 + e * .22), -2.2 + swing, q["head"] * .7 + e)] if kind != "sheep" else [H_(s * q["head"] * .8, -.6, 1), H_(s * (q["head"] + 2.4), -1, -.4)]
        m.tube(ear, [1.3, 1.7, .3] if kind != "sheep" else [1.3, .7], np.array([face, face, dark] if kind != "sheep" else [face, face]), HAT, n=8, flat=.6)
    if kind == "donkey":
        for i in range(6): p0 = base * (1 - i / 5) + head * (i / 5); line(m, [p0 + v3(0, 1.6, 2.4), p0 + v3(0, 2.6, 4.8)], [1.3, .4], dark, HAIRS, n=6)
        line(m, [v3(0, y(-L - 2), z - F * .8), v3(.8 * sin(a), y(-L - 4), z - F * 1.6), v3(1.6 * sin(a), y(-L - 4), z - F * 2.6)], [1.0, .7, 1.6], np.array([fur, fur, dark]), TAIL_)
        if bare: yard_donkey(m, z, F, L, y, dark)
        if not bare: m.tube([v3(0, y(3.4), z + .5), v3(0, y(0), z + .9), v3(0, y(-3.4), z + .5)], [4.4, 5.2, 4.4], rgb("a8323c"), SASH, side=v3(1, 0, 0), flat=.42, n=14)      # попона
        for s in () if bare else (1, -1):
            for f in (-2.6, 0, 2.6): m.ball(v3(s * 5.0, y(f), z - 1.4), (.8, .9, 1.0), GOLD, GEAR, n=6)
            if anim in ("walk", "idle", "ride", "wait", "kick"): m.ball(v3(s * (F + 2.4), y(-4.4), z - F * .95), (3.0, 3.6, 3.8), rgb("b98a4e"), POUCH_, n=10); line(m, [v3(s * (F + 2.4), y(-7.4), z - 2.4), v3(s * (F + 2.4), y(-1.6), z - 2.4)], .8, rgb("6a4424"), GEAR, n=6)
    if buck:
        for i in range(len(m.v)):
            if i not in legs_: m.v[i] = (m.v[i] - axis) @ heave.T + axis; m.n[i] = m.n[i] @ heave.T
    if kind == "horse":
        for i in range(8): p0 = base * (1 - i / 7) + head * (i / 7); line(m, [p0 + v3(0, 2.0, 2.0), p0 + v3(.9, 3.4 + .4 * sin(a + i), 3.6), p0 + v3(2.8, 4.0 + .5 * sin(a + i), .2)], [1.7, 1.5, .4], dark, HAIRS, n=7)
        line(m, [H_(0, 0, q["head"]), H_(.4, 2.6, q["head"] * .9), H_(.2, 4.4, q["head"] * .4)], [1.3, 1.2, .3], dark, HAIRS, n=6)
        line(m, [H_(0, 2.4, 2.9), H_(0, 5.6, 2.2)], [.9, .6], rgb("f0e6d8"), GEAR, n=6)
        line(m, [v3(0, y(-L - 1.4), z - F * .5), v3(1.0 * sin(a), y(-L - 4.6), z - F * 1.1), v3(1.8 * sin(a), y(-L - 5.4), z - F * 2.4), v3(2.4 * sin(a), y(-L - 4.8), z - F * 3.3)], [1.4, 2.0, 2.2, .5], dark, TAIL_)
        if not bare: m.tube([v3(0, y(3.6), z + .4), v3(0, y(0), z + .8), v3(0, y(-4.2), z + .4)], [4.6, 5.4, 4.6], np.array([rgb("1f6f78"), rgb("2f8f9a"), rgb("1f6f78")]), SASH, side=v3(1, 0, 0), flat=.42, n=14)
        if not bare: m.ball(v3(0, y(.4), z + 2.0), (3.0, 3.8, 1.3), rgb("7a3f24"), GEAR, n=10)
        for s in () if bare else (1, -1):
            for f in (-3.4, 0, 3.0): m.ball(v3(s * 5.2, y(f), z - 1.6), (.8, .9, 1.0), GOLD, GEAR, n=6)
            m.ball(v3(s * (F + 2.6), y(-5.2), z - F * .9), (3.0, 4.0, 4.2), rgb("a8323c"), POUCH_, n=10); line(m, [v3(s * (F + 2.6), y(-8.6), z - 2.2), v3(s * (F + 2.6), y(-1.8), z - 2.2)], .8, rgb("6a4424"), GEAR, n=6)
        line(m, [H_(4.0 * sin(u), q["muzzle"] * .62, 3.3 * cos(u)) for u in np.linspace(0, 2 * pi, 15)], .5, rgb("a8323c"), GEAR, cap=False, n=6)
    if kind == "camel":
        if "load" in anim or "cut" in anim or "rest" in anim:                  # вьюки: цвет ткани как у каравана (caravan.gd, cloth)
            c = LOADS[int(anim[-1])]
            for s in (1, -1):
                if "cut" in anim and s < 0:                      # срезан тюк с этого бока: висят концы верёвок (karvon.gd)
                    for f, lng in ((3, 7.0), (-6, 9.5)):
                        line(m, [v3(-5.6, y(f), z + 2.0), v3(-8.6, y(f + .8 * sin(a)), z - 4.0), v3(-8.8, y(f + 1.8 * sin(a)), z - 4.0 - lng)], [.8, .7, .45], rgb("e8d2a0"), GEAR, cap=False, n=6)
                    continue
                m.tube([v3(s * 9.6, y(5), z - 3.4), v3(s * 10.4, y(-1.5), z - 3.8), v3(s * 9.6, y(-8), z - 3.4)], [4.2, 5.6, 4.2], c, ARM_R if s > 0 else ARM_L, n=12)
                for f in (3, -6): line(m, [v3(s * (10 + 5.8 * cos(u)), y(f), z - 3.6 + 5.8 * sin(u)) for u in np.linspace(0, 2 * pi, 15)], .6, rgb("d8c08a"), GEAR, cap=False, n=6)
            m.tube([v3(-6, y(-1.5), z + 11), v3(0, y(-1.5), z + 11.8), v3(6, y(-1.5), z + 11)], [3.2, 4.2, 3.2], tone(c, .14), HAT, n=12)
        bare and m.ball(v3(0, y(-1.5), z - 1.2), (5.8, 9.2, 5.0), fur, TORSO, n=14)
        m.ball(v3(0, y(-1.5), z + 1.0), (5.0, 6.4, 6.2), tone(fur, -.03) if not bare else fur, TORSO, n=12); m.ball(v3(0, y(-1.5), z + 5.6), (2.8, 3.4, 2.4), dark, HAIRS, n=9)
        if not bare: m.tube([v3(0, y(4.5), z + 1.2), v3(0, y(-1.5), z + 3.6), v3(0, y(-7.5), z + 1.0)], [6.6, 7.4, 6.6], np.array([rgb("a8323c"), rgb("c8482e"), rgb("a8323c")]), SASH, side=v3(1, 0, 0), flat=.52, n=16)
        for s in () if bare else (1, -1):
            for f in (4, 0, -4, -7): m.ball(v3(s * 7.0, y(f), z - .4), (.9, 1.0, 1.5), GOLD if f % 8 else rgb("2f8f9a"), GEAR, n=6)
        line(m, [v3(0, y(-L - 2), z - F * .7), v3(sin(a), y(-L - 3.6), z - F * 1.8)], [1.1, 1.5], np.array([fur, dark]), TAIL_); m.ball(head * .45 + base * .55 + v3(0, y(1), -4.4), (2.4, 2.4, 3.2), dark, HAIRS, n=8)
        line(m, [H_(4.0 * sin(u), q["muzzle"] * .55, 3.4 * cos(u)) for u in np.linspace(0, 2 * pi, 15)], .5, rgb("a8323c"), GEAR, cap=False, n=6)
    if kind == "sheep":
        rng = np.random.default_rng(3)
        for i in range(70):
            u = rng.random(3); f = (u[0] * 2 - 1) * L * 1.05; b = (u[1] * 1.5 - .25) * pi; r = F * (1.0 - .25 * (f / L) ** 2)
            m.ball(v3(r * cos(b), y(f), z - F + r * sin(b) * .95), (1.9 + u[2],) * 3, tone(fur, .10 * (i % 3) - .08), HAIRS, n=6)
        m.ball(head + v3(0, .8, 2.6), (2.8, 2.4, 2.2), fur, HAIRS, n=8)
    if kind in ("goat", "goatw"):
        for s in (1, -1):                                             # рога серпом назад, борода
            line(m, [H_(s * 1.2, -.4, 2.2), H_(s * 1.8, -1.6, 5.4), H_(s * 2.8, -4.4, 7.0), H_(s * 3.6, -6.6, 5.8)], [1.15, 1.0, .75, .3], rgb("d8c49a"), HAT, n=8)
        line(m, [H_(0, q["muzzle"] * .8, -2.0), H_(0, q["muzzle"] * .7, -4.2), H_(0, q["muzzle"] * .55 + .4 * sin(a), -6.4)], [1.2, .9, .2], belly, HAIRS, n=7)
        line(m, [H_(0, .6, 3.0), H_(0, q["muzzle"] * .9, 1.6)], [.9, .6], belly, GEAR, n=6)
        for i in range(26):                                           # длинная шерсть по бокам
            f = -L + 2 * L * (i % 13) / 12; s = 1 if i < 13 else -1; p0 = v3(s * F * .8, y(f), z - F * 1.1); line(m, [p0, p0 + v3(s * .5, .3 * sin(a + i), -3.6 - (i % 3) * .5)], [1.3, .3], tone(fur, -.10 + .09 * (i % 3)), HAIRS, n=5)
        line(m, [v3(0, y(-L - 1), z - F * .5), v3(.5 * sin(a), y(-L - 2.6), z + 1.2)], [1.2, .5], dark, TAIL_)
        for s in (1, -1): m.ball(v3(s * 1.2, y(-L * .5), z - F * 2.05), (1.2, 1.4, 1.4), rgb("d8a090"), GEAR, n=7)
    if kind == "cow":
        for s in (1, -1):
            line(m, [H_(s * 2.6, -.8, 3.4), H_(s * 5.2, -.6, 5.0), H_(s * 6.2, .6, 7.6)], [1.3, 1.05, .35], rgb("e6d8b4"), HAT, n=8)
        for sx, f, u, w in ((1, 5, .3, 4.2), (1, -4, .75, 4.8), (-1, 1, .4, 5.0), (-1, -8, .8, 3.8), (1, -9.5, .2, 3.0), (-1, 8.5, .8, 3.0)):   # белые пятна
            b = u * pi / 2; m.ball(v3(sx * F * .62 * cos(b), y(f), z - F + F * .66 * sin(b)), (3.2, w, 3.4), belly, TORSO, n=12)
        line(m, [H_(0, 1.2, q["head"] * .92), H_(0, q["muzzle"] * .9, q["head"] * .5)], [1.7, 1.1], belly, GEAR, n=7)
        m.ball(H_(0, q["muzzle"] * 1.35, -.6), (2.7, 1.5, 2.1), rgb("d8a090"), GEAR, n=9)
        m.ball(v3(0, y(-L * .52), z - F * 2.0), (3.6, 3.8, 2.8), rgb("e0a898"), POUCH_, n=10)
        for s in (1, -1):
            for f in (-1.4, 1.4): line(m, [v3(s * 1.6, y(-L * .52 + f), z - F * 2.3), v3(s * 1.7, y(-L * .52 + f), z - F * 2.3 - 1.8)], [.75, .5], rgb("c88878"), POUCH_, n=6)
        line(m, [v3(0, y(-L - 1.6), z - F * .35), v3(.8 * sin(a), y(-L - 3.4), z - F * .9), v3(2.2 * sin(a), y(-L - 3.6), z - F * 2.0)], [1.0, .7, .6], fur, TAIL_)
        m.ball(v3(2.4 * sin(a), y(-L - 3.6), z - F * 2.3), (1.2, 1.2, 2.0), dark, TAIL_, n=7)
        line(m, [base * .55 + head * .45 + v3(F * .56 * sin(u), 0, F * .56 * cos(u)) for u in np.linspace(0, 2 * pi, 15)], .55, rgb("1f6f78"), SASH, cap=False, n=6)
        m.ball(base * .55 + head * .45 + v3(0, y(1.4), -F * .72), (1.3, 1.1, 1.6), GOLD, SASH, n=8)
    if anim in ("ride", "wait"):                                      # старик верхом
        import people
        p = moves.base(); p.update(pz=z - 17 + 2.0, lean=.06 + .02 * sin(a * 2), nod=.03 * sin(a), foot_r=(7.4, 1.5, z - 12, .1), foot_l=(-7.4, 1.5, z - 12, .1), splay=3.0, hand_r=(3.4, 8.2, -7.0), hand_l=(-3.4, 8.2, -7.4), blink=k == n - 1, sway=.4 * sin(a)); p["mount"] = True
        r, _, fc = people.build(p, "elder"); small = .78; fit = lambda q: (q - v3(0, 0, z)) * small + v3(0, 1.5, z + .6); m.v += [fit(r[0])]; m.n += [r[1]]; m.c += [r[2]]; m.i += [r[3]]; m.f += [r[4] + m.k]; m.k += len(r[0])
        for s, (e, d) in zip((1, -1), fc["eyes"]): m.ball(fit(e) + v3(0, -.8, 0), (1.0, .7, 1.35 if k != n - 1 else .3), INK, GLOW, n=6); m.ball(fit(e) + v3(.3, -1.5, .4), (.35, .3, .4), rgb("fff6e0"), GLOW, n=5)
    return m
def yard_donkey(m, z, F, L, y, dark):
    """тёмный ремень по хребту и крест на плечах, как у настоящих ослов"""
    line(m, [v3(0, y(f), z + d) for f, d in ((L * .9, .1), (L * .4, .25), (0, -.25), (-L * .5, .2), (-L * .95, -.5))], .75, dark, HAIRS, n=6)
    line(m, [v3(F * 1.0 * sin(u), y(L * .5), z - F + F * 1.03 * cos(u)) for u in np.linspace(-1.15, 1.15, 9)], .7, dark, HAIRS, n=6)
LOADS = [rgb("b8343a"),rgb("e08a2a"),rgb("8a2432"),rgb("2a7f86"),rgb("4a6a94"),rgb("5a3f86")]
TAIL_, POUCH_ = body.TAIL, body.POUCH
def kite(anim, t, k, n):
    """змей: ромб из бумаги с дутым узором, хвост из бантиков"""
    a = 2 * pi * k / n; m = Mesh(); pts = [v3(0, 0, 62), v3(-13, 1.5 * sin(a), 47), v3(0, 0, 24), v3(13, 1.5 * sin(a + 2), 47)]; mid = v3(0, -1.5, 46); cols = [rgb("e8483c"), rgb("f6c84a"), rgb("2f9fa8"), rgb("f4efe2")]
    for i in range(4):
        p0, p1 = pts[i], pts[(i + 1) % 4]; m.grid(np.array([[mid, mid, mid, mid], [p0, p1, p1 + v3(0, 1, 0), p0 + v3(0, 1, 0)]]), cols[i], (TORSO, SASH, GEAR, HAT)[i])
    for p0, p1 in ((pts[0], pts[2]), (pts[1], pts[3])): line(m, [p0 + v3(0, -2, 0), p1 + v3(0, -2, 0)], .7, rgb("7a4a2a"), HAIRS, n=6)
    m.ball(mid + v3(0, -2, 0), (3.6, .8, 3.6), rgb("f4efe2"), HEAD, n=10); m.ball(mid + v3(0, -3, 0), (1.7, .6, 1.7), rgb("26386a"), HAIRS, n=8)
    tail = [v3(3.4 * sin(a + s * 1.3) * (s / 6), 0, 24 - s * 3.7) for s in range(7)]; line(m, tail, .55, rgb("f4efe2"), LEG_R, n=6)
    for i, p0 in enumerate(tail[1:]): c = cols[i % 3]; line(m, [p0 + v3(-2.6, 0, 1.2), p0, p0 + v3(2.6, 0, -1.2)], [1.3, .5, 1.3], c, ARM_R if i % 2 else ARM_L, n=7)
    return m
def golem(anim, t, k, n): return brick.golem(anim, t, k, n)
def donkey(anim, t, k, n): return beast("donkey", anim, t, k, n)
def horse(anim, t, k, n): return beast("horse", anim, t, k, n)
def camel(anim, t, k, n): return beast("camel", anim, t, k, n)
def sheep(anim, t, k, n): return beast("sheep", anim, t, k, n)

def bird(cock, anim, t, k, n):
    """курица и петух: круглое тело, хвост веером, гребень; клюёт, ходит, стоит"""
    a = 2 * pi * k / n; m = Mesh(); walk = anim == "walk"; dip = [0, .5, 1, 1, .85, .3][k % 6] if anim == "peck" else 0.0
    fur, wing, tail = (rgb("b8482c"), rgb("7a2a22"), rgb("1f5a50")) if cock else (rgb("f0e2c6"), rgb("cfa878"), rgb("e2cba0")); red = rgb("d8302c"); leg = rgb("e8a838")
    z = 6.6 + (.4 * abs(sin(a)) if walk else .15 * sin(a)); big = 1.12 if cock else 1.0
    m.ball(v3(0, 0, z), (3.7 * big, 4.9 * big, 3.7 * big), fur, TORSO, n=14); m.ball(v3(0, -2.6, z + .4), (3.0 * big, 3.0, 3.3 * big), tone(fur, .10), TORSO, n=10)
    for s in (1, -1):
        m.ball(v3(s * 3.2 * big, .8, z + .4), (1.2, 3.5, 2.3), wing, ARM_R if s > 0 else ARM_L, n=9); line(m, [v3(s * 3.4 * big, 2.6, z + .4), v3(s * 3.0, 5.0, z + .8)], [1.2, .4], tone(wing, -.2), ARM_R if s > 0 else ARM_L, n=6)
        u = a + (0 if s > 0 else pi); st = v3(0, -2.4 * cos(u), max(0, -sin(u)) * 1.7) if walk else v3(0, 0, 0)
        foot = v3(s * 1.7, .4, .5) + st; line(m, [v3(s * 1.6, .4, z - 3.0), foot], [.8, .55], leg, LEG_R if s > 0 else LEG_L, n=6)
        for q in (-1, 0, 1): line(m, [foot, foot + v3(q * 1.1, -1.8 + abs(q) * .5, -.2)], [.5, .3], leg, LEG_R if s > 0 else LEG_L, n=5)
    for q in range(5 if cock else 3):                                 # хвост
        w = (q - (2 if cock else 1)) * .9; up = 7.0 if cock else 3.8
        line(m, [v3(w * .5, 3.6, z + 1.4), v3(w * 1.2, 6.2, z + up * .8), v3(w * 1.6, 8.0 + (1.6 if cock else 0), z + up * (.9 if cock else 1.05) + .3 * sin(a)), ] + ([v3(w * 1.8, 10.0, z + 2.4)] if cock else []), [1.5, 1.4, 1.0] + ([.3] if cock else []), tone(tail, .08 * (q % 2)), TAIL_, n=7)
    nk = v3(0, -3.6, z + 2.2); hd = nk + v3(0, -1.6, 4.4) * (1 - dip) + v3(0, -4.2, -6.0) * dip + v3(0, -.8 * sin(2 * a) if walk else 0, 0)
    m.tube([nk + v3(0, .8, -1.4), (nk + hd) * .5 + v3(0, -.5 * dip, 0), hd], [2.7, 2.0, 1.7], np.array([fur, rgb("eaa840") if cock else tone(fur, -.08), rgb("eaa840") if cock else fur]), HEAD, n=10); m.ball(hd, (1.8, 1.9, 1.8), rgb("d8702c") if cock else fur, HEAD, n=10)
    f = unit(v3(0, -1, -.1 - 1.6 * dip)); m.tube([hd + f * 1.3, hd + f * 3.6], [.95, .2], leg, GEAR, n=7)
    up = np.cross(v3(1, 0, 0), f); up = up if up[2] > 0 else -up
    for q in range(3): m.ball(hd + up * (2.0 + (.5 if q == 1 else 0)) + f * (1.0 - q * 1.1), (.55, .9, 1.1 * (1.3 if cock else 1)), red, HAT, n=6)
    m.ball(hd + f * 1.7 - up * 1.7, (.6, .6, 1.0), red, HAT, n=6)
    for s in (1, -1): m.ball(hd + v3(s * 1.5, 0, 0) + f * .5 + up * .4, (.5, .55, .6), INK, GLOW, n=6)
    return m
def goat(anim, t, k, n): return beast("goat", anim, t, k, n)
def goatw(anim, t, k, n): return beast("goatw", anim, t, k, n)
def rug(anim, t, k, n):
    """скатанный ковёр с человеком внутри: торчат сапоги; катится вперёд (-Y), roll — полный оборот по кругу"""
    m = Mesh(); a = -2 * pi * k / n if anim == "roll" else .35; r0 = 6.6; c = v3(0, 0, r0 + (.7 * abs(sin(a)) if anim == "roll" else 0)); T = rx(-a)
    red, blue, cream, gold = rgb("b8303a"), rgb("26406e"), rgb("f0e0bc"), rgb("e8ac48"); xs = np.linspace(-15.5, 15.5, 32); N = 40; q = np.linspace(0, 2 * pi, N, endpoint=False)
    def paint(i, j):
        x = xs[i]; e = 15.5 - abs(x)
        if j in (0, 1): return tone(blue, -.35)                       # край, где ковёр закатан
        if e < 1.6: return cream
        if e < 4: return blue if (j // 2) % 3 else gold
        if e < 5: return cream
        u, w = abs((x + 40) % 10 - 5), abs(j % 13.0 - 6.5)
        return cream if u + w * .8 < 1.5 else (blue if u + w * .8 < 3.4 else (gold if u + w * .8 < 4.3 else red))
    lump = lambda x: r0 * (1 + .06 * sin(x * .5) + (.10 if -9 < x < -3 else 0))
    m.grid(np.array([[c + T @ v3(x, lump(x) * cos(w), lump(x) * sin(w)) for w in q] for x in xs]), np.array([[paint(i, j) for j in range(N)] for i in range(32)]), TORSO)
    for s in (1, -1):                                                 # торцы: завиток
        g = lambda r, d: [c + T @ v3(s * (15.5 - d), r * cos(w), r * sin(w)) for w in q]
        m.grid(np.array([g(6.4, 0), g(5.0, .1), g(3.8, .1), g(2.6, .1), g(.2, .3)]), np.array([[x] * N for x in (cream, red, cream, tone(red, -.3), tone(red, -.5))]), SASH)
    for s in (1, -1):                                                 # сапоги носками врозь
        b = c + T @ v3(-16.5, s * 2.9, 0); e = c + T @ v3(-23, s * 3.3, 0); toe = T @ v3(-.5, s * 2.0, 5.0); m.tube([c + T @ v3(-14.5, s * 2.7, 0), b], [2.6, 2.4], rgb("e4d6b4"), GEAR, n=10); part = LEG_R if s > 0 else LEG_L; boot = rgb("8a4a2c")
        m.tube([b, e], [2.3, 2.2], boot, part, n=10); m.tube([b + T @ v3(-1.2, 0, 0), b + T @ v3(-2.4, 0, 0)], [2.8, 2.8], rgb("c08a4a"), part, cap=False, n=10)
        m.tube([e, e + toe * .55, e + toe], [2.4, 2.2, .9], boot, part, n=10); m.tube([e + T @ v3(-1.5, 0, -1), e + T @ v3(-1.5, 0, 0) + toe * .7], [1.4, 1.2], tone(boot, -.45), part, n=8)
    return m

def taz(anim, t, k, n):
    """медный таз в руках вора: 0 лежит на боку, 1 занесён, 2 вверх дном; ладони держат за край"""
    m = Mesh(); T = rx((1.5, .75, 0.0)[k]); people_().dome_basin(m, lambda x, y, z: v3(0, 0, 14) + T @ v3(x, -y, z - 6), GEAR, SASH); return m
def people_():
    import people; return people
def cow(anim, t, k, n): return beast("cow", anim, t, k, n)
def hen(anim, t, k, n): return bird(False, anim, t, k, n)
def cock(anim, t, k, n): return bird(True, anim, t, k, n)

ONE = {"heap": 0, "cold": 0, "jug": 0, "sleep": 90, "soar": 0} | {"load%d" % q: 90 for q in range(6)}                               # снято с одной стороны
# вид: (кто строит, увеличение, ширина, высота, земля, стороны, {движение: кадров})
MOBS = {
    "bones": (bones, 1.0, 96, 78, 7, FIVE, {"walk": 12, "idle": 8, "slash": 9, "rise": 6, "heap": 2}),
    "spark": (spark, 1.0, 62, 72, 6, FIVE, {"idle": 8, "cast": 4}),
    "calf": (dev, 1.42, 128, 112, 17, FIVE, {"walk": 12, "idle": 6, "dash": 12, "aim": 4, "lift": 9, "dizzy": 6, "drink": 5, "sleep": 6, "fall": 4}),
    "dev": (dev, 2.35, 208, 184, 28, FIVE, {"walk": 12, "idle": 6, "dash": 12, "aim": 4, "lift": 9, "dizzy": 6, "drink": 5, "sleep": 6, "fall": 4}),
    "golem": (golem, 2.0, 184, 180, 38, FIVE, brick.MOVES),
    "marid": (marid, 1.75, 116, 136, 8, FIVE, {"idle": 8, "cast": 8, "jug": 6}),
    "jinn": (jinn, 1.6, 104, 124, 6, ["down"], {"idle": 8, "cast": 8, "tired": 8}),
    "donkey": (donkey, 1.32, 96, 100, 10, FIVE, {"walk": 8, "idle": 6, "ride": 8, "wait": 6, "kick": 8}),
    "horse": (horse, 1.18, 96, 100, 12, FIVE, {"walk": 8, "idle": 6}),
    "camel": (camel, 1.12, 84, 84, 14, FIVE, {"walk": 8, "idle": 6, "lie": 6} | {"load%d" % q: 4 for q in range(6)} | {"walkload%d" % q: 8 for q in range(6)} | {"cut1": 4, "walkcut1": 8, "rest0": 4, "rest1": 4, "rest3": 4}),
    "sheep": (sheep, 1.0, 44, 40, 7, FIVE, {"walk": 8, "idle": 4, "graze": 6}),
    "goat": (goat, 1.1, 56, 56, 9, FIVE, {"walk": 8, "idle": 4, "graze": 6}),
    "goatw": (goatw, 1.1, 56, 56, 9, FIVE, {"walk": 8, "idle": 4, "graze": 6}),
    "cow": (cow, 1.16, 92, 76, 12, FIVE, {"walk": 8, "idle": 6, "graze": 6}),
    "rug": (rug, 1.0, 72, 56, 14, FIVE, {"roll": 6, "lie": 1}),
    "taz": (taz, 1.0, 40, 44, 6, FIVE, {"hold": 3}),
    "hen": (hen, 1.0, 32, 32, 6, FIVE, {"walk": 8, "idle": 4, "peck": 6}),
    "cock": (cock, 1.0, 36, 36, 6, FIVE, {"walk": 8, "idle": 4, "peck": 6}),
    "owl": (beasts.owl, 1.24, 304, 176, 24, FIVE, beasts.OWL),
    "buran": (beasts.buran, 1.42, 296, 196, 34, FIVE, beasts.BURAN),
    "captive": (captive.captive, 1.55, 380, 316, 88, FIVE, captive.CAPTIVE),
    "ajdaha": (ajdaha.ajdaha, 1.75, 284, 272, 72, FIVE, ajdaha.AJDAHA),
    "demon": (demon.demon, 1.85, 416, 336, 34, FIVE, demon.DEMON),
    "arena": (arena.arena, 1.25, 120, 124, 18, ["down"], arena.ARENA),
    "knight": (knight.knight, 1.7, 264, 232, 44, FIVE, knight.KNIGHT),
    "ajseg": (ajdaha.trunk, 1.75, 76, 72, 20, [q * 22.5 for q in range(16)], ajdaha.TRUNK),
    "zulmat": (zulmat.zulmat, 1.62, 336, 256, 44, FIVE, zulmat.ZULMAT),
    "hound": (beasts.hound, 1.3, 248, 204, 44, FIVE, beasts.MOVES),
    "drummer": (lambda anim, t, k, n: bones(anim, t, k, n, "drum"), 1.0, 96, 78, 7, FIVE, {"walk": 12, "idle": 8, "beat": 8}),
    "bat": (depths.bat, 1.0, 76, 60, 8, FIVE, {"fly": 6, "swoop": 4}),
    "beetle": (depths.beetle, 1.0, 72, 60, 8, FIVE, {"walk": 8, "curl": 4, "roll": 8, "flip": 6}),
    "ghoul": (depths.ghoul, 1.12, 96, 84, 10, FIVE, {"walk": 12, "idle": 6, "claw": 8, "rise": 7}),
    "spider": (depths.spider, 1.0, 104, 72, 14, FIVE, {"walk": 8, "idle": 6, "spit": 5, "leap": 4}),
    "ajina": (depths.ajina, 1.08, 84, 88, 8, FIVE, {"stand": 1, "run": 8, "strike": 8, "melt": 6}),
    "kite": (kite, .8, 40, 60, 5, ["down"], {"soar": 8}),
}

import yard_beasts
MOBS.update({q: (w[0], w[1], w[2], w[3], w[4], FIVE, w[5]) for q, w in yard_beasts.BEASTS.items()})
MOBS.update({
    "donkey_s": (lambda *w: beast("donkey_s", *w), 1.32, 96, 100, 10, FIVE, {"walk": 8, "idle": 6}),
    "horse_s": (lambda *w: beast("horse_s", *w), 1.18, 96, 100, 12, FIVE, {"walk": 8, "idle": 6}),
    "camel_s": (lambda *w: beast("camel_s", *w), 1.12, 84, 84, 14, FIVE, {"walk": 8, "idle": 6}),
    "donkey_f": (lambda *w: beast("donkey_f", *w), 1.32, 96, 100, 18, FIVE, {"walk": 8, "idle": 6, "graze": 6, "bray": 8}),
    "horse_f": (lambda *w: beast("horse_f", *w), 1.18, 96, 100, 18, FIVE, {"walk": 8, "idle": 6, "graze": 6, "paw": 8}),
    "camel_f": (lambda *w: beast("camel_f", *w), 1.12, 100, 96, 20, FIVE, {"walk": 8, "idle": 6, "graze": 6, "lie": 6, "kneel": 8}),
})

# Два отдельных яруса после привала Марида.
import realms
MOBS.update({
    "irbis": (realms.irbis, 2.45, 268, 208, 43, FIVE, {"idle":8, "walk":12, "rake":16, "bound":16, "howl":12, "spent":8}),
    "frostwing": (realms.tern, 1.27, 122, 124, 22, FIVE, {"fly":10,"fan":16,"dive":8}),
    "quill": (realms.quill, 1.38, 110, 82, 16, FIVE, {"idle":8,"walk":10,"salvo":16}),
    "gaoler": (realms.gaoler, 1.48, 192, 122, 28, FIVE, {"idle":8,"walk":12,"whip":16}),
    "cinder": (realms.cinder, 1.22, 136, 74, 26, FIVE, {"idle":8,"walk":10,"lash":16}),
    "ashshah": (realms.shah, 2.15, 310, 226, 38, FIVE, {"idle":8, "walk":12, "sunder":16, "reap":16, "brand":14, "kneel":10}),
})
