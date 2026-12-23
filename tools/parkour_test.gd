extends RefCounted
# Комнаты с провалом проходимы: вор проходит каждую раскладку туда и обратно настоящими нажатиями, падение его не запирает.
const Parkour := preload("res://parkour.gd")
const Walls := preload("res://walls.gd")
const TS := 48.0
static var g
static var bad := []
static var b := Rect2i(4, 4, 16, 12)
static var side := "n"
static var rev := false
const JUMP := 3.4


static func _ok(name: String, good: bool, what = "") -> void:
	if not good:
		bad.append([name, what])


static func _tick(n := 1) -> void:
	for i in n:
		g.time += 1.0 / 60.0
		g._update_play(1.0 / 60.0)
		for k in ["roll", "throw", "interact"]: g.inp[k] = false


static func _at(u: float, v: float) -> Vector2:
	return Parkour.spot(b, side, rev, u, v) * TS


# где вор в местных клетках: вдоль стены и от неё
static func _uv() -> Vector2:
	var o := _at(0, 0)
	var p: Vector2 = g.hero.pos - o
	return Vector2(p.dot((_at(1, 0) - o) / TS), p.dot((_at(0, 1) - o) / TS)) / TS


static func _dir(u: float, v: float) -> Vector2:
	return (_at(u, v) - _at(0, 0)).normalized()


static func _go(to: Vector2, most := 200) -> bool:
	for k in most:
		if g.hero.pos.distance_to(to) < 5.0:
			break
		g.inp["move"] = g.hero.pos.direction_to(to)
		_tick()
	g.inp["move"] = Vector2.ZERO
	return g.hero.pos.distance_to(to) < 12.0


static func _hold(move: Vector2) -> void:
	g.inp["move"] = move
	g.inp["throw"] = true
	g.inp["wall"] = true


static func _free() -> void:
	g.inp["wall"] = false
	g.inp["move"] = Vector2.ZERO
	_tick(40)
	g.hero.breath = 1.0


static func run(game) -> String:
	g = game
	bad = []
	g.start_district = 0
	g.city_on = true
	g.dest = "oldgrave"
	g._new_run()
	g.deep.enter(g)
	var h = g.hero
	for y in range(b.position.y - 3, b.end.y + 3):
		for x in range(b.position.x - 3, b.end.x + 3):
			g.lvl.grid[y][x] = 1 if b.has_point(Vector2i(x, y)) else 0
	g.deep.rooms = []      # чтобы никто не напал
	for s in Parkour.SIDES:
		for back in [false, true]:
			for kind in 2:
				side = s
				rev = back
				_room(kind, "%s%s%d" % [s, "-" if back else "+", kind])
	_deep()
	_city()
	return "parkour ok=%s %s" % [bad.is_empty(), bad]


static func _room(kind: int, id: String) -> void:
	var h = g.hero
	var long := b.size.x if side in ["n", "s"] else b.size.y
	var from := long - 8
	g.props = []
	g.enemies.clear()
	g.parkour.clear()
	g.wall_known = 0
	h.inv_t = 0.0
	h.hp = h.max_hp
	h.roll_t = 0.0
	g.parkour.build(g, {"box": b, "bars": []}, side, rev, kind)
	h.pos = _at(maxf(1.6, from - 1.0), 7.0)
	_free()
	_ok("tip_" + id, not g.parkour.tip.is_empty() and g.parkour.live)
	# шагом, перекатом и рывком через край не попасть
	_go(_at(from + 1.0, 5.5))
	g.inp["move"] = _dir(0, -1)
	_tick(60)
	_ok("edge_" + id, not g.parkour.at(h.pos) and h.hp == h.max_hp, _uv())
	g.inp["roll"] = true
	_tick(8)
	g.inp["roll"] = true
	_tick(40)
	_ok("edge_roll_" + id, not g.parkour.at(h.pos) and h.hp == h.max_hp, _uv())
	# короткого пути по торцевой стене нет
	_go(_at(long - 1.2, 5.6))
	g.inp["aim"] = _at(long, 0)
	_hold(_dir(1, -0.35))
	_tick(40)
	g.inp["move"] = _dir(0.45, -1)
	_tick(90)
	_free()
	_ok("no_shortcut_" + id, _uv().y > 4.9, _uv())
	h.hp = h.max_hp
	# туда
	_go(_at(maxf(0.6, from - 2.0), 5.6))
	_ok("start_" + id, _go(_at(maxf(0.6, from - 1.4), 0.4)), _uv())
	h.breath = 1.0
	_hold(_dir(1, -0.25))
	var ran := false
	for k in 160:
		_tick()
		ran = ran or Walls.on(h)
		if kind == 1 and Walls.on(h) and _uv().x > from + JUMP:
			g.inp["move"] = _dir(1, 1)
			g.inp["roll"] = true
			_tick()
			g.inp["wall"] = false
		if ran and h.roll_t <= 0.0:
			break
	_free()
	var there := _uv()
	_ok("there_" + id, ran and h.hp == h.max_hp and there.x > long - 3.0 and there.y < 3.0, [ran, h.hp, there])
	_ok("learnt_" + id, g.wall_known == kind + 1, g.wall_known)
	_go(_at(long - 1.6, 1.6))
	# обратно
	if kind == 0:
		_go(_at(long - 1.9, 0.4))
		_hold(_dir(-1, -0.25))
	else:
		_go(_at(long - 0.4, 1.5))
		_hold(_dir(0.25, 1))
	for k in 120:
		_tick()
	_free()
	_ok("back_" + id, h.hp == h.max_hp and not g.parkour.at(h.pos) and (_uv().y > 4.8 or _uv().x < from), [h.hp, _uv()])
	# упал с одним сердцем: жив и снова у входа, на твёрдом
	h.hp = 1
	h.inv_t = 0.0
	h.roll_t = 0.0
	h.pos = _at(from + 2.0, 1.5)
	_tick(50)
	_ok("fall_" + id, h.hp == 1 and not h.dead and not g.parkour.at(h.pos) and _uv().y > 5.0 and not g._blocked(h.pos, 12.0) and g._prop_pen(h.pos, 12.0) <= 0.0, [h.hp, _uv()])
	h.hp = 3
	h.inv_t = 0.0
	h.pos = _at(from + 2.0, 1.5)
	_tick(50)
	_ok("cost_" + id, h.hp == 2, h.hp)


# в настоящем подземелье комната на месте, двери её соединены полом без провала, сундук на том берегу
static func _deep() -> void:
	for turn in 14:
		g.wall_known = turn % 3
		g.deep.floor_n = 1 if turn < 7 else 2
		g.deep._open(g)
		var list: Array = g.deep.rooms.filter(func(r): return r["kind"] == "leap")
		if turn < 7:
			_ok("first_floor", list.size() == 1)
		if list.is_empty():
			continue
		var r: Dictionary = list[0]
		var box: Rect2i = r["box"]
		for v: Vector2i in r["bars"]:
			_ok("door", not g.parkour.tiles.has(v) and not g.parkour.tiles.has(v.clamp(box.position, box.end - Vector2i.ONE)), [v, box])
		var doors: Array = r["bars"].map(func(v): return v.clamp(box.position, box.end - Vector2i.ONE))
		_ok("road", not g.lvl.astar.get_id_path(doors[0], doors[-1]).is_empty(), [box, doors, g.lvl.astar.is_point_solid(doors[0]), g.lvl.astar.is_point_solid(doors[-1])])
		var chest: Array = g.props.filter(func(p): return p.get("label", "") == "Сундук за провалом")
		_ok("chest", chest.size() == 1 and not g.parkour.at(chest[0]["pos"]))
		if chest.size() == 1:
			var path = g.lvl.astar.get_id_path(doors[0], Vector2i(floori(chest[0]["pos"].x / TS), floori(chest[0]["pos"].y / TS)))
			_ok("far", path.is_empty(), box)
		_ok("safe", not g.parkour.at(g.parkour.safe) and not g._blocked(g.parkour.safe, 12.0))


# траншея в обсерватории: та же комната посреди города. Спуск в подземелье и новый день её не портят
static func _city() -> void:
	g.deep.leave(g)
	g.wall_known = 1
	g.dest = "observatory"
	g._new_run()
	var pk = g.parkour
	_ok("city_live", pk.live and pk.tiles.size() > 25, pk.tiles.size())
	var chest: Array = g.props.filter(func(p): return p.get("label", "") == "Ящик мастера секстанта")
	_ok("city_chest", chest.size() == 1 and not pk.at(chest[0]["pos"]), chest.size())
	var steps: int = pk.marks.size()
	var holes: int = pk.tiles.size()
	g.deep.enter(g)
	_ok("deep_own", g.parkour != pk)
	g.deep.leave(g)
	g._update_play(1.0 / 60.0)
	_ok("city_back", g.parkour == pk and pk.live)
	g.town.fill(g)
	_ok("same_day", pk.marks.size() == steps and pk.tiles.size() == holes, [steps, pk.marks.size()])
	var o: Vector2 = Vector2(chest[0]["pos"]) - Vector2(26.7, 1.9) * TS      # угол двора
	b = Rect2i(Vector2i((o / TS).round()), Vector2i(28, 17))
	side = "n"
	rev = false
	var h = g.hero
	g.enemies.clear()
	g.town.people_all.clear()
	h.hp = h.max_hp
	h.inv_t = 0.0
	h.pos = _at(17.6, 3.0)
	_tick(2)
	g.enemies.clear()
	_go(_at(18.4, 0.4))
	h.breath = 1.0
	_hold(_dir(1, -0.25))
	for k in 120:
		_tick()
		g.enemies.clear()
		if Walls.on(h) and _uv().x > 20 + JUMP:
			g.inp["move"] = _dir(1, 1)
			g.inp["roll"] = true
			_tick()
			g.inp["wall"] = false
			break
	_tick(50)
	_ok("city_jump", _uv().x > 25.0 and _uv().y < 3.0 and h.hp == h.max_hp, [_uv(), h.hp])
