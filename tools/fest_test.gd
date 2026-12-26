extends RefCounted
# Праздники: --scn --district=city --only=fest_test
static func run(g) -> String:
	var bad := []
	var ok := func(what: String, good: bool, more = "") -> void:
		if not good:
			bad.append("%s %s" % [what, str(more)])
	var F = g.Fest
	F.off = false
	g.save_path = "user://fest_test.json"
	# календарь: три праздника за 16 дней, каждый в своё время года
	var days := []
	for d in range(1, 33):
		if F.of_day(d) != "":
			days.append([d, F.of_day(d), g.Seasons.of_day(d)])
	ok.call("календарь", days == [[3, "navruz", 0], [7, "hayit", 1], [11, "harvest", 2], [19, "navruz", 0], [23, "hayit", 1], [27, "harvest", 2]], days)
	g.city_on = true
	g.dest = "home"
	var seen := {}
	for it in [[3, "navruz"], [7, "hayit"], [11, "harvest"]]:
		F.restore(null)
		g.day_n = it[0]
		g.daytime = true
		g.clock = g.DAY_START + 60.0
		g._new_run()
		var id: String = it[1]
		ok.call("сегодня " + id, F.today(g) == id and F.on(g))
		var mine: Array = g.town.props_all.filter(func(p): return p.get("fest", false))
		seen[id] = mine
		print("  ", id, " вещей ", mine.size(), " ", mine.map(func(p): return p["name"]))
		# всё стоит на полу и до всего можно дойти
		for p in mine:
			var t: Vector2i = g.town.tile_of(p["pos"] + Vector2(0, 30))
			ok.call("на полу %s %s" % [id, p["name"]], g.town.is_floor(t.x, t.y), t)
		var mid: Vector2 = F.center(g)
		ok.call("стража празднует " + id, F.dim(g, mid) < 1.0 and F.dim(g, mid + Vector2(3000, 0)) == 1.0)
		g.hero.pos = mid
		g.enemies = g.enemies.filter(func(e): return g._is_civ(e))
		g._step(0.6)
		g.mus_cur = ""
		ok.call("музыка " + id, g._music_want() == "mus_at_fest", g._music_want())
		var by := {}
		for p in mine:
			by[p["name"] + (str(p["n"]) if p.has("n") else "")] = p
		match id:
			"navruz":
				g.hunger = 20.0
				g.hero.hp = 1
				by["sumalak"]["use"].call(g, by["sumalak"])
				ok.call("сумаляк", g.hunger == 100.0 and g.hero.hp == g.hero.max_hp and F.luck(g) < 1.0)
				g.hunger = 50.0
				by["sumalak"]["use"].call(g, by["sumalak"])
				ok.call("одна пиала", g.hunger == 50.0)
				# канат: частые нажатия побеждают, без нажатий проиграл
				for way in [true, false]:
					var had: int = g.hero.coins
					by["tug"]["use"].call(g, by["tug"])
					var n := 0
					while F.tug != null and n < 600:
						g.inp["interact"] = way and n % 6 == 0
						F.pull(g, 0.02)
						n += 1
					ok.call("канат %s" % way, F.tug == null and g.hero.coins == had + (F.PRIZE if way else 0), [n * 0.02, g.hero.coins - had])
				by["tug"]["use"].call(g, by["tug"])
				g.inp["move"] = Vector2.RIGHT
				for k in 50:
					g.inp["move"] = Vector2.RIGHT
					F.pull(g, 0.02)
				ok.call("можно отпустить", F.tug == null)
				g.inp["move"] = Vector2.ZERO
				by["tug"]["use"].call(g, by["tug"])
				ok.call("три попытки", F.tug == null)
			"hayit":
				g.bounty.on = true
				g.bounty.gold = 200
				var rep: int = g.streets.rep
				by["tray"]["use"].call(g, by["tray"])
				ok.call("поднос", F.treats == F.TREATS)
				var guests: Array = mine.filter(func(p): return p["name"] == "guest")
				ok.call("соседей хватает", guests.size() >= F.TREATS, guests.size())
				guests[0]["use"].call(g, guests[0])
				guests[0]["use"].call(g, guests[0])
				ok.call("по одной пиале", F.treats == F.TREATS - 1)
				for p in guests:
					p["use"].call(g, p)
				ok.call("все угощены", F.treats == 0 and g.streets.rep == rep + 2 and g.bounty.gold == 160, [F.treats, g.streets.rep - rep, g.bounty.gold])
				rep = g.streets.rep
				ok.call("в Хайит не крадут", F.guilt(g) == 2.0 and g.streets.rep == rep - 1)
				g.bounty.on = false
			"harvest":
				var item := {"id": "atlas"}
				var stand: Dictionary = g.Yard.make("проба", "home")
				var price: int = g.Shop.usual(g, stand, item)
				F.off = true
				ok.call("платят щедрее", price > g.Shop.usual(g, stand, item), price)
				F.off = false
				g.hunger = 10.0
				by["heap0"]["use"].call(g, by["heap0"])
				by["heap0"]["use"].call(g, by["heap0"])
				ok.call("проба", g.hunger == 35.0, g.hunger)
		# сохранение помнит, что уже сделано
		var d: Dictionary = JSON.parse_string(JSON.stringify(F.data()))
		F.restore(d)
		ok.call("сохранение " + id, not F.done.is_empty() and F.done_day == g.day_n)
		# утро после праздника: площадь убрали
		g.day_n += 1
		F.look = 0.0
		F.update(g, 0.1)
		ok.call("убрали " + id, g.props.filter(func(p): return p.get("fest", false)).all(func(p): return p["gone"]) and F.today(g) == "")
	ok.call("вещи есть", seen["navruz"].size() >= 2 and seen["hayit"].size() >= 6 and seen["harvest"].size() >= 4)
	F.off = true
	F.restore(null)
	return "fest ok=%s%s" % [str(bad.is_empty()), "" if bad.is_empty() else "  " + "; ".join(bad.slice(0, 8))]
