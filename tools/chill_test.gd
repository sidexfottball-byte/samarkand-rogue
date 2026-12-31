extends RefCounted
# Промок и простыл (chill.gd): --scn --district=city --only=chill_test
const City := preload("res://tools/city_test.gd")
const TS := 48.0
static var g


static func _ok(what: String, good: bool, more = "") -> void:
	City._say(what, good, more)


static func _tick(n: int) -> void:
	for k in n:
		g._update_play(1.0 / 60.0)


# открытое место без стражи
static func _out() -> void:
	g.hero.pos = g.Rooftops.foot(0, g.Rooftops.ring_x(0)) + Vector2(-70, 60)
	g.hero.hide = null
	g.hero.ride = null
	g.hero.hp = g.hero.max_hp
	g.hunger = 90.0
	g.Needs.water = 90.0
	g.enemies.clear()
	g.inp["move"] = Vector2.ZERO
	g.inp["sneak"] = false


# один чих: сколько было видно до шума и услышал ли стражник за n клеток
static func _one(n: float, crouch := false) -> Array:
	var C = g.Chill
	_out()
	g.inp["sneak"] = crouch
	var e = g._enemy("guard", (g.hero.pos.x + n * TS) / TS - g.build_off.x, g.hero.pos.y / TS - g.build_off.y, [], 0.0)
	e.stun = 0.0
	C.next = 0.05
	C.t = -1.0
	var seen := 0.0
	g.noise_vis = 0.0
	for k in 60 * 4:
		g.inp["sneak"] = crouch
		if C.t >= 0.0 and C.t < C.WIND: seen = C.t
		e.state = "patrol"
		e.alert = 0.0
		e.noise_pos = Vector2.ZERO
		g._update_play(1.0 / 60.0)
		if C.t >= C.WIND: break
	var heard: bool = e.noise_pos != Vector2.ZERO
	_tick(60)
	g.enemies.clear()
	return [seen, heard]


static func run(game) -> String:
	g = game
	City.g = g
	City.bad = []
	City._fresh("craft")
	g.Road.whole = true
	g.tutor.finish(g)
	var C = g.Chill
	C.restore(null)
	_out()
	_tick(30)
	_ok("сухо и здоров", C.soak == 0.0 and C.ill == 0)
	# ---- дождь
	g.air.forced = 1
	_tick(5)
	_ok("дождь идёт", g.air.rain > 0.9 and C.rained(g) > 0.9, [g.air.rain, g.air.shelter])
	_tick(60 * 30)
	_ok("полминуты: мокрый, но здоров", C.soak > 30.0 and C.soak < 50.0 and C.ill == 0, C.soak)
	var was: float = C.soak
	g.air.shade.append(Rect2(g.hero.pos + Vector2(0, -40), Vector2(400, 400)))
	var under: bool = g.air.shade_at(g.hero.pos)
	if under:
		for k in 180:
			C.tick(g, 1.0 / 60.0)
		_ok("под навесом сохнет", C.soak < was - 3.0, [was, C.soak])
	_ok("навес проверен", under)
	g.air.shade.pop_back()
	was = C.soak
	var fire: Dictionary = g._prop("tandir", (g.hero.pos.x + 50.0) / TS - g.build_off.x, g.hero.pos.y / TS - g.build_off.y, [], false, "deco")
	if not fire in g.props: g.props.append(fire)
	g.air.forced = 0
	_tick(60 * 3)
	_ok("у огня сохнет быстро", C.soak < was - 20.0 or C.soak == 0.0, [was, C.soak])
	g.props.erase(fire)
	g.air.forced = 1
	var hp: int = g.hero.hp
	C.soak = 49.0
	var secs := 0.0
	while C.ill == 0 and secs < 120.0:
		_out()
		_tick(30)
		secs += 0.5
	_ok("долго мок: простыл", C.ill > 0 and secs > 30.0, secs)
	# ---- чих
	g.air.forced = 0
	_tick(60)
	var near := _one(4.0)
	_ok("видно заранее", near[0] > 1.0, near)
	_ok("стража рядом слышит", near[1])
	_ok("далеко не слышит", not _one(7.0)[1])
	_ok("присел: в рукав, не слышно", not _one(4.0, true)[1])
	_ok("присел: вплотную слышно", _one(1.5, true)[1])
	_ok("сердца на месте", g.hero.hp == hp and hp == g.hero.max_hp, [hp, g.hero.hp])
	_ok("чихает нечасто", C.next > 20.0, C.next)
	_ok("кадры чиха есть", g.Pix.detailed("rig:hero:down:achoo", 12) != null and FileAccess.file_exists("res://art/hero/achoo.png"))
	# ---- тишина
	for n in C.TASKS:
		var s = load("res://%s.gd" % n)
		var keep = s.q
		s.q = {"проба": 1}
		_ok("в задании не чихает: " + n, C.hushed(g))
		s.q = keep
	_ok("на улице можно", not C.hushed(g))
	var dev = g._enemy("guard", g.hero.pos.x / TS - g.build_off.x + 3.0, g.hero.pos.y / TS - g.build_off.y, [], 0.0)
	dev.job["boss"] = true
	_ok("с хозяином логова не чихает", C.hushed(g))
	g.enemies.erase(dev)
	for how in ["hide", "ride", "carry"]:
		_out()
		C.next = 0.01
		C.t = -1.0
		g.hero.set(how, {"how": "проба", "kind": "barrel"})
		_ok("не чихает: " + how, not C.can(g))
		g.hero.set(how, null)
	_out()
	C.next = 0.01
	_tick(20)
	_ok("набирает воздух", C.on())
	g.hero.roll_t = 0.3
	C.tick(g, 0.016)
	_ok("кувырок сбил, но ненадолго", not C.on() and C.next >= 3.0 and C.next < 5.0, C.next)
	g.hero.roll_t = 0.0
	# ---- лечение и сохранение
	var d: Dictionary = JSON.parse_string(JSON.stringify(C.data()))
	C.restore(d)
	_ok("сохранилось", C.ill > 0 and C.ill == int(d["ill"]))
	C.restore({"soak": "мусор", "ill": -4})
	_ok("мусор не роняет", C.ill == 0 and C.soak == 0.0)
	C.ill = g.day_n
	g.hero.coins = 50
	g.Needs.water = 100.0
	g.Needs.tea(g)
	_ok("чай лечит", C.ill == 0)
	g.hero.eat_t = 0.0
	C.catch_(g)
	g.day_n += C.DAYS
	_tick(2)
	_ok("само прошло через два дня", C.ill == 0)
	g.air.forced = -1
	return "chill ok=%s bad=%s" % [City.bad.is_empty(), City.bad]
