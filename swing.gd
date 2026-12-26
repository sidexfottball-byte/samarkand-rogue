extends RefCounted
# Перекладина над провалом. Держи правую кнопку у края — вор прыгнет и схватится, клавишей в такт раскачается,
# отпустил кнопку (или Пробел) — летит. Далеко уносит, если отпустить на подъёме, а не в самом верху.
# Прощает руку: прыгнул — схватится и без кнопки, висит — качается сам, отпустил чуть раньше или позже — всё равно долетит.
# Гнилая балка трещит и ломается, балка на цепях сама ходит туда-сюда.
# Новая: буква в ROOMS (vaults.gd): H крепкая, h гнилая, J на цепях.
const TS := 48.0
const Pix := preload("res://pix.gd")
const HIGH := 100.0            # балка над полом
const LONG := 50.0             # от рук до пояса
const FALL := 1150.0
const PUMP := 3.2              # как быстро раскачивается
const MOST := 1.25             # выше не раскачать
const SELF := 1.6              # сам, без клавиш: слабее
const SELF_MOST := 1.08        # и ниже, но до соседней балки хватит
const LATE := 0.25             # отпустил позже золотого круга на столько — не беда
const EARLY := 0.4             # раньше — додержится до него сам
const CARRY := 2.2             # как далеко несёт
const NEAR := 40.0
const REACH := 200.0
const ROT := 4.2               # столько держит гнилая
const MEND := 3.0              # и через столько на её месте другая
const VIEW := 80.0 * PI / 180.0      # размах кадров в art/hero/swing

static var list: Array = []


static func add(g, at: Vector2, kind: String, wall: float) -> void:
	var b := {"home": at, "at": at, "kind": kind, "wall": wall, "worn": 0.0, "gone": 0.0, "shift": list.size() * 1.3}
	list.append(b)
	var u: Vector2 = at / TS - g.build_off
	var p: Dictionary = g._prop("acro_bar", u.x, u.y + 0.3, [], false, "deco")
	p["draw"] = func(c, _p): _draw(g, c, b)
	b["prop"] = p


static func update(g, dt: float) -> void:
	for b in list:
		if b["kind"] == "J":
			b["at"] = b["home"] + Vector2(sin((g.Vaults.run["t"] + b["shift"]) * TAU / 4.2) * 40.0, 0)
			b["prop"]["pos"].x = b["at"].x
		if b["gone"] > 0.0:
			b["gone"] = maxf(0.0, b["gone"] - dt)
			if b["gone"] == 0.0:
				b["worn"] = 0.0


static func whole(b: Dictionary) -> bool:
	return b["gone"] <= 0.0


# у края и держит кнопку — прыгает к балке; летит мимо и держит кнопку — хватается
static func tick(g) -> bool:
	var h = g.hero
	if list.is_empty() or not g.inp.get("wall", false) or h.ride != null or h.dead or h.hurt_t > 0.0:
		return false
	if h.roll_t > 0.0:
		if h.leap.has("grab") or not h.dodge in ["somersault", "walloff", "wallflip"]:
			return false
		var now: float = g.Leaps.u(h)
		for b in list:
			if whole(b) and now > 0.45 and now < 0.84 and h.leap["to"].distance_to(b["at"]) < 60.0 and h.pos.distance_to(b["at"]) < 30.0:
				return caught(g, {"b": b, "dir": Vector2(signf(h.roll_dir.x) if absf(h.roll_dir.x) > 0.1 else 1.0, 0)})
		return false
	if h.atk_t > 0.0 or h.faint_t > 0.0 or h.carry != null or g.Leaps.Walls.on(h):
		return false
	var move: Vector2 = g.inp["move"]
	if move.length() < 0.1:
		if not g.inp.get("throw", false):
			return false
		move = Vector2.from_angle(h.face)
	return jump(g, move)


# прыжок от края к балке: правая кнопка или Пробел (vaults.gd)
static func jump(g, move: Vector2) -> bool:
	var h = g.hero
	var best = null
	for b in list:
		var v: Vector2 = b["at"] - h.pos
		if whole(b) and v.length() > NEAR and v.length() < REACH and v.normalized().dot(move.normalized()) > 0.8 and absf(v.y) < 60.0 and (best == null or v.length() < h.pos.distance_to(best["at"])):
			best = b
	if best == null:
		return false
	var dir := Vector2(signf(best["at"].x - h.pos.x), 0)
	if not range(1, 12).any(func(k): return g.parkour.at(h.pos + dir * k * 9.0)):      # до края ещё идти
		return false
	g.Acro.leap_to(g, h.pos.direction_to(best["at"]), best["at"] - dir * LONG * sin(0.25), "swing", {"b": best, "side": dir})
	return true


static func caught(g, w: Dictionary) -> bool:
	var b: Dictionary = w["b"]
	var h = g.hero
	if not whole(b):
		return false
	var dir: Vector2 = w.get("side", w["dir"])
	dir = Vector2(signf(dir.x) if absf(dir.x) > 0.01 else 1.0, 0)
	g.Acro.hold(g, "swing", {"b": b, "dir": dir, "a": -0.25, "w": 2.4, "good": false, "armed": g.inp.get("wall", false), "ago": 9.0, "want": -1.0})
	h.face = dir.angle()
	_place(h)
	g._sfx("body", null, -6.0)
	g._sfx("creak", null, -3.0, 0.1)
	return true


static func eye(h) -> Vector2:
	return h.ride["b"]["home"]


static func _place(h) -> void:
	var r: Dictionary = h.ride
	h.pos = r["b"]["at"] + r["dir"] * LONG * sin(r["a"])


static func ride(g, dt: float) -> void:
	var h = g.hero
	var r: Dictionary = h.ride
	var b: Dictionary = r["b"]
	var x: float = (g.inp["move"] as Vector2).dot(r["dir"])
	var was: float = r["w"]
	r["w"] -= FALL / LONG * sin(r["a"]) * dt
	if absf(x) > 0.3:
		r["w"] += signf(x) * (PUMP if signf(x) == signf(was) else 0.6) * dt      # в такт помогает, против — почти нет
	elif FALL / LONG * (1.0 - cos(r["a"])) + 0.5 * was * was < FALL / LONG * (1.0 - cos(SELF_MOST)):
		r["w"] += (signf(was) if was != 0.0 else 1.0) * SELF * dt
	r["w"] *= 1.0 - 0.10 * dt
	# выше MOST не взлетает. Только на подъёме: в верхней точке скорость гасить нельзя, иначе вор там и застынет
	var full := FALL / LONG * (1.0 - cos(MOST))
	var has: float = 0.5 * r["w"] * r["w"] + FALL / LONG * (1.0 - cos(r["a"]))
	if has > full and r["w"] * r["a"] > 0.0:
		r["w"] = signf(r["w"]) * sqrt(maxf(0.0, 2.0 * (full - FALL / LONG * (1.0 - cos(r["a"])))))
	r["a"] = clampf(r["a"] + r["w"] * dt, -MOST, MOST)
	_place(h)
	if signf(r["w"]) != signf(was):
		g._sfx("creak", null, -9.0 if b["kind"] != "h" else -2.0, 0.15)
	var l := landing(g)
	r["good"] = l["ok"] != "hole"
	r["mark"] = l
	if b["kind"] == "h":
		var had: float = b["worn"]
		b["worn"] += dt
		for k in [0.45, 0.75]:
			if had < ROT * k and b["worn"] >= ROT * k:
				g._sfx("plank", null, -2.0, 0.1)
				g.juice.dust(b["at"] + Vector2(0, -HIGH), 5, Vector2.DOWN, 0.9, Color("a8835a"))
		if b["worn"] >= ROT:
			b["gone"] = MEND
			g._sfx("plank", null, 2.0)
			g.shake = maxf(g.shake, 0.2)
			g.juice.dust(b["at"] + Vector2(0, -HIGH), 12, Vector2.DOWN, 1.4, Color("a8835a"))
			h.ride = null
			return
	# последнее место, куда долетел бы вперёд: пригодится, если отпустит чуть позже
	var ahead := 1.0 if absf(x) <= 0.3 else signf(x)
	var fine: bool = r["good"] and absf(l["at"].x - h.pos.x) > 60.0 and (l["dir"] as Vector2).dot(r["dir"]) * ahead > 0.0
	r["ago"] += dt
	if fine:
		r["ago"] = 0.0
		r["keep"] = l
	var held: bool = g.inp.get("wall", false)
	if held:
		r["armed"] = true
	if r["t"] <= 0.12:
		return
	if g.inp["roll"] or r["armed"] and not held:
		g.inp["roll"] = false
		r["armed"] = false
		if r["want"] < 0.0:
			r["want"] = 0.0
	if r["want"] < 0.0:
		return
	if r["good"]:
		g.Acro.let_go(g, "swing", l)
	elif r["ago"] < LATE and r["want"] == 0.0:
		g.Acro.let_go(g, "swing", r["keep"])
	else:
		r["want"] += dt
		if r["want"] > EARLY:
			g.Acro.let_go(g, "swing", l)


# куда унесёт, если отпустить прямо сейчас
static func fly(r: Dictionary) -> float:
	var v: float = r["w"] * LONG
	var up: float = v * sin(r["a"])
	var high: float = HIGH - LONG * cos(r["a"])
	var t: float = (up + sqrt(maxf(0.0, up * up + 2.0 * FALL * high))) / FALL
	return v * cos(r["a"]) * t * CARRY


# {ok, at} и, если там следующая балка, она сама
static func landing(g) -> Dictionary:
	var h = g.hero
	var r: Dictionary = h.ride
	var d := fly(r)
	var dir: Vector2 = r["dir"] * (1.0 if d >= 0.0 else -1.0)
	var to: Vector2 = h.pos + dir * maxf(absf(d), 24.0)
	var near: Dictionary = g.Acro.snag(g, h.pos, to, r["b"])
	if not near.is_empty():
		return near
	var l: Dictionary = g.Acro.settle(g, h.pos, dir, to)
	l["dir"] = dir
	return l


# ---------- рисунок ----------

static func pose(h) -> Array:
	return ["swing", clampi(roundi((h.ride["a"] / VIEW + 1.0) * 8.0), 0, 16)]


static func draw_hero(g) -> void:
	var h = g.hero
	var p := pose(h)
	g.Acro.by_hand(g, p[0], p[1], (h.ride["dir"] as Vector2).angle(), h.ride["b"]["at"] + Vector2(0, -HIGH + _dip(h.ride["b"], h)))


# балка чуть прогибается под вором
static func _dip(b: Dictionary, h) -> float:
	if h.ride == null or h.ride.get("b") != b:
		return 0.0
	return roundf(3.0 * cos(h.ride["a"]) + (sin(h.t * 60.0) * 2.0 if b["worn"] > ROT * 0.75 else 0.0))


static func _draw(g, c: CanvasItem, b: Dictionary) -> void:
	var rot: bool = b["kind"] == "h"
	var wood := Color("8a5a34") if not rot else Color("6f6250")
	var top := Color("b57c48") if not rot else Color("93866e")
	var x := roundf(b["at"].x)
	var y1 := roundf(b["at"].y - 4.0 - HIGH + _dip(b, g.hero))
	var y0: float = roundf(b["wall"] - HIGH + 24.0) if b["kind"] != "J" else y1 - 48.0
	if b["kind"] == "J":
		for y in [y0 + 6.0, y1 - 6.0]:
			_chain(c, Vector2(x, y), 150.0)
	else:      # гнездо в стене
		c.draw_rect(Rect2(x - 15, y0 - 12, 30, 21), Color("14101a"))
		c.draw_rect(Rect2(x - 12, y0 - 9, 24, 15), Color("5a4a3c"))
	var end := y1
	if b["gone"] > 0.0:      # обломок
		end = y0 + 27.0
	c.draw_rect(Rect2(x - 9, y0, 18, end - y0 + 12), Color("20140f"))
	c.draw_rect(Rect2(x - 6, y0, 12, end - y0), top)
	c.draw_rect(Rect2(x + 3, y0, 3, end - y0), wood)
	for y in range(int(y0) + 15, int(end) - 6, 24):
		c.draw_rect(Rect2(x - 6, y, 3, 9), top.lightened(0.18))
		c.draw_rect(Rect2(x, y + 9, 3, 6), wood)
	if b["gone"] > 0.0:
		for k in 3:
			c.draw_rect(Rect2(x - 6 + k * 4, end - 3, 3, 9 + (k * 7) % 9), top)
		return
	c.draw_rect(Rect2(x - 6, end, 12, 9), wood)
	c.draw_rect(Rect2(x - 3, end + 3, 6, 3), top)
	if rot:      # трещины: чем дольше висит, тем глубже
		var n := 2 + int(4.0 * b["worn"] / ROT)
		for k in n:
			c.draw_rect(Rect2(x - 6 + (k * 5) % 9, y0 + 12 + k * 15, 6, 3), Color("20140f"))
			c.draw_rect(Rect2(x - 3 + (k * 5) % 6, y0 + 15 + k * 15, 3, 6), Color("20140f"))
	else:
		c.draw_rect(Rect2(x - 9, y1 - 12, 18, 6), Color("e8c98c"))      # верёвка, чтобы рука не скользила
		c.draw_rect(Rect2(x - 9, y1 - 9, 18, 3), Color("a8783f"))


static func _chain(c: CanvasItem, from: Vector2, high: float) -> void:
	for k in int(high / 9.0):
		var p := (from + Vector2(0, -9.0 * k - 6.0)).round()
		var a := 1.0 - smoothstep(0.55, 1.0, k * 9.0 / high)
		if k % 2 == 0:
			c.draw_rect(Rect2(p + Vector2(-3, -6), Vector2(6, 12)), Color(0.08, 0.09, 0.12, a))
			c.draw_rect(Rect2(p + Vector2(-1.5, -4), Vector2(3, 8)), Color(0.60, 0.64, 0.70, a))
		else:
			c.draw_rect(Rect2(p + Vector2(-1.5, -6), Vector2(3, 12)), Color(0.42, 0.46, 0.53, a))


static func draw_high(g, c: CanvasItem) -> void:
	var h = g.hero
	if list.is_empty() or h.dead:
		return
	if g.Acro.on(h) and h.ride["what"] == "swing" and h.ride.has("mark"):
		var l: Dictionary = h.ride["mark"]
		var far: float = absf(l["at"].x - h.pos.x)
		if far > 60.0:
			g.Acro.mark(g, c, l["at"] + (Vector2(0, -HIGH + 10.0) if l["ok"] == "bar" else Vector2.ZERO), l["ok"] != "hole")
		if not g.Acro.learned("swing"):
			var at: Vector2 = h.ride["b"]["at"] + Vector2(0, 74)
			if not h.ride["armed"]:      # висит без кнопки: дальше Пробелом
				preload("res://school.gd").keycap(c, ThemeDB.fallback_font, at + Vector2(-40, -20), "ПРОБЕЛ", 1.0 if h.ride["good"] and far > 60.0 else 0.2)
			elif h.ride["good"] and far > 60.0:
				g.Acro.mouse(g, c, at, "Отпусти!", false)
			else:
				preload("res://school.gd").keycap(c, ThemeDB.fallback_font, at + Vector2(-95, -20), "D" if h.ride["dir"].x > 0.0 else "A", 0.5 + 0.5 * sin(g.time * 5.0))
				g.Acro.mouse(g, c, at + Vector2(30, 0), "держи, D быстрее" if h.ride["dir"].x > 0.0 else "держи, A быстрее")
	elif not g.Acro.learned("swing") and h.ride == null and h.roll_t <= 0.0:
		for b in list:
			var v: Vector2 = b["at"] - h.pos
			if v.length() < 330.0 and v.length() > NEAR and v.x * cos(h.face) >= 0.0 and g.Acro.here(g, b["at"]):
				g.Acro.mouse(g, c, b["at"] + Vector2(0, 40), "держи: схватишься")
				return
