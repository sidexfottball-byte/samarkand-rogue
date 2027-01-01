extends RefCounted
# Караван идёт по улицам. С утра из караван-сарая выходит караванбаши, за ним на верёвке четыре верблюда и двое охранников.
# Базар, Регистан, твой квартал — и назад к вечеру. На стоянках он ждёт. Заговоришь: купишь заморский товар дешевле или сдашь оптом весь урожай.
# Подкрался сзади — можно срезать вьюк, если охрана не смотрит. Место на дороге считается от часов, поэтому сохранять его не надо.
const TS := 48.0
const Pix := preload("res://pix.gd")
const Mob := preload("res://mob3d.gd")
const Talk := preload("res://talk.gd")
const Caravan := preload("res://caravan.gd")
const Convoy := preload("res://convoy.gd")
const TOUR := ["caravan", "bazaar", "registan", "home", "caravan"]
const PACE := 62.0
const REST := 26.0                    # секунд на стоянке
const CAMELS := 4
const GAP := 82.0                     # от морды до морды
const HEAD := 92.0                    # от караванбаши до первого верблюда
const CHEAP := 0.7                    # заморское против цены в лавке
const BULK := 0.85                    # урожай оптом против цены в лавке

static var road := PackedVector2Array()      # весь путь
static var marks := PackedFloat32Array()     # длина пути до каждой точки
static var halts: Array = []                 # [где на пути, место]
static var built = null                      # для какого города проложен путь
static var S := {}                           # сегодняшний караван
static var cut := {}                         # срезанные вьюки: «верблюд» → день
static var sold := {}                        # купленное сегодня: товар → день


static func restore(d) -> void:
	S = {}
	cut = {}
	sold = {}
	built = null
	if d is Dictionary:
		for q in [["cut", cut], ["sold", sold]]:
			if d.get(q[0]) is Dictionary:
				for k in d[q[0]]:
					q[1][String(k)] = int(d[q[0]][k])


static func data() -> Dictionary:
	return {"cut": cut, "sold": sold}


# ---------- дорога ----------

static func _halt(g, id: String) -> Vector2:
	var at: Vector2 = Convoy.STOPS[id] * TS + Vector2(24, 84)
	for r in 6:
		for k in 8:
			var p := at + Vector2.from_angle(k * TAU / 8.0) * r * 40.0
			var t: Vector2i = g.town.tile_of(p)
			if g.town.is_floor(t.x, t.y) and not g.town.astar.is_point_solid(t):
				return p
	return at


static func build(g) -> void:
	built = g.town
	road = PackedVector2Array()
	marks = PackedFloat32Array()
	halts = []
	var raw := PackedVector2Array()
	for i in TOUR.size() - 1:
		var way: Array = g.town.path(_halt(g, TOUR[i]), _halt(g, TOUR[i + 1]))
		if way.is_empty():
			continue
		for t in way:
			raw.append(g.town.center_of(t))
		halts.append([raw.size() - 1, TOUR[i + 1]])
	# углы скруглены: каждая точка — среднее соседних
	for i in raw.size():
		var sum := Vector2.ZERO
		var n := 0
		for k in range(maxi(0, i - 2), mini(raw.size(), i + 3)):
			sum += raw[k]
			n += 1
		var q := sum / n
		road.append(q if not g._blocked(q, 14.0) else raw[i])
	var long := 0.0
	for i in road.size():
		if i > 0:
			long += road[i - 1].distance_to(road[i])
		marks.append(long)
	for h in halts:
		h[0] = marks[h[0]]


static func length() -> float:
	return 0.0 if marks.is_empty() else marks[marks.size() - 1]


static func along(d: float) -> Vector2:
	if road.size() < 2:
		return Vector2.INF
	d = clampf(d, 0.0, length())
	var i := clampi(marks.bsearch(d), 1, road.size() - 1)
	var a := marks[i - 1]
	return road[i - 1].lerp(road[i], (d - a) / maxf(0.01, marks[i] - a))


# где голова каравана через sec секунд после рассвета и стоит ли он: [путь, место стоянки]
static func plan(sec: float) -> Array:
	var left := sec
	var at := 0.0
	for h in halts:
		var need: float = (float(h[0]) - at) / PACE
		if left < need:
			return [at + left * PACE, ""]
		left -= need
		at = h[0]
		if left < REST:
			return [at, h[1]]
		left -= REST
	return [at, "end"]


# ---------- сегодняшний караван ----------

static func start(g) -> void:
	S = {"day": g.day_n, "d": 0.0, "halt": "", "walk": false, "lag": 0.0, "stop": 0.0, "men": [], "camels": [], "ways": [], "bell": 0.0, "row": Caravan.index(g.day_n)}
	for i in CAMELS:
		var p := {"name": "korvon", "kind": "deco", "pos": Vector2(-9999, -9999), "cols": [], "los": false, "taken": false, "t": 0.0, "label": "", "uid": -7000 - i, "cell": 0, "camel_n": i, "way": Vector2.RIGHT}
		p["draw"] = func(c, q): _draw_camel(g, c, q)
		S["camels"].append(p)
	for q in [["elder", "Караванбаши Нормурад"], ["guard", "Охранник каравана"], ["guard", "Охранник каравана"]]:
		var e = g._civ("citizen", q[0], Vector2(-9999, -9999))
		e.nm = q[1]
		e.robbed = true
		e.offer = {"done": true}
		e.hp = 2 if q[0] == "elder" else 4
		e.job = {"run": _walk, "t": 0.0, "step": "", "home": e.pos, "cry": 0.0, "day": true, "korvon": true}
		S["men"].append(e)
		# до вора им далеко: в кадр их, как всех, возьмёт town.stream
		g.enemies.erase(e)
		g.town.known[e] = true
		g.town.people_all.append(e)


static func clear(g) -> void:
	for e in S.get("men", []):
		if not e.dead:
			e.gone = true
	for p in S.get("camels", []):
		p["gone"] = true
		g.props.erase(p)
	S = {}


static func on() -> bool:
	return not S.is_empty()


# сколько прошло с рассвета
static func sec(g) -> float:
	return g.clock - g.DAWN_END


static func out(g) -> bool:      # сейчас в пути?
	return g.town != null and not g.houses.on and g._is_day() and not g.net.swapped and not g.foreign and g.lvl == g.town and sec(g) > 0.0 and sec(g) < g.DAY_END - g.DAWN_END


static func tick(g, dt: float) -> void:
	if g.net.swapped or g.town == null:
		return
	if g.houses.on or g.lvl != g.town:
		return
	if not out(g) or on() and int(S["day"]) != g.day_n:
		if on():
			clear(g)
		return
	if built != g.town:
		build(g)
	if length() < 500.0:
		return
	if not on():
		start(g)
	var q := plan(sec(g) - float(S["lag"]))
	# вор стоит перед караванбаши или заговорил: караван ждёт, а потом идёт дальше, не нагоняя
	var lead = S["men"][0]
	var ahead: Vector2 = along(float(S["d"]) + 50.0)
	var block: bool = not g.hero.dead and g.hero.pos.distance_to(ahead) < 40.0
	S["stop"] = maxf(0.0, float(S["stop"]) - dt)
	var calm: bool = S["men"].all(func(e): return not e.dead and e.stun <= 0.0 and e.state in ["cell", "idle"])
	if float(S["d"]) > 0.0 and q[0] > S["d"] and (block or Talk.on != null or float(S["stop"]) > 0.0 or not calm):
		S["lag"] = float(S["lag"]) + dt
		q = [S["d"], S["halt"]]
	if q[1] == "end":
		clear(g)
		S = {}
		built = g.town
		return
	S["walk"] = q[0] > float(S["d"]) + 0.01
	S["d"] = q[0]
	S["halt"] = q[1]
	place(g)
	var near: bool = lead.pos.distance_to(g.hero.pos) < 900.0
	S["bell"] = float(S["bell"]) - dt
	if near and S["walk"] and float(S["bell"]) <= 0.0:
		S["bell"] = randf_range(5.0, 9.0)
		g._float("дзинь", S["camels"][0]["pos"] + Vector2(-20, -118), Color("ffe0a0"))
	if near and q[1] != "" and lead.job["cry"] <= 0.0 and calm:
		lead.job["cry"] = 9.0
		g._float("Товар из %s! Подходи!" % Caravan.LIST[S["row"]]["from"], lead.pos + Vector2(-100, -112), Color("ffe0b0"))


static func place(g) -> void:
	var d: float = S["d"]
	var spots := [d, d - HEAD - GAP * 1.5, d - HEAD - GAP * CAMELS + 4.0]
	for i in 3:
		var e = S["men"][i]
		if e.dead or not e.state in ["cell", "idle"]:
			continue
		e.pos = along(spots[i])
		if i == 1:      # сбоку от верблюдов, если улица позволяет
			var side: Vector2 = (along(spots[i] + 20.0) - along(spots[i] - 20.0)).normalized().orthogonal() * 52.0
			for s in [1.0, -1.0]:
				if not g._blocked(e.pos + side * s, 12.0):
					e.pos += side * s
					break
		e.moving = S["walk"]
		var ahead: Vector2 = along(spots[i] + 24.0) - along(spots[i] - 24.0)
		if i > 0:      # охрана озирается: то на верблюдов, то по сторонам. В эту минуту и режут вьюк
			e.face = look(g, i, ahead.angle() if i == 2 or S["walk"] else (S["camels"][1]["pos"] - e.pos).angle())
		elif S["walk"]:
			e.face = ahead.angle()
		elif e.pos.distance_to(g.hero.pos) < 170.0:
			e.face = (g.hero.pos - e.pos).angle()
	for i in CAMELS:
		var p: Dictionary = S["camels"][i]
		var u := d - HEAD - GAP * i
		p["pos"] = along(u)
		var way := along(u + 16.0) - along(u - 16.0)
		if way.length() > 1.0:
			p["way"] = way
		p["walk"] = S["walk"]
		var close: bool = absf(p["pos"].x - g.hero.pos.x) < 1500.0 and absf(p["pos"].y - g.hero.pos.y) < 1150.0
		if close and u > 0.0:
			if not p in g.props:
				g.props.append(p)
		else:
			g.props.erase(p)


# куда смотрит охранник: четыре секунды вперёд, четыре в сторону
static func look(g, i: int, base: float) -> float:
	return base if fmod(g.time + i * 2.6, 8.0) < 4.0 else base + (2.0 if i == 1 else -2.0)


static func _walk(_g, e, dt: float) -> void:
	e.state = "cell"
	e.alert = maxf(0.0, e.alert - dt * 0.3)
	e.job["cry"] = maxf(0.0, e.job["cry"] - dt)


# ---------- что под рукой ----------

static func near(g) -> Dictionary:
	if not on() or g.hero.ride != null or g.wanted or g.hero.carry != null:
		return {}
	var lead = S["men"][0]
	if not lead.dead and lead.state == "cell" and lead.stun <= 0.0 and g.hero.pos.distance_to(lead.pos) < 78.0:
		return {"type": "use", "label": "Караванбаши: торговать", "obj": {"use": func(gm, _q): open(gm), "pos": lead.pos}}
	for p in S["camels"]:
		if g.hero.pos.distance_to(p["pos"]) < 62.0 and not bare(g, p["camel_n"]):
			return {"type": "use", "label": "Срезать вьюк: %s%s" % [String(g.GOODS[ware(p["camel_n"])]["name"]).to_lower(), "" if g.hero.sneaking else " (крадись)"], "obj": {"use": func(gm, _q): slash(gm, p), "pos": p["pos"]}}
	return {}


static func ware(i: int) -> String:
	return Caravan.LIST[S.get("row", 0)]["wares"][i % 3]


static func bare(g, i: int) -> bool:
	return int(cut.get(str(i), -9)) == g.day_n


# кто из охраны видит вора: [человек]
static func eyes(g) -> Array:
	var h = g.hero
	return S["men"].filter(func(e): return not e.dead and e.stun <= 0.0 and e.pos.distance_to(h.pos) < (210.0 if h.sneaking else 330.0) and absf(angle_difference(e.face, (h.pos - e.pos).angle())) < (0.95 if h.sneaking else 1.5) and not g._hero_hidden() and g._los(e.pos, h.pos))


static func slash(g, p: Dictionary) -> void:
	var i: int = p["camel_n"]
	if bare(g, i):
		return
	var id := ware(i)
	cut[str(i)] = g.day_n
	S["stop"] = 2.5
	g._to_bag(id)
	g.hero.bag[-1]["from"] = "караван"
	g.Garden.show(g, {}, "shear", p["pos"], "")
	g._sfx("rustle", null, 0.0)
	g._noise(p["pos"], (1.2 if g.hero.sneaking else 4.0) * g._quiet_k(), true)
	var saw := eyes(g)
	if not saw.is_empty():
		var e = saw[0]
		g._float("Вьюк режут! Держи вора!", e.pos + Vector2(-100, -112), Color("ff6a5a"))
		g._sfx("shout", e.pos, 0.0)
		g._alarm(g.hero.pos, 14.0, e)
		g.ever_chase = true
		S["stop"] = 12.0
	g._save()


# ---------- торг ----------

static func cost(g, id: String) -> int:
	return maxi(1, roundi(float(g.GOODS[id]["price"]) * CHEAP))


# весь урожай, что годится в корзины: [сколько, монет]
static func bulk(g) -> Array:
	var n := 0
	var sum := 0.0
	for it in g.pantry:
		if g.Supply.GOOD.has(it["id"]):
			n += 1
			sum += float(g.GOODS[g.Supply.GOOD[it["id"]]]["price"]) * BULK * (1.0 + 0.5 * int(it.get("q", 0)))
	return [n, roundi(sum)]


static func open(g) -> void:
	S["stop"] = 1.0
	Talk.open(g, S["men"][0], "Караванбаши Нормурад", "elder", "Мир тебе! Идём из %s, верблюды устали, а товар тяжёлый. Бери у нас, в лавках то же самое дороже." % Caravan.LIST[S["row"]]["from"], opts(g))
	Talk.on["purse"] = func(): return g._means()


static func opts(g) -> Array:
	var list := []
	var b := bulk(g)
	if b[0] > 0:
		list.append({"t": "Сдать весь урожай: корзин %d" % b[0], "sub": "+%d" % b[1], "act": func(): return haul(g)})
	for id in Caravan.LIST[S["row"]]["wares"]:
		var none: bool = int(sold.get(id, -9)) == g.day_n
		list.append({"t": "%s, в лавке %d" % [g.GOODS[id]["name"], int(g.GOODS[id]["price"])], "sub": "%d" % cost(g, id), "act": func(): return buy(g, id), "off": "больше нет" if none else ""})
	list.append({"t": "Куда идёте?", "act": func(): return {"line": whither(g), "opts": opts(g)}})
	list.append({"t": "Лёгкой дороги", "act": func(): return ""})
	return list


static func whither(_g) -> String:
	for h in halts:
		if float(h[0]) > float(S["d"]) + 10.0:
			return "Сейчас на %s, постоим, поторгуем, и дальше. К вечеру вернёмся в караван-сарай." % {"bazaar": "Базар", "registan": "Регистан", "home": "Каризгах, в твой квартал"}.get(h[1], "караван-сарай, на отдых") if h[1] != "caravan" else "Домой, в караван-сарай. Верблюдам пора отдохнуть."
	return "Уже почти дома."


static func haul(g):
	var b := bulk(g)
	if b[0] <= 0:
		return "Пусто у тебя."
	g.pantry = g.pantry.filter(func(it): return not g.Supply.GOOD.has(it["id"]))
	g.hero.coins += b[1]
	g._sfx("coins", null, 0.0)
	g.Supply.did["sell"] = true
	g._save()
	return {"line": "Беру всё, в степи такое на вес золота. Вот твои %d монет." % b[1], "opts": opts(g), "mood": "glad"}


static func buy(g, id: String):
	if g._means() < cost(g, id):
		return "Монет не хватает, а в долг караван не даёт."
	if int(sold.get(id, -9)) == g.day_n:
		return "Этого больше нет."
	g._pay(cost(g, id))
	sold[id] = g.day_n
	g.hero.bag.append({"id": id, "from": "", "ware": g.Shop.ware(g, id, false)})
	g._sfx("coin", null, 0.0)
	g._save()
	return {"line": "%s твой. Поставь в своей лавке, с руками оторвут." % g.GOODS[id]["name"], "opts": opts(g), "mood": "glad"}


# ---------- вид ----------

static func _draw_camel(g, c: CanvasItem, p: Dictionary) -> void:
	if not on() or not p in S["camels"]:
		return
	var i: int = p["camel_n"]
	var at: Vector2 = p["pos"]
	var look: Vector2 = p["way"]
	var dir := look.normalized()
	Pix.shadow(c, at + Vector2(0, -4), 40.0, 0.4)
	# верёвка от руки или от хвоста впереди идущего
	var nose := at + Vector2(dir.x * 44.0, -66.0 + dir.y * 18.0)
	var from: Vector2
	if i == 0:
		var lead = S["men"][0]
		from = lead.pos + Vector2(0, -32)
	else:
		var q: Dictionary = S["camels"][i - 1]
		var back: Vector2 = (q["way"] as Vector2).normalized()
		from = q["pos"] + Vector2(-back.x * 34.0, -44.0 - back.y * 14.0)
	if from.distance_to(nose) < 170.0 and (i > 0 or not S["men"][0].dead):
		var pts := PackedVector2Array()
		for k in 9:
			var u := k / 8.0
			pts.append(from.lerp(nose, u) + Vector2(0, sin(u * PI) * 12.0))
		c.draw_polyline(pts, Color("2a1c1a"), 4.0)
		c.draw_polyline(pts, Color("c8a060"), 2.0)
	var row: int = S["row"] % 6
	var f := int(g.time * 7.0) + i * 3
	var anim := "walk" if bare(g, i) else "walkload%d" % row
	if not p.get("walk", false):
		f = 0
		if bare(g, i):
			anim = "idle"
			f = int(g.time * 4.0) + i
	if not Mob.draw(c, "camel", anim, f, at, look):
		Pix.spr(c, "camel_load", at, 3, row, dir.x < 0.0)


# значок на карте: где он сейчас
static func sight(g) -> Array:
	if not on() or S["men"][0].dead:
		return []
	return [{"key": "korvon", "cell": "", "name": "Караван", "at": S["men"][0].pos, "what": "Караван идёт по улицам: торгует и берёт урожай", "small": false}]
