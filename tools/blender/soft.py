# Снять модель без Blender: та же ортогональная камера и те же точки, но треугольники красит numpy.
# Оружие:  python3 tools/blender/arms.py --soft -- <папка> [оружие…]
# Вор:     python3 tools/blender/soft.py -- <папка> [--look=… | --torch | --full] <движение…>      ключи те же, что у render.py
import sys, os
from unittest.mock import MagicMock
sys.modules.setdefault("bpy", MagicMock())
import numpy as np
argv = sys.argv[:]; hero = __name__ == "__main__"
sys.argv = argv + ["--soft"] if hero else argv[:argv.index("--") + 2]      # render.py не должен принять имена оружия за движения вора
if hero: sys.argv = argv[:1] + ["--soft"] + argv[1:]
import render as R
sys.argv = argv
from PIL import Image
last = {}


def hits(v, f, rows, cols):
    """какой треугольник виден в каждой точке: [точка, вершины, веса]. Три снимка одного кадра (цвет, свет, наклон) считают это один раз"""
    key = (len(v), len(f), rows, cols, float(v[::97].sum()), int(f[::89].sum()))
    if key in last: return last[key]
    w, h = cols * R.PAD, rows * R.PAD
    x = v[:, 0] - R.mid[0] + R.PAD / 2; y = R.PAD / 2 - (v - R.mid) @ R.UP; z = v @ R.VIEW
    tri = np.vstack([f[:, [0, 1, 2]], f[:, [0, 2, 3]]])
    X, Y, Z = x[tri], y[tri], z[tri]
    d = (Y[:, 1] - Y[:, 2]) * (X[:, 0] - X[:, 2]) + (X[:, 2] - X[:, 1]) * (Y[:, 0] - Y[:, 2])
    x0 = np.maximum(0, np.floor(X.min(1) - .5)).astype(int); y0 = np.maximum(0, np.floor(Y.min(1) - .5)).astype(int)
    nx = np.minimum(w, np.ceil(X.max(1)).astype(int) + 1) - x0; ny = np.minimum(h, np.ceil(Y.max(1)).astype(int) + 1) - y0
    ok = (np.abs(d) > 1e-9) & (nx > 0) & (ny > 0)
    best = np.full(h * w, -1e9); who = np.full(h * w, -1); wp = np.zeros(h * w); wq = np.zeros(h * w)
    size = nx * 1000 + ny
    for s in np.unique(size[ok]):                              # треугольники одного размера считаются разом
        at = np.nonzero(ok & (size == s))[0]; a, b = divmod(int(s), 1000)
        Xa, Ya, Za, da = X[at], Y[at], Z[at], d[at]
        for dy in range(b):
            for dx in range(a):
                gx = x0[at] + dx + .5; gy = y0[at] + dy + .5
                p = ((Ya[:, 1] - Ya[:, 2]) * (gx - Xa[:, 2]) + (Xa[:, 2] - Xa[:, 1]) * (gy - Ya[:, 2])) / da
                q = ((Ya[:, 2] - Ya[:, 0]) * (gx - Xa[:, 2]) + (Xa[:, 0] - Xa[:, 2]) * (gy - Ya[:, 2])) / da
                r = 1 - p - q; hit = (p >= -1e-6) & (q >= -1e-6) & (r >= -1e-6)
                if not hit.any(): continue
                k = at[hit]; pix = (y0[k] + dy) * w + x0[k] + dx
                far = p[hit] * Za[hit, 0] + q[hit] * Za[hit, 1] + r[hit] * Za[hit, 2]
                o = np.lexsort((-k, far)); k, pix, far, pp, qq = k[o], pix[o], far[o], p[hit][o], q[hit][o]      # последним пишется ближний
                top = np.full(len(pix), True); u, back = np.unique(pix[::-1], return_index=True); top[:] = False; top[len(pix) - 1 - back] = True
                k, pix, far, pp, qq = k[top], pix[top], far[top], pp[top], qq[top]
                win = (far > best[pix]) | ((far == best[pix]) & (k < who[pix]))
                pix = pix[win]; best[pix] = far[win]; who[pix] = k[win]; wp[pix] = pp[win]; wq[pix] = qq[win]
    on = np.nonzero(who >= 0)[0]
    if len(last) > 3: last.clear()
    last[key] = on, tri[who[on]], np.stack([wp[on], wq[on], 1 - wp[on] - wq[on]], 1)
    return last[key]


def shoot(v, col, f, rows, cols):
    w, h = cols * R.PAD, rows * R.PAD
    on, t, k = hits(v, f, rows, cols)
    px = np.zeros((h * w, 4), np.float32)
    px[on, :3] = (np.asarray(col)[t] * k[..., None]).sum(1); px[on, 3] = 1
    px = px.reshape(h, w, 4); y0, x0 = (R.PAD - R.H) // 2, (R.PAD - R.W) // 2
    return [[px[r * R.PAD + y0:r * R.PAD + y0 + R.H, q * R.PAD + x0:q * R.PAD + x0 + R.W].copy() for q in range(cols)] for r in range(rows)]


R.shoot = shoot
R.save = lambda px, path: Image.fromarray((np.clip(px, 0, 1) * 255 + .5).astype(np.uint8)).save(path)
R.load = lambda path, w, h: np.asarray(Image.open(path).convert("RGBA"), np.float32) / 255
if hero:
    for name in R.names: R.film(name)
