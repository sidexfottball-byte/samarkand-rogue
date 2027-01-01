extends RefCounted
# Обустройство своими руками (ferma.gd): заборы и калитка, поворот, пруд и земля, перенос, запас, строитель не трогает своё.
#   godot --headless --fixed-fps 60 --path . -- --scn --district=city --only=ferma_test
const City := preload("res://tools/city_test.gd")
const Fm := preload("res://ferma.gd")
static var g


static func _ok(n: String, yes: bool, more = "") -> void:
	City._say(n, yes, str(more))


static func run(game) -> String:
	g = game
	City.g = g
	City.bad = []
	_all()
	Fm.off()
	g.Yard.building = false
	return "ferma ok=%s bad=%s" % [City.bad.is_empty(), " | ".join(City.bad)]


static func _calm() -> void:
	g.enemies = []
	g.Talk.on = null
	g.scene = null
	g.inspect = null
	g.hero.ride = null
	for k in ["attack", "left_click", "left_double", "throw", "wall", "interact", "build", "switch", "torch"]:
		g.inp[k] = false
	g.inp["num"] = 0
	g.inp["wheel"] = 0


static func _stand(c: Vector2i) -> void:
	g.hero.pos = g.Yard.foot(g, c) - Vector2(0, 20)


static func _press(lot: Dictionary, what: String, at := Vector2i(-99, -99), screen := Vector2(640, 200)) -> bool:
	_calm()
	if at.x > -99:
		g.inp["aim"] = g.Yard.foot(g, at) - Vector2(0, 24)
	g.inp[what] = true
	if what == "left_click":
		g.inp["attack"] = true
	return g.Yard.Ferma.input(g, lot, 0.016, screen)


static func _id(lot: Dictionary, k: String) -> String:
	return lot["blocks"][k][0] if lot["blocks"].has(k) else ""


static func _all() -> void:
	g.city_on = true
	g.jail = null
	g.save_path = "user://ferma_test.json"
	var d: Dictionary = g.houses.doors.filter(func(q): return q["kind"] == "mine")[0]
	g.hero.coins = 5000
	g.Yard._buy(g, d)
	var lot: Dictionary = g.Yard.lot_of(d["id"])
	g.Yard.Estate.lay(lot, "garden")
	g.houses.enter(g, d)
	g.bank = 0
	g.hero.coins = 500
	g.Garden.restore(null)
	g.Farm.restore(null)
	g.Herd.own = []
	for r in ["wood", "stone", "clay", "brick"]:
		g.Yard.res[r] = 40
	_calm()
	var wood := func(): return g.Yard.have(g, "wood")

	# B: в лавке зовёт строителя, в огороде включает обустройство
	_stand(Vector2i(12, 11))
	_ok("в лавке B не наш", not _press(lot, "build") and not Fm.on)
	_stand(Vector2i(-3, 10))
	_ok("в огороде B включает", _press(lot, "build") and Fm.on and Fm.room_ == "garden", [Fm.on, Fm.room_])

	# заборы сами тянутся друг к другу
	var was: int = wood.call()
	for x in [-6, -5, -4]:
		Fm.place(g, lot, Vector2i(x, 12), "fence")
	_ok("три забора", _id(lot, "-6,12") == "fence" and _id(lot, "-4,12") == "fence" and wood.call() == was - 3, [was, wood.call()])
	_ok("средний тянется в обе стороны", Fm.mask(lot, Vector2i(-5, 12), 0) == 10, Fm.mask(lot, Vector2i(-5, 12), 0))
	_ok("крайний только к соседу", Fm.mask(lot, Vector2i(-6, 12), 0) == 2 and Fm.mask(lot, Vector2i(-4, 12), 0) == 8)
	Fm.place(g, lot, Vector2i(-6, 13), "fence")
	_ok("угол", Fm.mask(lot, Vector2i(-6, 12), 0) == 6, Fm.mask(lot, Vector2i(-6, 12), 0))
	# R крутит вещь под мышью
	_press(lot, "torch", Vector2i(-5, 12))
	_ok("R повернул забор", g.Yard.Turns.of(lot, "-5,12") == 1, g.Yard.Turns.of(lot, "-5,12"))
	_press(lot, "left_double")
	_press(lot, "torch", Vector2i(-5, 12))
	_ok("вдоль", g.Yard.Turns.of(lot, "-5,12") == 2 and Fm.mask(lot, Vector2i(-5, 12), 2) == 5)

	# калитка: людям проход, забору сосед
	Fm.place(g, lot, Vector2i(-3, 12), "gate")
	var o: Vector2i = g.Yard.org(g)
	_ok("калитка проходима", _id(lot, "-3,12") == "gate" and not g.houses.plan.astar.is_point_solid(o + Vector2i(-3, 12)) and g.houses.plan.astar.is_point_solid(o + Vector2i(-4, 12)))
	_ok("забор тянется к калитке", Fm.mask(lot, Vector2i(-4, 12), 0) == 10)

	# мышью: щелчок ставит выбранное из панели
	_press(lot, "left_double", Vector2i(-2, 12), Fm._tab_boxes()[1].get_center())
	_calm()
	g.inp["left_click"] = true
	Fm.input(g, lot, 0.016, Fm._tab_boxes()[1].get_center())
	_calm()
	g.inp["left_click"] = true
	Fm.input(g, lot, 0.016, Fm._slot(3).get_center())
	_ok("панель выбирает лозу", Fm.tab == 1 and Fm.chosen() == "vine", [Fm.tab, Fm.chosen()])
	was = wood.call()
	_press(lot, "left_click", Vector2i(-6, 9))
	_ok("щелчком посажена лоза", _id(lot, "-6,9") == "vine" and wood.call() == was - 6 and not g.inp["left_click"], [_id(lot, "-6,9"), wood.call()])
	_press(lot, "torch", Vector2i(-6, 9))
	_ok("лоза поперёк и вдоль", g.Yard.Turns.of(lot, "-6,9") == 1)

	# пруд и земля
	var stone: int = g.Yard.have(g, "stone")
	_ok("яма с водой", Fm.place(g, lot, Vector2i(-1, 9), "water") and g.Yard.have(g, "stone") == stone - 1)
	_ok("землю положил", Fm.place(g, lot, Vector2i(-1, 10), "soil") and lot["floors"]["-1,10"] == "soil")
	_ok("землю убрал", Fm.erase(g, lot, Vector2i(-1, 10)) and not lot["floors"].has("-1,10"))
	_ok("вне комнаты нельзя", not Fm.place(g, lot, Vector2i(12, 11), "fence"))

	# убранное лежит в запасе и ставится даром
	_press(lot, "throw", Vector2i(-6, 13))
	was = wood.call()
	_ok("ПКМ убрал в запас", _id(lot, "-6,13") == "" and Fm.spare(lot, "fence") == 1, lot["stock"])
	_ok("из запаса даром", Fm.place(g, lot, Vector2i(-6, 14), "fence") and wood.call() == was and Fm.spare(lot, "fence") == 0)

	# посаженное не снести, но можно перенести
	var b: Dictionary = g.Stead.bed(lot, "-4,6")
	b["crop"] = "turp"
	b["grow"] = 1
	_ok("грядку с репой не снести", not Fm.erase(g, lot, Vector2i(-4, 6)) and _id(lot, "-4,6") == "bed")
	Fm.pick = 0
	_press(lot, "left_click", Vector2i(-4, 6))
	_press(lot, "left_click", Vector2i(-1, 13))
	_ok("перенёс с урожаем", _id(lot, "-1,13") == "bed" and _id(lot, "-4,6") == "" and lot["beds"]["-1,13"]["crop"] == "turp" and not lot["beds"].has("-4,6"), [_id(lot, "-1,13"), lot["beds"].get("-1,13")])

	# очистить комнату: остаётся только засеянное
	var n: int = Fm.clear_room(g, lot)
	var left: Array = lot["blocks"].keys().filter(func(k): return g.Yard.Wing.room(lot, "garden").has_point(g.Yard.cell(k)))
	_ok("очистил", n > 5 and left == ["-1,13"] and Fm.spare(lot, "bed") == 5, [n, left, lot["stock"]])

	# строитель расширяет, а свою расстановку не трогает
	Fm.place(g, lot, Vector2i(-5, 8), "fence")
	g.Yard.Estate.set_up(g, lot, "garden2")
	var room: Rect2i = g.Yard.Wing.room(lot, "garden")
	left = lot["blocks"].keys().filter(func(k): return room.has_point(g.Yard.cell(k)))
	left.sort()
	_ok("комната шире, вещи мои", g.Yard.Wing.big(lot, "garden") == 2 and left == ["-1,13", "-5,8"], [g.Yard.Wing.big(lot, "garden"), left])
	g.Yard.Estate.set_up(g, lot, "vines")
	_ok("купленное не садится поверх моего", _id(lot, "-1,13") == "bed" and _id(lot, "-4,9") == "vine")

	# сохранение
	var keep = JSON.parse_string(JSON.stringify(g.Yard.data()))
	g.Yard.restore(keep)
	lot = g.Yard.lot_of(d["id"])
	_ok("сохранилось", "garden" in lot["mine"] and Fm.spare(lot, "bed") == 5 and _id(lot, "-5,8") == "fence", [lot.get("mine"), lot.get("stock")])

	# вышел из комнаты: режим кончился
	g.houses.redraw(g)
	_stand(Vector2i(-3, 10))
	_calm()
	Fm.off()
	_press(lot, "build")
	_stand(Vector2i(12, 11))
	_calm()
	Fm.input(g, lot, 0.016, Vector2(640, 200))
	_ok("вышел — выключилось", not Fm.on)

	# хлев: калитка скотину не выпускает
	g.Yard.Estate.lay(lot, "orchard")
	g.Yard.Estate.lay(lot, "byre")
	g.houses.redraw(g)
	g.Yard.res["wood"] = 40
	_stand(Vector2i(16, 0))
	_calm()
	_ok("в хлеву тоже", _press(lot, "build") and Fm.room_ == "byre", [Fm.on, Fm.room_])
	Fm.place(g, lot, Vector2i(14, -2), "gate")
	var at: Vector2 = g.Yard.foot(g, Vector2i(14, -2)) - Vector2(0, 14)
	_ok("калитка скотину держит", not g.Herd._ok(g, lot, at) and g.Herd._ok(g, lot, at + Vector2(96, 0)))
	# все картинки панели на месте
	for id in Fm.SHORT:
		if id != "":
			_ok("значок " + id, Fm.icon(id) != null and Fm.icon(id).get_width() > 4)
