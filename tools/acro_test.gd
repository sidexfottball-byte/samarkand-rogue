extends RefCounted
# Акробатика настоящими кнопками: --scn --district=city --only=acro_test
# Перекладина, столб, от стены к стене. Комнаты целиком проходит и vaults_test, он зовёт отсюда bars().
static var g
static var V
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


static func _still() -> void:
	g.inp["move"] = Vector2.ZERO
	g.inp["wall"] = false


# по перекладинам направо до клетки goal. Качается клавишей и отпускает, когда круг стал золотым
static func bars(game, goal: float, most := 2400) -> bool:
	g = game
	V = g.Vaults
	var falls := 0
	var hp0: int = g.hero.hp
	for k in most:
		var h = g.hero
		if h.hp < hp0:
			falls += 1
			_still()
			_tick(80)
			h.hp = 6
			hp0 = 6
			if falls > 3:
				return false
			continue
		if _loc().x >= goal and h.ride == null and h.roll_t <= 0.0:
			_still()
			return true
		g.inp["move"] = Vector2(1.0, clampf((4.5 - _loc().y) * 2.0, -0.5, 0.5)).normalized() if h.ride == null else Vector2.RIGHT
		g.inp["wall"] = true
		if g.Acro.on(h) and h.ride.get("good", false) and h.ride["w"] > 0.0 and h.ride["mark"]["at"].x - h.pos.x > 110.0:
			g.inp["wall"] = false
		_tick()
	return false


# со столба на верный островок (знак y) и дальше на пол
static func poles(game, x0: int, most := 2400) -> bool:
	g = game
	V = g.Vaults
	var goals := [[Vector2(10.0, 3.0), Vector2(10.6, 3.4)], [Vector2(18.0, 6.0), Vector2(18.5, 5.5)]]
	for q in goals:
		var want: Vector2 = V.at(g, x0 + q[0].x, q[0].y)
		var next: Vector2 = V.at(g, x0 + q[1].x, q[1].y)
		var ok := false
		var flew := false
		for k in most:
			var h = g.hero
			g.inp["wall"] = not flew
			g.inp["move"] = Vector2.RIGHT
			if g.Acro.on(h) and h.ride.get("good", false) and h.ride["mark"]["at"].distance_to(want) < 62.0:
				g.inp["wall"] = false
				flew = true
			_tick()
			if h.ride == null and h.roll_t <= 0.0 and h.pos.distance_to(want) < 70.0:
				ok = true
				break
		if not ok:
			return false
		g.inp["wall"] = false
		for k in 60:
			g.inp["move"] = g.hero.pos.direction_to(next)
			_tick()
			if g.hero.pos.distance_to(next) < 5.0:
				break
	# последний прыжок Пробелом
	g.inp["move"] = Vector2.RIGHT
	for k in 60:
		_tick()
		if g.parkour.at(g.hero.pos + Vector2(18, 0)):
			break
	g.inp["roll"] = true
	_tick(50)
	_still()
	return _loc().x > x0 + 21.5 and g.hero.hp == 6


# дойти шагом до точки в клетках комнаты
static func _walk(to: Vector2) -> void:
	g.inp["wall"] = false
	var goal: Vector2 = V.at(g, to.x, to.y)
	for k in 240:
		if g.hero.pos.distance_to(goal) < 5.0:
			break
		g.inp["move"] = g.hero.pos.direction_to(goal)
		_tick()
	g.inp["move"] = Vector2.ZERO
	_tick(2)


# бежит по стене и у ниши перепрыгивает на другую: сперва вниз, потом вверх
static func shaft(game, x0: int) -> bool:
	g = game
	V = g.Vaults
	if not _legs(x0, [[Vector2(3.6, 4.4), Vector2(3.32, 5.3), 8.7, 13.2, Vector2.DOWN], [Vector2(10.6, 14.6), Vector2(10.32, 13.6), 9.8, 5.7, Vector2.UP]]):
		return false
	_walk(Vector2(x0 + 11.5, 4.4))
	_walk(Vector2(x0 + 14.5, 4.4))
	return g.hero.hp == 6


# [подход, место у стены, где прыгать, где конец, куда бежит]
static func _legs(x0: int, legs: Array) -> bool:
	var h = g.hero
	for leg in legs:
		_walk(Vector2(x0, 0) + leg[0])
		_walk(Vector2(x0, 0) + leg[1])
		g.inp["wall"] = true
		g.inp["throw"] = true
		g.inp["move"] = leg[4]
		var jumped := 0
		for k in 400:
			var y := _loc().y
			var there: bool = (y - leg[2]) * leg[4].y > 0.0
			if there and jumped == 0 and g.Leaps.Walls.on(h):
				g.inp["roll"] = true
				jumped = 1
			_tick()
			if (y - leg[3]) * leg[4].y > 0.0 and h.ride == null and not g.parkour.at(h.pos):
				break
		_still()
		_tick(30)
		if h.hp < 6 or g.parkour.at(h.pos) or (_loc().y - leg[3]) * leg[4].y < -0.6:
			_ok("колодец", false, [leg[4], _loc() - Vector2(x0, 0), h.hp, jumped])
			return false
	_walk(Vector2(x0 + 11.5, 4.4))
	_walk(Vector2(x0 + 14.5, 4.4))
	_walk(Vector2(x0 + 15.5, 4.5))
	return h.hp == 6


# по канату на руках: перед каждой балкой Пробел
static func reel(game, x0: int, legs := true, y := 4.5, goal := 26.4) -> bool:
	g = game
	V = g.Vaults
	var h = g.hero
	_walk(Vector2(x0 + 1.4, y))
	g.inp["wall"] = true
	g.inp["throw"] = true
	g.inp["move"] = Vector2.RIGHT
	for k in 500:
		if g.Acro.on(h) and legs and g.Acro.Reel.ahead(h) < h.ride["v"] * 0.25 and h.ride["tuck"] <= 0.0:
			g.inp["roll"] = true
		_tick()
		if _loc().x > x0 + goal and h.ride == null and h.roll_t <= 0.0 or h.hp < 6:
			break
	_still()
	_tick(20)
	return h.hp == 6 and _loc().x > x0 + goal - 0.4 and not g.parkour.at(h.pos)


# Большой лаз: все шесть движений подряд, одним духом
static func great(game, x0: int) -> bool:
	g = game
	V = g.Vaults
	var h = g.hero
	var did := {}
	_walk(Vector2(x0 + 0.6, 4.6))
	for k in 1500:
		g.inp["move"] = Vector2(1.0, clampf((4.5 - _loc().y) * 2.0, -0.4, 0.4)).normalized()
		g.inp["wall"] = _loc().x > x0 + 6.6 and _loc().x < x0 + 18.0
		if h.ride == null and h.roll_t <= 0.0 and h.run_t > 0.3 and _loc().x < x0 + 5.0 and _loc().x > x0 + 2.8:
			g.inp["roll"] = true
		if h.roll_t > 0.0 and h.dodge == "slide":
			did["подкат"] = true
		if g.Acro.on(h):
			did[h.ride["what"]] = true
			var ok: String = h.ride["mark"]["ok"] if h.ride.has("mark") else ""
			if h.ride["t"] > 0.3 and (h.ride["what"] == "pole" and ok == "bar" or h.ride["what"] == "swing" and ok == "skin" and h.ride["w"] > 0.0):
				g.inp["wall"] = false
		elif g.Hides.on(h):
			did[h.ride["how"]] = true
			if h.ride["how"] == "skin" and h.ride["t"] > 0.1:
				g.inp["roll"] = true
		_tick()
		if h.hp < 6 or _loc().x > x0 + 25.4 and h.ride == null and h.roll_t <= 0.0:
			break
	_still()
	if h.hp < 6 or did.size() < 5:
		_ok("большой лаз, верх", false, [did.keys(), _loc() - Vector2(x0, 0), h.hp])
		return false
	if not _legs(x0, [[Vector2(28.0, 4.4), Vector2(27.32, 5.3), 8.7, 13.2, Vector2.DOWN]]):
		return false
	_walk(Vector2(x0 + 28.4, 15.3))
	_ok("метка внизу", g.parkour.safe.distance_to(V.at(g, x0 + 28.5, 15.5)) < 60.0, g.parkour.safe / 48.0)
	if not reel(g, x0 + 28, true, 15.5, 24.2):
		_ok("большой лаз, скат", false, [_loc() - Vector2(x0, 0), h.hp])
		return false
	_walk(Vector2(x0 + 54.6, 14.8))
	if not _legs(x0, [[Vector2(54.6, 14.6), Vector2(54.32, 13.6), 9.8, 5.7, Vector2.UP]]):
		return false
	_walk(Vector2(x0 + 55.5, 4.0))
	_walk(Vector2(x0 + 61.5, 4.4))
	return h.hp == 6


static func _start(key: String, room: String) -> int:
	V.go(g, key, g.hero.pos)
	var k: int = V.SETS[key]["rooms"].find(room)
	var x0: int = V.run["starts"][k]
	g.hero.pos = V.at(g, x0 + 0.7, 4.5)
	g.hero.hp = 6
	_still()
	_tick(5)
	return x0


# late: на сколько кадров позже золотого круга отпускает (меньше нуля — раньше). space: всё Пробелом, без правой кнопки
static func _human(x0: int, late: int, space: bool) -> bool:
	var h = g.hero
	var S = g.Acro.Swing
	_still()
	_tick(60)
	h.hp = 6
	h.pos = V.at(g, x0 + 1.6, 4.5)
	g.inp["move"] = Vector2.RIGHT
	_tick(4)
	var wait := -1
	var from = null
	for k in 1200:
		var on: bool = g.Acro.on(h)
		if h.hp < 6:
			return false
		if h.pos.x > V.at(g, x0 + 13.0, 0).x and not on and h.roll_t <= 0.0:
			_still()
			return true
		if not on:
			g.inp["move"] = Vector2.RIGHT if h.roll_t <= 0.0 else Vector2.ZERO
			g.inp["wall"] = not space and from == null
			if space and from == null and h.roll_t <= 0.0:
				g.inp["roll"] = _loc().x > x0 + 1.75
			wait = -1
		else:
			if from == null or not is_same(from, h.ride["b"]):
				from = h.ride["b"]
				g.inp["wall"] = not space
			g.inp["move"] = Vector2.ZERO
			var fine: bool = h.ride["w"] > 0.0 and h.ride["good"] and h.ride["mark"]["at"].x - h.pos.x > 60.0
			if late >= 0 and wait < 0 and fine and h.ride["t"] > 1.0:
				wait = late
			if late < 0 and wait < 0 and h.ride["t"] > 1.5 and h.ride["w"] > 0.0 and h.ride["a"] < 0.02 * late + 0.1 and h.ride["a"] > 0.02 * late - 0.1:
				wait = 0
			if wait == 0:
				g.inp["wall"] = false
				g.inp["roll"] = space
			wait -= 1 if wait >= 0 else 0
		_tick()
	return false


static func _swing() -> void:
	var h = g.hero
	var x0 := _start("bazaar", "swings")
	var S = g.Acro.Swing
	_ok("балки", S.list.filter(func(b): return b["at"].x < V.at(g, x0 + 18, 0).x).size() == 2, S.list.size())      # дальше за развилкой есть ещё (under.gd)
	# схватился и просто висит: сам не падает, далеко не улетит
	g.inp["move"] = Vector2.RIGHT
	g.inp["wall"] = true
	for k in 200:
		_tick()
		if g.Acro.on(h):
			break
	_ok("схватился", g.Acro.on(h) and h.ride["b"] == S.list[0], h.pos / 48.0)
	g.inp["move"] = Vector2.ZERO
	_tick(300)
	_ok("висит", g.Acro.on(h) and h.hp == 6)
	var lazy := 0.0
	for k in 120:
		_tick()
		lazy = maxf(lazy, S.fly(h.ride))
	g.inp["move"] = Vector2.RIGHT
	var far := 0.0
	var good := 0
	var still := 0
	var stuck := 0
	for k in 1200:      # и через двадцать секунд с зажатой клавишей не застывает в верхней точке
		_tick()
		still = still + 1 if absf(h.ride["w"]) < 0.05 else 0
		stuck = maxi(stuck, still)
	_ok("не застыл", stuck < 4, stuck)
	for k in 360:
		_tick()
		far = maxf(far, S.fly(h.ride))
		good += int(h.ride["good"] and h.ride["w"] > 0.0 and S.fly(h.ride) > 110.0)
	_ok("раскачался", far > 175.0 and far > lazy + 20.0, [lazy, far])
	_ok("сам качается", lazy > 125.0, lazy)      # и без клавиш хватит до соседней балки
	_ok("вовремя", good > 45 and good < 200, good)      # не всегда можно отпускать, но и не один кадр
	# отпустил на махе назад: вернулся на свой край
	for k in 200:
		if h.ride["w"] < -1.0 and absf(h.ride["a"]) < 0.3:
			break
		_tick()
	_still()
	_tick(120)
	_ok("назад на край", h.hp == 6 and h.ride == null and not g.parkour.at(h.pos) and _loc().x < x0 + 3.0, [h.hp, _loc() - Vector2(x0, 0)])
	# схватился и сразу отпустил, не раскачавшись: в яму, минус сердце
	h.pos = V.at(g, x0 + 1.6, 4.5)
	g.inp["move"] = Vector2.RIGHT
	g.inp["wall"] = true
	for k in 200:
		_tick()
		if g.Acro.on(h):
			break
	_still()
	_tick(120)
	_ok("не вовремя", h.hp == 5 and h.ride == null and not g.parkour.at(h.pos), [h.hp, _loc() - Vector2(x0, 0)])
	h.hp = 6
	_tick(80)
	_ok("прошёл", bars(g, x0 + 14.0), _loc() - Vector2(x0, 0))
	# как играет человек: клавиш не жмёт, отпускает с опозданием или заранее, кнопку в полёте не держит, у края жмёт Пробел
	for late in [0, 6, 12, 16, -8, -16]:
		for space in [false, true]:
			_ok("рука %d %s" % [late, space], _human(x0, late, space), [_loc() - Vector2(x0, 0), h.hp])
	_ok("научился", int(g.Acro.skill.get("swing", 0)) > 0, g.Acro.skill)
	_ok("в сохранении", V.data()["acro"].has("swing"))
	g.houses.leave(g)
	_tick(3)
	_ok("чисто", S.list.is_empty() and h.ride == null)
	# гнилая ломается под тем, кто медлит, и вырастает новая
	x0 = _start("slums", "rotbars")
	g.inp["move"] = Vector2.RIGHT
	g.inp["wall"] = true
	for k in 200:
		_tick()
		if g.Acro.on(h):
			break
	g.inp["move"] = Vector2.ZERO
	_tick(int(S.ROT * 60.0) - 30)
	_ok("ещё держит", g.Acro.on(h))
	_tick(110)
	_ok("сломалась", h.ride == null and h.hp == 5 and not S.whole(S.list[0]), [h.hp, S.list[0]["gone"]])
	_still()
	_tick(200)
	_ok("новая", S.whole(S.list[0]) and S.list[0]["worn"] == 0.0)
	h.hp = 6
	_ok("прошёл гнилые", bars(g, x0 + 18.0), _loc() - Vector2(x0, 0))
	g.houses.leave(g)
	_tick(3)


static func _pole() -> void:
	var h = g.hero
	var x0 := _start("registan", "poles")
	var S = g.Acro.Pole
	_ok("столбы", S.list.size() == 2, S.list.size())
	g.inp["move"] = Vector2.RIGHT
	g.inp["wall"] = true
	for k in 200:
		_tick()
		if g.Acro.on(h):
			break
	_ok("обхватил", g.Acro.on(h) and h.ride["what"] == "pole", h.pos / 48.0)
	var seen := {}
	var looks := {}
	for k in 300:
		_tick()
		seen[str(h.ride["mark"]["ok"])] = true
		looks["%d %d" % [S.pose(h)[1], posmod(roundi(h.face / (PI / 4.0)), 8)]] = true
	_ok("кружит", g.Acro.on(h) and h.hp == 6 and looks.size() > 30, looks.size())
	_ok("не всюду", seen.has("hole") and seen.has("firm"), seen)
	# ложный островок уходит из-под ног
	var trap: Vector2 = V.at(g, x0 + 10.0, 6.0)
	for k in 300:
		if h.ride["good"] and h.ride["mark"]["at"].distance_to(trap) < 40.0:
			break
		_tick()
	_still()
	_tick(120)
	_ok("ложный", h.hp == 5 and not g.parkour.at(h.pos), [h.hp, _loc() - Vector2(x0, 0)])
	_tick(260)
	h.hp = 6
	h.pos = V.at(g, x0 + 0.7, 4.5)
	_ok("прошёл столбы", poles(g, x0), [_loc() - Vector2(x0, 0), h.hp])
	g.houses.leave(g)
	_tick(3)


static func _hop() -> void:
	var h = g.hero
	var x0 := _start("observatory", "shaft")
	_ok("колодец прошёл", shaft(g, x0), _loc() - Vector2(x0, 0))
	# одним Пробелом туда и обратно, без клавиш
	h.hp = 6
	h.pos = V.at(g, x0 + 3.28, 5.4)
	g.inp["wall"] = true
	g.inp["throw"] = true
	g.inp["move"] = Vector2.DOWN
	for k in 60:
		_tick()
		if g.Leaps.Walls.on(h) and _loc().y > 6.4:
			break
	_ok("на стене", g.Leaps.Walls.on(h), _loc() - Vector2(x0, 0))
	g.inp["move"] = Vector2.ZERO
	var sides := []
	for k in 200:
		if k == 0 or g.Acro.on(h) and h.ride["t"] > 0.25 and sides.size() < 4:
			g.inp["roll"] = true
		_tick()
		if g.Acro.on(h) and (sides.is_empty() or sides[-1] != h.ride["n"].x):
			sides.append(h.ride["n"].x)
	_ok("туда и обратно", sides.size() >= 2 and sides[0] == -1.0 and sides[1] == 1.0, sides)
	_still()
	_tick(150)
	h.hp = 6
	# держится недолго и сползает в яму
	h.pos = V.at(g, x0 + 3.28, 5.4)
	g.inp["wall"] = true
	g.inp["throw"] = true
	g.inp["move"] = Vector2.DOWN
	for k in 60:
		_tick()
		if g.Leaps.Walls.on(h) and _loc().y > 8.6:
			break
	g.inp["roll"] = true
	g.inp["move"] = Vector2.ZERO
	_tick(40)
	_ok("держится", g.Acro.on(h) and h.ride["n"].x == -1.0, _loc() - Vector2(x0, 0))
	_tick(200)
	_ok("сполз", h.hp == 5 and h.ride == null, h.hp)
	_still()
	g.houses.leave(g)
	_tick(3)


static func _reel() -> void:
	var h = g.hero
	var x0 := _start("palace", "reel")
	_ok("проехал", reel(g, x0), [_loc() - Vector2(x0, 0), h.hp])
	# ноги не поджал: сбило
	h.hp = 6
	h.pos = V.at(g, x0 + 0.7, 4.5)
	_ok("балка сбивает", not reel(g, x0, false) and h.hp == 5, h.hp)
	_tick(90)
	# поджал слишком рано: ноги уже опустились
	h.hp = 6
	g.inp["wall"] = true
	g.inp["throw"] = true
	g.inp["move"] = Vector2.RIGHT
	for k in 300:
		if g.Acro.on(h) and g.Acro.Reel.ahead(h) < 260.0 and h.ride["tuck"] <= 0.0 and h.ride["past"] == 0:
			g.inp["roll"] = h.ride["rest"] <= 0.0 and g.Acro.Reel.ahead(h) > 230.0
		_tick()
		if h.hp < 6 or g.Acro.on(h) and h.ride["past"] > 0:
			break
	_ok("рано", h.hp == 5, h.hp)
	_still()
	_tick(90)
	g.houses.leave(g)
	_tick(3)


static func _great() -> void:
	var x0 := _start("caravan", "great")
	_ok("большой лаз", great(g, x0), _loc() - Vector2(x0, 0))
	g.houses.leave(g)
	_tick(3)


static func run(game) -> String:
	g = game
	V = g.Vaults
	bad = []
	V.restore(null)
	g.save_path = "user://acro_test.json"
	g.city_on = true
	g.dest = "home"
	g.day_n = 6
	g.daytime = true
	g.clock = 300.0
	g.jail = null
	g.houses.reset()
	g._new_run()
	g.mode = "play"
	seed(5)
	g.hero.pets = []
	_swing()
	_pole()
	_hop()
	_reel()
	_great()
	V.restore(null)
	return "acro ok=%s %s" % [bad.is_empty(), JSON.stringify(bad)]
