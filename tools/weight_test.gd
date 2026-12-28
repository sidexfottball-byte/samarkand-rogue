extends RefCounted
# Базар, подмена гири: --scn --district=city --only=weight_test
const City := preload("res://tools/city_test.gd")
const TS := 48.0
static var g
static var at := 0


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


# игрок-автомат: с толпой, за прилавок, гиря, обратно. Возвращает [куда идти, держать ли E]
static func brain(gm) -> Array:
	var W = gm.Stage.Weight
	var on: Dictionary = gm.Stage.on
	var men: Dictionary = on["men"]
	var h: Vector2 = men["hero"]["pos"] / TS - W.q["off"]
	var a: Vector2 = men["p1"]["pos"] / TS - W.q["off"]
	var b: Vector2 = men["p2"]["pos"] / TS - W.q["off"]
	if W.q["caught"] > 0.0:
		at = 0
		return [Vector2.ZERO, false]
	var go := h
	var hold := false
	if W.q["swap"]:
		if at < 5:
			at = 5
		if at == 5:
			go = Vector2(38.3, 27.7)
			if h.distance_to(go) < 0.25 or h.y > 27.7:
				at = 6
		else:
			go = W.STAND + Vector2(-0.6, -0.6)
	else:
		match at:
			0:
				go = W.heart(on) / TS - W.q["off"]
				if W.q["crowd"][0] == 1 and W.q["crowd"][1] < 6.2 and h.distance_to(go) < 0.5 and men["p1"]["to"] != null and a.x < 32.4 and cos(men["p1"]["face"]) < -0.8:
					at = 1
			1:
				go = Vector2(33.55, 28.2) if h.y > 28.6 else Vector2(33.55, 26.6)
				if h.y < 26.8 and (cos(men["p2"]["face"]) < -0.8 and b.x < 32.6 or cos(men["p2"]["face"]) > 0.8 and b.x > 37.5):
					at = 2
			2:
				go = Vector2(33.6, 25.2)
				if h.distance_to(go) < 0.3:
					at = 3
			3:
				go = Vector2(37.65, 25.1)
				if h.distance_to(go) < 0.3:
					at = 4
			4:
				var quiet: bool = W.q["shift"][0] == 0 and W.q["shift"][1] > (2.6 if W.q["hold"] <= 0.0 else 0.0)
				go = Vector2(37.95, 27.35) if quiet else Vector2(37.7, 26.1)
				hold = quiet and W.at_stool(men["hero"]["pos"])
	var d := go - h
	return [d.normalized() if d.length() > 0.12 and not hold else Vector2.ZERO, hold]


static func play(gm, secs: float) -> bool:
	at = 0
	for k in int(secs * 30.0):
		if not _playing():
			break
		var b := brain(gm)
		gm.inp["move"] = b[0]
		gm.Stage.Weight.demo_hold = b[1]
		_frame()
	gm.inp["move"] = Vector2.ZERO
	gm.Stage.Weight.demo_hold = false
	return not _playing()


static func run(game) -> String:
	g = game
	City.g = g
	City.bad = []
	var T = g.Tale
	var W = g.Stage.Weight
	var was: Dictionary = g.story.duplicate(true)
	T.force = true
	g.story = {"seen": ["prologue"], "letters": [], "fence": "spare", "friend": true, "keys": true, "ending": "", "scenes": ["bazaar"], "beast": false}
	g.Bosses.restore(null)
	g.inp["sneak"] = false
	g.inp["move"] = Vector2.ZERO
	City._fresh("bazaar")
	g.enemies = g.enemies.filter(func(e): return e.type == "merchant")
	var home: Vector2 = g.hero.pos
	g.clock = 300.0
	var clock: float = g.clock
	City._say("задание начинается, если сценка уже была", _until(func(): return not g.Stage.on.is_empty(), 12.0) and g.Stage.on["id"] == "weight", g.Stage.on.get("id", ""))
	City._say("разговор доходит до задания", _until(_playing, 40.0), g.Stage.on.get("i", -1))
	var men: Dictionary = g.Stage.on["men"]
	var off: Vector2 = W.q["off"]
	# вышел в меню посреди задания: ничего не осталось, время прежнее
	T.quit(g)
	City._say("выход посреди задания", g.Stage.on.is_empty() and T.now.is_empty() and not T.seen(g, "weight") and absf(g.clock - clock) < 20.0, [clock, g.clock])
	g.hero.pos = home
	City._say("начинается снова", _until(_playing, 60.0), g.Stage.on.get("id", ""))
	men = g.Stage.on["men"]
	# пробел во время задания ничего не закрывает
	g.inp["roll"] = true
	_frame(3)
	City._say("пробел не бросает задание", _playing(), "")
	# край площади
	for d: Vector2 in [Vector2.DOWN, Vector2.LEFT]:
		g.inp["move"] = d
		W.q["notice"] = {"p1": -99.0, "p2": -99.0, "abdulla": -99.0}
		for k in 150:
			W.q["notice"] = {"p1": 0.0, "p2": 0.0, "abdulla": 0.0}
			_frame()
	g.inp["move"] = Vector2.ZERO
	var p: Vector2 = men["hero"]["pos"] / TS - off
	City._say("с площади не уйти", W.AREA.grow(0.01).has_point(p) and p.distance_to(W.START) > 3.0, p)
	# сквозь стол и ящики не пройти
	var deep := 0.0
	for a in 12:
		men["hero"]["pos"] = W._at(Vector2(35.45, 28.4) + Vector2.from_angle(a * TAU / 12.0) * 2.2)
		var free: bool = W._press(men["hero"]["pos"]) <= 0.0
		for k in 40 if free else 0:
			W.q["notice"] = {"p1": 0.0, "p2": 0.0, "abdulla": 0.0}
			g.inp["move"] = (W._at(Vector2(35.45, 28.2)) - men["hero"]["pos"]).normalized()
			_frame()
			deep = maxf(deep, W._press(men["hero"]["pos"]))
	g.inp["move"] = Vector2.ZERO
	City._say("стол и ящики твёрдые", deep < 3.0, deep)
	# попался: сразу заново
	W._reset(g, g.Stage.on)
	men["p1"]["to"] = null
	men["hero"]["pos"] = men["p1"]["pos"] + Vector2(0, 70)
	men["p1"]["face"] = PI / 2
	City._say("в упор замечают", _until(func(): return W.q["caught"] > 0.0, 2.5), W.q["notice"])
	City._say("заново с начала", _until(func(): return W.q["caught"] <= 0.0, 3.0) and (men["hero"]["pos"] / TS - off).distance_to(W.START) < 0.1 and _playing(), men["hero"]["pos"] / TS - off)
	# в толпе не видно
	W._reset(g, g.Stage.on)
	var ok := true
	for k in 400:
		men["hero"]["pos"] = W.heart(g.Stage.on)
		_frame()
		ok = ok and W.q["caught"] <= 0.0
	City._say("в толпе не видно", ok, W.q["notice"])
	W._reset(g, g.Stage.on)
	var tries: int = W.q["tries"]
	City._say("проходится целиком", play(g, 150.0), [at, W.q["tries"] - tries, men["hero"]["pos"] / TS - off])
	print("WEIGHT попыток ", W.q["tries"] - tries, " секунд ", snappedf(W.q["t"], 0.1))
	City._say("развязка доиграла", _until(func(): return g.Stage.on.get("id", "") != "weight", 90.0), g.Stage.on.get("i", -1))
	City._say("следом ключ", g.Stage.on.get("id", "") == "belt", g.Stage.on.get("id", ""))
	T.quit(g)
	g.story["scenes"].append_array(["belt", "shard"])
	g.hero.pos = home
	City._say("задание записано", T.seen(g, "weight"), g.story["scenes"])
	City._say("второй раз не начинается", not _until(func(): return not g.Stage.on.is_empty(), 8.0), "")
	T.force = false
	g.story = was
	g.inp["roll"] = false
	return "weight ok=%s bad=%s" % [City.bad.is_empty(), " | ".join(City.bad)]
