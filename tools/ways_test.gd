extends RefCounted
# Вся сеть ходов под городом: --scn --district=city --only=ways_test [--way=slums,net]
# Каждый ход настоящими клавишами в обоих наборах ловушек, рычаг, верёвки, арки, пересадки вагонетки, подарки, письмо друга.
static var g
static var V
static var U
static var W
static var T
static var bad := []


static func _ok(what: String, good: bool, more = "") -> void:
	if not good:
		bad.append("%s %s" % [what, str(more)])


static func _one(key: String) -> void:
	var h = g.hero
	var first: String = U.first_of(key)
	var last: String = U.last_of(key)
	U.open = {}
	U.chest = {}
	for n in [0, 31]:
		U.turn[key] = n
		g.houses.enter(g, {"id": "vault_" + key, "cell": key, "seed": 3, "kind": "vault", "trade": key, "at": h.pos, "site": [], "painted": false, "base": h.pos, "stop": first})
		U.enter(g, first)
		_ok("вошёл %s" % key, U.on(g) and not g._blocked(h.pos, 10.0), h.pos / 48.0)
		T._tick(10)
		var list: Array = V.chain(key)
		var st: Array = V.starts(key)
		for k in range(U.base(key).size() + 1, list.size() - 1):
			if n > 0 and U.MAPS[key]["tail"][k - U.base(key).size() - 1].size() == 1:
				continue
			h.hp = 6
			h.ride = null
			h.roll_t = 0.0
			h.pos = V.at(g, st[k] + 0.7, 4.5)
			T._tick(4)
			var hp0: int = h.hp
			W._room(list[k], st[k])
			print("WAYS ", key, " ", list[k], " hp ", h.hp, "/", hp0)
			if not W.bad.is_empty():
				bad.append("%s: %s" % [key, " | ".join(W.bad)])
				W.bad = []
			var rows: Array = V.room(list[k])
			for x in String(rows[0]).length():
				if n == 0 and rows[2][x] == "K" and list[k] != "hoard":      # до сундука дойти со спокойного островка
					h.hp = 6
					h.pos = V.at(g, st[k] + x + 0.5, 5.4)
					T._tick(200)
					_ok("у сундука тихо " + list[k], h.hp == 6)
					W._go(Vector2(st[k] + x + 0.5, 3.4), 90)
					T._use("under_chest")
					_ok("подарок " + key, U.gift(key))
		if n == 0:
			g.houses.leave(g, Vector2.INF, true)
	# рычаг
	var end: int = V.starts(key)[-1]
	h.hp = h.max_hp
	h.pos = V.at(g, end + 5.6, 5.3)
	T._tick(4)
	T._use("under_lever")
	_ok("рычаг " + key, U.open.has(U.tail_of(key)))
	T._tick(260)
	_ok("вагонетка приехала " + key, U.here(g) == last and V.run["cart"]["to"] < 0)
	W._go(Vector2(end + 9.6, 5.3), 200)
	W._go(Vector2(end + 9.8, 13.2), 400)
	W._go(Vector2(end + 6.9, 13.4), 300)
	T._use("under_cart")
	T._tick(60)
	for k in 1500:
		if not U.riding(g):
			break
		T._tick()
	_ok("доехал назад " + key, U.here(g) == first and h.ride == null, U.here(g))
	g.houses.leave(g, Vector2.INF, true)
	if U.EXITS.has(last):
		var p: Vector2 = U.hole(g, last)
		_ok("люк %s" % last, g.town.cells[g.town.cell_at(p)]["id"] == last and not g._blocked(p, 12.0), p / 48.0)
	U.enter_at(g, key, last)
	T._tick(4)
	h.pos = V.at(g, V.starts(key)[-1] + 3.5, 5.6)
	T._tick(2)
	T._use("rope")
	_ok("наверх " + key, not g.houses.on and (g.lvl.key == last if last != "home" else g.mode in ["lair", "win"]), [g.lvl.key, g.mode])
	if last == "home":
		T._new()


static func run(game) -> String:
	g = game
	V = g.Vaults
	U = g.Under
	T = load("res://tools/under_test.gd")
	W = load("res://tools/vaults_test.gd")
	for q in [T, W]:
		q.g = g
		q.V = V
		q.bad = []
	T.U = U
	bad = []
	V.restore(null)
	g.save_path = "user://ways_test.json"
	g.city_on = true
	g.day_n = 6
	g.daytime = true
	g.clock = 300.0
	g.jail = null
	g.houses.reset()
	T._new()
	seed(5)
	var one := []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--way="):
			one = Array(a.substr(6).split(","))
	for key in U.MAPS:
		if key != "bazaar" and (one.is_empty() or key in one):
			_one(key)
	bad.append_array(T.bad)
	if one.is_empty() or "net" in one:
		_net()
	V.restore(null)
	return "ways %s ok=%s %s" % [",".join(one), str(bad.is_empty()), " | ".join(bad)]


static func _net() -> void:
	T.bad = []
	V.restore(null)
	T._new()
	# пока ничего: из логова пешком можно начать только ход беков
	_ok("в начале", U.places() == ["home", "rich"], U.places())
	for id in U.EDGES:
		U.open[id] = true
	_ok("всё открыто", U.places().size() == 10 and U.ends().all(func(a): return U.ends().all(func(b): return not U.road(a, b).is_empty())))
	_ok("дорога", U.road("koksaray", "village") == ["koksaray", "rich", "home", "bazaar", "craft", "village"], U.road("koksaray", "village"))
	# из логова в каждое место, сама пересаживается
	for id in ["village", "observatory", "caravan", "koksaray", "palace"]:
		g.enemies = g.enemies
		U.way = id
		var clock := Time.get_ticks_msec()
		U.depart(g)
		print("WAYS вход, мс ", Time.get_ticks_msec() - clock)
		_ok("сел " + id, U.riding(g), g.houses.on)
		var n := 0
		while g.houses.on and n < 4000:
			T._tick()
			n += 1
		_ok("приехал " + id, not g.houses.on and g.lvl.key == id and U.way == "", [n, g.lvl.key])
		print("WAYS из логова: ", id, " кадров ", n)
	# сидя в вагонетке у Базара, выбирает на карте
	U.enter_at(g, "bazaar", "bazaar")
	U.sit(g)
	g.pause.open = ""
	T._tick(40)
	_ok("карта открылась сама", g.pause.open == "map" and U.choosing(g))
	U.pick = "slums"
	_ok("выбрал", U.input(g, Vector2.ZERO, false, false, true, 0) == "go" and U.way == "slums")
	g.pause.open = ""
	U.go_on(g)
	for n in 4000:
		if not g.houses.on:
			break
		T._tick()
	_ok("приехал в Трущобы", g.lvl.key == "slums", g.lvl.key)
	# арки: из одного хода в другой
	U.enter_at(g, "rich", "rich")
	var arches: Array = g.props.filter(func(p): return p["name"] == "under_arch")
	_ok("арки у беков", arches.size() == 4, arches.size())
	arches.filter(func(p): return p["towns"] == ["koksaray"])[0]["use"].call(g, {})
	_ok("прошёл в соседний ход", U.on(g) and V.run["key"] == "koksaray" and g.hero.pos.x < V.at(g, 8, 0).x, V.run.get("key", ""))
	U.open.erase("palace")
	g.houses.leave(g, Vector2.INF, true)
	U.enter_at(g, "rich", "rich")
	g.props.filter(func(p): return p["name"] == "under_arch" and p["towns"] == ["palace"])[0]["use"].call(g, {})
	_ok("чужой конец заперт", V.run["key"] == "rich")
	g.houses.leave(g, Vector2.INF, true)
	# бегом: рельсы до начала хода, дальше сам
	U.open = {"home": true, "craft": true}
	_ok("в Кишлак бегом", U.reach("village") == "run" and U.reach("observatory") == "" and U.reach("koksaray") == "")
	U.way = "village"
	U.depart(g)
	for n in 2000:
		T._tick()
		if g.hero.ride == null:
			break
	_ok("слез у начала", U.on(g) and V.run["key"] == "village" and g.hero.ride == null and U.here(g) == "craft", V.run.get("key", ""))
	g.houses.leave(g, Vector2.INF, true)
	# подарки
	U.chest = {}
	var was := [g.pause.room(g), g._quiet_k()]
	for key in U.MAPS:
		U.chest[key] = true
	_ok("подарки", g.pause.room(g) == was[0] + 2 and g._quiet_k() < was[1])
	T._new()
	_ok("сердце", g.hero.max_hp >= 6, g.hero.max_hp)
	# письмо друга: ход открывается, где бы вор ни был
	U.open = {"home": true}
	var p = g.net.Pen.new(g.net.Msg.UNDER)
	p.s.put_u16(1 | 1 << U.EDGES.keys().find("slums"))
	var l = g.net.Letter.new(p.s.data_array)
	l.u8()
	_ok("друг открыл", U.heard(g, l) and U.open.has("slums") and U.open.size() == 2, U.open)
	p = g.net.Pen.new(g.net.Msg.UNDER)
	p.s.put_u16(65535)
	l = g.net.Letter.new(p.s.data_array)
	l.u8()
	_ok("порченое письмо", not U.heard(g, l) and U.open.size() == 2)
	bad.append_array(T.bad)
