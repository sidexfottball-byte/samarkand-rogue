# Лицо вора поверх снятой модели: пряди волос, раковина уха, глаза со зрачком и бликом, румянец, складки шарфа.
# Точка картинки знает своё место на голове (loc из body.build), поэтому прядь сидит на голове, а не на экране,
# и рисунок прижат к сетке пикселей: голова сдвинулась на полточки, а лицо не рябит.
import numpy as np
import body

def c(h): return np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)])
OUT = c("170d1c")
# волосы от тёмной щели до блика
HAIR = np.array([c(x) for x in ("1c0f19", "2a1822", "3b2330", "55363f", "8a4f3c", "b8734a")])
INK = {"a": OUT, "W": c("ffffff"), "w": c("c9d6e4"), "P": c("0f3b40"), "T": c("1f8f7f"), "t": c("45c9ae"), "l": c("8ff5dc"),
    "h": c("3a1f28"), "j": c("5d3430"), "R": c("e58a6c"), "r": c("ea9f78"), "m": c("7a2f33"), "E": c("c98558"), "F": c("b06f50"), "G": c("8f523f"), "A": c("ffd9ae"), "B": c("f6c08c"), "C": c("eeb07c"), "D": c("dc9a68"), "0": HAIR[0]}
N = 12                     # прядей вокруг головы


def paint(base, step, part, loc, turn, face, R, spot, UP, LIGHT):
    """краска волос, ушей и шарфа до света: свет ступенями ложится сверху, как на всём человеке"""
    base = base.copy(); step = step.copy(); H, W = part.shape
    kind = np.round(turn[..., 2] * 16) if turn is not None else np.zeros((H, W))
    if face is None or "loc" not in face: return base, step, turn
    p = (loc[..., :3] - .5) * 48.0
    # голова прижата к пикселям: сдвиг меньше точки возвращаем в её собственные оси
    mid = spot(R @ face["head"][0]); off = mid - np.floor(mid) - .5
    up = R @ face["head"][1]; right = R @ face["side"][1]; fore = R @ face["nose"][1]
    slip = np.array([1.0, 0, 0]) * off[0] - UP * off[1]
    p = p + np.array([right.dot(slip), fore.dot(slip), up.dot(slip)])
    x, f, z = p[..., 0], p[..., 1], p[..., 2]
    hair = kind == 1
    # пряди сходятся к макушке, что чуть сзади, и ложатся набок
    d = np.hypot(x - .6, f + 2.2); az = np.arctan2(x - .6, f + 2.2)
    s = (az + .045 * (12 - z)) * N / (2 * np.pi); i = np.floor(s).astype(int) % N; t = s - np.floor(s)
    s = s + .16 * np.sin(z * .6 + i * 1.9); t = s - np.floor(s)      # прядь чуть гуляет, а не натянута по линейке
    slit = np.where((z > 7.5) & (d < 7.5), .10, np.where(np.sin(z * .5 + i * 2.1) > -.7, .22, 0))      # щель между прядями рвётся, у макушки тонкая
    tone = np.select([t < slit, t < .50, t < .82], [0, 1, 2], 1)
    ring = z + .9 * np.sin(i * 2.4)                                   # блик лентой по окружности, у каждой пряди на своей высоте
    glow = hair & (d > 3.2) & (np.abs(ring - 7.0) < 2.6)
    tone = np.where(glow & (t >= .30) & (t < .72), 3, tone)
    gold = glow & (np.isin(i % 5, (0, 2))) & (np.abs(ring - 7.2) < 1.9) & (t >= .3) & (t < .82)
    tone = np.where(gold, 4, tone); tone = np.where(gold & (np.abs(ring - 7.6) < .8) & (t < .6), 5, tone)
    tone = np.where(hair & (z < -3.5) & (tone > 1), tone - 1, tone)
    base[..., :3] = np.where(hair[..., None], HAIR[tone], base[..., :3])
    # свет на копне общий, по шару головы: каждый вихор отдельно только рябит
    n = x[..., None] * right + (f + 1.3)[..., None] * fore + (z - 1.6)[..., None] * up; n /= np.maximum(np.linalg.norm(n, axis=-1, keepdims=True), .1)
    sun = n @ LIGHT; step = np.where(hair, np.select([sun > .62, sun > -.05], [1, 2], 3), step)
    turn = turn.copy(); turn[..., 0] = np.where(hair, n[..., 0] * .5 + .5, turn[..., 0]); turn[..., 1] = np.where(hair, (n @ UP) * .5 + .5, turn[..., 1])
    # раковина уха: светлый край, тёмная середина
    ear = kind == 2; core = ear & (np.abs(z + 2.2) < 1.5) & (np.where(np.abs(right[0]) > .55, np.abs(x) < 10.4, np.abs(f + .2) < 1.1))
    base[..., :3] = np.where(core[..., None], c("a8644a"), base[..., :3])
    # складки шарфа: те же краски, другая ступень света, чтобы наряды перекрасили и их
    wrap = part == body.SCARF
    if wrap.any():
        yy, xx = np.mgrid[0:H, 0:W]; q = (xx - int(np.floor(mid[0])) + 2 * (yy - int(np.floor(mid[1])))) % 9
        step = np.where(wrap & (q <= 1) & (step <= 1), 0, np.where(wrap & (q == 5) & (step >= 1), 4, step))
    return base, step, turn


# глаз: четыре точки в ширину. Ресницы, белок с бликом, зрачок у зелёной радужки. Второй глаз тот же, а не отражение: смотрит туда же
EYE_L = ("aaaa", "aWPw", "aTPW", "Gtlw")
EYE_R = ("aaaa", "wWPa", "WTPa", "wtlG")
FAR = ("WP", "WT", "wl")
SIDE = ("WP", "WT", "wl")
SHUT = ("....", "....", "aaaa", "GEEG")


def view(turns, marks=(.35, .86), slack=.09):
    """каким рисунком взять лицо в каждом кадре: 0 прямо, 1 вполоборота, 2 в профиль. У самой границы держим прежний, иначе глаз мигает"""
    v = np.abs(np.array(turns)); now = int(np.digitize(np.median(v), marks)); out = []
    for q in v:
        new = int(np.digitize(q, marks))
        if new != now and min(abs(q - m) for m in marks) > slack: now = new
        out.append(now)
    return out


def features(img, face, R, z, a, part, spot, VIEW, W, H):
    skin = np.isin(part, (body.HEAD, body.HAIRS))
    mid = spot(R @ face["head"][0]); hx, hy = np.floor(mid).astype(int)
    fwd = R @ face["nose"][1]; up = R @ face["head"][1]
    if fwd.dot(VIEW) < -.30: return
    at = lambda p: (hx + int(np.round((spot(R @ p) - mid)[0])), hy + int(np.round((spot(R @ p) - mid)[1])))      # от прижатой середины: глаза не ходят врозь
    # голова на боку или вниз макушкой: рисунок поворачиваем четвертями
    ux, uy = spot(R @ (face["head"][0] + face["head"][1] * 10)) - mid
    q = int(np.round(np.arctan2(ux, -uy) / (np.pi / 2))) % 4 if np.hypot(ux, uy) > 3 else 0
    def put(x, y, ch, on=None):
        if ch == ".": return
        if 0 <= x < W and 0 <= y < H and a[y, x] and (on is None or on[y, x]): img[y, x, :3] = INK[ch] if isinstance(ch, str) else ch
    def stamp(cx, cy, rows, on=None, dx=0, dy=0, flip=False):
        for j, row in enumerate(rows):
            for i, ch in enumerate(row[::-1] if flip else row):
                u, v = i + dx, j + dy
                u, v = [(u, v), (-v, u), (-u, -v), (v, -u)][q]
                put(cx + u, cy + v, ch, on)
    side = fwd[0] * (1 if q == 0 else 0)
    pose = face.get("view", int(np.digitize(abs(fwd[0]), (.35, .86))))
    prof = pose == 2 and q == 0; left = fwd[0] < 0 and q == 0
    seen = []
    for n, (p, d) in enumerate(face["eyes"]):
        p2, d2 = R @ p, R @ d
        if d2.dot(VIEW) < (.12 if fwd[2] > -.1 else 0): continue
        x, y = at(p)
        for _ in range(2):                                                   # край лица: шаг внутрь, а не пропавший глаз
            if q == 0 and fwd.dot(VIEW) > -.05 and 0 <= x < W and 0 <= y < H and not a[y, x]: x += 1 if hx > x else -1
        if not (0 <= x < W and 0 <= y < H) or not a[y, x] or z[y, x] > p2.dot(VIEW) + ((99.0 if q == 0 and fwd[2] < -.1 else 5.0) if part[y, x] == body.HAIRS else 3.0 if part[y, x] != body.HEAD else 9.5 if q == 0 and fwd[2] < -.1 else 6.5): continue
        seen.append((x, y, p2))
    if not seen: return
    seen.sort(key=lambda e: e[0]); face_x = at(face["nose"][0])[0]
    for x, y, p2 in seen:
        far = len(seen) == 2 and q == 0 and pose > 0 and ((x == max(e[0] for e in seen)) != left)
        if prof: rows, dx, flip = SIDE, 0, left
        elif far: rows, dx, flip = FAR, 0, left
        else:
            lefty = x < face_x if pose == 0 or q else left
            rows, dx, flip = (EYE_L if lefty else EYE_R), (-2 if lefty else -1), False
        w = len(rows[0]); dy = -2 if w == 4 else -1
        if w == 2 and q == 0 and fwd[2] < -.1:                                 # голова опущена, край чёлки ходит по глазу: берём ближнее место на коже
            def room(o): return sum(0 <= x + o[0] + i < W and 0 <= y + o[1] + j < H and part[y + o[1] + j, x + o[0] + i] == body.HEAD for j in (-1, 0, 1) for i in (0, -1 if flip else 1))
            o = max(((0, 0), (0, 1), (1 if left else -1, 0), (1 if left else -1, 1), (0, 2)), key=room)
            if room(o) > room((0, 0)): x, y = x + o[0], y + o[1]
        if flip: dx = 1 - w - dx + (0 if not (prof or far) else 0)
        if face["blink"]: rows = SHUT if w == 4 else ("..", "..", "aa")
        near = np.abs(z - p2.dot(VIEW)) < 7.5
        spotted = part[max(0, y - 1):y + 2, max(0, x - 1):x + 2] == body.HAIRS
        if spotted.mean() > .3: near = near & (part == body.HEAD)            # голова опущена, чёлка легла на глаз: поверх волос не рисуем
        stamp(x, y, rows, a & near, dx, dy, flip)
        if w == 4 and fwd[2] > (-.15 if face["blink"] else -.25) and not (face["blink"] and q):                                         # смотрит в пол: брови ушли под чёлку
            stamp(x, y, ("FEEE" if rows is EYE_L or lefty else "EEEF", "jhhj", "CBBC" if lefty else "CCCD"), a & near & skin, dx, dy - 3)
        if w == 4: stamp(x, y, ("rRr",), a & near & (part == body.HEAD), dx - (1 if rows is EYE_L or lefty else -2), dy + 4)
        elif prof: stamp(x, y, ("hhh",), a & near & skin, dx - (0 if flip else 1), dy - 2)
    # нос и рот
    if fwd.dot(VIEW) > .1 and face.get("lips", True) is not None:
        x, y = at(face["nose"][0])
        if pose == 0:
            stamp(x, y, ("A", "A"), a & (part == body.HEAD), 0, -1); stamp(x, y, ("EFFE",), a & (part == body.HEAD), -2, 1)
        x, y = at(face["mouth"][0])
        if q == 0:
            y = next((r for r in range(y, y - 4, -1) if 0 <= r < H - 1 and 0 <= x < W and skin[r, x] and skin[r + 1, x]), None)
            if y is None: return
        wide = (4, 3, 2)[pose]
        stamp(x, y, ("m" * wide,), a & (part == body.HEAD), -2 if wide == 4 else (-1 if left or wide == 3 else 0))
