# Где на картинке кисть с цепью у рыцаря: python3 tools/blender/knight_spots.py > knight_spots.gd
import sys, os
here = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, here)
sys.argv = ["x", "--", "/tmp"]
import soft, render as R, mobs, body
from math import radians
make, zoom, W, H, ground, dirs, anims = mobs.MOBS["knight"]; R.setup(W, H, ground)
print("extends RefCounted\n# Кисть с цепью на картинке рыцаря в каждом кадре: x, y. Пишет tools/blender/knight_spots.py, руками не править.\nconst AT := {")
for anim, n in anims.items():
    if anim not in ("throw", "tug", "tugcut"): continue
    row = {d: [] for d in dirs}
    for q in range(n):
        m = make(anim, q / max(1, n - 1), q, n)
        for d in dirs:
            T = body.rz(radians(R.DIRS.get(d, d))); row[d].append([round(float(x), 1) for p in (m.grip,) for x in R.spot((p * zoom) @ T.T)])
    print('\t"%s": {%s},' % (anim, ", ".join('"%s": %s' % (d, row[d]) for d in dirs)))
print("}")
