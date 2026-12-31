extends RefCounted
# Цели и добыча из сундуков подземелья: --scn --district=city --only=goals_test
const City := preload("res://tools/city_test.gd")
const TS := 48.0
static var g


static func _ok(n: String, yes: bool, more = "") -> void:
	City._say(n, yes, more)


static func run(game) -> String:
	g = game
	City.g = g
	City.bad = []
	City._fresh("gur")
	_goals()
	_chests()
	g.Goals.restore(null)
	g.Goals.Kin.restore(null)
	g.Way.restore(null)
	g.runes.restore({})
	g.city_on = false
	g._new_run()
	return "goals ok=%s bad=%s" % [City.bad.is_empty(), str(City.bad)]


static func _goals() -> void:
	var G = g.Goals
	g.Way.restore(null)
	g.Vaults.restore(null)
	g.Bosses.restore(null)
	G.restore(null)
	g.story["ending"] = ""
	G.tick(g)
	_ok("сперва сюжет", G.now(g).get("id", "") == "road:boss:bazaar", G.now(g))
	_ok("без старых поручений", not G.left(g).any(func(q): return String(q["id"]).begins_with("kin:") or String(q["id"]).begins_with("farm:") or String(q["id"]).begins_with("vault:") or q["id"] in ["deep", "rune", "dev"]), G.left(g))
	for k in ["slums", "registan", "observatory", "palace"]:
		g.Bosses.beaten[g.Road.STEPS[g.Road.STEPS.map(func(s): return s["boss"]).find(k) - 1]["boss"]] = "force"
		G.tick(g)
		_ok("по порядку " + k, G.now(g).get("id", "") == "road:boss:" + k, G.now(g))
		var at: Vector2 = G.spot(g, G.now(g))
		_ok("место " + k, at != Vector2.INF and Rect2(Vector2.ZERO, Vector2(g.town.W, g.town.H) * TS).has_point(at), at / TS)
	g.story["ending"] = "road"
	G.tick(g)
	_ok("после отца Нигора", G.now(g).get("id", "") == "nigora", G.now(g))
	g.story["ending"] = ""
	G.turn(g)
	for k in 12:
		G.turn(g)
		if G.pick == G.NONE:
			break
	_ok("можно без целей", G.pick == G.NONE and G.now(g).is_empty(), G.pick)
	var d = JSON.parse_string(JSON.stringify(G.data()))
	G.restore(d)
	_ok("saved", G.pick == G.NONE)
	G.restore({"pick": "ерунда", "paid": ["deep"]})
	_ok("junk", G.pick == "" and G.paid == ["deep"])
	g.Bosses.restore(null)


static func _chests() -> void:
	var h = g.hero
	h.inv = []
	h.weapon = null
	var seen := {}
	var boxes := 0
	g.deep.enter(g)
	for n in 24:
		g.deep.floor_n = [1, 2, 4, 5][n % 4]
		g.deep._open(g)
		for p in g.props.filter(func(q): return q.has("spill")):
			boxes += 1
			h.pos = p["pos"] + Vector2(0, 44)
			var was: int = g.props.size()
			g._open_chest(p)
			var got: Array = g.props.slice(was).filter(func(q): return q.get("spoil", false))
			_ok("food_%d" % boxes, got.filter(func(q): return q["kind"] == "snack").size() >= 2)
			if p["spill"] == 2:
				_ok("arm_%d" % boxes, got.any(func(q): return q["kind"] == "drop"))
			for q in got:
				_ok("place_%d" % boxes, not g.parkour.at(q["pos"]) and not g._blocked(q["pos"], 8.0), q["pos"] / TS)
				h.inv = []
				h.weapon = null
				h.pos = q["pos"] + Vector2(0, 8)
				g._take_prop(q)
				if q["kind"] == "snack":
					seen[q["meal"]] = true
					_ok("eatable", q["taken"] and h.inv.size() == 1 and h.inv[0]["id"] == q["meal"], h.inv)
				else:
					seen[q["wid"]] = true
					_ok("yours", q["taken"] and h.weapon != null and h.weapon["id"] == q["wid"] and h.weapon["src"] == "", h.weapon)
	_ok("many", boxes >= 6 and seen.size() >= 8, [boxes, seen.keys()])
	# полная сумка: еда съедается сразу
	h.inv = []
	while h.inv.size() < g.pause.room(g):
		h.inv.append({"k": "weapon", "id": "wood_axe", "dur": 5, "max": 5, "src": ""})
	g.hunger = 20.0
	g._take_prop(g.Spoils.food(g, h.pos, "melon"))
	_ok("eaten", g.hunger > 20.0, g.hunger)
	# руна в найденный меч: встаёт сразу, погиб внизу — пропадает вместе с ним
	h.inv = []
	h.weapon = {"id": "sabre", "dur": 12, "max": 12, "src": ""}
	g.runes.sync(g, true)
	g.runes.give(g, "ot")
	_ok("rune_in", g.runes.lv(g, "ot") == 1 and g.runes.mine(g, "sabre"), g.runes.data())
	g.deep.leave(g)