extends RefCounted
# Побочка «своя лавка»: --scn --district=city --only=lavka_test
const City := preload("res://tools/city_test.gd")
const TS := 48.0
static var g


static func _frame(n := 1) -> void:
	for k in n:
		g.time += 1.0 / 30.0
		if g.Stage.on.is_empty():
			g._update_play(1.0 / 30.0)
		else:
			g.Stage.tick(g, 1.0 / 30.0)
			g.Tale.after(g)
		g.inp["roll"] = false
		g.inp["interact"] = false


static func _until(what: Callable, secs: float) -> bool:
	for k in int(secs * 30.0):
		if what.call():
			return true
		_frame()
	return what.call()


static func _playing() -> bool:
	return not g.Stage.on.is_empty() and g.Stage.on["play"] != null


# игрок-автомат: прилавок, столбы, навес, пиалы
static func play(gm, secs: float) -> bool:
	var L = gm.Lavka
	for k in int(secs * 30.0):
		if not _playing():
			break
		var on: Dictionary = gm.Stage.on
		var m: Dictionary = on["men"]["hero"]
		var at: Vector2 = L._at(L.SPOTS[0 if L.q["step"] >= 3 else L.q["step"]])
		var d: Vector2 = at - m["pos"]
		var there: bool = L.near(m["pos"])
		gm.inp["move"] = Vector2.ZERO if there else d.normalized()
		L.demo_hold = there
		_frame()
	L.demo_hold = false
	gm.inp["move"] = Vector2.ZERO
	return not _playing()


static func run(game) -> String:
	g = game
	City.g = g
	City.bad = []
	var T = g.Tale
	var L = g.Lavka
	var was: Dictionary = g.story.duplicate(true)
	T.force = true
	g.story = {"seen": ["prologue"], "letters": [], "fence": "spare", "friend": true, "keys": true, "ending": "", "scenes": ["bazaar", "weight", "belt", "shard"], "beast": false}
	g.Bosses.restore(null)
	g.Yard.fresh()
	g.inp["sneak"] = false
	g.inp["move"] = Vector2.ZERO
	City._fresh("bazaar")
	g.enemies = g.enemies.filter(func(e): return e.type == "merchant")
	City._say("пока меняла не побит, лавку не показывают", not _until(func(): return not g.Stage.on.is_empty(), 7.0), g.Stage.on.get("id", ""))
	var d: Dictionary = L.find(g)
	City._say("дверь на Базаре нашлась", not d.is_empty() and d.get("cell", "") == "bazaar", d.get("id", ""))
	City._say("маклер до того не продаёт", L.locked(g) and g.Yard.offer(g, d) and g.Talk.on == null and g.Yard.lots.is_empty(), g.Yard.label(d, g))
	g.Bosses.beaten["bazaar"] = "sly"
	City._say("после менялы сценка сама не выскакивает", not _until(func(): return not g.Stage.on.is_empty(), 7.0), g.Stage.on.get("id", ""))
	var wait: Array = g.props.filter(func(p): return p["name"] == "salim_wait")
	City._say("Салим ждёт на Базаре", wait.size() == 1, wait.size())
	if wait.size() == 1:
		wait[0]["use"].call(g, wait[0])
	City._say("заговорил: Салим ведёт к лавке", _until(func(): return not g.Stage.on.is_empty(), 5.0) and g.Stage.on["id"] == "lavka", g.Stage.on.get("id", ""))
	City._say("сценка доигрывает", _until(func(): return g.Stage.on.is_empty() and T.now.is_empty(), 80.0), g.Stage.on.get("i", -1))
	City._say("побочка пошла", L.active(g), g.story.get("scenes", []))
	City._say("дверь запомнена", g.story.get("lavka_door", "") == L.find(g)["id"], g.story.get("lavka_door", ""))
	City._say("в кишлак пускают", g.Road.open(g, "village"), "")
	City._say("сюжет первым, лавка следом", g.Goals.left(g).map(func(o): return o["id"]).slice(0, 2) == ["road:boss:slums", "lavka"], g.Goals.left(g))
	g.Goals.pick = "lavka"      # на карте выбрал лавку
	var q: Dictionary = g.Goals.now(g)
	City._say("цель: тополя", q.get("id", "") == "lavka" and "0/8" in q.get("text", ""), q)
	var grove: Vector2 = g.Goals.spot(g, q)
	_frame(3)
	grove = g.Goals.spot(g, g.Goals.now(g))
	var trees: Array = g.props.filter(func(p): return p.get("lavka_tree", false))
	City._say("тополя у самой лавки", trees.size() >= 2 and trees.all(func(p): return p["pos"].distance_to(L.find(g)["at"]) < 14.0 * TS), trees.map(func(p): return p["pos"]))
	City._say("стрелка на тополь", trees.any(func(p): return p["pos"].distance_to(grove) < 2.0), grove)
	d = L.find(g)
	City._say("без дерева чинить нечем", g.Yard.offer(g, d) and g.Stage.on.is_empty() and T.now.is_empty(), g.Yard.label(d, g))
	g.Yard.res["wood"] = 11
	City._say("с деревом цель у прилавка", g.Goals.spot(g, g.Goals.now(g)).distance_to(d["at"] + L.STALL * TS) < 10.0, g.Goals.now(g))
	g.hero.pos = d["at"] + L.STALL * TS + Vector2(0, 40)
	_frame(3)
	var ruin: Array = g.props.filter(func(p): return p["name"] == "lavka_ruin")
	City._say("у прилавка есть что нажать", ruin.size() == 1 and ruin[0]["kind"] == "use", ruin.size())
	ruin[0]["use"].call(g, ruin[0])
	City._say("ремонт начался", g.Stage.on.get("id", "") == "remont" and _until(_playing, 40.0), g.Stage.on.get("i", -1))
	T.quit(g)
	City._say("вышел посреди ремонта: дерево цело", g.Yard.res["wood"] == 11 and g.Yard.lots.is_empty() and L.active(g), g.Yard.res["wood"])
	g.Yard.offer(g, d)
	_until(_playing, 40.0)
	g.inp["roll"] = true
	_frame(3)
	City._say("пробел не бросает ремонт", _playing(), "")
	City._say("чинится целиком", play(g, 60.0), [L.q.get("step", -1), L.fix])
	City._say("всё починено и выложено", L.fix == [1.0, 1.0, 1.0] and L.goods == 3, [L.fix, L.goods])
	City._say("покупатель приходил, сценка доиграла", _until(func(): return g.Stage.on.is_empty() and T.now.is_empty(), 90.0), g.Stage.on.get("i", -1))
	var mine: Array = g.Yard.own(g)
	City._say("лавка своя", mine.size() == 1 and mine[0]["id"] == d["id"] and mine[0].get("stall", false), mine.size())
	City._say("первые двадцать в кассе", mine.size() == 1 and int(mine[0]["shop"]["till"]) == 20 and int(mine[0]["shop"]["sold"]) == 1, mine[0]["shop"]["till"] if mine.size() == 1 else -1)
	City._say("дерево потрачено", g.Yard.res["wood"] == 3, g.Yard.res["wood"])
	City._say("маклер снова продаёт, цели убраны", not L.locked(g) and g.Goals.now(g).get("id", "") != "lavka", g.Goals.now(g))
	City._say("дверь открывается как своя", not g.Yard.offer(g, d) and g.Yard.label(d, g) == "Войти: своя лавка", g.Yard.label(d, g))
	City._say("обломки убраны", not g.props.any(func(p): return p["name"] == "lavka_ruin"), "")
	City._say("второй раз не начинается", not _until(func(): return not g.Stage.on.is_empty(), 8.0), g.Stage.on.get("id", ""))
	# старое сохранение с лавкой: ничего из этого не видно
	g.story["scenes"] = ["bazaar", "weight", "belt", "shard"]
	City._say("у кого лавка есть, тому не показывают", not L.locked(g) and not L.waiting(g), "")
	g.Yard.fresh()
	g.Yard.gift = true
	City._say("за старое логово лавка даром, как раньше", not L.locked(g), "")
	g.Yard.fresh()
	T.force = false
	City._say("в гостях и проверках всё по-старому", not L.locked(g), "")
	g.story = was
	return "lavka ok=%s bad=%s" % [City.bad.is_empty(), " | ".join(City.bad)]
