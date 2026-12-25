extends RefCounted
# Канаты над провалом, поворот вора и указатели на карте: --scn --district=city --only=lines_test
const City := preload("res://tools/city_test.gd")
const TS := 48.0
static var g


static func _ok(n: String, yes: bool, more = "") -> void:
	City._say(n, yes, more)


static func _tick(n := 1) -> void:
	for k in n:
		g.time += 1.0 / 60.0
		g._update_play(1.0 / 60.0)
		for q in ["roll", "throw", "interact", "left_click"]:
			g.inp[q] = false


static func run(game) -> String:
	g = game
	City.g = g
	City.bad = []
	City._fresh("gur")
	var h = g.hero
	_look()
	_map()
	_deep()
	g.live = false
	g.Way.restore(null)
	g.city_on = false
	g._new_run()
	return "lines ok=%s bad=%s" % [City.bad.is_empty(), str(City.bad)]


# спокойно — по кнопкам, в бою — на курсор
static func _look() -> void:
	var h = g.hero
	var L = g.Look
	g.live = true
	g.enemies = []
	h.look_t = 0.0
	h.atk_t = 0.0
	h.face = 0.0
	g.inp["attack"] = false
	g.inp["aim"] = h.pos + Vector2(-200, -34)
	L.tick(g, 0.016)
	_ok("calm_mouse", h.face == 0.0, h.face)
	L.step(g, Vector2.UP * 100, 0.016)
	_ok("calm_keys", absf(h.face + PI / 2.0) < 0.01, h.face)
	# отпустил кнопки не разом: наискосок остаётся
	L.step(g, Vector2(1, -1) * 100, 0.016)
	L.step(g, Vector2.UP * 100, 0.016)
	_ok("slant", absf(h.face + PI / 4.0) < 0.01, h.face)
	for k in 8:
		L.step(g, Vector2.UP * 100, 0.016)
	_ok("slant_ends", absf(h.face + PI / 2.0) < 0.01, h.face)
	var e = g._enemy("guard", 0, 0, [])
	e.pos = h.pos + Vector2(-150, 0)
	e.state = "chase"
	if not e in g.enemies:
		g.enemies.append(e)
	L.tick(g, 0.016)
	_ok("fight", absf(angle_difference(h.face, PI)) < 0.05, h.face)
	L.step(g, Vector2.RIGHT * 100, 0.016)
	_ok("backs_off", absf(angle_difference(h.face, PI)) < 0.05, h.face)
	e.dead = true
	for k in 70:
		L.tick(g, 0.016)
	L.step(g, Vector2.RIGHT * 100, 0.016)
	_ok("fight_over", absf(h.face) < 0.01, h.face)
	# мышь дрожит на границе двух сторон
	var edge := PI / 8.0
	var a: float = L.turned(edge - 0.05, edge + 0.05)
	_ok("no_jitter", a == edge - 0.05 and L.turned(edge - 0.05, edge + 0.3) == edge + 0.3)
	g.enemies = []
	g.live = false


static func _map() -> void:
	var W = g.Way
	W.restore(null)
	_ok("sights", W.sights().size() == 6)
	for s in W.sights():
		_ok("cell_" + s["key"], (W.off(s["cell"]) as Vector2) == g.town.cell_off(s["cell"]), [W.off(s["cell"]), g.town.cell_off(s["cell"])])
		_ok("exact_" + s["key"], W._exact(g, s).distance_to(s["at"]) < 200.0, W._exact(g, s) / TS)
		_ok("hit_" + s["key"], W.hit(W.at(s)).get("key", "") == s["key"])
	_ok("first", W.signs(g).is_empty())
	W.choose(g, W.sights()[2])
	_ok("pin", W.signs(g)[0][1] == W.pin["at"] and W.signs(g).size() == 1)
	var was: Vector2 = g.hero.pos
	g.hero.pos = W.pin["at"] + Vector2(0, 60)
	W.signs(g)
	_ok("reached", W.pin.is_empty())
	g.hero.pos = was
	W.arrived()
	_ok("known", W.signs(g).is_empty())
	W.restore(JSON.parse_string(JSON.stringify(W.data())))
	_ok("saved", W.been and W.used)


# канат в подземелье: встал, прошёл, вернулся бегом и сорвался
static func _deep() -> void:
	var h = g.hero
	var D = g.deep
	var sides := {}
	var tries := 0
	D.enter(g)
	while sides.size() < 3 and tries < 60:
		tries += 1
		D.floor_n = 4
		D._open(g)
		if g.parkour.lines.is_empty():
			continue
		var l: Dictionary = g.parkour.lines[0]
		var dir: Vector2 = l["a"].direction_to(l["b"])
		var id := str(dir.round())
		if sides.has(id):
			continue
		sides[id] = true
		g.enemies = []
		h.hp = 6
		h.inv_t = 0.0
		h.pos = l["a"] - dir * 60.0
		g.inp["wall"] = false
		g.inp["sneak"] = false
		g.inp["move"] = dir
		var rode := false
		for k in 400:
			_tick()
			rode = rode or g.Lines.on(h)
			if rode and not g.Lines.on(h):
				break
		g.inp["move"] = Vector2.ZERO
		_tick(5)
		_ok("cross " + id, rode and h.hp == 6 and not g.parkour.at(h.pos) and (h.pos - l["b"]).dot(dir) > 0.0 and not g._blocked(h.pos, 12.0), [rode, h.hp, h.pos / TS, l["b"] / TS])
		# назад, посередине стоит и раскачан: срывается и выходит у входа
		g.inp["move"] = -dir
		for k in 90:
			_tick()
		_ok("back " + id, g.Lines.on(h), h.pos / TS)
		if g.Lines.on(h):
			h.ride["w"] = 0.99
			g.inp["wall"] = true
			_tick(3)
			g.inp["move"] = Vector2.ZERO
			g.inp["wall"] = false
			_tick(70)
			_ok("slip " + id, h.hp == 5 and h.ride == null and not g.parkour.at(h.pos), [h.hp, h.pos / TS])
		# Пробел у самого края: прыжок на твёрдое
		_tick(90)
		h.pos = l["a"] - dir * 30.0
		h.roll_t = 0.0
		h.numb_t = 0.0
		g.inp["move"] = dir
		_tick(70)
		if g.Lines.on(h):
			g.inp["roll"] = true
			_tick(50)
		g.inp["move"] = Vector2.ZERO
		_tick(5)
		_ok("hop " + id, h.hp == 5 and h.ride == null and not g.parkour.at(h.pos), [h.hp, h.pos / TS, h.ride])
	_ok("ropes_in_deep", sides.size() >= 2, [sides.keys(), tries])
	D.leave(g)
	_ok("city_clean", g.parkour.lines.is_empty() and g.Way.been)