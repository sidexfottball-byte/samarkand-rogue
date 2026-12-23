# blender -b --factory-startup --python wonders.py -- <папка> [имя…]
# Большие здания города. Размер картинки и низ те же, что у прежних рисунков, поэтому игра ставит их на то же место.
import sys, os
at = sys.argv.index("--"); folder, only = sys.argv[at + 1], sys.argv[at + 2:]
sys.argv = sys.argv[:at + 2]
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np, render as R
from build import *
SAND, BLUE, SKY, NAVY, TIMBER = rgb("cbb487"), rgb("1f8fb0"), rgb("7fdce0"), rgb("1d5f8c"), rgb("a5703f")
CREAM = rgb("f1e3bd"); FIRE = rgb("ffb43c")

def drum(s, x, y, z0, z1, r, col, mat=BRICK, n=48): s.tube([v3(x, y, z0), v3(x, y, z1)], [r, r], col, mat, n=n, cap=False)
def ring(s, x, y, z, r, col, h=1.6, n=48): s.tube([v3(x, y, z - h / 2), v3(x, y, z), v3(x, y, z + h / 2)], [r, r * 1.012 + .8, r], col, PLAIN, n=n, cap=False)

def around(s, x, y, r, a, z0, z1, wide, col, mat=PLAIN, out=.6):
    """плитка на круглой стене: a — угол от зрителя"""
    P = [(x + (r + out) * sin(a + d), y - (r + out) * cos(a + d), z) for d, z in ((-wide, z0), (wide, z0), (wide, z1), (-wide, z1))]; s.quad(P, col, mat, (sin(a), -cos(a), 0))

def curved_arch(s, x, y, r, a, z, wide, h, fill, frame, mat=PLAIN):
    """стрельчатая ниша на круглой стене"""
    for q, col, o, m in ((1.32, frame, .5, PLAIN), (1.0, fill, .9, mat)):
        w, top, pts = wide * q, h * (1 + (q - 1) * .4), []
        for t in np.linspace(0, 1, 8): pts.append((-w * cos(t * pi / 2) ** .8, z + top * (.62 + .38 * sin(t * pi / 2))))
        pts = [(-w, z)] + pts + [(-p, b) for p, b in pts[-2::-1]] + [(w, z)]; c = [(x + (r + o) * sin(a), y - (r + o) * cos(a), z + top * .45)]; V = np.array(c + [(x + (r + o) * sin(a + d), y - (r + o) * cos(a + d), b) for d, b in pts]); k = len(pts); s.new()
        s.raw(V, np.repeat(v3(sin(a), -cos(a), 0)[None], k + 1, 0), np.repeat(np.asarray(col, float)[None], k + 1, 0), m, [[0, 1 + i, 1 + (i + 1) % k, 1 + (i + 1) % k] for i in range(k)])

def squash(s, k):
    """круглое основание стоит у прямой стены: глубину сжимаем, чтобы низ не выгибался"""
    for i in range(len(s.v)): s.v[i] = np.asarray(s.v[i], float) * v3(1, k, 1); n = np.asarray(s.n[i], float) * v3(1, 1 / k, 1); s.n[i] = n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-6)

def minaret(s, x, y, h, r=8.0, col=SAND, tile=BLUE, done=1.0):
    """ствол сужается, пояса изразцов винтом, балкон на сталактитах, головка с куполком"""
    q = lambda z: r * (1 - .26 * z / h); s.tube([v3(x, y, 0), v3(x, y, 7)], [r * 1.35, r * 1.2], tone(col, -.06), BRICK, n=24, cap=False); s.tube([v3(x, y, z) for z in np.linspace(6, h * done, 9)], [q(z) for z in np.linspace(6, h * done, 9)], col, BRICK, n=24, cap=False)
    for k, z in enumerate(np.arange(20, h * done - 10, 27)):
        ring(s, x, y, z - 1, q(z), CREAM, n=24); ring(s, x, y, z + 13, q(z + 13), CREAM, n=24)
        for j in range(4):
            for i in range(-4, 5): around(s, x, y, q(z), i * .38 + j * .19 * (1 if k % 2 else -1), z + 1 + j * 2.8, z + 3.6 + j * 2.8, .13, tile if j % 2 else CREAM, out=.4)
    if done < 1: return
    s.tube([v3(x, y, h - 5), v3(x, y, h - 2), v3(x, y, h), v3(x, y, h + 2)], [q(h), r * .95, r * 1.25, r * 1.3], tone(col, .1), PLAIN, n=20, cap=False)
    s.tube([v3(x, y, h + 2), v3(x, y, h + 3)], [r * 1.25] * 2, tone(col, .2), n=20); s.tube([v3(x, y, h + 2), v3(x, y, h + 12)], [r * .55] * 2, rgb("4a3a40"), n=12)
    for i in range(8): a = i * pi / 4 + .2; s.tube([v3(x + r * .98 * sin(a), y - r * .98 * cos(a), h + 3), v3(x + r * .98 * sin(a), y - r * .98 * cos(a), h + 11)], [.8, .8], CREAM, n=6, cap=False)
    s.tube([v3(x, y, h + 11), v3(x, y, h + 13)], [r * 1.2] * 2, tone(col, .15), n=20); s.dome(x, y, h + 13, r, tile, SKY, 10, 1.25, 0)

def gur_dome(s):
    x, r = 134, 80; y = r
    minaret(s, 17, 14, 158); minaret(s, 251, 14, 158)
    drum(s, x, y, 0, 66, r - 4, SAND); ring(s, x, y, 5, r - 3.6, CREAM, 3); ring(s, x, y, 64, r - 3.6, CREAM, 3)
    for k in range(-26, 27): around(s, x, y, r - 4, k * .058, 7.4, 11, .02, BLUE if k % 2 else CREAM); around(s, x, y, r - 4, k * .058, 57, 61, .02, BLUE if k % 2 else CREAM)
    a = r - 4; s.tube([v3(x, y, 14), v3(x, y, 54)], [a + .5] * 2, NAVY, PLAIN, n=48, cap=False); ring(s, x, y, 14, a + .6, GOLD, 1.8); ring(s, x, y, 54, a + .6, GOLD, 1.8)
    bar = lambda t0, t1, z0, z1: [around(s, x, y, a, u, z0, z1, .024, CREAM, out=1.1) for u in np.arange(t0 + .024, t1, .048)]
    for k in range(-6, 7):                                                                   # огромные буквы куфи по кругу
        c = k * .25; bar(c - .10, c - .05, 18, 50); bar(c - .05, c + .10, 18, 23.5); g = k % 3
        if g == 0: bar(c + .05, c + .10, 23.5, 42); bar(c - .05, c + .05, 36.5, 42)
        elif g == 1: bar(c + .05, c + .10, 30, 50); bar(c, c + .05, 30, 35.5)
        else: bar(c + .02, c + .07, 23.5, 50); bar(c - .05, c + .02, 44.5, 50)
    s.dome(x, y, 68, r - 1, BLUE, SKY, 32, 1.52, 0); s.tube([v3(x, y, 66), v3(x, y, 69)], [r - 1, r + 1], rgb("e6cfa0"), n=48, cap=False)
    squash(s, .55)

def bibi_portal(s):
    b = SAND * np.array([1.0, .96, .92]); minaret(s, 47, 14, 172, 10.5, b, rgb("2478b4")); drum(s, 254, 14, 0, 108, 11.5, b, BRICK, 24)
    for k in range(8): a = k * pi / 4; s.box(254 + 9 * cos(a) - 2.5, 254 + 9 * cos(a) + 2.5, 12 + 9 * sin(a), 16 + 9 * sin(a), 104, 108 + 3 + (k * 5) % 9, tone(b, -.1 * (k % 2)), BRICK)
    x0, x1 = 66, 236; cx, w, h = 150, 50, 128
    s.box(x0, cx - w - 1, 0, 34, 0, 162, b, BRICK, tone(b, .15)); s.box(x0, x1, 30, 34, 0, 60, tone(b, -.45), BRICK)
    for k in range(20):                                                                      # над аркой и справа кладка рваная
        q = cx - w - 1 + k * 7.4; top = 162 if q < 152 else 162 - (q - 150) * .68 - (k * 7 % 5) * 2.6; d = abs(q + 3.7 - cx) / w; low = 0 if d >= 1.03 else 127
        s.box(q, q + 7.4, 0, 34, low, max(top, low + 5), b, BRICK, tone(b, .15), new=k == 0)
    s.new(); t = np.linspace(0, pi / 2, 60); ax, az = 49.5 * np.cos(t) ** .9, 128 - 99 * .62 + 99 * .62 * np.sin(t) ** 1.15
    for q in range(-51, 51): s.box(cx + q, cx + q + 1, 0, 34, 0 if abs(q + .5) > 49.5 else float(np.interp(abs(q + .5), ax[::-1], az[::-1])), 128, b, BRICK, new=False)
    s.box(cx - w, cx + w, 26, 27, 0, 128, rgb("2a2030"), BRICK); pts = s.arch(cx, 0, 2 * w - 1, h, rgb("231a28"), None, PLAIN, 25)
    pts = [(cx + (p - cx) * 1.0, z) for p, z in pts]; s.tube([v3(a, -.5, b_) for a, b_ in pts], [3.0] * len(pts), GOLD, PLAIN, n=8, cap=False); s.tube([v3(cx + (a - cx) * 1.08, -.2, b_ * 1.022) for a, b_ in pts], [2.4] * len(pts), rgb("1f4f8f"), PLAIN, n=8, cap=False)
    for k in range(5): q = 112 + k * 19; s.arch(q, 0, 13, 42, rgb("120c18"), tone(b, -.2), PLAIN, 24, 1.4)
    s.box(68, 86, -1.4, 0, 4, 156, rgb("1f6fa8"), GIRIH); s.box(66.6, 68, -2, 0, 3, 157, GOLD); s.box(86, 87.4, -2, 0, 3, 157, GOLD); s.box(68, 142, -1.4, 0, 142, 156, rgb("1f6fa8"), GIRIH); s.box(68, 142, -2, 0, 140.6, 142, GOLD); s.box(66.6, 142, -2, 0, 156, 157.6, GOLD)
    T = lambda a, c, r=1.5, col=TIMBER: s.tube([v3(*a), v3(*c)], [r, r], col, WOOD, n=7)      # леса, лестницы и журавль
    for k in range(5): q = 162 + k * 22; T((q, -7, 0), (q, -7, 148 - k * 7)); T((q, -1, 0), (q, -1, 146 - k * 7))
    for k in range(5): z = 26 + k * 26; s.box(157, 256, -9, 0, z, z + 2.4, tone(TIMBER, .12), PLANK, tone(TIMBER, .25)); s.box(157, 256, -8.6, -7.6, z + 9, z + 10.2, TIMBER)
    for k in range(4): T((162 + k * 22, -8, 26 + k * 26), (184 + k * 22, -8, 52 + k * 26), 1.1, tone(TIMBER, -.2))
    T((203, -3, 100), (203, -3, 200), 2.2); T((170, -4, 182), (268, -4, 206), 2.2); T((203, -4, 176), (238, -4, 198), 1.2); T((266, -4, 204), (266, -4, 150), .9, rgb("d8c08a")); s.box(258, 275, -8, 0, 138, 150, rgb("c99a63"), BRICK, rgb("e0b880"))
    for q, z in ((176, 54), (214, 80), (232, 28)):                                            # каменщики оставили корзины и кирпич
        for j in range(3): s.box(q + j * 4 - j, q + 4 + j * 3, -7, -3, z, z + 3 + j % 2 * 3, tone(b, -.05 * j), BRICK)

def star_tower(s):
    x = 136; b = rgb("c2ae88"); y = 128; z = 0
    for tier in range(3):
        r = 126 - tier * 7; h = 42; drum(s, x, y, z, z + h, r, b, BRICK, 64); ring(s, x, y, z + 2, r + .6, tone(b, -.25), 4, 64)
        for k in range(-7, 8):
            a = k * .214 + (tier % 2) * .107
            if abs(a) < 1.45: curved_arch(s, x, y, r, a, z + 5, .062, 29, FIRE if (k + tier) % 4 == 0 else rgb("1b1c3a"), rgb("2f8fb8"), GRID)
        s.tube([v3(x, y, z + h - 8), v3(x, y, z + h - 1)], [r + 1] * 2, rgb("2478b4"), PLAIN, n=64, cap=False)
        for k in range(-30, 31): around(s, x, y, r + 1, k * .05, z + h - 6.6, z + h - 2.4, .013, CREAM if k % 3 else GOLD)
        ring(s, x, y, z + h, r + 2, rgb("ecd7a8"), 2.4, 64); s.tube([v3(x, y, z + h), v3(x, y, z + h + .2)], [r + 2, .5], rgb("d8c49a"), ROOF, n=64, cap=False); z += h
    r = 112
    for k in range(-13, 14): a = k * .112; q = v3(x + r * sin(a), y - r * cos(a), z); s.box(q[0] - 2.6, q[0] + 2.6, q[1], q[1] + 3, z, z + 6, b, BRICK, new=True)
    s.box(x - 6, x + 6, y - r - 3, y - r + 1, z - 22, z + 4, rgb("0f1230"), PLAIN)                # прорезь секстанта, за ней звёзды
    for k in range(7): s.ball(v3(x - 3 + k * 37 % 7, y - r - 3.4, z - 19 + k * 3.2), (.6, .5, .6), rgb("d8f0ff"), GLOW, n=5)
    for k in range(9):
        a = (k - 4) * .3; q = v3(x + 116 * sin(a), y - 110 * cos(a), z); s.tube([q, q + v3(0, 0, 14)], [.7, .6], TIMBER, n=6); c = GOLD if k % 2 else rgb("2fa3b4"); s.quad([q + v3(.8, 0, 8), q + v3(9.5, -.4, 9.6), q + v3(9.5, -.4, 12.4), q + v3(.8, 0, 14)], c, CLOTH, (0, -1, .2))
    squash(s, .26)
    s.box(9, 263, 2, 30, 0, 7, tone(b, -.12), BRICK, tone(b, .15)); s.box(8, 264, 1.4, 30, 7, 9, tone(b, .2))      # ступень у подножия

def old_dome(s):
    b = rgb("a8977a"); s.box(8, 134, 0, 60, 0, 56, b, BRICK, tone(b, .12)); g = np.random.default_rng(4)
    for k in range(9): s.box(134 + k * 6, 140 + k * 6, 0, 60, 0, 57 - g.random() * 13, b, BRICK, tone(b, .12), new=k == 0)
    for k in range(3): cx = 38 + k * 60; s.arch(cx, 0, 34, 47, tone(b, -.28), tone(b, .1), PLAIN, 0, 1.4); s.arch(cx, 0, 23, 38, rgb("1b131c"), None, PLAIN, -.6)
    for k in range(26): q = 10 + g.random() * 170; z = 4 + g.random() * 46; s.box(q, q + 5, -.5, 0, z, z + 3.4, tone(b, -.45), PLAIN)
    x, y, r, z0 = 98, 42, 58, 58; drum(s, x, y, 48, z0 + 4, r - 2, b); ring(s, x, y, z0 + 3, r - 1, tone(b, .2), 2.4)
    from body import Mesh
    U = 64; V = 26; a = np.linspace(0, 2 * pi, U, endpoint=False); s.new(); v, c, f = [], [], []
    for j in range(V):
        t = j / (V - 1); q = r * max(0, 1 - t ** 2.2) ** .5
        for i in range(U): v.append((x + q * cos(a[i]), y + q * sin(a[i]), z0 + 4 + 76 * t)); w = h2(i * 1.0, j * 1.0, 3); c.append(rgb("2f98a8") if w > .42 else (rgb("1f5f8c") if w > .24 else (b if w > .1 else rgb("55b8c0"))))
    v, c = np.array(v), np.array(c); n = v - v3(x, y, z0 + 16); n /= np.linalg.norm(n, axis=1, keepdims=True); m = lambda i, j: (h2(i * 1.0, j * 1.0, 8) - .5) * 5
    hole = lambda i, j: 4.86 + .1 * sin(j) < a[i] < 5.62 and 9 + m(i, j) * .5 < j < 21 + m(i, j) * .4                                # пролом справа
    for j in range(V - 1):
        for i in range(U):
            if not hole(i, j): f.append([j * U + i, j * U + (i + 1) % U, (j + 1) * U + (i + 1) % U, (j + 1) * U + i])
    s.raw(v, n, c, MOSAIC, f); s.new(); s.raw(v3(x, y, z0 + 4) + (v - v3(x, y, z0 + 4)) * .93, -n, np.repeat(rgb("33222e")[None], len(v), 0), BRICK, f)
    q = [v3(x - 20 + (k % 2) * 5, y - 58.5 * max(0, 1 - (k / 9) ** 2.2) ** .5 + 1, z0 + 8 + k * 7.4) for k in range(9)]; s.tube([p + v3(0, -3, 0) for p in q], [.7] * 9, rgb("17202a"), n=5)
    for k in range(34): t = g.random() * 6.28; p = v3(x - 4 + 13 * cos(t), y - 6 + 9 * sin(t), z0 + 80 + g.random() * 4); s.tube([p, p + v3(-9 * sin(t), 7 * cos(t), g.random() * 3)], [.8, .5], tone(TIMBER, g.random() * .6 - .4), n=5)
    s.ball(v3(x - 5, y - 6, z0 + 88), (8.5, 5, 5), rgb("f6f0e0"), n=14); s.ball(v3(x - 12.5, y - 7, z0 + 88), (5, 3, 2), rgb("241c24"), n=9); s.tube([v3(x + 1, y - 7, z0 + 89), v3(x + 4, y - 8, z0 + 93), v3(x + 5, y - 9, z0 + 97)], [1.8, 1.3, 1.5], rgb("f6f0e0"), n=8); s.ball(v3(x + 5.6, y - 9, z0 + 98), (2.4, 2, 2), rgb("f6f0e0"), n=8); s.tube([v3(x + 7, y - 9.6, z0 + 98), v3(x + 15, y - 10, z0 + 97)], [1.0, .3], rgb("d8482f"), n=6)          # аист

def kiln(s):
    w = rgb("b98a5c"); s.box(8, 242, 20, 50, 0, 38, w, PLASTER, tone(w, .15)); s.box(7, 243, 18.6, 24, 36, 39, tone(w, .25))
    for n in range(2):
        cx, r, h = 72 + n * 108, 46 - n * 4, 112 - n * 11; c = rgb("c07a4c"); s.box(cx - r * .7, cx + r * .7, -2, 14, 0, 5, tone(c, -.3), BRICK)
        zs = np.linspace(0, 1, 14); s.tube([v3(cx, r, 4 + h * t) for t in zs], [r * max(.26, (1 - t ** 2.7) ** .5) for t in zs], c, BRICK, n=36, cap=False); z = 4 + h; s.tube([v3(cx, r, z - 1), v3(cx, r, z + 9)], [12.4, 13.6], tone(c, -.3), BRICK, n=24, cap=False); s.tube([v3(cx, r, z + 8.6), v3(cx, r, z + 9)], [11.6] * 2, rgb("2a1c20"), n=20)
        for t in (.34, .66): ring(s, cx, r, 4 + h * t, r * (1 - t ** 2.7) ** .5, tone(c, -.18), 2.6, 36)
        s.box(cx - 21, cx + 21, -3, 20, 4, 14, tone(c, -.05), BRICK); s.arch(cx, 4, 42, 40, tone(c, -.12), tone(c, .2), BRICK, -2.6, 2.4); s.arch(cx, 5, 29, 30, rgb("e0561e"), rgb("3a2220"), GLOW, -3.6, 2.0); s.arch(cx, 5, 20, 21, FIRE, None, GLOW, -4.4); s.arch(cx, 5, 11, 12, rgb("ffeaa0"), None, GLOW, -5)
        s.logs(cx - 21, cx - 13, 0, 2, 1.8, -8)
    for x0, k in ((8, 3), (118, 2), (214, 3)):                                               # полки с синей посудой
        for z in (46, 65):
            s.box(x0, x0 + k * 9, 10, 18, z, z + 2.4, TIMBER, WOOD, tone(TIMBER, .2))
            for j in range(k): s.pot(x0 + 4.6 + j * 9, z + 2.4, 1.1, BLUE if (j + z) % 3 else rgb("e8dcc0"), 13)
        for q in (x0 + 1, x0 + k * 9 - 1): s.tube([v3(q, 11, 0), v3(q, 11, 80)], [1.1, 1.1], tone(TIMBER, -.15), WOOD, n=6)

def balahana(s):
    w, wood = rgb("e6d2a8"), rgb("9a5c38"); s.box(10, 246, 6, 40, 0, 55, w, PLASTER)
    for k in range(7):
        q = 30 + k * 33; c = rgb("2f8fa8") if k % 2 else rgb("a8402f"); s.box(q - 13, q + 13, 4.6, 6, 6, 48, tone(w, .25)); s.box(q - 11, q + 11, 4, 5, 8, 46, c, GIRIH)
    s.box(4, 252, -8, 40, 55, 61, wood, WOOD, tone(wood, .2)); s.beams(6, 250, 53, 8, 1.8, 1, -7, wood); s.box(14, 242, 16, 18, 61, 116, rgb("4a2c38"), PLANK)
    for k in range(5): q = 41 + k * 46; lit = k in (1, 3); s.box(q - 13, q + 13, 14.6, 16, 61, 104, tone(wood, -.15)); s.arch(q, 62, 21, 39, FIRE if lit else rgb("241824"), GOLD, GRID, 14, 1.3)
    s.rail(8, 248, 61, -7.4, 14, wood, 5)
    for k in range(3): s.carpet(44 + k * 74, 76, 26, 33, (rgb("b0332e"), rgb("1f6f8f"), rgb("c98a2a"))[k], -9)
    for k in range(6): s.column(14 + k * 45.4, 61, 116, -5, 2.6, wood)
    for k in range(5):                                                                       # арочки между колоннами
        q = 36.7 + k * 45.4; P = [v3(q + 20 * cos(t), -5, 104 + 10 * sin(t) ** .8) for t in np.linspace(0, pi, 13)]; s.tube(P, [1.3] * 13, tone(wood, .15), WOOD, n=7, cap=False)
    s.box(2, 254, -14, 30, 116, 119, tone(wood, .1), WOOD); s.beams(3, 253, 114.6, 7, 1.5, 1, -12, wood)
    s.quad([(2, -14, 119), (254, -14, 119), (240, 22, 128), (16, 22, 128)], rgb("8a4a30"), PLANK, (0, -.45, .9)); s.box(16, 240, 20, 24, 127, 129.6, tone(rgb("8a4a30"), .4))
    for k in range(7): q = 28 + k * 33; s.ball(v3(q, -8, 104), (2.6, 2.6, 3.4), rgb("ffc860"), GLOW, n=8) if k % 2 else None

def clay_hill(s):
    """трущобы лезут в гору: глиняные кубики один на другом"""
    L = [(8, 62, 0, 58, 0), (64, 58, 0, 47, 3), (116, 50, 0, 62, 1), (20, 50, 54, 46, 18), (66, 56, 44, 46, 14), (112, 46, 58, 38, 20), (40, 46, 96, 36, 34), (82, 38, 88, 38, 30)]
    for k in (6, 7, 3, 5, 4, 0, 2, 1):
        x, w, z, h, y = L[k]; c = tone(rgb("b98d62"), .16 * float(h2(k * 1.0, 1.0, 2)) - .1); s.box(x, x + w, y, y + 34, z - 8 if z else 0, z + h, c, PLASTER, tone(c, .2)); s.box(x - .6, x + w + .6, y - .8, y + 3, z + h, z + h + 3, tone(c, .12), PLASTER); s.beams(x + 3, x + w - 3, z + h - 6, 10, 1.5, 4, y); lit = k % 3 != 1
        s.box(x + 7, x + 20, y - 1, y, z + h - 25, z + h - 11, tone(c, -.35)); s.box(x + 9, x + 18, y - 1.5, y, z + h - 23, z + h - 13, FIRE if lit else rgb("1e141e"), GRID)
        if w > 48: s.door(x + w * .66, z, 15, 29, rgb("8a5434"), tone(c, -.3), y - .4)
    s.tube([v3(28, 14, 112), v3(58, 13, 105), v3(86, 14, 104)], [.4] * 3, rgb("e6d09a"), n=5)
    for k in range(5): q = 34 + k * 9.4; s.box(q, q + 7.6, 13, 13.8, 94 - k * 1.6 - k % 3 * 3, 109 - k * 1.2, (rgb("c8463a"), rgb("e8dcc0"), rgb("2f8fa8"), rgb("e0ac48"), rgb("e8dcc0"))[k], CLOTH)
    for q in (104, 113): s.tube([v3(q, -5, 0), v3(q + 3, 12, 94)], [1.1, 1.1], TIMBER, WOOD, n=7)
    for k in range(11): s.tube([v3(103.6 + k * .28, -5 + k * 1.5, 6 + k * 8.2), v3(114 + k * .28, -5 + k * 1.5, 6 + k * 8.2)], [.9, .9], tone(TIMBER, .15), n=6)
    s.box(70, 96, 20, 34, 90.2, 91.4, rgb("d8b878"), REED); g = np.random.default_rng(3)
    for k in range(40): s.ball(v3(72 + g.random() * 22, 21 + g.random() * 11, 92), (1.4, 1.4, 1), rgb("f08a2c") if k % 3 else rgb("f6b244"), n=5)
    s.pot(56, 0, 1.2, rgb("b0603a"), 0); s.pot(150, 62, 1.0, rgb("2f8fa8"), 8)

SIZE = {"gur_dome": (268, 226), "bibi_portal": (300, 214), "star_tower": (272, 168), "old_dome": (196, 170), "kiln": (250, 150), "balahana": (256, 134), "clay_hill": (172, 150)}
if __name__ == "__main__":
    from PIL import Image
    tilt(17)                                                                                 # высокие здания снимаем ровнее, иначе купол сплющится
    for name in only or SIZE:
        w, h = SIZE[name]; s = Set(); globals()[name](s); a = np.clip(picture(s, w, h, 3, seed=len(name)), 0, 1); Image.fromarray(np.round(np.round(a * 28) / 28 * 255).astype(np.uint8)).save(os.path.join(folder, name + ".webp"), "WEBP", lossless=True, method=6, quality=100); print("DONE", name, flush=True)
