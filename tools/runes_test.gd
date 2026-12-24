extends RefCounted
# Проверка рун: --scn --only=runes_test
const City := preload("res://tools/city_test.gd")
static var g


static func _ok(name: String, ok: bool, more = "") -> void:
	City._say(name, ok, more)


# слоты: куда ложится, когда не лезет, как вынимают
static func _slots(R) -> void:
	R.restore({"bag": {"ot": 2, "muz": 1, "soya": 5}})
	g.hero.weapon = null
	g.hero.blade_on = ""
	g.kits_own = ["sling", "sabre"]
	g.kit = "sabre"
	g.smithy.temper = {}
	R.sync(g, true)
	_ok("shut", R.insert(g, "ot") != "" and R.bag["ot"] == 2)
	g.smithy.temper = {"sabre": 1}
	_ok("in_arm", R.insert(g, "ot") == "" and R.lv(g, "ot") == 1 and R.bag["ot"] == 1)
	_ok("full_arm", R.insert(g, "muz") != "" and R.lv(g, "muz") == 0)
	for k in 5: R.insert(g, "soya")
	_ok("body3", R.body.size() == 3 and R.lv(g, "soya") == 3 and R.bag["soya"] == 2, R.data())
	g.kit = "sling"
	R.sync(g)
	_ok("other_arm", R.lv(g, "ot") == 0 and R.lv(g, "soya") == 3, g.hero.runes)
	g.kit = "sabre"
	g.hero.weapon = {"id": "axe", "dur": 5, "max": 5, "src": "guard"}
	R.sync(g)
	_ok("stolen_arm", R.lv(g, "ot") == 0 and R.insert(g, "ot") != "")
	g.hero.weapon = null
	R.sync(g)
	_ok("pull", R.pull(g, "sabre", 0) == "ot" and R.bag["ot"] == 2 and R.lv(g, "ot") == 0)
	R.restore({"level": 2})
	R.sync(g, true)
	g.smithy.temper = {}


# кузнец: монеты и железо, три ступени, руну вынимает за плату
static func _smith(R) -> void:
	var M = g.Masters
	R.restore({})
	g.kits_own = ["sabre"]
	g.blades_own = {}
	g.kit = "sabre"
	g.hero.weapon = null
	g.smithy.temper = {}
	g.smithy.iron = 11
	g.smithy.bag = 1
	g.hero.coins = 500
	g.bank = 0
	var hit: int = g.smithy.edge(g)
	for k in 3:
		var m: Dictionary = M.smith(g)
		_ok("offer_%d" % k, "ступень %d" % (k + 1) in String(m["opts"][0]["t"]) and not m["opts"][0].has("off"), m["opts"][0])
		m["opts"][0]["act"].call()
	_ok("three_steps", g.smithy.temper["sabre"] == 3 and g.smithy.edge(g) == hit + 3 and g.smithy.iron == 0 and g.smithy.bag == 0 and g.hero.coins == 20, [g.smithy.temper, g.smithy.iron, g.smithy.bag, g.hero.coins, g.bank])
	_ok("no_fourth", not "Закалить" in str(M.smith(g)["opts"][0]["t"]))
	R.bag = {"ot": 1, "tosh": 1}
	R.insert(g, "ot")
	R.insert(g, "tosh")
	g.hero.coins = 45
	var m2: Dictionary = M.pull(g, "sabre")
	m2["opts"][0]["act"].call()
	_ok("paid_pull", g.hero.coins == 5 and R.bag == {"ot": 1} and R.inside("sabre").is_empty(), [g.hero.coins, R.data()])
	M.pull(g, "")["opts"][0]["act"].call()
	_ok("poor_pull", g.hero.coins == 5 and R.body == ["tosh"])
	# дома то же, но за железо
	g.smithy.iron = 1
	M.forge(g)
	M.pull(g, "")["opts"][0]["act"].call()
	_ok("home_pull", g.smithy.iron == 0 and R.body.is_empty() and R.bag == {"ot": 1, "tosh": 1}, R.data())
	g.kits_own = ["sling"]
	g.kit = "sling"
	g.smithy.temper = {}


static func run(game) -> String:
	g = game
	City.g = game
	City.bad = []
	var R = g.runes
	g.save_path = "user://runes_test.json"
	# камень предков: купил, сохранилось, даёт руны на выходе; к нему можно подойти
	R.restore({})
	g._enter_lair()
	var one := []
	R.objects(g, one)
	var o: Dictionary = one[0]
	g.bank = 0
	_ok("poor", not o["act"].call())
	g.bank = 300
	_ok("buy", o["act"].call() and o["act"].call() and g.bank == 40 and R.level == 2 and R.slots_max() == 5, [g.bank, R.level])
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
	_ok("start_runes", R.total() == 2, R.data())
	R.restore({"level": 2})
	R.sync(g, true)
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
	_ok("one", R.count(pick["rune"]) == 1 and R.total() == 1 and s["lay"].is_empty() and s["done"], R.data())
	_slots(R)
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
	g.hero.runes = {"temir": 1}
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
	R.restore({})
	R.sync(g, true)
	var top: int = g.hero.max_hp
	R.give(g, "tosh")
	_ok("stone", g.hero.max_hp == top + 1)
	g.hero.runes = {"oltin": 2, "shamol": 1, "soya": 1}
	_ok("passive", R.coins(g, 40) == 60 and R.speed(g) > 1.05 and R.roll(g) < 0.9 and R.hush(g) < 0.8)
	for k in 6:
		R.give(g, "oltin")
	_ok("top", R.lv(g, "oltin") <= R.TOP and R.count("oltin") == 6 and not "oltin" in R.offer(g, 9), R.data())
	# прежнее сохранение: руны были на воре все вместе, ни одна не пропала
	R.restore({"level": 1, "kept": {"ot": 2, "temir": 1, "tosh": 3, "soya": 2, "oltin": 1}})
	_ok("old_all", R.total() == 9 and R.body.size() == 4, R.data())
	g.smithy.temper = {"sling": 2}
	g.kit = "sling"
	City._fresh("gur")
	_ok("old_arm", R.inside("sling").size() == 2 and R.total() == 9, R.data())
	# поймали: пропало найденное, прежнее на месте; вместе с оружием забирают его руны и ступень, и возвращают
	g.kits_own = ["sling", "sabre"]
	g.smithy.temper = {"sabre": 2}
	g.kit = "sabre"
	R.restore({"body": ["soya"], "arms": {"sabre": ["ot", "ot"]}, "bag": {"muz": 1}})
	City._fresh("gur")
	g.kit = "sabre"
	R.sync(g, true)
	_ok("lv2", R.lv(g, "ot") == 2 and g.smithy.edge(g) == 2, [g.hero.runes, g.smithy.edge(g)])
	R.give(g, "yashin", true)
	R.give(g, "tosh", true)
	_ok("found", R.total() == 6 and R.body == ["soya", "tosh"], R.data())
	g._seize()
	_ok("seized", R.total() == 2 and R.body == ["soya"] and R.bag == {"muz": 1} and not g.smithy.temper.has("sabre") and g.seized["runes"] == ["ot", "ot"], [R.data(), g.seized])
	g.seized = JSON.parse_string(JSON.stringify(g.seized))
	g._give_back()
	_ok("back", R.inside("sabre") == ["ot", "ot"] and g.smithy.temper["sabre"] == 2 and g.kit == "sabre", [R.data(), g.smithy.temper])
	# сохранение туда и обратно
	var d = JSON.parse_string(JSON.stringify(R.data()))
	var all: int = R.total()
	R.restore(d)
	_ok("round", R.total() == all and R.inside("sabre") == ["ot", "ot"] and R.body == ["soya"], R.data())
	R.restore({"body": ["ot", "ерунда", 5], "arms": {"sabre": "x", "axe": ["soya"]}, "bag": {"zzz": 3, "ot": -4}})
	_ok("junk", R.total() == 0, R.data())
	_smith(R)
	R.restore({})
	g.city_on = false
	g._new_run()
	return "runes ok=%s bad=%s" % [City.bad.is_empty(), str(City.bad)]
