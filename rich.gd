extends RefCounted
# Дома беков. Фишка: бек не спит и ходит проверять своё золото. Проследи, под каким оно кувшином.
# Ловушка: павлины. Пробежишь рядом — закричат на весь сад.
const TS := 48.0
const Pix := preload("res://pix.gd")
const Places := preload("res://places.gd")
const Tricks := preload("res://tricks.gd")
const POTS := [Vector2(6.4, 36.0), Vector2(11.6, 33.0), Vector2(17.4, 38.6), Vector2(21.4, 36.6), Vector2(26.0, 33.4)]
const SEAT := Vector2(41.0, 37.2)
const GOLD := 130


static func add(g) -> void:
	Tricks.wonder(g, "balahana", 32.0, 4.9)
	var real: int = g.net.world.luck(g, "pots").randi() % POTS.size()
	var pots := []
	for k in POTS.size():
		var p := Places._use(g, "blue_pot", POTS[k].x, POTS[k].y, g._circ(12), "Заглянуть под кувшин", look)
		p["real"] = k == real
		p["draw"] = func(c, q): Pix.spr(c, "blue_pot", q["pos"], 3, 1 if q.get("open", false) else 0)
		pots.append(p)
	var e = g._civ("citizen", "elder", (SEAT + g.build_off) * TS)
	e.face = PI / 2.0
	e.robbed = true
	e.offer = {"done": true}
	e.job = {"run": bek, "step": "sit", "wait": 3.0, "pot": pots[real], "org": g.build_off, "cry": 0.0}
	for v: Vector2 in [Vector2(9.4, 35.0), Vector2(19.6, 34.6), Vector2(23.6, 36.0)]:
		var p: Dictionary = g._prop("peacock", v.x, v.y, [], false, "deco", {"cry": 0.0, "goal": Vector2.ZERO, "wait": randf_range(1.0, 5.0), "flip": false})
		p["home"] = p["pos"]
		p["goal"] = p["pos"]
		p["draw"] = func(c, q): _draw_bird(g, c, q)


static func look(g, p: Dictionary) -> void:
	p["kind"] = "deco"
	p["open"] = true
	g._sfx("scrape", p["pos"], -3.0)
	if not p["real"]:
		g._float("Пусто!", p["pos"] + Vector2(-26, -70), Color("c9b9a0"))
		g._noise(p["pos"], 5.0, true)
		return
	g.hero.coins += GOLD
	g.stat["loot"] += 1
	g._fx_coins(p["pos"])
	g._sfx("coin", null, -3.0)
	g._float("Золото бека: +%d" % GOLD, p["pos"] + Vector2(-70, -80), Color("f4d03f"))


# клетка с кувшином занята, к ней дороги нет: идём к свободной рядом, последние шаги прямо
static func _walk(g, e, to: Vector2, dt: float) -> bool:
	if e.pos.distance_to(to) < 100.0:
		return g._follow(e, to, 78.0, dt)
	var t: Vector2i = g.lvl.tile_of(to)
	for d: Vector2i in [Vector2i.ZERO, Vector2i(0, 1), Vector2i(-1, 1), Vector2i(1, 1), Vector2i(-1, 0), Vector2i(1, 0)]:
		if not g.lvl.astar.is_point_solid(t + d):
			g._follow(e, to if d == Vector2i.ZERO else g.lvl.center_of(t + d), 78.0, dt)
			return false
	return g._follow(e, to, 78.0, dt)


# бек: сидит, потом идёт к своему кувшину, озирается, смотрит и возвращается
static func bek(g, e, dt: float) -> void:
	var j: Dictionary = e.job
	e.state = "cell"
	j["cry"] = maxf(0.0, j["cry"] - dt)
	var h = g.hero
	var near: float = e.pos.distance_to(h.pos)
	if j["cry"] <= 0.0 and near < 200.0 and g._vision(e) > 0.0 and (g._trespass() or not g._is_day() or g._crime_now()):
		e.notice += dt * 1.6
		if e.notice > 1.0:
			e.notice = 0.0
			j["cry"] = 9.0
			e.jump = 0.45
			g._float("Воры! Стража!", e.pos + Vector2(-60, -110), Color("ff6a5a"))
			g._alarm(h.pos, 12.0)
	else:
		e.notice = maxf(0.0, e.notice - dt * 0.5)
	var pot: Dictionary = j["pot"]
	match j["step"]:
		"sit":
			e.face = lerp_angle(e.face, PI / 2.0, minf(1.0, dt * 3.0))
			j["wait"] -= dt
			if j["wait"] <= 0.0:
				j["step"] = "go"
				if near < 700.0:
					g._float("Как там моё золото?", e.pos + Vector2(-80, -110), Color("ffe08a"))
		"go":
			if _walk(g, e, pot["pos"] + Vector2(0, 30), dt):
				j["step"] = "look"
				j["wait"] = 3.2
		"look":
			j["wait"] -= dt
			if j["wait"] > 1.8:
				e.face = PI / 2.0 + sin(j["wait"] * 5.0) * 1.3     # озирается
			else:
				e.face = -PI / 2.0
				e.anim = "steal"
			if j["wait"] <= 0.0:
				j["step"] = "back"
				if pot.get("open", false):
					j["cry"] = 9.0
					g._float("Моё золото!!!", e.pos + Vector2(-50, -110), Color("ff6a5a"))
					g._noise(e.pos, 14.0)
				else:
					g._float("Хе-хе", e.pos + Vector2(-20, -110), Color("ffe08a"))
		"back":
			if _walk(g, e, (SEAT + j["org"]) * TS, dt):
				j["step"] = "sit"
				j["wait"] = randf_range(9.0, 14.0)


static func update(g, dt: float) -> void:
	var h = g.hero
	for p in g.props:
		if p["name"] != "peacock":
			continue
		p["cry"] = maxf(0.0, float(p["cry"]) - dt)
		var near: float = p["pos"].distance_to(h.pos)
		if p["cry"] <= 0.0 and near < 165.0 and h.moving and not h.sneaking and not h.dead and h.hide == null:
			p["cry"] = 5.0
			g._sfx("shout", p["pos"], -2.0, 0.6)
			g._float("Аааа-у!", p["pos"] + Vector2(-34, -110), Color("7fe0d0"))
			g._noise(h.pos, 11.0, true)
		if p["cry"] > 3.4:
			continue
		p["wait"] -= dt
		if p["wait"] <= 0.0:
			p["wait"] = randf_range(2.5, 6.0)
			p["goal"] = p["home"] + Vector2(randf_range(-60, 60), randf_range(-36, 36))
			p["flip"] = p["goal"].x < p["pos"].x
		p["pos"] = p["pos"].move_toward(p["goal"], 26.0 * dt)


static func _draw_bird(g, c: CanvasItem, p: Dictionary) -> void:
	Pix.shadow(c, p["pos"] + Vector2(0, -2), 16.0, 0.4)
	var at: Vector2 = p["pos"]
	if p["cry"] > 3.4:
		at.y -= roundf(absf(sin(g.time * 18.0)) * 5.0)
	Pix.spr(c, "peacock", at, 3, 1 if p["cry"] > 3.4 else 0, p["flip"])
