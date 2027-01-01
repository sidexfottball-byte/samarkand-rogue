extends RefCounted
# Разворот вещей (turns.gd). R жмётся настоящим входом стройки: --scn --district=city --only=turns_test
const Turns := preload("res://turns.gd")
const Art := preload("res://turns_art.gd")
const Props := preload("res://props.gd")


static func run(g) -> String:
	var bad := []
	var ok := func(what: String, good: bool, more = "") -> void:
		if not good:
			bad.append("%s %s" % [what, str(more)])
	var Y = g.Yard
	var U = Y.Burrow
	var H = U.Furnish
	var den = g.den
	g.save_path = "user://turns_test.json"
	g.city_on = true
	g.jail = null
	g.pen = []
	g.furn_stock = {}
	Y.restore(null)
	U.furnish(g)
	g._enter_lair()
	g.scene = null
	g.inspect = null
	g.jail = null
	den.crawl = 0.0
	var clean := func() -> void:
		for k in ["interact", "attack", "left_click", "throw", "steal2", "cover", "build", "switch", "bite", "map", "torch"]:
			g.inp[k] = false
		g.inp["move"] = Vector2.ZERO
		g.inp["num"] = 0
		g.inp["wheel"] = 0
	var step := func(n := 1) -> void:
		for i in n:
			den.update(g, 0.05)
	var press := func(c: Vector2i, key: String) -> void:
		U.aim = U.box(c).get_center()
		clean.call()
		g.inp["attack"] = key == "left_click"
		g.inp[key] = true
		step.call()
		clean.call()
		step.call(6)
	clean.call()
	# ---- у каждой стороны есть картинка
	ok.call("сторон", Turns.faces("divan") == 4 and Turns.faces("table_long") == 2 and Turns.faces("rug_medal") == 2 and Turns.faces("horn") == 1 and Turns.faces("suz_red") == 1)
	for id in Turns.FOUR + Turns.ACROSS:
		if id in ["divan", "divan_blue", "tahta"]:
			continue
		ok.call("бок " + id, Art.tex(id, 1) != null)
		if id in Turns.FOUR:
			ok.call("спина " + id, Art.tex(id, 2) != null)
	ok.call("диван боком снят", Props.has("divan"))
	ok.call("тахта боком снята", Props.has("f_tahta_side"))
	# ---- R у вещи из сумки: крутим до установки
	den.pos = U.foot(Vector2i(6, 6)) - Vector2(0, 14)
	var lot: Dictionary = Y.here(g)
	var cell := Vector2i(1, 5)
	var k: String = U.key(cell)
	lot["blocks"].erase(k)
	Y.crates["divan"] = 1
	g.inp["build"] = true
	step.call()
	clean.call()
	H.fresh = "divan"
	press.call(cell, "torch")
	press.call(cell, "torch")
	ok.call("R крутит то, что ставим", Turns.held("divan") == 2, [Turns.hand_id, Turns.hand])
	press.call(cell, "left_click")
	ok.call("встала спиной", lot["blocks"].get(k, [""])[0] == "divan" and Turns.of(lot, k) == 2, [lot["blocks"].get(k), lot.get("turns")])
	# ---- R по вещи, что уже стоит
	if not Y.building:
		g.inp["build"] = true
		step.call()
		clean.call()
	H.drop_all()
	press.call(cell, "torch")
	ok.call("крутит стоящую", Turns.of(lot, k) == 3, lot.get("turns"))
	press.call(cell, "torch")
	ok.call("по кругу: снова лицом", Turns.of(lot, k) == 0 and not lot.get("turns", {}).has(k), lot.get("turns"))
	press.call(cell, "torch")
	# ---- переезд: разворот едет с вещью и крутится в руке
	var to := Vector2i(3, 5)
	lot["blocks"].erase(U.key(to))
	press.call(cell, "left_click")
	ok.call("взял", H.carry == k and Turns.held("divan") == 1, [H.carry, Turns.hand])
	press.call(to, "torch")
	press.call(to, "left_click")
	ok.call("переехала повёрнутой", lot["blocks"].get(U.key(to), [""])[0] == "divan" and Turns.of(lot, U.key(to)) == 2 and not lot["turns"].has(k), lot.get("turns"))
	g.inp["build"] = true
	step.call()
	clean.call()
	# ---- сохранение
	g._save()
	var kept: int = Turns.of(lot, U.key(to))
	Y.restore(null)
	g._load_save()
	lot = U.lot
	ok.call("сохранилось", Turns.of(lot, U.key(to)) == kept and kept == 2, lot.get("turns"))
	ok.call("мусор не берём", Turns.clean({"9,9": 1, U.key(to): 7}, lot["blocks"]).is_empty())
	ok.call("старое сохранение", Turns.clean(null, lot["blocks"]).is_empty())
	ok.call("разобрал — забыли", Y.take(g, lot, to) and not lot.get("turns", {}).has(U.key(to)), lot.get("turns"))
	# ---- ковёр поперёк
	var mid := Vector2i(5, 4)
	for x in range(3, 8):
		for y in range(2, 7):
			lot["blocks"].erase(U.key(Vector2i(x, y)))
	lot["blocks"][U.key(mid)] = ["rug_medal", 1]
	Turns.mark(lot, U.key(mid), 1)
	U.rebuild()
	var rug: Array = U.carpets.filter(func(q): return q[2] == mid)
	ok.call("ковёр поперёк", rug.size() == 1 and rug[0][1].size == Vector2i(3, 5), U.carpets)
	lot["blocks"].erase(U.key(mid))
	lot.get("turns", {}).erase(U.key(mid))
	U.rebuild()
	return "turns ok=%s bad=%s" % [bad.is_empty(), " | ".join(bad)]
