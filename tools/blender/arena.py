# Вещи на аренах хозяев подземелья (arenas.gd): у рыцаря стойка с оружием, стяг, жаровня; у Аждахи яйца, рёбра, скорлупа; у марида раковина, коралл, факел с голубым огнём.
# Никакой архитектуры, только утварь и природа. Вперёд = -Y.
import numpy as np
from math import sin, cos, pi
from body import Mesh, rgb, unit, v3, rx, ry, rz, SASH
from beasts import tone, HAT, GEAR, GLOW
IRON, STEEL, KEEN, GOLD, OLD, WOOD, DARKW = map(rgb, ("3b4256", "6f7a94", "c4cee0", "e6ae45", "94602a", "8a5634", "5a3422"))
CLOTH, WINE, BONE, SHADE = map(rgb, ("9c2434", "5c1426", "e4d8b8", "a8966e"))
HOT, EMBER = v3(1, .951, .362), v3(1, .562, .14)

def arena(anim, t, k, n):
    m = Mesh()
    P = lambda *q: [v3(*p) for p in q]
    if anim == "rack":                                                # стойка: две сабли, топор, копьё, щит у ноги
        for s in (-1, 1): m.tube(P((s * 21, 3, 0), (s * 21, 3, 31)), [2.2, 2.0], WOOD, HAT, n=8); m.tube(P((s * 21, -7, 0), (s * 21, 9, 0)), [1.8, 1.8], DARKW, HAT, n=7); m.ball(v3(s * 21, 3, 32.4), (2.6,) * 3, GOLD, GEAR, n=8)
        for z in (12, 26): m.tube(P((-22, 2, z), (22, 2, z)), [1.6, 1.6], tone(WOOD, .1), HAT, n=7)
        for x, q in ((-13, .10), (-5, -.06)):                         # сабли остриём вверх
            m.tube(P((x, -1, 5), (x + 20 * q, -1, 12)), [1.1, 1.1], DARKW, HAT, n=7); m.tube(P((x + 20 * q - 4, -1, 12.6), (x + 20 * q + 4, -1, 12.6)), [1.1, 1.1], GOLD, GEAR, n=6)
            m.tube(P((x + 20 * q, -1, 13), (x + 36 * q, -1, 24), (x + 40 * q + 2.6, -1, 38), (x + 40 * q + 6.5, -1, 45)), [1.9, 2.3, 2.2, .2], KEEN, GEAR, side=v3(1, 0, 0), n=8, flat=.3)
        m.tube(P((6, -1.5, 1), (6, -.5, 44)), [1.2, 1.1], WOOD, HAT, n=7)
        m.tube(P((6, -1, 36), (12.5, -1, 37.5), (14.6, -1, 38)), [1.6, 4.4, 5.4], STEEL, GEAR, side=v3(0, 0, 1), n=10, flat=.28); m.tube(P((6, -1, 36), (1, -1, 36)), [1.6, .3], STEEL, GEAR, n=6)
        m.tube(P((15, -1.5, 1), (15.6, -.5, 50)), [1.1, 1.0], tone(WOOD, -.1), HAT, n=7); m.tube(P((15.6, -.5, 50), (15.6, -.5, 53), (15.7, -.5, 61)), [1.2, 2.5, .1], KEEN, GEAR, side=v3(1, 0, 0), n=8, flat=.4)
        c = v3(-15, -8, 9); R = rx(-1.25); m.ball(c, (9, 9, 2.2), WINE, HAT, R, 14); m.tube([c + R @ v3(8.8 * cos(w), 8.8 * sin(w), .6) for w in np.linspace(0, 2 * pi, 23)], [1.1] * 23, GOLD, GEAR, cap=False, n=6); m.ball(c + R @ v3(0, 0, 2), (2.6, 2.6, 2), GOLD, GEAR, R, 9)
    elif anim == "banner":                                            # драный стяг на копье, чуть колышется
        a = 2 * pi * k / n
        m.tube(P((0, 0, 0), (0, 0, 70)), [1.7, 1.4], DARKW, HAT, n=8); m.tube(P((0, 0, 70), (0, 0, 73), (0, 0, 82)), [1.3, 2.8, .1], KEEN, GEAR, side=v3(1, 0, 0), n=8, flat=.4)
        m.tube(P((-13, -1, 64), (13, -1, 64)), [1.4, 1.4], GOLD, GEAR, n=7); [m.ball(v3(s * 14, -1, 64), (2.2,) * 3, GOLD, GEAR, n=8) for s in (-1, 1)]; m.tube(P((0, 0, 0), (0, 0, 5)), [6, 3], IRON, GEAR, n=10)
        X = np.linspace(-11.5, 11.5, 41); Z = np.linspace(63, 24, 60); rag = lambda x: 5 * abs(sin(x * .55 + .7)) + 3 * sin(x * 1.7)
        G = np.array([[v3(x, -2.4 - 1.5 * sin(z * .16 + a + x * .1) * (63 - z) / 40, z - rag(x) * (63 - z) / 39) for x in X] for z in Z])
        dye = lambda x, z: GOLD if abs(x) > 9.6 or z > 60.6 or abs((x * x + (z - 46) ** 2) ** .5 - 6.0) < .9 or (x * x + (z - 46) ** 2) < 3 else CLOTH
        C = np.array([[tone(dye(x, z), .12 * sin(x * .8 + a) - .15 * (63 - z) / 40) for x in X] for z in Z]); m.grid(G, C, SASH)
    elif anim == "brazier":                                           # жаровня на трёх ногах
        for q in range(3): w = 2 * pi * q / 3 + .5; m.tube(P((15 * cos(w), 12 * sin(w), 0), (8 * cos(w), 8 * sin(w), 13), (12 * cos(w), 12 * sin(w), 22)), [1.5, 1.4, 1.3], IRON, GEAR, n=7)
        m.ball(v3(0, 0, 24), (14, 14, 6), IRON, HAT, n=14); m.tube([v3(14 * cos(w), 14 * sin(w), 26) for w in np.linspace(0, 2 * pi, 25)], [1.7] * 25, OLD, GEAR, cap=False, n=7)
        for q in range(13): w = q * 2.4; r = 11 * (q / 13) ** .5; m.ball(v3(r * cos(w), r * sin(w), 28), (3.0, 3.0, 2.2), EMBER if q % 3 else tone(IRON, -.3), GLOW if q % 3 else HAT, n=7)
    elif anim in ("eggs", "shells"):                                  # кладка: четыре яйца в гнезде из костей; shells — уже вылупились
        g = np.random.default_rng(5)
        for q in range(34): w = q * 2 * pi / 17 + g.uniform(-.2, .2); r = 19 + g.uniform(-3, 3); d = v3(-sin(w), .8 * cos(w), 0); c = v3(r * cos(w), .8 * r * sin(w), 2 + (q % 3) * 2); m.tube([c - d * 7, c + d * 7 + v3(0, 0, g.uniform(-1, 3))], [1.1, .7], tone(BONE if q % 3 else WOOD, g.uniform(-.3, .05)), HAT, n=5)
        for q, (x, y, h) in enumerate(((-8, 3, 12), (8, 4, 13), (0, -6, 11.5), (13, -5, 8))):
            c = v3(x, y, 2 + h * .8); R = ry((-.22, .2, .04, .7)[q])
            if anim == "eggs" or q == 1:
                T = np.linspace(.02, pi - .02, 15); A = np.linspace(0, 2 * pi, 27)
                m.grid(np.array([[c + R @ v3(h * .72 * sin(u) * cos(w) * (1 - .16 * cos(u)), h * .72 * sin(u) * sin(w) * (1 - .16 * cos(u)), h * cos(u)) for w in A] for u in T]), np.array([[tone(rgb("b8583c"), -.42 if sin(w * 3 + u * 9 + q) * sin(u * 7 + w * 2) > .35 else .1) for w in A] for u in T]), HAT)
            else:
                A = np.linspace(0, 2 * pi, 25); T = np.linspace(.02, 1.55, 8)
                m.grid(np.array([[c + v3(0, 0, -h * .5) + R @ v3(h * .7 * sin(u) * cos(w), h * .7 * sin(u) * sin(w), -h * .6 * cos(u) + (2.4 * abs(sin(w * 3.5)) if u > 1.5 else 0)) for w in A] for u in T]), np.array([[tone(rgb("b8583c") if u < 1.4 else BONE, .05) for w in A] for u in T]), HAT)
                m.ball(c + v3(0, 0, -h * .55), (h * .56, h * .56, 1.2), rgb("3a1418"), HAT, n=10)
    elif anim == "ribs":                                              # рёбра большого зверя торчат из земли
        for q in range(5):
            y = -10 + q * 6.5; h = (27, 36, 40, 34, 24)[q]
            for s in (-1, 1): m.tube([v3(s * (6 + 17 * sin(w)), y + 2 * w, h * (1 - cos(w)) * .62 - 2) for w in np.linspace(.0, 2.5, 11)], np.linspace(2.5, .5, 11), tone(BONE, -.1 + .05 * q), HAT, n=7)
            m.ball(v3(0, y, 1.5), (4.4, 3.0, 3.4), tone(SHADE, -.1), HAT, n=8)
    elif anim == "skull":                                             # череп рогатого зверя
        m.ball(v3(0, 2, 10), (10, 9, 8.4), BONE, HAT, n=14); m.ball(v3(0, -8, 6), (5.6, 9, 4.6), tone(BONE, .05), HAT, n=12)
        for s in (-1, 1):
            m.ball(v3(s * 5.2, -5.0, 11), (2.9, 2.2, 2.7), rgb("1c1018"), HAT, n=9); m.ball(v3(s * 1.8, -16.4, 6.6), (1.1, .9, 1.3), rgb("1c1018"), HAT, n=6)
            m.tube([v3(s * (8 + 15 * sin(w)), 3 - 3 * w, 14 + 17 * (1 - cos(w)) * .8) for w in np.linspace(0, 2.0, 9)], np.linspace(3.2, .3, 9), SHADE, HAT, n=8)
            for q in range(3): m.tube(P((s * 3.4, -14 + q * 3, 4), (s * 3.6, -14.6 + q * 3, .2)), [1.0, .1], tone(BONE, .2), HAT, n=5)
    elif anim == "shell":                                             # раковина с жемчужиной
        fan = lambda up, c0: (np.array([[v3(20 * r * sin(w), 8 - (17 * r * cos(w) if not up else 5 * r * cos(w)), (3 + 3 * r * r if not up else 4 + 21 * r * cos(w * .6)) + .9 * r * cos(w * 15)) for w in np.linspace(-1.45, 1.45, 33)] for r in np.linspace(.04, 1, 9)]),
            np.array([[tone(c0, .16 * cos(w * 15) - .12 * (int(r * 8) % 2)) for w in np.linspace(-1.45, 1.45, 33)] for r in np.linspace(.04, 1, 9)]))
        for up, c0 in ((True, rgb("d88a9c")), (False, rgb("e8c4b8"))): m.grid(*fan(up, c0), HAT)
        m.ball(v3(0, 0, 8.6), (5, 5, 5), rgb("eef4ff"), GEAR, n=12)
    elif anim == "coral":                                             # коралл веером
        g = np.random.default_rng(9)
        def grow(p, d, r, z):
            q = p + d * (5.5 + 5 * z); m.tube([p, (p + q) / 2 + v3(g.uniform(-1, 1), 0, 0), q], [r, r * .9, r * .75], tone(rgb("d8566a"), .3 - .5 * z), HAT, n=7)
            if r < 1.0: m.ball(q, (r * 1.3,) * 3, rgb("ffd0c0"), HAT, n=6); return
            for s in (-1, 1): grow(q, unit(d + v3(s * g.uniform(.35, .75), g.uniform(-.25, .25), g.uniform(0, .3))), r * .76, z * .8)
        for x, a in ((-7, -.35), (5, .3), (0, 0)): grow(v3(x, 0, 0), unit(v3(a, 0, 1)), 3.0, 1.0)
        m.ball(v3(0, 1, 1), (14, 8, 4), rgb("5a6a78"), HAT, n=10)
    elif anim == "veil":                                              # рваное полотнище на верёвке, розовое с лиловым
        a = 2 * pi * k / n; X = np.linspace(-20, 20, 61); Z = np.linspace(66, 5, 60); rag = lambda x: 9 * abs(sin(x * .34 + .5)) + 5 * abs(sin(x * .9))
        for s in (-1, 1): m.tube(P((s * 21, 0, 0), (s * 21.5, 0, 69)), [1.7, 1.3], DARKW, HAT, n=8)
        m.tube([v3(x, 0, 68 - 2.5 * cos(x * .07)) for x in np.linspace(-22, 22, 15)], [.8] * 15, OLD, HAT, n=5)
        G = np.array([[v3(x, -1.5 - 2.6 * sin(x * .62 + a * .5 * 2) * (66 - z) / 50 - 1.2 * sin(z * .1 + a), z - 2.5 * cos(x * .07) - rag(x) * (66 - z) / 61) for x in X] for z in Z])
        C = np.array([[tone((rgb("e79ab0") if abs(x) > 17.6 or z < 13 else rgb("6a3f8a")) * (1 - .35 * (66 - z) / 61), .2 * sin(x * .62 + a)) for x in X] for z in Z]); m.grid(G, C, SASH)
    elif anim == "doll":                                              # деревянная кукла стоит на трёх алых нитях, качается
        a = 2 * pi * k / n; sw = 2.2 * sin(a); top = v3(0, 0, 92); W_ = rgb("a87850"); b = v3(sw, 0, 27); R = ry(.09 * sin(a)); q_ = lambda *v: b + R @ v3(*v)
        m.ball(q_(0, 0, 21), (5.4, 5.0, 6.0), W_, HAT, R, 12); m.ball(q_(0, 0, 8), (5.4, 4, 7.5), rgb("7a2c3c"), HAT, R, 11); m.tube([q_(0, 0, 3), q_(0, 0, -8)], [5, 8.5], rgb("5c1c30"), SASH, n=12)
        for s in (-1, 1):
            m.ball(q_(s * 2.1, -4.6, 21.6), (1.2, .7, 1.5), rgb("1c1018"), HAT, n=6); e = q_(s * 9, -1, 8 + 2 * sin(a + s)); h_ = q_(s * 11, -3, 17 + 3 * sin(a + s * 1.3)) if s > 0 else q_(s * 10, 0, -2)
            m.tube([q_(s * 5, 0, 13), e, h_], [1.7, 1.5, 1.2], tone(W_, -.1), HAT, n=7); m.ball(h_, (1.9,) * 3, W_, HAT, n=7); m.tube([q_(s * 3, 0, -6), q_(s * 3.6, -1, -15), q_(s * 3.4, 0, -24)], [1.9, 1.6, 1.5], tone(W_, -.15), HAT, n=7); m.ball(q_(s * 3.4, -1.5, -25), (2, 3, 1.4), DARKW, HAT, n=7)
            m.tube([h_, v3(s * 6, 0, 93)], [.55, .55], v3(1, .1733, .2511), GLOW, n=4)
        m.tube([q_(0, 0, 27), v3(0, 0, 94)], [.55, .55], v3(1, .1733, .2511), GLOW, n=4); m.tube([q_(-2.6, -4.7, 18.4), q_(0, -5.2, 17.6), q_(2.6, -4.7, 18.4)], [.5, .6, .5], rgb("3a1018"), HAT, n=4)
    elif anim == "candles":                                           # свечи, оплывшие в одну кучу
        a = 2 * pi * k / n; m.ball(v3(0, 0, 1), (17, 12, 3.4), rgb("8a5a68"), HAT, n=14)
        for q, (x, y, h) in enumerate(((0, 2, 25), (-8, 0, 17), (8, 1, 20), (-3, -6, 11), (5, -6, 13), (-13, 3, 9), (13, -2, 8))):
            m.tube(P((x, y, 0), (x, y, h)), [3.4, 2.7], rgb("d8a8b0"), HAT, n=9); m.ball(v3(x + 1, y - 2, h * .6), (1.6, 1.2, h * .26), rgb("e8c0c4"), HAT, n=6)
            f = 1 + .18 * sin(a + q * 2); m.tube([v3(x, y, h), v3(x, y, h + 3 * f), v3(x + .8 * sin(a + q), y, h + 8 * f)], [1.0, 1.9, .1], v3(1, .3, .32), GLOW, n=7); m.ball(v3(x, y - .8, h + 2.4), (.9, .7, 1.6), HOT, GLOW, n=5)
    return m

ARENA = {"rack": 1, "banner": 8, "brazier": 1, "eggs": 1, "shells": 1, "ribs": 1, "skull": 1, "shell": 1, "coral": 1, "veil": 8, "doll": 10, "candles": 6}
