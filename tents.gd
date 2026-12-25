extends RefCounted
# Навесы: полотно над лавкой пружинит. Прыгнул на него с каната, с края крыши или оттолкнулся от стены: подбросит дальше,
# куда держишь клавиши, на соседний навес или на мостовую. Пробел в полёте, у самого навеса: выше и дальше, можно и на крышу.
# За день одно полотно держит четыре прыжка, потом рвётся, и вор падает вниз. Стража так не умеет, бежит по земле.
# Полёт — обычное сальто (leaps.gd), только садится выше: leap["land"], а leap["tent"] — на какой навес.
const TS := 48.0
const Pix := preload("res://pix.gd")
const Facades := preload("res://facades.gd")

const HIGH := 68.0                 # полотно над мостовой
const REACH := 272.0
const FAR := 365.0                 # с Пробелом вовремя
const MOST := 4                    # столько прыжков держит за день
const HALF := Vector2(56, 40)
const CHAIN := 3                   # навесов в ряду от каната
const EXTRA := {"bazaar": [Vector2(225.5, 93.8), Vector2(226.0, 103.2)]}      # чтобы ряды Базара шли без дыр

const FIRST := [Vector2(70, 150), Vector2(110, 130), Vector2(140, 170), Vector2(90, 190), Vector2(150, 110), Vector2(190, 140), Vector2(30, 170), Vector2(30, 210), Vector2(200, 90), Vector2(100, 230)]
const NEXT := [Vector2(150, 110), Vector2(0, 160), Vector2(190, 20), Vector2(110, 150), Vector2(-150, 110), Vector2(60, 180), Vector2(-60, 180), Vector2(200, 60), Vector2(-190, 20), Vector2(150, -100), Vector2(0, 220), Vector2(-110, 150), Vector2(230, 0)]
static var list: Array = []        # все навесы города
static var told := false


# ---------- расстановка ----------

static func fill(g, c: Dictionary) -> void:
	list = list.filter(func(t): return t["cell"] != c["n"])
	for p in g.props:
		if p["name"] == "stall":
			_add(g, c, p["pos"], p)
	for v: Vector2 in EXTRA.get(c["id"], []):
		for d: Vector2 in [Vector2.ZERO, Vector2(0, 60), Vector2(0, -60), Vector2(24, 0), Vector2(-24, 0), Vector2(0, 110), Vector2(0, -110)]:
			if _room(g, v * TS + d, 34.0):
				_put(g, c, v * TS + d)
				break
	for i in g.Ropes.by:
		if g.Ropes.where(i) != c["id"] or g.Ropes.by[i].get("perch", false):
			continue
		var rows := [_row(g, g.Ropes.by[i], 0), _row(g, g.Ropes.by[i], 1)]
		for v: Vector2 in rows[0] if rows[0].size() > rows[1].size() else rows[1]:
			_put(g, c, v)


static func _add(g, c: Dictionary, at: Vector2, p: Dictionary) -> Dictionary:
	var key := "t%d %d" % [roundi(at.x), roundi(at.y)]
	var n: int = maxi(0, g.Ropes.worn(g, key))
	var t := {"pos": at, "cell": c["n"], "prop": p, "n": n, "hit": -9.0, "torn": n > MOST, "key": key, "day": g.day_n}
	list.append(t)
	return t


static func _put(g, c: Dictionary, at: Vector2) -> void:
	var v: Vector2 = at / TS - c["org"]
	var p: Dictionary = g._prop("tent", v.x, v.y, [], false, "deco")
	_add(g, c, p["pos"], p)
	p["draw"] = func(cv, q): _draw_tent(g, cv, q)


# ряд навесов вдоль улицы от края крыши
static func _row(g, r: Dictionary, side: int) -> Array:
	var from: Vector2 = g.Ropes.foot(r, side)
	var inward := 1.0 if side == 0 else -1.0
	var best := []
	for way: float in [1.0, -1.0]:
		var row := []
		var at := from
		for k in CHAIN:
			var spot := Vector2.INF
			for d: Vector2 in FIRST if k == 0 else NEXT:
				var p := at + Vector2(d.x * inward, d.y * way)
				if spot == Vector2.INF and _room(g, p, 62.0) and row.all(func(q): return absf(q.x - p.x) > 125.0 or absf(q.y - p.y) > 90.0):
					spot = p
			if spot == Vector2.INF:
				break
			row.append(spot.round())
			at = spot
		if row.size() > best.size():
			best = row
	return best


# под навесом и вокруг мостовая, рядом ни вещей, ни дверей
static func _room(g, at: Vector2, clear: float) -> bool:
	for x in [-62.0, 0.0, 62.0]:
		for y in [-46.0, 0.0, 30.0]:
			var t: Vector2i = g.lvl.tile_of(at + Vector2(x, y))
			if not g.lvl.is_floor(t.x, t.y):
				return false
	if g._blocked(at, 44.0):
		return false
	for p in g.props:
		if p.get("gone", false) or String(p["name"]) == "rope_line":
			continue
		var d: Vector2 = p["pos"] - at
		if p["name"] == "line" and absf(d.x) < 160.0 and absf(d.y) < 70.0:
			return false            # верёвка с бельём
		if absf(d.x) < clear + 30.0 and d.y > -clear - 30.0 and d.y < clear:
			return false
	for r in g.Ropes.by.values():       # не под самым канатом
		if absf(r["a"].y - at.y) < 74.0 and at.x > r["a"].x - 60.0 and at.x < r["b"].x + 60.0:
			return false
	return not g.houses.doors.any(func(q): return q["at"].distance_to(at) < 100.0)


# ---------- прыжок ----------

# лучший навес в ту сторону. Без стороны — ближайший
static func find(from: Vector2, dir: Vector2, far: float, skip = null):
	var best = null
	var least := 1e9
	for t in list:
		if t["torn"] or is_same(t, skip) or t["prop"].get("gone", false):
			continue
		var d: Vector2 = t["pos"] - from
		var n := d.length()
		if n > far or n < 24.0:
			continue
		var turn := absf(angle_difference(dir.angle(), d.angle())) if dir.length() > 0.1 else 0.0
		if turn > 0.85:
			continue
		var cost := n + turn * 190.0
		if cost < least:
			least = cost
			best = t
	return best


static func _ledge(g, from: Vector2, dir: Vector2) -> Array:
	if dir.length() < 0.1:
		return []
	for r in g.Ropes.by.values():
		for side in ([0] if r.get("perch", false) else [0, 1]):
			var d: Vector2 = g.Ropes.foot(r, side) - from
			if d.length() < FAR and d.length() > 60.0 and absf(angle_difference(dir.angle(), d.angle())) < 0.55:
				return [r, side]
	return []


# взлететь с высоты top. true — есть куда: навес, а с Пробелом и край крыши
static func hop(g, from: Vector2, top: float, dir: Vector2, boost := false, skip = null) -> bool:
	var h = g.hero
	var t = find(from, dir, FAR if boost else REACH, skip)
	var roof := _ledge(g, from, dir) if boost else []
	if not roof.is_empty() and t != null and absf(angle_difference(dir.angle(), (t["pos"] - from).angle())) < 0.25:
		roof = []
	if roof.is_empty() and t == null:
		return false
	var to: Vector2 = g.Ropes.foot(roof[0], roof[1]) if not roof.is_empty() else t["pos"] + Vector2(0, 3)
	_fly(g, from, to, top, 92.0 if boost else 54.0)
	h.leap["land"] = float(g.Ropes.HIGH) if not roof.is_empty() else HIGH
	if roof.is_empty():
		h.leap["tent"] = t
	else:
		h.leap["roof"] = roof
	return true


static func _fly(g, from: Vector2, to: Vector2, top: float, high: float) -> void:
	var h = g.hero
	var left: float = h.breath
	h.pos = from
	g.Leaps._go(g, "somersault", from.direction_to(to) if from.distance_to(to) > 2.0 else Vector2.DOWN, to, high)
	h.dodge_duration = clampf(0.44 + from.distance_to(to) / 800.0 + high / 900.0, 0.56, 0.95)
	h.roll_t = h.dodge_duration
	h.inv_t = maxf(h.inv_t, h.dodge_duration * 0.78)
	h.leap["top"] = top
	h.breath = maxf(left, 0.5)


# прыжок от стены: если по пути навес, сесть на него (зовёт Leaps._go)
static func snap(h, dir: Vector2) -> void:
	var t = find(h.pos, dir, 200.0)
	if t == null or absf(angle_difference(dir.angle(), (t["pos"] - h.pos).angle())) > 0.6:
		return
	h.leap["to"] = t["pos"] + Vector2(0, 3)
	h.leap["land"] = HIGH
	h.leap["tent"] = t
	h.roll_dir = h.pos.direction_to(h.leap["to"])


# каждый кадр полёта: Пробел перед самым навесом или сразу после касания
static func aim(g, now: float) -> void:
	var h = g.hero
	var l: Dictionary = h.leap
	if not g.inp["roll"]:
		return
	if l.has("tent") and now > 0.42:
		l["boost"] = true
	elif l.has("off") and now < 0.16 and not l.get("boosted", false):
		_spring(g, l["off"], true)


static func land(g) -> void:
	var h = g.hero
	var l: Dictionary = h.leap
	if l.has("roof"):
		h.roll_t = 0.0
		h.leap = {}
		g.Ropes.stand(g, l["roof"][0], l["roof"][1])
		return
	var t: Dictionary = l["tent"]
	t["n"] += 1
	t["hit"] = g.time
	g.Ropes.wears(g, t["key"], int(t["day"]), t["n"])
	g.net.ropes.hop(t)
	g._sfx("flap", null, 3.0, 0.1)
	g._noise(h.pos, 3.6 * g._quiet_k(), true)
	g.juice.dust(h.pos + Vector2(0, -HIGH + 6.0), 4, Vector2.ZERO, 0.8, Color(0.95, 0.88, 0.70, 0.5))
	var owner = t["prop"].get("m")
	if owner != null and not owner.dead and t["n"] in [1, 3]:
		g._float(["Мой навес!", "Слезай, порвёшь!", "Эй, это не батут!"][randi() % 3], owner.pos + Vector2(-50, -120), Color("ffd08a"))
	if t["n"] > MOST:
		_tear(g, t)
		return
	if not told and not g.tutor.tips.live(g) and not g.tutor.tips.known.has("tent") and g.lvl.key != "school":
		told = true
		g.tutor.tips.learn("tent")
		g._say("Навес пружинит. Держи, куда лететь. Пробел у самого навеса: выше и дальше.", 5.0)
	_spring(g, t, l.get("boost", false))


static func _spring(g, t: Dictionary, boost: bool) -> void:
	var h = g.hero
	var move: Vector2 = g.inp["move"]
	var dir: Vector2 = move.normalized() if move.length() > 0.1 else h.roll_dir
	var from: Vector2 = t["pos"] + Vector2(0, 3)
	if not hop(g, from, HIGH, dir, boost, t):
		var to := from + dir * 40.0
		for n in ([190.0, 160.0, 130.0, 100.0, 76.0] if boost else [130.0, 110.0, 90.0, 76.0]):
			var done := false
			for a in [0.0, 0.35, -0.35, 0.8, -0.8, 1.3, -1.3, 1.9, -1.9, 2.6, -2.6, PI]:
				if not done and _open(g, from + dir.rotated(a) * n, from):
					to = from + dir.rotated(a) * n
					done = true
			if done:
				break
		_fly(g, from, to, HIGH, 92.0 if boost else 54.0)
		h.leap["stomp"] = true
	h.leap["off"] = t
	if boost:
		h.leap["boosted"] = true
		g._sfx("sw_light", null, 2.0, 0.1)
		g.fx.ring(h.pos + Vector2(0, -HIGH), 12.0, 60.0, Color(1.0, 0.92, 0.66, 0.8), 0.28, 4.0)
	if t.has("fx"):
		t.erase("fx")


# сесть можно на свободную мостовую, до которой нет стены
static func _open(g, p: Vector2, from: Vector2) -> bool:
	return not g._blocked(p, 14.0) and g._prop_pen(p, 14.0) <= 0.0 and g._los(from, p)


static func _tear(g, t: Dictionary) -> void:
	var h = g.hero
	t["torn"] = true
	g._sfx("whip", null, 2.0)
	g._sfx("rustle", null, 2.0)
	g._float("Тр-р-р!", t["pos"] + Vector2(-26, -130), Color("ffd08a"))
	h.roll_t = 0.0
	h.leap = {}
	h.pos = g.Ropes._open(g, t["pos"] + Vector2(0, 30))
	g.Leaps.drop(g, false)
	h.leap["drop"] = HIGH - 10.0
	h.numb_t = 0.9


# сел на мостовую: кто стоял под ногами, тот лежит
static func stomp(g) -> void:
	var h = g.hero
	for e in g.enemies:
		if e.dead or g._is_civ(e) or e.type == "hound" or e.job.has("rope") or e.job.has("brain") or e.pos.distance_to(h.pos) > 50.0:
			continue
		g._float("Сверху!", e.pos + Vector2(-30, -110), Color("ffe9a0"))
		e.job["felled"] = 1.8
		g._hurt_enemy(e, 1, h.pos.direction_to(e.pos), 1.8)
		g.fx.ring_dust(e.pos, 8, 140.0)
		return


# в воздухе между навесами снизу не достать
static func above(h) -> bool:
	return h.roll_t > 0.0 and (h.leap.has("tent") or h.leap.has("off") or h.leap.has("roof")) and preload("res://leaps.gd").lift(h) > 46.0


# ---------- рисунок ----------

# прогиб полотна: сначала вниз, потом дрожит
static func dip(time: float, hit: float) -> float:
	var a := time - hit
	return 17.0 * exp(-4.6 * a) * cos(17.0 * a) if a >= 0.0 and a < 1.6 else 0.0


static func at(pos: Vector2):
	for t in list:
		if t["pos"] == pos:
			return t
	return null


# полотно: низ картинки в точке p. frame — краска и ветер
static func cloth(g, c: CanvasItem, p: Vector2, frame: int, t) -> void:
	var d := dip(g.time, t["hit"]) if t != null else 0.0
	if t == null or not t["torn"]:
		if absf(d) < 0.4:
			Pix.spr(c, "awning", p, 3, frame)
			return
		c.draw_set_transform(p + Vector2(0, d * 0.35), 0.0, Vector2(1.0 - d * 0.002, 1.0 - d * 0.017))
		Pix.spr(c, "awning", Vector2.ZERO, 3, frame)
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	# порвано: дыра и два лоскута висят
	Pix.spr(c, "awning", p, 3, frame)
	var m := (p + Vector2(0, -36)).round()
	var seed_n := int(p.x) * 7 + int(p.y)
	for row in 9:      # рваный край: ряды по три точки, как у всей картинки
		var y := (row - 4) * 3.0
		var half := 9.0 - absf(row - 4) * 1.5
		var l := -roundf(half + posmod(hash(seed_n + row), 3) - 1.0) * 3.0
		var r := roundf(half + posmod(hash(seed_n + row * 5 + 1), 3) - 1.0) * 3.0
		c.draw_rect(Rect2(m + Vector2(l - 3, y), Vector2(r - l + 6, 3)), Color("7a4a3a"))
		c.draw_rect(Rect2(m + Vector2(l, y), Vector2(r - l, 3)), Color("35211f") if row < 3 else Color("4a2f27"))
	var sway := roundf(sin(g.time * 2.3 + p.x)) * 3.0
	for it: Array in [[-15.0, 6, Color("efe2c0")], [9.0, 8, Color("d9c79c")]]:      # два лоскута висят вниз
		for k: int in it[1]:
			var w := 12.0 - floorf(k * 1.4) * 1.5
			c.draw_rect(Rect2(m + Vector2(it[0] + (sway if k > 3 else 0.0), 6 + k * 3), Vector2(maxf(3.0, roundf(w / 3.0) * 3.0), 3)), it[2] if k > 0 else Color("7a4a3a"))


# навес на четырёх столбах, под ним тюки
static func _draw_tent(g, c: CanvasItem, p: Dictionary) -> void:
	var b: Vector2 = p["pos"]
	Pix.shadow(c, b + Vector2(0, -8), 54.0, 0.34)
	for v: Vector2 in [Vector2(-45, -26), Vector2(45, -26), Vector2(-48, 0), Vector2(48, 0)]:
		var q := b + v
		c.draw_rect(Rect2(q.x - 3.5, q.y - 74.0, 7, 74), Color("20192c"))
		c.draw_rect(Rect2(q.x - 2, q.y - 74.0, 4, 73), Color("a8743e") if v.y > -5.0 else Color("7a5230"))
	var dye := int(b.x / 48.0) % 4
	var beat: int = int(g.time * (4.0 + absf(g.air.wind) * 2.0) + b.x * 0.03) % 8
	var better: bool = Facades.stall({"row": 0}, 0) >= 0
	cloth(g, c, b + Vector2(0, -30), (32 if better else 0) + dye * 8 + beat, at(b))
