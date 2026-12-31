extends RefCounted
# Логово: новая мебель, большие ковры, вещи на стену, перестановка любой вещи и новые комнаты по одной.
static func run(g) -> String:
	var bad := []
	var ok := func(what: String, good: bool, more = "") -> void:
		if not good:
			bad.append("%s %s" % [what, str(more)])
	var Y = g.Yard
	var U = Y.Burrow
	var H = U.Furnish
	var W = U.Rooms
	var den = g.den
	g.save_path = "user://furnish_test.json"
	g.city_on = true
	g.jail = null
	g.pen = []
	g.furn_stock = {}
	Y.restore(null)
	U.furnish(g)
	g._enter_lair()
	g.scene = null
	g.inspect = null
	g.jail = null
	den.crawl = 0.0
	var clean := func():
		for k in ["interact", "attack", "left_click", "throw", "steal2", "cover", "build", "switch", "bite", "map"]:
			g.inp[k] = false
		g.inp["move"] = Vector2.ZERO
		g.inp["num"] = 0
		g.inp["wheel"] = 0
	clean.call()
	var step := func(n := 1) -> void:
		for i in n:
			den.update(g, 0.05)
	# ---- список: у каждой вещи есть имя, цена, картинка и место в стройке
	var shown := []
	for t in H.TABS:
		ok.call("вкладка влезает " + t[0], t[1].size() <= 11 or t[0] in ["Хозяйство", "Полы", "Механизмы"], t[1].size())
		for id in t[1]:
			shown.append(id)
			ok.call("есть " + id, U.B.LIST.has(id) or U.B.FLOORS.has(id))
			ok.call("картинка " + id, U.B.tex(("floor:" if U.B.FLOORS.has(id) else ("face:" if id.ends_with("_wall") else ("door:shut" if id == "door" else ""))) + (id if id != "door" else "")) != null)
	for id in H.LIST.keys() + H.FLOORS.keys():
		ok.call("в стройке " + id, shown.count(id) == 1)
	ok.call("вкладок не больше девяти", H.TABS.size() <= 9)
	ok.call("новой мебели много", H.LIST.size() >= 30, H.LIST.size())
	# ---- поставить каждую вещь
	for r in Y.res:
		Y.res[r] = 500
	g.smithy.iron = 60
	g.bank = 1500
	den.pos = U.foot(Vector2i(6, 6)) - Vector2(0, 14)
	var lot: Dictionary = Y.here(g)
	for id in H.LIST:
		ok.call("не купить " + id, not Y.put(g, lot, Vector2i(8, -1) if H.LIST[id].has("hang") else Vector2i(1, 5), id) or Y.stock(g, id) < 0)
		Y.crates[id] = 1
		var c := Vector2i(8, -1) if H.LIST[id].has("hang") else Vector2i(1, 5)
		ok.call("ставится " + id, Y.put(g, lot, c, id), lot["blocks"].get(U.key(c)))
		ok.call("ломается " + id, Y.take(g, lot, c) and not lot["blocks"].has(U.key(c)))
	# ---- ковёр: большой, у стены сдвигается, а не лезет под неё
	ok.call("ковёр пять на три", H.spread(Vector2i(5, 4), [5, 3]) == Rect2i(3, 3, 5, 3), H.spread(Vector2i(5, 4), [5, 3]))
	var side: Rect2i = H.spread(Vector2i(0, 0), [5, 3])
	ok.call("у стены весь на полу", side.size == Vector2i(5, 3) and side.position == Vector2i(0, 0), side)
	ok.call("на ковре стоит мебель", Y.put(g, lot, Vector2i(3, 6), "rug_medal") and Y.put(g, lot, Vector2i(4, 6), "stool"))
	ok.call("ковёр разложен", U.carpets.size() == 1 and U.carpets[0][1].size == Vector2i(5, 3), U.carpets)
	# ---- на стену только там, где стена
	ok.call("в пол целишься, висит на стене", H.snap(Vector2i(1, 0), "suz_red") == Vector2i(1, -1) and H.snap(Vector2i(1, -2), "suz_red") == Vector2i(1, -1))
	ok.call("посреди комнаты не висит", not Y.put(g, lot, Vector2i(4, 5), "suz_red"))
	ok.call("на туннель не вешают", not Y.put(g, lot, Vector2i(6, 0), "suz_red"))
	ok.call("сюзане висит", Y.put(g, lot, Vector2i(1, 0), "suz_red") and lot["blocks"]["1,-1"][0] == "suz_red" and lot["blocks"]["0,0"][0] == "rack")
	# ---- перестановка мышью: стойка с оружием, полный сундук, картина
	Y.put(g, lot, Vector2i(0, 4), "chest_blue")
	lot["boxes"]["0,4"] = {"0": {"k": "food", "id": "non", "list": [{"k": "food", "id": "non", "bad": false}]}}
	var hand := func(c: Vector2i, key := "left_click") -> void:
		U.aim = U.box(c).get_center()
		clean.call()
		g.inp["attack"] = key == "left_click"
		g.inp[key] = true
		step.call()
		clean.call()
		step.call(6)
	g.inp["build"] = true
	step.call()
	clean.call()
	var coins: int = g.bank
	hand.call(Vector2i(0, 0))
	ok.call("взял стойку", H.holding() == "rack" and lot["blocks"].has("0,0"), H.carry)
	hand.call(Vector2i(4, 6))
	ok.call("на табурет не ставится", H.holding() == "rack")
	hand.call(Vector2i(8, 6))
	ok.call("стойка переехала", H.carry == "" and lot["blocks"].get("8,6", [""])[0] == "rack" and not lot["blocks"].has("0,0"), H.carry)
	hand.call(Vector2i(0, 4))
	hand.call(Vector2i(10, 5))
	ok.call("сундук с вещами", lot["blocks"].get("10,5", [""])[0] == "chest_blue" and lot["boxes"].has("10,5") and not lot["boxes"].has("0,4"), lot["boxes"].keys())
	hand.call(Vector2i(1, -1))
	hand.call(Vector2i(10, 0))
	ok.call("сюзане перевесил", lot["blocks"].get("10,-1", [""])[0] == "suz_red", H.carry)
	hand.call(Vector2i(2, 0))
	hand.call(Vector2i(4, 1), "throw")
	ok.call("ПКМ возвращает", H.carry == "" and lot["blocks"]["2,0"][0] == "armor")
	# ---- первые вещи тоже двигаются: сундучок, чучело, ковёр с тайником
	var trunk: Vector2 = den.objects(g)[2]["pos"]
	hand.call(Vector2i(8, 2))
	ok.call("взял сундучок", H.carry == "@trunk", H.carry)
	hand.call(Vector2i(8, 3))
	ok.call("сундучок переехал", den.objects(g)[2]["pos"] == trunk + Vector2(0, 48) and H.carry == "", den.objects(g)[2]["pos"])
	hand.call(Vector2i(3, 3))
	hand.call(Vector2i(6, 1))
	ok.call("тайник на туннель не кладут", H.carry == "@rug", H.carry)
	hand.call(Vector2i(4, 1), "throw")
	hand.call(Vector2i(8, 6), "throw")
	ok.call("ПКМ ломает", not lot["blocks"].has("8,6"))
	ok.call("переставлять даром", g.bank == coins, [g.bank, coins])
	g.inp["build"] = true
	step.call()
	clean.call()
	ok.call("стройка закрыта", not Y.building)
	U.aim = Vector2(-9000, -9000)
	# ---- комнаты по одной
	g.bank = 100
	var d: Dictionary = W.door(g)
	ok.call("первая спальня", d.get("price", 0) == 200 and String(d["verb"]).contains("спальня"), d)
	ok.call("без монет закрыта", not W.open(g) and g.bank == 100)
	den.pos = d["pos"] + Vector2(0, -30)
	step.call()
	ok.call("лаз под рукой", g.Stead.near.get("kind", "") == "room", g.Stead.near.get("kind", ""))
	g.bank = 5000
	g.inp["interact"] = true
	step.call()
	clean.call()
	ok.call("открыл E", W.done("bed") and g.bank == 4800, g.bank)
	ok.call("всё ещё не копал", U.untouched())
	# порядок любой: сокровищница раньше гостиной, а сад только через спальню
	ok.call("видно лазы", W.doors(g).map(func(q): return q["id"]) == ["guest", "vault", "garden", "bath", "machine", "trophies"], W.doors(g).map(func(q): return q["id"]))
	ok.call("открыл вперёд очереди", W.open(g, "vault") and W.done("vault") and not W.done("guest"))
	g.bank = 9000
	for r in W.LIST:
		if not W.done(r["id"]):
			ok.call("очередь " + r["id"], W.next()["id"] == r["id"] and not W.door(g).is_empty() and W.open(g))
	ok.call("все десять", W.next().is_empty() and W.door(g).is_empty() and W.things().size() == 9, W.things().size())
	for r in W.LIST:
		for q in r["in"]:
			ok.call("стоит %s %s" % [r["id"], q[0]], lot["blocks"].get(U.key(Vector2i(q[1], q[2])), [""])[0] == q[0], lot["blocks"].get(U.key(Vector2i(q[1], q[2]))))
	# пройти пешком из кухни в спальню и дальше в сад
	den.pos = U.foot(Vector2i(-6, 4)) + Vector2(24, -14)
	g.inp["move"] = Vector2.DOWN
	step.call(40)
	clean.call()
	ok.call("под аркой проходит", U.at(den.pos).y >= 9, U.at(den.pos))
	# ---- сохранение и битые данные
	var many: int = lot["blocks"].size()
	U.restore(JSON.parse_string(JSON.stringify(U.data())))
	ok.call("сохранилось", U.lot["blocks"].size() == many and U.lot["rooms"].size() == W.LIST.size() and H.shift("trunk") == Vector2i(0, 1) and U.lot["boxes"].has("10,5"), [U.lot["blocks"].size(), many, U.lot["spots"]])
	U.restore({"rooms": ["bed", "дворец", 4], "spots": {"trunk": [90, 0], "rug": "x", "lessons": [0]}, "blocks": {"4,4": ["suz_red", 1], "6,-1": ["mask", 1]}})
	ok.call("битое отброшено", U.lot["rooms"] == ["bed"] and U.lot["spots"].is_empty() and U.lot["blocks"].is_empty(), [U.lot["rooms"], U.lot["spots"], U.lot["blocks"]])
	# стену под картиной срыли: картина в запасе
	Y.restore(null)
	U.lot["blocks"]["1,-1"] = ["mask", 1]
	U.dig(g, Vector2i(1, -1))
	ok.call("картина в запас", int(Y.crates.get("mask", 0)) == 1 and not U.lot["blocks"].has("1,-1"))
	U.aim = Vector2.INF
	Y.building = false
	Y.restore(null)
	return "furnish ok=%s %s" % [bad.is_empty(), " | ".join(bad)]
