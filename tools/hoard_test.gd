extends RefCounted
# Вещи только из крафта и кражи: купить в стройке нельзя, ставятся из сундука через B и из сумки правой кнопкой.
# Проверка: godot --headless --fixed-fps 60 --path . -- --scn --district=city --only=hoard_test

static var g
static var bad := []
static var H
static var U
static var Y


static func _ok(what: String, yes, more = "") -> void:
	if not yes:
		bad.append("%s %s" % [what, str(more)])


static func _clear() -> void:
	for k in ["interact", "attack", "left_click", "throw", "steal2", "cover", "build", "build_hold", "switch", "bite", "map"]:
		g.inp[k] = false
	g.inp["num"] = 0
	g.inp["wheel"] = 0
	g.inp["move"] = Vector2.ZERO


static func _step(n := 1) -> void:
	for i in n:
		g.den.update(g, 0.05)
	_clear()


static func _press(key: String, c = null) -> void:
	if c != null:
		U.aim = U.box(c).get_center()
	g.inp[key] = true
	if key == "left_click":
		g.inp["attack"] = true
	_step()
	_step(5)


static func _entry(id: String) -> Dictionary:
	for e in g.pause.entries(g):
		if e.get("id", "") == "thing:" + id:
			return e
	return {}


static func run(game) -> String:
	g = game
	H = g.Pouch.Hoard
	Y = g.Yard
	U = Y.Burrow
	g.city_on = true
	g.furn_stock = {}
	g.hot_stock = {}
	Y.restore(null)
	g.jail = null
	g._enter_lair()
	g.scene = null
	g.inspect = null
	g.den.crawl = 0.0
	_clear()
	g.bank = 5000
	for r in Y.res: Y.res[r] = 300
	g.smithy.iron = 200
	var lot: Dictionary = U.lot
	lot["tea_set"] = true      # подарок для чая (tableware.gd) здесь не проверяется
	g.den.pos = U.foot(Vector2i(6, 5))
	# богатый, но пустой: ни одной вещи не поставить
	for id in H.kinds():
		_ok("не купить " + id, not Y.put(g, lot, Vector2i(1, 5), id) and not lot["blocks"].has("1,5"))
	_ok("деньги целы", g.bank == 5000)
	_ok("стены и полы строят как раньше", Y.put(g, lot, Vector2i(8, 6), "clay_wall") and Y.res["clay"] == 298 and Y.put(g, lot, Vector2i(1, 6), "tiles"))
	Y.take(g, lot, Vector2i(8, 6))
	# верстак: вещь легла в сумку, стройка открылась на ней
	var J = g.pause.Bench.Joiner
	var stool: Dictionary = J.recipes(g).filter(func(r): return r["key"] == "b:stool")[0]
	J.make(g, stool)
	J.make(g, stool)
	_ok("скрафтил: в сумке", _entry("stool").get("n", 0) == 2, g.pause.entries(g).size())
	_press("build")
	_ok("B: раздел с вещью", Y.building and Y.chosen() == "stool", Y.chosen())
	_ok("чужих вещей не видно", not "divan" in Y.shelf(), Y.shelf())
	_press("left_click", Vector2i(1, 5))
	_ok("поставил через B", lot["blocks"].get("1,5", [""])[0] == "stool" and Y.stock(g, "stool") == 1, lot["blocks"].get("1,5"))
	_press("build")
	_ok("закрыл", not Y.building)
	# из сумки правой кнопкой
	g.pause.open = "inv"
	_ok("правая кнопка в сумке", g.pause.Carry.quick(g.pause, g, _entry("stool")) and g.pause.open == "" and U.Furnish.fresh == "stool")
	_step(6)
	_press("throw", Vector2i(1, 5))
	_ok("на занятое не встанет", Y.stock(g, "stool") == 1 and Y.building)
	_press("throw", Vector2i(2, 6))
	_ok("правой кнопкой поставил", lot["blocks"].get("2,6", [""])[0] == "stool" and Y.stock(g, "stool") == 0 and not Y.building and U.Furnish.fresh == "", [lot["blocks"].get("2,6"), Y.building])
	# передумал: вещь осталась в сумке
	H.add(g, "divan")
	g.pause.Carry.quick(g.pause, g, _entry("divan"))
	_step(6)
	_press("switch")
	_ok("убрал назад", not Y.building and Y.stock(g, "divan") == 1)
	# в сундук и обратно; B берёт прямо из сундука
	H.add(g, "chest_iron")
	Y.put(g, lot, Vector2i(0, 5), "chest_iron")
	var C = g.pause.Coffer
	C.open(g, lot, "0,5")
	var p: Dictionary = C._from_bag(g, _entry("divan"), 1)
	_ok("лёг в сундук", C._toss(g, p) and H.loose(g, "divan") == 0 and H.boxed(g, "divan") == 1, lot["boxes"])
	C.shut(g)
	g.pause.open = ""
	_press("build")
	_ok("B видит сундук", Y.owned.get("divan", 0) == 1, Y.owned)
	Y.show("divan")
	_press("left_click", Vector2i(3, 6))
	_ok("из сундука на место", lot["blocks"].get("3,6", [""])[0] == "divan" and H.all(g, "divan") == 0 and not lot["boxes"].has("0,5") or lot["boxes"].get("0,5", {}).is_empty(), lot["boxes"])
	_press("build")
	_ok("снял: снова в сумке", Y.take(g, lot, Vector2i(3, 6)) and H.loose(g, "divan") == 1)
	# краденое
	g.furn_stock["kazan"] = 1
	g.hot_stock["kazan"] = 1
	_ok("спросят", g._inspect_questions().any(func(q): return q["kind"] == "furn"))
	C.open(g, lot, "0,5")
	p = C._from_bag(g, _entry("kazan"), 1)
	C._toss(g, p)
	C.shut(g)
	g.pause.open = ""
	_ok("в сундуке не найдут", g.hot_stock["kazan"] == 0 and not g._inspect_questions().any(func(q): return q["kind"] == "furn"))
	var kept: Dictionary = JSON.parse_string(JSON.stringify(Y.data()))
	Y.restore(kept)
	lot = U.lot
	C.open(g, lot, "0,5")
	C._to_bag(g, C._lift(g, 0, 1))
	C.shut(g)
	g.pause.open = ""
	_ok("сохранилось и осталось краденым", H.hot(g, "kazan") == 1 and H.loose(g, "divan") == 1, [Y.crates, lot["boxes"]])
	H.seize(g, "kazan")
	_ok("забрали", H.all(g, "kazan") == 0)
	# в городе мебель тоже в сумке: её несут продавать в свою лавку
	g.mode = "play"
	_ok("в городе видно", not _entry("divan").is_empty())
	g.mode = "lair"
	# старая игра, где верстак разобрали
	for k in lot["blocks"].keys():
		if lot["blocks"][k][0] == "workbench":
			lot["blocks"].erase(k)
	U.furnish(g)
	_ok("верстак вернулся", Y.stock(g, "workbench") == 1)
	U.furnish(g)
	_ok("и только один", Y.stock(g, "workbench") == 1)
	g.furn_stock = {}
	Y.restore(null)
	return "hoard ok=%s bad=%s" % [bad.is_empty(), bad]
