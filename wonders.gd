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
		"bibi_portal": return _bibi_portal()
		"load": return F.rim(_load())
		"winch": return F.rim(_winch())
		"star_tower": return _star_tower()
		"floor_star": return _floor_star(frame)
		"star_plate": return _star_plate(frame)
		"sphere": return F.rim(_sphere())
		"chertej": return F.rim(_chertej())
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


# портал Биби-Ханым: исполинская арка, верх не достроен, вокруг леса и журавль
static func _bibi_portal() -> Image:
	var i := F.blank(300, 214)
	var brick := Color("c9ab78")
	var base := 212
	# башни по краям: левая готова, правая ещё в кирпиче
	Roofs.minaret(i, Vector2i(46, base), 160, brick, Color("2478b4"))
	for j in 104:
		for x in range(-11, 12):
			var u := x / 11.0
			var row := j / 4
			var gap := j % 4 == 3 or posmod(x + row * 5, 9) == 0
			F.px(i, 254 + x, base - j, F.tone(brick, (0.12 - 0.5 * maxf(0.0, u)) - (0.25 if gap else 0.0)))
	for k in 7:
		F.box(i, 243 + k * 3, base - 104 - int(F.h(k, 1, 981) * 7), 3, 8, F.tone(brick, -0.1 * (k % 2)))
	# стена портала
	for x in range(66, 236):
		var top := 150
		if x > 150:
			top = 150 - int((x - 150) * 0.62) - (x / 8 % 3) * 3      # рваный недостроенный верх
		for j in top:
			var y := base - j
			var row := j / 4
			var gap := j % 4 == 3 or posmod(x + row * 5, 10) == 0
			var q := F.tone(brick, 0.04 - (0.22 if gap else 0.0))
			# изразцовая рама успела лечь только слева
			if x < 84 and x > 68 and j > 6 and x < 200:
				var st := F.star(posmod(x, 16) - 8, posmod(j, 16) - 8)
				q = Color("f1e3bd") if st < 5.0 else (Color("2fa3b4") if st < 7.4 else Color("1f4f8f"))
			F.px(i, x, y, q)
	# арка: тёмный проём с килевидным верхом
	for j in 118:
		var t := j / 118.0
		var half := 50 if t < 0.55 else int(50.0 * sqrt(maxf(0.0, 1.0 - pow((t - 0.55) / 0.45, 1.7))))
		for x in range(-half, half + 1):
			var edge: bool = absi(x) > half - 5
			var q := Color("1f4f8f") if edge and posmod(j + absi(x), 8) < 4 else (Color("e6c35a") if edge else Color("231a28"))
			F.px(i, 150 + x, base - j, q)
	for k in 5:
		F.box(i, 112 + k * 17, base - 40, 10, 40, F.tone(Color("3a2c38"), 0.1))
		F.box(i, 114 + k * 17, base - 36, 6, 36, Color("150e1a"))
	# леса справа
	for k in 5:
		F.plank(i, Rect2i(160 + k * 22, base - 134 + k * 6, 3, 134 - k * 6), TIMBER)
	for k in 5:
		F.plank(i, Rect2i(156, base - 24 - k * 24, 100, 3), F.tone(TIMBER, 0.1), true)
	for k in 4:
		F.line(i, Vector2(160 + k * 22, base - 24 - k * 24), Vector2(182 + k * 22, base - 48 - k * 24), 2, F.tone(TIMBER, -0.2))
	# журавль с канатом
	F.plank(i, Rect2i(200, 26, 4, 110), F.tone(TIMBER, -0.1))
	F.line(i, Vector2(170, 44), Vector2(268, 22), 4, TIMBER)
	F.line(i, Vector2(266, 24), Vector2(266, 74), 1, Color("d8c08a"))
	F.box(i, 258, 74, 17, 11, CLAY)
	F.box(i, 258, 74, 17, 1, F.tone(CLAY, 0.5))
	return i


# связка кирпичей на канате
static func _load() -> Image:
	var i := F.blank(60, 70)
	F.line(i, Vector2(30, 0), Vector2(6, 30), 2, Color("d8c08a"))
	F.line(i, Vector2(30, 0), Vector2(53, 30), 2, Color("d8c08a"))
	F.plank(i, Rect2i(2, 60, 56, 5), TIMBER, true)
	for row in 5:
		for k in 6:
			var c := F.tone(CLAY, F.h(k, row, 991) * 0.3 - 0.15)
			F.box(i, 5 + k * 8 + (row % 2) * 2, 54 - row * 6, 7, 6, c)
			F.box(i, 5 + k * 8 + (row % 2) * 2, 54 - row * 6, 7, 1, F.tone(c, 0.4))
			F.box(i, 5 + k * 8 + (row % 2) * 2, 59 - row * 6, 7, 1, F.tone(c, -0.45))
	F.box(i, 16, 28, 3, 36, Color("d8c08a"))
	F.box(i, 41, 28, 3, 36, Color("b89c68"))
	return i


# ворот: барабан с канатом и ручкой
static func _winch() -> Image:
	var i := F.blank(48, 46)
	for x: int in [4, 38]:
		F.plank(i, Rect2i(x, 10, 6, 34), TIMBER)
	F.plank(i, Rect2i(2, 40, 44, 5), F.tone(TIMBER, -0.2), true)
	for k in 9:
		F.box(i, 11 + k * 3, 14, 3, 13, F.tone(Color("d8c08a"), 0.1 - 0.18 * (k % 2)))
	F.box(i, 10, 14, 28, 2, Color("f0dca8"))
	F.box(i, 10, 25, 28, 2, Color("8a7048"))
	F.box(i, 43, 18, 4, 3, IRON)
	F.box(i, 45, 8, 2, 13, IRON)
	F.box(i, 42, 5, 6, 4, Color("a8352f"))
	return i


# обсерватория Улугбека: круглая башня в три яруса арок
static func _star_tower() -> Image:
	var i := F.blank(272, 168)
	var base := 166
	var mid := 136
	var body := Color("b8a684")
	for tier in 3:
		var r := 128 - tier * 6
		var y0 := base - tier * 46
		for x in range(-r, r + 1):
			var u := float(x) / r
			var shade := 0.18 - 0.6 * maxf(0.0, u) - 0.25 * maxf(0.0, -u - 0.6)
			# арки сжимаются к краям: башня круглая
			var a := asin(clampf(u, -1.0, 1.0)) / PI * 14.0
			var w := absf(fposmod(a, 1.0) - 0.5) * 2.0
			for j in 46:
				var q := body
				if j < 4:
					q = Color("8f7c5c")
				elif j > 40:
					q = Color("2478b4") if posmod(int(floorf(a * 4.0)) + j / 2, 3) else Color("efe2c0")
				elif w < 0.62 and j < 30.0 + 6.0 * sqrt(maxf(0.0, 1.0 - pow(w / 0.62, 2.0))):
					q = Color("1b1c3a") if w < 0.48 else Color("2f8fb8")
					if w < 0.16 and j > 12 and j < 24 and posmod(int(floorf(a)) + tier, 3) == 0:
						q = Color("ffc96a")
				elif j % 5 == 0:
					q = F.tone(body, -0.16)
				F.px(i, mid + x, y0 - j, F.tone(q, shade))
		F.box(i, mid - r - 1, y0 - 46, r * 2 + 3, 2, F.tone(Color("e6cfa0"), 0.1))
	# прорезь секстанта и флаги звёзд наверху
	F.box(i, mid - 5, base - 138, 11, 26, Color("0f1230"))
	for k in 5:
		F.box(i, mid - 2 + (k % 2) * 3, base - 134 + k * 4, 1, 1, Color("bfe6ff"))
	for k in 9:
		var x := mid - 108 + k * 27
		F.box(i, x, base - 151, 1, 13, F.tone(TIMBER, -0.1))
		F.box(i, x + 1, base - 151, 8, 5, Color("e6b422") if k % 2 else Color("2fa3b4"))
	return i


static func _floor_star(frame: int) -> Image:
	var i := F.blank(34, 34)
	F.ell(i, 16.5, 17, 16, 14, Color(0.06, 0.06, 0.16, 0.7))
	var c := Color("bff2ff") if frame == 1 else Color("c9a552")
	for y in range(-14, 15):
		for x in range(-14, 15):
			var q := F.star(x, int(y * 1.15))
			if q < 13.0:
				F.px(i, 17 + x, 17 + y, F.tone(c, 0.25 - q * 0.05) if q < 10.5 else F.tone(c, -0.5))
	F.ell(i, 17, 17, 3, 2.6, Color.WHITE if frame == 1 else F.tone(c, 0.5))
	return i


static func _star_plate(frame: int) -> Image:
	var i := F.blank(58, 46)
	if frame == 1:
		F.box(i, 1, 1, 56, 44, F.tone(STONE, -0.3))
		F.box(i, 4, 4, 50, 38, Color("0e1026"))
		for k in 14:
			F.px(i, 6 + int(F.h(k, 1, 995) * 46), 6 + int(F.h(k, 2, 995) * 34), Color("bfe6ff"))
		return i
	F.slab(i, Rect2i(1, 1, 56, 44), F.tone(STONE, 0.02), F.tone(STONE, -0.5))
	F.ell(i, 28.5, 22.5, 18, 15, F.tone(STONE, -0.35))
	F.ell(i, 28.5, 22.5, 16, 13, Color("1c2348"))
	for y in range(-9, 10):
		for x in range(-9, 10):
			if F.star(x, y) < 8.0:
				F.px(i, 29 + x, 22 + y, Color("e6c35a"))
	return i


# армиллярная сфера на ножке
static func _sphere() -> Image:
	var i := F.blank(54, 72)
	F.lathe(i, 26.5, 48, F.curve([[0, 3.0], [8, 4.0], [14, 8.0], [22, 14.0]]), Color("9a7038"), 0.4)
	var gold := Color("e0ac48")
	for ring in 3:
		for k in 160:
			var a := k * TAU / 160.0
			var v := Vector2(cos(a) * 24.0, sin(a) * 24.0)
			if ring == 1:
				v.y *= 0.35
			elif ring == 2:
				v = Vector2(v.x * 0.35, v.y).rotated(0.5)
			F.box(i, int(26 + v.x), int(26 + v.y), 2, 2, F.tone(gold, 0.35 if sin(a) < 0 else -0.25))
	F.ell(i, 26.5, 26.5, 6, 6, Color("2478b4"))
	F.ell(i, 25, 25, 2.4, 2.2, Color("9fe4ff"))
	return i


# свиток-чертёж: синяя бумага, белые дуги
static func _chertej() -> Image:
	var i := F.blank(32, 28)
	F.box(i, 3, 5, 26, 18, Color("2a5c9a"))
	F.box(i, 3, 5, 26, 1, Color("5a90cc"))
	for k in 12:
		var a := PI + k * PI / 11.0
		F.px(i, int(16 + cos(a) * 9), int(20 + sin(a) * 11), Color("e8f4ff"))
	F.line(i, Vector2(16, 20), Vector2(23, 9), 1, Color("e8f4ff"))
	F.box(i, 7, 20, 18, 1, Color("e8f4ff"))
	for x: int in [1, 27]:
		F.box(i, x, 3, 4, 22, Color("d9bd84"))
		F.box(i, x, 3, 1, 22, Color("f6e6bc"))
	return i
