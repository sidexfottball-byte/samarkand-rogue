extends RefCounted
# Места по сюжету: ворота, боссы по порядку, кладбище после отца, старые сохранения. --scn --district=city --only=road_test
const City := preload("res://tools/city_test.gd")
const TS := 48.0
static var g
static var R


static func _ok(n: String, yes: bool, more = "") -> void:
	City._say(n, yes, more)


static func _fresh() -> void:
	R.whole = false
	R.step = 1
	R.kept = []
	City._fresh("home")


static func run(game) -> String:
	g = game
	City.g = g
	City.bad = []
	R = g.Road
	g.save_path = "user://road_test.json"
	for m in [g.Goals, g.Goals.Kin, g.Yard, g.Works, g.Way, g.Vaults, g.Bosses, g.Supply, g.Sneaks]:
		m.restore(null)
	g.smithy.restore({})
	var story: Dictionary = g.story.duplicate(true)
	_ok("в проверках город открыт", not R.active(g))
	R.restore(g, null, true)
	_ok("в проверках открыт и при загрузке", R.whole)
	g.story = {"seen": ["prologue"], "letters": [], "fence": "spare", "friend": true, "keys": false, "ending": "", "scenes": [], "beast": false}
	_fresh()
	_gates()
	_paths()
	_walk()
	_palace()
	_saved()
	g.story = story
	R.restore(g, null)
	for m in [g.Goals, g.Goals.Kin, g.Yard, g.Works, g.Way, g.Vaults, g.Bosses, g.Supply, g.Sneaks]:
		m.restore(null)
	g.smithy.restore({})
	g.city_on = false
	g._new_run()
	return "road ok=%s bad=%s" % [City.bad.is_empty(), str(City.bad)]


static func _gates() -> void:
	var all := ["oldgrave"]
	for s in R.STEPS:
		all.append_array(s["cells"])
	_ok("все места в шагах", all.size() == 16 and all.all(func(id): return not g.town.cell_of(id).is_empty()), all)
	var gates: Array = g.town.props_all.filter(func(p): return p["name"] == "road_gate")
	_ok("ворота есть", gates.size() >= 30 and not gates.any(func(p): return p["place"] in ["home", "bazaar"]), gates.size())
	for c in g.town.cells:
		var id: String = c["id"]
		_ok("закрыто " + id, (R.shut_at(g, c["start"] * TS) == "") == (id in ["home", "bazaar"]))
	for p in gates:
		var id: String = p["place"]
		_ok("слова у ворот " + id, R.why(g, id) != "" and R.about(g, id) != "", R.why(g, id))
	# вор идёт в ворота: не пускают
	var p: Dictionary = gates.filter(func(q): return q["place"] == "mahalla")[0]
	var mid: Vector2 = p["pos"] - (Vector2(0, float(p["wide"]) * 0.5) if p["side"].x != 0 else Vector2.ZERO)
	g.hero.pos = mid + Vector2(p["side"]) * 120.0
	R._city = null
	R._hold(g)
	for k in 80:
		g.hero.pos = g._slide(g.hero.pos, -Vector2(p["side"]) * 4.0, 14.0)
		R._hold(g)
	_ok("не пустили", R.shut_at(g, g.hero.pos) == "" and g.hero.pos.distance_to(mid) < 100.0, g.hero.pos.distance_to(mid))


# пешком от дома, не заходя в закрытые кварталы: что достижимо
static func _flood() -> Dictionary:
	var from: Vector2i = g.lvl.tile_of(g.town.cell_of("home")["start"] * TS)
	var seen := {from: true}
	var todo: Array[Vector2i] = [from]
	while not todo.is_empty():
		var t: Vector2i = todo.pop_back()
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n: Vector2i = t + d
			if not seen.has(n) and g.lvl.is_floor(n.x, n.y) and R.shut_at(g, (Vector2(n) + Vector2(0.5, 0.5)) * TS) == "":
				seen[n] = true
				todo.append(n)
	return seen


static func _near(seen: Dictionary, at: Vector2) -> bool:
	if at == Vector2.INF:
		return false
	var t: Vector2i = g.lvl.tile_of(at)
	for y in range(-2, 4):
		for x in range(-2, 3):
			if seen.has(t + Vector2i(x, y)):
				return true
	return false


# на каждом шаге: босс и все открытые побочки достижимы, ни одного тупика
static func _paths() -> void:
	var side := {"lavka": [g.Lavka, "bazaar"], "kuznya": [null, "craft"], "karvon": [g.Karvon, "caravan"], "kishlak": [g.Kishlak, "village"], "mahalla": [g.Mahalla, "mahalla"], "gilam": [g.Gilam, "rich"], "mozaika": [g.Mozaika, "bibi"], "kitob": [g.Kitob, "gur"], "zinda": [g.Zinda, "shahizinda"]}
	var done := ["", "bazaar", "slums", "registan", "observatory"]
	g.Bosses.restore(null)
	R.step = 1
	g.Tale.force = true
	var shown := {}
	for i in done.size():
		if done[i] != "":
			g.Bosses.beaten[done[i]] = "force"
			R.tick(g, 0.1)
		var seen := _flood()
		var q: Dictionary = g.Goals.now(g)
		_ok("пешком к боссу %d" % (i + 1), _near(seen, g.Goals.spot(g, q)), [q, g.Goals.spot(g, q) / TS, seen.size()])
		for id in side:
			var cell: String = side[id][1]
			var M = side[id][0] if side[id][0] != null else g.Kuznya
			if i >= 1 and id == "lavka":
				g.story["scenes"] = ["lavka"]      # Салим показал лавку: тополя в кишлаке
			if not (M.waiting(g) or (id != "gilam" and M.has_method("active") and M.active(g))):
				continue
			_ok("побочка %s в открытом квартале, шаг %d" % [id, i + 1], R.open(g, cell), cell)
			var at: Vector2 = side[id][0].spot(g) if side[id][0] != null else g.town.people_all.filter(func(e): return g.Goals.Kin.who(e) == "temirchi")[0].pos
			_ok("пешком к побочке %s, шаг %d" % [id, i + 1], _near(seen, at), at / TS)
			if not shown.has(id):
				shown[id] = i + 1
		for cell in ["bazaar"] + (["craft", "village"] if i >= 1 else []):
			_ok("пешком в %s, шаг %d" % [cell, i + 1], _near(seen, g.town.cell_of(cell)["start"] * TS), cell)
	g.story["ending"] = "road"
	R.tick(g, 0.1)
	var all := _flood()
	_ok("после отца к Нигоре", _near(all, g.Goals.spot(g, g.Goals.now(g))), g.Goals.now(g))
	_ok("после отца кладбище пешком", _near(all, g.town.cell_of("oldgrave")["start"] * TS))
	_ok("все девять побочек можно начать", shown.size() == 9, shown)
	print("SIDE ", shown)
	g.Tale.force = false
	g.story["scenes"] = []
	g.story["ending"] = ""
	g.Bosses.restore(null)
	R.step = 1


static func _walk() -> void:
	var opened := {"bazaar": ["home", "bazaar"], "slums": ["slums", "mahalla", "craft", "village"], "registan": ["registan", "caravan", "rich"], "observatory": ["observatory", "gur", "bibi", "shahizinda", "koksaray"], "palace": ["palace"]}
	var n := 1
	for boss in opened:
		for id in opened[boss]:
			_ok("открыто %s: %s" % [boss, id], R.open(g, id))
		var q: Dictionary = g.Goals.now(g)
		_ok("строка под часами " + boss, q.get("id", "") == "road:boss:" + boss, q)
		_ok("кладбище закрыто " + boss, not R.open(g, "oldgrave"))
		if boss == "palace":
			break
		g.Bosses.beaten[boss] = "force"
		var c: int = g.hero.coins
		R.tick(g, 0.1)
		n += 1
		_ok("шаг %d" % n, R.step == n and g.hero.coins > c, [R.step, g.hero.coins - c])
	g.story["ending"] = "road"
	R.tick(g, 0.1)
	_ok("после отца открыто кладбище", R.open(g, "oldgrave") and R.shut_at(g, g.town.cell_of("oldgrave")["start"] * TS) == "")
	g.story["ending"] = ""
	g.Bosses.restore(null)


# стрелка на дворец всегда ведёт на пол, а не в угол квартала, где двери нет
static func _palace() -> void:
	g.Bosses.restore(null)
	for boss in ["bazaar", "slums", "registan", "observatory"]:
		g.Bosses.beaten[boss] = "force"
	R.tick(g, 0.1)
	g.story["ending"] = ""
	g.Tale.force = true
	var seen := _flood()
	var states := [["home", [], []], ["yard", ["palace"], []], ["yard", ["palace"], ["palace", "tray"]], ["emir", ["palace"], ["palace", "tray", "lamps", "chamber"]]]
	for s in states:
		g.story["seen"] = ["prologue"] + s[1]
		g.story["scenes"] = s[2].duplicate()
		var at: Vector2 = R.spot(g, "boss:palace")
		_ok("дворец %s: ведёт куда надо" % s[0], R.palace(g) == s[0] and g.lvl.is_floor(g.lvl.tile_of(at).x, g.lvl.tile_of(at).y) and _near(seen, at), [R.palace(g), at / TS])
	g.Tale.force = false
	g.story["seen"] = ["prologue"]
	g.story["scenes"] = []
	g.Bosses.restore(null)
	R.step = 1


static func _saved() -> void:
	# новая запись
	_fresh()
	g.Bosses.beaten = {"bazaar": "force"}
	R.tick(g, 0.1)
	var d = JSON.parse_string(JSON.stringify(R.data()))
	R.restore(g, d)
	_ok("сохранилось", not R.whole and R.step == 2 and R.open(g, "slums") and not R.open(g, "registan"))
	# прежняя дорога: что было открыто, то и открыто, хоть по новым боссам рано
	g.Bosses.restore(null)
	for old in range(1, 7):
		R.restore(g, {"free": false, "step": old, "did": {"brawl": true}, "given": 4})
		var was: Array = []
		for k in old:
			was.append_array(R.OLD[k])
		_ok("старое %d" % old, was.all(func(id): return R.open(g, id)) and R.given == 4, [old, was.filter(func(id): return not R.open(g, id))])
		_ok("старое %d: цель по сюжету" % old, g.Goals.now(g).get("id", "") == "road:boss:bazaar", g.Goals.now(g))
		R.tick(g, 0.1)
		_ok("старое %d: без лишней платы" % old, R.step == 1, R.step)
	# старое с побитыми боссами не по новому порядку
	R.restore(g, {"free": false, "step": 4})
	g.Bosses.beaten = {"slums": "force", "registan": "force"}
	_ok("сперва меняла", g.Goals.now(g).get("id", "") == "road:boss:bazaar" and R.open(g, "bazaar"))
	g.Bosses.beaten["bazaar"] = "force"
	R.step = 0
	R.tick(g, 0.1)
	_ok("потом сразу обсерватория", g.Goals.now(g).get("id", "") == "road:boss:observatory" and R.open(g, "observatory"), g.Goals.now(g))
	g.Bosses.restore(null)
	R.restore(g, {"step": "x", "given": [], "free": false, "v": 2, "kept": 5})
	_ok("мусор", R.step == 1 and R.given == 0 and R.kept.is_empty())
	R.restore(g, null, false)
	_ok("старое сохранение без дороги", R.whole)
