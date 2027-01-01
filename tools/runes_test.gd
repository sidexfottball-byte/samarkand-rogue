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
	_ok("stolen_arm", R.lv(g, "ot") == 0 and R.room(g, "axe") == 1 and not R.mine(g, "axe"))
	g._use_weapon()
	_ok("wears", int(g.hero.weapon["dur"]) == 4)
	_ok("stolen_in", R.insert(g, "ot") == "" and R.lv(g, "ot") == 1 and R.insert(g, "muz") != "")
	for k in 9: g._use_weapon()
	_ok("stolen_mine", g.hero.weapon != null and int(g.hero.weapon["dur"]) == 4 and "axe" in g.smithy.own(g))
	R._loose(g)
	_ok("kept_in", R.inside("axe") == ["ot"])
	g.hero.weapon = null
	R._loose(g)
	_ok("loose", not R.arms.has("axe") and R.bag["ot"] == 1 and R.inside("sabre") == ["ot"], R.data())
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
	g.hero.coins = 980
	g.bank = 0
	var hit: int = g.smithy.edge(g)
	for k in 3:
		var it: Dictionary = M.smith(g)["opts"].filter(func(o): return String(o["t"]).begins_with("Закалить"))[0]
		_ok("offer_%d" % k, "ступень %d" % (k + 1) in String(it["t"]) and not it.has("off"), it)
		it["act"].call()
	_ok("three_steps", g.smithy.temper["sabre"] == 3 and g.smithy.edge(g) == hit + 3 and g.smithy.iron == 0 and g.smithy.bag == 0 and g.hero.coins == 20, [g.smithy.temper, g.smithy.iron, g.smithy.bag, g.hero.coins, g.bank])
	_ok("no_fourth", not "Закалить" in str(M.smith(g)["opts"]))
	R.bag = {"ot": 1, "tosh": 1}
	R.insert(g, "ot")
	R.insert(g, "tosh")
	# вынуть и переставить можно где угодно, даром: щелчок по слоту в сумке
	var Page = load("res://rune_page.gd")
	var was: int = g.hero.coins
	g.pause.runes_on = true
	Page.input(g.pause, g, Page._slot(0, 0).get_center(), true)
	_ok("click_out", R.bag == {"ot": 1} and R.inside("sabre").is_empty() and g.hero.coins == was, R.data())
	Page.input(g.pause, g, Page._slot(1, 0).get_center(), true)
	_ok("click_out_body", R.body.is_empty() and R.bag == {"ot": 1, "tosh": 1}, R.data())
	# перенёс с сабли на кистень
	Page.input(g.pause, g, Page._cell(R.LIST.keys().find("ot")).get_center(), true)
	_ok("click_in", R.inside("sabre") == ["ot"], R.data())
	g.hero.inv = [{"k": "weapon", "id": "kisten", "dur": 9, "max": 9, "src": ""}]
	Page.input(g.pause, g, Page._slot(0, 0).get_center(), true)
	Page.input(g.pause, g, Page.ARM.get_center(), true)
	Page.input(g.pause, g, Page._cell(R.LIST.keys().find("ot")).get_center(), true)
	_ok("moved", R.held(g) == "kisten" and R.inside("kisten") == ["ot"] and R.inside("sabre").is_empty(), [R.held(g), R.data()])
	_ok("next_wraps", Page.next(g.pause, g) and R.held(g) == "sabre", R.held(g))
	g.pause.runes_on = false
	g.hero.weapon = null
	g.hero.inv = []
	g.hero.holster = false
	R.restore({})
	g.smithy.iron = 0
	g.kits_own = ["sling"]
	g.kit = "sling"
	g.smithy.temper = {}


static func run(game) -> String:
	g = game
	City.g = game
	City.bad = []
	var R = g.runes
	g.save_path = "user://runes_test.json"
	# место под руну: купил, сохранилось, даёт руны на выходе; камня в логове больше нет (02.01)
	R.restore({})
	g._enter_lair()
	var Station = load("res://station.gd")
	_ok("station", Station.show(g, 1) and g.pause.open == "tree" and Station.tab == 1)
	g.bank = 0
	Station.frame(g, Station.GROW.get_center(), true, 0.1)
	_ok("poor", R.level == 0)
	g.bank = 300
	Station.frame(g, Station.GROW.get_center(), true, 0.1)
	Station.frame(g, Station.GROW.get_center(), true, 0.1)
	_ok("buy", g.bank == 40 and R.level == 2 and R.slots_max() == 5, [g.bank, R.level])
	g.pause.open = ""
	R.restore({})
	g._load_save()
	_ok("saved", R.level == 2, R.level)
	# камни только в подземелье: в городе ни одного, внизу один на три яруса
	g.clock = g.NIGHT_START
	for day in 4:
		g.day_n = day + 1
		City._fresh("gur")
		_ok("no_city_stones_%d" % day, not g.town.props_all.any(func(p): return p["name"] == "rune_stone"))
	_ok("start_runes", R.total() == 2, R.data())
	R.restore({"level": 2})
	R.sync(g, true)
	g.hero.runes = {}
	g.god = false
	g.deep.enter(g)
	var s := {}
	for n in 6:
		g.deep.floor_n = n + 1
		g.deep._open(g)
		var found: Array = g.props.filter(func(p): return p["name"] == "rune_stone")
		_ok("deep_stone_%d" % n, found.size() == int((n + 1) % 3 == 0), found.size())
		if found.is_empty():
			continue
		s = found[0]
		g.hero.pos = s["pos"] + Vector2(0, 44)
		_ok("target_%d" % n, not g._blocked(g.hero.pos, 13.0) and g._interact_target().get("obj") == s, g._interact_target().get("label", ""))
	g.hero.pos = s["pos"] + Vector2(0, 44)
	g._interact()
	City._tick(3)
	_ok("three", s["lay"].size() == 3)
	var pick: Dictionary = s["lay"][1]
	g.hero.pos = pick["pos"] + Vector2(0, 14)
	_ok("pick_target", g._interact_target().get("obj") == pick, g._interact_target().get("label", ""))
	g._interact()
	City._tick(3)
	_ok("one", R.count(pick["rune"]) == 1 and R.total() == 1 and s["lay"].is_empty() and s["done"], R.data())
	g.deep.leave(g)
	R.restore({})
	City._fresh("gur")
	g.god = false
	_slots(R)
	# со стражи руны не падают
	for kind in ["guard", "shield", "watch"]:
		for n in 40:
			var dead = g._enemy(kind, 0, 0, [])
			R.slain(g, dead)
			g.enemies.erase(dead)
	_ok("со стражи без рун", not g.props.any(func(q): return q.has("rune")))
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
