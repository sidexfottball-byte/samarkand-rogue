extends RefCounted
# Горсть монет: Z. На свадьбах в толпу бросают монеты. Вор делает то же посреди погони:
# народ с криком сбегается, подбирает, и стража вязнет в толпе и теряет вора из виду.
# Нужны люди рядом: ночью или в пустом переулке бросать незачем, игра не возьмёт за это монет.
# Собака пробежит между ног, стрелы толпа не держит. Кучка друга по сети держит стражу так же (net_acts.gd, net_life.gd).
const Pix := preload("res://pix.gd")
const TS := 48.0
const COST := 10
const REACH := 640.0          # с такого расстояния услышат звон
const FEW := 3                # меньше людей дорогу не перекроют
const MOST := 7               # столько же людей помещается в письмо другу
const COINS := 18
const NEAR := 90.0            # ближе и дальше этого не бросить
const FAR := 240.0
const CROWD := 112.0          # в таком круге от монет стража вязнет
const MUD := 0.1              # во столько раз медленнее идёт
const PICK := 1.5            # нагнулся, поднял, выпрямился
const RUN := 175.0
const FLY := 0.5
const CRIES := ["Монеты!", "Деньги на дороге!", "И мне!", "Моя, моя!", "Сюда, сюда!", "Кто бросил?"]
const JAMS := ["С дороги!", "Разойдись!", "Пропустите стражу!", "Куда вы лезете?!", "Да расступитесь же!"]
static var heaps: Array = []
static var toss := 0.0        # рука вора в замахе
static var wait := 0.0


static func fresh() -> void:
	heaps = []
	toss = 0.0
	wait = 0.0


# ---------- бросок ----------

static func _free(g, e) -> bool:
	return e.type == "citizen" and not e.dead and e.stun <= 0.0 and not e.gone and e.job.is_empty() and e.state in ["walk", "idle", "listen", "shop"]


static func _who(g, at: Vector2) -> Array:
	var out: Array = g.enemies.filter(func(e): return _free(g, e) and e.pos.distance_to(at) < REACH)
	out.sort_custom(func(a, b): return a.pos.distance_squared_to(at) < b.pos.distance_squared_to(at))
	return out.filter(func(e): return (g.lvl.path(e.pos, at) as Array).size() in range(1, 24)).slice(0, MOST)


static func _open(g, at: Vector2) -> bool:
	var t: Vector2i = g.lvl.tile_of(at)
	return g.lvl.is_floor(t.x, t.y) and not g.lvl.astar.is_point_solid(t)


# куда упадёт горсть: к курсору, но не за стену и не на прилавок
static func _land(g) -> Vector2:
	var h = g.hero
	var to: Vector2 = (g.inp["aim"] as Vector2) - h.pos
	var dir := to.normalized() if to.length() > 1.0 else Vector2.from_angle(h.face)
	var far := clampf(to.length(), NEAR, FAR)
	var at: Vector2 = h.pos
	var good: Vector2 = h.pos
	while far > 0.0:
		var next := at + dir * minf(12.0, far)
		var t: Vector2i = g.lvl.tile_of(next)
		if not g.lvl.is_floor(t.x, t.y):
			break
		at = next
		far -= 12.0
		if _open(g, at):
			good = at
	return good


static func input(g) -> void:
	if not g.inp.get("sochki", false) or g.town == null and g.school.id() != "coins" or g.houses.on or wait > 0.0:
		return
	var h = g.hero
	if h.dead or h.hide != null or h.trade != null or h.sell != null or h.pick != null or h.faint_t > 0.0 or h.roll_t > 0.0 or h.cover_t > 0.0 or h.ride != null or g.hero_drag != null:
		return
	if g.streets.event_time > 0.0 and h.pos.distance_to(g.streets.event_pos) < 80.0:
		return                  # Z здесь ответ путнику
	throw(g)


static func throw(g) -> bool:
	var h = g.hero
	if h.coins < COST:
		g._say("Горсть это %d монет, а у тебя с собой %d." % [COST, h.coins], 3.0)
		return false
	var at := _land(g)
	var folk := _who(g, at)
	if folk.size() < FEW:
		g._say("Народу рядом мало, подбирать некому. Бросай там, где толпа." if g._clock_is_day() else "Ночью на улице некому сбежаться.", 3.0)
		return false
	g._pay(COST)
	h.steal = null
	wait = 1.2
	toss = 0.4
	h.face = (at - h.pos).angle()
	var q := _heap(g, at, true)
	for k in folk.size():
		var e = folk[k]
		if e.shop != null:
			if e.shop["m"].customer == e:
				e.shop["m"].customer = null
			e.shop = null
		e.cyc = 0.15 + k * 0.12          # не все разом: кто-то услышал раньше
		e.alert = 0.0
		e.notice = 0.0
		e.job["run"] = _run
		e.job["heap"] = q
		q["crew"].append(e)
	g._float("Горсть монет", h.pos + Vector2(-56, -110), Color("f4d03f"))
	g._noise(at, 4.0, false)
	_tell(g)
	return true


# друг вышел на улицу, а кучка ещё лежит: расскажем и о ней
static func _tell(g) -> void:
	for q in heaps:
		if q["mine"] and not q.has("told") and g.net.seen_by(g) and g.net.ghost.pos.distance_to(g.hero.pos) < g.net.acts.FAR:
			q["told"] = true
			g.net.acts.tell(g, "sochki", "", q["pos"])


# монеты летят из ладони, прыгают и ложатся. У друга лягут туда же: место решает случай из самой точки
static func _heap(g, at: Vector2, mine: bool) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = hash(Vector2i(at.round()))
	var from: Vector2 = g.hero.pos + Vector2(0, -52)
	var q := {"pos": at, "t": 0.0, "mine": mine, "coins": [], "crew": [], "cry": 0.2, "jam": 0.0, "idle": 0.0, "slip": 0.0}
	for k in COINS:
		var to := at
		for tries in 6:
			var p := at + Vector2.from_angle(k * 2.4 + r.randf()) * Vector2(1.0, 0.62) * (18.0 + 74.0 * sqrt((k + 0.5) / COINS))
			if _open(g, p):
				to = p
				break
		q["coins"].append({"from": from, "to": to, "wait": r.randf() * 0.16, "high": r.randf_range(46.0, 90.0), "spin": r.randf() * 6.0, "taken": false, "by": null, "rang": false})
	heaps.append(q)
	var p: Dictionary = g._prop("sochki", 0.0, 0.0, [], false, "deco", {"pos": at + Vector2(0, -44)})
	p["draw"] = func(c, _p): _draw(g, c, q)
	q["prop"] = p
	g._sfx("coins", at, 2.0)
	return q


static func friend(g, at: Vector2) -> void:
	if heaps.size() < 6:
		_heap(g, at, false)


# ---------- народ ----------

static func _coin_for(q: Dictionary, e) -> Dictionary:
	var best := {}
	for c in q["coins"]:
		if c["taken"] or c["by"] != null and not is_same(c["by"], e):
			continue
		if best.is_empty() or c["to"].distance_to(e.pos) < best["to"].distance_to(e.pos):
			best = c
	return best


static func _run(g, e, dt: float) -> void:
	var q: Dictionary = e.job["heap"]
	e.cyc -= dt
	if e.cyc > 0.0:                     # обернулся на звон
		e.state = "idle"
		e.face = lerp_angle(e.face, (q["pos"] - e.pos).angle(), minf(1.0, dt * 12.0))
		return
	if not e.job.has("ran"):
		e.job["ran"] = 0.0
		e.jump = 0.45
	e.job["ran"] += dt
	var c: Dictionary = e.job.get("coin", {})
	if e.state != "grab" and (c.is_empty() or c["taken"]):
		c = _coin_for(q, e)
		if c.is_empty() or e.job["ran"] > 14.0:
			_done(g, e, q)
			return
		c["by"] = e
		e.job["coin"] = c
	if e.state == "grab":
		e.anim = "steal"
		e.job["bend"] -= dt
		if e.job["bend"] <= PICK * 0.4 and not c["taken"]:
			_took(g, c)
		if e.job["bend"] <= 0.0:
			e.state = "flee"
			e.job.erase("coin")
		return
	e.state = "flee"                    # бежит, а не идёт
	var goal: Vector2 = c["to"] + Vector2(0, 14)
	if e.pos.distance_to(goal) < 24.0 or g._follow(e, goal, RUN if q["pos"].distance_to(e.pos) > CROWD else 95.0, dt):
		e.moving = false
		e.state = "grab"
		e.job["bend"] = PICK * randf_range(0.85, 1.25)
		e.face = (c["to"] - e.pos + Vector2(0, 8)).angle()


static func _took(g, c: Dictionary) -> void:
	c["taken"] = true
	g._sfx("coin", c["to"], -9.0, 0.12)
	g._fx_burst(c["to"] + Vector2(0, -6), 3, Color("ffe08a"), 60.0, 0.3)


static func _done(g, e, q: Dictionary) -> void:
	for k in ["run", "heap", "coin", "bend", "ran"]:
		e.job.erase(k)
	q["crew"].erase(e)
	e.state = "idle"
	e.anim = ""
	e.cyc = randf_range(1.0, 2.5)
	if randf() < 0.45:
		_word(g, ["Рахмат!", "Вот повезло!", "На лепёшку хватит!", "А больше нет?"][randi() % 4], e.pos + Vector2(-50, -100), Color("cfe8ff"))


static func _word(g, line: String, at: Vector2, col: Color) -> void:
	g._float("«%s»" % line, at, col)
	g.net.life.words(g, "«%s»" % line, at, col)


# кто сейчас у монет: свои люди или те, кого показывает друг
static func here(g, q: Dictionary) -> int:
	var n := 0
	if q["mine"]:
		for e in q["crew"]:
			if not e.dead and e.stun <= 0.0 and e.pos.distance_to(q["pos"]) < CROWD:
				n += 1
	else:
		for p in g.net.life.cast:
			if g.net.life.at(p).distance_to(q["pos"]) < CROWD:
				n += 1
	return n


static func crew() -> Array:
	var out := []
	for q in heaps:
		out.append_array(q["crew"])
	return out


# ---------- стража ----------

# множитель шага: стражник влез в толпу
static func mud(g, e) -> float:
	if heaps.is_empty() or g._is_civ(e) or e.type == "hound" or e.boss != "":
		return 1.0
	for q in heaps:
		if e.pos.distance_to(q["pos"]) < CROWD and here(g, q) >= FEW:
			if q["jam"] <= 0.0:
				q["jam"] = 1.7
				_word(g, JAMS[randi() % JAMS.size()], e.pos + Vector2(-70, -104), Color("ffb08a"))
				g._sfx("shout", e.pos, -6.0, 0.1)
			return MUD
	return 1.0


# толпа между стражником и вором: за спинами не видно
static func hides(g, a: Vector2, b: Vector2) -> bool:
	for q in heaps:
		var o: Vector2 = q["pos"]
		if a.distance_to(o) > 40.0 and b.distance_to(o) > 60.0 and Geometry2D.get_closest_point_to_segment(o, a, b).distance_to(o) < 74.0 and here(g, q) >= FEW:
			return true
	return false


# ---------- каждый кадр ----------

static func tick(g, dt: float) -> void:
	_tell(g)
	toss = maxf(0.0, toss - dt)
	wait = maxf(0.0, wait - dt)
	for k in range(heaps.size() - 1, -1, -1):
		var q: Dictionary = heaps[k]
		q["t"] += dt
		q["jam"] -= dt
		q["cry"] -= dt
		for c in q["coins"]:
			if not c["rang"] and q["t"] > c["wait"] + FLY:
				c["rang"] = true
				if q["coins"].find(c) % 5 == 0:
					g._sfx("coin", c["to"], -8.0, 0.2)
		q["crew"] = q["crew"].filter(func(e): return not e.dead and not e.gone and e.job.has("heap"))
		if q["mine"]:
			if q["cry"] <= 0.0 and q["t"] < 5.0 and not q["crew"].is_empty():
				q["cry"] = randf_range(0.5, 0.9)
				var e = q["crew"][randi() % q["crew"].size()]
				_word(g, CRIES[0] if q["t"] < 0.6 else CRIES[randi() % CRIES.size()], e.pos + Vector2(-40, -100), Color("ffe08a"))
		else:                             # друг: монету забирает тот, кто над ней нагнулся
			q["slip"] -= dt
			if q["slip"] <= 0.0 and q["t"] > 1.0:
				for p in g.net.life.cast:
					var c := _coin_for(q, {"pos": g.net.life.at(p)}) if p["anim"] == "steal" else {}
					if not c.is_empty() and c["to"].distance_to(g.net.life.at(p)) < 40.0:
						_took(g, c)
						q["slip"] = 0.2
						break
		q["idle"] = q["idle"] + dt if here(g, q) == 0 and q["crew"].is_empty() else 0.0
		if q["idle"] > 2.5 or q["t"] > 25.0:
			for e in q["crew"].duplicate():
				_done(g, e, q)
			q["prop"]["taken"] = true
			heaps.remove_at(k)


# монета: ребро, лицо, блик. s — вид в полёте
static func _draw(g, c: CanvasItem, q: Dictionary) -> void:
	for m in q["coins"]:
		if m["taken"]:
			continue
		var u: float = clampf((q["t"] - m["wait"]) / FLY, 0.0, 1.0)
		if u <= 0.0:
			continue
		var at: Vector2 = (m["from"] as Vector2).lerp(m["to"], u)
		var up: float = sin(u * PI) * m["high"]
		var hop: float = clampf((q["t"] - m["wait"] - FLY) / 0.28, 0.0, 1.0)
		if u >= 1.0:
			up = sin(hop * PI) * 12.0
		at = (at + Vector2(0, -up) if u >= 1.0 else at + Vector2(0, -up)).round()
		if u >= 1.0:
			c.draw_rect(Rect2((m["to"] as Vector2).round() + Vector2(-5, 1), Vector2(10, 3)), Color(0.05, 0.03, 0.08, 0.35))
		var turn: float = absf(cos(q["t"] * 16.0 + m["spin"])) if hop < 1.0 else 1.0
		var w := maxf(1.5, roundf(6.0 * turn / 1.5) * 1.5)
		var hh := 6.0 if hop < 1.0 else 4.5
		# круглая: три полосы, темнее к краю
		for ink: Array in [[1.5, Color("4a2a14")], [0.0, Color("d8942a")]]:
			var k: float = ink[0]
			c.draw_rect(Rect2(at + Vector2(-w - k, -hh + 1.5 - k * 0.5), Vector2((w + k) * 2, (hh - 1.5) * 2 + k)), ink[1])
			c.draw_rect(Rect2(at + Vector2(-maxf(0.75, w - 1.5) - k * 0.5, -hh - k), Vector2(maxf(1.5, w * 2 - 3) + k, (hh + k) * 2)), ink[1])
		if w > 3.0:
			c.draw_rect(Rect2(at + Vector2(-w + 1.5, -hh + 1.5), Vector2(w * 2 - 3, hh * 2 - 3)), Color("f6c544"))
			c.draw_rect(Rect2(at + Vector2(-w + 1.5, -hh), Vector2(w * 2 - 4.5, 1.5)), Color("fff0a8"))
			c.draw_rect(Rect2(at + Vector2(-0.75, -1.5), Vector2(1.5, 3)), Color("b87420"))
		if fmod(g.time * 1.3 + m["spin"], 2.2) < 0.16 and hop >= 1.0:      # блик
			c.draw_rect(Rect2(at + Vector2(-0.75, -7.5), Vector2(1.5, 12)), Color("fff6c8"))
			c.draw_rect(Rect2(at + Vector2(-6, -2.25), Vector2(12, 1.5)), Color("fff6c8"))
