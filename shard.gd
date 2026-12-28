extends RefCounted
# Базар, второе задание, Дом менялы: пробраться к куску скрижали (сценка вокруг: stage.gd, "shard"; зал: bosses.gd).
#   один сторож ходит кругом с фонарём, второй дремлет у ларца. На полу рассыпаны монеты: по ним только крадучись
#   звякнуло — дремлющий просыпается и смотрит, а ходячий идёт на звук. Заметили — сразу заново
# Проверка: tools/shard_test.gd
const TS := 48.0
const Pix := preload("res://pix.gd")
const Kit := preload("res://quest_kit.gd")
const AREA := [Rect2(0.8, 1.5, 20.4, 9.8)]
const BOX := Vector2(11.0, 2.3)      # ларец
const START := Vector2(11.0, 11.0)
const WALLS := [Rect2(3.8, 3.2, 1.7, 1.0), Rect2(16.6, 3.2, 1.7, 1.0), Rect2(3.8, 8.0, 1.7, 1.0), Rect2(16.6, 8.0, 1.7, 1.0), Rect2(10.6, 9.2, 0.8, 0.6), Rect2(7.3, 5.2, 1.4, 0.7), Rect2(13.3, 5.2, 1.4, 0.7)]
const HARD := [[11.0, 2.1, 20.0], [7.65, 5.6, 18.0], [8.35, 5.6, 18.0], [13.65, 5.6, 18.0], [14.35, 5.6, 18.0], [13.1, 2.9, 12.0]]
const BOXES := [Vector2(7.65, 5.8), Vector2(8.35, 5.8), Vector2(13.65, 5.8), Vector2(14.35, 5.8)]      # ящики посреди зала
const ROUND := [Vector2(6.4, 3.0), Vector2(15.8, 3.0), Vector2(15.8, 7.6), Vector2(6.4, 7.6)]
const COINS := [Vector2(9.6, 7.6), Vector2(11.4, 7.7), Vector2(13.1, 7.5), Vector2(10.4, 5.6), Vector2(11.9, 5.4), Vector2(9.5, 4.3), Vector2(11.2, 4.0), Vector2(5.9, 5.7), Vector2(16.3, 5.5), Vector2(12.6, 4.3), Vector2(8.7, 3.0)]
const SEE := {"p1": [4.0, 0.44], "p2": [4.4, 0.55]}
const HOLD := 1.6

static var q := {}
static var demo_hold := false


static func _at(v: Vector2) -> Vector2:
	return (v + q["off"]) * TS


static func begin(g, on: Dictionary) -> void:
	q = {"off": on["off"], "t": 0.0, "tries": 0, "moved": 0.0, "done": 0.0, "rang": 0}
	_reset(g, on)


static func _reset(_g, on: Dictionary) -> void:
	var men: Dictionary = on["men"]
	q["notice"] = {"p1": 0.0, "p2": 0.0}
	q["i"] = 1
	q["wait"] = 0.0
	q["hear"] = Vector2.INF
	q["wake"] = 0.0
	q["hold"] = 0.0
	q["caught"] = 0.0
	q["who"] = ""
	q["on"] = -1
	q["pop"] = []
	Kit.put(men["hero"], _at(START), -PI / 2, "breathe", 5.0)
	Kit.put(men["p1"], _at(ROUND[0]), 0.0, "breathe", 5.0)
	Kit.put(men["p2"], _at(Vector2(13.1, 3.0)), PI / 2, "doze", 1.2)
	on["at"] = _eye(men["hero"]["pos"])
	on["zoom"] = 4.0 / 3.0
	on["cut"] = {}


static func _eye(p: Vector2) -> Vector2:      # ларец всегда в кадре
	return Vector2(_at(Vector2(11.0, 0)).x, clampf(p.y - 60.0, _at(Vector2(0, 5.0)).y, _at(Vector2(0, 5.9)).y))


static func tick(g, on: Dictionary, dt: float) -> bool:
	q["t"] += dt
	var men: Dictionary = on["men"]
	if q["done"] > 0.0:
		q["done"] += dt
		return q["done"] > 0.4
	if q["caught"] > 0.0:
		q["caught"] += dt
		if q["caught"] > 1.5:
			_reset(g, on)
			on["dip"] = 0.5
		return false
	_hero(g, men, dt)
	_coins(g, men, dt)
	on["at"] = (on["at"] as Vector2).lerp(_eye(men["hero"]["pos"]), 1.0 - exp(-dt * 3.0))
	_round(men["p1"], dt)
	_doze(men, dt)
	for k in SEE:
		var s := sees(g, on, k)
		q["notice"][k] = clampf(q["notice"][k] + (dt * s / 0.6 if s > 0.0 else -dt * 0.9), 0.0, 1.0)
		if q["notice"][k] >= 1.0:
			_caught(g, men, k)
			return false
	return false


static func at_box(p: Vector2) -> bool:
	return p.distance_to(_at(BOX)) < 60.0


static func _hero(g, men: Dictionary, dt: float) -> void:
	var m: Dictionary = men["hero"]
	if at_box(m["pos"]) and (demo_hold or g.Opt.down("interact")):
		q["hold"] += dt
		m["walk"] = false
		m["anim"] = "steal"
		m["fps"] = 5.0
		m["face"] = rotate_toward(m["face"], (_at(BOX) - m["pos"]).angle(), 12.0 * dt)
		if q["hold"] >= HOLD:
			q["done"] = 0.001
			Kit.act(m, "breathe", 5.0)
			for k in ["p1", "p2"]:
				men[k]["to"] = null
		return
	q["hold"] = 0.0
	if Kit.walk(g, m, g.inp["move"], g.inp["sneak"], dt, q["off"], AREA, HARD):
		q["moved"] += dt


static func _coins(g, men: Dictionary, dt: float) -> void:
	for p in q["pop"]:
		p[1] += dt
	q["pop"] = q["pop"].filter(func(p): return p[1] < 1.0)
	var m: Dictionary = men["hero"]
	var now := -1
	for n in COINS.size():
		var d: Vector2 = m["pos"] - _at(COINS[n])
		if absf(d.x) < 38.0 and absf(d.y) < 17.0:
			now = n
	if now >= 0 and now != q["on"] and m["walk"] and not g.inp["sneak"]:
		q["rang"] += 1
		q["pop"].append([_at(COINS[now]), 0.0])
		q["hear"] = _at(COINS[now])
		q["wake"] = 3.4
		q["wait"] = 0.35
		men["p1"]["to"] = null
		men["p1"]["turn"] = (q["hear"] - men["p1"]["pos"]).angle()
		Kit.act(men["p1"], "breathe", 5.0)
		g._sfx("coin", q["hear"], 3.0)
	if now < 0 or not g.inp["sneak"] or now != q["on"]:
		q["on"] = now if g.inp["sneak"] or m["walk"] else q["on"]


# обход. Услышал звон — идёт туда и осматривается
static func _round(m: Dictionary, dt: float) -> void:
	if m["to"] != null:
		return
	q["wait"] -= dt
	if q["wait"] > 0.0:
		return
	if q["hear"] != Vector2.INF:
		if m["pos"].distance_to(q["hear"]) > 70.0:
			m["to"] = m["pos"] + (q["hear"] - m["pos"]).limit_length(m["pos"].distance_to(q["hear"]) - 60.0)
			m["speed"] = 96.0
			return
		q["hear"] = Vector2.INF
		q["wait"] = 1.5
		Kit.act(m, "spy", 16.0, true)
		return
	m["once"] = false
	m["to"] = _at(ROUND[q["i"]])
	m["speed"] = 66.0
	q["i"] = (q["i"] + 1) % ROUND.size()


static func _doze(men: Dictionary, dt: float) -> void:
	var m: Dictionary = men["p2"]
	if q["wake"] > 0.0:
		q["wake"] -= dt
		if m["anim"] == "doze":
			Kit.act(m, "spy", 8.0, true)
			m["turn"] = clampf((men["hero"]["pos"] - m["pos"]).angle(), 0.9, 2.4)
		if q["wake"] <= 0.0:
			Kit.act(m, "doze", 1.2)
			m["turn"] = PI / 2


static func awake() -> bool:
	return q["wake"] > 0.0 and q["wake"] < 2.9      # полсекунды продирает глаза


static func sees(g, on: Dictionary, k: String) -> float:
	if k == "p2" and not awake():
		return 0.0
	var m: Dictionary = on["men"][k]
	return Kit.seen(g, m["pos"], m["face"], SEE[k], on["men"]["hero"]["pos"], WALLS, q["off"], k == "p1")


static func _caught(g, men: Dictionary, k: String) -> void:
	q["caught"] = 0.001
	q["who"] = k
	q["tries"] += 1
	men["p1"]["to"] = null
	var m: Dictionary = men[k]
	m.erase("turn")
	m["face"] = (men["hero"]["pos"] - m["pos"]).angle()
	Kit.act(m, "alert", 10.0, true)
	men["hero"]["walk"] = false
	Kit.act(men["hero"], "alert", 10.0, true)
	g._sfx("block", null, -4.0)


# ---------- рисунок ----------

static func _r(n: int, k: int, axis: int) -> float:      # место монеты: всегда одно и то же, от -1 до 1
	return Pix._h(n * 31 + k, axis * 7 + n, 17) * 2.0 - 1.0


static func draw_floor(on: Dictionary, c: CanvasItem) -> void:
	for n in COINS.size():      # россыпь монет
		var p := ((COINS[n] + on["off"]) * TS as Vector2).snapped(Vector2(1.5, 1.5))
		for k in 26:
			var v := Vector2(_r(n, k, 1) * 36.0, _r(n, k, 2) * 14.0).snapped(Vector2(1.5, 1.5))
			var silver := (k + n) % 5 == 0
			c.draw_rect(Rect2(p + v + Vector2(-1.5, -1.5), Vector2(12, 9)), Color("2a1118"))
			c.draw_rect(Rect2(p + v, Vector2(9, 6)), Color("e6eef8") if silver else Color("ffc23a"))
			c.draw_rect(Rect2(p + v, Vector2(7.5, 1.5)), Color("ffffff") if silver else Color("fffbd0"))
		var u := fposmod(on["t"] * 0.6 + n * 0.37, 1.0)      # блик бежит по монетам
		var w := Vector2(_r(n, int(on["t"] * 0.6 + n * 0.37) % 26, 1) * 34.0, _r(n, int(on["t"] * 0.6 + n * 0.37) % 26, 2) * 12.0) + p
		var l := 7.0 * sin(u * PI)
		c.draw_rect(Rect2(w - Vector2(l, 0.75), Vector2(l * 2.0, 1.5)), Color(1, 1, 0.85, 0.9))
		c.draw_rect(Rect2(w - Vector2(0.75, l), Vector2(1.5, l * 2.0)), Color(1, 1, 0.85, 0.9))


static func draw_low(g, on: Dictionary, c: CanvasItem) -> void:
	if q["done"] > 0.0:
		return
	for k in SEE:
		if k == "p1" or awake():
			Kit.cone(g, c, on["men"][k]["pos"], on["men"][k]["face"], SEE[k], q["notice"][k], WALLS, q["off"])


static func draw_thing(g, k: String, p: Vector2) -> void:
	if k.begins_with("box"):
		g._draw_prop({"name": "crate", "pos": p, "cols": [], "kind": "deco", "taken": false, "t": 0.0})
		return
	var c: CanvasItem = g.world
	var up: float = g.Stage.on["v"].get("up", 0.0)      # кусок поднялся над ладонью
	var t: float = g.Stage.on["t"]
	if k == "piece":
		if up > 0.0:
			var o: Vector2 = g.Stage.on["men"]["hero"]["pos"] + Vector2(0, -40.0 - 66.0 * up)
			for r in 4:
				c.draw_circle(o, 46.0 - r * 10.0, Color(0.4, 1.0, 0.92, 0.08 * up))
			_piece(g, c, o)
		return
	var dot := func(x: float, y: float, w: float, h: float, col: String): c.draw_rect(Rect2((p + Vector2(x, y) * 1.5).snapped(Vector2(1.5, 1.5)), Vector2(w, h) * 1.5), Color(col))
	Pix.shadow(c, p + Vector2(0, -2), 26.0, 0.45)
	dot.call(-16, -15, 32, 15, "2a1420")      # подставка под сукном и открытый ларец
	dot.call(-15, -14, 30, 13, "1f5a6a")
	dot.call(-15, -14, 30, 2, "3a8a92")
	for x in range(-14, 15, 4):
		dot.call(x, -3, 2, 1, "f2c851")
	dot.call(-13, -34, 26, 12, "2a1420")
	dot.call(-12, -33, 24, 10, "7a3a26")
	dot.call(-10, -31, 20, 8, "3a1a2a")
	dot.call(-13, -23, 26, 9, "2a1420")
	dot.call(-12, -22, 24, 7, "a8553a")
	dot.call(-12, -22, 24, 1, "e08a58")
	for x in [-12, -1, 10]:
		dot.call(x, -22, 2, 7, "f2c04c")
	if g.Stage.on["v"].get("got", 0.0) <= 0.0:
		var o := p + Vector2(0, -43.5)
		c.draw_circle(o, 24.0 + 3.0 * sin(t * 2.6), Color(0.4, 1.0, 0.92, 0.16))
		_piece(g, c, o)
		if g.Stage.on["play"] != null:
			Kit.arrow(c, p + Vector2(0, -92), t)


static func _piece(g, c: CanvasItem, at: Vector2) -> void:      # левый верхний кусок, по середине картинки
	c.draw_texture_rect_region(g.Stage.Art._tablets()[0], Rect2((at - Vector2(10.5, 12.75)).snapped(Vector2(1.5, 1.5)), Vector2(24, 27)), Rect2(0, 0, 16, 18))


static func draw_top(g, on: Dictionary, c: CanvasItem) -> void:
	for p in q["pop"]:
		Kit.say(g, c, p[0] + Vector2(0, -26.0 - 24.0 * p[1]), "дзынь!", "ffd08a", 15)
	if q["done"] > 0.0:
		return
	for k in SEE:
		var top: Vector2 = on["men"][k]["pos"] + Vector2(0, -90)
		if q["caught"] > 0.0 and q["who"] == k:
			Kit.say(g, c, top, "Вор в доме!", "ffb09a")
		elif q["notice"][k] > 0.03:
			Kit.eye(g, c, top, q["notice"][k])
		elif k == "p2" and q["wake"] <= 0.0:
			var u := fposmod(q["t"] * 0.5, 1.0)
			g._ink(c, ThemeDB.fallback_font, top + Vector2(10 + u * 12.0, 8 - u * 22.0), "z", HORIZONTAL_ALIGNMENT_LEFT, -1, 14 + int(u * 7.0), Color(0.8, 0.95, 1.0, 1.0 - u))
		elif k == "p2" and not awake():
			Kit.say(g, c, top, "А? Что?", "ffd08a")
		elif k == "p1" and q["hear"] != Vector2.INF:
			Kit.say(g, c, top, "Кто там?", "ffd08a")
	if q["hold"] > 0.0:
		Kit.bar(c, on["men"]["hero"]["pos"] + Vector2(0, -92), q["hold"] / HOLD)


static func draw_hud(g, on: Dictionary, c: CanvasItem) -> void:
	if q["done"] > 0.0:
		return
	Kit.goal(c, "Доберись до куска скрижали в ларце", q["t"], 292.0)
	if q["caught"] <= 0.0:
		if at_box(on["men"]["hero"]["pos"]):
			Kit.tip(c, g.Opt.say("E  держи: взять кусок"))
		else:
			Kit.tip(c, "%s  красться: монеты на полу не зазвенят" % g.Opt.key_name(g.Opt.code("sneak")))
	Kit.dark(c, q["caught"])
