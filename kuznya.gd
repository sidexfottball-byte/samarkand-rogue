extends RefCounted
# Побочка «крюк у кузнеца». В квартале мастеров Равшан-уста зовёт помочь: качать мехи ровно, бить молотом в такт,
# закалить в бадье. Крюк с верёвкой теперь только отсюда (в ущелье Сиаб его больше не лежит), и после этого
# кузнец продаёт медь и железо, а Салим их не продаёт. У кого крюк уже есть, тот ничего не куёт.
# Сценки: stage.gd "kuznya_hello" (знакомство) и "kuznya" (здесь же задание). Проверка: tools/kuznya_test.gd
const TS := 48.0
const Pix := preload("res://pix.gd")
const Kit := preload("res://quest_kit.gd")
const FORGE := Vector2(45.4, 21.85)        # горн и наковальня (masters.gd), плитки квартала
const BELLOWS := Vector2(43.95, 22.0)      # мехи слева от горна
const ANVIL := Vector2(46.03, 22.02)
const BUCKET := Vector2(47.5, 22.1)
const PUMP := Vector2(43.2, 22.1)          # где вор качает
const HIT := Vector2(46.78, 22.14)         # где бьёт и закаляет
const GREEN := Vector2(0.55, 0.82)         # жар, который нужен
const HEAT := [4.0, 2.0]                   # сколько секунд держать в зелёном: первый раз и подогрев
const HITS := 4                            # ударов за заход
const BEAT := 1.15                         # один такт, сек
const GOALS := ["Раскали железо: держи жар в зелёном", "Бей в такт", "Железо остыло: подогрей", "Бей в такт: загни лапы", "Закали крюк в бадье"]

static var demo_hold := false
static var demo_press := false      # бот и съёмка: нажать E один раз
static var q := {}


# ---------- когда ----------

static func done(g) -> bool:
	return g.Siab.hook or g.Tale.seen(g, "kuznya")


# медь и железо у кузнеца: после побочки. В игре с другом и в проверках всё по-старому
static func sells(g) -> bool:
	return not g.Tale.on(g) or done(g)


static func waiting(g) -> bool:
	return g.Tale.on(g) and not done(g) and not g.Tale.seen(g, "kuznya_hello") and g.Road.open(g, "craft")


static func active(g) -> bool:
	return g.Tale.on(g) and not done(g) and g.Tale.seen(g, "kuznya_hello")


static func near_smith(g) -> bool:
	return g.town != null and g.hero.pos.distance_to((g.town.cell_off("craft") + FORGE) * TS) < 6.0 * TS


static func met(g) -> void:
	g.Goals.pick = ""
	g._say("Крюк: поговори с кузнецом Равшаном, когда будешь готов ковать.", 6.0)


static func start(g) -> void:
	g.Tale.play(g, "kuznya", g.hero.pos)


static func finish(g) -> void:
	g.Siab.hook = true
	g._sfx("good", null, 0.0)
	g._say("Крюк с верёвкой твой! В ущелье Сиаб встань под железным кольцом и жми E. У кузнеца теперь медь и железо.", 9.0)


# ---------- задание ----------

static func reset() -> void:
	q = {}


static func begin(g, on: Dictionary) -> void:
	q = {"off": on["off"], "t": 0.0, "step": 0, "heat": 0.15, "hot": 0.0, "hits": 0, "beat": 0.0, "used": false, "swing": -1.0, "note": "", "note_t": 0.0, "pump": 0.0, "squeeze": 0.0, "done": 0.0, "steam": 0.0, "miss": 0, "over": 0}
	_go(on, PUMP)
	on["at"] = _at(Vector2(45.4, 21.6))
	on["zoom"] = 2.0
	on["cut"] = {}
	g.inp["interact"] = false


static func _at(v: Vector2) -> Vector2:
	return (v + q["off"]) * TS


static func _go(on: Dictionary, spot: Vector2) -> void:
	var m: Dictionary = on["men"]["hero"]
	m["to"] = _at(spot)
	m["speed"] = 92.0


static func _say(text: String) -> void:
	q["note"] = text
	q["note_t"] = 1.6


# сколько осталось до удара: 0 — сейчас
static func off_beat() -> float:
	return absf(q["beat"] - BEAT * 0.78)


static func tick(g, on: Dictionary, dt: float) -> bool:
	q["t"] += dt
	q["note_t"] = maxf(0.0, q["note_t"] - dt)
	q["steam"] = maxf(0.0, q["steam"] - dt)
	if q["swing"] >= 0.0:
		q["swing"] += dt
		if q["swing"] > 0.34:
			q["swing"] = -1.0
	var m: Dictionary = on["men"]["hero"]
	var e: bool = g.inp["interact"] or demo_press
	g.inp["interact"] = false
	demo_press = false
	if q["done"] > 0.0:
		q["done"] += dt
		return q["done"] > 1.8
	if m["to"] != null:
		return false
	var k: int = q["step"]
	if k == 0 or k == 2:
		_bellows(g, m, k, dt, on)
	elif k == 1 or k == 3:
		_hammer(g, m, k, dt, on, e)
	else:
		if m["anim"] == "haul" or m["anim"] == "chop":
			Kit.act(m, "breathe", 5.0)
		m["face"] = rotate_toward(m["face"], 0.0, 9.0 * dt)
		if e or demo_hold:
			Kit.act(m, "lend", 8.0, true)
			q["done"] = 0.001
			q["steam"] = 1.7
			g._sfx("quench", null, 0.0)
	return false


static func _bellows(g, m: Dictionary, k: int, dt: float, on: Dictionary) -> void:
	m["face"] = rotate_toward(m["face"], 0.0, 9.0 * dt)
	var hold: bool = demo_hold or g.Opt.down("interact")
	if hold:
		if m["anim"] != "haul":
			Kit.act(m, "haul", 9.0)
		q["pump"] += dt * 7.0
		q["heat"] = minf(1.0, q["heat"] + dt * 0.40)
		if fmod(q["pump"], TAU) < dt * 7.0:
			g._sfx("rustle", null, -4.0)
			g.juice.dust(_at(FORGE + Vector2(-0.7, -0.2)), 2, Vector2.ZERO, 0.35)
	else:
		if m["anim"] == "haul":
			Kit.act(m, "breathe", 5.0)
		q["heat"] = maxf(0.0, q["heat"] - dt * 0.28)
	q["squeeze"] = move_toward(q["squeeze"], (0.5 - 0.5 * cos(q["pump"])) if hold else 0.0, dt * 6.0)
	if q["heat"] >= GREEN.x and q["heat"] <= GREEN.y:
		q["hot"] += dt
	if q["heat"] > 0.96:      # перекачал: искры, часть жара зря
		q["heat"] = 0.7
		q["hot"] = maxf(0.0, q["hot"] - 1.0)
		q["over"] += 1
		_say("Перегрел! Отпускай раньше.")
		g._sfx("block", null, -6.0)
		g.juice.dust(_at(FORGE + Vector2(-0.7, -0.6)), 7, Vector2.ZERO, 0.8)
	if q["hot"] >= HEAT[k / 2]:
		q["step"] = k + 1
		q["hot"] = 0.0
		q["beat"] = 0.0
		q["used"] = false
		q["squeeze"] = 0.0
		Kit.act(m, "breathe", 5.0)
		_go(on, HIT)
		g._sfx("good", null, -3.0)


static func _hammer(g, m: Dictionary, k: int, dt: float, on: Dictionary, e: bool) -> void:
	m["face"] = rotate_toward(m["face"], PI, 9.0 * dt)
	if m["anim"] == "chop" and m["t"] > 0.5:
		Kit.act(m, "breathe", 5.0)
	q["beat"] += dt
	if q["beat"] >= BEAT:
		q["beat"] = 0.0
		q["used"] = false
		g._sfx("ui_move", null, -10.0)
	if e and not q["used"]:
		q["used"] = true
		Kit.act(m, "chop", 16.0, true)
		q["swing"] = 0.0
		if off_beat() < 0.16:
			q["hits"] += 1
			g._sfx("anvil", null, 0.0)
			g.juice.dust(_at(ANVIL + Vector2(0, -0.5)), 6, Vector2.ZERO, 0.6)
			on["jolt"] = 0.14
			_say("Есть!" if off_beat() > 0.07 else "В самый раз!")
			if q["hits"] >= HITS * ((k + 1) / 2):
				q["step"] = k + 1
				q["heat"] = 0.3
				if k == 1:
					_go(on, PUMP)
		else:
			q["miss"] += 1
			g._sfx("latch", null, -8.0)
			_say("Мимо такта. Бей, когда кольцо сойдётся.")


# ---------- рисунок ----------

static func draw_low(_g, _on: Dictionary, _c: CanvasItem) -> void:
	pass


static func draw_top(g, on: Dictionary, _c: CanvasItem) -> void:
	if q["done"] > 0.0:
		return
	var c: CanvasItem = g.world_top
	var k: int = q["step"]
	var m: Dictionary = on["men"]["hero"]
	if m["to"] != null:
		return
	if k == 1 or k == 3:      # кольцо сходится к заготовке: бить, когда совпало
		var p := _at(ANVIL) + Vector2(0, -78)      # над наковальней: заготовку видно
		var left: float = (BEAT * 0.78 - q["beat"]) / (BEAT * 0.78)
		var r := 15.0 + 34.0 * maxf(left, -0.25)
		var hot: bool = off_beat() < 0.16 and not q["used"]
		c.draw_arc(p, 15.0, 0.0, TAU, 28, Color("2a1118"), 5.0)
		c.draw_arc(p, 15.0, 0.0, TAU, 28, Color("ffd45a") if hot else Color("fdf4d8"), 2.5)
		if not q["used"]:
			c.draw_arc(p, r, 0.0, TAU, 32, Color("2a1118"), 5.0)
			c.draw_arc(p, r, 0.0, TAU, 32, Color("7de08a") if hot else Color("ff9a5a"), 3.0)
	elif k == 4:
		Kit.arrow(c, _at(BUCKET) + Vector2(0, -52), q["t"])


static func draw_hud(g, on: Dictionary, c: CanvasItem) -> void:
	if q["done"] > 0.0:
		return
	var k: int = q["step"]
	Kit.goal(c, GOALS[k], q["t"])
	var walking: bool = on["men"]["hero"]["to"] != null
	if (k == 0 or k == 2) and not walking:
		var box := Rect2(440, 586, 400, 30)
		var f := ThemeDB.fallback_font
		c.draw_rect(box.grow(4), Color("2a1118"))
		c.draw_rect(box, Color("3a2430"))
		c.draw_rect(Rect2(box.position.x + box.size.x * GREEN.x, box.position.y, box.size.x * (GREEN.y - GREEN.x), box.size.y), Color("2f8a4a"))
		c.draw_rect(Rect2(box.position + Vector2(0, 9), Vector2(box.size.x * q["heat"], 12)), Color("8a2a1a").lerp(Color("ffd45a"), q["heat"]))
		var x: float = box.position.x + box.size.x * q["heat"]
		c.draw_rect(Rect2(x - 4, box.position.y - 6, 8, box.size.y + 12), Color("2a1118"))
		c.draw_rect(Rect2(x - 2, box.position.y - 4, 4, box.size.y + 8), Color("fdf4d8"))
		c.draw_string(f, box.position + Vector2(-62, 22), "Жар", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("ffe6a8"))
		# сколько уже прогрето
		c.draw_rect(Rect2(440, 624, 400, 8), Color(0.07, 0.05, 0.05, 0.85))
		c.draw_rect(Rect2(442, 626, 396.0 * clampf(q["hot"] / HEAT[k / 2], 0.0, 1.0), 4), Color("ffb050"))
	elif (k == 1 or k == 3) and not walking:
		for n in HITS * 2:      # сколько ударов сделано
			var p := Vector2(640 - HITS * 30 + 30 * n + 15, 608)
			c.draw_circle(p, 11, Color("2a1118"))
			c.draw_circle(p, 8, Color("ffd45a") if n < q["hits"] else Color("5a4050"))
	if q["note_t"] > 0.0:
		var f := ThemeDB.fallback_font
		g._ink(c, f, Vector2(340, 110), q["note"], HORIZONTAL_ALIGNMENT_CENTER, 600.0, 22, Color(1.0, 0.93, 0.75, minf(1.0, q["note_t"] * 2.0)))
	if not walking:
		Kit.tip(c, g.Opt.say(["E  держи и отпускай: качать мехи", "E: ударить, когда кольцо сойдётся", "E  держи и отпускай: качать мехи", "E: ударить, когда кольцо сойдётся", "E: окунуть крюк в воду"][k]))


# вещи кузницы: мехи, бадья, заготовка. Горн и наковальню рисует город (masters.gd)
static func draw_thing(g, key: String, p: Vector2) -> void:
	var c: CanvasItem = g.world
	var idle: bool = q.is_empty()
	match key:
		"bellows":
			_draw_bellows(c, p, 0.0 if idle else q["squeeze"])
		"bucket":
			_draw_bucket(g, c, p)
		"iron":
			_draw_iron(g, c, p)
		"give":      # готовый крюк в руках у вора
			var w: float = g.Stage.on["v"].get("give", 0.0)
			if w > 0.0:
				var at: Vector2 = g.Stage.on["men"]["hero"]["pos"] + Vector2(-4, -74 - 6.0 * w)
				c.draw_circle(at + Vector2(0, -10), 26.0, Color(1.0, 0.85, 0.4, 0.22 * w))
				g.Siab._draw_hook(c, at, true)


static func _draw_bellows(c: CanvasItem, p: Vector2, squeeze: float) -> void:
	Pix.shadow(c, p + Vector2(0, -1), 24.0, 0.35)
	var high := 26.0 - 14.0 * squeeze
	var back := p + Vector2(-22, -8)
	var nose := p + Vector2(20, -14)
	var top := back + Vector2(2, -high)
	var shape := PackedVector2Array([back + Vector2(0, 2), top, nose + Vector2(0, -5), nose + Vector2(0, 3)])
	c.draw_colored_polygon(shape, Color("8a4a30"))
	for n in 3:      # складки кожи
		var u := (n + 1) / 4.0
		c.draw_line(back.lerp(top, u), nose + Vector2(0, -5 + 2 * n), Color("5a2e22"), 2.0)
	var outline := shape.duplicate()
	outline.append(shape[0])
	c.draw_polyline(outline, Color("20130c"), 3.0)
	c.draw_line(back + Vector2(0, 3), nose + Vector2(0, 4), Color("b8804a"), 5.0)
	c.draw_line(top, nose + Vector2(0, -6), Color("b8804a"), 5.0)
	c.draw_line(top + Vector2(0, -1), top + Vector2(-10, -7), Color("20130c"), 7.0)
	c.draw_line(top + Vector2(0, -1), top + Vector2(-10, -7), Color("b8804a"), 3.0)
	c.draw_line(nose, nose + Vector2(14, -1), Color("20130c"), 8.0)
	c.draw_line(nose, nose + Vector2(14, -1), Color("8a94a8"), 4.0)


static func _draw_bucket(g, c: CanvasItem, p: Vector2) -> void:
	Pix.shadow(c, p + Vector2(0, -1), 17.0, 0.4)
	c.draw_colored_polygon(PackedVector2Array([p + Vector2(-15, -24), p + Vector2(15, -24), p + Vector2(11, 0), p + Vector2(-11, 0)]), Color("20130c"))
	c.draw_colored_polygon(PackedVector2Array([p + Vector2(-12, -22), p + Vector2(12, -22), p + Vector2(9, -2), p + Vector2(-9, -2)]), Color("8a5a34"))
	for y in [-17.0, -7.0]:
		c.draw_rect(Rect2(p + Vector2(-12, y), Vector2(24, 3)), Color("8a94a8"))
	c.draw_rect(Rect2(p + Vector2(-12, -24), Vector2(24, 5)), Color("3c6f84"))
	c.draw_rect(Rect2(p + Vector2(-8 + 2.0 * sin(g.time * 2.0), -23), Vector2(8, 2)), Color("9fd6e8"))
	if not q.is_empty() and q["steam"] > 0.0:
		var age: float = 1.7 - q["steam"]
		for n in 22:
			var u := fmod(age * 0.9 + n * 0.137, 1.0)
			var at := p + Vector2(sin(n * 2.3 + age * 3.0) * (6.0 + 22.0 * u), -24.0 - 74.0 * u)
			c.draw_circle(at, 3.0 + 9.0 * u, Color(0.93, 0.95, 1.0, 0.55 * (1.0 - u) * minf(1.0, q["steam"])))


# заготовка: в горне раскаляется, на наковальне гнётся в крюк с тремя лапами
static func _draw_iron(g, c: CanvasItem, _p: Vector2) -> void:
	if q.is_empty() or q["done"] > 0.25:
		return
	var k: int = q["step"]
	var bend: int = q["hits"]
	var in_fire: bool = k == 0 or k == 2
	var heat: float = q["heat"] if in_fire else (0.9 if k < 4 else 0.55)
	var glow := Color("5a6070").lerp(Color("ff5a20"), clampf(heat * 1.6, 0.0, 1.0)).lerp(Color("ffe070"), clampf(heat * 1.8 - 0.8, 0.0, 1.0))
	var o: Vector2 = _at(FORGE) + (Vector2(-34, -22) if in_fire else Vector2(0, 0))
	if not in_fire:
		o = _at(ANVIL) + Vector2(0, -27)
	c.draw_circle(o, 17.0 + 3.0 * sin(g.time * 9.0), Color(1.0, 0.55, 0.15, 0.30 * heat))
	c.draw_set_transform(o * -0.45, 0.0, Vector2(1.45, 1.45))      # заготовка крупнее, чтобы было видно, как она гнётся
	var u := bend / float(HITS * 2)
	var lines := [PackedVector2Array([o + Vector2(-13, 0), o + Vector2(13 - 6.0 * u, 0)])]
	if bend > 0:      # лапы загибаются всё круче
		var tip := o + Vector2(13 - 6.0 * u, 0)
		for side in [-1.0, 1.0]:
			var claw := PackedVector2Array([tip])
			for n in range(1, 7):
				var a: float = side * u * 2.7 * n / 6.0
				claw.append(claw[n - 1] + Vector2(cos(a), sin(a)) * 2.4 * minf(1.0, 0.3 + u))
			lines.append(claw)
	for line in lines:
		c.draw_polyline(line, Color("20130c"), 7.0)
	for line in lines:
		c.draw_polyline(line, glow, 4.0)
	c.draw_arc(o + Vector2(-16, 0), 3.5, 0.0, TAU, 10, Color("20130c"), 3.5)
	c.draw_arc(o + Vector2(-16, 0), 3.5, 0.0, TAU, 10, glow, 1.5)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if q["swing"] >= 0.0:      # молот: замах и удар
		var w: float = clampf(q["swing"] / 0.12, 0.0, 1.0)
		var hand := _at(HIT) + Vector2(-12, -40)
		var head := hand + Vector2.from_angle(lerpf(-PI * 0.62, PI * 0.86, w * w)) * 30.0
		c.draw_line(hand, head, Color("20130c"), 7.0)
		c.draw_line(hand, head, Color("b8804a"), 3.0)
		var side := (head - hand).normalized().orthogonal() * 9.0
		c.draw_line(head - side, head + side, Color("20130c"), 13.0)
		c.draw_line(head - side * 0.8, head + side * 0.8, Color("aab4c4"), 8.0)
