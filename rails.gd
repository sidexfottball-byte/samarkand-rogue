extends RefCounted
# Рельсы и вагонетка. Рельсы срастаются с соседними сами, повороты тоже. Толкнул — катится клеток восемь; лебёдка на валу рядом
# с рельсами тянет тросом туда и обратно. На остановке вагонетку грузят загрузчик, лента и механизмы, а выгрузчик, ларь и лента
# от неё забирают то, что приехало. Стоит, пока не полна, не пуста или шесть секунд. Вагонетка не деталь, а вещь на рельсах:
# {c: клетка, d: куда смотрит, u: доля пути до следующей клетки, cargo: узелки}. Груз ровно в одном месте, как и на лентах.
const Pix := preload("res://pix.gd")
const F := preload("res://fine.gd")
const TRACK := ["rail", "stop"]
const HOLD := 8              # узелков
const PUSH := 8.0            # клеток от одного толчка
const FAST := 5.0            # клеток в секунду, толкнули
const PULL := [0.0, 2.2, 3.2, 4.2]      # лебёдка на скорости вала
const WAIT := 6.0
const HAND := 0.5            # столько перекладывают узелок
const LIMIT := 12            # столько вагонеток в логове
const WOOD := Color("9a5c38")
const IRON := Color("6f7a8c")

static var carts: Array = []
static var lines: Array = []      # пути: {cells, pull}
static var on := {}               # клетка -> номер пути
static var rider = null           # вагонетка, в которой едет вор
static var pal = null             # а в этой друг по сети. Вдвоём садятся и в одну
static var number := 0            # у каждой вагонетки свой номер, по нему её узнаёт друг
static var folk: Array = []       # где звери: перед ними тормозим
static var bell := 0.0


static func G():
	return load("res://gears.gd")


static func U():
	return load("res://burrow.gd")


static func fresh() -> void:
	carts = []
	lines = []
	on = {}
	rider = null
	pal = null
	folk = []


# ---------- сохранение ----------

static func data() -> Array:
	return carts.map(func(w):
		return {"c": w["c"], "d": w["d"], "i": w["i"], "u": w["u"], "go": w["go"], "left": w["left"], "cargo": w["cargo"], "idle": w["idle"], "hot": w.get("hot", false)})


# другу: откуда и куда поехала и кто сидит. Дорогу между письмами он досчитает сам
static func brief() -> Array:
	return carts.map(func(w):
		var q: Dictionary = w["from"] if w["go"] else {"c": w["c"], "d": w["d"], "i": w["i"], "u": 0.0, "left": 0.0}
		return q.merged({"go": w["go"], "trip": w["trip"], "id": w["id"], "held": w["stuck"], "h": is_same(rider, w), "g": is_same(pal, w), "cargo": w["cargo"].map(func(p): return {"k": p["k"], "id": p["id"], "list": p["list"].slice(0, 2)})}))


# поменялось ли что-то, о чём другу пора написать
static func mark() -> String:
	return "|".join(carts.map(func(w): return "%d:%d:%d%d" % [w["id"], w["trip"], int(is_same(rider, w)), int(is_same(pal, w))]))


# у гостя: письмо хозяина. Кто сел и сошёл, решает хозяин, поэтому сразу двое на одном месте не бывают
static func apply(g, list) -> bool:
	if not list is Array or list.size() > LIMIT:
		return false
	var was := carts
	var sat := rider != null
	carts = []
	rider = null
	pal = null
	for q in list:
		if not q is Dictionary or not str(q.get("c", "")).contains(","):
			continue
		var w := _read(q)
		w["trip"] = int(_num(q, "trip"))
		w["id"] = int(_num(q, "id"))
		w["stuck"] = q.get("held", false) is bool and q.get("held", false)
		for old in was:
			if old["id"] != w["id"]:
				continue
			w["spin"] = old["spin"]
			w["v"] = old["v"]
			w["off"] = old["off"]
			if old["trip"] == w["trip"]:      # эту поездку уже видим
				for part in ["c", "d", "i", "u", "go", "left"]:
					w[part] = old[part]
			else:                             # чуть разошлись: сгладим, а не дёрнем
				var gap: Vector2 = pos(old) - place(w)[0]
				w["off"] = gap if gap.length() < 170.0 else Vector2.ZERO
		carts.append(w)
		if q.get("h", false) is bool and q.get("h", false):
			pal = w
		if q.get("g", false) is bool and q.get("g", false):
			rider = w
	if rider != null and not sat and g.mode == "lair":
		_sit(g, rider)
	elif rider == null and sat:
		off(g)
	return true


static func _read(q: Dictionary) -> Dictionary:
	var w := make(G().key(G().cell(str(q["c"]))), _int(q, "d"))
	w["i"] = _int(q, "i")
	w["u"] = clampf(_num(q, "u"), 0.0, 0.99)
	w["go"] = q.get("go", false) is bool and q.get("go", false)
	w["left"] = clampf(_num(q, "left"), 0.0, PUSH)
	w["idle"] = clampf(_num(q, "idle"), 0.0, WAIT)
	if q.get("hot", false) is bool and q.get("hot", false):
		w["hot"] = true
	if q.get("cargo") is Array:
		for p in q["cargo"].slice(0, HOLD):
			var one: Dictionary = G().Depot.clean(p)
			if not one.is_empty():
				w["cargo"].append(one)
	_from(w)
	return w


static func restore(d) -> void:
	carts = []
	if d is Array:
		for q in d.slice(0, LIMIT):
			if q is Dictionary and str(q.get("c", "")).contains(","):
				carts.append(_read(q))


static func _num(q: Dictionary, k: String) -> float:
	return float(q[k]) if q.get(k) is float or q.get(k) is int else 0.0


static func _int(q: Dictionary, k: String) -> int:
	return posmod(int(_num(q, k)), 4)


static func make(c: String, d: int) -> Dictionary:
	number += 1
	return {"id": number, "stuck": false, "beat": 0.0, "off": Vector2.ZERO, "c": c, "d": d, "i": d, "u": 0.0, "go": false, "left": 0.0, "cargo": [], "idle": 0.0, "t": 0.0, "did": false, "trip": 0, "from": {}, "spin": 0.0, "held": 0.0, "v": 0.0}


static func _from(w: Dictionary) -> void:
	w["from"] = {"c": w["c"], "d": w["d"], "i": w["i"], "u": snappedf(w["u"], 0.01), "left": snappedf(w["left"], 0.01)}


# ---------- пути ----------

static func rebuild() -> void:
	lines = []
	on = {}
	for cells in G()._spread(TRACK):
		for k in cells:
			on[k] = lines.size()
		lines.append({"cells": cells, "pull": 0.0})


static func track(k: String) -> bool:
	return G().kind(k) in TRACK and int(U().lot["blocks"][k][1]) > 0


static func links(k: String) -> Array:
	var gg = G()
	return range(4).filter(func(i): return track(gg.key(gg.cell(k) + gg.DIRS[i])))


static func ahead(k: String, d: int) -> String:
	return G().key(G().cell(k) + G().DIRS[d])


# куда дальше из клетки k, если въехал по направлению d. -1 — тупик
static func exit(k: String, d: int) -> int:
	var to := links(k).filter(func(i): return i != (d + 2) % 4)
	if to.is_empty():
		return -1
	var want := int(G().of(k).get("way", -1)) if G().st.has(k) else -1      # стрелку перевёл вор
	if want in to:
		return want
	return d if d in to else to[0]


static func winches(k: String) -> Array:
	var gg = G()
	return gg.DIRS.map(func(d): return gg.key(gg.cell(k) + d)).filter(func(n): return track(n))


static func _pulls() -> void:
	for l in lines:
		l["pull"] = 0.0
	var gg = G()
	for n in gg.nets:
		for k in n["cells"]:
			if gg.kind(k) != "winch":
				continue
			gg.of(k)["busy"] = false
			for r in winches(k):
				if n["run"] and on.has(r) and not gg.of(k).get("off", false):
					gg.of(k)["busy"] = true
					lines[on[r]]["pull"] = maxf(lines[on[r]]["pull"], PULL[clampi(int(n["speed"]), 1, 3)])


static func pull(k: String) -> float:
	return lines[on[k]]["pull"] if on.has(k) and on[k] < lines.size() else 0.0


# ---------- где она ----------

# место в клетке: в повороте едет по дуге. s — доля клетки, a — откуда въехал, b — куда выедет
static func _spot(k: String, a: int, b: int, s: float) -> Array:
	var gg = G()
	var m: Vector2 = U().foot(gg.cell(k)) - Vector2(0, 24)
	var va := Vector2(gg.DIRS[a])
	var vb := Vector2(gg.DIRS[b])
	if a == b or a == (b + 2) % 4:
		return [m + vb * (s - 0.5) * 48.0, vb]
	var mid := m - va * 24.0 + vb * 24.0      # центр дуги
	var ang := s * PI / 2.0
	return [mid - vb * 24.0 * cos(ang) + va * 24.0 * sin(ang), (va * cos(ang) + vb * sin(ang))]


static func place(w: Dictionary) -> Array:
	if float(w["u"]) < 0.5:
		return _spot(w["c"], w["i"], w["d"], 0.5 + float(w["u"]))
	var n := ahead(w["c"], w["d"])
	var out := exit(n, w["d"])
	return _spot(n, w["d"], w["d"] if out < 0 else out, float(w["u"]) - 0.5)


static func pos(w: Dictionary) -> Vector2:
	return place(w)[0] + w["off"]


static func at(k: String) -> Dictionary:
	for w in carts:
		if w["c"] == k:
			return w
	return {}


# стоит на этой остановке и готова к погрузке
static func standing(k: String) -> Dictionary:
	var w := at(k)
	return w if not w.is_empty() and not w["go"] else {}


# ---------- ход ----------

static func start(w: Dictionary, d: int, left: float) -> bool:
	var ways := links(w["c"])
	if not d in ways:
		return false
	w["d"] = d
	var back := ways.filter(func(i): return i != d)      # въезжала с другой стороны поворота
	w["i"] = d if (d + 2) % 4 in ways or back.is_empty() else (int(back[0]) + 2) % 4
	w["go"] = true
	w["left"] = left
	w["held"] = 0.0
	w["stuck"] = false
	w["trip"] = int(w["trip"]) + 1
	for p in w["cargo"]:
		p.erase("here")
	_from(w)
	return true


# сама, под лебёдкой: вперёд, а в тупике назад
static func depart(w: Dictionary) -> bool:
	var d := exit(w["c"], w["i"])
	return start(w, d if d >= 0 else (int(w["i"]) + 2) % 4, 0.0)


static func halt(w: Dictionary) -> void:
	w["go"] = false
	w["u"] = 0.0
	w["i"] = w["d"]
	w["v"] = 0.0
	w["left"] = 0.0
	w["idle"] = 0.0
	w["t"] = 0.0
	w["did"] = false
	w["trip"] = int(w["trip"]) + 1


static func _turn_back(w: Dictionary) -> void:
	if float(w["u"]) > 0.0:
		w["c"] = ahead(w["c"], w["d"])
		w["u"] = 1.0 - float(w["u"])
	w["d"] = (int(w["d"]) + 2) % 4
	w["i"] = w["d"]
	w["held"] = 0.0
	w["trip"] = int(w["trip"]) + 1
	_from(w)


static func step(g, dt: float) -> void:
	_pulls()
	for w in carts.duplicate():
		if not track(w["c"]):
			derail(g, w)
			continue
		if w["go"] and not track(ahead(w["c"], w["d"])):
			halt(w)
		if w["go"]:
			_roll(g, w, dt)
			continue
		var tug := pull(w["c"])
		w["idle"] = float(w["idle"]) + dt
		if G().kind(w["c"]) == "stop":
			_serve(g, w, dt)
			var done: bool = w["did"] and w["idle"] > 0.8 and (w["cargo"].is_empty() or full(w))
			if tug > 0.0 and (done or w["idle"] >= WAIT):
				depart(w)
		elif tug > 0.0 and w["idle"] > 1.0:
			depart(w)


static func _roll(g, w: Dictionary, dt: float) -> void:
	var tug := pull(w["c"])
	var what := _in_way(g, w)
	w["beat"] = float(w["beat"]) + dt
	if w["stuck"] != (what != "") or w["beat"] > 1.0:      # другу: встала, поехала дальше, и раз в секунду где она
		w["stuck"] = what != ""
		w["beat"] = 0.0
		w["trip"] = int(w["trip"]) + 1
		_from(w)
	if what != "":
		w["v"] = 0.0
		w["held"] = float(w["held"]) + dt
		if what == "cart" and w["held"] > 1.5:
			if tug > 0.0:
				_turn_back(w)
			else:
				w["left"] = 0.0
				_turn_back(w)
		elif what != "cart" and tug <= 0.0 and w["held"] > 1.5:      # толкнули, а дорогу занял зверь: силы кончились
			w["left"] = 0.0
		return
	w["held"] = 0.0
	var top: float = tug if tug > 0.0 else clampf(float(w["left"]) * 1.6, 1.0, FAST)
	w["v"] = move_toward(float(w["v"]), top, dt * 9.0) if dt < 0.5 else top
	var way: float = w["v"] * dt
	w["spin"] = fposmod(float(w["spin"]) + way * 6.0, 8.0)
	while way > 0.0 and w["go"]:
		var room := 1.0 - float(w["u"])
		if way < room:
			w["u"] = float(w["u"]) + way
			break
		way -= room
		w["c"] = ahead(w["c"], w["d"])
		w["u"] = 0.0
		w["left"] = maxf(0.0, float(w["left"]) - 1.0)
		w["i"] = w["d"]
		var next := exit(w["c"], w["d"])
		if G().kind(w["c"]) == "stop" or tug <= 0.0 and float(w["left"]) <= 0.0:
			halt(w)
			_ring(g, w)
		elif next >= 0:
			w["d"] = next
		elif tug > 0.0:
			w["d"] = (int(w["d"]) + 2) % 4
			w["i"] = w["d"]
		else:
			halt(w)
			_ring(g, w)
		if w["go"] and taken(w, ahead(w["c"], w["d"])):
			break
	if near(g) and not is_same(rider, w):
		bell -= dt
		if bell <= 0.0:
			bell = 0.42
			g._sfx("creak", null, -26.0)


static func near(g) -> bool:
	return g.mode == "lair" and not G().out


static func _ring(g, w: Dictionary) -> void:
	if near(g):
		g._sfx("gear" if G().kind(w["c"]) == "stop" else "thud", null, -14.0)


# клетку занимает одна: в ней стоит или к ней уже едет другая
static func taken(w: Dictionary, n: String) -> bool:
	return carts.any(func(q): return not is_same(q, w) and (q["c"] == n or q["go"] and float(q["u"]) > 0.0 and ahead(q["c"], q["d"]) == n))


# что впереди: человек, зверь или другая вагонетка
static func _in_way(g, w: Dictionary) -> String:
	var n := ahead(w["c"], w["d"])
	if float(w["u"]) <= 0.0 and taken(w, n):
		return "cart"
	var all: Array = folk.duplicate() if near(g) else []
	if near(g) and rider == null:
		all.append(g.den.pos - Vector2(0, 8))
	if pal == null and guest_home(g):
		all.append(g.net.ghost.pos - Vector2(0, 8))
	if all.is_empty():
		return ""
	var here := place(w)
	var nose: Vector2 = here[0] + here[1] * 40.0
	for p: Vector2 in all:
		if p.distance_to(nose) < 25.0:
			return "folk"
	return ""


# друг сейчас в этом логове, даже если хозяин в городе
static func guest_home(g) -> bool:
	return not g.foreign and g.net.with_friend() and g.net.ghost != null and g.net.ghost_at["place"] == g.net.Place.LAIR


# у друга: только видно, без груза и решений
static func ghost(dt: float) -> void:
	_pulls()
	for w in carts:
		w["off"] = w["off"].lerp(Vector2.ZERO, minf(1.0, dt * 7.0)) if w["off"].length() > 0.4 else Vector2.ZERO
		if w["go"] and not w["stuck"] and track(w["c"]) and track(ahead(w["c"], w["d"])):
			_drift(w, dt)


static func _drift(w: Dictionary, dt: float) -> void:
	var tug := pull(w["c"])
	w["v"] = move_toward(float(w["v"]), tug if tug > 0.0 else clampf(float(w["left"]) * 1.6, 1.0, FAST), dt * 9.0)
	w["spin"] = fposmod(float(w["spin"]) + w["v"] * dt * 6.0, 8.0)
	w["u"] = float(w["u"]) + w["v"] * dt
	if w["u"] < 1.0:
		return
	w["c"] = ahead(w["c"], w["d"])
	w["u"] = float(w["u"]) - 1.0
	w["left"] = maxf(0.0, float(w["left"]) - 1.0)
	w["i"] = w["d"]
	var next := exit(w["c"], w["d"])
	if G().kind(w["c"]) == "stop" or tug <= 0.0 and (float(w["left"]) <= 0.0 or next < 0):
		w["go"] = false
		w["u"] = 0.0
	else:
		w["d"] = next if next >= 0 else (int(w["d"]) + 2) % 4
		if next < 0:
			w["i"] = w["d"]


# ---------- остановка ----------

static func full(w: Dictionary) -> bool:
	return w["cargo"].size() >= HOLD and w["cargo"].all(func(p): return p.get("here", false))


static func can_take(n: String) -> bool:
	var w := standing(n)
	return not w.is_empty() and w["cargo"].size() < HOLD


# узелок кладут в вагонетку. false — её нет или она полна
static func accept(n: String, p: Dictionary) -> bool:
	var w := standing(n)
	if w.is_empty():
		return false
	var many: int = p["list"].size()
	for q in w["cargo"]:
		if q.get("here", false) and String(p["id"]).begins_with("mat:") and q["id"] == p["id"] and q.get("fresh", false) == p.get("fresh", false) and q["list"].size() + many <= G().Depot.BUNDLE:
			q["list"].append_array(p["list"])
			_did(w)
			return true
	if w["cargo"].size() >= HOLD:
		return false
	p = p.duplicate()
	p["here"] = true      # погрузили здесь, здесь и не выгрузят
	w["cargo"].append(p)
	_did(w)
	return true


static func _did(w: Dictionary) -> void:
	w["did"] = true
	w["idle"] = 0.0
	w["trip"] = int(w["trip"]) + 1


# выгружают соседи: ларь, выгрузчик, сортировщик, печь, толчея и лента, что ведёт прочь
static func _serve(g, w: Dictionary, dt: float) -> void:
	w["t"] = float(w["t"]) + dt
	if w["t"] < HAND:
		return
	var gg = G()
	for i in 4:
		var n := ahead(w["c"], i)
		var id: String = gg.kind(n)
		if not (id in ["bunker", "unloader", "sorter", "lift"] or id in gg.EATS or id == "belt" and gg.way(n) == gg.DIRS[i]):
			continue
		if id != "bunker" and not gg.runs(n) and not id in gg.EATS:
			continue
		for p in w["cargo"]:
			if p.get("here", false):
				continue
			var r := String(p["id"]).trim_prefix("mat:")
			if id in gg.EATS and not gg.Foundry.likes(id, gg.of(n), r):
				continue
			var was: int = p["list"].size()
			var gave: bool = gg.Depot.accept(g, n, p, gg.DIRS[i])
			if gave:
				w["cargo"].erase(p)
			if gave or p["list"].size() < was:
				w["t"] = 0.0
				_did(w)
				if near(g):
					g._sfx("stick", null, -18.0)
				gg.Depot._mark(g)
				return


# ---------- поставить и снять ----------

static func can_put(c: Vector2i) -> bool:
	var k: String = G().key(c)
	return track(k) and at(k).is_empty() and carts.size() < LIMIT


static func put(g, c: Vector2i) -> void:
	var k: String = G().key(c)
	var ways := links(k)
	carts.append(make(k, 0 if ways.is_empty() else int(ways[0])))
	g._sfx("thud", null, -4.0)


static func home(g, w: Dictionary) -> void:
	for p in w["cargo"]:
		p.erase("here")
		G().Depot.home(g, p)
	w["cargo"] = []
	w["trip"] = int(w["trip"]) + 1


# вагонетка снова вещь в сумке, груз дома
static func lift(g, w: Dictionary) -> void:
	if is_same(rider, w):
		off(g)
	if is_same(pal, w):      # друга ссадит письмо
		pal = null
	home(g, w)
	carts.erase(w)
	g.Pouch.Hoard.add(g, "cart")


static func derail(g, w: Dictionary) -> void:
	lift(g, w)
	if near(g):
		g._lair_say("Рельсы убрали: вагонетка снова в сумке, груз дома.")


# рельс переставили вместе с вагонеткой
static func moved(from: String, to: String) -> void:
	for w in carts:
		if w["c"] == from:
			w["c"] = to
			if w["go"]:
				halt(w)


# ---------- прокатиться ----------

static func ride(g, w: Dictionary) -> bool:
	if g.foreign:
		return ask(g, "ride", w)
	rider = w
	_sit(g, w)
	return true


static func _sit(g, w: Dictionary) -> void:
	g.Cosy.seat = {"id": "cart", "at": pos(w), "back": g.den.pos, "t": 0.0, "view": PI / 2.0, "high": 0.0, "tea": false}
	g.den.pos = pos(w)
	g._sfx("rustle", null, -8.0)


# ---------- вдвоём: гость просит, хозяин делает ----------

static func ask(g, what: String, w: Dictionary, d := 0) -> bool:
	g.net.yard.op({"op": "cart", "do": what, "n": w["id"], "d": d})
	return true


static func answer(g, q: Dictionary) -> void:
	if g.foreign or not guest_home(g):
		return
	var id := int(_num(q, "n"))
	var list := carts.filter(func(w): return w["id"] == id)
	if str(q.get("do", "")) == "off":
		pal = null
	elif not list.is_empty():
		match str(q.get("do", "")):
			"ride":
				if pal == null:
					pal = list[0]
			"push":
				if _int(q, "d") in links(list[0]["c"]):
					_push(g, list[0], _int(q, "d"))
			"go":
				if is_same(pal, list[0]):
					steer(g, pal, _int(q, "d"))


# друг ушёл из логова или пропал: место свободно, вагонетка доедет сама
static func check(g) -> void:
	if pal != null and (not guest_home(g) or not carts.any(func(w): return is_same(w, pal))):
		pal = null


# едущий правит: стоит — оттолкнулся, едет — подтолкнул или затормозил
static func steer(g, w: Dictionary, d: int) -> void:
	if not w["go"]:
		if start(w, d, PUSH) and near(g):
			g._sfx("creak", null, -12.0)
	elif d == w["d"] and float(w["left"]) < PUSH - 1.0:
		_left(w, PUSH)
	elif d == (int(w["d"]) + 2) % 4 and pull(w["c"]) <= 0.0 and float(w["left"]) > 1.0:
		_left(w, 1.0)


static func _left(w: Dictionary, n: float) -> void:
	w["left"] = n
	w["trip"] = int(w["trip"]) + 1
	_from(w)


# кадр в пути. true — едет дальше
static func ride_tick(g, dt: float) -> bool:
	g.Cosy.seat["t"] += dt
	if rider == null or not rider in carts:
		off(g)
		return false
	g.den.pos = pos(rider)
	g.den.motion = Vector2.ZERO
	var m: Vector2 = g.inp["move"]
	if m.length() > 0.4:      # стоит — оттолкнулся, едет — подтолкнул или затормозил
		var d := posmod(roundi(m.angle() / (PI / 2.0)), 4)
		if not g.foreign:
			steer(g, rider, d)
		elif g.Cosy.seat["t"] > float(g.Cosy.seat.get("said", 0.0)):
			g.Cosy.seat["said"] = g.Cosy.seat["t"] + 0.2
			ask(g, "go", rider, d)
	if g.Cosy.seat["t"] > 0.3 and g.inp.get("interact", false):
		if g.foreign:      # сойдёт, когда ответит хозяин
			g.Cosy.seat["t"] = 0.0
			ask(g, "off", rider)
		else:
			off(g)
		for k in ["interact", "throw", "left_click", "attack", "steal2"]:
			g.inp[k] = false
		return g.foreign
	return true


# сошёл рядом с рельсами
static func off(g) -> void:
	var p: Vector2 = pos(rider) if rider != null else g.den.pos
	var back: Vector2 = g.Cosy.seat.get("back", p)
	rider = null
	if g.Cosy.seat.get("id", "") == "cart":
		g.Cosy.seat = {}
	g.den.pos = back
	for far in [44.0, 62.0]:
		for d: Vector2 in [Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			if U().clear_at(p + d * far) and U().clear_at(p + d * far * 0.6):
				g.den.pos = p + d * far
				return


# ---------- под рукой ----------

static func solid(w: Dictionary) -> Rect2:
	return Rect2(pos(w) - Vector2(23, 14), Vector2(46, 28))


static func objects(g) -> Array:
	var out := []
	for w in carts:
		if is_same(rider, w):
			out.append({"kind": "cart", "cart": w, "pos": pos(w) + Vector2(0, 15), "r": 0.0})
			continue
		var p := pos(w)
		var o := {"kind": "cart", "cart": w, "pos": p + Vector2(0, 15), "near": p, "r": 62.0, "keep": true, "fail": "Тупик", "verb": "толкнуть", "alt": "прокатиться", "solid": solid(w),
			"act": func(): return shove(g, w), "alt_act": func(): return ride(g, w)}
		o["info"] = word(w)
		if is_same(pal, w):
			o["alt"] = "сесть рядом"
		if not w["cargo"].is_empty() and not w["go"] and not g.foreign:
			o["cover"] = "забрать груз"
			o["cover_act"] = func():
				home(g, w)
				g._sfx("stick", null, -6.0)
				g._save()
		out.append(o)
	return out


static func word(w: Dictionary) -> String:
	var tug := pull(w["c"])
	var n: int = w["cargo"].size()
	var load_ := "пустая" if n == 0 else "груз %d из %d" % [n, HOLD]
	if w["go"]:
		return load_ + (" · ждёт, пока сойдут с рельсов" if float(w["held"]) > 0.3 else " · едет")
	if G().kind(w["c"]) == "stop":
		return load_ + (" · грузится" if w["did"] and n > 0 else (" · на остановке" if tug > 0.0 else " · лебёдки нет, толкай"))
	return load_ + (" · трогается" if tug > 0.0 else " · стоит")


# в ту сторону, куда вор смотрит на неё
static func shove(g, w: Dictionary) -> bool:
	var v: Vector2 = pos(w) - (g.den.pos - Vector2(0, 8))
	var best := -1
	var top := -9.0
	for i in links(w["c"]):
		var k: float = v.normalized().dot(Vector2(G().DIRS[i]))
		if k > top:
			top = k
			best = i
	if best < 0:
		return false
	g.den.face = v
	if g.foreign:
		return ask(g, "push", w, best)
	_push(g, w, best)
	return true


static func _push(g, w: Dictionary, best: int) -> void:
	if w["go"]:
		if (int(w["d"]) + 2) % 4 == best and pull(w["c"]) <= 0.0:
			_turn_back(w)
		_left(w, PUSH)
	else:
		start(w, best, PUSH)
	if near(g):
		g._sfx("creak", null, -8.0)
		g._save()


static func object(g, k: String, id: String, o: Dictionary) -> void:
	var q: Dictionary = G().of(k)
	match id:
		"winch":
			var near_: Array = winches(k)
			if G().runs(k):
				o["info"] = "ставь вплотную к рельсам" if near_.is_empty() else ("тянет трос" if q.get("busy", false) and not q.get("off", false) else "отдыхает")
			o["verb"] = "отпустить трос" if not q.get("off", false) else "тянуть трос"
			o["act"] = func():
				q["off"] = not q.get("off", false)
				g._sfx("gear", null, -6.0)
				g._save()
				return true
		"rail", "stop":
			var ways := links(k)
			var empty := carts.is_empty()
			o["r"] = 26.0 if id == "stop" or empty or ways.size() > 2 else 0.0      # простой рельс не лезет с подсказкой
			o["verb"] = "рельсы" if id == "rail" else "остановка"
			o["info"] = "поставь на них вагонетку" if empty else ("лебёдка тянет" if pull(k) > 0.0 else "толкай вагонетку или поставь рядом лебёдку на вал")
			if id == "stop":
				o["info"] = "рядом ставь загрузчик, выгрузчик, ларь или ленту" if not near_any(k) else ("ждёт вагонетку" if standing(k).is_empty() else word(standing(k)))
			if ways.size() > 2:
				var now := int(q.get("way", -1))
				o["verb"] = "стрелка: " + ("прямо" if not now in ways else ["вправо", "вниз", "влево", "вверх"][now])
				o["info"] = "перевести"
				o["act"] = func():
					var i := ways.find(now) + 1
					if i >= ways.size():
						q.erase("way")
					else:
						q["way"] = ways[i]
					g._sfx("gear", null, -6.0)
					g._save()
					return true


static func near_any(k: String) -> bool:
	return range(4).any(func(i): return G().kind(ahead(k, i)) in ["loader", "unloader", "bunker", "belt", "sorter", "drill", "saw", "press", "furnace", "cauldron", "lift"])


# ---------- рисунки ----------

static func A():
	return load("res://gears_art.gd")


# рельсы: шпалы и две нитки; n — на сколько прошёл трос, -1 троса нет
static func rail(sides: Array, stop: bool, n: int) -> Image:
	var i := F.blank(32, 32)
	var ways := range(4).filter(func(q): return sides[q])
	var paths := []
	if ways.size() < 2:
		paths = [[0, 2] if ways.is_empty() or int(ways[0]) % 2 == 0 else [1, 3]]
	elif ways.size() == 2:
		paths = [ways]
	else:
		for q in 2:
			if q in ways and q + 2 in ways:
				paths.append([q, q + 2])
		for q in ways:
			if not (q + 2) % 4 in ways:
				paths.append([q, (int(q) + 1) % 4])
				paths.append([q, (int(q) + 3) % 4])
	if stop:
		F.box(i, 1, 1, 30, 30, F.INK)
		F.box(i, 2, 2, 28, 28, F.tone(Color("a89a88"), 0.0))
		F.box(i, 2, 2, 28, 1, F.tone(Color("a89a88"), 0.4))
		for q in [[2, 15, 28, 1], [15, 2, 1, 28]]:
			F.box(i, q[0], q[1], q[2], q[3], F.tone(Color("a89a88"), -0.25))
	for pass_ in 3:
		for p in paths:
			for y in 32:
				for x in 32:
					var w := _along(p, x, y)
					if w.is_empty():
						continue
					var side: float = w[1]
					var t: float = w[0]
					if pass_ == 0:
						if absf(side) < 11.0 and posmod(int(t), 8) < 5:
							var edge: bool = absf(side) > 10.0 or posmod(int(t), 8) in [0, 4]
							i.set_pixel(x, y, F.INK if edge else F.tone(WOOD, 0.12 - 0.02 * posmod(int(t), 8) + (F.h(x / 3, y, 71) - 0.5) * 0.2))
					elif pass_ == 1:
						var off := absf(absf(side) - 6.5)
						if off < 2.0:
							i.set_pixel(x, y, F.INK)
						if off < 1.1:
							i.set_pixel(x, y, F.tone(IRON, 0.5 if side < 0.0 or off < 0.4 else 0.2))
					elif n >= 0 and absf(side) < 1.2:
						i.set_pixel(x, y, F.tone(Color("c8a878"), 0.3 if posmod(int(t) - n, 8) < 4 else -0.35))
	if ways.size() == 1 and not stop:      # тупик: упор
		var e: int = (int(ways[0]) + 2) % 4
		var r: Rect2i = [Rect2i(26, 5, 5, 22), Rect2i(5, 26, 22, 5), Rect2i(1, 5, 5, 22), Rect2i(5, 1, 22, 5)][e]
		i.fill_rect(r, F.INK)
		i.fill_rect(r.grow(-1), F.tone(WOOD, 0.3))
	if stop:
		for q in [[2, 2], [26, 2], [2, 26], [26, 26]]:
			F.box(i, q[0], q[1], 4, 4, F.INK)
			F.box(i, q[0] + 1, q[1] + 1, 2, 2, F.GOLD)
	return i


# [сколько прошли вдоль, насколько в стороне] или пусто
static func _along(p: Array, x: int, y: int) -> Array:
	var a: int = mini(p[0], p[1])
	var b: int = maxi(p[0], p[1])
	if b - a == 2:
		return [float(x), y - 15.5] if a == 0 else [float(y), x - 15.5]
	# дуга вокруг угла между сторонами
	var c := Vector2(31.5 if 0 in p else -0.5, 31.5 if 1 in p else -0.5)
	var v := Vector2(x, y) - c
	var r := v.length()
	if r > 28.0:
		return []
	return [absf(Vector2(absf(v.x), absf(v.y)).angle()) * 16.0 + 0.01, r - 16.0]


static func winch(n: int) -> Image:
	var i := F.blank(38, 40)
	for x in [2, 30]:      # стойки
		F.box(i, x, 8, 6, 31, F.INK)
		F.box(i, x + 1, 9, 4, 29, F.tone(WOOD, 0.1))
		F.box(i, x + 1, 9, 1, 29, F.tone(WOOD, 0.4))
	F.box(i, 1, 33, 36, 6, F.INK)
	F.box(i, 2, 34, 34, 4, F.tone(WOOD, -0.1))
	F.box(i, 2, 34, 34, 1, F.tone(WOOD, 0.35))
	F.box(i, 7, 12, 24, 17, F.INK)      # барабан с тросом
	for y in range(13, 28):
		for x in range(8, 30):
			var k := (y - 13) / 14.0
			var coil := posmod(x * 2 + y + n, 8) < 2
			i.set_pixel(x, y, F.tone(Color("c8a878"), 0.4 - k * 0.85 - (0.3 if coil else 0.0)))
	for x in [7, 28]:
		F.box(i, x, 10, 3, 21, F.INK)
		F.box(i, x + 1, 11, 1, 19, F.tone(IRON, 0.4))
	return i


# вагонетка: side — боком к нам, back — задняя стенка и дно, иначе передняя стенка с колёсами
static func body(side: bool, back: bool, n: int) -> Image:
	var w := 36 if side else 30
	var i := F.blank(w + 2, 34)
	if back:
		F.box(i, 1, 3, w, 17, F.INK)
		F.box(i, 2, 4, w - 2, 15, F.tone(WOOD, -0.5))
		F.box(i, 1, 3, w, 5, F.INK)
		F.box(i, 2, 4, w - 2, 3, F.tone(WOOD, 0.02))
		F.box(i, 2, 4, w - 2, 1, F.tone(WOOD, 0.3))
		return i
	for x in ([6, w - 7] if side else [3, w - 3]):      # колёса
		if side:
			F.ell(i, x + 1.0, 28.0, 5, 5, F.INK)
			F.ell(i, x + 1.0, 28.0, 4, 4, F.tone(IRON, 0.1))
			for q in 2:
				var v := Vector2.from_angle(n * PI / 8.0 + q * PI / 2.0) * 3.4
				F.line(i, Vector2(x + 1, 28) - v, Vector2(x + 1, 28) + v, 1, F.tone(IRON, 0.6))
			F.px(i, x + 1, 28, F.GOLD)
		else:
			F.box(i, x - 1, 24, 5, 9, F.INK)
			F.box(i, x, 25, 3, 7, F.tone(IRON, 0.1))
			F.box(i, x, 25 + (n % 4) * 2, 3, 1, F.tone(IRON, 0.6))
	F.box(i, 1, 14, w, 13, F.INK)
	for y in range(15, 26):
		for x in range(2, w):
			var plank := (y - 15) % 4 == 3
			i.set_pixel(x, y, F.tone(WOOD, -0.25 if plank else 0.24 - (y - 15) * 0.03 - x * 0.004))
	F.box(i, 2, 14, w - 2, 1, F.tone(WOOD, 0.5))
	for x in [4, w - 6]:      # железные полосы
		F.box(i, x, 14, 4, 13, F.INK)
		F.box(i, x + 1, 14, 2, 12, F.tone(IRON, 0.3))
		F.px(i, x + 1, 16, F.GOLD)
		F.px(i, x + 1, 23, F.GOLD)
	return i


static func icon(id: String) -> Image:
	match id:
		"rail": return rail([true, false, true, false], false, -1)
		"stop": return rail([true, false, true, false], true, -1)
		"winch": return winch(0)
	var i := body(true, true, 0)
	i.blend_rect(body(true, false, 1), Rect2i(0, 0, 38, 34), Vector2i.ZERO)
	return i


static func ground(g, c: CanvasItem, k: String, at_: Vector2, id: String) -> void:
	var sides := range(4).map(func(i): return track(ahead(k, i)))
	var n := int(g.time * pull(k) * 14.0) % 8 if pull(k) > 0.0 else -1
	var stop := id == "stop"
	A().flat(c, A().tex("rail%s%s%d" % [A()._bits(sides), stop, n], func(): return rail(sides, stop, n)), at_)
	var way := int(G().of(k).get("way", -1)) if G().st.has(k) else -1
	if way >= 0 and sides.count(true) > 2:      # куда переведена стрелка
		var m := at_ - Vector2(0, 24)
		var v := Vector2(G().DIRS[way])
		c.draw_colored_polygon(PackedVector2Array([m + v * 11.0, m + v.orthogonal() * 6.0 - v * 2.0, m - v.orthogonal() * 6.0 - v * 2.0]), Color("ffe08a"))


static func stand(g, c: CanvasItem, k: String, at_: Vector2) -> void:
	var go: bool = G().of(k).get("busy", false) and G().runs(k)
	var n := int(g.time * 10.0 * G().net_of(k).get("speed", 1)) % 8 if go else 0
	for r in winches(k):      # трос уходит под рельсы
		var v := Vector2(G().DIRS[G().DIRS.find(G().cell(r) - G().cell(k))])
		var a := at_ + Vector2(0, -26)
		var b := at_ - Vector2(0, 24) + v * 46.0
		c.draw_line(a, b, Color("241a2b"), 4.5)
		c.draw_line(a, b, Color("c8a878"), 2.0)
		if go:
			for x in 3:
				c.draw_circle(a.lerp(b, fposmod(g.time * 1.8 + x / 3.0, 1.0)), 2.0, Color("fff0d0"))
	A().put(c, A().tex("winch%d" % n, func(): return winch(n)), at_)


# вагонетка целиком: дно, груз или вор, передняя стенка
static func draw(g, c: CanvasItem, w: Dictionary) -> void:
	var here := place(w)
	var p: Vector2 = pos(w)
	var v: Vector2 = here[1]
	var side := absf(v.x) > 0.7
	var n := int(w["spin"]) if v.x >= 0.0 else 7 - int(w["spin"])
	var shake := Vector2(0, -1.0 if w["go"] and float(w["v"]) > 0.5 and int(float(w["u"]) * 6.0) % 3 == 0 else 0.0)
	var low := p + Vector2(0, 14) + shake
	Pix.shadow(c, p + Vector2(0, 10), 30.0, 0.42)
	A().put(c, A().tex("cart_b%s" % side, func(): return body(side, true, 0)), low)
	var me := is_same(rider, w)
	var two: bool = is_same(pal, w) and g.net.ghost != null
	var bed := low + Vector2(0, -28)
	if me or two:
		for q in w["cargo"].slice(0, 2):      # груз сдвинут к бортам
			G().Art.parcel(g, c, bed + Vector2(-17 if q == w["cargo"][0] else 17, -4), q)
		var look := v.angle() if w["go"] else PI / 2.0
		var up := low + Vector2(0, 7)
		var gap := Vector2(12.0, 0) if me and two else Vector2.ZERO      # хозяин слева, гость справа, у обоих на экране одинаково
		if g.foreign:
			gap = -gap
		var seat := func(at_: Vector2, n_: int): g._spr_rig_clip(g._hero_style(), look, "breathe", (int(g.time * 8.0) + n_) % 16, at_, low.y - 18.0)
		if two:
			g.net.as_ghost(g, func(): seat.call(up + gap, 7))
			g.net.den.name_over(g, c, p + gap + Vector2(0, 8))
		if me:
			seat.call(up - gap, 0)
		if float(w["v"]) > 2.0 and w["go"]:      # ветер
			for x in 4:
				var t := fposmod(g.time * 2.4 + x * 0.27, 1.0)
				var o := v.orthogonal() * (x * 12.0 - 18.0) - v * (10.0 + t * 34.0) + Vector2(0, -34)
				c.draw_line(low + o, low + o - v * 11.0, Color(1, 1, 1, 0.4 * (1.0 - t)), 1.5)
	else:
		for x in w["cargo"].size():
			G().Art.parcel(g, c, bed + Vector2(-13.5 + (x % 4) * 9.0 if side else -10.0 + (x % 4) * 7.0, -8.0 + (x / 4) * 7.0 - (x % 2) * 2.0), w["cargo"][x])
	A().put(c, A().tex("cart_f%s%d" % [side, n if side else n % 4], func(): return body(side, false, n)), low)
