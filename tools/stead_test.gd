extends RefCounted
# Хозяйство на своём участке: кузница, кухня, огород, загон, полки трофеев. Логово при этом закрытое: одна комната.
static func run(g) -> String:
	var bad := []
	var ok := func(what: String, good: bool, more = "") -> void:
		if not good:
			bad.append("%s %s" % [what, str(more)])
	var Y = g.Yard
	var S = g.Stead
	var B = g.pause.Bench
	Y.restore(null)
	g.save_path = "user://stead_test.json"
	g.city_on = true
	g.dest = "home"
	g.day_n = 5
	g.garden_day = 5
	g.daytime = true
	g.clock = 300.0
	g.jail = null


	g.pen = []
	g.pantry = []

	g.kits_own = ["dagger"]
	g._new_run()
	g.mode = "play"
	var h = g.hero
	h.pets = []
	h.inv = []
	g.enemies = []
	g.bank = 1000
	var d: Dictionary = g.houses.doors.filter(func(q): return q["kind"] == "mine")[0]
	h.pos = d["at"]
	Y.lots.append(Y.make(d["id"], d["cell"], g.net.yard.me()))
	Y.lots[-1]["land"] = Y.Land.OLD.duplicate()
	g.houses.enter(g, d)
	var lot: Dictionary = Y.here(g)
	if lot.is_empty():
		return "stead ok=false не вошёл"
	for r in Y.res:
		Y.res[r] = 300
	g.smithy.iron = 60
	ok.call("у бедняка нет загона", g._pen_cap() == 1)
	for q in [["smithy", 5, 3], ["kitchen", 12, 3], ["garden", 3, 9], ["pen", 20, 9], ["trophy", 17, 2], ["trophy", 18, 2]]:
		ok.call("поставить " + q[0], Y.put(g, lot, Vector2i(q[1], q[2]), q[0]))
	ok.call("все детали на месте", ["horn", "anvil", "kazan", "tandir", "larder", "bed", "trough", "trophy"].all(func(id): return S.has(g, id)) and S.count(g, "bed") == 6)
	ok.call("вторая кормушка", not Y.put(g, lot, Vector2i(2, 13), "trough"))
	ok.call("загон на четверых", g._pen_cap() == 4)
	var clean := func():
		for k in ["interact", "attack", "left_click", "throw", "steal2", "cover", "build"]:
			g.inp[k] = false
		g.inp["move"] = Vector2.ZERO
		h.ride = null
	# подойти к детали и посмотреть, что под рукой
	var by := func(id: String, off := Vector2(0, 22), n := 0) -> Dictionary:
		var ks: Array = lot["blocks"].keys().filter(func(k): return lot["blocks"][k][0] == id)
		h.pos = Y.foot(g, Y.cell(ks[n])) + off
		clean.call()
		S.input(g, 0.016)
		return S.near
	var press := func(k: String) -> void:
		clean.call()
		if k == "interact":
			S.input(g, 0.016)
			g._interact()
		else:
			g.inp[k] = true
			S.input(g, 0.016)
		clean.call()
	# ---- кузница
	var o: Dictionary = by.call("anvil")
	ok.call("наковальня под рукой", o.get("kind", "") == "anvil", o.get("kind", ""))
	ok.call("подсказка у игры своя", g._interact_target().get("type", "") == "use")
	var iron: int = g.smithy.iron
	press.call("interact")
	ok.call("наковальня открыла сетку", g.pause.open == "craft" and B.lay(g, "my_pchak") and B.take(g) and g.pause.open == "")
	ok.call("ковка пошла", not g.smithy.work.is_empty())
	var made: String = g.smithy.work.get("id", "")
	for k in 4:
		if not g.smithy.work.is_empty():
			g.smithy.work["ring"] = g.smithy.RING + 0.1
			g.inp["interact"] = true
			S.input(g, 0.001)
	ok.call("сковал", made != "" and made in g.kits_own and g.smithy.iron < iron and g.kit == made, made)
	by.call("anvil")
	press.call("interact")
	B.lay(g, "my_axe")
	B.take(g)
	g.inp["move"] = Vector2.LEFT
	S.input(g, 0.016)
	ok.call("отошёл от наковальни", g.smithy.work.is_empty())
	h.inv = [{"k": "weapon", "id": "scatter"}]
	iron = g.smithy.iron
	o = by.call("horn")
	ok.call("горн", o.get("kind", "") == "melt", o.get("kind", ""))
	press.call("interact")
	ok.call("чужое не переплавить", not B.lay(g, "j:0") and g.smithy.iron == iron and h.inv.size() == 1)
	B.close_up()
	g.pause.open = ""
	h.inv = []
	# ---- кухня
	g.larder = {}
	for id in g.den.RECIPES["plov"]["need"]:
		g.larder[id] = 3
	o = by.call("kazan")
	ok.call("казан", o.get("kind", "") == "kazan", o)
	press.call("interact")
	ok.call("казан открыл сетку", g.pause.open == "craft" and B.lay(g, "plov") and B.take(g) and g.pause.open == "")
	ok.call("варит", not g.den.cook.is_empty())
	for k in 3:
		if not g.den.cook.is_empty():
			g.den.cook["pos"] = g.den.cook["zone"]
			g.inp["interact"] = true
			S.input(g, 0.0)
	ok.call("плов готов", h.inv.filter(func(q): return q.get("id", "") == "plov").size() == 2, h.inv.size())
	ok.call("тандыр", by.call("tandir").get("kind", "") == "tandir")
	# ---- огород: платим из сумки, когда тайник пуст
	g.bank = 0
	h.coins = 20
	g.seed_pick = "sabzi"
	var sown := func() -> Array: return S.beds(g).filter(func(b): return b["crop"] != "")
	o = by.call("bed", Vector2(0, -12))
	ok.call("грядка", o.get("kind", "") == "bed_plot", o.get("kind", ""))
	press.call("interact")
	ok.call("посадил", sown.call().size() == 1 and sown.call()[0]["crop"] == "sabzi" and h.coins == 17 and g.bank == 0, [h.coins, g.bank])
	press.call("interact")
	ok.call("второй раз денег не берёт", h.coins == 17 and g.bank == 0, [h.coins, g.bank])
	for k in 2:
		sown.call()[0]["watered"] = g.day_n
		g.day_n += 1
		g._garden_sync()
	by.call("bed", Vector2(0, -12))
	ok.call("созрело", g._bed_state(sown.call()[0]) == "ripe", S.beds(g))
	press.call("interact")
	ok.call("собрал", g.pantry.size() == 1 and sown.call().is_empty())
	g.hunger = 30.0
	ok.call("ларь", by.call("larder").get("kind", "") == "larder")
	press.call("interact")
	ok.call("поел из запасов", g.pantry.is_empty() and g.hunger > 50.0, g.hunger)
	# ---- загон
	g.bank = 0
	h.coins = 500
	g.den.pet_pick = 0
	o = by.call("trough", Vector2(0, 14))
	ok.call("кормушка", o.get("kind", "") == "trough", o.get("kind", ""))
	press.call("interact")
	ok.call("купил щенка", g.pen.size() == 1 and h.coins == 440, [g.pen.size(), h.coins])
	var at: Vector2 = S.animal_at(g, lot, lot["blocks"].keys().filter(func(k): return lot["blocks"][k][0] == "trough")[0], 0)
	h.pos = at
	clean.call()
	S.input(g, 0.016)
	ok.call("щенок под рукой", S.near.get("kind", "") == "animal", S.near.get("kind", ""))
	S.near["alt_act"].call()
	S._follow(g)
	ok.call("пошёл за вором", h.pets.size() + g.pen.size() == 1, [h.pets.size(), g.pen.size()])
	by.call("trough", Vector2(0, 14))
	press.call("interact")
	ok.call("вернулся в загон", h.pets.is_empty() and g.pen.size() == 1, [h.pets, g.pen, S.near.get("verb", "")])
	g.pen.append({"kind": "cat", "owner": "", "hid": -1, "lv": 1, "own": true, "with": false})
	var tk: String = lot["blocks"].keys().filter(func(k): return lot["blocks"][k][0] == "trough")[0]
	ok.call("загон со зверями не разобрать", not Y.take(g, lot, Y.cell(tk)))
	# ---- трофеи
	g.museum.state = {}
	h.bag = [{"id": "star_vase", "from": ""}]
	g.museum.keep(g)
	ok.call("редкость ждёт полку", g.museum.state.get("star_vase", 0) == 1 and h.bag.is_empty())
	ok.call("добытое на первой полке", S.shelf(g, 0)[0][0] == "star_vase" and S.shelf(g, 1).size() == 3)
	o = by.call("trophy", Vector2(-14, 10))
	ok.call("полка", o.get("kind", "") == "exhibit" and o.get("id", "") == "star_vase", o.get("id", ""))
	press.call("interact")
	ok.call("выставил", g.museum.shown() == 1)
	# ---- дом: стойки, стол мастера, кровать, ковёр, украденная мебель
	for r in Y.res:
		Y.res[r] = 300
	h.coins = 900
	g.bank = 0
	g.up = {}
	for q in [["rack", 2, 1], ["armor", 2, 4], ["master", 11, 8], ["tahta", 7, 9], ["kovyor", 9, 12]]:
		ok.call("поставить " + q[0], Y.put(g, lot, Vector2i(q[1], q[2]), q[0]))
	ok.call("ковёр греет сердце", g._has_furn("kovyor") and g._has_furn("tahta") and not g._has_furn("sunduk"))
	var cap: int = g._bank_cap()
	g.furn_stock = {"sunduk": 1}
	var money: int = h.coins
	ok.call("украденный сундук даром", Y.put(g, lot, Vector2i(11, 12), "sunduk") and h.coins == money and g._bank_cap() > cap and Y.stock(g, "sunduk") == 0)
	ok.call("убрал в запас, а не в монеты", Y.take(g, lot, Vector2i(11, 12)) and h.coins == money and Y.stock(g, "sunduk") == 1)
	Y.crates = {"horn": 1}
	var brick: int = Y.res["brick"]
	ok.call("вещь из старого логова даром", Y.put(g, lot, Vector2i(13, 12), "horn") and Y.res["brick"] == brick and Y.stock(g, "horn") == 0)
	g.den.rack_pick = 0
	for n in 30:
		o = by.call("rack", Vector2(0, 14))
		if int(o.get("price", -1)) > 0:
			break
		press.call("throw")
	ok.call("на стойке есть что купить", o.get("kind", "") == "kit" and int(o["price"]) > 0, o.get("kind", ""))
	var wish: String = o["id"]
	press.call("interact")
	ok.call("купил оружие", wish in g.kits_own and g.kit == wish and h.coins == money - int(o["price"]), [h.coins, money])
	ok.call("стойка с одеждой", by.call("armor", Vector2(0, 14)).get("kind", "") == "cloth")
	g.Talents.points = 1
	o = by.call("master", Vector2(0, 14))
	var life: int = h.max_hp
	press.call("interact")
	ok.call("стол мастера открыл древо", g.pause.open == "tree")
	g.Skills.frame(g, g.Skills.spot(g.Skills.of("hp")), true, 0.1)
	g.pause.open = ""
	ok.call("стол мастера дал сердце сразу", o.get("kind", "") == "upgrade" and g._up("hp") == 1 and h.max_hp == life + 1, [o.get("kind", ""), h.max_hp, life])
	var dawn: int = g.day_n
	var was: bool = g._clock_is_day()
	by.call("tahta", Vector2(0, 14))
	press.call("interact")
	ok.call("выспался дома", g._clock_is_day() != was and g.rested and g.day_n >= dawn, [g.clock, g.rested])
	for n in 30:
		g._process(0.03)
	ok.call("после сна всё на месте", g.houses.on and g.mode == "play" and not h.dead)
	# ---- сохранение и письмо другу
	g.bank = 100
	h.coins = 100
	by.call("bed", Vector2(0, -12))
	press.call("interact")
	var back: Dictionary = Y.clean(JSON.parse_string(JSON.stringify(lot)))
	ok.call("грядки в сохранении", back["beds"].values().filter(func(b): return b["crop"] != "").size() == 1 and back["blocks"].size() == lot["blocks"].size(), back["beds"])
	ok.call("битая грядка", S.clean_bed({"crop": "дракон"})["crop"] == "" and S.clean_bed(5)["crop"] == "")
	ok.call("разобрал грядку", Y.take(g, lot, Y.cell(lot["beds"].keys()[0])))
	# ---- снаружи хозяйство рук не держит
	g.houses.leave(g, Vector2.INF, true)
	S.input(g, 0.016)
	ok.call("на улице пусто", S.near.is_empty() and S.target(g).is_empty())
	# ---- город: Салим со стойками на Базаре, писец на Регистане
	var M = g.Masters
	var visit := func(id: String) -> bool:
		g.enemies = []
		h.pos = (g.town.cell_off(M.LIST[id]["cell"]) + M.LIST[id]["at"]) * 48.0 + Vector2(0, 52)
		for n in 60:
			g.town.stream(g, 0.1)
		g.enemies = g.enemies.filter(func(e): return e.job.has("master"))
		clean.call()
		S.input(g, 0.016)
		return g._interact_target().get("label", "").begins_with(M.LIST[id]["name"])
	ok.call("Салим на Базаре", visit.call("salim"), g._interact_target().get("label", ""))
	g._interact()
	ok.call("разговор с Салимом", g.Talk.on != null)
	g.Talk.close()
	g.streets.job = -1
	M._order(g)
	ok.call("дал заказ", g.streets.job == 0)
	h.coins = 100
	g.bank = 0
	var planks: int = Y.res["wood"]
	M._buy(g, M.Works.WARES[0])
	ok.call("купил доски", Y.res["wood"] == planks + 5 and h.coins == 100 - int(M.Works.WARES[0][2]) and g.bank == 0, [h.coins, g.bank])
	h.pos = (g.town.cell_off("bazaar") + M.POSTS[0][2]) * 48.0 + Vector2(0, 30)
	S.input(g, 0.016)
	ok.call("стойка с оружием на Базаре", S.near.get("kind", "") == "kit", S.near.get("kind", ""))
	ok.call("писец на Регистане", visit.call("domla"), g._interact_target().get("label", ""))
	g.blades_own = {"blade_sabre": {"days": -1, "read": false}}
	h.coins = 200
	M._domla(g)["opts"][0]["act"].call()
	ok.call("писец взялся читать", int(g.blades_own["blade_sabre"]["days"]) > 0 and h.coins == 200 - g.SCRIBE_COST and g.bank == 0, [g.blades_own, h.coins])
	return "stead ok=%s %s" % [bad.is_empty(), " | ".join(bad)]
