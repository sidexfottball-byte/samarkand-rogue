extends RefCounted
# Дворец, ночные светильники: --scn --district=city --only=lamps_test
const City := preload("res://tools/city_test.gd")
const Belt := preload("res://tools/belt_test.gd")
# куда идти; что погасить; чего дождаться перед дорогой
const PLAN := [
	{"to": Vector2(19.3, 9.2), "wait": "n1_down"},
	{"to": Vector2(20.0, 9.6)}, {"to": Vector2(22.5, 10.0), "snuff": 0},
	{"to": Vector2(23.6, 7.8)}, {"to": Vector2(25.4, 6.8)}, {"to": Vector2(25.6, 8.8)}, {"to": Vector2(27.6, 9.0), "wait": "n2_down"},
	{"to": Vector2(33.4, 8.8)}, {"to": Vector2(38.2, 9.0)}, {"to": Vector2(38.7, 11.4)}, {"to": Vector2(38.9, 12.9), "snuff": 4},
	{"to": Vector2(38.4, 11.4)}, {"to": Vector2(36.6, 9.0), "wait": "n3_away"}, {"to": Vector2(38.8, 6.3)}, {"to": Vector2(43.8, 6.0)}, {"to": Vector2(45.4, 7.4)}, {"to": Vector2(46.6, 9.0)},
]
static var g
static var _leg := 0
static var _done := false


static func _clear(what: String, W, men: Dictionary) -> bool:
	var v := func(k: String) -> Vector2: return men[k]["pos"] / W.TS - W.q["off"]
	match what:
		"n1_down": return W.q["men"]["n1"]["i"] == 2 and v.call("n1").y > 11.5 or W.q["men"]["n1"]["i"] == 1 and v.call("n1").y > 12.5
		"n2_down": return v.call("n2").y > 11.4 and W.q["men"]["n2"]["i"] == 0 or v.call("n2").y > 13.0
		"n3_away": return v.call("n3").y > 11.2 and v.call("n3").x < 43.6
	return true


# игрок-автомат: крадётся от тени к тени и гасит свет там, где надо увести сторожа
static func drive(gm) -> void:
	var W = gm.Stage.Lamps
	var q: Dictionary = W.q
	var men: Dictionary = gm.Stage.on["men"]
	var h: Vector2 = men["hero"]["pos"]
	var mv := Vector2.ZERO
	var d := {"hold": false}
	if q["done"] <= 0.0 and q["lost"] <= 0.0:
		var p: Dictionary = PLAN[_leg]
		var v: Vector2 = W._at(p["to"]) - h
		if v.length() > 9.0:
			mv = Vector2(signf(v.x) if absf(v.x) > 5.0 else 0.0, signf(v.y) if absf(v.y) > 5.0 else 0.0)
		elif p.has("snuff") and q["burn"][p["snuff"]]:
			d["hold"] = true
		elif _clear(p.get("wait", ""), W, men) and _leg < PLAN.size() - 1:
			_leg += 1
	var close := 999.0
	for k in W.ROUNDS:
		close = minf(close, men[k]["pos"].distance_to(h))
	gm.inp["move"] = mv
	gm.inp["sneak"] = close < 190.0
	gm.demo_move = mv
	W.demo = d


static func stop(gm) -> void:
	gm.inp["move"] = Vector2.ZERO
	gm.inp["sneak"] = false
	gm.demo_move = Vector2.ZERO
	gm.Stage.Lamps.demo = {}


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
	_leg = 0
	var T = g.Tale
	var W = g.Stage.Lamps
	var was: Dictionary = g.story.duplicate(true)
	T.force = true
	g.story = {"seen": ["prologue", "palace"], "letters": [], "fence": "spare", "friend": true, "keys": true, "ending": "", "scenes": ["palace", "tray"], "beast": false}
	g.Bosses.restore(null)
	stop(g)
	City._fresh("palace")
	g.enemies = g.enemies.filter(func(e): return e.boss == "zulmat")
	T.play(g, "lamps", g.hero.pos)
	City._say("разговор доходит до задания", Belt._until(Belt._playing, 40.0), g.Stage.on.get("i", -1))
	var on: Dictionary = g.Stage.on
	var men: Dictionary = on["men"]
	var bad := PLAN.filter(func(p): return not W.Kit.inside(W.AREA, p["to"]) or W.Kit.press(W.hard(), W.q["off"], W._at(p["to"])) > 0.0)
	City._say("дорога свободна", bad.is_empty(), bad)
	# у двери всегда стоит сторож: пока он на месте, мимо не пройти
	var h: Dictionary = men["hero"]
	h["pos"] = W._at(Vector2(44.2, 9.0))
	City._say("мимо сторожа в дверях нельзя", Belt._until(func(): return W.q["lost"] > 0.0, 3.0), W.q["notice"])
	var tries: int = W.q["tries"]
	City._say("поймали: заново", Belt._until(func(): return W.q["tries"] > tries, 4.0) and W.q["lost"] <= 0.0, W.q["tries"])
	# свет и темнота: на одном и том же месте видно по-разному
	h["pos"] = W._at(Vector2(40.0, 9.4))
	var lit: float = W.how(h["pos"])[0]
	W.q["burn"][5] = false
	City._say("без света видно хуже", lit > 5.0 and W.how(h["pos"])[0] < 2.0, [lit, W.how(h["pos"])])
	W._reset(on)
	h["pos"] = W._at(Vector2(38.7, 12.8))
	W.demo = {"hold": false}
	Belt._frame(3)
	W.demo = {"hold": true}
	City._say("светильник гаснет", Belt._until(func(): return not W.q["burn"][4], 3.0), W.q["hold"])
	W.demo = {}
	h["pos"] = W._at(Vector2(34.0, 9.0))
	City._say("сторож ушёл от двери и зажёг свет", Belt._until(func(): return W.q["burn"][4], 14.0) and men["n3"]["pos"].distance_to(W._at(W.LAMPS[4])) < 60.0, [W.q["men"]["n3"], men["n3"]["pos"] / W.TS - W.q["off"]])
	City._say("и вернулся", Belt._until(func(): return men["n3"]["pos"].distance_to(W._at(W.ROUNDS["n3"][0])) < 8.0, 16.0), men["n3"]["pos"] / W.TS - W.q["off"])
	W.q["half"] = false
	W._reset(on)
	_leg = 0
	var t0: float = W.q["t"]
	tries = W.q["tries"]
	var ok := _until(func(): return W.q["done"] > 0.0 or W.q["tries"] > tries, 150.0)
	City._say("проходится с первого раза", ok and W.q["done"] > 0.0, [_leg, h["pos"] / W.TS - W.q["off"], W.q["who"]])
	print("LAMPS секунд ", snappedf(W.q["t"] - t0, 0.1))
	if W.q["done"] > 0.0:
		City._say("за дверью разговор в покоях", Belt._until(func(): return g.Stage.on.get("id", "") == "chamber", 12.0) and g.houses.on, g.Stage.on.get("id", ""))
		City._say("потом бой с Зулмат-беком", Belt._until(func(): return g.Stage.on.is_empty(), 60.0) and g.Bosses.on(g) and g.Bosses.F.get("man", false) and T.seen(g, "chamber"), [g.Stage.on.get("i", -1), g.houses.on])
	T.quit(g)
	if g.houses.on:
		g.houses.leave(g, Vector2.INF, true)
	T.force = false
	g.story = was
	g.Bosses.restore(null)
	return "lamps ok=%s bad=%s" % [City.bad.is_empty(), " | ".join(City.bad)]
