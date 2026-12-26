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


# большие дела, без огорода
static func _big() -> Array:
	return g.Goals.paid.filter(func(id): return not id.begins_with("farm:"))


static func _goals() -> void:
	var G = g.Goals
	g.Way.restore(null)
	g.runes.restore({})
	g.Vaults.restore(null)
	g.Bosses.restore(null)
	g.Sneaks.restore(null)
	G.restore(null)
	for q in g.Supply.LIST:      # огород свои тоже (supply_test)
		G.paid.append(q["id"])
	for id in G.Kin.LIST:      # люди свои цели уже закрыли (kin_test)
		G.Kin.st[id] = {"met": true, "step": 3, "n": 0}
	G.tick(g)
	_ok("first", G.now(g).get("id", "") == "deep" and _big().is_empty(), G.now(g))
	for q in G.LIST:
		var at: Vector2 = G.spot(g, q)
		var key: String = "oldgrave" if not ":" in q["id"] else ("rich" if q["id"] == "sneak:feast" else q["id"].get_slice(":", 1))
		_ok("spot_" + q["id"], Rect2(g.town.cell_off(key) * TS, Vector2(70, 50) * TS).has_point(at), at / TS)
	var c: int = g.hero.coins
	g.Way.been = true
	G.tick(g)
	G.tick(g)
	_ok("paid_once", g.hero.coins == c + 30 and G.now(g)["id"] == "rune", [g.hero.coins - c, G.paid])
	# не хочу эту: следующая, и так до «без целей», потом снова первая
	G.turn(g)
	_ok("other", G.now(g)["id"] == "dev")
	for k in 12:
		G.turn(g)
	_ok("none", G.now(g).is_empty() and G.pick == G.NONE, G.pick)
	var d = JSON.parse_string(JSON.stringify(G.data()))
	G.restore(d)
	_ok("saved", G.pick == G.NONE and _big() == ["deep"])
	G.turn(g)
	_ok("again", G.now(g)["id"] == "rune")
	# старое сохранение: сделанное раньше не празднуем
	G.restore(null)
	for q in g.Supply.LIST:
		G.paid.append(q["id"])
	g.Vaults.got = {"bazaar": true}
	c = g.hero.coins
	G.tick(g)
	_ok("old_save", g.hero.coins == c and "vault:bazaar" in G.paid and G.now(g)["id"] == "rune", G.paid)
	G.restore({"pick": "ерунда", "paid": ["x", 5]})
	_ok("junk", G.pick == "" and G.paid.is_empty())
	g.Vaults.restore(null)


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