extends RefCounted
# Посуда и пустые столы (tableware.gd), нарисованные кодом: точка 1.5, свет слева сверху, как в furn_art.gd.
const F := preload("res://fine.gd")
const FurnArt := preload("res://furn_art.gd")
const RED := Color("a8283c")
const BLUE := Color("1f6f78")
const COBALT := Color("28527a")
const IVORY := Color("f4e6c0")
const TEA := Color("a86a2c")
const CRUST := Color("d89a4a")

static var _tex := {}


static func tex(name: String) -> Texture2D:
	# объёмные из Blender (tools/blender/farm_props.py); ниже рисунок кодом на случай F2
	var file := "tw_" + name
	var frame := 0
	if name == "piala_full":
		file = "tw_piala"
		frame = 1
	elif name.begins_with("lyagan_"):
		file = "tw_lyagan"
		frame = int(name.right(1))
	if load("res://props.gd").has(file):
		return load("res://pix.gd").tex(file, frame)
	if not _tex.has(name):
		_tex[name] = ImageTexture.create_from_image(_make(name))
	return _tex[name]


static func _make(name: String) -> Image:
	match name:
		"piala": return _piala(false)
		"piala_full": return _piala(true)
		"choynak": return _choynak()
		"choy": return _tin()
		"lyagan_0", "lyagan_1", "lyagan_2", "lyagan_3": return _lyagan(int(name.right(1)))
		"sham": return _candle()
		"guldon": return _vase()
		"kitob": return _book()
		"table_low": return _table_low()
		"table_long": return _table_long()
		"table_side": return _table_side()
	return F.blank(2, 2)


static func _piala(full: bool) -> Image:
	var i := F.blank(12, 9)
	F.box(i, 4, 7, 4, 2, F.tone(IVORY, -0.25))
	F.ell(i, 6, 4.5, 5.6, 3.6, IVORY)
	F.box(i, 1, 4, 10, 1, COBALT)
	F.ell(i, 6, 2.6, 5.4, 2.0, F.tone(IVORY, 0.4))
	F.ell(i, 6, 2.7, 4.2, 1.3, TEA if full else F.tone(IVORY, -0.28))
	return i


# чайник с хлопковым узором: носик влево, ручка вправо
static func _choynak() -> Image:
	var i := F.blank(20, 16)
	F.line(i, Vector2(6, 10), Vector2(1, 5), 2, F.tone(IVORY, -0.08))
	for p in [[16, 6], [18, 7], [18, 10], [16, 12]]:
		F.box(i, p[0], p[1], 2, 2, F.tone(IVORY, -0.2))
	F.box(i, 7, 14, 8, 2, F.tone(COBALT, -0.1))
	F.ell(i, 11, 10, 6.6, 5.0, IVORY)
	F.box(i, 5, 9, 12, 2, COBALT)
	for x in [7, 11, 14]:
		F.px(i, x, 8, COBALT)
		F.px(i, x + 1, 12, COBALT)
		F.px(i, x, 10, Color.WHITE)
	F.ell(i, 11, 5, 3.6, 1.6, COBALT)
	F.box(i, 10, 1, 2, 3, F.GOLD)
	F.px(i, 8, 7, Color.WHITE)
	return i


static func _tin() -> Image:
	var i := F.blank(10, 12)
	F.box(i, 1, 3, 8, 9, Color("c87840"))
	F.box(i, 1, 3, 2, 9, F.tone(Color("c87840"), 0.35))
	F.box(i, 1, 6, 8, 3, Color("3f7f4c"))
	F.box(i, 4, 7, 2, 1, F.GOLD)
	F.box(i, 0, 1, 10, 3, F.tone(Color("c87840"), 0.2))
	F.box(i, 4, 0, 2, 1, F.GOLD)
	return i


static func _lyagan(pieces: int) -> Image:
	var i := F.blank(22, 11)
	F.ell(i, 11, 7, 10.8, 3.8, F.tone(IVORY, -0.2))
	F.ell(i, 11, 6.2, 10.8, 3.6, COBALT)
	F.ell(i, 11, 6.2, 8.8, 2.8, IVORY)
	if pieces > 0:
		var w: float = 2.6 * pieces
		F.ell(i, 11, 4.8, w, 3.0, F.tone(CRUST, -0.2))
		F.ell(i, 11, 4.2, w, 2.8, CRUST)
		F.ell(i, 11, 4.2, w * 0.45, 1.3, F.tone(CRUST, 0.3))
		F.px(i, 11, 4, F.tone(CRUST, -0.3))
	return i


static func _candle() -> Image:
	var i := F.blank(10, 14)
	F.ell(i, 5, 11.5, 4.6, 2.0, Color("c87840"))
	F.box(i, 3, 4, 4, 7, IVORY)
	F.box(i, 3, 4, 1, 7, Color.WHITE)
	F.box(i, 6, 4, 1, 7, F.tone(IVORY, -0.22))
	F.box(i, 4, 3, 1, 1, Color("2a1a16"))
	return i


static func _vase() -> Image:
	var i := F.blank(14, 20)
	for s in [[4, 5, 6, 12], [9, 2, 8, 12], [11, 7, 8, 12]]:
		F.line(i, Vector2(s[0], s[1] + 2), Vector2(s[2], s[3]), 1, Color("3f7f4c"))
	for p in [[4, 5, RED], [9, 2, Color("e8a03c")], [11, 7, RED]]:
		F.ell(i, p[0], p[1], 2.0, 2.4, p[2])
		F.px(i, p[0] - 1, p[1] - 2, F.tone(p[2], 0.35))
	F.ell(i, 7, 15, 4.6, 4.4, BLUE)
	F.box(i, 5, 10, 4, 3, BLUE)
	F.box(i, 4, 10, 6, 1, F.GOLD)
	F.box(i, 3, 15, 8, 1, F.GOLD)
	F.px(i, 5, 13, F.tone(BLUE, 0.5))
	return i


static func _book() -> Image:
	var i := F.blank(16, 9)
	F.box(i, 1, 2, 14, 6, Color("5c2a24"))
	F.box(i, 2, 6, 13, 2, IVORY)
	F.box(i, 1, 1, 14, 5, RED)
	F.box(i, 1, 1, 14, 1, F.tone(RED, 0.35))
	for p in [[2, 2], [12, 2], [2, 4], [12, 4]]:
		F.box(i, p[0], p[1], 2, 1, F.GOLD)
	F.ell(i, 8, 3.4, 2.4, 1.4, F.GOLD)
	return i


# ---- столы без нарисованной посуды: всё, что на них, ставит вор
static func _table_low() -> Image:
	var i := F.blank(42, 28)
	FurnArt._legs(i, [5, 34], 18, 9)
	F.ell(i, 21, 15, 19, 7.4, F.tone(F.WOOD, -0.22))
	F.ell(i, 21, 13.4, 19, 7.0, F.tone(F.WOOD, 0.14))
	F.ell(i, 21, 13.4, 15, 5.2, F.tone(F.WOOD, -0.04))
	F.ell(i, 21, 13.4, 13.8, 4.5, F.tone(F.WOOD, 0.14))
	return i


static func _table_long() -> Image:
	var i := F.blank(44, 32)
	FurnArt._legs(i, [4, 37], 16, 15)
	F.box(i, 7, 17, 30, 5, F.tone(F.WOOD, -0.18))
	for x in range(9, 36, 5):
		F.ell(i, x, 19.4, 1.8, 1.8, F.GOLD)
	FurnArt._top(i, 1, 9, 42, 8)
	F.box(i, 15, 8, 14, 10, RED)
	F.box(i, 15, 17, 14, 1, F.GOLD)
	F.box(i, 17, 9, 10, 1, F.GOLD)
	return i


static func _table_side() -> Image:
	var i := F.blank(24, 54)
	FurnArt._legs(i, [2, 19], 38, 15)
	F.box(i, 1, 6, 22, 34, F.tone(F.WOOD, 0.12))
	F.box(i, 1, 6, 22, 1, F.tone(F.WOOD, 0.4))
	F.box(i, 1, 6, 1, 34, F.tone(F.WOOD, 0.3))
	F.box(i, 22, 6, 1, 34, F.tone(F.WOOD, -0.25))
	F.box(i, 1, 40, 22, 5, F.tone(F.WOOD, -0.18))
	for x in [6, 12, 18]:
		F.ell(i, x, 42.4, 1.6, 1.6, F.GOLD)
	F.box(i, 7, 6, 10, 34, RED)
	F.box(i, 7, 6, 1, 34, F.GOLD)
	F.box(i, 16, 6, 1, 34, F.GOLD)
	return i
