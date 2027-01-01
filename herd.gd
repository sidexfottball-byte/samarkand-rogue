extends RefCounted
# Скотный двор: корова, коза, каракулевая овца и куры, а ещё осёл, лошадь, верблюд, гусь, фазан и кролик (zoo.gd). Дома живут в хлеву (деталь «byre», постройка estate.gd), с утра их кормят,
# а на другой день доят, стригут и собирают яйца. Чужие куры, козы и корова ходят по кишлаку и махалле: курицу можно поймать, корову подоить.
# Зверей не режут и они не гибнут: голодные просто ничего не дают.
const TS := 48.0
const Pix := preload("res://pix.gd")
const Mob := preload("res://mob3d.gd")
const Places := preload("res://places.gd")
const Talk := preload("res://talk.gd")
const F := preload("res://fine.gd")
const Zoo := preload("res://zoo.gd")
# give — что даёт, n — сколько, every — раз в сколько сытых дней
const KIND := {
	"hen": {"name": "Курица", "acc": "курицу", "price": 14, "give": "tuxum", "n": 2, "every": 1, "do": "собрать яйца", "say": "Ко-ко-ко!", "size": 9.0, "what": "два яйца в день"},
	"goat": {"name": "Коза", "acc": "козу", "price": 60, "give": "sut", "n": 1, "every": 1, "do": "подоить козу", "say": "Ме-е!", "size": 17.0, "what": "кувшин молока в день"},
	"sheep": {"name": "Овца", "acc": "овцу", "price": 55, "give": "jun", "n": 2, "every": 3, "do": "остричь овцу", "say": "Бе-е…", "size": 17.0, "what": "шерсть раз в три дня"},
	"cow": {"name": "Корова", "acc": "корову", "price": 130, "give": "sut", "n": 3, "every": 1, "do": "подоить корову", "say": "Му-у!", "size": 30.0, "what": "три кувшина молока в день"},
	"goose": {"name": "Гусь", "acc": "гуся", "price": 34, "give": "par", "n": 1, "every": 2, "do": "собрать пух", "say": "Га-га-га!", "size": 13.0, "what": "пух раз в два дня, при нём воришки заходят реже"},
	"rabbit": {"name": "Кролик", "acc": "кролика", "price": 24, "give": "par", "n": 1, "every": 2, "do": "вычесать кролика", "say": "Фыр!", "size": 10.0, "what": "мягкий пух раз в два дня"},
	"pheasant": {"name": "Фазан", "acc": "фазана", "price": 48, "give": "pat", "n": 1, "every": 3, "do": "собрать перья", "say": "Кох-кох!", "size": 11.0, "what": "перо раз в три дня, на него ходят смотреть богатые"},
	"donkey": {"name": "Осёл", "acc": "осла", "price": 95, "give": "", "n": 0, "every": 9999, "do": "", "say": "Иа! Иа!", "size": 26.0, "what": "поит грядки по утрам и возит груз"},
	"horse": {"name": "Лошадь", "acc": "лошадь", "price": 190, "give": "qimiz", "n": 1, "every": 1, "do": "подоить лошадь", "say": "Фыр-р…", "size": 28.0, "what": "кумыс каждый день, и верхом быстрее всех"},
	"camel": {"name": "Верблюд", "acc": "верблюда", "price": 230, "give": "jun", "n": 3, "every": 3, "do": "вычесать верблюда", "say": "Ф-фр…", "size": 34.0, "what": "много шерсти раз в три дня, везёт больше всех"}}
const CAP := 12                      # мест в самом большом хлеву; лошадь и верблюд занимают по два (Zoo.PLACES)
const CAPS := [4, 8, CAP]
const BACK := 5                      # пойманную курицу хозяева заводят снова через столько дней
const SHY := 86.0
# чужая живность: вид, клетка, сколько голов
const WILD := {"village": [["hen", 49.0, 11.6, 4], ["cock", 50.0, 12.4, 1], ["hen", 12.4, 12.6, 3], ["goat", 41.0, 34.0, 3], ["cow", 47.0, 37.0, 1], ["hen", 27.0, 20.6, 3], ["goose", 44.0, 24.0, 3], ["rabbit", 8.0, 34.0, 2], ["pheasant", 54.0, 30.0, 2], ["rabbit", 55.0, 9.0, 1]],
	"mahalla": [["hen", 24.0, 22.0, 4], ["cock", 25.0, 23.0, 1], ["goat", 34.0, 30.0, 1]], "slums": [["hen", 20.0, 24.0, 3]], "craft": [["hen", 26.0, 34.0, 3]]}
const STALL := Vector2(22.6, 43.5)

static var own: Array = []           # {kind, fed, n, ready}
static var took := {}                # чужое: «место:номер» → день
static var live := {}                # где кто стоит: номер → {pos, to, t, walk, way}
static var pats: Array = []


static func data() -> Dictionary:
	return {"own": own, "took": took}


static func restore(d) -> void:
	own = []
	took = {}
	live = {}
	if not d is Dictionary:
		return
	if d.get("own") is Array:
		for a in d["own"]:
			if a is Dictionary and KIND.has(String(a.get("kind", ""))) and own.size() < CAP and Zoo.full(own) + Zoo.bulk(String(a["kind"])) <= CAP:
				own.append({"kind": String(a["kind"]), "fed": int(a.get("fed", 0)), "n": clampi(int(a.get("n", 0)), 0, 9), "ready": bool(a.get("ready", false))})
	if d.get("took") is Dictionary:
		for k in d["took"]:
			took[String(k)] = int(d["took"][k])


# ---------- хлев ----------

static func byre(g) -> Array:      # [участок, клетка] или пусто
	for lot in g.Yard.own(g):
		for k in lot["blocks"]:
			if lot["blocks"][k][0] == "byre" and g.Yard.whole(lot, k):
				return [lot, k]
	return []


static func room(g, kind := "hen") -> bool:
	return Zoo.full(own) + Zoo.bulk(kind) <= cap(g) and not byre(g).is_empty()


# почему этого зверя сейчас не взять: слова для чорвадора
static func refuse(g, kind: String) -> String:
	if byre(g).is_empty():
		return "нужен хлев"
	if own.filter(func(a): return a["kind"] == kind).size() >= Zoo.SAME:
		return "хватит, их уже %d" % Zoo.SAME
	if not room(g, kind):
		return "нужно два места" if Zoo.bulk(kind) > 1 and room(g) else "хлев полон"
	return ""


static func hungry(g) -> Array:
	return own.filter(func(a): return int(a["fed"]) < g.day_n)


static func add(g, kind: String) -> void:
	own.append({"kind": kind, "fed": g.day_n, "n": 0, "ready": false})
	live = {}


# сколько мест в хлеву: 4, 8 или 12, смотря как расширен
static func cap(g) -> int:
	var home := byre(g)
	return CAP if home.is_empty() else CAPS[g.Yard.Wing.big(home[0], "byre") - 1]


# d прожит: кто был сыт, тот копит. Дехканин кормит сам, корм стоит монету
static func morning(g, d: int) -> void:
	var home := byre(g)
	if home.is_empty():
		return
	Zoo.water(g, d)
	for a in own:
		if int(a["fed"]) < d and g.Yard.has(home[0], "cot") and g.bank > 0:
			g.bank -= 1
			a["fed"] = d
		if int(a["fed"]) < d or a["ready"]:
			continue
		a["n"] = int(a["n"]) + 1
		if int(a["n"]) >= int(KIND[a["kind"]]["every"]):
			a["n"] = 0
			a["ready"] = true


# сосед Акмаль: забирает готовое и кормит без платы
static func tend(g, d: int) -> int:
	if byre(g).is_empty():
		return 0
	var got := 0
	for a in own:
		if a["ready"]:
			a["ready"] = false
			var q: Dictionary = KIND[a["kind"]]
			for n in int(q["n"]):
				g.pantry.append({"id": q["give"], "day": d})
			got += int(q["n"])
		a["fed"] = maxi(int(a["fed"]), d)
	return got


# слова для строки под часами
static func line(g) -> Array:
	var out := []
	if byre(g).is_empty() or own.is_empty():
		return out
	if own.any(func(a): return a["ready"]):
		out.append("обойди хлев")
	if not hungry(g).is_empty():
		out.append("задай корма")
	return out


# ---------- что под рукой дома ----------

static func objects(g, lot: Dictionary, k: String, at: Vector2, out: Array) -> void:
	if lot["own"] != g.net.yard.me():      # здесь звери друга: кормит их он, а погладить можно
		for i in live:
			var b: Dictionary = live[i]
			out.append({"kind": "herd", "crop": "", "pos": b["pos"], "price": 0, "fail": "", "beast": i, "r": 50.0, "verb": "погладить " + String(KIND[b["kind"]]["acc"]), "info": "это зверь друга", "act": func():
				g.Petting.start(g, {"a": b, "kind": b["kind"], "name": KIND[b["kind"]]["name"]})
				return false})
		return
	var h := hungry(g)
	var o := {"kind": "byre", "pos": at, "price": h.size(), "fail": "", "act": func(): return feed(g)}
	if Zoo.out(g):
		var walk: Dictionary = KIND[Zoo.led["own"]["kind"]]
		o["verb"] = "завести %s в загон" % walk["acc"]
		o["info"] = "%s ждёт у дверей" % String(walk["name"])
		o["act"] = func(): return Zoo.home(g)
		o["done"] = "Дома"
	elif own.is_empty():
		o["verb"] = "хлев пуст"
		o["info"] = "скотину продаёт чорвадор на Базаре"
		o["act"] = func(): return false
	elif h.is_empty():
		o["verb"] = "все сыты"
		o["info"] = "занято мест %d из %d" % [Zoo.full(own), cap(g)]
		o["act"] = func(): return false
	else:
		o["verb"] = "задать корма"
		o["info"] = "голодных %d, сытые завтра отдарятся" % h.size()
		o["done"] = "Едят"
	out.append(o)
	for i in own.size():
		if not Zoo.away(g, own[i]):
			out.append(_one(g, lot, k, i))


static func _one(g, lot: Dictionary, k: String, i: int) -> Dictionary:
	var a: Dictionary = own[i]
	var q: Dictionary = KIND[a["kind"]]
	var at: Vector2 = spot(g, lot, k, i)["pos"]
	var o := {"kind": "herd", "crop": q["give"], "pos": at, "price": 0, "fail": "", "beast": i, "r": 78.0 if a["ready"] else (62.0 if a["kind"] in Zoo.RIDE else 50.0)}
	if a["ready"]:
		o["verb"] = q["do"]
		o["info"] = "%s: %s +%d" % [q["name"], String(g.CROPS[q["give"]]["name"]).to_lower(), int(q["n"])]
		o["done"] = "%s +%d" % [g.CROPS[q["give"]]["name"], int(q["n"])]
		o["act"] = func(): return take(g, i)
	elif a["kind"] in Zoo.RIDE and int(a["fed"]) >= g.day_n and not Zoo.out(g):
		o["verb"] = "вывести " + String(q["acc"])
		o["info"] = String(q["what"])
		o["done"] = "Идёт с тобой"
		o["act"] = func(): return Zoo.lead(g, a)
	else:
		o["verb"] = "погладить " + String(q["acc"])
		o["info"] = "хочет есть: задай корма у кормушки" if int(a["fed"]) < g.day_n else ("даёт " + String(q["what"]))
		o["act"] = func():
			g.Petting.start(g, {"a": live[i], "kind": a["kind"], "name": q["name"]})
			return false
	return o


static func feed(g) -> bool:
	var h := hungry(g)
	if h.is_empty() or g.bank < h.size():
		return false
	g.bank -= h.size()
	for a in h:
		a["fed"] = g.day_n
	g._sfx("rustle", null, 0.0)
	g._save()
	return true


# доят и стригут сбоку сзади: голова от вора
static func _turn(g, a: Dictionary) -> void:
	a["way"] = Vector2.RIGHT if g.hero.pos.x <= a["pos"].x else Vector2.LEFT
	a["walk"] = false
	a["t"] = maxf(a["t"], 2.0)


static func take(g, i: int) -> bool:
	var a: Dictionary = own[i]
	if not a["ready"]:
		return false
	a["ready"] = false
	var q: Dictionary = KIND[a["kind"]]
	if live.has(i):
		_turn(g, live[i])
	for n in int(q["n"]):
		g.pantry.append({"id": q["give"], "day": g.day_n})
	g._float(q["say"], live.get(i, {"pos": g.hero.pos})["pos"] + Vector2(-20, -76), Color("fff0d0"))
	g._sfx("splash" if q["give"] in ["sut", "qimiz"] else "rustle", null, -6.0)
	g._save()
	return true


# ---------- вдвоём: в чужом дворе видно зверей хозяина ----------

# где в этом дворе кормушка: клетка или пусто
static func pen_of(g, lot: Dictionary) -> String:
	if lot.is_empty():
		return ""
	var own: bool = lot["own"] == g.net.yard.me()
	if own:
		var home := byre(g)
		if not home.is_empty():
			return String(home[1]) if home[0] == lot else ""
	for k in lot["blocks"]:      # кормушку сломали: звери всё равно здесь, просто не кормлены
		if lot["blocks"][k][0] == "byre" and (own or g.Yard.whole(lot, k)):
			return k
	return ""


# кто живёт в этом дворе: свои или те, о ком прислал друг
static func here(g, lot: Dictionary) -> Array:
	if lot["own"] == g.net.yard.me():
		return own
	return lot.get("herd", []).map(func(q): return {"kind": q[0], "ready": q[1] == 2, "fed": g.day_n - (1 if q[1] == 0 else 0)})


# двор уезжает к другу вместе с тем, кто в нём живёт
static func _brief(g) -> void:
	if not g.net.den.on(g):
		return
	var home := byre(g)
	for lot in g.Yard.lots:
		if lot["own"] == g.net.yard.me():
			var now: Array = Zoo.brief(own.filter(func(a): return not Zoo.away(g, a)), g.day_n) if not home.is_empty() and home[0] == lot else []
			if lot.get("herd", []) != now:
				lot["herd"] = now


# ---------- ходят по загону ----------

static func _ok(g, lot: Dictionary, p: Vector2) -> bool:
	var c: Vector2i = Vector2i(((p + Vector2(0, -6)) / TS).floor()) - g.Yard.org(g)
	if not g.Yard.inside(lot, c) or "byre" in lot.get("land", []) and g.Yard.Wing.at(lot, c) != "byre":      # в лавку скотина не ходит
		return false
	var k: String = g.Yard.key(c)
	return not (g.Yard.whole(lot, k) and (g.Yard.B.LIST[lot["blocks"][k][0]].get("solid", false) or lot["blocks"][k][0] in ["door", "gate"]))      # калитка — только людям


static func _way(g, lot: Dictionary, a: Vector2, b: Vector2) -> bool:
	var n := ceili(a.distance_to(b) / 16.0)
	for i in n + 1:
		if not _ok(g, lot, a.lerp(b, float(i) / maxf(1.0, n))):
			return false
	return true


static func spot(g, lot: Dictionary, k: String, i: int) -> Dictionary:
	if not live.has(i):
		var c: Vector2 = g.Yard.foot(g, g.Yard.cell(k))
		var p := c + Vector2(0, 40)
		var yard := _yard(g, lot)
		for t in 60:
			var q := yard.position + yard.size * Vector2(F.h(i, t, 3), F.h(i, t, 7))
			if _way(g, lot, c + Vector2(0, 40), q) and _apart(q, i, here(g, lot)[i]["kind"], 1.0 - t / 90.0):
				p = q
				break
		live[i] = {"kind": here(g, lot)[i]["kind"], "pos": p, "goal": p, "t": F.h(i, 1, 9) * 4.0, "walk": false, "way": Vector2.RIGHT if i % 2 else Vector2.LEFT, "base": c + Vector2(0, 40)}
	return live[i]


# где гуляют: вся комната животных, без кромки у стен. Кормушка на участке без комнат: место вокруг неё
static func _yard(g, lot: Dictionary) -> Rect2:
	if not "byre" in lot.get("land", []):
		var c: Vector2 = g.Yard.foot(g, g.Yard.cell(pen_of(g, lot)))
		return Rect2(c + Vector2(-150, 30), Vector2(300, 150))
	var r: Rect2i = g.Yard.Wing.room(lot, "byre")
	return Rect2(Vector2(r.position + g.Yard.org(g)) * TS, Vector2(r.size) * TS).grow_individual(-62, -58, -62, -20)


# не друг на друге: крупным нужно больше места вокруг
static func _apart(q: Vector2, i: int, kind: String, k := 1.0) -> bool:
	for n in live:
		if int(n) == i:
			continue
		var gap: float = float(KIND[kind]["size"]) + float(KIND[live[n]["kind"]]["size"]) + 14.0
		for at in [live[n]["pos"], live[n]["goal"]]:
			var d: Vector2 = at - q
			if Vector2(d.x, d.y * 1.5).length() < gap * 1.35 * k:
				return false
	return true


static func _nose(a: Dictionary, i: int) -> bool:
	var to: Vector2 = a["goal"] - a["pos"]
	for n in live:
		var d: Vector2 = live[n]["pos"] - a["pos"]
		var gap: float = float(KIND[a["kind"]]["size"]) + float(KIND[live[n]["kind"]]["size"])
		if int(n) != i and to.dot(d) > 0.0 and Vector2(d.x, d.y * 1.6).length() < gap * 0.95:
			return true
	return false


static func step(g, a: Dictionary, speed: float, dt: float, pick: Callable) -> void:
	if g.Petting.holds(g, a):
		return
	a["t"] -= dt
	if a.get("kind", "") == "camel" and Zoo.rest(a, dt):
		return
	if a["walk"]:
		var was: Vector2 = a["pos"]
		a["pos"] = was.move_toward(a["goal"], speed * dt)
		if a["goal"] != was:
			a["way"] = a["goal"] - was
		if a["pos"] == a["goal"]:
			a["walk"] = false
			a["t"] = randf_range(2.0, 7.0)
			Zoo.stopped(a)
	elif a["t"] <= 0.0:
		a["goal"] = pick.call(a)
		a["walk"] = a["goal"] != a["pos"]
		a["t"] = 1.5


static func tick(g, dt: float) -> void:
	if g.net.swapped:
		return
	if Zoo.out(g) and not g.houses.on and not Zoo.led["pet"].has("met"):      # вышел с вором на улицу
		Zoo.led["pet"]["met"] = true
		Zoo.led["pet"]["pos"] = g.Pets.beside(g, g.hero.pos, 0)
	_brief(g)
	if g.houses.on:
		var lot: Dictionary = g.Yard.here(g)
		var home := pen_of(g, lot)
		if home.is_empty():
			live = {}
			return
		var all := here(g, lot)
		for i in all.size():
			if Zoo.away(g, all[i]):
				continue
			var a := spot(g, lot, home, i)
			if g.hero.pos.distance_to(a["pos"]) < 60.0 and not a["walk"]:
				a["t"] = maxf(a["t"], 0.6)      # подошёл хозяин: стоит и ждёт
			if a["walk"] and _nose(a, i):      # упёрся в другого: постоит и пойдёт в обход
				a["walk"] = false
				a["t"] = 0.8
				a["goal"] = a["pos"]
			step(g, a, Zoo.pace(all[i]["kind"]), dt, func(b):
				var yard := _yard(g, lot)
				for n in 8:
					var q: Vector2 = (yard.position + yard.size * Vector2(randf(), randf())).clamp(b["pos"] - Vector2(210, 130), b["pos"] + Vector2(210, 130))
					if _way(g, lot, b["pos"], q) and _apart(q, i, b["kind"]):
						return q
				return b["pos"])
		return
	live = {}
	for p in g.props:
		if p.has("farm") and p["pos"].distance_to(g.hero.pos) < 1000.0:
			_wild(g, p, dt)


# ---------- чужая живность на улице ----------

static func fill(g, cell: String) -> void:
	if cell == "bazaar":
		_stall(g)
	var n := 0
	for q in WILD.get(cell, []):
		for i in q[3]:
			var at: Vector2 = g.Works.Fest._free(g, q[1] + (i % 3) * 1.3, q[2] + (i / 3) * 1.1, 6.0)
			n += 1
			if at.x < 0.0:
				continue
			var p: Dictionary = g._prop("herd", at.x, at.y, [], false, "deco")
			p.merge({"farm": q[0], "fid": "%s:%d" % [cell, n], "home": p["pos"], "goal": p["pos"], "t": randf_range(0.5, 6.0), "walk": false, "way": Vector2.RIGHT if i % 2 else Vector2.LEFT}, true)
			p["draw"] = func(c, r): _draw(g, c, r["farm"], r) if not gone(g, r) else null


static func gone(g, p: Dictionary) -> bool:
	return p["farm"] in Zoo.CATCH and took.has(p["fid"]) and g.day_n - int(took[p["fid"]]) < BACK and int(took[p["fid"]]) <= g.day_n


static func _floor(g, p: Vector2) -> bool:
	var t: Vector2i = g.lvl.tile_of(p)
	return g.lvl.is_floor(t.x, t.y) and not g._blocked(p, 8.0) and not g.lvl.in_arik(p)


static func _wild(g, p: Dictionary, dt: float) -> void:
	if gone(g, p):
		return
	var bird: bool = p["farm"] == "cock" or p["farm"] in Zoo.CATCH
	var h = g.hero
	var d: float = p["pos"].distance_to(h.pos)
	# куры разлетаются от бегущего, к крадущемуся привыкают
	var shy := SHY * (1.7 if p["farm"] in ["pheasant", "rabbit"] else 1.0)
	if p["farm"] == "goose":      # гусь не бежит: вытягивает шею, шипит и гонит чужого
		if d < SHY and h.moving and not h.sneaking and p.get("scare", 0.0) <= 0.0:
			p["scare"] = 1.6
			p["walk"] = false
			p["t"] = 2.0
			p["way"] = h.pos - p["pos"]
			if randf() < 0.4:
				g._float("Га-га-га!", p["pos"] + Vector2(-34, -60), Color("fff0d0"))
				g._noise(p["pos"], 3.0, true)
	elif bird and d < shy and h.moving and not h.sneaking and p.get("scare", 0.0) <= 0.0:
		var away: Vector2 = h.pos.direction_to(p["pos"])
		for a in [0.0, 0.7, -0.7, 1.3, -1.3]:
			var q: Vector2 = p["pos"] + away.rotated(a) * randf_range(70.0, 120.0)
			if _floor(g, q) and _floor(g, p["pos"].lerp(q, 0.5)) and q.distance_to(p["home"]) < 330.0:
				p["goal"] = q
				p["walk"] = true
				p["scare"] = 0.8
				if randf() < 0.3 and p["farm"] != "rabbit":
					g._float("Ко-ко-ко!" if p["farm"] != "pheasant" else "Кох-кох!", p["pos"] + Vector2(-34, -46), Color("fff0d0"))
					g._noise(p["pos"], 2.0, true)
				break
	p["scare"] = maxf(0.0, p.get("scare", 0.0) - dt)
	step(g, p, 150.0 if p["scare"] > 0.0 else (40.0 if bird else 28.0), dt, func(b):
		if b.get("scare", 0.0) > 0.0:
			return b["pos"]
		for n in 5:
			var q: Vector2 = b["home"] + Vector2(randf_range(-90, 90), randf_range(-60, 60)) * (1.0 if bird else 0.8)
			if _floor(g, q) and _floor(g, b["pos"].lerp(q, 0.5)):
				return q
		return b["pos"])


# E на улице, когда рядом нет дел важнее
static func near(g) -> Dictionary:
	var h = g.hero
	if h.ride != null or g.wanted or g.houses.on or g.net.swapped or g.foreign or h.carry != null:
		return {}
	var best := {}
	var bd := 58.0
	for p in g.props:
		if p.has("farm") and p["farm"] != "cock" and not gone(g, p):
			var d: float = h.pos.distance_to(p["pos"])
			if d < (46.0 if p["farm"] in Zoo.CATCH else bd):
				bd = d
				best = p
	if best.is_empty():
		return {}
	var what := "Поймать курицу"
	if best["farm"] in Zoo.CATCH:
		if refuse(g, best["farm"]) != "":
			return {}
		what = "Поймать " + String(KIND[best["farm"]]["acc"])
	elif milked(g, best):
		return {"type": "use", "label": "Погладить: " + String(KIND[best["farm"]]["name"]).to_lower(), "obj": {"use": func(gm, _q): gm.Petting.start(gm, {"a": best, "kind": best["farm"], "name": ""}), "pos": best["pos"]}}
	else:
		what = "Подоить чужую " + String(KIND[best["farm"]]["acc"]).replace("корову", "корову")
	return {"type": "use", "label": what, "obj": {"use": func(gm, _q): steal(gm, best), "pos": best["pos"]}}


static func milked(g, p: Dictionary) -> bool:
	return int(took.get(p["fid"], -9)) == g.day_n


static func steal(g, p: Dictionary) -> void:
	var hen: bool = p["farm"] in Zoo.CATCH
	var wild: bool = p["farm"] in ["pheasant", "rabbit"]      # ничьи: за них не ругают
	took[p["fid"]] = g.day_n
	g.Garden.show(g, {}, "reap" if hen else "milk", p["pos"], "")
	if hen:
		add(g, p["farm"])
		g._float("Курица за пазухой, унесёшь в хлев" if p["farm"] == "hen" else "%s под мышкой, унесёшь в хлев" % KIND[p["farm"]]["name"], g.hero.pos + Vector2(-120, -108), Color("9fe08a"))
		g._sfx("rustle", null, 2.0)
	else:
		_turn(g, p)
		g.pantry.append({"id": "sut", "day": g.day_n})
		g._float("+1 молоко", g.hero.pos + Vector2(-40, -108), Color("9fe08a"))
	g._float(KIND[p["farm"]]["say"], p["pos"] + Vector2(-24, -70), Color("fff0d0"))
	g._noise(p["pos"], (3.5 if hen else 1.5) * g._quiet_k(), true)
	for e in g.enemies:
		if wild or e.dead or e.gone or e.far or e.stun > 0.0 or e.pos.distance_to(g.hero.pos) > 300.0 or absf(angle_difference(e.face, (g.hero.pos - e.pos).angle())) > 1.2 or g._hero_hidden() or not g._los(e.pos, g.hero.pos):
			continue
		g._float("Э, это не твоя скотина! Стража!", e.pos + Vector2(-110, -110), Color("ff6a5a"))
		g._sfx("shout", e.pos, 0.0)
		g._alarm(g.hero.pos, 12.0, e)
		g.ever_chase = true
		break
	g._save()


# ---------- чорвадор ----------

static func _stall(g) -> void:
	var at: Vector2 = g.Works.Fest._free(g, STALL.x, STALL.y, 60.0)
	if at.x < 0.0:
		return
	var p := Places._use(g, "herd_stall", at.x, at.y, [[Vector2(0, -8), 15.0]], "Купить скотину: чорвадор Тоштемир", func(gm, q): shop(gm, q))
	p["draw"] = func(c, q):
		Pix.shadow(c, q["pos"] + Vector2(0, -3), 22.0, 0.45)
		g.streets.person(c, "elder", q["pos"], Vector2.DOWN, g.time, true)
	var i := 0
	for q in [["goat", -62, 8], ["hen", 48, 10], ["hen", 74, -4], ["cow", 96, -52], ["sheep", -84, -40], ["donkey", -150, -6], ["goose", -92, 46], ["rabbit", 62, 44], ["pheasant", 116, 34], ["camel", -176, 72]]:
		var t: Vector2 = at + Vector2(q[1], q[2]) / TS
		var b: Dictionary = g._prop("herd", t.x, t.y, [], false, "deco")
		b["way"] = Vector2(-signf(q[1]), 0.4)
		b["still"] = q[0]
		b["seed"] = i
		b["draw"] = func(c, r): _draw(g, c, r["still"], r)
		i += 1


static func shop(g, _p = null) -> void:
	var say := "Смотри в зубы, не смотри на цену! Корова поит семью, на коне догонишь ветер. А кролик и фазан в кишлаке ничьи: подкрадись и лови. Кого берёшь?"
	if byre(g).is_empty():
		say = "Скотина здоровая, да держать тебе её негде. Пусть Уста Рахим поставит хлев у твоей лавки, тогда и приходи."
	Talk.open(g, null, "Чорвадор Тоштемир", "elder", say, goods(g))
	Talk.on["purse"] = func(): return g.Yard.have(g, "coins")


static func goods(g) -> Array:
	var out := []
	for id in KIND:
		var n := own.filter(func(a): return a["kind"] == id).size()
		out.append({"t": "%s: %s%s" % [KIND[id]["name"], KIND[id]["what"], ", есть %d" % n if n > 0 else ""], "sub": "%d" % int(KIND[id]["price"]), "act": func(): return buy(g, id), "off": refuse(g, id) if refuse(g, id) != "" else ("хлев полон" if own.size() >= CAP else "")})
	out.append({"t": "Уйти", "act": func(): return ""})
	return out


static func buy(g, id: String):
	if refuse(g, id) != "":
		return "Некуда вести: %s." % refuse(g, id)
	if not g.Yard._pay(g, int(KIND[id]["price"])):
		return "Не хватает монет: беру и из сумки, и из твоего тайника."
	add(g, id)
	g._save()
	return {"line": "По рукам! Сын отведёт %s к тебе в хлев. Корми каждый день." % KIND[id]["acc"], "opts": goods(g), "mood": "glad"}


static func seller(g) -> Vector2:
	for p in g.town.cell_of("bazaar").get("props", []):
		if p["name"] == "herd_stall":
			return p["pos"]
	return g.town.cell_of("bazaar")["start"] * TS


# ---------- вид ----------

static func _draw(g, c: CanvasItem, kind: String, a: Dictionary) -> void:
	var big: float = 9.0 if kind in ["hen", "cock"] else float(KIND[kind]["size"]) * (1.25 if a.get("down", 0.0) > 0.5 else 1.0)
	var n := posmod(hash(a.get("fid", str(a.get("seed", 0)))), 7)
	Pix.shadow(c, a["pos"] + Vector2(0, -2), big, 0.4)
	if Zoo.draw(g, c, kind, a, n + int(a.get("seed", 0))):
		return
	var bird: bool = kind in ["hen", "cock"]
	var calm := "idle" if (int(g.time * 0.32 + n * 0.7)) % 3 == 0 or g.Petting.holds(g, a) else ("peck" if bird else "graze")
	var fast: bool = a.get("scare", 0.0) > 0.0
	var mod := Color.WHITE
	if kind == "hen":
		mod = [Color.WHITE, Color("e0a878"), Color("c8c0c8")][n % 3]
	elif kind == "goat":
		mod = Color(0.75, 0.72, 0.8) if n % 3 == 2 else Color.WHITE
		if n % 3 == 1:
			kind = "goatw"
	Mob.draw(c, kind, "walk" if a.get("walk", false) else calm, int(g.time * ((18.0 if fast else 11.0) if a.get("walk", false) else 5.0)) + n * 2, a["pos"], a.get("way", Vector2.RIGHT), mod)


# звери хлева среди людей: свои предметы, вор проходит и перед ними, и за ними
static func extras(g, lot: Dictionary) -> Array:
	var out := []
	var k := pen_of(g, lot)
	if k == "":
		return out
	for i in CAP:
		out.append({"name": "block", "block": k, "id": "beast", "pos": g.Yard.foot(g, g.Yard.cell(k)) + Vector2(0, 40), "cols": [], "los": false, "kind": "deco", "taken": false, "t": 0.0, "label": "",
			"draw": func(cv, q): _draw_own(g, cv, lot, k, i, q)})
	return out


static func _draw_own(g, c: CanvasItem, lot: Dictionary, k: String, i: int, p: Dictionary) -> void:
	var all := here(g, lot)
	if i >= all.size() or Zoo.away(g, all[i]):
		return
	var a := spot(g, lot, k, i)
	a["seed"] = i
	p["pos"] = a["pos"]
	_draw(g, c, all[i]["kind"], a)
	if all[i]["ready"]:      # готово: над спиной молоко, яйцо или клок шерсти
		var up: float = Zoo.TALL[all[i]["kind"]]
		var o: Vector2 = a["pos"] + Vector2(0, -up + sin(g.time * 3.0 + i) * 2.5)
		c.draw_circle(o, 16.0, Color("1a1420", 0.8))
		c.draw_arc(o, 16.0, 0, TAU, 20, Color("ffd36a"), 1.5)
		Pix.spr_center(c, "m_" + String(KIND[all[i]["kind"]]["give"]), o, 3)
	elif int(all[i]["fed"]) < g.day_n and fmod(g.time + i * 0.7, 3.0) < 2.0:
		var o: Vector2 = a["pos"] + Vector2(0, 12.0 - float(Zoo.TALL[all[i]["kind"]]))
		c.draw_circle(o, 9.0, Color("1a1420", 0.75))
		for x in 3:      # просит сена
			c.draw_line(o + Vector2(-3 + x * 3, 5), o + Vector2(-5 + x * 5, -5), Color("e8c45a"), 2.0)
