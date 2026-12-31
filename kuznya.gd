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
const PUMP := Vector2(43.0, 22.1)          # где вор качает: ладони на ручке мехов
const HIT := Vector2(46.78, 22.02)         # где бьёт и закаляет: молот ложится ровно на железо
const GREEN := Vector2(0.55, 0.82)         # жар, который нужен
const HEAT := [4.0, 2.0]                   # сколько секунд держать в зелёном: первый раз и подогрев
const HITS := 4                            # ударов за заход
const BEAT := 1.15                         # один такт, сек
const GOALS := ["Раскали железо: держи жар в зелёном", "Бей в такт", "Железо остыло: подогрей", "Бей в такт: загни лапы", "Закали крюк в бадье"]

# молот и клещи в руках вора: полосы кадров 96×80, смотрят вправо (tools/blender/forge.py)
const TOOLS := {"forge": preload("res://art/kuznya/forge.png"), "tongs": preload("res://art/kuznya/tongs.png"), "carry": preload("res://art/kuznya/carry.png")}
# кончик клещей в каждом кадре: от ног вора, в точках рисунка (на экране в полтора раза крупнее), когда он смотрит вправо
const JAWS := {
	"tongs": [Vector2(19.0, -19.1), Vector2(20.0, -14.3), Vector2(22.0, -10.4), Vector2(15.0, -32.4)],
	"carry": [Vector2(20.4, -19.2), Vector2(20.3, -20.8), Vector2(20.1, -21.9), Vector2(19.8, -22.2), Vector2(19.3, -21.7), Vector2(19.0, -20.4), Vector2(18.9, -18.7), Vector2(19.0, -20.0), Vector2(19.3, -21.0), Vector2(19.7, -21.5), Vector2(20.1, -21.3), Vector2(20.3, -20.5)],
}
const ON_ANVIL := Vector2(-25.0, -31.0)     # железо на наковальне: конец у клещей, от ног вора
const MOUTH := Vector2(-36.0, -23.0)        # устье горна от FORGE
const ROUND := [Vector2(45.0, 22.45), Vector2(46.95, 22.4)]      # от мехов к наковальне идёт перед пнём, а не сквозь него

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
	g._say("Крюк с верёвкой твой! Наведи мышь на железное кольцо и держи правую кнопку: они есть в ущелье Сиаб и на стенах города. У кузнеца теперь медь и железо.", 9.0)


# ---------- задание ----------

static func reset() -> void:
	q = {}


static func begin(g, on: Dictionary) -> void:
	q = {"off": on["off"], "t": 0.0, "step": 0, "heat": 0.15, "hot": 0.0, "hits": 0, "beat": 0.0, "used": false, "swing": -1.0, "note": "", "note_t": 0.0, "pump": 0.0, "squeeze": 0.0, "done": 0.0, "steam": 0.0, "miss": 0, "over": 0,
		"hold": "", "pose": "", "frame": 0, "leave": 0.0, "sparks": [], "flash": 0.0, "path": []}
	_go(on, PUMP)
	on["at"] = _at(Vector2(45.4, 21.6))
	on["zoom"] = 2.0
	on["cut"] = {}
	g.inp["interact"] = false


static func _at(v: Vector2) -> Vector2:
	return (v + q["off"]) * TS


static func _go(on: Dictionary, spot: Vector2, tongs := false) -> void:
	var m: Dictionary = on["men"]["hero"]
	var path := [spot]
	if tongs:
		path = [ROUND[0], ROUND[1], spot] if spot == HIT else [ROUND[1], ROUND[0], spot]
	m["to"] = _at(path.pop_front())
	q["path"] = path
	m["speed"] = 92.0
	q["hold"] = "carry" if tongs else ""
	q["pose"] = ""
	if tongs:      # несёт железо в клещах: шаг с вытянутой рукой (stage.gd, LOAD)
		Kit.act(m, "carry", 0.0)


# кадр движения задаёт само задание, а не часы
static func _pose(m: Dictionary, anim: String, frame: int) -> void:
	Kit.act(m, anim, 1.0)
	m["t"] = frame + 0.5
	q["pose"] = anim
	q["frame"] = frame


static func _turn(m: Dictionary, a: float) -> void:
	m["face"] = a


# искры: от точки веером вверх, падают дугой
static func _sparks(at: Vector2, n: int, power: float, wide := 1.35) -> void:
	for i in n:
		var v := Vector2.from_angle(-PI / 2 + randf_range(-wide, wide)) * randf_range(0.35, 1.0) * power
		q["sparks"].append({"p": at + v * randf() * 0.035, "v": v, "t": 0.0, "len": randf_range(0.14, 0.52)})


# молот на наковальне или уже у вора в руке (masters.gd рисует наковальню)
static func hammer_out(g) -> bool:
	return not q.is_empty() and q.get("hold", "") == "forge" and not g.Stage.on.is_empty()


# уста кивает на удачную работу
static func _nod(on: Dictionary) -> void:
	var r: Dictionary = on["men"]["ravshan"]
	if r["anim"] != "nod":
		Kit.act(r, "nod", 11.0, true)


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
	q["flash"] = maxf(0.0, q["flash"] - dt)
	for s: Dictionary in q["sparks"]:
		s["t"] += dt
		s["v"] += Vector2(0, 520.0 * dt)
		s["p"] += s["v"] * dt
	q["sparks"] = q["sparks"].filter(func(s): return s["t"] < s["len"])
	if q["swing"] >= 0.0:
		q["swing"] += dt
		if q["swing"] > 0.34:
			q["swing"] = -1.0
	var r: Dictionary = on["men"]["ravshan"]
	if r["anim"] == "nod" and r["t"] * r["fps"] >= 8.0:
		Kit.act(r, "breathe", 5.0)
	var m: Dictionary = on["men"]["hero"]
	var e: bool = g.inp["interact"] or demo_press
	g.inp["interact"] = false
	demo_press = false
	if q["done"] > 0.0:
		q["done"] += dt
		_quench(g, m, q["done"], dt)
		return q["done"] > 1.8
	if q["leave"] > 0.0:      # последний удар доиграл: молот на место, железо в клещи
		q["leave"] -= dt
		_strike_frame(m)
		if q["leave"] <= 0.0:
			q["swing"] = -1.0
			if q["step"] == 2:
				_go(on, PUMP, true)
			else:
				q["hold"] = "tongs"
				_turn(m, 0.0)
				_pose(m, "tongs", 0)
		return false
	if m["to"] == null and not q["path"].is_empty():      # следующий отрезок пути
		m["to"] = _at(q["path"].pop_front())
		if q["hold"] == "carry":
			Kit.act(m, "carry", 0.0)
	if m["to"] != null:
		if q["hold"] == "carry":      # с клещами всегда боком: вниз-вверх по пути не разворачивается
			_turn(m, 0.0 if q["step"] == 1 or q["step"] == 3 else PI)
		return false
	var k: int = q["step"]
	if k == 0 or k == 2:
		_turn(m, 0.0)
		q["hold"] = ""
		_bellows(g, m, k, dt, on)
	elif k == 1 or k == 3:
		_turn(m, PI)
		q["hold"] = "forge"
		_hammer(g, m, k, dt, on, e)
	else:
		_turn(m, 0.0)
		q["hold"] = "tongs"
		_pose(m, "tongs", 0)
		if e or demo_hold:
			q["done"] = 0.001
	return false


# крюк в воду: опустил, держит, вынул
static func _quench(g, m: Dictionary, t: float, dt: float) -> void:
	var f := 1 if t < 0.12 else (2 if t < 1.2 else 3)
	if f == 2 and q["frame"] != 2:
		q["steam"] = 1.7
		g._sfx("quench", null, 0.0)
		_nod(g.Stage.on)
	_pose(m, "tongs", f)


static func _bellows(g, m: Dictionary, k: int, dt: float, on: Dictionary) -> void:
	var hold: bool = demo_hold or g.Opt.down("interact")
	if hold:
		var was: int = int(q["pump"] / TAU)
		q["pump"] += dt * 7.0
		q["heat"] = minf(1.0, q["heat"] + dt * 0.40)
		if int(q["pump"] / TAU) != was:
			g._sfx("rustle", null, -4.0)
		if int(q["pump"] / (TAU / 3.0)) != int((q["pump"] - dt * 7.0) / (TAU / 3.0)):      # из устья летят угольки
			_sparks(_at(FORGE) + MOUTH + Vector2(randf_range(-9, 9), -4), 3, 105.0, 0.5)
	else:
		q["heat"] = maxf(0.0, q["heat"] - dt * 0.28)
	q["squeeze"] = move_toward(q["squeeze"], (0.5 - 0.5 * cos(q["pump"])) if hold else 0.0, dt * 6.0)
	_pose(m, "pump", roundi(q["squeeze"] * 5.0))
	if q["heat"] >= GREEN.x and q["heat"] <= GREEN.y:
		q["hot"] += dt
	if q["heat"] > 0.96:      # перекачал: искры, часть жара зря
		q["heat"] = 0.7
		q["hot"] = maxf(0.0, q["hot"] - 1.0)
		q["over"] += 1
		_say("Перегрел! Отпускай раньше.")
		g._sfx("block", null, -6.0)
		_sparks(_at(FORGE) + MOUTH, 30, 260.0)
	if q["hot"] >= HEAT[k / 2]:
		q["step"] = k + 1
		q["hot"] = 0.0
		q["beat"] = 0.0
		q["used"] = false
		q["squeeze"] = 0.0
		_go(on, HIT, true)
		g._sfx("good", null, -3.0)
		_nod(on)


# молот: по мере того как кольцо сходится, вор заносит его; E — удар в ту же секунду
static func _strike_frame(m: Dictionary) -> void:
	var w: float = q["swing"]
	var f := 0
	if w >= 0.0:
		f = 4 if w < 0.09 else (5 if w < 0.2 else 6)
	elif not q["used"]:
		var top := BEAT * 0.78
		var up: float = (q["beat"] - (top - 0.42)) / 0.42
		if q["beat"] > top + 0.16:      # такт прошёл: опускает
			var d: float = q["beat"] - top - 0.16
			f = 2 if d < 0.07 else (1 if d < 0.14 else 0)
		elif up > 0.0:
			f = 1 if up < 0.3 else (2 if up < 0.55 else 3)
	_pose(m, "forge", f)


static func _hammer(g, m: Dictionary, k: int, dt: float, on: Dictionary, e: bool) -> void:
	q["beat"] += dt
	if q["beat"] >= BEAT:
		q["beat"] = 0.0
		q["used"] = false
		g._sfx("ui_move", null, -10.0)
	if e and not q["used"]:
		q["used"] = true
		q["swing"] = 0.0
		if off_beat() < 0.16:
			q["hits"] += 1
			g._sfx("anvil", null, 0.0)
			var at: Vector2 = m["pos"] + Vector2(-35, -33)      # где боёк касается железа
			_sparks(at, 26 if off_beat() <= 0.07 else 18, 250.0)
			q["flash"] = 0.09
			on["jolt"] = 0.14
			_say("Есть!" if off_beat() > 0.07 else "В самый раз!")
			_nod(on)
			if q["hits"] >= HITS * ((k + 1) / 2):
				q["step"] = k + 1
				q["heat"] = 0.3
				q["leave"] = 0.4
		else:
			q["miss"] += 1
			g._sfx("latch", null, -8.0)
			_say("Мимо такта. Бей, когда кольцо сойдётся.")
	_strike_frame(m)


# ---------- рисунок ----------

static func draw_low(_g, _on: Dictionary, _c: CanvasItem) -> void:
	pass


static func draw_top(g, on: Dictionary, _c: CanvasItem) -> void:
	var c: CanvasItem = g.world_top
	for s: Dictionary in q["sparks"]:
		var u: float = s["t"] / s["len"]
		var tail: Vector2 = s["p"] - s["v"] * 0.028
		c.draw_line(tail, s["p"], Color(1.0, 0.45, 0.1, 0.9 * (1.0 - u)), 3.0)
		c.draw_line(tail.lerp(s["p"], 0.5), s["p"], Color("fff6c8").lerp(Color("ffa030"), u), 1.5)
	if q["flash"] > 0.0:
		var at: Vector2 = on["men"]["hero"]["pos"] + Vector2(-35, -33)
		c.draw_circle(at, 4.0 + 90.0 * q["flash"], Color(1.0, 0.85, 0.45, q["flash"] * 5.0))
	if q["done"] > 0.0:
		return
	var k: int = q["step"]
	var m: Dictionary = on["men"]["hero"]
	if m["to"] != null or q["leave"] > 0.0:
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
			_draw_bellows(c, p, 0.0 if idle else roundf(q["squeeze"] * 5.0) / 5.0)      # шагами, как кадры вора: ручка не уезжает из ладоней
		"tool":
			_draw_tool(g, c)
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
	var high := 26.35 - 10.2 * squeeze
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
	var grip := top + Vector2(-9, 3)      # за эту ручку держится вор
	c.draw_line(top + Vector2(1, 0), grip, Color("20130c"), 6.0)
	c.draw_line(top + Vector2(1, 0), grip, Color("b8804a"), 3.0)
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
		for n in 11:
			var u := fmod(age * 1.1 + n * 0.093, 1.0)
			var at := p + Vector2(8.0 + 14.0 * u + sin(n * 2.3 + age * 3.0) * (3.0 + 10.0 * u), -16.0 - 66.0 * u)
			Pix.spr(c, "puff", at, 2, mini(9, int(u * 10.0)), n % 2 == 1, Color(1.5, 1.6, 1.75, 0.5 * (1.0 - u * u) * minf(1.0, q["steam"] * 1.5)))


# инструмент в руках: тот же кадр, что у вора, поверх него
static func _draw_tool(g, c: CanvasItem) -> void:
	if q.is_empty() or q["hold"] == "":
		return
	var m: Dictionary = g.Stage.on["men"]["hero"]
	var move: String = q["hold"]
	var f: int = q["frame"]
	if move == "carry":
		if m["to"] == null:
			return
		f = int(m["gait"]) % 12
	elif q["pose"] != move:
		return
	var at: Vector2 = m["pos"]
	var flip := absf(angle_difference(m["face"], PI)) < 1.5
	var w := -144.0 if flip else 144.0
	c.draw_texture_rect_region(TOOLS[move], Rect2(roundf(at.x - 72.0), roundf(at.y - 120.0), w, 120.0), Rect2(f * 96, 0, 96, 80), g._skin_light(at))


# точка кончика клещей у вора в мире
static func _jaw(m: Dictionary, move: String, f: int) -> Vector2:
	var v: Vector2 = JAWS[move][f] * 1.5
	if absf(angle_difference(m["face"], PI)) < 1.5:
		v.x = -v.x
	return m["pos"] + v


# прут от клещей (a) к загнутому концу (b): чем больше ударов, тем круче три лапы
static func _bar(c: CanvasItem, a: Vector2, b: Vector2, glow: Color, bend: int) -> void:
	var u := bend / float(HITS * 2)
	var d := (b - a).normalized()
	var tip := b - d * 5.0 * u
	var lines := [PackedVector2Array([a, tip])]
	if bend > 0:
		for side in [-1.0, 1.0]:
			var claw := PackedVector2Array([tip])
			for n in range(1, 6):
				var ang: float = d.angle() + side * u * 2.6 * n / 5.0
				claw.append(claw[n - 1] + Vector2.from_angle(ang) * (1.5 + 1.2 * u))
			lines.append(claw)
	for line in lines:
		c.draw_polyline(line, Color("20130c"), 6.0)
	for line in lines:
		c.draw_polyline(line, glow, 3.0)
	c.draw_line(a + d, tip - d, glow.lerp(Color.WHITE, 0.35), 1.0)


static func _glow(heat: float) -> Color:
	return Color("5a6070").lerp(Color("ff5a20"), clampf(heat * 1.6, 0.0, 1.0)).lerp(Color("ffe070"), clampf(heat * 1.8 - 0.8, 0.0, 1.0))


# заготовка: в горне раскаляется концом в огне, на наковальне гнётся в крюк, в клещах идёт в бадью
static func _draw_iron(g, c: CanvasItem, _p: Vector2) -> void:
	if q.is_empty():
		return
	var m: Dictionary = g.Stage.on["men"]["hero"]
	var bend: int = q["hits"]
	var k: int = q["step"]
	if q["hold"] == "carry" and m["to"] != null:      # несёт в клещах
		var from := _jaw(m, "carry", int(m["gait"]) % 12)
		var dir := -1.0 if absf(angle_difference(m["face"], PI)) < 1.5 else 1.0
		_bar(c, from, from + Vector2(17.0 * dir, 2.0), _glow(0.85 if k == 1 or k == 3 else 0.35), bend)
		return
	if q["hold"] == "forge":      # на наковальне
		var from: Vector2 = m["pos"] + ON_ANVIL
		var heat := 0.9 if k < 4 else 0.6
		c.draw_circle(from + Vector2(-9, 0), 13.0 + 2.0 * sin(g.time * 9.0), Color(1.0, 0.55, 0.15, 0.22 * heat))
		_bar(c, from, from + Vector2(-18, 0), _glow(heat), bend)
		return
	if q["hold"] == "tongs":      # крюк в клещах над бадьёй
		var f: int = q["frame"]
		if f == 2:
			return      # под водой
		var from := _jaw(m, "tongs", f)
		var to: Vector2 = from + [Vector2(14, 4), Vector2(9, 11), Vector2.ZERO, Vector2(16, -3)][f]
		_bar(c, from, to, _glow(0.55) if f < 2 else Color("8a94a8"), bend)
		return
	# в горне: конец в устье, за кольцо торчит наружу
	var mouth := _at(FORGE) + MOUTH
	var heat: float = q["heat"]
	var out := mouth + Vector2(23, 13)
	_bar(c, out, mouth, _glow(heat * 0.55), 0)
	c.draw_arc(out + Vector2(3, 2), 3.5, 0.0, TAU, 10, Color("20130c"), 3.5)
	c.draw_arc(out + Vector2(3, 2), 3.5, 0.0, TAU, 10, _glow(heat * 0.35), 1.5)
	c.draw_circle(mouth, 6.0 + 7.0 * heat + sin(g.time * 11.0) * 1.2, Color(1.0, 0.45, 0.1, 0.35 + 0.4 * heat))      # пламя поверх конца
	c.draw_circle(mouth + Vector2(0, 1), 3.0 + 5.0 * heat, Color(1.0, 0.82, 0.35, 0.5 + 0.4 * heat))
	for n in int(2 + 7 * heat):
		var ph := fmod(g.time * 1.7 + n * 0.29, 1.0)
		var x := sin(n * 2.4 + g.time * 3.0) * 7.0
		c.draw_line(mouth + Vector2(x, 2 - 9.0 * ph), mouth + Vector2(x * 0.8, -3 - 13.0 * ph), Color(1.0, 0.75 - 0.3 * ph, 0.2, 0.8 * (1.0 - ph)), 2.5)
