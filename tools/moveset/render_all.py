# Снять все приёмы: python render_all.py <папка для кадров> [сколько Blender сразу]. Готовое не переснимает.
import sys, os, re, subprocess, time
from concurrent.futures import ThreadPoolExecutor

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.dont_write_bytecode = True
from moves_list import BATCHES, actors, STYLES, LOOKS

BLENDER = os.environ.get("BLENDER", r"D:\Tools\Blender\blender-5.3.1-windows-x64\blender.exe")
out = os.path.abspath(sys.argv[1])
many = int(sys.argv[2]) if len(sys.argv) > 2 else 5


def job(spec):
    batch, flag, names = spec
    home = os.path.join(out, batch)
    sub = flag.split("=", 1)[1] if flag else ""
    left = [n for n in names if not os.path.exists(os.path.join(home, sub, n + "_n.png"))]
    if not left:
        return True
    cmd = [BLENDER, "-b", "--factory-startup", "--python", os.path.join(HERE, "shot.py"), "--", os.path.join(HERE, "src", batch), home]
    cmd += ([flag] if flag else []) + left
    t = time.time()
    r = subprocess.run(cmd, capture_output=True, text=True, errors="replace", creationflags=0x4000)      # ниже обычного приоритета
    done = sum(os.path.exists(os.path.join(home, sub, n + "_n.png")) for n in left)
    print("%s %s: %d из %d за %d с" % (batch, flag or "вор", done, len(left), time.time() - t), flush=True)
    if done != len(left):
        print((r.stdout + r.stderr)[-2500:], flush=True)
    return done == len(left)


first, then = [], []
for batch, ids in BATCHES.items():
    heroes = [i + "_h" for i in ids]
    first.append((batch, "", heroes))
    foes = [i + "_" + w for i in ids for w in actors(i) if w != "h"]
    first += [(batch, "--who=" + s, foes) for s in STYLES]
    then += [(batch, "--look=" + l, heroes) for l in LOOKS]      # одежда пишется как разница с голым вором, поэтому после него

with ThreadPoolExecutor(many) as pool:
    ok = all(list(pool.map(job, first)))
    ok = all(list(pool.map(job, then))) and ok
print("ГОТОВО" if ok else "ЕСТЬ ОШИБКИ", flush=True)
