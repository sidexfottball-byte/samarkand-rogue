# blender -b --factory-startup --python render_mobs.py -- <папка> <вид> [движение…]
# Чудища по одному движению на полосу: строки — стороны, столбцы — кадры. Свет, ступени и контур те же, что у людей.
import sys, os
at = sys.argv.index("--"); folder, kind, only = sys.argv[at + 1], sys.argv[at + 2], sys.argv[at + 3:]
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.argv = sys.argv[:at + 1] + [folder]                              # render.py готовит сцену, но сам ничего не снимает
import numpy as np, render as R, mobs, body
from math import radians
make, zoom, W, H, ground, dirs, anims = mobs.MOBS[kind]
R.setup(W, H, ground)
os.makedirs(os.path.join(folder, kind), exist_ok=True)
for anim in only or anims:
    n = anims[anim]; rows = dirs if anim not in mobs.ONE else [mobs.ONE[anim]]; box = [[], [], [], [], []]; k = 0
    for q in range(n):
        v, nn, c, ids, f = make(anim, q / max(1, n - 1), q, n).done(); v = v * zoom
        for r, d in enumerate(rows):
            T = body.rz(radians(R.DIRS.get(d, d))); v2, n2 = v @ T.T, nn @ T.T
            for b, x in zip(box, (v2 + body.v3(q * R.PAD, 0, 0) - R.UP * r * R.PAD, c, np.stack([(n2 @ R.LIGHT) * .5 + .5, ids / 16.0, (v2 @ R.VIEW) / R.DEEP + .5], 1), f + k, np.stack([n2[:, 0] * .5 + .5, (n2 @ R.UP) * .5 + .5, ids * 0.0], 1))): b.append(x)
            k += len(v)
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
