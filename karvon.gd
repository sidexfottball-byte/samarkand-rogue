extends RefCounted
# Побочка «караван-сарай». Караванщик Сардор просит довести трёх верблюдов от западной площади до караван-сарая.
# В переулке у третьего срезают тюк со специями: по рассыпанному идти в чужой двор, тихо взять тюк (пока хозяин смотрит
# в другую сторону, без драки и ножей), вернуть на верблюда и довести караван. Награда: раз в три дня Сардор
# привозит в лавку вора редкий товар (shop.gd _day). Сценки: stage.gd "karvon_hello" и "karvon" (здесь же задание),
# кадры вора и тюка: tools/blender/moves.py (KARVON) и tools/blender/karvon.py. Проверка: tools/karvon_test.gd
const TS := 48.0
const Pix := preload("res://pix.gd")
const Kit := preload("res://quest_kit.gd")
const Mob := preload("res://mob3d.gd")

# всё в плитках квартала. Ходить можно только по мостовой и с запасом от стен: по бокам на полверблюда, а под фасадом
# настолько, чтобы никто не шагал по дверям и окнам (проверяет karvon_test). ROAD ходят вор и караван, YARD только люди
const YARD := [Rect2(11.2, 41.45, 13.2, 2.4), Rect2(1.4, 40.5, 10.2, 6.35)]
const ROAD := [Rect2(8.6, 42.5, 15.8, 1.35), Rect2(22.4, 42.5, 2.2, 9.35), Rect2(22.8, 50.8, 12.0, 1.05), Rect2(29.7, 34.6, 4.9, 17.25)]
# верблюды ступают уже, чем ходит вор: иначе на повороте повод срезал бы угол дома
const TRACK := [Rect2(8.6, 42.5, 15.4, 1.2), Rect2(23.0, 42.5, 1.0, 9.35), Rect2(23.0, 51.1, 11.8, 0.75), Rect2(29.7, 34.6, 4.6, 17.25)]
const HERO_AT := Vector2(16.2, 43.0)
const CAMELS_AT := [Vector2(13.9, 43.0), Vector2(11.8, 43.0), Vector2(9.7, 43.0)]
const GAPS := [2.1, 4.2, 6.3]          # где идёт каждый верблюд: столько плиток пути позади вора
const ROWS := [0, 3, 1]                # цвета вьюков; у третьего оранжевый, как тюк, что срежут
const LEAD := 88.0                     # шаг с поводом
const CAMEL := 96.0                    # верблюд догоняет чуть быстрее
const CUT_Y := 43.9                    # третий верблюд свернул в переулок: режут тюк
const CUTTER_FROM := Vector2(23.2, 42.2)
# тот, кто срезал, убегает назад, прочь от вора: по переулку вверх и на западную площадь, в свой угол за фонтаном
const AWAY := [Vector2(22.9, 43.1), Vector2(11.8, 43.0), Vector2(10.8, 43.8), Vector2(10.8, 46.3), Vector2(2.2, 46.4), Vector2(2.4, 45.6)]
const STAND := Vector2(2.9, 45.6)      # подставка с тюком в чужом дворе
const MAN := Vector2(1.7, 45.0)        # где стоит тот, кто срезал
const ENTRY := Vector2(10.8, 46.0)     # если заметили: сюда, ко входу во двор
const COVER := [Rect2(8.2, 45.2, 1.6, 1.0), Rect2(4.8, 45.2, 1.6, 1.0)]      # за тюками чужих товаров не видно: перебежками от одного к другому
const HARD := [[6.5, 43.4, 62.0], [9.0, 45.3, 22.0], [5.6, 45.3, 22.0], [2.9, 45.6, 14.0]]      # первый круг — фонтан
const STUB_Y := 46.0                   # на дороге вверх первый верблюд упирается
const GOAL_Y := 35.8                   # у ворот караван-сарая
const LOOK_HOW := [7.5, 0.62]          # докуда видит хозяин двора и половина угла
const HEAR := 3.0                      # ближе этого слышит, если не красться
const TAKE := 0.9
const LOADT := 1.0
const STUB_T := 1.3
# кончик повода в ладони вора: от ног, в точках рисунка (на экране в полтора раза крупнее) по пяти сторонам
const HAND := [Vector2(-11.6, -25.6), Vector2(-14.2, -22.5), Vector2(-8.5, -19.7), Vector2(2.2, -19.0), Vector2(11.6, -20.6)]
# морда и крестец верблюда от его ног, точки экрана, по пяти сторонам
const NOSE := [Vector2(0, -44), Vector2(40, -40), Vector2(54, -52), Vector2(40, -62), Vector2(0, -66)]
const RUMP := [Vector2(0, -58), Vector2(-22, -50), Vector2(-30, -46), Vector2(-20, -36), Vector2(0, -32)]
const BALE_W := 62.0
const LAYER := {"porter": preload("res://art/karvon/porter.png"), "porterstand": preload("res://art/karvon/porterstand.png"), "hoist": preload("res://art/karvon/hoist.png")}
const STAND_ART := preload("res://art/karvon/stand.png")
const RARE := ["sobol", "ivory", "firuza", "gilam", "mini", "karakul"]

static var q := {}
static var demo_hold := false          # бот и съёмка: держать E


# ---------- когда ----------

static func done(g) -> bool:
	return g.Tale.seen(g, "karvon")


static func waiting(g) -> bool:
	return g.Tale.on(g) and not done(g) and not g.Tale.seen(g, "karvon_hello") and g.Road.open(g, "caravan")


static func active(g) -> bool:
	return g.Tale.on(g) and not done(g) and g.Tale.seen(g, "karvon_hello")


static func near_master(g) -> bool:
	if g.town == null or g._clock_hours() < 8.0 or g._clock_hours() > 19.0:
		return false
	var at: Vector2 = (g.town.cell_off("caravan") + Vector2(32, 26)) * TS
	return g.hero.pos.distance_to(at) < 8.0 * TS


# стрелка цели: к самому Сардору, а пока того нет на улице — в его двор
static func spot(g) -> Vector2:
	for e in g.enemies:
		if e.job.get("dweller", "") == "sardor" and not e.dead:
			return e.pos
	return (g.town.cell_off("caravan") + Vector2(32, 26)) * TS


static func met(g) -> void:
	g.Goals.pick = ""
	g._say("Караван: поговори с Сардором, когда будешь готов вести.", 6.0)


static func start(g) -> void:
	g.Tale.play(g, "karvon", g.hero.pos)


static func finish(g) -> void:
	g._sfx("good", null, 0.0)
	g._say("Сардор раз в три дня будет привозить в твою лавку редкий товар.", 8.0)


# раз в три дня: редкая вещь в лавку (shop.gd _day)
static func bring(g, lot: Dictionary, day: int) -> String:
	if not done(g) or day % 3 != 2 or lot["shop"]["goods"].size() >= 600:
		return ""
	var id: String = RARE[(day / 3) % RARE.size()]
	lot["shop"]["goods"].append({"id": id, "day": day, "hot": false})
	return "караванщик Сардор привёз: %s" % String(g.GOODS[id]["name"]).to_lower()


# ---------- задание ----------

static func reset() -> void:
	q = {}


static func _at(v: Vector2) -> Vector2:
	return (v + q["off"]) * TS


static func _tile(p: Vector2) -> Vector2:
	return p / TS - q["off"]


static func begin(g, on: Dictionary) -> void:
	var off: Vector2 = on["off"]
	q = {"off": off, "t": 0.0, "step": "lead", "trail": [], "arc": [], "camels": [], "walked": [0.0, 0.0, 0.0], "cut": false, "clue": [], "clue_d": 0.0,
		"watch": "away", "watch_t": 0.0, "look": 0, "take": 0.0, "caught": 0.0, "phase": "", "put": 0.0, "on_stand": false, "torn": false, "say": "", "say_t": 0.0, "love": 0.0, "stub": "", "stub_t": 0.0, "done": 0.0, "moved": 0.0, "seen": 0.0, "fails": 0}
	var men: Dictionary = on["men"]
	Kit.put(men["hero"], _at(HERO_AT), 0.0, "leadstand", 0.0)
	Kit.put(men["thief"], _at(CUTTER_FROM), PI / 2.0, "breathe", 5.0)
	men["thief"]["gone"] = true
	for i in 3:
		q["camels"].append({"pos": _at(CAMELS_AT[i]), "dir": Vector2.RIGHT, "moving": false})
	_rope_up(on)
	for i in 3:
		on["props"]["camel%d" % i] = CAMELS_AT[i]
	on["free"] = true
	on["bare"] = Rect2(_at(Vector2(18.0, 33.0)), Vector2(19.0, 20.0) * TS)      # лотки, чужие верблюды и тюки на пути убраны
	on["at"] = men["hero"]["pos"]
	on["zoom"] = 4.0 / 3.0
	on["cut"] = {}
	g.inp["interact"] = false
	g.town.stream(g, 1.0)
	g.town.ready_now(g)


# верёвка заново: путь от последнего верблюда через остальных к вору
static func _rope_up(on: Dictionary) -> void:
	var pts := [q["camels"][2]["pos"], q["camels"][1]["pos"], q["camels"][0]["pos"], on["men"]["hero"]["pos"]]
	q["trail"] = [pts[0]]
	q["arc"] = [0.0]
	for k in range(1, pts.size()):
		q["arc"].append(q["arc"][-1] + (pts[k - 1] as Vector2).distance_to(pts[k]))
		q["trail"].append(pts[k])
	q["s"] = [q["arc"][2], q["arc"][1], q["arc"][0]]


static func _rope_take(p: Vector2) -> void:
	var arc: Array = q["arc"]
	var trail: Array = q["trail"]
	var best := -1
	var near := INF
	for k in trail.size():
		if arc[k] >= q["s"][0] and (trail[k] as Vector2).distance_to(p) < near:
			near = trail[k].distance_to(p)
			best = k
	if best >= 0:
		trail.resize(best + 1)
		arc.resize(best + 1)
	_grow(p)


# ближайшее место, где пройдёт верблюд
static func _track(p: Vector2) -> Vector2:
	var t: Vector2 = _tile(p)
	var best := Vector2.ZERO
	var near := INF
	for r: Rect2 in TRACK:
		var c := Vector2(clampf(t.x, r.position.x, r.end.x), clampf(t.y, r.position.y, r.end.y))
		if c.distance_to(t) < near:
			near = c.distance_to(t)
			best = c
	return _at(best)


static func _grow(p: Vector2) -> void:
	p = _track(p)
	var last: Vector2 = q["trail"][-1]
	var d := last.distance_to(p)
	if d < 6.0 and q["trail"].size() > 1:
		return
	q["trail"].append(p)
	q["arc"].append(q["arc"][-1] + d)


static func _on_trail(s: float) -> Vector2:
	var arc: Array = q["arc"]
	for k in range(arc.size() - 1, 0, -1):
		if arc[k - 1] <= s:
			var u: float = clampf((s - arc[k - 1]) / maxf(arc[k] - arc[k - 1], 0.01), 0.0, 1.0)
			return (q["trail"][k - 1] as Vector2).lerp(q["trail"][k], u)
	return q["trail"][0]


static func _say(text: String, t := 2.6) -> void:
	q["say"] = text
	q["say_t"] = t


static func leading() -> bool:
	return q["step"] in ["lead", "cut", "stub"]


static func carrying() -> bool:
	return q["step"] == "back"


static func _e(g) -> bool:
	return demo_hold or g.Opt.down("interact")


static func tick(g, on: Dictionary, dt: float) -> bool:
	q["t"] += dt
	g.town.stream(g, dt)
	q["say_t"] = maxf(0.0, q["say_t"] - dt)
	q["love"] = maxf(0.0, q["love"] - dt)
	var men: Dictionary = on["men"]
	var m: Dictionary = men["hero"]
	if q["done"] > 0.0:
		q["done"] += dt
		_camels(on, m, dt)
		if q["done"] > 1.4:
			_final(g, on)
			return true
		return false
	if q["caught"] > 0.0:
		q["caught"] += dt
		if q["caught"] > 1.6:
			_retry(g, on)
		return false
	match q["step"]:
		"lead", "stub":
			_lead(g, on, m, dt)
		"cut":
			_cut(g, on, m, dt)
		"trail":
			_walk(g, m, dt, ROAD + YARD)
			_away(g, on, dt)
			if q["on_stand"] and _tile(m["pos"]).distance_to(STAND) < 1.5 and _e(g) and q["watch"] != "look":
				q["step"] = "take"
				q["take"] = 0.0
				g._sfx("rustle", null, -4.0)
		"take":
			_take(g, on, m, dt)
		"back":
			_carry(g, on, m, dt)
		"load":
			_load(g, on, m, dt)
		"rope":
			_walk(g, m, dt, ROAD + YARD)
			var head: Vector2 = q["camels"][0]["pos"] + q["camels"][0]["dir"] * 40.0
			if m["pos"].distance_to(head) < 64.0 and g.inp["interact"]:
				q["step"] = "lead"
				_rope_take(m["pos"])
				_say("Пошли, пошли. Теперь глаз с вас не спущу.")
				g._sfx("latch", null, -8.0)
			g.inp["interact"] = false
	if q["step"] in ["trail", "take", "back"]:
		_watch(g, on, m, dt)
	_camels(on, m, dt)
	var eye: Vector2 = m["pos"]
	if q["step"] == "cut" and q["phase"] == "look":      # услышал шум: оборачивается к хвосту каравана
		eye = m["pos"].lerp(q["camels"][2]["pos"], 0.6)
	elif q["step"] in ["trail", "take", "back"] and _tile(m["pos"]).x < 10.0:
		eye = m["pos"].lerp(_at(STAND), 0.35)
	on["at"] = (on["at"] as Vector2).lerp(eye, 1.0 - exp(-dt * 4.0))
	g.hero.pos = m["pos"]
	return false


# ---------- с поводом ----------

static func _lead(g, on: Dictionary, m: Dictionary, dt: float) -> void:
	var was: Vector2 = m["pos"]
	var mv: Vector2 = g.inp["move"]
	var c0: Dictionary = q["camels"][0]
	if mv.length() > 0.1:
		var to: Vector2 = Kit.step(g, was, mv.limit_length() * LEAD * dt, q["off"], ROAD, [])      # между своими верблюдами проходит
		# повод натянут: дальше от первого верблюда не уйти, пока тот не подошёл; назад к нему всегда можно
		var rope: float = (3.6 if q["step"] == "stub" else 2.8) * TS
		if to.distance_to(c0["pos"]) <= maxf(rope, was.distance_to(c0["pos"])):
			m["pos"] = to
		m["face"] = rotate_toward(m["face"], mv.angle(), 10.0 * dt)
	var went: float = m["pos"].distance_to(was)
	m["walk"] = went > 0.2
	if m["walk"]:
		m["anim"] = "lead"
		m["gait"] = fposmod(m["gait"] + went / 5.0, 12.0)
		q["moved"] += dt
		_grow(m["pos"])
	else:
		m["anim"] = "leadstand"
		m["t"] = fposmod(q["t"] * 2.0, 2.0)
		m["fps"] = 1.0
	var t3: Vector2 = _tile(q["camels"][2]["pos"])
	if not q["cut"] and t3.x > 22.0 and t3.x < 25.4 and t3.y >= CUT_Y:
		_cut_begin(g, on)
		return
	if q["cut"] and q["stub"] == "" and t3.x > 28.0 and _tile(c0["pos"]).y < STUB_Y:
		q["step"] = "stub"
		q["stub"] = "on"
		q["stub_t"] = 0.0
		_say("Бу-у-у! Верблюд упёрся. Подойди к морде и погладь.", 4.0)
		g._sfx("camel", null, -2.0)
	if q["step"] == "stub":
		var head: Vector2 = c0["pos"] + c0["dir"] * 40.0
		if m["pos"].distance_to(head) < 70.0 and _e(g):
			q["stub_t"] += dt
			m["anim"] = "lend"
			m["fps"] = 1.0
			m["t"] = minf(q["stub_t"] * 6.0, 5.0)
			m["walk"] = false
			m["face"] = rotate_toward(m["face"], (c0["pos"] - m["pos"]).angle(), 10.0 * dt)
			if q["stub_t"] >= STUB_T:
				q["love"] = 1.4
				q["stub"] = "gone"
				q["step"] = "lead"
				_say("Вот умница. Пошли.")
				g._sfx("good", null, -6.0)
		else:
			q["stub_t"] = maxf(0.0, q["stub_t"] - dt)
	if q["stub"] == "gone" and _tile(m["pos"]).y < GOAL_Y and q["done"] == 0.0:
		q["done"] = 0.01
		m["walk"] = false
		m["anim"] = "leadstand"
		_say("Дошли!", 2.0)


static func _camels(on: Dictionary, m: Dictionary, dt: float) -> void:
	for i in 3:
		var c: Dictionary = q["camels"][i]
		var was: Vector2 = c["pos"]
		if leading() or q["done"] > 0.0:
			var want: float = maxf(q["s"][i], q["arc"][-1] - GAPS[i] * TS)
			if q["step"] == "stub" or q["step"] == "cut":
				want = q["s"][i]
			var s: float = minf(want, q["s"][i] + CAMEL * dt)
			var at := _on_trail(s)
			if at.distance_to(m["pos"]) > 46.0 or at.distance_to(m["pos"]) > was.distance_to(m["pos"]):
				q["s"][i] = s
				c["pos"] = at
		var went: float = c["pos"].distance_to(was)
		c["moving"] = went > 0.15
		if went > 0.15:
			var d: Vector2 = (c["pos"] - was) / went
			c["dir"] = c["dir"].slerp(d, minf(1.0, dt * 6.0))
			q["walked"][i] += went
		on["props"]["camel%d" % i] = _tile(c["pos"])


# ---------- срезали тюк ----------

# где стоять у вьюка третьего верблюда: сбоку от него, но не в стене
static func _beside(c3: Vector2) -> Vector2:
	return Vector2(maxf(c3.x - 33.0, _at(Vector2(22.45, 0.0)).x), c3.y + 4.0)


# вор впереди, а тюк срезают за спиной, у последнего верблюда. Обернулся на шум — воришка уже убегает назад
static func _cut_begin(g, on: Dictionary) -> void:
	q["cut"] = true
	q["step"] = "cut"
	q["phase"] = "snatch"
	q["take"] = 0.0
	q["torn"] = true
	var th: Dictionary = on["men"]["thief"]
	th.erase("gone")
	var at := _beside(q["camels"][2]["pos"])
	Kit.put(th, at, 0.0, "hoist", 1.0)
	th["once"] = true
	_drop(at + Vector2(10, 6), 22)
	g._sfx("rope", null, 0.0)
	g._sfx("camel", null, -2.0)
	var m: Dictionary = on["men"]["hero"]
	m["walk"] = false
	m["anim"] = "leadstand"
	m["fps"] = 1.0


static func _cut(g, on: Dictionary, m: Dictionary, dt: float) -> void:
	var th: Dictionary = on["men"]["thief"]
	q["take"] += dt
	if q["phase"] == "snatch":
		th["t"] = minf(5.0, 2.0 + q["take"] * 8.0) + 0.01
		if q["take"] > 0.4:
			q["phase"] = "look"
			q["watch"] = "run"
			q["way"] = AWAY.duplicate()
			q["clue_d"] = 0.0
			g._sfx("rustle", null, 0.0)
			_say("Что там за шум?", 1.1)
		return
	_away(g, on, dt)
	m["face"] = rotate_toward(m["face"], (q["camels"][2]["pos"] - m["pos"]).angle(), 5.0 * dt)
	if q["take"] > 1.5 and q["take"] - dt <= 1.5:
		_say("Эй! Тюк срезали!", 1.6)
		g._sfx("shout", null, -6.0)
	if q["take"] > 2.6:
		q["step"] = "trail"
		_say("Специи сыплются. По следу и найду.", 4.0)


# тот, кто срезал, бежит во двор и сыплет за собой
static func _away(g, on: Dictionary, dt: float) -> void:
	if q["watch"] != "run":
		return
	var th: Dictionary = on["men"]["thief"]
	if th["to"] == null:
		if q["way"].is_empty():
			q["put"] += dt * 5.0      # ставит тюк на подставку: тот же подъём задом наперёд
			th["face"] = 0.0 if th["pos"].x < _at(STAND).x else PI
			th["anim"] = "hoist"
			th["fps"] = 1.0
			th["once"] = true
			th["t"] = clampf(5.0 - q["put"], 0.0, 5.0) + 0.01
			if q["put"] >= 5.6:
				q["on_stand"] = true
				q["watch"] = "away"
				q["watch_t"] = 0.0
				Kit.put(th, _at(MAN), PI, "breathe", 5.0)
			return
		var next: Vector2 = q["way"].pop_front()
		th["to"] = _at(next) if not q["way"].is_empty() else _at(STAND) + Vector2(-20, 0)
		th["speed"] = 285.0      # быстрее вора: не догнать
	th["anim"] = "porter"
	th["walk"] = true
	# специи сыплются из порванного угла: по следу всегда есть куда идти
	q["clue_d"] += th["speed"] * dt
	if q["clue_d"] > 24.0:
		q["clue_d"] = 0.0
		_drop(th["pos"], 9)
	if _tile(th["pos"]).distance_to(STAND) > 3.0 and fposmod(q["t"], 0.3) < dt:
		g.juice.dust(th["pos"], 2, Vector2.ZERO, 0.6)


static func _drop(at: Vector2, n: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash("%d %d" % [int(at.x), int(at.y)])
	var dots := []
	for k in n:
		dots.append([at + Vector2(r.randf_range(-12.0, 12.0), r.randf_range(-7.0, 7.0)), r.randi() % 3, r.randf_range(3.0, 4.5) if k < 4 else r.randf_range(1.5, 3.0)])
	q["clue"].append({"at": at, "dots": dots})


# ---------- в чужом дворе ----------

static func _walk(g, m: Dictionary, dt: float, area: Array) -> void:
	var was: Vector2 = m["pos"]
	var hard := HARD if _tile(was).x < 13.0 else []
	var going := Kit.walk(g, m, g.inp["move"], g.inp["sneak"], dt, q["off"], area, hard)
	if going:
		q["moved"] += dt


static func _watch(g, on: Dictionary, m: Dictionary, dt: float) -> void:
	if q["watch"] == "run":
		return
	var th: Dictionary = on["men"]["thief"]
	q["watch_t"] += dt
	var t: float = q["watch_t"]
	var near: bool = m["pos"].distance_to(th["pos"]) < HEAR * TS and m["walk"] and not g.inp["sneak"]
	match q["watch"]:
		"away":
			th["turn"] = PI
			if t > 3.8 or near:
				q["watch"] = "warn"
				q["watch_t"] = 0.0
				if near:
					_say("Кто там шуршит?", 1.2)
		"warn":
			th["turn"] = PI / 2.0 if q["look"] % 3 == 2 else PI * 0.22
			if t > 0.8:
				q["watch"] = "look"
				q["watch_t"] = 0.0
		"look":
			th["turn"] = (PI / 2.0 if q["look"] % 3 == 2 else 0.0) + 0.35 * sin(t * 1.9)
			if t > 2.4:
				q["watch"] = "away"
				q["watch_t"] = 0.0
				q["look"] += 1
				q["seen"] = 0.0
	if q["watch"] == "look":
		var v := Kit.seen(g, th["pos"], th["face"], LOOK_HOW, m["pos"], COVER, q["off"], true)
		q["seen"] = q["seen"] + dt * v * 2.4 if v > 0.0 else maxf(0.0, q["seen"] - dt)
		if q["seen"] >= 0.55:
			q["caught"] = 0.01
			q["fails"] += 1
			_say("Эй! Ты чего тут забыл?!", 1.6)
			g._sfx("shout", null, -2.0)
	else:
		q["seen"] = maxf(0.0, q["seen"] - dt)


static func _retry(g, on: Dictionary) -> void:
	q["caught"] = 0.0
	q["seen"] = 0.0
	q["step"] = "trail"
	q["take"] = 0.0
	q["on_stand"] = true
	q["watch"] = "away"
	q["watch_t"] = 0.0
	var m: Dictionary = on["men"]["hero"]
	Kit.put(m, _at(ENTRY), PI, "breathe", 5.0)
	Kit.put(on["men"]["thief"], _at(MAN), PI, "breathe", 5.0)
	on["at"] = m["pos"]
	on["dip"] = 0.5
	_say("Подкрадись, пока он смотрит в другую сторону.", 3.0)


static func _take(g, on: Dictionary, m: Dictionary, dt: float) -> void:
	var spot := _at(STAND) + Vector2(20, 0)
	m["pos"] = m["pos"].move_toward(spot, 180.0 * dt)
	m["face"] = PI
	m["walk"] = false
	if _e(g):
		q["take"] += dt
	else:
		q["take"] -= dt * 2.0
	m["anim"] = "hoist"
	m["fps"] = 1.0
	m["once"] = true
	m["t"] = clampf(q["take"] / TAKE * 5.0, 0.0, 5.0) + 0.01
	q["on_stand"] = q["take"] < 0.12
	if q["take"] >= TAKE:
		q["step"] = "back"
		_say("Есть. Тихо к верблюду.", 2.4)
		g._sfx("rustle", null, -2.0)
	elif q["take"] <= 0.0:
		q["step"] = "trail"
		q["on_stand"] = true


static func _carry(g, on: Dictionary, m: Dictionary, dt: float) -> void:
	var was: Vector2 = m["pos"]
	var hard := HARD if _tile(was).x < 13.0 else []
	var mv: Vector2 = g.inp["move"]
	if mv.length() > 0.1:
		m["pos"] = Kit.step(g, was, mv.limit_length() * (84.0 if g.inp["sneak"] else 118.0) * dt, q["off"], ROAD + YARD, hard)
		m["face"] = rotate_toward(m["face"], mv.angle(), 8.0 * dt)
	var went: float = m["pos"].distance_to(was)
	m["walk"] = went > 0.2
	m["once"] = false
	if m["walk"]:
		m["anim"] = "porter"
		m["gait"] = fposmod(m["gait"] + went / 5.0, 12.0)
		q["moved"] += dt
	else:
		m["anim"] = "porterstand"
		m["fps"] = 1.0
		m["t"] = fposmod(q["t"] * 1.6, 2.0)
	var c3: Dictionary = q["camels"][2]
	if m["pos"].distance_to(c3["pos"]) < 84.0 and g.inp["interact"]:
		q["step"] = "load"
		q["take"] = 0.0
		g._sfx("rustle", null, -4.0)
	g.inp["interact"] = false


static func _load(g, on: Dictionary, m: Dictionary, dt: float) -> void:
	var c3: Dictionary = q["camels"][2]
	var spot: Vector2 = _beside(c3["pos"])
	m["pos"] = m["pos"].move_toward(spot, 200.0 * dt)
	m["face"] = 0.0
	m["walk"] = false
	if m["pos"] == spot:
		q["take"] += dt
	m["anim"] = "hoist"
	m["fps"] = 1.0
	m["once"] = true
	m["t"] = clampf(5.0 - q["take"] / LOADT * 5.0, 0.0, 5.0) + 0.01
	if q["take"] >= LOADT:
		q["torn"] = false
		q["step"] = "rope"
		m["once"] = false
		m["anim"] = "breathe"
		m["fps"] = 5.0
		_say("Тюк на месте. Теперь возьми повод у первого.", 3.6)
		g._sfx("good", null, -4.0)


static func _final(g, on: Dictionary) -> void:
	var spots := [Vector2(40.4, 20.2), Vector2(38.2, 20.4), Vector2(36.0, 20.6)]
	for i in 3:
		q["camels"][i]["pos"] = _at(spots[i])
		q["camels"][i]["dir"] = Vector2.RIGHT
		q["camels"][i]["moving"] = false
		on["props"]["camel%d" % i] = spots[i]
	q["step"] = "final"
	on["free"] = true
	on["bare"] = Rect2(_at(Vector2(33.0, 17.0)), Vector2(15.0, 6.0) * TS)


# ---------- рисунок ----------

# тюк поверх человека (stage.gd зовёт для любого, у кого такое движение)
static func bale(c: CanvasItem, anim: String, face: float, frame: int, foot: Vector2) -> void:
	var tex: Texture2D = LAYER[anim]
	var way: Array = Pix.Thief.facing(Vector2.from_angle(face))
	var row: int = ["down", "se", "right", "ne", "up"].find(way[0])
	var n := tex.get_width() / int(BALE_W)
	var h := tex.get_height() / 5.0
	var src := Rect2(BALE_W * (frame % n), h * row, BALE_W, h)
	var box := Rect2(foot + Vector2(-BALE_W * 0.75, -h * 1.5), Vector2(BALE_W, h) * 1.5)
	if way[1]:      # отрицательная ширина отражает, левый край остаётся на месте (как в pix.gd)
		box.size.x = -box.size.x
	c.draw_texture_rect_region(tex, box, src)


static func _camel(g, i: int, p: Vector2) -> void:
	var c: CanvasItem = g.world
	var cm: Dictionary = q["camels"][i]
	var cut: bool = i == 2 and (q["torn"])
	var anim := ("walkcut1" if cut else "walkload%d" % ROWS[i]) if cm["moving"] else ("cut1" if cut else "rest%d" % ROWS[i])      # load%d снят только сбоку
	var f: int = int(q["walked"][i] / 4.6) + i * 3 if cm["moving"] else int(q["t"] * 2.6) + i      # не в ногу
	Pix.shadow(c, p + Vector2(0, -3), 34.0, 0.45)
	Mob.draw(c, "camel", anim, f, p, cm["dir"])


static func _side(dir: Vector2) -> int:
	return ["down", "se", "right", "ne", "up"].find(Pix.Thief.facing(dir)[0])


static func _anchor(table: Array, dir: Vector2) -> Vector2:
	var v: Vector2 = table[_side(dir)]
	return Vector2(-v.x, v.y) if Pix.Thief.facing(dir)[1] else v


static func _rope(c: CanvasItem, a: Vector2, b: Vector2, slack: float) -> void:
	var pts := PackedVector2Array()
	for k in 11:
		var u := k / 10.0
		pts.append(a.lerp(b, u) + Vector2(0, sin(u * PI) * slack))
	c.draw_polyline(pts, Color("2a1c1a"), 4.5)
	c.draw_polyline(pts, Color("e0bc74"), 2.0)


static func draw_thing(g, key: String, p: Vector2) -> void:
	var c: CanvasItem = g.world
	if key.begins_with("camel"):
		if q.is_empty():
			return
		var i := int(key.substr(5))
		_camel(g, i, p)
		return
	if key.begins_with("cover"):
		Pix.shadow(c, p + Vector2(0, -3), 44.0, 0.45)
		Pix.spr(c, "bales", p + Vector2(0, 12), 3, 1 if key == "cover1" else 3)
		return
	if key == "stand":
		var full: bool = not q.is_empty() and q["on_stand"]
		var w := STAND_ART.get_width() / 2.0
		var h := STAND_ART.get_height()
		Pix.shadow(c, p + Vector2(0, -2), 18.0, 0.4)
		c.draw_texture_rect_region(STAND_ART, Rect2(p + Vector2(-w * 0.75, -h * 1.5 + 7.5), Vector2(w, h) * 1.5), Rect2(0.0 if full else w, 0, w, h))


static func draw_low(g, on: Dictionary, c: CanvasItem) -> void:
	if q.is_empty():
		return
	for drop in q["clue"]:      # горстка специй: тёмная тень, яркие крупинки, изредка искра на солнце
		for d in drop["dots"]:
			var col: Color = [Color("e8421c"), Color("ffb422"), Color("b8261a")][d[1]]
			var at: Vector2 = (d[0] as Vector2).snapped(Vector2(1.5, 1.5))
			c.draw_rect(Rect2(at + Vector2(0, 1.5), Vector2(d[2], d[2] * 0.66)), Color(0.2, 0.06, 0.03, 0.6))
			c.draw_rect(Rect2(at, Vector2(d[2], d[2] * 0.66)), col)
		if fposmod(q["t"] * 0.7 + drop["at"].x * 0.013 + drop["at"].y * 0.007, 1.0) < 0.08:
			var at: Vector2 = drop["dots"][0][0]
			c.draw_rect(Rect2(at + Vector2(-3, 0), Vector2(7.5, 1.5)), Color("fff2b8"))
			c.draw_rect(Rect2(at + Vector2(0, -3), Vector2(1.5, 7.5)), Color("fff2b8"))
	if leading() or q["done"] > 0.0:
		var m: Dictionary = on["men"]["hero"]
		var tie := [m["pos"] + _anchor(HAND, Vector2.from_angle(m["face"])) * 1.5]
		for i in 3:
			var cm: Dictionary = q["camels"][i]
			var nose: Vector2 = cm["pos"] + _anchor(NOSE, cm["dir"])
			var from: Vector2 = tie[0] if i == 0 else q["camels"][i - 1]["pos"] + _anchor(RUMP, q["camels"][i - 1]["dir"])
			_rope(c, from, nose, clampf((2.6 * TS - from.distance_to(nose)) * 0.3, 3.0, 22.0))


static func draw_top(g, on: Dictionary, _c: CanvasItem) -> void:
	if q.is_empty() or q["step"] == "final":
		return
	var c: CanvasItem = g.world_top
	var m: Dictionary = on["men"]["hero"]
	var th: Dictionary = on["men"]["thief"]
	if q["step"] in ["trail", "take", "back"] and q["watch"] != "run":
		if q["watch"] == "look":
			Kit.cone(g, c, th["pos"], th["face"], LOOK_HOW, q["seen"] * 1.6, COVER, q["off"])
			Kit.eye(g, c, th["pos"] + Vector2(0, -96), clampf(q["seen"] / 0.55, 0.05, 1.0))
		elif q["watch"] == "warn":
			Kit.say(g, c, th["pos"] + Vector2(0, -92), "Хм?", "ffd45a", 18)
	var t: float = q["t"]
	if q["love"] > 0.0:      # погладили: над мордой всплывают сердечки
		var c0: Dictionary = q["camels"][0]
		var up: float = 1.4 - q["love"]
		for k in 3:
			var at: Vector2 = c0["pos"] + _anchor(NOSE, c0["dir"]) + Vector2(-18 + 18 * k + 4.0 * sin(up * 6.0 + k * 2.0), -18 - 34.0 * up - 8 * (k % 2))
			_heart(c, at, clampf(q["love"] * 2.0, 0.0, 1.0))
	match q["step"]:
		"trail":
			if q["on_stand"] and _tile(m["pos"]).distance_to(STAND) < 1.5:
				Kit.arrow(c, _at(STAND) + Vector2(0, -76), t)
		"take":
			Kit.bar(c, m["pos"] + Vector2(0, -92), q["take"] / TAKE)
		"back":
			Kit.arrow(c, q["camels"][2]["pos"] + Vector2(0, -96), t)
		"rope":
			Kit.arrow(c, q["camels"][0]["pos"] + q["camels"][0]["dir"] * 40.0 + Vector2(0, -90), t)
		"stub":
			var c0: Dictionary = q["camels"][0]
			var head: Vector2 = c0["pos"] + c0["dir"] * 40.0
			if m["pos"].distance_to(head) >= 70.0:
				Kit.arrow(c, head + Vector2(0, -92), t)
			if q["stub_t"] > 0.0:
				Kit.bar(c, m["pos"] + Vector2(0, -92), q["stub_t"] / STUB_T)
		"lead":
			if q["moved"] < 0.6:
				Kit.arrow(c, _at(Vector2(19.5, 43.0)) + Vector2(0, -40), t)


static func _heart(c: CanvasItem, p: Vector2, a: float) -> void:
	const ROWS_ := [".oo.oo.", "orrorro", "orrrrro", ".orrro.", "..oro..", "...o..."]
	for y in ROWS_.size():
		for x in 7:
			var ch: String = ROWS_[y][x]
			if ch != ".":
				c.draw_rect(Rect2(p + Vector2(x - 3.5, y - 3.0) * 2.0, Vector2(2.0, 2.0)), Color(Color("2a1118") if ch == "o" else Color("ff5a6a"), a))


static func draw_hud(g, on: Dictionary, c: CanvasItem) -> void:
	if q.is_empty() or q["step"] == "final":
		return
	Kit.dark(c, q["caught"])
	var m: Dictionary = on["men"]["hero"]
	var goals := {"lead": "Доведи верблюдов до караван-сарая", "stub": "Успокой верблюда", "cut": "Тюк срезали!", "trail": "Иди по рассыпанным специям", "take": "Тихо забирай тюк", "back": "Верни тюк на верблюда", "load": "Верни тюк на верблюда", "rope": "Возьми повод у первого верблюда"}
	if not (q["step"] == "cut" and q["phase"] == "snatch"):      # что случилось, станет ясно, когда обернётся
		Kit.goal(c, goals.get(q["step"], ""), q["t"])
	var e: String = g.Opt.key_name(g.Opt.code("interact"))
	var tip := ""
	match q["step"]:
		"lead":
			if q["moved"] < 3.0:
				tip = "Веди: верблюды идут за тобой на поводу"
		"stub":
			tip = "У морды держи %s: погладить" % e
		"trail":
			if q["on_stand"] and _tile(m["pos"]).distance_to(STAND) < 1.5:
				tip = "Держи %s: взять тюк" % e
			elif _tile(m["pos"]).x < 13.0:
				tip = "%s: красться. За тюками не видно" % g.Opt.key_name(g.Opt.code("sneak"))
		"back":
			if m["pos"].distance_to(q["camels"][2]["pos"]) < 84.0:
				tip = "%s: положить тюк на верблюда" % e
		"rope":
			if m["pos"].distance_to(q["camels"][0]["pos"] + q["camels"][0]["dir"] * 40.0) < 64.0:
				tip = "%s: взять повод" % e
	if tip != "":
		Kit.tip(c, tip)
	if q["say_t"] > 0.0:
		var p: Vector2 = (m["pos"] - g.cam_view) * g.zoom + Vector2(0, -104 * g.zoom)
		var f := ThemeDB.fallback_font
		var wide := f.get_string_size(q["say"], HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 28.0
		var x := clampf(p.x - wide / 2.0, 12.0, 1268.0 - wide)
		var y := clampf(p.y, 96.0, 590.0)
		c.draw_rect(Rect2(x, y - 24.0, wide, 34), Color(0.07, 0.05, 0.05, 0.82))
		c.draw_string(f, Vector2(x + 14.0, y), q["say"], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("fff3d8"))
