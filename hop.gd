extends RefCounted
# От стены к стене: держишь правую кнопку, Пробел бросает вора на другую стену, ещё раз Пробел — обратно, и так дальше.
# Начинается с бега по стене (walls.gd) или прямо с земли у стены. Работает в любой щели не шире WIDE: в лазе, в переулке.
# На стене держится HOLD секунд и сползает. Клавиша вдоль стены — побежал по ней. Отпустил кнопку — спрыгнул.
const Walls := preload("res://walls.gd")
const R := 13.0
const WIDE := 168.0            # от стены до стены
const THIN := 60.0
const HOLD := 1.7
const RISE := 0.42             # насколько продвигается вперёд за прыжок: доля ширины

static var list: Array = []    # своих предметов нет, список нужен общему коду (acro.gd)


# другая стена напротив: где на ней встать, INF — нет
static func across(g, from: Vector2, dir: Vector2) -> Vector2:
	var last := from
	for k in range(1, int(WIDE * 1.2 / 6.0)):
		var p := from + dir * k * 6.0
		if g._blocked(p, R):
			return last if from.distance_to(last) > THIN else Vector2.INF
		last = p
	return Vector2.INF


# Пробел: с бега по стене, со стены или с земли у стены. true — прыгнул
static func press(g, n: Vector2, along: Vector2) -> bool:
	var h = g.hero
	if not g.inp.get("wall", false) or n == Vector2.ZERO:
		return false
	var t := Vector2(absf(n.y), absf(n.x))
	var way: float = (g.inp["move"] as Vector2).dot(t)
	var s := signf(way) if absf(way) > 0.3 else signf(along.dot(t))
	for rise: float in [RISE, RISE * 0.5, 0.0]:
		var dir := (n + t * s * rise).normalized()
		var to := across(g, h.pos, dir)
		if to == Vector2.INF or not Walls._solid(g, to, -n, 14.0):
			continue
		var high := up(h)
		var breath: float = h.breath
		h.ride = null
		g.Leaps._go(g, "walloff", dir, to, 24.0)
		h.leap["start"] = high
		h.leap["hop"] = -n
		h.leap["land"] = high_of(-n)
		h.breath = maxf(breath, Walls.REST)
		h.along = t * s
		h.off = -n
		h.roll_cd = 0.0
		h.inv_t = maxf(h.inv_t, 0.25)
		return true
	return false


# с земли: стоит у стены, держит кнопку и жмёт Пробел
static func from_ground(g, move: Vector2) -> bool:
	var h = g.hero
	if not g.inp.get("wall", false) or h.ride != null or g.hero_drag != null or h.carry != null:
		return false
	for n: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP]:
		if move.dot(n) > -0.5 and Walls._solid(g, h.pos, n, 14.0) and press(g, n, move):
			return true
	return false


static func high_of(n: Vector2) -> float:
	return Walls.HIGH["wall"] if n.y > 0.5 else (Walls.HIGH["low"] if n.y < -0.5 else Walls.HIGH["side"])


# на какой высоте он сейчас
static func up(h) -> float:
	if h.ride != null and h.ride.get("what", "") == "hop":
		return high_of(h.ride["n"]) * (1.0 - 0.75 * smoothstep(0.55, 1.0, h.ride["t"] / HOLD))
	return Walls.height(h)


static func tick(g) -> bool:
	var h = g.hero
	if h.ride != null or h.roll_t <= 0.0 or h.dodge != "walloff" or not h.leap.has("hop") or g.Leaps.u(h) < 0.78:
		return false
	if not g.inp.get("wall", false):
		h.leap.erase("hop")
		return false
	var n: Vector2 = h.leap["hop"]
	h.pos = h.leap["to"]
	g.Acro.hold(g, "hop", {"n": n, "t": 0.0})
	h.face = n.angle()
	h.grip = true
	g._sfx("wall_step", null, 0.0, 0.08)
	g.juice.dust(h.pos + Vector2(0, -high_of(n)) - n * 12.0, 4, n, 0.8, g._dust_col(h.pos))
	g.Acro.well("hop")
	return true


static func caught(_g, _w: Dictionary) -> bool:
	return false


static func eye(h) -> Vector2:
	return h.pos


static func ride(g, _dt: float) -> void:
	var h = g.hero
	var r: Dictionary = h.ride
	var n: Vector2 = r["n"]
	if g.inp["roll"] and r["t"] > 0.04:
		g.inp["roll"] = false
		if press(g, n, h.along):
			return
		down(g)
		return
	if not g.inp.get("wall", false) or r["t"] >= HOLD:
		down(g)
		return
	# побежал дальше по этой стене
	var move: Vector2 = g.inp["move"]
	var t := Vector2(absf(n.y), absf(n.x))
	if r["t"] > 0.12 and absf(move.dot(t)) > 0.5 and h.breath >= Walls.LEAST:
		var w := Walls.near(g, t * signf(move.dot(t)) - n * 0.3)
		if not w.is_empty() and w["n"] == n:
			h.ride = null
			Walls.start(g, w)
			h.leap["k"] = 0.14      # уже наверху, взбегать не надо


# спрыгнул к подножию
static func down(g) -> void:
	var h = g.hero
	var high := up(h)
	h.ride = null
	h.grip = false
	h.dodge = "landing"
	h.dodge_duration = 0.34
	h.roll_t = 0.34
	h.roll_cd = 0.1
	h.leap = {"from": h.pos, "to": h.pos, "high": 0.0, "drop": high, "v": Vector2.ZERO, "down": false, "quiet": true, "tail": []}


# ---------- рисунок ----------

static func pose(h) -> Array:
	return ["wallhold", int(h.t * 6.0) % 8]


static func draw_hero(g) -> void:
	var h = g.hero
	var n: Vector2 = h.ride["n"]
	var p := pose(h)
	var style: String = g._hero_style().trim_suffix("_torch")
	var at: Vector2 = h.pos + n * (12.0 if n.x != 0.0 else 0.0) + Vector2(0, -up(h))
	g.hero_look = [style, p[0], p[1], h.face]
	g._spr_rig(style, h.face, p[0], p[1], at.round(), Color(1.6, 0.6, 0.6) if h.flash > 0.0 else Color.WHITE)
	if h.ride["t"] > HOLD * 0.55 and int(h.t * 12.0) % 3 == 0:      # сползает: сыплется крошка
		g.juice.dust(h.pos + Vector2(0, -up(h)) - n * 10.0, 1, Vector2.DOWN, 0.5, g._dust_col(h.pos))


static func draw_high(g, c: CanvasItem) -> void:
	var h = g.hero
	if h.dead or g.Acro.learned("hop") or not g.Vaults.on(g):
		return
	var K = g.Vaults.SETS[g.Vaults.run["key"]]["rooms"]
	if g.Vaults.run["room"] >= K.size() or K[g.Vaults.run["room"]] != "shaft":
		return
	var f := ThemeDB.fallback_font
	var beat := 0.5 + 0.5 * sin(g.time * 5.0)
	var x0: int = g.Vaults.run["starts"][g.Vaults.run["room"]]
	if g.Acro.on(h) or Walls.on(h) or h.leap.has("hop"):
		var at: Vector2 = h.pos + Vector2(-88, 62)
		c.draw_rect(Rect2(at + Vector2(-8, -8), Vector2(250, 50)), Color(0.06, 0.05, 0.09, 0.72))
		var w: float = preload("res://school.gd").keycap(c, f, at, "ПРОБЕЛ", beat)
		c.draw_string(f, at + Vector2(w + 10.0, 22), "на другую стену", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("ffe9b8"))
	elif h.roll_t <= 0.0 and h.pos.y < g.Vaults.at(g, 0, 7).y and h.pos.x < g.Vaults.at(g, x0 + 7, 0).x:
		var at: Vector2 = g.Vaults.at(g, x0 + 4.5, 7.6)
		preload("res://school.gd").keycap(c, f, at + Vector2(-140, -20), "S", beat)
		g.Acro.mouse(g, c, at, "держи: беги по стене")
