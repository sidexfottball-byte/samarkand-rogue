extends RefCounted
# Картинки тайников (vaults.gd) и боевых залов (bosses.gd): всё рисуется кодом, 32 точки на клетку, на экране в полтора раза крупнее.
const F := preload("res://fine.gd")
const K := 1.5
const STONE := Color("8f8676")
const IRON := Color("6d7480")
const GOLD := Color("e0b24a")
static var cache := {}


static func tex(name: String) -> Texture2D:
	if not cache.has(name):
		cache[name] = ImageTexture.create_from_image(_make(name))
	return cache[name]


static func spr(c: CanvasItem, name: String, foot: Vector2, mod := Color.WHITE, k := K, flip := false) -> void:
	var t := tex(name)
	var s: Vector2 = t.get_size() * k
	var r := Rect2((foot - Vector2(s.x * 0.5, s.y)).round(), s)
	if flip:
		r.size.x = -r.size.x
	c.draw_texture_rect(t, r, false, mod)


# плашмя на полу: center — середина клетки
static func flat(c: CanvasItem, name: String, center: Vector2, mod := Color.WHITE) -> void:
	var t := tex(name)
	var s: Vector2 = t.get_size() * K
	c.draw_texture_rect(t, Rect2((center - s * 0.5).round(), s), false, mod)


# верёвка с витками
static func rope(c: CanvasItem, a: Vector2, b: Vector2) -> void:
	c.draw_line(a, b, Color("1c1613"), 7.0)
	c.draw_line(a, b, Color("8a7a62"), 4.0)
	var d := (b - a).normalized()
	for k in int(a.distance_to(b) / 9.0):
		var p := a + d * (k * 9.0 + 4.0)
		c.draw_line(p - d.orthogonal() * 2.0, p + d * 3.0 + d.orthogonal() * 2.0, Color("5c4e3c"), 1.5)


# балка с железным кольцом, на чём висит
static func ring(c: CanvasItem, p: Vector2) -> void:
	c.draw_rect(Rect2(p + Vector2(-21, -21), Vector2(42, 16)), Color("1c1613"))
	c.draw_rect(Rect2(p + Vector2(-19, -19), Vector2(38, 12)), Color("7a4c2c"))
	c.draw_rect(Rect2(p + Vector2(-19, -19), Vector2(38, 3)), Color("a06c40"))
	for x in [-15.0, 11.0]:
		c.draw_rect(Rect2(p + Vector2(x, -15), Vector2(4, 4)), Color("c9ced6"))
	c.draw_arc(p, 7.0, 0.0, TAU, 16, Color("14161c"), 6.0)
	c.draw_arc(p, 7.0, 0.0, TAU, 16, Color("9aa4b2"), 3.0)


# железная скоба в стене, за неё держится цепь
static func eye(c: CanvasItem, p: Vector2) -> void:
	c.draw_rect(Rect2(p + Vector2(-8, -9), Vector2(16, 13)), Color("14161c"))
	c.draw_rect(Rect2(p + Vector2(-6, -7), Vector2(12, 9)), Color("6c7684"))
	c.draw_rect(Rect2(p + Vector2(-6, -7), Vector2(12, 2)), Color("aeb8c6"))
	c.draw_rect(Rect2(p + Vector2(-2, -2), Vector2(4, 5)), Color("14161c"))


static func _make(name: String) -> Image:
	var bits := name.split(":")
	match bits[0]:
		"holes": return _holes()
		"spike": return F.rim(_spike(int(bits[1])))
		"blade": return F.rim(_blade())
		"press": return _press()
		"crumb": return _crumb(int(bits[1]))
		"plate": return _plate(bits[1] == "down")
		"sign": return _sign(bits[1])
		"relief": return _relief(bits[1])
		"rail": return _rail()
	return F.rim(_thing(bits[0], bits[1] if bits.size() > 1 else ""))


# решётка с дырами для шипов
static func _holes() -> Image:
	var i := F.blank(32, 32)
	F.box(i, 1, 1, 30, 30, F.tone(STONE, -0.44))
	F.box(i, 2, 2, 28, 28, F.tone(STONE, -0.26))
	for y in 3:
		for x in 3:
			F.ell(i, 7 + x * 9, 8 + y * 8, 3.2, 2.4, Color("120e10"))
			F.box(i, 5 + x * 9, 10 + y * 8, 5, 1, F.tone(STONE, 0.1))
	return i


static func _spike(up: int) -> Image:
	var i := F.blank(36, 36)
	var tall: int = [0, 5, 14, 20][up]
	for y in 3:
		for x in 3:
			var at := Vector2i(9 + x * 9, 15 + y * 8)
			for k in tall:
				var w := maxi(1, int(5.0 * (1.0 - float(k) / 21.0)))
				var t := F.tone(Color("a9b2bd"), 0.24 - 0.02 * k if k > tall - 4 else -0.22 + 0.02 * k)
				F.box(i, at.x - w / 2, at.y - k, w, 1, t)
				F.box(i, at.x - w / 2, at.y - k, 1, 1, F.tone(t, 0.3))
	return i


# лезвие маятника: полумесяц на стержне
static func _blade() -> Image:
	var i := F.blank(60, 44)
	for x in 52:
		var u := (x - 25.5) / 26.0
		var top := int(12 + 8.0 * u * u)
		var low := int(40 - 26.0 * u * u)
		for y in range(top, low):
			var t := F.tone(Color("9aa4b2"), -0.25 + 0.5 * F.h(x / 5, y / 3, 5) * 0.3)
			if y > low - 5:
				t = Color("e8f0f6") if y < low - 1 else Color("c8d4de")
			F.px(i, x + 4, y, t)
	F.box(i, 27, 0, 6, 16, F.tone(F.WOOD, -0.1))
	F.box(i, 28, 0, 2, 16, F.tone(F.WOOD, 0.24))
	F.ell(i, 30, 17, 5, 5, GOLD)
	F.ell(i, 30, 17, 2.4, 2.4, F.tone(GOLD, -0.4))
	return i


# каменный пресс: лицевая грань с бронзовыми шипами
static func _press() -> Image:
	var i := F.blank(64, 48)
	for y in 48:
		for x in 64:
			F.px(i, x, y, F.tone(STONE, (F.h(x / 4, y / 3, 11) - 0.5) * 0.16 - 0.06))
	F.box(i, 0, 0, 64, 2, F.tone(STONE, 0.24))
	F.box(i, 0, 0, 2, 48, F.tone(STONE, 0.14))
	F.box(i, 62, 0, 2, 48, F.tone(STONE, -0.4))
	F.box(i, 0, 40, 64, 8, F.tone(STONE, -0.42))
	for y in 2:
		for x in 4:
			var at := Vector2(9 + x * 15, 12 + y * 17)
			F.ell(i, at.x, at.y, 5, 5, F.tone(IRON, -0.3))
			F.ell(i, at.x - 0.6, at.y - 0.8, 3.4, 3.4, IRON)
			F.ell(i, at.x - 1.4, at.y - 1.6, 1.4, 1.4, F.tone(IRON, 0.5))
	F.box(i, 0, 47, 64, 1, F.INK)
	return i


# плита, которая не выдержит
static func _crumb(step: int) -> Image:
	var i := F.blank(32, 32)
	var c := F.tone(STONE, -0.12)
	for y in 30:
		for x in 30:
			F.px(i, x + 1, y + 1, F.tone(c, (F.h(x / 3, y / 3, 17) - 0.5) * 0.2))
	F.box(i, 1, 1, 30, 1, F.tone(c, 0.3))
	F.box(i, 1, 30, 30, 1, F.tone(c, -0.5))
	var dark := Color("16110f")
	for s in [[Vector2(4, 9), Vector2(14, 13)], [Vector2(14, 13), Vector2(18, 24)], [Vector2(14, 13), Vector2(27, 8)]] + ([[Vector2(18, 24), Vector2(28, 28)], [Vector2(5, 26), Vector2(16, 19)], [Vector2(20, 11), Vector2(26, 20)]] if step > 0 else []):
		F.line(i, s[0], s[1], 2 if step > 0 else 1, dark)
	return i


static func _plate(down: bool) -> Image:
	var i := F.blank(32, 32)
	F.box(i, 2, 2, 28, 28, Color("1a1412"))
	var o := 4 if down else 2
	F.box(i, 4, o + 2, 24, 24, F.tone(GOLD, -0.42 if down else -0.18))
	F.box(i, 6, o + 4, 20, 20, F.tone(GOLD, -0.26 if down else 0.0))
	F.box(i, 6, o + 4, 20, 1, F.tone(GOLD, 0.4))
	for k in 4:
		F.box(i, 9 + k * 4, o + 9 + k % 2 * 4, 2, 6, F.tone(GOLD, -0.4))
	return i


# знаки на плитах: верный (солнце) и чужой (рыба, лист, волна)
static func _glyph(i: Image, what: String, o: Vector2i, c: Color) -> void:
	match what:
		"sun":
			F.ell(i, o.x, o.y, 5, 5, c)
			for k in 8:
				var v := Vector2.from_angle(k * TAU / 8.0)
				F.line(i, Vector2(o) + v * 7.0, Vector2(o) + v * 10.0, 2, c)
		"moon":
			F.ell(i, o.x, o.y, 9, 9, c)
			F.ell(i, o.x + 4, o.y - 2, 7, 7, Color(0, 0, 0, 0))
			for y in range(-9, 10):
				for x in range(-9, 10):
					if Vector2(x - 4, y + 2).length() < 7.2:
						i.set_pixel(clampi(o.x + x, 0, i.get_width() - 1), clampi(o.y + y, 0, i.get_height() - 1), F.tone(STONE, -0.16))
		"leaf":
			F.ell(i, o.x, o.y, 4, 9, c)
			F.line(i, Vector2(o.x, o.y - 9), Vector2(o.x, o.y + 11), 1, F.tone(c, -0.5))
		_:
			F.ell(i, o.x - 1, o.y, 8, 4, c)
			for k in 5:
				F.box(i, o.x + 7 + k / 2, o.y - k, 1, 1 + k * 2, c)
			F.box(i, o.x - 6, o.y - 1, 2, 2, F.INK)


static func _sign(what: String) -> Image:
	var i := F.blank(32, 32)
	F.box(i, 1, 1, 30, 30, F.tone(STONE, -0.4))
	F.box(i, 2, 2, 28, 28, F.tone(STONE, -0.16))
	F.box(i, 2, 2, 28, 1, F.tone(STONE, 0.2))
	_glyph(i, what, Vector2i(16, 16), {"sun": Color("d9a640"), "moon": Color("8fb0d8")}.get(what, Color("6f8a6a") if what == "leaf" else Color("a86a58")))
	return i


# резной знак на стене: по таким и идти
static func _relief(what: String) -> Image:
	var i := F.blank(44, 44)
	F.box(i, 0, 0, 44, 44, F.tone(STONE, -0.45))
	F.box(i, 2, 2, 40, 40, F.tone(STONE, 0.02))
	F.box(i, 5, 5, 34, 34, F.tone(STONE, -0.16))
	_glyph(i, what, Vector2i(22, 22), Color("f6cf62") if what == "sun" else Color("b8d8ff"))
	return i


static func _rail() -> Image:
	var i := F.blank(32, 48)
	F.box(i, 1, 0, 30, 48, F.tone(STONE, -0.34))
	F.box(i, 5, 0, 22, 48, F.tone(STONE, -0.5))
	for y in range(3, 48, 8):
		F.box(i, 5, y, 22, 1, F.tone(STONE, -0.2))
	return i


static func _thing(what: String, how: String) -> Image:
	match what:
		"cup":
			# медный кубок с бирюзой: приз Большого лаза
			var i := F.blank(26, 34)
			for x in [4, 22]:
				F.ell(i, x, 11, 4, 5, F.tone(GOLD, -0.4))
				F.ell(i, x, 11, 2, 3, Color(0, 0, 0, 0))
			for y in 15:
				var w := int(9.0 - 0.03 * y * y)
				F.box(i, 13 - w, 3 + y, w * 2, 1, F.tone(GOLD, -0.1))
				F.box(i, 13 - w + 2, 3 + y, 3, 1, F.tone(GOLD, 0.35))
				F.box(i, 13 + w - 3, 3 + y, 3, 1, F.tone(GOLD, -0.38))
			F.box(i, 3, 2, 20, 2, F.tone(GOLD, 0.3))
			for k in 4:
				F.box(i, 6 + k * 4, 9, 2, 3, Color("38a89c"))
			F.box(i, 11, 18, 4, 8, F.tone(GOLD, -0.25))
			F.box(i, 7, 26, 12, 3, F.tone(GOLD, 0.05))
			F.box(i, 5, 29, 16, 3, F.tone(GOLD, -0.2))
			return i
		"hatch":
			# старый лаз: плита с кольцом, под ней ступени
			var i := F.blank(52, 34)
			F.box(i, 2, 8, 48, 24, F.tone(STONE, -0.36))
			F.box(i, 5, 10, 42, 18, Color("120d0c"))
			for k in 4:
				F.box(i, 7 + k * 4, 11 + k * 4, 38 - k * 8, 3, F.tone(STONE, -0.12 - k * 0.12))
			F.box(i, 2, 2, 48, 8, F.tone(STONE, 0.0))
			F.box(i, 2, 2, 48, 1, F.tone(STONE, 0.3))
			F.ell(i, 26, 6, 5, 3, F.tone(IRON, 0.1))
			F.ell(i, 26, 6, 3, 1.6, F.tone(STONE, -0.2))
			return i
		"gate":
			# дверь босса: тёмное дерево, медные гвозди, знак хозяина
			var i := F.blank(52, 60)
			F.box(i, 0, 0, 52, 60, F.tone(F.WOOD, -0.48))
			for x in 4:
				F.box(i, 4 + x * 11, 4, 10, 56, F.tone(F.WOOD, -0.2 - 0.05 * (x % 2)))
				F.box(i, 4 + x * 11, 4, 1, 56, F.tone(F.WOOD, 0.05))
			for y in [10, 48]:
				F.box(i, 3, y, 46, 4, F.tone(IRON, -0.2))
				for x in 5:
					F.ell(i, 8 + x * 9, y + 2, 1.6, 1.6, GOLD)
			F.ell(i, 26, 29, 12, 12, F.tone(GOLD, -0.35))
			F.ell(i, 26, 29, 10, 10, Color("2a1a18"))
			_badge(i, how, Vector2i(26, 29))
			return i
		"lever":
			var i := F.blank(28, 40)
			F.box(i, 4, 28, 20, 11, F.tone(STONE, -0.2))
			F.box(i, 4, 28, 20, 2, F.tone(STONE, 0.2))
			F.box(i, 9, 30, 10, 5, F.INK)
			F.line(i, Vector2(14, 32), Vector2(4 if how == "on" else 23, 8), 3, F.tone(F.WOOD, 0.0))
			F.ell(i, 5 if how == "on" else 22, 7, 4, 4, Color("7fd08a") if how == "on" else Color("d8543c"))
			return i
		"bar":
			# перекладина на двух цепях
			var i := F.blank(48, 76)
			for x in [6, 40]:
				for y in range(0, 62, 6):
					F.box(i, x + (y / 6) % 2, y, 3, 5, F.tone(IRON, -0.1 if y % 12 else 0.2))
			F.box(i, 2, 61, 44, 6, F.tone(F.WOOD, -0.2))
			F.box(i, 2, 61, 44, 2, F.tone(F.WOOD, 0.24))
			for x in [4, 40]:
				F.box(i, x, 60, 5, 8, F.tone(GOLD, -0.1))
			return i
		"block":
			var i := F.blank(34, 44)
			F.box(i, 1, 1, 32, 18, F.tone(STONE, 0.12))
			F.box(i, 1, 1, 32, 1, F.tone(STONE, 0.4))
			F.box(i, 1, 19, 32, 24, F.tone(STONE, -0.14))
			F.box(i, 5, 23, 24, 16, F.tone(STONE, -0.28))
			F.box(i, 7, 25, 20, 12, F.tone(STONE, -0.08))
			_glyph(i, "fish", Vector2i(17, 31), F.tone(GOLD, -0.2))
			F.box(i, 5, 5, 24, 10, F.tone(STONE, 0.02))
			return i
		"mirror":
			# бронзовое зеркало на вертлюге: how — / или \
			var i := F.blank(44, 48)
			F.ell(i, 22, 43, 11, 4, F.tone(F.WOOD, -0.25))
			F.box(i, 20, 26, 4, 16, F.tone(GOLD, -0.3))
			var a := Vector2(8, 32) if how == "a" else Vector2(8, 8)
			var b := Vector2(36, 8) if how == "a" else Vector2(36, 32)
			F.line(i, a, b, 8, F.tone(GOLD, -0.2))
			F.line(i, a + Vector2(1, 1), b - Vector2(1, 0), 4, Color("cfe6f2"))
			F.line(i, a.lerp(b, 0.2), a.lerp(b, 0.6), 2, Color("ffffff"))
			return i
		"emitter":
			var i := F.blank(36, 40)
			F.box(i, 4, 8, 26, 30, F.tone(STONE, -0.1))
			F.box(i, 4, 8, 26, 2, F.tone(STONE, 0.3))
			F.ell(i, 20, 21, 10, 10, F.tone(GOLD, -0.2))
			F.ell(i, 20, 21, 7, 7, Color("fff2b8"))
			F.ell(i, 20, 21, 4, 4, Color.WHITE)
			return i
		"crystal":
			var i := F.blank(32, 50)
			F.box(i, 7, 38, 18, 10, F.tone(STONE, -0.1))
			F.box(i, 7, 38, 18, 2, F.tone(STONE, 0.24))
			var c := Color("ffe486") if how == "on" else Color("5f7f9a")
			for y in 32:
				var w := int(9.0 * (1.0 - absf(y - 18.0) / 19.0)) + 1
				F.box(i, 16 - w, 6 + y, w * 2, 1, F.tone(c, -0.1))
				F.box(i, 16 - w, 6 + y, w, 1, F.tone(c, 0.24))
				F.box(i, 16 - w / 3, 6 + y, 1, 1, Color.WHITE)
			return i
		"stand":
			var i := F.blank(44, 34)
			F.box(i, 4, 6, 36, 27, F.tone(STONE, -0.18))
			F.box(i, 2, 3, 40, 8, F.tone(STONE, 0.1))
			F.box(i, 2, 3, 40, 1, F.tone(STONE, 0.4))
			F.box(i, 9, 15, 26, 13, F.tone(STONE, -0.34))
			_glyph(i, "sun", Vector2i(22, 21), F.tone(GOLD, -0.2))
			return i
		"book":
			var i := F.blank(30, 24)
			F.box(i, 2, 4, 26, 18, Color("7a2a2c"))
			F.box(i, 4, 6, 24, 15, Color("ead9b0"))
			F.box(i, 2, 3, 25, 16, Color("8f3436"))
			F.box(i, 2, 3, 4, 16, Color("5c1f24"))
			F.box(i, 10, 7, 12, 8, GOLD)
			F.box(i, 12, 9, 8, 4, Color("8f3436"))
			return i
		"order":
			var i := F.blank(30, 28)
			F.box(i, 4, 3, 21, 20, Color("efe0b8"))
			for y in 5:
				F.box(i, 7, 6 + y * 3, 14 - y % 2 * 4, 1, Color("6a4a34"))
			F.box(i, 2, 2, 25, 3, F.tone(Color("efe0b8"), -0.14))
			F.box(i, 2, 22, 25, 3, F.tone(Color("efe0b8"), -0.14))
			F.ell(i, 21, 22, 4.4, 4.4, Color("b8302c"))
			return i
		"share":
			var i := F.blank(32, 30)
			F.ell(i, 16, 19, 12, 10, Color("7d5a38"))
			F.ell(i, 14, 17, 8, 6, Color("96704a"))
			F.box(i, 11, 5, 10, 6, Color("7d5a38"))
			F.box(i, 10, 9, 12, 2, Color("c8a060"))
			for k in 6:
				F.ell(i, 5 + k * 4, 26 - k % 2 * 2, 2.4, 1.8, GOLD)
			return i
		"lens":
			var i := F.blank(32, 32)
			F.ell(i, 16, 15, 13, 13, F.tone(GOLD, -0.2))
			F.ell(i, 16, 15, 10, 10, Color("9fc8dc"))
			F.ell(i, 12, 11, 4, 3, Color("ecfaff"))
			F.line(i, Vector2(9, 21), Vector2(22, 8), 1, Color("4a6a80"))
			return i
		"hook":
			var i := F.blank(30, 34)
			F.ell(i, 15, 6, 5, 5, F.tone(IRON, 0.1))
			F.ell(i, 15, 6, 2.4, 2.4, Color(0, 0, 0, 0))
			F.box(i, 13, 10, 4, 11, IRON)
			for k in 24:
				var v := Vector2.from_angle(-0.2 + k * 0.15)
				F.box(i, int(13 + v.x * 8.0), int(21 + v.y * 8.0), 4, 4, F.tone(IRON, 0.2 * v.x))
			return i
	return F.blank(8, 8)


# знак босса на двери, на лазе и на полоске жизни
static func _badge(i: Image, who: String, o: Vector2i) -> void:
	match who:
		"bazaar":
			F.ell(i, o.x, o.y, 6, 6, GOLD)
			F.box(i, o.x - 2, o.y - 2, 4, 4, Color("2a1a18"))
		"registan":
			F.box(i, o.x - 3, o.y - 6, 6, 3, IRON)
			F.box(i, o.x - 4, o.y - 3, 8, 9, Color("ffd070"))
			F.box(i, o.x - 4, o.y + 5, 8, 2, IRON)
		"slums":
			F.line(i, Vector2(o.x - 7, o.y + 6), Vector2(o.x + 6, o.y - 7), 2, Color("cfd8e2"))
			F.line(i, Vector2(o.x + 7, o.y + 6), Vector2(o.x - 6, o.y - 7), 2, Color("cfd8e2"))
		"observatory":
			for k in 4:
				var v := Vector2.from_angle(k * TAU / 8.0)
				F.line(i, Vector2(o) - v * 7.0, Vector2(o) + v * 7.0, 2, Color("9fd0ff"))
		_:
			F.ell(i, o.x, o.y, 7, 7, GOLD)
			F.ell(i, o.x, o.y, 4, 4, Color("120c14"))
