extends RefCounted
# Трущобы, пёс и сторожа: --scn --district=city --only=bone_test
const City := preload("res://tools/city_test.gd")
const Belt := preload("res://tools/belt_test.gd")
const TS := 48.0
static var g
static var plan := "jugs"      # или "men": сторожей камнем
static var _leg := 0
static var _size := 0


# игрок-автомат. [куда идти, прицел, крутить, бросать]
static func brain(gm) -> Array:
	var W = gm.Stage.Bone
	var men: Dictionary = gm.Stage.on["men"]
	var h: Vector2 = men["hero"]["pos"]
	var q: Dictionary = W.q
	if W.open():
		return [_to(W, h, [Vector2(35.5, 24.8), Vector2(35.4, 21.9), Vector2(32.0, 21.7), Vector2(30.9, 19.35)]), h, false, W.at_door(h)]
	var nest: Vector2 = W._at(Vector2(33.8, 24.35))
	if h.distance_to(nest) > 14.0:
		return [_to(W, h, [Vector2(35.6, 24.7), Vector2(33.8, 24.35)]) if h.x > nest.x else (nest - h).normalized(), h, false, false]
	var goal := Vector2.INF
	for k in ["b2", "b1"]:
		if not q["st"][k][0] in ["look", "turn", "laugh", "check"]:
			continue
		if goal == Vector2.INF or q["st"][k][0] == "check":
			goal = W.jug_at(k) if plan == "jugs" else men[k]["pos"] + Vector2(0, -44)
	if goal != Vector2.INF:
		return [Vector2.ZERO, goal, q["spin"] < W.FULL + 0.05 and q["cd"] <= 0.0 and (q["spin"] > 0.0 or _safe(W, men)), false]
	return [Vector2.ZERO, W._at(Vector2(28.5, 20.5)), false, q["dog"]["st"] == "sleep"]


# ближайшую секунду сюда никто не глянет
static func _safe(W, men: Dictionary) -> bool:
	for k in W.MEN:
		if not W.q["st"][k][0] in ["look", "turn"]:
			continue
		if W.q["st"][k][0] == "turn":
			return false
		for n in 5:
			var face: float = W.MEN[k][1] + W.SWEEP * sin((W.q["t"] + n * 0.25) * 1.15) * W.MEN[k][2]
			if absf(angle_difference(face, (men["hero"]["pos"] - men[k]["pos"]).angle())) < 0.42:
				return false
	return true


static func _to(W, h: Vector2, way: Array) -> Vector2:
	if _size != way.size():
		_size = way.size()
		_leg = 0
	var v: Vector2 = W._at(way[_leg])
	if h.distance_to(v) < 12.0 and _leg < way.size() - 1:
		_leg += 1
		v = W._at(way[_leg])
	return (v - h).limit_length(14.0) / 14.0


static func drive(gm) -> void:
	var b := brain(gm)
	gm.inp["move"] = b[0]
	gm.demo_move = b[0]
	gm.Stage.Bone.demo = {"aim": b[1], "fire": b[2], "bone": b[3]}


static func stop(gm) -> void:
	gm.inp["move"] = Vector2.ZERO
	gm.demo_move = Vector2.ZERO
	gm.Stage.Bone.demo = {}


static func play(gm, secs: float) -> bool:
	for k in int(secs * 30.0):
		if not Belt._playing():
			break
		drive(gm)
		Belt._frame()
	stop(gm)
	return not Belt._playing()


static func _calm(W) -> void:
	Belt._until(func(): return W.q["caught"] <= 0.0, 3.0)


static func run(game) -> String:
	g = game
	Belt.g = g
	City.g = g
	City.bad = []
	var T = g.Tale
	var W = g.Stage.Bone
	var was: Dictionary = g.story.duplicate(true)
	T.force = true
	g.story = {"seen": ["prologue"], "letters": [], "fence": "spare", "friend": true, "keys": true, "ending": "", "scenes": ["bazaar", "weight", "belt", "shard", "slums", "water"], "beast": false}
	g.Bosses.restore(null)
	g.inp["sneak"] = false
	g.inp["move"] = Vector2.ZERO
	g.inp["attack"] = false
	City._fresh("slums")
	g.enemies = g.enemies.filter(func(e): return e.type == "merchant")
	City._say("дверь найдена, но во дворе сторожа", T.door(g, "slums") and g.Stage.on.get("id", "") == "bone", g.Stage.on.get("id", ""))
	City._say("разговор доходит до задания", Belt._until(Belt._playing, 30.0), g.Stage.on.get("i", -1))
	var men: Dictionary = g.Stage.on["men"]
	Belt._frame(5)
	# вышел на свет
	City._say("на виду замечают", Belt._until(func():
		men["hero"]["pos"] = W._at(Vector2(31.0, 22.6))
		return W.q["caught"] > 0.0, 8.0), W.q["notice"])
	_calm(W)
	# пёс чует
	for k in W.MEN: W._mood(k, "gone")
	men["hero"]["pos"] = W._at(Vector2(33.0, 21.4))
	City._say("пёс чует чужого", Belt._until(func(): return W.q["caught"] > 0.0, 3.0) and W.q["who"] == "dog", W.q["dog"])
	_calm(W)
	City._say("заново: все на местах", W.guards() == 2 and W.q["jug"]["b1"] and men["hero"]["pos"].distance_to(W._at(W.START)) < 5.0, W.q["st"])
	# за ящиками не видно
	var ok := true
	for k in 240:
		men["hero"]["pos"] = W._at(Vector2(33.8, 24.35))
		Belt._frame()
		ok = ok and W.q["notice"] <= 0.0
	City._say("за ящиками не видно", ok, "")
	# раскрутил пращу на глазах у сторожа: видно и над ящиком
	W.demo = {"aim": W._at(Vector2(33.0, 22.0)), "fire": true}
	City._say("с пращой видно и там", Belt._until(func():
		men["hero"]["pos"] = W._at(Vector2(33.8, 24.35))
		return W.q["caught"] > 0.0, 9.0), W.q["notice"])
	W.demo = {}
	_calm(W)
	# промах: оба смотрят туда, где стукнуло
	W._noise(g, men, W._at(Vector2(37.0, 20.0)))
	Belt._frame(20)
	City._say("на стук оборачиваются", W.q["st"]["b1"][0] == "turn" and W.q["st"]["b2"][0] == "turn", W.q["st"])
	# свалил одного и ждёт: тревога
	W._fell(g, men, "b1")
	City._say("второй поднимает тревогу", Belt._until(func(): return W.q["caught"] > 0.0, 9.0), W.q["st"])
	_calm(W)
	# кость мимо
	W.q["fly"] = {"k": "bone", "a": men["hero"]["pos"], "b": W._at(Vector2(37.6, 24.6)), "t": 0.0, "len": 0.1}
	Belt._frame(10)
	City._say("далёкую кость не достанет, есть ещё", W.q["bone"] == Vector2.INF and W.q["dog"]["st"] == "sleep", W.q["bone"])
	for how in ["men", "jugs"]:
		plan = how
		_size = 0
		W._reset(g, g.Stage.on)
		var tries: int = W.q["tries"]
		var t0: float = W.q["t"]
		if how == "men":
			City._say("сторожа камнем", Belt._until(func():
				drive(g)
				return W.open(), 40.0), [W.q["st"], W.q["cry"]])
			stop(g)
		else:
			City._say("кувшинами, до конца", play(g, 60.0), [W.q["st"], W.q["cry"], men["hero"]["pos"] / TS - W.q["off"]])
		print("BONE ", how, " попыток ", W.q["tries"] - tries, " секунд ", snappedf(W.q["t"] - t0, 0.1))
	City._say("внутри атаман", Belt._until(func(): return g.houses.on and g.Stage.on.get("id", "") == "ataman", 30.0), [g.houses.on, g.Stage.on.get("id", "")])
	City._say("после разговора бой", Belt._until(func(): return g.Stage.on.is_empty(), 40.0) and g.Bosses.on(g) and g.Bosses.F["step"] != "talk", g.Bosses.F.get("step", ""))
	T.quit(g)
	g.houses.leave(g, Vector2.INF, true)
	T.force = false
	g.story = was
	g.Bosses.restore(null)
	return "bone ok=%s bad=%s" % [City.bad.is_empty(), " | ".join(City.bad)]
