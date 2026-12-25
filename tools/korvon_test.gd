extends RefCounted
# Караван на улицах: проходит весь круг, не лезет в стены, торгует, берёт урожай, вьюк можно срезать. --scn --district=city --only=korvon_test
const City := preload("res://tools/city_test.gd")
const DT := 1.0 / 60.0
static var g


static func _ok(n: String, yes: bool, more = "") -> void:
	City._say(n, yes, str(more))


static func _tick(n := 1, dt := DT) -> void:
	for i in n:
		g.time += dt
		g._update_play(dt)
		for k in ["roll", "throw", "interact"]:
			g.inp[k] = false


static func run(game) -> String:
	g = game
	City.g = g
	City.bad = []
	_all()
	return "korvon ok=%s bad=%s" % [City.bad.is_empty(), " | ".join(City.bad)]


static func _all() -> void:
	var K = g.Korvon
	g.city_on = true
	g.jail = null
	g.save_path = "user://korvon_test.json"
	K.restore(null)
	var t0 := Time.get_ticks_msec()
	K.build(g)
	var took := Time.get_ticks_msec() - t0
	var need: float = K.length() / K.PACE + K.REST * K.halts.size()
	print("КАРАВАН путь ", K.length(), " остановок ", K.halts, " секунд ", need, " расчёт мс ", took)
	_ok("все остановки", K.halts.size() == 4 and need < g.DAY_END - g.DAWN_END - 10.0, [K.halts, need])
	_ok("путь считается быстро", took < 1500, took)
	var stuck := []
	for i in range(0, int(K.length()), 24):
		var p: Vector2 = K.along(i)
		var t: Vector2i = g.town.tile_of(p)
		if not g.town.is_floor(t.x, t.y):
			stuck.append(p / 48.0)
	_ok("не идёт сквозь стены", stuck.is_empty(), stuck.slice(0, 5))
	# утро: вышел; голова и хвост движутся
	g.clock = g.DAWN_END + 40.0
	K.tick(g, DT)
	_ok("вышел", K.on() and K.S["men"].size() == 3 and K.S["camels"].size() == 4)
	var lead = K.S["men"][0]
	g.hero.pos = K.along(float(K.S["d"]) - 260.0) + Vector2(0, 90)
	g.hero.sneaking = false
	_tick(20)
	g.enemies = g.enemies.filter(func(e): return e.job.has("korvon"))
	var from: Vector2 = lead.pos
	_tick(60)
	_ok("идёт", lead.pos.distance_to(from) > 30.0, [from, lead.pos])
	_ok("верблюды рядом", K.S["camels"].all(func(p): return p in g.props), K.S["camels"].map(func(p): return p["pos"]))
	var gaps := []
	for i in 3:
		gaps.append(K.S["camels"][i]["pos"].distance_to(K.S["camels"][i + 1]["pos"]))
	_ok("друг за другом", gaps.all(func(x): return x > 40.0 and x < 90.0), gaps)
	# встал на дороге: ждёт
	g.hero.pos = K.along(float(K.S["d"]) + 60.0)
	_tick(10)
	from = lead.pos
	_tick(60)
	_ok("ждёт, пока стоишь на дороге", lead.pos.distance_to(from) < 14.0, [from, lead.pos])
	# торг
	var q: Dictionary = K.near(g)
	_ok("подсказка", "торговать" in String(q.get("label", "")), q.get("label", ""))
	q["obj"]["use"].call(g, null)
	_ok("разговор", g.Talk.on != null)
	g.hero.coins = 500
	g.hero.bag = []
	var id: String = K.ware(0)
	_ok("купил дешевле", K.buy(g, id) is Dictionary and g.hero.coins == 500 - K.cost(g, id) and K.cost(g, id) < int(g.GOODS[id]["price"]) and g.hero.bag.size() == 1)
	_ok("второго нет", K.buy(g, id) is String)
	g.pantry = [{"id": "olma", "day": g.day_n}, {"id": "tuxum", "day": g.day_n}, {"id": "tarvuz", "day": g.day_n}]
	var b: Array = K.bulk(g)
	var had: int = g.hero.coins
	K.haul(g)
	_ok("сдал урожай", b[0] == 3 and b[1] > 20 and g.hero.coins == had + b[1] and g.pantry.is_empty(), b)
	g.Talk.close()
	# вьюк: со спины крадучись никто не видит
	g.hero.pos = K.S["camels"][3]["pos"] + Vector2(0, 40)
	g.hero.sneaking = true
	for e in K.S["men"]:
		e.face = (e.pos - g.hero.pos).angle()
	q = K.near(g)
	_ok("подсказка вьюк", "Срезать вьюк" in String(q.get("label", "")), q.get("label", ""))
	_ok("со спины не видят", K.eyes(g).is_empty())
	g.hero.bag = []
	q["obj"]["use"].call(g, null)
	_ok("срезал", K.bare(g, 3) and g.hero.bag.size() == 1 and g.hero.bag[0]["id"] == K.ware(3), g.hero.bag)
	_tick(80)
	# на виду: крик
	g.hero.sneaking = false
	g.hero.pos = K.S["camels"][0]["pos"] + Vector2(0, 8)
	lead.face = (g.hero.pos - lead.pos).angle()
	_ok("на виду", not K.eyes(g).is_empty(), [lead.pos, g.hero.pos, lead.stun, lead.state, g._hero_hidden(), g._los(lead.pos, g.hero.pos), lead.dead])
	g.time = 0.0
	var seen := 0
	for i in 16:      # охрана то видит, то нет
		g.time += 0.5
		K.place(g)
		g.hero.sneaking = true
		g.hero.pos = K.S["camels"][2]["pos"] + Vector2(0, 8)
		seen += int(not K.eyes(g).is_empty())
	_ok("есть когда подкрасться", seen > 2 and seen < 14, seen)
	# сохранение: срезанное не отрастает до завтра
	var keep = JSON.parse_string(JSON.stringify(K.data()))
	K.clear(g)
	K.restore(keep)
	_ok("срезанное помнит", K.bare(g, 3) and not K.bare(g, 0) and int(K.sold.get(id, -1)) == g.day_n, keep)
	# сверяем с часами: к полудню далеко, к вечеру дома, ночью никого
	g.hero.pos = Vector2(-1000, -1000) + g.hero.pos
	g.clock = g.DAWN_END + 250.0
	K.tick(g, DT)
	_ok("к полудню далеко", K.on() and float(K.S["d"]) > K.length() * 0.3, K.S.get("d", 0))
	g.clock = g.DUSK_END + 20.0
	K.tick(g, DT)
	_ok("ночью спит", not K.on())
	g.clock = g.DAY_START
	K.restore(null)
