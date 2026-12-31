# blender --background --factory-startup --python render.py -- <папка> <движение> [движение…]
# Рисует движение с пяти сторон и раскладывает в полосу 62×60: строки — стороны, столбцы — кадры.
import bpy, sys, os, json, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import body, moves, face as mug
from body import rz, unit, v3
from math import sin, cos, radians

W, H = 62, 60
DIRS = {"down": 0, "se": 45, "right": 90, "ne": 135, "up": 180}
TILT = radians(17)
GROUND = 5.0                      # подошва на столько точек выше низа картинки
VIEW = v3(0, -cos(TILT), sin(TILT))           # от вора к камере
UP = v3(0, sin(TILT), cos(TILT))
LIGHT = unit(v3(-0.55, -0.55, 0.72))
out = sys.argv[sys.argv.index("--") + 1:]
folder, names = out[0], out[1:]
if names and names[0].startswith("--dress="): body.dress(names.pop(0)[8:])           # наряд по сюжету: другие ткани (dress.py)
look = names.pop(0)[7:] if names and names[0].startswith("--look=") else ""     # одежда: на диск идёт только разница с голым вором
torch = bool(names) and names[0] == "--torch" and bool(names.pop(0))              # факел в левой руке: разница с тем же вором без факела, папка look_torch
whole = bool(names) and names[0] == "--full" and bool(names.pop(0))                 # одетый вор целиком в папку full_look: нужен, чтобы снять к нему факел
mine = False; who = names.pop(0)[6:] if names and names[0].startswith("--who=") else ""         # житель из people.py: полные кадры в папку с его именем
if who:
    import people; mine = who.startswith("as_")      # вор в чужой одежде: лицо рисуем как вору
    folder = os.path.join(folder, who); os.makedirs(folder, exist_ok=True)
    names = names or people.MOVES[who] or [n for n in moves.FRAMES if n != "idle" and n not in moves.EXTRA]      # без списка — всё, что ему нужно
CALM = {"stride": "stroll"}                                                        # вор бегает, житель ходит
sculpt = (lambda p: people.build(p, who)) if who else (lambda p: body.build(dict(p, torch=torch), look))
tmp = os.path.join(folder, "_%d.png" % os.getpid())

for o in list(bpy.data.objects): bpy.data.objects.remove(o)
sc = bpy.context.scene
sc.render.engine = "BLENDER_WORKBENCH"
sc.render.resolution_percentage = 100
sc.render.film_transparent = True
sc.render.filepath = tmp
sc.render.image_settings.file_format = "PNG"; sc.render.image_settings.color_mode = "RGBA"; sc.render.image_settings.color_depth = "16"
sc.display.render_aa = "OFF"
sh = sc.display.shading; sh.light = "FLAT"; sh.color_type = "VERTEX"; sh.show_cavity = sh.show_shadows = sh.show_object_outline = False
sc.view_settings.view_transform = "Raw"; sc.render.dither_intensity = 0
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); sc.collection.objects.link(cam); sc.camera = cam
cam.data.type = "ORTHO"; cam.data.clip_end = 1200
cam.rotation_euler = (radians(90) - TILT, 0, 0)

def setup(w, h, ground):
    """размер кадра: у людей 62×60, у чудищ и домов свой"""
    global W, H, mid, PAD, DEEP
    W, H = w, h; mid = UP * (h / 2 - ground); PAD = max(84, max(w, h) + 22); DEEP = 80 if h == 60 else 4.0 * max(w, h)      # DEEP — размах глубины
setup(W, H, GROUND)


def spot(p):
    """точка мира → точка картинки"""
    return np.array([W / 2 + p[0], H / 2 - (p - mid).dot(UP)])


# клетка PAD с запасом: соседние кадры не задевают друг друга
def shoot(v, col, f, rows, cols):
    """всё движение снимается разом: клетки разнесены в плоскости экрана"""
    me = bpy.data.meshes.new("m"); me.vertices.add(len(v)); me.vertices.foreach_set("co", v.astype(np.float32).ravel())
    me.loops.add(f.size); me.loops.foreach_set("vertex_index", f.astype(np.int32).ravel())
    me.polygons.add(len(f)); me.polygons.foreach_set("loop_start", np.arange(0, f.size, 4, dtype=np.int32))
    me.update(calc_edges=True)
    at = me.color_attributes.new("c", "FLOAT_COLOR", "POINT")
    at.data.foreach_set("color", np.hstack([col, np.ones((len(col), 1))]).astype(np.float32).ravel())
    me.color_attributes.active_color = at
    ob = bpy.data.objects.new("m", me); sc.collection.objects.link(ob)
    w, h = cols * PAD, rows * PAD
    sc.render.resolution_x, sc.render.resolution_y = w, h
    cam.data.sensor_fit = "HORIZONTAL"; cam.data.ortho_scale = w
    cam.location = mid + VIEW * 500 + v3((cols - 1) * PAD / 2, 0, 0) - UP * ((rows - 1) * PAD / 2)
    bpy.ops.render.render(write_still=True)
    im = bpy.data.images.load(tmp); im.colorspace_settings.name = "Non-Color"; im.alpha_mode = "CHANNEL_PACKED"
    px = np.empty(w * h * 4, np.float32); im.pixels.foreach_get(px)
    bpy.data.images.remove(im); bpy.data.objects.remove(ob); bpy.data.meshes.remove(me)
    px = px.reshape(h, w, 4)[::-1]; y0, x0 = (PAD - H) // 2, (PAD - W) // 2
    return [[px[r * PAD + y0:r * PAD + y0 + H, q * PAD + x0:q * PAD + x0 + W].copy() for q in range(cols)] for r in range(rows)]

def lit(c, k):
    k = np.asarray(k, float)[..., None]
    return np.where(k < 0, c + (np.array([.13, .07, .21]) - c) * np.minimum(1, -k), c + (np.array([1, .94, .74]) - c) * np.minimum(1, np.maximum(k, 0)))


LEVELS = (.24, .08, -.06, -.24, -.42)
def picture(base, data, face, R, turn=None, loc=None):
    """кадр: цвет + свет ступенями + границы частей + лицо + контур. turn — нормали: тогда рядом вернётся карта для живого света"""
    a = base[..., 3] > .5
    ndl = data[..., 0] * 2 - 1; part = np.where(a, np.round(data[..., 1] * 16), 0); z = np.where(a, (data[..., 2] - .5) * DEEP, -999)
    # свет ступенями, как в пиксельной рисовке
    step = np.select([ndl > .80, ndl > .42, ndl > .02, ndl > -.35], [0, 1, 2, 3], 4)
    if loc is not None: base, step, turn = mug.paint(base, step, part, loc, turn, face, R, spot, UP, LIGHT)      # лицо вора: пряди, уши, складки шарфа
    k = np.array(LEVELS)[step]
    k = np.where((part == body.HAIRS) & (k > 0), k * .4, k)          # волосы тёмные, без седого блеска
    k = np.where(part == 15, .1, k)                                 # 15 — светится само
    rgb = lit(base[..., :3], k)
    # граница частей: дальняя сторона темнее
    edge = np.zeros((H, W), bool)
    for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
        q, w = np.roll(z, (dy, dx), (0, 1)), np.roll(part, (dy, dx), (0, 1))
        edge |= a & (w > 0) & (((w != part) & (q > z + .9)) | (q > z + 4.0))
    rgb = np.where(edge[..., None], lit(rgb, np.full((H, W), -.52)), rgb)
    img = np.dstack([np.clip(rgb, 0, 1), a.astype(float)])
    bare = img.copy()
    if loc is not None and face and "loc" in face: mug.features(img, face, R, z, a, part, spot, VIEW, W, H)
    elif face: features(img, face, R, z, a, part)
    # общий контур своим тёмным оттенком
    res = img.copy(); free = ~a
    for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        q = np.zeros_like(img); ys, xs = slice(max(0, -dy), H - max(0, dy)), slice(max(0, -dx), W - max(0, dx))
        q[ys, xs] = img[slice(max(0, dy), H - max(0, -dy)), slice(max(0, dx), W - max(0, -dx))]
        hit = free & (q[..., 3] > .5)
        dark = np.full((H, W), -.74)
        if loc is not None: dark[ys, xs] = np.where(np.isin(part, (body.HEAD, body.HAIRS)), -.93, -.74)[slice(max(0, dy), H - max(0, -dy)), slice(max(0, dx), W - max(0, -dx))]
        res[hit, :3] = lit(q[hit, :3], dark[hit]); res[hit, 3] = 1; free &= ~hit
    if turn is None: return res
    # нормаль в красном и зелёном, в синем номер ступени, что уже лежит в цвете: шейдер снимет её и положит свою
    code = np.where(part == body.HAIRS, 6, 1) + step
    code = np.where(a & (part != 15) & ~edge & (np.abs(img - bare).max(-1) < .01), code, 0)
    n = np.round(np.clip(turn[..., :2], 0, 1) * 31) / 31
    return res, np.dstack([np.where((code > 0)[..., None], n, .5), code * 16 / 255, (res[..., 3] > .5).astype(float)])

def features(img, face, R, z, a, part):
    """глаза, нос и рот ставятся точками поверх модели: так лицо читается"""
    def put(x, y, c):
        if 0 <= x < W and 0 <= y < H and a[y, x]: img[y, x, :3] = c
    turn = R @ face["nose"][1]
    side = -turn[1] < .45
    for p, d in face["eyes"]:
        p, d = R @ p, R @ d
        if d.dot(VIEW) < .12: continue
        x, y = np.floor(spot(p)).astype(int)
        if not (0 <= x < W and 0 <= y < H) or z[y, x] > p.dot(VIEW) + (3.0 if part[y, x] != body.HEAD else 6.5): continue      # свой нос и щека глаз не прячут: иначе дальний мигает от кадра к кадру
        inner = 1 if p[0] < turn[0] * 9 else -1; brow = face.get("brow", body.HAIR); mood = face.get("mood", 0)
        for i in range(-1, 2): put(x + i, y - 4 + (1 if mood and i == inner else 0), brow)
        if mood == 2:
            for i in range(-1, 2): put(x + i, y - 5 + (1 if i == inner else 0), brow)
        if face.get("lash"): put(x - 2 * inner, y - 2, body.INK)
        if face["blink"]:
            for i in range(-1, 2): put(x + i - (1 if side else 0), y + (1 if side else 0), body.INK)       # в профиль ресницы отходят от края лица, а то сольются с контуром
            continue
        look = 1 if turn[0] > .3 else 0
        for i in range(-1, 2):
            for j in range(-2, 2): put(x + i, y + j, body.INK)
        put(x + (-1 if look else (1 if p[0] < turn[0] * 9 else -1)), y, np.array([.95, .9, .82])); put(x + (-1 if look else (1 if p[0] < turn[0] * 9 else -1)), y - 1, np.array([.95, .9, .82]))
        put(x, y, face.get("iris", body.rgb("3f8f7c"))); put(x, y + 1, body.rgb("5cc0a4") if "iris" not in face else lit(face["iris"], .25)); put(x, y - 1, np.array([1, .96, .85]))
    if face.get("tear") is not None:                                # слёзы: по капле на щеке, катятся вниз
        for q, (p, d) in enumerate(face["eyes"]):
            p, d = R @ p, R @ d
            if d.dot(VIEW) < .12: continue
            x, y = np.floor(spot(p)).astype(int); at = (face["tear"] + .5 * q) % 1.0; drop = int(1 + at * 5)
            for i in range(1, drop + 1):
                if 0 <= x < W and 0 <= y + i < H and part[y + i, x] == body.HEAD: put(x, y + i, np.array([.55, .80, .95]) if i < drop else np.array([.90, .98, 1.0]))
    if face.get("gape") and turn.dot(VIEW) > .1:                    # хохочет во весь рот
        x, y = np.floor(spot(R @ face["mouth"][0])).astype(int)
        for i in range(-2 if not side else 0, 3):
            for j in range(0, 1 + face["gape"]): put(x + i, y + j, np.array([.96, .92, .86]) if j == 0 and abs(i) < 2 else body.rgb("5a1c22"))
        return
    if turn.dot(VIEW) > .1 and face.get("lips", True) is not None:
        x, y = np.floor(spot(R @ face["mouth"][0])).astype(int)
        # рот не красим по платку и рукам: под ртом всегда виден подбородок
        y = next((q for q in range(y, y - 4, -1) if 0 <= q < H - 1 and 0 <= x < W and part[q, x] in (body.HEAD, body.HAIRS) and part[q + 1, x] in (body.HEAD, body.HAIRS)), None)
        if y is not None:
            for i in range(-1 if not side else 0, 2): put(x + i, y, face.get("lips", body.lit_mouth))


body.lit_mouth = body.rgb("8a4638")
# полосы одного движения друг под другом: весь вор (5 сторон), без ног (5), у походок ещё одни ноги (5)
KINDS = {"full": lambda i: i > 0, "upper": lambda i: ~np.isin(i, body.LEGS), "feet": lambda i: np.isin(i, body.LEGS), "arms": lambda i: np.isin(i, (body.ARM_R, body.ARM_L))}
OTHER = {"slash": "return_cut", "return_cut": "slash", "wallrun_l": "wallrun_r", "wallrun_r": "wallrun_l", "em_cut": "em_back", "em_back": "em_cut"}
def mirror(mesh, grip, face):
    m = v3(-1, 1, 1); v, n, c, ids, f = mesh
    return (v * m, n * m, c, ids, f), grip * m, {k: ([(a * m, b * m) for a, b in x] if k == "eyes" else ((x[0] * m, x[1] * m) if k in ("nose", "mouth", "tip", "head", "side") else x)) for k, x in face.items()}

def save(px, path):
    h, w, _ = px.shape
    im = bpy.data.images.new("strip", w, h, alpha=True); im.colorspace_settings.name = "Non-Color"; im.alpha_mode = "CHANNEL_PACKED"
    im.pixels.foreach_set(px[::-1].astype(np.float32).ravel()); im.filepath_raw = path; im.file_format = "PNG"; im.save()
    bpy.data.images.remove(im)

def load(path, w, h):
    was = bpy.data.images.load(path); was.colorspace_settings.name = "Non-Color"; was.alpha_mode = "CHANNEL_PACKED"
    q = np.empty(w * h * 4, np.float32); was.pixels.foreach_get(q); bpy.data.images.remove(was)
    return q.reshape(h, w, 4)[::-1]

def turning(name, fr, d, yaw, n=0):
    """как весь человек повёрнут в этом кадре"""
    if name == "die" and fr: yaw = 90 if fr == 2 else (yaw + 90) / 2      # лежит всегда боком к нам
    R = rz(radians(yaw))
    if name in moves.TILT: R = body.ry(moves.TILT[name] * (2 * fr / ((n or moves.FRAMES[name]) - 1) - 1)) @ R      # крен вбок по экрану, ступни на месте
    if name in moves.SPIN: R = rz(moves.turned(name, fr) * (-1 if d in ("down", "se") and name != "spin" else 1)) @ R
    return R

def film(name):
    move = CALM.get(name, name) if who else name
    # людям хватает половины кадров: у ударов 7 из 13, у дыхания 8 из 16
    picks = list(range(0, moves.FRAMES[name], 2 if who and moves.FRAMES[name] in (13, 16) else 1)); n = len(picks); grips = {}; tips = {}; cells = {}
    parts = [[], [], [], [], [], [], []]; at = 0
    for fr, at_frame in enumerate(picks):
        # лицом к нам оружие держит та рука, что справа на экране: поза зеркальная, а удар берём встречный
        plain = sculpt(moves.pose(move, at_frame)); swap = mirror(*sculpt(moves.pose(OTHER.get(move, move), at_frame)))
        for row, (d, yaw) in enumerate(DIRS.items()):
            (v, nn, c, ids, f), grip, face = swap if d in ("down", "se") and name not in moves.KARVON else plain      # тюк и повод всегда в правой: karvon.py
            R = turning(name, fr, d, yaw, n)
            cells[row, fr] = (face, R)
            v2, n2 = v @ R.T, nn @ R.T
            shift = v3(fr * PAD, 0, 0) - UP * row * PAD
            for box, x in zip(parts, (v2 + shift, c, np.stack([(n2 @ LIGHT) * .5 + .5, ids / 16.0, (v2 @ VIEW) / DEEP + .5], 1), ids, f + at, np.stack([n2[:, 0] * .5 + .5, (n2 @ UP) * .5 + .5, face.get("kind", ids * 0.0) / 16.0], 1), face.get("loc", v) / 48.0 + .5)): box.append(x)
            at += len(v)
            grips.setdefault(d, []).append([int(q) for q in np.floor(spot(R @ grip))])
            if torch: tips.setdefault(d, []).append([int(q) for q in np.floor(spot(R @ face["tip"][0]))])
    for row in range(5) if not who or mine else ():                               # лицо вора не прыгает между видами от кадра к кадру
        for q, kind in enumerate(mug.view([(cells[row, k][1] @ cells[row, k][0]["nose"][1])[0] for k in range(n)])): cells[row, q] = (dict(cells[row, q][0], view=kind), cells[row, q][1])
    v, c, data, ids, f, turn, loc = (np.concatenate(x) for x in parts)
    strips = []; turns = []
    for kind in ("full", "arms") if name in moves.HUSH else ("full", "upper", "feet")[:3 if name in ("stride", "prowl", "dash") else 2]:
        g = f[KINDS[kind](ids)[f[:, 0]]]
        A, B, T = shoot(v, np.clip(c, 0, 1), g, 5, n), shoot(v, data, g, 5, n), shoot(v, turn, g, 5, n)
        L = shoot(v, loc, g, 5, n) if not who or mine else None
        for r in range(5):
            both = [picture(A[r][q], B[r][q], cells[r, q][0] if kind not in ("feet", "arms") else None, cells[r, q][1], T[r][q], L[r][q] if L else None) for q in range(n)]
            strips.append(np.hstack([x[0] for x in both])); turns.append(np.hstack([x[1] for x in both]))
    px = np.vstack(strips); nm = np.vstack(turns); h, w, _ = px.shape
    if whole: folder_out = os.path.join(folder, "full_" + look); os.makedirs(folder_out, exist_ok=True)
    elif look or torch:
        home = os.path.join(folder, "full_" + look) if torch and look else folder
        q = load(os.path.join(home, name + ".png"), w, h)
        px = np.round(px * 42) / 42                                # меньше оттенков: файл легче
        same = (np.abs(px - q) < .02).all(-1); gone = (q[..., 3] > .5) & (px[..., 3] < .5)
        px[same] = 0; px[gone] = (0, 0, 0, .1)                    # почти прозрачное значит «стереть»
        q = load(os.path.join(home, name + "_n.png"), w, h)
        nm[(np.abs(nm - q) < .02).all(-1)] = 0; nm[gone] = (0, 0, 0, .1)
        folder_out = os.path.join(folder, look + "_torch" * torch if look else "torch"); os.makedirs(folder_out, exist_ok=True)
    else: folder_out = folder
    if who: px = np.round(px * (42 if mine else 20)) / (42 if mine else 20)
    save(px, os.path.join(folder_out, name + ".png")); save(nm, os.path.join(folder_out, name + "_n.png"))
    if torch: json.dump(tips, open(os.path.join(folder_out, name + ".json"), "w"))
    elif not look and not whole: json.dump(grips, open(os.path.join(folder, name + ".json"), "w"))
    print("DONE", name, flush=True)

for name in names if "--soft" not in sys.argv else (): film(name)
if os.path.exists(tmp): os.remove(tmp)
