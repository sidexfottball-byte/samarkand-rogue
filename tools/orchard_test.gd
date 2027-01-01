extends RefCounted
# Плодовые деревья: --scn --district=city --only=orchard_test
const City := preload("res://tools/city_test.gd")
const DT := 1.0 / 60.0
static var g


static func _ok(n: String, yes: bool, more = "") -> void:
	City._say(n, yes, str(more))


static func _tick(n := 1) -> void:
	for i in n:
		g.time += DT
		g._update_play(DT)
		for k in ["roll", "throw", "interact"]:
			g.inp[k] = false


static func run(game) -> String:
	g = game
	City.g = g
	City.bad = []
	_all()
	return "orchard ok=%s bad=%s" % [City.bad.is_empty(), " | ".join(City.bad)]


# рубим, пока не упадёт: настоящая левая кнопка с прицелом на стволе
static func _chop(p: Dictionary) -> int:
	g.hero.pos = p["pos"] + Vector2(-44, 4)
	g.hero.atk_cd = 0.0
	g.hero.atk_t = 0.0
	var n := 0
	while n < 400 and not (p.get("up", 3) == -1 or p.get("felled", false)):
		g.inp["aim"] = p["pos"] + Vector2(0, -50)
		g.inp["attack"] = true
		_tick()
		n += 1
	g.inp["attack"] = false
	_tick(40)
	return n


static func _pickup() -> void:
	for q in g.Orchard.drops.duplicate():
		g.hero.pos = q["pos"]
		_tick(3)
	_tick(4)


static func _sleep(n := 1) -> void:
	for i in n:
		g.day_n += 1
		g._garden_sync()


static func _all() -> void:
	var O = g.Orchard
	City._fresh("village")
	g.Road.whole = true
	g.tutor.finish(g)
	for m in [O, g.Supply, g.Yard, g.Works, g.Goals.Kin]:
		m.restore(null)
	g.enemies = []
	g.pantry = []
	g.Yard.bag = {}
	g.day_n = 5       # лето
	g.garden_day = 5
	O.day = -1
	_tick(2)
	# в городе
	var all: Array = g.town.props_all.filter(func(p): return p.has("tid"))
	var kinds := {}
	var cells := {}
	for p in all:
		kinds[p["tree"]] = int(kinds.get(p["tree"], 0)) + 1
		cells[p["tid"].get_slice(":", 0)] = int(cells.get(p["tid"].get_slice(":", 0), 0)) + 1
	print("ДЕРЕВЬЯ ", kinds, " ", cells)
	_ok("в городе все семь видов", kinds.size() == 7, kinds)
	_ok("в кишлаке сад", cells.get("village", 0) >= 6, cells)
	_ok("у каждого свой номер", all.map(func(p): return p["tid"]).size() == Dictionary(all.reduce(func(a, p): a[p["tid"]] = 1; return a, {})).size())
	var near: Array = all.filter(func(p): return p["tid"].begins_with("village") and p["tree"] == "olma" and p["name"] == "tut")
	_ok("яблоня в кишлаке", not near.is_empty())
	if near.is_empty():
		return
	var t: Dictionary = near[0]
	_ok("к яблоне можно подойти", g.town.path(g.town.start_pos * 48.0, t["pos"] + Vector2(0, 40)).size() > 1)
	g.hero.pos = t["pos"] + Vector2(-30, 14)
	_tick(1)
	var tg: Dictionary = g._interact_target()
	_ok("E: собрать", "Собрать яблоки" in String(tg.get("label", "")), tg.get("label", ""))
	g.inp["interact"] = true
	_tick(2)
	_ok("яблоки в запасах", g.pantry.size() == 1 and g.pantry[0]["id"] == "olma", g.pantry)
	_ok("второй раз пусто", not O.wild_ripe(g, t) and not "Собрать" in String(g._interact_target().get("label", "")))
	var n := _chop(t)
	_ok("срубил", t["up"] == -1 and t["name"] == "tonka" and t["cols"].is_empty() and n > 60 and n < 200, [n, t["up"], g.hero.ride])
	_ok("на земле поленья и семена", O.drops.filter(func(q): return q["drop"] == "wood").size() + int(g.Yard.bag.get("wood", 0)) == 5 and not O.drops.any(func(q): return q["drop"] == "fruit"), [O.drops.size(), g.Yard.bag])
	_pickup()
	_ok("дерево в сумке", int(g.Yard.bag.get("wood", 0)) == 5 and O.stock("olma", "seed") == 2 and O.drops.is_empty(), [g.Yard.bag, O.st, O.drops.size()])
	_ok("саженец из большого дерева", O.stock("olma", "sap") in [1, 2] and g.pause.entries(g).any(func(e): return e.get("id", "") == "sap:olma"), O.st)
	var ups := []
	for k in 5:
		g.day_n += 1
		_tick(1)
		ups.append(t["up"])
	_ok("вырастает снова", ups == [0, 1, 2, 3, 3] and t["name"] == "tut" and not t["cols"].is_empty(), ups)
	g.day_n = 5
	O.st["cut"] = {}
	_tick(1)
	# полная сумка: поленья ждут на земле
	var other: Dictionary = all.filter(func(p): return p["tid"].begins_with("village") and p["name"] == "tut" and p != t)[0]
	g.Yard.bag = {"wood": 127}
	_chop(other)
	_pickup()
	_ok("полная сумка: лишнее лежит", int(g.Yard.bag["wood"]) == 128 and O.drops.size() == int(O.KIND[other["tree"]]["wood"]) - 1, [g.Yard.bag, O.drops.size()])
	var holy: Array = all.filter(func(p): return p["holy"])
	_ok("у святынь не рубят", holy.is_empty() or _holy(holy[0]))
	# враг рядом: кнопка бьёт, а не рубит
	var third: Dictionary = all.filter(func(p): return p["tid"].begins_with("village") and p["name"] == "tut" and p != t and p != other)[0]
	g.hero.pos = third["pos"] + Vector2(-44, 4)
	var foe = g._enemy("guard", (g.hero.pos.x + 60.0) / 48.0, g.hero.pos.y / 48.0, [], PI)
	g.inp["aim"] = foe.pos + Vector2(0, -30)
	g.inp["attack"] = true
	O.input(g)
	_ok("навёл на стражника: это удар", g.hero.ride == null and g.inp["attack"])
	g.inp["attack"] = false
	g.enemies.erase(foe)
	# садовод
	var s: Array = g.town.cell_of("bazaar")["props"].filter(func(p): return p["name"] == "nihol_stall")
	_ok("садовод на Базаре", s.size() == 1 and g.town.path(g.town.start_pos * 48.0, s[0]["pos"] + Vector2(0, 40)).size() > 1)
	O.st["sap"] = {}
	g.hero.coins = 0
	g.bank = 0
	_ok("без монет не продаёт", O.buy(g, "olma") is String and O.stock("olma", "sap") == 0)
	g.hero.coins = 500
	for id in O.KIND:
		O.buy(g, id)
	_ok("купил все саженцы", O.KIND.keys().all(func(id): return O.stock(id, "sap") == 1) and g.hero.coins == 500 - O.KIND.keys().reduce(func(a, id): return a + O.price(id), 0), O.st)
	# свой участок
	var d: Dictionary = g.houses.doors.filter(func(q): return q["kind"] == "mine")[0]
	g.hero.coins = 5000
	g.Yard._buy(g, d)
	var lot: Dictionary = g.Yard.lot_of(d["id"])
	lot["land"] = g.Yard.Land.OLD.duplicate()
	g.houses.enter(g, d)
	_tick(30)
	_ok("на своём участке", g.houses.on and g.Yard.here(g) == lot)
	g.enemies = []
	var Y = g.Yard
	var spots := [Vector2i(0, 9), Vector2i(3, 9), Vector2i(0, 5), Vector2i(3, 5), Vector2i(20, 9), Vector2i(23, 9), Vector2i(20, 5)]
	var i := 0
	for id in O.KIND:
		O.choice = id
		O.from = "sap"
		g.hero.ride = null
		g.hero.pos = Y.foot(g, spots[i]) + Vector2(-46, -24)
		g.hero.face = 0.0
		_tick(1)
		_ok("подсказка посадки " + id, g.Stead.near.get("kind", "") == "hole" and O.choice == id, g.Stead.near)
		g.inp["interact"] = true
		_tick(2)
		_ok("посажено " + id, O.stock(id, "sap") == 0 and lot["beds"].get(Y.key(spots[i]), {}).get("crop", "") == id, lot["beds"])
		i += 1
	_ok("у ворот нельзя", not O.room(g, lot, Y.GATE) and not O.room(g, lot, Y.GATE + Vector2i(0, -2)))
	_ok("вплотную нельзя", not O.room(g, lot, Vector2i(1, 9)))
	var bed: Dictionary = lot["beds"][Y.key(spots[0])]
	_ok("саженец", O.stage(bed) == 1, bed)
	# без воды стоит, но не гибнет; с водой растёт
	_sleep(1)      # в день посадки полит
	var grown := int(bed["grow"])
	_sleep(3)
	_ok("без воды ждёт", int(bed["grow"]) == grown and not bed["rot"], bed)
	g.day_n = 17
	g.garden_day = 17
	bed["watered"] = 16
	g.hero.ride = null
	g.hero.pos = Y.foot(g, spots[0]) + Vector2(-40, -10)
	_tick(1)
	_ok("просит воды", "полить" in String(g.Stead.near.get("verb", "")), g.Stead.near.get("verb", ""))
	g.inp["interact"] = true
	_tick(2)
	_ok("полил", int(bed["watered"]) == g.day_n)
	bed["grow"] = maxi(int(bed["grow"]), 3)      # тёплых дней в году семь: успеть и вырастить, и собрать дважды
	var days := 0
	while not O.ripe(g, bed) and days < 12:
		for b in lot["beds"].values():
			b["watered"] = g.day_n
		_sleep()
		days += 1
	_ok("яблоня с плодами", O.stage(bed) == 3 and days <= 5, [days, bed])
	# сохранение и загрузка на полпути
	var keep = JSON.parse_string(JSON.stringify([Y.data(), O.data()]))
	Y.restore(keep[0])
	O.restore(keep[1])
	lot = Y.lot_of(d["id"])
	bed = lot["beds"][Y.key(spots[0])]
	_ok("сад сохраняется", lot["blocks"].values().filter(func(b): return b[0] == "orch").size() == 6 and O.ripe(g, bed) and O.stock("olma", "seed") == 2, [lot["beds"], O.st])
	Y.rebuild(g)
	g.pantry = []
	g.hero.ride = null
	g.hero.pos = Y.foot(g, spots[0]) + Vector2(-40, -10)
	_tick(1)
	g.inp["interact"] = true
	_tick(2)
	_ok("собрал свои яблоки", g.pantry.size() == 2 and not O.ripe(g, bed) and O.stage(bed) == 3, [g.pantry, bed])
	_sleep(3)
	_ok("через три дня снова", O.ripe(g, bed), [bed, g.season()])
	# зимой спит
	g.day_n = 16
	_ok("зимой плодов нет", g.season() == 3 and not O.ripe(g, bed))
	g.day_n = 18
	# все стадии и сезоны рисуются
	for q in [4, 7, 12, 17]:
		g.day_n = q
		for id in O.TREES:
			for f in [true, false]:
				var shot: Array = O.look(g, id, f, g.season())
				var im: Texture2D = g.Pix.tex(O._tex_name(shot), int(shot[1]))
				_ok("картинка %s %d" % [id, q], im != null and im.get_width() > 60, im)
	g.day_n = 20
	# рубка на своей земле
	Y.bag = {}
	Y.res["wood"] = 0
	O.st["sap"] = {}
	var p: Dictionary = g.props.filter(func(q): return q.get("block", "") == Y.key(spots[0]))[0]
	var was: int = O.stock("olma", "seed")
	g.pantry = []
	n = _chop(p)
	_ok("срубил свою", not lot["blocks"].has(Y.key(spots[0])) and not lot["beds"].has(Y.key(spots[0])), n)
	_pickup()
	_ok("доски и семена в сумку, яблоки в корзину", int(Y.bag.get("wood", 0)) == 5 and O.stock("olma", "seed") == was + 2 and g.pantry.size() == 2, [Y.res, O.st, g.pantry.size()])
	# из семени: с ростка
	O.choice = "olma"
	O.from = "seed"
	g.hero.pos = Y.foot(g, spots[0]) + Vector2(-46, -24)
	g.hero.face = 0.0
	_tick(1)
	g.inp["interact"] = true
	_tick(2)
	bed = lot["beds"].get(Y.key(spots[0]), {})
	_ok("семя: росток", not bed.is_empty() and O.stage(bed) == 0, bed)
	# лоза
	var vine: Dictionary = g.props.filter(func(q): return q.get("id", "") == "vine")[0]
	_chop(vine)
	_pickup()
	_ok("лозу тоже можно срубить", O.stock("uzum", "seed") >= 1 and not lot["blocks"].values().any(func(b): return b[0] == "vine"))
	# постройка на месте дерева возвращает саженец
	var had: int = O.stock("tut", "sap") + O.stock("orik", "sap")
	Y.Estate.set_up(g, lot, "garden")
	Y.Estate.set_up(g, lot, "store")
	_ok("под стройкой дерево не пропало", lot["blocks"].values().filter(func(b): return b[0] == "orch").size() + O.stock("tut", "sap") + O.stock("orik", "sap") - had >= 1)
	# работник сам собирает
	lot["blocks"]["-2,2"] = ["cot", 3]
	g.bank = 500
	g.pantry = []
	for k in 6:
		_sleep()
	_ok("работник собирает фрукты", g.pantry.any(func(it): return it["id"] in O.TREES), g.pantry)
	g.day_n += 9
	var news: String = g._garden_sync()
	_ok("порча одной строкой", news.length() < 420, news)
	# битое сохранение
	O.restore({"sap": {"olma": "x", "нет": 3, "tut": -2}, "seed": [], "cut": {"a": "b"}, "got": 5})
	_ok("битое сохранение", O.st["sap"].is_empty() and O.st["seed"].is_empty() and O.st["cut"].is_empty())
	for m in [O, g.Supply, g.Yard, g.Works, g.Goals.Kin]:
		m.restore(null)


static func _holy(p: Dictionary) -> bool:
	g.hero.pos = p["pos"] + Vector2(-44, 4)
	g.inp["aim"] = p["pos"] + Vector2(0, -50)
	g.inp["attack"] = true
	g.Orchard.input(g)
	var ok: bool = g.hero.ride == null
	g.inp["attack"] = false
	return ok
