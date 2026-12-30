extends RefCounted
# Побочка «мамин ковёр»: --scn --district=city --only=gilam_test
const City := preload("res://tools/city_test.gd")
const T := preload("res://tools/mahalla_test.gd")
const TS := 48.0
static var g


static func _G():
	return g.Gilam


static func _man(k: String) -> Dictionary:
	return g.Stage.on["men"][k]


static func _hero() -> Vector2:
	return _G()._tile(_man("hero")["pos"])


# идти по точкам; сторожам в это время можно закрыть глаза
static func _walk(list: Array, blind := true) -> bool:
	for to: Vector2 in list:
		for n in 600:
			if (to - _hero()).length() < 0.25:
				break
			g.inp["move"] = (to - _hero()).normalized()
			if blind:
				_G().q["notice"] = 0.0
			T._frame()
		g.inp["move"] = Vector2.ZERO
		if (to - _hero()).length() > 0.4:
			return false
	return true


static func _press() -> void:
	_G().demo_press = true
	T._frame()


static func run(game) -> String:
	g = game
	T.g = game
	City.g = game
	City.bad = []
	var G = _G()
	g.Tale.force = true
	g.story = {"seen": ["prologue"], "letters": [], "fence": "spare", "friend": true, "keys": true, "ending": "", "scenes": ["bazaar", "weight", "belt", "shard", "lavka", "remont"], "beast": false}
	g.Bosses.restore(null)
	g.Yard.fresh()
	g.Road.step = 6
	City._fresh("rich")
	g.tutor.finish(g)
	g.enemies = g.enemies.filter(func(e): return e.type == "merchant" or e.job.has("dweller"))
	g.clock = 200.0
	g.hero.pos = G.spot(g) + Vector2(60, 40)
	City._say("днём вдова не зовёт", not T._until(func(): return not g.Stage.on.is_empty(), 6.0), g.Stage.on.get("id", ""))
	City._say("в целях есть ковёр", g.Goals.left(g).any(func(o): return o["id"] == "gilam"), "")
	g.clock = g.NIGHT_START + 30.0
	g.hero.pos = G.spot(g) + Vector2(60, 40)
	City._say("ночью вдова зовёт", T._until(func(): return not g.Stage.on.is_empty(), 12.0) and g.Stage.on["id"] == "gilam", g.Stage.on.get("id", ""))
	City._say("задание началось", T._until(T._playing, 60.0), g.Stage.on.get("i", -1))
	# пол под вором везде настоящий
	var off: Vector2 = g.town.cell_off("rich")
	var wall := []
	for r: Rect2 in G.AREA + [G.GATE_OPEN]:      # пролом идёт сквозь стену, его не проверяем
		for i in int(r.size.x / 0.3) + 2:
			for j in int(r.size.y / 0.3) + 2:
				var p := Vector2(minf(r.position.x + i * 0.3, r.end.x - 0.01), minf(r.position.y + j * 0.3, r.end.y - 0.01))
				var t: Vector2i = g.lvl.tile_of((p + off) * TS)
				if not g.lvl.is_floor(t.x, t.y) and wall.size() < 6:
					wall.append(p.snapped(Vector2(0.1, 0.1)))
	City._say("ходить можно только по полу", wall.is_empty(), wall)
	var ends := [Vector2(G.HOLE.x, G.NARROW.position.y + 0.1), Vector2(G.HOLE.x, G.NARROW.end.y - 0.1)]
	City._say("оба выхода пролома на полу", ends.all(func(v): var t: Vector2i = g.lvl.tile_of((v + off) * TS); return g.lvl.is_floor(t.x, t.y)), ends)
	# налегке: улица → пролом в стене → двор
	City._say("ворота заперты", not _walk([Vector2(47.5, 25.4), Vector2(47.5, 30.9)]), _hero())
	City._say("через пролом во двор", _walk([Vector2(47.5, 23.6), Vector2(37.6, 23.6), Vector2(37.6, 32.2), Vector2(37.6, 35.9)]), _hero())
	var real: int = G.q["pal"].find(0)
	var wrong: int = G.q["pal"].find(1)
	City._say("чужой ковёр не берёт", _walk([G.SPOTS[wrong] + Vector2(0, 0.6 if G.SPOTS[wrong].y < 36 else -0.6)]), _hero())
	_press()
	T._until(func(): G.q["notice"] = 0.0; return not G.q["panel"].is_empty(), 3.0)
	City._say("показал узор, ковра не взял", not G.q["panel"].is_empty() and G.q["has"] < 0, G.q["has"])
	var to_real: Vector2 = G.SPOTS[real] + Vector2(0, 0.6 if G.SPOTS[real].y < 36 else -0.6)
	_walk([Vector2(46.0, 35.9), to_real])
	# заметили с ковром
	_press()
	T._until(func(): G.q["notice"] = 0.0; return G.q["has"] >= 0 and G.q["lift"] <= 0.0, 4.0)
	City._say("нашёл мамин и взвалил на плечо", G.q["has"] == real and G.q["lift"] <= 0.0, G.q["has"])
	City._say("с ковром в пролом не пролезть", _walk([Vector2(37.6, 35.9), Vector2(37.6, 32.0)]) and not _walk([Vector2(37.6, 26.0)]), _hero())
	var g2 := _man("g2")
	_walk([Vector2(40.0, 35.9), Vector2(50.6, 35.6)])
	G.q["turn"] = 0
	G.q["turn_t"] = 30.0
	g2["face"] = PI / 2.0
	City._say("увидели с ковром: всё назад", T._until(func(): return G.q["caught"] > 0 and G.q["fear"] == 0.0, 8.0) and G.q["has"] < 0 and _hero().distance_to(G.BACK) < 0.3, [G.q["caught"], _hero()])
	g2["face"] = PI / 2.0
	# ещё раз: засов, потом ковёр
	City._say("дошёл до засова", _walk([Vector2(40.0, 33.0), Vector2(47.5, 31.4), G.BAR_AT + Vector2(0, 0.1)]), _hero())
	G.demo_hold = true
	T._until(func(): G.q["notice"] = 0.0; return G.q["bar"], 4.0)
	G.demo_hold = false
	City._say("засов снят", G.q["bar"], G.q["bar_t"])
	_walk([Vector2(46.0, 35.9), to_real])
	_press()
	T._until(func(): G.q["notice"] = 0.0; return G.q["has"] >= 0 and G.q["lift"] <= 0.0, 4.0)
	City._say("снова на плече", G.q["has"] == real, G.q["has"])
	# за вешалами не видно
	var r0: Vector2 = G.RACKS[0]
	_walk([Vector2(r0.x, r0.y - 0.5)])
	g2["face"] = PI
	g2["pos"] = G._at(Vector2(r0.x + 2.0, r0.y - 0.5))
	City._say("за вешалами не видно", G.sees(g, g.Stage.on, "g2") == 0.0 and G.behind_rack(_hero()), _hero())
	City._say("из-за вешал виден", _walk([Vector2(r0.x, r0.y + 0.6)]) and G.sees(g, g.Stage.on, "g2") >= 0.0, "")
	g2["pos"] = G._at(G.POST)
	City._say("вышел в ворота к вдове", _walk([Vector2(47.5, 33.0), Vector2(47.5, 30.0), Vector2(47.6, 24.0), G.WIDOW_AT + Vector2(-1.2, 0.3)]) or G.q["done"] > 0.0, _hero())
	City._say("сценка кончилась", T._until(func(): return g.Stage.on.is_empty(), 60.0), g.Stage.on.get("i", -1))
	City._say("задание сделано", G.done(g) and not G.waiting(g), "")
	# награда: богатый берёт по высокой цене, непомерную не берёт
	var lot := {"shop": g.Shop.fresh(), "cell": "bazaar", "id": "t"}
	lot["shop"]["goods"] = [{"id": "kumgan", "day": 0, "hot": false}, {"id": "suzani", "day": 0, "hot": false, "cost": 99999}]
	var till := int(lot["shop"]["till"])
	var usual: int = load("res://shop.gd").usual(g, lot, lot["shop"]["goods"][0])
	var said: String = G.bring(g, lot)
	City._say("богатый купил по высокой цене", said != "" and int(lot["shop"]["till"]) - till > usual and lot["shop"]["goods"].size() == 1, [said, int(lot["shop"]["till"]) - till, usual])
	City._say("непомерную цену не платит", G.bring(g, lot) == "", "")
	g.story["scenes"].erase("gilam")
	City._say("старое сохранение: предложат", G.waiting(g), "")
	return "ONLY gilam ok=%s bad=%s" % [str(City.bad.is_empty()), ", ".join(City.bad)]
