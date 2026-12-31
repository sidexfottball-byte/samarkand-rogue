extends RefCounted
# Убил торговца: --scn --district=city --only=mourn_test
const City := preload("res://tools/city_test.gd")
const KARIM := "Оружейник Карим"
static var g
static var M


static func _ok(n: String, yes: bool, more = "") -> void:
	City._say(n, yes, str(more))


static func run(game) -> String:
	g = game
	City.g = g
	City.bad = []
	M = g.Mourn
	M.restore(null)
	g.Road.whole = true
	g.day_n = 40
	_open()
	g.tutor.finish(g)
	_quiet()
	_kin()
	_seen()
	_mask()
	_fear()
	_saves()
	_talks()
	M.restore(null)
	return "mourn ok=%s bad=%s" % [City.bad.is_empty(), " | ".join(City.bad)]


static func _open(t := 200.0) -> void:
	g.clock = t
	g.wanted = false
	City._fresh("bazaar")
	g.god = true
	g.hero.coins = 1000


# лавка того, кто первым тут торговал
static func _shop(id := KARIM) -> Dictionary:
	for p in g.town.cell_of("bazaar")["props"]:
		var d: Dictionary = p.get("def", {})
		if d.get("first", d.get("name", "")) == id:
			return p
	return {}


# убить кулаками и клинком по-настоящему: ударами
static func _kill(p: Dictionary, lone := true) -> void:
	var m = p["m"]
	if lone:
		for e in g.town.people_all:
			if e != m and e.pos.distance_to(m.pos) < 1400.0:
				e.gone = true
		g.enemies = g.enemies.filter(func(e): return not e.gone)
	g.hero.pos = m.pos + Vector2(-40, 0)
	g.hero.face = 0.0
	g.hero.crowd = false      # затерялся в толпе прошлым кадром: толпу убрали, и он снова на виду
	g.hero.cover_t = 0.0
	g.hero.hide = null
	for k in 3:
		g._hurt_civ(m, 1, Vector2.RIGHT, 0.2)
	_ok("dead", m.dead)


static func _quiet() -> void:
	var p := _shop()
	_ok("karim", not p.is_empty() and p["m"].nm == KARIM and not p.has("shut"))
	var base: int = g._good_price(p, 0)
	_kill(p)
	_ok("marked", M.st.has(KARIM) and not M.st[KARIM]["seen"] and M.eyes.is_empty(), [M.st, M.eyes])
	# товар остался: забирает сам
	g.hero.pos = p["pos"] + Vector2(0, 46)
	g.hero.face = -PI / 2
	_ok("free", g._interact_target(true).get("type", "") == "freestall", g._interact_target(true))
	var had: int = p["goods"].size()
	g.inp["interact"] = true
	City._tick(1)
	City._tick(260)
	_ok("took", p["goods"].size() == had - 1, p["goods"])
	# вышел снова в тот же день: уже чёрная ткань
	for day in 3:
		g.day_n = 40 + day
		_open()
		p = _shop()
		_ok("shut%d" % day, p.get("shut", -1) == 0 and p["kind"] == "use" and p["m"] == null and p["goods"].is_empty(), p.get("shut"))
		_ok("nobody%d" % day, g.town.people_all.all(func(e): return e.nm != KARIM))
	g.hero.pos = p["pos"] + Vector2(0, 46)
	g.hero.face = -PI / 2
	_ok("ask", g._interact_target(true).get("type", "") == "use", g._interact_target(true))
	g.inp["interact"] = true
	City._tick(1)
	_ok("left", M.days_left(g, KARIM) == 1)
	g.day_n = 43
	_open()
	p = _shop()
	_ok("kin", not p.has("shut") and p["m"] != null and p["m"].nm == M.kin_name(KARIM, 1) and p["m"].nm != KARIM and p["m"].style != "merchant", p.get("m"))
	_ok("dearer", absf(float(g._good_price(p, 0)) / base - 1.25) < 0.06, [base, g._good_price(p, 0)])


static func _kin() -> void:
	var p := _shop()
	g._open_trade(p)
	_ok("sells", g.hero.trade != null and g.Talk.on == null)
	g.hero.trade = null
	_ok("names", range(1, 9).map(func(n): return M.kin_name(KARIM, n)).reduce(func(a, x): return a + int(x != KARIM), 0) == 8)
	for a in range(1, 6):
		_ok("next%d" % a, M.kin_name(KARIM, a) != M.kin_name(KARIM, a + 1))
	var all := []
	for d in g.STALL_TRADERS + g.SHZ_TRADERS:
		all.append(M.kin_name(d["name"], 1))
	_ok("own_name", all.all(func(x): return x.length() > 5 and not "опа" in x), all)


# видели и ушли живыми: родня не торгует, пока не заплатишь
static func _seen() -> void:
	var p := _shop()
	var m = p["m"]
	var eye = g._civ("citizen", "citizen", m.pos + Vector2(-150, 0))
	eye.face = 0.0
	g.town.people_all.append(eye)
	for e in g.enemies:
		if e != m and e != eye and e.pos.distance_to(m.pos) < 1400.0:
			e.gone = true
	g.enemies = g.enemies.filter(func(e): return not e.gone)
	_kill(p, false)
	_ok("eyes", M.eyes.has(KARIM), M.eyes)
	_ok("closing_save", M.data()["st"][KARIM]["seen"])
	City._tick(660)
	_ok("known", M.st[KARIM]["seen"] and M.eyes.is_empty(), M.st)
	g.day_n = 47
	_open()
	p = _shop()
	_ok("second", p["m"].nm == M.kin_name(KARIM, 2), p["m"].nm)
	g.hero.pos = p["pos"] + Vector2(0, 46)
	g.hero.face = -PI / 2
	g.inp["steal2"] = true
	City._tick(1)
	g.inp["steal2"] = false
	_ok("refuses", g.hero.trade == null and g.Talk.on != null and "брата" in g.Talk.on["line"], g.Talk.on)
	var had: int = g.hero.coins
	g.hero.coins = 5
	g.Talk.choose(g, 0)
	_ok("poor", M.cross(p) and g.hero.coins == 5)
	g.hero.coins = had
	g.Talk.choose(g, 0)
	_ok("paid", not M.cross(p) and g.hero.coins == had - 180, g.hero.coins)
	g.Talk.close()
	g._open_trade(p)
	_ok("trades", g.hero.trade != null)
	g.hero.trade = null


# свидетеля догнали или лицо было закрыто
static func _mask() -> void:
	var p := _shop("Ткач Шерзод")
	var eye = g._civ("citizen", "citizen", p["m"].pos + Vector2(-150, 0))
	eye.face = 0.0
	for e in g.enemies:
		if e != p["m"] and e != eye and e.pos.distance_to(p["m"].pos) < 1400.0:
			e.gone = true
	g.enemies = g.enemies.filter(func(e): return not e.gone)
	_kill(p, false)
	_ok("saw", M.eyes.size() == 1, [M.eyes.size(), eye.pos - p["m"].pos, eye.face, eye.state, eye.dead, eye.stun, g._los(eye.pos, g.hero.pos), g.hero.pos - p["m"].pos, g._hero_hidden(), g._sight(eye), g.Mask.on, g.clock])
	g._kill_enemy(eye, true)
	City._tick(3)
	_ok("silent", M.eyes.is_empty() and not M.st["Ткач Шерзод"]["seen"])
	g.Mask.on = true
	p = _shop("Дильноза-опа")
	eye = g._civ("citizen", "citizen", p["m"].pos + Vector2(-150, 0))
	eye.face = 0.0
	_kill(p, false)
	_ok("masked", M.eyes.is_empty() and not M.st["Дильноза-опа"]["seen"])
	g.Mask.on = false


# трое за неделю
static func _fear() -> void:
	_ok("fear", M.fear(g), M.log)
	_ok("early_day", not M.late(g))
	var guards := func(): return g.town.cell_of("bazaar")["people"].filter(func(e): return e.type == "guard").size()
	g.day_n = 48
	_open()
	var many: int = guards.call()
	var open_n: int = g.town.props_all.filter(func(p): return p["kind"] == "trade").size()
	_ok("open", open_n > 10, open_n)
	g.hero.pos = _shop("Кузнец Рустам")["pos"] + Vector2(0, 60)
	City._tick(2)
	g.clock = 541.0
	City._tick(3)
	_ok("closed", g.props.filter(func(p): return p["kind"] == "trade" and p["m"] != null).is_empty() and _shop("Кузнец Рустам").get("shut", -1) == 1, _shop("Кузнец Рустам").get("shut"))
	_ok("gone_home", g.enemies.filter(func(e): return e.type == "merchant" and not e.dead and not e.gone).is_empty())
	_open(560.0)
	_ok("late", g.town.props_all.filter(func(p): return p["kind"] == "trade").is_empty())
	g.day_n = 62
	_open()
	_ok("calm", not M.fear(g) and guards.call() == many - 3, [many, guards.call()])
	_ok("all_back", g.town.props_all.filter(func(p): return p["kind"] == "trade").size() >= open_n)


static func _saves() -> void:
	var was: Dictionary = M.data()
	var text := JSON.stringify(was)
	M.restore(JSON.parse_string(text))
	_ok("save", JSON.stringify(M.data()) == text, M.data())
	for junk in [null, 5, "x", [], {"st": 3, "log": "a"}, {"st": {"А": 1, "Б": {"day": "x", "n": -4}}, "log": [null, "b", 3.0]}]:
		M.restore(junk)
		M.fear(g)
		_open()
	M.restore(JSON.parse_string(text))


# задания важных людей не держатся на прилавках: все на месте, хоть убей всех торговцев
static func _talks() -> void:
	g.day_n = 70
	for d in g.STALL_TRADERS + g.SHZ_TRADERS:
		M.st[d["name"]] = {"day": 70, "n": 1, "seen": true, "paid": false}
	_open()
	var Kin = g.Goals.Kin
	for id in Kin.LIST:
		_ok("kin_" + id, g.town.people_all.any(func(e): return e.nm == Kin.LIST[id]["name"]))
	City._tick(120)
	g.clock = g.NIGHT_START
	_open(g.NIGHT_START)
	City._tick(120)
	for d in g.STALL_TRADERS:
		var p := _shop(d["name"])
		_ok("night_" + d["name"], p.is_empty() or p.get("shut", 0) == 0)
