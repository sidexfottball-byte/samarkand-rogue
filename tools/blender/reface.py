# Новое лицо в готовые полосы вора: берём только те точки, что отличаются между съёмкой до и после правки модели.
# Тело, руки и движения остаются до точки прежними. Съёмка обеих моделей: soft.py (вор и слои шапок с --full).
# python3 tools/blender/reface.py <съёмка до> <съёмка после> <съёмка после в нарядах: наряд/full_слой>
import sys, os, json, collections
import numpy as np
from PIL import Image
here = os.path.dirname(os.path.abspath(__file__)); art = os.path.join(here, "../../art/hero"); sys.path.insert(0, os.path.join(here, ".."))
CAPS = ["doppi", "turban", "wrap", "patch"]
ORDER = ["rags", "night", "guest", "noble", "emir"]
was, now, dyed = sys.argv[1:4]
read = lambda p: np.array(Image.open(p).convert("RGBA"))
ink = lambda a: (a[..., 0].astype(np.uint32) << 16) | (a[..., 1].astype(np.uint32) << 8) | a[..., 2]
rgb = lambda c: np.array([c >> 16 & 255, c >> 8 & 255, c & 255], int)

def save(a, path):
    a = a.copy(); a[a[..., 3] == 0] = 0
    if path.endswith(".png"): Image.fromarray(a).save(path, optimize=True)
    else: Image.fromarray(a).save(path, "WEBP", lossless=True, method=5, quality=90)

def tilt(a):                        # карта света: 16 ступеней наклона, как в pack_crowd.exact
    a = a.copy(); q = a[..., 3] > 0; a[q, :2] = np.round(np.round(a[q, :2] / 17.0) * 17); return a

def wear(under, over):
    out = under.copy(); on = over[..., 3] > 127; out[on] = over[on]; out[(over[..., 3] > 10) & ~on] = 0; return out

def strip(under, whole, old, redo):
    """слой одежды: только отличия от голого вора; трогаем лишь точки redo"""
    new = old.copy(); a, b = under[redo].astype(int), whole[redo].astype(int); v = whole[redo].copy()
    same = (np.abs(a - b).max(-1) <= 5) | ((a[:, 3] < 128) & (b[:, 3] < 128)); gone = (a[:, 3] > 127) & (b[:, 3] < 128)
    v[same] = 0; v[gone] = (0, 0, 0, 26); new[redo] = v; return new

fresh = collections.defaultdict(set); odd = collections.Counter()
for f in sorted(os.listdir(art)):
    if not f.endswith(".png"): continue
    m = f[:-4]
    if not os.path.exists(f"{now}/{m}.png"): continue                # не переснимали
    A, B = read(f"{was}/{m}.png"), read(f"{now}/{m}.png"); An, Bn = read(f"{was}/{m}_n.png"), tilt(read(f"{now}/{m}_n.png"))
    old = read(f"{art}/{f}"); oldn = read(f"{art}/n/{m}.webp"); assert old.shape == A.shape, m
    D = (A != B).any(-1) | (np.abs(tilt(An).astype(int) - Bn).max(-1) > 0)
    new = old.copy(); new[D] = B[D]; newn = oldn.copy(); newn[D] = Bn[D]
    fresh["base"] |= set(np.unique(ink(new[D & (new[..., 3] > 127)])).tolist())
    save(new, f"{art}/{f}"); save(newn, f"{art}/n/{m}.webp"); odd["base"] += int(D.sum())
    for l in CAPS:
        A2, B2 = read(f"{was}/full_{l}/{m}.png"), read(f"{now}/full_{l}/{m}.png"); A2n, B2n = tilt(read(f"{was}/full_{l}/{m}_n.png")), tilt(read(f"{now}/full_{l}/{m}_n.png"))
        lay, layn = read(f"{art}/{l}/{m}.webp"), read(f"{art}/n/{l}/{m}.webp")
        d = (A2 != B2).any(-1) | (A2n != B2n).any(-1); redo = D | d
        whole = wear(old, lay); whole[d] = B2[d]; wholen = wear(oldn, layn); wholen[d] = B2n[d]
        lay = strip(new, whole, lay, redo); save(lay, f"{art}/{l}/{m}.webp"); save(strip(newn, wholen, layn, redo), f"{art}/n/{l}/{m}.webp")
        fresh[l] |= set(np.unique(ink(lay[redo & (lay[..., 3] > 127)])).tolist()); odd[l] += int(redo.sum())
    for l in ("chapan", "lamellar", "leather", "torch", "chapan_torch", "lamellar_torch", "leather_torch"):
        p = f"{art}/{l}/{m}.webp"
        if os.path.exists(p): lay = read(p); odd[l] += int((D & (lay[..., 3] > 10)).sum())
print("переснято точек:", dict(odd))

# новые краски в таблицы нарядов: строки сюжетных нарядов из съёмки, простая одежда раскладкой plain_dye
import plain_dye as P
for l in ["base"] + CAPS:
    path = f"{art}/dress/{l}.png"; t = np.array(Image.open(path).convert("RGBA")); have = set(ink(t[0]).tolist())
    votes = {d: collections.defaultdict(collections.Counter) for d in ORDER}
    for d in ORDER:
        for f in ("breathe", "stride", "die"):
            shot = f"{dyed}/{d}/full_{'' if l == 'base' else l}/{f}.png"; mine = f"{now}/{f}.png" if l == "base" else f"{now}/full_{l}/{f}.png"
            if not os.path.exists(shot) or not os.path.exists(mine): continue
            a, b = read(mine), read(shot); q = a[..., 3] > 127
            for (x, y), k in zip(*(lambda u, c: (u.tolist(), c.tolist()))(*np.unique(np.stack([ink(a)[q], ink(b)[q]], 1), axis=0, return_counts=True))): votes[d][x][y] += k
    clash = [c for c in fresh[l] & have if votes["noble"].get(c) and votes["noble"][c].most_common(1)[0][0] == c and np.abs(t[4, np.nonzero(ink(t[0]) == c)[0][0], :3].astype(int) - rgb(c)).max() > 8]
    add = sorted(fresh[l] - have); rows = np.zeros((14, len(add), 4), np.uint8); rows[..., 3] = 255; lost = 0
    if not add: print(l, "новых красок нет"); continue
    C = np.array([rgb(c) for c in add]).reshape(-1, 3); rows[0, :, :3] = C
    for r, d in enumerate(ORDER, 1):
        known = {x: rgb(v.most_common(1)[0][0]) for x, v in votes[d].items()}
        if not known: known = {x: t[r, i, :3].astype(int) for i, x in enumerate(ink(t[0]).tolist())}      # нарядов не снимали: сосед из самой таблицы
        K = np.array([rgb(x) for x in known]).reshape(-1, 3); V = np.array(list(known.values())).reshape(-1, 3)
        for i, c in enumerate(add):
            if c in known: rows[r, i, :3] = known[c]; continue
            if len(K): j = np.abs(K - C[i]).sum(1).argmin(); rows[r, i, :3] = np.clip(V[j] + C[i] - K[j], 0, 255); lost += 1
            else: rows[r, i, :3] = C[i]
    # простая одежда: чего сюжетные наряды не меняют, того и она не меняет
    T = rows[:6, :, :3].astype(float).transpose(1, 0, 2).reshape(len(add), -1); cloth = P.LAYER[l]
    seen = {k: np.concatenate([P.rgb(h) for h in s.split()]) for k, s in P.SEEN.items() if s}; seen["vest"] = seen["pants"]
    if len(add):
        W = P.nnls(np.array([seen[k] for k in cloth] + [np.tile(P.rgb(h), 6) for h in P.STILL]), T); rest = (T - W @ np.array([seen[k] for k in cloth] + [np.tile(P.rgb(h), 6) for h in P.STILL])).reshape(-1, 6, 3).mean(1)
        still = np.abs(T.reshape(-1, 6, 3) - T.reshape(-1, 6, 3)[:, :1]).max((1, 2)) < 3
        for r, inks in enumerate(P.PLAIN.values(), 6):
            N = np.array([P.rgb(inks[k] or P.OWN["pants"]) for k in cloth] + [P.rgb(h) for h in P.STILL])
            rows[r, :, :3] = np.where(still[:, None], C, np.clip(W @ N + rest, 0, 255).round())
        Image.fromarray(np.concatenate([t, rows], 1)).save(path, optimize=True)
    print(l, "новых красок", len(add), "по соседу", lost, "спорных", ["%06x" % c for c in clash][:12], len(clash))
