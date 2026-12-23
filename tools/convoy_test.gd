extends RefCounted
# Караван между районами: --scn --district=city --only=convoy_test
static var bad := []


static func _ok(name: String, ok: bool, more = "") -> void:
	if not ok:
		bad.append("%s %s" % [name, str(more)])


static func run(g) -> String:
	bad = []
	var C = g.convoy
	g.clock = 300.0
	g._load_district()
	var town = g.town
	var start: Vector2 = town.cell_of("home")["start"] * 48.0
	var men: Array = town.props_all.filter(func(p): return p["name"] == "convoy")
	_ok("eight", men.size() == C.STOPS.size(), men.size())
	for p in men:
		var id: String = p["stop"]
		var land: Vector2 = C.at(id) + Vector2(0, 40)
		_ok("reach_" + id, town.path(start, land).size() > 1 and not g._blocked(land, 13.0), land / 48.0)
		_ok("cell_" + id, town.cells[town.cell_at(land)]["id"] == id, town.cells[town.cell_at(land)]["id"])
		# верблюды не перегораживают улицу: мимо можно пройти
		var row := int(land.y / 48.0)
		var free := 0
		for x in range(-4, 5):
			var t := Vector2i(int(land.x / 48.0) + x, row)
			free += 1 if town.is_floor(t.x, t.y) and not town.astar.is_point_solid(t) else 0
		_ok("road_" + id, free >= 5, free)
	# настоящее E у караванбаши: открылась карта с ценой
	g.places_seen = ["home"]
	town.people_all = []
	g.enemies = []
	var go_to := func(id: String):
		g._reset_actor(C.at(id) / 48.0 + Vector2(0, 0.9))
		town.last_at = Vector2(-1e6, -1e6)
		town.tick = 0.0
		town.stream(g, 0.0)
	go_to.call("home")
	_ok("target", g._interact_target(true).get("label", "").begins_with("Караван"), g._interact_target(true))
	g._interact()
	_ok("nowhere", g.pause.open == "" and C.here == "", g.pause.open)
	g.places_seen = ["home", "registan", "village"]
	g._interact()
	_ok("map", g.pause.open == "map" and C.here == "home", [g.pause.open, C.here])
	var cost: int = C.price(g, "home", "registan")
	_ok("far", C.price(g, "home", "village") > cost and cost >= 7, [cost, C.price(g, "home", "village")])
	g.hero.coins = 0
	g.bank = 0
	_ok("poor", not C.go(g, "registan") and g.hero.pos.distance_to(C.at("home")) < 60.0)
	g.hero.coins = 50
	_ok("unseen", not C.go(g, "bazaar") and not C.go(g, "palace") and not C.go(g, "home"))
	var clock: float = g.clock
	_ok("ride", C.go(g, "registan") and g.hero.pos.distance_to(C.at("registan")) < 60.0 and g.lvl.key == "registan" and g.hero.coins == 50 - cost, [g.hero.pos / 48.0, g.hero.coins])
	_ok("time", g.clock > clock + 10.0 and g.clock < clock + 90.0, g.clock - clock)
	_ok("things", g.props.any(func(p): return p["name"] == "convoy"), g.props.size())
	g.pause.open = ""
	# ночью вдвое дороже
	g.clock = 900.0
	_ok("night", C.price(g, "home", "registan") == cost * 2)
	# с погоней не берут
	town.people_all = []
	g.enemies = []
	var e = g._enemy("guard", 0.0, 0.0, [], 0.0)
	e.pos = g.hero.pos + Vector2(200, 0)
	e.state = "chase"
	C.ask(g, "registan")
	_ok("chase", g.pause.open == "" and C.refuse(g) != "")
	g.enemies = []
	# обычная карта на M остаётся картой
	g.pause.open_map(g)
	_ok("plain", C.here == "")
	g.pause.open = ""
	return "convoy ok=%s%s" % [str(bad.is_empty()), "" if bad.is_empty() else "  " + "; ".join(bad.slice(0, 8))]
