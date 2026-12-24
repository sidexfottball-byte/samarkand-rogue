# Где левая ладонь вора в каждом кадре и какая рука перед телом: для оружия в обеих руках (combos.gd). Снимать ничего не надо, только позы.
# python3 tools/blender/palms.py [движение…]      без имён пересчитает все, что есть в art/hero/grips.gd
import os, re, sys
here = os.path.dirname(os.path.abspath(__file__)); names = sys.argv[1:]; sys.argv = sys.argv[:1] + ["--soft", "--", "/tmp"]
import soft as S
import numpy as np
from math import radians
R, moves, body = S.R, S.R.moves, S.R.body
hero = os.path.join(here, "../../art/hero"); out = os.path.join(hero, "palms.gd")
known = [n for n in re.findall(r'\t"(\w+)": \{', open(os.path.join(hero, "grips.gd")).read()) if n in moves.FRAMES]
table = dict(re.findall(r'\t"(\w+)": PackedByteArray\(\[([\d,]*)\]\)', open(out).read())) if names and os.path.exists(out) else {}
for name in names or known:
    row = {d: [] for d in R.DIRS}
    for fr in range(moves.FRAMES[name]):
        plain = R.sculpt(moves.pose(name, fr)); swap = R.mirror(*R.sculpt(moves.pose(R.OTHER.get(name, name), fr)))
        for d, yaw in R.DIRS.items():
            mesh, grip, face = swap if d in ("down", "se") else plain
            q = R.turning(name, fr, d, yaw); left = q @ face["tip"][0]; right = q @ grip
            chest = (q @ np.append(mesh[0][np.isin(mesh[3], (body.TORSO,))].mean(0)[:2], 0))[1]      # глубина груди
            x, y = np.floor(R.spot(left)).astype(int)
            row[d] += [min(61, max(0, x)), min(59, max(0, y)), int(left[1] < chest + .6) + 2 * int(right[1] < chest + .6)]
    table[name] = ",".join(str(v) for d in R.DIRS for v in row[d])
with open(out, "w") as f:
    f.write("extends RefCounted\n# Левая ладонь вора: пять сторон подряд, x, y и что ближе к нам, чем грудь (1 — левая, 2 — правая). Пишет tools/blender/palms.py, руками не править.\nstatic var LEFT := {\n")
    for n in sorted(table): f.write('\t"%s": PackedByteArray([%s]),\n' % (n, table[n]))
    f.write("}\n")
print("ладони:", len(table))
