extends RefCounted
# Автосклад: загрузчик, сортировщик, выгрузчик. Главное — ни одна вещь не пропала и не раздвоилась.
# Проверка: godot --headless --fixed-fps 60 --path . -- --scn --district=city --only=depot_test

static var g
static var U
static var G
static var D
static var bad := []


static func _ok(n: String, yes: bool, more = "") -> void:
	if not yes:
		bad.append("%s %s" % [n, str(more).left(400)])


static func _put(id: String, x: int, y: int, more := {}) -> String:
	var k := "%d,%d" % [x, y]
	U.lot["blocks"][k] = [id, int(g.Yard.B.LIST[id]["hp"])]
	G.st.erase(k)
	for p in more:
		G.of(k)[p] = more[p]
	U.rebuild()
	return k


static func _clear() -> void:
	for x in range(23, 33):
		for y in range(0, 7):
			U.lot["blocks"].erase("%d,%d" % [x, y])
	U.lot["boxes"] = {}
	G.fresh()
	U.rebuild()


static func _run(sec: float, step := 0.1) -> void:
	for i in ceili(sec / step):
		g.clock += step
		G.tick(g, step)


# что есть на свете: всё из сундуков, лент, сумки и склада
static func _count() -> Dictionary:
	var out := {}
	var add := func(p: Dictionary) -> void:
		for it in p["list"]:
			var key := "%s %s %s" % [p["k"], p["id"], JSON.stringify([it.get("dur", ""), it.get("bad", ""), it.get("src", ""), it.get("hot", "")])]
			out[key] = int(out.get(key, 0)) + 1
	for b in U.lot.get("boxes", {}).values():
		for p in b.values():
			add.call(p)
	for k in G.st:
		for p in D.loads(G.st[k]):
			add.call(p)
	for r in D.MATS:
		var n: int = g.Pouch.store(g, r) + g.Pouch.carried(g, r)
		if n > 0:
			add.call(D.raw(r, n))
	for it in g.pantry:
		add.call({"k": "pouch", "id": "herb:" + it["id"], "list": [{}]})
	for id in g.Pouch.Hoard.kinds():
		for i in g.Pouch.Hoard.loose(g, id):
			add.call({"k": "pouch", "id": "thing:" + id, "list": [{}]})
	for it in g.hero.inv:
		add.call({"k": it["k"], "id": it["id"], "list": [it]})
	for it in g.hero.bag:
		add.call({"k": "loot", "id": it["id"], "list": [it]})
	return out


static func _many(id: String, n: int, it := {}) -> Array:
	var out := []
	for i in n:
		out.append(it.duplicate(true))
	return out


static func _full() -> Dictionary:
	return {"0": {"k": "food", "id": "plov", "list": _many("plov", 3, {"k": "food", "id": "plov", "bad": false, "age": 0.25})},
		"3": {"k": "food", "id": "non", "list": _many("non", 2, {"k": "food", "id": "non", "bad": true})},
		"5": {"k": "weapon", "id": "halberd", "list": [{"k": "weapon", "id": "halberd", "dur": 17, "max": 40, "src": "stall:x"}]},
		"6": {"k": "pouch", "id": "mat:stone", "list": _many("s", 20)},
		"7": {"k": "pouch", "id": "seed:olma", "list": _many("s", 3)},
		"9": {"k": "pouch", "id": "thing:kazan", "list": [{"hot": true}]},
		"11": {"k": "loot", "id": "suzani", "list": [{"id": "suzani", "from": "дом"}]}}


static func run(game) -> String:
	g = game
	bad = []
	U = g.Yard.Burrow
	G = U.Gears
	D = G.Depot
	g.city_on = true
	g.Yard.restore(null)
	g.furn_stock = {}
	g.hot_stock = {}
	g.pantry = []
	g.hero.inv = []
	g.hero.bag = []
	g.jail = null
	g._enter_lair()
	g.scene = null
	g.inspect = null
	g.den.crawl = 0.0
	for id in ["machine", "plant", "boiler"]:
		g.bank = 9000
		U.Rooms.open(g, id)
	g.den.pos = U.foot(Vector2i(24, 6))
	_line()
	_sorting()
	_stuck()
	_saving()
	_away()
	_wide()
	_taking()
	_aging()
	_friend()
	g.Yard.restore(null)
	g.pantry = []
	g.hero.inv = []
	g.hero.bag = []
	g.furn_stock = {}
	g.hot_stock = {}
	return "depot ok=%s bad=%s" % [bad.is_empty(), bad]


# сундук 24,3 → загрузчик 25,3 → ленты → выгрузчик 29,3 → сундук 30,3. Сила: колесо 25,0 и валы
static func _road(a := "sunduk", b := "sunduk") -> void:
	_clear()
	_put("waterwheel", 25, 0)
	_put("shaft", 25, 1)
	_put("shaft", 25, 2)
	_put(a, 24, 3)
	_put("loader", 25, 3)
	for x in [26, 27, 28]:
		_put("belt", x, 3, {"dir": 0})
	_put("unloader", 29, 3)
	_put(b, 30, 3)


static func _line() -> void:
	_road()
	U.lot["boxes"]["24,3"] = _full()
	var was := _count()
	for i in 500:
		_run(0.1)
		if i % 5 == 0 and _count() != was:
			_ok("в пути ничего не пропало", false, [i, was, _count()])
			break
	_ok("всё переехало", U.lot["boxes"].get("24,3", {}).is_empty() and _count() == was, U.lot["boxes"])
	var to: Dictionary = U.lot["boxes"].get("30,3", {})
	_ok("оружие с тем же износом", to.values().any(func(p): return p["id"] == "halberd" and int(p["list"][0]["dur"]) == 17 and p["list"][0]["src"] == "stall:x"), to)
	_ok("еда той же свежести, порченая отдельно", to.values().any(func(p): return p["id"] == "plov" and p["list"].size() == 3 and absf(float(p["list"][0]["age"]) - 0.25) < 0.01) and to.values().any(func(p): return p["id"] == "non" and p["list"][0]["bad"]), to)
	_ok("камень одной стопкой", to.values().filter(func(p): return p["id"] == "mat:stone").size() == 1)
	# загрузчик берёт только своё
	_road()
	U.lot["boxes"]["24,3"] = _full()
	G.of("25,3")["take"] = "food"
	_run(25.0)
	_ok("берёт только еду", U.lot["boxes"]["30,3"].values().all(func(p): return p["k"] == "food") and U.lot["boxes"]["24,3"].size() == 6, U.lot["boxes"])
	G.object(g, "25,3", "loader", Vector2.ZERO)["act"].call()
	_ok("E меняет, что брать", G.of("25,3")["take"] == "bad")
	G.object(g, "25,3", "loader", Vector2.ZERO)["alt_act"].call()
	_ok("и назад", G.of("25,3")["take"] == "food")


# один вход, три выхода: еда вверх в яхчал, оружие вниз, остальное дальше
static func _cross() -> void:
	_clear()
	_put("waterwheel", 24, 0)
	_put("shaft", 24, 1)
	_put("loader", 24, 2)
	_put("sunduk", 23, 2)
	_put("belt", 25, 2, {"dir": 1})
	_put("belt", 25, 3, {"dir": 0})
	_put("sorter", 26, 3, {"sides": ["rest", "weapon", "rest", "food"]})
	_put("belt", 26, 2, {"dir": 3})
	_put("unloader", 26, 1)
	_put("yaxchal", 27, 1)
	_put("unloader", 26, 4)
	_put("chest_iron", 26, 5)
	_put("belt", 27, 3, {"dir": 0})
	_put("unloader", 28, 3)
	_put("cupboard", 29, 3)


static func _sorting() -> void:
	_cross()
	U.lot["boxes"]["23,2"] = _full()
	var was := _count()
	_run(60.0)
	var b: Dictionary = U.lot["boxes"]
	_ok("еда в яхчале", b.get("27,1", {}).size() == 1 and b["27,1"].values()[0]["id"] == "plov", b)
	_ok("оружие вниз", b.get("26,5", {}).size() == 1 and b["26,5"].values()[0]["k"] == "weapon", b)
	_ok("остальное дальше", b.get("29,3", {}).size() == 5, b)
	_ok("сортировка ничего не потеряла", _count() == was, [was, _count()])
	# закрытые стороны: ждёт и говорит, что не знает
	_cross()
	G.of("26,3")["sides"] = ["shut", "weapon", "shut", "shut"]
	U.lot["boxes"]["23,2"] = _full()
	was = _count()
	_run(20.0)
	_ok("не знает куда: стоит", "не знает" in String(G.object(g, "26,3", "sorter", Vector2.ZERO)["info"]) and _count() == was, G.object(g, "26,3", "sorter", Vector2.ZERO)["info"])
	# окно: щелчок меняет сторону
	G.object(g, "26,3", "sorter", Vector2.ZERO)["act"].call()
	_ok("окно открылось", g.Talk.on != null and g.Talk.on["opts"].size() == 5)
	g.Talk.choose(g, 0)
	_ok("сторона сменилась, окно осталось", G.of("26,3")["sides"][0] == "rest" and g.Talk.on != null, G.of("26,3"))
	g.Talk.choose(g, 4)
	_ok("готово закрыло", g.Talk.on == null)
	_run(60.0)
	_ok("пошло", _count() == was and U.lot["boxes"].get("23,2", {}).is_empty(), U.lot["boxes"])
	# по умолчанию делит поровну
	_cross()
	G.of("26,3").erase("sides")
	U.lot["boxes"]["23,2"] = {"0": {"k": "pouch", "id": "mat:wood", "list": _many("w", 96)}}
	_run(80.0)
	b = U.lot["boxes"]
	_ok("без настройки раскладывает по очереди", b.has("26,5") and b.has("29,3") and not b.has("27,1"), b)


# сундук полон: выгрузчик держит узелок, лента встала, ничего не сыплется
static func _stuck() -> void:
	_road()
	var full := {}
	for i in 24:
		full[str(i)] = {"k": "weapon", "id": "halberd", "list": [{"k": "weapon", "id": "halberd", "dur": 5, "max": 40, "src": ""}]}
	full["23"] = {"k": "pouch", "id": "mat:stone", "list": _many("s", 995)}
	U.lot["boxes"]["30,3"] = full
	U.lot["boxes"]["24,3"] = {"0": {"k": "pouch", "id": "mat:stone", "list": _many("s", 60)}}
	var was := _count()
	_run(60.0)
	_ok("полный сундук: влезло четыре, остальное ждёт", U.lot["boxes"]["30,3"]["23"]["list"].size() == 999 and _count() == was, [U.lot["boxes"].get("24,3"), _count()])
	_ok("говорит, что не лезет", "не лезет" in String(G.object(g, "29,3", "unloader", Vector2.ZERO)["info"]))
	U.lot["boxes"]["30,3"].erase("0")
	was = _count()
	_run(60.0)
	_ok("освободил место: поехало", _count() == was and U.lot["boxes"].get("24,3", {}).is_empty() and not G.of("29,3").has("load"), G.st)
	# яхчал не еду не берёт
	_road("sunduk", "yaxchal")
	U.lot["boxes"]["24,3"] = _full()
	was = _count()
	_run(60.0)
	_ok("в яхчал только еда", U.lot["boxes"].get("30,3", {}).values().all(func(p): return p["k"] == "food") and _count() == was, U.lot["boxes"])
	# открытый вором сундук не трогаем
	_road()
	U.lot["boxes"]["24,3"] = _full()
	var C = g.pause.Coffer
	C.open(g, U.lot, "24,3")
	_run(10.0)
	_ok("открытый сундук не трогают", U.lot["boxes"]["24,3"].size() == 7)
	C.shut(g)
	g.pause.open = ""
	# без вращения всё стоит
	U.lot["blocks"].erase("25,0")
	U.rebuild()
	_run(10.0)
	_ok("без силы стоит", U.lot["boxes"]["24,3"].size() == 7)


static func _saving() -> void:
	_cross()
	U.lot["boxes"]["23,2"] = _full()
	var was := _count()
	for i in 24:
		_run(0.7 + i * 0.13)
		var d: Dictionary = JSON.parse_string(JSON.stringify(U.data()))
		U.restore(d)
		if _count() != was:
			_ok("загрузка в пути ничего не теряет", false, [i, was.keys().filter(func(x): return _count().get(x) != was[x]), _count().keys().filter(func(x): return _count()[x] != was.get(x)), U.lot["boxes"].keys()])
			break
	_run(60.0)
	_ok("после загрузок всё доехало", _count() == was and U.lot["boxes"].get("29,3", {}).size() == 5 and G.of("26,3")["sides"] == ["rest", "weapon", "rest", "food"], [U.lot["boxes"], G.st])
	# старое сохранение: по ленте ехали слова; битое не ломает
	_road()
	var d: Dictionary = U.data().duplicate(true)
	d["mach"]["st"] = {"26,3": {"dir": 0, "ride": [["wood", 0.5], ["чушь", 0.1], 7]}, "29,3": {"load": [{"k": "weapon", "id": "нет", "list": [1]}, 0.2]}, "25,3": {"take": "чушь", "sides": [1]}}
	U.restore(JSON.parse_string(JSON.stringify(d)))
	_ok("старая лента", D.loads(G.of("26,3")).size() == 1 and D.loads(G.of("26,3"))[0]["id"] == "mat:wood" and D.loads(G.of("29,3")).is_empty() and not G.of("25,3").has("take"), G.st)


static func _away() -> void:
	_cross()
	U.lot["boxes"]["23,2"] = _full()
	var was := _count()
	g.clock = 100.0
	G.tick(g, 0.0)
	g.mode = "play"
	for i in 60:
		g.clock += 3.0
		G.away(g)
		if _count() != was:
			_ok("пока вор в городе, ничего не пропало", false, [i, was, _count()])
			break
	_ok("без вора разложилось", U.lot["boxes"].get("29,3", {}).size() == 5 and U.lot["boxes"].get("23,2", {}).is_empty(), U.lot["boxes"])
	g.mode = "lair"
	g.lair_msg = ""
	_run(0.2)
	_ok("переложенное — не добыча", not g.lair_msg.begins_with("Механизмы наработали"), g.lair_msg)
	G.out = false


# большой сундук из двух: берёт и кладёт в обе половины
static func _wide() -> void:
	_road()
	_put("sunduk", 31, 3)
	_put("sunduk", 23, 3)
	var full := {}
	for i in 24:
		full[str(i)] = {"k": "weapon", "id": "halberd", "list": [{"k": "weapon", "id": "halberd", "dur": i + 1, "max": 40, "src": ""}]}
	U.lot["boxes"]["23,3"] = full
	U.lot["boxes"]["24,3"] = full.duplicate(true)
	var was := _count()
	_run(260.0)
	_ok("большой сундук целиком", U.lot["boxes"].get("30,3", {}).size() == 24 and U.lot["boxes"].get("31,3", {}).size() == 24 and _count() == was, [U.lot["boxes"].keys(), _count().size()])


# разобрал линию на ходу: груз вернулся
static func _taking() -> void:
	_cross()
	U.lot["boxes"]["23,2"] = _full()
	var was := _count()
	_run(14.0)
	for k in ["24,2", "25,2", "25,3", "26,3", "26,2", "26,1", "26,4", "27,3", "28,3"]:
		g.Yard.take(g, U.lot, U.cell(k))
	var now := _count()
	var lost := []
	for key in was:
		if int(now.get(key, 0)) != int(was[key]) and not "kazan" in key:
			lost.append([key, was[key], now.get(key, 0)])
	_ok("разобрал: груз вернулся", lost.is_empty(), lost)
	# бур кладёт на склад через ларь, а не материал ларь кладёт в сундучок
	_road()
	U.lot["blocks"].erase("29,3")
	_put("bunker", 29, 3)
	U.lot["boxes"]["24,3"] = _full()
	was = _count()
	_run(60.0)
	_ok("ларь: материал на склад, остальное в сундучок", _count() == was and U.lot["boxes"].get("@trunk", {}).size() == 6 and U.lot["boxes"].get("24,3", {}).is_empty(), U.lot["boxes"])


# еда на ленте стареет вместе со всеми
static func _aging() -> void:
	_road()
	U.lot["blocks"].erase("25,0")      # встало
	U.rebuild()
	G.of("26,3")["ride"] = [[{"k": "food", "id": "plov", "list": [{"k": "food", "id": "plov", "bad": false, "age": 0.0}]}, 0.5]]
	G.of("29,3")["load"] = [{"k": "pouch", "id": "herb:olma", "list": [{"day": g.day_n, "age": 0.0}]}, 1.0]
	g.Cellar.upto = g.day_n
	g.day_n += 40
	g.Cellar.sync(g)
	_ok("плов на стоячей ленте испортился", G.of("26,3")["ride"][0][0]["list"][0]["bad"] and D.cat(G.of("26,3")["ride"][0][0]) == "bad", G.of("26,3"))
	_ok("яблоко сгнило, выгрузчик свободен", not G.of("29,3").has("load"), G.of("29,3"))


# друг в гостях видит механизмы, но вещи двигает только хозяин
static func _friend() -> void:
	_road()
	U.lot["boxes"]["24,3"] = _full()
	_run(4.0)
	var mail := JSON.stringify(G.brief())
	_run(0.4)
	_ok("письмо другу не мельтешит", JSON.stringify(G.brief()) == mail, [mail, G.brief()])
	U.restore(JSON.parse_string(JSON.stringify(U.data().merged({"mach": G.brief()}, true))))
	var was := JSON.stringify(U.lot["boxes"])
	g.foreign = true
	_run(20.0)
	_ok("у друга сундуки не двигаются", JSON.stringify(U.lot["boxes"]) == was)
	g.foreign = false
