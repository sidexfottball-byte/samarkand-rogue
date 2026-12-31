extends RefCounted
# Ходы под городом: --scn --district=city --only=under_test
# Весь ход с Базара к мастерам настоящими клавишами, оба рычага, вагонетка туда и обратно, логово, карта, награды, сюжет, сохранение.
static var g
static var V
static var U
static var W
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


static func _loc() -> Vector2:
	return (g.hero.pos - V.at(g, 0, 0)) / 48.0


static func _use(name: String) -> void:
	var t: Dictionary = g._interact_target(true)
	_ok("под рукой " + name, t.get("obj", {}).get("name", "") == name, t.get("label", "-"))
	g._interact()
	_tick(2)


static func _new() -> void:
	g.dest = "home"
	g._new_run()
	g.mode = "play"
	g.scene = null
	g.hero.pets = []


static func _ride(most := 900) -> int:
	for k in most:
		_tick()
		if not g.houses.on or g.hero.ride == null:
			return k
	return most


static func _rooms(key: String, from_room: int, seed_: int) -> void:
	U.turn[key] = seed_
	var back: Vector2 = g.hero.pos
	g.houses.enter(g, {"id": "vault_" + key, "cell": key, "seed": 3, "kind": "vault", "trade": key, "at": back, "site": [], "painted": false, "base": back, "stop": key})
	U.enter(g, "")
	_tick(10)
	var list: Array = V.chain(key)
	var st: Array = V.starts(key)
	for k in range(from_room, list.size() - 1):
		g.hero.hp = 6
		g.hero.ride = null
		g.hero.roll_t = 0.0
		g.hero.pos = V.at(g, st[k] + 0.7, 4.5)
		_tick(4)
		W._room(list[k], st[k])
	_ok("комнаты подряд %d" % seed_, W.bad.is_empty(), " | ".join(W.bad))
	W.bad = []


static func run(game) -> String:
	g = game
	V = g.Vaults
	U = g.Under
	W = load("res://tools/vaults_test.gd")
	W.g = g
	W.V = V
	W.bad = []
	bad = []
	V.restore(null)
	g.save_path = "user://under_test.json"
	g.city_on = true
	g.day_n = 6
	g.daytime = true
	g.clock = 300.0
	g.jail = null
	g.houses.reset()
	_new()
	seed(5)
	var h = g.hero
	var town = g.town
	for name in U.ROOMS:
		_ok("строки " + name, U.ROOMS[name].all(func(r): return String(r).length() == String(U.ROOMS[name][0]).length()))

	# ---- пока ничего не пройдено
	_ok("из логова только дверь", U.places() == ["home", "rich"], U.places())
	g.town.stream(g, 9.0)
	var hole: Vector2 = U.hole(g, "craft")
	_ok("дальний люк", g.town.cell_of("craft").get("props", []).any(func(p): return p["name"] == "under_hatch"))
	_ok("люк в клетке мастеров", g.town.cells[g.town.cell_at(hole)]["id"] == "craft" and not g._blocked(hole, 12.0), hole / 48.0)
	U._down(g, "craft", {})
	_ok("снизу заперто", not g.houses.on)

	# ---- весь новый ход, оба набора ловушек
	V.go(g, "bazaar", h.pos)
	_ok("вошёл с начала", U.on(g) and _loc().x < 3.0, _loc())
	var st: Array = V.starts("bazaar")
	var fork: int = st[V.SETS["bazaar"]["rooms"].size()]
	var at: Array = U.stops("bazaar")
	_ok("решётки закрыты", V.run["bars_of"].size() == 2 and V.run["bars_of"].values().all(func(q): return q.size() == 3 and q[0]["up"] == 0.0), V.run["bars_of"].keys())
	h.pos = V.at(g, fork + 13.0, 5.5)
	W._go(Vector2(fork + 13.0, 12.9), 300)
	_ok("спуск к рельсам", _loc().y > 11.0, _loc())
	W._go(Vector2(fork + 22.0, 12.9), 200)
	_ok("решётка держит", _loc().x < fork + 17.5, _loc())
	W._go(Vector2(fork + 13.0, 12.9), 200)
	W._go(Vector2(fork + 13.0, 5.5), 300)
	# приз сюжета на месте
	W._go(Vector2(fork + 4.2, 4.6), 300)
	h.face = 0.0
	_use("vault_stand")
	_ok("дело сюжета", V.got.has("bazaar") and g.Road.done(g, "vault:bazaar"))
	W._go(Vector2(fork + 8.4, 5.4), 200)
	_use("under_lever")
	_ok("первый рычаг", U.open.has("home") and not U.open.has("craft"))
	_tick(240)
	_ok("вагонетка приехала", V.run["cart"]["n"] == 1 and V.run["cart"]["to"] == -1 and absf(V.run["cart"]["x"] - V.at(g, at[1], 0).x) < 1.0)
	_ok("решётка ушла", V.run["bars_of"]["home"][0]["cols"].is_empty() and not V.run["bars_of"]["craft"][0]["cols"].is_empty())
	_ok("из логова уже можно", U.reach("bazaar") == "ride" and U.reach("craft") == "run")
	g.houses.leave(g, Vector2.INF, true)
	_ok("вернулся на Базар", h.pos.distance_to(U.hole(g, "bazaar")) < 60.0, h.pos / 48.0)
	U.open.erase("home")
	for n in [0, 31]:
		_rooms("bazaar", V.SETS["bazaar"]["rooms"].size() + 1, n)
		if n == 0:
			g.houses.leave(g, Vector2.INF, true)
	U.open["home"] = true
	# рычаг в конце
	st = V.starts("bazaar")
	at = U.stops("bazaar")
	h.pos = V.at(g, st[-1] + 5.6, 5.3)
	_tick(4)
	_use("under_lever")
	_ok("второй рычаг", U.open.has("craft"))
	_tick(260)
	_ok("вагонетка у мастеров", V.run["cart"]["n"] == 2, V.run["cart"]["n"])

	# ---- вверх к мастерам и обратно на вагонетке
	h.pos = V.at(g, st[-1] + 3.5, 5.6)
	_tick(2)
	_use("rope")
	_ok("вылез у мастеров", not g.houses.on and g.town == town and g.lvl.key == "craft" and not g._blocked(h.pos, 10.0), [g.lvl.key, h.pos / 48.0])
	_tick(5)
	_ok("стоит у люка", h.pos.distance_to(U.hole(g, "craft")) < 40.0)
	h.pos = U.hole(g, "craft")
	_tick(2)
	_use("under_hatch")
	_ok("спустился", U.on(g) and V.run["cart"]["n"] == 2)
	st = V.starts("bazaar")      # день тот же, но выше проверялись другие наборы ловушек
	at = U.stops("bazaar")
	W._go(Vector2(at[2] + 3.0, 5.5), 300)
	W._go(Vector2(at[2] + 3.0, 13.2), 400)
	W._go(Vector2(at[2] + 0.4, 13.4), 300)
	_ok("дошёл до вагонетки", _loc().distance_to(Vector2(at[2] + 0.4, 13.4)) < 0.4, [_loc() - Vector2(at[2], 0), V.run["cart"]["prop"]["pos"] - h.pos, V.run["cart"]["prop"]["kind"], V.run["cart"]["prop"]["label"]])
	_use("under_cart")
	_ok("сел", U.riding(g))
	_tick(60)
	_ok("дорог две: открылась карта", g.pause.open == "map" and U.choosing(g))
	U.pick = "bazaar"
	U.input(g, Vector2.ZERO, false, false, true, 0)
	g.pause.open = ""
	U.go_on(g)
	_ok("поехал", V.run["cart"]["to"] == 1)
	_ride()
	_ok("вылез на Базаре", not g.houses.on and g.lvl.key == "bazaar", g.lvl.key)
	U.enter_at(g, "bazaar", "bazaar")
	U.sit(g)
	_tick(60)
	_ok("развилка: сидит и ждёт", U.riding(g) and V.run["cart"]["n"] == 1 and V.run["cart"]["to"] < 0 and g.pause.open == "")
	g.inp["move"] = Vector2.LEFT
	_tick(3)
	g.inp["move"] = Vector2.ZERO
	var took := _ride()
	_ok("доехал до логова", V.run["cart"]["n"] == 0 and h.ride == null and took < 480, [took, V.run["cart"]["n"]])
	W._go(Vector2(at[0] - 4.0, 13.3), 200)
	W._go(Vector2(2.6, 12.0), 200)
	_use("ladder")
	_ok("в логове", g.mode in ["lair", "win"] and not g.houses.on, g.mode)

	# ---- из логова по карте
	g._enter_lair()
	g.den.crawl = 0.0
	g.pause.open_map(g)
	_ok("у туннеля карта ходов", U.page(g) and g.pause.open == "map")
	U.pick = "craft"
	g.pause._map_mouse = Vector2.ZERO
	g.inp["interact"] = true
	g.pause._update_map(g, Vector2.ZERO, false)
	g.inp["interact"] = false
	_ok("выбрал и пошёл", g.den.leaving >= 0.0 and g.pause.open == "" and U.way == "craft")
	for n in 40:
		if g.mode == "lair":
			g.den.update(g, 0.05)
	h = g.hero
	h.pets = []
	_ok("сразу в вагонетке", U.on(g) and U.riding(g) and V.run["cart"]["to"] == 2, [g.mode, g.houses.on])
	took = _ride(1400)
	_ok("сам вылез у мастеров", not g.houses.on and g.lvl.key == "craft", [took, g.lvl.key])
	_ok("дорога в секундах", took < 900, took)
	print("UNDER из логова к мастерам, кадров: ", took)

	# ---- у развилки не застрять: от верёвки до рельсов по прямой
	U.enter_at(g, "bazaar", "bazaar")
	_tick(5)
	var x0: float = _loc().x
	g.inp["move"] = Vector2.RIGHT
	_tick(130)
	g.inp["move"] = Vector2.DOWN
	_tick(130)
	g.inp["move"] = Vector2.ZERO
	_ok("прямая дорога к вагонетке", _loc().x > x0 + 7.0 and _loc().y > 11.5, _loc() - Vector2(x0, 0))
	g.houses.leave(g, Vector2.INF, true)

	# ---- закрытый квартал: пускает, не выкидывает, сюжет цел
	g.Road.whole = false
	g.Road.step = 1
	g.Road.kept = []
	_ok("квартал закрыт", not g.Road.open(g, "craft"))
	U.enter_at(g, "bazaar", "bazaar")
	U.up(g, "craft")
	var p0: Vector2 = h.pos
	_tick(30)
	_ok("стража не выкинула", g.lvl.key == "craft" and h.pos.distance_to(p0) < 30.0, [g.lvl.key, h.pos.distance_to(p0)])
	_ok("место не открылось", not g.Road.open(g, "craft") and g.Road.step == 1)
	g.Road.whole = true

	# ---- E у туннеля: своя дверь, даже если прошлый раз выходил в другое место
	g._enter_lair()
	g.den.crawl = 0.0
	g.dest = "bazaar"
	g.den.objects(g).filter(func(o): return o["kind"] == "exit")[0]["act"].call()
	for n in 40:
		if g.mode == "lair":
			g.den.update(g, 0.05)
	_ok("пешком от своей двери", g.mode == "play" and g.lvl.key == "home", g.lvl.key)
	h = g.hero
	h.pets = []

	# ---- погоня
	h.pos = U.hole(g, "bazaar")
	g.town.stream(g, 9.0)
	var e = g._enemy("guard", h.pos.x / 48.0 + 2.0, h.pos.y / 48.0, [])
	e.state = "chase"
	V.go(g, "bazaar", h.pos)
	_ok("за вором не лезут", g.houses.cop_t < 0.0)
	_ok("вниз сразу к развилке", absf(_loc().x - st[V.SETS["bazaar"]["rooms"].size()]) < 8.0, _loc())
	U.up(g, "craft")
	_ok("след потерян", e.state != "chase" and not g.wanted)

	# ---- сундук один раз, мелочь с перерывом
	U.enter_at(g, "bazaar", "bazaar")
	var box: Array = g.props.filter(func(p): return p["name"] == "under_chest")
	_ok("сундук стоит", box.size() == 1 and box[0]["kind"] == "use")
	var had: int = h.coins
	U._open(g, "bazaar", box[0])
	U._open(g, "bazaar", box[0])
	_ok("сундук один раз", h.coins == had + 60 and U.gift("bazaar") and box[0]["kind"] == "deco", h.coins - had)
	h.hp = 4
	g.parkour.out(g)
	var first: int = h.hp
	g.parkour.out(g)
	_ok("перчатки берегут один раз", first == 4 and h.hp == 3, [first, h.hp])
	g.houses.leave(g, Vector2.INF, true)
	V.go(g, "bazaar", h.pos)
	_ok("сундук пустой навсегда", g.props.filter(func(p): return p["name"] == "under_chest")[0]["kind"] == "deco")
	g.houses.leave(g, Vector2.INF, true)
	var got := 0
	var empty := 0
	U.trove = {}
	for d in range(10, 210):
		g.day_n = d
		U.lay(g, "bazaar")
		var n: int = U.trove["bazaar"]["left"].size()
		got += n
		if int(U.trove["bazaar"]["day"]) == d and n == 0:
			empty += 1
		if n > 0:      # забрал всё сразу
			U.trove["bazaar"]["left"] = []
			U.trove["bazaar"]["day"] = d
	_ok("мелочи в меру", got >= 40 and got <= 50 * 3 and empty > 2, [got, empty])
	g.day_n = 300
	U.lay(g, "bazaar")
	U.trove["bazaar"]["left"] = [[1, "coins", 7]]
	V.go(g, "bazaar", h.pos)
	var bits: Array = g.props.filter(func(p): return p["name"] == "under_bit")
	_ok("мелочь лежит", bits.size() == 1, bits.size())
	had = h.coins
	if not bits.is_empty():
		bits[0]["use"].call(g, bits[0])
	_ok("взял", h.coins == had + 7 and U.trove["bazaar"]["left"].is_empty())
	g.houses.leave(g, Vector2.INF, true)

	# ---- сохранение, старая игра, мусор
	var kept: Dictionary = JSON.parse_string(JSON.stringify(V.data()))
	V.restore(kept)
	_ok("сохранение", U.open.size() == 2 and U.gift("bazaar") and U.chest.has("bazaar") and U.trove.has("bazaar"), U.data())
	V.restore({"got": ["bazaar"], "last": {"bazaar": 3}})
	_ok("старая игра: до Базара рельсы", U.open.keys() == ["home"] and not U.gift("bazaar"))
	V.restore({"got": [], "last": {}})
	_ok("старая игра без лаза", U.open.is_empty())
	V.restore({"got": [], "last": {}, "under": {"open": ["x", 3], "chest": 7, "gloves": 1, "trove": {"bazaar": {"left": [[1], "a"], "day": "z"}, "q": 2}}})
	_ok("мусор", U.open.is_empty() and U.chest.is_empty() and not U.gift("bazaar"))
	V.restore(null)
	return "under ok=%s %s" % [str(bad.is_empty()), " | ".join(bad)]
