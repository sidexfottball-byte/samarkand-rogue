extends RefCounted
# Побочка «книга смотрителя» (Гур-Эмир, днём). Тихая: в мавзолее и во дворе без драк — книгу берут уже за стенами.
#   незнакомец уносит книгу под полой. Идти следом: он останавливается и оглядывается (сначала крутит головой)
#   не виден тот, кто за деревом или телегой, за углом или идёт рядом с паломниками; близко топать тоже нельзя
#   отстал далеко или заметили — назад к прошлому месту, где он оглядывался, а не в начало
#   за стенами он садится читать: подкрасться сзади и держать E
# Награда: тайный ход из логова прямо к ремесленникам (story["hod"]: den.gd выход, places.gd люк в квартале мастеров).
# Сценка вокруг: stage.gd "kitob". Проверка: tools/kitob_test.gd
const TS := 48.0
const Kit := preload("res://quest_kit.gd")

const PATH := [Vector2(35.0, 29.6), Vector2(28.0, 29.0), Vector2(22.0, 26.5), Vector2(15.7, 26.5), Vector2(15.7, 19.0), Vector2(15.7, 15.4),
	Vector2(11.0, 13.6), Vector2(6.0, 13.6), Vector2(2.4, 13.6)]
const STOPS := [1, 3, 6]                    # на этих точках оглядывается
const BACK := [Vector2(38.0, 31.6), Vector2(32.6, 30.4), Vector2(20.6, 26.6), Vector2(14.3, 16.6)]      # откуда вор начинает заново
const HERO_AT := Vector2(38.0, 31.6)
const KEEPER_AT := Vector2(37.4, 28.6)
const AREA := [Rect2(20.4, 25.4, 23.2, 11.2), Rect2(14.4, 25.4, 6.4, 2.3), Rect2(14.4, 18.4, 2.4, 8.0), Rect2(6.4, 9.4, 11.2, 9.3), Rect2(0.5, 12.4, 6.6, 2.3)]
const BARE := Rect2(0.0, 4.0, 46.0, 34.0)
# за чем прятаться: [вид, место]
const COVERS := [["tree", Vector2(31.4, 31.0)], ["tree", Vector2(25.6, 28.2)], ["cart", Vector2(13.2, 16.4)], ["tree", Vector2(8.8, 16.0)]]
const PILGRIMS := [Vector2(34.0, 33.0), Vector2(24.0, 28.4)]      # паломники идут через двор
const SEE := [9.0, 0.7]
const WALK := 1.75              # шаг незнакомца, плиток в секунду
const TELL := 0.9               # крутит головой, прежде чем обернуться
const LOOK := 2.6
const FAR := 11.0
const FAR_T := 5.0
const NEAR := 1.9
const TUG := 1.6

static var q := {}
static var demo_hold := false      # для проверки: E зажата


static func reset() -> void:
	q = {}


static func _at(v: Vector2) -> Vector2:
	return (v + q["off"]) * TS


static func _tile(p: Vector2) -> Vector2:
	return p / TS - q["off"]


# ---------- когда доступно ----------

static func done(g) -> bool:
	return g.Tale.seen(g, "kitob")


static func waiting(g) -> bool:
	return g.Tale.on(g) and not done(g) and g.Road.open(g, "gur")


static func spot(g) -> Vector2:
	return (g.town.cell_off("gur") + KEEPER_AT) * TS


static func near_keeper(g) -> bool:
	if g.town == null or not g._is_day():
		return false
	return g.hero.pos.distance_to(spot(g)) < 8.0 * TS


static func finish(g) -> void:
	g.Goals.pick = ""
	g.story["hod"] = true
	g._say("Открыт тайный ход: в логове у выхода жми V — выйдешь прямо в квартале мастеров.", 10.0)


# вышел из тайного хода в квартале мастеров
static func arrive(g) -> void:
	if g.town == null:
		return
	g.hero.pos = (g.town.cell_off("craft") + Vector2(24.0, 40.9)) * TS
	g.cam_f = g.hero.pos - Vector2(640, 380)
	g.town.stream(g, 1.0)


# ---------- начало ----------

static func begin(g, on: Dictionary) -> void:
	q = {"off": on["off"], "t": 0.0, "i": 1, "state": "walk", "wait": 0.0, "sus": 0.0, "far": 0.0, "check": 0, "fear": 0.0, "why": "", "caught": 0,
		"tug": 0.0, "got": false, "done": 0.0, "hint": false, "say": {}, "pil": 0.0, "had": g.hero.torch}
	var men: Dictionary = on["men"]
	Kit.put(men["hero"], _at(HERO_AT), PI, "breathe", 5.0)
	Kit.put(men["man"], _at(PATH[0]), PI, "breathe", 5.0)
	_pilgrims(on, 0.0)
	for i in COVERS.size():
		on["props"]["%s%d" % [COVERS[i][0], i]] = COVERS[i][1]
	g.hero.torch = 0
	g.hero.pos = men["hero"]["pos"]
	on["free"] = true
	on["bare"] = Rect2(_at(BARE.position), BARE.size * TS)
	on["zoom"] = 4.0 / 3.0
	on["cut"] = {}
	on["at"] = men["hero"]["pos"]
	g.town.stream(g, 1.0)


static func _say(who: String, text: String, t := 2.6) -> void:
	q["say"] = {"who": who, "text": text, "t": t}


static func _hard() -> Array:
	var a := []
	for c: Array in COVERS:
		a.append([c[1].x, c[1].y, 14.0 if c[0] == "tree" else 22.0])
	return a


# ---------- паломники ----------

static func pil_mid() -> Vector2:
	var len: float = PILGRIMS[0].distance_to(PILGRIMS[1])
	return (PILGRIMS[0] as Vector2).lerp(PILGRIMS[1], clampf(q["pil"] / len, 0.0, 1.0))


static func _pilgrims(on: Dictionary, dt: float) -> void:
	var was := pil_mid()
	q["pil"] += 1.05 * dt
	var mid := pil_mid()
	var moving := mid.distance_to(was) > 0.001
	var way: float = (PILGRIMS[1] - PILGRIMS[0]).angle()
	for n in 2:
		var k := "p%d" % n
		if not on["men"].has(k):
			continue
		var m: Dictionary = on["men"][k]
		m["pos"] = _at(mid + Vector2(-0.45 + 0.9 * n, -0.25 + 0.5 * n))
		m["face"] = way if moving else (0.0 if n == 0 else PI)
		m["walk"] = moving
		m["anim"] = "stride" if moving else "breathe"
		m["fps"] = 5.0
		if moving:
			m["gait"] = fposmod(float(m.get("gait", 0.0)) + mid.distance_to(was) * TS / 5.0, 12.0)


# ---------- кто кого видит ----------

static func covered(p: Vector2) -> bool:
	for c: Array in COVERS:
		if p.distance_to(c[1]) < 1.2:
			return true
	return p.distance_to(pil_mid()) < 1.4


static func looking() -> bool:
	return q["state"] == "look"


static func sees(g, on: Dictionary) -> float:
	var m: Dictionary = on["men"]["man"]
	var p: Vector2 = on["men"]["hero"]["pos"]
	if covered(_tile(p)):
		return 0.0
	return Kit.seen(g, m["pos"], m["face"], SEE, p, [], q["off"], false)


# ---------- по ходу ----------

static func tick(g, on: Dictionary, dt: float) -> bool:
	q["t"] += dt
	g.town.stream(g, dt)
	g.clock = g.CYCLE * floorf(g.clock / g.CYCLE) + 300.0
	g.hero.torch = 0
	if not q["say"].is_empty():
		q["say"]["t"] -= dt
		if q["say"]["t"] <= 0.0:
			q["say"] = {}
	var m: Dictionary = on["men"]["hero"]
	var man: Dictionary = on["men"]["man"]
	var e: bool = demo_hold or g.Opt.down("interact") or g.inp.get("interact", false)
	g.inp["interact"] = false
	if q["fear"] > 0.0:
		_lost(on, dt)
	elif q["done"] > 0.0:
		q["done"] += dt
		_run(man, dt)
		if q["done"] > 2.2:
			g.hero.torch = q["had"]
			return true
	else:
		_hero(g, m, man, e, dt)
		if q["done"] == 0.0:
			_man(g, on, man, dt)
			_watch(g, on, dt)
	_pilgrims(on, dt)
	g.hero.pos = m["pos"]
	# в кадре и вор, и тот, за кем он идёт: разошлись по высоте — камера отъезжает; чуть выше, там полоса
	var gap: Vector2 = man["pos"] - m["pos"]
	var lean: Vector2 = (gap * 0.5).clamp(Vector2(-300, -250), Vector2(300, 250)) + Vector2(0, -36)
	on["at"] = (on["at"] as Vector2).lerp(m["pos"] + lean, 1.0 - exp(-dt * 3.0))
	var wide := clampf((absf(gap.y) / TS - 4.0) / 4.0, 0.0, 1.0) if q["done"] == 0.0 else 0.0
	on["zoom"] = lerpf(on["zoom"], 4.0 / 3.0 - 0.38 * wide, 1.0 - exp(-dt * 2.0))
	return false


static func _behind(m: Dictionary, man: Dictionary) -> bool:
	return absf(angle_difference(man["face"], (m["pos"] - man["pos"]).angle())) > 1.7


static func can_grab(on: Dictionary) -> bool:
	var m: Dictionary = on["men"]["hero"]
	var man: Dictionary = on["men"]["man"]
	return q["state"] == "read" and (m["pos"] as Vector2).distance_to(man["pos"]) < 1.35 * TS and _behind(m, man)


static func _hero(g, m: Dictionary, man: Dictionary, e: bool, dt: float) -> void:
	var on: Dictionary = g.Stage.on
	if (can_grab(on) or q["tug"] > 0.0 and q["state"] == "read") and e:
		if q["tug"] <= 0.0:
			g._sfx("rustle", null, 0.0)
			_say("man", "Эй! Отпусти!", 1.4)
		q["tug"] += dt
		m["walk"] = false
		m["face"] = (man["pos"] - m["pos"]).angle()
		Kit.act(m, "crouch", 6.0)
		man["face"] = (m["pos"] - man["pos"]).angle()
		if q["tug"] >= TUG:
			q["got"] = true
			q["done"] = 0.01
			Kit.act(m, "breathe", 5.0)
			_say("man", "Да забирай! Мне шум ни к чему.", 2.4)
			g._sfx("coins", null, -10.0)
		return
	q["tug"] = maxf(0.0, q["tug"] - dt * 2.5)
	Kit.walk(g, m, g.inp["move"], g.inp["sneak"], dt, q["off"], AREA, _hard(), 160.0)


static func _turn(man: Dictionary, to: float, speed: float, dt: float) -> void:
	man["face"] = rotate_toward(man["face"], to, speed * dt)


static func _man(g, on: Dictionary, man: Dictionary, dt: float) -> void:
	var i: int = q["i"]
	match q["state"]:
		"walk":
			var to := _at(PATH[i])
			var was: Vector2 = man["pos"]
			_turn(man, (to - was).angle(), 7.0, dt)
			man["pos"] = was.move_toward(to, WALK * TS * dt)
			man["walk"] = true
			man["anim"] = "stride"
			man["once"] = false
			man["gait"] = fposmod(man["gait"] + was.distance_to(man["pos"]) / 5.0, 12.0)
			if (man["pos"] as Vector2).is_equal_approx(to):
				man["walk"] = false
				if i == PATH.size() - 1:
					q["state"] = "read"
					Kit.act(man, "gather", 3.0)
					_say("man", "Ну-ка, что тут писали…", 3.0)
				elif i in STOPS:
					q["state"] = "tell"
					q["wait"] = TELL
					Kit.act(man, "look", 8.0, true)
				else:
					q["i"] += 1
					if q["i"] == 3 and not q["hint"]:
						q["hint"] = true
						_say("hero", "Дальше узко, спрятаться негде. Подожду, пока он оглянется.", 3.4)
		"tell":
			q["wait"] -= dt
			if q["wait"] <= 0.0:
				q["state"] = "look"
				q["wait"] = LOOK
				Kit.act(man, "breathe", 5.0)
				g._sfx("rustle", null, -10.0)
		"look":
			q["wait"] -= dt
			var back: float = (PATH[i - 1] - PATH[i]).angle()
			_turn(man, back + sin((LOOK - q["wait"]) * 2.6) * 0.55, 8.0, dt)
			if q["wait"] <= 0.0:
				q["state"] = "walk"
				q["check"] = STOPS.find(i) + 1
				q["i"] += 1
		"read":
			_turn(man, PI, 4.0, dt)


static func _watch(g, on: Dictionary, dt: float) -> void:
	var m: Dictionary = on["men"]["hero"]
	var man: Dictionary = on["men"]["man"]
	var d: float = (m["pos"] as Vector2).distance_to(man["pos"]) / TS
	var rise := 0.0
	var why := ""
	if looking() and sees(g, on) > 0.0:
		rise = 0.95
		why = "seen"
	elif q["state"] != "read" and d < NEAR and not covered(_tile(m["pos"])) and m["anim"] == "stride":
		rise = 0.8
		why = "step"
	elif q["state"] == "read" and q["tug"] <= 0.0 and d < 3.0 and (m["anim"] == "stride" or not _behind(m, man) and d < 2.4):
		rise = 1.1
		why = "step"
	if rise > 0.0:
		q["sus"] = minf(1.0, q["sus"] + rise * dt)
		q["why"] = why
	elif q["tug"] <= 0.0:
		q["sus"] = maxf(0.0, q["sus"] - dt * 0.35)
	q["far"] = q["far"] + dt if d > FAR else 0.0
	if q["sus"] >= 1.0:
		_fail("Ты за мной идёшь?!", g)
	elif q["far"] >= FAR_T:
		q["why"] = "far"
		_fail("", g)


static func _fail(cry: String, g) -> void:
	q["fear"] = 0.01
	q["caught"] += 1
	q["tug"] = 0.0
	if cry != "":
		_say("man", cry, 2.0)
		g._sfx("hurt", null, -14.0)


static func _lost(on: Dictionary, dt: float) -> void:
	q["fear"] += dt
	on["men"]["man"]["walk"] = false
	on["men"]["hero"]["walk"] = false
	if q["why"] != "far":
		on["men"]["man"]["face"] = (on["men"]["hero"]["pos"] - on["men"]["man"]["pos"]).angle()
		on["men"]["man"]["anim"] = "breathe"
	if q["fear"] < 1.6:
		return
	var k: int = q["check"]
	var i: int = 0 if k == 0 else STOPS[k - 1]
	q["fear"] = 0.0
	q["sus"] = 0.0
	q["far"] = 0.0
	q["i"] = i + 1
	q["state"] = "walk"
	if k == 0:
		q["pil"] = 0.0
	Kit.put(on["men"]["man"], _at(PATH[i]), (PATH[i + 1] - PATH[i]).angle(), "breathe", 5.0)
	Kit.put(on["men"]["hero"], _at(BACK[k]), PI, "breathe", 5.0)
	on["at"] = on["men"]["hero"]["pos"]
	_say("hero", "Отстал и потерял. Ещё раз." if q["why"] == "far" else "Заметил. Ещё раз, осторожнее.", 2.4)


static func _run(man: Dictionary, dt: float) -> void:
	if q["done"] < 0.9:
		return
	var to := _at(Vector2(-3.0, 13.6))
	var was: Vector2 = man["pos"]
	man["face"] = rotate_toward(man["face"], PI, 9.0 * dt)
	man["pos"] = was.move_toward(to, 4.5 * TS * dt)
	man["walk"] = true
	man["anim"] = "stride"
	man["once"] = false
	man["gait"] = fposmod(man["gait"] + was.distance_to(man["pos"]) / 5.0, 12.0)


# ---------- рисунок ----------

# книга в красном переплёте под мышкой
static func book(c: CanvasItem, foot: Vector2, face: float, open_ := false) -> void:
	var ink := Color("221017")
	if open_:      # раскрыта на коленях
		var at := foot + Vector2(cos(face) * 17.0, -17.0)
		c.draw_rect(Rect2(at + Vector2(-16, -8), Vector2(32, 15)), ink)
		c.draw_rect(Rect2(at + Vector2(-14, -6), Vector2(13, 11)), Color("efe2c0"))
		c.draw_rect(Rect2(at + Vector2(1, -6), Vector2(13, 11)), Color("efe2c0"))
		for y in 3:
			c.draw_line(at + Vector2(-12, -3 + y * 3), at + Vector2(-4, -3 + y * 3), Color("6a4a38"), 1.0)
			c.draw_line(at + Vector2(4, -3 + y * 3), at + Vector2(12, -3 + y * 3), Color("6a4a38"), 1.0)
		return
	var side := 1.0 if cos(face) >= 0.0 else -1.0
	var at := foot + Vector2(side * 12.0, -40.0)
	c.draw_rect(Rect2(at + Vector2(-8, -10), Vector2(17, 21)), ink)
	c.draw_rect(Rect2(at + Vector2(-6, -8), Vector2(13, 17)), Color("9a2a30"))
	c.draw_rect(Rect2(at + Vector2(-6 if side < 0.0 else 4, -8), Vector2(3, 17)), Color("efe2c0"))
	c.draw_rect(Rect2(at + Vector2(-3, -3), Vector2(7, 7)), Color("e0a83c"), false, 1.5)


static func draw_low(g, on: Dictionary, c: CanvasItem) -> void:
	if q.is_empty() or q["done"] > 0.0:
		return
	for cv: Array in COVERS:      # здесь не видно
		Kit.ring(c, _at(cv[1] + Vector2(0, 0.15)), 52.0, q["t"])
	Kit.ring(c, _at(pil_mid()), 62.0, q["t"])
	if q["state"] == "look":
		var man: Dictionary = on["men"]["man"]
		Kit.cone(g, c, man["pos"], man["face"], SEE, q["sus"], [], q["off"])


static func draw_thing(g, k: String, p: Vector2) -> void:
	if q.is_empty():
		return
	var c: CanvasItem = g.world
	var ink := Color("2a1a18")
	if k.begins_with("tree"):
		g.Pix.shadow(c, p + Vector2(0, -2), 40.0, 0.4)
		g.Pix.spr(c, "tut", p, 3)
	elif k.begins_with("cart"):      # арба с мешками
		g.Pix.shadow(c, p + Vector2(0, -2), 56.0, 0.4)
		for s: float in [-30.0, 30.0]:
			c.draw_circle(p + Vector2(s, -16), 18.0, ink)
			c.draw_circle(p + Vector2(s, -16), 15.0, Color("8a5a30"))
			for n in 6:
				c.draw_line(p + Vector2(s, -16), p + Vector2(s, -16) + Vector2.from_angle(n * TAU / 6.0) * 14.0, ink, 2.0)
			c.draw_circle(p + Vector2(s, -16), 4.0, ink)
		c.draw_rect(Rect2(p.x - 48, p.y - 46, 96, 18), ink)
		c.draw_rect(Rect2(p.x - 46, p.y - 44, 92, 14), Color("a8743e"))
		# оглобли лежат на земле
		for y: float in [-30.0, -22.0]:
			c.draw_line(p + Vector2(46, y - 6.0), p + Vector2(86, y + 18.0), ink, 6.0)
			c.draw_line(p + Vector2(46, y - 6.0), p + Vector2(85, y + 17.4), Color("8a5a30"), 3.0)
		# мешки с завязанным горлом
		for s: float in [-28.0, 24.0, -2.0]:
			_sack(c, p + Vector2(s, -44.0 - (8.0 if s == -2.0 else 0.0)), Color("c8a878") if s != 24.0 else Color("b89464"))


static func _sack(c: CanvasItem, foot: Vector2, tone: Color) -> void:
	var shape := PackedVector2Array([Vector2(-14, 0), Vector2(-17, -9), Vector2(-13, -20), Vector2(-4, -25), Vector2(-7, -32), Vector2(0, -29),
		Vector2(7, -32), Vector2(4, -25), Vector2(13, -20), Vector2(17, -9), Vector2(14, 0)])
	var at := PackedVector2Array()
	for v in shape:
		at.append(foot + v)
	c.draw_colored_polygon(at, tone)
	c.draw_line(foot + Vector2(-8, -18), foot + Vector2(-11, -4), tone.lightened(0.25), 3.0)
	c.draw_line(foot + Vector2(8, -16), foot + Vector2(12, -4), tone.darkened(0.2), 4.0)
	at.append(at[0])
	c.draw_polyline(at, Color("2a1a18"), 2.0)
	c.draw_line(foot + Vector2(-5, -25), foot + Vector2(5, -25), Color("6a3a28"), 3.0)


static func draw_top(g, on: Dictionary, c: CanvasItem) -> void:
	if q.is_empty():
		return
	var man: Dictionary = on["men"]["man"]
	if q["done"] == 0.0:
		if q["sus"] > 0.02:
			Kit.eye(g, c, man["pos"] + Vector2(0, -104), q["sus"])
		elif q["state"] == "tell":
			g._ink(c, ThemeDB.fallback_font, man["pos"] + Vector2(-10, -100 - 4.0 * absf(sin(q["t"] * 8.0))), "?", HORIZONTAL_ALIGNMENT_CENTER, 20.0, 26, Color("ffd45a"))
		if q["tug"] > 0.0:
			Kit.bar(c, on["men"]["hero"]["pos"] + Vector2(0, -108), q["tug"] / TUG)
	if not q["say"].is_empty():
		var who: String = q["say"]["who"]
		if on["men"].has(who):
			Kit.say(g, c, on["men"][who]["pos"] + Vector2(0, -116), q["say"]["text"], "fff3d8", 15)


static func draw_hud(g, on: Dictionary, c: CanvasItem) -> void:
	if q.is_empty() or q["done"] > 0.0:
		return
	var m: Dictionary = on["men"]["hero"]
	var man: Dictionary = on["men"]["man"]
	var d: float = (m["pos"] as Vector2).distance_to(man["pos"]) / TS
	Kit.goal(c, "Он читает: подкрадись сзади и забери книгу" if q["state"] == "read" else "Иди за незнакомцем, не попадись на глаза", q["t"])
	if q["state"] != "read":      # далеко ли он
		var f := ThemeDB.fallback_font
		var at := Vector2(490, 74)
		c.draw_rect(Rect2(at, Vector2(300, 12)).grow(3), Color(0.07, 0.05, 0.05, 0.85))
		c.draw_rect(Rect2(at, Vector2(NEAR / 14.0 * 300.0, 12)), Color("c8502e"))
		c.draw_rect(Rect2(at + Vector2(NEAR / 14.0 * 300.0, 0), Vector2((FAR - NEAR) / 14.0 * 300.0, 12)), Color("2f9a6a"))
		c.draw_rect(Rect2(at + Vector2(FAR / 14.0 * 300.0, 0), Vector2((14.0 - FAR) / 14.0 * 300.0, 12)), Color("c8902e"))
		var x := at.x + clampf(d / 14.0, 0.0, 1.0) * 300.0
		c.draw_colored_polygon(PackedVector2Array([Vector2(x - 7, at.y - 8), Vector2(x + 7, at.y - 8), Vector2(x, at.y + 6)]), Color("fff3d8"))
		g._ink(c, f, Vector2(490, 108), "близко" if d < NEAR else ("теряешь из виду!" if d > FAR else "в самый раз"), HORIZONTAL_ALIGNMENT_CENTER, 300.0, 16, Color("fff3d8"))
	var key: String = g.Opt.key_name(g.Opt.code("interact"))
	var tip := ""
	if q["fear"] <= 0.0:
		if can_grab(on):
			tip = "%s держать: забрать книгу" % key
		elif covered(_tile(m["pos"])):
			tip = "Здесь тебя не видно"
	Kit.tip(c, tip)
	if q["fear"] > 0.0:
		Kit.dark(c, q["fear"])
