extends RefCounted
# Предметы мелким пикселем (2 точки арта на одну старую). Чего здесь нет, рисует pix.gd и доводит fine.refine().
# Холст вдвое больше старого рисунка: точка опоры и размер на экране не меняются.
const F := preload("res://fine.gd")
const WOOD := F.WOOD
const BEAM := F.BEAM
const GOLD := Color("e9b84a")
const INK := F.INK
const IRON := Color("565a6b")
const IVORY := Color("f0dfb8")
const CLAY := Color("bd6239")
const RED := Color("b23a35")
const BLUE := Color("2b62a0")
const TEAL := Color("23929a")
const DYES := [Color("b23a35"), Color("1d8280"), Color("7a4a8c"), Color("34669c")]


static func make(name: String, frame: int) -> Image:
	if name.substr(1, 1) == "_" and name[0] in ["b", "s", "m"]:      # корзины, семена и плоды сада
		var crop: Image = preload("res://orchard_art.gd").make(name)
		if crop != null:
			return crop
	match name:
		"pigeon": return F.rim(_pigeon(frame))
		"drape": return _drape(frame)
		"apple", "pear", "peach", "onion": return F.rim(_fruit(name))
		"cover": return F.rim(_cover(frame))
		"barrel": return F.rim(_barrel(20, 26, false))
		"hbarrel": return F.rim(_barrel(32, 42, true))
		"crate": return F.rim(_crate())
		"urn": return F.rim(_urn())
		"kumgan": return F.rim(_kumgan())
		"pillar": return F.rim(_pillar())
		"sack": return F.rim(_sack())
		"stall": return F.rim(_stall(frame)) if frame < 8 else preload("res://facades.gd").stall_image(frame)
		"awning": return _awning(frame / 8, frame % 8) if frame < 32 else preload("res://facades.gd").awning_image(frame - 32)
		"fountain": return F.rim(_fountain())
		"plant": return F.rim(_plant())
		"table": return F.rim(_table())
		"cushion": return F.rim(_cushion())
		"chest": return F.rim(_chest(36, 28))
		"f_sunduk": return F.rim(_chest(24, 20))
		"torch": return F.rim(_torch())
		"flame": return _flame(frame)
		"tut", "anar": return F.rim(_tree(name, frame))
		"lampstand": return F.rim(_lampstand())
		"lantern": return F.rim(_lantern(frame == 0))
		"hatch": return F.rim(_hatch())
		"coin": return F.rim(_coin())
		"coinpile": return F.rim(_coinpile([3, 5, 7, 9][clampi(frame, 0, 3)]))
		"heart", "heart0": return F.rim(_heart(name == "heart"))
		"candle": return F.rim(_candle())
		"scrolls": return F.rim(_scrolls())
		"throne": return F.rim(_throne())
		"sagana": return F.rim(_sagana())
		"tandir": return F.rim(_tandir())
		"kazan", "f_kazan": return F.rim(_kazan())
		"astrolabe": return F.rim(_astrolabe(frame == 0))
		"aivan": return F.rim(_aivan())
		"darvoza": return F.rim(_darvoza())
		"house_door": return F.rim(_house_door())
		"roof_ladder": return _roof_ladder(frame)
		"divan": return F.rim(_divan(frame))
		"f_tahta": return F.rim(_tahta())
		"f_dastarkhan": return F.rim(_dastarkhan())
		"f_kovyor", "kovyor_roll": return F.rim(_carpet_roll())
		"f_kovyor_floor": return F.rim(_small_rug())
		"kurpacha": return F.rim(_kurpacha())
		"suzani": return F.rim(_suzani())
		"atlas": return F.rim(_atlas())
		"lagan": return F.rim(_dish(28, 14, false))
		"plov": return F.rim(_plov())
		"non": return F.rim(_non())
		"samsa": return F.rim(_samsa())
		"quruq": return F.rim(_dried())
		"yongoq": return F.rim(_nuts())
		"tuzbaliq": return F.rim(_saltfish())
		"melon": return F.rim(_melon())
		"grapes": return F.rim(_grapes())
		"grapes_plate": return F.rim(_grapes_plate())
		"armor": return F.rim(_armor())
		"shield": return F.rim(_shield())
		"a_dog": return F.rim(_dog(frame))
		"a_camel": return F.rim(_camel(frame))
		"c_chapan": return F.rim(_robe(Color("2a5f70"), GOLD, RED, false))
		"c_uniform": return F.rim(_robe(Color("b8392f"), GOLD, Color("6e2a24"), true))
		"c_doppi": return F.rim(_doppi())
		"letter": return F.rim(_letter())
		"keyscroll": return F.rim(_keyscroll())
		"cotton": return F.rim(_cotton(frame))
		"sword", "shamshir", "bl_sabre", "bl_star", "bl_pchak", "pchak", "dagger": return _blade(name)
		"spear": return _spear()
		"mace": return _mace()
		"axe": return _axe()
		"bow": return _bow()
		"matchlock": return _matchlock()
		"sling": return F.rim(_sling())
	return preload("res://stuff.gd").make(name, frame)


static func _barrel(w: int, hh: int, open: bool) -> Image:
	var i := F.blank(w, hh)
	var top := 4 if not open else 6
	var prof := []
	for j in hh - top - 1:
		var t := (float(j) / (hh - top - 2)) * 2.0 - 1.0
		prof.append(w / 2.0 - 0.2 - t * t * (w * 0.09))
	F.lathe(i, w / 2.0, top, prof, WOOD, 0.3)
	for k in range(1, w / 4):
		var u := k * 4 + (1 if k % 2 else 0)
		for j in range(top, hh - 1):
			F.soft(i, u, j, -0.30)
			F.soft(i, u + 1, j, 0.10)
	for y: int in [top + 3, hh / 2 + 2, hh - 5]:
		for x in w:
			for j in 2:
				if i.get_pixel(x, y + j).a > 0.5:
					var u := (x + 0.5) / w
					i.set_pixel(x, y + j, F.tone(IRON, (0.42 if j == 0 else 0.0) - absf(u - 0.28) * 0.85))
		F.px(i, w / 3, y, IVORY)
	F.ell(i, w / 2.0 - 0.5, top, w / 2.0 - 1.5, top - 0.6, F.tone(WOOD, 0.22))
	if open:
		F.ell(i, w / 2.0 - 0.5, top, w / 2.0 - 3.5, top - 2.0, Color("1c1018"))
		F.ell(i, w / 2.0 - 0.5, top + 1.6, w / 2.0 - 5.0, top - 4.0, Color("35202a"))
	else:
		F.ell(i, w / 2.0 - 0.5, top, w / 2.0 - 3.0, top - 1.8, F.tone(WOOD, -0.02))
		for k in 3:
			F.box(i, 4 + k * 5, top - 2 + k % 2, 4, 1, F.tone(WOOD, -0.25))
	return i


static func _crate() -> Image:
	var i := F.blank(28, 28)
	F.box(i, 0, 0, 28, 28, F.tone(WOOD, -0.45))
	for k in 4:
		F.plank(i, Rect2i(1, 1 + k * 2, 26, 2), F.tone(Color("c08a50"), 0.04 * (k % 2)), true)
	F.box(i, 0, 9, 28, 1, F.tone(BEAM, -0.5))
	for k in 5:
		F.plank(i, Rect2i(1 + k * 5 + mini(k, 1), 10, 5, 17), F.tone(Color("a86c3e"), (F.h(k, 3, 7) - 0.5) * 0.25))
	F.line(i, Vector2(4, 12), Vector2(23, 25), 3, F.tone(BEAM, -0.2))
	F.line(i, Vector2(4, 11), Vector2(23, 24), 1, F.tone(WOOD, 0.25))
	F.plank(i, Rect2i(0, 10, 28, 3), Color("b87c48"), true)
	F.plank(i, Rect2i(0, 24, 28, 4), Color("a06a3c"), true)
	F.plank(i, Rect2i(0, 10, 3, 18), Color("b87c48"))
	F.plank(i, Rect2i(25, 10, 3, 18), Color("935c34"))
	for q: Vector2i in [Vector2i(1, 11), Vector2i(26, 11), Vector2i(1, 26), Vector2i(26, 26)]:
		F.px(i, q.x, q.y, Color("d9dbe0"))
	# клеймо торгового дома
	for j in range(-3, 4):
		for u in range(-3, 4):
			var k := F.star(u, j)
			if k > 2.6 and k < 4.3:
				F.px(i, 14 + u, 18 + j, Color("5a2f2a"))
	return i


static func _urn() -> Image:
	var i := F.blank(20, 28)
	F.lathe(i, 10, 0, F.curve([[0, 4.5], [2, 4.5], [5, 3.0], [8, 3.6], [15, 9.6], [18, 9.6], [24, 5.5], [26, 4.2], [28, 4.6]]), CLAY)
	F.box(i, 6, 0, 8, 1, F.tone(CLAY, -0.6))
	for x in 20:
		for y in range(12, 19):
			if i.get_pixel(x, y).a < 0.5:
				continue
			var u := posmod(x, 5) - 2
			if y in [12, 18]:
				i.set_pixel(x, y, F.tone(GOLD, 0.1 - x * 0.03))
			elif absi(u) + absi(y - 15) < 3:
				i.set_pixel(x, y, F.tone(TEAL if absi(u) + absi(y - 15) > 1 else IVORY, 0.15 - x * 0.035))
			else:
				i.set_pixel(x, y, F.tone(Color("7e3524"), 0.1 - x * 0.02))
	for s: int in [-1, 1]:
		F.line(i, Vector2(10 + s * 4, 3), Vector2(10 + s * 7, 7), 1, F.tone(CLAY, 0.1 * -s))
		F.line(i, Vector2(10 + s * 7, 7), Vector2(10 + s * 6, 10), 1, F.tone(CLAY, 0.1 * -s))
	return i


static func _kumgan() -> Image:
	var i := F.blank(24, 32)
	var cu := Color("c9783a")
	F.lathe(i, 12, 0, F.curve([[0, 0.8], [3, 1.6], [5, 3.6], [6, 2.6], [10, 1.9], [13, 3.0], [19, 7.6], [23, 7.4], [27, 4.0], [29, 3.2], [32, 6.0]]), cu, 1.0)
	F.box(i, 11, 0, 2, 2, GOLD)
	for k in 12:
		F.px(i, 6 + k, 16, GOLD)
		if k % 2:
			F.px(i, 6 + k, 18, F.tone(cu, -0.4))
	F.line(i, Vector2(18, 20), Vector2(21, 11), 2, F.tone(cu, -0.08))
	F.line(i, Vector2(21, 11), Vector2(23, 10), 1, F.tone(cu, 0.3))
	F.line(i, Vector2(9, 6), Vector2(3, 9), 1, F.tone(cu, -0.1))
	F.line(i, Vector2(3, 9), Vector2(2, 15), 1, F.tone(cu, 0.15))
	F.line(i, Vector2(2, 15), Vector2(5, 21), 1, F.tone(cu, -0.2))
	return i


static func _pillar() -> Image:
	var i := F.blank(24, 68)
	var st := Color("d9c79c")
	F.lathe(i, 12, 10, F.curve([[0, 8.0], [50, 8.0]]), st, 0.4)
	# ствол: спираль изразцов между поясами
	for y in range(14, 58):
		for x in range(4, 20):
			if i.get_pixel(x, y).a < 0.5:
				continue
			var u := (x - 4) / 15.0
			var k := 0.24 - absf(u - 0.28) * 0.75
			var m := posmod(y + int(asin(clampf(u * 2 - 1, -1, 1)) * 5.0), 14)
			var c := BLUE if m < 5 else (IVORY if m < 7 else (TEAL if m < 12 else IVORY))
			if (y - 14) % 22 in [0, 1]:
				c = GOLD
			i.set_pixel(x, y, F.tone(c, k))
	for j in 10:
		var r := 11.5 - j * 0.32 if j > 2 else 11.5
		for x in range(roundi(12 - r), roundi(12 + r)):
			var u := x / 24.0
			var c := GOLD if j in [3, 9] else st
			if j in [5, 6, 7] and posmod(x, 4) < 2:
				c = F.tone(st, -0.3)
			F.px(i, x, j, F.tone(c, 0.36 - absf(u - 0.3) * 0.8 - (0.0 if j else -0.2)))
	for j in 8:
		var r := 9.0 + (3.0 if j > 3 else j * 0.8)
		for x in range(roundi(12 - r), roundi(12 + r)):
			F.px(i, x, 60 + j, F.tone(GOLD if j == 0 else st, 0.26 - absf(x / 24.0 - 0.3) * 0.8 - (0.25 if j > 5 else 0.0) + (0.2 if j == 4 else 0.0)))
	return i


static func _sack() -> Image:
	var i := F.blank(22, 24)
	var c := Color("cdb07c")
	F.lathe(i, 11, 0, F.curve([[0, 4.5], [3, 3.2], [5, 3.2], [12, 9.6], [18, 10.6], [22, 9.8], [24, 8.6]]), c, 0.2)
	for y in range(6, 24, 2):
		for x in range(y / 2 % 2, 22, 3):
			F.soft(i, x, y, -0.09)
	F.box(i, 7, 4, 8, 1, Color("8c5a34"))
	F.box(i, 7, 5, 8, 1, Color("6a3f2a"))
	F.line(i, Vector2(15, 5), Vector2(18, 9), 1, Color("8c5a34"))
	for k in 3:
		F.line(i, Vector2(7 + k * 3, 7), Vector2(5 + k * 5, 14), 1, F.tone(c, -0.22))
	F.box(i, 13, 15, 5, 5, F.tone(c, -0.14))
	for k in 5:
		F.px(i, 13 + k, 14, Color("7a5138") if k % 2 else c)
		F.px(i, 12, 15 + k, Color("7a5138") if k % 2 else c)
	return i


static func _stall(frame: int) -> Image:
	var i := F.blank(60, 52)
	var dye: Color = DYES[frame % 4]
	var trade := frame >= 4
	# задняя тень под навесом и полка
	F.box(i, 4, 20, 52, 14, Color("37232f"))
	for k in 9:
		F.box(i, 5 + k * 6, 20, 1, 13, Color("4a303a"))
	F.box(i, 4, 25, 52, 1, F.tone(WOOD, -0.25))
	if not trade:
		for k in 6:
			var pot: Color = [CLAY, TEAL, IVORY, GOLD][(k + frame) % 4]
			F.lathe(i, 9 + k * 8.5, 20, [1.0, 1.0, 2.4, 2.8, 1.8], F.tone(pot, -0.2), 0.6)
	# столбы
	for x: int in [2, 55]:
		F.plank(i, Rect2i(x, 6, 3, 46), F.tone(WOOD, 0.02))
		F.box(i, x - 1, 28, 5, 2, GOLD)
		F.box(i, x - 1, 49, 5, 3, F.tone(BEAM, -0.2))
	# прилавок: резные филёнки
	F.box(i, 5, 34, 50, 17, F.tone(BEAM, -0.35))
	for k in 5:
		var x := 6 + k * 10
		var c := F.tone(WOOD, (F.h(k, frame, 5) - 0.5) * 0.16)
		F.plank(i, Rect2i(x, 36, 9, 14), c)
		F.box(i, x + 2, 38, 5, 10, F.tone(c, -0.30))
		F.box(i, x + 2, 47, 5, 1, F.tone(c, 0.24))
		F.box(i, x + 6, 38, 1, 10, F.tone(c, 0.12))
		for j in range(-2, 3):
			var r := 2 - absi(j)
			F.box(i, x + 4 - r, 43 + j, r * 2 + 1, 1, F.tone(GOLD, -0.12) if absi(j) == 2 or r == 2 else F.tone(c, 0.2))
	F.box(i, 5, 50, 50, 1, F.tone(BEAM, -0.6))
	F.plank(i, Rect2i(1, 31, 58, 4), Color("cf9154"), true)
	F.box(i, 1, 31, 58, 1, Color("f2c98a"))
	# узорная дорожка через прилавок
	F.box(i, 20, 31, 20, 17, F.tone(dye, -0.05))
	F.box(i, 20, 31, 20, 3, F.tone(dye, 0.24))
	F.box(i, 38, 34, 2, 14, F.tone(dye, -0.32))
	F.box(i, 21, 45, 18, 1, GOLD)
	F.box(i, 21, 35, 18, 1, GOLD)
	for j in range(-4, 5):
		for u in range(-4, 5):
			var k := F.star(u, j)
			if k < 5.4:
				F.px(i, 30 + u, 40 + j, GOLD if k > 3.9 else (F.tone(dye, -0.4) if k > 1.8 else IVORY))
	for k in 10:
		F.box(i, 20 + k * 2, 48, 1, 2 + k % 2, GOLD)
	if not trade:
		# три корзины с фруктами
		for b in 3:
			var x := 5 + b * 18
			var col: Color = [Color("d9482e"), Color("7fa83f"), Color("ee9a34"), Color("7c4b8f")][(b + frame) % 4]
			F.box(i, x, 28, 14, 4, Color("b98a4c"))
			for k in 7:
				F.box(i, x + k * 2, 28 + k % 2, 1, 3, Color("7e5532"))
			F.box(i, x - 1, 27, 16, 1, Color("dcae68"))
			for k in 9:
				var u := x + 1 + (k % 5) * 3 - (0 if k < 5 else -1)
				var v := 25 - (k / 5) * 3
				F.box(i, u, v, 3, 3, F.tone(col, -0.12 * (k % 3)))
				F.box(i, u, v, 2, 1, F.tone(col, 0.40))
				F.px(i, u + 2, v + 2, F.tone(col, -0.45))
	return i


# полотняный навес: скат со складками и качающийся край с кистями
static func _awning(dye_n: int, phase: int) -> Image:
	var i := F.blank(66, 34)
	var dye: Color = DYES[dye_n % 4]
	var n := 8
	for y in 19:
		var t := y / 18.0
		var half := lerpf(27.0, 32.0, t)
		for x in range(roundi(33 - half), roundi(33 + half)):
			var u := (x + 0.5 - 33) / half * 0.5 + 0.5
			var s := int(u * n)
			var f := fposmod(u * n, 1.0)
			var c := dye if s % 2 == 0 else Color("efdcb0")
			var k := 0.26 - t * 0.20 + sin(f * PI) * 0.12 - (0.24 if f > 0.86 else 0.0)
			if s % 2 == 1 and absf(f - 0.5) + absf(t - 0.55) * 1.6 < 0.26:
				c = F.tone(dye, 0.1)
			elif s % 2 == 0 and absf(f - 0.5) + absf(t - 0.55) * 1.6 < 0.24:
				c = GOLD
			i.set_pixel(x, y, F.tone(c, k))
	F.box(i, 5, 0, 56, 1, Color("6a3a2c"))
	F.box(i, 5, 1, 56, 1, F.tone(WOOD, 0.24))
	F.box(i, 1, 18, 64, 1, GOLD)
	for x in range(1, 65):
		var u := (x - 1) / 64.0 * n
		var s := int(u)
		var f := fposmod(u, 1.0)
		var c := dye if s % 2 == 0 else Color("efdcb0")
		var drop := 7 + int(4.0 * sin(f * PI)) + roundi(1.3 * sin(phase * TAU / 8.0 + x * 0.16))
		for j in drop:
			var k := -0.16 + sin(f * PI) * 0.16 - (0.18 if j < 2 else 0.0)
			i.set_pixel(x, 19 + j, GOLD if j == drop - 1 else F.tone(c, k))
		if x % 8 == 5:
			F.box(i, x, 19 + drop, 1, 2, F.tone(GOLD, -0.1))
			F.px(i, x, 21 + drop, RED)
	return F.rim(i)


static func _fountain() -> Image:
	var i := F.blank(104, 76)
	var st := Color("d3c096")
	F.ell(i, 52, 56, 50.5, 18.5, F.tone(st, -0.42))
	# борт с изразцами
	for x in range(2, 103):
		var t := (x - 52) / 50.5
		var y := 53.0 + 18.0 * sqrt(maxf(0.0, 1.0 - t * t))
		for j in 9:
			var c := TEAL if posmod(int(asin(clampf(t, -1, 1)) * 30.0), 6) < 3 else BLUE
			if j < 2 or j > 7:
				c = st
			F.px(i, x, int(y) - 7 + j, F.tone(c, 0.18 - absf(t + 0.35) * 0.45 - j * 0.02))
	F.ell(i, 52, 51, 50.5, 18.2, F.tone(st, 0.16))
	F.ell(i, 52, 51.6, 47.5, 16.4, F.tone(st, -0.12))
	F.ell(i, 52, 52, 43, 14.2, Color("17506e"))
	F.ell(i, 52, 53, 41, 12.6, Color("2283a4"))
	F.ell(i, 50, 54, 33, 9.0, Color("36a5bf"))
	for k in 26:
		var a := F.h(k, 1, 61) * TAU
		var r := sqrt(F.h(k, 2, 61))
		F.box(i, int(52 + cos(a) * r * 36), int(53 + sin(a) * r * 10.5), 3 + k % 4, 1, Color("8fdbe0") if k % 3 else Color("e2fbf4"))
	# изразцы на дне у края
	for k in 40:
		var a := k * TAU / 40.0
		F.px(i, roundi(52 + cos(a) * 45.0), roundi(52 + sin(a) * 15.4), GOLD if k % 2 else F.tone(st, 0.4))
	# ножка и верхняя чаша
	F.lathe(i, 52, 18, F.curve([[0, 5.0], [6, 3.6], [14, 5.6], [20, 4.0], [28, 4.6], [33, 8.0]]), st, 0.5)
	for x in range(46, 58):
		F.soft(i, x, 38, -0.4)
	for k in 5:
		F.px(i, 48 + k * 2, 30, BLUE)
	F.ell(i, 52, 17.5, 17, 5.6, F.tone(st, -0.30))
	F.ell(i, 52, 15.5, 17, 5.2, F.tone(st, 0.20))
	F.ell(i, 52, 15.5, 14, 3.8, Color("2283a4"))
	F.ell(i, 51, 16, 10, 2.2, Color("66c8d6"))
	F.lathe(i, 52, 6, F.curve([[0, 1.0], [4, 2.6], [9, 1.6]]), GOLD, 0.8)
	F.box(i, 51, 0, 2, 7, Color("d8f7f5"))
	F.px(i, 49, 3, Color("d8f7f5"))
	F.px(i, 54, 2, Color("d8f7f5"))
	F.px(i, 48, 6, Color("8fdbe0"))
	F.px(i, 55, 6, Color("8fdbe0"))
	return i


static func _leafy(i: Image, cx: float, cy: float, rx: float, ry: float, tones: Array, seed: int, n: int) -> void:
	# облако листвы: тёмная масса, поверх мазки листьев, сверху-слева светлее
	F.ell(i, cx, cy, rx, ry, tones[0])
	for k in n:
		var a := F.h(k, seed, 71) * TAU
		var r := sqrt(F.h(seed, k, 72)) * 1.05
		var u := cx + cos(a) * r * rx
		var v := cy + sin(a) * r * ry
		var lit := -(cos(a) * 0.55 + sin(a) * 0.9) * r + (F.h(k, k + seed, 73) - 0.5) * 0.5
		var t := clampi(int((lit + 0.75) * 0.62 * tones.size()), 0, tones.size() - 1)
		var c: Color = tones[t]
		F.box(i, int(u), int(v), 3, 1, c)
		F.box(i, int(u) + 1, int(v) - 1, 2, 1, F.tone(c, 0.12))
		if k % 3 == 0:
			F.px(i, int(u) + 1, int(v) + 1, F.tone(c, -0.35))


static func _plant() -> Image:
	var i := F.blank(28, 36)
	var g := [Color("24503f"), Color("35703f"), Color("57923f"), Color("8dba4e")]
	_leafy(i, 8, 12, 7, 9, g, 1, 60)
	_leafy(i, 20, 11, 7, 9, g, 2, 60)
	_leafy(i, 14, 9, 8, 8, g, 3, 90)
	_leafy(i, 14, 17, 11, 6, g, 4, 80)
	for k in 7:
		var u := 4 + int(F.h(k, 9, 74) * 20)
		var v := 4 + int(F.h(k, 9, 75) * 14)
		F.box(i, u - 1, v, 3, 1, Color("ee7d86"))
		F.box(i, u, v - 1, 1, 3, Color("ee7d86"))
		F.px(i, u, v, Color("ffe9a6"))
	F.lathe(i, 14, 21, F.curve([[0, 10.0], [3, 10.0], [4, 8.2], [15, 6.4]]), CLAY, 0.4)
	for x in range(6, 22):
		if i.get_pixel(x, 28).a > 0.5:
			i.set_pixel(x, 28, F.tone(TEAL if x % 4 < 2 else IVORY, 0.1 - (x - 6) * 0.03))
			F.soft(i, x, 29, -0.2)
	F.box(i, 5, 21, 18, 1, F.tone(CLAY, -0.55))
	return i


static func _table() -> Image:
	var i := F.blank(52, 36)
	for x: int in [7, 42, 25]:
		F.lathe(i, x + 1.5, 18, F.curve([[0, 2.0], [8, 1.4], [13, 2.6], [17, 1.6]]), F.tone(BEAM, -0.05))
	F.ell(i, 26, 17, 25.4, 10.4, F.tone(BEAM, -0.1))
	F.ell(i, 26, 14.5, 25.4, 10.4, Color("b87b46"))
	F.ell(i, 26, 14.2, 23.4, 9.2, Color("c98e55"))
	for k in 16:
		var y := 6 + int(F.h(k, 1, 81) * 16)
		var w := 22.0 * sqrt(maxf(0.0, 1.0 - pow((y - 14.2) / 9.2, 2)))
		F.box(i, int(26 - w + F.h(k, 2, 81) * w * 1.5), y, 5 + k % 5, 1, Color("ad7140"))
	# чайник, пиалы и лепёшка
	F.lathe(i, 32, 5, [0.8, 1.6, 3.0, 4.2, 4.6, 4.4, 3.4], Color("2f6fb0"), 1.0)
	F.line(i, Vector2(37, 9), Vector2(40, 6), 1, Color("2f6fb0"))
	F.box(i, 30, 9, 4, 1, IVORY)
	for q: Vector2i in [Vector2i(14, 10), Vector2i(23, 17)]:
		F.ell(i, q.x, q.y + 1, 3.4, 2, F.tone(BLUE, 0.1))
		F.ell(i, q.x, q.y, 3.4, 1.6, IVORY)
		F.ell(i, q.x, q.y, 2, 0.8, Color("9b6a2c"))
	F.ell(i, 37, 17, 6, 3, Color("b06f2e"))
	F.ell(i, 37, 16.4, 5, 2.2, Color("e2a457"))
	F.box(i, 35, 16, 4, 1, Color("b06f2e"))
	return i


static func _cushion() -> Image:
	var i := F.blank(32, 16)
	F.ell(i, 16, 9, 14, 6, F.tone(RED, -0.25))
	F.ell(i, 16, 7.4, 13.4, 5.4, RED)
	F.ell(i, 14, 6, 9, 3, F.tone(RED, 0.18))
	for j in range(-4, 5):
		for u in range(-8, 9):
			var k := absf(u) / 2.0 + absf(j)
			if k > 3.2 and k <= 4.0:
				F.px(i, 16 + u, 7 + j, GOLD)
			elif k < 1.2:
				F.px(i, 16 + u, 7 + j, IVORY)
	for q: Vector2i in [Vector2i(0, 9), Vector2i(30, 9)]:
		F.box(i, q.x, q.y, 2, 4, GOLD)
		F.px(i, q.x, q.y + 4, F.tone(GOLD, -0.3))
	return i


static func _chest(w: int, hh: int) -> Image:
	var i := F.blank(w, hh)
	var lid := hh * 9 / 20
	var c := Color("93552f")
	for j in lid:
		var t := float(j) / lid
		var inset := int(3.0 * pow(1.0 - t, 2))
		F.box(i, inset, j, w - inset * 2, 1, F.tone(c, 0.34 - t * 0.34))
	F.box(i, 0, lid, w, hh - lid, F.tone(c, -0.12))
	for k in 3:
		F.box(i, 1, lid + 2 + k * maxi(3, (hh - lid) / 3), w - 2, 1, F.tone(c, -0.38))
	for k in w / 5:
		F.box(i, 2 + k * 5, lid + 3 + k % 3 * 2, 3, 1, F.tone(c, 0.12))
	F.box(i, 0, lid, w, 1, INK)
	F.box(i, 0, lid - 1, w, 1, GOLD)
	for x: int in ([w / 6, w - w / 6 - 3] if w > 30 else [w / 8, w - w / 8 - 2]):
		F.box(i, x, 0, 3, hh, F.tone(GOLD, -0.12))
		F.box(i, x, 0, 1, hh, F.tone(GOLD, 0.35))
		F.box(i, x + 2, 0, 1, hh, F.tone(GOLD, -0.42))
		for y in range(2, hh, 5):
			F.px(i, x + 1, y, IVORY)
	F.box(i, 0, hh - 2, w, 2, F.tone(GOLD, -0.35))
	var mx := w / 2
	F.box(i, mx - 3, lid - 2, 6, 7, F.tone(GOLD, -0.4))
	F.box(i, mx - 2, lid - 2, 4, 6, GOLD)
	F.box(i, mx - 2, lid - 2, 4, 1, IVORY)
	F.box(i, mx - 1, lid + 1, 2, 2, INK)
	if w > 30:
		for s: int in [-1, 1]:
			for j in range(-3, 4):
				var r := 3 - absi(j)
				F.box(i, mx + s * 9 - r, lid + 8 + j, r * 2 + 1, 1, F.tone(TEAL, 0.1) if r < 2 else GOLD)
	return i


static func _torch() -> Image:
	var i := F.blank(10, 24)
	F.plank(i, Rect2i(4, 9, 3, 15), F.tone(WOOD, -0.18))
	F.box(i, 3, 15, 5, 2, F.tone(IRON, 0.1))
	F.box(i, 0, 7, 10, 3, IRON)
	F.box(i, 0, 7, 10, 1, F.tone(IRON, 0.4))
	F.box(i, 1, 10, 8, 1, F.tone(IRON, -0.4))
	for x: int in [0, 3, 6, 9]:
		F.box(i, x, 4, 1, 4, F.tone(IRON, 0.18))
	F.box(i, 2, 6, 6, 1, Color("ff8a2c"))
	return i


# живое пламя: язык качается, внутри светлее, искры отлетают
static func _flame(frame: int) -> Image:
	var i := F.blank(16, 26)
	var ph := frame * TAU / 8.0
	for layer in 3:
		var hgt: float = [21.0, 15.0, 8.0][layer] + sin(ph * 2.0 + layer) * [2.0, 1.6, 1.0][layer]
		var wide: float = [5.4, 3.6, 1.9][layer]
		var c: Color = [Color("e2511f"), Color("ff9d2b"), Color("fff0a8")][layer]
		for j in int(hgt):
			var t := j / hgt
			var w := wide * pow(1.0 - t, 0.75) * (0.72 + 0.5 * sin(minf(1.0, t * 2.6 + 0.35) * PI * 0.62))
			var sway := sin(ph + t * 3.4) * t * 3.0
			var x0 := roundi(8 + sway - w)
			F.box(i, x0, 24 - j, maxi(1, roundi(w * 2.0)), 1, F.tone(c, 0.10 if j < 4 and layer < 2 else 0.0))
	F.px(i, 8 + roundi(sin(ph) * 5), 2 + frame % 4, Color("ffb648"))
	F.px(i, 7 - roundi(cos(ph) * 4), 5 + (frame * 3) % 5, Color("ff7a2c"))
	return i


# season: 0 весна, 1 лето, 2 осень, 3 зима
static func _tree(name: String, season := 1) -> Image:
	var i := F.blank(84, 92)
	var bark := Color("7d4d39")
	# корни
	for s: int in [-1, 1]:
		for k in 3:
			F.line(i, Vector2(42 + s * 3, 84 + k), Vector2(42 + s * (12 + k * 5), 87 + k), 3 - k, F.tone(bark, -0.30 + 0.1 * k))
	for j in 52:
		var y := 38 + j
		var x := 42 + sin(j * 0.10) * 3.4
		var w := 5.2 + pow(j / 52.0, 3) * 4.5 + (1.6 if j < 6 else 0.0)
		for u in range(roundi(x - w), roundi(x + w)):
			var t := (u - x) / w
			var k := 0.20 - absf(t + 0.4) * 0.55
			if posmod(u * 2 + int(sin(j * 0.24 + u) * 2.2), 7) == 0:
				k -= 0.26
			F.px(i, u, y, F.tone(bark, k))
	F.ell(i, 43, 62, 2.4, 3.2, F.tone(bark, -0.55))
	F.ell(i, 43, 62.6, 1.2, 1.8, INK)
	for s: int in [-1, 1]:
		F.line(i, Vector2(42, 56), Vector2(42 + s * 20, 36), 4, F.tone(bark, -0.15))
		F.line(i, Vector2(41, 55), Vector2(41 + s * 20, 35), 1, F.tone(bark, 0.25))
	var g := [Color("1c4038"), Color("285742"), Color("3b7641"), Color("639a40"), Color("9cc052")]
	if name == "anar":
		g = [Color("1f4537"), Color("2f603c"), Color("4a7f3c"), Color("7ba342"), Color("b9c956")]
	if season == 3:
		return _bare(i, bark)
	if season == 0:
		# урюк в цвету: розово-белая пена; тутовник в молодой листве
		g = [Color("a4567a"), Color("cf7f9f"), Color("eda9bf"), Color("f9d3dd"), Color("fff6f5")] if name == "anar" else [Color("2a5a34"), Color("3f7d3a"), Color("66a344"), Color("93c653"), Color("c8e678")]
	elif season == 2:
		g = [Color("6a2a20"), Color("9c3f22"), Color("cc6a28"), Color("e79a34"), Color("f5cc58")] if name == "anar" else [Color("5e3a1e"), Color("8f5a22"), Color("c08a2a"), Color("dfb23c"), Color("f2da74")]
	var spots := [[18, 40, 16, 13], [66, 40, 16, 13], [42, 44, 20, 12], [27, 27, 19, 15], [58, 27, 19, 15], [42, 16, 22, 14], [42, 31, 24, 15]]
	for k in spots.size():
		var s: Array = spots[k]
		_leafy(i, s[0], s[1], s[2], s[3], g, k * 7 + name.length(), 190)
	# просветы и тёмные провалы между купами
	for k in 24:
		var u := 14 + int(F.h(k, 5, 91) * 56)
		var v := 18 + int(F.h(k, 6, 91) * 30)
		F.box(i, u, v, 3 + k % 3, 2, g[0])
	for k in 15:
		var u := 9 + int(F.h(k, 3, 92) * 66)
		var v := 12 + int(F.h(k, 4, 92) * 36)
		if i.get_pixel(clampi(u, 0, 83), v).a < 0.5:
			continue
		if season == 0:
			if name == "anar":
				# отдельные цветы: пять лепестков и тёмная серединка
				F.box(i, u - 1, v, 3, 1, Color("fffaf8"))
				F.box(i, u, v - 1, 1, 3, Color("fffaf8"))
				F.px(i, u, v, Color("b23a62"))
			continue
		if season == 2 and k % 3 > 0:
			continue
		if name == "anar":
			F.ell(i, u, v, 3.2, 3.2, Color("8f2a2b"))
			F.ell(i, u - 0.6, v - 0.6, 2.4, 2.4, Color("d8462f"))
			F.box(i, u - 2, v - 2, 2, 1, Color("ffc27a"))
			F.px(i, u, v - 4, Color("a8332c"))
			F.px(i, u - 1, v - 5, Color("d8462f"))
			F.px(i, u + 1, v - 5, Color("d8462f"))
		else:
			F.box(i, u, v, 3, 5, Color("4a1f42"))
			F.px(i, u, v + 1, Color("7c3a68"))
			F.px(i, u, v, Color("e3a6bf"))
			F.px(i, u + 1, v + 3, Color("7c3a68"))
	return i


# зимнее дерево: голые ветви, на каждой снег
static func _bare(i: Image, bark: Color) -> Image:
	var tips := [[42, 58, 42, 26, 4], [42, 56, 20, 34, 4], [42, 56, 64, 34, 4], [42, 38, 28, 16, 3], [42, 36, 57, 14, 3], [42, 28, 43, 6, 2], [22, 36, 8, 26, 2], [22, 36, 18, 18, 2], [62, 36, 77, 25, 2], [62, 36, 67, 18, 2], [30, 20, 18, 10, 2], [56, 18, 68, 8, 2], [28, 40, 10, 42, 2], [56, 41, 74, 42, 2], [36, 28, 34, 8, 1], [50, 26, 52, 4, 1]]
	for t in tips:
		F.line(i, Vector2(t[0], t[1]), Vector2(t[2], t[3]), t[4] + 1, F.tone(bark, -0.35))
		F.line(i, Vector2(t[0], t[1]), Vector2(t[2], t[3]), t[4], F.tone(bark, -0.08))
	for t in tips:
		var a := Vector2(t[0], t[1])
		var b := Vector2(t[2], t[3])
		for k in 14:
			var q := a.lerp(b, 0.2 + k * 0.058).round()
			if F.h(k, int(b.x), 441) < 0.82:
				F.box(i, int(q.x) - 1, int(q.y) - 2, 3, 2, Color("eef4fc"))
				F.px(i, int(q.x) + 1, int(q.y) - 1, Color("b4c4e0"))
	F.ell(i, 42, 88, 13, 2.4, Color("dfe8f5"))
	return i


static func _lampstand() -> Image:
	var i := F.blank(18, 64)
	F.lathe(i, 9, 18, F.curve([[0, 2.4], [4, 3.2], [8, 2.0], [32, 2.0], [36, 3.4], [40, 3.0]]), Color("4b3a48"), 0.8)
	for y: int in [27, 36, 45]:
		F.box(i, 6, y, 6, 1, GOLD)
		F.box(i, 6, y + 1, 6, 1, F.tone(GOLD, -0.5))
	F.lathe(i, 9, 57, [4.0, 5.0, 6.0, 7.4, 7.4, 8.0, 8.0], Color("5a4754"))
	F.box(i, 5, 57, 8, 1, GOLD)
	# фонарь: гранёное стекло, купол, полумесяц
	F.box(i, 2, 5, 14, 12, F.tone(GOLD, -0.35))
	for k in 3:
		F.box(i, 3 + k * 4 + (1 if k == 2 else 0), 6, 4 if k == 1 else 3, 10, Color("ffb84a"))
		F.box(i, 3 + k * 4 + (1 if k == 2 else 0), 8, 3, 6, Color("ffe08a"))
	F.box(i, 7, 9, 4, 4, Color("fffbe0"))
	F.box(i, 1, 16, 16, 2, GOLD)
	F.box(i, 1, 16, 16, 1, F.tone(GOLD, 0.4))
	for j in 5:
		F.box(i, 7 - j, j, 4 + j * 2, 1, F.tone(GOLD, 0.30 - j * 0.12))
	F.box(i, 0, 5, 18, 1, F.tone(GOLD, 0.3))
	return i


static func _lantern(lit: bool) -> Image:
	var i := F.blank(12, 18)
	F.box(i, 5, 0, 2, 2, IRON)
	F.box(i, 3, 2, 6, 2, GOLD)
	F.box(i, 2, 4, 8, 10, F.tone(GOLD, -0.3))
	F.box(i, 3, 5, 6, 8, Color("ffb84a") if lit else Color("40344a"))
	if lit:
		F.box(i, 4, 6, 4, 6, Color("ffe08a"))
		F.box(i, 5, 7, 2, 4, Color("fffbe0"))
	else:
		F.line(i, Vector2(4, 6), Vector2(6, 11), 1, Color("6c5f7c"))
	F.box(i, 5, 5, 1, 8, F.tone(GOLD, -0.3))
	F.box(i, 1, 14, 10, 2, GOLD)
	F.box(i, 1, 14, 10, 1, F.tone(GOLD, 0.4))
	F.box(i, 0, 16, 12, 2, F.tone(GOLD, -0.4))
	return i


static func _hatch() -> Image:
	var i := F.blank(36, 24)
	F.box(i, 0, 0, 36, 24, Color("8d7a62"))
	F.box(i, 0, 0, 36, 1, Color("c0ab88"))
	F.box(i, 2, 2, 32, 20, INK)
	for k in 5:
		F.plank(i, Rect2i(3 + k * 6, 3, 6, 18), F.tone(WOOD, (F.h(k, 2, 95) - 0.5) * 0.3))
	for y: int in [6, 16]:
		F.box(i, 3, y, 30, 3, IRON)
		F.box(i, 3, y, 30, 1, F.tone(IRON, 0.35))
		for k in 5:
			F.px(i, 6 + k * 6, y + 1, IVORY)
	F.ell(i, 17.5, 12, 4, 3.2, F.tone(IRON, 0.35))
	F.ell(i, 17.5, 12, 2.4, 1.8, F.tone(WOOD, -0.4))
	return i


static func _coin() -> Image:
	var i := F.blank(12, 12)
	F.ell(i, 5.5, 5.5, 5.6, 5.6, F.tone(GOLD, -0.35))
	F.ell(i, 5, 5, 5, 5, Color("f5c944"))
	F.ell(i, 5, 5, 3.4, 3.4, Color("dba02c"))
	F.ell(i, 5, 5, 2.6, 2.6, Color("f8d765"))
	F.box(i, 5, 3, 1, 5, Color("b57a1e"))
	F.box(i, 3, 5, 5, 1, Color("b57a1e"))
	F.box(i, 2, 2, 2, 1, Color("fffbd8"))
	F.px(i, 2, 3, Color("fffbd8"))
	return i


static func _coinpile(sz: int) -> Image:
	var w := sz * 4 + 6
	var i := F.blank(w, sz * 2 + 6)
	for y in sz * 2:
		var r := int(sz * 2.0 * pow((y + 1.0) / (sz * 2.0), 0.8))
		var x0 := w / 2 - r
		while x0 < w / 2 + r:
			var q := F.h(x0, y, 97)
			F.box(i, x0, 4 + y, 3, 1, F.tone(Color("eebd3c"), (q - 0.45) * 0.7 - x0 * 0.006))
			x0 += 3
	for k in sz * 3:
		var u := 3 + int(F.h(k, sz, 98) * (w - 8))
		var v := 5 + int(F.h(sz, k, 98) * sz * 2)
		if i.get_pixel(u, mini(v, sz * 2 + 5)).a > 0.5:
			F.box(i, u, v, 3, 2, Color("ffe27a"))
			F.box(i, u, v + 1, 3, 1, Color("b87d20"))
			if k % 4 == 0:
				F.px(i, u, v, Color("fffbe0"))
	if sz > 5:
		F.box(i, w / 2 - 6, sz + 4, 3, 3, Color("d8405a"))
		F.px(i, w / 2 - 6, sz + 4, Color("ffc0c8"))
		F.box(i, w / 2 + 5, sz + 7, 3, 3, Color("2fae9c"))
		F.px(i, w / 2 + 5, sz + 7, Color("d0fff0"))
	return i


static func _heart(full: bool) -> Image:
	var i := F.blank(14, 12)
	var c := Color("e24646") if full else Color("43242f")
	var rows := [[1, 5, 8, 5], [0, 7, 7, 7], [0, 14, 0, 0], [0, 14, 0, 0], [0, 14, 0, 0], [1, 12, 0, 0], [1, 12, 0, 0], [2, 10, 0, 0], [3, 8, 0, 0], [4, 6, 0, 0], [5, 4, 0, 0], [6, 2, 0, 0]]
	for y in rows.size():
		var r: Array = rows[y]
		F.box(i, r[0], y, r[1], 1, F.tone(c, 0.14 - y * 0.035))
		F.box(i, r[2], y, r[3], 1, F.tone(c, 0.14 - y * 0.035))
	F.box(i, 2, 2, 3, 1, Color("ffc0b4") if full else Color("6a3a48"))
	F.box(i, 2, 3, 1, 2, Color("ffc0b4") if full else Color("6a3a48"))
	return i


static func _candle() -> Image:
	var i := F.blank(20, 36)
	F.box(i, 9, 0, 2, 3, Color("ffb040"))
	F.px(i, 9, 1, Color("fff6c8"))
	F.box(i, 8, 3, 4, 6, IVORY)
	F.box(i, 11, 3, 1, 6, F.tone(IVORY, -0.25))
	F.box(i, 7, 7, 1, 3, IVORY)
	F.lathe(i, 10, 8, F.curve([[0, 5.5], [2, 5.5], [3, 1.8], [7, 1.8], [9, 4.4], [11, 2.0], [17, 2.0], [19, 3.6], [21, 2.2], [23, 6.0], [26, 8.4], [28, 8.4]]), Color("e6b03a"), 1.0)
	return i


static func _scrolls() -> Image:
	var i := F.blank(32, 36)
	F.plank(i, Rect2i(0, 0, 32, 36), F.tone(BEAM, -0.05))
	F.box(i, 2, 3, 28, 31, Color("22141c"))
	for row in 3:
		var y := 3 + row * 10
		F.plank(i, Rect2i(2, y + 9, 28, 2), WOOD, true)
		for k in 7:
			var u := 4 + k * 4
			var v := y + 6
			if (k + row * 3) % 5 == 4:
				var b: Color = [RED, BLUE, Color("3a7a4a")][(k + row) % 3]
				F.box(i, u - 1, y + 1, 3, 8, b)
				F.box(i, u - 1, y + 1, 1, 8, F.tone(b, 0.3))
				F.box(i, u - 1, y + 3, 3, 1, GOLD)
				continue
			F.ell(i, u, v, 1.8, 1.8, F.tone(IVORY, -0.08 * (k % 3)))
			F.px(i, u, v, Color("8a5a34"))
			if k % 2:
				F.ell(i, u + 2, v - 3.6, 1.8, 1.8, F.tone(IVORY, -0.05))
				F.px(i, u + 2, v - 4, RED if row % 2 else BLUE)
	F.box(i, 0, 0, 32, 2, F.tone(WOOD, 0.2))
	F.box(i, 0, 2, 32, 1, F.tone(BEAM, -0.5))
	return i


static func _throne() -> Image:
	var i := F.blank(56, 60)
	var g := Color("e2ac36")
	# спинка: стрельчатая арка с лучами
	for j in 40:
		var k := F.keel(j, 26, 22)
		F.box(i, 28 - k, j, k * 2, 1, F.tone(g, 0.20 - j * 0.012))
		F.box(i, 28 - k, j, 2, 1, F.tone(g, 0.45))
	for j in range(5, 40):
		var k := F.keel(j - 5, 22, 17)
		F.box(i, 28 - k, j, k * 2, 1, Color("8c1d2f"))
	for j in range(8, 38):
		var k := F.keel(j - 8, 20, 14)
		for u in range(-k, k):
			var m := absi(posmod(u, 8) - 4) + absi(posmod(j, 8) - 4)
			F.px(i, 28 + u, j, F.tone(Color("b52b3c"), 0.15 if m < 2 else 0.0) if m != 4 else F.tone(g, -0.1))
	for q: Vector2i in [Vector2i(28, 3), Vector2i(9, 22), Vector2i(46, 22)]:
		F.ell(i, q.x, q.y, 2.4, 2.4, Color("1fae9e"))
		F.px(i, q.x - 1, q.y - 1, Color("d8fff0"))
	# сиденье
	F.box(i, 8, 34, 40, 11, Color("b52b3c"))
	F.box(i, 8, 34, 40, 2, Color("dc5560"))
	F.box(i, 8, 43, 40, 2, Color("7c1828"))
	for k in 10:
		F.box(i, 9 + k * 4, 45, 2, 3, g)
	F.box(i, 6, 47, 44, 9, F.tone(g, -0.25))
	for k in 7:
		F.ell(i, 10 + k * 6, 51, 2, 2.4, F.tone(g, -0.55))
		F.ell(i, 10 + k * 6, 51, 1, 1.4, TEAL)
	# подлокотники-львы
	for s: int in [0, 1]:
		var x := 1 if s == 0 else 44
		F.box(i, x, 32, 11, 25, F.tone(g, 0.04 - s * 0.16))
		F.box(i, x, 32, 2, 25, F.tone(g, 0.38 - s * 0.2))
		F.box(i, x + 9, 32, 2, 25, F.tone(g, -0.38))
		F.ell(i, x + 5, 30, 5.6, 5, F.tone(g, 0.12 - s * 0.12))
		F.box(i, x + 2, 29, 2, 1, INK)
		F.box(i, x + 7, 29, 2, 1, INK)
		F.box(i, x + 4, 31, 3, 2, F.tone(g, -0.4))
		for k in 4:
			F.box(i, x + 2, 38 + k * 4, 7, 1, F.tone(g, -0.35))
	F.box(i, 4, 56, 48, 4, F.tone(g, -0.4))
	F.box(i, 4, 56, 48, 1, F.tone(g, 0.3))
	return i


static func _sagana() -> Image:
	var i := F.blank(44, 34)
	var st := Color("ddd6c4")
	F.box(i, 0, 26, 44, 8, F.tone(st, -0.30))
	F.box(i, 0, 26, 44, 1, F.tone(st, -0.05))
	F.box(i, 4, 12, 36, 15, F.tone(st, -0.12))
	F.box(i, 4, 8, 36, 5, F.tone(st, 0.18))
	F.box(i, 10, 2, 24, 6, F.tone(st, 0.05))
	F.box(i, 10, 2, 24, 2, F.tone(st, 0.42))
	F.box(i, 16, 0, 12, 2, F.tone(st, 0.42))
	F.box(i, 38, 12, 2, 15, F.tone(st, -0.38))
	F.girih(i, Rect2i(6, 15, 32, 9), 8, Color("1f5a80"), Color("55b4cc"), Color("e4bd5c"))
	for k in 6:
		var u := 5 + int(F.h(k, 4, 99) * 34)
		F.box(i, u, 9 + k % 3, 3, 1, F.tone(st, -0.12))
		F.box(i, u, 28 + k % 4, 4, 1, F.tone(st, -0.45))
	F.line(i, Vector2(30, 3), Vector2(33, 11), 1, F.tone(st, -0.4))
	F.tuft(i, 3, 33, 3)
	F.tuft(i, 40, 33, 5)
	return i


static func _tandir() -> Image:
	var i := F.blank(36, 36)
	var c := Color("c98e60")
	F.lathe(i, 18, 6, F.curve([[0, 11.0], [6, 14.5], [16, 17.4], [24, 16.0], [30, 14.5]]), c, 0.3)
	F.ell(i, 17.5, 8, 11.6, 5, F.tone(c, 0.18))
	F.ell(i, 17.5, 8.4, 8.6, 3.6, Color("33181a"))
	F.ell(i, 17.5, 9.4, 6.4, 2.2, Color("c8471f"))
	F.ell(i, 17.5, 9.8, 4, 1.2, Color("ffb648"))
	for k in 9:
		var u := 4 + int(F.h(k, 1, 100) * 26)
		var v := 16 + int(F.h(k, 2, 100) * 16)
		F.box(i, u, v, 3 + k % 3, 1, F.tone(c, -0.26))
	F.line(i, Vector2(9, 17), Vector2(12, 27), 1, F.tone(c, -0.5))
	F.box(i, 12, 24, 12, 9, F.tone(c, -0.35))
	F.ell(i, 17.5, 29, 4.4, 4, Color("33181a"))
	F.ell(i, 17.5, 30.4, 2.6, 2, Color("e0672a"))
	return i


static func _kazan() -> Image:
	var i := F.blank(28, 22)
	F.lathe(i, 14, 5, F.curve([[0, 13.4], [4, 13.2], [10, 10.0], [16, 5.5]]), Color("3c3a48"), 1.0)
	F.ell(i, 13.5, 5.4, 13.4, 4.6, Color("5e5a6c"))
	F.ell(i, 13.5, 5.8, 11, 3.4, Color("2b2230"))
	F.ell(i, 13.5, 6.4, 9.6, 2.5, Color("dd9f3e"))
	for k in 12:
		F.box(i, 6 + int(F.h(k, 1, 102) * 14), 5 + int(F.h(k, 2, 102) * 3), 2, 1, [Color("f8d27a"), Color("e8752e"), Color("8a4a2c")][k % 3])
	for x: int in [0, 25]:
		F.box(i, x, 6, 3, 4, Color("5e5a6c"))
		F.px(i, x + 1, 8, INK)
	return i


static func _astrolabe(there: bool) -> Image:
	var i := F.blank(36, 48)
	var st := Color("cbb88c")
	F.box(i, 3, 40, 30, 8, F.tone(st, -0.22))
	F.box(i, 3, 40, 30, 2, F.tone(st, 0.28))
	F.box(i, 31, 40, 2, 8, F.tone(st, -0.45))
	F.box(i, 9, 26, 18, 14, st)
	F.box(i, 9, 26, 3, 14, F.tone(st, 0.3))
	F.box(i, 24, 26, 3, 14, F.tone(st, -0.3))
	F.girih(i, Rect2i(10, 29, 16, 8), 8, F.tone(BLUE, -0.2), TEAL, GOLD)
	F.box(i, 6, 23, 24, 4, F.tone(st, 0.12))
	F.box(i, 6, 23, 24, 1, F.tone(st, 0.45))
	F.box(i, 6, 26, 24, 1, F.tone(st, -0.4))
	if there:
		for y in range(0, 24):
			for x in range(5, 31):
				var d := Vector2(x + 0.5 - 18, y + 0.5 - 12).length()
				if d > 11.6:
					continue
				var a := atan2(y - 12.0, x - 18.0)
				var c := Color("e9b93e")
				if d > 10.4:
					c = Color("a9741c")
				elif d > 8.2:
					c = Color("ffe08a") if posmod(int((a + PI) / TAU * 36.0), 3) == 0 else Color("c98f28")
				elif d > 7.4:
					c = Color("8a5a18")
				elif d > 3.0 and absf(sin(a * 3.0 + d * 0.5)) < 0.24:
					c = Color("8a5a18")
				elif d < 1.6:
					c = Color("8a5a18")
				i.set_pixel(x, y, F.tone(c, -(x - 18 + y - 12) * 0.018))
		F.line(i, Vector2(11, 18), Vector2(25, 6), 1, Color("fff6cc"))
		F.box(i, 16, 0, 4, 2, GOLD)
	return i


static func _aivan() -> Image:
	var i := F.blank(116, 80)
	F.box(i, 0, 66, 116, 14, Color("a57e55"))
	F.box(i, 0, 66, 116, 2, Color("d2a874"))
	for k in 11:
		F.box(i, 3 + k * 10, 70 + k % 3 * 2, 6, 1, Color("86623f"))
	for k in 5:
		F.box(i, 46 + k, 70 + k * 2, 24 - k * 2, 2, F.tone(Color("a57e55"), 0.12))
	F.box(i, 4, 20, 108, 46, Color(0.14, 0.09, 0.14, 0.62))
	# тахта: резные боковины, курпача, подушки, столик с чаем
	F.plank(i, Rect2i(18, 52, 80, 9), WOOD, true)
	for k in 13:
		F.box(i, 20 + k * 6, 54, 3, 5, F.tone(WOOD, -0.35))
		F.px(i, 21 + k * 6, 56, GOLD)
	F.box(i, 18, 47, 80, 5, RED)
	F.box(i, 18, 47, 80, 1, F.tone(RED, 0.35))
	for k in 16:
		F.box(i, 19 + k * 5, 49, 2, 2, GOLD if k % 2 else TEAL)
	for q: Array in [[22, BLUE], [34, GOLD], [84, TEAL]]:
		F.ell(i, q[0], 45, 6, 3.6, q[1])
		F.ell(i, q[0] - 1, 44, 4, 2, F.tone(q[1], 0.28))
	F.box(i, 50, 43, 22, 3, F.tone(WOOD, 0.2))
	F.box(i, 52, 46, 2, 3, BEAM)
	F.box(i, 68, 46, 2, 3, BEAM)
	F.lathe(i, 58, 37, [0.8, 2.0, 3.0, 3.2, 2.6, 2.2], Color("2f6fb0"), 1.0)
	F.box(i, 64, 41, 4, 2, IVORY)
	for x: int in [21, 93]:
		F.box(i, x, 61, 3, 5, BEAM)
	for x: int in [8, 42, 74, 107]:
		F.column(i, x, 18, 72)
	F.plank(i, Rect2i(0, 13, 116, 5), WOOD, true)
	for k in 15:
		F.box(i, 2 + k * 8, 17, 4, 3, F.tone(WOOD, -0.2))
	var g := [Color("234a34"), Color("36693c"), Color("5a8f3f"), Color("93b84c")]
	for k in 11:
		_leafy(i, 6 + k * 10.4, 8 + (k * 5) % 4, 9, 7, g, k + 40, 46)
	for x: int in [17, 54, 88]:
		for q: Vector2i in [Vector2i(0, 0), Vector2i(3, 0), Vector2i(6, 0), Vector2i(1, 3), Vector2i(4, 3), Vector2i(2, 6), Vector2i(4, 6), Vector2i(3, 9)]:
			F.box(i, x + q.x, 17 + q.y, 3, 3, Color("6a3473"))
			F.px(i, x + q.x, 17 + q.y, Color("bf8ad0"))
	return i


static func _darvoza() -> Image:
	var i := F.blank(44, 60)
	F.plaster(i, Rect2i(0, 0, 44, 60), Color("c39a69"), 5)
	F.box(i, 0, 0, 44, 2, F.tone(Color("c39a69"), 0.35))
	F.box(i, 4, 5, 36, 55, F.tone(BEAM, -0.25))
	F.girih(i, Rect2i(5, 6, 34, 9), 8, Color("234f5d"), TEAL, GOLD)
	for s in 2:
		var x := 6 + s * 17
		F.plank(i, Rect2i(x, 16, 15, 44), F.tone(WOOD, 0.02 - s * 0.05))
		for k in 3:
			var y := 19 + k * 13
			F.box(i, x + 2, y, 11, 11, F.tone(WOOD, -0.36))
			F.box(i, x + 2, y + 10, 11, 1, F.tone(WOOD, 0.24))
			F.box(i, x + 12, y, 1, 11, F.tone(WOOD, 0.14))
			for j in range(-4, 5):
				for u in range(-4, 5):
					var q := F.star(u, j)
					if q < 5.2 and (q > 3.6 or q < 1.4):
						F.px(i, x + 7 + u, y + 5 + j, F.tone(WOOD, 0.26) if q > 3.6 else GOLD)
	F.box(i, 21, 16, 2, 44, INK)
	for x: int in [17, 25]:
		F.ell(i, x + 0.5, 38, 2.6, 2.6, GOLD)
		F.ell(i, x + 0.5, 38.4, 1.2, 1.2, F.tone(WOOD, -0.4))
	return i


# входная дверь дома: арка в глазури, ступень, горящий фонарь — чтобы отличалась от нарисованных на фасаде
static func _house_door() -> Image:
	var i := F.blank(44, 56)
	var wall := Color("d9b583")
	F.plaster(i, Rect2i(3, 4, 34, 48), wall, 8)
	F.box(i, 1, 1, 38, 4, F.tone(TEAL, -0.30))
	for k in 9:
		F.box(i, 3 + k * 4, 2, 2, 2, GOLD if k % 2 == 0 else TEAL)
	F.box(i, 1, 0, 38, 1, IVORY)
	F.arch(i, 20, 10, 41, 12, TEAL, 1, 3)
	F.plank(i, Rect2i(1, 51, 38, 5), Color("a99a86"), true)
	F.box(i, 8, 51, 24, 1, IVORY)
	# фонарь на кронштейне
	F.box(i, 37, 14, 5, 1, IRON)
	F.box(i, 38, 15, 5, 2, F.tone(GOLD, -0.3))
	F.box(i, 38, 17, 5, 7, Color("ffb648"))
	F.box(i, 39, 18, 3, 4, Color("fff0b0"))
	F.box(i, 38, 24, 5, 1, F.tone(GOLD, -0.4))
	return i


# приставная лестница на крышу. frame: 1 — дом высокий, 2 — на ней бирюзовый платок заказа
static func _roof_ladder(frame: int) -> Image:
	var hh := 118 if frame % 2 == 1 else 98
	var i := F.blank(30, hh)
	for y in range(6, hh, 9):
		if y < hh - 5:
			F.plank(i, Rect2i(5, y, 17, 3), Color("c98f55"), true)
	for y in hh:
		# вверху жерди сходятся
		var u := int(3.0 * (1.0 - float(y) / hh))
		for x: int in [3 + u, 21 - u]:
			F.box(i, x, y, 4, 1, WOOD)
			F.px(i, x, y, F.tone(WOOD, 0.34))
			F.px(i, x + 3, y, F.tone(WOOD, -0.36))
	for y: int in [6, hh - 14]:
		F.box(i, 4, y, 5, 3, Color("d8c08a"))
		F.box(i, 19, y, 5, 3, Color("d8c08a"))
	var rag := TEAL if frame >= 2 else RED
	F.box(i, 18, 30, 7, 4, rag)
	F.box(i, 20, 34, 4, 12, rag)
	F.box(i, 21, 34, 1, 11, F.tone(rag, 0.35))
	F.box(i, 18, 33, 7, 1, F.tone(rag, -0.35))
	i = F.rim(i)
	# тень на стене
	var out := F.blank(i.get_width() + 6, i.get_height())
	for y in i.get_height() - 8:
		for x in i.get_width():
			if i.get_pixel(x, y).a > 0.5:
				F.px(out, x + 5, y + 4, Color(0.10, 0.05, 0.14, 0.38))
	out.blend_rect(i, Rect2i(Vector2i.ZERO, i.get_size()), Vector2i.ZERO)
	return out


static func _divan(frame: int) -> Image:
	var i := F.blank(76, 40)
	var tone := Color("9a3148") if frame < 4 else Color("1b7175")
	var back := frame % 4 == 2
	for x: int in [4, 66]:
		F.lathe(i, x + 3, 30, F.curve([[0, 3.0], [6, 1.6], [10, 2.6]]), BEAM)
	F.box(i, 2, 2, 72, 32, F.tone(WOOD, -0.22))
	F.box(i, 4, 0, 68, 3, F.tone(WOOD, 0.18))
	F.box(i, 4, 0, 68, 1, GOLD)
	F.girih(i, Rect2i(6, 3, 64, 6), 6, F.tone(BEAM, -0.2), F.tone(WOOD, 0.1), GOLD)
	if back:
		for k in 9:
			F.plank(i, Rect2i(4 + k * 8, 10, 7, 20), F.tone(WOOD, -0.10 - 0.05 * (k % 2)))
	else:
		for k in 3:
			var x := 8 + k * 20
			F.box(i, x, 9, 19, 12, F.tone(tone, 0.10))
			F.box(i, x, 9, 19, 1, F.tone(tone, 0.42))
			F.box(i, x + 17, 10, 2, 11, F.tone(tone, -0.25))
			for j in range(-4, 5):
				for u in range(-5, 6):
					var q := F.star(u, j)
					if q < 5.4 and (q > 4.0 or q < 1.7):
						F.px(i, x + 9 + u, 15 + j, GOLD)
			F.box(i, x, 21, 19, 8, tone)
			F.box(i, x, 21, 19, 2, F.tone(tone, 0.32))
			F.box(i, x + 18, 22, 1, 7, F.tone(tone, -0.35))
			for u in 6:
				F.soft(i, x + 2 + u * 3, 26, -0.2)
		for x: int in [0, 68]:
			F.box(i, x, 14, 8, 16, F.tone(WOOD, 0.05))
			F.box(i, x, 14, 8, 3, F.tone(WOOD, 0.36))
			F.box(i, x + 6, 17, 2, 13, F.tone(WOOD, -0.32))
			F.ell(i, x + 3.5, 23, 2, 3, GOLD)
			F.ell(i, x + 3.5, 23, 1, 1.8, F.tone(WOOD, -0.4))
	for k in 17:
		F.box(i, 5 + k * 4, 30, 2, 3, GOLD if k % 2 else F.tone(tone, 0.2))
	if frame % 2 == 1:
		i.rotate_90(CLOCKWISE if frame % 4 == 1 else COUNTERCLOCKWISE)
	return i


static func _quilt(i: Image, r: Rect2i, c: Color, seed: int) -> void:
	i.fill_rect(r, c)
	F.box(i, r.position.x, r.position.y, r.size.x, 1, F.tone(c, 0.34))
	F.box(i, r.position.x, r.end.y - 1, r.size.x, 1, F.tone(c, -0.38))
	for k in r.size.x / 6:
		var x := r.position.x + 3 + k * 6
		F.px(i, x, r.position.y + r.size.y / 2, GOLD if (k + seed) % 2 else IVORY)
		F.px(i, x - 1, r.position.y + r.size.y / 2, F.tone(c, -0.3))
		F.px(i, x + 1, r.position.y + r.size.y / 2, F.tone(c, 0.2))


static func _tahta() -> Image:
	var i := F.blank(56, 28)
	F.plank(i, Rect2i(0, 13, 56, 5), F.tone(WOOD, 0.08), true)
	F.box(i, 1, 18, 54, 10, F.tone(BEAM, -0.4))
	for k in 9:
		F.lathe(i, 4 + k * 6, 17, [1.6, 1.2, 1.2, 2.0, 2.0, 1.2, 1.2, 1.6, 1.8, 1.8], WOOD)
	_quilt(i, Rect2i(1, 8, 54, 6), BLUE, 1)
	_quilt(i, Rect2i(2, 5, 52, 4), RED, 2)
	for x: int in [9, 46]:
		F.ell(i, x, 4.6, 7, 4, F.tone(GOLD, -0.1))
		F.ell(i, x - 1, 3.6, 5, 2.4, F.tone(GOLD, 0.26))
		F.box(i, x - 1, 3, 3, 3, RED)
	return i


static func _dastarkhan() -> Image:
	var i := F.blank(44, 20)
	for x: int in [5, 36]:
		F.lathe(i, x + 1.5, 12, [2.0, 1.4, 1.4, 2.2, 2.2, 1.6, 1.2, 1.2], BEAM)
	F.ell(i, 21.5, 10, 21.4, 7.4, F.tone(IVORY, -0.35))
	F.ell(i, 21.5, 8, 21.4, 7.4, IVORY)
	F.ell(i, 21.5, 8, 19, 6.2, RED)
	F.ell(i, 21.5, 8, 17.6, 5.4, F.tone(IVORY, 0.1))
	for k in 24:
		var a := k * TAU / 24.0
		F.px(i, roundi(21.5 + cos(a) * 20.2), roundi(8 + sin(a) * 6.8), TEAL)
	for x: int in [11, 31]:
		F.ell(i, x, 7, 4.6, 2.6, Color("b06f2e"))
		F.ell(i, x, 6.4, 4, 2, Color("e6ab5e"))
		F.px(i, x, 6, Color("b06f2e"))
	F.lathe(i, 21, 2, [0.8, 1.6, 2.6, 3.0, 2.4], BLUE, 1.0)
	F.box(i, 18, 9, 4, 2, IVORY)
	F.box(i, 18, 9, 4, 1, BLUE)
	for k in 5:
		F.box(i, 23 + k * 2, 9 + k % 2, 2, 2, [Color("d8462f"), Color("7ba342"), Color("ee9a34")][k % 3])
	return i


static func _dish(w: int, hh: int, food: bool) -> Image:
	var i := F.blank(w, hh)
	var cx := w / 2.0 - 0.5
	var cy := hh / 2.0
	F.ell(i, cx, cy + 1, w / 2.0 - 0.5, hh / 2.0 - 1.4, F.tone(BLUE, -0.3))
	F.ell(i, cx, cy, w / 2.0 - 0.5, hh / 2.0 - 1.4, Color("e9f0ea"))
	F.ell(i, cx, cy, w / 2.0 - 2, hh / 2.0 - 2.4, BLUE)
	F.ell(i, cx, cy, w / 2.0 - 4, hh / 2.0 - 3.4, Color("e9f0ea"))
	if not food:
		for k in 16:
			var a := k * TAU / 16.0
			F.px(i, roundi(cx + cos(a) * (w / 2.0 - 5.5)), roundi(cy + sin(a) * (hh / 2.0 - 4.2)), TEAL if k % 2 else BLUE)
		F.ell(i, cx, cy, 3.4, 1.6, BLUE)
		F.ell(i, cx, cy, 1.6, 0.6, GOLD)
	return i


static func _plov() -> Image:
	var i := F.blank(32, 18)
	i.blend_rect(_dish(32, 13, true), Rect2i(0, 0, 32, 13), Vector2i(0, 5))
	F.ell(i, 15.5, 9, 11, 5, Color("d08a2c"))
	F.ell(i, 15.5, 8, 10, 4.8, Color("eeb54a"))
	for k in 46:
		var a := F.h(k, 1, 104) * TAU
		var r := sqrt(F.h(k, 2, 104))
		var c: Color = [Color("fbdc8e"), Color("e8782e"), Color("fff0be"), Color("c98a2a"), Color("f0933a")][k % 5]
		F.box(i, roundi(15.5 + cos(a) * r * 9), roundi(8 + sin(a) * r * 4), 2, 1, c)
	F.box(i, 12, 2, 7, 4, Color("7e4630"))
	F.box(i, 12, 2, 6, 1, Color("bc7a52"))
	F.box(i, 14, 1, 3, 1, Color("9a5a3c"))
	F.ell(i, 21, 5, 2, 1.8, Color("f3ead6"))
	return i


static func _non() -> Image:
	var i := F.blank(24, 14)
	F.ell(i, 11.5, 7.4, 11.2, 5.8, Color("a8642a"))
	F.ell(i, 11.5, 6.4, 11.2, 5.6, Color("d8924a"))
	F.ell(i, 10.5, 5.6, 9, 4, Color("eab36a"))
	F.ell(i, 11.5, 6.4, 6, 3, Color("bf7634"))
	F.ell(i, 11.5, 6.4, 5, 2.4, Color("e0a058"))
	for k in 8:
		var a := k * TAU / 8.0
		F.px(i, roundi(11.5 + cos(a) * 3), roundi(6.4 + sin(a) * 1.5), Color("8a4a1e"))
	F.px(i, 11, 6, Color("8a4a1e"))
	for k in 7:
		F.px(i, 4 + int(F.h(k, 1, 105) * 15), 3 + int(F.h(k, 2, 105) * 7), Color("fff0cc"))
	return i


# сухофрукты: пиала с урюком, изюмом и черносливом
static func _dried() -> Image:
	var i := F.blank(22, 17)
	F.ell(i, 11, 11, 10, 5, Color("1f6f78"))
	F.ell(i, 11, 8, 10, 4, Color("e8dcc0"))
	F.box(i, 3, 12, 14, 1, Color("5ab0b8"))
	for k in 17:
		var a := k * 2.4
		var r := sqrt(k / 17.0)
		var c: Color = [Color("e08a2c"), Color("5a2a3c"), Color("f0b04a"), Color("8a4a24")][k % 4]
		F.ell(i, 11 + cos(a) * 7.0 * r, 7 + sin(a) * 2.6 * r - (1.0 - r) * 2.0, 1.9, 1.6, c)
		F.px(i, int(10.5 + cos(a) * 7.0 * r), int(6 + sin(a) * 2.6 * r - (1.0 - r) * 2.0), F.tone(c, 0.5))
	return i


# мешочек орехов
static func _nuts() -> Image:
	var i := F.blank(20, 19)
	F.ell(i, 10, 12, 8.6, 6.6, Color("a8804c"))
	F.ell(i, 8, 11, 5.6, 5.0, Color("c8a068"))
	F.ell(i, 10, 6, 7.4, 2.8, Color("7a5630"))
	for q in [[6, 5], [10, 4], [14, 5], [8, 7], [12, 7]]:
		F.ell(i, q[0], q[1], 2.4, 2.1, Color("b87a40"))
		F.box(i, q[0], q[1] - 2, 1, 4, Color("7c4a22"))
		F.px(i, q[0] - 1, q[1] - 1, Color("eabf84"))
	F.box(i, 2, 13, 16, 1, Color("8a6638"))
	return i


# солёная рыба на бечёвке
static func _saltfish() -> Image:
	var i := F.blank(26, 13)
	F.ell(i, 11, 6.5, 9.6, 4.6, Color("8a969c"))
	F.ell(i, 10, 7.6, 8.6, 3.2, Color("cfd2c4"))
	for y in 5:
		F.box(i, 19 + y / 2, 6 - y, 4 - y / 2, 1, Color("77848c"))
		F.box(i, 19 + y / 2, 6 + y, 4 - y / 2, 1, Color("66727a"))
	F.box(i, 4, 5, 2, 2, F.INK)
	F.px(i, 4, 5, Color.WHITE)
	F.line(i, Vector2(7, 3), Vector2(7, 10), 1, Color("5e6a72"))
	for k in 12:      # соль
		F.px(i, 6 + int(F.h(k, 1, 615) * 13), 3 + int(F.h(k, 2, 615) * 7), Color("ffffff"))
	return i


static func _samsa() -> Image:
	var i := F.blank(20, 14)
	for j in 13:
		var w := mini(j + 1, 10)
		if j > 11:
			w = 8
		F.box(i, 10 - w, j, w * 2, 1, F.tone(Color("dc9a4c"), 0.22 - j * 0.045))
	F.line(i, Vector2(10, 2), Vector2(5, 11), 1, Color("b46e2c"))
	F.line(i, Vector2(10, 2), Vector2(15, 11), 1, Color("a35f26"))
	for k in 9:
		F.px(i, 5 + int(F.h(k, 1, 106) * 11), 5 + int(F.h(k, 2, 106) * 6), Color("fff2cf") if k % 3 else Color("3f2a26"))
	return i


static func _melon() -> Image:
	var i := F.blank(26, 16)
	F.ell(i, 12.5, 8, 12, 7, F.tone(Color("e4b83c"), -0.24))
	F.ell(i, 12, 7, 11.4, 6, Color("ecc648"))
	F.ell(i, 10, 5, 7, 3, Color("fae587"))
	for k in 5:
		var x := 3 + k * 5
		for j in range(2, 14):
			if i.get_pixel(x, j).a > 0.5:
				F.px(i, x + (1 if j in [2, 3, 12, 13] else 0), j, Color("c2962c"))
	for k in 12:
		F.px(i, 3 + int(F.h(k, 1, 107) * 20), 4 + int(F.h(k, 2, 107) * 9), Color("fff3b8"))
	F.box(i, 24, 6, 2, 2, Color("5e7a34"))
	return i


static func _grapes() -> Image:
	var i := F.blank(16, 20)
	F.line(i, Vector2(8, 0), Vector2(8, 4), 1, Color("7a5434"))
	F.box(i, 9, 1, 5, 2, Color("5a8f3f"))
	F.box(i, 10, 3, 3, 1, Color("3a6a38"))
	F.px(i, 9, 1, Color("9cc052"))
	for k in 14:
		var q: Vector2i = [Vector2i(2, 4), Vector2i(6, 4), Vector2i(10, 4), Vector2i(0, 7), Vector2i(4, 7), Vector2i(8, 7), Vector2i(12, 7), Vector2i(2, 10), Vector2i(6, 10), Vector2i(10, 10), Vector2i(4, 13), Vector2i(8, 13), Vector2i(6, 16), Vector2i(5, 12)][k]
		F.box(i, q.x, q.y, 4, 4, Color("6c3479") if k % 2 else Color("57285f"))
		F.box(i, q.x + 1, q.y, 2, 1, Color("9a5aa8"))
		F.px(i, q.x + 1, q.y + 1, Color("e8c4f0"))
	return i


static func _grapes_plate() -> Image:
	var i := F.blank(24, 20)
	i.blend_rect(_dish(24, 10, true), Rect2i(0, 0, 24, 10), Vector2i(0, 10))
	i.blend_rect(_grapes(), Rect2i(0, 0, 16, 18), Vector2i(4, 0))
	return i


static func _carpet_roll() -> Image:
	var i := F.blank(36, 16)
	for y in 14:
		for x in range(2, 34):
			var t := y / 13.0
			var c := Color("a92f32")
			var m := absi(posmod(x, 10) - 5) + absi(y - 7)
			if m < 2:
				c = IVORY
			elif m < 4:
				c = BLUE
			elif m == 4:
				c = GOLD
			if x < 5 or x > 30:
				c = GOLD if x in [4, 31] else F.tone(BLUE, -0.1)
			i.set_pixel(x, y + 1, F.tone(c, 0.30 - absf(t - 0.25) * 0.75))
	F.ell(i, 3, 7.6, 2.6, 6.6, IVORY)
	F.ell(i, 3, 7.6, 1.8, 4.8, Color("8a2630"))
	F.ell(i, 3, 7.6, 1.0, 2.8, IVORY)
	return i


static func _small_rug() -> Image:
	var i := F.blank(60, 20)
	var p := {"carpet": Color("9c2b31"), "carpet2": Color("c04a3a"), "gold": GOLD}
	preload("res://masonry.gd").carpet(i, p, Rect2i(4, 0, 52, 20))
	return i


static func _kurpacha() -> Image:
	var i := F.blank(52, 20)
	_quilt(i, Rect2i(1, 14, 50, 6), F.tone(RED, -0.1), 0)
	_quilt(i, Rect2i(2, 10, 48, 5), GOLD, 1)
	_quilt(i, Rect2i(1, 6, 50, 5), BLUE, 2)
	_quilt(i, Rect2i(3, 3, 46, 4), RED, 3)
	F.ell(i, 11, 4, 8, 3.6, F.tone(IVORY, -0.12))
	F.ell(i, 10, 3.2, 6.4, 2.4, IVORY)
	F.box(i, 8, 3, 6, 1, TEAL)
	return i


static func _suzani() -> Image:
	var i := F.blank(32, 20)
	for k in 4:
		_quilt(i, Rect2i(1 + k % 2, 1 + k * 5, 30 - k % 2, 5), [RED, IVORY, BLUE, F.tone(TEAL, -0.1)][k], k)
	for j in range(-2, 3):
		for u in range(-3, 4):
			if F.star(u, j) < 3.2:
				F.px(i, 16 + u, 3 + j, GOLD if F.star(u, j) > 1.6 else IVORY)
	F.box(i, 1, 1, 1, 18, F.tone(RED, -0.5))
	return i


static func _atlas() -> Image:
	var i := F.blank(28, 16)
	var cols := [Color("f0bf3a"), Color("c5336c"), Color("2a927a"), Color("2b62a0"), Color("f5eee0")]
	for x in range(4, 28):
		for y in 16:
			var k := posmod(x + absi(y - 8) + (1 if F.h(x, y / 2, 108) > 0.6 else 0), 20) / 4
			i.set_pixel(x, y, F.tone(cols[k], 0.30 - absf(y / 15.0 - 0.28) * 0.72))
	F.ell(i, 4, 7.6, 3.4, 7.6, GOLD)
	F.ell(i, 4, 7.6, 2.4, 5.4, Color("8e2652"))
	F.ell(i, 4, 7.6, 1.2, 2.8, GOLD)
	return i


static func _armor() -> Image:
	var i := F.blank(24, 24)
	for y in 24:
		for x in 24:
			var inside := (y < 11 and (x < 24)) if y > 1 else false
			if y >= 11:
				inside = x >= 4 and x < 20
			if y < 5 and x > 8 and x < 15:
				inside = false
			if inside:
				var k := (0.18 if (x + (y / 2) * 2) % 4 < 2 else -0.22) + (0.12 if y % 2 == 0 else 0.0) - absf(x / 23.0 - 0.3) * 0.5
				i.set_pixel(x, y, F.tone(Color("93a2b4"), k))
	F.box(i, 4, 15, 16, 3, Color("7a4630"))
	F.box(i, 4, 15, 16, 1, Color("a86a44"))
	F.box(i, 10, 14, 4, 5, GOLD)
	F.box(i, 11, 15, 2, 3, F.tone(GOLD, -0.45))
	for k in 8:
		F.px(i, 4 + k * 2, 23, GOLD)
	return i


static func _shield() -> Image:
	var i := F.blank(26, 26)
	for y in 26:
		for x in 26:
			var d := Vector2(x - 12.5, y - 12.5)
			var r := d.length()
			if r > 12.8:
				continue
			var c := Color("7e4a32")
			if r > 11.0:
				c = Color("9aa7b8")
			elif r > 9.6:
				c = F.tone(RED, -0.1)
			elif r > 8.8:
				c = GOLD
			elif r < 3.2:
				c = GOLD
			elif absf(sin(atan2(d.y, d.x) * 4.0)) < 0.24:
				c = Color("b87a48")
			i.set_pixel(x, y, F.tone(c, -(d.x + d.y) * 0.022 + 0.05))
	for k in 8:
		var a := k * TAU / 8.0 + 0.4
		F.px(i, roundi(12.5 + cos(a) * 6.6), roundi(12.5 + sin(a) * 6.6), Color("eef4f8"))
	F.box(i, 10, 10, 2, 2, Color("fff8d0"))
	return i


static func _dog(frame: int) -> Image:
	var i := F.blank(34, 24)
	var fur := Color("b26a34")
	var st := 2 if frame % 2 == 1 else 0
	for q: Array in [[8 - st, -0.34], [22 + st, -0.34], [6 + st, 0.0], [19 - st, 0.0]]:
		F.box(i, q[0], 13, 4, 9, F.tone(fur, q[1]))
		F.box(i, q[0], 13, 1, 9, F.tone(fur, q[1] + 0.18))
		F.box(i, q[0], 21, 5, 2, F.tone(IVORY, q[1]))
	F.ell(i, 14.5, 11, 10, 5, fur)
	F.ell(i, 14, 9, 8.4, 2.4, F.tone(fur, 0.18))
	F.ell(i, 14, 14.4, 7, 1.6, F.tone(fur, -0.22))
	# хвост кольцом
	F.line(i, Vector2(5, 9), Vector2(1, 5 - st / 2), 3, fur)
	F.line(i, Vector2(1, 5 - st / 2), Vector2(3, 2 - st / 2), 2, F.tone(fur, 0.2))
	F.ell(i, 24, 7, 5.6, 5, fur)
	F.ell(i, 23, 5.4, 4, 2.4, F.tone(fur, 0.16))
	F.box(i, 27, 7, 6, 4, IVORY)
	F.box(i, 27, 10, 5, 1, F.tone(IVORY, -0.3))
	F.box(i, 31, 6, 3, 2, INK)
	F.box(i, 25, 5, 2, 2, INK)
	F.px(i, 25, 5, Color("fff4d0"))
	F.box(i, 19, 3, 4, 6, F.tone(fur, -0.4))
	F.box(i, 20, 2, 2, 2, F.tone(fur, -0.3))
	F.box(i, 28, 11, 2, 2 if frame % 2 else 1, Color("e2707a"))
	F.box(i, 19, 11, 7, 2, RED)
	F.box(i, 22, 12, 2, 2, GOLD)
	return i


static func _camel(frame: int) -> Image:
	var i := F.blank(50, 46)
	var fur := Color("cf9f60")
	var ms := 2 if frame % 2 == 1 else 0
	for q: Array in [[13 - ms, -0.3], [31 + ms, -0.3], [9 + ms, 0.0], [28 - ms, 0.0]]:
		F.box(i, q[0], 25, 4, 18, F.tone(fur, q[1]))
		F.box(i, q[0], 25, 1, 18, F.tone(fur, q[1] + 0.2))
		F.box(i, q[0] - 1, 33, 6, 3, F.tone(fur, q[1] - 0.1))
		F.box(i, q[0], 43, 6, 3, F.tone(Color("7e5a38"), q[1]))
	F.ell(i, 21, 21, 15, 7.4, fur)
	F.ell(i, 14, 12, 6.4, 6, F.tone(fur, 0.05))
	F.ell(i, 27, 12, 6.4, 6, F.tone(fur, 0.05))
	F.ell(i, 13, 9.6, 4, 3, F.tone(fur, 0.25))
	F.ell(i, 26, 9.6, 4, 3, F.tone(fur, 0.25))
	for k in 18:
		F.box(i, 8 + int(F.h(k, 1, 109) * 26), 16 + int(F.h(k, 2, 109) * 11), 2, 1, F.tone(fur, -0.2))
	# попона
	F.box(i, 17, 12, 8, 13, RED)
	F.box(i, 17, 12, 8, 1, GOLD)
	F.box(i, 17, 22, 8, 1, GOLD)
	for j in range(-3, 4):
		var r := 3 - absi(j)
		F.box(i, 21 - r, 17 + j, r * 2 + 1, 1, TEAL if r < 3 else GOLD)
	for k in 4:
		F.box(i, 17 + k * 2, 25, 1, 3, GOLD)
	F.line(i, Vector2(34, 20), Vector2(38, 8), 5, fur)
	F.line(i, Vector2(32, 20), Vector2(36, 8), 1, F.tone(fur, 0.2))
	F.ell(i, 41, 5.4, 6, 3.6, fur)
	F.box(i, 43, 5, 6, 4, F.tone(fur, 0.12))
	F.box(i, 44, 8, 5, 1, F.tone(fur, -0.45))
	F.px(i, 48, 5, INK)
	F.box(i, 40, 3, 2, 2, INK)
	F.px(i, 40, 3, IVORY)
	F.box(i, 36, 1, 3, 3, F.tone(fur, -0.25))
	F.line(i, Vector2(42, 8), Vector2(38, 11), 1, RED)
	F.ell(i, 38, 14, 1.6, 1.8, GOLD)
	F.line(i, Vector2(6, 18), Vector2(4, 26), 2, F.tone(fur, -0.2))
	F.box(i, 3, 26, 3, 4, Color("7e5a38"))
	return i


static func _robe(c: Color, trim: Color, sash: Color, hat: bool, cap := IVORY) -> Image:
	var i := F.blank(28, 32)
	var y0 := 11 if hat else 0
	for j in range(y0, 32):
		var w := 7 + (j - y0) / 9
		F.box(i, 14 - w, j, w * 2, 1, c)
		F.box(i, 14 - w, j, 2, 1, F.tone(c, 0.24))
		F.box(i, 14 + w - 2, j, 2, 1, F.tone(c, -0.3))
	for s: int in [-1, 1]:
		F.line(i, Vector2(14 + s * 7, y0 + 3), Vector2(14 + s * 11, y0 + 16), 5, F.tone(c, -0.08 * (s + 1)))
		F.box(i, 14 + s * 11 - 2, y0 + 17, 5, 2, trim)
		for k in 4:
			F.box(i, 14 + s * (4 + k / 2) - (1 if s < 0 else 0), y0 + 4 + k * 5, 1, 3, F.tone(trim, -0.15))
	F.box(i, 12, y0, 4, 32 - y0, F.tone(c, -0.42))
	F.box(i, 11, y0, 1, 32 - y0, trim)
	F.box(i, 16, y0, 1, 32 - y0, trim)
	F.box(i, 7, y0 + 9, 14, 3, sash)
	F.box(i, 7, y0 + 9, 14, 1, F.tone(sash, 0.35))
	F.box(i, 5, 30, 18, 1, trim)
	if hat:
		F.ell(i, 14, 6, 10, 5.4, F.tone(cap, -0.18))
		F.ell(i, 13, 5, 9, 4, cap)
		for k in 3:
			F.line(i, Vector2(5 + k * 5, 8), Vector2(12 + k * 4, 2), 1, F.tone(IVORY, -0.25))
		F.ell(i, 14, 6, 2, 2, GOLD)
		F.px(i, 14, 6, TEAL)
	return i


static func _doppi() -> Image:
	var i := F.blank(24, 16)
	var c := Color("241c30")
	for j in 14:
		var w := 9 + mini(j, 3)
		F.box(i, 12 - w, 2 + j, w * 2, 1, F.tone(c, 0.14 - j * 0.015))
	F.box(i, 5, 2, 14, 1, F.tone(c, 0.4))
	F.box(i, 12, 2, 1, 8, F.tone(c, 0.3))
	for k in 3:
		var x := 4 + k * 7
		for j in 4:
			F.px(i, x + j, 7 - j / 2, Color("f6f0e2"))
			F.px(i, x + 1 + j / 2, 8 + j / 2, Color("f6f0e2"))
		F.px(i, x + 1, 6, Color("f6f0e2"))
	for k in 6:
		F.box(i, 1 + k * 4, 13, 2, 2, Color("f6f0e2"))
	F.box(i, 0, 15, 24, 1, F.tone(c, 0.24))
	return i


static func _letter() -> Image:
	var i := F.blank(24, 18)
	var c := Color("ecd9aa")
	F.box(i, 0, 2, 24, 15, c)
	F.box(i, 0, 2, 24, 1, F.tone(c, 0.5))
	F.box(i, 22, 3, 2, 14, F.tone(c, -0.18))
	F.box(i, 0, 9, 24, 1, F.tone(c, -0.12))
	for q: Vector2i in [Vector2i(0, 2), Vector2i(23, 16), Vector2i(12, 2), Vector2i(5, 16)]:
		i.set_pixelv(q, Color(0, 0, 0, 0))
	for k in 4:
		F.box(i, 3 + k % 2, 4 + k * 3, 14 - k * 2, 1, Color("8a6a48"))
		F.px(i, 6 + k * 2, 3 + k * 3, Color("8a6a48"))
	F.ell(i, 17, 12, 3.4, 3.4, Color("b03232"))
	F.ell(i, 16.6, 11.6, 1.8, 1.8, Color("d85a4a"))
	return i


static func _keyscroll() -> Image:
	var i := F.blank(24, 14)
	for y in 11:
		F.box(i, 2, y + 1, 20, 1, F.tone(Color("f0dcae"), 0.36 - absf(y / 10.0 - 0.25) * 0.75))
	for k in 5:
		F.box(i, 4 + k * 3 + (3 if k > 1 else 0), 5 + k % 2, 2, 1, Color("9a6a3c"))
	for x: int in [0, 21]:
		F.box(i, x, 0, 3, 13, GOLD)
		F.box(i, x, 0, 1, 13, F.tone(GOLD, 0.4))
	F.box(i, 10, 0, 4, 13, TEAL)
	F.box(i, 10, 0, 1, 13, F.tone(TEAL, 0.4))
	F.line(i, Vector2(13, 8), Vector2(17, 13), 1, TEAL)
	return i


# куст хлопчатника: кадр = вариант * 5 + наклон (0..4, 2 — прямо)
static func _cotton(frame: int) -> Image:
	var i := F.blank(30, 26)
	var v := frame / 5
	var lean := (frame % 5 - 2) * 2.0
	for k in 5:
		var tip := Vector2(5 + k * 5 + lean, 7 + absi(k - 2) * 3 + (k + v) % 2 * 2)
		F.line(i, Vector2(15, 25), tip, 1, Color("5c4a30"))
	for k in 34:
		var a := F.h(k, v, 110) * TAU
		var r := sqrt(F.h(v, k, 111))
		var y := 15 + sin(a) * r * 8.0
		var x := 15 + cos(a) * r * 12.0 + lean * (24.0 - y) / 18.0
		var c: Color = [Color("28492f"), Color("3c6838"), Color("5a8a42"), Color("83a950")][clampi(int((1.0 - (y - 7) / 17.0) * 4.0), 0, 3)]
		F.box(i, int(x) - 1, int(y), 4, 2, c)
		F.px(i, int(x), int(y) - 1, F.tone(c, 0.2))
	for k in 5 + v:
		var y := 6 + int(F.h(k, v, 112) * 13)
		var x := 4 + int(F.h(v, k, 113) * 20 + lean * (24 - y) / 18.0)
		F.box(i, x, y, 4, 3, Color("f7f3e8"))
		F.box(i, x + 1, y - 1, 2, 1, Color("ffffff"))
		F.box(i, x, y + 3, 4, 1, Color("a9a7b2"))
		F.px(i, x + 1, y + 3, Color("6e4a30"))
		F.px(i, x + 3, y + 1, Color("d5d3d8"))
	return i


# ---------- оружие: рукоять слева, холст ровно вдвое больше старого ----------

static func _edge(im: Image) -> Image:
	# контур внутри того же холста
	var r := F.rim(im)
	return r.get_region(Rect2i(Vector2i(1, 1), im.get_size()))


static func _blade(name: String) -> Image:
	# [ширина, высота, рукоять, изгиб, толщина, длина острия]
	var d: Array = {
		"sword": [50, 18, 12, 5.0, 4.6, 8], "shamshir": [50, 18, 12, 7.5, 4.2, 12],
		"bl_sabre": [50, 12, 10, 4.5, 4.4, 9], "bl_star": [54, 10, 12, 0.0, 5.0, 7],
		"bl_pchak": [36, 10, 11, -0.6, 5.6, 9], "pchak": [30, 8, 11, -0.4, 4.4, 8], "dagger": [24, 6, 8, 0.0, 3.6, 6],
	}[name]
	var i := F.blank(d[0], d[1])
	var mid: float = d[1] / 2.0 - 0.5
	if d[3] > 0.0:
		mid = float(d[1]) - 5.5 if d[1] > 14 else float(d[1]) - 4.0
	var hilt: int = d[2]
	var steel := Color("b9c9d6")
	for x in range(hilt, int(d[0])):
		var t: float = float(x - hilt) / (d[0] - hilt)
		var left: float = d[0] - x
		var th: float = d[4] * minf(1.0, pow(left / float(d[5]), 0.7))
		var cy: float = mid - d[3] * pow(t, 2.2)
		var y0 := roundi(cy - th / 2.0)
		var y1 := maxi(y0 + 1, roundi(cy + th / 2.0))
		for y in range(y0, y1):
			var k := float(y - y0) / maxf(1.0, y1 - y0)
			var c := Color("f7fbf4") if y == y0 else (steel if k < 0.6 else Color("7488a0"))
			if name == "shamshir" and y == y0 + 1:
				c = Color("7fd8d2")
			F.px(i, x, y, c)
		if name.begins_with("bl_") and x > hilt + 3 and left > d[5]:
			# вязь по долу
			var q := posmod(x - hilt, 7)
			if q in [0, 1, 3, 4]:
				F.px(i, x, roundi(cy) + (1 if q == 1 else (-1 if q == 3 else 0)), Color("e8b13a"))
			if name == "bl_star" and posmod(x - hilt, 14) == 6:
				F.px(i, x, roundi(cy), Color("23b7b4"))
		elif x % 11 == 0 and left > d[5] and name != "dagger":
			F.px(i, x, y0 + 1, Color("ffffff"))
	var grip: Color = {"sword": Color("6e3432"), "shamshir": Color("2c5563"), "bl_star": Color("244a78"), "bl_pchak": Color("44202f"), "bl_sabre": Color("55291e"), "pchak": Color("3a241c")}.get(name, Color("7a4a2c"))
	var gy := roundi(mid)
	for x in hilt - 1:
		F.box(i, x, gy - 1, 1, 3, F.tone(grip, 0.24 if x % 3 == 0 else 0.0))
		F.px(i, x, gy + 1, F.tone(grip, -0.35))
	F.box(i, 0, gy - 2, 2, mini(5, int(d[1]) - gy + 2), GOLD)
	for x in range(3, hilt - 2, 3):
		F.px(i, x, gy, IVORY)
	var gh := mini(int(d[1]), 11 if d[1] > 14 else int(d[1]))
	F.box(i, hilt - 2, clampi(gy - gh / 2, 0, 99), 2, gh, GOLD)
	F.box(i, hilt - 2, clampi(gy - gh / 2, 0, 99), 1, gh, F.tone(GOLD, 0.45))
	if name in ["sword", "shamshir", "bl_star", "bl_sabre"]:
		F.box(i, hilt - 2, gy - 1, 2, 2, Color("2aa79a") if name != "sword" else Color("c0392f"))
	return _edge(i)


static func _spear() -> Image:
	var i := F.blank(66, 10)
	for x in 48:
		F.box(i, x, 4, 1, 2, F.tone(Color("c08a4e"), -0.12 if x % 9 == 0 else 0.05))
		F.px(i, x, 6, Color("5a3426"))
	F.box(i, 0, 3, 3, 4, GOLD)
	F.box(i, 22, 3, 8, 4, Color("8a2f34"))
	for k in 4:
		F.box(i, 22 + k * 2, 3, 1, 4, Color("c2524a"))
	F.box(i, 44, 2, 4, 6, RED)
	F.box(i, 42, 7, 5, 2, RED)
	F.box(i, 41, 8, 3, 2, F.tone(RED, 0.2))
	F.box(i, 48, 3, 3, 4, GOLD)
	for x in range(51, 66):
		var t: float = (x - 51) / 15.0
		var w := 4.4 * sin(minf(1.0, t * 1.5 + 0.35) * PI * 0.62) * (1.0 - pow(t, 3))
		for y in range(roundi(4.6 - w), roundi(4.6 + w) + 1):
			F.px(i, x, y, Color("f6fbff") if y < 4 else (Color("ccd8e2") if y < 6 else Color("7d8fa6")))
	return _edge(i)


static func _mace() -> Image:
	var i := F.blank(36, 14)
	for x in 25:
		F.box(i, x, 5, 1, 4, F.tone(Color("7a4a34"), 0.15 if x % 4 < 2 and x < 12 else 0.0))
		F.px(i, x, 8, Color("492a26"))
	F.box(i, 0, 4, 2, 6, GOLD)
	F.box(i, 12, 4, 2, 6, GOLD)
	for y in 14:
		for x in range(22, 36):
			var d := Vector2(x - 28.5, y - 6.5)
			var a := atan2(d.y, d.x)
			if d.length() < 5.2 + absf(cos(a * 4.0)) * 1.8:
				F.px(i, x, y, F.tone(Color("e8b53c"), -(d.x + d.y) * 0.06 + (0.0 if absf(cos(a * 4.0)) > 0.4 else -0.3)))
	F.box(i, 26, 4, 2, 2, Color("fffbd8"))
	return _edge(i)


static func _axe() -> Image:
	var i := F.blank(36, 18)
	for x in 28:
		F.box(i, x, 8, 1, 3, F.tone(Color("80543a"), 0.18 if x % 7 == 0 else 0.0))
		F.px(i, x, 10, Color("4a2c28"))
	F.box(i, 0, 7, 3, 5, GOLD)
	for y in 18:
		var bulge := 1.0 - pow((y - 8.5) / 9.0, 2)
		var x1 := 29 + int(6.0 * bulge)
		var x0 := 24 + int(absf(y - 8.5) * 0.35)
		for x in range(x0, x1 + 1):
			F.px(i, x, y, Color("f6fbff") if x >= x1 - 1 else F.tone(Color("9babbc"), 0.12 - (y - 6) * 0.03))
	F.box(i, 23, 6, 4, 7, F.tone(IRON, 0.1))
	F.px(i, 28, 8, GOLD)
	F.px(i, 28, 9, GOLD)
	return _edge(i)


static func _bow() -> Image:
	var i := F.blank(16, 40)
	F.box(i, 2, 2, 1, 36, Color(0.93, 0.93, 0.88, 0.75))
	for y in 40:
		var d := absf(y - 19.5) / 19.5
		var x := 2 + int((1.0 - d * d) * 9.2) + (int((d - 0.86) * 18) if d > 0.86 else 0)
		F.box(i, x, y, 3, 1, Color("b87842"))
		F.px(i, x, y, Color("e6b478"))
		F.px(i, x + 2, y, Color("5c3228"))
		if y % 8 == 3:
			F.box(i, x, y, 3, 1, GOLD)
	F.box(i, 10, 16, 4, 8, RED)
	F.box(i, 10, 16, 1, 8, F.tone(RED, 0.3))
	F.box(i, 10, 19, 4, 1, GOLD)
	return i


static func _matchlock() -> Image:
	var i := F.blank(52, 18)
	for x in 16:
		F.box(i, x, 8 + (2 if x < 8 else 0) - (1 if x > 12 else 0), 1, 7 if x < 8 else 6, F.tone(Color("8a4a32"), 0.12 if x % 5 == 0 else 0.0))
	F.plank(i, Rect2i(12, 6, 34, 5), Color("a4613a"), true)
	F.box(i, 12, 3, 40, 4, Color("4c586c"))
	F.box(i, 14, 3, 36, 1, Color("c0d2da"))
	F.box(i, 12, 6, 40, 1, Color("2e3444"))
	for x: int in [16, 28, 40, 48]:
		F.box(i, x, 3, 2, 8 if x < 46 else 4, GOLD)
		F.px(i, x, 3, Color("fff6cc"))
	for k in 4:
		F.px(i, 3 + k * 3, 11 + k % 2, IVORY)
	F.line(i, Vector2(12, 4), Vector2(15, 0), 1, F.tone(GOLD, 0.1))
	F.box(i, 14, 0, 2, 2, Color("ff6d38"))
	F.box(i, 14, 12, 4, 1, Color("5a3230"))
	F.box(i, 17, 11, 1, 2, Color("5a3230"))
	F.box(i, 0, 9, 2, 8, GOLD)
	return _edge(i)


static func _sling() -> Image:
	var i := F.blank(32, 12)
	for x in 32:
		if x < 11 or x > 20:
			F.px(i, x, 5 + roundi(sin(x * 0.5)), Color("a8784a"))
			F.px(i, x, 6 + roundi(sin(x * 0.5)), Color("6c452e"))
	F.ell(i, 16, 5.6, 5.4, 4.4, Color("6e4129"))
	F.ell(i, 15.6, 5, 4, 3, Color("9a6240"))
	F.ell(i, 16, 5, 2.4, 2.4, Color("9c98a2"))
	F.box(i, 15, 3, 2, 1, Color("e2dfe2"))
	F.box(i, 0, 3, 3, 5, Color("5a3428"))
	return i


# голубь: вид*6 + поза (0 стоит, 1 клюёт, 2 шаг, 3–5 полёт)
static func _pigeon(frame: int) -> Image:
	var i := F.blank(18, 15)
	var kind: int = frame / 6
	var f: int = frame % 6
	var body: Color = [Color("8d9bb0"), Color("e9e6df"), Color("a8795c")][kind % 3]
	var dark := F.tone(body, -0.32)
	var neck: Color = [Color("4f8f84"), Color("cfc8bc"), Color("7a4a3a")][kind % 3]
	var y := 9 if f < 3 else 8
	# хвост и тело
	F.box(i, 1, y, 4, 2, dark)
	F.box(i, 0, y + 1, 3, 1, F.tone(dark, -0.2))
	F.ell(i, 7, y, 4.4, 2.8, body)
	F.box(i, 4, y - 2, 5, 1, F.tone(body, 0.25))
	F.box(i, 5, y + 2, 5, 1, dark)
	if f < 3:
		# сложенное крыло с двумя полосами
		F.ell(i, 6, y, 3.2, 1.6, F.tone(body, -0.12))
		F.box(i, 4, y, 1, 2, F.tone(dark, -0.35))
		F.box(i, 6, y, 1, 2, F.tone(dark, -0.35))
		var hx := 12 if f != 1 else 13
		var hy := y - 4 if f != 1 else y + 2
		F.line(i, Vector2(10, y - 1), Vector2(hx, hy), 1, neck)
		F.line(i, Vector2(9, y - 1), Vector2(hx - 1, hy), 1, neck)
		F.box(i, 10, y - 1, 2, 2, F.tone(neck, 0.2))
		F.ell(i, hx, hy, 1.5, 1.5, F.tone(body, -0.08))
		F.px(i, hx + 1, hy, Color("e0632a"))
		F.box(i, hx + 2, hy + 1, 2, 1, Color("e8c48a"))
		for q: int in [0, 1]:
			F.box(i, 7 + q * 2 + (q if f == 2 else 0), y + 3, 1, 2, Color("c9533a"))
	else:
		F.ell(i, 12, y - 1, 1.6, 1.6, neck)
		F.px(i, 12, y - 2, Color("e0632a"))
		F.box(i, 14, y - 1, 2, 1, Color("e8c48a"))
		var up: int = [-6, 0, 4][f - 3]
		for k in 6:
			var u := float(k) / 5.0
			var wy := y - 1 + roundi(up * u)
			F.box(i, 7 - k, wy, 3, 2, F.tone(body, 0.12 - 0.3 * u))
			F.px(i, 7 - k, wy + (1 if up < 0 else 0), dark)
	return i


# полотно на верёвке: пять красок, икат и сюзане
static func _drape(frame: int) -> Image:
	var i := F.blank(20, 26)
	var c: Color = [Color("b23a35"), Color("1d8280"), Color("d9a13a"), Color("7a4a8c"), Color("34669c")][frame % 5]
	for y in 25:
		for x in 20:
			var k := 0.10 * sin(x * 0.9) - 0.006 * y
			var t := c
			match frame % 3:
				0:
					var z := absi((x + 100) % 10 - 5) * 2 + absi((y + 100) % 16 - 8)
					if z < 5: t = F.IVORY
					elif z < 7: t = F.tone(c, -0.35)
				1:
					if y % 6 < 2: t = F.tone(c, 0.35)
					if y % 6 == 0: t = GOLD
				_:
					var s := F.star(x - 10, (y + 6) % 12 - 6)
					if s < 5.0: t = GOLD if s > 3.4 else F.IVORY
			F.px(i, x, y, F.tone(t, k))
		F.px(i, 0, y, F.tone(c, 0.28))
		F.px(i, 19, y, F.tone(c, -0.36))
	F.box(i, 0, 0, 20, 1, F.tone(c, 0.3))
	F.box(i, 0, 23, 20, 1, GOLD)
	for x in 10:
		F.px(i, x * 2, 25, GOLD)
	return i


static func _fruit(name: String) -> Image:
	var i := F.blank(9, 10)
	var c: Color = {"apple": Color("c8372f"), "pear": Color("b9b542"), "peach": Color("e79a52"), "onion": Color("c08aa0")}[name]
	F.ell(i, 4, 6, 3.6, 3.2, c)
	if name == "pear": F.ell(i, 4, 3, 2.0, 2.2, c)
	F.ell(i, 3, 5, 1.6, 1.3, F.tone(c, 0.35))
	F.px(i, 2, 4, Color("fff2d8"))
	for x in 9:
		for y in range(7, 10): F.soft(i, x, y, -0.10 * (y - 6))
	F.box(i, 4, 1, 1, 2, F.BEAM)
	F.box(i, 5, 1, 2, 1, Color("5c9a44"))
	return i


# лавка закрыта на ночь: полотно спущено и подвязано, на нём узор
static func _cover(frame: int) -> Image:
	var i := F.blank(64, 30)
	var c: Color = [Color("7c5a48"), Color("5a6478"), Color("73604a"), Color("5f4a63")][frame % 4]
	for y in 29:
		for x in 64:
			var fold := sin(x * 0.55 + sin(y * 0.12) * 1.2)
			F.px(i, x, y, F.tone(c, 0.16 * fold - 0.007 * y))
	for k in 5:
		# верёвка крест-накрест и узлы
		F.line(i, Vector2(2 + k * 12, 4), Vector2(13 + k * 12, 24), 1, Color("cbb083"))
		F.line(i, Vector2(13 + k * 12, 4), Vector2(2 + k * 12, 24), 1, Color("b1935f"))
	for k in 5:
		F.box(i, 6 + k * 12, 13, 3, 3, Color("e0c896"))
	F.box(i, 0, 0, 64, 2, F.tone(c, 0.3))
	for x in 64:
		if (x / 4) % 2 == 0: F.px(i, x, 29, F.tone(c, -0.3))
	F.box(i, 0, 27, 64, 1, F.tone(GOLD, -0.35))
	return i
