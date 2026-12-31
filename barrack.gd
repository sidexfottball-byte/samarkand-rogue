extends RefCounted
# Регистан, второе задание: караульня, полная спящей стражи (сценка вокруг: stage.gd, "barrack"; зал: bosses.gd).
#   главный храпит на всю комнату: пока храпит, шагов не слышно, затих — замри. Кто-то ещё и ворочается поперёк прохода
#   ключ висит на стене, им открывается решётка, за решёткой кусок скрижали
#   нашумел — четверо просыпаются, драка: левая кнопка бьёт, пробел уворот. Побил — дальше иди спокойно. Побили — заново
# Проверка: tools/barrack_test.gd
const TS := 48.0
const Pix := preload("res://pix.gd")
const Kit := preload("res://quest_kit.gd")
const Shard := preload("res://shard.gd")
const AREA := [Rect2(0.8, 0.8, 20.5, 10.5)]
const START := Vector2(2.4, 10.4)
const KEY := Vector2(20.9, 0.3)
const CAGE := Vector2(11.0, 0.0)
const BIG := "s5"                      # тот, кто храпит
# кто где спит: место, головой вправо или влево, перекатывается ли на бок поперёк прохода
const BEDS := {"s1": [Vector2(6.9, 9.7), 0.0, 0.0], "s2": [Vector2(10.4, 9.9), PI, 0.0], "s3": [Vector2(14.0, 9.6), 0.0, 1.5], "s4": [Vector2(2.9, 6.4), 0.0, -1.4], "s5": [Vector2(10.2, 6.6), 0.0, 0.0],
	"s6": [Vector2(14.4, 6.2), PI, 0.0], "s7": [Vector2(19.0, 6.4), 0.0, 1.0], "s8": [Vector2(7.6, 3.4), PI, 0.0], "s9": [Vector2(14.8, 2.9), 0.0, 1.5]}
const PILLARS := [[4.6, 4.0, 24.0], [4.6, 8.8, 24.0], [17.4, 4.0, 24.0], [17.4, 8.8, 24.0]]
const LOUD := 2.9
const FADE := 0.55
const HUSH := 1.7
const HOLD := 1.1
const WAKERS := 4
const HEARTS := 4

static var q := {}
static var demo := {}      # для съёмки и проверки: {hold, hit, roll}


static func _at(v: Vector2) -> Vector2:
	return (v + q["off"]) * TS


static func begin(g, on: Dictionary) -> void:
	q = {"off": on["off"], "t": 0.0, "tries": 0, "moved": 0.0, "done": 0.0, "ready": false}
	_reset(g, on)


static func _reset(_g, on: Dictionary) -> void:
	var men: Dictionary = on["men"]
	q["snore"] = 0.0
	q["round"] = 0
	q["noise"] = 0.0
	q["key"] = false
	q["hold"] = 0.0
	q["mode"] = "hush"      # hush — тихо, brawl — драка, calm — побил, wake — просыпаются
	q["mt"] = 0.0
	q["hp"] = HEARTS
	q["foes"] = {}
	q["lost"] = 0.0
	q["hit"] = 0.0
	q["roll"] = 0.0
	q["way"] = Vector2.RIGHT
	q["safe"] = 0.0
	q["turn"] = {}          # насколько перекатился: 0..1
	q["pow"] = []
	for k in BEDS:
		Kit.put(men[k], _at(BEDS[k][0]), BEDS[k][1], "die", 60.0)
		men[k]["once"] = true
		men[k]["t"] = 1.0
		q["turn"][k] = 0.0
	Kit.put(men["hero"], _at(START), 0.0, "breathe", 5.0)
	on["at"] = _eye(men["hero"]["pos"])
	on["zoom"] = 1.2
	on["cut"] = {}


static func _eye(p: Vector2) -> Vector2:
	return Vector2(lerpf(_at(Vector2(11.0, 0)).x, p.x, 0.3), _at(Vector2(0, 4.85)).y)


# 1 храпит вовсю, 0 тишина, между ними затихает
static func roar() -> float:
	if q["snore"] < LOUD:
		return 1.0
	return clampf(1.0 - (q["snore"] - LOUD) / FADE, 0.0, 1.0)


static func bed(k: String) -> Vector2:
	return _at(BEDS[k][0] + Vector2(0.95 * signf(BEDS[k][2]) * q["turn"].get(k, 0.0), 0.0)) if BEDS[k][2] != 0.0 else _at(BEDS[k][0])


static func hard() -> Array:
	var out: Array = PILLARS.duplicate()
	for k in BEDS:
		if q["foes"].has(k):
			continue
		var v: Vector2 = bed(k) / TS - q["off"]
		out.append([v.x - 0.42, v.y - 0.25, 15.0])
		out.append([v.x + 0.42, v.y - 0.25, 15.0])
	return out


static func tick(g, on: Dictionary, dt: float) -> bool:
	q["t"] += dt
	q["mt"] += dt
	var men: Dictionary = on["men"]
	var h: Dictionary = men["hero"]
	for p in q["pow"]:
		p[1] += dt
	q["pow"] = q["pow"].filter(func(p): return p[1] < 0.35)
	if q["done"] > 0.0:
		q["done"] += dt
		return q["done"] > 0.4
	if q["lost"] > 0.0:
		q["lost"] += dt
		if q["lost"] > 2.0:
			q["tries"] += 1
			_reset(g, on)
			on["dip"] = 0.5
		return false
	on["at"] = (on["at"] as Vector2).lerp(_eye(h["pos"]), 1.0 - exp(-dt * 3.0))
	match q["mode"]:
		"hush":
			_snore(men, dt)
			_hero(g, h, dt)
			if q["mode"] == "hush":
				_listen(g, men, dt)
		"wake":
			if q["mt"] > 1.3:
				_mode("brawl")
		"brawl":
			_brawl(g, on, dt)
		"calm":
			_hero(g, h, dt)
	return false


static func _mode(what: String) -> void:
	q["mode"] = what
	q["mt"] = 0.0


static func _snore(men: Dictionary, dt: float) -> void:
	q["snore"] += dt
	if q["snore"] > LOUD + FADE + HUSH:
		q["snore"] = 0.0
		q["round"] += 1
	for k in BEDS:      # ворочаются в тишине, каждый через раз
		if BEDS[k][2] == 0.0:
			continue
		var over: bool = (q["round"] + int(absf(BEDS[k][2]) * 10.0)) % 2 == 0
		var to: float = 1.0 if over and q["snore"] > LOUD + FADE or over and q["snore"] < 0.1 else 0.0
		if q["snore"] > LOUD + FADE or q["snore"] < 1.0:
			q["turn"][k] = move_toward(q["turn"][k], to, dt * 1.8)
		men[k]["pos"] = bed(k)


static func _listen(g, men: Dictionary, dt: float) -> void:
	var h: Dictionary = men["hero"]
	var still: bool = not h["walk"]
	var add := 0.0
	if not still and roar() < 0.35:
		add = 0.45 if g.inp["sneak"] else 1.5
	for k in BEDS:      # задел спящего
		var d: Vector2 = h["pos"] - bed(k)
		if not still and absf(d.x) < 48.0 and absf(d.y + 12.0) < 29.0:
			add = maxf(add, 1.1)
	var was: float = q["noise"]
	q["noise"] = clampf(was + (add if add > 0.0 else -0.35) * dt, 0.0, 1.0)
	if was < 0.02 and add > 0.0:
		g._sfx("rustle", h["pos"], 0.0)
	if q["noise"] >= 1.0:
		_wake(g, men)


static func _wake(g, men: Dictionary) -> void:
	_mode("wake")
	var h: Dictionary = men["hero"]
	h["walk"] = false
	Kit.act(h, "alert", 10.0, true)
	var near := BEDS.keys().filter(func(k): return k != BIG)
	near.sort_custom(func(a, b): return bed(a).distance_to(h["pos"]) < bed(b).distance_to(h["pos"]))
	for n in WAKERS:
		var k: String = near[n]
		q["foes"][k] = {"hp": 3, "st": "come", "t": -0.2 * n, "kb": Vector2.ZERO}
		men[k]["pos"] = bed(k)
		men[k]["turn"] = (h["pos"] - men[k]["pos"]).angle()
		Kit.act(men[k], "alert", 7.0, true)
	g._sfx("shout", null, 0.0)


static func _hero(g, h: Dictionary, dt: float) -> void:
	var press: bool = demo.get("hold", false) or demo.is_empty() and g.Opt.down("interact")
	if not q["ready"]:
		q["ready"] = not press
		press = false
	var what := near_what(h["pos"])
	if press and what != "":
		q["hold"] += dt
		h["walk"] = false
		h["anim"] = "steal"
		h["fps"] = 5.0
		h["face"] = rotate_toward(h["face"], -PI / 2, 12.0 * dt)
		if q["hold"] >= HOLD:
			q["hold"] = 0.0
			q["ready"] = false
			Kit.act(h, "breathe", 5.0)
			if what == "key":
				q["key"] = true
				g._sfx("coin", null, 0.0)
			else:
				q["done"] = 0.001
				g._sfx("unlock", null, 0.0)
		return
	q["hold"] = 0.0
	if Kit.walk(g, h, g.inp["move"], g.inp["sneak"], dt, q["off"], AREA, hard()):
		q["moved"] += dt


static func near_what(p: Vector2) -> String:
	if not q["key"]:
		return "key" if p.distance_to(_at(KEY)) < 62.0 else ""
	return "cage" if p.distance_to(_at(CAGE)) < 70.0 else ""


# ---------- драка ----------

static func _brawl(g, on: Dictionary, dt: float) -> void:
	var men: Dictionary = on["men"]
	var h: Dictionary = men["hero"]
	var hit: bool = demo.get("hit", false) or demo.is_empty() and bool(g.inp["attack"])
	var roll: bool = demo.get("roll", false) or demo.is_empty() and bool(g.inp["roll"])
	var mv: Vector2 = g.inp["move"]
	q["safe"] = maxf(0.0, q["safe"] - dt)
	if mv.length() > 0.1:
		q["way"] = mv.normalized()
	if q["roll"] > 0.0:      # кувырок: насквозь и без урона
		q["roll"] -= dt
		h["pos"] = Kit.step(g, h["pos"], q["way"] * 460.0 * dt, q["off"], AREA, hard())
	elif q["hit"] > 0.0:
		q["hit"] -= dt
	elif roll and q["safe"] <= 0.0:
		q["roll"] = 0.3
		q["safe"] = 0.75
		h["walk"] = false
		h["face"] = q["way"].angle()
		Kit.act(h, "tumble", 50.0, true)
		g._sfx("roll", h["pos"], 0.0)
	elif hit:
		_punch(g, men)
	else:
		Kit.walk(g, h, mv, false, dt, q["off"], AREA, hard())
	var alive := 0
	for k in q["foes"]:
		if q["foes"][k]["st"] != "down":
			alive += 1
			_foe(g, on, k, dt)
		else:
			men[k]["pos"] = Kit.step(g, men[k]["pos"], q["foes"][k]["kb"] * dt, q["off"], AREA, [])
			q["foes"][k]["kb"] *= exp(-dt * 6.0)
	if alive == 0 and q["lost"] <= 0.0:
		_mode("calm")
		q["ready"] = false
		g._sfx("good", null, 0.0)


static func _punch(g, men: Dictionary) -> void:
	var h: Dictionary = men["hero"]
	var best := ""
	var far := 96.0
	for k in q["foes"]:      # бьёт того, кто ближе
		var d: float = men[k]["pos"].distance_to(h["pos"])
		if q["foes"][k]["st"] != "down" and d < far:
			far = d
			best = k
	if best != "":
		q["way"] = (men[best]["pos"] - h["pos"]).normalized()
	h["face"] = q["way"].angle()
	h["walk"] = false
	q["hit"] = 0.36
	Kit.act(h, "kick", 20.0, true)
	g._sfx("sw_kick", h["pos"], 0.0)
	for k in q["foes"]:
		var f: Dictionary = q["foes"][k]
		var to: Vector2 = men[k]["pos"] - h["pos"]
		if f["st"] == "down" or to.length() > 74.0 or absf(angle_difference(to.angle(), h["face"])) > 1.1:
			continue
		f["hp"] -= 1
		f["kb"] = to.normalized() * 270.0
		q["pow"].append([men[k]["pos"] + Vector2(0, -44), 0.0])
		g._sfx("hit_blunt", men[k]["pos"], 0.0)
		if f["hp"] <= 0:
			_do(f, "down")
			Kit.act(men[k], "die", 9.0, true)
			men[k]["walk"] = false
		else:
			_do(f, "hurt")
			Kit.act(men[k], "hurt", 9.0, true)
			men[k]["walk"] = false


static func _do(f: Dictionary, what: String) -> void:
	f["st"] = what
	f["t"] = 0.0


static func _foe(g, on: Dictionary, k: String, dt: float) -> void:
	var men: Dictionary = on["men"]
	var m: Dictionary = men[k]
	var h: Dictionary = men["hero"]
	var f: Dictionary = q["foes"][k]
	f["t"] += dt
	var to: Vector2 = h["pos"] - m["pos"]
	if f["kb"].length() > 5.0:
		m["pos"] = Kit.step(g, m["pos"], f["kb"] * dt, q["off"], AREA, PILLARS)
		f["kb"] *= exp(-dt * 7.0)
	match f["st"]:
		"come":
			if f["t"] < 0.0:
				return
			var mv := to.normalized()
			for o in q["foes"]:      # не лезут друг на друга
				var d: Vector2 = m["pos"] - men[o]["pos"]
				if o != k and q["foes"][o]["st"] != "down" and d.length() < 58.0:
					mv += d.normalized() * 0.9
			var busy: bool = q["foes"].values().any(func(x): return x["st"] == "wind")
			if to.length() < 58.0:
				m["walk"] = false
				Kit.act(m, "breathe", 5.0)
				m["face"] = to.angle()
				if not busy and f["t"] > 0.35:
					_do(f, "wind")
					Kit.act(m, "alert", 9.0, true)
				return
			if busy and to.length() < 100.0:      # ждут очереди
				mv = to.orthogonal().normalized() * (1.0 if hash(k) % 2 else -1.0) * 0.5
			m.erase("turn")
			Kit.walk(g, m, mv.limit_length(), false, dt, q["off"], AREA, PILLARS, 92.0)
			g.hero.pos = h["pos"]
		"wind":
			if f["t"] > 0.62:
				_do(f, "blow")
				f["dir"] = to.angle()
				m["face"] = f["dir"]
				Kit.act(m, "slash", 15.0, true)
				g._sfx("sw_heavy", m["pos"], -2.0)
				if to.length() < 76.0 and q["roll"] <= 0.0 and q["safe"] < 0.45 and q["lost"] <= 0.0:
					q["hp"] -= 1
					q["safe"] = 0.9
					on["jolt"] = 0.25
					g._sfx("hurt", h["pos"], 0.0)
					Kit.act(h, "hurt", 9.0, true)
					h["walk"] = false
					q["hit"] = 0.25
					if q["hp"] <= 0:
						q["lost"] = 0.001
						Kit.act(h, "die", 9.0, true)
		"blow":
			if f["t"] > 0.8:
				_do(f, "come")
		"hurt":
			if f["t"] > 0.55:
				_do(f, "come")


# ---------- рисунок ----------

static func draw_low(_g, _on: Dictionary, c: CanvasItem) -> void:
	if q["done"] > 0.0:
		return
	if q["mode"] == "hush":      # волны храпа по полу
		var o := bed(BIG) + Vector2(0, -10)
		var r := roar()
		for n in 4:
			var u := fposmod(q["t"] * 0.55 + n / 4.0, 1.0)
			c.draw_set_transform(o, 0.0, Vector2(1.0, 0.62))
			c.draw_arc(Vector2.ZERO, 40.0 + 560.0 * u, 0, TAU, 60, Color(0.45, 1.0, 0.85, 0.42 * r * (1.0 - u)), 5.0)
			c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for k in q["foes"]:
		if q["foes"][k]["st"] == "wind":
			var u: float = clampf(q["foes"][k]["t"] / 0.62, 0.0, 1.0)
			var p: Vector2 = _g.Stage.on["men"][k]["pos"]
			c.draw_circle(p, 70.0, Color(1.0, 0.25, 0.2, 0.16))
			c.draw_circle(p, 70.0 * u, Color(1.0, 0.25, 0.2, 0.26))
			c.draw_arc(p, 70.0, 0, TAU, 36, Color(1.0, 0.45, 0.35, 0.9), 2.5)


static func draw_floor(on: Dictionary, c: CanvasItem) -> void:
	if on["v"].get("beds", 0.0) > 0.0:
		return
	for k in BEDS:      # курпача под каждым: красная, синяя, зелёная
		var p: Vector2 = (BEDS[k][0] + on["off"]) * TS + Vector2(0, -12)
		var tone := Color(["8f2f38", "2f5f8a", "3a7a5a"][hash(k) % 3])
		c.draw_rect(Rect2(p + Vector2(-54, -20), Vector2(108, 42)), Color("20131a"))
		c.draw_rect(Rect2(p + Vector2(-51, -17), Vector2(102, 36)), tone.darkened(0.25))
		c.draw_rect(Rect2(p + Vector2(-51, -17), Vector2(102, 31)), tone)
		for n in 6:
			c.draw_rect(Rect2(p + Vector2(-46 + n * 17, -17), Vector2(6, 31)), Color(tone.lightened(0.22), 0.8))
		var side := -1.0 if BEDS[k][1] == 0.0 else 1.0
		c.draw_rect(Rect2(p + Vector2(side * 38.0 - 14, -15), Vector2(28, 27)), Color("20131a"))
		c.draw_rect(Rect2(p + Vector2(side * 38.0 - 12, -13), Vector2(24, 22)), Color("e8dcc0"))


static func _iron(c: CanvasItem, p: Vector2, big := 1.0) -> void:      # ключ на гвозде
	var dot := func(x: float, y: float, w: float, h: float, col: String): c.draw_rect(Rect2((p + Vector2(x, y) * 1.5 * big).snapped(Vector2(1.5, 1.5)), Vector2(w, h) * 1.5 * big), Color(col))
	for r in [[-5, -2, 10, 21, "2a1118"], [-4, -1, 8, 8, "ffd45a"], [-2, 1, 4, 4, "2a1118"], [-1, 7, 3, 11, "ffd45a"], [2, 12, 3, 2, "ffd45a"], [2, 16, 3, 2, "ffd45a"], [-4, -1, 2, 7, "fff3c0"]]:
		dot.call(r[0], r[1], r[2], r[3], r[4])


static func draw_thing(g, k: String, p: Vector2) -> void:
	var c: CanvasItem = g.world
	var v: Dictionary = g.Stage.on["v"]
	if k == "key":
		var o := p + Vector2(0, -78)
		c.draw_rect(Rect2(o + Vector2(-24, -14), Vector2(48, 60)), Color("20131a"))
		c.draw_rect(Rect2(o + Vector2(-21, -11), Vector2(42, 54)), Color("6e4428"))
		c.draw_rect(Rect2(o + Vector2(-21, -11), Vector2(42, 4)), Color("a8683a"))
		if not q.get("key", false):
			_iron(c, o + Vector2(0, 2 + 0.0 * sin(g.Stage.on["t"])))
			if g.Stage.on["play"] != null:
				Kit.arrow(c, o + Vector2(0, -26), g.Stage.on["t"])
	elif k == "cage":      # ниша в стене с решёткой
		var o := p + Vector2(0, -34)
		c.draw_rect(Rect2(o + Vector2(-42, -50), Vector2(84, 86)), Color("20131a"))
		c.draw_rect(Rect2(o + Vector2(-38, -46), Vector2(76, 78)), Color("8a94a8"))
		c.draw_rect(Rect2(o + Vector2(-32, -40), Vector2(64, 68)), Color("20131a"))
		c.draw_rect(Rect2(o + Vector2(-32, 20), Vector2(64, 8)), Color("7a2a3a"))
		if v.get("got", 0.0) <= 0.0:
			var t: float = g.Stage.on["t"]
			c.draw_circle(o + Vector2(0, -4), 24.0 + 3.0 * sin(t * 2.6), Color(0.4, 1.0, 0.92, 0.22))
			tile(g, c, o + Vector2(0, -4))
		var open: float = v.get("cage", 0.0)
		for n in 6:      # прутья уходят вбок
			var x := lerpf(-30.0 + n * 12.0, -32.0 + n * 2.0, open)
			c.draw_rect(Rect2(o + Vector2(x - 1, -40), Vector2(5, 68)), Color("20131a"))
			c.draw_rect(Rect2(o + Vector2(x, -40), Vector2(3, 68)), Color("a8b4c8"))
		if open < 0.05:
			c.draw_rect(Rect2(o + Vector2(-9, -8), Vector2(20, 20)), Color("20131a"))
			c.draw_rect(Rect2(o + Vector2(-7, -6), Vector2(16, 16)), Color("d8a040"))
			c.draw_rect(Rect2(o + Vector2(-1, -1), Vector2(4, 7)), Color("20131a"))
			if q.get("key", false) and g.Stage.on["play"] != null:
				Kit.arrow(c, o + Vector2(0, -62), g.Stage.on["t"])
	elif k == "piece3" and v.get("up", 0.0) > 0.0:
		var up: float = v["up"]
		var o: Vector2 = g.Stage.on["men"]["hero"]["pos"] + Vector2(0, -40.0 - 66.0 * up)
		for r in 4:
			c.draw_circle(o, 46.0 - r * 10.0, Color(0.4, 1.0, 0.92, 0.08 * up))
		tile(g, c, o)
	elif k == "eyes" and v.get("eyes", 0.0) > 0.0:      # из темноты у двери смотрит зверь
		var e: float = v["eyes"]
		var t: float = g.Stage.on["t"]
		for r in 5:
			c.draw_circle(p + Vector2(0, -50), 92.0 - r * 12.0, Color(0.02, 0.01, 0.03, 0.36 * e))
		var blink := 0.12 if fposmod(t, 2.3) < 0.12 else 1.0
		for s in [-1.0, 1.0]:
			var o := p + Vector2(s * 19.0, -62)
			c.draw_circle(o, 17.0, Color(1.0, 0.45, 0.15, 0.20 * e))
			c.draw_colored_polygon(PackedVector2Array([o + Vector2(-11 * s, -7 * blink), o + Vector2(10 * s, -1), o + Vector2(-2 * s, 6 * blink)]), Color(1.0, 0.72, 0.2, e))
			c.draw_circle(o + Vector2(-2 * s, -1), 2.4 * blink, Color(0.1, 0.02, 0.02, e))
		for n in 6:
			c.draw_colored_polygon(PackedVector2Array([p + Vector2(-22 + n * 8, -36), p + Vector2(-16 + n * 8, -36), p + Vector2(-19 + n * 8, -26)]), Color(0.95, 0.93, 0.85, 0.9 * e))


static func tile(g, c: CanvasItem, at: Vector2) -> void:      # третий кусок: левый нижний
	c.draw_texture_rect_region(g.Stage.Art._tablets()[2], Rect2((at - Vector2(12, 12)).snapped(Vector2(1.5, 1.5)), Vector2(24, 27)), Rect2(0, 16, 16, 18))


static func draw_top(g, on: Dictionary, c: CanvasItem) -> void:
	var men: Dictionary = on["men"]
	var h: Vector2 = men["hero"]["pos"]
	for p in q["pow"]:
		var u: float = p[1] / 0.35
		for n in 8:
			var w := Vector2.from_angle(n * TAU / 8.0)
			c.draw_line(p[0] + w * (8.0 + 16.0 * u), p[0] + w * (16.0 + 22.0 * u), Color(1, 0.9, 0.5, 1.0 - u), 4.0)
	if q["done"] > 0.0:
		return
	for k in BEDS:
		if q["foes"].has(k):
			if q["mode"] == "wake":
				Kit.eye(g, c, men[k]["pos"] + Vector2(0, -92), 1.0)
			continue
		var o := bed(k) + Vector2(-34 if BEDS[k][1] == 0.0 else 34, -48)
		if k == BIG and q["mode"] == "hush":
			var r := roar()
			if r > 0.05:
				g._ink(c, ThemeDB.fallback_font, o + Vector2(-60 + 2.0 * sin(q["t"] * 30.0), -6), "ХР-Р-Р!", HORIZONTAL_ALIGNMENT_CENTER, 120.0, 14 + int(12.0 * r), Color(0.6, 1.0, 0.88, r))
			else:
				g._ink(c, ThemeDB.fallback_font, o + Vector2(-60, -6), "тс-с…", HORIZONTAL_ALIGNMENT_CENTER, 120.0, 17, Color("ffd08a"))
		else:
			var u := fposmod(q["t"] * 0.5 + (hash(k) % 10) * 0.1, 1.0)
			g._ink(c, ThemeDB.fallback_font, o + Vector2(u * 12.0, 4 - u * 20.0), "z", HORIZONTAL_ALIGNMENT_LEFT, -1, 13 + int(u * 7.0), Color(0.8, 0.95, 1.0, 1.0 - u))
	if q["key"]:      # ключ при воре
		_iron(c, h + Vector2(22, -40), 0.7)
	if q["hold"] > 0.0:
		Kit.bar(c, h + Vector2(0, -96), q["hold"] / HOLD)
	elif q["noise"] > 0.02 and q["mode"] == "hush":
		Kit.eye(g, c, h + Vector2(0, -98), q["noise"])


static func draw_hud(g, on: Dictionary, c: CanvasItem) -> void:
	if q["done"] > 0.0:
		return
	var brawl: bool = q["mode"] in ["brawl", "wake"]
	Kit.goal(c, "Стража проснулась! Отбивайся" if brawl else "Открой решётку и забери кусок" if q["key"] else "Возьми ключ на стене", q["t"], 860.0 if brawl else 330.0)
	if q["mode"] == "hush":      # храп: зелёное — иди, жёлтое — замри
		var u: float = q["snore"] / (LOUD + FADE + HUSH)
		var r := Rect2(752, 20, 300, 40)
		c.draw_rect(r.grow(2), Color("2a1118"))
		c.draw_rect(r, Color(0.12, 0.08, 0.1, 0.88))
		var wide := 284.0
		var a := LOUD / (LOUD + FADE + HUSH)
		var b := (LOUD + FADE) / (LOUD + FADE + HUSH)
		c.draw_rect(Rect2(760, 28, wide * a, 24), Color("2f8a70"))
		c.draw_rect(Rect2(760 + wide * a, 28, wide * (b - a), 24), Color("d8a040"))
		c.draw_rect(Rect2(760 + wide * b, 28, wide * (1.0 - b), 24), Color("b03a2e"))
		var f := ThemeDB.fallback_font
		c.draw_string(f, Vector2(760, 46), "ИДИ", HORIZONTAL_ALIGNMENT_CENTER, wide * a, 17, Color("fdf4d8"))
		c.draw_string(f, Vector2(760 + wide * b, 46), "ЗАМРИ", HORIZONTAL_ALIGNMENT_CENTER, wide * (1.0 - b), 17, Color("fdf4d8"))
		c.draw_rect(Rect2(758 + wide * u, 22, 5, 36), Color("2a1118"))
		c.draw_rect(Rect2(759 + wide * u, 23, 3, 34), Color("fff3d8"))
	elif brawl:
		for n in HEARTS:
			var o := Vector2(877 - HEARTS * 17 + n * 34, 88)
			for w in [[1.0, "2a1118"], [0.72, "e0434a" if n < q["hp"] else "4a3a40"]]:
				var s: float = w[0]
				c.draw_circle(o + Vector2(-6, -4) * s, 8.0 * s, Color(w[1]))
				c.draw_circle(o + Vector2(6, -4) * s, 8.0 * s, Color(w[1]))
				c.draw_colored_polygon(PackedVector2Array([o + Vector2(-13.5, -1) * s, o + Vector2(13.5, -1) * s, o + Vector2(0, 14) * s]), Color(w[1]))
	if q["lost"] <= 0.0:
		var h: Vector2 = on["men"]["hero"]["pos"]
		var what := near_what(h)
		if q["mode"] == "brawl":
			Kit.tip(c, "ЛКМ  бей.   Пробел  кувырок из красного круга")
		elif brawl:
			Kit.tip(c, "Разбудил!")
		elif what != "":
			Kit.tip(c, g.Opt.say("E  держи: снять ключ" if what == "key" else "E  держи: открыть решётку"))
		elif q["mode"] == "calm":
			Kit.tip(c, "Остальные спят как ни в чём не бывало. Иди спокойно")
		elif roar() < 0.35:
			Kit.tip(c, "Затих. Не шевелись!")
		elif q["moved"] < 2.5:
			Kit.tip(c, "Иди, пока он храпит. Спящих не задевай")
	Kit.dark(c, q["lost"] - 0.5)
