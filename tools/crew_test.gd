extends RefCounted
# Купленный дом — лавка и её люди: продавец, сторож, зазывала, касса: --scn --district=city --only=crew_test
static func run(g) -> String:
	var bad := []
	var ok := func(what: String, good: bool, more = "") -> void:
		if not good:
			bad.append("%s %s" % [what, str(more)])
	var Y = g.Yard
	var S = g.Shop
	var C = S.Crew
	Y.restore(null)
	g.save_path = "user://crew_test.json"
	g.city_on = true
	g.dest = "home"
	g.day_n = 5
	g.daytime = true
	g.clock = 300.0
	g.jail = null
	g._new_run()
	g.mode = "play"
	var h = g.hero
	h.pets = []
	h.coins = 0
	g.bank = 3000
	g.enemies = []
	var d: Dictionary = g.houses.doors.filter(func(q): return q["kind"] == "mine")[0]
	h.pos = d["at"]
	# ---- купил дом: внутри готовая лавка, и до прилавков можно дойти
	ok.call("покупка", Y._buy(g, d) == "")
	g.houses.enter(g, d)
	var lot: Dictionary = Y.here(g)
	if lot.is_empty():
		return "crew ok=false не вошёл"
	var s: Dictionary = lot["shop"]
	ok.call("лавка стоит", S.stage(lot) == 1 and S.slots(lot) == 8 and Y.roofed.size() >= 10, [S.slots(lot), Y.roofed.size()])
	ok.call("дорога к прилавку", S._front(g, lot) != Vector2.INF)
	var gate: Vector2 = Y.foot(g, Y.GATE) - Vector2(-24, 24)
	ok.call("дорога к кассе", g.lvl.path(gate, Y.foot(g, Vector2i(11, 8)) - Vector2(0, 20)).size() > 0)
	# ---- касса
	s["till"] = 137
	var till: Dictionary = g.props.filter(func(p): return p.get("id", "") == "till")[0]
	ok.call("касса под рукой", till["kind"] == "use")
	till["use"].call(g, till)
	ok.call("выручка в руках", h.coins == 137 and int(s["till"]) == 0, [h.coins, s["till"]])
	till["use"].call(g, till)
	ok.call("дважды не даёт", h.coins == 137)
	# ---- нанять всех через прилавок
	S.menu(g, lot)
	ok.call("меню влезает", Rect2(0, 0, 1280, 720).encloses(g.Talk.Plates.layout(g.Talk.on)["box"]), g.Talk.on["opts"].size())
	g.Talk.close()
	ok.call("трое ролей", C.staff(g, lot)["opts"].size() == 4)
	for role in ["guard", "crier"]:
		var list: Array = C.hands(g, lot, role)
		ok.call("дороже — лучше " + role, list.size() == 3 and list[0]["wage"] < list[1]["wage"] and list[1]["wage"] < list[2]["wage"] and list[2]["lv"] == 2)
		C.page(g, lot, role)["opts"][2]["act"].call()
		ok.call("нанят " + role, C.lv(lot, role) == 2 and C.body(g, role) != null, s["crew"])
		var man = C.body(g, role)
		var by: Array = g.props.filter(func(p): return p.get("worker") == man)
		ok.call("подойти к нему " + role, by.size() == 1 and String(C.ROLES[role]["name"]) in by[0]["label"])
		h.pos = man.pos + Vector2(0, 26)
		ok.call("E рядом " + role, g._interact_target().get("obj", null) == by[0], g._interact_target().get("type", "-"))
		by[0]["use"].call(g, by[0])
		ok.call("разговор " + role, g.Talk.on != null and g.Talk.on["e"] == man and g.Talk.on["opts"].size() == 2)
		g.Talk.close()
	S._staff(g, lot)["opts"][2]["act"].call()
	ok.call("продавец", C.lv(lot, "man") == 2 and S.clerk(g) != null and S.clerk(g).pos.y < Y.foot(g, Vector2i(10, 9)).y - 48.0, S.clerk(g).pos)
	h.pos = Y.foot(g, Vector2i(12, 10)) - Vector2(0, 20)
	ok.call("стена прозрачна изнутри", Y._under(g, lot, "10,11") and not Y._under(g, lot, "10,7"))
	h.pos = gate
	ok.call("снаружи целая", not Y._under(g, lot, "10,11"))
	# ---- люди ходят и не падают
	for q in 900:
		for e in g.enemies:
			if e.job.has("crew"):
				e.job["run"].call(g, e, 0.03)
	var watch = C.body(g, "guard")
	ok.call("сторож на месте", watch != null and watch.pos.distance_to(watch.job["post"]) < 110.0 and not g._blocked(watch.pos, 6.0), watch.pos if watch != null else "")
	# ---- зазывала и продавец в деле
	var crew: Dictionary = s["crew"]
	var with_him: float = S.gap(g, lot)
	s["crew"] = {}
	ok.call("зазывала ведёт людей", is_equal_approx(S.gap(g, lot) / with_him, C.FLOW[2]), [S.gap(g, lot), with_him])
	s["crew"] = crew
	var sold := []
	for n in [0, 2]:
		seed(5)
		s["man"]["lv"] = n
		var sum := 0
		for day in 25:
			s["goods"] = []
			for q in 200:
				s["goods"].append(S.ware(g, "kumgan", false))
			s["rep"] = 50.0
			S._trade(g, lot, day * g.CYCLE, (day + 1.0) * g.CYCLE, false)
			sum += 200 - s["goods"].size()
		sold.append(sum)
	ok.call("дорогой продавец продаёт больше", sold[1] > sold[0] * 1.2, sold)
	# ---- сторож ночью: мастер держит девять из десяти, без него никто
	seed(3)
	var held := 0
	for q in 400:
		held += int(C.holds(g, lot, "bandits"))
	ok.call("держит", held > 330 and held < 390, held)
	s["crew"].erase("guard")
	ok.call("без сторожа", not C.holds(g, lot, "bandits"))
	s["crew"]["guard"] = {"nm": "Норбек", "style": "smith", "lv": 2, "wage": 18}
	# ---- бьёт разбойников сам, вор в стороне
	g.enemies = g.enemies.filter(func(e): return e.job.has("crew"))
	S._storm(g, lot, "bandits")
	var foes: Array = S.live_raid["foes"]
	var hp: int = foes.reduce(func(a, e): return a + e.hp, 0)
	watch = C.body(g, "guard")
	for q in 700:
		C._watch(g, watch, 0.03)
	ok.call("сторож дерётся", foes.reduce(func(a, e): return a + maxi(0, e.hp), 0) < hp, hp)
	S.live_raid = {}
	for e in foes:
		e.gone = true
	# ---- жалованье: из кассы, потом из тайника, иначе уходят
	s["man"] = {}
	s["till"] = 20
	g.bank = 100
	C.wages(g, lot)
	ok.call("жалованье", int(s["till"]) + g.bank == 120 - 18 - 16 and s["crew"].size() == 2, [s["till"], g.bank])
	s["till"] = 0
	g.bank = 0
	C.wages(g, lot)
	ok.call("без денег ушли", s["crew"].is_empty())
	# ---- сохранение, старое сохранение и мусор
	s["crew"] = {"guard": {"nm": "Норбек", "style": "smith", "lv": 1, "wage": 10}}
	s["man"] = S.hands(g, lot)[0]
	Y.restore(JSON.parse_string(JSON.stringify(Y.data())))
	lot = Y.lots[0]
	ok.call("сохранение", C.lv(lot, "guard") == 1 and C.lv(lot, "man") == 0 and Y.has(lot, "till"))
	var old: Dictionary = S.restore({"man": {"nm": "Эркин", "style": "smith", "wage": 22, "sly": 0.03}})
	ok.call("старый работник", int(old["man"]["lv"]) == 2 and old["crew"] == {}, old["man"])
	ok.call("мусор", S.restore({"crew": {"guard": 5, "crier": {"style": "дэв"}, "x": {}}})["crew"] == {} and S.restore({"crew": [1]})["crew"] == {})
	g.houses.leave(g, Vector2.INF, true)
	Y.restore(null)
	S.walkers = []
	return "crew ok=%s %s" % [str(bad.is_empty()), " | ".join(bad)]
