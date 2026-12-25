extends RefCounted
# Скат по канату на руках: держи правую кнопку у столбика — вор схватится и поедет вниз через весь провал, всё быстрее.
# Поперёк дороги балки: перед каждой Пробел поджимает ноги. Не успел — балка сбивает в яму. Отпустил кнопку — сорвался сам.
# Новый: буквы z (канат) и Z (балка под ним) подряд в ROOMS (vaults.gd).
const TS := 48.0
const Pix := preload("res://pix.gd")
const TOP := 132.0             # высота каната у начала
const LOW := 104.0             # и у конца
const FEET := 74.0             # от рук до ступней
const SLOW := 120.0
const FAST := 310.0
const PULL := 190.0
const TUCK := 0.52             # столько ноги поджаты
const REST := 0.16             # и столько нельзя поджать снова
const NEAR := 26.0             # на таком расстоянии балка бьёт по ногам
const REACH := 120.0

static var list: Array = []


# a, b — края провала, beams — где на дороге балки
static func add(g, a: Vector2, b: Vector2, beams: Array) -> void:
	var l := {"a": a + Vector2(-26, 0), "b": b + Vector2(40, 0), "beams": beams}
	list.append(l)
	for x: float in beams:
		var p: Dictionary = g._prop("acro_beam", x / TS - g.build_off.x, a.y / TS - g.build_off.y - 0.1, [], false, "deco")
		p["draw"] = func(c, _p): _draw_beam(g, c, l, x)
	var n := maxi(1, roundi((l["b"].x - l["a"].x) / 200.0))      # кусками: виден, даже когда середина за экраном
	for k in n:
		var at: Vector2 = l["a"].lerp(l["b"], (k + 0.5) / n)
		var p: Dictionary = g._prop("acro_reel", at.x / TS - g.build_off.x, at.y / TS - g.build_off.y - 0.05, [], false, "deco")
		p["draw"] = func(c, _p): _draw(g, c, l, float(k) / n, float(k + 1) / n)


# высота каната над полом: u от 0 до 1
static func high(l: Dictionary, x: float) -> float:
	var u := clampf((x - l["a"].x) / (l["b"].x - l["a"].x), 0.0, 1.0)
	return lerpf(TOP, LOW, u) - 5.0 * sin(u * PI)


# верх балки: чуть выше ступней того, кто ног не поджал
static func beam_top(l: Dictionary, x: float) -> float:
	return high(l, x) - FEET + 9.0


static func tick(g) -> bool:
	var h = g.hero
	if list.is_empty() or not g.inp.get("wall", false) or h.ride != null or h.dead or h.hurt_t > 0.0 or h.roll_t > 0.0 or h.atk_t > 0.0 or h.faint_t > 0.0 or h.carry != null:
		return false
	var move: Vector2 = g.inp["move"]
	if move.length() < 0.1 and not g.inp.get("throw", false):
		return false
	var dir := move.normalized() if move.length() > 0.1 else Vector2.from_angle(h.face)
	for l in list:
		var to: Vector2 = l["a"] + Vector2(74, 0)
		var v: Vector2 = to - h.pos
		if dir.x > 0.5 and v.x > 8.0 and v.length() < REACH and h.pos.x > l["a"].x - 30.0:
			g.Acro.leap_to(g, v.normalized(), to, "reel", {"l": l})
			return true
	return false


static func caught(g, w: Dictionary) -> bool:
	var h = g.hero
	if not g.inp.get("wall", false):
		return false
	g.Acro.hold(g, "reel", {"l": w["l"], "v": SLOW, "tuck": 0.0, "rest": 0.0, "k": 0.0, "hum": 0.0, "past": 0})
	h.pos.y = w["l"]["a"].y
	h.face = 0.0
	g._sfx("rope", null, 0.0)
	return true


static func eye(h) -> Vector2:
	return h.pos + Vector2(110.0 * smoothstep(0.0, 0.8, h.ride["t"]), 0)      # смотрит вперёд: балку видно заранее


# сколько до следующей балки, INF — больше нет
static func ahead(h) -> float:
	for x: float in h.ride["l"]["beams"]:
		if x > h.pos.x - NEAR:
			return x - h.pos.x
	return INF


static func ride(g, dt: float) -> void:
	var h = g.hero
	var r: Dictionary = h.ride
	var l: Dictionary = r["l"]
	r["v"] = minf(FAST, r["v"] + PULL * dt)
	var was: float = h.pos.x
	h.pos.x += r["v"] * dt
	if r["tuck"] > 0.0:
		r["tuck"] = maxf(0.0, r["tuck"] - dt)
		if r["tuck"] == 0.0:
			r["rest"] = REST
	else:
		r["rest"] = maxf(0.0, r["rest"] - dt)
	if g.inp["roll"]:
		g.inp["roll"] = false
		if r["tuck"] <= 0.0 and r["rest"] <= 0.0:
			r["tuck"] = TUCK
			g._sfx("sw_light", null, -8.0, 0.1)
	r["k"] = move_toward(r["k"], 1.0 if r["tuck"] > 0.0 else 0.0, dt * 9.0)
	r["hum"] += dt
	if r["hum"] > 0.30:      # канат свистит под ладонями
		r["hum"] = 0.0
		g._sfx("rope", null, lerpf(-10.0, -5.0, r["v"] / FAST), 0.12)
	for x: float in l["beams"]:
		if absf(x - h.pos.x) < NEAR and r["k"] < 0.55:
			_hit(g, x)
			return
		if was <= x + NEAR and h.pos.x > x + NEAR:
			r["past"] += 1
	if h.pos.x >= l["b"].x - 14.0:      # доехал до столбика
		h.ride = null
		g.Acro.well("reel")
		g.Leaps.drop(g, true)
		h.face = 0.0
		h.leap["drop"] = high(l, h.pos.x) - FEET
		h.leap["v"] = Vector2(r["v"] * 0.55, 0)
		return
	if r["t"] > 0.15 and not g.inp.get("wall", false):
		var dir := Vector2.RIGHT
		var to: Vector2 = h.pos + dir * (60.0 + r["v"] * 0.35)
		h.ride = null
		g.Acro.throw_off(g, dir, to)


static func _hit(g, x: float) -> void:
	var h = g.hero
	h.ride = null
	h.pos.x = x - NEAR
	g._sfx("body", null, 2.0)
	g._sfx("plank", null, -2.0)
	g.shake = maxf(g.shake, 0.3)
	g._float("Ноги!", h.pos + Vector2(-24, -120), Color("ffd08a"))


# ---------- рисунок ----------

static func pose(h) -> Array:
	return ["reel", clampi(roundi(h.ride["k"] * 8.0), 0, 8)]


static func draw_hero(g) -> void:
	var h = g.hero
	var p := pose(h)
	g.Acro.by_hand(g, p[0], p[1], 0.0, h.pos + Vector2(0, -high(h.ride["l"], h.pos.x) + 4.0 + roundf(sin(h.t * 21.0) * 1.5)))


# под вором канат углом вниз
static func _dip(g, l: Dictionary, x: float) -> float:
	var h = g.hero
	if not g.Acro.on(h) or h.ride["what"] != "reel" or h.ride["l"] != l:
		return 0.0
	var u: float = (x - l["a"].x) / (l["b"].x - l["a"].x)
	var me: float = clampf((h.pos.x - l["a"].x) / (l["b"].x - l["a"].x), 0.02, 0.98)
	return 7.0 * (u / me if u < me else (1.0 - u) / (1.0 - me)) * sin(me * PI)


static func _draw(g, c: CanvasItem, l: Dictionary, u0: float, u1: float) -> void:
	for side in 2:      # столбики по концам
		if side == 0 and u0 > 0.0 or side == 1 and u1 < 1.0:
			continue
		var s: Vector2 = l["a"] if side == 0 else l["b"]
		var tall := TOP if side == 0 else LOW
		c.draw_rect(Rect2(s + Vector2(-9, -tall - 12), Vector2(18, tall + 15)), Color("20140f"))
		c.draw_rect(Rect2(s + Vector2(-6, -tall - 9), Vector2(12, tall + 9)), Color("8a5a34"))
		c.draw_rect(Rect2(s + Vector2(-6, -tall - 9), Vector2(3, tall + 9)), Color("b57c48"))
		for y in [tall + 3.0, tall - 6.0]:
			c.draw_rect(Rect2(s + Vector2(-9, -y), Vector2(18, 6)), Color("e8c98c"))
			c.draw_rect(Rect2(s + Vector2(-9, -y + 3), Vector2(18, 3)), Color("a8783f"))
	var pts := PackedVector2Array()
	for k in 9:
		var x := lerpf(l["a"].x, l["b"].x, lerpf(u0, u1, k / 8.0))
		pts.append(Vector2(x, l["a"].y - high(l, x) + _dip(g, l, x)))
	c.draw_polyline(pts, Color("20140f"), 8.0)
	c.draw_polyline(pts, Color("a8783f"), 5.0)
	c.draw_polyline(pts, Color("e8c98c"), 2.0)


# балка лежит на каменном столбе, что поднялся из ямы: канат над ней, ноги как раз на её высоте
static func _draw_beam(_g, c: CanvasItem, l: Dictionary, x: float) -> void:
	var y: float = roundf(l["a"].y - beam_top(l, x))
	var foot: float = l["a"].y + 54.0
	for k in int((foot - y) / 12.0) + 1:
		var at := y + 15.0 + k * 12.0
		var dark := smoothstep(l["a"].y - 18.0, foot, at)
		var odd := k % 2 == 0
		c.draw_rect(Rect2(x - 15, at, 30, 12), Color("1a1418").lerp(Color("040609"), dark))
		c.draw_rect(Rect2(x - 12, at, 24, 9), Color("857a68").lerp(Color("040609"), dark))
		c.draw_rect(Rect2(x - 12, at, 24, 3), Color("a89c86").lerp(Color("040609"), dark))
		c.draw_rect(Rect2(x - 3 if odd else x + 3, at, 3, 9), Color("4c4438").lerp(Color("040609"), dark))
	c.draw_rect(Rect2(x - 27, y - 3, 54, 21), Color("20140f"))
	c.draw_rect(Rect2(x - 24, y, 48, 15), Color("8f6a48"))
	c.draw_rect(Rect2(x - 24, y, 48, 6), Color("c09a6c"))
	for k in 3:      # красные полосы: сюда ногами нельзя
		c.draw_rect(Rect2(x - 21 + k * 17, y, 9, 15), Color("b8402e"))
		c.draw_rect(Rect2(x - 21 + k * 17, y, 9, 6), Color("e06a50"))


static func draw_high(g, c: CanvasItem) -> void:
	var h = g.hero
	if list.is_empty() or h.dead or g.Acro.learned("reel"):
		return
	var beat := 0.5 + 0.5 * sin(g.time * 5.0)
	if g.Acro.on(h) and h.ride["what"] == "reel":
		var far := ahead(h)
		if far == INF:
			return
		var now: bool = far < h.ride["v"] * 0.36 and h.ride["tuck"] <= 0.0
		var at: Vector2 = h.pos + Vector2(-60, 34)
		var w := 238.0
		c.draw_rect(Rect2(at + Vector2(-8, -8), Vector2(w, 50)), Color(0.06, 0.05, 0.09, 0.72))
		var kw: float = preload("res://school.gd").keycap(c, ThemeDB.fallback_font, at, "ПРОБЕЛ", 1.0 if now else 0.0)
		c.draw_string(ThemeDB.fallback_font, at + Vector2(kw + 10.0, 22), "Ноги!" if now else "перед балкой", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("ff9a6a") if now else Color("ffe9b8"))
	elif h.ride == null and h.roll_t <= 0.0:
		for l in list:
			if absf(l["a"].x - h.pos.x) < 260.0 and g.Acro.here(g, l["a"]) and h.pos.x < l["a"].x + 60.0:
				preload("res://school.gd").keycap(c, ThemeDB.fallback_font, l["a"] + Vector2(-34, 34), "D", beat)
				g.Acro.mouse(g, c, l["a"] + Vector2(110, 54), "держи: поедешь")
