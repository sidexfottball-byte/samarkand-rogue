# blender -b --factory-startup --python houses.py -- <папка> [вид…]
# Фасады улиц: пять видов домов и обычный доходный дом, у каждого несколько лиц. Ширина 128 точек (четыре клетки), низ картинки стоит на мостовой.
# Рядом с картинкой пишется, где дверь, окна и дым: по ним игра зажигает свет и ставит вход.
import sys, os, json
at = sys.argv.index("--"); folder, only = sys.argv[at + 1], sys.argv[at + 2:]
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.argv = sys.argv[:at + 1] + [folder]
import numpy as np, render as R, build
from build import *
W, H, GROUND = 128, 134, 5
TILE = [rgb(x) for x in ("177c80", "24569a", "a33d3a", "176661", "614282")]
CLAY = [rgb(x) for x in ("c99a68", "b98456", "d6ab7c", "c08c60")]
LIME = [rgb(x) for x in ("deaa72", "cc8256", "e2b68a", "c7906a")]
FABRIC = [(rgb("b8323c"), IVORY), (rgb("1f7f86"), rgb("f2dca0")), (rgb("d08a2c"), rgb("7a2436")), (rgb("3a5a9a"), IVORY)]

def poor(s, n):
    """глинобитный домик: плоская крыша на брёвнах, поленница, урюк сушится на крыше"""
    wall = CLAY[n % 4]; top = 76 + 6 * (n % 2); step = 74 if n % 2 else 54; low = top - 18
    s.wall(0, step, 0, top, wall, deep=34); s.wall(step, W, 0, low, tone(wall, -.06), y=1.5, deep=34)
    for x0, x1, z, y in ((0, step, top, 0), (step, W, low, 1.5)): s.box(x0, x1, y - .8, y + 3, z, z + 4, tone(wall, .10), PLASTER); s.beams(x0 + 2, x1 - 2, z - 7, 9, 1.6, 6, y)
    dx = 26; s.door(dx, 0, 19, 36, rgb("8a5434"), tone(wall, -.3)); wx = [step + 18, step + 40]; s.window(wx[0], 24, 9, 12, tone(BEAM, .05), 1.5, None if n % 3 else TILE[n % 5]); s.window(dx + (22 if n % 2 else -2), 51, 8, 9, tone(BEAM, .05))
    if step + 46 < W - 6: s.window(wx[1], 24, 9, 12, tone(BEAM, .05), 1.5)
    else: wx = wx[:1]
    s.box(0, step, -2.2, 0, 0, 6 + n % 3, tone(wall, -.2), PLASTER); s.logs(step + 24 + (n % 2) * 8, W - 3, 0, 4)                    # завалинка и поленница
    mx = 8 if n % 2 else step + 12; mz = top if n % 2 else low; my = 9
    s.box(mx, mx + 40, my, my + 16, mz + .2, mz + 1.4, rgb("d8b878"), REED); g = np.random.default_rng(n + 3)                       # урюк на циновке
    for k in range(60): s.ball(v3(mx + 3 + g.random() * 34, my + 2 + g.random() * 12, mz + 2.0), (1.5, 1.5, 1.1), (rgb("f08a2c"), rgb("f6b244"), rgb("d8641e"))[k % 3], n=6)
    s.pot(dx + 16, 0, 1.0); s.pot(dx + 23, 0, .7, rgb("8a4a34"))
    if n % 3 == 0: s.awning(dx - 18, dx + 18, 45, FABRIC[n % 4], out=10, drop=5)
    if n % 3 == 1:                                                                          # лестница на крышу
        s.holes.append((step - 15, step - 6, 0, top))
        for q in (0, 7): s.tube([v3(step - 14 + q, -7, 0), v3(step - 14 + q, -1.5, top + 6)], [.9, .9], OAK, WOOD, n=6)
        for k in range(10): s.box(step - 14, step - 7, -7 + k * .55, -6 + k * .55, 5 + k * 6.2, 6.4 + k * 6.2, tone(OAK, .1))
    return {"door": dx, "windows": [[x, 30] for x in wx] + [[dx + (22 if n % 2 else -2), 55]], "smoke": None, "roof": top}

def balahana(s, n):
    """верхняя комната нависает над улицей на балках, под ней прохладная тень"""
    wall, tile = LIME[n % 4], TILE[n % 5]; mid, top, out = 48, 96, 13
    s.wall(0, W, 0, mid, tone(wall, -.10), y=0, deep=40); x0, x1 = (10, 90) if n % 2 else (38, 118); s.wall(0, W, mid, 74, tone(wall, .02), y=3, deep=36); s.merlons(0, W, 74, wall, y=3)
    s.under.append((x0, x1)); s.box(x0, x1, -out, 20, mid, mid + 4, BEAM, WOOD); s.beams(x0 + 1, x1 - 1, mid - 1.5, 9, 1.9, 1, y=-out + 1)
    for x in (x0 + 5, (x0 + x1) / 2, x1 - 5): s.tube([v3(x, 0, mid - 17), v3(x, -out * .5, mid - 8), v3(x, -out + 2, mid - 1)], [1.6, 1.9, 1.6], OAK, WOOD, n=8)         # подкосы
    s.wall(x0 + 2, x1 - 2, mid + 4, top, wall, y=-out + 2, deep=34); s.belt(x0 + 2, x1 - 2, top - 12, top - 3, tile, -out + 2); s.box(x0 - 2, x1 + 2, -out - 4, 22, top, top + 3, tone(OAK, -.1), WOOD, tone(wall, .1)); s.beams(x0 + 2, x1 - 2, top - 1.6, 8, 1.4, 3, y=-out + 1)
    cs = np.linspace(x0 + 15, x1 - 15, 3); wins = []
    for k, c in enumerate(cs): s.arch(c, mid + 9, 15, 22, DARK, tile if k % 2 else tone(tile, .2), GRID, -out + 2, 1.7); wins.append([c, mid + 18])
    s.rail(x0 + 3, x1 - 3, mid + 4, -out - .5, 7.5)
    dx = 64; s.door(dx, 0, 20, 34, OAK, tile); ox = 114 if n % 2 else 14; s.window(ox, 20, 10, 13, BEAM, 0, tone(tile, .05)); wins.append([ox, 27]); s.pot(dx - 17, 0, 1.0, tone(tile, .2)); s.pot(dx + 17, 0, .8)
    if n % 3 != 1: s.carpet(x0 + (8 if n % 2 else 50), mid + 11, 16, 17, TILE[(n + 2) % 5], -out - 1.6)
    b0 = x0 + 6; q = top + 3                                                                 # на верхней крыше живут: ковёр, подушки, кувшин, бельё
    if n % 2: s.box(b0, b0 + 26, 0, 15, q, q + 1, TILE[(n + 1) % 5], CLOTH); s.box(b0 + 3, b0 + 23, 3, 12, q + 1, q + 1.4, GOLD, CLOTH); s.ball(v3(b0 + 6, 9, q + 3), (4, 3, 2.2), rgb("b8323c"), CLOTH, n=9); s.pot(b0 + 40, q, .8, tone(tile, .2), 4)
    else:
        for x in (b0 + 22, b0 + 62): s.tube([v3(x, 4, q), v3(x, 4, q + 15)], [.9, .9], OAK, n=6)
        s.tube([v3(b0 + 22, 4, q + 14), v3(b0 + 42, 4, q + 12), v3(b0 + 62, 4, q + 14)], [.4] * 3, IVORY, n=5)
        for k, x in enumerate((26, 37, 49)): s.box(b0 + x, b0 + x + 8, 3.6, 4.2, q + 3 + k % 2 * 2, q + 13, (IVORY, TILE[2], rgb("9ec4d8"))[(k + n) % 3], CLOTH)
        s.pot(b0 + 8, q, .8, tone(tile, .2), 4)
    s.crown((x1 + 8) if n % 2 else 14, 16, 80, 11, rgb("4f7a3a"), 22, n)
    return {"door": dx, "windows": wins, "smoke": [118 if n % 2 else 24, 84], "roof": 78}

def rich(s, n):
    """дом бека: резной айван на колоннах, синяя плитка, за стеной сад"""
    wall, tile = LIME[(n + 2) % 4], (TILE[1], TILE[0], TILE[4])[n % 3]; top = 92; a0, a1 = (6, 82) if n % 2 else (46, 122); g0, g1 = (84, W) if n % 2 else (0, 44)
    s.wall(a0 - 6, a1 + 6, 0, top, wall, BRICK, y=8, deep=30); s.belt(a0 - 6, a1 + 6, top - 17, top - 4, tile, 8, 1.6); s.merlons(a0 - 6, a1 + 6, top, wall, 14, 9, 7, 8)
    s.box(a0, a1, -8, 8, 0, 5, rgb("d8cbb2"), STONE, rgb("e6dcc6"))                                   # каменный помост айвана
    c = (a0 + a1) / 2; s.arch(c, 5, 30, 52, rgb("5a2e34"), GOLD, GIRIH, 8, 2.2); s.door(c, 5, 19, 38, OAK, tile, 7.4); wins = []
    for q in (-26, 26): s.arch(c + q, 14, 14, 28, DARK, tile, GRID, 8, 1.7); wins.append([c + q, 26]); s.arch(c + q, 47, 12, 17, tone(tile, -.1), IVORY, GIRIH, 8, 1.2)
    s.holes.append((a0 - 3, a1 + 3, 0, 74)); s.box(a0 - 3, a1 + 3, -11, 10, 68, 73, tone(OAK, -.05), WOOD, tone(wall, .15)); s.belt(a0 - 3, a1 + 3, 62, 67, tone(TILE[2], -.1), -9, 1.0); s.beams(a0 - 1, a1 + 1, 74, 7, 1.3, 2.5, y=-10)
    for x in np.linspace(a0 + 4, a1 - 4, 4): s.column(x, 5, 62, -7, 2.1, OAK)
    s.wall(g0, g1, 0, 46, tone(wall, .05), PLASTER, y=2, deep=8); s.belt(g0, g1, 34, 42, tile, 2); s.box(g0, g1, .6, 11, 46, 49, tone(wall, .22)); m = (g0 + g1) / 2; s.arch(m, 6, 20, 24, tone(tile, -.15), IVORY, GIRIH, 2, 1.6)
    for k, (dx, h, r, col) in enumerate(((-12, 62, 13, "3f7a42"), (9, 70, 14, "55883a"), (0, 56, 10, "7a9a40"))): s.crown(m + dx, 16 + k * 3, h, r, rgb(col), 26, n * 5 + k)
    for k in range(9): s.ball(v3(m - 16 + k * 4, 5, 50 + 3 * sin(k * 2.1)), (1.6, 1.6, 1.6), rgb("e8748a") if k % 2 else rgb("f6c0c8"), n=6)          # розы через стену
    s.pot(a0 + 13, 5, 1.0, tile, -4); s.pot(a1 - 13, 5, 1.0, tile, -4)
    return {"door": c, "windows": wins, "smoke": None, "roof": 99}

def tea(s, n):
    """чайхана: открытый зал, топчаны с коврами, самовар, фонарики"""
    wall, tile = LIME[(n + 1) % 4], TILE[(n + 3) % 5]; top = 74 + 8 * (n % 2)
    s.wall(0, W, 0, top, wall, y=14, deep=26); s.box(0, W, 13, 14, 0, 46, rgb("6a3a34"), PLANK); s.belt(0, W, top - 15, top - 4, tile, 14, 1.6); s.merlons(0, W, top, wall, 16, 10, 8, 14)
    dx = 64; s.door(dx, 0, 20, 38, OAK, GOLD, 12.6); wins = []
    for x in (22, 106): s.arch(x, 14, 20, 28, DARK, tile, GRID, 12.8, 1.8); wins.append([x, 27])
    s.box(0, W, -6, 15, 52, 56, tone(OAK, -.05), WOOD, tone(wall, .15)); s.beams(1, W - 1, 50.6, 8, 1.6, 2, y=-5)
    for x in (4, 44, 84, 124): s.column(x, 0, 52, -4, 1.9, OAK)
    s.awning(1, W - 1, 53, FABRIC[n % 4], -6, 9, 5, 2.4, 34)
    for x0, c in ((8, TILE[2]), (88, TILE[1])):                                             # топчан: настил, ковёр, подушки, столик
        s.box(x0, x0 + 34, -2, 11, 9, 11, OAK, WOOD, c)
        for x in (x0 + 2, x0 + 32): s.box(x - 1.4, x + 1.4, -2, 0, 0, 9, tone(OAK, -.2))
        s.rail(x0, x0 + 34, 11, 10.6, 8, OAK, 5); s.box(x0 + 1, x0 + 33, -2.4, -1.8, 7, 11.4, c, CLOTH)
        for x in (x0 + 7, x0 + 27): s.ball(v3(x, 5, 13), (4.2, 2.4, 2.2), (GOLD, rgb("b8323c"), rgb("2f9fa8"))[int(x) % 3], CLOTH, n=9)
        s.box(x0 + 13, x0 + 21, 1, 6, 13, 14, tone(OAK, .2)); s.ball(v3(x0 + 15.4, 2, 15.4), (1.6, 1.6, 1.4), IVORY, n=7); s.ball(v3(x0 + 19, 3, 15), (1.1, 1.1, .9), rgb("2f9fa8"), n=6)
    sx = 49; s.box(sx - 5, sx + 5, 0, 9, 0, 12, BEAM, WOOD); s.tube([v3(sx, 4, 12), v3(sx, 4, 14), v3(sx, 4, 19), v3(sx, 4, 22), v3(sx, 4, 24)], [2.4, 4.0, 4.4, 2.8, 1.4], rgb("e0a040"), PLAIN, n=12); s.ball(v3(sx, 4, 26), (2.0, 2.0, 1.7), rgb("f6e6c0"), n=8)          # самовар
    for x in (24, 64, 104): s.tube([v3(x, -5, 50), v3(x, -5, 45)], [.4, .4], DARK, n=5); s.ball(v3(x, -5, 42.4), (2.5, 2.5, 3.0), rgb("ffc860"), GLOW, n=8)
    return {"door": dx, "windows": wins, "smoke": [sx, 40], "roof": top + 8}

def bath(s, n):
    """баня: широкий низкий дом, над ним купола с дырочками для света, вход глубоко вниз"""
    wall = (rgb("c9a272"), rgb("bd8f66"), rgb("d2b084"))[n % 3]; tile = (TILE[0], TILE[1], TILE[3])[n % 3]; top = 62
    s.wall(0, W, 0, top, wall, BRICK, y=4, deep=56); s.belt(0, W, top - 11, top - 3, tile, 4, 1.4); s.box(0, W, 3, 8, top, top + 3, tone(wall, .2))
    for x, y, r in ((26, 26, 17), (102, 26, 17), (64, 32, 27)):
        s.dome(x, y, top + 5, r, tone(wall, .08) if n % 2 else tone(tile, .05), tone(wall, .3) if n % 2 else rgb("9fe0e0"), 16, .80, 7, tile if r > 20 else None)
        for k in range(5): a = -pi / 2 + (k - 2) * .55; s.ball(v3(x + r * .74 * cos(a), y + r * .74 * sin(a), top + 6 + r * .56), (1.5, 1.2, 1.3), rgb("ffd070"), GLOW, n=6)
    s.box(42, 86, -7, 6, 0, 74, tone(wall, .06), BRICK, tone(wall, .2)); s.belt(42, 86, 62, 71, tile, -7, 1.4); s.box(41, 87, -8, 6, 74, 77, tone(wall, .25))                                                  # портал
    s.arch(64, 0, 31, 55, tone(tile, -.45), GOLD, GIRIH, -7, 2.2); s.door(64, 0, 20, 34, rgb("7a4a34"), IVORY, -7.6); wins = []
    for x in (22, 106): s.arch(x, 16, 16, 26, DARK, tile, GRID, 4, 1.7); wins.append([x, 27])
    for x in (4, 34, 94, 124): s.box(x - 2.4, x + 2.4, 1.6, 4, 0, top - 14, tone(wall, .1), BRICK)
    s.tube([v3(118, 40, top), v3(118, 40, top + 26)], [3.4, 2.8], rgb("a9593c"), BRICK, n=10, cap=False); s.logs(2, 14, 0, 3, 2.0)
    return {"door": 64, "windows": wins, "smoke": [118, 105], "roof": top}

def town(s, n):
    """городской дом в два этажа: балкон во всю ширину, лавки внизу"""
    wall, tile = LIME[n % 4], TILE[(n * 2 + 1) % 5]; top, deck = 98, 46
    s.wall(0, W, 0, top, wall, PLASTER, y=8, deep=28); s.belt(0, W, top - 16, top - 3, tile, 8, 1.6); s.merlons(0, W, top, wall, 16, 11, 9, 8); wins = []
    for k in range(3): x = 24 + k * 40; s.arch(x, deck + 7, 20, 27, DARK, tone(tile, .12 * (k % 2)), GRID, 8, 1.9); wins.append([x, deck + 18])
    for k in range(2): x = 44 + k * 40; s.shape([(x, deck + 30), (x - 4.5, deck + 25.5), (x, deck + 21), (x + 4.5, deck + 25.5)], 7.2, GOLD, PLAIN); s.ball(v3(x, 7, deck + 25.5), (2, .8, 2), TILE[(n + 2) % 5], n=7)
    s.under.append((0, W)); s.box(0, W, -8, 9, deck, deck + 4, BEAM, WOOD, tone(OAK, .1)); s.beams(0, W, deck - 1.8, 8, 1.8, 1, y=-7); s.rail(1, W - 1, deck + 4, -7.4, 8.5)
    s.box(0, W, 7, 8, 0, deck, tone(wall, -.24), PLASTER); order = [0, 1, 2]; order = order[n % 3:] + order[:n % 3]; dx = 64
    for k, x in enumerate((24, 64, 104)):
        q = order[k]
        if q == 0: s.door(x, 0, 21, 34, OAK, tile, 7); dx = x
        elif q == 1: s.arch(x, 8, 24, 27, DARK, tile, GRID, 7, 1.9); wins.append([x, 20])
        else:                                                                               # лавка: полки с товаром
            s.arch(x, 0, 27, 36, rgb("3a2430"), tone(tile, .1), PLAIN, 7, 1.9); s.box(x - 11, x + 11, 2, 7, 0, 9, OAK, PLANK, tone(OAK, .2)); s.box(x - 11, x + 11, 5, 7, 19, 20.4, OAK)
            for j in range(4): s.pot(x - 8 + j * 5.4, 9, .62, (TILE[0], rgb("b0603a"), GOLD, TILE[1])[(j + n) % 4], 4.6); s.box(x - 9 + j * 5, x - 5.4 + j * 5, 5, 6.6, 20.4, 23 + j % 3, FABRIC[(j + n) % 4][0], CLOTH)
    for x in (4, 44, 84, 124): s.column(x, 0, deck, -5, 1.9, OAK)
    if n % 3 != 2: x = 24 + 40 * order.index(1); s.carpet(x - 10, deck + 13, 20, 24, TILE[(n + 3) % 5], -8.8)
    if n % 2: s.box(20, 32, 14, 24, top, top + 16, rgb("a9593c"), BRICK); s.box(18, 34, 12, 26, top + 16, top + 18.6, tone(GOLD, -.1))
    s.crown(12 if n % 2 else 116, 4, top - 20, 8, rgb("4f7a3a"), 14, n + 9)
    return {"door": dx, "windows": wins, "smoke": [26, 121] if n % 2 else None, "roof": top}

PORCH = {"poor": (-3, 3), "balahana": (-3, 3), "rich": (-9, 9), "tea": (-7, 15), "bath": (-7, 5), "town": (-7, 9)}      # мощёный приступок под навесом
KINDS = {"poor": 6, "balahana": 6, "rich": 4, "tea": 4, "bath": 3, "town": 6}
if __name__ == "__main__":
    tilt(24); K = cos(radians(24)); info = {}; from PIL import Image
    q8 = lambda a: np.round(np.round(np.clip(a, 0, 1) * 28) / 28 * 255).astype(np.uint8)
    for kind in only or KINDS:                                                               # лист вида: строка на дом, столбцы: как есть, снежная шапка, ночные огни
        sheet = np.zeros((H * KINDS[kind], W * 3, 4), np.uint8)
        for n in range(KINDS[kind]):
            s = Set(); s.box(0, W, *PORCH[kind], -1.2, 0, rgb("a5805a"), STONE, rgb("c09a70")); q = globals()[kind](s, n); seed = n * 7 + len(kind); day, lamp = picture(s, W, H, GROUND, seed=seed, night=True); a = q8(day); b = q8(picture(s, W, H, GROUND, seed=seed, snow=True)); b[(a == b).all(-1)] = 0; y = n * H
            sheet[y:y + H, :W] = a; sheet[y:y + H, W:2 * W] = b; sheet[y:y + H, 2 * W:] = q8(lamp)
            info[n] = '{"door": %d, "win": %s, "smoke": %s, "torch": %s}' % (round(q["door"]), [[round(x), round(z * K)] for x, z in q["windows"]], q["smoke"] and [round(q["smoke"][0]), round(q["smoke"][1] * K)] or [], sconces(s, W))
        Image.fromarray(sheet).save(os.path.join(folder, kind + ".webp"), "WEBP", lossless=True, method=6, quality=100)
        open(os.path.join(folder, kind + ".txt"), "w").write('\t"%s": [%s],\n' % (kind, ", ".join(info[k] for k in range(KINDS[kind])))); print("DONE", kind, flush=True)
    have = [os.path.join(folder, k + ".txt") for k in KINDS]
    if all(map(os.path.exists, have)):                                                       # когда готовы все виды, пишем таблицу для игры
        open(os.path.join(folder, "info.gd"), "w").write("extends RefCounted\n# Где у нарисованного дома дверь, окна и дым, в точках картинки от левого нижнего угла стены. Пишет tools/blender/houses.py, руками не править.\nconst W := %d\nconst H := %d\nconst GROUND := %d\nconst ALL := {\n%s}\n" % (W, H, GROUND, "".join(open(f).read() for f in have)))
        for f in have: os.remove(f)
