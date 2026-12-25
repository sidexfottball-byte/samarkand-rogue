extends RefCounted
# Свой двор и лавка: купить, построить, торговать, работник, разбой: --scn --district=city --only=yard_test
static func run(g) -> String:
	var bad := []
	var ok := func(what: String, good: bool, more = "") -> void:
		if not good:
			bad.append("%s %s" % [what, str(more)])
	var Y = g.Yard
	var S = g.Shop
	var B = Y.B
	Y.restore(null)
	g.save_path = "user://yard_test.json"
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
	# ---- двери: по две на место, у всех одинаковые
	var mine: Array = g.houses.doors.filter(func(d): return d["kind"] == "mine")
	var by := {}
	for d in mine:
		by[d["cell"]] = int(by.get(d["cell"], 0)) + 1
	ok.call("дворов на продажу мало", by.size() >= 10 and by.values().all(func(n): return n <= 2), by)
	var d: Dictionary = mine.filter(func(q): return q["cell"] == "bazaar")[0] if by.has("bazaar") else mine[0]
	h.pos = d["at"]
	g.enemies = []
	# ---- покупка
	h.coins = 10
	g.bank = 0
	g.houses.enter(g, d)
	ok.call("чужой пустырь не предложил купить", g.Talk.on != null and not g.houses.on)
	ok.call("продал бедняку", Y._buy(g, d) != "" and Y.lots.is_empty())
	g.bank = 5000
	ok.call("не продал", Y._buy(g, d) == "" and Y.lots.size() == 1 and g.bank == 5010 - Y.cost(d["cell"]), g.bank)
	ok.call("лавка не стоит", S.stage(Y.lots[0]) == 1 and Y.has(Y.lots[0], "till") and Y.has(Y.lots[0], "sign") and Y.has(Y.lots[0], "door"))
	Y.lots[0]["land"] = Y.Land.OLD.duplicate()
	Y.lots[0]["blocks"] = {}
	Y.lots[0]["floors"] = {}
	g.Talk.close()
	g.houses.enter(g, d)
	ok.call("во двор не попал", g.houses.on and not Y.here(g).is_empty())
	if not g.houses.on:
		return "yard ok=false " + " | ".join(bad)
	var lot: Dictionary = Y.here(g)
	# ---- стройка
	ok.call("строит из воздуха", not Y.put(g, lot, Vector2i(2, 2), "clay_wall"))
	for r in Y.res:
		Y.res[r] = 400
	g.smithy.iron = 50
	var wood: int = Y.res["wood"]
	ok.call("забор", Y.put(g, lot, Vector2i(2, 2), "fence") and Y.res["wood"] < wood and Y.whole(lot, "2,2"))
	ok.call("в ворота", not Y.put(g, lot, Y.GATE, "clay_wall"))
	var t: Vector2i = Y.org(g) + Vector2i(2, 2)
	ok.call("сквозь забор ходит", g.lvl.astar.is_point_solid(t))
	ok.call("разобрать", Y.take(g, lot, Vector2i(2, 2)) and Y.res["wood"] == wood and not g.lvl.astar.is_point_solid(t), Y.res["wood"])
	ok.call("готовый дом", Y.put(g, lot, Vector2i(7, 4), "house"), lot["blocks"].size())
	ok.call("крыша над домом", Y.roofed.size() >= 8, Y.roofed.size())
	ok.call("не поверх дома", not Y.put(g, lot, Vector2i(7, 4), "house"))
	for q in [[Vector2i(16, 6), "counter"], [Vector2i(17, 6), "counter"], [Vector2i(20, 5), "shelf"], [Vector2i(22, 5), "chest"], [Vector2i(23, 9), "kennel"], [Vector2i(20, 9), "sign"], [Vector2i(3, 11), "cellar"]]:
		ok.call("поставить " + q[1], Y.put(g, lot, q[0], q[1]))
	ok.call("второй погреб", not Y.put(g, lot, Vector2i(5, 11), "cellar"))
	# удар ломает, починка дешевле
	var k := "16,6"
	var hits := 0
	while Y.whole(lot, k) and hits < 20:
		Y.hit(g, lot, k)
		hits += 1
	ok.call("прилавок сломать", hits == int(B.LIST["counter"]["hp"]), hits)
	ok.call("починить", Y.put(g, lot, Vector2i(16, 6), "counter") and Y.whole(lot, k))
	# ---- клавиши: B открывает, ЛКМ ставит, колесо листает
	var clean := func():
		for q in ["build", "attack", "left_click", "throw", "switch"]:
			g.inp[q] = false
		g.inp["num"] = 0
		g.inp["wheel"] = 0
	clean.call()
	g.inp["build"] = true
	Y.input(g, 0.1)
	ok.call("B не открыла стройку", Y.building)
	clean.call()
	g.inp["num"] = 2
	Y.input(g, 0.1)
	ok.call("раздел стен", Y.chosen() == "clay_wall", Y.chosen())
	clean.call()
	g.inp["wheel"] = 1
	Y.input(g, 0.1)
	ok.call("колесо", Y.chosen() == "wood_wall", Y.chosen())
	clean.call()
	g.inp["aim"] = Y.foot(g, Vector2i(24, 2)) - Vector2(0, 24)
	g.inp["attack"] = true
	g.inp["left_click"] = true
	Y.input(g, 0.1)
	ok.call("ЛКМ не поставила", Y.whole(lot, "24,2") and not g.inp["attack"])
	clean.call()
	g.inp["throw"] = true
	Y.input(g, 0.1)
	ok.call("ПКМ не убрала", not lot["blocks"].has("24,2"))
	clean.call()
	g.inp["build"] = true
	Y.input(g, 0.1)
	clean.call()
	ok.call("B не закрыла", not Y.building)
	# ---- товар и продажа
	var s: Dictionary = lot["shop"]
	h.bag = []
	for q in 6:
		h.bag.append({"id": ["kumgan", "atlas"][q % 2], "from": ""})
	S.stow(g, lot)
	ok.call("товар на складе", s["goods"].size() == 6 and h.bag.is_empty() and S.stage(lot) == 2, s["goods"].size())
	seed(7)
	var got := 0
	for q in 6:
		got += maxi(0, S.sell(g, lot, 0))
	ok.call("выручка", got > 100 and int(s["till"]) == got and s["goods"].is_empty(), [got, s["till"]])
	# чистый товар узнать нельзя, горячий через три дня остывает
	ok.call("остыло", S.is_hot(g, {"id": "kumgan", "day": g.day_n, "hot": true}) and not S.is_hot(g, {"id": "kumgan", "day": g.day_n - 3, "hot": true}))
	# дороже — меньше славы
	s["rate"] = 2
	s["rep"] = 50.0
	s["goods"] = [S.ware(g, "atlas", false), S.ware(g, "atlas", false)]
	var dear: int = S.sell(g, lot, 0)
	ok.call("дорого роняет славу", float(s["rep"]) < 50.0 and dear > 38, [s["rep"], dear])
	s["rate"] = 1
	# ---- работник торгует, пока вора нет
	s["goods"] = []
	for q in 30:
		s["goods"].append(S.ware(g, "kumgan", false))
	s["till"] = 0
	S.now(g)
	s["man"] = S.hands(g, lot)[2]
	ok.call("поручитель", s["man"]["bond"] and S.hands(g, lot)[0]["wage"] < s["man"]["wage"])
	g.houses.leave(g, Vector2.INF, true)
	ok.call("вышел", g.town != null and not g.houses.on)
	s["t"] = S.now(g)
	s["nights"] = 0
	g.day_n += 1
	S.tick(g)
	ok.call("работник не торговал", s["goods"].size() < 30 and int(s["till"]) > 0 and not s["book"].is_empty(), [s["goods"].size(), s["till"], s["book"]])
	# без работника торговли нет
	var left: int = s["goods"].size()
	var man: Dictionary = s["man"]
	s["man"] = {}
	g.clock = 500.0
	S.tick(g)
	ok.call("лавка торгует сама", s["goods"].size() == left)
	# ---- вор-работник: крадёт в тайник, найденное возвращается
	s["man"] = man
	man["sly"] = 9.0
	ok.call("сам уже крал", int(man.get("took", 0)) <= 1, man)
	man["took"] = 0      # за прошлый день мог взять и сам: считаем с нуля
	man["stash"] = {"goods": [], "coins": 0}
	var worth: int = S.rich(lot)
	S._wage(g, lot)
	var st: Dictionary = man.get("stash", {})
	ok.call("не украл", not st.is_empty() and (st["goods"].size() > 0 or int(st["coins"]) > 0) and int(man["took"]) == 1 and S.rich(lot) < worth)
	var had: int = h.bag.size() * 30 + h.coins
	S._find(g, {"pos": h.pos, "kind": "use", "taken": false}, lot["id"])
	ok.call("тайник пуст", h.bag.size() * 30 + h.coins > had and man.has("proof"))
	h.bag = []
	S._judge(g, lot, "mercy")
	ok.call("простить", not man.has("proof") and float(man["sly"]) < 9.0 and not s["man"].is_empty())
	# слежка: от двери до тайника есть дорога
	st = man["stash"]
	st["coins"] = 50
	ok.call("тайник в квартале", S.stash_at(g, lot, d["at"]) != Vector2.INF)
	g.clock = g.DAY_END + 20.0
	h.pos = d["at"] + Vector2(0, 60)
	S.sneak = null
	S.street(g, 0.1)
	ok.call("работник не вышел", S.sneak != null)
	if S.sneak != null:
		h.pos = d["at"] + Vector2(3000, 0)
		var goal: Vector2 = S.sneak.job["goal"]
		for q in 1800:
			if S.sneak.job["step"] != "go":
				break
			S._sneak(g, S.sneak, 0.03)
		ok.call("не дошёл до тайника", S.sneak.job["step"] == "dig", [S.sneak.pos.distance_to(goal), S.sneak.job["step"]])
		S.sneak.job["t"] = 9.0
		S._sneak(g, S.sneak, 0.03)
		ok.call("тайника нет", g.props.any(func(p): return p.has("thief_stash")))
		S.sneak.gone = true
	# ---- налог и заказ
	s["due"] = 40
	s["till"] = 100
	ok.call("подать", S.pay_tax(g, lot) == "" and int(s["due"]) == 0 and int(s["till"]) == 60)
	S._order(g, lot, g.day_n)
	var o: Dictionary = s["order"]
	s["goods"].append(S.ware(g, o["id"]))
	var till: int = s["till"]
	S._deliver(g, lot)
	ok.call("заказ", s["order"].is_empty() and int(s["till"]) == till + int(o["pay"]) and int(o["pay"]) > int(g.GOODS[o["id"]]["price"]) * 2)
	# ---- разгром без хозяина: сундук спасает восемь вещей
	s["goods"] = []
	for q in 20:
		s["goods"].append(S.ware(g, "kumgan", false))
	S._loss(g, lot, "bandits", 1.0)
	ok.call("сундук не спас", s["goods"].size() >= 8 and s["goods"].size() < 20, s["goods"].size())
	ok.call("ничего не сломано", lot["blocks"].values().any(func(b): return int(b[1]) < int(B.LIST[b[0]]["hp"])))
	# ---- сохранение
	var back = JSON.parse_string(JSON.stringify(Y.data()))
	var n: int = lot["blocks"].size()
	Y.restore(back)
	lot = Y.lots[0]
	ok.call("сохранение", lot["blocks"].size() == n and lot["shop"]["goods"].size() == s["goods"].size() and not lot["shop"]["man"].is_empty(), [n, lot["blocks"].size()])
	# ---- разбой на глазах: громят, если вора не видно, и дерутся, если видно
	s = lot["shop"]
	s["raid"] = {}
	g.clock = 860.0
	s["t"] = S.now(g)
	h.hp = h.max_hp
	h.pos = d["at"]
	g.enemies = []
	g.houses.enter(g, d)
	ok.call("домой", g.houses.on)
	if g.houses.on:
		for q in lot["blocks"]:
			lot["blocks"][q][1] = int(B.LIST[lot["blocks"][q][0]]["hp"])
		Y.rebuild(g)
		S._storm(g, lot, "bandits")
		ok.call("разбойников нет", S.live_raid.get("foes", []).size() == 3)
		h.pos = Y.foot(g, Vector2i(3, 4))
		var hidden: Array = S.live_raid["foes"]
		for q in 700:
			for e in hidden:
				if e.job.has("wreck") and not e.job["wreck"].has("mad"):
					S.wreck(g, e, 0.03)
			if S.live_raid.get("broke", 0) > 0:
				break
		ok.call("не громят", int(S.live_raid.get("broke", 0)) > 0, hidden.map(func(e): return [e.pos, e.job.get("wreck", {}).get("goal", "?"), e.state]))
		var rep: float = s["rep"]
		for e in hidden:
			e.dead = true
		S.update(g, 0.03)
		ok.call("победа", S.live_raid.is_empty() and float(s["rep"]) > rep)
		# покупатели приходят ногами и уносят товар
		g.enemies = []
		g.clock = 300.0
		s["due"] = 0
		s["t"] = S.now(g)
		s["goods"] = []
		for q in 9:
			s["goods"].append(S.ware(g, "kumgan", false))
		s["man"] = {}
		s["rate"] = 0
		var sold := false
		for q in 1800:
			S.update(g, 0.03)
			for e in S.walkers:
				S._shopper(g, e, 0.03)
			if s["goods"].size() < 8:
				sold = true
				break
		ok.call("покупатели не дошли", sold, [S.walkers.size(), S.walkers.map(func(e): return [e.job["step"], e.pos])])
		Y.down(g)
		ok.call("в погреб", g.mode != "play", g.mode)
	Y.restore(null)
	S.walkers = []
	S.live_raid = {}
	return "yard ok=%s %s" % [str(bad.is_empty()), " | ".join(bad)]
