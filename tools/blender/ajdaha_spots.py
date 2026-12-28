# Где на картинке загривок и пасть змея в каждом кадре: python3 tools/blender/ajdaha_spots.py > ajdaha_spots.gd
import sys, os
here = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, here)
sys.argv = ["x", "--", "/tmp"]
import soft, render as R, mobs, body
from math import radians
make, zoom, W, H, ground, dirs, anims = mobs.MOBS["ajdaha"]; R.setup(W, H, ground)
print("extends RefCounted\n# Точки на картинке змея в каждом кадре: загривок x, y и пасть x, y. Пишет tools/blender/ajdaha_spots.py, руками не править.\nconst AT := {")
for anim, n in anims.items():
    row = {d: [] for d in dirs}
    for q in range(n):
        m = make(anim, q / max(1, n - 1), q, n)
        for d in dirs:
            T = body.rz(radians(R.DIRS.get(d, d))); row[d].append([round(float(x), 1) for p in (m.nape, m.mouth) for x in R.spot((p * zoom) @ T.T)])
    print('\t"%s": {%s},' % (anim, ", ".join('"%s": %s' % (d, row[d]) for d in dirs)))
print("}")
