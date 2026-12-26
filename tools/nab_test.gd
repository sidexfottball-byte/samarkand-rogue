extends RefCounted
# Лампы, полки, посуда из домов и с прилавков: украл, унёс, поставил. Дом помнит, чего не стало.
# Проверка: godot --headless --fixed-fps 60 --path . -- --scn --district=city --only=nab_test
const Places := preload("res://places.gd")

static var g
static var hs
static var bad := []


static func _ok(n: String, yes: bool, more = "") -> void:
	if not yes:
		bad.append("%s %s" % [n, str(more).left(300)])


static func _go(kind: String) -> Array:
	return hs.doors.filter(func(d): return d["kind"] == kind)


static func run(game) -> String:
	g = game
	bad = []
	hs = g.houses
	g.scene = null
	g.heat = 0
	g.furn_stock = {}
	g.hot_stock = {}
	hs.trust = {}
	hs.robbed = {}
	hs.stripped = {}
	var seen := {}
	for kind in ["poor", "upper", "rich", "tea"]:
		for d in _go(kind).slice(0, 4):
			hs.enter(g, d)
			for p in hs.loots:
				if p["kind"] == "furn":
					seen[p["furn"]] = d
			hs.leave(g, Vector2.INF, true)
	_ok("в домах есть что нести", ["brass", "dishes", "books", "plant"].all(func(id): return seen.has(id)), seen.keys())
	if _go("bath").size() > 0:
		hs.enter(g, _go("bath")[0])
		_ok("в бане мебель не берут", not hs.loots.any(func(p): return p["kind"] == "furn"))
		hs.leave(g, Vector2.INF, true)
	# украл светильник: стало темнее, вещь у вора, дом помнит
	var d: Dictionary = seen["brass"]
	hs.enter(g, d)
	var lamp: Dictionary = hs.loots.filter(func(p): return p.get("furn", "") == "brass")[0]
	var n: int = g.lamps.size()
	var all: int = hs.loots.filter(func(p): return p["kind"] == "furn").size()
	g._take_prop(lamp)
	hs._count_loot(g)
	_ok("унёс", g.hero.furn == ["brass"] and lamp["taken"] and lamp["cols"].is_empty() and g.lamps.size() == n - 1, [g.hero.furn, n, g.lamps.size()])
	_ok("дом обокраден", hs.robbed.has(d["id"]) and hs.stole)
	hs.leave(g, Vector2.INF, true)
	hs.restore(JSON.parse_string(JSON.stringify(hs.data())))
	hs.enter(g, d)
	_ok("на том же месте пусто, остальное стоит", hs.loots.filter(func(p): return p["kind"] == "furn").size() == all - 1)
	hs.leave(g, Vector2.INF, true)
	g.day_n += 9
	hs.enter(g, d)
	_ok("хозяева завели новый", hs.loots.filter(func(p): return p["kind"] == "furn").size() == all)
	hs.leave(g, Vector2.INF, true)
	# прилавки: медник есть, у святых мест ничего
	var stand: Array = g.town.cells.filter(func(c): return c["id"] == "bazaar")[0].get("props", g.props) if g.town != null and g.town.cells.any(func(c): return c["id"] == "bazaar") else g.props
	var got: Array = stand.filter(func(p): return p["kind"] == "furn").map(func(p): return p["furn"])
	_ok("у медника светильник и самовар", "brass" in got and "samovar" in got, got)
	if g.town != null:
		for c in g.town.cells:
			if c["id"] in ["shahizinda", "gur", "bibi", "registan"]:
				_ok("святые места не тронуты " + c["id"], not c.get("props", []).any(func(p): return p["kind"] == "furn"))
	# дома вещь ложится в запас краденой и ставится
	g._enter_lair()
	g.scene = null
	_ok("в запасе и помечена", g.Pouch.Hoard.loose(g, "brass") == 0 or g.Pouch.Hoard.hot(g, "brass") == 1, [g.furn_stock, g.hot_stock])
	g.furn_stock = {"brass": 1}
	g.hot_stock = {"brass": 1}
	_ok("обыск спросит", g._inspect_questions().any(func(q): return q["kind"] == "furn" and q["id"] == "brass" and "соседей" in q["text"]))
	_ok("ставится", g.Pouch.Hoard.spend(g, "brass") and g.furn_stock["brass"] == 0)
	g.furn_stock = {}
	g.hot_stock = {}
	hs.stripped = {}
	hs.robbed = {}
	hs.trust = {}
	return "nab ok=%s bad=%s" % [bad.is_empty(), bad]
