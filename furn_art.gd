extends RefCounted
# Картинки новой мебели логова (furnish.gd): точка 1.5, свет слева сверху, 32 точки на клетку. Плюс ковры на несколько клеток,
# ковровый пол, который сам срастается в один большой ковёр, и круглые кирпичные арки между комнатами (rooms.gd).
const F := preload("res://fine.gd")
const RED := Color("a8283c")
const BLUE := Color("1f6f78")
const SKY := Color("3f9fb0")
const IVORY := Color("f4e6c0")
const GREEN := Color("3f7f4c")
const COPPER := Color("c87840")
const IRON := Color("5f6878")
const CLAY := Color("c9925f")
const BRICK := [Color("a5613c"), Color("8c4e33"), Color("b8744a"), Color("7a422c")]

static var _tex := {}


static func thing(kind: String) -> Image:
	match kind:
		"kurpacha": return _kurpacha([RED, F.GOLD, BLUE, IVORY])
		"kurpacha_blue": return _kurpacha([Color("28527a"), IVORY, Color("5aa7a0"), F.GOLD])
		"table_low": return _table_low()
		"table_long": return _table_long()
		"stool": return _stool()
		"chess": return _chess()
		"beshik": return _beshik()
		"cupboard": return _cupboard()
		"chest_blue": return _chest(BLUE, F.GOLD)
		"chest_iron": return _chest(Color("4a505e"), Color("aeb8c6"))
		"wide_chest_blue": return _chest_wide(BLUE, F.GOLD)
		"wide_chest_iron": return _chest_wide(Color("4a505e"), Color("aeb8c6"))
		"wide_sunduk": return _chest_wide(Color("8a4f2c"), COPPER)
		"workbench": return _workbench()
		"lotok": return load("res://smelt.gd").trestle()
		"tub": return _tub()
		"yaxchal": return _icehouse()
		"sushila": return _drier()
		"sandal": return _sandal()
		"kigiz": return _felt()
		"shelf_tools": return _shelf_tools()
		"mirror": return _mirror()
		"gifts": return _gifts()
		"kovyor": return carpet("rug_medal", Vector2i(148, 88)).get_image()
		"books": return _books()
		"dishes": return _dishes()
		"screen": return _screen()
		"vase_blue": return _vase()
		"hum": return _hum()
		"lemon": return _lemon()
		"dutar": return _dutar()
		"samovar": return _samovar()
		"cage": return _cage()
		"fountain": return _fountain()
		"brass": return _brass()
		"brazier": return _brazier()
		"candles": return _candles()
		"suz_red": return _suzani(IVORY, RED, GREEN)
		"suz_blue": return _suzani(Color("1d3f5c"), F.GOLD, SKY)
		"plates": return _plates()
		"shield": return _shield()
		"mask": return _mask()
		"wall_lamp": return _wall_lamp()
	return null


static func _legs(i: Image, xs: Array, y: int, n: int) -> void:
	for x in xs:
		F.box(i, x, y, 3, n, F.tone(F.WOOD, -0.26))
		F.box(i, x, y, 1, n, F.tone(F.WOOD, 0.06))


static func _top(i: Image, x: int, y: int, w: int, n: int, c := F.WOOD) -> void:
	F.box(i, x, y, w, n, F.tone(c, 0.12))
	F.box(i, x, y, w, 1, F.tone(c, 0.4))
	F.box(i, x, y + n - 1, w, 1, F.tone(c, -0.2))


# стопка стёганых одеял
static func _kurpacha(c: Array) -> Image:
	var i := F.blank(40, 22)
	for k in 3:
		var y := 14 - k * 5
		var tone: Color = c[k % 3]
		F.box(i, 2, y, 36, 6, F.tone(tone, 0.02))
		F.box(i, 2, y, 36, 1, F.tone(tone, 0.3))
		F.box(i, 2, y + 5, 36, 1, F.tone(tone, -0.3))
		for x in range(5, 36, 6):
			F.box(i, x, y + 1, 2, 4, F.tone(c[(k + 1) % 4], -0.04))
	F.ell(i, 10, 4, 7, 3.4, F.tone(c[3], -0.06))
	F.ell(i, 9, 3.4, 5, 2.0, F.tone(c[3], 0.16))
	return i


static func _table_low() -> Image:
	var i := F.blank(42, 28)
	_legs(i, [5, 34], 18, 9)
	F.ell(i, 21, 15, 19, 7.4, F.tone(F.WOOD, -0.22))
	F.ell(i, 21, 13.4, 19, 7.0, F.tone(F.WOOD, 0.14))
	F.ell(i, 21, 13.4, 14, 4.8, F.tone(F.WOOD, -0.04))
	F.ell(i, 21, 13.4, 12.6, 4.0, F.tone(F.WOOD, 0.14))
	F.ell(i, 20, 8, 5, 4.4, BLUE)                     # чайник
	F.box(i, 18, 3, 4, 2, F.GOLD)
	F.line(i, Vector2(24, 8), Vector2(28, 5), 1, SKY)
	F.px(i, 18, 6, Color.WHITE)
	for x in [10, 31]:                                 # пиалы
		F.ell(i, x, 12.4, 3, 2.2, IVORY)
		F.ell(i, x, 11.8, 2, 1.0, Color("a86a2c"))
	F.ell(i, 21, 16, 4, 1.8, F.tone(COPPER, 0.1))      # сладости
	for k in 4:
		F.px(i, 18 + k * 2, 15, [Color("f4e6c0"), Color("e8a03c"), RED][k % 3])
	return i


static func _table_long() -> Image:
	var i := F.blank(44, 32)
	_legs(i, [4, 37], 16, 15)
	F.box(i, 7, 17, 30, 5, F.tone(F.WOOD, -0.18))
	for x in range(9, 36, 5):
		F.ell(i, x, 19.4, 1.8, 1.8, F.GOLD)
	_top(i, 1, 9, 42, 8)
	F.box(i, 15, 8, 14, 10, RED)                       # дорожка
	F.box(i, 15, 17, 14, 1, F.GOLD)
	F.box(i, 17, 9, 10, 1, F.GOLD)
	F.box(i, 19, 3, 6, 7, F.tone(COPPER, 0.08))        # кувшин
	F.box(i, 20, 1, 4, 2, F.GOLD)
	F.box(i, 19, 3, 1, 6, F.tone(COPPER, 0.5))
	F.ell(i, 8, 10, 5, 2.4, IVORY)                     # фрукты
	for k in 4:
		F.ell(i, 5 + k * 2, 8 - (k % 2) * 2, 1.7, 1.7, [Color("d8423c"), Color("e8a03c"), Color("8ab048")][k % 3])
	F.box(i, 32, 6, 7, 4, IVORY)                       # свиток
	F.box(i, 33, 7, 5, 1, Color("8a5a4a"))
	return i


static func _stool() -> Image:
	var i := F.blank(24, 24)
	_legs(i, [4, 17], 11, 12)
	F.box(i, 6, 16, 12, 2, F.tone(F.WOOD, -0.1))
	F.ell(i, 12, 9, 11, 4.6, F.tone(F.WOOD, -0.2))
	F.ell(i, 12, 7, 11, 4.6, RED)
	F.ell(i, 12, 7, 8, 3.0, F.GOLD)
	F.ell(i, 12, 7, 6.6, 2.2, RED)
	F.ell(i, 12, 7, 2, 1.0, IVORY)
	return i


static func _chess() -> Image:
	var i := F.blank(34, 32)
	_legs(i, [4, 27], 19, 12)
	_top(i, 1, 8, 32, 12)
	for y in 4:
		for x in 8:
			F.box(i, 5 + x * 3, 9 + y * 2, 3, 2, IVORY if (x + y) % 2 else Color("5a3324"))
	for q in [[7, 5, IVORY], [13, 7, IVORY], [22, 5, Color("3a2430")], [27, 8, Color("3a2430")], [18, 4, RED]]:
		F.box(i, q[0], q[1], 3, 5, q[2])
		F.box(i, q[0], q[1] - 2, 2, 2, F.tone(q[2], 0.2))
	return i


# колыбель на дугах с расписной перекладиной
static func _beshik() -> Image:
	var i := F.blank(42, 40)
	for k in 36:
		var y := 37 - int(3.4 * pow(absf(k - 17.5) / 17.5, 2.0))
		F.box(i, 3 + k, y, 1, 2, F.tone(F.WOOD, -0.1))
	for x in [6, 33]:
		F.box(i, x, 6, 3, 30, F.tone(RED, -0.05))
		F.box(i, x, 6, 1, 30, F.tone(RED, 0.3))
		for y in range(9, 34, 6):
			F.box(i, x, y, 3, 2, F.GOLD)
	F.box(i, 5, 6, 32, 3, F.tone(RED, 0.05))
	F.box(i, 5, 6, 32, 1, F.GOLD)
	F.box(i, 8, 20, 26, 11, F.tone(F.WOOD, 0.05))
	F.box(i, 8, 26, 26, 1, F.tone(F.WOOD, -0.3))
	for x in range(10, 33, 6):
		F.ell(i, x + 1, 28.6, 1.6, 1.4, SKY)
	F.box(i, 8, 16, 26, 5, IVORY)
	F.box(i, 14, 9, 20, 11, F.tone(BLUE, 0.08))        # полог
	for x in range(15, 34, 4):
		F.box(i, x, 9, 1, 11, F.tone(BLUE, -0.24))
	F.box(i, 14, 19, 20, 1, F.GOLD)
	return i


static func _cupboard() -> Image:
	var i := F.blank(42, 62)
	F.box(i, 2, 4, 38, 55, F.tone(F.WOOD, -0.12))
	_top(i, 0, 1, 42, 5)
	for s in 2:
		var x := 4 + s * 18
		F.box(i, x, 8, 16, 34, F.tone(F.WOOD, 0.06))
		F.box(i, x, 8, 1, 34, F.tone(F.WOOD, 0.34))
		F.box(i, x + 15, 8, 1, 34, F.tone(F.WOOD, -0.4))
		F.box(i, x + 3, 12, 10, 26, BLUE)
		for k in 3:                                      # ромбы ислими
			var y := 16 + k * 9
			for d in 5:
				F.box(i, x + 8 - d, y - 4 + d, d * 2 + 1 if d < 5 else 1, 1, F.GOLD if d == 4 else SKY)
				F.box(i, x + 8 - d, y + 4 - d, d * 2 + 1, 1, F.GOLD if d == 4 else SKY)
			F.px(i, x + 8, y, IVORY)
	F.box(i, 19, 24, 1, 5, F.GOLD)
	F.box(i, 22, 24, 1, 5, F.GOLD)
	F.box(i, 4, 45, 34, 10, F.tone(F.WOOD, -0.02))
	F.box(i, 20, 45, 1, 10, F.tone(F.WOOD, -0.4))
	for x in [11, 29]:
		F.ell(i, x, 50, 1.8, 1.8, F.GOLD)
	F.box(i, 3, 58, 5, 4, F.BEAM)
	F.box(i, 34, 58, 5, 4, F.BEAM)
	return i


static func _chest(c: Color, band: Color) -> Image:
	var i := F.blank(38, 30)
	F.ell(i, 19, 11, 17, 9, F.tone(c, 0.14))
	F.box(i, 2, 11, 34, 17, F.tone(c, -0.04))
	F.box(i, 2, 14, 34, 1, F.INK)
	F.box(i, 2, 13, 34, 1, F.tone(band, 0.1))
	F.box(i, 2, 27, 34, 1, F.tone(band, -0.2))
	for x in [5, 30]:
		F.box(i, x, 4, 3, 24, band)
		F.box(i, x, 4, 1, 24, F.tone(band, 0.35))
	for x in [12, 26]:
		F.ell(i, x, 21, 3.4, 3.4, F.tone(band, -0.1))
		F.ell(i, x, 21, 1.8, 1.8, c)
	F.box(i, 16, 11, 7, 9, F.tone(band, 0.18))
	F.box(i, 18, 14, 3, 4, F.INK)
	return i


# доска с инструментом на стене: пила, молоток, клещи, угольник
static func _shelf_tools() -> Image:
	var i := F.blank(44, 28)
	F.box(i, 1, 2, 42, 24, F.tone(F.WOOD, -0.22))
	F.box(i, 1, 2, 42, 1, F.tone(F.WOOD, 0.3))
	for y in [9, 17]:
		F.box(i, 1, y, 42, 1, F.tone(F.WOOD, -0.4))
	F.box(i, 4, 6, 4, 4, Color("8a4f2c"))              # пила
	for k in 14:
		F.box(i, 8 + k, 6 + k / 5, 1, 6 - k / 4, Color("cfd9e6"))
	F.box(i, 27, 5, 9, 4, IRON)                        # молоток
	F.box(i, 27, 5, 9, 1, F.tone(IRON, 0.4))
	F.box(i, 30, 9, 2, 12, Color("b9793f"))
	F.line(i, Vector2(6, 15), Vector2(12, 23), 2, IRON)      # клещи
	F.line(i, Vector2(12, 15), Vector2(6, 23), 2, F.tone(IRON, 0.25))
	F.box(i, 17, 15, 2, 9, Color("e0a848"))            # угольник
	F.box(i, 17, 22, 8, 2, Color("e0a848"))
	F.ell(i, 38, 17, 3, 3, COPPER)
	F.ell(i, 38, 17, 1.4, 1.4, F.tone(F.WOOD, -0.3))
	return i


static func _mirror() -> Image:
	var i := F.blank(44, 72)
	F.box(i, 1, 2, 42, 68, Color("5a3418"))
	F.box(i, 3, 5, 38, 62, Color("8a5a2e"))
	for y in range(8, 64, 8):
		F.box(i, 4, y, 2, 3, F.GOLD)
		F.box(i, 38, y, 2, 3, F.GOLD)
	F.box(i, 8, 9, 28, 54, Color("2f4c60"))
	F.box(i, 8, 9, 28, 20, Color("3d6076"))
	F.line(i, Vector2(12, 34), Vector2(30, 13), 3, Color("8fb8cc"))
	F.line(i, Vector2(12, 44), Vector2(33, 20), 1, Color("8fb8cc"))
	return i


static func _gifts() -> Image:
	var i := F.blank(52, 52)
	F.box(i, 0, 0, 52, 52, Color("3a2016"))
	for y in 2:
		F.box(i, 3, 3 + y * 24, 46, 21, Color("5a3420"))
		F.box(i, 1, 22 + y * 24, 50, 3, Color("a8703a"))
	F.box(i, 8, 12, 10, 10, BLUE)
	F.box(i, 10, 14, 6, 6, IVORY)
	F.ell(i, 34, 16, 6, 6, RED)
	F.ell(i, 14, 40, 5, 6, F.GOLD)
	F.box(i, 30, 37, 12, 9, SKY)
	return i


# верстак: толстая доска, тиски, рубанок, пила на боку и стружка
static func _workbench() -> Image:
	var i := F.blank(46, 36)
	_legs(i, [4, 39], 18, 17)
	F.box(i, 6, 27, 34, 3, F.tone(F.WOOD, -0.2))
	for k in 3:                                        # доски на нижней полке
		F.box(i, 10 + k, 24 - k * 2, 26 - k * 2, 2, F.tone(Color("c08a54"), 0.1 * k))
	F.box(i, 1, 12, 44, 7, F.tone(F.WOOD, 0.12))
	F.box(i, 1, 12, 44, 1, F.tone(F.WOOD, 0.42))
	F.box(i, 1, 18, 44, 1, F.tone(F.WOOD, -0.3))
	for x in [12, 25, 34]:
		F.box(i, x, 14, 7, 1, F.tone(F.WOOD, -0.06))
	F.box(i, 2, 8, 6, 8, IRON)                         # тиски
	F.box(i, 2, 8, 6, 1, F.tone(IRON, 0.4))
	F.box(i, 0, 13, 3, 2, F.tone(IRON, 0.2))
	F.box(i, 13, 8, 12, 4, Color("b9793f"))            # рубанок
	F.box(i, 13, 8, 12, 1, F.tone(Color("b9793f"), 0.4))
	F.box(i, 17, 5, 2, 4, Color("d8e2ee"))
	F.box(i, 14, 6, 2, 3, Color("8a4f2c"))
	F.box(i, 29, 10, 10, 2, Color("cfd9e6"))           # молоток
	F.box(i, 36, 7, 4, 5, IRON)
	F.box(i, 36, 7, 4, 1, F.tone(IRON, 0.4))
	F.box(i, 29, 10, 7, 2, Color("8a4f2c"))
	for q in [[10, 11], [27, 11], [11, 33], [20, 34], [31, 33]]:      # стружка
		F.box(i, q[0], q[1], 3, 1, Color("f0cf92"))
	return i


# яхчал: толстая глиняная горка уступами, деревянная дверца, иней по порогу и глыбы льда
static func _icehouse() -> Image:
	var i := F.blank(52, 56)
	var clay := Color("c99a68")
	for y in range(6, 50):
		var w := 9.0 + 16.0 * pow((y - 6) / 44.0, 0.62)
		for x in range(int(26 - w), int(26 + w)):
			var u := (x - 26.0) / w
			var step := (y - 6) % 9
			var c := F.tone(clay, 0.24 - 0.30 * (u + 0.7) - (0.16 if step == 8 else (-0.10 if step == 0 else 0.0)))
			i.set_pixel(x, y, F.tone(c, (F.h(x / 2, y, 611) - 0.5) * 0.10))
	F.box(i, 23, 3, 6, 5, F.tone(clay, -0.25))      # продух
	F.box(i, 24, 3, 4, 2, F.INK)
	F.box(i, 15, 25, 22, 25, F.tone(clay, -0.34))
	F.box(i, 17, 27, 18, 23, F.WOOD)
	for x in range(17, 35, 4):
		F.box(i, x, 27, 1, 23, F.tone(F.WOOD, -0.3))
		F.box(i, x + 1, 27, 1, 23, F.tone(F.WOOD, 0.2))
	for y in [31, 43]:
		F.box(i, 17, y, 18, 2, F.tone(IRON, 0.2))
	F.box(i, 31, 36, 2, 4, F.GOLD)
	for x in range(15, 37):      # иней из-под двери
		var n := 1 + int(F.h(x, 3, 612) * 4.0)
		F.box(i, x, 50 - n, 1, n, Color("dff2ff") if x % 3 else Color("a8d4ee"))
	for q in [[3, 43, 11, 9], [9, 38, 8, 6], [39, 44, 10, 8]]:      # лёд
		F.box(i, q[0], q[1], q[2], q[3], Color("8cc8ea"))
		F.box(i, q[0], q[1], q[2], 3, Color("e2f5ff"))
		F.box(i, q[0], q[1], 1, q[3], Color("c4e8fa"))
		F.line(i, Vector2(q[0] + 3, q[1] + 4), Vector2(q[0] + 6, q[1] + q[3] - 2), 1, Color("f6fcff"))
	return i


# сушильня: рама, на верёвках связки урюка, ломти дыни и рыба
static func _drier() -> Image:
	var i := F.blank(48, 56)
	for x in [3, 41]:
		F.box(i, x, 4, 4, 50, F.tone(F.WOOD, -0.1))
		F.box(i, x, 4, 1, 50, F.tone(F.WOOD, 0.3))
	F.box(i, 1, 2, 46, 4, F.tone(F.WOOD, 0.1))
	F.box(i, 1, 2, 46, 1, F.tone(F.WOOD, 0.4))
	F.box(i, 5, 48, 38, 3, F.tone(F.WOOD, -0.2))
	for y in [12, 31]:
		F.box(i, 7, y, 34, 1, Color("e0cfa8"))
	for k in 5:      # урюк и ягоды на нитке
		var c: Color = [Color("e8953a"), Color("a8402c"), Color("e8b04a"), Color("7a3a5a"), Color("d8782c")][k]
		for j in 4:
			F.ell(i, 10 + k * 7, 15 + j * 3.6, 2.2, 1.9, c)
			F.px(i, 9 + k * 7, 14 + int(j * 3.6), F.tone(c, 0.45))
	for k in 3:      # рыба хвостом вверх
		var x := 13 + k * 11
		F.box(i, x - 2, 32, 5, 2, Color("7a8a94"))
		F.ell(i, x, 39, 3.0, 6.0, Color("9aa8ae"))
		F.ell(i, x - 0.8, 39, 1.4, 4.8, Color("d8e0e0"))
		F.px(i, x - 1, 43, F.INK)
	return i


# сандал: низкий столик над ямкой с углями, сверху стёганое одеяло до пола, из-под края жар
static func _sandal() -> Image:
	var i := F.blank(54, 36)
	F.ell(i, 27, 27, 25, 8, Color("e8762c"))
	F.ell(i, 27, 26, 24.5, 7.6, Color("6a1c2c"))
	for y in range(12, 28):
		var w := 18.0 + 6.8 * (y - 12) / 16.0
		for x in range(int(27 - w), int(27 + w)):
			var band := int((x - 27.0) / w * 6.0 + 60) % 3
			var c: Color = [RED, BLUE, Color("d8a03c")][band]
			i.set_pixel(x, y, F.tone(c, 0.12 - 0.3 * (y - 12) / 16.0 - (0.18 if (x + y) % 6 == 0 or (x - y + 60) % 6 == 0 else 0.0)))
	F.ell(i, 27, 12, 19, 7, F.tone(RED, -0.2))
	F.ell(i, 27, 11, 18, 6.2, IVORY)
	F.ell(i, 27, 11, 16, 5.2, RED)
	F.ell(i, 27, 11, 13.5, 4.2, F.tone(F.WOOD, 0.2))
	F.ell(i, 24, 7, 4.4, 4.0, BLUE)
	F.box(i, 22, 2, 4, 2, F.GOLD)
	F.line(i, Vector2(28, 7), Vector2(31, 4), 1, SKY)
	F.ell(i, 34, 11, 2.8, 2.0, Color("fff4dc"))
	F.ell(i, 34, 10.6, 1.8, 1.0, Color("a86a2c"))
	return i


# войлок на стену: толстый, с узором рогов
static func _felt() -> Image:
	var i := F.blank(38, 50)
	F.box(i, 0, 1, 38, 2, F.WOOD)
	F.box(i, 0, 1, 38, 1, F.tone(F.WOOD, 0.4))
	F.box(i, 2, 3, 34, 43, Color("7a3a34"))
	for y in range(5, 44):
		for x in range(4, 34):
			i.set_pixel(x, y, F.tone(Color("e2d3b8"), (F.h(x, y, 613) - 0.5) * 0.16))
	for y in [14, 31]:
		for s: int in [-1, 1]:
			F.box(i, 18, y - 6, 2, 13, Color("a8403a"))
			F.line(i, Vector2(19, y), Vector2(19 + s * 9, y - 5), 2, Color("a8403a"))
			F.ell(i, 19 + s * 10, y - 3, 3.2, 3.0, Color("a8403a"))
			F.ell(i, 19 + s * 10, y - 2.6, 1.5, 1.4, Color("e2d3b8"))
			F.line(i, Vector2(19, y + 2), Vector2(19 + s * 7, y + 6), 2, Color("3a6474"))
	for x in range(3, 35, 3):
		F.box(i, x, 46, 1, 3, Color("cdbb9c"))
	return i


# купель: клёпки, два обруча, вода с паром, ковш на краю
static func _tub() -> Image:
	var i := F.blank(52, 36)
	var w := Color("a9683c")
	F.ell(i, 25.5, 28, 22, 6, F.tone(w, -0.3))
	F.box(i, 3, 15, 46, 14, w)
	for x in range(3, 49, 5):
		F.box(i, x, 15, 1, 16, F.tone(w, -0.28))
		F.box(i, x + 1, 15, 1, 16, F.tone(w, 0.14))
	F.ell(i, 25.5, 14, 23, 7.6, F.tone(w, 0.3))
	F.ell(i, 25.5, 14, 20.4, 5.8, F.tone(w, -0.34))
	F.ell(i, 25.5, 14.8, 19.6, 5, Color("3d8fa6"))
	F.ell(i, 25.5, 14.2, 16, 3.4, Color("62b9c9"))
	F.box(i, 14, 13, 8, 1, Color("d8f4fa"))
	F.box(i, 28, 15, 7, 1, Color("bfe8f0"))
	for y in [19, 27]:
		for x in range(3, 49):
			var d := int(2.6 * sqrt(maxf(0.0, 1.0 - pow((x - 25.5) / 23.0, 2))))
			F.box(i, x, y + d, 1, 2, F.tone(COPPER, 0.25 if x < 20 else -0.05))
	F.line(i, Vector2(40, 12), Vector2(49, 4), 2, Color("8a4f2c"))
	F.ell(i, 39, 13, 4, 2.6, COPPER)
	return i


# два сундука срослись: одна длинная крышка, четыре обруча, большой замок
static func _chest_wide(c: Color, band: Color) -> Image:
	var i := F.blank(70, 32)
	F.ell(i, 14, 12, 12, 10, F.tone(c, 0.14))
	F.ell(i, 55, 12, 12, 10, F.tone(c, 0.14))
	F.box(i, 14, 2, 42, 11, F.tone(c, 0.14))
	F.box(i, 14, 2, 42, 2, F.tone(c, 0.34))
	for x in range(8, 62, 9):
		F.box(i, x, 5, 1, 8, F.tone(c, -0.08))
	F.box(i, 2, 12, 66, 18, F.tone(c, -0.04))
	F.box(i, 2, 20, 66, 1, F.tone(c, -0.2))
	F.box(i, 2, 14, 66, 1, F.tone(band, 0.1))
	F.box(i, 2, 15, 66, 1, F.INK)
	F.box(i, 2, 28, 66, 2, F.tone(band, -0.2))
	for x in [5, 22, 45, 62]:
		F.box(i, x, 3 if x in [22, 45] else 4, 3, 26, band)
		F.box(i, x, 3 if x in [22, 45] else 4, 1, 26, F.tone(band, 0.35))
	for x in [14, 55]:
		F.ell(i, x, 22, 3.4, 3.4, F.tone(band, -0.1))
		F.ell(i, x, 22, 1.8, 1.8, c)
	F.box(i, 30, 11, 10, 12, F.tone(band, 0.18))
	F.box(i, 30, 11, 10, 1, F.tone(band, 0.45))
	F.box(i, 34, 15, 2, 5, F.INK)
	return i


static func _case() -> Image:
	var i := F.blank(40, 60)
	F.box(i, 1, 2, 38, 56, F.tone(F.WOOD, -0.46))
	F.box(i, 1, 2, 3, 56, F.tone(F.WOOD, 0.08))
	F.box(i, 36, 2, 3, 56, F.tone(F.WOOD, -0.12))
	_top(i, 0, 0, 40, 4)
	for y in [20, 37, 54]:
		_top(i, 1, y, 38, 4)
	return i


static func _books() -> Image:
	var i := _case()
	var c := [RED, BLUE, F.GOLD, GREEN, Color("6a3b6a"), Color("28527a"), IVORY]
	for r in 3:
		var foot: int = [20, 37, 54][r]
		var x := 5
		var k := 0
		while x < 33:
			var w := 2 + int(F.h(k, r, 5) * 3)
			var n := 9 + int(F.h(k, r, 8) * 5)
			var tone: Color = c[int(F.h(k, r, 11) * 6.99)]
			if F.h(k, r, 15) < 0.84:
				F.box(i, x, foot - n, w, n, tone)
				F.box(i, x, foot - n, 1, n, F.tone(tone, 0.24))
				F.box(i, x, foot - n + 2, w, 1, F.tone(F.GOLD, 0.05))
			x += w + (0 if k % 4 else 1)
			k += 1
	F.box(i, 23, 33, 11, 3, IVORY)                     # свитки
	F.box(i, 24, 30, 9, 3, F.tone(IVORY, -0.12))
	F.box(i, 28, 30, 2, 6, RED)
	return i


static func _dishes() -> Image:
	var i := _case()
	for x in [11, 27]:                                 # ляганы стоят ребром
		F.ell(i, x, 12.4, 7, 7, BLUE)
		F.ell(i, x, 12.4, 5.4, 5.4, IVORY)
		F.ell(i, x, 12.4, 3.4, 3.4, SKY)
		F.ell(i, x, 12.4, 1.4, 1.4, F.GOLD)
	for k in 4:                                        # пиалы стопками
		for n in 1 + k % 3:
			F.ell(i, 9 + k * 7, 34.6 - n * 3, 3.2, 2.0, BLUE if (k + n) % 2 else IVORY)
	F.ell(i, 12, 48.6, 5.4, 5.0, COPPER)               # чайники
	F.box(i, 10, 41, 4, 3, F.GOLD)
	F.line(i, Vector2(17, 48), Vector2(21, 44), 1, COPPER)
	F.ell(i, 28, 49.4, 4.6, 4.4, SKY)
	F.box(i, 26, 43, 4, 2, IVORY)
	return i


# складная ширма: три резные створки
static func _screen() -> Image:
	var i := F.blank(58, 58)
	for s in 3:
		var x := 1 + s * 19
		var y := 3 if s == 1 else 0
		F.box(i, x, 2 + y, 18, 52, F.tone(F.WOOD, 0.02 - 0.12 * (s % 2)))
		F.box(i, x, 2 + y, 1, 52, F.tone(F.WOOD, 0.34))
		F.box(i, x + 17, 2 + y, 1, 52, F.tone(F.WOOD, -0.36))
		F.box(i, x + 3, 6 + y, 12, 30, Color("2b1a18"))
		for v in 30:
			for u in 12:
				if (u + v) % 6 == 0 or posmod(u - v, 6) == 0:
					F.px(i, x + 3 + u, 6 + y + v, F.tone(F.WOOD, 0.24))
				elif u % 6 == 3 and v % 6 == 0:
					F.px(i, x + 3 + u, 6 + y + v, F.GOLD)
		F.box(i, x + 3, 39 + y, 12, 11, RED if s % 2 == 0 else BLUE)
		F.ell(i, x + 9, 44 + y, 3.6, 3.6, F.GOLD)
		F.ell(i, x + 9, 44 + y, 1.8, 1.8, IVORY)
	return i


static func _vase() -> Image:
	var i := F.blank(24, 44)
	F.lathe(i, 12, 16, F.curve([[0, 4.0], [3, 3.0], [8, 5.0], [16, 9.6], [22, 7.6], [26, 5.4]]), Color("d8e6ea"), 0.9)
	for y in [27, 31]:
		for x in range(4, 21, 4):
			F.ell(i, x, y + (x / 4) % 2, 1.6, 1.6, Color("28629a"))
	F.box(i, 8, 17, 8, 1, Color("28629a"))
	for k in 6:                                        # тюльпаны
		var top := Vector2(3 + k * 3.6, 8 - 3.0 * sin(k * 1.3))
		F.line(i, Vector2(12, 17), top, 1, GREEN)
		F.ell(i, top.x, top.y, 2.2, 2.8, [RED, Color("f0a040"), Color("e86a7a")][k % 3])
		F.px(i, int(top.x) - 1, int(top.y) - 1, Color("ffd8c0"))
	return i


static func _hum() -> Image:
	var i := F.blank(34, 46)
	F.lathe(i, 17, 2, F.curve([[0, 8.0], [4, 6.0], [9, 9.0], [22, 15.6], [32, 13.0], [42, 7.0]]), CLAY, 0.4)
	F.ell(i, 17, 3, 8, 2.4, F.tone(CLAY, 0.2))
	F.ell(i, 17, 3, 6, 1.5, F.INK)
	for x in range(4, 31):
		F.px(i, x, 20 + int(1.6 * sin(x * 0.9)), F.tone(CLAY, -0.4))
		F.px(i, x, 26 + int(1.6 * sin(x * 0.9 + 1.5)), F.tone(CLAY, -0.4))
	return i


static func _lemon() -> Image:
	var i := F.blank(36, 58)
	F.box(i, 16, 26, 4, 18, F.tone(F.WOOD, -0.2))
	for k in 22:
		var a := k * 2.4
		var r := sqrt(k / 22.0)
		var at := Vector2(18 + cos(a) * 12.0 * r, 17 + sin(a) * 11.0 * r)
		F.ell(i, at.x, at.y, 4.6, 4.2, F.tone(GREEN, 0.22 - 0.018 * at.y + 0.08 * (k % 2)))
	for k in 7:
		var at := Vector2(8 + F.h(k, 2, 9) * 21, 9 + F.h(k, 4, 9) * 17)
		F.ell(i, at.x, at.y, 2.2, 1.9, Color("f4cc34"))
		F.px(i, int(at.x) - 1, int(at.y) - 1, Color("fff4b0"))
	F.box(i, 7, 42, 22, 14, F.tone(F.WOOD, 0.02))
	for x in [7, 14, 21]:
		F.box(i, x, 42, 1, 14, F.tone(F.WOOD, -0.34))
	for y in [44, 52]:
		F.box(i, 6, y, 24, 2, IRON)
		F.box(i, 6, y, 24, 1, F.tone(IRON, 0.3))
	return i


static func _dutar() -> Image:
	var i := F.blank(28, 56)
	F.line(i, Vector2(5, 53), Vector2(14, 30), 2, F.tone(F.WOOD, -0.3))
	F.line(i, Vector2(23, 53), Vector2(14, 30), 2, F.tone(F.WOOD, -0.36))
	F.box(i, 13, 2, 3, 32, F.tone(F.WOOD, 0.1))
	F.box(i, 13, 2, 1, 32, F.tone(F.WOOD, 0.4))
	for y in range(8, 32, 4):
		F.box(i, 13, y, 3, 1, IVORY)
	F.box(i, 10, 3, 3, 2, F.GOLD)
	F.box(i, 16, 5, 3, 2, F.GOLD)
	F.ell(i, 14.4, 40, 8, 10, F.tone(Color("b8743c"), -0.16))
	F.ell(i, 13.8, 39.4, 6.6, 8.6, Color("d89a54"))
	for k in 5:
		F.box(i, 13 if k % 2 else 14, 43 + k % 2, 1, 1, F.INK)
	F.box(i, 14, 30, 1, 16, F.tone(IVORY, 0.1))
	F.box(i, 11, 46, 7, 1, F.INK)
	return i


static func _samovar() -> Image:
	var i := F.blank(32, 48)
	_legs(i, [4, 25], 33, 14)
	_top(i, 1, 29, 30, 6)
	F.lathe(i, 16, 6, F.curve([[0, 3.0], [3, 5.0], [7, 8.6], [15, 8.0], [20, 4.4], [23, 7.0]]), Color("dca044"), 1.0)
	F.ell(i, 16, 3.6, 3.6, 3.2, BLUE)
	F.box(i, 14, 0, 4, 1, F.GOLD)
	F.box(i, 22, 18, 5, 2, F.tone(Color("dca044"), -0.2))
	F.box(i, 25, 20, 2, 3, F.tone(Color("dca044"), -0.3))
	for x in [5, 25]:
		F.box(i, x, 12, 2, 5, F.tone(F.WOOD, -0.3))
	F.ell(i, 6, 28, 3.4, 2.0, IVORY)
	F.ell(i, 27, 28, 3.0, 1.8, SKY)
	return i


# перепёлка бедана в плетёной клетке
static func _cage() -> Image:
	var i := F.blank(28, 58)
	F.box(i, 12, 36, 4, 18, F.tone(F.WOOD, -0.18))
	F.ell(i, 14, 54, 9, 3, F.tone(F.WOOD, -0.1))
	F.ell(i, 14, 25, 5, 4.4, Color("a87c50"))
	F.ell(i, 18, 20.6, 3, 2.8, Color("8a6040"))
	F.px(i, 19, 20, F.INK)
	F.box(i, 21, 21, 2, 1, Color("f0b040"))
	for x in 21:
		var u := (x - 10) / 10.0
		var top := 24 - int(18.0 * sqrt(maxf(0.0, 1.0 - u * u)))
		F.px(i, 4 + x, top, Color("e0b868"))
		F.px(i, 4 + x, top + 1, Color("a87c3c"))
		if x % 4 == 2:
			for y in range(top, 34):
				F.px(i, 4 + x, y, Color("d8ac5c"))
	for y in [24, 33, 34]:
		F.box(i, 4, y, 21, 1, Color("c0924a"))
	F.box(i, 3, 35, 23, 2, F.tone(F.WOOD, 0.2))
	F.box(i, 13, 1, 3, 5, F.GOLD)
	return i


static func _fountain() -> Image:
	var i := F.blank(48, 44)
	var stone := Color("b8c0c8")
	F.box(i, 3, 27, 42, 11, F.tone(stone, -0.16))
	F.ell(i, 24, 37, 21, 6, F.tone(stone, -0.24))
	for x in range(5, 44, 6):
		F.box(i, x, 30, 4, 6, BLUE)
		F.box(i, x + 1, 32, 2, 2, F.GOLD)
	F.ell(i, 24, 26, 22, 8, F.tone(stone, 0.2))
	F.ell(i, 24, 26, 19, 6.2, Color("2a7f9a"))
	F.ell(i, 24, 25, 15, 4.2, Color("4fb0c4"))
	F.box(i, 21, 12, 6, 14, F.tone(stone, 0.02))
	F.box(i, 21, 12, 2, 14, F.tone(stone, 0.3))
	F.ell(i, 24, 12, 9, 3.6, F.tone(stone, 0.16))
	F.ell(i, 24, 11.6, 7, 2.2, Color("4fb0c4"))
	for s in [-1, 1]:                                  # струи
		for k in 12:
			F.px(i, 24 + s * (6 + k / 2), 11 + k + k * k / 24, Color("d8f4fa"))
	F.box(i, 23, 4, 2, 7, Color("d8f4fa"))
	for k in 5:
		F.box(i, 10 + k * 6, 25 + k % 2 * 2, 3, 1, Color("d8f4fa"))
	return i


static func _brass() -> Image:
	var i := F.blank(26, 56)
	F.ell(i, 13, 52, 9, 3, F.tone(COPPER, -0.2))
	F.box(i, 12, 22, 3, 30, COPPER)
	F.box(i, 12, 22, 1, 30, F.tone(COPPER, 0.5))
	F.lathe(i, 13, 4, F.curve([[0, 1.0], [5, 5.0], [11, 9.6], [18, 3.0]]), Color("dca044"), 0.9)
	for y in range(9, 19):
		for x in range(5, 22):
			if (x + y) % 4 == 0 and x % 2 == 0 and absf(x - 13) < 8.0 - absf(y - 14) * 0.8:
				F.box(i, x, y, 2, 1, Color("fff0a8"))
	return i


static func _brazier() -> Image:
	var i := F.blank(36, 34)
	for q in [[7, 5], [27, 31], [17, 17]]:
		F.line(i, Vector2(q[0], 17), Vector2(q[1], 32), 2, F.tone(IRON, -0.1))
	F.ell(i, 18, 15, 16, 8, F.tone(IRON, -0.2))
	F.ell(i, 18, 12, 16, 6, F.tone(IRON, 0.24))
	F.ell(i, 18, 12, 13.6, 4.6, F.INK)
	for k in 22:
		var a := k * 2.4
		var r := sqrt(k / 22.0)
		F.ell(i, 18 + cos(a) * 11 * r, 12 + sin(a) * 3.4 * r - 1, 1.8, 1.5, [Color("ff9a30"), Color("c8401c"), Color("ffd060"), Color("7a2418")][k % 4])
	return i


static func _candles() -> Image:
	var i := F.blank(30, 54)
	F.ell(i, 15, 50, 8, 2.8, F.tone(F.GOLD, -0.3))
	F.box(i, 14, 18, 3, 32, F.tone(F.GOLD, -0.12))
	F.box(i, 14, 18, 1, 32, F.tone(F.GOLD, 0.3))
	F.box(i, 4, 20, 23, 2, F.GOLD)
	for x in [3, 13, 23]:
		var y := 8 if x == 13 else 11
		F.box(i, x, y, 5, 21 - y, IVORY)
		F.box(i, x + 4, y, 1, 21 - y, F.tone(IVORY, -0.24))
		F.ell(i, x + 2.4, y - 3.4, 2, 3.4, Color("ffb038"))
		F.ell(i, x + 2.4, y - 2.6, 1.1, 2.0, Color("fff4c0"))
	return i


# вышитое сюзане на перекладине
static func _suzani(field: Color, a: Color, b: Color) -> Image:
	var i := F.blank(34, 50)
	F.box(i, 0, 1, 34, 2, F.WOOD)
	F.box(i, 0, 1, 34, 1, F.tone(F.WOOD, 0.4))
	F.box(i, 2, 3, 30, 43, a)
	F.box(i, 4, 5, 26, 39, field)
	for y in range(6, 44, 5):                          # кайма
		for x in [5, 28]:
			F.box(i, x, y, 2, 2, b)
	for x in range(5, 30, 5):
		F.box(i, x, 5, 2, 2, b)
		F.box(i, x, 42, 2, 2, b)
	for q in [[17, 15, 6.6], [17, 33, 6.6], [10, 24, 3.4], [24, 24, 3.4]]:
		F.ell(i, q[0], q[1], q[2], q[2], a)
		F.ell(i, q[0], q[1], q[2] * 0.68, q[2] * 0.68, field)
		F.ell(i, q[0], q[1], q[2] * 0.42, q[2] * 0.42, b)
	for x in range(3, 32, 2):
		F.box(i, x, 46, 1, 3, a)
	return i


static func _plates() -> Image:
	var i := F.blank(34, 46)
	for q in [[17, 12, 10, BLUE], [9, 32, 7, RED], [25, 33, 7, GREEN]]:
		F.ell(i, q[0], q[1], q[2], q[2], q[3])
		F.ell(i, q[0], q[1], q[2] - 1.8, q[2] - 1.8, IVORY)
		F.ell(i, q[0], q[1], q[2] - 3.4, q[2] - 3.4, F.tone(q[3], 0.16))
		for k in 8:
			var v: Vector2 = Vector2.from_angle(k * PI / 4.0) * (q[2] - 2.6)
			F.px(i, int(q[0] + v.x), int(q[1] + v.y), q[3])
		F.ell(i, q[0], q[1], 1.8, 1.8, F.GOLD)
	return i


static func _shield() -> Image:
	var i := F.blank(38, 42)
	for s in [0, 1]:                                   # сабли крест-накрест
		var a := Vector2(4, 4) if s == 0 else Vector2(33, 4)
		var b := Vector2(32, 38) if s == 0 else Vector2(5, 38)
		F.line(i, a, b, 2, Color("c4d0dc"))
		F.line(i, b - (b - a).normalized() * 8.0, b, 3, Color("6a3b30"))
	F.ell(i, 19, 21, 13, 13, F.tone(COPPER, -0.2))
	F.ell(i, 18.4, 20.4, 11.6, 11.6, RED)
	F.ell(i, 18.6, 20.6, 7, 7, F.GOLD)
	F.ell(i, 18.6, 20.6, 5.4, 5.4, BLUE)
	F.ell(i, 18.2, 20.2, 2.6, 2.6, Color("e8eef4"))
	for k in 8:
		var v := Vector2.from_angle(k * PI / 4.0) * 9.4
		F.box(i, int(18.6 + v.x), int(20.6 + v.y), 2, 2, F.GOLD)
	return i


# маска дэва: синяя морда с рогами
static func _mask() -> Image:
	var i := F.blank(34, 40)
	for s in [-1, 1]:
		F.line(i, Vector2(17 + s * 7, 12), Vector2(17 + s * 14, 2), 3, IVORY)
		F.ell(i, 17 + s * 11, 19, 3, 4, F.tone(BLUE, -0.1))
	F.ell(i, 17, 21, 11, 13, BLUE)
	F.ell(i, 16, 18, 8, 8, F.tone(BLUE, 0.16))
	for s in [-1, 1]:
		F.ell(i, 17 + s * 4.6, 17, 3.2, 2.6, F.GOLD)
		F.ell(i, 17 + s * 4.2, 17.4, 1.3, 1.6, F.INK)
		F.line(i, Vector2(17 + s * 2, 13), Vector2(17 + s * 8, 11), 2, F.INK)
	F.box(i, 15, 20, 4, 4, F.tone(BLUE, -0.2))
	F.box(i, 10, 26, 14, 4, Color("5a1420"))
	for x in [10, 14, 18, 22]:
		F.box(i, x, 26, 2, 3, IVORY)
	return i


static func _wall_lamp() -> Image:
	var i := F.blank(22, 40)
	F.box(i, 9, 2, 4, 6, IRON)
	F.line(i, Vector2(11, 5), Vector2(11, 12), 1, F.tone(IRON, 0.3))
	F.lathe(i, 11, 11, F.curve([[0, 2.0], [4, 7.0], [16, 6.0], [20, 2.0]]), Color("dca044"), 0.7)
	F.box(i, 6, 16, 4, 9, Color("ffdc80"))
	F.box(i, 12, 16, 4, 9, Color("ffdc80"))
	F.box(i, 7, 18, 2, 5, Color("fffbe0"))
	F.box(i, 13, 18, 2, 5, Color("fffbe0"))
	F.box(i, 10, 31, 2, 6, RED)
	return i


# ---------- пол ----------

const FIELD := {"rug": [Color("8e2433"), Color("254a6b"), Color("efbe75")], "rug_b": [Color("1f5268"), Color("8e2433"), Color("f0d08a")],
	"rug_g": [Color("2f5f44"), Color("7a2030"), Color("efbe75")], "rug_s": [Color("c49a5c"), Color("6e2a34"), Color("f8e8c0")]}


# mask: с какой стороны ковёр кончается (1 верх, 2 право, 4 низ, 8 лево). Соседние клетки срастаются в один ковёр
static func rug_tile(kind: String, mask: int) -> Texture2D:
	var id := "%s:%d" % [kind, mask]
	if not _tex.has(id):
		var im := F.blank(32, 32)
		var c: Array = FIELD[kind]
		for y in 32:
			for x in 32:
				var e := 99
				var along := 0
				for q in [[1, y, x], [2, 31 - x, y], [4, 31 - y, x], [8, x, y]]:
					if mask & int(q[0]) and int(q[1]) < e:
						e = q[1]
						along = q[2]
				# внешний угол соседней стороны не нужен: клетка либо край, либо поле
				F.px(im, x, y, _border(c, e, along) if e < 12 else _gul(c, x, y))
		_tex[id] = ImageTexture.create_from_image(im)
	return _tex[id]


static func _border(c: Array, e: int, along: int) -> Color:
	if e < 1:
		return F.tone(c[0], -0.4)
	if e < 3 or e == 11:
		return c[2] if e != 1 else IVORY
	var u := absi(posmod(along, 8) - 4) + absi(e - 6)
	if u < 2:
		return IVORY
	return c[2] if u == 3 else (c[0] if u == 2 else c[1])


static func _gul(c: Array, x: int, y: int) -> Color:
	var m := absf(x - 15.5) + absf(y - 15.5)
	if m < 2.5:
		return IVORY
	if m < 5.5:
		return c[1]
	if m < 7.0:
		return c[2]
	if m > 28.0:
		return F.tone(c[0], 0.14)
	return F.tone(c[0], 0.05 * ((x + y) % 2) - 0.02)


static func floor_tile(kind: String) -> Image:
	var i := F.blank(32, 32)
	match kind:
		"marble":
			for q in 4:
				var x := q % 2 * 16
				var y := q / 2 * 16
				var t := Color("d8d2c4") if (q % 2 + q / 2) % 2 == 0 else Color("6f8f98")
				F.box(i, x, y, 16, 16, F.tone(t, -0.24))
				F.box(i, x, y, 15, 15, t)
				F.box(i, x, y, 15, 1, F.tone(t, 0.2))
				F.line(i, Vector2(x + 3, y + 11), Vector2(x + 11, y + 4), 1, F.tone(t, -0.08))
		"mosaic":
			for y in 32:
				for x in 32:
					var u := absi(x % 16 - 8)
					var v := absi(y % 16 - 8)
					var m := maxi(u, v)
					var d := u + v
					var t: Color = BLUE if d > 11 else (IVORY if d > 9 else (SKY if m > 3 else (F.GOLD if d > 2 else RED)))
					F.px(i, x, y, F.tone(t, (F.h(x / 2, y / 2, 21) - 0.5) * 0.14))
	return i


# ---------- большие ковры ----------

static func carpet(kind: String, size: Vector2i) -> Texture2D:
	var id := "%s:%s" % [kind, size]
	if not _tex.has(id):
		var w := size.x
		var n := size.y
		var im := F.blank(w + 8, n)
		for y in range(1, n - 1, 2):                       # бахрома
			for k in 4:
				F.px(im, 3 - k, y + k / 3, IVORY if k < 3 else F.tone(IVORY, -0.3))
				F.px(im, w + 4 + k, y + k / 3, IVORY if k < 3 else F.tone(IVORY, -0.3))
		for y in n:
			for x in w:
				F.px(im, x + 4, y, F.tone(_weave(kind, x, y, w, n), 0.03 * ((x + y) % 2)))
		_tex[id] = ImageTexture.create_from_image(im)
	return _tex[id]


static func _weave(kind: String, x: int, y: int, w: int, n: int) -> Color:
	var e := mini(mini(x, w - 1 - x), mini(y, n - 1 - y))
	var along := x if mini(y, n - 1 - y) == e else y
	var u := x - w / 2
	var v := y - n / 2
	match kind:
		"rug_stripes":                                    # килим: зубчатые полосы
			if e < 2:
				return Color("3a2030")
			var row := posmod(y + absi(posmod(x, 12) - 6), 40) / 5
			return [RED, F.GOLD, Color("28527a"), IVORY, Color("28527a"), F.GOLD, RED, Color("7a2030")][row]
		"rug_suzani":                                     # сюзане: большие розетки по светлому полю
			if e < 2:
				return F.tone(RED, -0.2)
			if e < 12:
				var a := absi(posmod(along, 14) - 7) + absi(e - 7)
				return IVORY if a < 2 else (RED if a < 5 else (GREEN if a == 5 else Color("e8d4a4")))
			if e < 14:
				return RED
			var cu := posmod(u + 24, 48) - 24
			var cv := posmod(v + 24, 48) - 24
			var r := Vector2(cu, cv).length()
			var leaf := cos(atan2(cv, cu) * 8.0)
			if r < 4.0:
				return F.GOLD
			if r < 9.0:
				return F.tone(RED, -0.16)
			if r < 13.0 + leaf * 2.0:
				return RED
			if r < 15.0 + leaf * 2.0:
				return F.tone(RED, -0.34)
			if absf(r - 20.0) < 1.6:
				return GREEN
			return Color("ecd9ae")
		"rug_guls":                                       # текинский: ряды восьмиугольных гёлей
			if e < 2:
				return F.INK
			if e < 11:
				var a := absi(posmod(along, 10) - 5) + absi(e - 6)
				return IVORY if a < 2 else (Color("28304a") if a < 4 else Color("6e1c28"))
			if e < 13:
				return IVORY
			var gu := absi(posmod(u + 15, 30) - 15)
			var gv := absi(posmod(v + 11, 22) - 11)
			var m := maxf(maxf(gu / 11.0, gv / 8.0), (gu / 11.0 + gv / 8.0) * 0.72)
			if m > 1.0:
				return Color("7e2230")
			if m > 0.82:
				return Color("20263c")
			if m < 0.24:
				return F.GOLD
			return IVORY if (posmod(u + 15, 30) < 15) == (posmod(v + 11, 22) < 11) else Color("c0483c")
		"rug_blue", "rug_green", "path_red", "rug_medal":
			var c: Array = {"rug_blue": [Color("1f5268"), Color("8e2433"), F.GOLD], "rug_green": [Color("2c5c44"), Color("7a2030"), F.GOLD]}.get(kind, [Color("8e2433"), Color("254a6b"), F.GOLD])
			if e < 2:
				return F.tone(c[0], -0.36)
			if e == 2 or e == 13:
				return c[2]
			if e < 13:
				var a := absi(posmod(along, 12) - 6) + absi(e - 7)
				return IVORY if a < 2 else (c[0] if a < 4 else (c[2] if a == 4 else c[1]))
			if kind == "path_red":
				var d := absi(u) + absi(posmod(v + 13, 26) - 13)
				return IVORY if d < 2 else (c[1] if d < 6 else (c[2] if d == 6 else c[0]))
			var corner := (w / 2 - 14 - absi(u)) + (n / 2 - 14 - absi(v))      # уголки
			if corner < 22:
				return c[2] if corner > 19 else (IVORY if (absi(u) + absi(v)) % 9 == 0 else c[1])
			var star := maxf(absf(u) * 0.62, absf(v)) + minf(absf(u) * 0.62, absf(v)) * 0.42
			if star < 5.0:
				return IVORY
			if star < 11.0:
				return c[0]
			if star < 13.0:
				return c[2]
			if star < 22.0:
				return c[1] if (absi(u) + absi(v)) % 8 else IVORY
			if star < 24.0:
				return c[2]
			if posmod(u, 16) == 0 and posmod(v, 12) == 6:
				return c[2]
			return c[0]
	return RED


# ---------- арки ----------

const ARCH := Vector2i(44, 42)          # точка 3: проём две клетки, кольцо шире на кирпич


# круглый проём в стене: кирпичное кольцо как у туннеля, внутри пусто, вор проходит насквозь
static func arch(c: CanvasItem, foot: Vector2) -> void:
	if not _tex.has("arch"):
		var im := Image.create(ARCH.x, ARCH.y, false, Image.FORMAT_RGBA8)
		var mid := Vector2(ARCH.x * 0.5 - 0.5, 21.0)
		for y in ARCH.y:
			for x in ARCH.x:
				var d := Vector2(x, y) - mid
				var r := d.length() if d.y < 0.0 else absf(d.x)
				if r > 21.8:
					if d.y < 0.0 and absf(d.x) < 17.0:
						im.set_pixel(x, y, Color("4a2d20"))
					continue
				if r < 15.4:
					if d.y < 0.0 and r > 13.6:
						im.set_pixel(x, y, Color(0.05, 0.02, 0.05, 0.55))
					continue
				var a := fposmod(d.angle(), TAU) / TAU * 20.0 if d.y < 0.0 else 20.0 + d.y / 5.0 + (3.0 if d.x < 0.0 else 0.0)
				var k := int(a)
				var tone: Color = BRICK[(k * 7 + 3) % 4]
				if a - k < 0.17 or r > 20.6:
					tone = Color("3d2219")
				elif r < 16.6:
					tone = tone.darkened(0.42)
				elif r > 19.4:
					tone = tone.lightened(0.14)
				im.set_pixel(x, y, tone)
		for q in [[0, 0], [1, 0], [0, 1], [-1, 0], [0, -1]]:         # изразец в замке
			im.set_pixel(ARCH.x / 2 + q[0], 3 + q[1], SKY if q != [0, 0] else IVORY)
		_tex["arch"] = ImageTexture.create_from_image(im)
	c.draw_texture_rect(_tex["arch"], Rect2(foot + Vector2(-ARCH.x * 1.5, 3.0 - ARCH.y * 3.0), Vector2(ARCH) * 3.0), false)


# стена над боковым проходом: кирпич с пояском, чтобы проход читался аркой, а не дырой в глине
static func jamb(c: CanvasItem, r: Rect2) -> void:
	if not _tex.has("jamb"):
		var im := Image.create(16, 32, false, Image.FORMAT_RGBA8)
		for y in 32:
			for x in 16:
				var row := y / 4
				var q := (x + row % 2 * 4) / 8
				var tone: Color = BRICK[(q * 5 + row * 3) % 4]
				if y % 4 == 3 or (x + row % 2 * 4) % 8 == 7:
					tone = Color("3d2219")
				# снизу полукруг: свод прохода
				var d := Vector2(x - 7.5, y - 31.0)
				if d.length() < 6.0:
					tone = Color("120a0c")
				elif d.length() < 8.6:
					tone = Color("d08a58") if int(d.angle() * 5.0) % 2 == 0 else Color("a5613c")
				if y < 2:
					tone = Color("c08a54") if y == 0 else Color("3a2116")
				elif y in [6, 7, 8]:
					tone = [SKY, IVORY, BLUE][(x / 2 + y) % 3]
				im.set_pixel(x, y, tone)
		_tex["jamb"] = ImageTexture.create_from_image(im)
	c.draw_texture_rect(_tex["jamb"], r, false)


# тот же лаз в боковой стене
static func boards_side(c: CanvasItem, r: Rect2) -> void:
	c.draw_rect(r.grow(6.0), Color("3d2219"))
	c.draw_rect(r.grow(3.0), BRICK[0])
	c.draw_rect(r, Color("120a0c"))
	for k in int(r.size.y / 22.0):
		var y := r.position.y + 10.0 + k * 22.0
		var tilt: float = [2.0, -2.0, 1.0, -1.0][k]
		c.draw_line(Vector2(r.position.x - 4, y - tilt), Vector2(r.end.x + 4, y + tilt), Color("3a2116"), 13.0)
		c.draw_line(Vector2(r.position.x - 4, y - tilt), Vector2(r.end.x + 4, y + tilt), F.WOOD, 9.0)
		for x in [r.position.x + 1.0, r.end.x - 4.0]:
			c.draw_rect(Rect2(x, y - 2, 3, 3), Color("c4d0dc"))


# заколоченный проём в северной стене
static func boards_up(c: CanvasItem, r: Rect2) -> void:
	c.draw_rect(r.grow(6.0), Color("3d2219"))
	c.draw_rect(r.grow(3.0), BRICK[0])
	c.draw_rect(r, Color("120a0c"))
	for k in 4:
		var y := r.position.y + 12.0 + k * 22.0
		var tilt: float = [2.0, -3.0, 2.0, -1.0][k]
		c.draw_line(Vector2(r.position.x - 3, y - tilt), Vector2(r.end.x + 3, y + tilt), Color("3a2116"), 14.0)
		c.draw_line(Vector2(r.position.x - 3, y - tilt), Vector2(r.end.x + 3, y + tilt), F.WOOD, 10.0)
		for x in [r.position.x + 5.0, r.end.x - 8.0]:
			c.draw_rect(Rect2(x, y - 2, 3, 3), Color("c4d0dc"))


# заколоченный лаз в следующую комнату: темнота за досками
static func boards(c: CanvasItem, r: Rect2) -> void:
	c.draw_rect(r.grow(6.0), Color("3d2219"))
	c.draw_rect(r.grow(3.0), BRICK[0])
	c.draw_rect(r, Color("120a0c"))
	for k in 3:
		var y := r.position.y + 5.0 + k * 13.0
		var tilt: float = [2.0, -2.0, 1.0][k]
		c.draw_line(Vector2(r.position.x - 3, y - tilt), Vector2(r.end.x + 3, y + tilt), Color("3a2116"), 11.0)
		c.draw_line(Vector2(r.position.x - 3, y - tilt), Vector2(r.end.x + 3, y + tilt), F.WOOD, 7.0)
		for x in [r.position.x + 6.0, r.end.x - 8.0]:
			c.draw_rect(Rect2(x, y - 2, 3, 3), Color("c4d0dc"))
