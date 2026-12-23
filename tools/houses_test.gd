extends RefCounted
# Проверка домов изнутри: --scn --only=houses_test --part=doors (каждая дверь города) или --part=life (хозяева, стража, совесть)
const OWN := ["mine", "site", "ruin", "guild"]      # их проверяют yard_test, works_test и guild_test
const City := preload("res://tools/city_test.gd")
const TS := 48.0
static var g
static var hs


static func _ok(name: String, ok: bool, more = "") -> void:
	City._say(name, ok, more)


static func _tick(n := 1) -> void:
	City._tick(n)


static func _open(t: float) -> void:
	g.clock = t
	hs.restore({})
	g.heat = 0
	City._fresh("home")
	g.god = true
	g.hero.coins = 50
	_calm()


static func _calm() -> void:
	for e in g.town.people_all:
		if not g._is_civ(e):
			e.pos += Vector2(9000, 0)
			e.wps = []
			e.state = "patrol"
			e.alert = 0.0


static func _go(kind: String, skip := 0) -> Dictionary:
	for d in hs.doors:
		if d["kind"] == kind and d["site"].is_empty():
			if skip == 0:
				g._leave_everything()
				g.hero.pos = d["at"]
				g.hero.dead = false
				g.hero.hp = 5
				g.mode = "play"
				City._still()
				hs.enter(g, d)
				return d
			skip -= 1
	_ok("no_" + kind, false)
	return {}


static func _thing(field: String, value) -> Dictionary:
	for p in g.props:
		if p.get(field) is String and p[field] == value:
			return p
	return {}


# убрать хозяев с глаз
static func _away() -> void:
	for e in hs.folk:
		e.gone = true
	hs.folk = []
	_tick()


static func _use(p: Dictionary) -> bool:
	g.hero.pos = hs._beside(g, p)
	var tg: Dictionary = g._interact_target(true)
	if tg.get("obj") != p:
		return false
	g._interact()
	return true


static func run(game) -> String:
	g = game
	hs = g.houses
	City.g = game
	City.bad = []
	var heat0: int = g.heat
	var part := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--part="):
			part = a.substr(7)
	_open(400.0)
	if part != "life":
		_every()
		_street()
		_facade()
		_order()
		_roof()
	if part != "doors":
		_day()
		_night()
		_search()
		_shame()
		_love()
		_tea()
		_bath()
		_jail()
		_saves()
	hs.leave(g, Vector2.INF, true)
	hs.restore({})
	g.heat = heat0
	g.god = false
	g.city_on = false
	g._new_run()
	return "houses %s ok=%s bad=%s" % [part, City.bad.is_empty(), str(City.bad)]


# каждая дверь города: войти, дойти до каждой вещи, выйти на то же место, и ничего на улице не сбилось
static func _every() -> void:
	var fronts: int = g.town.fronts_all.size()
	var by := {}
	for d in hs.doors:
		by[d["kind"]] = int(by.get(d["kind"], 0)) + 1
	var worst := 0
	var sum := 0
	var town = g.town
	var props: int = town.props_all.size()
	var cells := {}
	var stuck := []
	for n in hs.doors.size():
		var d: Dictionary = hs.doors[n]
		cells[d["cell"]] = true
		g.hero.pos = d["at"]
		if g._blocked(d["at"], 12.0) or g._prop_pen(d["at"], 12.0) > 6.0:
			stuck.append("дверь %s %s" % [d["id"], d["at"] / 48.0])
		var t0 := Time.get_ticks_usec()
		hs.enter(g, d)
		var ms := int((Time.get_ticks_usec() - t0) / 1000.0)
		worst = maxi(worst, ms)
		sum += ms
		if d["kind"] in OWN and not hs.on:
			g.Talk.close()        # двор на продаже, стройка и дом гильдии: у двери разговор, а внутрь не пускают
			continue
		if not hs.on:
			stuck.append("не вошёл " + d["id"])
			continue
		var seen := _flood(g.hero.pos)
		for p in g.props:
			if p["kind"] in ["deco"] or p["taken"]:
				continue
			var got := false
			for t: Vector2i in seen:
				if g.lvl.center_of(t).distance_to(p["pos"]) < 74.0:
					got = true
					break
			if not got:
				stuck.append("%s %s %s" % [d["kind"], d["id"], p["name"]])
		for s in hs.plan.spots:
			if not seen.has(g.lvl.tile_of(s[0] * TS)):
				stuck.append("%s %s хозяин %s" % [d["kind"], d["id"], str(s[0])])
		hs.leave(g, Vector2.INF, true)
		if g.town != town or g.lvl != town or g.hero.pos != d["at"]:
			stuck.append("не вышел " + d["id"])
	_ok("doors", hs.doors.size() >= fronts * 0.93, "%d из %d" % [hs.doors.size(), fronts])
	_ok("kinds", by.keys().all(func(k): return k in OWN or k in ["poor", "upper", "rich", "tea", "bath"]) and by["poor"] > 60 and by["upper"] > 60 and by["rich"] > 15 and by["tea"] >= 12 and by["bath"] >= 12, by)
	_ok("cells", cells.size() >= 15, cells.size())
	_ok("reach", stuck.is_empty(), stuck.slice(0, 12))
	_ok("same_town", town.props_all.size() == props, "%d %d" % [town.props_all.size(), props])
	print("HOUSES дверей %d из %d %s, вход в среднем %d мс, худший %d мс" % [hs.doors.size(), fronts, str(by), sum / maxi(1, hs.doors.size()), worst])


# куда дойдёт вор от порога, с лестницами
static func _flood(from: Vector2) -> Dictionary:
	var seen := {}
	var list: Array[Vector2i] = [g.lvl.tile_of(from)]
	for p in g.props:
		if p["name"] == "ladder_top":
			list.append(g.lvl.tile_of(p["pos"] + Vector2(0, 40)))
	while not list.is_empty():
		var t: Vector2i = list.pop_back()
		if seen.has(t) or not g.lvl.is_floor(t.x, t.y) or g._prop_pen(g.lvl.center_of(t), 13.0) > 5.0:
			continue
		seen[t] = true
		for v: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			list.append(t + v)
	return seen


# фасад сам говорит, что это за дом и где у него дверь: внутри то же самое
static func _facade() -> void:
	var f: Dictionary = {}
	for d in hs.doors:
		if d["kind"] == "poor" and d["site"].is_empty():
			for q in g.town.fronts_all:
				if "%d_%d" % [q["p"].x, q["p"].y] == d["id"]:
					f = q
			break
	f["kind"] = "balahana"
	f["door"] = 25
	hs.settle(g)
	for d in hs.doors:
		if d["id"] == "%d_%d" % [f["p"].x, f["p"].y]:
			_ok("facade_kind", d["kind"] == "upper", d["kind"])
			_ok("facade_door", not d["painted"] or is_equal_approx(d["at"].x, f["p"].x * 3.0 + 37.0), d["at"])
	f.erase("kind")
	f.erase("door")
	hs.settle(g)


# дверь открывается клавишей, стража на улице видит нормально, снаружи ничего не стоит на месте
static func _street() -> void:
	for d in hs.doors:
		if d["site"].is_empty() and d["cell"] == "home":
			City._put(d["at"])
			var tg: Dictionary = g._interact_target(true)
			if tg.get("type", "") != "house_access":
				continue
			g._interact()
			_ok("key_in", hs.on and g._is_day() and g.lvl.key == "house", tg)
			_tick(30)
			var out := _thing("name", "sill")
			g.hero.pos = out["pos"] + Vector2(0, -34)
			_ok("key_out", g._interact_target(true).get("obj") == out, g._interact_target(true).get("label", "-"))
			g._interact()
			_ok("back", not hs.on and g.town != null and g.hero.pos == d["at"])
			_tick(30)
			_ok("alive", g.enemies.size() > 0 and g.props.size() > 5, g.enemies.size())
			return
	_ok("street_door", false)


# поставить вора рядом с хозяином там, где его видно: не в стену и не за шкаф
static func _near(e) -> bool:
	for d: Vector2 in [Vector2(0, 80), Vector2(80, 0), Vector2(-80, 0), Vector2(0, -80), Vector2(60, 60), Vector2(-60, 60)]:
		g.hero.pos = e.pos + d
		e.face = d.angle()
		if not g._blocked(g.hero.pos, 13.0) and g._vision(e) > 0.3:
			return true
	return false


static func _day() -> void:
	_open(400.0)
	_go("poor")
	_ok("day_awake", not hs.folk.is_empty() and hs.folk.all(func(e): return e.job["step"] in ["stand", "walk"]))
	var walked := false
	var was: Vector2 = hs.folk[0].pos
	g.hero.pos = Vector2(-500, -500)
	for k in 1200:
		_tick()
		walked = walked or hs.folk[0].pos.distance_to(was) > 60.0
	_ok("day_walk", walked)
	# чужака днём замечают не сразу, но замечают
	var e = hs.folk[0]
	e.job["step"] = "stand"
	e.job["t"] = 0.6          # вот-вот пойдёт дальше по дому, но чужака не бросит
	_ok("day_spot", _near(e))
	_tick(5)
	_ok("day_not_at_once", not hs.raised)
	for k in 240:
		e.face = (g.hero.pos - e.pos).angle()
		_tick()
	_ok("day_shout", hs.raised and g.heat > 0, [e.notice, e.job["step"], g.hero.pos - e.pos, g._vision(e)])
	hs.leave(g)


static func _night() -> void:
	_open(900.0)
	_go("poor")
	var e = hs.folk[0]
	_ok("night_asleep", hs.folk.all(func(x): return x.job["step"] == "sleep"))
	# крадучись рядом с постелью не будят
	g.hero.pos = e.pos + Vector2(130, 0)
	g._noise(g.hero.pos, 0.9, true)
	_tick(20)
	_ok("quiet", e.job["step"] == "sleep")
	# тайком взял монеты: никто не проснулся, но дом это помнит
	g._noise(e.pos + Vector2(60, 0), 3.4, true)
	_ok("wakes", e.job["step"] == "wake", e.job["step"])
	g.hero.pos = Vector2(-500, -500)
	var calm := false
	for k in 1500:
		_tick()
		calm = calm or e.job["step"] == "sleep"
	_ok("sleeps_again", calm and not hs.raised, e.job["step"])
	hs.leave(g)
	# половица скрипит под ногой
	for k in 12:
		_go("upper", k)
		if hs.creaks.is_empty():
			hs.leave(g, Vector2.INF, true)
			continue
		g.sfx_log.erase("creak")
		g.hero.pos = hs.creaks[0][0] + Vector2(-34, 0)
		g.inp["move"] = Vector2.RIGHT
		g.inp["sneak"] = false
		_tick(12)
		City._still()
		_ok("creak", int(g.sfx_log.get("creak", 0)) > 0)
		break
	hs.leave(g, Vector2.INF, true)


static func _search() -> void:
	_open(900.0)
	# стража входит, заглядывает в укрытие и находит
	_go("poor")
	var nook: Dictionary = hs.hides[0]
	g.hero.pos = hs._beside(g, nook)
	hs._shout(g, hs.folk[0])
	_ok("raised", hs.raised and hs.cop_t > 0.0)
	g._enter_hide(nook)
	_tick(40)
	_ok("hidden", g._hero_hidden(), g.hero.hide)
	for k in 330:
		_tick()
	_ok("cops_in", hs.cops.size() >= 1, hs.cops.size())
	for c in hs.cops:
		c.job["todo"] = [nook]
	var found := false
	for k in 1500:
		_tick()
		found = found or g.hero.hide == null
		if found:
			break
	_ok("found", found and hs.cops.any(func(c): return c.state == "chase"), hs.cops.map(func(c): return [c.state, c.pos, c.noise_pos, c.look_t, c.job["idle"], found, g.hero.pos, nook["pos"], c.stun, g.hero.hide]))
	hs.leave(g, Vector2.INF, true)
	# заглянула не туда и ушла
	_open(900.0)
	_go("upper", 1)
	nook = hs.hides[0]
	g.hero.pos = hs._beside(g, nook)
	g._enter_hide(nook)
	_tick(40)
	hs.raised = true
	hs._bring_cops(g)
	for c in hs.cops:
		c.job["todo"] = hs.hides.filter(func(p): return p != nook).slice(0, 2)
	for e in hs.folk:
		e.gone = true
	var gone := false
	for k in 3000:
		g.hero.hide["left"] = 40.0
		_tick()
		if hs.cops.is_empty():
			gone = true
			break
	_ok("cops_leave", gone and g._hero_hidden(), hs.cops.map(func(c): return [c.state, c.pos, c.job["todo"].size()]))
	hs.leave(g, Vector2.INF, true)
	# из-под каждого укрытия вылезают на то же место, и стража до него дойдёт
	for kind in ["poor", "upper", "rich", "tea", "bath"]:
		_go(kind, 2)
		for p in hs.hides:
			var at: Vector2 = hs._beside(g, p)
			g.hero.pos = at
			_ok("nook_free_" + kind, at != Vector2.INF and not g._blocked(at, 12.0), p["name"])
		hs.leave(g, Vector2.INF, true)


static func _shame() -> void:
	_open(900.0)
	var d := _go("poor", 1)
	var p: Dictionary = {}
	for q in hs.loots:
		if q["kind"] == "loot":
			p = q
	_ok("poor_loot", not p.is_empty() and int(p["value"]) <= 8, p.get("value"))
	var was: int = g.hero.coins
	g._take_prop(p)
	_tick(2)
	_ok("poor_minus", hs.liked() == -1 and hs.robbed.has(d["id"]) and g.hero.coins > was, hs.trust)
	hs.leave(g)
	hs.enter(g, d)
	_ok("empty_now", hs.loots.all(func(q): return q["kind"] != "loot" or q["taken"]), hs.loots.size())
	hs.leave(g)
	# с погоней на хвосте дверь бедняка не откроют
	var guard = g._enemy("guard", d["at"].x / TS, d["at"].y / TS + 2.0, [])
	guard.state = "chase"
	hs.enter(g, d)
	_ok("shut", not hs.on)
	# хозяин выдаёт, где спрятался вор
	guard.state = "patrol"
	hs.enter(g, d)
	var nook: Dictionary = hs.hides[0]
	g.hero.pos = hs._beside(g, nook)
	g._enter_hide(nook)
	_tick(40)
	_ok("betray", hs._to_check(g, 0) == [nook])
	hs.leave(g, Vector2.INF, true)
	# у богача обида махалли не копится
	hs.restore({})
	_go("rich")
	p = _thing("name", "casket")
	_ok("casket", int(p.get("value", 0)) >= 75 and int(p.get("pins", 0)) == 4)
	g._open_chest(p)
	_tick(2)
	_ok("rich_free", hs.liked() == 0 and hs.stole)
	hs.leave(g, Vector2.INF, true)
	# через четыре дня дом снова полон
	g.day_n += 4
	_go("rich")
	_ok("full_again", not _thing("name", "casket")["taken"])
	hs.leave(g, Vector2.INF, true)


static func _love() -> void:
	_open(400.0)
	var d := _go("poor")
	_away()
	var bowl := _thing("name", "bowl")
	_ok("gift", _use(bowl) and g.hero.coins == 45 and hs.liked() == 1, [g.hero.coins, hs.trust, g._interact_target(true).get("label")])
	hs.leave(g)
	hs.enter(g, d)
	_ok("gift_once", _thing("name", "bowl")["kind"] == "deco")
	hs.leave(g)
	# погоня: соседи прячут, стража уходит
	var guard = g._enemy("guard", d["at"].x / TS, d["at"].y / TS + 2.0, [])
	guard.state = "chase"
	hs.enter(g, d)
	_ok("cover_on", hs.cover_t > 0.0 and hs.cop_t < 0.0)
	_tick(400)
	_ok("covered", guard.state == "patrol" and hs.cops.is_empty() and not hs.raised, guard.state)
	hs.leave(g)
	guard.gone = true
	# без дружбы стража входит следом
	hs.restore({})
	guard = g._enemy("guard", d["at"].x / TS, d["at"].y / TS + 2.0, [])
	guard.state = "chase"
	hs.enter(g, d)
	_tick(200)
	_ok("follow_in", hs.cops.size() > 0, hs.cop_t)
	hs.leave(g, Vector2.INF, true)


static func _tea() -> void:
	_open(400.0)
	for k in 12:
		var d := _go("tea", k)
		if d.is_empty():
			break
		_ok("tea_guests", hs.folk.size() >= 5, hs.folk.size())
		_tick(200)
		_ok("tea_public", not hs.raised and not hs.private(g))
		var p := _thing("name", "ear")
		if not _use(p):
			_ok("ear", false, g._interact_target(true).get("label", "-"))
		_ok("rumour", not g.msgs.is_empty() and String(g.msgs[-1]["text"]).length() > 20, g.msgs)
		hs.leave(g, Vector2.INF, true)
	_ok("tips", hs.tips.size() > 0, hs.tips)
	# дом из слуха и правда с тайником
	var id: String = hs.tips.keys()[0]
	for d in hs.doors:
		if d["id"] == id:
			hs.enter(g, d)
			_away()
			var was: int = g.hero.coins
			for p in g.props.filter(func(q): return q.has("spot")):
				if p["kind"] == "use":
					hs._feel(g, p)
			_ok("tip_true", g.hero.coins > was + 30 and hs.opened.has(id) and not hs.tips.has(id), g.hero.coins - was)
			hs.leave(g, Vector2.INF, true)
			break


static func _bath() -> void:
	_open(400.0)
	g.hero.weapon = {"id": "sabre", "dur": 9}
	_go("bath")
	_tick(5)
	g.inp["attack"] = true
	_tick(5)
	City._still()
	_ok("bath_unarmed", g.hero.weapon == null and g.hero.atk_t <= 0.0)
	hs._bring_cops(g)
	_ok("bath_cops", hs.cops.all(func(e): return not e.armed))
	hs.leave(g, Vector2.INF, true)
	_ok("bath_back", g.hero.weapon != null and g.hero.weapon["id"] == "sabre")
	g.hero.weapon = null


static func _roof() -> void:
	_open(900.0)
	_go("upper")
	_away()
	var p := _thing("name", "ladder")
	_ok("climb", _use(p) and g.hero.pos.distance_to(_thing("name", "ladder_top")["pos"]) < 60.0)
	p = _thing("name", "out")
	hs._roof(g, p)
	_ok("roof_ride", not hs.on and g.hero.ride != null)
	for k in 600:
		if g.hero.ride == null:
			break
		_tick()
	_ok("roof_down", g.hero.ride == null and not g._blocked(g.hero.pos, 10.0), g.hero.pos / TS)


# дома с заказом: в большом городе тоже настоящие
static func _order() -> void:
	_open(400.0)
	for d in hs.doors:
		if d["site"] == ["bazaar", 0]:
			City._put(d["at"])
			g.streets.swap(g)
			g.streets.job = 0
			hs.enter(g, d)
			var p := {}
			for q in hs.loots:
				if q.get("order", false):
					p = q
			_ok("order_there", not p.is_empty())
			if p.is_empty():
				hs.leave(g, Vector2.INF, true)
				return
			g._open_chest(p)
			_tick(2)
			_ok("order_got", g.streets.cargo)
			hs.leave(g, Vector2.INF, true)
			_ok("order_kept", g.streets.cargo and g.streets.area == "bazaar" and g.streets.doors.size() == 3, g.streets.area)
			g.streets.job = -1
			return
	_ok("order_site", false)


# поймали в доме: город на месте, дальше обычный арест
static func _jail() -> void:
	_open(900.0)
	_go("rich")
	g.god = false
	g.hero.inv_t = 0.0
	g.hero.hp = 1
	g._hurt_hero(1, g.hero.pos + Vector2(20, 0))
	_ok("jail", not hs.on and g.town != null and g.mode == "dead", g.mode)
	# закат, пока вор в доме: на улице всё живо
	_open(g.DAY_END - 2.0)
	_go("tea")
	_tick(1200)
	hs.leave(g, Vector2.INF, true)
	_tick(60)
	_ok("dusk", g.town != null and not hs.on)
	# выход в меню из дома: вор снова на улице, потом новый выход
	_go("bath")
	g._return_to_title_from_pause()
	_ok("to_title", not hs.on and g.town != null and g.mode == "title", g.mode)
	g.mode = "play"
	_go("poor")
	g.city_on = true
	g._new_run()
	_ok("restart", not hs.on and g.town != null and hs.doors.size() > 300)


static func _saves() -> void:
	hs.trust = {"home": 2, "slums": -3}
	hs.robbed = {"1_2": 7}
	hs.tips = {"3_4": 1}
	var line := JSON.stringify(hs.data())
	hs.restore({})
	hs.restore(JSON.parse_string(line))
	_ok("save", hs.trust == {"home": 2, "slums": -3} and hs.robbed == {"1_2": 7} and hs.tips.has("3_4"), hs.trust)
	hs.restore(null)
	_ok("save_old", hs.trust.is_empty())
