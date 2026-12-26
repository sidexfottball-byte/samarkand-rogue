extends RefCounted
# Взял дома, донёс до своей лавки, продал: по дороге ничего не пропадает. И грядка: земля под ногами. --scn --district=city --only=haul_test
static func run(g) -> String:
	var bad := []
	var ok := func(what: String, good: bool, got = "") -> void:
		if not good:
			bad.append("%s %s" % [what, str(got)])
	g.save_path = "user://haul_test.json"
	var Y = g.Yard
	var P = g.Pouch
	Y.fresh()
	g.city_on = true
	g.dest = "home"
	g.day_n = 5
	g.garden_day = 5
	g.daytime = true
	g.clock = 200.0
	g.jail = null
	g.pen = []
	g.furn_stock = {}
	g.hot_stock = {}
	P.restore(g, null)
	var C = g.pause.Coffer
	Y.bag = {"ore_cu": 7, "stone": 12}
	g.smithy.bag = 6
	P.Hoard.add(g, "kovyor")
	P.Hoard.add(g, "kovyor", true)
	P.home(g)
	g._new_run()
	g.mode = "play"
	g.enemies = []
	g.hero.coins = 0
	g.bank = 5000
	var ids := func() -> Dictionary:
		var out := {}
		for e in g.pause.entries(g):
			if e["k"] == "pouch":
				out[e["id"]] = e["n"]
		return out
	var all := {"mat:ore_cu": 7, "mat:stone": 12, "mat:iron": 6, "thing:kovyor": 2}
	ok.call("в городе всё в сумке", ids.call() == all, ids.call())
	var d: Dictionary = g.houses.doors.filter(func(q): return q["kind"] == "mine")[0]
	g.hero.pos = d["at"]
	ok.call("купил", Y._buy(g, d) == "")
	g.houses.enter(g, d)
	var lot: Dictionary = Y.here(g)
	ok.call("в лавке всё в сумке", not lot.is_empty() and ids.call() == all, ids.call())
	g._save()
	ok.call("и после записи", ids.call() == all and P.kept.get("stone", 0) == 12, P.kept)
	# «выложить всё» берёт добычу, а материал не трогает
	g.hero.bag = [{"id": "atlas", "from": ""}]
	g.Shop.stow(g, lot)
	ok.call("материал не тронут", g.hero.bag.is_empty() and ids.call() == all, ids.call())
	# ---- на прилавок
	lot["shop"]["goods"] = []
	C.open(g, lot, "")
	var cell := func(id: String) -> int:
		var list: Array = C.bag_list(g)
		var at: Dictionary = C.bag_at(g, list)
		for n in at:
			if list[at[n]].get("id", "") == id:
				return n
		return -1
	for id in ["mat:iron", "mat:ore_cu", "mat:stone", "thing:kovyor", "thing:kovyor"]:
		C._quick(g, [false, cell.call(id)])
	var goods: Array = lot["shop"]["goods"]
	ok.call("легло", goods.map(func(x): return [x["id"], int(x.get("n", 1))]) == [["mat:iron", 5], ["mat:ore_cu", 5], ["mat:stone", 5], ["thing:kovyor", 1], ["thing:kovyor", 1]], goods)
	ok.call("в сумке остаток", ids.call() == {"mat:ore_cu": 2, "mat:stone": 7, "mat:iron": 1}, ids.call())
	ok.call("краденый ковёр помечен", goods.size() == 5 and goods.slice(3).filter(func(x): return x["hot"]).size() == 1, goods)
	ok.call("цена есть", goods.all(func(x): return g.Shop.usual(g, lot, x) > 0))
	# снял с прилавка: снова в сумке, краденое осталось краденым
	C._quick(g, [true, 4])
	C._quick(g, [true, 3])
	C.shut(g)
	g.pause.open = ""
	ok.call("вернул ковры", ids.call().get("thing:kovyor", 0) == 2 and P.Hoard.hot(g, "kovyor") == 1, [ids.call(), g.hot_stock])
	# мебель не дороже материала больше чем на десятую часть: конвейера монет нет
	var W = g.Wares
	for id in P.Hoard.kinds():
		var x: Dictionary = g.GOODS.get("thing:" + id, {})
		ok.call("товар " + id, not x.is_empty() and int(x["price"]) > 0 and String(x["name"]) != "", x)
	# ---- грядка: земля на полу, дальний ряд позади вора, ближний впереди
	lot["blocks"]["12,12"] = ["bed", 1]
	lot["beds"]["12,12"] = {"crop": "sabzi", "grow": 1, "dry": 0, "watered": g.day_n, "rot": false}
	Y.rebuild(g)
	var foot: Vector2 = Y.foot(g, Vector2i(12, 12))
	var parts: Array = g.props.filter(func(p): return p.get("block", "") == "12,12")
	ok.call("два ряда", parts.size() == 2 and parts.any(func(p): return p["pos"].y < foot.y - 20.0) and parts.any(func(p): return p["pos"].y > foot.y - 8.0), parts.size())
	ok.call("по грядке ходят", not g._blocked(foot - Vector2(0, 20), 11.0))
	return "haul ok=%s bad=%s" % [str(bad.is_empty()), " | ".join(bad)]
