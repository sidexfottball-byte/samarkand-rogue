# Кадры боевых приёмов для игры. blender -b --factory-startup --python shot.py -- <папка src/bN> <куда> [--look=X | --who=X] z01_h …
# Позы берёт из k_render.py этой пятёрки, снимает тем же tools/blender/render.py. Одинаковые кадры снимаются один раз:
# какой кадр приёма в каком столбце полосы, пишется в <куда>/cols/<имя>.json.
import sys, os, json

HERE = os.path.dirname(os.path.abspath(__file__))
TOOLS = os.path.abspath(os.path.join(HERE, "..", "blender"))
args = sys.argv[sys.argv.index("--") + 1:]
batch, out, rest = os.path.abspath(args[0]), os.path.abspath(args[1]), args[2:]
flags = [a for a in rest if a.startswith("--")]
want = [a for a in rest if not a.startswith("--")]
sys.path.insert(0, TOOLS)
sys.path.insert(0, batch)
sys.dont_write_bytecode = True

path = os.path.join(batch, "k_render.py")
src = open(path, encoding="utf-8").read()
ns = {"__file__": path, "__name__": "kr"}
exec(compile(src[:src.index("\nnames = ")], path, "exec"), ns)
K, pose, moves = ns["K"], ns["pose"], ns["moves"]


def norm(v):
    if isinstance(v, float):
        return round(v, 2)
    if isinstance(v, (list, tuple)):
        return tuple(norm(x) for x in v)
    return v


shots, cols = {}, {}
for name in want:
    cid, who = name.rsplit("_", 1)
    seen, uniq, col = {}, [], []
    for f in range(K.frames(cid)):
        p = pose(cid, who, min(K.length(cid), f * 2))
        key = repr(sorted((k, norm(v)) for k, v in p.items() if k not in ("wave", "sway", "drift", "flow")))      # ткань колышется и так
        if key not in seen:
            seen[key] = len(uniq)
            uniq.append(p)
        col.append(seen[key])
    while len(uniq) in (13, 16):      # render.py жителям такие длины снимает через кадр
        uniq.append(uniq[-1])
    shots[name], cols[name] = uniq, col

moves.FRAMES.update({n: len(u) for n, u in shots.items()})
old = moves.pose
moves.pose = lambda name, f: shots[name][f] if name in shots else old(name, f)

render = os.path.join(TOOLS, "render.py")
code = open(render, encoding="utf-8").read()
cut = '[:3 if name in ("stride", "prowl", "dash") else 2]:'
assert cut in code
code = code.replace(cut, "[:1]:")      # приёму нужен только весь человек, без отдельного верха
sys.argv = ["blender", "--", out] + flags + want
exec(compile(code, render, "exec"), {"__file__": render, "__name__": "__main__"})

if not any(a.startswith("--look") for a in flags):
    who = next((a[6:] for a in flags if a.startswith("--who=")), "hero")
    os.makedirs(os.path.join(out, "cols"), exist_ok=True)
    for name, col in cols.items():
        json.dump(col, open(os.path.join(out, "cols", name + "." + who + ".json"), "w"))
