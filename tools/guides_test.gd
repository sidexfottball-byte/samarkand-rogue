extends RefCounted
# Вторая глава (chapter2.gd) и подсказки в окнах (guides.gd): щёлкаем ровно туда, что подсвечено.
#   godot --headless --fixed-fps 60 --path . -- --scn --district=city --only=guides_test
const City := preload("res://tools/city_test.gd")
const Ch := preload("res://chapter.gd")
const C2 := preload("res://chapter2.gd")
const G := preload("res://guides.gd")
const Counter := preload("res://counter.gd")
const Bench := preload("res://bench.gd")
const Shop := preload("res://shop.gd")
const TS := 48.0

static var g


static func _frame(n := 1) -> void:
	for k in n:
		g.time += 1.0 / 30.0
		if g.mode == "lair":
			g._update_lair(1.0 / 30.0, false)
		else:
			g._update_play(1.0 / 30.0)
		Ch.tick(g, 1.0 / 30.0)
		C2.tick(g, 1.0 / 30.0)
		G.tick(g, 1.0 / 30.0)
		g.inp["interact"] = false
		if g.Talk.on != null:
			g.Talk.close()


static func _click(p: Vector2) -> void:
	var B = g.pause.Coffer
	B.frame(g, p, {"press": true})
	B.frame(g, p, {"release": true})


static func _hint(name: String) -> Rect2:
	var h := G.hint(g)
	City._say(name, h.has("rect"), h.get("text", "нет подсказки"))
	return h.get("rect", Rect2())


static func _step(what: String) -> void:
	City._say("глава 2: шаг " + what, C2.now(g) == what, [C2.now(g), C2.step(g)])


static func run(game) -> String:
	g = game
	City.g = g
	City.bad = []
	var was: Dictionary = g.story.duplicate(true)
	g.save_path = "user://guides_test.json"
	g.Tale.force = true
	g.story = {"seen": ["prologue"], "letters": [], "fence": "spare", "friend": true, "keys": true, "ending": "", "scenes": ["bazaar", "weight", "belt", "shard", "lavka", "remont"], "beast": false, "ch1": Ch.DONE}
	g.Bosses.restore(null)
	g.Yard.fresh()
	g.Yard.Burrow.Nest.force = true
	g.runs = 0
	g.inp["sneak"] = false
	g.inp["move"] = Vector2.ZERO
	City._fresh("bazaar")
	g._enter_lair()      # пустое логово новичка, пока меняла не побит
	g.scene = null
	City._fresh("bazaar")
	g.enemies = g.enemies.filter(func(e): return e.type == "merchant")
	Ch.force = true
	G.force = true
	C2.pending.clear()
	_frame(2)
	City._say("до победы над менялой второй главы нет", C2.step(g) < 0, C2.step(g))
	g.Bosses.beaten["bazaar"] = "sly"
	_frame(2)
	_step("stall")
	City._say("цель первой стоит глава", g.Goals.left(g)[0]["id"] == "ch2" and not g.Goals.left(g).any(func(q): return q["id"] == "lavka"), g.Goals.left(g).map(func(q): return q["id"]))
	City._say("на карточке что делать", C2.words(g)[0] != "", C2.words(g))
	var d: Dictionary = g.Lavka.find(g)
	g.Yard.res["wood"] = 8
	g.Lavka.own(g)
	_frame(2)
	_step("till")
	var lot: Dictionary = Shop.any(g)
	City._say("лавка своя и в кассе деньги", not lot.is_empty() and int(lot["shop"]["till"]) == 20, lot.get("shop", {}).get("till"))
	g.houses.enter(g, d)
	_frame(4)
	City._say("вошли в свою лавку", g.houses.on and g.Yard.here(g) == lot, g.houses.on)
	var till = C2._prop(g, lot, "till")
	City._say("кольцо на кассе", till != null and G.till(g) == till and C2.spot(g) == till["pos"], [till != null, G.till(g) != null, C2.spot(g), till.get("pos") if till != null else null, g.mode, G.done(g, "till"), lot["shop"]["till"]])
	var coins: int = g.hero.coins
	if till != null:
		till["use"].call(g, till)
	_frame(2)
	City._say("деньги взяты", g.hero.coins >= coins + 20 and G.done(g, "till"), [coins, g.hero.coins])
	_step("goods")
	City._say("есть что выставить", not lot["shop"]["goods"].is_empty() or not g.hero.bag.is_empty(), [lot["shop"]["goods"].size(), g.hero.bag.size()])
	var counter = C2._prop(g, lot, "counter")
	City._say("прилавок стоит", counter != null)
	counter["use"].call(g, counter)
	City._say("открылся прилавок", g.pause.open == "box" and g.pause.Coffer.shop, g.pause.open)
	var r := _hint("подсвечен товар или вкладка")
	if Counter.TABS.has(r):
		_click(r.get_center())
		r = _hint("подсвечен товар на вкладке")
	_click(r.get_center())
	City._say("щелчок по подсветке выложил товар", not Shop.shown(lot).is_empty(), Shop.shown(lot).size())
	r = _hint("подсвечена цена")
	var key := Counter.key(lot, 0, 1)
	City._say("подсветка на кнопках цены", r.encloses(key) and r.encloses(Counter.key(lot, 0, 0)), [r, key])
	_click(key.get_center())
	City._say("цену сменили", G.done(g, "price"))
	r = _hint("подсвечен крестик")
	City._say("это крестик", r == Counter.CROSS, r)
	g.pause.Coffer.shut(g)
	g.pause.open = ""
	_frame(2)
	City._say("прилавок выучен", G.done(g, "shop"))
	_step("buyer")
	City._say("пока ждём покупателя, касса пуста", int(lot["shop"]["till"]) == 0, lot["shop"]["till"])
	_frame(int(C2.WAIT * 30.0) + 10)
	City._say("покупатель пришёл", int(lot["shop"]["till"]) > 0, lot["shop"]["till"])
	till = C2._prop(g, lot, "till")
	till["use"].call(g, till)
	City._say("Салим ещё объяснит про лавку", C2.pending.size() == 1, C2.pending.size())
	City._say("на покупателе глава пройдена", C2.step(g) == C2.DONE, C2.step(g))
	g.houses.on = false
	g._enter_lair()
	g.scene = null
	g.den.crawl = 0.0
	_frame(3)
	City._say("Салим всё сказал", C2.pending.is_empty(), C2.pending.size())
	# навыки и приёмы
	g.Talents.points = 3
	g.bank = 500
	g.pause.Station.show(g, 0)
	r = _hint("подсвечен навык")
	var id: String = g.pause.Station.Skills.at(r.get_center())
	City._say("подсвеченный можно выучить", id != "" and g.pause.Station.Skills.why(g, id) == "", id)
	g.pause.Station.Skills.learn(g, id)
	City._say("навыки выучены: подсказка ушла", G.done(g, "skill") and G.hint(g).is_empty(), G.hint(g))
	g.pause.Station.tab = 2
	City._say("про приёмы: даются за уровни", "за уровни" in String(G.hint(g).get("text", "")), G.hint(g))
	var tiles: Dictionary = g.pause.Station.tiles()
	g.pause.Station.frame(g, (tiles.values()[0] as Rect2).get_center(), true, 0.1)
	City._say("щёлкнул приём: подсказка ушла", G.done(g, "move") and G.hint(g).is_empty(), G.hint(g))
	g.pause.open = ""
	Ch.force = false
	G.force = false
	g.Tale.force = false
	g.Yard.Burrow.Nest.force = false
	g.story = was
	return "guides ok=%s bad=%s" % [City.bad.is_empty(), " | ".join(City.bad)]
