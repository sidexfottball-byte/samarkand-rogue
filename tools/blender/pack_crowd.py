# Жители и чудища из Blender → art/people и art/mobs: webp без потерь. Нужен Pillow (python3 -m pip install pillow).
# python3 tools/blender/pack_crowd.py people <папка с кадрами>      python3 tools/blender/pack_crowd.py mobs <папка>
import sys, os, json, re
from concurrent.futures import ThreadPoolExecutor
from PIL import Image
import numpy as np
root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../..")

def pack(job):
    a = np.array(Image.open(job[0]).convert("RGBA")); a[..., :3] = np.round(np.round(a[..., :3] / 255 * 20) * 12.75); a[a[..., 3] == 0] = 0
    os.makedirs(os.path.dirname(job[1]), exist_ok=True); Image.fromarray(a).save(job[1], "WEBP", lossless=True, method=6, quality=100)

def known(path):
    """у голого вора краски строго из таблицы нарядов (art/hero/dress/base.png): незнакомую точку наряд не перекрасит"""
    a = np.array(Image.open(path).convert("RGBA")); inks = np.array(Image.open(os.path.join(root, "art/hero/dress/base.png")).convert("RGB"))[0].astype(int)
    q = a[..., 3] > 127; u, back = np.unique(a[q][:, :3], axis=0, return_inverse=True)
    near = np.array([inks[np.abs(inks - c).sum(1).argmin()] for c in u.astype(int)], np.uint8); rgb = a[q]; rgb[:, :3] = near[back.ravel()]; a[q] = rgb
    Image.fromarray(a).save(path)

def exact(job):
    """карты света и оружие: без округления цвета"""
    a = np.array(Image.open(job[0]).convert("RGBA")); a[a[..., 3] == 0] = 0
    if job[0].endswith("_n.png"): q = a[..., 3] > 0; a[q, :2] = np.round(np.round(a[q, :2] / 17.0) * 17)      # наклону хватает 16 ступеней, файл на четверть легче
    os.makedirs(os.path.dirname(job[1]), exist_ok=True); Image.fromarray(a).save(job[1], *(("PNG",) if job[1].endswith(".png") else ("WEBP",)), **({"optimize": True} if job[1].endswith(".png") else dict(lossless=True, method=6, quality=100)))

if __name__ == "__main__":
    what, src = sys.argv[1:3]; out = os.path.join(root, "art", what); jobs = []; maps = []; table = {}
    if what == "arms":                                                            # полосы оружия и значки: python3 pack_crowd.py arms <папка>
        for d in ("", "icons"): jobs += [(os.path.join(src, d, f), os.path.join(out, d, f[:-4] + ".webp")) for f in sorted(os.listdir(os.path.join(src, d))) if f.endswith(".png") and not f.startswith("_")]
        list(map(exact, jobs)); print("packed", len(jobs)); sys.exit()
    if what == "hero":                                                            # только переснятые движения вора, остальные как были
        grips = os.path.join(out, "grips.gd"); table = dict(re.findall(r'\t"(\w+)": (\{.*\}),\n', open(grips).read()))
        tips = os.path.join(out, "tips.gd"); wick = dict(re.findall(r'\t"(\w+)": (\{.*\}),\n', open(tips).read())) if os.path.exists(tips) else {}
        line = lambda g: json.dumps({k: [[min(61, max(0, x)), min(59, max(0, y))] for x, y in v] for k, v in g.items()})
        for d in ("", "doppi", "turban", "wrap", "patch", "chapan", "lamellar", "leather", "torch", "chapan_torch", "lamellar_torch", "leather_torch"):
            if not os.path.isdir(os.path.join(src, d)): continue
            for f in sorted(os.listdir(os.path.join(src, d))):
                if f.endswith("_n.png"): jobs.append((os.path.join(src, d, f), os.path.join(out, "n", d, f[:-6] + ".webp")))
                elif f.endswith(".png") and not f.startswith("_"): jobs.append((os.path.join(src, d, f), os.path.join(out, d, f[:-4] + (".webp" if d else ".png"))))
                elif f.endswith(".json") and not d:
                    table[f[:-5]] = line(json.load(open(os.path.join(src, f))))
                elif f.endswith(".json") and d == "torch": wick[f[:-5]] = line(json.load(open(os.path.join(src, d, f))))
        if wick:
            with open(tips, "w") as f:
                f.write("extends RefCounted\n# Где фитиль факела в каждом кадре. Пишет tools/blender/pack_crowd.py hero, руками не править.\nconst TIP := {\n")
                for k in sorted(wick): f.write('\t"%s": %s,\n' % (k, wick[k]))
                f.write("}\n")
        for f in os.listdir(src):
            if f.endswith(".png") and not f.endswith("_n.png") and not f.startswith("_"): known(os.path.join(src, f))
        list(map(exact, jobs))
        with open(grips, "w") as f:
            f.write("extends RefCounted\n# Где ладонь в каждом кадре. Пишут tools/blender/pack.gd и pack_crowd.py hero, руками не править.\nconst HAND := {\n")
            for k in sorted(table): f.write('\t"%s": %s,\n' % (k, table[k]))
            f.write("}\n")
        print("packed", len(jobs)); sys.exit()
    if what == "people" and os.path.exists(os.path.join(out, "grips.gd")):        # кого не переснимали, остаётся как был
        for who, inner in re.findall(r'\t"(\w+)": \{(.*)\},\n', open(os.path.join(out, "grips.gd")).read()):
            table[who] = dict(re.findall(r'"(\w+)": PackedByteArray\(\[([\d,]*)\]\)', inner))
    for who in sorted(os.listdir(src)):
        if not os.path.isdir(os.path.join(src, who)): continue
        for f in sorted(os.listdir(os.path.join(src, who))):
            if f.endswith("_n.png"): maps.append((os.path.join(src, who, f), os.path.join(out, who, "n", f[:-6] + ".webp")))
            elif f.endswith(".png") and not f.startswith("_"): jobs.append((os.path.join(src, who, f), os.path.join(out, who, f[:-4] + ".webp")))
            if f.endswith(".json"):
                g = json.load(open(os.path.join(src, who, f)))
                table.setdefault(who, {})[f[:-5]] = ",".join("%d,%d" % (min(61, max(0, x)), min(59, max(0, y))) for d in ("down", "se", "right", "ne", "up") for x, y in g[d])
    with ThreadPoolExecutor(4) as pool: list(pool.map(pack, jobs)); list(pool.map(exact, maps))
    if what == "mobs":                                                            # где стоит вор на голове голема: точка кадра по сторонам
        for who in [w for w in os.listdir(src) if w.endswith("_top")]:
            path = os.path.join(out, who, "seats.gd"); had = dict(re.findall(r'\t"(\w+)": (\{.*\}),\n', open(path).read())) if os.path.exists(path) else {}
            had.update({f[:-5]: open(os.path.join(src, who, f)).read() for f in os.listdir(os.path.join(src, who)) if f.endswith(".json")})
            open(path, "w").write("extends RefCounted\n# Где стоит седок в каждом кадре: сторона, x и y. Пишет tools/blender/pack_crowd.py mobs, руками не править.\nconst AT := {\n" + "".join('\t"%s": %s,\n' % q for q in sorted(had.items())) + "}\n")
    if what == "people":
        with open(os.path.join(out, "grips.gd"), "w") as f:
            f.write("extends RefCounted\n# Где ладонь в каждом кадре: пять сторон подряд, x и y. Пишет tools/blender/pack_crowd.py, руками не править.\nstatic var HAND := {\n")
            for who in sorted(table): f.write('\t"%s": {%s},\n' % (who, ", ".join('"%s": PackedByteArray([%s])' % q for q in sorted(table[who].items()))))
            f.write("}\n")
    print("packed", len(jobs))
