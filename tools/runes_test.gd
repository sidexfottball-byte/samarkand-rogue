extends RefCounted
# Проверка рун: --scn --only=runes_test
const City := preload("res://tools/city_test.gd")
static var g


static func _ok(name: String, ok: bool, more = "") -> void:
	City._say(name, ok, more)


static func run(game) -> String:
	g = game
	City.g = game
	City.bad = []
	var R = g.runes
	g.save_path = "user://runes_test.json"
	# камень предков: купил, сохранилось, даёт руны на выходе; к нему можно подойти
	R.restore({})
	g._enter_lair()
	var o: Dictionary = g.den.objects(g).filter(func(q): return q["kind"] == "elder_stone")[0]
	var stand := false
	for a in 16:
		var q: Vector2 = o["pos"] + Vector2.from_angle(a * TAU / 16.0) * 42.0
		if g.den.can_stand(g, q) and not o["solid"].has_point(q):
			g.den.pos = q
			stand = stand or g.den.nearest(g.den.objects(g)).get("kind", "") == "elder_stone"
	_ok("reach_home", stand)
	for other in g.den.objects(g):
		if other["kind"] != "elder_stone" and other.has("solid") and other["solid"].intersects(o["solid"]):
			_ok("overlap", false, other["kind"])
	g.bank = 0
	_ok("poor", not o["act"].call())
	g.bank = 300
	_ok("buy", o["act"].call() and o["act"].call() and g.bank == 40 and R.level == 2, [g.bank, R.level])
	R.restore({})
	g._load_save()
	_ok("saved", R.level == 2, R.level)
	# камни в городе: шесть мест, у каждого можно выбрать одну из трёх
	g.clock = g.NIGHT_START
	var n := 0
	for day in 4:
		g.day_n = day + 1
		City._fresh("gur")
		g.god = false
		var found: Array = g.town.props_all.filter(func(p): return p["name"] == "rune_stone")
		_ok("stones_%d" % day, found.size() >= 4, found.size())
		n += found.size()
		for p in found:
			g.town.last_at = Vector2(-1e6, -1e6)
			City._put(p["pos"] + Vector2(0, 44))
			_ok("free", not g._blocked(g.hero.pos, 13.0), p["pos"] / 48.0)
			_ok("target", g._interact_target().get("obj") == p, [p["pos"] / 48.0, g._interact_target().get("label", "")])
	_ok("start_runes", g.hero.runes.values().reduce(func(a, b): return a + b, 0) == 2, g.hero.runes)
	g.hero.runes = {}
	var s: Dictionary = g.town.props_all.filter(func(p): return p["name"] == "rune_stone")[0]
	City._put(s["pos"] + Vector2(0, 44))
	g._interact()
	City._tick(3)
	_ok("three", s["lay"].size() == 3)
	var pick: Dictionary = s["lay"][1]
	City._put(pick["pos"] + Vector2(0, 14))
	_ok("pick_target", g._interact_target().get("obj") == pick, g._interact_target().get("label", ""))
	g._interact()
	City._tick(3)
	_ok("one", g.hero.runes == {pick["rune"]: 1} and s["lay"].is_empty() and s["done"], g.hero.runes)
	# сила рун
	g.hero.runes = {}
	var foe := func(x: float):
		var e = g._enemy("guard", 0, 0, [])
		e.pos = g.hero.pos + Vector2(x, 0)
		e.hp = 20
		e.state = "chase"
		return e
	var a = foe.call(60.0)
	var b = foe.call(120.0)
	R.give(g, "temir")
	g._hurt_enemy(a, 1, Vector2.RIGHT, 0.0)
	_ok("iron", a.hp == 18, a.hp)
	g.hero.runes = {"yashin": 1}
	R.hits = 2
	g._hurt_enemy(a, 1, Vector2.RIGHT, 0.0)
	_ok("bolt", a.hp == 17 and b.hp == 19, [a.hp, b.hp])
	g.hero.runes = {"muz": 1}
	R.hits = 2
	g._hurt_enemy(a, 1, Vector2.RIGHT, 0.0)
	_ok("ice", a.stun > 1.0, a.stun)
	g.hero.runes = {"ot": 2}
	g._hurt_enemy(b, 1, Vector2.RIGHT, 0.0)
	for i in 150:
		R.update(g, 1.0 / 60.0)
	_ok("fire", b.hp == 16 and R.fires.is_empty(), b.hp)
	g.hero.runes = {"qon": 3}
	g.hero.hp = 1
	g._kill_enemy(b, false)
	_ok("blood", g.hero.hp == 2, g.hero.hp)
	var top: int = g.hero.max_hp
	R.give(g, "tosh")
	_ok("stone", g.hero.max_hp == top + 1)
	g.hero.runes = {"oltin": 2, "shamol": 1, "soya": 1}
	_ok("passive", R.coins(g, 40) == 60 and R.speed(g) > 1.05 and R.roll(g) < 0.9 and R.hush(g) < 0.8)
	for k in 5:
		R.give(g, "oltin")
	_ok("top", R.lv(g, "oltin") == R.TOP and not "oltin" in R.offer(g, 9))
	# погиб или вернулся — руны пропали
	R.level = 0
	City._fresh("gur")
	_ok("gone", g.hero.runes.is_empty(), g.hero.runes)
	g.city_on = false
	g._new_run()
	return "runes ok=%s bad=%s" % [City.bad.is_empty(), str(City.bad)]
