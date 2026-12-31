extends RefCounted
# Соседи: стоят на местах, поручений не дают; подарки из старого сохранения остаются. --scn --district=city --only=kin_test
const City := preload("res://tools/city_test.gd")
const TS := 48.0
static var g
static var K


static func _ok(n: String, yes: bool, more = "") -> void:
	City._say(n, yes, more)


static func run(game) -> String:
	g = game
	City.g = g
	City.bad = []
	K = g.Goals.Kin
	City._fresh("craft")
	g.Yard.restore(null)
	g.Way.restore(null)
	g.runes.restore({})
	g.smithy.restore(null)
	g.Vaults.restore(null)
	g.Goals.restore(null)
	g.Talents.restore(null)
	K.restore(null)
	_people()
	_talk()
	_gifts()
	_skills_instead()
	_saved()
	K.restore(null)
	g.Goals.restore(null)
	g.Yard.restore(null)
	g.smithy.restore(null)
	g.runes.restore({})
	g.city_on = false
	g._new_run()
	return "kin ok=%s bad=%s" % [City.bad.is_empty(), str(City.bad)]


static func _find(id: String):
	for e in g.town.people_all:
		if K.who(e) == id and not e.gone:
			return e
	return null


static func _people() -> void:
	for id in K.LIST:
		City._fresh(K.LIST[id]["cell"])
		var e = _find(id)
		_ok("стоит " + id, e != null)
		if e == null:
			continue
		var t: Vector2i = g.lvl.tile_of(e.pos)
		_ok("на полу " + id, g.lvl.is_floor(t.x, t.y) and g._prop_pen(e.pos, 8.0) <= 0.0, e.pos / TS)
		var way: Array = g.town.route(g.hero.pos, e.pos) if g.town.has_method("route") else [1]
		_ok("дорога " + id, not way.is_empty())
		_ok("место " + id, K.home(g, id) == e.pos and e.nm == K.LIST[id]["name"], e.nm)
	_ok("на карте никого без дружбы", K.sights(g).is_empty())


static func _talk() -> void:
	for id in K.LIST:
		City._fresh(K.LIST[id]["cell"])
		var e = _find(id)
		if e == null:
			continue
		g.hero.pos = e.pos + Vector2(0, 40)
		g.Talk.close()
		var near: Dictionary = g.Guide.near(g)
		for M in [g.Masters, K, g.Dwellers]:
			if near.is_empty():
				near = M.near(g)
		_ok("поговорить " + id, not near.is_empty(), e.nm)
		if near.is_empty():
			continue
		near["obj"]["use"].call(g, near["obj"])
		var said: Array = g.Talk.on["opts"].map(func(o): return String(o["t"]))
		_ok("без поручений " + id, not said.any(func(t): return t.begins_with("Чем помочь") or t.begins_with("Отдать: ") or t.begins_with("Напомни")), said)
		_ok("знакомы " + id, K.of(id)["met"])
		g.Talk.close()
	_ok("целей от соседей нет", not g.Goals.left(g).any(func(q): return String(q["id"]).begins_with("kin:")), g.Goals.left(g))


static func _old_friends() -> void:
	K.restore({"temirchi": {"met": true, "step": 3, "n": 0}, "usta": {"met": true, "step": 3, "n": 0}, "lola": {"met": true, "step": 3, "n": 0}, "umid": {"met": true, "step": 3, "n": 0}, "ali": {"met": true, "step": 3, "n": 0}})


# подарки, заработанные раньше, действуют
static func _gifts() -> void:
	K.restore(null)
	City._fresh("craft")
	var loud: float = g._quiet_k()
	var mins: int = g.Yard.Estate.mins(g, "hall")
	_old_friends()
	_ok("друзья на карте", K.sights(g).size() == 5)
	g.smithy.temper["sling"] = 1
	g.smithy.iron = 2
	var sub: String = g.Masters.smith(g)["opts"].map(func(o): return o.get("sub", ""))[0]
	_ok("закалка дешевле", sub.begins_with("90 монет"), sub)
	g.Talk.close()
	_ok("строят быстрее", g.Yard.Estate.mins(g, "hall") * 2 <= mins + 1, [mins, g.Yard.Estate.mins(g, "hall")])
	_ok("тише", g._quiet_k() < loud * 0.85)
	City._fresh("village")
	var n: int = g.pantry.size()
	g._bed_act({"crop": "piyoz", "grow": 9, "dry": 0, "watered": 0, "rot": false})
	_ok("два с грядки", g.pantry.size() == n + 2, g.pantry.size() - n)
	g.hero.max_hp = 6
	g.hero.hp = 2
	g.deep.enter(g)
	g.deep.down(g)
	_ok("амулет", g.hero.hp == 4, g.hero.hp)
	g.deep.leave(g)


# те же подарки теперь навыки в древе, а амулет Али за победу над звездочётом лечит одно сердце
static func _skills_instead() -> void:
	K.restore(null)
	City._fresh("craft")
	var mins: int = g.Yard.Estate.mins(g, "hall")
	g.smithy.temper["sling"] = 1
	g.up["temper"] = 1
	g.up["build"] = 1
	var sub: String = g.Masters.smith(g)["opts"].map(func(o): return o.get("sub", ""))[0]
	_ok("навык: закалка дешевле", sub.begins_with("90 монет"), sub)
	g.Talk.close()
	_ok("навык: строят быстрее", g.Yard.Estate.mins(g, "hall") * 2 <= mins + 1, [mins, g.Yard.Estate.mins(g, "hall")])
	_ok("навыки в древе", ["temper", "build"].all(func(id): return not g.Skills.of(id).is_empty()))
	g.up.erase("temper")
	g.up.erase("build")
	g.Bosses.beaten["observatory"] = "force"
	g.hero.max_hp = 6
	g.hero.hp = 2
	g.deep.enter(g)
	g.deep.down(g)
	_ok("амулет за звездочёта: одно сердце", g.hero.hp == 3, g.hero.hp)
	g.deep.leave(g)
	g.Bosses.beaten.erase("observatory")


static func _saved() -> void:
	_old_friends()
	K.restore(JSON.parse_string(JSON.stringify(K.data())))
	_ok("запомнил", K.LIST.keys().all(func(id): return K.perk(id)))
	K.restore({"temirchi": {"met": 1, "step": 99, "n": "x"}, "чужой": {}, "ali": 5})
	_ok("мусор", K.of("temirchi")["step"] == 3 and K.st.size() == 1, K.st)
	K.restore(null)
	g.foreign = true
	_old_friends()
	_ok("в гостях молчат", K.sights(g).is_empty())
	g.foreign = false
