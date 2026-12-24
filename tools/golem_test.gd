extends RefCounted
# Проверка кирпичного голема: --scn --only=golem_test
const City := preload("res://tools/city_test.gd")
const Golem := preload("res://golem.gd")
const TS := 48.0
static var g
static var mid := Vector2.ZERO


static func _ok(name: String, ok: bool, more = "") -> void:
	City._say(name, ok, more)


static func _tick(n: int) -> void:
	for i in n:
		g.time += 1.0 / 60.0
		g._update_play(1.0 / 60.0)
		g.inp["interact"] = false


# пустой зал без ловушек и колонн
static func _hall() -> void:
	g.deep.floor_n = 3
	g.deep._open(g)
	g.deep.rooms[-1]["step"] = "open"
	g.props = g.props.filter(func(p): return p["name"] == "rope")
	g.enemies.clear()
	g.traps = []
	var b: Rect2i = g.deep.rooms[-1]["box"]
	mid = (Vector2(b.position) + Vector2(b.size) * 0.5) * TS
	g.god = false
	g.hero.hp = 5
	g.hero.inv_t = 0.0
	g.hero.pets = []
	g.hero.bag = []
	g._reset_actor(mid / TS, true)
	g.hero.hp = 5


static func _lay():
	return Golem.lay(g, mid / TS, 3, g.deep.rooms[-1]["box"])


static func _until(e, step: String, n := 600) -> bool:
	for i in n:
		if e.job["step"] == step:
			return true
		_tick(1)
	return false


# идёт мимо груды на расстоянии off; крадучись или нет
static func _pass(sneak: bool, off: float):
	_hall()
	var e = _lay()
	g.hero.pos = mid + Vector2(-260, off)
	g.inp["sneak"] = sneak
	g.inp["move"] = Vector2.RIGHT
	for i in 900:
		_tick(1)
		if g.hero.pos.x > mid.x + 260.0 or e.job["step"] != "heap":
			break
	g.inp["move"] = Vector2.ZERO
	return e


static func run(game) -> String:
	g = game
	City.g = game
	City.bad = []
	g.clock = 300.0
	g.deep.enter(g)
	# картинки на месте: пять сторон и карта света
	for anim in {"idle": 8, "walk": 12, "slam": 15, "stuck": 6, "hurt": 3, "rise": 14, "fall": 12, "heap": 2, "cold": 1}:
		var t = Golem.Mob.strip("golem", anim)
		_ok("strip " + anim, t != null and Golem.Mob.frames("golem", anim) == {"idle": 8, "walk": 12, "slam": 15, "stuck": 6, "hurt": 3, "rise": 14, "fall": 12, "heap": 2, "cold": 1}[anim])
	_ok("smear", Golem.Smear.sheet("golem_slam") != null)
	# крадучись мимо — спит, бегом — проснулся
	var e = _pass(true, 60.0)
	_ok("quiet_pass", e.job["step"] == "heap" and g.hero.pos.x > mid.x + 200.0 and e.state != "chase", [e.job["step"], g.hero.pos.x - mid.x])
	e = _pass(false, 60.0)
	_ok("loud_wakes", e.job["step"] != "heap", e.job["step"])
	# встаёт груда целиком, пока не встала — не бьёт
	g.hero.pos = mid + Vector2(60, 60)
	var hp: int = g.hero.hp
	_ok("rises", _until(e, "walk", 200) and g.hero.hp == hp, [e.job["step"], g.hero.hp])
	# стоит на месте удара — два сердца; место показано заранее и дальше не едет
	g.hero.pos = e.pos + Vector2(80, 0)
	_ok("winds", _until(e, "wind", 400), e.job["step"])
	_tick(int(Golem.LOCK * 60.0) + 2)
	var spot: Vector2 = e.job["spot"]
	g.hero.pos = spot
	g.hero.inv_t = 0.0
	hp = g.hero.hp
	_ok("warned", e.job["step"] == "wind" and g.hero.hp == hp, e.job["step"])
	_until(e, "stuck", 90)
	_ok("hits_there", g.hero.hp == hp - Golem.HARD and e.job["spot"] == spot, [hp, g.hero.hp])
	# ушёл из круга — цел, каждый раз
	var hurt := 0
	var swings := 0
	g.hero.hp = 5
	for k in 6:
		_until(e, "wind", 700)
		_tick(int(Golem.LOCK * 60.0) + 2)
		var out: Vector2 = (g.hero.pos - (e.job["spot"] as Vector2)).normalized()
		g.hero.pos = g._slide(g.hero.pos, Vector2.ZERO, 13.0)
		g.hero.pos = (e.job["spot"] as Vector2) + (out if out != Vector2.ZERO else Vector2.DOWN) * (float(e.job["wide"]) + 6.0)
		g.hero.inv_t = 0.0
		hp = g.hero.hp
		_until(e, "stuck", 90)
		swings += 1
		hurt += hp - g.hero.hp
	_ok("misses_outside", swings == 6 and hurt == 0, [swings, hurt])
	# спереди крепкий, по спине больно
	e.hp = 30
	e.job["full"] = 30
	e.face = 0.0
	Golem._to(e, "stuck")
	g.hero.pos = e.pos + Vector2(60, 0)
	g._hurt_enemy(e, 1, Vector2.LEFT, 0.0)
	var front: int = 30 - e.hp
	e.hp = 30
	g.hero.pos = e.pos + Vector2(-60, 0)
	g._hurt_enemy(e, 1, Vector2.RIGHT, 0.0)
	_ok("weak_back", 30 - e.hp == front + 2, [front, 30 - e.hp])
	# у целого голема кирпич не вынуть, у побитого и увязшего — можно
	var brick: Dictionary = e.job["brick"]
	Golem._to(e, "stuck")
	_tick(1)
	_ok("tight", brick["kind"] == "deco" and not e.job["loose"])
	e.hp = 17
	g._hurt_enemy(e, 1, Vector2.RIGHT, 0.0)
	Golem._to(e, "stuck")
	_tick(1)
	g.hero.pos = e.pos + Vector2(-60, 0)
	_ok("offer", e.job["loose"] and g._interact_target().get("obj") == brick, g._interact_target().get("label", ""))
	g._interact()
	_ok("falls", _until(e, "fall", 95), e.job["step"])
	_tick(60)
	_ok("pulled_dead", e.dead and not e in g.enemies and g.hero.bag.any(func(x): return x["id"] == "hot_brick"), g.hero.bag.size())
	# не успел вынуть: кулаки вышли, руки пустые
	_hall()
	e = Golem.make(g, mid, 3)
	e.job["loose"] = true
	e.face = 0.0
	Golem._to(e, "stuck")
	e.job["t"] = Golem.STUCK - 0.3
	g.hero.pos = mid + Vector2(-60, 0)
	_tick(1)
	g._interact()
	_tick(40)
	_ok("too_late", not e.dead and g.hero.steal == null and g.hero.bag.is_empty(), [e.job["step"], g.hero.bag.size()])
	# тихий вор вынимает кирпич из спящей груды
	_hall()
	e = _lay()
	var kills: int = g.stat["kills"]
	var gold: int = g.hero.coins
	g.inp["sneak"] = true
	g.hero.pos = mid + Vector2(0, 60)
	_tick(2)
	_ok("heap_offer", g._interact_target().get("obj") == e.job["brick"], g._interact_target().get("label", ""))
	g._interact()
	var woke := false
	for i in 200:
		_tick(1)
		woke = woke or not e.job["step"] == "heap"
	_ok("quiet_theft", e.dead and not woke and g.hero.bag.size() == 1 and g.stat["kills"] == kills + 1 and g.hero.coins > gold and g.hero.hp == 5, [e.dead, woke, g.hero.bag.size(), g.hero.hp])
	# ударил спящую груду — разбудил, а не убил
	_hall()
	e = _lay()
	g._kill_enemy(e, true)
	_hall()
	e = _lay()
	g.hero.pos = mid + Vector2(-60, 0)
	g._start_attack(e.pos)
	_tick(30)
	_ok("blow_wakes", not e.dead and e.job["step"] != "heap", e.job["step"])
	_hall()
	e = _lay()
	g._kill_enemy(e, true)
	_ok("no_choke", not e.dead and e.job["step"] == "stir", e.job["step"])
	# вор вышел из комнаты — голем вернулся и лёг
	_until(e, "walk", 200)
	g.hero.pos = (g.deep.rooms[2]["box"].position as Vector2i) * TS + Vector2(200, 200)
	_ok("goes_home", _until(e, "heap", 900) and e.pos.distance_to(mid) < 60.0, [e.job["step"], e.pos.distance_to(mid)])
	# засиделся за спиной — удар вокруг себя
	_hall()
	e = Golem.make(g, mid, 3)
	Golem._to(e, "walk")
	var round_ := false
	for i in 400:
		g.hero.pos = e.pos - Vector2.from_angle(e.face) * 62.0
		g.hero.inv_t = 9.0
		_tick(1)
		if e.job["step"] == "wind":
			round_ = e.job["wide"] == Golem.ROUND and e.job["spot"] == e.pos
			break
	_ok("shakes_off", round_, e.job["step"])
	# убит в бою: рассыпался, кирпич лежит в обломках, его можно поднять
	g.hero.inv_t = 9.0
	g._hurt_enemy(e, 99, Vector2.RIGHT, 0.0)
	_ok("not_at_once", not e.dead and e.job["step"] == "fall", e.job["step"])
	_tick(60)
	var left: Array = g.props.filter(func(p): return p["name"] == "hot_brick" and not p["taken"])
	_ok("cold", g.props.filter(func(p): return p["name"] == "cold_heap").size() == 1)
	_ok("drop", e.dead and left.size() == 1 and left[0]["kind"] == "loot", left.size())
	g.hero.pos = left[0]["pos"] + Vector2(0, 30)
	g._interact()
	_tick(60)
	_ok("picked", g.hero.bag.size() == 1 and g.hero.bag[0]["id"] == "hot_brick", g.hero.bag.size())
	# глубже встречается сам: в комнате с кладом и последним в бою; комната открывается, когда он пал
	var lying := 0
	var free := true
	for n in 72:
		g.deep.floor_n = 4
		g.deep._open(g)
		for q in g.enemies:
			if q.job.get("kind", "") == "golem":
				lying += 1
				free = free and not g._blocked(q.pos, 13.0) and q.job["step"] == "heap" and g._prop_pen(q.pos, 13.0) <= 0.0
	_ok("lies_in_loot", lying > 4 and lying < 54 and free, [lying, free])
	var last: Dictionary = g.deep.rooms[-1]
	var met := false
	for n in 60:
		last["waves"] = 1
		g.deep._wave(g, last)
		met = met or last["marks"].any(func(m): return m[0] == "golem")
	_ok("guards_exit", met)
	last["marks"] = [["golem", (Vector2(last["box"].position) + Vector2(last["box"].size) * 0.5) * TS]]
	last["foes"] = []
	g.hero.pos = last["marks"][0][1] + Vector2(-150, 60)
	g.hero.inv_t = 999.0
	_tick(170)
	_ok("room_fight", last["foes"].size() == 1 and last["step"] == "fight" and last["foes"][0].job["step"] != "heap", last["step"])
	g._hurt_enemy(last["foes"][0], 99, Vector2.RIGHT, 0.0)
	_tick(70)
	_ok("room_open", last["step"] == "open", last["step"])
	g.deep.leave(g)
	g.inp["sneak"] = false
	g._enter_lair()
	return "golem ok=%s %s" % [str(City.bad.is_empty()), str(City.bad)]
