# Таблицы красок для нарядов по сюжету → art/hero/dress/<слой>.png: верхняя строка — цвета полосы, ниже по строке на наряд.
# Сначала снять вора целиком в каждом наряде: python render.py -- <папка>/<наряд> --dress=<наряд> [--look=<слой>] --full breathe stride die
# потом свести: python dress.py <папка> <папка с новыми полосами или art/hero>
import sys, os, collections
import numpy as np
from PIL import Image
here = os.path.dirname(os.path.abspath(__file__)); art = os.path.join(here, "../../art/hero")
ORDER = ["rags", "night", "guest", "noble", "emir"]                                 # как DRESSES в hero3d.gd
LAYERS = ["base", "patch", "chapan", "lamellar", "leather", "doppi", "turban", "wrap"]

def flat(path):
    a = np.array(Image.open(path).convert("RGBA")); return a

def pack(a): return (a[..., 0].astype(np.uint32) << 16) | (a[..., 1].astype(np.uint32) << 8) | a[..., 2]

if __name__ == "__main__":
    shots, src = sys.argv[1:3]
    for layer in LAYERS:
        ext = "png" if layer == "base" else "webp"; home = art if layer == "base" else os.path.join(art, layer)
        if not os.path.isdir(home): continue
        votes = {d: collections.defaultdict(collections.Counter) for d in ORDER}; seen = set()
        for f in sorted(os.listdir(home)):
            if not f.endswith("." + ext): continue
            a = flat(os.path.join(home, f)); ink = pack(a); solid = a[..., 3] > 127
            seen |= set(np.unique(ink[solid]).tolist())
            for d in ORDER:
                shot = os.path.join(shots, d, "full_" + ("" if layer == "base" else layer), f[:-len(ext)] + "png")
                if not os.path.exists(shot): continue
                b = pack(flat(shot))
                pair, n = np.unique(np.stack([ink[solid], b[solid]], 1), axis=0, return_counts=True)
                for (x, y), k in zip(pair.tolist(), n.tolist()): votes[d][x][y] += k
        inks = sorted(seen); rgb = lambda c: np.array([c >> 16 & 255, c >> 8 & 255, c & 255], int)
        table = np.zeros((len(ORDER) + 1, len(inks), 4), np.uint8); table[..., 3] = 255
        A = np.array([rgb(c) for c in inks]); table[0, :, :3] = A; lost = 0
        for row, d in enumerate(ORDER, 1):
            known = {x: rgb(v.most_common(1)[0][0]) for x, v in votes[d].items()}
            if not known: table[row, :, :3] = A; continue
            K = np.array([rgb(x) for x in known]); V = np.array(list(known.values()))
            for i, c in enumerate(inks):
                if c in known: table[row, i, :3] = known[c]; continue
                j = np.abs(K - A[i]).sum(1).argmin(); table[row, i, :3] = np.clip(V[j] + A[i] - K[j], 0, 255); lost += 1      # такого цвета не снято: берём соседний
        os.makedirs(os.path.join(art, "dress"), exist_ok=True); Image.fromarray(table).save(os.path.join(art, "dress", layer + ".png"), optimize=True)
        print(layer, len(inks), "цветов, по соседу:", lost)
