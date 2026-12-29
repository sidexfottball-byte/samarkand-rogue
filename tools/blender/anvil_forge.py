# Наковальня кузнеца на пне по пояс вору (из art/props/anvil.webp): с молотом, что лежит сверху, и без него (молот у вора в руке).
# python3 tools/blender/anvil_forge.py
import os
from PIL import Image
root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../art/props")
CUT = (24, 38)                                        # столько строк пня вырезано
im = Image.open(os.path.join(root, "anvil.webp")).convert("RGBA"); W, half = im.width, im.height // 2
for name, bare in (("anvil_forge", False), ("anvil_forge_bare", True)):
    out = []
    for k in (0, 1):
        a = im.crop((0, k * half, W, (k + 1) * half)); px = a.load()
        if bare:
            for y in range(0, 6):
                for x in range(19, W): px[x, y] = (0, 0, 0, 0)
            for y in range(6, 10):
                for x in range(19, 34): px[x, y] = px[16, y]
                for x in range(34, W):
                    if y < 7: px[x, y] = (0, 0, 0, 0)
        b = Image.new("RGBA", (W, half - (CUT[1] - CUT[0])), (0, 0, 0, 0)); b.paste(a.crop((0, 0, W, CUT[0])), (0, 0)); b.paste(a.crop((0, CUT[1], W, half)), (0, CUT[0])); out.append(b)
    h = out[0].height; r = Image.new("RGBA", (W, h * 2), (0, 0, 0, 0)); r.paste(out[0], (0, 0)); r.paste(out[1], (0, h))
    r.save(os.path.join(root, name + ".webp"), lossless=True, quality=100); print(name, W, h)
