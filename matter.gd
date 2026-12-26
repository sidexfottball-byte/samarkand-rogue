extends RefCounted
# Перекрасить железо в дерево или камень: серые точки картинки берут цвет материала, рукоять и обводка остаются.
const METAL := ["dagger", "sword", "shamshir", "spear", "mace", "axe", "twin", "flail", "flail_bar"]
const HUE := {"wood": [Color("4a2a18"), Color("d29a5c")], "stone": [Color("38383a"), Color("a9a598")]}


static func paint(im: Image, mat: String) -> Image:
	if not HUE.has(mat):
		return im
	var out: Image = im.duplicate()
	if out.is_compressed():
		out.decompress()
	out.convert(Image.FORMAT_RGBA8)
	for y in out.get_height():
		for x in out.get_width():
			var q := out.get_pixel(x, y)
			if q.a < 0.05 or q.v < 0.26 or q.s > 0.42 and q.h < 0.2 and q.v < 0.62:      # тёмное дерево рукояти
				continue
			var k := clampf((q.v - 0.2) / 0.8, 0.0, 1.0)
			if mat == "wood" and (x + y * 3) % 7 < 2 or mat == "stone" and posmod(hash(Vector2i(x / 2, y / 2)), 5) == 0:
				k *= 0.72            # волокно и сколы
			var c: Color = HUE[mat][0].lerp(HUE[mat][1], k)
			out.set_pixel(x, y, Color(c, q.a))
	return out
