extends RefCounted
# Начальник ночной стражи: чёрный сторожевой зверь на цепи. Дерётся цепью и весом.
#   На цепи: лапа, лапа и пасть (иногда вскинется и укусит с задержкой). Прыжок по отметке. Пробег по дуге: цепь метёт пол, перекатись.
#   Встал за концом цепи: рванёт за тобой, цепь натянется и опрокинет его. Это главное окно.
#   Ниже половины вырывает кольцо: в темноте хлещет цепью с двух сторон и прыгает дважды; ушёл от обоих прыжков, он запутается.
#   Бьёшь без разбора: отряхивается и отбрасывает.
# Удары видны на полу теми же красными отметками. Вдвоём: у гостя всё рисуется по имени шага и его времени.

const Arcs := preload("res://boss_arcs.gd")
const Looks := preload("res://boss_looks.gd")

const RING := Vector2(11.0, 6.4)      # кольцо в полу (клетки зала)
const LEASH := 236.0                  # длина цепи
# замах: [на цепи, вырвался]; сколько держит позу после удара
const WIND := {"gd_p1": [0.50, 0.42], "gd_p2": [0.38, 0.32], "gd_bite": [0.44, 0.36], "gd_rear": [0.52, 0.42], "gd_bite2": [0.30, 0.26], "gd_flail": [0.62, 0.52], "gd_shake": [0.40, 0.34]}
const AFTER := {"gd_p1": 0.10, "gd_p2": 0.16, "gd_bite": 0.30, "gd_rear": 0.0, "gd_bite2": 0.34, "gd_flail": 0.30, "gd_shake": 0.36}
const CROUCH := 0.55                  # прыжок: присел, потом в воздухе
const AIR := 0.45
const RUSH := 0.62                    # рывок за цепь: замах
const SWEEP_WIND := 0.66
const SWEEP := 0.85
const ARC := 2.7                      # какую дугу пробегает, рад
const YANK := 2.5
const TRIP := 2.6
const TEAR := 1.5


static func wind(F: Dictionary, step: String) -> float:
	return WIND[step][0 if F["phase"] == 1 else 1]


static func chained(F: Dictionary) -> bool:
	if F["step"] == "gd_tear":      # кольцо ещё в полу, пока не вырвал
		return F["st"] < TEAR * 0.66
	return F["phase"] == 1


static func ring(B, g) -> Vector2:
	return B.at(g, RING.x, RING.y)


# в воздухе: на сколько поднят над своей тенью
static func lift(F: Dictionary) -> float:
	if F["step"] != "gd_pounce" or F["st"] < CROUCH or F["st"] > CROUCH + AIR:
		return 0.0
	return sin((F["st"] - CROUCH) / AIR * PI) * 74.0


# ---------- голова ----------

static func think(B, g, e, dt: float, to: Vector2) -> void:
	var F: Dictionary = B.F
	var step: String = F["step"]
	match step:
		"walk": _walk(B, g, e, dt, to)
		"relight":      # идёт зажигать, спиной к вору
			if _move(B, g, e, F["lit"]["pos"] + Vector2(0, 34), 170.0, dt) or F["st"] > 3.4:
				F["lit"]["kind"] = "use"
				var l: Vector4 = g.lamps[F["lamp"]]
				l.w = 0.5 if F["dark"] > 0.0 else 1.0
				g.lamps[F["lamp"]] = l
				g.Relight.lamp(g, F["lamp"])
				F["sniffs"] = true
				B._dizzy(g, e, 2.0, "Тычет фонарём в фитиль")
		"flash":
			e.face = (F["dir"] as Vector2).angle()
			if F["st"] > 0.9:
				B._to("walk")
		"aim":
			e.face = (F["dir"] as Vector2).angle()
			if F["st"] > 0.62:
				B._to("dash")
				F["hit"] = false
				Arcs.rush(g, e, "registan", F["dir"], 0.72)
		"dash":
			var wall: bool = B._dash(g, e, F["dir"], 660.0, dt)
			if wall and F["st"] > 0.08:
				F["sniffs"] = false
				B._dizzy(g, e, 2.4, "Влетел в стену!")
			elif F["st"] > 0.72:
				_pause(B, 0.6)
		"gd_pounce": _pounce(B, g, e)
		"gd_leash": _leash(B, g, e, dt, to)
		"gd_sweep": _sweep(B, g, e)
		"gd_yank", "gd_trip":
			if F["st"] > (YANK if step == "gd_yank" else TRIP):
				_pause(B, 0.3)
		"gd_tear":
			e.face = lerp_angle(e.face, (ring(B, g) - e.pos).angle() + PI, minf(1.0, dt * 6.0))
			if F["st"] > TEAR * 0.66 and not F.get("torn", false):
				F["torn"] = true
				_torn(B, g, e)
			if F["st"] > TEAR:
				F["howls"] = true
				B._dark(g, true)
				B._rest(1.0)
		_:
			if WIND.has(step):
				_blow(B, g, e, dt, to)
			else:
				B._to("walk")


static func _pause(B, t: float) -> void:
	B.F["sniffs"] = false
	B.F["rest"] = t
	B._to("rest")


# точка, куда зверя пускает цепь
static func _held(B, g, p: Vector2) -> Vector2:
	if not chained(B.F):
		return p
	var c := ring(B, g)
	return c + (p - c).limit_length(LEASH)


static func _move(B, g, e, to: Vector2, speed: float, dt: float) -> bool:
	var done: bool = B._go(g, e, _held(B, g, to), speed, dt)
	e.pos = _held(B, g, e.pos)
	return done


static func _walk(B, g, e, dt: float, to: Vector2) -> void:
	var F: Dictionary = B.F
	var far := to.length()
	var two: bool = F["phase"] > 1
	if far > 84.0:
		_move(B, g, e, g.hero.pos, 168.0 if two else 138.0, dt)
	else:
		e.moving = false
	e.face = lerp_angle(e.face, to.angle(), minf(1.0, dt * 8.0))
	if F["st"] < (0.34 if two else 0.55):
		return
	var t: float = F["t"]
	if not two:
		var out: float = g.hero.pos.distance_to(ring(B, g)) - LEASH
		if out > 64.0 and out < 330.0 and t >= F.get("leash_at", 2.0):      # стоит за цепью и думает, что в безопасности
			F["leash_at"] = t + 7.0
			_to_hero(B, g, e, "gd_leash", to)
			F["hit"] = false
			B.mark(g, "line", {"at": e.pos, "dir": F["dir"], "len": e.pos.distance_to(_reach(B, g, e.pos, F["dir"])) + 30.0, "wide": 62.0, "max": RUSH, "dmg": 0, "cry": "roar"})
			return
	if two and t >= F.get("pounce_at", 0.0) and far > 70.0 and far < 460.0:
		F["pounce_at"] = t + 6.5
		F["jumps"] = 2
		F["missed"] = 0
		_jump(B, g, e)
		return
	if far < 132.0:
		F["n"] += 1
		if not two and F["n"] % 3 == 0 and t >= F.get("sweep_at", 0.0):
			_start_sweep(B, g, e)
		elif two and F["n"] % 2 == 0:
			F["queue"] = ["gd_flail"]
			_start(B, g, e, "gd_flail", to)
		else:
			_combo(B, g, e, to)
		return
	if not two and far > 150.0 and far < 420.0 and t >= F.get("pounce_at", 3.0):
		F["pounce_at"] = t + 6.0
		F["jumps"] = 1
		_jump(B, g, e)
		return
	if F["st"] < 1.1:
		return
	F["n"] += 1
	if two and far < 270.0:
		F["queue"] = ["gd_flail"]
		_start(B, g, e, "gd_flail", to)
	elif two or F["n"] % 2 == 0:      # вырвался: бодает с разгона; на цепи: бьёт светом фонаря
		if two:
			_to_hero(B, g, e, "aim", to)
			B.mark(g, "line", {"at": e.pos, "dir": F["dir"], "len": 430.0, "wide": 58.0, "max": 0.62, "dmg": 0, "cry": "roar"})
		else:
			_to_hero(B, g, e, "flash", to)
			B.mark(g, "cone", {"at": e.pos, "dir": F["dir"], "len": 430.0, "half": 0.42, "max": 0.85, "dmg": 0, "light": true, "shade": true, "cry": "sw_light", "caught": B._blind.bind(g)})
	elif far < LEASH + 60.0:
		_start_sweep(B, g, e)


static func _to_hero(B, g, e, step: String, to: Vector2) -> void:
	var d := to.normalized() if to.length() > 1.0 else Vector2.DOWN
	B.F["dir"] = d
	e.face = d.angle()
	B._to(step)


# лапа, лапа и пасть; пасть то сразу, то с задержкой
static func _combo(B, g, e, to: Vector2) -> void:
	var F: Dictionary = B.F
	var queue: Array = ["gd_p2"]
	if randf() < 0.45:
		queue.append_array(["gd_rear", "gd_bite2"])
	else:
		queue.append("gd_bite")
	F["queue"] = queue
	_start(B, g, e, "gd_p1", to)


static func _start(B, g, e, step: String, to: Vector2) -> void:
	var F: Dictionary = B.F
	_to_hero(B, g, e, step, to)
	var d: Vector2 = F["dir"]
	var w := wind(F, step)
	match step:
		"gd_p1", "gd_p2":
			var turn := 0.34 if step == "gd_p1" else -0.34
			B.mark(g, "cone", {"at": e.pos, "dir": d.rotated(turn), "len": 126.0, "half": 0.82, "max": w, "cry": "bark" if step == "gd_p1" else "", "done": func(m): B._swing(g, e, d.rotated(turn), m)})
		"gd_bite", "gd_bite2":
			B.mark(g, "cone", {"at": e.pos, "dir": d, "len": 154.0, "half": 0.55, "max": w, "jaws": true, "done": func(m): B._swing(g, e, d, m)})
		"gd_rear":
			g._sfx("chain", e.pos, -6.0)
		"gd_flail":      # хлещет дважды: с одной стороны, потом с другой
			F["left"] = 1 if int(F["n"]) % 2 == 0 else 2
			var side := d.rotated(0.75 if F["left"] == 1 else -0.75)
			B.mark(g, "cone", {"at": e.pos, "dir": side, "len": 250.0, "half": 1.05, "max": w, "cry": "chain", "done": func(m): B._swing(g, e, side, m)})


static func _blow(B, g, e, dt: float, to: Vector2) -> void:
	var F: Dictionary = B.F
	var step: String = F["step"]
	var w := wind(F, step)
	var st: float = F["st"]
	var d: Vector2 = F["dir"]
	if st < w:
		e.windup = w - st
	if st >= w and st < w + 0.12 and step in ["gd_p1", "gd_p2", "gd_bite", "gd_bite2"] and to.length() > 60.0:      # шагает в удар
		e.pos = _held(B, g, g._slide(e.pos, d * 240.0 * dt, 14.0))
		e.moving = true
	if st < w + AFTER[step]:
		return
	e.windup = 0.0
	var queue: Array = F.get("queue", [])
	if step == "gd_flail" and not queue.is_empty():
		queue.pop_front()
		F["n"] += 1
		_start(B, g, e, "gd_flail", to)
	elif queue.is_empty() or step == "gd_flail" or step == "gd_shake":
		F["queue"] = []
		_pause(B, 0.75 if F["phase"] == 1 else 0.5)
	else:
		_start(B, g, e, queue.pop_front(), to)


# ---------- прыжок ----------

static func _jump(B, g, e) -> void:
	var F: Dictionary = B.F
	var at: Vector2 = _held(B, g, g.hero.pos)
	at.y = maxf(at.y, B.top(g))
	F["from"] = e.pos
	F["to"] = at
	F["hit"] = false
	_to_hero(B, g, e, "gd_pounce", at - e.pos)
	B.mark(g, "circle", {"at": at, "r": 92.0, "max": CROUCH + AIR, "cry": "bark", "done": func(m):
		g.shake = 0.35
		g._sfx("crash", m["at"], -6.0)
		g.juice.dust(m["at"], 14, Vector2.ZERO, 1.4)
		F["hit"] = preload("res://bosses.gd").inside(m, g.hero.pos)
		B._swing(g, e, (F["dir"] as Vector2), m)})


static func _pounce(B, g, e) -> void:
	var F: Dictionary = B.F
	var st: float = F["st"]
	if st < CROUCH:
		return
	if st < CROUCH + AIR:
		var k: float = (st - CROUCH) / AIR
		e.pos = g._slide(e.pos, (F["from"] as Vector2).lerp(F["to"], k) - e.pos, 14.0)
		e.moving = true
		return
	e.moving = false
	if st < CROUCH + AIR + 0.34:
		return
	if F["phase"] > 1:
		if not F.get("hit", false):
			F["missed"] = int(F.get("missed", 0)) + 1
		F["jumps"] = int(F.get("jumps", 1)) - 1
		if F["jumps"] > 0:
			_jump(B, g, e)
			return
		if F.get("missed", 0) >= 2:      # ушёл от обоих: запутался в собственной цепи
			F["missed"] = 0
			B._to("gd_trip")
			g.shake = 0.3
			g._sfx("chain", e.pos, 0.0)
			g._float("Запутался в цепи!", e.pos + Vector2(-60, -120), Color("ffe08a"))
			g.juice.dust(e.pos, 12, Vector2.ZERO, 1.4)
			return
	_pause(B, 0.7)


# ---------- рывок за цепь ----------

# где цепь остановит зверя, если он рванёт из from в сторону d
static func _reach(B, g, from: Vector2, d: Vector2) -> Vector2:
	var c := ring(B, g)
	var v := from - c
	var b := v.dot(d)
	var disc := b * b - (v.length_squared() - LEASH * LEASH)
	return from + d * maxf(0.0, -b + sqrt(maxf(disc, 0.0)))


static func _leash(B, g, e, dt: float, to: Vector2) -> void:
	var F: Dictionary = B.F
	if F["st"] < RUSH:
		e.face = (F["dir"] as Vector2).angle()
		return
	var d: Vector2 = F["dir"]
	var c := ring(B, g)
	var was: Vector2 = e.pos
	var wall: bool = B._dash(g, e, d, 720.0, dt)
	var taut: bool = e.pos.distance_to(c) >= LEASH
	if taut or wall or F["st"] > RUSH + 0.8:
		e.pos = _held(B, g, e.pos if not wall else was)
		if taut:
			B._to("gd_yank")
			g.shake = 0.55
			g._sfx("chain", e.pos, 4.0)
			g._sfx("crash", e.pos, -2.0)
			g._float("Цепь натянулась!", e.pos + Vector2(-60, -130), Color("ffe08a"))
			g.juice.dust(e.pos, 16, d, 1.5)
		else:
			_pause(B, 0.6)


# ---------- цепь метёт пол ----------

static func _start_sweep(B, g, e) -> void:
	var F: Dictionary = B.F
	var c := ring(B, g)
	F["sweep_at"] = F["t"] + 7.0
	var v: Vector2 = e.pos - c
	if v.length() < 150.0:      # слишком близко к кольцу: отпрыгнул на длину цепи
		v = (v.normalized() if v.length() > 4.0 else Vector2.UP) * 170.0
	var a := v.angle()
	var me: float = (g.hero.pos - c).angle()
	F["left"] = 1 if angle_difference(a, me) >= 0.0 else 2      # бежит в сторону вора
	F["dir"] = Vector2.from_angle(a)
	F["from"] = e.pos
	F["to"] = c + v
	F["hit"] = false
	e.face = (g.hero.pos - e.pos).angle()
	B._to("gd_sweep")
	g._sfx("chain", e.pos, 2.0)
	g._float("Цепь!", e.pos + Vector2(-24, -130), Color("ffb080"))


static func _sweep(B, g, e) -> void:
	var F: Dictionary = B.F
	var c := ring(B, g)
	var st: float = F["st"]
	var side := 1.0 if int(F.get("left", 1)) == 1 else -1.0
	if st < SWEEP_WIND:      # встаёт на начало дуги
		e.pos = g._slide(e.pos, (F["from"] as Vector2).lerp(F["to"], clampf(st / (SWEEP_WIND * 0.7), 0.0, 1.0)) - e.pos, 14.0)
		return
	var u: float = clampf((st - SWEEP_WIND) / SWEEP, 0.0, 1.0)
	if u < 1.0:
		var r: float = (F["to"] as Vector2).distance_to(c)
		var a: float = (F["dir"] as Vector2).angle() + side * ARC * (u * u * (3.0 - 2.0 * u))
		var want := c + Vector2.from_angle(a) * r
		e.face = a + side * PI * 0.5
		e.moving = true
		e.pos = g._slide(e.pos, want - e.pos, 14.0)
		if int(st * 30.0) % 2 == 0:
			g.juice.dust(c.lerp(e.pos, randf_range(0.4, 1.0)), 1, Vector2.ZERO, 1.0)
	elif st > SWEEP_WIND + SWEEP + 0.25:
		_pause(B, 0.8)


# цепь задевает того вора, что на этом экране (зовёт bosses.gd)
static func touch(B, g, e) -> void:
	var F: Dictionary = B.F
	var h = g.hero
	if F["step"] == "gd_leash" and F["st"] >= RUSH:
		if not F.get("hit", false) and e.pos.distance_to(h.pos) < 46.0:
			F["hit"] = true
			g._hurt_hero(1, e.pos)
	elif F["step"] == "gd_sweep" and F["st"] > SWEEP_WIND + 0.05 and F["st"] < SWEEP_WIND + SWEEP and not F.get("hit", false):
		var near := Geometry2D.get_closest_point_to_segment(h.pos, ring(B, g), e.pos)
		if near.distance_to(h.pos) < 20.0 or e.pos.distance_to(h.pos) < 44.0:
			var was: int = h.hp
			g._hurt_hero(1, near)
			F["hit"] = h.hp < was      # в перекате проходит мимо


# ---------- кольцо вырвано ----------

static func _torn(B, g, e) -> void:
	g.shake = 0.6
	g._sfx("crash", ring(B, g), 2.0)
	g._sfx("chain", e.pos, 4.0)
	g.juice.dust(ring(B, g), 22, Vector2.ZERO, 1.6)
	g._float("Вырвал кольцо!", ring(B, g) + Vector2(-56, -40), Color("ff9a6a"))


# ---------- бездумные клики ----------
# три удара подряд, пока не бьёт сам (четыре, пока бьёт): отряхивается и отбрасывает
static func blocks(B, g, e) -> bool:
	var F: Dictionary = B.F
	if F.get("far", false) or not (F["step"] in ["walk", "rest", "gd_p1", "gd_p2", "gd_rear", "gd_bite", "gd_bite2"]) or F.get("howls", false):
		return false
	var taps: Array = F.get("taps", []).filter(func(x): return F["t"] - x < 2.0)
	taps.append(F["t"])
	F["taps"] = taps
	if taps.size() < (3 if F["step"] in ["walk", "rest"] else 4) or F["t"] < F.get("guard_at", 0.0):
		return false
	F["taps"] = []
	F["guard_at"] = F["t"] + (4.0 if F["phase"] == 1 else 3.0)
	F["marks"] = []
	F["queue"] = []
	B._to("gd_shake")
	var w := wind(F, "gd_shake")
	B.mark(g, "circle", {"at": e.pos, "r": 112.0, "max": w, "cry": "chain", "done": func(m):
		if preload("res://bosses.gd").inside(m, g.hero.pos):
			g.hero.kb = (g.hero.pos - e.pos).normalized() * 560.0
		B._swing(g, e, (g.hero.pos - e.pos).normalized(), m)})
	g._float("Отряхивается!", e.pos + Vector2(-50, -130), Color("ffd0a0"))
	return true


# ---------- рисунок на полу: кольцо и цепь ----------

static func draw_low(B, g, c: CanvasItem) -> void:
	var F: Dictionary = B.F
	var e = F["e"]
	var o := ring(B, g)
	var on := chained(F)
	if F["step"] == "gd_sweep" and F["st"] < SWEEP_WIND + SWEEP:      # где пройдёт цепь
		var side := 1.0 if int(F.get("left", 1)) == 1 else -1.0
		var a: float = (F["dir"] as Vector2).angle()
		var r: float = maxf(e.pos.distance_to(o), 150.0)
		var pts := PackedVector2Array([o])
		for k in 17:
			pts.append(o + Vector2.from_angle(a + side * ARC * k / 16.0) * r)
		var hot: float = clampf(F["st"] / SWEEP_WIND, 0.0, 1.0)
		c.draw_colored_polygon(pts, Color(1.0, 0.2, 0.1, 0.10 + 0.12 * hot))
		pts.append(o)
		c.draw_polyline(pts, Color(1.0, 0.25, 0.15, 0.35 + 0.35 * hot), 3.0)
	# плита с гнездом; после рывка из неё торчат обломки
	c.draw_set_transform(o, 0.0, Vector2(1.0, 0.62))
	c.draw_circle(Vector2.ZERO, 30.0, Color("241d1c"))
	c.draw_circle(Vector2.ZERO, 26.0, Color("6a5a50"))
	c.draw_circle(Vector2.ZERO, 17.0, Color("4a3d38"))
	if on:
		c.draw_arc(Vector2.ZERO, 11.0, 0.0, TAU, 24, Color("15121a"), 8.0)
		c.draw_arc(Vector2.ZERO, 11.0, 0.0, TAU, 24, Color("9aa2ac"), 4.0)
	else:
		for k in 7:
			var v := Vector2.from_angle(k * TAU / 7.0 + 0.3)
			c.draw_line(v * 6.0, v * (20.0 + (k % 3) * 9.0), Color("15121a"), 3.0)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var neck: Vector2 = e.pos + Vector2(0, -22.0 - lift(F)) + Vector2.from_angle(e.face) * 10.0
	if F["over"] != "":
		neck = e.pos + Vector2(0, -8)
	if on:
		var far: float = neck.distance_to(o)
		var sag: float = clampf((LEASH - e.pos.distance_to(o)) * 0.22, 0.0, 34.0)
		var hot: bool = F["step"] == "gd_sweep" and F["st"] < SWEEP_WIND + SWEEP
		_chain(c, o, neck, sag, far, hot)
	else:      # волочит за собой оборванный конец с кольцом
		var tail := _tail(g, F, e)
		tail.y = maxf(tail.y, B.at(g, 0.0, 0.25).y)      # конец цепи лежит на полу, а не на стене
		_chain(c, neck, tail, 16.0, neck.distance_to(tail), F["step"] == "gd_flail")
		c.draw_arc(tail, 9.0, 0.0, TAU, 20, Color("15121a"), 7.0)
		c.draw_arc(tail, 9.0, 0.0, TAU, 20, Color("c2c8d0"), 3.5)


# где сейчас конец оборванной цепи
static func _tail(g, F: Dictionary, e) -> Vector2:
	var back := -Vector2.from_angle(e.face)
	if F["step"] == "gd_flail":
		var w := wind(F, "gd_flail")
		var side := 1.0 if int(F.get("left", 1)) == 1 else -1.0
		var mid: float = (F["dir"] as Vector2).angle() + side * 0.75
		var u := clampf((F["st"] - w * 0.55) / (w * 0.45 + 0.1), 0.0, 1.0)
		var a: float = mid + side * (1.9 - 3.4 * u * u)
		var r := 150.0 + 95.0 * sin(u * PI * 0.5)
		return e.pos + Vector2(cos(a), sin(a) * 0.85) * r + Vector2(0, -30.0 * (1.0 - u))
	return e.pos + back.rotated(0.35 * sin(g.time * 2.0)) * 96.0 + Vector2(0, 4)


static func _chain(c: CanvasItem, a: Vector2, b: Vector2, sag: float, far: float, hot: bool) -> void:
	var n := maxi(3, int(far / 9.0))
	var last := a
	for i in n:
		var u := float(i + 1) / n
		var p := a.lerp(b, u) + Vector2(0, sin(u * PI) * sag)
		var d := (p - last).normalized()
		var thin := i % 2 == 0
		c.draw_line(last - d * 2.0, p + d * 2.0, Color("15121a"), 9.0 if thin else 6.0)
		c.draw_line(last, p, Color("ffb46a") if hot else (Color("aab2bc") if thin else Color("6e747e")), 5.0 if thin else 2.5)
		last = p
