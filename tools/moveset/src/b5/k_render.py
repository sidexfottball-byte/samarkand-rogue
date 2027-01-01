# blender -b --factory-startup --python k_render.py -- <папка> z06_h …   /   <папка> --who=guard z06_e …
import sys, os, runpy, math
TOOLS = r"D:\GodotProjects\SamarkandRogue\tools\blender"
sys.path.insert(0, TOOLS); sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
import moves, k_data as K


def pose(cid, who, t):
    lean, twist, pz, gf, gu, rf, ru, lf, lu, blade, fall, lx, ly, lz = K.vals(cid, who, t)
    p = moves.base()
    move = abs(K.vals(cid, who, min(K.length(cid), t + 4))[9] - blade)
    p.update(lean=lean, twist=twist, hips=twist * .35, pz=pz, hand_r=(6.0, gf, gu), hand_l=(lx, ly, lz), foot_r=(4.0, rf, ru, .4 if rf < -6 else 0.0), foot_l=(-4.0, lf, lu, .5 if lf < -6 else 0.0),
             fall=max(0.0, fall), flow=min(1.0, .15 + move / 90.0), sway=1.2 * math.sin(t / 9.0) * min(1.0, move / 40.0), drift=.6 * math.sin(t / 11.0), wave=t / 8.0)
    if who == "e":
        c = K.BY[cid]
        hit = any(f <= t < f + 12 for f in c["flash"])
        p.update(blink=hit or fall > 1.3, nod=-.32 if hit else 0.0)          # голову откидывает назад, не на вора
        if c["flip"]:
            turn = K.curve(c["flip"], t)[0]
            if abs(turn) > .02:
                p.update(flip=turn, axis=17.0, ground=t >= c["land"], blink=True, slide=12.0 * max(0.0, min(1.0, turn / 1.5708)))      # ничком: сдвиг, чтобы голова не срезалась краем
    if who == "h" and K.BY[cid].get("hflip"):                                  # сальто вора
        turn = K.curve(K.BY[cid]["hflip"], t)[0]
        if abs(math.remainder(turn, 2 * math.pi)) > .02: p.update(flip=turn, axis=17.0)
    return p


names = {f"{c['id']}_{w}": (c["id"], w) for c in K.COMBOS for w in ("h", "e")}
moves.FRAMES.update({n: K.frames(cid) for n, (cid, w) in names.items()})
old = moves.pose
moves.pose = lambda name, f: pose(*names[name], min(K.length(names[name][0]), f * 2)) if name in names else old(name, f)
runpy.run_path(os.path.join(TOOLS, "render.py"), run_name="__main__")
