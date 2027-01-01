# blender -b --factory-startup --python k_render.py -- <папка> z24_h …   /   <папка> --who=guard z24_e …
# захваты: обе ладони тянутся в общую точку, стоящие стопы не скользят
import sys, os, runpy, math
TOOLS = r"D:\GodotProjects\SamarkandRogue\tools\blender"
sys.path.insert(0, TOOLS); sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
import moves, body, k_data as K


def hands(p, n, who, i, x, y, b, z):
    """пока идёт хват, обе ладони смотрят в одну точку между бойцами"""
    t = i - K.TAIL
    release = K.TAKES[n][5]
    contact = K.ease((t + 13) / 9.0) * (1 - K.ease((t - release + 6) / 9.0))
    if who == "e": contact *= 1 - K.ease((t - 15) / 9.0)
    if contact <= 0 or abs(p["flip"]) > .05 or abs(p["twist"]) > 1.3: return
    pel, _, rc, _ = body.skeleton(p)
    reach = (b - x) * .5
    up = 25 - 3 * K.ease((t - 11) / 13.0) + min(z, 16) * .6
    for side, sign in (("hand_r", 1), ("hand_l", -1)):
        old = body.v3(*p[side])
        v = rc.T @ (body.v3(-sign * 5.7, -reach, up - (y if who == "h" else z) + (0 if sign == 1 else -3)) - pel)
        want = body.v3(-v[0], -v[1], v[2] - 10)
        w = contact * (1.0 if sign == 1 else .74)
        p[side] = tuple(old * (1 - w) + want * w)


def feet(p, n, who, i, x, y, b):
    """шаг к захвату и опорные стопы: стоят на месте, пока тело движется"""
    t = i - K.TAIL
    step = lambda u: math.sin(math.pi * max(0.0, min(1.0, u)))
    if t < 0:
        k = t + 32
        if who == "h":
            p["foot_r"] = (4, 7 + 21 * K.ease((k - 6) / 13.0) - x - 20, 4 * step((k - 6) / 13.0), 0)
            p["foot_l"] = (-4, -7 - 20 - x + 20 * K.ease((k - 16) / 15.0), 4 * step((k - 16) / 15.0), 0)
        else:
            p["foot_r"] = (4, 7 + b - 38 + 10 * K.ease((k - 7) / 15.0), 3 * step((k - 7) / 15.0), 0)
            p["foot_l"] = (-4, -7 + b - 38 + 10 * K.ease((k - 17) / 13.0), 2 * step((k - 17) / 13.0), 0)
    elif who == "h" and abs(p["flip"]) < .01 and y < .1 and t < 39:
        for side, sign, base in (("foot_r", 1, 8), ("foot_l", -1, -8)):
            _, f, h, a = p[side]
            turning = n == 24
            w = (1 - K.ease(h / 4.0)) * (1 - K.ease((t - (4 if turning else 24)) / (8.0 if turning else 15.0)))
            p[side] = (4 * sign, f + (base - x - f) * w, h, a)


def walk(p, n, i):
    """второй стражник идёт: опорная стопа уходит назад, переносимая приподнята"""
    if i - K.TAIL >= K.F[n][4]: return
    a = (i % 28) / 28.0 * 2 * math.pi
    p["foot_r"] = (4, 2 + 6 * math.cos(a), 4 * max(0.0, -math.sin(a)), 0)
    p["foot_l"] = (-4, -2 - 6 * math.cos(a), 4 * max(0.0, math.sin(a)), 0)


def pose(cid, who, i):
    n = K.BY[cid]["num"]
    lean, twist, pz, gf, gu, rf, ru, lf, lu, blade, fall, lx, ly, lz = K.vals(cid, who, i)
    p = moves.base()
    move = abs(K.vals(cid, who, min(K.length(cid), i + 4))[0] - lean)
    p.update(lean=lean, twist=twist, hips=twist * .31, pz=pz, hand_r=(7.0, gf, gu), hand_l=(-7.0, ly, lz), foot_r=(4.0, rf, ru, -.05 * ru),
             foot_l=(-4.0, lf, lu, .55 if lf < -6 else 0.0), fall=max(0.0, fall), nod=.05 + .18 * lean, flow=.55, drift=.62, sway=.32 + min(1.0, move * 4), wave=i * math.pi / 20)
    turn = math.remainder(K.flip(cid, who, i), 2 * math.pi)
    if abs(turn) > .02: p.update(flip=turn, axis=22.0, slide=(12.0 if who == "e" else 3.0) * math.sin(turn))       # сдвиг, чтобы голова не срезалась краем; показ его вернёт
    x, y, b, z = K.place(n, i)
    if who == "f":
        walk(p, n, i)
        p.update(blink=i - K.TAIL >= K.F[n][4])
    else:
        hands(p, n, who, i, x, y, b, z)
        feet(p, n, who, i, x, y, b)
    if who == "e":
        c = K.BY[cid]
        hit = any(f <= i < f + 12 for f in c["flash"])
        down = i - K.TAIL >= K.TAKES[n][6]
        p.update(blink=hit or down)
    return p


names = {f"{c['id']}_{w}": (c["id"], w) for c in K.COMBOS for w in ("h", "e", "f") if w != "f" or c["num"] in K.F}
moves.FRAMES.update({n: K.frames(cid) for n, (cid, w) in names.items()})
old = moves.pose
moves.pose = lambda name, f: pose(*names[name], min(K.length(names[name][0]), f * 2)) if name in names else old(name, f)
runpy.run_path(os.path.join(TOOLS, "render.py"), run_name="__main__")
