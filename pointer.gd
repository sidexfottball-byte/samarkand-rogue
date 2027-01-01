extends RefCounted
# Указатель, «как во всех играх» (01.01): прыгающая стрелка над целью и на ней клавиша или мышь, которую жать.
# Цель за краем экрана — стрелка у края. Им пользуются главы, уроки ремесла и советы. Проверка: tools/pointer_test.gd
const GOLD := Color("ffd45a")
const INK := Color(0.07, 0.05, 0.05, 0.92)
const PAPER := Color("f4ead0")
const SCREEN := Rect2(70, 100, 1140, 540)      # за этой рамкой цель считаем не на виду


# стрелка остриём вниз (или по dir), tip — куда тычет
static func arrow(c: CanvasItem, tip: Vector2, dir := Vector2.DOWN) -> void:
	var back := -dir
	var side := dir.orthogonal()
	var pts := PackedVector2Array([tip, tip + back * 22.0 + side * 20.0, tip + back * 22.0 + side * 8.0, tip + back * 42.0 + side * 8.0,
		tip + back * 42.0 - side * 8.0, tip + back * 22.0 - side * 8.0, tip + back * 22.0 - side * 20.0])
	c.draw_colored_polygon(pts, GOLD)
	pts.append(tip)
	c.draw_polyline(pts, INK, 4.0)


# стрелка над вещью и клавиша над стрелкой. key "" — только стрелка
static func over(c: CanvasItem, at: Vector2, key: String, t: float) -> void:
	var tip := at + Vector2(0, -50.0 - 10.0 * absf(sin(t * 3.4)))
	arrow(c, tip)
	if key != "":
		cap(c, tip + Vector2(0, -66.0), key, t)


# клавиша, что «нажимается»; ЛКМ и ПКМ — мышь с горящей кнопкой
static func cap(c: CanvasItem, mid: Vector2, key: String, t: float) -> void:
	var pressed := fposmod(t, 0.9) > 0.6
	if key == "ЛКМ" or key == "ПКМ":
		_mouse(c, mid, key == "ПКМ", pressed)
		return
	var f := ThemeDB.fallback_font
	var w := maxf(36.0, f.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x + 18.0)
	var r := Rect2(mid.x - w / 2.0, mid.y - 18.0, w, 34.0)
	c.draw_rect(Rect2(r.position + Vector2(-3, 4), r.size + Vector2(6, 3)), INK)
	if pressed:
		r.position.y += 4.0
	c.draw_rect(r.grow(3), INK)
	c.draw_rect(r, GOLD if pressed else PAPER)
	c.draw_string(f, Vector2(r.position.x, r.position.y + 24.0), key, HORIZONTAL_ALIGNMENT_CENTER, w, 19, Color("20192c"))


static func _mouse(c: CanvasItem, mid: Vector2, right: bool, pressed: bool) -> void:
	var r := Rect2(mid.x - 16.0, mid.y - 24.0, 32.0, 46.0)
	c.draw_rect(r.grow(3), INK)
	c.draw_rect(r, PAPER)
	var half := Rect2(r.position + Vector2(16.0 if right else 0.0, 0.0), Vector2(16.0, 20.0))
	c.draw_rect(half, Color("e8553a") if pressed else GOLD)
	c.draw_line(Vector2(mid.x, r.position.y), Vector2(mid.x, r.position.y + 20.0), INK, 3.0)
	c.draw_line(Vector2(r.position.x, r.position.y + 20.0), Vector2(r.end.x, r.position.y + 20.0), INK, 3.0)
	var f := ThemeDB.fallback_font
	var word := "ПКМ" if right else "ЛКМ"
	c.draw_string_outline(f, Vector2(r.end.x + 7.0, mid.y + 6.0), word, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, 6, INK)
	c.draw_string(f, Vector2(r.end.x + 7.0, mid.y + 6.0), word, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, PAPER)


# цель в мире -> где она на экране (город и логово считают камеру по-разному)
static func on_screen(g, at: Vector2) -> Vector2:
	if g.mode == "lair":
		return (at - g.den.cam(g) - g.Lounge.shift) * g.zoom
	return (at - g.cam_view) * g.zoom


# цель за краем экрана: большая стрелка у края в её сторону (рисуется поверх всего)
static func edge(g, c: CanvasItem, at: Vector2, t: float) -> void:
	var o := on_screen(g, at)
	if SCREEN.has_point(o):
		return
	var v := (o - Vector2(640, 360)).normalized()
	var p := Vector2(clampf(o.x, SCREEN.position.x, SCREEN.end.x), clampf(o.y, SCREEN.position.y, SCREEN.end.y))
	arrow(c, p + v * (14.0 + 8.0 * absf(sin(t * 3.4))), v)
