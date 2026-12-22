extends RefCounted
# Времена года: каждые четыре игровых дня новое. Меняется только картинка.
# Весна — цветёт урюк, лето — как обычно, осень — листопад, зима — снег на земле, зубцах и куполах.
const F := preload("res://fine.gd")
const NAMES := ["весна", "лето", "осень", "зима"]
const DAYS := 4
static var _snow: Image
static var _thick: Image


static func of_day(day: int) -> int:
	return (maxi(1, day) - 1) / DAYS % 4


# бесшовный кусок 256×256: снег с рваными краями по решётке; cover — какая доля укрыта
static func _field(cover: float, seed: int) -> Image:
	var n := FastNoiseLite.new()
	n.seed = seed
	n.frequency = 0.016
	n.fractal_octaves = 3
	var im := Image.create(256, 256, false, Image.FORMAT_RGBA8)
	for y in 256:
		for x in 256:
			# склейка краёв
			var u := x / 256.0
			var v := y / 256.0
			var a := lerpf(n.get_noise_2d(x, y), n.get_noise_2d(x - 256, y), u)
			var b := lerpf(n.get_noise_2d(x, y - 256), n.get_noise_2d(x - 256, y - 256), u)
			var k := lerpf(a, b, v) * 1.5 + 0.5 + cover - 0.5
			var d := F.h(x, y, 401)
			# от проталины к сугробу: крупа, тонкий снег, плотный
			var grain := ((x + y * 2) % 4 + 0.5) / 4.0 * 0.6 + d * 0.4
			var full := smoothstep(0.34, 0.62, k)
			if full > grain:
				var c := Color("d3deee")
				if full < 0.6: c = Color("a9b9d2")
				elif k > 0.80 and d > 0.4: c = Color("e9f0fa")
				elif d < 0.06: c = Color("bccae0")
				im.set_pixel(x, y, Color(c, 0.94 if full > 0.6 else 0.8))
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
	for at in trees:
		var c := (at / 1.5).round() + Vector2(1, 10)
		for k in (102 if lvl.season == 0 else 138):
			var a := F.h(k, int(c.x), 411) * TAU
			var r := sqrt(F.h(int(c.y), k, 412)) * 52.0
			_leaf(im, lvl, int(c.x + cos(a) * r), int(c.y + absf(sin(a)) * r * 0.62), FALL[lvl.season], k)
	lvl.texture.update(im)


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
		_snow = _field(0.62, 7)
		_thick = _field(0.86, 9)
	var T := F.T
	var fronts := {}
	for f in lvl.city.fronts:
		for i in 4:
			for j in 4:
				fronts[Vector2i(f["p"].x / 16 + i, f["p"].y / 16 - 1 - j)] = true
	var arches: Array = lvl.DISTRICTS[lvl.key]["pish"]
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
				# сугробы у стен
				if not lvl.is_floor(x, y - 1): _bank(im, at + Vector2i(0, 6), Vector2i(0, 1), x)
				if not lvl.is_floor(x, y + 1): _bank(im, at + Vector2i(0, T - 1), Vector2i(0, -1), x)
				if not lvl.is_floor(x - 1, y): _bank(im, at, Vector2i(1, 0), y)
				if not lvl.is_floor(x + 1, y): _bank(im, at + Vector2i(T - 1, 0), Vector2i(-1, 0), y)
			elif not lvl.is_floor(x, y + 1) and not lvl.is_floor(x, y + 2) and (lvl.is_floor(x - 1, y) or lvl.is_floor(x + 1, y) or lvl.is_floor(x, y - 1)) and not fronts.has(Vector2i(x, y)):
				im.blend_rect(_thick, src, at)
	for y in lvl.H:
		for x in lvl.W:
			if not lvl.is_floor(x, y) and not lvl.is_floor(x, y + 1) and lvl.is_floor(x, y + 2) and not fronts.has(Vector2i(x, y)):
				_cap(im, x * T, y * T, T, x + y)
	for ps in arches:
		_cap(im, int(ps[0] * 2 - ps[2]) - 2, int(ps[1]) * T - 63, int(ps[2] * 2) + 4, int(ps[0]))
	for f in lvl.city.fronts:
		var x: int = f["p"].x * 2
		var top: int = f["p"].y * 2 - (102 if f["high"] else 82)
		for k in 8:
			_cap(im, x + k * 16 + 1, top - 12, 12, k + x)
		_cap(im, x, top + 41, 128, x)
		if int(f["seed"]) % 3 == 1:
			_cap(im, x + 17, top - 25, 20, x + 3)


# снежная шапка: неровный нижний край, голубая тень
static func _cap(im: Image, x: int, y: int, w: int, s: int) -> void:
	for i in w:
		var h := 3 + int(2.4 * absf(sin((i + s * 7) * 0.31)) + 1.6 * F.h(i / 3, s, 421))
		if i == 0 or i == w - 1:
			h = maxi(1, h - 2)
		F.box(im, x + i, y, 1, h, Color("eef4fc"))
		F.px(im, x + i, y + h - 1, Color("b4c4e0"))
		F.px(im, x + i, y, Color("ffffff"))


static func _bank(im: Image, at: Vector2i, dir: Vector2i, s: int) -> void:
	for i in F.T:
		var h := 4 + int(4.0 * absf(sin((i + s * 32) * 0.11)) + 2.0 * F.h((i + s * 32) / 4, s, 431))
		for j in h:
			var p := at + (Vector2i(i, 0) if dir.y != 0 else Vector2i(0, i)) + dir * j
			F.px(im, p.x, p.y, Color("b4c4e0") if j == h - 1 else (Color("e2ebf7") if j > h - 4 else Color("f3f8ff")))
