extends RefCounted
# Покупатели в лавке, пока вор дома. Человек идёт к одной вещи, смотрит на цену, и над головой видно, что он о ней думает.
# По душе — берёт в руки, несёт к кассе и платит. Дорого — оставляет, смотрит другую или уходит.
# Богач (кошель над головой) берёт и то, что втрое дороже. Вор озирается, хватает вещь и бежит к воротам:
# добеги и коснись его (или кувырок, пинок, удар), и вещь твоя. Подошёл, пока озирается, — струсит и уйдёт. Нанятый сторож ловит и сам.
const TS := 48.0
const RICH := 1.7                  # во сколько раз больше готов отдать богач
const RICH_AT := {"rich": 0.3, "registan": 0.22, "caravan": 0.2, "bazaar": 0.15}
const THIEF := 0.12                # как часто заходит вор
const FIRST := 4                   # до стольких продаж воры о лавке не слышали
const RUN := 112.0                 # вор с вещью бежит медленнее хозяина
const LOOK := 1.5
const EYE := 4.0                   # столько вор озирается: успеешь подойти
const STUFF := 1.2                 # пихает вещь за пазуху
const FUMBLE := 1.6                # возится с дверью
const TOUCH := 46.0
const REACH := 96.0                # с такого расстояния вора хватают кнопкой
const HEAR := {"cheap": ["Как дёшево!", "Беру, пока не передумал!", "Почти даром!"], "good": ["Беру!", "Хорошая цена.", "То, что надо."], "so": ["Дороговато, но беру.", "Ладно, уговорил."],
	"no": ["Дорого!", "На базаре дешевле.", "Я подумаю."], "bad": ["Сколько?! Ну уж нет!", "Грабёж!", "За такие деньги?"], "poor": ["Не по карману.", "В другой раз."]}

static var last := {}              # товар -> что о цене подумал последний покупатель
static var calm := 0.0             # сколько ещё воры не сунутся


static func reset() -> void:
	calm = 25.0


# на чём лежит вещь: [клетка, какая по счёту в ней]
static func home_of(g, lot: Dictionary, x: Dictionary) -> Array:
	var slot: String = g.Shop.slot_of(lot, x["id"])
	return [slot.get_slice("#", 0), int(slot.get_slice("#", 1))] if slot != "" else []


# где встать у детали k
static func near(g, lot: Dictionary, k: String) -> Vector2:
	for d: Vector2i in [Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP]:
		var c: Vector2i = g.Yard.cell(k) + d
		var t: Vector2i = g.Yard.org(g) + c
		if g.Yard.inside(lot, c) and g.lvl.is_floor(t.x, t.y) and not g.lvl.astar.is_point_solid(t):
			var at: Vector2 = g.Yard.foot(g, c) - Vector2(0, 20)
			if g.lvl.path(g.Yard.foot(g, g.Yard.GATE) - Vector2(-24, 24), at).size() > 0:
				return at
	return Vector2.INF


static func door(g) -> Vector2:
	return g.Yard.foot(g, g.Yard.GATE) + Vector2(24, -30)


static func shown(g, lot: Dictionary) -> Array:
	return g.Shop.shown(lot)


static func enter(g, lot: Dictionary, kind := ""):
	var s: Dictionary = lot["shop"]
	if kind == "":
		var busy: bool = g.Shop.walkers.any(func(q): return q.job.get("who", "") == "thief")
		var Zoo = g.Herd.Zoo
		var odds: float = THIEF * (0.5 if not g.Shop.Crew.who(lot, "guard").is_empty() else 1.0) * (0.5 if Zoo.has(g, "goose") else 1.0)
		if calm <= 0.0 and not busy and int(s["sold"]) >= FIRST and randf() < odds:
			kind = "thief"
		else:
			kind = "rich" if randf() < float(RICH_AT.get(lot["cell"], 0.09)) + (0.05 if Zoo.has(g, "pheasant") else 0.0) else "plain"
	var at := door(g)
	var style: String = "merchant" if kind == "rich" else ["citizen", "citizen2", "citizen_w", "elder", "trader_w"][randi() % (3 if kind == "thief" else 5)]
	var e = g.Strangers._man(g, style, at.x / TS, at.y / TS, g.Shop._shopper, {"who": kind, "step": "pick", "looks": 0, "not": []})
	e.job["t"] = 0.0
	if kind == "thief":
		calm = 70.0
		if g.Herd.Zoo.has(g, "goose"):
			g.Herd.Zoo.honk(g)
		e.job["ward"] = func(gm, q): return caught(gm, q)
	if not aim(g, lot, e):
		e.gone = true
		return null
	return e


# выбрать, на что смотреть дальше. false — смотреть не на что
static func aim(g, lot: Dictionary, e) -> bool:
	var j: Dictionary = e.job
	var list := []      # с каждого прилавка по одной: гора дерева не заслоняет остальное
	for x in shown(g, lot):
		if not x.has("held") and not x["id"] in j["not"] and not list.any(func(q): return q["id"] == x["id"]):
			list.append(x)
	list.shuffle()
	if j["who"] != "plain":      # богач и вор глядят на самое дорогое
		list.sort_custom(func(a, b): return g.Wares.base(g, a) > g.Wares.base(g, b))
		if list.size() > 2 and randf() < 0.4:
			list.push_front(list.pop_at(1))
	for x in list:
		var h := home_of(g, lot, x)
		if h.is_empty():
			continue
		var at := near(g, lot, h[0])
		if at != Vector2.INF:
			j["good"] = x
			j["to"] = at + Vector2(randf_range(-9.0, 9.0), 0)
			j["face"] = (g.Yard.foot(g, g.Yard.cell(h[0])) - at).angle()
			j["step"] = "in"
			j["t"] = 0.0
			return true
	return false


static func index(lot: Dictionary, x: Dictionary) -> int:
	var goods: Array = lot["shop"]["goods"]
	for i in goods.size():
		if is_same(goods[i], x):
			return i
	return -1


static func leave(e, mood := "") -> void:
	var j: Dictionary = e.job
	if j.has("good"):
		j["good"].erase("held")
		j.erase("good")
	j["step"] = "out"
	j["t"] = 0.0
	if mood != "":
		j["sign"] = mood


static func say(g, e, kind: String) -> void:
	var col := Color("b8f0a0") if kind in ["cheap", "good"] else (Color("ffe6a0") if kind == "so" else Color("ffb8a0"))
	g._float(HEAR[kind][randi() % HEAR[kind].size()], e.pos + Vector2(-46, -128), col)


# каждый кадр: чья вещь в руках, тот её и держит. Человека прогнали или избили — вещь снова на витрине
static func tidy(g, lot: Dictionary, dt: float) -> void:
	calm = maxf(0.0, calm - dt)
	for x in lot["shop"]["goods"]:
		if x.has("held") and not g.Shop.walkers.any(func(e): return not e.gone and not e.dead and e.job.has("good") and is_same(e.job["good"], x)):
			x.erase("held")


static func step(g, e, dt: float) -> void:
	var j: Dictionary = e.job
	var lot: Dictionary = g.Yard.here(g)
	j["t"] += dt
	if lot.is_empty():
		return
	match j["step"]:
		"in":
			g._follow(e, j["to"], 96.0 if j["who"] != "thief" else 78.0, dt)
			if e.pos.distance_to(j["to"]) < 22.0 or j["t"] > 14.0:
				j["step"] = "eye" if j["who"] == "thief" else "look"
				j["t"] = 0.0
				e.moving = false
				e.face = j["face"]
		"look":
			if j["t"] >= LOOK:
				think(g, lot, e)
		"hold":
			if j["t"] >= 0.9:
				var till := ""
				for k in lot["blocks"]:
					if lot["blocks"][k][0] == "till" and int(lot["blocks"][k][1]) > 0:
						till = k
				var at := near(g, lot, till) if till != "" else Vector2.INF
				j["till"] = e.pos if at == Vector2.INF else at
				j["step"] = "queue"
				j["t"] = 0.0
		"queue":
			# встаёт за теми, кто раньше
			var n := 0
			for q in g.Shop.walkers:
				if q == e:
					break
				if q.job["step"] in ["queue", "pay"] and not q.gone and not q.dead:
					n += 1
			var spot: Vector2 = j["till"] + Vector2(0, 30.0 * n)
			g._follow(e, spot if n == 0 or g.lvl.is_floor(int(spot.x / TS), int(spot.y / TS)) else j["till"], 92.0, dt)
			if n == 0 and (e.pos.distance_to(j["till"]) < 24.0 or j["t"] > 14.0):
				j["step"] = "pay"
				j["t"] = 0.0
				e.moving = false
		"pay":
			if j["t"] >= 0.8:
				pay(g, lot, e)
		"eye":
			# озирается: у кого глаза бегают, тот пришёл не за покупкой
			e.moving = false
			e.face = j["face"] + sin(j["t"] * 5.0) * 1.3
			if not j.has("growl") and j["t"] > 0.5:
				j["growl"] = true
				if int(lot["dog"]) > 0:
					g._sfx("bark", null, -4.0)
					g._float("Пёс рычит!", e.pos + Vector2(-40, -128), Color("ffb070"))
			if not j.has("warn"):
				j["warn"] = true
				g._say("Воришка у прилавка! Подойди и нажми E, пока он не схватил товар.", 3.5)
			if j["t"] > 0.4 and (g.hero.pos.distance_to(e.pos) < TOUCH + 14.0 or hit_by_hero(g, e)):
				caught(g, e)
			elif j["t"] >= EYE:
				grab(g, lot, e)
		"stuff":      # пихает за пазуху: миг, чтобы к нему броситься
			e.moving = false
			if hit_by_hero(g, e):
				caught(g, e)
			elif j["t"] >= STUFF:
				j["step"] = "run"
				j["t"] = 0.0
		"run":
			g._follow(e, j["door"], RUN, dt)
			e.anim = ""
			if hit_by_hero(g, e):
				caught(g, e)
			elif j.has("locked") and (e.pos.distance_to(j["door"]) < 40.0 or j["t"] > 12.0):
				e.moving = false      # дёргает дверь, потом сдаётся сам
				e.face = -PI / 2.0 + sin(j["t"] * 9.0) * 0.5
				j["pull"] = float(j.get("pull", 0.0)) + dt
				if j["pull"] > 5.0:
					g._float("Сдаюсь, забирай!", e.pos + Vector2(-50, -150), Color("ffe6a0"))
					caught(g, e)
			elif e.pos.distance_to(j["door"]) < 24.0 and float(j.get("pull", 0.0)) < FUMBLE:
				e.moving = false      # руки заняты, дверь не поддаётся: последний миг его догнать
				e.face = -PI / 2.0 + sin(j["t"] * 9.0) * 0.5
				j["pull"] = float(j.get("pull", 0.0)) + dt
			elif e.pos.distance_to(j["door"]) < 24.0 or j["t"] > 16.0:
				g.Shop.note(g, lot, "вор унёс: %s" % g.Wares.label(g, j["loot"]).to_lower())
				g._say("Вор ушёл. Пропало: %s." % g.Wares.label(g, j["loot"]).to_lower(), 4.0)
				j.erase("loot")
				e.gone = true
		"down":
			e.moving = false
			if e.stun <= 0.0 and j["t"] > 1.0:
				j["step"] = "out"
				j["t"] = 0.0
				j["fast"] = true
		"out":
			g._follow(e, door(g), 150.0 if j.get("fast", false) else 98.0, dt)
			if e.pos.distance_to(door(g)) < 24.0 or j["t"] > 14.0:
				e.gone = true


# посмотрел на цену и решил
static func think(g, lot: Dictionary, e) -> void:
	var j: Dictionary = e.job
	var x: Dictionary = j["good"]
	if index(lot, x) < 0 or x.has("held"):
		if not aim(g, lot, e):
			leave(e)
		return
	var k: float = g.Shop.want(g, lot, x, RICH if j["who"] == "rich" else 1.0)
	j["sign"] = k
	j["sign_t"] = g.time
	j["looks"] = int(j["looks"]) + 1
	if j["who"] == "plain":
		last[x["id"]] = k
	if randf() < k * g.Shop.Crew.eager(lot):
		x["held"] = true
		j["sum"] = g.Shop.price(g, lot, x)
		j["step"] = "hold"
		j["t"] = 0.0
		say(g, e, "cheap" if k >= 0.95 else ("good" if k >= 0.7 else "so"))
		return
	say(g, e, "bad" if k < 0.12 else ("no" if k < 0.7 else "poor"))
	j["not"].append(x["id"])
	j.erase("good")
	if int(j["looks"]) >= 3 or k < 0.12 or not aim(g, lot, e):
		leave(e)
	elif j["step"] == "in":
		j["t"] = -0.6      # постоит с кислым лицом и пойдёт дальше


static func pay(g, lot: Dictionary, e) -> void:
	var j: Dictionary = e.job
	var i := index(lot, j["good"])
	if i < 0:                      # хозяин забрал вещь с витрины
		leave(e, "")
		return
	var x: Dictionary = j["good"]
	x.erase("held")
	if g.Shop.price(g, lot, x) > int(j["sum"]):      # подняли цену, пока нёс
		j["sign"] = 0.05
		j["sign_t"] = g.time
		g._float("Было же дешевле!", e.pos + Vector2(-60, -128), Color("ffb8a0"))
		leave(e)
		return
	var nm: String = g.Wares.label(g, x)
	var sum: int = g.Shop.sell(g, lot, i)
	j.erase("good")
	if sum < 0:
		g._float("Да это же моё! Вор!", e.pos + Vector2(-60, -128), Color("ff8a7a"))
		g._say("Краденое узнали. Ночью жди обыска: горячее спрячь в сундук.", 6.0)
		j["sign"] = 0.05
	else:
		g._sfx("coin", e.pos, 0.0)
		g._float("%s +%d" % [nm, sum], e.pos + Vector2(-40, -128), Color("f4d03f"))
		j["bought"] = x
	leave(e)


# ---------- вор ----------

static func grab(g, lot: Dictionary, e) -> void:
	var j: Dictionary = e.job
	var i := index(lot, j["good"])
	if i < 0 or j["good"].has("held"):
		leave(e)
		return
	j["loot"] = lot["shop"]["goods"].pop_at(i)
	j.erase("good")
	j["door"] = door(g)
	j["step"] = "stuff"
	j["t"] = 0.0
	if g.Yard.Burrow.Gears.Chores.alert(g, g.Yard.Burrow.Gears.Chores.RATTLE):      # сигналка: дверь заперта, но только для него
		j["locked"] = true
	g._sfx("bell", null, 2.0 if j.has("locked") else -4.0)
	g._float("Хвать!", e.pos + Vector2(-26, -128), Color("ff8a5a"))
	g._say(("Сигналка! Дверь заперта, вору не уйти: %s. Подойди к нему и нажми E." if j.has("locked") else "Вор схватил: %s! Догони его и нажми E.") % g.Wares.label(g, j["loot"]).to_lower(), 4.0)


# вор в лавке рядом: E хватает его, пока не украл — прогоняет
static func target(g) -> Dictionary:
	var best = null
	for e in g.Shop.walkers:
		var j: Dictionary = e.job
		if e.gone or e.dead or j.get("who", "") != "thief" or not (j.has("loot") or j["step"] == "eye"):
			continue
		var d: float = g.hero.pos.distance_to(e.pos)
		if d < REACH and (best == null or d < g.hero.pos.distance_to(best.pos)):
			best = e
	if best == null:
		return {}
	return {"type": "use", "obj": {"pos": best.pos, "use": func(gm, _p): snatch(gm, best)}, "label": "Схватить вора" if best.job.has("loot") else "Прогнать воришку"}


static func snatch(g, e) -> void:
	g.hero.face = (e.pos - g.hero.pos).angle()
	caught(g, e)


# кувырком или пинком тоже можно
static func hit_by_hero(g, e) -> bool:
	var h = g.hero
	var d: float = h.pos.distance_to(e.pos)
	return h.roll_t > 0.0 and d < TOUCH + 10.0 or h.kick_t > 0.0 and d < g.KICK_RANGE and g._angle_diff(h.face, (e.pos - h.pos).angle()) < 1.2


# сбит: вещь падает и возвращается на витрину. true — удар на этом кончился, обычного прохожего бить нельзя и тут
static func caught(g, e) -> bool:
	var j: Dictionary = e.job
	if not j.has("loot"):
		if j["step"] in ["in", "eye"]:      # спугнули, пока примерялся
			g._float("Ухожу, ухожу!", e.pos + Vector2(-46, -128), Color("ffe6a0"))
			leave(e)
			j["fast"] = true
		return true
	var lot: Dictionary = g.Yard.here(g)
	var s: Dictionary = lot["shop"]
	g.Shop.add(lot, j["loot"], true)
	s["rep"] = minf(100.0, float(s["rep"]) + 2.0)
	g.Shop.note(g, lot, "поймали вора, вернули: %s" % g.Wares.label(g, j["loot"]).to_lower())
	g._float("Поймал! %s снова на прилавке" % g.Wares.label(g, j["loot"]), e.pos + Vector2(-90, -128), Color("b8f0a0"))
	j.erase("loot")
	j["step"] = "down"
	j["t"] = 0.0
	e.stun = 1.6
	e.moving = false
	g._sfx("hit_blunt", e.pos, 0.0)
	g._fx_burst(e.pos + Vector2(0, -30), 8, Color(0.8, 0.7, 0.5, 0.8), 140.0, 0.35)
	return true


# за кем бежать сторожу
static func runner(g):
	for e in g.Shop.walkers:
		if e.job.has("loot") and not e.gone and not e.dead:
			return e
	return null


# ---------- рисование ----------

static func _bubble(c: CanvasItem, at: Vector2) -> void:
	c.draw_circle(at + Vector2(1, 2), 17.0, Color(0, 0, 0, 0.35))
	c.draw_colored_polygon(PackedVector2Array([at + Vector2(-6, 12), at + Vector2(6, 12), at + Vector2(0, 23)]), Color("fff0d0"))
	c.draw_circle(at, 16.0, Color("fff0d0"))
	c.draw_arc(at, 16.0, 0.0, TAU, 24, Color("3a2416"), 2.0)


# какой кнопкой его ловить: видно издалека, прямо над вором
static func _key(c: CanvasItem, at: Vector2, t: float) -> void:
	var up := absf(sin(t * 7.0)) * 3.0
	var r := Rect2(at + Vector2(-13, -13 - up), Vector2(26, 26))
	c.draw_rect(Rect2(at + Vector2(-13, -8), Vector2(26, 25)), Color("1c120c"))
	c.draw_rect(r.grow(2.0), Color("1c120c"))
	c.draw_rect(r, Color("ffd34e"))
	c.draw_rect(Rect2(r.position + Vector2(2, 2), Vector2(22, 3)), Color(1, 1, 1, 0.55))
	c.draw_string(ThemeDB.fallback_font, r.position + Vector2(0, 21), "E", HORIZONTAL_ALIGNMENT_CENTER, 26, 21, Color("2a1c12"))


# погоня: круг, внутри которого вора можно схватить, кнопка над ним и стрелка от хозяина, если вор далеко
static func _hunt(g, c: CanvasItem, e, head: Vector2) -> void:
	var to: Vector2 = e.pos - g.hero.pos
	var near_: bool = to.length() < REACH
	c.draw_set_transform(e.pos + Vector2(0, -4), 0.0, Vector2(1.0, 0.55))
	var col := Color("ffd34e") if near_ else Color("e0482c")
	c.draw_circle(Vector2.ZERO, REACH, Color(col, 0.12))
	c.draw_arc(Vector2.ZERO, REACH, 0.0, TAU, 48, Color(col, 0.55 + 0.35 * absf(sin(g.time * 6.0))), 4.0)
	c.draw_set_transform(Vector2.ZERO)
	if not near_:      # вплотную кнопку пишет сама подсказка
		_key(c, head + Vector2(0, -4), g.time)
		var a := to.angle()
		var p: Vector2 = g.hero.pos + Vector2(0, -36) + Vector2.from_angle(a) * (64.0 + 6.0 * absf(sin(g.time * 7.0)))
		var side := Vector2.from_angle(a + PI / 2.0)
		var fwd := Vector2.from_angle(a)
		c.draw_colored_polygon(PackedVector2Array([p + fwd * 21.0, p + side * 15.0 - fwd * 9.0, p - side * 15.0 - fwd * 9.0]), Color("1c120c"))
		c.draw_colored_polygon(PackedVector2Array([p + fwd * 16.0, p + side * 10.0 - fwd * 6.0, p - side * 10.0 - fwd * 6.0]), Color("ff6a3c"))


static func draw(g, c: CanvasItem) -> void:
	var Face = load("res://counter.gd")
	var hidden: bool = not g.Yard.roofed.has(g.Yard.key(Vector2i((g.hero.pos / TS).floor()) - g.Yard.org(g)))
	for e in g.Shop.walkers:
		if e.gone or e.dead or not e.job.has("who"):      # сборщик податей ходит тут же, но он не покупатель
			continue
		if e.job.has("locked") and e.job.has("loot"):      # засов на воротах, пока вор внутри
			var at := door(g) + Vector2(0, -8)
			c.draw_rect(Rect2(at + Vector2(-34, -6), Vector2(68, 9)), Color("241a2b"))
			c.draw_rect(Rect2(at + Vector2(-32, -4), Vector2(64, 5)), Color("a8713c"))
			c.draw_rect(Rect2(at + Vector2(-7, -8), Vector2(14, 13)), Color("241a2b"))
			c.draw_rect(Rect2(at + Vector2(-5, -6), Vector2(10, 9)), Color("f0c050"))
		if hidden and g.Yard.roofed.has(g.Yard.key(Vector2i((e.pos / TS).floor()) - g.Yard.org(g))):
			continue             # под крышей, а хозяин на улице: не видно
		var j: Dictionary = e.job
		var head: Vector2 = e.pos + Vector2(0, -104)
		var it = j.get("loot", j.get("bought", j.get("good") if j["step"] in ["hold", "queue", "pay"] else null))
		if it != null:      # вещь в руках
			g.Wares.draw(g, c, it["id"], e.pos + Vector2(0, -44), 0.6)
		if j["step"] == "down":
			for k in 3:
				var a: float = g.time * 5.0 + k * TAU / 3.0
				c.draw_circle(e.pos + Vector2(cos(a) * 20.0, -70.0 + sin(a) * 6.0), 3.0, Color("ffe08a"))
		elif j.has("loot"):
			_hunt(g, c, e, head)
		elif j["who"] == "thief" and j["step"] == "eye":
			if g.hero.pos.distance_to(e.pos) >= REACH:
				_key(c, head + Vector2(0, -36), g.time)
			_bubble(c, head)
			c.draw_rect(Rect2(head + Vector2(-13, -6), Vector2(26, 11)), Color("2a1c16"))      # повязка, и глаза бегают
			for q in [-6.0, 6.0]:
				c.draw_circle(head + Vector2(q, 0), 3.6, Color.WHITE)
				c.draw_circle(head + Vector2(q + sin(j["t"] * 5.0) * 1.9, 0), 1.7, Color("2a1c16"))
		elif j.has("sign") and j["sign"] is float and g.time - float(j.get("sign_t", 0.0)) < 3.2:
			_bubble(c, head)
			Face.face(c, head, j["sign"], 0.72)
		elif j["step"] == "look":
			_bubble(c, head)
			for q in 3:
				c.draw_circle(head + Vector2(-7 + q * 7, 0), 2.6 if int(j["t"] * 4.0) % 3 == q else 1.8, Color("3a2416"))
		elif j["who"] == "rich" and j["step"] in ["in", "queue"]:
			_bubble(c, head)      # тугой кошель
			c.draw_circle(head + Vector2(0, 3), 8.5, Color("a8602a"))
			c.draw_rect(Rect2(head + Vector2(-5, -9), Vector2(10, 5)), Color("7a4420"))
			c.draw_circle(head + Vector2(0, 3), 4.0, Color("ffd34e"))
