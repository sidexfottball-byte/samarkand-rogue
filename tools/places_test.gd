extends RefCounted
# Проверка своей фишки каждого места: --scn --only=places_test --place=gur
# Без --place проверяет все места подряд.
const City := preload("res://tools/city_test.gd")
const TS := 48.0
const ALL := ["gur", "bibi", "observatory", "craft", "rich", "slums", "village", "oldgrave", "bazaar"]
static var g


static func run(game) -> String:
	g = game
	City.g = game
	City.bad = []
	var day0: int = g.day_n
	var list: Array = ALL
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--place="):
			list = [a.substr(8)]
	g.clock = g.NIGHT_START
	for id in list:
		_open(id)
		call_place(id)
	g.god = false
	g.day_n = day0
	g.city_on = false
	g._new_run()
	return "place %s ok=%s bad=%s" % [",".join(list), City.bad.is_empty(), str(City.bad)]


static func call_place(id: String) -> void:
	match id:
		"gur": _gur()
		"bibi": _bibi()
		"observatory": _observatory()
		"craft": _craft()
		"rich": _rich()
		"slums": _slums()
		"village": _village()
		"oldgrave": _oldgrave()
		"bazaar": _bazaar()
		_: _ok("unknown_" + id, false)


# ---------- помощники ----------

static func _ok(name: String, ok: bool, more = "") -> void:
	City._say(name, ok, more)


static func _open(id: String) -> void:
	City._fresh(id)
	g.god = false


static func _at(id: String, v: Vector2) -> Vector2:
	return (g.town.cell_off(id) + v) * TS


# поставить вора; стражу рядом убрать, чтобы не мешала
static func _go(id: String, v: Vector2, alone := true) -> void:
	City._put(_at(id, v))
	g.hero.inv_t = 0.0
	if alone:
		for e in g.enemies:
			if not e.job.has("run") and not g._is_civ(e):
				e.gone = true
		g.enemies = g.enemies.filter(func(e): return not e.gone)


static func _all(id: String, name: String) -> Array:
	return g.town.cell_of(id)["props"].filter(func(p): return p["name"] == name)


static func _haz(id: String, type: String) -> Array:
	return g.town.cell_of(id)["props"].filter(func(p): return p.has("haz") and p["haz"]["type"] == type)


static func _room() -> String:
	var t: Vector2i = g.lvl.tile_of(g.hero.pos)
	return g.lvl.room_name_at(t.x, t.y)


static func _free_spot() -> bool:
	return not g._blocked(g.hero.pos, 13.0)


# ---------- места ----------

static func _gur() -> void:
	var men := _all("gur", "stone_man")
	_ok("men", men.size() == 4, men.size())
	_go("gur", Vector2(10.5, 37.2))
	City._tick(60)
	_ok("asleep", men.all(func(p): return p["wake"] == 0.0 and p["pos"] == p["home"]))
	g._open_chest(City._find("gur", "keychest", "kind"))
	_ok("cup", g.trophies == g.GOAL_VALUE["gur"], g.trophies)
	# спиной к воину он идёт, лицом к нему стоит
	g.hero.face = PI / 2.0
	City._tick(90)
	var top: Dictionary = men[2]
	_ok("walks", top["pos"].distance_to(top["home"]) > 20.0, top["pos"].distance_to(top["home"]))
	g.hero.inv_t = 9.0
	g.hero.face = (top["pos"] - g.hero.pos).angle()
	var was: Vector2 = top["pos"]
	City._tick(50)
	_ok("frozen", top["pos"] == was, top["pos"].distance_to(was))
	# догнал — ударил
	g.hero.inv_t = 0.0
	var hp: int = g.hero.hp
	for i in 400:
		g.hero.face = PI / 2.0
		City._tick()
		if g.hero.hp < hp:
			break
	_ok("hits", g.hero.hp < hp, g.hero.hp)
	# поднялся по верёвке — воины вернулись
	var rope := City._find("gur", "rope")
	City._put(rope["pos"] + Vector2(0, 20))
	g.hero.hp = 5
	g._interact()
	City._tick(5)
	_ok("escaped", _room() == "gr_tomb" and _free_spot() and men.all(func(p): return p["pos"] == p["home"]), _room())
	# решётка жжёт только когда горит
	_open("gur")
	var f: Dictionary = _haz("gur", "fire")[2]
	City._put(f["pos"])
	g.hero.hp = 5
	var burned := -1
	var early := false
	for i in 200:
		g.hero.pos = f["pos"]
		var st: int = g.Tricks.fire_state(g, f["haz"])
		City._tick()
		if g.hero.hp < 5:
			burned = g.Tricks.fire_state(g, f["haz"])
			break
	_ok("fire", burned == 2, burned)


static func _bibi() -> void:
	# канат: туда над айваном, вор цел и стоит на лесах
	_go("bibi", Vector2(16.8, 5.9))
	var tg: Dictionary = g._interact_target()
	_ok("rope_target", tg.get("label", "") == "Скользнуть по канату", tg.get("label", ""))
	g._interact()
	_ok("riding", g.hero.ride != null and g._hero_hidden())
	City._tick(400)
	_ok("across", g.hero.ride == null and _room() == "bb_top" and g.hero.pos.x > _at("bibi", Vector2(46, 0)).x and _free_spot(), g.hero.pos / TS - g.town.cell_off("bibi"))
	# доска: крадучись держит, бегом проваливается внутрь кладовой
	var plank: Dictionary = _haz("bibi", "plank")[0]
	for quiet in [true, false]:
		City._put(plank["pos"] + Vector2(-70, 0))
		for e in g.enemies:
			e.gone = true
		g.enemies = []
		g.inp["move"] = Vector2.RIGHT
		g.inp["sneak"] = quiet
		for i in 60 if quiet else 25:
			City._tick()
			g.inp["move"] = Vector2.RIGHT if quiet or g.hero.pos.x < plank["pos"].x else Vector2.ZERO
			g.inp["sneak"] = quiet
		if quiet:
			_ok("plank_holds", not plank["haz"]["down"] and plank["haz"]["t"] < 0.0, plank["haz"])
	City._still()
	City._tick(30)
	_ok("plank_breaks", plank["haz"]["down"] and _room() == "bb_west" and _free_spot(), _room())
	# груз убивает того, кто под ним, и того же вора бьёт, а стоящего в стороне нет
	_go("bibi", Vector2(20.2, 25.4))
	g.hero.hp = 5
	var load: Dictionary = _all("bibi", "load")[0]
	var under = g._enemy("guard", load["pos"].x / TS, load["pos"].y / TS, [])
	tg = g._interact_target()
	_ok("winch", tg.get("label", "") == "Отпустить груз", tg.get("label", ""))
	g._interact()
	City._tick(60)
	_ok("dropped", load["down"] and under.dead and g.hero.hp == 5, [load["high"], under.dead, g.hero.hp])


static func _observatory() -> void:
	var plate: Dictionary = _all("observatory", "star_plate")[0]
	var K = preload("res://observ.gd")
	_go("observatory", K.STARS[0])
	# мимо линии звёзды гаснут
	City._tick(2)
	_ok("first", plate["last"] == 0 and plate["list"][0]["lit"], plate["last"])
	City._put(_at("observatory", K.STARS[3]))
	City._tick(2)
	_ok("reset", not plate["list"][0]["lit"] and plate["last"] == -1, plate["last"])
	# с другого конца, ногами
	for k in [6, 5, 4, 3, 2, 1, 0]:
		City._put(_at("observatory", K.STARS[k]))
		g.hero.inv_t = 9.0
		City._tick(2)
	_ok("seven", plate["open"], plate["last"])
	City._put(plate["pos"] + Vector2(0, 30))
	for e in g.enemies:
		e.gone = true
	g.enemies = []
	var tg: Dictionary = g._interact_target()
	_ok("scroll_target", tg.get("obj", {}).get("good", "") == "chertej", tg.get("label", ""))
	g._interact()
	City._tick(60)
	_ok("scroll", g.hero.bag.size() == 1 and g.hero.bag[0]["id"] == "chertej", g.hero.bag)
	# между звёздами по прямой пройти можно
	for k in 6:
		_ok("star_path", not g.town.path(_at("observatory", K.STARS[k]), _at("observatory", K.STARS[k + 1])).is_empty(), k)
	# шар сбивает с ног
	var ball: Dictionary = _haz("observatory", "ball")[0]
	City._put((ball["haz"]["a"] + ball["haz"]["b"]) * 0.5)
	g.hero.hp = 5
	g.hero.inv_t = 0.0
	g.enemies = []
	City._tick(260)
	_ok("ball", g.hero.hp < 5 and _free_spot(), g.hero.hp)


# идти из точки в точку: быстро или крадучись
static func _walk(from: Vector2, to: Vector2, quiet: bool, n := 60) -> void:
	City._put(from)
	g.enemies = []
	for i in n:
		if g.hero.pos.distance_to(to) < 8.0:
			break
		g.inp["move"] = (to - g.hero.pos).normalized()
		g.inp["sneak"] = quiet
		City._tick()
	City._still()
	g.inp["sneak"] = false


static func _craft() -> void:
	var gate: Dictionary = _all("craft", "sluice")[0]
	_go("craft", Vector2(24.0, 33.4))
	City._tick(3)
	_ok("roar", g.hero.hush < 0.2 and g._quiet_k() < 0.2, g.hero.hush)
	var tg: Dictionary = g._interact_target()
	_ok("lever", tg.get("label", "") == "Закрыть шлюз", tg.get("label", ""))
	g._interact()
	City._tick(15)
	_ok("silence", not gate["open"] and g.hero.hush == 1.0, g.hero.hush)
	City._put(gate["box"]["pos"] + Vector2(0, 34))
	City._tick(15)
	_ok("niche", g._interact_target().get("obj") == gate["box"] and _free_spot(), g._interact_target().get("label", ""))
	turn_gate(gate)
	City._tick(15)
	_ok("niche_shut", g._interact_target().get("obj") != gate["box"])
	# угли жгут, но к казне есть холодный проход
	var hot := _haz("craft", "coals")
	_ok("coals", hot.size() == 3, hot.size())
	g.hero.hp = 5
	_walk(hot[1]["pos"] + Vector2(-80, 0), hot[1]["pos"], false)
	_ok("burn", g.hero.hp < 5, g.hero.hp)
	var goal := City._find("craft", "keychest", "kind")
	var safe := false
	for a in 24:
		var q: Vector2 = goal["pos"] + Vector2.from_angle(a * TAU / 24.0) * 60.0
		if not g._blocked(q, 13.0) and hot.all(func(c): return c["pos"].distance_to(q) > 40.0):
			safe = true
	_ok("safe_way", safe)


static func turn_gate(gate: Dictionary) -> void:
	preload("res://craft.gd").turn(g, gate)


static func _rich() -> void:
	var pots := _all("rich", "blue_pot")
	var real := pots.filter(func(p): return p["real"])
	_ok("pots", pots.size() == 5 and real.size() == 1, pots.size())
	# бек сам приходит к своему кувшину
	_go("rich", Vector2(26.6, 39.4))
	var b = null
	for e in g.town.people_all:
		if e.job.get("step", "") == "sit" and e.job.has("pot"):
			b = e
	_ok("bek", b != null)
	if b == null:
		return
	b.job["wait"] = 0.1
	var came := false
	for i in 1500:
		g.hero.inv_t = 9.0
		City._tick()
		if b.job["step"] == "look":
			came = true
			break
	_ok("shows", came and b.pos.distance_to(real[0]["pos"]) < 60.0, [b.job["step"], b.pos.distance_to(real[0]["pos"])])
	var home := false
	for i in 1800:
		City._tick()
		if b.job["step"] == "sit":
			home = true
			break
	_ok("goes_back", home, b.job["step"])
	var c0: int = g.hero.coins
	for p in pots:
		City._put(p["pos"] + Vector2(0, 34))
		_ok("pot_reach", _free_spot() and g._interact_target().get("obj") == p, p["pos"] / TS - g.town.cell_off("rich"))
		preload("res://rich.gd").look(g, p)
	_ok("gold", g.hero.coins == c0 + 130, g.hero.coins - c0)
	# павлин молчит, если красться
	var bird: Dictionary = _all("rich", "peacock")[0]
	_walk(bird["pos"] + Vector2(-90, 30), bird["pos"] + Vector2(-60, 40), true, 40)
	_ok("bird_calm", bird["cry"] == 0.0, bird["cry"])
	_walk(bird["pos"] + Vector2(-90, 30), bird["pos"] + Vector2(60, 40), false, 20)
	_ok("bird_cries", bird["cry"] > 0.0, bird["cry"])


static func _slums() -> void:
	var bowl: Dictionary = g.town_slums
	_go("slums", Vector2(30.0, 22.4), false)
	_ok("gang", bowl["men"].size() == 6, bowl["men"].size())
	City._tick(5)
	_ok("truce", bowl["asked"] and bowl["men"][2].job.has("paid"))
	City._put(_at("slums", Vector2(37.0, 11.0)))
	City._tick(5)
	_ok("no_truce", not bowl["men"][2].job.has("paid"))
	City._put(_at("slums", Vector2(30.0, 22.4)))
	City._tick(5)
	for q in bowl["all"]:
		_ok("bowl_free", not g.town.path(g.hero.pos, q["pos"]).is_empty(), q["pos"])
	g.hero.coins = 5
	preload("res://slums.gd").pay(g, bowl)
	_ok("poor", bowl["kind"] == "use" and g.hero.coins == 5)
	g.hero.coins = 50
	_ok("bowl_target", g._interact_target().get("obj") == bowl, g._interact_target().get("label", ""))
	g._interact()
	_ok("paid", g.hero.coins == 30 and bowl["men"].all(func(e): return e.job.has("paid")), g.hero.coins)
	# разбойник смотрит в упор и не трогает
	var man = bowl["men"][2]
	City._put(man.pos + Vector2(60, 0))
	man.face = 0.0
	g.hero.hp = 5
	City._tick(120)
	_ok("peace", man.state != "chase" and g.hero.hp == 5, man.state)
	# по крышам туда и обратно
	for p in _all("slums", "ladder").filter(func(q): return q.has("road")):
		City._put(p["pos"] + Vector2(0, 24))
		_ok("ladder_reach", _free_spot() and g._interact_target().get("obj") == p, p["pos"] / TS - g.town.cell_off("slums"))
		p["use"].call(g, p)
		_ok("on_roof", g.hero.ride != null)
		City._tick(300)
		_ok("landed", g.hero.ride == null and _free_spot() and g.hero.pos.distance_to(p["road"][-1]) < 30.0, g.hero.pos / TS - g.town.cell_off("slums"))
	# верёвка гремит только на бегу
	var w: Dictionary = _haz("slums", "wire")[0]
	for quiet in [true, false]:
		_walk(w["pos"] + Vector2(0, -60), w["pos"] + Vector2(0, 60), quiet, 90)
		_ok("wire_%s" % quiet, (w["haz"]["t"] > 0.0) != quiet, w["haz"]["t"])
	# забрал общак — уговор кончился
	_go("slums", Vector2(9.0, 7.6), false)
	bowl["pot"]["taken"] = true
	City._put(bowl["pos"])
	City._tick(20)
	_ok("mad", bowl["mad"] and not bowl["men"].any(func(e): return e.job.has("paid")))


static func _village() -> void:
	var V = preload("res://village.gd")
	_go("village", Vector2(47.5, 34.0))
	var sheep: Array = V.flock(g)
	_ok("flock", sheep.size() == 8, sheep.size())
	var head: Dictionary = sheep[0]["head"]
	var bad := []
	var d := 0.0
	while d < head["long"]:
		if g._blocked(V.along(head, d), 8.0):
			bad.append((V.along(head, d) / TS - g.town.cell_off("village")).snappedf(0.1))
		d += 24.0
	_ok("ring_free", bad.is_empty(), bad)
	# пригнулся среди овец — стражник перед носом не видит; выпрямился — видит
	City._put(sheep[3]["pos"])
	var e = g._enemy("guard", sheep[3]["pos"].x / TS + 1.5, sheep[3]["pos"].y / TS, [], PI)
	g.inp["sneak"] = true
	for i in 90:
		g.hero.pos = sheep[3]["pos"]
		City._tick()
		g.inp["sneak"] = true
	_ok("hidden", g.hero.crowd and g._vision(e) == 0.0 and e.state != "chase", e.state)
	g.inp["sneak"] = false
	City._tick(2)
	_ok("seen", not g.hero.crowd and g._vision(e) > 0.0, g._vision(e))
	# отара заходит во двор старосты
	e.gone = true
	var into := false
	for i in 5400:
		City._put(sheep[3]["pos"]) if i % 60 == 0 else null
		g.enemies = []
		g.hero.inv_t = 9.0
		g.hero.hp = 5
		City._tick()
		if _room() == "vl_yard3":
			into = true
			break
	_ok("into_yard", into, sheep[3]["pos"] / TS - g.town.cell_off("village"))
	var r: Dictionary = _haz("village", "rake")[1]
	_walk(r["pos"] + Vector2(-60, 0), r["pos"], true, 60)
	_ok("rake_quiet", r["haz"]["t"] == 0.0)
	_walk(r["pos"] + Vector2(-60, 0), r["pos"] + Vector2(20, 0), false, 40)
	_ok("rake", r["haz"]["t"] > 0.0, r["haz"]["t"])


static func _oldgrave() -> void:
	var W = preload("res://grave.gd")
	var p: Dictionary = _all("oldgrave", "wisp")[0]
	_go("oldgrave", W.PATH[0] + Vector2(1.6, 0))
	_ok("night", W.shown(g, p))
	# топот пугает
	_walk(p["pos"] + Vector2(120, 0), p["pos"], false, 20)
	_ok("scared", p["off"] > 0.0 and not W.shown(g, p), p["off"])
	City._put(p["pos"] + Vector2(300, 0))
	City._tick(440)
	_ok("again", W.shown(g, p) and p["i"] == 0)
	# крадёмся следом до конца, ногами
	City._put(p["pos"] + Vector2(90, 0))
	for i in 5000:
		if p["done"]:
			break
		g.enemies = []
		var way: Array = g.lvl.path(g.hero.pos, p["pos"])
		var to: Vector2 = g.lvl.center_of(way[1]) if way.size() > 1 else p["pos"]
		g.inp["move"] = (to - g.hero.pos).normalized() if g.hero.pos.distance_to(p["pos"]) > 60.0 else Vector2.ZERO
		g.inp["sneak"] = true
		g.hero.inv_t = 9.0
		for q in _haz("oldgrave", "pit"):
			if g.hero.pos.distance_to(q["pos"]) < 44.0:
				g.hero.pos += (g.hero.pos - q["pos"]).normalized() * 3.0
		City._tick()
	City._still()
	g.inp["sneak"] = false
	_ok("led", p["done"], [p["i"], g.hero.pos / TS - g.town.cell_off("oldgrave"), p["pos"] / TS - g.town.cell_off("oldgrave"), _room(), g.hero.hp, g.hero.dead, g.mode, p["off"]])
	City._put(p["pos"] + Vector2(0, 20))
	City._tick(15)
	var c0: int = g.hero.coins
	_ok("plate", g._interact_target().get("label", "") == "Приподнять плиту", g._interact_target().get("label", ""))
	g._interact()
	_ok("treasure", g.hero.coins == c0 + W.GOLD, g.hero.coins - c0)
	# ямы ведут вниз, в свободное место
	var rooms := []
	for q in _haz("oldgrave", "pit"):
		_walk(q["pos"] + Vector2(-70, 0), q["pos"], false, 60)
		City._tick(5)
		rooms.append(_room())
		_ok("pit_free", _free_spot(), g.hero.pos / TS - g.town.cell_off("oldgrave"))
	_ok("pits", rooms == ["og_kariz", "og_kariz", "og_cave"], rooms)


static func _bazaar() -> void:
	var B = load("res://bazaar.gd")
	# ночью: в каждый ряд можно дойти от площади
	var from: Vector2i = g.lvl.tile_of(_at("bazaar", Vector2(34.5, 34.6)))
	for v: Vector2 in [Vector2(10.5, 23.4), Vector2(26.0, 6.3), Vector2(45.5, 6.0), Vector2(24.0, 43.6), Vector2(27.4, 48.6), Vector2(36.0, 13.0)]:
		_ok("way", not g.lvl.path(_at("bazaar", Vector2(34.5, 34.6)), _at("bazaar", v)).is_empty(), [from, v])
	# за шёлком стража не видит
	var silk: Dictionary = _all("bazaar", "silk")[1]
	_go("bazaar", silk["pos"] / TS - g.town.cell_off("bazaar") + Vector2(0, -0.3))
	City._tick(3)
	_ok("silk", g.hero.crowd and g._hero_hidden())
	g.hero.pos += Vector2(0, 40)
	City._tick(3)
	_ok("silk_front", not g.hero.crowd)
	# стойка и перец валят стражу
	for q in [["shield_rack", Vector2(0, 60)], ["pepper", Vector2(60, 0)]]:
		var p: Dictionary = _all("bazaar", q[0])[0]
		_go("bazaar", p["pos"] / TS - g.town.cell_off("bazaar") + Vector2(0, 0.8))
		_ok("use_" + q[0], g._interact_target().get("obj") == p, g._interact_target().get("label", ""))
		var e = g._enemy("guard", 0, 0, [])
		e.pos = p["pos"] + q[1]
		p["use"].call(g, p)
		City._tick(4)
		_ok("daze_" + q[0], e.stun > 1.0, e.stun)
		e.gone = true
	# овцы: пробежали круг, сбили стражника и вернулись
	var gate: Dictionary = _all("bazaar", "fence_gate")[0]
	_go("bazaar", Vector2(23.6, 45.0))
	_ok("gate", g._interact_target().get("obj") == gate, g._interact_target().get("label", ""))
	_go("bazaar", Vector2(30.0, 31.0))
	var e = g._enemy("guard", 0, 0, [])
	e.pos = _at("bazaar", Vector2(34.0, 28.8))
	g.god = true
	B.stampede(g, gate)
	var hit := false
	for i in 1500:
		e.state = "patrol"
		City._tick()
		if e.stun > 0.0:
			hit = true
		if hit and gate["kind"] == "use":
			break
	_ok("sheep", hit and gate["kind"] == "use", [hit, gate["kind"]])
	g.god = false
	e.gone = true
	# арба увозит добычу
	var a: Dictionary = _all("bazaar", "arba")[0]
	_go("bazaar", Vector2(27.4, 48.4))
	_ok("arba", g._interact_target().get("obj") == a, g._interact_target().get("label", ""))
	g.hero.coins = 50
	g.hero.bag = [{"id": "atlas", "from": ""}]
	var bank: int = g.bank
	a["use"].call(g, a)
	_ok("sent", g.bank == bank + 72 and g.hero.coins == 0 and g.hero.bag.is_empty(), g.bank - bank)
	g.bank = bank
	# ночью камни под замком, днём у каждого сидит ювелир: в лупу не видит, без лупы кричит
	_ok("locked", _all("bazaar", "chest").filter(func(p): return p.has("k") and p["kind"] == "chest").size() == 3)
	g.clock = 300.0
	_open("bazaar")
	var case: Dictionary = _all("bazaar", "chest").filter(func(p): return p.has("k"))[1]
	var j = case["seller"]
	for eye in [true, false]:
		_go("bazaar", case["pos"] / TS - g.town.cell_off("bazaar") + Vector2(0, 0.9))
		_ok("case", g._interact_target(true).get("obj") == case, g._interact_target(true).get("label", ""))
		j.job["eye"] = eye
		j.job["t"] = 0.0
		j.job["cry"] = 0.0
		g.hero.steal = {"p": case, "t": 0.0, "time": 9.0, "label": ""}
		B.loupe(g, j, 0.02)
		_ok("loupe_%s" % eye, (j.job["cry"] == 0.0) == eye, j.job["cry"])
		g.hero.steal = null
	# сосед без лупы не мешает: у каждого своя витрина
	var other = _all("bazaar", "chest").filter(func(p): return p.has("k"))[0]["seller"]
	other.job["eye"] = false
	other.job["t"] = 0.0
	other.job["cry"] = 0.0
	g.hero.steal = {"p": case, "t": 0.0, "time": 9.0, "label": ""}
	B.loupe(g, other, 0.02)
	g.hero.steal = null
	_ok("neighbour", other.job["cry"] == 0.0)
	_ok("sellers", _all("bazaar", "stall").filter(func(p): return p["kind"] == "trade").size() >= 14, _all("bazaar", "stall").size())
	g.clock = g.NIGHT_START
