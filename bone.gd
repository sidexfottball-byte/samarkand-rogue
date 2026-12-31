extends RefCounted
# Трущобы, второе задание, двор: пройти в берлогу мимо пса и двух сторожей (сценка вокруг: stage.gd, "bone").
#   пёс на цепи чует чужого: E кидает ему кость туда, куда смотрит прицел. Грызёт кость — ничего больше не замечает
#   сторожа водят глазами: прячься за ящиками, но с раскрученной пращой видно и там. Праща как в игре: держи левую кнопку, раскрути, отпусти
#   камень в сторожа — упал, но второй идёт посмотреть, и его надо успеть свалить тоже
#   камень в кувшин над ним — облился и ушёл сушиться, второй только хохочет. Промах — оба глядят, где стукнуло
# Заметили или пёс залаял — сразу заново. Проверка: tools/bone_test.gd
const TS := 48.0
const Pix := preload("res://pix.gd")
const Kit := preload("res://quest_kit.gd")
const Pets := preload("res://pets.gd")
const AREA := [Rect2(27.3, 18.7, 11.5, 7.0)]
const DOOR := Vector2(30.8, 18.9)
const START := Vector2(37.4, 24.5)
const BOXES := [Vector2(36.6, 23.0), Vector2(37.45, 23.05), Vector2(33.4, 23.6), Vector2(34.25, 23.65), Vector2(29.2, 24.0), Vector2(30.05, 24.05)]
const WALLS := [Rect2(36.1, 22.2, 1.9, 0.9), Rect2(32.9, 22.8, 1.9, 0.9), Rect2(28.7, 23.2, 1.9, 0.9), Rect2(32.5, 19.7, 1.0, 0.6)]
const HARD := [[33.0, 20.1, 26.0], [36.6, 22.8, 20.0], [37.45, 22.85, 20.0], [33.4, 23.4, 20.0], [34.25, 23.45, 20.0], [29.2, 23.8, 20.0], [30.05, 23.85, 20.0]]
# сторож: где стоит, куда смотрит посередине, с какого края начинает
const MEN := {"b1": [Vector2(29.1, 19.3), 1.95, 1.0], "b2": [Vector2(32.1, 19.2), 1.15, -1.0]}
const SWEEP := 0.72
const SEE := [6.2, 0.34]
const JUGS := {"b1": Vector2(29.1, 18.5), "b2": Vector2(32.1, 18.5)}      # полка с кувшином на стене, прямо над головой
const HIGH := 78.0                                                       # на столько полка выше
const RING := Vector2(30.6, 19.0)      # кольцо в стене, к нему цепь
const CHAIN := 3.7                     # докуда пёс дотянется
const LAIR := Vector2(30.7, 20.6)      # где он лежит
const SMELL := 3.0
const FULL := 0.8                      # раскрутил полностью
const FAR := 10.0

static var q := {}
static var demo := {}      # для съёмки и проверки: {aim, fire, bone}


static func _at(v: Vector2) -> Vector2:
	return (v + q["off"]) * TS


static func begin(g, on: Dictionary) -> void:
	q = {"off": on["off"], "t": 0.0, "tries": 0, "moved": 0.0, "done": 0.0, "ready": false}
	_reset(g, on)


static func _reset(g, on: Dictionary) -> void:
	var men: Dictionary = on["men"]
	q["caught"] = 0.0
	q["cry"] = ""
	q["from"] = Vector2.ZERO
	q["notice"] = 0.0
	q["spin"] = 0.0
	q["cd"] = 0.0
	q["fly"] = {}          # летит: {k, a, b, t, len}
	q["say"] = {}          # что кричат: кто -> [слова, сколько ещё]
	q["clack"] = [Vector2.ZERO, 0.0]
	q["jug"] = {"b1": true, "b2": true}
	q["st"] = {"b1": ["look", 0.0], "b2": ["look", 0.0]}      # look, turn, laugh, down, wet, go, check
	q["dog"] = {"pos": _at(LAIR), "st": "sleep", "t": 0.0, "to": Vector2.INF, "left": true, "anger": 0.0}
	q["bone"] = Vector2.INF
	q["splash"] = []
	for k in MEN:
		Kit.put(men[k], _at(MEN[k][0]), MEN[k][1], "breathe", 5.0)
	Kit.put(men["hero"], _at(START), -PI / 2, "breathe", 5.0)
	_dog_prop(on)
	on["at"] = _eye(men["hero"]["pos"])
	on["zoom"] = 4.0 / 3.0
	on["cut"] = {}
	g.town.stream(g, 1.0)
	g.town.ready_now(g)


static func _dog_prop(on: Dictionary) -> void:
	on["props"]["dog"] = q["dog"]["pos"] / TS - q["off"]


static func _eye(_p: Vector2) -> Vector2:      # весь двор в кадре
	return _at(Vector2(33.0, 20.8))


# сколько плиток от a до b: круги лежат на земле
static func _far(a: Vector2, b: Vector2) -> float:
	var d := a - b
	return Vector2(d.x, d.y / 0.62).length() / TS


static func aim(g, h: Vector2) -> Vector2:
	var to: Vector2 = demo.get("aim", g.inp["aim"])
	return h + (to - h).limit_length(FAR * TS)


static func tick(g, on: Dictionary, dt: float) -> bool:
	q["t"] += dt
	var men: Dictionary = on["men"]
	g.town.stream(g, dt)
	if q["done"] > 0.0:
		q["done"] += dt
		return q["done"] > 0.5
	if q["caught"] > 0.0:
		q["caught"] += dt
		if q["caught"] > 1.7:
			_reset(g, on)
			on["dip"] = 0.5
		return false
	q["cd"] = maxf(0.0, q["cd"] - dt)
	q["clack"][1] = maxf(0.0, q["clack"][1] - dt)
	for k in q["say"].keys():
		q["say"][k][1] -= dt
		if q["say"][k][1] <= 0.0:
			q["say"].erase(k)
	for w in q["splash"]:
		w[1] += dt
	_hero(g, men, dt)
	_flight(g, men, dt)
	for k in MEN:
		_man(g, men, k, dt)
	_dog(g, on, dt)
	if q["caught"] > 0.0 or q["done"] > 0.0:
		return false
	var s := 0.0
	for k in MEN:
		s = maxf(s, sees(g, men, k))
	var was: float = q["notice"]
	q["notice"] = clampf(was + (dt * s / (0.34 if q["spin"] > 0.0 else 0.5) if s > 0.0 else -dt * 1.0), 0.0, 1.0)
	if was <= 0.0 and s > 0.0:
		g._sfx("rustle", men["hero"]["pos"], 0.0)
	if q["notice"] >= 1.0:
		_caught(g, men, "Кто там? Держи его!", _nearest(men))
	return false


static func _nearest(men: Dictionary) -> String:
	for k in MEN:
		if q["st"][k][0] in ["look", "turn", "check", "laugh"]:
			return k
	return "b1"


static func guards() -> int:      # сколько ещё сторожат
	return MEN.keys().filter(func(k): return not q["st"][k][0] in ["down", "wet", "go", "gone"]).size()


static func open() -> bool:
	return guards() == 0 and q["dog"]["st"] == "gnaw"


static func at_door(p: Vector2) -> bool:
	return p.distance_to(_at(DOOR)) < 52.0


static func _hero(g, men: Dictionary, dt: float) -> void:
	var m: Dictionary = men["hero"]
	var press: bool = demo.get("bone", false) or demo.is_empty() and g.Opt.down("interact")
	var fire: bool = demo.get("fire", false) or demo.is_empty() and bool(g.inp["attack"])
	if not q["ready"]:      # кнопка, которой листали разговор, не считается
		q["ready"] = not press and not fire
		press = false
		fire = false
	if press and q["cd"] <= 0.0 and q["fly"].is_empty():
		if open():
			if at_door(m["pos"]):
				q["done"] = 0.001
				m["walk"] = false
				Kit.act(m, "breathe", 5.0)
				return
		elif q["bone"] == Vector2.INF:
			_throw(g, m, "bone")
			return
	if q["cd"] > 0.15:      # ещё доводит руку
		m["walk"] = false
		return
	if fire and q["fly"].is_empty():
		if q["spin"] <= 0.0:
			Kit.act(m, "throw", 14.0, true)
			g._sfx("sw_light", null, -8.0)
		var turn := int(q["spin"] * 5.0)
		q["spin"] = q["spin"] + dt
		if int(q["spin"] * 5.0) != turn:
			g._sfx("sw_light", null, -12.0 + 6.0 * minf(1.0, q["spin"] / FULL), 0.1)
		m["walk"] = false
		m["face"] = rotate_toward(m["face"], (aim(g, m["pos"]) - m["pos"]).angle(), 12.0 * dt)
		return
	if q["spin"] > 0.0:
		if q["spin"] > 0.3:
			_throw(g, m, "stone")
			q["spin"] = 0.0
			return
		q["spin"] = 0.0
	if Kit.walk(g, m, g.inp["move"], g.inp["sneak"], dt, q["off"], AREA, HARD):
		q["moved"] += dt


static func _throw(g, m: Dictionary, what: String) -> void:
	var a: Vector2 = m["pos"] + Vector2(0, -46)
	var b := aim(g, m["pos"])
	if what == "stone":      # не докрутил — камень уходит вбок
		var slack := 1.0 - minf(1.0, q["spin"] / FULL)
		b += Vector2.from_angle(q["t"] * 9.7) * 58.0 * slack
	q["fly"] = {"k": what, "a": a, "b": b, "t": 0.0, "len": maxf(0.12, a.distance_to(b) / (760.0 if what == "stone" else 420.0))}
	q["cd"] = 0.45
	m["face"] = (b - m["pos"]).angle()
	Kit.act(m, "toss", 24.0, true)
	m["t"] = 5.0 / 24.0
	g._sfx("throw", m["pos"], -2.0)


static func _flight(g, men: Dictionary, dt: float) -> void:
	var f: Dictionary = q["fly"]
	if f.is_empty():
		return
	f["t"] += dt
	if f["t"] < f["len"]:
		return
	q["fly"] = {}
	var b: Vector2 = f["b"]
	if f["k"] == "bone":
		q["bone"] = b
		g._sfx("rustle", b, 2.0)
		if _far(b, _at(RING)) > CHAIN or not Kit.inside(AREA, b / TS - q["off"]):
			q["say"]["dog"] = ["Не достанет!", 1.4]
			q["bone"] = Vector2.INF
			return
		q["dog"]["st"] = "walk"
		q["dog"]["to"] = b
		q["dog"]["t"] = 0.0
		return
	for k in MEN:      # кувшин на полке
		if q["jug"][k] and b.distance_to(jug_at(k)) < 25.0:
			_smash(g, men, k)
			return
	for k in MEN:      # сам сторож
		var d: Vector2 = b - men[k]["pos"]
		if absf(d.x) < 24.0 and d.y < 6.0 and d.y > -92.0 and not q["st"][k][0] in ["down", "wet", "go", "gone"]:
			_fell(g, men, k)
			return
	_noise(g, men, b)


static func jug_at(k: String) -> Vector2:
	return _at(JUGS[k]) + Vector2(0, -HIGH - 9.0)


static func _other(k: String) -> String:
	return "b2" if k == "b1" else "b1"


static func _on_watch(k: String) -> bool:
	return q["st"][k][0] in ["look", "turn", "laugh", "check"]


static func _mood(k: String, what: String) -> void:
	q["st"][k] = [what, 0.0]


static func _noise(g, men: Dictionary, b: Vector2) -> void:
	q["clack"] = [b, 0.7]
	g._sfx("stone_hit", b, 0.0)
	for k in MEN:
		if q["st"][k][0] in ["look", "turn", "laugh"]:
			_mood(k, "turn")
			men[k]["turn"] = (b - men[k]["pos"]).angle()
			Kit.act(men[k], "alert", 9.0, true)
			q["say"][k] = ["Что это?", 1.2]


static func _smash(g, men: Dictionary, k: String) -> void:
	q["jug"][k] = false
	q["splash"].append([_at(JUGS[k]) + Vector2(0, 0), 0.0, k])
	g._sfx("smash", jug_at(k), 2.0)
	g._sfx("splash", men[k]["pos"], 4.0)
	if _on_watch(k):
		_mood(k, "wet")
		men[k]["to"] = null
		Kit.act(men[k], "hurt", 8.0, true)
		q["say"][k] = ["Тьфу! Весь мокрый!", 2.2]
	var o := _other(k)
	if q["st"][o][0] in ["look", "turn"]:
		_mood(o, "laugh")
		men[o]["turn"] = (men[k]["pos"] - men[o]["pos"]).angle()
		Kit.act(men[o], "laugh", 15.0)
		q["say"][o] = ["Ха-ха! Умылся!", 2.6]


static func _fell(g, men: Dictionary, k: String) -> void:
	_mood(k, "down")
	men[k]["to"] = null
	men[k].erase("turn")
	Kit.act(men[k], "die", 8.0, true)
	g._sfx("hit_blunt", men[k]["pos"], 0.0)
	q["say"].erase(k)
	var o := _other(k)
	if q["st"][o][0] in ["look", "turn", "laugh"]:      # идёт посмотреть, что с товарищем
		_mood(o, "check")
		men[o]["turn"] = (men[k]["pos"] - men[o]["pos"]).angle()
		Kit.act(men[o], "alert", 9.0, true)
		q["say"][o] = ["Эй, ты чего упал?", 2.0]


static func _man(g, men: Dictionary, k: String, dt: float) -> void:
	var m: Dictionary = men[k]
	var s: Array = q["st"][k]
	s[1] += dt
	match s[0]:
		"look":
			m["face"] = rotate_toward(m["face"], MEN[k][1] + SWEEP * sin(q["t"] * 1.15) * MEN[k][2], 1.9 * dt)
		"turn", "laugh":
			if s[1] > (2.3 if s[0] == "turn" else 2.8):
				_mood(k, "look")
				m.erase("turn")
				Kit.act(m, "breathe", 5.0)
		"wet":
			if s[1] > 1.3:
				_mood(k, "go")
				m["to"] = _at(Vector2(27.6, 21.0))
				m["speed"] = 92.0
				m["once"] = false
		"go":
			if m["to"] == null:
				_mood(k, "gone")
				m["gone"] = true
		"check":
			var o: Vector2 = men[_other(k)]["pos"]
			if s[1] > 0.9 and s[1] - dt <= 0.9:
				m["to"] = o + (m["pos"] - o).normalized() * 52.0
				m["speed"] = 70.0
				m["once"] = false
			elif s[1] > 0.95 and m["to"] == null and m["anim"] != "search":
				m["turn"] = (o - m["pos"]).angle()
				Kit.act(m, "search", 7.0)
			if s[1] > 5.4:
				_caught(g, men, "Его камнем! Тревога!", k)


static func _dog(g, on: Dictionary, dt: float) -> void:
	var d: Dictionary = q["dog"]
	var h: Vector2 = on["men"]["hero"]["pos"]
	d["t"] += dt
	match d["st"]:
		"sleep":
			var near := _far(h, d["pos"]) < SMELL
			var was: float = d["anger"]
			d["anger"] = clampf(was + (dt / 1.0 if near else -dt * 0.8), 0.0, 1.0)
			if near:
				d["left"] = h.x < d["pos"].x
			if was <= 0.0 and near:
				g._sfx("whine", d["pos"], 0.0)
			if d["anger"] >= 1.0:
				g._sfx("bark", d["pos"], 3.0)
				d["st"] = "bark"
				_caught(g, on["men"], "Гав! Гав!", "dog")
		"walk":
			var to: Vector2 = d["to"] - d["pos"]
			d["left"] = to.x < 0.0
			d["anger"] = 0.0
			if to.length() < 14.0:
				d["st"] = "gnaw"
				d["t"] = 0.0
			else:
				d["pos"] += to.limit_length(110.0 * dt)
	_dog_prop(on)


# пока крутит пращу, руку видно и над ящиками: бросать надо, когда отвернулись
static func _walls() -> Array:
	return WALLS if q["spin"] <= 0.0 else []


static func sees(g, men: Dictionary, k: String) -> float:
	if not q["st"][k][0] in ["look", "turn"]:
		return 0.0
	return Kit.seen(g, men[k]["pos"], men[k]["face"], SEE, men["hero"]["pos"], _walls(), q["off"], true)


static func _caught(g, men: Dictionary, cry: String, who: String) -> void:
	q["caught"] = 0.001
	q["cry"] = cry
	q["who"] = who
	q["tries"] += 1
	q["spin"] = 0.0
	for k in MEN:
		if _on_watch(k):
			men[k]["to"] = null
			men[k]["turn"] = (men["hero"]["pos"] - men[k]["pos"]).angle()
			Kit.act(men[k], "point", 11.0, true)
	men["hero"]["walk"] = false
	Kit.act(men["hero"], "alert", 10.0, true)
	g._sfx("block", null, -4.0)


# ---------- рисунок ----------

static func draw_low(g, on: Dictionary, c: CanvasItem) -> void:
	if q["done"] > 0.0:
		return
	var men: Dictionary = on["men"]
	var d: Dictionary = q["dog"]
	if d["st"] == "sleep" or d["st"] == "bark":      # докуда чует
		c.draw_set_transform(d["pos"] + Vector2(0, 2), 0.0, Vector2(1.0, 0.62))
		c.draw_circle(Vector2.ZERO, SMELL * TS, Color(0.95, 0.45, 0.15, 0.16 + 0.25 * d["anger"]))
		c.draw_arc(Vector2.ZERO, SMELL * TS, 0, TAU, 44, Color(1.0, 0.6, 0.3, 0.9), 3.0)
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if d["st"] == "sleep" and guards() == 0:      # докуда пускает цепь
		c.draw_set_transform(_at(RING), 0.0, Vector2(1.0, 0.62))
		for n in 26:
			c.draw_arc(Vector2.ZERO, CHAIN * TS, n * PI / 26.0, (n + 0.55) * PI / 26.0, 4, Color("fff3d8", 0.9), 3.0)
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for k in MEN:
		if q["st"][k][0] in ["look", "turn"]:
			Kit.cone(g, c, men[k]["pos"], men[k]["face"], SEE, q["notice"], _walls(), q["off"])
	for w in q["splash"]:      # лужа
		var u: float = smoothstep(0.25, 0.7, w[1])
		c.draw_set_transform(w[0] + Vector2(0, 38), 0.0, Vector2(1.0, 0.45))
		c.draw_circle(Vector2.ZERO, 40.0 * u, Color(0.35, 0.62, 0.78, 0.5))
		c.draw_circle(Vector2(-6, -4), 24.0 * u, Color(0.6, 0.85, 0.95, 0.35))
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# цепь
	var a := _at(RING) + Vector2(0, -8)
	var b: Vector2 = d["pos"] + Vector2(0, -14)
	for n in 15:
		var u := n / 14.0
		var p := a.lerp(b, u) + Vector2(0, 16.0 * sin(u * PI))
		c.draw_circle(p, 3.2, Color("20192c"))
		c.draw_circle(p, 1.8, Color("8a90a4"))


static func bone(c: CanvasItem, p: Vector2, turn := 0.0) -> void:
	c.draw_set_transform(p, turn, Vector2.ONE)
	for w in [[2.0, "2a1118"], [0.0, "f4ead0"]]:
		c.draw_line(Vector2(-7, 0), Vector2(7, 0), Color(w[1]), 5.0 + w[0] * 1.6)
		for v: Vector2 in [Vector2(-8, -3), Vector2(-8, 3), Vector2(8, -3), Vector2(8, 3)]:
			c.draw_circle(v, 3.4 + w[0], Color(w[1]))
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func draw_thing(g, k: String, p: Vector2) -> void:
	var c: CanvasItem = g.world
	if k.begins_with("box"):
		g._draw_prop({"name": "crate", "pos": p, "cols": [], "kind": "deco", "taken": false, "t": 0.0})
	elif k.begins_with("jug"):
		var id := "b" + k.right(1)
		var top := p + Vector2(0, -HIGH)
		for r in [[-26, 0, 52, 8, "2a1420"], [-24, 1.5, 48, 3, "b8804a"], [-24, 4.5, 48, 2, "7a4a2a"], [-20, 7, 4, 9, "2a1420"], [16, 7, 4, 9, "2a1420"]]:
			c.draw_rect(Rect2(top + Vector2(r[0], r[1]), Vector2(r[2], r[3])), Color(r[4]))
		if q.is_empty() or q["jug"][id]:
			c.draw_set_transform(top, 0.0, Vector2(1.5, 1.5))
			g.Stage._dots(c, Vector2(-6, -18), g.Stage.JUG)
			c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	elif k == "dog" and not q.is_empty():
		var d: Dictionary = q["dog"]
		var anim: String = {"sleep": "sit" if d["anger"] > 0.0 else "sleep", "bark": "bark", "walk": "walk", "gnaw": "bite"}[d["st"]]
		Pix.shadow(c, p + Vector2(0, -3), 21.0, 0.45)
		Pets.sprite(c, "dog", 2, anim, int(d["t"] * (11.0 if anim == "walk" else 2.2 if anim == "sleep" else 5.0)), p, 3, d["left"])
		if d["st"] == "gnaw":
			bone(c, p + Vector2(-24.0 if d["left"] else 24.0, -5), 0.2 * sin(d["t"] * 6.0))


static func draw_top(g, on: Dictionary, c: CanvasItem) -> void:
	if q["done"] > 0.0:
		return
	var men: Dictionary = on["men"]
	var h: Vector2 = men["hero"]["pos"]
	for w in q["splash"]:      # вода и черепки падают
		var t: float = w[1]
		if t < 0.6:
			for n in 16:
				var x := (n - 7.5) * 3.4 + 14.0 * t * (n - 7.5) / 7.5
				var y := -HIGH + 6.0 * (n % 3) + 330.0 * t * t * (0.8 + 0.05 * (n % 5))
				if y < 30.0:
					c.draw_rect(Rect2(w[0] + Vector2(x, y), Vector2(4, 9) if n % 4 else Vector2(8, 6)), Color("9adcf0") if n % 4 else Color("d07a44"))
	if q["clack"][1] > 0.0:
		var u: float = 1.0 - q["clack"][1] / 0.7
		c.draw_arc(q["clack"][0], 8.0 + 34.0 * u, 0, TAU, 24, Color(1, 0.95, 0.7, 1.0 - u), 3.0)
	var f: Dictionary = q["fly"]
	if not f.is_empty():
		var u: float = f["t"] / f["len"]
		var p: Vector2 = (f["a"] as Vector2).lerp(f["b"], u) - Vector2(0, (16.0 if f["k"] == "stone" else 60.0) * sin(u * PI))
		if f["k"] == "bone":
			bone(c, p, q["t"] * 16.0)
		else:
			c.draw_line(p, p - ((f["b"] - f["a"]) as Vector2).normalized() * 18.0, Color(1, 1, 1, 0.35), 3.0)
			c.draw_circle(p, 6.0, Color("20192c"))
			c.draw_circle(p, 4.0, Color("c8c2b4"))
	if q["spin"] > 0.0:      # праща свистит над головой
		var hand := h + Vector2(0, -84)
		var a: float = q["t"] * (14.0 + 14.0 * minf(1.0, q["spin"] / FULL))
		for n in 6:
			var v := Vector2(cos(a - n * 0.16) * 34.0, sin(a - n * 0.16) * 13.0)
			c.draw_line(hand + v * 0.2, hand + v, Color(0.93, 0.85, 0.65, 0.9 - n * 0.15), 2.5)
		var e := hand + Vector2(cos(a) * 34.0, sin(a) * 13.0)
		c.draw_circle(e, 5.5, Color("20192c"))
		c.draw_circle(e, 3.6, Color("c8c2b4"))
		Kit.bar(c, h + Vector2(0, 9), q["spin"] / FULL)
	if q["caught"] <= 0.0 and (q["spin"] > 0.0 or q["bone"] == Vector2.INF or guards() > 0):      # прицел
		var o := aim(g, h)
		var hot: bool = MEN.keys().any(func(k): return q["jug"][k] and o.distance_to(jug_at(k)) < 25.0)
		var r := 13.0 + 16.0 * (1.0 - minf(1.0, q["spin"] / FULL)) if q["spin"] > 0.0 else 13.0
		var col := Color("ffd45a") if hot else Color("fff3d8")
		for w in [[6.0, Color("2a1118")], [3.0, col]]:
			c.draw_arc(o, r, 0, TAU, 28, w[1], w[0])
			for v: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
				c.draw_line(o + v * (r - 5.0), o + v * (r + 6.0), w[1], w[0])
	for k in MEN:
		var top: Vector2 = men[k]["pos"] + Vector2(0, -98)
		if q["st"][k][0] == "down":      # звёздочки
			for n in 3:
				var a: float = q["t"] * 3.0 + n * TAU / 3.0
				c.draw_circle(men[k]["pos"] + Vector2(-30.0 + 16.0 * cos(a), -44.0 + 6.0 * sin(a)), 3.2, Color("ffd45a"))
		if q["caught"] > 0.0 and q["who"] == k:
			g.Stage.Water._bubble(g, c, top, q["cry"], "8f1f1f")
		elif q["say"].has(k):
			g.Stage.Water._bubble(g, c, top + Vector2(0, -30.0 if k == "b1" and q["say"].has("b2") else 0.0), q["say"][k][0])
	var dog: Vector2 = q["dog"]["pos"] + Vector2(0, -58)
	if q["caught"] > 0.0 and q["who"] == "dog":
		g.Stage.Water._bubble(g, c, dog, q["cry"], "8f1f1f")
	elif q["say"].has("dog"):
		g.Stage.Water._bubble(g, c, h + Vector2(0, -98), q["say"]["dog"][0])
	elif q["dog"]["anger"] > 0.0 and q["dog"]["st"] == "sleep":
		Kit.eye(g, c, dog, q["dog"]["anger"])
	elif q["dog"]["st"] == "sleep":
		g._ink(c, ThemeDB.fallback_font, dog + Vector2(8, 10.0 - 6.0 * fposmod(q["t"] * 0.6, 1.0)), "z", HORIZONTAL_ALIGNMENT_LEFT, 20.0, 15, Color("cfe0ff"))
	if q["notice"] > 0.02:
		Kit.eye(g, c, h + Vector2(0, -100), q["notice"])
	if open():
		Kit.arrow(c, _at(DOOR) + Vector2(0, -112), q["t"])


static func draw_hud(g, on: Dictionary, c: CanvasItem) -> void:
	if q["done"] > 0.0:
		return
	Kit.goal(c, "Путь свободен: заходи за ковёр" if open() else "Убери сторожей и отвлеки пса", q["t"])
	var f := ThemeDB.fallback_font
	var rows := [["Пёс грызёт кость" if q["dog"]["st"] == "gnaw" else "Пёс", q["dog"]["st"] == "gnaw"], ["Сторожа: %d из 2" % (2 - guards()), guards() == 0]]
	for n in rows.size():
		var r := Rect2(20, 130 + n * 36, 204, 30)
		c.draw_rect(r.grow(2), Color("2a1118"))
		c.draw_rect(r, Color("1f7672") if rows[n][1] else Color(0.12, 0.08, 0.1, 0.85))
		c.draw_string(f, r.position + Vector2(12, 21), rows[n][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("fdf4d8"))
	if q["caught"] <= 0.0:
		var h: Vector2 = on["men"]["hero"]["pos"]
		if open():
			Kit.tip(c, g.Opt.say("E  сказать слово и войти") if at_door(h) else "")
		elif MEN.keys().any(func(k): return q["st"][k][0] == "check"):
			Kit.tip(c, "Он сейчас поднимет тревогу! Свали и его")
		elif q["spin"] > 0.0:
			Kit.tip(c, "Отпусти: полетит!" if q["spin"] >= FULL else "Раскручивай…")
		elif q["dog"]["anger"] > 0.0:
			Kit.tip(c, "Пёс тебя чует! Отойди")
		elif guards() > 0:
			Kit.tip(c, "С пращой тебя видно и над ящиком. Бросай, когда отвернутся" if q["tries"] > 0 and int(q["t"] / 4.0) % 2 == 0 else "ЛКМ  держи и отпусти: праща. Бей в сторожа или в кувшин над ним")
		else:
			Kit.tip(c, g.Opt.say("E  кинуть псу кость. Дальше пунктира цепь не пустит"))
	Kit.dark(c, q["caught"] - 0.2)
