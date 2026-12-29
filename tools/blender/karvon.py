# Тюк со специями в руках вора (karvon.gd): отдельный слой, поэтому наряды и одежда вора свои, а тюк один.
# python3 tools/blender/karvon.py [--look <папка>]      без Blender; пишет art/karvon/<движение>.png (строки: 5 сторон) и stand.png
# --look: вместо этого крупный лист с вором и тюком, для глаз
import sys, os
look = sys.argv[sys.argv.index("--look") + 1] if "--look" in sys.argv else ""
sys.argv = sys.argv[:1] + ["--soft", "--", "/tmp"]
import soft as S
import numpy as np
from math import sin, cos, radians, pi
from PIL import Image
R, moves, body = S.R, S.R.moves, S.R.body
from body import Mesh, rgb, v3, rz

CW, CH = 62, 72                                       # шире вора не нужно, выше: тюк над плечом
R.setup(CW, CH, 5.0)                                  # подошва на той же высоте от низа, что и у вора
DIRS = [0, 45, 90, 135, 180]                          # down, se, right, ne, up — как строки вора
CLOTH, DARK, ROPE, GOLD = map(rgb, ("e08a2a", "a85a1c", "d8c08a", "f6c84a"))
SPICE, SPICE2 = map(rgb, ("c8341c", "f2b22a"))
WOOD, WOOD2 = map(rgb, ("9a6238", "6e4226"))
F = lambda x, f, z: v3(-x, -f, z)                     # вправо от вора, вперёд, вверх


def pack(m, at, yaw, torn=True):
    """тюк: пухлый куль, две верёвки, кайма, в порванном углу сыплется красное"""
    T = rz(yaw)
    P = lambda x, y, z: at + T @ v3(x, y, z)
    L, r = 8.8, 5.8
    m.tube([P(x, 0, 0) for x in (-L, -L * .86, -L * .45, L * .45, L * .86, L)], [r * .42, r * .82, r, r, r * .82, r * .42], np.array([DARK, CLOTH, CLOTH, CLOTH, CLOTH, DARK]), 1, side=T @ v3(0, 1, 0), flat=1.06, n=16)
    for x in (-L * .46, L * .46):
        m.tube([P(x, (r + .35) * cos(u), (r + .35) * sin(u)) for u in np.linspace(0, 2 * pi, 17)], [.55] * 17, ROPE, 4, cap=False, n=6)
    for k in range(5):
        m.ball(P(-L * .3 + k * L * .15, -r - .15, .2), (.55, .55, .75), GOLD, 4, n=6)
    if torn:
        for dx, dz, c, s in ((L * .93, -1.6, SPICE, 1.5), (L * .99, -.2, SPICE2, 1.1), (L * .84, -3.0, SPICE, 1.2), (L * 1.02, -2.6, SPICE, .8)):
            m.ball(P(dx, -r * .25, dz), (s, s, s), c, 5, n=7)


def carried(move, f):
    """где тюк в этом кадре: (точка, поворот)"""
    if move == "hoist":
        (x, fwd, h), k = moves.HOIST_KEYS[f]
    else:
        (x, fwd, h), k = moves.SHOULDER[0:3], 1.0
        h += -.5 * abs(sin(2 * pi * f / 12)) if move == "porter" else -.25 * f
    return F(x, fwd, h), radians(90) * k          # лежит поперёк перед вором, на плече вдоль


def shots(mesh, q):
    v, n, c, ids, f = mesh; v, n = v @ q.T, n @ q.T
    a = R.shoot(v, np.clip(c, 0, 1), f, 1, 1)[0][0]
    b = R.shoot(v, np.stack([(n @ R.LIGHT) * .5 + .5, ids / 16.0, (v @ R.VIEW) / R.DEEP + .5], 1), f, 1, 1)[0][0]
    S.last.clear()
    return a, b

def depth(b): return np.where(b[..., 3] > .5, (b[..., 2] - .5) * R.DEEP, -999.0)

def bale_of(move, f):
    m = Mesh(); at, yaw = carried(move, f); pack(m, at, yaw); return m.done()

def layer(move, f, yaw):
    q = rz(radians(yaw))
    man = R.sculpt(moves.pose(move, f))[0]
    a, b = shots(bale_of(move, f), q); art = R.picture(a, b, None, None)
    z = depth(b); g = z.copy()
    for ax, s in ((0, 1), (0, -1), (1, 1), (1, -1)): g = np.maximum(g, np.roll(z, s, ax))
    hide = depth(shots(man, q)[1]) > g + .15
    art = art.copy(); art[hide] = 0
    return art

def stand(full):
    """низкая подставка в чужом дворе, на ней тюк: товар не на земле"""
    m = Mesh()
    for x in (-8.4, 8.4):
        for y in (-3.4, 3.4):
            m.tube([v3(x, y, 0), v3(x * .92, y * .92, 13.0)], [1.1, .9], WOOD2, 1, n=8)
    m.tube([v3(-10.4, 0, 14.2), v3(10.4, 0, 14.2)], [4.8, 4.8], WOOD, 1, side=v3(0, 1, 0), flat=.28, n=14)
    if full:
        pack(m, v3(0, 0, moves.HOIST_KEYS[0][0][2]), 0.0)
    a, b = shots(m.done(), rz(0)); return R.picture(a, b, None, None)

def save(path, px):
    Image.fromarray((np.clip(px, 0, 1) * 255 + .5).astype(np.uint8)).save(path)

if __name__ == "__main__":
    root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../..")
    if look:
        os.makedirs(look, exist_ok=True)
        for move in ("porter", "porterstand", "hoist"):
            rows = []
            for yaw in DIRS:
                cols = []
                for f in range(moves.FRAMES[move]):
                    can = np.zeros((CH, CW, 4)); can[..., :3] = rgb("7a5a40"); can[..., 3] = 1
                    q = rz(radians(yaw)); R.setup(CW, CH, 5.0)
                    a, b = shots(R.sculpt(moves.pose(move, f))[0], q); man = R.picture(a, b, None, None)
                    for px in (man, layer(move, f, yaw)):
                        on = px[..., 3] > .5; can[on] = px[on]
                    cols.append(can)
                rows.append(np.hstack(cols))
            im = Image.fromarray((np.clip(np.vstack(rows), 0, 1) * 255).astype(np.uint8)).convert("RGB")
            im.resize((im.width * 5, im.height * 5), 0).save(os.path.join(look, move + ".png")); print(move, flush=True)
    else:
        out = os.path.join(root, "art/karvon"); os.makedirs(out, exist_ok=True)
        for move in ("porter", "porterstand", "hoist"):
            sheet = np.vstack([np.hstack([layer(move, f, yaw) for f in range(moves.FRAMES[move])]) for yaw in DIRS])
            save(os.path.join(out, move + ".png"), sheet); print(move, sheet.shape, flush=True)
        save(os.path.join(out, "stand.png"), np.hstack([stand(True), stand(False)])); print("stand")
