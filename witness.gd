extends RefCounted
# Закон на улицах. Пока вор ничего не сделал, стража его не трогает ни днём, ни ночью.
# Кража, взлом и удар по человеку на глазах — преступление. О нём знает только тот, кто видел.
# Прохожий бежит к ближайшему стражнику, торговец набирает воздух и кричит, стражник зовёт своих.
# Успел убрать свидетеля раньше — остальные не узнают ничего.
const BREATH := 1.6          # столько торговец собирается с криком
const CALL := 1.5            # через столько погнавшийся стражник зовёт соседей
const RUN := 158.0           # бег свидетеля: вор его догонит
const GIVE_UP := 30.0        # дольше стражу не ищут
const FRESH := 1.5           # столько удар ещё «на глазах»

static var know := {}        # кто из стражи знает вора: id -> стражник
static var cries := []       # ещё не крикнули: {e, t, tiles, guard}
static var runs := {}        # бегут к страже: id -> {e, at, t, say}
static var deed_t := 0.0
static var warn_t := 0.0


static func fresh() -> void:
	know = {}
	cries = []
	runs = {}
	deed_t = 0.0
	warn_t = 0.0


# закон действует в городе; в подземелье, в домах и на уроке свои правила
static func law(g) -> bool:
	return g.town != null


static func _guard(g, e) -> bool:
	return not e.dead and not e.gang and not e.straw and e.type != "hound" and not g._is_civ(e) and not e.job.has("brain")


static func aware(g, e) -> bool:
	return know.has(e.get_instance_id()) or g.wanted and know.is_empty()


# вор прямо сейчас делает то, за что хватают
static func deed(g) -> bool:
	if not law(g):
		return g._crime_now()
	var h = g.hero
	if h.pick != null or deed_t > 0.0:
		return true
	if h.steal == null:
		return false
	var o = h.steal.get("obj")
	if o is Dictionary and (o.get("kind", "") in ["drop", "heart", "letter"] or o.has("bag_item") or o.get("label", "") == "Свои монеты"):
		return false      # своё и оброненное поднимать можно
	return true


# вор ударил человека. Разбойники, псы и дэвы не в счёт
static func hit(g, e) -> void:
	if not law(g) or e.gang or e.type == "hound" or e.job.has("brain") or e.pos.distance_to(g.hero.pos) > 520.0:
		return
	deed_t = FRESH


static func learn(g, e) -> void:
	if law(g) and _guard(g, e):
		know[e.get_instance_id()] = e


# погнавшийся стражник позовёт соседей, если останется жив
static func shout(e) -> void:
	_cry(e, CALL, 7.0, true)


static func _cry(e, t: float, tiles: float, guard: bool) -> void:
	for c in cries:
		if c["e"] == e:
			return
	cries.append({"e": e, "t": t, "tiles": tiles, "guard": guard})


# свидетель решил рассказать
static func tell(g, e, tiles: float) -> void:
	if e.dead or runs.has(e.get_instance_id()):
		return
	if e.type != "citizen" or e.job.has("run") or e.job.has("hand") or e.job.has("brain"):
		_cry(e, BREATH, tiles, false)
		return
	if e.shop != null:
		if e.shop["m"] != null and e.shop["m"].customer == e:
			e.shop["m"].customer = null
		e.shop = null
	e.state = "flee"
	e.cyc = 2.5
	e.jump = 0.45
	runs[e.get_instance_id()] = {"e": e, "at": g.hero.pos, "t": GIVE_UP, "say": 1.4}
	g._float("Вор! Позову стражу!", e.pos + Vector2(-80, -100), Color("ff6a5a"))
	g._say("Свидетель бежит к страже. Догони его!", 2.5)


static func _nearest(g, at: Vector2):
	var best = null
	var gap: float = 40.0 * g.TS
	for o in g.enemies:
		if _guard(g, o) and o.stun <= 0.0 and o.pos.distance_to(at) < gap:
			gap = o.pos.distance_to(at)
			best = o
	return best


# шаг бегущего свидетеля; true — он занят этим
static func run(g, e, dt: float) -> bool:
	var id: int = e.get_instance_id()
	if not runs.has(id):
		return false
	var r: Dictionary = runs[id]
	r["say"] -= dt
	if r["say"] <= 0.0:
		r["say"] = 1.8
		g._float("Стража!", e.pos + Vector2(-34, -100), Color("ff6a5a"))
	var cop = _nearest(g, e.pos)
	if cop == null:
		var away: Vector2 = (e.pos - g.hero.pos).normalized()
		var np: Vector2 = g._slide(e.pos, away * 130.0 * dt, 13.0)
		e.moving = e.pos.distance_to(np) > 0.05
		e.pos = np
		e.face = away.angle()
		return true
	var gap: float = e.pos.distance_to(cop.pos)
	if gap > 90.0 and not (gap < 230.0 and g._los(e.pos, cop.pos)):
		g._follow(e, cop.pos, RUN, dt)
		return true
	runs.erase(id)
	e.state = "flee"
	e.cyc = 1.5
	g.stat["caught"] += 1
	g.streets.report_crime(g)
	g._float("Там вор!", e.pos + Vector2(-40, -100), Color("ff6a5a"))
	g._say("Свидетель добежал: стража ищет тебя!", 3.0)
	for o in g.enemies:
		if _guard(g, o) and o.pos.distance_to(cop.pos) < 8.0 * g.TS and o.state != "chase":
			g._set_chase(o)
			o.last_seen = r["at"]      # бегут туда, где видели вора, а не прямо к нему
	return true


# чужим сюда нельзя: стражник прогоняет и идёт следом, но не бьёт. true — занят вором
static func shoo(g, e, see: float, dt: float) -> bool:
	if see <= 0.0 or not g._trespass():
		return false
	e.alert = clampf(e.alert + dt * 0.5, 0.35, 0.7)
	e.state = "suspicious"
	e.look_t = 0.0
	e.last_seen = g.hero.pos
	e.face = lerp_angle(e.face, (g.hero.pos - e.pos).angle(), minf(1.0, dt * 5.0))
	if e.pos.distance_to(g.hero.pos) > 110.0:
		g._follow(e, g.hero.pos, 85.0, dt)
	if warn_t <= 0.0:
		warn_t = 5.0
		g._float("Сюда нельзя, уходи!", e.pos + Vector2(-80, -100), Color("ffd08a"))
	return true


# человек убит: что он знал, ушло с ним
static func killed(g, e) -> void:
	if not law(g):
		return
	hit(g, e)
	var id: int = e.get_instance_id()
	var n := cries.size()
	cries = cries.filter(func(c): return c["e"] != e)
	var knew: bool = know.has(id) or runs.has(id) or cries.size() < n
	know.erase(id)
	runs.erase(id)
	if knew and know.is_empty() and runs.is_empty() and cries.is_empty():
		g.wanted = false
		g.wanted_t = 0.0
		g.chase_time = 0.0
		g._say("Рассказать больше некому: стража ничего не знает.", 3.0)


static func update(g, dt: float) -> void:
	if not law(g):
		return
	deed_t = maxf(0.0, deed_t - dt)
	warn_t = maxf(0.0, warn_t - dt)
	var hunt := false
	for e in g.enemies:
		if e.state == "chase" and not e.far and _guard(g, e):
			know[e.get_instance_id()] = e
			hunt = true
	if not g.wanted and not hunt:
		know = {}
	for id in runs.keys():
		runs[id]["t"] -= dt
		if runs[id]["e"].dead or runs[id]["t"] <= 0.0:
			runs.erase(id)
	var ready := []
	for c in cries:
		if c["e"].stun <= 0.0:
			c["t"] -= dt
			if c["t"] <= 0.0:
				ready.append(c)
	if ready.is_empty():
		return
	cries = cries.filter(func(c): return not c in ready)
	for c in ready:
		var e = c["e"]
		if e.dead or g.hero.dead:
			continue
		if not c["guard"]:
			g._sfx("thief", e.pos, 0.0)
			g._float("Стража! Сюда!", e.pos + Vector2(-60, -110), Color("ff6a5a"))
			g._alarm(e.pos, c["tiles"])
			continue
		if e.state != "chase":
			continue
		var called := false
		for o in g.enemies:
			if o != e and _guard(g, o) and o.state in ["patrol", "look", "suspicious", "investigate"] and o.pos.distance_to(e.pos) < c["tiles"] * g.TS:
				learn(g, o)
				o.state = "investigate"
				o.noise_pos = g.hero.pos
				o.alert = maxf(o.alert, 0.5)
				o.look_t = 0.0
				o.path_goal = Vector2i(-1, -1)
				called = true
		if called:
			g._float("Ко мне! Держи вора!", e.pos + Vector2(-80, -110), Color("ff6a5a"))
