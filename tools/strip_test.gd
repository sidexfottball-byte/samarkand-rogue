extends RefCounted
# Правки 26.12: сундуки не в воде, привал только за хозяином, просторные комнаты, один значок вместо полосы, кузнец берётся за оружие в руке.
# --scn --district=city --only=strip_test
const City := preload("res://tools/city_test.gd")


static func run(g) -> String:
	City.g = g
	City.bad = []
	var ok := City._say
	City._fresh("craft")
	# ---- ничего ценного в воде: ни в одном месте города
	var seen := 0
	for cell in g.town.cells:
		for p in cell.get("props", []):
			if not (p["kind"] in ["chest", "keychest", "loot", "weapon"] or p["name"] in ["chest", "casket"]):
				continue
			seen += 1
			ok.call("не в воде %s" % p.get("label", p["name"]), not _wet(g.town, p["pos"]), [cell.get("id", ""), p["pos"] / 48.0])
	ok.call("сундуков много", seen > 20, seen)
	var mill: Array = g.town.cell_of("craft")["props"].filter(func(p): return p.get("label", "") == "Тайник мельника")
	ok.call("тайник мельника на берегу", mill.size() == 1 and not _wet(g.town, mill[0]["pos"]) and g.town.path(g.town.start_pos * 48.0, mill[0]["pos"] + Vector2(0, 40)).size() > 1)
	# ---- подземелье
	var D = g.deep
	D.enter(g)
	for n in [1, 2, 3, 4, 5, 6, 7]:
		D.floor_n = n
		D._open(g)
		g.hero.inv_t = 999.0
		for r in D.rooms:
			var b: Rect2i = r["box"]
			ok.call("просторно %d" % n, b.size.x >= 18 and b.size.y >= 13, b)
			ok.call("в карте %d" % n, Rect2i(2, 2, g.lvl.W - 4, g.lvl.H - 4).encloses(b), b)
			for q in D.rooms:
				ok.call("порознь %d" % n, is_same(q, r) or not b.grow(2).intersects(q["box"]), [b, q["box"]])
		D._win(g, D.rooms[-1])
		var down: Dictionary = g.props.filter(func(p): return p["name"] == "pit_stair")[0]
		ok.call("лестница %d" % n, ("привал" in String(down["label"])) == (n % 3 == 0), down["label"])
	D.floor_n = 1
	D._open(g)
	D._win(g, D.rooms[-1])
	D.down(g)
	ok.call("сразу ниже", D.floor_n == 2 and not D.Halt.on, D.floor_n)
	# ---- один значок
	g.hero.runes = {}
	D.Halt.traits = {}
	D.Halt.skills = []
	D.Halt.Stars.sips = 0
	ok.call("пусто", g.Strip.items(g).is_empty())
	g.hero.runes = {"ot": 2}
	D.Halt.traits = {"zor": 6, "chaq": 1}
	D.Halt.skills = D.Halt.SKILLS.keys()
	D.Halt.Stars.sips = 1
	var list: Array = g.Strip.items(g)
	ok.call("всё в списке", list.size() == 4 + D.Halt.SKILLS.size() and list.all(func(q): return String(q["text"]).length() > 5), list.size())
	D.Halt.skills = []
	# ---- кузнец на привале: то, что в руке
	D.leave(g)
	var h = g.hero
	h.coins = 900
	g.smithy.bag = 9
	g.smithy.temper = {}
	h.blade_on = ""
	h.weapon = {"id": "axe", "dur": 9, "max": 25, "src": "test"}
	ok.call("в руке топор", g.runes.held(g) == "axe", g.runes.held(g))
	var talk: Dictionary = D.Strata.talk(g)
	ok.call("берётся за топор", "топор" in String(talk["opts"][0]["t"]), talk["opts"][0]["t"])
	talk = talk["opts"][0]["act"].call()
	ok.call("топор закалён", int(g.smithy.temper.get("axe", 0)) == 1 and not g.smithy.temper.has(g.kit) and g.smithy.edge(g) >= 1, g.smithy.temper)
	var other: Array = talk["opts"].filter(func(q): return q["t"] == "Выбрать другую вещь")
	ok.call("можно и другое", other.size() == 1 and other[0]["act"].call()["opts"].size() >= 2)
	# и в городе: сменил оружие — кузнец говорит о новом
	ok.call("в городе топор", _city(g, "топор"))
	h.weapon = {"id": "mace", "dur": 9, "max": 25, "src": "test"}
	ok.call("в городе булава", _city(g, "булава"))
	return "strip ok=%s bad=%s" % [City.bad.is_empty(), " | ".join(City.bad)]


static func _city(g, word: String) -> bool:
	return load("res://masters.gd").smith(g)["opts"].any(func(q): return word in String(q["t"]).to_lower() and "акалить" in String(q["t"]))


static func _wet(town, at: Vector2) -> bool:
	var t := at / 48.0
	for a in town.def["ariks"]:
		if a[3] > 1 and Rect2(a[0], a[1], a[2], a[3]).has_point(t):
			return not town.def["bridges"].any(func(b): return Rect2(b[0], b[1], b[2], b[3]).has_point(t))
	return false
