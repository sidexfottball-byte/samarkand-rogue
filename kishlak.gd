extends RefCounted
# Побочка «кишлак». Поля сохнут: арык перекрыт тремя заслонками. Садовник Умид просит пустить воду.
# Открывать надо снизу вверх, от поля: за верхней заслонкой стоит вода, и если нижняя закрыта, она выйдет из берегов.
# Тогда верхнюю опускают обратно. Награда: крестьяне помогают, урожай на грядках растёт вдвое быстрее.
# Сценки: stage.gd "kishlak_hello" (знакомство) и "kishlak" (здесь же задание). Проверка: tools/kishlak_test.gd
const TS := 48.0
const Pix := preload("res://pix.gd")
const F := preload("res://fine.gd")
const Kit := preload("res://quest_kit.gd")
const M := preload("res://masonry.gd")
# заслонки снимает tools/blender/sluice.py теми же глазами, что и вора: кадр = высота доски
const GATE := preload("res://art/kishlak/gate.png")
const HELD := preload("res://art/kishlak/held.png")

# всё в плитках квартала. Заслонки по порядку воды: у истока, на улице, у поля; вор берётся за них стоя на мостках
const GATES := [Vector2(10.5, 6.7), Vector2(10.5, 18.7), Vector2(15.5, 28.7)]
const ARIKS := [[4, 22, 56, 1], [4, 33, 27, 1], [10, 4, 1, 18], [15, 23, 1, 10]]      # те же, что в places.gd
const JUNCTIONS := [Vector2i(10, 22), Vector2i(15, 22), Vector2i(15, 33)]
const SOURCE := Vector2i(10, 4)
const PARTIAL := 4.0                  # воды за средней заслонкой хватает на столько плиток по полю
const FLOW := 6.0                     # плиток в секунду
# куда можно зайти: у поля, по переходу через арык и проходу, по улице, по проходу в верхний двор, и мостки у заслонок
const AREA := [Rect2(16.1, 27.45, 7.9, 5.35), Rect2(16.1, 21.5, 1.5, 6.2), Rect2(11.1, 17.45, 8.0, 4.45), Rect2(10.95, 5.2, 0.7, 12.8), Rect2(11.1, 5.2, 4.0, 7.6),
	Rect2(15.2, 28.4, 1.2, 0.45), Rect2(10.2, 18.4, 1.0, 0.45), Rect2(10.2, 6.4, 1.0, 0.45)]
const FIELD := Rect2(4.0, 27.0, 27.0, 14.0)      # хлопковое поле кишлака
const HERO_AT := Vector2(19.0, 30.2)
const UMID_AT := Vector2(20.6, 30.2)

static var demo_hold := false
static var q := {}
static var dry_now := false           # арык сейчас сухой: не плещет и из него не напиться
static var _net := {}                 # плитка арыка -> [расстояние от истока, откуда пришла вода]
static var _kept := {}


# ---------- когда ----------

static func done(g) -> bool:
	return g.Tale.seen(g, "kishlak")


static func waiting(g) -> bool:
	return g.Tale.on(g) and not done(g) and not g.Tale.seen(g, "kishlak_hello") and g.Road.open(g, "village")


static func active(g) -> bool:
	return g.Tale.on(g) and not done(g) and g.Tale.seen(g, "kishlak_hello")


# поле сохнет, пока задание не сделано
static func dry(g) -> bool:
	return g.Tale.on(g) and not done(g)


static func near_umid(g) -> bool:
	if g.town == null or g._clock_hours() < 8.0 or g._clock_hours() > 19.0:
		return false
	return g.hero.pos.distance_to(spot(g)) < 7.0 * TS


static func spot(g) -> Vector2:
	for e in g.enemies:
		if e.job.get("dweller", "") == "umid" and not e.dead:
			return e.pos
	return (g.town.cell_off("village") + Vector2(30, 20)) * TS


static func met(g) -> void:
	g.Goals.pick = ""
	g._say("Кишлак: поговори с садовником Умидом, когда будешь готов пустить воду.", 6.0)


static func start(g) -> void:
	g.Tale.play(g, "kishlak", g.hero.pos)


static func finish(g) -> void:
	g._sfx("good", null, 0.0)
	g._say("Крестьяне помогают: на твоих грядках всё растёт вдвое быстрее.", 8.0)


# ---------- сеть арыка ----------

static func net() -> Dictionary:
	if not _net.is_empty():
		return _net
	var all := {}
	for a in ARIKS:
		for y in range(a[1], a[1] + a[3]):
			for x in range(a[0], a[0] + a[2]):
				all[Vector2i(x, y)] = true
	for t in JUNCTIONS:
		all[t] = true
	_net[SOURCE] = [0, SOURCE + Vector2i(0, -1)]
	var next := [SOURCE]
	while not next.is_empty():
		var t: Vector2i = next.pop_front()
		for d: Vector2i in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1)]:
			if all.has(t + d) and not _net.has(t + d):
				_net[t + d] = [_net[t][0] + 1, t]
				next.append(t + d)
	return _net


static func far(t: Vector2i) -> float:
	return float(net()[t][0])


static func gate_s(i: int) -> float:
	var p: Vector2 = GATES[i]
	return far(Vector2i(p)) + p.y - floorf(p.y)


static func end_s() -> float:
	var best := 0.0
	for t in net():
		best = maxf(best, far(t))
	return best + 1.0


# докуда вода должна дойти, чтобы всё поле напилось
static func field_s() -> float:
	return far(Vector2i(30, 33)) + 3.8


# когда до этого места на поле дойдёт вода (расстояние по арыку): v — плитки квартала
static func reach_s(v: Vector2) -> float:
	if v.y >= 34.0:      # ниже полевого арыка: по бороздам вниз
		return far(Vector2i(clampi(int(v.x), 4, 30), 33)) + (v.y - 34.0) * 0.55
	return far(Vector2i(15, clampi(int(v.y), 27, 32))) + absf(v.x - 15.5) * 0.3      # выше: в стороны от проточного арыка


# точка на главном пути воды: от истока вниз, к полю и по полю на восток (за ней идёт камера)
static func at_s(s: float) -> Vector2:
	var path := [Vector2i(30, 33)]
	while path[0] != SOURCE:
		path.push_front(net()[path[0]][1])
	var k := clampi(int(s), 0, path.size() - 1)
	var a := Vector2(path[k]) + Vector2(0.5, 0.5)
	var b := Vector2(path[mini(k + 1, path.size() - 1)]) + Vector2(0.5, 0.5)
	return a.lerp(b, clampf(s - k, 0.0, 1.0))


# докуда вода дойдёт при таких заслонках
static func target(open: Array) -> float:
	if not open[1]:
		return gate_s(1)
	if not open[2]:
		return gate_s(2)
	return end_s() if open[0] else far(Vector2i(15, 33)) + PARTIAL


# где вода выходит из берегов: -1 нигде, 1 у средней, 2 у нижней
static func spill(open: Array, front: float) -> int:
	if not open[1]:
		return 1 if open[0] else -1
	return 2 if not open[2] and front >= gate_s(2) - 0.05 else -1


# ---------- задание ----------

static func reset() -> void:
	q = {}


static func _at(v: Vector2) -> Vector2:
	return (v + q["off"]) * TS


static func _tile(p: Vector2) -> Vector2:
	return p / TS - q["off"]


static func begin(g, on: Dictionary) -> void:
	q = {"off": on["off"], "t": 0.0, "open": [false, false, false], "p": [0.0, 0.0, 0.0], "front": gate_s(1), "puddle": [0.0, 0.0, 0.0], "reach": {}, "grab": -1, "follow": 0.0, "say": "", "say_t": 0.0,
		"warned": -1, "done": 0.0, "spills": 0, "splash": 0.0, "look": 0.0, "look_at": -1}
	var men: Dictionary = on["men"]
	Kit.put(men["hero"], _at(HERO_AT), PI, "breathe", 5.0)
	Kit.put(men["umid"], _at(UMID_AT), PI, "breathe", 5.0)
	for i in 3:
		on["props"]["gate%d" % i] = GATES[i] + Vector2(0, 0.04)
	on["free"] = true
	on["bare"] = Rect2(_at(Vector2(3.0, 3.0)), Vector2(58.0, 38.0) * TS)      # стража, отара, мешки и грабли на время дела убраны
	on["zoom"] = 4.0 / 3.0
	on["cut"] = {}
	on["at"] = men["hero"]["pos"]
	_say("Умид: открывай снизу вверх, сначала у поля. Вода стоит наверху.", 5.0)


static func _say(text: String, t := 2.8) -> void:
	q["say"] = text
	q["say_t"] = t


static func _e(g) -> bool:
	return demo_hold or g.Opt.down("interact")


# у какой заслонки стоит вор
static func near(p: Vector2) -> int:
	for i in 3:
		if p.distance_to(GATES[i]) < 0.85:
			return i
	return -1


static func can_lower(i: int) -> bool:
	var at := spill(q["open"], q["front"])
	return at >= 0 and i < at


static func tick(g, on: Dictionary, dt: float) -> bool:
	q["t"] += dt
	g.town.stream(g, dt)
	q["say_t"] = maxf(0.0, q["say_t"] - dt)
	var m: Dictionary = on["men"]["hero"]
	var umid: Dictionary = on["men"]["umid"]
	var was: Vector2 = m["pos"]
	var open: Array = q["open"]
	var i: int = near(_tile(m["pos"])) if q["done"] == 0.0 else -1
	var hold: bool = i >= 0 and _e(g) and q["look"] <= 0.6 and (not open[i] or can_lower(i) or q["p"][i] < 1.0)
	if hold and q["grab"] != i:
		q["grab"] = i
		g._sfx("creak", null, -4.0)
	if not hold:
		q["grab"] = -1
	for k in 3:      # доска: тянут вверх, толкают вниз, отпустили — садится на место
		var p: float = q["p"][k]
		if q["grab"] == k and _tile(m["pos"]).distance_to(GATES[k]) < 0.06:
			if open[k] and can_lower(k):
				p -= dt / 1.1
				if p <= 0.0:
					p = 0.0
					open[k] = false
					q["grab"] = -1
					g._sfx("latch", null, -2.0)
			elif not open[k]:
				p += dt / 1.7
				if p >= 1.0:
					p = 1.0
					_opened(g, k)
			else:
				p = minf(1.0, p + dt / 1.7)
		else:
			p = move_toward(p, 1.0 if open[k] else 0.0, dt * 0.8)
		q["p"][k] = clampf(p, 0.0, 1.0)
	if q["grab"] >= 0:
		var to := _at(GATES[q["grab"]])
		m["pos"] = (m["pos"] as Vector2).move_toward(to, 200.0 * dt)
		m["face"] = rotate_toward(m["face"], PI / 2.0, 12.0 * dt)
		if m["pos"].distance_to(to) < 3.0:
			m["walk"] = false
			m["anim"] = "sluice"
			m["fps"] = 1.0
			m["t"] = float(frame(q["grab"]))
		else:
			m["walk"] = true
			m["anim"] = "stride"
			m["gait"] = fposmod(m["gait"] + (m["pos"] as Vector2).distance_to(was) / 5.0, 12.0)
		g.hero.pos = m["pos"]
	elif q["done"] == 0.0 and q["follow"] <= 0.0 and q["look"] <= 0.0:
		Kit.walk(g, m, g.inp["move"], g.inp["sneak"], dt, q["off"], AREA, [])
	else:
		m["walk"] = false
		m["anim"] = "breathe"
		m["fps"] = 5.0
	g.inp["interact"] = false
	_water(g, on, dt)
	# камера: пока вода идёт после открытой заслонки, смотрит на её край
	var eye: Vector2 = m["pos"]
	if q["look"] > 0.0 and q["grab"] < 0:      # разлив: камера показывает, где вышла вода
		q["look"] -= dt
		eye = _at(GATES[q["look_at"]]) + Vector2(0, -30)
	elif q["follow"] > 0.0:
		q["follow"] -= dt
		eye = _at(at_s(q["front"]))
		if absf(q["front"] - target(open)) < 0.1 and spill(open, q["front"]) < 0:
			q["follow"] = minf(q["follow"], 0.9)
	on["at"] = (on["at"] as Vector2).lerp(eye, 1.0 - exp(-dt * 3.6))
	umid["face"] = rotate_toward(umid["face"], (m["pos"] - umid["pos"]).angle(), 4.0 * dt)
	if open[0] and open[1] and open[2] and q["front"] >= field_s():
		q["done"] += dt
		if q["done"] > 2.4:
			return true
	return false


# кадр доски и рук: пока тянет, чуть дёргается от натуги
static func frame(i: int) -> int:
	var k := int(round(q["p"][i] * 5.0))
	if q["grab"] == i and q["p"][i] > 0.05 and q["p"][i] < 0.95 and int(q["t"] * 9.0) % 4 == 0:
		k -= 1
	return clampi(k, 0, 5)


static func _opened(g, i: int) -> void:
	var open: Array = q["open"]
	open[i] = true
	q["grab"] = -1
	q["p"][i] = 1.0
	g._sfx("latch", null, 0.0)
	g._sfx("splash", null, 2.0)
	var moves: bool = target(open) > q["front"] + 0.5
	if moves or spill(open, q["front"]) >= 0:
		q["follow"] = 5.0
	if spill(open, maxf(q["front"], target(open))) >= 0:
		return
	if i == 2 and not open[1]:
		_say("Умид: тут пока сухо, вода стоит выше. Иди к следующей.", 3.2)
	elif i == 1 and not open[0]:
		_say("Умид: пошла! Только мало. Открой верхнюю, у истока.", 3.6)
	elif open[0] and open[1] and open[2]:
		_say("Умид: вот это вода!", 2.4)


static func _water(g, _on: Dictionary, dt: float) -> void:
	var open: Array = q["open"]
	var want := target(open)
	var was: float = q["front"]
	q["front"] = move_toward(was, want, FLOW * dt)
	var at := spill(open, q["front"])
	if at >= 0 and at != q["warned"]:
		q["warned"] = at
		q["spills"] += 1
		q["look"] = 2.6
		q["look_at"] = at
		q["follow"] = 0.0
		g._sfx("shout", null, -4.0)
		_say("Умид: стой, зальёт! Внизу закрыто: опусти верхнюю и начни с нижней.", 4.5)
	if at < 0:
		q["warned"] = -1
	for k in 3:
		q["puddle"][k] = move_toward(q["puddle"][k], 1.0 if k == at else 0.0, dt * (0.6 if k == at else 0.8))
	q["splash"] -= dt
	if q["splash"] <= 0.0 and (absf(q["front"] - was) > 0.001 or at >= 0):
		q["splash"] = 0.55
		g._sfx("splash", null, -12.0, 0.15)
	if at >= 0:      # разлив поле не поит: вода уходит в дорогу, кусты выше нижней заслонки остаются сухими
		for k in q["reach"].keys():
			if k > gate_s(1):
				q["reach"].erase(k)
	for k in range(int(was), int(q["front"]) + 1 if at < 0 else int(was)):
		if not q["reach"].has(k):
			q["reach"][k] = q["t"]      # когда вода дошла досюда: от этого часа оживает земля и кусты


# ---------- рисунок ----------

static func _tex(key: String, make: Callable) -> Texture2D:
	if not _kept.has(key):
		_kept[key] = ImageTexture.create_from_image(make.call())
	return _kept[key]


# плитка арыка, как в мостовой (masonry.gd): mask — в какие стороны идёт русло (1 вверх, 2 вправо, 4 вниз, 8 влево)
static func _channel(mask: int, wet: bool) -> Texture2D:
	return _tex("ch%d%s" % [mask, wet], func():
		var im := Image.create(32, 32, false, Image.FORMAT_RGBA8)
		for y in 32:
			for x in 32:
				var u := Vector2(x + 0.5 - 16.0, y + 0.5 - 16.0)
				var d := 99.0      # насколько далеко от середины русла
				for a in [[1, Vector2(0, -1)], [2, Vector2(1, 0)], [4, Vector2(0, 1)], [8, Vector2(-1, 0)]]:
					if mask & a[0]:
						var along: float = u.dot(a[1])
						var side: float = absf(u.dot(Vector2(-a[1].y, a[1].x)))
						d = minf(d, maxf(side, -along))
				if d > 10.0:
					continue
				var c: Color
				if d > 8.0:
					c = Color("7d5a38")
					if F.h(x, y, 262) < 0.16:
						c = F.tone(c, 0.2)
				elif d > 5.0:
					c = Color("4a3424")
				elif wet:
					c = Color("1f5064").lerp(Color("2c7284"), (d + 2.0) / 8.0)
					if F.h(x / 5, y, 261) < 0.14:
						c = Color("5fa7b4")
				else:      # сухое дно в трещинах
					c = Color("d2aa70") if d < 3.5 else Color("a88456")
					if F.h(x / 3, y / 4, 263) < 0.25:
						c = F.tone(c, 0.14)
					if (x * 3 + y * 5 + int(F.h(x / 6, y / 6, 264) * 7.0)) % 9 == 0:
						c = Color("5e3e26")
				im.set_pixel(x, y, c)
		return im)


static func _mask(t: Vector2i) -> int:
	var all := net()
	var m := 0
	for a in [[1, Vector2i(0, -1)], [2, Vector2i(1, 0)], [4, Vector2i(0, 1)], [8, Vector2i(-1, 0)]]:
		if all.has(t + a[1]):
			m |= a[0]
	return m | (1 if t == SOURCE else 0)


static func _plank() -> Texture2D:
	return _tex("plank", func():
		var im := Image.create(32, 32, false, Image.FORMAT_RGBA8)
		M.bridge(im, 0, 0)
		return im)


# сколько секунд назад вода дошла досюда в задании; -1 ещё не дошла
static func age(v: Vector2) -> float:
	var k := int(reach_s(v))
	return q["t"] - q["reach"][k] if q["reach"].has(k) else -1.0


# какими сейчас стоят кусты хлопка в этом месте (плитки квартала): 0 сухие, 1 зелёные, 2 с коробочками
static func stage_at(g, v: Vector2) -> int:
	if g.Stage.on.get("id", "") == "kishlak" and not q.is_empty():
		if q["done"] > 0.0:
			return 2
		var a := age(v)
		return 0 if a < 0.7 else (1 if a < 1.9 else 2)
	return 0 if dry(g) else 2


# для atmosphere.gd: куст в этой точке мира; меньше 2 — рисовать наш
static func bush(g, p: Vector2) -> int:
	if g.town == null or g.lvl.key == "deep":
		return 2
	var v: Vector2 = p / TS - g.town.cell_off("village")
	return stage_at(g, v) if FIELD.has_point(v) else 2


# куст, пока не напился: 0 сухие прутья, 1 отошёл, зелёный, ещё без коробочек
static func cotton(stage: int) -> Texture2D:
	return _tex("cot%d" % stage, func():
		var i := F.blank(22, 24)
		var stem := Color("7a5a34") if stage == 0 else Color("4e6a2a")
		for e in [[Vector2(11, 22), Vector2(11, 9)], [Vector2(11, 17), Vector2(5, 10)], [Vector2(11, 15), Vector2(17, 9)], [Vector2(11, 20), Vector2(18, 16)], [Vector2(11, 19), Vector2(4, 17)]]:
			F.line(i, e[0], e[1], 1, stem)
		if stage == 0:
			for q_: Vector2 in [Vector2(6, 13), Vector2(16, 12), Vector2(17, 18), Vector2(8, 19)]:
				F.ell(i, q_.x, q_.y, 2.0, 1.2, Color("b0924e"))
		else:
			for q_: Vector2 in [Vector2(6, 11), Vector2(16, 10), Vector2(11, 8), Vector2(5, 18), Vector2(17, 17), Vector2(9, 15), Vector2(14, 15)]:
				F.ell(i, q_.x, q_.y + 1.0, 3.6, 2.6, Color("3c5a22"))
				F.ell(i, q_.x, q_.y, 3.4, 2.4, Color("5a8a30"))
				F.px(i, int(q_.x), int(q_.y) - 1, Color("8cbc4a"))
		return F.rim(i))


# всё арычное и полевое. front: докуда дошла вода (s); soil: 0 не трогать землю, 1 вся сухая, 2 по воде в задании
static func paint(g, c: CanvasItem, off: Vector2, front: float, shallow: bool, soil: int, t: float) -> void:
	if soil > 0:      # земля: сухая пыльная с трещинами, после воды тёмная; край мокрого рваный, мелкими клочками
		for y in range(int(FIELD.position.y), int(FIELD.end.y)):
			for x in range(int(FIELD.position.x), int(FIELD.end.x)):
				var p := (Vector2(x, y) + off) * TS
				if net().has(Vector2i(x, y)) or not g._in_view(p + Vector2(24, 24), 40.0):
					continue
				var dry_here := 0
				for j in 3:
					for i in 3:
						var v := Vector2(x + (i + 0.5) / 3.0, y + (j + 0.5) / 3.0)
						var wet: float = age(v + Vector2(Pix._h(x * 3 + i, y * 3 + j, 9) - 0.5, Pix._h(x * 3 + i, y * 3 + j, 10) - 0.5) * 1.3) if soil == 2 else -1.0
						var cell := Rect2(p + Vector2(i, j) * 16.0, Vector2(16, 16))
						if wet < 0.0:
							dry_here += 1
							c.draw_rect(cell, Color(0.82, 0.66, 0.4, 0.3))
						else:
							c.draw_rect(cell, Color(0.12, 0.08, 0.05, 0.3 * clampf(wet * 1.4, 0.0, 1.0)))
				if dry_here > 6:
					var o := Vector2(Pix._h(x, y, 7) * 16.0, Pix._h(x, y, 8) * 16.0) + p + Vector2(8, 8)
					for a in [[Vector2(0, 0), Vector2(11, -3)], [Vector2(11, -3), Vector2(19, 5)], [Vector2(11, -3), Vector2(13, -12)], [Vector2(0, 0), Vector2(-7, 6)]]:
						c.draw_line(o + a[0], o + a[1], Color(0.28, 0.18, 0.08, 0.55), 1.5)
	for tile: Vector2i in net():
		var p := (Vector2(tile) + off) * TS
		if not g._in_view(p + Vector2(24, 24), 40.0):
			continue
		var mask := _mask(tile)
		var rect := Rect2(p, Vector2(TS, TS))
		var d := far(tile)
		var share := clampf(front - d, 0.0, 1.0)
		var mine := tile.x != 10 and tile.x != 15 or tile.y == 22 or tile.y == 33      # старые арыки уже в мостовой
		if share < 1.0 or not mine:
			c.draw_texture_rect(_channel(mask, false), rect, false)
		if share <= 0.0:
			continue
		var from: Vector2i = net()[tile][1] - tile      # вода входит с этой стороны
		var src := Rect2(0, 0, 32, 32)
		var dst := rect
		if from.y < 0:
			src.size.y *= share
			dst.size.y *= share
		elif from.y > 0:
			src.position.y = 32.0 * (1.0 - share); src.size.y = 32.0 * share
			dst.position.y += TS * (1.0 - share); dst.size.y = TS * share
		elif from.x < 0:
			src.size.x *= share
			dst.size.x *= share
		else:
			src.position.x = 32.0 * (1.0 - share); src.size.x = 32.0 * share
			dst.position.x += TS * (1.0 - share); dst.size.x = TS * share
		var thin := shallow and d > gate_s(0) and d < gate_s(1) - 0.5
		c.draw_texture_rect_region(_channel(mask, true), dst, src, Color(1, 1, 1, 0.55 if thin else 1.0))
		var from_dir := Vector2(-from)
		for j in 2:      # рябь бежит по течению
			var u := fposmod(t * 0.9 + j * 0.5 + d * 0.37, 1.0)
			if u < share:
				var at := p + Vector2(24, 24) + from_dir * (u - 0.5) * TS + Vector2(-from_dir.y, from_dir.x) * (-5.0 + 10.0 * j)
				c.draw_line(at, at + from_dir * 7.0, Color(0.75, 0.92, 0.95, 0.5), 2.0)
		if share < 1.0:      # пенный край
			var edge := p + Vector2(24, 24) + from_dir * (share - 0.5) * TS
			for j in 5:
				c.draw_circle(edge + Vector2(-from_dir.y, from_dir.x) * (-7.0 + 3.5 * j) + from_dir * sin(t * 14.0 + j * 2.1) * 2.5, 2.6, Color(0.9, 0.97, 1.0, 0.85))
	for gp: Vector2 in GATES:      # мостки у заслонок
		c.draw_texture_rect(_plank(), Rect2((Vector2(floorf(gp.x), floorf(gp.y)) + off) * TS + Vector2(0, -3), Vector2(TS, TS * 0.82)), false)
	for x in [15, 16, 17]:      # старый мостик через уличный арык поверх воды
		c.draw_texture_rect(_plank(), Rect2((Vector2(x, 22) + off) * TS, Vector2(TS, TS)), false)


static func gate_art(c: CanvasItem, foot: Vector2, k: int, held := false) -> void:
	var tex: Texture2D = HELD if held else GATE
	c.draw_texture_rect_region(tex, Rect2(foot + Vector2(-46.5, -90.0), Vector2(93, 90)), Rect2(62 * k, 0, 62, 60))


static func draw_low(g, on: Dictionary, c: CanvasItem) -> void:
	if q.is_empty():
		return
	var shallow: bool = q["open"][1] and not q["open"][0] and q["front"] > gate_s(1) + 1.0
	paint(g, c, q["off"], q["front"], shallow, 2, q["t"])
	for i in 3:      # вышла из берегов: лужа растекается у закрытой заслонки
		var r: float = q["puddle"][i]
		if r <= 0.01:
			continue
		var at := _at(GATES[i]) + Vector2(0, -22)
		for ring in [[1.0, Color(0.17, 0.45, 0.52, 0.72)], [0.66, Color(0.2, 0.52, 0.6, 0.6)]]:
			var pts := PackedVector2Array()
			for k in 24:
				var a := TAU * k / 24.0
				var w := 1.0 + 0.16 * sin(a * 5.0 + i) + 0.05 * sin(q["t"] * 5.0 + a * 3.0)
				pts.append(at + Vector2(cos(a) * 78.0, sin(a) * 40.0) * r * ring[0] * w)
			c.draw_colored_polygon(pts, ring[1])
		for k in 3:
			var u := fposmod(q["t"] * 0.9 + k * 0.33, 1.0)
			c.draw_set_transform(at, 0.0, Vector2(1.0, 0.52))
			c.draw_arc(Vector2.ZERO, 74.0 * r * u, 0, TAU, 24, Color(0.85, 0.96, 1.0, (1.0 - u) * 0.8), 2.0)
			c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func draw_thing(g, k: String, _p: Vector2) -> void:
	if q.is_empty() or not k.begins_with("gate"):
		return
	var i := int(k.substr(4))
	var f := frame(i)
	var m: Dictionary = g.Stage.on["men"]["hero"]
	var at := _at(GATES[i])
	var held: bool = m["anim"] == "sluice" and m["pos"].distance_to(at) < 4.0
	gate_art(g.world, at, f, held)
	# под поднятой доской бьёт вода, если перед ней есть что держать
	if f > 0 and q["front"] > gate_s(i) - 0.3 and q["front"] < gate_s(i) + 2.5:
		for n in 9:
			var u := fposmod(q["t"] * 3.0 + n * 0.11, 1.0)
			g.world.draw_circle(at + Vector2(-13.0 + 3.2 * n, -5.0 + u * 14.0 - sin(u * PI) * 6.0), 2.6 * (1.0 - u) + 1.0, Color(0.88, 0.96, 1.0, 0.85 * (1.0 - u)))


static func draw_top(_g, on: Dictionary, c: CanvasItem) -> void:
	if q.is_empty() or q["done"] > 0.0:
		return
	var m: Dictionary = on["men"]["hero"]
	for i in 3:      # где заслонки: стрелка над закрытой и над той, что пора опустить
		if (not q["open"][i] or can_lower(i)) and near(_tile(m["pos"])) != i:
			Kit.arrow(c, _at(GATES[i]) + Vector2(0, -100), q["t"])
	if q["grab"] >= 0 and m["anim"] == "sluice":
		Kit.bar(c, m["pos"] + Vector2(0, -104), q["p"][q["grab"]])


static func draw_hud(g, on: Dictionary, c: CanvasItem) -> void:
	if q.is_empty():
		return
	var m: Dictionary = on["men"]["hero"]
	var at := spill(q["open"], q["front"])
	Kit.goal(c, "Вода идёт на поле!" if q["done"] > 0.0 else ("Заливает! Опусти верхнюю заслонку" if at >= 0 else "Пусти воду на поле: три заслонки"), q["t"])
	var i := near(_tile(m["pos"]))
	var e: String = g.Opt.key_name(g.Opt.code("interact"))
	var tip := ""
	if i >= 0 and q["done"] == 0.0:
		if can_lower(i) and q["open"][i]:
			tip = "Держи %s: опустить заслонку" % e
		elif not q["open"][i]:
			tip = "Держи %s: поднять заслонку" % e
	elif q["t"] < 9.0:
		tip = "Открывай снизу вверх: сначала ту, что у поля"
	if tip != "":
		Kit.tip(c, tip)
	if q["say_t"] > 0.0:
		var f := ThemeDB.fallback_font
		var wide := f.get_string_size(q["say"], HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 28.0
		c.draw_rect(Rect2(640 - wide / 2.0, 588.0, wide, 34), Color(0.07, 0.05, 0.05, 0.85))
		c.draw_string(f, Vector2(640 - wide / 2.0 + 14.0, 612.0), q["say"], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("fff3d8"))


# ---------- в самом кишлаке, без задания ----------

# рисуется поверх мостовой квартала: пока задание не сделано, арык сухой и поле вянет; потом всё зелёное
static func ground(g, c: CanvasItem) -> void:
	dry_now = false
	var here: bool = g.Stage.on.get("id", "") == "kishlak"
	if g.town == null or g.lvl.key == "deep" or here and g.Stage.on["play"] != null:
		return      # в задании всё это рисует draw_low
	var off: Vector2 = g.town.cell_off("village")
	if not g._in_view((off + Vector2(18, 22)) * TS, 1400.0):
		return
	var parched: bool = dry(g) and not (here and not q.is_empty() and q["done"] > 0.0)      # в последней сценке поле уже напоено
	dry_now = parched
	paint(g, c, off, gate_s(1) if parched else end_s(), false, 1 if parched else 0, g.time)
	for i in 3:
		gate_art(c, (GATES[i] + off) * TS, 0 if parched else 5)
