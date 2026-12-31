extends RefCounted
# Механизмы логова: --scn --district=city --only=gears_test
# Линии вращения и запас силы, скорость, пила, бур, пресс, лента и ларь, котёл с трубами, ток, кувшины, молния, работа без вора, сохранение.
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


# прошло sec секунд игры, вор дома
static func _run(sec: float, step := 0.1) -> void:
	for i in int(sec / step):
		g.clock += step
		G.tick(g, step)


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
	_ok("в машинном зале уже крутится колесо", U.lot["blocks"].values().any(func(b): return b[0] == "waterwheel"))
	_lines()
	_make()
	_belts()
	_heat()
	_volts()
	_gone()
	_keep()
	_build()
	g.air.forced = -1
	g.season_force = -1
	g.mode = "play"
	U.fresh()
	U.lot = old
	U.rebuild()
	g.clock = clock
	g.city_on = false
	g._new_run()
	return "gears ok=%s bad=%s" % [City.bad.is_empty(), str(City.bad)]


static func _lines() -> void:
	_clear()
	_put("waterwheel", 25, 0)
	_put("shaft", 25, 1)
	_put("shaft", 25, 2)
	var box := _put("gearbox", 25, 3)
	var d := _put("drill", 24, 3)
	_run(0.5)
	_ok("одна линия, силы хватает", G.nets.size() == 1 and G.runs(d) and G.net_of(d)["power"] == 12.0 and G.net_of(d)["load"] == 5.0, G.nets)
	G.object(g, box, "gearbox", Vector2.ZERO)["act"].call()
	_run(0.5)
	_ok("на второй скорости берёт вдвое", G.net_of(d)["load"] == 10.0 and G.runs(d))
	G.object(g, box, "gearbox", Vector2.ZERO)["act"].call()
	_run(0.5)
	_ok("не хватило силы: встала вся линия", not G.runs(d) and "силы 12, а надо 15" in G.state(g, d), G.state(g, d))
	U.lot["blocks"].erase("25,2")
	G.dirty = true
	_run(0.5)
	_ok("вал убрали: крутить нечем", G.nets.size() == 2 and "нечем крутить" in G.state(g, d), G.state(g, d))
	var c := _put("crank", 25, 2)
	G.object(g, c, "crank", Vector2.ZERO)["act"].call()
	_run(1.0)
	_ok("рукоятка заводится", float(G.of(c)["wound"]) > 28.0 and G.net_of(d)["power"] == 17.0, G.net_of(d))
	_run(31.0)
	_ok("завод кончился", float(G.of(c)["wound"]) == 0.0)
	g.air.forced = 0
	var calm: float = G.wind(g)
	g.air.forced = 3
	_ok("в бурю ветряк сильнее", G.wind(g) > calm + 5.0, [calm, G.wind(g)])
	g.air.forced = 0


static func _make() -> void:
	_clear()
	_put("waterwheel", 25, 0)
	_put("shaft", 25, 1)
	var s := _put("saw", 25, 2)
	var p := _put("poplar", 24, 2)
	_run(110.0)
	_ok("тополь растёт", float(G.of(p)["grow"]) > 2.5 and float(G.of(p)["grow"]) < 3.0, G.of(p))
	_run(20.0)
	_ok("пила спилила: три бревна", G.of(s).get("tray", []) == ["wood", "wood", "wood"] and float(G.of(p)["grow"]) < 1.0, [G.of(s), G.of(p)])
	var had: int = g.Yard.res["wood"]
	G.object(g, s, "saw", U.foot(Vector2i(25, 2)))["act"].call()
	_ok("забрал руками", g.Yard.res["wood"] == had + 3 and G.of(s)["tray"].is_empty())
	_clear()
	_put("waterwheel", 25, 0)
	_put("shaft", 25, 1)
	var pr := _put("press", 25, 2)
	g.Yard.res["clay"] = 1
	g.Yard.bag = {}
	_run(16.0)
	_ok("пресс: глина стала кирпичом", G.of(pr).get("tray", []) == ["brick"] and g.Yard.res["clay"] == 0, [G.of(pr), g.Yard.res])
	_run(20.0)
	_ok("без глины ждёт", G.of(pr)["tray"].size() == 1 and "нет глины" in G.object(g, pr, "press", Vector2.ZERO)["info"])


static func _belts() -> void:
	_clear()
	_put("waterwheel", 31, 0)
	_put("shaft", 31, 1)
	var d := _put("drill", 32, 1)
	_put("belt", 32, 2, {"dir": 1})
	_put("belt", 32, 3, {"dir": 2})
	_put("belt", 31, 3, {"dir": 2})
	_put("bunker", 30, 3)
	_ok("бур упёрся в землю", G.face("32,1") == Vector2i.RIGHT, G.face("32,1"))
	var stone: int = g.Yard.res["stone"]
	var iron: int = g.smithy.iron
	_run(300.0)
	_ok("лента довезла до ларя", g.Yard.res["stone"] >= stone + 4 and int(g.Yard.res.get("ore", 0)) == 0 and int(g.Yard.res.get("ore_cu", 0)) >= 1 and g.smithy.iron == iron and G.of(d)["tray"].is_empty(), [g.Yard.res, g.smithy.iron - iron])
	G.object(g, "31,3", "belt", Vector2.ZERO)["act"].call()
	_ok("лента поворачивается", int(G.of("31,3")["dir"]) == 3)
	_run(500.0)
	_ok("тупик: копится, но не бесконечно", G.of(d)["tray"].size() > 0 and G.of(d)["tray"].size() <= G.TRAY and G.of("31,3")["ride"].size() <= 3, [G.of(d), G.of("31,3")])


static func _heat() -> void:
	_clear()
	g.season_force = 3
	var cold: float = g.Frost.room_of(g, "boiler")
	var next: float = g.Frost.room_of(g, "plant")
	_put("waterwheel", 25, 20)
	_put("shaft", 25, 21)
	var b := _put("boiler", 25, 22)
	for y in range(16, 23):
		_put("pipe", 27, y)
	_put("pipe", 26, 22)
	g.Yard.res["wood"] = 1
	_run(2.0)
	_ok("котёл топится дровами", g.Yard.res["wood"] == 0 and G.of(b)["busy"])
	_ok("в котельной тепло, по трубе и в цеху", g.Frost.room_of(g, "boiler") >= cold + 40.0 and g.Frost.room_of(g, "plant") >= next + 30.0, [cold, g.Frost.room_of(g, "boiler"), next, g.Frost.room_of(g, "plant")])
	_run(G.LOG + 2.0, 0.5)
	_ok("дрова прогорели, остыл", not G.of(b)["busy"] and g.Frost.room_of(g, "boiler") == cold, G.of(b))
	g.season_force = 1


static func _volts() -> void:
	_clear()
	_put("waterwheel", 25, 0)
	_put("shaft", 25, 1)
	var dy := _put("dynamo", 25, 2)
	_put("wire", 26, 2)
	var l := _put("bulb", 27, 2)
	var j := _put("jar", 26, 3)
	_run(3.0)
	_ok("лампа горит, кувшин копит", G.lit(l) and float(G.of(j)["charge"]) > 15.0, [G.wires, G.of(j)])
	_ok("лампа светит логову", G.lamps().size() == 1)
	G.of(j)["charge"] = 100.0
	U.lot["blocks"].erase("25,1")
	G.dirty = true
	_run(20.0)
	_ok("динамо встало, горит от кувшина", not G.runs(dy) and G.lit(l) and float(G.of(j)["charge"]) < 85.0, G.of(j))
	_run(100.0)
	_ok("кувшин сел, погасла", not G.lit(l), G.of(j))
	_put("wire", 27, 3)
	_put("wire", 28, 3)
	_put("wire", 28, 2)
	_put("wire", 28, 1)
	_put("spire", 28, 0)
	_run(0.5)
	G.strike(g)
	_ok("молния зарядила кувшин", float(G.of(j)["charge"]) == G.JAR, G.of(j))
	_run(1.0)
	_ok("и лампа снова горит", G.lit(l))
	G.object(g, l, "bulb", Vector2.ZERO)["act"].call()
	_ok("выключил", not G.lit(l))
	_put("heater", 29, 3)
	g.season_force = 3
	var was: float = g.Frost.room_of(g, "machine")
	_run(1.0)
	_ok("электропечь греет", g.Frost.room_of(g, "machine") >= was + 25.0, [was, g.Frost.room_of(g, "machine")])
	g.season_force = 1


# вор в городе: механизмы работают, дома скажут, что наделали
static func _gone() -> void:
	_clear()
	_put("waterwheel", 31, 0)
	_put("shaft", 31, 1)
	_put("drill", 32, 1)
	_put("bunker", 32, 2)
	g.clock = 100.0
	G.tick(g, 0.0)
	g.mode = "play"
	var stone: int = g.Yard.res["stone"]
	for i in 200:
		g.clock += 3.0
		G.away(g)
	_ok("работают без вора", g.Yard.res["stone"] >= stone + 7 and int(g.Yard.res.get("ore_cu", 0)) >= 3, [g.Yard.res["stone"] - stone, g.Yard.res["ore"]])
	g.mode = "lair"
	g.lair_msg = ""
	g.clock += 0.1
	G.tick(g, 0.1)
	_ok("дома рассказали", g.lair_msg.begins_with("Механизмы наработали"), g.lair_msg)
	# сон: сутки одним махом, и это быстро
	var t := Time.get_ticks_msec()
	g.day_n += 1
	G.tick(g, 0.1)
	_ok("сутки считаются быстро", Time.get_ticks_msec() - t < 900, Time.get_ticks_msec() - t)


static func _keep() -> void:
	_clear()
	_put("belt", 26, 3, {"dir": 3, "ride": [["iron", 0.5]]})
	_put("jar", 26, 4, {"charge": 321.0})
	_put("saw", 27, 4, {"tray": ["wood", "мусор"]})
	var d: Dictionary = JSON.parse_string(JSON.stringify(U.data()))
	G.fresh()
	U.restore(d)
	G = U.Gears
	_ok("всё сохранилось", int(G.of("26,3")["dir"]) == 3 and G.of("26,3")["ride"].size() == 1 and float(G.of("26,4")["charge"]) == 321.0 and G.of("27,4")["tray"] == ["wood"], G.st)
	# друг по сети видит то же самое, а письмо не меняется каждый миг
	_clear()
	_put("waterwheel", 31, 0)
	_put("shaft", 31, 1)
	_put("dynamo", 31, 2)
	_put("wire", 31, 3)
	_put("bulb", 30, 3)
	_put("shaft", 32, 1)
	_put("poplar", 26, 5)
	_run(1.0)
	var mail := JSON.stringify(G.brief())
	_run(2.0)
	_ok("другу лишнего не шлём", JSON.stringify(G.brief()) == mail, [mail, G.brief()])
	U.restore(JSON.parse_string(JSON.stringify(U.data().merged({"mach": G.brief()}, true))))
	g.foreign = true
	var wood: int = g.Yard.res["wood"]
	_run(3.0)
	_ok("у друга всё крутится, но добывает хозяин", G.runs("31,2") and G.lit("30,3") and g.Yard.res["wood"] == wood and G.stamp < 0.0, [G.nets, G.wires])
	g.foreign = false
	U.restore({"dug": [], "mach": {"st": {"0,0": 5, "bad": {}}, "stamp": 1.0}})
	_ok("битое не ломает", G.st.is_empty())
	U.fresh()
	U.furnish(g)
	for id in ["machine", "plant", "boiler"]:
		g.bank = 9000
		U.Rooms.open(g, id)


static func _build() -> void:
	_clear()
	g.den.pos = U.foot(Vector2i(24, 5))
	_ok("колесо только у дальней стены", U.fits(g, ["waterwheel", Vector2i(25, 0), false]) and not U.fits(g, ["waterwheel", Vector2i(25, 3), false]))
	_put("jar", 26, 3, {"charge": 50.0})
	U.Furnish.carry = "26,3"
	_ok("переставил", U.Furnish.drop(g, Vector2i(28, 4)))
	_ok("заряд переехал вместе с кувшином", float(G.of("28,4").get("charge", 0.0)) == 50.0, G.st)
	for id in G.TAB:
		_ok("деталь " + id, g.Yard.B.LIST.has(id) and g.Yard.B.tex(id) != null and g.pause.Bench.Joiner.GEARS.any(func(q): return q[0] == id))
	_ok("все детали в разделе", G.TAB.size() == G.LIST.size())
