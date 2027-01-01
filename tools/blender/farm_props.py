# blender -b --factory-startup --python farm_props.py -- <папка> [имя…]
# потом обычным Python с PIL: python farm_pack.py <папка>   (у питона Blender нет PIL)
# Огород и посуда объёмом: грядки, растения, бахча, пугало, поливалка, значки, чайная посуда и столы.
# Съёмка та же, что у props.py (цвет и карта света), в игре берёт props.gd по именам из art/props/info.gd.
import sys, os, json
at = sys.argv.index("--"); folder, only = sys.argv[at + 1], sys.argv[at + 2:]
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import props as P
from props import *
from body import Mesh

IVORY = rgb("f4e6c0"); COBALT = rgb("28527a"); CRUST = rgb("d89a4a"); TEA = rgb("a86a2c")
EARTH = (rgb("7a4e2a"), rgb("503120"))          # сухая и политая


def surf(s, Pt, C, mat=PLAIN):
    m = Mesh(); m.grid(np.array(Pt, float), np.array(C, float), 1); s.mesh(m, mat)


def blob(s, c, r, col, mat=PLAIN, n=14, m=24, bump=None):
    """эллипсоид с раскраской по долготе и широте; bump(a, t) — рёбра"""
    t = np.linspace(.03, pi - .03, n); a = np.linspace(0, 2 * pi, m, endpoint=False); Pt, C = [], []
    for u in t:
        row, cl = [], []
        for v in a:
            k = 1.0 if bump is None else bump(v, u)
            row.append((c[0] + r[0] * k * sin(u) * cos(v), c[1] + r[1] * k * sin(u) * sin(v), c[2] + r[2] * cos(u))); cl.append(col(v, u) if callable(col) else col)
        Pt.append(row); C.append(cl)
    surf(s, Pt, C, mat)


def blade(s, a, b, w, col, mid=None, up=1.5):
    """лист: от черешка a до кончика b, шириной w, чуть выгнут вверх"""
    a, b = np.array(a, float), np.array(b, float); pts = [a + (b - a) * t + v3(0, 0, up * sin(pi * t)) for t in (0, .25, .55, .82, 1)]
    s.tube(pts, [.5, w * .82, w, w * .62, .25], col, PLAIN, n=10, flat=.42)
    if mid is not None: s.tube([p + v3(0, -.35, w * .34) for p in pts[1:4]], [.35, .35, .25], mid, PLAIN, n=5)


# ---------- грядка: дощатый короб с бороздами ----------
def fm_soil(s, k):
    c = EARTH[k]; wood = rgb("a0663a")
    s.box(-12.6, 12.6, -14.4, 14.4, 0, 2.6, tone(c, -.12), PLAIN, tone(c, -.34))
    for j, y in enumerate((-9.6, 0.0, 9.6)):      # борозды с комьями
        pts = [v3(x, y + .5 * sin(x * .7 + j), 2.4) for x in np.linspace(-11.6, 11.6, 9)]
        s.tube(pts, [2.4] + [3.3] * 7 + [2.4], [tone(c, .16 + .14 * (h2(i * 1.0, j * 1.0, 4) - .5)) for i in range(9)], PLAIN, n=10, flat=.8)
    g = np.random.default_rng(5)
    for q in range(22):
        p = v3((g.random() - .5) * 23, (-9.6, 0.0, 9.6)[q % 3] + (g.random() - .5) * 4, 4.6 + g.random() * .6)
        s.ball(p, (1.3, 1.1, .8) if q % 3 else (.8, .8, .6), tone(c, .34 if q % 2 else -.1), PLAIN, n=6)
    if k:                                                  # блики воды
        for q in range(9): s.ball(v3((g.random() - .5) * 21, (g.random() - .5) * 25, 4.3), (1.5, .8, .3), rgb("86a8c8"), SHINE, n=6)
    for y in (-15.2, 15.2):
        s.box(-14, 14, y - 1.2, y + 1.2, 0, 5.2, tone(wood, -.12), WOOD, tone(wood, .16))
    for x in (-13.2, 13.2):
        s.box(x - 1.2, x + 1.2, -15.2, 15.2, 0, 4.8, tone(wood, -.2), WOOD, tone(wood, .08))
    for x in (-13.2, 13.2):
        for y in (-15.2, 15.2): s.box(x - 1.5, x + 1.5, y - 1.5, y + 1.5, 0, 6.6, tone(wood, -.06), WOOD, tone(wood, .26))


# ---------- растения: четыре кадра — росток, куст, почти, пора ----------
def _sprout(s, col):
    for q in (-1, 1): blade(s, (0, 0, .5), (q * 4.2, -1.0, 4.2), 1.7, tone(col, .14 * q), None, .8)
    s.tube([v3(0, 0, 0), v3(0, 0, 3)], [.7, .6], tone(col, -.2), PLAIN, n=6)


def _mound(s): s.ball(v3(0, 0, -.2), (3.8, 2.6, 1.3), rgb("5c3a22"), PLAIN, n=10)


def fm_sabzi(s, k):
    leaf = rgb("5aa844"); _mound(s)
    if k == 0: return _sprout(s, leaf)
    if k == 3:
        s.lathe(0, -1.0, [(1.4, -1), (3.0, 1.2), (3.4, 3.4), (2.6, 4.8), (1.0, 5.4)], lambda a, z, j: tone(rgb("f08228"), -.2 if int(z * 1.5) % 3 == 0 else .04), SHINE, n=20)
    base = 4.4 if k == 3 else .6; n = (0, 4, 6, 7)[k]; tall = (0, 7, 11, 12)[k]
    for q in range(n):
        t = q / (n - 1) - .5; tip = v3(t * (7 + k * 2.2), -1.5 + (q % 2) * 2.4, base + tall * (1 - abs(t) * .55))
        s.tube([v3(t * 1.4, 0, base - 1), tip * .55 + v3(0, 0, base * .45), tip], [.75, .6, .45], tone(leaf, -.16), PLAIN, n=6)
        for u in (.5, .72, .95):
            p = v3(t * 1.4, 0, base - 1) * (1 - u) + tip * u
            for side in (-1, 1): s.ball(p + v3(side * 1.4, -.4, .4), (1.4, .9, .9), tone(leaf, .16 * side * .6 + (.14 if u > .8 else -.04)), PLAIN, n=7)


def fm_piyoz(s, k):
    leaf = rgb("74bc5c"); _mound(s)
    if k == 0: return _sprout(s, leaf)
    if k >= 2:
        r = 2.8 if k == 2 else 4.4
        s.lathe(0, -.8, [(r * .45, -.6), (r, r * .45), (r * .92, r * .95), (r * .5, r * 1.4), (.8, r * 1.75)], lambda a, z, j: tone(rgb("c04a64"), .14 if int(a / (2 * pi) * 12) % 2 else -.06), SHINE, n=24)
    base = (0, 1, 3.6, 6)[k]; n = (0, 3, 4, 5)[k]; tall = (0, 8, 11, 11)[k]
    for q in range(n):
        t = q / (n - 1) - .5; bend = t * (5 + k)
        s.tube([v3(t, 0, base - 1), v3(t * 2.4 + bend * .2, 0, base + tall * .6), v3(bend, -1, base + tall * (1 - abs(t) * .35))], [1.5, 1.25, .35], tone(leaf, .12 - .14 * (q % 2)), PLAIN, n=8)


def fm_turp(s, k):
    leaf = rgb("4f9a3e"); _mound(s)
    if k == 0: return _sprout(s, leaf)
    if k == 3:
        s.ball(v3(0, -1.6, 3.2), (4.6, 4.2, 4.0), rgb("eef2dc"), SHINE, n=16)
        s.ball(v3(0, -1.4, 5.6), (3.6, 3.4, 2.2), rgb("9cc860"), SHINE, n=12)
    base = (0, .8, 1.6, 6)[k]; n = (0, 3, 5, 6)[k]; tall = (0, 6, 9, 9)[k]
    for q in range(n):
        t = q / (n - 1) - .5; tip = (t * (9 + k * 2), -3.0 if q % 2 else 2.0, base + tall * (1 - abs(t) * .7))
        blade(s, (t, 0, base - .8), tip, 1.4 + k * .55, tone(leaf, .16 - .2 * (q % 2)), tone(leaf, .34), 2.2)


def fm_bugdoy(s, k):
    col = [rgb(q) for q in ("6aac46", "74ae4a", "b0ac4c", "e4b846")][k]; g = np.random.default_rng(8); _mound(s)
    n = (3, 4, 5, 5)[k]; tall = (4.5, 8.5, 12, 13.5)[k]
    for q in range(n):
        t = q / (n - 1) - .5; top = v3(t * (8 + k * 2.6), (g.random() - .5) * 3, tall * (.82 + .3 * g.random()))
        s.tube([v3(t * 2.4, 0, 0), top * .6 + v3(0, 0, .8), top], [.75, .65, .45], tone(col, .1 - .18 * (q % 2)), PLAIN, n=6)
        if k >= 2:
            ear = rgb("f2cc5c") if k == 3 else rgb("b8c052")
            for i in range(3):
                for side in (-1, 1): s.ball(top + v3(side * .65, -.3, i * 1.6), (.72, .7, 1.15), tone(ear, .1 * side), PLAIN, n=6)
        elif k == 1: blade(s, top * .4, top * .4 + v3((-1) ** q * 3, -1, 2.4), .8, tone(col, .14), None, .8)


# ---------- бахча: плеть во всю грядку ----------
def _fruit(s, crop, c, r):
    if crop == "qovun":
        col = lambda v, u: tone(rgb("ecc444"), -.24 if int(v / (2 * pi) * 20) % 4 == 0 else (.08 if h2(floor(v * 5), floor(u * 7), 2) > .6 else 0))
        blob(s, c, (r * 1.28, r * .95, r * .88), col, SHINE, 18, 40)
    elif crop == "tarvuz":
        col = lambda v, u: rgb("123f24") if (v / (2 * pi) * 7 + .16 * sin(u * 11)) % 1 < .42 else rgb("7cc45c")
        blob(s, c, (r * 1.12, r, r), col, SHINE, 18, 60)
    else:
        col = lambda v, u: tone(rgb("ee8c2a"), -.24 if abs(cos(v * 4.5)) < .34 else .05)
        blob(s, c, (r * 1.2, r * 1.05, r * .86), col, SHINE, 16, 54, lambda v, u: 1 - .13 * (1 - abs(cos(v * 4.5))) * sin(u))
    top = v3(c[0], c[1], c[2] + r * .86); s.tube([top + v3(0, 0, -.6), top + v3(.8, 0, 1.6), top + v3(2.4, 0, 2.2)], [1.0, .8, .6], rgb("6a8a3a"), PLAIN, n=7)


def _patch(s, crop, k):
    leaf = rgb({"qovun": "6cae46", "tarvuz": "489456", "qovoq": "5a9e38"}[crop])
    if k == 0:
        for x, y in ((-8, 5), (7, 7), (0, -8)):
            s.ball(v3(x, y, -.2), (3.4, 2.8, 1.2), rgb("5c3a22"), PLAIN, n=8)
            for q in (-1, 1): blade(s, (x, y, .5), (x + q * 4.6, y - 1, 3.4), 2.0, tone(leaf, .14 * q), None, .8)
        return
    vine = tone(leaf, -.24)
    for a, b in (((-11, -9), (-5, 1)), ((-5, 1), (6, -1)), ((6, -1), (11, 9)), ((-5, 1), (-9, 10)), ((-5, 1), (0, -11))):
        s.tube([v3(a[0], a[1], .8), v3((a[0] + b[0]) / 2 + 1, (a[1] + b[1]) / 2, 2.4), v3(b[0], b[1], .8)], [.9, .85, .7], vine, PLAIN, n=7)
    spots = [(-9, 9), (10, 10), (1, 12), (-11, -4), (11, -3), (-2, 2), (-6, -12), (7, -11), (4, 3)]
    for i, (x, y) in enumerate(spots[:3 + k * 2]):
        big = 3.6 + k * .55; z = 2.6 + (i % 3) * 1.1; col = tone(leaf, .16 - .16 * (i % 3))
        for q in range(5):
            an = q * 1.257 + i
            s.ball(v3(x + cos(an) * big * .55, y + sin(an) * big * .5, z), (big * .62, big * .55, 1.0), tone(col, .05 * (q % 2)), PLAIN, n=9)
        for q in range(3):
            an = q * 2.1 + i; s.tube([v3(x, y, z + 1.2), v3(x + cos(an) * big * .95, y + sin(an) * big * .8, z + 1.0)], [.4, .25], tone(leaf, .34), PLAIN, n=5)
    if k == 2:
        for x, y in ((-6, -6), (8, 2), (2, 9)):
            for q in range(5): an = q * 1.257; s.ball(v3(x + cos(an) * 2, y + sin(an) * 2, 6.4), (1.5, 1.5, .8), rgb("f6cc3c"), PLAIN, n=7)
            s.ball(v3(x, y, 7.0), (1.0, 1.0, .9), rgb("e07c1c"), PLAIN, n=7)
        _fruit(s, crop, (4, -6, 4.0), 3.4); _fruit(s, crop, (-7, 3, 4.0), 3.0)
    if k == 3:
        _fruit(s, crop, (5.5, 4, 6.6), 6.2); _fruit(s, crop, (-5.5, -7, 6.4), 6.8)


def fm_qovun(s, k): _patch(s, "qovun", k)
def fm_tarvuz(s, k): _patch(s, "tarvuz", k)
def fm_qovoq(s, k): _patch(s, "qovoq", k)


# ---------- утварь ----------
def fm_sprinkler(s, k):
    st = rgb("9aa0ac"); cu = rgb("d8853e"); water = rgb("7fd4f4")
    s.lathe(0, 0, [(7.6, 0), (7.8, 1.6), (6.4, 3), (3.0, 3.6)], st, STONE, n=28, cap=tone(st, .14))
    s.lathe(0, 0, [(2.0, 3), (1.5, 6), (1.4, 14), (2.4, 15), (1.6, 16.4)], cu, METAL, n=16)
    for an in (0, pi / 2, pi, 3 * pi / 2):
        d = v3(cos(an), sin(an), 0); s.tube([v3(0, 0, 13.4), d * 6.4 + v3(0, 0, 14.2), d * 7.6 + v3(0, 0, 16)], [1.05, .95, .85], tone(cu, .08), METAL, n=8)
        s.ball(d * 7.8 + v3(0, 0, 16.6), (1.5, 1.5, 1.2), GOLD, METAL, n=8)
        for i, (r, z) in enumerate(((9.6, 18.2), (11.2, 16.4))): s.ball(d * r + v3(0, 0, z), (.9, .9, 1.25), water, SHINE, n=7)
    s.ball(v3(0, 0, 18), (1.8, 1.8, 2.0), GOLD, METAL, n=10)
    s.ball(v3(0, 0, 22), (1.0, 1.0, 1.5), water, SHINE, n=7)


def fm_scarecrow(s, k):
    wood = rgb("8a5632"); straw = rgb("e2bc56"); red = rgb("b02c40")
    s.tube([v3(0, 1, 0), v3(0, 1, 30)], [1.5, 1.3], wood, BARK, n=10)
    s.tube([v3(-11.5, .6, 23), v3(11.5, .6, 23)], [1.2, 1.2], tone(wood, .08), BARK, n=8)
    stripe = lambda a, z, j: (rgb("e6b84e") if int(a / (2 * pi) * 18) % 6 == 0 else (rgb("f4e6c0") if int(a / (2 * pi) * 18) % 6 == 1 else red))
    s.lathe(0, 0, [(6.6, 10), (5.4, 14), (4.6, 19), (5.2, 23), (3.0, 26)], stripe, CLOTH, squash=.62, n=72)
    for q in (-1, 1):
        s.tube([v3(q * 3.4, -.4, 23.4), v3(q * 8.6, -.6, 22.4)], [2.7, 2.0], red, CLOTH, n=12)
        for i in range(5): s.tube([v3(q * 8.4, -.4, 22.6), v3(q * (11.4 + i % 3), -1.2 + i * .4, 18 + i * 1.7)], [.7, .25], tone(straw, .14 * (i % 2)), PLAIN, n=5)
    for i in range(9): x = -5 + i * 1.25; s.tube([v3(x * .8, -1.6, 10.6), v3(x * 1.15, -2.4, 5.4 + (i % 3))], [.65, .2], tone(straw, .14 * (i % 2)), PLAIN, n=5)
    s.ring(0, 0, 17.6, 4.9, .7, rgb("23929a"), PLAIN, squash=.62)
    s.ball(v3(0, -.6, 30), (4.6, 4.2, 4.6), rgb("dcc086"), CLOTH, n=16)
    for q in (-1, 1): s.ball(v3(q * 1.7, -4.7, 30.6), (.8, .5, .9), INK, PLAIN, n=7)
    s.tube([v3(-1.6, -4.7, 28.2), v3(0, -5.0, 27.8), v3(1.6, -4.7, 28.2)], [.4, .4, .4], rgb("7a4a2a"), PLAIN, n=5)
    navy = rgb("1d3f5c")
    s.lathe(0, -.4, [(5.2, 33), (5.0, 35.4), (3.6, 37.6), (1.4, 38.8), (.4, 39.2)], lambda a, z, j: IVORY if z > 34 and z < 37 and int(a / (2 * pi) * 8) % 2 else navy, CLOTH, n=48)
    s.ring(0, -.4, 33.4, 5.1, .6, IVORY, PLAIN)


def fm_hoe(s, k):
    iron = rgb("9aa6bc")
    s.tube([v3(-7.5, 0, 1), v3(3.5, 0, 14)], [1.25, 1.15], rgb("a86a3c"), WOOD, n=10)
    s.box(1.6, 7.6, -2, 2, 12.4, 16.2, iron, METAL, tone(iron, .24))
    s.shape([(5.2, 12.6), (9.0, 12.6), (9.6, 4.8), (5.4, 6.0)], -2.4, tone(iron, .08), METAL)
    s.tube([v3(5.4, -2.6, 6), v3(9.4, -2.6, 4.8)], [.6, .6], tone(iron, .5), METAL, n=6)


def fm_can(s, k):
    P.kumgan(s, 0); s.scale(.62, .62, .62)


def _bag(s, stuff, mark):
    c = rgb("d6b87c")
    s.lathe(0, 0, [(4.4, 0), (6.8, 1.4), (7.4, 4.5), (6.4, 8), (4.4, 10.4), (3.8, 11.6), (5.0, 13.4)], lambda a, z, j: tone(c, .08 * sin(a * 9 + z) - .02), CLOTH, squash=.8, n=40)
    s.ring(0, 0, 11.2, 4.1, .7, rgb("8a4f30"), PLAIN, squash=.8)
    s.disk(0, 0, 13.0, 4.2, tone(stuff, -.2), squash=.8)
    g = np.random.default_rng(6)
    for q in range(14): s.ball(v3((g.random() - .5) * 6, (g.random() - .5) * 4, 13.2 + g.random() * 1.8), (1.4, 1.2, 1.0), tone(stuff, .2 * (q % 2)), PLAIN, n=6)
    s.star(0, 5.4, -6.2, 2.8, mark)


def fm_navoz(s, k): _bag(s, rgb("6a4628"), rgb("5a8a3a"))
def fm_kul(s, k): _bag(s, rgb("b4b4c0"), rgb("5a6a8a"))


# ---------- чайная посуда ----------
def tw_piala(s, k):
    band = lambda a, z, j: COBALT if 2.6 < z < 4.4 else (IVORY if int(a / (2 * pi) * 24) % 6 or z < 4.4 else COBALT)
    s.lathe(0, 0, [(2.4, 0), (2.5, 1.0), (3.8, 2.0), (5.0, 3.4), (5.5, 5.0), (5.7, 6.4)], band, SHINE, n=48)
    s.disk(0, 0, 5.4, 5.0, tone(IVORY, -.24) if k == 0 else TEA, SHINE)
    s.ring(0, 0, 6.4, 5.2, .45, IVORY, SHINE)


def tw_choynak(s, k):
    def skin(a, z, j):
        q = int(a / (2 * pi) * 12)
        if 4.4 < z < 6.6: return COBALT if q % 2 else IVORY
        return COBALT if z < 1.6 or (6.6 < z < 8.6 and q % 3 == 0) else IVORY
    s.lathe(0, 0, [(3.4, 0), (3.6, .8), (5.6, 2.6), (6.4, 5.2), (5.8, 7.8), (4.0, 9.6), (2.8, 10.2)], skin, SHINE, n=72)
    s.lathe(0, 0, [(3.2, 10), (2.8, 11.2), (1.2, 12.2)], COBALT, SHINE, n=32)
    s.ball(v3(0, 0, 13.2), (1.3, 1.3, 1.3), GOLD, METAL, n=8)
    s.tube([v3(-5.0, -.4, 4.0), v3(-7.6, -.4, 5.6), v3(-8.8, -.4, 8.6), v3(-10.0, -.4, 10.0)], [1.9, 1.4, 1.0, .75], IVORY, SHINE, n=10)
    s.tube([v3(4.8, 0, 8.6), v3(8.4, 0, 8.8), v3(9.2, 0, 5.6), v3(7.6, 0, 3.4), v3(5.4, 0, 3.2)], [1.0, 1.1, 1.1, 1.0, .9], COBALT, SHINE, n=10)


def tw_choy(s, k):
    cu = rgb("c87840")
    s.lathe(0, 0, [(3.9, 0), (4.0, 9)], lambda a, z, j: rgb("3f7f4c") if 2.6 < z < 6.6 else cu, METAL, n=24)
    s.lathe(0, 0, [(3.9, 0), (4.1, .6), (4.1, 2.6)], cu, METAL, n=24)
    s.lathe(0, 0, [(4.0, 2.6), (4.0, 6.6)], lambda a, z, j: rgb("3f7f4c"), SHINE, n=24); s.star(0, 4.6, -4.3, 1.5, GOLD)
    s.lathe(0, 0, [(4.4, 9), (4.4, 10.6), (3.0, 11.4)], tone(cu, .14), METAL, n=24, cap=tone(cu, .24)); s.ball(v3(0, 0, 12.2), (1.2, 1.2, 1.0), GOLD, METAL, n=8)


def tw_lyagan(s, k):
    s.lathe(0, 0, [(5.4, 0), (8.6, 1.0), (10.6, 2.2)], tone(IVORY, -.2), SHINE, n=48)
    s.disk(0, 0, 2.2, 10.4, COBALT, SHINE); s.disk(0, 0, 2.35, 8.4, IVORY, SHINE)
    s.decal(0, 0, 2.45, 4.6, tone(COBALT, .16), IVORY, 1.0)
    s.ring(0, 0, 2.4, 10.4, .45, IVORY, SHINE)
    for i, (x, y, z) in enumerate(((0, 0, 3.6), (-3.2, -1.2, 5.6), (2.8, .4, 7.4))[:k]):
        s.lathe(x, y, [(3.4, z - 1.2), (5.4 - i * .4, z), (4.6 - i * .4, z + 1.5), (2.4, z + 1.7), (1.4, z + 1.0)], lambda a, zz, j: tone(CRUST, -.18 if j == 0 else (.14 if j == 2 else 0)), PLAIN, n=28, cap=tone(CRUST, .3))


def tw_sham(s, k):
    cu = rgb("d0823c")
    s.lathe(0, 0, [(3.0, 0), (4.6, .8), (5.0, 2.0)], cu, METAL, n=24); s.disk(0, 0, 1.8, 4.6, tone(cu, -.2), METAL)
    s.lathe(0, 0, [(2.2, 1.6), (2.2, 10.4), (1.6, 11)], lambda a, z, j: IVORY, SHINE, n=20, cap=tone(IVORY, .2))
    s.ball(v3(-1.6, -1.6, 9.0), (.8, .6, 1.8), IVORY, SHINE, n=7)
    s.tube([v3(0, 0, 11), v3(0, 0, 12.8)], [.45, .35], INK, PLAIN, n=5)
    s.tube([v3(4.4, 0, 1.6), v3(6.6, 0, 2.6), v3(6.0, 0, 4.4), v3(4.4, 0, 3.6)], [.7, .7, .7, .6], cu, METAL, n=7)


def tw_guldon(s, k):
    blue = rgb("23808c")
    s.lathe(0, 0, [(2.6, 0), (3.0, 1), (4.8, 4), (4.4, 7), (2.4, 9.4), (2.2, 11), (3.2, 12.2)], lambda a, z, j: IVORY if 3.0 < z < 5.0 and int(a / (2 * pi) * 14) % 2 else blue, SHINE, n=56)
    s.ring(0, 0, 11.6, 2.9, .45, GOLD); s.ring(0, 0, 1.4, 3.2, .45, GOLD)
    for x, y, z, c in ((-4.6, 0, 18, "b8283c"), (1.6, -1, 22, "eca83c"), (4.8, -.4, 16.6, "c83248")):
        s.tube([v3(0, 0, 10), v3(x * .5, y, (z + 10) / 2 + 1), v3(x, y, z)], [.55, .5, .45], rgb("3f7f4c"), PLAIN, n=6)
        for q in range(5): an = q * 1.257; s.ball(v3(x + cos(an) * 1.5, y - .6, z + sin(an) * 1.5), (1.5, 1.0, 1.5), rgb(c), PLAIN, n=8)
        s.ball(v3(x, y - 1.6, z), (1.0, .7, 1.0), GOLD, PLAIN, n=7)
    for q in (-1, 1): blade(s, (0, -.4, 12), (q * 6, -2, 14.4), 1.3, rgb("4f9440"), None, 1.2)


def tw_kitob(s, k):
    red = rgb("a8283c")
    s.box(-7.4, 7.4, -4.6, 4.6, 0, 1.0, tone(red, -.3)); s.box(-6.8, 7.0, -4.2, 4.2, 1.0, 3.4, tone(IVORY, -.06), PLAIN, IVORY)
    s.box(-7.4, 7.4, -4.6, 4.6, 3.4, 4.6, red, CLOTH, tone(red, .12)); s.box(-7.6, -6.4, -4.8, 4.8, 0, 4.7, tone(red, -.14))
    for x in (-6.0, 5.0):
        for y in (-3.8, 2.6): s.box(x, x + 1.8, y, y + 1.2, 4.6, 5.0, GOLD, METAL)
    s.decal(.4, 0, 4.75, 3.2, GOLD, red, .8)


# ---------- пустые столы ----------
def tw_table_low(s, k):
    wood = rgb("a86c40")
    for x, y in ((-12, 7), (12, 7), (-12, -8), (12, -8)):
        s.lathe(x, y, [(2.0, 0), (2.4, .8), (1.4, 2.4), (2.3, 5.4), (1.5, 8), (2.0, 10)], tone(wood, -.2), WOOD, n=16)
    s.lathe(0, 0, [(15.5, 8.2), (18.4, 9.2), (19.0, 11.0)], tone(wood, -.08), WOOD, squash=.74, n=64)
    s.disk(0, 0, 11.0, 19.0, tone(wood, .14), WOOD, squash=.74, n=64)
    s.ring(0, 0, 11.1, 15.4, .35, tone(wood, -.24), PLAIN, squash=.74, n=64)
    s.decal(0, 0, 11.35, 8.0, tone(wood, .02), tone(wood, .22), .74)
    for q in range(16): a = q * pi / 8; s.ball(v3(cos(a) * 18.7, sin(a) * 13.9, 10.0), (.9, .9, .9), GOLD, METAL, n=6)


def tw_table_long(s, k):
    wood = rgb("a86c40"); red = rgb("a8283c")
    for x in (-18, 18):
        for y in (-6, 6): s.lathe(x, y, [(2.2, 0), (2.6, 1), (1.6, 3), (2.4, 9), (1.8, 13), (2.4, 15)], tone(wood, -.2), WOOD, n=16)
    s.box(-18, 18, -6.4, 6.4, 11, 15.6, tone(wood, -.14), WOOD)
    for x in (-12, 0, 12): s.ball(v3(x, -6.8, 13.3), (1.2, .9, 1.2), GOLD, METAL, n=8)
    s.box(-21, 21, -8.4, 8.4, 15.6, 18, tone(wood, -.04), WOOD, tone(wood, .18))
    s.box(-7, 7, -8.6, 8.6, 18, 18.5, red, CLOTH, red)
    s.box(-7, 7, -9.0, -8.5, 12.6, 18.4, tone(red, -.08), CLOTH)
    for x in (-6.6, 6.0): s.box(x, x + .8, -8.7, 8.7, 18.4, 18.8, GOLD, METAL)
    s.box(-7, 7, -9.3, -8.9, 12.6, 13.8, GOLD, METAL)
    s.decal(0, 0, 18.7, 4.4, GOLD, red, .8)


def tw_table_side(s, k):
    wood = rgb("a86c40"); red = rgb("a8283c")
    for x in (-8.4, 8.4):
        for y in (-18, 18): s.lathe(x, y, [(2.2, 0), (2.6, 1.4), (1.6, 4), (2.4, 12), (1.8, 16), (2.4, 19)], tone(wood, -.2), WOOD, n=16)
    s.box(-9, 9, -19, 19, 14, 18.6, tone(wood, -.14), WOOD)
    for x in (-5, 0, 5): s.ball(v3(x, -19.4, 16.3), (1.2, .9, 1.2), GOLD, METAL, n=8)
    s.box(-11, 11, -21.5, 21.5, 18.6, 21, tone(wood, -.04), WOOD, tone(wood, .18))
    s.box(-5, 5, -21.7, 21.7, 21, 21.5, red, CLOTH, red)
    for x in (-4.8, 4.0): s.box(x, x + .8, -21.8, 21.8, 21.4, 21.8, GOLD, METAL)
    s.box(-5, 5, -22.1, -21.6, 16.4, 21.4, tone(red, -.08), CLOTH); s.box(-5, 5, -22.4, -22.0, 16.4, 17.6, GOLD, METAL)


# ---------- зелёная комната: лианы по стенам, кусты под ними, заборчик у грядок ----------
LEAF = [rgb(q) for q in ("2c5a2e", "3f7c36", "5aa040", "7cc04c", "a8da64")]


def _leafs(s, p, size, g, n=3):
    for i in range(n):
        q = v3(p[0] + (g.random() - .5) * size * 2.6, p[1] - g.random() * 2, p[2] + (g.random() - .5) * size * 2.0)
        s.ball(q, (size * (1.1 + g.random() * .4), size * .55, size * (.8 + g.random() * .3)), LEAF[int(g.integers(1, 5))], PLAIN, n=7)


def _flower(s, p, col, r=1.5):
    for q in range(5): an = q * 1.257; s.ball(v3(p[0] + cos(an) * r, p[1] - 1.2, p[2] + sin(an) * r), (r * .85, r * .6, r * .85), col, PLAIN, n=6)
    s.ball(v3(p[0], p[1] - 2.0, p[2]), (r * .6, r * .5, r * .6), GOLD, PLAIN, n=6)


def fm_liana(s, k):
    g = np.random.default_rng(20 + k); H = 58.0
    for i, x0 in enumerate((-12, -4, 5, 13)):
        long = H * (.45 + .55 * g.random()) if i != k + 1 else H
        pts = [v3(x0 + 3.2 * sin(t * 6 + i * 1.7 + k), -t * 2, H - long * t) for t in np.linspace(0, 1, 11)]
        s.tube(pts, [1.0] * 8 + [.8, .6, .4], LEAF[0], PLAIN, n=6)
        for j, p in enumerate(pts[1:]): _leafs(s, p, 2.2 - j * .08, g, 2)
        if (i + k) % 2 == 0: _flower(s, pts[6], rgb(("e8589c", "f08ac0", "b06ae0")[k]), 1.6)
        if k == 2 and i in (1, 3):      # гроздь винограда
            base = pts[4]
            for r, row in enumerate((3, 3, 2, 1)):
                for c in range(row): s.ball(v3(base[0] + (c - (row - 1) / 2) * 2.3, base[1] - 2.6, base[2] - r * 2.1), (1.35, 1.3, 1.35), rgb("6a3a8c") if (r + c) % 2 else rgb("8a52ac"), SHINE, n=7)
    s.tube([v3(x, 0, H - 1 + 1.6 * sin(x * .5)) for x in np.linspace(-17, 17, 12)], [1.3] * 12, LEAF[0], PLAIN, n=6)
    for x in np.linspace(-16, 16, 10): _leafs(s, (x, 0, H - 2), 2.6, g, 3)


def fm_bush(s, k):
    g = np.random.default_rng(40 + k)
    for x, y, z, r in ((-7, 1, 6, 7), (6, 2, 7, 8), (0, -2, 11, 7), (-2, -4, 5, 6), (9, -2, 4, 5)):
        s.ball(v3(x, y, z), (r * .8, r * .7, r * .7), LEAF[1], PLAIN, n=10)
        for i in range(34):
            d = v3(g.random() - .5, -g.random() * .6, g.random() - .35); d /= max(np.linalg.norm(d), .001)
            s.ball(v3(x, y, z) + d * r * .88, (2.0, 1.2, 1.5), LEAF[int(g.integers(1, 5))], PLAIN, n=6)
    col = rgb(("f06a6a", "f4d04a")[k])
    for x, z in ((-9, 9), (1, 15), (8, 10), (-2, 6), (11, 4)): _flower(s, (x, -6, z), col, 1.5)


# забор по клеткам: столб в середине и плечи к соседям. k — откуда соседи: 1 сверху, 2 справа, 4 снизу, 8 слева
HALF = 16 / sin(40 * pi / 180)      # полклетки вглубь при наклоне 40 градусов
WOODF = "c08a52"


def _post(s, x, y, h, thick=2.0, wood=WOODF):
    w = rgb(wood)
    s.box(x - thick, x + thick, y - thick, y + thick, 0, h, w, WOOD, tone(w, .22))
    s.box(x - thick - .4, x + thick + .4, y - thick - .4, y + thick + .4, h, h + 1.4, tone(w, -.12), WOOD, tone(w, .3))


def _rails(s, x0, x1, y0, y1):
    wood = rgb(WOODF)
    for z in (3.6, 8.4): s.box(x0, x1, y0, y1, z - .9, z + .9, tone(wood, -.14), WOOD, tone(wood, .14))


def fm_fence(s, k):
    if k & 2: _rails(s, 0, 16, -.9, .9); _post(s, 9.5, 0, 10, 1.3)
    if k & 8: _rails(s, -16, 0, -.9, .9); _post(s, -9.5, 0, 10, 1.3)
    if k & 1: _rails(s, -.9, .9, 0, HALF); _post(s, 0, HALF * .58, 10, 1.3)
    if k & 4: _rails(s, -.9, .9, -HALF, 0); _post(s, 0, -HALF * .58, 10, 1.3)
    _post(s, 0, 0, 12.4)


# калитка: 0 поперёк закрыта, 1 открыта, 2 вдоль закрыта, 3 открыта
def fm_gate(s, k):
    red = rgb("9a4a2c"); gold = GOLD
    def leaf_x(x0, x1, y):      # створка лицом к нам
        for i, x in enumerate(np.arange(x0 + 1, x1 - 1, 4.2)): s.box(x, x + 3.2, y - .8, y + .8, 1.4, 11.6 + (i % 2), red, WOOD, tone(red, .3))
        for z in (3.4, 8.6): s.box(x0, x1, y - 1.4, y - .6, z - .8, z + .8, tone(red, -.25), WOOD, tone(red, .1))
        s.ball(v3((x0 + x1) / 2, y - 2, 7), (1.3, 1.0, 1.3), gold, METAL, n=8)
    def leaf_y(x, y0, y1):      # створка боком
        for i, y in enumerate(np.arange(y0 + 1, y1 - 2, 6.4)): s.box(x - .8, x + .8, y, y + 5.0, 1.4, 11.6 + (i % 2), red, WOOD, tone(red, .3))
        for z in (3.4, 8.6): s.box(x - 1.6, x - .6, y0, y1, z - .8, z + .8, tone(red, -.25), WOOD, tone(red, .1))
    if k < 2:
        for x in (-14, 14): _post(s, x, 0, 14, 2.0)
        if k == 0: leaf_x(-12, 12, 0)
        else: leaf_y(-12, -HALF * .9, 0)
    else:
        for y in (-HALF + 2, HALF - 2): _post(s, 0, y, 14, 2.0)
        if k == 2: leaf_y(0, -HALF + 4, HALF - 4)
        else: leaf_x(0, 15, HALF - 4)


VLEAF = [rgb(q) for q in ("2c5a2e", "3f7c36", "5aa040", "7cc04c")]


def _grapes(s, p, size):
    for r, row in enumerate((3, 3, 2, 1)):
        for c in range(row): s.ball(v3(p[0] + (c - (row - 1) / 2) * size, p[1], p[2] - r * size * .92), (size * .6, size * .6, size * .6), rgb("6a3a8c") if (r + c) % 2 else rgb("9a5cc0"), SHINE, n=8)


def _clump(s, p, size, g):
    for i in range(4):
        q = v3(p[0] + (g.random() - .5) * size * 2.2, p[1] + (g.random() - .5) * size * 1.4, p[2] + (g.random() - .5) * size * 1.4)
        s.ball(q, (size * 1.15, size * .8, size * .85), VLEAF[int(g.integers(1, 4))], PLAIN, n=7)


def _vine(s, k, along):      # along: 0 поперёк, 1 вдоль
    g = np.random.default_rng(60 + k + along * 7); wood = rgb("8a5a34")
    ends = ((-14, 0), (14, 0)) if along == 0 else ((0, -28), (0, 28))
    for x, y in ends: _post(s, x, y, 27, 1.5, "a8743f")
    s.box(min(ends[0][0], -1.2) - 1, max(ends[1][0], 1.2) + 1, min(ends[0][1], -1.2) - 1, max(ends[1][1], 1.2) + 1, 27.6, 29.6, wood, WOOD, tone(wood, .25))
    s.tube([v3(2.4 * sin(t * 9), 1.6 * cos(t * 9), 28 * t) for t in np.linspace(0, 1, 12)], [1.6] * 6 + [1.2] * 6, tone(wood, -.25), WOOD, n=8)
    spots = [(t, 29.0) for t in np.linspace(-1, 1, 7)]
    n = (2, 4, 7, 7)[k]
    for t, z in spots[(7 - n) // 2:(7 - n) // 2 + n]:
        p = (t * 14, -1.0, z + g.random() * 2) if along == 0 else (g.random() * 4 - 2, t * 28, z + g.random() * 2)
        _clump(s, p, (1.9, 2.6, 3.0, 3.0)[k], g)
    if k == 0:
        for z in (9, 16): _clump(s, (2, -2, z), 1.6, g)
    if k >= 2:
        for t in (-.6, .6) if along == 0 else (-.55, .5):
            p = (t * 14, -3.2, 23) if along == 0 else (-3.2, t * 28, 24)
            if k == 3: _grapes(s, p, 2.5)
            else: _clump(s, p, 1.7, g)


def fm_vine(s, k): _vine(s, k, 0)
def fm_vine_v(s, k): _vine(s, k, 1)

FARM = {  # имя: (ширина, высота, кадров, наклон камеры)
    "fm_liana": (40, 64, 3, 10), "fm_bush": (34, 28, 2, 24), "fm_fence": (32, 40, 16, 40), "fm_gate": (32, 40, 4, 40), "fm_vine": (32, 36, 4, 24), "fm_vine_v": (16, 40, 4, 24),
    "fm_soil": (32, 32, 2, 55), "fm_sabzi": (16, 20, 4, 24), "fm_piyoz": (16, 20, 4, 24), "fm_turp": (16, 20, 4, 24), "fm_bugdoy": (16, 20, 4, 24),
    "fm_qovun": (32, 32, 4, 46), "fm_tarvuz": (32, 32, 4, 46), "fm_qovoq": (32, 32, 4, 46),
    "fm_sprinkler": (22, 24, 1, 30), "fm_scarecrow": (28, 40, 1, 20), "fm_hoe": (20, 20, 1, 18), "fm_can": (18, 20, 1, 24), "fm_navoz": (18, 18, 1, 24), "fm_kul": (18, 18, 1, 24),
    "tw_piala": (12, 9, 2, 34), "tw_choynak": (20, 16, 1, 24), "tw_choy": (10, 13, 1, 24), "tw_lyagan": (22, 12, 4, 38), "tw_sham": (12, 14, 1, 24), "tw_guldon": (16, 24, 1, 18), "tw_kitob": (16, 10, 1, 36),
    "tw_table_low": (42, 28, 1, 35), "tw_table_long": (44, 32, 1, 35), "tw_table_side": (24, 54, 1, 55)}

note = os.path.join(folder, "info.gd"); info = json.loads(open(note).read().split("ALL := ")[1]) if os.path.exists(note) else {}
for name in only or FARM:
    w, h, n, tilt = FARM[name]; out = []; B.tilt(tilt)
    for k in range(n):
        s = Prop(); globals()[name](s, k); out.append(shot(s, w, h, len(name)))
    out, w, h = trim(out, w, h, name)
    top = np.hstack([np.round(np.clip(f[0], 0, 1) * 28) / 28 for f in out]); low = np.hstack([f[1] for f in out]); im = np.round(np.vstack([top, low]) * 255).astype(np.uint8); im[im[..., 3] < 128] = 0; im[..., 3][im[..., 3] > 0] = 255
    np.save(os.path.join(folder, name + ".npy"), im); info[name] = [w, h, len(out)]; print("DONE", name, len(out), flush=True)
open(note, "w").write("extends RefCounted\n# Пишет tools/blender/props.py: имя → ширина, высота, сколько кадров\nconst ALL := {\n" + ",\n".join("\t\"%s\": %s" % (q, info[q]) for q in sorted(info)) + "}\n")
