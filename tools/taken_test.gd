extends RefCounted
# Одежда с тел: --scn --district=city --only=taken_test
const City := preload("res://tools/city_test.gd")
const DT := 1.0 / 60.0
static var g


static func _ok(n: String, yes: bool, more = "") -> void:
	City._say(n, yes, str(more))


static func _tick(n := 1) -> void:
	for i in n:
		g.time += DT
		g._update_play(DT)
		for k in ["roll", "throw", "interact", "steal2"]:
			g.inp[k] = false


static func run(game) -> String:
	g = game
	City.g = g
	City.bad = []
	_all()
	return "taken ok=%s bad=%s" % [City.bad.is_empty(), " | ".join(City.bad)]


static func _body(style: String, type: String):
	g.enemies.clear()
	g.wanted = false
	var e = g._enemy("guard", 0, 0, [], 0.0)
	e.type = type
	e.style = style
	e.pos = g.hero.pos + Vector2(30, 0)
	g._kill_enemy(e, true)
	e.searched = true
	g.enemies = [e]
	return e


static func _all() -> void:
	City._fresh("registan")
	g.Road.whole = true
	g.tutor.finish(g)
	g.god = true
	var T = g.Taken
	var last := ""
	var n := 0
	for who: String in T.KINDS:
		var e = _body(who, "guard" if T.KINDS[who].has("guard") else "citizen")
		var tg: Dictionary = g._interact_target(true)
		_ok(who + ": подсказка", tg.get("type", "") == "strip" and String(T.KINDS[who]["name"]).to_lower() in String(tg.get("label", "")), tg.get("label", ""))
		g.inp["interact"] = true
		_tick(2)
		_ok(who + ": надел именно его", T.suit(g) == who and g._hero_style().trim_prefix("as_") == who and e.stripped, [T.suit(g), g._hero_style()])
		_ok(who + ": форма только у стражи", g._wearing("uniform") == T.KINDS[who].has("guard"))
		_ok(who + ": прежняя в сумке", last == "" or g.hero.bag.size() == n and g.hero.bag[-1]["id"] == "cl_" + last, g.hero.bag)
		_ok(who + ": товар есть", g.GOODS.has("cl_" + who) and int(g.GOODS["cl_" + who]["price"]) > int(g.GOODS["cl_" + who]["value"]))
		_ok(who + ": второй раз не снять", g._interact_target(true).get("type", "") != "strip")
		last = who
		n += 1
	# из сумки обратно на себя, прежняя уходит в сумку
	var C = g.pause.Carry
	var size: int = g.hero.bag.size()
	for e in g.pause.entries(g):
		if e.get("good", "") == "cl_watch":
			C.quick(g.pause, g, e)
			break
	_ok("надел дозорного из сумки", T.suit(g) == "watch" and g.hero.bag.size() == size and not g.hero.bag.any(func(x): return x["id"] == "cl_watch"))
	# снял и сложил товаром
	_ok("сложил", T.fold(g) and T.suit(g) == "" and g.hero.bag[-1]["id"] == "cl_watch" and not g.Bodies._has_uniform(g))
	_ok("сложил: вор снова в своём", g._hero_style().begins_with("hero"))
	# женщин, детей и главарей не раздевают
	for who in ["citizen_w", "trader_w", "boy", "girl"]:
		_body(who, "citizen")
		_ok(who + ": не раздевают", T.near(g, g.hero.pos).is_empty())
	# разбойник своего не трогает, стража издали тоже
	T.wear(g, "bandit")
	var b = _body("bandit", "guard")
	b.dead = false
	b.gang = true
	_ok("разбойник принял за своего", T.kin(g, b))
	g.hero.burned = true
	_ok("узнали — уже чужой", not T.kin(g, b))
	g.hero.burned = false
	# чужое место и своё
	T.wear(g, "elder")
	_ok("аксакал на Регистане свой", g.Dress.Plain.fits(g, "registan") and not g.Dress.Plain.fits(g, "slums"))
	# сохранение помнит, чья одежда
	g.dress.restore(g, JSON.parse_string(JSON.stringify(g.dress.data())))
	_ok("сохранение", g.dress.coat == "elder", g.dress.coat)
	# в чужой одежде есть каждое движение вора: иначе вместо него мелькнёт прежний нарисованный стражник
	var H = g.Pix.Hero3D
	var none := []
	for who in H.Crowd.HAND:
		if String(who).begins_with("as_"):
			for a in H.Grips.HAND:
				if not H.Crowd.HAND[who].has(a) and not H.Crowd.HAND[who].has(H.LIKE.get(a, "")) and not H.WALKS.has(a):
					none.append("%s/%s" % [who, a])
	_ok("движения в чужой одежде", none.is_empty(), none.slice(0, 5))
	_ok("удар в чужой одежде виден", H.frame("as_guard", "right", "smooth_chop", 12).size() == 3)
