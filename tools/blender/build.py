# Кирпичики для домов и больших зданий: сетка с плоскими гранями, узоры материалов, тени и контур.
# Единица = 1 точка картинки. x вправо, y от зрителя, z вверх; фасад стоит в плоскости y = 0.
import numpy as np, render as R
from body import rgb, v3, unit, GOLD, INK
from math import sin, cos, pi, radians

PLASTER, BRICK, WOOD, GIRIH, GRID, PLANK, CLOTH, DOME, LEAF, STONE, GLOW, PLAIN, ROOF, KUFIC, REED, MOSAIC = range(1, 17)
IVORY, OAK, BEAM, DARK = rgb("ffe6ac"), rgb("a15c39"), rgb("683835"), rgb("2a1c2a")

def tilt(deg):
    """дома снимаем чуть больше сверху, чем людей: видно край крыши"""
    t = radians(deg); R.VIEW = v3(0, -cos(t), sin(t)); R.UP = v3(0, sin(t), cos(t)); R.cam.rotation_euler = (radians(90) - t, 0, 0)

def tone(c, k): return R.lit(np.asarray(c, float), k)
def h2(a, b, s=0): q = np.sin(a * 12.9898 + b * 78.233 + s * 37.719) * 43758.5453; return q - np.floor(q)
def soft(a, b, s=0):
    i, j = np.floor(a), np.floor(b); f, g = a - i, b - j; f, g = f * f * (3 - 2 * f), g * g * (3 - 2 * g)
    return (h2(i, j, s) * (1 - f) + h2(i + 1, j, s) * f) * (1 - g) + (h2(i, j + 1, s) * (1 - f) + h2(i + 1, j + 1, s) * f) * g


class Set:
    def __init__(self): self.v, self.n, self.c, self.p, self.m, self.f, self.k, self.part = [], [], [], [], [], [], 0, 1; self.holes, self.under = [], []      # проёмы и ткани; навесы: тут огню не место

    def new(self): self.part += 1; return self.part

    def quad(self, P, col, mat, nrm=None):
        P = np.array(P, float); n = unit(np.cross(P[1] - P[0], P[3] - P[0])) if nrm is None else unit(np.asarray(nrm, float))
        self.raw(P, np.repeat(n[None], 4, 0), np.repeat(np.asarray(col, float)[None], 4, 0), mat, [[0, 1, 2, 3]])

    def raw(self, v, n, c, mat, f, part=None):
        self.v.append(v); self.n.append(n); self.c.append(c); self.p.append(np.full(len(v), self.part if part is None else part)); self.m.append(np.full(len(v), mat)); self.f.append(np.array(f) + self.k); self.k += len(v)

    def box(self, x0, x1, y0, y1, z0, z1, col, mat=PLAIN, top=None, new=True):
        if new: self.new()
        t = col if top is None else top
        self.quad([(x0, y0, z0), (x1, y0, z0), (x1, y0, z1), (x0, y0, z1)], col, mat, (0, -1, 0))
        self.quad([(x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)], t, mat if top is None else ROOF, (0, 0, 1))
        self.quad([(x0, y1, z0), (x0, y0, z0), (x0, y0, z1), (x0, y1, z1)], col, mat, (-1, 0, 0)); self.quad([(x1, y0, z0), (x1, y1, z0), (x1, y1, z1), (x1, y0, z1)], col, mat, (1, 0, 0))

    def mesh(self, m, mat=PLAIN):
        """сетка из body.Mesh (трубы, шары)"""
        v, n, c, ids, f = m.done(); self.new(); self.raw(v, n, c, mat, f, self.part)

    def tube(self, pts, rad, col, mat=PLAIN, n=12, cap=True, flat=1.0, side=None):
        from body import Mesh
        m = Mesh(); m.tube(pts, rad, col, 1, n=n, cap=cap, flat=flat, side=side); self.mesh(m, mat)

    def ball(self, at, r, col, mat=PLAIN, n=12):
        from body import Mesh
        m = Mesh(); m.ball(at, r, col, 1, n=n); self.mesh(m, mat)

    def shape(self, pts, y, col, mat, nrm=(0, -1, 0)):
        """плоская фигура в плоскости фасада, веером от середины"""
        self.new(); q = np.array([(x, y, z) for x, z in pts], float); c = q.mean(0); a = np.concatenate([[c], q]); k = len(q); f = [[0, 1 + i, 1 + (i + 1) % k, 1 + (i + 1) % k] for i in range(k)]
        self.raw(a, np.repeat(unit(np.array(nrm, float))[None], k + 1, 0), np.repeat(np.asarray(col, float)[None], k + 1, 0), mat, f)

    # ---------- части домов ----------
    def wall(self, x0, x1, z0, z1, col, mat=PLASTER, y=0.0, deep=30.0, roof=None): self.box(x0, x1, y, y + deep, z0, z1, col, mat, roof if roof is not None else tone(col, .12))

    def arch(self, cx, z, w, h, fill=DARK, frame=None, mat=GRID, y=0.0, rim=2.2, out=1.6):
        """стрельчатый проём: рама валиком, внутри решётка, дверь или темнота"""
        self.holes.append((cx - w / 2 - rim, cx + w / 2 + rim, z, z + h)); s = h - w * .62; pts = [(cx - w / 2, z), (cx - w / 2, z + s)]
        for t in np.linspace(0, 1, 9)[1:]: pts.append((cx - w / 2 * cos(t * pi / 2) ** .9, z + s + (h - s) * sin(t * pi / 2) ** 1.15))
        pts += [(2 * cx - a, b) for a, b in pts[-2::-1]]
        self.shape(pts, y - .25, fill, mat)
        if frame is not None: self.tube([v3(a, y - .6, b) for a, b in pts], [rim] * len(pts), frame, PLAIN, n=8, cap=False)
        return pts

    def door(self, cx, z, w, h, col=OAK, frame=BEAM, y=0.0):
        self.arch(cx, z, w, h, col, frame, PLANK, y); self.box(cx - .6, cx + .6, y - 1.0, y, z, z + h * .84, tone(col, -.5))
        for s in (-1, 1): self.ball(v3(cx + s * 3.2, y - 1.4, z + h * .42), (1.1, .9, 1.1), GOLD, n=7)

    def window(self, cx, z, w, h, frame, y=0.0, shut=None):
        e = 3 if shut is None else 7.5; self.holes.append((cx - w / 2 - e, cx + w / 2 + e, z, z + h)); self.box(cx - w / 2 - 1.6, cx + w / 2 + 1.6, y - 1.4, y, z - 1.6, z + h + 1.6, frame); self.box(cx - w / 2, cx + w / 2, y - 1.6, y - .4, z, z + h, DARK, GRID)
        if shut is not None:
            for s in (-1, 1): self.box(cx + s * (w / 2 + 4.2) - 2.8, cx + s * (w / 2 + 4.2) + 2.8, y - 1.3, y, z - .6, z + h + .6, shut, PLANK)
        self.box(cx - w / 2 - 3, cx + w / 2 + 3, y - 3.2, y, z - 3.2, z - 1.4, tone(frame, .15))

    def beams(self, x0, x1, z, step=8, r=1.7, out=5, y=0.0, col=OAK):
        for x in np.arange(x0 + step / 2, x1, step): self.tube([v3(x, y + 1, z), v3(x, y - out, z)], [r, r], col, PLAIN, n=8); self.ball(v3(x, y - out - .3, z), (r * .7, .5, r * .7), tone(col, .3), n=6)

    def belt(self, x0, x1, z0, z1, col, y=0.0, out=1.2, mat=GIRIH):
        self.box(x0, x1, y - out, y, z0, z1, col, mat); self.box(x0, x1, y - out - .8, y, z1, z1 + 1.4, GOLD); self.box(x0, x1, y - out - .8, y, z0 - 1.4, z0, tone(GOLD, -.1))

    def merlons(self, x0, x1, z, col, step=16, w=11, h=9, y=0.0):
        for x in np.arange(x0 + step / 2, x1, step): self.box(x - w / 2, x + w / 2, y - .4, y + 4, z, z + h, col, PLASTER); self.box(x - 1.2, x + 1.2, y - .7, y, z + 2, z + 6, tone(col, -.6))

    def column(self, x, z0, z1, y=-6.0, r=2.0, col=OAK):
        """резная колонна айвана: база-дыня, ствол, сталактитовая капитель"""
        H = z1 - z0; self.tube([v3(x, y, z0), v3(x, y, z0 + 2.4)], [r * 1.7] * 2, rgb("b9a78c"), STONE, n=10); self.ball(v3(x, y, z0 + 4.6), (r * 1.55, r * 1.5, 2.6), tone(col, -.1), n=10)
        self.tube([v3(x, y, z0 + 6), v3(x, y, z0 + H * .45), v3(x, y, z1 - 8)], [r * .75, r * 1.05, r * .72], col, WOOD, n=10); self.tube([v3(x, y, z1 - 9), v3(x, y, z1 - 5), v3(x, y, z1)], [r * .8, r * 1.4, r * 2.4], tone(col, .1), PLAIN, n=10)
        for q in (z0 + 7.4, z1 - 9.6): self.tube([v3(x, y, q - .6), v3(x, y, q + .6)], [r * 1.15] * 2, GOLD, PLAIN, n=10, cap=False)

    def rail(self, x0, x1, z, y, h=9, col=OAK, step=5):
        self.box(x0, x1, y - .8, y + .8, z + h - 1.6, z + h, tone(col, .12)); self.box(x0, x1, y - .6, y + .6, z, z + 1.2, col)
        for x in np.arange(x0 + step / 2, x1, step): self.tube([v3(x, y, z + 1), v3(x, y, z + h * .5), v3(x, y, z + h - 1.4)], [.7, 1.35, .7], tone(col, -.04), PLAIN, n=7, cap=False)

    def awning(self, x0, x1, z, cols, y=0.0, out=15, drop=7, sag=2.2, n=22):
        """навес провисает между жердями, край фестонами"""
        self.holes.append((x0, x1, z - drop - 5, z + 2)); self.new(); P, C = [], []
        for j in range(7):
            t = j / 6; row, cl = [], []
            for i in range(n):
                u = i / (n - 1); dip = sag * sin(pi * u) * sin(pi * min(1, t * 1.1)) + sag * .5 * abs(sin(u * pi * 4)) * t
                row.append(v3(x0 + (x1 - x0) * u, y - out * t, z - drop * t - dip)); cl.append(cols[int(u * 7.999) % len(cols)])
            P.append(row); C.append(cl)
        P.append([p + v3(0, -.4, -3.2 - 1.4 * abs(sin(i / (n - 1) * pi * 8))) for i, p in enumerate(P[-1])]); C.append(C[-1]); P = np.array(P); C = np.array(C); a, b, _ = P.shape
        du = np.gradient(P, axis=1); dv = np.gradient(P, axis=0); N = np.cross(dv, du); N /= np.maximum(np.linalg.norm(N, axis=2, keepdims=True), 1e-6); N[N[..., 2] < 0] *= -1; N[-1] = v3(0, -1, .1)
        f = [[r * b + q, r * b + q + 1, (r + 1) * b + q + 1, (r + 1) * b + q] for r in range(a - 1) for q in range(b - 1)]
        self.raw(P.reshape(-1, 3), N.reshape(-1, 3), C.reshape(-1, 3), CLOTH, f)

    def carpet(self, x, z, w, h, col, y=0.0):
        self.holes.append((x, x + w, z - h, z)); self.box(x, x + w, y - .8, y, z - h, z, col, CLOTH); self.box(x + 2, x + w - 2, y - 1.0, y, z - h + 2, z - 2, tone(col, -.35)); self.box(x + 3, x + w - 3, y - 1.2, y, z - h + 3, z - 3, col)
        for k in range(int(h // 9)): c = z - h + 6 + k * 9; self.shape([(x + w / 2 - w * .26, c), (x + w / 2, c - 3.4), (x + w / 2 + w * .26, c), (x + w / 2, c + 3.4)], y - 1.4, GOLD, PLAIN)
        for k in range(int(w // 2)): self.box(x + k * 2 + .3, x + k * 2 + 1.2, y - .8, y, z - h - 2.4, z - h, IVORY, new=k == 0)

    def dome(self, x, y, z, r, col, rib, ribs=22, sharp=1.18, drum=6, belt=None):
        """ребристый купол на барабане"""
        if drum: self.tube([v3(x, y, z - drum), v3(x, y, z)], [r * .97] * 2, rgb("cfae7c") if belt is None else belt, GIRIH if belt is not None else BRICK, n=32, cap=False); self.tube([v3(x, y, z - .6), v3(x, y, z + .8)], [r * 1.06] * 2, rgb("ecd7a8"), PLAIN, n=32, cap=False)
        a = np.linspace(0, 2 * pi, ribs * 6, endpoint=False); P, C = [], []
        for t in np.linspace(0, 1, 18):
            q = r * 1.03 * max(0.0, 1 - t ** 2.3) ** .5 * (1 + .10 * sin(t * pi * .8)); bump = 1 + .045 * np.abs(np.sin(a * ribs / 2)) * (1 - t); P.append(np.stack([x + q * bump * np.cos(a), y + q * bump * np.sin(a), np.full(len(a), z + .8 + r * sharp * t)], -1))
            w = np.abs(np.sin(a * ribs / 2))[:, None]; C.append(np.where(w < .28, rib, col))
        from body import Mesh
        m = Mesh(); m.grid(np.array(P), np.array(C), 1); self.mesh(m, DOME); top = z + r * sharp; self.tube([v3(x, y, top - 1), v3(x, y, top + 7)], [.9, .5], GOLD, PLAIN, n=6); self.ball(v3(x, y, top + 2.4), (1.7, 1.7, 1.5), GOLD, n=7); self.ball(v3(x, y, top + 5), (1.2, 1.2, 1.1), GOLD, n=6)

    def crown(self, x, y, z, r, col, n=26, seed=1):
        g = np.random.default_rng(seed)
        self.new(); keep = self.part
        for k in range(n):
            d = unit(g.normal(size=3)); q = r * (.55 + .5 * g.random()); self.ball(v3(x, y, z) + d * q * v3(1.15, .8, .85), (r * .36,) * 3, tone(col, .22 * d[2] - .06 + .1 * g.random()), LEAF, n=7); self.p[-1][:] = keep

    def pot(self, x, z, s=1.0, col=rgb("b0603a"), y=-5.0): self.tube([v3(x, y, z), v3(x, y, z + 2.5 * s), v3(x, y, z + 6 * s), v3(x, y, z + 8.4 * s), v3(x, y, z + 9.4 * s)], [2.0 * s, 3.6 * s, 3.3 * s, 1.8 * s, 2.3 * s], col, PLAIN, n=12, cap=False); self.ball(v3(x, y, z + 9 * s), (1.6 * s, 1.6 * s, .4), DARK, n=7)

    def logs(self, x0, x1, z, rows=4, r=2.2, y=-6.0):
        for j in range(rows):
            for x in np.arange(x0 + r + (j % 2) * r, x1 - r + .1, 2 * r): self.tube([v3(x, y + 6, z + r + j * r * 1.75), v3(x, y, z + r + j * r * 1.75)], [r, r], rgb("7a4a30"), WOOD, n=9, cap=False); self.ball(v3(x, y - .1, z + r + j * r * 1.75), (r * .86, .5, r * .86), rgb("d8a468") if (x * 7 + j) % 3 > 1 else rgb("c48c52"), n=8)


def sconces(s, w, z0=24, z1=54, half=4.5):
    """где на стене можно повесить факел: подальше от окон, дверей, товара и ткани, лучше не под балконом"""
    out = []
    for x in range(6, w - 5):
        near = [max(a - x, x - b) - half for a, b, lo, hi in s.holes if hi > z0 and lo < z1]; gap = min(near + [x - 3, w - 3 - x, 12])
        if gap >= 1: out.append((gap - (9 if any(a - 5 < x < b + 5 for a, b in s.under) else 0), x))
    best = []; out = [q for q in out if q[0] >= 1] or out
    for g, x in sorted(out, key=lambda q: (-q[0], abs(q[1] - w / 2))):
        if all(abs(x - o) > 22 for o in best): best.append(x)
    return best[:3]


def pattern(c, mat, u, w, seed):
    """узор материала по месту на стене: u вдоль, w вверх"""
    k = np.zeros(u.shape); U, Wd = np.floor(u), np.floor(w)
    m = mat == PLASTER
    if m.any():
        q = soft(u / 17, w / 11, seed) - .5; k = np.where(m, q * .22 + (h2(U, Wd, seed) - .5) * .05, k); k = np.where(m & (np.abs(soft(u / 23, w / 23, seed + 5) - .5) < .012), -.32, k); k = np.where(m & (h2(np.floor(u / 5), np.floor(w / 2), seed + 3) > .965), -.16, k)
    m = np.isin(mat, (BRICK, KUFIC)); row = np.floor(w / 4); col = np.floor(u / 8 + (row % 2) * .5)
    k = np.where(m, (h2(col, row, seed) - .5) * .24, k); k = np.where(m & ((Wd % 4 == 0) | (np.floor(u + (row % 2) * 4) % 8 == 0)), -.30, k); k = np.where(m & (Wd % 4 == 3), k + .10, k)
    m = np.isin(mat, (WOOD, PLANK)); k = np.where(m, (h2(np.floor(u / 4), np.floor(w / 9), seed) - .5) * .16 + (h2(U, np.floor(w / 6), seed) - .5) * .14, k); k = np.where((mat == PLANK) & (U % 5 == 0), -.42, k)
    m = mat == STONE; k = np.where(m, (soft(u / 4, w / 4, seed) - .5) * .4, k)
    m = mat == REED; k = np.where(m, (h2(U, np.floor(w / 5 + h2(U, 1.0, seed) * 3), seed) - .5) * .5, k)
    m = mat == ROOF; k = np.where(m, (soft(u / 9, w / 4, seed + 2) - .5) * .3, k)
    m = mat == LEAF; k = np.where(m, (h2(np.floor(u / 2), np.floor(w / 2), seed) - .5) * .46, k)
    m = mat == CLOTH; k = np.where(m, np.where((U + Wd) % 2 == 0, .03, -.04), k)
    c = tone(c, k)
    m = mat == GRID                                                    # решётка-панджара: золотистые переплёты по тёмному
    if m.any(): d = np.minimum((u + w) % 6, (u - w) % 6); c = np.where((m & (d < 1.0))[..., None], rgb("8a5434"), c); c = np.where((m & (d < 1.0) & ((u - 6 * np.floor(u / 6)) < 1.2))[..., None], rgb("d8965a"), c)
    m = mat == GIRIH                                                   # восьмиконечные звёзды
    if m.any():
        x, y = u % 13 - 6.5, w % 13 - 6.5; a, b = np.abs(x), np.abs(y); star = np.minimum(np.maximum(a, b), (a + b) * .7071); g = np.where(star < 1.5, 0, np.where(star < 3.4, 1, np.where(star < 4.5, 2, np.where(np.abs(a - b) < .8, 2, 3))))
        c = np.where((m & (g == 0))[..., None], rgb("fff0c0"), c); c = np.where((m & (g == 1))[..., None], tone(c, .42), c); c = np.where((m & (g == 2))[..., None], GOLD, c); c = np.where((m & (g == 3))[..., None], tone(c, -.28), c)
    m = mat == KUFIC                                                   # глазурованный кирпич надписью
    if m.any(): g = h2(np.floor(u / 4), np.floor(w / 4), seed + 9) > .62; c = np.where((m & g & (Wd % 4 != 0))[..., None], rgb("2a86b8"), c)
    m = mat == MOSAIC                                                  # осыпавшаяся мозаика: квадратики вразнобой, местами голый кирпич
    if m.any():
        g = h2(np.floor(u / 4), np.floor(w / 4), seed + 6)
        for lo, col in ((.45, "2f98a8"), (.28, "1f5f8c"), (.16, "55b8c0"), (-.1, "a8977a")): c = np.where((m & (g > lo) & (g <= lo + (.6 if lo > .4 else .18)))[..., None], rgb(col), c)
        c = np.where((m & (Wd % 4 == 0))[..., None], tone(c, -.14), c)
    return c


def shade(px_d, L, a, step=1.0, far=46):
    """тень в плоскости экрана: идём к свету и смотрим, не закрыл ли кто"""
    H, W = px_d.shape; ys, xs = np.mgrid[0:H, 0:W]; dark = np.zeros((H, W), bool)
    for t in np.arange(2, far, step):
        x = np.round(xs + L[0] * t).astype(int); y = np.round(ys - L[1] * t).astype(int); ok = (x >= 0) & (x < W) & (y >= 0) & (y < H); z = np.where(ok, px_d[np.clip(y, 0, H - 1), np.clip(x, 0, W - 1)], -9999.0); q = px_d + L[2] * t
        dark |= (z > q + 1.2) & (z < q + 26)
    return dark & a


def lamps(mat, up, u, w):
    """что светится ночью: стекло за решёткой и фонари, свет гуще книзу окна"""
    g = mat == GRID; d = np.minimum((u + w) % 6, (u - w) % 6); im = np.zeros(mat.shape + (4,)); q = np.clip(.62 + .3 * soft(u / 5, w / 7, 3), 0, 1)[..., None]
    im[..., :3] = rgb("e8742c") * (1 - q) + rgb("ffd98a") * q; im[..., 3] = g & (d >= 1.0)
    m = mat == GLOW; im[m] = (*rgb("ffe9a8"), 1); return im


def picture(s, w, h, ground, seed=1, snow=False, edge=True, cast=True, light=None, night=False):
    """вся сцена одним кадром w×h; ground — сколько точек под землёй"""
    v, n, c = (np.concatenate(x) for x in (s.v, s.n, s.c)); p, m = np.concatenate(s.p).astype(float), np.concatenate(s.m).astype(float); f = np.concatenate(s.f)
    R.setup(w, h, ground); R.PAD = max(w, h) + 8; R.DEEP = 4.0 * R.PAD; L = unit(v3(-.55, -.62, .70) if light is None else light); v = v - v3(w / 2, 0, 0)
    side = np.where(np.abs(n[:, 0]) > .7, v[:, 1], v[:, 0] + w / 2); up = np.where(np.abs(n[:, 2]) > .8, -v[:, 1], v[:, 2])
    A = R.shoot(v, np.clip(c, 0, 1), f, 1, 1)[0][0]; B = R.shoot(v, np.stack([(n @ L) * .5 + .5, p / 1024, (v @ R.VIEW) / R.DEEP + .5], 1), f, 1, 1)[0][0]; C = R.shoot(v, np.stack([side / 1024 + .5, up / 1024 + .5, m / 32], 1), f, 1, 1)[0][0]; N = R.shoot(v, np.stack([n[:, 2] * .5 + .5] * 3, 1), f, 1, 1)[0][0]
    a = A[..., 3] > .5; ndl = B[..., 0] * 2 - 1; part = np.where(a, np.round(B[..., 1] * 1024), 0); z = np.where(a, (B[..., 2] - .5) * R.DEEP, -9999.0); mat = np.where(a, np.round(C[..., 2] * 32), 0); u, up = (C[..., 0] - .5) * 1024, (C[..., 1] - .5) * 1024; rise = N[..., 0] * 2 - 1
    col = pattern(A[..., :3], mat, u, up, seed)
    if snow: cover = a & (rise > .55) & (mat != GLOW) & (soft(u / 6, up / 6, seed + 4) > .16 - rise * .1); col = np.where(cover[..., None], np.where((soft(u / 8, up / 5, seed) > .45)[..., None], rgb("eef4fc"), rgb("d2deef")), col)
    k = np.select([ndl > .86, ndl > .55, ndl > .16, ndl > -.2], [.20, .06, -.08, -.26], -.42)
    if cast: k = np.where(shade(z, (L[0], L.dot(R.UP), L.dot(R.VIEW)), a), np.minimum(k, 0) - .30, k)
    k = np.where(mat == GLOW, .1, k); img = R.lit(col, k)
    if edge:
        e = np.zeros(a.shape, bool); hi = np.zeros(a.shape, bool)
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            q, g = np.roll(z, (dy, dx), (0, 1)), np.roll(part, (dy, dx), (0, 1)); e |= a & (g > 0) & (g != part) & (q > z + .9)
        img = np.where(e[..., None], R.lit(img, np.full(a.shape, -.40)), img)
    res = np.dstack([np.clip(img, 0, 1), a.astype(float)]); free = ~a
    for dy, dx in ((1, 0), (0, 1), (0, -1)):                           # контур сверху и с боков, снизу дом стоит на земле
        q = np.zeros_like(res); q[max(0, -dy):h - max(0, dy), max(0, -dx):w - max(0, dx)] = res[max(0, dy):h - max(0, -dy), max(0, dx):w - max(0, -dx)]; hit = free & (q[..., 3] > .5); res[hit, :3] = R.lit(q[hit, :3], np.full(hit.sum(), -.72)); res[hit, 3] = 1; free &= ~hit
    return (res, lamps(mat, up, u, up)) if night else res
