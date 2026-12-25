extends RefCounted
# Смешные убийства: --scn --district=city --only=prank_test. Все 20 сочетаний настоящими нажатиями.
const City := preload("res://tools/city_test.gd")
const Hush := preload("res://tools/hush_test.gd")
const PRESS := {"basin": "left_click", "rug": "throw", "heads": "left_click", "boot": "left_click", "mule": "roll"}
static var g


static func _ok(n: String, yes: bool, more = "") -> void:
	City._say(n, yes, str(more))


static func run(game) -> String:
	g = game
	City.g = g
	Hush.g = g
	City.bad = []
	City._fresh("registan")
	g.Road.whole = true
	g.tutor.finish(g)
	g.god = false
	Hush._at = Vector2.INF
	_all()
	g.inp["attack"] = false
	return "prank ok=%s bad=%s" % [City.bad.is_empty(), " | ".join(City.bad)]


static func _tick(n := 1) -> void:
	for i in n:
		Hush._tick(1)
		g.inp["left_click"] = false


static func _go(joke: String, weapon := "pchak"):
	var e = Hush._stage(weapon)
	g.Hush.Prank.turn = g.Hush.Prank.NAMES.find(joke)
	g.inp["attack"] = true
	g.inp["left_click"] = true
	_tick(1)
	g.inp["attack"] = false
	return e


static func _all() -> void:
	var P = g.Hush.Prank
	P.restore([])
	var coins: int = g.hero.coins
	for joke in P.NAMES:
		for end in P.ENDS:
			var name: String = joke + "+" + end
			var b = null
			var tank = null
			var e = _go(joke)
			_ok(name + ": началось", g.Hush.on(g) and g.Hush.S.get("joke", "") == joke and e.dead, g.Hush.S.get("joke", "нет"))
			if not g.Hush.on(g):
				continue
			_ok(name + ": подсказка", "ПКМ" in g.Hush.hint(g), g.Hush.hint(g))
			if end == "heads":
				b = g._enemy("watch", 0, 0, [], 0.0)
				b.pos = e.pos + Vector2(70, 10)
				b.home = b.pos
				b.state = "patrol"
				b.face = 0.0
			elif end == "boot":
				tank = g._prop("hay", 0.0, 0.0, [], false, "deco")
				tank["pos"] = e.pos + Vector2(150, 0)
				g.inp["aim"] = tank["pos"]
			_tick(14)
			if end == "heads":
				_ok(name + ": второй не поднял тревогу", b.state != "chase", b.state)
				b.state = "patrol"
				b.alert = 0.0
			g.inp[PRESS[end]] = true
			_tick(1)
			_ok(name + ": выбрал", g.Hush.S.get("want", "") == end, g.Hush.S.get("want", ""))
			var n := 0
			while g.Hush.on(g) and n < 240:
				_tick(1)
				n += 1
			_ok(name + ": кончилось", n > 40 and n < 200 and g.hero.ride == null, n)
			_ok(name + ": убит", e.dead and (b == null or b.dead))
			_ok(name + ": тело", e.body_hidden == (end in ["rug", "boot"]) and (e.body_hidden or not e.job.has("draw")), [e.body_hidden, e.job.keys()])
			_ok(name + ": оружие осталось", g.props.filter(func(p): return p["name"] == "weapon_drop").size() >= (2 if b != null else 1))
			if tank != null:
				g.props.erase(tank)
	_ok("все двадцать", P.seen.size() == 20, P.seen.keys())
	_ok("монеты за новые", g.hero.coins - coins == 100, g.hero.coins - coins)
	var kept: Array = JSON.parse_string(JSON.stringify(P.data()))
	P.restore(["мусор", 5, "cap+нет"])
	_ok("мусор из сохранения не берём", P.seen.is_empty(), P.seen)
	P.restore(kept)
	_ok("сохранение помнит", P.seen.size() == 20)
	# второго нажатия нет: обычное убийство
	for w in ["pchak", "mace"]:
		var e = _go("cap", w)
		var n := 0
		while g.Hush.on(g) and n < 260:
			_tick(1)
			n += 1
		_ok("без конца: " + w, e.dead and not e.body_hidden and not e.job.has("draw") and n > 80 and g.hero.ride == null, n)
	# посреди шутки ударили
	for end in ["", "basin", "rug", "mule", "heads"]:
		var e = _go("bag")
		var b = null
		if end == "heads":
			b = g._enemy("watch", 0, 0, [], 0.0)
			b.pos = e.pos + Vector2(70, 10)
			b.state = "patrol"
		_tick(14)
		if end != "":
			g.inp[PRESS[end]] = true
		_tick(28 if end != "" else 10)
		g._hurt_hero(1, g.hero.pos + Vector2(40, 0))
		_tick(20)
		_ok("прервали %s: вор свободен" % end, not g.Hush.on(g) and g.hero.ride == null and e.dead and not e.body_hidden and not e.job.has("draw"), [e.body_hidden, e.job.keys()])
		_ok("прервали %s: второй на месте" % end, b == null or not b.job.has("draw"))
		g.hero.hp = g.hero.max_hp
		g.hero.hurt_t = 0.0
		g.hero.inv_t = 0.0
