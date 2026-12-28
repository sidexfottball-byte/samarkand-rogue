extends RefCounted
# Базар, первое задание: подменить фальшивую гирю Абдулла-бая (сценка вокруг: stage.gd, "weight").
#   толпа гуляет по площади: рядом с ней вора не видно; приказчики ходят дозором, Абдулла-бай то торгуется, то оглядывается
#   у скамеечки за прилавком E держать — гиря подменена, потом назад в толпу. Заметили — сразу заново, с последнего шага
# Проверка: tools/weight_test.gd. Посмотреть: --district=city:bazaar --day --demo=stage:weight
const TS := 48.0
const Pix := preload("res://pix.gd")
const Kit := preload("res://quest_kit.gd")
const AREA := Rect2(22.5, 24.3, 23.0, 9.1)      # дальше площади не уйти
const STOOL := Vector2(37.2, 27.55)             # скамеечка с фальшивой гирей
const HOLD := 2.2
const START := Vector2(28.9, 30.9)
const AGAIN := Vector2(37.9, 26.7)              # попался уже с гирей: начинает отсюда
# что загораживает взгляд, в плитках: прилавки, ящики, фонтан, доска, столбы
const WALLS := [Rect2(25.2, 26.1, 2.0, 1.1), Rect2(30.2, 26.1, 2.0, 1.1), Rect2(39.2, 26.1, 2.0, 1.1), Rect2(44.2, 26.1, 2.0, 1.1), Rect2(34.2, 25.6, 2.7, 0.7), Rect2(38.4, 26.0, 0.8, 0.8), Rect2(33.0, 31.2, 3.0, 1.4), Rect2(37.4, 29.7, 1.2, 0.4)]
const BOXES := [Vector2(34.6, 26.2), Vector2(35.55, 26.1), Vector2(36.5, 26.2), Vector2(38.8, 26.75)]
# круги, сквозь которые не пройти: [x, y, радиус в точках]
const HARD := [[34.75, 28.4, 20.0], [35.45, 28.4, 22.0], [36.15, 28.4, 20.0], [35.45, 27.8, 15.0], [37.2, 27.5, 13.0], [34.6, 26.05, 21.0], [35.55, 25.95, 21.0], [36.5, 26.05, 21.0], [38.8, 26.6, 19.0]]
# дозор: [точка, куда смотрит, сколько стоит]
const WATCH := {
	"p1": [[Vector2(33.4, 28.75), 1.3, 2.0], [Vector2(30.6, 28.9), 0.9, 2.2]],
	"p2": [[Vector2(41.8, 24.95), 2.9, 1.8], [Vector2(31.2, 24.95), 0.25, 2.0]],
}
const PACE := {"p1": 62.0, "p2": 74.0}
const SEE := {"p1": [4.0, 0.46], "p2": [4.2, 0.42], "abdulla": [3.5, 0.52]}      # докуда видит, в плитках, и вполовину угла
# толпа: гуляет туда и обратно, у прилавка зевает подольше
const STROLL := [[Vector2(29.7, 32.5), 1.6], [Vector2(33.0, 30.0), 6.5]]
const WALKERS := {"w1": Vector2(-0.75, 0.15), "w2": Vector2(0.65, -0.35), "w3": Vector2(0.1, 0.75), "w4": Vector2(-0.35, -0.65)}
const STAND := Vector2(40.0, 30.35)             # кучка зевак у доски
const NEAR := 1.45

static var q := {}
static var demo_hold := false


static func _at(v: Vector2) -> Vector2:
	return (v + q["off"]) * TS


static func begin(g, on: Dictionary) -> void:
	q = {"off": on["off"], "t": 0.0, "swap": false, "hold": 0.0, "sly": 0.0, "caught": 0.0, "who": "", "tries": 0, "moved": 0.0, "done": 0.0}
	_reset(g, on)


static func _reset(_g, on: Dictionary) -> void:
	var men: Dictionary = on["men"]
	q["notice"] = {"p1": 0.0, "p2": 0.0, "abdulla": 0.0}
	q["way"] = {"p1": [0, 0.8], "p2": [0, 0.6]}
	q["crowd"] = [0, 2.6]
	q["shift"] = [0, 4.0]      # Абдулла-бай: 0 торгуется, 1 насторожился, 2 оглядывается
	q["hold"] = 0.0
	q["caught"] = 0.0
	for k in WATCH:
		Kit.put(men[k], _at(WATCH[k][0][0]), WATCH[k][0][1], "breathe", 5.0)
	for k in WALKERS:
		Kit.put(men[k], _at(STROLL[0][0] + WALKERS[k]), -0.4, "breathe", 5.0)
	Kit.put(men["hero"], _at(AGAIN if q["swap"] else START), -0.5, "breathe", 5.0)
	Kit.put(men["abdulla"], _at(Vector2(35.45, 27.95)), PI / 2, "weigh", 11.0)
	if not q["swap"]:
		on["at"] = _eye(men["hero"]["pos"])
	on["zoom"] = 4.0 / 3.0
	on["cut"] = {}


# true — задание сделано, сценка идёт дальше
static func tick(g, on: Dictionary, dt: float) -> bool:
	q["t"] += dt
	var men: Dictionary = on["men"]
	if q["done"] > 0.0:
		q["done"] += dt
		return q["done"] > 0.7
	if q["caught"] > 0.0:
		q["caught"] += dt
		if q["caught"] > 1.5:
			_reset(g, on)
			on["dip"] = 0.5
		return false
	_hero(g, men["hero"], dt)
	_stroll(men, dt)
	for k in WATCH:
		_watch(men[k], k, dt)
	_shift(g, men["abdulla"], dt)
	_look(g, on, dt)
	if q["caught"] > 0.0:
		return false
	_swap(g, men["hero"], dt)
	on["at"] = (on["at"] as Vector2).lerp(_eye(men["hero"]["pos"]), 1.0 - exp(-dt * 4.0))
	if q["swap"] and hid(on):
		q["done"] = 0.001
		men["hero"]["anim"] = "breathe"
		men["hero"]["walk"] = false
	return false


static func _eye(p: Vector2) -> Vector2:
	return Vector2(clampf(p.x, _at(Vector2(32.0, 0)).x, _at(Vector2(36.0, 0)).x), clampf(p.y, _at(Vector2(0, 28.7)).y, _at(Vector2(0, 29.6)).y))


static func _hero(g, m: Dictionary, dt: float) -> void:
	if Kit.walk(g, m, g.inp["move"] if q["hold"] <= 0.0 else Vector2.ZERO, g.inp["sneak"], dt, q["off"], [AREA], HARD):
		q["moved"] += dt
	if q["hold"] > 0.0:
		m["anim"] = "steal"
		m["fps"] = 6.0


static func _press(p: Vector2) -> float:
	return Kit.press(HARD, q["off"], p)


static func _stroll(men: Dictionary, dt: float) -> void:
	var w: Array = q["crowd"]
	if WALKERS.keys().any(func(k): return men[k]["to"] != null):
		return
	w[1] -= dt
	if w[1] > 0.0:
		return
	w[0] = (w[0] + 1) % STROLL.size()
	w[1] = STROLL[w[0]][1]
	for k in WALKERS:
		men[k]["to"] = _at(STROLL[w[0]][0] + WALKERS[k])
		men[k]["speed"] = 46.0


static func heart(on: Dictionary) -> Vector2:      # середина гуляющей толпы
	var sum := Vector2.ZERO
	for k in WALKERS:
		sum += on["men"][k]["pos"]
	return sum / WALKERS.size()


static func hid(on: Dictionary) -> bool:
	var p: Vector2 = on["men"]["hero"]["pos"]
	return p.distance_to(heart(on)) < NEAR * TS or p.distance_to(_at(STAND)) < NEAR * TS


static func _watch(m: Dictionary, k: String, dt: float) -> void:
	var w: Array = q["way"][k]
	if m["to"] != null:
		return
	if w[1] == WATCH[k][w[0]][2]:      # пришёл: повернулся и всматривается
		m["turn"] = WATCH[k][w[0]][1]
		m["anim"] = "spy"
		m["fps"] = 24.0 / w[1]
		m["once"] = true
		m["t"] = 0.0
	w[1] -= dt
	if w[1] <= 0.0:
		w[0] = (w[0] + 1) % WATCH[k].size()
		w[1] = WATCH[k][w[0]][2]
		m["once"] = false
		m["to"] = _at(WATCH[k][w[0]][0])
		m["speed"] = PACE[k]


static func _shift(g, m: Dictionary, dt: float) -> void:
	var s: Array = q["shift"]
	s[1] -= dt
	if s[1] > 0.0:
		return
	s[0] = (s[0] + 1) % 3
	s[1] = [5.2, 0.75, 1.9][s[0]]
	m["once"] = s[0] > 0
	m["t"] = 0.0
	match s[0]:
		0:
			m["turn"] = PI / 2
			m["anim"] = "weigh"
			m["fps"] = 11.0
			m["once"] = false
		1:
			m["anim"] = "breathe"
			m["fps"] = 5.0
			g._sfx("rustle", m["pos"], -6.0)
		2:
			m["turn"] = -0.12
			m["anim"] = "spy"
			m["fps"] = 12.6


# видит ли k вора: 0 нет, 1 в упор
static func sees(g, on: Dictionary, k: String) -> float:
	if hid(on) or k == "abdulla" and q["shift"][0] != 2:
		return 0.0
	var m: Dictionary = on["men"][k]
	return Kit.seen(g, m["pos"], m["face"], SEE[k], on["men"]["hero"]["pos"], WALLS, q["off"], k != "abdulla")


static func _look(g, on: Dictionary, dt: float) -> void:
	for k in SEE:
		var s := sees(g, on, k)
		var was: float = q["notice"][k]
		q["notice"][k] = clampf(was + (dt * s / 0.62 if s > 0.0 else -dt * 0.9), 0.0, 1.0)
		if was <= 0.0 and s > 0.0:
			g._sfx("rustle", on["men"][k]["pos"], -2.0)
		if q["notice"][k] >= 1.0:
			_caught(g, on, k)
			return


static func _caught(g, on: Dictionary, k: String) -> void:
	q["caught"] = 0.001
	q["who"] = k
	q["tries"] += 1
	var men: Dictionary = on["men"]
	for w in men:
		if men[w]["to"] != null:
			men[w]["to"] = null
			men[w]["anim"] = "breathe"
			men[w]["fps"] = 5.0
	var m: Dictionary = men[k]
	m.erase("turn")
	m["face"] = (men["hero"]["pos"] - m["pos"]).angle()
	m["anim"] = "gasp" if k == "abdulla" else "alert"
	m["fps"] = 12.0
	m["once"] = true
	m["t"] = 0.0
	men["hero"]["walk"] = false
	men["hero"]["anim"] = "alert"
	men["hero"]["once"] = true
	men["hero"]["t"] = 0.0
	men["hero"]["fps"] = 10.0
	g._sfx("block", null, -4.0)


static func _swap(g, m: Dictionary, dt: float) -> void:
	if q["swap"]:
		return
	if at_stool(m["pos"]) and (demo_hold or g.Opt.down("interact")):
		q["hold"] += dt
		m["face"] = rotate_toward(m["face"], (_at(STOOL) - m["pos"]).angle(), 12.0 * dt)
		if q["hold"] >= HOLD:
			q["hold"] = 0.0
			q["swap"] = true
			q["sly"] = 1.6
			g._sfx("coin", null, -2.0)
	else:
		q["hold"] = 0.0


static func at_stool(p: Vector2) -> bool:
	return p.distance_to(_at(STOOL)) < 58.0


# ---------- рисунок ----------

static func draw_low(g, on: Dictionary, c: CanvasItem) -> void:
	if q["done"] > 0.0:
		return
	Kit.ring(c, heart(on), NEAR * TS, q["t"])
	if q["swap"]:
		Kit.ring(c, _at(STAND), NEAR * TS, q["t"])
	for k in SEE:
		if k != "abdulla" or q["shift"][0] == 2:
			Kit.cone(g, c, on["men"][k]["pos"], on["men"][k]["face"], SEE[k], q["notice"][k], WALLS, q["off"])


static func draw_thing(g, k: String, p: Vector2) -> void:
	if k.begins_with("box"):
		g._draw_prop({"name": "crate", "pos": p, "cols": [], "kind": "deco", "taken": false, "t": 0.0})
		return
	if k == "sack":      # мешок Али остался у прилавка, когда тот прыгает от радости
		var on: Dictionary = g.Stage.on
		if on["v"].get("tip", 0.0) >= 1.0 and on["men"]["ali"]["anim"] != "unload":
			g._draw_prop({"name": "sack", "pos": p, "cols": [], "kind": "deco", "taken": false, "t": 0.0})
		return
	var c: CanvasItem = g.world
	var dot := func(x: float, y: float, w: float, h: float, col: String): c.draw_rect(Rect2((p + Vector2(x, y) * 1.5).snapped(Vector2(1.5, 1.5)), Vector2(w, h) * 1.5), Color(col))
	Pix.shadow(c, p + Vector2(0, -2), 17.0, 0.45)
	dot.call(-11, -11, 22, 5, "2a1420")      # скамеечка с подушкой
	dot.call(-10, -10, 20, 3, "a8683a")
	dot.call(-10, -10, 20, 1, "d99a58")
	for x in [-9, 6]:
		dot.call(x - 1, -7, 5, 7, "2a1420")
		dot.call(x, -7, 3, 6, "8a5230")
	dot.call(-8, -14, 16, 4, "2a1420")
	dot.call(-7, -14, 14, 3, "8f2436")
	dot.call(-7, -14, 14, 1, "b23a48")
	var fair: bool = q.get("swap", true)
	var iron := ["4a5266", "6a7488", "2e3444"] if fair else ["8a7a5e", "b8a67e", "5e5240"]      # фальшивая светлее: пустая жесть под краской
	dot.call(-5, -24, 10, 11, "2a1420")
	dot.call(-4, -23, 8, 9, iron[0])
	dot.call(-4, -23, 3, 9, iron[1])
	dot.call(2, -23, 2, 9, iron[2])
	dot.call(-4, -18, 8, 1, "f2c04c")
	dot.call(-2, -28, 4, 4, "2a1420")
	dot.call(-1, -27, 2, 1, "f2c04c")
	dot.call(-2, -26, 1, 2, "f2c04c")
	dot.call(1, -26, 1, 2, "f2c04c")
	if q.get("swap", true) or q.get("t", 0.0) <= 0.0:
		return
	Kit.arrow(c, p + Vector2(0, -52), q["t"])


static func draw_top(g, on: Dictionary, c: CanvasItem) -> void:
	if q["done"] > 0.0:
		return
	for k in SEE:
		var top: Vector2 = on["men"][k]["pos"] + Vector2(0, -88)
		if q["caught"] > 0.0 and q["who"] == k:
			Kit.say(g, c, top + Vector2(0, -4), "Эй! Отойди от прилавка!", "ffb09a")
		elif q["notice"][k] > 0.03:
			Kit.eye(g, c, top, q["notice"][k])
		elif k == "abdulla" and q["shift"][0] == 1:
			Kit.say(g, c, top, "Хм?", "ffd08a", 15)
	var h: Vector2 = on["men"]["hero"]["pos"]
	if q["hold"] > 0.0:
		Kit.bar(c, h + Vector2(0, -92), q["hold"] / HOLD)
	elif hid(on):
		Kit.say(g, c, h + Vector2(0, -82), "не видно", "a8f0e0", 12)


# цель вверху и подсказка с кнопкой внизу
static func draw_hud(g, on: Dictionary, c: CanvasItem) -> void:
	if q["done"] > 0.0:
		return
	Kit.goal(c, "Гиря подменена! Вернись в толпу" if q["swap"] else "Подмени гирю за спиной Абдулла-бая", q["t"])
	if q["caught"] <= 0.0:
		if at_stool(on["men"]["hero"]["pos"]) and not q["swap"]:
			Kit.tip(c, g.Opt.say("E  держи: подменить гирю"))
		elif q["moved"] < 0.7:
			Kit.tip(c, "Иди вместе с толпой: в круге тебя не видно")
		elif q["tries"] > 0 and not q["swap"]:
			Kit.tip(c, "Жёлтый свет: туда смотрят. Жди, пока отвернутся")
	Kit.dark(c, q["caught"])
