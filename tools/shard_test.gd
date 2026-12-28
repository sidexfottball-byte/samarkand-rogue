extends RefCounted
# Базар, Дом менялы и кусок скрижали: --scn --district=city --only=shard_test
const City := preload("res://tools/city_test.gd")
const Belt := preload("res://tools/belt_test.gd")
const TS := 48.0
static var g
static var at := 0


# игрок-автомат: крадётся к ларцу, когда сторож прошёл по верху направо. [куда идти, держать ли E]
static func brain(gm) -> Array:
	var W = gm.Stage.Shard
	var men: Dictionary = gm.Stage.on["men"]
	var h: Vector2 = men["hero"]["pos"] / TS - W.q["off"]
	var p: Vector2 = men["p1"]["pos"] / TS - W.q["off"]
	var way := [Vector2(9.7, 10.2), Vector2(9.7, 8.6), Vector2(11.0, 6.4), Vector2(11.0, 3.2)]
	if W.q["caught"] > 0.0 or W.q["t"] < 0.1:
		at = 0
	if at == 0 and p.y < 3.4 and p.x > 10.5 and p.x < 15.0:
		at = 1
	if at > 0 and at < way.size() - 1 and h.distance_to(way[at]) < 0.25:
		at += 1
	var d: Vector2 = way[at] - h
	return [d.normalized() if d.length() > 0.1 else Vector2.ZERO, W.at_box(men["hero"]["pos"])]


static func play(gm, secs: float) -> bool:
	at = 0
	gm.inp["sneak"] = true
	for k in int(secs * 30.0):
		if not Belt._playing():
			break
		var b := brain(gm)
		gm.inp["move"] = b[0]
		gm.Stage.Shard.demo_hold = b[1]
		Belt._frame()
	gm.inp["move"] = Vector2.ZERO
	gm.inp["sneak"] = false
	gm.Stage.Shard.demo_hold = false
	return not Belt._playing()


static func run(game) -> String:
	g = game
	Belt.g = g
	City.g = g
	City.bad = []
	var T = g.Tale
	var W = g.Stage.Shard
	var was: Dictionary = g.story.duplicate(true)
	T.force = true
	g.story = {"seen": ["prologue"], "letters": [], "fence": "spare", "friend": true, "keys": true, "ending": "", "scenes": ["bazaar", "weight", "belt"], "beast": false}
	g.Bosses.restore(null)
	g.inp["sneak"] = false
	g.inp["move"] = Vector2.ZERO
	City._fresh("bazaar")
	g.enemies = g.enemies.filter(func(e): return e.type == "merchant")
	City._say("дверь открывается ключом", T.door(g, "bazaar") and g.houses.on and g.Stage.on.get("id", "") == "shard", g.Stage.on.get("id", ""))
	City._say("доходит до задания", Belt._until(Belt._playing, 20.0), "")
	var men: Dictionary = g.Stage.on["men"]
	# бегом по монетам и крадучись
	men["hero"]["pos"] = W._at(W.COINS[0] + Vector2(-1.2, 0))
	g.inp["move"] = Vector2.RIGHT
	Belt._frame(14)
	g.inp["move"] = Vector2.ZERO
	City._say("монеты звякнули", W.q["rang"] == 1 and W.q["wake"] > 0.0, W.q["rang"])
	W._reset(g, g.Stage.on)
	men["hero"]["pos"] = W._at(W.COINS[0] + Vector2(-1.2, 0))
	g.inp["move"] = Vector2.RIGHT
	g.inp["sneak"] = true
	Belt._frame(30)
	g.inp["move"] = Vector2.ZERO
	g.inp["sneak"] = false
	City._say("крадучись не звенит", W.q["rang"] == 1, W.q["rang"])
	# сторож видит
	W._reset(g, g.Stage.on)
	City._say("сторож замечает", Belt._until(func():
		men["hero"]["pos"] = men["p1"]["pos"] + Vector2.from_angle(men["p1"]["face"]) * 90.0
		return W.q["caught"] > 0.0, 4.0), W.q["notice"])
	City._say("заново с порога", Belt._until(func(): return W.q["caught"] <= 0.0, 3.0) and men["hero"]["pos"].distance_to(W._at(W.START)) < 5.0, "")
	W._reset(g, g.Stage.on)
	var tries: int = W.q["tries"]
	var t0: float = W.q["t"]
	City._say("проходится целиком", play(g, 90.0), [at, W.q["tries"] - tries, men["hero"]["pos"] / TS - W.q["off"]])
	print("SHARD попыток ", W.q["tries"] - tries, " секунд ", snappedf(W.q["t"] - t0, 0.1))
	City._say("хозяин застал: бой", Belt._until(func(): return g.Stage.on.is_empty(), 40.0) and g.Bosses.on(g) and g.Bosses.F["step"] != "talk" and T.seen(g, "shard"), [g.Bosses.on(g), g.Bosses.F.get("step", "")])
	var e = g.Bosses.F["e"]
	Belt._frame(20)
	City._say("Абдулла-бай пришёл от двери", e.pos.distance_to(g.hero.pos) > 60.0 and not e.dead, [e.pos / TS, g.hero.pos / TS])
	g.hero.inv_t = 99.0
	g.Bosses.F["phase"] = 2
	g.Bosses.end(g, e)
	Belt._frame(80)
	City._say("победа: первый кусок", g.Bosses.beaten.has("bazaar"), g.Bosses.beaten)
	T.quit(g)
	g.houses.leave(g, Vector2.INF, true)
	City._say("дом открыт и пуст", not T.door(g, "bazaar"), "")
	# проиграл после ларца: дверь ведёт сразу к бою
	g.Bosses.restore(null)
	City._say("второй раз красться не надо", not T.door(g, "bazaar") and not g.houses.on, "")
	T.force = false
	g.story = was
	return "shard ok=%s bad=%s" % [City.bad.is_empty(), " | ".join(City.bad)]
