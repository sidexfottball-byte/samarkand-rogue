extends RefCounted
# Джинн-слуга. Переспорил или победил джиннов дважды — третий отдаёт в дар себя: летит за вором синим огоньком.
# Позвал (G): вырастает у прицела и дует дымом. Кто рядом, на миг ослеп и потерял вора. Потом джинн отдыхает.
# Слуга не погибает и не болеет, места в загоне не просит и ни на кого не нападает сам.
const Pix := preload("res://pix.gd")
const Mob := preload("res://mob3d.gd")
const NEED := 2              # сколько джиннов надо одолеть
const REST := 38.0
const SHOW := 1.5            # сколько стоит в полный рост
const WIDE := 185.0
const BLIND := 2.6

static var have := false
static var wins := 0
static var cd := 0.0
static var pos := Vector2.INF
static var big := {}         # {at, t}


static func data() -> Dictionary:
	return {"have": have, "wins": wins}


static func restore(d) -> void:
	have = false
	wins = 0
	cd = 0.0
	big = {}
	pos = Vector2.INF
	if d is Dictionary:
		have = bool(d.get("have", false))
		wins = maxi(0, int(d.get("wins", 0)))


static func ready(g) -> bool:
	return have and cd <= 0.0 and big.is_empty() and not g.houses.on


static func join(g) -> void:
	have = true
	cd = 0.0
	pos = g.hero.pos + Vector2(-40, -20)
	g._say("Джинн пошёл с тобой. Позвать: G. Ослепит всех, кто рядом с прицелом.", 7.0)


static func order(g, at: Vector2) -> bool:
	if not ready(g):
		if have and cd > 0.0:
			g._float("Джинн отдыхает", g.hero.pos + Vector2(-60, -110), Color("9fc8ff"))
		return false
	# к тем, кто гонится, а не в пустое место
	var best := 1e9
	var goal := at
	for e in g.enemies:
		if e.dead or g._is_civ(e) or e.state != "chase":
			continue
		var d: float = e.pos.distance_to(at)
		if d < best and d < 260.0:
			best = d
			goal = e.pos
	big = {"at": goal, "t": 0.0, "blown": false}
	cd = REST
	g._sfx("jug_out", goal)
	return true


static func update(g, dt: float) -> void:
	if not have:
		return
	cd = maxf(0.0, cd - dt)
	var h = g.hero
	var want: Vector2 = h.pos + Vector2(-34.0 if cos(h.face) >= 0.0 else 34.0, 4.0)
	if pos == Vector2.INF or pos.distance_to(want) > 700.0:
		pos = want
	pos = pos.lerp(want, minf(1.0, dt * 3.2))
	if big.is_empty():
		return
	big["t"] += dt
	if big["t"] > 0.45 and not big["blown"]:
		big["blown"] = true
		_blow(g, big["at"])
	if big["t"] > SHOW:
		pos = big["at"]
		big = {}


static func _blow(g, at: Vector2) -> void:
	g.shake = maxf(g.shake, 0.3)
	g._sfx("blast", at, -4.0)
	for k in 14:
		g._fx_burst(at + Vector2.from_angle(k * TAU / 14.0) * WIDE * 0.6 + Vector2(0, -20), 3, Color("7fc0f0"), 90.0, 0.9)
	for e in g.enemies:
		if e.dead or g._is_civ(e) or e.straw or e.pos.distance_to(at) > WIDE or e.job.has("brain"):
			continue
		e.stun = maxf(e.stun, BLIND)
		e.windup = 0.0
		if e.state == "chase":
			e.state = "search"
			e.alert = 0.5
			e.look_t = 0.0
			e.path_goal = Vector2i(-1, -1)
		g._float("Мои глаза!", e.pos + Vector2(-40, -110), Color("bfe8ff"))


static func lights(g, out: Array) -> void:
	if not have or pos == Vector2.INF or g.houses.on:
		return
	var at: Vector2 = (big["at"] if not big.is_empty() else pos) - g.cam_view
	out.append([Vector4(at.x, at.y - 40.0, 300.0 if not big.is_empty() else (120.0 if cd <= 0.0 else 70.0), 0.9 if not big.is_empty() else 0.55), Color(0.5, 0.8, 1.0, 0.0)])


# рисуется вместе с питомцами
static func draw(g) -> void:
	if not have or pos == Vector2.INF or g.houses.on:
		return
	var c: CanvasItem = g.world
	if not big.is_empty():
		var u: float = big["t"]
		var a := clampf(minf(u * 4.0, (SHOW - u) * 3.0), 0.0, 1.0)
		var at: Vector2 = big["at"]
		if big["blown"]:
			var r := WIDE * minf(1.0, (u - 0.45) * 4.0)
			c.draw_circle(at, r, Color(0.35, 0.65, 1.0, 0.16 * a))
			c.draw_arc(at, r, 0.0, TAU, 48, Color(0.6, 0.88, 1.0, 0.7 * a), 4.0)
		if not Mob.draw(c, "jinn", "cast", int(g.time * 12.0), at + Vector2(0, -10), Vector2.DOWN, Color(1, 1, 1, a)):
			Pix.spr(c, "jinn", at, 3, 1, false, Color(1, 1, 1, a))
		return
	var up := Vector2(0, -52.0 + sin(g.time * 3.1) * 6.0)
	var dim := 1.0 if cd <= 0.0 else 0.5
	for k in 4:
		var ph := fmod(g.time * 0.8 + k * 0.25, 1.0)
		c.draw_circle(pos + up + Vector2(sin(ph * 6.0 + k) * 5.0, 10.0 + ph * 16.0), 5.0 * (1.0 - ph) + 1.0, Color(0.4, 0.72, 1.0, 0.45 * (1.0 - ph) * dim))
	c.draw_circle(pos + up, 11.0, Color(0.35, 0.68, 1.0, 0.75 * dim))
	c.draw_circle(pos + up + Vector2(0, -2), 7.0, Color(0.72, 0.92, 1.0, 0.9 * dim))
	var look := signf(cos(g.hero.face)) * 2.0
	for k: float in [-3.0, 3.0]:
		c.draw_rect(Rect2(pos + up + Vector2(k + look - 1.0, -4.0), Vector2(3, 4)), Color(0.08, 0.14, 0.34, dim))
	if cd > 0.0:
		c.draw_arc(pos + up, 16.0, -PI / 2.0, -PI / 2.0 + TAU * (1.0 - cd / REST), 24, Color(0.6, 0.88, 1.0, 0.8), 3.0)
