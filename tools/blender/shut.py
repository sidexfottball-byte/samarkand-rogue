# blender -b --factory-startup --python shut.py -- <папка>
# Закрытый прилавок Базара (mourn.gd): 0 — траур, чёрная ткань до земли, 1 — просто накрыт рогожей до утра.
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from stalls import *

def drape(s, col, z=TOP + 1.2, low=2.0, seed=1, lumps=()):
    """ткань через прилавок: сверху лежит, спереди свисает складками"""
    n = 60; P, C = [], []; g = np.random.default_rng(seed); ph = g.random(3) * 6
    top = lambda u, y: z + sum(h * np.exp(-((u * 66 + 5 - x) ** 2 / w ** 2 + (y - 6) ** 2 / 26)) for x, h, w in lumps)
    for y in np.linspace(12.6, -3.6, 9): P.append([v3(5 + 66 * u, y, top(u, y)) for u in np.linspace(0, 1, n)])
    for t in np.linspace(.08, 1, 12): P.append([v3(5 + 66 * u + .6 * sin(u * 30 + ph[0]) * t, -4.0 - 1.4 * t * (1 + sin(u * 46 + ph[1])) - .8 * t, z - (z - low - 1.3 * sin(u * 23 + ph[2]) - 1.2 * abs(u - .5)) * t) for u in np.linspace(0, 1, n)])
    P = np.array(P); C = np.array([[tone(col, (.10 if sin(q * .77) > .3 else 0) - (.12 if r > 9 and sin(q * .78 + 1.4) < -.5 else 0)) for q in range(n)] for r in range(len(P))])
    du = np.gradient(P, axis=1); dv = np.gradient(P, axis=0); N = np.cross(dv, du); N /= np.maximum(np.linalg.norm(N, axis=2, keepdims=True), 1e-6); a = len(P)
    N[(N[..., 2] < 0) & (np.arange(a)[:, None] < 9)] *= -1; N[(N[..., 1] > 0) & (np.arange(a)[:, None] >= 9)] *= -1
    s.new(); s.raw(P.reshape(-1, 3), N.reshape(-1, 3), C.reshape(-1, 3), CLOTH, [[r * n + q, r * n + q + 1, (r + 1) * n + q + 1, (r + 1) * n + q] for r in range(a - 1) for q in range(n - 1)])

def bow(s, x, z, col):
    """полоса ткани на жерди, завязана узлом"""
    s.ball(v3(x, -3, z), (2.2, 1.6, 2.0), col, n=8)
    for q in (-1, 1): s.tube([v3(x, -3.4, z), v3(x + q * 2.4, -3.8, z - 5), v3(x + q * 2.0, -3.4, z - 11)], [1.5, 1.9, 1.3], tone(col, .06 * q), CLOTH, n=7)

tilt(24); q8 = lambda a: np.round(np.round(np.clip(a, 0, 1) * 28) / 28 * 255).astype(np.uint8); sheet = np.zeros((H, W * 2, 4), np.uint8)
for k, col in enumerate((rgb("2a2536"), rgb("a08a62"))):
    s = Set(); frame(s, DYES[3] if k == 0 else DYES[2]); drape(s, col, seed=k + 2, lumps=() if k == 0 else ((18, 5, 7), (40, 7, 9), (60, 4, 6)))
    if k == 0: bow(s, X0, 34, tone(col, .08)); bow(s, X1, 34, tone(col, .08))
    else: s.tube([v3(4, -5, 11), v3(38, -6.6, 10.4), v3(72, -5, 11)], [.7] * 3, rgb("6a4a2c"), n=6)
    sheet[:, k * W:(k + 1) * W] = q8(picture(s, W, H, 6, seed=k + 30))
Image.fromarray(sheet).save(os.path.join(folder, "shut.webp"), "WEBP", lossless=True, method=6, quality=100); print("DONE")
import stalls
stalls.PALE = rgb("5a5468"); black = np.zeros((TH, TW * 8, 4), np.uint8)      # навес в трауре
for p in range(8): black[:, p * TW:(p + 1) * TW] = q8(picture(awning(p, rgb("2a2536")), TW, TH, -OVER, seed=9, cast=False))
Image.fromarray(black).save(os.path.join(folder, "awning_black.webp"), "WEBP", lossless=True, method=6, quality=100); print("DONE")
