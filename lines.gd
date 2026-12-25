extends RefCounted
# Канат над провалом: в старых лазах и в подземелье. Подошёл к краю и идёшь дальше — вор сам встаёт на канат.
# Шагом идёт ровно, с правой кнопкой бегом, но раскачивается и может сорваться, с Shift канат успокаивается. Пробел — прыжок с каната.
# Канаты над улицами города живут отдельно, в ropes.gd: там лестницы, стража и рубка.
const TS := 48.0
const Pix := preload("res://pix.gd")
const Ropes := preload("res://ropes.gd")
const Leaps := preload("res://leaps.gd")
const WALK := 95.0
const RUN := 200.0
const CREEP := 60.0
const SWING := 0.5
const STAND := 20.0       # столько за краем провала уже твёрдый пол
const HOP := 190.0


static func on(h) -> bool:
	return h.ride != null and h.ride.get("how", "") == "line"


# a и b — края провала в мировых точках
static func add(g, a: Vector2, b: Vector2) -> void:
	var l := {"a": a, "b": b}
	g.parkour.lines.append(l)
	var n := maxi(1, roundi(a.distance_to(b) / 150.0)) if absf(a.x - b.x) > 1.0 else 1      # кусками: виден, даже когда середина за экраном
	for k in n:
		var u0 := float(k) / n
		var u1 := float(k + 1) / n
		var at: Vector2 = a.lerp(b, (u0 + u1) * 0.5) if n > 1 else Vector2(a.x, minf(a.y, b.y))
		var p: Dictionary = g._prop("line_rope", at.x / TS - g.build_off.x, (at.y - 8.0) / TS - g.build_off.y, [], false, "deco")
		p["draw"] = func(c, _p): _draw(g, c, l, u0, u1)


# вор у края и шагает на канат. Зовёт игра после шага вора; true — вор на канате
static func tick(g) -> bool:
	var h = g.hero
	if on(h) or h.roll_t > 0.0 and h.leap.has("line") and Leaps.u(h) < 0.85:      # летит с каната: яма под ним не в счёт
		return true
	var mv: Vector2 = g.inp["move"]
	if h.ride != null or h.dead or h.roll_t > 0.0 or h.atk_t > 0.0 or h.faint_t > 0.0 or h.hurt_t > 0.0 or h.carry != null or g.hero_drag != null or mv.length() < 0.1 or not g.parkour.live:
		return false
	for l in g.parkour.lines:
		for side in 2:
			var a: Vector2 = l["a"] if side == 0 else l["b"]
			var b: Vector2 = l["b"] if side == 0 else l["a"]
			var dir := a.direction_to(b)
			var v: Vector2 = h.pos - a
			if mv.normalized().dot(dir) > 0.7 and v.dot(dir) > -32.0 and v.dot(dir) < 8.0 and absf(v.dot(dir.orthogonal())) < 17.0:
				g._leave_everything()
				h.charge = 0.0
				h.ward_on = false
				h.grip = false
				h.kb = Vector2.ZERO
				h.ride = {"how": "line", "a": a - dir * STAND, "dir": dir, "len": a.distance_to(b) + STAND * 2.0, "u": clampf(v.dot(dir) + STAND, 1.0, 30.0), "w": 0.0, "t": 0.0, "step": 0.0, "line": l}
				g._sfx("creak", null, -6.0, 0.1)
				return true
	return false


# каждый кадр на канате. Зовёт tricks.ride
static func walk(g, dt: float) -> void:
	var h = g.hero
	var r: Dictionary = h.ride
	var dir: Vector2 = r["dir"]
	r["t"] += dt
	h.sneaking = false
	h.crowd = false
	h.kb = Vector2.ZERO
	if h.faint_t > 0.0:
		h.moving = false
		h.step_dir = Vector2.ZERO
		return
	var along: float = (g.inp["move"] as Vector2).dot(dir)
	var x := signf(along) if absf(along) > 0.35 else 0.0
	if g.inp["roll"] and r["t"] > 0.12:
		g.inp["roll"] = false
		_hop(g, dir * (x if x != 0.0 else (1.0 if Vector2.from_angle(h.face).dot(dir) > 0.0 else -1.0)))
		return
	var fast: bool = g.inp.get("wall", false) and x != 0.0
	var v := RUN if fast else (CREEP if g.inp["sneak"] else WALK)
	h.moving = x != 0.0
	var was: Vector2 = h.pos
	if x != 0.0:
		h.face = (dir * x).angle()
		r["u"] += x * v * dt
		r["step"] += v * dt
		h.gait = fposmod(h.gait + v * dt / (9.0 if fast else 6.5), 12.0)
		if r["step"] > (64.0 if fast else 46.0):
			r["step"] = 0.0
			g._sfx("creak" if randf() < 0.3 else "step_soft", null, -1.0 if fast else -6.0, 0.12)
	h.pos = r["a"] + dir * clampf(r["u"], 0.0, r["len"])
	h.step_dir = h.pos - was
	if r["u"] <= 0.0 or r["u"] >= r["len"]:
		h.ride = null
		g._sfx("step_stone", null, -2.0)
		return
	var calm := 0.8 if g.inp["sneak"] else 0.45
	r["w"] = clampf(r["w"] + (SWING if fast else -calm) * dt, 0.0, 1.0)
	if r["w"] >= 1.0:
		_slip(g)


# дальше падение считает parkour.gd: минус сердце, и снова у входа
static func _slip(g) -> void:
	var h = g.hero
	h.ride = null
	g._sfx("creak", null, 0.0)
	g._float("Сорвался!", h.pos + Vector2(-40, -100), Color("ffd08a"))


static func _hop(g, dir: Vector2) -> void:
	var h = g.hero
	var r: Dictionary = h.ride
	if g.Vaults.on(g):
		g.Vaults.gap(g, dir)
		return
	var ahead: bool = dir.dot(r["dir"]) > 0.0
	var end: Vector2 = r["a"] + r["dir"] * (r["len"] if ahead else 0.0)
	if h.pos.distance_to(end) > HOP:
		return
	h.ride = null
	var breath: float = h.breath
	Leaps._go(g, "somersault", dir, end, 60.0)
	h.breath = breath
	h.leap["line"] = true


# ---------- рисунок ----------

# провис: пустой чуть, под вором углом
static func _sag(g, l: Dictionary, u: float) -> float:
	var y := 9.0 * sin(u * PI)
	var h = g.hero
	if on(h) and h.ride["line"] == l:
		var full: float = (l["a"] as Vector2).distance_to(l["b"])
		var me := clampf((h.pos - l["a"]).dot((l["a"] as Vector2).direction_to(l["b"])) / full, 0.0, 1.0)
		y += 9.0 * sin(me * PI) * (u / maxf(me, 0.01) if u < me else (1.0 - u) / maxf(1.0 - me, 0.01)) + sin(g.time * 14.0) * 4.0 * h.ride["w"] * sin(u * PI)
	return y


static func _draw(g, c: CanvasItem, l: Dictionary, u0: float, u1: float) -> void:
	var pts := PackedVector2Array()
	var dir: Vector2 = (l["a"] as Vector2).direction_to(l["b"])
	var a: Vector2 = l["a"] - dir * 13.0
	var b: Vector2 = l["b"] + dir * 13.0
	for k in 9:
		var u := lerpf(u0, u1, k / 8.0)
		pts.append(a.lerp(b, u) + Vector2(0, _sag(g, l, u)))
	c.draw_polyline(pts, Color("20140f"), 9.0)
	c.draw_polyline(pts, Color("a8783f"), 6.0)
	c.draw_polyline(pts, Color("e8c98c"), 2.0)
	for k in 8:
		var m := pts[k].lerp(pts[k + 1], 0.5)
		c.draw_line(m + Vector2(-2, 3), m + Vector2(2, -3), Color("6a4522"), 2.0)
	# колышки с узлом по краям
	for q in [[0.0, a], [1.0, b]]:
		if q[0] == u0 or q[0] == u1:
			var s: Vector2 = q[1]
			c.draw_rect(Rect2(s + Vector2(-6, -21), Vector2(12, 27)), Color("20140f"))
			c.draw_rect(Rect2(s + Vector2(-3, -18), Vector2(6, 21)), Color("8a5a34"))
			c.draw_rect(Rect2(s + Vector2(-3, -18), Vector2(3, 21)), Color("b57c48"))
			c.draw_rect(Rect2(s + Vector2(-6, -6), Vector2(12, 9)), Color("e8c98c"))
			c.draw_rect(Rect2(s + Vector2(-6, -2), Vector2(12, 2)), Color("a8783f"))


static func pose(h) -> Array:
	if h.ride["w"] > 0.55:
		return ["teeter", int(h.t * (9.0 + 9.0 * h.ride["w"])) % 8]
	return ["tight", int(h.gait) if h.moving else int(h.t * 2.4) % 12]


static func draw_hero(g) -> void:
	var h = g.hero
	var l: Dictionary = h.ride["line"]
	var act := pose(h)
	var u: float = clampf((h.pos - l["a"]).dot(h.ride["dir"] if (h.ride["dir"] as Vector2).dot((l["b"] as Vector2) - l["a"]) > 0.0 else -h.ride["dir"]) / (l["a"] as Vector2).distance_to(l["b"]), 0.0, 1.0)
	var face: float = Ropes.turned(h.face, act[0]) if absf(cos(h.face)) > 0.1 else 0.62
	var at: Vector2 = h.pos + Vector2(0, roundf(_sag(g, l, u)))
	var mod := Color(1.6, 0.6, 0.6) if h.flash > 0.0 else Color.WHITE
	g.hero_look = [g._hero_style(), act[0], act[1], face]
	g._spr_rig(g._hero_style(), face, act[0], act[1], at, mod)