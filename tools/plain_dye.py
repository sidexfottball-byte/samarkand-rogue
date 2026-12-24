# Простая одежда (plain.gd): новые строки в таблицы красок art/hero/dress/<слой>.png без съёмки в Blender.
# Шесть строк таблицы уже знают, как каждая ткань меняла цвет в шести нарядах. По ним раскладываем цвет на ткани и красим их заново.
# python3 tools/plain_dye.py : повторный запуск переписывает только строки простой одежды.
import os
import numpy as np
from PIL import Image
DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../art/hero/dress")
OLD = 6                                       # строка полосы и пять нарядов по сюжету
rgb = lambda h: np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], float)
# ткань: её цвет в полосе и в пяти нарядах (светлая сторона)
SEEN = {
    "shirt": "e4cc9d ae9778 39364e e6ddc9 eae2d2 eee6d8", "vest": "", "scarf": "148282 77473a 571e30 bf832e a73854 1f744b",
    "sash": "be4146 96835d 85343f d48336 e2ae46 be3139", "pants": "585b71 7a6d59 3d3c4a 765f43 58344a f0e3c3",
    "boots": "824e44 765743 433639 674332 58313b 93343b", "trim": "b56e45 988059 675459 c59248 dba64a f1c459",
    "robe": "1e7386 217384 217384 308954 962b4a eee2c9", "turban": "e7e1c8 e7e1c8 e7e1c8 e7e1c8 eae2d0 338c5b",
    "cap": "185567 195567 195567 221e27 195567 195567", "band": "24928c 875744 24928c 24928c 24928c 24928c"}
LAYER = {"base": ["shirt", "vest", "scarf", "sash", "pants", "boots", "trim"], "chapan": ["robe", "trim", "shirt", "sash", "scarf"], "turban": ["turban", "trim"],
    "doppi": ["cap", "trim"], "patch": ["band"], "wrap": []}
STILL = ["e8a772", "b77f5f", "33222b", "20192c", "f9f3e7", "241837"]      # кожа, волосы, контур, белки глаз: их не красим
OWN = {k: v.split()[0] for k, v in SEEN.items() if v} | {"vest": ""}      # как у самого вора
# простая одежда: ткань -> новый цвет (на том же свету)
PLAIN = {
    "farmer": {"shirt": "e9e2cc", "vest": "8d9a5a", "scarf": "c9b98e", "sash": "6d8a4c", "pants": "d8cba8", "boots": "8a6a48", "trim": "b89a5a", "robe": "8d9a5a", "turban": "e7e1c8", "cap": "3a3a44", "band": "c9b98e"},
    "water": {"shirt": "8fb2c4", "vest": "6b4a34", "scarf": "d9d2bc", "sash": "3f6f8c", "pants": "44607a", "boots": "5e4636", "trim": "8a6a4a", "robe": "3f6f8c", "turban": "c8d4d8", "cap": "2f5870", "band": "d9d2bc"},
    "trader": {"shirt": "f0e8d6", "vest": "6a3a72", "scarf": "e0a83c", "sash": "d08a2c", "pants": "4a3a5c", "boots": "7a3a30", "trim": "f0c458", "robe": "7a3f86", "turban": "f0ead8", "cap": "4a2a5c", "band": "e0a83c"},
    "dervish": {"shirt": "b8a684", "vest": "7a5a3c", "scarf": "8a7a5c", "sash": "4e3a2c", "pants": "6a5a48", "boots": "6a4c38", "trim": "7e6a4a", "robe": "8a7352", "turban": "7a8a6a", "cap": "6a5640", "band": "8a7a5c"},
    # в бане (bath.gd): кожа, полотенце на бёдрах и на плечах
    "bath": {"shirt": "e8a772", "vest": "e0a06c", "scarf": "f2ecdc", "sash": "e0a06c", "pants": "d99a68", "boots": "d99a68", "trim": "d99a68", "robe": "f2ecdc", "turban": "f2ecdc", "cap": "f2ecdc", "band": "f2ecdc"},
    # чужие халаты с бельевой верёвки (robe.gd): сам вор под ними прежний, меняются халат, кушак и шарф
    "linered": {**OWN, "robe": "a8323a", "sash": "e0b04a", "scarf": "e6d6b0", "trim": "e8b850"},
    "lineblue": {**OWN, "robe": "2f4f8f", "sash": "d9d2bc", "scarf": "b8c4d0", "trim": "d8c89c"},
    "linegold": {**OWN, "robe": "c98a2e", "sash": "6a3a5c", "scarf": "efe4c8", "trim": "7a3a30"}}

def nnls(P, T, turns=500):                    # T ≈ W·P, W ≥ 0
    G = P @ P.T; B = T @ P.T; W = np.maximum(B / (np.diag(G) * len(P)), 1e-6)
    for _ in range(turns):
        W *= np.maximum(B, 0) / np.maximum(W @ G, 1e-9)
    return W

if __name__ == "__main__":
    base = np.array(Image.open(os.path.join(DIR, "base.png")).convert("RGB")).astype(float)[:OLD]
    # жилет: в полосе синий, у гостя зелёный, у бекзоды бордовый; берём светлую половину таких
    r, g, n = base[0], base[2 + 1], base[4]
    v = (r[:, 2] > r[:, 0] + 45) & (g[:, 1] > g[:, 0] + 45) & (n[:, 0] > n[:, 1] + 60)
    pick = base[:, v]; light = pick[0].sum(1); pick = pick[:, light > np.percentile(light, 55)]
    seen = {k: np.concatenate([rgb(h) for h in s.split()]) for k, s in SEEN.items() if s}
    seen["vest"] = np.median(pick, 1).reshape(-1); OWN["vest"] = "%02x%02x%02x" % tuple(int(q) for q in seen["vest"][:3])
    for inks in PLAIN.values(): inks["vest"] = inks["vest"] or OWN["vest"]
    print("жилет", ["%02x%02x%02x" % tuple(int(q) for q in c) for c in seen["vest"].reshape(6, 3)])
    for layer, cloth in LAYER.items():
        path = os.path.join(DIR, layer + ".png"); t = np.array(Image.open(path).convert("RGBA"))[:OLD]
        T = t[:, :, :3].astype(float).transpose(1, 0, 2).reshape(t.shape[1], -1)
        P = np.array([seen[k] for k in cloth] + [np.tile(rgb(h), OLD) for h in STILL])
        W = nnls(P, T); rows = [t]
        rest = (T - W @ P).reshape(-1, OLD, 3).mean(1)
        for name, inks in PLAIN.items():
            N = np.array([rgb(inks[k]) for k in cloth] + [rgb(h) for h in STILL])
            tail = rest
            if layer == "turban" and name == "dervish":        # у дервиша нет ни пера, ни камня: это просто конец чалмы
                N[cloth.index("trim")] = rgb("66764f"); N[len(cloth) + STILL.index("f9f3e7")] = rgb("94a482"); tail = rest * 0
            out = np.clip(W @ N + tail, 0, 255).round().astype(np.uint8)
            same = (np.abs(T.reshape(-1, OLD, 3) - T.reshape(-1, OLD, 3)[:, :1]).max((1, 2)) < 3) & (layer in ["base", "chapan"]); out[same] = t[0, same, :3]
            rows.append(np.concatenate([out, np.full((len(out), 1), 255, np.uint8)], 1)[None])
        Image.fromarray(np.concatenate(rows)).save(path, optimize=True); print(layer, t.shape[1], "ошибка разложения %.1f" % np.abs(T - W @ P).mean())
