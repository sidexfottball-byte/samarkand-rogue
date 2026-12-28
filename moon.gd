extends RefCounted
# Обсерватория, второе задание: тёмный зал, лунный луч и зеркала (сценка вокруг: stage.gd, "moon"; зал: bosses.gd).
#   луч падает из окна. Держишь E у зеркала и крутишь влево-вправо: луч отскакивает туда, куда смотрит зеркало
#   довёл до скрижали и подержал — она открылась. На столбе спит сова: посветил ей в глаза — проснулась, дальние зеркала сбились
# Проверка: tools/moon_test.gd
const TS := 48.0
const D := 1.5
const Pix := preload("res://pix.gd")
const Mob := preload("res://mob3d.gd")
const Kit := preload("res://quest_kit.gd")
const AREA := [Rect2(0.8, 1.4, 20.5, 9.5)]
const START := Vector2(12.6, 10.6)
const EYE := Vector2(11.0, 5.2)
const FAR := 1.2
const WINDOW := Vector2(2.9, 0.5)
const GOAL := Vector2(11.0, 2.0)         # скрижаль на подставке
const OWL := Vector2(15.2, 4.66)         # столб, где спит сова
const MIRRORS := [Vector2(2.9, 9.8), Vector2(11.0, 9.4), Vector2(19.2, 7.2), Vector2(19.6, 1.9)]
const FROM := [0.35, 2.3, 0.9, 1.5]      # куда повёрнуты вначале, от 0 до PI
const GLOBE := Vector2(6.95, 6.0)
const SCOPE := Vector2(11.0, 5.7)
const CHEST := Vector2(14.2, 7.85)
const STOP := [[4.6, 4.1, 21.0], [4.6, 8.9, 21.0], [17.4, 4.1, 21.0], [17.4, 8.9, 21.0], [6.95, 6.0, 34.0], [11.0, 5.7, 30.0], [14.2, 7.85, 19.0]]      # что загораживает луч: место, радиус в точках
const EASY := 26.0                       # луч сам липнет к середине зеркала
const HOLD := 1.1
const SPIN := 0.5
const WAKE := 0.9

static var q := {}
static var demo := {}                    # для съёмки и проверки: {hold, turn}


static func _at(v: Vector2) -> Vector2:
	return (v + q["off"]) * TS


static func ready(on: Dictionary) -> void:      # луч виден с самого начала сценки
	q = {"off": on["off"], "t": 0.0, "ang": FROM.duplicate(), "held": -1, "path": [], "end": "", "used": [], "glow": 0.0, "wake": 0.0, "woke": 0.0, "tries": 0, "moved": 0.0, "done": 0.0, "creak": 0.0, "had": 0}
	trace()


static func begin(_g, on: Dictionary) -> void:
	ready(on)
	Kit.put(on["men"]["hero"], _at(START), -PI / 2, "breathe", 5.0)
	on["at"] = _at(EYE)
	on["zoom"] = FAR
	on["cut"] = {}
	on["free"] = true


static func hard() -> Array:
	var out: Array = STOP.duplicate()
	out.append([OWL.x, OWL.y, 20.0])
	out.append([GOAL.x, GOAL.y, 24.0])
	for m in MIRRORS:
		out.append([m.x, m.y, 14.0])
	return out


static func near(p: Vector2) -> int:
	var best := -1
	var far := 72.0
	for n in MIRRORS.size():
		var d := p.distance_to(_at(MIRRORS[n]))
		if d < far:
			far = d
			best = n
	return best


# каким должно стоять зеркало n, чтобы луч из a ушёл в b
static func want(a: Vector2, n: int, b: Vector2) -> float:
	return fposmod(((MIRRORS[n] - a).angle() + (b - MIRRORS[n]).angle()) / 2.0, PI)


# весь путь луча в точках; end: goal, owl, stop
static func trace() -> void:
	var p: Vector2 = _at(WINDOW)
	var dir := Vector2.DOWN
	var path := [p]
	var used := []
	var end := "stop"
	var last := -1
	for bounce in 9:
		var hit := ""
		var who := -1
		var o := p
		for k in range(3, 260):
			o = p + dir * k * 5.0
			if not Rect2(0.3, 0.2, 21.4, 11.4).has_point(o / TS - q["off"]):
				hit = "stop"
			for s in STOP:
				if o.distance_to(_at(Vector2(s[0], s[1]))) < s[2]:
					hit = "stop"
			if o.distance_to(_at(OWL)) < 27.0:
				hit = "owl"
				o = _at(OWL)
			if o.distance_to(_at(GOAL)) < EASY:
				hit = "goal"
				o = _at(GOAL)
			for n in MIRRORS.size():
				if n != last and o.distance_to(_at(MIRRORS[n])) < EASY - 6.0:
					hit = "mirror"
					who = n
			if hit != "":
				break
		if hit == "mirror":
			o = _at(MIRRORS[who])
			var into := (o - p).normalized()
			path.append(o)
			used.append(who)
			p = o
			last = who
			dir = Vector2.from_angle(2.0 * q["ang"][who] - into.angle())
			continue
		path.append(o)
		end = hit
		break
	q["path"] = path
	q["used"] = used
	q["end"] = end


static func tick(g, on: Dictionary, dt: float) -> bool:
	q["t"] += dt
	var h: Dictionary = on["men"]["hero"]
	if q["done"] > 0.0:
		q["done"] += dt
		return q["done"] > 1.0
	if q["woke"] > 0.0:      # сова проснулась: миг темноты, дальние зеркала сбиты
		q["woke"] += dt
		if q["woke"] > 1.7:
			q["woke"] = 0.0
			q["wake"] = 0.0
			q["held"] = -1
			q["ang"][2] = FROM[2]
			q["ang"][3] = FROM[3]
			Kit.act(h, "breathe", 5.0)
			on["dip"] = 0.5
			trace()
		return false
	var hold: bool = demo.get("hold", false) or demo.is_empty() and g.Opt.down("interact")
	if not hold:
		q["held"] = -1
	elif q["held"] < 0 and q["t"] > 0.4:
		q["held"] = near(h["pos"])
	if q["held"] >= 0:
		_spin(g, h, dt)
	elif Kit.walk(g, h, g.inp["move"], g.inp["sneak"], dt, q["off"], AREA, hard()):
		q["moved"] += dt
	trace()
	if q["used"].size() > q["had"]:
		g._sfx("rune", null, -6.0)
	q["had"] = q["used"].size()
	if q["end"] == "goal":
		if q["glow"] <= 0.0:
			g._sfx("rune", null, 0.0)
		q["glow"] += dt / HOLD
		if q["glow"] >= 1.0:
			q["done"] = 0.001
			h["walk"] = false
			Kit.act(h, "breathe", 5.0)
			g._sfx("good", null, 0.0)
	else:
		q["glow"] = maxf(0.0, q["glow"] - dt * 2.0)
	if q["end"] == "owl":
		q["wake"] += dt / WAKE
		if q["wake"] >= 1.0:
			q["woke"] = 0.001
			q["tries"] += 1
			h["walk"] = false
			Kit.act(h, "alert", 10.0, true)
			on["jolt"] = 0.35
			g._sfx("flap", null, 2.0)
	else:
		q["wake"] = maxf(0.0, q["wake"] - dt * 0.8)
	return false


static func _spin(g, h: Dictionary, dt: float) -> void:
	var n: int = q["held"]
	var mv: Vector2 = g.inp["move"]
	var w: float = demo["turn"] if demo.has("turn") else (mv.x if absf(mv.x) >= absf(mv.y) else mv.y)
	w = clampf(w, -1.0, 1.0) if absf(w) > 0.2 else 0.0
	if w != 0.0:
		q["ang"][n] = fposmod(q["ang"][n] + w * SPIN * (0.35 if g.inp["sneak"] else 1.0) * dt, PI)
		q["creak"] -= dt
		if q["creak"] <= 0.0:
			q["creak"] = 0.7
			g._sfx("creak", h["pos"], -10.0)
	h["walk"] = false
	h["anim"] = "steal"
	h["fps"] = 7.0 if w != 0.0 else 0.0
	h["face"] = rotate_toward(h["face"], (_at(MIRRORS[n]) - h["pos"]).angle(), 12.0 * dt)
	g.hero.pos = h["pos"]


# ---------- рисунок ----------

static func _dot(c: CanvasItem, p: Vector2, x: float, y: float, w: float, h: float, col: Color) -> void:
	c.draw_rect(Rect2((p + Vector2(x, y) * D).snapped(Vector2(D, D)), Vector2(w, h) * D), col)


static func draw_floor(on: Dictionary, c: CanvasItem) -> void:      # лунное пятно под окном и круги под зеркалами
	var off: Vector2 = on["off"]
	for k in 3:
		c.draw_set_transform((MIRRORS[0] + off) * TS, 0.0, Vector2(1.0, 0.6))
		c.draw_circle(Vector2.ZERO, 58.0 - k * 14.0, Color(0.7, 0.88, 1.0, 0.07))
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for m in MIRRORS:
		var p: Vector2 = (m + off) * TS
		c.draw_set_transform(p, 0.0, Vector2(1.0, 0.7))
		c.draw_arc(Vector2.ZERO, 34.0, 0, TAU, 40, Color("0e0c22"), 7.0)
		c.draw_arc(Vector2.ZERO, 34.0, 0, TAU, 40, Color("c89a40"), 3.0)
		for k in 12:
			var v := Vector2.from_angle(k * TAU / 12.0)
			c.draw_line(v * 26.0, v * 31.0, Color("c89a40", 0.8), 3.0)
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func draw_low(_g, _on: Dictionary, _c: CanvasItem) -> void:
	pass


static func _mirror(c: CanvasItem, p: Vector2, a: float, lit: bool, t: float) -> void:      # бронзовый круг на вертлюге, виден сверху и чуть спереди
	Pix.shadow(c, p + Vector2(0, -1), 17.0, 0.5)
	_dot(c, p, -6, -5, 12, 6, Color("0e0c22"))
	_dot(c, p, -5, -4, 10, 4, Color("8a5a2c"))
	_dot(c, p, -2, -16, 4, 13, Color("0e0c22"))
	_dot(c, p, -1, -16, 2, 13, Color("d8a84a"))
	var o := p + Vector2(0, -31)
	var v := Vector2.from_angle(a)
	var tall := 15.0
	var wide := v * 24.0
	wide.y *= 0.7
	if absf(wide.x) < 7.0:      # почти ребром к нам, но стекло всё равно видно
		wide.x = 7.0 if wide.x >= 0.0 else -7.0
	var ring := PackedVector2Array()
	var glass := PackedVector2Array()
	for k in 20:
		var w := Vector2.from_angle(k * TAU / 20.0)
		ring.append(o + wide * w.x * 1.12 + Vector2(0, w.y * (tall + 3.0)) + Vector2(0, w.x * 0.01))
		glass.append(o + wide * w.x * 0.86 + Vector2(0, w.y * (tall - 1.5)))
	c.draw_colored_polygon(ring, Color("e0b050"))
	ring.append(ring[0])
	c.draw_polyline(ring, Color("0e0c22"), 3.0)
	c.draw_colored_polygon(glass, Color("e8f8ff") if lit else Color("7f9fbc"))
	c.draw_line(o - wide * 0.4 + Vector2(0, 5), o - wide * 0.05 + Vector2(0, -7), Color(1, 1, 1, 0.9 if lit else 0.5 + 0.2 * sin(t * 2.0)), 3.0)


static func draw_thing(g, k: String, p: Vector2) -> void:
	var c: CanvasItem = g.world
	var on: Dictionary = g.Stage.on
	var v: Dictionary = on["v"]
	var t: float = on["t"]
	if k.begins_with("mirror"):
		var n := int(k.substr(6))
		_mirror(c, p, q["ang"][n] if not q.is_empty() else FROM[n], not q.is_empty() and n in q["used"], t)
		if not q.is_empty() and q["held"] == n:
			c.draw_arc(p, 38.0, 0, TAU, 30, Color(0.6, 1.0, 1.0, 0.8), 3.0)
		return
	match k:
		"window":      # стрельчатое окно под потолком, в нём луна
			var o := p + Vector2(0, -40)
			for y in 34:
				var a: float = g.Stage.Art.arch(y, 15, 13)
				_dot(c, o, -a - 1, y - 17, a * 2 + 2, 1, Color("0e0c22"))
				if y > 1: _dot(c, o, -a + 1, y - 17, a * 2 - 2, 1, Color("2c4a8a").lerp(Color("5f86c8"), y / 34.0))
			c.draw_circle(o + Vector2(2, -2), 13.0, Color("f4fbff"))
			c.draw_circle(o + Vector2(6, -5), 3.0, Color("cfe0f0"))
			_dot(c, o, -1, -15, 1, 32, Color("0e0c22"))
		"globe":      # небесный глобус в бронзовом кольце
			Pix.shadow(c, p + Vector2(0, 8), 36.0, 0.5)
			_dot(c, p, -14, 2, 28, 8, Color("0e0c22"))
			_dot(c, p, -13, 3, 26, 5, Color("7a4a2a"))
			c.draw_circle(p + Vector2(0, -22), 34.0, Color("0e0c22"))
			c.draw_circle(p + Vector2(0, -22), 31.0, Color("24408a"))
			c.draw_circle(p + Vector2(-7, -30), 18.0, Color("3a62b4"))
			for n in 9:
				var s := p + Vector2(0, -22) + Vector2.from_angle(n * 2.4 + t * 0.1) * (6.0 + n * 2.6)
				c.draw_rect(Rect2(s.snapped(Vector2(D, D)), Vector2(3, 3)), Color("ffe9a8"))
			c.draw_set_transform(p + Vector2(0, -22), -0.35, Vector2(1.0, 0.32))
			c.draw_arc(Vector2.ZERO, 40.0, 0, TAU, 40, Color("0e0c22"), 9.0)
			c.draw_arc(Vector2.ZERO, 40.0, 0, TAU, 40, Color("e0b050"), 5.0)
			c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"scope":      # каменный стол с астролябией
			Pix.shadow(c, p + Vector2(0, 8), 34.0, 0.5)
			_dot(c, p, -22, -18, 44, 26, Color("0e0c22"))
			_dot(c, p, -21, -17, 42, 10, Color("a89cc0"))
			_dot(c, p, -21, -7, 42, 14, Color("6a5e8a"))
			for n in 5: _dot(c, p, -18 + n * 8, -4, 4, 8, Color("3a6a9a"))
			c.draw_circle(p + Vector2(0, -34), 17.0, Color("0e0c22"))
			c.draw_circle(p + Vector2(0, -34), 14.0, Color("e0b050"))
			c.draw_circle(p + Vector2(0, -34), 9.0, Color("8a5a2c"))
			c.draw_line(p + Vector2(0, -34) - Vector2.from_angle(t * 0.3) * 12.0, p + Vector2(0, -34) + Vector2.from_angle(t * 0.3) * 12.0, Color("fff0b0"), 3.0)
		"trunk":      # сундук со свитками
			Pix.shadow(c, p + Vector2(0, 4), 22.0, 0.5)
			_dot(c, p, -14, -16, 28, 20, Color("0e0c22"))
			_dot(c, p, -13, -15, 26, 7, Color("a8683a"))
			_dot(c, p, -13, -7, 26, 10, Color("7a4428"))
			for x in [-11, -1, 9]: _dot(c, p, x, -15, 2, 18, Color("e0b050"))
			_dot(c, p, -8, -21, 12, 5, Color("0e0c22"))
			_dot(c, p, -7, -20, 10, 3, Color("f2e4c4"))
		"perch":
			_perch(g, c, p, v, t)
		"slab4":
			_slab(g, c, p, v, t)
		"piece4":
			var up: float = v.get("up", 0.0)
			if up > 0.0:
				var o: Vector2 = on["men"]["hero"]["pos"] + Vector2(0, -40.0 - 66.0 * up)
				for r in 4:
					c.draw_circle(o, 46.0 - r * 10.0, Color(0.4, 1.0, 0.92, 0.08 * up))
				tile(g, c, o)


static func _perch(g, c: CanvasItem, p: Vector2, v: Dictionary, t: float) -> void:
	Pix.shadow(c, p + Vector2(0, 0), 22.0, 0.5)
	_dot(c, p, -13, -7, 26, 9, Color("0e0c22"))
	_dot(c, p, -12, -6, 24, 7, Color("7a6ca0"))
	_dot(c, p, -8, -30, 16, 25, Color("0e0c22"))
	_dot(c, p, -7, -30, 14, 24, Color("9488b8"))
	_dot(c, p, -7, -30, 4, 24, Color("b8aed4"))
	_dot(c, p, -14, -36, 28, 7, Color("0e0c22"))
	_dot(c, p, -13, -35, 26, 5, Color("e0b050"))
	var away: float = v.get("fly", 0.0)      # 0 сидит, 1 слетела на пол
	var wake: float = 1.0 if v.get("owl", 0.0) > 0.0 else 0.0 if q.is_empty() else clampf(q["wake"], 0.0, 1.0)
	var land: Vector2 = (Vector2(11.0, 8.4) + g.Stage.on["off"]) * TS
	var at := (p + Vector2(0, -50)).lerp(land, smoothstep(0.0, 1.0, away)) - Vector2(0, 90.0 * sin(away * PI))
	var big := lerpf(2.0 / 3.0, 1.0, away)
	if away > 0.0:
		Pix.shadow(c, (p as Vector2).lerp(land, away), 60.0 * big, 0.4)
	var how := "fly" if away > 0.0 and away < 1.0 else "glare" if v.get("owl", 0.0) > 0.0 or not q.is_empty() and q["woke"] > 0.0 else "idle"
	var look := Vector2.DOWN
	var shiver := 1.5 * sin(t * 40.0) * wake if away <= 0.0 else 0.0
	Mob.draw(c, "owl", how, int(t * (11.0 if how == "fly" else 8.0)) if how != "idle" else 0, at + Vector2(shiver, 0), look, Color(1, 1, 1) if how != "idle" else Color(0.62, 0.66, 0.9).lerp(Color.WHITE, wake), true, big)
	if how == "idle" and wake < 0.55:      # спит: веки опущены
		for x in [-11.0, 3.5]:
			c.draw_rect(Rect2((at + Vector2(x + shiver, -66)).snapped(Vector2(1, 1)), Vector2(11, 12)), Color("34356e").lerp(Color("5a5ca8"), wake))
			c.draw_rect(Rect2((at + Vector2(x + shiver, -56)).snapped(Vector2(1, 1)), Vector2(11, 2)), Color("0e0c22"))


static func _slab(g, c: CanvasItem, p: Vector2, v: Dictionary, t: float) -> void:      # подставка, над ней кусок в каменном бутоне
	var glow: float = 1.0 if v.get("bloom", 0.0) > 0.0 else 0.0 if q.is_empty() else clampf(q["glow"], 0.0, 1.0)
	var open: float = v.get("bloom", 0.0)
	Pix.shadow(c, p + Vector2(0, 2), 28.0, 0.5)
	_dot(c, p, -15, -14, 30, 17, Color("0e0c22"))
	_dot(c, p, -14, -13, 28, 4, Color("b8aed4"))
	_dot(c, p, -14, -9, 28, 11, Color("7a6ca0"))
	for x in range(-12, 13, 4): _dot(c, p, x, -5, 2, 2, Color("6ff0e0") if glow > 0.05 else Color("3a5a8a"))
	var o := p + Vector2(0, -44)
	if glow > 0.0:
		for r in 4:
			c.draw_circle(o, 48.0 - r * 10.0, Color(0.6, 0.95, 1.0, 0.09 * glow))
	if v.get("got", 0.0) <= 0.0:
		tile(g, c, o)
	for s in [-1.0, 1.0]:      # каменные лепестки закрывают кусок, от луча раскрываются
		for k in 2:
			var a: float = s * (0.12 + k * 0.5) + s * open * (0.9 - k * 0.25)
			var tip := o + Vector2(0, 20) + Vector2(sin(a), -cos(a)) * 48.0
			var base := o + Vector2(s * (3.0 + k * 8.0), 21.0)
			var side := Vector2(cos(a), sin(a)) * 13.0
			var mid := base.lerp(tip, 0.45)
			var leaf := PackedVector2Array([base, mid - side, tip, mid + side])
			c.draw_colored_polygon(leaf, Color("8c80b0").lerp(Color("c8f0ff"), glow * 0.6) if k == 0 else Color("6f6498").lerp(Color("9ad8f0"), glow * 0.6))
			leaf.append(base)
			c.draw_polyline(leaf, Color("0e0c22"), 3.0)
	if g.Stage.on["play"] != null and q["done"] <= 0.0:
		Kit.arrow(c, p + Vector2(0, -112), t)


static func tile(g, c: CanvasItem, at: Vector2) -> void:      # четвёртый кусок: правый нижний
	c.draw_texture_rect_region(g.Stage.Art._tablets()[3], Rect2((at - Vector2(12, 12)).snapped(Vector2(D, D)), Vector2(24, 27)), Rect2(10, 14, 16, 18))


static func draw_top(g, on: Dictionary, c: CanvasItem) -> void:
	if q["done"] > 0.0:
		return
	var top: Vector2 = _at(OWL) + Vector2(0, -150)
	if q["woke"] > 0.0:
		Kit.say(g, c, top, "Угу-у! Кто светит?!", "ffb09a", 17)
	elif q["wake"] > 0.03:
		Kit.eye(g, c, top, q["wake"])
	else:
		var u := fposmod(q["t"] * 0.4, 1.0)
		g._ink(c, ThemeDB.fallback_font, top + Vector2(24 + u * 12.0, 26 - u * 22.0), "z", HORIZONTAL_ALIGNMENT_LEFT, -1, 15 + int(u * 8.0), Color(0.8, 0.95, 1.0, 1.0 - u))
	if q["held"] < 0:      # следующее зеркало: то, куда луч уже дошёл последним
		var n: int = q["used"][-1] if not q["used"].is_empty() else 0
		Kit.arrow(c, _at(MIRRORS[n]) + Vector2(0, -66), q["t"])
	if q["glow"] > 0.0:
		Kit.bar(c, _at(GOAL) + Vector2(0, -84), q["glow"])


static func beam(on: Dictionary, c: CanvasItem) -> void:
	if q.is_empty():
		return
	var up := Vector2(0, -31)      # луч идёт на высоте зеркал
	var fade := 1.0 - smoothstep(0.4, 1.0, q["done"]) if q["done"] > 0.0 else 1.0
	var pts: Array = q["path"]
	var t: float = on["t"]
	for k in pts.size() - 1:
		var a: Vector2 = pts[k] + (up if k > 0 else Vector2(0, -34))
		var b: Vector2 = pts[k + 1] + up
		if k == pts.size() - 2 and q["end"] == "goal":
			b = pts[k + 1] + Vector2(0, -44)
		if k == pts.size() - 2 and q["end"] == "owl":
			b = pts[k + 1] + Vector2(0, -92)
		for w in [[26.0, 0.10], [15.0, 0.16], [7.0, 0.5], [3.0, 0.95]]:
			c.draw_line(a, b, Color(0.72, 0.92, 1.0, w[1] * fade), w[0])
		for n in 5:      # пылинки в луче
			var u := fposmod(t * 0.11 + n * 0.2 + k * 0.07, 1.0)
			var p := a.lerp(b, u) + (b - a).normalized().orthogonal() * 9.0 * sin(t * 1.3 + n * 2.0)
			c.draw_rect(Rect2(p.snapped(Vector2(D, D)), Vector2(3, 3)), Color(1, 1, 1, 0.7 * fade))
		if k == pts.size() - 2:
			c.draw_circle(b, 10.0 + 2.0 * sin(t * 6.0), Color(0.8, 0.96, 1.0, 0.4 * fade))


static func draw_hud(g, on: Dictionary, c: CanvasItem) -> void:
	if q["done"] > 0.0:
		return
	Kit.goal(c, "Доведи лунный луч до скрижали", q["t"], 640.0)
	if q["woke"] > 0.0:
		return
	if q["held"] >= 0:
		Kit.tip(c, "%s %s  повернуть зеркало" % [g.Opt.key_name(g.Opt.code("left")), g.Opt.key_name(g.Opt.code("right"))])
	elif near(on["men"]["hero"]["pos"]) >= 0:
		Kit.tip(c, g.Opt.say("E  держи: взяться за зеркало"))
	elif q["t"] > 1.0:
		Kit.tip(c, "Не свети сове в глаза: проснётся")
