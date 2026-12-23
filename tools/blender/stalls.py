# blender -b --factory-startup --python stalls.py -- <папка>
# Лавки Базара: прилавок с товаром своего ряда (пять рядов, четыре краски) и навес, который провисает и качается (восемь положений).
import sys, os
folder = sys.argv[sys.argv.index("--") + 1]
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np, render as R
from build import *
from PIL import Image
W, H, TW, TH, OVER = 76, 66, 80, 48, 20                               # OVER — на сколько точек низ картинки навеса выше земли
DYES = [rgb(x) for x in ("b8323c", "1f7f86", "d08a2c", "5a3f8a")]
PALE = rgb("f4e2b6"); IRON, COPPER = rgb("9aa6b4"), rgb("d8813c")
X0, X1, TOP = 7, 69, 18

def frame(s, dye):
    """жерди, задняя доска с полкой, резной прилавок, дорожка"""
    s.box(X0 + 1, X1 - 1, 14, 15, 0, 44, rgb("5a3440"), PLANK); s.box(X0 + 1, X1 - 1, 10, 14, 30, 31.4, tone(OAK, -.1), WOOD)
    for x in (X0, X1):
        for y, z in ((-1, 44), (14, 50)): s.tube([v3(x, y, 0), v3(x, y, z)], [1.5, 1.3], OAK, WOOD, n=8); s.ball(v3(x, y, z), (1.9, 1.9, 1.9), GOLD, n=7)
        s.tube([v3(x, -1, 24), v3(x, -1, 25.6)], [2.1, 2.1], GOLD, n=8, cap=False)
    s.box(X0 + 1, X1 - 1, 0, 11, 0, TOP - 2, tone(OAK, -.22), WOOD); s.box(X0 - 1, X1 + 1, -1.6, 12, TOP - 2, TOP, rgb("cf9154"), WOOD, rgb("dba566"))
    for k in range(5): x = X0 + 3 + k * 11.8; s.box(x, x + 9, -.7, 0, 3, TOP - 4, tone(OAK, .06), WOOD); s.shape([(x + 4.5, 12), (x + 1.6, 8.5), (x + 4.5, 5), (x + 7.4, 8.5)], -1, tone(GOLD, -.1), PLAIN)
    s.box(27, 49, -2, 12.2, TOP, TOP + .5, dye, CLOTH, tone(dye, .16)); s.box(27, 49, -2.4, -1.7, 4, TOP + .5, dye, CLOTH); s.box(28, 48, -2.7, -1.8, 5.4, 6.4, GOLD); s.box(28, 48, -2.7, -1.8, 14.6, 15.4, GOLD)
    s.shape([(38 + 4.6 * (1 if k % 2 else .55) * cos(k * pi / 8), 10.4 + 4.0 * (1 if k % 2 else .55) * sin(k * pi / 8)) for k in range(16)], -2.8, IVORY, PLAIN)
    for k in range(11): s.box(27.4 + k * 2, 28.3 + k * 2, -2.3, -1.8, 2.2 + k % 2, 4, GOLD, new=k == 0)

def heap(s, x, y, z, col, n=9, r=2.3, seed=1, wide=5.0):
    g = np.random.default_rng(seed)
    for k in range(n): t = k / n; a = g.random() * 6.28; q = wide * (1 - t) * (.5 + .5 * g.random()); s.ball(v3(x + q * cos(a), y + q * .5 * sin(a), z + r * .7 + t * r * 2.4), (r, r, r * .94), tone(col, -.12 + .1 * (k % 3)), n=8)

def basket(s, x, y, z, w=6.6, h=4.6):
    s.shape([(x - w * .8, z), (x + w * .8, z), (x + w, z + h), (x - w, z + h)], y - 4.4, rgb("b98a4c"), REED); s.box(x - w - .5, x + w + .5, y - 5, y + 4, z + h - .9, z + h + .1, rgb("dcae68"))

def disc(s, x, y, z, r, rings):
    """щит или блюдо лицом к зрителю: круги один на другом"""
    for k, (q, col) in enumerate(rings): s.shape([(x + r * q * cos(a), z + r * q * sin(a)) for a in np.linspace(0, 2 * pi, 28, endpoint=False)], y - k * .5, col, PLAIN)
    s.shape([(x - r * .62, z + r * .3), (x - r * .3, z + r * .64), (x - r * .2, z + r * .5), (x - r * .5, z + r * .2)], y - len(rings) * .5, tone(rings[0][1], .5), PLAIN)

def roll(s, x, y, z, h, r, col, band):
    s.tube([v3(x, y, z), v3(x, y, z + h)], [r, r], col, CLOTH, n=10); s.ball(v3(x, y, z + h), (r * .9, r * .9, .5), tone(col, .3), n=9); s.ball(v3(x, y, z + h + .3), (r * .4, r * .4, .4), tone(col, -.4), n=6)
    for q in (.2, .8): s.tube([v3(x, y, z + h * q - .6), v3(x, y, z + h * q + .6)], [r * 1.06] * 2, band, n=10, cap=False)

def fruit(s, n):
    """фрукты: корзины горкой, дыни под прилавком, связки чеснока"""
    cols = [rgb("d9482e"), rgb("8fb43f"), rgb("f0a034"), rgb("8a529c")]
    for b, x in enumerate((17, 38, 59)): basket(s, x, 5, TOP); heap(s, x, 5, TOP + 3.4, cols[(b + n) % 4], 11, 2.2, b + n, 4.6)
    for k in range(6): s.ball(v3(14 + k * 9.6, 11.5, 34), (3.4, 2.4, 2.7), (rgb("e6c04a"), rgb("5f8f3e"))[k % 2], n=10)
    for x, r in ((9, 4.4), (17, 3.8), (67, 4.6)): s.ball(v3(x, -5, r * .9), (r * 1.2, r, r), rgb("3f7a3a"), n=12); s.tube([v3(x - r, -5 - r * .8, r), v3(x, -5 - r * 1.06, r * 1.1), v3(x + r, -5 - r * .8, r)], [.5] * 3, rgb("a8c860"), n=5)

def cloth(s, n):
    """ткани: рулоны стоя, отрезы на верёвке, ковёр через прилавок"""
    cols = [rgb("c23a4a"), rgb("2b8f98"), rgb("e0a53a"), rgb("6a4aa0"), rgb("e8dcc0"), rgb("3a62ae"), rgb("d0683a")]
    for k in range(9): roll(s, 13 + k * 6.3, 11.4, TOP, 15 + (k * 5 + n) % 6, 2.8, cols[(k + n) % 7], cols[(k + n + 3) % 7])
    for k, x in enumerate((8, 60)): c = cols[(n + 2 + k * 3) % 7]; s.carpet(x, 17.8, 13, 14, c, -1.8)
    for k in range(3): s.tube([v3(2 + k * 0, -6, 2.4 + k * 4), v3(2 + 14, -6, 2.4 + k * 4)], [2.2] * 2, cols[(k + n + 1) % 7], CLOTH, n=10); s.ball(v3(16.2, -6, 2.4 + k * 4), (.5, 2, 2), tone(cols[(k + n + 1) % 7], .35), n=8)

def arms(s, n):
    """оружие: клинки на задней доске, щит и копья у прилавка"""
    for k in range(5):
        x = 16 + k * 11; a = v3(x - 3.5, 13, 24); b = v3(x + 4, 13, 41)
        s.tube([a, a + (b - a) * .55, b], [1.0, 1.25, .3], IRON, n=6, flat=.35, side=v3(1, 0, 0)); s.tube([a + v3(-2.4, -.4, 1), a + v3(2.4, -.4, -1)], [.8, .8], GOLD, n=6); s.tube([a, a - (b - a) * .2], [.9, .9], rgb("6a3426"), n=6)
    for x, r, c in ((12, 7.4, DYES[n % 4]), (64, 6.4, rgb("7a4a30"))):
        disc(s, x, -4, r + .5, r, ((1.0, IRON), (.82, c), (.62, tone(c, .22)), (.5, c), (.26, GOLD)))
        for k in range(6): a = k * pi / 3; s.ball(v3(x + r * .72 * cos(a), -6.6, r + .5 + r * .72 * sin(a)), (.8, .5, .8), IVORY, n=5)
    for k, x in enumerate((3, 5.6)): s.tube([v3(x + 1, -3, 0), v3(x, 1, 44)], [.7, .7], OAK, WOOD, n=6); s.tube([v3(x, 1, 43), v3(x, 1, 46), v3(x, 1, 51)], [.6, 1.7, .2], IRON, n=6, flat=.5, side=v3(1, 0, 0))
    s.ball(v3(54, 11, 34.4), (3.6, 3, 3.4), IRON, n=10); s.tube([v3(54, 11, 36), v3(54, 11, 41)], [1, .2], GOLD, n=6); s.ball(v3(24, 11, 34.4), (3.6, 3, 3.4), tone(COPPER, -.1), n=10)

def food(s, n):
    """съестное: лепёшки стопками, котёл плова, самса на блюде, мешки"""
    for x, k in ((15, 5), (24, 3), (60, 4)):
        for j in range(k): s.ball(v3(x + (j % 2) * .8, 10.6, TOP + 1.2 + j * 2.1), (4.6, 3.6, 1.4), (rgb("e0a350"), rgb("d08e3e"))[j % 2], n=12)
        s.ball(v3(x, 10, TOP + 1.8 + k * 2.1 - 1.4), (1.7, 1.4, .6), rgb("b8702a"), n=7)
    s.tube([v3(40, 11, TOP), v3(40, 11, TOP + 3), v3(40, 11, TOP + 6)], [5, 8, 8.6], rgb("3a3440"), n=18, cap=False); s.ball(v3(40, 11, TOP + 6), (8, 6.6, 2.4), rgb("e6a83c"), n=14); heap(s, 40, 9, TOP + 6.4, rgb("d86a2a"), 8, 1.0, n + 2, 5)
    for k in range(7): s.tube([v3(13 + k * 8, 11, 40 - (k % 2) * 2), v3(13 + k * 8, 11, 34)], [1.4, 1.1], (rgb("c22f2a"), rgb("efe6d0"))[k % 2], n=6); s.ball(v3(13 + k * 8, 11, 33.4), (1.7, 1.5, 1.7), (rgb("a82420"), rgb("fff6e4"))[k % 2], n=6)
    for x, r, c in ((9, 5, rgb("d8c090")), (19, 4, rgb("c8a868")), (66, 5, rgb("d2b684"))): s.tube([v3(x, -5, 0), v3(x, -5, r), v3(x, -5, r * 1.7), v3(x, -5, r * 2)], [r * .9, r, r * .8, r * .9], c, CLOTH, n=12, cap=False); s.ball(v3(x, -5, r * 1.9), (r * .8, r * .7, r * .4), (rgb("fff4dc"), rgb("c0392b"), rgb("e09a2c"))[int(x + n) % 3], n=9)

def copper(s, n):
    """медь: блюда на доске, кувшины рядком, большой котёл у ног"""
    for k in range(4):
        x, r = 15 + k * 15.4, 6.0 - (k + n) % 2; c = (COPPER, rgb("e6b048"))[(k + n) % 2]
        disc(s, x, 12.6, 38, r, ((1.0, c), (.8, tone(c, -.26)), (.62, tone(c, .2)), (.22, tone(c, -.24))))
    def jug(x, y, z, q, c): s.tube([v3(x, y, z), v3(x, y, z + 2 * q), v3(x, y, z + 5 * q), v3(x, y, z + 8 * q), v3(x, y, z + 11 * q), v3(x, y, z + 12 * q)], [1.8 * q, 3.2 * q, 3.0 * q, 1.1 * q, 1.2 * q, 1.8 * q], c, n=12); s.tube([v3(x + 2.8 * q, y, z + 4.4 * q), v3(x + 4.6 * q, y, z + 6 * q), v3(x + 5 * q, y, z + 9.6 * q)], [.7 * q, .6 * q, .4 * q], tone(c, .1), n=6); s.tube([v3(x - 1.2 * q, y, z + 10 * q), v3(x - 4 * q, y, z + 8 * q), v3(x - 2.8 * q, y, z + 4.4 * q)], [.4 * q] * 3, tone(c, -.1), n=6)
    for k, x in enumerate((13, 24, 52, 62)): jug(x, 11, TOP, .95 - .1 * (k % 2), (COPPER, rgb("e6b048"), rgb("b8c0c8"))[(k + n) % 3])
    jug(9, -5, 0, 1.35, rgb("c4742f")); s.tube([v3(66, -5, 0), v3(66, -5, 3), v3(66, -5, 7), v3(66, -5, 8)], [4, 6.4, 6.2, 6.8], COPPER, n=16, cap=False); s.ball(v3(66, -5, 8), (5.8, 5, .5), tone(COPPER, -.55), n=12)

def awning(phase, dye):
    """полотно на четырёх жердях: провисает посередине, край с фестонами ходит волной"""
    s = Set(); s.new(); n, a = 45, phase * 2 * pi / 8; P, C = [], []; w0, w1 = 4.0, 76.0
    for j in range(12):
        t = j / 11; row, cl = [], []
        for i in range(n):
            u = i / (n - 1); half = 33 + 3 * t; x = 40 + (u * 2 - 1) * half; sag = (7.4 + 1.2 * sin(a)) * sin(pi * u) ** .9 * (.30 + .7 * sin(pi * min(1, t * .78 + .02))); wave = 1.0 * sin(a + u * 7 + t * 2) * sin(pi * t * .9)
            row.append(v3(x, 16 - 26 * t, 55 - 7.0 * t - sag + wave)); k = int(u * 9.999); deep = sin(pi * u) * sin(pi * min(1, t * .9)); cl.append(tone(dye if k % 2 == 0 else PALE, -.20 * deep * (.5 + cos(u * pi)) + (.10 if t < .12 else 0)))
        P.append(row); C.append(cl)
    edge = P[-1]
    for q in (1, 2, 3): P.append([p + v3(0, -.5 * q * (1 + .8 * sin(a + i * .28)), -q * (1.5 + 1.5 * abs(sin(i / (n - 1) * pi * 10)))) for i, p in enumerate(edge)]); C.append([GOLD] * n if q == 3 else C[-1])
    P, C = np.array(P), np.array(C); du = np.gradient(P, axis=1); dv = np.gradient(P, axis=0); N = np.cross(dv, du); N /= np.maximum(np.linalg.norm(N, axis=2, keepdims=True), 1e-6); N[N[..., 2] < 0] *= -1
    for r in (-1, -2, -3): N[r] = unit(v3(-.1, -1, .25)); N[r, :, 0] = .35 * np.cos(np.arange(n) * .7 + a)
    b = n; f = [[r * b + q, r * b + q + 1, (r + 1) * b + q + 1, (r + 1) * b + q] for r in range(len(P) - 1) for q in range(b - 1)]
    s.raw(P.reshape(-1, 3), N.reshape(-1, 3), C.reshape(-1, 3), CLOTH, f)
    for k in range(4): x = 13 + k * 18; i = int((x - 4) / 72 * (n - 1)); p = P[6][i] + v3(0, -14, 14 * .445); s.shape([(p[0], p[2] + 4), (p[0] - 2.6, p[2] + .6), (p[0], p[2] - 2.6), (p[0] + 2.6, p[2] + .6)], p[1] - 5, GOLD, PLAIN)
    for k in range(9): i = 2 + k * 5; p = P[-1][i]; s.ball(p + v3(0, -.3, -1.2), (.9, .8, 1.3), rgb("b8323c"), n=6)
    for x, y, z in ((7, -9, 49.5), (73, -9, 49.5), (10, 16, 57), (70, 16, 57)): s.tube([v3(x, y, z - 4), v3(x, y, z)], [1.2, 1.1], OAK, n=7); s.ball(v3(x, y, z + .6), (1.8, 1.8, 1.8), GOLD, n=7)
    return s

ROWS = [fruit, cloth, arms, food, copper]
if __name__ == "__main__":
    tilt(24); q8 = lambda a: np.round(np.round(np.clip(a, 0, 1) * 28) / 28 * 255).astype(np.uint8); K = 6
    sheet = np.zeros((H * len(ROWS), W * 4, 4), np.uint8)
    for r, f in enumerate(ROWS):
        for d in range(4): s = Set(); frame(s, DYES[d]); f(s, d); sheet[r * H:(r + 1) * H, d * W:(d + 1) * W] = q8(picture(s, W, H, K, seed=r * 4 + d))
    Image.fromarray(sheet).save(os.path.join(folder, "stalls.webp"), "WEBP", lossless=True, method=6, quality=100)
    sheet = np.zeros((TH * 4, TW * 8, 4), np.uint8)
    for d in range(4):
        for p in range(8): sheet[d * TH:(d + 1) * TH, p * TW:(p + 1) * TW] = q8(picture(awning(p, DYES[d]), TW, TH, -OVER, seed=d, cast=False))
    Image.fromarray(sheet).save(os.path.join(folder, "awnings.webp"), "WEBP", lossless=True, method=6, quality=100); print("DONE")
