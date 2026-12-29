extends RefCounted
# Арены хозяев: у каждого своя, и столбов нет ни у кого, кроме дэва. Слово автора 29.12. Зовут deep.gd и strata.gd.
#   Марид   мраморный чертог со срезанными углами, посередине мелкий бассейн, по краям раковины и кораллы
#   Аждаха  неровная пещера, пол свит кольцами, вокруг кладки яиц, рёбра и огненные трещины
#   Нигора  зал-веретено, острый с боков: на полу алая звезда из нитей, с потолка висят старые куклы, рваные полотнища и свечи
#   Рыцарь  овальное ристалище: песок в каменном кольце, стяги, стойки с оружием и жаровни
# Вещи: tools/blender/arena.py. Всё стоит у самых стен, середина чистая.
const F := preload("res://fine.gd")
const Pix := preload("res://pix.gd")
const TS := 48.0
const T := 32
static var dim := 1.0                # Нигора гасит свет в своём зале (nigora.gd)
const DOOR := [67, 73]               # сюда сверху выходит коридор: эти клетки не занимать


static func mid(b: Rect2i) -> Vector2: return Vector2(b.position) + Vector2(b.size) * 0.5


# есть ли здесь пол: клетка от середины зала
static func inside(id: String, b: Rect2i, x: int, y: int) -> bool:
	var v := Vector2(x + 0.5, y + 0.5) - mid(b)
	if x >= DOOR[0] and x < DOOR[1] and v.y < 0.0:
		return true
	match id:
		"marid":                         # срезанные углы
			return absf(v.x) + absf(v.y) * 0.9 < 23.4
		"ajdaha":                        # живая неровная пещера
			var a := v.angle()
			var k := 1.0 + 0.07 * sin(a * 3.0 + 0.8) + 0.05 * sin(a * 7.0) + 0.03 * sin(a * 11.0 + 2.0)
			return Vector2(v.x / 20.4, v.y / 8.7).length() < k
		"demon":                         # веретено
			return pow(absf(v.x) / 21.0, 1.5) + pow(absf(v.y) / 9.0, 2.2) < 1.0
		"knight":
			return Vector2(v.x / 18.6, v.y / 8.6).length() < 1.0
	return true


static func rocks(id: String, b: Rect2i) -> Array:
	var out := []
	for y in range(b.position.y, b.end.y):
		var from := -1
		for x in range(b.position.x, b.end.x + 1):
			var rock: bool = x < b.end.x and not inside(id, b, x, y)
			if rock and from < 0:
				from = x
			elif not rock and from >= 0:
				out.append([from, y, x - from, 1])
				from = -1
	return out


# ---------- пол ----------

static func paint(im: Image, lvl, id: String, b: Rect2i) -> void:
	var c := mid(b) * T
	match id:
		"marid": _pool(im, lvl, c)
		"ajdaha": _nest(im, lvl, b, c)
		"knight": _ring(im, lvl, c)
		"demon": _star(im, lvl, c)


static func _each(im: Image, lvl, c: Vector2, rad: Vector2, dye: Callable) -> void:
	for y in range(int(c.y - rad.y), int(c.y + rad.y) + 1):
		for x in range(int(c.x - rad.x), int(c.x + rad.x) + 1):
			if x < 0 or y < 0 or x >= im.get_width() or y >= im.get_height() or not lvl.is_floor(x / T, y / T):
				continue
			var v := Vector2(x - c.x, y - c.y)
			var col = dye.call(x, y, Vector2(v.x / rad.x, v.y / rad.y).length(), v)
			if col != null:
				im.set_pixel(x, y, col)


# бассейн по щиколотку: мозаичный борт, ступень, вода, на дне восьмилучевой узор
const POOL := Vector2(262, 112)

static func _pool(im: Image, lvl, c: Vector2) -> void:
	_each(im, lvl, c, POOL, func(x: int, y: int, d: float, v: Vector2):
		if d > 1.0:
			return null
		var px := (1.0 - d) * POOL.y          # примерно сколько точек от края
		var a := v.angle()
		if px < 2.0:
			return Color("4c5c68")
		if px < 5.0:
			return Color("e4e8e2") if y > c.y else Color("b8c4c8")
		if px < 11.0:                         # мозаика: синяя, белая, золотая
			var q := posmod(int((a + PI) / TAU * 168.0), 4)
			var col: Color = [Color("2b62a0"), Color("e0e6dc"), Color("3a86b8"), Color("d0a850")][q]
			return F.tone(col, (F.h(x / 2, y / 2, 901) - 0.5) * 0.16)
		if px < 13.0:
			return Color("2a3c4c")
		if px < 17.0 and v.y < 0.0:           # тень борта на воде
			return Color("16465c")
		var deep := clampf((px - 13.0) / 60.0, 0.0, 1.0)
		var w := Color("3f9ab0").lerp(Color("1d6480"), deep)
		var u := v.length() * 0.9
		var petal := 26.0 + 11.0 * absf(cos(a * 4.0))
		var far := Vector2(v.x * 0.52, v.y).length()
		if absf(far - petal) < 1.7 or absf(far - 58.0) < 1.2:
			w = w.lerp(Color("e8d8a0"), 0.42)
		var rip := F.h((x + int(4.0 * sin(y * 0.3))) / 9, y, 902)
		if rip < 0.05:
			w = w.lerp(Color("c8f4f4"), 0.62)
		elif rip > 0.95:
			w = F.tone(w, -0.16)
		elif sin(u * 0.42) > 0.985:
			w = w.lightened(0.10)
		return w)


# пол выглажен кольцами змея, посередине гарь
static func _nest(im: Image, lvl, b: Rect2i, c: Vector2) -> void:
	_each(im, lvl, c, Vector2(620, 262), func(x: int, y: int, d: float, v: Vector2):
		if d > 1.0:
			return null
		var was := im.get_pixel(x, y)
		var turn := (d * 5.2 + v.angle() / TAU + 0.06 * sin(v.angle() * 5.0))      # спираль следа
		var q := turn - floorf(turn)
		var wear := (1.0 - d) * 0.8 + 0.2
		var ash := clampf(1.0 - d * 2.1 + 0.3 * (F.h(x / 3, y / 3, 911) - 0.5), 0.0, 1.0)
		was = was.lerp(Color("1c1014"), ash * 0.62)
		if q < 0.10:
			return was.darkened(0.34 * wear)
		if q < 0.16:
			return was.lightened(0.20 * wear)
		if q > 0.9:
			return was.darkened(0.16 * wear)
		if q > 0.2 and q < 0.85 and posmod(int(v.length() * 0.3 + v.angle() * 40.0), 9) == 0 and F.h(x / 2, y / 2, 912) < 0.4:      # чешуя тёрла камень
			return was.lightened(0.09 * wear)
		return was)
	load("res://strata.gd")._cracks(im, lvl, b, Color("ff5a14"), Color("ffc050"), 11)


# песок в каменном кольце, следы ударов
const SAND := Vector2(516, 224)

static func _ring(im: Image, lvl, c: Vector2) -> void:
	_each(im, lvl, c, SAND, func(x: int, y: int, d: float, v: Vector2):
		if d > 1.0:
			return null
		var px := (1.0 - d) * SAND.y
		var a := v.angle()
		if px < 13.0:                         # бортовой камень: блоки по кругу
			var u := (a + PI) / TAU * 92.0
			var s := u - floorf(u)
			var col := F.tone(Color("7c8096"), (F.h(int(u), 3, 921) - 0.5) * 0.34)
			if s < 0.06 or px < 1.2:
				return Color("262632")
			if px < 3.0:
				return col.lightened(0.22)
			if px > 11.0:
				return Color("2c2a34")
			if posmod(int(u), 8) == 0 and absf(s - 0.5) < 0.22 and absf(px - 6.5) < 2.4:
				return Color("8e2c3c")        # красный камень через каждые восемь
			return col
		var sand := Color("a08a6c").lerp(Color("8a745a"), F.h(x / 5, y / 4, 922))
		sand = F.tone(sand, (F.h(x, y, 923) - 0.5) * 0.16)
		if px < 18.0 and v.y < 0.0:
			sand = sand.darkened(0.24)
		var rake := Vector2(v.x * 0.45, v.y).length()      # разровнено граблями кругами
		if posmod(int(rake * 0.5 + 1.2 * sin(a * 9.0)), 6) == 0:
			sand = sand.darkened(0.09)
		return sand)
	for k in 46:                             # зарубки от сабель и пятна копоти
		var a := F.h(k, 1, 924) * TAU
		var at := c + Vector2.from_angle(a) * SAND * (0.12 + 0.76 * sqrt(F.h(k, 2, 925)))
		var to := at + Vector2.from_angle(F.h(k, 3, 926) * TAU) * (10.0 + 18.0 * F.h(k, 4, 927)) * Vector2(1.0, 0.7)
		if lvl.is_floor(int(at.x) / T, int(at.y) / T) and lvl.is_floor(int(to.x) / T, int(to.y) / T):
			F.line(im, at, to, 1 + k % 2, Color("5c4a3c"))
			F.line(im, at + Vector2(0, 1 + k % 2), to + Vector2(0, 1 + k % 2), 1, Color("c0aa86"))


# круг чар: двенадцать точек по кругу, и от каждой к каждой пятой натянута алая нить; вокруг протёртый камень
const STAR := Vector2(470, 210)

static func _star(im: Image, lvl, c: Vector2) -> void:
	_each(im, lvl, c, STAR * 1.12, func(x: int, y: int, d: float, v: Vector2):
		if d > 1.0:
			return null
		var was := im.get_pixel(x, y)
		var k := d * 1.12
		var a := atan2(v.y / STAR.y, v.x / STAR.x)
		if absf(k - 1.0) < 0.012 or absf(k - 0.94) < 0.007:
			return Color("8e2440").lerp(Color("c8485c"), F.h(x / 2, y / 2, 941))
		if k > 0.94 and k < 1.0:             # между кругами узелки
			var u := (a + PI) / TAU * 48.0
			return Color("a8324a") if absf(u - roundf(u)) < 0.07 else was.darkened(0.30)
		if k < 0.94:
			return was.lerp(Color("4a3550"), 0.40 + 0.16 * F.h(x / 6, y / 5, 942))
		return was.darkened(0.04))
	for k in 12:
		var p := c + Vector2.from_angle(k * TAU / 12.0) * STAR * 0.94
		var q := c + Vector2.from_angle((k + 5) * TAU / 12.0) * STAR * 0.94
		F.line(im, p + Vector2(0, 1), q + Vector2(0, 1), 1, Color("1c0c18"))
		F.line(im, p, q, 1, Color("a02c48"))
	for k in 12:
		var p := c + Vector2.from_angle(k * TAU / 12.0) * STAR * 0.94
		for y in range(-4, 5):
			for x in range(-6, 7):
				var r := Vector2(x / 6.5, y / 4.5).length()
				if r < 1.0:
					im.set_pixel(int(p.x) + x, int(p.y) + y, Color("e0566a") if r < 0.55 else Color("5c1830"))


# ---------- вещи у стен ----------

static func furnish(g, id: String, b: Rect2i) -> void:
	var c := mid(b)
	# мягкий свет над серединой: бойцов видно и без факела
	var air: Color = {"marid": Color(0.52, 0.86, 0.94), "ajdaha": Color(1.0, 0.62, 0.40), "knight": Color(1.0, 0.84, 0.66), "demon": Color(1.0, 0.66, 0.78)}[id]
	for x: float in [-11.0, -3.7, 3.7, 11.0]:
		var sky: Dictionary = g._prop("lava", c.x + x, c.y, [], false, "deco")
		sky["draw"] = func(_c, _q): pass
		sky["glow"] = func(): return [sky["pos"], 400.0, (0.62 * dim if id == "demon" else 0.46), air]
	match id:
		"marid":
			for x: float in [-17.4, -9.6, -3.4, 3.4, 9.6]:
				_lamp(g, c + Vector2(x, -6.9), Color(0.55, 0.86, 1.0))
			for v: Vector2 in [Vector2(-13.6, -7.0), Vector2(6.6, -7.1), Vector2(-15.4, 6.8), Vector2(15.2, 6.9)]:
				_thing(g, "coral", c + v, 17.0, Color(1.0, 0.62, 0.62), 90.0)
			for v: Vector2 in [Vector2(-18.6, -0.6), Vector2(18.9, 0.8), Vector2(-6.4, -7.0), Vector2(0.0, 7.6)]:
				_thing(g, "shell", c + v, 15.0, Color(0.86, 0.94, 1.0), 110.0)
			for v: Vector2 in [Vector2(-12.0, 7.5), Vector2(12.0, 7.5), Vector2(-0.1, -7.2)]:
				load("res://strata.gd")._col(g, "big_jug", c.x + v.x, c.y + v.y, g._circ(15), 0, false, 58.0)
		"ajdaha":
			for v: Vector2 in [Vector2(-15.6, -4.6), Vector2(-9.0, 7.0), Vector2(9.4, 6.9), Vector2(5.4, -7.1)]:
				_thing(g, "eggs", c + v, 20.0, Color(1.0, 0.60, 0.34), 100.0)
			for v: Vector2 in [Vector2(-3.4, -7.3), Vector2(16.4, 4.2)]:
				_thing(g, "shells", c + v, 18.0)
			for v: Vector2 in [Vector2(-10.6, -6.4), Vector2(1.6, 7.6)]:
				_thing(g, "ribs", c + v, 18.0)
			for v: Vector2 in [Vector2(-17.8, 1.6), Vector2(18.4, -1.6), Vector2(1.2, -7.4)]:
				_thing(g, "skull", c + v, 13.0)
			for v: Vector2 in [Vector2(-18.4, -1.4), Vector2(-14.4, 5.6), Vector2(17.8, 1.6)]:
				load("res://strata.gd").spike(g, c.x + v.x, c.y + v.y, 1)
			for k in 11:                     # трещины светят: те же места, что в _cracks
				var v := Vector2(b.position.x + 1.0 + F.h(b.position.x + k, b.position.y, 831) * (b.size.x - 2.0), b.position.y + 1.2 + F.h(b.position.y, k, 832) * (b.size.y - 2.0))
				var q: Dictionary = g._prop("lava", v.x, v.y, [], false, "deco")
				q["draw"] = func(_c, _q): pass
				q["glow"] = func(): return [q["pos"], 130.0, 0.66 + 0.10 * sin(g.time * 1.7 + k * 2.0), Color(1.0, 0.46, 0.18)]
		"demon":
			for v: Vector2 in [Vector2(-9.4, -6.6), Vector2(-3.1, -7.9), Vector2(3.3, -7.9), Vector2(9.6, -6.6)]:
				_thing(g, "veil", c + v, 12.0)
			for v: Vector2 in [Vector2(-12.6, -5.2), Vector2(-6.2, -7.5), Vector2(6.4, -7.5), Vector2(12.8, -5.2), Vector2(-14.6, 3.6), Vector2(14.8, 3.6)]:
				_thing(g, "doll", c + v, 12.0)
			for v: Vector2 in [Vector2(-16.0, -2.6), Vector2(0.0, -8.0), Vector2(16.2, -2.6), Vector2(-10.6, 5.9), Vector2(10.6, 5.9), Vector2(-4.4, 7.7), Vector2(4.6, 7.7)]:
				var p := _thing(g, "candles", c + v, 14.0)
				p["glow"] = func(): return [p["pos"] + Vector2(0, -34), 210.0, (0.84 + 0.05 * sin(g.time * 8.0 + v.x)) * dim, Color(1.0, 0.56, 0.52)]
		"knight":
			for x: float in [-10.4, -5.2, 0.0, 5.2]:
				_banner(g, c + Vector2(x, -8.1 + 0.022 * x * x))
			for v: Vector2 in [Vector2(-7.8, -6.75), Vector2(2.6, -7.75), Vector2(-15.6, 2.6)]:
				_thing(g, "rack", c + v, 20.0)
			for v: Vector2 in [Vector2(-14.4, -4.3), Vector2(-2.6, -7.6), Vector2(8.0, -6.8), Vector2(16.9, 1.6), Vector2(-9.6, 6.7), Vector2(9.6, 6.7)]:
				_fire(g, c + v)


static func _thing(g, name: String, at: Vector2, r: float, light = null, far := 0.0) -> Dictionary:
	var p: Dictionary = g._prop("arena_" + name, at.x, at.y, [[Vector2(0, -4), r]], false, "deco")
	p["draw"] = func(c, q):
		var mod := Color.WHITE
		if g.hero.pos.y < q["pos"].y and g.hero.pos.y > q["pos"].y - 90.0 and absf(g.hero.pos.x - q["pos"].x) < 40.0:
			mod.a = 0.5
		Pix.shadow(c, q["pos"] + Vector2(0, -2), r * 1.6, 0.4)
		g.Mob.draw(c, "arena", name, int(g.time * 7.0 + at.x) if name in ["banner", "veil", "doll", "candles"] else 0, q["pos"], Vector2.DOWN, mod)
	if light != null:
		p["glow"] = func(): return [p["pos"] + Vector2(0, -26), far, 0.5, light]
	return p


static func _banner(g, at: Vector2) -> void: _thing(g, "banner", at, 9.0)


static func _fire(g, at: Vector2) -> void:
	var p := _thing(g, "brazier", at, 17.0)
	var was: Callable = p["draw"]
	p["draw"] = func(c, q):
		was.call(c, q)
		for k in 3:
			Pix.spr(c, "flame", q["pos"] + Vector2(-11 + k * 11, -48 + (k % 2) * 5), 3, int(g.time * 11.0 + k * 3 + at.x) % 8)
	p["glow"] = func(): return [p["pos"] + Vector2(0, -56), 250.0, 0.92 + 0.06 * sin(g.time * 9.0 + at.x), Color(1.0, 0.70, 0.38)]


# голубой огонь в чаше: светит в чертоге марида
static func _lamp(g, at: Vector2, col: Color) -> void:
	var p: Dictionary = g._prop("lampstand", at.x, at.y, [[Vector2(0, -4), 10.0]], false)
	p["glow"] = func(): return [p["pos"] + Vector2(0, -60), 240.0, 0.9, col]
