# Молот и клещи в руках вора для ковки (kuznya.gd): отдельный слой, поэтому наряды и одежда вора свои, а инструмент один.
# python3 tools/blender/forge.py [--look <папка>]      без Blender; пишет art/kuznya/<движение>.png (кадры в ряд, смотрит вправо)
# --look: вместо этого крупный лист с вором, инструментом, наковальней и железом, для глаз
import sys, os
look = sys.argv[sys.argv.index("--look") + 1] if "--look" in sys.argv else ""
sys.argv = sys.argv[:1] + ["--soft", "--", "/tmp"]
import soft as S
import numpy as np
from math import sin, cos, radians
from PIL import Image
R, moves, body = S.R, S.R.moves, S.R.body
from body import Mesh, rgb, v3, unit

CW, CH = 96, 80                                       # клетка с запасом: замах выше головы
R.setup(CW, CH, 5.0)                                  # подошва на той же высоте от низа, что и у вора
WOOD, KNOB, STEEL, FACE_, IRON = map(rgb, ("a8683a", "7a4a34", "8a93aa", "d6dce8", "3f4356"))
F = lambda x, f, z: v3(-x, -f, z)                     # вправо от вора, вперёд, вверх


def tube(m, pts, r, col, part=1, n=8): m.tube([np.asarray(p, float) for p in pts], [r] * len(pts) if np.ndim(r) == 0 else r, col, part, n=n)

def head_at(hand, ang):
    """середина бойка и куда смотрит его рабочий торец"""
    d = F(0, cos(radians(ang)), sin(radians(ang)))
    return hand + d * 10.6, F(0, sin(radians(ang)), -cos(radians(ang)))

def hammer(m, hand, ang):
    d = F(0, cos(radians(ang)), sin(radians(ang)))
    tube(m, [hand - d * 3.2, hand, hand + d * 9.4], [1.2, .9, .9], np.array([KNOB, WOOD, WOOD]), 12)
    c, face = head_at(hand, ang); turn = body.rx(np.pi - radians(ang))
    m.tube([c - face * 3.0, c + face * 2.8], [2.0, 2.0], STEEL, 4, n=10, cap=False)
    m.ball(c - face * 3.0, (2.0, 2.0, .6), IRON, 4, turn, n=8); m.ball(c + face * 2.9, (2.15, 2.15, .7), FACE_, 4, turn, n=8)
    m.tube([c - face * .7, c + face * .7], [2.15, 2.15], IRON, 4, n=10, cap=False)      # обух: тёмный пояс у ручки

def tongs(m, hand, jaw):
    d = unit(jaw - hand); n = unit(np.cross(d, F(1, 0, 0))); pivot = hand + (jaw - hand) * .66
    for s in (-1, 1):
        tube(m, [hand - d * 1.6 + n * 1.5 * s, pivot - n * .25 * s, jaw - n * 1.0 * s], .65, IRON, 1, 6)
    m.ball(pivot, (1.0, 1.0, 1.0), STEEL, 5, n=8)

def jaw_of(move, f, r):
    """где кончик клещей: на наковальне и над бадьёй — в мире, на ходу — перед ладонью"""
    if move == "forge": return F(-3.0, 17.0, 16.0)
    if move == "tongs": return F(1.0, *moves.TONGS_KEYS[f][1])
    return r + F(-1.0, 8.6, -2.6)

def tool(move, f):
    p = moves.pose(move, f); mesh, r, face = R.sculpt(p); l = face["tip"][0]; m = Mesh()
    if move == "forge":
        tongs(m, l, jaw_of(move, f, r))
        hammer(m, r, moves.FORGE_KEYS[f][5])
    else:
        tongs(m, r, jaw_of(move, f, r))
    return mesh, m.done()

q = R.rz(radians(90))                                 # боком, лицом вправо

def shots(mesh):
    v, n, c, ids, f = mesh; v, n = v @ q.T, n @ q.T
    a = R.shoot(v, np.clip(c, 0, 1), f, 1, 1)[0][0]
    b = R.shoot(v, np.stack([(n @ R.LIGHT) * .5 + .5, ids / 16.0, (v @ R.VIEW) / R.DEEP + .5], 1), f, 1, 1)[0][0]
    S.last.clear()
    return a, b

def depth(b): return np.where(b[..., 3] > .5, (b[..., 2] - .5) * R.DEEP, -999.0)

def layer(move, f):
    man, t = tool(move, f); a, b = shots(t); art = R.picture(a, b, None, None)
    z = depth(b); g = z.copy()
    for ax, s in ((0, 1), (0, -1), (1, 1), (1, -1)): g = np.maximum(g, np.roll(z, s, ax))
    hide = depth(shots(man)[1]) > g + .15
    art = art.copy(); art[hide] = 0
    return art

def dot(x, f, z):
    """точка в мире → точка клетки (лицом вправо)"""
    p = F(x, f, z) @ q.T
    return [round(float(u), 1) for u in R.spot(p)]

if __name__ == "__main__":
    root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../..")
    if look:
        os.makedirs(look, exist_ok=True)
        anvil = np.asarray(Image.open(os.path.join(root, "art/props/anvil_forge.webp")).convert("RGBA"), np.float32) / 255
        anvil = anvil[:anvil.shape[0] // 2]; ah, aw = anvil.shape[:2]
        for move in ("forge", "tongs", "pump", "carry"):
            n = moves.FRAMES[move]; cols = []
            for f in range(n):
                can = np.zeros((CH, CW + 20, 4)); can[..., :3] = rgb("7a5a40"); can[..., 3] = 1
                def put(px, x0, y0):
                    h, w = px.shape[:2]; on = px[..., 3] > .5; can[y0:y0 + h, x0:x0 + w][on] = px[on]
                cx, by = CW // 2, CH                     # низ по центру, как в игре
                if move == "forge":                       # наковальня впереди на 23, её низ чуть выше ног
                    put(anvil, cx + 23 - 23, by - ah)
                mesh, grip, face = R.sculpt(moves.pose(move, f)); v, nn, c, ids, fc = mesh
                R.setup(CW, CH, 5.0); a, b = shots(mesh); man = R.picture(a, b, None, None)
                put(man, 0, 0)
                if move == "forge":
                    x0, y0 = dot(-3, 17, 16); x1, y1 = dot(-3, 29, 16)
                    can[int(y0) - 1:int(y0) + 1, int(x0):int(x1)] = (1, .55, .1, 1)
                if move != "pump": put(layer(move, f), 0, 0)
                cols.append(can)
            im = Image.fromarray((np.clip(np.hstack(cols), 0, 1) * 255).astype(np.uint8)).convert("RGB")
            im.resize((im.width * 6, im.height * 6), 0).save(os.path.join(look, move + ".png")); print(move, flush=True)
    else:
        out = os.path.join(root, "art/kuznya"); os.makedirs(out, exist_ok=True)
        for move in ("forge", "tongs", "carry"):
            strip = np.hstack([layer(move, f) for f in range(moves.FRAMES[move])])
            Image.fromarray((np.clip(strip, 0, 1) * 255 + .5).astype(np.uint8)).save(os.path.join(out, move + ".png")); print(move, strip.shape, flush=True)
