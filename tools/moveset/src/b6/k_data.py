# Пятёрка 6: захваты 24–28 из 43 (набор Grip). Числа поз и траекторий перенесены из архива на наши модели.
# поза архива: наклон, поворот, присед, рука вперёд, вверх, правая стопа вперёд, вверх, левая вперёд, вверх, клинок, падение, разворот°, сальто°, левая рука вперёд, вверх
import math

S, W, L = (7, 0, -8, 0), (12, 0, -11, 0), (4, 0, -4, 0)


def P(ln, tw, dz, hand, left, feet, blade=-25, yaw=0, flip=0, fall=0): return (ln, tw, dz, *hand, *feet, blade, fall, yaw, flip, *left)


def pose(p, **kw):
    q = list(p)
    for k, v in kw.items(): q["ln tw dz y z r rh l lh a fall yaw flip lf lz".split().index(k)] = v
    return tuple(q)


idle = P(.13, -.2, -2, (7, -6), (8, -4), S)
guard_ = P(.18, .22, -4, (10, 1), (10, -4), W, -61)
reach = P(.37, .24, -4, (14, 0), (12, -4), W, -18)
pull = P(-.31, -.23, -6, (7, 2), (8, 1), (9, 0, -10, 0), -84)
under = P(.75, .35, -11, (11, 1), (10, 4), (12, 0, -6, 0), -18)
lift = P(-.18, .24, -1, (7, 12), (6, 11), L, -68)
carry = P(.37, .6, -6, (4, 9), (-2, 9), W, -130)
bow = P(1.05, .35, -10, (12, -1), (9, 0), W, 4)
push = P(.48, .25, -4, (15, -1), (14, -2), W, -8)
knee = P(-.2, .36, -2, (10, 0), (10, 0), (14, 17, 0, 0), -78)
back = P(-.61, -.3, -4, (7, 6), (9, 5), (11, 6, -6, 0), -137)
kick = P(-.49, .4, -2, (-9, -2), (7, -4), (22, 18, -2, 0), -180)
sweep = P(-.34, .4, -12, (-6, -3), (10, 2), (21, 3, -4, 0), -157)
crouch = P(.49, -.43, -9, (-5, -6), (9, -5), (5, 0, -9, 0), -168)
tuck = P(.54, -.22, -6, (6, -7), (7, -8), (9, 13, -4, 12), -138)
hammer = P(-.15, -.38, -1, (-2, 12), (2, 12), (9, 4, -9, 0), -142)
slash = P(.34, .55, -4, (13, -4), (-6, -6), W, 2)
jab = P(.4, .6, -3, (15, 0), (-7, 1), W, -6)
elbow = P(.32, .68, -3, (2, 4), (-8, -2), (8, 0, -7, 0), -131)
land = P(.63, .18, -9, (9, -7), (10, -5), W, 12)
hurt = P(.73, .18, -6, (7, -8), (5, -9), S, 8)
stun = P(-.36, -.37, -2, (-8, -4), (6, 4), (11, 4, -7, 0), -125)

A = P(.08, .14, -3, (13, -2), (10, 1), (8, 0, -8, 0))
B = P(.09, -.1, -3, (13, -1), (7, -5), (7, 0, -7, 0))
brace = pose(A, ln=.23, tw=.21, dz=-5, r=10, l=-9)
haul = pose(pull, ln=-.16, dz=-5, y=11, z=0, lf=10, lz=-1)
bend = pose(hurt, ln=.42, dz=-4, y=10, z=-1, lf=9, lz=-2)
fold = pose(bend, ln=.67, dz=-6, r=8, l=-7)
dip = pose(under, ln=.48, dz=-9, tw=.2, r=10, l=-8)
braceleg = pose(knee, ln=-.12, r=11, rh=14, l=-4)
boot = pose(kick, r=16, rh=15, l=-4, ln=-.36, y=-6, z=-5)
pivot = pose(carry, ln=.31, dz=-6, yaw=65, y=10, z=5)
front = pose(guard_, y=10, z=-3, lf=11, lz=-2)
rotated = pose(front, yaw=180)
roll = pose(tuck, ln=.21, r=10, rh=9, l=-7, lh=7)


def air(a): return pose(stun, flip=a, ln=-.03, dz=-2, tw=-.05, r=6, rh=4, l=-6, lh=2, y=-5, z=-6, lf=7, lz=-1)
def prone(a): return pose(idle, ln=.01, dz=-1, tw=.01, y=3, z=-11, lf=4, lz=-11, r=4, l=-4, flip=a)


onback, facedown = prone(-89), prone(89)
G = pose(guard_, y=10, z=0, a=-54)
cross = pose(G, y=12, z=4, a=-78, tw=.4)
snatch = pose(haul, y=11, z=2, a=-119)
high = pose(hammer, y=2, z=11, a=-128)
edge = pose(jab, ln=.24, tw=.44, y=14, z=0, a=-8)
low = pose(land, y=12, z=-6, a=7)
draw = pose(crouch, y=-5, z=-8, a=139)
rise = pose(jab, ln=.15, y=12, z=1, a=0)
tip = pose(pose(lift, ln=.03, tw=.21, dz=-2, r=8, l=-7, y=10, z=9, lf=10, lz=9), y=6, z=10, a=-86)
slash2 = pose(slash, ln=.4, y=12, z=-2, a=-1)
cutback = pose(guard_, y=10, z=-2, a=-46)
sunk = pose(fold, dz=-10, ln=.45)
stall = pose(stun, ln=-.21, rh=0, lh=0)
fall1, fall2 = air(-32), air(-65)

TIMES = [0, 12, 23, 34, 44, 54, 63, 72, 81, 91, 104]
# номер: (вор, стражник, x, b, высота стражника, отпускает, удар о землю)
TAKES = {
    24: ([A, haul, pose(dip, dz=-10, ln=.37), pose(pivot, yaw=119, ln=.56, dz=-9, lf=8, lz=8, y=7, z=8), pose(carry, yaw=172, ln=.74, dz=-6, y=4, z=11, lf=8, lz=9),
          pose(carry, yaw=180, ln=.88, dz=-5, y=6, z=10, lf=8, lz=7), pose(bow, yaw=180, ln=1.05, y=12, z=4), pose(land, yaw=180), pose(land, yaw=180), rotated, pose(idle, yaw=180)],
         [B, bend, pose(fold, ln=.37), pose(air(29), rh=8, lh=2, y=10, z=-1), pose(air(65), r=11, rh=9, lh=1, lf=9), pose(air(91), r=12, rh=7, l=-9, lh=2), pose(air(125), r=10, rh=6, l=-8), air(109), facedown, facedown, facedown],
         [0, -1, 1, 5, 7, 7, 5, 2, 2, 2, 2], [28, 25, 24, 27, 19, 0, -28, -53, -65, -68, -69], [0, 0, 1, 16, 30, 33, 30, 19, 0, 2, 0], 32, 81),
    25: ([A, G, cross, snatch, high, edge, cutback, slash2, low, G, idle],
         [B, jab, guard_, back, front, hurt, guard_, stun, fall2, onback, onback],
         [0, -2, -1, -3, -5, 4, 5, 16, 17, 17, 17], [28, 29, 29, 25, 36, 44, 52, 55, 72, 81, 84], [0, 0, 0, 0, 0, 0, 0, 1, 6, 0, 2], 19, 91),
    26: ([A, haul, pose(haul, dz=-8), pose(knee, flip=-24, ln=-.16, r=12, rh=14, lf=12, lz=3, y=12, z=0), pose(knee, flip=-55, ln=-.14, r=15, rh=21, l=-6, lh=3, y=12, z=-2),
          pose(boot, flip=-83, r=15, rh=22, l=-3, lh=8, ln=-.19, y=7, z=0), pose(roll, flip=-126, r=9, rh=10), pose(roll, flip=-209), pose(dip, flip=-294), pose(land, yaw=95, flip=-360), pose(idle, yaw=180, flip=-360)],
         [B, bend, fold, pose(air(15), y=11, z=-2), pose(air(40), rh=9, lh=2, y=10), pose(air(78), rh=11, lh=2, y=8), air(112), air(118), facedown, facedown, facedown],
         [0, -2, -6, -12, -15, -19, -25, -30, -34, -36, -36], [28, 24, 20, 13, 4, -15, -44, -72, -88, -93, -94], [0, 0, 0, 4, 14, 24, 31, 20, 0, 2, 0], 30, 81),
    27: ([A, brace, pose(dip, tw=-.3), pose(sweep, y=9, z=-2, a=20), draw, rise, tip, high, low, brace, idle],
         [B, reach, guard_, bend, sunk, back, stall, guard_, stun, fall2, onback],
         [0, 2, 3, 5, 7, 13, 15, 16, 23, 23, 23], [28, 28, 30, 32, 41, 48, 55, 58, 61, 72, 84], [0, 0, 0, 0, 0, 0, 0, 0, 0, 5, 0], 18, 104),
    28: ([A, haul, dip, pose(dip, tw=-.57, r=6, rh=5), pose(elbow, ln=.55, r=12), pose(push, r=13, lh=6), braceleg, boot, land, G, idle],
         [B, reach, guard_, front, hurt, stun, bend, stall, fall1, fall2, onback],
         [0, -4, -1, 5, 14, 24, 31, 37, 39, 40, 40], [28, 22, 25, 30, 36, 48, 54, 63, 79, 91, 99], [0, 0, 0, 0, 0, 2, 0, 0, 11, 7, 0], 25, 104),
}
IN = {"h": [(0, idle), (7, guard_), (15, pose(front, r=10, rh=4, l=-10)), (23, reach), (32, A)],
      "e": [(0, idle), (10, front), (20, pose(guard_, r=9, rh=3)), (27, reach), (32, B)]}
# клинок вора после того как он поймал саблю в 27 (кадры захвата)
BLADE27 = [(48, -168), (51, -106), (54, -8), (63, -80), (72, -133), (81, 0), (94, -12), (110, -42), (141, -30)]


def ease(t):
    t = max(0.0, min(1.0, t)); return t * t * (3 - 2 * t)


def curve(table, t):
    """плавно через ключи без выбросов; table: (кадр, числа…)"""
    xs = [k[0] for k in table]
    if t >= xs[-1]: return list(table[-1][1:])
    if t <= xs[0]: return list(table[0][1:])
    i = max(j for j in range(len(xs)) if xs[j] <= t)
    out = []
    for c in range(1, len(table[0])):
        def slope(j): return (table[j + 1][c] - table[j][c]) / (xs[j + 1] - xs[j])
        def tan(j):
            if j == 0 or j == len(xs) - 1: return 0.0
            a, b = slope(j - 1), slope(j)
            return 0.0 if a * b <= 0 else 2 * a * b / (a + b)
        h = xs[i + 1] - xs[i]; u = (t - xs[i]) / h
        out.append((2*u**3 - 3*u**2 + 1) * table[i][c] + (u**3 - 2*u**2 + u) * h * tan(i) + (-2*u**3 + 3*u**2) * table[i + 1][c] + (u**3 - u**2) * h * tan(i + 1))
    return out


def unwrap(keys):
    out = []
    for t, p in keys:
        q = list(p)
        for j in (11, 12):
            if out: q[j] = out[-1][j + 1] + (q[j] - out[-1][j + 1] + 180) % 360 - 180
        out.append((t, *q))
    return out


def rest(q):
    stance = pose(q, ln=.18, tw=-.11, dz=-3.3, y=9, z=-5, lf=10, lz=-2, a=-32, r=8, l=-8)
    return unwrap([(0, q), (9, pose(stance, ln=.22, dz=-4.1, z=-6)), (23, pose(stance, ln=.09, dz=-1.9, z=-3, lf=8)), (37, pose(stance, dz=-2.6))])


# 24 переделан по-своему: бросок через спину. Вор поворачивается спиной, взваливает и швыряет вперёд; руки не отпускают до пола.
T24 = [0, 12, 23, 34, 44, 52, 60, 68, 76, 84, 104]
turned = lambda ln, dz, hand, left, feet: P(ln, .1, dz, hand, left, feet, yaw=180)
TAKES[24] = (
    [A, haul, pose(dip, yaw=90, ln=.2, dz=-8, y=6, z=6, lf=5, lz=5), turned(.18, -9, (3, 11), (6, 8), (9, 0, -8, 0)), turned(.55, -10, (6, 9), (8, 6), (10, 0, -9, 0)),
     turned(.85, -9, (10, 5), (11, 2), (11, 0, -10, 0)), turned(1.05, -8, (13, 0), (13, -3), W), turned(1.15, -9, (14, -5), (13, -7), W),
     turned(1.2, -11, (13, -8), (12, -9), (12, 0, -10, 0)), turned(.7, -8, (10, -5), (9, -5), W), pose(land, yaw=180, ln=.35, dz=-5)],
    [B, bend, pose(fold, ln=.45), pose(fold, ln=.62, y=13, z=3, lf=11, lz=1), pose(air(45), y=13, z=2, lf=11, lz=0), pose(air(85), y=12, z=0, lf=10, lz=-2),
     air(138), air(205), onback, onback, onback],
    [0, -1, 6, 16, 18, 19, 19, 17, 15, 16, 18], [28, 25, 27, 25, 22, 17, 5, -15, -31, -33, -33], [0, 0, 0, 3, 9, 15, 17, 11, 0, 2, 0], 10, 76, T24)

CLIPS = {}
for n, take in TAKES.items():
    h, e = take[0], take[1]; times = take[7] if len(take) > 7 else TIMES
    CLIPS[n] = {"h": unwrap(list(zip(times, h))), "e": unwrap(list(zip(times, e))), "in_h": unwrap(IN["h"]), "in_e": unwrap(IN["e"]), "rest": rest(h[-1])}
TAIL = 38                                                                      # кадр, на котором сомкнулся захват


def raw(n, who, i):
    t = i - TAIL
    c = CLIPS[n]
    if t < 0: return curve(c["in_" + who], t + 32)
    if who == "h" and t > 104: return curve(c["rest"], t - 104)
    return curve(c[who], t)


def place(n, i):
    """позиции: x вора, высота, x стражника, высота"""
    t = i - TAIL
    x, b, z = TAKES[n][2:5]; times = TAKES[n][7] if len(TAKES[n]) > 7 else TIMES
    if t < 0: px, pb, pz = -20 + 20 * ease((t + 30) / 25.0), 38 - 10 * ease((t + 24) / 22.0), 0.0
    else: px, pb, pz = (curve(list(zip(times, v)), t)[0] for v in (x, b, z))
    a, bb = raw(n, "h", i), raw(n, "e", i)                                      # руки не дотягиваются — стражник чуть ближе
    near = ease((t + 12) / 9.0) * (1 - ease((t - 20) / 5.0))
    pb -= min(3.2, max(0.0, pb - px - a[3] - bb[3] - 1.7)) * near
    return px, 0.0, pb, pz


def vals(cid, who, i):
    n = BY[cid]["num"]
    p = raw(n, who, i)
    out = p[:11] + [-7.0, p[13], p[14]]
    if n == 27 and who == "h" and i - TAIL >= 48: out[9] = curve(BLADE27, i - TAIL)[0]
    return out


def yaw(cid, who, i): return raw(BY[cid]["num"], who, i)[11]
def flip(cid, who, i): return math.radians(raw(BY[cid]["num"], who, i)[12])


L_ = 178


def length(cid): return L_
def frames(cid): return L_ // 2 + 1


def combo(num, name, keys_, sparks, dust, swing_arcs, drop, **extra):
    c = dict(id="z%02d" % num, num=num, name=name, two=0, gap=0, weapon="sword", grip=True, keys=keys_, sparks=sparks, flash=[s for s, _ in sparks], dust=dust,
             swings=swing_arcs, drop=drop, toss=1, toss_at=58, steal=None, hide=(16, 152), floor_hit=[],
             pos=[(i, *place(num, i)) for i in range(L_ + 1)], face_h=[(0, 1)], face_e=[(0, -1)],
             thrust=[], lines=[], hop=[], hilt=[], low=[], clash=[], parry=[], ethrust=[], spin=[], flip=[], hflip=[], blade=[], land=10 ** 6, ground=[], freeze={})
    c.update(extra)
    c["flash"] = [f for f in c["flash"] if f not in c["floor_hit"] and f not in c.get("quiet", [])]
    return c


COMBOS = [
    combo(24, "Через плечо", [(7, "E", "захват"), (41, "ЛКМ", "подворот"), (71, "ЛКМ", "плечо"), (98, "E", "бросок")],
          [(114, 2.2)], [(32, "h"), (114, "e"), (117, "e"), (126, "e")], [], drop=40, floor_hit=[114], freeze={114: 240}),
    combo(25, "Игла", [(7, "E", "захват"), (41, "ЛКМ", "запястье"), (71, "ЛКМ", "перехват"), (98, "ЛКМ", "укол")],
          [(56, .8), (92, 1.2), (110, 1.8)], [(32, "h"), (92, "h"), (130, "e"), (144, "e")], [(84, 94), (100, 112)], drop=56,
          steal=(56, 74), hide=(16, 74), quiet=[56], thrust=[90, 108], freeze={110: 200}),
    combo(26, "Колесо каравана", [(7, "E", "захват"), (41, "ЛКМ", "отклон"), (71, "ЛКМ", "подпор"), (98, "C", "перекат")],
          [(119, 1.8)], [(32, "h"), (89, "h"), (119, "e"), (129, "h"), (134, "e")], [], drop=40, floor_hit=[119], freeze={119: 220}),
    combo(27, "Из-под гарды", [(7, "E", "захват"), (41, "ЛКМ", "уход"), (71, "C", "подбив"), (98, "ЛКМ", "сверху")],
          [(60, .9), (92, 1.2), (119, 2.0)], [(32, "h"), (92, "h"), (119, "h"), (142, "e"), (156, "e")], [(88, 96), (108, 122)], drop=60,
          steal=(60, 86), hide=(16, 86), quiet=[60], freeze={119: 220}),
    combo(28, "Плечо барса", [(7, "E", "захват"), (41, "ЛКМ", "рывок"), (71, "C", "плечо"), (98, "ПКМ", "пинок")],
          [(92, 1.2), (110, 2.0)], [(32, "h"), (70, "h"), (92, "h"), (110, "h"), (142, "e"), (156, "e")], [], drop=40, toss_at=-16, freeze={110: 220}),
]
BY = {c["id"]: c for c in COMBOS}
