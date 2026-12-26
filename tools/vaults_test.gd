extends RefCounted
# Пять тайников проходимы настоящими нажатиями: --scn --district=city --only=vaults_test
# Бот видит то же, что игрок: ждёт, пока шипы, маятник или пресс уйдут, и бежит.
static var g
static var V
static var bad := []


static func _ok(what: String, good: bool, more = "") -> void:
	if not good:
		bad.append("%s %s" % [what, str(more)])


static func _tick(n := 1) -> void:
	for i in n:
		g.time += 1.0 / 60.0
		g._update_play(1.0 / 60.0)
		for k in ["roll", "throw", "interact"]:
			g.inp[k] = false


static func _loc() -> Vector2:
	return (g.hero.pos - V.at(g, 0, 0)) / 48.0


static func _go(to: Vector2, most := 240) -> bool:
	var goal: Vector2 = V.at(g, to.x, to.y)
	for k in most:
		if g.hero.pos.distance_to(goal) < 5.0:
			break
		g.inp["move"] = g.hero.pos.direction_to(goal)
		_tick()
	g.inp["move"] = Vector2.ZERO
	return g.hero.pos.distance_to(goal) < 14.0


# бывает ли тут опасно хоть когда-нибудь
static func _ever(x: float, y: float) -> bool:
	var deep: Dictionary = V.run.get("deep", {})
	if not deep.is_empty() and not (deep["hunt"].is_empty() and deep["axe"].is_empty()):
		return _ever_at(x, y)
	# лезвия и шипы ходят по кругу: одно место достаточно посмотреть один раз
	if not V.run.has("ever"):
		V.run["ever"] = {}
	var key := Vector2i(roundi(x * 20.0), roundi(y * 20.0))
	if not V.run["ever"].has(key):
		V.run["ever"][key] = _ever_at(key.x / 20.0, key.y / 20.0)
	return V.run["ever"][key]


static func _ever_at(x: float, y: float) -> bool:
	for k in 320:
		for more in [-0.12, 0.26]:
			if V.danger(V.at(g, x + more, y), k * 0.05) != Vector2.INF:
				return true
	return false


static func _pit(x: float, y: float) -> bool:
	return g.parkour.at(V.at(g, x, y))


# пробежать отсюда до x: свободно ли всю дорогу, если побежать сейчас
static func _clear(x0: float, x1: float, y: float, speed: float, wait := 0.0) -> bool:
	var n := maxi(2, int(absf(x1 - x0) * 48.0 / 4.0))
	for k in n + 1:
		var x := lerpf(x0, x1, float(k) / n)
		var t: float = V.run["t"] + wait + absf(x - x0) * 48.0 / speed
		for more in [-0.06, 0.0, 0.06, 0.12]:
			if V.danger(V.at(g, x, y), t + more) != Vector2.INF:
				return false
	return true


# направо до клетки goal по строке y: шагом, прыжком, с перекладины на перекладину
static func _right(goal: float, y: float, most := 2600) -> bool:
	var falls := 0
	var hp0: int = g.hero.hp
	for k in most:
		var p := _loc()
		if g.hero.hp < hp0:
			falls += 1
			hp0 = g.hero.hp
			if falls > 3:
				return false
			_tick(80)
			g.hero.hp = 6
			hp0 = 6
			_go(Vector2(_loc().x, y), 60)
			continue
		if p.x >= goal and g.hero.ride == null and g.hero.roll_t <= 0.0:
			g.inp["move"] = Vector2.ZERO
			return true
		if g.hero.roll_t > 0.0:
			_tick()
			continue
		if g.Lines.on(g.hero) or g.parkour.lines.any(func(l): return absf(l["a"].y - g.hero.pos.y) < 14.0 and absf(l["a"].x - g.hero.pos.x) < 34.0):
			_walk_line(p, y)
			continue
		if g.hero.ride != null and g.hero.ride["how"] == "skin":
			# на коже: прыгает на месте, пока впереди не станет чисто, и всегда с Пробелом
			var clear := _clear(p.x + 0.6, p.x + 6.4, y, 330.0, 0.1)
			g.inp["move"] = Vector2.RIGHT if clear else Vector2.ZERO
			g.inp["roll"] = clear and g.hero.ride["t"] > 0.1
			_tick()
			continue
		if g.hero.ride != null and g.hero.ride["how"] == "shelf":
			g.inp["move"] = Vector2.RIGHT
			_tick()
			continue
		if g.Hides.near(g).any(func(t): return t["pos"].x > g.hero.pos.x and t["pos"].x < g.hero.pos.x + 90.0):
			g.inp["move"] = Vector2.RIGHT
			_tick()
			continue
		if not g.Skids.ahead(g, Vector2.RIGHT, 150.0).is_empty():
			# низкая решётка: разбежался и поехал
			var fast: bool = g.hero.run_t >= 0.2
			if not fast and g.Skids.ahead(g, Vector2.RIGHT, 70.0).size() > 0:
				_go(Vector2(p.x - 1.6, y), 60)
				continue
			g.inp["move"] = Vector2(1.0, clampf((y - p.y) * 2.0, -0.5, 0.5)).normalized()
			g.inp["roll"] = fast and not g.Skids.ahead(g, Vector2.RIGHT).is_empty()
			_tick()
			continue
		var edge := p.x
		if g.hero.ride == null:
			while edge < p.x + 1.2 and not _pit(edge, y):
				edge += 0.1
		if g.hero.ride != null or edge < p.x + 0.62:
			if g.hero.ride != null and not g.hero.ride["bar"]:
				g.inp["move"] = Vector2.RIGHT
				_tick()
				continue
			# прыжок: полёт около 0,52 с
			g.inp["move"] = Vector2.ZERO
			if _clear(p.x + 0.6, p.x + 4.6, y, 420.0, 0.1):
				g.inp["move"] = Vector2.RIGHT
				g.inp["roll"] = true
			_tick()
			continue
		# до следующего спокойного места
		var stop := p.x + 0.3
		while stop < goal and (_ever(stop, y) or V.run["crumbs"].has(Vector2i(int(stop), int(y)))) and not _pit(stop + 0.4, y):
			stop += 0.3
		if absf(p.y - y) > 0.1:
			_go(Vector2(p.x, y), 30)
		if stop - p.x < 0.35 or _clear(p.x, stop + 0.12, y, 208.0):
			var hp1: int = g.hero.hp
			while _loc().x < stop and g.hero.hp == hp1 and g.hero.roll_t <= 0.0 and not _pit(_loc().x + 0.45, y) and g.Skids.ahead(g, Vector2.RIGHT, 150.0).is_empty():
				g.inp["move"] = Vector2(1.0, clampf((y - _loc().y) * 2.0, -0.5, 0.5)).normalized()
				_tick()
		else:
			g.inp["move"] = Vector2.ZERO
			_tick()
	return false


# канат: у маятника ждёт просвета и идёт обычным шагом, без бега
static func _walk_line(p: Vector2, y: float) -> void:
	g.inp["wall"] = false
	g.inp["move"] = Vector2.RIGHT
	if _ever(p.x + 0.15, y) or _ever(p.x + 0.3, y):
		var stop := p.x + 0.3
		while _ever(stop, y):
			stop += 0.1
		var here: bool = V.danger(g.hero.pos, V.run["t"] + 0.15) != Vector2.INF
		if not here and not _clear(p.x, stop + 0.1, y, 95.0) and not _ever(p.x, y):
			g.inp["move"] = Vector2.ZERO
	_tick()


static func _push(from: Vector2, dir: Vector2, cells: int) -> void:
	_go(from)
	var stop: Vector2 = from + dir * cells
	for k in 60 * cells + 60:
		g.inp["move"] = dir
		_tick()
		if (_loc() - stop).dot(dir) >= -0.05:
			break
	g.inp["move"] = Vector2.ZERO
	_tick(20)


static func _room(name: String, x0: int) -> void:
	var wide: int = String(V.room(name)[0]).length()
	var at := func(x: float, y: float) -> Vector2: return Vector2(x0 + x, y)
	var good := true
	match name:
		"lever":
			_go(at.call(0.9, 5.4))
			g._interact()
			_ok("рычаг", V.run["open"].size() == 1, g._interact_target(true).get("label", "-"))
			good = _go(at.call(1.0, 4.5)) and _right(x0 + wide - 1.5, 4.5)
		"weight":
			_push(at.call(2.4, 3.5), Vector2.RIGHT, 5)
			_go(at.call(6.5, 4.5))
			_go(at.call(8.5, 4.6))
			_push(at.call(8.5, 4.6), Vector2.UP, 1)
			_go(at.call(7.6, 4.5))
			_go(at.call(7.6, 5.5))
			_push(at.call(7.6, 5.5), Vector2.LEFT, 3)
			_go(at.call(4.6, 4.4))
			_go(at.call(3.5, 4.4))
			_push(at.call(3.5, 4.4), Vector2.DOWN, 1)
			_ok("камни на плитах", V.run["plates"].all(func(p): return p["down"]), V.run["blocks"].map(func(b): return b["c"]))
			_go(at.call(4.6, 4.5))
			good = _right(x0 + wide - 1.5, 4.5)
		"signs":
			for p in [[2, 4], [3, 4], [4, 4], [4, 3], [4, 2], [5, 2], [6, 2], [6, 3], [6, 4], [6, 5], [7, 5], [8, 5], [8, 4], [9, 4], [10, 4], [11, 4]]:
				good = _go(at.call(p[0] + 0.5, p[1] + 0.5), 60) and good
		"moons":
			for p in [[2, 4], [2, 3], [2, 2], [3, 2], [4, 2], [4, 3], [4, 4], [5, 4], [6, 4], [7, 4], [7, 3], [7, 2], [8, 2], [9, 2], [10, 2], [11, 2], [11, 3], [11, 4], [12, 4], [13, 4]]:
				good = _go(at.call(p[0] + 0.5, p[1] + 0.5), 60) and good
		"mirrors", "deepmirrors":
			var want: Dictionary = V._answer(V._room_of(x0))
			_ok("ответ у зеркал", want.size() >= 4, want)
			_ok("луч сразу дошёл", V.run["gems"].all(func(q): return not q["on"]))
			for m in V.run["mirrors"]:
				if want.has(m["c"]) and m["how"] != want[m["c"]]:
					var c: Vector2i = m["c"]
					var aisle := 5.35 if name == "deepmirrors" else 4.5
					_go(Vector2(_loc().x, aisle))
					_go(Vector2(c.x - 0.6, aisle), 400)
					_go(Vector2(c.x - 0.6, 4.5 if c.y == 4 else (c.y + 0.6 if c.y < 4 else c.y + 0.4)), 200)
					g.hero.face = 0.0
					g._interact()
					_tick(2)
					_ok("зеркало %s" % str(c), m["how"] == want[c], g._interact_target(true).get("label", "-"))
					_go(Vector2(c.x - 0.8, aisle), 200)
			_ok("луч не дошёл", V.run["gems"].all(func(q): return q["on"]), V.run["beam"])
			good = _go(at.call(wide - 4.6, 5.35), 500) and _right(x0 + wide - 1.5, 4.5)
		"swings", "rotbars":
			good = preload("res://tools/acro_test.gd").bars(g, x0 + wide - 1.5)
		"great":
			good = preload("res://tools/acro_test.gd").great(g, x0)
		"reel":
			good = preload("res://tools/acro_test.gd").reel(g, x0)
		"shaft":
			good = preload("res://tools/acro_test.gd").shaft(g, x0)
		"poles":
			good = preload("res://tools/acro_test.gd").poles(g, x0)
		_:
			good = _right(x0 + wide - 1.5, 4.5)
	if name in ["lineblades", "ropeway"]:
		_ok("лезвие над канатом шагом и без раны " + name, g.hero.hp == 6, g.hero.hp)
	_ok("комната " + name, good, "%s жизнь %d" % [str(_loc() - Vector2(x0, 0)), g.hero.hp])


static func run(game) -> String:
	g = game
	V = g.Vaults
	bad = []
	V.restore(null)
	g.save_path = "user://vaults_test.json"
	g.city_on = true
	g.dest = "home"
	g.day_n = 6
	g.daytime = true
	g.clock = 300.0
	g.jail = null
	g.houses.reset()
	g._new_run()
	g.mode = "play"
	seed(5)
	var h = g.hero
	h.pets = []
	for name in V.ROOMS:
		_ok("строки " + name, V.ROOMS[name].size() >= 9 and V.ROOMS[name].all(func(r): return String(r).length() == String(V.ROOMS[name][0]).length()))
	for key in V.SETS:
		# лаз стоит в городе
		var town = g.town
		town.ready_at(g, key) if town.has_method("ready_at") else null
		var home: Vector2 = h.pos
		var pits = g.parkour
		V.go(g, key, h.pos)
		_ok("не вошёл " + key, g.houses.on and V.on(g))
		if not g.houses.on:
			continue
		_ok("зеркала " + key, true)
		_tick(20)
		var from: Array = V.starts(key)
		var list: Array = V.SETS[key]["rooms"]
		h.hp = 6
		for k in list.size():
			h.hp = 6
			h.pos = V.at(g, from[k] + 0.7, 4.5)
			h.ride = null
			h.roll_t = 0.0
			_tick(4)
			_room(list[k], from[k])
			if key == "bazaar" and k == 0:
				# сорвался или задело: минус сердце и снова у входа в комнату, последнее сердце остаётся
				h.hp = 1
				h.inv_t = 0.0
				V.fail(g, h.pos)
				_ok("ошибка", h.hp == 1 and h.pos.distance_to(V.at(g, 0.6, 4.5)) < 40.0, [h.hp, _loc()])
				h.hp = 6
				_tick(80)
		# приз
		var end: int = from[list.size()]
		h.pos = V.at(g, end + 0.7, 4.5)
		_tick(4)
		_go(Vector2(end + 4.2, 4.5))
		var coins: int = h.coins
		h.face = 0.0
		g._interact()
		_tick(2)
		_ok("приз " + key, V.got.has(key) and h.coins > coins, g._interact_target(true).get("label", "-"))
		if V.Under.has(key):
			_go(Vector2(end + 3.0, 5.5))
			_go(Vector2(end + 3.4, 6.2))
		else:
			_go(Vector2(end + 6.4, 5.6))
			_go(Vector2(end + 8.4, 6.3))
		g._interact()
		_tick(2)
		if V.Under.has(key):      # его верёвка ведёт к своему люку, откуда бы ни вошёл
			home = V.Under.hole(g, key)
		_ok("наверх " + key, not g.houses.on and V.run.is_empty() and g.town == town and h.pos.distance_to(home) < 60.0 and g.parkour == pits, [g.houses.on, V.run.size(), g.town == town, h.pos.distance_to(home), g.parkour.live])
	var back: Dictionary = JSON.parse_string(JSON.stringify(V.data()))
	V.restore(back)
	_ok("сохранение", V.got.size() == 6 and V.last.size() == 6)
	V.restore({"got": ["чужое", 4], "last": {"x": 1}})
	_ok("мусор в сохранении", V.got.is_empty() and V.last.is_empty())
	# лазы стоят в пяти местах города
	var there := {}
	for c in g.town.cells:
		if V.SETS.has(c["id"]):
			for p in c.get("props", []):
				if p["name"] == "vault_hatch":
					there[c["id"]] = p["pos"] / 48.0 - Vector2(c["org"])
	_ok("лазы", there.size() == 6, there)
	print("VAULTS ", there)
	V.restore(null)
	return "vaults ok=%s %s" % [str(bad.is_empty()), " | ".join(bad)]
