extends RefCounted
# Гроза, жара и приметы (skies.gd): --scn --district=city --only=skies_test
const City := preload("res://tools/city_test.gd")
const TS := 48.0
static var g


static func _ok(what: String, good: bool, more = "") -> void:
	City._say(what, good, more)


static func _tick(n: int) -> void:
	for k in n:
		g._update_play(1.0 / 60.0)


static func _out() -> void:
	g.hero.pos = g.Rooftops.foot(0, g.Rooftops.ring_x(0)) + Vector2(-70, 60)
	g.hero.hide = null
	g.hero.ride = null
	g.hero.hp = g.hero.max_hp
	g.hunger = 90.0
	g.Needs.water = 90.0
	g.enemies.clear()
	g.inp["move"] = Vector2.ZERO


# слышит ли стражник в n клетках шум на tiles клеток
static func _heard(n: float, tiles: float) -> bool:
	_out()
	var e = g._enemy("guard", (g.hero.pos.x + n * TS) / TS - g.build_off.x, g.hero.pos.y / TS - g.build_off.y, [], 0.0)
	e.stun = 0.0
	e.noise_pos = Vector2.ZERO
	g._noise(g.hero.pos, tiles, true)
	g.enemies.clear()
	return e.noise_pos != Vector2.ZERO


static func run(game) -> String:
	g = game
	City.g = g
	City.bad = []
	City._fresh("craft")
	g.Road.whole = true
	g.tutor.finish(g)
	var S = g.Skies
	S.restore(null)
	_out()
	_tick(20)
	# ---- гроза
	var day0: int = g.day_n
	var hits := 0
	var where := {}
	for d in range(1, 9):
		for sec in int(g.CYCLE * 4.0):
			var n: int = S.due(sec * 0.25, d)
			if n >= 0:
				where[n] = true
				if g.air.plan(sec * 0.25, d) == 1:
					hits += 1
	_ok("молнии по часам", where.size() == 8 * 8 * 4, where.size())
	_ok("в грозу бьёт", hits > 8, hits)
	g.air.forced = 1
	_tick(5)
	var far: float = g.air.steps(g, g.hero.pos)
	_ok("в дождь шаг тих", far < 0.45, far)
	_ok("без грома слышно", _heard(3.0, 5.0))
	var dark: float = g._light_at(g.hero.pos)
	S.strike(g)
	S.tick(g, 0.01)
	_ok("вспышка", S.flash() > 0.8 and g._light_at(g.hero.pos) >= dark, [S.flash(), dark])
	_ok("до грома слышно", not S.loud() and _heard(3.0, 5.0))
	for k in 80:
		S.tick(g, 1.0 / 60.0)
	_ok("гремит: не слышно", S.loud() and not _heard(3.0, 5.0), S.t)
	_ok("вплотную слышно и под гром", _heard(0.5, 5.0))
	for k in 60 * 4:
		S.tick(g, 1.0 / 60.0)
	_ok("отгремело", not S.loud() and S.flash() == 0.0 and _heard(3.0, 5.0))
	# ---- буря
	g.air.forced = 3
	_tick(5)
	_ok("в бурю шаг тих", g.air.steps(g, g.hero.pos) < 0.55 and g.air.vision(g, g.hero.pos) <= 0.5)
	# ---- жара
	g.air.forced = 4
	g.air.cool = 0.0
	g.clock = 390.0
	_out()
	_tick(5)
	_ok("на солнце жарко", g.air.sweat(g) > 0.9, [g.air.sweat(g), g.air.shelter])
	var pace: float = S.pace(g)
	var secs := 0.0
	while not S.baked and secs < 120.0:
		_out()
		_tick(30)
		secs += 0.5
	_ok("напекло не сразу", S.baked and secs > 50.0 and secs < 90.0, secs)
	_ok("бежит медленнее", pace == 1.0 and S.pace(g) < 0.9)
	_ok("сердца на месте", g.hero.hp == g.hero.max_hp)
	var keep: Dictionary = JSON.parse_string(JSON.stringify(S.data()))
	S.restore(keep)
	_ok("сохранилось", S.baked and S.burn > 90.0, keep)
	S.restore({"burn": "мусор"})
	_ok("мусор не роняет", S.burn == 0.0 and not S.baked)
	S.restore(keep)
	g.Needs.gain(g, 5.0)
	_ok("попил: легче", S.burn < 65.0, S.burn)
	g.air.cool = g.air.COOL
	_tick(60 * 3)
	_ok("окунулся: отпустило", not S.baked and S.burn < 25.0, S.burn)
	g.air.cool = 0.0
	S.burn = 0.0
	g.worn["head"] = "doppi"
	_out()
	for k in 60 * 10:
		S.tick(g, 1.0 / 60.0)
	var hat: float = S.burn
	g.worn["head"] = ""
	S.burn = 0.0
	for k in 60 * 10:
		S.tick(g, 1.0 / 60.0)
	_ok("тюбетейка спасает", hat > 0.0 and hat < S.burn * 0.7, [hat, S.burn])
	# задание не портит
	S.burn = 100.0
	S.baked = true
	var B = load("res://bone.gd")
	var was = B.q
	B.q = {"проба": 1}
	_ok("в задании не мешает", S.pace(g) == 1.0)
	B.q = was
	S.home(g, 10.0)
	_ok("дома остыл", not S.baked)
	# ---- приметы
	g.air.forced = -1
	g.scn = false
	var seen := {}
	for d in range(1, 9):
		for sec in int(g.CYCLE):
			g.day_n = d
			g.clock = float(sec)
			g.air.strength = 0.0
			var k: int = S.coming(g)
			if k > 0:
				seen[k] = true
				var at := fposmod(g.clock + S.OMEN_AT, g.CYCLE)
				var dd: int = d + (1 if g.clock + S.OMEN_AT >= g.CYCLE else 0)
				if g.air.plan(at, dd) != k:
					_ok("примета врёт", false, [d, sec, k])
					break
	g.scn = true
	g.day_n = day0
	_ok("приметы всех трёх", seen.size() == 3, seen)
	S.restore(null)
	return "skies ok=%s bad=%s" % [City.bad.is_empty(), City.bad]
