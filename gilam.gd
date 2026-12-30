extends RefCounted
# Побочка «мамин ковёр» (дома беков, ночь). Бай за долг забрал у вдовы Мехри ковёр её матери и не вернул.
#   налегке через пролом в стене бая (с улицы) во двор; свёрнутые ковры — разворачивать край (E) и искать: красный, по кайме синие гранаты
#   с ковром на плече идёшь медленно и в пролом не пролезть: сначала снять засов с ворот (держать E)
#   два сторожа; за вешалами с коврами не видно. Заметили — назад к пролому, ковёр на место
# Награда: в лавку раз в день заходит богатый покупатель и берёт по высокой цене (bring, зовёт shop.gd).
# Сценка вокруг: stage.gd "gilam". Кадры вора: porter/porterstand/hoist из караван-сарая. Проверка: tools/gilam_test.gd
const TS := 48.0
const Kit := preload("res://quest_kit.gd")
const Fine := preload("res://fine.gd")
const Pix := preload("res://pix.gd")

const HERO_AT := Vector2(47.6, 23.2)
const WIDOW_AT := Vector2(49.8, 22.9)
const BACK := Vector2(37.6, 24.8)      # заметили: отсюда заново
const BAR_AT := Vector2(47.5, 30.9)     # засов на воротах, со двора
const GATE_Y := 30.0
const SPOTS := [Vector2(37.3, 32.3), Vector2(58.0, 32.3), Vector2(57.6, 39.7), Vector2(44.6, 40.0)]
const RACKS := [Vector2(43.4, 35.0), Vector2(52.6, 37.4), Vector2(56.4, 34.6)]
const HOLE := Vector2(37.6, 28.0)      # пролом в стене двора, с улицы
# улица, двор бая
const AREA := [Rect2(4.4, 21.7, 55.2, 4.1), Rect2(35.4, 31.35, 24.2, 9.3)]
const NARROW := Rect2(37.15, 25.4, 0.9, 6.2)      # пролом: с ковром сюда нельзя
const GATE_IN := Rect2(46.2, 30.6, 2.6, 0.85)       # у ворот со двора
const GATE_OPEN := Rect2(46.2, 25.4, 2.6, 6.2)
const GATE_OUT := Rect2(46.2, 25.4, 2.6, 3.9)
const BARE := Rect2(2.0, 17.0, 60.0, 26.0)
const ROUND := [Vector2(39.4, 33.3), Vector2(54.6, 33.3), Vector2(54.6, 38.7), Vector2(39.4, 38.7)]      # обход первого сторожа
const POST := Vector2(50.6, 32.9)       # второй стоит у ворот
const TURNS := [[PI / 2.0, 4.2], [PI, 1.8], [-PI / 2.0, 1.5], [0.0, 1.8]]      # куда смотрит и сколько
const SEE := [5.0, 0.55]
const LOOK_T := 0.9
const BAR_T := 1.2
const RATE := 1.35              # быстро ли замечают; с ковром заметнее
const SPEED := 165.0
const HEAVY := 88.0             # с ковром на плече
# ковры: поле, кайма, узор, какой на кайме рисунок, слово вора
const PALS := [
	["c23a34", "2b4ea8", "f2c94c", "pom", "Красный, по кайме синие гранаты. Он!"],
	["d89a2a", "6a3a20", "f4e2b0", "rhomb", "Жёлтый с ромбами. Не тот."],
	["2e5a92", "1c2c52", "efe6d0", "rhomb", "Синий, с белым узором. Не тот."],
	["b83a30", "2f7a4a", "e8d49a", "leaf", "Красный, но по кайме листья. Не тот."],
]

static var q := {}
static var demo_hold := false      # для проверки: E зажата
static var demo_press := false     # для проверки: E нажата один раз


static func reset() -> void:
	q = {}


static func _at(v: Vector2) -> Vector2:
	return (v + q["off"]) * TS


static func _tile(p: Vector2) -> Vector2:
	return p / TS - q["off"]


# ---------- когда доступно ----------

static func done(g) -> bool:
	return g.Tale.seen(g, "gilam")


static func waiting(g) -> bool:
	return g.Tale.on(g) and not done(g) and g.Road.open(g, "rich")


static func spot(g) -> Vector2:
	return (g.town.cell_off("rich") + WIDOW_AT) * TS


static func near_widow(g) -> bool:
	if g.town == null or g._is_day():
		return false
	return g.hero.pos.distance_to(spot(g)) < 8.0 * TS


static func finish(g) -> void:
	g.Goals.pick = ""
	g._say("Мехри расскажет богатым домам о твоей лавке: раз в день придёт покупатель, которому цена не помеха.", 9.0)


# раз в день богатый покупатель берёт самый дорогой товар по высокой цене; дороже двух честных — не берёт
static func bring(g, lot: Dictionary) -> String:
	if not done(g) or lot["shop"]["goods"].is_empty():
		return ""
	var Shop = load("res://shop.gd")
	var best := -1
	var pay := 0
	for i in lot["shop"]["goods"].size():
		var x: Dictionary = lot["shop"]["goods"][i]
		if Shop.is_hot(g, x):
			continue
		var fair: float = Shop._fair(g, lot, x)
		var ask: int = int(x.get("cost", 0))
		if ask > int(fair * 2.0):
			continue
		var p: int = maxi(ask, int(round(fair * 1.4)))
		if p > pay:
			pay = p
			best = i
	if best < 0:
		return ""
	var good: Dictionary = lot["shop"]["goods"][best]
	var nm := String(g.GOODS[good["id"]]["name"]).to_lower()
	var rep: float = lot["shop"]["rep"]
	good["cost"] = pay
	if Shop.sell(g, lot, best) < 0:
		return ""
	lot["shop"]["rep"] = rep      # богатому дорого не в обиду
	return "покупатель из домов беков взял %s за %d" % [nm, pay]


# ---------- начало ----------

static func begin(g, on: Dictionary) -> void:
	var order := [0, 1, 2, 3]
	for i in range(3, 0, -1):
		var j := randi() % (i + 1)
		var s: int = order[i]
		order[i] = order[j]
		order[j] = s
	q = {"off": on["off"], "t": 0.0, "pal": order, "seen": [], "look": {}, "panel": {}, "bar": false, "bar_t": 0.0, "has": -1, "lift": 0.0,
		"notice": 0.0, "fear": 0.0, "caught": 0, "who": "", "say": {}, "done": 0.0, "had": g.hero.torch, "e_was": true,
		"way": 1, "wait": 1.0, "turn": 0, "turn_t": TURNS[0][1], "hid": false}
	var men: Dictionary = on["men"]
	Kit.put(men["hero"], _at(HERO_AT), 0.0, "breathe", 5.0)
	_guards(on)
	for i in SPOTS.size():
		on["props"]["roll%d" % i] = SPOTS[i]
	for i in RACKS.size():
		on["props"]["rack%d" % i] = RACKS[i]
	on["props"]["gate"] = Vector2(47.5, GATE_Y)
	on["props"]["flat"] = Vector2(49.3, 24.6)
	g.hero.torch = 0
	g.hero.pos = men["hero"]["pos"]
	on["free"] = true
	on["bare"] = Rect2(_at(BARE.position), BARE.size * TS)
	on["zoom"] = 4.0 / 3.0
	on["cut"] = {}
	on["at"] = men["hero"]["pos"]
	g.town.stream(g, 1.0)


static func _guards(on: Dictionary) -> void:
	Kit.put(on["men"]["g1"], _at(ROUND[0]), 0.0, "breathe", 5.0)
	Kit.put(on["men"]["g2"], _at(POST), TURNS[0][0], "breathe", 5.0)


static func _say(who: String, text: String, t := 2.6) -> void:
	q["say"] = {"who": who, "text": text, "t": t}


static func _area() -> Array:
	var a: Array = AREA.duplicate()
	if q["has"] < 0:
		a.append(NARROW)
	if q["bar"]:
		a.append(GATE_OPEN)
	else:
		a.append(GATE_IN)
		a.append(GATE_OUT)
	return a


# ---------- что рядом ----------

static func near_spot(p: Vector2) -> int:
	for i in SPOTS.size():
		if p.distance_to(SPOTS[i] + Vector2(0, 0.25)) < 1.25:
			return i
	return -1


static func near_bar(p: Vector2) -> bool:
	return not q["bar"] and GATE_IN.grow(0.3).has_point(p)


static func behind_rack(p: Vector2) -> bool:
	return RACKS.any(func(r: Vector2): return absf(p.x - r.x) < 1.15 and p.y < r.y - 0.02 and p.y > r.y - 1.1)


# ---------- по ходу ----------

static func tick(g, on: Dictionary, dt: float) -> bool:
	q["t"] += dt
	g.town.stream(g, dt)
	g.clock = g.NIGHT_START + 60.0
	g.hero.torch = 0
	for k: String in ["say", "panel"]:
		if not q[k].is_empty():
			q[k]["t"] -= dt
			if q[k]["t"] <= 0.0:
				q[k] = {}
	var m: Dictionary = on["men"]["hero"]
	var e: bool = demo_hold or demo_press or g.Opt.down("interact") or g.inp.get("interact", false)
	var press: bool = demo_press or (e and not q["e_was"])
	demo_press = false
	q["e_was"] = e
	g.inp["interact"] = false
	if q["fear"] > 0.0:
		_caught(g, on, dt)
	else:
		_hero(g, m, e, press, dt)
		if q["done"] == 0.0:
			_g1(on["men"]["g1"], dt)
			_g2(on["men"]["g2"], dt)
			_watch(g, on, dt)
	g.hero.pos = m["pos"]
	var lead := Vector2.from_angle(m["face"]) * Vector2(110, 60) if m["walk"] else Vector2.ZERO
	on["at"] = (on["at"] as Vector2).lerp(m["pos"] + lead, 1.0 - exp(-dt * 3.0))
	var p := _tile(m["pos"])
	if q["has"] >= 0 and q["done"] == 0.0 and q["lift"] <= 0.0 and p.distance_to(WIDOW_AT) < 1.6:
		q["done"] = 0.01
		m["walk"] = false
		m["anim"] = "porterstand"
		m["fps"] = 0.0
		m["face"] = (_at(WIDOW_AT) - m["pos"]).angle()
		_say("hero", "Вот он.", 1.4)
	if q["done"] > 0.0:
		q["done"] += dt
		if q["done"] > 1.4:
			g.hero.torch = q["had"]
			return true
	return false


static func _hero(g, m: Dictionary, e: bool, press: bool, dt: float) -> void:
	if q["done"] > 0.0:
		return
	var p := _tile(m["pos"])
	var mv: Vector2 = g.inp["move"]
	if q["lift"] > 0.0:      # взваливает на плечо
		q["lift"] -= dt
		m["walk"] = false
		if q["lift"] <= 0.0:
			Kit.act(m, "porterstand", 0.0)
		return
	if not q["look"].is_empty():
		if mv.length() > 0.3:
			q["look"] = {}
		else:
			var l: Dictionary = q["look"]
			l["t"] += dt
			m["walk"] = false
			if l["t"] >= LOOK_T:
				q["look"] = {}
				_opened(g, m, l["i"])
			return
	var i := near_spot(p)
	if q["has"] < 0 and i >= 0 and press:
		q["look"] = {"i": i, "t": 0.0}
		q["panel"] = {}
		m["face"] = (_at(SPOTS[i]) - m["pos"]).angle()
		m["walk"] = false
		Kit.act(m, "crouch", 5.0)
		g._sfx("rustle", null, -4.0)
		return
	if near_bar(p) and e:
		q["bar_t"] += dt
		m["walk"] = false
		m["face"] = rotate_toward(m["face"], -PI / 2.0, 12.0 * dt)
		if q["has"] < 0:
			Kit.act(m, "crouch", 5.0)
		if q["bar_t"] >= BAR_T:
			q["bar"] = true
			g._sfx("thud", null, -6.0)
			_say("hero", "Засов снят. Ворота открыты.", 2.2)
		return
	q["bar_t"] = maxf(0.0, q["bar_t"] - dt * 2.0)
	var heavy: bool = q["has"] >= 0
	var was: Vector2 = m["pos"]
	Kit.walk(g, m, mv, g.inp["sneak"] and not heavy, dt, q["off"], _area(), _hard(), HEAVY if heavy else SPEED)
	if heavy:
		m["anim"] = "porter" if m["walk"] else "porterstand"
		m["fps"] = 5.0 if m["walk"] else 0.0
		if mv.length() > 0.3 and NARROW.grow(0.55).has_point(p) and (m["pos"] as Vector2).distance_to(was) < 0.4 and q["say"].is_empty():
			_say("hero", "С ковром в пролом не пролезть. Нужны ворота.", 2.4)


static func _hard() -> Array:
	var a := []
	for r: Vector2 in RACKS:
		a.append([r.x - 1.3, r.y, 6.0])
		a.append([r.x + 1.3, r.y, 6.0])
	return a


static func _opened(g, m: Dictionary, i: int) -> void:
	var pal: int = q["pal"][i]
	q["panel"] = {"pal": pal, "t": 2.2}
	if not i in q["seen"]:
		q["seen"].append(i)
	if pal != 0:
		Kit.act(m, "breathe", 5.0)
		g._sfx("rustle", null, -8.0)
		return
	q["has"] = i
	q["lift"] = 0.75
	Kit.act(m, "hoist", 8.0, true)
	g._sfx("thud", null, -8.0)


static func _walk_guard(m: Dictionary, to: Vector2, speed: float, dt: float) -> bool:
	var was: Vector2 = m["pos"]
	m["face"] = rotate_toward(m["face"], (to - was).angle(), 6.0 * dt)
	if absf(angle_difference(m["face"], (to - was).angle())) > 0.5:
		m["walk"] = false
		return false
	m["pos"] = was.move_toward(to, speed * TS * dt)
	m["walk"] = true
	m["anim"] = "stride"
	m["once"] = false
	m["gait"] = fposmod(m["gait"] + was.distance_to(m["pos"]) / 5.0, 12.0)
	return (m["pos"] as Vector2).is_equal_approx(to)


static func _g1(m: Dictionary, dt: float) -> void:
	if q["wait"] > 0.0:      # на углу стоит и водит головой
		q["wait"] -= dt
		m["walk"] = false
		m["anim"] = "breathe"
		m["fps"] = 5.0
		var on_: Vector2 = (ROUND[q["way"]] - _tile(m["pos"])) as Vector2
		m["face"] = rotate_toward(m["face"], on_.angle() + sin(q["wait"] * 3.4) * 0.8, 3.0 * dt)
		return
	if _walk_guard(m, _at(ROUND[q["way"]]), 1.5, dt):
		q["way"] = (q["way"] + 1) % ROUND.size()
		q["wait"] = 1.6


static func _g2(m: Dictionary, dt: float) -> void:
	q["turn_t"] -= dt
	if q["turn_t"] <= 0.0:
		q["turn"] = (q["turn"] + 1) % TURNS.size()
		q["turn_t"] = TURNS[q["turn"]][1]
	m["walk"] = false
	m["anim"] = "breathe"
	m["fps"] = 5.0
	m["face"] = rotate_toward(m["face"], TURNS[q["turn"]][0], 3.2 * dt)


# насколько этот сторож видит вора
static func sees(g, on: Dictionary, k: String) -> float:
	var m: Dictionary = on["men"][k]
	var p: Vector2 = on["men"]["hero"]["pos"]
	var t := _tile(p)
	if behind_rack(t) or not Rect2(35.0, 28.0, 25.0, 13.0).has_point(t):      # за вешалами и за забором не видно
		return 0.0
	var reach: float = SEE[0] * (0.7 if on["men"]["hero"]["anim"] in ["crouch", "prowl"] else 1.0)
	return Kit.seen(g, m["pos"], m["face"], [reach, SEE[1]], p, [], q["off"], true)


static func _watch(g, on: Dictionary, dt: float) -> void:
	var best := 0.0
	var who := ""
	for k: String in ["g1", "g2"]:
		var s := sees(g, on, k)
		if s > best:
			best = s
			who = k
	if best > 0.0:
		q["who"] = who
		var heavy: bool = q["has"] >= 0
		q["notice"] += dt * RATE * best * (1.5 if heavy else 1.0)
	else:
		q["notice"] = maxf(0.0, q["notice"] - dt * 0.6)
	if q["notice"] >= 1.0:
		q["notice"] = 1.0
		q["fear"] = 0.01
		q["caught"] += 1
		q["look"] = {}
		_say(who, "Ковёр! Держи его!" if q["has"] >= 0 else "Эй! Кто во дворе?!", 2.4)
		g._sfx("hurt", null, -12.0)


static func _caught(g, on: Dictionary, dt: float) -> void:
	q["fear"] += dt
	var m: Dictionary = on["men"]["hero"]
	m["walk"] = false
	var k: String = q["who"]
	if k != "":
		on["men"][k]["walk"] = false
		on["men"][k]["anim"] = "breathe"
		on["men"][k]["face"] = (m["pos"] - on["men"][k]["pos"]).angle()
	if q["fear"] < 1.5:
		return
	var had: bool = q["has"] >= 0
	q["fear"] = 0.0
	q["notice"] = 0.0
	q["has"] = -1
	q["lift"] = 0.0
	q["way"] = 1
	q["wait"] = 1.0
	q["turn"] = 0
	q["turn_t"] = TURNS[0][1]
	Kit.put(m, _at(BACK), 0.0, "breathe", 5.0)
	on["at"] = m["pos"]
	_guards(on)
	_say("hero", "Ковёр отняли и унесли на место. Ещё раз." if had else "Ушёл вовремя. Ещё раз, тише.", 2.8)
	g._sfx("rustle", null, -6.0)


# ---------- рисунок ----------

# узор на кайме: гранат, ромб или лист
static func _sign(c: CanvasItem, p: Vector2, r: float, kind: String, ink: Color, gold: Color) -> void:
	match kind:
		"pom":
			c.draw_circle(p, r, ink)
			c.draw_colored_polygon(PackedVector2Array([p + Vector2(-r * 0.7, -r * 0.6), p + Vector2(-r * 0.45, -r * 1.55), p + Vector2(0, -r * 0.95), p + Vector2(r * 0.45, -r * 1.55), p + Vector2(r * 0.7, -r * 0.6)]), ink)
			c.draw_circle(p + Vector2(-r * 0.3, -r * 0.2), r * 0.28, gold)
		"rhomb":
			c.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r * 1.2), p + Vector2(r, 0), p + Vector2(0, r * 1.2), p + Vector2(-r, 0)]), ink)
			c.draw_circle(p, r * 0.3, gold)
		"leaf":
			c.draw_set_transform(p, 0.7, Vector2(1.3, 0.6))
			c.draw_circle(Vector2.ZERO, r, ink)
			c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# развёрнутый ковёр: r — прямоугольник
static func carpet(c: CanvasItem, r: Rect2, pal: int) -> void:
	var p: Array = PALS[pal]
	var field := Color(p[0])
	var rim := Color(p[1])
	var gold := Color(p[2])
	var w := r.size.y * 0.2
	c.draw_rect(r.grow(3), Color("221017"))
	c.draw_rect(r, field)
	c.draw_rect(r.grow(-1), gold, false, 2.0)
	var inner := r.grow(-w)
	c.draw_rect(inner, gold, false, 2.0)
	# кайма: знак через равные шаги
	var light := Color("efe2c0")
	c.draw_rect(Rect2(r.position + Vector2(3, 3), Vector2(r.size.x - 6, w - 4)), light)
	c.draw_rect(Rect2(Vector2(r.position.x + 3, r.end.y - w + 1), Vector2(r.size.x - 6, w - 4)), light)
	var n := int(r.size.x / (w * 1.3))
	for i in n:
		var x := r.position.x + (i + 0.5) * r.size.x / n
		_sign(c, Vector2(x, r.position.y + w * 0.6), w * 0.3, p[3], rim, gold)
		_sign(c, Vector2(x, r.end.y - w * 0.45), w * 0.3, p[3], rim, gold)
	var mid := inner.get_center()
	var h := inner.size.y * 0.38
	for k: Array in [[1.0, rim], [0.7, gold], [0.45, field], [0.2, rim]]:
		var a: float = h * k[0]
		c.draw_colored_polygon(PackedVector2Array([mid + Vector2(0, -a), mid + Vector2(a * 1.5, 0), mid + Vector2(0, a), mid + Vector2(-a * 1.5, 0)]), k[1])
	for s: float in [-1.0, 1.0]:      # бахрома
		var x: float = r.position.x if s < 0.0 else r.end.x
		var y := r.position.y + 3.0
		while y < r.end.y - 2.0:
			c.draw_line(Vector2(x, y), Vector2(x + s * 7.0, y), gold, 1.5)
			y += 4.0


# свёрнутый ковёр: валик от a до b, торец-спираль у b
static func roll(c: CanvasItem, a: Vector2, b: Vector2, fill: Color, rim: Color, gold: Color, thick := 15.0) -> void:
	var u := (b - a).normalized()
	var v := u.orthogonal()
	if v.y > 0.0:
		v = -v
	var ink := Color("221017")
	for e: Vector2 in [a, b]:
		c.draw_circle(e, thick * 0.5 + 2.0, ink)
	c.draw_line(a, b, ink, thick + 4.0)
	c.draw_circle(a, thick * 0.5, fill.darkened(0.2))
	c.draw_line(a, b, fill, thick)
	c.draw_line(a - v * thick * 0.28, b - v * thick * 0.28, fill.darkened(0.3), thick * 0.3)
	c.draw_line(a + v * thick * 0.25, b + v * thick * 0.25, fill.lightened(0.2), 2.0)
	var len := a.distance_to(b)
	for t: float in [0.1, 0.19, 0.81, 0.9]:
		var p := a + u * len * t
		c.draw_line(p - v * thick * 0.48, p + v * thick * 0.48, rim, 3.5)
	var t2 := 0.34
	while t2 < 0.72:
		c.draw_circle(a + u * len * t2, 2.6, gold)
		t2 += 0.16
	c.draw_circle(b, thick * 0.5, fill.darkened(0.35))
	c.draw_arc(b, thick * 0.3, 0.0, TAU * 0.8, 12, gold, 1.8)
	c.draw_arc(b, thick * 0.12, PI, TAU + PI * 0.6, 8, gold, 1.5)


static func _roll_pal(c: CanvasItem, a: Vector2, b: Vector2, pal: int) -> void:
	var p: Array = PALS[pal]
	roll(c, a, b, Color(p[0]), Color(p[1]), Color(p[2]))


# вор в сценке: с ковром на плече
static func hero(g, m: Dictionary, style: String, f: int, foot: Vector2) -> void:
	var c: CanvasItem = g.world
	var i: int = q.get("has", -1)
	if i < 0 or q["done"] > 1.0:
		g._spr_rig(style, m["face"], m["anim"], f, foot)
		return
	var a: float = m["face"]
	var right := Vector2.from_angle(a + PI / 2.0)
	var u := Vector2(cos(a), sin(a) * 0.55)
	var bob := sin(float(m["gait"]) * PI / 3.0) * 1.5 if m["walk"] else 0.0
	var mid := foot + Vector2(right.x * 15.0, right.y * 4.0 - 45.0 + bob)
	if absf(u.x) < 0.45:      # к нам или от нас: валик сбоку от головы
		mid.x = foot.x + signf(right.x) * 19.0
	var from := mid - u * 36.0 + Vector2(0, -7)      # задний конец выше: валик лежит на плече
	var to := mid + u * 28.0 + Vector2(0, 4)
	if absf(u.x) < 0.45:
		from = mid - u * 46.0 + Vector2(0, -6)
		to = mid + u * 40.0 + Vector2(0, -6)
	if q["lift"] > 0.0:      # ещё поднимает
		var k := smoothstep(0.1, 0.85, 1.0 - float(q["lift"]) / 0.75)
		var floor_at := _at(SPOTS[i])
		from = (floor_at + Vector2(-32, -6)).lerp(from, k)
		to = (floor_at + Vector2(32, -6)).lerp(to, k)
	var behind := right.y < -0.3
	if behind:
		_roll_pal(c, from, to, q["pal"][i])
	g._spr_rig(style, a, m["anim"], f, foot)
	if not behind:
		_roll_pal(c, from, to, q["pal"][i])
		if q["lift"] <= 0.0 and absf(u.x) >= 0.45:
			g._spr_rig_clip(style, a, m["anim"], f, foot, foot.y - 49.0)      # голова поверх: валик за шеей, не на лице


static func draw_low(g, on: Dictionary, c: CanvasItem) -> void:
	if q.is_empty():
		return
	breach(c)
	if q["done"] > 0.0:
		return
	var hp := _tile(on["men"]["hero"]["pos"])
	if hp.x > 34.0 and hp.y > 30.0:
		for r: Vector2 in RACKS:      # здесь за коврами не видно
			Kit.ring(c, _at(r + Vector2(0, -0.45)), 44.0, q["t"])
	for k: String in ["g1", "g2"]:
		Kit.cone(g, c, on["men"][k]["pos"], on["men"][k]["face"], SEE, q["notice"] if q["who"] == k else 0.0, [], q["off"])


static func draw_thing(g, k: String, p: Vector2) -> void:
	if q.is_empty():
		return
	var c: CanvasItem = g.world
	var ink := Color("221017")
	var wood := Color("7a4a2a")
	if k.begins_with("roll"):
		var i := int(k.substr(4))
		if q["has"] == i:
			return
		g.Pix.shadow(c, p + Vector2(0, -2), 34.0, 0.45)
		roll(c, p + Vector2(-32, -9), p + Vector2(32, -9), Color("caa878"), Color("8a5a3a"), Color("ecd4a4"), 17.0)      # свёрнут изнанкой наружу
		if i in q["seen"]:      # уже смотрел: край отогнут
			var pal: Array = PALS[q["pal"][i]]
			c.draw_rect(Rect2(p.x - 17, p.y - 7, 34, 12), ink)
			c.draw_rect(Rect2(p.x - 15, p.y - 6, 30, 9), Color(pal[0]))
			c.draw_rect(Rect2(p.x - 15, p.y - 1, 30, 4), Color(pal[1]))
	elif k.begins_with("rack"):
		var i := int(k.substr(4))
		var cloth: Array = [["6a3a78", "e0b040", "f2e4bc"], ["2f6a62", "d8c49a", "e8a83c"], ["8a5a2e", "3a2a4a", "efe2c0"]][i % 3]
		g.Pix.shadow(c, p + Vector2(0, -2), 66.0, 0.4)
		for s: float in [-1.0, 1.0]:
			c.draw_rect(Rect2(p.x + s * 60.0 - 5, p.y - 100, 10, 100), ink)
			c.draw_rect(Rect2(p.x + s * 60.0 - 3, p.y - 98, 6, 96), wood)
		var sway := sin(q["t"] * 1.3 + i) * 2.0
		var r := Rect2(p.x - 55 + sway, p.y - 90, 110, 80)
		c.draw_rect(r.grow(2), ink)
		c.draw_rect(r, Color(cloth[0]))
		c.draw_rect(r.grow(-7), Color(cloth[1]), false, 3.0)
		for y in 2:
			for x in 3:
				_sign(c, r.position + Vector2(24 + x * 31, 24 + y * 30), 7.0, "rhomb", Color(cloth[2]), Color(cloth[1]))
		var fx := r.position.x + 3.0
		while fx < r.end.x - 2.0:
			c.draw_line(Vector2(fx, r.end.y), Vector2(fx, r.end.y + 7.0), Color(cloth[1]), 2.0)
			fx += 6.0
		c.draw_rect(Rect2(p.x - 66, p.y - 96, 132, 8), ink)
		c.draw_rect(Rect2(p.x - 64, p.y - 94, 128, 4), wood.lightened(0.15))
	elif k == "gate":
		var w := 68.0
		for s: float in [-1.0, 1.0]:
			var r := Rect2(p.x - w if s < 0.0 else p.x, p.y - 96, w, 96)
			if q["bar"]:      # створки распахнуты
				r = Rect2(p.x + s * w - (0.0 if s > 0.0 else 16.0), p.y - 96, 16, 96)
			c.draw_rect(r, ink)
			c.draw_rect(r.grow(-3), Color("6a3e24"))
			var x := r.position.x + 14.0
			while x < r.end.x - 4.0:
				c.draw_line(Vector2(x, r.position.y + 4), Vector2(x, r.end.y - 4), Color("52301c"), 2.0)
				x += 14.0
			for y: float in [r.position.y + 18.0, r.end.y - 22.0]:
				c.draw_rect(Rect2(r.position.x + 3, y, r.size.x - 6, 6), Color("3a3440"))
		if not q["bar"]:
			var lift: float = clampf(q["bar_t"] / BAR_T, 0.0, 1.0) * 26.0
			c.draw_rect(Rect2(p.x - w + 6, p.y - 56 - lift, w * 2 - 12, 13), ink)
			c.draw_rect(Rect2(p.x - w + 9, p.y - 54 - lift, w * 2 - 18, 8), Color("a8743e"))
	elif k == "flat" and q["done"] > 0.0:
		c.draw_set_transform(p, 0.0, Vector2(1.0, 0.62))
		carpet(c, Rect2(-66, -46, 132, 92), 0)
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# Пролом рисуется поверх запечённой стены теми же красками и кирпичом, что и сама стена
# (masonry.gd, fine.gd): стена слева и справа цела, в середине обломанный проём, за ним земля двора.
const BREACH_FROM := Vector2i(35, 25)      # левый верхний угол заплатки, плитки квартала
static var _breach: Texture2D


static func breach(c: CanvasItem) -> void:
	if _breach == null:
		_breach = ImageTexture.create_from_image(_breach_image())
	c.draw_texture_rect(_breach, Rect2(_at(Vector2(BREACH_FROM)), _breach.get_size() * 1.5), false)


static func _breach_image() -> Image:
	var p: Dictionary = Pix.PAL["bazaar"]
	var w := 6 * Fine.T
	var h := 7 * Fine.T
	var floor_im := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in 7:
		for x in 6:
			Fine.flagstones(floor_im, p, x, y)
	var im := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var mid := (HOLE.x - BREACH_FROM.x) * Fine.T
	var top := Fine.T                          # ряд 26: верх стены с улицы
	var foot := 5 * Fine.T                     # ряд 30: пол двора
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	# рваные края: каждые пару кирпичей край уходит то вглубь, то наружу
	var left := []
	var right := []
	var a := 0.0
	var b := 0.0
	for y in range(top, foot + 4):
		if (y - top) % 9 == 0:
			a = rng.randf_range(-6.0, 5.0)
			b = rng.randf_range(-5.0, 6.0)
		var flare := 7.0 * pow(absf(y - (top + foot) * 0.5) / (foot - top) * 2.0, 3.0)      # внизу и вверху шире
		left.append(int(mid - 25.0 - flare + a))
		right.append(int(mid + 25.0 + flare + b))
	var broken := Fine.tone(p["wall2"], -0.42)
	var edge := Fine.tone(p["wall1"], 0.18)
	for y in range(top, foot + 4):
		var l: int = left[y - top]
		var r: int = right[y - top]
		for x in range(l, r):
			var col := floor_im.get_pixel(x, y)
			var in_wall := y < foot
			if in_wall:      # в толще стены сумрак, у краёв гуще
				var d := mini(x - l, r - 1 - x)
				col = Fine.tone(col, -0.30 - (0.28 if d < 7 else 0.0) - (0.12 if d < 3 else 0.0))
			im.set_pixel(x, y, col)
		if y < foot:
			for k in 4:      # торец обломанной стены: тёмный, со светлым сколом снаружи
				var tone := broken if (y / 9 + k / 2) % 2 == 0 else Fine.tone(broken, 0.12)
				im.set_pixel(l - 1 - k, y, tone if k < 3 else edge)
				im.set_pixel(r + k, y, Fine.tone(tone, -0.1) if k < 3 else edge)
	# кирпичи, торчащие из краёв
	for n in 10:
		var y := top + 6 + n * 12 + rng.randi_range(-3, 3)
		if y >= foot - 6:
			break
		var side := n % 2
		var x: int = left[y - top] - 2 if side == 0 else right[y - top] - 8
		_brick(im, p, x, y, rng.randi_range(9, 13), 6, rng)
	# камни и крошка: у выхода во двор и на улице, по краям, чтобы под ногами было свободно
	for n in 30:
		var yard := n < 20
		var side := -1.0 if n % 2 == 0 else 1.0
		var x := int(mid + side * rng.randf_range(20.0, 52.0))
		var y := int(foot + rng.randf_range(1.0, 22.0)) if yard else int(top + rng.randf_range(-12.0, 4.0))
		var bw := rng.randi_range(4, 7) if n % 5 else rng.randi_range(10, 14)
		for sx in bw + 2:
			for sy in 3:
				var at := Vector2i(x + sx, y + bw / 2 + sy)
				var was := im.get_pixel(at.x, at.y)
				im.set_pixel(at.x, at.y, Color(0.04, 0.02, 0.07, maxf(was.a, 0.35)) if was.a < 0.9 else was.darkened(0.25))
		_brick(im, p, x, y, bw, maxi(3, bw * 2 / 3), rng)
	return im


static func _brick(im: Image, p: Dictionary, x: int, y: int, bw: int, bh: int, rng: RandomNumberGenerator) -> void:
	var col := Fine.tone(Color(p["wall1"]).lerp(p["wall2"], rng.randf()), rng.randf_range(-0.12, 0.08))
	var skew := rng.randi_range(-2, 2)
	for j in bh:
		var from := x + skew * j / bh
		var cut := rng.randi_range(0, 2) if j == 0 or j == bh - 1 else 0
		for i in range(cut, bw - cut):
			var at := Vector2i(from + i, y + j)
			if at.x >= 0 and at.y >= 0 and at.x < im.get_width() and at.y < im.get_height():
				im.set_pixel(at.x, at.y, Fine.tone(col, 0.2) if j == 0 else (Fine.tone(col, -0.25) if j == bh - 1 else col))


static func draw_top(g, on: Dictionary, c: CanvasItem) -> void:
	if q.is_empty():
		return
	if q["done"] == 0.0:
		for k: String in ["g1", "g2"]:
			if q["who"] == k and q["notice"] > 0.02:
				Kit.eye(g, c, on["men"][k]["pos"] + Vector2(0, -104), q["notice"])
		if q["bar_t"] > 0.0 and not q["bar"]:
			Kit.bar(c, on["men"]["hero"]["pos"] + Vector2(0, -108), q["bar_t"] / BAR_T)
		if not q["look"].is_empty():
			Kit.bar(c, on["men"]["hero"]["pos"] + Vector2(0, -108), q["look"]["t"] / LOOK_T)
	if not q["say"].is_empty():
		var who: String = q["say"]["who"]
		if on["men"].has(who):
			Kit.say(g, c, on["men"][who]["pos"] + Vector2(0, -116), q["say"]["text"], "fff3d8", 15)


static func draw_hud(g, on: Dictionary, c: CanvasItem) -> void:
	if q.is_empty() or q["done"] > 0.0:
		return
	var m: Dictionary = on["men"]["hero"]
	var p := _tile(m["pos"])
	var goal := "Найди мамин ковёр: красный, по кайме синие гранаты"
	if q["has"] >= 0:
		goal = "Вынеси ковёр к Мехри на улицу" if q["bar"] else "Сними засов на воротах: с ковром в пролом не пролезть"
	Kit.goal(c, goal, q["t"])
	var key: String = g.Opt.key_name(g.Opt.code("interact"))
	var tip := ""
	if q["fear"] <= 0.0 and q["lift"] <= 0.0 and q["look"].is_empty():
		if q["has"] < 0 and near_spot(p) >= 0:
			tip = "%s: развернуть край" % key
		elif near_bar(p):
			tip = "%s держать: снять засов" % key
		elif behind_rack(p):
			tip = "За коврами тебя не видно"
	Kit.tip(c, tip)
	if not q["panel"].is_empty():
		var pal: int = q["panel"]["pal"]
		var box := Rect2(640 - 190, 440, 380, 190)
		c.draw_rect(box.grow(3), Color("2a1118"))
		c.draw_rect(box, Color("1f4a52"))
		c.draw_rect(box.grow(-4), Color("e6b84e"), false, 1.5)
		carpet(c, Rect2(box.position.x + 70, box.position.y + 18, 240, 124), pal)
		c.draw_string(ThemeDB.fallback_font, box.position + Vector2(0, 172), PALS[pal][4], HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 19, Color("fdf4d8"))
	if q["fear"] > 0.0:
		Kit.dark(c, q["fear"])
