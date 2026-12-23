extends RefCounted
# Награда за голову и плакаты: --scn --district=city --only=bounty_test
static var bad := []


static func _ok(name: String, ok: bool, more = "") -> void:
	if not ok:
		bad.append("%s %s" % [name, str(more)])


static func _hung(town) -> Array:
	return town.props_all.filter(func(p): return p["kind"] == "poster" and not p.get("gone", false) and not p["taken"])


static func run(g) -> String:
	bad = []
	var B = g.bounty
	g.save_path = "user://bounty_test.json"
	B.on = true
	# чем больше унёс, тем выше; увидели — вдвое
	B.gold = 0
	B.grow(200, false)
	_ok("quiet", B.gold == 40, B.gold)
	B.grow(200, true)
	_ok("seen", B.gold == 120 and B.gain == 80, B.gold)
	B.grow(0, true)
	_ok("nothing", B.gold == 120 and B.gain == 0)
	# старое сохранение: награда по розыску; новое помнит всё
	B.restore(null, 3)
	_ok("old_save", B.gold == 75 and B.torn.is_empty(), B.gold)
	B.gold = 340
	B.torn = {"home:1": 7}
	g._save()
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(g.save_path))
	B.restore(null, 0)
	g._apply_save(d)
	_ok("saved", B.gold == 340 and B.torn == {"home:1": 7}, [B.gold, B.torn])
	# плакаты: с каждой ступенью больше, у голой стены, до каждого дойти
	var was := -1
	for gold in [0, 1, 100, 300, 700]:
		B.gold = gold
		B.torn = {}
		g._load_district()
		var n := _hung(g.town).size()
		_ok("more_%d" % gold, n > was if gold > 0 else n == 0, [n, was])
		was = n
	_ok("all", was >= 52, was)
	var start: Vector2 = g.town.cell_of("home")["start"] * 48.0
	for p in _hung(g.town):
		var at: Vector2 = p["pos"] + Vector2(0, 26)
		var t: Vector2i = g.town.tile_of(at)
		_ok("reach", g.town.is_floor(t.x, t.y) and g.town.path(start, at).size() > 1 or at.distance_to(start) < 60.0, [p["key"], p["pos"] / 48.0])
		_ok("torch", not g.town.torches_all.any(func(q): return absf(q.x - p["pos"].x) < 24.0 and q.y < p["pos"].y and q.y > p["pos"].y - 90.0), p["key"])
	# сорвать: настоящим E, награда падает, до утра место пустое
	B.gold = 900
	var it: Dictionary = _hung(g.town).filter(func(p): return p["key"].begins_with("home"))[0]
	g.town.people_all = []
	g.enemies = []
	g._reset_actor(it["pos"] / 48.0 + Vector2(0, 0.8))
	g.town.tick = 0.0
	g.town.stream(g, 0.0)
	var tg: Dictionary = g._interact_target(true)
	_ok("target", tg.get("obj") is Dictionary and is_same(tg["obj"], it), tg.get("label", ""))
	g._interact()
	g._step(1.4)
	_ok("rip", it["taken"] and B.gold == 855 and B.torn.get(it["key"]) == g.day_n, [it["taken"], B.gold])
	g._load_district()
	_ok("stays", _hung(g.town).size() == was - 1, _hung(g.town).size())
	g.day_n += 1
	g._load_district()
	_ok("morning", _hung(g.town).size() >= was - 2, _hung(g.town).size())
	# днём стражник узнаёт в лицо; тюбетейка и малая награда спасают
	for q in [[700, "", true], [700, "doppi", false], [150, "", false]]:
		B.gold = q[0]
		g.clock = 400.0
		g._load_district()
		g.air.forced = 0
		g.worn["head"] = q[1]
		g.wanted = false
		g.town.people_all = []
		g.enemies = []
		g._reset_actor(Vector2(40.0, 20.0) + g.town.cell_off("home"), false)
		var e = g._enemy("guard", g.hero.pos.x / 48.0 + 2.2, g.hero.pos.y / 48.0, [], PI)
		e.base_face = PI
		e.state = "look"
		e.wait = 99.0
		for i in 45:
			e.face = PI
			g._step(0.1)
			if g.wanted:
				break
		_ok("face_%d%s" % [q[0], q[1]], g.wanted == q[2], [g.wanted, e.state, e.recog])
	g.worn["head"] = ""
	# поймали: награду выплатили; побег снова её поднимает
	B.gold = 500
	g._to_jail(2, "")
	_ok("jail", B.gold == 0 and B.torn.is_empty())
	g._jail_free("", true)
	_ok("escape", B.gold == B.ESCAPE)
	return "bounty ok=%s%s" % [str(bad.is_empty()), "" if bad.is_empty() else "  " + "; ".join(bad.slice(0, 8))]
