extends RefCounted
# Проверка питомцев: --scn --only=pets_test
const City := preload("res://tools/city_test.gd")
const Pets := preload("res://pets.gd")
static var g
static var mine: Array = []


static func _ok(name: String, ok: bool, more = "") -> void:
	City._say(name, ok, more)


static func _tick(n: int) -> void:
	for i in n:
		if g.town != null:
			# чужая стража не мешает, колокол не зовёт подмогу
			g.chase_time = 0.0
			g.bell_done = true
			for e in g.enemies:
				if not e in mine:
					e.straw = true
					e.stun = 99.0
		g._process(1.0 / 60.0)


static func _pet(kind: String, lv: int) -> Dictionary:
	var a := {"kind": kind, "owner": "", "hid": -1, "own": true, "with": true, "lv": lv, "pos": g.hero.pos + Vector2(-46, 0)}
	g.hero.pets = [a]
	return a


# враг стоит на месте: проверяем только питомца
static func _foe(off: Vector2, type := "guard"):
	var e = g._enemy(type, 0.0, 0.0, [])
	e.pos = g.hero.pos + off
	e.hp = 30
	e.state = "chase"
	e.alert = 1.0
	e.last_seen = g.hero.pos
	mine.append(e)
	return e


# город помнит своих врагов и вернёт их, поэтому прежних убираем насовсем
static func _clear() -> void:
	for e in mine:
		e.dead = true
		e.gone = true
	mine = []


static func run(game) -> String:
	g = game
	City.g = game
	City.bad = []
	City._fresh("registan")
	_clear()
	g.god = true
	# пока за вором не гонятся, питомец его не выдаёт
	var a := _pet("dog", 1)
	var e = _foe(Vector2(150, 0))
	e.state = "patrol"
	e.alert = 0.0
	e.face = 0.0
	e.stun = 99.0
	_tick(90)
	_ok("quiet", e.hp == 30 and a["st"] == "follow", [e.hp, a["st"]])
	# погоня: пёс бежит и кусает, но не слишком часто
	for kind in ["dog", "cat"]:
		var hits := []
		for lv in [1, 2, 3]:
			_clear()
			a = _pet(kind, lv)
			e = _foe(Vector2(150, 0))
			e.stun = 999.0
			_tick(480)
			hits.append(30 - e.hp)
		if kind == "dog":
			_ok("bites_" + kind, hits[0] >= 2 and hits[0] <= 8 and hits[2] > hits[0], hits)
		else:      # кошка только царапает (mettle.gd)
			_ok("bites_" + kind, hits[0] <= 2 and hits[2] >= hits[0] and hits[2] <= 4, hits)
	# пёс второй ступени держит врага
	_clear()
	a = _pet("dog", 2)
	e = _foe(Vector2(120, 0))
	var held := false
	for i in 240:
		_tick(1)
		held = held or a["st"] == "bite" and e.stun > 0.3
	_ok("holds", held)
	# лай оглушает двоих
	_clear()
	a = _pet("dog", 3)
	e = _foe(Vector2(130, 0))
	var e2 = _foe(Vector2(130, 50))
	var both := false
	for i in 120:
		_tick(1)
		both = both or e.stun > 0.8 and e2.stun > 0.8
	_ok("roar", both)
	# щит спереди не прокусить
	_clear()
	a = _pet("dog", 1)
	e = _foe(Vector2(100, 0), "shield")
	e.face = PI
	Pets._ready_pet(a)
	a["pos"] = e.pos - Vector2(40, 0)
	Pets._bite(g, a, e, Vector2.RIGHT)
	_ok("shield", e.hp == 30 and a["st"] == "back", e.hp)
	# удар стражника роняет питомца, потом он встаёт
	_clear()
	a = _pet("cat", 1)
	_tick(1)
	for k in 3:
		Pets.hurt(g, a, Vector2.RIGHT)
	_ok("down", a["st"] == "down")
	g.hero.pos += Vector2(200, 0)
	_tick(120)
	_ok("lies", a["st"] == "down")
	g.hero.pos = a["pos"] + Vector2(30, 0)
	_tick(200)
	_ok("rises_near", a["st"] == "follow" and a["hp"] == 3, [a["st"], a["hp"], a["t"]])
	# команда: пёс добегает сам, а не прыгает по карте
	a = _pet("dog", 1)
	_tick(1)
	var was: Vector2 = a["pos"]
	_ok("order", Pets.order(g, g.hero.pos + Vector2(200, 0)))
	_tick(3)
	_ok("runs", a["pos"].distance_to(was) < 40.0, a["pos"].distance_to(was))
	var barked := false
	for i in 150:
		_tick(1)
		barked = barked or a["st"] == "stay"
	_ok("barks", barked)
	# девять жизней: один раз за вылазку
	g.god = false
	a = _pet("cat", 3)
	g.hero.hp = 1
	g.hero.inv_t = 0.0
	g._hurt_hero(3, g.hero.pos + Vector2(20, 0))
	_ok("saved", not g.hero.dead and g.hero.hp == 2 and g.mode == "play", g.hero.hp)
	_ok("once", not Pets.save_life(g))
	a = _pet("cat", 2)
	_ok("only_top", not Pets.save_life(g))
	# в подземелье питомцы идут следом и дерутся
	a = _pet("dog", 3)
	g.deep.enter(g)
	_tick(20)
	_ok("deep_near", a["pos"].distance_to(g.hero.pos) < 120.0, a["pos"].distance_to(g.hero.pos))
	e = load("res://deep_foes.gd").make(g, "bones", g.hero.pos + Vector2(110, 0), 1)
	g.hero.inv_t = 99.0
	for i in 1500:
		_tick(1)
		if e.dead:
			break
	_ok("deep_kill", e.dead, e.job["step"])
	g.deep.leave(g)
	# дом: учёба стоит денег, ступень хранится в сейве, с вором идут двое
	g.hero.pets = []
	g.Yard.fresh()
	g.pen = [{"kind": "dog", "owner": "", "hid": -1, "own": true, "with": false, "lv": 1}, {"kind": "cat", "owner": "", "hid": -1, "own": true, "with": true, "lv": 1}, {"kind": "cat", "owner": "", "hid": -1, "own": true, "with": true, "lv": 1}]
	g.bank = 100
	_ok("teach", Pets.teach(g, g.pen[0]) and g.bank == 20 and g.pen[0]["lv"] == 2 and not Pets.teach(g, g.pen[0]), g.bank)
	var list := []
	for i in g.pen.size():
		list.append(g.den.beast(g, i, Vector2.ZERO))
	var pets: Array = list.filter(func(o): return o["kind"] == "animal")
	pets[0]["alt_act"].call()
	_ok("team", not g.pen[0]["with"])
	pets[1]["alt_act"].call()
	pets[0]["alt_act"].call()
	_ok("team_swap", g.pen[0]["with"] and not g.pen[1]["with"])
	g._save()
	g.pen = []
	g._load_save()
	_ok("save", g.pen.size() == 3 and g.pen[0]["lv"] == 2, g.pen)
	g._pets_out()
	_ok("out", g.hero.pets.size() == 2 and g.hero.pets.any(func(x): return x["lv"] == 2))
	g._pets_home()
	_ok("home", g.pen.size() == 3 and g.pen.any(func(x): return x["lv"] == 2))
	# враг пропал вместе с частью города — питомец бросает его
	_clear()
	a = _pet("dog", 1)
	e = _foe(Vector2(150, 0))
	_tick(10)
	g.town.cells.map(func(c): c.get("enemies", []).erase(e))
	g.enemies.erase(e)
	_tick(30)
	_ok("lost_foe", a["foe"] == null and a["st"] == "follow", a["st"])
	g.hero.pets = []
	# все кадры рисуются
	var A = load("res://pets_art.gd")
	for kind in ["dog", "cat"]:
		for anim in A.FRAMES:
			for f in A.FRAMES[anim]:
				_ok("art", not A.make("pet:%s:3:%s" % [kind, anim], f).is_invisible(), anim)
	g.pen = []
	return "pets ok=%s bad=%s" % [City.bad.is_empty(), str(City.bad)]
