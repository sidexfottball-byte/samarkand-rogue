extends RefCounted
# Качество ковки, железо в городе и первая сабля (31.12): --scn --district=city --only=made_test
const City := preload("res://tools/city_test.gd")
const Copper := preload("res://tools/copper_test.gd")
static var g


static func _ok(what: String, good: bool, more = "") -> void:
	City._say(what, good, more)


static func run(game) -> String:
	g = game
	City.g = g
	City.bad = []
	var M = g.Mettle.Made
	var S = g.smithy
	var Y = g.Yard
	# ---- шанс растёт с точностью
	var mean := []
	for k: float in [0.0, 0.5, 1.0]:
		var sum := 0
		for n in 3000:
			for i in 4: M.strike("wood_sabre", k)
			sum += M.roll("wood_sabre")
		mean.append(sum / 3000.0)
	_ok("точнее в такт, лучше вещь", mean[0] < 0.3 and mean[1] > 1.0 and mean[1] < 1.4 and mean[2] > 2.1 and mean[2] < 2.4, mean)
	_ok("точность удара", M.exact(0.02, 0.03, 0.16) == 1.0 and M.exact(0.16, 0.03, 0.16) == 0.0 and M.exact(0.05, 0.03, 0.16) > M.exact(0.1, 0.03, 0.16))
	# ---- в пределах материала
	for id: String in g.Mettle.ATK:
		var up: String = M._next(g, id)
		if up == "": continue
		_ok("не обгоняет: " + id, g.Mettle.ATK[id] + M.atk(g, id, 3) <= g.Mettle.ATK[up] and (g.WEAPONS[up]["max"] < 0 or M.tough(g, id, 3) <= g.FoeArms.dur(g, up)) and M.tough(g, id, 3) >= g.FoeArms.dur(g, id), [M.atk(g, id, 3), M.tough(g, id, 3)])
	_ok("железная сабля: +1, +2, +3 к удару", [1, 2, 3].map(func(n): return M.atk(g, "sabre", n)) == [1, 2, 3], M.atk(g, "sabre", 3))
	# ---- вещь из сумки: прибавка на ней и в сохранении
	g.mode = "lair"
	g.den.enter()
	var h = g.hero
	h.inv = []
	h.weapon = null
	g.Tiers.made(g, "copper_sabre", 2)
	var it: Dictionary = h.inv[-1]
	_ok("прочность больше", it["max"] > g.FoeArms.dur(g, "copper_sabre") and it["dur"] == it["max"] and M.of(it) == 2, it)
	_ok("видно в описании", "удар %d " % (g.Mettle.ATK["copper_sabre"] + M.atk(g, "copper_sabre", 2)) in g.Mettle.about(g, "copper_sabre", it) and "отличная работа" in g.Mettle.about(g, "copper_sabre", it), g.Mettle.about(g, "copper_sabre", it))
	var back: Dictionary = g.pause.Coffer._item("weapon", "copper_sabre", JSON.parse_string(JSON.stringify(it)), g)
	_ok("сундук помнит", M.of(back) == 2 and back["max"] == it["max"], back)
	h.weapon = it.duplicate()
	h.holster = false
	_ok("удар в руке", M.held(g, "copper_sabre") == 2)
	g.Tiers.made(g, "copper_sabre", 0)
	_ok("обычная без прибавки", M.of(h.inv[-1]) == 0 and h.inv[-1]["max"] == g.FoeArms.dur(g, "copper_sabre") and not "работа" in g.Mettle.about(g, "copper_sabre", h.inv[-1]))
	h.weapon = null
	h.inv = []
	# ---- своё оружие и броня
	var plain: int = g.Mettle.life("my_axe")
	M.arms["my_axe"] = 3
	_ok("своё крепче", g.Mettle.life("my_axe") == plain + ceili(plain * 0.3) and g.Mettle.power(g, "my_axe") == g.Mettle.ATK["my_axe"] + M.atk(g, "my_axe", 3), g.Mettle.about(g, "my_axe"))
	g.clothes_own.append("lamellar")
	g.worn["body"] = "lamellar"
	var every: float = g.Suits.plate(g)
	M.suits["lamellar"] = 2
	_ok("броня крепче и чаще держит", g.Suits.top("lamellar") == 54 and g.Suits.plate(g) < every, [g.Suits.top("lamellar"), every, g.Suits.plate(g)])
	g.worn["body"] = "mail"
	M.suits["mail"] = 1
	_ok("кольчуга стала держать удар", g.Suits.plate(g) == 70.0, g.Suits.plate(g))
	g.worn["body"] = ""
	var kept = JSON.parse_string(JSON.stringify(M.data()))
	M.restore(null, g)
	_ok("старое сохранение", M.arms.is_empty() and M.suits.is_empty())
	M.restore(kept, g)
	_ok("сохраняется", M.arms == {"my_axe": 3} and M.suits == {"lamellar": 2, "mail": 1}, M.data())
	M.restore(null, g)
	# ---- ковка целиком: точно и мимо
	g.Kovka.always = true
	S.iron = 40
	Y.res = {"wood": 90, "clay": 0, "brick": 0, "stone": 30, "copper": 30}
	var rec: Dictionary = S.todo(g).filter(func(r): return r["id"] == "copper_sabre")[0]
	S.start(g, rec, Vector2(700, 300))
	var n := 0
	while S.work["hot"]["hits"] < 2 and n < 6000:      # два удара мимо середины, и ушёл
		var q: Dictionary = S.work["hot"]
		g.inp["move"] = Vector2.ZERO
		g.inp["forge_hold"] = q["path"].is_empty() and q["step"] == "pump" and q["heat"] < 0.7
		g.inp["interact"] = q["path"].is_empty() and q["step"] == "beat" and not q["used"] and g.Kovka.off_beat(q) < 0.15
		S.update(g, 1.0 / 60.0)
		n += 1
	var was: float = M.share("copper_sabre")
	S.work = {}
	_ok("ушёл — заготовка помнит удары", M.marks["copper_sabre"][1] >= 2 and was < 0.4, M.marks)
	S.start(g, rec, Vector2(700, 300))
	_ok("доковал", Copper.forge(g) and h.inv.size() == 1 and h.inv[0]["src"].begins_with("craft:") and not M.marks.has("copper_sabre"), h.inv)
	g.Kovka.always = false
	# ---- железа в городе нет
	for d in ["bazaar", "craft", "slums", "bibi"]:
		City._fresh(d)
		var iron: Array = (g.town.props_all if g.town != null else g.props).filter(func(p): return p["name"] == "ingots" or p["kind"] == "use" and "железо" in String(p.get("label", "")).to_lower())
		_ok("%s: железо не лежит" % d, iron.is_empty(), iron.map(func(p): return p["pos"] / 48.0))
	_ok("под городом железа и меди нет", not g.Under.LOOT.any(func(q): return q[0] in ["iron", "copper"]))
	g.Under.restore({"trove": {g.Under.MAPS.keys()[0]: {"day": 1, "left": [[1, "iron", 1], [2, "coins", 7]]}}}, {})
	_ok("старые слитки стали углём", g.Under.trove.values()[0]["left"] == [[1, "coal", 1], [2, "coins", 7]], g.Under.trove)
	_ok("бур не даёт железной руды", not "ore" in Y.Burrow.Gears.VEIN)
	_ok("у мастера дорого", g.Works.WARES.filter(func(w): return w[0] == "iron")[0][2] >= 80)
	# ---- первая сабля
	g._enter_lair()
	h = g.hero
	var F = g.FirstArm
	F.force = true
	g.story.erase("first_arm")
	g.kits_own = ["sling"]
	g.kit = "sling"
	g.blades_own = {}
	g.Bosses.beaten = {}
	h.inv = []
	h.weapon = null
	Y.res = {"wood": 0, "clay": 0, "brick": 0, "stone": 0}
	g.scene = null
	var wait := func(secs: float):
		for k in int(secs * 60.0):
			g.inp["move"] = Vector2.ZERO
			F.tick(g, 1.0 / 60.0)
	wait.call(1.5)
	_ok("предложили", g.Talk.on != null and g.Talk.on["opts"].size() == 2, g.Talk.on)
	g.Talk.choose(g, 1)
	wait.call(2.0)
	_ok("отказался: больше не спрашивают, праща при нём", g.Talk.on == null and g.kit == "sling" and Y.have(g, "wood") == 0 and not F.waits(g))
	g.story.erase("first_arm")
	wait.call(1.5)
	g.Talk.choose(g, 0)
	_ok("дерево дали, сетка собрана", Y.have(g, "wood") == 3 and g.pause.open == "craft" and g.pause.Bench.made(g).get("key", "") == "wood_sabre", g.pause.Bench.grid)
	_ok("взял в работу", g.pause.Bench.take(g) and S.work.get("id", "") == "wood_sabre", S.work)
	n = 0
	while not S.work.is_empty() and n < 3000:
		g.inp["move"] = Vector2.ZERO
		g.inp["interact"] = absf(float(S.work["ring"]) - S.RING) < 2.0
		S.update(g, 1.0 / 60.0)
		n += 1
	g.inp["interact"] = false
	_ok("сабля в руке", h.weapon != null and h.weapon["id"] == "wood_sabre" and h.inv.is_empty() and Y.have(g, "wood") == 0, [h.weapon, h.inv, Y.have(g, "wood"), n, g.story.get("first_arm")])
	g.story.erase("first_arm")
	_ok("кто с оружием, того не спрашивают", not F.waits(g))
	h.weapon = null
	g.Bosses.beaten = {"bazaar": "force"}
	_ok("после первого хозяина не спрашивают", not F.waits(g))
	g.Bosses.beaten = {}
	F.force = false
	return "made ok=%s bad=%s" % [City.bad.is_empty(), str(City.bad)]
