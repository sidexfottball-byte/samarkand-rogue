extends RefCounted
# Мебель логова: сесть, поспать, поесть, погасить свет. Своя комната мышью: --scn --district=city --only=cosy_test
static func run(g) -> String:
	var bad := []
	var ok := func(what: String, good: bool, more = "") -> void:
		if not good:
			bad.append("%s %s" % [what, str(more)])
	var Y = g.Yard
	var U = Y.Burrow
	var K = g.Cosy
	var A = g.Annex
	var den = g.den
	g.save_path = "user://cosy_test.json"
	g.city_on = true
	g.jail = null
	g.pen = []
	Y.restore(null)
	U.furnish(g)
	g._enter_lair()
	g.scene = null
	g.inspect = null
	g.jail = null
	den.crawl = 0.0
	g.bank = 5000
	var lot: Dictionary = U.lot
	var clean := func() -> void:
		for k in ["interact", "attack", "left_click", "throw", "steal2", "cover", "build", "switch", "bite", "map"]:
			g.inp[k] = false
		g.inp["move"] = Vector2.ZERO
		g.inp["num"] = 0
		g.inp["wheel"] = 0
	var step := func(n := 1) -> void:
		for i in n:
			den.update(g, 0.05)
	clean.call()
	for id in ["bed", "guest", "music"]:
		U.Rooms.open(g, id)
	var find := func(id: String) -> Dictionary:
		for o in den.objects(g):
			if o.get("id", o["kind"]) == id or o["kind"] == id:
				return o
		return {}
	# ---- каждую вещь видно под рукой и E что-то делает
	for id in K.USE:
		lot["blocks"]["1,5"] = [id, 1]
		var o: Dictionary = K.object(g, lot, "1,5", id, U.foot(Vector2i(1, 5)))
		ok.call("вещь " + id, not o.is_empty() and String(o["verb"]) != "" and o["act"] is Callable)
	lot["blocks"].erase("1,5")
	# ---- спальня: и кровать, и курпачи
	for id in ["tahta", "kurpacha"]:
		var o: Dictionary = find.call(id)
		var day: bool = g._clock_is_day()
		den.pos = o["pos"] + Vector2(0, 30)
		step.call()
		ok.call("под рукой " + id, "спать" in String(g.Stead.near.get("verb", "")), g.Stead.near.get("verb", ""))
		g.inp["interact"] = true
		step.call()
		clean.call()
		ok.call("поспал: " + id, g._clock_is_day() != day)
	# ---- сел на диван, встал там же, где стоял
	var d: Dictionary = find.call("divan")
	den.pos = d["pos"] + Vector2(0, 34)
	var was: Vector2 = den.pos
	g.inp["interact"] = true
	step.call()
	clean.call()
	ok.call("сел", K.on() and den.pos != was)
	step.call(20)
	ok.call("сидит", K.on())
	g.inp["move"] = Vector2.DOWN
	step.call()
	clean.call()
	ok.call("встал", not K.on() and den.pos.distance_to(was) < 20.0, den.pos - was)
	# ---- за столом ест, сытый пьёт чай
	var t: Dictionary = find.call("table_low")
	g.hero.inv = [{"k": "food", "id": "plov", "bad": false}]
	g.hunger = 30.0
	den.pos = t["pos"] + Vector2(0, 34)
	t["act"].call()
	ok.call("ест", K.on() and g.Meals.on() and g.hunger > 30.0 and g.hero.inv.is_empty(), g.hunger)
	step.call(200)
	ok.call("доел и сидит", K.on() and not g.Meals.on())
	g.inp["interact"] = true
	step.call()
	clean.call()
	ok.call("встал из-за стола", not K.on())
	g.hunger = 100.0
	t["act"].call()
	ok.call("сытый сидит с чаем", K.on() and not g.Meals.on())
	K.reset()
	# ---- свет
	var n: int = U.lamps.size()
	var l: Dictionary = find.call("lantern")
	l["act"].call()
	ok.call("погасил", U.lamps.size() == n - 1 and lot["off"].size() == 1, [n, U.lamps.size()])
	U.restore(JSON.parse_string(JSON.stringify(U.data())))
	lot = U.lot
	ok.call("запомнил", U.lot["off"].size() == 1)
	find.call("lantern")["act"].call()
	ok.call("зажёг", U.lot["off"].is_empty())
	# ---- своя комната: растянул и отпустил
	Y.building = false
	g.inp["build"] = true
	step.call()
	clean.call()
	for i in Y.tabs().size():
		if Y.tabs()[i][0] == "Комнаты":
			Y.tab = i
	Y.pick = 0
	ok.call("комната в разделе", Y.chosen() == "annex")
	for r in Y.res:
		Y.res[r] = 60
	g.bank = 1000
	var mouse := func(c: Vector2i, press: bool, hold: bool) -> void:
		U.aim = U.box(c).get_center()
		g.inp["left_click"] = press
		g.inp["attack"] = hold
		step.call()
		clean.call()
	mouse.call(Vector2i(10, -5), true, true)
	mouse.call(Vector2i(13, -3), false, true)
	mouse.call(Vector2i(13, -3), false, false)
	ok.call("не от стены нельзя", g.bank == 1000 and A.queue.is_empty() and not A.on())
	mouse.call(Vector2i(10, -4), true, true)
	mouse.call(Vector2i(13, -1), false, true)
	ok.call("тянется", A.rect(Vector2i(13, -1)) == Rect2i(10, -4, 4, 4))
	mouse.call(Vector2i(13, -1), false, false)
	ok.call("заплатил меньше", g.bank == 1000 - 32 and Y.have(g, "wood") == 60 - 6 and Y.have(g, "clay") == 60 - 4, [g.bank, Y.res, A.queue.size()])
	step.call(40)
	ok.call("вырыто", A.queue.is_empty() and range(10, 14).all(func(x): return range(-4, 0).all(func(y): return U.open(Vector2i(x, y)))))
	ok.call("дальше пол", Y.tabs()[Y.tab][0] == "Полы")
	g.Yard.crates["divan"] = 1
	ok.call("ставится мебель", Y.put(g, U.lot, Vector2i(12, -2), "divan"))
	# два щелчка; ПКМ отменяет
	for i in Y.tabs().size():
		if Y.tabs()[i][0] == "Комнаты":
			Y.tab = i
	Y.pick = 0
	var dug: int = U.lot["dug"].size()
	mouse.call(Vector2i(-2, -1), true, true)
	mouse.call(Vector2i(-2, -1), false, false)
	mouse.call(Vector2i(-4, -3), false, false)
	ok.call("ждёт второй угол", A.on() and U.lot["dug"].size() == dug)
	g.inp["throw"] = true
	step.call()
	clean.call()
	ok.call("отменил", not A.on())
	mouse.call(Vector2i(-2, -1), true, true)
	mouse.call(Vector2i(-2, -1), false, false)
	mouse.call(Vector2i(-4, -3), true, true)
	ok.call("два щелчка", not A.queue.is_empty())
	var data = JSON.parse_string(JSON.stringify(U.data()))
	ok.call("запись посреди работы", data["dug"].size() == dug + 9, data["dug"].size() - dug)
	g.bank = 0
	ok.call("без монет нет", A.why(g, Rect2i(-2, 6, 3, 4)) != "")
	U.aim = Vector2.INF
	Y.building = false
	A.reset()
	Y.restore(null)
	return "cosy ok=%s %s" % [bad.is_empty(), " | ".join(bad)]
