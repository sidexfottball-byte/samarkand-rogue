# python из окружения с bpy: orchard.py -- <папка> [имя…]     Плодовые деревья сада (orchard.gd), саженцы и пень.
# Дерево: пять видов кроны по восемь кадров ветра — цвет, лето, осень, лето с плодами, осень с плодами. Зимой голое дерево берём у «tut».
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import props as P, propkit
from props import *
W8 = WAVES
# крона: купы (x, y, z, rx, ry, rz); ствол: высота развилки и толщина; плод: размер и цвет
KIND = {
    "o_olma": dict(fork=42, r=1.0, lumps=[(-24, 1, 56, 15, 12, 12), (24, 1, 56, 15, 12, 12), (0, -8, 52, 18, 12, 10), (-15, -3, 70, 16, 13, 13), (16, -3, 70, 16, 13, 13), (0, 2, 82, 17, 13, 11), (1, -10, 67, 17, 11, 13)],
        flower=("b8788e", "dba0b2", "f2c6d2", "fbe4ea", "ffffff"), leaf=("1f4a34", "2f6638", "4a8a3e", "7bb046", "b6d660"), gold=("6a3f1c", "9a6422", "c8922c", "e4ba40", "f6de80"), bark="7a5240", fruit=[(3.3, "d8322c"), (3.1, "e8583a")], n=15),
    "o_orik": dict(fork=38, r=.92, lumps=[(-28, 1, 54, 14, 11, 10), (28, 1, 55, 14, 11, 10), (-11, -8, 50, 14, 11, 9), (12, -8, 51, 14, 11, 9), (-17, -3, 65, 16, 12, 11), (18, -3, 66, 16, 12, 11), (0, 1, 74, 17, 12, 10), (0, -10, 62, 16, 10, 11)],
        flower=("a89aa8", "d2c2cc", "eedde2", "faf0f0", "ffffff"), leaf=("24503a", "3a743c", "62963f", "94ba48", "ccdc68"), gold=("7a3a1c", "a85a22", "d68428", "ecac38", "f8d670"), bark="6a4238", fruit=[(2.7, "f39a2c"), (2.6, "f7b544")], n=22),
    "o_gilos": dict(fork=46, r=.9, lumps=[(-18, 1, 58, 13, 11, 11), (18, 1, 58, 13, 11, 11), (0, -8, 55, 15, 11, 10), (-13, -3, 73, 14, 12, 13), (13, -3, 73, 14, 12, 13), (0, 2, 88, 14, 11, 12), (0, -9, 71, 14, 10, 12)],
        flower=("a7a4b8", "cfccdc", "ebe8f0", "f8f6fa", "ffffff"), leaf=("17402e", "245a36", "3a7a40", "5fa04a", "9cc85a"), gold=("6e2420", "9e3a24", "cc5c2c", "e88a3c", "f8bc62"), bark="5e3a3a", fruit=[(1.9, "a81430"), (1.9, "d02440")], n=26, pair=True),
    "o_shaftoli": dict(fork=36, r=.86, lumps=[(-22, 1, 50, 13, 11, 10), (22, 1, 50, 13, 11, 10), (0, -8, 47, 15, 11, 9), (-13, -3, 62, 14, 12, 11), (14, -3, 62, 14, 12, 11), (0, 2, 71, 15, 11, 10), (0, -10, 59, 15, 10, 10)],
        flower=("a43c6c", "d05c8c", "ec86aa", "f8b2c8", "fde0ea"), leaf=("2a5632", "3f7a36", "68a040", "9cc44c", "d2e070"), gold=("74401c", "a66822", "d49a30", "ecc248", "fae488"), bark="7a4a3a", fruit=[(3.0, "f4a05c"), (3.0, "ee7462")], n=14),
    "o_anor": dict(fork=30, r=.8, lumps=[(-22, 1, 44, 14, 12, 12), (22, 1, 44, 14, 12, 12), (0, -9, 40, 17, 12, 11), (-13, -3, 58, 15, 12, 12), (14, -3, 58, 15, 12, 12), (0, 2, 68, 16, 12, 11), (0, -11, 55, 16, 10, 12)],
        flower=None, leaf=("1f4537", "2f603c", "4a7f3c", "7ba342", "b9c956"), gold=("6a2a20", "9c3f22", "cc6a28", "e79a34", "f5cc58"), bark="7d5a48", fruit=[(3.6, "c8342c"), (3.4, "dc4c34")], n=12, crown=True),
}


def fruit_tree(s, name, k):
    q = KIND[name]; look, beat = k // W8, k % W8; a = beat * 2 * pi / W8; bark = rgb(q["bark"]); r = q["r"]; f = q["fork"]
    sway = lambda p, j: v3(1.5 * sin(a + j * 1.7 + p[0] * .06) * max(0.0, (p[2] - 34) / 48), 0, .7 * sin(a + j * 2.3 + p[0] * .11))
    calm = lambda p: v3(1.1 * sin(a + p[0] * .06) * max(0.0, (p[2] - 38) / 50), 0, 0)
    s.tube([v3(1, 0, 1), v3(1.5, 0, 6), v3(2.6, 0, f * .42), v3(1.6, 0, f * .7), v3(0, 0, f + 2)], [7.2 * r, 6.0 * r, 4.9 * r, 4.6 * r, 4.2 * r], bark, BARK, n=14, cap=False)
    for j, (x, y) in enumerate(((-13, -2), (14, -1), (-7, -8), (9, -7), (-14, 5), (15, 6))): x *= r; s.tube([v3(1.4 + x * .15, y * .1, 5), v3(1.4 + x * .5, y * .5, 1.6), v3(1.4 + x, y, .2)], [3.2 * r, 2.1 * r, .7], tone(bark, -.05), BARK, n=8)
    top = lambda p: p + calm(p); lumps = q["lumps"]; root = v3(1, 0, f - 7)
    for j, (x, y, z, rx, ry, rz_) in enumerate(lumps[:6]): s.branch(top(root + v3(0, 0, j % 3 * 3)), top(v3(x * .82, y, z - rz_ * .2)), 3.4 * r, 1.7 * r, bark, .6)
    green = {0: q["flower"] or q["leaf"], 1: q["leaf"], 2: q["gold"], 3: q["leaf"], 4: q["gold"]}[look]; bloom = look == 0 and q["flower"] is not None
    cols = [rgb(c) for c in green]; box = (0, 0, sum(l[2] for l in lumps) / len(lumps), max(l[0] + l[3] for l in lumps), 26, 28)
    s.leaves(lumps, cols, 540, 1.55 if bloom else 1.75, 5 + len(name), sway, tone(cols[0], -.15), 1.1 if bloom else 1.55, box)
    g = np.random.default_rng(19)
    if look in (3, 4):
        spots = []
        while len(spots) < q["n"]:                                   # плоды не слипаются
            j = int(g.integers(len(lumps))); x, y, z, rx, ry, rz_ = lumps[j]; p = v3(x + rx * (g.random() - .5) * 1.4, y - ry * .95, z + rz_ * (g.random() - .72))
            if all(abs(p[0] - o[0]) + abs(p[2] - o[2]) > q["fruit"][0][0] * 2.6 for o, _ in spots): spots.append((p, j))
        for i, (p, j) in enumerate(spots):
            size, c = q["fruit"][i % 2]; p = p + sway(p, j) * 1.2 + v3(0, -1.5, 0)
            if q.get("pair"):
                for e in (-1, 1): s.ball(p + v3(e * 1.7, 0, -.6 * (e > 0)), (size,) * 3, rgb(c), SHINE, n=9); s.tube([p + v3(e * 1.4, -.4, size), p + v3(0, -.3, size + 2.6)], [.35, .35], rgb("5a7a34"), n=5)
                continue
            s.ball(p, (size,) * 3, rgb(c), SHINE, n=11)
            if q.get("crown"): s.tube([p + v3(0, -1.0, size * .8), p + v3(0, -1.2, size * 1.45)], [1.0, 1.6], tone(rgb(c), -.2), n=6)
            else: s.ball(p + v3(.9, -.6, size * 1.0), (1.3, .6, .7), rgb("8cc050"), n=6)
    if look == 0 and q["flower"] is None:                            # гранат цветёт огненными колокольчиками
        for i in range(24): j = int(g.integers(len(lumps))); x, y, z, rx, ry, rz_ = lumps[j]; p = v3(x + rx * (g.random() - .5) * 1.5, y - ry * .95, z + rz_ * (g.random() - .6)) + v3(0, -1.2, 0); p += sway(p, j); s.ball(p, (1.6, 1.4, 1.5), rgb("f2542c"), n=7); s.ball(p + v3(0, -1.2, .3), (.6, .5, .6), rgb("ffd05a"), n=5)


def nihol(s, k):
    """молодое дерево: росток, саженец у колышка, деревце; лето, осень, зима"""
    age, look = k // 3, k % 3; bark = rgb("8a5a40"); cols = [rgb(c) for c in (("1f4a34", "2f6638", "4a8a3e", "7bb046", "b6d660"), ("6a3f1c", "9a6422", "c8922c", "e4ba40", "f6de80"))[min(look, 1)]]; bare = look == 2; g = np.random.default_rng(4)
    R0 = (8, 11, 13)[age]; s.lathe(0, 0, [(R0, 0), (R0 * .86, 1.6), (R0 * .5, 2.4), (.4, 2.6)], lambda q, z, j: tone(SOIL, (h2(q * 3, z, 2) - .3) * .3), squash=.62)      # взрыхлённая земля
    if bare: s.lathe(1, -1, [(R0 * .6, 2.2), (R0 * .35, 3.2), (.3, 3.5)], rgb("e4ecf7"), squash=.5)
    leaf = lambda p, d, z=1.0: s.tube([p, p + d * .55 + v3(0, -.4, .7), p + d], [.5, 1.7 * z, .2], cols[int(g.integers(2, 5))], n=7, flat=.45)
    if age == 0:
        s.tube([v3(0, 0, 2), v3(.5, 0, 6), v3(0, 0, 11)], [.9, .75, .5], rgb("6f8a3c") if not bare else bark, n=7)
        if not bare:
            for d, z in ((v3(-6, -1, 3.0), 11), (v3(6, -1, 3.4), 10.6), (v3(-4, -1, 1.8), 6.4), (v3(4.4, -1, 2.0), 7.4)): leaf(v3(0, 0, z), d)
    elif age == 1:
        s.tube([v3(5.5, 2, 0), v3(5.0, 2, 25)], [1.0, .9], rgb("b98a54"), WOOD, n=7); s.tube([v3(0, 0, 2), v3(1.0, 0, 14), v3(.4, 0, 28)], [1.5, 1.15, .7], bark, BARK, n=8)
        s.tube([v3(-.8, -1.2, 15), v3(5.8, .8, 15.6)], [.7, .7], rgb("e0cfa0"), n=6)                 # подвязка
        tips = [v3(.4, 0, 28), v3(-6, -1, 24), v3(7, -1, 26), v3(-4, -1, 31), v3(4, -1, 33)]; [s.branch(v3(.8, 0, 18 + 2 * i), t, .8, .4, bark) for i, t in enumerate(tips[1:])]
        if not bare: s.leaves([(t[0], t[1], t[2], 5.2, 4.6, 4.6) for t in tips], cols, 90, 1.5, 3, None, None, 1.5, (0, 0, 28, 12, 9, 10))
    else:
        s.tube([v3(0, 0, 2), v3(1.4, 0, 16), v3(.4, 0, 32)], [3.2, 2.5, 1.9], bark, BARK, n=10); lumps = [(-11, 0, 38, 9, 8, 7.5), (11, 0, 38, 9, 8, 7.5), (0, -5, 36, 9.5, 8, 7), (0, 1, 50, 11, 9, 8.5), (0, -6, 44, 10, 7, 8)]
        for x, y, z, *_ in lumps[:4]: s.branch(v3(.6, 0, 25), v3(x * .8, y, z), 1.8, .8, bark, .4, snow=bare)
        if bare: [s.branch(v3(x * .6, y, z - 4), v3(x * 1.3 + e, y, z + 9), .9, .3, bark, .3, snow=True) for x, y, z, *_ in lumps[:4] for e in (-4, 5)]
        else: s.leaves(lumps, cols, 260, 1.65, 6, None, tone(cols[0], -.15), 1.5, (0, 0, 43, 21, 15, 17))


def tonka(s, k):
    """пень с корнями и щепками"""
    bark = rgb("7a5240"); s.tube([v3(1, 0, 0), v3(1.2, 0, 5), v3(1.6, 0, 9)], [7.6, 6.4, 6.0], bark, BARK, n=16, cap=False)
    for x, y in ((-13, -2), (14, -1), (-7, -8), (9, -7)): s.tube([v3(1.4 + x * .2, y * .15, 4), v3(1.4 + x * .6, y * .6, 1.4), v3(1.4 + x, y, .2)], [3.0, 2.0, .7], tone(bark, -.05), BARK, n=8)
    for r, c, z in ((6.1, "c89a60", 9.1), (5.0, "e8c48c", 9.3), (3.5, "cfa066", 9.5), (2.4, "ecca94", 9.7), (1.0, "a87444", 9.9)): s.disk(1.6, 0, z, r, rgb(c), PLAIN)
    for x, y, t in ((-10, -9, .3), (12, -10, 1.0), (4, -12, -.4)): s.beam(v3(x, y, .8), v3(x + 4 * cos(t), y + 2 * sin(t), 1.0), 1.8, 1.0, rgb("e2b880"))


def gola(s, k):
    """полено: лежит на земле, пока не подобрали"""
    s.tube([v3(-10, 1, 4), v3(10, -1, 4)], [3.8, 3.6], rgb("7a5240"), BARK, n=14, cap=False)
    for x, e in ((10.1, 1), (-10.1, -1)): s.tube([v3(x - e * .4, -x * .1, 4), v3(x, -x * .1, 4)], [3.6, 3.4], rgb("e8c48c"), n=14); s.tube([v3(x, -x * .1, 4), v3(x + e * .2, -x * .1, 4)], [2.0, 1.9], rgb("b98450"), n=10)
    s.tube([v3(2, -2, 6), v3(4, -5, 9)], [1.4, 1.0], rgb("7a5240"), BARK, n=8)


SHEET = {n: (86, 94, 40) for n in KIND} | {"nihol": (52, 64, 9), "tonka": (34, 24, 1), "gola": (28, 16, 1)}
if __name__ == "__main__":
    note = os.path.join(P.folder, "info.gd"); info = json.loads(open(note).read().split("ALL := ")[1]) if os.path.exists(note) else {}
    for name in P.only or SHEET:
        w, h, n = SHEET[name]; out = []; big = name in KIND or name == "nihol"; B.tilt(17 if big else 26)
        for k in range(n):
            s = Prop(); (fruit_tree(s, name, k) if name in KIND else globals()[name](s, k)); s.scale(*((.95, .95, .92) if big else (1, 1, .95))); out.append(shot(s, w, h, len(name)))
        out, w, h = trim(out, w, h, name); pack(out, os.path.join(P.folder, name + ".webp")); info[name] = [w, h, len(out)]; print("DONE", name, w, h, flush=True)
    open(note, "w").write("extends RefCounted\n# Пишут tools/blender/props.py и orchard.py: имя → ширина, высота, сколько кадров\nconst ALL := {\n" + ",\n".join("\t\"%s\": %s" % (q, info[q]) for q in sorted(info)) + "}\n")
