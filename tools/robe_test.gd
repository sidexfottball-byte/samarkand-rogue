extends RefCounted
# --scn --district=city --only=robe_test. Чужой халат с верёвки: верёвки стоят по дворам и никого не загораживают,
# в халате стража не узнаёт издали и теряет погоню, вплотную узнаёт, хозяин узнаёт свою вещь.
static func run(g) -> String:
	var bad := []
	var say := func(what: String, good: bool, more = "") -> void:
		if not good:
			bad.append("%s %s" % [what, str(more)])
	var R = g.Robe
	g.save_path = "user://robe_test.json"
	g.city_on = true
	g.dest = "mahalla"
	g.day_n = 5
	g.daytime = true
	g.clock = 300.0
	g.jail = null
	g.worn = {"body": "", "head": ""}
	g.dress.on = "thief"
	g._new_run()
	g.mode = "play"
	g.wanted = false
	var lines: Array = g.town.props_all.filter(func(p): return p["kind"] == "robe")
	var where := {}
	for p in lines:
		var id: String = g.town.cells[p["cell"]]["id"]
		where[id] = int(where.get(id, 0)) + 1
		var free := true
		for dx in range(-80, 81, 16):      # под верёвкой можно пройти, к халату подойти
			free = free and g.lvl.is_floor(g.lvl.tile_of(p["pos"] + Vector2(dx, 30)).x, g.lvl.tile_of(p["pos"] + Vector2(dx, 30)).y)
		say.call("подход к верёвке", free and p.has("owner"), [id, p["pos"] / 48.0])
	say.call("верёвки есть почти везде", where.size() >= 6 and lines.size() >= 10, where)
	print("ROBE ", where)
	if lines.is_empty():
		return "robe " + str(bad)
	for st in ["hero@linered_chapan", "hero@lineblue_chapan", "hero@linegold_chapan"]:
		for dir in ["down", "se", "right", "ne", "up"]:
			for anim in ["breathe", "stride", "dash", "tumble", "climb", "feet_stride", "upper_slash"]:
				say.call("кадр %s %s %s" % [st, dir, anim], not g.Pix.Hero3D.frame(st, dir, anim, 1).is_empty())
	# стащить по-настоящему
	var p: Dictionary = lines[0]
	g.town.people_all = g.town.people_all.filter(func(e): return g._is_civ(e) and e.pos.distance_to(p["pos"]) > 500.0 or e == p["owner"])
	p["owner"].pos = p["pos"] + Vector2(300, 0)
	g.hero.pos = p["pos"] + Vector2(0, 36)
	g.town.stream(g, 1.0)
	g.hero.weapon = null
	var tg: Dictionary = g._interact_target()
	say.call("подсказка", tg.get("obj") is Dictionary and is_same(tg["obj"], p) and "Стащить" in String(tg["label"]), tg.get("label"))
	g.worn["body"] = "uniform"
	g._take_prop(p)
	say.call("поверх формы не лезет", R.on == "" and not p["taken"])
	g.worn["body"] = ""
	g._take_prop(p)
	say.call("надел", R.on == p["ink"] and p["taken"] and g._hero_style() == "hero@%s_chapan" % R.on, g._hero_style())
	# стражник в розыске: издали не узнаёт, вплотную узнаёт
	var spot: Vector2 = g.hero.pos
	var new_guard := func(dx: float):
		var e = g._enemy("guard", 3.0, 3.0, [Vector2(3.0, 3.0)])
		e.pos = spot + Vector2(dx, 0)
		e.face = PI if dx > 0 else 0.0
		return e
	g.wanted = true
	g.wanted_t = 99.0
	var far = new_guard.call(150.0)
	say.call("видно ли вообще", g._vision(far) > 0.0)
	for k in 180:
		far.pos = spot + Vector2(150, 0)
		far.face = PI
		g._update_enemy(far, 1.0 / 60.0)
	say.call("издали не узнал", far.state == "patrol" or far.state == "look", far.state)
	var id: String = R.on
	R.on = ""
	for k in 180:
		far.pos = spot + Vector2(150, 0)
		far.face = PI
		g._update_enemy(far, 1.0 / 60.0)
	say.call("без халата узнал бы", far.state == "chase", far.state)
	# погоня, которая не видела переодевания, теряет вора; которая видела, нет
	R.on = id
	R.knows = []
	far.windup = 0.0
	for k in 200:
		far.pos = spot + Vector2(150, 0)
		g._update_enemy(far, 1.0 / 60.0)
	say.call("погоня проскочила", far.state == "search", far.state)
	g._set_chase(far)
	say.call("погнались: халат долой", R.on == "")
	R.on = id
	R.knows = [far]
	for k in 200:
		far.pos = spot + Vector2(150, 0)
		far.face = PI
		g._update_enemy(far, 1.0 / 60.0)
	say.call("кто видел, не обманут", far.state == "chase", far.state)
	R.knows = []
	far.pos = spot + Vector2(60, 0)
	far.face = PI
	R.tick(g, 0.02)
	say.call("вплотную узнали", R.on == "")
	g.enemies.erase(far)
	# ворует на глазах, чужой двор, собака, разбойник
	R.on = id
	var e2 = new_guard.call(150.0)
	say.call("обманут", R.fooled(g, e2))
	g.hero.steal = {"kind": "prop", "obj": {}, "t": 1.0, "total": 1.0}
	say.call("ворует на глазах", not R.fooled(g, e2))
	g.hero.steal = null
	e2.gang = true
	say.call("разбойнику всё равно", not R.fooled(g, e2))
	e2.gang = false
	e2.type = "hound"
	say.call("собаку не обмануть", not R.fooled(g, e2))
	g.enemies.erase(e2)
	# хозяин
	var own = p["owner"]
	R.owner = own
	own.pos = spot + Vector2(130, 0)
	for k in 90:
		own.face = PI
		R.tick(g, 1.0 / 60.0)
	say.call("хозяин узнал", R.on == "" and g.wanted)
	# по сети: вид халата есть у обоих, новый день приносит новые
	say.call("вид для друга", g.Dress.SETS.size() <= 16 and g.Dress.style("linered", "", false) == "hero@linered_chapan" and not g.dress.has(g, "linered"))
	R.on = id
	g._new_run()
	say.call("новая вылазка без халата", R.on == "" and g.town.props_all.any(func(q): return q["kind"] == "robe" and not q["taken"]))
	g.wanted = false
	g.ever_chase = false
	return "robe ok=%s %s" % [str(bad.is_empty()), " | ".join(bad.slice(0, 8))]
