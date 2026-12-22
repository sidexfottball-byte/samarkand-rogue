extends RefCounted
# Рисунки для доведённых мест города: здания-приметы, ловушки, свои вещи. Зовёт stuff.gd, если там имени нет.
const F := preload("res://fine.gd")
const Roofs := preload("res://roofs.gd")
const STONE := Color("b3a692")
const TIMBER := Color("a5703f")
const IRON := Color("6a7280")
const CLAY := Color("c99a63")
const BLUE := Color("1f8fb0")


static func make(name: String, frame: int) -> Image:
	match name:
		"gur_dome": return _gur_dome()
		"stone_man": return F.rim(_stone_man(frame))
		"jade": return F.rim(_jade())
		"vent": return _vent(frame)
		"coals": return _coals(frame)
		"bad_plank": return _bad_plank(frame)
		"pit": return _pit(frame)
		"rake": return F.rim(_rake(frame))
		"ball": return F.rim(_ball(frame))
		"post": return F.rim(_post())
	return null


# ребристый купол Гур-Эмира: высокий барабан с надписью, два минарета по краям
static func _gur_dome() -> Image:
	var i := F.blank(268, 226)
	Roofs.minaret(i, Vector2i(16, 224), 150, Color("cbb487"), BLUE)
	Roofs.minaret(i, Vector2i(251, 224), 150, Color("cbb487"), BLUE)
	var r := 84
	var base := 224
	# барабан: кирпич и огромные буквы куфи
	for x in range(-r + 6, r - 5):
		var u := float(x) / r
		var shade := 0.16 - 0.5 * maxf(0.0, u) - 0.15 * maxf(0.0, -u - 0.5)
		for j in 62:
			var q := Color("cbb487")
			if j < 5 or j > 56:
				q = BLUE if posmod(x + j, 8) < 4 else F.IVORY
			elif j > 12 and j < 48:
				# куфи: столбики и перекладины на синем
				var cell := posmod(x + 200, 22)
				var hit := cell < 4 or cell < 16 and (j - 13) / 5 % 3 == (posmod(x + 200, 66) / 22) or cell > 12 and cell < 16 and j < 34
				q = Color("f2e6c6") if hit else Color("1d5f8c")
			F.px(i, 134 + x, base - 62 + j, F.tone(q, shade))
	F.box(i, 134 - r + 4, base - 65, r * 2 - 8, 3, F.tone(Color("e6cfa0"), 0.15))
	# купол: 32 выпуклых ребра
	var hgt := 128
	for j in hgt:
		var t := float(j) / hgt
		var half := r * 1.03 * sqrt(maxf(0.0, 1.0 - pow(t, 2.3))) * (1.0 + 0.09 * sin(t * PI * 0.85)) * (0.92 if j < 4 else 1.0)
		var y := base - 66 - j
		for x in range(-int(half), int(half) + 1):
			var u := x / maxf(1.0, half)
			var a := asin(clampf(u, -1.0, 1.0)) / PI * 16.0
			var seg := absf(fposmod(a, 1.0) - 0.5) * 2.0
			var q := BLUE.lerp(Color("6fd6dc"), 0.45 if seg < 0.35 else 0.0)
			if posmod(int(floorf(a)) * 3 + j / 4, 9) == 0 and seg < 0.7:
				q = Color("1b4f8a")
			var k := 0.14 - 0.55 * maxf(0.0, u) - 0.25 * maxf(0.0, -u - 0.55) + (0.12 - 0.34 * seg) - 0.10 * (1.0 - t)
			var gl := Vector2((u + 0.42) * 2.6, (t - 0.6) * 3.0).length()
			if gl < 0.5:
				k += 0.4 * (1.0 - gl / 0.5)
			F.px(i, 134 + x, y, F.tone(q, k))
		F.px(i, 134 - int(half) - 1, y, F.tone(BLUE, -0.65))
		F.px(i, 134 + int(half) + 1, y, F.tone(BLUE, -0.75))
	F.box(i, 133, 16, 3, 16, Roofs.GOLD)
	F.ell(i, 134, 24, 4, 3, Roofs.GOLD)
	F.ell(i, 134, 17, 3, 2.4, F.tone(Roofs.GOLD, 0.3))
	return i


# каменный воин склепа. 0 — спит, 1 — проснулся
static func _stone_man(frame: int) -> Image:
	var i := F.blank(46, 84)
	var c := Color("9aa0a4")
	F.slab(i, Rect2i(3, 72, 40, 11), F.tone(STONE, -0.1), F.tone(STONE, -0.5))
	# полы халата, пластины доспеха
	F.lathe(i, 22.5, 34, F.curve([[0, 12.0], [10, 11.0], [24, 14.0], [38, 15.0]]), c, 0.25)
	for y in range(38, 70, 5):
		for k in 6:
			F.box(i, 10 + k * 4 + (y / 5 % 2) * 2, y, 3, 1, F.tone(c, -0.35))
	F.box(i, 10, 50, 26, 3, F.tone(c, -0.4))
	F.box(i, 20, 49, 6, 5, F.tone(c, 0.25))
	# плечи и руки на рукояти меча
	F.ell(i, 9, 36, 5.5, 5, F.tone(c, 0.12))
	F.ell(i, 36, 36, 5.5, 5, F.tone(c, -0.12))
	F.box(i, 6, 38, 6, 14, F.tone(c, 0.02))
	F.box(i, 33, 38, 6, 14, F.tone(c, -0.25))
	F.box(i, 21, 40, 4, 34, F.tone(c, 0.3))
	F.box(i, 24, 40, 1, 34, F.tone(c, -0.35))
	F.box(i, 14, 42, 18, 3, F.tone(c, -0.1))
	F.ell(i, 22.5, 42, 6, 4, F.tone(c, 0.1))
	# голова в остром шлеме с бармицей
	F.lathe(i, 22.5, 14, F.curve([[0, 7.5], [8, 8.5], [18, 10.5]]), c, 0.3)
	F.lathe(i, 22.5, 1, F.curve([[0, 0.8], [5, 2.0], [10, 7.0], [16, 9.0]]), F.tone(c, 0.08), 0.4)
	F.box(i, 13, 16, 20, 2, F.tone(c, -0.35))
	F.box(i, 15, 19, 15, 9, F.tone(c, 0.05))
	for x: int in [17, 25]:
		F.box(i, x, 21, 4, 3, F.INK)
		if frame == 1:
			F.box(i, x, 21, 4, 3, Color("38e0d0"))
			F.box(i, x + 1, 22, 2, 1, Color("e8fffb"))
	F.box(i, 22, 22, 2, 4, F.tone(c, -0.25))
	F.box(i, 17, 27, 12, 2, F.tone(c, -0.4))
	# трещины
	for k in 9:
		var x := 9 + int(F.h(k, 1, 941) * 26)
		var y := 36 + int(F.h(k, 2, 941) * 30)
		F.line(i, Vector2(x, y), Vector2(x + 3, y + 4), 1, F.tone(c, -0.5))
	return i


# надгробие Тимура: цельный тёмно-зелёный нефрит с трещиной
static func _jade() -> Image:
	var i := F.blank(92, 56)
	var c := Color("23463c")
	F.slab(i, Rect2i(2, 34, 88, 21), Color("d9d2c0"), Color("8a8070"))
	F.box(i, 8, 14, 76, 24, F.tone(c, -0.15))
	for y in 14:
		F.box(i, 8 + (13 - y) / 3, 2 + y, 76 - (13 - y) / 3 * 2, 1, F.tone(c, 0.30 - y * 0.015))
	F.box(i, 10, 3, 72, 1, F.tone(c, 0.7))
	F.box(i, 8, 16, 76, 1, F.tone(c, 0.45))
	for k in 34:
		F.box(i, 12 + k * 2, 22 + int(F.h(k, 3, 951) * 3), 1, 6 - int(F.h(k, 4, 951) * 3), Color("d8b45a"))
	F.box(i, 11, 20, 70, 1, Color("d8b45a"))
	F.box(i, 11, 30, 70, 1, Color("d8b45a"))
	for k in 7:
		F.line(i, Vector2(48 + (k % 2) * 3, 3 + k * 5), Vector2(48 + ((k + 1) % 2) * 3, 8 + k * 5), 1, Color("0c1a16"))
	return i


static func _vent(frame: int) -> Image:
	var i := F.blank(34, 30)
	F.slab(i, Rect2i(1, 1, 32, 28), F.tone(STONE, -0.12), F.tone(STONE, -0.55))
	F.ell(i, 16.5, 15, 12, 10, Color("8a6a30"))
	F.ell(i, 16.5, 15, 10.5, 8.6, Color("ff7a2a") if frame == 1 else Color("140c14"))
	for k in 4:
		F.box(i, 9 + k * 4, 7, 2, 16, Color("b08a42"))
		F.box(i, 9 + k * 4, 7, 1, 16, Color("e0bc6a"))
	F.box(i, 7, 14, 20, 2, Color("b08a42"))
	for k in 5:
		F.box(i, 3 + k * 6, 27 - k % 2, 3, 1, Color("1c1014"))
	return i


static func _coals(frame: int) -> Image:
	var i := F.blank(40, 32)
	F.ell(i, 19.5, 17, 19, 13, Color(0.10, 0.05, 0.06, 0.85))
	for k in 60:
		var a := F.h(k, 1, 961) * TAU
		var r := sqrt(F.h(k, 2, 961))
		var hot := F.h(k, 3 + frame, 961)
		F.ell(i, 19.5 + cos(a) * r * 16, 16 + sin(a) * r * 10, 2.0, 1.6, Color("ffc24a") if hot > 0.75 else (Color("f0622a") if hot > 0.35 else Color("5a2420")))
	return i


# 0 — подгнила, 1 — треснула, 2 — провалилась
static func _bad_plank(frame: int) -> Image:
	var i := F.blank(40, 32)
	if frame == 2:
		F.box(i, 1, 2, 38, 28, Color("120c16"))
		for k in 5:
			F.box(i, 1 + k * 8, 2, 5, 3 + int(F.h(k, 1, 971) * 6), F.tone(TIMBER, -0.2))
			F.box(i, 2 + k * 8, 26 - int(F.h(k, 2, 971) * 5), 5, 4, F.tone(TIMBER, -0.1))
		return i
	for k in 4:
		F.plank(i, Rect2i(1, 2 + k * 7, 38, 6), F.tone(Color("7d5a3a"), -0.12 * (k % 2)), true)
	F.box(i, 6, 8, 8, 5, Color("1a1016"))
	F.box(i, 25, 16, 9, 4, Color("1a1016"))
	for k in 6 + frame * 8:
		var x := 3 + int(F.h(k, 3, 972) * 33)
		var y := 3 + int(F.h(k, 4, 972) * 25)
		F.line(i, Vector2(x, y), Vector2(x + 5, y + 3), 1, Color("2a1a18"))
	return i


# 0 — земля просела и растрескалась, 1 — яма
static func _pit(frame: int) -> Image:
	var i := F.blank(48, 38)
	if frame == 1:
		F.ell(i, 23.5, 19, 22, 16, F.tone(Color("6a4a34"), -0.2))
		F.ell(i, 23.5, 20, 19, 13, Color("0d0810"))
		return i
	F.ell(i, 23.5, 19, 22, 16, Color("6a4a34"))
	F.ell(i, 23.5, 20, 19, 13, F.tone(Color("6a4a34"), -0.25))
	for k in 11:
		var v := Vector2.from_angle(k * TAU / 11.0 + 0.3)
		var mid := Vector2(23.5 + v.x * 9, 19 + v.y * 6)
		F.line(i, Vector2(23.5, 20), mid, 1, Color("1a0f14"))
		F.line(i, mid, Vector2(23.5 + v.x * 18 + (k % 3) * 2, 19 + v.y * 12), 1, Color("1a0f14"))
	return i


static func _rake(frame: int) -> Image:
	if frame == 1:
		var u := F.blank(26, 66)
		F.plank(u, Rect2i(11, 2, 4, 56), TIMBER)
		F.box(u, 2, 57, 22, 4, IRON)
		for k in 6:
			F.box(u, 2 + k * 4, 60, 2, 5, F.tone(IRON, 0.2))
		return u
	var i := F.blank(62, 24)
	F.line(i, Vector2(12, 12), Vector2(60, 15), 3, TIMBER)
	F.line(i, Vector2(12, 11), Vector2(60, 14), 1, F.tone(TIMBER, 0.4))
	F.box(i, 7, 1, 4, 22, IRON)
	for k in 6:
		F.box(i, 1, 2 + k * 4, 7, 2, F.tone(IRON, 0.25))
	return i


static func _ball(frame: int) -> Image:
	var i := F.blank(44, 44)
	var c := Color("c4bcae")
	for y in 44:
		for x in 44:
			var u := (x - 21.5) / 20.5
			var v := (y - 21.5) / 20.5
			var q := u * u + v * v
			if q <= 1.0:
				var k := 0.30 - 0.55 * maxf(0.0, u * 0.6 + v * 0.8) - (0.2 if q > 0.85 else 0.0)
				var seam := absf(fposmod(u * 0.9 + frame * 0.25, 1.0) - 0.5) < 0.05
				F.px(i, x, y, F.tone(c, k - (0.45 if seam else 0.0)))
	F.ell(i, 14, 12, 5, 4, F.tone(c, 0.6))
	return i


static func _post() -> Image:
	var i := F.blank(24, 66)
	F.ell(i, 11.5, 62, 10, 3.4, F.tone(STONE, -0.2))
	F.plank(i, Rect2i(8, 6, 7, 56), TIMBER)
	F.box(i, 6, 2, 11, 5, F.tone(TIMBER, 0.2))
	for k in 4:
		F.box(i, 7, 10 + k * 3, 9, 2, F.tone(Color("d8c08a"), -0.1 * (k % 2)))
	return i
