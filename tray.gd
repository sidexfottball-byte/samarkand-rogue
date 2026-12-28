extends RefCounted
# Дворец, первое задание: пронести поднос с чаем через пир (сценка вокруг: stage.gd, "tray"; двор: дворец эмира).
#   чай качается от каждого рывка: тронулся, встал, повернул. Быстрый шаг сам его раскачивает, Shift — ровный шаг
#   качнул через край — пиала падает, и все оборачиваются. Стража смотрит на походку: под взглядом иди ровно, не беги и не стой
#   по дороге гуляют захмелевший гость, слуга с блюдом и жонглёр: столкнулся — расплескал
# Проверка: tools/tray_test.gd
const TS := 48.0
const D := 1.5
const Pix := preload("res://pix.gd")
const Kit := preload("res://quest_kit.gd")
const AREA := [Rect2(18.6, 5.2, 5.7, 9.4), Rect2(18.6, 11.4, 26.8, 3.2), Rect2(39.5, 5.2, 5.9, 9.4), Rect2(31.2, 6.4, 14.2, 2.5)]
const START := Vector2(20.7, 9.3)
const HALF := Vector2(42.0, 13.2)        # отсюда начинаешь заново, если дошёл до правой стороны
const GOAL := Vector2(32.2, 8.3)
const PILLARS := [[21.5, 7.83, 24.0], [21.5, 12.5, 24.0], [26.5, 12.5, 24.0], [37.5, 12.5, 24.0], [42.5, 12.5, 24.0], [42.5, 7.83, 24.0], [37.5, 7.83, 24.0]]
const TABLES := {"feast1": Vector2(26.6, 10.6), "feast2": Vector2(30.25, 10.6), "feast3": Vector2(33.9, 10.6), "feast4": Vector2(37.55, 10.6)}
# кто следит: место, куда смотрит, насколько водит глазами, как быстро, докуда видит
const EYES := {"g1": [Vector2(32.0, 15.3), -PI / 2, 0.75, 0.75, 4.7], "g2": [Vector2(45.0, 6.0), 2.2, 0.55, 0.9, 4.8], "cap": [Vector2(35.2, 6.1), 0.55, 0.5, 0.8, 4.3]}
const WIDE := 0.40
# кто гуляет поперёк дороги: откуда, куда, шаг, сколько стоит на концах
const WALKERS := {"tipsy": [Vector2(24.2, 11.7), Vector2(24.2, 14.3), 46.0, 1.3], "s1": [Vector2(28.0, 13.3), Vector2(36.2, 13.3), 58.0, 0.6], "juggler": [Vector2(40.0, 10.3), Vector2(44.9, 10.3), 62.0, 0.8]}
const CUPS := 5
const LEFT := 3                          # меньше трёх пиал — нести уже нечего
const FAST := 128.0
const SLOW := 62.0
const PULL := 5.0                        # как резко вор набирает шаг
const SWING := 5.0                       # чай качается: частота, затухание, сила рывка
const CALM := 0.14
const GAIN := 0.032
const STEP := 100.0                      # быстрый шаг раскачивает в такт
const NOTICE := 0.75

static var q := {}


static func _at(v: Vector2) -> Vector2:
	return (v + q["off"]) * TS


static func begin(_g, on: Dictionary) -> void:
	q = {"off": on["off"], "t": 0.0, "tries": 0, "done": 0.0, "half": false, "best": CUPS}
	_reset(on, false)


static func _reset(on: Dictionary, half: bool) -> void:
	var men: Dictionary = on["men"]
	q["vel"] = Vector2.ZERO
	q["tea"] = Vector2.ZERO          # куда съехал чай: 1 — через край
	q["rush"] = Vector2.ZERO
	q["cups"] = maxi(4, q["best"]) if half else CUPS
	q["safe"] = 0.0
	q["spilt"] = 9.0                 # сколько прошло с последней разбитой пиалы
	q["notice"] = 0.0
	q["lost"] = 0.0
	q["why"] = ""
	q["stand"] = 0.0
	q["beat"] = 0.0
	q["mess"] = []
	q["walk"] = {}
	for k in WALKERS:
		var w: Array = WALKERS[k]
		q["walk"][k] = {"to": 1, "rest": 0.4}
		Kit.put(men[k], _at(w[0]), (w[1] - w[0]).angle(), "tray" if k == "s1" else "breathe", 0.0 if k == "s1" else 5.0)
	for k in EYES:
		Kit.put(men[k], _at(EYES[k][0]), EYES[k][1], "breathe", 5.0)
	Kit.put(men["hero"], _at(HALF if half else START), 0.0 if not half else -PI / 2, "tray_hold", 5.0)
	on["at"] = _eye(men["hero"]["pos"])
	on["zoom"] = 4.0 / 3.0
	on["cut"] = {}
	on["free"] = true


static func _eye(p: Vector2) -> Vector2:
	var v := p / TS - (q["off"] as Vector2)
	return _at(Vector2(clampf(v.x, 27.0, 37.0), clampf(v.y, 9.4, 11.0)))


static func gaze(k: String) -> float:
	var e: Array = EYES[k]
	return e[1] + e[2] * sin(q["t"] * e[3])


static func hard() -> Array:
	return PILLARS


# кто сейчас смотрит на вора и насколько пристально
static func watched(g, p: Vector2) -> float:
	var worst := 0.0
	for k in EYES:
		worst = maxf(worst, Kit.seen(g, _at(EYES[k][0]), gaze(k), [EYES[k][4], WIDE], p, [], q["off"], false))
	return worst


static func tick(g, on: Dictionary, dt: float) -> bool:
	q["t"] += dt
	var men: Dictionary = on["men"]
	var h: Dictionary = men["hero"]
	for m in q["mess"]:
		m["t"] += dt
	for k in EYES:
		men[k]["face"] = gaze(k)
	if q["done"] > 0.0:
		q["done"] += dt
		return q["done"] > 0.5
	_wander(men, dt)
	if q["lost"] > 0.0:
		q["lost"] += dt
		if q["lost"] > 2.0:
			q["tries"] += 1
			_reset(on, q["half"])
			on["dip"] = 0.5
		return false
	on["at"] = (on["at"] as Vector2).lerp(_eye(h["pos"]), 1.0 - exp(-dt * 3.0))
	q["safe"] = maxf(0.0, q["safe"] - dt)
	q["spilt"] += dt
	_hero(g, h, dt)
	_tea(g, h, dt)
	_bump(g, men)
	_watch(g, men, dt)
	var v: Vector2 = h["pos"] / TS - q["off"]
	if not q["half"] and v.x > 39.8:
		q["half"] = true
		q["best"] = q["cups"]
	if v.distance_to(GOAL) < 0.85 and q["lost"] <= 0.0:
		q["done"] = 0.001
		h["walk"] = false
		Kit.act(h, "tray_hold", 5.0)
		g._sfx("good", null, 0.0)
	return false


static func _wander(men: Dictionary, dt: float) -> void:
	for k in WALKERS:
		var w: Array = WALKERS[k]
		var s: Dictionary = q["walk"][k]
		var m: Dictionary = men[k]
		if s["rest"] > 0.0:
			s["rest"] -= dt
			m["walk"] = false
			if k != "s1":
				m["anim"] = "sip" if k == "tipsy" else "beckon"
				m["fps"] = 5.0
			continue
		var to: Vector2 = _at(w[s["to"]])
		var v: Vector2 = to - m["pos"]
		var step: float = w[2] * dt
		m["walk"] = true
		m["anim"] = "tray" if k == "s1" else "stride"
		m["face"] = rotate_toward(m["face"], v.angle(), 8.0 * dt)
		m["gait"] = fposmod(m["gait"] + step / (38.0 / 24.0 if k == "s1" else 5.0), 24.0 if k == "s1" else 12.0)
		if v.length() <= step:
			m["pos"] = to
			s["to"] = 1 - s["to"]
			s["rest"] = w[3]
		else:
			m["pos"] += v.normalized() * step
			if k == "tipsy":      # его ведёт из стороны в сторону
				m["pos"].x = _at(w[0]).x + 15.0 * sin(q["t"] * 2.6)


static func _hero(g, h: Dictionary, dt: float) -> void:
	var mv: Vector2 = g.inp["move"]
	var aim: Vector2 = mv.limit_length() * (SLOW if g.inp["sneak"] else FAST) if mv.length() > 0.1 else Vector2.ZERO
	var was: Vector2 = q["vel"]
	var from: Vector2 = h["pos"]
	var vel := was.lerp(aim, 1.0 - exp(-dt * PULL))
	if vel.length() > 1.0:
		h["pos"] = Kit.step(g, from, vel * dt, q["off"], AREA, hard())
	q["push"] = (vel - was) / maxf(dt, 0.001)
	var real: Vector2 = (h["pos"] - from) / maxf(dt, 0.001)
	if vel.length() > 30.0 and real.length() < vel.length() * 0.4:      # упёрся: чай качнулся вперёд
		vel = real
	q["vel"] = vel
	var going := vel.length() > 14.0
	q["stand"] = 0.0 if going else q["stand"] + dt
	if going:
		h["face"] = rotate_toward(h["face"], (mv if mv.length() > 0.1 else vel).angle(), 9.0 * dt)
		h["gait"] = fposmod(h["gait"] + from.distance_to(h["pos"]) / (38.0 / 24.0), 24.0)
	h["walk"] = going
	h["anim"] = "tray" if going else "tray_hold"
	h["fps"] = 0.0 if going else 5.0
	g.hero.pos = h["pos"]


static func _tea(g, h: Dictionary, dt: float) -> void:
	var push: Vector2 = q["push"]
	var vel: Vector2 = q["vel"]
	var brisk := smoothstep(80.0, 120.0, vel.length())
	if brisk > 0.0:
		q["beat"] += dt
		push += vel.normalized() * STEP * brisk * sin(q["beat"] * SWING)
	var tea: Vector2 = q["tea"]
	var rush: Vector2 = q["rush"]
	rush += (-tea * SWING * SWING - rush * 2.0 * CALM * SWING - push * GAIN) * dt
	tea += rush * dt
	q["tea"] = tea
	q["rush"] = rush
	if tea.length() > 1.0:
		if q["safe"] <= 0.0:
			_spill(g, h, tea.normalized())
		q["tea"] = tea.normalized() * 0.7
		q["rush"] = rush * 0.25


static func _spill(g, h: Dictionary, way: Vector2) -> void:
	q["safe"] = 1.2
	q["spilt"] = 0.0
	q["cups"] -= 1
	q["mess"].append({"a": h["pos"] + Vector2(0, -34), "b": h["pos"] + way * Vector2(34, 22) + Vector2(0, 4), "t": 0.0})
	g._sfx("smash", null, -2.0)
	if q["cups"] < LEFT:
		_lose(g, h, "Растяпа! Вон отсюда!")


static func _bump(g, men: Dictionary) -> void:
	var h: Dictionary = men["hero"]
	if q["safe"] > 0.0 or q["lost"] > 0.0:
		return
	for k in WALKERS:
		var to: Vector2 = h["pos"] - men[k]["pos"]
		if to.length() < 27.0:
			q["rush"] += to.normalized() * 2.0
			q["walk"][k]["rest"] = 1.0
			q["walk"][k]["oops"] = q["t"]
			_spill(g, h, to.normalized())
			return


static func _watch(g, men: Dictionary, dt: float) -> void:
	var h: Dictionary = men["hero"]
	if q["lost"] > 0.0:
		return
	var see := watched(g, h["pos"])
	var why := ""
	if see > 0.0:
		if q["spilt"] < 0.9:
			why = "Пиалы бьёт!"
		elif (q["vel"] as Vector2).length() > 92.0:
			why = "Куда бежишь?"
		elif q["stand"] > 0.8:
			why = "Чего встал?"
	q["why"] = why
	q["notice"] = clampf(q["notice"] + (see * NOTICE if why != "" else -0.45) * dt, 0.0, 1.0)
	if q["notice"] >= 1.0:
		_lose(g, h, "Стой! Ты не из наших слуг!")


static func _lose(g, h: Dictionary, what: String) -> void:
	q["lost"] = 0.001
	q["end"] = what
	h["walk"] = false
	Kit.act(h, "tray_hold", 22.0)
	g._sfx("shout", null, 0.0)


# ---------- рисунок ----------

static func _dot(c: CanvasItem, p: Vector2, x: float, y: float, w: float, h: float, col: Color) -> void:
	c.draw_rect(Rect2((p + Vector2(x, y) * D).snapped(Vector2(D, D)), Vector2(w, h) * D), col)


static func draw_floor(on: Dictionary, c: CanvasItem) -> void:      # коврик музыкантов
	var p: Vector2 = (Vector2(24.75, 6.75) + on["off"]) * TS
	var s := Vector2(210, 102)
	c.draw_rect(Rect2(p, s).grow(4.5), Color("241320"))
	c.draw_rect(Rect2(p, s), Color("d8a03a"))
	c.draw_rect(Rect2(p, s).grow(-4.5), Color("1f5a66"))
	c.draw_rect(Rect2(p, s).grow(-13.5), Color("d8a03a"), false, 1.5)
	for k in 5:
		var o := p + Vector2(27 + k * 39, 51)
		c.draw_colored_polygon(PackedVector2Array([o + Vector2(0, -21), o + Vector2(13.5, 0), o + Vector2(0, 21), o + Vector2(-13.5, 0)]), Color("c23a52"))
		c.draw_colored_polygon(PackedVector2Array([o + Vector2(0, -10.5), o + Vector2(6, 0), o + Vector2(0, 10.5), o + Vector2(-6, 0)]), Color("f0c868"))
	for x in range(0, 210, 6):
		c.draw_rect(Rect2(p + Vector2(x, -6), Vector2(1.5, 4.5)), Color("f0e0b8"))
		c.draw_rect(Rect2(p + Vector2(x, 103.5), Vector2(1.5, 4.5)), Color("f0e0b8"))


static func draw_low(g, on: Dictionary, c: CanvasItem) -> void:
	for m in q["mess"]:
		_puddle(c, m)
	if q["done"] > 0.0:
		return
	var o: Vector2 = on["men"]["hero"]["pos"]      # слуги на одно лицо: вора видно по кругу под ногами
	c.draw_set_transform(o + Vector2(0, -2), 0.0, Vector2(1.0, 0.55))
	c.draw_arc(Vector2.ZERO, 25.0, 0, TAU, 32, Color(0.5, 1.0, 0.9, 0.85), 3.0)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var see := watched(g, o)
	for k in EYES:
		var mine := Kit.seen(g, _at(EYES[k][0]), gaze(k), [EYES[k][4], WIDE], on["men"]["hero"]["pos"], [], q["off"], false)
		Kit.cone(g, c, _at(EYES[k][0]), gaze(k), [EYES[k][4], WIDE], q["notice"] if mine > 0.0 and see > 0.0 else 0.0, [], q["off"])


static func _puddle(c: CanvasItem, m: Dictionary) -> void:
	var u := clampf((m["t"] - 0.28) / 0.5, 0.0, 1.0)
	if u <= 0.0:
		return
	var p: Vector2 = m["b"]
	for y in range(-5, 6):
		var half := snappedf(18.0 * u * sqrt(maxf(0.0, 1.0 - y * y / 34.0)) * (1.0 + 0.12 * sin(y * 1.3 + p.x)), D)
		c.draw_rect(Rect2((p + Vector2(-half, y * D)).snapped(Vector2(D, D)), Vector2(half * 2.0, D)), Color("7a3e1a", 0.45) if absi(y) > 3 else Color("a05a24", 0.5))
	for k in 5:
		var v := Vector2.from_angle(k * 1.26 + p.y) * Vector2(16, 8) * u
		_dot(c, p + v, 0, -2, 4 - k % 2, 3, Color("241320"))
		_dot(c, p + v, 0, -2, 3 - k % 2, 2, Color("eef2ec") if k % 2 else Color("3f9fc0"))


# поднос в руках: лицом от нас — его загораживает спина, поэтому рисуется до человека
static func carry(c: CanvasItem, m: Dictionary, foot: Vector2, back: bool, mine: bool) -> void:
	var way := Vector2.from_angle(m["face"])
	if (way.y < -0.5) != back:
		return
	var tea: Vector2 = q["tea"] if mine and not q.is_empty() else Vector2.ZERO
	var left: int = q["cups"] if mine and not q.is_empty() else CUPS
	var bob := 1.5 * sin(m["gait"] / 24.0 * TAU * 2.0) if m.get("walk", false) or m["to"] != null else 0.0
	var o := (foot + Vector2(way.x * 15.0, -40.5 + way.y * 3.0 + bob)).snapped(Vector2(D, D))
	for y in range(-5, 7):
		var half := roundf(13.0 * sqrt(maxf(0.0, 1.0 - pow((y - 0.5) / 6.4, 2))))
		_dot(c, o, -half, y, half * 2, 1, Color("241320"))
		if y > -5 and y < 5:
			_dot(c, o, -half + 1, y, half * 2 - 2, 1, Color("f0c050") if y < 0 else Color("d8982c") if y < 3 else Color("8a5a1c"))
	for k in 5:
		if k >= left:
			continue
		var spot: Vector2 = [Vector2(0, -1), Vector2(-6, -3), Vector2(6, -3), Vector2(-5, 1), Vector2(5, 1)][k]
		var v := (spot + tea * Vector2(4.0, 1.6)).round()
		_dot(c, o, v.x - 3, v.y - 5, 6, 5, Color("241320"))
		_dot(c, o, v.x - 2, v.y - 4, 4, 3, Color("3f8fc4"))
		_dot(c, o, v.x - 2, v.y - 4, 4, 1, Color("eef6f4"))
		_dot(c, o, v.x - 1, v.y - 4, 2, 1, Color("b06a28"))


static func draw_thing(g, k: String, p: Vector2) -> void:
	var c: CanvasItem = g.world
	var t: float = g.Stage.on["t"]
	if k.begins_with("feast"):
		g.Stage.Art._feast(c, p, int(k.substr(5)) - 1)
		return
	match k:
		"doira":      # бубен с кольцами, в такт
			var o := p + Vector2(0, -36.0 - 3.0 * absf(sin(t * 5.2)))
			c.draw_circle(o, 15.0, Color("241320"))
			c.draw_circle(o, 13.0, Color("a8683a"))
			c.draw_circle(o, 10.0, Color("f0dcb0"))
			c.draw_circle(o + Vector2(-2, -2), 5.0, Color("fff2d0"))
			for n in 8:
				c.draw_circle(o + Vector2.from_angle(n * TAU / 8.0 + 0.1 * sin(t * 20.0)) * 12.0, 1.8, Color("ffd45a"))
		"dutar", "dutar2":
			var a := -0.62 + 0.04 * sin(t * 10.4)
			var o := p + Vector2(-5, -28)
			var v := Vector2.from_angle(a)
			c.draw_line(o, o + v * 48.0, Color("241320"), 7.0)
			c.draw_line(o, o + v * 46.5, Color("8a4a24"), 4.0)
			c.draw_line(o, o + v * 45.0, Color("ffe49a"), 1.0)
			c.draw_circle(o, 12.5, Color("241320"))
			c.draw_circle(o, 10.5, Color("c87a3a"))
			c.draw_circle(o + Vector2(-2, -3), 5.0, Color("e8a860"))
			for s in [0.35, 0.55, 0.75]: c.draw_line(o + v * 45.0 * s + v.orthogonal() * 2.5, o + v * 45.0 * s - v.orthogonal() * 2.5, Color("f0dcb0"), 1.5)


static func draw_top(g, on: Dictionary, c: CanvasItem) -> void:
	var men: Dictionary = on["men"]
	var t: float = q["t"]
	var h: Vector2 = men["hero"]["pos"]
	for n in 3:      # ноты над музыкантами
		var u := fposmod(t * 0.35 + n / 3.0, 1.0)
		var o := _at(Vector2(25.3 + n * 1.55, 6.6)) + Vector2(10.0 * sin(u * 7.0 + n), -36.0 - 40.0 * u)
		var tone := Color(1.0, 0.92, 0.6, sin(u * PI))
		c.draw_circle(o, 4.0, tone)
		c.draw_line(o + Vector2(3.5, 0), o + Vector2(3.5, -14), tone, 2.0)
		c.draw_line(o + Vector2(3.5, -14), o + Vector2(9, -10), tone, 2.0)
	var j: Vector2 = men["juggler"]["pos"]      # жонглёр: четыре шара по кругу
	for n in 4:
		var a: float = t * 4.0 + n * TAU / 4.0
		var o := j + Vector2(cos(a) * 24.0, -78.0 + sin(a) * 20.0)
		c.draw_circle(o, 6.0, Color("241320"))
		c.draw_circle(o, 4.5, [Color("e04a4a"), Color("3fb8a8"), Color("ffd45a"), Color("5a8ae0")][n])
	for m in q["mess"]:      # пиала летит
		if m["t"] < 0.28:
			var u: float = m["t"] / 0.28
			var o: Vector2 = (m["a"] as Vector2).lerp(m["b"], u) - Vector2(0, 16.0 * sin(u * PI))
			_dot(c, o, -4, -3, 8, 5, Color("241320"))
			_dot(c, o, -3, -2, 6, 3, Color("3f9fc0"))
	for k in WALKERS:
		if t - q["walk"][k].get("oops", -9.0) < 1.2:
			Kit.say(g, c, men[k]["pos"] + Vector2(0, -92), {"tipsy": "Ой, качает…", "s1": "Смотри, куда идёшь!", "juggler": "Мои шары!"}[k], "ffe6a8", 15)
		elif k == "tipsy" and fposmod(t, 4.0) < 0.9:
			Kit.say(g, c, men[k]["pos"] + Vector2(0, -88), "Ик!", "ffe6a8", 14)
	if q["done"] > 0.0:
		return
	if q["lost"] > 0.0:
		Kit.say(g, c, h + Vector2(0, -100), q["end"], "ffb09a", 18)
		return
	Kit.arrow(c, _at(GOAL) + Vector2(0, -8), t)
	if q["notice"] > 0.03:
		Kit.eye(g, c, h + Vector2(0, -86), q["notice"])
		if q["why"] != "":
			Kit.say(g, c, h + Vector2(0, -104), q["why"], "ffd0a0", 15)


static func draw_hud(g, _on: Dictionary, c: CanvasItem) -> void:
	if q["done"] > 0.0:
		return
	Kit.goal(c, "Донеси чай до трона", q["t"], 640.0)
	_plate(c)
	if q["lost"] > 0.0:
		c.draw_rect(Rect2(0, 0, 1280, 720), Color(0.03, 0.02, 0.04, smoothstep(1.2, 1.9, q["lost"])))
	elif q["notice"] > 0.03 or watched(g, g.hero.pos) > 0.0:
		Kit.tip(c, "Стража смотрит: иди ровно, не беги и не стой")
	elif q["t"] > 1.0:
		Kit.tip(c, g.Opt.say("Shift  держи: ровный шаг"))


# поднос крупно: видно, как едут пиалы
static func _plate(c: CanvasItem) -> void:
	var o := Vector2(132, 584)
	var tea: Vector2 = q["tea"]
	var n := clampf(tea.length(), 0.0, 1.0)
	var tone := Color("5fd6a0").lerp(Color("ffd45a"), smoothstep(0.35, 0.65, n)).lerp(Color("ff4a3a"), smoothstep(0.7, 0.95, n))
	c.draw_set_transform(o + Vector2(3, 8), 0.0, Vector2(1.0, 0.82))
	c.draw_circle(Vector2.ZERO, 104.0, Color(0, 0, 0, 0.35))
	c.draw_set_transform(o, 0.0, Vector2(1.0, 0.82))
	c.draw_circle(Vector2.ZERO, 104.0, Color("241320"))
	c.draw_circle(Vector2.ZERO, 100.0, tone)
	c.draw_circle(Vector2.ZERO, 91.0, Color("241320"))
	c.draw_circle(Vector2.ZERO, 88.0, Color("e0a83c"))
	c.draw_circle(Vector2.ZERO, 79.0, Color("c8862a"))
	for k in 24:
		var v := Vector2.from_angle(k * TAU / 24.0)
		c.draw_line(v * 68.0, v * 75.0, Color("ffe08a"), 3.0)
	c.draw_arc(Vector2.ZERO, 62.0, 0, TAU, 48, Color("ffe08a"), 2.0)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for k in CUPS:
		var spot := Vector2.ZERO if k == 0 else Vector2.from_angle(k * TAU / 4.0 - PI / 4.0) * 40.0
		var p := o + (spot + tea * 30.0) * Vector2(1.0, 0.82)
		if k >= q["cups"]:
			c.draw_arc(o + spot * Vector2(1.0, 0.82), 13.0, 0, TAU, 20, Color("8a5a1c"), 2.0)
			continue
		c.draw_circle(p + Vector2(2, 4), 18.0, Color(0, 0, 0, 0.3))
		c.draw_circle(p, 18.0, Color("241320"))
		c.draw_circle(p, 16.0, Color("eef6f4"))
		c.draw_arc(p, 14.5, 0, TAU, 24, Color("2f7fb0"), 2.5)
		c.draw_circle(p, 11.5, Color("8a4a1c"))
		c.draw_circle(p + tea * 4.0, 8.5, Color("c87a30"))
		c.draw_circle(p + tea * 5.0 + Vector2(-3, -3), 2.5, Color("ffe0a0"))
