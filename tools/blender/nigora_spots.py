# Где на картинке Нигоры хвост, лопатка у крыла, сердце и кисти: python3 tools/blender/nigora_spots.py > nigora_spots.gd
import sys, os
here = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, here)
sys.argv = ["x", "--", "/tmp"]
import soft, render as R, mobs, body
from math import radians
make, zoom, W, H, ground, dirs, anims = mobs.MOBS["demon"]; R.setup(W, H, ground)
print("extends RefCounted\n# Точки на картинке Нигоры в каждом кадре, парами x, y: кончик хвоста, его начало, лопатка у крыла, сердце, правая кисть, левая. Пишет tools/blender/nigora_spots.py, руками не править.\nconst AT := {")
for anim, n in anims.items():
    if anim.split("_")[0] not in ("tow", "buck", "hug", "pull", "fly", "idle"): continue
    row = {d: [] for d in dirs}
    for q in range(n):
        m = make(anim, q / max(1, n - 1), q, n)
        for d in dirs:
            T = body.rz(radians(R.DIRS.get(d, d)))
            row[d].append([round(float(x), 1) for p in (m.tip, m.back, m.root, m.heart, m.hr, m.hl) for x in R.spot((p * zoom) @ T.T)])
    print('\t"%s": {%s},' % (anim, ", ".join('"%s": %s' % (d, row[d]) for d in dirs)))
print("}")
