extends RefCounted
# Трущобы, водонос подслушивает: --scn --district=city --only=water_test
const City := preload("res://tools/city_test.gd")
const Belt := preload("res://tools/belt_test.gd")
const TS := 48.0
static var g


static func _frame(n := 1) -> void:
	Belt._frame(n)


# игрок-автомат: идёт к кучке, слушает из круга, на оглядке льёт воду. [куда идти, держать ли E]
static func brain(gm) -> Array:
	var W = gm.Stage.Water
	var men: Dictionary = gm.Stage.on["men"]
	var h: Vector2 = men["hero"]["pos"]
	var G: Dictionary = W.GROUPS[W.q["i"]]
	if not W.q["ask"].is_empty():
		var to: Vector2 = men[W.q["ask"]["who"]]["pos"] - h
		return [Vector2.ZERO, true] if W.at_asker(men) and to.length() < 60.0 else [to.normalized(), false]
	var d: float = W.far(men, W.q["i"])
	if d > G["close"] + 0.4 and W.q["phase"][0] > 0 and d < G["hear"] + 1.0:
		return [Vector2.ZERO, true]
	if d > G["hear"] - 0.6:
		var v: Vector2 = W.path(men) - h
		return [v.normalized(), false]
	if d < G["close"] + 0.5:
		var o: Vector2 = h - W.mid(men, W.q["i"])
		return [Vector2(signf(o.x + 0.1), 0.0), false]
	return [Vector2.ZERO, false]


static func play(gm, secs: float) -> bool:
	for k in int(secs * 30.0):
		if not Belt._playing():
			break
		var b := brain(gm)
		gm.inp["move"] = b[0]
		gm.Stage.Water.demo_hold = b[1]
		_frame()
	gm.inp["move"] = Vector2.ZERO
	gm.Stage.Water.demo_hold = false
	return not Belt._playing()


static func run(game) -> String:
	g = game
	Belt.g = g
	City.g = g
	City.bad = []
	var T = g.Tale
	var W = g.Stage.Water
	var was: Dictionary = g.story.duplicate(true)
	T.force = true
	g.story = {"seen": ["prologue"], "letters": [], "fence": "spare", "friend": true, "keys": true, "ending": "", "scenes": ["bazaar", "weight", "belt", "shard", "slums"], "beast": false}
	g.Bosses.restore(null)
	g.inp["sneak"] = false
	g.inp["move"] = Vector2.ZERO
	City._fresh("slums")
	g.enemies = g.enemies.filter(func(e): return e.type == "merchant")
	City._say("берлогу ещё не найти", T.hidden(g, "slums") and T.door(g, "slums") and not g.houses.on, "")
	T.play(g, "water")
	City._say("разговор доходит до задания", Belt._until(Belt._playing, 30.0), g.Stage.on.get("i", -1))
	var men: Dictionary = g.Stage.on["men"]
	var o: Vector2 = W.mid(men, 0)
	# далеко: ничего не слышно
	men["hero"]["pos"] = o + Vector2(5.2 * TS, 0)
	_frame(60)
	City._say("издали не слышно", W.q["heard"] == 0.0, W.q["heard"])
	# в круге слышно, а с кувшином в руках нет
	men["hero"]["pos"] = o + Vector2(2.8 * TS, 0)
	W.q["phase"] = [0, 9.0]
	_frame(30)
	var h0: float = W.q["heard"]
	W.demo_hold = true
	_frame(30)
	City._say("в круге слышно, пока не льёт", h0 > 0.8 and W.q["heard"] == h0, [h0, W.q["heard"]])
	# оглянулись, а он льёт воду: всё спокойно
	W.q["phase"] = [1, 0.1]
	_frame(50)
	City._say("водоноса с водой не трогают", W.q["caught"] <= 0.0 and W.q["notice"] <= 0.0, W.q["notice"])
	W.demo_hold = false
	# оглянулись, а он стоит и слушает
	W.q["phase"] = [1, 0.1]
	_frame(40)
	City._say("стоит без дела: узнали", W.q["caught"] > 0.0, W.q["notice"])
	City._say("заново", Belt._until(func(): return W.q["caught"] <= 0.0, 3.0) and W.q["heard"] == 0.0 and men["hero"]["pos"].distance_to(W._at(W.GROUPS[0]["start"])) < 5.0, "")
	men["hero"]["pos"] = o + Vector2(1.0 * TS, 0)
	_frame(30)
	City._say("слишком близко: узнали", W.q["caught"] > 0.0, W.q["notice"])
	Belt._until(func(): return W.q["caught"] <= 0.0, 3.0)
	# позвали, а он не идёт
	W.q["i"] = 2
	W._reset(g, g.Stage.on)
	men["hero"]["pos"] = W.mid(men, 2) + Vector2(-2.6 * TS, 0)
	City._say("зовут налить", Belt._until(func():
		W.demo_hold = W.q["phase"][0] > 0
		return not W.q["ask"].is_empty(), 20.0), W.q["heard"])
	W.demo_hold = false
	City._say("не налил: узнали", Belt._until(func(): return W.q["caught"] > 0.0, 12.0), "")
	Belt._until(func(): return W.q["caught"] <= 0.0, 3.0)
	City._say("услышанное раньше не пропало", W.q["i"] == 2, W.q["i"])
	W.q["i"] = 0
	W._reset(g, g.Stage.on)
	var tries: int = W.q["tries"]
	var t0: float = W.q["t"]
	City._say("проходится целиком", play(g, 150.0), [W.q["i"], W.q["tries"] - tries, men["hero"]["pos"] / TS - W.q["off"], W.q["cry"]])
	print("WATER попыток ", W.q["tries"] - tries, " секунд ", snappedf(W.q["t"] - t0, 0.1))
	City._say("сценка у ковра до конца", Belt._until(func(): return g.Stage.on.is_empty(), 40.0), g.Stage.on.get("i", -1))
	City._say("берлога найдена", T.seen(g, "water") and not T.hidden(g, "slums"), g.story["scenes"])
	var p: Vector2 = g.hero.pos / TS - g.town.cell_off("slums")
	City._say("вор стоит у двери", p.distance_to(W.DOOR) < 2.5 and not g._blocked(g.hero.pos, 10.0), p)
	T.quit(g)
	T.force = false
	g.story = was
	g.Bosses.restore(null)
	return "water ok=%s bad=%s" % [City.bad.is_empty(), " | ".join(City.bad)]
