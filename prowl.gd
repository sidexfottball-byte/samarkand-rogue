extends RefCounted
# Глубокая ночь, с полуночи до пяти: мобы другие и злее.
# Стража видит дальше, бежит быстрее и бьёт раньше, глаза у неё красные. На старом кладбище лежат кости и встают,
# если пройти близко и громко. В кишлаке бродит телёнок дэва, в трущобах шайка больше. Джинн из кувшина ночью не синий,
# а красный: это ифрит (jinn.gd). К рассвету всё кончается.
const TS := 48.0
const Foes := preload("res://deep_foes.gd")
const Fest := preload("res://fest.gd")
const FROM := 944.0              # полночь по часам игры
const TILL := 1176.0             # пять утра
const FAST := 1.14
const KEEN := 1.12
const QUICK := 0.8               # замах короче
const TIRED := 560.0             # дальше от вора кости ложатся обратно
const PLAN := {"oldgrave": ["bones", 3], "village": ["calf", 1], "slums": ["thug", 2]}

static var off := false          # проверки старого боя идут без злой ночи
static var night := -1           # ночь, про которую вор уже слышал
static var risen := {}           # где в эту ночь уже вылезли
static var tick := 0.0


static func deep(g) -> bool:
	return not off and g.town != null and g.clock > FROM and g.clock < TILL and g.lvl.key != "deep"


static func fierce(e) -> bool:
	return e.job.has("fierce")


static func update(g, dt: float) -> void:
	tick -= dt
	if tick > 0.0:
		return
	tick = 0.4
	var now: bool = deep(g) and not g.Chapter.calm(g)      # ночные напасти ждут конца обучения
	for e in g.enemies:
		if e.dead or g._is_civ(e) or e.straw or e.job.has("brain") or e.job.has("draw"):
			continue
		if now and not fierce(e):
			e.job["fierce"] = true
			e.hp += 1
		elif not now and fierce(e):
			e.job.erase("fierce")
	if not now:
		return
	if night != g.day_n:
		night = g.day_n
		risen = {}
		g._say("Полночь. Стража злее, и не только стража.", 5.0)
	var id: String = g.lvl.key
	if PLAN.has(id) and not risen.has(id) and not g.net.there and not g.houses.on:
		risen[id] = true
		for k in int(PLAN[id][1]) + g.Wash.lure(g):
			_rise(g, PLAN[id][0])


# место в этом куске города: не на глазах и не вплотную
static func _where(g) -> Vector2:
	var box: Rect2 = g.town.area(g.town.cells[g.town.now])
	for k in 300:
		var at := Vector2(randf_range(box.position.x, box.end.x), randf_range(box.position.y, box.end.y))
		var t: Vector2i = g.town.tile_of(at)
		var d: float = at.distance_to(g.hero.pos)
		if d < 330.0 or d > 1300.0 or not g.town.is_floor(t.x, t.y) or g.town.astar.is_point_solid(t) or g.town.closed.has(g.lvl.room_name_at(t.x, t.y)):
			continue
		if g._blocked(at, 26.0) or g._prop_pen(at, 24.0) > 0.0 or not g.air.outside(g, at) or g.town.path(at, g.hero.pos).size() < 2:
			continue
		return at
	return Vector2.INF


static func _rise(g, kind: String) -> void:
	var at := _where(g)
	if at == Vector2.INF:
		return
	spawn(g, kind, at)


static func spawn(g, kind: String, at: Vector2):
	var was: Vector2 = g.build_off
	g.build_off = Vector2.ZERO
	var e = Foes.make(g, kind, at, 1)
	g.build_off = was
	e.state = "patrol"
	e.alert = 0.0
	if kind == "thug":
		e.job["fierce"] = true
		e.hp += 1
		e.job["prowl"] = "thug"
		return e
	e.job["prowl"] = kind
	e.job["brain"] = brain
	e.job["home"] = at
	if kind == "bones":
		e.job["step"] = "bones"
		e.job["t"] = 0.0
		e.job["idle"] = true
	else:
		e.job["idle"] = true
		e.job["mercy"] = g.difficulty != "shadow"
	return e


static func brain(g, e, dt: float) -> void:
	var j: Dictionary = e.job
	var h = g.hero
	var d: float = e.pos.distance_to(h.pos)
	if not deep(g):
		if d > 420.0 or j["idle"] or e.hp <= 0:
			_melt(g, e)
			return
	var hears: float = 150.0 if h.sneaking or not h.moving else 270.0
	var hid: bool = h.dead or g._hero_hidden()
	if j["prowl"] == "bones":
		if j["idle"]:
			e.state = "patrol"
			e.alert = 0.0
			j["t"] = 0.0
			if d < hears and not hid and g._los(e.pos, h.pos):
				j["idle"] = false
				j["t"] = 3.4           # собирается секунду: успеешь отойти или разбить
				g._sfx("bone_fall", e.pos, -4.0)
			return
		if j["step"] != "bones" and (d > TIRED or hid):
			j["bored"] = float(j.get("bored", 0.0)) + dt
			if j["bored"] > 2.5:
				j["bored"] = 0.0
				j["idle"] = true
				j["raised"] = false
				e.hp = 3
				j["step"] = "bones"
				j["t"] = 0.0
				e.state = "patrol"
				g._sfx("bone_fall", e.pos)
				g.fx.bones_fall(e.pos)
				return
		else:
			j["bored"] = 0.0
		Foes.think(g, e, dt)
		return
	# телёнок бродит и нюхает воздух
	if j["idle"]:
		j["t"] += dt
		e.state = "patrol"
		e.alert = 0.0
		j["step"] = "walk"
		if d < 330.0 and not hid and g._los(e.pos, h.pos):
			j["idle"] = false
			j["t"] = 0.0
			g._float("Му? Вор!", e.pos + Vector2(-40, -150), Color("ffd08a"))
			g._sfx("dev_draw", e.pos)
			return
		var goal: Vector2 = j["home"] + Vector2.from_angle(floorf(g.time * 0.2) * 2.4) * 110.0
		if e.pos.distance_to(goal) > 14.0 and fmod(g.time, 5.0) > 1.6:
			g._follow(e, goal, 46.0, dt)
		return
	if (d > TIRED or hid) and j["step"] in ["walk", "rest"]:
		j["bored"] = float(j.get("bored", 0.0)) + dt
		if j["bored"] > 3.0:
			j["idle"] = true
			j["home"] = e.pos
			return
	else:
		j["bored"] = 0.0
	Foes.think(g, e, dt)


# рассвет: рассыпались в пыль
static func _melt(g, e) -> void:
	e.gone = true
	e.dead = true
	e.state = "dead"
	if g._in_view(e.pos, 60.0):
		g._fx_burst(e.pos + Vector2(0, -20), 16, Color("d8c8b0"), 120.0, 0.7)
		g._sfx("bone_fall", e.pos, -6.0)


# что лежит под ногами: куда придётся удар
static func draw_low(g) -> void:
	for e in g.enemies:
		if e.job.get("prowl", "") in ["bones", "calf"] and not e.dead:
			Foes.low(g, e)


# глаза злой стражи и костей светятся
static func lights(g, out: Array) -> void:
	for e in g.enemies:
		if e.dead or not g._in_view(e.pos, 120.0):
			continue
		if fierce(e):
			out.append([Vector4(e.pos.x + cos(e.face) * 14.0 - g.cam_view.x, e.pos.y - 62.0 - g.cam_view.y, 64.0, 0.55 + 0.1 * sin(g.time * 6.0 + e.pos.x)), Color(1.0, 0.30, 0.22, 0.0)])
		elif e.job.get("prowl", "") == "bones":
			var low: bool = e.job["step"] == "bones"
			out.append([Vector4(e.pos.x - g.cam_view.x, e.pos.y - g.cam_view.y - (12.0 if low else 36.0), 96.0, 0.45 if low else 0.9), Color(0.5, 0.95, 0.9, 0.0)])


# красные глаза поверх лица
static func eyes(g, e) -> void:
	if not fierce(e) or e.dead or sin(e.face) < -0.5:
		return
	var c: CanvasItem = g.world
	var side := cos(e.face)
	var at: Vector2 = e.pos + Vector2(side * 9.0, -66.0)
	for k: float in ([-6.0, 6.0] if absf(side) < 0.6 else [0.0]):
		c.draw_rect(Rect2((at + Vector2(k - 1.5, 0)).round(), Vector2(4, 3)), Color(1.0, 0.25, 0.18, 0.9))
