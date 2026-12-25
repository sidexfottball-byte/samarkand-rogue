extends RefCounted
# Места по сюжету: ворота, дела шагов, драка, расписки, письмо, старые сохранения. --scn --district=city --only=road_test
const City := preload("res://tools/city_test.gd")
const TS := 48.0
static var g
static var R


static func _ok(n: String, yes: bool, more = "") -> void:
	City._say(n, yes, more)


static func _go(step: int) -> void:
	R.whole = false
	R.step = step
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
	g.story["letters"] = []
	_go(1)
	_gates()
	_pages()
	_one()
	_two()
	_rest()
	_saved()
	g.story = story
	R.restore(g, null)
	for m in [g.Goals, g.Goals.Kin, g.Yard, g.Works, g.Way, g.Vaults, g.Bosses, g.Supply, g.Sneaks]:
		m.restore(null)
	g.smithy.restore({})
	g.hero.letters = []
	g.city_on = false
	g._new_run()
	return "road ok=%s bad=%s" % [City.bad.is_empty(), str(City.bad)]


static func _gates() -> void:
	var all := []
	for s in R.STEPS:
		all.append_array(s["cells"])
	_ok("все места в шагах", all.size() == 16 and all.all(func(id): return not g.town.cell_of(id).is_empty()), all)
	var gates: Array = g.town.props_all.filter(func(p): return p["name"] == "road_gate")
	_ok("ворота есть", gates.size() >= 30 and not gates.any(func(p): return p["place"] in ["home", "bazaar"]), gates.size())
	for c in g.town.cells:
		var id: String = c["id"]
		_ok("закрыто " + id, (R.shut_at(g, c["start"] * TS) == "") == (id in ["home", "bazaar"]))
	# по улицам можно дойти до Базара и до каждых ворот, не заходя в закрытое
	var from: Vector2 = g.town.start_pos * TS
	var seen := {}
	var line: Array = [g.lvl.tile_of(from)]
	seen[line[0]] = true
	var i := 0
	while i < line.size():
		var t: Vector2i = line[i]
		i += 1
		for d: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var q: Vector2i = t + d
			if not seen.has(q) and g.lvl.is_floor(q.x, q.y) and R.shut_at(g, (Vector2(q) + Vector2(0.5, 0.5)) * TS) == "":
				seen[q] = true
				line.append(q)
	_ok("до Базара дойти", seen.has(g.lvl.tile_of(g.town.cell_of("bazaar")["start"] * TS)))
	for p in gates:
		var t: Vector2i = g.lvl.tile_of(p["pos"] + Vector2(p["side"]) * 90.0 - (Vector2(0, float(p["wide"]) * 0.5) if p["side"].x != 0 else Vector2.ZERO))
		_ok("к воротам не подойти", seen.has(t), [p["place"], p["side"], t])
	# вор идёт в ворота: не пускают, но вдоль них ходить можно
	var p: Dictionary = gates.filter(func(q): return q["place"] == "mahalla")[0]
	var mid: Vector2 = p["pos"] - (Vector2(0, float(p["wide"]) * 0.5) if p["side"].x != 0 else Vector2.ZERO)
	g.hero.pos = mid + Vector2(p["side"]) * 120.0
	R._city = null
	R._hold(g)
	for k in 80:
		g.hero.pos = g._slide(g.hero.pos, -Vector2(p["side"]) * 4.0, 14.0)
		R._hold(g)
	_ok("не пустили", R.shut_at(g, g.hero.pos) == "" and g.hero.pos.distance_to(mid) < 100.0, g.hero.pos.distance_to(mid))
	# выскочил из темницы: внутри закрытого, выйти дают, назад нет
	R._city = null
	g.hero.pos = g.town.cell_of("koksaray")["start"] * TS
	R._hold(g)
	var at: Vector2 = g.hero.pos
	g.hero.pos += Vector2(3, 0)
	R._hold(g)
	_ok("изнутри выпускают", g.hero.pos == at + Vector2(3, 0))
	g.pause.open_map(g)
	g.pause.open = ""
	var texts: Array = R.STEPS.map(func(s): return s["do"]).reduce(func(a, b): return a + b, [])
	_ok("у каждого дела слова", texts.all(func(id): return R.TEXT.has(id)))
	_ok("почему нельзя", "лаз" in R.why(g, "mahalla") and "шаг 6" in R.about(g, "palace"), R.about(g, "palace"))


static func _pages() -> void:
	for id in R.PAGES:
		var list: Array = g.town.cell_of(id)["props"].filter(func(p): return p["kind"] == "letter")
		_ok("письмо " + id, list.size() == 1)
		if list.size() == 1:
			var t: Vector2i = g.lvl.tile_of(list[0]["pos"])
			_ok("письмо на полу " + id, g.lvl.is_floor(t.x, t.y) and g._prop_pen(list[0]["pos"], 6.0) <= 0.0, list[0]["pos"] / TS)
		_ok("слова письма " + id, g.STORY_SCENES.has("letter_" + id))


static func _one() -> void:
	_ok("цель первого шага", g.Goals.now(g)["id"] == "road:vault:bazaar", g.Goals.now(g))
	for q in g.Goals.left(g):
		_ok("цель в открытом месте", R.shut_at(g, g.Goals.spot(g, q)) == "", q)
	var at: Vector2 = R.spot(g, "brawl")
	var t: Vector2i = g.lvl.tile_of(at)
	_ok("место драки", g.lvl.is_floor(t.x, t.y) and g._prop_pen(at, 14.0) <= 0.0, at / TS)
	g.hero.pos = at + Vector2(300, 0)
	R._city = null
	R._brawl(g)
	_ok("разбойники вышли", R._thugs.size() == 3 and R._thugs.all(func(e): return e.gang and not g._blocked(e.pos, 10.0)))
	for e in R._thugs:
		e.dead = true
	R._brawl(g)
	_ok("драка засчитана", R.did.has("brawl"))
	g.story["letters"] = ["bazaar"]
	g.Vaults.got = {"bazaar": true}
	var c: int = g.hero.coins
	R.tick(g, 0.1)
	_ok("второй шаг", R.step == 2 and g.hero.coins == c + 60 and R.open(g, "mahalla") and not R.open(g, "palace"))
	var gone: Array = g.town.props_all.filter(func(p): return p["name"] == "road_gate" and p["place"] == "mahalla")
	_ok("ворота махалли сняты", R.shut_at(g, g.town.cell_of("mahalla")["start"] * TS) == "" and not gone.is_empty())


static func _two() -> void:
	_go(2)
	_ok("расписки ждут кражи", not "debts" in R.left(g) and R.near(g).is_empty())
	g.story["letters"].append("mahalla")
	_ok("теперь расписки", "debts" in R.left(g))
	for k in R.DEBTS:
		var e = R._debtor(g, 1e9)
		_ok("сосед %d" % k, e != null)
		if e == null:
			return
		g.enemies = g.town.people_all
		g.hero.pos = e.pos + Vector2(30, 0)
		var o: Dictionary = R.near(g)
		_ok("отдать %d" % k, not o.is_empty())
		if not o.is_empty():
			o["obj"]["use"].call(g, null)
	_ok("все четыре", R.given == 4 and R.near(g).is_empty() and R.treat(g), R.given)
	var s: Dictionary = g.Masters.smith(g)
	var free: Array = s["opts"].filter(func(q): return "даром" in q["t"])
	_ok("закалка даром", free.size() == 1 and not free[0].has("off"))
	free[0]["act"].call()
	_ok("клинок", R.done(g, "blade") and not R.treat(g))
	R.tick(g, 0.1)
	_ok("третий шаг", R.step == 3)


static func _rest() -> void:
	_go(3)
	g.Way.been = true
	g.Bosses.beaten = {"slums": "force", "registan": "force"}
	R.tick(g, 0.1)
	_ok("четвёртый шаг", R.step == 4 and g.Goals.now(g)["id"] == "road:loot:caravan", g.Goals.now(g))
	g.Sneaks.got["feast"] = g.day_n
	for id in ["caravan", "village"]:
		_ok("касса " + id, g.town.cell_of(id)["props"].any(func(p): return p["kind"] == "keychest"))
		g._trophy(id)
	g.Bosses.beaten["bazaar"] = "force"
	R.tick(g, 0.1)
	_ok("пятый шаг", R.step == 5)
	_ok("дворец закрыт", not g._story_cond("palace") and not g._story_cond("letter_whole"))
	g.story["letters"].append_array(["shahizinda", "gur", "bibi", "observatory"])
	g.Bosses.beaten["observatory"] = "force"
	R.tick(g, 0.1)
	_ok("дворец открыт", R.step == 6 and R.open(g, "palace") and g._story_cond("letter_whole") and g.Goals.now(g)["id"] == "road:boss:palace")


static func _saved() -> void:
	var d = JSON.parse_string(JSON.stringify(R.data()))
	R.restore(g, d)
	_ok("сохранилось", not R.whole and R.step == 6 and R.given == 4 and R.did.has("brawl"))
	R.restore(g, {"step": "x", "did": 5, "given": [], "free": false})
	_ok("мусор", R.step == 1 and R.given == 0)
	R.restore(g, null, false)
	_ok("старое сохранение", R.whole)
