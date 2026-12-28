extends RefCounted
# Участок с готовыми постройками. Земля куплена вместе с лавкой, дальше она растёт по заготовкам: игрок сам ничего не рисует по клеткам.
# Порядок один и тот же: выбрал у строителя (или B) → заплатил → принёс материал → строители работают несколько минут → постройка стоит.
# Место каждой постройки известно заранее, вместе с ней даётся и земля под неё. Лавка во время стройки торгует.
# lot["lvl"]: 0 — построено самим игроком в старых сохранениях, 1 — лавка, 2 — большая, 3 — торговый дом. lot["adds"] — остальное.
# lot["work"]: {id, put: {вид: сколько отдано}, end: когда закончат по часам лавки, -1 — ждут материал}.
const TS := 48.0
const Pix := preload("res://pix.gd")
const B := preload("res://blocks.gd")
const Land := preload("res://land.gd")
const Stead := preload("res://stead.gd")
const Talk := preload("res://talk.gd")
const Builders := preload("res://builders.gd")
const Strangers := preload("res://strangers.gd")
const Way := preload("res://way.gd")
const MASTER := "Уста Рахим"
const LOOK := "smith"
# set — что стоит, клетки участка; room — какая комната открывается вместе с постройкой (wing.gd); lvl — размер самой лавки; mins — минуты
const LIST := {
	"shop": {"name": "Лавка", "gives": "На витрине 8 мест вместо 4, крепкие стены.", "lvl": 1, "coins": 200, "need": {"wood": 10, "clay": 8}, "mins": 2,
		"set": [["counter", 10, 11], ["counter", 11, 11], ["counter", 14, 11], ["counter", 15, 11], ["till", 12, 9], ["sign", 10, 14], ["plant", 8, 9], ["plant", 8, 14]], "rug": Rect2i(12, 11, 2, 3)},
	"house": {"name": "Большая лавка", "gives": "Комната шире, на витрине 16 мест вместо 8.", "lvl": 2, "coins": 250, "need": {"wood": 12, "brick": 12}, "mins": 4,
		"set": [["shelf", 7, 8], ["shelf", 8, 8], ["shelf", 9, 8], ["shelf", 10, 8], ["till", 13, 8], ["counter", 9, 11], ["counter", 16, 11], ["lantern", 6, 8], ["lantern", 19, 8], ["sign", 10, 14], ["plant", 6, 14], ["plant", 19, 14]], "rug": Rect2i(11, 10, 4, 4)},
	"hall": {"name": "Торговый дом", "gives": "Большой зал: на витрине 30 мест и два сундука под краденое.", "lvl": 3, "coins": 600, "need": {"wood": 20, "brick": 20, "stone": 16, "iron": 3}, "mins": 8,
		"set": [["shelf", 5, 6], ["shelf", 6, 6], ["shelf", 7, 6], ["shelf", 8, 6], ["shelf", 19, 6], ["shelf", 20, 6], ["chest", 10, 6], ["chest", 11, 6], ["till", 13, 6], ["counter", 7, 9], ["counter", 8, 9], ["counter", 17, 9], ["counter", 18, 9], ["counter", 8, 12], ["counter", 17, 12],
			["lantern", 4, 6], ["lantern", 21, 6], ["sign", 10, 14], ["plant", 4, 14], ["plant", 21, 14]], "rug": Rect2i(11, 8, 4, 6)},
	"store": {"name": "Склад с погребом", "gives": "Отдельная комната: два сундука спасут товар от разбоя, будка для пса и ход прямо в логово.", "room": "store", "coins": 150, "need": {"wood": 12, "stone": 6, "iron": 2}, "mins": 3,
		"set": [["chest", 26, 7], ["chest", 27, 7], ["cellar", 31, 7], ["kennel", 32, 13]]},
	"garden": {"name": "Комната земледелия", "gives": "Шесть грядок: морковь, лук, редька, дыни, арбузы и тыквы. Тут же потом встанут лоза, хауз и поле.", "room": "garden", "coins": 90, "need": {"wood": 6, "clay": 6}, "mins": 2,
		"set": [["bed", -4, 6], ["bed", -3, 6], ["bed", -2, 6], ["bed", -4, 7], ["bed", -3, 7], ["bed", -2, 7]]},
	"orchard": {"name": "Комната деревьев", "gives": "Место под двадцать деревьев и три саженца в придачу: яблоня, урюк и черешня.", "room": "orchard", "after": "garden", "coins": 140, "need": {"wood": 6, "clay": 4}, "mins": 2,
		"set": [["bench", -10, 0], ["jug", -8, 0]]},
	"byre": {"name": "Комната животных", "gives": "Загон на восемь голов: корова, козы, овцы и куры дают молоко, шерсть и яйца. Скотину продают на Базаре.", "room": "byre", "after": "orchard", "coins": 160, "need": {"wood": 14, "clay": 4}, "mins": 3,
		"set": [["byre", 13, -6]]},
	"vines": {"name": "Виноградник", "gives": "Четыре лозы, каждая даёт две корзины винограда раз в три дня.", "after": "garden", "in": "garden", "coins": 90, "need": {"wood": 10}, "mins": 2,
		"set": [["vine", -4, 9], ["vine", -3, 9], ["vine", -2, 9], ["vine", -1, 9]]},
	"pond": {"name": "Хауз", "gives": "Пруд сам поит грядки и лозу вокруг, и пить из него можно.", "after": "garden", "in": "garden", "coins": 150, "need": {"stone": 14}, "mins": 3, "set": [], "fill": ["water", Rect2i(-9, 6, 4, 3)]},
	"field": {"name": "Поле пшеницы", "gives": "Пятнадцать клеток пшеницы: своя мука на лепёшки и самсу.", "after": "garden", "in": "garden", "coins": 120, "need": {"wood": 8, "clay": 4}, "mins": 3, "set": [], "fill": ["arable", Rect2i(-9, 11, 5, 3)]},
	"hands": {"name": "Угол работника", "gives": "Дехканин сам поливает, собирает урожай и сеет снова. 5 монет в день.", "after": "garden", "in": "garden", "coins": 150, "need": {"wood": 10, "clay": 12}, "mins": 4,
		"set": [["cot", -2, 13]]},
}
const FARM := ["garden", "orchard", "byre", "vines", "pond", "field", "hands"]
const Wing := preload("res://wing.gd")
# откуда материал: что сделать, где это на карте (место, клетка)
const FROM := {
	"wood": ["Руби тополя в кишлаке у реки", "village", Vector2(27, 36), "Тополя"],
	"clay": ["Копай глину у реки в квартале мастеров", "craft", Vector2(24, 40), "Глина"],
	"brick": ["Накопай глины у мастеров и обожги её там же в печи", "craft", Vector2(30, 12), "Печь для кирпича"],
	"stone": ["Коли камень на старом кладбище", "oldgrave", Vector2(34, 30), "Камень"],
	"iron": ["Выбей руду в подземелье, колодец на старом кладбище, и расплавь дома в горне", "oldgrave", Vector2(56.4, 23.0), "Руда, внизу"],
	"ore": ["Бей рудные жилы в подземелье, колодец на старом кладбище", "oldgrave", Vector2(56.4, 23.0), "Железная руда, внизу"],
	"ore_cu": ["Бей зелёные жилы в подземелье, колодец на старом кладбище", "oldgrave", Vector2(56.4, 23.0), "Медная руда, внизу"],
	"copper": ["Выбей зелёную медную руду в подземелье и расплавь дома в горне", "oldgrave", Vector2(56.4, 23.0), "Медная руда, внизу"]}
const COST := {"wood": 4, "clay": 3, "brick": 5, "stone": 6, "iron": 18}      # почём материал берут строители: дороже, чем у Салима
const POOR := "Не хватает монет: беру и из сумки, и из твоего тайника."

static var opened := false          # игрок уже говорил со строителем
static var gave := false            # уже отдавал материал


static func Y(g):
	return g.Yard


# ---------- что есть и что можно ----------

static func has(lot: Dictionary, id: String) -> bool:
	return int(lot.get("lvl", 0)) >= int(LIST[id]["lvl"]) if LIST[id].has("lvl") else id in lot.get("adds", [])


static func work(lot: Dictionary) -> Dictionary:
	return lot.get("work", {})


static func busy(lot: Dictionary) -> bool:
	return float(work(lot).get("end", -1.0)) >= 0.0


# почему ещё рано; "" — можно
static func early(lot: Dictionary, id: String) -> String:
	if id == "house" and lot.get("stall", false):
		return "Сначала лавка со стенами."
	if id == "hall" and not has(lot, "house"):
		return "Сначала большая лавка, потом торговый дом."
	var a: String = LIST[id].get("after", "")
	return "" if a == "" or has(lot, a) else "Сначала поставим: %s." % String(LIST[a]["name"]).to_lower()


static func shop_next(lot: Dictionary) -> String:
	if lot.get("stall", false):
		return "shop"
	return "house" if not has(lot, "house") else ("hall" if not has(lot, "hall") else "")


# какое место занимает постройка: сама лавка нужного размера, целая комната или кусок комнаты
static func rect(id: String) -> Rect2i:
	var q: Dictionary = LIST[id]
	if q.has("lvl"):
		return Wing.SHOP[int(q["lvl"])]
	if q.has("room"):
		return Wing.ROOMS[q["room"]]
	var all := cells(id).map(func(v): return v[1])
	var r := Rect2i(all[0], Vector2i.ONE)
	for c in all:
		r = r.merge(Rect2i(c, Vector2i.ONE))
	return r


# клетки готовой постройки: [вид, клетка]
static func cells(id: String) -> Array:
	var out: Array = LIST[id]["set"].map(func(q): return [q[0], Vector2i(q[1], q[2])])
	if LIST[id].has("fill"):
		var r: Rect2i = LIST[id]["fill"][1]
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				out.append([LIST[id]["fill"][0], Vector2i(x, y)])
	return out


static func left(lot: Dictionary) -> Dictionary:
	var w := work(lot)
	var out := {}
	if w.is_empty() or busy(lot):
		return out
	for r in LIST[w["id"]]["need"]:
		var n := int(LIST[w["id"]]["need"][r]) - int(w["put"].get(r, 0))
		if n > 0:
			out[r] = n
	return out


# сколько этого материала уже у вора: на складе и на себе
static func mine(g, r: String) -> int:
	return Y(g).have(g, r)


# сохранение или письмо друга: берём только понятное
static func clean(lot: Dictionary, l: Dictionary) -> void:
	lot["lvl"] = level(l)
	lot["stall"] = int(lot["lvl"]) == 0
	lot["adds"] = []
	for id in (l["adds"] if l.get("adds") is Array else []):
		if LIST.has(String(id)) and not LIST[String(id)].has("lvl") and not String(id) in lot["adds"]:
			lot["adds"].append(String(id))
	for id in lot["adds"]:
		_ground(lot, id)
	lot["work"] = {}
	var w = l.get("work")
	if w is Dictionary and LIST.has(str(w.get("id", ""))) and not has(lot, str(w["id"])):
		var put := {}
		for r in LIST[str(w["id"])]["need"]:
			put[r] = clampi(int(w["put"].get(r, 0)) if w.get("put") is Dictionary else 0, 0, int(LIST[str(w["id"])]["need"][r]))
		lot["work"] = {"id": str(w["id"]), "put": put, "end": float(w.get("end", -1.0))}


# размер лавки в сохранении. Участок без уровня куплен до строителя: там стояла готовая лавка
static func level(l: Dictionary) -> int:
	return 0 if l.get("stall", false) is bool and l.get("stall", false) else clampi(int(l.get("lvl", 1)), 1, 3)


# двор времён пустыря: все постройки те же, но уже в комнатах. Что ставили по клеткам сами, ложится на склад даром
static func old(l: Dictionary) -> bool:
	return not l.get("land") is Array or not Land.START in l["land"]


static func renew(lot: Dictionary, l: Dictionary) -> void:
	clean(lot, l)
	lot["blocks"] = {}
	lot["floors"] = {}
	lot["beds"] = {}
	lay(lot, ["stall", "shop", "house", "hall"][lot["lvl"]])
	for id in lot["adds"]:
		lay(lot, id)


# что в старом дворе ставили сами: детали на склад, деревья саженцами, а полный сундук переезжает в лавку целиком
static var dug := []              # деревья ждут, пока orchard.gd прочтёт сохранение

static func spare(l: Dictionary, lot: Dictionary) -> void:
	var Yd = load("res://yard.gd")
	var kits := ["fence", "clay_wall", "wood_wall", "brick_wall", "stone_wall", "window", "door"]
	var due := {}
	for k in lot["blocks"]:
		due[lot["blocks"][k][0]] = int(due.get(lot["blocks"][k][0], 0)) + 1
	var boxes: Dictionary = l["boxes"] if l.get("boxes") is Dictionary else {}
	for k in l["blocks"]:
		var b = l["blocks"][k]
		if not b is Array or b.size() != 2 or not B.LIST.has(String(b[0])) or int(b[1]) <= 0:
			continue
		var id := String(b[0])
		if id == "orch":
			dug.append([l, k])
		elif boxes.has(k) and boxes[k] is Dictionary and not boxes[k].is_empty() and not lot["blocks"].has(k):
			var c := _corner(lot)
			lot["blocks"][Yd.key(c)] = [id, int(B.LIST[id]["hp"])]
			lot["boxes"][Yd.key(c)] = load("res://coffer.gd").clean({k: boxes[k]}, l["blocks"]).get(k, {})
		elif int(due.get(id, 0)) > 0:
			due[id] -= 1
		elif not id in kits and not B.LIST[id].get("land", false):
			Yd.crates[id] = mini(99, int(Yd.crates.get(id, 0)) + 1)


static func _corner(lot: Dictionary) -> Vector2i:
	var r := Wing.shop(lot)
	for y in range(r.end.y - 1, r.position.y - 1, -1):
		for x in range(r.position.x, r.end.x):
			var c := Vector2i(x, y)
			if not Wing.clear(lot, c) and not lot["blocks"].has("%d,%d" % [x, y]):
				return c
	return r.position


static func trees() -> void:
	for q in dug:
		load("res://orchard.gd").saved(q[0], q[1])
	dug = []


# ---------- разговор# ---------- разговор со строителем ----------

static func open(g, lot: Dictionary) -> void:
	opened = true
	var m := page(g, lot)
	Talk.open(g, body(g), MASTER, LOOK, m["line"], m["opts"])
	Talk.on["purse"] = func(): return Y(g).have(g, "coins")      # платим и из сумки, и из тайника


# люди Рахима другу строят вдвое быстрее (kin.gd)
static func mins(g, id: String) -> int:
	return ceili(int(LIST[id]["mins"]) / (2.0 if g.Goals.Kin.perk("usta") else 1.0))


static func page(g, lot: Dictionary) -> Dictionary:
	var w := work(lot)
	var opts := []
	var line := ""
	if busy(lot):
		line = "%s: ещё %s. Занимайся своими делами, лавка пока торгует." % [LIST[w["id"]]["name"], lasts(g, lot)]
	elif not w.is_empty():
		return _want(g, lot)
	else:
		line = "Скажи, что ставить. Плати, и мы построим. Принесёшь материал сам, выйдет дешевле."
		var up := shop_next(lot)
		if up != "":
			var more := _row(g, lot, up)
			more["t"] = "Расширить лавку: %s" % String(more["t"]).to_lower()
			opts.append(more)
		if not has(lot, "store"):
			opts.append(_row(g, lot, "store"))
		var farm := FARM.filter(func(id): return not has(lot, id))
		var next: Array = farm.filter(func(id): return LIST[id].has("room") and early(lot, id) == "")
		if not next.is_empty():      # комнаты открываются по одной: земледелие, деревья, животные
			opts.append(_row(g, lot, next[0]))
			farm.erase(next[0])
		if farm.size() == 1 and has(lot, "garden"):
			opts.append(_row(g, lot, farm[0]))
		elif not farm.is_empty() and has(lot, "garden"):
			opts.append({"t": "Хозяйство: лоза, хауз, поле", "sub": "ещё %d" % farm.size(), "act": func(): return _farm(g, lot)})
		if opts.is_empty():
			line = "Всё, что я умею, в твоей лавке уже стоит. Лучше в Самарканде не найдёшь."
	var hurt := broken(lot)
	if not hurt.is_empty():
		opts.append({"t": "Починить сломанное: %d" % hurt.size(), "sub": words(fix_price(lot)), "act": func(): return _fix(g, lot)})
	if g.net.there and not g.foreign:
		opts.append({"t": "Лавка на двоих с другом: %s" % ("да" if Y(g).shared else "нет"), "act": func():
			Y(g).shared = not Y(g).shared
			return page(g, lot)})
	if not g.Goals.Kin.of("usta")["met"] or g.Goals.Kin.ready(g, "usta"):
		opts = g.Goals.Kin.opts(g, "usta", func(): return page(g, lot)["opts"]) + opts
	opts.append({"t": "Уйти", "act": func(): return ""})
	return {"line": line, "opts": opts}


static func _row(g, lot: Dictionary, id: String) -> Dictionary:
	return {"t": LIST[id]["name"], "sub": "%d монет, %d мин" % [int(LIST[id]["coins"]), mins(g, id)], "off": early(lot, id), "act": func(): return _about(g, lot, id)}


static func _farm(g, lot: Dictionary) -> Dictionary:
	var opts := FARM.filter(func(id): return not has(lot, id)).map(func(id): return _row(g, lot, id))
	opts.append({"t": "Назад", "act": func(): return page(g, lot)})
	return {"line": "Комната входит в цену. Что ставим?", "opts": opts}


# что это даёт и во что встанет: до денег
static func _about(g, lot: Dictionary, id: String, said := "") -> Dictionary:
	var all := int(LIST[id]["coins"]) + bill(LIST[id]["need"])
	return {"line": "%s\n%s за %d мин. Нужно: %s." % [said if said != "" else LIST[id]["gives"], "Построим", mins(g, id), words(LIST[id]["need"])], "opts": [
		{"t": "Заплатить за всё, материал купят сами", "sub": "%d монет" % all, "act": func():
			if Y(g).have(g, "coins") < all or not start(g, lot, id) or not supply(g, lot):
				return POOR
			return page(g, lot)},
		{"t": "Строим, материал принесу сам", "sub": "%d монет" % int(LIST[id]["coins"]), "act": func():
			if not start(g, lot, id):
				return POOR
			return _want(g, lot)},
		{"t": "Назад", "act": func(): return page(g, lot)}]}


# во сколько встанет материал, если его купят строители
static func bill(need: Dictionary) -> int:
	var n := 0
	for r in need:
		n += int(COST[r]) * int(need[r])
	return n


# строители сами докупают, чего не хватает, и сразу начинают
static func supply(g, lot: Dictionary) -> bool:
	var need := left(lot)
	if need.is_empty() or not Y(g)._pay(g, bill(need)):
		return false
	var w := work(lot)
	for r in need:
		w["put"][r] = int(LIST[w["id"]]["need"][r])
	g._sfx("coins", null, 0.0)
	_begin(g, lot)
	g._save()
	return true


static func start(g, lot: Dictionary, id: String) -> bool:
	if not work(lot).is_empty() or has(lot, id) or early(lot, id) != "" or not Y(g)._pay(g, int(LIST[id]["coins"])):
		return false
	lot["work"] = {"id": id, "put": {}, "end": -1.0}
	g._save()
	return true


# ждут материал: сколько есть, где взять остальное
static func _want(g, lot: Dictionary) -> Dictionary:
	var w := work(lot)
	var need := left(lot)
	var opts := []
	var can: Array = need.keys().filter(func(r): return mine(g, r) > 0)
	if not can.is_empty():
		var give := {}
		for r in can:
			give[r] = mini(need[r], mine(g, r))
		opts.append({"t": "Отдать материал", "sub": words(give), "act": func():
			hand_over(g, lot)
			return page(g, lot)})
	var line := "%s. Осталось принести: %s." % [LIST[w["id"]]["name"], words(need)]
	opts.append({"t": "Купите материал сами", "sub": "%d монет" % bill(need), "act": func(): return page(g, lot) if supply(g, lot) else POOR})
	var lack: Array = need.keys().filter(func(r): return mine(g, r) < int(need[r]))
	if not lack.is_empty():
		line += "\n%s." % FROM[lack[0]][0]
	for r in lack.slice(0, 3):
		opts.append({"t": "Веди меня туда, где %s" % B.RES[r], "act": func():
			point(g, r)
			return "%s. Выйди на улицу, стрелка доведёт. Ещё материал продаёт скупщик Салим на Базаре." % FROM[r][0]})
	opts.append({"t": "Передумал, верни деньги", "act": func():
		cancel(g, lot)
		return page(g, lot)})
	opts.append({"t": "Уйти", "act": func(): return ""})
	return {"line": line, "opts": opts}


static func words(need: Dictionary) -> String:
	return ", ".join(need.keys().map(func(r): return "%s %d" % [B.RES[r], int(need[r])]))


static func point(g, r: String) -> void:
	var s := _spot(r)
	Way.used = true
	Way.pin = {"key": s["key"], "name": s["name"], "at": g.Supply.nearest(g, r)}
	if g.town != null:
		g.town.mark = ""


static func hand_over(g, lot: Dictionary) -> void:
	var w := work(lot)
	var need := left(lot)
	var n := 0
	for r in need:
		var k := mini(int(need[r]), Y(g).have(g, r))
		if k > 0:
			Y(g).spend(g, {r: k})
			w["put"][r] = int(w["put"].get(r, 0)) + k
			n += k
	if n == 0:
		return
	gave = true
	g._sfx("stick", null, 0.0)
	if left(lot).is_empty():
		_begin(g, lot)
	g._save()


# материал собран: строители за работой
static func _begin(g, lot: Dictionary) -> void:
	var w := work(lot)
	_ground(lot, w["id"])
	w["end"] = g.Shop.now(g) + mins(g, w["id"]) * 60.0
	g._sfx("good", null, 0.0)
	g._say("Материал собран. %s: %s, и готово." % [LIST[w["id"]]["name"], lasts(g, lot)], 5.0)
	if Y(g).here(g) == lot:
		Y(g).rebuild(g)
		crowd(g, lot)


static func cancel(g, lot: Dictionary) -> void:
	var w := work(lot)
	if w.is_empty() or busy(lot):
		return
	g.hero.coins += int(LIST[w["id"]]["coins"])
	for r in w["put"]:
		Y(g).gain(g, r, int(w["put"][r]))
	lot["work"] = {}
	g._sfx("coins", null, 0.0)
	g._save()


static func seconds(g, lot: Dictionary) -> float:
	return maxf(0.0, float(work(lot).get("end", 0.0)) - g.Shop.now(g)) if busy(lot) else 0.0


static func lasts(g, lot: Dictionary) -> String:
	var s := seconds(g, lot)
	return "%d мин" % ceili(s / 60.0) if s > 60.0 else "%d сек" % ceili(s)


# ---------- починка ----------

static func broken(lot: Dictionary) -> Array:
	return lot["blocks"].keys().filter(func(k): return int(lot["blocks"][k][1]) < int(B.LIST[lot["blocks"][k][0]]["hp"]))


static func fix_price(lot: Dictionary) -> Dictionary:
	var n := 0
	for k in broken(lot):
		var b: Array = lot["blocks"][k]
		n += 3 if int(b[1]) <= 0 else 1
	return {"coins": n}


static func _fix(g, lot: Dictionary):
	if not Y(g)._pay(g, int(fix_price(lot)["coins"])):
		return "Не хватает монет: беру и из сумки, и из твоего тайника."
	for k in broken(lot):
		lot["blocks"][k][1] = int(B.LIST[lot["blocks"][k][0]]["hp"])
	g._sfx("anvil", null, -6.0)
	_free(g, lot)
	Y(g).rebuild(g)
	g._save()
	return page(g, lot)


# ---------- готово ----------

static func tick(g, lot: Dictionary) -> void:
	if not busy(lot) or g.Shop.now(g) < float(lot["work"]["end"]):
		return
	var home: bool = Y(g).here(g) == lot and g.mode == "play"
	if home and (not g.Shop.live_raid.is_empty() or not g.hero.dead and g.hero.hp <= 0):
		return
	var id: String = lot["work"]["id"]
	set_up(g, lot, id)
	if home:
		if Talk.on != null:
			Talk.close()
		for e in g.enemies:
			e.gone = true
		g.enemies = []
		_free(g, lot)
		Y(g).rebuild(g)
		g.Shop.arrive(g, lot)
		Land.hand(g, lot)
		people(g, lot)
		var r := rect(id)
		for x in range(r.position.x, r.end.x, 2):
			g.juice.dust(Y(g).foot(g, Vector2i(x, r.end.y - 1)), 6, Vector2.ZERO, 1.3)
		g._sfx("crash", null, -10.0)
	g._sfx("good", null, 0.0)
	g._say("%s: готово! %s" % [LIST[id]["name"], LIST[id]["gives"]], 7.0)
	g._save()


# поставить постройку сразу. Что игрок когда-то построил на этом месте сам, возвращается на склад
static func set_up(g, lot: Dictionary, id: String) -> void:
	var dog := int(lot["dog"])
	if LIST[id].has("lvl"):
		_clear(g, lot, Wing.shop(lot), false)
	for q in cells(id):
		_clear(g, lot, Rect2i(q[1], Vector2i.ONE), true)
	lay(lot, id)
	if dog > 0 and not Y(g).has(lot, "kennel"):
		lot["dog"] = 0
		g.pen.append({"kind": "dog", "owner": "", "hid": -1, "lv": dog, "own": true, "with": false})
	if id == "orchard" and not g.Orchard.gift:
		g.Orchard.gift = true
		for q in ["olma", "orik", "gilos"]:
			g.Orchard.add(q, "sap")


# сами вещи на свои клетки, без игры: так же ставит и купленная лавка, и старое сохранение. "stall" — первый лоток
static func lay(lot: Dictionary, id: String) -> void:
	var Yd = load("res://yard.gd")
	if id == "stall":
		Yd.Market.set_up(lot)
		return
	_ground(lot, id)
	if LIST[id].has("lvl"):
		lot["lvl"] = int(LIST[id]["lvl"])
		lot["stall"] = false
		var r: Rect2i = LIST[id]["rug"]
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				lot["floors"][Yd.key(Vector2i(x, y))] = "rug"
	elif not id in lot["adds"]:
		lot["adds"].append(id)
	for q in cells(id):
		if B.LIST[q[0]].get("one", false) and Yd.has(lot, q[0]):
			continue
		lot["blocks"][Yd.key(q[1])] = [q[0], int(B.LIST[q[0]]["hp"])]
	lot["work"] = {}


# комната под постройку открывается, как только началась работа
static func _ground(lot: Dictionary, id: String) -> void:
	var room: String = LIST[id].get("room", LIST[id].get("in", ""))
	var parts: Array = Land.parts(lot).duplicate()
	if room != "" and not room in parts:
		parts.append(room)
	lot["land"] = parts


static func _clear(g, lot: Dictionary, r: Rect2i, back: bool) -> void:
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var k: String = Y(g).key(Vector2i(x, y))
			lot["floors"].erase(k)
			if not lot["blocks"].has(k):
				continue
			var b: Array = lot["blocks"][k]
			g.Orchard.saved(lot, k)
			Stead.gone(lot, k)
			if B.LIST[b[0]].get("furn", false):
				g.furn_stock[b[0]] = int(g.furn_stock.get(b[0], 0)) + 1
			elif back and int(b[1]) > 0:
				for m in B.LIST[b[0]]["cost"]:
					Y(g).gain(g, m, int(B.LIST[b[0]]["cost"][m]))
			lot["blocks"].erase(k)


# вор стоит там, где сейчас встанет стена: отойдёт к воротам
static func _free(g, lot: Dictionary) -> void:
	var c: Vector2i = Vector2i((g.hero.pos / TS).floor()) - Y(g).org(g)
	for d in [Vector2i.ZERO, Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		var k: String = Y(g).key(c + d)
		if Y(g).whole(lot, k) and B.LIST[lot["blocks"][k][0]].get("solid", false):
			g.hero.pos = Y(g).foot(g, Y(g).GATE) + Vector2(24, -34)
			for a in g.hero.pets:
				if a.has("pos"):
					a["pos"] = g.hero.pos + Vector2(-30, 6)
			return


# ---------- люди и стройка на участке ----------

static func body(g):
	for e in g.enemies:
		if e.job.has("master_builder") and not e.dead and not e.gone:
			return e
	return null


# строитель ждёт у ворот, E открывает разговор
static func people(g, lot: Dictionary) -> void:
	if body(g) == null and g.Shop.live_raid.is_empty():
		var at: Vector2 = Y(g).foot(g, Vector2i(16, 13)) + Vector2(8, -14)
		var e = Strangers._man(g, LOOK, at.x / TS, at.y / TS, _stand, {"master_builder": true})
		e.nm = MASTER
		e.face = PI / 2.0
		g.Shop.Crew.point(g, e, "Строитель: расширить лавку, открыть комнату", func(gm): open(gm, Y(gm).here(gm)))
	crowd(g, lot)


static func _stand(g, e, dt: float) -> void:
	e.moving = false
	var v: Vector2 = g.hero.pos - e.pos
	e.face = lerp_angle(e.face, v.angle() if v.length() < 170.0 else PI / 2.0, minf(1.0, dt * 6.0))


# двое рабочих у стройки, днём
static func crowd(g, lot: Dictionary) -> void:
	if not busy(lot) or not g._is_day() or g.enemies.any(func(e): return e.job.has("builder")):
		return
	var id: String = lot["work"]["id"]
	var r := rect(id)
	if LIST[id].has("lvl"):
		r = Wing.shop(lot)
	elif not LIST[id].has("room"):
		r = rect(LIST[id]["in"])
	var at: Vector2 = Y(g).foot(g, Vector2i(r.get_center().x, r.end.y - 3)) - Vector2(0, 40)
	Builders.add(g, {"at": at, "set": g.props.filter(func(p): return p.has("pile") and p.has("site"))})
	for e in g.enemies:
		if e.job.has("builder"):
			e.job["run"] = _live


# стемнело: рабочие уходят за ворота, а не в дом на улице
static func _live(g, e, dt: float) -> void:
	if g._is_day():
		Builders.live(g, e, dt)
		return
	e.job["load"] = ""
	var door: Vector2 = Y(g).foot(g, Y(g).GATE) + Vector2(24, -30)
	g._follow(e, door, 80.0, dt)
	e.job["home_t"] = float(e.job.get("home_t", 0.0)) + dt
	if e.pos.distance_to(door) < 24.0 or e.job["home_t"] > 16.0:
		e.gone = true


# где идёт стройка: леса у верхней стены комнаты, колышки там, где встанут вещи, и кучи материала. Зовётся из yard.rebuild
static func site(g, lot: Dictionary) -> void:
	if not busy(lot):
		return
	var id: String = lot["work"]["id"]
	var o: Vector2i = Y(g).org(g)
	var r := Wing.shop(lot) if LIST[id].has("lvl") else rect(id)
	if LIST[id].has("lvl") or LIST[id].has("room"):
		for x in [r.position.x, r.end.x - 1]:
			for y in 2:
				var c := Vector2i(x, r.position.y + y)
				if not Wing.clear(lot, c):
					_solid(g, lot, c, o, func(cv, p): _scaffold(g, cv, p["pos"], y == 0))
	else:
		for q in cells(id):
			_solid(g, lot, q[1], o, func(cv, p): _rising(g, cv, p["pos"]))
	var heaps := _heaps(lot, id)
	var list: Array = LIST[id]["need"].keys()
	for i in mini(2, heaps.size()):
		var c: Vector2i = heaps[i]
		if not Land.owns(lot, c) or lot["blocks"].has(Y(g).key(c)):
			continue
		var res: String = list[i % list.size()]
		_solid(g, lot, c, o, func(cv, p):
			Pix.shadow(cv, p["pos"] + Vector2(0, -3), 24.0, 0.4)
			B.spr(cv, "boards" if res == "wood" else "bricks", p["pos"], Color.WHITE if res != "stone" else Color(0.8, 0.86, 0.95)))
		g.props[-1]["pile"] = id
		g.props[-1]["site"] = true
		g.props[-1]["res"] = "wood" if res == "wood" else "brick"


static func _heaps(lot: Dictionary, id: String) -> Array:
	if LIST[id].has("lvl"):
		var s := Wing.shop(lot)
		return [s.end - Vector2i(2, 2), Vector2i(s.position.x + 1, s.end.y - 2)]
	var r := rect(id)
	if LIST[id].has("room"):
		return [r.end - Vector2i(3, 2), Vector2i(r.position.x + 2, r.end.y - 2)]
	return [Vector2i(0, 14), Vector2i(0, 5)]


static func _solid(g, lot: Dictionary, c: Vector2i, o: Vector2i, draw: Callable) -> void:
	if not Land.owns(lot, c) or lot["blocks"].has(Y(g).key(c)) or Y(g).gate(c):
		return
	g.lvl.astar.set_point_solid(o + c, true)
	g.props.append({"name": "block", "block": "", "id": "site", "pos": Y(g).foot(g, c) - Vector2(0, 2), "cols": [[Vector2(0, -20), 21.0]], "los": false, "kind": "deco", "taken": false, "t": 0.0, "label": "", "draw": draw})


static func done_part(g, lot: Dictionary) -> float:
	return clampf(1.0 - seconds(g, lot) / (mins(g, lot["work"]["id"]) * 60.0), 0.0, 1.0) if busy(lot) else 0.0


# ---------- вид ----------

# колышки с верёвкой: здесь встанет вещь
static func _rising(_g, c: CanvasItem, at: Vector2) -> void:
	at += Vector2(0, 2)
	c.draw_rect(Rect2(at + Vector2(-3, -22), Vector2(6, 22)), Color("3a2418"))
	c.draw_rect(Rect2(at + Vector2(-1.5, -20.5), Vector2(3, 19)), Color("a5703f"))
	c.draw_line(at + Vector2(-24, -15), at + Vector2(24, -15), Color("d8c08a"), 1.5)


# леса: стойки и дощатые настилы
static func _scaffold(_g, c: CanvasItem, at: Vector2, plank: bool) -> void:
	var dark := Color("3a2418")
	for x in [-19, 19]:
		c.draw_rect(Rect2(at + Vector2(x - 4.5, -108), Vector2(9, 108)), dark)
		c.draw_rect(Rect2(at + Vector2(x - 3, -106.5), Vector2(6, 105)), Color("a5703f"))
		c.draw_rect(Rect2(at + Vector2(x - 3, -106.5), Vector2(1.5, 105)), Color("d19a5e"))
	if plank:
		c.draw_line(at + Vector2(-18, -8), at + Vector2(18, -52), dark, 6.0)
		c.draw_line(at + Vector2(-18, -8), at + Vector2(18, -52), Color("8a5a34"), 3.0)
	for y in [-54, -98]:
		c.draw_rect(Rect2(at + Vector2(-25.5, y - 1.5), Vector2(51, 10.5)), dark)
		c.draw_rect(Rect2(at + Vector2(-24, y), Vector2(48, 7.5)), Color("b98048"))
		c.draw_rect(Rect2(at + Vector2(-24, y), Vector2(48, 1.5)), Color("e0b070"))


# полоска над стройкой: сколько осталось
static func draw_high(g, c: CanvasItem, lot: Dictionary) -> void:
	if not busy(lot):
		return
	Builders.draw(g, c)
	var id: String = lot["work"]["id"]
	var r: Rect2i = rect(id) if not LIST[id].has("lvl") else Wing.shop(lot)
	var at: Vector2 = Y(g).foot(g, Vector2i(r.position.x, r.position.y)) + Vector2(r.size.x * TS * 0.5 - 24.0, -48.0 - 118.0)
	var t := "%s: %s" % [LIST[id]["name"], lasts(g, lot)]
	var f := ThemeDB.fallback_font
	var wide := maxf(150.0, f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 24.0)
	c.draw_rect(Rect2(at + Vector2(-wide * 0.5, -14), Vector2(wide, 40)), Color(0.07, 0.05, 0.08, 0.86))
	c.draw_string(f, at + Vector2(-wide * 0.5, 3), t, HORIZONTAL_ALIGNMENT_CENTER, wide, 15, Color("ffe9a0"))
	c.draw_rect(Rect2(at + Vector2(-wide * 0.5 + 10, 11), Vector2(wide - 20, 7)), Color(1, 1, 1, 0.16))
	c.draw_rect(Rect2(at + Vector2(-wide * 0.5 + 10, 11), Vector2((wide - 20) * done_part(g, lot), 7)), Color("7fcf6a"))


# строка под часами: чего ждёт стройка
static func line(g) -> String:
	for lot in Y(g).own(g):
		if busy(lot):
			return "%s: ещё %s" % [LIST[lot["work"]["id"]]["name"], lasts(g, lot)]
		if not work(lot).is_empty():
			var need: Dictionary = LIST[lot["work"]["id"]]["need"]
			if left(lot).keys().all(func(r): return mine(g, r) >= int(left(lot)[r])):
				return "Стройка: всё собрал, отдай строителю в лавке"
			return "Стройка: " + ", ".join(need.keys().map(func(r): return "%s %d/%d" % [B.RES[r], mini(int(need[r]), int(lot["work"]["put"].get(r, 0)) + mine(g, r)), int(need[r])]))
	return ""


# ---------- карта города ----------

static func _spot(r: String) -> Dictionary:
	return {"key": "res:" + r, "cell": FROM[r][1], "name": FROM[r][3], "what": "Материал: %s" % B.RES[r], "at": (Way.off(FROM[r][1]) + FROM[r][2]) * TS}


# свой участок виден всегда, материал рисует supply.gd
static func sights(g) -> Array:
	var out := []
	for lot in Y(g).own(g):
		for d in g.houses.doors:
			if d["id"] == lot["id"]:
				out.append({"key": "lot:" + lot["id"], "cell": d["cell"], "name": "Твоя лавка", "what": "Стройка: ещё %s" % lasts(g, lot) if busy(lot) else ("Строитель ждёт материал" if not work(lot).is_empty() else "Комнаты и товар"), "at": d["at"]})
				break
	return out
