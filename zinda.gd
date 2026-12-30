extends RefCounted
# Побочка «пропавший мальчик» (Шахи-Зинда, вечер). Святое место: без краж и драк.
#   E — позвать по имени. Голос мальчика приходит сплошными яркими волнами с той стороны, куда идти (по улочкам, а не сквозь стены),
#   а эхо из тупика — пунктирные бледные волны и обрывок «…да…». Ближе — крупнее и ярче
#   он уходит дважды: сначала оставляет лошадку, потом тюбетейку. В третий раз плачет у стены:
#   подбежишь — испугается и отбежит; подойти тихо (Shift) и позвать вполголоса
# Награда: отец даёт пчак с вязью (пока не прочитан — не бьёт); мастер Равшан читает надпись и показывает, как бить обухом.
# Сценки вокруг: stage.gd "zinda" и "pchak". Проверка: tools/zinda_test.gd
const TS := 48.0
const Kit := preload("res://quest_kit.gd")

const FATHER_AT := Vector2(31.4, 39.2)
const HERO_AT := Vector2(33.6, 39.9)
const SPOTS := [Vector2(43.6, 16.8), Vector2(5.2, 16.4), Vector2(59.2, 27.0)]      # гробница на востоке, скамья у западной стены, восточная стена
const BENCH := Vector2(5.2, 15.9)                       # скамья с тюбетейкой: у стены, в стороне от могил
const FLEE := Vector2(59.2, 35.5)                      # отбегает сюда, если напугать
const RUN_OUT := [Vector2(38.6, 16.0), Vector2(34.0, 16.0), Vector2(32.0, 10.0)]      # как выбегает из гробницы в первый раз
const ECHOES := [Vector2(19.0, 23.2), Vector2(19.0, 14.0), Vector2(45.0, 23.2), Vector2(45.0, 14.0), Vector2(5.2, 11.4), Vector2(58.8, 11.4),
	Vector2(5.2, 37.0), Vector2(58.8, 37.0), Vector2(32.0, 7.0), Vector2(12.0, 39.0), Vector2(52.0, 39.0)]
# где можно ходить (могилу матери в дальней западной гробнице не трогаем)
const AREA := [Rect2(24.4, 36.3, 15.2, 6.3), Rect2(29.4, 29.5, 5.2, 7.2), Rect2(28.4, 6.4, 7.2, 23.4),
	Rect2(25.5, 24.15, 3.3, 1.7), Rect2(25.5, 15.15, 3.3, 1.7), Rect2(35.2, 24.15, 3.3, 1.7), Rect2(35.2, 15.15, 3.3, 1.7),
	Rect2(18.4, 22.5, 7.4, 5.2), Rect2(18.4, 13.5, 7.4, 5.2), Rect2(38.2, 22.5, 7.4, 5.2), Rect2(38.2, 13.5, 7.4, 5.2),
	Rect2(15.5, 24.15, 3.2, 1.7), Rect2(15.5, 15.15, 3.2, 1.7), Rect2(45.3, 24.15, 3.2, 1.7), Rect2(45.3, 15.15, 3.2, 1.7),
	Rect2(4.4, 10.5, 11.4, 27.5), Rect2(48.2, 10.5, 11.4, 27.5), Rect2(10.2, 38.0, 14.6, 1.9), Rect2(39.3, 38.0, 14.6, 1.9)]
const HARD := {"sagana": 26.0, "lampstand": 10.0, "tut": 16.0, "barrel": 14.0}
const HIDE := ["loot", "chest", "keychest", "trade", "treat", "snack", "heart", "hatch", "letter"]      # добычу и лавки на это время не видно
const NAME := "Жасур"
const COOL := 2.6
const NOTICE_NEAR := 3.4       # подбежал так близко — пугается
const SOFT := 1.45             # отсюда можно позвать вполголоса

static var q := {}
static var demo_hold := false      # для проверки: E нажата


static func reset() -> void:
	q = {}


static func _at(v: Vector2) -> Vector2:
	return (v + q["off"]) * TS


static func _tile(p: Vector2) -> Vector2:
	return p / TS - q["off"]


# ---------- когда доступно ----------

static func done(g) -> bool:
	return g.Tale.seen(g, "zinda")


static func waiting(g) -> bool:
	return g.Tale.on(g) and not done(g) and g.Road.open(g, "shahizinda")


static func evening(g) -> bool:
	return g.clock >= g.DAY_END - 90.0 or g.clock < 20.0


static func spot(g) -> Vector2:
	return (g.town.cell_off("shahizinda") + FATHER_AT) * TS


static func near_father(g) -> bool:
	return g.town != null and evening(g) and g.hero.pos.distance_to(spot(g)) < 7.0 * TS


# пчак получен, но надпись ещё не прочитана
static func reading(g) -> bool:
	return g.Tale.on(g) and done(g) and not g.Tale.seen(g, "pchak")


static func master_spot(g) -> Vector2:
	return (g.town.cell_off("craft") + Vector2(47.0, 22.4)) * TS


static func near_master(g) -> bool:
	return g.town != null and g.hero.pos.distance_to(master_spot(g)) < 6.0 * TS


static func finish(g) -> void:
	g.Goals.pick = ""
	if not g.blades_own.has("blade_zinda"):
		g.blades_own["blade_zinda"] = {"read": false, "days": -1}
	if not ("blade_zinda" in g.hero.blades):
		g.hero.blades.append("blade_zinda")
	g._say("Пчак с вязью у тебя. Надпись прочтёт мастер Равшан в квартале мастеров.", 8.0)


static func finish_master(g) -> void:
	g.Goals.pick = ""
	if not g.blades_own.has("blade_zinda"):
		g.blades_own["blade_zinda"] = {"read": false, "days": -1}
	g.blades_own["blade_zinda"]["read"] = true
	if not ("blade_zinda" in g.hero.blades):
		g.hero.blades.append("blade_zinda")
	g.hero.blade_on = "blade_zinda"
	g.hero.holster = false
	g.blade_card = "blade_zinda"
	g.blade_card_t = 8.0


# ---------- начало ----------

static func begin(g, on: Dictionary) -> void:
	q = {"off": on["off"], "t": 0.0, "stage": 0, "state": "search", "cool": 0.0, "waves": [], "calls": 0, "say": {}, "done": 0.0, "had": g.hero.torch,
		"e_was": true, "run": [], "scared": 0, "toy": false, "cap": false, "ran": false, "hard": [], "field": {}, "field_to": Vector2.INF, "crying": 0.0}
	for p: Dictionary in g.town.props_all:
		var r: float = HARD.get(p["name"], 0.0)
		if r > 0.0:
			var t: Vector2 = p["pos"] / TS - q["off"]
			if t.x > 0.0 and t.x < 64.0 and t.y > 0.0 and t.y < 46.0:
				q["hard"].append([t.x, t.y, r])
	q["hard"].append([BENCH.x, BENCH.y, 14.0])
	var men: Dictionary = on["men"]
	Kit.put(men["hero"], _at(HERO_AT), -PI / 2.0, "breathe", 5.0)
	Kit.put(men["kid"], _at(SPOTS[0]), PI, "quake", 9.0)
	g.hero.torch = 0
	g.hero.pos = men["hero"]["pos"]
	on["free"] = true
	on["bare"] = Rect2()
	on["zoom"] = 1.2
	on["cut"] = {}
	on["at"] = men["hero"]["pos"]
	g.town.stream(g, 1.0)


static func _say(who: String, text: String, t := 2.6) -> void:
	q["say"] = {"who": who, "text": text, "t": t}


# ---------- дороги: куда идёт звук ----------

static func walkable(c: Vector2i) -> bool:
	return Kit.inside(AREA, Vector2(c) + Vector2(0.5, 0.5))


# расстояния по улочкам от клетки мальчика
static func _field(from: Vector2) -> Dictionary:
	var start := Vector2i(from)
	var out := {start: 0}
	var line := [start]
	var i := 0
	while i < line.size():
		var c: Vector2i = line[i]
		i += 1
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n := c + d
			if not out.has(n) and n.x >= 0 and n.y >= 0 and n.x < 64 and n.y < 46 and walkable(n):
				out[n] = int(out[c]) + 1
				line.append(n)
	return out


static func path_len(p: Vector2) -> int:
	return int(q["field"].get(Vector2i(p), 99))


# несколько шагов по дороге к мальчику: туда и смотрит волна
static func way_dir(p: Vector2, goal: Vector2) -> Vector2:
	var c := Vector2i(p)
	var field: Dictionary = q["field"]
	if int(field.get(c, 99)) <= 6:
		return (goal - p).normalized()
	for k in 6:
		var best := c
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
			var n := c + d
			if d.x != 0 and d.y != 0 and not (field.has(c + Vector2i(d.x, 0)) and field.has(c + Vector2i(0, d.y))):
				continue
			if field.has(n) and int(field[n]) < int(field.get(best, 99)):
				best = n
		c = best
	return (Vector2(c) + Vector2(0.5, 0.5) - p).normalized()


# эхо: из того тупика, что дальше всего в стороне от настоящей дороги
static func echo_dir(p: Vector2, true_dir: Vector2) -> Vector2:
	var list := []
	for e: Vector2 in ECHOES:
		var d := e - p
		if d.length() > 3.0 and d.length() < 26.0 and absf(true_dir.angle_to(d)) > 1.2:
			list.append(d)
	if list.is_empty():
		return -true_dir
	list.sort_custom(func(a, b): return a.length() < b.length())
	return (list[int(q["calls"]) % mini(3, list.size())] as Vector2).normalized()


static func voice_at(on: Dictionary) -> Vector2:
	return _tile(on["men"]["kid"]["pos"]) if q["stage"] == 2 else SPOTS[q["stage"]]


static func _call(g, on: Dictionary) -> void:
	var p := _tile(on["men"]["hero"]["pos"])
	var at := voice_at(on)
	q["cool"] = COOL
	q["calls"] += 1
	q["waves"].append({"k": "me", "t": 0.0, "dir": Vector2.ZERO, "s": 1.0, "text": NAME + "!"})
	if q["field_to"] != at:
		q["field"] = _field(at)
		q["field_to"] = at
	var far := path_len(p)
	var s := clampf(1.15 - (far - 4) / 46.0, 0.3, 1.0)
	var dir := way_dir(p, at)
	var word := "Дада!" if q["stage"] < 2 else ("Дада… я тут…" if far < 16 else "Дада…")
	q["waves"].append({"k": "voice", "t": -0.7 - minf(far, 40) * 0.012, "dir": dir, "s": s, "text": word, "far": far})
	q["waves"].append({"k": "echo", "t": -1.8 - minf(far, 40) * 0.012, "dir": echo_dir(p, dir), "s": s * 0.8, "text": "…да… да…"})


# ---------- по ходу ----------

static func _near(a: Vector2, b: Vector2, r: float) -> bool:
	return a.distance_to(b) < r


static func _clues(g, on: Dictionary, p: Vector2) -> void:
	if q["stage"] == 0:
		if not q["ran"] and _near(p, SPOTS[0], 5.6) and g.lvl.los(on["men"]["hero"]["pos"], on["men"]["kid"]["pos"]):
			q["ran"] = true
			q["run"] = RUN_OUT.duplicate()
			_say("kid", "Ой! Кто здесь?!", 1.8)
			q["waves"].clear()
			on["props"]["toy"] = SPOTS[0]
		elif q["ran"] and not q["toy"] and _near(p, SPOTS[0], 1.3):
			q["toy"] = true
			q["stage"] = 1
			q["waves"].clear()
			on["props"].erase("toy")
			g._sfx("coins", null, -12.0)
			_say("hero", "Деревянная лошадка. Испугался меня и убежал. Позову ещё.", 4.0)
	elif q["stage"] == 1 and not q["cap"] and _near(p, SPOTS[1], 1.3):
		q["cap"] = true
		q["stage"] = 2
		q["waves"].clear()
		on["props"].erase("cap")
		g._sfx("rustle", null, -6.0)
		_say("hero", "Тюбетейка на скамье. Ушёл дальше. Позову.", 3.4)
		Kit.put(on["men"]["kid"], _at(SPOTS[2]), 0.0, "quake", 9.0)


static func _run_boy(on: Dictionary, dt: float) -> void:
	var boy: Dictionary = on["men"]["kid"]
	if q["run"].is_empty():
		return
	var to := _at(q["run"][0])
	var was: Vector2 = boy["pos"]
	boy["face"] = (to - was).angle()
	boy["pos"] = was.move_toward(to, 5.0 * TS * dt)
	boy["walk"] = true
	boy["anim"] = "stride"
	boy["once"] = false
	boy["gait"] = fposmod(boy["gait"] + was.distance_to(boy["pos"]) / 4.0, 12.0)
	if (boy["pos"] as Vector2).is_equal_approx(to):
		q["run"].pop_front()
		if q["run"].is_empty():
			Kit.put(boy, boy["pos"], 0.0, "quake", 9.0)


static func boy_shown(on: Dictionary) -> bool:
	return q["stage"] == 2 or q["stage"] == 0 and (not q["ran"] or not q["run"].is_empty())


static func tick(g, on: Dictionary, dt: float) -> bool:
	q["t"] += dt
	g.town.stream(g, dt)
	g.clock = 735.0
	g.hero.torch = 0
	if not q["say"].is_empty():
		q["say"]["t"] -= dt
		if q["say"]["t"] <= 0.0:
			q["say"] = {}
	for w: Dictionary in q["waves"]:
		w["t"] += dt
	q["waves"] = q["waves"].filter(func(w): return w["t"] < 2.4)
	q["cool"] = maxf(0.0, q["cool"] - dt)
	var m: Dictionary = on["men"]["hero"]
	var boy: Dictionary = on["men"]["kid"]
	var e: bool = demo_hold or g.Opt.down("interact") or g.inp.get("interact", false)
	g.inp["interact"] = false
	demo_hold = false
	var pressed: bool = e and not q["e_was"]
	q["e_was"] = e
	_run_boy(on, dt)
	if boy_shown(on):
		boy.erase("gone")
	else:
		boy["gone"] = true
	if q["done"] > 0.0:
		q["done"] += dt
		if q["done"] > 2.6:
			g.hero.torch = q["had"]
			return true
	else:
		Kit.walk(g, m, g.inp["move"], g.inp["sneak"], dt, q["off"], AREA, q["hard"], 170.0)
		var p := _tile(m["pos"])
		_clues(g, on, p)
		if q["stage"] == 1 and not q["cap"]:
			on["props"]["cap"] = SPOTS[1]
		var soft := false
		if q["stage"] == 2 and q["run"].is_empty():
			var b := _tile(boy["pos"])
			var d := p.distance_to(b)
			var loud: bool = m["walk"] and m["anim"] == "stride"
			if d < NOTICE_NEAR and loud:
				q["scared"] += 1
				var to := FLEE if _near(b, SPOTS[2], 1.0) else SPOTS[2]
				q["run"] = [to]
				q["waves"].clear()
				_say("kid", "Не подходи!", 1.8)
				_say_later("Он пугается. Подойду тихо, не бегом.")
			elif d < SOFT:
				soft = true
				boy["face"] = (m["pos"] - boy["pos"]).angle()
		if pressed:
			if soft:
				q["done"] = 0.01
				q["waves"].clear()
				m["walk"] = false
				Kit.act(m, "crouch", 6.0)
				m["face"] = (boy["pos"] - m["pos"]).angle()
				_say("hero", "Тише, Жасур. Меня прислал твой отец.", 2.6)
				Kit.act(boy, "breathe", 5.0)
			elif q["cool"] <= 0.0:
				_call(g, on)
				m["walk"] = false
	g.hero.pos = m["pos"]
	q["crying"] += dt
	var lead := Vector2.ZERO
	if q["stage"] == 2 and m["pos"].distance_to(boy["pos"]) < 7.0 * TS:
		lead = (boy["pos"] - m["pos"]) * 0.35
	on["at"] = (on["at"] as Vector2).lerp(m["pos"] + lead, 1.0 - exp(-dt * 3.5))
	if not q.get("later", "").is_empty() and q["say"].is_empty():
		_say("hero", q["later"], 3.0)
		q["later"] = ""
	return false


static func _say_later(text: String) -> void:
	q["later"] = text


# ---------- рисунок ----------

static func draw_low(g, on: Dictionary, c: CanvasItem) -> void:
	if q.is_empty():
		return
	var t: float = q["t"]
	for w: Dictionary in q["waves"]:      # круги по мостовой: от того, кто кричит
		if w["t"] < 0.0:
			continue
		var u: float = w["t"] / 1.3
		if w["k"] == "me" and u < 1.0:
			_rings(c, on["men"]["hero"]["pos"], u, Color(1.0, 0.95, 0.75), 150.0)
		elif w["k"] == "voice" and u < 1.4 and boy_shown(on) and on["men"]["kid"]["pos"].distance_to(on["men"]["hero"]["pos"]) < 7.5 * TS:
			_rings(c, on["men"]["kid"]["pos"], fposmod(u, 1.0), Color(1.0, 0.82, 0.3), 120.0)


static func _rings(c: CanvasItem, o: Vector2, u: float, col: Color, reach: float) -> void:
	c.draw_set_transform(o, 0.0, Vector2(1.0, 0.66))
	for k in 3:
		var v := u - k * 0.16
		if v > 0.0 and v < 1.0:
			c.draw_arc(Vector2.ZERO, 14.0 + reach * v, 0.0, TAU, 48, Color(0.1, 0.06, 0.05, 0.45 * (1.0 - v)), 7.0)
			c.draw_arc(Vector2.ZERO, 14.0 + reach * v, 0.0, TAU, 48, Color(col, 0.95 * (1.0 - v)), 3.5)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func draw_thing(g, k: String, p: Vector2) -> void:
	if q.is_empty():
		return
	var c: CanvasItem = g.world
	var ink := Color("2a1a18")
	if k == "toy":      # деревянная лошадка на колёсиках
		var y := 2.0 * sin(q["t"] * 3.0)
		g.Pix.shadow(c, p, 20.0, 0.35)
		for s: float in [-9.0, 9.0]:
			c.draw_circle(p + Vector2(s, -4), 5.0, ink)
			c.draw_circle(p + Vector2(s, -4), 3.0, Color("7a4a28"))
		for part: Array in [[Vector2(-13, -9), Vector2(12, -9), Vector2(12, -17), Vector2(-10, -17), Vector2(-16, -12)],
				[Vector2(5, -16), Vector2(11, -27), Vector2(16, -28), Vector2(22, -22), Vector2(20, -19), Vector2(15, -21), Vector2(13, -16)]]:
			var shape := PackedVector2Array()
			for v: Vector2 in part:
				shape.append(p + v)
			c.draw_colored_polygon(shape, Color("c8823c"))
			shape.append(shape[0])
			c.draw_polyline(shape, ink, 2.0)
		c.draw_line(p + Vector2(10, -24), p + Vector2(6, -16), Color("b8392b"), 3.0)      # грива
		c.draw_circle(p + Vector2(16, -21), 1.6, ink)
		Kit.arrow(c, p + Vector2(0, -44), q["t"])
	elif k == "cap":      # тюбетейка на скамье у стены
		var b := p + (BENCH - SPOTS[1]) * TS
		g.Pix.shadow(c, b + Vector2(0, -2), 34.0, 0.4)
		for s: float in [-24.0, 18.0]:
			c.draw_rect(Rect2(b.x + s, b.y - 18, 7, 18), ink)
			c.draw_rect(Rect2(b.x + s + 1.5, b.y - 17, 4, 16), Color("6e4628"))
		c.draw_rect(Rect2(b.x - 30, b.y - 25, 60, 10), ink)
		c.draw_rect(Rect2(b.x - 28.5, b.y - 23.5, 57, 7), Color("9a6a3c"))
		c.draw_line(Vector2(b.x - 27, b.y - 22.5), Vector2(b.x + 27, b.y - 22.5), Color("c89c6a"), 2.0)
		var at := b + Vector2(0, -28)
		var cap := PackedVector2Array([Vector2(-11, 3), Vector2(-9, -5), Vector2(-3, -9), Vector2(3, -9), Vector2(9, -5), Vector2(11, 3)])
		for i in cap.size():
			cap[i] += at
		c.draw_colored_polygon(cap, Color("23303c"))
		c.draw_line(at + Vector2(-10, 1), at + Vector2(10, 1), Color("f4f0e0"), 2.0)
		for s: float in [-5.0, 0.0, 5.0]:
			c.draw_circle(at + Vector2(s, -3), 1.6, Color("f4f0e0"))
		cap.append(cap[0])
		c.draw_polyline(cap, ink, 1.6)
		Kit.arrow(c, b + Vector2(0, -52), q["t"])


static func draw_top(g, on: Dictionary, c: CanvasItem) -> void:
	if q.is_empty():
		return
	var hp: Vector2 = on["men"]["hero"]["pos"]
	var boy: Dictionary = on["men"]["kid"]
	if q["stage"] == 2 and boy_shown(on) and q["run"].is_empty() and q["done"] == 0.0:      # плачет
		var at: Vector2 = boy["pos"] + Vector2(0, -52)
		for n in 2:
			var u: float = fposmod(q["crying"] * 1.1 + n * 0.5, 1.0)
			c.draw_circle(at + Vector2(-7 + 14 * n, u * 16.0), 2.2, Color(0.6, 0.85, 1.0, 1.0 - u))
	var view := Rect2(g.cam, Vector2(1280, 720) / g.zoom).grow_individual(-90, -130, -90, -90)
	for w: Dictionary in q["waves"]:
		if w["t"] < 0.0:
			continue
		var a: float = clampf(w["t"] * 5.0, 0.0, 1.0) * clampf((2.4 - w["t"]) * 2.0, 0.0, 1.0)
		if w["k"] == "me":
			if w["t"] < 1.2:
				Kit.caption(c, hp + Vector2(0, -112), w["text"], Color(1.0, 0.96, 0.8, a), 17)
			continue
		var dir: Vector2 = w["dir"]
		var s: float = w["s"]
		var voice: bool = w["k"] == "voice"
		var seen: bool = voice and boy_shown(on) and boy["pos"].distance_to(hp) < 7.5 * TS
		if seen:
			Kit.caption(c, boy["pos"] + Vector2(0, -92), w["text"], Color(1.0, 0.86, 0.42, a), int(14 + 8 * s))
			continue
		var mid := hp + Vector2(0, -40)
		var src := (mid + Vector2(dir.x * 270.0, dir.y * 170.0)).clamp(view.position, view.end)
		var col := Color(1.0, 0.8, 0.28) if voice else Color(0.66, 0.74, 0.9)
		var back := (-dir).angle()
		for k in 3:      # волны катятся от источника к вору
			var v: float = fposmod(w["t"] * 0.9 + k / 3.0, 1.0)
			var r := 26.0 + 92.0 * v
			var fade := a * (1.0 - v * 0.55) * (0.55 + 0.45 * s if voice else 0.85)
			var spread := 0.75 if voice else 0.68
			if voice:
				c.draw_arc(src, r, back - spread, back + spread, 28, Color(0.1, 0.05, 0.02, 0.65 * fade), 9.0 + 9.0 * s)
				c.draw_arc(src, r, back - spread, back + spread, 28, Color(col, fade), 4.0 + 7.0 * s)
			else:      # эхо: пунктиром
				for seg in 5:
					var from := back - spread + seg * spread * 0.42
					c.draw_arc(src, r, from, from + spread * 0.22, 6, Color(0.06, 0.05, 0.1, 0.65 * fade), 10.0)
					c.draw_arc(src, r, from, from + spread * 0.22, 6, Color(col, fade), 5.0)
		var at := src.clamp(view.position, view.end)
		if voice:
			Kit.caption(c, at, w["text"], Color(1.0, 0.86, 0.42, a), int(15 + 11 * s))
		else:
			Kit.caption(c, at, w["text"], Color(0.84, 0.89, 1.0, a), 15)
	if not q["say"].is_empty():
		var who: String = q["say"]["who"]
		if on["men"].has(who) and (who != "kid" or boy_shown(on)):
			Kit.say(g, c, on["men"][who]["pos"] + Vector2(0, -108), q["say"]["text"], "fff3d8", 15)


# вечерние сумерки: сверху ещё тёплый закат, снизу синие тени
static func dusk(c: CanvasItem) -> void:
	var top := Color(0.85, 0.35, 0.05, 0.34)
	var mid := Color(0.55, 0.18, 0.14, 0.28)
	var low := Color(0.10, 0.05, 0.24, 0.40)
	c.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(1280, 0), Vector2(1280, 360), Vector2(0, 360)]), PackedColorArray([top, top, mid, mid]))
	c.draw_polygon(PackedVector2Array([Vector2(0, 360), Vector2(1280, 360), Vector2(1280, 720), Vector2(0, 720)]), PackedColorArray([mid, mid, low, low]))


static func draw_hud(g, on: Dictionary, c: CanvasItem) -> void:
	if q.is_empty():
		return
	dusk(c)
	if q["done"] > 0.0:
		return
	var goal := "Найди Жасура: зови и слушай, откуда ответ"
	if q["stage"] == 0 and q["ran"] and not q["toy"]:
		goal = "Он убежал. Загляни, где он сидел"
	elif q["stage"] == 2 and boy_shown(on) and on["men"]["kid"]["pos"].distance_to(on["men"]["hero"]["pos"]) < 8.0 * TS:
		goal = "Подойди тихо, не напугай"
	Kit.goal(c, goal, q["t"])
	# что значат волны
	if q["stage"] == 0 and not q["ran"]:
		var f := ThemeDB.fallback_font
		var at := Vector2(440, 78)
		c.draw_rect(Rect2(at, Vector2(400, 30)), Color(0.07, 0.05, 0.05, 0.78))
		c.draw_arc(at + Vector2(14, 15), 12.0, -0.8, 0.8, 12, Color(1.0, 0.8, 0.28), 5.0)
		c.draw_string(f, at + Vector2(34, 21), "голос: сплошные", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1.0, 0.86, 0.42))
		for seg in 3:
			c.draw_arc(at + Vector2(216, 15), 12.0, -0.8 + seg * 0.6, -0.5 + seg * 0.6, 4, Color(0.66, 0.74, 0.9), 4.0)
		c.draw_string(f, at + Vector2(238, 21), "эхо: пунктир", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.76, 0.82, 0.94))
	var key: String = g.Opt.key_name(g.Opt.code("interact"))
	var m: Dictionary = on["men"]["hero"]
	var tip := "%s позвать" % key
	if q["stage"] == 2 and q["run"].is_empty():
		var d: float = m["pos"].distance_to(on["men"]["kid"]["pos"]) / TS
		if d < SOFT:
			tip = "%s позвать вполголоса" % key
		elif d < 6.0:
			tip = "%s красться" % g.Opt.key_name(g.Opt.code("sneak"))
	Kit.tip(c, tip)


# крупно: пчак с вязью по клинку, когда его дают и читают
# вязь на клинке: не настоящая надпись, а узор в манере арабского письма. Каждый штрих — кривая из четырёх точек,
# толщина зависит от наклона, как от косого пера
const VYAZ := [
	[393, -11, 391, -6, 389, 1, 390, 7],                                            # высокий штрих
	[381, 4, 381, -3, 370, -2, 372, 4], [372, 4, 374, 9, 381, 8, 381, 4], [372, 4, 368, 11, 358, 12, 354, 5],
	[354, 5, 352, 1, 351, -2, 349, -3], [349, -3, 349, 3, 346, 6, 342, 5], [342, 5, 340, 2, 340, -1, 338, -3], [338, -3, 338, 4, 334, 7, 329, 5],
	[329, 5, 316, 10, 298, 10, 284, 4],                                             # длинная растяжка
	[308, -11, 305, -5, 303, 1, 304, 8], [308, -11, 312, -9, 313, -7, 311, -5],
	[284, 4, 280, 0, 280, -4, 283, -6], [283, -6, 276, -6, 274, 3, 278, 6],
	[272, -2, 274, 13, 248, 14, 246, 0],                                            # чаша
	[262, -11, 260, -6, 258, -2, 258, 3],
	[240, 1, 240, -6, 229, -4, 232, 2], [232, 2, 234, 6, 240, 5, 240, 1], [240, 1, 240, 8, 233, 11, 226, 11],
	[234, -12, 228, -9, 222, -6, 216, -5], [216, -5, 224, -2, 224, 2, 218, 4], [222, 3, 214, 9, 204, 9, 200, -1]]
const NUQTA := [Vector2(367, -8), Vector2(346, -9), Vector2(341, -10), Vector2(318, -3), Vector2(261, 9), Vector2(293, -3), Vector2(249, -8), Vector2(212, -11)]


static func _vyaz(c: CanvasItem, o: Vector2, col: Color) -> void:
	for s: Array in VYAZ:
		var p0 := Vector2(s[0], s[1])
		var p1 := Vector2(s[2], s[3])
		var p2 := Vector2(s[4], s[5])
		var p3 := Vector2(s[6], s[7])
		var was := p0
		for i in range(1, 13):
			var at := p0.bezier_interpolate(p1, p2, p3, i / 12.0)
			var thick: float = 1.1 + 2.2 * absf(sin((at - was).angle() + PI / 4.0))
			c.draw_line(o + was, o + at, col, thick)
			c.draw_circle(o + at, thick * 0.5, col)
			was = at
	for d: Vector2 in NUQTA:      # точки ромбиками
		c.draw_colored_polygon(PackedVector2Array([o + d + Vector2(-2.6, 0), o + d + Vector2(0, -2.6), o + d + Vector2(2.6, 0), o + d + Vector2(0, 2.6)]), col)


static func draw_close(g, c: CanvasItem, a: float, t: float) -> void:
	var ink := Color(0.13, 0.08, 0.09, a)
	c.draw_rect(Rect2(0, 0, 1280, 720), Color(0.03, 0.02, 0.05, 0.55 * a))
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.09, 0.12, 0.17, 0.96 * a)
	back.border_color = Color(0.82, 0.66, 0.32, a)
	back.set_border_width_all(3)
	back.set_corner_radius_all(12)
	var box := Rect2(440, 108 - 20.0 * (1.0 - a), 720, 268)      # правее портрета говорящего
	c.draw_style_box(back, box)
	var o := box.position + Vector2(96, 132)      # начало рукояти
	# рукоять из рога с латунными заклёпками
	var grip := PackedVector2Array([o + Vector2(0, -10), o + Vector2(14, -30), o + Vector2(150, -24), o + Vector2(150, 26), o + Vector2(60, 24), o + Vector2(20, 36), o + Vector2(-4, 22)])
	c.draw_colored_polygon(grip, Color(0.90, 0.82, 0.62, a))
	c.draw_colored_polygon(PackedVector2Array([o + Vector2(-2, 6), o + Vector2(150, 8), o + Vector2(150, 26), o + Vector2(60, 24), o + Vector2(20, 36), o + Vector2(-4, 22)]), Color(0.72, 0.60, 0.42, a))
	grip.append(grip[0])
	c.draw_polyline(grip, ink, 4.0)
	for x: float in [34.0, 72.0, 110.0]:
		c.draw_circle(o + Vector2(x, -2), 7.0, ink)
		c.draw_circle(o + Vector2(x, -2), 5.0, Color(0.86, 0.66, 0.28, a))
	c.draw_rect(Rect2(o + Vector2(148, -30), Vector2(20, 60)), Color(0.86, 0.66, 0.28, a))
	c.draw_rect(Rect2(o + Vector2(148, -30), Vector2(20, 60)), ink, false, 4.0)
	# клинок пчака: прямой обух, широкое брюшко, остриё чуть вверх
	var blade := PackedVector2Array([o + Vector2(168, -24), o + Vector2(420, -28), o + Vector2(516, -36), o + Vector2(486, -4), o + Vector2(430, 22), o + Vector2(340, 34), o + Vector2(240, 30), o + Vector2(168, 22)])
	c.draw_colored_polygon(blade, Color(0.80, 0.85, 0.90, a))
	c.draw_colored_polygon(PackedVector2Array([o + Vector2(168, 10), o + Vector2(340, 20), o + Vector2(440, 8), o + Vector2(486, -4), o + Vector2(430, 22), o + Vector2(340, 34), o + Vector2(240, 30), o + Vector2(168, 22)]), Color(0.95, 0.97, 1.0, a))
	c.draw_line(o + Vector2(170, -18), o + Vector2(440, -22), Color(0.55, 0.62, 0.70, a), 3.0)
	blade.append(blade[0])
	c.draw_polyline(blade, ink, 4.0)
	# вязь в вытянутой рамке ровно вдоль клинка: тёмное поле, золотая кромка и насечка
	var frame := PackedVector2Array([o + Vector2(184, 1), o + Vector2(196, -9), o + Vector2(208, -14), o + Vector2(398, -14), o + Vector2(410, -9), o + Vector2(424, 1),
		o + Vector2(410, 11), o + Vector2(398, 16), o + Vector2(208, 16), o + Vector2(196, 11)])
	c.draw_colored_polygon(frame, Color(0.16, 0.22, 0.33, a))
	frame.append(frame[0])
	c.draw_polyline(frame, Color(0.86, 0.66, 0.28, a), 2.5)
	_vyaz(c, o + Vector2(1.5, 1.8), Color(0.03, 0.03, 0.07, a))
	_vyaz(c, o, Color(0.99, 0.83, 0.42, a))
	for x: float in [174.0, 434.0]:      # ромбики по концам
		var m := o + Vector2(x, 1)
		c.draw_colored_polygon(PackedVector2Array([m + Vector2(-6, 0), m + Vector2(0, -6), m + Vector2(6, 0), m + Vector2(0, 6)]), Color(0.86, 0.66, 0.28, a))
	var shine := fposmod(t * 0.5, 1.6)      # блик бежит по клинку
	if shine < 1.0:
		var at := o + Vector2(190 + 270.0 * shine, -22)
		c.draw_line(at, at + Vector2(-16, 40), Color(1, 1, 1, 0.55 * a * sin(shine * PI)), 7.0)
	var f := ThemeDB.fallback_font
	c.draw_string(f, box.position + Vector2(0, 44), "Пчак с вязью", HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 26, Color(0.95, 0.85, 0.55, a))
	c.draw_string(f, box.position + Vector2(0, 240), "подарок отца Жасура", HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 16, Color(0.8, 0.82, 0.9, a * 0.8))
