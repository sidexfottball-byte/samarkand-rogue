# Снять модель без Blender: та же ортогональная камера и те же точки, но треугольники красит numpy.
# Подключается первым: python3 tools/blender/arms.py --soft -- <папка> [оружие…]. Для мелких вещей хватает секунд.
import sys, os
from unittest.mock import MagicMock
sys.modules.setdefault("bpy", MagicMock())
import numpy as np
argv = sys.argv[:]; sys.argv = argv[:argv.index("--") + 2]      # render.py не должен принять имена оружия за движения вора
import render as R
sys.argv = argv
from PIL import Image


def shoot(v, col, f, rows, cols):
    w, h = cols * R.PAD, rows * R.PAD
    x = v[:, 0] - R.mid[0] + R.PAD / 2
    y = R.PAD / 2 - (v - R.mid) @ R.UP
    z = v @ R.VIEW
    px = np.zeros((h, w, 4), np.float32); deep = np.full((h, w), -1e9)
    tri = np.vstack([f[:, [0, 1, 2]], f[:, [0, 2, 3]]])
    for a, b, c in tri:
        ax, ay, bx, by, cx, cy = x[a], y[a], x[b], y[b], x[c], y[c]
        d = (by - cy) * (ax - cx) + (cx - bx) * (ay - cy)
        if abs(d) < 1e-9: continue
        x0, x1 = max(0, int(np.floor(min(ax, bx, cx)))), min(w, int(np.ceil(max(ax, bx, cx))) + 1)
        y0, y1 = max(0, int(np.floor(min(ay, by, cy)))), min(h, int(np.ceil(max(ay, by, cy))) + 1)
        if x0 >= x1 or y0 >= y1: continue
        gx, gy = np.meshgrid(np.arange(x0, x1) + .5, np.arange(y0, y1) + .5)
        p = ((by - cy) * (gx - cx) + (cx - bx) * (gy - cy)) / d; q = ((cy - ay) * (gx - cx) + (ax - cx) * (gy - cy)) / d; s = 1 - p - q
        far = p * z[a] + q * z[b] + s * z[c]
        hit = (p >= -1e-6) & (q >= -1e-6) & (s >= -1e-6) & (far > deep[y0:y1, x0:x1])
        if not hit.any(): continue
        deep[y0:y1, x0:x1][hit] = far[hit]
        px[y0:y1, x0:x1][hit, :3] = p[hit, None] * col[a] + q[hit, None] * col[b] + s[hit, None] * col[c]; px[y0:y1, x0:x1][hit, 3] = 1
    y0, x0 = (R.PAD - R.H) // 2, (R.PAD - R.W) // 2
    return [[px[r * R.PAD + y0:r * R.PAD + y0 + R.H, q * R.PAD + x0:q * R.PAD + x0 + R.W].copy() for q in range(cols)] for r in range(rows)]


R.shoot = shoot
R.save = lambda px, path: Image.fromarray((np.clip(px, 0, 1) * 255 + .5).astype(np.uint8)).save(path)
