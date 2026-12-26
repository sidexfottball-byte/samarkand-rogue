extends RefCounted
# Рельсы, вагонетка, лебёдка и большой казан: --scn --district=city --only=rails_test
# Ход туда и обратно, повороты и стрелка, погрузка и разгрузка без потерь, сохранение, снятие, езда, друг; плов и шурпа на восемь порций.
const City := preload("res://tools/city_test.gd")
static var g
static var U
static var G


static func _ok(n: String, yes: bool, more = "") -> void:
	City._say(n, yes, more)


static func _put(id: String, x: int, y: int, more := {}) -> String:
	var k := "%d,%d" % [x, y]
	U.lot["blocks"][k] = [id, int(g.Yard.B.LIST[id]["hp"])]
	if not more.is_empty():
		G.of(k).merge(more, true)
	G.dirty = true
	return k


static func _clear() -> void:
	for id in ["machine", "plant", "boiler"]:
		for k in U.lot["blocks"].keys():
			if U.Grow.rect(id).has_point(U.cell(k)):
				U.lot["blocks"].erase(k)
	G.fresh()
	G.stamp = g.day_n * g.CYCLE + g.clock
	for r in g.Yard.res: g.Yard.res[r] = 0
	g.Yard.bag = {}
	g.smithy.iron = 0
	U.lot["boxes"] = {}
	g.smithy.bag = 0


static func _run(sec: float, step := 0.1) -> void:
	for i in int(sec / step):
		g.clock += step
		G.tick(g, step)


static func _have(r: String) -> int:
	return g.Yard.have(g, r)


static func run(game) -> String:
	g = game
	City.g = g
	City.bad = []
	var clock: float = g.clock
	City._fresh("home")
	U = g.Yard.Burrow
	G = U.Gears
	var old: Dictionary = U.lot
	U.fresh()
	U.furnish(g)
	for id in ["machine", "plant", "boiler"]:
		g.bank = 9000
		U.Rooms.open(g, id)
	g.mode = "lair"
	g.clock = 100.0
	g.air.forced = 0
	g.season_force = 1
	_push()
	_curve()
	_shuttle()
	_mix()
	_block()
	_save()
	_take()
	_ride()
	_friend()
	_away()
	_pot()
	_potkeep()
	g.air.forced = -1
	g.season_force = -1
	g.mode = "play"
	U.fresh()
	U.lot = old
	U.rebuild()
	g.clock = clock
	g.city_on = false
	g._new_run()
	return "rails ok=%s bad=%s" % [City.bad.is_empty(), str(City.bad)]


static func _rails(x0: int, x1: int, y: int) -> void:
	for x in range(x0, x1 + 1):
		_put("rail", x, y)
	G.rebuild()


static func _cart(x: int, y: int, d := 0) -> Dictionary:
	R().carts.append(R().make("%d,%d" % [x, y], d))
	return R().carts[-1]


static func R():
	return G.Rails


static func _force(x: int, y: int, more := {}) -> void:      # даровая сила: колесо
	_put("waterwheel", x, y, more)


static func _far() -> void:
	g.den.pos = U.foot(Vector2i(24, 6))


static func _sum(id: String) -> int:
	var n := 0
	for w in R().carts:
		for p in w["cargo"]:
			n += p["list"].size() if p["id"] == id else 0
	for k in G.st:
		for p in G.Depot.loads(G.st[k]):
			n += p["list"].size() if p["id"] == id else 0
	for b in U.lot.get("boxes", {}).values():
		for p in b.values():
			n += p["list"].size() if p["id"] == id else 0
	return n + (int(g.Yard.res[id.substr(4)]) if id.begins_with("mat:") else 0)


static func _push() -> void:
	var long: Array = G.HINT.filter(func(h): return ThemeDB.fallback_font.get_string_size(h, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x > 836.0)
	_ok("советы влезают в плашку", long.is_empty(), str(long))
	_clear()
	_far()
	_rails(23, 32, 3)
	var w := _cart(23, 3)
	g.den.pos = U.foot(Vector2i(23, 3)) + Vector2(-20, 0)
	_ok("толкнули", R().shove(g, w) and w["go"])
	_far()
	_run(4.0)
	_ok("катится восемь клеток", w["c"] == "31,3" and not w["go"], w["c"])
	g.den.pos = U.foot(Vector2i(30, 3))
	R().shove(g, w)
	_far()
	_run(3.0)
	_ok("в тупике встала", w["c"] == "32,3" and not w["go"], w["c"])


static func _curve() -> void:
	_clear()
	_far()
	for q in [[25, 2], [26, 2], [27, 2], [27, 3], [27, 4], [26, 4], [25, 4], [25, 3]]:
		_put("rail", q[0], q[1])
	G.rebuild()
	var w := _cart(25, 2)
	R().start(w, 0, 8.0)
	var was: Vector2 = R().pos(w)
	var jump := 0.0
	for i in 60:
		_run(0.05, 0.05)
		jump = maxf(jump, was.distance_to(R().pos(w)))
		was = R().pos(w)
	_ok("по кругу вернулась", w["c"] == "25,2" and not w["go"], w["c"])
	_ok("в поворотах не прыгает", jump < 16.0, str(jump))
	_put("rail", 28, 2)
	G.rebuild()
	R().start(w, 0, 2.0)
	_run(3.0)
	_ok("стрелка прямо", w["c"] == "27,2", w["c"])
	R().halt(w)
	w["c"] = "26,2"
	G.of("27,2")["way"] = 1
	R().start(w, 0, 2.0)
	_run(3.0)
	_ok("стрелка вниз", w["c"] == "27,3", w["c"])


# два сундука, пять клеток пути: загрузчик кладёт, выгрузчик забирает
static func _line() -> void:
	_clear()
	_far()
	_rails(24, 30, 3)
	_put("stop", 24, 3)
	_put("stop", 30, 3)
	_force(27, 0)
	for y in [1]:
		_put("shaft", 27, y)
	for x in range(24, 31):
		if x != 27:
			_put("shaft", x, 1)
	_put("loader", 24, 2)
	_put("unloader", 30, 2)
	_put("winch", 27, 2)
	_put("sunduk", 23, 2)
	_put("sunduk", 31, 2)
	G.rebuild()
	U.lot["boxes"]["23,2"] = {"0": {"k": "pouch", "id": "mat:ore", "list": range(100).map(func(_i): return {})}, "1": {"k": "food", "id": "plov", "list": range(5).map(func(_i): return {"k": "food", "id": "plov", "bad": false, "age": 0.5})}}
	_cart(24, 3)


static func _shuttle() -> void:
	U.lot["boxes"] = {}
	_line()
	var least := 999
	for i in 60:
		_run(3.0)
		least = mini(least, _sum("mat:ore"))
		if _sum("mat:ore") != 100:
			break
	_ok("руда не теряется в пути", least == 100 and _sum("mat:ore") == 100, "%d" % _sum("mat:ore"))
	_run(200.0, 0.2)
	var there := 0
	for p in U.lot["boxes"].get("31,2", {}).values():
		there += p["list"].size()
	_ok("всё переехало", there == 105 and not U.lot["boxes"].has("23,2"), "%d из 105, %s" % [there, U.lot["boxes"].get("23,2", {})])
	_ok("плов не помолодел", U.lot["boxes"]["31,2"].values().any(func(p): return p["id"] == "plov" and p["list"].all(func(it): return absf(float(it.get("age", 0.0)) - 0.5) < 0.01)))


# бур грузит сам, на другом конце ларь
static func _mix() -> void:
	_clear()
	_far()
	U.lot["boxes"] = {}
	_rails(25, 31, 5)
	_put("stop", 25, 5)
	_put("stop", 31, 5)
	_put("belt", 24, 5, {"dir": 0, "ride": [[G.Depot.raw("grit", 3), 0.2], [G.Depot.raw("coal", 5), 0.0]]})
	_put("shaft", 24, 4)
	_force(24, 0)
	for y in [1, 2, 3]:
		_put("shaft", 24, y)
	for x in [25, 26]:
		_put("shaft", x, 4)
	_put("winch", 27, 4)
	_put("bunker", 32, 5)
	G.rebuild()
	_cart(25, 5)
	_run(40.0)
	_ok("с ленты в вагонетку и в ларь", _have("grit") == 3 and _have("coal") == 5, "%d %d" % [_have("grit"), _have("coal")])


static func _block() -> void:
	_clear()
	_rails(24, 31, 3)
	_put("winch", 28, 2)
	_put("shaft", 28, 1)
	_force(28, 0)
	G.rebuild()
	var w := _cart(24, 3)
	g.den.pos = U.foot(Vector2i(29, 3)) + Vector2(0, -14)
	_run(8.0)
	var gap: float = R().pos(w).distance_to(g.den.pos)
	_ok("перед вором тормозит", w["go"] and gap > 30.0 and gap < 90.0 and w["held"] > 1.0, str(gap))
	_far()
	_run(4.0)
	_ok("сошёл с рельсов, поехала", w["held"] == 0.0)
	var b := _cart(31, 3, 2)
	var close := 999.0
	for i in 300:
		_run(0.1)
		close = minf(close, R().pos(w).distance_to(R().pos(b)))
	_ok("две вагонетки не въезжают друг в друга", close > 34.0, str(close))


static func _save() -> void:
	U.lot["boxes"] = {}
	_line()
	_run(14.0)
	var w: Dictionary = R().carts[0]
	for i in 200:
		if w["go"] and not w["cargo"].is_empty() and w["u"] > 0.3:
			break
		_run(0.1)
	var was := [w["c"], w["d"], snappedf(w["u"], 0.001), w["cargo"].size(), _sum("mat:ore")]
	var raw = JSON.parse_string(JSON.stringify(G.data()))
	G.restore(raw)
	G.rebuild()
	var n: Dictionary = R().carts[0]
	_ok("сохраняется на ходу", was == [n["c"], n["d"], snappedf(n["u"], 0.001), n["cargo"].size(), _sum("mat:ore")] and n["go"] and R().carts.size() == 1, str(was))
	G.restore({"st": {}, "carts": [{"c": "мусор"}, 5, {"c": "27,3", "cargo": [{"k": "нет"}], "u": "x"}]})
	_ok("битое сохранение не роняет", R().carts.size() == 1 and R().carts[0]["cargo"].is_empty())
	G.restore({"stamp": 5.0, "st": {}})
	_ok("старое сохранение", R().carts.is_empty())


static func _take() -> void:
	_clear()
	_far()
	_rails(24, 28, 3)
	g.Yard.crates["cart"] = 1
	_ok("вагонетка встаёт на рельс", U.fits(g, ["cart", Vector2i(25, 3), false]) and not U.fits(g, ["cart", Vector2i(25, 4), false]))
	var had: int = g.Yard.stock(g, "cart")
	_ok("поставил", g.Yard.put(g, U.lot, Vector2i(25, 3), "cart") and g.Yard.stock(g, "cart") == had - 1 and R().carts.size() == 1)
	_ok("вторая на то же место не встаёт", not g.Yard.put(g, U.lot, Vector2i(25, 3), "cart"))
	R().carts[0]["cargo"] = [G.Depot.raw("ore", 7)]
	_ok("рельс на месте, вагонетка в сумке", g.Yard.take(g, U.lot, Vector2i(25, 3)) and U.lot["blocks"].has("25,3") and g.Yard.stock(g, "cart") == had and _have("ore") == 7)
	g.Yard.put(g, U.lot, Vector2i(26, 3), "cart")
	R().carts[0]["cargo"] = [G.Depot.raw("ore", 2)]
	U.lot["blocks"].erase("26,3")
	U.rebuild()
	_run(0.3)
	_ok("рельс пропал, ничего не пропало", R().carts.is_empty() and g.Yard.stock(g, "cart") == had and _have("ore") == 9)


static func _ride() -> void:
	_clear()
	_rails(24, 31, 3)
	var w := _cart(24, 3)
	g.den.pos = U.foot(Vector2i(24, 4))
	var list: Array = g.den.objects(g)
	var o: Dictionary = list.filter(func(q): return q["kind"] == "cart")[0]
	o["alt_act"].call()
	_ok("сел", g.Cosy.on() and R().rider != null)
	g.inp["move"] = Vector2.RIGHT
	R().ride_tick(g, 0.1)
	g.inp["move"] = Vector2.ZERO
	for i in 30:
		_run(0.1)
		R().ride_tick(g, 0.1)
	_ok("едет вместе с ней", w["c"] == "31,3" and g.den.pos.distance_to(R().pos(w)) < 2.0, w["c"])
	g.inp["interact"] = true
	R().ride_tick(g, 0.1)
	g.inp["interact"] = false
	_ok("сошёл рядом", not g.Cosy.on() and R().rider == null and U.clear_at(g.den.pos) and not R().solid(w).has_point(g.den.pos))
	R().ride(g, w)
	G.restore(JSON.parse_string(JSON.stringify(G.data().merged({"live": true}))))
	_ok("после письма всё ещё едет", R().rider != null and R().rider in R().carts)
	R().ride_tick(g, 0.1)
	R().off(g)


static func _friend() -> void:
	U.lot["boxes"] = {}
	_line()
	_run(14.0)
	var w: Dictionary = R().carts[0]
	for i in 100:
		if w["go"]:
			break
		_run(0.1)
	var raw := JSON.stringify(R().brief())
	var said: String = R().mark()
	_run(0.5)
	_ok("в пути другу пишут редко", R().mark() == said)
	var host: Array = [w["c"], w["u"]]
	var keep = JSON.parse_string(JSON.stringify(G.data()))
	R().carts = []
	_ok("письмо принято", R().apply(g, JSON.parse_string(raw)) and not R().apply(g, "мусор") and R().carts.size() == 1)
	G.rebuild()
	g.foreign = true
	for i in 5:
		G.tick(g, 0.1)
	g.foreign = false
	var n: Dictionary = R().carts[0]
	_ok("друг видит её там же", n["c"] == host[0] and absf(n["u"] - host[1]) < 0.35, "%s %s" % [[n["c"], n["u"]], host])
	_ok("битое письмо не роняет", R().apply(g, [5, {}, {"c": 7}, {"c": "1,1", "cargo": [3], "id": "x", "g": 4}]))
	G.restore(keep)


static func _away() -> void:
	U.lot["boxes"] = {}
	_line()
	g.mode = "play"
	g.clock += 400.0
	G.tick(g, 0.0)
	g.mode = "lair"
	_ok("пока вора нет, всё перевезли", _sum("mat:ore") == 100 and not U.lot["boxes"].has("23,2"), "%d" % _sum("mat:ore"))
	G.out = false


static func _kitchen(n: int) -> void:
	g.larder = {}
	g.pantry = []
	for id in ["ris", "oil", "gosht", "sabzi", "piyoz"]:
		g.larder[id] = n


static func _pot() -> void:
	_clear()
	_far()
	U.lot["boxes"] = {}
	_kitchen(7)
	g.Yard.res["wood"] = 3
	_force(26, 0)
	_put("shaft", 26, 1)
	_put("mixer", 26, 2)
	var k := _put("cauldron", 26, 3)
	_put("shaft", 27, 1)
	_put("shaft", 28, 1)
	G.rebuild()
	_run(5.0)
	_ok("не велели, не варит", g.larder["ris"] == 7 and _have("wood") == 3)
	var o: Dictionary = G.object(g, k, "cauldron", Vector2.ZERO)
	o["act"].call()
	_run(2.0)
	_ok("тройная закладка и полено", g.larder["ris"] == 4 and g.larder["piyoz"] == 4 and _have("wood") == 2, str(g.larder))
	_run(90.0)
	var q: Dictionary = G.of(k)
	_ok("восемь порций плова", q.has("done") and q["done"]["id"] == "plov" and q["done"]["list"].size() == 8)
	_run(30.0)
	_ok("не забрали, новое не варит", g.larder["ris"] == 4 and q["done"]["list"].size() == 8)
	var had: int = g.hero.inv.size()
	o = G.object(g, k, "cauldron", Vector2.ZERO)
	o["act"].call()
	_ok("в сумку", not q.has("done") and g.hero.inv.size() == had + 8, "%d" % (g.hero.inv.size() - had))
	g.hero.inv.resize(had)
	q["mode"] = 2
	_put("unloader", 27, 3)
	_put("shaft", 28, 2)
	_put("shaft", 28, 3)
	_put("yaxchal", 27, 4)
	G.rebuild()
	_run(95.0)
	var box: Dictionary = U.lot["boxes"].get("27,4", {})
	_ok("шурпа сама ушла в яхчал", box.values().any(func(p): return p["id"] == "shurpa" and p["list"].size() == 8), str(box))
	_run(100.0)
	_ok("продукты кончились, ждёт", not q.has("batch") and "не хватает" in G.object(g, k, "cauldron", Vector2.ZERO)["info"], G.object(g, k, "cauldron", Vector2.ZERO)["info"])


static func _potkeep() -> void:
	var k := "26,3"
	_kitchen(3)
	G.of(k)["mode"] = 1
	U.lot["blocks"].erase("27,3")
	_run(20.0)
	var t: float = G.of(k)["t"]
	G.restore(JSON.parse_string(JSON.stringify(G.data())))
	G.rebuild()
	_ok("варка сохраняется", G.of(k).get("batch", "") == "plov" and absf(G.of(k)["t"] - t) < 0.1)
	G.empty(g, k)
	_ok("разобрали: продукты вернулись", g.larder["ris"] == 3 and g.larder["gosht"] == 3)
	_kitchen(3)
	G.of(k)["mode"] = 1
	g.Yard.res["wood"] = 2
	_run(95.0)
	G.restore(JSON.parse_string(JSON.stringify(G.data())))
	_ok("готовое сохраняется", G.of(k).has("done") and G.of(k)["done"]["list"].size() == 8)
	U.lot["boxes"] = {}
	G.empty(g, k)
	var n := 0
	for p in U.lot["boxes"].get(g.Pouch.TRUNK, {}).values():
		n += p["list"].size()
	_ok("разобрали с готовым: плов в сундучке", n == 8, str(n))
