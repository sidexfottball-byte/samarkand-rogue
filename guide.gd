extends RefCounted
# Гид Аброр на Регистане: платная экскурсия пешком (четыре остановки, последняя у Биби-Ханым), карта тайников и сувениры.
# Ведёт сам: отстал — ждёт и зовёт, ушёл далеко — возвращается. За полную экскурсию горожане начинают уважать.
const TS := 48.0
const Pix := preload("res://pix.gd")
const Strangers := preload("res://strangers.gd")
const Fest := preload("res://fest.gd")
const Talk := preload("res://talk.gd")
const TOUR := 20
const MAP := 30
const HOME := Vector2(34.0, 36.0)
# место, клетка, рассказ. Даты сверены; легенда названа легендой
const STOPS := [
	["registan", Vector2(23.5, 28.0), "Перед тобой медресе Улугбека, 1417–1420 годы. Самое старое на площади. Звёзды на портале недаром: хозяин был звездочётом."],
	["registan", Vector2(40.5, 28.0), "Напротив Шердор, «украшенный львами», 1619–1636. Мастер рисовал львов, а вышли тигры с солнцами на спине. Спорят до сих пор."],
	["registan", Vector2(32.0, 25.0), "Между ними Тилля-Кори, «покрытое золотом», 1646–1660. Снаружи скромное, внутри потолок горит. Но туда ночью не ходи, договорились?"],
	["bibi", Vector2(32.0, 37.0), "А это Биби-Ханым, 1399–1404. Камень везли девяносто пять слонов. Легенда говорит, что зодчий выпросил у царицы поцелуй. А стены треснули просто от спешки."],
]
const GIFTS := {
	"tile": {"name": "Изразец с Регистана", "price": 20},
	"paper": {"name": "Свиток самаркандской бумаги", "price": 18},
	"lagan": {"name": "Расписной ляган", "price": 15},
	"whistle": {"name": "Глиняная свистулька", "price": 8},
	"astro": {"name": "Маленькая астролябия", "price": 45},
	"doll": {"name": "Кукла в атласе", "price": 12},
}

static var tour = null       # {i, wait, told}
static var took := 0         # сколько экскурсий пройдено
static var map_day := 0      # день, на который куплена карта тайников
static var own: Array = []   # купленные сувениры


static func data() -> Dictionary:
	return {"took": took, "map": map_day, "own": own}


static func restore(d) -> void:
	tour = null
	took = 0
	map_day = 0
	own = []
	if d is Dictionary:
		took = int(d.get("took", 0))
		map_day = int(d.get("map", 0))
		for k in d.get("own", []):
			if GIFTS.has(String(k)) and not String(k) in own:
				own.append(String(k))


static func fill(g, cell: String) -> void:
	if cell != "registan" or not g._is_day() or g.enemies.any(func(e): return e.job.has("guide") and not e.dead and not e.gone):
		return
	var at: Vector2 = Fest._free(g, HOME.x, HOME.y, 20.0)
	if at.x < 0.0:
		return
	var e = Strangers._man(g, "citizen", at.x, at.y, _run, {"guide": true})
	e.nm = "Гид Аброр"
	e.job["draw"] = func(gm, q): _draw(gm, q)


static func near(g) -> Dictionary:
	if Talk.on != null:
		return {}
	for e in g.enemies:
		if e.job.has("guide") and not e.dead and e.stun <= 0.0 and not e.state in ["flee", "home"] and e.pos.distance_to(g.hero.pos) < 78.0:
			if tour != null and tour["told"] < tour["i"]:
				return {}
			return {"type": "use", "label": "Поговорить: Гид Аброр", "obj": {"use": _chat, "m": e, "pos": e.pos}}
	return {}


static func _chat(g, p: Dictionary) -> void:
	var e = p["m"]
	var line := "Самарканд за один час! Ну, почти за час. Куда идём?"
	if tour != null:
		line = "Мы ещё не закончили. Держись рядом."
	elif took > 0:
		line = "Снова ты! Кто раз услышал, тот вернётся. Чем угостить?"
	Talk.open(g, e, e.nm, e.style, line, _menu(g), "glad")


static func _menu(g) -> Array:
	var out := []
	if tour == null:
		out.append({"t": "Экскурсия: Регистан и Биби-Ханым", "sub": str(TOUR), "act": func(): return _start(g)})
	else:
		out.append({"t": "Закончить экскурсию", "act": func(): return _stop()})
	if map_day != g.day_n:
		out.append({"t": "Карта тайников на сегодня", "sub": str(MAP), "act": func(): return _sell_map(g)})
	out.append({"t": "Сувениры", "act": func(): return {"line": "Всё настоящее, руками сделано. Поставишь дома на полку.", "opts": _shop(g)}})
	out.append({"t": "Уйти"})
	return out


static func _shop(g) -> Array:
	var out := []
	for k in GIFTS:
		if not k in own and out.size() < 5:
			out.append({"t": GIFTS[k]["name"], "sub": str(GIFTS[k]["price"]), "act": func(): return _sell(g, k)})
	out.append({"t": "Назад", "act": func(): return {"line": "Чем ещё угостить?", "opts": _menu(g)}})
	return out


static func _spend(g, price: int) -> bool:
	if g.hero.coins < price:
		return false
	g._pay(price)
	g._sfx("coin", null, -2.0)
	return true


static func _start(g) -> Variant:
	if not g._is_day() or g._clock_hours() > 17.5:
		return "Темнеет. Приходи с утра, на солнце изразцы красивее."
	if not _spend(g, TOUR):
		return "Экскурсия стоит %d монет. История дорогая, а я нет." % TOUR
	tour = {"i": 0, "told": -1, "call": 0.0, "far": 0.0}
	Talk.close()
	g._say("Иди за гидом: он остановится и расскажет.", 4.0)
	return ""


static func _stop() -> String:
	tour = null
	return ""


static func _sell_map(g) -> Variant:
	if not _spend(g, MAP):
		return "За такую карту %d монет, и то по дружбе." % MAP
	map_day = g.day_n
	return {"line": "Только тс-с. Крестик на карте города: там сегодня под камнем лежит чужое. Точки: сундуки, которые я сам видел.", "opts": _menu(g)}


static func _sell(g, k: String) -> Variant:
	if not _spend(g, GIFTS[k]["price"]):
		return "Не хватает монет. Подожду, вещь каменная."
	own.append(k)
	return {"line": "%s твой. Дома ищи на полке с сувенирами." % GIFTS[k]["name"], "opts": _shop(g)}


# ---------- экскурсия ----------

static func stop_at(g, i: int) -> Vector2:
	return (STOPS[i][1] + g.town.cell_off(STOPS[i][0])) * TS


static func _run(g, e, dt: float) -> void:
	if e.state in ["flee", "home"]:
		return
	if not g._is_day():
		if tour != null:
			tour = null
			g._float("Темно уже, доскажу завтра", e.pos + Vector2(-90, -110), Color("ffe8b8"))
		e.gone = true
		if e in g.enemies:
			g.folk._go_home(e, 62.0)
		return
	e.state = "cell"
	e.alert = maxf(0.0, e.alert - dt * 0.3)
	e.moving = false
	var to_h: Vector2 = g.hero.pos - e.pos
	var home: Vector2 = e.job["home"]
	if tour == null:
		if e.pos.distance_to(home) > 26.0:
			if to_h.length() > 1000.0:
				e.pos = home
			elif g._follow(e, home, 90.0, dt):
				e.moving = false
		else:
			e.face = lerp_angle(e.face, to_h.angle() if to_h.length() < 260.0 else PI / 2.0, minf(1.0, dt * 4.0))
		return
	tour["call"] -= dt
	var at := stop_at(g, tour["i"])
	if to_h.length() > 1400.0:
		tour["far"] += dt
		if tour["far"] > 12.0:
			tour = null
			g._say("Гид не дождался и вернулся на Регистан.", 4.0)
		return
	tour["far"] = 0.0
	if e.pos.distance_to(at) > 40.0:
		if to_h.length() > 330.0:
			e.face = lerp_angle(e.face, to_h.angle(), minf(1.0, dt * 6.0))
			if tour["call"] <= 0.0:
				tour["call"] = 4.0
				g._float("Сюда, не отставай!", e.pos + Vector2(-60, -110), Color("ffe8b8"))
		else:
			g._follow(e, at, 128.0, dt)
		return
	e.face = lerp_angle(e.face, to_h.angle(), minf(1.0, dt * 6.0))
	if tour["told"] < tour["i"] and to_h.length() < 200.0:
		tour["told"] = tour["i"]
		var last: bool = tour["i"] == STOPS.size() - 1
		Talk.open(g, e, e.nm, e.style, STOPS[tour["i"]][2], [{"t": "Спасибо за рассказ" if last else "Дальше", "act": func(): return _next(g)}], "glad")
	elif tour["told"] == tour["i"] and Talk.on == null:
		_next(g)         # отошёл, не дослушав: гид ведёт дальше


static func _next(g) -> String:
	if tour == null:
		return ""
	tour["i"] += 1
	if tour["i"] < STOPS.size():
		return ""
	tour = null
	took += 1
	if took == 1:
		g.streets.rep = mini(10, g.streets.rep + 1)
		g._say("Экскурсия окончена. Горожане видят, что ты любишь город: уважение +1.", 5.0)
	else:
		g._say("Экскурсия окончена.", 3.0)
	return ""


# флажок над гидом, чтобы не потерять в толпе
static func _draw(g, e) -> void:
	Strangers._draw_as(g, e, "breathe", int(e.t * 4.0) % 8)
	if e.dead or e.stun > 0.0:
		return
	var c: CanvasItem = g.world
	var at: Vector2 = e.pos + Vector2(17, -30)
	c.draw_line(at, at + Vector2(0, -64), Color("5a3418"), 3.0)
	var w: float = 3.0 * sin(g.time * 4.0)
	c.draw_colored_polygon(PackedVector2Array([at + Vector2(1, -64), at + Vector2(27, -58 + w), at + Vector2(1, -48)]), Color("1f8a96"))
	c.draw_colored_polygon(PackedVector2Array([at + Vector2(1, -60), at + Vector2(17, -57 + w * 0.7), at + Vector2(1, -53)]), Color("f2c85a"))


# ---------- карта и полка ----------

static func draw_map(g, c: CanvasItem, at: Callable) -> void:
	if map_day != g.day_n or g.town == null:
		return
	for p in g.town.props_all:
		if p["kind"] in ["chest", "keychest"] and not p["taken"]:
			var q: Vector2 = at.call(p["pos"])
			c.draw_rect(Rect2(q - Vector2(2, 2), Vector2(4, 4)), Color("a8602a"))
	if Strangers.found == g.day_n:
		return
	var s: Array = Strangers.stash_of(g.day_n)
	var m: Vector2 = at.call((s[1] + g.town.cell_off(s[0])) * TS)
	for w: float in [5.0, 2.5]:
		var ink := Color("f8e8c0") if w > 3.0 else Color("c8281e")
		c.draw_line(m + Vector2(-6, -6), m + Vector2(6, 6), ink, w)
		c.draw_line(m + Vector2(6, -6), m + Vector2(-6, 6), ink, w)


static func shelf(_g) -> Dictionary:
	return {"kind": "gifts", "pos": Vector2(706, 652), "r": 50.0, "verb": "полка с сувенирами", "info": ", ".join(own.map(func(k): return GIFTS[k]["name"].to_lower())),
		"act": func(): return true, "keep": true, "solid": Rect2(672, 636, 68, 16)}


static func draw_shelf(c: CanvasItem, p: Vector2) -> void:
	Pix.shadow(c, p + Vector2(0, -2), 38.0, 0.45)
	c.draw_rect(Rect2(p.x - 38, p.y - 78, 76, 76), Color("3a2016"))
	for y in 2:
		c.draw_rect(Rect2(p.x - 34, p.y - 74 + y * 36, 68, 32), Color("5a3420"))
		c.draw_rect(Rect2(p.x - 36, p.y - 44 + y * 36, 72, 5), Color("a8703a"))
	for i in own.size():
		gift(c, own[i], p + Vector2(-22 + (i % 3) * 22, -44 + (i / 3) * 36))


# сувенир; at — середина низа
static func gift(c: CanvasItem, k: String, at: Vector2) -> void:
	match k:
		"tile":
			c.draw_rect(Rect2(at.x - 9, at.y - 18, 18, 18), Color("12405a"))
			c.draw_rect(Rect2(at.x - 7, at.y - 16, 14, 14), Color("1f8a96"))
			for r in 4:
				c.draw_line(at + Vector2(0, -9), at + Vector2(0, -9) + Vector2.from_angle(r * PI / 2.0 + PI / 4.0) * 8.0, Color("f4ecd8"), 2.0)
			c.draw_circle(at + Vector2(0, -9), 3.0, Color("e6b84e"))
		"paper":
			c.draw_rect(Rect2(at.x - 9, at.y - 15, 18, 13), Color("f0e2bc"))
			for y in 3:
				c.draw_rect(Rect2(at.x - 6, at.y - 13 + y * 4, 12, 1), Color("7a5a3a"))
			for y: float in [-18.0, -4.0]:
				c.draw_rect(Rect2(at.x - 11, at.y + y, 22, 4), Color("8a5230"))
		"lagan":
			c.draw_circle(at + Vector2(0, -11), 11.0, Color("f4ecd8"))
			c.draw_circle(at + Vector2(0, -11), 9.0, Color("2f6fb4"))
			c.draw_circle(at + Vector2(0, -11), 5.5, Color("f4ecd8"))
			for r in 6:
				c.draw_circle(at + Vector2(0, -11) + Vector2.from_angle(r * TAU / 6.0) * 7.2, 1.3, Color("e6b84e"))
			c.draw_circle(at + Vector2(0, -11), 2.4, Color("c8322e"))
		"whistle":
			c.draw_circle(at + Vector2(-1, -6), 6.0, Color("c86a3a"))
			c.draw_circle(at + Vector2(6, -11), 3.5, Color("c86a3a"))
			c.draw_colored_polygon(PackedVector2Array([at + Vector2(-5, -8), at + Vector2(-12, -14), at + Vector2(-6, -3)]), Color("a84a2a"))
			c.draw_circle(at + Vector2(7, -12), 1.0, Color("20192c"))
			c.draw_circle(at + Vector2(-1, -6), 1.6, Color("4a1f14"))
		"astro":
			c.draw_circle(at + Vector2(0, -10), 10.0, Color("8a5a1e"))
			c.draw_circle(at + Vector2(0, -10), 8.0, Color("e6b84e"))
			c.draw_circle(at + Vector2(0, -10), 5.0, Color("b8862e"))
			c.draw_line(at + Vector2(-7, -14), at + Vector2(7, -6), Color("fff0b8"), 2.0)
			c.draw_circle(at + Vector2(0, -21), 2.0, Color("e6b84e"))
		"doll":
			c.draw_colored_polygon(PackedVector2Array([at + Vector2(-8, 0), at + Vector2(8, 0), at + Vector2(3, -13), at + Vector2(-3, -13)]), Color("c0306a"))
			for x: float in [-4.0, 0.0, 4.0]:
				c.draw_line(at + Vector2(x * 0.6, -10), at + Vector2(x, -1), Color("f2c85a"), 1.5)
			c.draw_circle(at + Vector2(0, -16), 4.0, Color("e2b189"))
			c.draw_rect(Rect2(at.x - 4, at.y - 21, 8, 3), Color("2fa87a"))
