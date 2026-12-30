extends RefCounted
# Всплывающие надписи («+ Шашлык», «сытость +35») не ложатся на подсказку с клавишами:
# пока подсказка на экране, вся стопка поднимается над ней и дальше плывёт сама.

const SIZE := 22
const GAP := 6.0


static func box(f: Dictionary) -> Rect2:
	var w: float = ThemeDB.fallback_font.get_string_size(f["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE).x
	return Rect2(f["pos"].x - 30.0, f["pos"].y - 18.0, w, 23.0)


# на сколько поднять каждую надпись, чтобы ни одна не лежала на подсказках
static func lifts(list: Array, hints: Array) -> Array:
	var out: Array = []
	out.resize(list.size())
	out.fill(0.0)
	for h: Rect2 in hints:
		var near: Array = []
		var up := 0.0
		for i in list.size():
			var b := box(list[i])
			if b.position.x > h.end.x or b.end.x < h.position.x or b.position.y > h.end.y or b.end.y < h.position.y - 70.0:
				continue
			near.append(i)
			up = maxf(up, b.end.y + GAP - h.position.y)
		for i in near:
			out[i] = maxf(out[i], up)
	return out


static func draw(c: CanvasItem, list: Array, hints: Array) -> void:
	var up := lifts(list, hints)
	for i in list.size():
		var f: Dictionary = list[i]
		var col: Color = f["col"]
		col.a = clampf(f["t"] * 2.0, 0.0, 1.0)
		c.draw_string_outline(ThemeDB.fallback_font, f["pos"] + Vector2(-30, -up[i]), f["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE, 7, Color(0.07, 0.04, 0.05, 0.9 * col.a))
		c.draw_string(ThemeDB.fallback_font, f["pos"] + Vector2(-30, -up[i]), f["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE, col)
