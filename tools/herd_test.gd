extends RefCounted
# Скотный двор: купить, накормить, подоить, остричь, собрать яйца, чужая курица и корова. --scn --district=city --only=herd_test
const City := preload("res://tools/city_test.gd")
const DT := 1.0 / 60.0
static var g


static func _ok(n: String, yes: bool, more = "") -> void:
	City._say(n, yes, str(more))


static func _tick(n := 1) -> void:
	for i in n:
		g.time += DT
		g._update_play(DT)
		for k in ["roll", "throw", "interact"]:
			g.inp[k] = false


static func run(game) -> String:
	g = game
	City.g = g
	City.bad = []
	_all()
	return "herd ok=%s bad=%s" % [City.bad.is_empty(), " | ".join(City.bad)]


static func _quiet() -> void:
	g.enemies = []
	g.Talk.on = null
	g.scene = null
	g.inspect = null


static func _press(at: Vector2) -> String:
	_quiet()
	for i in g.Herd.live:      # остальные отошли, чтобы проверять одного
		var a: Dictionary = g.Herd.live[i]
		if a["pos"].distance_to(at) > 24.0:
			a["pos"] = a["base"] + Vector2(-130 + 85 * (int(i) % 4), 120)
			a["walk"] = false
			a["t"] = 9.0
			if a["pos"].distance_to(at) < 90.0:
				a["pos"] = a["base"] + Vector2(130, 60)
	g.hero.pos = at
	_tick()
	var what: String = g.Stead.near.get("verb", "")
	g.inp["interact"] = true
	_tick()
	var how: String = g.hero.ride.get("act", g.hero.ride.get("how", "?")) if g.hero.ride != null else ""
	g.inp["move"] = Vector2.ZERO
	_tick(130)
	_ok("движение кончилось", g.hero.ride == null, g.hero.ride)
	return "%s/%s" % [what.get_slice(" ", 0), how]


static func _night() -> void:
	g.day_n += 1
	g._garden_sync()


static func _wild_one(kind: String) -> Dictionary:
	var list: Array = g.town.props_all.filter(func(p): return p.get("farm", "") == kind)
	return {} if list.is_empty() else list[0]


static func _all() -> void:
	var H = g.Herd
	g.city_on = true
	g.jail = null
	g.save_path = "user://herd_test.json"
	# живность в городе есть и ходит, не проваливаясь в стены
	var count := {}
	for p in g.town.props_all:
		if p.has("farm"):
			count[p["farm"]] = int(count.get(p["farm"], 0)) + 1
	print("ЖИВНОСТЬ ", count)
	_ok("в городе ходят", int(count.get("hen", 0)) >= 9 and int(count.get("goat", 0)) >= 3 and count.get("cow", 0) == 1 and count.get("cock", 0) == 2, count)
	_ok("чорвадор на Базаре", g.town.cell_of("bazaar").get("props", []).any(func(p): return p["name"] == "herd_stall"))
	# без хлева не продаёт
	g.hero.coins = 5000
	H.restore(null)
	_ok("без хлева нельзя", H.buy(g, "cow") is String and H.own.is_empty() and g.hero.coins == 5000)
	var d: Dictionary = g.houses.doors.filter(func(q): return q["kind"] == "mine")[0]
	g.Yard._buy(g, d)
	var lot: Dictionary = g.Yard.lot_of(d["id"])
	var E = g.Yard.Estate
	_ok("сперва огород", E.early(lot, "byre") != "")
	E.set_up(g, lot, "garden")
	E._ground(lot, "byre")
	E.set_up(g, lot, "byre")
	_ok("хлев стоит", not H.byre(g).is_empty() and E.has(lot, "byre"))
	g.houses.enter(g, d)
	_tick(20)
	var k: String = H.byre(g)[1]
	var at: Vector2 = g.Yard.foot(g, g.Yard.cell(k)) + Vector2(0, 30)
	g.day_n = 20
	g.garden_day = 20
	g.pantry = []
	var coins: int = g.hero.coins
	for id in ["hen", "goat", "sheep", "cow"]:
		_ok("купил " + id, H.buy(g, id) is Dictionary)
	_ok("заплатил", g.hero.coins + g.bank == coins + g.bank - ["hen", "goat", "sheep", "cow"].reduce(func(a, q): return a + int(H.KIND[q]["price"]), 0), g.hero.coins)
	_tick(300)
	_ok("не вышли из загона", H.live.size() == 4 and H.live.values().all(func(a): return H._ok(g, lot, a["pos"]) and g.Yard.Wing.at(lot, Vector2i((a["pos"] / 48.0).floor()) - g.Yard.org(g)) == "byre"), H.live)
	_night()
	_ok("с утра готово", H.own.map(func(a): return a["ready"]) == [true, true, false, true], H.own)
	# сохранение
	var keep = JSON.parse_string(JSON.stringify(H.data()))
	H.restore(keep)
	_ok("хлев сохраняется", H.own.size() == 4 and H.own[3]["ready"] and int(H.own[2]["n"]) == 1, H.own)
	_ok("строка под часами", "обойди хлев" in g.Supply.line(g) and "задай корма" in g.Supply.line(g), g.Supply.line(g))
	_tick(2)
	for q in [[0, "собрать/reap", "tuxum", 2], [1, "подоить/milk", "sut", 1], [3, "подоить/milk", "sut", 4]]:
		H.live[q[0]]["walk"] = false
		H.live[q[0]]["t"] = 9.0
		var did := _press(H.live[q[0]]["pos"] + Vector2(-20, 6))
		_ok("взял %s" % q[2], did == q[1] and g.den.have(g, q[2]) == q[3], [did, g.pantry])
	var fund: int = g.bank + g.hero.coins
	var fed := _press(at)
	_ok("накормил", fed == "задать/feed" and H.hungry(g).is_empty() and g.bank + g.hero.coins == fund - 4, [fed, fund, g.bank, g.hero.coins])
	_night()
	_press(at)
	_night()
	_ok("шерсть на третий день", H.own[2]["ready"], H.own[2])
	_tick(2)
	H.live[2]["walk"] = false
	H.live[2]["t"] = 9.0
	_ok("остриг", _press(H.live[2]["pos"] + Vector2(-20, 6)) == "остричь/shear" and g.den.have(g, "jun") == 2, g.pantry)
	# голодные стоят, но живы
	for a in H.own:
		a["ready"] = false
	for n in 4:
		_night()
	_ok("голодные ничего не дают", H.own.size() == 4 and H.own.all(func(a): return not a["ready"]), H.own)
	_ok("молоко скисло, шерсть цела", g.den.have(g, "sut") == 0 and g.den.have(g, "jun") == 2, g.pantry)
	g.hunger = 20.0
	_ok("шерсть не едят", not g._eat_pantry() and g.den.have(g, "jun") == 2)
	for id in ["sut", "tuxum", "jun"]:
		_ok("в лавку " + id, g.GOODS.has(g.Supply.GOOD[id]) and g.Pix.tex(g.GOODS[g.Supply.GOOD[id]]["spr"]) != null)
	# кухня
	g.larder = {"ris": 1, "un": 1, "oil": 1}
	g.pantry = [{"id": "sut", "day": g.day_n}, {"id": "sut", "day": g.day_n}, {"id": "tuxum", "day": g.day_n}, {"id": "tuxum", "day": g.day_n}]
	g.hero.inv = []
	for id in ["shirguruch", "barak"]:
		_ok("хватает на " + id, g.den.can_cook(g, id))
		g.den.cook = {"rec": id, "cur": 0, "pos": 0.0, "dir": 1.0, "zone": 0.5, "fails": 0, "flash": 0.0}
		g.den.finish_cook(g, true)
		_ok("готово " + id, g.hero.inv.filter(func(q): return q.get("id", "") == id).size() == int(g.den.RECIPES[id]["count"]) and g.Pix.fine(id) != null)
	_ok("запасы ушли", g.pantry.is_empty())
	# чужая живность. За эти дни ночной налёт мог сломать хлев, а без него курицу не поймать: чиним
	lot["blocks"][k] = ["byre", 3]
	_ok("в малом хлеву места нет", H.cap(g) == 4)
	lot["big"]["byre"] = 2
	_ok("расширил, влезет восемь", H.cap(g) == 8)
	lot["big"]["byre"] = 3
	g.houses.leave(g)
	_tick(5)
	# случайный ночной налёт мог бы доломать хлев посреди проверки: тогда курицу некуда нести и подсказки нет
	g.Shop.live_raid = {}
	lot["shop"]["raid"] = {}
	lot["blocks"][k] = ["byre", 3]      # налёт мог случиться и до того, как сняли whole
	for q in [["cow", "подоить", "sut"], ["hen", "поймать", "hen"]]:
		var p := _wild_one(q[0])
		_quiet()
		g.hero.pos = p["pos"] + Vector2(-30, 4)
		g.wanted = false
		_tick(2)
		_quiet()
		p["walk"] = false
		p["t"] = 9.0
		g.hero.pos = p["pos"] + Vector2(-30, 4)
		var t: Dictionary = H.near(g)
		_ok("подсказка " + q[0], String(t.get("label", "")).to_lower().begins_with(q[1]), [t.get("label", ""), g._interact_target().get("label", ""), "розыск" if g.wanted else "", H.gone(g, p), p in g.props, g.hero.pos.distance_to(p["pos"]), H.room(g), g.houses.on, g.hero.ride != null, g.hero.carry != null, H.own.size()])
		if not t.is_empty():
			t["obj"]["use"].call(g, null)
		_tick(90)
	_ok("молоко и курица", g.den.have(g, "sut") == 1 and H.own.size() == 5 and H.own[4]["kind"] == "hen", [g.pantry, H.own])
	_ok("курицы на улице нет", H.gone(g, _wild_one("hen")))
	g.day_n += H.BACK
	_ok("завели новую", not H.gone(g, _wild_one("hen")))
	# полный хлев
	while H.own.size() < H.CAP:
		H.add(g, "goat")
	_ok("больше не влезет", not H.room(g) and H.buy(g, "hen") is String)
	H.restore(null)
