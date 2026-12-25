extends RefCounted
# Карта яруса: --scn --district=city --only=deep_map_test
const City := preload("res://tools/city_test.gd")
const DeepMap := preload("res://deep_map.gd")
const TS := 48.0


static func _press(g) -> void:
	g.inp["map"] = true
	g.pause.update(g, 0.02)
	g.inp["map"] = false


static func run(g) -> String:
	City.g = g
	City.bad = []
	var ok := func(n: String, yes: bool, more = ""): City._say(n, yes, more)
	City._fresh("oldgrave")
	g.god = true
	ok.call("city_not_deep", not DeepMap.here(g))
	_press(g)
	ok.call("city_map", g.pause.open == "map")
	_press(g)
	g.deep.enter(g)
	for n in 6:
		g.deep.floor_n = n + 1
		g.deep._open(g)
		City._tick(2)
		var rooms: Array = g.deep.rooms
		ok.call("start_%d" % n, DeepMap.known(rooms, 0) == 2 and DeepMap.known(rooms, 1) == 1 and DeepMap.known(rooms, 2) == 0)
		_press(g)
		ok.call("open_%d" % n, g.pause.open == "map", g.pause.open)
		_press(g)
		ok.call("shut_%d" % n, g.pause.open == "", g.pause.open)
		var m := DeepMap.fit(rooms)
		for r in rooms:
			ok.call("fits_%d" % n, DeepMap.FIELD.grow(1.0).encloses(m * Rect2(r["box"])), r["box"])
			for step in ["ready", "open"]:
				var was: String = r["step"]
				r["step"] = step
				for s in [DeepMap.sign_of(g, r)]:
					ok.call("sign", s.is_empty() or g.Pix.tex(s[0], s[1]) != null, s)
				r["step"] = was
		g.hero.pos = (Vector2(rooms[2]["box"].position) + Vector2(rooms[2]["box"].size) * 0.5) * TS
		DeepMap.step(g)
		ok.call("seen_%d" % n, DeepMap.known(rooms, 2) == 2)
	g.deep.leave(g)
	ok.call("back", not DeepMap.here(g) and g.town != null)
	# подсказки не должны прятаться под затемнением голода
	g.Needs.screen(g)
	ok.call("plates_over_hunger", g.Needs.rect.z_index < g.world_top.z_index and g.Needs.copy.z_index < g.Needs.rect.z_index)
	g.city_on = false
	g._new_run()
	return "deep_map ok=%s bad=%s" % [City.bad.is_empty(), str(City.bad)]