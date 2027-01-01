extends RefCounted
# Огород целиком: посеять, полить ряд, поспать, собрать, снова посеять своими семенами, сварить. --scn --district=city --only=garden_test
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
	return "garden ok=%s bad=%s" % [City.bad.is_empty(), " | ".join(City.bad)]


# E у этой грядки настоящей кнопкой и до конца движения
static func _press(k: String) -> String:
	g.enemies = []      # случайные гости не перехватят E
	g.Talk.on = null
	g.scene = null
	g.inspect = null
	g.hero.pos = g.Yard.foot(g, g.Yard.cell(k)) + Vector2(0, 2)
	_tick()
	var what: String = g.Stead.near.get("verb", "")
	g.inp["interact"] = true
	_tick()
	var how: String = g.hero.ride.get("act", "?") if g.hero.ride != null else ""
	_tick(75)
	_ok("движение кончилось", g.hero.ride == null)
	return "%s/%s" % [what.get_slice(" ", 0).trim_suffix(":"), how]


static func _all() -> void:
	var G = g.Garden
	g.city_on = true
	g.jail = null
	g.save_path = "user://garden_test.json"
	var d: Dictionary = g.houses.doors.filter(func(q): return q["kind"] == "mine")[0]
	g.hero.coins = 5000
	g.Yard._buy(g, d)
	var lot: Dictionary = g.Yard.lot_of(d["id"])
	lot["land"] = g.Yard.Land.OLD.duplicate()
	var keys := []
	for y in 2:
		for x in 3:
			var k := "%d,%d" % [2 + x, 5 + y]
			lot["blocks"][k] = ["bed", int(g.Yard.B.LIST["bed"]["hp"])]
			keys.append(k)
	g.houses.enter(g, d)
	_tick(30)
	g.enemies = []
	g.pantry = []
	g.larder = {}
	g.day_n = 17      # весна: дальше лето, всё растёт в сезон
	g.garden_day = 17
	g.season_force = -1
	G.restore(null)
	g.Farm.restore(null)
	g.bank = 0
	g.hero.coins = 100
	# посеял все шесть видов, семена за деньги
	var fee := 0
	for i in 6:
		g.seed_pick = G.ORDER[i]
		fee += int(g.CROPS[G.ORDER[i]]["seed"])
		var did := _press(keys[i])
		_ok("посеял " + G.ORDER[i], did == "посадить/sow" and lot["beds"][keys[i]]["crop"] == G.ORDER[i], [did, lot["beds"].get(keys[i])])
	_ok("семена куплены", g.hero.coins + g.bank == 100 - fee, [g.hero.coins, g.bank, fee])
	for s in 4:
		for id in G.ORDER:
			_ok("рисунок %s %d" % [id, s], (G._patch(id, s) if id in G.MELONS else g.Stead.Art.plant(id, s)).get_used_rect().size.x > 0)
	# каждую грядку поливает из кумгана
	for day in 4:
		if day > 0:
			g.day_n += 1
			g._garden_sync()
		g.Farm.water = g.Farm.CAN
		for k in keys:
			if g._bed_state(lot["beds"][k]) != "grow":
				continue
			var did := _press(k)
			_ok("полил %s, день %d" % [k, day], did == "полить/water" and int(lot["beds"][k]["watered"]) == g.day_n, [did, lot["beds"][k]])
	g.day_n += 1
	g._garden_sync()
	_ok("всё созрело", keys.all(func(k): return g._bed_state(lot["beds"][k]) == "ripe"), lot["beds"])
	# сохранение и загрузка со спелым
	var keep = JSON.parse_string(JSON.stringify([g.Yard.data(), {"turp": 3, "olma": 5, "qovoq": -1}]))
	g.Yard.restore(keep[0])
	G.restore(keep[1])
	lot = g.Yard.lot_of(d["id"])
	_ok("огород сохраняется", keys.all(func(k): return g._bed_state(lot["beds"][k]) == "ripe") and G.seed == {"turp": 3}, [lot["beds"], G.seed])
	G.restore(null)
	g.Yard.rebuild(g)
	var fed: int = 2 if g.Goals.Kin.perk("umid") else 1
	for i in 6:
		var did := _press(keys[i])
		_ok("собрал " + G.ORDER[i], did == "собрать/reap" and G.own(G.ORDER[i]) == 1 and g.den.have(g, G.ORDER[i]) == fed, [did, G.seed, g.pantry])
		_ok("в лавку " + G.ORDER[i], g.GOODS.has(g.Supply.GOOD[G.ORDER[i]]) and g.Pix.tex(g.GOODS[g.Supply.GOOD[G.ORDER[i]]]["spr"]) != null)
	# своими семенами даром
	var coins: int = g.hero.coins + g.bank
	g.seed_pick = "tarvuz"
	var again := _press(keys[0])
	_ok("посеял своё даром", again == "посадить/sow" and G.own("tarvuz") == 0 and g.hero.coins + g.bank == coins, [again, G.seed, g.hero.coins])
	# наступила осень: арбуз не в сезон завял, выкопал — снова пусто
	for k in 3:
		g.day_n += 1
		g._garden_sync()
	_ok("не в сезон завял", g._bed_state(lot["beds"][keys[0]]) == "rot", lot["beds"][keys[0]])
	_ok("выкопал", _press(keys[0]) == "выкопать/hoe" and g._bed_state(lot["beds"][keys[0]]) == "empty")
	# тыква лежит дольше. Весна, лето и осень: зимой на холоде не портится ничего
	g.day_n = 17
	g.garden_day = 17
	g.pantry = [{"id": "qovoq", "day": g.day_n}, {"id": "turp", "day": g.day_n}]
	for k in 12:
		g.day_n += 1
		g._garden_sync()
	_ok("тыква лежит дольше", g.den.have(g, "qovoq") == 1 and g.den.have(g, "turp") == 0, g.pantry)
	# кухня: компот из любых фруктов, самса с тыквой
	g.pantry = [{"id": "qovoq", "day": g.day_n}, {"id": "olma", "day": g.day_n}, {"id": "uzum", "day": g.day_n}, {"id": "anor", "day": g.day_n}]
	g.larder = {"un": 1, "piyoz": 1}
	g.hero.inv = []
	for id in ["kompot", "qsamsa"]:
		_ok("хватает на " + id, g.den.can_cook(g, id))
		g.den.cook = {"rec": id, "cur": 0, "pos": 0.0, "dir": 1.0, "zone": 0.5, "fails": 0, "flash": 0.0}
		g.den.finish_cook(g, true)
		_ok("готово " + id, g.hero.inv.filter(func(q): return q.get("id", "") == id).size() == int(g.den.RECIPES[id]["count"]), g.hero.inv)
		_ok("картинка " + id, g.Pix.fine(id) != null and g.Pix.fine(id).get_width() > 20)
		_ok("жуёт " + id, g.Meals.HOW.has(id))
	_ok("запасы ушли", g.pantry.is_empty() and int(g.larder["un"]) == 0, [g.pantry, g.larder])
	g.Needs.water = 20.0
	g._eat("kompot", false)
	_ok("компот поит", g.Needs.water >= 80.0, g.Needs.water)
	var loud: float = g._quiet_k()
	g._eat("qsamsa", false)
	_ok("шаги тише", g.Dishes.has("qsamsa") and g._quiet_k() < loud * 0.75, [loud, g._quiet_k()])
	g.Dishes.restore(null)
