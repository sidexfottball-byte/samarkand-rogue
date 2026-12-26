extends RefCounted
# Материал, стройки, ночной разбой по соседству, скупщик, платок: --scn --district=city --only=works_test
static func run(g) -> String:
	var bad := []
	var ok := func(what: String, good: bool, more = "") -> void:
		if not good:
			bad.append("%s %s" % [what, str(more)])
	var Y = g.Yard
	var K = g.Works
	var M = g.Mask
	Y.restore(null)
	K.restore(null)
	M.fresh()
	g.save_path = "user://works_test.json"
	g.city_on = true
	g.dest = "home"
	g.day_n = 5
	g.daytime = true
	g.clock = 300.0
	g.jail = null
	g.dress.on = "thief"
	g._new_run()
	g.mode = "play"
	var h = g.hero
	h.pets = []
	# ---- деревья, глина, печь стоят в городе и до них можно дойти
	var nodes: Array = g.town.props_all.filter(func(p): return p.has("node"))
	for kind in ["poplar", "clay", "rock"]:
		ok.call("нет: " + kind, nodes.filter(func(p): return p["node"] == kind).size() >= 2, nodes.size())
	ok.call("печи нет", g.town.props_all.any(func(p): return p["name"] == "kiln"))
	for p in nodes:
		ok.call("не дойти", not g.town.path(g.town.start_pos * 48.0, p["pos"] + Vector2(0, 34)).is_empty(), [p["nid"], p["pos"]])
	var tree: Dictionary = nodes.filter(func(p): return p["node"] == "poplar")[0]
	h.pos = tree["pos"] + Vector2(0, 30)
	# добыча: E не трогает, левая кнопка рубит, пока держишь
	g.town.last_at = Vector2(-1e6, -1e6)
	g.town.stream(g, 0.5)
	g.enemies = []
	h.ride = null
	ok.call("E не для добычи", g._interact_target().get("type", "") != "use" or g._interact_target().get("obj") != tree, g._interact_target().get("label", ""))
	ok.call("подсказка ЛКМ", g.Orchard.mine_hint(g).get("key", "") == "ЛКМ" and g.Orchard.mine_hint(g)["obj"] == tree)
	for kind in ["poplar", "clay", "rock", "ore", "ore_cu"]:
		var spot: Dictionary = tree if kind == "poplar" else K.node(g, kind, h.pos.x / 48.0 - g.build_off.x, h.pos.y / 48.0 - g.build_off.y + 0.2)
		h.ride = null
		g.inp["attack"] = true
		g.inp["aim"] = spot["pos"] + Vector2(300, 0)
		g.Orchard.input(g)
		ok.call("мимо не добывает " + kind, h.ride == null)
		g.inp["attack"] = true
		g.inp["aim"] = spot["pos"] + Vector2(0, -20)
		g.Orchard.input(g)
		ok.call("ЛКМ добывает " + kind, h.ride != null and h.ride["how"] == "chop" and h.ride["p"] == spot and not g.inp["attack"])
		h.ride = null
		if kind != "poplar":
			g.props.erase(spot)
	# держишь кнопку: камень добыт до конца без единого E
	h.pos = tree["pos"] + Vector2(0, 30)
	var rock: Dictionary = K.node(g, "rock", h.pos.x / 48.0 - g.build_off.x, h.pos.y / 48.0 - g.build_off.y + 0.2)
	var had := int(Y.bag.get("stone", 0))
	for i in 400:
		if rock.get("bare", false):
			break
		g.inp["attack"] = true
		g.inp["aim"] = rock["pos"] + Vector2(0, -20)
		g.Orchard.input(g)
		if h.ride != null:
			g.Orchard.work(g, 1.0 / 60.0)
	ok.call("держал ЛКМ и добыл", rock.get("bare", false) and int(Y.bag.get("stone", 0)) == had + 4, Y.bag)
	g.props.erase(rock)
	Y.bag.erase("stone")
	h.ride = null
	g.inp["attack"] = false
	h.pos = tree["pos"] + Vector2(0, 30)
	for q in 3:
		ok.call("дерево кончилось рано", tree["kind"] == "use")
		K._dig(g, tree)
	ok.call("дерево", int(Y.bag.get("wood", 0)) == 4 and tree["bare"] and tree["kind"] == "deco", Y.bag)
	ok.call("помнит пень", K.taken[tree["nid"]] == 5)
	Y.bag["clay"] = 6
	K._burn(g, {"pos": h.pos})
	ok.call("обжиг", int(Y.bag["brick"]) == 6 and int(Y.bag["clay"]) == 0, Y.bag)
	# ноша: целая стопка каждого материала, осёл берёт ещё двадцать
	ok.call("не больше ноши", Y.grab(g, "stone", 200) == Y.CARRY and Y.grab(g, "stone", 1) == 0 and Y.grab(g, "clay", 1) == 1, Y.bag)
	h.pets = [{"kind": "donkey", "pos": h.pos, "own": true}]
	ok.call("осёл", Y.cap(g) == 148 and Y.grab(g, "stone", 9) == 9)
	h.pets = []
	# ---- стройки: по две на место
	var sites: Array = g.houses.doors.filter(func(d): return d["kind"] == "site")
	var by := {}
	for d in sites:
		by[d["cell"]] = int(by.get(d["cell"], 0)) + 1
	ok.call("строек мало", by.size() >= 9 and by.values().all(func(n): return n == 2), by)
	ok.call("дворы и стройки не спорят", g.houses.doors.any(func(d): return d["kind"] == "mine"))
	var d: Dictionary = sites.filter(func(q): return q["cell"] == "home")[0]
	Y.bag = {}
	h.pos = d["at"] + Vector2(0, 20)
	g.town.last_at = Vector2(-1e6, -1e6)
	g.town.stream(g, 0.5)
	g.enemies = []
	d["set_day"] = -1
	K._stage(g, d)
	var piles: Array = d["set"]
	ok.call("куч нет", piles.size() >= 1)
	ok.call("строителей нет", g.enemies.any(func(e): return e.job.has("builder")))
	# подработка: пять ходок
	K.door(g, d)
	ok.call("прораб молчит", g.Talk.on != null)
	g.Talk.on["opts"][0]["act"].call()
	g.Talk.close()
	ok.call("не нанял", K.job.get("left", 0) == 5)
	var coins: int = h.coins
	for q in 5:
		K._pile(g, piles[0])
		ok.call("ноши нет", K.job["hand"])
		K.door(g, d)
	ok.call("не заплатил", h.coins == coins + K.PAY and K.job.is_empty() and Y.load_n() == 6, [h.coins, Y.bag])
	# кража: никто не видит — тихо, увидел строитель — стража
	Y.bag = {}
	g.ever_chase = false
	var men: Array = g.enemies.filter(func(e): return e.job.has("builder"))
	for e in men:
		e.face = PI / 2.0
		e.pos = piles[0]["pos"] + Vector2(0, -900)
	h.pos = piles[0]["pos"] + Vector2(0, 24)
	K._pile(g, piles[0])
	ok.call("стянул тихо", Y.load_n() == 3 and not g.ever_chase)
	if not men.is_empty():
		men[0].pos = h.pos + Vector2(-90, 0)
		men[0].face = 0.0
		K._pile(g, piles[0])
		ok.call("не заметили", g.ever_chase and not (g.Witness.runs.is_empty() and g.Witness.cries.is_empty()), [g._los(men[0].pos, h.pos), g._hero_hidden()])
	K._pile(g, piles[0])
	var n: int = Y.load_n()
	K._pile(g, piles[0])
	ok.call("куча без дна", Y.load_n() == n)
	# ---- ночной разбой: прогнал — доверие и монеты, не успел — дом разбит
	g.wanted = false
	g.enemies = []
	g.clock = 900.0
	var trust: int = 0
	ok.call("разбой не начался", K.begin(g) and K.raid["foes"].size() == 3)
	if not K.raid.is_empty():
		var target: Dictionary = K.raid["d"]
		trust = int(g.houses.trust.get(target["cell"], 0))
		for e in K.raid["foes"]:
			e.dead = true
		K._raid(g, 0.1)
		ok.call("победа", K.raid.is_empty() and int(g.houses.trust.get(target["cell"], 0)) >= trust + 1)
		g.enemies = []
		K.begin(g)
		h.pos = K.raid["d"]["at"] + Vector2(2600, 0)
		target = K.raid["d"]
		var kind: String = target["kind"]
		K._raid(g, 41.0)
		ok.call("не разбит", target["kind"] == "ruin" and K.ruins.has(target["id"]) and K.door(g, target))
		g.Talk.close()
		# сохранение и починка за три дня
		K.restore(JSON.parse_string(JSON.stringify(K.data())))
		ok.call("сохранение", K.ruins.has(target["id"]) and K.taken.has(tree["nid"]))
		g.day_n += 1
		target["kind"] = kind
		K.mark(g, [target])
		ok.call("чинят", target["kind"] == "ruin")
		target["kind"] = kind
		g.day_n += 2
		K.mark(g, [target])
		ok.call("починили", target["kind"] == kind and K.ruins.is_empty())
		g.day_n = 5
	# ---- скупщик: продаёт, а не покупает
	g.bank = 100
	Y.res["wood"] = 0
	ok.call("скупщик", K.sell(g, K.WARES[0]) and Y.res["wood"] == 5 and g.bank == 86)
	Y.picks = 0
	g.bank = 100
	ok.call("отмычки", K.sell(g, K.WARES.filter(func(w): return w[0] == "pick")[0]) and Y.picks == 3)
	ok.call("наводка", K.sell(g, K.WARES.filter(func(w): return w[0] == "tip")[0]) and K.tip and not K.sell(g, K.WARES.filter(func(w): return w[0] == "tip")[0]))
	g.houses.tips = {}
	K.mark(g, g.houses.doors.filter(func(q): return q["kind"] == "rich"))
	ok.call("меловой круг", g.houses.tips.size() == 1 and not K.tip)
	# ---- платок
	g.town.key = "home"
	g.clock = 300.0
	M.fresh()
	Y.lots = [Y.make("x", "home")]
	Y.lots[0]["land"] = Y.Land.OLD.duplicate()
	var rep: float = Y.lots[0]["shop"]["rep"]
	g.wanted = true
	g.inp["mask"] = false
	M.update(g)
	ok.call("без платка стыдно", float(Y.lots[0]["shop"]["rep"]) < rep and not M.clean)
	M.fresh()
	rep = Y.lots[0]["shop"]["rep"]
	g.inp["mask"] = true
	M.update(g)
	g.inp["mask"] = false
	M.update(g)
	ok.call("в платке не узнали", M.on and float(Y.lots[0]["shop"]["rep"]) == rep)
	ok.call("днём подозрителен", g._crime_now())
	ok.call("вид", "wrap" in g._hero_dress(), g._hero_dress())
	ok.call("розыск меньше", M.gold_k() < 1.0)
	g.clock = 900.0
	ok.call("ночью не улика", not M.odd(g))
	M.fresh()
	Y.restore(null)
	K.restore(null)
	return "works ok=%s %s" % [str(bad.is_empty()), " | ".join(bad)]
