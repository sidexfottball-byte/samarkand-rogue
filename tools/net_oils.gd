extends RefCounted
# Смазки вдвоём (oils.gd). Часть oils в tools/net_test.gd.
# Гость мажет саблю и бьёт стражника, которого ведёт хозяин: хозяин видит, как гость мажет, чем намазан клинок, как горит,
# стражник у хозяина вязнет в смоле, а здоровье от яда гостя убывает у обоих.
var t                    # сам net_test.gd
var g
var O


func _init(test) -> void:
	t = test
	g = test.g
	O = g.Oils


func _meet(x: float, y: float) -> Object:
	g._advance_clock_to(900.0)
	t._jump_to("koksaray", x, y)
	return t._guards("koksaray")[0]


func host() -> void:
	g.god = true
	await t._wait(3.0)
	var a = _meet(24.0, 38.0)
	a.hp = 60
	g.hero.hide = {"kind": "barrel", "phase": "inside", "p": g._prop("barrel", 0, 0, []), "t": 0.0, "left": 99.0, "from": g.hero.pos}
	var saw := {}
	await t._until(func():
		if g.net.ghost == null: return false
		if O.mate.get("busy", -1.0) > 0.0: saw["rub"] = O.mate["k"]
		if O.mate.get("k", "") != "" and O.mate["busy"] < 0.0: saw["on_" + O.mate["k"]] = true
		if O.mate.get("lit", false): saw["lit"] = true
		var look := []
		g.net.as_ghost(g, func(): look.append(O.look(g)))
		if not look[0].is_empty(): saw["paint"] = true
		if O.drag(a) < 1.0: saw["slow"] = true
		if O.mark(a, "yad") != null: saw["sick"] = true
		if g.net.acts.played.has("coat") and a.hp < 57: saw["hp"] = a.hp
		return saw.has("lit") and saw.has("hp") and saw.has("sick") and O.Art.flares.size() > 0, 45.0)
	t._ok("видел, как мажет", saw.has("rub"), saw)
	t._ok("видел смолу на клинке", saw.has("on_smola") and saw.has("paint"), saw)
	t._ok("страж вязнет", saw.has("slow"), saw)
	t._ok("видел яд на страже", saw.has("sick"), saw)
	t._ok("здоровье убыло от яда", saw.has("hp"), [saw, a.hp])
	t._ok("видел огонь", saw.has("lit") and O.Art.flares.size() > 0, saw)
	t._ok("свой клинок чист", O.coat.is_empty() and not O.on())
	await t._wait(1.0)


func _tap() -> void:
	await t._until(func():      # страж бьёт и сбивает: мажет снова
		if not O.on() and O._free(g): O.tap(g)
		return O.coat.get(g.runes.held(g), ["", 0])[0] == O.pick, 15.0)


func guest() -> void:
	g.god = true
	await t._until(func(): return g.net.ghost != null and g.net.ghost.pos.distance_to(g.town.cell_off("koksaray") * 48.0) < 4000.0 and not g._is_day(), 20.0)
	var a = _meet(30.0, 36.0)
	t._ok("страж общий", await t._until(func(): return g.net.men.is_puppet(a) and a.hp == 60, 8.0), a.hp)
	g.kits_own.append("sabre")
	g.kit = "sabre"
	g.hero.pos = a.pos + Vector2(-70, 0)
	for k: String in O.ORDER: O.gain(k, 2)
	O.pick = "smola"
	await _tap()
	t._ok("намазал", O.coat.get(g.runes.held(g), ["", 0])[0] == "smola", O.coat)
	await t._wait(0.5)
	g._hurt_enemy(a, 1, Vector2.ZERO, 0.0)
	await t._wait(1.0)
	O.pick = "yad"
	await _tap()
	O.last_spend = -9.0
	g._hurt_enemy(a, 1, Vector2.ZERO, 0.0)
	var hp: int = a.hp
	t._ok("яд ест", await t._until(func(): return hp - a.hp >= 3, 12.0), [hp, a.hp])
	O.pick = "moy"
	await _tap()
	O.light(g)
	await t._wait(0.6)
	O.last_spend = -9.0
	g._hurt_enemy(a, 1, Vector2.ZERO, 0.0)
	t._ok("горит", g.runes.fires.size() > 0)
	await t._wait(4.0)
