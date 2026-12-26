extends RefCounted
# Всё поднятое лежит в сумке стопками, сундук логова хранит что угодно, стройка берёт отовсюду: --scn --district=city --only=pouch_test
static func run(g) -> String:
	var bad := []
	var ok := func(what: String, good: bool, more = "") -> void:
		if not good:
			bad.append("%s %s" % [what, str(more)])
	var P = g.Pouch
	var Y = g.Yard
	var C = g.pause.Coffer
	g.save_path = "user://pouch_test.json"
	g.city_on = true
	g.jail = null
	g.pen = []
	Y.restore(null)
	g.Orchard.restore(null)
	g.Garden.restore(null)
	P.restore(g, null)
	g.pantry = []
	g._enter_lair()
	g.scene = null
	g.inspect = null
	g.jail = null
	g.hero.inv = []
	g.hero.bag = []
	var ids := func() -> Dictionary:
		var out := {}
		for e in g.pause.entries(g):
			if e["k"] == "pouch":
				out[e["id"]] = e["n"]
		return out
	# ---- в сумке видно всё
	Y.bag = {"wood": 5, "clay": 2, "brick": 1}
	g.smithy.bag = 2
	g.Orchard.add("olma", "sap", 2)
	g.Orchard.add("anor", "seed", 3)
	g.Garden.seed["sabzi"] = 4
	g.pantry = [{"id": "olma", "day": g.day_n}, {"id": "olma", "day": g.day_n}, {"id": "sut", "day": g.day_n}]
	g.hero.food_loot = ["gosht"]
	ok.call("всё в сумке", ids.call() == {"mat:wood": 5, "mat:clay": 2, "mat:brick": 1, "mat:iron": 2, "sap:olma": 2, "seed:anor": 3, "crop:sabzi": 4, "herb:olma": 2, "herb:sut": 1, "raw:gosht": 1}, ids.call())
	ok.call("у каждой стопки имя", g.pause.entries(g).all(func(e): return String(e["name"]) != ""))
	var shown: Dictionary = g.pause._inventory_layout(g.pause.entries(g))
	ok.call("у каждой своя клетка", shown["at"].size() == 10, shown["at"].size())
	# ---- сундук логова: пустым открывается, хранит материал, семена и вещи
	var lot: Dictionary = Y.Burrow.lot
	var trunk: Dictionary = g.den.objects(g).filter(func(o): return o["kind"] == "trunk")[0]
	ok.call("E открывает", String(trunk["verb"]) == "открыть сундук")
	g.den.use(g, trunk)
	ok.call("окно сундука", g.pause.open == "box" and C.at == P.TRUNK)
	C._everything(g)
	ok.call("сложить всё", P.load_all(g) == 0 and P.boxed(g, "wood") == 5 and P.boxed(g, "iron") == 2, lot["boxes"])
	var cell := func(id: String) -> int:
		var list: Array = C.bag_list(g)
		var at: Dictionary = C.bag_at(g, list)
		for n in at:
			if list[at[n]].get("id", "") == id:
				return n
		return -1
	C._quick(g, [false, cell.call("sap:olma")])
	C._quick(g, [false, cell.call("herb:olma")])
	ok.call("саженцы и яблоки тоже", not ids.call().has("sap:olma") and not ids.call().has("herb:olma"), ids.call())
	C._pick(g, [false, cell.call("seed:anor")], 1)
	C._place(g, [true, 20], 999)
	ok.call("по одной", ids.call()["seed:anor"] == 2 and lot["boxes"][P.TRUNK]["20"]["list"].size() == 1, ids.call())
	C.shut(g)
	g.pause.open = ""
	ok.call("материал на складе", Y.res["wood"] == 5 and g.smithy.iron == 2 and Y.have(g, "wood") == 5, Y.res)
	ok.call("подпись не пустая", "дерево 5" in P.trunk_info(g, lot) and "вещей 5" in P.trunk_info(g, lot), P.trunk_info(g, lot))
	# ---- достать обратно; больше ноши не унести
	Y.res["wood"] = 200
	C.open(g, lot, P.TRUNK)
	var wood := ""
	for n in lot["boxes"][P.TRUNK]:
		if lot["boxes"][P.TRUNK][n]["id"] == "mat:wood":
			wood = n
	C._quick(g, [true, int(wood)])
	ok.call("взял сколько унесёт", int(Y.bag.get("wood", 0)) == Y.cap(g) and P.boxed(g, "wood") == 200 - Y.cap(g), [Y.bag, P.boxed(g, "wood")])
	# закрыли, пока дерево в руке: ничего не пропало
	C._pick(g, [true, C.PAGE - 4], 999)
	C.shut(g)
	g.pause.open = ""
	ok.call("ничего не пропало", Y.have(g, "wood") == 200 and Y.have(g, "clay") == 2 and Y.have(g, "iron") == 2, [Y.res, Y.bag])
	# ---- запись и загрузка
	g._save()
	Y.restore(null)
	P.restore(g, null)
	g._load_save()
	ok.call("запись", Y.have(g, "wood") == 200 and int(Y.bag.get("wood", 0)) == Y.cap(g) and Y.Burrow.lot["boxes"][P.TRUNK].size() == 3, [Y.res, Y.bag, Y.Burrow.lot["boxes"]])
	ok.call("битое отброшено", C.clean({"@trunk": {"1": {"k": "pouch", "id": "mat:gold", "list": [{}]}, "2": {"k": "pouch", "id": "sap:olma", "list": [{}, {}]}}}, {}) == {"@trunk": {"2": {"k": "pouch", "id": "sap:olma", "list": [{}, {}]}}})
	# ---- стройка тратит с плеч, со склада и из любого своего сундука
	lot = Y.Burrow.lot
	Y.bag = {"wood": 2}
	Y.res["wood"] = 1
	lot["blocks"]["5,5"] = ["sunduk", 3]
	lot["boxes"]["5,5"] = {"0": {"k": "pouch", "id": "mat:wood", "list": [{}, {}, {}]}}
	ok.call("считает всё", Y.have(g, "wood") == 6)
	Y.spend(g, {"wood": 5})
	ok.call("тратит по порядку", Y.have(g, "wood") == 1 and Y.load_n() == 0 and Y.res["wood"] == 0 and lot["boxes"]["5,5"]["0"]["list"].size() == 1, lot["boxes"]["5,5"])
	# ---- съесть, выбрать саженец
	g.hunger = 20.0
	g.pantry = [{"id": "olma", "day": g.day_n}]
	ok.call("съел яблоко", P.use(g, "herb:olma") and g.pantry.is_empty() and g.hunger > 20.0)
	g.Orchard.add("tut", "sap")
	ok.call("выбрал саженец", P.use(g, "sap:tut") and g.Orchard.choice == "tut" and g.Orchard.from == "sap")
	# ---- в городе: бросил, отошёл, вернулся
	g._new_run()
	g.scene = null
	g.live = true
	g.enemies = []
	P.restore(g, null)
	Y.bag = {"wood": 3}
	ok.call("на вылазке видно, что добыл", P.gained(g) and g._can_use_hatch())
	var e: Dictionary = g.pause.entries(g).filter(func(q): return q.get("id", "") == "mat:wood")[0]
	ok.call("бросил", g.pause.Carry.throw(g.pause, g, e, true) and Y.load_n() == 0 and g.Orchard.drops.size() == 1, g.pause.Carry.told)
	var tick := func(n: int) -> void:
		for i in n:
			g.Orchard.tick(g, 0.05)
	tick.call(40)
	ok.call("сразу не прыгает обратно", Y.load_n() == 0)
	var home: Vector2 = g.hero.pos
	g.hero.pos += Vector2(300, 0)
	tick.call(2)
	g.hero.pos = home.lerp(g.Orchard.drops[0]["pos"], 0.5)      # бросок ложится на границе руки
	tick.call(2)
	ok.call("поднял", int(Y.bag.get("wood", 0)) == 3 and g.Orchard.drops.is_empty(), [Y.bag, g.Orchard.drops.size()])
	# вышел из игры посреди вылазки: городское не считается, домашнее цело
	P.kept = {"wood": 2}
	ok.call("запись в пути", P.data(g) == {"wood": 2})
	Y.bag = {"wood": 1}
	ok.call("истратил — не вернётся", P.data(g) == {"wood": 1})
	# донёс и закрыл игру на экране добычи
	g._new_run()
	g.scene = null
	g.live = true
	g.enemies = []
	Y.bag = {"wood": 4}
	g.go_home()
	var disk = JSON.parse_string(FileAccess.get_file_as_string(g.save_path))
	ok.call("записано на экране добычи", g.mode == "win" and disk is Dictionary and int(disk["pouch"].get("wood", 0)) == 4, disk["pouch"] if disk is Dictionary else g.mode)
	Y.restore(null)
	P.restore(g, null)
	g.Orchard.restore(null)
	return "pouch ok=%s %s" % [bad.is_empty(), " | ".join(bad)]
