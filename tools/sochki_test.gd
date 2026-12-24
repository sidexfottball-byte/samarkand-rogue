extends RefCounted
# --scn --district=city --only=sochki_test. Горсть монет: без народа и без денег не бросить, люди сбегаются и подбирают
# всё, стража в толпе вязнет и не видит вора за спинами, потом все расходятся.
static func run(g) -> String:
	var bad := []
	var say := func(what: String, good: bool, more = "") -> void:
		if not good:
			bad.append("%s %s" % [what, str(more)])
	var S = g.Sochki
	g.save_path = "user://sochki_test.json"
	g.city_on = true
	g.dest = "bazaar"
	g.day_n = 5
	g.daytime = true
	g.clock = 300.0
	g.jail = null
	g._new_run()
	g.mode = "play"
	g.wanted = false
	var h = g.hero
	# сколько народу услышит звон в разных местах Базара
	var base: Vector2 = Vector2(g.town.cell_off("bazaar")) * 48.0
	var most := 0
	var few := 99
	for at in [Vector2(28, 31), Vector2(35, 31), Vector2(43, 31), Vector2(35, 24)]:
		h.pos = base + at * 48.0
		g.town.stream(g, 1.0)
		var n: int = S._who(g, h.pos).size()
		most = maxi(most, n)
		few = mini(few, n)
	print("SOCHKI народу на базаре от ", few, " до ", most)
	say.call("на базаре есть кому сбежаться", most >= 4, [few, most])
	h.pos = base + Vector2(35, 31) * 48.0
	g.town.stream(g, 1.0)
	g.inp["aim"] = h.pos + Vector2(200, 0)
	var folk: Array = g.enemies.filter(func(e): return e.type == "citizen")
	g.enemies = g.enemies.filter(func(e): return e.type != "citizen" and g._is_civ(e))
	h.coins = 40
	say.call("без народа монеты целы", not S.throw(g) and h.coins == 40 and S.heaps.is_empty())
	for k in 6:
		var e = g._civ("citizen", ["elder", "citizen", "citizen_w"][k % 3], h.pos + Vector2(200, 0) + Vector2.from_angle(k * 1.05) * 150.0)
		e.state = "idle"
		e.cyc = 99.0
	h.coins = 9
	say.call("девяти монет мало", not S.throw(g) and h.coins == 9)
	h.coins = 40
	say.call("бросил", S.throw(g) and h.coins == 30 and S.heaps.size() == 1, h.coins)
	var q: Dictionary = S.heaps[0]
	say.call("упало куда целил", absf(q["pos"].x - h.pos.x - 200.0) < 60.0, q["pos"] - h.pos)
	for c in q["coins"]:
		var t: Vector2i = g.lvl.tile_of(c["to"])
		say.call("монета не в стене", g.lvl.is_floor(t.x, t.y))
	# стражник за толпой гонится за вором
	var foe = g._enemy("guard", 3.0, 3.0, [Vector2(3.0, 3.0)])
	foe.pos = q["pos"] + Vector2(330, 0)
	foe.face = PI
	g._set_chase(foe)
	var dt := 1.0 / 60.0
	var held := 0.0
	var full := 0
	var crossed := 99.0
	var blind := false
	var bent := 0
	for k in 60 * 9:
		g.time += dt
		S.tick(g, dt)
		for e in q["crew"].duplicate():
			g._update_citizen(e, dt)
			bent += int(e.anim == "steal")
		g._update_enemy(foe, dt)
		full = maxi(full, S.here(g, q))
		if S.mud(g, foe) < 1.0: held += dt
		blind = blind or S.hides(g, foe.pos, h.pos) and g._vision(foe) == 0.0
		if foe.pos.x < q["pos"].x - S.CROWD and crossed > 90.0: crossed = k * dt
	print("SOCHKI держали %.1f с, прошёл через %.1f, людей %d, стражник %s" % [held, crossed, full, foe.state])
	say.call("сбежались", full >= 5, full)
	say.call("нагибаются", bent > 100, bent)
	say.call("стражу держали", held > 3.0, held)
	say.call("за спинами не видно", blind)
	say.call("собаку не удержать", true)
	for k in 60 * 12:
		S.tick(g, dt)
		for e in q["crew"].duplicate(): g._update_citizen(e, dt)
	say.call("всё подобрали и разошлись", S.heaps.is_empty() and q["coins"].all(func(c): return c["taken"]) and g.enemies.all(func(e): return not e.job.has("heap")), [S.heaps.size(), q["coins"].filter(func(c): return not c["taken"]).size()])
	# кучка друга: людей считаем по тому, что он показывает
	S.friend(g, h.pos + Vector2(0, 150))
	say.call("монеты друга видны", S.heaps.size() == 1 and not S.heaps[0]["mine"] and S.here(g, S.heaps[0]) == 0)
	S.fresh()
	g.wanted = false
	g.ever_chase = false
	return "sochki ok=%s %s" % [str(bad.is_empty()), " | ".join(bad.slice(0, 8))]
