# Где на картинке рыцаря кисть с цепью или клинком, щель шлема и плечи: python3 tools/blender/knight_spots.py > knight_spots.gd
import sys, os
here = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, here)
sys.argv = ["x", "--", "/tmp"]
import soft, render as R, mobs, body
from math import radians
make, zoom, W, H, ground, dirs, anims = mobs.MOBS["knight"]; R.setup(W, H, ground)
print("extends RefCounted\n# Точки на картинке рыцаря в каждом кадре, парами x, y: кисть (у цепи) или рукоять, щель шлема, правое плечо, левое. Пишет tools/blender/knight_spots.py, руками не править.\nconst AT := {")
for anim, n in anims.items():
    base = anim.split("_")[0]
    if base not in ("throw", "tug", "chopr", "chopl", "jabr", "jabl", "buck"): continue
    row = {d: [] for d in dirs}
    for q in range(n):
        m = make(anim, q / max(1, n - 1), q, n)
        hand = m.tip if base[:4] in ("chop", "jabr", "jabl") else m.grip
        for d in dirs:
            T = body.rz(radians(R.DIRS.get(d, d)))
            row[d].append([round(float(x), 1) for p in (hand, m.eyes, m.sh[1], m.sh[-1]) for x in R.spot((p * zoom) @ T.T)])
    print('\t"%s": {%s},' % (anim, ", ".join('"%s": %s' % (d, row[d]) for d in dirs)))
print("}")
