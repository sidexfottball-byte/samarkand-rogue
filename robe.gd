extends RefCounted
# Чужой халат с бельевой верёвки. Верёвки натянуты по дворам, на каждой сохнет один халат: стащил и сразу надел.
# Стража в нём вора не узнаёт, пока он не подойдёт вплотную: ни ночью, ни в розыске, ни по плакату. Погоня, которая
# не видела, как он переоделся, проскочит мимо. Узнали хоть раз — халат сброшен, нужна другая верёвка.
# Чем отличается от прочего: простая одежда (plain.gd) своя, годится только в своих местах и не помогает в розыске;
# форма стражи пускает в закрытые места, но к лицу в ней присматриваются; платок (mask.gd) бережёт имя в квартале.
# Не обманет: того, кто видел переодевание, собаку, разбойника, стражу в чужом дворе и того, при ком вор крадёт или дерётся.
# Хозяин халата узнаёт свою вещь издали и зовёт стражу.
const Art := preload("res://robe_art.gd")
const TS := 48.0
const CLOSE := 84.0           # вплотную лицо видно
const OWNER := 210.0          # с такого расстояния хозяин узнаёт свой халат
const STARE := 1.1            # столько он всматривается
const PLACES := ["home", "mahalla", "slums", "village", "craft", "bazaar", "caravan", "rich"]
const PER := 2
const NAMES := {"linered": "полосатый халат", "lineblue": "стёганый халат", "linegold": "халат из адраса"}
static var on := ""           # что на своём воре
static var knows: Array = []  # кто видел, как он переоделся
static var theirs := ""       # что на друге
static var they_know: Array = []
static var owner = null
static var stare := 0.0


static func fresh() -> void:
	on = ""
	knows = []
	theirs = ""
	they_know = []
	owner = null
	stare = 0.0


# халат на том воре, чей сейчас ход (свой или друг на его месте)
static func now(g) -> String:
	if g.net.swapped:
		return g.dress.on if Art.INKS.has(g.dress.on) else ""
	return on


# ---------- верёвки по дворам ----------

static func _spots(g, town, c: Dictionary) -> Array:
	var sub = c["sub"]
	var base := Vector2i(c["base"])
	var out := []
	for y in range(3, sub.H - 2):
		for x in range(3, sub.W - 3):
			if sub.is_floor(x, y - 3) and sub.is_floor(x, y - 4):
				continue                    # верёвка во дворе у дома, не посреди площади
			var ok := true
			for dy in range(-2, 2):
				for dx in range(-3, 4):
					if not sub.is_floor(x + dx, y + dy) or town.astar.is_point_solid(base + Vector2i(x + dx, y + dy)):
						ok = false
						break
				if not ok:
					break
			if ok and not town.closed.has(town.room_name_at(x + base.x, y + base.y)):
				out.append(Vector2(base + Vector2i(x, y)) * TS + Vector2(24, 34))
	return out


# зовётся последним, когда место уже расставлено: верёвка ищет пустой угол. У двоих по сети углы совпадут
static func fill(g, town, c: Dictionary) -> void:
	if not c["id"] in PLACES:
		return
	var free := _spots(g, town, c)
	free.sort_custom(func(a, b): return hash([a, c["n"], 7]) < hash([b, c["n"], 7]))
	var picks := []
	for at: Vector2 in free:
		if picks.size() >= PER:
			break
		if picks.any(func(q): return q.distance_to(at) < 620.0):
			continue
		if g.props.any(func(p): return absf(p["pos"].x - at.x) < 150.0 and p["pos"].y > at.y - 100.0 and p["pos"].y < at.y + 130.0):
			continue
		if g.enemies.any(func(e): return not g._is_civ(e) and (e.pos.distance_to(at) < 130.0 or e.wps.any(func(w): return absf(w.x - at.x) < 130.0 and absf(w.y - at.y) < 60.0))):      # прохожие у двоих разные, на них не смотрим
			continue
		picks.append(at)
	for at: Vector2 in picks:
		var id: String = Art.INKS.keys()[(picks.find(at) + int(c["n"])) % Art.INKS.size()]
		var p := hang(g, at, id)
		p["wear"] = "r%d %d" % [roundi(at.x), roundi(at.y)]
		p["day"] = g.day_n
		if g.Ropes.worn(g, p["wear"]) > 0:      # сегодня уже снял: завтра сохнет новый
			p["taken"] = true
		if g._clock_is_day():
			var e = g._civ("citizen", ["citizen", "elder"][int(at.x / TS) % 2], at + Vector2(130, 60))
			e.cyc = 14.0 + int(at.y) % 9
			e.face = PI / 2.0
			p["owner"] = e


static func draw_line(g, c: CanvasItem, p: Dictionary) -> void:
	var at: Vector2 = p["pos"]
	for x: float in [-87.0, 87.0]:
		g.Pix.shadow(c, at + Vector2(x, -1), 12.0, 0.4)
	g.Pix.shadow(c, at + Vector2(0, 0), 60.0, 0.16)
	if p["taken"] and p["tug"] < -1.0:      # сняли: верёвку подбросило
		p["tug"] = g.time
	var jolt: float = clampf(1.0 - (g.time - p["tug"]) / 0.9, 0.0, 1.0) if p["taken"] else 0.0
	var slack: float = 5.0 if not p["taken"] else roundf(2.0 + 5.0 * jolt * sin((g.time - p["tug"]) * 22.0))
	if g.hero.steal != null and is_same(g.hero.steal.get("obj"), p):
		slack = 5.0 + roundf(1.5 + 1.5 * sin(g.time * 18.0))
	var f := int(g.time * 7.0 + at.x) % Art.FRAMES
	var d: Vector2 = g.hero.pos - at
	Art.put(c, Art.line(p["ink"], not p["taken"], f, slack), at, Color(1, 1, 1, 0.55 if absf(d.x) < 80.0 and d.y < 0.0 and d.y > -84.0 else 1.0))


# ---------- надел и сбросил ----------

static func take(g, p: Dictionary) -> void:
	if g.worn["body"] == "uniform":
		g._say("Поверх формы халат не налезет.", 3.0)
		return
	p["taken"] = true
	p["mine_t"] = g.time
	if p.has("wear"):
		g.Ropes.wears(g, p["wear"], int(p["day"]), 1)
	if on != "":
		_drop(g, on, g.hero.pos + Vector2(40, 4))
	on = p["ink"]
	owner = p.get("owner")
	stare = 0.0
	knows = _watchers(g)
	g._sfx("rustle", null, 2.0)
	g.fx.ring(g.hero.pos + Vector2(0, -34), 10.0, 46.0, Color("ffe6b8"), 0.25, 4.0)
	var chased: bool = knows.any(func(e): return e.state == "chase")
	g._float("Чужой %s" % NAMES[on], g.hero.pos + Vector2(-80, -110), Color("cfe8ff"))
	g._say("Погоня видела, как ты переоделся. Сначала уйди с глаз." if chased else "В чужом халате стража тебя не узнает. Только близко не подпускай.", 4.5)


# верёвка с халатом: столбы и бельё
static func hang(g, at: Vector2, id: String) -> Dictionary:
	var t: Vector2 = at / TS - g.build_off
	var p: Dictionary = g._prop("line", t.x, t.y, [[Vector2(-87, -4), 7.0], [Vector2(87, -4), 7.0]], false, "robe", {"label": NAMES[id], "time": 0.9, "ink": id, "tug": -9.0})
	p["draw"] = func(cv, q): draw_line(g, cv, q)
	return p


static func _watchers(g) -> Array:
	return g.enemies.filter(func(e): return not e.dead and not e.gang and not g._is_civ(e) and e.stun <= 0.0 and g._vision(e) > 0.0)


static func _drop(g, id: String, at: Vector2) -> void:
	var p: Dictionary = g._prop("robe_heap", 0.0, 0.0, [], false, "deco", {"pos": at, "born": g.time, "from": g.hero.pos + Vector2(0, -50)})
	p["draw"] = func(c, q):
		var k: float = clampf((g.time - q["born"]) / 0.35, 0.0, 1.0)
		var h := sin(k * PI) * 46.0 + (1.0 - k) * 40.0
		if k >= 1.0:
			g.Pix.shadow(c, q["pos"] + Vector2(0, -4), 24.0, 0.3)
		Art.put(c, Art.heap(id), q["pos"] + Vector2(0, -h))


# сняли разом с другом: халат один, и он у хозяина города
static func lost(g, p: Dictionary) -> void:
	if on != p.get("ink", "") or g.time - float(p.get("mine_t", -99.0)) > 3.0:
		return
	on = ""
	knows = []
	owner = null
	g._say("%s снял этот халат раньше тебя." % g.net.friend_name, 3.0)


# надел форму: халат долой, две личины разом не носят
static func shed(g) -> void:
	if on == "":
		return
	_drop(g, on, g.hero.pos + Vector2(40, 4))
	on = ""
	knows = []
	owner = null


# узнали: халат долой
static func spot(g) -> void:
	if on == "" or g.net.swapped:
		return
	var id := on
	on = ""
	knows = []
	owner = null
	_drop(g, id, g.hero.pos + Vector2.from_angle(g.hero.face + PI) * 42.0)
	g._sfx("rustle", null, 1.0)
	g._float("Халат узнали!", g.hero.pos + Vector2(-60, -118), Color("ff9a6a"))
	g._say("В этом халате тебя узнали, ты его сбросил. На другой верёвке сохнет другой.", 4.0)


# ---------- кто не узнаёт ----------

static func fooled(g, e) -> bool:
	if now(g) == "" or g.houses.on or g.town == null or e.gang or e.type == "hound":
		return false
	if e in (they_know if g.net.swapped else knows) or g._crime_now() or g._trespass():
		return false
	return e.pos.distance_to(g.hero.pos) > CLOSE


static func tick(g, dt: float) -> void:
	_friend(g)
	if on == "" or g.houses.on or g.hero.dead:
		return
	for e in g.enemies:
		if e.dead or e.gang or e.far or g._is_civ(e) or e.state != "chase":
			continue
		if e.pos.distance_to(g.hero.pos) <= CLOSE and g._vision(e) > 0.0:
			spot(g)
			return
	_host(g, dt)


# хозяин увидел на воре свой халат
static func _host(g, dt: float) -> void:
	var e = owner
	if e == null or not is_instance_valid(e) or e.dead or e.gone or not e in g.enemies or e.stun > 0.0 or e.state == "flee":
		return
	var to: Vector2 = g.hero.pos - e.pos
	if to.length() > OWNER or g._angle_diff(e.face, to.angle()) > 1.0 or g._hero_hidden() or not g._los(e.pos, g.hero.pos):
		stare = maxf(0.0, stare - dt)
		return
	if stare == 0.0:
		g._float("Постой-ка…", e.pos + Vector2(-50, -100), Color("ffd08a"))
	stare += dt
	if stare < STARE:
		return
	e.face = to.angle()
	g._float("Это же мой халат!", e.pos + Vector2(-80, -104), Color("ff6a5a"))
	g._sfx("thief", e.pos, 0.0)
	g._alarm(g.hero.pos, 9.0)
	g.streets.report_crime(g)
	spot(g)      # стражи рядом могло и не быть


# друг по сети переоделся или сбросил халат
static func _friend(g) -> void:
	var id := ""
	if g.net.seen_by(g):
		id = String(g.net.ghost_at.get("dress", ""))
		id = id if Art.INKS.has(id) else ""
	elif g.net.there:
		return
	if id == theirs:
		return
	if theirs != "" and g.net.seen_by(g):
		g.net.as_ghost(g, func(): _drop(g, theirs, g.hero.pos + Vector2.from_angle(g.hero.face + PI) * 42.0))
	theirs = id
	they_know = []
	if id != "":
		var got := []
		g.net.as_ghost(g, func(): got.append_array(_watchers(g)))
		they_know = got
		g._sfx("rustle", g.net.ghost.pos, 0.0)
