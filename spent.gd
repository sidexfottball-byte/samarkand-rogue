extends RefCounted
# Украденное не вырастает заново: что взято на улице, того нет до утра, даже если сходить домой и вернуться.
# У бакалейщика в ящике на день не бездонно. Дома помнят своё сами (houses.robbed).
const KINDS := ["loot", "chest", "keychest", "weapon", "treat", "snack", "furn"]
const CRATE := 3               # сколько можно утащить из одного ящика за день

static var day := -1
static var gone := {}          # вещь -> 1, прилавок -> чего на нём уже нет
static var food := {}          # продукт -> сколько утащил сегодня
static var town = null         # город, за которым смотрим: из дома и подземелья g.town не виден
static var force := false      # проверки расставляют город заново по сто раз, память им включают нарочно


static func data(g) -> Dictionary:
	sweep(g)
	return {"day": day, "gone": gone, "food": food}


static func restore(d) -> void:
	day = -1
	gone = {}
	food = {}
	town = null
	if not d is Dictionary:
		return
	day = int(d.get("day", -1))
	if d.get("gone") is Dictionary:
		for k in d["gone"]:
			var v = d["gone"][k]
			gone[String(k)] = v.map(func(x): return str(x)) if v is Array else 1
	if d.get("food") is Dictionary:
		for k in d["food"]:
			food[String(k)] = maxi(0, int(d["food"][k]))


static func _off(g) -> bool:
	return g.foreign or g.scn and not force


# новый день: всё привезли заново
static func _roll(g) -> void:
	if day != g.day_n:
		day = g.day_n
		gone = {}
		food = {}


static func _key(c: Dictionary, p: Dictionary) -> String:
	var at := Vector2i((p["pos"] / 8.0).round())
	return "%s|%s|%d,%d" % [c["id"], p["name"], at.x, at.y]


# обойти город и записать, чего не стало
static func sweep(g) -> void:
	if _off(g):
		return
	_roll(g)
	if town == null:
		return
	for c in town.cells:
		if int(c.get("day", -1)) != day:
			continue
		for p in c.get("props", []):
			if p.has("full"):
				var left: Array = p["goods"].duplicate()
				var out := []
				for id in p["full"]:
					if id in left:
						left.erase(id)
					else:
						out.append(id)
				if out.is_empty():
					gone.erase(_key(c, p))
				else:
					gone[_key(c, p)] = out
			elif p["kind"] in KINDS and p["taken"]:
				gone[_key(c, p)] = 1


# место расставлено заново: убрать то, что сегодня уже унесли
static func fill(g, t, c: Dictionary) -> void:
	if _off(g):
		if g.scn:
			food = {}
		return
	_roll(g)
	town = t
	for p in c["props"]:
		var had = null
		if int(c["day"]) == day:
			had = gone.get(_key(c, p))
		if p["name"] == "stall" and p["kind"] == "trade" and p.get("goods") is Array:
			p["full"] = p["goods"].duplicate()
			if had is Array:
				for id in had:
					p["goods"].erase(id)
		elif had != null and p["kind"] in KINDS:
			p["taken"] = true
			if p["kind"] in ["chest", "keychest"]:
				p["locked"] = false


# ---------- ящики бакалейщика ----------

static func empty(g, id: String) -> bool:
	return day == g.day_n and int(food.get(id, 0)) >= CRATE


static func took(g, id: String) -> void:
	_roll(g)
	food[id] = int(food.get(id, 0)) + 1
