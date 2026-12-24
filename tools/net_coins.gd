extends RefCounted
# Горсть монет вдвоём (sochki.gd): гость бросает на Базаре, хозяин видит монеты и толпу гостя,
# а стражник, которого ведёт хозяин, вязнет в этой толпе. Часть coins в tools/net_test.gd.
var t
var g


func _init(test) -> void:
	t = test
	g = test.g


func _come(x: float) -> void:
	t._jump_to("bazaar", x, 31.0)
	for e in g.town.people_all.filter(func(q): return not g._is_civ(q) and q.pos.distance_to(g.hero.pos) < 2600.0):
		e.stun = 999.0            # своя стража Базара стоит: смотрим на одного


func host() -> void:
	_come(29.0)
	var S = g.Sochki
	t._ok("рядом", await t._until(func(): return g.net.seen_by(g) and g.net.ghost.pos.distance_to(g.hero.pos) < 700.0, 20.0))
	t._ok("монеты друга", await t._until(func(): return S.heaps.size() == 1 and not S.heaps[0]["mine"], 20.0))
	if S.heaps.is_empty():
		return
	var q: Dictionary = S.heaps[0]
	print("NET_HEAP ", (q["pos"] as Vector2).round())
	t._ok("толпа друга", await t._until(func(): return S.here(g, q) >= S.FEW, 8.0), [S.here(g, q), g.net.life.cast.size()])
	var e = g._enemy("guard", 0.0, 0.0, [])
	e.pos = q["pos"] + Vector2(60, 0)
	t._ok("стража вязнет", S.mud(g, e) == S.MUD)
	e.pos = q["pos"] + Vector2(400, 0)
	e.stun = 999.0
	var seen := {}
	for w in g.floaters: seen[w["text"]] = true
	t._ok("слова слышно", seen.size() > 0, seen.keys())
	t._ok("монеты подбирают", await t._until(func(): return q["coins"].filter(func(c): return c["taken"]).size() >= 5, 12.0), q["coins"].filter(func(c): return c["taken"]).size())
	t._ok("всё убрано", await t._until(func(): return S.heaps.is_empty(), 25.0))
	await t._wait(0.5)


func guest() -> void:
	var S = g.Sochki
	await t._wait(1.0)
	_come(38.0)
	t._ok("рядом", await t._until(func(): return g.net.seen_by(g) and g.net.ghost.pos.distance_to(g.hero.pos) < 700.0, 20.0))
	await t._wait(1.5)
	# прохожие уже могли разойтись: троих ставим рядом
	for k in 5:
		var e = g._civ("citizen", ["elder", "citizen", "citizen_w"][k % 3], g.hero.pos + Vector2.from_angle(k * 1.25) * 120.0)
		e.state = "idle"
		e.cyc = 60.0
	g.hero.coins = 30
	g.inp["aim"] = g.hero.pos + Vector2(-190, 0)
	t._ok("бросил", S.throw(g) and g.hero.coins == 20, [g.msgs, S._who(g, g.hero.pos).size(), g._clock_is_day(), g.hero.coins])
	if S.heaps.is_empty():
		return
	print("NET_HEAP ", (S.heaps[0]["pos"] as Vector2).round())
	t._ok("всё подобрали", await t._until(func(): return S.heaps.is_empty(), 30.0))
	await t._wait(3.0)
