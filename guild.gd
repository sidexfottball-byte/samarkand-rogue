extends RefCounted
# Гильдия воров. Изредка к вору подходит чужой: «плати долю». Заплатил — уважение, послал — ссора: он бежит звать своих.
# Успел оглушить — тихо. Не успел — с крыш сыплются одиннадцать воров, бьют до последнего сердца, последний удар хватает, и вора ведут в логово.
# Логово — свой дом в Трущобах: круг из плетня, толпа и бой за кубок. Урона нет: удар выбивает кубок из рук. Кто дольше держал, тот и победил.
# Победил — кубок и уважение. Проиграл — всё, что было с собой, у них, а сам уходишь по крышам, пока четверо догоняют.
const TS := 48.0
const Pix := preload("res://pix.gd")
const B := preload("res://blocks.gd")
const Talk := preload("res://talk.gd")
const Places := preload("res://places.gd")
const Strangers := preload("res://strangers.gd")
const Leaps := preload("res://leaps.gd")
const CROWD := 11
const RUN_T := 9.0                  # столько он бежит, пока не свистнет
const ROUND := 60.0
const FRIEND := 3                   # с таким уважением пускают в дом
const STAKE := 40
const RING := Rect2i(6, 5, 18, 10)  # круг на карте логова
const RIVALS := [["Хамид Тень", "hero@night_wrap", 190.0], ["Лола Кошка", "hero@guest_doppi", 193.0], ["Рустам Кривой", "hero@rags_patch", 187.0], ["Сабир Гвоздь", "hero@noble", 188.0]]
const LOOKS := ["hero@rags_patch", "bandit", "hero@guest_chapan_doppi", "hero@night", "citizen2", "hero@rags_wrap", "trader_w", "hero@noble_turban"]
const ROOFS := [[0, 4, 8, 6], [10, 3, 7, 6], [19, 5, 6, 6], [27, 4, 8, 6], [37, 2, 6, 6], [45, 4, 7, 6], [54, 5, 8, 6]]

static var on := false              # в проверках сама не приходит
static var off := false
static var respect := 0
static var last := 0                # день последней встречи
static var rolled := -1
static var when := 0.0
static var wins := 0
static var losses := 0
static var hunt := {}               # пришёл чужой вор: {e, step, t, fee}
static var mob := {}                # толпа: {foes, t, far}
static var show := {}               # бой за кубок
static var flee := {}               # побег по крышам
static var fans: Array = []
static var forced := false


static func restore(d) -> void:
	respect = 0
	last = 0
	rolled = -1
	wins = 0
	losses = 0
	clear()
	if d is Dictionary:
		respect = clampi(int(d.get("respect", 0)), -5, 20)
		last = int(d.get("last", 0))
		wins = int(d.get("wins", 0))
		losses = int(d.get("losses", 0))


static func data() -> Dictionary:
	return {"respect": respect, "last": last, "wins": wins, "losses": losses}


static func clear() -> void:
	hunt = {}
	mob = {}
	show = {}
	flee = {}
	fans = []
	forced = false


# ---------- дом в Трущобах ----------

static func mark(doors: Array) -> void:
	var list: Array = doors.filter(func(d): return d["cell"] == "slums" and d["site"].is_empty() and d["kind"] in ["poor", "upper"])
	if list.is_empty():
		return
	list.sort_custom(func(a, b): return hash(a["id"] + "guild") < hash(b["id"] + "guild"))
	list[0]["was"] = list[0]["kind"]
	list[0]["kind"] = "guild"


static func home(g) -> Dictionary:
	for d in g.houses.doors:
		if d["kind"] == "guild":
			return d
	return {}


# true — внутрь не пускают
static func door(g, d: Dictionary) -> bool:
	if d["kind"] != "guild" or forced:
		return false
	if respect >= FRIEND and mob.is_empty() and hunt.is_empty():
		return false
	g._sfx("knock", d["at"], 0.0)
	g._say("Окошко приоткрылось: «Не знаем такого». Гильдия пускает только своих.", 4.0)
	return true


static func draw_door(c: CanvasItem, foot: Vector2) -> void:
	B.spr(c, "guild_mark", foot + Vector2(0, -78))


# ---------- чужой вор на улице ----------

static func street(g, dt: float) -> void:
	if not mob.is_empty():
		_mob(g, dt)
		return
	if not hunt.is_empty():
		_hunt(g, dt)
		return
	if g.net.den.on(g) or not (g.live and not off or on) or g.day_n < 4 or g.day_n - last < 4:
		return
	if rolled != g.day_n:
		rolled = g.day_n
		# очень редко; после общака из Трущоб гильдия злее
		when = g.clock + randf_range(20.0, 400.0) if randf() < (0.4 if g.town.gone.has("slums") else 0.16) else -1.0
	if when > 0.0 and g.clock > when and not g.wanted and g.hero.ride == null and Talk.on == null and not g.enemies.any(func(e): return e.state == "chase" and not e.dead):
		when = -1.0
		come(g)


static func come(g) -> bool:
	for k in 24:
		var at: Vector2 = g.hero.pos + Vector2.from_angle(randf() * TAU) * randf_range(300.0, 460.0)
		if g._blocked(at, 16.0) or g.town.path(g.hero.pos, at).is_empty():
			continue
		var e = _thief(g, at, RIVALS[g.day_n % RIVALS.size()])
		e.job["brain"] = func(_g, _e, _dt): pass
		hunt = {"e": e, "step": "come", "t": 0.0, "fee": clampi(int(g.hero.coins * 0.2), 12, 60)}
		last = g.day_n
		return true
	return false


static func _thief(g, at: Vector2, who: Array):
	var was: Vector2 = g.build_off
	g.build_off = Vector2.ZERO
	var e = Places.gang(g, at.x / TS, at.y / TS, [])
	if e == null:
		e = g.enemies[-1]
	g.build_off = was
	e.style = who[1]
	e.nm = who[0]
	e.armed = false
	return e


static func _hunt(g, dt: float) -> void:
	var e = hunt["e"]
	var h = g.hero
	hunt["t"] += dt
	if e.gone or g.town == null:
		hunt = {}
		return
	match hunt["step"]:
		"come":
			if e.dead or e.stun > 0.0:
				_quiet(g)
				return
			if e.pos.distance_to(h.pos) > 76.0:
				e.state = "patrol"
				g._follow(e, h.pos, 150.0, dt)
				if hunt["t"] > 30.0:
					e.gone = true
			elif Talk.on == null and h.atk_t <= 0.0 and h.ride == null and h.hide == null:
				e.moving = false
				_ask(g, e)
				hunt["step"] = "talk"
		"talk":
			e.moving = false
			e.face = (h.pos - e.pos).angle()
			if Talk.on == null:       # ушёл, не ответив, — тоже ответ
				_quarrel(g)
		"run":
			if e.dead or e.stun > 0.0:
				_quiet(g)
				return
			_run_off(g, e, h.pos, 176.0, dt)
			if hunt["t"] > RUN_T:
				_call(g, e)
		"leave":
			_run_off(g, e, h.pos, 130.0, dt)
			if e.pos.distance_to(h.pos) > 640.0 or hunt["t"] > 8.0:
				e.gone = true


# от вора прочь: туда, где дальше и есть пол
static func _run_off(g, e, from: Vector2, speed: float, dt: float) -> void:
	e.job["turn"] = float(e.job.get("turn", 0.0)) - dt
	if e.job["turn"] <= 0.0 or not e.job.has("way"):
		e.job["turn"] = 0.5
		var best := -1.0
		for k in 12:
			var v := Vector2.from_angle(k * TAU / 12.0)
			var at: Vector2 = e.pos + v * 110.0
			if g._blocked(at, 15.0) or g._blocked(e.pos + v * 50.0, 15.0):
				continue
			var s: float = at.distance_to(from) + 40.0 * v.dot(e.job.get("way", v))
			if s > best:
				best = s
				e.job["way"] = v
		if best < 0.0:
			e.job["way"] = Vector2.from_angle(randf() * TAU)
	var was: Vector2 = e.pos
	e.pos = g._slide(e.pos, e.job["way"] * speed * dt, 13.0)
	e.moving = e.pos.distance_to(was) > 0.1
	e.state = "flee" if speed > 150.0 else "patrol"
	e.face = lerp_angle(e.face, (e.job["way"] as Vector2).angle(), minf(1.0, dt * 9.0))


static func _ask(g, e) -> void:
	var fee: int = hunt["fee"]
	Talk.open(g, e, e.nm, e.style, "Красиво работаешь. Только улица наша, гильдии. Доля %d, и мы друзья." % fee, [
		{"t": "Держи долю", "sub": "%d" % fee, "act": func():
			if g.hero.coins < fee:
				return "Карман-то пуст. Ладно, запомню твоё лицо."
			g.hero.coins -= fee
			g._sfx("coins", null, 0.0)
			respect += 1
			_leave("leave")
			g._say("Гильдия тебя запомнила: уважение %d%s." % [respect, ". Дверь со знаком в Трущобах открыта" if respect >= FRIEND else ""], 5.0)
			return ""},
		{"t": "Я сам себе гильдия", "act": func():
			_quarrel(g)
			return ""},
		{"t": "Меряться будем на деле, не на словах", "act": func():
			if respect < 1:
				return "Ты кто такой, чтобы меряться? Плати."
			respect += 1
			_leave("leave")
			return ""}])


static func _leave(step: String) -> void:
	hunt["step"] = step
	hunt["t"] = 0.0


static func _quarrel(g) -> void:
	Talk.close()
	respect -= 1
	_leave("run")
	g._sfx("whistle", hunt["e"].pos, 0.0)
	g._say("Побежал за своими! Оглуши его, пока не свистнул.", 5.0)


static func _quiet(g) -> void:
	hunt["e"].job.erase("brain")
	hunt = {}
	respect += 1
	g._say("Обезвредил. Гильдия таких уважает: %d." % respect, 4.0)


# свистнул: со всех крыш
static func _call(g, e) -> void:
	e.gone = true
	hunt = {}
	var foes := []
	for k in CROWD * 3:
		if foes.size() >= CROWD:
			break
		var at: Vector2 = g.hero.pos + Vector2.from_angle(k * 2.4) * randf_range(150.0, 330.0)
		if g._blocked(at, 15.0) or not g._los(at, g.hero.pos):
			continue
		var m = _thief(g, at, RIVALS[foes.size()] if foes.size() < RIVALS.size() else ["Вор гильдии", LOOKS[foes.size() % 6]])
		m.armed = true
		m.hp = 2
		m.state = "chase"
		m.alert = 1.0
		m.last_seen = g.hero.pos
		m.jump = 0.45 + 0.05 * k
		m.job["from_roof"] = 0.5 + 0.04 * k
		foes.append(m)
		g.juice.dust(at, 5)
	mob = {"foes": foes, "t": 0.0, "far": 0.0}
	g._sfx("whistle", null, 2.0)
	g._sfx("cheer", null, -4.0)
	g.shake = 0.4
	g._say("С крыш посыпалась вся гильдия! Беги к своему люку или держись.", 6.0)


static func _mob(g, dt: float) -> void:
	mob["t"] += dt
	if mob.has("grab"):
		mob["grab"] += dt
		g.hero.faint_t = maxf(g.hero.faint_t, 0.3)
		if mob["grab"] > 2.6:
			_drag(g)
		return
	var foes: Array = mob["foes"].filter(func(e): return not e.dead and not e.gone)
	if foes.is_empty():
		mob = {}
		respect += 3
		g._sfx("good", null, 0.0)
		g._say("Ты уложил всю шайку! Уважение гильдии: %d." % respect, 6.0)
		return
	var near: bool = g.town != null and foes.any(func(e): return e.pos.distance_to(g.hero.pos) < 760.0 and e.state in ["chase", "search"])
	mob["far"] = 0.0 if near else mob["far"] + dt
	if mob["far"] > 5.0 or g.town == null:
		for e in foes:
			e.gone = true
		mob = {}
		g._say("Оторвался. Гильдия отстала, но обиду помнит.", 4.0)


# последний удар не убивает, а хватает. true — удар перехвачен
static func grab(g, dmg: int) -> bool:
	if not flee.is_empty() or not show.is_empty():
		return true                   # там своё: в круге и на крышах не убивают
	if mob.is_empty() or g.town == null or g.hero.hp - dmg > 0:
		return false
	if mob.has("grab"):
		return true
	mob["grab"] = 0.0
	g.hero.hp = 1
	g.hero.faint_t = 3.0
	g.hero.inv_t = 4.0
	for e in mob["foes"]:
		if not e.dead:
			e.state = "patrol"
			e.windup = 0.0
			e.job["brain"] = _ringed
	g._sfx("hero_down", null, 0.0)
	g._say("Схватили! «Живым его. В круг!»", 4.0)
	return true


static func _ringed(g, e, dt: float) -> void:
	if e.pos.distance_to(g.hero.pos) > 62.0:
		g._follow(e, g.hero.pos, 150.0, dt)
	else:
		e.moving = false
		e.face = (g.hero.pos - e.pos).angle()


static func _drag(g) -> void:
	for e in mob["foes"]:
		e.gone = true
	mob = {}
	g.hero.faint_t = 0.0
	g.hero.hp = maxi(g.hero.hp, 3)
	var d := home(g)
	if d.is_empty():
		return
	forced = true
	g.houses.enter(g, d)
	forced = false
	if g.houses.on:
		duel(g, true)


# ---------- логово ----------

static func org(g) -> Vector2i:
	var r: Array = g.houses.plan.rooms[0]
	return Vector2i(r[0], r[1])


static func mid(g) -> Vector2:
	return (Vector2(org(g)) + Vector2(RING.position) + Vector2(RING.size) * 0.5) * TS


static func at(g, x: float, y: float) -> Vector2:
	return (Vector2(org(g)) + Vector2(x, y)) * TS


static func enter(g) -> void:
	clear()
	fans = []
	var r := RandomNumberGenerator.new()
	r.seed = g.day_n * 77 + 5
	# толпа рядами: дальние раньше ближних
	# по всем четырём сторонам
	for k in 92:
		var side := k % 4
		var u := r.randf()
		var p: Vector2 = [Vector2(3.0 + u * 24.0, 1.6 + r.randf() * 2.4), Vector2(1.2 + r.randf() * 3.6, 4.4 + u * 11.4), Vector2(25.2 + r.randf() * 3.6, 4.4 + u * 11.4), Vector2(3.0 + u * 24.0, 16.4 + r.randf() * 2.2)][side]
		if side == 3 and absf(p.x - 15.6) < 3.0:
			continue
		fans.append({"pos": at(g, p.x, p.y), "style": LOOKS[r.randi() % LOOKS.size()], "ph": r.randf() * TAU, "face": [PI / 2.0, 0.0, PI, -PI / 2.0][side]})
	fans.sort_custom(func(a, b): return a["pos"].y < b["pos"].y)
	for p: Vector2 in [Vector2(5.4, 4.4), Vector2(15, 1.2), Vector2(24.8, 4.4), Vector2(1, 9.5), Vector2(29, 9.5), Vector2(5.4, 16.0), Vector2(24.8, 16.0)]:
		var v: Vector2 = Vector2(org(g)) + p
		g._prop("lampstand", v.x, v.y, [], true)
		g.lamps.append(Vector4(v.x * TS, v.y * TS - 60.0, 420.0, 1.0))
	_fence(g)
	# ящики в круге: вор через них сальто, гильдия тоже
	for p: Vector2 in [Vector2(10.4, 8.0), Vector2(19.6, 8.0), Vector2(10.4, 13.0), Vector2(19.6, 13.0), Vector2(15.0, 6.9)]:
		var v: Vector2 = Vector2(org(g)) + p
		g._prop("table", v.x, v.y, g._circ(22))
	var v := Vector2(org(g)) + Vector2(17.4, 17.3)
	var m = Strangers._man(g, "elder", v.x, v.y, func(_g, _e, _dt): pass, {})
	m.nm = "Устоз Каландар"
	m.face = PI / 2.0
	m.job["day"] = false
	Places._use(g, "scrolls", v.x + 0.9, v.y, [], "Поговорить: Устоз Каландар", func(gm, _p): _master(gm, m))
	if show.is_empty():
		g._say("Логово гильдии. Уважение: %d. Устоз ждёт у ворот круга." % respect, 5.0)


static func _fence(g) -> void:
	var o := org(g)
	for y in range(RING.position.y, RING.end.y + 1):
		for x in range(RING.position.x, RING.end.x + 1):
			if x != RING.position.x and x != RING.end.x and y != RING.position.y and y != RING.end.y:
				continue
			var gate: bool = y == RING.end.y and x in [14, 15]
			var c: Vector2 = (Vector2(o) + Vector2(x, y)) * TS
			var p: Dictionary = g._prop("fence", c.x / TS, c.y / TS, [[Vector2(0, -8), 25.0]], false, "deco")
			p["ring_gate"] = gate
			p["draw"] = func(cv, q):
				if not q["cols"].is_empty():
					B.spr(cv, "fence", q["pos"] + Vector2(0, 6))
			if gate:
				p["cols"] = []
	for x in range(RING.position.x, RING.end.x + 1):
		for y in [RING.position.y, RING.end.y]:
			for t: Vector2i in [o + Vector2i(x, y), o + Vector2i(x, y - 1)]:
				if not (y == RING.end.y and x in [14, 15]):
					g.lvl.astar.set_point_solid(t, true)
	for y in range(RING.position.y, RING.end.y + 1):
		for x in [RING.position.x, RING.end.x]:
			for t: Vector2i in [o + Vector2i(x, y), o + Vector2i(x - 1, y)]:
				g.lvl.astar.set_point_solid(t, true)


static func _gate(g, shut: bool) -> void:
	for p in g.props:
		if p.get("ring_gate", false):
			p["cols"] = [[Vector2(0, -8), 25.0]] if shut else []


static func _master(g, m) -> void:
	var opts := [
		{"t": "Хочу в круг", "sub": "ставка %d" % STAKE, "act": func():
			if g.hero.coins < STAKE:
				return "В круг без ставки не пускают."
			g.hero.coins -= STAKE
			duel(g, false)
			return ""},
		{"t": "Три тонкие отмычки", "sub": "15", "act": func():
			if g.hero.coins < 15:
				return "В долг не даём даже своим."
			g.hero.coins -= 15
			g.Yard.picks += 3
			g._sfx("coins", null, 0.0)
			return "Чустская работа. Не сломай об первый же сундук."},
		{"t": "Есть наводка?", "act": func():
			if show.get("tipped", -1) == g.day_n or g.Works.tip:
				return "Одну в день, жадина."
			g.Works.tip = true
			return "Завтра на богатой двери будет меловой круг. Дальше сам."},
		{"t": "Как стать своим?", "act": func(): return "Держи кубок дольше всех, плати долю и не сдавай своих. Побед у тебя %d." % wins},
		{"t": "Уйти", "act": func(): return ""}]
	Talk.open(g, m, "Устоз Каландар", "elder", "Гильдия помнит, кто чего стоит. Твоё уважение: %d." % respect, opts)


# ---------- бой за кубок ----------

static func duel(g, captive: bool) -> void:
	var h = g.hero
	if not g.houses.run["bath"]:
		g.houses.run["weapon"] = h.weapon
		g.houses.run["bath"] = true      # оружие вернут на выходе
		h.weapon = null
	h.hp = maxi(h.hp, 3)
	_gate(g, true)
	_door_open(g, false)
	var c := mid(g)
	h.pos = at(g, 15.0, 13.6)
	h.inv_t = 0.0
	h.torch = 0
	var men := []
	for k in RIVALS.size():
		var p: Vector2 = c + Vector2.from_angle(PI + k * PI / 3.0) * Vector2(330.0, 150.0)
		var e = _thief(g, p, RIVALS[k])
		e.hp = 99
		e.job["brain"] = _fighter
		e.job["held"] = 0.0
		e.job["fast"] = RIVALS[k][2]
		e.job["cd"] = randf() * 0.6
		e.job["roll"] = 0.0
		e.job["draw"] = _draw_fighter
		men.append(e)
	show = {"men": men, "t": -2.0, "me": 0.0, "who": null, "cup": c, "fly": 0.0, "vel": Vector2.ZERO, "captive": captive, "cd": 0.0, "end": false, "roar": 0.0, "free": 0.0}
	g._sfx("cheer", null, 0.0)
	g._say("Круг! Хватай кубок и держи дольше всех. ЛКМ толкнуть, E выхватить, Пробел уйти.", 6.0)


static func _door_open(g, yes: bool) -> void:
	for p in g.props:
		if p["name"] == "sill":
			p["kind"] = "use" if yes else "deco"


static func has_cup(g) -> bool:
	return not show.is_empty() and show["who"] is Object and show["who"] == g.hero


# с кубком в руках бежишь чуть медленнее
static func drag(g) -> float:
	return 0.88 if has_cup(g) else 1.0


static func _free_cup(v: Vector2) -> void:
	show["who"] = null
	show["vel"] = v
	show["fly"] = 0.45
	show["free"] = 0.0


static func _take(g, who) -> void:
	show["who"] = who
	show["fly"] = 0.0
	g._sfx("lid" if who == g.hero else "latch", who.pos, 0.0)
	show["roar"] = 1.0
	g._sfx("cheer", null, -8.0)


# удар по тому, кто рядом: выбивает кубок и сбивает с шага
static func _bump(g, foe, from: Vector2) -> void:
	var v: Vector2 = (foe.pos - from).normalized()
	if foe == g.hero:
		if foe.inv_t > 0.0 or foe.roll_t > 0.0:
			g._float("Мимо!", foe.pos + Vector2(-20, -110), Color("cfe8ff"))
			return
		foe.kb = v * 420.0
		foe.hurt_t = 0.3
		foe.inv_t = 1.1
		g.shake = 0.3
	else:
		if float(foe.job["roll"]) > 0.0:
			return
		foe.kb = v * 340.0
		foe.stun = 0.75
	g._sfx("body" if foe != g.hero else "hurt", foe.pos, 0.0)
	g.juice.star(foe.pos + Vector2(0, -46), 24.0, Color("ffe0a0"))
	if show["who"] is Object and show["who"] == foe:
		_free_cup(v.rotated(randf_range(-0.7, 0.7)) * 250.0)


static func input(g, dt: float) -> void:
	if show.get("end", false) and show["t"] - show["done"] < 1.5:      # добежать мимо слов Устоза с разгона нельзя
		g.inp["move"] = Vector2.ZERO
	if not flee.is_empty():
		for k in ["attack", "left_click", "throw", "call"]:
			g.inp[k] = false
		return
	if show.is_empty() or show["end"]:
		return
	var h = g.hero
	show["cd"] = maxf(0.0, show["cd"] - dt)
	if g.inp["left_click"] and show["cd"] <= 0.0 and h.hurt_t <= 0.0 and show["t"] > 0.0:
		show["cd"] = 0.55
		h.face = (g.inp["aim"] - h.pos).angle()
		h.kick_t = 0.36
		g._sfx("sw_kick", null, 0.0)
		g.fx.smear.swing(g, h, "boot", 74.0, h.face, 2.2, 1.0, 0.18, 14.0)
		for e in show["men"]:
			if e.pos.distance_to(h.pos) < 78.0 and absf(angle_difference(h.face, (e.pos - h.pos).angle())) < 1.15:
				_bump(g, e, h.pos)
	if g.inp["interact"] and show["who"] is Object and show["who"] != h and show["t"] > 0.0:
		var e = show["who"]
		if e.pos.distance_to(h.pos) < 66.0:
			# со спины или у оглушённого выхватывает чисто, спереди получит сдачи
			if e.stun > 0.0 or absf(angle_difference(e.face, (e.pos - h.pos).angle())) < 1.2:
				_take(g, h)
				g._float("Выхватил!", h.pos + Vector2(-40, -110), Color("ffe08a"))
			else:
				_bump(g, h, e.pos)
	for k in ["attack", "left_click", "throw", "interact", "call", "kick", "switch"]:
		g.inp[k] = false


static func _duel(g, dt: float) -> void:
	var h = g.hero
	show["t"] += dt
	show["roar"] = maxf(0.0, show["roar"] - dt * 0.5)
	if show["end"]:
		if Talk.on == null:
			_settle()
		return
	if show["t"] < 0.0:
		return
	# кубок: катится, ждёт или в руках
	if show["who"] == null:
		show["free"] += dt
		if show["fly"] > 0.0:
			show["fly"] -= dt
			var to: Vector2 = show["cup"] + show["vel"] * dt
			var lim := Rect2(at(g, RING.position.x + 1.0, RING.position.y + 1.0), Vector2(RING.size - Vector2i(2, 2)) * TS)
			show["cup"] = to.clamp(lim.position, lim.end)
			show["vel"] *= 1.0 - dt * 2.0
		else:
			var best = null
			var near := 30.0
			for m in [h] + show["men"]:
				var ready: bool = h.hurt_t <= 0.0 if m == h else m.stun <= 0.0
				if ready and m.pos.distance_to(show["cup"]) < near:
					near = m.pos.distance_to(show["cup"])
					best = m
			if best != null:
				_take(g, best)
	else:
		show["cup"] = show["who"].pos
		if show["who"] == h:
			show["me"] += dt
		else:
			show["who"].job["held"] += dt
	for e in show["men"]:
		if e.hp < 99:                 # настоящий удар прошёл: в круге это толчок
			e.hp = 99
			if e.stun <= 0.0:
				_bump(g, e, h.pos)
		e.dead = false
	if show["t"] >= ROUND:
		_finish(g)


static func _fighter(g, e, dt: float) -> void:
	var j: Dictionary = e.job
	if show.is_empty() or show["end"] or show["t"] < 0.0:
		e.moving = false
		return
	e.state = "chase"
	e.alert = 0.0
	j["cd"] = maxf(0.0, j["cd"] - dt)
	if j["roll"] > 0.0:
		# сальто через стол или перекат от удара
		j["roll"] = maxf(0.0, j["roll"] - dt)
		var k: float = 1.0 - j["roll"] / 0.5
		e.pos = (j["a"] as Vector2).lerp(j["b"], k)
		e.moving = true
		return
	if e.windup > 0.0:
		# замах на бегу: выпад вперёд, чуть быстрее бегущего
		e.windup -= dt
		var foe = j["foe"]
		e.pos = g._slide(e.pos, (e.atk_dir as Vector2) * 214.0 * dt, 13.0)
		e.moving = true
		if e.windup <= 0.0:
			e.windup = 0.0
			e.swing = 0.3
			g.fx.smear.stab(g, e, "fist", 66.0, (e.atk_dir as Vector2).angle(), 0.2)
			if foe.pos.distance_to(e.pos) < 66.0:
				_bump(g, foe, e.pos)
		return
	if e.stun > 0.0:
		return
	var who = show["who"]
	var speed: float = j["fast"]
	if who is Object and who == e:
		j["tired"] = float(j.get("tired", 0.0)) + dt
		speed *= 0.88 if j["tired"] < 5.0 else 0.76      # долго держит — устал
		_carry(g, e, speed, dt)
		return
	j["tired"] = 0.0
	var goal: Vector2 = show["cup"] if who == null else who.pos
	var to: Vector2 = goal - e.pos
	if who != null and to.length() < 56.0 and j["cd"] <= 0.0:
		e.windup = 0.32
		e.atk_dir = to.normalized()
		e.face = to.angle()
		j["foe"] = who
		j["cd"] = randf_range(1.0, 1.7)
		return
	if to.length() < 150.0 and g._los(e.pos, goal) and not _low(g, e.pos + to.normalized() * 34.0):
		var was: Vector2 = e.pos
		e.pos = g._slide(e.pos, to.normalized() * speed * dt, 13.0)
		e.moving = e.pos.distance_to(was) > 0.05
		e.face = lerp_angle(e.face, to.angle(), minf(1.0, dt * 10.0))
	else:
		if not _vault(g, e, to.normalized()):
			g._follow(e, goal, speed, dt)


# прочь от всех, у стены поворачивает, рядом чужой — перекат
static func _carry(g, e, speed: float, dt: float) -> void:
	var j: Dictionary = e.job
	j["turn"] = float(j.get("turn", 0.0)) - dt
	var others: Array = ([g.hero] + show["men"]).filter(func(m): return m != e)
	if j["turn"] <= 0.0 or not j.has("way"):
		j["turn"] = 0.28
		var best := -1e9
		for k in 14:
			var v := Vector2.from_angle(k * TAU / 14.0)
			var p: Vector2 = e.pos + v * 84.0
			if not _inside(g, p) or g._blocked(e.pos + v * 40.0, 14.0):
				continue
			var s: float = 26.0 * v.dot(j.get("way", v)) - 0.16 * p.distance_to(mid(g))
			for m in others:
				s -= 9000.0 / maxf(30.0, m.pos.distance_to(p))
			if s > best:
				best = s
				j["way"] = v
	if not j.has("way"):
		return
	for m in others:
		if m.pos.distance_to(e.pos) < 64.0 and j["cd"] <= 0.0 and _hop(g, e, j["way"], 130.0):
			j["cd"] = 2.4
			return
	if _vault(g, e, j["way"]):
		return
	var was: Vector2 = e.pos
	e.pos = g._slide(e.pos, j["way"] * speed * dt, 13.0)
	e.moving = e.pos.distance_to(was) > 0.05
	if not e.moving:
		j["turn"] = 0.0
	e.face = lerp_angle(e.face, (j["way"] as Vector2).angle(), minf(1.0, dt * 9.0))


static func _inside(g, p: Vector2) -> bool:
	return Rect2(at(g, RING.position.x + 0.8, RING.position.y + 0.8), Vector2(RING.size) * TS - Vector2(77, 77)).has_point(p)


static func _low(g, p: Vector2) -> bool:
	return g.props.any(func(q): return q["name"] in ["table", "barrel", "crate"] and not q["cols"].is_empty() and q["pos"].distance_to(p) < 40.0)


static func _vault(g, e, dir: Vector2) -> bool:
	return _low(g, e.pos + dir * 34.0) and _hop(g, e, dir, 120.0)


static func _hop(g, e, dir: Vector2, far: float) -> bool:
	for k in [far, far * 0.8, far * 1.2]:
		var p: Vector2 = e.pos + dir * k
		if (_inside(g, p) if flee.is_empty() else true) and not g._blocked(p, 13.0):
			e.job["roll"] = 0.5
			e.job["a"] = e.pos
			e.job["b"] = p
			e.face = dir.angle()
			g._sfx("roll", e.pos, -6.0)
			return true
	return false


static func _finish(g) -> void:
	show["end"] = true
	show["done"] = show["t"]
	var best = null
	var top: float = show["me"]
	for e in show["men"]:
		if e.job["held"] > top:
			top = e.job["held"]
			best = e
	g._sfx("cheer", null, 3.0)
	for e in show["men"]:
		e.windup = 0.0
		e.state = "patrol"
	if best == null and show["me"] > 0.0:
		_won(g)
	else:
		_lost(g, best)


static func _won(g) -> void:
	wins += 1
	respect += 2 if show["captive"] else 1
	var id: String = ["star_ruby", "star_dagger", "star_pearl", "farfor", "firuza"][(g.day_n + wins) % 5]
	var pay := 90 if show["captive"] else STAKE * 2 + 25
	_verdict(g, "%d секунд! Кубок твой, и круг тебя запомнит. Уважение: %d." % [int(show["me"]), respect], "Забрать добычу", "%d" % pay, func():
		g.hero.coins += pay
		g._to_bag(id)
		g._fx_coins(g.hero.pos)
		g._sfx("coins", null, 0.0)
		over(g))


# слово Устоза; ушёл от разговора или нажал ответ, итог один и тот же
static func _verdict(g, text: String, reply: String, sub: String, act: Callable) -> void:
	show["then"] = act
	var o := {"t": reply, "act": func():
		_settle()
		return ""}
	if sub != "":
		o["sub"] = sub
	Talk.open(g, null, "Устоз Каландар", "elder", text, [o])


static func _settle() -> void:
	var act = show.get("then")
	if act is Callable:
		show.erase("then")
		act.call()


# круг окончен: ворота и дверь открыты
static func over(g) -> void:
	for e in show.get("men", []):
		e.gone = true
	show = {}
	_gate(g, false)
	_door_open(g, true)
	g._say("Ворота и дверь открыты. Устоз Каландар ставит на новый круг.", 4.0)
	g._save()


static func _lost(g, best) -> void:
	losses += 1
	var who: String = best.nm if best != null else "Никто"
	if not show["captive"]:
		_verdict(g, "%s держал дольше. Ставка наша, а ты приходи ещё." % who, "В другой раз", "", func(): over(g))
		return
	_verdict(g, "%s держал дольше. Всё, что при тебе, теперь наше. А сам беги, если ноги целы." % who, "По крышам!", "", func():
		strip(g)
		roofs(g))


# что с собой, то пропало; дома всё цело
static func strip(g) -> void:
	var h = g.hero
	h.coins = 0
	h.bag = []
	h.furn = []
	h.found = []
	h.food_loot = []
	h.new_clothes = []
	g.houses.run["weapon"] = null
	g.trophies = 0
	g.smithy.bag = 0
	g.Yard.drop_all()


# ---------- побег по крышам ----------

static func roofs(g) -> void:
	var d := home(g)
	clear()
	var to: Vector2 = d["at"]
	g.houses.leave(g, Vector2.INF, true)
	g.houses.enter(g, {"id": "guild_roofs", "cell": "slums", "seed": 1, "kind": "roofs", "trade": "", "at": to, "site": [], "painted": false, "base": to})
	if not g.houses.on:
		return
	var h = g.hero
	h.hp = maxi(h.hp, 3)
	h.pos = roof_at(g, 0, 0.6)
	h.face = 0.0
	h.breath = 1.0
	var men := []
	for k in 4:
		var e = _thief(g, roof_at(g, 0, 0.12) + Vector2(-10, (k - 1.5) * 44.0), RIVALS[k])
		e.job["brain"] = _runner
		e.job["draw"] = _draw_fighter
		e.job["roll"] = 0.0
		e.job["wait"] = 1.1 + k * 0.7
		e.job["fast"] = 176.0 + k * 7.0
		e.hp = 99
		men.append(e)
	flee = {"men": men, "hits": 0, "t": 0.0}
	g._say("Вещи остались у гильдии. Беги вправо! Пробел у края: прыжок на соседнюю крышу, на последней лестница.", 7.0)


static func roof_rect(g, k: int) -> Rect2:
	var r: Array = g.houses.plan.rooms[k]
	return Rect2(Vector2(r[0], r[1]) * TS, Vector2(r[2], r[3]) * TS)


static func roof_at(g, k: int, u: float) -> Vector2:
	var r := roof_rect(g, k)
	return Vector2(r.position.x + r.size.x * u, r.get_center().y)


static func roof_of(g, p: Vector2) -> int:
	for k in g.houses.plan.rooms.size():
		if roof_rect(g, k).grow(4.0).has_point(p):
			return k
	return -1


# Пробел у края: на той стороне крыша — прыгает. true — прыгнул
static func gap(g, dir: Vector2) -> bool:
	if flee.is_empty() or not g.houses.on:
		return false
	var h = g.hero
	var hole := -1.0
	for k in range(2, 24):
		var p: Vector2 = h.pos + dir * k * 9.0
		var t: Vector2i = g.lvl.tile_of(p)
		if not g.lvl.is_floor(t.x, t.y):
			if hole < 0.0:
				hole = k * 9.0
		elif hole > 0.0:
			if hole > 84.0:
				return false          # до края ещё далеко: обычный перекат
			var to: Vector2 = p + dir * 30.0
			var r := roof_rect(g, maxi(0, roof_of(g, p))).grow(-20.0)
			to = to.clamp(r.position, r.end)
			Leaps._go(g, "somersault", dir, to, 86.0)
			return true
	return false


static func _runner(g, e, dt: float) -> void:
	var j: Dictionary = e.job
	e.state = "chase"
	e.alert = 0.0
	if flee.is_empty():
		return
	if j["wait"] > 0.0:
		j["wait"] -= dt
		e.moving = false
		return
	if j["roll"] > 0.0:
		j["roll"] = maxf(0.0, j["roll"] - dt)
		e.pos = (j["a"] as Vector2).lerp(j["b"], 1.0 - j["roll"] / 0.5)
		e.moving = true
		return
	if e.stun > 0.0:
		return
	var h = g.hero
	var me := roof_of(g, e.pos)
	var him := roof_of(g, h.pos)
	if e.windup > 0.0:
		e.windup -= dt
		if e.windup <= 0.0:
			e.windup = 0.0
			e.swing = 0.3
			if e.pos.distance_to(h.pos) < 68.0 and h.inv_t <= 0.0 and h.roll_t <= 0.0:
				_tackle(g, e)
			j["wait"] = 0.9
		return
	if e.pos.distance_to(h.pos) < 50.0:
		e.windup = 0.35
		e.atk_dir = (h.pos - e.pos).normalized()
		e.face = e.atk_dir.angle()
		return
	var goal: Vector2 = h.pos
	if me >= 0 and him > me:
		# к правому краю и через проулок
		var r := roof_rect(g, me)
		var q := roof_rect(g, me + 1)
		var y := clampf(e.pos.y, maxf(r.position.y, q.position.y) + 40.0, minf(r.end.y, q.end.y) - 24.0)
		goal = Vector2(r.end.x - 22.0, y)
		if e.pos.distance_to(goal) < 26.0:
			j["roll"] = 0.5
			j["a"] = e.pos
			j["b"] = Vector2(q.position.x + 34.0, y)
			e.face = 0.0
			g._sfx("roll", e.pos, -6.0)
			return
	elif me >= 0 and him >= 0 and him < me:
		goal = roof_at(g, me, 0.2)
	var was: Vector2 = e.pos
	e.pos = g._slide(e.pos, (goal - e.pos).normalized() * float(j["fast"]) * dt, 12.0)
	e.moving = e.pos.distance_to(was) > 0.05
	e.face = lerp_angle(e.face, (goal - e.pos).angle(), minf(1.0, dt * 10.0))


static func _tackle(g, e) -> void:
	var h = g.hero
	flee["hits"] += 1
	h.hp = maxi(1, h.hp - 1)
	h.hurt_t = 0.28
	h.inv_t = 1.4
	h.kb = (h.pos - e.pos).normalized() * 260.0
	g.shake = 0.5
	g._sfx("hurt", null, 0.0)
	g._float("Ещё %d, и сбросят" % (3 - flee["hits"]) if flee["hits"] < 3 else "Сбросили!", h.pos + Vector2(-60, -110), Color("ff9a7a"))
	if flee["hits"] >= 3:
		down(g, false)


# вниз, в город: сам по лестнице или кубарем
static func down(g, clean: bool) -> void:
	var to := Vector2.INF
	clear()
	g.houses.leave(g, to, true)
	g.hero.hp = maxi(1, g.hero.hp)
	if clean:
		respect += 1
		g._say("Ушёл! Ноги целы, а гильдия смеётся и хлопает: уважение %d." % respect, 6.0)
	else:
		g.hero.faint_t = 1.6
		g._sfx("body", null, 0.0)
		g._say("Сбросили с крыши. Монеты и вещи остались у гильдии, дома всё цело.", 6.0)
	g._save()


# ---------- кадр ----------

static func update(g, dt: float) -> void:
	if not show.is_empty():
		_duel(g, dt)
	elif not flee.is_empty():
		flee["t"] += dt
		var last_roof: int = g.houses.plan.rooms.size() - 1
		if roof_of(g, g.hero.pos) == last_roof and not flee.has("told"):
			flee["told"] = true
			g._say("Лестница! Спускайся: E.", 4.0)


# ---------- рисование ----------

static func _draw_fighter(g, e) -> void:
	var j: Dictionary = e.job
	var c: CanvasItem = g.world
	if j["roll"] > 0.0:
		var k: float = 1.0 - j["roll"] / 0.5
		var up := 4.0 * k * (1.0 - k) * (74.0 if flee.is_empty() else 92.0)
		if flee.is_empty() or g.houses.plan.is_floor(int(e.pos.x / TS), int(e.pos.y / TS)):
			Pix.shadow(c, e.pos + Vector2(0, -3), 20.0, 0.4)
		g._spr_rig(e.style, e.face, "smooth_somersault", clampi(int(k * 24.0), 0, 24), e.pos - Vector2(0, up))
	else:
		j.erase("draw")
		g._draw_enemy(e)
		j["draw"] = _draw_fighter
	if show.is_empty():
		return
	c.draw_string(ThemeDB.fallback_font, e.pos + Vector2(-60, -104), e.nm, HORIZONTAL_ALIGNMENT_CENTER, 120, 12, Color(1, 0.95, 0.8, 0.85))


static func draw_low(g, c: CanvasItem) -> void:
	if fans.is_empty():
		return
	# песок в круге
	var r := Rect2(at(g, RING.position.x, RING.position.y - 0.6), Vector2(RING.size) * TS + Vector2(0, 30))
	c.draw_rect(r, Color(0.95, 0.75, 0.42, 0.16))
	c.draw_arc(mid(g), 88.0, 0.0, TAU, 40, Color(1.0, 0.86, 0.5, 0.35), 5.0)
	for f in fans:
		_fan(g, f)


static func _fan(g, f: Dictionary) -> void:
	if not g._in_view(f["pos"], 60.0):
		return
	var wild: float = 0.35 if show.is_empty() else 0.6 + show["roar"]
	var hop := maxf(0.0, sin(g.time * (5.0 + wild * 4.0) + f["ph"])) * 14.0 * wild
	Pix.shadow(g.world, f["pos"] + Vector2(0, -3), 18.0, 0.4)
	g._spr_rig(f["style"], f["face"], "alert" if hop > 5.0 else "breathe", int(g.time * 5.0 + f["ph"] * 3.0) % (3 if hop > 5.0 else 16), f["pos"] - Vector2(0, roundf(hop)))


static func draw_high(g, c: CanvasItem) -> void:
	if show.is_empty():
		return
	var p: Vector2 = show["cup"]
	if show["who"] == null:
		var up := 26.0 * sin(clampf(show["fly"] / 0.45, 0.0, 1.0) * PI)
		Pix.shadow(c, p + Vector2(0, -2), 12.0, 0.45)
		B.spr(c, "cup", p + Vector2(0, -up))
		c.draw_arc(p + Vector2(0, -12), 24.0 + 3.0 * sin(g.time * 6.0), 0.0, TAU, 24, Color(1.0, 0.86, 0.4, 0.6), 3.0)
	else:
		B.spr(c, "cup", p + Vector2(0, -88.0 + 2.0 * sin(g.time * 8.0)))


static func draw_hud(g, c: CanvasItem, f: Font) -> void:
	if not mob.is_empty() and not mob.has("grab"):
		var n: int = mob["foes"].filter(func(e): return not e.dead and not e.gone).size()
		Talk.Frame.panel(c, Rect2(555, 116, 170, 34), 0.94)
		c.draw_string(f, Vector2(0, 139), "Гильдия: %d" % n, HORIZONTAL_ALIGNMENT_CENTER, 1280, 17, Color("ffb07a"))
	if hunt.get("step", "") == "run":
		var k := clampf(1.0 - hunt["t"] / RUN_T, 0.0, 1.0)
		Talk.Frame.panel(c, Rect2(520, 116, 240, 56), 0.94)
		c.draw_rect(Rect2(540, 150, 200, 12), Color(0, 0, 0, 0.6))
		c.draw_rect(Rect2(542, 152, 196 * k, 8), Color("ff9a5a"))
		c.draw_string(f, Vector2(0, 141), "Свистнет своих", HORIZONTAL_ALIGNMENT_CENTER, 1280, 15, Color("ffe0b0"))
	if show.is_empty() or show["end"]:
		return
	var rows := [["Ты", show["me"], has_cup(g)]]
	for e in show["men"]:
		rows.append([e.nm, e.job["held"], show["who"] is Object and show["who"] == e])
	var top := 1.0
	for r in rows:
		top = maxf(top, r[1])
	var box := Rect2(12, 112, 340, 34 + rows.size() * 20)
	Talk.Frame.panel(c, box, 0.94)
	c.draw_string(f, box.position + Vector2(0, 24), "Кубок   %d с" % maxi(0, ceili(ROUND - maxf(0.0, show["t"]))), HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 17, Color("ffe08a"))
	for i in rows.size():
		var y := box.position.y + 44.0 + i * 20.0
		var col := Color("9fe0ff") if i == 0 else Color("e8dcc8")
		c.draw_string(f, Vector2(box.position.x + 16, y), rows[i][0], HORIZONTAL_ALIGNMENT_LEFT, 120, 14, Color("ffe08a") if rows[i][2] else col)
		c.draw_rect(Rect2(box.position.x + 140, y - 9, 150, 8), Color(1, 1, 1, 0.12))
		c.draw_rect(Rect2(box.position.x + 140, y - 9, 150.0 * rows[i][1] / top, 8), Color("ffd76a") if rows[i][2] else Color(col, 0.75))
		c.draw_string(f, Vector2(box.position.x + 298, y), "%d" % int(rows[i][1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, col)
