# Огненный вид змея для второй половины боя: зелень чешуи становится раскалённой. python3 -I tools/fire_form.py
import os, glob, numpy as np
from PIL import Image
art = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "art", "mobs")
RAMP = np.array([[38, 10, 20], [92, 20, 24], [168, 38, 22], [226, 78, 24], [252, 138, 38], [255, 202, 84], [255, 240, 160]], float)
def ramp(l): q = np.clip(l, 0, .999) * (len(RAMP) - 1); i = q.astype(int); u = (q - i)[..., None]; return RAMP[i] * (1 - u) + RAMP[i + 1] * u
for kind in ("ajdaha", "ajseg"):
    out = os.path.join(art, kind + "2"); os.makedirs(os.path.join(out, "n"), exist_ok=True)
    for f in glob.glob(os.path.join(art, kind, "*.webp")):
        im = np.array(Image.open(f).convert("RGBA")); c = im[..., :3].astype(float); r, g, b = c[..., 0], c[..., 1], c[..., 2]; lum = (r * .3 + g * .59 + b * .11) / 255
        scale = (g > r * 1.02) | ((b > r) & (lum < .35)); new = c.copy(); new[scale] = ramp(np.minimum(1, lum[scale] * 1.42 + .02))      # чешуя
        gold = ~scale & (r > 110) & (g > 60) & (b < g * .8) & ~((r == 255) & (np.abs(g - 143) < 3)) & ~((r == 255) & (np.abs(g - 242) < 3)); new[gold] = np.minimum(255, c[gold] * [1.12, 1.18, .9])      # рога и пластины светлее
        im[..., :3] = np.round(new).astype(np.uint8); Image.fromarray(im).save(os.path.join(out, os.path.basename(f)), lossless=True, exact=True)
    for f in glob.glob(os.path.join(art, kind, "n", "*.webp")): Image.open(f).save(os.path.join(out, "n", os.path.basename(f)), lossless=True, exact=True)
