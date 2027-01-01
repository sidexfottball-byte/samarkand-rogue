import sys, json, math, random, os
from PIL import Image, ImageDraw, ImageFont
S = sys.argv[1]
sys.path.insert(0, S)
sys.dont_write_bytecode = True
import k_data as D
ART = r"D:\GodotProjects\SamarkandRogue\art\arms"
C = S + r"\k"
W, H, FLOOR, CX, K, TOP = 204, 154, 140, 102, 5, 62
F2 = ImageFont.truetype(r"C:\Windows\Fonts\segoeui.ttf", 20)
SWORD = Image.open(f"{ART}\\sword.webp").convert("RGBA")


def step(table, i):
    v = table[0][1]
    for f, x in table:
        if i >= f: v = x
    return v


def weapon(a):
    """как в pix.gd: ближайший из снятых поворотов, влево — зеркало"""
    n = SWORD.height // 2; turns = SWORD.width // n
    left = math.cos(a) < -0.01
    b = (math.pi - a if left else a)
    b = (b + math.pi) % (2 * math.pi) - math.pi
    k = max(0, min(turns - 1, round((b / math.pi + 0.5) * (turns - 1))))
    im = SWORD.crop((k * n, 0, k * n + n, n))
    return im.transpose(Image.FLIP_LEFT_RIGHT) if left else im


REACH = weapon(0.0).getbbox()[2] - weapon(0.0).width / 2


def put(canvas, im, x, y):
    canvas.alpha_composite(im, (int(round(x - im.width / 2)), int(round(y - im.height / 2))))


def fist(d, x, y):
    x, y = int(round(x)), int(round(y))
    d.rectangle([x - 1, y - 2, x + 1, y + 2], fill=(60, 36, 40, 255))
    d.rectangle([x - 2, y - 1, x + 2, y + 1], fill=(60, 36, 40, 255))
    d.rectangle([x - 1, y - 1, x + 1, y + 1], fill=(230, 161, 108, 255))


class Show:
    def __init__(self, c):
        self.c = c; self.id = c["id"]; self.N = D.frames(self.id); self.L = D.length(self.id)
        for k in ("flip", "ground", "clash", "hilt", "low", "lines", "thrust", "parry", "ethrust", "spin"): c.setdefault(k, [])
        c.setdefault("freeze", {})
        self.sheet = {"h": Image.open(f"{C}\\{self.id}_h.png").convert("RGBA"), "e": Image.open(f"{C}\\guard\\{self.id}_e.png").convert("RGBA")}
        self.grip = {"h": json.load(open(f"{C}\\{self.id}_h.json")), "e": json.load(open(f"{C}\\guard\\{self.id}_e.json"))}
        self.mid = [(p[0] + p[2]) / 2 for p in (self.raw(i) for i in range(self.L + 1))]
        if c.get("second"):
            self.sheet["f"] = Image.open(f"{C}\\guard\\{self.id}_f.png").convert("RGBA")
            self.grip["f"] = json.load(open(f"{C}\\guard\\{self.id}_f.json"))
            trio = [(self.raw(i)[0], self.raw(i)[2], D.curve(c["pos2"], i)[0]) for i in range(self.L + 1)]
            self.mid = [(min(t) + max(t)) / 2 for t in trio]
        # выбитая сабля: вылетает сразу вверх и в сторону, падает подальше от обоих
        f0 = c["drop"] // 2
        _, _, _, x, y, a, _ = self.actor(f0, "e")
        x0 = x + self.cam(c["drop"])
        path, vy = [], -7.4
        while y < FLOOR - 15 and len(path) < 90:
            path.append((y, a)); y += vy; vy += .95; a += 1.15
        path.append((FLOOR - 15, math.radians(78)))
        if c["toss"] > 0:                                                       # за голову стражника
            end = CX + self.raw(self.L)[2] - step(c["face_e"], self.L) * (c["toss"] if c["toss"] > 1 else 52 if c["flip"] and c["flip"][-1][1] > 0 else 38)
        else:                                                                    # за спину вора
            end = CX + self.raw(self.L)[0] - step(c["face_h"], self.L) * 44
        if c.get("toss_at") is not None: end = CX + c["toss_at"]
        n = max(1, len(path) - 1)
        self.fly = [(x0 + (end - x0) * (1 - (1 - k / n) ** 2), py, pa) for k, (py, pa) in enumerate(path)]

    def fall2(self):
        """сабля второго стражника вылетает от удара"""
        c = self.c; f0 = c["drop2"] // 2
        _, _, _, x, y, a, _ = self.actor(f0, "f")
        x0 = x + self.cam(c["drop2"])
        path, vy = [], -7.4
        while y < FLOOR - 15 and len(path) < 90:
            path.append((y, a)); y += vy; vy += .95; a += 1.15
        path.append((FLOOR - 15, math.radians(102)))
        end = CX + D.curve(c["pos2"], self.L)[0] + c["f_side"] * 28
        n = max(1, len(path) - 1)
        return [(x0 + (end - x0) * (1 - (1 - k / n) ** 2), py, pa) for k, (py, pa) in enumerate(path)]

    def pos2(self, i):
        x, y = D.curve(self.c["pos2"], i)
        return x - self.cam(i), y

    def raw(self, i):
        hx, hy, ex, ey = D.curve(self.c["pos"], i)
        for s, e, high in self.c["hop"]:
            if s < i < e: hy += high * math.sin(math.pi * (i - s) / (e - s))
        return hx, hy, ex + self.c["gap"] * max(-1.0, min(1.0, (ex - hx) / 16.0)), ey

    def cam(self, i):
        near = self.mid[max(0, int(i) - 24):int(i) + 25]
        return sum(near) / len(near)

    def pos(self, i):
        hx, hy, ex, ey = self.raw(i); c = self.cam(i)
        return hx - c, hy, ex - c, ey

    def face(self, i, who):
        """кто куда смотрит. Разворот не щелчком, а через бок и лицо: (вид, зеркало, доля разворота или None)"""
        table = self.c.get("face_" + who, [(0, -1)])
        if self.c.get("grip"):
            turn = math.radians(D.yaw(self.id, who, i)); away = who == "e" or (who == "f" and self.c.get("f_side", 1) > 0)
            k = int(round(turn / (math.pi / 4))) % 8
            if k == 0: return "right", away, None
            view, left = (("right", False), ("se", False), ("down", False), ("se", True), ("right", True), ("ne", True), ("up", False), ("ne", False))[k]
            return view, left != (away and view != "down" and view != "up"), ("spin", turn, away)
        for s, e, w in self.c["spin"]:                                          # оборот на месте: восемь видов по кругу
            if w == who and s <= i < e:
                u = (i - s) / (e - s); turn = 2 * math.pi * (u * .6 + u * u * (3 - 2 * u) * .4)
                view, left = (("right", False), ("se", False), ("down", False), ("se", True), ("right", True), ("ne", True), ("up", False), ("ne", False))[int(round(turn / (math.pi / 4))) % 8]
                away = step(table, i) < 0
                return view, left != (away and view != "down" and view != "up"), ("spin", turn, away)
        for (_, a), (t, b) in zip(table, table[1:]):
            if a != b and t - 6 <= i < t + 6:
                share = (i - t + 6) / 12.0
                if i - t < -2: return "se", a < 0, (share, a, b)
                if i - t < 2: return "down", False, (share, a, b)
                return "se", b < 0, (share, a, b)
        return "right", step(table, i) < 0, None

    def angle(self, i, who):
        a = math.radians(D.vals(self.id, who, i)[9])
        if who == "h" and self.c.get("absolute"): return a
        _, left, turn = self.face(i, who)
        if turn is None:
            return math.pi - a if left else a
        if turn[0] == "spin":                                                   # клинок обходит тело по кругу вместе с ним
            _, yaw, away = turn
            b = math.atan2(math.sin(a) + .45 * math.cos(a) * math.sin(yaw), math.cos(a) * math.cos(yaw))
            return math.pi - b if away else b
        share, old, new = turn                                                   # клинок переходит на другую сторону плавно, низом
        one = math.pi - a if old < 0 else a
        two = math.pi - a if new < 0 else a
        d = (two - one + math.pi) % (2 * math.pi) - math.pi
        if abs(abs(d) - math.pi) < .6: d = math.pi if math.cos(one) > 0 else -math.pi
        return one + d * share

    def actor(self, f, who):
        i = min(self.L, f * 2); hx, hy, ex, ey = self.pos(i)
        view, left, _ = self.face(i, who)
        x, y = (hx, hy) if who == "h" else (ex, ey) if who == "e" else self.pos2(i)
        x0 = int(round(CX + x - 31)); y0 = int(round(FLOOR - 55 - y))
        if self.c.get("grip"):
            turn = math.remainder(D.flip(self.id, who, i), 2 * math.pi)
            if abs(turn) > .02:
                x0 += int(round((3 if who == "h" else 12) * math.sin(turn) * (-1 if left else 1)))
                box = self.body(f, who, left).getchannel("A").point(lambda v: 255 if v > 128 else 0).getbbox()
                if box and abs(turn) > .35: y0 += int(round((56 - box[3]) * (1 - D.ease(y / 9.0))))
        g = self.grip[who][view][f]
        gx = x0 + (61 - g[0] if left else g[0]); gy = y0 + g[1]
        a = self.angle(i, who)
        if gy + math.sin(a) * REACH > FLOOR + 1:                                 # клинок не уходит под пол, а ложится вдоль
            s = max(-1.0, min(1.0, (FLOOR + 1 - gy) / REACH))
            a = math.atan2(s, math.copysign(math.sqrt(1 - s * s), math.cos(a)))
        return x0, y0, left, gx, gy, a, i

    def body(self, f, who, left):
        row = {"down": 0, "se": 60, "right": 120, "ne": 180, "up": 240}[self.face(min(self.L, f * 2), who)[0]]
        im = self.sheet[who].crop((f * 62, row, f * 62 + 62, row + 60))
        return im.transpose(Image.FLIP_LEFT_RIGHT) if left else im

    def tip(self, f):
        _, _, _, gx, gy, a, _ = self.actor(f, "h")
        return (gx, gy), (gx + math.cos(a) * REACH, gy + math.sin(a) * REACH)

    def foot(self, f):
        """самая передняя точка ног: туда и приходится пинок или колено"""
        x0, y0, left, *_ = self.actor(f, "h")
        al = self.body(f, "h", left).getchannel("A")
        px = [(x, y) for y in range(33, 58) for x in range(62) if al.getpixel((x, y)) > 128]
        far = min(p[0] for p in px) if left else max(p[0] for p in px)
        near = [y for x, y in px if abs(x - far) <= 2]
        return x0 + far, y0 + sum(near) / len(near)

    def where(self, i):
        """куда пришёлся удар"""
        f = min(self.N - 1, i // 2)
        hx, hy, ex, ey = self.pos(i)
        if i in self.c.get("on_f", []): fx, fy = self.pos2(i); return CX + fx - 4 * self.c["f_side"], FLOOR - 20 - fy
        if i in self.c.get("floor_hit", []): return CX + ex, FLOOR - 8
        if i in self.c["clash"] or i in self.c["parry"]:                        # по клинку стражника
            _, _, _, gx, gy, a, _ = self.actor(f, "e"); return gx + math.cos(a) * REACH * .55, gy + math.sin(a) * REACH * .55
        if i in self.c["hilt"]:                                                 # эфесом
            _, _, _, gx, gy, _, _ = self.actor(f, "h"); return gx + 3, gy
        if i in self.c["low"]:                                                  # по ногам
            return CX + ex + 6 * step(self.c["face_e"], i), FLOOR - 6 - ey
        if D.vals(self.id, "h", i)[6] > 9 and i not in self.c.get("blade", []):                                     # ногой
            x, y = self.foot(f); return min(x + 1, CX + ex), y
        h = self.c.get("hide")
        if h and h[0] <= i < h[1]: return CX + ex - 5 * (1 if ex > hx else -1), FLOOR - 19 - ey      # без сабли бьёт телом
        (gx, gy), (tx, ty) = self.tip(f)
        x, y = gx * .3 + tx * .7, gy * .3 + ty * .7
        return max(min(x, CX + max(hx, ex) + 4), CX + min(hx, ex) - 4), min(y, FLOOR - 3)

    def trail(self, im, i):
        """тонкий плавный след клинка: к хвосту сужается и тает"""
        for s, e in self.c["swings"]:
            if not s <= i <= e + 6: continue
            span, pts = 11.0, []
            u = max(float(s), i - span)
            while u <= min(i, e) + 1e-6:
                f = int(u // 2); g = min(self.N - 1, f + 1); w = u / 2 - f
                p, q = self.actor(f, "h"), self.actor(g, "h")
                gx = p[3] + (q[3] - p[3]) * w; gy = p[4] + (q[4] - p[4]) * w
                a = self.angle(u, "h")
                k = max(0.0, 1 - (i - u) / span)
                dx, dy = math.cos(a), math.sin(a)
                out = REACH * 1.02
                pts.append(((gx + dx * out, min(FLOOR, gy + dy * out)), (gx + dx * (out - 1 - 6 * k), min(FLOOR, gy + dy * (out - 1 - 6 * k))), k))
                u += .5
            lay = Image.new("RGBA", (W, H), (0, 0, 0, 0)); d = ImageDraw.Draw(lay)         # один слой: без швов между дольками
            for a, b in zip(pts, pts[1:]):
                d.polygon([a[1], a[0], b[0], b[1]], fill=(226, 246, 255, int(205 * b[2])))
            for a, b in zip(pts, pts[1:]):
                d.line([a[0], b[0]], fill=(255, 255, 255, int(255 * b[2])))
            im.alpha_composite(lay)

    def sickle(self, im, i, cam, front):
        """дуга по полу вокруг вора: дальняя половина за телами, ближняя перед ними"""
        for s, e, rx, ry, *lift in self.c["ground"]:
            if not s <= i <= e + 8: continue
            floor = FLOOR - (lift[0] if lift else 0)                            # с высотой — кольцо вокруг пояса
            cx = CX + D.curve(self.c["pos"], (s + e) // 2)[0] - cam
            head = min(1.0, (i - s) / (e - s)); tail = max(0.0, head - .62) if i <= e else min(head, .38 + (i - e) / 8 * .62)
            lay = Image.new("RGBA", (W, H), (0, 0, 0, 0)); d = ImageDraw.Draw(lay)
            n = 40
            for k in range(n):
                p0, p1 = tail + (head - tail) * k / n, tail + (head - tail) * (k + 1) / n
                th0, th1 = math.pi * (1.25 - 1.5 * p0), math.pi * (1.25 - 1.5 * p1)      # из-за спины через ближнюю сторону вперёд и дальше
                if (math.sin((th0 + th1) / 2) >= 0) != front: continue
                q = (k + 1) / n
                way = step(self.c["face_h"], s); d.line([cx + way * rx * math.cos(th0), floor - 2 + ry * math.sin(th0), cx + way * rx * math.cos(th1), floor - 2 + ry * math.sin(th1)],
                       fill=(255, 250, 222, int(70 + 185 * q)), width=1 + int(q * 2.4))
            im.alpha_composite(lay)

    def frame(self, f):
        c = self.c; i = min(self.L, f * 2); cam = self.cam(i)
        im = Image.new("RGBA", (W, H), (122, 100, 92, 255))
        d = ImageDraw.Draw(im)
        d.rectangle([0, FLOOR - 4, W, H], fill=(176, 144, 112, 255))
        shift = int(round(cam)) % 24
        for x in range(0, W + 48, 24):
            d.line([x - shift, FLOOR - 4, x - shift - 8, H], fill=(160, 128, 100, 255))
        hx, hy, ex, ey = self.pos(i)
        slid = 12.0 * max(0.0, min(1.0, D.curve(c["flip"], i)[0] / 1.5708)) if c["flip"] else 0.0
        feet = [(CX + hx, hy), (CX + ex - slid * step(c["face_e"], i), ey)]
        if c.get("second"): feet.append((CX + self.pos2(i)[0], self.pos2(i)[1]))
        for x, h in feet:
            r = max(5, 11 - h / 8)
            d.ellipse([x - r, FLOOR - 3, x + r, FLOOR + 3], fill=(142, 114, 92, 255))
        self.sickle(im, i, cam, False)
        self.trail(im, i)
        d = ImageDraw.Draw(im)
        for s, e in c["lines"]:                                                 # ветер за рывком
            if s <= i <= e:
                for k, off in enumerate((14, 24, 34)):
                    way = step(c["face_h"], i); x = CX + hx - (14 + k * 4 + (i % 6)) * way
                    d.line([x - 18 * way, FLOOR - off - hy, x, FLOOR - off - hy], fill=(236, 226, 214, 255))
        for at in c["thrust"]:
            if 0 <= i - at < 8:
                (gx, gy), (tx, ty) = self.tip(min(self.N - 1, i // 2))
                for off, long in ((-4, 16), (4, 16), (0, 9)):
                    k = step(c["face_h"], i); d.line([tx - long * k, ty + off, tx - 4 * k, ty + off], fill=(255, 250, 225, 255))
        for at in c["ethrust"]:                                                 # выпад стражника свистит мимо
            if 0 <= i - at < 10:
                _, _, _, gx, gy, a, _ = self.actor(min(self.N - 1, i // 2), "e")
                tx = gx + math.cos(a) * REACH
                for off, long in ((-4, 16), (4, 16), (0, 9)):
                    k = step(c["face_e"], at); d.line([tx - 4 * k, gy + off, tx - long * k, gy + off], fill=(255, 250, 225, 255))
        if c.get("steal") and c["steal"][0] <= i < c["steal"][1]:                # сабля перелетает из руки стражника в руку вора
            a0, a1 = c["steal"]; u = (i - a0) / (a1 - a0)
            p, q = self.actor(a0 // 2, "e"), self.actor(a1 // 2, "h")
            sx, sy = p[3] + self.cam(a0), p[4]; tx, ty = q[3] + self.cam(a1), q[4]
            turn = (q[5] - p[5]) % (2 * math.pi)
            if turn > math.pi: turn -= 2 * math.pi
            lay = Image.new("RGBA", (W, H), (0, 0, 0, 0))
            put(lay, weapon(p[5] + (turn + 2 * math.pi) * D.ease(u)), sx + (tx - sx) * u - cam, sy + (ty - sy) * u - 4 * u * (1 - u) * c.get("arc", 26))
            im.alpha_composite(lay)
        if i >= c["drop"] and not c.get("steal"):                                # выбитая сабля — позади бойцов
            k = f - c["drop"] // 2
            wx, py, pa = self.fly[min(len(self.fly) - 1, k)]
            lay = Image.new("RGBA", (W, H), (0, 0, 0, 0))
            put(lay, weapon(pa), wx - cam, py)
            if k >= len(self.fly) - 1: lay.paste((0, 0, 0, 0), (0, FLOOR + 1, W, H))
            im.alpha_composite(lay)
        if c.get("second") and i >= c["drop2"]:
            if not hasattr(self, "fly2"): self.fly2 = self.fall2()
            k = f - c["drop2"] // 2
            wx, py, pa = self.fly2[min(len(self.fly2) - 1, k)]
            lay = Image.new("RGBA", (W, H), (0, 0, 0, 0))
            put(lay, weapon(pa), wx - cam, py)
            if k >= len(self.fly2) - 1: lay.paste((0, 0, 0, 0), (0, FLOOR + 1, W, H))
            im.alpha_composite(lay)
        for who in (("f", "e", "h") if c.get("second") else ("e", "h")):
            x0, y0, left, gx, gy, a, _ = self.actor(f, who)
            body = self.body(f, who, left)
            if who != "h" and any(0 <= i - h < 2 for h in c["flash" if who == "e" else "flash2"]):          # короткая чёткая вспышка
                white = Image.new("RGBA", body.size, (255, 255, 255, 255))
                white.putalpha(body.getchannel("A")); body = Image.blend(body, white, .68)
            behind = self.face(i, who)[0] in ("ne", "up")                       # стоит спиной — оружие за телом
            if not behind: im.alpha_composite(body, (x0, y0))
            d = ImageDraw.Draw(im)
            gone = who == "h" and c.get("hide") and c["hide"][0] <= i < c["hide"][1]
            if not (who == "e" and i >= c["drop"]) and not (who == "f" and i >= c["drop2"]) and not gone:
                lay = Image.new("RGBA", (W, H), (0, 0, 0, 0))
                put(lay, weapon(a), gx, gy)
                lay.paste((0, 0, 0, 0), (0, FLOOR + 3, W, H))
                im.alpha_composite(lay)
                d = ImageDraw.Draw(im)
                if not behind: fist(d, gx, gy)
            if behind: im.alpha_composite(body, (x0, y0))
        self.sickle(im, i, cam, True)
        d = ImageDraw.Draw(im)
        for at, who in c["dust"]:
            t = i - at
            if 0 <= t < 24:
                rnd = random.Random(at)
                p = self.pos(at); bx = CX + (p[0] if who == "h" else p[2] if who == "e" else self.pos2(at)[0]) + self.cam(at) - cam
                for _ in range(11):
                    v = rnd.uniform(-1, 1)
                    px = bx + v * (7 + t * .9); py = FLOOR - 1 - rnd.uniform(0, 1) * (2 + t * .4)
                    r = 1 if t < 10 and abs(v) < .5 else 0
                    d.rectangle([px - r, py - r, px + r, py + r], fill=(212, 190, 158, 255))
        for at, big in c["sparks"]:
            t = i - at
            if 0 <= t < (7 if c["lines"] else 14):
                rnd = random.Random(at)
                sx, sy = self.where(at); sx += self.cam(at) - cam
                if t < 5:
                    r = (6 - t) * big * 1.2
                    d.line([sx - r, sy, sx + r, sy], fill=(255, 255, 230, 255), width=2)
                    d.line([sx, sy - r, sx, sy + r], fill=(255, 255, 230, 255), width=2)
                for _ in range(int(10 * big)):
                    a = rnd.uniform(0, 6.28); v = rnd.uniform(.8, 2.2) * big
                    px = sx + math.cos(a) * v * t; py = sy + math.sin(a) * v * t + .12 * t * t
                    d.line([px, py, px - math.cos(a) * 3, py - math.sin(a) * 3], fill=(255, 196, 70, 255) if t > 4 else (255, 240, 170, 255))
                if at in c["clash"]:                                            # осколки сломанной защиты
                    for _ in range(9):
                        a = rnd.uniform(3.4, 6.0); v = rnd.uniform(1.4, 3.0)
                        px = sx + math.cos(a) * v * t; py = sy + math.sin(a) * v * t + .2 * t * t
                        d.polygon([(px, py - 2), (px + 2, py + 1), (px - 1, py + 2)], fill=(214, 232, 246, 255))
        return im

    def screen(self, f, note):
        i = min(self.L, f * 2)
        out = Image.new("RGB", (W * K, H * K + TOP), (40, 32, 36))
        out.paste(self.frame(f).resize((W * K, H * K), Image.NEAREST), (0, TOP))
        d = ImageDraw.Draw(out)
        d.text((12, 4), f"{self.c['num']:02d}  {self.c['name']}" + note, font=F2, fill=(255, 226, 140))
        now = max([n for n, q in enumerate(self.c["keys"]) if i >= q[0]], default=-1)
        x = 12
        for n, (_, key, label) in enumerate(self.c["keys"]):
            text = f"{key} {label}"
            w = d.textlength(text, font=F2)
            d.rounded_rectangle([x - 5, 31, x + w + 5, 58], 5, fill=(255, 226, 140) if n == now else (70, 58, 64))
            d.text((x, 30), text, font=F2, fill=(40, 30, 30) if n == now else (210, 200, 200))
            x += w + 18
        return out

    def gif(self, path):
        frames, times = [], []
        hold = {h // 2 for h, _ in self.c["sparks"]}
        freeze = {h // 2: ms for h, ms in self.c["freeze"].items()}
        for f in range(self.N):
            frames.append(self.screen(f, "")); times.append(freeze.get(f, 110 if f in hold else 30))
        times[0] = 500
        for f in range(self.N):
            frames.append(self.screen(f, " (медленно)")); times.append(max(80, freeze.get(f, 0)))
        pal = [x.convert("P", palette=Image.ADAPTIVE, colors=128, dither=Image.NONE) for x in frames]
        pal[0].save(path, save_all=True, append_images=pal[1:], duration=times, loop=0)


if sys.argv[2] == "pick":                                                       # крупно выбранные кадры: приём:первый:последний
    rows = []
    for spec in sys.argv[3:]:
        cid, a, b = spec.split(":"); sh = Show(D.BY[cid]); row = Image.new("RGB", (W * 3 * 8, H * 3))
        for n in range(8):
            i = int(a) + (int(b) - int(a)) * n // 7
            im = sh.frame(i // 2).resize((W * 3, H * 3), Image.NEAREST).convert("RGB")
            ImageDraw.Draw(im).text((4, 130), f"{cid} {i}", font=F2, fill=(255, 255, 255)); row.paste(im, (n * W * 3, 0))
        rows.append(row.crop((0, 130, row.width, H * 3)))
    out = Image.new("RGB", (rows[0].width, sum(r.height + 4 for r in rows)), (255, 255, 255)); y = 0
    for r in rows: out.paste(r, (0, y)); y += r.height + 4
    out.save(S + r"\pick.png")
else:
    os.makedirs(S + r"\gif", exist_ok=True)
    for c in D.COMBOS:
        p = f"{S}\\gif\\{c['num']:02d} {c['name']}.gif"
        Show(c).gif(p)
        print(c["id"], os.path.getsize(p) // 1024, "КБ")
