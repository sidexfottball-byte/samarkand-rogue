extends RefCounted
# Первая глава (chapter.gd): всю проходим настоящими кнопками — лепёшка, кошель, сумка, бочка, сундук, верстак, Базар.
#   godot --headless --fixed-fps 60 --path . -- --scn --district=city --only=chapter_test
const City := preload("res://tools/city_test.gd")
const Ch := preload("res://chapter.gd")
const TS := 48.0

static var g


static func _tick(n := 1) -> void:
	for i in n:
		g.time += 1.0 / 60.0
		if g.mode == "lair":
			g._update_lair(1.0 / 60.0, false)
		elif g.mode == "play":
			g._update_play(1.0 / 60.0)
		Ch.tick(g, 1.0 / 60.0)
		for k in ["interact", "attack", "left_click", "throw", "steal2", "cover", "roll", "switch", "bite", "map", "tab"]:
			g.inp[k] = false


# идём ногами, как игрок
static func _walk(to: Vector2, near: float, frames := 900) -> bool:
	for i in frames:
		var v: Vector2 = to - g.hero.pos
		if v.length() < near:
			g.inp["move"] = Vector2.ZERO
			_tick()
			return true
		g.inp["move"] = v.normalized()
		_tick()
		if Ch.Talk.on != null:
			Ch.Talk.close()
	g.inp["move"] = Vector2.ZERO
	return false


static func _e() -> void:
	g.inp["interact"] = true
	_tick()


static func _at(what: String) -> Vector2:
	return (Ch.AT[what] + g.town.cell_off("home")) * TS


static func _is(what: String) -> void:
	City._say("дошли до шага " + what, Ch.now(g) == what, Ch.now(g))


static func run(game) -> String:
	g = game
	City.g = game
	City.bad = []
	Ch.force = true
	g.save_path = "user://chapter_test.json"
	g.god = true
	g.houses.on = false
	g.Yard.restore(null)
	g.Yard.Burrow.Nest.force = true      # логово как у новичка: пустая комната, верстака нет
	g.runs = 0
	g.story["scenes"] = []
	g.dest = "home"
	g._new_run()
	g.scene = null
	g.tutor.done = false
	Ch.begin(g)
	g._enter_lair()
	g.scene = null
	g.den.crawl = 0.0
	_tick(10)
	_is("up")
	var bench := func(): return g.Yard.Burrow.lot["blocks"].values().any(func(b): return b[0] == "workbench")
	City._say("у новичка верстака нет", not bench.call() and g.Yard.Burrow.ready)
	City._say("в логове кольцо у выхода", Ch.lair_spot(g).distance_to(g.den.MOUTH) < 40.0, Ch.lair_spot(g))
	City._say("цель одна, по главе", g.Goals.left(g).size() == 1 and g.Goals.now(g)["id"] == "ch1", g.Goals.left(g))
	# наверх: через свою дверь
	g.den.pos = g.den.MOUTH + Vector2(0, 30)
	_tick(2)
	_e()
	_tick(240)
	City._say("вышли в город", g.mode == "play" and g.lvl.key == "home", [g.mode, g.lvl.key])
	g.enemies = g.enemies.filter(func(e): return e.job.has("practice") or e.type in ["citizen", "merchant"])
	_tick(5)
	_is("bread")
	for what: String in ["salim", "bread", "barrel", "chest"]:
		var p := Ch._prop(g, what)
		City._say("на площади стоит " + what, not p.is_empty() and p["pos"].distance_to(_at(what)) < 2.0, p.get("pos"))
	City._say("зевака стоит", Ch._mark(g) != null and not Ch._mark(g).gone)
	City._say("у двери свободно", not g._blocked(g.hero.pos, 11.0) and g._prop_pen(g.hero.pos, 11.0) <= 0.0, g.hero.pos)
	Ch.talk(g)
	City._say("пропустить можно только в начале", Ch.Talk.on["opts"].size() == 2, Ch.Talk.on["opts"].map(func(o): return o["t"]))
	Ch.Talk.close()
	# лепёшка
	City._say("дошли до лепёшки", _walk(_at("bread") + Vector2(0, -20), 24.0), g.hero.pos)
	_e()
	_tick(20)
	_is("pocket")
	City._say("стрелка на зеваку", Ch.spot(g).distance_to(_at("mark")) < 40.0, Ch.spot(g))
	# кошель: заходим со спины (он смотрит вниз, мы сверху)
	g.inp["sneak"] = true
	_walk(_at("mark") + Vector2(0, -120), 20.0)
	City._say("дошли до зеваки", _walk(_at("mark") + Vector2(0, -34), 10.0), g.hero.pos)
	g.inp["sneak"] = false
	_e()
	City._say("полоска кошелька пошла", g.hero.pick != null, g._interact_target())
	for i in 600:
		if g.hero.pick == null:
			break
		if absf(g.hero.pick["pos"] - g.hero.pick["zone"]) < g.hero.pick["w"] * 0.3:
			g.inp["interact"] = true
		_tick()
	_tick(5)
	_is("sell")
	City._say("добыча в сумке", g.hero.bag.size() == 1, g.hero.bag)
	# сбыт: сперва сумка, потом Салим
	var coins: int = g.hero.coins
	City._say("без сумки не берёт", not Ch.seen_bag)
	# выбросил чай: новый не появляется, урок не двоит вещи
	var kept: Array = g.hero.bag.duplicate(true)
	g.hero.bag.clear()
	_tick(5)
	City._say("выброшенный чай не выдаётся заново", g.hero.bag.is_empty(), g.hero.bag)
	g.hero.bag = kept
	# как в игре: при открытой сумке tick не идёт, а урок всё равно видит
	var was: bool = g.live
	g.live = true
	g.pause.open = "inv"
	g._process(0.016)
	City._say("открытую сумку урок видит", Ch.seen_bag, g.pause.open)
	g.live = was
	g.pause.open = ""
	Ch.seen_bag = false
	g.pause.open = "inv"
	_tick(2)
	g.pause.open = ""
	_tick(2)
	City._say("сумку посмотрел", Ch.seen_bag)
	_walk(_at("salim") + Vector2(0, 40), 20.0)
	Ch.talk(g)
	var opt: Array = Ch.Talk.on["opts"]
	City._say("Салим покупает", String(opt[0]["t"]).begins_with("Отдать"), opt.map(func(o): return o["t"]))
	opt[0]["act"].call()
	Ch.Talk.close()
	_tick(3)
	City._say("получил монеты", g.hero.coins > coins and g.hero.bag.is_empty(), [coins, g.hero.coins])
	_is("hide")
	# перекат и бочка
	_walk(_at("barrel") + Vector2(-50, 0), 14.0)
	g.inp["move"] = Vector2.LEFT
	g.inp["roll"] = true
	_tick(60)
	g.inp["move"] = Vector2.ZERO
	_walk(_at("barrel") + Vector2(-34, 0), 12.0)
	_e()
	City._say("залез в бочку", g.hero.hide != null, g._interact_target())
	_tick(100)
	_is("lock")
	City._say("стрелка на сундук", Ch.spot(g).distance_to(_at("chest")) < 2.0, [Ch.spot(g), _at("chest")])
	City._say("саблю не предлагают посреди главы", not g.FirstArm.waits(g))
	City._say("отмычки выданы", g.Yard.picks >= 6, g.Yard.picks)
	_e()
	_tick(10)
	# сундук
	City._say("дошли до сундука", _walk(_at("chest") + Vector2(0, 34), 12.0), g.hero.pos)
	var wood: int = g.Yard.have(g, "wood")
	_e()
	City._say("замок открыт для взлома", g.hero.pick != null, g._interact_target())
	for i in 900:
		if g.hero.pick == null:
			break
		if absf(g.hero.pick["pos"] - g.hero.pick["zone"]) < 0.03:
			g.inp["interact"] = true
		_tick()
	_tick(60)
	_is("craft")
	City._say("дерево получено", g.Yard.have(g, "wood") >= wood + 2, [wood, g.Yard.have(g, "wood")])
	# верстак
	g._enter_lair()
	g.scene = null
	g.den.crawl = 0.0
	_tick(10)
	City._say("верстак появился", bench.call() and g.Yard.Burrow.Nest.has("bench"))
	City._say("стрелка на верстак", Ch.lair_spot(g).distance_to(g.den.MOUTH) > 200.0, Ch.lair_spot(g))
	g.den.pos = Ch.lair_spot(g) + Vector2(0, 14)
	_tick(3)
	_e()
	_tick(3)
	City._say("верстак открылся", g.pause.open == "craft" and Ch.Bench.kind == "bench", [g.pause.open, Ch.Bench.kind])
	var hint := Ch.bench_hint(g)
	City._say("подсвечен рецепт ножа", not hint.is_empty() and String(hint[1]).begins_with("Щёлкни рецепт"), hint)
	var list: Array = Ch.Bench.recipes(g)
	var knife: Dictionary = list.filter(func(r): return r["key"] == Ch.KNIFE)[0]
	Ch.Bench.lay(g, Ch.KNIFE)
	hint = Ch.bench_hint(g)
	City._say("подсвечен готовый нож", not hint.is_empty() and hint[0] == Ch.Bench.OUT, hint)
	City._say("нож сделан", Ch.Bench.take(g), Ch.Bench.note)
	g.pause.open = ""
	_tick(5)
	_is("go")
	City._say("нож при воре", Ch.has_knife(g))
	# на Базар
	g.den.pos = g.den.MOUTH + Vector2(0, 30)
	_tick(2)
	_e()
	_tick(240)
	City._say("снова в городе", g.mode == "play", g.mode)
	City._say("сценка Базара ждала конца главы", g.Tale.now.is_empty() and not "bazaar" in g.story["scenes"])
	g.hero.pos = g.town.cell_of("bazaar")["start"] * TS
	g.town.stream(g, 1.0)
	g.town.ready_now(g)
	_tick(10)
	City._say("глава пройдена", Ch.step(g) == Ch.DONE and not Ch.active(g) and g.tutor.schooled, Ch.step(g))
	City._say("цель теперь меняла", g.Goals.left(g).any(func(q): return q["id"] == "road:boss:bazaar"), g.Goals.left(g))
	var m = Ch._mark(g)
	City._say("вещи главы убраны", m == null or m.gone)
	g.story["ch1"] = 1
	var town = g.town
	g.town = null
	City._say("под землёй стрелка не ломается", Ch.spot(g) == g.hero.pos and g.Goals.spot(g, g.Goals.left(g)[0]) == g.hero.pos)
	g.town = town
	Ch.force = false
	g.Yard.Burrow.Nest.force = false
	return "chapter ok=%s bad=%s" % [City.bad.is_empty(), " | ".join(City.bad)]
