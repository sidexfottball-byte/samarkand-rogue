extends RefCounted
# Тихо убрать и утащить: --scn --district=city --only=hush_test. Всё настоящими нажатиями.
const City := preload("res://tools/city_test.gd")
const DT := 1.0 / 60.0
static var g


static func _ok(n: String, yes: bool, more = "") -> void:
	City._say(n, yes, str(more))


static func _tick(n := 1) -> void:
	for i in n:
		g.time += DT
		g._update_play(DT)
		for k in ["roll", "throw", "interact", "steal2"]:
			g.inp[k] = false


static func run(game) -> String:
	g = game
	City.g = g
	City.bad = []
	_all()
	g.inp["attack"] = false
	return "hush ok=%s bad=%s" % [City.bad.is_empty(), " | ".join(City.bad)]


# чистое место на площади и один стражник спиной к вору
static func _stage(weapon: String, type := "guard", gap := 40.0):
	g.inp["attack"] = false
	g.inp["move"] = Vector2.ZERO
	g.hero_drag = null
	g.hero.ride = null
	g.hero.rope = null
	g.hero.hide = null
	g.hero.hurt_t = 0.0
	g.Hush.S = {}
	g.Hush.kept = false
	g.hero.atk_cd = 0.0
	g.hero.atk_t = 0.0
	g.hero.weapon = null if weapon == "" else {"id": weapon, "dur": 20, "max": 20, "src": ""}
	g.enemies.clear()
	g.props = g.props.filter(func(p): return p["name"] != "weapon_drop")
	g.wanted = false
	var at: Vector2 = _spot()
	var e = g._enemy(type, 0, 0, [], 0.0)
	e.pos = at
	e.home = at
	e.state = "patrol"
	g.hero.pos = at - Vector2(gap, 0)
	g.hero.face = 0.0
	g.inp["aim"] = at
	return e


static var _at := Vector2.INF
static func _spot() -> Vector2:
	if _at != Vector2.INF:
		return _at
	for k in 900:
		var p: Vector2 = g.hero.pos + Vector2.from_angle(k * 0.7) * k * 1.4
		var ok := true
		for x in [-80, -40, 0, 40, 80]:
			for y in [-60, 0, 50]:
				var q := p + Vector2(x, y)
				ok = ok and not g._blocked(q, 16.0) and g._prop_pen(q, 20.0) <= 0.0 and g.lvl.is_floor(floori(q.x / 48.0), floori(q.y / 48.0))
		if ok:
			_at = p
			return p
	return g.hero.pos


static func _click(hold := false) -> void:
	g.inp["attack"] = true
	_tick(1)
	if not hold:
		g.inp["attack"] = false


static func _all() -> void:
	City._fresh("registan")
	g.Road.whole = true
	g.tutor.finish(g)
	g.god = false
	_at = Vector2.INF
	for q in [["pchak", ["gag", "trip"]], ["mace", ["clout"]], ["", ["choke"]]]:
		if q[0] == "":
			g.kit = "sling"
		var e = _stage(q[0])
		_ok("подсказка: " + str(q[1]), "ЛКМ" in g.Hush.hint(g), g.Hush.hint(g))
		_click()
		_ok("началось: " + str(q[1]), g.Hush.on(g) and g.Hush.S["kind"] in q[1] and e.dead, g.Hush.S.get("kind", "нет"))
		if not g.Hush.on(g):
			continue
		_ok("пока душит, вора видно", not g._hero_hidden())
		_ok("оружие ещё не упало", g.props.filter(func(p): return p["name"] == "weapon_drop" and p["pos"].distance_to(e.pos) < 200.0).is_empty())
		_tick(int(g.Hush.ACT[g.Hush.S["kind"]]["dur"] * 60.0) + 4)
		_ok("кончилось, вор свободен", not g.Hush.on(g) and g.hero.ride == null)
		_ok("оружие лежит у тела", g.props.any(func(p): return p["name"] == "weapon_drop" and p["pos"].distance_to(e.pos) < 90.0))
		_ok("тело на земле, рисуется само", e.dead and not e.job.has("draw"))
		var was: Vector2 = g.hero.pos
		g.inp["move"] = Vector2.LEFT
		_tick(20)
		_ok("идёт дальше", g.hero.pos.distance_to(was) > 20.0)
	# держит кнопку: тело сразу на руках, и второго удара нет
	var e = _stage("pchak")
	_click(true)
	_tick(110)
	_ok("держал: тело на руках", g.hero_drag == e and g.hero.atk_t <= 0.0, [g.hero_drag != null, g.hero.atk_t])
	g.inp["attack"] = false
	_tick(2)
	for mv in [Vector2.LEFT, Vector2.UP, Vector2.RIGHT, Vector2.DOWN]:
		g.inp["move"] = mv
		var far := 0.0
		for k in 45:
			_tick()
			far = maxf(far, e.pos.distance_to(g.hero.pos))
		_ok("тащит %s: тело рядом" % mv, far < 62.0 and e.pos.distance_to(g.hero.pos) > 14.0 and e.job.has("laid"), [far, e.pos - g.hero.pos])
	g.inp["move"] = Vector2.ZERO
	g.inp["steal2"] = true
	_tick(2)
	_ok("F: бросил", g.hero_drag == null)
	# не вышло: спереди, в погоне, далеко
	e = _stage("pchak")
	e.face = PI
	_ok("спереди нельзя", g.Hush.prey(g) == null)
	e.face = 0.0
	e.state = "chase"
	_ok("в погоне нельзя", g.Hush.prey(g) == null)
	# другой стражник ударил: сцена обрывается, вор не застрял, оружие не пропало
	e = _stage("pchak")
	_click()
	_tick(12)
	g._hurt_hero(1, g.hero.pos + Vector2(40, 0))
	_tick(30)
	_ok("прервали: вор свободен", g.hero.ride == null and not g.Hush.on(g) and e.dead)
	_ok("прервали: оружие на месте", g.props.any(func(p): return p["name"] == "weapon_drop" and p["pos"].distance_to(e.pos) < 90.0))
	g.hero.hp = g.hero.max_hp
	# бочка, фонтан
	for kind in ["barrel", "fountain"]:
		var box = null
		for p in g.props:
			if p.get("hide", "") == kind and box == null:
				box = p
		_ok("есть " + kind, box != null)
		if box == null:
			continue
		e = _stage("pchak")
		g.hero.pos = box["pos"] + Vector2(0, 40)
		g.enemies.clear()      # далёких город сам убирает: стражник выйдет потом
		g._enter_hide(box)
		_tick(45)
		e = g._enemy("guard", 0, 0, [], 0.0)
		e.pos = box["pos"] + Vector2(64, 10)
		e.face = PI
		e.alert = 0.0
		e.state = "patrol"
		e.stun = 9.0
		_ok(kind + ": подсказка", g.Hush.hint(g) != "", g.hero.hide)
		_click()
		_ok(kind + ": схватил, хоть тот и лицом", e.dead and g.Hush.on(g))
		_tick(80)
		_ok(kind + ": тело спрятано, вор всё ещё внутри", e.body_hidden and g._in_cover())
		g.inp["interact"] = true
		_tick(40)
		_ok(kind + ": вылез", g.hero.hide == null)
	# с каната
	for r in g.Ropes.by.values():
		if r.get("perch", false) or r["cut"]:
			continue
		e = _stage("pchak")
		g.Ropes.stand(g, r, 0)
		_tick(3)
		var under := false
		for k in range(2, 9):      # место под канатом, где человек вообще может стоять
			g.hero.rope["u"] = (r["b"].x - r["a"].x) * k * 0.1
			_tick(2)
			under = under or g.Hush._free(g, g.hero.pos + Vector2(12, 6))
			if under:
				break
		if not under:
			continue
		e = g._enemy("guard", 0, 0, [], 0.0)
		e.state = "patrol"
		e.pos = g.hero.pos + Vector2(12, 6)
		e.stun = 5.0
		var word: String = g.Hush.hint(g)
		_click()
		_ok("с каната на голову", e.dead and g.hero.rope == null and g.Hush.S.get("kind", "") == "drop", [word, g.Hush.S.get("kind", "")])
		_tick(70)
		_ok("слез целым", g.hero.ride == null and not g.hero.dead)
		break
