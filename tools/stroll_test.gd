extends RefCounted
# --scn --district=city --only=stroll_test. Постовые и прохожие ходят, поверженного обыскивают и тащат,
# форма снимается в сумке, нора дэва закрывается за ним.
static func run(g) -> String:
	var bad := []
	var ok := func(what: String, good: bool, more = "") -> void:
		if not good:
			bad.append("%s %s" % [what, str(more)])
	g.save_path = "user://stroll_test.json"
	g.city_on = true
	g.dest = "bazaar"
	g.day_n = 5
	g.jail = null
	g.daytime = true
	g.clock = 300.0
	g.worn = {"body": "", "head": ""}
	g.dress.on = "thief"
	g._new_run()
	g.mode = "play"
	var was_live: bool = g.live
	g.live = true
	# постовой с одной точкой и прохожие
	var spot: Vector2 = g.hero.pos
	var cop = g._enemy("guard", 0.0, 0.0, [])
	cop.pos = spot
	cop.wps = [spot]
	var men: Array = g.enemies.filter(func(e): return not e.dead and e.job.is_empty() and (e == cop or e.type == "citizen"))
	var from := {}
	var far := {}
	for e in men:
		from[e] = e.pos
		far[e] = 0.0
	for k in 1500:
		for e in men:
			var start: Vector2 = e.pos
			g._update_enemy(e, 1.0 / 30.0)
			e.step_dir = e.pos - start
			g.Stroll.check(g, e, 1.0 / 30.0)
			far[e] = maxf(far[e], e.pos.distance_to(from[e]))
	ok.call("постовой ходит", cop.wps.size() > 1 and far[cop] > 90.0, [cop.wps.size(), far[cop]])
	var still: int = men.filter(func(e): return far[e] < 40.0).size()
	print("STROLL people ", men.size(), " still ", still)
	ok.call("прохожие ходят", still == 0, still)
	# идёт домой, а дороги нет: не топчется в углу вечно
	var lost = g.folk._man("citizen", g.hero.pos + Vector2(40, 0))
	g.folk._go_home(lost, 0.0)
	lost.job["pace"] = 0.0
	for k in 60:
		g.folk.step(1.0 / 30.0)
	ok.call("ещё не пропал", lost in g.folk.walkers)
	for k in 60:
		g.folk.step(1.0 / 30.0)
	ok.call("застрявший ушёл", not lost in g.folk.walkers)
	# обыскать и утащить: стражника и прохожего
	for kind in ["guard", "citizen"]:
		g.enemies = []
		g.props = []
		var e = g._enemy("guard", 0.0, 0.0, []) if kind == "guard" else g._civ("citizen", "citizen", spot)
		e.pos = g.hero.pos + Vector2(30, 0)
		g._kill_enemy(e, true)
		var tg: Dictionary = g._interact_target()
		ok.call("обыск " + kind, String(tg.get("label", "")).begins_with("Обыскать"), tg.get("label"))
		var had: int = g.hero.coins
		if tg.get("type", "") == "use":
			g._interact()
		ok.call("монеты " + kind, g.hero.coins > had)
		ok.call("второй раз не обыскать " + kind, g.Bodies.near(g).is_empty())
		ok.call("тащить " + kind, g._drag_toggle() and g.hero_drag == e)
		g._drag_toggle()
		if kind == "guard":
			e.body_hidden = false
			e.pos = g.hero.pos + Vector2(30, 0)
			g.props = []
			tg = g._interact_target()
			ok.call("форма с тела", tg.get("type", "") == "strip", tg.get("label"))
			if tg.get("type", "") == "strip":
				g._interact()
			ok.call("форма надета", g.worn["body"] == "uniform")
			ok.call("форма снята", g.Bodies.click(g, Vector2(234, 377)) and g.worn["body"] == "")
			ok.call("форма снова надета", g.Bodies.click(g, Vector2(234, 377)) and g.worn["body"] == "uniform")
			g.Bodies.click(g, Vector2(234, 377))
	# нора дэва
	g._new_run()
	g.mode = "play"
	g.night.force = "bazaar"
	g.night._rise(g)
	ok.call("дэв вылез", g.night.on and not g.night.hole.is_empty())
	if g.night.on:
		var pit: Dictionary = g.night.hole
		g.night._close(g)
		ok.call("нора закрылась", not pit in g.props and not pit in g.town.props_all and pit["gone"] and g.night.hole.is_empty())
		var t: Vector2i = g.lvl.tile_of(pit["pos"])
		ok.call("по месту норы ходят", not g.lvl.astar.is_point_solid(t))
	g.live = was_live
	return "stroll ok=%s %s" % [bad.is_empty(), str(bad.slice(0, 12))]
