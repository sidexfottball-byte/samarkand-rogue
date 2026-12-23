extends RefCounted
# Жители, слухи, поручения и гид: --scn --district=city --only=dwellers_test
static func run(g) -> String:
	var bad := []
	var ok := func(what: String, good: bool, more = "") -> void:
		if not good:
			bad.append("%s %s" % [what, str(more)])
	var D = g.Dwellers
	var T = g.Talk
	var G = g.Guide
	g.save_path = "user://dwellers_test.json"
	D.restore(null)
	G.restore(null)
	g.city_on = true
	g.dest = "home"
	g.day_n = 5
	g.daytime = true
	g.clock = g.DAY_START + 200.0
	g._new_run()
	g.bounty.gold = 0
	var folk := {}
	var guide = null
	for e in g.town.people_all:
		if e.job.has("dweller"):
			folk[e.job["dweller"]] = e
		if e.job.has("guide"):
			guide = e
	ok.call("все на местах", folk.size() == D.LIST.size(), D.LIST.keys().filter(func(k): return not folk.has(k)))
	for id in folk:
		var e = folk[id]
		for k in e.job["spots"]:
			var t: Vector2i = g.town.tile_of(e.job["spots"][k])
			ok.call("пол %s %s" % [id, k], g.town.is_floor(t.x, t.y), t)
		ok.call("дойти %s" % id, g.town.path(e.job["spots"]["home"], e.job["spots"]["rest"]).size() > 1 and g.town.path(e.job["spots"]["home"], e.job["spots"]["work"]).size() > 1, e.job["spots"].values().map(func(q): return [(q / 48.0 - g.town.cell_off(D.LIST[id]["cell"])).round(), g.town.path(q, g.town.start_pos).size()]))
	# распорядок: утро, день, вечер, ночь
	var parts := []
	for t in [30.0, 400.0, 720.0, 1000.0]:
		g.clock = t
		parts.append(D.when(g))
	ok.call("распорядок", parts == ["home", "work", "rest", ""], parts)
	g.clock = 400.0
	var visit := func(id: String):
		var e = folk[id]
		g.hero.pos = e.pos + Vector2(0, 40)
		g.hero.dead = false
		g.hero.hp = 5
		g.hero.sneaking = false
		g.enemies = [e]
		e.state = "cell"
		return e
	var pick := func(word: String) -> bool:
		for i in T.on["opts"].size():
			if word in T.on["opts"][i]["t"]:
				T.choose(g, i)
				return true
		return false
	# разговор: имя, рассказ, слух
	var e = visit.call("tursun")
	var tg: Dictionary = g._interact_target()
	ok.call("заговорить", "Пекарь Турсун" in tg.get("label", ""), tg.get("label", ""))
	tg["obj"]["use"].call(g, tg["obj"])
	ok.call("окно", T.on != null and "Не видел" in T.on["line"], T.on)
	pick.call("Самарканде")
	ok.call("рассказ", "лепёшк" in T.on["line"])
	var heard := {}
	D.tell(g, "Пробная новость")
	for k in 6:
		pick.call("слышно")
		heard[T.on["line"]] = true
	ok.call("слухи", heard.size() >= 3 and heard.has("Пробная новость"), heard.keys())
	ok.call("тайник только своим", not heard.keys().any(func(s): return "под камнем" in s))
	# ход прерывает разговор, а кнопки достаются окну
	g.inp["num"] = T.on["opts"].size()
	T.update(g, 0.02)
	ok.call("уйти", T.on == null and g.inp["num"] == 0)
	D._chat(g, {"m": e})
	T.on["t"] = 1.0
	g.inp["move"] = Vector2.RIGHT
	T.update(g, 0.02)
	g.inp["move"] = Vector2.ZERO
	ok.call("шаг закрывает", T.on == null)
	# поручения всех видов
	var kinds := {}
	for id in folk:
		D.of(id)["last"] = -9
		visit.call(id)
		var ask = D._ask(g, id)
		ok.call("поручение " + id, ask is Dictionary, ask)
		if not ask is Dictionary:
			continue
		T.open(g, folk[id], folk[id].nm, folk[id].style, ask["line"], ask["opts"])
		T.choose(g, 0)
		var t: Dictionary = D.task
		kinds[t["k"]] = true
		ok.call("цель " + t["k"], D.goal(g) != "" and D.spot(g).x > 0.0)
		ok.call("не сдать сразу " + t["k"], t["k"] == "carry" or not D._ready(g, id))
		match t["k"]:
			"find":
				var lost: Array = g.town.props_all.filter(func(p): return p["name"] == "lost" and not p.get("gone", false))
				ok.call("потеря лежит", lost.size() == 1, lost.size())
				if lost.size() == 1:
					ok.call("потеря на полу", g.town.is_floor(g.town.tile_of(lost[0]["pos"]).x, g.town.tile_of(lost[0]["pos"]).y))
					lost[0]["use"].call(g, lost[0])
			"guard":
				var was: String = g.lvl.key
				g.lvl.key = t["cell"]
				D.pocketed(g, g.Enemy.new())
				g.lvl.key = was
			"want":
				g.hero.bag.append({"id": t["good"], "from": ""})
		ok.call("готово " + t["k"], D._ready(g, t["to"]), t)
		# сохранение помнит дело
		var d = JSON.parse_string(JSON.stringify(D.data()))
		D.restore(d)
		ok.call("сохранение дела", D.task != null and D.task["k"] == t["k"] and D._ready(g, t["to"]))
		var had: int = g.hero.coins
		var back: Dictionary = D._finish(g, t["to"])
		ok.call("плата", g.hero.coins >= had + D.PAY and D.task == null and D.of(id)["jobs"] == 1 and g.hero.bag.is_empty(), [g.hero.coins - had, back["line"]])
		T.close()
	ok.call("четыре вида", kinds.size() == 4, kinds)
	ok.call("отдых между делами", D._ask(g, "rahim") is String)
	# слух, что вор ушёл: до завтра стража не узнаёт
	g.hero.coins = 50
	T.open(g, null, "x", "cook", "", [])
	D._lie(g, "rahim")
	T.close()
	g.bounty.on = true
	g.bounty.gold = 400
	ok.call("слух помог", D.lie_day == g.day_n and g.hero.coins == 40 and not g.bounty.known(g, g.Enemy.new(), 1.0, 3.0))
	g.bounty.on = false
	g.bounty.gold = 0
	# поймал за руку: помнит, но простит за деньги
	visit.call("ali")
	var before: int = D.of("ali")["t"]
	D.caught(g, folk["ali"])
	D._chat(g, {"m": folk["ali"]})
	ok.call("помнит обиду", D.of("ali")["t"] == before - 3 and T.on["mood"] == "angry" and T.on["opts"].size() == 2)
	T.choose(g, 0)
	ok.call("простил", D.of("ali")["sore"] == 0 and T.on["opts"].size() > 3)
	T.close()
	# друг прячет от погони
	D.of("rahim")["t"] = D.FRIEND
	e = visit.call("rahim")
	var guard = g._enemy("guard", 0, 0, [])
	guard.pos = e.pos + Vector2(200, 0)
	guard.state = "chase"
	tg = D.near(g)
	ok.call("спрячь меня", "Спрячь" in tg.get("label", ""), tg.get("label", ""))
	if not tg.is_empty():
		tg["obj"]["use"].call(g, tg["obj"])
	ok.call("погоня ушла", guard.state == "look" and not g.wanted)
	guard.state = "chase"
	ok.call("раз в день", D.near(g).is_empty())
	# гид: ведёт по четырём остановкам
	ok.call("гид на месте", guide != null)
	if guide != null:
		g.enemies = [guide]
		g.hero.pos = guide.pos + Vector2(0, 40)
		g.hero.coins = 200
		G._chat(g, {"m": guide})
		pick.call("Экскурсия")
		ok.call("заплатил", G.tour != null and g.hero.coins == 200 - G.TOUR)
		var heard_at := []
		var n := 0
		while G.tour != null and n < 9000:
			n += 1
			g.hero.pos = guide.pos + Vector2(0, 60)
			G._run(g, guide, 0.02)
			if T.on != null and G.tour != null:
				heard_at.append(G.tour["i"])
				T.choose(g, 0)
		ok.call("четыре остановки", heard_at == [0, 1, 2, 3] and G.took == 1, [heard_at, n * 0.02])
		print("  экскурсия %.0f с" % (n * 0.02))
		g.hero.pos = guide.pos + Vector2(0, 40)
		G._chat(g, {"m": guide})
		pick.call("Карта")
		ok.call("карта", G.map_day == g.day_n)
		pick.call("Сувениры")
		T.choose(g, 0)
		ok.call("сувенир", G.own == ["tile"], G.own)
		T.close()
		G.restore(JSON.parse_string(JSON.stringify(G.data())))
		ok.call("полка", G.own == ["tile"] and g.den.objects(g).any(func(o): return o["kind"] == "gifts"))
	D.restore(null)
	G.restore(null)
	return "dwellers ok=%s%s" % [str(bad.is_empty()), "" if bad.is_empty() else "  " + "; ".join(bad.slice(0, 10))]
