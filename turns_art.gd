extends RefCounted
# Бока и спины вещей, нарисованных кодом (turns.gd). Свет слева сверху, как в furn_art.gd. Бок смотрит влево; вправо — зеркало.
const F := preload("res://fine.gd")
const FurnArt := preload("res://furn_art.gd")
const RED := Color("a8283c")
const BLUE := Color("1f6f78")
const SKY := Color("3f9fb0")
const IVORY := Color("f4e6c0")

static var _tex := {}


# face: 1 боком, 2 спиной
static func tex(id: String, face: int) -> Texture2D:
	var name := "%s:%d" % [id, face]
	if not _tex.has(name):
		var i := _side(id) if face == 1 else _back(id)
		_tex[name] = null if i == null else ImageTexture.create_from_image(i)
	return _tex[name]


# ковёр, положенный поперёк: w на n точек на полу
static func carpet(kind: String, size: Vector2i) -> Texture2D:
	var name := "turned:%s:%s" % [kind, size]
	if not _tex.has(name):
		var i: Image = FurnArt.carpet(kind, Vector2i(size.y, size.x)).get_image()
		i.rotate_90(CLOCKWISE)
		_tex[name] = ImageTexture.create_from_image(i)
	return _tex[name]


static func _side(id: String) -> Image:
	match id:
		"table_long": return _table_side()
		"bench": return _bench_side()
		"screen": return _screen_side()
		"beshik": return _beshik_side()
		"cupboard": return _case_side(18, 62, BLUE)
		"books": return _case_side(16, 60, RED)
		"dishes": return _case_side(16, 60, SKY)
		"chest_blue": return _chest_side(BLUE, F.GOLD)
		"chest_iron": return _chest_side(Color("4a505e"), Color("aeb8c6"))
	return null


static func _back(id: String) -> Image:
	match id:
		"cupboard": return _case_back(42, 62)
		"books", "dishes": return _case_back(40, 60)
		"chest_blue": return _chest_back(BLUE, F.GOLD)
		"chest_iron": return _chest_back(Color("4a505e"), Color("aeb8c6"))
	return null


static func _leg(i: Image, x: int, y: int, n: int) -> void:
	F.box(i, x, y, 3, n, F.tone(F.WOOD, -0.26))
	F.box(i, x, y, 1, n, F.tone(F.WOOD, 0.06))


# длинный стол поперёк: столешница уходит от нас, на ней дорожка вдоль
static func _table_side() -> Image:
	var i := F.blank(24, 54)
	_leg(i, 2, 38, 15)
	_leg(i, 19, 38, 15)
	F.box(i, 1, 6, 22, 34, F.tone(F.WOOD, 0.12))
	F.box(i, 1, 6, 22, 1, F.tone(F.WOOD, 0.4))
	F.box(i, 1, 6, 1, 34, F.tone(F.WOOD, 0.3))
	F.box(i, 22, 6, 1, 34, F.tone(F.WOOD, -0.25))
	F.box(i, 1, 40, 22, 5, F.tone(F.WOOD, -0.18))      # торец
	for x in [6, 12, 18]:
		F.ell(i, x, 42.4, 1.6, 1.6, F.GOLD)
	F.box(i, 7, 6, 10, 34, RED)                        # дорожка
	F.box(i, 7, 6, 1, 34, F.GOLD)
	F.box(i, 16, 6, 1, 34, F.GOLD)
	F.box(i, 9, 8, 6, 7, F.tone(Color("c87840"), 0.08))      # кувшин
	F.box(i, 10, 5, 4, 3, F.GOLD)
	F.ell(i, 12, 24, 5, 3.6, IVORY)                    # фрукты
	for k in 4:
		F.ell(i, 9 + k * 2, 22 + (k % 2) * 2, 1.7, 1.7, [Color("d8423c"), Color("e8a03c"), Color("8ab048")][k % 3])
	F.box(i, 9, 31, 6, 6, IVORY)                       # свиток
	F.box(i, 10, 33, 4, 1, Color("8a5a4a"))
	return i


static func _bench_side() -> Image:
	var i := F.blank(22, 44)
	_leg(i, 2, 36, 7)
	_leg(i, 17, 36, 7)
	F.box(i, 2, 4, 18, 30, RED)
	for k in 5:
		F.box(i, 2, 6 + k * 6, 18, 3, [Color("efbe75"), Color("2f8f9a")][k % 2])
	F.box(i, 2, 4, 1, 30, F.tone(RED, 0.3))
	F.box(i, 19, 4, 1, 30, F.tone(RED, -0.3))
	F.box(i, 2, 34, 18, 4, F.tone(F.WOOD, 0.08))
	return i


# ширма вдоль взгляда: видны створки гармошкой, уходят вглубь
static func _screen_side() -> Image:
	var i := F.blank(20, 72)
	for s in 3:
		var y := 2 + s * 8
		var x := 2 + (s % 2) * 8
		var tone := F.tone(F.WOOD, 0.08 - 0.18 * (s % 2))
		for u in 8:
			var drop: int = u if s % 2 == 0 else 7 - u
			F.box(i, x + u, y + drop, 1, 46, tone)
			F.box(i, x + u, y + drop + 5, 1, 24, Color("2b1a18") if u in [2, 3, 4, 5] else tone)
			if u in [2, 5]:
				F.box(i, x + u, y + drop + 8, 1, 2, F.GOLD)
				F.box(i, x + u, y + drop + 20, 1, 2, F.tone(F.WOOD, 0.24))
			F.box(i, x + u, y + drop + 34, 1, 9, (RED if s % 2 == 0 else BLUE) if u in [2, 3, 4, 5] else tone)
		F.box(i, x, y + (0 if s % 2 == 0 else 7), 1, 46, F.tone(F.WOOD, 0.34))
	return i


# бешик с торца: одна дуга, две стойки рядом, полог сверху
static func _beshik_side() -> Image:
	var i := F.blank(26, 40)
	for k in 22:
		var y := 37 - int(2.4 * pow(absf(k - 10.5) / 10.5, 2.0))
		F.box(i, 2 + k, y, 1, 2, F.tone(F.WOOD, -0.1))
	for x in [5, 18]:
		F.box(i, x, 8, 3, 28, F.tone(RED, -0.05))
		F.box(i, x, 8, 1, 28, F.tone(RED, 0.3))
		F.box(i, x, 16, 3, 2, F.GOLD)
		F.box(i, x, 28, 3, 2, F.GOLD)
	F.ell(i, 13, 9, 9, 6, F.tone(BLUE, 0.08))
	F.box(i, 4, 9, 18, 10, F.tone(BLUE, 0.04))
	for x in range(6, 21, 4):
		F.box(i, x, 5, 1, 14, F.tone(BLUE, -0.24))
	F.box(i, 4, 19, 18, 1, F.GOLD)
	F.box(i, 7, 22, 12, 10, F.tone(F.WOOD, 0.05))
	F.ell(i, 13, 27, 2.6, 2.2, SKY)
	return i


# шкаф или полка боком: доска, карниз и узкая кромка лицевой стороны слева
static func _case_side(w: int, n: int, edge: Color) -> Image:
	var i := F.blank(w, n)
	F.box(i, 1, 4, w - 2, n - 7, F.tone(F.WOOD, -0.14))
	F.box(i, 0, 1, w, 4, F.tone(F.WOOD, 0.14))
	F.box(i, 0, 1, w, 1, F.tone(F.WOOD, 0.42))
	F.box(i, 1, 5, 3, n - 10, edge)                    # кромка дверцы или полок
	F.box(i, 1, 5, 1, n - 10, F.tone(edge, 0.3))
	for y in range(12, n - 12, 14):
		F.box(i, 1, y, 3, 1, F.GOLD)
	F.box(i, 7, 10, w - 10, n - 22, F.tone(F.WOOD, -0.02))
	F.box(i, 7, 10, 1, n - 22, F.tone(F.WOOD, 0.22))
	for d in 4:
		F.box(i, 4 + w / 2 - d, n / 2 - 4 + d, d * 2 + 1, 1, F.tone(F.WOOD, -0.3))
		F.box(i, 4 + w / 2 - d, n / 2 + 4 - d, d * 2 + 1, 1, F.tone(F.WOOD, -0.3))
	F.box(i, 1, n - 3, 4, 3, F.BEAM)
	F.box(i, w - 5, n - 3, 4, 3, F.BEAM)
	return i


# задняя стенка: доски и две перекладины
static func _case_back(w: int, n: int) -> Image:
	var i := F.blank(w, n)
	F.box(i, 1, 4, w - 2, n - 7, F.tone(F.WOOD, -0.18))
	for x in range(2, w - 4, 6):
		F.box(i, x, 5, 5, n - 9, F.tone(F.WOOD, -0.12 - 0.08 * ((x / 6) % 2)))
		F.box(i, x, 5, 1, n - 9, F.tone(F.WOOD, 0.06))
	for y in [14, n - 18]:
		F.box(i, 1, y, w - 2, 4, F.tone(F.WOOD, -0.04))
		F.box(i, 1, y, w - 2, 1, F.tone(F.WOOD, 0.28))
		for x in [4, w - 6]:
			F.box(i, x, y + 1, 2, 2, F.INK)
	F.box(i, 0, 1, w, 4, F.tone(F.WOOD, 0.14))
	F.box(i, 0, 1, w, 1, F.tone(F.WOOD, 0.42))
	F.box(i, 2, n - 3, 5, 3, F.BEAM)
	F.box(i, w - 7, n - 3, 5, 3, F.BEAM)
	return i


# сундук с торца: крышка горбом, один обруч, ручка
static func _chest_side(c: Color, band: Color) -> Image:
	var i := F.blank(22, 30)
	F.ell(i, 11, 11, 10, 9, F.tone(c, 0.14))
	F.box(i, 1, 11, 20, 17, F.tone(c, -0.08))
	F.box(i, 1, 14, 20, 1, F.INK)
	F.box(i, 1, 13, 20, 1, F.tone(band, 0.1))
	F.box(i, 1, 27, 20, 1, F.tone(band, -0.2))
	F.box(i, 9, 3, 3, 25, band)
	F.box(i, 9, 3, 1, 25, F.tone(band, 0.35))
	F.box(i, 6, 19, 9, 2, F.tone(band, -0.15))
	F.box(i, 0, 14, 2, 5, F.tone(band, 0.18))          # замок выглядывает спереди
	return i


static func _chest_back(c: Color, band: Color) -> Image:
	var i := F.blank(38, 30)
	F.ell(i, 19, 11, 17, 9, F.tone(c, 0.08))
	F.box(i, 2, 11, 34, 17, F.tone(c, -0.12))
	F.box(i, 2, 14, 34, 1, F.INK)
	F.box(i, 2, 27, 34, 1, F.tone(band, -0.2))
	for x in [5, 30]:
		F.box(i, x, 4, 3, 24, F.tone(band, -0.12))
		F.box(i, x, 4, 1, 24, F.tone(band, 0.2))
	for x in [12, 24]:
		F.box(i, x, 12, 3, 5, F.tone(band, -0.05))     # петли
		F.box(i, x, 14, 3, 1, F.INK)
	return i
