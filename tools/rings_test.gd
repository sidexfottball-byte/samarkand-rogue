extends RefCounted
# Обсерватория, звёздные круги: --scn --district=city --only=rings_test
const City := preload("res://tools/city_test.gd")
const Belt := preload("res://tools/belt_test.gd")
static var g


# игрок-автомат: от большого круга к малому, к рукояти и толкать в короткую сторону
static func drive(gm) -> void:
	var W = gm.Stage.Rings
	var q: Dictionary = W.q
	var h: Vector2 = gm.Stage.on["men"]["hero"]["pos"]
	var mv := Vector2.ZERO
	var hold := false
	var n := -1
	for k in [2, 1, 0]:
		if W.off_by(k) >= W.NEAR * 0.5:
			n = k
			break
	if q["held"] >= 0 and q["held"] == n:
		hold = true
		var a: float = wrapf(q["ang"][n], -PI, PI)
		mv = -Vector2.from_angle(W.HAND[n] + q["ang"][n]).orthogonal() * -signf(a)
	elif n >= 0 and q["held"] < 0:
		var v: Vector2 = W.grip(n) - h
		if W.near(h) == n and v.length() < 26.0:
			hold = true
		else:
			mv = v.limit_length(14.0) / 14.0
	gm.inp["move"] = mv
	gm.demo_move = mv
	W.demo_hold = hold


static func stop(gm) -> void:
	gm.inp["move"] = Vector2.ZERO
	gm.demo_move = Vector2.ZERO
	gm.Stage.Rings.demo_hold = false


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
	var T = g.Tale
	var W = g.Stage.Rings
	var was: Dictionary = g.story.duplicate(true)
	T.force = true
	g.story = {"seen": ["prologue"], "letters": [], "fence": "spare", "friend": true, "keys": true, "ending": "", "scenes": ["observatory"], "beast": false}
	g.Bosses.restore(null)
	g.inp["sneak"] = false
	g.inp["move"] = Vector2.ZERO
	City._fresh("observatory")
	g.enemies = g.enemies.filter(func(e): return e.type == "merchant")
	City._say("пока круги не стоят, дверь не пускает", T.door(g, "observatory") and not g.houses.on, g.Stage.on.get("id", ""))
	# разговор пропустили сразу: круги на полу всё равно должны встать
	T.play(g, "rings")
	Belt._frame(30)
	g.inp["roll"] = true
	City._say("после пропуска задание идёт", Belt._until(Belt._playing, 10.0), g.Stage.on.get("i", -1))
	City._say("после пропуска круги на месте", g.Stage.on.get("v", {}).get("rise", 0.0) >= 1.0, g.Stage.on.get("v", {}))
	T.quit(g)
	T.play(g, "rings")
	City._say("разговор доходит до задания",Belt._until(Belt._playing, 40.0), g.Stage.on.get("i", -1))
	Belt._frame(20)
	var a: Array = W.q["ang"].duplicate()
	W.turn(2, 0.4)
	City._say("большой тянет средний назад, малый стоит", absf(W.q["ang"][2] - a[2] - 0.4) < 0.01 and absf(W.q["ang"][1] - a[1] + 0.2) < 0.01 and W.q["ang"][0] == a[0], W.q["ang"])
	W.turn(0, 0.4)
	City._say("малый никого не тянет", absf(W.q["ang"][1] - a[1] + 0.2) < 0.01, W.q["ang"])
	W.q["ang"] = a
	City._say("сперва ни один не горит", [0, 1, 2].all(func(n): return W.off_by(n) > 0.6), a)
	var t0: float = W.q["t"]
	City._say("проходится", _until(func(): return W.q["done"] > 0.0, 90.0), [W.q["ang"], W.q["held"]])
	print("RINGS секунд ", snappedf(W.q["t"] - t0, 0.1))
	City._say("дальше сразу зал с зеркалами", Belt._until(func(): return g.houses.on and g.Stage.on.get("id", "") == "moon", 40.0), [g.Stage.on.get("id", ""), g.Stage.on.get("i", -1)])
	City._say("записано", T.seen(g, "rings"))
	T.quit(g)
	g.houses.leave(g, Vector2.INF, true)
	T.force = false
	g.story = was
	g.Bosses.restore(null)
	return "rings ok=%s bad=%s" % [City.bad.is_empty(), " | ".join(City.bad)]
