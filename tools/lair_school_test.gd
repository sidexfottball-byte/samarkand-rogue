extends RefCounted
# Урок в логове (lair_school.gd): проходим его как игрок — стена, верстак, стройка, навык, руна.
#   godot --headless --fixed-fps 60 --path . -- --scn --district=city --only=lair_school_test
const City := preload("res://tools/city_test.gd")
const Ch := preload("res://chapter.gd")
const L := preload("res://lair_school.gd")

static var g


static func _tick(n := 1) -> void:
	for i in n:
		g.time += 1.0 / 60.0
		if g.mode == "lair":
			g._update_lair(1.0 / 60.0, false)
		Ch.tick(g, 1.0 / 60.0)
		for k in ["interact", "attack", "left_click", "throw", "steal2", "cover", "roll", "switch", "bite", "map", "tab", "build"]:
			g.inp[k] = false


static func _is(what: String) -> void:
	City._say("дошли до шага " + what, L.now(g) == what, L.now(g))


static func run(game) -> String:
	g = game
	City.g = game
	City.bad = []
	Ch.force = true
	L.force = true
	g.Guides.force = true
	g.save_path = "user://lair_school_test.json"
	g.god = true
	g.houses.on = false
	g.Yard.restore(null)
	var B = g.Yard.Burrow
	var Station = load("res://station.gd")
	var Skills = load("res://skills.gd")
	B.Nest.force = true
	g.runs = 0
	g.story["scenes"] = []
	g.story.erase("guides")
	g.dest = "home"
	g._new_run()
	g.scene = null
	g.tutor.done = false
	Ch.begin(g)
	g._enter_lair()
	g.scene = null
	g.den.crawl = 0.0
	_tick(10)
	City._say("сразу записка", L.now(g) == "hello" and L.Talk.on != null and L.Talk.on["opts"].size() == 2, [L.now(g), L.Talk.on])
	City._say("цель про логово", g.Goals.now(g)["text"] == "Логово", g.Goals.now(g))
	var show: Callable = L.Talk.on["opts"][0]["act"]
	L.Talk.close()
	show.call()
	_is("dig")
	# пока урок идёт, из логова не уйти
	g.den.leaving = 0.0
	_tick(100)
	City._say("не выпускает", g.mode == "lair" and g.den.leaving < 0.0, [g.mode, g.den.leaving])
	# стена: встаём рядом и бьём мышью
	City._say("стена выбрана", B.can_dig(L.wall), L.wall)
	var wall: Vector2i = L.wall
	for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT]:
		if B.open(wall + d) and B.clear_at(B.foot(wall + d) - Vector2(0, 12)):
			g.den.pos = B.foot(wall + d) - Vector2(0, 12)
			break
	B.aim = B.box(wall).get_center()
	for i in 600:
		if L.now(g) != "dig":
			break
		g.inp["attack"] = true
		_tick()
	B.aim = Vector2.INF
	City._say("стена рухнула", B.open(wall), wall)
	_is("craft")
	# верстак: стоит, доски даны, открываем клавишей E
	var bench := Vector2.INF
	for k: String in B.lot["blocks"]:
		if B.lot["blocks"][k][0] == "workbench":
			bench = B.foot(B.cell(k))
	City._say("верстак стоит", bench != Vector2.INF and L.spot(g).distance_to(bench) < 2.0, [bench, L.spot(g)])
	City._say("досок хватает", g.Yard.have(g, "wood") >= 3, g.Yard.have(g, "wood"))
	g.den.pos = B.beside(bench, bench + Vector2(0, 40))
	_tick(2)
	g.inp["interact"] = true
	_tick()
	City._say("верстак открыт", g.pause.open == "craft" and L.Bench.kind == "bench", [g.pause.open, L.Bench.kind])
	City._say("подсветка рецепта", not L.hint(g).is_empty() and "рецепт" in L.hint(g)[1], L.hint(g))
	L.Bench.lay(g, "b:stool")
	City._say("подсветка готовой вещи", not L.hint(g).is_empty() and L.hint(g)[0] == L.Bench.OUT, L.hint(g))
	City._say("табурет сделан", L.Bench.take(g) and g.Yard.stock(g, "stool") == 1, [L.Bench.note, g.Yard.stock(g, "stool")])
	L.Bench.close_up()
	g.pause.open = ""
	_tick(5)
	_is("place")
	# стройка: B, щелчок по свободному месту, B
	g.den.pos = B.foot(Vector2i(4, 5)) - Vector2(0, 12)
	g.inp["build"] = true
	_tick()
	City._say("стройка открыта, табурет в руке", g.Yard.building and g.Yard.chosen() == "stool", [g.Yard.building, g.Yard.chosen()])
	var free := Vector2i(-999, -999)
	for y in range(B.ROOM.position.y + 2, B.ROOM.end.y):
		for x in range(B.ROOM.position.x + 1, B.ROOM.end.x - 1):
			var c := Vector2i(x, y)
			if free.x == -999 and g.Yard.fits(g, B.lot, ["stool", c, false]):
				free = c
	B.aim = B.box(free).get_center()
	g.inp["attack"] = true
	g.inp["left_click"] = true
	_tick()
	B.aim = Vector2.INF
	City._say("табурет стоит", L._stools(g) == 1, [free, L._stools(g)])
	_is("place")      # пока стройка открыта, шаг не кончается
	g.inp["build"] = true
	_tick()
	_tick(3)
	_is("skill")
	# навыки: Tab, потом вкладка 3
	City._say("очко дано", g.Talents.points >= 1, g.Talents.points)
	g.pause.Hub.go(g, L.Hub.INV)
	City._say("стрелка на вкладку навыков", not L.hint(g).is_empty() and L.hint(g)[0] == L.Hub.box(L.Hub.TREE), L.hint(g))
	g.pause.Hub.go(g, L.Hub.TREE)
	var h: Dictionary = g.Guides.hint(g)
	City._say("подсвечен навык", h.has("rect"), h)
	if h.has("rect"):
		Station.frame(g, h["rect"].get_center(), true, 0.02, true)
		Station.frame(g, h["rect"].get_center(), false, 0.02, false)
	City._say("навык выучен щелчком", L._learned(g) >= 1, [g.up, Skills.show])
	g.pause.open = ""
	_tick(3)
	_is("rune")
	# руны: вкладка 4 и щелчок по руне в мешочке
	g.pause.Hub.go(g, L.Hub.TREE + 1)
	City._say("подсвечена руна", not L.hint(g).is_empty() and L.hint(g)[1] == "Щёлкни по руне", L.hint(g))
	var hp: int = g.hero.max_hp
	if not L.hint(g).is_empty():
		var at: Vector2 = L.hint(g)[0].get_center()
		Station.frame(g, at, true, 0.02, true)
		Station.frame(g, at, false, 0.02, false)
	City._say("руна вставлена, сердце добавилось", g.runes.body.has("tosh") and g.hero.max_hp == hp + 1, [g.runes.body, hp, g.hero.max_hp])
	g.pause.open = ""
	_tick(3)
	City._say("урок пройден", not L.on(g) and int(g.story["lairs"]) == L.DONE, g.story.get("lairs"))
	City._say("дальше первое задание", Ch.now(g) == "up" and g.Goals.now(g)["text"] != "Логово", [Ch.now(g), g.Goals.now(g)])
	# «я всё знаю» пропускает сразу
	Ch.begin(g)
	_tick(3)
	City._say("записка снова", L.now(g) == "hello" and L.Talk.on != null, L.now(g))
	if L.Talk.on != null:
		var skip: Callable = L.Talk.on["opts"][1]["act"]
		L.Talk.close()
		skip.call()
	City._say("пропустил", not L.on(g) and Ch.now(g) == "up", [L.now(g), Ch.now(g)])
	# старая игра урока не видит
	g.story.erase("lairs")
	City._say("старому сохранению не показываем", not L.on(g))
	L.force = false
	Ch.force = false
	g.Guides.force = false
	B.Nest.force = false
	return "lair_school ok=%s bad=%s" % [City.bad.is_empty(), " | ".join(City.bad)]
