#!/usr/bin/env python3
"""Улочки Самарканда. Считает план один раз и пишет lanes.gd: игра берёт готовое и ничего не ищет.

Запуск: python3 tools/lanes.py places.json lanes.gd [картинка.png] [зерно]
places.json — полы мест из level.gd и places.gd (пишет tools/lanes_dump.gd).
Правило стен: между полами по вертикали не меньше четырёх клеток (туда встаёт фасад), по бокам три.
"""
import heapq, json, math, random, sys
import numpy as np

GRID = [["village", "craft", "shahizinda", "observatory"], ["koksaray", "bibi", "bazaar", "oldgrave"],
        ["palace", "registan", "mahalla", "caravan"], ["gur", "rich", "home", "slums"]]
# ширина кусков в каждом ряду своя, поэтому углы мест не совпадают
WID = [[76, 76, 76, 108], [108, 76, 76, 76], [90, 76, 76, 94], [104, 76, 78, 78]]
HGT = [62, 62, 64, 66]
# где внутри куска стоит место
PADS = [[(5, 14), (6, 8), (6, 13), (8, 9)], [(38, 7), (6, 12), (6, 5), (5, 13)],
        [(18, 14), (8, 6), (6, 11), (8, 5)], [(34, 6), (6, 10), (7, 7), (6, 10)]]
W, H = sum(WID[0]), sum(HGT)
GX, GY = 3, 4

src = json.load(open(sys.argv[1]))
rng = random.Random(int(sys.argv[4]) if len(sys.argv) > 4 else 4)
dist = np.zeros((H, W), bool)     # пол мест
lane = np.zeros((H, W), bool)     # пол улочек
cells, stubs, links = [], [], []
y0 = 0
for r in range(4):
    x0 = 0
    for c in range(4):
        pid, pad = GRID[r][c], PADS[r][c]
        o = (x0 + pad[0], y0 + pad[1])
        cells.append(dict(id=pid, base=(x0, y0), size=(WID[r][c], HGT[r]), org=o))
        d = src[pid]
        for q in d["rooms"] + d["halls"]:
            dist[o[1] + q[1]:o[1] + q[1] + q[3], o[0] + q[0]:o[0] + q[0] + q[2]] = True
        for l in d["links"]:
            x, y, w, h = l
            links.append((pid, l, o))
            # крайняя линия прохода и сторона, куда он смотрит
            if x < 0: stubs.append((pid, o[0] - 1, o[1] + y, h, (-1, 0)))
            if x + w > 64 or (pid == "koksaray" and x + w == 65): stubs.append((pid, o[0] + x + w - 1, o[1] + y, h, (1, 0)))
            if y < 0: stubs.append((pid, o[0] + x, o[1] - 2, w, (0, -1)))
            if y + h > 44: stubs.append((pid, o[0] + x, o[1] + y + h - 1, w, (0, 1)))
        x0 += WID[r][c]
    y0 += HGT[r]


def grow(m, gx, gy):
    out = m.copy()
    for d in range(1, gx + 1):
        out[:, d:] |= m[:, :-d]; out[:, :-d] |= m[:, d:]
    base = out.copy()
    for d in range(1, gy + 1):
        out[d:, :] |= base[:-d, :]; out[:-d, :] |= base[d:, :]
    return out


# проходы упираются в край карты места: пол под ними считаем занятым, но лишние потом уберём
gone = set()
for pid, l, o in links: dist[o[1] + l[1]:o[1] + l[1] + l[3], o[0] + l[0]:o[0] + l[0] + l[2]] = True
hard = grow(dist, GX, GY)
hard[:6, :] = True; hard[-4:, :] = True; hard[:, :4] = True; hard[:, -4:] = True

# плавный шум: из-за него улочки петляют
def noise(step, amp):
    gw, gh = W // step + 3, H // step + 3
    g = np.array([[rng.random() for _ in range(gw)] for _ in range(gh)])
    ys, xs = np.mgrid[0:H, 0:W] / step
    yi, xi = ys.astype(int), xs.astype(int)
    fy, fx = ys - yi, xs - xi
    fy, fx = fy * fy * (3 - 2 * fy), fx * fx * (3 - 2 * fx)
    return amp * ((g[yi, xi] * (1 - fx) + g[yi, xi + 1] * fx) * (1 - fy) + (g[yi + 1, xi] * (1 - fx) + g[yi + 1, xi + 1] * fx) * fy)

rough = noise(12, 11.0) + noise(6, 5.0)
rects = []       # [x, y, w, h, вид]
DIRS = [(1, 0), (0, 1), (-1, 0), (0, -1)]


def carve(x, y, w, h, kind):
    lane[y:y + h, x:x + w] = True
    rects.append([x, y, w, h, kind])


def brush_ok(wd):
    """где может стоять кисть wd×wd левым верхним углом"""
    ok = np.ones((H, W), bool)
    for dy in range(wd):
        for dx in range(wd):
            m = np.zeros((H, W), bool)
            m[:H - dy, :W - dx] = ~hard[dy:, dx:]
            ok &= m
    return ok

OK = {2: brush_ok(2), 3: brush_ok(3)}


def route(starts, goal, wd, turn=6.0, avoid=16.0, limit=1e9, sdir=None, old=0.6):
    """путь кисти от starts до клеток goal; поворот дорог, вплотную к другой улочке идти нельзя"""
    near = grow(lane, GX, GY)
    ok = OK[wd]
    best, prev, heap = {}, {}, []
    for s in starts:
        for d in ([sdir] if sdir is not None else range(4)):
            k = (s[0], s[1], d)
            best[k] = 0.0
            heapq.heappush(heap, (0.0, k))
    while heap:
        c, k = heapq.heappop(heap)
        if c > best[k] + 1e-9: continue
        if c > limit: return None
        x, y, d = k
        if goal[y, x] and c > 0:
            path = [(x, y)]
            while k in prev:
                k = prev[k]
                path.append((k[0], k[1]))
            return path[::-1]
        for nd, (dx, dy) in enumerate(DIRS):
            if (nd + 2) % 4 == d: continue
            nx, ny = x + dx, y + dy
            if not (0 <= nx < W - 3 and 0 <= ny < H - 3) or not ok[ny, nx]: continue
            step = 1.0 + rough[ny, nx]
            if lane[ny, nx]: step = old
            elif near[ny, nx]: step += avoid
            nc = c + step + (turn if nd != d else 0.0)
            nk = (nx, ny, nd)
            if nc < best.get(nk, 1e18):
                best[nk] = nc
                prev[nk] = k
                heapq.heappush(heap, (nc, nk))
    return None


def lay(path, wd, kind):
    """путь в прямые куски"""
    i = 0
    while i < len(path) - 1:
        dx, dy = path[i + 1][0] - path[i][0], path[i + 1][1] - path[i][1]
        j = i + 1
        while j < len(path) - 1 and (path[j + 1][0] - path[j][0], path[j + 1][1] - path[j][1]) == (dx, dy): j += 1
        a, b = path[i], path[j]
        x, y = min(a[0], b[0]), min(a[1], b[1])
        carve(x, y, abs(a[0] - b[0]) + wd, abs(a[1] - b[1]) + wd, kind)
        i = j


# ---------- хвосты проходов: выводят из места наружу ----------
ends = []
for pid, x, y, n, d in stubs:
    k = 1
    while True:
        if d[0]:
            bx, by = (x - k - 2 if d[0] < 0 else x + k), y + max(0, (n - 3) // 2)
        else:
            bx, by = x + max(0, (n - 3) // 2), (y - k - 2 if d[1] < 0 else y + k)
        if not (0 <= bx < W - 3 and 0 <= by < H - 3) or k > 14:
            bx = None; break
        if OK[3][by, bx]: break
        k += 1
    if bx is None:
        print("нет выхода", pid, x, y, d); gone.add((pid, d)); continue
    if d[0]:
        q = (min(bx, x), y, abs(bx - x) + 3, n) if d[0] > 0 else (bx, y, x - bx + 1, n)
    else:
        q = (x, min(by, y), n, abs(by - y) + 3) if d[1] > 0 else (x, by, n, y - by + 1)
    ends.append(dict(id=pid, at=(bx, by), dir=DIRS.index(d), rect=q))
for e in ends:
    lane[e["rect"][1]:e["rect"][1] + e["rect"][3], e["rect"][0]:e["rect"][0] + e["rect"][2]] = True
    rects.append(list(e["rect"]) + ["stub"])

# ---------- сеть: каждый хвост доходит до уже проложенных улочек ----------
net = np.zeros((H, W), bool)
order = sorted(range(len(ends)), key=lambda i: abs(ends[i]["at"][0] - W / 2) + abs(ends[i]["at"][1] - H / 2))
first = ends[order[0]]
net[first["at"][1], first["at"][0]] = True
mains = 0
left = order[1:]
while left:
    # ближайший к сети хвост, сперва главные
    ys, xs = np.nonzero(net)
    left.sort(key=lambda i: np.min(np.abs(xs - ends[i]["at"][0]) + np.abs(ys - ends[i]["at"][1])))
    e = ends[left.pop(0)]
    p = route([e["at"]], net, 3, sdir=e["dir"])
    if p is None:
        p = route([e["at"]], net, 3)
    if p is None:
        print("не связан", e["id"], e["at"]); continue
    lay(p, 3, "main")
    for x, y in p: net[y, x] = True
print("хвостов", len(ends), "кусков", len(rects))


def walk_from(x, y):
    d = np.full((H, W), -1, int)
    d[y, x] = 0
    q = [(x, y)]
    fl = lane | dist
    for x, y in q:
        for dx, dy in DIRS:
            a, b = x + dx, y + dy
            if 0 <= a < W and 0 <= b < H and fl[b, a] and d[b, a] < 0:
                d[b, a] = d[y, x] + 1
                q.append((a, b))
    return d

# ---------- петли: где соседние улочки рядом, а идти в обход далеко ----------
loops = 0
for _ in range(260):
    if loops >= 18: break
    ys, xs = np.nonzero(net)
    i = rng.randrange(len(xs))
    x, y = int(xs[i]), int(ys[i])
    d = walk_from(x, y)
    far = [(int(a), int(b)) for a, b in zip(xs, ys) if abs(a - x) + abs(b - y) < 44 and d[b, a] > 75]
    if not far: continue
    goal = np.zeros((H, W), bool)
    for a, b in far: goal[b, a] = True
    p = route([(x, y)], goal, 2, turn=5.0, limit=1000, old=25.0)
    if p is None or len(p) < 9: continue
    fresh = sum(1 for a, b in p if not lane[b, a])
    if fresh < 7: continue
    lay(p, 2, "alley")
    for a, b in p: net[b, a] = True
    loops += 1
print("петель", loops)

# ---------- тупики с дворами ----------
yards = []
tries = 0
while len(yards) < 46 and tries < 9000:
    tries += 1
    w, h = rng.choice([(7, 6), (8, 6), (6, 6), (9, 7), (7, 7), (6, 5)])
    x, y = rng.randrange(5, W - w - 5), rng.randrange(8, H - h - 6)
    if hard[y:y + h, x:x + w].any(): continue
    busy = grow(lane, GX, GY + 1)
    if busy[y:y + h, x:x + w].any(): continue
    # вход: снизу или сбоку, чтобы стена двора была видна целиком
    doors = [((x + rng.randrange(1, w - 2), y + h), 1), ((x - 2, y + h - 3), 2), ((x + w, y + h - 3), 0)]
    rng.shuffle(doors)
    done = None
    # сам двор для дороги закрыт: вход только через дверь, северная стена остаётся под вещи
    keep_hard, keep_ok = hard.copy(), dict(OK)
    hard[y:y + h, x:x + w] = True
    OK[2] = brush_ok(2)
    for at, d in doors:
        if not OK[2][at[1], at[0]]: continue
        p = route([at], net, 2, turn=5.0, limit=330, sdir=d)
        if p is None or not 4 <= len(p) <= 34: continue
        done = p
        break
    hard[:] = keep_hard
    OK.update(keep_ok)
    if done is None: continue
    lay(done, 2, "dead")
    carve(x, y, w, h, "nook")
    for a, b in done: net[b, a] = True
    yards.append([x, y, w, h])
    mask = np.zeros((H, W), bool)
    mask[y:y + h, x:x + w] = True
    hard |= grow(mask, 2, 4)      # следующие улочки обходят двор стороной
    OK[2] = brush_ok(2)
print("дворов", len(yards), "попыток", tries)

# ---------- площади на перекрёстках ----------
squares = []
xs_ys = [(int(a), int(b)) for b, a in zip(*np.nonzero(net))]
rng.shuffle(xs_ys)
for x, y in xs_ys:
    if len(squares) >= 9: break
    w, h = rng.choice([(10, 7), (9, 8), (11, 7)])
    a, b = x - w // 2, y - h // 2
    if a < 5 or b < 7 or a + w > W - 5 or b + h > H - 5 or hard[b:b + h, a:a + w].any(): continue
    if sum(1 for c, d in [(1, 0), (0, 1), (-1, 0), (0, -1)] if lane[min(H - 1, max(0, y + d * (h // 2 + 1))), min(W - 1, max(0, x + c * (w // 2 + 1)))]) < 3: continue
    if any(abs(a - s[0]) + abs(b - s[1]) < 45 for s in squares): continue
    ring = grow(lane, 0, 0)[b - 3:b + h + 3, a - 3:a + w + 3]
    if ring.mean() > 0.45: continue
    carve(a, b, w, h, "square")
    squares.append([a, b, w, h])
print("площадей", len(squares))

floor = lane | dist

# ---------- арки: на прямых участках сверху вниз ----------
arches = []
for x, y, w, h, kind in rects:
    if kind not in ("main", "alley", "dead", "stub") or h < 9 or w not in (2, 3): continue
    for yy in sorted(range(y + 3, y + h - 3), key=lambda v: abs(v - (y + h // 2))):
        band = floor[yy - 3:yy + 2, x:x + w]
        side = floor[yy - 3:yy + 2, x - 2:x].any() or floor[yy - 3:yy + 2, x + w:x + w + 2].any()
        if band.all() and not side and not any(abs(a[0] - x) + abs(a[1] - yy) < 16 for a in arches):
            arches.append([x, yy, w]); break
print("арок", len(arches))

# ---------- лазы: из двора сквозь дом на другую улочку ----------
holes = []
for x, y, w, h in yards:
    d = walk_from(x + w // 2, y + h // 2)
    best = None
    # у северной стены двора стоят вещи, поэтому лаз только сбоку или снизу
    for (sx, sy, dx, dy) in [(x, y + 3 + k, -1, 0) for k in range(h - 3)] + [(x + w - 1, y + 3 + k, 1, 0) for k in range(h - 3)] \
            + [(x + 1 + k, y + h - 1, 0, 1) for k in range(w - 2)]:
        for n in range(1, 13):
            a, b = sx + dx * n, sy + dy * n
            if not (0 < a < W - 1 and 0 < b < H - 1): break
            if any(q[0] <= a < q[0] + q[2] and q[1] <= b < q[1] + 3 for q in yards): break
            if n > 1 and lane[b, a] and d[b, a] > 34:
                if best is None or d[b, a] - n * 2 > best[0]: best = (d[b, a] - n * 2, [sx, sy, int(a), int(b)])
                break
            if floor[b, a] and n > 0: break
    taken = [(q[k], q[k + 1]) for q in holes for k in (0, 2)]
    if best and not any(abs(a - best[1][k]) + abs(b - best[1][k + 1]) < 5 for a, b in taken for k in (0, 2)):
        holes.append(best[1])
holes = holes[:12]
print("лазов", len(holes))

d = walk_from(cells[14]["org"][0] + 40, cells[14]["org"][1] + 16)
print("недостижимо клеток улочек", int((lane & (d < 0)).sum()), "улочек", int(lane.sum()), "мест", int(dist.sum()), "карта", W, H)

out = ["extends RefCounted", "# План улочек. Считает tools/lanes.py, руками не править: запусти его заново.", ""]
out.append("const SIZE := Vector2i(%d, %d)" % (W, H))
out.append("# место, угол куска, размер куска, где в нём начинается карта места")
out.append("const CELLS := [")
for c in cells: out.append('\t["%s", Rect2i(%d, %d, %d, %d), Vector2i(%d, %d)],' % (c["id"], *c["base"], *c["size"], c["org"][0] - c["base"][0], c["org"][1] - c["base"][1]))
out.append("]")
out.append("# проходы мест, которым некуда вести: место и сторона")
out.append("const SHUT := %s" % json.dumps(sorted([p, d[0], d[1]] for p, d in gone)))
out.append("# [x, y, ширина, высота, вид]: main улица, alley переулок, dead проход в тупик, nook двор, square площадь, stub выход места")
out.append("const LANES := [")
for i in range(0, len(rects), 5): out.append("\t" + " ".join('[%d, %d, %d, %d, "%s"],' % tuple(r) for r in rects[i:i + 5]))
out.append("]")
out.append("# арки над улочками: [x, y основания, ширина]")
out.append("const ARCHES := %s" % json.dumps(arches))
out.append("# лазы сквозь дома: [x, y, x, y], стража в них не лезет")
out.append("const HOLES := %s" % json.dumps(holes))
open(sys.argv[2], "w").write("\n".join(out) + "\n")

if len(sys.argv) > 3:
    from PIL import Image
    col = np.zeros((H, W, 3), np.uint8); col[:] = (70, 50, 40)
    col[dist] = (150, 130, 110)
    pal = dict(main=(236, 200, 130), stub=(200, 160, 110), alley=(240, 150, 90), dead=(200, 110, 160), nook=(230, 90, 160), square=(250, 240, 150))
    for x, y, w, h, k in rects: col[y:y + h, x:x + w] = pal[k]
    for x, y, w in arches: col[y, x:x + w] = (80, 200, 220)
    for a, b, c, d in holes: col[b, a] = (0, 255, 0); col[d, c] = (0, 255, 0)
    im = Image.fromarray(col).resize((W * 5, H * 5), 0)
    im.save(sys.argv[3])
