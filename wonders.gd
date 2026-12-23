extends RefCounted
# Рисунки для доведённых мест города: здания-приметы, ловушки, свои вещи. Зовёт stuff.gd, если там имени нет.
const F := preload("res://fine.gd")
const Roofs := preload("res://roofs.gd")
const Hero3D := preload("res://hero3d.gd")
const STONE := Color("b3a692")
const TIMBER := Color("a5703f")
const IRON := Color("6a7280")
const CLAY := Color("c99a63")
const BLUE := Color("1f8fb0")


static func make(name: String, frame: int) -> Image:
	if name.begins_with("rune_") and name != "rune_stone":
		return F.rim(_rune(name.substr(5)))
	if name in Hero3D.BUILT and Hero3D.on:
		var im: Image = Hero3D._read("res://art/wonders/%s.webp" % name, true)
		if im != null:
			return im
	match name:
		"wine_jug", "dev_pit", "stall_wreck": return preload("res://night_art.gd").make(name, frame)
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
		"kiln": return _kiln()
		"horn": return F.rim(_horn())
		"undead": return F.rim(_undead(frame))
		"imp": return F.rim(_imp(frame))
		"dev": return F.rim(_dev(frame))
		"marid": return F.rim(_marid(frame))
		"spikes": return F.rim(_spikes())
		"pit_stair": return _pit_stair()
		"rune_stone": return F.rim(_rune_stone(frame))
		"silk": return F.rim(_silk(frame))
		"shield_rack": return F.rim(_shield_rack(frame))
		"gem_case": return F.rim(_gem_case(frame))
		"loupe": return F.rim(_loupe())
		"pepper": return F.rim(_pepper(frame))
		"fence": return F.rim(_fence(0))
		"fence_gate": return F.rim(_fence(1 + frame))
		"arba": return F.rim(_arba(frame))
		"jinn_jug": return F.rim(_jinn_jug(frame))
		"jinn": return _jinn(frame)
		"piyoz": return F.rim(_piyoz())
		"sabzi": return F.rim(_sabzi())
		"ingot": return F.rim(_ingot())
		"ingots": return F.rim(_ingots())
		"sluice": return F.rim(_sluice(frame))
		"balahana": return _balahana()
		"blue_pot": return F.rim(_blue_pot(frame))
		"peacock": return F.rim(_peacock(frame))
		"clay_hill": return _clay_hill()
		"bowl": return F.rim(_bowl())
		"shard": return F.rim(_shard(frame))
		"chinor": return _chinor()
		"old_dome": return _old_dome()
		"wisp": return _wisp(frame)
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


# хумдан: две большие гончарные печи, рядом полки с синей посудой
static func _kiln() -> Image:
	var i := F.blank(250, 150)
	var base := 148
	F.plaster(i, Rect2i(8, base - 34, 234, 34), Color("b98a5c"), 71)
	F.box(i, 8, base - 36, 234, 3, F.tone(Color("b98a5c"), 0.3))
	for n in 2:
		var cx := 72 + n * 108
		var r := 46 - n * 4
		for j in 104 - n * 10:
			var t := j / (104.0 - n * 10)
			var half := r * sqrt(maxf(0.0, 1.0 - pow(t, 2.6))) if t < 0.86 else 12.0
			for x in range(-int(half), int(half) + 1):
				var u := x / maxf(1.0, half)
				var row := j / 5
				var gap := j % 5 == 4 or posmod(x + row * 6, 12) == 0
				var soot := maxf(0.0, t - 0.6) * 0.8
				F.px(i, cx + x, base - 20 - j, F.tone(Color("c07a4c"), 0.18 - 0.55 * maxf(0.0, u) - 0.2 * maxf(0.0, -u - 0.6) - soot - (0.2 if gap else 0.0)))
		F.ell(i, cx, base - 122 + n * 10, 13, 5, Color("2a1c20"))
		# топка
		F.ell(i, cx, base - 22, 17, 18, Color("3a2220"))
		F.ell(i, cx, base - 20, 13, 14, Color("e0561e"))
		F.ell(i, cx, base - 15, 9, 9, Color("ffb43c"))
		F.ell(i, cx, base - 12, 5, 5, Color("ffeaa0"))
		F.box(i, cx - 18, base - 6, 36, 6, F.tone(Color("8a5a3c"), -0.1))
	# полки
	for x0: int in [8, 118, 214]:
		var w := 26 if x0 != 118 else 16
		for y: int in [base - 62, base - 44]:
			F.plank(i, Rect2i(x0, y, w, 3), TIMBER, true)
			for k in w / 9:
				F.ell(i, x0 + 5 + k * 9, y - 5, 4, 5, BLUE if (k + y) % 3 else Color("e8dcc0"))
				F.box(i, x0 + 3 + k * 9, y - 11, 4, 2, Color("e8dcc0"))
				F.px(i, x0 + 3 + k * 9, y - 7, Color("bff0f4"))
	return i


# деревянный щит шлюза: 0 — опущен, 1 — поднят и вода бежит
static func _sluice(frame: int) -> Image:
	var i := F.blank(56, 64)
	for x: int in [4, 44]:
		F.plank(i, Rect2i(x, 4, 7, 58), TIMBER)
	F.plank(i, Rect2i(1, 4, 54, 6), F.tone(TIMBER, 0.1), true)
	var y := 14 if frame == 1 else 32
	F.box(i, 26, 6, 4, y, IRON)
	for k in 5:
		F.plank(i, Rect2i(12 + k * 6, y, 6, 26), F.tone(Color("8a6038"), -0.08 * (k % 2)))
	F.box(i, 12, y + 5, 31, 3, IRON)
	F.box(i, 12, y + 19, 31, 3, IRON)
	if frame == 1:
		for k in 15:
			F.box(i, 12 + k * 2, 42 + int(F.h(k, 1, 1001) * 5), 2, 18, Color("8fd0ea") if k % 3 else Color("e8f8ff"))
	F.ell(i, 27.5, 7, 6, 5, IRON)
	F.ell(i, 27.5, 7, 3, 2.4, Color("a8352f"))
	return i


# балахана бека: резной второй этаж с колоннами и коврами
static func _balahana() -> Image:
	var i := F.blank(256, 134)
	var base := 132
	F.plaster(i, Rect2i(10, base - 50, 236, 50), Color("e6d2a8"), 81)
	for k in 7:
		var x := 18 + k * 33
		F.box(i, x, base - 42, 24, 36, F.tone(Color("e6d2a8"), -0.14))
		F.box(i, x + 2, base - 40, 20, 32, Color("2f8fa8") if k % 2 else Color("a8402f"))
		for yy in range(-14, 15):
			for xx in range(-9, 10):
				var q := F.star(posmod(xx + 6, 12) - 6, posmod(yy + 6, 12) - 6)
				if q < 3.6:
					F.px(i, x + 12 + xx, base - 24 + yy, Color("f4dfa8"))
	# веранда
	F.box(i, 4, base - 56, 248, 7, F.tone(WOODY, 0.0))
	F.box(i, 4, base - 56, 248, 1, F.tone(WOODY, 0.5))
	for x in range(6, 250, 7):
		F.box(i, x, base - 51, 3, 3, F.tone(WOODY, -0.4))
	F.box(i, 14, base - 108, 228, 52, Color("3c2430"))
	for k in 5:
		var x := 30 + k * 46
		F.box(i, x, base - 98, 22, 30, Color("5c3440"))
		F.box(i, x + 3, base - 95, 16, 27, Color("ffb85a") if k in [1, 3] else Color("241824"))
		for q in 4:
			F.box(i, x + 3 + q * 5, base - 95, 1, 27, F.tone(WOODY, -0.3))
	for x in range(10, 248, 4):
		F.box(i, x, base - 68, 2, 12, F.tone(WOODY, 0.12))
	F.box(i, 8, base - 70, 240, 2, F.tone(WOODY, 0.3))
	for k in 6:
		var x := 12 + k * 45
		F.lathe(i, x + 2.5, base - 108, F.curve([[0, 6.0], [5, 3.0], [22, 3.6], [40, 2.6], [46, 5.0], [52, 4.0]]), WOODY, 0.5)
	# ковры на перилах
	for k in 3:
		var x := 44 + k * 74
		var c: Color = [Color("b0332e"), Color("1f6f8f"), Color("c98a2a")][k]
		F.box(i, x, base - 70, 26, 30, c)
		F.box(i, x + 2, base - 68, 22, 1, Color("f4dfa8"))
		F.box(i, x + 2, base - 43, 22, 1, Color("f4dfa8"))
		F.ell(i, x + 13, base - 55, 7, 8, Color("f4dfa8"))
		F.ell(i, x + 13, base - 55, 5, 6, F.tone(c, -0.3))
	# широкий навес
	for j in 14:
		F.box(i, 2 + j, base - 109 - j, 252 - j * 2, 1, F.tone(Color("8a4a30"), 0.25 - j * 0.03))
	for x in range(6, 250, 6):
		F.box(i, x, base - 109, 3, 3, F.tone(WOODY, 0.25))
	F.box(i, 18, base - 125, 220, 2, F.tone(Color("8a4a30"), 0.45))
	return i


const WOODY := Color("9a5c38")


# синий кувшин с мятой; 1 — отодвинут, под ним ямка
static func _blue_pot(frame: int) -> Image:
	var i := F.blank(46, 44)
	var x := 21.5
	if frame == 1:
		F.ell(i, 14, 37, 12, 5, Color("1c1016"))
		x = 32.0
	F.lathe(i, x, 18, F.curve([[0, 9.0], [3, 7.5], [10, 11.5], [18, 10.0], [24, 6.0]]), Color("2478b4"), 0.6)
	for k in 5:
		F.box(i, int(x) - 8 + k * 4, 28, 2, 2, Color("f1e3bd"))
	F.box(i, int(x) - 9, 32, 19, 1, Color("f1e3bd"))
	for k in 26:
		var a := F.h(k, 1, 1011) * TAU
		var r := F.h(k, 2, 1011) * 11.0
		F.ell(i, x + cos(a) * r, 11 + sin(a) * r * 0.75, 2.2, 1.8, F.tone(Color("4f9a48"), F.h(k, 3, 1011) * 0.6 - 0.3))
	for k in 5:
		F.ell(i, x - 8 + k * 4, 6 + (k % 2) * 6, 1.4, 1.4, Color("f4a0c0"))
	return i


# павлин; 1 — хвост веером и кричит
static func _peacock(frame: int) -> Image:
	var i := F.blank(80, 66)
	var body := Color("1f5fc0")
	if frame == 1:
		for ring in 3:
			for k in 13:
				var a := PI + (k + (ring % 2) * 0.5) * PI / 12.5
				var v := Vector2(cos(a), sin(a)) * (34.0 - ring * 9.0)
				F.line(i, Vector2(40, 50), Vector2(40, 50) + v, 2, Color("2f8a58"))
				F.ell(i, 40 + v.x, 50 + v.y, 4.2, 4.2, Color("3fb070"))
				F.ell(i, 40 + v.x, 50 + v.y, 2.8, 2.8, Color("e0b040"))
				F.ell(i, 40 + v.x, 50 + v.y, 1.6, 1.6, Color("1f3f9a"))
	else:
		for k in 5:
			F.line(i, Vector2(34, 46), Vector2(4, 50 + k * 3), 3, F.tone(Color("2f8a58"), 0.2 - k * 0.1))
			F.ell(i, 8 + k * 5, 51 + k * 2, 2.6, 2.4, Color("e0b040"))
			F.ell(i, 8 + k * 5, 51 + k * 2, 1.4, 1.3, Color("1f3f9a"))
	F.ell(i, 41, 47, 10, 8, body)
	F.ell(i, 39, 44, 7, 4, F.tone(body, 0.3))
	F.box(i, 37, 54, 2, 9, Color("8a7058"))
	F.box(i, 43, 54, 2, 9, Color("8a7058"))
	F.line(i, Vector2(46, 44), Vector2(50, 26), 5, body)
	F.ell(i, 51, 24, 5, 4.4, F.tone(body, 0.15))
	F.box(i, 55, 24, 5, 2, Color("e8d8a0"))
	if frame == 1:
		F.box(i, 55, 27, 4, 1, Color("e8d8a0"))
	F.box(i, 52, 22, 2, 2, Color.WHITE)
	F.box(i, 53, 23, 1, 1, F.INK)
	for k in 3:
		F.line(i, Vector2(50, 20), Vector2(46 + k * 4, 13), 1, Color("7fe0d0"))
		F.box(i, 46 + k * 4, 12, 2, 2, Color("7fe0d0"))
	return i


# глиняные дома друг на друге, бельё и лестница
static func _clay_hill() -> Image:
	var i := F.blank(172, 150)
	var base := 148
	var list := [[8, 0, 62, 54], [64, 0, 58, 44], [116, 0, 50, 60], [20, 50, 50, 44], [66, 42, 56, 42], [112, 56, 44, 34], [40, 90, 44, 34], [82, 82, 38, 36]]
	for n in list.size():
		var q: Array = list[n]
		var x: int = q[0]
		var y: int = base - int(q[1]) - int(q[3])
		var c := F.tone(Color("b98d62"), 0.14 * F.h(n, 1, 1021) - 0.10)
		F.plaster(i, Rect2i(x, y, q[2], q[3]), c, 1021 + n)
		F.box(i, x, y, q[2], 2, F.tone(c, 0.4))
		F.box(i, x + int(q[2]) - 3, y + 2, 3, int(q[3]) - 2, F.tone(c, -0.3))
		F.box(i, x - 1, y - 2, int(q[2]) + 2, 3, F.tone(c, 0.2))
		for k in int(q[2]) / 11:
			F.box(i, x + 4 + k * 11, y + 4, 4, 3, F.tone(WOODY, -0.2))
		# окно и дверь
		var lit := F.h(n, 2, 1021) > 0.5
		F.box(i, x + 8, y + 14, 11, 12, F.tone(c, -0.45))
		F.box(i, x + 10, y + 16, 7, 9, Color("ffb85a") if lit else Color("1e141e"))
		F.box(i, x + 13, y + 16, 1, 9, F.tone(WOODY, -0.3))
		if int(q[2]) > 48:
			F.box(i, x + 30, y + int(q[3]) - 27, 15, 27, F.tone(c, -0.4))
			F.plank(i, Rect2i(x + 32, y + int(q[3]) - 25, 11, 25), WOODY)
	# бельё
	F.line(i, Vector2(30, base - 100), Vector2(84, base - 92), 1, Color("e6d09a"))
	for k in 5:
		F.box(i, 34 + k * 9, base - 98 + k, 7, 11 + k % 3 * 3, [Color("c8463a"), Color("e8dcc0"), Color("2f8fa8"), Color("e0ac48"), Color("e8dcc0")][k])
	# лестница
	for x: int in [104, 113]:
		F.line(i, Vector2(x, base), Vector2(x + 4, base - 84), 2, TIMBER)
	for k in 10:
		F.box(i, 105 + k * 4 / 10, base - 6 - k * 8, 10, 2, F.tone(TIMBER, 0.2))
	return i


static func _bowl() -> Image:
	var i := F.blank(38, 26)
	F.ell(i, 18.5, 20, 17, 5, Color(0.1, 0.06, 0.08, 0.5))
	F.ell(i, 18.5, 14, 15, 9, Color("a8402f"))
	F.ell(i, 18.5, 10, 15, 6, F.tone(Color("a8402f"), 0.3))
	F.ell(i, 18.5, 10.5, 12, 4.4, Color("3a1c1c"))
	for k in 7:
		F.ell(i, 11 + k * 2.6, 10 + (k % 3), 2.2, 1.5, Color("f0c04a") if k % 2 else Color("ffe48a"))
	return i


static func _shard(frame: int) -> Image:
	var i := F.blank(14, 16)
	F.ell(i, 6.5, 8, 5.5, 6.5, Color("c8683c") if frame == 0 else Color("2478b4"))
	F.box(i, 3, 2, 8, 2, Color("e8c090"))
	F.box(i, 3, 7, 7, 1, Color("f1e3bd"))
	return i


# чинара: старое огромное дерево, под ним топчан
static func _chinor() -> Image:
	var i := F.blank(236, 184)
	var base := 182
	for x in range(-19, 20):
		for j in 84:
			var half := 13.0 + 6.0 * pow(1.0 - j / 84.0, 3.0) * 1.6
			if absf(x) <= half:
				var u := x / half
				var patch := F.h((x + 40) / 5, j / 9, 1031)
				var c := Color("a89a7c") if patch > 0.55 else (Color("8a7a5e") if patch > 0.2 else Color("cfc4a4"))
				F.px(i, 118 + x, base - j, F.tone(c, 0.12 - 0.6 * maxf(0.0, u) - 0.2 * maxf(0.0, -u - 0.4)))
	for q in [[118, 104, 60, 70], [118, 108, 176, 66], [116, 100, 118, 40]]:
		F.line(i, Vector2(q[0], q[1]), Vector2(q[2], q[3]), 9, Color("8a7a5e"))
		F.line(i, Vector2(q[0] - 3, q[1] - 2), Vector2(q[2] - 3, q[3] - 2), 2, Color("cfc4a4"))
	for pass_n in 3:
		for k in 150:
			var a := F.h(k, pass_n, 1032) * TAU
			var r := sqrt(F.h(k, pass_n + 5, 1032))
			var x := 118.0 + cos(a) * r * 104.0
			var y := 62.0 + sin(a) * r * 50.0
			var k2 := (0.30 - (y - 14.0) / 130.0) + (pass_n - 1) * 0.16 - (x - 118.0) / 620.0
			F.ell(i, x - pass_n * 2, y - pass_n * 4, 10.0 - pass_n * 2.4, 7.4 - pass_n * 1.8, F.tone(Color("4f8a3c"), k2 - 0.25))
	for k in 60:
		F.box(i, 20 + int(F.h(k, 1, 1033) * 190), 16 + int(F.h(k, 2, 1033) * 84), 2, 2, Color("b4d860"))
	# топчан с подушками
	F.box(i, 146, base - 26, 66, 5, WOODY)
	F.box(i, 146, base - 26, 66, 1, F.tone(WOODY, 0.5))
	F.box(i, 146, base - 31, 66, 6, Color("b0332e"))
	for k in 8:
		F.box(i, 149 + k * 8, base - 30, 3, 3, Color("f4dfa8"))
	for x: int in [148, 206]:
		F.box(i, x, base - 22, 4, 20, F.tone(WOODY, -0.2))
	for x in range(146, 212, 5):
		F.box(i, x, base - 42, 2, 12, F.tone(WOODY, 0.1))
	F.box(i, 146, base - 44, 66, 2, F.tone(WOODY, 0.3))
	F.ell(i, 160, base - 34, 7, 4, Color("2f8fa8"))
	F.ell(i, 198, base - 34, 7, 4, Color("e0ac48"))
	return i


# мавзолей, треснувший купол и гнездо аистов
static func _old_dome() -> Image:
	var i := F.blank(196, 170)
	var base := 168
	var brick := Color("a8977a")
	for x in 180:
		var top := 58 - (int(F.h(x / 7, 1, 1041) * 9) if x > 120 else 0)
		for j in top:
			var gap: bool = j % 5 == 4 or posmod(x + (j / 5) * 6, 12) == 0
			var hole: bool = F.h(x / 5, j / 5, 1042) > 0.94
			F.px(i, 8 + x, base - j, F.tone(brick, 0.08 - (0.2 if gap else 0.0) - (0.45 if hole else 0.0) - x / 700.0))
	for k in 3:
		var cx := 38 + k * 60
		F.box(i, cx - 15, base - 36, 30, 36, F.tone(brick, -0.25))
		F.ell(i, cx, base - 36, 15, 12, F.tone(brick, -0.25))
		F.box(i, cx - 11, base - 34, 22, 34, Color("1b131c"))
		F.ell(i, cx, base - 34, 11, 9, Color("1b131c"))
	var r := 60
	for j in 88:
		var t := j / 88.0
		var half := r * sqrt(maxf(0.0, 1.0 - pow(t, 2.2)))
		for x in range(-int(half), int(half) + 1):
			var u := x / maxf(1.0, half)
			# пролом справа наверху
			if u > 0.25 and t > 0.45 + 0.12 * sin(x * 0.7) and t < 0.86 and u < 0.95:
				F.px(i, 98 + x, base - 60 - j, F.tone(Color("2a1f2a"), 0.05 * (x % 3)))
				continue
			var tile := F.h((x + 90) / 4, j / 4, 1043)
			var c := Color("2f98a8") if tile > 0.45 else (Color("1f5f8c") if tile > 0.25 else brick)
			F.px(i, 98 + x, base - 60 - j, F.tone(c, 0.14 - 0.55 * maxf(0.0, u) - 0.25 * maxf(0.0, -u - 0.55) - (0.12 if j % 4 == 3 else 0.0)))
	for k in 7:
		F.line(i, Vector2(80 + (k % 2) * 6, base - 142 + k * 11), Vector2(80 + ((k + 1) % 2) * 6, base - 131 + k * 11), 1, Color("17202a"))
	# гнездо и аисты
	for k in 26:
		F.line(i, Vector2(78 + int(F.h(k, 1, 1044) * 26), base - 146 - int(F.h(k, 2, 1044) * 8)), Vector2(90 + int(F.h(k, 3, 1044) * 26), base - 148 - int(F.h(k, 4, 1044) * 6)), 1, F.tone(TIMBER, F.h(k, 5, 1044) * 0.6 - 0.4))
	F.ell(i, 94, base - 156, 9, 5, Color("f2ecdc"))
	F.box(i, 84, base - 156, 8, 3, Color("241c24"))
	F.line(i, Vector2(101, base - 157), Vector2(105, base - 165), 2, Color("f2ecdc"))
	F.box(i, 106, base - 166, 9, 2, Color("d8482f"))
	return i


static func _wisp(frame: int) -> Image:
	var i := F.blank(22, 32)
	for j in 24:
		var t := j / 24.0
		var half := 8.0 * sin(minf(1.0, (1.0 - t) * 1.7) * PI * 0.5) * (1.0 - t * 0.55)
		var sway := sin(t * 5.0 + frame * 2.1) * 3.0 * t
		for x in range(-int(half), int(half) + 1):
			var u := absf(x) / maxf(1.0, half)
			F.px(i, int(11 + x + sway), 29 - j, Color("eafffb") if u < 0.35 and t < 0.6 else (Color("7ff4e2") if u < 0.75 else Color("27b8b0")))
	F.box(i, 7, 20, 3, 4, Color("0f4a58"))
	F.box(i, 13, 20, 3, 4, Color("0f4a58"))
	return i


# домашний горн: кирпич, угли, мехи сбоку
static func _horn() -> Image:
	var i := F.blank(60, 62)
	for y in range(20, 60):
		for x in range(6, 46):
			var gap: bool = y % 6 == 5 or posmod(x + (y / 6) * 5, 10) == 0
			F.px(i, x, y, F.tone(Color("a4603c"), 0.12 - x / 120.0 - (0.28 if gap else 0.0)))
	F.box(i, 3, 16, 46, 5, F.tone(STONE, 0.05))
	F.box(i, 3, 16, 46, 1, F.tone(STONE, 0.5))
	F.ell(i, 26, 16, 18, 5, Color("2a1418"))
	for k in 16:
		F.ell(i, 13 + F.h(k, 1, 1051) * 27, 14 + F.h(k, 2, 1051) * 4, 2.4, 2.0, Color("ffb43c") if k % 3 else Color("e0561e"))
	F.ell(i, 26, 44, 11, 11, Color("1c1014"))
	F.ell(i, 26, 46, 8, 7, Color("e0561e"))
	F.ell(i, 26, 48, 5, 4, Color("ffd060"))
	F.box(i, 47, 34, 10, 16, Color("6a3a28"))
	for k in 4:
		F.box(i, 47, 35 + k * 4, 10, 1, Color("2a1614"))
	F.box(i, 45, 40, 3, 4, IRON)
	F.box(i, 54, 28, 2, 8, TIMBER)
	return i


static func _ingot() -> Image:
	var i := F.blank(14, 8)
	F.box(i, 1, 2, 12, 5, IRON)
	F.box(i, 2, 1, 10, 2, F.tone(IRON, 0.5))
	F.box(i, 1, 6, 12, 1, F.tone(IRON, -0.4))
	return i


static func _ingots() -> Image:
	var i := F.blank(36, 26)
	for q in [[3, 17], [18, 17], [10, 11], [11, 5]]:
		F.box(i, q[0], q[1], 14, 6, IRON)
		F.box(i, q[0] + 1, q[1] - 1, 12, 2, F.tone(IRON, 0.55))
		F.box(i, q[0], q[1] + 5, 14, 1, F.tone(IRON, -0.45))
	F.box(i, 15, 3, 2, 21, Color("d8c08a"))
	return i


# медный кувшин с печатью; 1 — пробка выбита
static func _jinn_jug(frame: int) -> Image:
	var i := F.blank(36, 48)
	var c := Color("b8743a")
	F.ell(i, 17.5, 44, 11, 3, F.tone(c, -0.5))
	F.lathe(i, 17.5, 10, F.curve([[0, 4.0], [5, 4.4], [10, 9.0], [18, 13.5], [26, 11.0], [34, 7.0]]), c, 0.6)
	for x in range(-11, 12):
		if absi(x) % 4 < 2:
			F.box(i, 17 + x, 25, 2, 2, Color("3fc0d0"))
	F.box(i, 7, 22, 22, 1, Color("f0c878"))
	F.box(i, 7, 29, 22, 1, Color("f0c878"))
	for k in 12:
		var a := -PI * 0.55 + k * PI * 1.05 / 11.0
		F.box(i, int(28 + cos(a) * 5), int(19 + sin(a) * 9), 2, 2, F.tone(c, -0.1))
	if frame == 0:
		F.box(i, 13, 5, 10, 6, Color("8a2f2a"))
		F.box(i, 15, 3, 6, 3, Color("a8402f"))
		F.box(i, 16, 7, 4, 3, Color("f0c878"))
	else:
		F.ell(i, 17.5, 10, 4.4, 1.8, Color("0c1424"))
	return i


# джинн: 0 — руки скрещены, 1 — колдует, 2 — выдохся
static func _jinn(frame: int) -> Image:
	var i := F.blank(104, 112)
	var c := Color("3f7fd0")
	var cx := 52
	# хвост из дыма закручивается к земле
	for j in 50:
		var t := j / 50.0
		var x := cx + sin(t * 5.5) * 11.0 * t
		F.ell(i, x, 62 + j * 0.96, 17.0 * (1.0 - t) + 2.5, 5.0, F.tone(c, -0.1 - t * 0.25))
		F.ell(i, x - 5 * (1.0 - t), 61 + j * 0.96, 6.0 * (1.0 - t) + 1.0, 3.0, F.tone(c, 0.22 - t * 0.2))
	# грудь и плечи
	F.ell(i, cx, 50, 21, 17, F.tone(c, -0.05))
	F.ell(i, cx - 8, 46, 10, 9, F.tone(c, 0.22))
	F.ell(i, cx + 8, 46, 10, 9, F.tone(c, 0.08))
	F.box(i, cx - 1, 42, 2, 18, F.tone(c, -0.35))
	F.box(i, cx - 18, 62, 36, 6, Color("a8352f"))
	F.box(i, cx - 18, 62, 36, 1, Color("f0c050"))
	F.ell(i, cx, 65, 4, 4, Color("f0c050"))
	# руки
	if frame == 1:
		for sx: int in [-1, 1]:
			F.line(i, Vector2(cx + sx * 20, 44), Vector2(cx + sx * 36, 28), 9, F.tone(c, 0.05 - 0.12 * sx))
			F.line(i, Vector2(cx + sx * 36, 28), Vector2(cx + sx * 32, 9), 8, F.tone(c, 0.12 - 0.12 * sx))
			F.box(i, cx + sx * 33 - 5, 15, 11, 5, Color("f0c050"))
			F.ell(i, cx + sx * 32, 7, 7, 7, Color(1.0, 0.6, 0.2, 0.7))
			F.ell(i, cx + sx * 32, 7, 4, 4, Color("fff0a0"))
	elif frame == 2:
		for sx: int in [-1, 1]:
			F.line(i, Vector2(cx + sx * 20, 44), Vector2(cx + sx * 29, 64), 9, F.tone(c, -0.02 - 0.12 * sx))
			F.line(i, Vector2(cx + sx * 29, 64), Vector2(cx + sx * 27, 80), 7, F.tone(c, -0.1 - 0.1 * sx))
			F.box(i, cx + sx * 28 - 5, 72, 10, 5, Color("f0c050"))
	else:
		for sx: int in [-1, 1]:
			F.line(i, Vector2(cx + sx * 20, 43), Vector2(cx + sx * 25, 54), 9, F.tone(c, 0.05 - 0.12 * sx))
		F.line(i, Vector2(cx - 24, 56), Vector2(cx + 14, 50), 8, F.tone(c, 0.18))
		F.line(i, Vector2(cx + 24, 56), Vector2(cx - 12, 55), 8, F.tone(c, -0.02))
		F.box(i, cx - 20, 50, 5, 9, Color("f0c050"))
		F.box(i, cx + 15, 51, 5, 9, Color("d8a030"))
	# голова: чалма, рога, борода
	F.ell(i, cx, 26, 11, 12, F.tone(c, 0.14))
	for sx: int in [-1, 1]:
		F.line(i, Vector2(cx + sx * 9, 15), Vector2(cx + sx * 17, 6), 4, Color("e8dcc0"))
		F.line(i, Vector2(cx + sx * 17, 7), Vector2(cx + sx * 16, 1), 2, Color("fff6dc"))
		F.line(i, Vector2(cx + sx * 11, 26), Vector2(cx + sx * 16, 22), 3, F.tone(c, 0.05))
		F.ell(i, cx + sx * 15, 27, 1.6, 1.6, Color("f0c050"))
	F.ell(i, cx, 14, 13, 6.5, Color("e6b43c"))
	F.ell(i, cx - 3, 11, 9, 4.6, Color("ffd86a"))
	F.line(i, Vector2(cx - 12, 15), Vector2(cx + 9, 9), 2, Color("b07a20"))
	F.ell(i, cx, 14, 3, 3, Color("d8342f"))
	F.box(i, cx - 7, 22, 5, 2, Color("14203c"))
	F.box(i, cx + 3, 22, 5, 2, Color("14203c"))
	F.box(i, cx - 7, 24, 5, 3, Color("fff0a0") if frame != 2 else Color("8ab0d8"))
	F.box(i, cx + 3, 24, 5, 3, Color("fff0a0") if frame != 2 else Color("8ab0d8"))
	F.box(i, cx - 1, 25, 3, 5, F.tone(c, -0.15))
	for x in range(-7, 8):
		F.box(i, cx + x, 31, 1, 12 - absi(x), Color("16264a"))
	F.box(i, cx - 4, 32, 9, 2, Color("fff6e0") if frame == 1 else Color("0c1428"))
	return F.rim(i)


static func _piyoz() -> Image:
	var i := F.blank(24, 28)
	F.lathe(i, 11.5, 6, F.curve([[0, 1.5], [4, 3.0], [9, 9.0], [14, 8.6], [19, 2.0]]), Color("b8683a"), 0.6)
	for x: int in [6, 9, 13, 16]:
		F.line(i, Vector2(11.5, 9), Vector2(x, 19), 1, Color("8a4426"))
	for x: int in [8, 11, 15]:
		F.line(i, Vector2(11, 7), Vector2(x, 0), 1, Color("7aa848"))
	return i


static func _sabzi() -> Image:
	var i := F.blank(28, 30)
	for k in 19:
		F.ell(i, 17 - k * 0.6, 9 + k, 5.2 - k * 0.24, 1.8, F.tone(Color("f0a030"), 0.2 - k * 0.02))
	for k in 5:
		F.box(i, 11 - k % 2 * 2 + (4 - k), 12 + k * 3, 4, 1, Color("c87418"))
	for x: int in [13, 17, 21, 24]:
		F.line(i, Vector2(17, 8), Vector2(x, 0), 2, Color("5a9a3c"))
	return i


# полотно на жерди: четыре узора, у каждого два колыхания
static func _silk(frame: int) -> Image:
	var i := F.blank(40, 46)
	for x: int in [2, 36]:
		F.box(i, x, 2, 3, 43, TIMBER)
		F.box(i, x + 2, 2, 1, 43, F.tone(TIMBER, -0.4))
	F.box(i, 0, 3, 40, 3, F.tone(TIMBER, 0.15))
	var pal: Array = [[Color("c8324a"), Color("f2c14a"), Color("fff0d8")], [Color("1f7fa8"), Color("e8e0c8"), Color("e05a3a")], [Color("7a3a9a"), Color("4ac0a8"), Color("f6d860")], [Color("2f8a5a"), Color("f0e0b0"), Color("c83a6a")]][frame / 2 % 4]
	for x in 32:
		var wave := sin(x * 0.55 + (frame % 2) * 1.4)
		for y in range(6, 41 + int(wave * 1.5)):
			# хан-атлас: размытые «огурцы» и гребёнки
			var u := posmod(x + 1, 16) - 8
			var v := posmod(y + (x + 1) / 16 * 9, 18) - 9
			var d := absf(u) * 1.1 + absf(v) * (0.8 + 0.3 * float(x % 2))
			var q: Color = pal[2] if d < 2.6 else (pal[1] if d < 6.0 else pal[0])
			F.px(i, 4 + x, y, F.tone(q, wave * 0.16 - (0.18 if y < 9 else 0.0)))
	return i


static func _shield_rack(frame: int) -> Image:
	var i := F.blank(46, 40)
	var cols := [Color("a8352f"), Color("2a7f86"), Color("c9a24a")]
	if frame == 1:
		F.box(i, 2, 28, 42, 3, F.tone(TIMBER, -0.2))
		for k in 3:
			F.ell(i, 9 + k * 14, 31 - k % 2 * 4, 8, 5, cols[k])
			F.ell(i, 9 + k * 14, 30 - k % 2 * 4, 3, 2, F.tone(Color("d8c890"), 0.1))
		return i
	for x: int in [2, 41]:
		F.box(i, x, 4, 3, 35, TIMBER)
	F.box(i, 1, 8, 44, 3, F.tone(TIMBER, 0.12))
	F.box(i, 1, 30, 44, 3, F.tone(TIMBER, -0.15))
	for k in 3:
		F.ell(i, 9 + k * 14, 20, 7, 9, cols[k])
		F.ell(i, 8 + k * 14, 17, 4, 5, F.tone(cols[k], 0.2))
		F.ell(i, 9 + k * 14, 20, 2.6, 3, Color("e8d8a0"))
		for a in 6:
			F.px(i, 9 + k * 14 + int(round(cos(a * TAU / 6) * 5)), 20 + int(round(sin(a * TAU / 6) * 7)), Color("f0e0b0"))
	return i


# витрина ювелира: 0 рубин, 1 жемчуг, 2 перстень, 3 пусто
static func _gem_case(frame: int) -> Image:
	var i := F.blank(34, 28)
	F.slab(i, Rect2i(2, 12, 30, 15), Color("7a4a30"), Color("4a2a20"))
	F.box(i, 4, 20, 26, 1, Color("d8a848"))
	for k in 5:
		F.ell(i, 6 + k * 5.5, 23.5, 1.6, 1.6, Color("2fb0b8"))
	F.box(i, 5, 9, 24, 8, Color("5a1f3a"))
	F.box(i, 7, 10, 20, 5, Color("8a2f50"))
	if frame == 0:
		F.ell(i, 17, 9, 4.4, 4.4, Color("e02848"))
		F.ell(i, 15.6, 7.6, 1.6, 1.6, Color("ffb0b8"))
	elif frame == 1:
		for k in 7:
			F.ell(i, 9 + k * 2.6, 9 + sin(k * PI / 6.0) * 3.0, 1.7, 1.7, Color("f6f0e6"))
	elif frame == 2:
		F.ell(i, 17, 11, 4.4, 3.6, Color("e8b840"))
		F.ell(i, 17, 11, 2.2, 1.6, Color("8a2f50"))
		F.ell(i, 17, 6.6, 3, 2.6, Color("35c4c8"))
	return i


static func _loupe() -> Image:
	var i := F.blank(16, 16)
	F.ell(i, 7, 7, 6.4, 6.4, Color("e0ae44"))
	F.ell(i, 7, 7, 4.8, 4.8, Color("a8e8f4"))
	F.ell(i, 7, 8, 2.4, 2.4, Color("20304a"))
	F.box(i, 4, 4, 2, 2, Color("ffffff"))
	F.line(i, Vector2(11, 11), Vector2(14, 14), 2, Color("8a5a2a"))
	return i


static func _pepper(frame: int) -> Image:
	var i := F.blank(28, 28)
	var c := Color("c8a878")
	if frame == 1:
		F.ell(i, 14, 22, 12, 5, Color("c83a20"))
		F.ell(i, 9, 20, 7, 5, F.tone(c, -0.1))
		F.ell(i, 18, 21, 5, 2.4, Color("e8603a"))
		return i
	F.lathe(i, 13.5, 11, F.curve([[0, 8.0], [7, 11.0], [13, 11.6], [15, 9.0]]), c, 0.4)
	F.ell(i, 13.5, 11, 8.4, 4, F.tone(c, 0.2))
	F.ell(i, 13.5, 9.4, 7, 4.6, Color("d8421f"))
	F.ell(i, 12, 7.6, 4, 2.6, Color("f0683a"))
	F.line(i, Vector2(10, 19), Vector2(17, 22), 3, Color("d8301c"))
	F.box(i, 8, 17, 3, 2, Color("4a8a3a"))
	return i


# 0 — звено плетня, 1 — калитка закрыта, 2 — открыта
static func _fence(frame: int) -> Image:
	var i := F.blank(30, 22)
	if frame == 2:
		F.box(i, 1, 2, 3, 19, TIMBER)
		F.box(i, 26, 2, 3, 19, TIMBER)
		for k in 3:
			F.line(i, Vector2(3, 6 + k * 5), Vector2(9, 9 + k * 5), 2, F.tone(TIMBER, 0.1))
		return i
	for x: int in ([1, 9, 17, 25] if frame == 0 else [1, 26]):
		F.box(i, x, 2, 3, 19, TIMBER)
		F.box(i, x, 1, 3, 2, F.tone(TIMBER, 0.3))
	for k in 3:
		F.box(i, 0, 6 + k * 5, 30, 2, F.tone(TIMBER, 0.12 - 0.1 * k))
	if frame == 1:
		F.line(i, Vector2(4, 18), Vector2(25, 6), 2, F.tone(TIMBER, -0.2))
		F.box(i, 12, 9, 6, 5, Color("c83a2a"))
	return i


# арба с огромным колесом и ослик
static func _arba(frame: int) -> Image:
	var i := F.blank(76, 48)
	var d := Color("8a8078")
	# ослик
	for x: int in [54, 59, 65, 69]:
		F.box(i, x, 34, 3, 12, F.tone(d, -0.2))
	F.ell(i, 61, 29, 11, 7.5, d)
	F.ell(i, 60, 26, 9, 4, F.tone(d, 0.18))
	F.line(i, Vector2(68, 26), Vector2(71, 16), 6, d)
	F.ell(i, 71, 15 + frame, 4.6, 4, F.tone(d, 0.08))
	F.box(i, 72, 16 + frame, 4, 4, F.tone(d, 0.35))
	F.line(i, Vector2(69, 12 + frame), Vector2(67, 5 + frame), 2, d)
	F.line(i, Vector2(72, 12 + frame), Vector2(73, 5 + frame), 2, F.tone(d, -0.1))
	F.box(i, 71, 14 + frame, 1, 1, F.INK)
	F.box(i, 54, 22, 12, 7, Color("b8323a"))
	F.box(i, 54, 27, 12, 2, Color("f0c050"))
	# кузов и мешки
	F.box(i, 38, 29, 22, 2, TIMBER)
	F.ell(i, 14, 19, 9, 7, Color("cbb084"))
	F.ell(i, 28, 18, 9, 8, Color("b89868"))
	F.box(i, 25, 11, 7, 3, Color("a8352f"))
	F.slab(i, Rect2i(3, 23, 38, 8), F.tone(TIMBER, 0.1), F.tone(TIMBER, -0.3))
	for k in 6:
		F.box(i, 5 + k * 6, 25, 4, 4, Color("2a8f98") if k % 2 == 0 else Color("e8c860"))
	# колесо
	for a in 40:
		var v := Vector2.from_angle(a * TAU / 40.0)
		F.box(i, int(22 + v.x * 14), int(32 + v.y * 14), 2, 2, F.tone(TIMBER, -0.25))
	for a in 5:
		F.line(i, Vector2(22, 32) - Vector2.from_angle(a * PI / 5.0) * 13.0, Vector2(22, 32) + Vector2.from_angle(a * PI / 5.0) * 13.0, 1, F.tone(TIMBER, -0.1))
	F.ell(i, 22, 32, 3, 3, Color("d8a848"))
	return i


# каменная плашка со светящимся знаком
static func _rune(id: String) -> Image:
	var i := F.blank(18, 22)
	var d: Dictionary = preload("res://runes.gd").LIST.get(id, {})
	F.ell(i, 8.5, 11, 8, 10, Color("2a2f3e"))
	F.ell(i, 8.0, 10.5, 7, 9, Color("3c4456"))
	if d.is_empty():
		return i
	for l in d["line"]:
		F.line(i, Vector2(5 + l[0] * 0.9, 6 + l[1]), Vector2(5 + l[2] * 0.9, 6 + l[3]), 2, F.tone(d["hue"], -0.25))
	for l in d["line"]:
		F.line(i, Vector2(5 + l[0] * 0.9, 6 + l[1]), Vector2(5 + l[2] * 0.9, 6 + l[3]), 1, d["hue"])
	return i


# камень с письменами: 0 — светится, 1 — потух
static func _rune_stone(frame: int) -> Image:
	var i := F.blank(40, 62)
	var c := Color("7a8290")
	F.ell(i, 20, 57, 17, 4, F.tone(c, -0.45))
	for y in 54:
		var half := 9.0 + 5.0 * sqrt(clampf(y / 14.0, 0.0, 1.0)) + sin(y * 0.4) * 0.7
		for x in range(int(20 - half), int(20 + half)):
			var u := (x - 20) / half
			F.px(i, x, 3 + y, F.tone(c, 0.16 - 0.42 * maxf(0.0, u) - 0.12 * float(posmod(x * 7 + y * 13, 11) == 0)))
	F.line(i, Vector2(12, 8), Vector2(17, 16), 1, F.tone(c, -0.5))
	F.line(i, Vector2(29, 40), Vector2(25, 50), 1, F.tone(c, -0.5))
	var hue := Color("7af0d0") if frame == 0 else F.tone(c, -0.35)
	var ids := ["temir", "yashin", "ot", "muz", "soya", "oltin"]
	for k in 6:
		for l in preload("res://runes.gd").LIST[ids[k]]["line"]:
			var o := Vector2(11 + k % 2 * 11, 11 + k / 2 * 13)
			F.line(i, o + Vector2(l[0], l[1]) * 0.85, o + Vector2(l[2], l[3]) * 0.85, 1, hue)
	for k in 5:
		F.ell(i, 8 + k * 6, 57 - k % 2, 3, 1.6, Color("5a8a4a"))
	return i


# оживший воин Тимура: 0,1 шаг, 2 замах, 3 удар, 4 груда костей
static func _undead(frame: int) -> Image:
	var i := F.blank(48, 46)
	var b := Color("e2d8bc")
	var arm := Color("5f7a80")
	if frame == 4:
		F.ell(i, 23, 41, 14, 3.6, F.tone(b, -0.4))
		for k in 6:
			F.line(i, Vector2(11 + k * 4, 41 - k % 2 * 3), Vector2(17 + k * 4, 38 + k % 3 * 2), 2, F.tone(b, -0.1 * (k % 3)))
		F.ell(i, 25, 35, 5.4, 5, b)
		F.box(i, 22, 34, 2, 3, F.INK)
		F.box(i, 27, 34, 2, 3, F.INK)
		F.lathe(i, 14, 32, F.curve([[0, 1.0], [3, 4.5], [7, 6.0]]), arm, 0.4)
		return i
	var s := 2 if frame == 1 else 0
	# ноги
	F.line(i, Vector2(20, 30), Vector2(18 - s, 43), 2, b)
	F.line(i, Vector2(27, 30), Vector2(29 + s, 43), 2, F.tone(b, -0.15))
	F.box(i, 16 - s, 42, 5, 2, F.tone(b, -0.1))
	F.box(i, 28 + s, 42, 5, 2, F.tone(b, -0.2))
	# рёбра и ржавые пластины
	F.box(i, 22, 17, 3, 13, F.tone(b, -0.1))
	for k in 4:
		F.box(i, 18, 18 + k * 3, 11, 1, b)
	F.slab(i, Rect2i(17, 24, 13, 8), arm, F.tone(arm, -0.35))
	for k in 3:
		F.box(i, 18 + k * 4, 26, 3, 2, F.tone(arm, 0.25))
	F.box(i, 17, 31, 13, 2, Color("7a3a2a"))
	F.ell(i, 17, 18, 4, 3, F.tone(arm, 0.1))
	F.ell(i, 30, 18, 4, 3, F.tone(arm, -0.1))
	# череп в остром шлеме
	F.ell(i, 24, 12, 5.6, 5.4, b)
	F.box(i, 21, 15, 7, 3, F.tone(b, -0.08))
	F.box(i, 22, 17, 1, 1, F.INK)
	F.box(i, 25, 17, 1, 1, F.INK)
	F.box(i, 21, 11, 3, 3, F.INK)
	F.box(i, 26, 11, 3, 3, F.INK)
	F.box(i, 22, 12, 1, 1, Color("5af0ff"))
	F.box(i, 27, 12, 1, 1, Color("5af0ff"))
	F.lathe(i, 24, 1, F.curve([[0, 0.6], [3, 1.6], [6, 5.0], [9, 6.6]]), arm, 0.45)
	F.box(i, 18, 9, 13, 1, Color("c8a050"))
	# щит за спиной и рука с саблей
	F.line(i, Vector2(17, 20), Vector2(13, 27), 2, b)
	F.ell(i, 12, 27, 4.4, 5.4, Color("7a4a30"))
	F.ell(i, 12, 27, 1.6, 1.8, Color("c8a050"))
	if frame == 2:
		F.line(i, Vector2(31, 19), Vector2(36, 12), 2, b)
		F.line(i, Vector2(36, 12), Vector2(30, 1), 2, Color("c8d4dc"))
	elif frame == 3:
		F.line(i, Vector2(31, 20), Vector2(38, 23), 2, b)
		F.line(i, Vector2(38, 23), Vector2(47, 27), 2, Color("e6f0f6"))
	else:
		F.line(i, Vector2(31, 20), Vector2(35, 27), 2, b)
		F.line(i, Vector2(35, 27), Vector2(42, 17), 2, Color("b8c4cc"))
	return i


# малый джинн из огня: 0 летит, 1 раздувается перед броском
static func _imp(frame: int) -> Image:
	var i := F.blank(32, 40)
	var c := Color("e0602a")
	for j in 16:
		var t := j / 16.0
		F.ell(i, 15.5 + sin(t * 5.0) * 4.0 * t, 23 + j, 7.0 * (1.0 - t) + 1.0, 2.0, F.tone(c, -0.05 - t * 0.3))
	F.ell(i, 15.5, 20, 8, 6, c)
	F.ell(i, 13, 18, 4, 3, F.tone(c, 0.25))
	F.ell(i, 15.5, 11, 7, 7, F.tone(c, 0.08))
	F.line(i, Vector2(10, 6), Vector2(6, 1), 2, Color("ffe0a0"))
	F.line(i, Vector2(21, 6), Vector2(25, 1), 2, Color("ffe0a0"))
	F.box(i, 11, 9, 4, 3, Color("fff6b0"))
	F.box(i, 17, 9, 4, 3, Color("fff6b0"))
	F.box(i, 13, 10, 1, 2, F.INK)
	F.box(i, 18, 10, 1, 2, F.INK)
	if frame == 1:
		F.ell(i, 15.5, 15.4, 3, 2.4, Color("4a1010"))
		F.line(i, Vector2(8, 19), Vector2(3, 11), 3, c)
		F.line(i, Vector2(23, 19), Vector2(28, 11), 3, F.tone(c, -0.1))
		F.ell(i, 3, 9, 3, 3, Color("ffd24a"))
		F.ell(i, 28, 9, 3, 3, Color("ffd24a"))
	else:
		F.box(i, 12, 15, 7, 1, Color("4a1010"))
		F.box(i, 13, 16, 1, 1, Color("fff6e0"))
		F.box(i, 17, 16, 1, 1, Color("fff6e0"))
		F.line(i, Vector2(8, 19), Vector2(5, 25), 3, c)
		F.line(i, Vector2(23, 19), Vector2(26, 25), 3, F.tone(c, -0.1))
	return i


# дэв: рогатый великан с дубиной. 0,1 шаг, 2 замах, 3 врезался и видит звёзды
static func _dev(frame: int) -> Image:
	var i := F.blank(92, 84)
	var c := Color("9a4438")
	var cx := 42
	var s := 3 if frame == 1 else 0
	var y := 3 if frame == 3 else 0
	# ноги и шаровары
	for sx: int in [-1, 1]:
		var fx := cx + sx * (10 + (s if sx > 0 else -s))
		F.box(i, fx - 5, 66, 11, 13, F.tone(c, -0.1 - 0.1 * sx))
		F.box(i, fx - 7, 77, 15, 5, F.tone(c, -0.25))
		for k in 3:
			F.box(i, fx - 6 + k * 5, 80, 3, 2, Color("e8dcc0"))
	F.ell(i, cx, 62 + y, 21, 10, Color("3f6a5a"))
	F.ell(i, cx - 7, 60 + y, 9, 7, Color("4f8270"))
	for k in 7:
		F.box(i, cx - 17 + k * 5, 66 + y, 3, 3, Color("d8b050"))
	F.box(i, cx - 21, 52 + y, 43, 5, Color("6a3a22"))
	F.ell(i, cx, 54 + y, 5, 4.4, Color("e8c050"))
	F.ell(i, cx, 54 + y, 2.4, 2.2, Color("c83a2a"))
	# туловище с брюхом
	F.ell(i, cx, 40 + y, 23, 16, c)
	F.ell(i, cx - 8, 35 + y, 11, 8, F.tone(c, 0.18))
	F.ell(i, cx + 1, 46 + y, 14, 8, F.tone(c, 0.12))
	F.box(i, cx, 47 + y, 2, 2, F.tone(c, -0.4))
	for k in 5:
		F.box(i, cx - 8 + k * 4, 33 + y + k % 2, 2, 3, F.tone(c, -0.35))
	# руки
	F.line(i, Vector2(cx - 20, 33 + y), Vector2(cx - 29, 48 + y), 10, F.tone(c, 0.08))
	F.ell(i, cx - 30, 51 + y, 6, 5.4, F.tone(c, 0.02))
	F.box(i, cx - 33, 43 + y, 9, 4, Color("d8b050"))
	if frame == 2:
		F.line(i, Vector2(cx + 20, 32), Vector2(cx + 27, 16), 10, F.tone(c, -0.1))
		F.line(i, Vector2(cx + 27, 14), Vector2(cx + 8, 3), 7, Color("7a5230"))
		F.ell(i, cx + 6, 4, 9, 4, Color("8a6038"))
		F.ell(i, cx + 28, 14, 6, 5, F.tone(c, -0.05))
	else:
		F.line(i, Vector2(cx + 20, 33 + y), Vector2(cx + 28, 47 + y), 10, F.tone(c, -0.12))
		F.line(i, Vector2(cx + 30, 52 + y), Vector2(cx + 37, 24 + y), 6, Color("7a5230"))
		F.ell(i, cx + 38, 22 + y, 7, 11, Color("8a6038"))
		for k in 4:
			F.box(i, cx + 33 + k % 2 * 8, 15 + y + k * 4, 3, 3, Color("c8d0d8"))
		F.ell(i, cx + 30, 50 + y, 6, 5.4, F.tone(c, -0.05))
	# голова: рога, клыки, маленькие глаза близко друг к другу
	F.ell(i, cx, 18 + y, 14, 12, F.tone(c, 0.06))
	F.ell(i, cx - 4, 13 + y, 7, 5, F.tone(c, 0.2))
	for sx: int in [-1, 1]:
		F.line(i, Vector2(cx + sx * 11, 11 + y), Vector2(cx + sx * 21, 7 + y), 5, Color("d8ccac"))
		F.line(i, Vector2(cx + sx * 21, 7 + y), Vector2(cx + sx * 22, maxi(0, y - 1)), 3, Color("fff6dc"))
		F.ell(i, cx + sx * 14, 20 + y, 3, 4, F.tone(c, -0.1))
		F.ell(i, cx + sx * 15, 25 + y, 2, 2, Color("e8c050"))
	F.box(i, cx - 8, 14 + y, 17, 2, F.tone(c, -0.45))
	for sx: int in [-1, 1]:
		F.ell(i, cx + sx * 4.5, 18 + y, 2.8, 2.6, Color("fff0b0"))
		if frame == 3:
			F.box(i, int(cx + sx * 4.5) - 1, 17 + y, 3, 3, Color("8a2020"))
		else:
			F.box(i, int(cx + sx * 4.5) - (1 if sx > 0 else 0), 18 + y, 2, 2, F.INK)
	F.ell(i, cx, 23 + y, 4.6, 3, F.tone(c, -0.12))
	F.box(i, cx - 3, 23 + y, 2, 1, F.INK)
	F.box(i, cx + 2, 23 + y, 2, 1, F.INK)
	F.box(i, cx - 8, 27 + y, 17, 3 if frame != 3 else 4, Color("3a1010"))
	for sx: int in [-1, 1]:
		F.box(i, cx + sx * 7, 23 + y, 2, 6, Color("fff6e0"))
	return i


static func _spikes() -> Image:
	var i := F.blank(12, 40)
	F.lathe(i, 5.5, 2, F.curve([[0, 0.5], [8, 2.6], [36, 3.0]]), Color("7a8490"), 0.5)
	F.box(i, 1, 14, 10, 2, Color("c8a050"))
	F.box(i, 1, 30, 10, 2, Color("c8a050"))
	F.ell(i, 5.5, 38, 5, 2, Color("3a3440"))
	return i


# лестница вниз в темноту
static func _pit_stair() -> Image:
	var i := F.blank(52, 40)
	F.slab(i, Rect2i(1, 1, 50, 38), Color("8a8478"), Color("5a5450"))
	F.box(i, 5, 5, 42, 30, Color("08060c"))
	for k in 5:
		F.box(i, 7 + k * 2, 30 - k * 5, 38 - k * 4, 4, F.tone(Color("8a8478"), -0.1 - k * 0.17))
	for x: int in [2, 46]:
		F.box(i, x, 3, 4, 4, Color("c8a050"))
	return i


# марид, старший джинн: 0 парит, 1 колдует, 2 сидит в кувшине, одни глаза видно
static func _marid(frame: int) -> Image:
	var i := F.blank(84, 92)
	var c := Color("58a0dc")
	var gold := Color("e0b04a")
	if frame == 2:
		var clay := Color("b06a3a")
		F.lathe(i, 41, 34, F.curve([[0, 13.0], [4, 15.0], [8, 11.0], [14, 17.0], [28, 27.0], [42, 25.0], [54, 13.0]]), clay, 0.5)
		F.ell(i, 41, 37, 13, 4, Color("0c0a18"))
		for k in 7:
			F.box(i, 18 + k * 7, 59 + (k % 2) * 2, 4, 4, Color("2f8f9a"))
			F.box(i, 19 + k * 7, 60 + (k % 2) * 2, 2, 2, Color("f0e0b0"))
		F.box(i, 17, 66, 49, 2, gold)
		for sx: int in [-1, 1]:
			F.line(i, Vector2(41 + sx * 13, 44), Vector2(41 + sx * 25, 52), 4, F.tone(clay, -0.1 * sx))
			F.line(i, Vector2(41 + sx * 25, 52), Vector2(41 + sx * 22, 62), 4, F.tone(clay, -0.15))
			F.ell(i, 41 + sx * 5, 36, 3, 2.6, Color("fff6b0"))
			F.box(i, 41 + sx * 5, 36, 2, 2, F.INK)
		F.ell(i, 41, 28, 9, 5, F.tone(c, 0.35))
		F.ell(i, 44, 20, 5, 4, F.tone(c, 0.5))
		return i
	# хвост дыма
	for j in 36:
		var t := j / 36.0
		F.ell(i, 41 + sin(t * 6.0) * 9.0 * t, 54 + j, 17.0 * (1.0 - t) + 2.0, 3.0, F.tone(c, 0.05 - t * 0.35))
	# пояс и грудь
	F.ell(i, 41, 42, 21, 14, c)
	F.ell(i, 34, 38, 9, 7, F.tone(c, 0.2))
	F.ell(i, 48, 38, 8, 6, F.tone(c, 0.1))
	F.box(i, 25, 52, 33, 5, Color("a83a4a"))
	F.box(i, 25, 52, 33, 1, gold)
	F.ell(i, 41, 54, 4, 3.6, gold)
	# руки с браслетами
	for sx: int in [-1, 1]:
		var elbow := Vector2(41 + sx * 28, 44)
		var hand := Vector2(41 + sx * 17, 54)
		if frame == 1:
			elbow = Vector2(41 + sx * 29, 30)
			hand = Vector2(41 + sx * 33, 13)
		F.line(i, Vector2(41 + sx * 19, 36), elbow, 9, F.tone(c, -0.06 * sx))
		F.line(i, elbow, hand, 7, F.tone(c, 0.05 - 0.06 * sx))
		F.ell(i, elbow.lerp(hand, 0.7).x, elbow.lerp(hand, 0.7).y, 5, 3, gold)
		F.ell(i, hand.x, hand.y, 5, 4.6, F.tone(c, 0.12))
		if frame == 1:
			F.ell(i, hand.x, hand.y - 5, 6, 6, Color("8ae0ff"))
			F.ell(i, hand.x, hand.y - 5, 3, 3, Color("f0fcff"))
	# голова: чалма, брови, борода клином
	F.ell(i, 41, 21, 12, 11, F.tone(c, 0.1))
	for sx: int in [-1, 1]:
		F.line(i, Vector2(41 + sx * 11, 20), Vector2(41 + sx * 18, 15), 4, F.tone(c, 0.02))
		F.ell(i, 41 + sx * 13, 25, 2, 2, gold)
	F.lathe(i, 41, 27, F.curve([[0, 9.0], [5, 7.0], [11, 3.0], [15, 0.8]]), Color("1c2440"), 0.35)
	F.box(i, 35, 27, 13, 2, Color("1c2440"))
	F.box(i, 38, 29, 7, 2 if frame == 0 else 4, Color("f8f0e0") if frame == 0 else Color("40101c"))
	for sx: int in [-1, 1]:
		F.line(i, Vector2(41 + sx * 3, 19), Vector2(41 + sx * 9, 16), 2, Color("1c2440"))
		F.ell(i, 41 + sx * 5, 21, 2.8, 2.2, Color("fff6b0"))
		F.box(i, 41 + sx * 5, 21, 2, 2, F.INK)
	F.ell(i, 41, 10, 14, 7, Color("e8e0d0"))
	F.line(i, Vector2(29, 12), Vector2(50, 5), 3, Color("c8bca8"))
	F.line(i, Vector2(33, 15), Vector2(53, 9), 3, Color("c8bca8"))
	F.ell(i, 41, 8, 3.4, 3.4, gold)
	F.ell(i, 41, 8, 1.8, 1.8, Color("d8343a"))
	F.line(i, Vector2(41, 5), Vector2(45, 0), 2, Color("8ae0ff"))
	return i
