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
		"cell_door": return F.rim(_cell_door(frame))
		"cell_wall": return F.rim(_cell_wall())
		"bricks": return F.rim(_bricks())
		"cart": return F.rim(_cart())
		"hay": return F.rim(_hay())
		"sheep": return F.rim(_sheep(frame))
		"stash": return _stash(frame)
		"bale": return F.rim(_bale(frame))
		"arch2", "arch3": return F.rim(_arch(int(name.right(1)), frame))
		"laundry2", "laundry3": return F.rim(_laundry(int(name.right(1)), frame))
		"burrow": return _burrow()
		"bales": return F.rim(_bales(frame))
		"camel_load": return F.rim(_camel_load(frame))
		"tent": return F.rim(_tent(frame))
		"news_board": return F.rim(_news_board(frame))
		"farfor", "ivory", "chai", "spice", "gilam", "karakul", "firuza", "yantar", "sobol", "ladan", "pearl", "mini", \
		"star_vase", "star_ruby", "star_rug", "star_dagger", "star_fur", "star_pearl", "hot_brick": return F.rim(_ware(name))
	return preload("res://wonders.gd").make(name, frame)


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


# дверь камеры: та же решётка в раме с замком. 1 — распахнута внутрь, видна ребром
static func _cell_door(frame: int) -> Image:
	var i := F.blank(33, 66)
	var iron := Color("8a7452")
	F.box(i, 0, 4, 2, 60, F.tone(iron, -0.2))
	F.box(i, 31, 4, 2, 60, F.tone(iron, -0.3))
	F.box(i, 0, 3, 33, 3, iron)
	F.box(i, 0, 3, 33, 1, F.tone(iron, 0.45))
	if frame == 1:
		for y: int in [8, 34, 56]:
			F.box(i, 2, y - 2, 6, 4, iron)
		for k in 2:
			F.box(i, 3 + k * 3, 4 - k * 2, 2, 56, F.tone(iron, 0.2 - 0.3 * k))
		return i
	for y: int in [12, 32, 55]:
		F.box(i, 2, y, 29, 3, iron)
		F.box(i, 2, y, 29, 1, F.tone(iron, 0.4))
	for k in 4:
		F.box(i, 5 + k * 7, 6, 3, 57, iron)
		F.box(i, 5 + k * 7, 6, 1, 57, F.tone(iron, 0.45))
	F.slab(i, Rect2i(19, 28, 11, 12), Color("d9a94a"), Color("6a4a20"))
	F.ell(i, 24, 33, 1.6, 1.6, F.INK)
	F.box(i, 24, 33, 1, 4, F.INK)
	return i


# глухая стенка между камерами, уходит от решётки к дальней стене
static func _cell_wall() -> Image:
	var i := F.blank(18, 150)
	var clay := Color("b08a62")
	F.box(i, 1, 0, 16, 118, F.tone(clay, 0.12))
	for y in range(0, 118, 7):
		F.box(i, 1, y, 16, 1, F.tone(clay, -0.18))
		F.box(i, 5 + (y / 7 % 2) * 6, y, 1, 7, F.tone(clay, -0.18))
	F.box(i, 1, 0, 2, 118, F.tone(clay, 0.32))
	F.box(i, 1, 117, 16, 2, F.tone(clay, 0.4))
	for y in range(119, 149):
		for x in range(1, 17):
			var row := (y - 119) / 6
			var joint := (y - 119) % 6 == 5 or (x + row * 5) % 9 == 0
			F.px(i, x, y, F.tone(clay, -0.5 if joint else -0.12 - x * 0.012))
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


# ---------- караван-сарай ----------

# тюк: полотно цвета каравана, перевязанное верёвкой. frame % 6 — чей караван, +6 — внутри сидит вор: видны глаза
static func _bale(frame: int) -> Image:
	var i := F.blank(40, 34)
	var cloth: Color = preload("res://caravan.gd").cloth(frame % 6)
	_pack(i, Rect2i(2, 3, 36, 29), cloth, 7)
	if frame >= 6:
		F.box(i, 12, 9, 17, 6, Color("120c18"))
		F.box(i, 15, 11, 3, 3, Color("fff4dc"))
		F.box(i, 23, 11, 3, 3, Color("fff4dc"))
		F.box(i, 16, 12, 2, 2, Color("1a1420"))
		F.box(i, 24, 12, 2, 2, Color("1a1420"))
	return i


static func _pack(i: Image, r: Rect2i, cloth: Color, seed: int) -> void:
	var c := Vector2(r.get_center())
	for y in range(r.position.y, r.end.y):
		var ty := absf((y - c.y) / (r.size.y * 0.5))
		var w := int(r.size.x * 0.5 * (1.0 - pow(ty, 5.0) * 0.28))
		for x in range(int(c.x) - w, int(c.x) + w):
			var k := 0.28 - (y - r.position.y) / float(r.size.y) * 0.62 + 0.09 * sin(x * 0.7 + y * 0.35) + (F.h(x / 2, y / 2, seed) - 0.5) * 0.12
			F.px(i, x, y, F.tone(cloth, k))
	var band := F.tone(cloth, 0.55)
	for x in range(r.position.x + 3, r.end.x - 3):
		if x % 4 < 2:
			F.px(i, x, r.position.y + r.size.y * 2 / 3, band)
			F.px(i, x + 1, r.position.y + r.size.y * 2 / 3 + 1, band)
	for x: int in [r.position.x + r.size.x / 4, r.position.x + r.size.x * 3 / 4 - 1]:
		F.box(i, x, r.position.y, 2, r.size.y, ROPE)
		F.box(i, x + 1, r.position.y, 1, r.size.y, F.tone(ROPE, -0.35))
	F.box(i, r.position.x + 1, int(c.y) - 1, r.size.x - 2, 2, ROPE)
	F.box(i, r.position.x + 1, int(c.y), r.size.x - 2, 1, F.tone(ROPE, -0.35))


# гора тюков: за ней не видно
static func _bales(frame: int) -> Image:
	var i := F.blank(76, 66)
	var cloth: Color = preload("res://caravan.gd").cloth(frame % 6)
	F.ell(i, 37, 62, 36, 4, Color(0.05, 0.02, 0.1, 0.3))
	_pack(i, Rect2i(20, 2, 36, 28), F.tone(cloth, 0.12), 3)
	_pack(i, Rect2i(2, 28, 36, 35), cloth, 4)
	_pack(i, Rect2i(38, 27, 36, 36), F.tone(Color("c9a878"), -0.05), 5)
	return i


static func _camel_load(frame: int) -> Image:
	var i := F.blank(50, 52)
	i.blit_rect(Things._camel(0), Rect2i(0, 0, 50, 46), Vector2i(0, 6))
	var cloth: Color = preload("res://caravan.gd").cloth(frame % 6)
	_pack(i, Rect2i(9, 1, 22, 13), F.tone(cloth, 0.1), 8)
	_pack(i, Rect2i(6, 13, 26, 19), cloth, 9)
	return i


# шатёр купца
static func _tent(frame: int) -> Image:
	var i := F.blank(116, 84)
	var cloth: Color = preload("res://caravan.gd").cloth(frame % 6)
	F.box(i, 12, 34, 92, 46, F.tone(cloth, -0.62))
	for x: int in [11, 102]:
		F.plank(i, Rect2i(x, 30, 4, 52), TIMBER)
	for y in range(3, 40):
		var t := (y - 3) / 37.0
		var w := int(4 + 52.0 * pow(t, 0.72))
		for x in range(58 - w, 58 + w):
			var gore := int((x - 58.0) / maxf(1.0, w) * 5.0 + 20.0)
			var hue := cloth if gore % 2 == 0 else F.tone(Color("efe0bd"), 0.05)
			F.px(i, x, y, F.tone(hue, 0.18 - absf(x - 50.0) * 0.008 - t * 0.12))
	for k in 13:
		var x := 6 + k * 8
		F.ell(i, x + 4, 40, 4, 4.4, cloth if k % 2 == 0 else Color("e8d6ae"))
		F.px(i, x + 4, 45, Color("f0c24a"))
	F.box(i, 57, 0, 2, 5, Color("f0c24a"))
	for s: int in [-1, 1]:
		for y in range(42, 81):
			var w := 17 - int(10.0 * sin((y - 42) / 39.0 * PI * 0.9))
			for x in w:
				F.px(i, 58 + s * (43 - x) - (1 if s < 0 else 0), y, F.tone(cloth, 0.1 - x * 0.03 - 0.12 * float(x % 5 == 0)))
	return i


static func _news_board(frame: int) -> Image:
	var i := F.blank(44, 46)
	for x: int in [6, 34]:
		F.plank(i, Rect2i(x, 8, 4, 36), TIMBER)
	F.plank(i, Rect2i(2, 6, 40, 26), F.tone(TIMBER, -0.1), true)
	F.box(i, 7, 9, 30, 20, Color("ead9b0"))
	F.box(i, 7, 27, 30, 2, F.tone(Color("ead9b0"), -0.25))
	var cloth: Color = preload("res://caravan.gd").cloth(frame % 6)
	for k in 4:
		F.box(i, 19, 12 + k * 4, 14 - (k * 5) % 7, 1, Color("4a3a30"))
	F.ell(i, 13, 16, 4, 4, cloth)
	F.box(i, 11, 21, 5, 1, cloth)
	F.box(i, 0, 3, 44, 4, F.tone(TIMBER, 0.15))
	return i


static func _ware(name: String) -> Image:
	match name:
		"farfor", "star_vase":
			var big := name == "star_vase"
			var i := F.blank(26, 34) if big else F.blank(20, 22)
			var white := Color("f2f4f2")
			var cx := 12.5 if big else 9.5
			var prof := [[0, 4.0], [4, 3.2], [8, 5.0], [15, 10.0], [23, 8.0], [30, 5.0], [32, 6.0]] if big else [[0, 3.0], [3, 2.6], [8, 7.6], [14, 6.6], [19, 4.0]]
			F.lathe(i, cx, 1, F.curve(prof), white, 0.35)
			var blue := Color("2f5fb0")
			if big:
				for a in 9:
					F.ell(i, 12.5 + cos(a * 0.7) * 5.0, 16 + sin(a * 0.7) * 4.0, 1.4, 1.2, blue)
				F.line(i, Vector2(7, 20), Vector2(18, 12), 1, blue)
				F.box(i, 5, 24, 15, 1, blue)
				F.box(i, 9, 3, 7, 1, Color("e0b040"))
				F.box(i, 8, 32, 9, 1, Color("e0b040"))
			else:
				F.ell(i, 9.5, 10, 3, 2.4, blue)
				F.box(i, 3, 14, 13, 1, blue)
			return i
		"chai":
			var i := F.blank(24, 18)
			for k in 3:
				F.box(i, 2 + k, 11 - k * 5, 20 - k * 2, 6, F.tone(Color("6a4a30"), 0.1 * k))
				F.box(i, 2 + k, 11 - k * 5, 20 - k * 2, 1, F.tone(Color("6a4a30"), 0.35))
				F.box(i, 9, 11 - k * 5, 5, 6, Color("c8443a"))
			return i
		"ivory":
			var i := F.blank(30, 18)
			for k in 3:
				for t in 27:
					var y := 3 + k * 4 + int(6.0 * sin(t / 27.0 * PI * 0.8))
					F.box(i, 1 + t, y, 1, maxi(1, 4 - t / 9), F.tone(Color("f0e6cc"), 0.15 - k * 0.12 - t * 0.008))
			return i
		"spice", "ladan", "yantar", "firuza", "pearl":
			var i := F.blank(26, 22)
			var hue: Color = {"spice": Color("e07a28"), "ladan": Color("d8b878"), "yantar": Color("f0a030"), "firuza": Color("3fc0b8"), "pearl": Color("f2eee6")}[name]
			F.lathe(i, 12.5, 9, F.curve([[0, 11.0], [4, 10.6], [11, 6.0]]), Color("8a5a34") if name != "pearl" else Color("7a3048"), 0.2)
			for k in 26:
				var a := F.h(k, 1, 951) * TAU
				var r := sqrt(F.h(k, 2, 951))
				var at := Vector2(12.5 + cos(a) * r * 9.0, 8.0 + sin(a) * r * 3.4 - (1.0 - r) * 4.0)
				if name == "spice":
					F.ell(i, at.x, at.y, 2.4, 1.8, F.tone(hue, F.h(k, 3, 951) * 0.5 - 0.25))
				else:
					F.ell(i, at.x, at.y, 2.0, 1.8, F.tone(hue, F.h(k, 3, 951) * 0.4 - 0.3))
					F.px(i, int(at.x) - 1, int(at.y) - 1, F.tone(hue, 0.7))
			return i
		"gilam", "star_rug":
			var star := name == "star_rug"
			var i := F.blank(38, 24)
			var hue := Color("a52a2e") if not star else Color("23407e")
			for k in 2 + int(star):
				var y := 14 - k * 6
				F.box(i, 3 + k * 2, y, 32 - k * 4, 8, F.tone(hue, -0.1 * k))
				F.box(i, 3 + k * 2, y, 32 - k * 4, 2, F.tone(hue, 0.35))
				for x in range(6 + k * 2, 32 - k * 2, 5):
					F.box(i, x, y + 3, 3, 2, Color("e8b84a"))
				F.ell(i, 4 + k * 2, y + 4, 3, 4, F.tone(hue, -0.35))
				F.ell(i, 4 + k * 2, y + 4, 1.4, 2, Color("e8b84a"))
			return i
		"karakul", "sobol", "star_fur":
			var i := F.blank(30, 22)
			var hue: Color = {"karakul": Color("4a444a"), "sobol": Color("6e4426"), "star_fur": Color("f4f0ea")}[name]
			for k in 70:
				var a := F.h(k, 1, 961) * TAU
				var r := sqrt(F.h(k, 2, 961))
				F.ell(i, 14.5 + cos(a) * r * 11.5, 11 + sin(a) * r * 7.5, 2.4, 2.0, F.tone(hue, 0.45 - (sin(a) * r + 0.6) * 0.4 + (0.2 if k % 3 == 0 else 0.0)))
			if name == "star_fur":
				for k in 6:
					F.box(i, 6 + k * 4, 8 + (k * 5) % 9, 1, 3, Color("1a1420"))
			return i
		"mini":
			var i := F.blank(24, 20)
			F.slab(i, Rect2i(1, 1, 22, 18), Color("7a2c34"), Color("5a1c24"))
			F.box(i, 4, 3, 16, 13, Color("ecd9ac"))
			F.box(i, 6, 5, 12, 6, Color("4a9aa8"))
			F.ell(i, 12, 11, 2, 3, Color("d8433a"))
			F.box(i, 6, 13, 12, 1, Color("d8a030"))
			return i
		"hot_brick":
			var i := F.blank(26, 18)
			F.slab(i, Rect2i(2, 4, 22, 12), Color("e8762a"), Color("9a3c1c"))
			F.box(i, 5, 6, 16, 5, Color("ffb040"))
			F.box(i, 8, 7, 9, 3, Color("ffeca8"))
			F.line(i, Vector2(4, 13), Vector2(9, 11), 1, Color("ffd070"))
			F.line(i, Vector2(17, 11), Vector2(22, 14), 1, Color("ffd070"))
			F.box(i, 2, 4, 4, 2, Color("5a2c20"))
			F.box(i, 20, 13, 4, 2, Color("5a2c20"))
			return i
		"star_ruby", "star_pearl":
			var i := F.blank(26, 24)
			var hue := Color("e0283c") if name == "star_ruby" else Color("f6f0fa")
			F.ell(i, 12.5, 19, 11, 4, Color("5a2c6a"))
			F.ell(i, 12.5, 18, 9, 3, Color("7e4490"))
			F.ell(i, 12.5, 10, 7, 7.4, F.tone(hue, -0.25))
			F.ell(i, 11.5, 9, 5.4, 5.6, hue)
			F.ell(i, 9.5, 6.5, 2, 1.6, Color.WHITE)
			if name == "star_ruby":
				F.line(i, Vector2(7, 11), Vector2(12, 16), 1, F.tone(hue, 0.4))
				F.line(i, Vector2(18, 11), Vector2(12, 16), 1, F.tone(hue, -0.4))
			return i
		"star_dagger":
			var i := F.blank(34, 16)
			for x in 20:
				F.box(i, 13 + x, 6 + int(3.0 * sin(x / 20.0 * PI * 0.7)), 1, maxi(1, 4 - x / 6), F.tone(Color("c8d4dc"), 0.3 - x * 0.02))
			F.box(i, 11, 2, 3, 11, Color("f0c24a"))
			F.box(i, 2, 5, 9, 4, Color("3fb0a8"))
			F.box(i, 2, 5, 9, 1, Color("90e4dc"))
			F.ell(i, 2, 7, 2, 3, Color("e0283c"))
			return i
	return F.blank(8, 8)


# ---------- улочки ----------

# арка между домами: проход внизу, комната над ним. w — ширина улочки в клетках, пяты стоят на стенах
static func _arch(w: int, frame: int) -> Image:
	var wide := w * 32 + 20
	var i := F.blank(wide, 100)
	var wall: Color = [Color("d2a070"), Color("c48a5c"), Color("dcb282"), Color("b97f58")][frame % 4]
	var tile: Color = [Color("177c80"), Color("24569a"), Color("a33d3a"), Color("614282")][frame % 4]
	var cx := wide / 2
	var half := w * 16 - 2
	for y in range(14, 99):
		for x in range(1, wide - 1):
			var dx := absf(x + 0.5 - cx)
			# стрельчатый проём
			var top := 52.0 + pow(dx / half, 1.7) * 26.0
			if dx < half and y > top:
				continue
			var k := 0.12 - (y - 14) * 0.004 + (F.h(x / 3, y / 3, 971) - 0.5) * 0.12
			if y % 6 == 0 or (x + (y / 6 % 2) * 5) % 11 == 0:
				k -= 0.12
			if dx < half + 4 and y > top - 5:
				F.px(i, x, y, F.tone(tile, 0.25 if (x + y) % 5 else 0.7))
			elif dx < half and y > top - 9:
				F.px(i, x, y, F.tone(wall, -0.35))
			else:
				F.px(i, x, y, F.tone(wall, k))
	# свод в тени
	for y in range(52, 80):
		for x in range(cx - half, cx + half):
			var top := 52.0 + pow(absf(x + 0.5 - cx) / half, 1.7) * 26.0
			if y > top and y < top + 7:
				F.px(i, x, y, Color(0.09, 0.05, 0.12, 0.75))
	# окна с резными ставнями
	for k in w:
		var x := cx - (w - 1) * 14 + k * 28
		F.box(i, x - 8, 22, 16, 20, F.tone(wall, -0.45))
		F.box(i, x - 6, 24, 12, 17, Color("241826"))
		F.box(i, x - 6, 24, 5, 17, F.tone(TIMBER, 0.05))
		F.box(i, x + 1, 24, 5, 17, F.tone(TIMBER, -0.12))
		for v in [27, 32, 37]:
			F.box(i, x - 5, v, 3, 2, F.tone(TIMBER, -0.5))
			F.box(i, x + 2, v, 3, 2, F.tone(TIMBER, -0.55))
		F.box(i, x - 9, 42, 18, 2, F.tone(wall, 0.35))
	# карниз с изразцами и зубцы
	F.box(i, 0, 10, wide, 5, F.tone(wall, 0.3))
	for x in range(2, wide - 3, 6):
		F.box(i, x, 11, 4, 3, tile if (x / 6) % 2 else Color("efbe75"))
	for x in range(1, wide - 8, 10):
		F.box(i, x, 4, 7, 7, F.tone(wall, 0.15))
		F.box(i, x, 4, 7, 1, F.tone(wall, 0.5))
	F.plank(i, Rect2i(0, 46, wide, 3), F.tone(TIMBER, -0.2), true)
	return i


static func _laundry(w: int, frame: int) -> Image:
	var wide := w * 32 + 6
	var i := F.blank(wide, 40)
	var hue := [Color("d8584a"), Color("f0e6d0"), Color("3f8f98"), Color("e4b04a"), Color("7a5aa0"), Color("eef0ec")]
	for x in wide:
		F.px(i, x, 3 + int(5.0 * sin(x / float(wide) * PI)), ROPE)
	var x := 7
	var k := 0
	while x < wide - 16:
		var y := 4 + int(5.0 * sin(x / float(wide) * PI))
		var ww := 10 + (k * 5) % 7
		var hh := 16 + (k * 7) % 11
		var c: Color = hue[(k * 2 + w) % hue.size()]
		for dy in hh:
			var sway := int(round(sin(dy * 0.25 + frame * 1.6 + k) * dy * 0.06))
			for dx in ww:
				var t := 0.1 - dx * 0.02 - (0.18 if (dx + dy / 9) % 5 == 0 else 0.0)
				if k % 2 == 0 and dy % 7 in [3, 4]:
					F.px(i, x + dx + sway, y + dy, F.tone(hue[(k + 3) % hue.size()], t))
				else:
					F.px(i, x + dx + sway, y + dy, F.tone(c, t))
		F.box(i, x + 1, y - 1, 2, 3, TIMBER)
		F.box(i, x + ww - 3, y - 1, 2, 3, TIMBER)
		x += ww + 4 + (k * 3) % 5
		k += 1
	return i


# лаз: выбитые кирпичи и темнота
static func _burrow() -> Image:
	var i := F.blank(34, 26)
	F.ell(i, 16.5, 15, 16, 10, Color(0.1, 0.05, 0.12, 0.35))
	F.ell(i, 16.5, 14, 13, 8.5, F.tone(STONE, -0.45))
	F.ell(i, 16.5, 15, 11, 7, Color("0d0812"))
	for k in 11:
		var a := k / 11.0 * TAU + 0.2
		var at := Vector2(16.5 + cos(a) * 13.5, 14 + sin(a) * 9.0)
		F.box(i, int(at.x) - 3, int(at.y) - 2, 6, 4, F.tone(Color("b9835a"), 0.25 - 0.4 * F.h(k, 1, 981)))
		F.box(i, int(at.x) - 3, int(at.y) + 1, 6, 1, Color("5a3a30"))
	for k in 5:
		F.box(i, 3 + int(F.h(k, 2, 981) * 27), 21 + int(F.h(k, 3, 981) * 4), 3, 2, Color("a5704a"))
	return i
