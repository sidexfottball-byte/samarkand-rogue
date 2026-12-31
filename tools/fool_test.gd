extends RefCounted
# Проверка обманок для дэва: --scn --only=fool_test
const City := preload("res://tools/city_test.gd")
const Foes := preload("res://deep_foes.gd")
const Fool := preload("res://fool.gd")
static var g


static func _ok(name: String, ok: bool, more = "") -> void:
	City._say(name, ok, more)


static func _tick(n: int) -> void:
	for i in n:
		g._process(1.0 / 60.0)


# ждём, пока дэв не займётся нужным делом
static func _wait(e, steps: Array, n := 900) -> bool:
	for i in n:
		_tick(1)
		if e.job["step"] in steps:
			return true
	return false


static func _den() -> Vector2:
	var D = g.deep
	D.floor_n = 3
	D._open(g)
	D.rooms[-1]["step"] = "open"
	g.hero.inv_t = 9999.0
	return (Vector2(D.rooms[-1]["box"].position) + Vector2(D.rooms[-1]["box"].size) * 0.5) * 48.0


static func run(game) -> String:
	g = game
	City.g = game
	City.bad = []
	g.clock = 300.0
	City._fresh("oldgrave")
	g.night.wine = 0
	g.deep.enter(g)
	var mid := _den()
	# вино: взял у стены, поставил, дэв пришёл, выпил, уснул, проснулся
	var jug: Dictionary = g.props.filter(func(p): return p.get("label", "") == "Взять кувшин вина")[0]
	g.hero.pos = jug["pos"] + Vector2(20, -20)
	_ok("jug_near", g._interact_target().get("obj") == jug, g._interact_target().get("label", "-"))
	g._interact()
	_ok("took", g.night.wine == 1 and not jug in g.props)
	_ok("no_dev", g._interact_target().get("label", "") != "Поставить кувшин вина")
	g.hero.pos = mid + Vector2(-260, 30)
	var e = Foes.make(g, "dev", mid + Vector2(120, 30), 3)
	_ok("offer", g._interact_target().get("label", "") == "Поставить кувшин вина", g._interact_target().get("label", "-"))
	g._interact()
	_ok("put", g.night.wine == 0 and g.props.any(func(p): return p.has("wine")))
	g.hero.pos = mid + Vector2(-520, -120)
	_ok("drinks", _wait(e, ["drink"]), e.job["step"])
	_ok("sleeps", _wait(e, ["sleep"], 200), e.job["step"])
	var hp: int = e.hp
	g._hurt_enemy(e, 1, Vector2.RIGHT, 0.0)
	_ok("double", e.hp == hp - 2, [hp, e.hp])
	g._hurt_enemy(e, 1, Vector2.RIGHT, 0.0)
	_ok("still_sleeps", e.job["step"] == "sleep")
	g._hurt_enemy(e, 1, Vector2.RIGHT, 0.0)
	_ok("woke", e.job["step"] == "walk", e.job["step"])
	# яма: стук за ямой, бежит, проваливается, вылезает
	mid = _den()
	e = Foes.make(g, "dev", mid + Vector2(90, 30), 3)
	g.hero.pos = mid + Vector2(-60, -150)
	var pit: Dictionary = g.props.filter(func(p): return p.has("trap") and p["pos"].x > mid.x)[0]
	g._noise(mid + Vector2(560, 32), 5.0)
	_ok("hears", e.job["step"] == "heed", e.job["step"])
	hp = e.hp
	_ok("falls", _wait(e, ["pit"], 300), e.job["step"])
	_ok("pit_hurts", e.hp == hp - 5 and pit["open"], [hp, e.hp])
	_ok("climbs", _wait(e, ["rest", "walk"], 500) and e.pos.distance_to(pit["pos"]) > 50.0 and g._prop_pen(e.pos, 13.0) <= 0.5, [e.job["step"], e.pos.distance_to(pit["pos"])])
	# свои шаги вора за чужой стук он не принимает
	e.job["deaf"] = 0.0
	Fool._to(e, "walk")
	g._noise(g.hero.pos, 9.0, true)
	_ok("own_noise", e.job["step"] == "walk")
	# вор по треснувшей плите проходит
	var other: Dictionary = g.props.filter(func(p): return p.has("trap") and p["pos"].x < mid.x)[0]
	_ok("thief_light", g._prop_pen(other["pos"], 13.0) <= 0.0 and not other["open"])
	# камень: дэв лезет на стражника, а не на вора
	g.enemies.clear()
	mid = _den()
	e = Foes.make(g, "dev", mid + Vector2(0, 30), 3)
	var guard = Foes.make(g, "shield", mid + Vector2(230, 40), 3)
	guard.hp = 5
	g.hero.pos = mid + Vector2(-330, 30)
	e.job["t"] = 0.0      # отсчёт у дэва случайный: иногда он уже замахнулся, и камень ему нипочём. Здесь он спокоен
	e.job["crack_at"] = g.time + 9.0
	g.projs.append({"pos": e.pos + Vector2(-60, -22), "vel": Vector2(600, 0), "dmg": 1, "own": "hero", "kind": "stone", "life": 1.0})
	_tick(8)
	_ok("blames", e.job["step"] in ["hunt", "club"] and e.job["foe"] == guard, [e.job["step"], e.hp, e.pos - mid, guard.dead, guard.stun, guard.pos - mid, g.hero.pos - mid, g.projs.map(func(q): return [q["kind"], q["pos"] - mid]), e.type])
	for i in 400:
		_tick(1)
		if guard.hp < 5 or guard.dead:
			break
	_ok("clubs", guard.hp < 5 or guard.dead, [guard.hp, e.job["step"], e.job.get("mad", -1.0), guard.pos - e.pos, guard.state])
	_ok("calms", _wait(e, ["walk", "rest", "aim"], 900), e.job["step"])
	# рядом никого — камень просто камень
	g.enemies.clear()
	e = Foes.make(g, "dev", mid + Vector2(0, 30), 3)
	hp = e.hp
	g.projs.append({"pos": e.pos + Vector2(-60, -22), "vel": Vector2(600, 0), "dmg": 1, "own": "hero", "kind": "stone", "life": 1.0})
	_tick(8)
	_ok("alone", e.job["step"] in ["walk", "aim", "lift"] and e.hp == hp - 1, [e.job["step"], hp, e.hp])
	# телёнок дэва так же прост
	g.enemies.clear()
	e = Foes.make(g, "calf", mid + Vector2(60, 30), 3)
	g.night.wine = 1
	g.hero.pos = mid + Vector2(-140, 30)
	g.hero.face = 0.0
	Fool.put(g)
	g.hero.pos = mid + Vector2(-560, 30)
	_ok("calf", _wait(e, ["sleep"], 900), e.job["step"])
	_ok("saved", int(JSON.parse_string(JSON.stringify(g.night.data()))["wine"]) == 0)
	g.enemies.clear()
	g.deep.leave(g)
	g.city_on = false
	g._new_run()
	return "fool ok=%s bad=%s" % [City.bad.is_empty(), str(City.bad)]
