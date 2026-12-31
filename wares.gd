extends RefCounted
# На прилавок идёт всё: мебель и ковры («thing:kovyor»), дерево, глина, кирпич, камень, железо, семена, саженцы, плоды, продукты и снятая одежда.
# Штучное складывают пачками по PACK. Номер товара — тот же, что у стопки в сумке («mat:wood»), у одежды «cloth:чапан».
# Дописывается в GOODS игры один раз при загрузке: дальше лавка, книга и друг по сети видят обычный товар.
const PACK := 5
const MAT := {"wood": ["Дерево", 2], "clay": ["Глина", 1], "brick": ["Кирпич", 3], "stone": ["Камень", 4], "iron": ["Железо", 11]}
const Ore := preload("res://ore.gd")
const TREE := {"olma": ["яблоня", 20], "orik": ["урюк", 18], "gilos": ["черешня", 22], "shaftoli": ["персик", 25], "anor": ["гранат", 28], "tut": ["тутовник", 13], "uzum": ["лоза", 15]}
const RAW := {"fish": ["Рыба", 6], "jun": ["Шерсть", 5], "sut": ["Молоко", 4], "tuxum": ["Яйцо", 2], "qimiz": ["Кумыс", 8], "par": ["Пух", 7], "pat": ["Перо фазана", 14]}
const WORN := 0.45               # за ношеное дают меньше половины


static func fill(goods: Dictionary, crops: Dictionary, food: Dictionary, clothes: Dictionary) -> void:
	for r in MAT:
		_add(goods, "mat:" + r, MAT[r][0], MAT[r][1])
	for r in Ore.PRICE:
		_add(goods, "mat:" + r, Ore.PRICE[r][0], Ore.PRICE[r][1])
	for r in TREE:
		_add(goods, "sap:" + r, "Саженец: " + TREE[r][0], TREE[r][1])
		_add(goods, "seed:" + r, "Семя: " + TREE[r][0], maxi(2, int(TREE[r][1] / 4.0)))
	for r in crops:
		if int(crops[r]["seed"]) > 0:
			_add(goods, "crop:" + r, "Семена: " + String(crops[r]["name"]).to_lower(), int(crops[r]["seed"]))
		_add(goods, "herb:" + r, crops[r]["name"], maxi(1, int(round(float(crops[r]["fill"]) / 7.0))))
	for r in food:
		_add(goods, "raw:" + r, food[r][0], maxi(1, int(food[r][1]) - 1))
	for r in RAW:
		_add(goods, "herb:" + r, RAW[r][0], RAW[r][1])
	for id in load("res://hoard.gd").kinds():
		_add(goods, "thing:" + id, load("res://hoard.gd").title(id), worth(goods, id))
	for id in clothes:
		if int(clothes[id]["price"]) > 0:
			goods["cloth:" + id] = {"name": clothes[id]["name"], "kind": "dress", "spr": "c_" + id, "price": int(float(clothes[id]["price"]) * WORN)}


# вещь для дома: чуть дороже материала, что на неё ушёл. Без чертежа — меньше половины цены
static func worth(goods: Dictionary, id: String) -> int:
	var Joiner = load("res://joiner.gd")
	for q in Joiner.HOUSE + Joiner.GEARS:
		if q[0] == id:
			var sum := 0.0
			for r in Joiner._cells(q[1]):
				if r != "":
					sum += float(goods["herb:jun" if r == "jun" else "mat:" + r]["price"])
			return maxi(1, int(round(sum * 1.1 / float(q[2] if q.size() > 2 else 1))))
	var n := 0.0
	var cost: Dictionary = load("res://blocks.gd").LIST[id]["cost"]
	for r in cost:
		n += float(cost[r]) * (0.45 if r == "coins" else float(goods["mat:" + r]["price"]))
	return maxi(1, int(round(n)))


# сколько таких в одной пачке: мебель по одной
static func pack(id: String) -> int:
	return 1 if id.begins_with("thing:") else PACK


static func _add(goods: Dictionary, id: String, name: String, price: int) -> void:
	goods[id] = {"name": name, "kind": "stuff", "spr": "", "price": price}


static func is_pile(g, id: String) -> bool:
	return g.GOODS[id]["kind"] == "stuff"


static func count(x: Dictionary) -> int:
	return maxi(1, int(x.get("n", 1)))


# сколько стоит одна пачка по честной цене, без места и праздника
static func base(g, x: Dictionary) -> float:
	var k := 1.0
	if x.has("life"):
		k = lerpf(0.4, 1.0, float(x["life"]))      # побитая броня дешевле
	return float(g.GOODS[x["id"]]["price"]) * count(x) * k


static func label(g, x: Dictionary) -> String:
	return String(g.GOODS[x["id"]]["name"]) + (" ×%d" % count(x) if count(x) > 1 else "")


# ---------- из сумки и обратно ----------

static func take(g, id: String, n: int) -> Array:
	if id.begins_with("raw:"):      # краденые продукты ещё в узле
		var out := []
		while n > 0 and id.substr(4) in g.hero.food_loot:
			g.hero.food_loot.erase(id.substr(4))
			out.append({})
			n -= 1
		return out
	return g.Pouch.take(g, id, n)


static func strip(g, id: String) -> Dictionary:
	if not id in g.pause.Carry.spare(g):
		return {}
	var hot: bool = id in g.hero.new_clothes
	var life: float = g.Suits.life(id)
	g.hero.new_clothes.erase(id)
	g.clothes_own.erase(id)
	g.pause.Carry.packed.erase(id)
	g.Suits.dents.erase(id)
	return {"id": id, "hot": hot, "life": life}


static func dress(g, it: Dictionary) -> void:
	var id: String = it["id"]
	if it.get("hot", false):
		if not id in g.hero.new_clothes:
			g.hero.new_clothes.append(id)
	elif not id in g.clothes_own:
		g.clothes_own.append(id)
	if not id in g.pause.Carry.packed:
		g.pause.Carry.packed.append(id)
	if float(it.get("life", -1.0)) >= 0.0 and g.Suits.LIFE.has(id):
		g.Suits.dents[id] = int(round((1.0 - float(it["life"])) * float(g.Suits.top(id))))


# купил или стянул у друга: ложится туда, где такое и носят
static func hand(g, x: Dictionary) -> void:
	var id := String(x["id"])
	match g.GOODS[id]["kind"]:
		"stuff":
			for i in count(x):
				if not g.Pouch.give(g, id, {}, true):
					break
		"dress":
			dress(g, {"id": id.substr(6), "hot": false, "life": x.get("life", -1.0)})
		_:
			g.hero.bag.append({"id": id, "from": ""})


static func draw(g, c: CanvasItem, id: String, mid: Vector2, k := 1.0) -> void:
	c.draw_set_transform(mid, 0.0, Vector2(k, k))
	if is_pile(g, id):
		g.Pouch.icon(g, c, id, Vector2.ZERO)
	else:
		g.Pix.spr_center(c, g.GOODS[id]["spr"], Vector2.ZERO, 3)
	c.draw_set_transform(Vector2.ZERO)
