# Где пасть сторожевого зверя в каждом кадре движения «worry»: смещение от его ног в игре (пиксели экрана).
# python3 tools/blender/mouth.py  → печатает таблицу MOUTH для hound_fight.gd
import sys, os
here = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, here)
sys.argv = [sys.argv[0], "--", "/tmp/mouth"]
import soft                                                           # без Blender
import render as R, mobs, body
from math import radians
make, zoom, W, H, ground, dirs, anims = mobs.MOBS["hound"]
R.setup(W, H, ground)
n = anims["worry"]; rows = []
for d in dirs:
    T = body.rz(radians(R.DIRS.get(d, d))); line = []
    for q in range(n):
        m = make("worry", q / max(1, n - 1), q, n)
        x, y = R.spot((m.mouth * zoom) @ T.T)
        line.append("Vector2(%d, %d)" % (round((x - W / 2) * 1.5), round(4 - (H - ground + 4) * 1.5 + y * 1.5)))
    rows.append("\t[" + ", ".join(line) + "],      # " + d)
print("const MOUTH := [\n" + "\n".join(rows) + "\n]")
