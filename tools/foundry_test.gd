extends RefCounted
# Железный двор: --scn --district=city --only=foundry_test
# Толчея, чан, вентилятор (моет, сушит, плавит), печь с ленты и со склада, паровая машина; ничего не теряется и не двоится; работа без вора.
const City := preload("res://tools/city_test.gd")
static var g
static var U
static var G


static func _ok(n: String, yes: bool, more = "") -> void:
	City._say(n, yes, more)


static func _put(id: String, x: int, y: int, more := {}) -> String:
	var k := "%d,%d" % [x, y]
	U.lot["blocks"][k] = [id, int(g.Yard.B.LIST[id]["hp"])]
	if not more.is_empty():
		G.of(k).merge(more, true)
	G.dirty = true
	return k


static func _clear() -> void:
	for id in ["machine", "plant", "boiler"]:
		for k in U.lot["blocks"].keys():
			if U.Grow.rect(id).has_point(U.cell(k)):
				U.lot["blocks"].erase(k)
	G.fresh()
	G.stamp = g.day_n * g.CYCLE + g.clock
	for r in g.Yard.res: g.Yard.res[r] = 0
	g.Yard.bag = {}
	g.smithy.iron = 0
	g.smithy.bag = 0


static func _run(sec: float, step := 0.1) -> void:
	for i in int(sec / step):
		g.clock += step
		G.tick(g, step)


static func _have(r: String) -> int:
	return g.Yard.have(g, r)


static func run(game) -> String:
	g = game
	City.g = g
	City.bad = []
	var clock: float = g.clock
	City._fresh("home")
	U = g.Yard.Burrow
	G = U.Gears
	var old: Dictionary = U.lot
	U.fresh()
	U.furnish(g)
	for id in ["machine", "plant", "boiler"]:
		g.bank = 9000
		U.Rooms.open(g, id)
	g.mode = "lair"
	g.clock = 100.0
	g.air.forced = 0
	g.season_force = 1
	_press()
	_wash()
	_dry()
	_furnace()
	_blast()
	_engine()
	_line()
	_keep()
	g.air.forced = -1
	g.season_force = -1
	g.mode = "play"
	U.fresh()
	U.lot = old
	U.rebuild()
	g.clock = clock
	g.city_on = false
	g._new_run()
	return "foundry ok=%s bad=%s" % [City.bad.is_empty(), str(City.bad)]


static func _press() -> void:
	_clear()
	_put("waterwheel", 25, 0)
	_put("shaft", 25, 1)
	var p := _put("press", 25, 2)
	g.Yard.res["ore"] = 5
	g.Yard.res["clay"] = 1
	_run(1.0)
	_ok("сперва кирпич", G.of(p)["busy"] and int(G.of(p).get("mode", 0)) == 0)
	G.object(g, p, "press", Vector2.ZERO)["alt_act"].call()
	_ok("глина не пропала", _have("clay") == 1)
	_run(20.0)
	_ok("из двух кусков три", _have("ore") == 1 and G.of(p)["tray"] == ["grit", "grit", "grit", "grit", "grit", "grit"], [G.of(p), _have("ore")])
	_ok("одного мало", "нет железной" in G.object(g, p, "press", Vector2.ZERO)["info"], G.object(g, p, "press", Vector2.ZERO)["info"])


static func _wash() -> void:
	_clear()
	_put("waterwheel", 25, 0)
	_put("shaft", 25, 1)
	_put("shaft", 26, 1)
	_put("shaft", 27, 1)
	var f := _put("fan", 25, 2, {"dir": 0})
	var v := _put("vat", 26, 2, {"water": 3.0})
	var raw: Dictionary = G.Depot.raw("ore", 4)
	_put("belt", 27, 2, {"dir": 1, "ride": [[raw, 0.0]]})
	_put("bunker", 27, 3)
	_run(3.5)
	_ok("лента держит, пока моется", G.of("27,2")["ride"].size() == 1 and G.of("27,2")["ride"][0][0]["id"] == "mat:ore", G.of("27,2"))
	_run(3.0)
	_ok("вымыл", _have("pure") == 4 and _have("ore") == 0 and G.Foundry.water(v) == 0.0, [g.Yard.res, G.of(v)])
	G.of("27,2")["ride"] = [[G.Depot.raw("ore_cu", 2), 0.0]]
	_run(8.0)
	_ok("без воды ждёт", _have("ore_cu") == 0 and _have("pure_cu") == 0 and "вода" in G.object(g, f, "fan", Vector2.ZERO)["info"], G.object(g, f, "fan", Vector2.ZERO)["info"])
	G.object(g, v, "vat", Vector2.ZERO)["act"].call()
	_run(8.0)
	_ok("налил — домыл", _have("pure_cu") == 2, g.Yard.res)
	_ok("чан у стены полон всегда", G.Foundry.water("30,0") == G.Foundry.FULL)
	G.of("27,2")["ride"] = [[G.Depot.raw("wood", 2), 0.0]]
	_run(3.0)
	_ok("чужое едет мимо", _have("wood") == 2)


static func _dry() -> void:
	_clear()
	_put("waterwheel", 25, 0)
	_put("shaft", 25, 1)
	_put("shaft", 26, 1)
	_put("shaft", 27, 1)
	_put("fan", 25, 2, {"dir": 0})
	_put("brazier", 26, 2)
	_put("belt", 27, 2, {"dir": 1, "ride": [[G.Depot.raw("wood", 3), 0.0]]})
	_put("bunker", 27, 3)
	_run(9.0)
	_ok("дерево в уголь", _have("coal") == 3 and _have("wood") == 0, g.Yard.res)
	G.of("27,2")["ride"] = [[G.Depot.raw("clay", 2), 0.0]]
	_run(9.0)
	_ok("глина в кирпич", _have("brick") == 2, g.Yard.res)
	var trunk: String = g.Pouch.TRUNK
	U.lot["boxes"] = {}
	G.of("27,2")["ride"] = [[{"k": "pouch", "id": "herb:olma", "list": [{"day": g.day_n}, {"day": g.day_n}]}, 0.0]]
	_run(9.0)
	var box: Dictionary = U.lot["boxes"].get(trunk, {})
	_ok("яблоки в сушёные", box.values().any(func(p): return p["k"] == "food" and p["id"] == "quruq" and p["list"].size() == 2), box)
	U.lot["boxes"] = {}


static func _furnace() -> void:
	_clear()
	_put("waterwheel", 25, 0)
	_put("shaft", 25, 1)
	var f := _put("furnace", 25, 2)
	g.Yard.res["pure"] = 1
	g.Yard.res["ore"] = 3
	g.Yard.res["wood"] = 10
	_run(3.0)
	_ok("последние дрова не трогает", _have("wood") == 10 and not G.of(f)["busy"] and "топить" in G.object(g, f, "furnace", Vector2.ZERO)["info"], G.object(g, f, "furnace", Vector2.ZERO)["info"])
	g.Yard.res["wood"] = 12
	_run(26.0)
	_ok("чистая и два сырых: два слитка на двух поленьях", G.of(f)["tray"] == ["iron", "iron"] and _have("wood") == 10 and _have("pure") == 0 and _have("ore") == 1, [G.of(f), g.Yard.res])
	G.object(g, f, "furnace", U.foot(Vector2i(25, 2)))["act"].call()
	_ok("забрал", g.smithy.iron == 2)
	g.Yard.res["coal"] = 1
	g.Yard.res["pure_cu"] = 4
	_run(19.0)
	_ok("на угле вдвое быстрее: три за один", G.of(f)["tray"] == ["copper", "copper", "copper"] and _have("coal") == 0, [G.of(f), g.Yard.res])
	# только с ленты
	_clear()
	_put("waterwheel", 25, 0)
	_put("shaft", 25, 1)
	f = _put("furnace", 25, 2, {"shut": true})
	_put("belt", 24, 2, {"dir": 0, "ride": [[G.Depot.raw("coal", 1), 0.9], [G.Depot.raw("pure", 2), 0.5], [G.Depot.raw("stone", 1), 0.1]]})
	_put("bunker", 25, 3)
	g.Yard.res["pure"] = 5
	_run(20.0)
	_ok("плавит привезённое, склад цел", g.smithy.iron == 2 and _have("pure") == 5, [g.smithy.iron, g.Yard.res])
	_ok("камень не берёт и говорит", "камень" in G.object(g, f, "furnace", Vector2.ZERO)["info"], G.object(g, f, "furnace", Vector2.ZERO)["info"])


# вентилятор сквозь печь на ленту
static func _blast() -> void:
	_clear()
	_put("waterwheel", 25, 0)
	_put("shaft", 25, 1)
	_put("fan", 25, 2, {"dir": 0})
	var f := _put("furnace", 26, 2)
	_put("belt", 27, 2, {"dir": 1, "ride": [[G.Depot.raw("ore", 1), 0.5], [G.Depot.raw("ore", 1), 0.1]]})
	_put("bunker", 27, 3)
	g.Yard.res["coal"] = 1
	_run(12.0)
	_ok("два сырых куска на ленте — один слиток", g.smithy.iron == 1 and _have("ore") == 0 and G.of("27,2")["ride"].is_empty(), [g.smithy.iron, G.of("27,2"), G.of(f)])
	G.of("27,2")["ride"] = [[G.Depot.raw("pure_cu", 5), 0.0]]
	g.Yard.res["coal"] = 3
	_run(12.0)
	_ok("пачка меди разом", _have("copper") == 5, [g.Yard.res, G.of(f)])


static func _engine() -> void:
	_clear()
	var e := _put("engine", 25, 2)
	_put("shaft", 25, 3)
	g.Yard.res["wood"] = 14
	_run(1.0)
	_ok("без дела не топится", _have("wood") == 14 and not G.of(e).get("busy", false))
	var d := _put("drill", 24, 3)
	_run(1.0)
	_ok("без воды стоит", not G.runs(d) and "нет воды" in G.object(g, e, "engine", Vector2.ZERO)["info"], G.object(g, e, "engine", Vector2.ZERO)["info"])
	G.object(g, e, "engine", Vector2.ZERO)["act"].call()
	_run(1.0)
	_ok("крутит на дровах", G.runs(d) and G.net_of(d)["power"] == 16.0 and _have("wood") == 13, [G.net_of(d), _have("wood")])
	g.Yard.res["coal"] = 1
	_run(76.0, 0.5)
	_ok("на угле сильнее", G.net_of(d)["power"] == 24.0 and _have("coal") == 0, G.net_of(d))
	_run(240.0, 0.5)
	_ok("вода вышла: встала, не взорвалась", not G.runs(d) and float(G.of(e)["water"]) == 0.0, G.of(e))
	_put("vat", 26, 2, {"water": 5.0})
	_run(10.0)
	_ok("чан рядом поит", G.runs(d) and float(G.of(e)["water"]) > 100.0, G.of(e))
	g.season_force = 3
	var warm: float = g.Frost.room_of(g, "machine")
	G.object(g, e, "engine", Vector2.ZERO)["act"].call()
	_run(1.0)
	_ok("остановил: остыла", not G.runs(d) and g.Frost.room_of(g, "machine") <= warm - 15.0, [warm, g.Frost.room_of(g, "machine")])
	g.season_force = 1


# вся линия: бур, сортировщик, толчея, мойка, печь, ларь. Считаем каждый кусок
static func _line() -> void:
	_clear()
	var before := 0
	_put("engine", 24, 1, {"water": 300.0})
	g.Yard.res["coal"] = 40
	_put("shaft", 25, 1)
	_put("belt", 25, 2, {"dir": 0, "ride": []})
	_put("press", 26, 2, {"mode": 1, "shut": true})
	_put("belt", 27, 2, {"dir": 0})
	_put("belt", 28, 2, {"dir": 0})
	_put("furnace", 29, 2, {"shut": true, "fire": 24.0, "coal": true})
	_put("bunker", 29, 3)
	_put("shaft", 25, 3)
	_put("shaft", 26, 3)
	_put("shaft", 27, 3)
	_put("fan", 28, 4, {"dir": 3})
	_put("vat", 28, 3, {"water": 40.0})
	_put("shaft", 27, 4)
	for i in 4:
		G.of("25,2")["ride"].append([G.Depot.raw("ore", 2), 0.9 - i * 0.05])
	_run(110.0)
	_ok("восемь руды — двенадцать слитков", g.smithy.iron == 12, [g.smithy.iron, G.st])
	_ok("на лентах пусто", G.st.values().all(func(q): return q.get("ride", []).is_empty() and q.get("hold", []).is_empty()), G.st)


static func _keep() -> void:
	_clear()
	_put("furnace", 25, 2, {"hold": ["ore", "pure", "мусор"], "fire": 2.0, "shut": true, "coal": true})
	_put("engine", 27, 2, {"water": 120.0, "fire": 30.0})
	_put("fan", 29, 2, {"dir": 2})
	_put("press", 30, 2, {"mode": 1, "hold": ["ore"]})
	var d: Dictionary = JSON.parse_string(JSON.stringify(U.data()))
	G.fresh()
	U.restore(d)
	G = U.Gears
	_ok("всё сохранилось", G.of("25,2")["hold"] == ["ore", "pure"] and G.of("25,2")["shut"] and float(G.of("27,2")["water"]) == 120.0 and int(G.of("29,2")["dir"]) == 2 and int(G.of("30,2")["mode"]) == 1, G.st)
	G.empty(g, "25,2")
	G.empty(g, "30,2")
	_ok("разобрал — руда дома", _have("ore") == 2 and _have("pure") == 1, g.Yard.res)
	# друг видит ход, а топливо тратит только хозяин
	_clear()
	_put("engine", 24, 1, {"water": 300.0})
	_put("shaft", 25, 1)
	_put("fan", 26, 1, {"dir": 1})
	g.Yard.res["coal"] = 5
	_run(1.0)
	U.restore(JSON.parse_string(JSON.stringify(U.data().merged({"mach": G.brief()}, true))))
	G = U.Gears
	g.foreign = true
	var coal := _have("coal")
	_run(3.0)
	_ok("у друга крутится, уголь цел", G.runs("26,1") and _have("coal") == coal, [G.nets, coal])
	g.foreign = false
