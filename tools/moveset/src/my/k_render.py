# blender -b --factory-startup --python k_render.py -- <папка> k1_h …   /   <папка> --who=guard k1_e …
import sys, os, runpy, math
TOOLS = r"D:\GodotProjects\SamarkandRogue\tools\blender"
sys.path.insert(0, TOOLS); sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
import moves, k_data as K


def pose(cid, who, t):
    lean, twist, pz, gf, gu, rf, ru, lf, lu, blade, fall, lx, ly, lz = K.vals(cid, who, t)
    two = K.BY[cid]["two"] if who == "h" else 0
    p = moves.base()
    move = abs(K.vals(cid, who, min(K.length(cid), t + 4))[9] - blade)
    right = (6.0, gf, gu); left = (lx, ly, lz)
    if two:
        # вторая ладонь лежит на том же древке, позади первой
        a = math.radians(blade)
        right = (3.0, gf, gu); left = (-2.0, gf - two * math.cos(a), gu + two * math.sin(a))
    p.update(lean=lean, twist=twist, hips=twist * .35, pz=pz, hand_r=right, hand_l=left, foot_r=(4.0, rf, ru, .4 if rf < -6 else 0.0), foot_l=(-4.0, lf, lu, .5 if lf < -6 else 0.0),
             fall=max(0.0, fall), flow=min(1.0, .15 + move / 90.0), sway=1.2 * math.sin(t / 9.0) * min(1.0, move / 40.0), drift=.6 * math.sin(t / 11.0), wave=t / 8.0)
    if who == "e":
        hit = any(f <= t < f + 10 for f in K.BY[cid]["flash"])
        p.update(blink=hit or fall > 1.3, nod=-.2 if fall > .2 and fall < 1.3 else (.18 if hit else 0.0))
    return p


names = {f"{c['id']}_{w}": (c["id"], w) for c in K.COMBOS for w in ("h", "e")}
moves.FRAMES.update({n: K.frames(cid) for n, (cid, w) in names.items()})
old = moves.pose
moves.pose = lambda name, f: pose(*names[name], min(K.length(names[name][0]), f * 2)) if name in names else old(name, f)
runpy.run_path(os.path.join(TOOLS, "render.py"), run_name="__main__")
