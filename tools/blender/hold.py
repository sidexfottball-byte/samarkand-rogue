# Стрелковое оружие и праща в руках вора. Оружие стоит в мире между настоящими ладонями каждого кадра, снимается отдельным слоем,
# а то, что закрывает тело, рука или голова, из слоя вырезано. Поэтому руки всегда на ложе, а шомпол, болт, тетива и ремни живые.
# python3 tools/blender/hold.py -- <папка art/hold> [--look[=кадры]] [оружие[:движение]…]      без Blender; --look кладёт в папку лист с вором для глаз
import sys, os
argv = sys.argv[sys.argv.index("--") + 1:]; sys.argv = sys.argv[:1] + ["--soft", "--", "/tmp"]
import soft as S
sys.argv = ["arms.py", "--", "/tmp/arms_none", "none"]
import numpy as np
from math import sin, cos, pi, radians
from PIL import Image
R, moves, body = S.R, S.R.moves, S.R.body
from body import Mesh, rgb, v3, unit, GOLD
src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "arms.py")).read()
A = {"__name__": "arms", "R": R}; exec(src[src.index("import numpy as np"):src.index("# размер прежней картинки")], A)
CW, CH = 132, 112                                     # клетка с запасом: ствол длиннее вора
SWAP = ("down", "se")
OFFS = (-20, -10, 0, 10, 20)                          # прицел между сторонами: ствол снят ещё и с поворотом
SCREEN = {"right": 0, "se": -45, "down": -90, "ne": 45, "up": 90}      # куда смотрит ствол на экране, если прицел ровно по стороне
LEN = {"right": 1.0, "se": .86, "down": .66, "ne": .86, "up": .66}     # какая часть длины видна
ease = moves.ease
F = lambda x, f, z: v3(-x, -f, z)                     # вправо от вора, вперёд, вверх


# ---------- детали ----------

def put(m, part, o, a, up, s=1.0):
    """деталь из arms.py: x вдоль a, y к up"""
    a = unit(a); u = unit(up - a * a.dot(up)); w = np.cross(a, u); q = Mesh(); part(q); v, n, c, ids, f = q.done()
    T = np.stack([a, u, w]); m.extra.append((v @ T * s + o, n @ T, c, ids, f)); return lambda x, y=0, z=0: o + (a * x + u * y + w * z) * s

def line(m, pts, r, col, part=1, n=6): m.tube([np.asarray(p, float) for p in pts], [r] * len(pts) if np.ndim(r) == 0 else r, col, part, n=n)
walnut, oak, steel, dark = A["walnut"], A["oak"], A["steel"], A["dark"]
def bowwood(m):
    a = np.linspace(-1, 1, 15); m.tube([v3(1.2 - 7.0 * u * u + (2.0 * (abs(u) - .86) / .14 if abs(u) > .86 else 0), 14.6 * u, 0) for u in a], [.8 + .75 * (1 - abs(u)) for u in a], np.array([oak if abs(u) < .55 else rgb("c98a4a") for u in a]), 3, side=v3(0, 0, 1), n=8)
    for s in (-1, 1): m.ball(v3(-3.8, 14.4 * s, 0), (.9, 1.1, .9), GOLD, 5, n=6)
    A["ring"](m, 1.2, 1.9, w=1.6)
def bar(m):
    for q in (A["crossbow"],): q(m)
    m.tube([v3(23, -3, 0), v3(29, -3, 0), v3(30, 0, 0), v3(29, 3, 0), v3(23, 3, 0)], [.6] * 5, dark, 4, side=v3(0, 0, 1), n=6)      # стремя

def dart(m, tail, a, long, fly="e8e0cc"):
    a = unit(a); line(m, [tail, tail + a * long * .5, tail + a * long], .55, rgb("d8b070"), 1)
    line(m, [tail + a * long, tail + a * (long + 2.6)], [1.1, .1], steel, 4); side = unit(np.cross(a, R.VIEW))
    for s in (-1, 1): line(m, [tail + a * .6, tail + a * 2.0 + side * s * 1.3, tail + a * 4.0], [.5, .8, .3], rgb(fly), 6)

def horn(m, at, tip):
    a = unit(tip - at); s = unit(np.cross(a, v3(0, 0, 1)) + v3(.01, 0, 0)); m.tube([at - a * 4.2 + s * 2.2, at - a * 1.2 + s * .4, at + a * 2.4, tip], [2.9, 2.5, 1.6, .7], np.array([rgb("5a3428"), rgb("7a4a34"), rgb("a87850"), rgb("f0dcae")]), 3, n=8); m.ball(at - a * 4.6 + s * 2.4, (2.4, 2.4, 2.4), GOLD, 5, n=7)


# ---------- кадры ----------

def slerp(a, b, k): return unit(unit(a) * (1 - k) + unit(b) * k + v3(1e-6, 0, 0))
def bump(t, a, b, c, d): return ease((t - a) / max(1e-6, b - a)) * (1 - ease((t - c) / max(1e-6, d - c)))
AIMED = ("fire", "gun_low", "blast", "hip", "loose", "drawbow", "bow_low")
def aimed(move, t): return 0.0 if move not in AIMED else (bump(t, .08, .28, .70, .92) if move in ("drawbow", "bow_low") else bump(t, .02, .18, .80, .98))
def kick(move, t): return {"fire": .20, "gun_low": .16, "blast": .42, "hip": .34, "loose": .06}.get(move, 0) * bump(t, .47, .56, .60, .78)
TOP = v3(0, 0, 1)

def gun(name, m, move, t, p, r, l, aim, _k):
    """ружьё и мушкетон: правая у замка, левая на цевье"""
    part = A[name]; long = 33.0 if name == "matchlock" else 21.0
    if move in ("reload", "prime"):
        k = bump(t, .02, .13, .88, .99); far, s = ((17.6, 1 - .22 * k) if name == "matchlock" else (9.6, 1.0))
        a = slerp(l - r, F(.40, .24, .88) if name == "matchlock" else F(.34, .26, .90), k); o = l - a * far * s * k - a * (np.linalg.norm(l - r)) * (1 - k)
        at = put(m, part, o, a, F(0, -1, .3), s); mouth = at(long)
        rod = bump(t, .53, .57, .80, .84); pour = bump(t, .16, .19, .42, .46)
        if rod > .4: line(m, [r + a * 2.6, r - a * 2, mouth - a * 3], .8, rgb("f0d08a"), 4); m.ball(r + a * 2.2, (1.2, 1.2, 1.2), GOLD, 5, n=6)
        if pour > .3:
            near = ease((t - .19) / .05) * (1 - ease((t - .41) / .05)); horn(m, r + v3(0, 0, .6), r + unit(mouth + a * 1.0 - r + v3(0, 0, .01)) * 4.6 if near > .5 else r + v3(0, 0, 4.4))
            if near > .8:
                for q in range(3): m.ball(mouth + a * (1.2 + 1.5 * q) + v3(.5 * sin(9 * t + q * 2), 0, 0), (.55, .55, .6), rgb("2c2630"), 1, n=5)
        return
    if move == "butt": a = slerp(l - r, r - l, 0) if np.linalg.norm(l - r) > 1 else F(0, 1, 0)      # между ладонями
    elif move == "hurt": a = F(-.5, .6, .5)
    else: a = l - r
    w = aimed(move, t); a = slerp(a, aim, w) if aim is not None and w > 0 else unit(a)
    a = unit(a + TOP * kick(move, t)); put(m, part, r - a * (1.2 if name == "matchlock" else 0), a, TOP + F(0, -.2, 0) * (1 - w))

def flat(m, a, up, w):
    """плечи лука разворачиваем плашмя к зрителю: с любой стороны видно, что это лук"""
    u = np.cross(m.view, a); u = u * (-1 if u[2] < 0 else 1); return unit(up) * (1 - w) + unit(u) * w

def strung(m, at, nock): 
    for s in (-1, 1): line(m, [at(19.8, 15.2 * s), nock], .5, rgb("f4ecd2"), 7)

def crossbow(name, m, move, t, p, r, l, aim, _k):
    cant = R.VIEW * .75
    if move == "span":
        k = bump(t, .06, .20, .55, .65); lay = bump(t, .57, .66, .88, .99)
        g = (np.array([0, 0, 0.0])); foot = F(2.0, 14.5, 1.2); down = unit(F(.44, .26, -.86)); s_ = 1 - .12 * k
        mid = (r + l) * .5; pull = ease((t - .30) / .22); nockx = 19.8 - 14.2 * pull
        held = foot - down * 29.5 * s_; a = slerp(slerp(l - r, down, k), F(-.15, .93, .32), lay) if lay > 0 else slerp(l - r, down, k)
        o = (r * (1 - k) + held * k) if t < .5 else held * k + (l - a * 11.0) * (1 - k) if lay > .02 or k > .02 else r
        if t > .88: q = ease((t - .88) / .11); o = (l - a * 11.0) * (1 - q) + r * q
        at = put(m, bar, o, a, (F(0, -1, .2) * k + (TOP + cant) * (1 - k)), s_)
        nock = at(nockx, 0, 0) if not .2 < t < .56 else (at(nockx) * .5 + mid * .5)
        strung(m, at, nock)
        if t > .60:
            tail = at(5.6, 1.8); on = ease((t - .80) / .05)
            if on > .5: dart(m, tail, a, 17, "2fb8a0")
            elif t > .66: dart(m, r - a * 5, a + v3(0, 0, .2), 17, "2fb8a0")
        return
    a = l - r if move not in ("hurt",) else F(-.5, .6, .4); w = aimed(move, t); a = slerp(a, aim, w) if aim is not None and w > 0 else unit(a)
    a = unit(a + TOP * kick(move, t)); at = put(m, bar, r, a, flat(m, a, TOP + cant, w * .92))
    shot = move in ("loose", "gun_low") and t > .5; twang = 1.6 * sin((t - .5) * 90) * max(0, 1 - (t - .5) * 7) if shot else 0
    strung(m, at, at(19.8 + twang if shot else 5.6))
    if not shot: dart(m, at(5.6, 1.8), a, 17, "2fb8a0")

def bow(name, m, move, t, p, r, l, aim, _k):
    """лук в левой руке, тетива и стрела в правой"""
    w = aimed(move, t); z = 1.22
    if move in ("drawbow", "bow_low"): a = slerp(F(-.2, .8, -.4), aim if aim is not None else F(0, 1, 0), w); up = flat(m, a, TOP + F(-.35, 0, 0), .8 * w)
    elif move == "twin_l": a = unit(l - v3(0, 2, 27 + p["pz"])); up = TOP + F(0, .3, 0)
    else: a = unit(F(-.45, .75, -.35)); up = F(.1, .55, .8)
    at = put(m, bowwood, l - a * 1.4, a, up, z); ends = [at(-3.8, 14.4 * s) for s in (-1, 1)]; rest = at(-3.8); live = move in ("drawbow", "bow_low")
    pull = bump(t, .24, .40, .5, .52) if live else 0
    nock = rest * (1 - pull) + (r * .8 + (at(0) - a * max(4.0, (at(0) - r).dot(a))) * .2) * pull
    if live and t > .5: nock = rest + a * 1.5 * sin((t - .5) * 95) * max(0, 1 - (t - .5) * 7)
    for e in ends: line(m, [e, nock], .5, rgb("f4ecd2"), 7)
    if live and .10 < t < .5:
        k = ease((t - .17) / .07); tail = r * (1 - k) + nock * k; dart(m, tail, slerp(F(.2, .5, .8), at(.6, 0, 1.2) - tail, k), 20, "e0453a")

CURL = 14.0                                            # длина ремней: в покое праща сложена, на замахе вытянута
LONG = 19.0
# куда от ладони смотрит камень, пока ведёт рука: [время, вправо, вперёд, вверх]; дальше он летит и качается сам
LEAD = {"throw": [(.385, .30, -.95, .30), (.43, .15, -1.0, .10), (.465, .05, -.35, 1.0), (.50, -.05, .80, .75)], "lob": [(.10, .1, .4, -1), (.24, .2, -.8, -.7), (.36, .25, -1, .25), (.43, .15, -.2, -1), (.50, 0, 1, -.25)],
    "chop": [(.12, 0, -.3, -.9), (.27, .1, -.9, .5), (.40, 0, .1, 1), (.50, 0, 1, .1), (.60, 0, .7, -.8)]}

def lead(move, t):
    rows = LEAD.get(move)
    if rows is None or t < rows[0][0] or t > rows[-1][0]: return None
    for a, b in zip(rows, rows[1:]):
        if t <= b[0]: k = (t - a[0]) / (b[0] - a[0]); return unit(F(*(np.array(a[1:]) * (1 - k) + np.array(b[1:]) * k)))

def path(move):
    """где камень в каждом кадре: замах ведёт рука, остальное — маятник за ладонью"""
    n = moves.FRAMES[move]; loop = move in ("breathe", "stride", "prowl", "crouch"); N = 24
    span = {"breathe": 3.2, "stride": .5, "prowl": .8, "crouch": 1.3, "throw": .45, "lob": .45, "chop": .34, "hurt": .28, "whirl": .36}[move]
    palm = np.array([R.sculpt(moves.pose(move, f))[1] for f in range(n)]); P = lambda u: palm[int(u) % n] * (1 - u % 1) + palm[(int(u) + 1) % n if loop else min(n - 1, int(u) + 1)] * (u % 1)
    x = palm[0] - v3(0, 0, CURL); vel = v3(0, 0, 0); out = [None] * n; laps = 5 if loop else 1; h = span / (n * N)
    for i in range(n * N * laps):
        u = (i / N) % n; t = u / max(1, n - 1); q = P(u); far = CURL if loop or move == "hurt" else LONG if move == "whirl" else CURL + (LONG - CURL) * bump(t, .02, .12, .66, .95); turn = None
        if move == "whirl": turn = 2 * pi * u / n
        if move == "throw" and .08 < t < .375: turn = 1.35 * (t - .10) / .055
        d = F(sin(turn) * .75, cos(turn) * .75, .66) if turn is not None else lead(move, t)
        if d is not None:
            k = 1.0 if move == "whirl" else min(1, (t - (.08 if move == "throw" else LEAD[move][0][0])) / .06 + .1); new = q + unit(unit(d) * k + unit(x - q) * (1 - k)) * far; vel = (new - x) / h; x = new
        else:
            vel = vel * (1 - 2.4 * h) - v3(0, 0, 620.0 * h); x = x + vel * h; d = x - q; r = np.linalg.norm(d)
            if r > far:
                x = q + d / r * far; out_ = vel.dot(d / r)
                if out_ > 0: vel = vel - d / r * out_
        if x[2] < 2.4: x[2] = 2.4; vel[2] = max(0, vel[2])
        if i >= n * N * (laps - 1) and i % N == 0: out[(i // N) % n] = x.copy()
    return out
paths = {}
FREE = {"throw": .5, "lob": .5}

def sling(name, m, move, t, p, r, l, aim, k):
    if move not in paths: paths[move] = path(move)
    x = paths[move][k]; d = x - r; far = np.linalg.norm(d); u = unit(d); s = unit(np.cross(u, R.VIEW) + v3(1e-3, 0, 0)); gone = t > FREE.get(move, 9)
    sag = v3(0, 0, -1) * (2.2 if move in ("breathe", "stride", "prowl", "crouch", "hurt") else .6)
    strap = lambda b, end, c=rgb("8a5230"): line(m, [r + s * b * .4, r + d * .35 + s * b * 1.6 + sag * .5, r + d * .7 + s * b * 1.9 + sag * .4, end], .75, c, 3)
    line(m, [r - u * 1.0, r + u * .6], 1.2, rgb("5a3424"), 1)
    if gone:
        # камень ушёл: один ремень остался в кулаке, второй с гнездом летит следом
        strap(-1, x - s * 1.0); m.ball(x, (1.9, 1.2, 1.9), rgb("a8683a"), 6, n=8); q = r + d * .55 + s * 4; line(m, [x, x + (q - x) * .5 + s * 3.0 - u * 2, r + d * .30 + s * 6.5], .62, rgb("8a5230"), 3)
        return
    strap(-1, x - s * 2.6); strap(1, x + s * 2.6)
    m.tube([x - s * 3.4 - u * 1.0, x - s * 2.0 + u * 1.3, x + u * 2.1, x + s * 2.0 + u * 1.3, x + s * 3.4 - u * 1.0], [.8, 1.6, 2.0, 1.6, .8], rgb("a8683a"), 6, n=8)
    for a, b, c in ((0, 0, 0), (.9, .5, .3), (-.8, .6, -.2)): m.ball(x + s * a - u * (b - .3) + R.VIEW * .9, (2.3, 2.2, 2.2), rgb("9a96a4") if a <= 0 else rgb("b6b2be"), 4, n=7)

GUNS = ["port", "port_low", "hurt", "butt", "gun_low"]
SETS = {"matchlock": (gun, GUNS + ["fire", "reload"]), "scatter": (gun, ["port", "port_low", "hurt", "butt", "blast", "hip", "prime"]), "crossbow": (crossbow, GUNS + ["loose", "span"]),
    "bow": (bow, ["breathe", "stride", "prowl", "crouch", "hurt", "drawbow", "bow_low", "twin_l"]), "sling": (sling, ["breathe", "stride", "prowl", "crouch", "hurt", "whirl", "throw", "lob", "chop"])}


# ---------- съёмка ----------

def world(d, off):
    """куда в мире смотрит ствол, чтобы на экране он шёл ровно к прицелу"""
    a = radians(SCREEN[d] + off); k = LEN[d]; near = -1 if d in ("ne", "up") else (0 if d == "right" else 1)
    return v3(cos(a) * k, 0, 0) + R.UP * sin(a) * k + R.VIEW * near * (1 - k * k) ** .5

def shoot(v, n, c, ids, f):
    A_ = R.shoot(v, np.clip(c, 0, 1), f, 1, 1)[0][0]; B = R.shoot(v, np.stack([(n @ R.LIGHT) * .5 + .5, ids / 16.0, (v @ R.VIEW) / R.DEEP + .5], 1), f, 1, 1)[0][0]
    return A_, B, R.shoot(v, np.stack([n[:, 0] * .5 + .5, (n @ R.UP) * .5 + .5, ids * 0.0], 1), f, 1, 1)[0][0]

def depth(q): return np.where(q[..., 3] > .5, (q[..., 2] - .5) * R.DEEP, -999.0)
bodies = {}
def bare(move, k, d):
    """глубина вора в этом кадре: чем он закрывает оружие"""
    if (move, k, d) not in bodies:
        name = R.OTHER.get(move, move) if d in SWAP else move
        mesh, g, face = R.sculpt(moves.pose(name, k)); mesh, g, face = R.mirror(mesh, g, face) if d in SWAP else (mesh, g, face)
        q = R.turning(move, k, d, R.DIRS[d]); v, n, c, ids, f = mesh; shots = shoot(v @ q.T, n @ q.T, c, ids, f); S.last.clear()
        bodies[move, k, d] = depth(shots[1]), shots, face, q
    return bodies[move, k, d]

def grow(z):
    g = z.copy()
    for ax, s in ((0, 1), (0, -1), (1, 1), (1, -1)): g = np.maximum(g, np.roll(z, s, ax))
    return g

def take(weapon, move, k, d, off):
    n = moves.FRAMES[move]; t = k / max(1, n - 1); name = R.OTHER.get(move, move) if d in SWAP else move
    p = moves.pose(name, k); mesh, r, face = R.sculpt(p); l = face["tip"][0]; q = R.turning(move, k, d, R.DIRS[d]); flip = v3(-1, 1, 1) if d in SWAP else v3(1, 1, 1)
    aim = (q.T @ world(d, off)) * flip; m = Mesh(); m.extra = []; m.view = (q.T @ R.VIEW) * flip
    SETS[weapon][0](weapon, m, move, t, p, r, l, aim, k)
    boxes = m.extra + ([m.done()] if m.k else []); at = 0; out = [[], [], [], [], []]
    for v, nn, c, ids, f in boxes:
        for b, x in zip(out, (v, nn, c, ids, f + at)): b.append(x)
        at += len(v)
    v, nn, c, ids, f = (np.concatenate(x) for x in out); shots = shoot((v * flip) @ q.T, (nn * flip) @ q.T, c, ids, f); S.last.clear()
    art, map_ = R.picture(shots[0], shots[1], None, None, shots[2]); z = grow(depth(shots[1])); hide = bare(move, k, d)[0] > z + .15
    art[hide] = 0; map_[hide] = 0
    return art, map_

def crop(art, map_):
    ys, xs = np.where(art[..., 3] > .5)
    if not len(ys): return None
    y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    return art[y0:y1, x0:x1], map_[y0:y1, x0:x1], x0 - (CW - 62) // 2, y0 - (CH - 60)

R_GROUND = 5.0
R.setup(CW, CH, R_GROUND)                             # подошва на той же высоте от низа, что и у вора; низ клеток совпадает

def sheet(folder, weapon, move, ks):
    """лист для глаз: вор вместе с оружием, стороны строками"""
    ks = [k for k in ks if k < moves.FRAMES[move]]; big = np.zeros((5 * CH, len(ks) * CW, 4)); big[..., :3] = rgb("7a6248"); big[..., 3] = 1
    for row, d in enumerate(R.DIRS):
        for col, k in enumerate(ks):
            z, shots, face, q = bare(move, k, d); man = R.picture(shots[0], shots[1], face, q, shots[2])[0]; art, _ = take(weapon, move, k, d, 0)
            for px in (man, art): on = px[..., 3] > .5; big[row * CH:(row + 1) * CH, col * CW:(col + 1) * CW][on] = px[on]
    im = Image.fromarray((np.clip(big, 0, 1) * 255).astype(np.uint8)).convert("RGB"); im.save(os.path.join(folder, "%s_%s.png" % (weapon, move))); print(weapon, move, im.size, flush=True)

def pack(folder, weapon, only):
    sprites = []; table = {}
    for move in SETS[weapon][1]:
        if only and move not in only: continue
        n = moves.FRAMES[move]
        for row, d in enumerate(R.DIRS):
            for k in range(n):
                far = aimed(move, k / max(1, n - 1)) > .02
                for o, off in enumerate(OFFS):
                    if off and not far: continue
                    q = crop(*take(weapon, move, k, d, off))
                    if q is not None: sprites.append((q[0].shape[0], q[0].shape[1], move, (row * n + k) * (5 if move in AIMED else 1) + (o if move in AIMED else 0), q))
        print(weapon, move, len(sprites), flush=True)
    sprites.sort(key=lambda s: (-s[0], -s[1])); W = 1024; x = y = tall = 0; spots = []; seen = {}
    for h, w, move, i, q in sprites:
        key = (np.round(q[0] * 255).astype(np.uint8).tobytes(), h)
        if key not in seen:
            if x + w > W: x = 0; y += tall; tall = 0
            seen[key] = (x, y); tall = max(tall, h); spots.append((x, y, q)); x += w
        size = moves.FRAMES[move] * 5 * (5 if move in AIMED else 1); table.setdefault(move, [0] * size * 6)[i * 6:i * 6 + 6] = [*seen[key], w, h, int(q[2]), int(q[3])]
    H = y + tall; art = np.zeros((H, W, 4), np.uint8); nm = np.zeros((H, W, 4), np.uint8)
    for x, y, q in spots:
        h, w = q[0].shape[:2]; art[y:y + h, x:x + w] = np.round(np.clip(q[0], 0, 1) * 51) * 5; nm[y:y + h, x:x + w] = np.clip(q[1], 0, 1) * 255 + .5
    Image.fromarray(np.vstack([art, nm])).save(os.path.join(folder, weapon + ".webp"), lossless=True, quality=100, method=6)
    with open(os.path.join(folder, weapon + ".gd"), "w") as f:
        f.write("extends RefCounted\n# Где в %s.webp лежит кадр: x, y, ширина, высота и сдвиг от клетки вора. Порядок: сторона, кадр, поворот прицела. Пишет tools/blender/hold.py.\nstatic var AT := {\n" % weapon)
        for k in sorted(table): f.write('\t"%s": PackedInt32Array([%s]),\n' % (k, ",".join(str(v) for v in table[k])))
        f.write("}\n")
    print("DONE", weapon, len(sprites), "из них разных", len(spots), art.shape, flush=True)

if __name__ == "__main__":
    folder = argv[0]; look = [a for a in argv[1:] if a.startswith("--look")]; os.makedirs(folder, exist_ok=True)
    for a in [a for a in argv[1:] if not a.startswith("--")] or list(SETS):
        w, _, mv = a.partition(":")
        if look:
            for move in [mv] if mv else SETS[w][1]: n = moves.FRAMES[move]; sheet(folder, w, move, [int(x) for x in look[0][7:].split(",")] if "=" in look[0] else sorted({round(i * (n - 1) / 8) for i in range(9)}))
        else: pack(folder, w, [mv] if mv else None)
