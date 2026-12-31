extends RefCounted
# Зима: --scn --district=city --only=winter_test
# Длина времён года и старые сохранения, холод на улице и дома, порча еды, ледник и сушильня, зимний торг.
const City := preload("res://tools/city_test.gd")
static var g


static func _ok(n: String, yes: bool, more = "") -> void:
	City._say(n, yes, more)


static func run(game) -> String:
	g = game
	City.g = g
	City.bad = []
	var clock: float = g.clock
	g.day_n = 1
	g.Seasons.shift = 0
	_year()
	City._fresh("registan")
	_cold()
	_food()
	_home()
	_trade()
	g.season_force = -1
	g.Frost.force = false
	g.Frost.restore(null)
	g.day_n = 1
	g.clock = clock
	g.city_on = false
	g._new_run()
	return "winter ok=%s bad=%s" % [City.bad.is_empty(), str(City.bad)]


static func _year() -> void:
	var S = g.Seasons
	var n := [0, 0, 0, 0]
	for d in range(1, 17):
		n[S.of_day(d)] += 1
	_ok("год", n == [2, 3, 2, 9] and S.of_day(7) == 2 and S.of_day(8) == 3 and S.of_day(16) == 3 and S.of_day(17) == 0 and S.left(8) == 9, n)
	# старые сохранения: каждый день остаётся в своём времени года
	var kept := true
	for d in range(1, 60):
		S.restore(null, d)
		kept = kept and S.of_day(d) == (d - 1) / 4 % 4
		for old in 20:
			var was := posmod(d - 1 + old, 20)
			S.restore(float(old), d)
			kept = kept and S.of_day(d) == (0 if was < 4 else (1 if was < 10 else (2 if was < 14 else 3)))
		for old in 18:      # год в восемнадцать дней
			var was := posmod(d - 1 + old, 18)
			S.restore([float(old), 18.0], d)
			kept = kept and S.of_day(d) == (0 if was < 3 else (1 if was < 7 else (2 if was < 10 else 3)))
	_ok("старое сохранение не прыгает", kept)
	S.restore([7.0, 16.0], 3)
	_ok("сдвиг помнится", S.shift == 7)
	S.shift = 0


static func _tick(sec: float) -> void:
	var F = g.Frost
	for k in int(sec * 10.0):
		F.tick(g, 0.1)


static func _cold() -> void:
	var F = g.Frost
	var h = g.hero
	h.max_hp = 6
	h.hp = 6
	g.god = false
	F.force = true
	g.worn = {"body": "", "head": ""}
	g.season_force = 1
	F.warm = 60.0
	_tick(3)
	_ok("летом тепло", F.warm > 80.0, F.warm)
	g.season_force = 3
	F.warm = 100.0
	var torches: Array = g.lvl.torches
	var lamps: Array = g.lamps
	var props: Array = g.props
	g.lvl.torches = []
	g.lamps = []
	g.props = []
	g.clock = 300.0
	F.look_t = 0.0
	_tick(60)
	var bare: float = 100.0 - F.warm
	_ok("на снегу мёрзнет", bare > 12.0 and bare < 40.0, bare)
	F.warm = 100.0
	g.worn["body"] = "postin"
	_tick(60)
	_ok("тулуп держит тепло", 100.0 - F.warm < bare * 0.35, 100.0 - F.warm)
	g.worn["body"] = ""
	F.warm = 30.0
	g.props = [{"name": "tandir", "pos": h.pos + Vector2(60, 0), "kind": "deco"}]
	F.look_t = 0.0
	_tick(6)
	_ok("тандыр греет", F.warm > 60.0, F.warm)
	g.props = []
	g.lvl.torches = [h.pos - Vector2(0, 70)]
	F.warm = 40.0
	F.look_t = 0.0
	_tick(60)
	_ok("факел греет наполовину", absf(F.warm - 60.0) < 1.0, F.warm)
	g.lvl.torches = []
	F.warm = 40.0
	g._eat("shurpa", false)
	_ok("шурпа греет", F.warm >= 84.0, F.warm)
	h.hp = 3
	h.hide = null
	F.warm = 0.0
	F.look_t = 0.0
	_ok("ноги вязнут", F.pace(g) < 0.8)
	F.bite_t = F.BITE
	_tick(F.BITE + 1.0)
	_ok("мороз берёт сердце", h.hp == 2, h.hp)
	_tick(F.BITE * 5.0)
	_ok("последнее не берёт", h.hp == 1 and not h.dead, h.hp)
	h.faint_t = 0.0
	F.restore({"warm": 33.0})
	_ok("тепло помнится", F.warm == 33.0)
	F.restore(null)
	g.props = props
	g.lamps = lamps
	g.lvl.torches = torches
	h.hp = 6


static func _food() -> void:
	var C = g.Cellar
	var h = g.hero
	g.season_force = 0
	C.restore(g, null)
	g.pantry = [{"id": "sut", "day": g.day_n}, {"id": "piyoz", "day": g.day_n}]
	h.inv = []
	for id in ["lagman", "non", "quruq"]:
		h.inv.append({"k": "food", "id": id, "bad": false})
	g.stock_inv = h.inv
	var gone := {}
	for d in 12:
		g.day_n += 1
		C.sync(g)
		for it in h.inv:
			if it["bad"] and not gone.has(it["id"]):
				gone[it["id"]] = d + 1
		if g.pantry.size() < 2 and not gone.has("sut"):
			gone["sut"] = d + 1
	_ok("у каждой еды свой срок", gone.get("lagman", 0) == 2 and gone.get("sut", 0) == 3 and gone.get("non", 0) == 6 and not gone.has("quruq"), gone)
	var spans := []
	for s in [1, 0, 3]:
		g.season_force = s
		var it := {"k": "food", "id": "plov", "bad": false}
		h.inv = [it]
		g.stock_inv = []
		var n := 0
		while not it["bad"] and n < 40:
			n += 1
			g.day_n += 1
			C.sync(g)
		spans.append(n)
	_ok("летом быстрее, зимой дольше", spans[0] < spans[1] and spans[1] < spans[2], spans)
	h.inv = []
	g.season_force = -1
	_ok("сумка помнит возраст", g.pause.Carry.load_item({}, {"age": 1.5}).get("age", 0.0) == 1.5)


static func _home() -> void:
	var C = g.Cellar
	var U = g.Yard.Burrow
	var F = g.Frost
	var old: Dictionary = U.lot
	U.fresh()
	U.furnish(g)
	g.season_force = 1
	U.lot["blocks"]["3,4"] = ["yaxchal", 4]
	U.lot["blocks"]["5,4"] = ["sunduk", 4]
	U.rebuild()
	C.ice = 10.0
	for k in ["3,4", "5,4"]:
		U.lot["boxes"][k] = {"0": {"k": "food", "id": "plov", "list": [{"k": "food", "id": "plov", "bad": false}, {"k": "food", "id": "plov", "bad": false, "age": 0.0}]}}
	for d in 3:
		g.day_n += 1
		C.sync(g)
	var cold: Array = U.lot["boxes"]["3,4"]["0"]["list"]
	var warm: Array = U.lot["boxes"]["5,4"]["0"]["list"]
	_ok("на льду целое, в сундуке испортилось", not cold[0]["bad"] and warm[0]["bad"], [cold, warm])
	_ok("лёд тает", C.ice < 6.0 and C.ice > 3.0, C.ice)
	var back: Dictionary = g.pause.Coffer.clean(U.lot["boxes"], U.lot["blocks"])
	_ok("ящик со льдом сохранён", back.has("3,4") and back["3,4"]["0"]["list"][0].get("age", 0.0) > 1.0, back.keys())
	g.hero.coins = 50
	var had: float = C.ice
	C.fill(g)
	_ok("лёд привезли", C.ice > had + 4.0 and g.hero.coins == 50 - C.FEE, [C.ice, g.hero.coins])
	g.season_force = 3
	g.pantry = [{"id": "orik", "day": g.day_n}, {"id": "fish", "day": g.day_n}, {"id": "piyoz", "day": g.day_n}]
	C.hung = []
	C.hang(g)
	_ok("повесил сушиться", C.hung.size() == 2 and g.pantry.size() == 1, C.hung)
	g.day_n += 1
	g.hero.inv = []
	C.take(g)
	_ok("снял сушёное", C.hung.is_empty() and g.hero.inv.map(func(it): return it["id"]) == ["quruq", "tuzbaliq"], g.hero.inv)
	# тепло комнат
	var was: float = F.room_of(g, "hall")
	var kitchen: float = F.room_of(g, "kitchen")
	_ok("на кухне теплее", kitchen >= 55.0 and was < 55.0, [was, kitchen])
	U.lot["blocks"]["2,-1"] = ["kigiz", 1]
	U.lot["blocks"]["3,-1"] = ["kigiz", 1]
	U.lot["blocks"]["7,4"] = ["sandal", 2]
	var felt: float = F.room_of(g, "hall")
	_ok("войлок и сандал греют", felt >= was + 50.0, [was, felt])
	U.lot["off"]["7,4"] = true
	_ok("погасший не греет", F.room_of(g, "hall") < felt - 30.0)
	for id in ["yaxchal", "sushila", "sandal", "kigiz"]:
		_ok("рецепт " + id, g.pause.Bench.Joiner.HOUSE.any(func(q): return q[0] == id) and g.Yard.B.tex(id) != null)
	U.lot = old
	U.rebuild()
	g.pantry = []
	g.hero.inv = []


static func _stalls() -> Dictionary:
	var out := {}
	for p in g.town.props_all if "props_all" in g.town else g.props:
		if p["name"] == "stall" and p.has("goods"):
			out[p.get("def", {}).get("name", "")] = p
	return out


# людей каждый раз разное число: считаем за шесть заходов
static func _folk() -> int:
	var sum := 0
	for n in 6:
		if n > 0:
			City._fresh("bazaar")
		sum += g.enemies.filter(func(e): return e.type == "citizen").size()
	return sum


static func _trade() -> void:
	var W = g.Winter
	g.season_force = 3
	g.clock = 300.0
	City._fresh("bazaar")
	var s := _stalls()
	var fruit: bool = s.values().any(func(p): return "melon" in p["goods"] or "grapes" in p["goods"])
	_ok("зимой нет дынь и винограда", s.size() > 5 and not fruit, s.keys())
	_ok("тулуп на прилавке", s.has("Ткач Шерзод") and "a_postin" in s["Ткач Шерзод"]["goods"])
	_ok("ножовщик закрыл лавку", s.has("Ножовщик из Чуста") and s["Ножовщик из Чуста"]["goods"].is_empty() and s["Ножовщик из Чуста"]["kind"] == "use")
	var few := _folk()
	g.season_force = 1
	City._fresh("bazaar")
	s = _stalls()
	var many := _folk()
	_ok("летом дыни есть", s.values().any(func(p): return "melon" in p["goods"]))
	_ok("зимой людей меньше", few < many, [few, many])
