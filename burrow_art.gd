extends RefCounted
# Как выглядит выкопанное: утоптанный земляной пол, срез глины слоями с камнями и крепью, край стены, трещины и кирка.
# Пиксель 3 точки, свет сверху справа, как во всём логове.
const P := 3.0
const CHIP := [Color("a06a44"), Color("7a4c32"), Color("98a0ac")]
static var _tex := {}


static func _h(x: int, y: int, s: int) -> float:
	return float(hash(Vector3i(x, y, s)) & 0xffff) / 65535.0


static func _t(id: String, w: int, h: int, paint: Callable) -> Texture2D:
	if not _tex.has(id):
		var im := Image.create(w, h, false, Image.FORMAT_RGBA8)
		paint.call(im)
		_tex[id] = ImageTexture.create_from_image(im)
	return _tex[id]


static func ground(c: CanvasItem, r: Rect2, n: int) -> void:
	var t := _t("floor%d" % n, 16, 16, func(im: Image):
		for y in 16:
			for x in 16:
				var v := _h(x / 2, y / 2, n) * 0.6 + _h(x, y, n + 9) * 0.4
				im.set_pixel(x, y, Color("7d5238").lightened(0.05) if v > 0.72 else (Color("6b4430") if v < 0.28 else Color("75492f")))
		for k in 3:
			var at := Vector2i(1 + int(_h(k, n, 3) * 12), 1 + int(_h(k, n, 4) * 13))
			im.set_pixelv(at, Color("a07a58"))
			im.set_pixelv(at + Vector2i(1, 0), Color("8a6448"))
			im.set_pixelv(at + Vector2i(0, 1), Color("4a2d20")))
	c.draw_texture_rect(t, r, false)


# срез земли. r — нижняя клетка стены; tall — стена в две клетки, иначе за ней уже выкопано
static func face(c: CanvasItem, r: Rect2, n: int, tall: bool, post: bool) -> void:
	var t := _t("face%d%s" % [n, post], 16, 32, func(im: Image):
		var lay := [Color("5a3826"), Color("8a5a3a"), Color("7a4c32"), Color("94643f"), Color("6b4430"), Color("7f5136")]
		for y in 32:
			for x in 16:
				var band := clampi(int((y + sin((x + n * 5) * 0.5) * 1.3) / 5.4), 0, 5)
				var col: Color = lay[band]
				var v := _h(x, y, n + 20)
				im.set_pixel(x, y, col.lightened(0.07) if v > 0.82 else (col.darkened(0.12) if v < 0.16 else col))
		for k in 3:       # камни в глине
			var at := Vector2i(1 + int(_h(k, n, 5) * 10), 7 + int(_h(k, n, 6) * 19))
			for y in 3:
				for x in 4:
					if (x == 0 or x == 3) and y != 1:
						continue
					im.set_pixelv(at + Vector2i(x, y), Color("b0aca6") if y == 0 else (Color("88847f") if y == 1 else Color("5c5652")))
		for x in 16:      # верхняя балка крепи
			im.set_pixel(x, 0, Color("3a2116"))
			im.set_pixel(x, 1, Color("c08a54"))
			im.set_pixel(x, 2, Color("9a6538") if (x + n) % 7 else Color("7a4c2a"))
			im.set_pixel(x, 3, Color("7a4c2a"))
			im.set_pixel(x, 4, Color("2e1a12"))
			im.set_pixel(x, 31, Color("38211a"))
		if post:
			for y in range(5, 32):
				for x in 4:
					im.set_pixel(6 + x, y, [Color("7a4c2a"), Color("9a6538"), Color("c08a54"), Color("3a2116")][x])
				im.set_pixel(5, y, Color("3a2116")))
	if tall:
		c.draw_texture_rect(t, Rect2(r.position - Vector2(0, r.size.y), Vector2(r.size.x, r.size.y * 2.0)), false)
	else:
		c.draw_texture_rect_region(t, r, Rect2(0, 0, 16, 16))
	# тень стены на полу
	var y0 := r.end.y
	c.draw_rect(Rect2(r.position.x, y0, r.size.x, 9), Color(0.05, 0.02, 0.08, 0.42))
	c.draw_rect(Rect2(r.position.x, y0 + 9, r.size.x, 9), Color(0.05, 0.02, 0.08, 0.24))
	c.draw_rect(Rect2(r.position.x, y0 + 18, r.size.x, 9), Color(0.05, 0.02, 0.08, 0.1))


# край земли у выкопанной клетки r со стороны d
static func rim(c: CanvasItem, r: Rect2, d: Vector2i) -> void:
	var lit := Color("94643f")
	var dark := Color("4a2d20")
	if d == Vector2i.DOWN:
		c.draw_rect(Rect2(r.position.x, r.end.y - 3, r.size.x, 3), Color(0.05, 0.02, 0.08, 0.3))
		c.draw_rect(Rect2(r.position.x, r.end.y, r.size.x, 6), lit)
		c.draw_rect(Rect2(r.position.x, r.end.y + 6, r.size.x, 6), dark)
		return
	var left := d == Vector2i.LEFT
	c.draw_rect(Rect2(r.position.x - 6 if left else r.end.x, r.position.y, 6, r.size.y), lit if left else Color("7a4c32"))
	c.draw_rect(Rect2(r.position.x - 9 if left else r.end.x + 6, r.position.y, 3, r.size.y), dark)
	for k in 3:
		var w := 6.0 * (3 - k)
		c.draw_rect(Rect2(r.position.x if left else r.end.x - w, r.position.y, w, r.size.y), Color(0.05, 0.02, 0.08, 0.13))


# стена, в которую сейчас ударит кирка: светлый уголок и трещины
static func mark(c: CanvasItem, r: Rect2, k: float, time: float) -> void:
	var col := Color(1.0, 0.85, 0.5, 0.55 + 0.2 * sin(time * 5.0))
	for q: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
		var p := r.position + q * r.size
		var s := Vector2(1.0 - q.x * 2.0, 1.0 - q.y * 2.0)
		c.draw_rect(Rect2(p, Vector2(12.0 * s.x, 3.0 * s.y)).abs(), col)
		c.draw_rect(Rect2(p, Vector2(3.0 * s.x, 12.0 * s.y)).abs(), col)
	if k <= 0.0:
		return
	var mid := r.get_center()
	for i in int(ceilf(k * 6.0)):
		var v := Vector2.from_angle(i * 1.9 + 0.4)
		var a := mid
		for j in 3:
			var b := a + v.rotated(sin(i * 3.0 + j * 2.0) * 0.7) * 7.0
			c.draw_line(a, b, Color(0.12, 0.05, 0.05, 0.85), 3.0)
			a = b


# кирка в руке: u от 1 (замах) до 0 (удар)
static func pick(c: CanvasItem, hand: Vector2, u: float, side: float, copper := false) -> void:
	var ang := lerpf(0.5, -1.7, u)
	c.draw_set_transform(hand, ang if side > 0.0 else -ang, Vector2(side, 1.0))
	c.draw_rect(Rect2(-6, -2, 36, 4), Color("3a2116"))
	c.draw_rect(Rect2(-6, -1, 36, 2), Color("b07a48"))
	for k in 5:
		var w := 4.0 if k in [1, 2, 3] else 3.0
		c.draw_rect(Rect2(27 - absf(k - 2) * 2.0, -14 + k * 6, w + 2, 6), Color("7a3018") if copper else Color("5c6470"))
		c.draw_rect(Rect2(28 - absf(k - 2) * 2.0, -14 + k * 6, w - 1, 6), Color("e08a4c") if copper else Color("c8d4e4"))
	c.draw_set_transform(Vector2.ZERO)
