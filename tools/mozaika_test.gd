extends RefCounted
# Побочка «узор мастера»: --scn --district=city --only=mozaika_test
const City := preload("res://tools/city_test.gd")
const T := preload("res://tools/mahalla_test.gd")
const TS := 48.0
static var g


static func _G():
	return g.Mozaika


static func _man() -> Dictionary:
	return g.Stage.on["men"]["hero"]


static func _hero() -> Vector2:
	return _G()._tile(_man()["pos"])


static func _walk(list: Array) -> bool:
	for to: Vector2 in list:
		for n in 700:
			if (to - _hero()).length() < 0.25:
				break
			g.inp["move"] = (to - _hero()).normalized()
			T._frame()
		g.inp["move"] = Vector2.ZERO
		if (to - _hero()).length() > 0.4:
			return false
	return true


static func _press() -> void:
	_G().demo_hold = true
	T._frame()
	for k in 40:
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
	City._fresh("bibi")
	g.tutor.finish(g)
	g.Yard.res["wood"] = 30
	load("res://lavka.gd").own(g)
	g.enemies = g.enemies.filter(func(e): return e.type == "merchant" or e.job.has("dweller"))
	g.clock = g.NIGHT_START + 30.0
	g.hero.pos = G.spot(g) + Vector2(0, 160)
	City._say("ночью мастера нет", not T._until(func(): return not g.Stage.on.is_empty(), 6.0), g.Stage.on.get("id", ""))
	City._say("в целях есть узор", g.Goals.left(g).any(func(o): return o["id"] == "mozaika"), "")
	g.clock = 200.0
	g.hero.pos = G.spot(g) + Vector2(0, 160)
	City._say("днём мастер зовёт", T._until(func(): return not g.Stage.on.is_empty(), 12.0) and g.Stage.on["id"] == "mozaika", g.Stage.on.get("id", ""))
	City._say("задание началось", T._until(T._playing, 60.0), g.Stage.on.get("i", -1))
	var off: Vector2 = g.town.cell_off("bibi")
	var wall := []
	for r: Rect2 in G.AREA:
		for i in int(r.size.x / 0.4) + 2:
			for j in int(r.size.y / 0.4) + 2:
				var p := Vector2(minf(r.position.x + i * 0.4, r.end.x - 0.01), minf(r.position.y + j * 0.4, r.end.y - 0.01))
				var t: Vector2i = g.lvl.tile_of((p + off) * TS)
				if not g.lvl.is_floor(t.x, t.y) and wall.size() < 6:
					wall.append(p.snapped(Vector2(0.1, 0.1)))
	City._say("ходить можно только по полу", wall.is_empty(), wall)
	_walk([G.TABLE + Vector2(0, 1.2)])
	_press()
	City._say("без плиток стол не открыть", G.q["board"].is_empty() and not G.q["say"].is_empty(), G.q["got"])
	# четыре во дворе
	for i in 4:
		City._say("дошёл до изразца %d" % i, _walk([G.TILES[i][1]]), _hero())
		_press()
	City._say("четыре во дворе", G.q["got"].size() == 4, G.q["got"])
	# двое лесов: залезть, пройти доски, слезть
	for k in 2:
		City._say("к лестнице %d" % k, _walk([Vector2(G.ladder_x(k), G.SCAF[k].y + 0.45)]), _hero())
		_press()
		T._until(func(): return G.q["climb"].is_empty(), 4.0)
		City._say("наверху %d" % k, G.q["up"] == k and _man()["z"] == G.HIGH, [G.q["up"], _man().get("z", 0.0)])
		for i in range(4, 9):
			if int(G.TILES[i][0]) == k:
				_walk([Vector2(G.TILES[i][1].x, G.SCAF[k].y + 0.05)])
				_press()
		_walk([Vector2(G.SCAF[k].x + 9.0, G.SCAF[k].y + 0.05)])
		City._say("с досок не упасть %d" % k, _hero().x <= G.SCAF[k].x + G.HALF and G.q["up"] == k, _hero())
		_walk([Vector2(G.ladder_x(k), G.SCAF[k].y + 0.05)])
		_press()
		T._until(func(): return G.q["climb"].is_empty(), 4.0)
		City._say("слез %d" % k, G.q["up"] == -1 and _man()["z"] == 0.0, [G.q["up"], _hero()])
	City._say("все девять", G.q["got"].size() == 9, G.q["got"])
	City._say("к столу", _walk([Vector2(32.0, 24.0), G.TABLE + Vector2(0, 1.1)]), _hero())
	_press()
	City._say("поле открылось перемешанным", not G.q["board"].is_empty() and not G.solved(G.q["board"]), G.q["board"])
	# собираем честно: только курсором, E и R
	var moves := 0
	for j in 9:
		if G.q["board"].is_empty() or G.q["won"] > 0.0:
			break
		if G.fits(G.q["board"][j][0], G.q["board"][j][1], j):
			continue
		var from := -1
		var rot := 0
		for k in range(j, 9):
			for r in 4:
				if from < 0 and G.fits(G.q["board"][k][0], (int(G.q["board"][k][1]) + r) % 4, j):
					from = k
					rot = r
		if from < 0:
			City._say("место %d не заполнить" % j, false, G.q["board"])
			break
		if from != j:
			_cursor(from)
			_press1()
			_cursor(j)
			_press1()
		_cursor(j)
		for r in rot:
			if G.q["won"] > 0.0:
				break
			G.demo_turn = true
			T._frame()
			T._frame()
		moves += 1
	City._say("узор сошёлся", G.q["won"] > 0.0 or G.q["done"] > 0.0 or G.q["board"].is_empty(), [moves, G.q["board"]])
	var lot: Dictionary = {}
	var flow := {}
	for x: Dictionary in g.Yard.own(g):
		flow[x["id"]] = load("res://shop.gd").gap(g, x)
	City._say("сценка кончилась", T._until(func(): return g.Stage.on.is_empty(), 60.0), g.Stage.on.get("i", -1))
	City._say("задание сделано", G.done(g) and not G.waiting(g), "")
	var own: Array = g.Yard.own(g)
	if own.is_empty():
		City._say("лавки ещё нет: слава подождёт", not g.story.get("mozaika_fame", false), "")
	else:
		City._say("слава один раз", g.story.get("mozaika_fame", false), "")
		City._say("покупателей не прибавилось", is_equal_approx(load("res://shop.gd").gap(g, own[0]), flow.get(own[0]["id"], -1.0)), [load("res://shop.gd").gap(g, own[0]), flow])
		var rep := float(own[0]["shop"]["rep"])
		G.fame(g)
		City._say("второй раз не растёт", float(own[0]["shop"]["rep"]) == rep, rep)
	g.story["scenes"].erase("mozaika")
	City._say("старое сохранение: предложат", G.waiting(g), "")
	return "ONLY mozaika ok=%s bad=%s" % [str(City.bad.is_empty()), ", ".join(City.bad)]


static func _cursor(to: int) -> void:
	for n in 6:
		var at: int = _G().q["cur"]
		if at == to:
			return
		_G().demo_step = Vector2i(signi(to % 3 - at % 3), 0) if to % 3 != at % 3 else Vector2i(0, signi(to / 3 - at / 3))
		T._frame()


static func _press1() -> void:
	_G().demo_hold = true
	T._frame()
	T._frame()
