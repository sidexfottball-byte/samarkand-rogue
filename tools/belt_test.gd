extends RefCounted
# Базар, ключ на поясе: --scn --district=city --only=belt_test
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


static func _playing() -> bool:
	return not g.Stage.on.is_empty() and g.Stage.on["play"] != null


static func _until(what: Callable, secs: float) -> bool:
	for k in int(secs * 30.0):
		if what.call():
			return true
		_frame()
	return what.call()


# игрок-автомат: идёт следом, на оглядке прячется. [куда идти, держать ли E]
static func brain(gm) -> Array:
	var W = gm.Stage.Belt
	var men: Dictionary = gm.Stage.on["men"]
	var h: Vector2 = men["hero"]["pos"]
	var a: Vector2 = men["abdulla"]["pos"]
	if W.q["look"] >= 0.0:
		var best := W._at(Vector2(24.9, 21.5)) as Vector2
		for v in W.SPOTS:
			if (W._at(v) as Vector2).distance_to(h) < best.distance_to(h):
				best = W._at(v)
		return [(best - h).normalized() if best.distance_to(h) > 20.0 else Vector2.ZERO, false]
	var to: Vector2 = a - Vector2.from_angle(men["abdulla"]["face"]) * 40.0 - h
	return [to.normalized() if to.length() > 8.0 else Vector2.ZERO, W.behind(men)]


static func play(gm, secs: float) -> bool:
	for k in int(secs * 30.0):
		if not _playing():
			break
		var b := brain(gm)
		gm.inp["move"] = b[0]
		gm.Stage.Belt.demo_hold = b[1]
		_frame()
	gm.inp["move"] = Vector2.ZERO
	gm.Stage.Belt.demo_hold = false
	return not _playing()


static func run(game) -> String:
	g = game
	City.g = g
	City.bad = []
	var T = g.Tale
	var W = g.Stage.Belt
	var was: Dictionary = g.story.duplicate(true)
	T.force = true
	g.story = {"seen": ["prologue"], "letters": [], "fence": "spare", "friend": true, "keys": true, "ending": "", "scenes": ["bazaar", "weight"], "beast": false}
	g.Bosses.restore(null)
	g.inp["sneak"] = false
	g.inp["move"] = Vector2.ZERO
	City._fresh("bazaar")
	g.enemies = g.enemies.filter(func(e): return e.type == "merchant")
	City._say("дверь без ключа закрыта", T.door(g, "bazaar") and not g.houses.on, "")
	City._say("задание начинается само", _until(func(): return not g.Stage.on.is_empty(), 12.0) and g.Stage.on["id"] == "belt", g.Stage.on.get("id", ""))
	City._say("разговор доходит до задания", _until(_playing, 40.0), g.Stage.on.get("i", -1))
	var men: Dictionary = g.Stage.on["men"]
	# оглянулся, а вор стоит на виду
	men["hero"]["pos"] = W._at(Vector2(36.4, 24.6))
	City._say("на виду замечает", _until(func():
		men["hero"]["pos"] = W._at(Vector2(37.8, 24.3))
		return W.q["caught"] > 0.0, 12.0), W.q)
	City._say("заново с начала", _until(func(): return W.q["caught"] <= 0.0, 3.0) and men["hero"]["pos"].distance_to(W._at(W.START[0])) < 5.0, "")
	# никуда не пошёл: Абдулла-бай ушёл домой с ключом, и снова сначала
	var tries: int = W.q["tries"]
	City._say("ушёл с ключом: заново", _until(func(): return W.q["tries"] > tries, 60.0) and W.q["home"], W.q["i"])
	_until(func(): return W.q["caught"] <= 0.0, 3.0)
	# среди людей оглядка не страшна
	W._reset(g, g.Stage.on)
	var ok := true
	for k in 240:
		men["hero"]["pos"] = W._at(W.SPOTS[0])
		_frame()
		ok = ok and W.q["caught"] <= 0.0
	City._say("среди людей не видно", ok, "")
	W._reset(g, g.Stage.on)
	tries = W.q["tries"]
	var t0: float = W.q["t"]
	City._say("проходится целиком", play(g, 90.0), [W.q["tries"] - tries, men["hero"]["pos"] / TS - W.q["off"]])
	print("BELT попыток ", W.q["tries"] - tries, " секунд ", snappedf(W.q["t"] - t0, 0.1), " точка ", W.q["i"])
	City._say("дальше Дом менялы", _until(func(): return g.houses.on and g.Stage.on.get("id", "") == "shard", 60.0), [g.houses.on, g.Stage.on.get("id", "")])
	City._say("ключ записан", T.seen(g, "belt"), g.story["scenes"])
	T.quit(g)
	g.houses.leave(g, Vector2.INF, true)
	T.force = false
	g.story = was
	g.Bosses.restore(null)
	return "belt ok=%s bad=%s" % [City.bad.is_empty(), " | ".join(City.bad)]
