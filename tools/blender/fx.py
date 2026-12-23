# python fx.py -- <папка> [имя…]          (bpy из pip или blender -b --factory-startup --python)
# Эффекты боя: проломленный пол, камни, кости, клубы пыли, взрывы, языки огня, вспышки выстрелов.
# Строки — разновидности, столбцы — кадры. Камни и пыль серые: игра красит их под пол района.
# Готовые webp пишет сразу, скопируй их в art/fx.
import sys, os
at = sys.argv.index("--"); folder, only = sys.argv[at + 1], sys.argv[at + 2:]
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.argv = sys.argv[:at + 1] + [folder]
os.makedirs(folder, exist_ok=True)
import numpy as np, render as R, body
from body import v3, unit, rgb, rx, ry, rz, Mesh
from build import tilt
from math import sin, cos, pi, radians
from PIL import Image

GREY = v3(.74, .72, .74)


def flat(tris, col, part=2):
    """грани с плоским светом: камень должен быть гранёным. tris — N×4×3"""
    P = np.array(tris, float); n = np.cross(P[:, 1] - P[:, 0], P[:, 3] - P[:, 0]); L = np.linalg.norm(n, axis=1, keepdims=True); n = n / np.maximum(L, 1e-6)
    c = np.broadcast_to(np.asarray(col, float), (len(P), 3)); k = len(P)
    ids = np.full(k * 4, part) if np.ndim(part) == 0 else np.repeat(part, 4)
    return [P.reshape(-1, 3), np.repeat(n, 4, 0), np.repeat(c, 4, 0), ids, np.arange(k * 4).reshape(k, 4)]

def join(list_):
    v, n, c, i, f, k = [], [], [], [], [], 0
    for a in list_:
        v.append(a[0]); n.append(a[1]); c.append(a[2]); i.append(a[3]); f.append(a[4] + k); k += len(a[0])
    return [np.concatenate(x) for x in (v, n, c, i, f)]

def full(m): return m.done() if m.v else None          # последний кадр бывает пустым

def turned(m, T, at=v3(0, 0, 0)): return [m[0] @ T.T + at, m[1] @ T.T, m[2], m[3], m[4]]


def snap(cells, W, H, ground, ang):
    """все клетки листа одним снимком: цвет и данные каждой"""
    R.setup(W, H, ground); tilt(ang); R.setup(W, H, ground)
    box = [[], [], [], []]; k = 0
    for r, row in enumerate(cells):
        for q, m in enumerate(row):
            if m is None: continue
            v, n, c, ids, f = m; shift = v3(q * R.PAD, 0, 0) - R.UP * r * R.PAD
            for b, x in zip(box, (v + shift, c, np.stack([(n @ R.LIGHT) * .5 + .5, ids / 16.0, (n @ R.VIEW) * .5 + .5], 1), f + k)): b.append(x)
            k += len(v)
    v, c, d, f = (np.concatenate(x) for x in box); n = max(len(r) for r in cells)
    return R.shoot(v, np.clip(c, 0, 1), f, len(cells), n), R.shoot(v, d, f, len(cells), n)

def sheet(name, pics):
    a = np.vstack([np.hstack(r) for r in pics]); a = np.clip(a, 0, 1); a[..., :3] = np.round(a[..., :3] * 20) / 20; a[a[..., 3] < .02] = 0
    Image.fromarray(np.round(a * 255).astype(np.uint8)).save(os.path.join(folder, name + ".webp"), "WEBP", lossless=True, method=6, quality=100, exact=True)
    print("DONE", name, a.shape, flush=True)

def outline(img, dark=(.12, .07, .13), k=1.0):
    a = img[..., 3] > .5; out = img.copy(); hit = np.zeros_like(a)
    for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)): hit |= np.roll(a, (dy, dx), (0, 1))
    hit &= ~a; out[hit, :3] = dark; out[hit, 3] = k
    return out

def solid(A, B, steps=((.55, 1.0), (.15, .84), (-.25, .64), (-9, .45)), edge=True):
    a = A[..., 3] > .5; ndl = B[..., 0] * 2 - 1; k = np.select([ndl > s for s, _ in steps], [w for _, w in steps])
    return outline(np.dstack([A[..., :3] * k[..., None], a.astype(float)])) if edge else np.dstack([A[..., :3] * k[..., None], a.astype(float)])


# ---------- камни и кости ----------
PHI = (1 + 5 ** .5) / 2
ICO = np.array([unit(v3(*p)) for p in [(-1, PHI, 0), (1, PHI, 0), (-1, -PHI, 0), (1, -PHI, 0), (0, -1, PHI), (0, 1, PHI), (0, -1, -PHI), (0, 1, -PHI), (PHI, 0, -1), (PHI, 0, 1), (-PHI, 0, -1), (-PHI, 0, 1)]])
FACE = [(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8), (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1)]

def stone(seed, size):
    g = np.random.default_rng(seed); p = ICO * g.uniform(.72, 1.12, (12, 1)) * np.array(size)
    return flat([(p[a], p[b], p[c], p[c]) for a, b, c in FACE], GREY)

def slab(seed, w, d, h):
    """осколок плиты: кривой многоугольник с толщиной"""
    g = np.random.default_rng(seed); n = 5; a = np.sort(np.linspace(0, 2 * pi, n, endpoint=False) + g.uniform(-.3, .3, n)); q = np.stack([np.cos(a) * w, np.sin(a) * d], 1) * g.uniform(.8, 1.15, (n, 1))
    T = [v3(x, y, h) for x, y in q]; B = [v3(x, y, -h) for x, y in q]; t = []
    for k in range(n):
        j = (k + 1) % n; t += [(v3(0, 0, h), T[k], T[j], T[j]), (v3(0, 0, -h), B[j], B[k], B[k]), (B[k], B[j], T[j], T[k])]
    return flat(t, GREY)

def spin(m, seed, n=8):
    g = np.random.default_rng(seed); ax = unit(g.normal(size=3)); out = []
    for k in range(n):
        a = 2 * pi * k / n; K = np.array([[0, -ax[2], ax[1]], [ax[2], 0, -ax[0]], [-ax[1], ax[0], 0]]); out.append(turned(m, np.eye(3) + sin(a) * K + (1 - cos(a)) * K @ K))
    return out

def rock():
    kinds = [stone(3, (6, 5, 4.4)), stone(8, (5, 5, 5)), stone(12, (3.6, 3.2, 3)), slab(4, 7, 6, 1.6), slab(9, 5.4, 4.6, 1.4), slab(21, 3.6, 3, 1.1)]
    A, B = snap([spin(m, 5 + k) for k, m in enumerate(kinds)], 20, 20, 10, 35)
    sheet("rock", [[solid(a, b) for a, b in zip(*r)] for r in zip(A, B)])

BONE, SHADE = rgb("f0e4c4"), rgb("2a1a24")
def bone():
    def long(l, r):
        m = Mesh(); m.tube([v3(-l, 0, 0), v3(0, 0, .6), v3(l, 0, 0)], [r, r * .8, r], BONE, 2, n=8)
        for s in (-1, 1):
            for w in (-1, 1): m.ball(v3(s * (l + r * .5), w * r * .75, 0), (r * 1.2,) * 3, BONE, 2, n=6)
        return m.done()
    def skull():
        m = Mesh(); m.ball(v3(0, 0, 1), (5, 5.4, 4.8), BONE, 2, n=10); m.ball(v3(0, -2.6, -3), (3.2, 3, 2.4), BONE * .92, 2, n=8)
        for s in (-1, 1): m.ball(v3(s * 2.1, -4.5, .2), (1.5, 1.5, 1.7), SHADE, 3, n=6)
        m.ball(v3(0, -5.2, -2), (.8, .8, 1), SHADE, 3, n=5)
        return m.done()
    def rib():
        m = Mesh(); a = np.linspace(-.3, 2.7, 9); m.tube([v3(cos(t) * 5.4, sin(t) * 4.4 - 2, 0) for t in a], np.linspace(1.4, .7, 9), BONE, 2, n=7); return m.done()
    A, B = snap([spin(m, s, 8) for m, s in ((skull(), 2), (long(6, 1.4), 5), (rib(), 7), (long(3.4, 1.1), 9))], 22, 22, 11, 25)
    sheet("bone", [[solid(a, b, ((.35, 1.0), (-.2, .82), (-9, .60))) for a, b in zip(*r)] for r in zip(A, B)])


# ---------- пролом ----------
def clip(poly, m, n):
    """отрезать от выпуклого куска всё, что по ту сторону прямой"""
    out = []
    for k in range(len(poly)):
        a, b = poly[k], poly[(k + 1) % len(poly)]; u, w = (a - m).dot(n), (b - m).dot(n)
        if u <= 0: out.append(a)
        if u * w < 0: out.append(a + (b - a) * (u / (u - w)))
    return out

def crater(name="crater", W=168, H=134, size=1.0, cracks_far=1.0, seeds=(3, 4, 6), crumb=9.0):
    """пол после удара: середина ушла вниз, края вздыбились, дальше трещины. Пять кадров: треснуло, осело, лежит"""
    ang = 50; pics = []
    for seed in seeds:
        g = np.random.default_rng(seed); row_c = []; wob = g.uniform(0, 6, 3)
        rim = lambda x: size * (55 + 6 * sin(2 * x + wob[0]) + 4 * sin(5 * x + wob[1]) + 2.5 * sin(9 * x + wob[2]))
        dots = []
        for tries in range(3000):                                 # к середине куски мельче
            a, r = g.uniform(0, 2 * pi), 96 * size * g.uniform(0, 1) ** .62; q = np.array([cos(a) * r, sin(a) * r])
            if all(np.hypot(*(q - w)) > crumb + r * .13 for w in dots): dots.append(q)
        cells = []
        for q in dots:
            r = np.hypot(*q)
            if r > rim(np.arctan2(q[1], q[0])) - 3: continue
            poly = [q + np.array(c) * 40 for c in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
            for w in dots:
                if w is not q: d = w - q; L = np.hypot(*d); poly = clip(poly, (q + w) / 2 - d / L * .75, d / L)
            if len(poly) > 2: cells.append((np.array(poly), r / rim(np.arctan2(q[1], q[0])), g.uniform(-1, 1, 6)))
        cracks = []
        for k in range(13):
            a = 2 * pi * (k + g.uniform(-.4, .4)) / 13; r = rim(a) - 4; pts = [v3(cos(a) * r, sin(a) * r, .2)]; far = r + (g.uniform(8, 18) if k % 3 else g.uniform(22, 36)) * cracks_far
            while r < far: r += g.uniform(4, 8); a += g.uniform(-.13, .13); pts.append(v3(cos(a) * r, sin(a) * r, .2))
            cracks.append(pts)
            if k % 3 == 0: q = pts[len(pts) // 2]; b = a + g.choice([-.6, .6]); cracks.append([q, q + v3(cos(b), sin(b), 0) * 7, q + v3(cos(b * 1.05), sin(b * 1.05), 0) * 14])
        for s in range(5):
            grow = (.55, .85, 1, 1, 1)[s]; sink = (.06, .4, .9, 1.12, 1)[s]; t = []; ids = []; cols = []
            turn = np.linspace(0, 2 * pi, 48, endpoint=False); hole = [v3(cos(x) * rim(x), sin(x) * rim(x), -15.0 * min(1, sink) * (.45 + .55 * size) - .3) for x in turn]
            for k in range(48): t.append((v3(0, 0, hole[0][2]), hole[k], hole[(k + 1) % 48], hole[(k + 1) % 48])); ids.append(4); cols.append(v3(.17, .13, .17))
            for k in range(48):                                  # стенка ямы: слой земли под плитами
                a, b = hole[k], hole[(k + 1) % 48]; t.append((a * v3(1, 1, 0), b * v3(1, 1, 0), b, a)); ids.append(5); cols.append(v3(.34, .26, .26))
            for n, (poly, u, w) in enumerate(cells):
                P = np.array([(x, y, 0) for x, y in poly]); mid = P.mean(0); d = unit(mid) if u > .15 else v3(1, 0, 0); side = np.cross(v3(0, 0, 1), d)
                deep = 1 - min(1, max(0, (u - .30) / .62)) ** 1.5      # 1 в середине, 0 у края
                low = -11.5 * deep * sink * (.45 + .55 * size) + w[0] * 2.6 * sink * (.4 + deep) + (2.2 * sink if u > .8 and w[5] > -.2 else 0); lean = (.42 * (1 - abs(u - .62) * 1.6) if u < .84 else -.30 * (w[5] > -.2)) * sink + w[1] * .20 * sink; roll = w[2] * .30 * sink
                def put(p, z):
                    q = p - mid; x, y = q.dot(d), q.dot(side); return mid + d * x + side * y + v3(0, 0, low + z + x * lean + y * roll)
                top = [put(p, 0) for p in P]; bot = [put(p, -4.5) for p in P]; c0 = put(mid, 0); col = GREY * (1 + w[3] * .10) * (1 - .22 * deep * min(1, sink))
                for k in range(len(top)): j = (k + 1) % len(top); t += [(c0, top[k], top[j], top[j]), (bot[k], bot[j], top[j], top[k])]; ids += [6 + n % 5, 11]; cols += [col, col * .6]
            for pts in cracks:
                L = max(2, int(len(pts) * grow) + (s > 0)); q = pts[:L]
                for k in range(len(q) - 1):
                    e = unit(np.cross(v3(0, 0, 1), q[k + 1] - q[k])); u, w2 = (1.6 * (1 - k / len(pts)) + .4), (1.6 * (1 - (k + 1) / len(pts)) + .25)
                    t.append((q[k] - e * u, q[k + 1] - e * w2, q[k + 1] + e * w2, q[k] + e * u)); ids.append(12); cols.append(v3(.15, .10, .15))
            row_c.append(flat(t, np.array(cols), np.array(ids)))
        pics.append(row_c)
    A, B = snap(pics, W, H, H / 2, ang)
    def shade(a, b):
        part = np.round(b[..., 1] * 16); ndl = b[..., 0] * 2 - 1; on = a[..., 3] > .5
        k = np.select([ndl > .86, ndl > .66, ndl > .40, ndl > 0], [1.12, .98, .80, .62], .46); k = np.where(np.isin(part, (4, 12)), 1, k); img = np.dstack([np.clip(a[..., :3] * k[..., None], 0, 1), on.astype(float)])
        # тёмная черта там, где плита кончается
        slab_ = on & (part >= 6) & (part <= 11)
        for dy, dx in ((1, 0), (0, 1), (0, -1)):
            q = np.roll(part, (dy, dx), (0, 1)); cut = slab_ & (q != part) & np.isin(q, (4, 5)); img[cut, :3] *= .62
        img[on & (part == 12), 3] = .85
        return img
    sheet(name, [[shade(a, b) for a, b in zip(*r)] for r in zip(A, B)])


def crater_s(): crater("crater_s", 116, 92, .64, .7, (3, 8, 6), 7.0)
def crack(): crater("crack", 100, 80, .30, 1.05, (2, 7, 11), 5.2)          # след дубины и молота

def scorch():
    """горелое пятно: рваный край, трещинки жара"""
    out = []
    for s in (1, 2):
        y, x = np.mgrid[0:44, 0:60]; a = np.arctan2((y - 21.5) * 1.35, x - 29.5); r = np.hypot(x - 29.5, (y - 21.5) * 1.35) / (22 + 3 * np.sin(3 * a + s) + 2 * np.sin(8 * a + 2 * s)); g = grain(44, 60, s + 7, .25)
        out.append([np.dstack([np.full(r.shape, .10), np.full(r.shape, .06), np.full(r.shape, .09), np.where(r < .55, .72, np.where(r < 1, .72 * (g > (r - .55) * 1.9), 0))])])
    sheet("scorch", out)


# ---------- клубы ----------
def lumps(seed, n, spread, big):
    g = np.random.default_rng(seed); out = []
    for k in range(n):
        d = unit(g.normal(size=3) * v3(1, 1, .7)); out.append((d * g.uniform(.25, 1) * spread, g.uniform(.6, 1.0) * big, g.uniform(0, 1), d))
    return out

NOISE = np.random.default_rng(4).uniform(0, 1, (256, 256))
def grain(h, w, s, k):
    """крупное зерно: по нему клуб рвётся на клочья"""
    y, x = np.mgrid[0:h, 0:w]; i, j = (y // 2 + s * 17) % 256, (x // 2 + s * 31) % 256; a = NOISE[i, j]; y, x = y / 6.0 + s, x / 6.0 + s * 3; b = .5 + .5 * np.sin(x * 1.3 + np.sin(y * 1.7)) * np.cos(y * 1.1 + s)
    return a * (1 - k) + b * k

def puff(name="puff", W=40, k=1.0):
    n = 8; rows = []
    for seed in (1, 2, 3):
        L = lumps(seed, 9, 7.0 * k, 6.2 * k); row = []
        for q in range(n):
            t = q / (n - 1); m = Mesh()
            for p, r, late, d in L:
                w = min(1, max(0, (t - late * .15) * 5 + .62)); s = r * w * (1 - max(0, t - .35) * (.65 + .5 * late))
                if s > .7: m.ball(p * (.45 + 1.0 * t ** .6) + v3(0, 0, 7 * k * t), (s, s, s * .92), v3(1, 1, 1), 2, n=8)
            row.append(full(m))
        rows.append(row)
    A, B = snap(rows, W, W, W * .42, 20); out = []
    for r in range(3):
        row = []
        for q in range(n):
            a, b = A[r][q], B[r][q]; ndl = b[..., 0] * 2 - 1; v = np.select([ndl > .55, ndl > .05, ndl > -.4], [1.0, .86, .70], .56); on = (a[..., 3] > .5) & (grain(W, W, r + 1, .6) > max(0, q - 3) * .12)
            row.append(np.dstack([v * .99, v * .97, v, on.astype(float)]))
        out.append(row)
    sheet(name, out)

def puff_s(): puff("puff_s", 22, .5)

RAMP = {"red": ["fff7d0", "ffe27a", "ffb03a", "f2701f", "b8371e", "6a2430", "3a2230"], "blue": ["f2ffff", "b4f4ff", "66d2ff", "2f8df0", "2c50b8", "2c2f70", "22203e"], "green": ["f8ffe0", "d8ff9a", "8ee86a", "3fb86a", "23786a", "22465a", "202a40"]}
def burn(heat, on, kind):
    c = np.array([rgb(x) for x in RAMP[kind]]); i = np.clip((1 - heat) * 7, 0, 6).astype(int); return np.dstack([c[i], on.astype(float)])

def boom(name="boom", W=72, small=1.0):
    n = 9; row = []; g = np.random.default_rng(5); L = [(v3(0, 0, 0), 12.0 * small, 0.0, None)]
    for k in range(20):                                             # ровно во все стороны, но разной величины
        z = 1 - 2 * (k + .5) / 20; a = k * 2.39996; r = (1 - z * z) ** .5; L.append((v3(cos(a) * r, sin(a) * r, z) * g.uniform(9, 17) * small, g.uniform(5, 10) * small, g.uniform(0, 1), None))
    for q in range(n):
        t = q / (n - 1); m = Mesh()
        for p, r, late, d in L:
            s = r * min(1, .55 + t * 3) * (1 - max(0, t - .3 - .2 * late) * 1.25)
            if s > .8: m.ball(p * (.35 + 1.3 * t ** .5) + v3(0, 0, 9 * small * t * t), (s,) * 3, v3(1, 1, 1), 2, n=9)
        row.append(full(m))
    A, B = snap([row], W, W, W * .45, 20); out = []
    for kind in ("red", "blue", "green"):
        r = []
        for q in range(n):
            t = q / (n - 1); f = B[0][q][..., 2] * 2 - 1; up = B[0][q][..., 0] * 2 - 1; on = A[0][q][..., 3] > .5; g = grain(W, W, 2, .5); heat = np.clip(f * 1.05 + .12, 0, 1.05) * (1.12 - t * 1.0) + up * .10 + (g - .5) * .14
            r.append(burn(heat, on & (g > max(0, q - 4) * .17), kind))
        out.append(r)
    sheet(name, out)

def boom_s(): boom("boom_s", 38, .5)

def flame():
    """столб огня из-под ног: вырос, лизнул вверх, оторвался"""
    n = 9; row = []
    for q in range(n):
        t = q / (n - 1); m = Mesh(); tall = 52 * min(1, t * 3.4) * (1 - max(0, t - .7) * .6); base = 30 * max(0, t - .45) ** 1.4 * 1.9
        for k in range(7):
            a = k * 2 * pi / 7 + .4; r = 0 if k == 6 else 9.5; h = tall * (1.15 if k == 6 else .62 + .22 * sin(k * 2.3 + q * 1.4)); fat = (9.5 if k == 6 else 6.2) * (1 - max(0, t - .4) * 1.15)
            if fat < .8 or h < 3: continue
            z = np.linspace(0, 1, 8); pts = [v3(cos(a) * r * (1 - .5 * u) + 3.2 * sin(u * 5 + q * 1.5 + k) * u, sin(a) * r * .8 * (1 - .5 * u), base + u * h) for u in z]; rad = [fat * (.75 + .5 * sin(min(1, u * 1.5) * pi * .62)) * (1 - u ** 2.2) + .15 for u in z]
            m.tube(pts, rad, v3(1, 1, 1), 2, n=9, cap=False)
        m.ball(v3(0, 0, base - 1), (13 * (1 - t) + 1, 11 * (1 - t) + 1, 4 * (1 - t) + .5), v3(1, 1, 1), 2, n=8); row.append(full(m))
    A, B = snap([row], 56, 88, 12, 20); out = []
    for kind in ("red", "blue"):
        r = []
        for q in range(n):
            t = q / (n - 1); y = (np.mgrid[0:88, 0:56][0] - 12) / 76.0; f = B[0][q][..., 2] * 2 - 1; g = grain(88, 56, 5, .5); heat = f * .82 + .26 * y - t * .34 + .12 + (g - .5) * .12; r.append(burn(np.clip(heat, 0, 1.05), (A[0][q][..., 3] > .5) & (g > max(0, q - 5) * .22), kind))
        out.append(r)
    sheet("flame", out)

def orb():
    """огненный клубок джинна: кадры по кругу"""
    n = 6; row = []
    for q in range(n):
        m = Mesh(); m.ball(v3(0, 0, 0), (6.2, 6.2, 6.2), v3(1, 1, 1), 2, n=9)
        for k in range(6): a = 2 * pi * (k / 6 + q / n / 6) ; w = 3.0 + 1.0 * sin(k * 2.1 + q * 2 * pi / n); m.ball(v3(cos(a) * 5.8, 0, sin(a) * 5.8), (w, w, w), v3(1, 1, 1), 2, n=7)
        row.append(full(m))
    A, B = snap([row], 26, 26, 13, 10); out = []
    for kind in ("red", "blue"):
        r = []
        for q in range(n):
            y, x = np.mgrid[0:26, 0:26] - 12.5; f = 1 - np.hypot(x, y) / 11.0; r.append(outline(burn(np.clip(f * 1.15 + .18, 0, 1), A[0][q][..., 3] > .5, kind), rgb(RAMP[kind][4]), 1.0))
        out.append(r)
    sheet("orb", out)

def muzzle():
    """огонь из ствола: пять наклонов, остальные зеркалом. Ствол в середине клетки"""
    n = 4; rows = []
    for wide in (0, 1):
        for a in (0, 22.5, 45, 67.5, 90):
            d = v3(cos(radians(a)), 0, sin(radians(a))); s = v3(-d[2], 0, d[0]); row = []
            for q in range(n):
                m = Mesh(); far = (22, 34, 30, 0)[q]; fat = (6.5, 7.5, 5, 0)[q]
                rays = ((0, 1, 1), (.42, .55, .6), (-.42, .55, .6)) if not wide else ((0, .82, .95), (.36, .8, .8), (-.36, .8, .8), (.8, .42, .5), (-.8, .42, .5))
                for k, L, F in rays:
                    e = d * cos(k) + s * sin(k)
                    if q < 3: z = np.linspace(0, 1, 7); m.tube([e * (far * L * u + (6 if q == 2 else 0)) for u in z], [fat * F * sin(min(1, u * 1.25 + .18) * pi * .8) * (1 - u ** 3) + .2 for u in z], v3(1, 1, 1), 2, n=9, cap=False)
                for k in range(5):
                    g = np.random.default_rng(k + 40); p = d * (10 + 6 * k + q * 5) + s * g.uniform(-1, 1) * (3 + k) * (1 + wide)
                    if q >= 2: m.ball(p, ((5.5 - q) * g.uniform(.6, 1.1),) * 3, v3(1, 1, 1), 3, n=7)
                row.append(full(m))
            rows.append(row)
    A, B = snap(rows, 96, 96, 48, 0.01); out = []
    for r in range(len(rows)):
        w = []
        for q in range(n):
            y, x = np.mgrid[0:96, 0:96] - 47.5; f = B[r][q][..., 2] * 2 - 1; part = np.round(B[r][q][..., 1] * 16); heat = f * .95 + .15 - np.hypot(x, y) / 90 - q * .06; heat = np.where(part == 3, heat - .35 - .12 * q, heat); w.append(burn(np.clip(heat, 0, 1), A[r][q][..., 3] > .5, "red"))
        out.append(w)
    sheet("muzzle", out)

def rubble():
    """груда от колонны: барабаны, куски, крошка. Три кадра роста"""
    g = np.random.default_rng(6); row = []; bits = []
    for k in range(26): a = g.uniform(0, 2 * pi); r = 24 * g.uniform(0, 1) ** .7; bits.append((v3(cos(a) * r * 1.15, sin(a) * r * .8, 0), g.uniform(2.2, 6.2) * (1.15 - r / 40), k, g.uniform(0, 6)))
    for q in range(3):
        parts = []
        for p, s, k, a in bits:
            if k % 3 > q: continue
            m = stone(60 + k, (s, s * .9, s * .75)) if k % 4 else slab(60 + k, s * 1.2, s, s * .3); parts.append(turned(m, rz(a) @ rx(sin(a) * .5), p + v3(0, 0, s * .5 + (5 - np.hypot(p[0], p[1]) * .25 if k % 2 else 0))))
        T = rz(-.45) @ ry(pi / 2 - .12); E = [[v3(cos(x) * 8.2 * w, sin(x) * 8.2 * w, z) for x, w in zip(np.linspace(0, 2 * pi, 20, endpoint=False), [1, .88] * 10)] for z in (-11, 11)]; t = []
        for k in range(20): j = (k + 1) % 20; t += [(E[0][k], E[0][j], E[1][j], E[1][k]), (v3(0, 0, 11), E[1][k], E[1][j], E[1][j]), (v3(0, 0, -11), E[0][j], E[0][k], E[0][k])]
        parts.append(turned(flat(t, GREY * 1.05, 3), T, v3(-3, 0, 9))); row.append(join(parts))
    A, B = snap([row], 76, 56, 22, 32); sheet("rubble", [[solid(a, b) for a, b in zip(A[0], B[0])]])


ALL = {"rock": rock, "bone": bone, "crater": crater, "crater_s": crater_s, "crack": crack, "scorch": scorch, "puff": puff, "puff_s": puff_s, "boom": boom, "boom_s": boom_s, "flame": flame, "orb": orb, "muzzle": muzzle, "rubble": rubble}
for name in only or ALL: ALL[name]()
if os.path.exists(R.tmp): os.remove(R.tmp)
