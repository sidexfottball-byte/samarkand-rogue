extends RefCounted
# Земля участка (land.gd): --scn --district=city --only=land_test. Куски, цена, межа, поле, лоза, хауз, работник, старый двор целиком.
static func run(g) -> String:
	var bad := []
	var ok := func(what: String, good: bool, got = "") -> void:
		if not good:
			bad.append("%s %s" % [what, got])
	var Y = g.Yard
	var L = Y.Land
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
	Y.lots[0]["blocks"] = {}      # готовая лавка мешает мерить пустую землю
	Y.lots[0]["floors"] = {}
	g.houses.enter(g, d)
	var lot: Dictionary = Y.here(g)
	if lot.is_empty():
		return "land ok=false не вошёл"
	# первый кусок маленький, ворота на нём, за межу не выйти
	ok.call("один кусок", L.parts(lot) == ["2,3"] and L.cells(lot).size() == 80 and L.owns(lot, Y.GATE))
	ok.call("ворота открыты", g.lvl.path(g.hero.pos, Y.foot(g, Vector2i(9, 8)) - Vector2(0, 20)).size() > 0)
	ok.call("за межой не построить", not Y.put(g, lot, Vector2i(4, 9), "fence") and g._blocked(Y.foot(g, Vector2i(4, 9)) - Vector2(0, 20), 10.0))
	var sides: Array = L.next(lot).map(func(q): return q[0])
	sides.sort()
	ok.call("три стороны на выбор", sides == ["1,3", "2,2", "3,3"], sides)
	for r in Y.res:
		Y.res[r] = 400
	g.smithy.iron = 60
	ok.call("поле рано", L.locked(lot, "field") == 5 and not Y.put(g, lot, Vector2i(9, 9), "field"))
	# столбик у межи: E покупает, цена растёт
	var cost := []
	for step in [Vector2i.LEFT, Vector2i.UP, Vector2i.RIGHT]:
		for q in L.next(lot):
			if q[2] == step and q[1] == "2,3":
				g.hero.pos = L.post_at(g, q) - Vector2(step) * 40.0
				for n in 3:
					g._update_hero(1.0 / 60.0)
				g.hero.pos = L.post_at(g, q) - Vector2(step) * 40.0
				g.Stead.input(g, 1.0 / 60.0)
				var had: int = Y.have(g, "coins")
				ok.call("столбик под рукой", g.Stead.near.get("kind", "") == "land", g.Stead.near.get("kind", "-"))
				g.Stead.use(g, g.Stead.near)
				cost.append(had - Y.have(g, "coins"))
				break
	ok.call("дороже с каждым", cost.size() == 3 and cost[0] < cost[1] and cost[1] < cost[2] and cost[0] > 0, cost)
	ok.call("четыре куска", L.parts(lot).size() == 4 and L.owns(lot, Vector2i(4, 9)) and not g._blocked(Y.foot(g, Vector2i(4, 9)) - Vector2(0, 20), 10.0), L.parts(lot))
	ok.call("лоза открылась", L.locked(lot, "vine") == 0 and Y.put(g, lot, Vector2i(0, 8), "vine"))
	g.bank = 0
	ok.call("без денег никак", (func():
		g.hero.coins = 0
		var n: int = L.parts(lot).size()
		var list := []
		L.objects(g, lot, list)
		g.Stead.use(g, list.filter(func(o): return o["kind"] == "land")[0])
		return L.parts(lot).size() == n).call())
	g.bank = 3000
	for n in 5:
		L.buy(g, lot, L.next(lot)[0][0])
	ok.call("девять кусков", L.parts(lot).size() == 9)
	# поле, хауз и дом работника
	ok.call("поле", Y.put(g, lot, Vector2i(8, 8), "field"), L.parts(lot))
	var k := "8,8"
	var act := func() -> void:
		var list := []
		L.objects(g, lot, list)
		g.Stead.use(g, list.filter(func(o): return o["kind"] == "field")[0])
	ok.call("одно поле", L.patch(lot, k).size() == 15)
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
	ok.call("лоза созрела", g._bed_state(lot["beds"]["0,8"]) == "ripe" and L.pick(g, lot["beds"]["0,8"]) and g.pantry.size() == 2 and lot["beds"]["0,8"]["grow"] == 0)
	# хауз поит грядку рядом, дальняя сохнет
	ok.call("хауз", Y.put(g, lot, Vector2i(13, 0), "pond"))
	ok.call("грядки", Y.put(g, lot, Vector2i(12, 4), "bed") and Y.put(g, lot, Vector2i(-2, 12), "bed"), lot["land"])
	for q in ["12,4", "-2,12"]:
		lot["beds"][q] = {"crop": "qovun", "grow": 0, "dry": 0, "watered": g.day_n, "rot": false}
	for n in 3:
		g.day_n += 1
		g._garden_sync()
	ok.call("поит сам", int(lot["beds"]["12,4"]["grow"]) == 3 and lot["beds"]["-2,12"]["rot"], [lot["beds"]["12,4"], lot["beds"]["-2,12"]])
	# дехканин: поливает, собирает, сажает снова, берёт плату
	ok.call("дом работника", Y.put(g, lot, Vector2i(3, 8), "hands"), lot["land"])
	lot["beds"]["-2,12"] = {"crop": "sabzi", "grow": 0, "dry": 0, "watered": g.day_n, "rot": false}
	g.pantry = []
	g.bank = 100
	for n in 3:
		g.day_n += 1
		g._garden_sync()
	ok.call("работник", lot["beds"]["-2,12"]["crop"] == "sabzi" and not lot["beds"]["-2,12"]["rot"] and g.pantry.any(func(it): return it["id"] == "sabzi") and g.bank < 90, [g.bank, g.pantry])
	L.hand(g, lot)
	ok.call("дехканин во дворе", g.enemies.any(func(e): return e.job.get("dehkan", false)))
	for n in 200:
		for e in g.enemies:
			if e.job.get("dehkan", false):
				L._work(g, e, 0.05)
	# сохранение; старый двор без земли остаётся целым
	var back: Dictionary = Y.clean(JSON.parse_string(JSON.stringify(lot)))
	ok.call("земля в сохранении", back["land"] == lot["land"] and back["blocks"].size() == lot["blocks"].size() and back["beds"].size() == lot["beds"].size(), [back["land"], back["blocks"].size(), lot["blocks"].size()])
	var old := {"id": lot["id"], "cell": lot["cell"], "blocks": {"0,0": ["fence", 1], "25,14": ["fence", 1]}, "floors": {}}
	back = Y.clean(old)
	ok.call("прежний двор", back["land"].size() == 6 and back["blocks"].size() == 2, back["land"])
	ok.call("лишнего не берём", L.clean(["9,9", "2,3", "2,3", "x"]) == ["2,3"], L.clean(["9,9", "2,3", "2,3", "x"]))
	g.houses.leave(g, Vector2.INF, true)
	Y.fresh()
	g.pantry = []
	return "land ok=%s %s" % [bad.is_empty(), "; ".join(bad.slice(0, 8))]
