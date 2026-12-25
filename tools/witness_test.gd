extends RefCounted
# --scn --district=city --only=witness_test. Невиновного стража не трогает, свидетель бежит жаловаться,
# убитый свидетель никому не расскажет; деревья стоят на земле и не у стен.
static func run(g) -> String:
	var bad := []
	var ok := func(what: String, good: bool, more = "") -> void:
		if not good:
			bad.append("%s %s" % [what, str(more)])
	var W = g.Witness
	g.save_path = "user://witness_test.json"
	g.city_on = true
	g.dest = "mahalla"
	g.day_n = 5
	g.jail = null
	g.worn = {"body": "", "head": ""}
	g.dress.on = "thief"
	for day in [true, false]:
		g.daytime = day
		g.clock = 300.0 if day else 900.0
		g._new_run()
		g.mode = "play"
		g.bounty.gold = 0
		var tag := "днём" if day else "ночью"
		var trees: Array = g.town.props_all.filter(func(p): return p["name"] == "tut")
		ok.call("деревья есть", trees.size() > 5, trees.size())
		for p in trees:
			var t: Vector2i = g.lvl.tile_of(p["pos"])
			for d in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
				ok.call("дерево у стены", g.lvl.is_floor(t.x + d.x, t.y + d.y), t)
		print("WITNESS trees ", trees.size(), " day ", day)
		g.town.people_all = []
		g.enemies = []
		var spot: Vector2 = g.hero.pos
		var cop = g._enemy("guard", 3.0, 3.0, [Vector2(3.0, 3.0)])
		var look := func(n: int) -> void:
			for k in n:
				cop.pos = spot + Vector2(100, 0)
				cop.face = PI
				g._update_enemy(cop, 1.0 / 60.0)
				W.update(g, 1.0 / 60.0)
		cop.pos = spot + Vector2(100, 0)
		cop.face = PI
		ok.call("видит вора " + tag, g._vision(cop) > 0.0)
		look.call(300)
		ok.call("невиновного не трогает " + tag, cop.state != "chase" and not g.wanted, cop.state)
		# удар на глазах
		W.deed_t = 1.5
		look.call(80)
		ok.call("увидел удар и погнался " + tag, cop.state == "chase" and g.wanted, cop.state)
		g._kill_enemy(cop, true)
		ok.call("единственный знавший убит " + tag, not g.wanted and W.know.is_empty())
		# свидетель бежит к стражнику
		for silence in [false, true]:
			W.fresh()
			g.wanted = false
			g.enemies = []
			cop = g._enemy("guard", 3.0, 3.0, [Vector2(3.0, 3.0)])
			cop.pos = spot + Vector2(120, 0)
			cop.face = 0.0
			var man = g._civ("citizen", "citizen", spot + Vector2(20, 0))
			W.tell(g, man, 10.0)
			ok.call("свидетель побежал " + tag, W.runs.size() == 1 and not g.wanted)
			if silence:
				g._kill_enemy(man, true)
				W.deed_t = 0.0
			for k in 240:
				if not man.dead:
					g._update_enemy(man, 1.0 / 60.0)
				W.update(g, 1.0 / 60.0)
			ok.call("стража знает только от живого " + tag, g.wanted != silence and (cop.state == "chase") != silence, [silence, g.wanted, cop.state])
	return "witness ok=%s %s" % [bad.is_empty(), str(bad.slice(0, 12))]
