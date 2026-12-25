extends RefCounted
# Земля своего участка. Сначала у вора один кусок у ворот, дальше он докупает соседние: сторону выбирает сам,
# каждый следующий дороже. Всего двадцать кусков 10 на 8 клеток. Большая земля открывает новое:
# виноградник, поле, хауз и дом работника. Клетки прежнего двора 26 на 15 остались при своих номерах.
const Art := preload("res://land_art.gd")
const TS := 48.0
const PART := Vector2i(10, 8)
const SIZE := Vector2i(5, 4)                 # кусков в ширину и в высоту
const MIN := Vector2i(-12, -17)              # левая верхняя клетка всей земли
const START := "2,3"
const OLD := ["1,2", "2,2", "3,2", "1,3", "2,3", "3,3"]      # двор из прежних сохранений: шесть кусков сразу
const NEED := {"vine": 3, "field": 5, "arable": 5, "pond": 7, "water": 7, "hands": 9, "cot": 9}      # с какой земли что открывается
const WET := 4                               # на столько клеток хауз поит грядки
const WAGE := 5                              # монет в день дехканину


static func parts(lot: Dictionary) -> Array:
	return lot.get("land", OLD)


# список из сохранения или из письма друга; старый двор без земли остаётся целым
static func clean(l) -> Array:
	if not l is Array:
		return OLD.duplicate()
	var out := []
	for q in l:
		var c := _part(String(q))
		var k := "%d,%d" % [c.x, c.y]
		if c.x >= 0 and c.y >= 0 and c.x < SIZE.x and c.y < SIZE.y and k == String(q) and not k in out:
			out.append(k)
	return out if START in out else [START] + out


static func _part(k: String) -> Vector2i:
	return Vector2i(int(k.get_slice(",", 0)), int(k.get_slice(",", 1)))


static func part_of(c: Vector2i) -> String:
	var q := c - MIN
	return "%d,%d" % [q.x / PART.x, q.y / PART.y] if q.x >= 0 and q.y >= 0 and q.x < PART.x * SIZE.x and q.y < PART.y * SIZE.y else ""


static func owns(lot: Dictionary, c: Vector2i) -> bool:
	return part_of(c) in parts(lot)


static func rect(k: String) -> Rect2i:
	return Rect2i(MIN + _part(k) * PART, PART)


static func cells(lot: Dictionary) -> Array:
	var out := []
	for k in parts(lot):
		var r := rect(k)
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				out.append(Vector2i(x, y))
	return out


# соседние куски, которые можно докупить: [кусок, от какого своего, в какую сторону]
static func next(lot: Dictionary) -> Array:
	var out := []
	var seen := {}
	for k in parts(lot):
		for d: Vector2i in [Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN]:
			var q := _part(k) + d
			var name := "%d,%d" % [q.x, q.y]
			if q.x < 0 or q.y < 0 or q.x >= SIZE.x or q.y >= SIZE.y or name in parts(lot) or seen.has(name):
				continue
			seen[name] = true
			out.append([name, k, d])
	return out


# каждый следующий кусок дороже
static func price(base: int, have: int) -> int:
	return int(round(base * (0.25 + 0.125 * have) / 5.0)) * 5


static func paid(g, lot: Dictionary, name: String, cost: int) -> bool:
	if g.bank < cost:
		return false
	g.bank -= cost
	return buy(g, lot, name)


static func buy(g, lot: Dictionary, name: String) -> bool:
	var was: Array = parts(lot).duplicate()
	if name in was:
		return false
	was.append(name)
	lot["land"] = was
	g._sfx("coins", null, 0.0)
	g.Yard.rebuild(g)
	g._save()
	var fresh: Array = NEED.keys().filter(func(id): return NEED[id] == was.size() and NAMES.has(id)).map(func(id): return NAMES[id])
	g._say("Земля твоя! Теперь %d из %d кусков.%s" % [was.size(), SIZE.x * SIZE.y, "" if fresh.is_empty() else " Открылось: %s (B, раздел 5)." % ", ".join(fresh)], 6.0)
	return true


const NAMES := {"vine": "виноградник", "field": "поле пшеницы", "pond": "хауз", "hands": "дом работника"}


static func locked(lot: Dictionary, id: String) -> int:
	var n := int(NEED.get(id, 0))
	return n if parts(lot).size() < n else 0


# ---------- что под рукой ----------

# столбики на меже: купить соседний кусок
static func posts(g, lot: Dictionary) -> Array:
	var out := []
	for q in next(lot):
		out.append({"part": q[0], "at": post_at(g, q)})
	return out


static func post_at(g, q: Array) -> Vector2:
	var r := rect(q[1])
	var d: Vector2i = q[2]
	var mid := Vector2(r.position) + Vector2(r.size) * 0.5
	# у нижней межи столбик сбоку от ворот
	var c: Vector2 = {Vector2i.UP: Vector2(mid.x, r.position.y - 0.12), Vector2i.DOWN: Vector2(mid.x, r.end.y + 0.62), Vector2i.LEFT: Vector2(r.position.x - 0.4, mid.y), Vector2i.RIGHT: Vector2(r.end.x + 0.4, mid.y)}[d]
	return (Vector2(g.Yard.org(g)) + c) * TS


static func objects(g, lot: Dictionary, out: Array) -> void:
	var n := parts(lot).size()
	var cost := price(g.Yard.cost(lot["cell"]) / 2, n)      # дом подорожал втрое, земля в полтора раза
	for q in posts(g, lot):
		out.append({"kind": "land", "pos": q["at"], "r": 78.0, "verb": "купить этот кусок земли", "price": cost, "info": "у тебя %d из %d, следующий будет дороже" % [n, SIZE.x * SIZE.y],
			"act": func(): return paid(g, lot, q["part"], cost), "fail": "Не хватает монет", "up": 58.0})
	var fields := 0
	for k in lot["blocks"]:
		var id: String = lot["blocks"][k][0]
		if not id in ["vine", "arable", "water"] or not g.Yard.whole(lot, k):
			continue
		var at: Vector2 = g.Yard.foot(g, g.Yard.cell(k)) - Vector2(0, 14)
		match id:
			"vine": out.append(_vine(g, lot, k, at))
			"arable": out.append(_field(g, lot, k, at))
			"water":
				out.append({"kind": "jug", "pos": at, "verb": "напиться из хауза", "info": "поит грядки вокруг · " + g.Needs.note(), "act": func(): return g.Needs.jug(g), "done": "Напился", "fail": "Пить не хочется"})


static func _bed(lot: Dictionary, k: String, crop := "") -> Dictionary:
	if not lot["beds"].has(k):
		lot["beds"][k] = {"crop": crop, "grow": 0, "dry": 0, "watered": 0, "rot": false}
	return lot["beds"][k]


# лоза плодоносит сама: собрал, и через три дня снова
static func _vine(g, lot: Dictionary, k: String, at: Vector2) -> Dictionary:
	var b := _bed(lot, k, "uzum")
	b["crop"] = "uzum"
	var ripe: bool = g._bed_state(b) == "ripe"
	return {"kind": "vine", "pos": at, "verb": "собрать виноград" if ripe else "лоза зреет", "info": "" if ripe else "ещё %s" % g._days(int(g.CROPS["uzum"]["days"]) - int(b["grow"])), "act": func(): return pick(g, b), "fail": ""}


static func pick(g, b: Dictionary) -> bool:
	if g._bed_state(b) != "ripe":
		g._lair_say("Рано: виноград ещё зелёный.")
		return false
	b["grow"] = 0
	for n in 2:
		g.pantry.append({"id": "uzum", "day": g.day_n})
	g._sfx("rustle", null, 0.0)
	g._save()
	g._lair_say("Две корзины винограда в запасах.")
	return true


# пашня: одно действие на всё поле, сколько клеток рядом
static func patch(lot: Dictionary, k: String, id := "arable") -> Array:
	var out := [k]
	var i := 0
	while i < out.size():
		var c := _part(out[i])
		for d: Vector2i in [Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN]:
			var n := "%d,%d" % [c.x + d.x, c.y + d.y]
			if not n in out and lot["blocks"].get(n, ["", 0])[0] == id:
				out.append(n)
		i += 1
	return out


static func _field(g, lot: Dictionary, k: String, at: Vector2) -> Dictionary:
	var all := patch(lot, k).map(func(q): return _bed(lot, q))
	var by := func(st: String) -> Array: return all.filter(func(b): return g._bed_state(b) == st)
	var ripe: Array = by.call("ripe")
	var free: Array = by.call("empty") + by.call("rot")
	var dry: Array = by.call("grow").filter(func(b): return int(b["watered"]) < g.day_n)
	var o := {"kind": "field", "pos": at, "price": 0, "fail": "", "info": "поле, клеток %d" % all.size()}
	if not ripe.is_empty():
		o["verb"] = "сжать пшеницу"
		o["act"] = func(): return reap(g, ripe)
	elif not free.is_empty():
		o["verb"] = "посеять пшеницу"
		o["price"] = free.size()
		o["act"] = func(): return sow(g, free)
	elif not dry.is_empty():
		o["verb"] = "полить поле"
		o["act"] = func(): return water(g, dry)
	else:
		o["verb"] = "пшеница растёт"
		o["info"] = "ещё %s" % g._days(int(g.CROPS["bugdoy"]["days"]) - all.map(func(b): return int(b["grow"])).min())
		o["act"] = func(): return false
	return o


static func sow(g, list: Array) -> bool:
	if g.bank < list.size():
		return false
	g.bank -= list.size()
	for b in list:
		b.merge({"crop": "bugdoy", "grow": 0, "dry": 0, "watered": g.day_n, "rot": false}, true)
	g._save()
	g._lair_say("Посеял пшеницу. Поливай каждый день, через %s будет мука." % g._days(int(g.CROPS["bugdoy"]["days"])))
	return true


static func water(g, list: Array) -> bool:
	for b in list:
		b["watered"] = g.day_n
	g._save()
	g._lair_say("Поле полито.")
	return true


static func reap(g, list: Array) -> bool:
	for b in list:
		b.merge({"crop": "", "grow": 0, "dry": 0, "watered": 0, "rot": false}, true)
	g.larder["un"] = int(g.larder.get("un", 0)) + list.size()
	g._save()
	g._lair_say("Сжал и смолол: муки +%d. Лежит в ларе." % list.size())
	return true


# ---------- новый день ----------

# d прожит: хауз поит грядки вокруг, работник поливает всё, собирает спелое и сажает снова
static func morning(g, d: int) -> Array:
	var news := []
	for lot in g.Yard.own(g):
		var beds: Dictionary = lot.get("beds", {})
		var pools: Array = lot["blocks"].keys().filter(func(k): return lot["blocks"][k][0] == "water").map(func(k): return _part(k))
		for k in beds:
			var c := _part(k)
			if beds[k]["crop"] == "uzum" or pools.any(func(p): return maxi(absi(p.x - c.x), absi(p.y - c.y)) <= WET):
				beds[k]["watered"] = maxi(int(beds[k]["watered"]), d)
		if not g.Yard.has(lot, "cot"):
			continue
		if g.bank < WAGE:
			news.append("дехканину нечем заплатить, он не вышел")
			continue
		g.bank -= WAGE
		var got := 0
		for k in beds:
			var b: Dictionary = beds[k]
			b["watered"] = maxi(int(b["watered"]), d)
			if b["crop"] == "" or b["rot"] or int(b["grow"]) < int(g.CROPS[b["crop"]]["days"]):
				continue
			got += 1
			var id: String = b["crop"]
			b["grow"] = 0
			b["dry"] = 0
			if id == "bugdoy":
				g.larder["un"] = int(g.larder.get("un", 0)) + 1
			else:
				for n in 2 if id == "uzum" else 1:
					g.pantry.append({"id": id, "day": d + 1})
			g.bank = maxi(0, g.bank - int(g.CROPS[id]["seed"]))
		if got > 0:
			news.append("дехканин собрал урожай: %d" % got)
	return news


# днём работника видно: ходит от грядки к грядке
static func hand(g, lot: Dictionary) -> void:
	if not g.Yard.has(lot, "cot") or not g._is_day():
		return
	var cot: String = lot["blocks"].keys().filter(func(k): return lot["blocks"][k][0] == "cot")[0]
	var at: Vector2 = g.Yard.foot(g, _part(cot) + Vector2i(0, 1)) - Vector2(0, 16)
	var e = g.Strangers._man(g, "citizen2", at.x / TS, at.y / TS, _work, {"dehkan": true, "to": at, "t": 2.0})
	e.nm = "Дехканин Турсун"
	e.robbed = true


static func _work(g, e, dt: float) -> void:
	var j: Dictionary = e.job
	j["t"] -= dt
	if j["t"] <= 0.0:
		j["t"] = randf_range(5.0, 9.0)
		var lot: Dictionary = g.Yard.here(g)
		var list: Array = lot.get("beds", {}).keys()
		if not list.is_empty():
			j["to"] = g.Yard.foot(g, _part(list[randi() % list.size()])) + Vector2(-34, -10)
	e.moving = false
	if e.pos.distance_to(j["to"]) > 16.0:
		e.moving = not g._follow(e, j["to"], 60.0, dt)
		if e.moving:
			return
	e.face = 0.0


# ---------- вид ----------

# чужая земля за межой: бурьян, камни, старый плетень по краю
static func draw_wild(g, c: CanvasItem, lot: Dictionary) -> void:
	var o := Vector2(g.Yard.org(g))
	for y in SIZE.y:
		for x in SIZE.x:
			var k := "%d,%d" % [x, y]
			if k in parts(lot):
				continue
			var r := rect(k)
			Art.wild(c, Rect2((o + Vector2(r.position)) * TS, Vector2(PART) * TS), (x * 7 + y * 3) % 4)


# межа: по клетке плетня на каждую клетку границы, чтобы вор проходил перед ним и за ним
static func fence(g, lot: Dictionary) -> void:
	var o := Vector2(g.Yard.org(g))
	for c: Vector2i in cells(lot):
		for d: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var part := part_of(c + d)
			if part == "" or part in parts(lot):
				continue
			var at: Vector2 = (o + Vector2(c) + {Vector2i.UP: Vector2(0.5, 0.02), Vector2i.DOWN: Vector2(0.5, 1.12), Vector2i.LEFT: Vector2(0.0, 1.0), Vector2i.RIGHT: Vector2(1.0, 1.0)}[d]) * TS
			var side := d.x != 0
			var p := {"name": "block", "block": "", "id": "edge", "pos": at, "cols": [], "los": false, "kind": "deco", "taken": false, "t": 0.0, "label": ""}
			p["draw"] = func(cv, _q): Art.edge(cv, at, side)
			g.props.append(p)
	for q in posts(g, lot):
		var at: Vector2 = q["at"]
		var p := {"name": "block", "block": "", "id": "post", "pos": at + Vector2(0, 1), "cols": [], "los": false, "kind": "deco", "taken": false, "t": 0.0, "label": ""}
		p["draw"] = func(cv, _q): Art.post(cv, at, g.time)
		g.props.append(p)


static func draw_on(g, c: CanvasItem, lot: Dictionary, k: String, at: Vector2, id: String) -> void:
	match id:
		"arable":
			var b := _bed(lot, k)
			g.Stead.Art.crop(c, at, b, g._bed_state(b), g.CROPS, int(b["watered"]) >= g.day_n, g.time)
		"vine":
			var b := _bed(lot, k, "uzum")
			Art.vine(c, at, 3 if g._bed_state(b) == "ripe" else mini(2, int(b["grow"])), g.time)
		"water":
			var side := func(d: Vector2i) -> bool: return lot["blocks"].get("%d,%d" % [_part(k).x + d.x, _part(k).y + d.y], ["", 0])[0] == "water"
			Art.water(c, at, [side.call(Vector2i.UP), side.call(Vector2i.RIGHT), side.call(Vector2i.DOWN), side.call(Vector2i.LEFT)], g.time, _part(k))
		"cot": Art.cot(c, at)
