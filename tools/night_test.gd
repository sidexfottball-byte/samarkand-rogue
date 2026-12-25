extends RefCounted
# Проверка ночи дэва: --scn --only=night_test
const City := preload("res://tools/city_test.gd")
const Fool := preload("res://fool.gd")
const Night := preload("res://night.gd")
const TS := 48.0
static var g
static var N


static func _ok(name: String, ok: bool, more = "") -> void:
	City._say(name, ok, more)


static func _open(id: String, t := 803.4) -> void:
	g.Wash.restore(g, null)      # чистота тут ни при чём
	N.on = false
	g.clock = t
	City._fresh(id)
	g.god = true
	g.hero.coins = 500


# дэв вылез здесь и сейчас, вор стоит в стороне. n — сколько подождать, пока он дойдёт до лавки
static func _raid(id: String, go := true) -> void:
	_open(id)
	N.force = id
	City._tick()
	City._put(Night._free(g, N.spot + Vector2(120, 210)))
	N.dev.job["cool"] = 9999.0
	if go:
		_until(func(): return N.dev.job["step"] == "stall", 900)


static func _until(what: Callable, n: int) -> bool:
	for i in n:
		if what.call():
			return true
		City._tick()
	return what.call()


static func run(game) -> String:
	g = game
	N = g.night
	City.g = game
	City.bad = []
	var day0: int = g.day_n
	var runs0: int = g.runs
	N.restore({})
	# --place=часть: чтобы проверки шли одновременно
	var part := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--place="):
			part = a.substr(8)
	for q in {"places": _places, "clock": _clock, "tricks": _tricks, "friend": _friend, "lost": _lost, "fuzz": _fuzz, "home": _home, "truce": _truce}.keys():
		if part == "" or part == q:
			{"places": _places, "clock": _clock, "tricks": _tricks, "friend": _friend, "lost": _lost, "fuzz": _fuzz, "home": _home, "truce": _truce}[q].call()
	N.restore({})
	g.runs = runs0
	g.god = false
	g.day_n = day0
	g.city_on = false
	g._new_run()
	return "night %s ok=%s bad=%s" % [part, City.bad.is_empty(), str(City.bad)]


# в каждом месте есть лавка с живым торговцем, дыра, кувшин, и ко всему можно подойти
static func _places() -> void:
	_open("home")
	var town = g.town
	for id in Night.ORDER:
		var c: Dictionary = town.cell_of(id)
		var start: Vector2 = c["start"] * TS
		var d: Dictionary = Night.PLAN[id]
		var mine: Array = c["props"].filter(func(p): return p["kind"] == "trade" and p["pos"].distance_to((d["stall"] + c["org"]) * TS) < 40.0)
		_ok("stall_" + id, mine.size() == 1 and mine[0]["m"] != null, mine.size())
		var jug: Array = c["props"].filter(func(p): return p["name"] == "wine")
		_ok("wine_" + id, jug.size() == 1 and _way(town, start, jug[0]["pos"]), jug.size())
	# дыра не запирает место: после неё от входа по-прежнему можно дойти до лавки и на улицу
	for id in Night.ORDER:
		_raid(id, false)
		var c: Dictionary = g.town.cell_of(id)
		_ok("on_" + id, N.on and N.place == id, [N.on, N.place])
		var out: Vector2 = g.town.cell_of("home" if id != "home" else "bazaar")["start"] * TS
		_ok("open_" + id, _way(g.town, c["start"] * TS, N.spot + Vector2(-24, 62)) and _way(g.town, out, N.spot + Vector2(-24, 62)))
		_ok("goes_" + id, _until(func(): return N.dev.job["step"] == "stall", 900), [N.dev.job["step"], N.dev.pos / TS - c["org"]])
		# пока ломает лавку, его можно ударить: и сбоку, и снизу
		var hp0: int = N.dev.hp
		var hits := 0
		for side: Vector2 in [Vector2(-46, 6), Vector2(-20, 44), Vector2(40, 40), Vector2(-34, 34)]:
			Fool._to(N.dev, "stall")
			if g._blocked(N.dev.pos + side, 13.0) or g._prop_pen(N.dev.pos + side, 13.0) > 0.0: continue
			City._put(N.dev.pos + side)
			g.hero.atk_cd = 0.0
			g.hero.atk_t = 0.0
			g.inp["aim"] = N.dev.pos + Vector2(0, -20)
			g.inp["attack"] = true
			var was: int = N.dev.hp
			for q in 40:
				City._tick()
				g.inp["attack"] = false
				if N.dev.hp < was: break
			hits += int(N.dev.hp < was)
			Fool._to(N.dev, "stall")
		_ok("hit_" + id, hits >= (1 if id == "mahalla" else 2), [hits, hp0, N.dev.hp])
		N.dev.hp = 16
		N.dev.job["cool"] = 9999.0
		City._put(Night._free(g, N.spot + Vector2(120, 210)))
		# стук за дырой: бежит, падает, лавка цела
		N.dev.job["deaf"] = 0.0
		var from: Vector2 = N.dev.pos
		var h: Vector2 = N.hole["pos"]
		Fool._to(N.dev, "puff")
		g._noise(h + (h - from).normalized() * 70.0, 9.0)
		var down := _until(func(): return N.won or N.dev == null, 260)
		_ok("hole_" + id, down and N.friends.size() > 0 and not N.broken(N.stall["def"]["name"] if N.stall.has("def") else "", g.day_n), [N.dev.job["step"] if N.dev != null else "нет", N.friends.size()])
		N.friends = {}


static func _way(town, a: Vector2, b: Vector2) -> bool:
	var way: Array = town.path(a, b)
	return not way.is_empty() and town.center_of(way[-1]).distance_to(b) < 80.0


static func _clock() -> void:
	# самый первый выход спокойный
	N.restore({})
	g.runs = 0
	_open("home")
	City._tick(1200)
	_ok("first_calm", not N.on and N.raids == 0)
	# потом каждый вечер, каждый раз в новом месте
	g.runs = 1
	var were := {}
	for d in 8:
		g.day_n = 10 + d
		_open("home")
		var guards: int = _guards()
		var keys: int = _keys()
		_ok("comes_%d" % d, _until(func(): return N.on, 1200), [N.wait, g.clock])
		were[N.place] = true
		if d == 0:
			_ok("first_bazaar", N.place == "bazaar", N.place)
			_ok("fewer", N.away.size() > 15 and _guards() < guards * 0.75, [guards, _guards(), N.away.size()])
			_ok("story_guards", _keys() == keys and keys > 0, [keys, _keys()])
			# один раз за вечер, а потом стража возвращается
			N.left = 0.0
			City._tick(3)
			_ok("far_loss", N.wrecks.size() == 1 and N.won, N.wrecks)
			_ok("over", _until(func(): return not N.on, 200))
			N.rest = 0.0
			City._tick(3)
			_ok("back", N.away.size() < 6 and _guards() >= guards - 6, [N.away.size(), _guards(), guards])
			City._tick(1200)
			_ok("once", not N.on)
		if d < 7:
			N.on = false
		N.wrecks = {}
	_ok("all_places", were.size() == 7, were.keys())
	# днём его нет, рассвет прогоняет
	N.on = false
	g.day_n = 30
	_open("home", 300.0)
	City._tick(1200)
	_ok("no_day", not N.on)


static func _guards() -> int:
	return g.town.people_all.filter(func(e): return not e.dead and e.type in ["guard", "archer", "watch"] and not e.gang and not e.job.has("brain")).size()


static func _keys() -> int:
	return g.town.people_all.filter(func(e): return e.boss != "" or e.job.has("keys")).size()


static func _tricks() -> void:
	# вино
	N.restore({})
	g.day_n = 40
	_raid("bazaar")
	_ok("bar", N.seen and N.left > 60.0, N.left)
	N.wine = 1
	City._put(Night._free(g, N.dev.pos + Vector2(170, 60)))
	_ok("can_put", g._interact_target().get("label", "") == "Поставить кувшин вина", g._interact_target().get("label", "-"))
	Fool.put(g)
	_ok("wine", _until(func(): return N.won, 900) and N.dev.job["step"] == "sleep", N.dev.job["step"])
	_ok("friend", N.friends.has("Зухра-опа"), N.friends)
	# камень издалека: два раза подерётся со стражей и уйдёт
	g.day_n = 41
	_raid("mahalla")
	g.enemies = g.enemies.filter(func(e): return e.job.has("brain") or g._is_civ(e))
	for turn in 2:
		if N.dev == null:
			_ok("brawl_%d" % turn, false, [N.won, N.wrecks, N.friends])
			return
		var h: Vector2 = Night._free(g, N.dev.pos + Vector2(60, 230))
		City._put(h)
		N.left = 90.0
		_until(func(): return N.dev.job["step"] in Fool.CALM and N.men.any(func(e): return e.stun <= 0.0 and e.pos.distance_to(N.dev.pos) < 300.0), 1500)
		g.projs.append({"pos": N.dev.pos + Vector2(-6, -22), "vel": Vector2(100, 0), "dmg": 1, "own": "hero", "kind": "stone", "life": 1.0})
		for e in N.men:
			if e.pos.distance_to(N.dev.pos) < 60.0:
				e.pos.y += 60.0        # камень не должен попасть в стражника по дороге
		City._tick(3)
		_ok("blames_%d" % turn, N.dev.job["step"] in ["hunt", "club"], [N.dev.job["step"], g.projs.size(), N.men.map(func(e): return [e.stun, e.pos - N.dev.pos, e in g.enemies])])
		_until(func(): return N.dev == null or N.dev.job["fights"] > turn, 1200)
	_ok("guards_down", N.men.any(func(e): return e.stun > 0.0))
	_ok("tired", N.won and N.friends.has("Шашлычник Гулям"), [N.dev.job["fights"], N.friends.keys()])
	_ok("leaves", _until(func(): return not N.on, 650), [N.dev.job["step"], N.dev.pos / TS - g.town.cell_off("mahalla")] if N.dev != null else "")
	# лоб о стену: три шишки
	g.day_n = 42
	_raid("craft")
	for k in 3:
		N.dev.job["dir"] = Vector2.UP
		N.dev.pos = N.spot + Vector2(-190, 30)
		Fool._to(N.dev, "dash")
		_until(func(): return N.dev.job["step"] == "dizzy", 200)
	_ok("bumps", N.won and N.dev.job["bumps"] == 3, N.dev.job["bumps"])
	# в лоб не берёт, а со звёздами берёт
	g.day_n = 43
	_raid("registan")
	var hp: int = N.dev.hp
	g._hurt_enemy(N.dev, 3, Vector2.RIGHT, 0.0)
	_ok("open_back", N.dev.hp == hp - 3 and N.dev.job["cool"] <= 0.5, N.dev.hp)
	hp = N.dev.hp
	Fool._to(N.dev, "walk")
	g._hurt_enemy(N.dev, 3, Vector2.RIGHT, 0.0)
	_ok("rock", N.dev.hp == hp)
	Fool._to(N.dev, "dizzy")
	g._hurt_enemy(N.dev, 3, Vector2.RIGHT, 0.0)
	_ok("soft", N.dev.hp == hp - 4, N.dev.hp)
	g._hurt_enemy(N.dev, 30, Vector2.RIGHT, 0.0)
	_ok("beaten", N.won and not N.dev.dead)
	# на лёгкой сложности последнее сердце не отнимает
	g.day_n = 44
	_raid("rich")
	g.god = false
	g.hero.hp = 1
	g.hero.inv_t = 0.0
	g.hero.roll_t = 0.0
	N.dev.job["hit"] = false
	load("res://deep_foes.gd")._bite(g, N.dev, N.dev.pos)
	_ok("mercy", g.hero.hp == 1 and not g.hero.dead)
	# стража занята дэвом: вор рядом, а его не ловят
	City._put(Night._free(g, N.dev.pos + Vector2(250, 60)))
	g.enemies = g.enemies.filter(func(e): return e.job.has("brain") or g._is_civ(e))
	City._tick(200)
	_ok("busy", N.men.all(func(e): return e.state != "chase"))
	# обокрал под шум — друга не будет
	g.day_n = 45
	N.friends = {}
	_raid("craft")
	N.stall["goods"].pop_back()
	City._tick(2)
	N.win(g, "")
	_ok("thief_no_friend", N.friends.is_empty())


static func _friend() -> void:
	N.restore({})
	g.day_n = 50
	_open("craft", 400.0)
	N.friends = {"Гончар Мумин": 49}
	# день, когда у него есть редкость
	var day := 50
	while Night.rare("Гончар Мумин", day) == "":
		day += 1
	_ok("rare_seldom", range(50, 110).filter(func(d): return Night.rare("Гончар Мумин", d) != "").size() in range(10, 32))
	g.day_n = day
	_open("craft", 400.0)
	var p: Dictionary = g.town.cell_of("craft")["props"].filter(func(q): return q["kind"] == "trade" and q.get("label", "") == "Гончар Мумин")[0]
	var m = p["m"]
	_ok("rare_there", p["goods"].size() == 4 and p["goods"][3] in Night.RARE, p["goods"])
	var full: int = g._ask_price(p["goods"][0])
	_ok("discount", g._good_price(p, 0) == maxi(roundi(full * 0.8), g._resale(p["goods"][0]) + 1), [full, g._good_price(p, 0)])
	_ok("fence", g._recognize({"id": "atlas", "from": "Ткач Шерзод", "guard": true}, m) == "" and g._recognize({"id": "lagan", "from": m.nm}, m) == "own")
	for id in Night.RARE:
		var was := [g.smithy.bag, g.smithy.plan, g.scripts.size(), g.hero.max_hp]
		_ok("give_" + id, g._apply_good(id, false, m) and was != [g.smithy.bag, g.smithy.plan, g.scripts.size(), g.hero.max_hp])
	g.scripts = []
	g.smithy.plan = false
	# прячет от погони
	City._put(p["pos"] + Vector2(-20, 46))
	City._tick(2)
	_ok("trade_calm", g._interact_target().get("type", "") == "trade", g._interact_target())
	var guard = g._enemy("guard", 0, 0, [])
	guard.pos = Night._free(g, g.hero.pos + Vector2(230, 20))
	guard.state = "chase"
	guard.last_seen = g.hero.pos
	_ok("hide_offer", g._interact_target().get("label", "") == "Спрятаться у друга", g._interact_target().get("label", "-"))
	g._interact()
	_ok("hides", _until(func(): return g._in_cover(), 60))
	City._tick(250)
	_ok("sent_away", g._in_cover() and guard.state != "chase" and guard.pos.distance_to(p["pos"]) > 150.0, [guard.state, guard.pos.distance_to(p["pos"])])
	g._leave_hide(false)
	City._tick(40)
	guard.dead = true
	g._merchant_alarm(m, "Вор!")
	_ok("wronged", N.friends.is_empty())


static func _lost() -> void:
	N.restore({})
	g.day_n = 60
	_raid("mahalla")
	_ok("near_loss", _until(func(): return N.won, 3000) and N.wrecks.has("Шашлычник Гулям"), [N.left, N.wrecks])
	_ok("ruins", N.stall["name"] == "stall_wreck" and N.stall["kind"] == "deco")
	_ok("goes_home", _until(func(): return not N.on, 650), N.dev.job["step"] if N.dev != null else "")
	var d = JSON.parse_string(JSON.stringify(N.data()))
	N.restore({})
	N.restore(d)
	_ok("saved", N.broken("Шашлычник Гулям", 62) and not N.broken("Шашлычник Гулям", 63), N.wrecks)
	for day in [61, 62, 63]:
		g.day_n = day
		_open("mahalla", 400.0)
		var c: Dictionary = g.town.cell_of("mahalla")
		var ruins: int = c["props"].filter(func(p): return p["name"] == "stall_wreck").size()
		_ok("ruins_%d" % day, ruins == (0 if day == 63 else 1), ruins)
		_ok("seller_%d" % day, c["people"].filter(func(e): return e.nm == "Шашлычник Гулям").size() == (1 if day == 63 else 0))
	# цены рядом
	N.wrecks = {"Зухра-опа": [70, "bazaar"]}
	g.day_n = 71
	_open("bazaar", 400.0)
	var p: Dictionary = g.town.cell_of("bazaar")["props"].filter(func(q): return q["kind"] == "trade")[0]
	var full: int = g._ask_price(p["goods"][0])
	_ok("dearer", g._good_price(p, 0) == roundi(full * 1.3), [full, g._good_price(p, 0)])
	var q: Dictionary = g.town.cell_of("craft")["props"].filter(func(r): return r["kind"] == "trade")[0]
	_ok("not_there", g._good_price(q, 0) == g._ask_price(q["goods"][0]))
	# ушёл домой, пока дэв крушит: не помог
	N.restore({})
	g.day_n = 80
	_raid("rich")
	g._new_run()
	_ok("ran_home", N.broken("Халвачи Навруз", 81) and not N.on, N.wrecks)


# вор мечется вокруг дэва как попало: кидает камни, шумит, ставит вино, бьёт всех. Ничего не ломается
static func _fuzz() -> void:
	N.restore({})
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var lands := 0
	var ends := {}
	var peak := 0
	var sum := 0
	var steps := 0
	for turn in 7:
		g.day_n = 100 + turn * 4
		var id: String = Night.ORDER[turn % 7]
		_raid(id, false)
		N.dev.job["cool"] = 0.0
		var ring: int = N.men.size()
		for i in 1300:
			if i % 25 == 0:
				var to: Vector2 = (N.dev.pos if N.dev != null else N.spot) - g.hero.pos
				g.inp["move"] = Vector2.from_angle(to.angle() + rng.randf_range(-1.6, 1.6)) if to.length() > 90.0 else Vector2.from_angle(rng.randf() * TAU)
				g.inp["roll"] = rng.randf() < 0.15
				g.inp["attack"] = rng.randf() < 0.2
				g.inp["aim"] = g.hero.pos + to
				if rng.randf() < 0.12:
					g._noise(g.hero.pos + Vector2.from_angle(rng.randf() * TAU) * 330.0, 6.0)
				if rng.randf() < 0.05:
					N.wine = 1
				# E наугад, но не в люк: иначе вор просто уходит домой с добычей
				g.inp["interact"] = rng.randf() < 0.1 and not g._interact_target().get("type", "") in ["hatch", "gate"] and g._interact_target(true).get("type", "") != "hatch"
				if N.dev != null and rng.randf() < 0.1:
					g.projs.append({"pos": N.dev.pos + Vector2(-60, -22), "vel": Vector2(600, 0), "dmg": 1, "own": "hero", "kind": "stone", "life": 1.0})
			else:
				g.inp["roll"] = false
				g.inp["interact"] = false      # нажал один раз: иначе добежит до люка с зажатой E
			g.streets.place = "street"
			var t := Time.get_ticks_usec()
			City._tick()
			var us := Time.get_ticks_usec() - t
			peak = maxi(peak, us)
			sum += us
			steps += 1
			if N.dev != null and N.dev.job["step"] == "land" and N.dev.job["t"] == 0.0:
				lands += 1
				if g._blocked(N.dev.pos, 6.0):
					_ok("land_%d" % turn, false, [N.dev.pos, N.dev.job["from"], N.dev.job["to"], g.hero.pos])
			if g.mode != "play":
				break
			if not N.on:
				break
		ends[id + str(turn)] = "друг" if N.wrecks.is_empty() else "разбита"
		_ok("alive_%d" % turn, g.mode == "play" and not g._blocked(g.hero.pos, 6.0), [g.mode, g.hero.pos])
		_ok("closed_%d" % turn, N.won or N.on, N.left)
		if N.dev != null and not g.houses.on:      # вор мог забежать в дом: там своя карта, по ней дэва не меряем
			_ok("dev_floor_%d" % turn, not g._blocked(N.dev.pos, 6.0), N.dev.pos)
		City._still()
		N.wrecks = {}
	print("DBG прыжков ", lands, " ", ends, " шаг %.2f мс, пик %.1f мс" % [sum / float(steps) / 1000.0, peak / 1000.0])


# прогнанный дэв доходит до дыры с любой стороны и нигде не встаёт столбом
static func _home() -> void:
	N.restore({})
	var slow := 0
	for k in 7:
		g.day_n = 200 + k * 4
		var id: String = Night.ORDER[k]
		_raid(id, false)
		for a in 13:
			if not N.on:
				# тот же город, новый дэв из той же дыры
				for e in N.men:
					e.gone = true
				g.props.erase(N.hole)
				N.hole["gone"] = true
				N.force = id
				City._tick(2)
			var h: Vector2 = N.hole["pos"]
			# вокруг дыры по кругу, а последний раз от самой лавки
			var from: Vector2 = Night._free(g, h + Vector2.from_angle(a * TAU / 12.0) * 150.0 if a < 12 else N.spot + Vector2(-24, 62))
			N.dev.pos = from
			N.won = true
			Fool._to(N.dev, "walk")
			var stood := 0
			var worst := 0
			var n := 0
			while N.on and n < 700:
				var was: Vector2 = N.dev.pos
				City._tick()
				n += 1
				if N.dev != null and N.dev.job["step"] == "walk":
					stood = stood + 1 if N.dev.pos.distance_to(was) < 0.5 else 0
					worst = maxi(worst, stood)
			slow = maxi(slow, n)
			_ok("home_%s_%d" % [id, a], not N.on and worst < 25, [n, worst, (from - h).round()])
			N.on = false
		# и до лавки тоже: откуда бы его ни занесло
		for a in 12:
			if not N.on:
				for e in N.men:
					e.gone = true
				g.props.erase(N.hole)
				N.hole["gone"] = true
				N.force = id
				City._tick(2)
			N.won = false
			N.left = 100.0
			N.dev.job["cool"] = 9999.0
			N.dev.pos = Night._free(g, (N.hole["pos"] if a % 2 == 0 else N.spot) + Vector2.from_angle(a * TAU / 12.0) * 170.0)
			var start: Vector2 = N.dev.pos
			Fool._to(N.dev, "walk")
			_ok("to_stall_%s_%d" % [id, a], _until(func(): return N.dev.job["step"] == "stall", 500), [((start - N.spot)).round(), (N.dev.pos - N.spot).round(), N.dev.job.get("held"), N.dev.job.get("side_t"), N.dev.job.get("side"), g.lvl.path(N.dev.pos, N.spot + Vector2(-24, 62)).size()])
	_ok("quick", slow < 500, slow)


# обычный стражник рядом с вором, смотрит прямо на него
static func _watcher(at := Vector2(110, 0)):
	var e = g._enemy("guard", 0, 0, [])
	e.pos = Night._free(g, g.hero.pos + at)
	e.wps = [e.pos]
	e.face = (g.hero.pos - e.pos).angle()
	e.base_face = e.face
	return e


static func _stare(e) -> void:
	e.face = (g.hero.pos - e.pos).angle()
	e.base_face = e.face


# вор у лавки, дэв бьёт её и к вору не лезет, прочих стражников убрали. Рядом один, он смотрит на вора
static func _fight(id: String, day: int):
	g.day_n = day
	N.friends = {}
	_open(id)
	N.force = id
	City._tick()
	N.dev.job["cool"] = 9999.0
	N.dev.job["t"] = 9.0
	City._put(Night._free(g, N.spot + Vector2(120, 210)))
	g.enemies = g.enemies.filter(func(q): return q.job.has("brain") or g._is_civ(q))
	var e = _watcher()
	e.state = "chase"
	e.last_seen = g.hero.pos
	City._tick(2)
	return e


# перемирие: пока дэв здесь, стража вора не трогает, потом даёт минуту; удар или кража его рвут
static func _truce() -> void:
	N.restore({})
	for k in 7:
		var id: String = Night.ORDER[k]
		var e = _fight(id, 300 + k * 4)
		_ok("agree_" + id, N.truce(g) and e.state != "chase" and N.sign_text(g) == "Перемирие со стражей", [N.seen, N.broke, e.state, N.sign_text(g)])
		for i in 250:
			_stare(e)
			N.left = 90.0
			City._tick()
		_ok("spared_" + id, e.state != "chase" and N.truce(g) and g._vision(e) > 0.0, [e.state, N.broke, g._vision(e), g.hero.pos.distance_to(e.pos)])
		# прогнали: идёт минута, и она кончается
		N.win(g, "")
		_ok("minute_" + id, N.sign_text(g) == "Перемирие: ещё 60 с", N.sign_text(g))
		N.dev.gone = true
		for i in 2900:
			if i % 10 == 0:
				_stare(e)
			City._tick()
		_ok("kept_" + id, e.state != "chase" and N.truce(g), [e.state, N.calm, N.broke])
		_ok("ends_" + id, _until(func(): return not N.truce(g), 150) and N.sign_text(g) == "", N.calm)
		_ok("again_" + id, _until(func(): _stare(e); g.Witness.deed_t = 1.0; return e.state == "chase", 400), [e.state, e.alert, g._vision(e), g.hero.pos.distance_to(e.pos)])
	# в соседнем месте за удар на глазах стража ловит, как всегда
	var e = _fight("bazaar", 340)
	var far: Vector2 = g.town.cell_of("mahalla")["start"] * TS
	City._put(Night._free(g, far))
	g.enemies = g.enemies.filter(func(q): return g._is_civ(q))
	e = _watcher()
	_ok("only_here", not N.truce(g) and N.sign_text(g) == "" and _until(func(): _stare(e); g.Witness.deed_t = 1.0; return e.state == "chase", 400), [N.truce(g), e.state])
	# кража на глазах
	e = _fight("craft", 344)
	g.hero.steal = {"kind": "prop", "obj": N.stall, "t": 99.0, "total": 99.0}
	_ok("caught", _until(func(): _stare(e); return N.broke, 300) and not N.truce(g), [e.state, e.alert])
	g.hero.steal = null
	# после драки кражу видят и те, кто дрался
	e = _fight("craft", 348)
	e.gone = true
	g.enemies.erase(e)
	N.win(g, "")
	N.dev.gone = true
	City._tick(2)
	var m = N.men[0]
	m.pos = Night._free(g, g.hero.pos + Vector2(100, 0))
	City._tick(20)
	_ok("walks_by", m.state != "chase" and N.truce(g), m.state)
	g.hero.steal = {"kind": "prop", "obj": N.stall, "t": 99.0, "total": 99.0}
	_ok("caught_after", _until(func(): m.pos = Night._free(g, g.hero.pos + Vector2(100, 0)); _stare(m); return N.broke, 300) and m.state == "chase", [m.state, m.alert])
	g.hero.steal = null
	# ударил, пнул, убил — перемирию конец
	for how in ["hit", "kick", "kill"]:
		e = _fight("registan", 352)
		g.hero.face = (e.pos - g.hero.pos).angle()
		match how:
			"hit":
				g._hurt_enemy(e, 1, Vector2.RIGHT, 0.0)
			"kick":
				e.pos = Night._free(g, g.hero.pos + Vector2(50, 0))
				g._kick(e.pos)
			"kill":
				g._kill_enemy(e, true)
		City._tick(2)
		_ok("broke_" + how, N.broke and not N.truce(g), [e.state, e.dead])
	# замах по дэву стражника рядом не задевает, и прохожие на это не кричат
	e = _fight("rich", 360)
	N.men[0].pos = N.dev.pos + Vector2(20, 10)
	City._put(N.dev.pos + Vector2(0, 55))
	var hp: int = N.men[0].hp
	for i in 6:
		g.inp["aim"] = N.dev.pos
		g.inp["attack"] = true
		City._tick()
		_ok("no_crime", not g._crime_now())
		g.inp["attack"] = false
		City._tick(25)
	_ok("spares", not N.men[0].dead and N.men[0].hp == hp and N.truce(g), [N.men[0].hp, N.broke])
	# лавку не спас: четверть минуты
	e = _fight("caravan", 364)
	N.lose(g)
	_ok("grace", N.sign_text(g) == "Перемирие: ещё 15 с", N.sign_text(g))
	# на другой вечер всё сначала
	e = _fight("caravan", 368)
	_ok("fresh", N.truce(g) and not N.broke)
