extends RefCounted
# Побочка «книга смотрителя»: --scn --district=city --only=kitob_test
const City := preload("res://tools/city_test.gd")
const T := preload("res://tools/mahalla_test.gd")
const TS := 48.0
static var g


static func _G():
	return g.Kitob


static func _man(k := "hero") -> Dictionary:
	return g.Stage.on["men"][k]


static func _at(k := "hero") -> Vector2:
	return _G()._tile(_man(k)["pos"])


static func _walk(to: Vector2, sneak := false) -> bool:
	for n in 900:
		if (to - _at()).length() < 0.25:
			break
		g.inp["move"] = (to - _at()).normalized()
		g.inp["sneak"] = sneak
		T._frame()
	g.inp["move"] = Vector2.ZERO
	g.inp["sneak"] = false
	T._frame()
	return (to - _at()).length() <= 0.4


# честный проход: держаться позади на 4–6 плиток, при оглядке стоять за укрытием
static func _follow(limit: float) -> Array:
	var G = _G()
	var trail := [_at("man")]
	var top := 0.0
	var k := 0
	for n in int(limit * 60.0):
		if G.q["state"] == "read" or G.q["caught"] > 0:
			break
		var man := _at("man")
		if man.distance_to(trail[-1]) > 0.5:
			trail.append(man)
		var me := _at()
		var move := Vector2.ZERO
		var goal: Vector2 = trail[k]
		if me.distance_to(goal) < 0.4 and k < trail.size() - 1:
			k += 1
			goal = trail[k]
		var hide: Vector2 = Vector2.INF
		if G.q["state"] != "walk":
			for c: Array in G.COVERS:
				if me.distance_to(c[1]) < 5.0:
					hide = c[1]
		if hide != Vector2.INF:
			var spot: Vector2 = hide + Vector2(0.95, 0.1)
			if not G.covered(me) and me.distance_to(spot) > 0.15:
				move = (spot - me).normalized()
		elif me.distance_to(man) > (9.7 if int(G.q["i"]) in G.STOPS else 5.0):
			move = (goal - me).normalized()
		g.inp["move"] = move
		g.inp["sneak"] = false
		T._frame()
		top = maxf(top, G.q["sus"])
	g.inp["move"] = Vector2.ZERO
	return [G.q["state"], G.q["caught"], top, G.q["why"], _at(), _at("man")]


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
	City._fresh("gur")
	g.tutor.finish(g)
	g.enemies = g.enemies.filter(func(e): return e.type == "merchant" or e.job.has("dweller"))
	g.clock = g.NIGHT_START + 30.0
	g.hero.pos = G.spot(g) + Vector2(0, 160)
	City._say("ночью смотритель не зовёт", not T._until(func(): return not g.Stage.on.is_empty(), 6.0), g.Stage.on.get("id", ""))
	City._say("в целях есть книга", g.Goals.left(g).any(func(o): return o["id"] == "kitob"), "")
	g.clock = 200.0
	g.hero.pos = G.spot(g) + Vector2(0, 160)
	City._say("днём смотритель зовёт", T._until(func(): return not g.Stage.on.is_empty(), 12.0) and g.Stage.on["id"] == "kitob", g.Stage.on.get("id", ""))
	City._say("задание началось", T._until(T._playing, 60.0), g.Stage.on.get("i", -1))
	var off: Vector2 = g.town.cell_off("gur")
	var wall := []
	for r: Rect2 in G.AREA:
		for i in int(r.size.x / 0.4) + 2:
			for j in int(r.size.y / 0.4) + 2:
				var p := Vector2(minf(r.position.x + i * 0.4, r.end.x - 0.01), minf(r.position.y + j * 0.4, r.end.y - 0.01))
				var t: Vector2i = g.lvl.tile_of((p + off) * TS)
				if not g.lvl.is_floor(t.x, t.y) and wall.size() < 6:
					wall.append(p.snapped(Vector2(0.1, 0.1)))
	City._say("ходить можно только по полу", wall.is_empty(), wall)
	wall = []
	for i in G.PATH.size() - 1:
		for n in 40:
			var p: Vector2 = (G.PATH[i] as Vector2).lerp(G.PATH[i + 1], n / 40.0)
			var t: Vector2i = g.lvl.tile_of((p + off) * TS)
			if not g.lvl.is_floor(t.x, t.y) and wall.size() < 6:
				wall.append(p.snapped(Vector2(0.1, 0.1)))
	City._say("путь незнакомца по полу", wall.is_empty(), wall)
	# бежать впритык: заметит
	for n in 600:
		if G.q["caught"] > 0:
			break
		g.inp["move"] = (_at("man") - _at()).normalized()
		T._frame()
	g.inp["move"] = Vector2.ZERO
	City._say("топать впритык нельзя", G.q["caught"] == 1 and G.q["why"] == "step", [G.q["caught"], G.q["why"]])
	T._until(func(): return G.q["fear"] == 0.0, 4.0)
	City._say("заново с начала", G.q["check"] == 0 and _at().distance_to(G.BACK[0]) < 0.2 and _at("man").distance_to(G.PATH[0]) < 0.2, [_at(), _at("man")])
	# стоять на месте: потеряешь
	T._until(func(): return G.q["caught"] > 1, 40.0)
	City._say("отстал: потерял", G.q["why"] == "far" or G.q["why"] == "seen", [G.q["why"], _at(), _at("man")])
	T._until(func(): return G.q["fear"] == 0.0, 4.0)
	G.q["caught"] = 0
	var res := _follow(90.0)
	City._say("тихо дошёл до конца", res[0] == "read" and res[1] == 0, res)
	City._say("прошёл все оглядки", G.q["check"] == 3, G.q["check"])
	# подход спереди не даёт взять
	_walk(G.PATH[-1] + Vector2(3.0, 1.0), true)
	City._say("подкрался сзади", _walk(G.PATH[-1] + Vector2(0.95, 0.0), true) and G.can_grab(g.Stage.on) and G.q["caught"] == 0, [_at(), _at("man"), G.q["sus"], G.q["caught"]])
	G.demo_hold = true
	for n in 120:
		T._frame()
	G.demo_hold = false
	City._say("книга у вора", G.q["got"], G.q["tug"])
	City._say("сценка кончилась", T._until(func(): return g.Stage.on.is_empty(), 60.0), g.Stage.on.get("i", -1))
	City._say("задание сделано", G.done(g) and not G.waiting(g) and g.story.get("hod", false), g.story.get("hod", false))
	City._say("факел вернулся", g.hero.torch != 0 or G.q["had"] == 0, [g.hero.torch, G.q["had"]])
	City._say("ход сохраняется", g._story_kept().get("hod", false), "")
	# тайный ход: у выхода из логова и обратно люк в квартале мастеров
	g.den.secret = true
	g.Kitob.arrive(g)
	var c: Vector2i = g.lvl.tile_of(g.hero.pos)
	City._say("вышел в квартале мастеров", g.hero.pos.distance_to((g.town.cell_off("craft") + Vector2(24.0, 40.2)) * TS) < 2.0 * TS and g.lvl.is_floor(c.x, c.y), [g.hero.pos / TS, c])
	g.den.secret = false
	# после перезапуска игры ход и прочие новые отметки не забываются
	var keep := {"hod": true, "akmal": "herd", "lavka_door": 3, "mozaika_fame": true, "nigora_down": true}
	g.story.merge(keep, true)
	g._save()
	for k in keep:
		g.story.erase(k)
	g._load_save()
	City._say("отметки переживают перезапуск", keep.keys().all(func(k): return g.story.has(k)), g.story.keys())
	return "ONLY kitob ok=%s bad=%s" % [str(City.bad.is_empty()), ", ".join(City.bad)]
