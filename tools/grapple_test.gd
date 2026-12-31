extends RefCounted
# Крюк с верёвкой: --scn --district=city --only=grapple_test
# Нажатия настоящие: держит и отпускает, щёлкает, жмёт E, промахивается, уходит от смотки, срывается, лезет на крышу.
const City := preload("res://tools/city_test.gd")
const TS := 48.0
const DT := 1.0 / 60.0
# кольцо и две стороны
const SIDES := [[Vector2(35.5, 14.7), Vector2(35.5, 9.3)], [Vector2(39.3, 6.2), Vector2(44.7, 6.2)]]
static var g
static var S
static var K


static func _ok(n: String, yes: bool, more = "") -> void:
	City._say(n, yes, str(more))


static func _tick(n := 1, rmb := false) -> void:
	for i in n:
		g.time += DT
		g.inp["wall"] = rmb
		g._update_play(DT)
		for k in ["roll", "throw", "interact"]:
			g.inp[k] = false


static func _u() -> Vector2:
	return (g.hero.pos / TS - Vector2(g.houses.plan.vault_at)).snapped(Vector2(0.01, 0.01))


static func _put(v: Vector2) -> void:
	g.hero.pos = S.at(g, v.x, v.y)
	g.hero.ride = null
	g.hero.kb = Vector2.ZERO
	g.inp["move"] = Vector2.ZERO
	S.S["last"] = g.hero.pos
	S.S["safe"] = g.hero.pos
	S.S["vel"] = Vector2.ZERO
	_tick(3)


static func _step() -> String:
	return String(g.hero.ride["step"]) if K.on(g.hero) else "-"


static func _why() -> String:
	return str([g.live, g.mode, K.own(g), K.hands(g), K.rings(g).size(), g.inp["aim"], K.pick(g).is_empty()])


static func _ring(k: int) -> Dictionary:
	var to: Vector2 = S.at(g, S.RINGS[k][0].x, S.RINGS[k][0].y)
	for p in K.rings(g):
		if p["pos"].distance_to(to) < 8.0:
			return p
	return {}


static func _aim(k: int) -> void:
	g.inp["aim"] = K.scr(K.tip(_ring(k)))


# бросить и вести до конца. hold — сколько держать после захвата, -1 щёлкнуть, "gold" — отпустить на золотом
static func _throw(k: int, how: String, move := Vector2.ZERO, most := 9.0) -> Dictionary:
	_aim(k)
	g.inp["throw"] = true
	var out := {"steps": [], "t": 0.0, "low": 999.0, "high": -999.0, "swings": 0, "fast": 0.0, "grab": -1.0}
	var side := 0.0
	for i in int(most * 60.0):
		var rmb := true
		if how == "tap":
			rmb = i < 3
		elif how == "gold" and _step() == "swing" and g.hero.ride.has("mark"):
			rmb = not (g.hero.ride["good"] and g.hero.ride["mark"]["ok"] == "firm" and g.hero.ride["t"] > 0.4 and (g.hero.ride["mark"]["at"] - g.hero.ride["ring"]["pos"]).dot(g.hero.ride["dir"]) > 0.0)
		elif how.begins_with("hold") and _step() == "swing":
			rmb = g.hero.ride["t"] < float(how.substr(4))
		if _step() in ["fly", "land", "fall", "lip"]:
			rmb = false
		g.inp["move"] = move if _step() == "swing" else Vector2.ZERO
		_tick(1, rmb)
		var s := _step()
		if out["steps"].is_empty() or out["steps"][-1] != s:
			out["steps"].append(s)
		out["t"] += DT
		if s == "swing":
			if out["grab"] < 0.0: out["grab"] = out["t"]
			var r: Dictionary = g.hero.ride
			out["low"] = minf(out["low"], r["p"].z)
			out["high"] = maxf(out["high"], r["p"].z)
			out["fast"] = maxf(out["fast"], r["v"].length())
			var a: float = signf(K.angle(r))
			if a != side:
				out["swings"] += 1
				side = a
		if s == "-" and i > 5:
			break
	g.inp["move"] = Vector2.ZERO
	_tick(30)
	return out


static func run(game) -> String:
	g = game
	_all()
	return "grapple ok=%s %s" % [City.bad.is_empty(), " | ".join(City.bad)]


static func _all() -> void:
	City.bad = []
	City.g = g
	S = g.Siab
	K = g.Grapple
	S.restore(null)
	City._fresh("craft")
	g.Road.whole = true
	g.tutor.finish(g)
	S.go(g, "craft", g.hero.pos)
	_tick(3)
	_ok("в ущелье", S.on(g))
	S.hook = false
	_put(SIDES[0][0])
	_aim(0)
	g.inp["throw"] = true
	_tick(4, true)
	_ok("без крюка кнопка молчит", not K.on(g.hero))
	S.hook = true
	print("ЧТО ", _why())
	for k in 2:
		for s in 2:
			for how in ["tap", "gold", "hold0.05", "hold0.3", "hold0.8", "hold3.1", "hold5.7"]:
				_put(SIDES[k][s])
				var out := _throw(k, how)
				var there: bool = _u().distance_to(SIDES[k][1 - s]) < 1.6
				var back: bool = _u().distance_to(SIDES[k][s]) < 1.6
				print("ПОЛЁТ ", k, s, " ", how, " ", out, " ", _u())
				_ok("жив и на твёрдом %d%d %s" % [k, s, how], g.hero.ride == null and not g.parkour.at(g.hero.pos) and (there or back), [_u(), out])
				if how in ["tap", "gold"]:
					_ok("на том берегу %d%d %s" % [k, s, how], there, [_u(), out])
	# с краёв тоже
	for v in [Vector2(39.3, 5.0), Vector2(39.3, 7.3), Vector2(38.6, 6.2)]:
		_put(v)
		var out := _throw(1, "tap")
		_ok("сбоку " + str(v), _u().x > 43.5, [_u(), out["steps"]])
	# далеко: падает и сматывается
	_put(Vector2(35.6, 6.2))
	var out := _throw(1, "tap", Vector2.ZERO, 3.0)
	_ok("не достал: смотал", out["steps"] == ["spin", "cast", "wind", "-"], out)
	_put(Vector2(35.6, 6.2))
	_aim(1)
	g.inp["throw"] = true
	for i in 200:
		_tick(1, i < 3)
		if _step() == "wind": break
	g.inp["move"] = Vector2.LEFT
	_tick(2)
	_ok("шаг прерывает смотку", g.hero.ride == null and not K.loose.is_empty())
	_tick(70)
	g.inp["move"] = Vector2.ZERO
	_ok("крюк догнал", K.loose.is_empty())
	# сквозь скалу нельзя
	_put(Vector2(41.0, 9.5) if not g._blocked(S.at(g, 41.0, 9.5), 12.0) else Vector2(38.6, 4.4))
	# Пробел отпускает
	_put(SIDES[1][0])
	_aim(1)
	g.inp["throw"] = true
	for i in 200:
		_tick(1, true)
		if _step() == "swing" and g.hero.ride["good"] and g.hero.ride["t"] > 0.35: break
	g.inp["roll"] = true
	_tick(1, true)
	_ok("Пробел отпускает", _step() == "fly", _step())
	_tick(90, true)
	_ok("после Пробела на ногах", g.hero.ride == null and not g.parkour.at(g.hero.pos), _u())
	# в раскрутке его видно
	_put(SIDES[1][0])
	g.inp["throw"] = true
	_tick(5, true)
	_ok("с крюком в руке не спрятан", K.on(g.hero) and not g._hero_hidden())
	S.leave(g)
	_roofs()


static func _roofs() -> void:
	City._fresh("craft")
	g.Road.whole = true
	g.tutor.finish(g)
	S.hook = true
	var R = g.Rooftops
	R.restore(null)
	for i in R.LIST.size():
		var o: Array = R.LIST[i]
		var tag := "%s %d" % [o[0], i]
		_ok("не у святого места " + tag, not o[0] in ["shahizinda", "gur", "bibi", "oldgrave", "school", "registan", "palace"])
		var flat := true
		for x in range(o[1], o[2] + 1):
			for k in 2:
				flat = flat and g.lvl.is_floor(x, o[3] + k)
			for k in range(1, 4):
				flat = flat and not g.lvl.is_floor(x, o[3] - k)
		_ok("под крышей гладкая стена " + tag, flat)
		g.hero.pos = R.foot(i, R.ring_x(i))
		g.hero.ride = null
		_tick(2)
		_ok("не в чужом дворе " + tag, not g._trespass())
		var p: Dictionary = {}
		for q in g.town.props_all:
			if q.has("grip") and q["grip"].get("roof", -1) == i:
				p = q
		_ok("кольцо стоит " + tag, not p.is_empty())
		if p.is_empty():
			continue
		var from: Vector2 = g.Ropes._open(g, R.foot(i, R.ring_x(i)) + Vector2(-50, 84))
		for how in ["щёлк", "E", "сорвался"]:
			g.hero.ride = null
			g.hero.roll_t = 0.0
			g.hero.pos = from
			g.inp["move"] = Vector2.ZERO
			g.enemies.clear()
			_tick(14)
			g.inp["aim"] = K.scr(K.tip(p))
			if how == "E":
				K.start(g, p, false)
			else:
				g.inp["throw"] = true
			g.enemies.clear()
			var saw := []
			for k in 60 * 6:
				_tick(1, how == "сорвался" and not (_step() == "up" and g.hero.ride["z"] > 40.0) or k < 3 and how != "E")
				if saw.is_empty() or saw[-1] != _step(): saw.append(_step())
				if R.on(g.hero) or g.hero.ride == null and k > 5: break
			if how == "сорвался":
				_tick(60)
				_ok("отпустил верёвку: на земле " + tag, g.hero.ride == null and not g._blocked(g.hero.pos, 12.0), [saw, g.hero.pos / TS, g.hero.ride, g.hero.dodge, g.hero.roll_t])
			else:
				_ok("залез (%s) %s" % [how, tag], R.on(g.hero), [saw, from / TS, _why()])
		g.hero.ride = null
		R.step_on(g, i, R.ring_x(i))
		_tick(12)
		_ok("наверху не видят " + tag, g._hero_hidden())
		# сундук один раз большой, потом пусто
		if R.chest(i):
			g.hero.ride["x"] = R.far_x(i, 30.0)
			_ok("сундук под рукой " + tag, R.what(g) == "chest")
			var had: int = g.hero.coins
			g.inp["interact"] = true
			_tick(1)
			var once: int = g.hero.coins - had
			g.inp["interact"] = true
			_tick(1)
			_ok("сундук один раз " + tag, once == int(o[5]) and g.hero.coins - had == once, [once, g.hero.coins - had])
			if not R.on(g.hero): R.step_on(g, i, R.ring_x(i))
			var day: int = g.day_n
			g.day_n += R.BACK
			g.hero.ride["x"] = R.far_x(i, 30.0)
			g.hero.ride["t"] = 1.0
			had = g.hero.coins
			g.inp["interact"] = true
			_tick(1)
			_ok("потом мелочь " + tag, g.hero.coins - had == 9, g.hero.coins - had)
			g.day_n = day
		if not R.on(g.hero): R.step_on(g, i, R.ring_x(i))
		_tick(12)
		g.hero.ride["x"] = R.far_x(i, R.HATCH)
		g.inp["interact"] = true
		_tick(1)
		_ok("полез в лаз " + tag, g.hero.ride.has("hatch"))
		for k in 150:      # пока лезет, никакие кнопки не сбивают
			g.inp["roll"] = k % 7 == 0
			g.inp["interact"] = k % 5 == 0
			g.inp["move"] = Vector2(1, 0) if k % 20 < 10 else Vector2(-1, 1)
			_tick(1)
			if not R.on(g.hero) or not g.hero.ride.has("hatch"): break
		g.inp["move"] = Vector2.ZERO
		_ok("лаз ведёт на пару " + tag, R.on(g.hero) and g.hero.ride["i"] == R.pair(i) and R.LIST[R.pair(i)][0] == o[0])
		# прыжок вниз с любого места: на мостовую, не в стену
		var e: Vector2 = R.ends(i)
		for k in 6:
			g.hero.ride = null
			R.step_on(g, i, lerpf(e.x, e.y, k / 5.0))
			_tick(12)
			g.inp["roll"] = true
			_tick(80)
			var c: Dictionary = g.town.cells[g.town.cell_at(g.hero.pos)]
			_ok("спрыгнул %d %s" % [k, tag], g.hero.ride == null and not g._blocked(g.hero.pos, 12.0) and c["id"] == o[0], [g.hero.pos / TS, c["id"]])
	R.restore({"0": 5, "99": 3, "x": 1})
	_ok("битое сохранение", R.got == {"0": 5}, R.got)
	# щит: сдёрнул один раз, второй раз сразу нельзя
	g.hero.ride = null
	g.enemies.clear()
	g.hero.pos = g.town.cell_off("registan") * TS + Vector2(32, 24) * TS
	_tick(2)
	var e = g._enemy("shield", (g.hero.pos.x + 170.0) / TS - g.build_off.x, g.hero.pos.y / TS - g.build_off.y, [g.hero.pos / TS], PI)
	if not e in g.enemies: g.enemies.append(e)
	g.inp["aim"] = e.pos + Vector2(0, -30)
	g.inp["throw"] = true
	var tore := false
	for k in 90:
		g.inp["aim"] = e.pos + Vector2(0, -30)
		_tick(1, k < 4)
		tore = tore or e.brk_t > 0.0
	_ok("крюк сдёрнул щит", tore)
	e.brk_t = 0.0
	g.hero.ride = null
	_ok("второй раз подряд нельзя", K.bearer(g) == null)
