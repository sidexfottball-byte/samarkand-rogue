# Огонь змея: клубы (от белого ядра до дыма) и языки на полу. python3 -I tools/blaze_art.py → art/fx/gout.webp, art/fx/tongue.webp
import os, numpy as np
from PIL import Image
from math import pi
here = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "art", "fx")
PAL = [tuple(int(c[i:i + 2], 16) for i in (0, 2, 4)) for c in ("fffbe0", "fff25c", "ffc238", "ff8f24", "f2571b", "b92a1c", "6a1c22", "35202a")]
rng = np.random.default_rng(5)
def noise(n, w, h, seed):
    g = np.random.default_rng(seed).random((n + 1, n + 1)); g[-1] = g[0]; g[:, -1] = g[:, 0]
    y, x = np.meshgrid(np.linspace(0, n, h, endpoint=False), np.linspace(0, n, w, endpoint=False), indexing="ij"); i, j = y.astype(int), x.astype(int); u, v = y - i, x - j; u = u * u * (3 - 2 * u); v = v * v * (3 - 2 * v)
    return (g[i, j] * (1 - u) + g[i + 1, j] * u) * (1 - v) + (g[i, j + 1] * (1 - u) + g[i + 1, j + 1] * u) * v
def fbm(w, h, s, shift): return sum(np.roll(noise(n, w, h, s + n), int(shift * k * h), 0) * a for n, a, k in ((3, .5, 1.0), (6, .3, 1.6), (12, .2, 2.3)))
def paint(f, cuts):
    im = np.zeros(f.shape + (4,), np.uint8)
    for c, lim in zip(PAL[::-1], cuts[::-1]): q = f > lim; im[q] = c + (255,)
    # одинокие точки долой
    a = im[..., 3] > 0; near = sum(np.roll(np.roll(a, i, 0), j, 1) for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1))); im[a & (near < 2)] = 0
    return im
# клуб: 4 вида × 12 кадров жизни
S = 48; sheet = np.zeros((S * 4, S * 12, 4), np.uint8); y, x = np.mgrid[0:S, 0:S]; X, Y = (x - S / 2 + .5) / (S / 2), (y - S / 2 + .5) / (S / 2)
for kin in range(4):
    for k in range(12):
        t = k / 11; n = fbm(S, S, 10 + kin * 40, t * .9); r = np.hypot(X * (1 + .15 * (kin % 2)), Y); big = .32 + .50 * min(1, t * 1.8) ** .7
        f = 1.0 - r / big + (n - .5) * (1.0 + .9 * t) - max(0, t - .45) * .95
        hot = 1 - t; cuts = [.78 + 1.1 * t, .58 + .95 * t, .42 + .80 * t, .30 + .62 * t, .20 + .42 * t, .13 + .22 * t, .08 + .06 * t, .04]
        if t < .35: cuts[-1] = cuts[-2] = 9
        elif t < .55: cuts[-1] = 9
        sheet[kin * S:(kin + 1) * S, k * S:(k + 1) * S] = paint(f, cuts)
        if t > .55: a = sheet[kin * S:(kin + 1) * S, k * S:(k + 1) * S, 3]; a[(a > 0) & (((x + y) % 2) == 0) & (f < .10 + .5 * (t - .55))] = 0
Image.fromarray(sheet).save(os.path.join(here, "gout.webp"), lossless=True, exact=True)
# язык на полу: 3 вида × 12 кадров по кругу
W, H = 40, 56; sheet = np.zeros((H * 3, W * 12, 4), np.uint8); y, x = np.mgrid[0:H, 0:W]
for kin in range(3):
    for k in range(12):
        t = k / 12; up = (H - 5 - y) / (H - 8); n = fbm(W, H, 200 + kin * 40, 0); big = np.roll(noise(4, W, H, 300 + kin), -int(t * H), 0); fine = np.roll(noise(8, W, H, 400 + kin), -int(t * H * 1.0), 0)
        sway = np.sin(up * 4.2 - 2 * pi * t + kin * 2) * up * 5.0; cx = (x - W / 2 + .5 + sway) / (W * .36); body = 1 - np.abs(cx) * (1 + .9 * up); f = body * 1.05 - np.clip(up, 0, 2) * .86 + (big - .5) * .95 * np.clip(up * 2, .25, 1) + (fine - .5) * .55 * np.clip(up * 2, .2, 1); base = np.clip((H - 3 - y) / 5.0, 0, 1); f = f - np.clip((y - (H - 9)) / 5.0, 0, 9) * (.10 + .55 * cx ** 2)
        sheet[kin * H:(kin + 1) * H, k * W:(k + 1) * W] = paint(f, [1.02, .74, .50, .32, .18, .09, 9, 9])
Image.fromarray(sheet).save(os.path.join(here, "tongue.webp"), lossless=True, exact=True)
