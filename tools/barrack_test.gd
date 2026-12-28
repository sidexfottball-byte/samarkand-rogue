extends RefCounted
# Регистан, спящая караульня: --scn --district=city --only=barrack_test
const City := preload("res://tools/city_test.gd")
const Belt := preload("res://tools/belt_test.gd")
const TS := 48.0
const TO_KEY := [Vector2(4.4, 11.0), Vector2(12.2, 10.9), Vector2(16.6, 10.7), Vector2(20.7, 8.6), Vector2(20.8, 4.6), Vector2(19.6, 3.0), Vector2(20.7, 1.2)]
const TO_CAGE := [Vector2(16.4, 1.7), Vector2(13.4, 1.8), Vector2(12.5, 1.2), Vector2(11.5, 1.0)]
static var g
static var _leg := 0
static var _had := false


# игрок-автомат: идёт под храп, в тишине стоит; разбудил — дерётся
static func drive(gm) -> void:
	var W = gm.Stage.Barrack
	var q: Dictionary = W.q
	var h: Vector2 = gm.Stage.on["men"]["hero"]["pos"]
	var mv := Vector2.ZERO
	var d := {"hold": false, "hit": false, "roll": false}
	if q["mode"] == "brawl":
		var near := Vector2.INF
		var danger := false
		for k in q["foes"]:
			var f: Dictionary = q["foes"][k]
			if f["st"] == "down": continue
			var to: Vector2 = gm.Stage.on["men"][k]["pos"] - h
			if to.length() < near.length(): near = to
			danger = danger or f["st"] == "wind" and to.length() < 84.0 and f["t"] > 0.35
		if near != Vector2.INF:
			mv = near.normalized() if near.length() > 60.0 else Vector2.ZERO
			if danger and q["safe"] <= 0.0:
				var c: Vector2 = W._at(Vector2(11.0, 6.5)) - h
				mv = c.normalized() if c.length() > 60.0 else -near.normalized()
				d["roll"] = true
			else:
				d["hit"] = near.length() < 68.0
	elif q["mode"] in ["hush", "calm"]:
		if _had != q["key"]:
			_had = q["key"]
			_leg = 0
		var way: Array = TO_CAGE if q["key"] else TO_KEY
		var go: bool = q["mode"] == "calm" or q["snore"] < W.LOUD + 0.1 and (_leg < 3 or q["snore"] > 0.8)
		if W.near_what(h) != "" and _leg >= way.size() - 1:
			d["hold"] = true
		elif go:
			var v: Vector2 = W._at(way[_leg]) - h
			if v.length() < 14.0 and _leg < way.size() - 1:
				_leg += 1
				v = W._at(way[_leg]) - h
			mv = v.limit_length(14.0) / 14.0
	gm.inp["move"] = mv
	gm.demo_move = mv
	W.demo = d


static func stop(gm) -> void:
	gm.inp["move"] = Vector2.ZERO
	gm.demo_move = Vector2.ZERO
	gm.Stage.Barrack.demo = {}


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
	var W = g.Stage.Barrack
	var was: Dictionary = g.story.duplicate(true)
	T.force = true
	g.story = {"seen": ["prologue"], "letters": [], "fence": "spare", "friend": true, "keys": true, "ending": "", "scenes": ["registan", "wire"], "beast": false}
	g.Bosses.restore(null)
	g.inp["sneak"] = false
	g.inp["move"] = Vector2.ZERO
	g.inp["attack"] = false
	City._fresh("registan")
	g.enemies = g.enemies.filter(func(e): return e.type == "merchant")
	City._say("дверь ведёт в караульню", T.door(g, "registan") and g.houses.on and g.Stage.on.get("id", "") == "barrack", g.Stage.on.get("id", ""))
	City._say("разговор доходит до задания", Belt._until(Belt._playing, 40.0), g.Stage.on.get("i", -1))
	var men: Dictionary = g.Stage.on["men"]
	Belt._frame(3)
	# под храп шагов не слышно
	W.q["snore"] = 0.0
	g.inp["move"] = Vector2(0.4, 0.0)
	Belt._frame(50)
	City._say("под храп можно идти", W.q["noise"] <= 0.0, W.q["noise"])
	W.q["snore"] = W.LOUD + W.FADE
	Belt._frame(18)
	City._say("в тишине шаги слышно", W.q["noise"] > 0.4, W.q["noise"])
	Belt._frame(30)
	City._say("нашумел: четверо проснулись", W.q["mode"] in ["wake", "brawl"] and W.q["foes"].size() == W.WAKERS, W.q["mode"])
	g.inp["move"] = Vector2.ZERO
	# стоит столбом: побили, заново
	City._say("не отбивается: заново", Belt._until(func(): return W.q["tries"] > 0, 60.0) and W.q["mode"] == "hush" and W.q["hp"] == W.HEARTS, [W.q["mode"], W.q["hp"]])
	for how in ["brawl", "hush"]:
		_leg = 0
		_had = false
		W._reset(g, g.Stage.on)
		var tries: int = W.q["tries"]
		var t0: float = W.q["t"]
		if how == "brawl":
			W.q["noise"] = 1.0
			Belt._frame(2)
			W._wake(g, men)
			City._say("драку можно выиграть", _until(func(): return W.q["mode"] == "calm", 60.0), [W.q["mode"], W.q["hp"], W.q["tries"] - tries])
			g.inp["move"] = Vector2(0, 0.2)
			W.q["snore"] = W.LOUD + W.FADE
			Belt._frame(20)
			g.inp["move"] = Vector2.ZERO
			City._say("после драки никто не слышит", W.q["noise"] <= 1.0 and W.q["mode"] == "calm", W.q["mode"])
		else:
			City._say("проходится тихо", _until(func(): return W.q["done"] > 0.0 or not Belt._playing(), 90.0), [W.q["mode"], W.q["key"], men["hero"]["pos"] / TS - W.q["off"], _leg])
			City._say("никого не разбудил", W.q["foes"].is_empty(), W.q["foes"].size())
		print("BARRACK ", how, " попыток ", W.q["tries"] - tries, " сердец ", W.q["hp"], " секунд ", snappedf(W.q["t"] - t0, 0.1))
	City._say("после сценки бой с начальником", Belt._until(func(): return g.Stage.on.is_empty(), 50.0) and g.Bosses.on(g) and T.seen(g, "barrack"), [g.Stage.on.get("i", -1), g.houses.on])
	T.quit(g)
	g.houses.leave(g, Vector2.INF, true)
	T.force = false
	g.story = was
	g.Bosses.restore(null)
	return "barrack ok=%s bad=%s" % [City.bad.is_empty(), " | ".join(City.bad)]
