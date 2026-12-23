extends RefCounted
# Коллекция дома: --scn --only=museum_test
static var bad := []


static func _ok(name: String, ok: bool, more = "") -> void:
	if not ok:
		bad.append("%s %s" % [name, str(more)])


static func run(g) -> String:
	bad = []
	var M = g.museum
	g.save_path = "user://museum_test.json"
	g.city_on = true
	g.start_district = 0
	g.dest = "home"
	M.restore(null)
	g.placed = {}
	g.bank = 0
	# комната закрыта: редкость уходит в деньги, как раньше
	g.rooms_open = ["living"]
	g._new_run()
	g.ever_chase = true
	g.hero.coins = 0
	g.hero.bag = [{"id": "star_ruby", "from": ""}]
	g.go_home()
	_ok("closed", g.mode == "win" and g.bank == 160 and M.state.is_empty(), [g.mode, g.bank])
	# комната открыта: первая вещь на полку, вторая такая же продана, главная добыча тоже на полку
	g._enter_lair()
	g.rooms_open = ["living", "trophy"]
	g.bank = 0
	g._new_run()
	g.ever_chase = true
	g.hero.coins = 0
	g.hero.bag = [{"id": "star_ruby", "from": ""}, {"id": "star_ruby", "from": ""}, {"id": "atlas", "from": ""}]
	g._trophy("registan")
	g._trophy("village")
	g.go_home()
	_ok("kept", M.state == {"star_ruby": M.WAITS, "registan": M.WAITS} and g.bank == 160 + 30 + int(g.GOAL_VALUE["village"]), [M.state, g.bank])
	_ok("result", M.fresh.size() == 2 and g.mode == "win")
	# одна редкость в мешке — это тоже вылазка, а не «пришёл пустым»
	g._enter_lair()
	g._new_run()
	var runs: int = g.runs
	g.hero.coins = 0
	g.hero.purse_left = 0
	g.hero.bag = [{"id": "star_vase", "from": ""}]
	g.go_home()
	_ok("only_rare", g.mode == "win" and g.runs == runs + 1 and M.state.get("star_vase") == M.WAITS, [g.mode, g.runs, runs])
	g._enter_lair()
	g.inspect = null
	# к каждой полке можно подойти, и она ближе остальных вещей
	for k in M.ITEMS.size():
		g.den.pos = M.at(k) + Vector2(0, 6)
		var near: Dictionary = g.den.nearest(g.den.objects(g))
		_ok("reach", g.den.can_stand(g, g.den.pos) and near.get("id") == M.ITEMS[k][0], [k, near.get("kind"), near.get("id")])
	var item := func(id: String) -> Dictionary: return g.den.objects(g).filter(func(o): return o["kind"] == "exhibit" and o["id"] == id)[0]
	g.bank = 10
	g.den.use(g, item.call("star_ruby"))
	g.den.use(g, item.call("registan"))
	_ok("shown", M.shown() == 2, M.state)
	g.den.use(g, item.call("star_vase"), true)
	_ok("sold", g.bank == 200 and not M.state.has("star_vase"), [g.bank, M.state])
	# утром гости платят, но не больше чем за три дня
	var bank: int = g.bank
	g.day_n += 1
	M.morning(g)
	_ok("guests", g.bank == bank + 2 * M.GUESTS, g.bank - bank)
	M.morning(g)
	_ok("once", g.bank == bank + 2 * M.GUESTS)
	g.day_n += 9
	M.morning(g)
	_ok("cap", g.bank == bank + 2 * M.GUESTS * (1 + M.DAYS), g.bank - bank)
	# снять с полки и сохранение
	g.den.use(g, item.call("star_ruby"))
	_ok("off", M.state["star_ruby"] == M.WAITS)
	g._save()
	var was: Dictionary = M.state.duplicate()
	M.restore(null)
	_ok("old_save", M.state.is_empty() and M.shown() == 0)
	g._apply_save(JSON.parse_string(FileAccess.get_file_as_string(g.save_path)))
	_ok("saved", M.state == was, M.state)
	return "museum ok=%s%s" % [str(bad.is_empty()), "" if bad.is_empty() else "  " + "; ".join(bad.slice(0, 8))]
