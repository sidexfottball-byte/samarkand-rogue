extends RefCounted
# Важные люди: знакомство, три шага у каждого, подарки, цели, карта. --scn --district=city --only=kin_test
const City := preload("res://tools/city_test.gd")
const TS := 48.0
static var g
static var K


static func _ok(n: String, yes: bool, more = "") -> void:
	City._say(n, yes, more)


static func run(game) -> String:
	g = game
	City.g = g
	City.bad = []
	K = g.Goals.Kin
	City._fresh("craft")
	g.Yard.restore(null)
	g.Way.restore(null)
	g.runes.restore({})
	g.smithy.restore(null)
	g.Vaults.restore(null)
	g.Goals.restore(null)
	g.Talents.restore(null)
	K.restore(null)
	_people()
	_smith()
	_rest()
	_gifts()
	_saved()
	K.restore(null)
	g.Goals.restore(null)
	g.Yard.restore(null)
	g.smithy.restore(null)
	g.runes.restore({})
	g.city_on = false
	g._new_run()
	return "kin ok=%s bad=%s" % [City.bad.is_empty(), str(City.bad)]


static func _find(id: String):
	for e in g.town.people_all:
		if K.who(e) == id and not e.gone:
			return e
	return null


static func _people() -> void:
	for id in K.LIST:
		City._fresh(K.LIST[id]["cell"])
		var e = _find(id)
		_ok("стоит " + id, e != null)
		if e == null:
			continue
		var t: Vector2i = g.lvl.tile_of(e.pos)
		_ok("на полу " + id, g.lvl.is_floor(t.x, t.y) and g._prop_pen(e.pos, 8.0) <= 0.0, e.pos / TS)
		var way: Array = g.town.route(g.hero.pos, e.pos) if g.town.has_method("route") else [1]
		_ok("дорога " + id, not way.is_empty())
		_ok("место " + id, K.home(g, id) == e.pos and e.nm == K.LIST[id]["name"], e.nm)
	_ok("цель знакомство", g.Goals.now(g)["id"] == "kin:lola" and K.line(g, "temirchi").begins_with("Познакомься"), g.Goals.now(g))
	_ok("на карте", K.sights(g).size() == 5)


static func _say(e, want: String) -> Array:
	g.hero.pos = e.pos + Vector2(0, 40)
	g.Talk.close()
	var near: Dictionary = g.Guide.near(g)
	for M in [g.Masters, K, g.Dwellers]:
		if near.is_empty():
			near = M.near(g)
	if near.is_empty():
		_ok("разговор " + want, false, e.nm)
		return []
	near["obj"]["use"].call(g, near["obj"])
	var opts: Array = g.Talk.on["opts"]
	for i in opts.size():
		if String(opts[i]["t"]).begins_with(want):
			g.Talk.choose(g, i)
			return [g.Talk.on["line"] if g.Talk.on != null else ""]
	_ok("ответ " + want, false, opts.map(func(o): return o["t"]))
	return []


static func _smith() -> void:
	City._fresh("craft")
	var e = _find("temirchi")
	_say(e, "Чем помочь")
	_ok("познакомился", K.of("temirchi")["met"] and g.Goals.now(g)["text"] == "Принеси кузнецу железо 0/3", g.Goals.now(g))
	g.smithy.iron = 2
	g.smithy.bag = 2
	_ok("железо собрано", K.ready(g, "temirchi"))
	var c: int = g.hero.coins
	_say(e, "Отдать: железо")
	_ok("железо сдал", g.hero.coins == c + 30 and g.smithy.iron + g.smithy.bag == 1 and K.of("temirchi")["step"] == 1, [g.hero.coins - c, g.smithy.iron, g.smithy.bag])
	_ok("закалка впереди", not K.ready(g, "temirchi"))
	g.smithy.temper["sling"] = 1
	_say(e, "Готово")
	_ok("руна впереди", K.of("temirchi")["step"] == 2 and not K.ready(g, "temirchi"))
	g.runes.arms["sling"] = ["ot"]
	_say(e, "Готово")
	_ok("кузнец друг", K.perk("temirchi") and K.opts(g, "temirchi", func(): return []).is_empty())
	var sub: String = g.Masters.smith(g)["opts"].map(func(o): return o.get("sub", ""))[0]
	_ok("закалка дешевле", sub == "90 монет, железо 1/1", sub)
	g.Talk.close()


static func _rest() -> void:
	# строитель: земля, постройка, торговля
	City._fresh("bazaar")
	var e = _find("usta")
	var door: Vector2 = K.spot(g, "usta")
	_say(e, "Чем помочь")
	door = K.spot(g, "usta")
	_ok("к земле", g.houses.doors.any(func(d): return d["at"] == door and d["kind"] == "mine"), door)
	var d: Dictionary = g.houses.doors.filter(func(q): return q["at"] == door)[0]
	g.Yard.lots = [g.Yard.ready(g.Yard.make(d["id"], d["cell"], g.net.yard.me()))]
	_say(e, "Готово")
	_ok("строить", K.of("usta")["step"] == 1 and not K.ready(g, "usta"), K.of("usta"))
	g.Yard.lots[0]["adds"] = ["garden"]
	_say(e, "Готово")
	K.count(g, "sold", 7)
	_ok("семь мало", not K.ready(g, "usta"))
	K.count(g, "sold", 1)
	_say(e, "Готово")
	_ok("вдвое быстрее", K.perk("usta") and g.Yard.Estate.mins(g, "hall") == 4 and g.Yard.Estate.mins(g, "store") == 2)
	# воровка
	City._fresh("home")
	e = _find("lola")
	K.count(g, "pocket")
	_ok("без знакомства не в счёт", K.of("lola")["n"] == 0)
	_say(e, "Чем помочь")
	var loud: float = g._quiet_k()
	for k in 3:
		K.count(g, "pocket")
	_say(e, "Готово")
	K.count(g, "lock", 2)
	_say(e, "Готово")
	_ok("канат есть", K.spot(g, "lola") != g.hero.pos)
	K.count(g, "rope")
	_say(e, "Готово")
	_ok("тише", g._quiet_k() < loud * 0.85)
	# садовник
	City._fresh("village")
	e = _find("umid")
	_say(e, "Чем помочь")
	g.Yard.res["wood"] = 7
	_say(e, "Отдать: дерево")
	_ok("дерево сдал", int(g.Yard.res["wood"]) == 1 and K.of("umid")["step"] == 1, g.Yard.res)
	for k in 3:
		g._bed_act({"crop": "piyoz", "grow": 9, "dry": 0, "watered": 0, "rot": false})
	_say(e, "Готово")
	K.count(g, "cook", 2)
	_say(e, "Готово")
	var n: int = g.pantry.size()
	g._bed_act({"crop": "piyoz", "grow": 9, "dry": 0, "watered": 0, "rot": false})
	_ok("два с грядки", K.perk("umid") and g.pantry.size() == n + 2, g.pantry.size() - n)
	# звездочёт стоит и ночью
	City._fresh("observatory")
	e = _find("ali")
	var clock: float = g.clock
	while g.Dwellers.when(g) != "":
		g.clock = fposmod(g.clock + 5.0, g.CYCLE)
	_ok("ночью на месте", e != null and not e.gone and g.Dwellers.when(g, "ali") == "work" and g.Dwellers.when(g, "ismat") == "", [g.Dwellers.when(g, "ali"), g.Dwellers.when(g, "ismat"), g._clock_hours()])
	g.clock = clock
	_say(e, "Чем помочь")
	g.Talents.deepest = 2
	_say(e, "Готово")
	g.Vaults.got["bazaar"] = true
	_say(e, "Готово")
	g.Goals.dev = true
	_say(e, "Готово")
	_ok("все пятеро", K.LIST.keys().all(func(id): return K.perk(id)))
	_ok("дальше большие дела", g.Goals.now(g)["id"].begins_with("vault:") or g.Goals.now(g)["id"].begins_with("boss:") or g.Goals.now(g)["id"] in ["deep", "rune", "farm:dig"], g.Goals.now(g))


static func _gifts() -> void:
	g.hero.max_hp = 6
	g.hero.hp = 2
	g.deep.enter(g)
	g.deep.down(g)
	_ok("амулет", g.hero.hp == 4, g.hero.hp)
	g.deep.leave(g)


static func _saved() -> void:
	K.restore(JSON.parse_string(JSON.stringify(K.data())))
	_ok("запомнил", K.LIST.keys().all(func(id): return K.perk(id)))
	K.restore({"temirchi": {"met": 1, "step": 99, "n": "x"}, "чужой": {}, "ali": 5})
	_ok("мусор", K.of("temirchi")["step"] == 3 and K.st.size() == 1, K.st)
	K.restore(null)
	g.foreign = true
	K.count(g, "pocket")
	_ok("в гостях молчат", K.opts(g, "ali", func(): return []).is_empty() and K.sights(g).is_empty())
	g.foreign = false
