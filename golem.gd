extends RefCounted
# Кирпичный голем подземелья. Лежит грудой у клада: шум будит его, крадущийся вор проходит мимо.
# Медленный: замах виден заранее, место удара показано на полу. Ударил — кулаки увязли, спина открыта.
# Держится на жарком кирпиче в спине. Из спящей груды вор вынимает его тихо, у вставшего — когда тот побит наполовину и увяз.
# Модель: tools/blender/golem.py. Шаги: heap, stir, rise, walk, wind, cut, stuck, up, jolt, back, sink, fall.
const TS := 48.0
const Pix := preload("res://pix.gd")
const Mob := preload("res://mob3d.gd")
const Smear := preload("res://smear.gd")
const Ride := preload("res://golem_ride.gd")
const CLAY := Color(1.12, 0.80, 0.54)
const IRON := Color(0.62, 0.66, 0.76)
const HEAT := Color("ff9a3a")
const RISE := 1.5
const WIND := 1.05                   # весь замах
const LOCK := 0.5                    # с этой секунды место удара не меняется: у вора ещё 0,55 с
const STUCK := 1.7                   # столько кулаки торчат в полу
const AHEAD := 68.0                  # удар перед собой: место и радиус
const WIDE := 78.0
const ROUND := 98.0                  # удар вокруг себя, если вор засиделся за спиной
const HARD := 2                      # сердец за удар
const PULL := 1.5                    # сколько вынимать кирпич


static func make(g, at: Vector2, floor_n: int, awake := true, home := Rect2()):
	var e = g._enemy("guard", at.x / TS, at.y / TS, [])
	e.armed = false
	e.gang = true
	e.robbed = true
	Mob.warm("golem")
	e.hp = mini(200, 30 + 9 * (floor_n / 3))
	e.face = PI * 0.5
	e.job = {"kind": "golem", "brain": think, "draw": draw, "low": low, "ward": ward, "end": end, "hear": hear, "step": "rise" if awake else "heap", "t": 0.0, "full": e.hp, "lv": floor_n,
		"big": true, "boss": false, "dir": Vector2.DOWN, "spot": at, "wide": WIDE, "hit": false, "behind": 0.0, "out": 0.0, "bed": at, "room": home, "loose": false, "raised": true, "hold": STUCK}
	var p: Dictionary = g._prop("hot_brick", at.x / TS, at.y / TS, [], false, "deco", {"label": "Жаркий кирпич", "value": 0, "good": "hot_brick", "time": PULL, "vanish": true})
	p["pos"] = at
	p["draw"] = func(_c, _p): pass          # виден на самом големе
	p["glow"] = func(): return [e.pos + Vector2(0, -60), 400.0, 1.0 + 0.10 * sin(g.time * 5.0), Color(1.0, 0.62, 0.28)] if e.job.get("tame", false) else [e.pos + Vector2(0, -60), 260.0, 0.75, Color(1.0, 0.6, 0.25)] if e.job.has("rider") else [_back(e) + Vector2(0, -30), 70.0 if e.job["step"] == "heap" else 110.0, 0.35 + 0.08 * sin(g.time * 3.0), Color(1.0, 0.55, 0.2)]
	e.job["brick"] = p
	_calm(e, awake)
	return e


# лежит у клада и спит
static func lay(g, at: Vector2, floor_n: int, room: Rect2i):
	return make(g, at * TS, floor_n, false, Rect2(Vector2(room.position) * TS, Vector2(room.size) * TS))


static func _calm(e, awake: bool) -> void:
	e.state = "chase" if awake else "patrol"
	e.alert = 1.0                            # и спящую груду не придушить со спины: любой удар её будит


static func _to(e, step: String) -> void:
	e.job["step"] = step
	e.job["t"] = 0.0


static func _back(e) -> Vector2:
	return e.pos if e.job["step"] in ["heap", "stir", "rise", "sink", "fall"] else e.pos - Vector2.from_angle(e.face) * 24.0


static func hear(g, e, at: Vector2, r: float) -> void:
	if e.job["step"] == "heap" and r >= 1.3 * TS and at.distance_to(e.pos) < r:
		wake(g, e)


static func wake(g, e) -> void:
	if e.job["step"] == "heap":
		_to(e, "stir")
		_calm(e, true)
		g._sfx("golem_stir", e.pos)
		g._float("Груда шевелится!", e.pos + Vector2(-80, -84), Color("ffb070"))


static func _dust(g, at: Vector2, n: int, v := 90.0) -> void:
	g.fx.ring_dust(at, n, v, Color(0.93, 0.78, 0.60, 0.72))


# ---------- повадки ----------

static func think(g, e, dt: float) -> void:
	var j: Dictionary = e.job
	var h = g.hero
	j["t"] += dt
	_loosen(g, e)
	var p: Dictionary = j["brick"]
	p["pos"] = _back(e)
	if j.has("rider"):
		Ride.think(g, e)                     # вор наверху: см. golem_ride.gd
		return
	p["kind"] = "loot" if j["step"] == "heap" or j["step"] == "stuck" and j["loose"] else "deco"
	p["time"] = PULL if j["step"] == "heap" else 0.7
	if p["taken"] and j["step"] != "fall":
		_undone(g, e)
		return
	if p["kind"] == "deco" and h.steal != null and h.steal.get("obj") == p:
		h.steal = null                       # не успел: выдернул кулаки
	_calm(e, not j["step"] in ["heap", "sink"])
	var to: Vector2 = h.pos - e.pos
	match j["step"]:
		"heap":
			if g.fx.rng.randf() < dt * 1.2:
				g.fx.embers(e.pos + Vector2(g.fx.r(-14, 14), -16), 1, HEAT, 12.0, 1.1, 40.0)
		"stir":
			if fmod(j["t"], 0.1) < dt:
				g.fx.stones(e.pos, 1, CLAY, 0.3, Vector2.ZERO, 0.6, "rock", 40.0)
			if j["t"] > 0.55:
				_to(e, "rise")
				g._sfx("golem_rise", e.pos)
				_dust(g, e.pos, 8)
		"rise":
			e.face = to.angle()
			if fmod(j["t"], 0.16) < dt:
				g._sfx("brick", e.pos, 0.0, 0.1)
				g.fx.puff(e.pos + Vector2(g.fx.r(-50, 50), g.fx.r(-60, 0)), Vector2(0, -20), 0.5, Color(0.93, 0.78, 0.60, 0.6), false)
			if j["t"] > RISE:
				_to(e, "walk")
				g.shake = maxf(g.shake, 0.3)
				g._sfx("golem_step", e.pos, 5.0)
				_dust(g, e.pos, 10, 160.0)
		"walk": _walk(g, e, dt, to)
		"wind":
			if j["t"] < LOCK and j["wide"] == WIDE:
				e.face = rotate_toward(e.face, to.angle(), 2.4 * dt)
				j["dir"] = Vector2.from_angle(e.face)
				j["spot"] = e.pos + (j["dir"] as Vector2) * AHEAD
			if j["t"] > WIND:
				_to(e, "cut")
				g._sfx("club", e.pos)
		"cut":
			if j["t"] > 0.08:
				_slam(g, e)
		"stuck":
			if j["loose"] and g.fx.rng.randf() < dt * 14.0:
				g.fx.embers(_back(e) + Vector2(0, -70), 1, HEAT, 50.0, 0.7, 60.0)
			if j["t"] > STUCK:
				_to(e, "up")
				g._sfx("golem_stir", e.pos, -5.0)
				g.fx.stones(j["spot"], 4, g.fx.ground(g, j["spot"]), 0.5, Vector2.ZERO, 2.0)
		"up":
			if j["t"] > 0.4:
				_to(e, "walk")
		"jolt":
			if j["t"] > 0.5:
				_to(e, "walk")
		"back": _home(g, e, dt, to)
		"sink":
			if j["t"] > 0.9:
				_to(e, "heap")
		"fall":
			if j.get("burst", false) and j["t"] > 0.3:
				Ride.burst(g, e)
			if j["t"] > 0.75:
				_gone(g, e)


static func _step(g, e, v: Vector2, dt: float) -> float:
	for o in g.enemies:
		if o != e and not o.dead:
			var d: Vector2 = e.pos - o.pos
			if d.length() < 46.0 and d.length() > 0.1:
				v += d.normalized() * 30.0
	var was: Vector2 = e.pos
	e.pos = g._slide(e.pos, v * dt, 13.0)
	e.moving = true
	var beat: float = fmod(e.t, 0.6)
	if beat < dt:                            # тяжёлая поступь: слышно, что идёт
		g._sfx("golem_step", e.pos, 0.0)
		g.fx.puff(e.pos + Vector2(g.fx.r(-22, 22), 0), Vector2(0, -10), 0.5, Color(0.93, 0.78, 0.60, 0.6), false)
	return e.pos.distance_to(was)


static func _walk(g, e, dt: float, to: Vector2) -> void:
	var j: Dictionary = e.job
	if g.hero.dead:
		return
	# вор ушёл из комнаты: возвращается к кладу и ложится
	var room: Rect2 = j["room"]
	j["out"] = float(j["out"]) + dt if room.size.x > 0.0 and not room.grow(20.0).has_point(g.hero.pos) else 0.0
	if float(j["out"]) > 1.0:
		j["lost"] = 0.0
		_to(e, "back")
		return
	e.face = rotate_toward(e.face, to.angle(), 1.9 * dt)
	var off := absf(angle_difference(e.face, to.angle()))
	j["behind"] = float(j["behind"]) + dt if off > 1.2 and to.length() < 96.0 else maxf(0.0, float(j["behind"]) - dt)
	if off < 1.3 and to.length() > 70.0:
		_step(g, e, Vector2.from_angle(e.face) * (64.0 + 4.0 * mini(int(j["lv"]) / 3, 3)), dt)
	if j["t"] < 0.35:
		return
	if float(j["behind"]) > 1.0:
		j["behind"] = 0.0
		j["wide"] = ROUND
		j["spot"] = e.pos
	elif to.length() < AHEAD + 52.0 and off < 0.5:
		j["wide"] = WIDE
		j["dir"] = Vector2.from_angle(e.face)
		j["spot"] = e.pos + (j["dir"] as Vector2) * AHEAD
	else:
		return
	_to(e, "wind")
	g._sfx("golem_draw", e.pos)


static func _slam(g, e) -> void:
	var j: Dictionary = e.job
	var h = g.hero
	var at: Vector2 = j["spot"]
	_to(e, "stuck")
	g.shake = maxf(g.shake, 0.8)
	g._sfx("golem_slam", at)
	g._impact(0.06)
	g.juice.bump(Vector2(0, 1), 8.0)
	g.fx.slam(g, at, true, 14)
	g.fx.stones(at, 5, CLAY, 0.7, Vector2.ZERO, 4.0)
	if h.pos.distance_to(at) < float(j["wide"]) and not g._rolled_away() and h.inv_t <= 0.0 and not h.dead:
		var was = g.lvl
		g._hurt_hero(HARD, e.pos)
		if g.lvl == was:      # упал замертво и очнулся у колодца: отброс туда не тянется
			h.kb = (h.pos - e.pos).normalized() * 460.0


# обратно к кладу. Дорогу загородили — ляжет там, где стоит
static func _home(g, e, dt: float, to: Vector2) -> void:
	var j: Dictionary = e.job
	if (j["room"] as Rect2).grow(-TS).has_point(g.hero.pos) and to.length() < 300.0 and not g.hero.sneaking:
		_to(e, "walk")
		return
	var way: Vector2 = (j["bed"] as Vector2) - e.pos
	e.face = rotate_toward(e.face, way.angle(), 3.0 * dt)
	if way.length() > 8.0 and _step(g, e, way.normalized() * 64.0, dt) < 0.4:
		j["lost"] = float(j["lost"]) + dt
	if way.length() <= 8.0 or float(j["lost"]) > 1.0:
		_to(e, "sink")
		g._sfx("golem_stir", e.pos)
		_dust(g, e.pos, 8)


# ---------- удары по нему ----------

static func ward(g, e) -> bool:
	var j: Dictionary = e.job
	match j["step"]:
		"fall", "sink", "ridden": return true
		"heap":
			wake(g, e)
			return false
	var from: Vector2 = g.hero.pos - e.pos
	var weak: bool = j["step"] in ["stir", "rise"] or absf(angle_difference(e.face, from.angle())) > 1.9
	if weak and not g.runes.deep:
		e.hp -= 2                            # по жаркому кирпичу и пока собирается
		g.fx.embers(_back(e) + Vector2(0, -66), 8, HEAT, 170.0, 0.5, 40.0)
		if not j.get("told", false):
			j["told"] = true
			g._float("По жару!", e.pos + Vector2(-36, -176), Color("ffc46a"))
	g.fx.stones(e.pos, 3 if weak else 2, CLAY, 0.6, -from.normalized() * 0.5, 2.0, "rock", 20.0)
	_loosen(g, e)
	return false


static func _loosen(g, e) -> void:
	var j: Dictionary = e.job
	if not j["loose"] and e.hp * 2 <= int(j["full"]) + 2:
		j["loose"] = true
		g._float("Кирпич расшатан!", e.pos + Vector2(-84, -200), Color("ffe08a"))
		g.fx.embers(_back(e) + Vector2(0, -70), 22, HEAT, 230.0, 0.9, 70.0)
		if j["step"] in ["walk", "up"]:
			_to(e, "jolt")


# убит в бою: жаркий кирпич остаётся в обломках
static func end(g, e) -> void:
	if e.hp > 0:
		wake(g, e)                           # подкрались сзади: груду не придушить
		return
	if e.job["step"] != "fall":
		_fall(g, e)


static func _fall(g, e) -> void:
	e.hp = 0
	e.kb = Vector2.ZERO
	_to(e, "fall")
	g._sfx("golem_fall", e.pos)
	g.shake = maxf(g.shake, 0.5)


# вор вынул кирпич: держаться больше не на чем
static func _undone(g, e) -> void:
	var quiet: bool = e.job["step"] == "heap"
	g._float("Тихо!" if quiet else "Рассыпался!", e.pos + Vector2(-40, -110), Color("7ee0ff") if quiet else Color("ffe08a"))
	if quiet:
		g._sfx("golem_pull", e.pos)
		_gone(g, e)
	else:
		_fall(g, e)


static func _gone(g, e) -> void:
	if e.dead:
		return
	var p: Dictionary = e.job["brick"]
	e.dead = true
	e.gone = true
	e.state = "dead"
	g.stat["kills"] += 1
	g.runes.slain(g, e)
	# груда так и лежит, только остывшая
	var bed: Vector2 = e.pos
	g._prop("cold_heap", bed.x / TS, bed.y / TS, [], false, "deco", {"draw": func(c, _q): _cold(c, bed)})["pos"] = bed
	g.fx.stones(e.pos, 12, CLAY, 0.6, Vector2.ZERO, 8.0, "rock", 44.0)
	g.fx.stones(e.pos, 5, IRON, 0.6, Vector2.ZERO, 8.0, "rock", 34.0)
	_dust(g, e.pos, 12, 130.0)
	g._sfx("thud", e.pos, -4.0)
	g.deep._coins(g, e.pos, 10 + 2 * int(e.job["lv"]))
	if p["taken"]:
		return
	# остыл в обломках: подбирай
	p["kind"] = "loot"
	p["time"] = 0.4
	p["pos"] = e.pos + Vector2(0, 8)
	p["glow"] = func(): return [p["pos"] + Vector2(0, -8), 60.0, 0.0 if p["taken"] else 0.35, Color(1.0, 0.55, 0.2)]
	p["draw"] = func(c, q):
		if not q["taken"]:
			c.draw_circle(q["pos"] + Vector2(0, -6), 20.0, Color(1.0, 0.6, 0.2, 0.14 + 0.08 * sin(g.time * 5.0)))
			Pix.spr(c, "hot_brick", q["pos"], 3)


# ---------- рисование ----------

static func low(g, e) -> void:
	var j: Dictionary = e.job
	if g.net.deep.friend_rides(e):
		g.net.as_ghost(g, func(): Ride.low(g, e))
	elif j.has("rider"):
		Ride.low(g, e)
	if not j["step"] in ["wind", "cut"]:
		return
	var c: CanvasItem = g.world
	var r: float = j["wide"]
	var at: Vector2 = j["spot"]
	c.draw_circle(at, r, Color(1.0, 0.24, 0.14, 0.26))
	c.draw_circle(at, r * (clampf(j["t"] / WIND, 0.0, 1.0) if j["step"] == "wind" else 1.0), Color(1.0, 0.22, 0.12, 0.42))
	c.draw_arc(at, r, 0.0, TAU, 40, Color("ff8a5a"), 4.0)


static func pose(e) -> Array:
	var j: Dictionary = e.job
	var t: float = j["t"]
	match j["step"]:
		"heap": return ["heap", 0]
		"stir": return ["heap", int(t * 22.0)]
		"rise": return ["rise", int(t / RISE * 14.0)]
		"wind": return ["slam", mini(7, int(t / 0.55 * 8.0))]      # вскинул руки и держит
		"cut": return ["slam", 8]
		"stuck": return ["slam", 9] if t < 0.3 else ["stuck", int(t * 8.0) % 6]
		"up": return ["slam", 11 + int(t / 0.4 * 4.0)]
		"jolt": return ["hurt", int(t / 0.5 * 3.0)]
		"sink": return ["fall", int(t / 0.9 * 12.0)]
		"fall": return ["fall", int(t / 0.75 * 12.0)]
	return ["walk", int(e.t * 10.0) % 12] if e.moving else ["idle", int(e.t * 7.0) % 8]


static func _cold(c: CanvasItem, at: Vector2) -> void:
	Pix.shadow(c, at + Vector2(0, -3), 46.0, 0.5)
	if not Mob.draw(c, "golem", "cold", 0, at, Vector2.DOWN, Color.WHITE, false):
		c.draw_rect(Rect2(at + Vector2(-44, -26), Vector2(88, 26)), Color("b07a4a"))


static func draw(g, e) -> void:
	var c: CanvasItem = g.world
	var j: Dictionary = e.job
	if j.has("rider") and Ride.on(g.hero) and g.hero.ride["golem"] == e:
		Ride.draw(g, e)
		return
	if g.net.deep.friend_rides(e):
		g.net.as_ghost(g, func(): Ride.draw(g, e))
		return
	var at: Vector2 = e.pos
	if e.flash > 0.0 or j["step"] == "wind" and j["t"] > 0.55:
		at.x += roundf(sin(g.time * 50.0) * (3.0 if e.flash > 0.0 else 2.0))
	var tint := Color(1.6, 1.45, 1.4) if e.flash > 0.0 else Color.WHITE
	Pix.shadow(c, e.pos + Vector2(0, -3), 46.0, 0.5)
	var p := pose(e)
	if not Mob.draw(c, "golem", p[0], p[1], at, Vector2.from_angle(e.face), tint, false):
		# прежний вид (F2): столб кладки
		var tall := 26.0 if p[0] == "heap" else 120.0
		c.draw_rect(Rect2(at + Vector2(-44, -tall), Vector2(88, tall)), Color("b07a4a"))
		c.draw_rect(Rect2(at + Vector2(-44, -tall), Vector2(88, 10)), Color("5f6672"))
		c.draw_rect(Rect2(at + Vector2(-9, -tall * 0.6), Vector2(18, 12)), HEAT)
	elif j["step"] in ["cut", "stuck"]:
		Smear.baked(c, "golem", "slam", j["t"] + (0.08 if j["step"] == "stuck" else 0.0), at, Vector2.from_angle(e.face))
	if e.hp < int(j["full"]) and e.hp > 0 and j["step"] != "heap":
		var w := 56.0
		c.draw_rect(Rect2(e.pos + Vector2(-w * 0.5 - 1, -179), Vector2(w + 2, 7)), Color("140c14"))
		c.draw_rect(Rect2(e.pos + Vector2(-w * 0.5, -178), Vector2(w * float(e.hp) / float(j["full"]), 5)), Color("ffb04a") if j["loose"] else Color("e0503a"))
