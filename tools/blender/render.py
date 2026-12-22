# blender --background --factory-startup --python render.py -- <папка> <движение> [движение…]
# Рисует движение с пяти сторон и раскладывает в полосу 62×60: строки — стороны, столбцы — кадры.
import bpy, sys, os, json, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import body, moves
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
look = names.pop(0)[7:] if names and names[0].startswith("--look=") else ""     # одежда: на диск идёт только разница с голым вором
tmp = os.path.join(folder, "_%d.png" % os.getpid())

for o in list(bpy.data.objects): bpy.data.objects.remove(o)
sc = bpy.context.scene
sc.render.engine = "BLENDER_WORKBENCH"
sc.render.resolution_x, sc.render.resolution_y, sc.render.resolution_percentage = W, H, 100
sc.render.film_transparent = True
sc.render.filepath = tmp
sc.render.image_settings.file_format = "PNG"; sc.render.image_settings.color_mode = "RGBA"; sc.render.image_settings.color_depth = "16"
sc.display.render_aa = "OFF"
sh = sc.display.shading; sh.light = "FLAT"; sh.color_type = "VERTEX"; sh.show_cavity = sh.show_shadows = sh.show_object_outline = False
sc.view_settings.view_transform = "Raw"; sc.render.dither_intensity = 0
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); sc.collection.objects.link(cam); sc.camera = cam
cam.data.type = "ORTHO"; cam.data.ortho_scale = W; cam.data.clip_end = 400
mid = UP * (H / 2 - GROUND)
cam.location = mid + VIEW * 150
cam.rotation_euler = (radians(90) - TILT, 0, 0)


def spot(p):
    """точка мира → точка картинки"""
    return np.array([W / 2 + p[0], H / 2 - (p - mid).dot(UP)])


PAD = 84                          # клетка с запасом: соседние кадры не задевают друг друга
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
    cam.location = mid + VIEW * 150 + v3((cols - 1) * PAD / 2, 0, 0) - UP * ((rows - 1) * PAD / 2)
    bpy.ops.render.render(write_still=True)
    im = bpy.data.images.load(tmp); im.colorspace_settings.name = "Non-Color"; im.alpha_mode = "CHANNEL_PACKED"
    px = np.empty(w * h * 4, np.float32); im.pixels.foreach_get(px)
    bpy.data.images.remove(im); bpy.data.objects.remove(ob); bpy.data.meshes.remove(me)
    px = px.reshape(h, w, 4)[::-1]; y0, x0 = (PAD - H) // 2, (PAD - W) // 2
    return [[px[r * PAD + y0:r * PAD + y0 + H, q * PAD + x0:q * PAD + x0 + W].copy() for q in range(cols)] for r in range(rows)]

def lit(c, k):
    k = np.asarray(k, float)[..., None]
    return np.where(k < 0, c + (np.array([.13, .07, .21]) - c) * np.minimum(1, -k), c + (np.array([1, .94, .74]) - c) * np.minimum(1, np.maximum(k, 0)))


def picture(base, data, face, R):
    """кадр: цвет + свет ступенями + границы частей + лицо + контур"""
    a = base[..., 3] > .5
    ndl = data[..., 0] * 2 - 1; part = np.where(a, np.round(data[..., 1] * 16), 0); z = np.where(a, (data[..., 2] - .5) * 80, -99)
    # свет ступенями, как в пиксельной рисовке
    k = np.select([ndl > .80, ndl > .42, ndl > .02, ndl > -.35], [.24, .08, -.06, -.24], -.42)
    k = np.where((part == body.HAIRS) & (k > 0), k * .4, k)          # волосы тёмные, без седого блеска
    rgb = lit(base[..., :3], k)
    # граница частей: дальняя сторона темнее
    edge = np.zeros((H, W), bool)
    for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
        q, w = np.roll(z, (dy, dx), (0, 1)), np.roll(part, (dy, dx), (0, 1))
        edge |= a & (w > 0) & (((w != part) & (q > z + .9)) | (q > z + 4.0))
    rgb = np.where(edge[..., None], lit(rgb, np.full((H, W), -.52)), rgb)
    img = np.dstack([np.clip(rgb, 0, 1), a.astype(float)])
    if face: features(img, face, R, z, a)
    # общий контур своим тёмным оттенком
    res = img.copy(); free = ~a
    for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        q = np.zeros_like(img); ys, xs = slice(max(0, -dy), H - max(0, dy)), slice(max(0, -dx), W - max(0, dx))
        q[ys, xs] = img[slice(max(0, dy), H - max(0, -dy)), slice(max(0, dx), W - max(0, -dx))]
        hit = free & (q[..., 3] > .5)
        res[hit, :3] = lit(q[hit, :3], np.full(hit.sum(), -.74)); res[hit, 3] = 1; free &= ~hit
    return res

def features(img, face, R, z, a):
    """глаза, нос и рот ставятся точками поверх модели: так лицо читается"""
    def put(x, y, c):
        if 0 <= x < W and 0 <= y < H and a[y, x]: img[y, x, :3] = c
    turn = R @ face["nose"][1]
    side = -turn[1] < .45
    for p, d in face["eyes"]:
        p, d = R @ p, R @ d
        if d.dot(VIEW) < .2: continue
        x, y = np.floor(spot(p)).astype(int)
        if not (0 <= x < W and 0 <= y < H) or z[y, x] > p.dot(VIEW) + 3.0: continue
        for i in range(-1, 2): put(x + i, y - 4, body.HAIR)
        if face["blink"]:
            for i in range(-1, 2): put(x + i, y, body.INK)
            continue
        look = 1 if turn[0] > .3 else 0
        for i in range(-1, 2):
            for j in range(-2, 2): put(x + i, y + j, body.INK)
        put(x + (-1 if look else (1 if p[0] < turn[0] * 9 else -1)), y, np.array([.95, .9, .82])); put(x + (-1 if look else (1 if p[0] < turn[0] * 9 else -1)), y - 1, np.array([.95, .9, .82]))
        put(x, y, body.rgb("3f8f7c")); put(x, y + 1, body.rgb("5cc0a4")); put(x, y - 1, np.array([1, .96, .85]))
    if turn.dot(VIEW) > .1:
        x, y = np.floor(spot(R @ face["mouth"][0])).astype(int)
        for i in range(-1 if not side else 0, 2): put(x + i, y, body.lit_mouth)


body.lit_mouth = body.rgb("8a4638")
# полосы одного движения друг под другом: весь вор (5 сторон), без ног (5), у походок ещё одни ноги (5)
KINDS = {"full": lambda i: i > 0, "upper": lambda i: ~np.isin(i, body.LEGS), "feet": lambda i: np.isin(i, body.LEGS)}
OTHER = {"slash": "return_cut", "return_cut": "slash"}
def mirror(mesh, grip, face):
    m = v3(-1, 1, 1); v, n, c, ids, f = mesh
    return (v * m, n * m, c, ids, f), grip * m, {k: ([(a * m, b * m) for a, b in x] if k == "eyes" else ((x[0] * m, x[1] * m) if k != "blink" else x)) for k, x in face.items()}

for name in names:
    n = moves.FRAMES[name]; grips = {}; cells = {}
    parts = [[], [], [], [], []]; at = 0
    for fr in range(n):
        # лицом к нам оружие держит та рука, что справа на экране: поза зеркальная, а удар берём встречный
        plain = body.build(moves.pose(name, fr), look); swap = mirror(*body.build(moves.pose(OTHER.get(name, name), fr), look))
        for row, (d, yaw) in enumerate(DIRS.items()):
            (v, nn, c, ids, f), grip, face = swap if d in ("down", "se") else plain
            if name == "die" and fr: yaw = 90 if fr == 2 else (yaw + 90) / 2      # лежит всегда боком к нам
            R = rz(radians(yaw)); cells[row, fr] = (face, R)
            v2, n2 = v @ R.T, nn @ R.T
            shift = v3(fr * PAD, 0, 0) - UP * row * PAD
            for box, x in zip(parts, (v2 + shift, c, np.stack([(n2 @ LIGHT) * .5 + .5, ids / 16.0, (v2 @ VIEW) / 80 + .5], 1), ids, f + at)): box.append(x)
            at += len(v)
            grips.setdefault(d, []).append([int(q) for q in np.floor(spot(R @ grip))])
    v, c, data, ids, f = (np.concatenate(x) for x in parts)
    strips = []
    for kind in ("full", "upper", "feet")[:3 if name in ("stride", "prowl", "dash") else 2]:
        g = f[KINDS[kind](ids)[f[:, 0]]]
        A, B = shoot(v, np.clip(c, 0, 1), g, 5, n), shoot(v, data, g, 5, n)
        for r in range(5):
            strips.append(np.hstack([picture(A[r][q], B[r][q], cells[r, q][0] if kind != "feet" else None, cells[r, q][1]) for q in range(n)]))
    px = np.vstack(strips); h, w, _ = px.shape
    if look:
        was = bpy.data.images.load(os.path.join(folder, name + ".png")); was.colorspace_settings.name = "Non-Color"; was.alpha_mode = "CHANNEL_PACKED"
        q = np.empty(w * h * 4, np.float32); was.pixels.foreach_get(q); q = q.reshape(h, w, 4)[::-1]; bpy.data.images.remove(was)
        px = np.round(px * 42) / 42                                # меньше оттенков: файл легче
        same = (np.abs(px - q) < .02).all(-1); gone = (q[..., 3] > .5) & (px[..., 3] < .5)
        px[same] = 0; px[gone] = (0, 0, 0, .1)                    # почти прозрачное значит «стереть»
        folder_out = os.path.join(folder, look); os.makedirs(folder_out, exist_ok=True)
    else: folder_out = folder
    im = bpy.data.images.new(name, w, h, alpha=True); im.colorspace_settings.name = "Non-Color"; im.alpha_mode = "CHANNEL_PACKED"
    im.pixels.foreach_set(px[::-1].astype(np.float32).ravel()); im.filepath_raw = os.path.join(folder_out, name + ".png"); im.file_format = "PNG"; im.save()
    bpy.data.images.remove(im)
    if not look: json.dump(grips, open(os.path.join(folder, name + ".json"), "w"))
    print("DONE", name, flush=True)
if os.path.exists(tmp): os.remove(tmp)
