extends RefCounted
# Ущелье дэва и красота боя: --scn --only=gorge_test
const Gorge := preload("res://gorge.gd")
const Glory := preload("res://glory.gd")
const Foes := preload("res://deep_foes.gd")
static func run(g) -> String:
	var bad := []
	var ok := func(what: String, good: bool, more = "") -> void:
		if not good:
			bad.append("%s %s" % [what, str(more)])
	var tick := func(n: int) -> void:
		for i in n:
			g._process(1.0 / 60.0)
	var layers := func() -> bool: return g.world.visible and g.floor_layer.visible and g.world_top.visible
	g.city_on = true
	g.daytime = true
	g.dest = "oldgrave"
	g._new_run()
	var D = g.deep
	var enter := func(n: int) -> Dictionary:
		D.enter(g)
		D.floor_n = n
		D._open(g)
		var r: Dictionary = D.rooms[-1]
		g.hero.pos = (Vector2(r["box"].position) + Vector2(6, 7)) * 48.0
		g.hero.hp = 6
		g.hero.inv_t = 99.0
		return r
	# без ключа в проверках бой прежний, сверху
	enter.call(3)
	tick.call(5)
	ok.call("в проверках сверху", not g.gorge.on and Foes.huge == 1.0)
	D.leave(g)
	Gorge.force = true
	# марид пока сверху
	enter.call(6)
	tick.call(5)
	ok.call("марид сверху", not g.gorge.on)
	D.leave(g)
	var room: Dictionary = enter.call(3)
	tick.call(5)
	var G = g.gorge
	ok.call("ущелье открылось", G.on and Foes.huge > 1.0)
	ok.call("сначала ещё сверху", G.u == 0.0 and g.world.visible and g.world_top.visible)
	# спуск: ни рывка, ни пустого кадра, ни удара
	var hp0: int = g.hero.hp
	var was: Vector3 = G.cam.position
	var step_was := 0.0
	var jerk := 0.0
	var empty := false
	var struck := false
	var locked := true
	var took := 0
	while G.calm() and took < 600:
		took += 1
		if G.going > 0:
			g.inp["move"] = Vector2.UP
			g.inp["attack"] = true
			G.steer(g)
			locked = locked and g.inp["move"] == Vector2.ZERO and not g.inp["attack"]
			g.inp["move"] = Vector2.ZERO
		was = G.cam.position
		tick.call(1)
		if G.going > 0 and G.u > 0.02:
			var far: float = G.cam.position.distance_to(G.at3(g.hero.pos, 1.0))
			var step: float = was.distance_to(G.cam.position) / far
			if step_was > 0.0:
				jerk = maxf(jerk, absf(step - step_was))
			step_was = step
		empty = empty or not g.world.visible and G.u < G.MELD or G.u > 0.0 and not G.screen.visible
		g._hurt_hero(1, g.hero.pos + Vector2(20, 0))
		struck = struck or g.hero.hp != hp0
	ok.call("спустились", G.u == 1.0 and took > 100 and took < 400, took)
	ok.call("без рывка", jerk < 0.012, jerk)
	ok.call("без пустого кадра", not empty)
	ok.call("в полёте не ранить", not struck)
	ok.call("в полёте не ходит", locked)
	ok.call("вид сменился", not g.world.visible and not g.world_top.visible)
	var hits := int(g.stat["hits"])
	g.hero.inv_t = 0.0
	g._hurt_hero(1, g.hero.pos + Vector2(20, 0))
	ok.call("внизу снова ранить", int(g.stat["hits"]) > hits)
	g.hero.hp = hp0
	g.hero.inv_t = 0.0
	ok.call("дэв ждал", G.dev != null and G.dev.job["step"] == "rest")
	var woke := false
	for k in 120:
		g.hero.hp = hp0
		tick.call(1)
		woke = woke or G.dev.job["step"] != "rest"
	ok.call("дэв пошёл в бой", woke)
	var dev = G.dev
	ok.call("дэв тут", dev != null and dev.job["girth"] > 0.0)
	if dev == null:
		return "gorge ok=false bad=%s" % str(bad)
	# мышь: держим только внизу, крутит камеру, прицел в середине
	g.demo_aim = Vector2.ZERO
	tick.call(20)
	ok.call("мышь у нас", G.grips(g))
	g.focused = false
	ok.call("другое окно отпускает", not G.grips(g))
	g.focused = true
	g.pause.open = "inv"
	ok.call("сумка отпускает", not G.grips(g))
	g.pause.open = ""
	var push := func(x: float, y: float) -> void:
		var m := InputEventMouseMotion.new()
		m.relative = Vector2(x, y)
		m.screen_relative = Vector2(x, y)
		G.held = true
		g._input(m)
		g.inp["move"] = Vector2.ZERO
		G.steer(g)
	G.dev.job["step"] = "rest"
	G.dev.job["t"] = 0.0
	G.head = (G.dev.pos - g.hero.pos).angle()
	G._camera(g, 1.0)
	push.call(0.0, 0.0)
	ok.call("прицел на дэве", G.sight == G.dev and absf(angle_difference((g.inp["aim"] - g.hero.pos).angle(), (G.dev.pos - g.hero.pos).angle())) < 0.01)
	var h0: float = G.head
	push.call(400.0, 0.0)
	G._camera(g, 1.0 / 60.0)
	ok.call("мышь вправо", absf(angle_difference(h0, G.head) - 0.96) < 0.02, angle_difference(h0, G.head))
	push.call(0.0, 0.0)
	ok.call("прицел за камерой", absf(angle_difference((g.inp["aim"] - g.hero.pos).angle(), G.head)) < 0.12 or G.sight != null, [(g.inp["aim"] - g.hero.pos).angle(), G.head])
	push.call(0.0, -9000.0)
	ok.call("вверх не дальше предела", G.tip <= 0.45)
	push.call(-400.0, 9000.0)
	G.tip = 0.0
	G.held = false
	push.call(0.0, 0.0)
	h0 = G.head
	G.held = false
	var lost := InputEventMouseMotion.new()
	lost.screen_relative = Vector2(500, 0)
	g._input(lost)
	G.steer(g)
	ok.call("чужая мышь не крутит", is_equal_approx(h0, G.head))
	G._camera(g, 1.0)
	ok.call("камера за спиной", (Vector2(G.eye.x, G.eye.z) * 48.0 - g.hero.pos).dot(dev.pos - g.hero.pos) < 0.0)
	ok.call("смотрит на дэва", absf(angle_difference(G.fwd, (dev.pos - g.hero.pos).angle())) < 0.5, [G.fwd, (dev.pos - g.hero.pos).angle()])
	# вперёд — это от камеры, вправо — вправо от неё
	g.inp["move"] = Vector2(0, -1)
	G.steer(g)
	ok.call("вперёд", (g.inp["move"] as Vector2).dot(Vector2.from_angle(G.fwd)) > 0.99, g.inp["move"])
	g.inp["move"] = Vector2(1, 0)
	G.steer(g)
	ok.call("вправо", (g.inp["move"] as Vector2).dot(Vector2.from_angle(G.fwd + PI / 2.0)) > 0.99, g.inp["move"])
	ok.call("спиной к нам", absf(angle_difference(G.turned(G.fwd), -PI / 2.0)) < 0.01)
	g.inp["move"] = Vector2.ZERO
	# удар достаёт великана раньше, чем обычного дэва
	dev.job["step"] = "rest"
	dev.job["t"] = 0.0
	var reach: float = float(g._weapon_def()["range"])
	dev.pos = g.hero.pos + Vector2(reach + 36.0, 0)
	g.hero.face = 0.0
	var hp: int = dev.hp
	g._hero_strike()
	ok.call("достал", dev.hp < hp, [dev.hp, hp, reach])
	# картинка соперника не меняет самого боя
	var face: float = g.hero.face
	for c in G.cells:
		ok.call("место на листе", c["what"] == "" or c["pen"].visible)
	ok.call("лицо цело", g.hero.face == face)
	ok.call("круг честный", is_equal_approx(Foes.wide(dev), 112.0 * Gorge.HUGE))
	# сквозь ноги не пройти
	dev.job["step"] = "rest"
	dev.job["t"] = 0.0
	g.hero.pos = dev.pos + Vector2(6, 0)
	tick.call(30)
	ok.call("ноги", g.hero.pos.distance_to(dev.pos) > 24.0 or dev.job["step"] == "leap", g.hero.pos.distance_to(dev.pos))
	# победа: ещё немного в ущелье, потом прежний вид и клад на месте
	for n in 30:
		for e in g.enemies.duplicate():
			if not e.dead:
				g._hurt_enemy(e, 99, Vector2.RIGHT, 0.0)
		tick.call(6)
		if room["step"] == "open":
			break
	ok.call("победа", room["step"] == "open", room["step"])
	ok.call("ещё в ущелье", G.on and not G.fell.is_empty())
	tick.call(170)
	ok.call("подъём отпускает мышь", G.on and G.going < 0 and not G.grips(g))
	tick.call(300)
	ok.call("вернулся вид", not G.on and layers.call() and Foes.huge == 1.0 and G.root == null)
	ok.call("клад", g.props.any(func(p): return p.get("label", "") == "Клад дэва"))
	D.leave(g)
	# погиб в ущелье: очнулся у колодца, вид прежний
	enter.call(3)
	tick.call(20)
	ok.call("снова ущелье", G.on)
	for k in 400:
		if not G.calm():
			break
		tick.call(1)
	g.hero.hp = 1
	g.hero.inv_t = 0.0
	g._hurt_hero(3, g.hero.pos + Vector2(20, 0))
	tick.call(3)
	ok.call("погиб", not G.on and not G.grips(g) and layers.call() and g.town != null and Foes.huge == 1.0)
	Gorge.force = false
	# замедление: только в живой игре, кончается само, и не подряд
	Glory.clear()
	Glory.slow(g, 0.2, 0.3)
	ok.call("в проверках время ровное", Glory.time(g, 0.02) == 0.02)
	g.live = true
	Glory.slow(g, 0.2, 0.3)
	ok.call("тянется", Glory.time(g, 0.02) < 0.012)
	for i in 12:
		Glory.time(g, 0.02)
	ok.call("отпустило", Glory.time(g, 0.02) == 0.02)
	Glory.slow(g, 0.2, 0.3)
	ok.call("не подряд", Glory.time(g, 0.02) == 0.02)
	g.live = false
	Glory.clear()
	return "gorge ok=%s bad=%s" % [bad.is_empty(), str(bad)]