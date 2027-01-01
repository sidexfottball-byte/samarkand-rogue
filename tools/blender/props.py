# blender -b --factory-startup --python props.py -- <папка> [имя…]      (или python из окружения с bpy)
# Предметы улиц: холст, низ и середина те же, что у рисунка кодом (things.gd, stuff.gd), поэтому столкновения и места не меняются.
# В файле кадры стоят в ряд, под ними карты света. Списки кадров читает props.gd из info.gd.
import sys, os, json
at = sys.argv.index("--"); folder, only = sys.argv[at + 1], sys.argv[at + 2:]
sys.argv = sys.argv[:at + 2]
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from propkit import *
DARKIN = rgb("1c1220")

def staves(col, n, seed=0, gap=.10):
    """клёпки бочки: каждая своего тона, между ними щель"""
    def f(a, z, j):
        q = a / (2 * pi) * n; i = floor(q); t = q - i
        return tone(col, -.55) if t < gap else tone(col, (h2(i * 1.0, 3.0, seed) - .5) * .30 + (h2(floor(z / 3.0), i * 1.0, seed) - .5) * .12)
    return f
def floor(x): return int(np.floor(x))

def coopered(s, r, hh, n, seed, open_):
    """бочка: пузатая, три обруча, дно или темнота внутри"""
    prof = [(r * (.80 + .20 * sin(pi * (.12 + .76 * t))), hh * t) for t in np.linspace(0, 1, 13)]
    s.lathe(0, 0, prof, staves(rgb("9a6038"), n, seed), n=n * 9)
    for t in (.10, .36, .66, .92): q = r * (.80 + .20 * sin(pi * (.12 + .76 * t))); s.ring(0, 0, hh * t, q, hh * .032 + .35, tone(IRONC, .05))
    top = prof[-1][0]; s.ring(0, 0, hh, top - .9, .9, tone(rgb("9a6038"), .28), WOOD)
    if open_: s.disk(0, 0, hh + .3, top - 1.9, DARKIN); s.disk(0, 1.5, hh + .4, top - 3.4, rgb("0e0914"), squash=.8)
    else:
        s.disk(0, 0, hh + .2, top - 1.4, tone(rgb("a86c40"), .10), PLANK); s.box(-top + 2, top - 2, -.9, .9, hh + .2, hh + 1.1, tone(rgb("a86c40"), -.12), WOOD)
        s.ball(v3(top * .45, -top * .35, hh + .7), (1, 1, .8), DARKW, n=6)

def barrel(s, k): coopered(s, 9.3, 21, 11, 1, False)
def hbarrel(s, k): coopered(s, 15.2, 34, 15, 4, True)

def crate(s, k):
    c = rgb("8c4c2a"); s.box(-13, 13, -8, 8, 0, 19, tone(c, -.35), WOOD, tone(c, -.45))
    for z in (0, 6.4, 12.8): s.box(-13.4, 13.4, -8.6, -8, z + .4, z + 5.9, tone(c, -.20 + .12 * h2(z, 1., 2)), WOOD)
    s.beam((-11, -9, 2), (11, -9, 17), 1.6, 3.4, tone(c, .10))
    for x in (-12.2, 12.2): s.box(x - 1.6, x + 1.6, -9.6, -7.8, 0, 19, tone(c, .12), WOOD); s.ball(v3(x, -9.8, 2.6), (.8, .5, .8), IRONC, METAL, n=6); s.ball(v3(x, -9.8, 16.4), (.8, .5, .8), IRONC, METAL, n=6)
    for z in (1.4, 17.6): s.box(-13.8, 13.8, -9.4, -7.8, z - 1.4, z + 1.4, tone(c, .16), WOOD)
    for q in range(4): s.box(-14, 14, -9 + q * 4.7, -5.2 + q * 4.7, 19, 20.6, tone(c, .12 + .12 * (q % 2)), WOOD)
    s.box(-12, -9, -9.4, 9, 20.6, 21.4, tone(c, -.1), WOOD); s.box(9, 12, -9.4, 9, 20.6, 21.4, tone(c, -.1), WOOD)

def sack(s, k):
    c = rgb("d6c08f"); g = lambda a, z, j: tone(c, .07 * sin(a * 7 + z) - .04 + (.14 if int(a * 14) % 9 == 0 and z < 16 else 0))
    s.lathe(0, 0, [(6.5, 0), (9.4, 1.4), (10.6, 5), (10.2, 9), (8.2, 13), (5.4, 16), (3.2, 18), (2.8, 19)], g, CLOTH, squash=.8, n=40)
    s.ring(0, 0, 18.6, 3.0, 1.1, rgb("8a4f30"), PLAIN); s.tube([v3(2.6, -2.4, 18.4), v3(5.2, -3.4, 16.6), v3(5.6, -4, 13.6)], [.7, .7, .5], rgb("8a4f30"), n=6)
    s.lathe(0, 0, [(2.7, 19), (4.0, 21.4), (5.0, 23)], lambda a, z, j: tone(c, .12 + .22 * sin(a * 6)), CLOTH, squash=.8); s.disk(0, 0, 22.6, 3.8, tone(c, -.45), squash=.8)
    s.box(-4.6, 3.2, -8.9, -8.2, 4.4, 9.6, tone(c, -.14), CLOTH); s.star(-.7, 7, -9.3, 2.5, tone(REDC, -.05))

def pot_body(s, prof, col, belt=None, n=36):
    s.lathe(0, 0, prof, col, SHINE, n)

def urn(s, k):
    c = rgb("c9703f"); band = lambda a, z, j: IVORY if int(a / (2 * pi) * 24) % 2 else TEALC
    s.lathe(0, 0, [(4.2, 0), (4.4, 1), (6.6, 5), (8.8, 10), (9.4, 14), (8.6, 17.6), (6, 20.6), (4, 23), (3.7, 25.4), (4.8, 27.4), (5.4, 28.2)], c, SHINE); s.disk(0, 0, 28, 4.2, DARKIN)
    s.lathe(0, 0, [(9.5, 12.2), (9.8, 13.2), (9.7, 15.2), (9.3, 16.2)], band, n=96); s.ring(0, 0, 11.8, 9.4, .5, tone(TEALC, -.4), PLAIN); s.ring(0, 0, 16.8, 9.0, .5, tone(TEALC, -.4), PLAIN); s.ring(0, 0, 24.4, 3.8, .5, IVORY, PLAIN)
    for q in (-1, 1): s.tube([v3(q * 4.2, 0, 26), v3(q * 8.4, 0, 26.6), v3(q * 9.4, 0, 22.6), v3(q * 8.2, 0, 18)], [.95, 1.05, 1.0, .9], tone(c, .1), n=8)

def kumgan(s, k):
    c = COPPER; s.lathe(-1, 0, [(5, 0), (5.4, 1), (3.4, 2.6), (3.2, 4), (6.8, 8), (8.2, 12), (7.4, 15.6), (4, 19), (2.6, 22), (2.4, 25), (3.4, 26.4)], c, METAL); s.lathe(-1, 0, [(3.2, 26.4), (2.6, 28.4), (1.0, 29.6)], tone(c, .1), METAL); s.ball(v3(-1, 0, 31), (1.2, 1.2, 1.4), GOLD, METAL, n=8)
    s.tube([v3(5.4, 0, 9), v3(8.4, 0, 12), v3(8.8, 0, 17), v3(11, 0, 20.4)], [1.7, 1.3, 1.0, .8], tone(c, .08), METAL, n=8); s.tube([v3(-3, 0, 25), v3(-8, 0, 25), v3(-10.4, 0, 19), v3(-9.6, 0, 13), v3(-7.6, 0, 10.4)], [.9, 1, 1, 1, .8], tone(c, -.05), METAL, n=8)
    s.ring(-1, 0, 8.4, 6.9, .5, GOLD); s.ring(-1, 0, 15.2, 7.5, .5, GOLD); s.star(-1, 11.8, -8.6, 3.0, GOLD, tone(c, -.35)); s.ring(-1, 0, 21.6, 2.7, .5, GOLD)

def pillar(s, k):
    a0 = lambda a, z, j: (BLUEC, IVORY, TEALC, IVORY)[int(((a / (2 * pi)) * 8 + z / 9.0) % 4)] if int((a / (2 * pi) * 8 + z / 9.0) * 8) % 8 not in (0,) else tone(BLUEC, -.35)
    st = rgb("dcc899"); s.box(-11.6, 11.6, -8, 8, 0, 3.6, tone(st, -.08), STONE, tone(st, .1)); s.lathe(0, 0, [(10.4, 3.6), (10.8, 5), (9.4, 6.6), (8.6, 8)], st, STONE)
    s.lathe(0, 0, [(8.0, z) for z in np.linspace(8, 58, 101)], a0, SHINE, n=96)
    for z in (8.6, 33, 57.6): s.ring(0, 0, z, 8.3, .9, GOLD)
    s.lathe(0, 0, [(8, 58), (9, 60), (10.6, 63), (11.4, 65)], lambda a, z, j: tone(st, .10 if int(a / (2 * pi) * 40) % 2 else -.22), PLAIN, n=120); s.box(-12, 12, -8.4, 8.4, 65, 68.4, tone(st, .05), STONE, tone(st, .2)); s.box(-12.2, 12.2, -8.8, -8.4, 66, 67.2, GOLD)

def lampstand(s, k):
    c = rgb("5a4757"); s.lathe(0, 0, [(8.0, 0), (8.0, 1.4), (6.4, 2.6), (5.0, 4), (3.0, 6.4), (2.2, 9), (2.0, 22), (2.7, 24), (2.0, 26), (2.0, 42), (3.2, 44), (4.6, 46)], c, METAL)
    for z in (3.4, 15, 24, 33, 41): s.ring(0, 0, z, 2.3 if z > 5 else 5.8, .6, GOLD)
    s.lathe(0, 0, [(7.4, 46), (7.8, 47), (7.2, 48)], GOLD, METAL, n=6, turn=pi / 6)
    s.lathe(0, 0, [(6.2, 48), (6.2, 59)], rgb("ff9a34"), GLOW, n=6, turn=pi / 6); s.shape([(-2.8, 49), (2.8, 49), (2.6, 54), (0, 58), (-2.6, 54)], -6.6, rgb("ffd870"), GLOW); s.shape([(-1.4, 49.6), (1.4, 49.6), (1.2, 53), (0, 55.4), (-1.2, 53)], -7.0, rgb("fffbe4"), GLOW)
    for q in range(6): a = q * pi / 3 + pi / 6; s.tube([v3(6.4 * cos(a), 6.4 * sin(a), 48), v3(6.4 * cos(a), 6.4 * sin(a), 59)], [.95, .95], tone(rgb("a06a2c"), -.3), PLAIN, n=6)
    s.lathe(0, 0, [(8.6, 59), (8.2, 60), (5.4, 62.4), (3.0, 64.4), (1.6, 66), (.7, 67)], tone(GOLD, -.12), METAL, n=6, turn=pi / 6); s.ball(v3(0, 0, 68), (1.2, 1.2, 1.2), GOLD, METAL, n=7)

def lantern(s, k):
    lit = k == 0; s.ball(v3(0, 0, 17.6), (1.3, 1.3, 1.3), IRONC, METAL, n=7); s.lathe(0, 0, [(5.6, 0), (5.8, 1), (4.8, 2)], GOLD, METAL, n=6, turn=pi / 6)
    s.lathe(0, 0, [(4.2, 2), (4.2, 11)], rgb("ff9a34") if lit else rgb("5a4e68"), GLOW if lit else SHINE, n=6, turn=pi / 6)
    if lit: s.shape([(-1.6, 3), (1.6, 3), (1.8, 7.4), (0, 10), (-1.8, 7.4)], -4.6, rgb("ffe08a"), GLOW)
    for q in range(6): a = q * pi / 3 + pi / 6; s.tube([v3(4.4 * cos(a), 4.4 * sin(a), 2), v3(4.4 * cos(a), 4.4 * sin(a), 11)], [.6, .6], tone(GOLD, -.15), METAL, n=6)
    s.lathe(0, 0, [(5.4, 11), (4.4, 12.4), (2.4, 14.4), (1, 16)], GOLD, METAL, n=6, turn=pi / 6)

GREEN = [rgb(q) for q in ("1c4038", "285742", "3b7641", "639a40", "9cc052")]
LEAFAGE = {("tut", 0): ("2a5a34", "3f7d3a", "66a344", "93c653", "c8e678"), ("tut", 1): ("1c4038", "285742", "3b7641", "639a40", "9cc052"), ("tut", 2): ("5e3a1e", "8f5a22", "c08a2a", "dfb23c", "f2da74"),
           ("anar", 0): ("a4567a", "cf7f9f", "eda9bf", "f9d3dd", "fff6f5"), ("anar", 1): ("1f4537", "2f603c", "4a7f3c", "7ba342", "b9c956"), ("anar", 2): ("6a2a20", "9c3f22", "cc6a28", "e79a34", "f5cc58")}
WAVES = 8
def tree(s, name, season, beat):
    """ствол с развилкой, ветви и крона; ветер ходит по купам, круг замыкается за WAVES кадров"""
    a = beat * 2 * pi / WAVES; bark = rgb("7d4d39"); bare = season == 3
    sway = lambda p, k: v3(1.5 * sin(a + k * 1.7 + p[0] * .06) * max(0.0, (p[2] - 34) / 48), 0, .7 * sin(a * 1 + k * 2.3 + p[0] * .11))
    calm = lambda p: v3(1.1 * sin(a + p[0] * .06) * max(0.0, (p[2] - 38) / 50), 0, 0)
    s.tube([v3(1, 0, 1), v3(1.5, 0, 6), v3(3, 0, 18), v3(2, 0, 30), v3(0, 0, 44)], [7.4, 6.2, 5.0, 4.8, 4.4], bark, BARK, n=14, cap=False)
    for q, (x, y) in enumerate(((-13, -2), (15, -1), (-7, -9), (9, -8), (-15, 5), (16, 6))): s.tube([v3(1.4 + x * .15, y * .1, 5), v3(1.4 + x * .5, y * .5, 1.6), v3(1.4 + x, y, .2)], [3.4, 2.2, .7], tone(bark, -.05), BARK, n=8)
    s.ball(v3(2.4, -4.4, 26), (2.3, 1.4, 3.0), DARKIN, n=9)
    top = lambda x, y, z: v3(x, y, z) + calm(v3(x, y, z))
    limbs = [((1, 0, 34), (-20, -2, 58), 3.6, 2.2), ((1, 0, 34), (22, -1, 57), 3.6, 2.2), ((0, 0, 42), (0, 3, 74), 3.8, 2.0), ((0, 0, 46), (-10, -6, 70), 2.6, 1.4), ((1, 0, 45), (12, -5, 70), 2.6, 1.4)]
    if bare: limbs += [((-20, -2, 58), (-34, -3, 70), 1.9, .7), ((-20, -2, 58), (-24, -1, 78), 1.8, .6), ((22, -1, 57), (35, -2, 69), 1.9, .7), ((22, -1, 57), (27, 1, 78), 1.8, .6), ((0, 3, 74), (-6, 2, 92), 1.6, .5), ((0, 3, 74), (9, 3, 90), 1.6, .5), ((-10, -6, 70), (-17, -6, 86), 1.3, .5), ((12, -5, 70), (18, -5, 86), 1.3, .5), ((-12, -1, 49), (-30, -6, 54), 1.5, .5), ((14, -1, 49), (32, -5, 52), 1.5, .5), ((-28, -2, 65), (-38, -2, 66), .9, .4), ((29, -1, 64), (39, -1, 63), .9, .4), ((-3, 2, 82), (-12, 2, 90), .9, .4), ((4, 3, 81), (15, 3, 84), .9, .4), ((-22, -2, 68), (-14, -2, 76), .9, .4), ((24, 0, 67), (17, 0, 75), .9, .4)]
    for p, q, r0, r1 in limbs: s.branch(top(*p), top(*q), r0, r1, bark, .6, snow=bare)
    if bare: s.lathe(1.4, -2, [(19, .4), (15, 2.0), (8, 3.4), (1, 3.8)], rgb("e4ecf7"), squash=.45); return
    lumps = [(-25, 1, 57, 15, 12, 12), (25, 1, 57, 15, 12, 12), (0, -9, 52, 18, 12, 10), (-16, -3, 71, 17, 13, 14), (17, -3, 70, 17, 13, 14), (0, 2, 84, 19, 14, 12), (1, -11, 68, 17, 11, 13)]
    if name == "anar": lumps = [(x * 1.0, y, z - 1 + (2 if i % 2 else 0), rx, ry, rz_) for i, (x, y, z, rx, ry, rz_) in enumerate(lumps)]
    cols = [rgb(q) for q in LEAFAGE[name, season]]; bloom = name == "anar" and season == 0
    s.leaves(lumps, cols, 560, 1.75 if not bloom else 1.55, 5 + len(name), sway, tone(cols[0], -.15), 1.55 if not bloom else 1.1, (0, 0, 62, 38, 26, 30))
    g = np.random.default_rng(9)
    if name == "anar" and season in (1, 2):
        for q in range(13 if season == 1 else 7):
            k = int(g.integers(7)); x, y, z, rx, ry, rz_ = lumps[k]; p = v3(x + rx * (g.random() - .5) * 1.3, y - ry * .92, z + rz_ * (g.random() - .75)); p += sway(p, k) * 1.2; s.ball(p, (3.1, 3.1, 3.1), rgb("d8462f"), SHINE, n=10); s.tube([p + v3(0, -.6, 2.6), p + v3(0, -.8, 4.6)], [1.0, 1.5], rgb("b8382c"), n=6)
    if name == "tut" and season == 1:
        for q in range(16): k = int(g.integers(7)); x, y, z, rx, ry, rz_ = lumps[k]; p = v3(x + rx * (g.random() - .5) * 1.4, y - ry * .95, z + rz_ * (g.random() - .75)); s.ball(p + sway(p, k), (1.3, 1.3, 2.3), rgb("6a2a5c"), SHINE, n=7)
def tut(s, k): tree(s, "tut", k // WAVES, k % WAVES)
def anar(s, k): tree(s, "anar", k // WAVES, k % WAVES)

def plant(s, k):
    c = rgb("bd6239"); s.lathe(0, 0, [(6.2, 0), (6.6, 1), (8.4, 9), (9.2, 11.4), (10.4, 11.6), (10.6, 14.4), (9.6, 14.8)], c, SHINE); s.lathe(0, 0, [(7.6, 5), (8.2, 7.6)], lambda a, z, j: IVORY if int(a / (2 * pi) * 20) % 2 else TEALC, n=80); s.disk(0, 0, 13.6, 9, SOIL)
    a = k * 2 * pi / 4; sw = lambda p, i: v3(.9 * sin(a + i * 1.6) * (p[2] - 12) / 16, 0, .4 * sin(a + i * 2.4))
    s.leaves([(-6, 0, 22, 7, 6, 7), (6, 0, 22, 7, 6, 7), (0, -4, 20, 8, 5, 6), (0, 1, 28, 8, 6, 7)], GREEN, 200, 1.5, 3, sw, tone(GREEN[0], -.1), 1.5, (0, 0, 24, 13, 10, 13)); g = np.random.default_rng(4)
    for q in range(9): p = v3((g.random() - .5) * 21, -6.6, 17 + g.random() * 14); s.ball(p + sw(p, q), (1.5, 1.2, 1.5), rgb("f3a0ac") if q % 3 else rgb("ffe9e0"), n=7); s.ball(p + sw(p, q) + v3(0, -1.3, 0), (.6, .4, .6), GOLD, n=5)

LIDS = (0, .22, .5, .8, 1, 1)
def coffer(s, w, d, hh, lid, open_, c, gems=True, full=True):
    """сундук: окованный короб и выпуклая крышка на задней петле; open_ 0…1"""
    s.box(-w, w, -d, d, 1.4, hh, c, PLANK, DARKIN); s.box(-w - .7, w + .7, -d - .7, d, 0, 2.6, tone(c, -.22), WOOD)
    B0 = GOLD
    for x in (-w + .2, w - 2.8): s.box(x, x + 2.6, -d - .8, -d, 0, hh, B0, METAL)
    for x in (-w * .55, w * .55): s.box(x - 1.5, x + 1.5, -d - .8, -d, 0, hh, tone(B0, -.06), METAL); s.ball(v3(x, -d - 1, hh * .3), (.8, .5, .8), IVORY, n=5); s.ball(v3(x, -d - 1, hh * .7), (.8, .5, .8), IVORY, n=5)
    if gems:
        for x in (-w * .28, w * .28): s.star(x, hh * .36, -d - .5, 2.2, TEALC, GOLD)
    s.box(-w - .3, w + .3, -d - .6, -d, hh - 1.8, hh, B0, METAL)
    if open_ > 0:      # добыча видна, пока крышка идёт вверх
        s.box(-w + 1.4, w - 1.4, -d + 1.2, d - 1.2, hh - 5, hh - 1.2, DARKIN, PLAIN, DARKIN); g = np.random.default_rng(2)
        for q in range(26 if full else 0): s.ball(v3((g.random() - .5) * (w * 1.7), (g.random() - .5) * d * 1.3, hh - 1.4 + g.random() * 1.6), (1.6, 1.3, .8), GOLD if q % 4 else rgb("fff0a8"), METAL, n=6)
    # крышка — половина бочонка, вращается вокруг задней петли
    ang = radians(104) * open_; P, C, n = [], [], 13; cs, sn = cos(ang), sin(ang)
    turn = lambda y, z: (d + (y - d) * cs - z * -sn * 1.0, hh + (y - d) * -sn + z * cs)
    for x in np.linspace(-w - .4, w + .4, 41):
        row, cl = [], []
        for t in np.linspace(0, pi, n):
            y, z = -d * cos(t) * 1.04, lid * sin(t) ** .8 + 1.2; yy, zz = turn(y, z); row.append(v3(x, yy, zz)); f = abs(x) > w - 2.4 or abs(abs(x) - w * .55) < 1.6; cl.append(B0 if f else tone(c, .10 - .22 * (int(t * 6) % 2)))
        P.append(row); C.append(cl)
    s.sheet(P, C, PLAIN, True)
    for x in (-w - .4, w + .4):      # торцы крышки
        q = [turn(-d * cos(t) * 1.04, lid * sin(t) ** .8 + 1.2) for t in np.linspace(0, pi, n)]; m = turn(0, 0); s.new(); V = np.array([(x, m[0], m[1])] + [(x, a, b) for a, b in q]); s.raw(V, np.repeat(v3(1 if x > 0 else -1, 0, 0)[None], len(V), 0), np.repeat(tone(c, -.1)[None], len(V), 0), PLAIN, [[0, i, i + 1, i + 1] for i in range(1, len(V) - 1)])
    if open_ > .25: a, b = turn(-d, .6), turn(d, .6); s.quad([(-w, a[0], a[1]), (w, a[0], a[1]), (w, b[0], b[1]), (-w, b[0], b[1])], tone(c, -.42), PLANK, (0, -sn, -cs) if sn < .3 else (0, -1, .1)); s.quad([(-w * .8, a[0] - .3, a[1] - 1.4 * sn), (w * .8, a[0] - .3, a[1] - 1.4 * sn), (w * .8, b[0] - .3, b[1] + 1.4 * sn), (-w * .8, b[0] - .3, b[1] + 1.4 * sn)], tone(REDC, -.2), CLOTH, (0, -1, .1))
    a = turn(-d - .8, 1.0); s.box(-w - .4, w + .4, a[0] - .7, a[0] + .3, a[1] - 1.0, a[1] + .8, B0, METAL)
    if open_ < .05: s.box(-3, 3, -d - 2.0, -d - .6, hh - 4.6, hh + 2.6, tone(GOLD, .12), METAL); s.box(-.8, .8, -d - 2.4, -d - 1.8, hh - 2.8, hh + .4, INK); s.ball(v3(0, -d - 2.2, hh + .4), (1.2, .5, 1.2), INK, n=7)
    else: s.box(-2.4, 2.4, -d - 1.6, -d - .6, hh - 4.6, hh - .4, tone(GOLD, .12), METAL)
def chest(s, k): coffer(s, 17, 8, 13.5, 8, LIDS[k], rgb("8f5636"), True, k < 5)
def f_sunduk(s, k): coffer(s, 11, 5.4, 9.4, 5.6, LIDS[k], rgb("8f5636"), False, k < 5)

def fountain(s, k):
    st = rgb("d9c79c"); ph = k * 2 * pi / 6; wv = lambda a, z, j: 0
    s.lathe(0, 0, [(51, 0), (51.4, 1.4), (49.6, 3), (49.2, 10), (50.6, 11), (51, 13.6), (50, 14.6)], lambda a, z, j: st, STONE, n=96)
    s.lathe(0, 0, [(49.6, 3.4), (49.8, 9.6)], lambda a, z, j: [TEALC, BLUEC, GOLD, BLUEC][int(a / (2 * pi) * 72) % 4], SHINE, n=288); s.lathe(0, 0, [(50, 14.6), (45.6, 14.6)], lambda a, z, j: tone(st, .16), STONE, n=96); s.lathe(0, 0, [(45.8, 14.4), (45.0, 11)], lambda a, z, j: tone(BLUEC, .1) if int(a / (2 * pi) * 48) % 2 else IVORY, n=192)
    # вода: рябь расходится от струй и бежит к борту
    P, C = [], []; jets = [(-26, 0), (26, 0)]
    for r in np.linspace(.5, 45.2, 46):
        row, cl = [], []
        for a in np.linspace(0, 2 * pi, 120, endpoint=False):
            x, y = r * cos(a), r * sin(a); w = sum(sin(hypot(x - q, (y - e)) * .62 - ph) * max(0.0, 1 - hypot(x - q, y - e) / 34) for q, e in jets) + .55 * sin(x * .21 + y * .33 + ph) * sin(y * .27 - ph)
            row.append(v3(x, y, 11.6 + w * .25)); t = np.clip((r - 20) / 26, 0, 1); base = rgb("3bb2c8") * (1 - t) + rgb("1f7296") * t; cl.append(rgb("dff9f4") if w > 1.02 else (tone(base, .42) if w > .62 else (tone(base, -.18) if w < -.55 else base)))
        P.append(row); C.append(cl)
    m = Mesh(); m.grid(np.array(P), np.array(C), 1); s.mesh(m); s.n[-1] = np.repeat(unit(v3(-.25, -.3, .9))[None], len(s.n[-1]), 0)
    s.lathe(0, 0, [(9.4, 10), (9, 13), (6.4, 15), (4.6, 20), (6.4, 28), (4.4, 36), (4.0, 42), (6.6, 47)], st, STONE); s.ring(0, 0, 28, 6.5, .9, BLUEC, SHINE); s.ring(0, 0, 41, 4.2, .7, GOLD)
    s.lathe(0, 0, [(6.6, 47), (13, 50), (17, 53.6), (18, 56), (17, 56.6)], tone(st, .04), STONE, n=64); s.lathe(0, 0, [(17.2, 53.6), (17.9, 55.4)], lambda a, z, j: TEALC if int(a / (2 * pi) * 36) % 2 else tone(st, .1), n=144); s.disk(0, 0, 56.0, 15.8, rgb("3bb2c8"), n=40)
    for q in range(10): a = q * 2.4 + ph / 3; s.ball(v3(11 * cos(a), 11 * sin(a), 56.2), (2.2, 1.0, .3), rgb("dff9f4") if (q + k) % 3 == 0 else rgb("8fdbe0"), n=6)
    s.lathe(0, 0, [(2.6, 55), (2.2, 58), (3.4, 61), (2.2, 64), (1.0, 66)], GOLD, METAL)
def hypot(a, b): return sqrt(a * a + b * b)

def table(s, k):
    c = rgb("c08248"); s.lathe(0, 0, [(25, 15.4), (26.2, 16.4), (26, 18)], tone(c, -.10), WOOD, squash=.78, n=60); s.disk(0, 0, 18.2, 25.8, tone(c, .06), WOOD, squash=.78, n=60)
    for a in (-2.35, -.8, 1.0, 2.3): s.tube([v3(19 * cos(a), 14 * sin(a), 15.6), v3(20.4 * cos(a), 15 * sin(a), 8), v3(19.6 * cos(a), 14.6 * sin(a), 0)], [2.2, 1.6, 2.4], tone(DARKW, .05), WOOD, n=9)
    s.lathe(0, 0, [(21.6, 18.4), (22.4, 18.5)], tone(c, -.25), squash=.78, n=60)
    s.lathe(5, 2, [(2.4, 18.4), (4.2, 20), (4.4, 22.4), (2.8, 24.8), (1.6, 25.4)], rgb("2f6fb0"), SHINE); s.ball(v3(5, 2, 26.2), (1, 1, 1), GOLD, METAL, n=6); s.tube([v3(8.8, 2, 21), v3(11, 2, 22.4), v3(12.2, 2, 24.8)], [1.0, .8, .6], rgb("3b82c4"), SHINE, n=7); s.tube([v3(1, 2, 24), v3(-1.4, 2, 23), v3(.8, 2, 20.4)], [.6] * 3, rgb("3b82c4"), n=6)
    for x, y in ((-13, 1), (-3, -11), (17, -5)): s.lathe(x, y, [(1.8, 18.4), (3.0, 20.6)], IVORY, SHINE, squash=.9); s.disk(x, y, 20.4, 2.3, rgb("a8682c"), squash=.9)
    s.lathe(9, -9, [(6, 18.3), (6.4, 19.4), (4, 20.4)], rgb("dc9d4a"), squash=.85, cap=rgb("e8b060")); s.ball(v3(9, -9, 20.6), (2, 1.8, .4), rgb("b8702a"), n=7)

def cushion(s, k):
    s.pillow(0, 0, 4.2, 15.4, 9, 5.0, rgb("b8323c")); s.pillow(0, -1.0, 6.0, 9.4, 5.6, 3.8, rgb("d9563f")); s.decal(0, -1, 10.2, 6, GOLD, REDC, .62)
    for x in (-15.6, 15.6): s.ball(v3(x, -1, 4), (1.6, 1.4, 1.6), GOLD, METAL, n=7); s.tube([v3(x, -1.4, 3), v3(x * 1.03, -1.6, .8)], [1.0, 1.4], GOLD, n=6)

def sagana(s, k):
    """надгробие: ступенчатый камень с изразцовым поясом"""
    st = rgb("c4bfb4"); s.box(-22, 22, -8, 9, 0, 6, tone(st, -.18), STONE, tone(st, -.02)); s.box(-18.4, 18.4, -6, 7, 6, 21, tone(st, .02), STONE, tone(st, .16)); s.box(-16, 16, -6.6, -6, 10, 17.4, tone(BLUEC, -.1)); s.box(-13.6, 13.6, -4, 6, 21, 25, tone(st, .08), STONE, tone(st, .2)); s.box(-9.4, 9.4, -2.6, 5, 25, 29, tone(st, .12), STONE, tone(st, .26))
    for q in range(6): x = -13.2 + q * 5.3; s.star(x, 13.7, -7, 2.7, TEALC if q % 2 else IVORY, GOLD)
    s.box(-16.6, 16.6, -7, -6, 17.4, 18.4, GOLD); s.box(-16.6, 16.6, -7, -6, 9, 10, GOLD); s.tube([v3(8, -6.2, 21), v3(6.4, -6.2, 17), v3(9, -6.2, 12), v3(7.6, -6.2, 6)], [.45] * 4, tone(st, -.6), n=5)
    for q in range(16): a = -20 + q * 2.7; s.tube([v3(a, -8.4, 0), v3(a + (q % 3 - 1) * 1.4, -8.8, 3.4 + q % 4)], [.7, .15], rgb("6f9a48") if q % 2 else rgb("4f7a3c"), n=5) if q in (0, 1, 2, 3, 12, 13, 14, 15) else None

def well(s, k):
    st = rgb("b3a692"); n = 16
    for j in range(3):
        for q in range(n): a = (q + (j % 2) * .5) * 2 * pi / n; c = tone(st, (h2(q * 1., j * 1., 3) - .5) * .4); P = lambda r, d, z: (r * cos(a + d), r * .92 * sin(a + d), z); w = pi / n * .94; z0, z1 = j * 5 + .3, j * 5 + 4.8; s.new(); s.quad([P(20, -w, z0), P(20, w, z0), P(20, w, z1), P(20, -w, z1)], c, STONE, (cos(a), sin(a), 0)); s.quad([P(20, -w, z1), P(20, w, z1), P(14, w, z1), P(14, -w, z1)], tone(c, .14), STONE, (0, 0, 1))
    s.lathe(0, 0, [(19.4, 0), (19.4, 14)], tone(st, -.5), squash=.92); s.disk(0, 0, 14.4, 14.2, rgb("120c18"), squash=.92); s.lathe(0, 0, [(14.2, 14.7), (13.6, 9)], tone(st, -.45), squash=.92)
    for x in (-22, 22): s.beam((x, 1, 0), (x, 1, 53), 3.4, 3.4, WOODC); s.beam((x, 1, 38), (x * .7, 1, 51), 1.8, 1.8, tone(WOODC, -.1))
    s.beam((-25, 1, 53), (25, 1, 53), 4, 3.4, tone(WOODC, .1)); s.tube([v3(-22, 1, 44), v3(22, 1, 44)], [1.6, 1.6], tone(WOODC, .06), WOOD, n=10); s.tube([v3(-6, 1, 44), v3(6, 1, 44)], [3.0, 3.0], ROPEC, REED, n=12); s.tube([v3(22, 1, 44), v3(25.4, 1, 44), v3(25.4, 1, 39)], [1, 1, 1], IRONC, METAL, n=7)
    s.tube([v3(0, -1.6, 43), v3(0, -1.6, 30)], [.6, .6], ROPEC, n=6); s.lathe(0, -1.6, [(3.4, 19.6), (4.4, 26.6)], staves(rgb("9a6038"), 8, 2), n=64); s.disk(0, -1.6, 26.8, 3.6, rgb("2f7f9c"), SHINE); s.ring(0, -1.6, 21.6, 3.8, .6, IRONC); s.ring(0, -1.6, 25.4, 4.3, .6, IRONC); s.tube([v3(-4, -1.6, 26.6), v3(-2.6, -1.6, 30), v3(2.6, -1.6, 30), v3(4, -1.6, 26.6)], [.5] * 4, IRONC, METAL, n=6)

def wheel_(s, x, y, z, r, spokes=10, col=WOODC, turn=0.0):
    a = np.linspace(0, 2 * pi, 40, endpoint=False)
    for q, w, c in ((r, 1.5, tone(col, -.05)), (r * .97, .9, IRONC)): pass
    P = [v3(x + r * cos(t), y, z + r * sin(t)) for t in np.linspace(0, 2 * pi, 41)]; s.tube(P, [1.7] * 41, tone(col, .02), WOOD, n=8, cap=False)
    s.tube([v3(x + (r + 1.3) * cos(t), y, z + (r + 1.3) * sin(t)) for t in np.linspace(0, 2 * pi, 41)], [.7] * 41, IRONC, METAL, n=6, cap=False)
    for q in range(spokes): t = q * 2 * pi / spokes + turn; s.tube([v3(x, y - .4, z), v3(x + r * cos(t), y, z + r * sin(t))], [1.0, .85], tone(col, .14), WOOD, n=7)
    s.tube([v3(x, y + 1, z), v3(x, y - 3, z)], [2.8, 2.4], tone(col, -.08), WOOD, n=10); s.ball(v3(x, y - 3.2, z), (1.6, .7, 1.6), IRONC, METAL, n=8)

def cart(s, k):
    x0, x1 = -40, 14; c = WOODC; s.box(x0, x1, -8, 10, 24, 27, tone(c, -.05), WOOD, tone(c, .12))
    for j in range(2): s.box(x0, x1, -9, -8, 28.4 + j * 4.8, 32.2 + j * 4.8, tone(c, .05 + .08 * j), WOOD); s.box(x0, x1, 9.4, 10.4, 28.4 + j * 4.8, 32.2 + j * 4.8, tone(c, -.12), WOOD)
    for x in (x0 + 1, -24, -10, 5, x1 - 1): s.box(x - 1.1, x + 1.1, -10, -8.6, 23, 40, tone(c, .16), WOOD)
    for q in range(5): s.pillow(-33 + q * 10.4, 1, 35, 6.6, 8.6, 6.4, (rgb("ddc58e"), rgb("cdb07a"), rgb("e4cf9c"))[q % 3]); s.tube([v3(-33 + q * 10.4 + d, -8, 34) for d in (-2, 2)], [.5, .5], rgb("8a4f30"), n=5)
    s.beam((x1 - 4, -2, 25.4), (44, -2, 15), 2.8, 2.8, tone(c, .06)); s.beam((x1 - 4, 8, 25.4), (42, 8, 17), 2.8, 2.8, tone(c, -.08)); s.beam((38.6, -3, 16), (37.4, 9, 18), 2, 2, tone(c, .1)); wheel_(s, -14, 13, 19, 16, 12, tone(c, -.2)); wheel_(s, -14, -12, 19, 18, 12, c)

def hay(s, k):
    g = np.random.default_rng(6); q = lambda z: 1 - (z / 50) ** 2.1; s.lathe(0, 0, [(30.6 * sqrt(max(0, q(z))), z) for z in np.linspace(0, 49, 16)], tone(STRAW, -.34), REED, squash=.62, n=48); s.new(); keep = s.part; V, N, C = [], [], []
    for i in range(2600):
        a = g.random() * 2 * pi; z = 49 * g.random() ** 1.1; r = sqrt(max(0, q(z))) * 31.4; p = v3(r * cos(a), r * .62 * sin(a), z); n = unit(v3(cos(a), sin(a) * 1.4, .25 + z / 40)); d = unit(v3(g.normal() * .55, g.normal() * .3, -1)); d = unit(d - n * d.dot(n) * .8); w = np.cross(n, d) * .42; l = 2.2 + 2.6 * g.random(); c = tone(STRAW, g.normal() * .11 + (n @ L) * .16); V += [p - d * l + w + n * .4, p - d * l - w + n * .4, p + d * l - w, p + d * l + w]; N += [n] * 4; C += [c] * 4
    s.raw(np.array(V), np.array(N), np.clip(np.array(C), 0, 1), PLAIN, np.arange(len(V)).reshape(-1, 4), keep); s.beam((12, -2, 42), (18, -5, 55), 1.4, 1.4, WOODC); s.tube([v3(-20, -14, 26), v3(0, -20.4, 25), v3(20, -14, 26)], [.8] * 3, ROPEC, n=6)

def candle(s, k):
    s.lathe(0, 0, [(9, 0), (9.2, 1.4), (6.4, 3), (4, 4.4), (2.4, 7), (3.6, 10), (2.0, 13), (1.8, 20), (3, 22), (4.6, 24), (6.6, 25), (6.4, 26.2)], GOLD, METAL); s.lathe(0, 0, [(2.6, 26), (2.5, 34)], rgb("fff0d0"), cap=rgb("fff8e4")); s.ball(v3(-2.4, -1, 32), (.7, .7, 2), rgb("ffe6b4"), n=6)
    s.lathe(0, 0, [(.4, 34), (1.7, 36), (1.3, 38.4), (.2, 41)], rgb("ffd060"), GLOW, n=12)

def tandir(s, k):
    c = rgb("cc8d5c"); s.lathe(0, 0, [(17.6, 0), (18, 1.4), (17.4, 12), (15.4, 22), (12.4, 28.4), (11.6, 31.4), (10, 31.8)], lambda a, z, j: tone(c, .10 * sin(a * 3 + z * .2) - .04), PLASTER, n=60); s.lathe(0, 0, [(9.8, 31.8), (9, 29)], tone(c, -.4)); s.disk(0, 0, 30, 9, rgb("5a1c14")); g = np.random.default_rng(3)
    for q in range(16): a, r = g.random() * 6.28, 7 * sqrt(g.random()); s.ball(v3(r * cos(a), r * sin(a), 30.4), (1.5, 1.2, .7), (rgb("ff9a34"), rgb("ffd060"), rgb("d8431c"))[q % 3], GLOW, n=6)
    s.shape([(-5.4, 3), (5.4, 3), (5.2, 8), (3, 11), (0, 12.2), (-3, 11), (-5.2, 8)], -18.4, DARKIN, PLAIN)
    for q in range(6): s.ball(v3(-3.6 + q * 1.5, -18.8, 4 + (q % 2)), (1.2, .5, 1.1), (rgb("ff9a34"), rgb("d8431c"), rgb("ffd060"))[q % 3], GLOW, n=6)
    s.tube([v3(-14, -11, 21), v3(-12, -13, 14), v3(-13.4, -12.6, 8)], [.4] * 3, tone(c, -.5), n=5)

def kazan(s, k):
    for a in (-2.2, -.95, 1.6): s.tube([v3(8 * cos(a), 8 * sin(a), 7), v3(10.4 * cos(a), 10.4 * sin(a), 0)], [1.3, 1.1], IRONC, METAL, n=7)
    s.lathe(0, 0, [(3, 2), (8, 4), (11.6, 9), (12.6, 14), (13.4, 15.4), (13.2, 16.4)], rgb("4a4658"), METAL, n=48); s.disk(0, 0, 15.6, 12.2, rgb("d99a3a"), n=36); g = np.random.default_rng(5)
    for q in range(34): a, r = g.random() * 6.28, 10.4 * sqrt(g.random()); s.ball(v3(r * cos(a), r * sin(a), 16.2), (1.5, 1.1, .8), (rgb("f2bd58"), rgb("e07a2c"), rgb("9a5a30"), rgb("ffe2a0"))[q % 4], n=6)
    for x in (-1, 1): s.tube([v3(x * 12.6, -3, 13.6), v3(x * 15, -2, 14.6), v3(x * 15, 2, 14.6), v3(x * 12.6, 3, 13.6)], [.8] * 4, IRONC, METAL, n=6)

def hatch(s, k):
    """люк в мостовой: каменная рама, дубовые доски, кольцо; снят почти сверху"""
    s.box(-18, 18, 0, 24 / .91, -3, 0, rgb("a08e7c"), STONE); s.box(-15.4, 15.4, 2.4, 24 / .91 - 2.4, 0, .4, DARKIN)
    for q in range(6): s.box(-15 + q * 5, -10.4 + q * 5, 2.8, 24 / .91 - 2.8, .4, 1.4, tone(rgb("8f5636"), (q % 3) * .09 - .06), WOOD)
    for y in (6.4, 19.4): s.box(-15, 15, y - 1.3, y + 1.3, 1.4, 2.2, IRONC, METAL); [s.ball(v3(x, y, 2.4), (.8, .8, .5), tone(IRONC, .4), METAL, n=6) for x in (-12.6, -5, 5, 12.6)]
    s.lathe(0, 13, [(4.2, 1.6), (4.6, 2.6), (3.2, 2.8)], GOLD, METAL, n=24); s.disk(0, 13, 2.2, 2.6, DARKIN)

def throne(s, k):
    s.box(-26, 26, -11, 10, 0, 3.6, tone(GOLD, -.24), PLAIN, GOLD); s.box(-24, 24, -9, 10, 3.6, 17, GOLD, METAL); s.box(-19, 19, -10, -9, 6, 14, tone(REDC, -.2)); [s.star(-14 + q * 7, 10, -10.6, 2.8, TEALC, GOLD) for q in range(5)]
    s.pillow(0, -1, 19, 18, 9.6, 4, rgb("c8303c"))
    pts = [(-17, 17), (-17, 38)] + [(-17 * cos(t), 38 + 24 * sin(t) ** 1.1) for t in np.linspace(.1, pi / 2, 8)]; pts += [(-a, b) for a, b in pts[-2::-1]]; s.shape(pts, 8, tone(rgb("9c2436"), .05), CLOTH); s.tube([v3(a, 7.4, b) for a, b in pts], [2.6] * len(pts), GOLD, METAL, n=9)
    for a in range(-2, 3):
        for b in range(5): s.star(a * 6.4 + (b % 2) * 3.2, 25 + b * 6, 7.4, 1.3, GOLD) if abs(a * 6.4 + (b % 2) * 3.2) < 14 - max(0, b - 2) * 2.6 else None
    for x in (-1, 1): s.tube([v3(x * 22, -8, 3), v3(x * 22, -8, 24)], [3.6, 3.4], tone(GOLD, -.08), METAL, n=10); s.box(x * 22 - 3, x * 22 + 3, -8, 8, 22, 25.6, GOLD, METAL); s.ball(v3(x * 22, -9.6, 28), (4.4, 4, 4.4), GOLD, METAL, n=12); [s.ball(v3(x * 22 + e, -13.4, 28.6), (.7, .5, .8), INK, n=5) for e in (-1.6, 1.6)]; s.ball(v3(x * 22, -13.4, 26.6), (1.4, .8, .9), tone(GOLD, -.4), n=6); s.ball(v3(x * 17, 6, 39.6), (2.8, 2.4, 2.8), TEALC, SHINE, n=9)
    s.ball(v3(0, 6, 64), (3, 2.6, 3), TEALC, SHINE, n=9)

BATCH = {  # имя: (ширина, высота, кадров)
    "barrel": (22, 28, 1), "hbarrel": (34, 44, 1), "crate": (30, 30, 1), "sack": (24, 26, 1), "urn": (22, 30, 1), "kumgan": (26, 34, 1), "pillar": (26, 70, 1), "lampstand": (20, 66, 1), "lantern": (14, 20, 2),
    "tut": (86, 94, 32), "anar": (86, 94, 32), "plant": (30, 38, 4), "chest": (38, 30, 6), "f_sunduk": (26, 22, 6), "fountain": (106, 78, 6), "table": (54, 38, 1), "cushion": (34, 18, 1), "sagana": (46, 36, 1), "well": (54, 60, 1), "cart": (86, 66, 1), "hay": (66, 56, 1), "candle": (22, 38, 1), "tandir": (38, 38, 1), "kazan": (30, 24, 1), "hatch": (38, 26, 1), "throne": (58, 62, 1)}
# ---------- вторая партия: дворы, мастерские, дорога ----------
CLOTHS = [rgb(q) for q in ("8a2432", "2a7f86", "4a6a94", "5a3f86")]
def cloths():
    """краски караванов прямо из caravan.gd"""
    import re
    src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "caravan.gd"), encoding="utf-8").read(); return [rgb(q) for q in re.findall(r'"cloth": Color\("([0-9a-f]{6})', src)]

def pack_(s, x, y, z, w, d, hh, c, seed=1, eyes=False):
    """тюк: пухлый, перетянут верёвкой, кайма узором"""
    s.pillow(x, y, z + hh, w, d, hh, c, CLOTH, .42); rope = tone(ROPEC, .05)
    for q in (-.5, .5): s.tube([v3(x + w * q, y - d * (.98 if a == 0 else cos(a) ** .42 * 1.0) , z + hh + hh * 1.02 * sin(a)) for a in np.linspace(-1.35, 1.35, 13)], [.8] * 13, rope, n=6, cap=False)
    s.tube([v3(x + w * 1.0 * np.sign(cos(a)) * abs(cos(a)) ** .42, y + d * 1.02 * np.sign(sin(a)) * abs(sin(a)) ** .42, z + hh) for a in np.linspace(pi, 2 * pi, 21)], [.85] * 21, rope, n=6, cap=False)
    for q in range(int(w / 2.2)): u = -w * .78 + q * 3.5 * 1.0; s.shape([(x + u, z + hh * .62), (x + u + 1.2, z + hh * .62 + 1.2), (x + u, z + hh * .62 + 2.4), (x + u - 1.2, z + hh * .62 + 1.2)], y - d - .5, tone(c, .55), PLAIN) if abs(u) < w * .8 else None
    for q in (-.5, .5): s.ball(v3(x + w * q, y - d - .8, z + hh), (1.5, 1, 1.5), rope, n=7)
    if eyes: s.box(x - w * .42, x + w * .42, y - d - 1.6, y - d - .6, z + hh * 1.05, z + hh * 1.5, DARKIN); [s.ball(v3(x + e, y - d - 1.9, z + hh * 1.27), (1.7, .4, 1.6), IVORY, GLOW, n=8) for e in (-4, 4)]; [s.ball(v3(x + e, y - d - 2.6, z + hh * 1.24), (.8, .4, .9), INK, n=6) for e in (-3.4, 4.6)]
def bale(s, k): pack_(s, 0, 0, 0, 18, 9, 14, cloths()[k % 6], 7, k >= 6)
def bales(s, k): c = cloths()[k % 6]; pack_(s, -19, 2, 0, 17.4, 9, 14.6, c, 4); pack_(s, 19, 2, 0, 17.4, 9, 14.8, rgb("c9a878"), 5); pack_(s, 0, 1, 28, 17, 8, 12, tone(c, .14), 3)

def bricks(s, k):
    g = np.random.default_rng(2)
    for j in range(6):
        for q in range(6 - j // 2 - (j % 2)): x = -24 + j * 2.6 + q * 8.6 + (j % 2) * 3.4; c = tone(rgb("d09a66"), (g.random() - .5) * .4); s.box(x, x + 8, -7 + j * .4, 7 - j * .4, j * 5.4, j * 5.4 + 5, c, STONE, tone(c, .14))
    for x, y in ((-20, -14), (12, -15)): s.box(x, x + 8, y, y + 4, 0, 3.6, tone(rgb("c98a58"), .05), STONE, tone(rgb("d09a66"), .2))

def anvil(s, k):
    s.lathe(0, 0, [(12.6, 0), (12.2, 2), (11.4, 12), (11.8, 17)], staves(rgb("8a5636"), 13, 3, .06), n=104); s.disk(0, 0, 17, 11.4, tone(WOODC, .2), WOOD); s.ring(0, 0, 4, 12.2, .9, IRONC); s.ring(0, 0, 13, 11.6, .9, IRONC); c = rgb("7d8798")
    s.box(-7, 7, -4.6, 4.6, 17, 19.4, tone(c, -.15), METAL, c); s.box(-4, 4, -3.2, 3.2, 19.4, 24, tone(c, -.2), METAL); s.box(-10, 12, -5, 5, 24, 30, c, METAL, tone(c, .35)); s.tube([v3(-10, 0, 27.6), v3(-16, 0, 28.4), v3(-21, 0, 29.8)], [3.2, 2.1, .5], tone(c, .12), METAL, n=12)
    s.beam((2, -1, 31), (15, -3, 36.4), 1.5, 1.5, tone(WOODC, .1)); s.box(-2.6, 3, -3.6, 1.4, 30.2, 34.6, tone(IRONC, -.1), METAL, IRONC)

def loom(s, k):
    c = WOODC
    for x in (-28, 28): s.beam((x, 0, 0), (x, 0, 59), 4.4, 4.4, c); s.box(x - 3, x + 3, -5, 6, 0, 2.6, tone(c, -.14), WOOD)
    s.beam((-31, 0, 58), (31, 0, 58), 3.6, 3.6, tone(c, .1)); s.tube([v3(-26, -2, 52), v3(26, -2, 52)], [2, 2], tone(c, .16), WOOD, n=10); s.tube([v3(-26, -2, 14), v3(26, -2, 14)], [2.4, 2.4], tone(c, .02), WOOD, n=10)
    for q in range(23): x = -22 + q * 2; s.tube([v3(x, -2.6, 51), v3(x, -2.6, 38)], [.55, .55], rgb("fff2d8"), n=5)
    hue = [rgb(q) for q in ("c23a4a", "f0dfb8", "23929a", "e6b048", "5a3f86")]; P, C = [], []
    for z in np.linspace(38, 16, 45):
        P.append([v3(x, -3.2, z) for x in np.linspace(-23, 23, 93)]); C.append([hue[int((z + abs(((x + 60) % 15.4) - 7.7) * .9) / 3.4) % 5] for x in np.linspace(-23, 23, 93)])
    s.sheet(P, C); s.beam((-25, -4, 39.4), (25, -4, 39.4), 2, 2, tone(DARKW, .1)); s.beam((-28, -1, 26), (-28, -1, 26.1), 1, 1, c)
    for q in range(5): s.lathe(-17 + q * 8.6, -7, [(2.7, 0), (3.0, 1.4), (3.0, 4.6), (2.6, 6)], hue[q], CLOTH, squash=.9, cap=tone(hue[q], .3)); s.disk(-17 + q * 8.6, -7, 6.2, 1.0, DARKW)

def mill(s, k):
    """водяное колесо: лопасти идут, с них капает. Шестнадцать лопастей, восемь спиц: круг смыкается за 8 кадров"""
    r, c, t0 = 27, rgb("9a6a40"), k * 2 * pi / 64; z0 = 37
    for x in (-33, 33): s.beam((x, 5, 0), (x * .96, 5, z0 + 3), 4, 4, tone(c, -.12)); s.box(x - 4, x + 4, 1, 9, 0, 3, tone(c, -.2), WOOD)
    s.beam((-33, 5, z0), (33, 5, z0), 3, 3, tone(c, -.2))
    for y in (6, -6): s.tube([v3(r * cos(a), y, z0 + r * sin(a)) for a in np.linspace(0, 2 * pi, 49)], [1.7] * 49, tone(c, .1 if y < 0 else -.18), WOOD, n=7, cap=False); s.tube([v3(r * .55 * cos(a), y, z0 + r * .55 * sin(a)) for a in np.linspace(0, 2 * pi, 33)], [1.1] * 33, tone(c, 0 if y < 0 else -.2), WOOD, n=6, cap=False)
    for q in range(8):
        a = t0 + q * pi / 4; d = v3(cos(a), 0, sin(a))
        for y in (6, -6): s.tube([v3(0, y, z0), v3(0, y, z0) + d * r], [1.4, 1.2], tone(c, .16 if y < 0 else -.14), WOOD, n=7)
    for q in range(16): a = t0 + q * pi / 8; d, e = v3(cos(a), 0, sin(a)), v3(-sin(a), 0, cos(a)); m = v3(0, 0, z0) + d * (r + 3.4); wet = sin(a) < -.2; s.quad([m - d * 4 + v3(0, -8.4, 0), m + d * 4 + v3(0, -8.4, 0), m + d * 4 + v3(0, 8, 0), m - d * 4 + v3(0, 8, 0)], tone(c, -.18 if wet else .06), WOOD, e if e.dot(R.VIEW) > 0 else -e); s.quad([m - d * 4 + e * .9 + v3(0, -8.6, 0), m + d * 4 + e * .9 + v3(0, -8.6, 0), m + d * 4 - e * .9 + v3(0, -8.6, 0), m - d * 4 - e * .9 + v3(0, -8.6, 0)], tone(c, .02 if wet else .24), WOOD, (0, -1, 0))
    s.tube([v3(0, 7, z0), v3(0, -9.6, z0)], [4.2, 3.8], tone(c, -.1), WOOD, n=12); s.ball(v3(0, -10, z0), (2.4, 1, 2.4), IRONC, METAL, n=10)
    for q in range(9): x = -22 + q * 5.5; s.ball(v3(x, -9, 3 + ((q * 7 - k * 9 // 8) % 9) * .8), (.7, .5, 1.3), rgb("dff9f4"), GLOW, n=5)
    for q in range(12): x = -30 + q * 5.4; s.ball(v3(x + (k % 4) * 1.35, -10, 1 + (q + k // 4) % 2 * .6), (2.8, 1, .7), rgb("8fdbe0") if (q + k // 4) % 3 else rgb("e6fbf6"), n=6)

def arch_(s, w, look):
    """жилая перемычка над улочкой: зубцы, ставни, изразцовая кайма проёма"""
    wall = [rgb(q) for q in ("d2a070", "c48a5c", "dcb282", "b97f58")][look]; tile = [rgb(q) for q in ("177c80", "24569a", "a33d3a", "614282")][look]; wide = w * 16 + 9; half = w * 16 - 2; H = 98
    X = np.linspace(-half, half, 41); T = lambda x: 50.0 - 27 * (abs(x) / half) ** 1.7; s.new()
    for a, b in zip(X[:-1], X[1:]): s.quad([(a, 0, T(a)), (b, 0, T(b)), (b, 0, H), (a, 0, H)], wall, BRICK, (0, -1, 0))
    for a, b in zip(X[:-1], X[1:]): s.quad([(a, 0, T(a)), (b, 0, T(b)), (b, 20, T(b)), (a, 20, T(a))], tone(wall, -.62), BRICK, (0, 0, -1))
    for q in (-1, 1): s.box(min(q * half, q * wide), max(q * half, q * wide), 0, 20, 0, H, wall, BRICK, new=False)
    s.box(-wide, wide, 0, 20, H - .5, H, wall, BRICK, tone(wall, .2))
    P = [v3(x, -.6, T(x) + 2.4) for x in np.linspace(-half - 1.4, half + 1.4, 41)]; P = [v3(-half - 2.2, -.6, 0)] + P + [v3(half + 2.2, -.6, 0)]; s.tube(P, [2.6] * len(P), tile, SHINE, n=8, cap=False)
    for q in range(0, len(P) - 1): s.ball(P[q] + v3(0, -2.6, 0), (1.0, .4, 1.0), IVORY if q % 2 else GOLD, n=6)
    for q in range(int((T(half)) / 5)): [s.ball(v3(e * (half + 2.2), -3.2, 3 + q * 5), (1.0, .4, 1.0), IVORY if q % 2 else GOLD, n=6) for e in (-1, 1)]
    s.beam((-wide - .6, -2, 58), (wide + .6, -2, 58), 3, 3.6, tone(WOODC, -.1)); s.beams(-wide, wide, 55.4, 8, 1.4, 4)
    for q in range(w): x = -(w - 1) * 14 + q * 28; s.window(x, 66, 9, 17, OAK, 0, tone(tile, .05)); s.box(x - 9, x + 9, -4, 0, 62, 63.8, tone(wall, .3), PLASTER) ; s.pot(x - 6, 63.8, .55, rgb("b8623a"), -2.4); s.ball(v3(x - 6, -2.6, 70.4), (2.6, 2, 2.4), rgb("5a8f3f"), LEAF, n=8)
    s.belt(-wide, wide, H - 9, H - 3, tile); s.merlons(-wide, wide, H, tone(wall, .12), 10, 7, 7)
def arch2(s, k): arch_(s, 2, k)
def arch3(s, k): arch_(s, 3, k)

def cloth_wave(s, x, z, w, hh, ph, cols, y=0.0, power=1.0, n=13, m=17):
    """полотнище висит на верёвке: верх держится, низ ходит волной"""
    P, C = [], []
    for j in range(m):
        t = j / (m - 1); row, cl = [], []
        for i in range(n): u = i / (n - 1); a = ph + u * 2.6 + t * 1.8; row.append(v3(x + w * u + 2.3 * power * t ** 1.4 * sin(ph + t * 1.5), y - 3.2 * power * t * sin(a) , z - hh * t + 1.4 * power * t * cos(a) * .5)); cl.append(cols(u, t))
        P.append(row); C.append(cl)
    s.sheet(P, C)
def laundry_(s, w, k):
    hue = [rgb(q) for q in ("d8584a", "f0e6d0", "3f8f98", "e4b04a", "7a5aa0", "eef0ec")]; wide = w * 32 + 4; z = lambda x: 40 - 5 * sin((x + wide / 2) / wide * pi); s.tube([v3(x, 0, z(x)) for x in np.linspace(-wide / 2, wide / 2, 21)], [.6] * 21, ROPEC, n=5, cap=False); x, q = -wide / 2 + 6, 0; ph = k * 2 * pi / 8
    while x < wide / 2 - 15:
        ww, hh = 10 + (q * 5) % 7, 17 + (q * 7) % 11; c, d = hue[(q * 2 + w) % 6], hue[(q + 3) % 6]
        cloth_wave(s, x, z(x + ww / 2) - .4, ww, hh, ph + q * 1.7, lambda u, t, c=c, d=d, q=q: d if q % 2 == 0 and int(t * 14) % 5 in (2,) or t > .93 and q % 3 == 0 else c, -.8, .9)
        for e in (1.4, ww - 1.4): s.box(x + e - .7, x + e + .7, -2, 0, z(x + e) - 2, z(x + e) + 1.6, WOODC, WOOD)
        x += ww + 4 + (q * 3) % 5; q += 1
def laundry2(s, k): laundry_(s, 2, k)
def laundry3(s, k): laundry_(s, 3, k)

def silk(s, k):
    """отрез шёлка на стойке: четыре краски × четыре положения"""
    c = [rgb(q) for q in ("c62c50", "1f8f98", "7a3f9a", "e0a030")][k // 4]; ph = (k % 4) * pi / 2; w = 19
    for x in (-w, w): s.tube([v3(x, 1, 0), v3(x, 1, 50)], [1.4, 1.3], WOODC, WOOD, n=8); s.ball(v3(x, 1, 51), (2, 2, 2), GOLD, METAL, n=8); s.box(x - 3, x + 3, -3, 4, 0, 1.8, tone(WOODC, -.15), WOOD)
    s.tube([v3(-w - 2, 0, 48), v3(w + 2, 0, 48)], [1.3, 1.3], tone(WOODC, .12), WOOD, n=8)
    def col(u, t): a, b = (u * 3) % 1 - .5, (t * 4 + int(u * 3) * .5) % 1 - .5; r = abs(a) * 1.0 + abs(b) * 1.0; return GOLD if t > .95 or t < .03 else (IVORY if r < .16 else (tone(GOLD, .1) if r < .30 else c))
    cloth_wave(s, -w + 2, 48, w * 2 - 4, 42, ph, col, -1.6, 1.0, 45, 49)

def fence(s, k):
    c = WOODC
    for x in (-12, -4, 4, 12): s.beam((x, 0, 0), (x, 0, 21 + (x * 7 % 3)), 2.6, 1.8, tone(c, .06 * ((x // 4) % 3)))
    for z in (6.4, 14.6): s.beam((-15.4, -1.4, z), (15.4, -1.4, z), 2.2, 1.6, tone(c, -.08))

def post(s, k):
    c = WOODC; s.lathe(0, 0, [(10.6, -.6), (9, 1.4), (5, 2.8)], rgb("9a8f86"), STONE, cap=rgb("9a8f86")); s.lathe(0, 0, [(4.4, 1), (4.2, 60)], tone(c, .02), BARK, n=18); s.lathe(0, 0, [(5.4, 60), (5.6, 64), (4, 67)], tone(c, .12), WOOD, n=18, cap=tone(c, .25))
    for z in (45, 47.6, 50.2, 52.8): s.ring(0, 0, z, 4.5, 1.2, ROPEC, REED)

def ingots(s, k):
    c = rgb("7d8798")
    def one(x, z, y=0): s.new(); q = [(x - 8.4, y - 5, z), (x + 8.4, y - 5, z), (x + 6.6, y - 3.4, z + 6.4), (x - 6.6, y - 3.4, z + 6.4)]; s.quad(q, c, METAL, (0, -.96, .28)); s.quad([(x - 6.6, y - 3.4, z + 6.4), (x + 6.6, y - 3.4, z + 6.4), (x + 6.6, y + 3.4, z + 6.4), (x - 6.6, y + 3.4, z + 6.4)], tone(c, .3), METAL, (0, 0, 1)); s.quad([(x + 8.4, y - 5, z), (x + 8.4, y + 5, z), (x + 6.6, y + 3.4, z + 6.4), (x + 6.6, y - 3.4, z + 6.4)], tone(c, -.2), METAL, (.96, 0, .28))
    one(-9, 0); one(9, 0); one(0, 6.6); s.box(-2, 2, -5.6, 4, -.2, 13.8, tone(ROPEC, -.1), CLOTH)

def heap_(s, n, w, hh, seed):
    g = np.random.default_rng(seed)
    for q in range(n): t = g.random() ** .8; r = w * (1 - t) * sqrt(g.random()); a = g.random() * 2 * pi; s.lathe(r * cos(a), r * .6 * sin(a), [(1.9, t * hh), (2.0, t * hh + .7)], (GOLD, rgb("e0a030"), rgb("ffe08a"))[q % 3], METAL, n=12, squash=.9, cap=(rgb("ffe08a"), GOLD, rgb("fff2b4"))[q % 3])
    if w > 13:
        for x, z, c in ((-6, hh * .5, rgb("d8304a")), (7, hh * .35, rgb("2fae86")), (1, hh * .8, rgb("4a7ad8")))[:2 + (w > 18)]: s.ball(v3(x, -w * .5 * (1 - z / hh) - 2, z + 1), (1.8, 1.4, 1.7), c, SHINE, n=7)
def coinpile0(s, k): heap_(s, 26, 7, 6, 1)
def coinpile1(s, k): heap_(s, 60, 10.6, 9, 2)
def coinpile2(s, k): heap_(s, 110, 14.6, 13, 3)
def coinpile3(s, k): heap_(s, 170, 18.4, 17, 4)

def cotton(s, k):
    v, lean = k // 5, (k % 5 - 2) * 1.5; w = lambda p, i: v3(lean * max(0, p[2]) / 14, 0, 0); g = np.random.default_rng(11 + v)
    for q in range(5): x = -9 + q * 4.6; e = v3(x, -1, 18 - abs(q - 2) * 2); s.tube([v3(x * .25, 0, 0), e * v3(.7, 1, .6), e + w(e, 0)], [1.1, .8, .5], rgb("6a4a30"), n=6)
    cols = [rgb(q) for q in ("28492f", "3c6838", "5a8a42", "83a950")]; L_ = [(-7, 0, 11, 7, 5, 6), (7, 0, 11, 7, 5, 6), (0, -2, 14 + v * .6, 8, 5, 7)]; s.leaves(L_, cols, 90, 1.7, 3 + v, w, tone(cols[0], -.2), 1.3, (0, 0, 12, 14, 8, 10))
    for q in range(7 + v):
        p = v3(-11 + g.random() * 22, -5.4, 7 + g.random() * 13); p[2] = min(p[2], 20 - abs(p[0]) * .5); p = p + w(p, 0); s.tube([p + v3(0, .4, -2.6), p + v3(0, .2, -1)], [.6, 1.4], rgb("7a5232"), n=6)
        for d in ((-1.2, 0), (1.2, 0), (0, 1.2)): s.ball(p + v3(d[0], 0, d[1]), (1.7, 1.4, 1.6), rgb("fbf8f0"), n=7)

def scrolls(s, k):
    c = rgb("6b4030"); s.box(-15.6, 15.6, 0, 9, 0, 37, tone(c, -.35), PLANK, tone(c, .2)); s.box(-13.6, 13.6, -.4, 0, 2.4, 34.6, DARKIN); g = np.random.default_rng(3)
    for x in (-15.4, 15.4): s.box(x - 1.6, x + 1.6, -5, 1, 0, 37, c, WOOD)
    for z in (0, 12, 24, 35.4): s.box(-16.6, 16.6, -5.4, 1, z, z + 2.2, tone(c, .14), WOOD, tone(c, .3))
    for j in range(3):
        z = 2.2 + j * 12
        for q in range(5):
            x = -11 + q * 5.4
            if (q + j) % 5 == 3: s.box(x - 1.9, x + 1.9, -4, 0, z, z + 8.6, (BLUEC, REDC, TEALC)[j], PLAIN); s.box(x - 1.9, x + 1.9, -4.3, -4, z + 6, z + 7, GOLD)
            else:
                for e in range(2 + (q + j) % 2): px, pz = x + (e % 2 - .5) * 2.2 * (e < 2), z + 2 + (e // 2) * 3.4 + (0 if e < 2 else 0); s.tube([v3(px, 1, pz), v3(px, -4.4, pz)], [1.9, 1.9], rgb("ead9ae"), n=10); s.ball(v3(px, -4.6, pz), (.8, .4, .8), (REDC, DARKW)[q % 2], n=6)
    s.tube([v3(-9, -2, 38.6), v3(6, -2, 38.6)], [2, 2], rgb("ead9ae"), n=10); s.box(-2.6, -1, -4.2, 0, 37, 40.8, REDC)

def door_leaf(s, x0, x1, z0, z1, hinge, ang, y, col, deco):
    """створка на петле: ang — насколько ушла внутрь"""
    n0 = len(s.v); deco(x0, x1, z0, z1, y); c, q = cos(ang), sin(ang) * (1 if hinge == x0 else -1)
    for i in range(n0, len(s.v)):
        V = np.asarray(s.v[i], float).copy(); N = np.asarray(s.n[i], float).copy(); dx, dy = V[:, 0] - hinge, V[:, 1] - y; V[:, 0] = hinge + dx * c - dy * q; V[:, 1] = y + dx * q + dy * c; a, b = N[:, 0].copy(), N[:, 1].copy(); N[:, 0] = a * c - b * q; N[:, 1] = a * q + b * c; s.v[i], s.n[i] = V, N
OPEN = (0, .5, 1.0, 1.35)
def carved(s, col, stars=3):
    def f(x0, x1, z0, z1, y):
        s.box(x0, x1, y, y + 1.6, z0, z1, col, WOOD); n = stars; hh = (z1 - z0) / n; m = (x0 + x1) / 2
        for q in range(n): a, b = z0 + q * hh + 1.6, z0 + (q + 1) * hh - 1.6; s.box(x0 + 1.6, x1 - 1.6, y - .5, y, a, b, tone(col, -.22), WOOD); s.box(x0 + 2.6, x1 - 2.6, y - .8, y - .4, a + 1, b - 1, tone(col, .08), WOOD); s.star(m, (a + b) / 2, y - 1, min(hh * .3, (x1 - x0) * .30), GOLD, tone(col, -.3))
    return f
def hall(s, x, z, deep=24, warm=rgb("4a2c34")):
    """что видно за открытой дверью: пол, стены в темноте"""
    s.quad([(-x, 1, .3), (x, 1, .3), (x, deep, .3), (-x, deep, .3)], tone(warm, .12), PLANK, (0, 0, 1)); s.quad([(-x, deep, 0), (x, deep, 0), (x, deep, z), (-x, deep, z)], DARKIN, PLAIN, (0, -1, 0))
    for q in (-1, 1): s.quad([(q * x, 1, 0), (q * x, deep, 0), (q * x, deep, z), (q * x, 1, z)], tone(DARKIN, .06), PLAIN, (-q, 0, 0))
def gate_(s, W, H, k, wall, col, tile):
    """двустворчатые ворота в раме с изразцовым поясом; створки уходят внутрь"""
    for q in (-1, 1): s.box(min(q * W, q * (W - 4)), max(q * W, q * (W - 4)), 1, 8, 0, H, wall, PLASTER, tone(wall, .2))
    s.box(-W, W, 1, 8, H - 13, H, wall, PLASTER, tone(wall, .2)); s.box(-W + 3, W - 3, 0, 1, H - 12, H - 3, tile, GIRIH); s.box(-W + 2, W - 2, -.6, 1, H - 3, H - 1.6, GOLD); s.box(-W + 2, W - 2, -.6, 1, H - 13.6, H - 12, GOLD)
    for x in (-1, 1): s.box(min(x * (W - 5), x * (W - 1.4)), max(x * (W - 5), x * (W - 1.4)), 0, 4, 0, H - 13.4, tone(col, -.2), WOOD)
    m = W - 5.4; a = OPEN[k]
    if k: hall(s, m, H - 13)
    door_leaf(s, -m, -.4, .8, H - 14, -m, a, 1.4, col, carved(s, col)); door_leaf(s, .4, m, .8, H - 14, m, a, 1.4, tone(col, .04), carved(s, tone(col, .04)))
    if not k:
        for x in (-2.6, 2.6): s.tube([v3(x + 1.8 * cos(t), -.6, H * .40 + 1.9 * sin(t)) for t in np.linspace(0, 2 * pi, 15)], [.6] * 15, GOLD, METAL, n=6, cap=False); s.ball(v3(x, -.8, H * .40 + 2), (.9, .7, .9), GOLD, METAL, n=6)
def darvoza(s, k): gate_(s, 22, 64, k, rgb("c9a26c"), rgb("8a5232"), rgb("23929a"))
def house_door(s, k): gate_(s, 22, 60, k, rgb("c99a68"), rgb("8f5636"), rgb("23929a"))

def aivan(s, k):
    """айван под виноградом: помост, четыре резные колонны, тахта с подушками и чаем"""
    c = OAK; s.box(-58, 58, -13, 22, 0, 9, rgb("a57e55"), PLASTER, rgb("c49a68")); s.box(-13, 13, -17, -13, 0, 4.4, rgb("b48a5e"), PLASTER, rgb("d0a673")); s.box(-55, 55, 21, 22, 9, 62, rgb("4a3240"), PLANK)
    s.box(-41, 41, 0, 17, 9, 19, tone(c, -.1), WOOD, tone(c, .1)); [s.box(-38 + q * 6.4, -35 + q * 6.4, -.6, 0, 11, 16.6, tone(c, -.42)) for q in range(13)]; s.box(-41, 41, -.8, 17, 19, 22.4, REDC, CLOTH, tone(REDC, .1)); [s.box(-40 + q * 5, -38 + q * 5, -1.2, -.8, 20, 21.6, GOLD if q % 2 else TEALC) for q in range(17)]
    for x, q in ((-34, BLUEC), (-23, rgb("e0a53a")), (30, TEALC), (20, REDC)): s.pillow(x, 11, 26.4, 7, 4.4, 4.2, q)
    s.box(-9, 11, 3, 11, 25.6, 27.4, tone(c, .2), WOOD, tone(c, .3)); [s.box(x - 1, x + 1, 4, 6, 22, 26, DARKW) for x in (-7, 9)]; s.lathe(-1, 7, [(1.4, 27.4), (2.9, 29.4), (2.9, 31.6), (1.6, 33.6)], rgb("2f6fb0"), SHINE); s.lathe(6, 6, [(1.2, 27.4), (2, 29.6)], IVORY, SHINE)
    for x in (-52, -17.4, 17.4, 52): s.column(x, 9, 64, -9, 2.1, c)
    s.beam((-59, -9, 66), (59, -9, 66), 4, 4.4, tone(c, .1)); s.beam((-59, 18, 66), (59, 18, 66), 4, 4, c); [s.beam((x, -13, 69), (x, 21, 69), 2.2, 2.2, tone(c, .06)) for x in np.arange(-56, 57, 8)]
    cols = [rgb(q) for q in ("234a34", "36693c", "5a8f3f", "93b84c")]; s.leaves([(-54 + q * 10.8, -6 + (q % 3) * 7, 73 + (q * 5) % 3, 9, 8, 5.4) for q in range(11)], cols, 170, 1.8, 8, None, tone(cols[0], -.1), 1.4, (0, 0, 70, 60, 14, 9))
    for x in (-36, -30, 2, 7, 36, 41):
        for q, (a, b) in enumerate(((-1.7, 0), (1.7, 0), (0, -.4), (-1, -2.6), (1, -2.6), (0, -5))): s.ball(v3(x + a, -12.6, 64 + b), (1.7, 1.5, 1.7), rgb("7a3f8c") if (q + int(x)) % 2 else rgb("5e2f74"), SHINE, n=7)

def blue_pot(s, k): 
    s.lathe(0, 0, [(6, 0), (7, 1), (10.6, 7), (11.6, 12), (10, 17), (6.6, 20), (6.4, 22), (8, 23.6)], rgb("2b6fb4"), SHINE); s.lathe(0, 0, [(11.6, 10.4), (11.9, 12), (11.6, 14)], lambda a, z, j: IVORY if int(a / (2 * pi) * 20) % 2 else tone(BLUEC, -.1), n=80); s.disk(0, 0, 23, 7, SOIL); s.leaves([(-9, 0, 31, 8, 5, 6), (9, 0, 31, 8, 5, 6), (0, -1, 34, 8, 5, 7)], GREEN, 150, 1.7, 6, None, tone(GREEN[0], -.1), 1.5, (0, 0, 32, 18, 8, 10)); g = np.random.default_rng(2)
    for q in range(8): p = v3((g.random() - .5) * 30, -6, 29 + g.random() * 10); s.ball(p, (1.7, 1.2, 1.7), rgb("f08aa8"), n=7); s.ball(p + v3(0, -1.4, 0), (.6, .4, .6), GOLD, n=5)

def sofa(s, k):
    """диван: четыре поворота × две обивки"""
    c = rgb("a83850") if k < 4 else rgb("1f7f84"); view = k % 4; w, d = 37, 13; s.box(-w, w, -d + 2, d, 6, 12, tone(OAK, -.05), WOOD); s.box(-w, w, d - 3, d + 1, 6, 36, tone(OAK, -.08), WOOD, tone(OAK, .2)); s.box(-w - .6, w + .6, d - 3.6, d + 1.6, 34, 37, GOLD, GIRIH, tone(GOLD, .1))
    for q in range(3): x = -23 + q * 23; s.pillow(x, -1, 15.6, 11.8, 10.6, 5, c, CLOTH, .4); s.pillow(x, d - 5.4, 26, 11.4, 3.4, 8.4, tone(c, .1), CLOTH, .4); s.star(x, 26, d - 9.6, 5, GOLD, tone(c, -.2))
    for x in (-w, w): s.box(x - 3.4, x + 3.4, -d + .6, d, 6, 24, OAK, WOOD, tone(OAK, .24)); s.ball(v3(x, -d + .6, 22), (3.6, 1.6, 3.6), tone(OAK, .14), WOOD, n=10); s.star(x, 15, -d + .2, 2.6, GOLD)
    for x in (-w + 1, w - 1):
        for y in (-d + 3, d - 1): s.lathe(x, y, [(1.8, 0), (2.8, 2), (1.8, 4), (2.6, 6.4)], DARKW, WOOD)
    for q in range(17): s.box(-w + 4 + q * 4.1, -w + 5.8 + q * 4.1, -d + 1.2, -d + 2, 7, 10.6, GOLD if q % 2 else tone(c, .2))
    if view == 2: [s.box(-w + 2 + q * 8.2, -w + 9 + q * 8.2, d + 1, d + 1.6, 9, 33, tone(OAK, .06 * (q % 2)), WOOD) for q in range(9)]
    a = -view * pi / 2; M = np.array([[cos(a), -sin(a), 0], [sin(a), cos(a), 0], [0, 0, 1]])
    for i in range(len(s.v)): s.v[i] = np.asarray(s.v[i], float) @ M.T; s.n[i] = np.asarray(s.n[i], float) @ M.T
def divan(s, k): sofa(s, k * 2)
def divan_side(s, k): sofa(s, k * 2 + 1); s.scale(1, .78, 1)

def f_tahta(s, k):
    c = OAK; s.box(-27, 27, -8, 9, 3, 13, tone(c, -.06), WOOD, tone(c, .1)); [s.tube([v3(-24 + q * 4.4, -8.6, 4), v3(-24 + q * 4.4, -8.6, 8), v3(-24 + q * 4.4, -8.6, 12)], [.8, 1.5, .8], tone(c, .16), WOOD, n=7) for q in range(12)]; s.box(-28, 28, -9, 10, 13, 15, tone(c, .14), WOOD); s.box(-26, 26, -8.4, 9, 15, 18, BLUEC, CLOTH, tone(BLUEC, .1)); s.box(-26, 26, -8, 9, 18, 21, REDC, CLOTH, tone(REDC, .12))
    for q in range(12): s.box(-25 + q * 4.4, -23.4 + q * 4.4, -8.8, -8.4, 16, 17.4, GOLD)
    for x in (-16, 16): s.tube([v3(x - 8, 5, 24), v3(x + 8, 5, 24)], [4, 4], rgb("e6b048"), CLOTH, n=14); [s.ball(v3(x + e, 5, 24), (1.4, 3.4, 3.4), REDC, n=9) for e in (-8, 8)]
def f_tahta_side(s, k):
    """тахта поперёк комнаты (turns.gd): та же, повёрнутая боком"""
    f_tahta(s, k); M = np.array([[0, 1, 0], [-1, 0, 0], [0, 0, 1]])
    for i in range(len(s.v)): s.v[i] = np.asarray(s.v[i], float) @ M.T; s.n[i] = np.asarray(s.n[i], float) @ M.T
    s.scale(1.35, .78, 1)
def kurpacha(s, k):
    for q, c in enumerate((BLUEC, REDC, rgb("e6dcc0"), TEALC)): s.pillow((q % 2) * 1.2 - .6, 0, 2.6 + q * 4.6, 25, 8, 2.7, c, CLOTH, .3); [s.ball(v3(-20 + e * 5, -8.2, 2.6 + q * 4.6), (.9, .5, .9), GOLD, n=5) for e in range(9)]
    s.pillow(-14, 0, 21, 8, 5.4, 3, IVORY)
def kovyor_roll(s, k):
    s.tube([v3(-16.6, 0, 7), v3(16.6, 0, 7)], [7, 7], REDC, CLOTH, n=22, cap=False)
    for x, c in ((-13, GOLD), (-11.4, BLUEC), (11.4, BLUEC), (13, GOLD)): s.tube([v3(x - .6, 0, 7), v3(x + .6, 0, 7)], [7.3, 7.3], c, CLOTH, n=22, cap=False)
    for x in (-6.4, 0, 6.4): s.star(x, 7.4, -7.4, 3, IVORY, BLUEC)
    for r, c in ((6.8, tone(REDC, -.3)), (5.2, rgb("e6c890")), (3.8, tone(REDC, -.2)), (2.4, rgb("e6c890")), (1.2, DARKIN)): s.quad([], c, PLAIN) if False else s.lathe(0, 0, [(0.1, 0)], c) if False else None
    for r, c in ((6.9, tone(REDC, -.35)), (5.4, rgb("e6c890")), (3.9, tone(REDC, -.2)), (2.4, rgb("e6c890"))): s.new(); a = np.linspace(0, 2 * pi, 24, endpoint=False); q = 16.8 + (7 - r) * .1; V = np.array([(-q, 0, 7)] + [(-q, r * cos(t), 7 + r * sin(t)) for t in a]); s.raw(V, np.repeat(unit(v3(-1, -.6, .3))[None], 25, 0), np.repeat(c[None], 25, 0), PLAIN, [[0, 1 + i, 1 + (i + 1) % 24, 1 + (i + 1) % 24] for i in range(24)])
def suzani(s, k):
    for q, c in enumerate((TEALC, BLUEC, IVORY, REDC)): s.pillow(0, 0, 2.6 + q * 4.6, 15.4, 7, 2.7, c, CLOTH, .28); [s.star(-11 + e * 5.5, 2.8 + q * 4.9, -7.5, 1.7, GOLD if q != 2 else REDC) for e in range(5)]
def atlas(s, k):
    hue = [rgb(q) for q in ("e0473a", "f6d04a", "1f8f98", "fff2d8", "7a3f9a")]; P, C = [], []
    for a in np.linspace(-.6, 2.6, 25): P.append([v3(x, -7 * cos(a), 7 + 7 * sin(a)) for x in np.linspace(-13.4, 13.4, 61)]); C.append([hue[int((x + 30 + 4.4 * abs(((a * 7) % 6) - 3)) / 3.0) % 5] for x in np.linspace(-13.4, 13.4, 61)])
    s.sheet(P, C); s.tube([v3(-13.6, 0, 7), v3(-12.6, 0, 7)], [6.8, 6.8], tone(hue[0], -.3), n=18); s.tube([v3(-13.4, 0, 7), v3(14, 0, 7)], [1.4, 1.4], WOODC, WOOD, n=8)

# ---------- мебель домов (house_art.gd), имена с приставкой h_ ----------
def h_cupboard(s, k):
    """шкаф: 0 закрыт, 1 щель и глаза, 2–4 створки расходятся"""
    c = rgb("8f5434"); a = (0, .22, .5, 1.0, 1.5)[k]; s.box(-19.4, 19.4, 0, 13, 4, 66, tone(c, -.16), WOOD, tone(c, .1)); s.box(-17, 17, -.4, .2, 7, 59, DARKIN); s.box(-21, 21, -2, 14, 66, 69.4, tone(c, .2), WOOD, tone(c, .3)); s.box(-20, 20, -1.4, 0, 60.6, 65.6, tone(TEALC, -.1), GIRIH)
    if k > 1:
        for z in (24, 42): s.box(-17, 17, -.6, .4, z, z + 1.6, tone(c, -.05), WOOD)
        for q in range(4): s.pillow(-10 + q * 7, .2, 28 + (q % 2) * .6, 3, 1.6, 2.6, (REDC, BLUEC, rgb("e0a53a"), TEALC)[q]); s.lathe(-11 + q * 7.4, .4, [(1.4, 43.6), (2.4, 46), (1.4, 50)], (COPPER, IVORY, TEALC, COPPER)[q], SHINE, squash=.6)
        for q in range(3): s.pillow(-6 + q * 6, .2, 9.6, 5, 2, 2.4, (rgb("e6dcc0"), REDC, BLUEC)[q])
    for x in (-17.4, 17.4): s.box(x - 2, x + 2, -1, 3, 0, 4.6, tone(c, -.3), WOOD); s.box(x - 1.4, x + 1.4, -1.2, .6, 5, 61, tone(c, .06), WOOD)
    def leaf(x0, x1, z0, z1, y):
        s.box(x0, x1, y - 1.2, y, z0, z1, c, WOOD); m = (x0 + x1) / 2; H = (z1 - z0) / 2
        for q in (0, 1): a_, b_ = z0 + q * H + 2, z0 + (q + 1) * H - 2; s.box(x0 + 1.8, x1 - 1.8, y - 1.6, y - 1.1, a_, b_, tone(c, -.34), WOOD); s.box(x0 + 2.8, x1 - 2.8, y - 1.9, y - 1.5, a_ + 1, b_ - 1, tone(c, .08), WOOD); s.star(m, (a_ + b_) / 2, y - 2.2, 4.6, GOLD, TEALC)
    door_leaf(s, -16.2, -.3, 6, 60, -16.2, -a, -1, c, leaf); door_leaf(s, .3, 16.2, 6, 60, 16.2, -a, -1, c, leaf)
    if k == 0: [s.box(x - .9, x + .9, -3.6, -2, 30, 35, GOLD, METAL) for x in (-2.4, 2.4)]
    if k == 1: [s.ball(v3(x, -3.0, 44), (1.0, .4, 1.1), rgb("fff3c8"), GLOW, n=7) for x in (-2.0, 2.0)]

def h_topchan(s, k):
    c = OAK; s.box(-41, 41, -10, 14, 17, 21, c, WOOD, tone(c, .1)); s.box(-39, 39, 8, 10, 0, 17, DARKIN)
    for x in (-39, -13, 13, 39): s.lathe(x, -8, [(2.6, 0), (3, 1), (2, 4), (3, 8), (2, 12), (2.8, 17)], tone(c, .04), WOOD)
    for x in (-39, 39): s.lathe(x, 12, [(2.6, 17), (2, 24), (2.6, 34), (1.6, 40)], tone(c, .1), WOOD); s.ball(v3(x, 12, 41), (2.2, 2.2, 2.2), GOLD, METAL, n=8)
    s.beam((-40, 13, 38), (40, 13, 38), 2.6, 2.6, tone(c, .16)); [s.tube([v3(-35 + q * 5.4, 13, 21), v3(-35 + q * 5.4, 13, 29), v3(-35 + q * 5.4, 13, 37)], [.8, 1.5, .8], tone(c, .02), WOOD, n=7) for q in range(14)]
    s.box(-39.6, 39.6, -10.6, 12, 21, 23.4, REDC, CLOTH, REDC); s.box(-34, 34, -7, 9, 23.4, 23.7, BLUEC, CLOTH, tone(BLUEC, -.05)); [s.decal(-28 + q * 8, 1, 23.9, 4, GOLD, REDC, .9) for q in range(8)]; [s.box(-39 + q * 2.6, -37.8 + q * 2.6, -11.2, -10.6, 19.4, 21.6, IVORY, new=q == 0) for q in range(31)]
    for x in (-33, 33): s.tube([v3(x, -6, 27), v3(x, 9, 27)], [4, 4], TEALC, CLOTH, n=14); s.ball(v3(x, -6.6, 27), (3.6, 1, 3.6), GOLD, n=9)
    if k == 1: [s.ball(v3(x, -4, 9), (1.1, .4, 1.1), rgb("fff3c8"), GLOW, n=7) for x in (-2.4, 2.4)]

def h_tray(s, k):
    c = rgb("c08248"); s.lathe(0, 0, [(16, 7), (16.8, 8.2), (16.4, 9.6)], tone(c, -.08), WOOD, squash=.7, cap=tone(c, .08), n=48); [s.lathe(13 * cos(a), 8.6 * sin(a), [(1.2, 0), (1.8, 3), (1.2, 7)], DARKW, WOOD) for a in (-2.4, -.75, .75, 2.4)]
    s.lathe(0, 1, [(2.2, 9.6), (3.9, 11.4), (3.9, 13.6), (2.4, 15.8), (1, 17)], rgb("2f6fb0"), SHINE); s.ball(v3(0, 1, 17.6), (.9, .9, .9), GOLD, METAL, n=6); s.tube([v3(3.4, 1, 12.4), v3(5.4, 1, 13.4), v3(6.4, 1, 15.6)], [.9, .7, .5], rgb("3b82c4"), n=6)
    for x, y in ((-10, -1), (10, -2)): s.lathe(x, y, [(1.5, 9.8), (2.5, 11.8)], IVORY, SHINE); s.disk(x, y, 11.6, 1.9, rgb("a8682c"))
    s.lathe(-4, -6.4, [(4.6, 9.7), (4.8, 10.6), (3, 11.4)], rgb("dc9d4a"), cap=rgb("eab464"))

DYE5 = [rgb(q) for q in ("b23a35", "1d8280", "7a4a8c", "34669c", "b9762e")]
def h_blanket(s, k):
    c = DYE5[(k + 2) % 5]; P, C = [], []
    for y in np.linspace(9, -11, 17): P.append([v3(x, y, 2 + 8.4 * sin((x + 23) / 46 * pi) ** .8 * sqrt(max(0, 1 - ((y + 1) / 10.0) ** 2)) + .5 * sin(x * .9 + y)) for x in np.linspace(-22.6, 22.6, 61)]); C.append([IVORY if x < -18.6 else (GOLD if int((x + 40) / 4.6) % 3 == 0 else c) for x in np.linspace(-22.6, 22.6, 61)])
    s.sheet(P, C)

def h_hearth(s, k):
    """глиняный очаг: вытяжка, полка, зев с огнём; четыре кадра пламени"""
    c = rgb("cc9260"); s.lathe(0, 6, [(23, 35), (21, 37), (15, 45), (11.4, 55), (10, 66), (9.6, 76)], tone(c, .03), PLASTER, squash=.7, n=40); s.box(-23, 23, -4, 14, 0, 33, c, PLASTER); s.box(-24.4, 24.4, -6, 14, 33, 37, tone(c, .22), PLASTER, tone(c, .3)); s.box(-17, 17, -9, -4, 0, 2.4, tone(c, .12), PLASTER, tone(c, .2))
    pts = s.arch(0, 2.4, 26, 26, DARKIN, tone(c, -.22), PLAIN, -4.2, 1.6); ph = k * pi / 2
    for q in range(7): s.tube([v3(-8 + q * 2.6, -4.8, 4), v3(-6 + q * 2.1, -5, 6)], [1.6, 1.4], rgb("5a3426"), BARK, n=7)
    for q in range(9): s.ball(v3(-8.6 + q * 2.1, -5.4, 4.2 + (q * 5 % 3)), (1.6, .6, 1.2), (rgb("ff8a34"), rgb("d8431c"), rgb("ffc24a"))[(q + k) % 3], GLOW, n=6)
    for q, (x, hh) in enumerate(((-6.6, 8), (-2.8, 13), (1.8, 15), (6, 10))): e = 2.6 * sin(ph + q * 1.9); H = hh + e; b = .9 * sin(ph + q * 2.6); [s.shape([(x - w, 5), (x - w * .9, 5 + H * .4), (x + b * u - w * .2, 5 + H * .8 * u), (x + b * 2 * u, 5 + H * u), (x + w * .5 + b * u, 5 + H * .7 * u), (x + w, 5 + H * .3), (x + w * .8, 5)], -7.4 + 2 * u, cc, GLOW) for w, u, cc in ((2.9, 1, rgb("f0621e")), (1.9, .72, rgb("ffab3a")), (1.0, .46, rgb("fff0b0")))]
    s.lathe(14, -1, [(2, 37), (3, 38), (4.4, 41), (3.6, 44), (2.2, 46), (2.8, 47)], TEALC, SHINE); s.lathe(-15, -1, [(2.4, 37), (3.6, 40), (2.4, 42.6)], COPPER, METAL)
    s.box(15, 21, -4.4, -4, 14, 16, tone(c, -.3), BRICK)

def h_samovar(s, k):
    c = rgb("dfa038"); s.box(-17.4, 17.4, -8, 9, 15, 18, tone(OAK, .04), WOOD, tone(OAK, .2)); [s.lathe(x, y, [(1.8, 0), (2.4, 5), (1.6, 10), (2.2, 15)], DARKW, WOOD) for x in (-15, 15) for y in (-6, 7)]
    s.lathe(0, 0, [(6.6, 18), (7, 19), (4, 21), (4, 23), (8, 27), (10.6, 33), (10.4, 38), (7.4, 42), (7.8, 43.4), (4, 45), (3.4, 48), (4, 49), (1.6, 51)], c, METAL, n=40); s.ball(v3(0, 0, 53), (1.8, 1.8, 2), GOLD, METAL, n=9); [s.ring(0, 0, z, r, .6, tone(GOLD, .2)) for z, r in ((27, 8.1), (39, 10), (43, 7.8))]
    for x in (-1, 1): s.tube([v3(x * 9.4, 0, 38), v3(x * 13.6, 0, 39), v3(x * 13.6, 0, 33), v3(x * 9.8, 0, 31)], [1, 1.1, 1.1, 1], tone(c, .1), METAL, n=8)
    s.tube([v3(0, -9.6, 26), v3(0, -13.4, 25.4), v3(0, -13.8, 22.6)], [1.4, 1.2, .9], GOLD, METAL, n=8); s.ball(v3(0, -12.4, 28), (1.6, .8, 1.2), GOLD, METAL, n=7)
    for x in (-12, 12): s.lathe(x, -4, [(1.7, 18), (2.9, 20.6)], IVORY, SHINE); s.disk(x, -4, 20.3, 2.2, rgb("a8682c"))

def h_shelf(s, k):
    s.box(-23, 23, 0, 4, 0, 31, rgb("3a2230"), PLANK); [s.box(-23.6, 23.6, -5, 1, z, z + 2, tone(OAK, .06), WOOD, tone(OAK, .22)) for z in (0, 15)]; s.box(-23.6, 23.6, -3, 1, 30, 31.6, tone(OAK, .1), WOOD); hue = [COPPER, rgb("4a7ab8"), IVORY, rgb("d9a03a"), TEALC]
    for q in range(5):
        x = -18 + q * 9; a, b = hue[(q + k) % 5], hue[(q * 2 + k + 1) % 5]
        if (q + k) % 5 == 2: s.shape([(x + 4.6 * cos(t), 22 + 4.8 * sin(t)) for t in np.linspace(0, 2 * pi, 24, endpoint=False)], -1.4, IVORY, PLAIN); s.star(x, 22, -1.8, 3.2, BLUEC, GOLD)
        else: s.lathe(x, -1.6, [(1.8, 17), (3.2, 20), (2.6, 23), (1.2, 25), (1.8, 26.6)], a, SHINE, squash=.8)
        s.lathe(x, -1.6, [(2, 2), (2.9, 4.4), (3.1, 8), (2.4, 11)], b, SHINE, squash=.8) if q % 2 else s.lathe(x, -1.6, [(1.6, 2), (3.4, 5.4), (3.8, 6.4)], b, SHINE, squash=.8)

def h_bench(s, k):
    st = rgb("d2c6b0"); s.box(-34, 34, -5, 8, 0, 21, tone(st, -.1), STONE); s.box(-32, 32, -5.8, -5, 3, 18, tone(BLUEC, -.05)); s.box(-35.4, 35.4, -7, 9, 21, 27, tone(st, .04), STONE, tone(st, .16))
    for q in range(9): s.star(-28 + q * 7, 10.6, -6.2, 3.4, TEALC if q % 2 else IVORY, GOLD)
    [s.box(-32, 32, -6.4, -5.8, z, z + .9, GOLD) for z in (3.4, 17)]

def h_bundle(s, k): c = DYE5[k % 5]; s.pillow(0, 0, 6, 11, 7, 6, c, CLOTH, .7); s.tube([v3(0, -1, 11), v3(-3, -1, 15), v3(-7, -1, 18.4)], [2.2, 1.8, .5], tone(c, .12), CLOTH, n=8); s.tube([v3(0, -1, 11), v3(4, -1, 15), v3(7.6, -1, 17)], [2.2, 1.8, .5], tone(c, .05), CLOTH, n=8); s.ball(v3(0, -2, 12), (2.6, 2, 2), GOLD, n=8); [s.ball(v3(-6 + q * 3, -7, 6 + (q % 2) * 2), (.9, .4, .9), IVORY, n=5) for q in range(5)]

def h_casket(s, k):
    """шкатулка богача: пять положений крышки, внутри золото и камни"""
    c = rgb("6a2842"); coffer(s, 17.6, 8, 15, 7, LIDS[k], c, False, k < 5); s.box(-13, 13, -9.2, -8.4, 3.4, 11.6, tone(TEALC, -.05), GIRIH)
    if k == 0: [s.ball(v3(x, -5.6, 23), (1.8, 1.4, 1.8), rgb("e0453a"), SHINE, n=8) for x in (-9.6, 9.6)]
    elif k < 5: [s.ball(v3(x, -2, 15.6), (1.7, 1.4, 1.6), q, SHINE, n=7) for x, q in ((-9, rgb("e0304a")), (-2, rgb("2fae86")), (6, rgb("4a7ad8")))]

def h_wheel(s, k):
    """гончарный круг: кувшин крутится, четыре кадра"""
    s.lathe(0, 0, [(18.4, 2), (19, 3), (18.6, 5)], tone(WOODC, -.1), WOOD, cap=tone(WOODC, .06), n=48); s.lathe(0, 0, [(3, 5), (2.4, 12), (3, 20), (5, 23)], WOODC, WOOD); s.lathe(0, 0, [(15, 23), (15.4, 24), (15, 25.6)], tone(WOODC, .06), WOOD, cap=tone(WOODC, .2), n=48); a = k * pi / 8
    [s.tube([v3(12 * cos(a + q * pi / 2), 12 * sin(a + q * pi / 2), 25.8), v3(8 * cos(a + q * pi / 2), 8 * sin(a + q * pi / 2), 25.8)], [.7, .7], tone(WOODC, -.3), n=5) for q in range(4)]
    s.lathe(0, 0, [(5, 25.6), (7.6, 30), (8.6, 35), (7, 40), (3.4, 44), (3, 46), (4.4, 48)], lambda t, z, j: tone(rgb("bf7c52"), .16 if int(((t + a) / (2 * pi) * 16)) % 4 == 0 else 0), CLAY_, n=64); s.disk(0, 0, 47.6, 3.4, DARKIN)
CLAY_ = PLAIN

def h_door_poor(s, k):
    w = rgb("c49a6c"); [s.box(min(q * 17, q * 12), max(q * 17, q * 12), 2, 8, 0, 54, w, PLASTER, tone(w, .2)) for q in (-1, 1)]; s.box(-17, 17, 2, 8, 46, 54, w, PLASTER, tone(w, .2)); hall(s, 12, 48); s.beam((-14.6, 0, 47.6), (14.6, 0, 47.6), 4, 4.4, DARKW); [s.box(min(x * 11.6, x * 14), max(x * 11.6, x * 14), 0, 3, 0, 46, tone(DARKW, .05), WOOD) for x in (-1, 1)]; s.box(-19, 19, -5, 4, 0, 3, rgb("b3a692"), STONE)
    def leaf(x0, x1, z0, z1, y): s.box(x0, x1, y - 1, y, z0, z1, rgb("8a6038"), PLANK); [s.box(x0, x1, y - 2, y - 1, z, z + 3, tone(rgb("8a6038"), -.12), WOOD) for z in (8, 24, 40)]; s.ball(v3(x1 - 3.4, y - 2.4, 26), (1.5, .8, 1.5), IRONC, METAL, n=7)
    door_leaf(s, -11.4, 11.4, 3, 46, -11.4, OPEN[k], 1, 0, leaf)
    for q in range(9): s.ball(v3(15 + (q % 2) * 1.4, .8, 45 - q * 2.2), (1.3, 1, 1.8), rgb("c8302a"), SHINE, n=6)
def peak(w, h, n=17): return [(x, 3 + h * (.62 + .38 * (1 - abs(x / w) ** 1.6) ** .8)) for x in np.linspace(-w, w, n)]
def rim_(s, w, h, col, y, r): q = [(-w, 3)] + peak(w, h) + [(w, 3)]; s.tube([v3(a, y, b) for a, b in q], [r] * len(q), col, SHINE, n=8, cap=False)
def rich_wall(s):
    """портал в изразцах со стрельчатым проёмом насквозь"""
    q = peak(16.6, 50, 29); s.new(); c = tone(TEALC, .02)
    for (a, za), (b, zb) in zip(q[:-1], q[1:]): s.quad([(a, 2, za), (b, 2, zb), (b, 2, 66), (a, 2, 66)], c, GIRIH, (0, -1, 0)); s.quad([(a, 2, za), (b, 2, zb), (b, 9, zb), (a, 9, za)], tone(c, -.6), PLAIN, (0, 0, -1))
    for e in (-1, 1): s.box(min(e * 16.6, e * 24.6), max(e * 16.6, e * 24.6), 2, 9, 0, 66, c, GIRIH, TEALC, new=False)
    s.box(-24.6, 24.6, 2, 9, 65.6, 66, c, GIRIH, TEALC); hall(s, 15, 52)
    s.new(); w = rgb("6a3426")
    for (a, za), (b, zb) in zip(q[:-1], q[1:]): s.quad([(a, 3.4, 40), (b, 3.4, 40), (b, 3.4, max(40.1, zb)), (a, 3.4, max(40.1, za))], w, GRID, (0, -1, 0))
def h_door_rich(s, k):
    rich_wall(s); [s.box(-23 + q * 7.6, -18.6 + q * 7.6, 1, 6, 66, 69.6, IVORY if q % 2 else TEALC) for q in range(7)]; s.box(-25.6, 25.6, 1, 9, 63, 65, GOLD); s.box(-27, 27, -6, 4, 0, 3, rgb("d8cdb8"), STONE, rgb("efe6d4")); rim_(s, 18, 52, BLUEC, 1.4, 2.0); rim_(s, 16, 49, GOLD, 1.0, .9)
    f = carved(s, rgb("8a4a30")); door_leaf(s, -14.6, -.3, 3, 40, -14.6, OPEN[k], .6, 0, f); door_leaf(s, .3, 14.6, 3, 40, 14.6, OPEN[k], .6, 0, f)
    if not k: [s.tube([v3(x + 1.9 * cos(t), -1.4, 20 + 2 * sin(t)) for t in np.linspace(0, 2 * pi, 13)], [.6] * 13, GOLD, METAL, n=6, cap=False) for x in (-3, 3)]

BATCH.update({"bale": (42, 36, 12), "bales": (78, 68, 6), "bricks": (52, 42, 1), "anvil": (46, 42, 1), "loom": (66, 60, 1), "mill": (74, 74, 8), "arch2": (86, 102, 4), "arch3": (118, 102, 4), "laundry2": (72, 42, 8), "laundry3": (104, 42, 8), "silk": (42, 48, 16), "fence": (32, 24, 1), "post": (26, 68, 1), "ingots": (38, 28, 1),
    "coinpile0": (20, 14, 1), "coinpile1": (28, 18, 1), "coinpile2": (36, 22, 1), "coinpile3": (44, 26, 1), "cotton": (32, 28, 15), "scrolls": (34, 38, 1), "darvoza": (46, 62, 4), "house_door": (46, 58, 4), "aivan": (118, 82, 1), "blue_pot": (48, 46, 1), "divan": (78, 42, 4), "divan_side": (42, 78, 4), "f_tahta": (58, 30, 1), "f_tahta_side": (44, 62, 1), "kurpacha": (54, 22, 1), "kovyor_roll": (38, 18, 1), "suzani": (34, 22, 1), "atlas": (30, 18, 1),
    "h_cupboard": (44, 68, 5), "h_topchan": (86, 52, 2), "h_tray": (36, 22, 1), "h_blanket": (48, 26, 5), "h_hearth": (50, 76, 4), "h_samovar": (40, 58, 1), "h_shelf": (48, 30, 5), "h_bench": (72, 32, 1), "h_bundle": (26, 22, 5), "h_casket": (40, 32, 6), "h_wheel": (46, 50, 4), "h_door_poor": (40, 56, 4), "h_door_rich": (56, 70, 4)})
# ---------- воздух: дым, пламя, листья, брызги, голуби ----------
def puff(s, k):
    """клуб дыма: десять стадий, от плотного комка до рваного облака"""
    t = k / 9; g = np.random.default_rng(3); R0 = 3.6 + 8.2 * t ** .7
    for q in range(9):
        a = q * 2.4; d = (0 if q == 0 else (.62 if q < 5 else .95)) * R0 * .62; r = R0 * (.62 if q == 0 else .46 - .02 * (q % 3)) * (1 - .35 * max(0, t - .55) * (q % 2 + .6)); s.ball(v3(d * cos(a + t * .9), -2 + (q % 3), 14 + d * .82 * sin(a + t * .9)), (r, r, r * .92), rgb("ffffff"), n=12)
        s.p[-1][:] = 1
def flame(s, k):
    """язык пламени: три слоя, верх рвётся и уходит искрой"""
    ph = k * 2 * pi / 8
    for q, (H, w, c, y) in enumerate(((25, 6.2, rgb("e8481c"), 0), (18.5, 4.5, rgb("ff8e22"), -1), (12.5, 3.1, rgb("ffc94a"), -2), (7.4, 1.9, rgb("fff6c4"), -3))):
        for e, (x0, hk, wk, sh) in enumerate(((0, 1, 1, 0), (-2.9, .62, .62, 1.9), (2.9, .70, .6, 3.7))):
            if q == 3 and e: continue
            h_ = H * hk * (1 + .13 * sin(ph * (2 if e else 1) + sh + q)); L_, R_ = [], []
            for j in np.linspace(0, 1, 11): w_ = w * wk * (1 - j) ** .72 * (.70 + .5 * sin(min(1, j * 2.4 + .3) * pi * .62)); x = x0 * (1 - j * .5) + sin(ph + j * 3.2 + sh) * j * 3.0; L_.append((x - w_, j * h_)); R_.append((x + w_, j * h_))
            s.shape(L_ + R_[::-1], y - e * .1, c, GLOW)
    x = 4 * sin(ph); s.ball(v3(x, -4, 20 + k * .9), (.8, .5, .9), rgb("ffb648"), GLOW, n=6) if k < 6 else None; s.ball(v3(-x * .8, -4, 17 + ((k + 4) % 8) * 1.0), (.7, .5, .7), rgb("ff7a2c"), GLOW, n=6)

LEAFS = ("f7b8cc", "7fae48", "e2a332", "c4502a", "e9ecf2")
def leaf(s, k):
    """лепесток, зелёный, жёлтый и красный лист, перо: каждый кувыркается за восемь кадров"""
    kind, a = k // 8, (k % 8) * pi / 4; c = rgb(LEAFS[kind]); long, wide = ((2.4, 1.9), (3.5, 1.7), (3.5, 1.8), (3.6, 2.2), (4.6, 1.2))[kind]; P, C = [], []
    from body import rx, ry, rz
    M = rz(a * .5 + .6) @ rx(a) @ ry(.5 + .4 * sin(a))
    for u in np.linspace(-1, 1, 9):
        w = wide * (1 - abs(u) ** 2.2) ** .8 * (1 if kind != 0 else (1.15 if u > 0 else .7)); P.append([v3(u * long, v * w, .9 * (v * v) + .5 * u * u) @ M.T + v3(0, 0, 6) for v in (-1, -.5, 0, .5, 1)]); C.append([tone(c, (.25 if v == 0 and kind else 0) + .12 * u) for v in (-1, -.5, 0, .5, 1)])
    s.sheet(P, C, PLAIN)

def splash(s, k):
    """венчик от капли: шесть стадий, капли разлетаются"""
    t = k / 5; r = 2 + 7 * t ** .7; hh = 7 * sin(pi * min(1, t * 1.15 + .12)); c = rgb("bfeaf6"); w = rgb("f4feff")
    s.lathe(0, 0, [(r + .8, 0), (r + 1.2, .3), (r + .6, .5)], c, PLAIN, squash=.8)
    if hh > .6: s.lathe(0, 0, [(r * .72, .2), (r * .95, hh * .55)], tone(c, .1), PLAIN, squash=.8, n=28); [s.ball(v3(r * (1 + .25 * (q % 2)) * cos(a), r * .8 * sin(a), hh * (.8 + .35 * (q % 3))), (.95 - .3 * t,) * 3, w, GLOW, n=6) for q, a in enumerate(np.linspace(0, 2 * pi, 9)[:-1])]

def pigeon(s, k):
    """голубь боком: стоит, два шага, клюёт, восемь взмахов; три окраски"""
    kind, f = k // 12, k % 12; body = rgb(("8d9bb0", "ebe8e0", "a8795c")[kind]); neck = rgb(("3f8f7c", "d6cfc2", "7a4636")[kind]); dark = tone(body, -.42); fly = f >= 4; peck = f == 3; z = 6.8 if not fly else 11; head = v3(5.6, -.4, z + 4.6) if not (peck or fly) else (v3(7.4, -.4, z - 4.2) if peck else v3(7.2, -.4, z + 1.8)); lift = 0 if not peck else -1
    if f == 1: head = head + v3(1.2, 0, 0)
    s.tube([v3(-5.4, 0, z - .6 - lift), v3(-1, 0, z), v3(3, 0, z + .6 + lift)], [1.7, 3.2, 2.7], body, n=12); s.tube([v3(-4.4, 0, z - .4), v3(-8.4, 0, z - 1.0 + (1.2 if fly else 0))], [1.7, 1.4], dark, n=8, flat=.4)
    s.tube([v3(3, -.2, z + .8 + lift), (v3(3, -.2, z + .8) + head) / 2, head], [2.2, 1.7, 1.5], neck, SHINE, n=9); s.ball(head, (1.75, 1.6, 1.6), tone(body, -.05), n=9); s.tube([head + v3(1.4, 0, -.2), head + v3(3.4, 0, -.7)], [.7, .25], rgb("e8c48a"), n=6); s.ball(head + v3(.7, -1.5, .3), (.55, .4, .55), rgb("e0632a"), GLOW, n=5)
    if not fly:
        s.ball(v3(-1.4, -2.2, z + .2), (4.4, 1.4, 2.3), tone(body, -.10), n=10); [s.box(x - .5, x + .5, -3.9, -3.4, z - 1.6, z + 1.6, tone(dark, -.35)) for x in (-3, -.6)]
        d = (0, 1.7, -1.7, 0)[f]; [s.tube([v3(x, y, z - 2.6), v3(x + e, y, .2)], [.42, .4], rgb("b8604a"), n=5) for x, y, e in ((1.0, -1, d), (-.8, 1, -d))]
    else:
        a = (f - 4) * 2 * pi / 8; up = sin(a) * 1.05 + .18
        for e in (1, -1):
            P, C = [], []
            for u in np.linspace(0, 1, 8): fold = up - .55 * cos(a) * u; y = -e * (1.4 + 11 * u * cos(fold)); zz = z + 1 + 11 * u * sin(fold); P.append([v3(x0, y, zz) for x0 in (3.0 - 3.4 * u, 1 - 2.6 * u, -1.6 - 2.6 * u, -4.2 - 1.8 * u)]); C.append([tone(body, .1 - .25 * u), body, tone(body, -.1), dark if u < .8 else tone(dark, -.3)])
            s.sheet(P, C)

def weak_wall(s, k):
    """слабое место в стене подземелья: перекошенная кладка, в щелях тёплый свет; второй кадр — пролом с нишей"""
    g = [rgb(q) for q in ("6f6a80", "807a90", "5f5a72")]; H = 38; W = 17.5
    s.box(-W, W, 1, 3, 0, H, rgb("33293a") if not k else DARKIN, PLAIN)
    if k: s.box(-10, 10, .4, 1, 2, 27, rgb("0e0914"), PLAIN); s.box(-9, 9, -.2, .6, 2, 9, rgb("3a2230"), PLAIN); s.box(-7, 7, -.8, .2, 2, 5, rgb("6a3a2c"), PLAIN)
    for j in range(7):
        z = j * 5.5
        for q in range(-3, 4):
            x = q * 9 + (4.5 if j % 2 else 0); a, b = max(-W, x - 4.2), min(W, x + 4.2); u = h2(x, z, 5)
            if b - a < 2: continue
            hole = (x / 11.5) ** 2 + ((z - 14) / 16.0) ** 2
            if k and hole < 1.0 + .3 * (u - .5): continue
            out = (.2 + 2.6 * u) * (1 if hole < 1.3 else .3); s.box(a + .3 * u, b - .3 * (1 - u), -1.6 - out, 1, z + .3 + .7 * u * (hole < 1.3), z + 5.0, tone(g[int(u * 3) % 3], (u - .5) * .3), STONE)
    if not k:
        for P in ([(-9, 4), (-5, 10), (-7, 16), (-1, 21), (-3, 27), (2, 33)], [(-5, 10), (2, 12), (7, 8)], [(-1, 21), (6, 23), (10, 29)]):
            s.tube([v3(x, -4.6, z) for x, z in P], [.55] * len(P), rgb("ff9a3a"), GLOW, n=5)
    for q in range(9 if k else 4): u, w = h2(q, 1., 9), h2(q, 2., 9); s.box(-15 + 30 * u - 2, -15 + 30 * u + 2 + 2 * w, -7 - 3 * w, -4, 0, 2 + 3 * w, tone(g[q % 3], (w - .5) * .3), STONE)
BATCH.update({"weak_wall": (44, 44, 2)})

# ---------- третья партия: ярусы подземелья (strata.gd) ----------
def coffer_of(s, metal, *a, **kw):
    """тот же сундук с другой оковкой"""
    global GOLD
    was = GOLD; GOLD = metal; coffer(s, *a, **kw); GOLD = was
def chest_iron(s, k):
    """окованный: железные полосы, большой замок"""
    c = rgb("4c4a58"); coffer_of(s, rgb("a9b4c4"), 18, 8.6, 14.5, 7, LIDS[k], c, False, k < 5)
    for x in (-15, -9, 9, 15):
        for z in (3.6, 11.6): s.ball(v3(x, -9.8, z), (1.0, .6, 1.0), rgb("e4ecf4"), METAL, n=6)
    if not k: s.box(-4.6, 4.6, -11.8, -9.2, 6, 16.4, rgb("7a8496"), METAL); s.tube([v3(-3, -10.4, 16), v3(-3, -10.4, 19.4), v3(0, -10.4, 21), v3(3, -10.4, 19.4), v3(3, -10.4, 16)], [1.0] * 5, rgb("c9d4e0"), METAL, n=8); s.box(-.9, .9, -12.3, -11.7, 8.6, 12.4, INK)
def chest_dark(s, k):
    """проклятый: чёрное дерево, цепи и красный глаз вместо замка"""
    coffer_of(s, rgb("8a5aa8"), 17, 8, 13.5, 8, LIDS[k], rgb("2f2238"), False, k < 5)
    if not k:
        for sx in (1, -1):
            for q in range(9): t = q / 8; s.ball(v3(sx * (17 - 34 * t), -9.4 - 1.2 * sin(pi * t), 21 - 19 * t), (1.5, .9, 1.2) if q % 2 else (1.0, .9, 1.7), rgb("b0a4c0"), METAL, n=6)
        s.ball(v3(0, -10.2, 11.4), (3.6, 1.6, 3.0), rgb("ffe2c0"), GLOW, n=9); s.ball(v3(0, -11.6, 11.4), (1.7, .8, 2.0), rgb("f0302c"), GLOW, n=8); s.ball(v3(0, -12.4, 11.4), (.6, .4, 1.5), INK, n=6)
    else: [s.ball(v3(x, -9.0, z), (1.3, .7, 1.3), rgb("f0302c"), GLOW, n=6) for x, z in ((-9, 6), (9, 6))]
def mimic(s, k):
    """сундук-оборотень: 0 притворяется, 1 приоткрыл глаз, 2-3 жуёт, 4 пасть настежь, 5 лежит"""
    o = (0, .06, .20, .42, .62, 1)[k]; coffer(s, 17, 8, 13.5, 8, o, rgb("8f5636"), True, False)
    if not k: return
    ang = radians(104) * o; hz = 13.5 + 16.5 * sin(ang); hy = 8 - 16.5 * cos(ang)
    if k < 5:
        s.box(-15, 15, -7.4, 6, 12.6, 13.2, rgb("7a1c2c"), PLAIN)
        for q in range(8): x = -14 + q * 4; s.tube([v3(x, -8.4, 13.4), v3(x, -9.0, 13.4 + 2.2 + 2.6 * min(1, o * 2.4))], [1.5, .15], IVORY, SHINE, n=6); s.tube([v3(x + 1.9, hy - .6, hz), v3(x + 1.9, hy - 1.4, hz - 2.0 - 2.6 * min(1, o * 2.4))], [1.4, .15], IVORY, SHINE, n=6)
        for x in (-7, 7): s.ball(v3(x, hy + 1.6, hz + 5.4), (3.0, 2.4, 3.2), rgb("fff0a0"), GLOW, n=9); s.ball(v3(x, hy - .8, hz + 5.0), (1.0, .8, 2.0), INK, n=7)
    if k in (2, 3, 4): t = k - 2; s.tube([v3(0, 0, 13.4), v3(2, -8.6, 14.8), v3(4 - t * 3, -13, 9 - t * 2), v3(6 - t * 5, -15, 3.4)], [3.0, 3.4, 2.8, 1.0], rgb("e05a6a"), SHINE, n=10, flat=.45)

def crystal(s, k):
    """соляной кристалл: друза из граней"""
    g = np.random.default_rng(3 + k); cols = [rgb(q) for q in ("e8f4ff", "c8def4", "f4d8ec")]
    for q in range((7, 5, 9)[k]):
        a = g.random() * 2 * pi; r = 2 + 9 * g.random(); L_ = (30, 17, 40)[k] * (1 - r / 16) + 6; w = 2.4 + 3.2 * (1 - r / 14); b = v3(r * cos(a), r * .7 * sin(a), 0); d = unit(v3(cos(a) * .10 * r * .4, sin(a) * .3 * .3, 1)); c = cols[q % 3]
        s.lathe(0, 0, [(w * .8, 0), (w, L_ * .2), (w * .86, L_ * .78), (.15, L_)], lambda t, z, j, c=c: tone(c, .16 if int(t / (2 * pi) * 6) % 3 == 0 else (-.16 if int(t / (2 * pi) * 6) % 3 == 1 else 0)), SHINE, n=6, turn=g.random())
        i = len(s.v) - 1; v = np.asarray(s.v[i], float); s.v[i] = v + np.outer(v[:, 2], (d - v3(0, 0, 1))) + b
    s.lathe(0, 0, [(13, .2), (10, 2.0), (3, 3.2)], rgb("dcd6e6"), STONE, squash=.6, n=24)
def timber(s, k):
    """крепь рудника: два столба, матица, фонарь на гвозде"""
    c = rgb("8a5a38")
    for x in (-19, 19): s.beam((x, 0, 0), (x * .96, 0, 52), 5.4, 5.4, c, BARK); s.beam((x, -1, 40), (x * .62, -1, 52), 3.2, 3.0, tone(c, -.1), WOOD); s.lathe(x, 0, [(5.4, 0), (4.4, 2.4), (1, 3)], rgb("6a5a52"), STONE, squash=.7, n=14)
    s.beam((-25, 0, 54.6), (25, 0, 54.6), 6, 6, tone(c, .06), BARK)
    for x in (-19, 19): s.tube([v3(x - 3.4, -3.2, 51), v3(x + 3.4, -3.2, 57)], [.9, .9], ROPEC, n=6); s.tube([v3(x + 3.4, -3.2, 51), v3(x - 3.4, -3.2, 57)], [.9, .9], ROPEC, n=6)
    s.tube([v3(0, -3.4, 52), v3(0, -3.6, 46)], [.4, .4], IRONC, METAL, n=5); s.lathe(0, -3.6, [(2.6, 38), (3.0, 39), (2.4, 45), (.8, 46.4)], rgb("ffb84a"), GLOW, n=10); s.ring(0, -3.6, 38.4, 3.0, .7, IRONC); s.ring(0, -3.6, 45, 2.6, .6, IRONC)
def ore_cart(s, k):
    """вагонетка с рудой"""
    c = rgb("6a4a3a")
    for x in (-10, 10):
        for y in (-7, 7): s.tube([v3(x, y - 1.2, 4.4), v3(x, y + 1.2, 4.4)], [4.4, 4.4], IRONC, METAL, n=14); s.ball(v3(x, y - 1.6, 4.4), (1.2, .8, 1.2), tone(IRONC, .4), METAL, n=6)
    s.box(-16, 16, -8, 8, 7, 20, c, PLANK, DARKIN)
    for x in (-16, -1.4, 13.2): s.box(x, x + 2.8, -8.9, -8, 6.6, 20.6, IRONC, METAL)
    s.box(-17, 17, -8.8, -8, 18.4, 21, IRONC, METAL); g = np.random.default_rng(6)
    for q in range(16): s.ball(v3((g.random() - .5) * 26, (g.random() - .5) * 12, 20 + 4 * g.random()), (2.6 + 1.6 * g.random(),) * 3, rgb("e8924a") if q % 4 == 0 else tone(rgb("6f6a80"), (g.random() - .5) * .4), METAL if q % 4 == 0 else STONE, n=5)
def cocoon(s, k):
    """кокон: кого-то замотали; второй уже пустой"""
    c = rgb("dcd8e8"); s.lathe(0, 0, [(3, 0), (7.6, 4), (9.0, 14), (8.0, 26), (5.4, 34), (1.6, 40)], lambda a, z, j: tone(c, .16 * sin(a * 3 + z * .5) - .06), CLOTH, squash=.86, n=40)
    for q in range(8): z0 = 3 + q * 4.4; r = 9.4 * sin(pi * (.16 + .7 * z0 / 40)) + .6; s.tube([v3(r * cos(a), .86 * r * sin(a), z0 + 2.4 * sin(a + q * 1.3)) for a in np.linspace(0, 2 * pi, 19)], [.55] * 19, tone(c, .3), PLAIN, n=5)
    for x, z in ((-14, 36), (13, 30), (-15, 4), (15, 3)): s.tube([v3(x * .4, -2, z * .8 + 3), v3(x * 1.2, -2, z)], [.7, .3], tone(c, .2), PLAIN, n=5)
    if k: s.ball(v3(1, -7.0, 18), (4.4, 2.6, 9), DARKIN, n=10); s.ball(v3(1, -8.6, 12), (2.6, 1.4, 2.6), IVORY, n=8); [s.ball(v3(1 + e, -9.8, 12.4), (.8, .5, .9), INK, n=5) for e in (-1.1, 1.1)]
def spike_rock(s, k):
    """скальный клык; в трещинах огонь"""
    g = np.random.default_rng(12 + k); c = rgb("5a4650"); hh = (44, 28)[k]
    for x, y, h_, r in ((0, 0, hh, 9), (-9, -2, hh * .55, 6), (9, -3, hh * .42, 6)): s.lathe(x, y, [(r * (1 - t) ** .8 * (1 + .16 * sin(q * 2.1)) + .2, h_ * t) for q, t in enumerate(np.linspace(0, 1, 9))], lambda a, z, j: tone(c, (h2(int(a * 3), j * 1., 4) - .5) * .4), STONE, squash=.8, n=22)
    for P in ([(-3, 5), (-1, 11), (-4, 17), (0, 24)], [(-1, 11), (3, 14), (2, 19)]): s.tube([v3(x, -8.2 * (1 - z / hh) - .8, z * hh / 44) for x, z in P], [.9, .8, .7, .3][:len(P)], rgb("ffa63a"), GLOW, n=6)
def slab_tomb(s, k):
    """каменная плита могилы; второй кадр сдвинута"""
    c = rgb("9a94a4"); s.box(-22, 22, -9, 9, 0, 9, tone(c, -.12), STONE); s.box(-20, 20, -9.4, -9, 2, 7, tone(c, -.3), STONE)
    if k: s.box(-20, 20, -7, 7, 8.6, 9.2, DARKIN); s.box(-13, 27, -10, 8, 9.2, 12.6, tone(c, .08), STONE); s.tube([v3(-15, -4, 9.6), v3(-18, -9, 9), v3(-19, -10.4, 4)], [1.2, 1.1, .9], IVORY, n=6)
    else: s.box(-24, 24, -10.4, 10, 9, 12.6, tone(c, .08), STONE); s.box(-17, 17, -6, 6, 12.6, 13.4, tone(c, .2), STONE)
def big_jug(s, k):
    """кувшин в рост вора: синяя полива, треснул или цел"""
    c = rgb("3a7fa8" if not k else "8a5a44"); band = rgb("e8dcb4")
    s.lathe(0, 0, [(6.4, 0), (8, 2), (13, 11), (14.6, 20), (12.4, 29), (7.4, 35), (5.8, 38), (7.4, 41), (7.6, 42)], lambda a, z, j: band if j in (3,) and int(a * 5) % 2 else (tone(c, .10) if j % 2 else c), SHINE, n=48); s.disk(0, 0, 42, 6.2, DARKIN)
    for x in (-1, 1): s.tube([v3(x * 6, 0, 38), v3(x * 13, 0, 38), v3(x * 14, 0, 31), v3(x * 11.6, 0, 27)], [1.5, 1.6, 1.5, 1.3], tone(c, .06), SHINE, n=8)
BATCH.update({"chest_iron": (42, 34, 6), "chest_dark": (40, 34, 6), "mimic": (40, 40, 6), "crystal": (30, 34, 3), "timber": (54, 62, 1), "ore_cart": (40, 32, 1), "cocoon": (30, 42, 2), "spike_rock": (32, 46, 2), "slab_tomb": (52, 24, 2), "big_jug": (32, 46, 2)})

def stele(s, k):
    """камень черты: красный, зелёный, синий пояс; четвёртый кадр погас"""
    c = rgb("8a8496"); hue = [rgb("c8402e"), rgb("3fa060"), rgb("3a7ac0"), rgb("5a5666")][k]
    s.box(-13, 13, -7, 7, 0, 5, tone(c, -.14), STONE); s.box(-11, 11, -5.6, 5.6, 5, 8, tone(c, .04), STONE)
    s.box(-9, 9, -4, 4, 8, 36, c, STONE); s.box(-10.4, 10.4, -5, 5, 36, 39.5, tone(c, .12), STONE)
    s.box(-9.4, 9.4, -4.5, 4.4, 10, 13, hue, SHINE); s.box(-9.4, 9.4, -4.5, 4.4, 31.6, 34.6, hue, SHINE)
    s.box(-7, 7, -4.4, -4, 15, 30, tone(c, -.42), STONE)
def lavh(s, k):
    """резная складная подставка со свитком; второй кадр пустая"""
    c = rgb("8f5636")
    for x in (-1, 1):
        s.tube([v3(x * 10, -4, 0), v3(-x * 9, -4, 19)], [1.7, 1.5], c, n=6); s.tube([v3(x * 10, 4, 0), v3(-x * 9, 4, 21)], [1.7, 1.5], tone(c, -.08), n=6)
    s.box(-13, 13, -7, 7, 17.6, 20, tone(c, .10)); s.box(-13.6, 13.6, -8, -7, 17, 21.4, rgb("d8a848"), SHINE)
    if not k:
        s.box(-10, 10, -5.4, 5.4, 20, 21.2, rgb("efe0b8"))
        for x in (-1, 1): s.tube([v3(x * 10.4, -6.4, 21.8), v3(x * 10.4, 6.4, 21.8)], [2.2, 2.2], rgb("e2cc98"), n=10); s.tube([v3(x * 10.4, -7.8, 21.8), v3(x * 10.4, -6.2, 21.8)], [1.3, 1.3], rgb("b8493c"), n=8)
BATCH.update({"stele": (34, 48, 4), "lavh": (36, 34, 2)})

BATCH.update({"puff": (28, 28, 10), "flame": (18, 28, 8), "leaf": (11, 11, 40), "splash": (24, 14, 6), "pigeon": (26, 24, 36)})
AIR = ("puff", "flame", "leaf", "splash", "pigeon")
TILT = {"weak_wall": 12, "puff": 0, "flame": 0, "leaf": 20, "splash": 26, "pigeon": 28, "hatch": 62, "tut": 17, "anar": 17, "fountain": 20, "arch2": 17, "arch3": 17, "darvoza": 17, "house_door": 17, "h_door_poor": 17, "h_door_rich": 17, "mill": 14, "f_tahta": 30, "suzani": 24, "h_topchan": 30, "h_blanket": 40, "cushion": 42}
SCALE = {"h_hearth": (1, 1, .94), "plant": (1, .7, 1), "urn": (1, .7, .97), "kumgan": (1, .7, 1), "tandir": (1, .9, .92), "arch2": (1, 1, .97), "arch3": (1, 1, .97), "tut": (.95, .95, .92), "anar": (.95, .95, .92), "fountain": (1, 1, .84), "throne": (1, 1, .87), "kazan": (.88, .88, .88), "hay": (.95, .95, .88), "candle": (1, 1, .88), "cart": (.95, 1, .95), "lampstand": (1, 1, .97), "cushion": (.95, 1, 1)}
if __name__ == "__main__":
    quick = "--quick" in only; only = [q for q in only if q != "--quick"]; note = os.path.join(folder, "info.gd"); info = json.loads(open(note).read().split("ALL := ")[1]) if os.path.exists(note) else {}
    for name in only or BATCH:
        w, h, n = BATCH[name]; out = []; B.tilt(TILT.get(name, 24))
        for k in range(n):
            if quick and n > 6 and k % WAVES: continue
            s = Prop(); globals()[name](s, k); s.scale(*SCALE.get(name, (1, 1, 1))); out.append(shot(s, w, h, len(name), **({"cast": False, "rim": name in ("pigeon",), "soft_edge": .15} if name in AIR else {}), wear=max(0.0, k / 9 - .35) * .82 if name == "puff" else 0.0))
        out, w, h = trim(out, w, h, name)
        pack(out, os.path.join(folder, name + ".webp")); info[name] = [w, h, len(out)]; print("DONE", name, len(out), flush=True)
    open(note, "w").write("extends RefCounted\n# Пишет tools/blender/props.py: имя → ширина, высота, сколько кадров\nconst ALL := {\n" + ",\n".join("\t\"%s\": %s" % (q, info[q]) for q in sorted(info)) + "}\n")
