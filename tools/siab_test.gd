extends RefCounted
# Ущелье Сиаб и рыбалка: --scn --district=city --only=siab_test
# Бот проходит всё настоящими нажатиями: поток до озера, нырок в грот, скала, карниз под ветром, крюк, оба выхода, улов.
const City := preload("res://tools/city_test.gd")
const TS := 48.0
const DT := 1.0 / 60.0
static var g
static var S


static func _ok(n: String, yes: bool, more = "") -> void:
	City._say(n, yes, str(more))


static func _tick(n := 1) -> void:
	for i in n:
		g.time += DT
		g._update_play(DT)
		for k in ["roll", "throw", "interact"]:
			g.inp[k] = false


static func _u() -> Vector2:
	return g.hero.pos / TS - Vector2(g.houses.plan.vault_at)


# идти к клетке карты по прямой; true — дошёл
static func _to(x: float, y: float, secs := 12.0, r := 14.0, hold := Callable()) -> bool:
	var to: Vector2 = S.at(g, x, y)
	for i in int(secs * 60.0):
		if g.hero.pos.distance_to(to) < r:
			g.inp["move"] = Vector2.ZERO
			return true
		g.inp["move"] = (to - g.hero.pos).normalized()
		g.inp["sneak"] = false
		if hold.is_valid():
			hold.call()
		_tick()
	g.inp["move"] = Vector2.ZERO
	return false


static func _put(x: float, y: float) -> void:
	g.hero.pos = S.at(g, x, y)
	g.hero.ride = null
	g.hero.kb = Vector2.ZERO
	S.S["last"] = g.hero.pos
	S.S["vel"] = Vector2.ZERO
	S.S["numb"] = 0.0
	_tick(2)


static func run(game) -> String:
	g = game
	_all()
	return "siab ok=%s %s" % [City.bad.is_empty(), " | ".join(City.bad)]


static func _all() -> void:
	City.bad = []
	City.g = g
	S = g.Siab
	City._fresh("home")
	g.Road.whole = true
	g.tutor.finish(g)
	S.restore(null)
	g.Fishing.restore(null)
	for id in S.DOORS:
		var n: int = _posts(id).size()
		_ok("тропа стоит: " + id, n == 1, n)
	City._fresh("village")
	g.Road.whole = true
	var ps := _posts("village")
	if ps.is_empty():
		return
	g.hero.pos = ps[0]["pos"] + Vector2(0, 26)
	_tick(4)
	g.inp["interact"] = true
	_tick(4)
	_ok("E у столбика ведёт в ущелье", S.on(g), g.houses.home.get("kind", ""))
	if not S.on(g):
		return
	_ok("вход у верхней тропы, на земле", S.ch(g, g.hero.pos) == ".", _u())
	_flow()
	_grot()
	_wall()
	_wind()
	_rope()
	_fish()
	_ways()


static func _posts(id: String) -> Array:
	for c in g.lvl.cells:
		if c["id"] == id:
			return c["props"].filter(func(p): return p["name"] == "siab_path")
	return []


static func _flow() -> void:
	_put(13.0, 9.0)
	_ok("в заводь входят и плывут", _to(16.0, 9.4, 8.0) and S.ch(g, g.hero.pos) == "~", _u())
	_ok("вплавь медленнее", S.pace(g) < 0.8)
	_to(20.4, 11.4, 10.0, 24.0)
	var bumps := 0
	var worst := 0.0
	var stuck := 0.0
	var was: Vector2 = g.hero.pos
	var fell := false
	for i in 60 * 40:
		g.inp["move"] = Vector2.ZERO
		var n: float = S.S["numb"]
		_tick()
		if S.S["numb"] > n:
			bumps += 1
		fell = fell or S.ch(g, g.hero.pos) == "W"
		stuck = 0.0 if g.hero.pos.distance_to(was) > 0.4 else stuck + DT
		worst = maxf(worst, stuck)
		was = g.hero.pos
		if fell and S.ch(g, g.hero.pos) == "~":
			break
	_ok("поток сам доносит до озера", fell and S.ch(g, g.hero.pos) == "~", "%s, ударов %d, стоял %.1f с" % [_u(), bumps, worst])
	_ok("в камнях не застревает", worst < 2.5, worst)
	_ok("сердца целы", g.hero.hp >= g.hero.hp_max if "hp_max" in g.hero else true)


static func _grot() -> void:
	_put(12.0, 48.5)
	_to(9.0, 48.5, 3.0)
	_ok("поверху в грот не пускает", _u().x > 9.9, _u())
	_put(12.0, 48.5)
	g.inp["roll"] = true
	_tick(2)
	_ok("Пробел: нырнул", S.S["under"] > 0.0)
	var ok := _to(6.4, 48.5, 5.0)
	_ok("под водой проплыл в грот и вынырнул", ok and S.S["under"] == 0.0, _u())
	var coins: int = g.hero.coins
	_to(4.0, 48.2, 4.0, 20.0)
	g.inp["interact"] = true
	_tick(4)
	_ok("сундук в гроте открыт", g.hero.coins > coins, g.hero.coins - coins)
	_put(12.0, 48.5)
	g.inp["roll"] = true
	_tick(int(60 * (S.AIR + 0.6)))
	_ok("воздух кончился: вынырнул сам", S.S["under"] == 0.0 and S.ch(g, g.hero.pos) == "~")


static func _wall() -> void:
	var hits := 0
	_put(40.5, 44.2)
	var dodge := func():
		for q in S.S["stones"]:
			if q["t"] > 0.2 and q["t"] < 1.5 and absf(q["x"] - g.hero.pos.x) < 36.0:
				var side: float = 1.0 if q["x"] < g.hero.pos.x else -1.0
				if S.ch(g, g.hero.pos + Vector2(side * 40.0, 0)) != "C":
					side = -side
				g.inp["move"] = Vector2(side, 0)
				g.inp["roll"] = S.S["hop_t"] <= 0.0
	_ok("залез на первую стену", _to(40.5, 31.5, 25.0, 14.0, dodge), _u())
	var u := _u()
	_ok("дарового крюка на уступе нет", not g.props.any(func(p): return p["name"] == "siab_hook"), u)
	S.hook = true      # крюк куют у Равшана (kuznya_test.gd)
	# стоять под камнем
	_put(40.5, 38.0)
	var y: float = g.hero.pos.y
	for i in 60 * 8:
		_tick()
		if S.S["numb"] > 0.4:
			hits += 1
			break
	_ok("камень сбивает, если не уйти", hits > 0 and g.hero.pos.y >= y, g.hero.pos.y - y)
	_put(47.0, 30.0)
	_ok("вторая стена", _to(46.6, 18.2, 25.0, 14.0, dodge), _u())


static func _wind() -> void:
	_put(44.6, 17.5)
	S.S["wind"] = 0.0
	var calm := func():
		var t := fmod(S.S["wind"], S.WIND[0] + S.WIND[1] + S.WIND[2])
		if t > S.WIND[0] - 0.1:
			g.inp["move"] = Vector2.ZERO
			g.inp["sneak"] = true
	_ok("карниз пройден, ветер переждал", _to(36.6, 16.6, 30.0, 16.0, calm), _u())
	g.inp["sneak"] = false
	_put(44.6, 17.5)
	_put(41.0, 17.5)
	S.S["safe"] = S.at(g, 45.0, 17.5)
	for i in 60 * 6:
		_tick()
	_ok("не пригнулся: сдуло назад, а не насмерть", not g.hero.dead and _u().distance_to(Vector2(45.0, 17.5)) < 1.0, _u())


static func _rope() -> void:
	for r in S.RINGS:
		for k in 2:
			_put(r[1 + k].x, r[1 + k].y)
			_ok("под кольцом подсказка", g.near.get("label", "") == "Забросить крюк" if g.get("near") is Dictionary else true, g.get("near"))
			g.inp["interact"] = true
			_tick(3)
			var flew: bool = g.hero.ride != null
			_tick(110)
			_ok("перелетел на крюке", flew and g.hero.ride == null and _u().distance_to(r[2 - k]) < 0.8 and S.ch(g, g.hero.pos) == ".", _u())
	_put(47.2, 5.6)
	g.inp["interact"] = true
	_tick(4)
	_ok("сундук на утёсе открыт", S.got.has("nest"))
	S.hook = false
	_put(39.0, 6.2)
	g.inp["interact"] = true
	_tick(4)
	_ok("без крюка не летит", g.hero.ride == null)
	S.hook = true


static func _fish() -> void:
	var F = g.Fishing
	seed(7)
	var got := 0
	for k in 14:
		_put(S.FISHING[k % 3].x, S.FISHING[k % 3].y + 0.3)
		g.inp["interact"] = true
		_tick(3)
		if k < 3:
			_ok("удочка заброшена в воду", F.on(g) and S.wet(S.ch(g, F.R["bob"])), S.FISHING[k])
		if not F.on(g):
			continue
		var n: int = _sum(F.caught)
		for i in 60 * 40:
			if not F.on(g):
				break
			if F.R["st"] == "bite" and F.R["t"] > 0.25:
				g.inp["interact"] = true
			if F.R["st"] == "pull":      # рука человека: с запасом на разгон
				F.force = 1 if F.R["x"] + F.R["v"] * 0.35 < F.R["z"] else 0
			_tick()
		F.force = 0
		got += _sum(F.caught) - n
	_ok("рыба ловится, если держать метку", got >= 11, "%d из 14: %s" % [got, F.caught])
	var fish: int = g.den.have(g, "fish")
	_ok("сазан лежит на кухне", fish == int(F.caught.get("sazan", 0)) and fish > 0, fish)
	_ok("остальной улов в сумке", g.hero.bag.filter(func(b): return String(b.get("id", b.get("good", ""))).begins_with("f_")).size() > 0, g.hero.bag.slice(0, 2))
	# не держать вовсе: уходит
	_put(S.FISHING[0].x, S.FISHING[0].y + 0.3)
	var was := _sum(F.caught)
	g.inp["interact"] = true
	_tick(3)
	for i in 60 * 30:
		if not F.on(g):
			break
		if F.R["st"] == "bite":
			g.inp["interact"] = true
		_tick()
	F.force = -1
	_ok("не держал: рыба ушла", _sum(F.caught) == was and g.hero.ride == null)
	g.inp["interact"] = true
	_tick(20)
	g.inp["move"] = Vector2(-1, 0)
	_tick(30)
	g.inp["move"] = Vector2.ZERO
	_ok("шагнул: удочку убрал", g.hero.ride == null and not F.on(g))
	g.larder["oil"] = 2
	_ok("жареную рыбу можно сварить", g.den.can_cook(g, "baliq"))
	for id in ["fish_sazan", "fish_usach", "fish_forel", "fish_som", "baliq"]:
		_ok("рисунок " + id, F.art(id) != null)


static func _sum(d: Dictionary) -> int:
	var n := 0
	for k in d:
		n += int(d[k])
	return n


static func _ways() -> void:
	var a: Dictionary = S.data().duplicate(true)
	var b: Dictionary = g.Fishing.data().duplicate(true)
	S.restore(JSON.parse_string(JSON.stringify(a)))
	g.Fishing.restore(JSON.parse_string(JSON.stringify(b)))
	_ok("крюк, сундуки и улов сохраняются", S.hook and S.got.size() == 2 and _sum(g.Fishing.caught) == _sum(b))
	S.restore("мусор")
	_ok("битое сохранение не ломает", not S.hook)
	g.houses.leave(g)
	for side in ["village", "craft"]:
		for to in ["village", "craft"]:
			City._fresh(side)
			g.Road.whole = true
			_tick(2)
			S.go(g, side, g.hero.pos)
			_tick(2)
			var q: Vector2 = S.GATES[to]
			_put(q.x, q.y + 0.6)
			g.inp["interact"] = true
			_tick(5)
			var cell: String = g.lvl.key
			_ok("%s → %s" % [side, to], not g.houses.on and not S.on(g) and not g._blocked(g.hero.pos, 13.0), "%s %s" % [cell, g.hero.pos / TS])
