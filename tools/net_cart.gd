extends RefCounted
# Вагонетка вдвоём (net_test.gd, часть cart): друг садится, правит и сходит, оба в одной, хозяин в городе, рельсы сняли под седоком, обрыв на ходу.
var t
var g


func _init(test) -> void:
	t = test
	g = test.g


func R():
	return g.Yard.Burrow.Gears.Rails


func _rmb() -> void:
	for down in [true, false]:
		var m := InputEventMouseButton.new()
		m.button_index = MOUSE_BUTTON_RIGHT
		m.pressed = down
		m.position = Vector2(640, 500)
		m.global_position = m.position
		Input.parse_input_event(m)
		for k in 3:
			await t.process_frame


func _stand_by(c: Vector2i, low := -22) -> void:
	await t._until(func(): return g.den.crawl <= 0.0, 20.0)
	g.den.pos = g.Yard.Burrow.foot(c) + Vector2(0, low)
	await t._wait(0.3)


func _still() -> bool:
	return R().carts.all(func(w): return not w["go"])


# у обоих одно и то же: где стоят и кто в какой
func _mark(tag: String) -> void:
	await t._until(_still, 12.0)
	await t._wait(0.5)
	var r = R()
	var mine = r.rider if t.who == "host" else r.pal
	var his = r.pal if t.who == "host" else r.rider
	print("NET_SET %s вагонетка_%s %s" % [t.who, tag, r.carts.map(func(w): return [int(w["id"]), w["c"], w["cargo"].size(), is_same(w, mine), is_same(w, his)])])


func build() -> void:
	var U = g.Yard.Burrow
	var had: int = g.bank
	g.bank = 5000
	U.Rooms.open(g, "machine")
	g.bank = had
	for k in U.lot["blocks"].keys():
		if U.Grow.rect("machine").has_point(U.cell(k)):
			U.lot["blocks"].erase(k)
	for x in range(25, 31):
		for y in [1, 4]:
			U.lot["blocks"]["%d,%d" % [x, y]] = ["rail", 2]
	for x in range(24, 31):
		U.lot["blocks"]["%d,6" % x] = ["rail", 2]
	for y in [2, 3]:
		for x in [25, 30]:
			U.lot["blocks"]["%d,%d" % [x, y]] = ["rail", 2]
	for q in [[23, 0], [32, 0], [23, 5], [32, 5], [27, 2]]:
		U.lot["blocks"]["%d,%d" % q] = ["lantern", int(g.Yard.B.LIST["lantern"]["hp"])]
	U.rebuild()
	R().carts = [R().make("25,1", 0), R().make("28,6", 0)]
	R().carts[1]["cargo"] = [U.Gears.Depot.raw("ore", 5), U.Gears.Depot.raw("copper", 4)]


func host() -> void:
	t._home()
	build()
	await _stand_by(Vector2i(28, 3))
	t._ok("друг дома", await t._until(func(): return g.net.den.friend_here(g), 30.0))
	t._ok("друг сел", await t._until(func(): return R().pal != null, 20.0) and R().pal["c"] == "25,1" and not g.Cosy.on())
	t._ok("друг поехал", await t._until(func(): return R().pal != null and R().pal["go"], 10.0))
	await t._film(2.0)
	await _mark("друг_катался")
	await t._wait(1.5)
	# к нему в ту же вагонетку
	var c: Vector2i = g.Yard.Burrow.cell(R().pal["c"])
	await _stand_by(c + Vector2i(0, 1 if c.y != 1 else -1))
	await _rmb()
	t._ok("вдвоём в одной", await t._until(func(): return R().rider != null and is_same(R().rider, R().pal), 5.0), [g.den.pos, c, g.den.nearest(g.den.objects(g)).get("kind", ""), g.lair_msg, R().rider != null, g.pause.open])
	await t._film(0.6)
	var ways: Array = R().links(R().rider["c"])
	var from: Vector2 = g.den.pos
	await t._act([[KEY_D, KEY_S, KEY_A, KEY_W][ways[0]]], 0.5)
	await t._film(1.6)
	t._ok("хозяин везёт обоих", g.den.pos.distance_to(from) > 60.0 or R().rider["trip"] > 3)
	await _mark("вдвоём")
	await t._wait(1.5)
	await t._key(KEY_E)
	t._ok("сошёл", not g.Cosy.on() and R().rider == null and R().pal != null)
	t._ok("друг сошёл", await t._until(func(): return R().pal == null, 10.0))
	await _mark("пустые")
	# сели одновременно в другую
	await _stand_by(Vector2i(28, 5), 14)
	await _seat_time()
	await _rmb()
	t._ok("разом сели оба", await t._until(func(): return R().rider != null and is_same(R().rider, R().pal), 6.0))
	await t._wait(0.6)
	await _mark("разом")
	await t._wait(1.5)
	await t._key(KEY_E)
	# рельс из-под друга: вагонетка в сумку, груз домой
	await t._wait(0.8)
	var had: int = g.Yard.stock(g, "cart")
	var ore: int = g.Yard.have(g, "ore")
	g.Yard.Burrow.lot["blocks"].erase(R().pal["c"])
	g.Yard.Burrow.rebuild()
	t._ok("рельсы сняли, ничего не пропало", await t._until(func(): return R().carts.size() == 1 and R().pal == null, 3.0) and g.Yard.stock(g, "cart") == had + 1 and g.Yard.have(g, "ore") == ore + 5, [R().carts.size(), g.Yard.stock(g, "cart"), had])
	for x in range(25, 31):
		g.Yard.Burrow.lot["blocks"]["%d,6" % x] = ["rail", 2]
	g.Yard.Burrow.rebuild()
	# друг сел в первую, хозяин ушёл в город
	t._ok("друг снова сел", await t._until(func(): return R().pal != null, 15.0))
	g._new_run()
	g.scene = null
	var id: String = R().pal["c"]
	t._ok("хозяин в городе, друг катается", g.mode == "play" and await t._until(func(): return R().pal != null and R().pal["c"] != id, 12.0), g.mode)
	# обрыв на ходу
	t._ok("друг пропал", await t._until(func(): return not g.net.there, 40.0))
	await t._wait(1.0)
	t._ok("место свободно, вагонетка цела", R().pal == null and R().carts.size() == 1)
	t._ok("докатилась и стоит", await t._until(_still, 10.0), R().carts)
	t._home()
	await t._wait(1.2)
	t._ok("в ней можно ездить", R().ride(g, R().carts[0]) and g.Cosy.on())
	await t._key(KEY_E)


# по часам: обе копии на одном компьютере
func _seat_time() -> void:
	await t._until(func(): return int(Time.get_unix_time_from_system() * 10.0) % 40 == 0, 6.0)


func guest() -> void:
	t._home()
	t._ok("вагонетки видны", await t._until(func(): return R().carts.size() == 2 and g.net.den.friend_here(g), 30.0), R().carts.size())
	t._ok("груз виден", R().carts.any(func(w): return w["cargo"].size() == 2))
	await _stand_by(Vector2i(24, 1))
	await t._wait(1.2)
	await _rmb()
	t._ok("сел сам", await t._until(func(): return R().rider != null and g.Cosy.on(), 5.0), g.den.pos)
	await t._film(0.5)
	var from: Vector2 = g.den.pos
	t._press(KEY_D, true)
	await t._film(0.4)
	t._press(KEY_D, false)
	var was: Vector2 = g.den.pos
	var jump := 0.0
	var way := 0.0
	var end: int = Time.get_ticks_msec() + 2600
	var last := Time.get_ticks_msec()
	while Time.get_ticks_msec() < end:
		await t._film(0.01)
		var now := Time.get_ticks_msec()
		jump = maxf(jump, g.den.pos.distance_to(was) - 0.3 * float(now - last))
		way += g.den.pos.distance_to(was)
		was = g.den.pos
		last = now
	t._ok("едет сам", way > 200.0, way)
	t._ok("едет ровно", jump < 26.0, jump)
	await _mark("друг_катался")
	t._ok("хозяин подсел", await t._until(func(): return R().pal != null and is_same(R().pal, R().rider), 15.0))
	await t._film(3.0)
	await _mark("вдвоём")
	t._ok("хозяин сошёл", await t._until(func(): return R().pal == null, 10.0) and R().rider != null)
	await t._wait(0.5)
	await t._key(KEY_E)
	t._ok("сошёл сам", await t._until(func(): return R().rider == null and not g.Cosy.on(), 5.0) and g.Yard.Burrow.clear_at(g.den.pos))
	await _mark("пустые")
	await _stand_by(Vector2i(28, 5), 14)
	await _seat_time()
	await _rmb()
	t._ok("разом сели оба", await t._until(func(): return R().rider != null and is_same(R().rider, R().pal), 6.0))
	await t._wait(0.6)
	await _mark("разом")
	t._ok("рельсы сняли: на ногах", await t._until(func(): return R().carts.size() == 1 and R().rider == null and not g.Cosy.on(), 12.0) and g.Yard.Burrow.clear_at(g.den.pos), [R().carts.size(), g.den.pos])
	await t._wait(1.6)
	var c: Vector2i = g.Yard.Burrow.cell(R().carts[0]["c"])
	await _stand_by(c + Vector2i(0, 1 if c.y != 1 else -1))
	await _rmb()
	t._ok("снова сел", await t._until(func(): return R().rider != null, 6.0), [c, g.den.pos])
	t._ok("хозяин ушёл", await t._until(func(): return not g.net.den.friend_here(g), 12.0))
	from = g.den.pos
	var ways: Array = R().links(R().rider["c"])
	t._press([KEY_D, KEY_S, KEY_A, KEY_W][ways[0]], true)
	await t._until(func(): return g.den.pos.distance_to(from) > 110.0, 8.0)
	t._press([KEY_D, KEY_S, KEY_A, KEY_W][ways[0]], false)
	t._ok("без хозяина едет", g.den.pos.distance_to(from) > 100.0 and R().rider != null, g.den.pos.distance_to(from))
	# и вышел на полном ходу: дальше проверяет хозяин


# ---------- съёмка: оба экрана рядом (--part=ride --pics=ПАПКА) ----------

func film_host() -> void:
	g.menu.Opt.put("quality", "light")
	g.menu.Opt.apply(g)
	t._home()
	build()
	await _stand_by(Vector2i(28, 2), 20)
	await t._until(func(): return g.net.den.friend_here(g), 60.0)
	await t._until(func(): return R().pal != null, 60.0)
	await t._film(2.0)
	await t._until(_still, 30.0)
	await t._film(1.0)
	var c: Vector2i = g.Yard.Burrow.cell(R().pal["c"])
	await _stand_by(c + Vector2i(0, 1 if c.y != 1 else -1))
	await t._film(0.6)
	await _rmb()
	await t._film(1.5)
	for k in 3:
		var ways: Array = R().links(R().rider["c"])
		await t._act([[KEY_D, KEY_S, KEY_A, KEY_W][ways[1]]], 0.3)
		await t._film(5.0)
	await t._film(2.0)


func film_guest() -> void:
	g.menu.Opt.put("quality", "light")
	g.menu.Opt.apply(g)
	t._home()
	await t._until(func(): return R().carts.size() == 2 and g.net.den.friend_here(g), 60.0)
	await _stand_by(Vector2i(24, 1))
	await t._film(1.5)
	await _rmb()
	await t._until(func(): return R().rider != null, 10.0)
	await t._film(1.0)
	await t._act([KEY_D], 0.4)
	await t._film(32.0)
