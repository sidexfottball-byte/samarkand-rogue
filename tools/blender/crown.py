# Где макушка у стражи в каждом кадре → art/people/crown.gd. Blender не нужен: python3 tools/blender/crown.py
# Скелет у всех один, поэтому таблица одна; над шапкой ещё точек шесть.
import sys, os, json
sys.argv = [sys.argv[0], "--", "/tmp/crown", "--who=guard", "--soft"]
import soft, render as R, people, moves
import numpy as np
from math import radians
WHO = ("guard", "watch", "archer", "shield", "captain", "bandit")
def points(who, name):
    move = R.CALM.get(name, name); picks = range(0, moves.FRAMES[name], 2 if moves.FRAMES[name] in (13, 16) else 1); n = len(picks); rows = {d: [] for d in R.DIRS}
    for fr, at in enumerate(picks):
        a = people.build(moves.pose(move, at), who)[2]["head"][0]; b = people.build(moves.pose(R.OTHER.get(move, move), at), who)[2]["head"][0] * np.array([-1, 1, 1])
        for d, yaw in R.DIRS.items(): x, y = np.floor(R.spot(R.turning(name, fr, d, yaw, n) @ (b if d in ("down", "se") else a))).astype(int); rows[d].append((min(61, max(0, x)), min(59, max(0, y))))
    return [q for d in R.DIRS for q in rows[d]]
names = people.MOVES["bandit"] + ["hush_held", "hush_limp", "hauled"]; table = {q: points("guard", q) for q in names}
for w in WHO[1:]:
    for q in ("breathe", "hush_limp", "teeter"): assert points(w, q) == table[q], (w, q)
with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../art/people/crown.gd"), "w") as f:
    f.write("extends RefCounted\n# Где макушка стражника в каждом кадре: пять сторон подряд, x и y в кадре 62×60. Одна на всю стражу и разбойника. Пишет tools/blender/crown.py, руками не править.\nstatic var TOP := {\n")
    for q in sorted(table): f.write('\t"%s": PackedByteArray([%s]),\n' % (q, ",".join("%d,%d" % p for p in table[q])))
    f.write("}\n")
print("ok", len(table))
