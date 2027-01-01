extends RefCounted
# Логово растёт по сюжету (nest.gd): --scn --district=city --only=nest_test
static var g
static var bad := []


static func _ok(what: String, good: bool, more = "") -> void:
	if not good:
		bad.append("%s %s" % [what, str(more)])


# вещи в логове без подарочного столика и самовара: их ставит tableware.gd
static func _things() -> int:
	return g.Yard.Burrow.lot["blocks"].values().filter(func(b): return not b[0] in ["table_low", "samovar"]).size()


static func _count(id: String) -> int:
	return g.Yard.Burrow.lot["blocks"].values().filter(func(b): return b[0] == id).size()


static func _again() -> void:
	var U = g.Yard.Burrow
	U.restore(JSON.parse_string(JSON.stringify(U.data())))
	U.furnish(g)


static func _home(sec: float) -> void:
	g._enter_lair()
	for i in int(sec * 20.0):
		g.den.update(g, 0.05)


static func run(game) -> String:
	g = game
	bad = []
	g.save_path = "user://nest_test.json"
	var Y = g.Yard
	var U = Y.Burrow
	var N = U.Nest
	g.city_on = true
	g.jail = null
	g.inspect = null
	g.scene = null
	g.pen = []
	g.furn_stock = {}
	for k in g.inp:
		if g.inp[k] is bool:
			g.inp[k] = false
	g.inp["move"] = Vector2.ZERO
	var won: Dictionary = g.Bosses.beaten.duplicate()
	var runs: int = g.runs
	g.Bosses.beaten = {}
	g.runs = 0
	N.force = true
	Y.restore(null)
	Y.crates = {}
	_home(3.0)
	_ok("новая игра: мало вещей", _things() == N.FIRST.size() and U.ready, U.lot["blocks"])
	_ok("лежанка есть", _count("kurpacha") == 1 and _count("master") == 1 and _count("rack") == 1)
	_ok("наковальня для первой сабли", _count("anvil") == 1)
	_ok("верстака, горна и кухни нет", _count("workbench") + _count("horn") + _count("kazan") == 0)
	_ok("комнаты закрыты", not U.open(Vector2i(-1, 3)) and not U.open(Vector2i(13, 2)) and U.Grow.ids() == ["hall"], U.Grow.ids())
	var shut: Array = U.Rooms.doors(g).map(func(d): return d["id"])
	_ok("видны доски", "kitchen" in shut and "workshop" in shut and not "bath" in shut and not "bed" in shut, shut)
	_again()
	_ok("сохранение: ничего само не встало", _count("workbench") + _count("horn") == 0 and N.done.is_empty(), N.done)
	# к каждой вещи можно подойти, проходы и туннель свободны
	for q in N.FIRST:
		var at: Vector2 = U.foot(q[1])
		_ok("подойти " + q[0], [Vector2(-52, 0), Vector2(52, 0), Vector2(0, 30), Vector2(0, -52)].any(func(d): return U.clear_at(at + d)))
	g.bank = 100
	_ok("без денег не открыть", not N.buy(g, "kitchen") and g.bank == 100)
	# первый босс — верстак
	g.Bosses.beaten["bazaar"] = "force"
	_home(0.8)
	_ok("не сразу", _count("workbench") == 0)
	_home(3.0)
	_ok("Базар: верстак", _count("workbench") == 1 and N.has("bench"), N.done)
	_home(3.0)
	_ok("второй раз не дают", _count("workbench") == 1)
	# сразу два босса: по очереди
	g.Bosses.beaten["slums"] = "trick"
	g.Bosses.beaten["registan"] = "force"
	_home(3.0)
	_ok("Трущобы: мастерская", N.has("workshop") and _count("horn") == 1 and _count("anvil") == 1 and U.open(Vector2i(13, 2)))
	_ok("стол и верстак переехали", U.lot["blocks"].get("15,0", [""])[0] == "anvil" and U.lot["blocks"].get("18,0", [""])[0] == "master" and U.lot["blocks"].get("15,3", [""])[0] == "workbench" and _count("master") == 1, U.lot["blocks"])
	_ok("кухня чуть позже", not N.has("kitchen"))
	for i in 100:
		g.den.update(g, 0.05)
	_ok("Регистан: кухня", N.has("kitchen") and _count("kazan") == 1 and _count("tandir") == 1 and _count("larder") == 1)
	shut = U.Rooms.doors(g).map(func(d): return d["id"])
	_ok("дальше обычные лазы", "bed" in shut and "bath" in shut and "trophies" in shut and not "kitchen" in shut, shut)
	_ok("проходы", [Vector2i(-1, 3), Vector2i(11, 3)].all(func(c): return U.can_stand(U.foot(c) - Vector2(0, 20))))
	_ok("трофеев ещё нет", N.prizes(g).is_empty())
	g.Bosses.beaten["observatory"] = "force"
	_home(3.0)
	_ok("Обсерватория: комната трофеев", U.Rooms.done("trophies") and N.prizes(g).size() == 4 and N.prizes(g).all(func(p): return p["won"]), N.prizes(g).size())
	_ok("полки в ней стоят", _count("trophy") == 2, _count("trophy"))
	# пройти туда ногами
	var p: Vector2 = U.foot(Vector2i(9, 1)) + Vector2(24, -20)
	g.den.pos = p
	for i in 60:
		g.den.pos = g.den.walk(g.den.pos, Vector2(0, -8), U.solids)
	_ok("дошёл до трофеев", U.at(g.den.pos).y <= -5, U.at(g.den.pos))
	var many: int = U.lot["blocks"].size()
	_again()
	_home(3.0)
	_ok("сохранение целое", U.lot["blocks"].size() == many and N.done.size() == 3 and U.Rooms.done("trophies"), [many, U.lot["blocks"].size(), N.done])
	# раньше срока за монеты, босс потом второй раз не даёт
	g.Bosses.beaten = {}
	Y.restore(null)
	Y.crates = {}
	_home(1.0)
	g.bank = 300
	_ok("кухня за монеты", N.buy(g, "kitchen") and g.bank == 50 and _count("kazan") == 1 and _count("jug") == 1)
	g.Bosses.beaten["registan"] = "force"
	_home(3.0)
	_ok("босс не удваивает", _count("kazan") == 1)
	# место занято: вещь не пропадает
	Y.restore(null)
	Y.crates = {}
	g.Bosses.beaten = {}
	_home(1.0)
	for x in 11:
		for y in 7:
			if not U.kept(Vector2i(x, y)) and not U.lot["blocks"].has(U.key(Vector2i(x, y))):
				U.lot["blocks"][U.key(Vector2i(x, y))] = ["stool", 1]
	N.open(g, "bench")
	_ok("занято — в запас", _count("workbench") == 0 and Y.crates.get("workbench", 0) == 1, Y.crates)
	# старое сохранение без строки nest: всё на месте, прибавляется только комната трофеев
	N.force = false
	Y.restore(null)
	U.furnish(g)
	N.force = true
	var old: Dictionary = JSON.parse_string(JSON.stringify(U.data()))
	old.erase("nest")
	U.restore(old)
	U.furnish(g)
	_ok("старое сохранение", N.has("bench") and N.has("kitchen") and U.Grow.ids() == ["hall", "kitchen", "workshop"] and _count("horn") == 1)
	g.Bosses.beaten = {"bazaar": "force", "slums": "force", "registan": "force", "observatory": "force"}
	var was: int = _things()
	_home(4.0)
	_ok("старому только трофеи", U.Rooms.done("trophies") and _count("horn") == 1 and _count("workbench") == 1 and _things() == was + 5, [was, _things()])
	N.force = false
	g.Bosses.beaten = won
	g.runs = runs
	Y.restore(null)
	return "nest ok=%s bad=%s" % [bad.is_empty(), bad]
