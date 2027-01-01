# Пятёрка 5: приёмы 21–23 из 43 (в архиве Twenty 18–20) на наших моделях.
# поза: наклон, поворот, присед, рукоять вперёд, вверх, правая стопа вперёд, вверх, левая вперёд, вверх, клинок, [падение]
import os, runpy

B = runpy.run_path(os.path.join(os.path.dirname(os.path.abspath(__file__)), "base.py"))      # общие позы и движения (из пятёрки 4)
at, keys, seq, guard, line, curve, hit, swings = (B[n] for n in ("at", "keys", "seq", "guard", "line", "curve", "hit", "swings"))
ready, coiled, low, brace, knee, heel, hurt, back, wind, swing, knees, flat, tuck = (B[n] for n in "ready coiled low brace knee heel hurt back wind swing knees flat tuck".split())
THRUST, KNEE, LAUNCH = B["THRUST"], B["KNEE"], B["LAUNCH"]

air = (.18,.44,-2,14,0,10,11,-10,6,-6)
stagger = (-.23,-.33,-3,1,-6,7,0,-6,3,-101)
duckunder = (.8,.2,-10,7,-6,10,0,-8,0,12)
slash = (.36,.53,-4,13,-3,11,0,-11,0,-3)

FLYING = [(7, at(coiled, -159)), (13, knee), (20, (-.54,.48,0,-9,1,22,12,-6,10,-189)), (25, (-.48,.46,-2,-10,1,20,11,-7,9,-186)), (32, (.43,.2,-7,2,-6,10,0,-9,0,-93))]
DIVE = [(6, (.47,-.44,-7,3,-7,8,0,-9,0,-42)), (14, (-.31,-.27,-1,-2,11,10,11,-10,6,-141)), (20, (.45,.52,-4,13,-5,10,6,-11,5,25)), (26, low), (32, low)]
POMMEL = [(11, (.12,-.6,-4,3,1,2,0,-8,0,-128)), (20, (.38,.67,-3,15,-1,12,0,-12,0,-150)), (24, (.32,.56,-4,14,-2,11,0,-12,0,-154)), (32, brace)]
SKY = [(7, at(coiled, 96)), (14, (.26,-.32,-3,4,-9,10,12,-10,7,56)), (20, air), (26, (-.2,.56,-1,4,11,8,9,-10,8,-94)), (33, (.4,.12,-6,8,-4,10,0,-8,0,-48))]
# сальто: клинок крутится вместе с телом (назад — отскок, вперёд — перемах)
RETREAT = [(6, at(coiled, -159)), (12, at(tuck, -234)), (19, at(tuck, -354)), (26, at(knee, -471)), (31, at(low, -345))]
FLIP = [(6, at(coiled, -159)), (12, at(tuck, -106)), (19, at(tuck, 14)), (26, at(knee, 131)), (29, at(low, 250)), (31, at(low, 375))]
WHIRL = [(3, (.15,-.2,-5,9,-3,8,0,-9,0,-14)), (11, (.3,-.1,-6,11,-2,10,7,-9,5,-10)), (16, (.15,.2,-4,11,0,10,8,-10,5,-14)), (20, air), (25, low), (32, low)]
WHEEL = [(3, at(coiled, -180)), (11, at(brace, -184)), (16, at(knee, -186)), (20, at(heel, -190)), (25, at(heel, -190)), (31, at(knee, -186))]


def fallback(t):
    """валится на спину"""
    return [(t + 6, at(back, fall=.55)), (t + 13, at(back, fall=1.19)), (t + 19, at(flat, fall=1.54)), (t + 27, at(knee, fall=1.37)), (t + 35, at(flat, fall=1.54))]


def stage(end, plan, ey):
    """plan: (начало, конец, дистанция, отлёт стражника, что). Что: "" удар, "last" добивание, "retreat" отскок, "flip" сальто за спину.
    side: +1 вор слева и смотрит вправо, после перемаха -1."""
    x, b, side = -36, 36, 1
    hx, ex, turns = [(0, x)], [(0, b)], []
    for start, stop, dist, push, kind in plan:
        t = start + round((stop - start) / 2)
        if kind == "flip":
            bx = b - 8 * side
            hx += [(start + 6, hx[-1][1]), (stop - 8, bx + dist * side)]; ex += [(start, ex[-1][1]), (t, bx)]
            turns.append((stop - 6, stop - 2, side)); side = -side              # разворот уже после приземления
            x, b = bx - dist * side, bx
            continue
        if kind == "retreat":
            old = x; x -= 28 * side; b = x + dist * side
            hx += [(start + 7, old), (stop - 9, x)]; ex += [(start, ex[-1][1]), (t, b)]
        else:
            x = b - dist * side
            hx += [(start, hx[-1][1]), (t, x)]; ex += [(start, ex[-1][1]), (t, b)]
        b += push * side; ex.append((t + (18 if kind == "last" else 9), b))
    pos = [(i, line(hx, i), 0, line(ex, i), line(ey, i)) for i in sorted(set(range(0, end + 1, 3)) | {end})]
    return pos, [(0, 1)] + [(t, -s) for t, _, s in turns], [(0, -1)] + [(t, s) for _, t, s in turns]


def combo(num, name, end, h, e, plan, ey, kk, sparks, dust, swing_arcs, drop, toss, **extra):
    pos, face_h, face_e = stage(end, plan, ey)
    c = dict(id="z%02d" % num, num=num, name=name, two=0, gap=2, weapon="sword", h=keys(h, "h"), e=keys(e, "e"), pos=pos,
             face_h=face_h, face_e=face_e, keys=kk, sparks=sparks, flash=[s for s, _ in sparks], dust=dust, swings=swing_arcs, drop=drop, toss=toss,
             thrust=[], lines=[], hop=[], hilt=[], low=[], clash=[], parry=[], ethrust=[], spin=[], flip=[], hflip=[], blade=[], land=10 ** 6, ground=[], freeze={})
    c.update(extra)
    return c


COMBOS = [
    # 21: выпад, подброс, удар с лёта и пике сверху — стражника вбивает в землю на спину
    combo(21, "Сокол над стеной", 182,
          seq([(10, 41, THRUST), (41, 76, LAUNCH), (76, 112, FLYING), (112, 154, DIVE)], [(163, *at(low, 17)), (182, *at(ready))]),
          guard(182, swings(26), hit(26), swings(59), [(65, back), (75, tuck), (87, back), (94, hurt), (100, back), (109, stagger), (116, ready)], swings(133), fallback(133)),
          [(10, 41, 48, 10, ""), (41, 76, 34, 6, ""), (76, 112, 36, 18, ""), (112, 154, 37, 24, "last")],
          [(59, 0), (72, 30), (84, 21), (94, 14), (108, 0), (133, 0), (141, 6), (151, 0), (159, 3), (166, 0)],
          [(10, "ЛКМ", "выпад"), (41, "C", "подброс"), (76, "C", "с лёта"), (112, "ЛКМ", "пике")],
          [(26, 1.1), (59, 1.6), (94, 1.6), (133, 2.2)], [(26, "h"), (59, "h"), (110, "e"), (135, "h"), (152, "e"), (168, "e")],
          [(119, 137)], drop=133, toss=48, thrust=[25], hop=[(83, 108, 10), (116, 135, 20)], lines=[(80, 93)], freeze={133: 220}),
    # 22: выпад, рукоятью в лицо, сальто назад из-под сабли и взлётный разрез — стражник на колени и лицом вниз
    combo(22, "Круг луны", 196,
          seq([(10, 41, THRUST), (41, 73, POMMEL), (73, 117, RETREAT), (117, 159, SKY)], [(172, *at(low, 17)), (196, *at(ready))]),
          guard(196, swings(26), hit(26), swings(57), [(62, back), (69, stagger), (77, wind), (85, B["high"]), (93, slash), (101, (.65,.53,-8,10,-10,12,0,-10,0,17)), (114, ready)],
                swings(138), [(144, hurt), (152, (.1,.0,-7,3,-9,-4,0,-7,0,50)), (162, knees), (168, knees), (180, flat)]),
          [(10, 41, 48, 10, ""), (41, 73, 24, 12, ""), (73, 117, 60, 0, "retreat"), (117, 159, 34, 22, "last")],
          [(0, 0)],
          [(10, "ЛКМ", "выпад"), (41, "ПКМ", "рукоять"), (73, "ПКМ", "отскок"), (117, "ЛКМ", "взлёт")],
          [(26, 1.1), (57, 1.3), (138, 2.0)], [(26, "h"), (57, "h"), (80, "h"), (108, "h"), (138, "h"), (166, "e"), (181, "e")],
          [(126, 146)], drop=138, toss=40, thrust=[25], hilt=[57], blade=[138], hop=[(80, 108, 24), (124, 152, 14)],
          hflip=[(0, 0.0), (80, 0.0), (86, -1.117), (94, -3.21), (102, -5.25), (107, -6.283), (196, -6.283)],
          flip=[(0, 0.0), (165, 0.0), (180, 1.5708), (196, 1.5708)], land=178, freeze={138: 220}),
    # 23: колено, сальто через стражника, вихрь в прыжке и пятка с разворота — стражник улетает далеко
    combo(23, "Смерч", 208,
          seq([(10, 41, KNEE), (41, 83, FLIP), (83, 125, WHIRL), (125, 167, WHEEL)], [(186, *at(low, 17)), (208, *at(ready))]),
          guard(208, swings(26), hit(26), [(46, ready), (53, duckunder), (71, duckunder), (80, ready)], swings(104),
                [(109, back), (116, stagger), (124, ready)], swings(146), [(151, back), (159, tuck), (169, back)], fallback(170)),
          [(10, 41, 32, 12, ""), (41, 83, 40, 0, "flip"), (83, 125, 36, 12, ""), (125, 167, 34, 40, "last")],
          [(146, 0), (158, 24), (174, 0), (182, 6), (190, 0)],
          [(10, "C", "колено"), (41, "ПКМ", "сальто"), (83, "ЛКМ", "вихрь"), (125, "C", "с разворота")],
          [(26, 1.0), (104, 1.5), (146, 2.1)], [(26, "h"), (47, "h"), (76, "h"), (104, "h"), (146, "h"), (174, "e"), (193, "e")],
          [(94, 112)], drop=146, toss=48, blade=[104], hop=[(47, 75, 54), (90, 118, 10), (128, 156, 12)],
          hflip=[(0, 0.0), (47, 0.0), (54, 1.117), (61, 3.21), (68, 5.25), (74, 6.283), (208, 6.283)],
          spin=[(84, 105, "h"), (125, 147, "h")], ground=[(86, 108, 30, 8, 17), (127, 150, 30, 8, 14)], freeze={146: 220}),
]
BY = {c["id"]: c for c in COMBOS}


def length(cid): return BY[cid]["h"][-1][0]
def frames(cid): return length(cid) // 2 + 1
def vals(cid, who, t): return curve(BY[cid][who], t)
