extends RefCounted
# Батут настоящими нажатиями: --scn --district=city --only=hides_test
static var g
static var V
static var H
static var bad := []


static func _ok(what: String, good: bool, more = "") -> void:
	if not good:
		bad.append("%s %s" % [what, str(more)])


static func _tick(n := 1) -> void:
	for i in n:
		g.time += 1.0 / 60.0
		g._update_play(1.0 / 60.0)
		for k in ["roll", "throw", "interact"]:
			g.inp[k] = false


static func _put(at: Vector2) -> void:
	g.hero.pos = at
	g.hero.ride = null
	g.hero.rope = null
	g.hero.roll_t = 0.0
	g.hero.leap = {}
	g.hero.hp = 6
	g.hero.inv_t = 3.0
	g.inp["move"] = Vector2.ZERO
	_tick(3)


static func _x() -> float:
	return (g.hero.pos.x - V.at(g, 0, 0).x) / 48.0


# идёт к коже и, пока она прогнута, жмёт Пробел, если надо. dir — куда держать
static func _jump(t: Dictionary, dir: Vector2, boost: bool, most := 200) -> bool:
	var stepped := false
	for k in most:
		var h = g.hero
		if h.ride != null and h.ride.get("how", "") == "skin":
			stepped = true
			g.inp["move"] = dir
			if boost and h.ride["t"] > 0.1:
				g.inp["roll"] = true
		elif stepped and h.roll_t <= 0.0:
			break
		elif not stepped:
			g.inp["move"] = h.pos.direction_to(t["pos"])
		_tick()
	g.inp["move"] = Vector2.ZERO
	return stepped


static func run(game) -> String:
	g = game
	V = g.Vaults
	H = g.Hides
	bad = []
	V.restore(null)
	g.save_path = "user://hides_test.json"
	g.city_on = true
	g.dest = "home"
	g.day_n = 6
	g.daytime = true
	g.jail = null
	g.houses.reset()
	g._new_run()
	g.mode = "play"
	g.hero.pets = []
	V.go(g, "observatory", g.hero.pos)
	_tick(10)
	var x0: int = V.starts("observatory")[V.SETS["observatory"]["rooms"].find("skins")]
	var skins: Array = H.near(g).filter(func(t): return t["pos"].x > V.at(g, x0, 0).x and t["pos"].x < V.at(g, x0 + 24, 0).x)
	_ok("кожи в комнате", skins.size() == 2, skins.size())
	# пешком на уступ нельзя
	_put(V.at(g, x0 + 1.0, 2.5))
	g.inp["move"] = Vector2.RIGHT
	_tick(80)
	_ok("уступ держит", _x() < x0 + 5.0, _x() - x0)
	# стоит на месте: прыгает и возвращается
	_put(V.at(g, x0 + 1.0, 4.8))
	var n := 0
	var flying := false
	for k in 260:
		g.inp["move"] = Vector2.RIGHT if n == 0 and not flying and g.hero.ride == null else Vector2.ZERO
		_tick()
		var up: bool = g.hero.roll_t > 0.0
		if up and not flying:
			n += 1
		flying = up
	_ok("прыгает на месте", n >= 3 and absf(_x() - x0 - 3.5) < 0.3, [n, _x() - x0])
	# на уступ
	_put(V.at(g, x0 + 1.0, 4.8))
	_jump(skins[0], Vector2.RIGHT, false)
	_ok("на уступе", H.on(g.hero) and g.hero.ride["how"] == "shelf", [_x() - x0, g.hero.ride])
	_tick()
	_ok("поза", g._hero_pose("hero")[0] == "breathe")
	# по уступу и вниз
	g.inp["move"] = Vector2.RIGHT
	_tick(80)
	_ok("спрыгнул", g.hero.ride == null and _x() > x0 + 8.0, _x() - x0)
	# без Пробела широкий провал не взять, с ним взять
	_put(V.at(g, x0 + 10.0, 4.8))
	_jump(skins[1], Vector2.RIGHT, false)
	_tick(60)
	_ok("слабый прыжок не достал", _x() < x0 + 19.0 and g.hero.hp == 5, [_x() - x0, g.hero.hp])
	_ok("совет ещё нужен", not g.tutor.tips.known.has("skin"))
	_put(V.at(g, x0 + 10.0, 4.8))
	_jump(skins[1], Vector2.RIGHT, true)
	_tick(10)
	_ok("перелетел", _x() > x0 + 18.9 and g.hero.hp == 6, [_x() - x0, g.hero.hp])
	_ok("совет выучен", g.tutor.tips.known.has("skin"))
	g.hero.inv_t = 3.0
	g.houses.leave(g)
	_ok("кожи лаза убраны", H.list.all(func(t): return t["home"] != H.DEEP), H.list.size())
	# город: от каждой кожи до края крыши
	_tick(5)
	var roofs := 0
	var seen := {}
	for i in g.Ropes.by.keys():
		var id: String = g.Ropes.where(i)
		if seen.has(id):
			continue
		seen[id] = true
		if g.town.has_method("ready_at"):
			g.town.ready_at(g, id)
	for t in H.list.duplicate():
		var goal := Vector2.INF
		for r in g.Ropes.by.values():
			for side in 2:
				var f: Vector2 = g.Ropes.foot(r, side)
				if (side == 0 or not r.get("perch", false)) and f.distance_to(t["pos"]) < 300.0 and (goal == Vector2.INF or f.distance_to(t["pos"]) < goal.distance_to(t["pos"])):
					goal = f
		_ok("кожа у могил или мечети", H._apart(t["pos"]), t["pos"] / 48.0)
		_ok("у кожи есть крыша", goal != Vector2.INF, t["pos"] / 48.0)
		if goal == Vector2.INF:
			continue
		var from := Vector2.INF
		for d: Vector2 in [Vector2(0, 66), Vector2(-74, 0), Vector2(74, 0), Vector2(0, -66), Vector2(60, 50), Vector2(-60, 50)]:
			var p: Vector2 = t["pos"] + d
			if from == Vector2.INF and not g._blocked(p, 14.0) and g._prop_pen(p, 14.0) <= 0.0:
				from = p
		_ok("к коже не подойти", from != Vector2.INF, t["pos"] / 48.0)
		_put(from)
		_jump(t, (t["pos"] as Vector2).direction_to(goal), false)
		_ok("на крыше", g.hero.rope != null and g.hero.rope["up"] > 100.0, [t["pos"] / 48.0, g.hero.pos / 48.0])
		roofs += 1
		_put(t["pos"] + Vector2(0, 90))
	print("HIDES в городе ", roofs, " ", H.list.map(func(t): return (t["pos"] / 48.0).round()))
	_ok("кож в городе хватает", roofs >= 3, roofs)
	V.restore(null)
	return "hides ok=%s %s" % [str(bad.is_empty()), " | ".join(bad)]
