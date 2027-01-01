extends RefCounted
# Огород по образцу Stardew Valley (farm.gd): полоса, кетмень, кумган, сезоны, качество, поливалка, пугало.
#   godot --headless --fixed-fps 60 --path . -- --scn --district=city --only=farm_test
const City := preload("res://tools/city_test.gd")
static var g


static func _ok(n: String, yes: bool, more = "") -> void:
	City._say(n, yes, str(more))


static func run(game) -> String:
	g = game
	City.g = g
	City.bad = []
	_all()
	return "farm ok=%s bad=%s" % [City.bad.is_empty(), " | ".join(City.bad)]


static func _calm() -> void:
	g.enemies = []
	g.Talk.on = null
	g.scene = null
	g.inspect = null
	g.hero.ride = null
	for k in ["attack", "left_click", "left_double", "throw", "wall", "interact"]:
		g.inp[k] = false


static func _do(lot: Dictionary, tool: String, k: String) -> bool:
	var F = g.Farm
	_calm()
	F.tool = tool
	var c: Vector2i = g.Yard.cell(k)
	g.hero.pos = g.Yard.foot(g, c) + Vector2(0, 2)
	return F.apply(g, lot, c)


static func _day() -> void:
	g.day_n += 1
	g._garden_sync()


static func _all() -> void:
	var F = g.Farm
	g.city_on = true
	g.jail = null
	g.save_path = "user://farm_test.json"
	var d: Dictionary = g.houses.doors.filter(func(q): return q["kind"] == "mine")[0]
	g.hero.coins = 5000
	g.Yard._buy(g, d)
	var lot: Dictionary = g.Yard.lot_of(d["id"])
	lot["land"] = g.Yard.Land.OLD.duplicate()
	lot["blocks"]["3,6"] = ["bed", 1]
	g.houses.enter(g, d)
	g.day_n = 17
	g.garden_day = 17
	g.season_force = -1
	g.bank = 0
	g.hero.coins = 500
	g.Garden.restore(null)
	F.restore(null)
	_calm()

	# полоса: щелчок берёт кетмень, ПКМ убирает
	g.hero.pos = g.Yard.foot(g, g.Yard.cell("3,6")) + Vector2(0, 40)
	g.inp["left_click"] = true
	F.input(g, F.strip_box(0).get_center(), Vector2.ZERO)
	_ok("кетмень в руке", F.tool == "hoe" and not g.inp["left_click"], F.tool)
	g.inp["throw"] = true
	F.input(g, Vector2.ZERO, Vector2.ZERO)
	_ok("ПКМ убрал", F.tool == "" and not g.inp["throw"])
	# щелчком по клетке копает, удар не проходит
	F.tool = "hoe"
	g.inp["left_click"] = true
	g.inp["attack"] = true
	F.input(g, Vector2(640, 300), F.centre(g, g.Yard.cell("4,6")))
	_ok("вскопал щелчком", lot["blocks"].get("4,6", [""])[0] == "bed" and not g.inp["attack"], lot["blocks"].get("4,6"))
	_ok("убрал пустую", _do(lot, "hoe", "4,6") and not lot["blocks"].has("4,6"))
	_ok("вскопал снова", _do(lot, "hoe", "4,6") and _do(lot, "hoe", "5,6"))

	# семена и сезоны: весной дыня растёт, а осенью не садится
	var was: int = g.hero.coins
	_ok("посадил дыню", _do(lot, "qovun", "3,6") and lot["beds"]["3,6"]["crop"] == "qovun" and g.hero.coins == was - int(g.CROPS["qovun"]["seed"]), lot["beds"].get("3,6"))
	g.season_force = 2
	_ok("осенью дыню не посадить", not _do(lot, "qovun", "4,6") and lot["beds"]["4,6"]["crop"] == "")
	g.season_force = -1
	_ok("на занятое не сажает", not _do(lot, "turp", "3,6"))

	# без воды не растёт, но и не гибнет
	for i in 2:
		_day()
	_ok("сухая стоит", lot["beds"]["3,6"]["grow"] == 0 and not lot["beds"]["3,6"]["rot"] and lot["beds"]["3,6"]["miss"] == 2, lot["beds"]["3,6"])
	# кумган тратит воду, пустой — ставит у грядок кувшин, у кувшина набирают
	F.water = 1
	_ok("полил", _do(lot, "can", "3,6") and F.water == 0 and int(lot["beds"]["3,6"]["watered"]) == g.day_n)
	_ok("политую второй раз не льёт", not _do(lot, "can", "3,6"))
	_do(lot, "turp", "4,6")
	_ok("пустой не поливает", not _do(lot, "can", "4,6"))
	var jug: Array = lot["blocks"].keys().filter(func(k): return lot["blocks"][k][0] == "jug")
	_ok("поставил кувшин один раз", jug.size() == 1 and lot["id"] in F.gave, jug)
	_ok("набрал из кувшина", jug.size() == 1 and _do(lot, "can", jug[0]) and F.water == F.CAN, F.water)
	F.water = 3
	_calm()
	g.Needs.water = 100.0
	_ok("напиться — набрать кумган", g.Needs.jug(g) and F.water == F.CAN)

	# удобрения: зола на день быстрее, навоз к качеству
	_ok("зола в землю", _do(lot, "kul", "5,6") and lot["beds"]["5,6"]["fert"] == "kul")
	_ok("посадил на золу", _do(lot, "sabzi", "5,6") and lot["beds"]["5,6"]["fert"] == "kul")
	_do(lot, "can", "5,6")
	_day()
	_ok("зола: два роста за день", lot["beds"]["5,6"]["grow"] == 2 and g._bed_state(lot["beds"]["5,6"]) == "ripe", lot["beds"]["5,6"])
	F.luck = 0.0
	g.pantry = []
	_calm()
	g._bed_act(lot["beds"]["5,6"])
	_ok("золотой урожай", not g.pantry.is_empty() and int(g.pantry[0].get("q", 0)) == 2 and lot["beds"]["5,6"]["crop"] == "", g.pantry)
	F.luck = 0.99
	_ok("обычный урожай", F.quality({"fert": "navoz"}) == 0)
	F.luck = 0.3
	_ok("навоз поднимает качество", F.quality({"fert": "navoz"}) == 1 and F.quality({}) == 0)
	F.luck = -1.0

	# поливалка поит соседние клетки, пугало и поливалка убираются с возвратом монет
	was = g.hero.coins
	_ok("поставил поливалку", _do(lot, "sprinkler", "4,7") and lot["blocks"]["4,7"][0] == "sprinkler" and g.hero.coins == was - 30, g.hero.coins)
	var grew: int = lot["beds"]["4,6"]["grow"]
	_day()
	_ok("поливалка полила", lot["beds"]["4,6"]["grow"] == grew + 1, lot["beds"]["4,6"])
	_ok("убрал поливалку", _do(lot, "hoe", "4,7") and not lot["blocks"].has("4,7") and g.hero.coins == was, g.hero.coins)

	# не в сезон вянет
	g.season_force = 2
	_day()
	_ok("дыня осенью завяла", lot["beds"]["3,6"]["rot"], lot["beds"]["3,6"])
	g.season_force = -1
	_ok("выкопал кетменём", _do(lot, "hoe", "3,6") and lot["beds"]["3,6"]["crop"] == "" and lot["blocks"]["3,6"][0] == "bed")

	# вороны: большой огород без пугала теряет, с пугалом цел
	g.season_force = 1
	var keys := []
	for x in 9:
		var k := "%d,8" % (2 + x)
		lot["blocks"][k] = ["bed", 1]
		lot["beds"][k] = {"crop": "qovoq", "grow": 0, "dry": 0, "watered": 0, "rot": false}
		keys.append(k)
	var count := func(): return keys.filter(func(k): return lot["beds"][k]["crop"] != "").size()
	for i in 12:
		F.after(g, i)
	var left: int = count.call()
	_ok("вороны клюют", left < 9 and left >= F.FLOCK - 1, left)      # ещё одна живая грядка — репа
	lot["blocks"]["6,9"] = ["scarecrow", 1]
	for k in keys:
		lot["beds"][k]["crop"] = "qovoq"
	for i in 12:
		F.after(g, i)
	_ok("пугало бережёт", count.call() == 9, count.call())
	g.season_force = -1

	# разбойники сломали: кетмень чинит даром, E чинит за три монеты, посаженное на месте
	lot["blocks"]["4,6"][1] = 0
	lot["beds"]["4,6"]["crop"] = "turp"
	_ok("кетмень чинит грядку", _do(lot, "hoe", "4,6") and g.Yard.whole(lot, "4,6") and lot["beds"]["4,6"]["crop"] == "turp", lot["blocks"]["4,6"])
	lot["blocks"]["4,6"][1] = 0
	var paid: int = g.hero.coins
	_ok("E чинит за монеты", g.Yard.fix(g, lot, "4,6") and g.Yard.whole(lot, "4,6") and g.hero.coins == paid - g.Yard.FIX, [paid, g.hero.coins])
	_ok("целое не чинит", not g.Yard.fix(g, lot, "4,6"))

	# зелёная комната: трава, лианы, забор
	var green: Dictionary = g.Yard.Wing.look({"land": ["shop", "garden"], "big": {"garden": 2}}, "garden")
	_ok("комната зелёная", green["floor"] == "lush" and green.get("green", false), green)
	_ok("картинки лиан и забора", ["fm_liana", "fm_bush", "fm_fence", "fm_gate", "fm_vine", "fm_vine_v"].all(func(n): return load("res://props.gd").has(n)))

	# сохранение
	F.water = 5
	lot["beds"]["4,6"]["fert"] = "navoz"
	var keep = JSON.parse_string(JSON.stringify([g.Yard.data(), F.data()]))
	g.Yard.restore(keep[0])
	F.restore(keep[1])
	lot = g.Yard.lot_of(d["id"])
	var b: Dictionary = lot["beds"]["4,6"]
	_ok("сохранилось", F.water == 5 and lot["id"] in F.gave and b.get("v", 0) == 1 and b.get("fert", "") == "navoz" and lot["blocks"]["6,9"][0] == "scarecrow", [F.water, F.gave, b])
	g.Yard.rebuild(g)

	# полоса видна у грядок и прячется, когда гонится стража
	_calm()
	g.hero.pos = g.Yard.foot(g, g.Yard.cell("4,6")) + Vector2(0, 30)
	_ok("полоса у грядок", F.shown(g))
	g.hero.pos += Vector2(900, 0)
	F.tool = ""
	_ok("вдали не мешает", not F.shown(g))
	for id in F.TOOLS:
		_ok("значок " + id, F.icon(g, id) != null and F.icon(g, id).get_width() > 4)
