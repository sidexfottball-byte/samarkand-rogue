extends RefCounted
# Строители у стройки. Круг работы: постучал у стены, сходил к куче, взвалил ношу, принёс, положил, снова стучит.
# Идут по дороге (g._follow), место у стены и у кучи берут только свободное: в стену не упираются и на месте не дёргаются.
const TS := 48.0
const B := preload("res://blocks.gd")
const Strangers := preload("res://strangers.gd")
const WORK := [3.0, 5.5]       # сколько стучит
const PICK := 0.9              # сколько поднимает ношу
const LATE := 14.0             # не дошёл за это время: бросает и идёт работать


static func add(g, d: Dictionary) -> void:
	var piles: Array = d["set"].filter(func(p): return p.has("pile"))
	for k in 2:
		var spot: Vector2 = spare(g, d["at"] + Vector2([-34, 40][k], 34 + k * 8))
		if spot == Vector2.INF:
			continue
		# носит из дальней от себя кучи: ему есть куда идти. Куч нет — от края улицы
		var ways: Array = [[150, 60], [-150, 60], [110, 90], [-110, 90], [0, 130], [220, 70], [-220, 70]].map(func(q): return d["at"] + Vector2(q[0], q[1]))
		if k == 1:
			ways.reverse()
		var what: String = ["wood", "brick"][k]
		if piles.size() > 1:
			ways.push_front(piles[1 - k]["pos"] + Vector2(0, 26))
			what = piles[1 - k]["res"]
		var heap := spot
		for w: Vector2 in ways:
			var q: Vector2 = spare(g, w)
			if q != Vector2.INF and q.distance_to(spot) > 60.0 and g.lvl.path(spot, q).size() > 1:
				heap = q
				break
		# утром приходит из-за угла, а не появляется перед глазами
		var from := spot
		if spot.distance_to(g.hero.pos) < 700.0:
			var far: Vector2 = spare(g, d["at"] + Vector2([-560, 560][k], 50))
			from = far if far != Vector2.INF else spot
		var e = Strangers._man(g, ["smith", "citizen2"][k], from.x / TS, from.y / TS, live, {"builder": true, "spot": spot, "side": heap, "what": what, "load": ""})
		e.job["step"] = "work" if from == spot else "back"
		e.job["t"] = randf() * 2.0
		e.job["long"] = randf_range(WORK[0], WORK[1])


static func spare(g, at: Vector2) -> Vector2:
	for v: Vector2 in [Vector2.ZERO, Vector2(0, 20), Vector2(24, 12), Vector2(-24, 12), Vector2(0, 44), Vector2(48, 30), Vector2(-48, 30), Vector2(0, 80)]:
		var t: Vector2i = g.lvl.tile_of(at + v)
		if not g._blocked(at + v, 13.0) and g._prop_pen(at + v, 13.0) <= 0.0 and not g.lvl.astar.is_point_solid(t):
			return at + v
	return Vector2.INF


static func _to(j: Dictionary, step: String) -> void:
	j["step"] = step
	j["t"] = 0.0


# подойти вплотную, а не на два шага
static func _go(g, e, to: Vector2, dt: float) -> bool:
	if e.pos.distance_to(to) < 24.0:
		var v: Vector2 = to - e.pos
		if v.length() < 3.0:
			return true
		var np: Vector2 = g._slide(e.pos, v.normalized() * minf(v.length(), 58.0 * dt), 10.0)
		if np.distance_to(e.pos) < 0.1:
			return true
		e.pos = np
		e.moving = true
		e.face = lerp_angle(e.face, v.angle(), minf(1.0, dt * 9.0))
		return false
	g._follow(e, to, 58.0, dt)
	return false


static func live(g, e, dt: float) -> void:
	var j: Dictionary = e.job
	if Strangers._night(g, e, []):
		j["load"] = ""
		return
	j["t"] += dt
	e.moving = false
	match j["step"]:
		"work":
			e.face = lerp_angle(e.face, -PI / 2.0, minf(1.0, dt * 9.0))
			if fmod(j["t"], 0.8) < dt:
				e.swing = 0.25
				if e.pos.distance_to(g.hero.pos) < 600.0:
					g._sfx("stick", e.pos, -12.0)
					g.juice.chips(e.pos + Vector2(0, -46), 2, [B.TINT[j["what"]]], Vector2.DOWN, 0.6, 6.0)
			if j["t"] > float(j["long"]):
				_to(j, "fetch" if j["side"] != j["spot"] else "work")
		"fetch":
			if _go(g, e, j["side"], dt) or j["t"] > LATE:
				_to(j, "pick")
		"pick":
			e.face = lerp_angle(e.face, -PI / 2.0, minf(1.0, dt * 9.0))
			if j["t"] > PICK:
				j["load"] = j["what"]
				_to(j, "back")
		_:
			if _go(g, e, j["spot"], dt) or j["t"] > LATE:
				if j["load"] != "" and e.pos.distance_to(g.hero.pos) < 600.0:
					g._sfx("thud", e.pos, -14.0)
					g.juice.dust(e.pos + Vector2(0, -6), 3)
				j["load"] = ""
				j["long"] = randf_range(WORK[0], WORK[1])
				_to(j, "work")


# ноша на плече
static func draw(g, c: CanvasItem) -> void:
	for e in g.enemies:
		if e.job.get("load", "") is String and e.job.get("load", "") != "" and e.job.has("builder") and not e.dead and e.stun <= 0.0 and g._in_view(e.pos, 120.0):
			B.spr(c, "boards" if e.job["load"] == "wood" else "bricks", e.pos + Vector2(0, -66 + (2.0 if fmod(g.time * 4.0, 2.0) < 1.0 else 0.0)), Color.WHITE, 0.8)