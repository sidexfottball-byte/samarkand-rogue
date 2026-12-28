extends RefCounted
# Покупатели, богачи, воры, спрос и продажа всего подряд: --scn --district=city --only=guests_test
const City := preload("res://tools/city_test.gd")
static var g
static var lot := {}


static func _ok(n: String, yes: bool, more = "") -> void:
	City._say(n, yes, str(more))


static func run(game) -> String:
	g = game
	City.g = g
	City.bad = []
	var was: Array = [g.save_path, g.hero.pos]
	g.save_path = "user://guests_test.json"
	_all()
	g.Shop.walkers = []
	g.Shop.Guests.last = {}
	g.pause.Coffer.lot = {}
	g.pause.open = ""
	g.Yard.restore(null)
	g.save_path = was[0]
	return "guests ok=%s bad=%s" % [City.bad.is_empty(), " | ".join(City.bad)]


# пустить одного и гонять, пока не кончит дело
static func _visit(kind: String, each := Callable(), top := 1500) -> Array:
	var S = g.Shop
	S.walkers = []
	S.Guests.calm = 0.0
	S.fill(lot)
	S._guest(g, lot, kind)
	var seen := []
	if S.walkers.is_empty():
		return seen
	var e = S.walkers[0]
	for i in top:
		if not seen.has(e.job["step"]):
			seen.append(e.job["step"])
		if each.is_valid():
			each.call(e)
		S.Guests.tidy(g, lot, 0.03)
		e.stun = maxf(0.0, e.stun - 0.03)
		if e.stun <= 0.0:
			S._shopper(g, e, 0.03)
		if e.gone:
			return seen
	seen.append("завис")
	return seen


static func _all() -> void:
	var S = g.Shop
	var W = g.Wares
	City._fresh("home")
	var h = g.hero
	g.day_n = 5
	g.daytime = true
	g.clock = 300.0
	h.pets = []
	g.enemies = []
	g.Yard.restore(null)
	var d: Dictionary = g.houses.doors.filter(func(q): return q["kind"] == "mine" and q["cell"] == "bazaar")[0]
	h.pos = d["at"]
	lot = g.Yard.ready(g.Yard.make(d["id"], d["cell"], g.net.yard.me()))
	g.Yard.lots.append(lot)
	g.houses.enter(g, d)
	_ok("вошёл на участок", g.Yard.here(g) == lot)
	var s: Dictionary = lot["shop"]
	h.pos = g.Yard.foot(g, Vector2i(3, 4))
	h.roll_t = 0.0
	h.kick_t = 0.0
	# ---- честная цена: берёт, несёт к кассе, платит
	s["goods"] = [S.ware(g, "kumgan", false)]
	s["goods"][0]["cost"] = maxi(1, int(S.usual(g, lot, s["goods"][0]) * 0.6))
	var cost: int = s["goods"][0]["cost"]
	s["till"] = 0
	var seen := _visit("plain")
	_ok("покупатель берёт и платит в кассу", s["goods"].is_empty() and int(s["till"]) == cost and seen == ["in", "look", "hold", "queue", "pay", "out"], [seen, s["till"], cost])
	_ok("лицо осталось на ценнике", S.Guests.last.get("kumgan", 0.0) >= 0.9, S.Guests.last)
	# ---- втридорога: посмотрел и ушёл
	s["demand"] = {}
	s["goods"] = [S.ware(g, "kumgan", false)]
	S.fill(lot)
	s["goods"][0]["cost"] = S.usual(g, lot, s["goods"][0]) * 6
	seen = _visit("plain")
	_ok("дорого: не берёт", s["goods"].size() == 1 and seen == ["in", "look", "out"] and int(s["till"]) == cost, seen)
	_ok("ценник помнит злое лицо", S.Guests.last["kumgan"] < 0.1, S.Guests.last)
	# ---- богач берёт то, от чего обычный морщится
	var x: Dictionary = s["goods"][0]
	x["cost"] = int(S._fair(g, lot, x) * 1.9)
	_ok("богачу цена по карману", S.want(g, lot, x, S.Guests.RICH) > 0.7 and S.want(g, lot, x) < 0.25, [S.want(g, lot, x, S.Guests.RICH), S.want(g, lot, x)])
	# ---- подняли цену, пока нёс
	x["cost"] = 1
	seen = _visit("plain", func(e): if e.job["step"] == "queue": x["cost"] = 500)
	_ok("обман с ценой не проходит", s["goods"].size() == 1 and not x.has("held") and not "завис" in seen, [seen, x])
	# ---- хозяин забрал вещь
	x["cost"] = 1
	seen = _visit("plain", func(e): if e.job["step"] == "queue": s["goods"].clear())
	_ok("вещь забрали: ушёл без неё", int(s["till"]) == cost and not "завис" in seen, seen)
	# ---- вор ушёл
	s["goods"] = [S.ware(g, "atlas", false), S.ware(g, "non", false)]
	seen = _visit("thief")
	_ok("вор унёс вещь", s["goods"].size() == 1 and seen == ["in", "eye", "stuff", "run"], [seen, s["goods"]])
	_ok("кража в книге", "вор унёс" in String(s["book"][-1][1]), s["book"][-1])
	# ---- подошёл, пока озирается: струсил
	s["goods"] = [S.ware(g, "atlas", false)]
	var was_at: Vector2 = h.pos
	seen = _visit("thief", func(e): if e.job["step"] == "eye": h.pos = e.pos + Vector2(30, 0))
	h.pos = was_at
	_ok("подошёл: вор струсил", s["goods"].size() == 1 and not "stuff" in seen and not "завис" in seen, seen)
	# ---- просто добежал: мало, хватают кнопкой
	seen = _visit("thief", func(e): if e.job["step"] == "run": h.pos = e.pos + Vector2(30, 0))
	h.pos = was_at
	_ok("без кнопки вор ушёл", s["goods"].is_empty() and not "down" in seen, seen)
	s["goods"] = [S.ware(g, "atlas", false)]
	var label := [""]
	seen = _visit("thief", func(e):
		if e.job["step"] == "run":
			h.pos = e.pos + Vector2(70, 0)
			var hand: Dictionary = g._interact_target()
			label[0] = hand.get("label", "")
			hand["obj"]["use"].call(g, null))
	h.pos = was_at
	_ok("E схватил вора", s["goods"].size() == 1 and "down" in seen and label[0] == "Схватить вора", [seen, label])
	seen = _visit("thief", func(e):
		if e.job["step"] == "eye":
			h.pos = e.pos + Vector2(80, 0)
			g._interact_target()["obj"]["use"].call(g, null))
	h.pos = was_at
	_ok("E прогнал воришку до кражи", s["goods"].size() == 1 and not "stuff" in seen, seen)
	# ---- вора сбили кувырком
	s["goods"] = [S.ware(g, "atlas", false)]
	seen = _visit("thief", func(e):
		h.roll_t = 0.0
		if e.job["step"] == "run" and e.job["t"] > 0.4:
			h.pos = e.pos + Vector2(20, 0)
			h.roll_t = 0.3)
	h.roll_t = 0.0
	h.pos = was_at      # иначе следующий воришка пугается стоящего рядом
	_ok("поймал: вещь вернулась", s["goods"].size() == 1 and s["goods"][0]["id"] == "atlas" and "down" in seen and not "завис" in seen, [seen, s["goods"]])
	# ---- сигналка заперла дверь: дёргает засов и сдаётся сам
	seen = _visit("thief", func(e): if e.job["step"] == "run": e.job["locked"] = true)
	_ok("за запертой дверью вор сдался", s["goods"].size() == 1 and "down" in seen and not "завис" in seen, [seen, s["goods"]])
	# ---- ударом тоже, и на розыск это не влияет
	seen = _visit("thief", func(e): if e.job["step"] == "run" and e.stun <= 0.0: g._hurt_enemy(e, 1, Vector2.RIGHT, 1.0))
	_ok("удар возвращает вещь", s["goods"].size() == 1 and "down" in seen, seen)
	# ---- сторож ловит сам
	s["crew"] = {"guard": {"nm": "Довуд", "style": "citizen2", "lv": 2, "wage": 9}}
	h.pos = g.Yard.foot(g, Vector2i(3, 4))
	S.Crew._stand(g, lot, "guard")
	var man = S.Crew.body(g, "guard")
	seen = _visit("thief", func(_e): S.Crew._watch(g, man, 0.03))
	_ok("сторож поймал вора", s["goods"].size() == 1 and "down" in seen, seen)
	s["crew"] = {}
	# ---- спрос
	s["demand"] = {}
	s["goods"] = []
	for i in 5:
		s["goods"].append(S.ware(g, "kumgan", false))
	var first: int = S.usual(g, lot, s["goods"][0])
	for i in 4:
		S.sell(g, lot, 0)
	var low: int = S.usual(g, lot, s["goods"][0])
	_ok("одно и то же дешевеет", low < first, [first, low])
	for i in 8:
		S._day(g, lot, 6 + i)
	_ok("соскучились: дороже", S.demand(lot, "kumgan") > 1.1 and S.demand(lot, "atlas") == 1.0, s["demand"])
	# ---- всё на прилавок
	var B = g.pause.Coffer
	s["goods"] = []
	h.bag = []
	h.inv = []
	g.Yard.bag = {"wood": 12}
	g.smithy.bag = 3
	g.Orchard.st["sap"]["olma"] = 1
	h.food_loot = ["gosht"]
	g.pantry = [{"id": "sabzi", "day": 5}]
	g.clothes_own = ["chapan"]
	g.worn = {"head": "", "body": ""}
	g.pause.Carry.packed = ["chapan"]
	var C = B.Counter
	lot["lvl"] = 3
	for i in 6:
		lot["blocks"]["2%d,3" % i] = ["shelf", 3]      # мест хватит всем
	B.open(g, lot, "")
	for want in ["mat:wood", "mat:iron", "sap:olma", "raw:gosht", "herb:sabzi", "cloth:chapan"]:
		_ok("на прилавок: " + want, C.put(B, g, want) and want in S.kinds(lot), [B.note, s["goods"]])
	_ok("всё дерево на одном месте", S.total(lot, "mat:wood") == 12 and int(g.Yard.bag.get("wood", 0)) == 0 and S.kinds(lot).count("mat:wood") == 1, s["goods"])
	_ok("одежда ушла от вора", not "chapan" in g.clothes_own and h.food_loot.is_empty(), g.clothes_own)
	_ok("у всего есть цена", s["goods"].all(func(q): return S.price(g, lot, q) >= 1), s["goods"])
	var keep: Array = S.restore(JSON.parse_string(JSON.stringify(s)))["goods"]
	_ok("сохранилось", keep.size() == s["goods"].size() and keep[0].get("n", 1) == 5, keep)
	for id in S.kinds(lot):
		C.take(B, g, id)
	_ok("всё вернулось в сумку", s["goods"].is_empty() and int(g.Yard.bag.get("wood", 0)) == 12 and int(g.smithy.bag) == 3 and "chapan" in g.clothes_own and h.food_loot == ["gosht"] and g.pantry.size() == 1 and g.Orchard.stock("olma", "sap") == 1, [s["goods"], g.Yard.bag, g.clothes_own, h.food_loot, g.pantry])
	B.shut(g)
	# ---- перекупить у Салима и продать честно невыгодно
	for w in g.Works.WARES:
		if g.GOODS.has("mat:" + String(w[0])):
			_ok("не в прибыль: " + String(w[0]), int(g.GOODS["mat:" + String(w[0])]["price"]) * int(w[1]) <= int(w[2]), w)
