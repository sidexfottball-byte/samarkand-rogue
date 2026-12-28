extends RefCounted
# Сундук со своими ячейками и прилавок со своими ценами: --scn --district=city --only=coffer_test
const City := preload("res://tools/city_test.gd")
static var g
static var B
static var K := ""


static func _ok(n: String, yes: bool, more = "") -> void:
	City._say(n, yes, str(more))


static func run(game) -> String:
	g = game
	City.g = g
	City.bad = []
	B = g.pause.Coffer
	_all()
	g.pause.open = ""
	B.lot = {}
	return "coffer ok=%s bad=%s" % [City.bad.is_empty(), " | ".join(City.bad)]


static func _at(top: bool, i: int) -> Vector2:
	return B.box_of(top, i).get_center()


static func _click(p: Vector2, ev := {}) -> void:
	var e := {"press": true}
	e.merge(ev)
	B.frame(g, p, e)
	B.frame(g, p, {"release": true})


static func _right(p: Vector2) -> void:
	B.frame(g, p, {"right": true})


static func _drag(a: Vector2, b: Vector2) -> void:
	B.frame(g, a, {"press": true})
	B.frame(g, b, {"release": true})


static func _total() -> int:
	var n: int = g.hero.bag.size() + g.hero.inv.size() + B.held.get("list", []).size()
	if not B.lot.is_empty() and not B.shop:
		for p in B.lot["boxes"][B.at].values():
			n += p["list"].size()
	return n


static func _find(id: String) -> int:
	var list: Array = B.bag_list(g)
	var at: Dictionary = B.bag_at(g, list)
	for n in at:
		if list[at[n]].get("good", list[at[n]].get("ref", {}).get("id", "")) == id:
			return n
	return -1


static func _all() -> void:
	City._fresh("home")
	g.tutor.finish(g)
	var Y = g.Yard
	Y.fresh()
	var lot: Dictionary = Y.make("t", "home", g.net.yard.me())
	Y.lots.append(lot)
	var q: Vector2i = Vector2i(8, 12)
	K = Y.key(q)
	lot["blocks"] = {K: ["chest", 4], Y.key(q + Vector2i(2, 0)): ["counter", 2], Y.key(q + Vector2i(3, 0)): ["counter", 2]}
	g.hero.bag = []
	g.hero.inv = []
	for id in ["kumgan", "kumgan", "kumgan", "atlas", "cl_watch"]:
		g.hero.bag.append({"id": id, "from": ""})
	g.hero.inv.append({"k": "weapon", "id": "mace", "dur": 7, "max": 12, "src": ""})
	g.hero.inv.append({"k": "food", "id": "non", "bad": false})
	B.open(g, lot, K)
	var all := _total()
	# перетащил стопку в середину сундука
	_drag(_at(false, _find("kumgan")), _at(true, 10))
	_ok("стопка легла туда, куда нёс", B.up(g, 10).get("list", []).size() == 3 and g.hero.bag.size() == 2, B.up(g, 10))
	# правой — половина, потом по одной
	_right(_at(true, 10))
	_ok("правая берёт половину", B.held["list"].size() == 2 and B.up(g, 10)["list"].size() == 1)
	_right(_at(true, 11))
	_ok("и кладёт по одной", B.held["list"].size() == 1 and B.up(g, 11)["list"].size() == 1)
	_click(_at(true, 10))
	_ok("та же вещь собралась в стопку", B.held.is_empty() and B.up(g, 10)["list"].size() == 2)
	# Shift
	_click(_at(false, _find("cl_watch")), {"shift": true})
	_ok("Shift перекинул одежду", B.up(g, 0).get("id", "") == "cl_watch")
	_click(_at(false, _find("mace")), {"shift": true})
	_ok("оружие в сундуке помнит прочность", B.up(g, 1).get("list", [{}])[0].get("dur", 0) == 7, B.up(g, 1))
	_drag(_at(false, _find("non")), _at(true, 2))
	# меняются местами
	_click(_at(true, 0))
	_click(_at(true, 1))
	_ok("поменялись местами", B.up(g, 1).get("id", "") == "cl_watch" and B.held.get("id", "") == "mace")
	_click(_at(true, 0))
	_ok("ничего не пропало и не удвоилось", _total() == all, [_total(), all])
	# обратно в сумку в нужную ячейку
	_drag(_at(true, 10), _at(false, 7))
	_ok("в сумку в ту же ячейку", _find("kumgan") == 7, _find("kumgan"))
	# взял в руку и закрыл: вернулось
	_click(_at(true, 1))
	B.shut(g)
	_ok("закрыл с вещью в руке: она в сундуке", lot["boxes"][K].values().any(func(p): return p["id"] == "cl_watch"))
	# сохранение: и ячейки, и прочность
	var again: Dictionary = Y.clean(JSON.parse_string(JSON.stringify(lot)))
	_ok("сохранение", again["boxes"].get(K, {}).get("0", {}).get("id", "") == "mace" and int(again["boxes"][K]["0"]["list"][0]["dur"]) == 7 and again["boxes"][K].size() == lot["boxes"][K].size(), again["boxes"])
	var junk: Dictionary = B.clean({K: {"0": {"k": "loot", "id": "нет", "list": [{}]}, "99": {"k": "loot", "id": "atlas", "list": [{}]}, "4": 5}, "9,9": {}}, lot["blocks"])
	_ok("битое сохранение отброшено", junk.is_empty(), junk)
	_ok("полный сундук не разобрать", B.full(lot, K))
	# тесная сумка: лишнее остаётся в сундуке
	g.hero.inv = []
	for i in g.pause.room(g):
		g.hero.inv.append({"k": "weapon", "id": "wood_axe", "dur": 5, "max": 5, "src": ""})
	B.open(g, lot, K)
	_click(_at(true, 0), {"shift": true})
	_ok("сумка полна: булава осталась в сундуке", lot["boxes"][K].values().any(func(p): return p["id"] == "mace") and g.hero.inv.size() == g.pause.room(g))
	B.shut(g)

	# прилавок
	g.hero.inv = [{"k": "weapon", "id": "mace", "dur": 7, "max": 12, "src": ""}, {"k": "food", "id": "non", "bad": true}]
	g.hero.bag = [{"id": "kumgan", "from": ""}, {"id": "atlas", "from": ""}, {"id": "cl_watch", "from": ""}]
	lot["shop"]["goods"] = []
	lot["shop"]["show"] = {}
	lot["lvl"] = 1
	var C = B.Counter
	var S = g.Shop
	var goods: Array = lot["shop"]["goods"]
	var one: String = Y.key(q + Vector2i(2, 0))
	var two: String = Y.key(q + Vector2i(3, 0))
	var cell := func(id: String, tab := 0) -> Vector2:
		C.tab = tab
		C.leaf = 0
		var list: Array = C.left(g, lot, tab)
		for n in list.size():
			if list[n]["id"] == id:
				return C.cell_box(n).get_center()
		return Vector2.ZERO
	# у маленькой лавки окно одного прилавка: одно место, один товар, зато весь
	g.Yard.bag = {"wood": 64}
	g.hero.bag.append({"id": "kumgan", "from": ""})
	S.counter(g, lot, one)
	_ok("видно одно место", C.seats(lot) == [one + "#0"] and C.pages(lot) == 1, C.seats(lot))
	_click(cell.call("mat:wood"))
	_ok("все 64 дерева на одном месте", S.total(lot, "mat:wood") == 64 and S.on(lot, one + "#0") == "mat:wood" and int(g.Yard.bag.get("wood", 0)) == 0, goods.size())
	_click(cell.call("kumgan"))
	_ok("другой товар сменил дерево, оно в запасе", S.on(lot, one + "#0") == "kumgan" and S.total(lot, "kumgan") == 2 and S.total(lot, "mat:wood") == 64 and S.kinds(lot) == ["kumgan"], S.kinds(lot))
	_ok("покупатель видит только прилавок", S.shown(lot).size() == 2 and S.shown(lot).all(func(x): return x["id"] == "kumgan"))
	_ok("гнильё на продажу не предлагают", cell.call("non") == Vector2.ZERO)
	B.shut(g)
	# второй прилавок: подошёл и выбрал своё
	S.counter(g, lot, two)
	_drag(cell.call("mat:wood", 1), C.board(lot, 0).get_center())
	_ok("из запаса на второй прилавок", S.on(lot, two + "#0") == "mat:wood" and S.kinds(lot).size() == 2, S.kinds(lot))
	_click(cell.call("atlas"))
	_ok("атлас сменил дерево", S.kinds(lot) == ["kumgan", "atlas"], S.kinds(lot))
	_right(cell.call("mat:wood", 1))
	_ok("правой из запаса в сумку", int(g.Yard.bag.get("wood", 0)) == 64 - S.total(lot, "mat:wood") and int(g.Yard.bag.get("wood", 0)) > 0, [g.Yard.bag, S.total(lot, "mat:wood")])
	B.shut(g)
	# цена одна на весь товар
	S.counter(g, lot, one)
	var x: Dictionary = S.first(lot, "kumgan")
	var usual: int = S.usual(g, lot, x)
	_ok("сперва обычная цена", S.price(g, lot, x) == usual)
	_click(C.key(lot, 0, 1).get_center(), {"shift": true})
	_click(C.key(lot, 0, 1).get_center())
	_ok("кнопками +11 на оба кумгана", S.shown(lot).filter(func(u): return u["id"] == "kumgan").all(func(u): return S.price(g, lot, u) == usual + 11), goods)
	B.wheel = 1
	B.frame(g, C.board(lot, 0).get_center(), {})
	_ok("колёсиком −1", S.price(g, lot, x) == usual + 10)
	for k in 200:
		_click(C.key(lot, 0, 1).get_center(), {"shift": true})
	_ok("выше пятикратной не просят", S.price(g, lot, x) == usual * B.DEAREST and S.want(g, lot, x) < 0.02, x)
	_click(C.key(lot, 0, 2).get_center())
	_ok("вернул обычную", not x.has("cost"))
	S.reprice(lot, "kumgan", usual - 5)
	S.add(lot, S.ware(g, "kumgan", false))
	_ok("подложил: цена та же", S.shown(lot).filter(func(u): return u["id"] == "kumgan").map(func(u): return S.price(g, lot, u)) == [usual - 5, usual - 5, usual - 5], goods)
	_click(C.key(lot, 0, 3).get_center())
	_ok("снял в сумку весь товар", S.total(lot, "kumgan") == 0 and S.on(lot, one + "#0") == "", S.kinds(lot))
	_ok("крест закрывает", not B.frame(g, C.CROSS.get_center(), {"press": true}))
	B.shut(g)
	# большая лавка: все места сразу
	lot["lvl"] = 2
	for i in 4:
		lot["blocks"][Y.key(Vector2i(3 + i, 4))] = ["shelf", 3]
	S.counter(g, lot, one)
	_ok("видно все места", C.seats(lot).size() == 14 and C.pages(lot) == 2, C.seats(lot))
	for i in C.PAGE:
		for k in 4:
			_ok("кнопка %d %d на своей доске" % [i, k], C.board(lot, i).encloses(C.key(lot, i, k)))
	_click(cell.call("mace"))
	_ok("щелчок положил на свободное", "mace" in S.kinds(lot) and S.kinds(lot).size() == 2, S.kinds(lot))
	_click(C.NEXT.get_center())
	_drag(cell.call("cl_watch"), C.board(lot, 0).get_center())
	_ok("перетащил на второй лист", S.on(lot, C.seats(lot)[8]) == "cl_watch", lot["shop"]["show"])
	_click(cell.call("mace"))
	_click(C.SPREAD.get_center())
	_ok("разложил запас сам", C.left(g, lot, 1).is_empty(), C.left(g, lot, 1))
	C.take(B, g, "mace")
	_ok("булава вернулась той же", g.hero.inv.any(func(w): return w.get("id", "") == "mace" and int(w["dur"]) == 7), g.hero.inv)
	# деньги за проданное — ровно названная цена
	x = S.first(lot, "atlas")
	x["hot"] = false
	S.reprice(lot, "atlas", 27)
	var till: int = int(lot["shop"]["till"])
	_ok("продалось за свою цену", S.sell(g, lot, goods.find(x)) == 27 and int(lot["shop"]["till"]) == till + 27)
	_ok("кончилось: место свободно", not "atlas" in S.kinds(lot))
	S.reprice(lot, "cl_watch", 33)
	var back: Dictionary = S.restore(JSON.parse_string(JSON.stringify(lot["shop"])))
	_ok("цена и места сохранились", back["show"] == lot["shop"]["show"] and back["goods"].any(func(u): return u["id"] == "cl_watch" and int(u.get("cost", 0)) == 33), back["goods"])
	_click(C.ALL.get_center())
	_ok("всю добычу одной кнопкой", g.hero.bag.is_empty() and S.total(lot, "kumgan") == 3, goods)
	g.Yard.bag = {}
	B.shut(g)
	# добыча ложится в сундук логова, если лавки нет
	var den := {"id": "lair", "blocks": {"1,1": ["sunduk", 4]}, "boxes": {}}
	g.hero.bag = [{"id": "kumgan", "from": ""}, {"id": "kumgan", "from": ""}, {"id": "atlas", "from": ""}]
	_ok("добыча в сундук логова", B.keep(g, den) == 3 and g.hero.bag.is_empty() and den["boxes"]["1,1"].size() == 2, den["boxes"])
	# разбили сундук: часть пропала, но не больше, чем было
	var lost: int = B.looted(den, "1,1")
	_ok("разбитый сундук", lost <= 3)
