extends RefCounted
# Крюк с верёвкой. Правая кнопка, когда кольцо в круге прицела: раскрутил, бросил, крюк летит дугой и тянет верёвку.
#   Попал: верёвка натянулась, рванул вора к кольцу, он качается. Держишь кнопку — висишь, отпустил — летишь по инерции.
#   Просто щёлкнул (или E) — вор сам спрыгнет, когда долетит. Клавиши раскачивают, Пробел отпускает раньше.
#   Промахнулся или не достал: крюк падает, вор его сматывает. Шаг в сторону смотку не ждёт.
# Кольцо — предмет с полем grip: {"high": высота, "kind": "swing" | "roof"}. swing — над пустотой, roof — на стене, по верёвке на крышу (rooftops.gd).
# Всё считается по-настоящему: крюк, вор и узлы верёвки — точки (x, y, высота), их тянет вниз и держит длина верёвки.
# Движения вора: hookspin, hookthrow, hookpull, hookwind, ropeswing, ropewalk (tools/blender/moves.py, ROPE).
const Pix := preload("res://pix.gd")
const TS := 48.0
const G := 1150.0
const SPIN := 0.26              # раскрутка, меньше нельзя
const CAST := 0.26              # бросок от замаха до пустой руки
const LOOSE := 0.10             # на этой доле броска крюк уходит из руки
const REACH := 226.0            # досюда крюк долетает
const SEE := 430.0              # кольца видно подсвеченными отсюда
const LONG := 108.0             # до стольких вор подтягивается, пока качается
const FEET := 64.0              # от верхней ладони до подошв
const MOST := 1.18
const CARRY := 1.12
const PUMP := 330.0
const N := 15                   # узлов в верёвке
const VIEW := 80.0 * PI / 180.0
const GOLD := Color("ffd76a")
const GREY := Color("a8a49c")

static var loose := {}          # крюк, который сматывается уже на ходу
static var mate := {}           # крюк друга: что рисовать у него
static var mate_perch := 0.0    # друг стоит на краю крыши
static var mate_z := 0.0        # на какой высоте его рисовать сейчас
static var _seen := [-1, []]


static func own(g) -> bool:
	return g.Siab.hook


static func on(h) -> bool:
	return h.ride != null and h.ride.get("how", "") == "hook"


# стоит на земле с крюком в руке: его видно и слышно, как любого
static func open(h) -> bool:
	return on(h) and h.ride["step"] in ["spin", "cast", "wind", "yank"]


static func clear() -> void:
	loose = {}
	mate = {}
	mate_perch = 0.0
	mate_z = 0.0
	_seen = [-1, []]


# ---------- кольца ----------

static func rings(g) -> Array:
	var now := int(g.time * 5.0)
	if _seen[0] != now:
		_seen = [now, g.props.filter(func(p): return p.has("grip") and not p.get("gone", false))]
	return _seen[1]


static func tip(p: Dictionary) -> Vector3:
	return Vector3(p["pos"].x, p["pos"].y, p["grip"]["high"])


static func scr(v: Vector3) -> Vector2:
	return Vector2(v.x, v.y - v.z)


static func flat(v: Vector3) -> Vector2:
	return Vector2(v.x, v.y)


# дорога от вора до кольца чистая: стена не пускает, кроме той, на которой само кольцо
static func clean(g, from: Vector2, p: Dictionary) -> bool:
	var to: Vector2 = p["grip"].get("foot", p["pos"])
	var far := from.distance_to(to)
	for k in int(far / 12.0):
		if g._blocked(from.lerp(to, k * 12.0 / far), 5.0):
			return false
	return true


static func reaches(g, p: Dictionary) -> bool:
	return g.hero.pos.distance_to(p["grip"].get("foot", p["pos"])) <= float(p["grip"].get("reach", REACH)) and clean(g, g.hero.pos, p)


# на какое кольцо показывает мышь. Для E — просто ближайшее, до которого достанет
static func pick(g, by_hand := true) -> Dictionary:
	var h = g.hero
	var best := {}
	var top := 1e9
	var hand: Vector2 = h.pos + Vector2(0, -50)
	var aim: Vector2 = g.inp["aim"]
	for p in rings(g):
		var o := scr(tip(p))
		var far: float = h.pos.distance_to(p["pos"])
		if far > (SEE if by_hand else REACH) or not by_hand and not reaches(g, p):
			continue
		var off: float = far
		if by_hand:
			off = minf(aim.distance_to(o), aim.distance_to(p["pos"]))
			if off > 100.0 and absf(angle_difference(hand.angle_to_point(o), hand.angle_to_point(aim))) > 0.42 and absf(angle_difference(h.pos.angle_to_point(p["pos"]), hand.angle_to_point(aim))) > 0.42:
				continue
		if off < top:
			top = off
			best = p
	return best


# щитоносец под мышью, не вплотную: щит сдёрнуть
static func bearer(g):
	var h = g.hero
	for e in g.enemies:
		if e.dead or e.type != "shield" or e.brk_t > 0.0 or g.Copper._big(e) or float(e.job.get("unhooked", -99.0)) > g.time:
			continue
		var d: float = e.pos.distance_to(h.pos)
		if d > 104.0 and d < 250.0 and minf(g.inp["aim"].distance_to(e.pos), g.inp["aim"].distance_to(e.pos + Vector2(0, -44))) < 52.0 and not _walls(g, h.pos, e.pos):
			return e
	return null


static func _walls(g, a: Vector2, b: Vector2) -> bool:
	var far := a.distance_to(b)
	return range(1, int(far / 12.0)).any(func(k): return g._blocked(a.lerp(b, k * 12.0 / far), 5.0))


# ---------- кнопка ----------

static func hands(g) -> bool:
	var h = g.hero
	return h.ride == null and h.rope == null and h.hide == null and h.roll_t <= 0.0 and h.atk_t <= 0.0 and not h.dead and h.hurt_t <= 0.0 and h.faint_t <= 0.0 and h.carry == null and h.steal == null \
		and h.pick == null and h.trade == null and h.numb_t <= 0.0 and g.Talk.on == null and g.hero_drag == null


# каждый кадр до шага вора
static func tick(g, dt: float) -> void:
	_drag(g, dt)
	mate_tick(g, dt)
	for p in rings(g):      # кольцо качается после рывка
		if float(p["grip"].get("jig", 0.0)) > 0.0:
			p["grip"]["jig"] = maxf(0.0, p["grip"]["jig"] - dt)
	if not g.inp.get("throw", false) or not own(g) or not hands(g):
		return
	var e = bearer(g)
	if e != null:
		start(g, {}, true, e)
	else:
		var p := pick(g)
		if p.is_empty() or p["grip"]["kind"] == "roof" and g.hero.pos.distance_to(p["grip"]["foot"]) > REACH * 1.3:      # до стены далеко: кнопка про бег по стене
			return
		if g.enemies.any(func(q): return not q.dead and q.state == "chase" and q.pos.distance_to(g.hero.pos) < 110.0):      # враг вплотную: кнопка про блок
			return
		start(g, p, true)
	g.inp["throw"] = false
	g.inp["wall"] = false
	g.hero.grip = false


static func start(g, p: Dictionary, held: bool, foe = null) -> void:
	var h = g.hero
	g._leave_everything()
	h.kb = Vector2.ZERO
	h.grip = false
	h.charge = 0.0
	loose = {}
	h.ride = {"how": "hook", "step": "spin", "t": 0.0, "a": 0.0, "w": 13.0, "ring": p, "foe": foe, "held": held, "armed": held, "hook": Vector3.ZERO, "hv": Vector3.ZERO, "rope": [], "len": 40.0, "turn": 0.0, "walk": Vector2.ZERO}
	_face(g)


static func goal(g) -> Vector3:
	var r: Dictionary = g.hero.ride
	if r["foe"] != null:
		return Vector3(r["foe"].pos.x, r["foe"].pos.y, 44.0)
	return tip(r["ring"])


static func _face(g) -> void:
	g.hero.face = (flat(goal(g)) - g.hero.pos).angle()


# Пробел, удар, рана или шаг: крюк бросил, руки свободны
static func drop(g) -> void:
	var h = g.hero
	var r: Dictionary = h.ride
	if not r["rope"].is_empty() and r["step"] != "spin":
		loose = {"rope": r["rope"], "hook": r["hook"], "hv": Vector3(r["hv"].x * 0.2, r["hv"].y * 0.2, 0.0), "len": r["len"], "t": 0.0, "ring": r["step"] in ["swing", "yank", "up"]}
	h.ride = null


# ---------- каждый кадр, пока вор занят крюком. Зовёт tricks.ride ----------

static func ride(g, dt: float) -> void:
	var h = g.hero
	var r: Dictionary = h.ride
	r["t"] += dt
	h.moving = false
	h.sneaking = false
	h.crowd = false
	h.roll_t = 0.0
	h.kb = Vector2.ZERO
	if h.hurt_t > 0.0 and open(h):
		drop(g)
		return
	match r["step"]:
		"spin": _spin(g, r, dt)
		"cast": _cast(g, r, dt)
		"wind": _wind(g, r, dt)
		"yank": _yank(g, r, dt)
		"swing": _swing(g, r, dt)
		"fly": _fly(g, r, dt)
		"land": _land(g, r, dt)
		"lip": _lip(g, r, dt)
		"fall": _fall(g, r, dt)
		"up": g.Rooftops.climb(g, r, dt)
	if h.ride != null and h.ride == r and r["step"] in ["cast", "wind", "yank", "swing", "up"]:
		rope(g, r["rope"], palm(g), r["hook"], r["len"] if r["step"] != "swing" else 0.0, dt)


static func _go(r: Dictionary, step: String) -> void:
	r["step"] = step
	r["t"] = 0.0


# где верхняя ладонь: точка с высотой
static func palm(g) -> Vector3:
	var h = g.hero
	if on(h) and h.ride["step"] == "swing":
		return h.ride["p"]
	var act := pose(h)
	var up: float = h.ride.get("z", 0.0) if on(h) else 0.0
	var at: Vector2 = g._hand(_style(g), act[0], act[1], h.face, h.pos)
	return Vector3(at.x, h.pos.y, h.pos.y - at.y + up)


static func _style(g) -> String:
	return g._hero_style().trim_suffix("_torch")


# раскрутка: крюк ходит кругом у плеча, всё быстрее. Идти можно, но медленно
static func _spin(g, r: Dictionary, dt: float) -> void:
	var h = g.hero
	var held: bool = g.inp.get("wall", false)
	if not held and r["t"] > 0.05:
		r["held"] = false
	if g.inp["roll"] or g.inp["attack"] or r["foe"] != null and r["foe"].dead:
		g.inp["roll"] = false
		drop(g)
		return
	r["w"] = minf(24.0, r["w"] + 34.0 * dt)
	r["a"] += r["w"] * dt
	if int(r["a"] / TAU) != int(r["turn"]):
		r["turn"] = int(r["a"] / TAU)
		g._sfx("sw_light", null, -9.0, 0.12)
	var move: Vector2 = g.inp["move"]
	r["walk"] = Vector2.ZERO
	if move.length() > 0.2:
		r["walk"] = move.normalized()
		h.pos = g._slide(h.pos, r["walk"] * 112.0 * dt, 13.0)
		h.gait += dt * 9.0
		h.moving = true
	if held and r["foe"] == null:      # держит кнопку: можно выбрать другое кольцо
		var p := pick(g)
		if not p.is_empty():
			r["ring"] = p
	_face(g)
	var d := Vector2.from_angle(h.face)
	var wide: float = minf(30.0, 20.0 + r["t"] * 34.0)
	r["hook"] = palm(g) + Vector3(d.x * cos(r["a"]), d.y * cos(r["a"]), -sin(r["a"])) * wide
	if r["t"] < SPIN:
		return
	var good: bool = r["foe"] != null or reaches(g, r["ring"])
	if good or not held:
		r["good"] = good
		_go(r, "cast")


# бросок: рука уходит вперёд, крюк летит дугой, верёвка бежит за ним
static func _cast(g, r: Dictionary, dt: float) -> void:
	var h = g.hero
	if not g.inp.get("wall", false):
		r["held"] = false
	var was: float = r["t"] - dt
	if was < LOOSE:
		var d := Vector2.from_angle(h.face)
		var far := Vector3(d.x, d.y, 0.0)
		r["hook"] = palm(g) + (far * -20.0 + Vector3(0, 0, 14)) if r["t"] < LOOSE * 0.6 else palm(g) + far * 12.0 + Vector3(0, 0, 10)
		if r["t"] < LOOSE:
			return
		var from := palm(g)
		var to := goal(g)
		if not r["good"]:      # не достаёт: докуда хватит верёвки или до первой стены
			var way: Vector2 = (flat(to) - h.pos).normalized()
			var most := 0.0
			while most < REACH - 24.0 and not g._blocked(h.pos + way * (most + 14.0), 5.0):
				most += 8.0
			to = Vector3(h.pos.x + way.x * most, h.pos.y + way.y * most, 26.0)
		r["hook"] = from
		r["to"] = to
		r["time"] = 0.15 + from.distance_to(to) / 1250.0
		r["fly"] = 0.0
		r["hv"] = (to - from) / r["time"] + Vector3(0, 0, 0.5 * G * r["time"])
		r["rope"] = _lay(from, from)
		g._sfx("throw", null, 0.0)
		g._sfx("rope", null, -8.0)
		if r["foe"] == null:
			g.net.acts.tell(g, "hook", "", flat(to), to.z * (-1.0 if r["ring"]["grip"]["kind"] == "roof" else 1.0), r["good"])
	r["fly"] += dt
	if r["foe"] != null and not r["foe"].dead:      # щит не стоит на месте
		r["to"] = goal(g)
		r["hv"] = (r["to"] - r["hook"]) / maxf(0.02, r["time"] - r["fly"] + dt) + Vector3(0, 0, 0.5 * G * maxf(0.0, r["time"] - r["fly"]))
	r["hook"] += r["hv"] * dt
	r["hv"].z -= G * dt
	r["len"] = palm(g).distance_to(r["hook"]) * 1.10 + 10.0
	if r["fly"] < r["time"]:
		return
	r["hook"] = r["to"]
	if not r["good"]:
		g._sfx("clash", null, -8.0)
		g.juice.dust(flat(r["to"]), 4, Vector2.ZERO, 0.8)
		r["hv"] = Vector3(r["hv"].x * -0.12, r["hv"].y * -0.12, 60.0)
		r["len"] = palm(g).distance_to(r["hook"]) * 1.12 + 20.0
		if r["foe"] == null and not g.Acro.learned("hook"):
			g._float("Далеко", h.pos + Vector2(-26, -118), GREY)
		_go(r, "wind")
		return
	if r["foe"] != null:
		_shield(g, r)
		return
	_caught(g, r)


static func _caught(g, r: Dictionary) -> void:
	r["ring"]["grip"]["jig"] = 0.7
	g._sfx("chain", null, 0.0)
	g._sfx("clash", null, -6.0)
	g.juice.sparks(scr(r["hook"]), PI / 2.0, 6)
	r["hv"] = Vector3.ZERO
	_go(r, "yank")


# сдёрнул щит: стражник без щита, оглушить так нельзя
static func _shield(g, r: Dictionary) -> void:
	var e = r["foe"]
	var h = g.hero
	r["good"] = false
	r["hv"] = (Vector3(h.pos.x, h.pos.y, 40.0) - r["hook"]) * 1.4
	r["len"] = palm(g).distance_to(r["hook"]) * 1.02
	if not e.dead and e.pos.distance_to(h.pos) < 290.0:
		e.brk_t = maxf(e.brk_t, 4.0)
		e.job["unhooked"] = g.time + 9.0
		e.kb += (h.pos - e.pos).normalized() * 190.0
		if e.state != "chase":
			g._alarm(e.pos, 4.0, e)
		g._sfx("clash", e.pos, 0.0)
		g.juice.sparks(e.pos + Vector2(0, -44), (h.pos - e.pos).angle(), 9)
		g._float("Сбил щит!", e.pos + Vector2(-50, -112), GOLD)
	_go(r, "wind")


# мимо: крюк лежит, вор перебирает верёвку руками
static func _wind(g, r: Dictionary, dt: float) -> void:
	_tumble(g, r, dt, 560.0 if r["t"] > 0.16 else 0.0, palm(g))
	if r["len"] < 26.0 or r["t"] > 1.1:
		g.hero.ride = null
	elif g.inp["move"].length() > 0.2 or g.inp["roll"] or g.inp["attack"] or g.inp["throw"]:
		drop(g)


# крюк без руки: падает, скачет по мостовой, волочится за верёвкой
static func _tumble(g, r: Dictionary, dt: float, pull: float, hand: Vector3) -> void:
	var o: Vector3 = r["hook"]
	r["hv"].z -= G * dt
	o += r["hv"] * dt
	var floor_z: float = -150.0 if g.parkour.at(flat(o)) else (g.Rooftops.HIGH if g.Rooftops.on(g.hero) else 3.0)
	if o.z < floor_z:
		o.z = floor_z
		if r["hv"].z < -140.0:
			g._sfx("chain", null, -12.0, 0.2)
			r["hv"] = Vector3(r["hv"].x * 0.4, r["hv"].y * 0.4, -r["hv"].z * 0.32)
		else:
			r["hv"] = Vector3(r["hv"].x * 0.8, r["hv"].y * 0.8, 0.0)
	r["len"] = maxf(10.0, r["len"] - pull * dt)
	var away := o - hand
	if away.length() > r["len"]:
		o = hand + away.normalized() * r["len"]
	r["hook"] = o


# рывок: верёвка натянулась, вор откинулся и оттолкнулся
static func _yank(g, r: Dictionary, _dt: float) -> void:
	var h = g.hero
	if not g.inp.get("wall", false):
		r["held"] = false
	r["len"] = lerpf(palm(g).distance_to(r["hook"]) * 1.08, palm(g).distance_to(r["hook"]), clampf(r["t"] / 0.08, 0.0, 1.0))
	if r["t"] < 0.20:
		return
	if r["ring"]["grip"]["kind"] == "roof":
		_go(r, "up")
		g.Rooftops.leave_ground(g, r)
		return
	var way: Vector2 = (r["ring"]["pos"] - h.pos).normalized()
	r["dir"] = way
	r["p"] = palm(g)
	r["v"] = Vector3(way.x * 215.0, way.y * 215.0, 150.0)
	r["armed"] = r["held"]
	r["want"] = -1.0
	r["ago"] = 9.0
	r["from"] = h.pos
	g.juice.dust(h.pos, 6, -way, 1.0)
	g._sfx("creak", null, -4.0, 0.1)
	_go(r, "swing")


# ---------- качается ----------

static func angle(r: Dictionary) -> float:
	var a: Vector3 = r["hook"]
	var p: Vector3 = r["p"]
	return atan2((flat(p) - flat(a)).dot(r["dir"]), a.z - p.z)


static func _swing(g, r: Dictionary, dt: float) -> void:
	var h = g.hero
	var a: Vector3 = r["hook"]
	var p: Vector3 = r["p"]
	var v: Vector3 = r["v"]
	var before := signf(angle(r))
	r["len"] = maxf(LONG, minf(r["len"], p.distance_to(a) + 2.0) - 330.0 * dt)
	var move: Vector2 = g.inp["move"]
	var steps := maxi(1, ceili(dt * 180.0))
	var d := dt / steps
	for k in steps:
		v.z -= G * d
		if move.length() > 0.2:
			v += Vector3(move.x, move.y, 0.0) * PUMP * d * (1.0 if flat(v).dot(move) > 0.0 else 0.45)
		elif p.z < a.z - r["len"] * cos(0.98) and flat(v).length() > 12.0 and _force(v, p, a) < G * LONG * (1.0 - cos(1.0)):      # сам себя раскачивает
			var f := flat(v).normalized() * 150.0 * d
			v += Vector3(f.x, f.y, 0.0)
		p += v * d
		var off := p - a
		if off.length() > r["len"]:
			var n := off.normalized()
			p = a + n * r["len"]
			v -= n * maxf(0.0, v.dot(n))
		v *= 1.0 - 0.05 * d
	# выше плеча кольца не взлетает
	var lean := acos(clampf((a.z - p.z) / maxf(1.0, p.distance_to(a)), -1.0, 1.0))
	if lean > MOST and v.z > 0.0:
		v *= maxf(0.0, 1.0 - 14.0 * dt)
	if g._blocked(flat(p), 12.0):      # стукнулся о стену: оттолкнулся ногами
		p.x = h.pos.x
		p.y = h.pos.y
		v = Vector3(v.x * -0.45, v.y * -0.45, v.z)
		g._sfx("thud", null, -8.0)
	r["p"] = p
	r["v"] = v
	h.pos = flat(p)
	h.face = r["dir"].angle()
	if signf(angle(r)) != before:
		g._sfx("creak", null, -8.0, 0.15)
		g._sfx("sw_light", null, -14.0)
	_when(g, r, dt)


static func _force(v: Vector3, p: Vector3, a: Vector3) -> float:
	return 0.5 * v.length_squared() + G * (p.z - (a.z - LONG))


# куда унесёт, если отпустить сейчас
static func landing(g, r: Dictionary) -> Dictionary:
	var p: Vector3 = r["p"]
	var v: Vector3 = r["v"]
	var foot := p.z - FEET
	var t := (v.z + sqrt(maxf(0.0, v.z * v.z + 2.0 * G * maxf(foot, 0.0)))) / G
	var dir: Vector2 = r["dir"] * (1.0 if flat(v).dot(r["dir"]) >= 0.0 else -1.0)
	if flat(v).length() > 40.0:
		dir = flat(v).normalized()
	var to := flat(p) + flat(v) * maxf(t, 0.12) * CARRY
	if g.Siab.on(g) or g.Vaults.on(g):
		var l: Dictionary = g.Acro.settle(g, flat(p), dir, to)
		l["dir"] = dir
		return l
	return {"ok": "firm", "at": to, "dir": dir}


static func _when(g, r: Dictionary, dt: float) -> void:
	var h = g.hero
	var l := landing(g, r)
	r["mark"] = l
	var away: float = (l["at"] - r["from"]).dot(r["dir"])
	var gap: float = (r["ring"]["pos"] - r["from"]).dot(r["dir"])
	var fine: bool = l["ok"] != "hole" and absf(away - gap) > 60.0
	r["good"] = fine
	r["ago"] += dt
	if fine and (away - gap > 0.0) == (flat(r["v"]).dot(r["dir"]) > 0.0):
		r["ago"] = 0.0
		r["keep"] = l
	var held: bool = g.inp.get("wall", false)
	if held:
		r["armed"] = true
	if g.inp["roll"] or r["armed"] and not held:
		g.inp["roll"] = false
		r["armed"] = false
		if r["t"] < 0.3 and angle(r) < 0.0:      # отпустил, едва повис: дальше сам, как от щелчка
			r["held"] = false
		elif r["want"] < 0.0:
			r["want"] = 0.0
			r["held"] = true
	elif not held and not r["held"] and fine and away > gap and l["ok"] == "firm" and angle(r) > 0.42:
		let_go(g, l)      # щёлкнул и смотрит: спрыгнет сам
		return
	if r["t"] > 12.0 and r["want"] < 0.0 and fine:
		r["want"] = 0.0
	if r["want"] < 0.0:
		return
	if fine:
		let_go(g, l)
	elif r["ago"] < 0.2 and r["want"] == 0.0:
		let_go(g, r["keep"])
	else:      # отпустил рано: додержится до твёрдого, но недолго
		r["want"] += dt
		if r["want"] > 0.38:
			let_go(g, l)


static func let_go(g, l: Dictionary) -> void:
	var h = g.hero
	var r: Dictionary = h.ride
	var p: Vector3 = r["p"]
	h.face = (l["dir"] as Vector2).angle()
	r["ring"]["grip"]["jig"] = 0.5
	loose = {"rope": r["rope"], "hook": r["hook"], "hv": Vector3(0, 0, 40), "len": p.distance_to(r["hook"]) + 8.0, "t": 0.0, "ring": true}
	r["rope"] = []
	g._sfx("rope", null, -4.0)
	g.net.acts.tell(g, "hook_off")
	r["z"] = p.z - FEET
	r["a0"] = flat(p)
	r["land"] = l
	var way: float = flat(p).distance_to(l["at"])
	r["time"] = clampf(way / maxf(170.0, flat(r["v"]).length() * CARRY), 0.22, 0.62)
	r["vz"] = (0.5 * G * r["time"] * r["time"] - r["z"]) / r["time"]
	r["z0"] = r["z"]
	if l["ok"] == "hole":
		_go(r, "fall")
		r["vz"] = r["v"].z
		return
	if l["ok"] == "lip":
		r["vz"] = (0.5 * G * r["time"] * r["time"] - r["z"] - 46.0) / r["time"]
	g.Acro.well("hook")
	_go(r, "fly")


# летит по инерции: не прямой линией, а той дугой, что набрал на верёвке
static func _fly(g, r: Dictionary, _dt: float) -> void:
	var h = g.hero
	var t: float = minf(r["t"], r["time"])
	h.pos = (r["a0"] as Vector2).lerp(r["land"]["at"], t / r["time"])
	r["z"] = r["z0"] + r["vz"] * t - 0.5 * G * t * t
	if r["t"] < r["time"]:
		return
	if r["land"]["ok"] == "lip":
		g._sfx("body", null, -4.0)
		_go(r, "lip")
		return
	r["z"] = 0.0
	g._sfx("land", null, 0.0)
	g._noise(h.pos, 4.0 * g._quiet_k(), true)
	g.juice.dust(h.pos, 8, Vector2.ZERO, 1.2, g._dust_col(h.pos))
	g.fx.ring_dust(h.pos, 6, 90.0)
	g.juice.bump(Vector2.DOWN, 2.0)
	_go(r, "land")


# присел и встал. Клавиша или Пробел — побежал сразу
static func _land(g, r: Dictionary, _dt: float) -> void:
	if r["t"] > 0.34 or r["t"] > 0.07 and (g.inp["move"].length() > 0.2 or g.inp["roll"] or g.inp["attack"]):
		g.hero.ride = null


# чуть не долетел: повис на краю и вылез
static func _lip(g, r: Dictionary, _dt: float) -> void:
	var h = g.hero
	r["z"] = lerpf(-46.0, 0.0, smoothstep(0.14, 0.40, r["t"]))
	h.pos = (r["land"]["at"] as Vector2).lerp(r["land"]["lip"], smoothstep(0.24, 0.42, r["t"]))
	if r["t"] >= 0.46:
		h.pos = r["land"]["lip"]
		h.ride = null


# не долетел: вниз, и снова на последнем твёрдом месте
static func _fall(g, r: Dictionary, dt: float) -> void:
	var h = g.hero
	if r["t"] < 0.3:
		var to: Vector2 = h.pos + flat(r["v"]) * dt * 0.5
		if g.parkour.at(to):
			h.pos = to
	r["z"] = r["z0"] + r["vz"] * r["t"] - 0.5 * G * r["t"] * r["t"]
	if r["t"] < 0.62:
		return
	h.ride = null
	if g.Siab.on(g):
		g.Siab._fail(g, "Не долетел. Отпускай, когда круг на том берегу золотой.")
	else:
		g.parkour.out(g)


# ---------- верёвка ----------

static func _lay(a: Vector3, b: Vector3) -> Array:
	return range(N).map(func(k): return [a.lerp(b, k / (N - 1.0)), a.lerp(b, k / (N - 1.0))])


# узлы падают, концы держат рука и крюк, соседей не пускает длина. Короче длины верёвка провисает сама
static func rope(g, list: Array, a: Vector3, b: Vector3, long: float, dt: float) -> void:
	if list.is_empty():
		return
	if long <= a.distance_to(b) * 1.012:      # натянута: прямая, дрожит после рывка
		var side := Vector3(a.y - b.y, b.x - a.x, 0.0).normalized() if flat(b - a).length() > 8.0 else Vector3(1, 0, 0)
		for k in N:
			var u := k / (N - 1.0)
			var line := a.lerp(b, u)
			var off: float = (list[k][0] - line).dot(side)
			var up: float = list[k][0].z - line.z
			var fade := pow(0.0004, dt)
			var o := line + side * clampf(off * fade * -0.55, -5.0, 5.0) + Vector3(0, 0, clampf(up * fade * -0.55, -5.0, 5.0))
			if k == 0 or k == N - 1:
				o = line
			list[k][0] = o
			list[k][1] = o
		return
	var steps := clampi(roundi(dt * 120.0), 1, 6)
	var d := dt / steps
	var seg := long / (N - 1)
	for s in steps:
		for k in range(1, N - 1):
			var q: Array = list[k]
			var go: Vector3 = (q[0] - q[1]) * 0.985
			q[1] = q[0]
			q[0] += go.limit_length(26.0) + Vector3(0, 0, -G * d * d)
		for i in 12:
			list[0][0] = a
			list[N - 1][0] = b
			for k in N - 1:
				var off: Vector3 = list[k + 1][0] - list[k][0]
				var far := off.length()
				if far <= seg or far < 0.001:
					continue
				var fix := off * (0.5 * (far - seg) / far)
				if k == 0:
					list[1][0] -= fix * 2.0
				elif k == N - 2:
					list[k][0] += fix * 2.0
				else:
					list[k][0] += fix
					list[k + 1][0] -= fix
	list[0][0] = a
	list[N - 1][0] = b
	for k in range(1, N - 1):
		var o: Vector3 = list[k][0]
		if o.z < 2.0 and not g.parkour.at(flat(o)):
			list[k][0].z = 2.0


# крюк, который едет к вору сам: вор уже бежит дальше
static func _drag(g, dt: float) -> void:
	if loose.is_empty():
		return
	loose["t"] += dt
	var h = g.hero
	var up: float = h.ride.get("z", 0.0) if h.ride != null else 0.0
	var hand := Vector3(h.pos.x, h.pos.y, 34.0 + up)
	if loose["ring"] and loose["t"] < 0.07:      # крюк ещё соскакивает с кольца
		loose["len"] = maxf(loose["len"], hand.distance_to(loose["hook"]) + 4.0)
	else:
		_tumble(g, loose, dt, 900.0, hand)
	rope(g, loose["rope"], hand, loose["hook"], loose["len"], dt)
	if loose["len"] < 16.0 or loose["t"] > 0.9:
		loose = {}


# ---------- рисунок ----------

static func eye(h) -> Vector2:
	if h.ride["step"] == "swing":
		return h.pos.lerp(h.ride["ring"]["pos"], 0.65)
	return h.pos


static func pose(h) -> Array:
	var r: Dictionary = h.ride
	match r["step"]:
		"spin": return ["hookspin", posmod(int(r["a"] / TAU * 8.0), 8)]
		"cast": return ["hookthrow", clampi(1 + int(r["t"] / CAST * 11.0), 1, 11)]
		"wind": return ["hookthrow", 11] if r["t"] < 0.12 else ["hookwind", int((r["t"] - 0.12) * 26.0) % 10]
		"yank": return ["hookpull", clampi(int(r["t"] / 0.20 * 10.0), 0, 9)]
		"swing": return ["ropeswing", clampi(roundi((angle(r) / VIEW + 1.0) * 8.0), 0, 16)]
		"fly": return ["landing", clampi(int(r["t"] / r["time"] * 5.0), 0, 4)]
		"land": return ["landing", clampi(5 + int(r["t"] / 0.34 * 8.0), 5, 12)]
		"lip": return ["hoist", clampi(int(r["t"] / 0.46 * 6.0), 0, 5)]
		"fall": return ["teeter", int(r["t"] * 20.0) % 8]
		"up": return load("res://rooftops.gd").pose(h)
	return ["breathe", 0]


static func draw_hero(g) -> bool:
	var h = g.hero
	if g.net.swapped:
		return not h.dead and _draw_ghost(g)
	if h.dead or not on(h):
		return false
	var r: Dictionary = h.ride
	var act := pose(h)
	var style: String = _style(g)
	var c: CanvasItem = g.world
	g.hero_look = [style, act[0], act[1], h.face]
	if r["step"] == "swing":
		if not g.parkour.at(h.pos):
			Pix.shadow(c, h.pos + Vector2(0, -3), 15.0, 0.25)
		g.Acro.by_hand(g, act[0], act[1], h.face, scr(r["p"]))
		return true
	if r["step"] == "up":      # лезет спиной к нам: верёвка и крюк за ним, у самой стены
		draw_rope(g, c, r["rope"])
		hook(c, scr(r["hook"]), _pull_of(r["rope"]))
	var up: float = r.get("z", 0.0)
	if not g.parkour.at(h.pos) and r["step"] != "up":
		Pix.shadow(c, h.pos + Vector2(0, -3), maxf(8.0, 22.0 - up * 0.07), clampf(0.5 - up * 0.002, 0.12, 0.5))
	var mod := Color(1.6, 0.6, 0.6) if h.flash > 0.0 else Color.WHITE
	if r["step"] == "fall":
		var k := clampf(r["t"] / 0.62, 0.0, 1.0)
		mod = Color(1.0 - 0.8 * k, 1.0 - 0.8 * k, 1.0 - 0.7 * k, 1.0 - smoothstep(0.6, 1.0, k))
	g._spr_rig(style, h.face, act[0], act[1], (h.pos + Vector2(0, -up)).round(), mod, r["walk"] if r["step"] == "spin" else Vector2.ZERO, "stride", int(h.gait) % 12)
	return true


# крюк о трёх лапах: ушко, стержень, лапы. ang — куда тянет верёвка
static func hook(c: CanvasItem, o: Vector2, ang: float) -> void:
	c.draw_set_transform(o.round(), ang, Vector2.ONE)
	for pass_n in 2:
		var ink := pass_n == 0
		var w := 7.0 if ink else 3.0
		var dark := Color("20192c")
		c.draw_line(Vector2(0, -12), Vector2(0, 8), dark if ink else Color("8d97ab"), w)
		c.draw_polyline(PackedVector2Array([Vector2(0, 8), Vector2(-7, 6), Vector2(-11, 0), Vector2(-10, -5)]), dark if ink else Color("aab4c6"), w)
		c.draw_polyline(PackedVector2Array([Vector2(0, 8), Vector2(7, 6), Vector2(11, 0), Vector2(10, -5)]), dark if ink else Color("76809a"), w)
		c.draw_arc(Vector2(0, -15), 4.0, 0.0, TAU, 10, dark if ink else Color("c9d2e0"), 6.0 if ink else 2.0)
	c.draw_line(Vector2(-1, -8), Vector2(-1, 4), Color("e4eaf4"), 1.5)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# железное кольцо на скобе, качается после рывка
static func ring(c: CanvasItem, o: Vector2, jig := 0.0, lit := 0.0) -> void:
	var off := Vector2(sin(jig * 34.0) * jig * 7.0, 0)
	c.draw_rect(Rect2(o + Vector2(-9, -17), Vector2(18, 9)), Color("20192c"))
	c.draw_rect(Rect2(o + Vector2(-6, -15), Vector2(12, 5)), Color("6c7484"))
	c.draw_rect(Rect2(o + Vector2(-6, -15), Vector2(12, 2)), Color("a3acbd"))
	c.draw_arc(o + off, 10.0, 0.0, TAU, 20, Color("20192c"), 8.0)
	c.draw_arc(o + off, 10.0, 0.0, TAU, 20, Color("8b93a6").lerp(GOLD, lit), 4.0)
	c.draw_arc(o + off, 10.0, PI * 1.05, PI * 1.7, 8, Color("e6ebf5").lerp(Color.WHITE, lit), 2.0)


static func draw_rope(g, c: CanvasItem, list: Array) -> void:
	if list.size() < 2:
		return
	var pts := PackedVector2Array()
	for q in list:
		var o := scr(q[0]).round()
		if pts.is_empty() or pts[-1].distance_to(o) > 1.0:
			pts.append(o)
	g.Ropes._cord(c, pts)


static func _pull_of(list: Array) -> float:
	var d := scr(list[-2][0]) - scr(list[-1][0])
	return d.angle() + PI / 2.0 if d.length() > 0.5 else 0.0


# конец верёвки ниже рук болтается
static func _tail(g, c: CanvasItem, r: Dictionary) -> void:
	var a: float = angle(r)
	var from := scr(r["p"]) + Vector2(0, 10)
	var pts := PackedVector2Array()
	for k in 9:
		var u := k / 8.0
		var s := sin(a) * -u * u * 20.0 * (1.0 if r["dir"].x >= 0.0 else -1.0)
		pts.append((from + Vector2(s + sin(g.time * 7.0 - u * 4.0) * 5.0 * u, u * 62.0)).round())
	g.Ropes._cord(c, pts)


# под вором: круги на земле, кольца вдали
static func draw_low(g, c: CanvasItem) -> void:
	var h = g.hero
	if on(h) and h.ride["step"] == "swing" and h.ride.has("mark"):
		var l: Dictionary = h.ride["mark"]
		g.Acro.mark(g, c, l["at"], h.ride["good"] and l["ok"] == "firm")


static func draw_high(g, c: CanvasItem) -> void:
	var h = g.hero
	if not mate.is_empty():
		_draw_mate(g, c)
	if not loose.is_empty():
		draw_rope(g, c, loose["rope"])
		hook(c, scr(loose["hook"]), _pull_of(loose["rope"]))
	if not own(g) or h.dead:
		return
	if not on(h):
		if h.ride == null and hands(g):
			_show(g, c, pick(g))
		return
	var r: Dictionary = h.ride
	match r["step"]:
		"spin":
			var hand := scr(palm(g))
			var o := scr(r["hook"])
			for k in 6:      # след круга
				var q: Vector3 = palm(g) + (r["hook"] - palm(g)).rotated(Vector3(-sin(h.face), cos(h.face), 0.0), -0.24 * (k + 1))
				c.draw_circle(scr(q), 5.0 - k * 0.6, Color(0.9, 0.93, 1.0, 0.20 - k * 0.03))
			g.Ropes._cord(c, PackedVector2Array([hand, o]))
			_coil(c, h.pos, 4)
			hook(c, o, (hand - o).angle() + PI / 2.0)
			if r["foe"] == null:
				_show(g, c, r["ring"], true)
		"cast", "wind", "yank", "swing":
			if r["step"] == "swing":
				_tail(g, c, r)
			elif r["step"] in ["cast", "wind"]:
				_coil(c, h.pos, clampi(4 - int(r["len"] / 60.0), 0, 4))
			if r["rope"].is_empty():
				g.Ropes._cord(c, PackedVector2Array([scr(palm(g)), scr(r["hook"])]))
				hook(c, scr(r["hook"]), (scr(palm(g)) - scr(r["hook"])).angle() + PI / 2.0)
			else:
				draw_rope(g, c, r["rope"])
				hook(c, scr(r["hook"]), _pull_of(r["rope"]))
	if r["step"] == "swing" and not g.Acro.learned("hook"):
		var at: Vector2 = r["ring"]["pos"] + Vector2(0, 78)
		if r["armed"]:
			g.Acro.mouse(g, c, at, "Отпусти!" if r["good"] and r["mark"]["ok"] == "firm" else "держи", not r["good"])


# моток у ног: тает, пока верёвка летит
static func _coil(c: CanvasItem, o: Vector2, n: int) -> void:
	for k in n:
		c.draw_set_transform((o + Vector2(-20, -2 - k * 3)).round(), 0.0, Vector2(1.0, 0.5))
		c.draw_arc(Vector2.ZERO, 11.0, 0.0, TAU, 14, Color("20192c"), 7.0)
		c.draw_arc(Vector2.ZERO, 11.0, 0.0, TAU, 14, Color("e0c890"), 3.5)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# до какого кольца достанет: золотое кольцо и дуга, которой полетит крюк. Далеко — серое, и дуга обрывается
static func _show(g, c: CanvasItem, p: Dictionary, spinning := false) -> void:
	if p.is_empty():
		return
	var h = g.hero
	var good := reaches(g, p)
	var o := tip(p)
	var from := Vector3(h.pos.x, h.pos.y, 58.0)
	var beat := 0.75 + 0.25 * sin(g.time * 8.0)
	var col := GOLD if good else GREY
	var far := from.distance_to(o)
	var t := 0.15 + far / 1250.0
	var n := int(far / 17.0)
	var most := 1.0 if good else minf(1.0, REACH / maxf(1.0, h.pos.distance_to(p["pos"])))
	for k in range(1, n):
		var u := k / float(n)
		if u > most:
			break
		var q := from.lerp(o, u) + Vector3(0, 0, 0.5 * G * t * t * u * (1.0 - u))
		c.draw_rect(Rect2((scr(q) - Vector2(4, 4)).round(), Vector2(8, 8)), Color(0.07, 0.05, 0.1, 0.6 * beat))
		c.draw_rect(Rect2((scr(q) - Vector2(2, 2)).round(), Vector2(5, 5)), Color(col, (0.95 if good else 0.4) * beat))
	if good:
		ring(c, scr(o), float(p["grip"].get("jig", 0.0)), 0.6 + 0.4 * beat)
		c.draw_arc(scr(o), 19.0 + 3.0 * beat, 0.0, TAU, 24, Color(GOLD, 0.65 * beat), 3.0)
	if not spinning and not g.Acro.learned("hook"):
		g.Acro.mouse(g, c, scr(o) + Vector2(0, -52), "держи: бросить крюк" if good else "подойди ближе", good)


# ---------- друг по сети ----------

# друг бросил: at и high — куда, on — зацепился ли
static func mate_on(g, at: Vector2, k: float, hit: bool) -> void:
	mate = {"at": Vector3(at.x, at.y, absf(k)), "roof": k < 0.0, "hit": hit, "t": 0.0, "rope": [], "hook": Vector3.ZERO, "len": 40.0}


static func mate_off() -> void:
	if not mate.is_empty() and not mate.has("off"):
		mate["off"] = 0.0


static func mate_tick(g, dt: float) -> void:
	_mate_rise(g, dt)
	g.Rooftops.mate_tick(dt)
	if mate.is_empty():
		return
	mate["t"] += dt
	if mate.has("off"):
		mate["off"] += dt
	if g.net.ghost == null or mate["t"] > 20.0 or float(mate.get("off", 0.0)) > 0.35 or not mate["hit"] and mate["t"] > 1.2 or mate["at"].distance_to(Vector3(g.net.ghost.pos.x, g.net.ghost.pos.y, 0)) > 700.0:
		mate = {}
		return
	var o = g.net.ghost
	var hand := Vector3(o.pos.x, o.pos.y, 50.0 + mate_z)
	if mate["rope"].is_empty():
		mate["rope"] = _lay(hand, hand)
	var time: float = 0.15 + hand.distance_to(mate["at"]) / 1250.0
	var u := clampf(mate["t"] / time, 0.0, 1.0)
	if mate.has("off") or not mate["hit"] and u >= 1.0:
		u = 1.0 - clampf((mate["off"] if mate.has("off") else (mate["t"] - time) * 0.5) / 0.35, 0.0, 1.0)
	mate["hook"] = hand.lerp(mate["at"], u) + Vector3(0, 0, 0.5 * G * time * time * u * (1.0 - u))
	mate["len"] = hand.distance_to(mate["hook"]) * (1.0 if mate["hit"] and u >= 1.0 else 1.1) + 4.0
	rope(g, mate["rope"], hand, mate["hook"], mate["len"], dt)


# высоту друг не шлёт: её видно по движению, верёвке и по тому, вышел ли он на крышу
static func _mate_rise(g, dt: float) -> void:
	var o = g.net.ghost
	if o == null:
		mate_perch = 0.0
		mate_z = 0.0
		return
	var R = g.Rooftops
	if mate_perch > 0.0 and not R.LIST.any(func(q): return absf(o.pos.y - q[3] * TS - 17.0) < 6.0 and o.pos.x > q[1] * TS and o.pos.x < (q[2] + 1) * TS):
		mate_perch = 0.0
	var move: String = o.show.get("move", "")
	if move == "ropeswing" and not mate.is_empty() and not mate["roof"]:
		mate_z = mate_up(o)
	elif move == "ropewalk" and mate_perch <= 0.0 and not mate.is_empty() and not mate.has("off"):
		mate_z = minf(R.HIGH - 34.0, mate_z + R.UP * dt)
	elif move == "hoist" and not mate.is_empty():
		mate_z = move_toward(mate_z, R.HIGH, 190.0 * dt)
	else:
		mate_z = move_toward(mate_z, mate_perch, 420.0 * dt)


# друг не на земле: тень внизу, сам на высоте
static func _draw_ghost(g) -> bool:
	var h = g.hero
	var style: String = _style(g)
	if not g.Rooftops.mate.is_empty():
		g.Rooftops._draw_crawl(g, style, g.Rooftops.mate["i"], g.Rooftops.mate)
		return true
	if absf(mate_z) < 1.0:
		return false
	var act: Array = g._hero_pose(style)
	g.hero_look = [style, act[0], act[1], h.face]
	if act[0] == "ropeswing":
		g.Acro.by_hand(g, act[0], act[1], h.face, h.pos + Vector2(0, -mate_z - FEET))
		return true
	Pix.shadow(g.world, h.pos + Vector2(0, -3 - (mate_perch if mate_z >= mate_perch - 2.0 else 0.0)), 18.0, 0.3)
	g._spr_rig(style, h.face, act[0], act[1], (h.pos + Vector2(0, -mate_z)).round(), Color.WHITE)
	return true


# на какой высоте друг: длина верёвки известна, место тоже, высота выходит сама
static func mate_up(o) -> float:
	if mate.is_empty() or not mate["hit"] or mate.has("off") or mate["roof"]:
		return 0.0
	if o.show.get("move", "") != "ropeswing":
		return 0.0
	var d: float = minf(LONG - 1.0, Vector2(mate["at"].x, mate["at"].y).distance_to(o.pos))
	return mate["at"].z - sqrt(LONG * LONG - d * d) - FEET


static func _draw_mate(g, c: CanvasItem) -> void:
	if mate["rope"].is_empty():
		return
	draw_rope(g, c, mate["rope"])
	hook(c, scr(mate["hook"]), _pull_of(mate["rope"]))
