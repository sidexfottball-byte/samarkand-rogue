# Снятые кадры (render_all.py) превращает в картинки игры и в расписание приёмов art/moves/data.json.
#   python bake.py <папка с кадрами>
# Кто где стоит и куда смотрит сабля, считает тот же k_gif.py, что собирал одобренные гифки: берём его класс Show.
import sys, os, json, math, shutil, importlib.util
from concurrent.futures import ThreadPoolExecutor
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
sys.path.insert(0, HERE)
sys.dont_write_bytecode = True
from moves_list import BATCHES, TWO, STYLES, LOOKS

spec = importlib.util.spec_from_file_location("pack_crowd", os.path.join(ROOT, "tools", "blender", "pack_crowd.py"))
PK = importlib.util.module_from_spec(spec)
spec.loader.exec_module(PK)

R = os.path.abspath(sys.argv[1])
DIRS = ["down", "se", "right", "ne", "up"]
S = 1.5                          # точка картинки = 1,5 точки мира (Pix.spr, масштаб 3)
WHO = {"h": 0, "e": 1, "f": 2}


def anim(cid, who):
    return "mv_" + cid + ("f" if who == "f" else "")


def jload(p):
    with open(p, encoding="utf-8") as f:
        return json.load(f)


def sheets(batch, cid, who):
    """полная лента приёма (кадр за кадром) из снятой ленты неповторяющихся поз: её читает Show"""
    sub = "" if who == "h" else "guard"
    name = cid + "_" + who
    src = os.path.join(R, batch, sub)
    col = jload(os.path.join(R, batch, "cols", name + (".hero" if who == "h" else ".guard") + ".json"))
    im = Image.open(os.path.join(src, name + ".png")).convert("RGBA")
    full = Image.new("RGBA", (len(col) * 62, 300))
    for f, c in enumerate(col):
        full.paste(im.crop((c * 62, 0, c * 62 + 62, 300)), (f * 62, 0))
    grip = jload(os.path.join(src, name + ".json"))
    out = os.path.join(R, "_bake", batch, "k", sub)
    os.makedirs(out, exist_ok=True)
    full.save(os.path.join(out, name + ".png"))
    with open(os.path.join(out, name + ".json"), "w") as f:
        json.dump({d: [grip[d][c] for c in col] for d in DIRS}, f)
    return col, grip


def load_show(batch):
    home = os.path.join(R, "_bake", batch)
    src = os.path.join(HERE, "src", batch)
    path = os.path.join(src, "k_gif.py")
    text = open(path, encoding="utf-8").read()
    text = text[:text.index("\nif sys.argv[2] ==")]
    for m in ("k_data", "base"):
        sys.modules.pop(m, None)
    sys.argv = ["k_gif", home, "none"]
    sys.path.insert(0, src)
    ns = {"__name__": "kg", "__file__": path}
    exec(compile(text, path, "exec"), ns)
    sys.path.remove(src)
    sys.path.remove(home)
    return ns, text


def schedule(ns, text, c, cols):
    D, CX, FLOOR = ns["D"], ns["CX"], ns["FLOOR"]
    s = ns["Show"](c)
    cid, N, L = c["id"], s.N, s.L
    cam = s.cam if hasattr(s, "cam") else (lambda i: 0.0)
    h0 = s.pos(0)[0] + cam(0)
    X = lambda sx, i: round((sx - CX + cam(i) - h0) * S, 1)
    Y = lambda sy: round((sy - FLOOR - 5) * S, 1)
    step = ns["step"]
    two = bool(c.get("second"))
    drop = c.get("drop")
    behind_rule = "behind" in text
    hold = {h // 2 for h, _ in c["sparks"]}
    freeze = {h // 2: ms for h, ms in c.get("freeze", {}).items()}
    frames = []
    fly2 = None
    for f in range(N):
        i = min(L, f * 2)
        pos = s.pos(i)
        actors = []
        for who in (("f", "e", "h") if two else ("e", "h")):
            x0, y0, left, gx, gy, a, _ = s.actor(f, who)
            view = s.face(i, who)[0] if hasattr(s, "face") else "right"
            armed = True
            if who == "e" and drop is not None and i >= drop:
                armed = False
            if who == "f" and i >= c.get("drop2", 10 ** 9):
                armed = False
            if who == "h" and c.get("hide") and c["hide"][0] <= i < c["hide"][1]:
                armed = False
            flash = c.get("flash" if who == "e" else "flash2", []) if who != "h" else []
            lift = pos[1] if who == "h" else pos[3] if who == "e" else s.pos2(i)[1]
            actors.append([WHO[who], cols[who][f], DIRS.index(view), int(left), X(x0 + 31, i), Y(y0 + 60), X(gx, i), Y(gy),
                           round(a, 3), int(armed), int(behind_rule and view in ("ne", "up")), int(any(0 <= i - h < 2 for h in flash)),
                           round(lift * S, 1)])
        flying = []
        steal = c.get("steal")
        if steal and steal[0] <= i < steal[1]:
            a0, a1 = steal
            u = (i - a0) / (a1 - a0)
            p, q = s.actor(a0 // 2, "e"), s.actor(a1 // 2, "h")
            sx, sy = p[3] + cam(a0), p[4]
            tx, ty = q[3] + cam(a1), q[4]
            turn = (q[5] - p[5]) % (2 * math.pi)
            if turn > math.pi:
                turn -= 2 * math.pi
            flying.append([X(sx + (tx - sx) * u - cam(i), i), Y(sy + (ty - sy) * u - 4 * u * (1 - u) * c.get("arc", 26)),
                           round(p[5] + (turn + 2 * math.pi) * D.ease(u), 3)])
        if drop is not None and i >= drop and not steal and getattr(s, "fly", None):
            wx, py, pa = s.fly[min(len(s.fly) - 1, max(0, f - drop // 2))]
            flying.append([X(wx - cam(i), i), Y(py), round(pa, 3)])
        if two and i >= c.get("drop2", 10 ** 9):
            fly2 = fly2 or s.fall2()
            wx, py, pa = fly2[min(len(fly2) - 1, max(0, f - c["drop2"] // 2))]
            flying.append([X(wx - cam(i), i), Y(py), round(pa, 3)])
        frames.append([freeze.get(f, 110 if f in hold else 30), actors, flying])

    sparks = []
    for at, big in c["sparks"]:
        sx, sy = s.where(at)
        sparks.append([at // 2, X(sx, at), Y(sy), big, int(at in c.get("clash", [])), int(at in c.get("on_f", []))])
    dust = []
    for at, who in c.get("dust", []):
        p = s.pos(at)
        dust.append([at // 2, X(CX + (p[0] if who == "h" else p[2] if who == "e" else s.pos2(at)[0]), at)])
    way = lambda who, i: step(c["face_" + who], i) if c.get("face_" + who) else -1
    ground = []
    for st, en, rx, ry, *lift in c.get("ground", []):
        ground.append([st // 2, en // 2, round((D.curve(c["pos"], (st + en) // 2)[0] - h0) * S, 1), rx * S, ry * S,
                       (lift[0] if lift else 0) * S, way("h", st)])
    xs = [a[4] for fr in frames for a in fr[1]]
    return {
        "name": c["name"], "weapon": c.get("weapon") if c.get("weapon") in ("pchak", "mace") else "sabre", "two": int(two),
        "keys": [[k[0] // 2, k[1], k[2]] for k in c["keys"]], "frames": frames, "sparks": sparks, "dust": dust,
        "swings": [[a // 2, b // 2] for a, b in c.get("swings", [])], "ground": ground,
        "lines": [[a // 2, b // 2, way("h", a)] for a, b in c.get("lines", [])],
        "thrust": [[a // 2, way("h", a)] for a in c.get("thrust", [])],
        "span": [min(xs), max(xs)],
    }


def thumb(ns, c, m):
    """значок приёма для древа: кадр из середины, обрезанный по бойцам"""
    s = ns["Show"](c)
    f = int(s.N * 0.6)
    im = s.frame(f).convert("RGB")
    cam = s.cam if hasattr(s, "cam") else (lambda i: 0.0)
    i = min(s.L, f * 2)
    h0 = s.pos(0)[0] + cam(0)
    xs = [ns["CX"] + a[4] / S + h0 - cam(i) for a in m["frames"][f][1]]
    mid = (min(xs) + max(xs)) / 2
    side = min(max(62, max(xs) - min(xs) + 40), 100)
    top = ns["FLOOR"] - 12 - side / 2 - 14
    return im.crop((int(mid - side / 2), int(top), int(mid + side / 2), int(top + side))).resize((46, 46), Image.LANCZOS)


POOL = ThreadPoolExecutor(max(2, (os.cpu_count() or 4) - 4))      # webp без потерь медленный: жмём на нескольких ядрах
JOBS = []


def save_strip(src, dst, how):
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    JOBS.append(POOL.submit(how, (src, dst)))


def main():
    moves, hero_hands, foe_cols, thumbs = {}, {}, {}, []
    for batch, ids in BATCHES.items():
        cols = {}
        for cid in ids:
            for who in ("h", "e", "f"):
                if who == "f" and cid not in TWO:
                    continue
                cols.setdefault(cid, {})[who] = sheets(batch, cid, who)
        ns, text = load_show(batch)
        by = {c["id"]: c for c in ns["D"].COMBOS}
        for cid in ids:
            moves[cid] = schedule(ns, text, by[cid], {w: v[0] for w, v in cols[cid].items()})
            moves[cid]["thumb"] = len(thumbs)
            thumbs.append(thumb(ns, by[cid], moves[cid]))
            col, grip = cols[cid]["h"]
            name = cid + "_h"
            snap = os.path.join(R, "_bake", batch, name + "_snap.png")
            shutil.copy(os.path.join(R, batch, name + ".png"), snap)
            PK.known(snap)
            save_strip(snap, os.path.join(ROOT, "art", "hero", anim(cid, "h") + ".png"), PK.exact)
            save_strip(os.path.join(R, batch, name + "_n.png"), os.path.join(ROOT, "art", "hero", "n", anim(cid, "h") + ".webp"), PK.exact)
            hero_hands[anim(cid, "h")] = grip
            for look in LOOKS:
                save_strip(os.path.join(R, batch, look, name + ".png"), os.path.join(ROOT, "art", "hero", look, anim(cid, "h") + ".webp"), PK.exact)
                save_strip(os.path.join(R, batch, look, name + "_n.png"), os.path.join(ROOT, "art", "hero", "n", look, anim(cid, "h") + ".webp"), PK.exact)
            for who in ("e", "f"):
                if who not in cols[cid]:
                    continue
                foe_cols[anim(cid, who)] = max(cols[cid][who][0]) + 1
                name = cid + "_" + who
                for style in STYLES:
                    base = os.path.join(R, batch, style, name)
                    save_strip(base + ".png", os.path.join(ROOT, "art", "people", style, anim(cid, who) + ".webp"), PK.pack)
                    save_strip(base + "_n.png", os.path.join(ROOT, "art", "people", style, "n", anim(cid, who) + ".webp"), PK.exact)
            print(cid, moves[cid]["name"], len(moves[cid]["frames"]), "кадров", flush=True)
    for job in JOBS:
        job.result()
    os.makedirs(os.path.join(ROOT, "art", "moves"), exist_ok=True)
    sheet = Image.new("RGB", (8 * 46, (len(thumbs) + 7) // 8 * 46))
    for n, im in enumerate(thumbs):
        sheet.paste(im, ((n % 8) * 46, n // 8 * 46))
    sheet.save(os.path.join(ROOT, "art", "moves", "thumbs.png"))
    with open(os.path.join(ROOT, "art", "moves", "data.json"), "w", encoding="utf-8") as f:
        json.dump({"moves": moves, "hands": hero_hands, "foes": foe_cols}, f, ensure_ascii=False, separators=(",", ":"))
    print("ГОТОВО", len(moves))


if __name__ == "__main__":
    main()
