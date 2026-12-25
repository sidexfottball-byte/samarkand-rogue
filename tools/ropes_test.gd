extends RefCounted
# Канаты между крышами (ropes.gd): --scn --district=city --only=ropes_test
# Вора ведут нажатия клавиш: лезет, идёт, бежит и срывается, прыгает, обрубает, пинает.
static var g
static var R
static var bad := []
static var P
static var mine := []


static func _ok(what: String, good: bool, more = "") -> void:
	if not good:
		bad.append("%s %s" % [what, str(more)])


static func _run(secs: float, move := Vector2.ZERO, keys := {}, till := Callable()) -> bool:
	for k in int(secs * 60.0):
		g.inp["move"] = move
		for q in keys:
			g.inp[q] = keys[q]
		g.time += 1.0 / 60.0
		g._update_play(1.0 / 60.0)
		for q in ["roll", "interact", "left_click", "attack"]:
			g.inp[q] = false
			keys.erase(q)
		if till.is_valid() and till.call():
			g.inp["move"] = Vector2.ZERO
			return true
	g.inp["move"] = Vector2.ZERO
	g.inp["wall"] = false
	g.inp["sneak"] = false
	return false


static func _rope(id: String) -> Dictionary:
	for i in R.by:
		if R.where(i) == id and not R.by[i].get("perch", false):
			return R.by[i]
	return {}


static func _fresh(id: String, side := 0) -> Dictionary:
	var h = g.hero
	h.rope = null
	h.ride = null
	h.hide = null
	h.roll_t = 0.0
	h.inv_t = 0.0
	h.kb = Vector2.ZERO
	h.dead = false
	h.hp = 5
	h.wet_t = 0.0
	g.wanted = false
	var r := _rope(id)
	r["cut"] = false
	r["nodes"] = []
	for p in r["props"]:
		p["kind"] = "use"
		p["label"] = "Забраться на канат"
	h.pos = R.foot(r, side) + Vector2(0, 6)
	g.town.stream(g, 9.0)
	for e in mine:
		e.pos = Vector2(-9000, -9000)
		e.job.erase("rope")
		e.dead = true
		g.town.people_all.erase(e)
	mine = []
	g.enemies.clear()
	g.projs.clear()
	_run(0.1)
	g.enemies.clear()
	return r


static func _up(id: String, side := 0) -> Dictionary:
	var r := _fresh(id, side)
	_run(0.05, Vector2.ZERO, {"interact": true})
	_run(1.1)
	return r


static func _foe(kind: String, at: Vector2):
	var e = g._enemy(kind, at.x / 48.0 - g.build_off.x, at.y / 48.0 - g.build_off.y, [at / 48.0 - g.build_off], 0.0)
	g._set_chase(e)
	mine.append(e)
	return e


static func _free() -> bool:
	return not g._blocked(g.hero.pos, 12.0)


static func run(game) -> String:
	g = game
	R = g.Ropes
	P = R.Phase
	bad = []
	g.god = false
	g.save_path = "user://ropes_test.json"
	g.clock = 400.0
	var h = g.hero
	_ok("count", R.by.size() == R.count(), R.by.size())
	for i in R.by:
		var r: Dictionary = R.by[i]
		if r.get("perch", false):       # площадки для навесов смотрит tents_test
			continue
		_ok("soft", not r["soft"].is_empty() and r["soft"].all(func(s): return absf(s[0] - r["a"].x) > 60.0 and absf(s[0] - r["b"].x) > 60.0), R.LIST[i])
		for side in 2:
			var f: Vector2 = R.foot(r, side)
			_ok("foot", not g._blocked(f, 13.0) and not g.lvl.path(f, R.foot(r, 1 - side)).is_empty(), R.LIST[i])
			_ok("near_door", not g.houses.doors.any(func(q): return q["at"].distance_to(f) < 40.0), R.LIST[i])
	# шагом: весь канат, ни разу не качнуло, с того края вниз
	var r := _up("bibi")
	_ok("up", h.rope != null and h.rope["phase"] == P.WALK and h.rope["up"] == R.HIGH and not g._hero_hidden(), h.rope)
	_ok("aloft", R.aloft(h) and g._interact_target().is_empty())
	var top := 0.0
	var across := _run(6.0, Vector2.RIGHT, {}, func(): return h.rope["u"] >= R.ledge(r, 1))
	_ok("across", across and h.rope["w"] == 0.0, h.rope)
	_run(0.4, Vector2.DOWN)
	_run(0.8)
	_ok("down", h.rope == null and h.ride == null and h.pos.distance_to(R.foot(r, 1)) < 30.0 and _free() and h.hp == 5, h.pos - r["b"])
	# бегом: сорвётся над телегой и окажется в сене
	r = _up("registan")
	_run(0.4, Vector2.RIGHT)
	var fell := _run(4.0, Vector2.RIGHT, {"wall": true}, func(): return h.rope == null or h.rope["phase"] == P.FALL)
	top = h.pos.x - r["a"].x
	_ok("run_falls", fell and top > 230.0 and top < 420.0, top)
	_run(0.8)
	_ok("ground", h.rope == null and (h.hide != null or h.hp == 4) and _free(), [h.pos, h.hp])
	# бег с передышками держится: качнулся, отдышался
	r = _up("registan")
	_run(1.0, Vector2.RIGHT, {"wall": true})
	var most: float = h.rope["w"]
	_run(1.2, Vector2.ZERO, {"wall": false})
	_ok("calm", h.rope != null and most > 0.35 and h.rope["w"] < 0.1, [most, h.rope])
	# прыгнул сам: без ран
	_run(0.05, Vector2.DOWN, {"roll": true})
	_ok("leaps", h.rope == null and h.roll_t > 0.0 and g.Leaps.lift(h) > 90.0, g.Leaps.lift(h))
	_run(1.0)
	_ok("safe_jump", h.hp == 5 and _free() and h.ride == null)
	# над голой мостовой больно
	r = _up("registan")
	_run(0.75, Vector2.RIGHT)
	h.rope["w"] = 1.5
	_run(1.2)
	_ok("hard", h.rope == null and h.hp == 4 and _free(), h.hp)
	# арык: мокрый, но целый
	r = _up("mahalla")
	_run(9.0, Vector2.RIGHT, {}, func(): return absf(h.pos.x - r["soft"][0][0]) < 10.0)
	h.rope["w"] = 1.5
	_run(1.2)
	_ok("arik", h.hp == 5 and h.wet_t > 0.0 and h.rope == null and _free(), [h.hp, h.wet_t])
	# стража лезет следом, канат обрублен, оба в сене, живы, злы и вор успевает уйти
	r = _up("bibi")
	var a = _foe("guard", R.foot(r, 0) + Vector2(20, -150))
	var b = _foe("watch", R.foot(r, 0) + Vector2(60, -210))
	var sh = _foe("shield", R.foot(r, 0) + Vector2(100, -170))
	_run(0.9, Vector2.RIGHT)
	_run(6.0, Vector2.RIGHT, {}, func(): return h.rope == null or h.rope["u"] >= R.ledge(r, 1))
	_ok("climbed", a.job.has("rope") and b.job.has("rope") and not sh.job.has("rope"), [a.job, b.job, h.rope])
	_run(1.0, Vector2.ZERO, {"interact": true}, func(): return r["cut"])
	_ok("cut", r["cut"] and a.job.has("rope") and a.job["rope"]["phase"] == P.FALL, a.job)
	var life: int = a.hp + b.hp
	_run(1.0)
	_ok("in_hay", not a.job.has("rope") and a.stun > 0.0 and a.job.has("bogged") and a.job["soaked"][0] == "hay" and not a.dead and a.hp + b.hp == life, [a.job, a.stun])
	_run(2.8)
	_ok("angry", a.stun <= 0.0 and a.state == "chase" and not a.job.has("bogged") and not g._blocked(a.pos, 12.0) and g._prop_pen(a.pos, 12.0) < 1.0 and h.rope != null, [a.stun, a.state, g._prop_pen(a.pos, 12.0)])
	_ok("no_rope", r["props"].all(func(p): return p["kind"] == "deco") and r["nodes"].size() > 5 and r["nodes"][-1][0].y < 3.0, r["nodes"])
	# пинок сбрасывает, снизу клинком не достать, на канате удар качает
	r = _up("bibi")
	_run(1.6, Vector2.RIGHT)
	a = _foe("guard", R.foot(r, 0) + Vector2(20, 0))
	g.hero.hp = 5
	var swayed := _run(5.0, Vector2.ZERO, {}, func(): return h.rope["w"] > 0.4)
	_ok("sway", swayed and h.hp == 5, h.rope["w"])
	_run(0.6, Vector2.ZERO, {"left_click": true})
	_ok("kick", not a.job.has("rope") or a.job["rope"]["phase"] == P.FALL, a.job)
	_run(1.0, Vector2.LEFT)
	_ok("kicked", a.stun > 0.0 and h.rope != null, a.stun)
	# лучник внизу стреляет вверх
	r = _up("registan")
	_run(1.6, Vector2.RIGHT)
	a = _foe("archer", h.pos + Vector2(60, 230))
	_ok("arrow", _run(5.0, Vector2.ZERO, {}, func(): return h.rope == null or h.rope["w"] > 0.4), h.rope)
	# вор слез: стражник не остаётся на крыше
	r = _up("bibi")
	a = _foe("guard", R.foot(r, 0) + Vector2(20, -100))
	_run(2.6, Vector2.RIGHT)
	_run(0.05, Vector2.DOWN, {"roll": true})
	h.hp = 99
	_ok("follows_down", _run(9.0, Vector2.ZERO, {}, func(): return not a.job.has("rope")) and not g._blocked(a.pos, 12.0), [a.job, a.pos - r["a"]])
	# новый день: канат натянут снова
	r["cut"] = true
	g.enemies.clear()
	g.day_n += 1
	for c in g.town.cells:
		if c["id"] == "bibi":
			g.town._refill(g, c)
	_ok("new_day", not _rope("bibi")["cut"])
	h.rope = null
	return "ropes ok=%s %s" % [bad.is_empty(), bad]
