extends RefCounted
# Рамки рукописи для надписей поверх игры: тёмный лак, медная кромка, золотая нить и розетки по углам.
const LACQUER := Color("101b20")
const COPPER := Color("8a6b55")
const SAND := Color("eabf86")
const IVORY := Color("fff0d4")
const GLAZE := Color("8ed3c7")

const LAMP := ["...oo...", "..oyyo..", ".oywwyo.", ".oywwyo.", ".oyyyyo.", "..oyyo..", "...bb...", "...bb..."]
const EAR := ["..ooo...", ".oyyyo..", "oyo..yo.", "oy.oo.y.", ".o.oyo..", "...oy...", "..oyo...", "...o...."]
const INKS := {"o": Color("a86f35"), "y": Color("f0bd58"), "w": Color("fff6d8"), "b": Color("8a6b55")}


# пластина со срезанными углами; rich — с розетками
static func panel(c: CanvasItem, r: Rect2, alpha := 1.0, rich := true) -> void:
	var a := r.position
	var b := r.end
	var k := 6.0
	var shape := PackedVector2Array([a + Vector2(k, 0), Vector2(b.x - k, a.y), Vector2(b.x, a.y + k), b - Vector2(0, k), b - Vector2(k, 0), Vector2(a.x + k, b.y), Vector2(a.x, b.y - k), a + Vector2(0, k)])
	c.draw_colored_polygon(shape, Color(LACQUER, 0.84 * alpha))
	shape.append(shape[0])
	c.draw_polyline(shape, Color(COPPER, 0.95 * alpha), 2.0)
	c.draw_rect(r.grow(-4.0), Color(SAND, 0.26 * alpha), false, 1.0)
	if not rich:
		return
	for q in [a + Vector2(4, 4), Vector2(b.x - 4, a.y + 4), Vector2(a.x + 4, b.y - 4), b - Vector2(4, 4)]:
		star(c, q, 4.5, Color(SAND, alpha), Color(GLAZE.darkened(0.35), alpha))


static func star(c: CanvasItem, at: Vector2, s: float, edge: Color, fill: Color) -> void:
	c.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -s), at + Vector2(s, 0), at + Vector2(0, s), at + Vector2(-s, 0)]), edge)
	c.draw_rect(Rect2(at - Vector2(s, s) * 0.62, Vector2(s, s) * 1.24), edge)
	c.draw_rect(Rect2(at - Vector2(s, s) * 0.38, Vector2(s, s) * 0.76), fill)


# полоска: медный жёлоб, глянец сверху, риски через четверть
static func bar(c: CanvasItem, r: Rect2, k: float, col: Color) -> void:
	c.draw_rect(r.grow(1.5), COPPER.darkened(0.25))
	c.draw_rect(r, Color("0a1216"))
	var w := r.size.x * clampf(k, 0.0, 1.0)
	c.draw_rect(Rect2(r.position, Vector2(w, r.size.y)), col.darkened(0.18))
	c.draw_rect(Rect2(r.position, Vector2(w, r.size.y * 0.45)), col.lightened(0.22))
	for q in [0.25, 0.5, 0.75]:
		c.draw_rect(Rect2(r.position.x + r.size.x * q, r.position.y, 1, r.size.y), Color(0, 0, 0, 0.35))


static func icon(c: CanvasItem, rows: Array, at: Vector2, s := 2.0) -> void:
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			if row[x] != ".":
				c.draw_rect(Rect2(at + Vector2(x, y) * s, Vector2(s, s)), INKS[row[x]])


# заголовок района: полосы, розетка и линии, расходящиеся от середины
static func title(c: CanvasItem, big: String, small: String, font: Font, plain: Font, t: float, life: float) -> void:
	var grow := smoothstep(0.0, 0.5, t)
	var a := grow * smoothstep(0.0, 0.7, life - t)
	var bar_h := 46.0 * a
	c.draw_rect(Rect2(0, 0, 1280, bar_h), Color(0.02, 0.03, 0.04, 0.9))
	c.draw_rect(Rect2(0, 720 - bar_h, 1280, bar_h), Color(0.02, 0.03, 0.04, 0.9))
	c.draw_rect(Rect2(0, bar_h, 1280, 1.5), Color(COPPER, a))
	c.draw_rect(Rect2(0, 720 - bar_h - 1.5, 1280, 1.5), Color(COPPER, a))
	c.draw_polygon(PackedVector2Array([Vector2(190, 112), Vector2(640, 112), Vector2(1090, 112), Vector2(1090, 236), Vector2(640, 236), Vector2(190, 236)]), PackedColorArray([Color(0, 0, 0, 0), Color(0.02, 0.04, 0.05, 0.62 * a), Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0.02, 0.04, 0.05, 0.62 * a), Color(0, 0, 0, 0)]))
	var size := 58
	var w := font.get_string_size(big, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	c.draw_string(font, Vector2(640 - w * 0.5 + 2, 184), big, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0, 0, 0, 0.8 * a))
	c.draw_string(font, Vector2(640 - w * 0.5, 181), big, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(Color("f4dcae"), a))
	c.draw_string(plain, Vector2(0, 226), small, HORIZONTAL_ALIGNMENT_CENTER, 1280.0, 18, Color(GLAZE, a))
	for s in [-1.0, 1.0]:
		var far := lerpf(16.0, 230.0, grow)
		c.draw_line(Vector2(640 + s * 16, 200), Vector2(640 + s * far, 200), Color(SAND, a), 1.5)
		star(c, Vector2(640 + s * far, 200), 3.5, Color(SAND, a), Color(COPPER, a))
	star(c, Vector2(640, 200), 8.0, Color(SAND, a), Color(GLAZE.darkened(0.3), a))
