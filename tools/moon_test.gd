extends RefCounted
# Обсерватория, лунный луч и зеркала: --scn --district=city --only=moon_test
const City := preload("res://tools/city_test.gd")
const Belt := preload("res://tools/belt_test.gd")
# где встать у зеркала и как туда дойти
const WAY := [[Vector2(8.4, 10.7), Vector2(3.8, 10.5)], [Vector2(8.4, 10.6), Vector2(10.1, 10.2)], [Vector2(14.0, 10.6), Vector2(18.6, 10.4), Vector2(19.4, 8.3)], [Vector2(20.7, 7.0), Vector2(20.5, 2.6)]]
static var g
static var _n := 0
static var _leg := 0


# игрок-автомат: зеркало за зеркалом
static func drive(gm) -> void:
	var W = gm.Stage.Moon
	var q: Dictionary = W.q
	var h: Vector2 = gm.Stage.on["men"]["hero"]["pos"]
	var mv := Vector2.ZERO
	var d := {"hold": false, "turn": 0.0}
	var from: Vector2 = W.WINDOW if _n == 0 else W.MIRRORS[_n - 1]
	var to: Vector2 = W.GOAL if _n == 3 else W.MIRRORS[_n + 1]
	if q["woke"] <= 0.0 and q["done"] <= 0.0:
		var a: float = wrapf(W.want(from, _n, to) - q["ang"][_n], -PI / 2, PI / 2)
		if _leg < WAY[_n].size():
			var v: Vector2 = W._at(WAY[_n][_leg]) - h
			if v.length() < 12.0:
				_leg += 1
			mv = v.limit_length(14.0) / 14.0
		elif absf(a) > 0.012:
			d["hold"] = true
			if q["held"] == _n:
				d["turn"] = clampf(a * 12.0, -1.0, 1.0)
				if absf(d["turn"]) < 0.25: d["turn"] = 0.25 * signf(a)
		elif _n < 3:
			_n += 1
			_leg = 0
	gm.inp["move"] = mv
	gm.demo_move = mv
	W.demo = d


static func stop(gm) -> void:
	gm.inp["move"] = Vector2.ZERO
	gm.demo_move = Vector2.ZERO
	gm.Stage.Moon.demo = {}


static func _until(what: Callable, secs: float) -> bool:
	for k in int(secs * 30.0):
		if what.call() or not Belt._playing():
			break
		drive(g)
		Belt._frame()
	stop(g)
	return what.call()


static func run(game) -> String:
	g = game
	Belt.g = g
	City.g = g
	City.bad = []
	_n = 0
	_leg = 0
	var T = g.Tale
	var W = g.Stage.Moon
	var was: Dictionary = g.story.duplicate(true)
	T.force = true
	g.story = {"seen": ["prologue"], "letters": [], "fence": "spare", "friend": true, "keys": true, "ending": "", "scenes": ["observatory", "rings"], "beast": false}
	g.Bosses.restore(null)
	g.inp["sneak"] = false
	g.inp["move"] = Vector2.ZERO
	City._fresh("observatory")
	g.enemies = g.enemies.filter(func(e): return e.type == "merchant")
	City._say("дверь ведёт в зал", T.door(g, "observatory") and g.houses.on and g.Stage.on.get("id", "") == "moon", g.Stage.on.get("id", ""))
	City._say("разговор доходит до задания", Belt._until(Belt._playing, 40.0), g.Stage.on.get("i", -1))
	Belt._frame(20)
	City._say("сперва луч только до первого зеркала", W.q["used"] == [0], [W.q["used"], W.q["end"]])
	# обойти зеркала нельзя: прямого пути мимо них нет, а с третьего луч упирается в сову
	var ways := {}
	for first in [[0], [0, 1], [0, 2], [0, 3], [0, 1, 2], [0, 1, 3], [0, 2, 3], [0, 1, 2, 3]]:
		for k in first.size():
			var from: Vector2 = W.WINDOW if k == 0 else W.MIRRORS[first[k - 1]]
			W.q["ang"][first[k]] = W.want(from, first[k], W.GOAL if k == first.size() - 1 else W.MIRRORS[first[k + 1]])
		W.trace()
		ways[str(first)] = W.q["end"]
	City._say("до скрижали только через все четыре", ways["[0, 1, 2, 3]"] == "goal" and ways.values().count("goal") == 1, ways)
	City._say("с третьего зеркала напрямик светишь в сову", ways["[0, 1, 2]"] == "owl", ways["[0, 1, 2]"])
	# разбудил сову: сбились только дальние
	for k in 3:
		W.q["ang"][k] = W.want(W.WINDOW if k == 0 else W.MIRRORS[k - 1], k, W.GOAL if k == 2 else W.MIRRORS[k + 1])
	var keep: float = W.q["ang"][1]
	City._say("сова проснулась", Belt._until(func(): return W.q["woke"] > 0.0, 4.0), W.q["wake"])
	City._say("дальние зеркала сбились, ближние стоят", Belt._until(func(): return W.q["woke"] <= 0.0, 4.0) and W.q["ang"][1] == keep and W.q["ang"][2] == W.FROM[2], W.q["ang"])
	W.q["ang"] = W.FROM.duplicate()
	var t0: float = W.q["t"]
	var tries: int = W.q["tries"]
	City._say("проходится", _until(func(): return W.q["done"] > 0.0, 120.0), [_n, _leg, W.q["ang"], W.q["end"], g.Stage.on["men"]["hero"]["pos"] / W.TS - W.q["off"]])
	City._say("совы не задел", W.q["tries"] == tries, W.q["tries"] - tries)
	print("MOON секунд ", snappedf(W.q["t"] - t0, 0.1))
	City._say("после сценки бой со звездочётом", Belt._until(func(): return g.Stage.on.is_empty(), 50.0) and g.Bosses.on(g) and T.seen(g, "moon"), [g.Stage.on.get("i", -1), g.houses.on])
	T.quit(g)
	g.houses.leave(g, Vector2.INF, true)
	T.force = false
	g.story = was
	g.Bosses.restore(null)
	return "moon ok=%s bad=%s" % [City.bad.is_empty(), " | ".join(City.bad)]
