# Новые звери для комнаты животных: гусь, фазан и кролик. Осёл, лошадь и верблюд без сбруи: mobs.beast с хвостом «_f» в имени.
import numpy as np
from math import sin, cos, pi
import body
from body import Mesh, rgb, unit, v3, INK, HEAD, HAIRS, TORSO, SASH, ARM_R, ARM_L, LEG_R, LEG_L
from people import tone, HAT, BEARD, GEAR
GLOW, TAIL_ = 15, body.TAIL
def line(m, pts, r, c, part, n=8, **kw): m.tube(pts, r if isinstance(r, (list, tuple)) else [r] * len(pts), c, part, n=n, **kw)
def mix(row, k): return row[k % len(row)]
def curve(a, b, c, n=7): return [a * (1 - t) ** 2 + b * 2 * t * (1 - t) + c * t * t for t in np.linspace(0, 1, n)]
def legs(m, a, walk, z, half, col, wide, long, lift, web):
    for s in (1, -1):
        u = a + (0 if s > 0 else pi); st = v3(0, -long * cos(u), max(0, -sin(u)) * lift) if walk else v3(0, 0, 0); part = LEG_R if s > 0 else LEG_L
        foot = v3(s * half, .2, .6) + st; knee = (v3(s * half, .8, z * .55) + foot) * .5 + v3(0, .8, .4)
        line(m, [v3(s * half * .9, .8, z * .62), knee, foot], [wide * 1.5, wide, wide * .8], col, part, n=6)
        tip = [foot + v3(q * (1.7 if web else 1.2), -(3.0 if web else 2.1) + abs(q) * .6, -.25) for q in (-1, 0, 1)]
        for p in tip: line(m, [foot, p], [wide * .75, wide * .5], col, part, n=5)
        if web: m.ball(foot + v3(0, -1.6, -.2), (1.5, 1.5, .35), col, part, n=7)
        line(m, [foot, foot + v3(0, 1.1, -.1)], [wide * .6, wide * .35], col, part, n=5)
def eyes(m, hd, f, up, x, r, lid=False):
    for s in (1, -1):
        m.ball(hd + v3(s * x, 0, 0) + f * .5 + up * .35, (r, r * 1.1, r * (.25 if lid else 1.2)), INK, GLOW, n=6)
def axes(d): f = unit(d); up = np.cross(v3(1, 0, 0), f); return f, (up if up[2] > 0 or abs(up[2]) < .2 and up[1] < 0 else -up)

def goose(anim, t, k, n):
    """гусь: низкая тяжёлая лодка, длинная шея; щиплет траву, вперевалку идёт, шипит и бьёт крыльями"""
    a = 2 * pi * k / n; m = Mesh(); walk = anim == "walk"; hiss = anim == "hiss"
    dip = [0, .55, 1, .92, 1, .92, 1, .5][k % 8] if anim == "peck" else 0.0
    white, grey, wing, org = rgb("f6f2e6"), rgb("8e8478"), rgb("a89c8c"), rgb("ee8a2c"); rock = .55 * sin(a) if walk else 0.0
    z = 8.8 + (.35 * abs(cos(a)) if walk else .15 * sin(a)); c = lambda x, y, u: v3(x + rock * (u + 3) * .10, y, z + u)
    legs(m, a, walk, z, 2.1, org, .85, 2.6, 2.0, True)
    m.tube([c(0, 7.6, 1.6), c(0, 4.6, .4), c(0, 0, -.4), c(0, -4.6, .2), c(0, -6.6, 1.4)], [1.6, 4.0, 5.1, 4.4, 2.4], np.array([white, white, white, white, white]), TORSO, side=v3(1, 0, 0), n=16)
    m.ball(c(0, .6, -2.4), (4.0, 5.6, 2.9), white, TORSO, n=12)
    for q in (-1, 0, 1): line(m, [c(q * .9, 6.0, 1.8), c(q * 1.7, 10.0, 3.5 + .3 * sin(a * 2 + q))], [1.7, .7], tone(white, -.04 * abs(q)), TAIL_, n=7)
    beat = (.75 + .45 * sin(2 * a)) if hiss else 0.0
    for s in (1, -1):
        part = ARM_R if s > 0 else ARM_L
        if hiss:                                                       # крылья подняты и бьют
            root = c(s * 3.6, -1.8, 2.4); el = root + v3(s * 5.6, .8, 3.0 + 4.4 * beat); tip = el + v3(s * 5.2, 4.2, 2.6 * beat - .6)
            line(m, [root, el, tip], [1.7, 1.5, .7], grey, part, n=8)
            for q in range(9):                                         # перья свисают с руки: крыло широкое с любой стороны
                w = q / 8; p = root * (1 - w * 2) + el * w * 2 if w < .5 else el * (2 - w * 2) + tip * (w * 2 - 1)
                line(m, [p, p + v3(s * (.3 + 1.6 * w), 2.2, -3.0 + 1.2 * w), p + v3(s * (.5 + 2.6 * w), 3.4, -5.4 + 2.4 * w)], [1.2, 1.25, .6], np.array([grey, wing if q % 2 else tone(wing, .16), white]), part, n=6)
        else:
            m.ball(c(s * 4.1, .4, .6), (1.5, 5.0, 3.0), wing, part, n=11)
            for q in range(3): line(m, [c(s * 4.9, -1.4 + q * 1.5, 1.6 - q * 1.1), c(s * 4.3, 6.8 + q * -.3, 1.6 - q * .9)], [1.0, .45], (grey, tone(wing, .2), grey)[q], part, n=6)
    look = .5 * sin(a) if anim == "idle" else 0.0; nk = c(0, -5.0, 1.8)
    if hiss: hd = nk + v3(.5 * sin(a * 2), -9.6 - .9 * sin(2 * a), 2.6); bend = nk + v3(0, -4.4, 4.2); d = v3(0, -1, -.12)
    else:
        top = nk + v3(look, -1.6 - (.9 * sin(2 * a) if walk else 0), 10.6); low = nk + v3(.4 * sin(a * 2), -6.6, -8.4); hd = top * (1 - dip) + low * dip
        bend = nk + v3(0, -3.6, 4.6) * (1 - dip) + v3(0, -5.8, 1.8) * dip; d = v3(look * .4, -1, -.18) * (1 - dip) + v3(0, -.75, -1) * dip
    m.tube(curve(nk + v3(0, 1.6, -1.6), bend, hd), [3.2, 2.5, 2.0, 1.75, 1.65, 1.65, 1.7], np.array([white] * 7), HEAD, n=11)
    f, up = axes(d); m.ball(hd, (1.95, 2.3, 2.0), white, HEAD, n=11)
    gape = 1 if hiss else 0
    m.tube([hd + f * 1.5 + up * (.2 + .4 * gape), hd + f * 3.4 + up * (.05 + .7 * gape), hd + f * 4.9 + up * (-.3 + .7 * gape)], [1.35, 1.05, .6], org, GEAR, n=8, flat=.75); m.ball(hd + f * 1.8 + up * 1.4, (.9, .9, .9), org, GEAR, n=7)
    line(m, [hd + f * 1.5 - up * (.7 + .5 * gape), hd + f * 4.2 - up * (.9 + .9 * gape)], [.8, .45], tone(org, -.2), GEAR, n=6)
    if gape: line(m, [hd + f * 1.8 - up * .3, hd + f * 3.8 - up * .45], [.55, .3], rgb("c84a4a"), GEAR, n=5)
    eyes(m, hd, f, up, 1.55, .55, anim == "idle" and k == n - 1)
    return m

def pheasant(anim, t, k, n):
    """фазан: медная грудь, белое кольцо, зелёная голова, длинный полосатый хвост"""
    a = 2 * pi * k / n; m = Mesh(); walk = anim == "walk"; flap = anim == "flap"; dip = [0, .5, 1, 1, .85, .3][k % 6] if anim == "peck" else 0.0
    rust, gold, wing, green, red = rgb("b4562a"), rgb("dc9440"), rgb("8a5a34"), rgb("1f6a52"), rgb("d8302c"); leg = rgb("a89878"); z = 7.6 + (.45 * abs(sin(a)) if walk else .15 * sin(a)) + (1.0 if flap else 0)
    legs(m, a, walk, z, 1.7, leg, .6, 2.7, 2.0, False)
    pitch = .55 if flap else 0.0
    c = lambda x, y, u: v3(x, y * cos(pitch) + u * sin(pitch) * .4, z + u + -y * sin(pitch))
    m.tube([c(0, 5.4, .8), c(0, 2.6, .2), c(0, -.8, 0), c(0, -3.6, .6)], [1.9, 3.5, 4.0, 2.9], np.array([wing, gold, rust, rust]), TORSO, side=v3(1, 0, 0), n=15)
    for i in range(16):                                                # чешуйки на груди и боках
        s = 1 if i % 2 else -1; y = -2.8 + (i // 2) * .85; u = -.3 - (i % 3) * 1.0; m.ball(c(s * (3.5 - abs(u) * .30 - max(0, y) * .22), y, u), (.55, .6, .5), tone(rust, -.32), SASH, n=5)
    for s in (1, -1):
        part = ARM_R if s > 0 else ARM_L
        if flap:
            up_ = .9 + .7 * sin(2 * a); root = c(s * 3.0, -1.2, 2.0); el = root + v3(s * 4.4, .6, 1.2 + 3.4 * up_); tip = el + v3(s * 3.6, 2.4, 1.8 * up_ - 1.0)
            line(m, [root, el, tip], [1.5, 1.2, .5], wing, part, n=7)
            for q in range(8): w = q / 7; p = root * (1 - w * 2) + el * w * 2 if w < .5 else el * (2 - w * 2) + tip * (w * 2 - 1); line(m, [p, p + v3(s * (.2 + 1.0 * w), 1.6, -2.4 + .9 * w), p + v3(s * (.3 + 1.9 * w), 2.6, -4.3 + 1.9 * w)], [.95, 1.0, .45], np.array([wing, mix([gold, tone(wing, .12)], q), rgb("e8d8b0")]), part, n=6)
        else:
            m.ball(c(s * 3.3, .9, .6), (1.1, 3.8, 2.3), wing, part, n=9)
            for q in range(3): line(m, [c(s * 3.9, -1.0 + q, 1.6 - q * .9), c(s * 3.2, 5.2, 1.4 - q * .6)], [.75, .35], (gold, rgb("e8d8b0"), gold)[q], part, n=6)
    sway = .35 * sin(a)
    for q in (-2, -1, 1, 2, 0):                                       # хвост: среднее перо длиннее всех, поперёк тёмные полосы
        lng = 15.5 - abs(q) * 3.2; p0 = c(q * .35, 5.0, 1.0); p2 = c(q * 1.25 + sway * (1 if q == 0 else .6), 5.0 + lng, 2.0 + (1.2 if q == 0 else .4)); p1 = (p0 + p2) * .5 + v3(0, 0, 1.5)
        pts = curve(p0, p1, p2, 9); cols = np.array([tone(gold, -.05) if i % 3 else rgb("4a2e20") for i in range(9)]); line(m, pts, [1.35, 1.3, 1.25, 1.15, 1.05, .9, .75, .6, .3], cols, TAIL_, n=7, flat=.6, side=v3(1, 0, 0))
    nk = c(0, -3.0, 1.8); hd = nk + v3(0, -1.6, 5.2) * (1 - dip) + v3(0, -4.4, -6.6) * dip + (v3(0, -.9 * sin(2 * a), 0) if walk else v3(.35 * sin(a) if anim == "idle" else 0, 0, 0))
    m.tube([nk + v3(0, .8, -1.4), nk * .7 + hd * .3 + v3(0, -.3 * dip, 0), nk * .35 + hd * .65 + v3(0, -.5 * dip, 0), hd], [2.7, 2.0, 1.65, 1.6], np.array([rust, rust, green, green]), HEAD, n=11)
    w = nk * .62 + hd * .38; d_ = unit(hd - nk); s1 = v3(1, 0, 0); s2 = np.cross(d_, s1)
    line(m, [w + s1 * 1.95 * sin(u) + s2 * 1.95 * cos(u) for u in np.linspace(0, 2 * pi, 13)], .62, rgb("f8f4ea"), HAT, cap=False, n=6)
    f, up = axes(v3(0, -1, -.1 - 1.6 * dip)); m.ball(hd, (1.75, 1.95, 1.75), green, HEAD, n=10)
    m.tube([hd + f * 1.3, hd + f * 3.4 - up * .3], [.85, .2], rgb("e8d8a0"), GEAR, n=7)
    for s in (1, -1): m.ball(hd + v3(s * 1.25, 0, 0) + f * .75 + up * .05, (.75, 1.15, 1.15), red, GEAR, n=8)
    eyes(m, hd, f, up, 1.75, .45)
    return m

def rabbit(anim, t, k, n):
    """кролик: круглая спина, уши, белый хвостик; прыгает, жуёт, встаёт столбиком, умывается"""
    a = 2 * pi * k / n; m = Mesh(); fur, belly, inner = rgb("b49a80"), rgb("f2e8d8"), rgb("e0a898"); part = lambda s, f: ((ARM_R, ARM_L) if f else (LEG_R, LEG_L))[0 if s > 0 else 1]
    if anim == "walk":                                                 # прыжок: собрался, оттолкнулся, летит, сел на передние
        air = [0, .35, 1, 1, .55, .1, 0, 0][k % 8]; long = [-.2, .5, 1, .8, .3, -.1, -.5, -.4][k % 8]; tip = [.05, .38, .18, -.10, -.32, -.22, 0, .05][k % 8]; ear = [0, .5, 1, .9, .5, 0, -.2, 0][k % 8]
    else: air = long = ear = 0; tip = 0
    if anim in ("up", "wash"): _sit(m, anim, a, k, n, fur, belly, inner, part); return m
    z = 5.0 + air * 4.4 + (.12 * sin(a) if not air else 0); c = lambda x, y, u: v3(x, y * (1 + .10 * long), z + u - y * tip * .9)
    m.tube([c(0, 5.0, .3), c(0, 2.6, .9), c(0, -.6, .6), c(0, -3.4, .4)], [2.3, 4.1, 3.7, 2.6], fur, TORSO, side=v3(1, 0, 0), n=14); m.ball(c(0, .2, -1.7), (2.8, 4.2, 2.1), belly, TORSO, n=10)
    m.ball(c(0, 6.6, 1.2), (1.6, 1.4, 1.7), rgb("fffaf0"), TAIL_, n=9)
    for s in (1, -1):
        m.ball(c(s * 2.6, 2.6, -.7), (1.7, 2.9, 2.7), tone(fur, -.06), part(s, False), n=10)
        hip = c(s * 2.7, 3.0, -2.2); back = v3(s * 2.8, 2.2 + 4.8 * max(0, long) - 2.4 * max(0, -long), .8 + air * (1.6 + 1.2 * long)); line(m, [hip, back + v3(0, 1.2, .2), back + v3(0, -2.6, -.2 - air * .9)], [1.5, 1.05, .8], fur, part(s, False), n=8)
        sh = c(s * 1.7, -3.0, -1.4); fr = v3(s * 1.7, -3.7 - 3.2 * max(0, long) + 1.0 * max(0, -long), .7 + air * (2.6 if long > 0 else 1.0)); line(m, [sh, (sh + fr) * .5 + v3(0, .5, 0), fr, fr + v3(0, -1.0, -.1)], [1.3, 1.0, .85, .7], fur, part(s, True), n=8)
    eat = anim == "eat"; munch = .25 * sin(a * 2)
    hd = c(0, -5.4, 2.6) if not eat else c(0, -6.0, -.9 + (.3 * abs(sin(a * 2)))); _head(m, hd, v3(0, -1, -.15 if not eat else -.75), a, ear, fur, belly, inner, munch, anim == "idle" and k == n - 1)
    return m

def _head(m, hd, d, a, ear, fur, belly, inner, munch, lid):
    f, up = axes(d); m.ball(hd, (2.45, 2.9, 2.4), fur, HEAD, n=12); m.ball(hd + f * 1.9 - up * .7, (1.6, 1.4 + .15 * munch, 1.2 + munch * .4), belly, HEAD, n=9); m.ball(hd + f * 3.2 - up * .1, (.6, .4, .45), inner, GEAR, n=6)
    for s in (1, -1):
        tw = .5 * max(0, sin(a + s * .8)); lay = .35 + ear * .75
        p0 = hd - f * .8 + up * 1.7 + v3(s * 1.0, 0, 0); dr = unit(up * (1.25 - ear * .7) - f * lay + v3(s * (.30 + .12 * tw), 0, 0))
        m.tube([p0, p0 + dr * 2.6, p0 + dr * 5.2, p0 + dr * 6.6], [.9, 1.35, 1.1, .35], np.array([fur, fur, fur, tone(fur, -.35)]), HAT, n=8, flat=.55, side=v3(1, 0, 0))
        line(m, [p0 + dr * 1.2 + f * .55, p0 + dr * 4.8 + f * .45], [.65, .45], inner, SASH, n=6)
        m.ball(hd + v3(s * 2.25, 0, 0) + f * .8 + up * .5, (.7, .95, 1.05 if not lid else .25), INK, GLOW, n=7)
        if not lid: m.ball(hd + v3(s * 2.85, 0, 0) + f * 1.1 + up * .95, (.25, .32, .34), rgb("fff6e0"), GLOW, n=5)

def _sit(m, anim, a, k, n, fur, belly, inner, part):
    z = .12 * sin(a); m.tube([v3(0, 2.0, 2.6), v3(0, 1.4, 5.0), v3(0, .2, 8.4 + z), v3(0, -.8, 11.0 + z)], [3.6, 4.0, 3.1, 2.3], fur, TORSO, side=v3(1, 0, 0), n=14); m.ball(v3(0, -1.5, 6.2 + z), (2.5, 2.2, 4.0), belly, TORSO, n=11); m.ball(v3(0, 5.6, 2.6), (1.6, 1.4, 1.6), rgb("fffaf0"), TAIL_, n=9)
    rub = sin(a * 2)
    for s in (1, -1):
        m.ball(v3(s * 2.9, .6, 3.0), (1.6, 2.8, 2.7), tone(fur, -.06), part(s, False), n=10); line(m, [v3(s * 2.9, .6, 1.0), v3(s * 3.0, -3.0, .7)], [1.1, .85], fur, part(s, False), n=8)
        sh = v3(s * 2.0, -1.6, 9.0 + z); paw = v3(s * .9, -4.6, 7.4 + z + .2 * sin(a + s)) if anim == "up" else v3(s * (1.5 + .3 * rub), -4.9, 12.2 + s * rub * 1.3); line(m, [sh, (sh + paw) * .5 + v3(s * .7, -.4, -.9), paw], [1.15, .9, .8], fur, part(s, True), n=8)
    _head(m, v3(.4 * sin(a) if anim == "up" else 0, -1.9, 13.4 + z), v3(.3 * sin(a) if anim == "up" else 0, -1, -.05 if anim == "up" else -.35 - .12 * rub), a, 0 if anim == "up" else .35 + .2 * rub, fur, belly, inner, .2 * sin(a * 2), False)

BEASTS = {
    "goose": (goose, 1.0, 56, 48, 9, {"walk": 8, "idle": 6, "peck": 8, "hiss": 8}),
    "pheasant": (pheasant, 1.0, 60, 48, 14, {"walk": 8, "idle": 6, "peck": 6, "flap": 8}),
    "rabbit": (rabbit, 1.0, 40, 40, 8, {"walk": 8, "idle": 6, "eat": 6, "up": 6, "wash": 6}),
}
