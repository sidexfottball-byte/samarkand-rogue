# python smear.py -- <папка> [чудище движение…]          (bpy из pip или blender -b --python)
# Толстая дуга маха, снятая с самой модели: рука и оружие проходят весь удар сразу, копии сливаются в одно тело.
# Чудище в mobs.py отдаёт m.tool — точки от локтя к концу оружия: [(место, толщина, цвет)…]. Два кулака — m.tool и m.tool2.
# Кадры: дуга растёт, цельная, цельная, рвётся, лохмотья, один край. Файл art/fx/smear_<чудище>_<движение>.webp, рисует smear.gd (CELL).
import sys, os
at = sys.argv.index("--"); folder, only = sys.argv[at + 1], sys.argv[at + 2:]
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.argv = sys.argv[:at + 1] + [folder]; os.makedirs(folder, exist_ok=True)
import numpy as np, render as R, mobs, body
from body import v3, unit, rgb, Mesh, rz
from math import radians
from PIL import Image
# кто: движение, с какой доли до какой идёт удар, размер клетки, точек под ногами, швов, докуда вперёд хватает удар (в точках рисунка)
SWEEP = {"dev": [("lift", .38, .80, 300, 270, 62, 9, 92)], "calf": [("lift", .38, .80, 186, 166, 38, 7, 62)], "golem": [("slam", .48, .66, 270, 250, 76, 8, 90)]}
SWEEP.update({
    "frostwing": [("fan",.40,.65,144,122,22,6,56)],
    "quill": [("salvo",.40,.62,132,110,24,5,54)],
    "gaoler": [("whip",.40,.65,212,136,35,8,92)],
    "cinder": [("lash",.40,.65,142,100,30,5,62)],
    "irbis": [("rake", .4, .65, 280, 210, 50, 7, 107)],
    "ashshah": [("sunder", .4, .65, 324, 260, 62, 10, 132), ("reap", .4, .65, 324, 260, 62, 9, 132)],
})
STEPS = 46

def soft(y, x, s):
    N = np.random.default_rng(11).uniform(0, 1, (64, 64)); y, x = y + s * 7.3, x + s * 3.1; i, j = np.floor(y).astype(int), np.floor(x).astype(int); f, g = y - i, x - j; f, g = f * f * (3 - 2 * f), g * g * (3 - 2 * g); a = lambda p, q: N[p % 64, q % 64]
    return (a(i, j) * (1 - f) + a(i + 1, j) * f) * (1 - g) + (a(i, j + 1) * (1 - f) + a(i + 1, j + 1) * f) * g

def path(make, anim, t0, t1, which):
    out = []
    for k in range(STEPS):
        t = t0 + (t1 - t0) * k / (STEPS - 1); m = make(anim, t, 0, 1); tool = getattr(m, which, None)
        if tool is None: return None
        out.append(tool)
    # конец оружия дошёл до пола — мах кончился, дальше оно только ложится
    if anim in ("reap", "whip", "fan", "lash"): return out
    z = [x[-1][0][2] - x[-1][1] for x in out]; stop = next((k for k, h in enumerate(z) if h < min(z) + 1.5), len(z) - 1); w = np.linspace(0, stop, STEPS); a = np.floor(w).astype(int); f = w - a
    return [[(p[0] * (1 - g) + q[0] * g, p[1], p[2]) for p, q in zip(out[i], out[min(i + 1, stop)])] for i, g in zip(a, f)]

def tone(c, k): return R.lit(np.asarray(c, float), k)

def picture(A, B, cols, rs, segs, q, W, H):
    """A: место вдоль руки, доля удара, край. Кадр q из шести"""
    on = A[..., 3] > .5; u, s = A[..., 0], A[..., 1]; yy, xx = np.mgrid[0:H, 0:W]
    grow = (.70, 1, 1, 1, 1, 1)[q]; on = on & (s <= grow); s2 = s / grow
    n = soft(u * 11, s * 5.0, 1) * .7 + soft(u * 26, s * 12, 2) * .3                       # зерно вытянуто вдоль маха
    on &= n < .20 + s2 * 2.0                                                             # хвост растрёпан
    on &= ~((u < .34) & (n > .30 + u * 1.5))
    torn = (0, 0, 0, .40, .56, .66)[q]; rag = soft(u * 30, s * 5.5, 5) * .75 + soft(u * 60, s * 14, 6) * .25   # клочья длинные и узкие, как нити
    if q > 2: on &= (rag > torn - .10 * (u > .88)) & (s < (1, 1, 1, 1, .97, .92)[q])
    c = np.array(cols); i = np.clip(np.searchsorted(rs, u), 0, len(cols) - 1); base = c[i]
    k = np.select([u > .90, u > .66, u > .42], [.42, .08, -.14], -.38) + np.where(n > .62, .12, 0) - np.where(n < .28, .10, 0)
    rgb_ = tone(base, 0); rgb_ = np.where(k[..., None] < 0, base + (np.array([.13, .07, .21]) - base) * np.minimum(1, -k)[..., None], base + (np.array([1, .94, .74]) - base) * np.minimum(1, np.maximum(k, 0))[..., None])
    if q < 4:                                                                            # швы поперёк, как у сложенных копий
        f = np.mod(s * segs + (1 - u) * .25, 1); line = (f < .085) & (s > .16); rgb_ = np.where(line[..., None], base * .30 + np.array([.05, .03, .08]), rgb_)
    # тёмная черта там, где дуга кончается, кроме светлого края
    edge = np.zeros_like(on)
    for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)): edge |= on & ~np.roll(on, (dy, dx), (0, 1))
    if q < 4: rgb_ = np.where((edge & (u < .84))[..., None], np.array([.12, .07, .13]), rgb_)
    return np.dstack([np.clip(rgb_, 0, 1), on.astype(float)])

def shoot(kind, anim, t0, t1, W, H, ground, segs, reach):
    make, zoom = mobs.MOBS[kind][:2]; R.setup(W, H, ground); rows = [[] for _ in range(5)]; allv = []; k = 0; box = [[], [], []]
    for which in ("tool", "tool2"):
        P = path(make, anim, t0, t1, which)
        if P is None: continue
        far = max(-p[0][1] + p[1] for x in P for p in x) * zoom; k_ = min(1, reach / far); P = [[(p[0] * np.array([1, k_ if p[0][1] < 0 else 1, 1]), p[1], p[2]) for p in x] for x in P]      # дуга не длиннее самого удара
        L = [np.linalg.norm(np.array(P[0][i + 1][0]) - P[0][i][0]) for i in range(len(P[0]) - 1)]; along = np.concatenate([[0], np.cumsum(L)]) / sum(L); m = Mesh()
        for q, tool in enumerate(P):
            s = q / (STEPS - 1); thin = .34 + .66 * min(1, s / .45); pts = [x[0] for x in tool]; col = np.array([[a, s, 0] for a in along]); m.tube(pts, [x[1] * thin for x in tool], col, 2, n=9)
        cols = [x[2] for x in P[0]]; v, nn, c, ids, f = m.done()
        # место вдоль руки меряем от плеча по прямой: светлым выйдет только самый край дуги
        hub = np.mean([x[0][0] for x in P], 0); far = np.linalg.norm(v - hub, axis=1); top = np.percentile(far, 99.5); c = c.copy(); c[:, 0] = np.clip(far / top, 0, 1); rs = np.clip(along, 0, 1) * .97; v = v * zoom
        for r, d in enumerate(mobs.FIVE):
            T = rz(radians(R.DIRS[d])); box[0].append(v @ T.T - R.UP * r * R.PAD); box[1].append(c); box[2].append(f + k); k += len(v)
    v, c, f = (np.concatenate(x) for x in box); A = R.shoot(v, np.clip(c, 0, 1), f, 5, 1)
    pics = np.vstack([np.hstack([picture(A[r][0], None, cols, rs, segs, q, W, H) for q in range(6)]) for r in range(5)])
    pics[..., :3] = np.round(pics[..., :3] * 20) / 20; pics[pics[..., 3] < .5] = 0
    Image.fromarray(np.round(pics * 255).astype(np.uint8)).save(os.path.join(folder, "smear_%s_%s.webp" % (kind, anim)), "WEBP", lossless=True, method=6, quality=100, exact=True); print("DONE", kind, anim, pics.shape, flush=True)

for kind in SWEEP:
    for job in SWEEP[kind]:
        if not only or (kind in only[::2] and job[0] in only[1::2]): shoot(kind, *job)
if os.path.exists(R.tmp): os.remove(R.tmp)
