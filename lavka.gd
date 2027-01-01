extends RefCounted
# Побочка «своя лавка». После Абдулла-бая Ходжа Салим показывает на Базаре заброшенную лавку. Вор рубит тополя
# в кишлаке, чинит прилавок и навес, выкладывает товар, дожидается первого покупателя, и лавка его.
# Пока побочка не сделана, маклер лавок не продаёт. У кого лавка уже есть, тот ничего этого не видит.
# Сценки: stage.gd "lavka" (Салим показывает) и "remont" (здесь же задание: tick и рисунок). Проверка: tools/lavka_test.gd
const TS := 48.0
const Pix := preload("res://pix.gd")
const Kit := preload("res://quest_kit.gd")
const Way := preload("res://way.gd")
const Places := preload("res://places.gd")
const Talk := preload("res://talk.gd")
const WOOD := 8
const SALIM := Vector2(44.6, 33.8)      # где Салим сидит на Базаре: лавку берём ближайшую к нему
const STALL := Vector2(-3.6, 3.2)       # прилавок с навесом у стены, левее двора: плитки от двери
const TREES := [Vector2(-6.5, 3.4), Vector2(-8.0, 5.0), Vector2(5.0, 4.0)]      # тополя у самой лавки, чтобы не бегать в кишлак: плитки от двери
const Fest := preload("res://fest.gd")

static var demo_hold := false
static var q := {}                      # задание идёт
static var fix := [0.0, 0.0, 0.0]       # что починено: прилавок, столбы, навес
static var goods := 0                   # сколько пиал на прилавке
static var door := {}                   # дверь заброшенной лавки в этом городе
static var _art := {}


# ---------- когда ----------

static func locked(g) -> bool:
	return g.Tale.on(g) and not g.Tale.seen(g, "remont") and g.Yard.own(g).is_empty() and not g.Yard.gift


static func active(g) -> bool:
	return locked(g) and g.Tale.seen(g, "lavka")


# Салим ждёт случая показать лавку
static func waiting(g) -> bool:
	return locked(g) and not g.Tale.seen(g, "lavka") and g.Bosses.beaten.has("bazaar")


# дверь: та, что выбрана раньше, а если карта сдвинулась, ближайшая к Салиму
static func find(g) -> Dictionary:
	if g.town == null:
		return {}
	var want: String = g.story.get("lavka_door", "")
	if not door.is_empty() and door["id"] == want and door in g.houses.doors:
		return door
	var near: Vector2 = (g.town.cell_off("bazaar") + SALIM) * TS
	var best := {}
	for d in g.houses.doors:
		if d["id"] == want:
			best = d
			break
		if d["kind"] == "mine" and d["cell"] == "bazaar" and (best.is_empty() or d["at"].distance_to(near) < best["at"].distance_to(near)):
			best = d
	door = best
	return best


# начало координат сценок: от двери
static func origin(g) -> Vector2:
	var d := find(g)
	return SALIM if d.is_empty() else (d["at"] as Vector2) / TS


static func words(g) -> String:
	var n: int = g.Yard.have(g, "wood")
	return "Своя лавка: сруби тополя у лавки, дерево %d/%d" % [mini(n, WOOD), WOOD] if n < WOOD else "Своя лавка: почини прилавок и навес на Базаре"


static func spot(g) -> Vector2:
	if g.Yard.have(g, "wood") >= WOOD:
		var d := find(g)
		return d["at"] + STALL * TS if not d.is_empty() else (g.town.cell_off("bazaar") + SALIM) * TS
	var best := Vector2.INF
	for p in g.props:      # ближайший ещё не срубленный тополь
		if p.get("lavka_tree", false) and not p.get("bare", false) and not p["taken"] and (best == Vector2.INF or g.hero.pos.distance_to(p["pos"]) < g.hero.pos.distance_to(best)):
			best = p["pos"]
	if best != Vector2.INF:
		return best
	var door_ := find(g)
	return door_["at"] if not door_.is_empty() else (g.town.cell_off("bazaar") + SALIM) * TS


# каждый кадр в городе (tale.gd): пока лавку не показали, Салим ждёт на Базаре. Сценка — только когда вор сам заговорит
static func salim(g) -> void:
	if g.town == null or g.lvl.key != "bazaar":
		return
	var want: bool = waiting(g) and not find(g).is_empty()
	var have: bool = g.props.any(func(p): return p["name"] == "salim_wait")
	if not want:
		if have:
			g.props = g.props.filter(func(p): return p["name"] != "salim_wait")
		return
	if have:
		return
	var at: Vector2 = g.town.cell_off("bazaar") + SALIM
	var free: Vector2 = Fest._free(g, at.x, at.y, 30.0)
	if free.x < 0.0:
		free = at
	var p := Places._use(g, "salim_wait", free.x, free.y, [[Vector2(0, -8), 16.0]], "Поговорить: Салим про лавку", func(gm, _q): gm.Tale.play(gm, "lavka", gm.hero.pos))
	p["draw"] = func(c, r): g.streets.person(c, "merchant", r["pos"], Vector2.DOWN, g.time, true)


# где стоит Салим: сюда ведёт стрелка, пока он не показал лавку
static func salim_spot(g) -> Vector2:
	for p in g.props:
		if p["name"] == "salim_wait":
			return p["pos"]
	return (g.town.cell_off("bazaar") + SALIM) * TS


# каждый кадр в городе (tale.gd): пока лавка не починена, у двери лежат обломки
static func ruins(g) -> void:
	if g.town == null or g.lvl.key != "bazaar" or not active(g) or g.props.any(func(p): return p["name"] == "lavka_ruin"):
		return
	var d := find(g)
	if d.is_empty():
		return
	g.story["lavka_door"] = d["id"]
	var at: Vector2 = d["at"] + STALL * TS
	var p := Places._use(g, "lavka_ruin", at.x / TS, at.y / TS, [[Vector2(-20, -10), 16.0], [Vector2(20, -10), 16.0]], "Заброшенная лавка: починить", func(gm, _q): offer(gm, find(gm)))
	p["pos"] = at
	p["draw"] = func(c, r):
		if not active(g):
			r["kind"] = "deco"
			r["label"] = ""
		elif g.Stage.on.is_empty():
			art(g, c, r["pos"], [0.0, 0.0, 0.0], 0)
	for k in TREES.size():      # у каждого своя метка: срубленный помнится и не вырастает заново при новом заходе
		var id := "lavka%d" % k
		if g.props.any(func(q): return q.get("nid", "") == id):
			continue
		var free: Vector2 = Fest._free(g, d["at"].x / TS + TREES[k].x, d["at"].y / TS + TREES[k].y, 30.0)
		if free.x >= 0.0:
			var tree: Dictionary = g.Works.node(g, "poplar", free.x, free.y, id)
			tree["lavka_tree"] = true
			tree["cols"] = []      # стоят у дороги: сквозь них можно пройти


# Салим показал: тополя открыты, стрелка на них
static func shown(g) -> void:
	var d := find(g)
	if not d.is_empty():
		g.story["lavka_door"] = d["id"]
	Way.pin = {}
	g.Goals.pick = ""
	g._say("Своя лавка: сруби тополя прямо у лавки (бей по ним мышью). Нужно дерева %d." % WOOD, 7.0)


# ---------- дверь ----------

static func label(g, d: Dictionary) -> String:
	if active(g) and d["id"] == g.story.get("lavka_door", ""):
		return "Заброшенная лавка: починить"
	return "Заколочено"


# дверь лавки, пока побочка не сделана: не продаётся
static func offer(g, d: Dictionary) -> bool:
	if not active(g) or d["id"] != g.story.get("lavka_door", ""):
		g._say("Маклер лавки новичкам не продаёт." if not g.Bosses.beaten.has("bazaar") else
			("Сначала почини ту, что показал Салим." if g.Tale.seen(g, "lavka") else "Заколочено. Салим на Базаре про лавки всё знает."), 3.5)
		g._sfx("latch", null, -4.0)
		return true
	if not g.houses._chasers(g).is_empty():
		g._say("Погоня! Не веди её к лавке.", 3.0)
		return true
	var n: int = g.Yard.have(g, "wood")
	if n < WOOD:
		g._say("Прилавок сгнил, навес порван. Нужно дерева %d, у тебя %d. Тополя растут рядом." % [WOOD, n], 6.0)
		g._sfx("latch", null, -4.0)
		return true
	g.Tale.play(g, "remont", g.hero.pos)
	return true


# починил и продал первую пиалу: лавка его
static func own(g) -> void:
	var d := find(g)
	if d.is_empty() or not g.Yard.lot_of(d["id"]).is_empty():
		return
	g.Yard.spend(g, {"wood": mini(WOOD, g.Yard.have(g, "wood"))})
	var lot: Dictionary = g.Yard.make(d["id"], d["cell"], g.net.yard.me())
	g.Yard.lots.append(g.Yard.Market.set_up(lot))
	g.net.yard.bought[d["id"]] = {"price": 0}
	g.Yard.Market.earn(g, lot, "Пиала", 20)
	var n: int = g.Yard.Market.flush(g)
	Way.pin = {}
	g.props = g.props.filter(func(p): return p["name"] != "lavka_ruin" and not p.get("lavka_tree", false))
	g._sfx("good", null, 0.0)
	g._say("Лавка твоя! " + ("Добыча из дома уже здесь: %d. " % n if n > 0 else "") + "E у прилавка: товар и выручка. Строитель у ворот расширит.", 8.0)


# ---------- задание: чинить ----------

const SPOTS := [STALL + Vector2(0, 0.85), STALL + Vector2(-1.2, 0.5), STALL + Vector2(1.2, 0.5)]      # где стоит вор: прилавок, левый и правый край навеса
const AREA := Rect2(-6.6, 3.2, 5.8, 1.25)
const SECS := [2.6, 1.8, 2.4]
const TIPS := ["E  держи: чинить прилавок", "E  держи: поставить столбы", "E  держи: натянуть навес"]
const GOALS := ["Почини прилавок", "Поставь столбы навеса", "Натяни навес", "Выложи товар на прилавок"]


static func reset() -> void:
	q = {}
	fix = [0.0, 0.0, 0.0]
	goods = 0


static func begin(_g, on: Dictionary) -> void:
	q = {"off": on["off"], "t": 0.0, "step": 0, "hit": 0.0, "done": 0.0, "moved": 0.0}
	var m: Dictionary = on["men"]["hero"]
	on["at"] = _eye(m["pos"])
	on["zoom"] = 2.0
	on["cut"] = {}


static func _at(v: Vector2) -> Vector2:
	return (v + q["off"]) * TS


static func _eye(p: Vector2) -> Vector2:
	return _at(STALL).lerp(p, 0.35)


static func near(p: Vector2) -> bool:
	return not q.is_empty() and q["step"] < 4 and p.distance_to(_at(SPOTS[0 if q["step"] == 3 else q["step"]])) < 34.0


static func tick(g, on: Dictionary, dt: float) -> bool:
	q["t"] += dt
	var men: Dictionary = on["men"]
	var m: Dictionary = men["hero"]
	if q["done"] > 0.0:
		q["done"] += dt
		return q["done"] > 0.9
	var k: int = q["step"]
	var work: bool = k < 3 and near(m["pos"]) and (demo_hold or g.Opt.down("interact"))
	if work:
		if m["anim"] != "chop":
			Kit.act(m, "chop", 15.0)
		m["walk"] = false
		m["face"] = rotate_toward(m["face"], (_at(STALL) + Vector2(0, -30) - m["pos"]).angle(), 14.0 * dt)
		q["hit"] += dt
		if q["hit"] > 0.55:
			q["hit"] = 0.0
			g._sfx("stick", null, -2.0)
			g.juice.dust(_at(STALL) + Vector2((k - 1) * 40.0 if k > 0 else 0.0, -10), 3, Vector2.ZERO, 0.6)
			on["jolt"] = 0.12
		fix[k] = minf(1.0, fix[k] + dt / SECS[k])
		if fix[k] >= 1.0:
			q["step"] = k + 1
			g._sfx("good", null, -2.0)
	else:
		q["hit"] = 0.3
		var mv: Vector2 = g.inp["move"]
		q["moved"] += mv.length() * dt
		Kit.walk(g, m, mv, false, dt, q["off"], [AREA], [[STALL.x - 0.45, STALL.y, 20.0], [STALL.x + 0.45, STALL.y, 20.0]])
		if k == 3 and near(m["pos"]) and (g.inp["interact"] or demo_hold):
			Kit.act(m, "lend", 9.0, true)
			m["face"] = -PI / 2.0
			q["done"] = 0.001
			goods = 3
			g._sfx("coins", null, -10.0)
			g.juice.dust(_at(STALL) + Vector2(0, -30), 4, Vector2.ZERO, 0.4)
	g.inp["interact"] = false
	on["at"] = (on["at"] as Vector2).lerp(_eye(m["pos"]), 1.0 - exp(-dt * 3.0))
	return false


static func draw_low(_g, _on: Dictionary, c: CanvasItem) -> void:
	if q["done"] > 0.0 or q["step"] > 3:
		return
	var p := _at(SPOTS[0 if q["step"] == 3 else q["step"]])
	Kit.ring(c, p, 22.0, q["t"])


static func draw_top(g, on: Dictionary, _c: CanvasItem) -> void:
	if q["done"] > 0.0:
		return
	var c: CanvasItem = g.world_top
	var k: int = q["step"]
	var p := _at(SPOTS[0 if k == 3 else k])
	if k < 3 and fix[k] > 0.0:
		Kit.bar(c, on["men"]["hero"]["pos"] + Vector2(0, -88), fix[k])
	elif not near(on["men"]["hero"]["pos"]):
		Kit.arrow(c, p + Vector2(0, -26), q["t"])


static func draw_hud(g, on: Dictionary, c: CanvasItem) -> void:
	if q["done"] > 0.0:
		return
	Kit.goal(c, GOALS[mini(q["step"], 3)], q["t"])
	if near(on["men"]["hero"]["pos"]):
		Kit.tip(c, g.Opt.say(TIPS[q["step"]] if q["step"] < 3 else "E: выложить пиалы"))
	elif q["moved"] < 0.5:
		Kit.tip(c, "Встань в светлый круг")


static func draw_thing(g, _k: String, p: Vector2) -> void:
	art(g, g.world, p, fix, maxi(0, goods - int(g.Stage.on["v"].get("sold", 0.0))))


# ---------- рисунок ----------
# прилавок под навесом. fix: прилавок, столбы, навес — 0 разваленное, 1 как новое; n — пиалы. p — середина у земли
static func art(g, c: CanvasItem, p: Vector2, f: Array, n: int) -> void:
	Pix.shadow(c, p + Vector2(0, -1), 46.0, 0.4)
	var counter: int = 2 if f[0] >= 1.0 else (1 if f[0] > 0.45 else 0)
	var posts: int = 2 if f[1] >= 1.0 else (1 if f[1] > 0.45 else 0)
	var cloth: int = 2 if f[2] >= 1.0 else (1 if f[2] > 0.45 else 0)
	var key := "%d%d%d%d" % [counter, posts, cloth, mini(n, 3)]
	if not _art.has(key):
		_art[key] = ImageTexture.create_from_image(_paint(counter, posts, cloth, mini(n, 3)))
	c.draw_texture_rect(_art[key], Rect2(p + Vector2(-63, -108), Vector2(126, 114)), false)
	if cloth == 2 and n > 0:      # новая лавка: вывеска чуть блестит
		var u := fmod(g.time * 0.6, 2.2)
		if u < 0.5:
			var at := p + Vector2(-48 + u * 190.0, -96)
			c.draw_rect(Rect2(at + Vector2(-4, -1), Vector2(9, 3)), Color(1, 0.96, 0.75, sin(u * TAU)))
			c.draw_rect(Rect2(at + Vector2(-1, -4), Vector2(3, 9)), Color(1, 0.96, 0.75, sin(u * TAU)))


# 84×76 точек, потом ×1,5
static func _paint(counter: int, posts: int, cloth: int, n: int) -> Image:
	var im := Image.create(84, 76, false, Image.FORMAT_RGBA8)
	var r := func(x: int, y: int, w: int, h: int, col: String):
		if w > 0 and h > 0:
			im.fill_rect(Rect2i(x, y, w, h), Color(col))
	var box := func(x: int, y: int, w: int, h: int, col: String):
		r.call(x - 1, y - 1, w + 2, h + 2, "2a1420")
		r.call(x, y, w, h, col)
	# столбы
	if posts == 2:
		for x in [5, 75]:
			box.call(x, 14, 4, 59, "8a5a34")
			r.call(x, 14, 1, 59, "b8804a")
	else:
		box.call(5, 34 if posts == 0 else 14, 4, 39 if posts == 0 else 59, "6b4a36")      # левый сломан
		r.call(6, 34 if posts == 0 else 14, 1, 6, "3a2418")
		if posts == 1:
			box.call(75, 40, 4, 33, "6b4a36")
		else:
			box.call(75, 50, 4, 23, "6b4a36")
			box.call(54, 69, 22, 3, "6b4a36")      # обломок на земле
	# навес
	if cloth == 2:
		box.call(2, 8, 80, 4, "6a3b30")
		for k in 10:
			var x := 2 + k * 8
			r.call(x, 12, 8, 14, "a8283c" if k % 2 == 0 else "f4e6c0")
			r.call(x, 24, 8, 2, "7a1a2c" if k % 2 == 0 else "d8c490")
			r.call(x + 1, 26, 6, 2, "a8283c" if k % 2 == 0 else "f4e6c0")
			r.call(x + 3, 28, 2, 1, "a8283c" if k % 2 == 0 else "f4e6c0")
		r.call(2, 11, 80, 1, "f2c851")
		r.call(2, 7, 80, 1, "2a1420")
		r.call(2, 12, 80, 1, "f2c851")
	elif cloth == 1:
		box.call(3, 12, 78, 3, "6a3b30")
		for k in 10:
			if k < 5:
				r.call(3 + k * 8, 15, 8, 11, "a8283c" if k % 2 == 0 else "d8c490")
	else:
		if posts == 2:
			box.call(3, 12, 78, 3, "6a3b30")
		else:
			for k in 30:      # перекладина висит наискось
				r.call(9 + k, 34 + k / 2, 2, 3, "5a3a2c")
		for q2 in [[10, 3, 9, 16], [19, 4, 7, 10], [26, 3, 6, 6]]:      # рваные лоскуты
			var x0: int = q2[0] + (6 if posts == 2 else 0)
			var y0: int = (15 if posts == 2 else 38 + (q2[0] - 10) / 2)
			r.call(x0, y0, q2[2], q2[3], "7d5058")
			r.call(x0 + 1, y0 + q2[3], 2, 3, "7d5058")
			r.call(x0 + q2[2] - 2, y0 + q2[3], 1, 2, "7d5058")
			r.call(x0 + 2, y0 + 2, 2, q2[3] - 4, "c4b29a")
		for k in 9:      # паутина в углу
			r.call(9 + k, 36 - (0 if posts < 2 else 20) + k, 1, 1, "d8d2c8")
			r.call(9 + k, 44 - (0 if posts < 2 else 20) - k, 1, 1, "d8d2c8")
	# прилавок
	if counter == 2:
		box.call(14, 48, 56, 25, "a8683a")
		box.call(12, 45, 60, 5, "d99a58")
		r.call(12, 45, 60, 1, "f0bc7c")
		for x in [24, 36, 48, 60]:
			r.call(x, 50, 1, 23, "6e3c26")
		box.call(30, 55, 24, 11, "1f7672")
		r.call(32, 57, 20, 7, "2fb9a0")
		r.call(41, 58, 2, 5, "f2c851")
		r.call(39, 60, 6, 1, "f2c851")
	elif counter == 1:
		box.call(14, 48, 56, 25, "8d5a3a")
		box.call(12, 45, 40, 5, "c08850")
		for x in [24, 36, 48, 60]:
			r.call(x, 50, 1, 23, "5a3424")
		r.call(56, 52, 9, 8, "241018")
	else:
		box.call(14, 56, 30, 17, "6b4a36")
		box.call(46, 63, 24, 10, "5a3a2c")
		for k in 30:      # доска столешницы переломлена
			r.call(12 + k, 53 + k / 5, 1, 4, "8a6448" if k % 11 else "2a1420")
		for k in 22:
			r.call(48 + k, 66 - k / 3, 1, 4, "8a6448")
		r.call(20, 62, 6, 7, "241018")
		r.call(33, 60, 1, 13, "3a2418")
		r.call(56, 66, 9, 5, "241018")
		for q2 in [[9, 71], [44, 72], [70, 70], [76, 73]]:
			r.call(q2[0], q2[1], 4, 2, "8a6448")
	# пиалы: белые с синим, только на прилавке
	for k in n:
		var x := 20 + k * 17
		box.call(x, 40, 10, 2, "f6f0dc")
		r.call(x + 1, 42, 8, 2, "f6f0dc")
		r.call(x + 2, 44, 6, 1, "c8bfa8")
		r.call(x + 1, 41, 8, 1, "2e5c9a")
		r.call(x + 3, 42, 1, 1, "2e5c9a")
		r.call(x + 6, 42, 1, 1, "2e5c9a")
	return im
