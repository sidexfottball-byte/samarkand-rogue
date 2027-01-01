extends RefCounted
# Бой со зверем за железной дверью: --scn --district=city --only=captive_test
# Бот тот же, что у пяти боссов: уходит из красного, бьёт, когда зверь открыт.
const City := preload("res://tools/city_test.gd")
const Bot := preload("res://tools/bosses_test.gd")
static var g


static func _enter() -> void:
	g.Bosses.restore(null)
	g.story["beast"] = true
	g.Bosses.go(g, "palace", g.hero.pos)
	g.hero.hp = 9


# до шага step: true — дошёл
static func _until(step: String, secs := 4.0) -> bool:
	for k in int(secs * 60.0):
		if g.Bosses.F.get("step", "") == step:
			return true
		Bot._tick()
	return false


static func _put(at: Vector2) -> void:      # зверь в середине зала, вор в стороне at от него
	var F: Dictionary = g.Bosses.F
	F["marks"] = []
	F["e"].pos = g.Bosses.at(g, 11.0, 6.0)
	F["n"] = 0
	g.hero.pos = F["e"].pos + at
	g.hero.inv_t = 0.0
	g.hero.hurt_t = 0.0
	g.hero.hp = 9
	g.inp["move"] = Vector2.ZERO
	g.Bosses._to("walk")


static func run(game) -> String:
	g = game
	City.g = g
	City.bad = []
	Bot.g = g
	Bot.B = g.Bosses
	Bot.bad = []
	seed(7)
	g.Tale.force = true
	g.story = {"seen": ["prologue", "palace"], "letters": [], "fence": "spare", "friend": true, "keys": true, "ending": "", "scenes": ["palace", "tray", "lamps", "chamber", "nigora"], "beast": true}
	City._fresh("palace")
	g.kits_own = ["sling", "sabre"]      # пращой зверя не взять (boss_crew_test)
	g.kit = "sabre"
	g.Crew.off = true                # повадки проверяем без теней
	_enter()
	var F: Dictionary = g.Bosses.F
	var e = F["e"]
	var L = g.Bosses.Looks
	City._say("зверь", F.get("beast", false) and e.hp == int(g.Bosses.Captive.HP * g.Crew.TOUGH) and F["phase"] == 1, [e.hp, F["phase"]])
	# на каждый шаг в обеих половинах есть свой рисунок
	for phase in [1, 2]:
		for step in ["walk", "rest", "dizzy", "paw", "feint", "crouch", "leap", "land", "chain", "aim", "dash", "still", "tear", "shrug"]:
			for left in [4, 3, 2, 1]:
				var p: Array = g.Bosses.Captive.pose({"over": "", "phase": phase, "step": step, "left": left}, e, 0.3, 1.0)
				City._say("рисунок %d %s" % [phase, step], L.Mob.strip("captive", p[0]) != null, p)
	City._say("рисунок падения", L.Mob.strip("captive", "fallx") != null, "")
	# серия лап: из трёх одна обманная, пока лапа висит, красного нет
	_put(Vector2(100, 0))
	_until("paw")
	var fake: int = F["fake"]
	City._say("серия из трёх", F["left"] == 3 and fake in [1, 2], [F["left"], fake])
	City._say("обман", _until("feint", 3.0) and F["marks"].is_empty(), F["step"])
	City._say("потом бьёт", Bot_until(func(): return not F["marks"].is_empty(), 1.0), F["st"])
	# прыжок бьёт там, где стоял вор; отошёл — мимо
	_put(Vector2(-300, 40))
	City._say("прыжок", _until("crouch"), F["step"])
	var at: Vector2 = F["land"]
	City._say("прыжок достаёт", _until("land") and g.hero.hp == 7 and e.pos.distance_to(at) < 4.0, [g.hero.hp, e.pos, at])
	_put(Vector2(-300, 40))
	_until("crouch")
	g.hero.pos = e.pos + Vector2(200, -60)
	City._say("отошёл: мимо", _until("land") and g.hero.hp == 9, g.hero.hp)
	# цепь: рядом бьёт, издали нет
	for far in [120.0, 260.0]:
		_put(Vector2(110, 0))
		F["n"] = 1
		_until("chain")
		g.hero.pos = e.pos + Vector2(far, 0)
		for k in 60: Bot._tick()
		City._say("цепь %d" % far, (g.hero.hp < 9) == (far < 200.0), g.hero.hp)
	# замирает: удар вдвое больнее, потом бой идёт дальше
	_put(Vector2(100, 0))
	e.hp = int(F["full"] * 0.75)
	City._say("замер", _until("still", 1.0) and F["marks"].is_empty(), F["step"])
	var was: int = e.hp
	g.Bosses.ward(g, e)
	City._say("пока замер, бить выгодно", e.hp == was - 3, was - e.hp)
	City._say("очнулся", _until("rest", 4.0), F["step"])
	# отдыхает: четыре удара терпит, на пятый даёт отпор
	_put(Vector2(60, 0))
	g.Bosses._rest(3.0)
	for k in 4: g.Bosses.ward(g, e)
	City._say("терпит четыре", F["step"] == "rest", F["step"])
	g.Bosses.ward(g, e)
	City._say("отпор", F["step"] == "shrug" and Bot_until(func(): return g.hero.hp < 9, 1.0), [F["step"], g.hero.hp])
	# половина жизни
	_put(Vector2(100, 0))
	e.hp = int(F["full"] * 0.5)
	City._say("рвёт цепь", _until("tear", 1.0) and F["phase"] == 2 and g.Bosses.ward(g, e), F["step"])
	City._say("порвал", _until("walk", 3.0) and F.get("torn", false), F["step"])
	var seen := {}
	for k in 60 * 20:
		seen[F["step"]] = true
		g.hero.hp = 9
		if k % 200 == 0: g.hero.pos = g.Bosses.at(g, 4.0 if e.pos.x > g.Bosses.at(g, 11.0, 6.0).x else 18.0, 7.0)
		Bot._tick()
	City._say("без цепи не хлещет, зато несётся", not seen.has("chain") and seen.has("dash") and seen.has("leap"), seen.keys())
	# весь бой честно, ботом
	g.houses.leave(g, Vector2.INF, true)
	g.Crew.off = false               # а весь бой с тенями, как в игре
	_enter()
	F = g.Bosses.F
	e = F["e"]
	Bot.hurt = 0
	seen = {}
	var t := 0
	while t < 60 * 600 and not g.Bosses.F.is_empty() and F["over"] == "":
		t += 1
		seen[F["step"]] = true
		var dodge: Vector2 = Bot._dodge()
		var to: Vector2 = e.pos - g.hero.pos
		Bot._aim(e.pos)
		if dodge != Vector2.ZERO:
			g.inp["move"] = dodge
			g.inp["roll"] = t % 30 == 0
		else:
			var open: bool = F["step"] in ["dizzy", "still", "land"] or F["step"] == "rest" and int(F.get("took", 0)) < 4
			g.inp["move"] = to.normalized() if to.length() > (40.0 if open else 110.0) else (Vector2.ZERO if open else -to.normalized() * 0.6)
			g.inp["attack"] = to.length() < 74.0 and t % 14 == 0
		Bot._tick()
	print("CAPTIVE бой %d с, ударов по герою %d, шаги %s" % [t / 60, Bot.hurt, seen.keys()])
	City._say("зверь побеждён", F["over"] == "force", [e.hp, F["step"], t / 60])
	var step := 0
	while step < 400 and g.Tale.next != "father" and g.Stage.on.get("id", "") != "father":
		step += 1
		Bot._tick()
	City._say("дальше сценка с отцом", step < 400, g.Stage.on.get("id", ""))
	g.Tale.quit(g)
	if g.houses.on:
		g.houses.leave(g, Vector2.INF, true)
	g.Tale.force = false
	g.Bosses.restore(null)
	return "captive ok=%s bad=%s" % [City.bad.is_empty(), " | ".join(City.bad)]


static func Bot_until(what: Callable, secs: float) -> bool:
	for k in int(secs * 60.0):
		if what.call():
			return true
		Bot._tick()
	return false
