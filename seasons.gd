extends RefCounted
# Времена года: весна и осень по два дня, лето три, зима девять: первый снег на 8-й день. Здесь картинка; холод в frost.gd, торг в winter.gd, порча еды в cellar.gd.
# Весна — цветёт урюк, лето — как обычно, осень — листопад, зима — снег на земле, зубцах и куполах.
const F := preload("res://fine.gd")
const NAMES := ["весна", "лето", "осень", "зима"]
const SPAN := [2, 3, 2, 9]
const YEAR := 16
const MID_SPAN := [3, 4, 3, 8]     # до 31.12: год в восемнадцать дней, зима с 11-го
const OLD_SPAN := [4, 6, 4, 6]     # до 28.12: год в двадцать дней, зима с 15-го
static var shift := 0            # на сколько дней сдвинут год: старое сохранение остаётся в своём времени года
static var _snow: Image
static var _thick: Image
static var _far: Image
static var _paths: Array[Image] = []


static func of_day(day: int) -> int:
	return _at(day)[0]


# [время года, какой в нём день с нуля]
static func _at(day: int) -> Array:
	var d := posmod(maxi(1, day) - 1 + shift, YEAR)
	for s in 4:
		if d < SPAN[s]:
			return [s, d]
		d -= SPAN[s]
	return [0, 0]


# сколько дней ещё простоит, считая сегодня
static func left(day: int) -> int:
	var q := _at(day)
	return SPAN[q[0]] - int(q[1])


# год стал другой длины: время года то же, день в нём не дальше последнего
static func _keep(span: Array, year: int, was_shift: int, day: int) -> void:
	var was := posmod(maxi(1, day) - 1 + was_shift, year)
	var begin := 0
	for s in 4:
		if was < span[s]:
			shift = posmod(begin + mini(was, SPAN[s] - 1) - (maxi(1, day) - 1), YEAR)
			return
		was -= span[s]
		begin += SPAN[s]


# раньше все времена года шли по четыре дня. d — что лежит в сохранении
static func restore(d, day: int) -> void:
	shift = 0
	if d is float or d is int:
		# старый год: время года остаётся то же, день в нём не дальше последнего
		_keep(OLD_SPAN, 20, int(d), day)
		return
	if d is Array and d.size() == 2:
		if int(d[1]) == 18:
			_keep(MID_SPAN, 18, int(d[0]), day)
		else:
			shift = posmod(int(d[0]), YEAR)
		return
	var n := maxi(1, day) - 1
	var first := 0
	for s in n / 4 % 4:
		first += SPAN[s]
	shift = posmod(first + mini(n % 4, SPAN[n / 4 % 4] - 1) - n, YEAR)


# бесшовный кусок 256×256: ровный снег, мягкие перекаты тона, редкие гребешки и искры
static func _field(alpha: float, seed: int) -> Image:
	var n := FastNoiseLite.new()
	n.seed = seed
	n.frequency = 0.011
	n.fractal_octaves = 2
	var tones := [Color("c6d3e6"), Color("d3deed"), Color("dfe8f4"), Color("ebf2fb")]
	var im := Image.create(256, 256, false, Image.FORMAT_RGBA8)
	for y in 256:
		for x in 256:
			# склейка краёв
			var u := x / 256.0
			var v := y / 256.0
			var a := lerpf(n.get_noise_2d(x, y), n.get_noise_2d(x - 256, y), u)
			var b := lerpf(n.get_noise_2d(x, y - 256), n.get_noise_2d(x - 256, y - 256), u)
			var k := lerpf(a, b, v) * 1.6 + 1.6 + (((x + y * 2) % 4 + 0.5) / 4.0 - 0.5) * 0.55 + (F.h(x, y, 401) - 0.5) * 0.5
			im.set_pixel(x, y, Color(tones[clampi(int(k), 0, 3)], alpha))
	for i in 70:
		# гребешок: светлая дужка и голубая тень под ней
		var x := int(F.h(i, seed, 402) * 238.0) + 4
		var y := int(F.h(seed, i, 403) * 246.0) + 4
		var w := 5 + int(F.h(i, i, 404) * 8.0)
		for q in w:
			var up := int(1.6 * sin(PI * q / (w - 1)))
			im.set_pixel(x + q, y - up, Color(Color("f6faff"), alpha))
			im.set_pixel(x + q, y - up + 1, Color(Color("b9c8e0"), alpha))
	return im


# утоптанное пятно тропинки: сплошной наст, рыхлый край, вмятины шагов. Пятна ложатся внахлёст и сливаются в дорожку
static func _tread(seed: int) -> Image:
	var im := F.blank(40, 32)
	for y in 32:
		for x in 40:
			var r := Vector2((x - 19.5) / 19.5, (y - 15.5) / 15.5).length()
			var grain := ((x + y * 2) % 4 + 0.5) / 4.0 * 0.5 + F.h(x, y, seed + 1) * 0.5
			if smoothstep(1.0, 0.66, r) > grain:
				var q := F.h(x / 3, y / 2, seed + 2)
				im.set_pixel(x, y, Color("b6c2d6") if q < 0.55 else (Color("c0cbdd") if q < 0.88 else Color("a8b3c9")))
	for i in 4:
		var x := 11 + int(F.h(i, seed, 405) * 16.0)
		var y := 8 + int(F.h(seed, i, 406) * 13.0)
		F.box(im, x, y, 3, 4, Color("95a1ba"))
		F.box(im, x, y + 4, 3, 1, Color("d3dcea"))
	return im


const FALL := {
	0: [Color("f7c9d6"), Color("fff0f2"), Color("e79ab4")],
	2: [Color("d9862c"), Color("b9502a"), Color("e8b83c"), Color("8c4a24")],
}


static func paint(im: Image, lvl, season: int) -> void:
	match season:
		0, 2: _petals(im, lvl, FALL[season])
		3: winter(im, lvl)


# ковёр под деревьями: места известны, только когда на улице уже стоят двери (atmosphere.gd tree_spot)
static func carpet(lvl, trees: Array[Vector2]) -> void:
	var im: Image = lvl.floor_im
	lvl.floor_im = null
	if im == null or not FALL.has(lvl.season) or trees.is_empty():
		return
	scatter(im, lvl, trees)
	lvl.texture.update(im)


static func scatter(im: Image, lvl, trees: Array[Vector2]) -> void:
	if not FALL.has(lvl.season):
		return
	for at in trees:
		var c := (at / 1.5).round() + Vector2(1, 10)
		for k in (102 if lvl.season == 0 else 138):
			var a := F.h(k, int(c.x), 411) * TAU
			var r := sqrt(F.h(int(c.y), k, 412)) * 52.0
			_leaf(im, lvl, int(c.x + cos(a) * r), int(c.y + absf(sin(a)) * r * 0.62), FALL[lvl.season], k)


# лепестки и листья: гуще у стен, куда их сметает ветер
static func _petals(im: Image, lvl, cols: Array) -> void:
	var T := F.T
	for y in lvl.H:
		for x in lvl.W:
			if not lvl.is_floor(x, y) or lvl.room_name_at(x, y) in preload("res://atmosphere.gd").COVER:
				continue
			var wall: bool = not lvl.is_floor(x, y - 1) or not lvl.is_floor(x - 1, y) or not lvl.is_floor(x + 1, y)
			for k in (5 if wall else (1 if F.h(x, y, 413) < 0.4 else 0)):
				_leaf(im, lvl, x * T + int(F.h(x, k, 414 + y) * T), y * T + int(F.h(y, k, 415 + x) * T), cols, k + x)


static func _leaf(im: Image, lvl, x: int, y: int, cols: Array, k: int) -> void:
	if x < 1 or y < 1 or x >= im.get_width() - 3 or y >= im.get_height() - 2 or not lvl.is_floor(x / F.T, y / F.T):
		return
	var c: Color = cols[k % cols.size()]
	F.box(im, x, y, 2, 1, c)
	F.px(im, x + k % 2, y + 1, F.tone(c, -0.3))
	F.px(im, x + 2, y, F.tone(c, 0.2))


static func winter(im: Image, lvl) -> void:
	if _snow == null:
		_snow = _field(0.92, 7)
		_thick = _field(0.80, 9)
		_far = _field(0.26, 11)
		for k in 4:
			_paths.append(_tread(430 + k * 5))
	var T := F.T
	var fronts := {}
	var open := {}                  # заснеженная мостовая
	for f in lvl.city.fronts:
		for i in 4:
			for j in 4:
				if j < 3 or not f.has("pic"):          # дома из Blender ниже четырёх клеток: стена за ними тоже в снегу
					fronts[Vector2i(f["p"].x / 16 + i, f["p"].y / 16 - 1 - j)] = true
	var arches: Array = lvl.def["pish"]
	for ps in arches:
		var half: float = float(ps[2]) + 12.0
		for i in range(floori((ps[0] * 2 - half) / T), ceili((ps[0] * 2 + half) / T)):
			for j in range(-3, 2):
				fronts[Vector2i(i, int(ps[1]) + j)] = true
	var cover: Array = preload("res://atmosphere.gd").COVER
	for y in lvl.H:
		for x in lvl.W:
			var at := Vector2i(x * T, y * T)
			var src := Rect2i(x % 8 * T, y % 8 * T, T, T)
			if lvl.is_floor(x, y):
				if lvl.room_name_at(x, y) in cover or lvl.in_arik(Vector2(x + 0.5, y + 0.5) * 48.0):
					continue
				im.blend_rect(_snow, src, at)
				open[Vector2i(x, y)] = true
			elif not lvl.is_floor(x, y + 1) and not lvl.is_floor(x, y + 2) and not fronts.has(Vector2i(x, y)):
				var close: bool = lvl.is_floor(x - 1, y) or lvl.is_floor(x + 1, y) or lvl.is_floor(x, y - 1)
				im.blend_rect(_thick if close else _far, src, at)
	# тропинки там, где ходят люди: пятно на клетке и на полпути к соседней
	for q: Vector2i in lvl.trodden:
		if not open.has(q):
			continue
		var here := _sway(q)
		for d: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(-1, 1)]:
			if lvl.trodden.has(q + d) and open.has(q + d):
				var at := (here + _sway(q + d)) / 2
				im.blend_rect(_paths[posmod(q.x * 3 + q.y + d.x * 2 + d.y, 4)], Rect2i(0, 0, 40, 32), at - Vector2i(20, 16))
	# сугробы у стен
	for q: Vector2i in open:
		var at := q * T
		if not lvl.is_floor(q.x, q.y - 1): _bank(im, at + Vector2i(0, 6), Vector2i(0, 1), q.x)
		if not lvl.is_floor(q.x, q.y + 1): _bank(im, at + Vector2i(0, T - 1), Vector2i(0, -1), q.x)
		if not lvl.is_floor(q.x - 1, q.y): _bank(im, at, Vector2i(1, 0), q.y)
		if not lvl.is_floor(q.x + 1, q.y): _bank(im, at + Vector2i(T - 1, 0), Vector2i(-1, 0), q.y)
	for y in lvl.H:
		for x in lvl.W:
			if not lvl.is_floor(x, y) and not lvl.is_floor(x, y + 1) and lvl.is_floor(x, y + 2) and not fronts.has(Vector2i(x, y)):
				_cap(im, x * T, y * T, T, x + y)
	for ps in arches:
		_cap(im, int(ps[0] * 2 - ps[2]) - 2, int(ps[1]) * T - 63, int(ps[2] * 2) + 4, int(ps[0]))
	for f in lvl.city.fronts:
		if f.has("pic"):
			preload("res://facades.gd").snow(im, f)
			continue
		var x: int = f["p"].x * 2
		var top: int = f["p"].y * 2 - (102 if f["high"] else 82)
		for k in 8:
			_cap(im, x + k * 16 + 1, top - 12, 12, k + x)
		_cap(im, x, top + 41, 128, x)
		if int(f["seed"]) % 3 == 1:
			_cap(im, x + 17, top - 25, 20, x + 3)


# дорожка чуть виляет
static func _sway(q: Vector2i) -> Vector2i:
	return q * F.T + Vector2i(16 + int(sin(q.x * 1.7 + q.y) * 5.0), 16 + int(cos(q.y * 1.3 + q.x) * 4.0))


# снежная шапка: неровный нижний край, голубая тень
static func _cap(im: Image, x: int, y: int, w: int, s: int) -> void:
	for i in w:
		var h := 3 + int(2.4 * absf(sin((i + s * 7) * 0.31)) + 1.6 * F.h(i / 3, s, 421))
		if i == 0 or i == w - 1:
			h = maxi(1, h - 2)
		F.box(im, x + i, y, 1, h, Color("eef4fc"))
		F.px(im, x + i, y + h - 1, Color("b4c4e0"))
		F.px(im, x + i, y, Color("ffffff"))


# сугроб: волнистый край, белая спина, голубая тень с наветренной стороны
static func _bank(im: Image, at: Vector2i, dir: Vector2i, s: int) -> void:
	for i in F.T:
		var u := i + s * 32
		var h := 7 + int(4.0 * sin(u * 0.071) + 2.5 * sin(u * 0.19 + 1.3) + 1.5 * F.h(u / 3, s, 431))
		for j in h:
			var p := at + (Vector2i(i, 0) if dir.y != 0 else Vector2i(0, i)) + dir * j
			var left := h - 1 - j
			var c := Color("a9bbda") if left == 0 else (Color("c8d6ea") if left == 1 else (Color("e3ecf8") if left < 4 else Color("f4f8ff")))
			F.px(im, p.x, p.y, c)
