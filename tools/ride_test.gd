extends RefCounted
# Проверка езды на големе: --scn --only=ride_test
const City := preload("res://tools/city_test.gd")
const Golem := preload("res://golem.gd")
const Ride := preload("res://golem_ride.gd")
const Hall := preload("res://tools/golem_test.gd")
const Foes := preload("res://deep_foes.gd")
const TS := 48.0
static var g
static var mid := Vector2.ZERO


static func _ok(name: String, ok: bool, more = "") -> void:
	City._say(name, ok, more)


static func _keys() -> void:
	for k in ["interact", "roll", "left_click", "attack"]:
		g.inp[k] = false
	g.inp["move"] = Vector2.ZERO


static func _tick(n: int) -> void:
	for i in n:
		g.time += 1.0 / 60.0
		g._update_play(1.0 / 60.0)
		for k in ["interact", "roll", "left_click"]:
			g.inp[k] = false


# голем посреди пустого зала, кулаки в полу, вор сбоку от них
static func _stuck(side := Vector2(70, 84), kit := "knife"):
	Hall.g = g
	Hall._hall()
	mid = Hall.mid
	_keys()
	g.hero.weapon = null
	g.hero.blade_on = ""
	g.kits_own = [kit]
	g.kit = kit
	var e = Golem.make(g, mid, 3)
	e.face = 0.0
	e.job["spot"] = mid + Vector2(68, 0)
	Golem._to(e, "stuck")
	g.hero.pos = mid + side
	_tick(1)
	return e


# честный игрок: жмёт против рывка и бьёт в затишье. true — голем его
static func _tame(e, hold := true, stab := true, n := 900) -> bool:
	for i in n:
		if g.hero.ride == null:
			return false
		var r: Dictionary = g.hero.ride
		if r["step"] == "drive":
			_keys()
			_tick(40)
			return true
		g.inp["move"] = Vector2(-float(r["side"]), 0) if hold and r["phase"] != "lull" else Vector2.ZERO
		g.inp["left_click"] = stab and r["step"] == "hold" and r["phase"] == "lull"
		_tick(1)
	return false


static func _mounted(side := Vector2(70, 84), kit := "knife"):
	var e = _stuck(side, kit)
	Ride.mount(g, e)
	return e


static func _free_spot() -> bool:
	return not g._blocked(g.hero.pos, 12.0)


static func run(game) -> String:
	g = game
	City.g = game
	City.bad = []
	g.clock = 300.0
	City._fresh("oldgrave")
	g.deep.enter(g)
	for q in [["golem", "buck", 11], ["golem", "ridle", 8], ["golem", "rwalk", 12], ["golem", "rslam", 15], ["golem", "ridle2", 8], ["golem", "rwalk2", 12], ["golem", "rslam2", 15], ["golem_top", "buck", 11], ["golem_top", "rslam2", 15]]:
		_ok("strip " + q[1], Golem.Mob.strip(q[0], q[1]) != null and Golem.Mob.frames(q[0], q[1]) == q[2])
	for q in [["mount", 9], ["cling", 11], ["plunge", 11], ["drive", 9], ["spur", 9]]:
		for look in ["hero", "hero_chapan_doppi", "hero_lamellar", "hero_leather"]:
			_ok("pose %s %s" % [q[0], look], g.Pix.Hero3D.frame(look, "se", q[0], q[1] - 1).size() == 3)
	# увяз — предлагает влезть; пока идёт или вор далеко — нет
	var e = _stuck()
	_ok("offer", g._interact_target().get("type", "") == "climb", g._interact_target())
	g.hero.pos = mid + Vector2(-190, 0)
	_ok("too_far", g._interact_target().get("type", "") != "climb")
	g.hero.pos = mid + Vector2(70, 84)
	Golem._to(e, "walk")
	_ok("not_walking", g._interact_target().get("type", "") != "climb")
	# E и Пробел в голема; Пробел от голема — обычный перекат
	e = _stuck()
	g.inp["interact"] = true
	_tick(2)
	_ok("by_e", Ride.on(g.hero), g.hero.ride)
	e = _stuck()
	g.inp["move"] = Vector2(-1, -1)
	g.inp["roll"] = true
	_tick(2)
	_ok("by_space", Ride.on(g.hero))
	e = _stuck()
	g.inp["move"] = Vector2(1, 1)
	g.inp["roll"] = true
	_tick(2)
	_ok("space_away", g.hero.ride == null and g.hero.roll_t > 0.0)
	# расшатан и вор за спиной: по E кирпич, по Пробелу наверх
	e = _stuck(Vector2(-60, 0))
	e.job["loose"] = true
	_tick(1)
	_ok("brick_first", g._interact_target().get("obj") == e.job["brick"], g._interact_target().get("label", ""))
	g.inp["move"] = Vector2.RIGHT
	g.inp["roll"] = true
	_tick(2)
	_ok("loose_climb", Ride.on(g.hero) and g.hero.ride["need"] == 1)
	# не держится — слетел, сердце минус, голем опять злой
	e = _mounted()
	var hp: int = g.hero.hp
	_ok("slips", not _tame(e, false, false) and g.hero.hp == hp - 1 and not e.job.has("rider"), [g.hero.hp, e.job["step"]])
	_tick(60)
	_ok("lands", _free_spot() and g.hero.roll_t <= 0.0 and e.job["step"] in ["walk", "wind"] and not e.dead, [e.job["step"], g.hero.pos / TS])
	# держится и бьёт — приручил, цел
	var wins := 0
	for k in 12:
		e = _mounted()
		hp = g.hero.hp
		wins += int(_tame(e) and g.hero.hp == hp)
	_ok("skill_wins", wins == 12, wins)
	# бьёт не глядя — чаще всего летит вниз
	var luck := 0
	for k in 12:
		e = _mounted(Vector2(70, 84), "sling")
		luck += int(_tame(e, false, true))
	_ok("no_skill", luck < 6, luck)
	# без клинка в руке нож с пояса: на укол больше; тупым — не приручить, но разбить
	e = _mounted(Vector2(70, 84), "sling")
	_ok("belt_knife", g.hero.ride["need"] == 3 and Ride.blade(g)["spr"] == "dagger")
	e = _mounted(Vector2(70, 84), "warhammer")
	_ok("blunt", not _tame(e) and e.job["step"] == "fall" or e.dead, e.job["step"])
	_tick(80)
	_ok("blunt_down", e.dead and _free_spot() and g.hero.hp > 0)
	# факел: пока верхом — за поясом, спрыгнул — снова горит
	e = _stuck()
	g.hero.torch = 2
	Ride.mount(g, e)
	_ok("torch_belt", g.hero.torch == 1)
	_tame(e)
	g.inp["roll"] = true
	_tick(5)
	_ok("torch_back", g.hero.torch == 2 and g.hero.ride == null)
	g.hero.torch = 0
	# ведёт: идёт, не лезет в стены, вор всегда при нём
	e = _mounted()
	_ok("tamed", _tame(e) and e.job["tame"])
	var stray := 0.0
	var walls := 0
	var from: Vector2 = e.pos
	for d in [Vector2.RIGHT, Vector2.UP, Vector2.LEFT, Vector2(-1, 1), Vector2.DOWN]:
		g.hero.ride["left"] = Ride.LIFE
		g.inp["move"] = d
		for i in 300:
			_tick(1)
			stray = maxf(stray, g.hero.pos.distance_to(e.pos))
			walls += int(g._blocked(e.pos, 12.0))
	_ok("walks", stray < 1.0 and walls == 0 and e.pos.distance_to(from) > 60.0, [stray, walls])
	_keys()
	# бьёт врагов: кости в крошку, щит не спасает, вор цел
	e = _mounted()
	_tame(e)
	var foes := []
	for q in [["bones", 60, 0], ["bones", 80, 40], ["shield", 100, -20], ["spark", 90, 20]]:
		foes.append(Foes.make(g, q[0], e.pos + Vector2(q[1], q[2]), 1))
	g.inp["aim"] = e.pos + Vector2(200, 0)
	g.inp["attack"] = true
	hp = g.hero.hp
	_tick(50)
	_keys()
	_ok("smash", foes.all(func(f): return f.dead) and g.hero.hp == hp and not e.dead, foes.map(func(f): return [f.type, f.hp, f.dead]))
	# удары по наезднику достаются голему
	var left: float = g.hero.ride["left"]
	g.hero.inv_t = 0.0
	g._hurt_hero(1, e.pos + Vector2(50, 0))
	_ok("shields", g.hero.hp == hp and g.hero.ride["left"] < left)
	# разбойник бьёт голема, но до кошелька наверху не дотянется
	var thug = g._enemy("guard", 0.0, 0.0, [])
	thug.pos = e.pos + Vector2(50, 0)
	thug.gang = true
	g.hero.coins = 100
	g.hero.inv_t = 0.0
	g._struck(thug)
	_ok("purse_safe", g.hero.coins == 100 and Ride.on(g.hero), g.hero.coins)
	thug.dead = true
	g.enemies.erase(thug)
	g._hurt_enemy(e, 5, Vector2.RIGHT, 0.0)
	_ok("own_safe", e.hp > 0 and not e.dead and e.job["step"] == "ridden")
	# ящики, колонна и слабая стена
	var box: Dictionary = g._prop("crate", (e.pos.x + 70) / TS, (e.pos.y + 30) / TS, g._circ(20.0))
	g._prop("pillar", (e.pos.x + 60) / TS, (e.pos.y - 40) / TS, [[Vector2(0, -6), 18.0]], true)
	var wall: Dictionary = Ride.niche(g, (e.pos + Vector2(100, -10)) / TS, 3)
	g.inp["aim"] = e.pos + Vector2(200, 0)
	g.inp["attack"] = true
	_tick(50)
	_keys()
	_ok("breaks", box.get("broken", false) and not g.props.any(func(p): return p["name"] == "pillar") and wall["open"] and g.props.any(func(p): return p.get("label", "") == "Тайник"), [box.get("broken", false), wall["open"]])
	# спрыгнул сам: голем рассыпался, рядом стоящему досталось, жаркий кирпич цел
	var near = Foes.make(g, "thug", e.pos + Vector2(-60, 10), 1)
	g.inp["move"] = Vector2.RIGHT
	g.inp["roll"] = true
	_tick(1)
	_ok("jumps", g.hero.ride == null and g.hero.roll_t > 0.0 and g.Leaps.lift(g.hero) > 100.0, g.Leaps.lift(g.hero))
	_tick(90)
	_ok("bricks_fly", e.dead and near.dead and g.hero.hp == hp and _free_spot(), [e.dead, near.hp, g.hero.hp])
	_ok("brick_left", g.props.filter(func(p): return p["name"] == "hot_brick" and not p["taken"] and p["kind"] == "loot").size() == 1)
	# досидел до конца: засыпало, кирпич выгорел
	e = _mounted()
	_tame(e)
	hp = g.hero.hp
	g.hero.ride["left"] = 0.3
	_tick(100)
	_ok("too_long", g.hero.ride == null and e.dead and g.hero.hp == hp - 1 and _free_spot(), [g.hero.hp, e.dead])
	_ok("brick_burnt", not g.props.any(func(p): return p["name"] == "hot_brick" and not p["taken"]))
	# последнее сердце: слетел насмерть — подземелье кончилось, ничего не зависло
	e = _mounted()
	g.hero.hp = 1
	_tame(e, false, false)
	_tick(30)
	_ok("dies_clean", g.hero.ride == null and g.town != null and not g.hero.dead and g.hero.hp > 0 and _free_spot() and g.hero.roll_t <= 0.0, [g.hero.dead, g.mode])
	g.deep.enter(g)
	# вора сняли как угодно — ничего не висит
	e = _mounted()
	_tame(e)
	g._leave_everything()
	_tick(80)
	_ok("dropped", e.dead and g.hero.ride == null)
	# комната открывается, хотя голем ещё под вором; лестница не мешает
	Hall._hall()
	var room: Dictionary = g.deep.rooms[-1]
	e = Golem.make(g, Hall.mid, 3)
	Golem._to(e, "stuck")
	room["foes"] = [e]
	room["waves"] = 1
	room["step"] = "fight"
	g.hero.pos = Hall.mid + Vector2(60, 40)
	_tick(1)
	Ride.mount(g, e)
	_ok("room_opens", _tame(e) and room["step"] == "open", room["step"])
	_ok("no_stairs", g._interact_target().is_empty())
	# скрин каждой стороны: место вора на башне не прыгает
	var jump := 0.0
	for a in 8:
		e.face = a * PI * 0.25
		var was := Vector2.INF
		for k in 12:
			g.hero.ride["gait"] = float(k)
			e.moving = true
			var q: Vector2 = Ride.crown(e, g.hero.ride)
			if was != Vector2.INF:
				jump = maxf(jump, q.distance_to(was))
			was = q
	_ok("steady", jump < 16.0, jump)
	g.deep.leave(g)
	_keys()
	g._enter_lair()
	return "ride ok=%s %s" % [str(City.bad.is_empty()), str(City.bad)]
