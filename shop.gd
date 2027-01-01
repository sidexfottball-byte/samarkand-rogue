extends RefCounted
# Лавка во дворе вора: товар с прилавков покупают прохожие. Торгует сам вор, пока он во дворе, или нанятый работник.
# Пока вора нет, продажи считаются по часам города, а он во дворе — покупатели приходят ногами.
# Слава от 0 до 100: честная цена и чистый товар поднимают, дорогая и краденое, которое узнали, роняют.
# Люди лавки — в crew.gd: продавец (здесь он «man»), сторож и зазывала.
# Продавец: дешёвый подворовывает, с поручителем почти нет. Пропажу видно в книге; после заката можно пройти за ним до тайника.
const FULL := 600            # столько вещей держит склад
const MONTH := 30            # столько дней работник отрабатывает кражу
const TS := 48.0
const Bosses := preload("res://bosses.gd")
const Pix := preload("res://pix.gd")
const Talk := preload("res://talk.gd")
const Fest := preload("res://fest.gd")
const Strangers := preload("res://strangers.gd")
const Places := preload("res://places.gd")
const Crew := preload("res://crew.gd")
const Guests := preload("res://guests.gd")
const Wares := preload("res://wares.gd")
const Karvon := preload("res://karvon.gd")
const Gilam := preload("res://gilam.gd")
const Mozaika := preload("res://mozaika.gd")
const DULL := 0.07                  # на столько падает спрос за каждую проданную вещь
const MISS := 0.12                  # на столько за день по ней соскучатся
const WISH := [0.55, 1.2]           # ниже и выше спрос не ходит
# людно ли тут и что за публика
const FLOW := {"bazaar": 1.6, "registan": 1.5, "rich": 1.1, "bibi": 1.2, "caravan": 1.2, "mahalla": 1.0, "home": 1.0, "shahizinda": 1.0, "gur": 0.9, "craft": 0.9, "observatory": 0.8, "koksaray": 0.8, "village": 0.6, "slums": 0.7, "oldgrave": 0.5}
const PURSE := {"rich": 1.2, "registan": 1.12, "bazaar": 1.05, "village": 0.9, "slums": 0.85, "oldgrave": 0.9}
const GAP := 62.0                   # секунд города между покупателями в обычном месте
const RATES := [["дёшево", 0.8, 1.0, 0.8], ["честно", 1.0, 0.85, 0.4], ["дорого", 1.4, 0.5, -0.8]]      # слово, цена, как охотно берут, слава за продажу
const HOT := 3                      # столько дней краденое могут узнать
const KNOWN := 0.05
const TAX_EVERY := 4
const TAX := 0.12
const SAFE := 8                     # столько вещей прячет один сундук
const OUTLAW := 850.0               # после этого часа ночью приходят гости
const LAST := 70.0                  # столько громят, пока хозяин бежит домой
const CRIMES := {"bandits": "разбойники", "guards": "стража", "calf": "телёнок дэва"}
const MEN := [["Зокир", "citizen"], ["Анвар", "citizen2"], ["Бобур", "saqqo"], ["Карима", "citizen_w"], ["Насиба", "trader_w"], ["Эркин", "smith"], ["Шавкат", "merchant"], ["Мухаббат", "trader_w"]]
const LORDS := ["Бек Фарход", "Ходжа Насир", "Меняла Абдулла-бай", "Мударрис Икром", "Вдова Зебо-бегим"]

static var walkers: Array = []      # покупатели во дворе
static var jailed := false          # хозяин в зиндане: работник смелеет
static var next_t := 0.0
static var live_raid := {}          # разбой на глазах: {kind, foes, t}
static var sneak = null             # работник, что крадётся к тайнику


static func fresh() -> Dictionary:
	return {"goods": [], "show": {}, "till": 0, "paid": 0, "rate": 1, "rep": 40.0, "t": -1.0, "man": {}, "crew": {}, "book": [], "sold": 0, "earned": 0, "due": 0, "tax_day": 0, "order": {}, "raid": {}, "demand": {}, "wary": 0, "best": 0, "week": 0, "nights": 0}


static func restore(d) -> Dictionary:
	var s := fresh()
	if d is Dictionary:
		for k in s:
			if d.has(k) and typeof(d[k]) in [typeof(s[k]), TYPE_FLOAT, TYPE_INT]:
				s[k] = d[k]
		for k in ["till", "paid", "rate", "sold", "earned", "due", "tax_day", "wary", "best", "week", "nights"]:
			s[k] = int(s[k])
		s["rate"] = clampi(s["rate"], 0, 2)
		s["rep"] = clampf(s["rep"], 0.0, 100.0)
		s["due_from"] = maxi(0, int(d.get("due_from", 0))) if d.get("due_from", 0) is float or d.get("due_from", 0) is int else 0
		s["last_week"] = int(d.get("last_week", 0)) if d.get("last_week", 0) is float or d.get("last_week", 0) is int else 0
		s["called"] = -1
		s["begged"] = int(d.get("begged", -1)) if d.get("begged", -1) is float or d.get("begged", -1) is int else -1      # скидку просят раз в день, и загрузка её не возвращает
		s["goods"] = _goods(s["goods"])
		var show_ := {}
		for k in s["show"]:
			if _wares().has(str(s["show"][k])) and not str(s["show"][k]) in show_.values() and show_.size() < 99:
				show_[str(k).left(16)] = str(s["show"][k])
		s["show"] = show_
		s["man"] = _hand(s["man"])
		s["crew"] = Crew.clean(s["crew"])
		var all: Dictionary = _wares()
		var o: Dictionary = s["order"]
		if not all.has(str(o.get("id", ""))) or not o.has_all(["who", "pay", "till"]):
			s["order"] = {}
		if not CRIMES.has(str(s["raid"].get("kind", ""))) or not s["raid"].has("until"):
			s["raid"] = {}
		for id in s["demand"].keys():
			if not all.has(str(id)) or not (s["demand"][id] is float or s["demand"][id] is int):
				s["demand"].erase(id)
			else:
				s["demand"][id] = clampf(float(s["demand"][id]), WISH[0], WISH[1])
		s["book"] = s["book"].filter(func(b): return b is Array and b.size() == 2 and b[1] is String).slice(-9)
	return s


# что из товара бывает на свете: сохранение и письма друга проверяются по списку игры
static func _wares() -> Dictionary:
	return load("res://game.gd").GOODS


static func _goods(list) -> Array:
	var all: Dictionary = _wares()
	var out := []
	for x in (list if list is Array else []):
		if x is Dictionary and all.has(str(x.get("id", ""))) and out.size() < FULL:
			var y := {"id": String(x["id"]), "day": int(x.get("day", 0)), "hot": bool(x.get("hot", false))}
			if int(x.get("cost", 0)) > 0:
				y["cost"] = mini(int(x["cost"]), 99999)      # цена, что поставил сам
			if (x.get("n") is float or x.get("n") is int) and int(x["n"]) > 1:
				y["n"] = clampi(int(x["n"]), 1, Wares.PACK)
			if x.get("life") is float:
				y["life"] = clampf(x["life"], 0.0, 1.0)
			if x.get("w") is Dictionary:
				y["w"] = {"dur": clampi(int(x["w"].get("dur", 1)), 0, 9999), "max": clampi(int(x["w"].get("max", 1)), 1, 9999), "src": str(x["w"].get("src", ""))}
			if load("res://game.gd").KITS.has(str(x.get("kit", ""))):
				y["kit"] = str(x["kit"])      # своё оружие вора (peddle.gd)
			out.append(y)
	return out


static func _hand(m: Dictionary) -> Dictionary:
	if not m.has_all(["nm", "style", "wage", "sly"]) or not MEN.any(func(q): return q[1] == str(m["style"])):
		return {}
	var out := {"nm": String(str(m["nm"])).left(20), "style": String(m["style"]), "wage": clampi(int(m["wage"]), 1, 99), "sly": clampf(float(m["sly"]), 0.0, 9.0), "bond": bool(m.get("bond", false)), "took": int(m.get("took", 0)), "walk": int(m.get("walk", -1))}
	out["lv"] = clampi(int(m.get("lv", 0 if out["wage"] <= 8 else (1 if out["wage"] <= 16 else 2))), 0, 2)
	var st = m.get("stash", {})
	if st is Dictionary:
		out["stash"] = {"goods": _goods(st.get("goods", [])), "coins": maxi(0, int(st.get("coins", 0)))}
	for k in ["proof", "forgiven"]:
		if m.has(k):
			out[k] = true
	if m.has("half"):
		out["half"] = int(m["half"])
	return out


static func now(g) -> float:
	return g.day_n * g.CYCLE + g.clock


static func place_says(cell: String) -> String:
	var f: float = FLOW.get(cell, 1.0)
	return "Народу тут много, место дорогое." if f >= 1.2 else ("Покупателей хватает." if f >= 0.9 else "Народу мало, зато дёшево и тихо.")


# ---------- витрина ----------

# Место на витрине держит один вид товара, зато всё, что его есть: 64 дерева лежат на одном прилавке.
# shop["show"]: место -> вид товара. Остальное в запасе лавки (те же goods) и покупателям не видно.
static func places(lot: Dictionary) -> Array:
	var out := []
	for k in lot["blocks"]:
		if int(lot["blocks"][k][1]) > 0:
			for i in int(g_yard().B.LIST[lot["blocks"][k][0]].get("slots", 0)):
				out.append("%s#%d" % [k, i])
	return out


static func slots(lot: Dictionary) -> int:
	return places(lot).size()


# что лежит на месте; "" — свободно (или этот товар кончился)
static func on(lot: Dictionary, slot: String) -> String:
	var id := String(lot["shop"]["show"].get(slot, ""))
	return id if id != "" and lot["shop"]["goods"].any(func(x): return x["id"] == id) else ""


static func show(lot: Dictionary, slot: String, id: String) -> void:
	var all: Dictionary = lot["shop"]["show"]
	for k in all.keys():
		if all[k] == id:
			all.erase(k)      # один товар на двух прилавках не лежит
	all[slot] = id
	even(lot, id)


static func hide(lot: Dictionary, slot: String) -> void:
	lot["shop"]["show"].erase(slot)


# первое свободное место или ""
static func vacant(lot: Dictionary) -> String:
	for k in places(lot):
		if on(lot, k) == "":
			return k
	return ""


static func slot_of(lot: Dictionary, id: String) -> String:
	for k in places(lot):
		if lot["shop"]["show"].get(k, "") == id:
			return k
	return ""


# какие товары сейчас видят покупатели
static func kinds(lot: Dictionary) -> Array:
	return places(lot).map(func(k): return on(lot, k)).filter(func(id): return id != "")


# все вещи, что лежат на виду
static func shown(lot: Dictionary) -> Array:
	var ids := kinds(lot)
	return lot["shop"]["goods"].filter(func(x): return x["id"] in ids)


static func total(lot: Dictionary, id: String) -> int:
	var n := 0
	for x in lot["shop"]["goods"]:
		if x["id"] == id:
			n += Wares.count(x)
	return n


static func first(lot: Dictionary, id: String) -> Dictionary:
	for x in lot["shop"]["goods"]:
		if x["id"] == id:
			return x
	return {}


# разложить запас по свободным местам: что дороже, то вперёд. Вернёт, сколько мест заняли
static func fill(lot: Dictionary) -> int:
	var worth := {}
	var seen := kinds(lot)
	for x in lot["shop"]["goods"]:
		if not x["id"] in seen:
			worth[x["id"]] = float(worth.get(x["id"], 0.0)) + float(_wares()[x["id"]]["price"]) * Wares.count(x)
	var ids: Array = worth.keys()
	ids.sort_custom(func(a, b): return worth[a] > worth[b])
	var n := 0
	for k in places(lot):
		if ids.is_empty():
			break
		if on(lot, k) == "":
			show(lot, k, ids.pop_front())
			n += 1
	return n


# мебель переставили или лавка выросла: товар с пропавших мест переходит на свободные
static func settle(lot: Dictionary) -> void:
	var was: Dictionary = lot["shop"]["show"]
	var all := places(lot)
	var lost := []
	for k in was.keys():
		if not k in all:
			lost.append(was[k])
			was.erase(k)
	for id in lost:
		if vacant(lot) != "" and not first(lot, id).is_empty():
			show(lot, vacant(lot), id)
	if kinds(lot).is_empty() and lot["lvl"] == 0:
		fill(lot)      # лоток только поставили: самое дорогое сразу на прилавок


# вещь в запас лавки. Такая уже лежит на виду — ляжет к ней и по той же цене
static func add(lot: Dictionary, x: Dictionary, front := false) -> void:
	var goods: Array = lot["shop"]["goods"]
	if int(x.get("cost", 0)) <= 0:
		x.erase("cost")
		var same := first(lot, x["id"])
		if int(same.get("cost", 0)) > 0:
			x["cost"] = maxi(1, roundi(float(same["cost"]) * Wares.count(x) / Wares.count(same)))
	if front:
		goods.push_front(x)
	else:
		goods.append(x)


# одна цена на весь товар; неполная пачка дешевле. 0 — вернуть обычную
static func reprice(lot: Dictionary, id: String, cost: int) -> void:
	var unit := Wares.count(first(lot, id))
	for x in lot["shop"]["goods"]:
		if x["id"] == id:
			if cost <= 0:
				x.erase("cost")
			else:
				x["cost"] = maxi(1, roundi(float(cost) * Wares.count(x) / unit))


static func even(lot: Dictionary, id: String) -> void:
	reprice(lot, id, int(first(lot, id).get("cost", 0)))


static func g_yard():
	return load("res://yard.gd")


# 0 — нет прилавка, 1 — есть, но на нём пусто, 2 — есть чем торговать
static func stage(lot: Dictionary) -> int:
	if lot.is_empty() or slots(lot) == 0:
		return 0
	return 1 if kinds(lot).is_empty() else 2


# лавка, куда уходит добыча: первая, где есть прилавок
static func any(g) -> Dictionary:
	for l in g_yard().own(g):
		if stage(l) > 0:
			return l
	return {}


# сам поставил цену — она и есть; нет — идёт по обычаю лавки
static func price(g, lot: Dictionary, good: Dictionary) -> int:
	return int(good["cost"]) if int(good.get("cost", 0)) > 0 else usual(g, lot, good)


# как охотно берут: 1 — с руками оторвут. За свою цену решает, во сколько раз она выше честной
static func want(g, lot: Dictionary, good: Dictionary, rich := 1.0) -> float:
	if int(good.get("cost", 0)) <= 0 and rich == 1.0:
		return RATES[lot["shop"]["rate"]][2]
	return _keen(float(price(g, lot, good)) / maxf(1.0, _fair(g, lot, good) * rich))


# спрос: одно и то же подряд надоедает и дешевеет, а по чему соскучились, то дороже
static func demand(lot: Dictionary, id: String) -> float:
	return float(lot["shop"]["demand"].get(id, 1.0))


static func _keen(k: float) -> float:
	var row := [[0.8, 1.0], [1.0, 0.85], [1.4, 0.5], [2.0, 0.16], [3.0, 0.03], [5.0, 0.0]]
	for i in range(1, row.size()):
		if k < row[i][0]:
			return clampf(remap(k, row[i - 1][0], row[i][0], row[i - 1][1], row[i][1]), 0.0, 1.0)
	return 0.0


static func _fair(g, lot: Dictionary, good: Dictionary) -> float:
	return Wares.base(g, good) * float(PURSE.get(lot["cell"], 1.0)) * Fest.rich(g) * demand(lot, good["id"])


static func usual(g, lot: Dictionary, good: Dictionary) -> int:
	var k: float = float(RATES[lot["shop"]["rate"]][1]) * float(PURSE.get(lot["cell"], 1.0)) * Fest.rich(g) * demand(lot, good["id"])
	return maxi(1, int(round(Wares.base(g, good) * k)))


static func ware(g, id: String, stolen := true) -> Dictionary:
	return {"id": id, "day": g.day_n, "hot": stolen}


static func is_hot(g, good: Dictionary) -> bool:
	return bool(good.get("hot", false)) and g.day_n - int(good.get("day", 0)) < HOT


# добыча с дела уходит в лавку, а не за бесценок на базар. Вернёт, сколько вещей
static func take_bag(g) -> int:
	var lot := any(g)
	if lot.is_empty():
		return 0
	var free := maxi(0, FULL - lot["shop"]["goods"].size())
	var n: int = mini(g.hero.bag.size(), free)
	for it in g.hero.bag.slice(0, n):
		add(lot, from_bag(g, it))
	g.hero.bag = g.hero.bag.slice(n)
	if not g.hero.bag.is_empty():
		g._say("Склад полон: больше %d вещей не влезет. Остальное осталось в сумке." % FULL, 4.0)
	if n > 0:
		g.scribe_news = (g.scribe_news + " " if g.scribe_news != "" else "") + "Вещей ушло в запас лавки: %d." % n
	return n


# вещь из сумки на склад. Своя, вернувшаяся из чужих рук, помнит, когда была украдена
static func from_bag(g, it: Dictionary) -> Dictionary:
	return it["ware"].duplicate() if it.get("ware") is Dictionary else ware(g, it["id"])


static func stow(g, lot: Dictionary) -> void:
	var n: int = mini(g.hero.bag.size(), maxi(0, FULL - lot["shop"]["goods"].size()))
	for it in g.hero.bag.slice(0, n):
		add(lot, from_bag(g, it))
	g.hero.bag = g.hero.bag.slice(n)
	g._sfx("chest", null, -4.0)
	if g.hero.bag.is_empty():
		g._say("В запас лавки: %d. На прилавок клади у самого прилавка." % n, 4.0)
	g._save()


static func draw_goods(g, c: CanvasItem, lot: Dictionary, k: String, at: Vector2, id: String) -> void:
	if id == "counter" and Mozaika.done(g):
		Mozaika.frieze(c, at)
	for i in int(g_yard().B.LIST[id]["slots"]):
		var what := on(lot, "%s#%d" % [k, i])
		if what == "":
			continue
		var x := first(lot, what)
		var n := total(lot, what)
		var spot := at + (Vector2(0, -36) if id == "counter" else Vector2(0, -14 - i * 22))
		if n > Wares.count(x) or not x.has("held"):      # последнюю покупатель взял в руки
			if g.GOODS[what]["kind"] == "stuff":
				Wares.draw(g, c, what, spot - Vector2(0, 14), 0.62)
			else:
				Pix.spr(c, g.GOODS[what]["spr"], spot, 2)
		if n > 1:
			var f := ThemeDB.fallback_font
			var to := spot + (Vector2(9, -14) if id == "counter" else Vector2(-27, 6))
			c.draw_string_outline(f, to, "×%d" % n, HORIZONTAL_ALIGNMENT_LEFT, -1, 14 if id == "counter" else 12, 5, Color("241410"))
			c.draw_string(f, to, "×%d" % n, HORIZONTAL_ALIGNMENT_LEFT, -1, 14 if id == "counter" else 12, Color("ffe9b0"))
		if lot["id"] != "lair":
			tag(c, at + (Vector2(0, -9) if id == "counter" else Vector2(27, -10 - i * 22)), price(g, lot, x))


# ценник у товара: светлая бирка с монеткой, видно и хозяину, и покупателю
static func tag(c: CanvasItem, at: Vector2, cost: int) -> void:
	var f := ThemeDB.fallback_font
	var t := str(cost)
	var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 7.0
	var r := Rect2((at + Vector2(-w * 0.5, -7)).round(), Vector2(roundf(w), 14))
	c.draw_rect(r.grow(1.5), Color("3a2418"))
	c.draw_rect(r, Color("f6e6bc"))
	c.draw_rect(Rect2(r.position, Vector2(r.size.x, 2)), Color("e6b422"))
	c.draw_string(f, r.position + Vector2(0, 12), t, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 12, Color("5a2414"))


# ---------- торговля по часам ----------

static func gap(g, lot: Dictionary) -> float:
	var s: Dictionary = lot["shop"]
	var k: float = float(FLOW.get(lot["cell"], 1.0)) * (0.55 + 0.9 * maxf(0.0, float(s["rep"]) - float(s.get("gift", 0.0))) / 100.0)
	k *= 1.2      # вывеска у ворот есть у каждой лавки (31.12: табличку из комнаты убрали, доход тот же)
	if g_yard().has(lot, "bench"):
		k *= 1.1
	if Fest.today(g) != "":
		k *= 1.3
	k *= lerpf(0.45, 1.0, clampf((kinds(lot).size() - 1) / 7.0, 0.0, 1.0))      # к одному прилавку заходят реже: на одном товаре не разбогатеть
	k *= Crew.flow(lot) * g.net.yard.share(g, lot)
	return GAP / maxf(0.1, k)


static func sunny(g, t: float) -> bool:
	var c := fposmod(t, g.CYCLE)
	return c > g.DAWN_END and c < g.DAY_END


static func note(g, lot: Dictionary, words: String) -> void:
	var b: Array = lot["shop"]["book"]
	b.append([g.day_n, words])
	while b.size() > 9:
		b.pop_front()


# прошло время: пересчитать всё, что случилось без вора. Зовётся каждый кадр и дёшева, если прошёл миг
static func tick(g) -> void:
	if g.lvl == null or g.lvl.key == "school":
		return
	jailed = g.jail != null or jailed and g.mode != "play"
	for lot in g_yard().lots:
		if g.net.yard.boss(g, lot):
			_tick(g, lot)
			g_yard().Estate.tick(g, lot)
		else:
			lot["shop"]["t"] = now(g)


static func _tick(g, lot: Dictionary) -> void:
	var s: Dictionary = lot["shop"]
	var t := now(g)
	if float(s["t"]) < 0.0 or float(s["t"]) > t:
		s["t"] = t
		s["tax_day"] = g.day_n
		return
	var home: bool = g_yard().here(g) == lot
	var was: float = s["t"]
	if t - was < 1.0 and int(was / g.CYCLE) == int(t / g.CYCLE):
		return
	# по суткам: прошёл день — платёж, кража, записи; прошёл час разбоя — гости
	while was < t:
		var day_end: float = (floorf(was / g.CYCLE) + 1.0) * g.CYCLE
		var till := minf(t, day_end)
		_trade(g, lot, was, till, home)
		var dark: float = floorf(was / g.CYCLE) * g.CYCLE + OUTLAW
		if was < dark and till >= dark:
			_night(g, lot, home, t - dark < 5.0)
		if till >= day_end:
			_day(g, lot, int(day_end / g.CYCLE))
		was = till
	s["t"] = t
	if not s["raid"].is_empty() and live_raid.is_empty() and t > float(s["raid"]["until"]):
		_loss(g, lot, s["raid"]["kind"], 1.0)
		s["raid"] = {}


static func served(lot: Dictionary) -> bool:
	return not lot["shop"]["man"].is_empty() and int(lot["shop"]["due"]) <= 400


static func _trade(g, lot: Dictionary, a: float, b: float, home: bool) -> void:
	var s: Dictionary = lot["shop"]
	if stage(lot) < 2 or home or not served(lot):
		return
	var step := gap(g, lot)
	var t := a + fmod(step - fmod(a, step), step)
	var n := 0
	while t < b and n < 60 and stage(lot) == 2:
		if sunny(g, t):
			n += 1
			var i: int = s["goods"].find(first(lot, kinds(lot).pick_random()))
			if randf() < want(g, lot, s["goods"][i]) * Crew.eager(lot):
				sell(g, lot, i)
		t += step


# продать вещь. Вернёт, сколько выручили; −1 — вещь узнали
static func sell(g, lot: Dictionary, i: int) -> int:
	var s: Dictionary = lot["shop"]
	var good: Dictionary = s["goods"][i]
	s["goods"].remove_at(i)
	if is_hot(g, good) and randf() < KNOWN:
		s["rep"] = maxf(0.0, float(s["rep"]) - 9.0)
		s["wary"] = int(s["wary"]) + 1
		note(g, lot, "узнали краденое: %s. Обещали стражу." % String(g.GOODS[good["id"]]["name"]).to_lower())
		return -1
	g.Peddle.sold(g, good)
	var sum := price(g, lot, good)
	s["till"] = int(s["till"]) + sum
	s["sold"] = int(s["sold"]) + 1
	if lot in g_yard().own(g):
		g.Goals.Kin.count(g, "sold")
		if g.Supply.basket(good["id"]):
			g.Supply.did["sell"] = true
	s["earned"] = int(s["earned"]) + sum
	s["week"] = int(s["week"]) + sum
	s["due_from"] = int(s.get("due_from", 0)) + sum
	var fame := float(RATES[s["rate"]][3])
	if int(good.get("cost", 0)) > 0:
		var k := float(sum) / maxf(1.0, _fair(g, lot, good))
		fame = 0.8 if k < 0.9 else (0.4 if k < 1.15 else -0.8)
	s["rep"] = clampf(float(s["rep"]) + fame, 0.0, 100.0)
	s["demand"][good["id"]] = maxf(WISH[0], demand(lot, good["id"]) - DULL)
	# честная лавка нравится соседям: они и от стражи прикроют
	if int(s["rate"]) < 2 and int(s["sold"]) % 8 == 0:
		g.houses.trust[lot["cell"]] = clampi(int(g.houses.trust.get(lot["cell"], 0)) + 1, -5, 3)
	return sum


# ---------- новый день ----------

static func _day(g, lot: Dictionary, day: int) -> void:
	for id in lot["shop"]["demand"]:
		lot["shop"]["demand"][id] = minf(WISH[1], demand(lot, id) + MISS)
	var s: Dictionary = lot["shop"]
	if int(s["sold"]) > 0:
		note(g, lot, "продано %d на %d, в кассе %d" % [s["sold"], s["earned"], s["till"]])
	s["sold"] = 0
	s["earned"] = 0
	if day % 7 == 0:
		s["best"] = maxi(int(s["best"]), int(s["week"]))
		if int(s["week"]) > rivals(day / 7 - 1).map(func(q): return q[1]).max():
			s["rep"] = minf(100.0, float(s["rep"]) + 8.0)
			note(g, lot, "первая лавка недели: на доске купцов твоё имя")
		s["last_week"] = int(s["week"])
		s["week"] = 0
	var came: String = Karvon.bring(g, lot, day)
	if came != "":
		note(g, lot, came)
	Mozaika.fame(g)
	came = Gilam.bring(g, lot)
	if came != "":
		note(g, lot, came)
	_wage(g, lot)
	Crew.wages(g, lot)
	# налог: эмир берёт с выручки; без Зулмат-бека трон пуст и брать некому
	if day - int(s["tax_day"]) >= TAX_EVERY and String(g.story.get("ending", "")) == "" and not g._story_seen("end_throne") and not g._story_seen("end_road"):
		s["tax_day"] = day
		if stage(lot) > 0:
			s["due"] = int(s["due"] * 1.3) + maxi(10, int(float(s.get("due_from", 0)) * TAX))
			s["due_from"] = 0
			if served(lot) and int(s["till"]) >= int(s["due"]):
				s["till"] = int(s["till"]) - int(s["due"])
				note(g, lot, "сборщик податей взял %d" % s["due"])
				s["due"] = 0
			else:
				note(g, lot, "сборщик податей ждёт %d" % s["due"])
	if not s["order"].is_empty() and day > int(s["order"]["till"]):
		note(g, lot, "%s не дождался заказа" % s["order"]["who"])
		s["order"] = {}
	if day % 3 == 1 and stage(lot) > 0 and s["order"].is_empty():      # прежний заказ ждёт до своего дня
		_order(g, lot, day)


static func _order(g, lot: Dictionary, day: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash("%s %d" % [lot["id"], day])
	var ids: Array = g.GOODS.keys().filter(func(x): return g.GOODS[x]["kind"] == "valuable" and not x in ["chertej", "hot_brick"] and not x.begins_with("cl_"))
	var id: String = ids[r.randi() % ids.size()]
	lot["shop"]["order"] = {"id": id, "who": LORDS[r.randi() % LORDS.size()], "pay": int(float(g.GOODS[id]["price"]) * 2.4), "till": day + 4}


static func _wage(g, lot: Dictionary) -> void:
	var s: Dictionary = lot["shop"]
	var m: Dictionary = s["man"]
	if m.is_empty():
		return
	if m.has("half") and g.day_n >= int(m["half"]):      # отработал месяц за полцены
		m.erase("half")
		m["wage"] = [6, 12, 22][clampi(int(m.get("lv", 1)), 0, 2)]
		note(g, lot, "%s отработал долг, снова %d в день" % [m["nm"], m["wage"]])
	if int(s["till"]) >= int(m["wage"]):
		s["till"] = int(s["till"]) - int(m["wage"])
	elif g.bank >= int(m["wage"]):
		g.bank -= int(m["wage"])
	else:
		note(g, lot, "%s ушёл: платить нечем" % m["nm"])
		s["man"] = {}
		return
	# рука тянется к кассе: чаще, когда хозяин в зиндане; пёс и сторож отучают
	var sly: float = float(m["sly"]) * (1.7 if jailed else 1.0) * (0.5 if int(lot["dog"]) > 0 else 1.0) * (0.7 if Crew.lv(lot, "guard") >= 0 else 1.0)
	if randf() < sly:
		steal(g, lot)


static func steal(_g, lot: Dictionary) -> void:
	var s: Dictionary = lot["shop"]
	var m: Dictionary = s["man"]
	var stash: Dictionary = m.get("stash", {"goods": [], "coins": 0})
	if int(s["till"]) >= 12 and (s["goods"].is_empty() or randf() < 0.5):
		var n := int(float(s["till"]) * randf_range(0.2, 0.4))
		s["till"] = int(s["till"]) - n
		stash["coins"] = int(stash["coins"]) + n
	elif not s["goods"].is_empty():
		stash["goods"].append(s["goods"].pop_at(randi() % s["goods"].size()))
	else:
		return
	m["stash"] = stash
	m["took"] = int(m.get("took", 0)) + 1


# ---------- гости ночью ----------

static func rich(lot: Dictionary) -> int:
	return int(lot["shop"]["till"]) + lot["shop"]["goods"].size() * 30


static func _night(g, lot: Dictionary, home: bool, fresh_now: bool) -> void:
	var s: Dictionary = lot["shop"]
	s["nights"] = int(s["nights"]) + 1
	if lot["blocks"].is_empty() or not s["raid"].is_empty():
		return
	var kind := ""
	var dog: float = 0.35 if int(lot["dog"]) > 0 else 1.0
	if int(s["wary"]) > 0 and randf() < 0.6:
		kind = "guards"
		s["wary"] = 0
	elif rich(lot) > 220 and randf() < 0.3 * dog and not Bosses.beaten.has("slums"):
		kind = "bandits"
	elif int(s["nights"]) > 5 and randf() < 0.06:
		kind = "calf"
	if kind == "" or Crew.holds(g, lot, kind):
		return
	raid(g, lot, kind, home, fresh_now and not g.net.den.on(g))


static func raid(g, lot: Dictionary, kind: String, home: bool, fresh_now := true) -> void:
	var s: Dictionary = lot["shop"]
	if kind == "bandits" and g_yard().Burrow.Gears.Chores.scare(g, lot):
		return
	if home:
		_storm(g, lot, kind)
		return
	if fresh_now and g.mode == "play" and g.town != null:
		s["raid"] = {"kind": kind, "until": now(g) + LAST}
		g._say("Твой двор громят: %s! Место «%s», беги!" % [CRIMES[kind], g.DTEXT[lot["cell"]]["name"]], 7.0)
		g._sfx("bell", null, -8.0)
		return
	_loss(g, lot, kind, 1.0)


static func raided(_g, lot: Dictionary) -> bool:
	return not lot["shop"]["raid"].is_empty() or not live_raid.is_empty()


# хозяина не было: что унесли и сломали
static func _loss(g, lot: Dictionary, kind: String, k: float) -> void:
	var s: Dictionary = lot["shop"]
	var keys: Array = lot["blocks"].keys().filter(func(q): return g_yard().whole(lot, q) and g_yard().B.LIST[lot["blocks"][q][0]].get("hp", 1) < 9)
	keys.shuffle()
	var broke := 0
	for q in keys.slice(0, int(({"bandits": 3, "guards": 3, "calf": 7}[kind]) * k + 0.5)):
		if int(lot["blocks"][q][1]) <= 3 or randf() < 0.4:
			lot["blocks"][q][1] = 0
			broke += 1
		else:
			lot["blocks"][q][1] = int(lot["blocks"][q][1]) - 2
	var gone := 0
	var hid: int = g_yard().count(lot, "chest") * SAFE
	if kind == "guards":
		for i in range(s["goods"].size() - 1, hid - 1, -1):
			if is_hot(g, s["goods"][i]):
				s["goods"].remove_at(i)
				gone += 1
	elif kind == "bandits":
		for q in lot.get("boxes", {}):      # сундук со своими ячейками цел, пока его не разбили
			if not g_yard().whole(lot, q):
				gone += load("res://coffer.gd").looted(lot, q)
		for n in int(maxi(0, s["goods"].size() - hid) * 0.5 * k + 0.5):
			s["goods"].pop_back()
			gone += 1
		var coins := int(float(s["till"]) * 0.5 * k)
		s["till"] = int(s["till"]) - coins
	note(g, lot, "ночью были %s: сломано %d, пропало вещей %d" % [CRIMES[kind] if kind != "guards" else "стражники", broke, gone])
	g.scribe_news = (g.scribe_news + " " if g.scribe_news != "" else "") + "Двор разгромили (%s): сломано %d, пропало вещей %d." % [CRIMES[kind], broke, gone]


# вор дома: гости входят в ворота
static func _storm(g, lot: Dictionary, kind: String) -> void:
	if not live_raid.is_empty():
		return
	lot["shop"]["raid"] = {}
	for e in walkers:
		e.gone = true
	walkers = []
	var foes := []
	var Foes = load("res://deep_foes.gd")
	var door: Vector2 = g_yard().foot(g, g_yard().GATE) + Vector2(24, -30)
	var n: int = {"bandits": 3, "guards": 2, "calf": 1}[kind]
	for k in n:
		var at := door + Vector2((k - 1) * 40, -8.0 * k)
		var e
		if kind == "bandits":
			e = Places.gang(g, at.x / TS, at.y / TS, [])
			if e == null:
				e = g.enemies[-1]
		elif kind == "guards":
			e = g._enemy("guard", at.x / TS, at.y / TS, [])
		else:
			e = Foes.make(g, "calf", at, 1)
			e.job["mercy"] = g.difficulty != "shadow"
		e.state = "patrol"
		e.alert = 0.0
		e.job["wreck"] = {"t": 0.0, "goal": "", "was": e.job.get("brain")}
		e.job["brain"] = wreck
		foes.append(e)
	live_raid = {"kind": kind, "foes": foes, "t": 0.0, "lot": lot, "broke": 0}
	g._sfx("shout" if kind != "calf" else "roar", null, 0.0)
	g._say({"bandits": "Разбойники ломятся во двор! Прогони их.", "guards": "Обыск! Ищут краденое.", "calf": "Телёнок дэва крушит двор!"}[kind], 5.0)


# громит: идёт к ближайшей детали и бьёт. Вор рядом — берётся за вора
static func wreck(g, e, dt: float) -> void:
	var j: Dictionary = e.job
	var w: Dictionary = j["wreck"]
	var lot: Dictionary = live_raid.get("lot", {})
	w["t"] += dt
	var h = g.hero
	if lot.is_empty() or e.hp <= 0:
		return
	var near: float = e.pos.distance_to(h.pos)
	if not h.dead and near < 150.0 and not g._hero_hidden() and g._los(e.pos, h.pos) or e.stun > 0.0 or w.has("mad"):
		w["mad"] = true
		if w["was"] != null:
			w["was"].call(g, e, dt)       # телёнок дерётся по-своему
		else:
			j.erase("brain")
			g._set_chase(e)
		return
	if w["goal"] == "" or not g_yard().whole(lot, w["goal"]):
		var best := 1e9
		w["goal"] = ""
		for k in lot["blocks"]:
			if not g_yard().whole(lot, k) or lot["blocks"][k][0] == "cellar":
				continue
			var d: float = g_yard().foot(g, g_yard().cell(k)).distance_to(e.pos)
			if g_yard().B.LIST[lot["blocks"][k][0]].has("slots"):
				d *= 0.6
			if d < best:
				best = d
				w["goal"] = k
		if w["goal"] == "":
			return
	var at: Vector2 = g_yard().foot(g, g_yard().cell(w["goal"])) - Vector2(0, 20)
	if e.pos.distance_to(at) > 58.0:
		var was: Vector2 = e.pos
		g._follow(e, at, 110.0, dt)
		if e.pos.distance_to(was) < 0.2:
			w["stuck"] = float(w.get("stuck", 0.0)) + dt
			if w["stuck"] > 0.8:
				# прямой дороги нет: бьёт то, что мешает
				w["stuck"] = 0.0
				var next := _wall_near(g, lot, e.pos)
				if next != "":
					w["goal"] = next
					w["force"] = true
		if not w.get("force", false):
			return
	e.face = (at - e.pos).angle()
	e.moving = false
	if w["t"] > (1.0 if live_raid["kind"] != "calf" else 0.7):
		w["t"] = 0.0
		w["force"] = false
		e.swing = 0.3
		if g_yard().hit(g, lot, w["goal"]):
			live_raid["broke"] += 1


static func _wall_near(g, lot: Dictionary, p: Vector2) -> String:
	var best := 130.0
	var out := ""
	for k in lot["blocks"]:
		if g_yard().whole(lot, k):
			var d: float = (g_yard().foot(g, g_yard().cell(k)) - Vector2(0, 20)).distance_to(p)
			if d < best:
				best = d
				out = k
	return out


static func _raid_step(g, lot: Dictionary, dt: float) -> void:
	live_raid["t"] += dt
	var alive: Array = live_raid["foes"].filter(func(e): return not e.dead and not e.gone)
	# пёс хватает того, кто ближе к будке
	if int(lot["dog"]) > 0 and fmod(live_raid["t"], 2.6) < dt and not alive.is_empty():
		var e = alive[randi() % alive.size()]
		if not e.job.get("big", false):
			e.stun = maxf(e.stun, 1.2)
			g._sfx("bark", e.pos, 0.0)
			g._float("Гав!", e.pos + Vector2(-20, -90), Color("ffe08a"))
	if alive.is_empty():
		var kind: String = live_raid["kind"]
		live_raid = {}
		lot["shop"]["rep"] = minf(100.0, float(lot["shop"]["rep"]) + 4.0)
		g._say("Отбил двор! Соседи рассказывают об этом всем.", 5.0)
		note(g, lot, "хозяин отбил двор: %s" % CRIMES[kind])
		g.houses.trust[lot["cell"]] = clampi(int(g.houses.trust.get(lot["cell"], 0)) + 1, -5, 5)
	elif live_raid["t"] > 45.0 and not alive.any(func(e): return e.state == "chase"):
		var kind: String = live_raid["kind"]
		for e in alive:
			e.gone = true
		live_raid = {}
		_loss(g, lot, kind, 0.4)
		g_yard().rebuild(g)
		g._say("Ушли с добычей. Книга лавки помнит, что пропало.", 5.0)


# ---------- вор во дворе ----------

static func arrive(g, lot: Dictionary) -> void:
	walkers = []
	Guests.reset()
	live_raid = {}
	next_t = 4.0
	var s: Dictionary = lot["shop"]
	Crew.arrive(g, lot)
	if not s["raid"].is_empty():
		var kind: String = s["raid"]["kind"]
		_storm(g, lot, kind)
		return
	if not s["man"].is_empty() and g._is_day():
		_clerk(g, lot)
	if lot["blocks"].is_empty():
		g._say("Участок пустой. Строитель у ворот поставит лавку.", 5.0)
	elif stage(lot) == 1:
		g._say("Прилавки пустые: подойди к прилавку, E, и выбери товар.", 4.0)
	elif int(s["due"]) > 0:
		g._say("Сборщик податей ждёт %d. Заплатить можно у прилавка." % s["due"], 4.0)


# место перед прилавком, куда встанет человек
static func _front(g, lot: Dictionary, sides := [Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP]) -> Vector2:
	var list: Array = lot["blocks"].keys().filter(func(k): return g_yard().whole(lot, k) and lot["blocks"][k][0] in ["counter", "shelf"])
	list.shuffle()
	for k in list:
		for d: Vector2i in sides:
			var c: Vector2i = g_yard().cell(k) + d
			var t: Vector2i = g_yard().org(g) + c
			if g_yard().inside(lot, c) and g.lvl.is_floor(t.x, t.y) and not g.lvl.astar.is_point_solid(t):
				var at: Vector2 = g_yard().foot(g, c) - Vector2(0, 20)
				if g.lvl.path(g_yard().foot(g, g_yard().GATE) - Vector2(-24, 24), at).size() > 0:
					return at
	return Vector2.INF


static func _clerk(g, lot: Dictionary) -> void:
	var m: Dictionary = lot["shop"]["man"]
	var at := _front(g, lot, [Vector2i.UP])      # за прилавком
	if at == Vector2.INF:
		at = _front(g, lot)
	if at == Vector2.INF:
		at = g_yard().foot(g, g_yard().GATE) + Vector2(60, -60)
	var e = Strangers._man(g, m["style"], at.x / TS, at.y / TS, func(_g, _e, _dt): pass, {"clerk": true})
	e.nm = m["nm"]
	Crew.point(g, e, "Продавец %s" % m["nm"], func(gm): Crew.menu(gm, gm.Yard.here(gm), "man"))


static func clerk(g):
	for e in g.enemies:
		if e.job.has("clerk") and not e.dead:
			return e
	return null


static func update(g, dt: float) -> void:
	var lot: Dictionary = g_yard().here(g)
	if lot.is_empty() or not g.net.yard.boss(g, lot):
		return
	walkers = walkers.filter(func(e): return not e.gone and not e.dead)
	Guests.tidy(g, lot, dt)
	if not live_raid.is_empty():
		_raid_step(g, lot, dt)
		return
	var s: Dictionary = lot["shop"]
	if g._is_day() and stage(lot) == 2 and int(s["due"]) <= 400 and not g_yard().building:
		next_t -= dt
		if next_t <= 0.0 and walkers.size() < 6:
			next_t = clampf(gap(g, lot) * 0.16, 3.5, 16.0) * randf_range(0.7, 1.3)
			_guest(g, lot)
	walkers = walkers.filter(func(e): return not e.gone and not e.dead)
	_collector(g, lot)


static func _guest(g, lot: Dictionary, kind := "") -> void:
	var e = Guests.enter(g, lot, kind)
	if e != null:
		walkers.append(e)


static func _shopper(g, e, dt: float) -> void:
	Guests.step(g, e, dt)


# сборщик податей приходит сам, если должен платить, а вор дома
static func _collector(g, lot: Dictionary) -> void:
	var s: Dictionary = lot["shop"]
	if int(s["due"]) <= 0 or not g._is_day() or int(s.get("called", -1)) == g.day_n:
		return
	s["called"] = g.day_n
	var door: Vector2 = g_yard().foot(g, g_yard().GATE) + Vector2(24, -30)
	var e = Strangers._man(g, "changer", door.x / TS, door.y / TS, func(gm, m, d): _tax_walk(gm, m, d), {"door": door})
	e.nm = "Сборщик податей"
	e.job["step"] = "in"
	walkers.append(e)


static func _tax_walk(g, e, dt: float) -> void:
	var j: Dictionary = e.job
	j["t"] += dt
	if j["step"] == "in":
		if e.pos.distance_to(g.hero.pos) > 74.0 and j["t"] < 30.0:
			g._follow(e, g.hero.pos, 88.0, dt)
		elif Talk.on == null and not g_yard().building:
			j["step"] = "talk"
			_ask_tax(g, e)
	elif Talk.on == null or Talk.on["e"] != e:
		g._follow(e, j["door"], 96.0, dt)
		if e.pos.distance_to(j["door"]) < 22.0 or j["t"] > 60.0:
			e.gone = true


static func _ask_tax(g, e) -> void:
	var lot: Dictionary = g_yard().here(g)
	var s: Dictionary = lot["shop"]
	Talk.open(g, e, "Сборщик податей", "changer", "Именем эмира! С твоей лавки причитается %d." % s["due"], [
		{"t": "Заплатить", "sub": "%d" % s["due"], "act": func(): return pay_tax(g, lot)},
		{"t": "Торговля плохая, скинь", "act": func():
			if s.get("begged", -1) == g.day_n:
				return "Второй раз не проси."
			s["begged"] = g.day_n
			if randf() < 0.5 + 0.004 * float(s["rep"]):
				s["due"] = int(int(s["due"]) * 0.6)
				return "Ладно, вижу. Давай %d, и я тебя не видел." % s["due"]
			s["due"] = int(int(s["due"]) * 1.25)
			return "Прибедняешься? Теперь %d." % s["due"]},
		{"t": "Приходи завтра", "act": func(): return ""}])


static func pay_tax(g, lot: Dictionary) -> String:
	var s: Dictionary = lot["shop"]
	var from: int = mini(int(s["till"]), int(s["due"]))
	var rest: int = int(s["due"]) - from
	if g_yard().have(g, "coins") < rest:
		return "Тут не хватает. Долг растёт на треть, помни."
	s["till"] = int(s["till"]) - from
	if rest > 0:
		g_yard()._pay(g, rest)
	s["due"] = 0
	g._sfx("coins", null, 0.0)
	note(g, lot, "подать заплачена")
	return ""


# ---------- разговор у прилавка ----------

# с большой лавки все прилавки и шкафы видны в одном окне, до неё к каждому подходят сами
static func all_at_once(lot: Dictionary) -> bool:
	return int(lot.get("lvl", 1)) >= 2


# E у прилавка или шкафа k
static func counter(g, lot: Dictionary, k: String) -> void:
	if not lot in g_yard().own(g):
		menu(g, lot)
		return
	g.pause.Coffer.open(g, lot, "", k)


static func menu(g, lot: Dictionary) -> void:
	var m := _main(g, lot)
	Talk.open(g, clerk(g), "Лавка" if lot["shop"]["man"].is_empty() else String(lot["shop"]["man"]["nm"]), "merchant" if lot["shop"]["man"].is_empty() else lot["shop"]["man"]["style"], m["line"], m["opts"])


# забрать выручку: у прилавка или прямо из кассы
static func cash(g, lot: Dictionary) -> int:
	if g.net.den.on(g) and g.net.guest():      # касса лежит у хозяина города: он и отсчитает
		var ask := int(lot["shop"]["till"])
		if ask > 0:
			g.net.yard.op({"op": "cash", "id": lot["id"]})
		return ask
	var n := empty_till(lot)
	pour(g, n)
	if n > 0:
		g.Guides.did(g, "till")
		g.Chapter2.took(g, n)
	return n


static func empty_till(lot: Dictionary) -> int:
	var n := int(lot["shop"]["till"])
	lot["shop"]["till"] = 0
	lot["shop"]["paid"] = int(lot["shop"].get("paid", 0)) + n
	return n


static func pour(g, n: int) -> void:
	if n > 0:
		g.hero.coins += n
		g._sfx("coins", null, 0.0)
		g._fx_coins(g.hero.pos)
		g._float("+%d" % n, g.hero.pos + Vector2(-12, -100), Color("f4d03f"))


static func _main(g, lot: Dictionary) -> Dictionary:
	var s: Dictionary = lot["shop"]
	var n: int = g.hero.bag.size()
	var opts := []
	if lot in g_yard().own(g) and all_at_once(lot):
		opts.append({"t": "Разложить товар и цены", "act": func():
			g.pause.Coffer.open(g, lot, "")
			return ""})
	if n > 0:
		opts.append({"t": "Сложить добычу в запас", "sub": "%d шт." % n, "act": func():
			stow(g, lot)
			return _main(g, lot)})
	if lot in g_yard().own(g) and not g.Peddle.list(g).is_empty():
		opts.append({"t": "Продать своё оружие", "sub": "%d" % g.Peddle.list(g).size(), "act": func(): return g.Peddle.page(g, lot, func(): return _main(g, lot))})
	var crop: int = g.Supply.crates(g) if lot in g_yard().own(g) else 0
	if crop > 0:
		opts.append({"t": "Сложить урожай в запас", "sub": "%d" % crop, "act": func():
			var put: int = g.Supply.sell(g, lot)
			var back := _main(g, lot)
			back["line"] = "Корзин в запас лавки: %d." % put if put > 0 else "Склад полон."
			return back})
	opts.append({"t": "Забрать выручку", "sub": "%d" % int(s["till"]), "act": func():
		cash(g, lot)
		return _main(g, lot)})
	opts.append({"t": "Цены: %s" % RATES[s["rate"]][0], "sub": "нажми, чтобы сменить", "act": func():
		s["rate"] = (int(s["rate"]) + 1) % 3
		return _main(g, lot)})
	opts.append({"t": "Книга лавки", "act": func(): return _book(g, lot)})
	opts.append({"t": "Работники", "sub": "%d из 3" % (s["crew"].size() + (0 if s["man"].is_empty() else 1)), "act": func(): return Crew.staff(g, lot)})
	if int(s["due"]) > 0:
		opts.append({"t": "Заплатить подать", "sub": "%d" % int(s["due"]), "act": func():
			var no := pay_tax(g, lot)
			var back := _main(g, lot)
			if no != "":
				back["line"] = no
			return back})
	elif not s["order"].is_empty():
		opts.append({"t": "Заказ: %s" % String(g.GOODS[s["order"]["id"]]["name"]).to_lower(), "sub": "%d" % int(s["order"]["pay"]), "act": func(): return _deliver(g, lot)})
	opts.append({"t": "Уйти", "act": func(): return ""})
	var hot: int = s["goods"].filter(func(x): return is_hot(g, x)).size()
	var line := "Вещей в лавке %d, занято мест %d из %d. Слава %d из 100." % [s["goods"].size(), kinds(lot).size(), slots(lot), int(s["rep"])]
	if hot > 0:
		line += " Свежего краденого %d: его могут узнать ещё %s." % [hot, g._days(HOT)]
	if s["man"].is_empty():
		line += " Без продавца торговля идёт, только пока ты здесь."
	return {"line": line, "opts": opts}


static func _back(g, lot: Dictionary) -> Dictionary:
	return {"t": "Назад", "act": func(): return _main(g, lot)}


static func _book(g, lot: Dictionary) -> Dictionary:
	var words := []
	for b in lot["shop"]["book"].slice(-5):
		words.append("День %d: %s." % [int(b[0]), b[1]])
	var s: Dictionary = lot["shop"]
	if not s["order"].is_empty():
		words.append("%s ищет: %s, даёт %d до дня %d." % [s["order"]["who"], String(g.GOODS[s["order"]["id"]]["name"]).to_lower(), int(s["order"]["pay"]), int(s["order"]["till"])])
	return {"line": "\n".join(words) if not words.is_empty() else "Книга пустая: пока ничего не продано.", "opts": [_back(g, lot)]}


static func _deliver(g, lot: Dictionary) -> Dictionary:
	var s: Dictionary = lot["shop"]
	var o: Dictionary = s["order"]
	for i in s["goods"].size():
		if s["goods"][i]["id"] == o["id"]:
			if g.Supply.basket(o["id"]) and lot in g_yard().own(g):
				g.Supply.did["sell"] = true
			s["goods"].remove_at(i)
			s["till"] = int(s["till"]) + int(o["pay"])
			s["earned"] = int(s["earned"]) + int(o["pay"])
			s["sold"] = int(s["sold"]) + 1
			if lot in g_yard().own(g):
				g.Goals.Kin.count(g, "sold")
			s["week"] = int(s["week"]) + int(o["pay"])
			s["rep"] = minf(100.0, float(s["rep"]) + 7.0)
			note(g, lot, "%s забрал заказ за %d" % [o["who"], int(o["pay"])])
			s["order"] = {}
			g._sfx("good", null, 0.0)
			var back := _main(g, lot)
			back["line"] = "%s доволен. %d уже в кассе." % [o["who"], int(o["pay"])]
			return back
	return {"line": "%s ищет вещь: %s. Даёт %d, ждёт до дня %d. Откуда она возьмётся, он не спросит." % [o["who"], String(g.GOODS[o["id"]]["name"]).to_lower(), int(o["pay"]), int(o["till"])], "opts": [_back(g, lot)]}


# ---------- работник ----------

static func hands(g, lot: Dictionary) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = hash("%s %d hands" % [lot["id"], g.day_n])
	var out := []
	var from := r.randi() % MEN.size()
	for k in 3:
		var who: Array = MEN[(from + k * 3) % MEN.size()]
		out.append({"nm": who[0], "style": who[1], "wage": [6, 12, 22][k], "sly": [0.42, 0.18, 0.03][k], "bond": k == 2, "lv": k})
	return out


static func _staff(g, lot: Dictionary) -> Dictionary:
	var s: Dictionary = lot["shop"]
	var m: Dictionary = s["man"]
	if m.is_empty():
		var opts := []
		for w in hands(g, lot):
			opts.append({"face": [w["nm"], w["style"]], "t": "%s%s" % [w["nm"], ", с поручителем" if w["bond"] else ""], "sub": "%d в день" % w["wage"], "act": func():
				s["man"] = w
				if g._is_day() and clerk(g) == null:
					_clerk(g, lot)
				note(g, lot, "нанят продавец: %s" % w["nm"])
				g._save()
				var back := _main(g, lot)
				back["line"] = "%s: «Не подведу, хозяин.»" % w["nm"]
				return back})
		opts.append(_back(g, lot))
		return {"line": "Дешёвый бывает нечист на руку и продаёт хуже. За дорогого ручается мулла квартала, и товар у него уходит быстрее.", "opts": opts}
	var opts := []
	if m.has("proof"):
		opts.append({"t": "Верни всё и убирайся", "act": func(): return _judge(g, lot, "out")})
		opts.append({"t": "Прощаю. Но в последний раз", "act": func(): return _judge(g, lot, "mercy")})
		opts.append({"t": "Отработаешь: месяц за полцены", "act": func(): return _judge(g, lot, "debt")})
	else:
		opts.append({"t": "Ты у меня не воруешь?", "act": func(): return "Обижаешь, хозяин! Всё в книге." if int(m.get("took", 0)) == 0 or randf() < 0.75 else "Я?.. Нет! С чего ты взял? (Отводит глаза.)"})
		opts.append({"t": "Рассчитать", "act": func(): return _judge(g, lot, "out")})
	opts.append(_back(g, lot))
	var line := "%s, %d в день." % [m["nm"], int(m["wage"])]
	if m.has("proof"):
		line = "Ты нашёл его тайник. %s бледнеет и молчит." % m["nm"]
	elif int(m.get("took", 0)) > 0:
		line += " В книге одно, в сундуке другое. После заката проследи, куда он ходит: крыши рядом."
	return {"line": line, "opts": opts}


static func _judge(g, lot: Dictionary, how: String) -> Dictionary:
	var s: Dictionary = lot["shop"]
	var m: Dictionary = s["man"]
	var words := ""
	match how:
		"out":
			_return(lot)
			words = "%s ушёл." % m["nm"]
			s["man"] = {}
			var e = clerk(g)
			if e != null:
				e.gone = true
		"mercy":
			_return(lot)
			m["sly"] = float(m["sly"]) * (0.25 if not m.has("forgiven") else 1.4)
			m["forgiven"] = true
			words = "«Век не забуду, хозяин»."
			s["rep"] = minf(100.0, float(s["rep"]) + 2.0)
		"debt":
			_return(lot)
			if not m.has("half"):
				m["wage"] = maxi(3, int(m["wage"]) / 2)
			m["half"] = g.day_n + MONTH
			m["sly"] = float(m["sly"]) * 0.7
			words = "«Отработаю». Теперь %d в день." % m["wage"]
	m.erase("proof")
	m["took"] = 0
	g._save()
	var back := _main(g, lot)
	back["line"] = words
	return back


static func _return(lot: Dictionary) -> void:
	var m: Dictionary = lot["shop"]["man"]
	var st: Dictionary = m.get("stash", {})
	for x in st.get("goods", []):
		lot["shop"]["goods"].append(x)
	lot["shop"]["till"] = int(lot["shop"]["till"]) + int(st.get("coins", 0))
	m["stash"] = {"goods": [], "coins": 0}


# ---------- слежка: после заката он идёт к тайнику ----------

static func street(g, _dt: float) -> void:
	if g.net.there:
		return
	if sneak != null and (sneak.gone or sneak.dead):
		sneak = null
	if sneak != null or g.clock < g.DAY_END + 6.0 or g.clock > g.DUSK_END + 90.0:
		return
	for lot in g_yard().own(g):
		var m: Dictionary = lot["shop"]["man"]
		if m.is_empty() or int(m.get("walk", -1)) == g.day_n or m.has("proof"):
			continue
		var st: Dictionary = m.get("stash", {})
		if st.is_empty() or st["goods"].is_empty() and int(st["coins"]) == 0:
			continue
		var door := _door(g, lot)
		if door == Vector2.INF or door.distance_to(g.hero.pos) > 760.0:
			continue
		m["walk"] = g.day_n
		var goal := stash_at(g, lot, door)
		if goal == Vector2.INF:
			continue
		var was: Vector2 = g.build_off
		g.build_off = Vector2.ZERO
		sneak = Strangers._man(g, m["style"], door.x / TS, door.y / TS + 0.5, _sneak, {"goal": goal, "door": door, "lot": lot["id"], "look": 0.0})
		sneak.job.erase("day")
		sneak.job["step"] = "go"
		g.build_off = was
		g._float("%s уходит с узлом" % m["nm"], door + Vector2(-70, -80), Color("ffd08a"))


static func _door(g, lot: Dictionary) -> Vector2:
	for d in g.houses.doors:
		if d["id"] == lot["id"]:
			return d["at"]
	return Vector2.INF


# тайник всегда на одном месте: ровный пол того же квартала, не близко
static func stash_at(g, lot: Dictionary, door: Vector2) -> Vector2:
	var r := RandomNumberGenerator.new()
	r.seed = hash(lot["id"] + String(lot["shop"]["man"].get("nm", "")))
	for k in 300:
		var at := door + Vector2.from_angle(r.randf() * TAU) * r.randf_range(480.0, 1000.0)
		var t: Vector2i = g.town.tile_of(at)
		if not g.town.is_floor(t.x, t.y) or g.town.astar.is_point_solid(t) or g.town.closed.has(g.town.room_name_at(t.x, t.y)) or not g.air.outside(g, at):
			continue
		var way: Array = g.town.path(door + Vector2(0, 30), at)
		if way.size() > 6 and way.size() < 60:
			return g.town.center_of(t)
	return Vector2.INF


static func _sneak(g, e, dt: float) -> void:
	var j: Dictionary = e.job
	var h = g.hero
	j["t"] += dt
	j["look"] = float(j["look"]) - dt
	if j["step"] == "back":
		g._follow(e, j["door"], 110.0, dt)
		if e.pos.distance_to(j["door"]) < 40.0 or j["t"] > 40.0:
			e.gone = true
		return
	if j["step"] == "dig":
		e.moving = false
		if j["t"] > 2.4:
			_leave_stash(g, j)
			j["step"] = "back"
			j["t"] = 0.0
		return
	# оглядывается: каждые три секунды замирает и смотрит назад
	if j["look"] < 0.0 and j["look"] > -0.8:
		e.moving = false
		e.face += dt * 6.0
		var d: float = e.pos.distance_to(h.pos)
		var seen: bool = d < 260.0 and not g._hero_hidden() and h.ride == null and not (h.sneaking and d > 130.0) and g._los(e.pos, h.pos)
		if seen:
			g._float("Кто тут?.. Домой, домой.", e.pos + Vector2(-70, -110), Color("ffb0a0"))
			g._say("Заметил тебя и повернул. Завтра попробуй тише, крадучись или по крышам.", 5.0)
			j["step"] = "back"
			j["t"] = 0.0
		return
	if j["look"] <= -0.8:
		j["look"] = 3.0
	g._follow(e, j["goal"], 86.0, dt)
	if e.pos.distance_to(j["goal"]) < 26.0:
		j["step"] = "dig"
		j["t"] = 0.0
	elif j["t"] > 60.0:
		e.gone = true


static func _leave_stash(g, j: Dictionary) -> void:
	if g.props.any(func(p): return p.has("thief_stash") and not p.get("gone", false)):
		return
	var was: Vector2 = g.build_off
	g.build_off = Vector2.ZERO
	var at: Vector2 = j["goal"] / TS
	var p := Places._use(g, "sack", at.x, at.y, [], "Тайник работника: забрать своё", func(gm, q): _find(gm, q, j["lot"]))
	p["thief_stash"] = true
	g.build_off = was
	g._sfx("thud", j["goal"], -6.0)


static func _find(g, p: Dictionary, id: String) -> void:
	p["gone"] = true
	p["kind"] = "deco"
	p["taken"] = true
	var lot: Dictionary = g_yard().lot_of(id)
	if lot.is_empty() or lot["shop"]["man"].is_empty():
		return
	var m: Dictionary = lot["shop"]["man"]
	var st: Dictionary = m.get("stash", {"goods": [], "coins": 0})
	for x in st["goods"]:
		g.hero.bag.append({"id": x["id"], "from": "", "ware": x})
	g.hero.coins += int(st["coins"])
	g._fx_coins(p["pos"])
	g._sfx("coins", null, 0.0)
	g._say("Нашёл тайник: вещей %d, монет %d. Теперь поговори с ним в лавке." % [st["goods"].size(), int(st["coins"])], 6.0)
	m["stash"] = {"goods": [], "coins": 0}
	m["proof"] = true


# ---------- доска купцов на базаре ----------

# с кем соперничает лавка: два старых купца, выручка за неделю у каждого своя
static func rivals(week: int) -> Array:
	var out := []
	for k in 2:
		out.append([["Лавка Абдуллы", "Караван-лавка Шавката"][k], [150, 240][k] + posmod(hash("%d %d" % [week, k]), 160)])
	return out


static func board(g, _p = null) -> void:
	var rows := []
	var part: float = (posmod(g.day_n, 7) + g.clock / g.CYCLE) / 7.0
	for q in rivals(g.day_n / 7):
		rows.append([q[0], int(q[1] * part)])
	for l in g_yard().lots:
		if stage(l) > 0:
			var me: bool = l["own"] == g.net.yard.me()
			rows.append([("Твоя лавка" if me else "Лавка: %s" % (l["own"] if l["own"] != "" else g.net.friend_name)), int(l["shop"]["week"])])
	rows.sort_custom(func(a, b): return a[1] > b[1])
	var words := []
	for i in rows.size():
		words.append("%d. %s: %d" % [i + 1, rows[i][0], rows[i][1]])
	Talk.open(g, null, "Доска купцов", "elder", "Выручка за неделю:\n" + "\n".join(words), [{"t": "Понятно", "act": func(): return ""}])


# ---------- рисование ----------

static func draw_marks(g, c: CanvasItem, lot: Dictionary) -> void:
	Guests.draw(g, c)
	var e = clerk(g)
	if e != null and lot["shop"]["man"].has("proof"):
		c.draw_string(ThemeDB.fallback_font, e.pos + Vector2(-4, -112), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color("ffd76a"))
