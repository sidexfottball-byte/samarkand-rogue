extends RefCounted
# Вещи для дома, что ещё не стоят: скрафтил на верстаке, украл или снял с места. Купить их в стройке нельзя.
# Дома они видны в сумке стопками ("thing:divan"), их можно сложить в любой сундук. Поставить двумя путями:
# B, и вещь из списка (он берёт и из сумки, и из своих сундуков), или правой кнопкой в сумке — вещь в руке, и правой же кнопкой на место.
# Стены, полы и комнаты по-прежнему строят из материала. Краденое помечено: пока оно не в сундуке, при обыске о нём спросят.


static func B():
	return load("res://blocks.gd")


# вещь, а не стена, пол или комната
static func is_thing(id: String) -> bool:
	return kinds().has(id)


static var _kinds := {}


static func kinds() -> Dictionary:
	if _kinds.is_empty():
		var b = B()
		for t in load("res://furnish.gd").TABS:
			for id in t[1]:
				if b.LIST.has(id) and not b.LIST[id].get("wall", false) and not id in ["annex", "widen", "grade"]:
					_kinds[id] = true
	return _kinds


# при себе, дома
static func loose(g, id: String) -> int:
	return int(g.Yard.crates.get(id, 0)) + (int(g.furn_stock.get(id, 0)) if g.FURN.has(id) else 0)


static func _piles(g, id: String) -> Array:
	var out := []
	for box in g.Pouch._boxes(g):
		for c in box:
			if box[c]["k"] == "pouch" and box[c]["id"] == "thing:" + id:
				out.append([box, c])
	return out


# в своих сундуках
static func boxed(g, id: String) -> int:
	var n := 0
	for q in _piles(g, id):
		n += q[0][q[1]]["list"].size()
	return n


static func all(g, id: String) -> int:
	return loose(g, id) + boxed(g, id)


# прибавить одну
static func add(g, id: String, hot := false) -> void:
	if g.FURN.has(id):
		g.furn_stock[id] = int(g.furn_stock.get(id, 0)) + 1
		if hot:
			g.hot_stock[id] = int(g.hot_stock.get(id, 0)) + 1
	else:
		g.Yard.crates[id] = mini(99, int(g.Yard.crates.get(id, 0)) + 1)


# взять из сумки n штук: краденое уходит последним
static func take(g, id: String, n: int) -> Array:
	var out := []
	while out.size() < n and loose(g, id) > 0:
		if int(g.Yard.crates.get(id, 0)) > 0:
			g.Yard.crates[id] = int(g.Yard.crates[id]) - 1
			out.append({})
			continue
		g.furn_stock[id] = int(g.furn_stock[id]) - 1
		var hot: bool = int(g.hot_stock.get(id, 0)) > int(g.furn_stock[id])
		if hot:
			g.hot_stock[id] = int(g.furn_stock[id])
		out.append({"hot": true} if hot else {})
	return out


# одна пошла в дело: из сумки, а нет — из сундука
static func spend(g, id: String) -> bool:
	if not take(g, id, 1).is_empty():
		return true
	for q in _piles(g, id):
		_pop(q, q[0][q[1]]["list"].size() - 1)
		return true
	return false


static func _pop(q: Array, i: int) -> void:
	q[0][q[1]]["list"].remove_at(i)
	if q[0][q[1]]["list"].is_empty():
		q[0].erase(q[1])


# краденое на виду: что в сундуке, обыск не найдёт
static func hot(g, id: String) -> int:
	return mini(int(g.hot_stock.get(id, 0)), int(g.furn_stock.get(id, 0)))


# обыск забрал одну краденую
static func seize(g, id: String) -> void:
	if hot(g, id) > 0:
		g.furn_stock[id] = int(g.furn_stock[id]) - 1
		g.hot_stock[id] = int(g.hot_stock[id]) - 1


static func title(id: String) -> String:
	return String(B().LIST[id]["name"]).get_slice(":", 0).trim_suffix(" для вещей")


# взял в руку из сумки: окно закрылось, вещь ходит за мышью, пока не поставишь (furnish.gd, yard.gd)
static func in_hand(g, id: String) -> bool:
	if g.mode != "lair" or g.foreign or g.den.crawl > 0.0:
		g.pause.Carry.say("Ставят дома, в логове.")
		return false
	g.pause.open = ""
	g.Yard.building = true
	g.Yard.mended = 0.2
	g.Yard.Burrow.Furnish.drop_all()
	g.Yard.Burrow.Furnish.quick = true
	g.Yard.Burrow.Furnish.fresh = id
	return true
