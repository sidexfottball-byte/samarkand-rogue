extends RefCounted
# Ход под городом вдвоём (under.gd). Часть under в tools/net_test.gd. У хозяина рельсы открыты, у гостя нет.
# Хозяин едет от развилки к мастерам: гость видит его на рельсах, и ход открывается и ему. Потом гость едет следом.
var t                    # сам net_test.gd
var g
var U


func _init(test) -> void:
	t = test
	g = test.g
	U = g.Under


func _seen() -> bool:
	return U.on(g) and g.net.seen_by(g)


func _rail() -> float:
	return g.Vaults.at(g, 0, U.RAIL + 0.5).y


func host() -> void:
	U.open = {"home": true, "craft": true}
	U.enter_at(g, "bazaar", "bazaar")
	t._ok("вместе под землёй", await t._until(_seen, 20.0))
	await t._wait(1.5)
	U.sit(g)
	U.roll(g, 2)
	t._ok("доехал", await t._until(func(): return not U.riding(g), 15.0))
	t._ok("друг приехал следом", await t._until(func(): return _seen() and g.net.ghost.pos.distance_to(g.hero.pos) < 260.0, 25.0))
	await t._wait(1.0)


func guest() -> void:
	U.open = {}
	await t._wait(0.8)
	U.enter_at(g, "bazaar", "bazaar")
	t._ok("вместе под землёй", await t._until(_seen, 20.0))
	t._ok("ход закрыт", not U.open.has("craft"))
	var fast := [0.0, 0.0]
	t._ok("друг проехал мимо, ход открылся", await t._until(func():
		if _seen() and absf(g.net.ghost.pos.y - _rail()) < 3.0:
			fast[0] = g.net.ghost.pos.x - fast[1] if fast[1] > 0.0 else 0.0
			fast[1] = g.net.ghost.pos.x
		return U.open.has("craft"), 20.0), fast)
	await t._until(func(): return U._spot(g, g.Vaults.run["cart"]).x > 0.0 and g.net.ghost.pos.x > U._spot(g, g.Vaults.run["cart"]).x + 3000.0, 12.0)
	U.sit(g)
	U.roll(g, 2)
	t._ok("поехал следом", await t._until(func(): return not U.riding(g) and g.Vaults.run["cart"]["n"] == 2, 15.0))
	await t._wait(2.5)


# ---- все остальные ходы: друг дёрнул рычаг в конце, второй в это время на улице, в логове, в другом ходе или рядом. Потом едет следом
const WHERE := ["street", "lair", "other", "beside"]


func ways_host() -> void:
	U.open = {}
	var k := 0
	for key in U.MAPS:
		if key == "bazaar":
			continue
		var tail: String = U.tail_of(key)
		# ждём, пока друг встанет на своё место
		t._ok("друг готов %s" % key, await t._until(func(): return _place() == {"other": "under", "beside": "under"}.get(WHERE[k % 4], WHERE[k % 4]), 40.0), _place())
		U.enter_at(g, key, U.first_of(key))
		await t._wait(0.3)
		g.hero.pos = g.Vaults.at(g, g.Vaults.starts(key)[-1] + 5.6, 5.3)
		await t._wait(0.3)
		var goal: Dictionary = g._interact_target(true).get("obj", {})
		t._ok("рычаг %s" % key, goal.get("name", "") == "under_lever", goal.get("name", ""))
		g._interact()
		t._ok("открыл %s" % key, U.open.has(tail))
		# хозяин ждёт у рельсов в конце: друг должен приехать к нему
		await t._until(func(): return g.Vaults.run["cart"]["to"] < 0, 8.0)
		g.hero.pos = g.Vaults.at(g, U.stops(key)[-1] + 1.5, 13.4)
		t._ok("друг приехал следом %s" % key, await t._until(func(): return _seen() and g.net.ghost.pos.distance_to(g.hero.pos) < 300.0, 25.0))
		await t._wait(0.6)
		g.houses.leave(g, Vector2.INF, true)
		k += 1


# где друг по его позе
func _place() -> String:
	var at: Dictionary = g.net.ghost_at
	match int(at.get("place", -1)):
		g.net.Place.STREET: return "street"
		g.net.Place.LAIR: return "lair"
		g.net.Place.HOUSE: return "under"
	return "?"


func ways_guest() -> void:
	U.open = {}
	var k := 0
	for key in U.MAPS:
		if key == "bazaar":
			continue
		var tail: String = U.tail_of(key)
		var where: String = WHERE[k % 4]
		if g.houses.on:
			g.houses.leave(g, Vector2.INF, true)
		if g.mode == "lair" and where != "lair":
			g.den.leaving = 0.0
			await t._until(func(): return g.mode == "play", 10.0)
		match where:
			"lair":
				g.go_home(true)
				if g.mode == "win":      # сперва итог вылазки
					g._enter_lair()
				g.scene = null      # разговоры в логове тут не нужны
			"other": U.enter_at(g, "bazaar", "bazaar")
			"beside": U.enter_at(g, key, U.first_of(key))
		t._ok("ход %s пока закрыт (%s)" % [key, where], not U.open.has(tail))
		t._ok("друг открыл %s (%s)" % [key, where], await t._until(func(): return U.open.has(tail), 40.0), [g.mode, g.houses.on])
		if g.mode == "lair":
			g.dest = "home"
			g.den.leaving = 0.0
			t._ok("вышел из логова", await t._until(func(): return g.mode == "play", 10.0), [g.mode, g.scene, g.pause.open, g.den.leaving, g.jail])
		if g.houses.on:
			g.houses.leave(g, Vector2.INF, true)
		U.enter_at(g, key, U.first_of(key))
		await t._wait(0.3)
		U.sit(g)
		U.roll(g, U.stops(key).size() - 1)
		t._ok("поехал следом %s" % key, await t._until(func(): return U.on(g) and U.here(g) == U.last_of(key) and g.Vaults.run["cart"]["to"] < 0, 15.0))
		t._ok("увидел друга %s" % key, await t._until(_seen, 10.0))
		await t._until(func(): return not _seen(), 12.0)      # друг ушёл к следующему ходу
		if g.hero.ride != null:
			U.get_off(g)
		k += 1
	await t._wait(1.0)
