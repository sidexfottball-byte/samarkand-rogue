extends RefCounted
# Быстрый переход из логова, своё оружие на прилавок, земля и стройка за монеты, полёт сокола, навесы без дрожи:
# --scn --district=city --only=travel_test
static func run(g) -> String:
	var bad := []
	var ok := func(what: String, good: bool, got = "") -> void:
		if not good:
			bad.append("%s %s" % [what, got])
	var Y = g.Yard
	var E = Y.Estate
	var S = g.Shop
	var P = g.Peddle
	var C = g.pause.Coffer
	var T = g.Travel
	Y.fresh()
	g.save_path = "user://travel_test.json"
	g.city_on = true
	g.dest = "home"
	g.day_n = 5
	g.garden_day = 5
	g.daytime = true
	g.clock = 200.0
	g.jail = null
	g.pen = []
	g._new_run()
	g.mode = "play"
	g.enemies = []
	g.hero.pets = []

	# ---- сокол: вор идёт с остановками, птица не мельтешит
	var bird := {"kind": "falcon", "owner": "", "hid": -1, "lv": 1, "own": true, "mine": true, "with": true, "pos": g.hero.pos}
	g.hero.pets = [bird]
	g.Pets._ready_pet(bird)
	var lead: Vector2 = g.hero.pos
	var flips := 0
	var jerk := 0.0
	var was_v := Vector2.ZERO
	var far := 0.0
	for n in 600:
		if n < 420 and n % 100 < 80:
			lead.x += 210.0 / 60.0
		var up: bool = bird.get("walk", false)
		var from: Vector2 = bird["pos"]
		g.Pets._help(g, bird, lead, 1.0 / 60.0)
		flips += int(up != bird.get("walk", false))
		var v: Vector2 = (bird["pos"] - from) * 60.0
		jerk = maxf(jerk, v.distance_to(was_v))
		was_v = v
		far = maxf(far, lead.distance_to(bird["pos"]))
	ok.call("не взлетает и садится без конца", flips <= 4, flips)
	ok.call("без рывков", jerk < 60.0, jerk)
	ok.call("не отстаёт", far < 170.0, far)
	ok.call("села рядом", not bird["walk"] and bird["lift"] < 1.0 and lead.distance_to(bird["pos"]) < 60.0, [bird["lift"], lead.distance_to(bird["pos"])])
	bird["order"] = bird["pos"]
	bird["st"] = "busy"
	bird["t"] = 0.0
	var step := 0.0
	for n in 60:
		var from: Vector2 = bird["pos"]
		bird["t"] += 1.0 / 60.0
		g.Pets._circle(g, bird, 1.0 / 60.0)
		step = maxf(step, from.distance_to(bird["pos"]))
	ok.call("круг без скачка", step < 14.0, step)
	g.hero.pets = []

	# ---- навес: за кадр не больше одного шага, и только вперёд
	var worst := 0.0
	var least := 9.0
	for n in 900:
		var f: float = g.air.flap
		g.air.update(g, 1.0 / 60.0)
		worst = maxf(worst, g.air.flap - f)
		least = minf(least, g.air.flap - f)
	ok.call("навес не дрожит", worst < 0.2 and least > 0.0, [worst, least])

	# ---- оружие на прилавок
	g.hero.coins = 0
	g.bank = 6000
	var d: Dictionary = g.houses.doors.filter(func(q): return q["kind"] == "mine")[0]
	g.hero.pos = d["at"]
	ok.call("купил участок", Y._buy(g, d) == "")
	g.houses.enter(g, d)
	var lot: Dictionary = Y.here(g)
	if lot.is_empty():
		return "travel ok=false не вошёл"
	for id in g.KITS:
		ok.call("есть цена " + id, id == "sling" or P.good(g, g.KITS[id]["wid"]) != "")
	for id in g.WEAPONS:
		ok.call("цена и картинка " + id, id in ["sling", "fist"] or id.begins_with("blade_") or P.good(g, id) != "")
	g.kits_own = ["sling", "sabre", "my_axe"]
	g.kit = "sabre"
	g.smithy.temper = {"sabre": 2}
	g.hero.weapon = {"id": "mace", "dur": 9, "max": 25, "src": ""}
	g.hero.inv = [{"k": "weapon", "id": "spear", "dur": 20, "max": 30, "src": ""}]
	lot["shop"]["goods"] = []
	ok.call("список", P.list(g).map(func(e): return e["from"]) == ["hand", "inv", "kit", "kit"], P.list(g))
	S.menu(g, lot)
	var pick := func(text: String) -> bool:
		for i in g.Talk.on["opts"].size():
			if String(g.Talk.on["opts"][i]["t"]).begins_with(text):
				g.Talk.choose(g, i)
				return true
		return false
	ok.call("из разговора", pick.call("Продать своё оружие") and pick.call("Булава") and g.hero.weapon == null and lot["shop"]["goods"].size() == 1, lot["shop"]["goods"])
	ok.call("ещё две", pick.call("Копьё") and pick.call("Сабля") and lot["shop"]["goods"].size() == 3 and g.hero.inv.is_empty() and g.kit == "sling" and not "sabre" in g.kits_own, [g.kit, g.kits_own])
	g.Talk.close()
	ok.call("пращу нельзя", P.take(g, {"from": "kit", "kit": "sling"}).is_empty() and "sling" in g.kits_own)
	lot["shop"]["goods"] = S._goods(JSON.parse_string(JSON.stringify(lot["shop"]["goods"])))
	ok.call("сохранение помнит", lot["shop"]["goods"][0].get("kit", "") == "sabre", lot["shop"]["goods"])
	# снял с прилавка: своё снова своё
	C.open(g, lot, "")
	C._quick(g, [true, 0])
	ok.call("вернул саблю", "sabre" in g.kits_own and g.hero.inv.is_empty() and lot["shop"]["goods"].size() == 2 and int(g.smithy.temper["sabre"]) == 2, g.kits_own)
	# мышью: домашнее оружие из сумки
	g.kit = "my_axe"
	g.hero.weapon = {"id": "mace", "dur": 9, "max": 25, "src": ""}      # в руке булава, свой топор виден в сетке
	g.hero.holster = false
	g.hero.blade_on = ""
	var list: Array = C.bag_list(g)
	var cell := -1
	for i in 40:
		if C._entry(g, i).get("k", "") == "kit":
			cell = i
	C._quick(g, [false, cell])
	ok.call("топор на прилавок", lot["shop"]["goods"].any(func(x): return x.get("kit", "") == "my_axe") and not "my_axe" in g.kits_own, [cell, list.size()])
	C.shut(g)
	g.pause.open = ""
	# купили
	g.kit = "sabre"
	P.put(g, lot, {"from": "kit", "kit": "sabre"})
	var till := int(lot["shop"]["till"])
	lot["shop"]["goods"][0]["hot"] = false
	var got: int = S.sell(g, lot, 0)
	ok.call("купили саблю", got > 0 and int(lot["shop"]["till"]) == till + got and not g.smithy.temper.has("sabre"), [got, g.smithy.temper])

	# ---- земля и стройка за одни монеты
	g.hero.coins = 0
	g.bank = 5000
	lot["shop"]["goods"] = []
	E.set_up(g, lot, "house")
	Y.rebuild(g)
	E.open(g, lot)
	var had: int = g.bank
	var wide: int = Y.Land.parts(lot).size()
	var ground: int = E.lacks(lot, "hall").size() * E.GROUND
	ok.call("сперва земля", ground > 0 and pick.call("Расширить лавку: торговый дом") and pick.call("Открыть землю") and Y.Land.parts(lot).size() > wide and g.bank == had - ground, [ground, had - g.bank])
	had = g.bank
	var all: int = int(E.LIST["hall"]["coins"]) + E.bill(E.LIST["hall"]["need"])
	ok.call("потом платит за всё", pick.call("Заплатить за всё") and E.busy(lot) and g.bank == had - all, [had - g.bank, all])
	g.Talk.close()
	lot["work"]["end"] = S.now(g)
	E.tick(g, lot)
	ok.call("торговый дом", S.slots(lot) == 30, S.slots(lot))
	g.bank = 100
	E.open(g, lot)
	ok.call("без денег никак", pick.call("Склад") and (pick.call("Открыть землю") or true) and pick.call("Заплатить за всё") and E.work(lot).is_empty() and g.bank >= 0, [g.bank, E.work(lot)])
	g.Talk.close()
	g.houses.leave(g, Vector2.INF, true)

	# ---- быстрый переход
	g.places_seen = ["home", "bazaar", "rich"]
	g.Goals.pick = ""
	var town_day: bool = g._clock_is_day()
	ok.call("вход на пир", g.Goals.spot(g, g.Goals.find("sneak:feast")).distance_to(g.town.cell_of("rich")["start"] * 48.0) > 1.0)
	ok.call("днём сказано про ночь", ("ночью" in g.Goals.words(g, g.Goals.find("sneak:feast"))) == town_day)
	g._enter_lair()
	g.den.crawl = 0.0
	g.pause.open_map(g)
	ok.call("у каждого значка есть место", (g.Way.sights() + [{"cell": ""}]).all(func(q): return q.has("cell")))
	ok.call("открыты", T.open(g).has("bazaar") and not T.open(g).has("gur"), T.open(g))
	g.pause.open = "map"
	for i in g.pause.PLACES.size():
		if g.pause.PLACES[i][0] == "gur":
			g.pause.sel = i
	g.inp["interact"] = true
	g.pause._update_map(g, Vector2.ZERO, false)
	ok.call("куда не ходил, нельзя", g.den.leaving < 0.0 and g.pause.open == "map")
	for i in g.pause.PLACES.size():
		if g.pause.PLACES[i][0] == "bazaar":
			g.pause.sel = i
	g.inp["interact"] = true
	g.pause._map_mouse = Vector2.ZERO
	g.pause._update_map(g, Vector2.ZERO, false)
	ok.call("выбрал и пошёл", g.den.leaving >= 0.0 and g.dest == "bazaar" and g.pause.open == "", [g.den.leaving, g.dest])
	for n in 40:
		if g.mode == "lair":
			g.den.update(g, 0.05)
	ok.call("вышел на Базаре", g.mode == "play" and g.lvl.key == "bazaar", [g.mode, g.lvl.key])
	# назад в логово из люка с пустыми руками
	var holes: Array = g.props.filter(func(q): return q["kind"] == "hatch")
	ok.call("люк есть", not holes.is_empty())
	g.go_home(true)
	ok.call("домой пустым", g.mode in ["lair", "win"], g.mode)
	Y.fresh()
	g.pen = []
	return "travel ok=%s %s" % [bad.is_empty(), " | ".join(bad)]