extends RefCounted
# Праздники города. В году 20 дней (seasons.gd), три праздника приходят на третий день весны, лета и осени, от рассвета до рассвета:
# Навруз на Регистане (сумаляк, перетягивание каната), Хайит в махалле (в гости с угощением, вор не крадёт),
# праздник урожая на Базаре (дыни, виноград, купцы платят щедрее). Стража на площади празднует и видит хуже.
const TS := 48.0
const Pix := preload("res://pix.gd")
const Strangers := preload("res://strangers.gd")
const Places := preload("res://places.gd")
const Seasons := preload("res://seasons.gd")
const DAYS := ["navruz", "hayit", "harvest", ""]      # по временам года
const THIRD := 1              # праздник на второй день весны, лета и осени
# at — середина праздника в клетках своего места
const LIST := {
	"navruz": {"name": "Навруз", "place": "registan", "at": Vector2(32.0, 29.0), "eve": "Завтра Навруз: на Регистане сварят сумаляк.",
		"news": "Навруз! На Регистане сумаляк и перетягивание каната."},
	"hayit": {"name": "Хайит", "place": "mahalla", "at": Vector2(33.0, 23.0), "eve": "Завтра Хайит: махалля ждёт гостей.",
		"news": "Хайит! Сегодня ходят в гости. Возьми в махалле поднос и раздай угощение."},
	"harvest": {"name": "Праздник урожая", "place": "bazaar", "at": Vector2(34.5, 33.0), "eve": "Завтра праздник урожая на Базаре.",
		"news": "Праздник урожая! На Базаре дыни горой, а купцы платят щедро."},
}
const REACH := 760.0         # докуда слышен праздник
const DIM := 0.6             # стража празднует: видит вполглаза
const LAST := 0.82           # гуляют до поздней ночи
const RICH := 1.5            # урожай: во столько дороже берут добычу
const TREATS := 5            # пиал на подносе Хайита
const THANKS := 0.2          # на столько меньше награда за голову, если раздал всё
const PRIZE := 25            # выиграл канат
const PULL := 0.075          # сила одного рывка
const TEAM := 0.40           # как тянет другая команда, долей в секунду

static var off := false      # в проверках праздников нет, кроме своей
static var force := ""       # --fest=navruz: праздник прямо сейчас
static var done := {}        # что уже сделано в этот праздник
static var done_day := 0
static var treats := 0       # сколько пиал осталось на подносе
static var luck_day := 0     # день, когда попался камешек
static var tug = null        # канат: {x, t, say}
static var by := false
static var look := 0.0
static var told := 0


static func of_day(day: int) -> String:
	var q: Array = Seasons._at(day)
	return DAYS[q[0]] if q[1] == THIRD else ""


static func today(g) -> String:
	if off or g.Chapter.calm(g):      # пока идёт обучение, праздников нет
		return ""
	return force if force != "" else of_day(g.day_n)


static func title(g) -> String:
	var id := today(g)
	return "" if id == "" else String(LIST[id]["name"])


static func on(g) -> bool:
	return today(g) != "" and g.clock < g.CYCLE * LAST


static func data() -> Dictionary:
	return {"done": done, "day": done_day, "treats": treats, "luck": luck_day, "told": told}


static func restore(d) -> void:
	done = {}
	done_day = 0
	treats = 0
	luck_day = 0
	told = 0
	tug = null
	if d is Dictionary:
		if d.get("done") is Dictionary:
			done = d["done"]
		done_day = int(d.get("day", 0))
		treats = int(d.get("treats", 0))
		luck_day = int(d.get("luck", 0))
		told = int(d.get("told", 0))


static func _once(g, what: String) -> bool:
	if done_day != g.day_n:
		done = {}
		done_day = g.day_n
	if done.has(what):
		return false
	done[what] = true
	return true


static func _was(g, what: String) -> bool:
	return done_day == g.day_n and done.has(what)


static func center(g) -> Vector2:
	var id := today(g)
	if id == "" or g.town == null:
		return Vector2(-9999, -9999)
	var off_: Vector2 = g.town.cell_off(LIST[id]["place"])
	return (LIST[id]["at"] + off_) * TS


# ---------- что меняет праздник ----------

static func dim(g, at: Vector2) -> float:
	return DIM if today(g) != "" and on(g) and at.distance_to(center(g)) < REACH else 1.0


static func rich(g) -> float:
	return RICH if today(g) == "harvest" and on(g) else 1.0


# камешек из сумаляка: весь день замки и карманы легче
static func luck(g) -> float:
	return 0.75 if luck_day == g.day_n and luck_day > 0 else 1.0


# вор крадёт в Хайит: махалля такого не прощает
static func guilt(g) -> float:
	if today(g) != "hayit":
		return 1.0
	if _once(g, "sin"):
		g.streets.rep = maxi(-10, g.streets.rep - 1)
		g._say("Сегодня Хайит. В такой день не крадут: люди запомнят.", 4.0)
	return 2.0


# ---------- расстановка ----------

# ближайшее к x, y свободное место: пол, ни вещей, ни людей рядом
static func _free(g, x: float, y: float, room := 44.0, wide := 0.0) -> Vector2:
	var want: Vector2 = (Vector2(x, y) + g.build_off) * TS
	for r in (16 if wide > 0.0 else 9):
		for k in maxi(1, r * 8):
			var p := want + Vector2.from_angle(k * TAU / maxi(1, r * 8)) * r * 36.0
			var t: Vector2i = g.lvl.tile_of(p)
			var ok: bool = g.lvl.is_floor(t.x, t.y) and g.lvl.is_floor(t.x - 1, t.y) and g.lvl.is_floor(t.x + 1, t.y) and g.lvl.is_floor(t.x, t.y - 1)
			if ok and wide > 0.0:      # место во всю ширину каната
				for s in 9:
					var u: Vector2i = g.lvl.tile_of(p + Vector2(-wide + s * wide / 4.0, 0))
					ok = ok and g.lvl.is_floor(u.x, u.y)
				ok = ok and not g.props.any(func(q): return absf(q["pos"].x - p.x) < wide + 24.0 and q["pos"].y > p.y - 40.0 and q["pos"].y < p.y + 60.0)
				ok = ok and not g.enemies.any(func(e): return (e.job.has("run") or e.type == "merchant") and absf(e.pos.x - p.x) < wide + 16.0 and absf(e.pos.y - p.y) < 34.0)
			for q in g.props:
				if ok and not q.get("gone", false) and q["pos"].distance_to(p) < room + 26.0:
					ok = false
			for e in g.enemies:
				if ok and e.pos.distance_to(p) < 40.0 and (e.job.has("run") or e.type == "merchant"):
					ok = false
			if ok:
				return p / TS - g.build_off
	return Vector2(-1, -1)


static func fill(g, c: Dictionary) -> void:
	var id := today(g)
	if id == "" or LIST[id]["place"] != c["id"] or g.clock > g.CYCLE * LAST:
		return
	var from: int = g.props.size()
	match id:
		"navruz":
			_navruz(g)
		"hayit":
			_hayit(g)
		"harvest":
			_harvest(g)
	for k in range(from, g.props.size()):
		g.props[k]["fest"] = true
	if g._is_day():
		for k in 6:      # народ пришёл на праздник
			var at := _free(g, LIST[id]["at"].x - 9.0 + k * 3.6, LIST[id]["at"].y + (4.0 if k % 2 else -4.6), 8.0)
			if at.x >= 0.0:
				var e = g._civ("citizen", ["citizen", "trader_w", "citizen2", "citizen_w", "elder", "girl"][k], (at + g.build_off) * TS)
				e.cyc = 1.0 + k


static func _thing(g, name: String, x: float, y: float, label: String, what: Callable, r: float, art: Callable, wide := 0.0) -> Dictionary:
	var at := _free(g, x, y, r + 14.0, wide)
	if at.x < 0.0:
		return {}
	var p := Places._use(g, name, at.x, at.y, g._circ(r) if r > 0.0 else [], label, what)
	p["draw"] = art
	return p


static func _dancer(g, style: String, x: float, y: float, step: String) -> void:
	var at := _free(g, x, y, 10.0)
	if at.x < 0.0:
		return
	var e = Strangers._man(g, style, at.x, at.y, _dance, {"way": step, "seed": randf() * 9.0})
	e.job.erase("day")
	e.job["fest"] = true
	e.job["draw"] = func(gm, q): _draw_dancer(gm, q)


static func _navruz(g) -> void:
	var a: Vector2 = LIST["navruz"]["at"]
	var pot := _thing(g, "sumalak", a.x - 6.5, a.y - 1.5, "Отведать сумаляк", _taste, 34.0, func(c, p): _draw_pot(g, c, p))
	if not pot.is_empty():
		var x: float = pot["pos"].x / TS - g.build_off.x
		var y: float = pot["pos"].y / TS - g.build_off.y
		_dancer(g, "trader_w", x - 1.5, y + 0.2, "stir")
		_dancer(g, "citizen_w", x + 1.5, y + 0.2, "stir")
	_thing(g, "tug", a.x + 7.5, a.y + 3.0, "Тянуть канат", _start_tug, 0.0, func(c, p): _draw_rope(g, c, p), 180.0)
	for k in 5:
		_dancer(g, ["girl", "citizen", "citizen_w", "citizen2", "girl"][k], a.x - 2.0 + k * 1.5, a.y - 1.0 + (k % 2) * 1.2, "dance")


static func _hayit(g) -> void:
	var a: Vector2 = LIST["hayit"]["at"]
	_thing(g, "tray", a.x, a.y, "Взять поднос с угощением", _take_tray, 26.0, func(c, p): _draw_table(c, p))
	var spots := [Vector2(8, 24), Vector2(18, 23.5), Vector2(26, 25), Vector2(41, 24), Vector2(50, 24.5), Vector2(56, 24)]
	for k in spots.size():
		var at := _free(g, spots[k].x, spots[k].y, 30.0)
		if at.x < 0.0:
			continue
		var e = Strangers._man(g, ["elder", "trader_w", "citizen", "citizen_w", "citizen2", "cook"][k], at.x, at.y, _host, {})
		e.job.erase("day")
		e.nm = ["Сосед Рахим-ота", "Соседка Зулфия", "Сосед Бахтиёр", "Соседка Лола", "Сосед Умид", "Повар Тахир"][k]
		var p := Places._use(g, "guest", at.x, at.y + 0.5, [], "Угостить", _treat)
		p["who"] = [e]
		p["n"] = k
		p["draw"] = func(c, q): _draw_wish(g, c, q)


static func _harvest(g) -> void:
	var a: Vector2 = LIST["harvest"]["at"]
	for k in 4:
		var dx: float = [-7.0, 6.5, -4.0, 9.5][k]
		var dy: float = [1.2, 1.4, -3.0, -3.4][k]
		_thing(g, "heap%d" % k, a.x + dx, a.y + dy, ["Отведать дыню", "Отведать виноград", "Отведать арбуз", "Отведать гранат"][k], _bite, 32.0, func(c, p): _draw_heap(c, p, k))
	for k in 4:
		_dancer(g, ["citizen", "girl", "citizen2", "citizen_w"][k], a.x - 3.0 + k * 2.0, a.y + 2.6 + (k % 2) * 0.8, "dance")


# ---------- люди праздника ----------

static func _dance(g, e, dt: float) -> void:
	if not on(g):
		e.gone = true
		if e in g.enemies:
			g.folk._go_home(e, 62.0)
		return
	e.state = "cell"
	e.alert = maxf(0.0, e.alert - dt * 0.3)
	var t: float = g.time + e.job["seed"]
	if e.job["way"] == "stir":
		e.face = PI / 2.0
	else:
		# кружатся на месте: четыре стороны под такт дойры
		e.face = floorf(t * 1.6) * PI / 2.0


static func _host(g, e, dt: float) -> void:
	_strolls(g, e)
	if e.gone:
		return
	e.state = "cell"
	e.alert = maxf(0.0, e.alert - dt * 0.3)
	var to: Vector2 = g.hero.pos - e.pos
	e.face = to.angle() if to.length() < 260.0 else PI / 2.0


static func _strolls(g, e) -> void:
	if not on(g):
		e.gone = true
		if e in g.enemies:
			g.folk._go_home(e, 62.0)


static func _draw_dancer(g, e) -> void:
	if e.dead or e.stun > 0.0 or e.moving or e.jump > 0.0 or e.stagger_t > 0.0:
		Strangers._draw_as(g, e, "breathe", 0)
		return
	var t: float = g.time + e.job["seed"]
	if e.job["way"] == "stir":
		Strangers._pose(g, e, "play", int(t * 1.7) % 2)
		return
	var hop := absf(sin(t * 5.0)) * 5.0
	Strangers._pose(g, e, "beckon", int(t * 3.2) % 2, hop, 20.0)


# ---------- дела вора ----------

static func _taste(g, p: Dictionary) -> void:
	if today(g) != "navruz":
		g._float("Праздник кончился, казан пуст", p["pos"] + Vector2(-120, -120), Color("ffe0a0"))
		return
	if not _once(g, "sumalak"):
		g._float("Пиала пуста, хватит другим", p["pos"] + Vector2(-110, -120), Color("ffe0a0"))
		return
	g.hunger = 100.0
	g.hero.hp = maxi(g.hero.hp, g.hero.max_hp)
	luck_day = g.day_n
	g._sfx("eat", null, -4.0)
	g._float("Камешек!", g.hero.pos + Vector2(-40, -110), Color("ffe08a"))
	g._say("Сладкий сумаляк. В пиале попался камешек: примета к удаче, сегодня замки и карманы поддаются легче.", 6.0)


static func _take_tray(g, p: Dictionary) -> void:
	if today(g) != "hayit":
		g._float("Праздник кончился", p["pos"] + Vector2(-70, -110), Color("ffe0a0"))
		return
	if _was(g, "thanks"):
		g._float("Всех уже угостили", p["pos"] + Vector2(-70, -110), Color("ffe0a0"))
		return
	if treats > 0 or not _once(g, "tray"):
		g._float("Поднос уже у тебя" if treats > 0 else "Подноса больше нет", p["pos"] + Vector2(-70, -110), Color("ffe0a0"))
		return
	treats = TREATS
	g._sfx("rustle", null, -4.0)
	g._say("Халва и самса на подносе. Угости пятерых соседей махалли.", 5.0)


static func _treat(g, p: Dictionary) -> void:
	var e = p["who"][0]
	if e.dead or e.state == "flee" or not e in g.enemies:
		return
	if treats <= 0:
		g._float("Хайит муборак!", e.pos + Vector2(-50, -110), Color("ffe8b8"))
		if not _was(g, "tray"):
			g._say("Поднос с угощением стоит в середине махалли.", 3.0)
		return
	if not _once(g, "guest%d" % p["n"]):
		g._float("Ты уже заходил, рахмат!", e.pos + Vector2(-90, -110), Color("ffe8b8"))
		return
	treats -= 1
	g._sfx("coin", null, -10.0)
	g._float(["Хайит муборак, сынок!", "Рахмат, заходи ещё!", "Долгих лет тебе!", "Пусть дом будет полон!", "Вот это гость!", "И моего плова поешь!"][p["n"]], e.pos + Vector2(-90, -110), Color("ffe8b8"))
	g.Meals.feed(g, 12.0)
	if treats == 0:
		_once(g, "thanks")
		g.streets.rep = mini(10, g.streets.rep + 2)
		var less := int(ceil(g.bounty.gold * THANKS))
		g.bounty.gold -= less
		g._say("Махалля помнит добро: уважение +2%s." % (", награда за голову -%d" % less if less > 0 else ""), 6.0)
	else:
		g._say("Осталось угостить: %d" % treats, 2.5)


static func _bite(g, p: Dictionary) -> void:
	if not _once(g, String(p["name"])):
		g._float("Пробу дают один раз", p["pos"] + Vector2(-80, -110), Color("ffe0a0"))
		return
	g.Meals.feed(g, 25.0, 1)
	g._sfx("eat", null, -4.0)
	g._float("Сладко! +1", g.hero.pos + Vector2(-40, -110), Color("ffe08a"))


# ---------- канат ----------

static func _start_tug(g, p: Dictionary) -> void:
	if _was(g, "tug3"):
		g._float("На сегодня силачи устали", p["pos"] + Vector2(-100, -110), Color("ffe0a0"))
		return
	for k in 3:
		if _once(g, "tug%d" % (k + 1)):
			break
	tug = {"x": 0.0, "t": 0.0, "p": p, "beat": 0.0}
	g.hero.pos = p["pos"] + Vector2(-64, 4)
	g.hero.face = 0.0
	g._say("Жми E часто-часто, перетяни узел к себе!", 3.0)


# держит вора, пока он тянет. Зовётся до хода вора
static func pull(g, dt: float) -> void:
	if tug == null:
		return
	var h = g.hero
	var press: bool = g.inp["interact"]
	for k in ["interact", "attack", "roll", "sneak", "cover"]:
		g.inp[k] = false
	var walk: Vector2 = g.inp["move"]
	g.inp["move"] = Vector2.ZERO
	tug["t"] += dt
	if h.dead or h.hurt_t > 0.0 or walk.length() > 0.5 and tug["t"] > 0.6:
		tug = null
		g._float("Отпустил канат", h.pos + Vector2(-50, -110), Color("cfc4b0"))
		return
	h.face = 0.0
	if press:
		tug["x"] -= PULL
		tug["beat"] = 1.0
		g._sfx("rope", null, -12.0, 0.2)
	tug["beat"] = maxf(0.0, tug["beat"] - dt * 5.0)
	tug["x"] += TEAM * (0.8 + 0.4 * sin(tug["t"] * 2.3)) * dt
	if tug["x"] <= -1.0:
		tug = null
		h.coins += PRIZE
		g.streets.rep = mini(10, g.streets.rep + 1)
		g._sfx("coin", null, -2.0)
		g._float("+%d" % PRIZE, h.pos + Vector2(0, -90), Color("f4d03f"))
		g._say("Перетянул! Приз %d монет, и уважение растёт." % PRIZE, 4.0)
	elif tug["x"] >= 1.0:
		tug = null
		h.pos += Vector2(30, 0)
		g._sfx("thud", null, -8.0)
		g._say("Соперники сильнее. Попробуй ещё.", 3.0)


# ---------- ход времени ----------

static func update(g, dt: float) -> void:
	look -= dt
	if look > 0.0:
		return
	look = 0.25
	var id := today(g)
	by = on(g) and g.hero.pos.distance_to(center(g)) < REACH
	if id == "":
		for p in g.props:
			if p.get("fest", false):
				p["gone"] = true
				p["kind"] = "deco"
		if treats > 0:
			treats = 0
	if off:
		return
	if id != "" and told != g.day_n and g.clock > 8.0:
		told = g.day_n
		g._say(LIST[id]["news"], 7.0)
	elif id == "" and told != -g.day_n and of_day(g.day_n + 1) != "" and g.clock > g.DAY_END:
		told = -g.day_n
		g._say(LIST[of_day(g.day_n + 1)]["eve"], 6.0)


# ---------- картинки ----------

static func _draw_pot(g, c: CanvasItem, p: Dictionary) -> void:
	var at: Vector2 = p["pos"]
	Pix.shadow(c, at + Vector2(0, -2), 50.0, 0.5)
	# очаг из кирпича, огонь, большой казан
	c.draw_rect(Rect2(at.x - 46, at.y - 26, 92, 26), Color("6e4632"))
	for y in 2:
		for x in 5:
			c.draw_rect(Rect2(at.x - 44 + x * 18 + (y % 2) * 6, at.y - 24 + y * 12, 15, 9), Color("9a6446") if (x + y) % 2 else Color("8a563c"))
	c.draw_rect(Rect2(at.x - 14, at.y - 20, 28, 20), Color("2a1512"))
	for k in 3:
		var hgt := 9.0 + 6.0 * absf(sin(g.time * (7.0 + k) + k))
		c.draw_colored_polygon(PackedVector2Array([at + Vector2(-10 + k * 8, 0), at + Vector2(-6 + k * 8, -hgt), at + Vector2(-2 + k * 8, 0)]), [Color("ff9a30"), Color("ffd45a"), Color("ff7a28")][k])
	c.draw_set_transform(at + Vector2(0, -38), 0.0, Vector2(1.0, 0.52))
	c.draw_circle(Vector2(0, 22), 46.0, Color("241c24"))
	c.draw_circle(Vector2(0, 8), 50.0, Color("3a3038"))
	c.draw_circle(Vector2.ZERO, 50.0, Color("5a4a50"))
	c.draw_circle(Vector2.ZERO, 44.0, Color("6a3a22"))
	c.draw_circle(Vector2(-6, -4), 34.0, Color("8a5230"))
	c.draw_set_transform(Vector2.ZERO)
	for k in 4:
		var ph := fmod(g.time * 0.7 + k * 0.27, 1.0)
		c.draw_circle(at + Vector2(-26 + k * 17, -40 - (k % 2) * 7), 2.0 + 3.0 * ph, Color(0.75, 0.48, 0.30, 1.0 - ph))
	# деревянные лопаты ходят по кругу
	for s: float in [0.0, PI]:
		var a: float = g.time * 1.7 + s
		var tip := at + Vector2(Vector2.from_angle(a).x * 26.0, -40.0 + Vector2.from_angle(a).y * 11.0)
		c.draw_line(tip, tip + Vector2(28.0 if s == 0.0 else -28.0, -34), Color("5a3418"), 6.0)
		c.draw_line(tip, tip + Vector2(28.0 if s == 0.0 else -28.0, -34), Color("a8743c"), 3.0)
	for k in 5:
		var up := fposmod(g.time * 0.35 + k * 0.2, 1.0)
		c.draw_circle(at + Vector2(-20 + k * 10 + sin(g.time + k) * 6.0, -60 - up * 60), 5.0 + up * 7.0, Color(1, 0.97, 0.92, 0.22 * (1.0 - up)))


static func _man_at(g, c: CanvasItem, style: String, at: Vector2, right: bool, lean: float) -> void:
	Pix.shadow(c, at + Vector2(0, -3), 20.0, 0.45)
	Pix.spr(c, "rig:%s:right:%s" % [style, "steal"], at + Vector2(lean, 0), 3, 1, not right)


static func _draw_rope(g, c: CanvasItem, p: Dictionary) -> void:
	var at: Vector2 = p["pos"]
	var live: bool = tug != null and is_same(tug["p"], p)
	var x: float = (tug["x"] if live else 0.06 * sin(g.time * 2.0)) * 34.0
	c.draw_line(at + Vector2(0, -14), at + Vector2(0, 14), Color(1, 0.95, 0.8, 0.7), 3.0)
	for s: float in [-34.0, 34.0]:
		c.draw_line(at + Vector2(s, -9), at + Vector2(s, 9), Color(1, 0.95, 0.8, 0.4), 2.0)
	var shake: float = sin(g.time * 21.0) * (1.4 if live else 0.4)
	for k in 2:
		_man_at(g, c, ["citizen", "smith"][k], at + Vector2(-112 - k * 46 + x, 6), true, -shake)
		_man_at(g, c, ["citizen2", "cook"][k], at + Vector2(64 + k * 46 + x, 6), false, shake)
	_man_at(g, c, "merchant", at + Vector2(64 + 92 + x, 6), false, shake)
	c.draw_line(at + Vector2(-176 + x, -26), at + Vector2(176 + x, -26 + shake), Color("5a3a1c"), 6.0)
	c.draw_line(at + Vector2(-176 + x, -27), at + Vector2(176 + x, -27 + shake), Color("d8b070"), 3.0)
	c.draw_rect(Rect2(at.x + x - 5, at.y - 33, 10, 20), Color("c8322e"))
	c.draw_rect(Rect2(at.x + x - 3, at.y - 16, 6, 9), Color("e85a48"))
	if live:
		c.draw_rect(Rect2(at.x - 80, at.y - 128, 160, 14), Color("1c1422"))
		c.draw_rect(Rect2(at.x - 78, at.y - 126, 78, 10), Color("2f7a4a"))
		c.draw_rect(Rect2(at.x, at.y - 126, 78, 10), Color("8a2a2a"))
		c.draw_rect(Rect2(at.x + tug["x"] * 76.0 - 3, at.y - 131, 6, 20), Color("ffe08a"))


static func _draw_table(c: CanvasItem, p: Dictionary) -> void:
	var at: Vector2 = p["pos"]
	Pix.shadow(c, at + Vector2(0, -2), 44.0, 0.5)
	c.draw_rect(Rect2(at.x - 44, at.y - 26, 88, 24), Color("5a3018"))
	c.draw_rect(Rect2(at.x - 48, at.y - 40, 96, 26), Color("a8283a"))
	c.draw_rect(Rect2(at.x - 44, at.y - 37, 88, 18), Color("c83a48"))
	for k in 11:
		c.draw_rect(Rect2(at.x - 47 + k * 9, at.y - 14, 4, 6), Color("f2c85a"))
	for k in 3:
		var q := at + Vector2(-28 + k * 28, -36)
		c.draw_set_transform(q, 0.0, Vector2(1.0, 0.5))
		c.draw_circle(Vector2.ZERO, 13.0, Color("2f6fb4"))
		c.draw_circle(Vector2.ZERO, 10.5, Color("f4ecd8"))
		c.draw_set_transform(Vector2.ZERO)
		for n in 5:
			c.draw_circle(q + Vector2(-7 + n * 3.5, -3 - (n % 2) * 3), 3.2, [Color("d89a48"), Color("e8c07a"), Color("b8683a")][k])


# над соседом, которого ещё не угостили, пиала
static func _draw_wish(g, c: CanvasItem, p: Dictionary) -> void:
	var e = p["who"][0]
	if treats <= 0 or e.dead or e.gone or _was(g, "guest%d" % p["n"]):
		return
	var at: Vector2 = e.pos + Vector2(0, -104 - 3.0 * sin(g.time * 3.0))
	c.draw_circle(at, 13.0, Color(0.10, 0.07, 0.12, 0.8))
	c.draw_rect(Rect2(at.x - 7, at.y - 3, 14, 3), Color("fdfdfa"))
	c.draw_rect(Rect2(at.x - 6, at.y, 12, 4), Color("2f6fb4"))
	c.draw_rect(Rect2(at.x - 4, at.y + 4, 8, 2), Color("e9eef0"))
	c.draw_circle(at + Vector2(-2, -5), 3.0, Color("e8a848"))
	c.draw_circle(at + Vector2(3, -5), 3.0, Color("d8803a"))


const Stamp := preload("res://stamp.gd")
static func _draw_heap(c: CanvasItem, p: Dictionary, k: int) -> void:
	Pix.shadow(c, p["pos"] + Vector2(0, -2), 52.0, 0.5)
	Stamp.draw(c, "heap%d" % k, p["pos"], func(s): _heap(s, k))


# сотня кружков: складывается один раз (stamp.gd)
static func _heap(c, k: int) -> void:
	var at := Vector2.ZERO
	c.draw_rect(Rect2(at.x - 52, at.y - 14, 104, 12), Color("8a5a2e"))
	c.draw_rect(Rect2(at.x - 52, at.y - 16, 104, 4), Color("c08a4a"))
	var rows: Array = [5, 4, 3, 2] if k in [0, 2] else [7, 6, 5, 3]
	var r := 11.0 if k in [0, 2] else 7.0
	for y in rows.size():
		for x in int(rows[y]):
			var q := at + Vector2((x - (rows[y] - 1) * 0.5) * r * 1.9, -20 - y * r * 1.35)
			match k:
				0:
					c.draw_set_transform(q, 0.2, Vector2(1.15, 0.9))
					c.draw_circle(Vector2.ZERO, r, Color("8a6a1e"))
					c.draw_circle(Vector2(-1, -1), r - 2.0, Color("e8c040") if (x + y) % 3 else Color("d8d070"))
					for s: float in [-4.0, 0.0, 4.0]:
						c.draw_line(Vector2(s, -r + 3), Vector2(s * 1.3, r - 4), Color("b8902a"), 1.5)
					c.draw_set_transform(Vector2.ZERO)
				1:
					var tint := Color("6a3a8a") if (x + y) % 3 else Color("9ac04a")
					c.draw_circle(q, r, tint.darkened(0.35))
					c.draw_circle(q + Vector2(-1, -1), r - 2.0, tint)
					c.draw_circle(q + Vector2(-3, -3), 1.6, tint.lightened(0.5))
				2:
					c.draw_circle(q, r, Color("16401e"))
					c.draw_circle(q + Vector2(-1, -1), r - 1.5, Color("2f7a34"))
					for s: float in [-5.0, 0.0, 5.0]:
						c.draw_line(q + Vector2(s, -r + 4), q + Vector2(s * 1.2, r - 4), Color("1c5226"), 2.0)
					c.draw_circle(q + Vector2(-4, -5), 1.8, Color("8ac878"))
				3:
					c.draw_circle(q, r, Color("5a1418"))
					c.draw_circle(q + Vector2(-1, -1), r - 1.5, Color("c83434"))
					c.draw_rect(Rect2(q.x - 2, q.y - r - 1, 4, 3), Color("d87a3a"))
					c.draw_circle(q + Vector2(-3, -3), 1.5, Color("f4a08a"))
	# разрезанный плод сверху
	var top := at + Vector2(0, -26 - rows.size() * r * 1.35)
	if k == 0:
		c.draw_colored_polygon(PackedVector2Array([top + Vector2(-13, 0), top + Vector2(13, 0), top + Vector2(7, 9), top + Vector2(-7, 9)]), Color("d8b040"))
		c.draw_rect(Rect2(top.x - 11, top.y - 1, 22, 5), Color("fff0b8"))
	elif k == 2:
		c.draw_colored_polygon(PackedVector2Array([top + Vector2(-13, 0), top + Vector2(13, 0), top + Vector2(7, 10), top + Vector2(-7, 10)]), Color("2f7a34"))
		c.draw_rect(Rect2(top.x - 11, top.y - 1, 22, 6), Color("e84a4a"))
		for s in 4:
			c.draw_rect(Rect2(top.x - 8 + s * 5, top.y + 1, 2, 2), Color("2a1512"))


# гирлянды флажков и фонариков над площадью
static var _poles: Array[Vector2] = []      # куда встали шесты

# гирлянды праздника: складываются раз в три кадра (stamp.gd)
static func _strings(g, c) -> void:
	_poles.clear()
	var m := center(g)
	var night: float = 1.0 - g.air.sun
	for row in 2:
		var y := m.y - 190.0 + row * (185.0 if today(g) == "hayit" else 250.0)
		for half in 2:
			var a := Vector2(m.x - 470.0 + half * 470.0, y - (0.0 if half == 0 else 46.0))
			var b := Vector2(m.x + half * 470.0, y - (46.0 if half == 0 else 0.0))
			var last := a
			for end in ([a, b] if half == 0 else [b]):      # шест под гирляндой
				var base: Vector2i = g.lvl.tile_of(end + Vector2(0, 166))
				if not g.lvl.is_floor(base.x, base.y) or g.lvl.astar.is_point_solid(base):
					continue
				_poles.append(end + Vector2(0, 168))
				c.draw_line(end + Vector2(0, -6), end + Vector2(0, 168), Color("3a2016"), 7.0)
				c.draw_line(end + Vector2(-1, -6), end + Vector2(-1, 166), Color("a8743c"), 3.0)
				for s in 6:
					c.draw_line(end + Vector2(-3, 8 + s * 27), end + Vector2(3, 14 + s * 27), Color("c8322e"), 3.0)
				c.draw_circle(end + Vector2(0, -9), 5.0, Color("e6b84e"))
			for k in range(1, 17):
				var t := k / 16.0
				var sag := 44.0 * 4.0 * t * (1.0 - t) + 3.0 * sin(g.time * 1.4 + k * 0.5 + row)
				var q := a.lerp(b, t) + Vector2(0, sag)
				c.draw_line(last, q, Color("3a2a2a"), 2.0)
				if k % 4 == 0:
					c.draw_circle(q + Vector2(0, 10), 7.0, Color("b8402a"))
					c.draw_circle(q + Vector2(0, 10), 5.0, Color("ffcf6a") if night > 0.4 else Color("e87a3a"))
					if night > 0.4:
						c.draw_circle(q + Vector2(0, 10), 18.0, Color(1.0, 0.78, 0.36, 0.13 * night))
				else:
					var tint: Color = [Color("e8453a"), Color("f2c23a"), Color("2fa87a"), Color("3a8ad0"), Color("e07ab0")][(k + row * 2 + half) % 5]
					c.draw_colored_polygon(PackedVector2Array([q + Vector2(-8, 0), q + Vector2(8, 0), q + Vector2(1.5 * sin(g.time * 2.0 + k), 17)]), tint)
				last = q


static func draw_over(g, c: CanvasItem) -> void:
	if g.town == null or not on(g) or not by:
		return
	if g._in_view(center(g), 700.0):
		Stamp.tend("fest", 3, func(s): _strings(g, s))
		for at in _poles:
			Pix.shadow(c, at, 12.0, 0.4)
		Stamp.show(c, "fest")
