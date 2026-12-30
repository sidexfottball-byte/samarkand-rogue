# Заслонка на арыке (kishlak.gd): две стойки с перекладиной-доской; шесть высот под шесть кадров подъёма (moves.sluice).
# python3 tools/blender/sluice.py [--look <папка>]      без Blender; пишет art/kishlak/gate.png (кадры в ряд)
# --look: вместо этого крупный лист с вором за заслонкой, для глаз
import sys, os
look = sys.argv[sys.argv.index("--look") + 1] if "--look" in sys.argv else ""
sys.argv = sys.argv[:1] + ["--soft", "--", "/tmp"]
import soft as S
import numpy as np
from PIL import Image
R, moves, body = S.R, S.R.moves, S.R.body
from body import Mesh, rgb, v3, rz

CW, CH = 62, 60                      # как кадр вора: низ кадра и подошва вора совпадают
R.setup(CW, CH, 5.0)
WOOD, WOOD2, WOOD3 = map(rgb, ("a8703e", "7a4a2a", "c99058"))
IRON, IRON2 = map(rgb, ("4a4652", "8a8694"))
STONE, STONE2 = map(rgb, ("b8a488", "8c7a64"))
F = lambda x, f, z: v3(-x, -f, z)    # вправо от вора, вперёд (к нам), вверх
AT = moves.GRIP_F + 1.6              # плоскость доски: чуть ближе к нам, чем ладони


def gate(k):
    m = Mesh()
    h = moves.GRIP[k]
    low = max(0.0, h - 15.0)                       # доска: низ поднимается, под ней уходит вода
    for j in range(4):                             # доска из четырёх планок
        x0 = -9.6 + j * 4.8
        for z0, z1 in ((low, h - 1.9),):
            m.tube([F(x0 + 2.4, AT, z0), F(x0 + 2.4, AT, z1)], [2.3, 2.3], WOOD if j % 2 else WOOD3, 1, side=v3(1, 0, 0), flat=.42, n=10)
    for z in (low + 2.2, h - 4.4):                 # железные полосы
        if z > .8:
            m.tube([F(-9.8, AT + 1.1, z), F(9.8, AT + 1.1, z)], [.8, .8], IRON, 4, n=8)
            for x in (-7.2, -2.4, 2.4, 7.2):
                m.ball(F(x, AT + 1.9, z), (.55, .55, .55), IRON2, 4, n=6)
    m.tube([F(-8.6, moves.GRIP_F, h), F(8.6, moves.GRIP_F, h)], [1.05, 1.05], WOOD2, 1, n=10)      # перекладина в ладонях
    for x in (-7.8, 7.8):
        m.tube([F(x, moves.GRIP_F, h), F(x, AT, h - 2.2)], [.8, .8], IRON, 4, n=6)
    for x in (-11.6, 11.6):                        # стойки с железными скобами, на каменных пятках
        m.tube([F(x, AT, 0.0), F(x, AT, 22.0)], [1.9, 1.8], WOOD2, 1, n=10)
        m.ball(F(x, AT, 22.6), (2.2, 2.2, 1.5), WOOD, 1, n=8)
        for z in (7.0, 16.0):
            m.tube([F(x, AT, z), F(x, AT, z + 1.4)], [2.25, 2.25], IRON, 4, n=10)
        m.ball(F(x, AT + .4, 1.0), (3.0, 2.8, 2.0), STONE, 1, n=10)
        m.ball(F(x + (1.6 if x > 0 else -1.6), AT - 1.2, .6), (2.0, 1.9, 1.3), STONE2, 1, n=8)
    return m.done()


def shots(mesh, depth=False):
    v, n, c, ids, f = mesh
    a = R.shoot(v, np.clip(c, 0, 1), f, 1, 1)[0][0]
    b = R.shoot(v, np.stack([(n @ R.LIGHT) * .5 + .5, ids / 16.0, (v @ R.VIEW) / R.DEEP + .5], 1), f, 1, 1)[0][0]
    S.last.clear()
    px = R.picture(a, b, None, None)
    return (px, np.where(b[..., 3] > .5, (b[..., 2] - .5) * R.DEEP, -999.0)) if depth else px


def held(k):
    """заслонка в руках: там, где вор ближе к нам (ладони на перекладине), доски и перекладины не видно"""
    art, z = shots(gate(k), True)
    man = shots(R.sculpt(moves.pose("sluice", k))[0], True)[1]
    g = z.copy()
    for ax, s in ((0, 1), (0, -1), (1, 1), (1, -1)):
        g = np.maximum(g, np.roll(z, s, ax))
    art = art.copy(); art[man > g + .15] = 0
    return art


def save(path, px):
    Image.fromarray((np.clip(px, 0, 1) * 255 + .5).astype(np.uint8)).save(path)


if __name__ == "__main__":
    root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../..")
    if look:
        os.makedirs(look, exist_ok=True)
        strip = Image.open(os.path.join(look, "sluice.png")).convert("RGBA")      # снятый soft.py вор: с лицом, как в игре
        cols = []
        for k in range(6):
            can = np.zeros((CH, CW, 4)); can[..., :3] = rgb("c8a878"); can[..., 3] = 1
            man = np.asarray(strip.crop((k * CW, 0, (k + 1) * CW, CH)), float) / 255
            for px in (man, held(k)):
                on = px[..., 3] > .5; can[on] = px[on]
            cols.append(can)
        im = Image.fromarray((np.clip(np.hstack(cols), 0, 1) * 255).astype(np.uint8)).convert("RGB")
        im.resize((im.width * 6, im.height * 6), 0).save(os.path.join(look, "gate_look.png")); print("look")
    else:
        out = os.path.join(root, "art/kishlak"); os.makedirs(out, exist_ok=True)
        save(os.path.join(out, "gate.png"), np.hstack([shots(gate(k)) for k in range(6)])); print("gate")
        save(os.path.join(out, "held.png"), np.hstack([held(k) for k in range(6)])); print("held")
