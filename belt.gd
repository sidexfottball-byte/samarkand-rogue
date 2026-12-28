extends RefCounted
# Базар, второе задание, улица: снять ключ с пояса Абдулла-бая, пока он идёт домой (сценка вокруг: stage.gd, "belt").
#   он идёт к Дому менялы и на поворотах оглядывается: тогда вор должен стоять среди людей или за ящиками
#   ключ на шнурке с тремя узлами: подойти сзади и держать E, вор сам идёт следом. Развязанный узел остаётся развязанным
# Дошёл до двери с ключом — сразу заново. Проверка: tools/belt_test.gd
const TS := 48.0
const Pix := preload("res://pix.gd")
const Kit := preload("res://quest_kit.gd")
const AREA := [Rect2(22.5, 22.4, 23.0, 5.2), Rect2(24.3, 15.6, 2.4, 7.0), Rect2(22.5, 11.0, 18.0, 4.7)]      # ряд, переулок, двор оружейников
const WALLS := [Rect2(24.2, 19.9, 1.0, 0.9), Rect2(25.2, 12.0, 2.2, 0.7), Rect2(30.2, 26.1, 2.0, 1.1), Rect2(25.2, 26.1, 2.0, 1.1), Rect2(39.2, 26.1, 2.0, 1.1), Rect2(34.6, 26.0, 2.0, 0.8)]
const BOXES := [Vector2(24.45, 20.7), Vector2(25.05, 20.75)]
const HARD := [[24.45, 20.5, 20.0], [25.0, 20.55, 18.0]]
# дорога домой: [точка, куда оглянуться или null, что бормочет]
const WAY := [[Vector2(33.2, 24.1), 0.0, "Кто здесь?"], [Vector2(27.6, 23.7), 0.05, "Показалось…"], [Vector2(25.5, 22.9), null, ""], [Vector2(25.5, 17.6), PI / 2, "Шаги?"], [Vector2(25.4, 14.6), null, ""], [Vector2(23.6, 13.2), 0.55, "Хм…"], [Vector2(20.7, 12.25), null, ""]]
const SPOTS := [Vector2(36.3, 23.2), Vector2(30.6, 24.9), Vector2(27.9, 14.9)]      # где стоят люди
const NEAR := 1.4
const START := [Vector2(41.6, 24.0), Vector2(38.4, 24.1)]      # вор и Абдулла-бай
const PACE := 74.0
const BACK := [5.4, 0.42]      # оглянулся
const FORE := [3.0, 0.40]      # смотрит вперёд
const REACH := 1.25
const KNOT := 1.5      # столько держать E на один узел шнурка
const KNOTS := 3

static var q := {}
static var demo_hold := false


static func _at(v: Vector2) -> Vector2:
	return (v + q["off"]) * TS


static func begin(g, on: Dictionary) -> void:
	q = {"off": on["off"], "t": 0.0, "tries": 0, "moved": 0.0, "done": 0.0, "near": false}
	_reset(g, on)


static func _reset(g, on: Dictionary) -> void:
	var men: Dictionary = on["men"]
	q["i"] = 0             # к какой точке идёт
	q["look"] = -1.0       # сколько уже оглядывается; меньше нуля: идёт
	q["notice"] = 0.0
	q["hold"] = 0.0
	q["knots"] = 0
	q["caught"] = 0.0
	q["home"] = false
	Kit.put(men["hero"], _at(START[0]), PI, "breathe", 5.0)
	Kit.put(men["abdulla"], _at(START[1]), PI, "stride", 0.0)
	Kit.put(men["p1"], _at(START[1] + Vector2(-2.1, 0.1)), PI, "stride", 0.0)
	_send(men, 0)
	on["at"] = _eye(men)
	on["zoom"] = 4.0 / 3.0
	on["cut"] = {}
	g.town.stream(g, 1.0)
	g.town.ready_now(g)


static func _send(men: Dictionary, n: int) -> void:
	q["i"] = n
	q["look"] = -1.0
	men["abdulla"]["to"] = _at(WAY[n][0])
	men["abdulla"]["speed"] = PACE
	men["abdulla"]["once"] = false


static func _eye(men: Dictionary) -> Vector2:
	return (men["hero"]["pos"] as Vector2).lerp(men["abdulla"]["pos"], 0.4)


static func tick(g, on: Dictionary, dt: float) -> bool:
	q["t"] += dt
	var men: Dictionary = on["men"]
	g.town.stream(g, dt)
	if q["done"] > 0.0:
		q["done"] += dt
		on["at"] = (on["at"] as Vector2).lerp(_eye(men), 1.0 - exp(-dt * 4.0))
		return q["done"] > 0.9
	if q["caught"] > 0.0:
		q["caught"] += dt
		if q["caught"] > 1.5:
			_reset(g, on)
			on["dip"] = 0.5
		return false
	_hero(g, men, dt)
	_boss(g, men, dt)
	_escort(men, dt)
	on["at"] = (on["at"] as Vector2).lerp(_eye(men), 1.0 - exp(-dt * 4.0))
	var s := sees(g, on)
	var was: float = q["notice"]
	q["notice"] = clampf(was + (dt * s / 0.55 if s > 0.0 else -dt * 0.9), 0.0, 1.0)
	if was <= 0.0 and s > 0.0:
		g._sfx("rustle", men["abdulla"]["pos"], -2.0)
	if q["notice"] >= 1.0 or q["home"]:
		_caught(g, men)
	return false


static func behind(men: Dictionary) -> bool:      # за спиной и на расстоянии руки
	var to: Vector2 = men["hero"]["pos"] - men["abdulla"]["pos"]
	return to.length() < REACH * TS and absf(angle_difference(men["abdulla"]["face"], to.angle())) > 1.75


static func _hero(g, men: Dictionary, dt: float) -> void:
	var m: Dictionary = men["hero"]
	var a: Dictionary = men["abdulla"]
	var press: bool = demo_hold or g.Opt.down("interact")
	q["near"] = behind(men) and q["look"] < 0.8
	if q["near"] and press:
		q["hold"] += dt
		var back: Vector2 = a["pos"] - Vector2.from_angle(a["face"]) * 38.0      # сам держится за спиной
		var to: Vector2 = back - m["pos"]
		Kit.walk(g, m, to / 30.0, false, dt, q["off"], AREA, HARD, 130.0)
		m["face"] = a["face"]
		if a["to"] == null:
			m["anim"] = "steal"
			m["fps"] = 5.0
			m["walk"] = false
		var knots := int(q["hold"] / KNOT)
		if knots > q["knots"]:
			q["knots"] = knots
			g._sfx("rustle", null, 0.0)
		if knots >= KNOTS:
			q["done"] = 0.001
			Kit.act(m, "breathe", 5.0)
			m["walk"] = false
			g._sfx("coin", null, 0.0)
		return
	q["hold"] = maxf(q["knots"] * KNOT, q["hold"] - dt * 1.5)
	if Kit.walk(g, m, g.inp["move"], g.inp["sneak"], dt, q["off"], AREA, HARD):
		q["moved"] += dt


static func _boss(g, men: Dictionary, dt: float) -> void:
	var m: Dictionary = men["abdulla"]
	if m["to"] != null:
		return
	var w: Array = WAY[q["i"]]
	if w[1] == null:
		if q["i"] + 1 >= WAY.size():
			q["home"] = true      # дома, а ключ всё ещё на поясе
			return
		_send(men, q["i"] + 1)
		return
	if q["look"] < 0.0:
		q["look"] = 0.0
		Kit.act(m, "breathe", 5.0)
		g._sfx("rustle", m["pos"], -4.0)
	var was: float = q["look"]
	q["look"] += dt
	if was < 0.85 and q["look"] >= 0.85:      # до этого было время спрятаться
		m["turn"] = w[1]
		Kit.act(m, "spy", 12.6, true)
	if q["look"] > 2.8:
		_send(men, q["i"] + 1)


static func looks() -> bool:
	return q["look"] >= 0.85 and q["look"] <= 2.8


# приказчик держится впереди
static func _escort(men: Dictionary, _dt: float) -> void:
	var m: Dictionary = men["p1"]
	if m["to"] != null or q["look"] >= 0.0:
		return
	var n: int = mini(q["i"] + 1, WAY.size() - 1)
	var goal := _at(WAY[n][0] + (Vector2(-1.3, 0.1) if n == WAY.size() - 1 else Vector2.ZERO))
	if m["pos"].distance_to(goal) > 6.0 and m["pos"].distance_to(men["abdulla"]["pos"]) < 210.0:
		m["to"] = goal
		m["speed"] = PACE + 4.0


static func hid(on: Dictionary) -> bool:
	return SPOTS.any(func(v: Vector2): return (on["men"]["hero"]["pos"] as Vector2).distance_to(_at(v)) < NEAR * TS)


static func sees(g, on: Dictionary) -> float:
	if hid(on):
		return 0.0
	var m: Dictionary = on["men"]["abdulla"]
	return Kit.seen(g, m["pos"], m["face"], BACK if looks() else FORE, on["men"]["hero"]["pos"], WALLS, q["off"], false)


static func _caught(g, men: Dictionary) -> void:
	q["caught"] = 0.001
	q["tries"] += 1
	for k in ["abdulla", "p1"]:
		men[k]["to"] = null
		men[k].erase("turn")
		Kit.act(men[k], "breathe", 5.0)
	if not q["home"]:
		men["abdulla"]["face"] = (men["hero"]["pos"] - men["abdulla"]["pos"]).angle()
		Kit.act(men["abdulla"], "gasp", 12.0, true)
	men["hero"]["walk"] = false
	Kit.act(men["hero"], "alert", 10.0, true)
	g._sfx("block", null, -4.0)


# ---------- рисунок ----------

static func draw_low(g, on: Dictionary, c: CanvasItem) -> void:
	if q["done"] > 0.0:
		return
	for v in SPOTS:
		if g._in_view(_at(v), 160.0):
			Kit.ring(c, _at(v), NEAR * TS, q["t"])
	var m: Dictionary = on["men"]["abdulla"]
	if q["look"] < 0.0 or looks():
		Kit.cone(g, c, m["pos"], m["face"], BACK if looks() else FORE, q["notice"], WALLS, q["off"])


static func draw_thing(g, k: String, p: Vector2) -> void:
	if k.begins_with("box"):
		g._draw_prop({"name": "crate", "pos": p, "cols": [], "kind": "deco", "taken": false, "t": 0.0})


static func key(c: CanvasItem, p: Vector2, t: float) -> void:      # ключ качается на поясе
	var o := (p + Vector2(1.5 * sin(t * 7.0), 0)).snapped(Vector2(1.5, 1.5))
	for r in [[-3, -1, 7, 13, "2a1118"], [-2, 0, 5, 5, "ffd45a"], [-1, 1, 3, 3, "2a1118"], [-1, 5, 2, 7, "ffd45a"], [1, 8, 2, 1, "ffd45a"], [1, 10, 2, 1, "ffd45a"], [-2, 0, 1, 4, "fff3c0"]]:
		c.draw_rect(Rect2(o + Vector2(r[0], r[1]) * 1.5, Vector2(r[2], r[3]) * 1.5), Color(r[4]))


static func draw_top(g, on: Dictionary, c: CanvasItem) -> void:
	var m: Dictionary = on["men"]["abdulla"]
	var h: Vector2 = on["men"]["hero"]["pos"]
	if q["done"] > 0.0:
		key(c, h + Vector2(0, -96 - 10.0 * minf(1.0, q["done"] * 3.0)), q["t"])
		return
	var side: float = -signf(cos(m["face"])) if absf(cos(m["face"])) > 0.3 else 1.0
	key(c, m["pos"] + Vector2(side * 15.0, -36.0), q["t"])
	var top: Vector2 = m["pos"] + Vector2(0, -92)
	if q["caught"] > 0.0:
		Kit.say(g, c, top, "Ушёл домой вместе с ключом!" if q["home"] else "Вор! Ты чего ко мне лезешь?", "ffb09a")
	elif q["notice"] > 0.03:
		Kit.eye(g, c, top, q["notice"])
	elif q["look"] >= 0.0:
		Kit.say(g, c, top, String(WAY[q["i"]][2]), "ffd08a", 15)
	if q["near"] or q["hold"] > q["knots"] * KNOT + 0.02:
		for n in KNOTS:      # три узла шнурка
			var o := h + Vector2(-24 + n * 24, -92)
			c.draw_circle(o, 10.0, Color(0.07, 0.05, 0.05, 0.85))
			c.draw_circle(o, 7.0, Color("5a4030"))
			var u := clampf(q["hold"] / KNOT - n, 0.0, 1.0)
			if u > 0.0:
				c.draw_circle(o, 7.0 * u, Color("ffd45a"))
	elif hid(on):
		Kit.say(g, c, h + Vector2(0, -82), "не видно", "a8f0e0", 12)


static func draw_hud(g, _on: Dictionary, c: CanvasItem) -> void:
	if q["done"] > 0.0:
		return
	Kit.goal(c, "Сними ключ с пояса, пока Абдулла-бай идёт домой", q["t"])
	if q["caught"] <= 0.0:
		if q["near"]:
			Kit.tip(c, g.Opt.say("E  держи: развязать узел на шнурке"))
		elif q["look"] >= 0.0:
			Kit.tip(c, "Сейчас обернётся! Встань к людям или за ящики")
		elif q["moved"] < 1.0:
			Kit.tip(c, "Подойди сзади. Оглянется: прячься среди людей")
	Kit.dark(c, q["caught"])
