# blender -b --factory-startup --python arms.py -- <папка> [оружие…]
# Всё оружие игры. Каждое снято 33 раза, от «остриём вверх» до «остриём вниз», поэтому в руке точки не поворачиваются и не мнутся.
# Верхний ряд полосы — цвет, нижний — карта света. icons/ — то же оружие лёжа, для сумки и прилавка.
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
if "--soft" in sys.argv: sys.argv.remove("--soft"); import soft                     # без Blender: python arms.py --soft -- <папка> [оружие…]
at = sys.argv.index("--"); folder, only = sys.argv[at + 1], sys.argv[at + 2:]
sys.argv = sys.argv[:at + 1] + [folder]
import numpy as np, render as R
from body import Mesh, rgb, v3, GOLD
from math import sin, cos, pi, radians
STEPS = 33
HANDLE, WOOD, IRON, BRASS, CLOTH_, GEM = 1, 3, 4, 5, 6, 7        # 2 занят волосами: у них свой блеск
steel, dark, white = rgb("aebfce"), rgb("5a6a86"), rgb("eef6fa")
oak, walnut, red, teal = rgb("a8683a"), rgb("74452c"), rgb("b8323c"), rgb("2f9fa8")
# точка оружия: x к острию, y вверх, z к зрителю; ладонь в нуле

def rod(m, x0, x1, r, col, part=HANDLE, y0=0.0, y1=None, flat=1.0):
    m.tube([v3(x0, y0, 0), v3((x0 + x1) / 2, (y0 + (y0 if y1 is None else y1)) / 2, 0), v3(x1, y0 if y1 is None else y1, 0)], [r] * 3 if np.ndim(r) == 0 else r, col, part, side=v3(0, 1, 0), flat=flat, n=10)

def ring(m, x, r, col=GOLD, w=.8, y=0.0): m.tube([v3(x - w, y, 0), v3(x + w, y, 0)], [r, r], col, BRASS, side=v3(0, 1, 0), n=10, cap=False)

def blade(m, x0, x1, w, bend=0.0, col=steel, edge=white, back=None, n=16, mark=None, fat=.9, tip=.72):
    """клинок: сверху обух, снизу лезвие, посередине ребро"""
    P, C = [], []
    for i in range(n):
        t = i / (n - 1); x = x0 + (x1 - x0) * t; y = bend * t ** 1.8; h = w * (1.0 if t < tip else max(.04, 1 - ((t - tip) / (1 - tip)) ** 1.6))
        lift = bend * 1.8 * t ** .8 / (x1 - x0); u = v3(-lift, 1, 0); u /= np.linalg.norm(u); c = v3(x, y, 0)
        P.append([c + u * h, c + u * h * .35 + v3(0, 0, fat), c - u * h * .35 + v3(0, 0, fat * .8), c - u * h, c - u * h * .3 - v3(0, 0, fat), c + u * h * .3 - v3(0, 0, fat)])
        spot = mark[1] if mark is not None and i % 3 == 1 and i < n - 3 else None
        C.append([back if back is not None else edge, col if spot is None else spot, col * .84, dark, col, col])
    m.grid(np.array(P), np.array(C), IRON)

def guard(m, x, r, col=GOLD): m.tube([v3(x, -r, 0), v3(x, 0, .6), v3(x, r, 0)], [.9, 1.0, .9], col, BRASS, side=v3(1, 0, 0), n=8)

def hilt(m, x0, x1, r, col, end=GOLD):
    rod(m, x0, x1, r, col); m.ball(v3(x0 - .4, 0, 0), (1.2, r + .5, r + .4), end, BRASS, n=8)
    for x in np.arange(x0 + 2, x1 - .8, 2.2): m.ball(v3(x, 0, r * .9), (.5, .5, .5), rgb("f4e6b8"), GEM, n=5)

def dagger(m): hilt(m, -2.6, 3.4, 1.4, walnut); guard(m, 4, 2.6); blade(m, 4.6, 15.6, 1.7, .5)
def pchak(m): hilt(m, -3.6, 4.4, 1.6, rgb("4a2c34")); ring(m, 5.2, 2.6); blade(m, 6, 19, 2.3, 1.2, tip=.6)
def sword(m): hilt(m, -3.4, 5.4, 1.6, rgb("8a2a34")); guard(m, 6.4, 4.2); m.ball(v3(6.4, 0, 1), (1.2, 1.2, 1), red, GEM, n=7); blade(m, 7.2, 34.6, 2.2, 6.0)
def shamshir(m): hilt(m, -3.4, 5.4, 1.6, rgb("1f5a66")); guard(m, 6.4, 4.2); m.ball(v3(6.4, 0, 1), (1.2, 1.2, 1), teal, GEM, n=7); blade(m, 7.2, 34.6, 2.0, 9.6, back=rgb("7fd8d0"))
def bl_pchak(m): hilt(m, -3.6, 5, 1.6, rgb("3a2038")); guard(m, 6, 3.8); blade(m, 6.8, 23, 2.4, 1.0, mark=(0, GOLD), tip=.62)
def bl_sabre(m): hilt(m, -3.2, 5, 1.6, rgb("6a3428")); guard(m, 6, 4.0); m.ball(v3(6, 0, 1), (1.2, 1.2, 1), teal, GEM, n=7); blade(m, 6.8, 34.6, 2.3, 5.4, mark=(0, GOLD), n=20)
def bl_star(m): hilt(m, -3.4, 6, 1.7, rgb("24406e")); guard(m, 7, 4.0); m.ball(v3(7, 0, 1), (1.3, 1.3, 1), teal, GEM, n=7); blade(m, 7.8, 37.6, 2.4, 0, mark=(0, rgb("6fe0d0")), n=20, tip=.86)
def spear(m):
    rod(m, -16, 21, 1.15, oak, WOOD); m.ball(v3(-16, 0, 0), (1.2, 1.7, 1.6), GOLD, BRASS, n=8)
    rod(m, 2.5, 7, 1.7, red, CLOTH_); ring(m, 19.6, 1.9); m.tube([v3(18, -.5, .4), v3(16.6, -2.8, .4), v3(15, -4.6, 0)], [1.5, 1.4, .5], red, CLOTH_, n=8); m.ball(v3(17.6, 0, .2), (1.6, 2.3, 2.0), red, CLOTH_, n=8)
    blade(m, 20.6, 33.4, 3.0, 0, tip=.34, fat=1.3)
def mace(m):
    rod(m, -3.4, 14, 1.5, walnut, WOOD); m.ball(v3(-3.6, 0, 0), (1.2, 2.1, 2.0), GOLD, BRASS, n=8); ring(m, 6, 2.1); ring(m, 12.6, 2.2)
    m.ball(v3(18.4, 0, 0), (4.0, 4.0, 4.0), rgb("d99a2c"), BRASS, n=12)
    for k in range(26):
        z = 1 - 2 * (k + .5) / 26; a = k * 2.39996; r = (1 - z * z) ** .5; d = v3(r * cos(a), r * sin(a), z); m.ball(v3(18.4, 0, 0) + d * 3.9, (1.25,) * 3, rgb("f2c04a") if k % 2 else rgb("e0a838"), GEM, n=5)
def axe(m):
    rod(m, -4, 21, 1.35, walnut, WOOD); m.ball(v3(-4.2, 0, 0), (1.2, 2.0, 1.8), GOLD, BRASS, n=8); ring(m, 15.4, 1.9)
    P = []; C = []
    for i in range(9):
        u = i / 8 * 2 - 1; y = u * 6.2; x0 = 17.2 + 1.0 * abs(u); x1 = 22.6 + 2.0 * (1 - u * u) - (1.6 if abs(u) > .9 else 0)
        P.append([v3(x0, y * .55, 0), v3((x0 + x1) / 2, y * .85, 1.4), v3(x1, y, 0), v3((x0 + x1) / 2, y * .85, -1.4)]); C.append([dark, steel, white, steel])
    m.grid(np.array(P), np.array(C), IRON); m.ball(v3(19, 0, 1.3), (1, 1, .8), GOLD, GEM, n=6)
def bow(m):
    a = np.linspace(-1, 1, 15); pts = [v3(1.2 - 7.0 * u * u + (2.0 * (abs(u) - .86) / .14 if abs(u) > .86 else 0), 14.6 * u, 0) for u in a]
    m.tube(pts, [.8 + .75 * (1 - abs(u)) for u in a], np.array([oak if abs(u) < .55 else rgb("c98a4a") for u in a]), WOOD, side=v3(0, 0, 1), n=8)
    m.tube([v3(.9, -2.6, 0), v3(1.2, 0, 0), v3(.9, 2.6, 0)], [1.9, 2.0, 1.9], red, CLOTH_, side=v3(0, 0, 1), n=8)
    for u in (-.42, .42): m.ball(v3(1.2 - 7 * u * u, 14.6 * u, 0), (1.6, 1.0, 1.5), GOLD, BRASS, n=7)
    m.tube([v3(-4.6, -13.4, 0), v3(-4.6, 0, 0), v3(-4.6, 13.4, 0)], [.5] * 3, rgb("efe6cc"), GEM, side=v3(0, 0, 1), n=6)
def crossbow(m):                                                       # тетиву натягивает игра
    rod(m, -9, 23, 2.1, oak, WOOD, flat=1.0); rod(m, -9, 21, .8, rgb("e2b878"), GEM, y0=.8)
    for x in (-8.4, -.6, 6, 16): ring(m, x, 2.6, w=.7)
    m.tube([v3(3, -2, 0), v3(2, -5, 0)], [.9, .8], walnut, BRASS, n=6)
    a = np.linspace(-1, 1, 13); m.tube([v3(26.2 - 6.4 * u * u, 15.2 * u, 0) for u in a], [1.0 + 1.1 * (1 - abs(u)) for u in a], rgb("6fb4bc"), IRON, side=v3(0, 0, 1), n=8)
    for s in (-1, 1): m.ball(v3(19.8, 15.2 * s, 0), (1.5, 1.5, 1.4), GOLD, BRASS, n=7)
def matchlock(m):
    m.tube([v3(-7.4, -3.4, 0), v3(-3, -2.4, 0), v3(1.6, -.6, 0), v3(7, .1, 0)], [2.7, 2.3, 1.8, 1.8], walnut, WOOD, side=v3(0, 1, 0), n=10); m.ball(v3(-8, -3.6, 0), (1.0, 3.0, 2.0), GOLD, BRASS, n=8)
    rod(m, 6, 28, 1.5, oak, WOOD, y0=-.6); rod(m, 4, 32.4, 1.25, rgb("5a6e88"), IRON, y0=1.9); rod(m, 31, 33, 1.7, dark, IRON, y0=1.9)
    for x in (9, 17.6, 26): ring(m, x, 2.5, w=.6, y=.6)
    m.tube([v3(5.4, 3, 0), v3(4.6, 5.6, 0)], [.8, .7], GOLD, BRASS, n=6); m.ball(v3(4.6, 6.2, 0), (.9, .9, .9), rgb("ff7a3a"), 15, n=6)
def scatter(m):
    m.tube([v3(-5.6, -5.4, 0), v3(-3, -3.4, 0), v3(1.4, -.8, 0), v3(6, 0, 0)], [2.6, 2.5, 2.1, 2.1], rgb("6a3040"), WOOD, side=v3(0, 1, 0), n=10)
    rod(m, 4, 15, 1.9, rgb("8fa6ba"), IRON, y0=.8); m.tube([v3(13, .8, 0), v3(17, .8, 0), v3(21, .8, 0)], [2.2, 2.9, 4.0], rgb("d08a34"), BRASS, side=v3(0, 1, 0), n=12)
    m.tube([v3(2.6, 1.8, 0), v3(1.6, 5.4, 0)], [1.0, .9], GOLD, BRASS, n=6); ring(m, 8.4, 2.5); m.tube([v3(5, -2, 0), v3(7, -3.6, 0), v3(9, -2, 0)], [.6] * 3, GOLD, BRASS, n=6)
def halberd(m):
    rod(m, -12, 38, 1.25, oak, WOOD); m.ball(v3(-12.2, 0, 0), (1.4, 1.9, 1.8), GOLD, BRASS, n=8)
    for x in (-6, 1, 27.4, 36.6): ring(m, x, 2.0)
    for s, col in ((1, rgb("7288a6")), (-1, rgb("4d9aa8"))):
        P = []; C = []
        for i in range(8):
            u = i / 7; y = s * (1.4 + 8.4 * u); mid = 32.4 + s * 1.0 * u; h = 5.0 * (1 - u) ** .8 + .1
            P.append([v3(mid - h, y, 0), v3(mid, y, 1.3 * (1 - u) + .1), v3(mid + h, y, 0), v3(mid, y, -1.3 * (1 - u) - .1)]); C.append([white, col, white if s > 0 else col, col])
        m.grid(np.array(P), np.array(C), IRON)
    m.tube([v3(26.6, -1, .4), v3(26.2, -5, .4), v3(26.8, -8.4, 0)], [1.4, 1.5, .5], red, CLOTH_, n=8); blade(m, 38, 46, 2.0, 0, tip=.3, fat=1.2)
def warhammer(m):
    rod(m, -6, 22, 1.9, oak, WOOD); m.ball(v3(-6.2, 0, 0), (1.3, 2.5, 2.3), GOLD, BRASS, n=8)
    for x in (-1, 4.6, 10.4, 19.4): ring(m, x, 2.5, w=.7)
    m.tube([v3(27, -6.4, 0), v3(27, 6.4, 0)], [4.0, 4.0], rgb("5f7192"), IRON, side=v3(1, 0, 0), n=8, cap=False)
    for s in (-1, 1): m.tube([v3(27, 5.6 * s, 0), v3(27, 6.6 * s, 0), v3(27, 9.4 * s, 0), v3(27, 10.2 * s, 0)], [5.0, 5.8, 5.8, 4.8], np.array([dark, rgb("b9c9d6"), rgb("b9c9d6"), white]), IRON + 4, side=v3(1, 0, 0), n=10, cap=False)
    m.ball(v3(27, 0, 3.8), (3.0, 3.8, 1.4), GOLD, BRASS, n=9); m.ball(v3(27, 0, 5.0), (1.5, 2.1, .8), rgb("2fb8a0"), GEM, n=7)
def sickle(m):
    rod(m, -4.4, 15, 1.6, oak, WOOD); m.ball(v3(-4.6, 0, 0), (1.2, 2.2, 2.0), GOLD, BRASS, n=8)
    for x in (.6, 6, 11.4): ring(m, x, 2.2, w=.6)
    a = np.linspace(-2.0, 2.5, 18); c = v3(19.4, 4.0, 0); P = []; C = []
    for i, u in enumerate(a):
        t = i / 17; d = v3(cos(u), sin(u), 0); w = 2.5 * min(1, t * 5 + .4) * (1 - max(0, t - .55) / .45 * .92); r = 7.4
        P.append([c + d * (r + w), c + d * r + v3(0, 0, 1.0), c + d * (r - w), c + d * r - v3(0, 0, 1.0)]); C.append([rgb("6d80a0"), rgb("8496b4"), white, dark])
    m.grid(np.array(P), np.array(C), IRON); m.ball(v3(16, -1.6, .6), (2.4, 2.8, 2.0), GOLD, BRASS, n=8); m.ball(v3(16, -1.6, 2.4), (1.2, 1.5, .8), rgb("2fc8a8"), GEM, n=6)
def sling(m):
    m.tube([v3(-3, 0, 0), v3(2, .3, 0), v3(6, -.8, 0), v3(10, -.6, 0)], [.8] * 4, walnut, WOOD, n=7); m.tube([v3(14, -.6, 0), v3(18, -.8, 0), v3(23, .4, 0)], [.8] * 3, walnut, WOOD, n=7)
    m.ball(v3(12, -.8, 0), (3.6, 2.6, 2.4), oak, HANDLE, n=9); m.ball(v3(12, 0, 1.6), (1.9, 1.7, 1.6), rgb("a8a4b0"), IRON, n=8); m.ball(v3(-3.4, .2, 0), (1.0, 2.2, 1.0), rgb("4a2c22"), HANDLE, n=7)
def shield(m, x=6.0):
    for r, z, col, part in ((9.4, 0, steel, IRON), (7.8, 1.1, red, CLOTH_), (6.6, 1.7, walnut, WOOD)):
        t = np.linspace(0.02, pi / 2, 7); a = np.linspace(0, 2 * pi, 40, endpoint=False)
        m.grid(np.array([[v3(x + r * sin(q) * cos(u), r * sin(q) * sin(u), z + 3.4 * cos(q) - 1) for u in a] for q in t]), col, part)
    m.ball(v3(x, 0, 4.0), (2.2, 2.2, 1.6), GOLD, BRASS, n=9)
    for k in range(12): u = k * pi / 6; m.ball(v3(x + 5.4 * cos(u), 5.4 * sin(u), 3.0), (.7, .7, .6), GOLD if k % 3 else white, GEM, n=5)
    for k in range(4): u = k * pi / 2 + pi / 4; m.tube([v3(x + 2 * cos(u), 2 * sin(u), 4), v3(x + 5 * cos(u), 5 * sin(u), 3.2)], [.5, .4], GOLD, BRASS, n=6)

# ---- 24.12: приёмы (feats.gd). У кнута, цепа и кистеня в руке одна рукоять, верёвку, цепь и груз ведёт игра (feats_art.gd)
bone, jade, night, copper = rgb("efe2c0"), rgb("2fa88c"), rgb("33415e"), rgb("c9743a")

def braid(m, x0, x1, r, a, b, step=1.5):
    """рукоять, оплетённая ремнём: светлые и тёмные витки"""
    for i, x in enumerate(np.arange(x0, x1, step)): m.tube([v3(x, 0, 0), v3(min(x1, x + step * 1.05), 0, 0)], [r, r * .96], a if i % 2 else b, HANDLE + 0, side=v3(0, 1, 0), n=10, cap=False)

def whip(m):
    braid(m, -4, 6.4, 1.65, rgb("7a4326"), rgb("4e2a22")); m.ball(v3(-4.6, 0, 0), (1.5, 2.3, 2.1), GOLD, BRASS, n=8); m.ball(v3(-5.6, 0, 0), (.9, 1.2, 1.1), jade, GEM, n=7)
    ring(m, .8, 2.2); ring(m, 6.4, 2.2); m.tube([v3(6.6, 0, 0), v3(9, 0, 0), v3(11.5, 0, 0)], [1.5, 1.2, 1.0], rgb("c07a3e"), HANDLE, n=8)
def whip_icon(m):
    whip(m); a = np.linspace(0, 4.6 * pi, 70); q = a / a[-1]
    m.tube([v3(11.5 + 7.5 + cos(u + pi) * (7.6 + 1.5 * k), sin(u + pi) * (6.9 - 4.4 * k), 2.2 * k) for u, k in zip(a, q)], [1.0 - .35 * k for k in q], np.array([rgb("c07a3e") if i % 6 < 3 else rgb("8e4f2a") for i in range(70)]), HANDLE, n=7)
def flail(m):
    rod(m, -9, 21, 1.5, oak, WOOD); m.ball(v3(-9.2, 0, 0), (1.2, 2.1, 2.0), dark, IRON, n=8); braid(m, -3, 5, 1.95, red, rgb("7a2230"))
    for x in (-4, 6, 13): ring(m, x, 2.1, w=.6)
    rod(m, 17, 21.6, 1.95, steel, IRON); m.ball(v3(22.4, 0, 0), (1.2, 1.6, 1.6), dark, IRON, n=8)
def flail_bar(m, x=0.0, y=0.0):
    rod(m, x + 1, x + 15, [2.3, 2.7, 2.6], walnut, WOOD, y0=y)
    for q in (2.6, 8, 13.6): m.tube([v3(x + q - 1.1, y, 0), v3(x + q + 1.1, y, 0)], [3.2, 3.2], steel, IRON, side=v3(0, 1, 0), n=10, cap=False)
    for q in (2.6, 8, 13.6):
        for k in range(5): u = k * 2 * pi / 5 + q; m.ball(v3(x + q, y + 3.3 * cos(u), 3.3 * sin(u)), (.95, .95, .95), GOLD if k % 2 else white, BRASS, n=5)
    m.ball(v3(x + 15.6, y, 0), (1.3, 2.4, 2.4), dark, IRON, n=8)
def links(m, x0, y0, x1, y1, n):
    for i in range(n):
        t = i / max(1, n - 1); at = v3(x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, 0)
        m.ball(at, (1.7, 1.5, .9) if i % 2 else (1.3, .8, 1.4), steel if i % 2 else dark, IRON, n=6)
def flail_icon(m): flail(m); links(m, 24, -1, 27, -4, 3); flail_bar(m, 27.0, -5.5)
def kisten(m):
    braid(m, -5, 7, 1.7, rgb("2f5a66"), rgb("1d3a48")); m.ball(v3(-5.6, 0, 0), (1.3, 2.2, 2.0), copper, BRASS, n=8); rod(m, 7, 10, 1.9, copper, BRASS); ring(m, 2, 2.1, copper); m.ball(v3(10.8, 0, 0), (1.1, 1.4, 1.4), dark, IRON, n=8)
def kisten_ball(m, x=0.0, y=0.0):
    c = v3(x, y, 0); m.ball(c, (4.6, 4.6, 4.6), night * 1.5, IRON, n=12); m.tube([c + v3(-1.0, -4.2, 0), c + v3(-1.0, 0, 4.4), c + v3(-1.0, 4.2, 0)], [.8, .9, .8], copper, BRASS, n=6)
    for k in range(18):
        z = 1 - 2 * (k + .5) / 18; a = k * 2.39996; r = (1 - z * z) ** .5; d = v3(r * cos(a), r * sin(a), z); m.tube([c + d * 4.0, c + d * 5.4, c + d * 6.9], [1.25, .8, .12], np.array([steel, steel, white]), IRON, n=6)
def kisten_icon(m): kisten(m); links(m, 12.4, 0, 21, -1.4, 6); kisten_ball(m, 27.5, -1.6)
def twin(m):
    hilt(m, -3.2, 3.6, 1.45, rgb("1f7f86")); m.ball(v3(-3.9, 0, 0), (1.4, 2.4, 2.0), GOLD, BRASS, n=8); guard(m, 4.2, 2.9); m.ball(v3(4.2, 0, 1), (1, 1, .9), red, GEM, n=6)
    n = 16; P = []; C = []                                                  # ханджар: клинок волной, с ребром посередине
    for i in range(n):
        t = i / (n - 1); x = 4.8 + 14.8 * t; y = 2.9 * sin(t * 2.7) - 1.6 * t; h = 2.1 * (1 - t ** 2.6) + .04; c = v3(x, y, 0); u = v3(-.3 * cos(t * 2.7) , 1, 0); u /= np.linalg.norm(u)
        P.append([c + u * h, c + v3(0, 0, .95), c - u * h, c - v3(0, 0, .95)]); C.append([white, rgb("8fb6c4") if i % 4 else GOLD, white, dark])
    m.grid(np.array(P), np.array(C), IRON)
def kard(m):
    rod(m, -5, 5.2, 1.6, bone); m.ball(v3(-5.4, .3, 0), (1.4, 2.2, 1.9), bone * .92, HANDLE, n=8)
    for x in (-3.4, -.2, 3): m.ball(v3(x, 0, 1.5), (.7, .7, .6), rgb("2f8f98"), GEM, n=6)
    ring(m, 5.8, 2.2, w=1.0); blade(m, 6.6, 27.6, 2.25, -.7, col=rgb("a9bccb"), back=rgb("56657e"), n=18, tip=.44, fat=1.15, mark=(0, GOLD))
    m.tube([v3(7, 1.6, .7), v3(13, 1.3, .8), v3(19, 1.0, .6)], [.5, .45, .3], GOLD, GEM, n=6)
def staff(m):
    rod(m, -23, 23, 1.35, rgb("9a6236"), WOOD)
    for x in (-19, -9, 9, 18): m.ball(v3(x, .3, .4), (1.6, 1.75, 1.6), rgb("7a4a2c"), WOOD, n=7)          # сучки
    braid(m, -6, 6, 1.75, rgb("c9b48a"), rgb("8a6a48"), 1.3)
    for x, s in ((-23, -1), (23, 1)): m.tube([v3(x - 2.4 * s, 0, 0), v3(x + 1.6 * s, 0, 0)], [2.0, 2.3], steel, IRON, side=v3(0, 1, 0), n=10); ring(m, x - 3.0 * s, 2.2, w=.6)
    m.tube([v3(14, -.6, .6), v3(13.2, -3.4, .7), v3(13.9, -6.4, .3)], [1.3, 1.5, .4], teal, CLOTH_, n=8); m.tube([v3(15.4, -.6, .6), v3(16, -3, .6), v3(15.4, -5, .2)], [1.1, 1.2, .3], red, CLOTH_, n=8); m.ball(v3(14.6, 0, .3), (1.8, 2.1, 1.9), teal, CLOTH_, n=8)
def chekan(m):
    rod(m, -6, 20, 1.35, walnut, WOOD); braid(m, -4.4, 3.4, 1.75, rgb("37455e"), rgb("232c44")); m.ball(v3(-6.4, 0, 0), (1.3, 2.2, 2.0), GOLD, BRASS, n=8)
    for x in (4.4, 11, 15.6): ring(m, x, 2.0, w=.6)
    m.tube([v3(18.6, -3.2, 0), v3(18.6, 3.2, 0)], [3.0, 3.0], rgb("6a7f9c"), IRON, side=v3(1, 0, 0), n=8); m.ball(v3(18.6, 0, 2.7), (1.7, 1.7, .9), rgb("2fb8a0"), GEM, n=7)
    t = np.linspace(0, 1, 9); m.tube([v3(18.8 - 5.2 * q ** 1.7, -3 - 9.6 * q, 0) for q in t], [2.5 * (1 - q) ** .75 + .08 for q in t], np.array([steel * (1 - q) + white * q for q in t]), IRON, side=v3(1, 0, 0), n=8)       # клюв
    m.tube([v3(18.6, 3, 0), v3(18.6, 5.4, 0), v3(18.6, 7.2, 0)], [2.2, 2.9, 3.0], np.array([dark, steel, white]), IRON + 4, side=v3(1, 0, 0), n=8, cap=False); rod(m, 21, 25.4, [1.5, .9, .1], steel, IRON)
def claws(m):
    m.tube([v3(1.4, -5.6, 0), v3(2.2, 0, .3), v3(1.4, 5.6, 0)], [1.5, 1.7, 1.5], GOLD, BRASS, side=v3(1, 0, 0), n=8)
    for y in (-5.6, 5.6): m.tube([v3(.4, y - 1.5, 0), v3(.4, y + 1.5, 0)], [2.1, 2.1], rgb("7a4326"), HANDLE, side=v3(1, 0, 0), n=10)
    for k, y in enumerate((-4.6, -1.6, 1.6, 4.6)):
        t = np.linspace(0, 1, 9); m.tube([v3(2.6 + 11.6 * q - (.9 if k in (0, 3) else 0) * q, y + 2.2 * sin(q * 2.4), .4) for q in t], [1.35 * (1 - q) ** .6 + .06 for q in t], np.array([rgb("6f8298") * (1 - q) + white * q for q in t]), IRON, side=v3(0, 1, 0), n=7)
        m.ball(v3(2.2, y, 1.4), (.7, .7, .6), jade, GEM, n=5)
# ---- 26.12: новое оружие (arms.gd). Чакра, нож, горшок и дротик летят сами, в руке лежат те же картинки
def prong(m, x0, y0, x1, y1, w, n=10):
    """прямой клинок между двумя точками: язык Зульфикара, лезвие метательного ножа"""
    a, b = v3(x0, y0, 0), v3(x1, y1, 0); u = v3(-(y1 - y0), x1 - x0, 0); u /= np.linalg.norm(u); P = []; C = []
    for i in range(n):
        t = i / (n - 1); h = w * (1 - t ** 2.4) + .05; c = a + (b - a) * t
        P.append([c + u * h, c + v3(0, 0, 1.1 * (1 - t * .7)), c - u * h, c - v3(0, 0, 1.1 * (1 - t * .7))]); C.append([white, steel, white, dark])
    m.grid(np.array(P), np.array(C), IRON)
def zulfikar(m):
    hilt(m, -6.4, 5.6, 1.7, rgb("2a5a46")); ring(m, -.4, 2.2); guard(m, 6.6, 5.0); m.ball(v3(6.6, 0, 1), (1.5, 1.5, 1.1), red, GEM, n=8)
    n = 18; P = []; C = []
    for i in range(n):
        t = i / (n - 1); x = 7.4 + 20.6 * t; y = 2.4 * t ** 2; h = 2.7 + 1.0 * t; c = v3(x, y, 0)
        P.append([c + v3(0, h, 0), c + v3(0, h * .3, 1.1), c - v3(0, h * .3, -1.1), c - v3(0, h, 0), c - v3(0, h * .3, 1.1), c + v3(0, h * .3, -1.1)])
        C.append([white, GOLD if i % 3 == 1 and 1 < i < n - 2 else steel, steel * .86, white, dark, steel])
    m.grid(np.array(P), np.array(C), IRON); prong(m, 26.6, 4.6, 40, 9.6, 1.9); prong(m, 26.6, .4, 40, -2.4, 1.9); m.ball(v3(27.6, 2.3, .9), (1.1, 1.1, .8), GOLD, GEM, n=7)
def chakra(m):
    a = np.linspace(0, 2 * pi, 49); P = []; C = []
    for i, u in enumerate(a):
        d = v3(cos(u), sin(u), 0); c = v3(8.6, 0, 0); gold = i % 6 == 3
        P.append([c + d * 9.6, c + d * 7.9 + v3(0, 0, .9), c + d * 6.2, c + d * 7.9 - v3(0, 0, .9)]); C.append([white, GOLD if gold else steel, rgb("b98a3a"), dark])
    m.grid(np.array(P), np.array(C), IRON)
    for k in range(4): u = k * pi / 2 + .4; m.ball(v3(8.6 + 7.6 * cos(u), 7.6 * sin(u), 1.0), (1.0, 1.0, .7), teal if k % 2 else red, GEM, n=6)
def throwing(m):
    rod(m, -5, 3, [1.0, 1.3, 1.2], dark, IRON); ring(m, -5.4, 1.7, steel, w=.7); m.tube([v3(-5.8, 0, 0), v3(-8.2, -1.4, 0), v3(-10.6, -.6, 0)], [.9, 1.2, .3], red, CLOTH_, n=7); prong(m, 3, 0, 15.6, 0, 2.2)
def fire_pot(m):
    t = np.linspace(.12, pi - .1, 12); a = np.linspace(0, 2 * pi, 28); c = v3(7.0, 0, 0); clay, band = rgb("b8623a"), rgb("e8c88a")
    m.grid(np.array([[c + v3(-7.2 * cos(q), 6.4 * sin(q) * cos(u), 6.4 * sin(q) * sin(u)) for u in a] for q in t]), np.array([[band if i in (5, 7) else (teal if i == 6 else clay) for _ in a] for i in range(12)]), HANDLE)
    rod(m, 12.6, 16, [2.6, 2.4, 3.0], rgb("8a4428"), HANDLE); m.tube([v3(15.6, 0, 0), v3(18.2, .8, 0), v3(20, -.2, 0)], [1.2, .9, .7], rgb("efe2c0"), CLOTH_, n=7); m.ball(v3(20.6, 0, 0), (1.9, 1.5, 1.5), rgb("ff9a3a"), 15, n=8); m.ball(v3(21.8, 0, .4), (1.2, .8, .8), rgb("fff0a0"), 15, n=6)
def blowpipe(m):
    rod(m, -5, 31, [1.35, 1.25, 1.5], rgb("c8a05a"), WOOD)
    for x in (1.5, 9.5, 17.5, 25): ring(m, x, 1.75, rgb("8a6432"), w=.5)
    braid(m, 3, 7.4, 1.75, red, rgb("7a2230"), 1.1); ring(m, -5, 1.9); ring(m, 31, 2.0); m.tube([v3(20, -.8, .4), v3(19.2, -3.6, .5), v3(20, -6, .2)], [1.0, 1.2, .3], teal, CLOTH_, n=8)
def war_fan(m):
    n = 5; rib = np.linspace(-1.12, 1.12, n * 2 + 1); P = []; C = []                # раскрытый веер: складки, по краю стальные перья
    for i, u in enumerate(rib):
        d = v3(cos(u), sin(u), 0); z = v3(0, 0, .8 if i % 2 else -.5)
        P.append([d * 5.0 + z, d * 10.5 + z, d * 12.0 + z, d * 14.4 + z, d * 16.2 + z * .4]); C.append([rgb("7a2230"), red, GOLD, teal, white])
    P = np.array(P); m.grid(P, np.array(C), CLOTH_); m.grid(P[::-1] - v3(0, 0, .5), np.array(C)[::-1], CLOTH_)
    for i in range(n + 1):
        u = rib[i * 2]; d = v3(cos(u), sin(u), 0); m.tube([d * 1.0, d * 9 + v3(0, 0, .4), d * 17.4], [.6, .55, .25], steel, IRON, n=6)
    m.ball(v3(0, 0, .6), (1.8, 1.8, 1.4), GOLD, BRASS, n=8); m.tube([v3(-1, 0, 0), v3(-3.6, -1.6, 0), v3(-6, -1.2, 0)], [.8, 1.1, .3], red, CLOTH_, n=7)

# ---- древнее (пункт 12): акинак, меч из Орлата, махайра, гурз Рустама, топор Бактрии
PALE, HONEY, BONE, TURQ, LAPIS, NEPH = rgb("ffe08a"), rgb("d98f2e"), rgb("f0e2c2"), rgb("35c4bc"), rgb("2a4fa8"), rgb("cfe6d2")
SILVER, SHADOW, GARNET = rgb("d8e0ea"), rgb("8592ae"), rgb("c0283c")
def edge2(m, x0, x1, w0, w1, wt=None, n=18, tip=.7, col=steel, rib=None, fat=1.2):
    """прямой обоюдоострый клинок с долом или ребром"""
    P, C = [], []
    for i in range(n):
        t = i / (n - 1); x = x0 + (x1 - x0) * t; w = w0 + (w1 - w0) * t
        if t > tip: w *= max(.03, 1 - ((t - tip) / (1 - tip)) ** 1.7)
        c = v3(x, 0, 0); u = v3(0, 1, 0); z = v3(0, 0, fat * min(1, w / w1 + .1)); r = rib if rib is not None and t < .8 else col
        P.append([c + u * w, c + u * w * .42 + z * .55, c + u * w * .2 + z, c - u * w * .2 + z, c - u * w * .42 + z * .55, c - u * w, c - z])
        C.append([white, col, r, r * .86, col * .8, white * .92, dark])
    m.grid(np.array(P), np.array(C), IRON)
def cat(m, x, y, s, col=GOLD):
    """голова барса: морда, уши, глаз"""
    m.ball(v3(x, y, .2), (1.7, 1.6, 1.6), col, BRASS, n=8); m.ball(v3(x - 1.3, y + .9 * s, .5), (1.0, .8, .9), PALE, BRASS, n=6)
    m.ball(v3(x + 1.0, y - .7 * s, .9), (.8, .7, .6), HONEY, BRASS, n=5); m.ball(v3(x - .5, y + .3 * s, 1.6), (.55, .5, .4), LAPIS, GEM, n=5)
def akinak(m):
    rod(m, -3.6, 4.0, [1.5, 1.25, 1.5], GOLD, BRASS)
    for x, c in ((-2.2, TURQ), (0, GARNET), (2.2, TURQ)): m.ball(v3(x, 0, 1.2), (.8, .8, .5), c, GEM, n=6)
    m.ball(v3(-4.6, 0, 0), (1.3, 2.0, 1.5), HONEY, BRASS, n=8)                   # навершие: два завитка смотрят друг на друга
    for s in (-1, 1):
        m.tube([v3(-4.8 - 2.3 * sin(q), s * (2.0 + 1.9 * (1 - cos(q)) * .5 - (2.25 * max(0, q - 2.0))), .2) for q in np.linspace(0, 3.4, 9)], [1.15] * 7 + [1.0, .8], GOLD, BRASS, side=v3(0, 0, 1), n=8)
        m.ball(v3(-5.6, .95 * s, 1.0), (.7, .6, .5), LAPIS, GEM, n=5)
    for s in (-1, 1):                                                          # перекрестие сердцем
        m.ball(v3(5.6, 2.0 * s, .1), (2.0, 2.3, 1.2), GOLD, BRASS, n=9); m.ball(v3(5.4, 2.1 * s, 1.2), (.9, 1.1, .4), TURQ, GEM, n=6)
    edge2(m, 6.4, 25.5, 2.5, 2.1, tip=.45, col=rgb("b9cbd8"), rib=PALE, fat=1.3)
def orlat(m):
    rod(m, -9.5, 6.4, [1.45, 1.3, 1.45], rgb("5a2436"), HANDLE); braid(m, -8, 5.4, 1.6, rgb("7c2f44"), rgb("4a1c30"), 1.7)
    ring(m, -2.2, 1.95, w=.6)
    m.ball(v3(-10.6, 0, 0), (1.5, 2.9, 1.7), NEPH, GEM, n=9); m.ball(v3(-10.6, 0, 1.5), (.9, 1.2, .6), GOLD, BRASS, n=6)
    m.tube([v3(7.2, -3.6, 0), v3(7.2, 0, 0), v3(7.2, 3.6, 0)], [1.7, 1.5, 1.7], NEPH, GEM, side=v3(1, 0, 0), n=8)
    ring(m, 5.8, 2.0, w=.6); m.ball(v3(7.2, 0, 1.5), (1.1, 1.1, .7), GARNET, GEM, n=6)
    edge2(m, 8.4, 46, 2.35, 2.0, tip=.86, n=26, col=rgb("a7bace"), rib=rgb("6d82a2"))
    for x in (11, 13.4): m.ball(v3(x, 0, 1.1), (.9, .9, .5), GOLD, BRASS, n=6)
def mahayra(m):
    m.tube([v3(-4.0, -1.2, 0), v3(-1, 0, 0), v3(3, .4, 0), v3(5.6, .5, 0)], [1.5, 1.35, 1.5, 1.7], BONE, GEM, side=v3(0, 1, 0), n=9)
    m.ball(v3(-4.8, -2.0, 0), (1.9, 1.9, 1.7), BONE, GEM, n=9); m.tube([v3(-4.8, -2.8, 0), v3(-3.6, -4.0, 0), v3(-1.6, -4.0, 0)], [1.3, .9, .25], HONEY, BRASS, n=7)      # голова орла: клюв прикрывает пальцы
    m.ball(v3(-5.1, -1.8, 1.5), (.65, .65, .5), LAPIS, GEM, n=5)
    for x in (-1, 1.6, 4.2): ring(m, x, 1.85, w=.35, y=.15 if x < 0 else .4)
    m.tube([v3(6.6, -2.6, 0), v3(6.6, 2.6, 0)], [1.3, 1.2], GOLD, BRASS, side=v3(1, 0, 0), n=8)
    n = 22; P = []; C = []
    for i in range(n):
        t = i / (n - 1); x = 7.4 + 25.6 * t; back = 1.7 + 1.9 * sin(pi * min(1, t * 1.15)) - 5.2 * t ** 2.6
        w = 3.0 + 3.7 * max(0, sin(pi * (t - .18) / .92)) ** 1.2 if t > .18 else 3.0
        w *= max(.03, 1 - max(0, (t - .72) / .28) ** 2.0); low = back - w; mid = back - w * .3
        P.append([v3(x, back, 0), v3(x, mid, 1.1), v3(x, back - w * .62, .8), v3(x, low, 0), v3(x, mid, -1.1)])
        C.append([rgb("7f90aa"), GOLD if 3 < i < 15 and i % 2 else rgb("9fb2c6"), rgb("c2d2de"), white, dark])
    m.grid(np.array(P), np.array(C), IRON)
def gurz(m):
    rod(m, -6, 17, 1.45, rgb("6a3a28"), WOOD); braid(m, -4.6, 3.6, 1.8, rgb("2a4a5e"), rgb("1c3044"), 1.5); m.ball(v3(-6.4, 0, 0), (1.4, 2.2, 2.0), GOLD, BRASS, n=8)
    for x in (4.2, 9.6, 14.6): ring(m, x, 2.05, w=.6)
    B, D, L = rgb("7d8fae"), rgb("56678a"), rgb("a9bad0")
    # голова быка сбоку: лоб вверх, морда вперёд по древку вниз
    m.tube([v3(15.6, 0, 0), v3(18, 0, 0)], [2.4, 3.4], D, IRON, side=v3(0, 1, 0), n=10)
    m.ball(v3(20.2, .4, 0), (4.0, 4.3, 3.8), B, IRON, n=12)
    m.tube([v3(20.4, -1.6, 0), v3(20.8, -4.6, 0), v3(20.6, -7.0, 0)], [3.2, 2.6, 2.4], np.array([B, L, L]), IRON, side=v3(1, 0, 0), n=10)
    m.ball(v3(20.6, -7.6, 0), (2.5, 1.5, 2.3), D, IRON, n=9)
    for s in (-1, 1): m.ball(v3(20.6 + 1.0 * s, -8.0, 1.8), (.45, .5, .4), INK_, GEM, n=5)
    m.tube([v3(18.7, -7.2, 1.3), v3(20.6, -9.6, 2.0), v3(22.5, -7.2, 1.3)], [.5, .6, .5], GOLD, BRASS, n=6)      # кольцо
    for s in (-1, 1):
        t = np.linspace(0, 1, 9); m.tube([v3(20.4 + s * (3.2 + 4.6 * sin(q * 1.9)), 2.4 + 6.8 * q ** 1.3 - .8 * sin(q * 3), .4) for q in t], [1.35 * (1 - q) ** .7 + .12 for q in t], np.array([GOLD * (1 - q) + PALE * q for q in t]), BRASS, side=v3(0, 0, 1), n=8)
        m.ball(v3(20.4 + s * 3.9, .2, .6), (1.7, .8, .7), D, IRON, n=6); m.ball(v3(20.4 + s * 1.9, -.6, 3.3), (.75, .7, .5), GARNET, GEM, n=6)
    m.ball(v3(20.4, 2.2, 3.1), (1.2, 1.2, .8), TURQ, GEM, n=7)
def baktra(m):
    at = len(m.v)
    rod(m, -6, 24, 1.4, rgb("4c2c3a"), WOOD); braid(m, -4.6, 3.8, 1.75, rgb("8a3a30"), rgb("5c2428"), 1.5); m.ball(v3(-6.4, 0, 0), (1.4, 2.1, 1.9), GOLD, BRASS, n=8)
    for x in (4.6, 10.2): ring(m, x, 1.95, w=.6)
    m.tube([v3(15.4, 0, 0), v3(18, 0, 0), v3(22.6, 0, 0), v3(24.8, 0, 0)], [2.3, 2.0, 2.0, 2.4], GOLD, BRASS, side=v3(0, 1, 0), n=10); m.ball(v3(25.6, 0, 0), (1.1, 1.7, 1.6), TURQ, GEM, n=7)
    n = 11; P = []; C = []                                                     # лезвие серебряное, вдоль него золотой жгут
    for i in range(n):
        q = i / (n - 1) * 2 - 1; root = v3(20.2 + 2.3 * q, 1.6, 0); d = v3(20.2 + 8.2 * q + .8 * q ** 3, 12.0 - 2.6 * q * q, 0)
        P.append([root - v3(0, 0, 1.0), root + v3(0, 0, 1.8), root + (d - root) * .52 + v3(0, 0, 1.6), root + (d - root) * .70 + v3(0, 0, 1.4), root + (d - root) * .86 + v3(0, 0, .7), d])
        C.append([SHADOW, SHADOW, SILVER * .9, GOLD if i % 2 else HONEY, SILVER, white])
    m.grid(np.array(P), np.array(C), IRON)
    # обух: голова вепря, рыло наружу
    m.ball(v3(20.2, -3.0, .2), (3.3, 2.8, 2.6), GOLD, BRASS, n=10); m.tube([v3(20.4, -4.4, .3), v3(21.0, -7.0, .3), v3(21.4, -9.2, .3)], [2.6, 2.0, 1.8], np.array([GOLD, HONEY, HONEY]), BRASS, side=v3(1, 0, 0), n=9)
    m.ball(v3(21.5, -9.8, .3), (1.9, .8, 1.7), rgb("8a4a34"), BRASS, n=7)
    for a, b in ((22.6, 25.4), (19.6, 17.0)): m.tube([v3(a, -8.0, 1.2), v3((a + b) / 2 + (b - a) * .12, -7.9, 1.4), v3((a + b) / 2 + (b - a) * .3, -6.4, 1.2)], [.9, .75, .3], BONE, GEM, n=6)
    for x in (18.9, 21.8): m.ball(v3(x, -4.4, 2.7), (.75, .75, .5), GARNET, GEM, n=5)
    m.ball(v3(20.3, -1.6, 2.6), (1.1, 1.0, .7), TURQ, GEM, n=6)
    for k in range(at, len(m.v)): m.v[k] = m.v[k] * v3(1, -1, 1); m.n[k] = m.n[k] * v3(1, -1, 1)      # лезвием вниз: им и рубит
INK_ = rgb("20192c")
ICON = {"whip": whip_icon, "flail": flail_icon, "kisten": kisten_icon}      # в сумке и на прилавке вещь лежит целиком

# размер прежней картинки, под него снимается значок
ARMS = {"akinak": (40, 16), "orlat": (68, 16), "mahayra": (48, 20), "gurz": (44, 28), "baktra": (46, 30), "dagger": (24, 10), "pchak": (30, 12), "sword": (50, 18), "shamshir": (50, 18), "spear": (66, 10), "mace": (36, 14), "axe": (36, 18), "bow": (16, 40), "crossbow": (52, 46), "matchlock": (52, 18), "scatter": (36, 26),
    "halberd": (78, 30), "warhammer": (52, 30), "sickle": (46, 30), "sling": (34, 14), "shield": (28, 28), "bl_pchak": (36, 14), "bl_sabre": (50, 18), "bl_star": (54, 16),
    "whip": (44, 22), "flail": (62, 18), "flail_bar": (22, 12), "kisten": (54, 20), "kisten_ball": (20, 20), "twin": (34, 14), "kard": (48, 12), "staff": (66, 16), "chekan": (46, 32), "claws": (24, 22), "zulfikar": (58, 22), "chakra": (24, 24), "throwing": (30, 10), "fire_pot": (34, 18), "blowpipe": (48, 12), "war_fan": (30, 34)}
SMALL = .76
Q = np.stack([v3(1, 0, 0), R.UP, R.VIEW])                               # плоскость картинки в мире
os.makedirs(os.path.join(folder, "icons"), exist_ok=True)

def take(mesh, turns, cell, zoom=1.0):
    v, n, c, ids, f = mesh; R.setup(cell, cell, cell / 2); R.mid = v3(0, 0, 0); box = [[], [], [], [], []]; k = 0
    for q, a in enumerate(turns):
        T = np.array([[cos(a), sin(a), 0], [-sin(a), cos(a), 0], [0, 0, 1]])        # строки-векторы
        v2, n2 = (v * zoom) @ T @ Q, n @ T @ Q
        for b, x in zip(box, (v2 + v3(q * R.PAD, 0, 0), c, np.stack([(n2 @ R.LIGHT) * .5 + .5, ids / 16.0, (v2 @ R.VIEW) / R.DEEP + .5], 1), f + k, np.stack([n2[:, 0] * .5 + .5, (n2 @ R.UP) * .5 + .5, ids * 0.0], 1))): b.append(x)
        k += len(v)
    v, c, data, f, turn = (np.concatenate(x) for x in box); s = len(turns)
    A, B, C = (R.shoot(v, x, f, 1, s)[0] for x in (np.clip(c, 0, 1), data, turn))
    return [R.picture(A[q], B[q], None, None, C[q]) for q in range(s)]

for name in only or ARMS:
    m = Mesh(); globals()[name](m); mesh = m.done(); reach = np.linalg.norm(mesh[0][:, :2], axis=1).max(); cell = int(2 * np.ceil(reach + 2))
    both = take(mesh, [radians(90 - 180 * k / (STEPS - 1)) for k in range(STEPS)], cell)
    R.save(np.vstack([np.hstack([x[0] for x in both]), np.hstack([x[1] for x in both])]), os.path.join(folder, name + ".png"))
    if name in ICON: m = Mesh(); ICON[name](m); mesh = m.done(); reach = np.linalg.norm(mesh[0][:, :2], axis=1).max()
    w, h = ARMS[name]; lo, hi = mesh[0].min(0), mesh[0].max(0); zoom = min(1 / SMALL, (w - 2.4) / (hi[0] - lo[0]), (h - 2.4) / (hi[1] - lo[1]))      # лёжа, под размер прежней картинки
    big = int(2 * np.ceil(reach * zoom + 4)); px = take(mesh, [0.0], big, zoom)[0][0]; ys, xs = np.where(px[..., 3] > .5); full = np.zeros((h, w, 4))
    x0, y0 = xs.min() - (w - 1 - xs.max() + xs.min()) // 2 if name in ("bow", "shield") else xs.min(), ys.min() - (h - 1 - ys.max() + ys.min()) // 2
    for y in range(h):
        for x in range(w):
            if 0 <= y + y0 < big and 0 <= x + x0 < big: full[y, x] = px[y + y0, x + x0]
    R.save(full, os.path.join(folder, "icons", name + ".png")); print("DONE", name, cell, flush=True)
