# sheet.py <лента.png> <лист.png> [увеличение] [ширина кадра] [высота]: лента крупно, с сеткой и номерами кадров
import sys
from PIL import Image, ImageDraw

src, out = sys.argv[1], sys.argv[2]
k = int(sys.argv[3]) if len(sys.argv) > 3 else 4
w = int(sys.argv[4]) if len(sys.argv) > 4 else 62
h = int(sys.argv[5]) if len(sys.argv) > 5 else 60
im = Image.open(src).convert("RGBA")
k = max(1, min(k, 1900 // im.width))      # шире 1900 картинка при просмотре всё равно ужмётся
big = im.resize((im.width * k, im.height * k), Image.NEAREST)
sheet = Image.new("RGBA", big.size, (128, 108, 92, 255))      # тон мостовой: силуэт виден как в игре
sheet.alpha_composite(big)
d = ImageDraw.Draw(sheet)
for x in range(0, big.width, w * k):
    d.line([(x, 0), (x, big.height)], fill=(60, 48, 44, 255))
    d.text((x + 3, 2), str(x // (w * k)), fill=(255, 255, 255, 255))
for y in range(0, big.height, h * k):
    d.line([(0, y), (big.width, y)], fill=(60, 48, 44, 255))
sheet.save(out)
print(out, sheet.size)
