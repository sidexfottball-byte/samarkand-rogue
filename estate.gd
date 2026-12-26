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
const FIRST := Rect2i(9, 7, 7, 5)                  # лавка, что стоит с первого дня
# at — левый верхний угол; more — что ещё ставится, клетки участка; land — какие куски земли даются; mins — минуты
const LIST := {
	"shop": {"name": "Лавка со стенами", "gives": "На витрине 8 мест вместо 4, свои стены и дверь.", "at": Vector2i(9, 7), "lvl": 1, "coins": 200, "need": {"wood": 10, "clay": 8}, "mins": 2,
		"more": [["till", 10, 8], ["sign", 10, 12]], "land": []},
	"house": {"name": "Большая лавка", "gives": "На витрине 16 мест вместо 8, стены из кирпича.", "at": Vector2i(8, 7), "lvl": 2, "coins": 250, "need": {"wood": 12, "brick": 12}, "mins": 4,
		"more": [["till", 12, 8], ["lamp", 15, 11], ["sign", 10, 13]], "land": []},
	"hall": {"name": "Торговый дом", "gives": "На витрине 30 мест, каменные стены, два сундука под краденое.", "at": Vector2i(6, 5), "lvl": 3, "coins": 600, "need": {"wood": 20, "brick": 20, "stone": 16, "iron": 3}, "mins": 8,
		"more": [["sign", 10, 13]], "land": ["1,2", "2,2", "3,2", "1,3", "3,3"]},
	"store": {"name": "Склад с погребом", "gives": "Два сундука спасут товар от разбоя, будка для пса и ход прямо в логово.", "at": Vector2i(20, 7), "coins": 120, "need": {"wood": 12, "stone": 6, "iron": 2}, "mins": 3,
		"more": [["kennel", 26, 11]], "land": ["3,3"]},
	"garden": {"name": "Огород", "gives": "Шесть грядок: морковь, лук, редька, дыни, арбузы и тыквы.", "at": Vector2i(0, 9), "coins": 60, "need": {"wood": 6, "clay": 6}, "mins": 2, "more": [], "land": ["1,3"]},
	"orchard": {"name": "Сад", "gives": "Земля под двадцать деревьев и три саженца в придачу: яблоня, урюк и черешня.", "at": Vector2i(-11, 12), "after": "garden", "coins": 80, "need": {"wood": 6, "clay": 4}, "mins": 2, "more": [], "land": ["0,3", "0,2", "1,3"]},
	"vines": {"name": "Виноградник", "gives": "Четыре лозы, каждая даёт две корзины винограда раз в три дня.", "at": Vector2i(-1, 1), "after": "garden", "coins": 90, "need": {"wood": 10}, "mins": 2, "more": [], "land": ["1,2", "1,3"]},
	"pond": {"name": "Хауз", "gives": "Пруд сам поит грядки и лозу вокруг, и пить из него можно.", "at": Vector2i(-1, 5), "after": "garden", "coins": 150, "need": {"stone": 14}, "mins": 3, "more": [], "land": ["1,2", "1,3"]},
	"field": {"name": "Поле пшеницы", "gives": "Пятнадцать клеток пшеницы: своя мука на лепёшки и самсу.", "at": Vector2i(20, 2), "after": "garden", "coins": 120, "need": {"wood": 8, "clay": 4}, "mins": 3, "more": [], "land": ["3,2", "3,3"]},
	"hands": {"name": "Дом работника", "gives": "Дехканин сам поливает, собирает урожай и сеет снова. 5 монет в день.", "at": Vector2i(30, 8), "after": "garden", "coins": 150, "need": {"wood": 10, "clay": 12}, "mins": 4, "more": [], "land": ["3,3", "4,3"]},
	"byre": {"name": "Хлев", "gives": "Загон на восемь голов: корова, козы, овцы и куры дают молоко, шерсть и яйца. Скотину продают на Базаре.", "at": Vector2i(28, 0), "after": "garden", "coins": 100, "need": {"wood": 14, "clay": 4}, "mins": 3, "more": [], "land": ["3,3", "4,3", "4,2"]},
}
const FARM := ["garden", "orchard", "byre", "vines", "pond", "field", "hands"]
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
const GROUND := 30                  # монет за кусок земли 10 на 8 клеток
const COST := {"wood": 4, "clay": 3, "brick": 5, "stone": 6, "iron": 18}      # почём материал берут строители: дороже, чем у Салима
const POOR := "Не хватает монет: беру и из сумки, и из твоего тайника."
const RISE := ["clay_wall", "wood_wall", "brick_wall", "stone_wall", "window", "door", "fence"]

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


static func rect(id: String) -> Rect2i:
	var k: Dictionary = B.KITS[id]
	return Rect2i(LIST[id]["at"], Vector2i(int(k["w"]), int(k["h"])))


# клетки готовой постройки: [вид, клетка]
static func cells(id: String) -> Array:
	var o: Vector2i = LIST[id]["at"]
	return B.kit_cells(id).map(func(q): return [q[0], o + Vector2i(q[1], q[2])]) + LIST[id]["more"].map(func(q): return [q[0], Vector2i(q[1], q[2])])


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
	lot["lvl"] = clampi(int(l.get("lvl", 0)), 0, 3)
	if not l.has("lvl") and [["10,9", "counter"], ["11,9", "counter"], ["13,9", "counter"], ["14,9", "counter"], ["12,11", "door"]].all(func(q): return lot["blocks"].get(q[0], ["", 0])[0] == q[1]):
		lot["lvl"] = 1      # куплено до строителя: стоит та самая готовая лавка
	lot["stall"] = int(lot["lvl"]) == 0 and l.get("stall", false) is bool and l.get("stall", false)
	lot["adds"] = []
	for id in (l["adds"] if l.get("adds") is Array else []):
		if LIST.has(String(id)) and not LIST[String(id)].has("lvl") and not String(id) in lot["adds"]:
			lot["adds"].append(String(id))
	lot["work"] = {}
	var w = l.get("work")
	if w is Dictionary and LIST.has(str(w.get("id", ""))) and not has(lot, str(w["id"])):
		var put := {}
		for r in LIST[str(w["id"])]["need"]:
			put[r] = clampi(int(w["put"].get(r, 0)) if w.get("put") is Dictionary else 0, 0, int(LIST[str(w["id"])]["need"][r]))
		lot["work"] = {"id": str(w["id"]), "put": put, "end": float(w.get("end", -1.0))}


# ---------- разговор со строителем ----------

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
		if farm.size() == 1 or not has(lot, "garden"):
			opts.append(_row(g, lot, farm[0]))
		elif not farm.is_empty():
			opts.append({"t": "Хозяйство: сад, хлев, лоза, хауз, поле" if farm.size() == 6 else "Хозяйство", "sub": "ещё %d" % farm.size(), "act": func(): return _farm(g, lot)})
		if opts.is_empty():
			line = "Всё, что я умею, на твоей земле уже стоит. Лучше в Самарканде не найдёшь."
	var hurt := broken(lot)
	if not hurt.is_empty():
		opts.append({"t": "Починить сломанное: %d" % hurt.size(), "sub": words(fix_price(lot)), "act": func(): return _fix(g, lot)})
	if g.net.there and not g.foreign:
		opts.append({"t": "Участок на двоих с другом: %s" % ("да" if Y(g).shared else "нет"), "act": func():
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
	return {"line": "Земля под хозяйство входит в цену. Что ставим?", "opts": opts}


# что это даёт и во что встанет: до денег
static func _about(g, lot: Dictionary, id: String, said := "") -> Dictionary:
	var ground := lacks(lot, id)
	if not ground.is_empty():
		return {"line": "%s\nТут чужая земля, кусков: %d. Сначала выкупи её, участок станет шире. Потом построим." % [LIST[id]["gives"], ground.size()], "opts": [
			{"t": "Открыть землю", "sub": "%d монет" % (ground.size() * GROUND), "act": func():
				if not buy_ground(g, lot, id):
					return POOR
				return _about(g, lot, id, "Земля твоя, межу передвинули.")},
			{"t": "Назад", "act": func(): return page(g, lot)}]}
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


# каких кусков земли не хватает под постройку
static func lacks(lot: Dictionary, id: String) -> Array:
	return LIST[id]["land"].filter(func(q): return not q in Land.parts(lot))


static func buy_ground(g, lot: Dictionary, id: String) -> bool:
	var more := lacks(lot, id)
	if more.is_empty() or not Y(g)._pay(g, more.size() * GROUND):
		return false
	for q in more:
		Land.buy(g, lot, q)
	return true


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
	Y(g).unload(g, false)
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
	var own := int(lot.get("lvl", 0)) == 0
	_ground(lot, id)
	var dog := int(lot["dog"])
	if LIST[id].has("lvl"):
		if not own:
			_clear(g, lot, FIRST if id in ["shop", "house"] else rect("house"), false)
		for k in lot["blocks"].keys().filter(func(q): return lot["blocks"][q][0] == "sign"):
			lot["blocks"].erase(k)
	_clear(g, lot, rect(id), true)
	for q in LIST[id]["more"]:
		_clear(g, lot, Rect2i(q[1], q[2], 1, 1), true)
	var o: Vector2i = LIST[id]["at"]
	for q in B.kit_floor(id):
		lot["floors"][Y(g).key(o + Vector2i(q[1], q[2]))] = q[0]
	for q in cells(id):
		if B.LIST[q[0]].get("one", false) and Y(g).has(lot, q[0]):
			continue
		lot["blocks"][Y(g).key(q[1])] = [q[0], int(B.LIST[q[0]]["hp"])]
	if dog > 0 and not Y(g).has(lot, "kennel"):
		lot["dog"] = 0
		g.pen.append({"kind": "dog", "owner": "", "hid": -1, "lv": dog, "own": true, "with": false})
	if LIST[id].has("lvl"):
		lot["lvl"] = int(LIST[id]["lvl"])
		lot["stall"] = false
	elif not id in lot["adds"]:
		lot["adds"].append(id)
		if id == "orchard" and not g.Orchard.gift:
			g.Orchard.gift = true
			for q in ["olma", "orik", "gilos"]:
				g.Orchard.add(q, "sap")
	lot["work"] = {}


# земля под постройку: достаётся вместе с ней, как только началась работа
static func _ground(lot: Dictionary, id: String) -> void:
	var parts: Array = Land.parts(lot).duplicate()
	for q in LIST[id]["land"]:
		if not q in parts:
			parts.append(q)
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
		g.Shop.Crew.point(g, e, "Строитель: улучшить участок", func(gm): open(gm, Y(gm).here(gm)))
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
	var at: Vector2 = Y(g).foot(g, Vector2i(r.get_center().x, r.end.y)) - Vector2(0, 40)
	if LIST[id].has("lvl"):
		var was: Rect2i = FIRST if id in ["shop", "house"] else rect("house")
		at = Y(g).foot(g, Vector2i(was.position.x, was.end.y)) + Vector2(12, -40)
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


# где идёт стройка: закладка новой постройки или леса по бокам лавки. Зовётся из yard.rebuild
static func site(g, lot: Dictionary) -> void:
	if work(lot).is_empty():
		return
	var id: String = lot["work"]["id"]
	var o: Vector2i = Y(g).org(g)
	var on := busy(lot)
	if LIST[id].has("lvl"):
		if not on:
			return
		var was: Rect2i = FIRST if id in ["shop", "house"] else rect("house")
		for x in [was.position.x - 1, was.end.x]:
			for y in range(was.position.y, was.end.y):
				_solid(g, lot, Vector2i(x, y), o, func(cv, p): _scaffold(g, cv, p["pos"], (y - was.position.y) % 2 == 0))
	elif on:
		var r := rect(id)
		var all := {}
		for q in cells(id):
			all[q[1]] = q[0]
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				var c := Vector2i(x, y)
				if x == r.position.x or x == r.end.x - 1 or y == r.position.y or y == r.end.y - 1:
					var what: String = all.get(c, "")
					_solid(g, lot, c, o, func(cv, p): _rising(g, cv, lot, p["pos"], what))
	if not on:
		return
	var heaps := _heaps(id)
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


static func _heaps(id: String) -> Array:
	if LIST[id].has("lvl"):
		return [Vector2i(17, 13), Vector2i(8, 13)]
	var r := rect(id)
	return [Vector2i(r.position.x - 1, r.end.y + 1), Vector2i(r.end.x, r.end.y + 1)]


static func _solid(g, lot: Dictionary, c: Vector2i, o: Vector2i, draw: Callable) -> void:
	if not Land.owns(lot, c) or lot["blocks"].has(Y(g).key(c)) or Y(g).gate(c):
		return
	g.lvl.astar.set_point_solid(o + c, true)
	g.props.append({"name": "block", "block": "", "id": "site", "pos": Y(g).foot(g, c) - Vector2(0, 2), "cols": [[Vector2(0, -20), 21.0]], "los": false, "kind": "deco", "taken": false, "t": 0.0, "label": "", "draw": draw})


static func done_part(g, lot: Dictionary) -> float:
	return clampf(1.0 - seconds(g, lot) / (mins(g, lot["work"]["id"]) * 60.0), 0.0, 1.0) if busy(lot) else 0.0


# ---------- вид ----------

# стена растёт снизу, у огорода и поля по краю колышки с верёвкой
static func _rising(g, c: CanvasItem, lot: Dictionary, at: Vector2, what: String) -> void:
	if not busy(lot):
		return
	at += Vector2(0, 2)
	if what in RISE and what != "fence":
		var u := done_part(g, lot)
		var t := B.tex("window" if what == "window" else ("door:open" if what == "door" else "face:" + what))
		var tall := maxf(0.16, u) * B.TALL
		c.draw_rect(Rect2(at + Vector2(-24, -48), Vector2(48, 48)), Color("7a5a3c"))
		if what == "door":
			return
		c.draw_texture_rect(B.tex("cap:" + (what if what != "window" else "clay_wall")), Rect2(at + Vector2(-24, -tall * B.K - 48.0), Vector2(48, 48)), false)
		c.draw_texture_rect_region(t, Rect2(at + Vector2(-24, -tall * B.K), Vector2(48, tall * B.K)), Rect2(0, t.get_height() * (1.0 - tall / B.TALL), t.get_width(), t.get_height() * tall / B.TALL))
		return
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
	Y(g).Market.draw_awning(g, c, lot)
	if not busy(lot):
		return
	Builders.draw(g, c)
	var id: String = lot["work"]["id"]
	var r: Rect2i = rect(id) if not LIST[id].has("lvl") else (FIRST if id in ["shop", "house"] else rect("house"))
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
				return "Стройка: всё собрал, отдай строителю на участке"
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
				out.append({"key": "lot:" + lot["id"], "cell": d["cell"], "name": "Твоя лавка", "what": "Стройка: ещё %s" % lasts(g, lot) if busy(lot) else ("Строитель ждёт материал" if not work(lot).is_empty() else "Участок и товар"), "at": d["at"]})
				break
	return out
