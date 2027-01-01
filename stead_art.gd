extends RefCounted
# Картинки хозяйства: горн, наковальня, казан на очаге, тандыр, ларь, грядка, кормушка, полка. Точка та же, что у blocks.gd.
const F := preload("res://fine.gd")
const Props := preload("res://props.gd")
const K := 1.5
const CLAY := Color("c9925f")
const BRICK := Color("c9793f")
const STONE := Color("98a0ac")
const IRON := Color("5f6878")


static func thing(kind: String) -> Image:
	match kind:
		"horn": return _horn()
		"anvil": return _anvil()
		"kazan": return _kazan()
		"tandir": return _tandir()
		"larder": return _larder()
		"trough": return _trough()
		"trophy": return _shelf()
		"rack": return _rack()
		"armor": return _stand()
		"master": return _master()
	return null


# кирпичный горн с вытяжкой и мехами сбоку
static func _horn() -> Image:
	var i := F.blank(40, 58)
	for y in range(2, 56):                       # труба сужается кверху
		var w := 7 if y < 14 else (7 + (y - 14) if y < 24 else 17)
		for x in range(20 - w, 20 + w):
			var row := y / 4
			var n := F.h((x + row % 2 * 4) / 7, row, 3)
			var edge := absf(x - 19.5) / float(w)
			F.px(i, x, y, F.tone(BRICK, (n - 0.5) * 0.2 - edge * edge * 0.2 - (0.22 if y % 4 == 0 else 0.0) + (0.08 if x < 18 else 0.0)))
	F.box(i, 12, 2, 16, 3, F.tone(STONE, 0.05))
	F.box(i, 12, 2, 16, 1, F.tone(STONE, 0.3))
	F.box(i, 2, 36, 36, 3, F.tone(STONE, 0.12))  # каменный под
	F.box(i, 2, 36, 36, 1, F.tone(STONE, 0.34))
	F.ell(i, 20, 34, 10, 9, F.INK)
	F.box(i, 10, 34, 20, 3, F.INK)
	for k in 9:                                  # угли
		F.ell(i, 12.5 + k * 1.9, 35.0 + (k % 2), 1.7, 1.4, [Color("e8642c"), Color("ffb040"), Color("a83820")][k % 3])
	F.box(i, 8, 43, 24, 12, F.tone(BRICK, -0.42))
	F.box(i, 9, 44, 22, 11, F.INK)
	for k in 7:                                  # поленья внизу
		F.ell(i, 12 + k * 3, 52 - (k % 2) * 4, 2.4, 2.2, F.tone(F.WOOD, 0.02))
		F.ell(i, 12 + k * 3, 52 - (k % 2) * 4, 1.2, 1.0, F.tone(Color("dcb080"), 0.0))
	return i


static func _anvil() -> Image:
	var i := F.blank(36, 32)
	F.box(i, 9, 18, 18, 12, F.tone(F.WOOD, -0.16))      # колода
	for x in [9, 13, 18, 23]:
		F.box(i, x, 18, 1, 12, F.tone(F.WOOD, -0.36))
	F.box(i, 9, 21, 18, 2, IRON)
	F.box(i, 9, 21, 18, 1, F.tone(IRON, 0.3))
	F.box(i, 13, 13, 10, 5, F.tone(IRON, -0.12))
	F.box(i, 8, 7, 20, 6, IRON)
	F.box(i, 8, 7, 20, 2, F.tone(IRON, 0.42))
	F.box(i, 8, 7, 20, 1, F.tone(IRON, 0.62))
	for k in 7:                                         # рог
		F.box(i, 7 - k, 7, 1, 5 - k * 2 / 3, F.tone(IRON, 0.2 - 0.03 * k))
	F.box(i, 28, 8, 4, 4, F.tone(IRON, -0.08))
	return i


static func _kazan() -> Image:
	var i := F.blank(38, 40)
	for y in range(20, 38):                             # глиняный очаг
		var w := 16.0 - 0.012 * pow(y - 34.0, 2.0)
		for x in range(int(19 - w), int(19 + w)):
			var e := absf(x - 19.0) / w
			F.px(i, x, y, F.tone(CLAY, 0.06 - e * e * 0.26 - 0.2 * (y - 20) / 18.0 + (F.h(x / 2, y / 2, 4) - 0.5) * 0.12))
	F.ell(i, 19, 33, 7, 6, F.INK)
	F.box(i, 12, 33, 14, 5, F.INK)
	F.ell(i, 19, 20, 16, 9, F.tone(IRON, -0.36))        # чугунный котёл
	F.ell(i, 19, 18, 16, 6.4, F.tone(IRON, 0.02))
	F.ell(i, 19, 18, 14, 5.2, F.INK)
	F.ell(i, 19, 18.6, 12.6, 4.2, Color("d89a3c"))      # плов
	for k in 26:
		var a := k * 2.4
		var r := sqrt(k / 26.0)
		F.px(i, int(19 + cos(a) * 11.0 * r), int(18.6 + sin(a) * 3.4 * r), [Color("f4d48a"), Color("e87828"), Color("f8e6b0"), Color("7a3a20")][k % 4])
	for s in [-1, 1]:
		F.box(i, 19 + s * 17 - 1, 16, 3, 4, F.tone(IRON, -0.1))
	return i


static func _tandir() -> Image:
	var i := F.blank(40, 46)
	for y in range(9, 44):
		var t := (y - 9) / 35.0
		var w := 9.0 + 10.0 * sin(minf(1.0, t * 1.1) * PI * 0.5)
		for x in range(int(20 - w), int(20 + w)):
			var e := (x - 17.0) / w
			F.px(i, x, y, F.tone(CLAY, 0.16 - e * e * 0.3 - 0.12 * t + (F.h(x / 2, y / 2, 8) - 0.5) * 0.14))
	for k in 5:
		F.line(i, Vector2(8 + k * 5, 24 + (k * 7) % 13), Vector2(11 + k * 5, 25 + (k * 7) % 13), 1, F.tone(Color("e6c88a"), -0.04))
	F.ell(i, 20, 11, 11, 5.2, F.tone(CLAY, 0.24))
	F.ell(i, 20, 11, 8.6, 3.8, Color("3a1c10"))
	F.ell(i, 20, 12.2, 6.4, 2.4, Color("c8541c"))
	F.ell(i, 20, 38, 4.4, 4.2, Color("2a1410"))         # поддувало
	F.ell(i, 20, 39.4, 2.6, 2.0, Color("e8742c"))
	return i


static func _larder() -> Image:
	var i := F.blank(38, 40)
	F.box(i, 3, 16, 32, 22, F.tone(F.WOOD, -0.06))
	for x in [3, 11, 19, 27]:
		F.box(i, x, 16, 1, 22, F.tone(F.WOOD, -0.32))
	F.box(i, 3, 14, 32, 3, F.tone(F.WOOD, 0.22))
	F.box(i, 3, 14, 32, 1, F.tone(F.WOOD, 0.42))
	F.box(i, 3, 34, 32, 2, F.tone(F.BEAM, -0.05))
	F.ell(i, 11, 11, 7.0, 6.4, Color("cbb08a"))         # мешок муки
	F.ell(i, 9.6, 9, 3.6, 3.0, Color("e6d2ac"))
	F.box(i, 9, 3, 5, 3, Color("a88a60"))
	for k in 4:                                         # морковь и лук торчат
		F.ell(i, 20 + k * 3.4, 12.2 - (k % 2) * 2, 2.3, 2.4, [Color("f08a30"), Color("d8b070"), Color("f0a040"), Color("c04a5a")][k])
		F.box(i, 20 + int(k * 3.4), 6 - (k % 2) * 2, 1, 4, Color("5a9a48"))
	F.box(i, 15, 22, 9, 6, Color("efe2c0"))
	F.box(i, 17, 24, 5, 1, Color("8a6a4a"))
	return i


static func _trough() -> Image:
	var i := F.blank(58, 34)
	for x in [5, 48]:
		F.box(i, x, 17, 4, 15, F.tone(F.WOOD, -0.26))
	F.box(i, 2, 15, 54, 11, F.tone(F.WOOD, -0.04))
	F.box(i, 2, 15, 54, 1, F.tone(F.WOOD, 0.36))
	F.box(i, 2, 20, 54, 1, F.tone(F.WOOD, -0.26))
	for k in 30:                                        # сено
		var at := Vector2(4 + F.h(k, 1, 6) * 48, 7 + F.h(k, 2, 6) * 8)
		F.line(i, at, at + Vector2(5 - (k % 3) * 4, -3), 1, F.tone(Color("d8b850"), 0.12 - 0.08 * (k % 4)))
	for x in range(4, 54):
		F.box(i, x, 12 + int(F.h(x, 3, 2) * 3), 1, 3, F.tone(Color("c8a444"), 0.06 - 0.12 * F.h(x, 5, 2)))
	return i


# стойка: два бруса, оружие вешает stead.gd
static func _rack() -> Image:
	var i := F.blank(36, 46)
	for x in [2, 30]:
		F.box(i, x, 2, 4, 42, F.tone(F.WOOD, -0.18))
		F.box(i, x, 2, 1, 42, F.tone(F.WOOD, 0.18))
	F.box(i, 6, 8, 24, 30, Color(0.12, 0.07, 0.08, 0.5))
	for y in [7, 32]:
		F.box(i, 0, y, 36, 4, F.tone(F.WOOD, 0.04))
		F.box(i, 0, y, 36, 1, F.tone(F.WOOD, 0.34))
	for x in range(6, 32, 6):
		F.box(i, x, 11, 2, 2, F.GOLD)
	F.box(i, 0, 41, 36, 4, F.tone(F.BEAM, -0.05))
	return i


# вешалка-крест с круглой подставкой
static func _stand() -> Image:
	var i := F.blank(34, 46)
	F.ell(i, 17, 41, 12, 4, F.tone(F.WOOD, -0.2))
	F.ell(i, 17, 40, 12, 3.4, F.tone(F.WOOD, 0.06))
	F.box(i, 15, 4, 4, 37, F.tone(F.WOOD, -0.1))
	F.box(i, 15, 4, 1, 37, F.tone(F.WOOD, 0.2))
	F.box(i, 4, 10, 26, 3, F.tone(F.WOOD, 0.1))
	F.box(i, 4, 10, 26, 1, F.tone(F.WOOD, 0.34))
	return i


# верстак мастера: инструмент, баночки, чертёж
static func _master() -> Image:
	var i := F.blank(38, 34)
	for x in [3, 31]:
		F.box(i, x, 16, 4, 17, F.tone(F.WOOD, -0.26))
	F.box(i, 1, 12, 36, 5, F.tone(F.WOOD, 0.06))
	F.box(i, 1, 12, 36, 1, F.tone(F.WOOD, 0.36))
	F.box(i, 7, 17, 24, 11, F.tone(F.WOOD, -0.1))
	F.box(i, 7, 22, 24, 1, F.tone(F.WOOD, -0.34))
	F.box(i, 17, 19, 4, 1, F.GOLD)
	F.box(i, 17, 25, 4, 1, F.GOLD)
	F.box(i, 5, 9, 12, 3, Color("efe2c0"))
	F.box(i, 7, 10, 7, 1, Color("8a5a4a"))
	F.box(i, 25, 6, 4, 6, Color("2f8f9a"))
	F.box(i, 25, 6, 4, 1, Color("8fe0d8"))
	F.box(i, 31, 8, 3, 4, Color("a8283c"))
	F.line(i, Vector2(19, 11), Vector2(24, 8), 1, Color("c0cad8"))
	return i


static func _shelf() -> Image:
	var i := F.blank(34, 58)
	F.box(i, 1, 2, 32, 54, F.tone(F.WOOD, -0.42))
	for x in range(4, 30, 4):
		F.box(i, x, 5, 1, 48, F.tone(F.WOOD, -0.5))
	F.box(i, 1, 2, 3, 54, F.tone(F.WOOD, 0.02))
	F.box(i, 30, 2, 3, 54, F.tone(F.WOOD, -0.1))
	F.box(i, 0, 0, 34, 4, F.tone(F.WOOD, 0.14))
	F.box(i, 0, 0, 34, 1, F.GOLD)
	for y in [20, 36, 51]:
		F.box(i, 1, y, 32, 3, F.tone(F.WOOD, 0.12))
		F.box(i, 1, y, 32, 1, F.GOLD)
	for k in 5:
		F.box(i, 5 + k * 6, 1, 2, 2, Color("2f8f9a"))
	return i


# вспаханная земля в дощатой рамке: сухая или политая
static func soil(wet: bool) -> Image:
	var i := F.blank(32, 32)
	var c := Color("6b4526") if not wet else Color("4a2e1c")
	for y in 32:
		for x in 32:
			var wave := sin(y * PI / 5.33)
			F.px(i, x, y, F.tone(c, wave * 0.13 + (F.h(x / 2, y, 6) - 0.5) * 0.16))
	for k in 6:
		var at := Vector2i(int(F.h(k, 1, 12) * 30), int(F.h(k, 2, 12) * 30))
		F.px(i, at.x, at.y, F.tone(c, 0.3))
		F.px(i, at.x + 1, at.y, F.tone(c, 0.2))
	F.box(i, 0, 0, 32, 2, F.tone(F.WOOD, -0.02))
	F.box(i, 0, 0, 32, 1, F.tone(F.WOOD, 0.22))
	F.box(i, 0, 30, 32, 2, F.tone(F.WOOD, -0.12))
	F.box(i, 0, 0, 2, 32, F.tone(F.WOOD, -0.06))
	F.box(i, 30, 0, 2, 32, F.tone(F.WOOD, -0.2))
	return i


# ростки морковки, лука и дыни: s — доля роста, ripe — пора собирать
static func plant(crop: String, stage: int) -> Image:
	var i := F.blank(12, 18)
	var leaf := Color("5fa04a")
	match crop:
		"bugdoy":
			var straw := Color("6fae4a").lerp(Color("e0b84a"), [0.0, 0.15, 0.55, 1.0][stage])
			for k in 3 + stage:
				var t := k - (2 + stage) * 0.5
				var tall := 3.0 + stage * 3.2
				F.line(i, Vector2(6 + t * 0.9, 16), Vector2(6 + t * 1.7, 16 - tall), 1, F.tone(straw, 0.10 - 0.12 * (k % 2)))
				if stage >= 2:
					F.box(i, int(6 + t * 1.7), int(16 - tall) - 1, 2, 4, F.tone(Color("f0cc62") if stage == 3 else Color("a8b850"), 0.10 * (k % 2)))
		"sabzi":
			if stage == 3:
				F.ell(i, 6, 14.5, 2.6, 2.4, Color("f08228"))
				F.box(i, 4, 13, 3, 1, Color("ffb060"))
			for k in 2 + stage:
				var t := (k - (1 + stage) * 0.5)
				F.line(i, Vector2(6, 13), Vector2(6 + t * 2.2, 11 - stage * 2.4 + absf(t)), 1, F.tone(leaf, 0.12 - 0.08 * (k % 2)))
				F.px(i, int(6 + t * 2.2) + 1, int(11 - stage * 2.4 + absf(t)) + 1, F.tone(leaf, 0.24))
		"turp":
			if stage == 3:
				F.ell(i, 6, 14, 3.2, 3.0, Color("e8f0d4"))
				F.ell(i, 6, 12.8, 3.0, 1.8, Color("8ec25a"))
				F.px(i, 5, 13, Color.WHITE)
			for k in 2 + stage:
				var t := (k - (1 + stage) * 0.5)
				F.line(i, Vector2(6, 12), Vector2(6 + t * 1.9, 9 - stage * 2.0 + absf(t)), 2 if stage > 1 else 1, F.tone(Color("4f9440"), 0.14 - 0.1 * (k % 2)))
		"piyoz":
			if stage == 3:
				F.ell(i, 6, 14.5, 3.0, 2.6, Color("b8485c"))
				F.box(i, 4, 13, 2, 1, Color("f0a0a8"))
			for k in 1 + stage:
				var t := (k - stage * 0.5)
				F.line(i, Vector2(6, 13), Vector2(6 + t * 2.0, 10 - stage * 2.8), 2 if stage > 1 else 1, F.tone(Color("6fb858"), 0.14 - 0.1 * (k % 2)))
		_:
			for k in 2 + stage:
				var a := k * 2.1 + 0.4
				F.ell(i, 6 + cos(a) * (1.4 + stage), 12 + sin(a) * (0.8 + stage * 0.5), 2.0 + stage * 0.3, 1.6 + stage * 0.2, F.tone(leaf, 0.1 - 0.12 * (k % 2)))
			if stage == 3:
				F.ell(i, 6, 13, 4.2, 3.6, Color("e8c840"))
				F.box(i, 5, 10, 1, 6, Color("c89a28"))
				F.box(i, 3, 11, 2, 1, Color("fff0a0"))
	return i


# ---------- живое ----------

static var cache := {}

static func _t(key: String, make: Callable) -> Texture2D:
	if not cache.has(key):
		cache[key] = ImageTexture.create_from_image(make.call())
	return cache[key]


static func crop(c: CanvasItem, at: Vector2, b: Dictionary, state: String, crops: Dictionary, wet: bool, t: float, part := -1) -> void:
	# part: -1 всё сразу, 0 земля, 1 дальний ряд, 2 ближний. Земля лежит под ногами, а ряды стоят перед вором и за ним
	if part <= 0:
		if Props.has("fm_soil"):     # объёмная из Blender (tools/blender/farm_props.py)
			var bed: Texture2D = load("res://pix.gd").tex("fm_soil", 1 if wet else 0)
			var size: Vector2 = bed.get_size() * K
			c.draw_texture_rect(bed, Rect2((at - Vector2(size.x * 0.5, size.y - 1.0)).round(), size), false)
		else:
			c.draw_texture_rect(_t("soil%s" % wet, func(): return soil(wet)), Rect2(at + Vector2(-24, -48), Vector2(48, 48)), false)
		if b.get("fert", "") != "":      # крупинки удобрения
			for k in 10:
				c.draw_rect(Rect2(at + Vector2(-19 + (k * 17) % 37, -43 + (k * 11) % 36), Vector2(3, 3)), Color("c8a868") if b["fert"] == "navoz" else Color("d8d8e0"))
	if state == "empty" or part == 0:
		return
	if state == "rot":
		for k in 6:
			if part > 0 and k / 3 != part - 1:
				continue
			var p := at + Vector2(-15 + k % 3 * 15, -28 + k / 3 * 21)
			c.draw_rect(Rect2(p + Vector2(-4, -3), Vector2(9, 3)), Color("3a3020"))
			c.draw_rect(Rect2(p + Vector2(-2, -6), Vector2(1.5, 4)), Color("5a4a2c"))
		return
	var frac := float(b["grow"]) / float(crops[b["crop"]]["days"])
	var stage := 3 if state == "ripe" else (2 if frac >= 0.5 else (1 if int(b["grow"]) > 0 else 0))
	var Garden = load("res://garden.gd")
	if b["crop"] in Garden.MELONS and part != 2:
		Garden.patch(c, b["crop"], stage, at, sin(t * 1.3 + at.x * 0.05) * 0.5)
	var solid := Props.has("fm_%s" % b["crop"])      # объёмные крупнее: четыре на грядке вместо шести
	var row := 2 if solid else 3
	for k in row * 2 if not b["crop"] in Garden.MELONS else 0:
		if part > 0 and k / row != part - 1:
			continue
		var tex: Texture2D = load("res://pix.gd").tex("fm_%s" % b["crop"], stage) if solid else _t("%s%d" % [b["crop"], stage], func(): return F.rim(plant(b["crop"], stage)))
		var p := at + (Vector2(-11 + k % 2 * 22, -28 + k / 2 * 19) if solid else Vector2(-15 + k % 3 * 15, -25 + k / 3 * 21))
		var sway := sin(t * 1.6 + p.x * 0.05 + k) * (0.6 if stage > 0 else 0.0)
		var s: Vector2 = tex.get_size() * K
		c.draw_rect(Rect2(p + Vector2(-6, -2), Vector2(12, 3)), Color(0.1, 0.05, 0.04, 0.28))
		c.draw_texture_rect(tex, Rect2((p + Vector2(-s.x * 0.5 + sway, -s.y + 3)).round(), s), false)
	if state == "grow" and not wet and part != 1:                       # просит воды
		var d := at + Vector2(0, -58 + sin(t * 3.0) * 2.0)
		c.draw_colored_polygon(PackedVector2Array([d + Vector2(0, -8), d + Vector2(5, 1), d + Vector2(0, 5), d + Vector2(-5, 1)]), Color("2a5a88"))
		c.draw_circle(d + Vector2(0, 1), 3.6, Color("5ac8f0"))
		c.draw_rect(Rect2(d + Vector2(-2, -1), Vector2(1.5, 2)), Color.WHITE)


static func flame(c: CanvasItem, at: Vector2, t: float, k: float) -> void:
	c.draw_circle(at + Vector2(0, -3), 15.0 * k + sin(t * 7.0) * 1.5, Color(1.0, 0.55, 0.18, 0.13))
	for n in 5:
		var h := (9.0 + 5.0 * sin(t * (9.0 + n) + n * 1.7)) * k * (1.0 - 0.13 * absf(n - 2))
		var x := (n - 2) * 4.2 * k
		c.draw_rect(Rect2((at + Vector2(x - 2, -h)).round(), Vector2(4 * k + 0.5, h)), Color("f0702a"))
		c.draw_rect(Rect2((at + Vector2(x - 1, -h * 0.6)).round(), Vector2(2.5 * k, h * 0.6)), Color("ffd060"))
	for n in 3:
		var ph := fmod(t * 0.7 + n * 0.33, 1.0)
		c.draw_rect(Rect2(at + Vector2(sin(ph * 8.0 + n * 2) * 7.0 * k, (-10.0 - ph * 30.0) * k), Vector2(2, 2)), Color(1.0, 0.75, 0.35, 1.0 - ph))


# кузнечный молот в руке: ang — куда смотрит головка, side — в какую сторону стоит вор
static func hammer(c: CanvasItem, hand: Vector2, ang: float, side: float) -> void:
	c.draw_set_transform(hand, 0.0, Vector2(side, 1.0))
	var v := Vector2.from_angle(ang)
	var n := v.orthogonal()
	var top := v * 27.0
	c.draw_line(-v * 7.0, top, Color("2a1c1a"), 6.0)
	c.draw_line(-v * 6.0, top, Color("9a5c38"), 3.0)
	for q in [[13.0, 8.0, Color("20202c")], [11.0, 5.5, Color("6a7486")]]:
		c.draw_colored_polygon(PackedVector2Array([top - n * q[0] - v * q[1], top + n * q[0] - v * q[1], top + n * q[0] + v * q[1], top - n * q[0] + v * q[1]]), q[2])
	c.draw_line(top - n * 10.0 + v * 4.0, top + n * 10.0 + v * 4.0, Color("c0cad8"), 2.0)
	c.draw_set_transform(Vector2.ZERO)


# шумовка от руки до котла
static func ladle(c: CanvasItem, hand: Vector2, end: Vector2) -> void:
	c.draw_line(hand, end, Color("2a1c1a"), 5.0)
	c.draw_line(hand, end, Color("a8663c"), 2.5)
	c.draw_circle(end, 6.0, Color("2a2a34"))
	c.draw_circle(end, 4.5, Color("98a4b4"))


static func steam(c: CanvasItem, at: Vector2, t: float, k: float) -> void:
	for n in 4:
		var ph := fmod(t * 0.45 + n * 0.25, 1.0)
		c.draw_circle(at + Vector2(sin(ph * 6.0 + n * 1.8) * 7.0 + (n - 1.5) * 5.0, -ph * 34.0), 3.0 + ph * 5.0, Color(1, 1, 1, 0.34 * k * sin(ph * PI)))


static func ingot(c: CanvasItem, at: Vector2) -> void:
	c.draw_rect(Rect2(at + Vector2(-5, -5), Vector2(10, 5)), Color("2a2f3a"))
	c.draw_rect(Rect2(at + Vector2(-4, -4), Vector2(8, 3)), Color("8a94a6"))
	c.draw_rect(Rect2(at + Vector2(-4, -4), Vector2(8, 1)), Color("d0d8e6"))
