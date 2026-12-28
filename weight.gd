extends RefCounted
# Базар, первое задание: подменить фальшивую гирю Абдулла-бая (сценка вокруг: stage.gd, "weight").
#   толпа гуляет по площади: рядом с ней вора не видно; приказчики ходят дозором, Абдулла-бай то торгуется, то оглядывается
#   у скамеечки за прилавком E держать — гиря подменена, потом назад в толпу. Заметили — сразу заново, с последнего шага
# Проверка: tools/weight_test.gd. Посмотреть: --district=city:bazaar --day --demo=stage:weight
const TS := 48.0
const Pix := preload("res://pix.gd")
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
		_put(men[k], WATCH[k][0][0], WATCH[k][0][1], "breathe", 5.0)
	for k in WALKERS:
		_put(men[k], STROLL[0][0] + WALKERS[k], -0.4, "breathe", 5.0)
	_put(men["hero"], AGAIN if q["swap"] else START, -0.5, "breathe", 5.0)
	_put(men["abdulla"], Vector2(35.45, 27.95), PI / 2, "weigh", 11.0)
	if not q["swap"]:
		on["at"] = _eye(men["hero"]["pos"])
	on["zoom"] = 4.0 / 3.0
	on["cut"] = {}


static func _put(m: Dictionary, v: Vector2, face: float, anim: String, fps: float) -> void:
	m["pos"] = _at(v)
	m["face"] = face
	m["to"] = null
	m["anim"] = anim
	m["fps"] = fps
	m["once"] = false
	m["walk"] = false
	m.erase("turn")
	m.erase("gone")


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
	var mv: Vector2 = g.inp["move"]
	var low: bool = g.inp["sneak"]
	var walk: bool = mv.length() > 0.1 and q["hold"] <= 0.0
	if walk:
		var d := mv.limit_length() * (104.0 if low else 178.0) * dt
		var was: Vector2 = m["pos"]
		m["pos"] = _step(g, was, d)
		m["face"] = rotate_toward(m["face"], mv.angle(), 12.0 * dt)
		m["gait"] = fposmod(m["gait"] + maxf((m["pos"] as Vector2).distance_to(was), d.length() * 0.35) / 5.0, 12.0)
		q["moved"] += dt
	m["walk"] = walk
	m["fps"] = 5.0
	if q["hold"] > 0.0:
		m["anim"] = "steal"
		m["fps"] = 6.0
	else:
		m["anim"] = ("prowl" if low else "stride") if walk else ("crouch" if low else "breathe")
	g.hero.pos = m["pos"]


static func _step(g, p: Vector2, d: Vector2) -> Vector2:
	for part: Vector2 in [Vector2(d.x, 0), Vector2(0, d.y)]:
		var to: Vector2 = g._slide(p, part, 12.0)
		var lo := _at(AREA.position)
		var hi := _at(AREA.end)
		to = Vector2(clampf(to.x, lo.x, hi.x), clampf(to.y, lo.y, hi.y))
		if _press(to) <= _press(p) + 0.001:
			p = to
		elif part != Vector2.ZERO:      # скользит вдоль круглого бока
			for c in HARD:
				var o := _at(Vector2(c[0], c[1]))
				var r: float = c[2] + 12.0
				if to.distance_to(o) < r:
					var out := o + (to - o).normalized() * r
					if _press(out) <= 0.001 and not g._blocked(out, 12.0) and out.distance_to(p) < 9.0:
						p = out
						break
	return p


static func _press(p: Vector2) -> float:
	var worst := 0.0
	for c in HARD:
		worst = maxf(worst, float(c[2]) + 12.0 - p.distance_to(_at(Vector2(c[0], c[1]))))
	return worst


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
static func sees(on: Dictionary, k: String) -> float:
	if hid(on) or k == "abdulla" and q["shift"][0] != 2:
		return 0.0
	var m: Dictionary = on["men"][k]
	var p: Vector2 = on["men"]["hero"]["pos"]
	var to: Vector2 = p - m["pos"]
	var d := to.length()
	var reach: float = SEE[k][0] * TS
	if d < 40.0 and k != "abdulla":
		return 1.0
	if d > reach or absf(angle_difference(m["face"], to.angle())) > SEE[k][1] or not clear(m["pos"], p):
		return 0.0
	return clampf(1.2 - d / reach * 0.75, 0.4, 1.0)


static func clear(a: Vector2, b: Vector2) -> bool:
	var n := int(a.distance_to(b) / 10.0)
	for k in range(1, n):
		var v := a.lerp(b, float(k) / n) / TS - (q["off"] as Vector2)
		for r: Rect2 in WALLS:
			if r.has_point(v):
				return false
	return true


static func _look(g, on: Dictionary, dt: float) -> void:
	for k in SEE:
		var s := sees(on, k)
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
	for o: Vector2 in [heart(on), _at(STAND)]:      # круг на мостовой: здесь тебя не видно
		if o == heart(on) or q["swap"]:
			var u := 0.5 + 0.5 * sin(q["t"] * 2.4)
			c.draw_set_transform(o + Vector2(0, 2), 0.0, Vector2(1.0, 0.62))
			c.draw_circle(Vector2.ZERO, NEAR * TS, Color(0.25, 0.85, 0.75, 0.20 + 0.06 * u))
			for k in 20:
				c.draw_arc(Vector2.ZERO, NEAR * TS, k * TAU / 20.0 + q["t"] * 0.12, (k + 0.55) * TAU / 20.0 + q["t"] * 0.12, 4, Color(0.5, 1.0, 0.9, 0.9), 3.0)
			c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for k in SEE:
		if k == "abdulla" and q["shift"][0] != 2:
			continue
		var m: Dictionary = on["men"][k]
		var reach: float = SEE[k][0] * TS
		var pts := PackedVector2Array([m["pos"]])
		for n in 15:
			var v := Vector2.from_angle(m["face"] + lerpf(-SEE[k][1], SEE[k][1], n / 14.0))
			var r := 14.0
			while r < reach and clear(m["pos"], m["pos"] + v * (r + 10.0)):
				r += 10.0
			pts.append(m["pos"] + v * minf(r, reach))
		var tone := Color("ffd45a").lerp(Color("ff4a3a"), clampf(q["notice"][k] * 1.3, 0.0, 1.0))
		c.draw_colored_polygon(pts, Color(tone, 0.34 + 0.16 * q["notice"][k]))
		pts.append(m["pos"])
		c.draw_polyline(pts, Color(tone, 0.85), 2.5)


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
	var y: float = -52.0 - 5.0 * absf(sin(q["t"] * 3.2))      # стрелка: сюда
	for w in [[9.0, "2a1118"], [6.0, "ffd45a"]]:
		c.draw_colored_polygon(PackedVector2Array([p + Vector2(-w[0], y - w[0] * 0.8), p + Vector2(w[0], y - w[0] * 0.8), p + Vector2(0, y + w[0])]), Color(w[1]))


static func draw_top(g, on: Dictionary, c: CanvasItem) -> void:
	if q["done"] > 0.0:
		return
	var f := ThemeDB.fallback_font
	for k in SEE:
		var m: Dictionary = on["men"][k]
		var top: Vector2 = m["pos"] + Vector2(0, -88)
		var n: float = q["notice"][k]
		if q["caught"] > 0.0 and q["who"] == k:
			g._ink(c, f, top + Vector2(-90, -4), "Эй! Отойди от прилавка!", HORIZONTAL_ALIGNMENT_CENTER, 180.0, 14, Color("ffb09a"))
		elif n > 0.03:
			c.draw_circle(top, 11.0, Color(0.07, 0.05, 0.05, 0.85))
			c.draw_arc(top, 8.5, -PI / 2.0, -PI / 2.0 + TAU * n, 20, Color("ffd45a").lerp(Color("ff4a3a"), n), 4.0)
			g._ink(c, f, top + Vector2(-10, 5), "!" if n > 0.6 else "?", HORIZONTAL_ALIGNMENT_CENTER, 20.0, 13, Color("fff3d8"))
		elif k == "abdulla" and q["shift"][0] == 1:
			g._ink(c, f, top + Vector2(-30, 0), "Хм?", HORIZONTAL_ALIGNMENT_CENTER, 60.0, 15, Color("ffd08a"))
	var h: Vector2 = on["men"]["hero"]["pos"]
	if q["hold"] > 0.0:
		var o := h + Vector2(-30, -92)
		c.draw_rect(Rect2(o, Vector2(60, 9)), Color(0.07, 0.05, 0.05, 0.85))
		c.draw_rect(Rect2(o + Vector2(2, 2), Vector2(56.0 * q["hold"] / HOLD, 5)), Color("ffd45a"))
	elif hid(on):
		g._ink(c, f, h + Vector2(-50, -82), "не видно", HORIZONTAL_ALIGNMENT_CENTER, 100.0, 12, Color("a8f0e0"))


# цель вверху и подсказка с кнопкой внизу
static func draw_hud(g, on: Dictionary, c: CanvasItem) -> void:
	if q["done"] > 0.0:
		return
	var f := ThemeDB.fallback_font
	var goal := "Гиря подменена! Вернись в толпу" if q["swap"] else "Подмени гирю за спиной Абдулла-бая"
	var wide := f.get_string_size(goal, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 70.0
	var box := Rect2(640 - wide / 2.0, 18.0 - 60.0 * (1.0 - smoothstep(0.0, 0.5, q["t"])), wide, 46)
	c.draw_rect(box.grow(3), Color("2a1118"))
	c.draw_rect(box, Color("1f7672"))
	c.draw_rect(box.grow(-4), Color("e6b84e"), false, 1.5)
	c.draw_string(f, box.position + Vector2(35, 32), goal, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("fdf4d8"))
	var tip := ""
	if q["caught"] > 0.0:
		tip = ""
	elif at_stool(on["men"]["hero"]["pos"]) and not q["swap"]:
		tip = g.Opt.say("E  держи: подменить гирю")
	elif q["moved"] < 0.7:
		tip = "Иди вместе с толпой: в круге тебя не видно"
	elif q["tries"] > 0 and not q["swap"] and q["t"] < 400.0:
		tip = "Жёлтый свет: туда смотрят. Жди, пока отвернутся"
	if tip != "":
		var w := f.get_string_size(tip, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x + 44.0
		c.draw_rect(Rect2(640 - w / 2.0, 646, w, 40), Color(0.07, 0.05, 0.05, 0.82))
		c.draw_string(f, Vector2(640 - w / 2.0 + 22, 673), tip, HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color("ffe6a8"))
	if q["caught"] > 0.9:
		c.draw_rect(Rect2(0, 0, 1280, 720), Color(0.03, 0.02, 0.04, smoothstep(0.9, 1.45, q["caught"])))
