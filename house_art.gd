extends RefCounted
# Мебель и двери домов мелким пикселем (32 точки на плитку, как в fine.gd). Рисуется кодом один раз и хранится.
const F := preload("res://fine.gd")
const Things := preload("res://things.gd")
const Pix := preload("res://pix.gd")
const Props := preload("res://props.gd")
const WOOD := F.WOOD
const BEAM := F.BEAM
const GOLD := Color("e9b84a")
const INK := F.INK
const RED := Color("b23a35")
const BLUE := Color("2b62a0")
const TEAL := Color("23929a")
const IVORY := Color("f0dfb8")
const CLAY := Color("c98e60")
const DYES := [RED, Color("1d8280"), Color("7a4a8c"), Color("34669c"), Color("b9762e")]

static var _texs := {}


static func tex(name: String, frame := 0) -> Texture2D:
	var key := "%s#%d" % [name, frame]
	if not _texs.has(key):
		var art := Props.image("h_" + name, frame)
		_texs[key] = Pix._relief(art, Props.map("h_" + name, frame)) if art != null else ImageTexture.create_from_image(make(name, frame))
	return _texs[key]


# at — низ по центру, как в Pix.spr
static func spr(c: CanvasItem, name: String, at: Vector2, frame := 0, mod := Color.WHITE) -> void:
	var t := tex(name, frame)
	var sz := t.get_size() * 1.5
	c.draw_texture_rect(t, Rect2(roundf(at.x - sz.x / 2.0), roundf(at.y - sz.y), sz.x, sz.y), false, mod)


static func make(name: String, frame: int) -> Image:
	match name:
		"door_poor": return _door_poor()
		"door_rich": return _door_rich()
		"door_tea": return _door_tea()
		"door_bath": return _door_bath()
		"cupboard": return F.rim(_cupboard(frame))
		"topchan": return F.rim(_topchan(frame))
		"tray": return F.rim(_tray())
		"bed": return _bed(frame)
		"blanket": return F.rim(_blanket(frame))
		"hearth": return F.rim(_hearth(frame))
		"samovar": return F.rim(_samovar())
		"shelf": return _shelf(frame)
		"window": return _window(frame)
		"rug": return _rug(frame)
		"dust": return _dust()
		"board": return _board()
		"pool": return _pool()
		"hauz": return _hauz()
		"bench": return F.rim(_bench())
		"bundle": return F.rim(_bundle(frame))
		"bowl": return F.rim(_bowl(frame))
		"cloth": return _cloth()
		"casket": return F.rim(_casket())
		"wheel": return F.rim(_wheel())
		"sill": return _sill()
	return F.blank(4, 4)


# ---------- двери с улицы ----------

static func _stone(i: Image, w: int) -> void:
	F.plank(i, Rect2i(1, 51, w - 2, 5), Color("a99a86"), true)
	F.box(i, 7, 51, w - 14, 1, IVORY)


# глина, кривая дощатая дверь, пучок перца от сглаза
static func _door_poor() -> Image:
	var i := F.blank(40, 56)
	F.plaster(i, Rect2i(3, 6, 34, 46), Color("c79a6a"), 21)
	F.plank(i, Rect2i(5, 9, 30, 5), F.tone(BEAM, 0.05), true)
	F.box(i, 9, 14, 22, 37, INK)
	for k in 4:
		F.plank(i, Rect2i(10 + k * 5, 15, 5, 36), F.tone(Color("8a5a38"), [0.05, -0.08, 0.1, -0.04][k]))
	for y in [21, 41]:
		F.plank(i, Rect2i(10, y, 20, 3), F.tone(BEAM, 0.15), true)
	F.ell(i, 27, 32, 2, 2, Color("6a6472"))
	F.ell(i, 27, 32, 1, 1, INK)
	for k in 4:
		F.line(i, Vector2(33, 15 + k * 3), Vector2(35 - k % 2 * 3, 19 + k * 3), 2, RED if k % 2 else Color("d8542f"))
	_stone(i, 40)
	return i


# портал богача: синяя глазурь, две резные створки, золотые кольца
static func _door_rich() -> Image:
	var i := F.blank(56, 70)
	F.box(i, 2, 4, 52, 62, F.tone(BLUE, -0.25))
	F.girih(i, Rect2i(3, 5, 50, 60), 12, F.tone(BLUE, -0.2), Color("4fb4cf"), GOLD)
	F.box(i, 2, 3, 52, 1, IVORY)
	F.box(i, 2, 65, 52, 1, F.tone(BLUE, -0.6))
	F.arch(i, 27, 15, 48, 17, TEAL, 1, 5)
	for s: int in [-1, 1]:
		F.ell(i, 27 + s * 5, 46, 2.6, 2.6, GOLD)
		F.ell(i, 27 + s * 5, 46, 1.2, 1.2, INK)
	for k in 7:
		F.box(i, 4 + k * 7, 0, 5, 3, F.tone(TEAL, 0.1))
		F.box(i, 4 + k * 7, 0, 5, 1, IVORY)
	F.plank(i, Rect2i(0, 65, 56, 5), Color("c9bda8"), true)
	F.box(i, 6, 65, 44, 1, IVORY)
	return i


# чайхана: дверь настежь, внутри тёплый свет, над ней чайник
static func _door_tea() -> Image:
	var i := F.blank(52, 68)
	F.plaster(i, Rect2i(4, 18, 44, 46), Color("d9b583"), 33)
	F.box(i, 11, 24, 30, 40, F.tone(WOOD, 0.1))
	F.box(i, 13, 26, 26, 38, Color("ffb95a"))
	F.box(i, 13, 26, 26, 12, Color("e8873a"))
	F.box(i, 17, 42, 18, 12, Color("ffd98a"))
	for k in 6:
		# занавеска из бус
		for y in 14 + (k * 5) % 7:
			if y % 3 != 2:
				F.px(i, 14 + k * 5, 26 + y, [RED, TEAL, GOLD][(k + y / 3) % 3])
	F.plank(i, Rect2i(2, 20, 48, 4), F.tone(WOOD, 0.15), true)
	# вывеска
	F.box(i, 15, 1, 22, 17, F.tone(BEAM, -0.1))
	F.box(i, 16, 2, 20, 15, F.tone(TEAL, -0.25))
	F.lathe(i, 25, 4, [0.8, 1.5, 3.0, 4.6, 5.4, 5.6, 5.0, 3.6], IVORY, 1.0)
	F.line(i, Vector2(31, 9), Vector2(34, 5), 1, IVORY)
	F.box(i, 18, 7, 2, 1, IVORY)
	F.box(i, 18, 7, 1, 4, IVORY)
	F.box(i, 18, 10, 2, 1, IVORY)
	F.box(i, 22, 13, 8, 1, GOLD)
	for x: int in [17, 34]:
		F.box(i, x, 18, 1, 3, GOLD)
	F.plank(i, Rect2i(4, 63, 44, 5), Color("a99a86"), true)
	return i


# баня: низкая арка под куполом, за ней пар
static func _door_bath() -> Image:
	var i := F.blank(52, 70)
	F.ell(i, 25.5, 22, 22, 19, F.tone(TEAL, -0.3))
	F.ell(i, 25.5, 22, 20, 17, TEAL)
	F.ell(i, 20, 16, 8, 8, F.tone(TEAL, 0.25))
	for k in range(-3, 4):
		F.line(i, Vector2(25.5, 4), Vector2(25.5 + k * 7, 24), 1, F.tone(TEAL, -0.35))
	F.box(i, 24, 0, 3, 5, GOLD)
	F.plaster(i, Rect2i(3, 23, 46, 43), Color("cdbb9e"), 41)
	F.box(i, 3, 23, 46, 3, F.tone(BLUE, 0.1))
	F.box(i, 3, 23, 46, 1, IVORY)
	F.arch(i, 25, 32, 34, 11, BLUE, 1, 9)
	for y in range(36, 65):
		var w := F.keel(y - 32, 12, 11) - 1
		F.box(i, 25 - w, y, w * 2 + 1, 1, Color("3c5568").lerp(Color("a9c6cc"), float(y - 36) / 30.0))
	for k in 5:
		F.ell(i, 18 + k * 4, 58 - (k * 7) % 11, 4, 3, Color("cfe2e2"))
	F.plank(i, Rect2i(1, 65, 50, 5), Color("b5ab9c"), true)
	return i


# ---------- мебель ----------

# резной шкаф-жавон. frame 1 — дверца приоткрыта, видны глаза
static func _cupboard(frame: int) -> Image:
	var i := F.blank(42, 66)
	var c := Color("8a4f30")
	F.box(i, 1, 4, 40, 58, F.tone(c, -0.1))
	F.plank(i, Rect2i(0, 0, 42, 5), F.tone(c, 0.2), true)
	F.box(i, 2, 5, 38, 2, F.tone(TEAL, -0.1))
	for k in 9:
		F.box(i, 4 + k * 4, 5, 2, 2, GOLD)
	for s in 2:
		var x := 3 + s * 18
		F.plank(i, Rect2i(x, 9, 17, 49), c)
		F.box(i, x + 2, 12, 13, 19, F.tone(c, -0.35))
		F.box(i, x + 3, 13, 11, 17, F.tone(c, 0.1))
		F.box(i, x + 2, 35, 13, 19, F.tone(c, -0.35))
		F.box(i, x + 3, 36, 11, 17, F.tone(c, 0.1))
		for q: int in [21, 44]:
			for j in range(-5, 6):
				for u in range(-4, 5):
					var k := F.star(u, j)
					if k < 5.0:
						F.px(i, x + 8 + u, q + j, GOLD if k > 3.6 else TEAL)
	F.box(i, 20, 9, 2, 49, INK)
	F.box(i, 17, 31, 2, 5, GOLD)
	F.box(i, 23, 31, 2, 5, GOLD)
	for x: int in [2, 35]:
		F.box(i, x, 62, 5, 4, F.tone(c, -0.3))
	if frame == 1:
		F.box(i, 17, 10, 8, 47, Color("120c16"))
		F.box(i, 18, 25, 2, 2, Color("fff3c8"))
		F.box(i, 22, 25, 2, 2, Color("fff3c8"))
	return i


# топчан: низкий помост с ковром и валиками. frame 1 — из-под него смотрят глаза
static func _topchan(frame: int) -> Image:
	var i := F.blank(84, 50)
	F.box(i, 3, 30, 78, 18, Color("120c16"))
	for x: int in [2, 27, 52, 77]:
		F.lathe(i, x + 2, 28, [2.4, 2.0, 1.6, 1.6, 2.2, 2.6, 2.6, 2.2, 1.7, 1.7, 1.8, 2.0, 2.2, 2.3, 2.4, 2.4, 2.6, 2.6, 2.6, 2.8], WOOD)
	F.plank(i, Rect2i(0, 26, 84, 6), F.tone(WOOD, 0.12), true)
	# задняя резная спинка
	F.plank(i, Rect2i(0, 0, 84, 3), F.tone(WOOD, 0.15), true)
	for k in 14:
		F.box(i, 2 + k * 6, 3, 2, 7, F.tone(WOOD, -0.05))
	F.box(i, 1, 9, 82, 17, F.tone(RED, -0.1))
	F.box(i, 3, 10, 78, 14, RED)
	F.box(i, 5, 12, 74, 10, F.tone(BLUE, -0.2))
	for k in 9:
		for j in range(-3, 4):
			var r := 3 - absi(j)
			F.box(i, 10 + k * 8 - r, 17 + j, r * 2 + 1, 1, GOLD if r < 2 else F.tone(RED, 0.2))
	F.box(i, 1, 24, 82, 2, IVORY)
	for k in 27:
		F.px(i, 2 + k * 3, 26, IVORY)
	for x: int in [5, 74]:
		F.ell(i, x, 17, 4, 7, F.tone(TEAL, -0.2))
		F.ell(i, x - 0.5, 16.4, 3, 6, TEAL)
		F.box(i, x - 3, 16, 7, 2, GOLD)
	if frame == 1:
		F.box(i, 38, 38, 2, 2, Color("fff3c8"))
		F.box(i, 43, 38, 2, 2, Color("fff3c8"))
	return i


# столик на помосте: чайник, пиалы, лепёшка
static func _tray() -> Image:
	var i := F.blank(34, 20)
	F.box(i, 4, 12, 3, 7, BEAM)
	F.box(i, 27, 12, 3, 7, BEAM)
	F.ell(i, 16.5, 10, 16, 5, F.tone(BEAM, 0.1))
	F.ell(i, 16.5, 8.6, 16, 5, Color("c98e55"))
	F.lathe(i, 16, 1, [0.8, 1.6, 2.8, 3.6, 3.8, 3.4, 2.6], Color("2f6fb0"), 1.0)
	F.line(i, Vector2(20, 5), Vector2(23, 3), 1, Color("2f6fb0"))
	for x: int in [7, 26]:
		F.ell(i, x, 8, 2.6, 1.5, IVORY)
		F.px(i, x, 8, Color("9b6a2c"))
	F.ell(i, 12, 11, 4, 1.8, Color("d99a4c"))
	return i


# курпача с подушкой
static func _bed(frame: int) -> Image:
	var i := F.blank(66, 32)
	var c: Color = DYES[frame % 5]
	F.box(i, 1, 9, 64, 22, F.tone(c, -0.5))
	Things._quilt(i, Rect2i(1, 7, 64, 22), F.tone(c, -0.1), 3)
	for k in 5:
		F.box(i, 2, 10 + k * 4, 62, 1, F.tone(c, 0.12 if k % 2 else -0.22))
	# подушка шире головы и лежит по середине постели
	F.ell(i, 15, 17, 12.5, 10, F.tone(IVORY, -0.3))
	F.ell(i, 14.5, 16, 12, 9, IVORY)
	F.box(i, 5, 10, 18, 1, F.tone(RED, 0.1))
	F.box(i, 5, 22, 18, 1, F.tone(RED, 0.1))
	return i


# одеяло поверх спящего
static func _blanket(frame: int) -> Image:
	var i := F.blank(46, 24)
	var c: Color = DYES[(frame + 2) % 5]
	for x in 46:
		var hump := int(5.0 * sin(x / 45.0 * PI))
		F.box(i, x, 6 - hump, 1, 17 + hump, F.tone(c, 0.12 - x * 0.006))
		if x % 9 < 2:
			F.box(i, x, 7 - hump, 1, 15 + hump, F.tone(GOLD, -0.1 - x * 0.004))
	F.box(i, 0, 2, 4, 20, F.tone(IVORY, -0.05))
	F.box(i, 0, 21, 46, 2, F.tone(c, -0.4))
	return i


# глиняная печь у стены: зев с углями, вытяжка вверх
static func _hearth(frame: int) -> Image:
	var i := F.blank(48, 74)
	for y in 38:
		var w := 9 + int(13.0 * pow(y / 38.0, 1.6))
		F.box(i, 24 - w, y, w * 2, 1, F.tone(CLAY, 0.1 - y * 0.004))
		F.box(i, 24 - w, y, 2, 1, F.tone(CLAY, 0.35))
		F.box(i, 24 + w - 3, y, 3, 1, F.tone(CLAY, -0.3))
	F.box(i, 0, 37, 48, 4, F.tone(CLAY, 0.25))
	F.box(i, 0, 41, 48, 1, F.tone(CLAY, -0.4))
	F.plaster(i, Rect2i(1, 41, 46, 33), CLAY, 57)
	for y in range(46, 72):
		var w := F.keel(y - 46, 10, 13)
		F.box(i, 24 - w, y, w * 2, 1, Color("241018"))
	for k in 9:
		F.box(i, 13 + k * 2 + (k + frame) % 2, 67 + (k * 5) % 3, 4, 3, [Color("e0672a"), Color("ffb648"), Color("8a2a1c")][(k + frame) % 3])
	for k in 4:
		var hh := 5 + (k * 5 + frame * 3) % 8
		F.box(i, 16 + k * 5, 68 - hh, 2, hh, Color("ffcf6a") if k % 2 else Color("ff8a3a"))
	F.box(i, 8, 71, 32, 3, F.tone(CLAY, 0.2))
	# горшок на полке
	F.lathe(i, 38, 29, [2, 1.6, 3.0, 4.2, 4.6, 4.2, 3.2, 2.6], Color("2e8a8a"))
	return i


static func _samovar() -> Image:
	var i := F.blank(38, 56)
	F.plank(i, Rect2i(2, 36, 34, 5), F.tone(WOOD, 0.1), true)
	for x: int in [4, 30]:
		F.box(i, x, 41, 4, 14, F.tone(BEAM, -0.1))
	F.lathe(i, 18, 2, F.curve([[0, 1.4], [3, 3.6], [6, 3.0], [9, 7.4], [16, 10.4], [24, 8.0], [28, 4.6], [31, 6.0], [35, 7.6]]), Color("d9962e"), 1.0)
	F.box(i, 5, 12, 3, 6, F.tone(GOLD, -0.2))
	F.box(i, 29, 12, 3, 6, F.tone(GOLD, -0.2))
	F.box(i, 17, 24, 3, 5, INK)
	F.box(i, 16, 23, 5, 2, GOLD)
	F.ell(i, 31, 35, 3, 1.6, IVORY)
	F.ell(i, 6, 35, 3, 1.6, IVORY)
	return i


# полка-ниша с посудой на стене
static func _shelf(frame: int) -> Image:
	var i := F.blank(48, 30)
	F.box(i, 0, 0, 48, 28, F.tone(BEAM, -0.35))
	F.box(i, 2, 2, 44, 24, Color("2a1820"))
	F.plank(i, Rect2i(0, 13, 48, 3), WOOD, true)
	F.plank(i, Rect2i(0, 26, 48, 4), F.tone(WOOD, 0.1), true)
	for k in 5:
		var c: Color = [Color("2e8a8a"), Color("b65b37"), Color("4569a4"), IVORY, Color("c08a34")][(k + frame) % 5]
		if (k + frame) % 3 == 0:
			F.ell(i, 7 + k * 9, 8, 4.2, 4.2, c)
			F.ell(i, 7 + k * 9, 8, 2.2, 2.2, F.tone(c, 0.35))
		else:
			F.lathe(i, 7 + k * 9, 5, [1.2, 1.0, 2.4, 3.2, 3.4, 3.0, 2.4, 2.0], c)
		F.lathe(i, 7 + k * 9, 19, [2.8, 2.8, 2.6, 2.4, 2.0, 1.6, 1.6], F.tone(c, -0.1))
	return i


# решётчатое окно. frame 1 — день
static func _window(frame: int) -> Image:
	var i := F.blank(38, 42)
	F.arch(i, 18, 5, 34, 13, TEAL, 0, 2)
	var glow := Color("ffe9a8") if frame == 1 else Color("35508a")
	for y in range(8, 38):
		var w := F.keel(y - 5, 14, 13) - 2
		for x in range(-w, w + 1):
			if i.get_pixel(18 + x, y).get_luminance() < 0.2:
				i.set_pixel(18 + x, y, glow)
	return i


# коврик, под который можно заглянуть. frame 1 — отвёрнут, 2 — отвёрнут, под ним пустая ямка
static func _rug(frame: int) -> Image:
	var i := F.blank(58, 34)
	if frame > 0:
		F.box(i, 5, 8, 26, 20, Color("3a2430"))
		F.box(i, 6, 9, 24, 18, Color("160d14"))
		F.box(i, 5, 7, 26, 1, F.tone(WOOD, 0.2))
		if frame == 1:
			for k in 7:
				F.ell(i, 11 + k * 2 + k % 2, 20 - (k * 3) % 5, 2.4, 1.6, GOLD)
				F.px(i, 10 + k * 2, 19 - (k * 3) % 5, IVORY)
	var x0 := 0 if frame == 0 else 28
	F.box(i, x0 + 2, 2, 54 - x0, 30, F.tone(RED, -0.15))
	F.box(i, x0 + 4, 4, 50 - x0, 26, F.tone(BLUE, -0.15))
	F.box(i, x0 + 6, 6, 46 - x0, 22, RED)
	for k in (4 if frame == 0 else 2):
		for j in range(-6, 7):
			var r := 6 - absi(j)
			F.box(i, x0 + 12 + k * 11 - r / 2, 17 + j, r + 1, 1, GOLD if r > 3 else TEAL)
	for k in 15:
		if x0 == 0:
			F.box(i, 0, 3 + k * 2, 2, 1, IVORY)
		F.box(i, 56, 3 + k * 2, 2, 1, IVORY)
	if x0 > 0:
		F.box(i, 28, 1, 5, 32, F.tone(RED, 0.3))
		F.box(i, 33, 2, 2, 30, F.tone(RED, -0.5))
	return i


static func _dust() -> Image:
	var i := F.blank(30, 12)
	for k in 26:
		F.box(i, int(F.h(k, 1, 71) * 26), int(F.h(k, 2, 71) * 10), 2 + k % 3, 1, Color(0.12, 0.07, 0.1, 0.5))
	return i


# рассохшаяся половица: темнее соседних, с приподнятым краем
static func _board() -> Image:
	var i := F.blank(34, 14)
	F.box(i, 0, 3, 34, 10, Color("3a2028"))
	F.plank(i, Rect2i(1, 2, 32, 9), Color("7a4a34"), true)
	F.box(i, 1, 2, 32, 1, F.tone(Color("c98e55"), 0.1))
	F.line(i, Vector2(9, 5), Vector2(22, 7), 1, Color("2a1620"))
	for x: int in [3, 29]:
		F.px(i, x, 5, Color("c9c2b8"))
		F.px(i, x, 8, Color("c9c2b8"))
	return i


# восьмигранный бассейн бани
static func _pool() -> Image:
	var i := F.blank(176, 104)
	for y in 104:
		var cut := maxi(0, 26 - mini(y, 95 - y)) if y < 96 else maxi(0, 26 - (95 - y))
		cut = clampi(cut, 0, 30)
		F.box(i, cut, y, 176 - cut * 2, 1, F.tone(Color("b9c9c8"), 0.1) if y < 94 else F.tone(Color("7f979c"), -0.2))
	for y in range(8, 90):
		var cut := 9 + maxi(0, 24 - mini(y - 8, 89 - y))
		var c := Color("2a8fa0").lerp(Color("46b8bd"), y / 104.0)
		if y < 16:
			c = Color("1c5a70")
		F.box(i, cut, y, 176 - cut * 2, 1, c)
		if y % 11 == 5:
			for k in 9:
				var u := cut + 6 + int(F.h(k, y, 77) * (150 - cut * 2))
				F.box(i, u, y, 8 + k % 5, 1, Color("8fe0dc"))
	for k in 22:
		var x := 12 + k * 7
		if x > 28 and x < 148:
			F.box(i, x, 3, 4, 3, BLUE if k % 2 else TEAL)
			F.box(i, x, 95, 4, 4, BLUE if k % 2 else TEAL)
	return i


# хауз в саду богача
static func _hauz() -> Image:
	var i := F.blank(112, 62)
	F.box(i, 0, 0, 112, 58, Color("c9bda8"))
	F.box(i, 0, 0, 112, 1, IVORY)
	F.box(i, 0, 58, 112, 4, Color("7d6f62"))
	F.box(i, 6, 6, 100, 46, Color("1c4a62"))
	F.box(i, 6, 12, 100, 40, Color("2a7f96"))
	for k in 16:
		F.box(i, 10 + int(F.h(k, 1, 79) * 82), 14 + int(F.h(k, 2, 79) * 34), 6 + k % 6, 1, Color("7fd0d6"))
	for k in 3:
		F.ell(i, 24 + k * 30, 26 + (k * 13) % 18, 6, 3, Color("4a8f3e"))
		F.ell(i, 24 + k * 30, 24 + (k * 13) % 18, 2.6, 2, Color("f0a8c0"))
	for k in 14:
		F.box(i, 3 + k * 8, 2, 4, 2, BLUE if k % 2 else TEAL)
	return i


static func _bench() -> Image:
	var i := F.blank(70, 30)
	F.box(i, 0, 5, 70, 9, Color("c9bda8"))
	F.box(i, 0, 5, 70, 1, IVORY)
	F.box(i, 2, 14, 66, 14, Color("8f8376"))
	F.girih(i, Rect2i(3, 16, 64, 9), 9, F.tone(BLUE, -0.1), TEAL, GOLD)
	return i


# узелок с одеждой купальщика
static func _bundle(frame: int) -> Image:
	var i := F.blank(24, 20)
	var c: Color = DYES[frame % 5]
	F.ell(i, 11.5, 13, 11, 6, F.tone(c, -0.2))
	F.ell(i, 11, 12, 10, 5.4, c)
	F.box(i, 3, 11, 17, 2, F.tone(c, 0.25))
	F.line(i, Vector2(11, 8), Vector2(6, 2), 2, c)
	F.line(i, Vector2(11, 8), Vector2(17, 2), 2, F.tone(c, 0.2))
	F.box(i, 9, 6, 5, 3, GOLD)
	return i


# пиала для милостыни. frame 1 — в ней монеты
static func _bowl(frame: int) -> Image:
	var i := F.blank(22, 14)
	F.lathe(i, 10.5, 4, [9.6, 9.6, 9.0, 8.2, 7.0, 5.4, 4.0, 4.0], BLUE, 1.0)
	F.ell(i, 10.5, 4, 9.6, 3, IVORY)
	F.ell(i, 10.5, 4.2, 7.6, 2, F.tone(BLUE, -0.4))
	if frame == 1:
		for k in 5:
			F.ell(i, 6 + k * 2.2, 3.6 - k % 2, 2.2, 1.2, GOLD)
	return i


# дастархан на полу
static func _cloth() -> Image:
	var i := F.blank(70, 40)
	F.box(i, 0, 2, 70, 36, F.tone(TEAL, -0.2))
	F.box(i, 2, 4, 66, 32, IVORY)
	F.box(i, 4, 6, 62, 28, F.tone(IVORY, -0.08))
	for k in 11:
		F.box(i, 6 + k * 5, 7, 3, 2, RED if k % 2 else TEAL)
		F.box(i, 6 + k * 5, 31, 3, 2, TEAL if k % 2 else RED)
	for q: Vector2i in [Vector2i(16, 18), Vector2i(52, 24)]:
		F.ell(i, q.x, q.y + 1, 3.6, 2, BLUE)
		F.ell(i, q.x, q.y, 3.6, 1.8, F.tone(IVORY, 0.4))
	F.lathe(i, 42, 11, [0.8, 1.6, 3.0, 4.2, 4.6, 4.4, 3.4], Color("2f6fb0"), 1.0)
	return i


# шкатулка богача
static func _casket() -> Image:
	var i := F.blank(38, 30)
	var c := Color("5a2338")
	for y in 12:
		var inset := int(4.0 * pow(1.0 - y / 12.0, 2))
		F.box(i, inset, y, 38 - inset * 2, 1, F.tone(c, 0.3 - y * 0.02))
	F.box(i, 0, 12, 38, 18, c)
	F.girih(i, Rect2i(3, 15, 32, 11), 11, F.tone(TEAL, -0.2), TEAL, GOLD)
	for r: Rect2i in [Rect2i(0, 11, 38, 2), Rect2i(0, 27, 38, 3), Rect2i(0, 12, 3, 17), Rect2i(35, 12, 3, 17)]:
		F.box(i, r.position.x, r.position.y, r.size.x, r.size.y, GOLD)
	F.box(i, 16, 9, 7, 8, F.tone(GOLD, 0.2))
	F.box(i, 18, 12, 3, 3, INK)
	for x: int in [8, 28]:
		F.box(i, x, 5, 3, 3, Color("e0453a"))
		F.px(i, x, 5, IVORY)
	return i


# гончарный круг с недоделанным кувшином
static func _wheel() -> Image:
	var i := F.blank(44, 48)
	F.lathe(i, 21, 26, [5, 4, 3, 3, 3, 3, 3, 4, 5, 6], WOOD)
	F.ell(i, 21, 40, 18, 6, F.tone(BEAM, -0.1))
	F.ell(i, 21, 38, 18, 6, WOOD)
	F.ell(i, 21, 24, 15, 5, F.tone(BEAM, 0.05))
	F.ell(i, 21, 22.6, 15, 5, F.tone(WOOD, 0.2))
	F.lathe(i, 21, 3, F.curve([[0, 4.0], [4, 3.0], [9, 7.5], [15, 8.4], [20, 5.0]]), Color("b8764e"), 0.8)
	return i


# порог: за дверью светлее
static func _sill() -> Image:
	var i := F.blank(64, 32)
	F.plank(i, Rect2i(0, 0, 64, 32), Color("7a4c34"), true)
	F.box(i, 4, 5, 56, 22, F.tone(RED, -0.25))
	F.box(i, 7, 8, 50, 16, F.tone(GOLD, -0.35))
	F.box(i, 9, 10, 46, 12, F.tone(RED, -0.1))
	return i
