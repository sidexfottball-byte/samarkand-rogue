extends RefCounted
# Блок на ПКМ и его мир с бегом по стене: --scn --district=city --only=ward_test
const City := preload("res://tools/city_test.gd")
static var g


static func _ok(n: String, yes: bool, more = "") -> void:
	City._say(n, yes, more)


static func _clean() -> void:
	var h = g.hero
	City._still()
	g.inp["throw"] = false
	g.inp["wall"] = false
	g.inp["left_click"] = false
	g.projs = []
	City._tick(1)
	h.hp = h.max_hp
	h.inv_t = 0.0
	h.ward = 1.0
	h.ward_lock = 0.0
	h.ward_gap = 9.0
	h.ward_t = 9.0
	h.atk_t = 0.0
	h.atk_cd = 0.0
	h.charge = 0.0
	h.kb = Vector2.ZERO
	h.roll_t = 0.0


static func _press() -> void:
	g.inp["wall"] = true
	g.inp["throw"] = true
	City._tick(1)
	g.inp["throw"] = false


# ровное место посреди района и стражник справа
static func _foe(far := 90.0):
	for e in g.enemies:
		e.gone = true
	g.enemies = []
	var e = g._enemy("guard", 0, 0, [])
	e.pos = g.hero.pos + Vector2(far, 0)
	e.hp = 30
	e.state = "chase"
	e.stun = 0.0
	e.job["brain"] = func(_g, _e, _dt): pass
	if not e in g.enemies:
		g.enemies.append(e)
	g.inp["aim"] = e.pos
	return e


static func run(game) -> String:
	g = game
	City.g = g
	City.bad = []
	City._fresh("gur")
	g.god = false
	var h = g.hero
	var W = g.Ward
	g.title_t = 0.0
	var spot := Vector2.INF
	for y in range(6, 40):
		for x in range(8, 60):
			var q: Vector2 = h.pos + Vector2(x - 32, y - 20) * 48.0
			if spot == Vector2.INF and range(-3, 4).all(func(k): return not g._blocked(q + Vector2(k * 48, 0), 16.0) and not g._blocked(q + Vector2(k * 48, 48), 16.0) and not g._blocked(q + Vector2(k * 48, -48), 16.0)):
				spot = q
	_ok("spot", spot != Vector2.INF)
	h.pos = spot
	# всё оружие держит удар спереди, а со спины нет
	for wid in g.WEAPONS:
		if wid == "fist":
			continue
		h.pos = spot
		h.weapon = {"id": wid, "dur": 9, "max": 9, "src": "guard"}
		g.kit = "sling"
		h.holster = false
		var e = _foe()
		_clean()
		_press()
		_ok("up " + wid, W.up(g))
		City._tick(20)
		h.inv_t = 0.0
		var hp: int = h.hp
		g._struck(e)
		_ok("front " + wid, h.hp == hp and h.ward < 1.0 and h.ward > 0.4, [h.hp, h.ward])
		h.inv_t = 0.0
		h.armor_cd = 99.0
		g._hurt_hero(1, h.pos - Vector2(90, 0))
		_ok("back " + wid, h.hp == hp - 1, h.hp)
	h.weapon = {"id": "sabre", "dur": 9, "max": 9, "src": "guard"}
	# чистый отбив: враг открыт, следующий удар сильнее
	h.pos = spot
	var e = _foe()
	_clean()
	_press()
	g._struck(e)
	_ok("just", h.hp == h.max_hp and h.ward >= 1.0 and e.stun >= 0.7 and h.ward_rev > 0.0, [h.hp, h.ward, e.stun])
	_ok("revenge", W.sharp(g, 2) == 3 and W.sharp(g, 2) == 2)
	# частыми нажатиями не отбить
	_clean()
	for k in 6:
		g.inp["wall"] = false
		City._tick(3)
		_press()
	_ok("spam", h.ward_t > W.JUST, h.ward_t)
	# силы кончаются
	_clean()
	e.stun = 0.0
	_press()
	City._tick(12)
	for k in 4:
		h.inv_t = 0.0
		g._hurt_hero(1, e.pos)
	_ok("broken", h.ward_lock > 0.0 and not W.up(g) and h.hp == h.max_hp, [h.ward, h.hp])
	g.inp["wall"] = false
	City._tick(120)
	_ok("rested", h.ward >= 0.9, h.ward)
	# стрела
	h.pos = spot
	e = _foe(400.0)
	_clean()
	g.projs = [{"pos": h.pos + Vector2(200, -20), "vel": Vector2(-440, 0), "dmg": 1, "own": "enemy", "kind": "arrow", "life": 1.6}]
	_press()
	_ok("sees_arrow", W.up(g))
	for k in 40:
		City._tick(1)
	_ok("arrow", h.hp == h.max_hp, h.hp)
	# удар из блока и снова блок, перекат из блока
	h.pos = spot
	e = _foe()
	_clean()
	_press()
	City._tick(5)
	g.inp["attack"] = true
	g.inp["left_click"] = true
	City._tick(1)
	g.inp["left_click"] = false
	g.inp["attack"] = false
	_ok("hit_from_block", h.atk_t > 0.0 and not W.up(g))
	City._tick(40)
	h.pos = spot
	e.pos = spot + Vector2(90, 0)
	City._tick(2)
	_ok("block_again", W.up(g))
	# ПКМ поверх замаха: замах брошен, выстрела и удара нет
	_clean()
	h.charge = 0.4
	h.primed = true
	g.inp["attack"] = true
	_press()
	City._tick(3)
	_ok("charge_to_block", W.up(g) and h.atk_t <= 0.0, [h.charge, h.atk_t])
	g.inp["attack"] = false
	City._tick(2)
	_ok("no_late_swing", h.atk_t <= 0.0 and W.up(g))
	g.inp["roll"] = true
	g.inp["move"] = Vector2.DOWN
	h.roll_cd = 0.0
	City._tick(1)
	g.inp["roll"] = false
	_ok("roll", h.roll_t > 0.0 and not W.up(g))
	# стена: без врага бежит по ней, с врагом перед курсором держит блок, от врага убегает по стене
	var wall := {}
	for y in range(-20, 20):
		for x in range(-26, 26):
			var q: Vector2 = spot + Vector2(x, y) * 48.0
			for k in 4:
				var at := q + Vector2(0, -12 * k)
				h.pos = at
				if wall.is_empty() and not g._blocked(at, 13.0):
					var n: Dictionary = g.Leaps.Walls.near(g, Vector2(1, -0.05))
					if not n.is_empty() and n["t"] != Vector2.ZERO and not g._blocked(at + Vector2(60, 0), 13.0) and g._blocked(at + Vector2(60, 0) - n["n"] * 22.0, 12.0):
						wall = {"at": at}
	_ok("wall", not wall.is_empty())
	if not wall.is_empty():
		var go := func(foe_x: float) -> void:
			h.pos = wall["at"]
			_clean()          # один кадр на месте: район вокруг успел подгрузиться
			h.pos = wall["at"]
			h.breath = 1.0
			h.chain_t = 0.0
			_foe(200.0)
			g.enemies[-1].pos = h.pos + Vector2(foe_x, 0)
			if foe_x == 0.0:
				g.enemies = []
			g.inp["aim"] = h.pos + Vector2(foe_x if foe_x != 0.0 else 200.0, 0)
			g.inp["move"] = Vector2(1, -0.05)
			_press()
		go.call(0.0)
		_ok("wall_free", g.Leaps.Walls.on(h) and not W.up(g), [h.dodge, h.roll_t, h.grip, h.breath, h.atk_t, h.numb_t, h.hide, h.steal, h.pick, h.after_t, h.pos == wall["at"], g.Leaps.Walls.near(g, g.inp["move"])])
		go.call(200.0)
		_ok("wall_foe", W.up(g) and not g.Leaps.Walls.on(h), [h.dodge, h.roll_t])
		go.call(-200.0)
		_ok("wall_flee", g.Leaps.Walls.on(h), [h.dodge, h.roll_t])
	_clean()
	h.weapon = null
	g.city_on = false
	g._new_run()
	return "ward ok=%s bad=%s" % [City.bad.is_empty(), str(City.bad)]