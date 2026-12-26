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
