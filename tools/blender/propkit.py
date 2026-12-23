# Кирпичики для предметов: точёные тела, доски, крона из листьев и съёмка вместе с картой света (как у людей, см. render.py).
# Начало координат — середина предмета на земле. Единица = 1 точка картинки, x вправо, y от зрителя, z вверх.
import numpy as np, render as R, build as B
from build import *
from body import Mesh, unit, v3, rgb, GOLD, INK
from math import sin, cos, pi, radians, sqrt
METAL, SHINE = 20, 21                     # металл и глазурь ловят блик
WOODC, DARKW, IRONC, CLAYC, STONEC, ROPEC, REDC, BLUEC, TEALC = map(rgb, ("a9683c", "6a3f2e", "6f7688", "bd6239", "c9b792", "d8c08a", "b23a35", "2b62a0", "23929a"))
BRASS, COPPER, STRAW, SOIL = map(rgb, ("e6b048", "d8813c", "dcae58", "4a3226"))
L = R.LIGHT


class Prop(Set):
    def scale(self, kx, ky, kz):
        k = v3(kx, ky, kz)
        for i in range(len(self.v)): self.v[i] = np.asarray(self.v[i], float) * k; n = np.asarray(self.n[i], float) / k; self.n[i] = n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-6)

    def lathe(self, x, y, prof, col, mat=PLAIN, n=36, squash=1.0, turn=0.0, cap=None):
        """точёное тело: prof — [(радиус, высота)…]; col — цвет или f(угол, высота, номер кольца) → цвет"""
        a = np.linspace(0, 2 * pi, n, endpoint=False) + turn; P, C = [], []
        for j, (r, z) in enumerate(prof):
            P.append(np.stack([x + r * np.cos(a), y + r * squash * np.sin(a), np.full(n, float(z))], -1)); C.append([col(q, z, j) for q in a] if callable(col) else np.repeat(np.asarray(col, float)[None], n, 0))
        m = Mesh(); m.grid(np.array(P), np.array(C, float), 1); self.mesh(m, mat)
        if cap is not None: self.disk(x, y, prof[-1][1], prof[-1][0], cap, squash=squash)

    def disk(self, x, y, z, r, col, mat=PLAIN, squash=1.0, n=28, new=True):
        if new: self.new()
        a = np.linspace(0, 2 * pi, n, endpoint=False); q = np.stack([x + r * np.cos(a), y + r * squash * np.sin(a), np.full(n, float(z))], -1); p = np.vstack([[[x, y, z]], q])
        self.raw(p, np.repeat(v3(0, 0, 1)[None], n + 1, 0), np.repeat(np.asarray(col, float)[None], n + 1, 0), mat, [[0, 1 + i, 1 + (i + 1) % n, 1 + (i + 1) % n] for i in range(n)])

    def ring(self, x, y, z, r, w, col, mat=METAL, squash=1.0, n=36):
        """обруч: r — радиус, w — полувысота"""
        self.lathe(x, y, [(r, z - w), (r * 1.03 + .2, z - w * .5), (r * 1.03 + .2, z + w * .5), (r, z + w)], col, mat, n, squash)

    def beam(self, a, b, w, h, col, mat=WOOD, up=v3(0, 0, 1)):
        """брус от точки до точки"""
        a, b = np.array(a, float), np.array(b, float); t = unit(b - a); s = np.cross(t, up); s = unit(s) if np.linalg.norm(s) > .05 else v3(1, 0, 0); q = np.cross(s, t); self.new()
        P = lambda p, i, j: p + s * w / 2 * i + q * h / 2 * j
        for i, j, k, l, nr in ((-1, -1, 1, -1, -q), (1, -1, 1, 1, s), (1, 1, -1, 1, q), (-1, 1, -1, -1, -s)): self.quad([P(a, i, j), P(a, k, l), P(b, k, l), P(b, i, j)], col, mat, nr)
        self.quad([P(a, -1, -1), P(a, 1, -1), P(a, 1, 1), P(a, -1, 1)], tone(col, .1), mat, -t); self.quad([P(b, -1, -1), P(b, 1, -1), P(b, 1, 1), P(b, -1, 1)], tone(col, .1), mat, t)

    def flat(self, pts, y, col, mat=PLAIN, nrm=(0, -1, 0)): self.shape(pts, y, col, mat, nrm)

    def star(self, x, z, y, r, col, core=None, nrm=(0, -1, 0)):
        """восьмиконечная звезда на передней грани"""
        self.shape([(x + r * (1 if k % 2 else .62) * cos(k * pi / 8), z + r * (1 if k % 2 else .62) * sin(k * pi / 8)) for k in range(16)], y, col, PLAIN, nrm)
        if core is not None: self.shape([(x + r * .42 * cos(k * pi / 4), z + r * .42 * sin(k * pi / 4)) for k in range(8)], y - .3, core, PLAIN, nrm)

    def decal(self, x, y, z, r, col, core=None, squash=.7):
        """звезда на верхней грани"""
        for q, c, up in ((1, col, 0), (.42, core, .15)):
            if c is None: continue
            self.new(); P = [(x, y, z + up)] + [(x + r * q * (1 if k % 2 else .6) * cos(k * pi / 8), y + r * q * squash * (1 if k % 2 else .6) * sin(k * pi / 8), z + up) for k in range(16)]
            self.raw(np.array(P, float), np.repeat(v3(0, 0, 1)[None], 17, 0), np.repeat(np.asarray(c, float)[None], 17, 0), PLAIN, [[0, 1 + i, 1 + (i + 1) % 16, 1 + (i + 1) % 16] for i in range(16)])

    def pillow(self, x, y, z, rx, ry, rz_, col, mat=CLOTH, sharp=.55):
        """подушка: углы острые, середина пухлая"""
        t = np.linspace(-pi / 2 + 1e-5, pi / 2 - 1e-5, 15); a = np.linspace(0, 2 * pi, 40, endpoint=False); f = lambda q: np.sign(q) * np.abs(q) ** sharp
        P = np.array([np.stack([x + rx * cos(s) ** .5 * f(np.cos(a)), y + ry * cos(s) ** .5 * f(np.sin(a)), np.full(40, z + rz_ * sin(s))], -1) for s in t]); m = Mesh(); m.grid(P, np.asarray(col, float), 1); self.mesh(m, mat)

    def sheet(self, P, C, mat=CLOTH, front=True):
        """кусок ткани по сетке точек строки × столбцы × 3"""
        P, C = np.array(P, float), np.array(C, float); a, b, _ = P.shape; du = np.gradient(P, axis=1); dv = np.gradient(P, axis=0); N = np.cross(du, dv); N /= np.maximum(np.linalg.norm(N, axis=2, keepdims=True), 1e-6)
        if front: N[N @ R.VIEW < 0] *= -1
        self.new(); self.raw(P.reshape(-1, 3), N.reshape(-1, 3), C.reshape(-1, 3), mat, [[r * b + q, r * b + q + 1, (r + 1) * b + q + 1, (r + 1) * b + q] for r in range(a - 1) for q in range(b - 1)])

    def leaves(self, lumps, tones, n=420, size=1.7, seed=1, wind=None, core=None, long=1.5, all_=None, inner=.62):
        """крона: в каждой купе свои листья, все повёрнуты наружу. lumps — [(x, y, z, rx, ry, rz)…], tones — от тени к свету"""
        g = np.random.default_rng(seed); M = np.array([l[:3] for l in lumps], float).mean(0) if all_ is None else np.array(all_[:3], float); S = np.array(all_[3:], float) if all_ is not None else np.array([30, 24, 26.])
        for k, (x, y, z, rx, ry, rz_) in enumerate(lumps):
            c = v3(x, y, z); q = v3(rx, ry, rz_); push = v3(0, 0, 0) if wind is None else wind(c, k)
            if core is not None: self.ball(c + push * .6, q * .80, core, PLAIN, n=10)
            else: self.new()
            part = self.part; d = g.normal(size=(n, 3)); d /= np.linalg.norm(d, axis=1, keepdims=True); d = d[(d @ R.VIEW) > -.25]; m = len(d); r = inner + (1.06 - inner) * g.random(m) ** .45
            p = c + d * q * r[:, None]; nn = d * .62 + (p - M) / S * .60 + g.normal(size=(m, 3)) * .20; nn /= np.linalg.norm(nn, axis=1, keepdims=True)
            sh = push if wind is None else np.array([wind(w, k) for w in p])
            t1 = np.cross(nn, g.normal(size=(m, 3))); t1 /= np.linalg.norm(t1, axis=1, keepdims=True); t2 = np.cross(nn, t1); s = size * (.75 + .6 * g.random(m))[:, None]
            P = p + sh; V = np.stack([P - t1 * s * long, P - t2 * s * .8, P + t1 * s * long, P + t2 * s * .8], 1).reshape(-1, 3)
            lift = (p[:, 2] - M[2]) / S[2] * .55 + (r - .9) * 1.7 + (d @ L) * .95 + g.normal(size=m) * .40 - .34; idx = np.clip(np.floor((lift + 1.25) / 2.5 * len(tones)), 0, len(tones) - 1).astype(int)
            col = np.array(tones)[idx]; self.raw(V, np.repeat(nn, 4, 0), np.repeat(col, 4, 0), PLAIN, np.arange(m * 4).reshape(-1, 4), part)

    def branch(self, a, b, r0, r1, col, sag=0.0, n=9, snow=False):
        a, b = np.array(a, float), np.array(b, float); P = [a + (b - a) * t + v3(0, 0, sag * sin(pi * t)) for t in np.linspace(0, 1, 6)]; self.tube(P, np.linspace(r0, r1, 6), col, BARK, n=n)
        if snow: self.tube([p + v3(-.3, -.4, r0 + (r1 - r0) * t + .2) for p, t in zip(P, np.linspace(0, 1, 6))], np.linspace(r0 * .8 + .5, r1 * .8 + .5, 6), rgb("eef4fc"), PLAIN, n=6, flat=.8)


BARK = 22
def grain(c, mat, u, w, seed):
    """что добавлено к узорам домов: кора, металл и глазурь"""
    c = pattern(c, mat, u, w, seed); k = np.zeros(u.shape)
    k = np.where(mat == BARK, (h2(np.floor(u / 1.0 + np.sin(w * .35) * .9), np.floor(w / 6), seed) - .5) * .42, k)
    return tone(c, k)


def shot(s, w, h, seed=1, cast=True, soft_edge=.36, rim=True, wear=0.0):
    """предмет в просторный кадр; потом trim обрежет все кадры одинаково. Возвращает цвет, карту света и строку низа"""
    v, n, c = (np.concatenate(x) for x in (s.v, s.n, s.c)); p, m = np.concatenate(s.p).astype(float), np.concatenate(s.m).astype(float); f = np.concatenate(s.f)
    G = 40; W, H = w + 2 * G, h + 2 * G; R.setup(W, H, G); R.PAD = max(W, H) + 8; R.DEEP = 4.0 * R.PAD
    side = np.where(np.abs(n[:, 0]) > .7, v[:, 1], v[:, 0]) ; up = np.where(np.abs(n[:, 2]) > .8, -v[:, 1], v[:, 2]); one = lambda a: np.stack(a, 1); shoot = lambda a: R.shoot(v, a, f, 1, 1)[0][0]
    A = shoot(np.clip(c, 0, 1)); D = shoot(one([(n @ L) * .5 + .5, np.floor(p / 64) / 64, (v @ R.VIEW) / R.DEEP + .5])); E = shoot(one([(p % 64) / 64, m / 32, m * 0])); C = shoot(one([side / 1024 + .5, up / 1024 + .5, m * 0])); T = shoot(one([n[:, 0] * .5 + .5, (n @ R.UP) * .5 + .5, m * 0]))
    a = A[..., 3] > .5; ndl = D[..., 0] * 2 - 1; part = np.where(a, np.round(D[..., 1] * 64) * 64 + np.round(E[..., 0] * 64), 0); z = np.where(a, (D[..., 2] - .5) * R.DEEP, -9999.0); mat = np.where(a, np.round(E[..., 1] * 32), 0); u, up = (C[..., 0] - .5) * 1024, (C[..., 1] - .5) * 1024
    col = grain(A[..., :3], mat, u, up, seed); glow = mat == GLOW; lum = col @ np.array([.3, .55, .15]); rich = np.clip(lum[..., None] + (col - lum[..., None]) * 1.22, 0, 1) * np.where(lum > .62, .95, .86)[..., None]; col = np.where(glow[..., None], col, rich)      # игра светит сама, поэтому краски гуще
    hot = np.where(mat == METAL, (ndl > .90) * .55 - (ndl < .1) * .12, np.where(mat == SHINE, (ndl > .93) * .75, 0)); col = tone(col, hot)
    if cast: col = np.where((shade(z, (L[0], L.dot(R.UP), L.dot(R.VIEW)), a) & ~glow)[..., None], R.lit(col, np.full(a.shape, -.26)), col)
    step = np.select([ndl > .80, ndl > .42, ndl > .02, ndl > -.35], [0, 1, 2, 3], 4); k = np.where(glow, .1, np.array(R.LEVELS)[step]); img = R.lit(col, k)
    e = np.zeros(a.shape, bool)
    for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
        q, g = np.roll(z, (dy, dx), (0, 1)), np.roll(part, (dy, dx), (0, 1)); e |= a & (g > 0) & (((g != part) & (q > z + .9)) | (q > z + 7))
    e &= ~glow; img = np.where(e[..., None], R.lit(img, np.full(a.shape, -soft_edge)), img)
    res = np.dstack([np.clip(img, 0, 1), a.astype(float)]); free = ~a
    if rim:
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            q = np.roll(res, (-dy, -dx), (0, 1)); hit = free & np.roll(a, (-dy, -dx), (0, 1)); res[hit, :3] = R.lit(q[hit, :3], np.full(hit.sum(), -.72)); res[hit, 3] = 1; free &= ~hit
    code = np.where(a & ~e & ~glow, 1 + step, 0); nrm = np.round(np.clip(T[..., :2], 0, 1) * 31) / 31
    tm = np.dstack([np.where((code > 0)[..., None], nrm, .5), code * 16 / 255, (res[..., 3] > .5).astype(float)])
    if wear > 0:      # дым рвётся: дыры растут от края
        yy, xx = np.mgrid[0:H, 0:W]; hole = soft(xx / 3.4, yy / 3.0, 5) * .8 + h2(xx * 1.0, yy * 1.0, 2) * .2 < wear; res[hole] = 0; tm[hole] = 0
    rows = np.where((res[..., 3] > .5).any(1))[0]; return res, tm, int(rows[-1]) + 1


def trim(shots, w, h, name):
    """низ касается последней строки, середина мира — середина кадра; если предмету тесно, кадр растёт вверх и поровну в стороны"""
    low = shots[0][2] if name in ("tut", "anar") else max(q[2] for q in shots); W = shots[0][0].shape[1]; a = np.any([s[0][..., 3] > .5 for s in shots], 0); rows, cols = np.where(a.any(1))[0], np.where(a.any(0))[0]
    H2 = max(h, int(low - rows[0])); W2 = max(w, 2 * max(W // 2 - int(cols[0]), int(cols[-1]) + 1 - W // 2))
    if (H2, W2) != (h, w): print("  %s: рамка выросла %d×%d → %d×%d" % (name, w, h, W2, H2))
    if rows[-1] >= low: print("  %s: кадр вылез вниз на %d" % (name, rows[-1] + 1 - low))
    if name in ("puff", "leaf"): low = shots[0][0].shape[0] - 40 + (0 if name == "leaf" else 0)      # парит: место в кадре постоянное
    x0 = W // 2 - W2 // 2; return [(s[0][low - H2:low, x0:x0 + W2], s[1][low - H2:low, x0:x0 + W2]) for s in shots], W2, H2


def pack(frames, path, levels=28):
    """кадры в ряд, под ними их карты света"""
    from PIL import Image
    top = np.hstack([np.round(np.clip(f[0], 0, 1) * levels) / levels for f in frames]); low = np.hstack([f[1] for f in frames]); im = np.round(np.vstack([top, low]) * 255).astype(np.uint8); im[im[..., 3] < 128] = 0; im[..., 3][im[..., 3] > 0] = 255
    Image.fromarray(im).save(path, "WEBP", lossless=True, method=6, quality=100, exact=True)
