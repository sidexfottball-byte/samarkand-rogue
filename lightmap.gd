extends RefCounted
# Карта неподвижного света района: факелы (R), фонари и лавки (G), окна (B), открытость небу (A).
# Свет идёт от источника по полу и упирается в стены и в высокие предметы, поэтому за колонной лежит тень.
# Это только картинка: заметность вора считает game._light_at, как и раньше.
const CELL := 12.0          # мировых пикселей на точку карты
const LEAK := 0.10          # сколько света остаётся в тени (отражённый)
const SOFT := [Vector2(-9, 0), Vector2(9, 0), Vector2(0, 7)]   # три точки пламени дают мягкий край

var w := 0
var h := 0
var data := PackedFloat32Array()
var solid := PackedByteArray()
var foot := PackedInt32Array()      # для точек стены: строка пола под ней, -1 — света нет
var posts: Array = []               # высокие предметы: [центр, радиус]


func build(g) -> Dictionary:
	var lvl = g.lvl
	var ts: float = g.TS
	w = int(lvl.W * ts / CELL)
	h = int(lvl.H * ts / CELL)
	data.resize(w * h * 4)
	data.fill(0.0)
	var per := int(ts / CELL)
	solid.resize(w * h)
	foot.resize(w * h)
	for y in h:
		for x in w:
			solid[y * w + x] = 0 if lvl.is_floor(x / per, y / per) else 1
	for x in w:
		# снизу вверх: стена до четырёх клеток над полом освещена так же, как пол у её подножия
		var last := -999
		for y in range(h - 1, -1, -1):
			var i := y * w + x
			if solid[i] == 0:
				last = y
				foot[i] = y
			else:
				foot[i] = last if last - y <= per * 4 and last > 0 else -1
	# боковые стены и нижние бордюры берут свет у ближайшего пола
	var side := foot.duplicate()
	for y in h:
		for x in w:
			var i := y * w + x
			if foot[i] >= 0:
				continue
			for d in range(1, per + 1):
				if y - d >= 0 and solid[i - d * w] == 0:
					side[i] = y - d
					break
				if x - d >= 0 and solid[i - d] == 0 or x + d < w and solid[i + d] == 0:
					side[i] = -2 - (x - d if x - d >= 0 and solid[i - d] == 0 else x + d)
					break
	foot = side
	posts = []
	for pr in g.props:
		if pr["los"] or pr["name"] in ["fountain", "tut"]:
			for c in pr["cols"]:
				posts.append([(pr["pos"] + c[0]) / CELL, maxf(0.7, float(c[1]) * 0.62 / CELL)])
	for t: Vector2 in lvl.torches:
		_spread(t + Vector2(0, 12), t + Vector2(0, 100), 330.0, 1.0, 0)
	for lp: Vector4 in g.lamps:
		var at := Vector2(lp.x, lp.y)
		var base := at
		for pr in g.props:
			if pr["pos"].x == lp.x and absf(pr["pos"].y - lp.y) < 90.0:
				base = pr["pos"] + Vector2(0, 14)
		_spread(at, base, lp.z, lp.w, 1)
	for f in lvl.city.fronts:
		var p := Vector2(f["p"]) * 3.0 + Vector2(96, -56)
		_spread(p, p + Vector2(0, 74), 190.0, 0.85, 2)
	_sky(g)
	var im := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var i := (y * w + x) * 4
			im.set_pixel(x, y, Color(minf(1.0, data[i] * 0.7), minf(1.0, data[i + 1] * 0.7), minf(1.0, data[i + 2] * 0.7), data[i + 3]))
	return {"map": ImageTexture.create_from_image(im), "solid": _solid_texture(lvl)}


# сетка стен для движущихся фонарей: их тени шейдер считает сам
func _solid_texture(lvl) -> ImageTexture:
	var im := Image.create(lvl.W, lvl.H, false, Image.FORMAT_R8)
	for y in lvl.H:
		for x in lvl.W:
			im.set_pixel(x, y, Color.BLACK if lvl.is_floor(x, y) else Color.WHITE)
	return ImageTexture.create_from_image(im)


# at — где видно свечение, base — откуда свет расходится по полу
func _spread(at: Vector2, base: Vector2, radius: float, power: float, ch: int) -> void:
	var a := at / CELL
	var b := base / CELL
	var r := radius / CELL
	var near := []
	for p in posts:
		var d: float = p[0].distance_to(b)
		if d < r + 2.0 and d > p[1] + 0.8:
			near.append(p)
	for y in range(maxi(0, int(a.y - r / 1.3)), mini(h, int(a.y + r / 1.3) + 1)):
		for x in range(maxi(0, int(a.x - r)), mini(w, int(a.x + r) + 1)):
			var d := Vector2(x + 0.5 - a.x, (y + 0.5 - a.y) * 1.3).length()
			if d >= r:
				continue
			var i := y * w + x
			var f := foot[i]
			if f == -1:
				continue
			var goal := Vector2(x + 0.5, f + 0.5)
			if f <= -2:
				goal = Vector2(-2 - f + 0.5, y + 0.5)
			var seen := 0.0
			for s: Vector2 in SOFT:
				if _clear(b + s / CELL, goal, near):
					seen += 0.3334
			var t := 1.0 - d / r
			data[i * 4 + ch] += pow(t, 1.5) * power * lerpf(LEAK, 1.0, seen)


func _clear(a: Vector2, b: Vector2, near: Array) -> bool:
	var d := b - a
	var n := int(maxf(absf(d.x), absf(d.y))) + 1
	var step := d / n
	var p := a
	for k in n:
		p += step
		var x := int(p.x)
		var y := int(p.y)
		if x < 0 or y < 0 or x >= w or y >= h or solid[y * w + x] == 1:
			return k >= n - 1
	var len2 := maxf(0.01, d.length_squared())
	for q in near:
		var t := clampf((q[0] - a).dot(d) / len2, 0.0, 1.0)
		if t < 0.96 and (a + d * t).distance_squared_to(q[0]) < q[1] * q[1]:
			return false
	return true


# улица открыта небу, в залах полумрак, переход размыт
func _sky(g) -> void:
	var lvl = g.lvl
	var per := int(g.TS / CELL)
	var open := PackedFloat32Array()
	open.resize(lvl.W * lvl.H)
	for y in lvl.H:
		for x in lvl.W:
			var name: String = lvl.room_name_at(x, mini(lvl.H - 1, y))
			if not lvl.is_floor(x, y):
				for k in range(1, 4):
					if lvl.is_floor(x, y + k):
						name = lvl.room_name_at(x, y + k)
						break
			open[y * lvl.W + x] = 0.42 if name in g.air.COVER else (0.8 if name == "alley" else 1.0)
	for y in h:
		for x in w:
			var fx := (x + 0.5) / per - 0.5
			var fy := (y + 0.5) / per - 0.5
			var x0 := clampi(floori(fx), 0, lvl.W - 2)
			var y0 := clampi(floori(fy), 0, lvl.H - 2)
			var i: int = y0 * lvl.W + x0
			data[(y * w + x) * 4 + 3] = lerpf(lerpf(open[i], open[i + 1], clampf(fx - x0, 0, 1)), lerpf(open[i + lvl.W], open[i + lvl.W + 1], clampf(fx - x0, 0, 1)), clampf(fy - y0, 0, 1))
