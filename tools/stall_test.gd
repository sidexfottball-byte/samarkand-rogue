extends RefCounted
# Продажа только в своей лавке и дешёвый лоток (market.gd): --scn --district=city --only=stall_test
static func run(g) -> String:
	var bad := []
	var ok := func(what: String, good: bool, got = "") -> void:
		if not good:
			bad.append("%s %s" % [what, str(got)])
	var Y = g.Yard
	var M = Y.Market
	var S = g.Shop
	var E = Y.Estate
	Y.fresh()
	g.save_path = "user://stall_test.json"
	g.city_on = true
	g.dest = "home"
	g.day_n = 5
	g.daytime = true
	g.clock = 200.0
	g.jail = null
	g.pen = [{"kind": "camel", "owner": "Караванщик", "hid": -1}]
	g._new_run()
	g.mode = "play"
	g.enemies = []
	g.hero.pets = []
	g.hero.coins = 0
	g.bank = 0
	# ---- без лавки: ни осла, ни вещей
	ok.call("зверь без лавки", not g._pen_sell(0) and g.pen.size() == 1 and g.bank == 0)
	g.hero.bag = [{"id": "atlas", "from": ""}, {"id": "lagan", "from": ""}]
	M.home(g)
	ok.call("ждут дома", M.wait.size() == 2 and g.hero.bag.is_empty() and g.bank == 0 and g.hero.coins == 0)
	g._save()
	M.fresh()
	g._apply_save(JSON.parse_string(FileAccess.get_file_as_string(g.save_path)))
	ok.call("сохранение помнит", M.wait.size() == 2 and M.wait[0]["id"] == "atlas", M.wait)
	M.restore("мусор")
	ok.call("старое сохранение", M.wait.is_empty())
	M.wait = [S.ware(g, "atlas"), S.ware(g, "lagan")]
	# ---- лоток
	ok.call("дешёвый", M.cheapest() == 150 and Y.PRICE.keys().all(func(c): return M.cost(c) < Y.cost(c) / 3), M.cheapest())
	var d: Dictionary = g.houses.doors.filter(func(q): return q["kind"] == "mine")[0]
	g.hero.pos = d["at"]
	g.bank = M.cost(d["cell"]) - 1
	ok.call("в долг", Y._buy(g, d, true) != "" and Y.lots.is_empty())
	g.bank = M.cost(d["cell"])
	g.Way.pin = {}
	M.led = null
	M.lead(g)
	ok.call("стрелка", g.Way.pin.get("key", "") == "stall", g.Way.pin)
	g.Way.pin = {}
	Y.offer(g, d)
	ok.call("маклер предлагает лоток", String(g.Talk.on["opts"][0]["t"]).begins_with("Поставить лоток") and g.Talk.on["opts"].size() == 3, g.Talk.on["opts"].size())
	g.Talk.close()
	ok.call("купил", Y._buy(g, d, true) == "" and g.bank == 0 and Y.lots.size() == 1)
	var lot: Dictionary = Y.lots[0]
	ok.call("вещи приехали", M.wait.is_empty() and lot["shop"]["goods"].size() == 2 and S.stage(lot) == 2 and S.slots(lot) == 4, S.slots(lot))
	ok.call("переезд не выгоден", M.worth(lot) / 2 < M.cost(d["cell"]))
	# ---- продажа через лоток
	var till: int = lot["shop"]["till"]
	ok.call("зверь через лавку", g._pen_sell(0) and g.pen.is_empty() and int(lot["shop"]["till"]) == till + int(g.ANIMALS["camel"]["price"]) and g.bank == 0, lot["shop"]["till"])
	g.houses.enter(g, d)
	ok.call("вошёл", g.houses.on and Y.here(g) == lot)
	if not g.houses.on:
		return "stall ok=false " + " | ".join(bad)
	ok.call("к прилавку пройти", S._front(g, lot) != Vector2.INF)
	lot["shop"]["goods"][0]["hot"] = false      # краденое могут узнать, это дело случая
	ok.call("покупают", S.sell(g, lot, 0) > 0)
	# ---- сохранение и перестройка в настоящую лавку
	var back: Dictionary = Y.clean(JSON.parse_string(JSON.stringify(lot)))
	ok.call("лоток в сохранении", back["stall"] and int(back["lvl"]) == 0 and back["blocks"].size() == lot["blocks"].size())
	ok.call("старый двор без лотка", not Y.clean(Y.ready(Y.make("t", "home")))["stall"])
	ok.call("строитель зовёт", E.shop_next(lot) == "shop")
	ok.call("большую рано", E.early(lot, "house") != "" and E.early(lot, "shop") == "")
	var had: int = lot["shop"]["goods"].size()
	E.set_up(g, lot, "shop")
	ok.call("стала лавкой", int(lot["lvl"]) == 1 and not lot["stall"] and Y.has(lot, "door") and Y.has(lot, "till") and Y.has(lot, "sign") and S.slots(lot) == 8 and lot["shop"]["goods"].size() == had, [lot["lvl"], S.slots(lot)])
	ok.call("дальше большая", E.early(lot, "house") == "")
	Y.rebuild(g)
	ok.call("проход есть", S._front(g, lot) != Vector2.INF)
	g.houses.reset()
	Y.fresh()
	g.pen = []
	return "stall ok=%s %s" % [str(bad.is_empty()), " | ".join(bad.slice(0, 8))]