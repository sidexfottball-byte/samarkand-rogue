extends RefCounted
# Украденное не вырастает до утра: --scn --district=city --only=spent_test
const City := preload("res://tools/city_test.gd")
static var g


static func _ok(n: String, yes: bool, more = "") -> void:
	City._say(n, yes, more)


static func _find(test: Callable) -> Variant:
	for p in g.town.props_all:
		if test.call(p):
			return p
	return null


static func _at(p: Dictionary) -> Variant:
	return _find(func(q): return q["name"] == p["name"] and q["kind"] == p["kind"] and q["pos"].distance_to(p["pos"]) < 4.0)


static func run(game) -> String:
	g = game
	City.g = g
	City.bad = []
	var S = g.Spent
	S.restore(null)
	S.force = true
	City._fresh("registan")
	# ящик с маслом
	var oil: Variant = _find(func(p): return p["kind"] == "grocery" and p["good"] == "oil")
	_ok("масло есть", oil != null)
	g.hero.food_loot = []
	for i in 9:
		g._start_grocery_theft(oil)
		if g.hero.steal != null:
			g.hero.steal = null
			g._take_prop(oil)
	_ok("из ящика не больше трёх", g.hero.food_loot.size() == S.CRATE, g.hero.food_loot.size())
	# прилавок и вещь на улице
	var stall: Variant = _find(func(p): return p["kind"] == "trade" and p["name"] == "stall" and p["goods"].size() >= 2)
	var loot: Variant = _find(func(p): return p["kind"] in ["loot", "chest"] and not p["taken"] and p.has("cell"))
	_ok("есть что красть", stall != null and loot != null)
	var id: String = stall["goods"][0]
	var n: int = stall["goods"].size()
	stall["goods"].erase(id)
	loot["taken"] = true
	# сохранил, вышел, загрузил, снова в город
	var saved = JSON.parse_string(JSON.stringify(S.data(g)))
	S.restore(saved)
	g._new_run()
	var st2: Variant = _at(stall)
	var lo2: Variant = _at(loot)
	_ok("город другой", st2 != null and lo2 != null and not is_same(st2, stall))
	_ok("на прилавке не прибавилось", st2 != null and st2["goods"].size() == n - 1, st2["goods"] if st2 != null else "")
	_ok("вещь не вернулась", lo2 != null and lo2["taken"], loot["name"])
	_ok("ящик пуст и после загрузки", S.empty(g, "oil"))
	# третий выход подряд, без загрузки
	g._new_run()
	st2 = _at(stall)
	lo2 = _at(loot)
	_ok("и в третий раз", st2 != null and st2["goods"].size() == n - 1 and bool(lo2["taken"]))
	# утро
	g.day_n += 1
	g._new_run()
	lo2 = _at(loot)
	_ok("утром ящик полный", not S.empty(g, "oil"))
	_ok("утром всё привезли", S.gone.is_empty() and (lo2 == null or not lo2["taken"]), S.gone)
	S.force = false
	S.restore(null)
	g.city_on = false
	g._new_run()
	return "spent ok=%s bad=%s" % [City.bad.is_empty(), str(City.bad)]