extends RefCounted
# Готовые постройки участка (estate.gd): --scn --district=city --only=estate_test
# Выбрал, заплатил, принёс, подождал, стоит. Дорога ко всему есть, лавка торгует, сохранение помнит, старый двор не теряет своё.
static func run(g) -> String:
	var bad := []
	var ok := func(what: String, good: bool, got = "") -> void:
		if not good:
			bad.append("%s %s" % [what, got])
	var Y = g.Yard
	var E = Y.Estate
	var S = g.Shop
	Y.fresh()
	g.save_path = "user://estate_test.json"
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
	g.hero.coins = 0
	g.bank = 5000
	var d: Dictionary = g.houses.doors.filter(func(q): return q["kind"] == "mine")[0]
	g.hero.pos = d["at"]
	ok.call("купил", Y._buy(g, d) == "" and int(Y.lots[0]["lvl"]) == 1)
	g.houses.enter(g, d)
	var lot: Dictionary = Y.here(g)
	if lot.is_empty():
		return "estate ok=false не вошёл"
	var man = E.body(g)
	ok.call("строитель у ворот", man != null and g.lvl.path(g.hero.pos, man.pos).size() > 0)
	var pick := func(text: String) -> bool:
		for i in g.Talk.on["opts"].size():
			if String(g.Talk.on["opts"][i]["t"]).begins_with(text):
				g.Talk.choose(g, i)
				return true
		return false
	# ---- весь путь мышью: выбрать, заплатить, принести в два захода, подождать
	E.open(g, lot)
	ok.call("меню влезает", Rect2(0, 0, 1280, 720).encloses(g.Talk.Plates.layout(g.Talk.on)["box"]))
	ok.call("рано не дают", E.early(lot, "hall") != "" and E.early(lot, "vines") != "" and not E.start(g, lot, "hall"))
	var had: int = g.bank
	ok.call("выбор", pick.call("Расширить комнату") and pick.call("Большая лавка") and pick.call("Строим") and E.work(lot)["id"] == "house" and g.bank == had - 250, [g.bank, E.work(lot)])
	ok.call("второе сразу нельзя", not E.start(g, lot, "store"))
	ok.call("ведёт к материалу", pick.call("Веди меня") and g.Way.pin["key"] == "res:wood")
	ok.call("строка под часами", "дерево 0/12" in E.line(g), E.line(g))
	Y.bag = {"wood": 12}
	E.open(g, lot)
	ok.call("отдал дерево", pick.call("Отдать") and E.left(lot) == {"brick": 12} and Y.load_n() == 0, E.left(lot))
	ok.call("на карте", E.sights(g).map(func(s): return s["key"]) == ["lot:" + lot["id"]] and g.Supply.sights(g).filter(func(s): return not s["small"]).map(func(s): return s["key"]) == ["res:brick"], g.Supply.sights(g))
	# передумал: всё назад
	var kept: int = g.hero.coins
	E.cancel(g, lot)
	ok.call("вернули", g.hero.coins == kept + 250 and Y.res["wood"] == 12 and E.work(lot).is_empty())
	E.start(g, lot, "house")
	Y.res["brick"] = 12
	E.hand_over(g, lot)
	ok.call("работа пошла", E.busy(lot) and absf(E.seconds(g, lot) - 240.0) < 2.0 and Y.res["wood"] == 0, E.seconds(g, lot))
	ok.call("рабочие пришли", g.enemies.filter(func(e): return e.job.has("builder")).size() == 2)
	ok.call("во время стройки лавка открыта", S.slots(lot) == 4 and S._front(g, lot) != Vector2.INF)
	var back: Dictionary = Y.clean(JSON.parse_string(JSON.stringify(lot)))
	ok.call("стройка в сохранении", back["work"]["id"] == "house" and absf(float(back["work"]["end"]) - float(lot["work"]["end"])) < 0.1 and int(back["lvl"]) == 1)
	# вор стоит там, где встанет стена
	g.hero.pos = Y.foot(g, Vector2i(8, 12)) - Vector2(0, 24)
	g.clock += 250.0
	E.tick(g, lot)
	ok.call("большая лавка", int(lot["lvl"]) == 2 and S.slots(lot) == 14 and E.work(lot).is_empty() and Y.count(lot, "sign") == 0 and Y.count(lot, "till") == 1, [lot["lvl"], S.slots(lot)])
	ok.call("не замурован", not g._blocked(g.hero.pos, 10.0) and g.lvl.path(g.hero.pos, Y.foot(g, Y.GATE) - Vector2(-24, 24)).size() > 0)
	# ---- остальное: ставим всё по очереди, ко всему есть дорога
	for r in Y.res:
		Y.res[r] = 400
	g.smithy.iron = 50
	g.bank = 9000
	for id in ["garden", "garden2", "orchard", "byre", "store", "vines", "pond", "field", "hands", "hall", "garden3", "orchard2", "orchard3", "byre2", "byre3", "store2", "store3"]:
		E.open(g, lot)
		ok.call("меню " + id, g.Talk.on["opts"].size() <= 6, g.Talk.on["opts"].size())
		g.Talk.close()
		ok.call("начали " + id, E.start(g, lot, id))
		E.hand_over(g, lot)
		ok.call("строят " + id, E.busy(lot))
		# люди и вор на стройке не застревают
		for e in g.enemies:
			ok.call("человек в стене %s %s" % [id, e.nm], not g._blocked(e.pos, 8.0))
		lot["work"]["end"] = S.now(g)
		E.tick(g, lot)
		ok.call("стоит " + id, E.has(lot, id) and E.cells(id).all(func(q): return Y.whole(lot, Y.key(q[1]))), E.cells(id).filter(func(q): return not Y.whole(lot, Y.key(q[1]))))
	var gate: Vector2 = Y.foot(g, Y.GATE) - Vector2(-24, 24)
	for k in lot["blocks"]:
		var id: String = lot["blocks"][k][0]
		if not id in ["counter", "shelf", "till", "chest", "cellar", "sign", "kennel", "bed", "vine", "arable", "water", "cot", "byre", "bench"]:
			continue
		var c: Vector2i = Y.cell(k)
		var near: bool = [Vector2i.ZERO, Vector2i.DOWN, Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT].any(func(v): return Y.inside(lot, c + v) and not g.lvl.astar.is_point_solid(Y.org(g) + c + v) and g.lvl.path(gate, Y.foot(g, c + v) - Vector2(0, 20)).size() > 0)
		if id == "water" and not near:
			continue      # середина пруда
		ok.call("не подойти %s %s" % [id, k], near)
	ok.call("торговый дом", S.slots(lot) == 24 and int(lot["lvl"]) == 3, S.slots(lot))
	E.open(g, lot)
	ok.call("всё построено", "уже стоит" in g.Talk.on["line"], g.Talk.on["line"])
	g.Talk.close()
	# ---- починка
	Y.hit(g, lot, "6,9", 9)
	ok.call("сломали прилавок", E.broken(lot) == ["6,9"])
	E._fix(g, lot)
	ok.call("починили", E.broken(lot).is_empty() and Y.whole(lot, "6,9"))
	# ---- сохранение и переезд
	back = Y.clean(JSON.parse_string(JSON.stringify(lot)))
	ok.call("сохранение", int(back["lvl"]) == 3 and back["adds"] == lot["adds"] and back["blocks"].size() == lot["blocks"].size() and back["land"] == lot["land"] and back["big"] == {"garden": 3, "orchard": 3, "byre": 3, "store": 3}, back["big"])
	g.houses.leave(g, Vector2.INF, true)
	var other: Dictionary = g.houses.doors.filter(func(q): return q["kind"] == "mine" and q["id"] != lot["id"])[0]
	g.bank = 5000
	ok.call("переезд", Y._move(g, other, Y.lots[0]) == "" and Y.lots[0]["id"] == other["id"] and int(Y.lots[0]["lvl"]) == 3 and Y.lots[0]["adds"].size() == 8 and Y.lots[0]["big"] == lot["big"] and S.slots(Y.lots[0]) == 24)
	# ---- двор времён пустыря: постройки те же, но в комнатах; своё не пропало
	var O = g.Orchard
	O.restore(null)
	var past := {"id": "x", "cell": "home", "lvl": 2, "adds": ["garden", "store"], "land": ["1,3", "2,3", "3,3"], "floors": {"9,8": "tiles"},
		"blocks": {"9,8": ["brick_wall", 4], "0,9": ["bed", 1], "5,9": ["orch", 3], "4,12": ["kennel", 2], "5,12": ["lamp", 1], "6,12": ["sunduk", 4], "7,12": ["sunduk", 4]},
		"beds": {"5,9": {"crop": "olma", "grow": 9, "watered": 5}}, "boxes": {"6,12": {"0": {"k": "weapon", "id": "sabre", "list": [{"id": "sabre", "dur": 5, "max": 9, "src": ""}]}}}, "dog": 1, "shop": {}}
	Y.restore(JSON.parse_string(JSON.stringify({"lots": [past], "crates": {}, "base": Y.Burrow.data()})))
	O.restore(null)
	E.trees()
	var now: Dictionary = Y.lots[0]
	ok.call("старый двор в комнатах", int(now["lvl"]) == 2 and now["land"] == ["shop", "garden", "store"] and S.slots(now) == 14 and Y.count(now, "bed") == 6 and not Y.has(now, "brick_wall") and now["dog"] == 1, [now["land"], now["blocks"]])
	ok.call("деревья саженцами", O.stock("olma", "sap") == 1, O.st)
	ok.call("лишнее на складе", Y.crates == {"lamp": 1, "sunduk": 1}, Y.crates)
	ok.call("сундук с вещами цел", now["boxes"].size() == 1 and now["blocks"].get(now["boxes"].keys()[0], [""])[0] == "sunduk", now["boxes"])
	var bought: Dictionary = Y.ready(Y.make("y", "home"))
	bought.erase("lvl")
	ok.call("узнаёт купленную лавку", int(Y.clean(bought)["lvl"]) == 1)
	Y.fresh()
	g.pen = []
	return "estate ok=%s %s" % [bad.is_empty(), "; ".join(bad.slice(0, 10))]
