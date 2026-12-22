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
	return null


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
