extends RefCounted
# Комнаты лавки (wing.gd, land.gd): --scn --district=city --only=land_test. Открываются по одной, торгуют внутри, проходы свободны,
# у каждой свой вид. Поле, лоза, хауз и работник живут в комнате земледелия.


static func run(g) -> String:
	var bad := []
	var ok := func(what: String, good: bool, got = "") -> void:
		if not good:
			bad.append("%s %s" % [what, got])
	var Y = g.Yard
	var L = Y.Land
	var W = Y.Wing
	var E = Y.Estate
	Y.fresh()
	g.save_path = "user://land_test.json"
	g.city_on = true
	g.dest = "home"
	g.day_n = 5
	g.garden_day = 5
	g.daytime = true
	g.clock = 300.0
	g.jail = null
	g.pen = []
	g.pantry = []
	g.larder = {}
	g._new_run()
	g.mode = "play"
	g.enemies = []
	g.bank = 2000
	g.hero.coins = 0
	var d: Dictionary = g.houses.doors.filter(func(q): return q["kind"] == "mine")[0]
	g.hero.pos = d["at"]
	ok.call("маклер продал", Y._buy(g, d) == "" and Y.lots.size() == 1, g.bank)
	g.houses.enter(g, d)
	var lot: Dictionary = Y.here(g)
	if lot.is_empty():
		return "land ok=false не вошёл"
	var gate: Vector2 = Y.foot(g, Y.GATE) - Vector2(-24, 24)
	# сначала одна торговая комната, никакого пустыря
	ok.call("одна комната", W.list(lot).size() == 1 and L.cells(lot).size() == 62 and L.owns(lot, Y.GATE), L.cells(lot).size())
	ok.call("за стеной пусто", not L.owns(lot, Vector2i(4, 11)) and not Y.put(g, lot, Vector2i(4, 11), "jug") and g._blocked(Y.foot(g, Vector2i(4, 11)) - Vector2(0, 20), 10.0))
	ok.call("строят по одной", E.early(lot, "orchard") != "" and E.early(lot, "byre") != "" and E.early(lot, "garden") == "")
	var seen := 1
	for id in ["garden", "garden2", "orchard", "byre", "store", "house", "hall", "store2", "byre2", "orchard2", "garden3", "orchard3", "byre3", "store3"]:
		E.set_up(g, lot, id)
		Y.rebuild(g)
		if W.ROOMS.has(id):
			seen += 1
			ok.call("вид комнаты " + id, W.look(lot, id)["wall1"] != W.look(lot, "shop")["wall1"])
		elif E.LIST[id].has("big"):
			var room: String = E.LIST[id]["big"][0]
			ok.call("шире и новее " + id, W.room(lot, room) == E.rect(id) and (E.rect(id).encloses(W.ROOMS[room][W.big(lot, room) - 2])) and W.look(lot, room)["face"] == ["", "check", "girih"][W.big(lot, room) - 1])
		ok.call("комнаты после " + id, W.list(lot).size() == seen and g.houses.plan.made == W.mark(lot))
		# в каждую комнату есть дорога от двери, проходы не загорожены
		for q in W.list(lot):
			var r: Rect2i = q[1]
			var free: Array = L.cells(lot).filter(func(c): return r.has_point(c) and not g.lvl.astar.is_point_solid(Y.org(g) + c))
			ok.call("дорога %s при %s" % [q[0], id], not free.is_empty() and g.lvl.path(gate, Y.foot(g, free[free.size() / 2]) - Vector2(0, 20)).size() > 0)
			for v in W.list(lot):
				ok.call("комнаты врозь %s %s" % [q[0], v[0]], q[0] == v[0] or not r.grow(1).intersects(v[1]))
		for r: Rect2i in W.ways(lot):
			ok.call("проход свободен при " + id, L.cells(lot).filter(func(c): return r.has_point(c)).all(func(c): return not g.lvl.astar.is_point_solid(Y.org(g) + c)))
	for q in ["garden", "orchard", "byre"]:
		ok.call("в проёме не поставить", not Y.put(g, lot, [Vector2i(0, 11), Vector2i(-6, 0), Vector2i(16, 1)][["garden", "orchard", "byre"].find(q)], "jug"))
	for id in ["vines", "field", "pond", "hands"]:
		E.set_up(g, lot, id)
	Y.rebuild(g)
	# поле и лоза
	var k := "-9,11"
	var act := func() -> void:
		var list := []
		L.objects(g, lot, list)
		g.Stead.use(g, list.filter(func(o): return o["kind"] == "field")[0])
	ok.call("одно поле", L.patch(lot, k).size() == 15)
	lot["blocks"].erase("-2,13")      # пока без работника
	var was: int = g.bank
	act.call()
	ok.call("посеял", lot["beds"].values().filter(func(b): return b["crop"] == "bugdoy").size() == 15 and was - g.bank == 15, [was, g.bank])
	for n in 3:
		if n > 0:
			act.call()
		g.day_n += 1
		g._garden_sync()
	act.call()
	ok.call("мука", int(g.larder.get("un", 0)) == 15 and lot["beds"][k]["crop"] == "", g.larder)
	ok.call("лоза созрела", g._bed_state(lot["beds"]["-4,9"]) == "ripe" and L.pick(g, lot["beds"]["-4,9"]) and g.pantry.size() == 2 and lot["beds"]["-4,9"]["grow"] == 0)
	# хауз поит грядку рядом, дальняя сохнет
	lot["blocks"]["-2,14"] = ["bed", 1]
	for q in ["-4,6", "-2,14"]:
		lot["beds"][q] = {"crop": "qovun", "grow": 0, "dry": 0, "watered": g.day_n, "rot": false}
	for n in 3:
		g.day_n += 1
		g._garden_sync()
	ok.call("поит сам", int(lot["beds"]["-4,6"]["grow"]) == 3 and int(lot["beds"]["-2,14"]["grow"]) == 1 and not lot["beds"]["-2,14"]["rot"], [lot["beds"]["-4,6"], lot["beds"]["-2,14"]])
	# дехканин: поливает, собирает, сажает снова, берёт плату
	lot["blocks"]["-2,13"] = ["cot", 3]
	lot["beds"]["-2,14"] = {"crop": "sabzi", "grow": 0, "dry": 0, "watered": g.day_n, "rot": false}
	g.pantry = []
	g.bank = 100
	for n in 3:
		g.day_n += 1
		g._garden_sync()
	ok.call("работник", lot["beds"]["-2,14"]["crop"] == "sabzi" and not lot["beds"]["-2,14"]["rot"] and g.pantry.any(func(it): return it["id"] == "sabzi") and g.bank < 90, [g.bank, g.pantry])
	L.hand(g, lot)
	ok.call("дехканин в комнате", g.enemies.any(func(e): return e.job.get("dehkan", false) and W.at(lot, Vector2i((e.pos / 48.0).floor()) - Y.org(g)) == "garden"))
	for n in 200:
		for e in g.enemies:
			if e.job.get("dehkan", false):
				L._work(g, e, 0.05)
	# деревья: места на двадцать
	var trees := 0
	for y in range(-15, 1, 2):
		for x in range(-11, 6, 2):
			if g.Orchard.room(g, lot, Vector2i(x, y)):
				lot["blocks"]["%d,%d" % [x, y]] = ["orch", 3]
				trees += 1
	ok.call("место под двадцать деревьев", trees >= 20, trees)
	var back: Dictionary = Y.clean(JSON.parse_string(JSON.stringify(lot)))
	ok.call("в сохранении", back["land"] == lot["land"] and back["blocks"].size() == lot["blocks"].size() and back["beds"].size() == lot["beds"].size(), [back["land"], back["blocks"].size(), lot["blocks"].size()])
	ok.call("лишнего не берём", L.clean(["9,9", "garden", "garden", "x"]) == ["shop", "garden"], L.clean(["9,9", "garden", "garden", "x"]))
	g.houses.leave(g, Vector2.INF, true)
	Y.fresh()
	g.pantry = []
	return "land ok=%s %s" % [bad.is_empty(), "; ".join(bad.slice(0, 8))]
