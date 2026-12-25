extends RefCounted
# Проверка пятерых с улицы: --scn --only=strangers_test
const City := preload("res://tools/city_test.gd")
const S := preload("res://strangers.gd")
const TS := 48.0
static var g


static func _ok(name: String, ok: bool, more = "") -> void:
	City._say(name, ok, more)


static func _open(id: String, t := 400.0) -> void:
	g.clock = t
	City._fresh(id)
	g.god = true
	g.hero.coins = 50


static func _at(p: Vector2) -> void:
	City._put(p)


static func _who(style: String, step := ""):
	for e in g.town.people_all:
		if e.style == style and e.job.has("run") and (step == "" or e.job.has(step)):
			return e
	return null


static func _prop(name: String) -> Dictionary:
	for p in g.town.props_all:
		if p["name"] == name:
			return p
	return {}


static func _calm() -> void:
	for e in g.town.people_all:
		if not g._is_civ(e):
			e.pos += Vector2(9000, 0)
			e.wps = []
			e.state = "patrol"
			e.alert = 0.0


static func run(game) -> String:
	g = game
	City.g = game
	City.bad = []
	var day0: int = g.day_n
	S.restore({})
	_dervish()
	_rope()
	_water()
	_donkey()
	_kids()
	_night()
	S.restore({})
	g.god = false
	g.day_n = day0
	g.city_on = false
	g._new_run()
	return "strangers ok=%s bad=%s" % [City.bad.is_empty(), str(City.bad)]


static func _dervish() -> void:
	# каждый из пяти тайников достаётся пешком и открыт только в свой день
	var days := {}
	for d in range(1, 6):
		g.day_n = d
		S.found = 0
		var s: Array = S.stash_of(d)
		days[s[0]] = true
		_open(s[0])
		_calm()
		var mine = null
		for p in g.town.props_all:
			if p["name"] == "day_stash" and p["place"] == s[0]:
				mine = p
		if mine == null:
			_ok("stash_" + s[0], false, "нет")
			continue
		_ok("way_" + s[0], not g.lvl.path(g.hero.pos, mine["pos"] + Vector2(0, 40)).is_empty() or not g._blocked(mine["pos"] + Vector2(0, 40), 13.0), mine["pos"] / TS)
		_at(mine["pos"] + Vector2(0, 26))
		City._tick(3)
		var tg: Dictionary = g._interact_target()
		_ok("stash_" + s[0], tg.get("obj") == mine, tg.get("label", "-"))
		var was: int = g.hero.coins
		if tg.get("obj") == mine:
			g._interact()
		_ok("gold_" + s[0], g.hero.coins >= was + 45 and S.found == d and mine["kind"] == "use")
		City._tick(2)
		_ok("empty_" + s[0], mine["kind"] == "deco")
	_ok("days", days.size() == 5, days.keys())
	# монета — загадка, вторую в тот же день не берёт
	g.day_n = 2
	S.restore({})
	_open("registan")
	_calm()
	var e = _who("dervish")
	_ok("dervish", e != null)
	if e == null:
		return
	_at(e.pos + Vector2(20, 60))
	City._tick(3)
	var bowl: Dictionary = e.job["bowl"]
	_ok("bowl", g._interact_target().get("obj") == bowl, g._interact_target().get("label", "-"))
	bowl["use"].call(g, bowl)
	_ok("riddle", g.hero.coins == 49 and S.told == 2 and g.msgs.any(func(m): return S.stash_of(2)[2] in str(m)))
	bowl["use"].call(g, bowl)
	_ok("riddle_twice", g.hero.coins == 49)
	# со спины — карман, а потом неудача до конца дня
	_at(e.pos + Vector2(0, -46))
	City._tick(2)
	_ok("pocket", g._interact_target().get("obj") == e, g._interact_target().get("label", "-"))
	g._pocket_done(e)
	_ok("cursed", S.curse == 2 and e.robbed)
	var was: int = g.hero.coins
	S.trip = 0.01
	_at(e.pos + Vector2(120, 60))
	g.inp["move"] = Vector2(1, 0)
	City._tick(6)
	_ok("stumble", g.hero.coins < was, was - g.hero.coins)
	g.inp["move"] = Vector2.ZERO
	var d: Dictionary = S.data()
	S.restore({})
	S.restore(JSON.parse_string(JSON.stringify(d)))
	_ok("saved", S.curse == 2 and S.told == 2)
	g.day_n = 3
	was = g.hero.coins
	S.trip = 0.01
	g.inp["move"] = Vector2(-1, 0)
	City._tick(6)
	g.inp["move"] = Vector2.ZERO
	_ok("forgiven", g.hero.coins == was)


static func _rope() -> void:
	_open("registan")
	var e = _who("dorboz")
	var crowd: Array = g.town.people_all.filter(func(q): return q.job.has("gaze"))
	_ok("rope", e != null and crowd.size() == 7, crowd.size())
	if e == null or crowd.is_empty():
		return
	_calm()
	for q in crowd:
		_ok("gazer_place", not g._blocked(q.pos, 13.0) and g._prop_pen(q.pos, 13.0) <= 0.0, q.pos / TS)
	_at(crowd[1].pos + Vector2(0, 40))
	var lo := INF
	var hi := -INF
	for i in 1300:
		City._tick()
		lo = minf(lo, e.pos.x)
		hi = maxf(hi, e.pos.x)
	_ok("walks", hi - lo > 200.0 and lo > e.job["ends"][0].x and hi < e.job["ends"][1].x, hi - lo)
	_ok("looks_up", sin(crowd[1].face) < -0.4, crowd[1].face)
	_ok("hidden_in_crowd", g.hero.crowd)
	var tg: Dictionary = g._interact_target()
	_ok("pocket_any_side", tg.get("type", "") == "pickpocket", tg.get("label", "-"))
	if tg.get("type", "") == "pickpocket":
		g._start_pocket(tg["obj"])
		_ok("pocket_easy", g.hero.pick["w"] > 0.15 and g.hero.pick["speed"] < 0.6)
		g.hero.pick = null


static func _water() -> void:
	for id in ["registan", "mahalla"]:
		_open(id)
		var e = _who("saqqo")
		_ok("saqqo_" + id, e != null)
		if e == null:
			continue
		for v in e.job["way"]:
			_ok("saqqo_way", not g._blocked(v, 13.0) and g._prop_pen(v, 13.0) <= 0.0, [id, v / TS])
		_calm()
		var from: Vector2 = e.pos
		_at(e.pos + Vector2(0, 90))
		City._tick(700)
		_ok("saqqo_walks", e.pos.distance_to(from) > 60.0, id)
		_ok("saqqo_pours", e.job["n"] > 0, id)
	# погоня бежит по луже
	var e = _who("saqqo")
	_at(e.pos + Vector2(0, 60))
	City._tick(2)
	var w: int = e.job["n"]
	e.job["cry"] = 0.0
	City._tick(1)
	_ok("push", g._interact_target().get("obj") == e.job["spot"], g._interact_target().get("label", "-"))
	S._push(g, e.job["spot"])
	_ok("pushed", e.job["n"] == w + 1)
	var pool: Dictionary = e.job["pools"][w % 3]
	var guard = g._enemy("guard", 0, 0, [])
	guard.pos = pool["pos"]
	guard.state = "chase"
	guard.last_seen = g.hero.pos
	City._tick(2)
	_ok("slip", guard.stun > 1.0, guard.stun)
	guard.stun = 0.0
	guard.pos = pool["pos"]
	guard.state = "chase"
	City._tick(2)
	_ok("slip_once", guard.stun <= 0.0)
	guard.dead = true


static func _donkey() -> void:
	_open("home")
	var e = _who("elder", "ass")
	_ok("rider", e != null)
	if e == null:
		return
	_calm()
	var p: Dictionary = e.job["ass"]
	for v in e.job["ends"]:
		_ok("lane", not g._blocked(v, 13.0) and g._prop_pen(v, 13.0) <= 31.0, v / TS)
	_at(p["pos"] + Vector2(150, 0))
	City._tick(3)
	# мимо не протиснуться
	_ok("shut", g._prop_pen(p["pos"] + Vector2(0, 34), 13.0) > 0.0 and g._prop_pen(p["pos"] - Vector2(0, 34), 13.0) > 0.0)
	_at(p["pos"] + Vector2(70, 0))
	City._tick(2)
	var x: float = p["pos"].x
	City._tick(60)
	_ok("stands", absf(p["pos"].x - x) < 1.0, p["pos"].x - x)
	_ok("beg", g._interact_target().get("obj") == p, g._interact_target().get("label", "-"))
	S._beg(g, p)
	City._tick(120)
	_ok("yields", p["pos"].x < x - 20.0 or e.job["step"] == "nap", p["pos"].x - x)
	_at(p["pos"] + Vector2(300, 0))
	for i in 3000:
		City._tick()
		if e.job["step"] == "nap":
			break
	_ok("nap", e.job["step"] == "nap" and p["kind"] == "animal" and p["cols"].is_empty())
	_at(p["pos"] + Vector2(0, 30))
	City._tick(2)
	_ok("steal", g._interact_target().get("obj") == p, g._interact_target().get("label", "-"))
	g._take_prop(p)
	_ok("led", g.hero.pets.any(func(a): return a["kind"] == "donkey"))
	City._tick(260)
	_ok("wakes", e.job["step"] == "lost" and e.job.get("told", false))
	g.hero.pets = []


static func _kids() -> void:
	_open("mahalla")
	S.pals = 0
	var boy = _who("boy", "pair")
	_ok("kids", boy != null)
	if boy == null:
		return
	for q in boy.job["pair"]:
		_ok("kid_place", not g._blocked(q.pos, 13.0) and g._prop_pen(q.pos, 13.0) <= 0.0, q.pos / TS)
	_calm()
	_at(boy.job["spot"]["pos"] + Vector2(0, 40))
	g.hero.treats = 1
	City._tick(2)
	_ok("treat_near", g._interact_target().get("obj") == boy.job["spot"], g._interact_target().get("label", "-"))
	S._treat(g, boy.job["spot"])
	_ok("treat", S.pals == g.day_n and g.hero.treats == 0)
	var guard = g._enemy("guard", 0, 0, [])
	guard.pos = g.hero.pos + Vector2(300, 0)
	guard.face = 0.0
	S.whistle = 0.0
	City._tick(2)
	_ok("whistle", S.spy == guard and S.spy_t > 0.0)
	guard.pos = g.hero.pos + Vector2(200, 0)
	guard.state = "patrol"
	# украл змея: дружбе конец
	boy.job["reel"]["taken"] = true
	City._tick(3)
	_ok("wronged", S.foes == g.day_n and S.pals == 0)
	g.hero.crowd = false
	City._tick(240)      # мальчишка сперва набирает воздух
	_ok("give_away", guard.state == "chase" or guard.dead, guard.state)
	guard.dead = true


static func _night() -> void:
	_open("registan")
	_at(_who("dorboz").pos + Vector2(0, 90))
	City._tick(3)
	g.clock = g.NIGHT_START
	City._tick(40)
	_ok("home", _who("dorboz") == null and _who("saqqo") == null and g.enemies.all(func(e): return not e.job.has("gaze")))
	_ok("dervish_stays", _who("dervish") != null)
