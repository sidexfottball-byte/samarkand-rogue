# blender -b --factory-startup --python render_mobs.py -- <папка> <вид> [движение…]
# Чудища по одному движению на полосу: строки — стороны, столбцы — кадры. Свет, ступени и контур те же, что у людей.
import sys, os
at = sys.argv.index("--"); folder, kind, only = sys.argv[at + 1], sys.argv[at + 2], sys.argv[at + 3:]
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.argv = sys.argv[:at + 1] + [folder]                              # render.py готовит сцену, но сам ничего не снимает
import json
import numpy as np, render as R, mobs, body
from math import radians
make, zoom, W, H, ground, dirs, anims = mobs.MOBS[kind]
R.setup(W, H, ground)
os.makedirs(os.path.join(folder, kind), exist_ok=True)
TOP = 72, 56                                                          # верхушка поверх седока: кусок вокруг места, где он стоит

def tilt(v, n, a, z0=26.0):
    """крен вбок по экрану: ноги на месте, корпус валится"""
    k = np.clip(v[:, 2:3] / z0, 0, 1); R = body.ry(a); c = body.v3(0, 0, z0 * .5); return v * (1 - k) + ((v - c) @ R.T + c) * k, n @ R.T

def topping(m, T, seat):
    """зубцы и рукоять, что ближе к нам, чем вор"""
    v, n, c, ids, f, k = [], [], [], [], [], 0
    for q in m.rim:
        p = m.v[q] * zoom @ T.T
        if p[:, 1].mean() < seat[1] - .5: v.append(p); n.append(m.n[q] @ T.T); c.append(m.c[q]); ids.append(m.i[q]); f.append(m.f[q] - m.f[q].min() + k); k += len(p)
    return [np.concatenate(x) for x in (v, n, c, ids, f)] if v else None
for anim in only or anims:
    n = anims[anim]; rows = dirs if anim not in mobs.ONE else [mobs.ONE[anim]]; box = [[], [], [], [], []]; k = 0
    seats = {}; tops = [[], [], [], [], []]; kt = 0
    for q in range(n):
        m = make(anim, q / max(1, n - 1), q, n); v, nn, c, ids, f = m.done(); v = v * zoom; ride = getattr(m, "seat", None) is not None and (anim == "buck" or anim[0] == "r" and anim != "rise")
        for r, d in enumerate(rows):
            T = body.rz(radians(R.DIRS.get(d, d))); v2, n2 = v @ T.T, nn @ T.T
            if ride:
                s2 = (m.seat * zoom) @ T.T; t = topping(m, T, s2)
                if m.sway: s2 = tilt(s2[None], s2[None], m.sway)[0][0]; v2, n2 = tilt(v2, n2, m.sway)
                x, y = R.spot(s2); seats.setdefault(d, []).append([round(float(x), 1), round(float(y), 1)])
                if t:
                    tv, tn, tc, ti, tf = t
                    if m.sway: tv, tn = tilt(tv, tn, m.sway)
                    for b, x in zip(tops, (tv + body.v3(q * R.PAD, 0, 0) - R.UP * r * R.PAD, tc, np.stack([(tn @ R.LIGHT) * .5 + .5, ti / 16.0, (tv @ R.VIEW) / R.DEEP + .5], 1), tf + kt, np.stack([tn[:, 0] * .5 + .5, (tn @ R.UP) * .5 + .5, ti * 0.0], 1))): b.append(x)
                    kt += len(tv)
            for b, x in zip(box, (v2 + body.v3(q * R.PAD, 0, 0) - R.UP * r * R.PAD, c, np.stack([(n2 @ R.LIGHT) * .5 + .5, ids / 16.0, (v2 @ R.VIEW) / R.DEEP + .5], 1), f + k, np.stack([n2[:, 0] * .5 + .5, (n2 @ R.UP) * .5 + .5, ids * 0.0], 1))): b.append(x)
            k += len(v)
    if seats:
        v, c, data, f, turn = (np.concatenate(x) for x in tops); A, B, C = (R.shoot(v, x, f, len(rows), n) for x in (np.clip(c, 0, 1), data, turn)); out = [[], []]
        for r, d in enumerate(rows):
            line = [[], []]
            for q in range(n):
                x, y = (int(round(i)) for i in seats[d][q]); both = R.picture(A[r][q], B[r][q], None, None, C[r][q])
                for i in (0, 1): big = np.zeros((H + 2 * TOP[1], W + 2 * TOP[0], 4)); big[TOP[1]:TOP[1] + H, TOP[0]:TOP[0] + W] = both[i]; line[i].append(big[y + TOP[1] - TOP[1] // 2:y + TOP[1] + TOP[1] // 2, x + TOP[0] - TOP[0] // 2:x + TOP[0] + TOP[0] // 2])
            for i in (0, 1): out[i].append(np.hstack(line[i]))
        os.makedirs(os.path.join(folder, kind + "_top"), exist_ok=True); R.save(np.round(np.vstack(out[0]) * 20) / 20, os.path.join(folder, kind + "_top", anim + ".png")); R.save(np.vstack(out[1]), os.path.join(folder, kind + "_top", anim + "_n.png"))
        json.dump(seats, open(os.path.join(folder, kind + "_top", anim + ".json"), "w"))
    v, c, data, f, turn = (np.concatenate(x) for x in box)
    A, B = R.shoot(v, np.clip(c, 0, 1), f, len(rows), n), R.shoot(v, data, f, len(rows), n); C = R.shoot(v, turn, f, len(rows), n)
    # на узких гранях цвет вершин изредка улетает за края: такую точку берём у соседа
    known = np.unique(np.round(np.clip(c, 0, 1), 2), axis=0)
    for row in A:
        for cell in row:
            for y, x in np.argwhere(cell[..., 3] > .5):
                if np.linalg.norm(known - cell[y, x, :3], axis=1).min() > .16:
                    near = [cell[y + j, x + i, :3] for j, i in ((0, 1), (0, -1), (1, 0), (-1, 0)) if 0 <= y + j < H and 0 <= x + i < W and cell[y + j, x + i, 3] > .5]
                    near = [q for q in near if np.linalg.norm(known - q, axis=1).min() <= .16]
                    if near: cell[y, x, :3] = near[0]
    both = [[R.picture(A[r][q], B[r][q], None, None, C[r][q]) for q in range(n)] for r in range(len(rows))]
    px, nm = (np.vstack([np.hstack([x[i] for x in row]) for row in both]) for i in (0, 1)); R.save(nm, os.path.join(folder, kind, anim + "_n.png"))
    R.save(np.round(px * 20) / 20, os.path.join(folder, kind, anim + ".png")); print("DONE", kind, anim, flush=True)
