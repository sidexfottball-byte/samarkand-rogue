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
var ox := 0                         # левый верхний угол счёта, в клетках карты
var oy := 0
const ROOFED := preload("res://atmosphere.gd").COVER


func build(g) -> Dictionary:
	var from := {"torches": g.lvl.torches, "lamps": g.lamps, "fronts": g.lvl.city.fronts, "props": g.props}
	var im := region(g.lvl, Rect2i(0, 0, g.lvl.W, g.lvl.H), from, 0) if g.lvl.W < WIDE else _wide(g.lvl, from)
	return {"map": ImageTexture.create_from_image(im), "solid": _solid_texture(g.lvl)}


# длинный ход под городом: куски считаются разом на всех ядрах, иначе вход туда замирает на секунду
const WIDE := 90
const PART := 24
static var ready := {}      # уже посчитанные длинные карты: огни те же — свет тот же
static var soon := {}       # считаются заранее, пока вагонетка едет


static func _id(lvl, from: Dictionary) -> int:
	var tall: Array = [] if lvl.kind == "vault" else from["props"].map(func(p): return [p["name"], p["pos"], p.get("gone", false)])
	return hash([lvl.grid, from["torches"], from["lamps"], tall])


# начать считать свет длинной карты в стороне
static func start(lvl, from: Dictionary) -> int:
	var id := _id(lvl, from)
	if ready.has(id) or soon.has(id):
		return id
	var n := ceili(lvl.W / float(PART))
	var out := []
	out.resize(n)
	var me: Script = load("res://lightmap.gd")
	var one := func(k: int) -> void:
		var box := Rect2i(k * PART, 0, mini(PART, lvl.W - k * PART), lvl.H)
		var near := {"torches": from["torches"], "fronts": from["fronts"], "props": from["props"],
			"lamps": from["lamps"].filter(func(q): return q.x > (box.position.x - 10) * 48.0 and q.x < (box.end.x + 10) * 48.0)}
		out[k] = me.new().region(lvl, box, near, 10)
	soon[id] = {"group": WorkerThreadPool.add_group_task(one, n, -1, true), "out": out, "size": Vector2i(lvl.W, lvl.H), "lvl": lvl}
	return id


func _wide(lvl, from: Dictionary) -> Image:
	var id := start(lvl, from)
	for k in soon.keys():      # начатое доводим до конца, чтобы задачи не висели
		var q: Dictionary = soon[k]
		WorkerThreadPool.wait_for_group_task_completion(q["group"])
		var im := Image.create(int(q["size"].x * 48.0 / CELL), int(q["size"].y * 48.0 / CELL), false, Image.FORMAT_RGBA8)
		for i in q["out"].size():
			im.blit_rect(q["out"][i], Rect2i(Vector2i.ZERO, q["out"][i].get_size()), Vector2i(int(i * PART * 48.0 / CELL), 0))
		ready[k] = im
		soon.erase(k)
	while ready.size() > 12:
		ready.erase(ready.keys()[0 if ready.keys()[0] != id else 1])
	return ready[id]


# свет куска карты; вокруг берётся запас, чтобы огни соседей не обрывались на границе
func region(lvl, box: Rect2i, from: Dictionary, margin := 7) -> Image:
	var ts := 48.0
	ox = box.position.x - margin
	oy = box.position.y - margin
	var o := Vector2(ox, oy) * ts
	w = int((box.size.x + margin * 2) * ts / CELL)
	h = int((box.size.y + margin * 2) * ts / CELL)
	data.resize(w * h * 4)
	data.fill(0.0)
	var per := int(ts / CELL)
	solid.resize(w * h)
	foot.resize(w * h)
	for y in h:
		for x in w:
			solid[y * w + x] = 0 if lvl.is_floor(ox + x / per, oy + y / per) else 1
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
	for pr in from["props"]:
		if pr["los"] or pr["name"] in ["fountain", "tut"]:
			for c in pr["cols"]:
				posts.append([(pr["pos"] - o + c[0]) / CELL, maxf(0.7, float(c[1]) * 0.62 / CELL)])
	for t: Vector2 in from["torches"]:
		_spread(t - o + Vector2(0, 12), t - o + Vector2(0, 100), 330.0, 1.0, 0)
	for lp: Vector4 in from["lamps"]:
		if lp.w <= 0.0:      # погашен
			continue
		var at := Vector2(lp.x, lp.y)
		var base := at
		for pr in from["props"]:
			if pr["pos"].x == lp.x and absf(pr["pos"].y - lp.y) < 90.0:
				base = pr["pos"] + Vector2(0, 14)
		_spread(at - o, base - o, lp.z, lp.w, 1)
	for f in from["fronts"]:
		var p := Vector2(f["p"]) * 3.0 + Vector2(96, -56) - o
		_spread(p, p + Vector2(0, 74), 190.0, 0.58 if f.has("pic") else 0.85, 2)
	_sky(lvl)
	var m := margin * per
	var im := Image.create(w - m * 2, h - m * 2, false, Image.FORMAT_RGBA8)
	for y in h - m * 2:
		for x in w - m * 2:
			var i := ((y + m) * w + x + m) * 4
			im.set_pixel(x, y, Color(minf(1.0, data[i] * 0.7), minf(1.0, data[i + 1] * 0.7), minf(1.0, data[i + 2] * 0.7), data[i + 3]))
	return im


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
func _sky(lvl) -> void:
	var per := int(48.0 / CELL)
	var tw := w / per
	var th := h / per
	var open := PackedFloat32Array()
	open.resize(tw * th)
	for y in th:
		for x in tw:
			var tx: int = ox + x
			var ty: int = oy + y
			var name: String = lvl.room_name_at(tx, ty)
			if not lvl.is_floor(tx, ty):
				for k in range(1, 4):
					if lvl.is_floor(tx, ty + k):
						name = lvl.room_name_at(tx, ty + k)
						break
			open[y * tw + x] = 0.42 if name in ROOFED else (0.8 if name == "alley" else 1.0)
	for y in h:
		for x in w:
			var fx := (x + 0.5) / per - 0.5
			var fy := (y + 0.5) / per - 0.5
			var x0 := clampi(floori(fx), 0, tw - 2)
			var y0 := clampi(floori(fy), 0, th - 2)
			var i: int = y0 * tw + x0
			data[(y * w + x) * 4 + 3] = lerpf(lerpf(open[i], open[i + 1], clampf(fx - x0, 0, 1)), lerpf(open[i + tw], open[i + tw + 1], clampf(fx - x0, 0, 1)), clampf(fy - y0, 0, 1))
