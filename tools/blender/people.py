# Жители, стража и дети: скелет, ноги, руки и движения те же, что у вора (body.py), своё у них лицо, шапка и платье.
# Цвета берутся из rig.gd (STYLES): перекрасил там — переснял здесь.
import os, re, numpy as np
from math import sin, cos, pi, atan2
import body, moves
from body import Mesh, rgb, unit, v3, rx, ry, rz, INK, GOLD, LINEN, HEAD, HAIRS, TORSO, SASH, POUCH, TAIL, ARM_R, ARM_L
HAT, BEARD, GEAR = 12, 13, 14

def styles():
    text = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../rig.gd"), encoding="utf-8").read()
    text = text[text.index("const STYLES"):text.index("\n}\n")]
    res = {}
    for name, inner in re.findall(r'\n\t"(\w+)": \{(.*?)\n\t\}', text, re.S):
        res[name] = {k: rgb(v) for k, v in re.findall(r'"(\w+)": Color\("(\w{6})"\)', inner)}
        res[name]["hat"] = re.search(r'"hat": "(\w+)"', inner).group(1)
        for flag in ("skirt", "mustache", "vest", "kid"): res[name][flag] = ('"%s": true' % flag) in inner
    return res
STYLES = styles()
# купальщики в бане: голые плечи и полотенце на поясе, в rig.gd их нет, без Blender в воде сидят в своём
def bare(src, towel, stripe, **more):
    s = dict(STYLES[src]); skin = s["skin"] * 1.04; s.update(robe=towel, trim=stripe, sash=towel, buckle=towel, sleeve=skin, shirt=skin, pants=skin, boots=skin, vest=True, skirt=False, hat="hair"); s.update(more); return s
STYLES["bather"] = bare("citizen2", rgb("efe6d4"), rgb("c0483a")); STYLES["bather2"] = bare("elder", rgb("e4ecec"), rgb("2f8fa8"))

# раздетый вором: нижняя рубаха да штаны (taken.gd)
STYLES["shirt"] = dict(STYLES["citizen2"], robe=rgb("e6dcc4"), trim=rgb("cfc2a4"), sash=rgb("d8ccb0"), buckle=rgb("d8ccb0"), sleeve=rgb("e6dcc4"), shirt=rgb("e6dcc4"), pants=rgb("d2c6ac"), boots=STYLES["citizen2"]["skin"], vest=False, skirt=False, hat="bare")
# подол: сколько точек от плеч вниз; stout — полнота; beard — длина бороды; mood — бровь (1 суровая, 2 густая)
KIT = {
    "guard": dict(cloth="mail", long=21, mood=1), "captain": dict(cloth="mail", long=23, stout=1, mood=2, plume=True, tail=True), "shield": dict(cloth="mail", long=21, mood=2, plume=True),
    "watch": dict(cloth="mail", long=24, tail=True, old=True, iris="4a6a7a"), "archer": dict(cloth="leather", long=16, stout=-1, mood=1, slim=True), "bandit": dict(cloth="leather", long=15, mood=2, mask=True, tail=True),
    "merchant": dict(cloth="stripe", long=24, beard=5, purse=True, collar=True), "smith": dict(cloth="apron", long=16, stout=1, mood=2, beard=6, tail=True), "elder": dict(cloth="stripe", long=27, stout=-1, beard=10, collar=True, tail=True, old=True, stoop=.10),
    "cook": dict(cloth="apron", long=22, stout=2), "trader_w": dict(cloth="ikat", long=28, woman=True, beads=True, iris="5a7a3a"), "citizen": dict(cloth="stripe", long=23, collar=True),
    "citizen2": dict(cloth="plain", long=15, collar=True), "citizen_w": dict(cloth="ikat", long=28, stout=-1, woman=True, beads=True, iris="4a6fa0"), "changer": dict(cloth="brocade", long=27, stout=2, beard=4, beads=True, big=1),
    "emir": dict(cloth="brocade", long=28, mood=1, beard=7, beads=True, big=1, plume=True, tail=True, iris="8a5a1e"), "boy": dict(cloth="plain", long=14, stout=-1, kid=True, collar=True), "dervish": dict(cloth="patch", long=26, beard=7, old=True, staff=True), "saqqo": dict(cloth="plain", long=15, collar=True, waterskin=True), "dorboz": dict(cloth="stripe", long=14, slim=True, collar=True),
    "girl": dict(cloth="ikat", long=21, stout=-1, woman=True, kid=True, beads=True, braids=True),
}

KIT["shirt"] = dict(cloth="plain", long=19)
KIT["father"] = dict(cloth="brocade", long=27, stout=-1, beard=8, old=True, stoop=.06, tail=True, iris="3f8f7c")      # Даниял, отец вора: выцветшая парча, седой, глаза как у сына
KIT["bather"] = dict(cloth="bare", long=17); KIT["bather2"] = dict(cloth="bare", long=17, stout=1, beard=6, old=True)
# люди сценок (stage.gd): Али в заштопанной безрукавке и с мешком, меняла с фальшивой гирей
STYLES["ali"] = dict(STYLES["boy"], robe=rgb("4f8a8c"), trim=rgb("d8c49a"), sash=rgb("a8643a"), hatc=rgb("5a3a5e"), pants=rgb("7a6248"), boots=rgb("6a4628")); KIT["ali"] = dict(KIT["boy"], cloth="mended")
STYLES["abdulla"] = STYLES["changer"]; KIT["abdulla"] = KIT["changer"]
STYLES["prikaz"] = dict(STYLES["citizen2"], robe=rgb("5a3a6e"), trim=rgb("e0a83c"), sash=rgb("e0a83c"), hatc=rgb("8f2436"), pants=rgb("3a3448"), boots=rgb("4a3024")); KIT["prikaz"] = dict(cloth="plain", long=19, stout=1, mood=2, beard=2, collar=True, purse=True)      # приказчик Абдулла-бая
STYLES["suvchi"] = dict(STYLES["elder"], robe=rgb("5c86a4"), trim=rgb("d9ccaa"), sash=rgb("8a5a2e"), hatc=rgb("e2d8c0"), hatc2=rgb("b8a888"), gem=rgb("a8643a")); KIT["suvchi"] = dict(KIT["elder"], cloth="mended", long=23, stoop=.13)      # старый водонос
# какие движения кому снимать
FOLK = "breathe stride dash hurt die alert steal doze sip point beckon play slash stab eat".split()
GAZERS = ("citizen", "citizen2", "citizen_w", "elder")              # стоят в толпе у каната и смотрят вверх
FIGHT = "breathe stride dash hurt die alert steal doze sip point search yawn warm slash stab climb tight teeter".split()
# платки: поле, узор, середина узора, кайма
SCARF = {"trader_w": (rgb("e9dcc4"), rgb("b8324a"), rgb("2a5f8a"), rgb("8a2050")), "citizen_w": (rgb("35639f"), rgb("f2e4bc"), rgb("d0583a"), rgb("b8402e"))}
moves.ACTS[moves.ARCHER[0]] = moves.ARCHER[1]
MOVES = {w: FOLK for w in KIT} | {w: FIGHT for w in ("captain", "shield", "watch", "bandit")} | {"archer": FIGHT + ["drawbow"], "dervish": FOLK + ["sit"], "saqqo": FOLK + ["pour"], "dorboz": FOLK + ["balance"], "boy": FOLK + ["fly", "look"], "girl": FOLK + ["fly", "look"], "citizen2": FOLK + "prowl crouch pick search warm yawn".split(),
    "guard": None}                    # форму стражника надевает вор: ей нужны все движения
MOVES["bather"] = MOVES["bather2"] = ["breathe", "sip"]; MOVES["shirt"] = ["breathe", "die", "hauled"]; MOVES["father"] = ["breathe", "kneel", "fade"]
MOVES["ali"] = ["breathe", "stride", "trudge", "unload", "weep", "sniff", "hop", "heft"]; MOVES["abdulla"] = ["laugh", "gloat", "breathe", "stride", "dash", "weigh", "spy", "gasp"]; MOVES["suvchi"] = ["breathe", "stride", "lug", "flinch", "quake", "sink", "gather", "helped", "offer"]; MOVES["bandit"] = MOVES["bandit"] + ["laugh", "toss_up", "spy"]
MOVES["boy"] = MOVES["boy"] + ["tag", "hold", "quake"]; MOVES["girl"] = MOVES["girl"] + ["tag", "hold", "quake"]; MOVES["citizen_w"] = MOVES["citizen_w"] + ["flinch"]      # махалля: семья
STYLES["bahrom"] = STYLES["dorboz"]; KIT["bahrom"] = KIT["dorboz"]
STYLES["shogird"] = dict(STYLES["boy"], robe=rgb("35508a"), trim=rgb("d8c06a"), sash=rgb("b8862e"), hatc=rgb("2a3a6a"), pants=rgb("8a8a9a"), boots=rgb("4a3a34")); KIT["shogird"] = dict(KIT["boy"], cloth="plain", long=18)      # ученик звездочёта
STYLES["yulduzchi"] = dict(STYLES["elder"], robe=rgb("2c2f6a"), trim=rgb("d8b04a"), sash=rgb("7a4a9a"), hatc=rgb("3a3f82"), hatc2=rgb("d8b04a"), gem=rgb("6ad0e0")); KIT["yulduzchi"] = dict(KIT["elder"], cloth="brocade", stoop=.04)
STYLES["nigora"] = dict(STYLES["trader_w"], robe=rgb("6a3f8a"), trim=rgb("e79ab0"), sash=rgb("c9a24a")); KIT["nigora"] = dict(KIT["trader_w"], stout=-1, iris="6a4326")
MOVES["changer"] = MOVES["changer"] + ["vz_r", "vz_l", "vz_slam", "vz_guard"]      # бой с менялой
MOVES["bandit"] = MOVES["bandit"] + ["kick", "toss"]      # атаман Кара-Буран: пинок и песок в глаза
for w in ("citizen", "citizen_w", "citizen2"): MOVES[w] = MOVES[w] + ["hop"] + ([] if "yawn" in MOVES[w] else ["yawn"])      # толпа у канатов
MOVES["prikaz"] = ["breathe", "stride", "dash", "alert", "spy", "yawn", "doze"]; MOVES["bahrom"] = ["breathe", "stride", "balance", "teeter", "topple", "ankle", "beg", "helped", "offer"]; MOVES["guard"] = None; MOVES["shogird"] = ["breathe", "stride", "dash", "wail", "scrape", "helped", "aim_up"]; MOVES["yulduzchi"] = ["breathe", "stride", "rip", "banish"]
MOVES["emir"] = MOVES["emir"] + ["toast", "em_guard", "em_cut", "em_back", "em_thrust", "em_high", "em_broken"]; MOVES["citizen2"] = MOVES["citizen2"] + ["tray"]; MOVES["nigora"] = ["breathe", "stride", "plead", "bared", "point", "smirk", "rise"]; MOVES["father"] = MOVES["father"] + ["cradled", "lapse"]
SCARF["nigora"] = (rgb("e79ab0"), rgb("fbe4e4"), rgb("c0508a"), rgb("8a3a6a"))
for w in GAZERS: MOVES[w] = MOVES[w] + ["look"]

def tone(c, k):
    """как lit() в fine.gd: тень уходит в лиловый, свет в охру"""
    return c + (v3(.13, .07, .21) - c) * min(1, -k) if k < 0 else c + (v3(1, .94, .74) - c) * min(1, k)

def cloth(kind, st, i, j, front):
    """узор ткани: i — точки вокруг тела от середины груди, j — от плеч вниз; тот же, что рисовал thief.gd"""
    robe, trim = st["robe"], st["trim"]
    if kind == "bare": return st["sleeve"] if j < 9.4 else (trim if j in (13, 15) else robe)
    if kind == "stripe":
        m = int(i + 48) % 6
        return robe if m < 3 else (tone(robe, -.26) if m == 3 else (tone(trim, -.12) if m == 4 else tone(robe, .14)))
    if kind == "ikat":
        m = abs(int(i + 44) % 8 - 4) + abs(int(j + (int(i) & 1)) % 10 - 5)
        if m < 2: return rgb("fff0c4")
        if m < 4: return trim
        if m == 4: return tone(robe, -.35)
        return st["sash"] if m > 8 else robe
    if kind == "brocade":
        x, y = int(i + 45) % 6, int(j) % 6
        if x == 0 and y == 0: return trim
        return tone(trim, -.10) if abs(x - 3) + abs(y - 3) < 2 else robe
    if kind == "mail" and j < 9 and abs(i) < 6: return rgb("a9b8c0") if (int(i + 40) // 2 + int(j) // 2) % 2 else rgb("6f7a88")
    if kind == "patch":                                               # лоскуты с белой стёжкой
        x, y = (int(i) + 48 + 3 * ((int(j) // 6) % 2)) // 7, int(j) // 6
        if (int(i) + 48 + 3 * (y % 2)) % 7 == 0 or int(j) % 6 == 0: return tone(robe, -.3) if (int(i) + int(j)) % 2 else rgb("e0d2ac")
        return [robe, rgb("6f8a72"), rgb("a8583c"), rgb("c2a468"), rgb("56708a"), tone(robe, .15), rgb("8a4a58")][(x * 5 + y * 3) % 7]
    if kind == "mended" and 5 < j < 10 and 4 < i < 11: return rgb("e0d2ac") if i in (5, 10) and int(j) % 2 else rgb("b06a4a")      # заплатка
    if kind == "leather" and int(i - j + 60) % 7 == 0: return tone(robe, -.22)
    return robe


# вор в чужой одежде: платье и шапка того, с кого снял, а голова своя (лицо дорисует face.py). «as_watch» — дозорный
SUITS = ("guard", "watch", "shield", "archer", "captain", "bandit", "merchant", "smith", "cook", "elder", "changer", "citizen", "citizen2", "dervish", "saqqo", "dorboz")
for w in SUITS: MOVES["as_" + w] = None      # вору нужны все движения

# шутка на голове (hush.gd): «guard_sack» — стражник с мешком, «_blind» — шапка съехала на глаза, «_basin» — медный таз
JOKES = ("sack", "blind", "basin"); JOKED = ("guard", "watch", "archer", "shield", "captain", "bandit")
for w in JOKED:
    for q in JOKES: MOVES[w + "_" + q] = "breathe stride dash hurt die search teeter hush_held hush_limp hauled".split()

def build(p, who):
    mine = who.startswith("as_"); who = who[3:] if mine else who
    who, _, joke = who.partition("_") if who.partition("_")[2] in JOKES else (who, "", "")
    st, kit = STYLES[who], KIT[who]; p = dict(p)
    if mine:
        st = dict(st, skin=STYLES["hero"]["skin"], skin2=STYLES["hero"]["skin2"], mustache=False)
        kit = {k: q for k, q in kit.items() if k not in ("stout", "beard", "old", "stoop", "staff", "waterskin", "mood", "iris")}
    kid, woman, stout, kind = kit.get("kid"), kit.get("woman"), kit.get("stout", 0), kit["cloth"]
    robe, trim, sash, skin = st["robe"], st["trim"], st["sash"], st["skin"] * 1.04
    hair, hair2 = st["hair"], st["hair2"]
    if "stoop" in kit: p["lean"] += kit["stoop"]; p["nod"] -= kit["stoop"]
    m = Mesh(); pel, Rh, Rc, at = body.skeleton(p)
    bones = body.legs(m, p, pel, Rh, tone(robe, -.1) if kit["long"] > 18 else tone(st["pants"], .12), tone(st["boots"], .16), tone(st["boots"], .34))
    N = 56; a = np.linspace(0, 2 * pi, N, endpoint=False); off = (a + pi) % (2 * pi) - pi; arc = np.floor(off * 8.0 + .5)
    fat = stout * .7
    # --- корпус
    zs = np.linspace(-1.0, 12.2, 15); P = np.empty((15, N, 3)); C = np.empty((15, N, 3))
    w = np.interp(zs, [-2, 1, 3.5, 8, 10.5, 12.2], [6.9, 6.7, 6.3, 7.6, 6.7, 3.2]) + fat; d = np.interp(zs, [-2, 1, 3.5, 8, 10.5, 12.2], [5.3, 5.2, 4.9, 5.4, 4.7, 2.8]) + fat * .9
    if woman: w -= np.interp(zs, [2, 8, 12], [.7, 1.3, .3])
    shirt = st.get("shirt", LINEN)
    for i, z in enumerate(zs):
        cut = np.interp(z, [3, 5, 12], [0.0, 0.16, 0.62]) if kit.get("collar") else 0
        for j, q in enumerate(a):
            P[i, j] = at(w[i] * sin(q), d[i] * cos(q), z)
            u = abs(off[j])
            C[i, j] = tone(shirt, -.05) if u < cut else (trim if cut and u < cut + .2 and z > 3 else cloth(kind, st, arc[j], 12 - z, u < 1))
    m.grid(P, C, TORSO)
    # --- подол: расходится вслед за коленями, полы чуть отстают от шага
    hem = max(1.6, 30.0 - kit["long"]); top = pel[2] + 2.4
    hs = np.linspace(top, hem, max(5, int(top - hem) + 1)); n = len(hs); P = np.empty((n, N, 3)); C = np.empty((n, N, 3))
    pts = np.array([q0 + (q1 - q0) * t for b in bones for q0, q1 in ((b[0], b[1]), (b[1], b[2]), (b[2], b[3])) for t in np.linspace(0, 1, 9)])
    fr = Rh @ rz(p["twist"] * .4) if kit["long"] > 18 else Rc
    side, fwd = fr @ v3(-1, 0, 0), fr @ v3(0, -1, 0); side[2] = fwd[2] = 0; waist = at(0, 0, 2.4)
    flare = (3.4 if kit["long"] > 25 else 2.6) if st["skirt"] else 1.6
    for i, h in enumerate(hs):
        k = i / (n - 1); dz = np.abs(pts[:, 2] - h); near = pts[dz < 4.4]; thick = np.sqrt(4.7 ** 2 - dz[dz < 4.4] ** 2)
        c = waist * (1 - min(1, k * 2)) + v3(pel[0], pel[1], 0) * min(1, k * 2) + v3(0, p["drift"] * k * 1.7, 0); c[2] = h
        rw, rd = 6.6 + fat + flare * k, 5.2 + fat * .9 + flare * .85 * k
        for j, q in enumerate(a):
            dirv = side * sin(q) + fwd * cos(q); dirv = dirv / max(.01, np.linalg.norm(dirv))
            r = 1 / np.sqrt((sin(q) / rw) ** 2 + (cos(q) / rd) ** 2)
            if len(near) and i: r = max(r, min(((near - c) @ dirv + thick).max(), r + 10))      # верхнее кольцо держит пояс
            r += .45 * cos(q * 8 + p["drift"]) * k                    # складки
            P[i, j] = c + dirv * r
            t = cloth(kind, st, arc[j], 10 + i, abs(off[j]) < 1); u = abs(off[j])
            if st["skirt"] and not woman and kind != "apron": t = tone(robe, -.45) if u < .07 else (trim if u < .2 else t)
            if i >= n - 2: t = trim if i == n - 1 or j % 3 else t
            C[i, j] = t if kind == "ikat" or cos(q * 8 + p["drift"]) > -.4 else tone(t, -.13)
    m.grid(P, C, TORSO)
    # --- пояс
    ring = lambda z, wx, wy: [at(wx * sin(q), wy * cos(q), z) for q in np.linspace(0, 2 * pi, 25)]
    m.tube(ring(3.2, 6.9 + fat, 5.4 + fat * .9), [1.3] * 25, sash, SASH, cap=False, n=8)
    front = 5.6 + fat * .9
    m.ball(at(0.4, front + .7, 3.2), (1.9, 1.1, 1.6), st["buckle"], SASH, Rc)
    dr = p["drift"]
    if kind in ("stripe", "ikat", "plain"): m.tube([at(-2.4, front + .3, 2.4), at(-3.0, front + 1.2 - dr * .5, -.6), at(-3.2, front + 1.6 - dr, -4)], [1.0, 1.1, 1.2], tone(sash, .1), SASH, flat=.5)
    # --- доспех, фартук, кошель, бусы
    if kind == "mail":
        m.ball(at(0, front - .2, 8.2), (1.9, .9, 1.9), trim, GEAR, Rc); m.ball(at(0, front + .5, 8.2), (.8, .6, .8), st["robe2"], GEAR, Rc)
        m.tube(ring(5.0, 6.8 + fat, 5.5 + fat), [.55] * 25, trim, GEAR, cap=False, n=6)
    if kind == "apron":
        leather = tone(rgb("8a5236"), .1) if who == "smith" else tone(LINEN, .1)
        rows = 12; Q = []; D = []
        for i in range(rows):
            t = i / (rows - 1); z = 9.4 - t * (17 if who == "smith" else 14); wide = 3.6 + min(1, t * 2.4) * 2.6
            out = front + .4 + max(0, -z) * .32 + (max(0, max((-(b[1][1]) + pel[1]) for b in bones) - 3) * min(1, max(0, -z) / 5) if z < 0 else 0)
            Q.append([at(wide * x, out - abs(x) ** 2 * 1.5, z) for x in np.linspace(-1, 1, 9)] + [at(wide * x, out - 1.2 - abs(x) ** 2 * 1.5, z) for x in np.linspace(1, -1, 9)])
            spot = who == "cook" and i in (5, 8)
            D.append([rgb("e6b04a") if spot and x in (3, 6) else (tone(leather, -.2) if i == rows - 1 or x in (0, 8) else leather) for x in range(9)] + [leather] * 9)
        m.grid(np.array(Q), np.array(D), GEAR)
        for s in (1, -1): m.tube([at(s * 3.2, front, 9.2), at(s * 3.6, 0, 12.4)], [.7, .7], tone(leather, -.25), GEAR, n=6)
        if who == "smith": m.tube([at(6.8, 3.0, 2.2), at(7.2, 3.2, -3.4)], [.8, .8], rgb("6a4424"), GEAR, n=6); m.ball(at(6.8, 3.2, 2.6), (1.4, 2.6, 1.3), rgb("b9c4cc"), GEAR, Rc)
    if kit.get("purse"):
        bag = at(-7.3, 1.2, .6 + p["bag"]); m.ball(bag, (2.0, 2.8, 2.9), rgb("a4643a"), POUCH, Rc); m.ball(bag + v3(0, 0, 2.2), (1.4, 1.8, .8), GOLD, POUCH, Rc)
    if kit.get("beads"):
        for t in np.linspace(-1.1, 1.1, 7): m.ball(at(5.2 * sin(t), front - .4 - 1.0 * abs(t), 7.4 + 2.6 * abs(t) ** 1.5), (.95, .8, .95), trim if int(round(t * 3)) % 2 == 0 else tone(trim, .4), GEAR, n=6)
        m.ball(at(0, front + .1, 6.0), (1.4, .9, 1.4), rgb("c0304a") if who == "emir" else rgb("3bd0b4"), GEAR, Rc, 8)
    if kit.get("waterskin"):                                          # бурдюк: пузатая шкура за спиной, горловина под левой рукой
        m.tube([at(7.0, -6.4, 9.0), at(4.0, -9.4, 6.0), at(-1.5, -10.4, 2.6), at(-6.0, -8.4, .4), at(-9.0, -3.4, .6)], [1.6, 4.4, 5.6, 3.8, 1.5], np.array([rgb("6a4224"), rgb("8a5a34"), rgb("946238"), rgb("8a5a34"), rgb("4a2c18")]), POUCH, n=14)
        line = [at(-6.4, 1.0, 10.4), at(-1, 5.8, 8.6), at(5.6, 4.4, 4.0), at(6.8, -4, 6.0)]; m.tube(line, [.9] * 4, rgb("5a3820"), GEAR, n=7)
        if p["lean"] > .4: m.ball(at(-9.6, -1.8, .4), (1.4, 1.4, 1.4), rgb("9fd4e8"), GEAR, n=6)
    # --- руки
    sleeve = st["sleeve"] if st["vest"] and "sleeve" in st else (tone(robe, .08) if kind != "leather" or who != "bandit" else tone(robe, .2))
    wide = 7.2 + fat * .8 - (1.0 if woman else 0)
    rad = (2.7, 2.7, 2.8, 2.9) if woman or who in ("elder", "emir", "changer") else ((2.5, 2.4, 2.3, 2.0) if kid or kit.get("slim") else (2.8, 2.7, 2.6, 2.2))
    grip = body.arms(m, p, Rc, at, sleeve, sleeve if kind == "bare" else trim, skin, tone(st["trim"], -.12) if kind == "mail" else None, wide, rad)
    if kit.get("staff"):
        if p["splay"]:                                                # сидит: посох на плече, в правой чаша
            m.tube([at(-8.6, 3.4, -7), at(-9.6, 1.0, 4), at(-10.4, -2.0, 25)], [.9, .9, .9], rgb("7a5232"), GEAR, n=7)
        else:
            q = at(p["hand_l"][0], p["hand_l"][1], 10 + p["hand_l"][2]); top = q + v3(0, -1.5, 24); m.tube([q - v3(0, -.8, max(3, q[2] - 1.5)), q, top], [.95, .95, .95], rgb("7a5232"), GEAR, n=7); m.ball(top, (1.9, 1.9, 1.9), rgb("5a3820"), GEAR, n=8)
        c = grip + v3(0, -1.6, 1.8) if p["splay"] else at(-1.2, 6.8, 1.0)
        m.tube([c + v3(0, 0, -1.6), c, c + v3(0, 0, 1.6), c + v3(0, 0, 1.5)], [1.4, 3.4, 4.0, 2.9], np.array([rgb("8a5a34"), rgb("a06c3e"), rgb("d8a860"), rgb("3a2418")]), GEAR, cap=False, n=12)
        if p["splay"]: m.ball(c + v3(0, 0, .7), (2.8, 2.8, .7), rgb("e8b84a"), GEAR, n=7)
    if p.get("sack"): grain_sack(m, p["sack"], grip if p["sack"][3] < .3 else None)
    hands = lambda dz: (at(p["hand_r"][0], p["hand_r"][1], 10 + p["hand_r"][2] + dz) + at(p["hand_l"][0], p["hand_l"][1], 10 + p["hand_l"][2] + dz)) * .5
    if p.get("jug"): clay_jug(m, hands(0) + v3(0, .6, -4.6))
    if p.get("bundle"):                       # сложенный халат стопкой, перевязан
        c = hands(1.6) + v3(0, 1.2, 0)
        for k, col in enumerate(("e6dcc0", "3f7fae", "e6dcc0", "3f7fae") if who != "bahrom" else ("d04434", "f2c230", "d04434", "2a8a8a")): m.ball(c + v3(0, 0, 2.3 * k), (6.4 - .2 * k, 4.6, 1.7), rgb(col), GEAR, n=10)
        m.ball(c + v3(0, .3, 3.6), (1.3, 4.9, 5.6), rgb("b23a2e"), GEAR, n=8)
    if p.get("yoke"):
        dx, dy = p["yoke"]; wood = rgb("8a5a34"); yk = [at(x, -1.5, 12.4 - .012 * x * x) for x in (-16, -8, 0, 8, 16)]; m.tube(yk, [.9, 1.2, 1.3, 1.2, .9], wood, GEAR, n=8)
        for e in (yk[0], yk[-1]):
            b = e + v3(dx * .5, dy, -13.0); m.tube([e, b + v3(0, 0, 4.6)], [.45, .45], rgb("d8c49a"), GEAR, n=6)
            m.tube([b + v3(0, 0, h) for h in (-3.4, -2.6, 0, 2.6, 4.4, 5.6)], [2.4, 3.2, 4.0, 3.4, 2.1, 2.6], np.array([rgb("8a4428"), rgb("d07a44"), rgb("d07a44"), rgb("2f9a98"), rgb("d07a44"), rgb("8a4428")]), GEAR, n=14)
    if p.get("pitch") is not None:            # льёт: кувшин лежит в руках носиком вперёд, струя до земли
        u = p["pitch"]; a, b = at(1.6, 7.4, 12.6), at(1.6, 14.6, 8.8 - .5 * u); lip = b + (b - a) * .05
        m.tube([a + (b - a) * h for h in (0, .08, .3, .52, .66, .84, 1.0)], [2.4, 3.6, 4.5, 4.4, 3.4, 2.0, 2.7], np.array([rgb("8a4428"), rgb("d07a44"), rgb("d07a44"), rgb("2f9a98"), rgb("d07a44"), rgb("8a4428"), rgb("d07a44")]), GEAR, n=14)
        w = at(1.6, 17.0, -7.0); m.tube([lip, at(1.6, 16.2, 5.0), at(1.6, 16.9, -1.5), w + v3(0, 0, .6)], [.9, 1.1, 1.0 + .2 * u, 1.2], rgb("9adcf0"), GEAR, n=7)
        m.ball(w + v3(0, 0, .5), (3.6 + .6 * u, 3.2 + .5 * u, .5), rgb("6ab8d8"), GEAR, n=10)
    if p.get("shard"): m.ball(grip + v3(0, 0, -.6), (1.7, 1.2, 1.5), rgb("d07a44"), GEAR, n=6)
    if p.get("scrap") or p.get("halves") or p.get("paper") is not None:      # бумага: клочок карты, две половины, записка
        gl = at(p["hand_l"][0], p["hand_l"][1], 10 + p["hand_l"][2])
        def leaf(q, w, h, col, tilt=0.0): m.ball(q, (w, 1.1, h), rgb(col), GEAR, rz(0) @ ry(tilt), 6)
        if p.get("scrap"): leaf(grip + v3(0, -.6, -1.4), 3.0, 2.6, "e8d6a4", .3)
        elif p.get("halves"): leaf(grip + v3(0, -.8, 1.2), 3.6, 4.4, "e8d6a4", .25); leaf(gl + v3(0, -.8, 1.2), 3.6, 4.4, "dcc690", -.3)
        elif p["paper"] > .5: leaf(hands(2.2) + v3(0, -.6, 0), 4.4, 3.6, "f2e8cc")
        else: m.ball(grip + v3(0, -1.0, .4), (2.2, 2.0, 1.9), rgb("f2e8cc"), GEAR, n=6)
    if p.get("tray"):                         # медный поднос с пиалами и чайником
        w, r = p["tray"]; c = hands(1.4) + v3(0, .4, 0); m.ball(c, (8.8, 5.6, .9), rgb("d89a3a"), GEAR, n=16); m.ball(c + v3(0, 0, .5), (7.4, 4.4, .7), rgb("f0c868"), GEAR, n=14)
        for k, (x, y) in enumerate(((-4.6, 1.2), (4.6, 1.0), (1.8, -2.0))): m.ball(c + v3(x + w * (.8 if k % 2 else -.7), y, 1.9 + r * (k % 2)), (2.0, 1.8, 1.5), rgb("eef2ec"), GEAR, n=8); m.ball(c + v3(x, y, 3.0 + r * (k % 2)), (1.4, 1.3, .5), rgb("a8562a"), GEAR, n=6)
        m.ball(c + v3(-.8, .8, 3.0 + r * .5), (2.6, 2.4, 2.6), rgb("2f6fae"), GEAR, n=9); m.ball(c + v3(-.8, .8, 5.6 + r * .5), (1.0, 1.0, .8), rgb("f0c868"), GEAR, n=6)
    if p.get("bowl"): c = grip + v3(0, -.6, 2.4); m.tube([c + v3(0, 0, -2.0), c, c + v3(0, 0, 1.8)], [1.0, 2.8, 3.6], rgb("f0c050"), GEAR, n=12); m.ball(c + v3(0, 0, 1.7), (2.8, 2.8, .7), rgb("8a2438"), GEAR, n=8)
    if p.get("bruise"):
        for h in ("hand_r", "hand_l"): m.ball(at(p[h][0] * 1.02, p[h][1] - 2.6, 10 + p[h][2] + 1.6), (2.3, 1.9, 1.7), rgb("7a3c86"), GEAR, n=6)
    if "purse" in p: c = grip + v3(0, 0, 2.6 + p["purse"]); m.ball(c, (3.0, 2.8, 3.0), rgb("d89a3a"), GEAR, n=8); m.ball(c + v3(0, 0, 3.2), (1.6, 1.6, 1.0), rgb("8a2f28"), GEAR, n=6)
    if p.get("weight") and who in ("abdulla", "ali"): iron_weight(m, at(p["hand_l"][0] if who == "abdulla" else 0, p["hand_l"][1] + .6, 11.6 + p["hand_l"][2]))
    # --- голова
    neck = at(0, 0.3, 11.6); Rk = rz(p["look"]) @ rx(p["nod"]) @ rx(p["lean"] * 0.35)
    head = neck + rx(p["lean"] * 0.7) @ v3(0, -0.8, 11.0); jaw = 1.03 if stout > 0 else (.96 if woman else 1.0)
    hp = lambda x, f, z: head + Rk @ v3(-x, -f, z)
    m.tube([neck - v3(0, 0, 1), head], [2.7, 2.7], st["skin2"], HEAD)
    if mine: marks = thief_head(m, hp, Rk, p, st["hat"] == "hair", st["hat"] != "hood" and not kit.get("mask"))
    else: folk_head(m, hp, Rk, st, kit, who if joke != "sack" else "sack", jaw, skin, hair, woman)
    sway = p["sway"]
    if not mine: m.ball(hp(0, -1.9, .4 if joke != "blind" else -1.6), (9.7, 8.9, 9.3 if joke != "blind" else 7.6), hair, HAIRS, Rk, 18)
    if joke in ("sack", "basin"): JOKE[joke](m, hp, Rk, sway)
    if joke == "sack": pass
    elif kit.get("mask"):                                               # платок до глаз
        m.ball(hp(0, 1.0, -5.6), (9.5, 9.1, 5.0), st["scarf"], HAT, Rk, 14)
        for s in (0, 1): m.tube([hp(-1 + 2 * s, -8, -4), hp(-2 + 4 * s, -11, -7 - s * 2)], [1.8, 1.2], st["scarf2"] * 1.2, HAT, flat=.5)
    elif st["mustache"] and not joke: whiskers(m, hp, Rk, st, kit, who)
    if joke in ("blind", "basin") and not kit.get("mask"):             # рот раскрыт от удивления
        m.ball(hp(0, 8.1, -5.1), (1.7, .7, 1.3), rgb("4a2a30"), BEARD, Rk, 9)
    if joke == "blind" and who == "archer":                          # капюшон натянут на нос
        hats(m, hp, Rk, st, kit, who, sway, p); a = np.linspace(0, 2 * pi, 48, endpoint=False); zc = (-3.6, -2.6, 0, 3, 6, 8.6, 10.6, 11.9, 12.3); rc = (11.2, 11.5, 11.5, 11.3, 10.6, 9.0, 6.6, 3.4, .2)
        m.grid(np.array([[hp(r * sin(q) + .3 * sin(q * 3) * (z < 0), -.5 + r * .96 * cos(q), z + (.9 * sin(q) if z < 0 else 0)) for q in a] for z, r in zip(zc, rc)]), np.array([[trim if i == 0 else tone(st["hatc"], -.12 if cos(q * 9) < -.5 else .05) for q in a] for i in range(9)]), HAT)
    elif joke == "blind":                                            # шапка сползла на нос и набок
        Rt = Rk @ ry(.16) @ rx(.10); c = hp(0, .9, -4.2); hats(m, lambda x, f, z: c + Rt @ v3(-x * 1.04, -f * 1.04, z), Rt, st, kit, who, sway, p)
    elif not joke: hats(m, hp, Rk, st, kit, who, sway, p, mine)
    if kit.get("braids"):
        for s in (1, -1):
            m.tube([hp(s * 8.2, -1, -4), hp(s * 9.2, .5 + sway, -10), hp(s * 8.6, .5 + sway * 2, -16)], [1.9, 1.6, 1.2], hair * 1.3, TAIL, n=8); m.ball(hp(s * 8.6, .5 + sway * 2, -16.6), (1.5, 1.5, 1.2), trim, TAIL, n=6)
    eyes = [(hp(s * 4.1, 7.0, -0.8), Rk @ unit(v3(-s * 0.55, -1, 0))) for s in (1, -1)]
    face = {"eyes": eyes, "tear": p.get("tear"), "gape": p.get("gape"), "smirk": p.get("smirk"), "nose": (hp(0, 9.3, -2.4), Rk @ v3(0, -1, 0)), "mouth": (hp(0, 7.8, -6.2 if not st["mustache"] else -7.4), Rk @ v3(0, -1, 0)), "blink": p["blink"],
        "iris": rgb(kit.get("iris", "6a4326")), "brow": hair2 if kit.get("old") else hair, "mood": kit.get("mood", 0), "lash": woman, "lips": None if kit.get("mask") else (rgb("c0404a") if woman else rgb("9a463c"))}
    if mine:
        face.pop("iris"); face.pop("brow"); face["mood"] = 0
        if not kit.get("mask"): face.pop("lips")
        mesh = m.done(); sort = np.zeros(len(mesh[0]))
        for k, what in marks: sort[k:] = what
        face.update(loc=(mesh[0] - head) @ Rk * v3(-1, -1, 1), kind=sort, head=(head, Rk @ v3(0, 0, 1)), side=(head, Rk @ v3(-1, 0, 0)))
        return body.lay(mesh, grip, face, p)
    if joke: face["eyes"] = []; face["lips"] = None
    face["head"] = (hp(0, -.6, 9.6), Rk @ v3(0, 0, 1))               # макушка: таблица crown.py
    mesh, grip, face = body.lay(m.done(), grip, face, p)
    if kid:                                                          # ребёнок: ростом меньше, а голова почти взрослая
        v, ids = mesh[0], mesh[3]; big = np.isin(ids, (HEAD, HAIRS, HAT, TAIL)); c = head.copy()
        if p["fall"]: c = rx(-p["fall"]) @ c + v3(0, -25 * sin(p["fall"]), 5.5 * sin(p["fall"]))
        grow = lambda q: ((q - c) * 1.16 + c - v3(0, 0, .6)) * .80
        v[big] = grow(v[big]); v[~big] *= .80; grip = grip * .80
        for k in ("nose", "mouth"): face[k] = (grow(face[k][0]), face[k][1])
        face["eyes"] = [(grow(q), e) for q, e in face["eyes"]]
    return mesh, grip, face


def grain_sack(m, q, hand):
    """мешок Али: насыпан едва до половины, верх пустой и висит"""
    x, f, z, sag = q; c = v3(-x, -f, z); jute, dark = rgb("d2b078"), rgb("9a7444"); N = 28; a = np.linspace(0, 2 * pi, N, endpoint=False)
    wide = 6.6 + 1.0 * sag; rows = [(-5.6, .5), (-5.2, .82), (-3.4, 1.0), (-1.0, .98), (1.4 - .8 * sag, .80), (3.4 - 1.6 * sag, .56), (5.2 - 2.4 * sag, .40), (6.4 - 2.8 * sag, .26)]
    lean = v3(-1.4 * sag, 0, 0); P = np.array([[c + v3(wide * r * sin(u) * (1 + .05 * cos(5 * u)), wide * r * .86 * cos(u), h) + lean * max(0, h) * .4 for u in a] for h, r in rows])
    m.grid(P, np.array([[tone(jute, -.24 if cos(6 * u + h) < -.6 else (.10 if (i + j // 2) % 2 else -.02)) for j, u in enumerate(a)] for i, (h, r) in enumerate(rows)]), POUCH)
    top = c + v3(0, 0, rows[-1][0]) + lean * 1.6
    m.tube([top - v3(0, 0, 1.0), top, top + v3(0, 0, 2.2)], [2.0, 1.2, 2.9], np.array([jute, dark, tone(jute, .12)]), POUCH, n=10)
    if hand is not None: m.tube([top + v3(0, 0, 1.4), top * .5 + hand * .5 + v3(0, 0, 1.2), hand], [2.0, 1.4, 1.3], np.array([jute, jute, dark]), POUCH, n=8)

def clay_jug(m, c):
    """глиняный кувшин с бирюзовым пояском, как на базаре"""
    clay, dark, blue, milk = rgb("d07a44"), rgb("8a4428"), rgb("2f9a98"), rgb("f2e4c4")
    m.tube([c + v3(0, 0, h) for h in (-1.6, 0, 2.6, 5.0, 6.6, 8.6, 10.6, 12.0, 13.4)], [2.6, 3.8, 5.2, 5.4, 5.0, 3.8, 2.3, 2.1, 3.0], np.array([dark, clay, clay, milk, blue, clay, clay, dark, clay]), GEAR, n=16)

def iron_weight(m, c):
    """гиря: чугунный колокольчик с латунным кольцом"""
    iron, brass = rgb("5a6478"), rgb("f2c04c")
    m.tube([c + v3(0, 0, -.6), c + v3(0, 0, .8), c + v3(0, 0, 3.2), c + v3(0, 0, 5.0)], [3.2, 3.6, 2.9, 1.7], np.array([tone(iron, -.2), iron, iron, tone(iron, .2)]), GEAR, n=14)
    m.tube([c + v3(3.65 * sin(u), 3.65 * cos(u), 1.0) for u in np.linspace(0, 2 * pi, 19)], [.6] * 19, brass, GEAR, cap=False, n=6)
    m.tube([c + v3(1.9 * sin(u), 0, 7.0 + 1.9 * cos(u)) for u in np.linspace(0, 2 * pi, 15)], [.75] * 15, brass, GEAR, cap=False, n=6)


def sack(m, hp, Rk, sway):
    """холщовый мешок: два уголка торчат, под подбородком верёвка"""
    N = 48; a = np.linspace(0, 2 * pi, N, endpoint=False); jute, dark = rgb("c9a56c"), rgb("9a7444")
    zc = (-13.6, -12.2, -10.2, -9.0, -7.0, -4.6, -2.0, 1.5, 5.0, 8.0, 10.0, 11.4, 12.0); rc = (9.6, 8.6, 6.4, 6.6, 8.9, 11.0, 12.0, 12.2, 12.0, 11.2, 9.0, 5.4, .3)
    P = np.array([[hp((r * (1 + .13 * (abs(sin(q)) ** 6) * (z > 5)) + .45 * cos(q * 7 + z * .4)) * sin(q), -.7 + (r + .45 * cos(q * 7 + z * .4)) * .9 * cos(q), z) for q in a] for z, r in zip(zc, rc)])
    m.grid(P, np.array([[tone(jute, -.2 if cos(q * 7 + z * .4) < -.55 else (.12 if (j // 2 + i) % 2 else -.03)) for j, q in enumerate(a)] for i, z in enumerate(zc)]), HAT)
    for s in (1, -1): m.tube([hp(s * 7.6, -.7, 9.0), hp(s * 10.4, -.9 - sway * .2, 11.6), hp(s * 12.2, -1.1 - sway * .5, 13.0)], [3.2, 2.1, .7], np.array([jute, jute, dark]), HAT, n=9)
    m.tube([hp(7.2 * sin(q), -.7 + 6.6 * cos(q), -9.8) for q in np.linspace(0, 2 * pi, 25)], [1.15] * 25, rgb("6e4a2a"), GEAR, cap=False, n=7)
    for s in (1, -1): m.tube([hp(0, 6.4, -9.8), hp(s * 2.6, 7.4, -9.0), hp(s * 3.4, 7.8 - sway * .3, -13.6)], [1.0, .9, .6], rgb("6e4a2a"), GEAR, n=6)

def basin(m, hp, Rk, sway):
    """медный таз вверх дном, сидит на бровях"""
    dome_basin(m, lambda x, y, z: hp(x, -y - .4, z + .3))

def dome_basin(m, at, part=HAT, rim=GEAR):
    N = 48; a = np.linspace(0, 2 * pi, N, endpoint=False); cu = rgb("bf5f34"); lite, deep = rgb("ee9a5c"), rgb("7a3420")
    zc = (0.0, 1.6, 3.4, 4.2, 5.0, 8.6, 10.6, 11.8, 12.2, 12.0); rc = (12.8, 12.9, 12.8, 12.5, 12.7, 12.0, 10.8, 8.6, 6.0, .2)
    def paint(i, q):
        return deep if i == 3 else (lite if i == 6 else cu)             # желобок по кругу и блик на сгибе
    m.grid(np.array([[at(r * sin(q), r * .97 * cos(q), z) for q in a] for z, r in zip(zc, rc)]), np.array([[paint(i, q) for q in a] for i in range(len(zc))]), part)
    m.grid(np.array([[at(r * sin(q), r * .97 * cos(q), z) for q in a] for z, r in ((.4, 12.6), (3.4, 11.6), (3.6, .2))]), deep, 11)     # изнанка
    m.tube([at(13.9 * sin(q), 13.5 * cos(q), .2) for q in np.linspace(0, 2 * pi, 37)], [1.15] * 37, lite, rim, cap=False, n=7)
    for s in (1, -1): m.tube([at(s * 12.8, w, 6.2 - 3.4 * sin(u)) + (at(s * (1.6 + 1.0 * sin(u)), 0, 0) - at(0, 0, 0)) for u, w in ((0, -3), (.8, -2.4), (1.57, 0), (.8, 2.4), (0, 3))], [.85] * 5, lite, rim, n=6)      # ушки
JOKE = {"sack": sack, "basin": basin}


def folk_head(m, hp, Rk, st, kit, who, jaw, skin, hair, woman):
    m.ball(hp(0, 0.8, -0.8), (9.2 * jaw, 8.5, 8.9), skin, HEAD, Rk, 16)
    if who != "sack": m.ball(hp(0, 9.3, -2.8), (1.3 if not woman else 1.0, 1.5, 1.3), skin * 1.08, HEAD, Rk, 6)
    ears = st["hat"] != "hood"
    for s in (1, -1):
        if ears: m.ball(hp(s * 9.4 * jaw, -0.2, -2.2), (1.3, 1.9, 2.5), skin * .95, HEAD, Rk, 8)
    if woman or who == "changer": m.ball(hp(-9.9, .4, -5.4), (.9, .9, 1.2), GOLD, HEAD, n=6)

def thief_head(m, hp, Rk, p, bare_, ears):
    """та же голова, что в body.py; под шапкой остаются виски, затылок и чёлка"""
    marks = [[m.k, 3]]
    m.ball(hp(0, 0.8, -0.8), (9.2, 8.5, 8.9), body.SKIN, HEAD, Rk, 16); m.ball(hp(0, 9.3, -2.6), (1.3, 1.5, 1.2), body.SKIN * 1.08, HEAD, Rk, 6); marks.append([m.k, 2])
    for s in (1, -1) if ears else (): m.ball(hp(s * 9.4, -0.2, -2.2), (1.3, 1.9, 2.5), body.SKIN * .95, HEAD, Rk, 8)
    marks.append([m.k, 1]); sway = p["sway"]
    m.ball(hp(0, -1.7, .6), (9.7, 9.0, 9.3), body.HAIR, HAIRS, Rk, 18)
    if bare_:
        for k in range(56):
            el = .25 + 1.25 * ((k * .618) % 1.0); az = k * 2.39996; d = v3(sin(az) * cos(el), cos(az) * cos(el), sin(el))
            if d[1] < -.25 and el < .75: continue
            q = hp(0, -1.3, 1.6) + Rk @ (d * 8.0); lean = Rk @ unit(d * v3(.7, 1, 1) + v3(.55 * sin(k * 3.1), .3 * cos(k * 2.3) + .14 * sway, .1 + .25 * sin(k * 1.7)))
            tip = q + lean * (3.2 + 1.9 * ((k * .37) % 1.0)) * (1.0 if el < 1.0 else .35) + v3(0, sway * .8, 0); m.tube([q, q * .5 + tip * .5, tip], [2.5, 1.7, .3], body.HAIR, HAIRS, n=8)
    for x, l in ((-7.4, 6.4), (-4.6, 5.2), (-1.8, 4.0), (1.4, 5.0), (4.6, 4.0), (7.4, 6.4)):
        q = 8.9 - x * x * .055; m.tube([hp(x * .8, 5.6, 8.2 if bare_ else 4.6), hp(x, q - .4, 7.0 if bare_ else 4.4), hp(x + 1.0 + sway * .4, q, 7.4 - l)], [2.6, 2.0, .4], body.HAIR, HAIRS, n=8)
    marks.append([m.k, 0])
    return marks

def whiskers(m, hp, Rk, st, kit, who):
    must = st["must"]; n = kit.get("beard", 0)
    if n:                                                            # борода клином, у аксакала на грудь
        m.ball(hp(0, 3.0, -5.9), (8.7, 6.6, 4.6), must, BEARD, Rk, 12)
        m.tube([hp(0, 7.4, -7), hp(0, 8.6, -9.5 - n * .35), hp(0, 8.4, -10.2 - n)], [4.6, 3.4, .5], np.array([must, must, tone(must, -.12)]), BEARD, side=Rk @ v3(1, 0, 0), flat=.7)
    up = 1.4 if who == "captain" else 0
    for s in (1, -1): m.tube([hp(s * .4, 9.4, -4.7), hp(s * 2.8, 8.9, -4.9), hp(s * 5.4, 7.8, -6.0 + up)], [1.15, 1.25, .5], tone(must, .1), BEARD, n=8)

def hats(m, hp, Rk, st, kit, who, sway, p, mine=False):
    hat = st["hat"]; N = 48; a = np.linspace(0, 2 * pi, N, endpoint=False)
    cap, low, trim = st.get("hatc"), st.get("hatc2"), st["trim"]
    def dome(zc, rc, col, back=-.7, part=HAT):
        P = np.array([[hp(r * sin(q), back + r * .97 * cos(q), z) for q in a] for z, r in zip(zc, rc)])
        m.grid(P, np.array([[col(i, z, q) for q in a] for i, z in enumerate(zc)]), part)
    if hat == "turban":
        big = kit.get("big", 0); zc = np.linspace(2.8, 12.2 + big, 12)
        rc = np.interp(np.linspace(0, 1, 12), [0, .12, .42, .72, 1], [9.8, 11.3 + big * .6, 12.0 + big, 10.2 + big, 5.2])
        steel = who == "shield"
        def wound(i, z, q):
            t = ((q * 9 + z * 2.2) % 9); c = tone(cap, .1)
            return tone(low, -.12) if i == 0 else (tone(c, -.26) if t < 1.6 else (tone(c, .3) if t < 3 else c))
        dome(zc, rc, wound)
        tip = st.get("gem", trim) if not steel else rgb("9fb0bd")
        dome([10.6 + big, 13.0 + big, 14.4 + big, 15.0 + big] if not steel else [9, 12.5, 15.5, 19], [6.2, 5.0, 2.8, .1] if not steel else [7.5, 5.6, 2.4, .1], lambda i, z, q: tone(tip, .08))
        m.ball(hp(0, 11.2 + big, 6.6), (1.9, 1.0, 2.2), trim, HAT, Rk, 8); m.ball(hp(0, 12.0 + big, 6.6), (1.0, .7, 1.2), st.get("gem", trim), HAT, Rk, 8)
        if kit.get("plume"):
            c = rgb("f4efe2") if not steel else rgb("d04434")
            m.tube([hp(0, 11.2 + big, 8.4), hp(.4, 11.6 + big - sway * .4, 13), hp(1.4, 10 + big - sway, 17.5 + big)], [.7, 1.5, .5], np.array([trim, c, c]), HAT, n=8)
        if kit.get("tail"):
            m.tube([hp(3, -9.8, 4), hp(4.2, -11.4 - sway * .3, -3), hp(4.4, -10.8 - sway, -10), hp(4.4, -10.6 - sway * 1.3, -12)], [2.0, 2.2, 2.2, 2.0], np.array([tone(cap, -.05)] * 3 + [trim]), HAT, side=Rk @ v3(1, 0, 0), flat=.4)
    elif hat == "hood" and who == "archer":
        m.ball(hp(0, -1.5, 1.4), (10.7, 9.9, 9.9), tone(cap, .04), HAT, Rk, 18)
        P = []; C = []
        for i, z in enumerate(np.linspace(3, -6.5, 12)):
            t = i / 11
            def r(q):
                u = abs((q + pi) % (2 * pi) - pi); return np.interp(u, [.75, 1.15], [2.0, 10.5 + (.8 + .35 * cos(q * 9)) * t])
            P.append([hp(r(q) * sin(q), -1.2 + r(q) * .92 * cos(q) - sway * t, z) for q in a]); C.append([trim if i == 11 else (tone(cap, -.14) if cos(q * 9) < -.5 else cap) for q in a])
        m.grid(np.array(P), np.array(C), HAT)
    elif hat == "hood":                                               # платок: набивной узор, кайма, складки, край через плечо
        base, mark, dot, edge = SCARF[who]; a = np.linspace(0, 2 * pi, 120, endpoint=False)
        def cloth_(q, z):
            fold = cos(q * 8 + z * .35)
            if z < -9.6: return tone(edge, -.2 if fold < -.4 else .05)
            if z < -11.0 + 2.6 and z > -9.6: return dot
            u = (q / (2 * pi) * 14 + (int(np.floor((z + 40) / 5.2)) % 2) * .5) % 1.0; v = ((z + 40) / 5.2) % 1.0
            d = abs(u - .5) * 1.25 + abs(v - .5)
            c = dot if d < .17 else (mark if d < .37 else base)
            return tone(c, -.24) if fold < -.62 else c
        zc = np.concatenate([np.linspace(11.3, 3, 14), np.linspace(2.2, -11.4, 22)]); P = []; C = []
        for z in zc:
            t = max(0, (3 - z) / 14.4); cr = 10.7 * np.sqrt(max(.002, 1 - ((z - 1.4) / 9.95) ** 2)) if z > 3 else 10.6
            def r(q):
                u = abs((q + pi) % (2 * pi) - pi); full = cr + (2.2 * t + (.2 + .75 * t) * cos(q * 8 + z * .35))
                if z > 5.2: return full
                return np.interp(u, [.75, 1.1], [2.0, full])
            P.append([hp(r(q) * sin(q), -1.3 + r(q) * .93 * cos(q) - sway * t, z) for q in a]); C.append([cloth_(q, z) for q in a])
        m.grid(np.array(P), np.array(C), HAT)
        brow = np.linspace(-1.25, 1.25, 15)                           # валик надо лбом и вдоль щёк
        m.tube([hp(10.7 * sin(q), -1.0 + 10.0 * cos(q), 5.6 - 1.3 * abs(q) ** 2) for q in brow], [1.35] * 15, np.array([edge if k % 4 else dot for k in range(15)]), HAT, n=8)
        for s in (-1, 1):
            m.tube([hp(s * 10.0, 2.2, 3.4), hp(s * 9.9, 3.2, -2), hp(s * 7.6, 5.6, -7.6), hp(s * 2.6, 7.6, -10.6)], [1.3, 1.5, 1.7, 1.3], np.array([edge, base, base, edge]), HAT, n=8)
        m.tube([hp(4, 7.4, -10.4), hp(-3, 8.4, -11.6), hp(-9.5, 4.0, -11.2), hp(-10.6, -3.6 - sway * .4, -14), hp(-9.6, -6.8 - sway, -20)], [1.7, 2.3, 2.7, 2.9, 3.1], np.array([base, base, mark, base, edge]), HAT, n=10)
        for t in np.linspace(-.8, .8, 7): m.ball(hp(10.4 * sin(t), 9.7 * cos(t) - .4, 4.0 - 1.2 * abs(t)), (.8, .7, .9), GOLD if abs(t) > .1 else rgb("e04a5a"), HAT, n=6)
    elif hat == "doppi":
        # тюбетейка: борт прямой, верх из четырёх граней, на каждой белый «перец»
        zc = (3.6, 4.6, 5.4, 6.2, 7.0, 7.8, 8.6, 9.6, 11.4, 12.6, 12.9); rc = (10.5, 10.6, 10.6, 10.6, 10.5, 10.4, 10.2, 9.2, 5.6, 2.0, .2); white = rgb("fbf6ea") if who != "girl" else trim
        square = lambda q: (abs(sin(q)) ** 3 + abs(cos(q)) ** 3) ** (-1 / 3) * .95
        def pat(i, z, q):
            u = (q / (2 * pi) * 66) % 8.25                            # восемь завитков по кругу
            if i == 0: return trim if who in ("cook", "merchant") else white
            if i == 1: return low
            if 2 <= i <= 6: return white if (u < 2.6 and i <= 5 - int(u > 1.3)) or (2.2 < u < 4.6 and i in (2, 3)) else cap
            return tone(cap, .30) if abs((q % (pi / 2)) - pi / 4) < .13 else cap
        P = np.array([[hp(r * square(q) * sin(q), -.6 + r * square(q) * .97 * cos(q), z) for q in a] for z, r in zip(zc, rc)])
        m.grid(P, np.array([[pat(i, z, q) for q in a] for i, z in enumerate(zc)]), HAIRS)
    elif hat == "kulah":                                              # высокий войлочный колпак, чуть завалился назад
        zc = (3.0, 4.6, 6.0, 8.2, 10.8, 13.4, 15.2, 15.9); rc = (10.3, 10.6, 9.6, 8.9, 8.0, 6.4, 3.8, .3)
        P = np.array([[hp(r * sin(q), -.6 - .02 * (z - 3) ** 2 - sway * (z - 3) * .02 + r * .97 * cos(q), z) for q in a] for z, r in zip(zc, rc)])
        m.grid(P, np.array([[tone(low, .1) if i < 2 else (st["gem"] if i == 2 and j % 6 < 3 else (tone(cap, -.16) if j % 12 == 0 else cap)) for j in range(N)] for i in range(8)]), HAT)
    elif hat == "hair":                                               # кудри и повязка на лбу
        if not mine: m.ball(hp(0, -1.4, 1.8), (10.1, 9.4, 9.6), st["hair"] * 1.15, HAIRS, Rk, 18)
        hair_ = st["hair"] * 1.15
        for k in range(44 if not mine else 0):
            el = .3 + 1.2 * ((k * .618) % 1.0); az = k * 2.39996; d = v3(sin(az) * cos(el), cos(az) * cos(el), sin(el))
            if d[1] < -.25 and el < .8: continue
            m.ball(hp(0, -1.4, 1.8) + Rk @ (d * 9.2), (2.3, 2.3, 2.1), [hair_, st["hair2"], hair_ * 1.2][k % 3], HAIRS, n=7)
        m.tube([hp(10.5 * sin(q), -.6 + 10.0 * cos(q), 4.4) for q in np.linspace(0, 2 * pi, 25)], [1.25] * 25, st["sash"] * 1.1, HAT, cap=False, n=8)
        for s in (0, 1): m.tube([hp(-5, -9.2, 4.2), hp(-7 - s, -11.6 - sway * .5, 0 - s), hp(-7.5 - 2 * s, -12 - sway, -5 + s * 2)], [1.2, 1.3, 1.0], st["sash"], HAT, flat=.5, n=8)
