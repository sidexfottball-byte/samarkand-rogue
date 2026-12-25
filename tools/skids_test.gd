extends RefCounted
# Подкат настоящими нажатиями: --scn --district=city --only=skids_test
static var g
static var V
static var bad := []


static func _ok(what: String, good: bool, more = "") -> void:
	if not good:
		bad.append("%s %s" % [what, str(more)])


static func _tick(n := 1) -> void:
	for i in n:
		g.time += 1.0 / 60.0
		g._update_play(1.0 / 60.0)
		for k in ["roll", "throw", "interact"]:
			g.inp[k] = false


static func _put(x: float, y := 4.5) -> void:
	g.hero.pos = V.at(g, x, y)
	g.hero.run_t = 0.0
	g.hero.roll_t = 0.0
	g.hero.roll_cd = 0.0
	g.hero.leap = {}
	g.hero.hp = 6
	g.hero.inv_t = 3.0
	g.inp["move"] = Vector2.ZERO
	g.inp["sneak"] = false
	_tick(3)


static func _x() -> float:
	return (g.hero.pos.x - V.at(g, 0, 0).x) / 48.0


static func run(game) -> String:
	g = game
	V = g.Vaults
	bad = []
	V.restore(null)
	g.save_path = "user://skids_test.json"
	g.city_on = true
	g.dest = "home"
	g.day_n = 6
	g.daytime = true
	g.jail = null
	g.houses.reset()
	g._new_run()
	g.mode = "play"
	g.hero.pets = []
	V.go(g, "bazaar", g.hero.pos)
	_tick(10)
	var x0: int = V.starts("bazaar")[V.SETS["bazaar"]["rooms"].find("slip")]
	var bars: float = x0 + 5.5
	# шагом не пройти, без разбега простой перекат
	_put(bars - 1.6)
	g.inp["move"] = Vector2.RIGHT
	_tick(60)
	_ok("решётка держит", _x() < bars, _x() - bars)
	_put(bars - 1.0)
	g.inp["move"] = Vector2.RIGHT
	g.inp["roll"] = true
	_tick(1)
	_ok("без разбега не едет", g.hero.dodge != "slide")
	_tick(40)
	_ok("перекат не пролез", _x() < bars, _x() - bars)
	# на цыпочках тоже
	_put(bars - 3.0)
	g.inp["move"] = Vector2.RIGHT
	g.inp["sneak"] = true
	for k in 90:
		if _x() > bars - 1.5:
			break
		_tick()
	g.inp["roll"] = true
	_tick(40)
	_ok("крадучись не едет", _x() < bars, _x() - bars)
	# с разбега
	_put(bars - 4.0)
	g.inp["move"] = Vector2.RIGHT
	for k in 90:
		if _x() > bars - 1.8:
			break
		_tick()
	g.inp["roll"] = true
	_tick(1)
	_ok("поехал", g.hero.dodge == "slide" and g.hero.roll_t > 0.0, [g.hero.dodge, g.hero.run_t])
	_ok("поза", g._hero_pose("hero")[0] == "smooth_slide" and not g.Pix.Hero3D.frame("hero", "right", "smooth_slide", 12).is_empty(), g._hero_pose("hero"))
	_tick(40)
	_ok("проехал", _x() > bars + 1.0, _x() - bars)
	_ok("совет выучен", g.tutor.tips.known.has("skid"))
	# и обратно
	_put(bars + 3.4)
	g.inp["move"] = Vector2.LEFT
	for k in 90:
		if _x() < bars + 1.8:
			break
		_tick()
	g.inp["roll"] = true
	_tick(40)
	_ok("обратно", _x() < bars - 1.0, _x() - bars)
	# под решёткой, что падает
	var k0: int = V.SETS["bazaar"]["rooms"].find("lever")
	var gate: float = V.starts("bazaar")[k0] + 14.5
	var seen := false
	V.run["open"][k0] = 0.35
	_put(gate - 2.6)
	V.run["open"][k0] = 0.12
	g.inp["move"] = Vector2.RIGHT
	for k in 90:
		if not seen and g.hero.run_t > 0.25 and not g.Skids.ahead(g, Vector2.RIGHT).is_empty():
			g.inp["roll"] = true
			seen = true
		_tick()
	_ok("под падающей", _x() > gate + 0.6, [_x() - gate, seen])
	# наряды: у каждого есть кадры подката
	for l in g.Pix.Hero3D.LOOKS:
		if not l in ["mail", "heavy", "black", "spike", "mirror", "dev", "pocket", "felt"]:
			_ok("наряд " + l, not g.Pix.Hero3D.frame("hero_" + l, "right", "smooth_slide", 12).is_empty())
	for who in g.Pix.Hero3D.Crowd.HAND:
		if String(who).begins_with("as_"):
			_ok("чужая одежда " + who, not g.Pix.Hero3D.frame(who, "right", "smooth_slide", 12).is_empty())
	V.restore(null)
	g.houses.leave(g)
	return "skids ok=%s %s" % [str(bad.is_empty()), " | ".join(bad)]
