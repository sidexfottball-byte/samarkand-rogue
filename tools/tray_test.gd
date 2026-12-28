extends RefCounted
# Дворец, поднос на пиру: --scn --district=city --only=tray_test
const City := preload("res://tools/city_test.gd")
const Belt := preload("res://tools/belt_test.gd")
const WAY := [Vector2(22.9, 10.0), Vector2(22.9, 14.1), Vector2(40.9, 14.1), Vector2(40.9, 8.7), Vector2(32.6, 8.7), Vector2(32.2, 8.3)]
static var g
static var _leg := 0


# игрок-автомат: на поворотах и под взглядом ровный шаг, гуляк пропускает
static func drive(gm) -> void:
	var W = gm.Stage.Tray
	var q: Dictionary = W.q
	var men: Dictionary = gm.Stage.on["men"]
	var h: Vector2 = men["hero"]["pos"]
	var mv := Vector2.ZERO
	var slow := false
	if q["done"] <= 0.0 and q["lost"] <= 0.0:
		var v: Vector2 = W._at(WAY[_leg]) - h
		if v.length() < 10.0 and _leg < WAY.size() - 1:
			_leg += 1
			v = W._at(WAY[_leg]) - h
		mv = Vector2(signf(v.x) if absf(v.x) > 5.0 else 0.0, signf(v.y) if absf(v.y) > 5.0 else 0.0)
		var old: Vector2 = W._at(WAY[_leg - 1]) if _leg > 0 else W._at(W.START)
		slow = v.length() < 75.0 or h.distance_to(old) < 40.0 or q["tea"].length() > 0.5 or W.watched(gm, h + mv * 30.0) > 0.0 or W.watched(gm, h) > 0.0
		for k in W.WALKERS:      # на пути гуляка: подождать, а под взглядом отступить
			var to: Vector2 = men[k]["pos"] - h
			var ahead := to.dot(mv.normalized())
			if to.length() < 105.0 and ahead > 0.0 and absf(to.dot(mv.normalized().orthogonal())) < 34.0:
				slow = true
				mv = Vector2.ZERO if W.watched(gm, h) <= 0.0 or q["stand"] < 0.6 else -mv
	gm.inp["move"] = mv
	gm.inp["sneak"] = slow
	gm.demo_move = mv


static func stop(gm) -> void:
	gm.inp["move"] = Vector2.ZERO
	gm.inp["sneak"] = false
	gm.demo_move = Vector2.ZERO


static func _until(what: Callable, secs: float) -> bool:
	for k in int(secs * 30.0):
		if what.call() or not Belt._playing():
			break
		drive(g)
		Belt._frame()
	stop(g)
	return what.call()


static func _hold(mv: Vector2, slow: bool, secs: float) -> float:      # самый сильный крен за это время
	var W = g.Stage.Tray
	var top := 0.0
	for k in int(secs * 30.0):
		g.inp["move"] = mv
		g.demo_move = mv
		g.inp["sneak"] = slow
		Belt._frame()
		top = maxf(top, W.q["tea"].length())
	stop(g)
	return top


static func run(game) -> String:
	g = game
	Belt.g = g
	City.g = g
	City.bad = []
	_leg = 0
	var T = g.Tale
	var W = g.Stage.Tray
	var was: Dictionary = g.story.duplicate(true)
	T.force = true
	g.story = {"seen": ["prologue", "palace"], "letters": [], "fence": "spare", "friend": true, "keys": true, "ending": "", "scenes": ["palace"], "beast": false}
	g.Bosses.restore(null)
	stop(g)
	City._fresh("palace")
	g.enemies = g.enemies.filter(func(e): return e.boss == "zulmat")
	T.play(g, "tray", g.hero.pos)
	City._say("разговор доходит до задания", Belt._until(Belt._playing, 40.0), g.Stage.on.get("i", -1))
	var on: Dictionary = g.Stage.on
	City._say("пиал пять", W.q["cups"] == 5, W.q["cups"])
	City._say("дорога свободна", WAY.all(func(v): return W.Kit.inside(W.AREA, v) and W.Kit.press(W.hard(), W.q["off"], W._at(v)) <= 0.0), "")
	# ровный шаг чай держит, рывки туда-сюда бегом проливают
	var calm := _hold(Vector2.RIGHT, true, 1.0)
	W._reset(on, false)
	var turn := maxf(_hold(Vector2.RIGHT, true, 0.7), _hold(Vector2.LEFT, true, 0.7))
	City._say("ровным шагом не прольёшь", calm < 0.6 and turn < 0.95 and W.q["cups"] == 5, [calm, turn])
	W._reset(on, false)
	for k in 8:
		_hold(Vector2.RIGHT if k % 2 == 0 else Vector2.LEFT, false, 0.55)
	City._say("рывками прольёшь", W.q["cups"] < 5, W.q["cups"])
	var tries: int = W.q["tries"]
	W.q["cups"] = 3
	W._spill(g, on["men"]["hero"], Vector2.RIGHT)
	City._say("мало пиал: заново", W.q["lost"] > 0.0 and Belt._until(func(): return W.q["tries"] > tries, 4.0) and W.q["cups"] == 5, [W.q["cups"], W.q["tries"]])
	# стражник смотрит: стоять под взглядом нельзя, идти ровно можно
	on["men"]["hero"]["pos"] = W._at(Vector2(32.0, 14.0))
	tries = W.q["tries"]
	W.q["t"] = 0.0
	City._say("застыл перед стражником: прогнали", Belt._until(func(): return W.q["tries"] > tries, 14.0), W.q["notice"])
	W._reset(on, false)
	_leg = 0
	var t0: float = W.q["t"]
	tries = W.q["tries"]
	var ok := _until(func(): return W.q["done"] > 0.0, 150.0)
	City._say("проходится", ok, [_leg, on["men"]["hero"]["pos"] / W.TS - W.q["off"]])
	City._say("с первого раза", W.q["tries"] == tries, W.q["tries"] - tries)
	print("TRAY секунд ", snappedf(W.q["t"] - t0, 0.1), " пиал ", W.q["cups"], " half ", W.q["half"])
	City._say("за подносом ночь во дворце", Belt._until(func(): return g.Stage.on.get("id", "") == "lamps", 50.0) and T.seen(g, "tray") and g.lvl.key == "palace", g.Stage.on.get("id", ""))
	T.quit(g)
	T.force = false
	g.story = was
	g.Bosses.restore(null)
	return "tray ok=%s bad=%s" % [City.bad.is_empty(), " | ".join(City.bad)]
