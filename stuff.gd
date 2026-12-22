extends RefCounted
# Предметы двора Ходжи Салима и города, мелким пикселем. Вызывается из things.gd, если там такого имени нет.
const F := preload("res://fine.gd")
const STRAW := Color("d9ab55")
const BONE := Color("e6dcc2")


static func make(name: String, frame: int) -> Image:
	match name:
		"straw": return F.rim(_straw(frame))
		"bones": return F.rim(_bones())
		"shards": return _shards()
		"swing_sack": return F.rim(_swing())
		"key_purse": return F.rim(_purse())
		"trap": return _trap(frame)
		"dart_holes": return _holes()
		"well": return F.rim(_well())
		"rope": return F.rim(_rope())
		"ladder": return Things._roof_ladder(0)
		"ladder_top": return F.rim(_ladder_top())
		"dial": return F.rim(_dial(frame))
		"sign0", "sign1", "sign2", "sign3": return _sign(int(name.right(1)), frame == 1)
		"mosaic": return _mosaic(frame)
		"stone_door": return F.rim(_stone_door(frame))
		"palace_door": return F.rim(_palace_door())
		"anvil": return F.rim(_anvil())
		"loom": return F.rim(_loom())
		"mill": return F.rim(_mill(frame))
		"bars": return F.rim(_bars())
		"bricks": return F.rim(_bricks())
		"cart": return F.rim(_cart())
		"hay": return F.rim(_hay())
		"sheep": return F.rim(_sheep(frame))
		"stash": return _stash(frame)
	return null


const Things := preload("res://things.gd")
const TIMBER := Color("a5703f")
const STONE := Color("b3a692")
const ROPE := Color("d8c08a")


# колодец: каменное кольцо, ворот на двух столбах, ведро
static func _well() -> Image:
	var i := F.blank(52, 58)
	F.plank(i, Rect2i(5, 6, 4, 40), TIMBER)
	F.plank(i, Rect2i(43, 6, 4, 40), TIMBER)
	F.plank(i, Rect2i(2, 4, 48, 4), F.tone(TIMBER, 0.1), true)
	F.plank(i, Rect2i(9, 14, 34, 4), F.tone(TIMBER, -0.2), true)
	for k in 6:
		F.box(i, 20 + k * 2, 13, 1, 6, ROPE)
	F.box(i, 25, 18, 1, 14, ROPE)
	F.ell(i, 25.5, 38, 21, 9, F.tone(STONE, 0.2))
	F.ell(i, 25.5, 38, 15, 6, Color("0d0a16"))
	F.box(i, 21, 27, 9, 8, F.tone(TIMBER, -0.1))
	F.box(i, 21, 29, 9, 1, Color("5a5f68"))
	F.box(i, 21, 33, 9, 1, Color("5a5f68"))
	for y in range(38, 54):
		var t := 1.0 - pow((y - 42.0) / 13.0, 2.0) if y > 42 else 1.0
		var w := int(21.0 * sqrt(maxf(0.0, t)))
		for x in range(25 - w, 26 + w):
			if y > 38 + int(9.0 * sqrt(maxf(0.0, 1.0 - pow((x - 25.5) / 21.0, 2.0)))) - 1:
				var joint := y % 6 == 0 or (x + (y / 6) * 5) % 10 == 0
				F.px(i, x, y, F.tone(STONE, (-0.45 if joint else 0.12) - absf(x - 17) * 0.016))
	return i


# верёвка и свет из колодца, если смотреть снизу
static func _rope() -> Image:
	var i := F.blank(30, 76)
	F.ell(i, 14.5, 71, 13, 4, Color(0.75, 0.85, 1.0, 0.35))
	F.ell(i, 14.5, 71, 8, 2.4, Color(0.85, 0.92, 1.0, 0.45))
	for y in 68:
		F.box(i, 13 + int(1.2 * sin(y * 0.16)), y, 3, 1, F.tone(ROPE, 0.2 if y % 4 < 2 else -0.25))
	for k in 5:
		F.box(i, 11, 10 + k * 13, 7, 4, F.tone(ROPE, -0.1))
		F.box(i, 11, 10 + k * 13, 7, 1, F.tone(ROPE, 0.35))
	return i


# верх лестницы над краем мостков
static func _ladder_top() -> Image:
	var i := F.blank(30, 40)
	F.box(i, 2, 28, 26, 12, Color("171019"))
	for x: int in [6, 20]:
		F.plank(i, Rect2i(x, 2, 4, 37), F.tone(TIMBER, 0.12))
	for y in [8, 17, 26, 34]:
		F.plank(i, Rect2i(8, y, 14, 3), Color("c98f55"), true)
	F.box(i, 19, 6, 6, 3, Color("a8352f"))
	F.box(i, 21, 9, 3, 9, Color("a8352f"))
	return i


# каменный круг с кольцом делений, цвет кольца — цвет зала с ответом
static func _dial(k: int) -> Image:
	var i := F.blank(54, 60)
	F.box(i, 17, 44, 20, 14, F.tone(STONE, -0.3))
	F.box(i, 14, 54, 26, 5, F.tone(STONE, -0.1))
	F.box(i, 14, 54, 26, 1, F.tone(STONE, 0.3))
	F.ell(i, 26.5, 25, 25, 24, F.tone(STONE, -0.25))
	F.ell(i, 26.5, 24, 24, 23, STONE)
	F.ell(i, 26.5, 24, 20, 19, preload("res://places.gd").HUES[k])
	F.ell(i, 26.5, 24, 17, 16, Color("1c2348"))
	for a in 24:
		var v := Vector2.from_angle(a * TAU / 24.0)
		F.px(i, int(26.5 + v.x * 22), int(24 + v.y * 21), Color("5a5044"))
		if a % 6 == 0:
			F.box(i, int(26 + v.x * 21), int(23 + v.y * 20), 2, 2, Color("e6c35a"))
	return i


# четыре знака: солнце, месяц, звезда, рыба
static func _sign(k: int, lit: bool) -> Image:
	var i := F.blank(26, 26)
	var c := Color("ffe08a") if lit else Color("c9d2e6")
	var dark := F.tone(c, -0.35)
	match k:
		0:
			for a in 8:
				var v := Vector2.from_angle(a * TAU / 8.0)
				F.line(i, Vector2(12.5, 12.5) + v * 8.0, Vector2(12.5, 12.5) + v * 11.5, 2, c)
			F.ell(i, 12.5, 12.5, 6.4, 6.4, c)
			F.ell(i, 12.5, 12.5, 3.0, 3.0, dark)
		1:
			F.ell(i, 12.5, 12.5, 10, 10, c)
			var cut := F.blank(26, 26)
			F.ell(cut, 17.0, 10.0, 8.6, 8.6, Color.WHITE)
			for y in 26:
				for x in 26:
					if cut.get_pixel(x, y).a > 0.5:
						i.set_pixel(x, y, Color(0, 0, 0, 0))
		2:
			for y in range(-12, 13):
				for x in range(-12, 13):
					var q := F.star(x, y)
					if q < 9.5:
						F.px(i, 13 + x, 13 + y, dark if q < 3.6 else c)
		3:
			F.ell(i, 11, 13, 8.5, 5.4, c)
			for x in 7:
				F.box(i, 18 + x, 13 - x, 1, 1 + x * 2, c)
			F.box(i, 6, 11, 2, 2, Color("1c2348"))
			F.box(i, 12, 10, 1, 7, dark)
			F.box(i, 15, 11, 1, 5, dark)
	return i


# такой же знак, выложенный на полу зала, в кольце того же цвета
static func _mosaic(k: int) -> Image:
	var i := F.blank(74, 62)
	var hue: Color = preload("res://places.gd").HUES[k]
	F.ell(i, 36.5, 30.5, 36, 30, Color(0.05, 0.04, 0.12, 0.8))
	F.ell(i, 36.5, 30.5, 34, 28, F.tone(hue, -0.15))
	F.ell(i, 36.5, 30.5, 29, 23, Color("efe2c0"))
	F.ell(i, 36.5, 30.5, 27, 21, Color("1c2a5a"))
	for a in 40:
		var v := Vector2.from_angle(a * TAU / 40.0)
		F.box(i, int(36 + v.x * 31.5), int(30 + v.y * 25.5), 2, 2, Color("efe2c0") if a % 2 == 0 else F.tone(hue, -0.4))
	return i


# дверь-плита; 1 — отъехала, остался порог
static func _stone_door(frame: int) -> Image:
	var i := F.blank(70, 78)
	if frame == 1:
		F.box(i, 0, 72, 70, 5, F.tone(STONE, -0.35))
		F.box(i, 0, 72, 70, 1, F.tone(STONE, 0.1))
		F.slab(i, Rect2i(0, 8, 9, 64), STONE, F.tone(STONE, -0.5))
		return i
	F.slab(i, Rect2i(1, 4, 68, 72), F.tone(STONE, -0.05), F.tone(STONE, -0.5))
	F.box(i, 4, 7, 62, 66, F.tone(STONE, -0.30))
	F.slab(i, Rect2i(6, 9, 58, 62), STONE, F.tone(STONE, -0.4))
	for k in 3:
		F.ell(i, 17 + k * 18, 40, 7.5, 7.5, F.tone(STONE, -0.45))
		F.ell(i, 17 + k * 18, 40, 6, 6, preload("res://places.gd").HUES[k])
		F.ell(i, 17 + k * 18, 40, 3, 3, Color("1c2348"))
	F.box(i, 8, 58, 54, 2, F.tone(STONE, -0.4))
	F.box(i, 8, 20, 54, 2, F.tone(STONE, -0.4))
	return i


# ворота дворца поперёк прохода: створка на всю ширину улочки
static func _palace_door() -> Image:
	var i := F.blank(34, 92)
	F.plank(i, Rect2i(2, 2, 30, 88), Color("7a3040"))
	for k in 4:
		F.box(i, 4, 6 + k * 21, 26, 17, F.tone(Color("7a3040"), -0.3))
		F.box(i, 5, 7 + k * 21, 24, 15, Color("8f3c4c"))
		for y in range(-6, 7):
			for x in range(-6, 7):
				var q := F.star(x, y)
				if q < 6.0 and (q > 4.2 or q < 1.8):
					F.px(i, 17 + x, 14 + k * 21 + y, Color("e6b422"))
	for k in 6:
		F.ell(i, 28, 9 + k * 15, 1.6, 1.6, Color("e6b422"))
	return i


static func _anvil() -> Image:
	var i := F.blank(44, 40)
	F.lathe(i, 22, 20, F.curve([[0, 11.0], [18, 13.0]]), TIMBER, 0.1)
	var steel := Color("8d97a6")
	F.box(i, 12, 10, 24, 7, steel)
	F.box(i, 12, 10, 24, 1, F.tone(steel, 0.5))
	for k in 9:
		F.box(i, 3 + k, 10, 1, 1 + k * 2 / 3, steel)
	F.box(i, 17, 17, 14, 4, F.tone(steel, -0.35))
	F.line(i, Vector2(24, 9), Vector2(36, 2), 2, TIMBER)
	F.box(i, 19, 5, 7, 5, F.tone(steel, -0.2))
	F.box(i, 28, 9, 6, 1, Color("ff9a4a"))
	return i


# ткацкий станок с начатым ханатласом
static func _loom() -> Image:
	var i := F.blank(64, 58)
	for x: int in [3, 56]:
		F.plank(i, Rect2i(x, 2, 5, 54), TIMBER)
	F.plank(i, Rect2i(0, 4, 64, 4), F.tone(TIMBER, 0.12), true)
	F.plank(i, Rect2i(5, 40, 54, 5), TIMBER, true)
	var dye := [Color("b8392b"), Color("e0b040"), Color("1f7f86"), Color("efe2c0"), Color("5a2a6a")]
	for x in range(9, 55):
		for y in range(8, 40):
			var c: Color
			if y < 24:
				c = Color("e8dcc0") if x % 2 == 0 else Color(0, 0, 0, 0)
			else:
				c = dye[posmod(int(absf(x % 18 - 9.0) + y) / 4, 5)]
			if c.a > 0.0:
				i.set_pixel(x, y, c)
	F.box(i, 9, 23, 46, 2, F.tone(TIMBER, -0.35))
	for k in 5:
		F.box(i, 14 + k * 9, 50, 5, 5, dye[k])
	return i


# колесо бумажной мельницы: четыре положения
static func _mill(frame: int) -> Image:
	var i := F.blank(72, 72)
	F.plank(i, Rect2i(8, 20, 6, 50), F.tone(TIMBER, -0.25))
	F.plank(i, Rect2i(58, 20, 6, 50), F.tone(TIMBER, -0.25))
	var mid := Vector2(35.5, 34.5)
	for k in 8:
		var v := Vector2.from_angle((k + frame * 0.25) * TAU / 8.0)
		F.line(i, mid, mid + v * 29.0, 3, F.tone(TIMBER, 0.05 if v.y < 0 else -0.2))
		var side := Vector2(-v.y, v.x)
		F.line(i, mid + v * 30.0 - side * 6.0, mid + v * 30.0 + side * 6.0, 4, F.tone(TIMBER, 0.25))
	for a in 90:
		var v := Vector2.from_angle(a * TAU / 90.0)
		for r: float in [24.0, 25.0]:
			F.px(i, int(mid.x + v.x * r), int(mid.y + v.y * r), F.tone(TIMBER, -0.1 if v.y > 0 else 0.3))
	F.ell(i, mid.x, mid.y, 5, 5, Color("5a5f68"))
	F.ell(i, mid.x - 1, mid.y - 1, 2, 2, Color("9aa3b0"))
	for k in 9:
		F.box(i, 8 + k * 6 + (frame * 3) % 6, 64 + (k + frame) % 3, 5, 2, Color("8fd0dc"))
	return i


static func _bars() -> Image:
	var i := F.blank(33, 62)
	var iron := Color("6a7280")
	F.box(i, 0, 3, 33, 4, iron)
	F.box(i, 0, 3, 33, 1, F.tone(iron, 0.4))
	F.box(i, 0, 52, 33, 4, F.tone(iron, -0.2))
	for k in 5:
		F.box(i, 2 + k * 7, 0, 3, 60, iron)
		F.box(i, 2 + k * 7, 0, 1, 60, F.tone(iron, 0.45))
	return i


static func _bricks() -> Image:
	var i := F.blank(50, 40)
	for row in 5:
		for k in 5 - row / 2:
			var x := 2 + row / 2 * 4 + k * 9 + (row % 2) * 2
			var y := 30 - row * 6
			var c := F.tone(Color("c99a63"), F.h(k, row, 901) * 0.3 - 0.15)
			F.box(i, x, y, 8, 5, c)
			F.box(i, x, y - 2, 8, 2, F.tone(c, 0.3))
			F.box(i, x, y + 4, 8, 1, F.tone(c, -0.4))
	return i


# арба: две доски-борта и огромное колесо
static func _cart() -> Image:
	var i := F.blank(84, 64)
	F.line(i, Vector2(50, 34), Vector2(82, 42), 3, F.tone(TIMBER, -0.1))
	F.plank(i, Rect2i(4, 18, 50, 7), TIMBER, true)
	F.plank(i, Rect2i(2, 26, 54, 9), F.tone(TIMBER, -0.12), true)
	for k in 6:
		F.plank(i, Rect2i(5 + k * 9, 12, 3, 16), F.tone(TIMBER, 0.12))
	for k in 5:
		F.box(i, 9 + k * 9, 6, 8, 8, F.tone(Color("c99a63"), 0.1 - 0.1 * (k % 2)))
		F.box(i, 9 + k * 9, 6, 8, 1, F.tone(Color("c99a63"), 0.5))
	var mid := Vector2(28, 40)
	for a in 100:
		var v := Vector2.from_angle(a * TAU / 100.0)
		for r in range(17, 21):
			F.px(i, int(mid.x + v.x * r), int(mid.y + v.y * r), F.tone(TIMBER, -0.3 if r > 19 else 0.1))
	for k in 10:
		F.line(i, mid, mid + Vector2.from_angle(k * TAU / 10.0) * 17.0, 1, F.tone(TIMBER, 0.2))
	F.ell(i, mid.x, mid.y, 4, 4, F.tone(TIMBER, -0.3))
	return i


static func _hay() -> Image:
	var i := F.blank(64, 54)
	F.lathe(i, 31.5, 4, F.curve([[0, 6.0], [10, 20.0], [30, 29.0], [47, 30.0]]), STRAW, 0.15)
	for k in 170:
		var y := 5 + int(F.h(k, 1, 911) * 44)
		var w := 6.0 + 23.0 * minf(1.0, y / 32.0)
		var x := 31.5 + (F.h(k, 2, 911) * 2.0 - 1.0) * w
		F.line(i, Vector2(x, y), Vector2(x + F.h(k, 3, 911) * 6 - 3, y + 4), 1, F.tone(STRAW, F.h(k, 4, 911) * 0.8 - 0.45))
	F.line(i, Vector2(50, 6), Vector2(40, 30), 2, TIMBER)
	return i


static func _sheep(frame: int) -> Image:
	var i := F.blank(44, 34)
	var wool := Color("e6dcc6")
	for x: int in [10, 15, 26, 31]:
		F.box(i, x, 24, 3, 8, Color("3a2c28"))
	F.ell(i, 20, 16, 15, 10, F.tone(wool, -0.2))
	for k in 40:
		var a := F.h(k, 1, 921) * TAU
		var r := sqrt(F.h(k, 2, 921))
		F.ell(i, 20 + cos(a) * r * 13, 14 + sin(a) * r * 8, 3, 2.6, F.tone(wool, 0.35 - r * sin(a) * 0.35 - 0.12 * (k % 2)))
	var y := 10 if frame == 0 else 17
	F.ell(i, 36, y, 5, 5, Color("4a3832"))
	F.box(i, 37, y + 1, 5, 4, Color("3a2c28"))
	F.box(i, 37, y - 2, 2, 2, Color("f3e6d2"))
	F.box(i, 30, y - 5, 4, 3, Color("3a2c28"))
	return i


# плита, под которой пусто: чуть приподнята и другого тона. 1 — открыта
static func _stash(frame: int) -> Image:
	var i := F.blank(34, 26)
	F.box(i, 1, 3, 32, 22, Color(0.06, 0.03, 0.1, 0.65))
	if frame == 1:
		F.box(i, 3, 5, 28, 18, Color("120c18"))
		F.slab(i, Rect2i(14, 1, 19, 12), Color("c4b293"), Color("6a5c48"))
		return i
	F.slab(i, Rect2i(2, 2, 29, 20), Color("cdb994"), Color("5e503e"))
	F.box(i, 13, 9, 8, 2, Color("4a3d30"))
	F.box(i, 13, 11, 8, 1, Color("efe0bd"))
	return i


# соломенное чучело стражника на колу. 0 — лицом к нам, 1 — спиной, 2 — разбито
static func _straw(frame: int) -> Image:
	var i := F.blank(40, 64)
	F.plank(i, Rect2i(18, 20, 4, 43), F.WOOD)
	F.ell(i, 19.5, 61, 9, 2.4, F.tone(F.BEAM, -0.2))
	F.ell(i, 19.5, 60, 7, 1.6, F.tone(F.WOOD, -0.1))
	if frame == 2:
		for k in 26:
			var x := 6 + int(F.h(k, 1, 881) * 27)
			F.line(i, Vector2(x, 60), Vector2(x + F.h(k, 2, 881) * 10 - 5, 54 + F.h(k, 3, 881) * 6), 1, F.tone(STRAW, F.h(k, 4, 881) * 0.5 - 0.3))
		return i
	F.plank(i, Rect2i(3, 26, 34, 3), F.WOOD, true)
	# туловище: сноп, перетянутый верёвкой, поверх старый красный халат
	F.lathe(i, 19.5, 23, F.curve([[0, 8.0], [9, 10.0], [16, 8.0], [27, 11.5]]), STRAW, 0.2)
	for k in 46:
		var x := 9 + int(F.h(k, 5, 882) * 21)
		var y := 24 + int(F.h(k, 6, 882) * 22)
		F.line(i, Vector2(x, y), Vector2(x + F.h(k, 7, 882) * 3 - 1.5, y + 4), 1, F.tone(STRAW, F.h(k, 8, 882) * 0.7 - 0.42))
	var robe := Color("a8352f")
	for y in range(24, 45):
		var half := 9 + (y - 24) / 7
		for x in range(20 - half, 20 + half):
			var gap := absi(x - 19) < 2 + (y - 24) / 5
			if frame == 1 or not gap:
				F.px(i, x, y, F.tone(robe, 0.16 - absf(x - 15) * 0.032 - (0.12 if (x + y) % 5 == 0 else 0.0)))
	F.box(i, 10, 37, 20, 2, Color("e0b85a"))
	F.box(i, 10, 39, 20, 1, F.tone(Color("e0b85a"), -0.4))
	for s: int in [0, 1]:
		# рукава из мешковины с торчащей соломой
		var x := 2 + s * 28
		F.box(i, x, 25, 9, 6, robe)
		F.box(i, x, 30, 9, 1, F.tone(robe, -0.35))
		for k in 5:
			F.box(i, (0 if s == 0 else 38), 25 + k, 3, 1, F.tone(STRAW, 0.1 * (k % 3)))
	# голова-мешок и чалма
	F.lathe(i, 19.5, 8, F.curve([[0, 5.5], [6, 7.5], [15, 5.0]]), Color("cdb083"), 0.25)
	if frame == 0:
		F.box(i, 15, 14, 3, 1, F.INK)
		F.box(i, 22, 14, 3, 1, F.INK)
		F.box(i, 16, 15, 1, 2, F.INK)
		F.box(i, 23, 15, 1, 2, F.INK)
		for k in 7:
			F.px(i, 16 + k, 19 + (k % 2), F.INK)
	F.ell(i, 19.5, 7, 9, 4.2, Color("efe2c0"))
	F.ell(i, 17.5, 5.6, 5, 2.0, Color("fff6dc"))
	for k in 4:
		F.line(i, Vector2(12 + k * 4, 4), Vector2(15 + k * 4, 10), 1, Color("c8b68c"))
	F.box(i, 17, 1, 5, 3, Color("a8352f"))
	return i


# чьи-то кости у ловушки: видно, что здесь опасно
static func _bones() -> Image:
	var i := F.blank(40, 24)
	F.ell(i, 20, 20, 17, 2.6, Color(0.1, 0.05, 0.12, 0.45))
	for k in 4:
		var x := 17 + k * 4
		F.line(i, Vector2(x, 18), Vector2(x + 2, 11), 1, F.tone(BONE, -0.12 * (k % 2)))
		F.px(i, x + 2, 10, BONE)
	F.line(i, Vector2(16, 18), Vector2(33, 18), 2, F.tone(BONE, -0.2))
	F.line(i, Vector2(28, 21), Vector2(37, 19), 2, BONE)
	F.ell(i, 9, 14, 5.6, 5, BONE)
	F.ell(i, 8, 12.6, 3.4, 2.2, F.tone(BONE, 0.5))
	F.box(i, 6, 18, 7, 3, F.tone(BONE, -0.12))
	F.box(i, 5, 14, 3, 3, F.INK)
	F.box(i, 10, 14, 3, 3, F.INK)
	F.px(i, 8, 17, F.INK)
	for k in 3:
		F.box(i, 7 + k * 2, 19, 1, 2, F.INK)
	return i


static func _shards() -> Image:
	var i := F.blank(32, 32)
	for k in 13:
		var x := 2 + int(F.h(k, 1, 884) * 25)
		var y := 3 + int(F.h(k, 2, 884) * 24)
		var c: Color = [Color("b8623a"), Color("cf8454"), Color("3f8f93")][k % 3]
		var w := 3 + int(F.h(k, 3, 884) * 4)
		for j in 3:
			F.box(i, x + j, y + j, maxi(1, w - j), 1, F.tone(c, 0.22 - j * 0.2))
		F.box(i, x, y + 3, w, 1, Color(0.1, 0.05, 0.1, 0.4))
	return i


# мешок с песком на верёвке: качается поперёк прохода
static func _swing() -> Image:
	var i := F.blank(30, 40)
	F.lathe(i, 14.5, 5, F.curve([[0, 3.5], [6, 8.0], [20, 13.0], [30, 11.5], [34, 6.0]]), Color("b98f5a"), 0.2)
	F.box(i, 11, 4, 8, 3, Color("7a4a2e"))
	F.box(i, 8, 20, 6, 6, Color("9a4038"))
	F.box(i, 8, 20, 6, 1, Color("c86a58"))
	for k in 3:
		F.px(i, 8 + k * 2, 26, Color("efe2c0"))
	return i


static func _purse() -> Image:
	var i := F.blank(20, 20)
	F.lathe(i, 9.5, 4, F.curve([[0, 3.0], [3, 4.0], [10, 8.0], [15, 6.0]]), Color("8a2f3a"), 0.4)
	F.box(i, 5, 5, 9, 2, Color("efbe75"))
	F.box(i, 8, 1, 3, 4, Color("a8485a"))
	F.ell(i, 9.5, 12, 2, 2, Color("efbe75"))
	return i


# плита-ловушка: торчит из пола, по краю тень, в ней дырки. 1 — уже вдавлена
static func _trap(frame: int) -> Image:
	var i := F.blank(32, 36)
	var stone := Color("b7aa93") if frame == 0 else Color("7f7567")
	var up := 5 if frame == 0 else 0
	F.box(i, 1, 6, 30, 29, Color(0.08, 0.04, 0.10, 0.75))
	F.box(i, 2, 34 - up, 28, up, F.tone(stone, -0.5))
	F.slab(i, Rect2i(2, 7 - up + (0 if frame == 0 else 0), 28, 27), stone, F.tone(stone, -0.45))
	for k in 4:
		var at := Vector2i(10 + (k % 2) * 12, 14 - up + (k / 2) * 12)
		F.ell(i, at.x, at.y, 2.4, 2.0, F.INK)
		F.box(i, at.x - 1, at.y + 2, 3, 1, F.tone(stone, 0.35))
	if frame == 0:
		F.box(i, 3, 7 - up, 26, 1, F.tone(stone, 0.55))
		F.box(i, 14, 18 - up, 4, 4, Color("a8352f"))
		F.box(i, 15, 19 - up, 2, 2, Color("e0584a"))
	return i


# дырки для дротиков в стене: каменная плита с тремя чёрными глазками
static func _holes() -> Image:
	var i := F.blank(32, 16)
	F.slab(i, Rect2i(1, 1, 30, 14), Color("8f8474"), Color("4a4038"))
	for k in 3:
		F.ell(i, 7 + k * 9, 8, 2.6, 2.6, F.INK)
		F.px(i, 6 + k * 9, 6, Color("c9bfae"))
		F.box(i, 6 + k * 9, 11, 2, 3, Color("6a2a24"))
	return i
