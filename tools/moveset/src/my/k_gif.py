import sys, json, math, random, os
from PIL import Image, ImageDraw, ImageFont
S = sys.argv[1]
sys.path.insert(0, S)
sys.dont_write_bytecode = True
import k_data as D
ART = r"D:\GodotProjects\SamarkandRogue\art\arms"
C = S + r"\k"
W, H, FLOOR, CX, K, TOP = 204, 154, 140, 96, 5, 62
F2 = ImageFont.truetype(r"C:\Windows\Fonts\segoeui.ttf", 20)
ARMS = {n: Image.open(f"{ART}\\{n}.webp").convert("RGBA") for n in ("pchak", "spear", "axe", "mace", "sword")}


def step(table, i):
    v = table[0][1]
    for f, x in table:
        if i >= f: v = x
    return v


def weapon(name, a):
    """как в pix.gd: ближайший из снятых поворотов, влево — зеркало"""
    strip = ARMS[name]; n = strip.height // 2; turns = strip.width // n
    left = math.cos(a) < -0.01
    b = (math.pi - a if left else a)
    b = (b + math.pi) % (2 * math.pi) - math.pi
    k = max(0, min(turns - 1, round((b / math.pi + 0.5) * (turns - 1))))
    im = strip.crop((k * n, 0, k * n + n, n))
    return im.transpose(Image.FLIP_LEFT_RIGHT) if left else im


def reach(name):
    im = weapon(name, 0.0)
    return im.getbbox()[2] - im.width / 2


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
        self.sheet = {"h": Image.open(f"{C}\\{self.id}_h.png").convert("RGBA"), "e": Image.open(f"{C}\\guard\\{self.id}_e.png").convert("RGBA")}
        self.grip = {"h": json.load(open(f"{C}\\{self.id}_h.json"))["right"], "e": json.load(open(f"{C}\\guard\\{self.id}_e.json"))["right"]}
        self.arm = {"h": c["weapon"], "e": "sword"}
        self.tipr = reach(c["weapon"])
        self.fly = []
        if c["drop"] is not None:
            f0 = c["drop"] // 2
            _, _, _, x, y, a, _ = self.actor(f0, "e")
            vx, vy = 2.6 * c.get("toss", -step(c["face_e"], c["drop"])), -5.6
            while y < FLOOR - 15 and len(self.fly) < 90:
                self.fly.append((x, y, a)); x = max(12, min(W - 12, x + vx)); y += vy; vy += .42; a += .75
            self.fly.append((x, FLOOR - 15, math.radians(78)))

    def pos(self, i):
        hx, hy, ex, ey = D.curve(self.c["pos"], i)
        return hx, hy, ex + self.c["gap"] * max(-1.0, min(1.0, (ex - hx) / 16.0)), ey      # чтобы не слипались

    def actor(self, f, who):
        i = min(self.L, f * 2); hx, hy, ex, ey = self.pos(i)
        face = step(self.c["face_" + who], i); left = face < 0
        x, y = (hx, hy) if who == "h" else (ex, ey)
        x0 = int(round(CX + x - 31)); y0 = int(round(FLOOR - 55 - y))
        g = self.grip[who][f]
        gx = x0 + (61 - g[0] if left else g[0]); gy = y0 + g[1]
        a = math.radians(D.vals(self.id, who, i)[9])
        if left: a = math.pi - a
        return x0, y0, left, gx, gy, a, i

    def tip(self, f):
        _, _, _, gx, gy, a, _ = self.actor(f, "h")
        return (gx, gy), (gx + math.cos(a) * self.tipr, gy + math.sin(a) * self.tipr)

    def where(self, i):
        """куда пришёлся удар"""
        f = min(self.N - 1, i // 2)
        hx, hy, ex, ey = self.pos(i)
        if D.vals(self.id, "h", i)[5] > 12 or (self.id == "k4" and 45 < i < 62):          # бьют ногой или коленом
            return CX + (hx + ex) / 2, FLOOR - 24 - (hy + ey) / 2
        (gx, gy), (tx, ty) = self.tip(f)
        x, y = gx * .3 + tx * .7, gy * .3 + ty * .7
        return max(min(x, CX + max(hx, ex) + 4), CX + min(hx, ex) - 4), min(y, FLOOR - 3)

    def frame(self, f):
        c = self.c; i = min(self.L, f * 2)
        im = Image.new("RGBA", (W, H), (122, 100, 92, 255))
        d = ImageDraw.Draw(im)
        d.rectangle([0, FLOOR - 4, W, H], fill=(176, 144, 112, 255))
        for x in range(0, W + 24, 24):
            d.line([x, FLOOR - 4, x - 8, H], fill=(160, 128, 100, 255))
        hx, hy, ex, ey = self.pos(i)
        for x, h in ((CX + hx, hy), (CX + ex, ey)):
            r = max(5, 11 - h / 8)
            d.ellipse([x - r, FLOOR - 3, x + r, FLOOR + 3], fill=(142, 114, 92, 255))
        for s, e in c["swings"]:                                     # дуга оружия
            if s <= i <= e + 4:
                pts = [self.tip(j // 2) for j in range(max(s, i - 12), min(i, e) + 1, 2)]
                for k in range(1, len(pts)):
                    lay = Image.new("RGBA", (W, H), (0, 0, 0, 0))
                    mid = lambda p: (p[0][0] * .4 + p[1][0] * .6, p[0][1] * .4 + p[1][1] * .6)
                    ImageDraw.Draw(lay).polygon([mid(pts[k - 1]), pts[k - 1][1], pts[k][1], mid(pts[k])], fill=(235, 250, 255, int(225 * k / len(pts))))
                    im.alpha_composite(lay)
                d = ImageDraw.Draw(im)
        for s, e in c["lines"]:                                      # росчерки за проскоком
            if s <= i <= e:
                for k, off in enumerate((14, 24, 34)):
                    x = CX + hx - 14 - k * 5
                    d.line([x - 22, FLOOR - off, x, FLOOR - off], fill=(236, 226, 214, 255))
        for at in c["thrust"]:
            if 0 <= i - at < 8:
                (gx, gy), (tx, ty) = self.tip(min(self.N - 1, i // 2))
                for off, long in ((-4, 16), (4, 16), (0, 9)):
                    d.line([tx - long, ty + off, tx - 4, ty + off], fill=(255, 250, 225, 255))
        for who in ("e", "h"):
            x0, y0, left, gx, gy, a, _ = self.actor(f, who)
            body = self.sheet[who].crop((f * 62, 120, f * 62 + 62, 180))
            if left: body = body.transpose(Image.FLIP_LEFT_RIGHT)
            if who == "e" and any(0 <= i - h < 4 for h in c["flash"]):
                white = Image.new("RGBA", body.size, (255, 244, 232, 255))
                white.putalpha(body.getchannel("A").point(lambda v: v // 2))
                body = body.copy(); body.alpha_composite(white)
            im.alpha_composite(body, (x0, y0))
            d = ImageDraw.Draw(im)
            if who == "e" and self.fly and i >= c["drop"]:
                k = f - c["drop"] // 2
                px, py, pa = self.fly[min(len(self.fly) - 1, k)]
                lay = Image.new("RGBA", (W, H), (0, 0, 0, 0))
                put(lay, weapon("sword", pa), px, py)
                if k >= len(self.fly) - 1: lay.paste((0, 0, 0, 0), (0, FLOOR + 1, W, H))
                im.alpha_composite(lay)
            else:
                lay = Image.new("RGBA", (W, H), (0, 0, 0, 0))
                put(lay, weapon(self.arm[who], a), gx, gy)
                lay.paste((0, 0, 0, 0), (0, FLOOR + 3, W, H))      # под пол не уходит
                im.alpha_composite(lay)
                d = ImageDraw.Draw(im)
                fist(d, gx, gy)
                if who == "h" and c["two"]:
                    fist(d, gx - math.cos(a) * c["two"], gy - math.sin(a) * c["two"])
            d = ImageDraw.Draw(im)
        for at, who in c["dust"]:
            t = i - at
            if 0 <= t < 24:
                rnd = random.Random(at)
                p = self.pos(at); bx = CX + (p[0] if who == "h" else p[2])
                for _ in range(11):
                    v = rnd.uniform(-1, 1)
                    px = bx + v * (7 + t * .9); py = FLOOR - 1 - rnd.uniform(0, 1) * (2 + t * .4)
                    r = 1 if t < 10 and abs(v) < .5 else 0
                    d.rectangle([px - r, py - r, px + r, py + r], fill=(212, 190, 158, 255))
        for at, big in c["sparks"]:
            t = i - at
            if 0 <= t < 14:
                rnd = random.Random(at)
                sx, sy = self.where(at)
                if t < 5:
                    r = (6 - t) * big * 1.2
                    d.line([sx - r, sy, sx + r, sy], fill=(255, 255, 230, 255), width=2)
                    d.line([sx, sy - r, sx, sy + r], fill=(255, 255, 230, 255), width=2)
                for _ in range(int(10 * big)):
                    a = rnd.uniform(0, 6.28); v = rnd.uniform(.8, 2.2) * big
                    px = sx + math.cos(a) * v * t; py = sy + math.sin(a) * v * t + .12 * t * t
                    d.line([px, py, px - math.cos(a) * 3, py - math.sin(a) * 3], fill=(255, 196, 70, 255) if t > 4 else (255, 240, 170, 255))
        return im

    def screen(self, f, note):
        i = min(self.L, f * 2)
        out = Image.new("RGB", (W * K, H * K + TOP), (40, 32, 36))
        out.paste(self.frame(f).resize((W * K, H * K), Image.NEAREST), (0, TOP))
        d = ImageDraw.Draw(out)
        d.text((12, 4), f"{self.id[1]}. {self.c['name']}" + note, font=F2, fill=(255, 226, 140))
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
        for f in range(self.N):
            frames.append(self.screen(f, "")); times.append(110 if f in hold else 30)
        times[0] = 500
        for f in range(self.N):
            frames.append(self.screen(f, " (медленно)")); times.append(80)
        pal = [x.convert("P", palette=Image.ADAPTIVE, colors=128, dither=Image.NONE) for x in frames]
        pal[0].save(path, save_all=True, append_images=pal[1:], duration=times, loop=0)


if sys.argv[2] == "check":                                          # по 8 моментов на связку: удары и позы между ними
    ids = sys.argv[3:] or list(D.BY)
    tw, th = W * 2, H * 2
    sheet = Image.new("RGB", (tw * 6, th * 2 * len(ids)))
    for row, cid in enumerate(ids):
        s = Show(D.BY[cid])
        picks = sorted({min(s.N - 1, h // 2 + 1) for h, _ in s.c["sparks"]} | {s.N - 1, 0})
        k = 1
        while len(picks) < 12:
            m = max(range(len(picks) - 1), key=lambda j: picks[j + 1] - picks[j]); picks.insert(m + 1, (picks[m] + picks[m + 1]) // 2)
        for n, f in enumerate(picks[:12]):
            im = s.frame(f).resize((tw, th), Image.NEAREST).convert("RGB")
            ImageDraw.Draw(im).text((4, 2), f"{cid} {f * 2}", font=F2, fill=(255, 255, 255))
            sheet.paste(im, ((n % 6) * tw, (row * 2 + n // 6) * th))
    sheet.save(S + r"\k_sheet.png")
else:
    os.makedirs(S + r"\gif", exist_ok=True)
    for c in D.COMBOS:
        Show(c).gif(f"{S}\\gif\\{c['id']}.gif")
        print(c["id"], os.path.getsize(f"{S}\\gif\\{c['id']}.gif") // 1024, "КБ")
