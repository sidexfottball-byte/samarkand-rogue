extends RefCounted
# Тихие вылазки: --scn --district=city --only=sneaks_test
# Бот ищет путь, где его никто не увидит, и проходит обе настоящими нажатиями. Потом то же с ошибкой: выставили, всё с начала.
const City := preload("res://tools/city_test.gd")
const TS := 48.0
const CELL := 24.0
const DT := 1.0 / 60.0
static var g
static var N
static var wall := {}
static var shade := {}
static var step := 0.25


static func _ok(n: String, yes: bool, more = "") -> void:
	City._say(n, yes, more)


static func _tick(n := 1) -> void:
	for i in n:
		g.time += DT
		g._update_play(DT)
		for k in ["roll", "throw", "interact"]:
			g.inp[k] = false


static func _free(c: Vector2i) -> bool:
	if not wall.has(c):
		var p := Vector2(c) * CELL
		wall[c] = not g._blocked(p, 15.0) and g._prop_pen(p, 15.0) <= 0.0
	return wall[c]


static func _dim(c: Vector2i) -> float:
	if not shade.has(c):
		shade[c] = lerpf(0.36, 1.0, clampf(g._light_at(Vector2(c) * CELL) * 1.5, 0.0, 1.0)) * 0.82
	return shade[c]


# где кто будет: люди ходят по часам, пока их не тревожат
static func _future(n: int) -> Array:
	var keep := []
	for w in N.S["men"]:
		keep.append(w.duplicate())
	var nap: float = N.S["nap"]
	var out := []
	for k in n:
		var now := []
		for w in N.S["men"]:
			if N.awake(w):
				now.append([w["pos"], w["face"], w["kind"]])
		out.append([now, N.S["nap"]])
		var t := 0.0
		while t < step - 0.001:
			t += DT
			N.S["nap"] = fmod(N.S["nap"] + DT, N.NAP[0] + N.NAP[1] + N.NAP[2])
			for w in N.S["men"]:
				N._walk(g, w, DT)
	for k in keep.size():
		var w: Dictionary = N.S["men"][k]
		for q in keep[k]:
			w[q] = keep[k][q]
		w["p"]["pos"] = w["pos"]
	N.S["nap"] = nap
	return out


static func _seen(c: Vector2i, men: Array) -> bool:
	var p := Vector2(c) * CELL
	for w in men:
		var how: Array = N.SEE[w[2]]
		var to: Vector2 = p - w[0]
		var d := to.length()
		var off := absf(angle_difference(w[1], to.angle()))
		if d < 84.0 and w[2] in ["guard", "servant"] or d < how[0] * TS * _dim(c) + 20.0 and off < how[1] + 0.14 and g._los(w[0], p):
			return true
	return false


# волна по клеткам и времени; goal(клетка, дремота бека)
static func _path(goal: Callable, most := 420) -> Array:
	var men := _future(most + 2)
	var a := Vector2i((g.hero.pos / CELL).round())
	var layer := {a: Vector2i(-1, -1)}
	var past := [layer]
	for t in most:
		var next := {}
		for c: Vector2i in layer:
			if goal.call(c, men[t][1]):
				var out := [c]
				var q: Vector2i = c
				for k in range(t, 0, -1):
					q = past[k][q]
					out.push_front(q)
				return out
			for v: Vector2i in [Vector2i.ZERO, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var n := c + v
				if next.has(n) or not _free(n) or _seen(n, men[t][0]) or _seen(n, men[t + 1][0]):
					continue
				next[n] = c
		layer = next
		past.append(layer)
		if layer.is_empty():
			return []
	return []


static func _run(path: Array) -> bool:
	for c: Vector2i in path.slice(1):
		var to := Vector2(c) * CELL
		var left := roundi(step / DT)
		while left > 0:
			left -= 1
			var v: Vector2 = to - g.hero.pos
			g.inp["move"] = v.limit_length(1.0) if v.length() > 1.5 else Vector2.ZERO
			g.inp["sneak"] = true
			_tick()
			if N.S.is_empty() or N.S["out"] > 0.0:
				g.inp["move"] = Vector2.ZERO
				return false
	g.inp["move"] = Vector2.ZERO
	return true


static func _way(what: String, goal: Callable) -> bool:
	wall = {}
	shade = {}
	var p := _path(goal)
	_ok(what + ": есть путь", not p.is_empty())
	var ok: bool = not p.is_empty() and _run(p)
	_ok(what + ": прошёл", ok, [p.size(), (g.hero.pos / TS - Vector2(g.houses.plan.vault_at)) if g.houses.on else 0, N.S.get("men", []).map(func(w): return snappedf(w["notice"], 0.1))])
	return ok


static func _to(x: float, y: float, far := 40.0) -> Callable:
	var at: Vector2 = N.at(g, x, y)
	return func(c: Vector2i, _nap): return (Vector2(c) * CELL).distance_to(at) < far




static func run(game) -> String:
	g = game
	City.g = g
	City.bad = []
	N = g.Sneaks
	g.save_path = "user://sneaks_test.json"
	N.restore(null)
	City._fresh("home")
	_city()
	_feast()
	_garden()
	_saved()
	return "sneaks ok=%s bad=%s" % [City.bad.is_empty(), City.bad]


static func _city() -> void:
	for k in N.MAPS:
		_ok("вход " + k, N.spot(g, k) != Vector2.INF or k == "garden")
	g.clock = 100.0
	_ok("днём рано", N.ready(g, "feast") != "")
	g.clock = 900.0
	_ok("ночью можно", N.ready(g, "feast") == "")
	_ok("сад без Зебо закрыт", N.ready(g, "garden").begins_with("Заперто"))
	g.story["seen"].append("palace")
	_ok("сад открыт", N.ready(g, "garden") == "" and N.spot(g, "garden") != Vector2.INF)


static func _feast() -> void:
	N.go(g, "feast", N.spot(g, "feast") + Vector2(0, 30))
	_tick(5)
	_ok("внутри", N.on(g) and g.houses.on)
	# скорость шагом
	var a: Vector2 = g.hero.pos
	g.inp["sneak"] = true
	g.inp["move"] = Vector2.RIGHT
	_tick(40)
	a = g.hero.pos
	_tick(30)
	step = ceilf(CELL / (g.hero.pos.distance_to(a) / 30.0) + 1.0) * DT
	g.inp["move"] = Vector2.ZERO
	# попался: выставили во двор, лампы снова горят
	N._snuff(g, N.S["lamps"][0])
	var lamp: int = N.S["lamps"][0]["lamp"]
	_ok("погасла", g.lamps[lamp].w == 0.0, [lamp, g.lamps[lamp]])
	var who: Dictionary = N.S["men"].filter(func(w): return w["kind"] == "guard")[0]
	for k in 90:
		g.hero.pos = who["pos"] + Vector2.from_angle(who["face"]) * 70.0
		_tick()
		if N.S["out"] > 0.0:
			break
	_ok("заметили", N.S["out"] > 0.0, [who["pos"], who["face"], who["notice"], g.hero.pos, N.S["dim"], N.S["tries"]])
	_tick(120)
	_ok("снова у ворот", N.S["tries"] == 1 and g.hero.pos.distance_to(N.at(g, 3.0, 26.6)) < 40.0 and g.lamps[lamp].w == 1.0, g.hero.pos)
	N._unlock(g)
	_ok("без ключа заперто", not N.S["door"]["cols"].is_empty())
	var bek: Vector2 = N.S["host"]["pos"]
	if not _way("к беку", func(c, nap): return (Vector2(c) * CELL).distance_to(bek + Vector2(0, -36)) < 28.0 and nap < 1.6):
		return
	_ok("подсказка", N.near(g).get("label", "") == "Снять ключ с пояса", g.hero.pos - bek)
	g.inp["interact"] = true
	_tick(170)
	_ok("ключ снят", N.S.get("has", false), [N.S.get("steal"), N.S.get("tries"), N.S.get("nap")])
	if not N.S.get("has", false):
		return
	if not _way("к двери", _to(12.6, 10.4)):
		return
	N._unlock(g)
	_ok("дверь открыта", N.S["door"]["cols"].is_empty())
	var had: int = g.hero.coins
	if _way("к сундуку", _to(4.6, 7.2)):
		N._win(g)
		_ok("награда", g.hero.coins == had + 240 and not g.houses.on and N.got.has("feast") and g.town != null, g.hero.coins - had)
		_ok("бек больше не зовёт", N.ready(g, "feast") != "")
		_ok("талант за пир засчитан", g.Talents.feat(g, "sneak:feast"))


static func _garden() -> void:
	if g.houses.on:
		g.houses.leave(g, Vector2.INF, true)
	N.go(g, "garden", N.spot(g, "garden") + Vector2(0, 30))
	_tick(5)
	_ok("калитка сада закрыта", not N.S["door"]["cols"].is_empty())
	# за Зебо
	for k in 900:
		var v: Vector2 = N.S["maid"]["pos"] + Vector2(-40, 0) - g.hero.pos
		g.inp["move"] = v.limit_length(1.0) if v.length() > 6.0 else Vector2.ZERO
		_tick()
		if N.S["door"]["cols"].is_empty():
			break
	g.inp["move"] = Vector2.ZERO
	_ok("Зебо открыла", N.S["door"]["cols"].is_empty() and N.S["tries"] == 0)
	if not _way("в сад", _to(30.0, 16.5)):
		return
	if not _way("в галерею", _to(38.5, 9.4)):
		return
	if not _way("в верхний сад", _to(26.5, -2.4)):
		return
	if _way("к дверям", _to(27.0, -10.8)):
		N._win(g)
		_tick(3)
		_ok("тронный зал", g.houses.on and g.Bosses.on(g) and g.Bosses.F["key"] == "palace")
		g.houses.leave(g, Vector2.INF, true)


static func _saved() -> void:
	var d = JSON.parse_string(JSON.stringify(N.data()))
	var day: int = N.got.get("feast", -1)
	N.restore(d)
	_ok("сохранилось", N.got.get("feast", -1) == day, [d, day])
	N.restore({"feast": "x", "zzz": 3})
	_ok("мусор", N.got.is_empty())
