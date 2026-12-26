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
	var q: Vector2i = Y.Land.rect(Y.Land.START).position + Vector2i(3, 3)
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
	B.open(g, lot, "")
	_drag(_at(false, _find("kumgan")), _at(true, 0))
	_drag(_at(false, _find("cl_watch")), _at(true, 1))
	_drag(_at(false, _find("mace")), _at(true, 2))
	var goods: Array = lot["shop"]["goods"]
	_ok("три вещи на прилавке", goods.map(func(x): return x["id"]) == ["kumgan", "cl_watch", "mace"], goods)
	_drag(_at(false, _find("non")), _at(true, 3))
	_ok("гнильё не положить", goods.size() == 3 and _find("non") >= 0)
	var usual: int = B.usual(g, goods[1])
	_ok("сперва обычная цена", g.Shop.price(g, lot, goods[1]) == usual)
	var C = B.Counter
	_click(C.key(1, 1).get_center(), {"shift": true})
	_click(C.key(1, 1).get_center())
	_ok("кнопками +11", g.Shop.price(g, lot, goods[1]) == usual + 11, goods[1])
	B.wheel = 1
	B.frame(g, _at(true, 1), {})
	_ok("колёсиком −1", g.Shop.price(g, lot, goods[1]) == usual + 10)
	for k in 200:
		_click(C.key(1, 1).get_center(), {"shift": true})
	_ok("выше пятикратной не просят", g.Shop.price(g, lot, goods[1]) == usual * B.DEAREST and g.Shop.want(g, lot, goods[1]) < 0.02, goods[1])
	_click(C.key(1, 2).get_center())
	_ok("вернул обычную", not goods[1].has("cost"))
	B.reprice(g, 0, -10)
	_ok("дешёвое берут охотнее дорогого", g.Shop.want(g, lot, goods[0]) > 0.9)
	# щелчок без перетаскивания: по вещи на витрине — её цена, кнопкой обратно в сумку, щелчок в сумке — на витрину
	_click(_at(true, 0))
	_ok("щелчок показал цену", B.sel == 0 and goods.size() == 3 and B.held.is_empty(), B.sel)
	_click(C.key(0, 3).get_center())
	_ok("вернул кнопкой", goods.size() == 2 and _find("kumgan") >= 0, goods)
	_click(_at(false, _find("kumgan")))
	_ok("щелчок выложил", goods.size() == 3 and goods[2]["id"] == "kumgan" and B.sel == 2, goods)
	_drag(_at(true, 2), _at(true, 0))
	_ok("перетащил на первое место", goods.map(func(x): return x["id"]) == ["kumgan", "cl_watch", "mace"], goods)
	for i in C.PAGE:
		for k in 4:
			_ok("кнопка %d %d на своей витрине" % [i, k], C.box_of(true, i).encloses(C.key(i, k)))
	for k in 9:
		goods.append(g.Shop.ware(g, "atlas"))
	_click(C.NEXT.get_center())
	_ok("листает витрины", B.page == 1 and B.hit(_at(true, 0)) == [true, 8], B.page)
	_click(C.key(0, 0).get_center())
	_ok("цена на втором листе", int(goods[8].get("cost", 0)) == B.usual(g, goods[8]) - 1, goods[8])
	goods.resize(3)
	B.frame(g, Vector2(5, 5), {})
	_ok("лист вернулся", B.page == 0)
	_ok("крест закрывает", not B.frame(g, B.Counter.CROSS.get_center(), {"press": true}))
	# снял с прилавка: булава с той же прочностью
	_click(_at(true, 2), {"shift": true})
	_ok("булава вернулась той же", g.hero.inv.any(func(x): return x.get("id", "") == "mace" and int(x["dur"]) == 7), g.hero.inv)
	# деньги за проданное — ровно названная цена
	goods[0]["hot"] = false
	goods[0]["cost"] = 27
	var till: int = int(lot["shop"]["till"])
	_ok("продалось за свою цену", g.Shop.sell(g, lot, 0) == 27 and int(lot["shop"]["till"]) == till + 27)
	goods[0]["cost"] = 33
	var back: Dictionary = g.Shop.restore(JSON.parse_string(JSON.stringify(lot["shop"])))
	_ok("цена сохранилась", int(back["goods"][0].get("cost", 0)) == 33, back["goods"])
	_click(B.all_box().get_center())
	_ok("всю добычу одной кнопкой", g.hero.bag.is_empty() and goods.size() == 2, goods)
	B.shut(g)
	# добыча ложится в сундук логова, если лавки нет
	var den := {"id": "lair", "blocks": {"1,1": ["sunduk", 4]}, "boxes": {}}
	g.hero.bag = [{"id": "kumgan", "from": ""}, {"id": "kumgan", "from": ""}, {"id": "atlas", "from": ""}]
	_ok("добыча в сундук логова", B.keep(g, den) == 3 and g.hero.bag.is_empty() and den["boxes"]["1,1"].size() == 2, den["boxes"])
	# разбили сундук: часть пропала, но не больше, чем было
	var lost: int = B.looted(den, "1,1")
	_ok("разбитый сундук", lost <= 3)
