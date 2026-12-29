extends RefCounted
# Побочка «караван-сарай»: --scn --district=city --only=karvon_test
const City := preload("res://tools/city_test.gd")
const TS := 48.0
static var g


static func _frame(n := 1) -> void:
	for k in n:
		g.time += 1.0 / 30.0
		if g.Stage.on.is_empty():
			g._update_play(1.0 / 30.0)
		else:
			g.Stage.tick(g, 1.0 / 30.0)
			g.Tale.after(g)
		g.inp["roll"] = false
		g.inp["interact"] = false


static func _until(what: Callable, secs: float) -> bool:
	for k in int(secs * 30.0):
		if what.call():
			return true
		_frame()
	return what.call()


static func _playing() -> bool:
	return not g.Stage.on.is_empty() and g.Stage.on["play"] != null


static func _hero() -> Vector2:
	var K = g.Karvon
	return K._tile(g.Stage.on["men"]["hero"]["pos"])


static func _go(to: Vector2, sneak := false) -> bool:
	var d: Vector2 = to - _hero()
	g.inp["move"] = d.normalized() if d.length() > 0.12 else Vector2.ZERO
	g.inp["sneak"] = sneak
	return d.length() <= 0.25


static var way: Array = []
static var mind_spot := 0
const HIDE1 := Vector2(45.2, 45.3)
const HIDE2 := Vector2(48.2, 45.6)
static var mind := ""


# игрок-автомат: ведёт, идёт по следу, ждёт пока не смотрят, берёт тюк, возвращает, гладит верблюда
static func brain(gm) -> void:
	var K = gm.Karvon
	var q: Dictionary = K.q
	var step: String = q["step"]
	K.demo_hold = false
	if step != mind:
		mind = step
		match step:
			"lead":
				way = [Vector2(23.6, 43.0), Vector2(23.6, 50.9), Vector2(32.0, 50.9), Vector2(32.0, 35.2)] if not q["cut"] else [Vector2(32.0, 35.2)] if _hero().x > 29.0 else [Vector2(32.0, 50.9), Vector2(32.0, 35.2)]
			"trail":
				way = [Vector2(23.8, 50.9), Vector2(43.1, 50.9), Vector2(43.3, 48.2), Vector2(43.8, 46.0)] if _hero().x < 42.0 else [Vector2(43.8, 46.0)]
				mind_spot = 0
			"back":
				way = [Vector2(43.3, 48.2), Vector2(43.1, 50.9), Vector2(24.0, 50.9)]
	match step:
		"lead":
			if not way.is_empty() and _go(way[0]):
				way.pop_front()
		"stub":
			var c0: Dictionary = q["camels"][0]
			var head: Vector2 = K._tile(c0["pos"] + c0["dir"] * 40.0)
			if _hero().distance_to(head) > 1.2:
				_go(head)
			else:
				gm.inp["move"] = Vector2.ZERO
				K.demo_hold = true
		"trail":
			var fresh: bool = q["watch"] == "away" and q["watch_t"] < 0.3
			var h := _hero()
			if not way.is_empty():
				if _go(way[0], h.x > 42.0):
					way.pop_front()
			elif not q["on_stand"]:
				gm.inp["move"] = Vector2.ZERO
			elif mind_spot == 0:          # за первым тюком
				if _go(HIDE1, true) and fresh:
					mind_spot = 1
			elif mind_spot == 1:          # перебежка ко второму
				if _go(HIDE2, true) and fresh:
					mind_spot = 2
			else:
				_go(Vector2(50.8, 44.9), true)
				if h.distance_to(K.STAND) < 1.4:
					gm.inp["move"] = Vector2.ZERO
					K.demo_hold = true
		"take":
			gm.inp["move"] = Vector2.ZERO
			K.demo_hold = true
		"back":
			var c3: Vector2 = K._tile(q["camels"][2]["pos"])
			var fresh: bool = q["watch"] == "away" and q["watch_t"] < 1.2
			if mind_spot == 2:            # обратно за второй тюк сразу
				if _go(HIDE2, true):
					mind_spot = 3
			elif mind_spot == 3:
				gm.inp["move"] = Vector2.ZERO
				if fresh:
					mind_spot = 4
			elif mind_spot == 4:
				if _go(HIDE1, true):
					mind_spot = 5
			elif not way.is_empty():
				if _go(way[0], _hero().x > 42.0):
					way.pop_front()
			elif _go(c3 + Vector2(0, 0.9)) or _hero().distance_to(c3) < 1.6:
				gm.inp["interact"] = true
		"rope":
			var c0: Dictionary = q["camels"][0]
			var head: Vector2 = K._tile(c0["pos"] + c0["dir"] * 40.0)
			_go(head)
			if _hero().distance_to(head) < 1.0:
				gm.inp["interact"] = true
		_:
			gm.inp["move"] = Vector2.ZERO


static func play(gm, secs: float, until := "") -> bool:
	for n in int(secs * 30.0):
		if not _playing() or until != "" and gm.Karvon.q["step"] == until:
			break
		brain(gm)
		if n % 150 == 0:
			var q: Dictionary = gm.Karvon.q
			print("  . ", n / 30, " ", q["step"], " ", gm.Karvon._tile(gm.Stage.on["men"]["hero"]["pos"]), " ", q["watch"], " ", snappedf(q["watch_t"], 0.1), " way ", way, " stand ", q["on_stand"])
		var e: bool = gm.inp["interact"]
		gm.time += 1.0 / 30.0
		gm.Stage.tick(gm, 1.0 / 30.0)
		gm.Tale.after(gm)
		if e:
			gm.inp["interact"] = false
	gm.inp["move"] = Vector2.ZERO
	gm.inp["sneak"] = false
	gm.Karvon.demo_hold = false
	return not _playing() if until == "" else gm.Karvon.q.get("step", "") == until


static func run(game) -> String:
	g = game
	City.g = g
	City.bad = []
	mind = ""
	var T = g.Tale
	var K = g.Karvon
	var was: Dictionary = g.story.duplicate(true)
	T.force = true
	g.story = {"seen": ["prologue"], "letters": [], "fence": "spare", "friend": true, "keys": true, "ending": "", "scenes": ["bazaar", "weight", "belt", "shard", "lavka", "remont"], "beast": false}
	g.Bosses.restore(null)
	g.Yard.fresh()
	g.Road.step = 6
	g.inp["sneak"] = false
	g.inp["move"] = Vector2.ZERO
	City._fresh("caravan")
	g.enemies = g.enemies.filter(func(e): return e.type == "merchant" or e.job.has("master") or e.job.has("kin") or e.job.has("dweller"))
	g.clock = 200.0
	var off: Vector2 = g.town.cell_off("caravan")
	g.hero.pos = (off + Vector2(22, 34)) * TS + Vector2(0, 460)
	City._say("далеко от Сардора тихо", not _until(func(): return not g.Stage.on.is_empty(), 6.0), g.Stage.on.get("id", ""))
	City._say("у Сардора пока нет каравана", not g.Dwellers._menu(g, "sardor").any(func(o): return o["t"] == "Вести караван"), "")
	g.hero.pos = (off + Vector2(32, 28.5)) * TS
	City._say("подошёл: Сардор зовёт", _until(func(): return not g.Stage.on.is_empty(), 12.0) and g.Stage.on["id"] == "karvon_hello", g.Stage.on.get("id", ""))
	City._say("знакомство доигрывает", _until(func(): return g.Stage.on.is_empty() and T.now.is_empty(), 60.0), g.Stage.on.get("i", -1))
	City._say("цель: караван", K.active(g) and g.Goals.now(g).get("id", "") == "karvon", g.Goals.now(g))
	var opt: Array = g.Dwellers._menu(g, "sardor").filter(func(o): return o["t"] == "Вести караван")
	City._say("у Сардора есть дело", opt.size() == 1, "")
	opt[0]["act"].call()
	City._say("караван вышел", g.Stage.on.get("id", "") == "karvon" and _until(_playing, 40.0), g.Stage.on.get("i", -1))
	T.quit(g)
	City._say("вышел посреди пути: всё заново", K.active(g) and g.Stage.on.is_empty(), "")
	K.start(g)
	_until(_playing, 40.0)
	g.inp["roll"] = true
	_frame(3)
	City._say("пробел не бросает караван", _playing(), "")
	mind = ""
	City._say("до переулка тюк срезают", play(g, 60.0, "cut"), [K.q["step"], _hero(), K._tile(K.q["camels"][2]["pos"])])
	City._say("бежит с тюком, сыплются специи", play(g, 30.0, "trail") and K.q["watch"] == "run", K.q["step"])
	City._say("тюк на подставке", _until(func(): return K.q["on_stand"], 20.0) and K.q["clue"].size() > 20 and K.q["torn"], [K.q["put"], K.q["clue"].size()])
	# на глазах у него: заметит
	var m: Dictionary = g.Stage.on["men"]["hero"]
	K.q["watch"] = "look"
	K.q["watch_t"] = 0.0
	m["pos"] = K._at(K.STAND + Vector2(-1.2, 0.1))
	City._say("заметил и прогнал", _until(func(): return K.q["fails"] == 1, 3.0), [K.q["seen"], K.q["watch"]])
	City._say("снова у входа, тюк на месте", _until(func(): return K.q["caught"] == 0.0, 4.0) and _hero().distance_to(K.ENTRY) < 0.6 and K.q["on_stand"], _hero())
	mind = ""
	City._say("караван доходит", play(g, 200.0), [K.q.get("step", ""), _hero(), K.q.get("fails", 0)])
	print("KARVON секунд ", snappedf(K.q["t"], 0.1), " замечен ", K.q["fails"], " раз, гладил ", K.q["stub"])
	City._say("по дороге гладил верблюда", K.q["stub"] == "gone", K.q["stub"])
	City._say("сценка доиграла", _until(func(): return g.Stage.on.is_empty() and T.now.is_empty(), 80.0), g.Stage.on.get("i", -1))
	City._say("задание сделано", K.done(g) and not K.active(g) and g.Goals.now(g).get("id", "") != "karvon", g.Goals.now(g))
	City._say("второй раз не предлагает", not g.Dwellers._menu(g, "sardor").any(func(o): return o["t"] == "Вести караван"), "")
	var lot := {"shop": g.Shop.fresh()}
	City._say("в нужный день привозит редкое", K.bring(g, lot, 5) != "" and lot["shop"]["goods"].size() == 1 and g.GOODS[lot["shop"]["goods"][0]["id"]]["price"] >= 40, lot["shop"]["goods"])
	City._say("в другой день не везёт", K.bring(g, lot, 6) == "", "")
	g.story["scenes"] = ["bazaar"]
	City._say("старое сохранение: позовёт, ничего не везёт", K.waiting(g) and K.bring(g, lot, 5) == "", "")
	T.force = false
	g.story = was
	return "karvon ok=%s bad=%s" % [City.bad.is_empty(), " | ".join(City.bad)]
