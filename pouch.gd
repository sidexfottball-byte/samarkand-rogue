extends RefCounted
# Всё, что вор поднимает, видно в сумке стопками: материал, семена, саженцы, плоды, продукты.
# Сами числа лежат там, где и раньше: Yard.bag и smithy.bag (на плечах), Orchard.st, Garden.seed, g.pantry.
# Дома ничего само не раскладывается: положил в сундучок логова — лежит в сундучке. Стройка, наковальня и строитель
# берут материал отовсюду: из сумки, из сундучка и из остальных своих сундуков.
# Вещи для дома ("thing:divan", hoard.gd) тоже в сумке, дома и в городе: ставят их в логове, продают в своей лавке.
# id стопки: "mat:wood", "sap:olma", "seed:olma", "crop:sabzi", "herb:olma", "raw:gosht"
const Pix := preload("res://pix.gd")
const Icons := preload("res://bench_art.gd")
const MATS := ["wood", "clay", "brick", "stone", "iron", "copper", "ore", "ore_cu", "grit", "grit_cu", "pure", "pure_cu", "coal"]
const Hoard := preload("res://hoard.gd")
const TRUNK := "@trunk"          # ящик сундучка логова в lot["boxes"]
const STACK := 999

static var kept := {}            # что было на плечах, когда вышел из дома: столько и вернёт запись


static func part(id: String) -> Array:
	return [id.get_slice(":", 0), id.get_slice(":", 1)]


static func valid(id: String) -> bool:
	var q := part(id)
	var game = load("res://game.gd")
	match q[0]:
		"mat": return q[1] in MATS
		"thing": return Hoard.is_thing(q[1])
		"sap", "seed": return load("res://orchard.gd").KIND.has(q[1])
		"crop": return q[1] in load("res://garden.gd").ORDER
		"herb": return game.CROPS.has(q[1]) or q[1] in ["fish", "jun", "sut", "tuxum"]
	return false


# ---------- числа ----------

static func carried(g, r: String) -> int:
	return int(g.smithy.bag) if r == "iron" else int(g.Yard.bag.get(r, 0))


static func _carry(g, r: String, n: int) -> void:
	if r == "iron":
		g.smithy.bag = maxi(0, n)
	elif n > 0:
		g.Yard.bag[r] = n
	else:
		g.Yard.bag.erase(r)


static func load_all(g) -> int:
	return g.Yard.load_n() + int(g.smithy.bag)


static func count(g, id: String) -> int:
	var q := part(id)
	match q[0]:
		"mat": return carried(g, q[1])
		"thing": return Hoard.loose(g, q[1])
		"sap", "seed": return g.Orchard.stock(q[1], q[0])
		"crop": return g.Garden.own(q[1])
		"herb": return g.pantry.filter(func(it): return it["id"] == q[1]).size()
		"raw": return g.hero.food_loot.count(q[1])
	return 0


# что лежит в своих сундуках, кроме сундучка: он и есть склад
static func boxed(g, r: String) -> int:
	var n := 0
	for box in _boxes(g):
		for c in box:
			if box[c]["k"] == "pouch" and box[c]["id"] == "mat:" + r:
				n += box[c]["list"].size()
	return n


static func _boxes(g) -> Array:
	var out := []
	if g.foreign:
		return out
	for lot in g.Stead.homes(g):
		out.append_array(lot.get("boxes", {}).values())
	return out


static func store(g, r: String) -> int:
	return int(g.smithy.iron) if r == "iron" else int(g.Yard.res.get(r, 0))


static func _store(g, r: String, n: int) -> void:
	if r == "iron":
		g.smithy.iron = n
	else:
		g.Yard.res[r] = n


static func have(g, r: String) -> int:
	return store(g, r) + carried(g, r) + boxed(g, r)


# потратить: с плеч, потом со склада, потом из сундуков
static func pay(g, r: String, n: int) -> void:
	var a := mini(n, carried(g, r))
	if a > 0:
		_carry(g, r, carried(g, r) - a)
	n -= a
	a = mini(n, store(g, r))
	_store(g, r, store(g, r) - a)
	n -= a
	for box in _boxes(g):
		for c in box.keys():
			if n > 0 and box[c]["k"] == "pouch" and box[c]["id"] == "mat:" + r:
				while n > 0 and not box[c]["list"].is_empty():
					box[c]["list"].pop_back()
					n -= 1
				if box[c]["list"].is_empty():
					box.erase(c)


# добыл дома: в сумку, а чего не унести, сразу в сундучок
static func pick(g, r: String, n: int) -> void:
	var a := clampi(g.Yard.free_for(g, r), 0, n)
	if a > 0:
		_carry(g, r, carried(g, r) + a)
	if n > a:
		_store(g, r, store(g, r) + n - a)
	home(g)                  # дома добытое уже своё


# ---------- взять и вернуть ----------

static func take(g, id: String, n: int) -> Array:
	var q := part(id)
	n = mini(n, count(g, id))
	var out := []
	if n <= 0 or q[0] == "raw":
		return out
	match q[0]:
		"thing":
			return Hoard.take(g, q[1], n)
		"mat":
			_carry(g, q[1], carried(g, q[1]) - n)
		"sap", "seed":
			g.Orchard.st[q[0]][q[1]] = count(g, id) - n
			if count(g, id) <= 0:
				g.Orchard.st[q[0]].erase(q[1])
		"crop":
			g.Garden.seed[q[1]] = count(g, id) - n
			if count(g, id) <= 0:
				g.Garden.seed.erase(q[1])
		"herb":
			for i in range(g.pantry.size() - 1, -1, -1):
				if out.size() < n and g.pantry[i]["id"] == q[1]:
					out.append({"day": int(g.pantry[i]["day"]), "age": g.Cellar.age(g, g.pantry[i])})
					g.pantry.remove_at(i)
			return out
	for i in n:
		out.append({})
	return out


# одну штуку в сумку. false — на плечах больше не унести
static func give(g, id: String, it := {}, anyway := false) -> bool:
	var q := part(id)
	match q[0]:
		"thing":
			Hoard.add(g, q[1], bool(it.get("hot", false)))
		"mat":
			if g.Yard.free_for(g, q[1]) <= 0 and not anyway:
				return false
			_carry(g, q[1], carried(g, q[1]) + 1)
		"sap", "seed":
			if count(g, id) >= 128 and not anyway:
				return false
			g.Orchard.add(q[1], q[0])
		"crop":
			if count(g, id) >= 128 and not anyway:
				return false
			g.Garden.seed[q[1]] = count(g, id) + 1
		"herb":
			g.pantry.append({"id": q[1], "day": int(it.get("day", g.day_n))})
			if it.has("age"):
				g.pantry[-1]["age"] = float(it["age"])
		"raw":
			g.hero.food_loot.append(q[1])
		_:
			return false
	return true


# ---------- сундучок ----------

# открыли: склад лёг стопками на свои места
static func spill(g, box: Dictionary) -> void:
	var cells: Dictionary = g.pause.Carry.cells
	for r in MATS:
		var id: String = "mat:" + r
		var n := store(g, r)
		if n <= 0:
			continue
		var at := int(cells.get("box:" + id, -1))
		if at < 0 or box.has(str(at)):
			at = 0
			while box.has(str(at)) and at < 24:
				at += 1
		if at >= 24:
			continue             # полон: лежит как лежало, стройка его видит
		var list := []
		for i in mini(n, STACK):
			list.append({})
		box[str(at)] = {"k": "pouch", "id": id, "list": list}
		_store(g, r, n - list.size())


# закрыли: материал снова на складе
static func gather(g, box: Dictionary) -> void:
	for c in box.keys():
		var id: String = box[c]["id"]
		if box[c]["k"] == "pouch" and id.begins_with("mat:"):
			var r := id.substr(4)
			_store(g, r, store(g, r) + box[c]["list"].size())
			g.pause.Carry.cells["box:" + id] = int(c)
			box.erase(c)


static func trunk_info(g, lot: Dictionary) -> String:
	var out := []
	for r in MATS:
		if store(g, r) > 0:
			out.append("%s %d" % [g.Yard.B.RES[r], store(g, r)])
	var n := 0
	for p in lot.get("boxes", {}).get(TRUNK, {}).values():
		n += p["list"].size()
	if n > 0:
		out.append("вещей %d" % n)
	return " · ".join(out)


# ---------- дом и дорога ----------

static func pack(g) -> Dictionary:
	var out := {}
	for r in MATS:
		if carried(g, r) > 0:
			out[r] = carried(g, r)
	return out


# дома запоминаем, что на плечах. В городе помним только то, что ещё не истратил и не отдал
static func home(g) -> void:
	kept = pack(g)


static func data(g) -> Dictionary:
	if g.mode == "lair":
		home(g)
	else:
		for r in kept.keys():
			kept[r] = mini(int(kept[r]), carried(g, r))
	return kept


static func restore(g, d) -> void:
	kept = {}
	g.Yard.bag = {}
	g.smithy.bag = 0
	if d is Dictionary:
		for r in MATS:
			if (d.get(r) is float or d.get(r) is int) and int(d[r]) > 0:
				_carry(g, r, mini(int(d[r]), 999))
	home(g)


# добыл ли материал на этой вылазке
static func gained(g) -> bool:
	return MATS.any(func(r): return carried(g, r) > int(kept.get(r, 0)))


# ---------- вид ----------

static func entries(g) -> Array:
	var ids := []
	for r in MATS:
		ids.append("mat:" + r)
	if not g.foreign:
		for id in Hoard.kinds():
			ids.append("thing:" + id)
	for id in g.Orchard.KIND:
		ids.append("sap:" + id)
	for id in g.Orchard.KIND:
		ids.append("seed:" + id)
	for id in g.Garden.ORDER:
		ids.append("crop:" + id)
	if not g.foreign:
		for it in g.pantry:
			if not "herb:" + String(it["id"]) in ids:
				ids.append("herb:" + String(it["id"]))
	for id in g.hero.food_loot:
		if not "raw:" + String(id) in ids:
			ids.append("raw:" + String(id))
	var out := []
	for id: String in ids:
		var n := count(g, id)
		if n > 0:
			out.append({"k": "pouch", "id": id, "n": n, "name": title(g, id), "on": false})
	return out


static func title(g, id: String) -> String:
	var q := part(id)
	match q[0]:
		"mat": return String(g.Yard.B.RES[q[1]]).capitalize()
		"thing": return Hoard.title(q[1])
		"sap": return "Саженец: " + String(g.Orchard.KIND[q[1]]["name"]).to_lower()
		"seed": return "Семя: " + String(g.Orchard.KIND[q[1]]["name"]).to_lower()
		"crop": return "Семена: " + String(g.CROPS[q[1]]["name"]).to_lower()
	if g.CROPS.has(q[1]):
		return g.CROPS[q[1]]["name"]
	if g.INGREDIENTS.has(q[1]):
		return g.INGREDIENTS[q[1]][0]
	return {"fish": "Рыба", "jun": "Шерсть", "sut": "Молоко", "tuxum": "Яйцо"}.get(q[1], q[1])


static func about(g, id: String) -> String:
	match part(id)[0]:
		"mat": return "унесёшь %d из %d" % [count(g, id), g.Yard.cap(g)]
		"thing": return "ПКМ: взять в руки и поставить" if g.mode == "lair" else "ставят дома, продают в своей лавке"
		"sap", "seed", "crop": return "сажают на своей земле"
		"herb": return "съесть или приготовить"
	return "продукт для кухни"


static func icon(g, c: CanvasItem, id: String, mid: Vector2) -> void:
	var q := part(id)
	match q[0]:
		"mat", "raw":
			Icons.icon(c, q[1], mid)
		"thing":
			var t: Texture2D = g.Yard.B.tex(q[1])
			var k := minf(56.0 / t.get_width(), 48.0 / t.get_height())
			c.draw_texture_rect(t, Rect2(mid - t.get_size() * k * 0.5, t.get_size() * k), false)
		"sap":
			Pix.spr_center(c, "nihol", mid + Vector2(-4, -8), 2, 3)
			Pix.spr_center(c, "m_" + q[1], mid + Vector2(15, 0), 1)
		"seed", "crop":
			Pix.spr_center(c, "s_" + q[1], mid, 3)
		_:
			if g.Orchard.KIND.has(q[1]) or g.CROPS.has(q[1]):
				Pix.spr_center(c, "m_" + q[1], mid, 3)
			else:
				Icons.icon(c, q[1], mid)


# ---------- дела ----------

# E или правая кнопка в сумке
static func use(g, id: String) -> bool:
	var q := part(id)
	var say: Callable = g.pause.Carry.say
	match q[0]:
		"sap", "seed":
			g.Orchard.choice = q[1]
			g.Orchard.from = q[0]
			say.call("Посадишь это: встань на пустую клетку своей земли и нажми E.")
			return true
		"crop":
			g.seed_pick = q[1]
			say.call("Посадишь это на своей грядке.")
			return true
		"herb":
			return eat(g, q[1])
		"thing":
			return Hoard.in_hand(g, q[1])
		"mat":
			say.call("Пойдёт на верстак, стройку и ковку. Дома можно сложить в сундук.")
		_:
			say.call("Это для кухни: приготовь у казана.")
	return false


static func eat(g, id: String) -> bool:
	var say: Callable = g.pause.Carry.say
	if id in ["jun", "par", "pat"]:
		say.call("Это не едят.")
		return false
	if g.Meals.full(g):
		say.call("Ты сыт.")
		return false
	if take(g, "herb:" + id, 1).is_empty():
		return false
	var n: int = g.Meals.feed(g, float(g.CROPS[id]["fill"]) if g.CROPS.has(id) else 12.0, -1, 30.0 if id in ["qovun", "tarvuz", "sut", "qimiz"] else 0.0)
	g._sfx("eat", null, 0.0)
	say.call("Съел. Сытость %d.%s" % [int(g.hunger), g.Meals.hearts(n)])
	return true


# бросить под ноги: лежит, пока не отойдёшь и не вернёшься
static func throw(g, id: String, n: int) -> bool:
	if g.mode != "play" or g.streets.place != "street" or g.hero.dead:
		return false
	var list := take(g, id, n)
	if list.is_empty():
		return false
	g.Orchard.drop(g, "pouch", id, g.hero.pos)
	g.Orchard.drops[-1]["list"] = list
	g.Orchard.drops[-1]["left"] = true
	return true


# подобрал с земли: сколько влезло. true — ничего не осталось
static func lift(g, p: Dictionary) -> int:
	var n := 0
	while not p["list"].is_empty() and give(g, p["seed"], p["list"][-1]):
		p["list"].pop_back()
		n += 1
	return n
