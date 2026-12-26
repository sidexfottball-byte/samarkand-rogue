extends RefCounted
# Новые комнаты логова. Заколоченный лаз виден в полу соседней комнаты, E отдирает доски: открывай в любом порядке, до какого дошёл. Свою комнату роют в стройке (annex.gd).
# Комната приходит с полом, светом и парой вещей, остальное ставит вор. В проходах круглые кирпичные арки (furn_art.gd).
const Art := preload("res://furn_art.gd")
# way — проход из соседней комнаты, room — сама комната, in — что уже стоит
const LIST := [
	{"id": "bed", "name": "спальня", "cost": 200, "way": Rect2i(-6, 6, 2, 3), "room": Rect2i(-8, 9, 7, 6), "floor": "planks",
		"in": [["rug_blue", -5, 12], ["cupboard", -8, 9], ["tahta", -4, 9], ["kurpacha", -7, 12], ["candles", -2, 9], ["suz_blue", -7, 8], ["lantern", -8, 14]]},
	{"id": "guest", "name": "гостиная", "cost": 300, "way": Rect2i(5, 7, 2, 3), "room": Rect2i(0, 10, 11, 6), "floor": "tiles",
		"in": [["rug_suzani", 5, 13], ["divan", 1, 12], ["divan_blue", 9, 12], ["table_low", 5, 14], ["samovar", 0, 10], ["brass", 10, 10], ["lantern", 0, 15], ["lantern", 10, 15], ["suz_red", 2, 9], ["plates", 8, 9]]},
	{"id": "vault", "name": "сокровищница", "cost": 400, "way": Rect2i(15, 6, 2, 3), "room": Rect2i(12, 9, 8, 6), "floor": "marble",
		"in": [["chest_iron", 12, 9], ["chest_blue", 13, 9], ["shield", 13, 8], ["mask", 18, 8], ["brazier", 19, 9], ["lantern", 12, 14], ["lantern", 19, 14]]},
	{"id": "garden", "name": "зимний сад", "cost": 500, "way": Rect2i(-6, 15, 2, 3), "room": Rect2i(-8, 18, 7, 6), "floor": "mosaic",
		"in": [["fountain", -5, 21], ["lemon", -8, 18], ["lemon", -2, 18], ["cage", -3, 18], ["vase_blue", -8, 21], ["plant", -2, 21], ["bench", -7, 23], ["lantern", -8, 23], ["lantern", -2, 23]]},
	{"id": "music", "name": "чайхана", "cost": 650, "way": Rect2i(5, 16, 2, 3), "room": Rect2i(0, 19, 11, 6), "floor": "planks",
		"in": [["rug_guls", 5, 22], ["table_long", 4, 22], ["stool", 3, 23], ["stool", 6, 23], ["dutar", 0, 19], ["chess", 9, 20], ["dishes", 2, 19], ["wall_lamp", 1, 18], ["wall_lamp", 10, 18], ["lantern", 0, 24], ["lantern", 10, 24]]},
	{"id": "store", "name": "кладовая", "cost": 800, "way": Rect2i(15, 15, 2, 3), "room": Rect2i(12, 18, 8, 6), "floor": "tiles",
		"in": [["chest_iron", 12, 18], ["chest_iron", 13, 18], ["cupboard", 18, 18], ["books", 19, 18], ["hum", 12, 21], ["hum", 12, 22], ["wall_lamp", 14, 17], ["lantern", 19, 23]]},
]
const SIDES := [Vector2i(-1, 3), Vector2i(11, 3)]      # боковые проходы на кухню и в мастерскую


static func U():
	return load("res://burrow.gd")


static func done(id: String) -> bool:
	return id in U().lot.get("rooms", [])


static func next() -> Dictionary:
	for r in LIST:
		if not done(r["id"]):
			return r
	return {}


static func clean(d) -> Array:
	var out := []
	if d is Array:
		for r in LIST:
			if r["id"] in d:
				out.append(r["id"])
	return out


# сколько клеток вырыто не киркой, а вместе с комнатами
static func cells() -> int:
	var n := 0
	for r in LIST:
		if done(r["id"]):
			n += r["way"].get_area() + r["room"].get_area()
	return n


# лазы, до которых уже можно дойти: какой отдирать первым, решает вор
static func near() -> Array:
	var u = U()
	return LIST.filter(func(r): return not done(r["id"]) and u.open(r["way"].position + Vector2i.UP) and u.open(r["way"].position + Vector2i(1, -1)))


static func doors(g) -> Array:
	if g.foreign or not g.net.yard.mine(g, U().lot):
		return []
	return near().map(func(r):
		return {"kind": "room", "id": r["id"], "pos": U().box(r["way"].position).position + Vector2(48, 4), "r": 66.0, "verb": "открыть: " + String(r["name"]), "price": int(r["cost"]),
			"act": func(): return open(g, r["id"]), "done": String(r["name"]).capitalize(), "keep": true})


static func door(g) -> Dictionary:
	var list := doors(g)
	return list[0] if not list.is_empty() else {}


static func open(g, id := "") -> bool:
	var r := next()
	for q in LIST:
		if q["id"] == id and not done(id):
			r = q
	if r.is_empty() or g.bank < int(r["cost"]):
		return false
	g.bank -= int(r["cost"])
	var u = U()
	var lot: Dictionary = u.lot
	if not lot.has("rooms"):
		lot["rooms"] = []
	lot["rooms"].append(r["id"])
	for part: Rect2i in [r["way"], r["room"]]:
		for x in range(part.position.x, part.end.x):
			for y in range(part.position.y, part.end.y):
				var k: String = u.key(Vector2i(x, y))
				u.unhang(g, k)
				lot["dug"][k] = true
				if not lot["floors"].has(k):
					lot["floors"][k] = r["floor"]
	for q in r["in"]:
		if u.fits(g, [q[0], Vector2i(q[1], q[2]), false]):
			lot["blocks"][u.key(Vector2i(q[1], q[2]))] = [q[0], int(u.B.LIST[q[0]]["hp"])]
	u.rebuild()
	g._sfx("crash", null, -2.0)
	u._spray(u.box(r["way"].position).position + Vector2(48, 20), 26)
	g._save()
	return true


# ---------- рисование ----------

static func draw_ground(g, c: CanvasItem) -> void:
	var u = U()
	for q: Vector2i in SIDES:
		if u.open(q) and not u.open(q + Vector2i.UP) and not u.open(q + Vector2i.UP * 2):
			Art.jamb(c, Rect2(u.box(q + Vector2i.UP * 2).position, Vector2(48, 96)))
	for d in doors(g):
		Art.boards(c, Rect2(d["pos"] + Vector2(-42, 2), Vector2(84, 38)))


# арки стоят в общей очереди с людьми и вещами: вор проходит под сводом, а не поверх него
static func things() -> Array:
	var u = U()
	var out := []
	for r in LIST:
		var way: Rect2i = r["way"]
		if done(r["id"]) and not u.open(way.position + Vector2i(-1, way.size.y - 1)) and not u.open(way.position + Vector2i(2, way.size.y - 1)):
			out.append({"kind": "arch", "pos": u.box(Vector2i(way.position.x + 1, way.end.y)).position})
	return out
