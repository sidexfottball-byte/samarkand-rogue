extends RefCounted
# Плодовые деревья. Стоят в городе и кишлаке, растут на своей земле. E собирает плоды, левая кнопка рубит, как в Майнкрафте:
# падают поленья и семена, семена и саженцы сажают снова. Саженцы продаёт садовод на Базаре и садовник Умид в кишлаке.
# Своё дерево — клетка участка «orch» и запись в lot["beds"], поэтому сохраняется, едет к другу и растёт вместе с грядками.
# Растёт в днях: росток, саженец, деревце, большое дерево, плоды. Молодое просит воды, но без неё не гибнет, а ждёт.
# Плоды на землю не падают никогда: летят прямо в корзину вора. На земле лежат только поленья и семена.
const TS := 48.0
const Pix := preload("res://pix.gd")
const Art := preload("res://orchard_art.gd")
const Talk := preload("res://talk.gd")
const Places := preload("res://places.gd")
const Way := preload("res://way.gd")
# adult — на какой день дерево большое, again — через сколько дней плоды, wood — поленьев; season — когда плодоносит (0 весна … 3 зима)
const KIND := {
	"olma": {"name": "Яблоня", "acc": "яблоню", "fruit": "яблоки", "art": "o_olma", "price": 24, "adult": 3, "again": 3, "wood": 5, "season": [0, 1, 2]},
	"orik": {"name": "Урюк", "acc": "урюк", "fruit": "урюк", "art": "o_orik", "price": 22, "adult": 3, "again": 3, "wood": 4, "season": [0, 1, 2]},
	"gilos": {"name": "Черешня", "acc": "черешню", "fruit": "черешню", "art": "o_gilos", "price": 26, "adult": 3, "again": 3, "wood": 5, "season": [0, 1, 2]},
	"shaftoli": {"name": "Персик", "acc": "персик", "fruit": "персики", "art": "o_shaftoli", "price": 30, "adult": 4, "again": 3, "wood": 4, "season": [0, 1, 2]},
	"anor": {"name": "Гранат", "acc": "гранат", "fruit": "гранаты", "art": "o_anor", "price": 34, "adult": 4, "again": 3, "wood": 3, "season": [0, 1, 2]},
	"tut": {"name": "Тутовник", "acc": "тутовник", "fruit": "шелковицу", "art": "tut", "price": 16, "adult": 3, "again": 2, "wood": 5, "season": [0, 1]},
	"uzum": {"name": "Лоза", "acc": "лозу", "fruit": "виноград", "art": "", "price": 18, "adult": 1, "again": 2, "wood": 2, "season": [0, 1, 2]}}
const TREES := ["olma", "orik", "gilos", "shaftoli", "anor", "tut"]
# чего где больше растёт
const GROVE := {"village": ["olma", "orik", "tut", "gilos", "shaftoli"], "mahalla": ["orik", "tut", "gilos", "anor"], "rich": ["anor", "shaftoli", "gilos"], "bazaar": ["tut", "olma", "anor"]}
const ANY := ["tut", "olma", "orik", "anor", "tut", "gilos"]
const HOLY := ["gur", "bibi", "shahizinda", "oldgrave"]      # у святых мест плоды берут, а деревья не рубят
const BEDS := {"village": [["olma", 34.0, 33.0], ["orik", 30.5, 31.0], ["shaftoli", 36.5, 30.0], ["gilos", 22.0, 26.5], ["olma", 25.5, 27.5], ["anor", 41.0, 26.0], ["uzum", 26.0, 20.6], ["uzum", 27.8, 20.6], ["uzum", 29.6, 20.6]],
	"mahalla": [["uzum", 30.0, 26.0], ["uzum", 31.8, 26.0]]}
const STALL := Vector2(24.0, 33.0)      # садовод на Базаре
const HITS := 4
const BACK := 4                         # срубленное в городе: пень, росток, деревце, на четвёртый день снова большое
const WILD := 4                         # на диком дереве плоды через столько дней
const GIVE := 2                         # корзин со своего дерева
const REACH := 78.0
const SWING := 0.46
const HIT_AT := 0.24
const TOOL := {"clay": "spade", "rock": "pick", "ore": "pick", "ore_cu": "pick"}

static var st := {"sap": {}, "seed": {}, "cut": {}, "got": {}}
static var choice := ""                 # что сажаем
static var from := "sap"
static var falls: Array = []            # падающие стволы
static var drops: Array = []            # поленья и семена на земле
static var fly: Array = []              # плоды летят к вору
static var day := -1
static var full_t := 0.0
static var gift := false                # три саженца к саду уже подарены
static var place := ""


static func data() -> Dictionary:
	return st.merged({"gift": gift})


static func restore(d) -> void:
	st = {"sap": {}, "seed": {}, "cut": {}, "got": {}}
	choice = ""
	from = "sap"
	falls = []
	drops = []
	fly = []
	day = -1
	gift = d is Dictionary and d.get("gift", false) is bool and bool(d.get("gift", false))
	if not d is Dictionary:
		return
	for k in ["sap", "seed"]:
		if d.get(k) is Dictionary:
			for id in d[k]:
				if KIND.has(String(id)) and (d[k][id] is float or d[k][id] is int) and int(d[k][id]) > 0:
					st[k][String(id)] = mini(int(d[k][id]), 128)
	for k in ["cut", "got"]:
		if d.get(k) is Dictionary:
			for id in d[k]:
				if d[k][id] is float or d[k][id] is int:
					st[k][String(id)] = int(d[k][id])


# ---------- рост на своей земле ----------

static func mine(b: Dictionary) -> bool:
	return b["crop"] in TREES


static func days(id: String) -> int:
	return int(KIND[id]["adult"]) + int(KIND[id]["again"])


# d прожит. Молодому нужна вода, большому нет. Зимой плоды не зреют
static func grow(g, b: Dictionary, d: int) -> void:
	var k: Dictionary = KIND[b["crop"]]
	b["dry"] = 0
	b["rot"] = false
	if int(b["grow"]) < int(k["adult"]):
		if int(b["watered"]) >= d:
			b["grow"] = int(b["grow"]) + 1
	elif g.Seasons.of_day(d) in k["season"]:
		b["grow"] = mini(int(b["grow"]) + 1, days(b["crop"]))


# 0 росток, 1 саженец, 2 деревце, 3 большое
static func stage(b: Dictionary) -> int:
	var a := int(KIND[b["crop"]]["adult"])
	var n := int(b["grow"])
	return 3 if n >= a else (0 if n <= 0 else (2 if n >= a - 1 else 1))


static func ripe(g, b: Dictionary) -> bool:
	return int(b["grow"]) >= days(b["crop"]) and g.season() in KIND[b["crop"]]["season"]


static func dry(g, b: Dictionary) -> bool:
	return mine(b) and stage(b) < 3 and int(b["watered"]) < g.day_n


static func left(b: Dictionary) -> int:
	var a := int(KIND[b["crop"]]["adult"])
	return a - int(b["grow"]) if int(b["grow"]) < a else days(b["crop"]) - int(b["grow"])


# что под рукой у своего дерева (для stead.gd)
static func object(g, lot: Dictionary, k: String, at: Vector2) -> Dictionary:
	var b: Dictionary = lot["beds"].get(k, {})
	if b.is_empty() or not mine(b):
		return {}
	var q: Dictionary = KIND[b["crop"]]
	var o := {"kind": "tree", "pos": at, "price": 0, "fail": "", "verb": String(q["name"]).to_lower(), "act": func(): return false}
	if ripe(g, b):
		o["verb"] = "собрать " + String(q["fruit"])
		o["info"] = "левая кнопка: срубить"
		o["act"] = func(): return gather(g, lot, k, at)
	elif stage(b) == 3:
		o["info"] = "зимой спит, левая кнопка: срубить" if not g.season() in q["season"] else "плоды через %s, левая кнопка: срубить" % g._days(maxi(1, left(b)))
	elif dry(g, b):
		o["verb"] = "полить " + String(q["acc"])
		o["info"] = "вырастет через %s" % g._days(left(b))
		o["act"] = func():
			b["watered"] = g.day_n
			g._sfx("splash", null, -8.0)
			g._save()
			return true
		o["done"] = "Полито"
	else:
		o["info"] = "вырастет через %s" % g._days(left(b))
	return o


static func gather(g, lot: Dictionary, k: String, at: Vector2) -> bool:
	var b: Dictionary = lot["beds"][k]
	if not ripe(g, b):
		return false
	b["grow"] = int(KIND[b["crop"]]["adult"])
	take(g, b["crop"], GIVE + (1 if g.Goals.Kin.perk("umid") else 0), at)
	g.Goals.Kin.count(g, "crop")
	g.Supply.did["crop"] = true
	g.Supply.did["fruit"] = true
	g._save()
	return true


# корзины летят к вору, одну горсть он съедает сразу
static func take(g, id: String, n: int, at: Vector2) -> void:
	for i in n:
		g.pantry.append({"id": id, "day": g.day_n})
	for i in 7:
		fly.append({"id": id, "from": at + Vector2(randf_range(-46, 46), randf_range(-120, -74)), "t": -i * 0.05})
	g.Meals.feed(g, 4.0, -1, 6.0)
	g._sfx("rustle", null, 2.0)
	g._float("+%d %s: %s" % [n, "корзина" if n == 1 else "корзины", String(g.CROPS[id]["name"]).to_lower()], g.hero.pos + Vector2(-80, -112), Color("9fe08a"))


# ---------- посадка ----------

static func stock(id: String, how: String) -> int:
	return int(st[how].get(id, 0))


# всё, что можно посадить: [вид, саженец или семя]
static func pocket() -> Array:
	var out := []
	for id in KIND:
		for how in ["sap", "seed"]:
			if stock(id, how) > 0:
				out.append([id, how])
	return out


static func add(id: String, how: String, n := 1) -> void:
	st[how][id] = mini(99, stock(id, how) + n)


static func _next() -> void:
	var list := pocket()
	var i := list.find([choice, from])
	var q: Array = list[(i + 1) % list.size()]
	choice = q[0]
	from = q[1]


# пустая клетка перед вором: сюда встанет дерево. Пусто — рядом что-то важнее
static func hole(g, lot: Dictionary) -> Dictionary:
	var list := pocket()
	if list.is_empty() or g.mode != "play" or lot.get("id", "") == "lair" or g.hero.ride != null:
		return {}
	if not [choice, from] in list:
		choice = list[0][0]
		from = list[0][1]
	var Y = g.Yard
	var c: Vector2i = Vector2i(((g.hero.pos + Vector2.from_angle(g.hero.face) * 46.0) / TS).floor()) - Y.org(g)
	var at: Vector2 = Y.foot(g, c) - Vector2(0, 14)
	if not room(g, lot, c):
		return {}
	for p in g.props:
		if p["kind"] == "use" and p["pos"].distance_to(g.hero.pos) < 90.0:
			return {}
	if g.enemies.any(func(e): return not e.dead and not e.gone and e.pos.distance_to(g.hero.pos) < 84.0):
		return {}
	var q: Dictionary = KIND[choice]
	var o := {"kind": "hole", "pos": at, "cell": c, "price": 0, "verb": "посадить " + String(q["acc"]), "fail": "",
		"info": "%s %d, вырастет через %s" % ["саженцев" if from == "sap" else "семян", stock(choice, from), g._days(int(q["adult"]) - (1 if from == "sap" else 0) if choice != "uzum" else 3)],
		"act": func(): return plant(g, lot, c), "done": "Посажено"}
	if list.size() > 1:
		o["alt"] = "другое"
		o["alt_act"] = _next
	return o


# своя голая земля, не у ворот, не на стройке, крона не упрётся в соседнее дерево
static func room(g, lot: Dictionary, c: Vector2i) -> bool:
	var Y = g.Yard
	if not Y.Wing.at(lot, c) in ["orchard", "shop" if "free" in lot.get("land", []) else "orchard"]:      # деревья живут в своей комнате
		return false
	if not Y.Land.owns(lot, c) or Y.gate(c) or c.y >= Y.GATE.y - 1 and absi(c.x - Y.GATE.x) <= 2 or lot["blocks"].has(Y.key(c)) or lot["floors"].has(Y.key(c)):
		return false
	for y in range(-1, 2):
		for x in range(-1, 2):
			var n: Array = lot["blocks"].get(Y.key(c + Vector2i(x, y)), ["", 0])
			if n[0] == "orch" or n[0] in ["door", "counter", "shelf", "cellar", "sign"]:
				return false
	var w: Dictionary = Y.Estate.work(lot)
	return w.is_empty() or not Y.Estate.rect(w["id"]).grow(1).has_point(c)


# дерево не должно запереть проход: всё, куда можно было дойти от ворот, должно остаться доступным
static func shuts(g, lot: Dictionary, c: Vector2i) -> bool:
	return _walk(g, lot, Vector2i(-99, -99)) - 1 > _walk(g, lot, c)


static func _walk(g, lot: Dictionary, no: Vector2i) -> int:
	var Y = g.Yard
	var seen := {Y.GATE: true}
	var todo: Array = [Y.GATE]
	while not todo.is_empty():
		var at: Vector2i = todo.pop_back()
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n := at + d
			if seen.has(n) or n == no or not Y.inside(lot, n):
				continue
			var b: Array = lot["blocks"].get(Y.key(n), ["", 0])
			if int(b[1]) > 0 and Y.B.LIST[b[0]].get("solid", false):
				continue
			seen[n] = true
			todo.append(n)
	return seen.size()


static func plant(g, lot: Dictionary, c: Vector2i) -> bool:
	if stock(choice, from) <= 0 or not room(g, lot, c):
		return false
	if shuts(g, lot, c):
		g._lair_say("Здесь дерево закроет проход. Отойди на шаг.")
		return false
	var Y = g.Yard
	var k: String = Y.key(c)
	st[from][choice] = stock(choice, from) - 1
	var vine := choice == "uzum"
	lot["blocks"][k] = ["vine" if vine else "orch", int(Y.B.LIST["vine" if vine else "orch"]["hp"])]
	lot["beds"][k] = {"crop": choice, "grow": 1 if from == "sap" and not vine else 0, "dry": 0, "watered": g.day_n, "rot": false}
	# ствол встаёт там, куда вор почти наступил: отодвинуть его, а не запереть
	var at: Vector2 = Y.foot(g, c) - Vector2(0, 20)
	if g.hero.pos.distance_to(at) < 36.0:
		g.hero.pos = at + (g.hero.pos - at).normalized() * 36.0 if g.hero.pos != at else at + Vector2(0, 36)
	g._sfx("thud", null, -2.0)
	g.juice.dust(at + Vector2(0, 16), 8)
	Y.rebuild(g)
	g.Supply.did["tree"] = true
	g._lair_say("%s: %s. Поливай каждый день, пока не вырастет." % [KIND[choice]["name"], "саженец прижился" if from == "sap" else "семя в земле"] if not vine else "Лоза посажена. Поливать её не надо.")
	g._save()
	return true


# постройка встала на место дерева или вор переехал: саженец возвращается
static func saved(lot: Dictionary, k: String) -> void:
	var b: Dictionary = lot.get("beds", {}).get(k, {})
	if lot["blocks"].get(k, [""])[0] == "orch" and not b.is_empty() and KIND.has(b["crop"]):
		add(b["crop"], "sap")


# ---------- деревья в городе ----------

# каждому дереву на улице свой вид, один и тот же день за днём
static func fill(g, cell: String) -> void:
	if cell == "bazaar":
		_stall(g)
	for q in BEDS.get(cell, []):
		var at: Vector2 = g.Works.Fest._free(g, q[1], q[2], 34.0)
		if at.x < 0.0:
			continue
		if q[0] == "uzum":
			var p: Dictionary = g._prop("vine_wild", at.x, at.y, [[Vector2(0, -8), 16.0]], false, "deco")
			p["tree"] = "uzum"
		else:
			var p: Dictionary = g._prop("tut", at.x, at.y, [[Vector2(0, -8), 16.0]], true)
			p["tree"] = q[0]
	for p in g.props:
		if p["name"] != "tut" and p["name"] != "vine_wild":
			continue
		var t: Vector2i = Vector2i((p["pos"] / TS - g.build_off).floor())
		if not p.has("tree"):
			var list: Array = GROVE.get(cell, ANY)
			p["tree"] = list[posmod(hash("%s%d,%d" % [cell, t.x, t.y]), list.size())]
		p["tid"] = "%s:%d:%d" % [cell, t.x, t.y]
		p["holy"] = cell in HOLY
		p["was"] = {"name": p["name"], "kind": p["kind"], "cols": p["cols"], "los": p["los"]}
		p["hits"] = HITS
		if p.get("hide", "") == "tree":
			p["label"] = "Залезть: %s%s" % [String(KIND[p["tree"]]["name"]).to_lower(), "" if p["holy"] else "    ЛКМ  рубить"]
		apply(g, p)


static func age(g, p: Dictionary) -> int:
	return g.day_n - int(st["cut"].get(p["tid"], -99)) if int(st["cut"].get(p["tid"], -99)) <= g.day_n else 99


static func wild_ripe(g, p: Dictionary) -> bool:
	return p.get("up", 3) == 3 and g.season() in KIND[p["tree"]]["season"] and (g.day_n - int(st["got"].get(p["tid"], -99)) >= WILD or int(st["got"].get(p["tid"], -99)) > g.day_n)


# как дерево выглядит сегодня: пень, росток, деревце или большое
static func apply(g, p: Dictionary) -> void:
	var a := age(g, p)
	p["up"] = 3 if a >= BACK else (-1 if a < 1 else (2 if a == BACK - 1 else (0 if a == 1 else 1)))
	var vine: bool = p["tree"] == "uzum"
	if p["up"] == 3:
		for k in p["was"]:
			p[k] = p["was"][k]
		p.erase("draw")
		if vine:
			p["draw"] = func(c, q): _paint_vine(g, c, q["pos"], 3 if wild_ripe(g, q) else 1)
	else:
		p["name"] = "tonka"
		p["kind"] = "deco"
		p["cols"] = []
		p["los"] = false
		p["draw"] = func(c, q): _paint_low(g, c, q["pos"], q["up"], seen(g))


# ---------- вдвоём по сети (net_yard.gd) ----------

# что срублено в городе и ещё не отросло: этим хозяин делится с другом
static func cuts(g) -> Dictionary:
	var out := {}
	for tid in st["cut"]:
		if g.day_n - int(st["cut"][tid]) < BACK:
			out[tid] = int(st["cut"][tid])
	return out


# срубил друг: пень и тут. falling — показать, как валится
static func cut_by_friend(g, list: Dictionary, falling := false) -> void:
	var changed := {}
	for tid in list:
		var d = list[tid]
		if (d is float or d is int) and String(tid).length() < 40 and st["cut"].size() < 4000 and int(d) > int(st["cut"].get(tid, -99)):
			st["cut"][String(tid)] = int(d)
			st["got"].erase(String(tid))
			changed[String(tid)] = true
	if changed.is_empty():
		return
	day = -1      # tick переложит деревья: пни, ростки
	if g.town == null:
		return
	for p in g.town.props_all:
		if p.has("tid") and changed.has(p["tid"]):
			var at: Vector2 = p["pos"]
			if falling and p.get("up", 3) == 3:
				_fall(g, p["tree"], at, true, false)
			g.air.shade = g.air.shade.filter(func(r): return r.position != at)


# дерево рядом с вором. На участке это клетка, в городе вещь на улице
static func near_tree(g, reach := REACH) -> Dictionary:
	var best := {}
	var bd := reach
	for p in g.props:
		if not p.has("tree") and not (p.get("id", "") in ["orch", "vine"] and p.has("block")) or p.get("up", 3) < 2:
			continue
		var d: float = p["pos"].distance_to(g.hero.pos)
		if d < bd:
			bd = d
			best = p
	return best


# E у дикого дерева с плодами. В погоне важнее залезть и спрятаться
static func near(g) -> Dictionary:
	if g.wanted or g.houses.on or g.town == null or g.hero.hide != null or g.net.swapped or g.foreign:
		return {}
	var p := near_tree(g)
	if p.is_empty() or not p.has("tid") or not wild_ripe(g, p):
		return {}
	var d: float = p["pos"].distance_to(g.hero.pos)
	for q in g.props:
		if q != p and q["kind"] != "deco" and not q["taken"] and q["pos"].distance_to(g.hero.pos) < d:
			return {}
	return {"type": "use", "label": "Собрать %s    ЛКМ  рубить" % KIND[p["tree"]]["fruit"] if not p["holy"] else "Собрать " + String(KIND[p["tree"]]["fruit"]), "obj": {"use": func(gm, _q): pick(gm, p), "pos": p["pos"]}}


static func pick(g, p: Dictionary) -> void:
	if not wild_ripe(g, p):
		return
	st["got"][p["tid"]] = g.day_n
	take(g, p["tree"], 1, p["pos"])
	g._noise(p["pos"], 1.0 * g._quiet_k(), true)
	g._save()


# ---------- рубка ----------

static func on(g) -> bool:
	return g.hero.ride != null and g.hero.ride.get("how", "") == "chop"


# тополь, глина, камень и жила рядом: только левая кнопка, E их не трогает
static func vein(g, reach := 90.0) -> Dictionary:
	var best := {}
	var bd := reach
	for p in g.props:
		if not p.has("node") or p.get("bare", false) or p["taken"]:
			continue
		var d: float = p["pos"].distance_to(g.hero.pos)
		if d < bd:
			bd = d
			best = p
	return best


# подсказка вместо E
static func mine_hint(g) -> Dictionary:
	var p := vein(g)
	return {} if p.is_empty() else {"type": "mine", "key": "ЛКМ", "obj": p, "label": p["label"]}


static func _busy(g) -> bool:
	return g.hero.trade != null or g.hero.carry != null or g.hero_drag != null or g.hero.steal != null or g.hero.pick != null or g.hero.charge > 0.0


# враг под прицелом или погоня: левая кнопка бьёт, а не рубит
static func _foe(g) -> bool:
	return g.enemies.any(func(e): return not e.dead and not e.gone and (e.pos.distance_to(g.hero.pos) < 110.0 and (e.pos + Vector2(0, -34)).distance_to(g.inp["aim"]) < 52.0 or e.state == "chase" and not e.far))


static func _mine(g) -> bool:
	var h = g.hero
	if not g.inp.get("attack", false) or h.ride != null or h.dead or h.atk_t > 0.0 or h.roll_t > 0.0 or h.hide != null or g.net.swapped or _busy(g):
		return false
	var p := vein(g)
	if p.is_empty():
		return false
	var mid: Vector2 = p["pos"] + Vector2(0, -44 if p["node"] == "poplar" else -16)
	if absf(g.inp["aim"].x - mid.x) > 66.0 or absf(g.inp["aim"].y - mid.y) > 84.0 or _foe(g):
		return false
	g.inp["attack"] = false
	g.inp["left_click"] = false
	if g.Yard.free_for(g, g.Works.KIND[p["node"]]["res"]) <= 0:
		if full_t <= 0.0:
			full_t = 2.0
			g._float("Больше не унести: %d" % g.Yard.cap(g), h.pos + Vector2(-70, -112), Color("ffb07a"))
		return true
	swing(g, p)
	return true


# левая кнопка у дерева. Навёл на человека — это удар, а не рубка
static func input(g) -> void:
	if _mine(g):
		return
	if not g.inp.get("attack", false) or g.hero.ride != null or g.hero.dead or g.hero.atk_t > 0.0 or g.hero.roll_t > 0.0 or g.hero.hide != null or g.wanted or g.net.swapped:
		return
	if _busy(g):
		return
	if g.houses.on and g.Yard.here(g).is_empty() or g.houses.on and not g.net.yard.mine(g, g.Yard.here(g)):
		return
	var p := near_tree(g, 72.0)
	if p.is_empty() or p.get("holy", false):
		return
	var mid: Vector2 = p["pos"] + Vector2(0, -50)
	if absf(g.inp["aim"].x - mid.x) > 66.0 or absf(g.inp["aim"].y - mid.y) > 100.0:
		return
	if _foe(g):
		return
	g.inp["attack"] = false
	g.inp["left_click"] = false
	swing(g, p)


# один взмах: замах, удар на HIT_AT. Держишь кнопку — рубит дальше
static func swing(g, p: Dictionary) -> void:
	var h = g.hero
	if h.ride != null:
		return
	g._leave_everything()
	var side := -1.0 if h.pos.x <= p["pos"].x else 1.0
	var to: Vector2 = p["pos"] + Vector2(side * 40.0, 4)
	if to.distance_to(h.pos) < 74.0 and not g._blocked(to, 11.0):
		h.pos = to
	h.face = 0.0 if h.pos.x <= p["pos"].x else PI
	h.ride = {"how": "chop", "t": 0.0, "p": p, "hit": false, "tool": TOOL.get(p.get("node", ""), "axe"), "copper": g.Copper.has(TOOL.get(p.get("node", ""), "axe")) and not g.net.swapped}


# зовёт tricks.ride
static func work(g, dt: float) -> void:
	var h = g.hero
	var r: Dictionary = h.ride
	r["t"] += dt
	h.moving = false
	h.charge = 0.0
	h.atk_cd = maxf(h.atk_cd, 0.12)
	if not r["hit"] and r["t"] >= HIT_AT:
		r["hit"] = true
		if r["p"].has("node"):
			g.Works._dig(g, r["p"])
		else:
			hit(g, r["p"])
	if r["t"] >= SWING or g.inp["move"].length() > 0.1 and r["hit"] or g.inp["roll"]:
		h.ride = null
		if g.inp["move"].length() <= 0.1 and g.inp.get("attack", false) and not r["p"].has("node") and not r["p"].get("felled", false):
			swing(g, r["p"])


static func hit(g, p: Dictionary) -> void:
	p["hits"] = int(p.get("hits", HITS)) - g.Copper.bite(g, "axe")
	p["shake"] = g.time
	var at: Vector2 = p["pos"]
	g._sfx("stick", at, 0.0)
	g._noise(at, 4.0 * g._quiet_k(), true)
	var dir := Vector2.RIGHT if g.hero.pos.x < at.x else Vector2.LEFT
	g.juice.chips(at + Vector2(0, 2), 6, [Color("e2b880"), Color("c89a60"), Color("7a5240")], -dir, 1.0, 8.0)
	g.juice.chips(at + Vector2(0, 8), 4, [Color("5f9a42"), Color("8abf4c")], Vector2.DOWN, 0.6, 4.0)
	g.juice.bump(dir, 2.0)
	if int(p["hits"]) <= 0:
		fell(g, p)


# упало: поленья и семена на земле, плоды в корзине
static func fell(g, p: Dictionary) -> void:
	var at: Vector2 = p["pos"]
	var id := ""
	var full := true
	var fruit := false
	p["felled"] = true
	if p.has("tid"):
		id = p["tree"]
		full = p["up"] == 3
		fruit = wild_ripe(g, p)
		st["cut"][p["tid"]] = g.day_n
		st["got"].erase(p["tid"])
		_fall(g, id, at, full, fruit)
		apply(g, p)
		p["hits"] = HITS
		p.erase("felled")
		g.air.shade = g.air.shade.filter(func(r): return r.position != at)
		g.net.yard.op({"op": "cut", "tid": p["tid"], "day": g.day_n})      # пень и у друга
	else:
		var lot: Dictionary = g.Yard.here(g)
		var b: Dictionary = lot["beds"].get(p["block"], {})
		id = String(b.get("crop", "uzum"))
		var vine: bool = p["id"] == "vine"
		full = vine or stage(b) == 3
		fruit = g._bed_state(b) == "ripe" if vine else ripe(g, b)
		_fall(g, id, at, full, fruit)
		lot["blocks"].erase(p["block"])
		lot["beds"].erase(p["block"])
		g.Yard.rebuild(g)
	g._sfx("crash", at, -6.0)
	g._noise(at, 6.0 * g._quiet_k(), true)
	g.juice.dust(at, 9, Vector2.ZERO, 1.3)
	if fruit:
		take(g, id, GIVE if not p.has("tid") else 1, at)
	for k in int(KIND[id]["wood"]) if full else 1:
		drop(g, "wood", id, at)
	for k in 2 if full else 1:
		drop(g, "seed", id, at)
	if full:                 # из большого дерева выпадает саженец, иногда два
		for k in 1 + randi() % 2:
			drop(g, "pouch", "sap:" + id, at)
	g.Supply.did["dig"] = true
	g._save()


static func _fall(g, id: String, at: Vector2, full: bool, fruit: bool) -> void:
	if id != "uzum" and full:
		falls.append({"id": id, "at": at, "t": 0.0, "side": 1.0 if g.hero.pos.x < at.x else -1.0, "look": look(g, id, fruit)})


# ---------- на земле ----------

static func drop(g, what: String, id: String, at: Vector2) -> void:
	var to := at
	for k in 12:
		to = at + Vector2.from_angle(randf() * TAU) * randf_range(26.0, 62.0) * Vector2(1.0, 0.6) + Vector2(0, 8)
		if not g._blocked(to, 10.0):
			break
	var was: Vector2 = g.build_off
	g.build_off = Vector2.ZERO
	var p: Dictionary = g._prop("gola", to.x / TS, to.y / TS, [], false, "deco", {"drop": what, "seed": id, "from": at + Vector2(0, -30), "to": to, "age": -randf() * 0.12})
	g.build_off = was
	p["draw"] = func(c, q): _paint_drop(g, c, q)
	if what == "pouch":
		p["list"] = [{}]
	drops.append(p)
	place = _here(g)


static func _here(g) -> String:
	return String(g.houses.home.get("id", "")) if g.houses.on else ("town" if g.town != null else "")


static func _gone(p: Dictionary) -> void:
	p["gone"] = true
	p["draw"] = func(_c, _q): pass


static func _collect(g, p: Dictionary, home := false) -> bool:
	if p["drop"] == "pouch":
		p["got"] = g.Pouch.lift(g, p)
		return p["list"].is_empty()
	if p["drop"] == "seed":
		add(p["seed"], "seed")
		return true
	if home:
		g.Pouch.pick(g, "wood", 1)
		return true
	if g.Yard.free_for(g, "wood") <= 0:
		if full_t <= 0.0:
			full_t = 3.0
			g._float("Больше не унести: %d" % g.Yard.cap(g), g.hero.pos + Vector2(-70, -112), Color("ffb07a"))
		return false
	g.Yard.bag["wood"] = int(g.Yard.bag.get("wood", 0)) + 1
	return true


static func tick(g, dt: float) -> void:
	if g.net.swapped:
		return
	full_t = maxf(0.0, full_t - dt)
	if g.town != null and day != g.day_n:
		day = g.day_n
		for p in g.town.props_all:
			if p.has("tid"):
				apply(g, p)
	for f in falls:
		f["t"] += dt
	falls = falls.filter(func(f): return f["t"] < 1.0)
	for f in fly:
		f["t"] += dt * 1.9
	fly = fly.filter(func(f): return f["t"] < 1.0)
	if drops.is_empty():
		return
	var here := _here(g)
	if here != place:      # ушёл со своего участка: домашние подберут, на улице разнесут прохожие
		var own: bool = not g.Yard.lot_of(place).is_empty()
		for p in drops:
			if own:
				_collect(g, p, true)
			_gone(p)
		drops = []
		place = here
		return
	var got := {}
	var lot: Dictionary = g.Stead.lot_here(g)
	for p in drops:
		p["age"] += dt
		if p.has("left"):          # сам бросил: ждёт, пока вор отойдёт и вернётся
			if p["pos"].distance_to(g.hero.pos) > 90.0:
				p.erase("left")
			continue
		if p["age"] > 0.7 and p["pos"].distance_to(g.hero.pos) < 52.0 and _collect(g, p, not lot.is_empty()):
			_gone(p)
			var k: String = p["drop"] if p["drop"] == "wood" else p["seed"]
			got[k] = int(got.get(k, 0)) + int(p.get("got", 1))
	drops = drops.filter(func(p): return not p.get("gone", false))
	var y := 0.0
	for k in got:
		g._sfx("coin" if k != "wood" else "stick", null, -8.0)
		g._float("+%d %s" % [got[k], "дерево" if k == "wood" else (g.Pouch.title(g, k).to_lower() if ":" in k else "семя: " + String(KIND[k]["name"]).to_lower())], g.hero.pos + Vector2(-50, -96 - y), Color("e0b070") if k == "wood" else Color("b8e08a"))
		y += 20.0


# ---------- садовод ----------

static func _stall(g) -> void:
	var at: Vector2 = g.Works.Fest._free(g, STALL.x, STALL.y, 56.0)
	if at.x < 0.0:
		at = STALL
	var p := Places._use(g, "nihol_stall", at.x, at.y, [[Vector2(-34, -8), 14.0], [Vector2(0, -8), 14.0], [Vector2(34, -8), 14.0]], "Купить саженцы: садовод Хайдар", func(gm, q): shop(gm, q))
	p["draw"] = func(c, q):
		Pix.shadow(c, q["pos"] + Vector2(0, -3), 62.0, 0.4)
		g.streets.person(c, "elder", q["pos"] + Vector2(4, -34), Vector2.DOWN, g.time, true)
		for k in 4:
			Pix.spr(c, "nihol", q["pos"] + Vector2(-48 + k * 32, -10 if k % 2 else 0), 3, 3 + mini(maxi(seen(g) - 1, 0), 2))
		for k in 3:
			Pix.spr(c, "s_" + ["olma", "anor", "orik"][k], q["pos"] + Vector2(-26 + k * 26, 6), 2)


static func shop(g, _p, who := "Садовод Хайдар", style := "elder", e = null) -> void:
	Talk.open(g, e, who, style, "Воткни саженец в свою землю, поливай, и через три дня он выше тебя. А дальше корми семью. Что берёшь?" if g.Yard.own(g).size() > 0 else "Саженцы хорошие, да сажать тебе некуда. Купи сперва землю с лавкой, а деревья у меня не убегут.", goods(g))
	Talk.on["purse"] = func(): return g.Yard.have(g, "coins")


static func goods(g, back = null) -> Array:
	var out := []
	for id in KIND:
		var n := stock(id, "sap")
		out.append({"t": "%s%s" % [KIND[id]["name"], ", есть %d" % n if n > 0 else ""], "sub": "%d" % price(id), "act": func(): return buy(g, id, back)})
	out.append({"t": "Уйти", "act": func(): return ""} if back == null else {"t": "Назад", "act": back})
	return out


static func price(id: String) -> int:
	return int(KIND[id]["price"])


static func buy(g, id: String, back = null):
	if stock(id, "sap") >= 20:
		return "Куда тебе столько? Посади сперва эти."
	if not g.Yard._pay(g, price(id)):
		return "Не хватает монет: беру и из сумки, и из твоего тайника."
	add(id, "sap")
	choice = id
	from = "sap"
	g._save()
	return {"line": "%s, сорт хороший. %s" % [KIND[id]["name"], "Приходи в комнату деревьев своей лавки, встань на пустую землю и жми E."], "opts": goods(g, back), "mood": "glad"}


static func seller(g) -> Vector2:
	for p in g.town.cell_of("bazaar").get("props", []):
		if p["name"] == "nihol_stall":
			return p["pos"]
	return g.town.cell_of("bazaar")["start"] * TS


# ближайшее дикое дерево с плодами, а не сезон или всё собрано — садовод
static func where(g) -> Dictionary:
	var best := {}
	var far := INF
	for p in g.town.props_all:
		if p.has("tid") and wild_ripe(g, p) and g.Road.open(g, g.town.cells[p["cell"]]["id"]) and p["pos"].distance_to(g.hero.pos) < far:
			far = p["pos"].distance_to(g.hero.pos)
			best = {"name": KIND[p["tree"]]["name"], "at": p["pos"]}
	return best if not best.is_empty() else {"name": "Садовод Хайдар", "at": seller(g)}


# ---------- вид ----------

# столбец в ленте дерева: цвет, лето, осень, лето с плодами, осень с плодами, а зимой голые ветки
static func look(g, id: String, fruit: bool, s := -1) -> Array:
	if s < 0:
		s = seen(g)
	if s == 3:
		return ["tut", 24]
	if id == "tut":
		return ["tut", 8 if fruit else (0 if s < 2 else 16)]
	return [KIND[id]["art"], (3 if s < 2 else 4) * 8 if fruit else s * 8]


# какое время года видно вокруг. На улице земля и крыши нарисованы в тот сезон, в какой вор вошёл в район:
# деревья берут тот же, иначе с новым днём они одни вдруг голые и в снегу. Что плодоносит, решает g.season()
static func seen(g) -> int:
	if g.houses.on or g.mode == "lair":
		return 1      # во дворе дома и под землёй снега нет: дерево всегда зелёное
	return g.lvl.season if g.mode == "play" and g.lvl != null else g.season()


static func _tex_name(q: Array) -> String:
	return "tut~" if q[0] == "tut" else q[0]


static func paint(g, c: CanvasItem, id: String, fruit: bool, pos: Vector2, bend: float, mod: Color, shake := 0.0) -> void:
	var at := pos + Vector2(roundf(sin(g.time * 55.0) * shake * 5.0), 0)
	if not Pix.Props.has("tut"):      # F2: прежние рисунки
		Pix.sway(c, "tut" if id == "tut" else "anar", at, 3, 1 if seen(g) < 2 else seen(g), bend, mod)
		return
	var q := look(g, id, fruit)
	Pix.sway(c, _tex_name(q), at, 3, int(q[1]) + int(g.time * 5.0 + pos.x * 0.013) % 8, bend * 0.6 + shake * 9.0 * sin(g.time * 30.0), mod)


static func shiver(g, p: Dictionary) -> float:
	return clampf(1.0 - (g.time - float(p.get("shake", -9.0))) / 0.3, 0.0, 1.0)


# дерево на улице: зовёт _draw_prop вместо прежнего тутовника
static func paint_wild(g, c: CanvasItem, p: Dictionary, bend: float, mod: Color) -> void:
	paint(g, c, p["tree"], wild_ripe(g, p), p["pos"], bend, mod, shiver(g, p))
	plate(g, p)


static func _paint_low(g, c: CanvasItem, at: Vector2, up: int, season: int) -> void:
	Pix.shadow(c, at + Vector2(0, -3), 20.0, 0.35)
	if up < 0:
		Pix.spr(c, "tonka", at + Vector2(0, 6), 3)
		return
	Pix.sway(c, "nihol", at + Vector2(0, 6), 3, up * 3 + (0 if season < 2 else season - 1), g.air.gust(at) * (1.0 + up), Color.WHITE)


static func _paint_vine(g, c: CanvasItem, at: Vector2, n: int) -> void:
	Pix.shadow(c, at + Vector2(0, -4), 24.0, 0.4)
	g.Yard.Land.Art.vine(c, at, 0 if seen(g) == 3 else n, g.time)


# своё дерево: at — низ клетки
static func draw_lot(g, c: CanvasItem, lot: Dictionary, k: String, at: Vector2, p := {}) -> void:
	var b: Dictionary = lot.get("beds", {}).get(k, {})
	if b.is_empty() or not mine(b):
		return
	var foot := at + Vector2(0, -8)
	var up := stage(b)
	if up < 3:
		_paint_low(g, c, foot - Vector2(0, 6), up, seen(g))
		if dry(g, b):
			var d := foot + Vector2(0, [-50, -92, -150][up] + sin(g.time * 3.0) * 2.0)
			c.draw_colored_polygon(PackedVector2Array([d + Vector2(0, -8), d + Vector2(5, 1), d + Vector2(0, 5), d + Vector2(-5, 1)]), Color("2a5a88"))
			c.draw_circle(d + Vector2(0, 1), 3.6, Color("5ac8f0"))
			c.draw_rect(Rect2(d + Vector2(-2, -1), Vector2(1.5, 2)), Color.WHITE)
		return
	var h: Vector2 = g.hero.pos
	var mod := Color(1, 1, 1, 0.4 if h.y < foot.y - 16.0 and h.y > foot.y - 142.0 and absf(h.x - foot.x) < 72.0 else 1.0)
	Pix.shadow(c, foot + Vector2(0, -3), 60.0, 0.4)
	paint(g, c, b["crop"], ripe(g, b), foot, g.air.gust(foot) * 5.0, mod, shiver(g, p))


static func _paint_drop(g, c: CanvasItem, p: Dictionary) -> void:
	var u := clampf(float(p["age"]) / 0.45, 0.0, 1.0)
	if p["age"] < 0.0:
		return
	var at: Vector2 = (p["from"] as Vector2).lerp(p["to"], u) + Vector2(0, -sin(u * PI) * 34.0)
	if u >= 1.0:
		at.y -= absf(sin(g.time * 2.4 + p["pos"].x)) * 3.0
	Pix.shadow(c, p["to"] + Vector2(0, -2), 14.0, 0.35)
	if p["drop"] == "pouch":
		if String(p["seed"]).begins_with("sap:"):
			c.draw_circle(p["to"] + Vector2(0, -14), 24.0 + sin(g.time * 3.0) * 2.0, Color(0.75, 1.0, 0.5, 0.16))      # саженец заметен издалека
		g.Pouch.icon(g, c, p["seed"], at - Vector2(0, 16))
		return
	Pix.spr(c, "gola" if p["drop"] == "wood" else "s_" + String(p["seed"]), at, 3 if p["drop"] == "wood" else 2)


# табличка у дерева: что на нём и чем взять
static func plate(g, p: Dictionary) -> void:
	var d: float = p["pos"].distance_to(g.hero.pos)
	if d > 170.0 or d < REACH or p.get("up", 3) < 3 or g.wanted:
		return
	if wild_ripe(g, p):
		g.price_tags.append([p["pos"], String(KIND[p["tree"]]["name"])])


# поверх мира: падающий ствол, плоды в полёте, клетка под посадку
static func draw_over(g, c: CanvasItem) -> void:
	for f in falls:
		var u: float = f["t"]
		var a: float = minf(1.0, u * u * 2.6) * PI * 0.47 * float(f["side"])
		var t: Texture2D = Pix.tex(_tex_name(f["look"]), int(f["look"][1]))
		c.draw_set_transform(f["at"] + Vector2(0, -8), a, Vector2.ONE)
		c.draw_texture_rect(t, Rect2(Vector2(-t.get_width() * 0.75, -t.get_height() * 1.5), t.get_size() * 1.5), false, Color(1, 1, 1, clampf((1.0 - u) * 4.0, 0.0, 1.0)))
	c.draw_set_transform(Vector2.ZERO)
	for f in fly:
		if f["t"] <= 0.0:
			continue
		var u: float = f["t"]
		var to: Vector2 = g.hero.pos + Vector2(0, -34)
		Pix.spr_center(c, "m_" + String(f["id"]), (f["from"] as Vector2).lerp(to, u * u) + Vector2(0, -sin(u * PI) * 26.0), 2)
	var o: Dictionary = g.Stead.near
	if o.get("kind", "") == "hole" and g.houses.on:
		var r := Rect2(g.Yard.foot(g, o["cell"]) - Vector2(24, 48), Vector2(48, 48))
		c.draw_rect(r.grow(-3), Color(0.62, 0.9, 0.45, 0.16 + 0.06 * sin(g.time * 4.0)))
		for q in [[r.position, Vector2(1, 1)], [Vector2(r.end.x, r.position.y), Vector2(-1, 1)], [Vector2(r.position.x, r.end.y), Vector2(1, -1)], [r.end, Vector2(-1, -1)]]:
			c.draw_line(q[0] + q[1] * 3.0, q[0] + q[1] * Vector2(14, 3), Color("c8f08a"), 2.0)
			c.draw_line(q[0] + q[1] * 3.0, q[0] + q[1] * Vector2(3, 14), Color("c8f08a"), 2.0)
		Pix.sway(c, "nihol", r.position + Vector2(24, 42), 3, 3 if from == "sap" else 0, 0.0, Color(1, 1, 1, 0.55))


static func draw_hero(g) -> bool:
	var h = g.hero
	if h.dead or not on(g):
		return false
	var r: Dictionary = h.ride
	var t: float = r["t"]
	var up := clampf(t / HIT_AT, 0.0, 1.0)
	var down := clampf((t - HIT_AT) / (SWING - HIT_AT), 0.0, 1.0)
	var frame := int(up * 4.99) if t < HIT_AT * 0.86 else int(lerpf(7.0, 5.0, down))
	var side := 1.0 if cos(h.face) >= 0.0 else -1.0
	var style: String = g._hero_style()
	Pix.shadow(g.world, h.pos + Vector2(0, -3), 22.0, 0.45)
	g.hero_look = [style, "chop", frame, h.face]
	g._spr_rig(style, h.face, "chop", frame, h.pos)
	var ang := lerpf(-0.6, -2.3, smoothstep(0.0, 0.7, up)) if t < HIT_AT * 0.86 else lerpf(0.35, -0.3, down)
	Art.tool(g.world, r["tool"], g._hand(style, "chop", frame, h.face, h.pos), ang, side, r.get("copper", false))
	return true
