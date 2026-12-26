extends RefCounted
# Помощники: поливалка, точило, мельница, кормушка, подъёмник, сигналка.
# Проверка: godot --headless --fixed-fps 60 --path . -- --scn --district=city --only=chores_test

static var g
static var U
static var G
static var C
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
	_put("waterwheel", 25, 0)
	_put("shaft", 25, 1)


static func _run(sec: float, step := 0.1) -> void:
	for i in ceili(sec / step):
		g.clock += step
		G.tick(g, step)


static func _info(k: String, id: String) -> String:
	return G.object(g, k, id, Vector2.ZERO)["info"]


static func run(game) -> String:
	g = game
	bad = []
	U = g.Yard.Burrow
	G = U.Gears
	C = G.Chores
	g.city_on = true
	g.Yard.restore(null)
	g.jail = null
	g.pantry = []
	g.larder = {}
	g.hero.inv = []
	g.hero.bag = []
	g._enter_lair()
	g.scene = null
	g.inspect = null
	g.den.crawl = 0.0
	for id in ["machine", "plant", "boiler"]:
		g.bank = 9000
		U.Rooms.open(g, id)
	g.bank = 1000
	g.garden_day = g.day_n
	g.Cellar.upto = g.day_n
	_no_land()
	_water()
	_grind()
	_flour()
	_feed()
	_lift()
	_alarm()
	_save()
	g.Yard.restore(null)
	g.Herd.own = []
	g.larder = {}
	g.pantry = []
	return "chores ok=%s bad=%s" % [bad.is_empty(), bad]


static func _no_land() -> void:
	_clear()
	for q in [["pump", 24, 1], ["feeder", 26, 1], ["mill", 25, 2]]:
		_put(q[0], q[1], q[2])
	_run(12.0)
	_ok("без участка молчат и не падают", "нет" in _info("24,1", "pump") and "нет" in _info("26,1", "feeder") and "нет зерна" in _info("25,2", "mill"), [_info("24,1", "pump"), _info("26,1", "feeder")])


static func _water() -> void:
	var ids := []
	for i in 14: ids.append("bed")
	var lot: Dictionary = g._plot(ids)
	var beds := []
	for k in lot["blocks"]:
		var b: Dictionary = g.Stead.bed(lot, k)
		b.merge({"crop": "qovun", "grow": 0, "dry": 0, "watered": g.day_n - 1, "rot": false}, true)
		beds.append(b)
	_clear()
	_put("pump", 24, 1)
	_run(1.0)
	_ok("поливает", "сухих ещё 14" in _info("24,1", "pump"), _info("24,1", "pump"))
	_run(80.0)
	_ok("политы все", beds.all(func(b): return b["watered"] == g.day_n), _info("24,1", "pump"))
	# проспал три дня подряд: одна поливалка держит двенадцать грядок, две лишние сгнили
	g.day_n += 3
	g._garden_sync()
	_ok("за три дня двенадцать целы, две сгнили", beds.filter(func(b): return not b["rot"]).size() == 12 and beds.filter(func(b): return not b["rot"]).all(func(b): return b["grow"] >= 2), beds.map(func(b): return [b["rot"], b["grow"]]))
	# встало колесо: как раньше, без полива гниёт
	for b in beds:
		b.merge({"crop": "piyoz", "grow": 0, "dry": 0, "watered": g.day_n - 1, "rot": false}, true)
	U.lot["blocks"].erase("25,0")
	U.rebuild()
	g.day_n += 3
	g._garden_sync()
	_ok("без силы не поливает", beds.all(func(b): return b["rot"]))


static func _grind() -> void:
	_clear()
	_put("grindstone", 24, 1)
	g.Mettle.worn = {"pchak": 5} if g.Mettle.ATK.has("pchak") else {}
	var w: String = g.Mettle.hand(g)
	g.kits_own = g.kits_own
	var own: Array = g.smithy.own(g).map(func(id): return g.Mettle.wid(g, id))
	var mine: String = own.filter(func(q): return g.Mettle.ATK.has(q))[0] if own.any(func(q): return g.Mettle.ATK.has(q)) else ""
	if mine != "":
		g.Mettle.worn = {mine: 3}
		_run(5.0)
		_ok("точит своё", int(g.Mettle.worn.get(mine, 0)) == 2, [mine, w, g.Mettle.worn, _info("24,1", "grindstone")])
		_run(10.0)
		_ok("наточил до новой", not g.Mettle.worn.has(mine), g.Mettle.worn)
	# чужое из сундука рядом
	_put("sunduk", 23, 1)
	U.lot["boxes"]["23,1"] = {"0": {"k": "weapon", "id": "halberd", "list": [{"k": "weapon", "id": "halberd", "dur": 2, "max": 6, "src": ""}]}}
	_run(60.0)
	_ok("точит и то, что в сундуке, но не выше новой", int(U.lot["boxes"]["23,1"]["0"]["list"][0]["dur"]) == 6 and "всё острое" in _info("24,1", "grindstone"), U.lot["boxes"])


static func _flour() -> void:
	_clear()
	g.larder = {}
	var f := func(n: int) -> Array:
		var out := []
		for i in n: out.append(g.Stead.blank().merged({"crop": "bugdoy", "grow": 3}, true))
		return out
	g.Yard.Land.reap(g, f.call(4))
	_ok("без мельницы как раньше", int(g.larder["un"]) == 4 and C.grain == 0, g.larder)
	_put("mill", 24, 1)
	g.Yard.Land.reap(g, f.call(4))
	_ok("с мельницей зерно ждёт", int(g.larder["un"]) == 4 and C.grain == 4)
	_run(45.0)
	_ok("намолола вдвое", int(g.larder["un"]) == 12 and C.grain == 0, [g.larder, C.grain])
	C.grain = 5
	g.Yard.take(g, U.lot, U.cell("24,1"))
	_ok("разобрал: зерно не пропало", int(g.larder["un"]) == 17 and C.grain == 0, g.larder)


static func _feed() -> void:
	g._plot(["byre"])
	_clear()
	g.pantry = []
	g.Herd.own = []
	for kind in ["cow", "hen", "sheep"]:
		if g.Herd.KIND.has(kind):
			g.Herd.own.append({"kind": kind, "fed": g.day_n - 1, "n": 0, "ready": true})
	var heads: int = g.Herd.own.size()
	_put("feeder", 24, 1)
	var bank: int = g.bank
	_run(50.0)
	_ok("накормила за монету с головы", g.Herd.hungry(g).is_empty() and g.bank == bank - heads, [bank, g.bank, heads])
	_ok("собрала всё", g.Herd.own.all(func(a): return not a["ready"]) and g.pantry.size() == g.Herd.own.reduce(func(s, a): return s + int(g.Herd.KIND[a["kind"]]["n"]), 0), g.pantry)
	# рядом яхчал: молоко сразу туда
	_put("yaxchal", 23, 1)
	g.pantry = []
	for a in g.Herd.own: a["ready"] = true
	_run(30.0)
	_ok("в яхчал", not U.lot["boxes"].get("23,1", {}).is_empty() and g.pantry.is_empty(), [U.lot["boxes"], g.pantry])
	# проспал дни: сыты каждый день
	for a in g.Herd.own: a.merge({"ready": false, "n": 0}, true)
	g.day_n += 2
	g._garden_sync()
	_ok("кормит, пока вор спит", g.Herd.own.all(func(a): return int(a["n"]) == 2 or a["ready"] or int(a["fed"]) == g.day_n - 1), g.Herd.own)


static func _lift() -> void:
	var lot: Dictionary = g._plot(["counter", "counter", "till"])
	_clear()
	_put("lift", 24, 1)
	_put("sunduk", 23, 1)
	U.lot["boxes"]["23,1"] = {"0": {"k": "loot", "id": "suzani", "list": [{"id": "suzani", "from": ""}, {"id": "suzani", "from": ""}]},
		"1": {"k": "pouch", "id": "mat:stone", "list": range(12).map(func(_i): return {})}, "2": {"k": "food", "id": "non", "list": [{"k": "food", "id": "non", "bad": true}]},
		"3": {"k": "pouch", "id": "thing:divan", "list": [{}]}}
	_run(12.0)
	var goods: Array = lot["shop"]["goods"]
	_ok("поднял только добычу", goods.size() == 2 and goods.all(func(x): return x["id"] == "suzani" and x["hot"]) and U.lot["boxes"]["23,1"].size() == 3, [goods, U.lot["boxes"]])
	G.of("24,1")["take"] = "all"
	_run(20.0)
	var stone := 0
	for x in goods:
		if x["id"] == "mat:stone": stone += g.Wares.count(x)
	_ok("всё подряд: камень пачками, порченое и мебель остались", stone == 12 and U.lot["boxes"]["23,1"].size() == 2, [goods, U.lot["boxes"]])
	# с ленты
	_put("belt", 26, 1, {"dir": 0, "ride": [[{"k": "loot", "id": "suzani", "list": [{"id": "suzani", "from": ""}]}, 0.5]]})
	_put("lift", 27, 1)
	var n := goods.size()
	_run(10.0)
	_ok("с ленты в лавку", goods.size() == n + 1 and G.Depot.loads(G.of("26,1")).is_empty(), G.st)
	# лавки нет: ничего не берёт
	g.Yard.lots = []
	U.lot["boxes"]["23,1"] = {"0": {"k": "loot", "id": "suzani", "list": [{"id": "suzani", "from": ""}]}}
	_run(10.0)
	_ok("без лавки вещь на месте", U.lot["boxes"]["23,1"].size() == 1 and "лавки нет" in _info("24,1", "lift"), _info("24,1", "lift"))


static func _alarm() -> void:
	var lot: Dictionary = g._plot(["counter", "counter", "till"])
	lot["shop"]["till"] = 400
	_clear()
	_put("siren", 28, 3)
	_put("wire", 29, 3)
	var j := _put("jar", 30, 3)
	_run(0.5)
	_ok("без заряда не сторожит", not C.scare(g, lot) and "мало заряда" in _info("28,3", "siren"))
	G.of(j)["charge"] = 400.0
	_run(0.2)
	var was := JSON.stringify(lot["blocks"])
	g.Shop.raid(g, lot, "bandits", false, false)
	_ok("разбойники ушли ни с чем", int(lot["shop"]["till"]) == 400 and JSON.stringify(lot["blocks"]) == was and float(G.of(j)["charge"]) < 270.0 and C.ring > 0.0, [lot["shop"]["till"], G.of(j)])
	g.Shop.raid(g, lot, "bandits", false, false)
	_ok("заряда на второй раз не хватило", int(lot["shop"]["till"]) < 400, lot["shop"]["till"])
	G.of(j)["charge"] = 500.0
	g.Shop.raid(g, lot, "guards", false, false)
	_ok("от стражи не спасает", float(G.of(j)["charge"]) > 490.0)
	# воришка в лавке: дверь для него заперта, вещь возвращается, хозяин ходит свободно
	G.of(j)["charge"] = 200.0
	var x := {"id": "suzani", "day": g.day_n, "hot": false}
	lot["shop"]["goods"] = [x]
	var e = g._civ("citizen", "citizen2", g.hero.pos + Vector2(60, 0))
	e.job = {"good": x, "who": "thief", "step": "eye", "t": 0.0}
	g.Shop.Guests.grab(g, lot, e)
	_ok("дверь заперта, заряд ушёл", e.job.has("locked") and float(G.of(j)["charge"]) < 145.0, [e.job, G.of(j)])
	G.of("28,3")["off"] = true
	_ok("выключена — молчит", not C.alert(g, 1.0))


static func _save() -> void:
	_clear()
	_put("mill", 24, 1)
	_put("lift", 26, 1, {"take": "food"})
	C.grain = 7
	U.restore(JSON.parse_string(JSON.stringify(U.data())))
	_ok("зерно и выбор сохранились", C.grain == 7 and G.of("26,1")["take"] == "food")
	g.foreign = true
	_run(12.0)
	_ok("у друга не мелет", C.grain == 7)
	g.foreign = false
	C.grain = 0
