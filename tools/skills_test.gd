extends RefCounted
# Древо навыков и опыт: --scn --district=city --only=skills_test
const City := preload("res://tools/city_test.gd")
static var g


static func _ok(n: String, yes: bool, more = "") -> void:
	City._say(n, yes, more)


static func _clean() -> void:
	g.up = {}
	g.Skills.restore({"xp": 0, "level": 1})
	g.Talents.points = 0


static func _tree() -> void:
	var S = g.Skills
	_clean()
	var ids: Array = S.LIST.map(func(u): return u["id"])
	var spots := {}
	for i in ids.size():
		var u: Dictionary = S.LIST[i]
		_ok("растёт из того, что выше: " + u["id"], u["need"] == "" or ids.find(u["need"]) >= 0 and ids.find(u["need"]) < i and S.of(u["need"])["br"] == u["br"] and S.of(u["need"])["at"].y < u["at"].y)
		spots[[u["br"], u["at"]]] = true
		_ok("в рамке: " + u["id"], S.BOX.encloses(S.box(u)) and S.at(S.spot(u)) == u["id"])
		_ok("значок: " + u["id"], g.Pix.tex("ic_" + u["id"]).get_width() > 4)
	_ok("26 навыков (с подарками соседей), не друг на друге", ids.size() == 26 and spots.size() == 26 and range(3).all(func(b): return S.LIST.filter(func(u): return u["br"] == b).size() == [9, 9, 8][b]))
	g.Talents.points = 50
	_ok("верхний закрыт", not S.learn(g, "bag") and not g._buy("bag") and g._up_cost("bag") < 0 and g.Talents.points == 50, S.why(g, "bag"))
	for id in ["quiet", "fingers", "purse", "bag"]:
		_ok("по порядку: " + id, S.learn(g, id) and g._up(id) == 1)
	g.up = {"bag": 1}
	_ok("взятое раньше не закрывается", S.open(g, "bag") and S.learn(g, "bag"))
	g.Talents.points = 0
	_ok("без очков нельзя", not S.learn(g, "hp") and S.why(g, "hp").begins_with("Нужно 1 талант"), S.why(g, "hp"))


static func _xp() -> void:
	var S = g.Skills
	_clean()
	g.stat["kills"] = 0
	S.tick(g, 0.1)
	g.stat["kills"] += 2
	g.stat["pickpocket"] += 1
	S.tick(g, 0.1)
	_ok("опыт за бой и кражу", S.xp == 2 * S.PAY["kills"] + S.PAY["pickpocket"], S.xp)
	S.tick(g, 0.1)
	_ok("один раз", S.xp == 28, S.xp)
	g.stat["kills"] = 0                # новая вылазка: счётчики с нуля
	S.tick(g, 0.1)
	_ok("новая вылазка не платит и не отнимает", S.xp == 28, S.xp)
	S.add(g, S.cost(1))
	_ok("уровень и талант", S.level == 2 and g.Talents.points == 1 and S.xp == 28, [S.level, S.xp])
	S.add(g, S.cost(2) + S.cost(3))
	_ok("сразу два", S.level == 4 and g.Talents.points == 3)
	var d = JSON.parse_string(JSON.stringify(S.data()))
	S.restore(null)
	S.restore(d)
	_ok("сохранение", S.level == 4 and S.xp == 28)
	S.restore(null, {"hp": 2.0, "quiet": 1})
	_ok("старая игра: уровень за взятые навыки", S.level == 4 and S.xp == 0)


static func _work() -> void:
	var S = g.Skills
	var h = g.hero
	_clean()
	var room: int = g.pause.room(g)
	var cost: float = g.Ward.cost(g)
	var crate: float = g.Steed.pace(g, "horse")
	g.up = {"bag": 2, "guard": 2, "rider": 2, "purse": 2, "plate": 2, "thirst": 2, "stand": 1, "just": 2, "slip": 2}
	_ok("сумка больше", g.pause.room(g) == room + 6)
	_ok("блок легче", is_equal_approx(g.Ward.cost(g), cost * 0.6), g.Ward.cost(g))
	_ok("верхом быстрее", is_equal_approx(g.Steed.pace(g, "horse"), crate * 1.2))
	var edge: int = g.smithy.edge(g)
	g.up["force"] = 1
	_ok("удар сильнее", g.smithy.edge(g) == edge + 1)
	_ok("монет больше", S.coins(g, 100) == 130)
	_ok("броня чаще", g.Talents.plate("lamellar", 10.0) > 0.0 and is_equal_approx(g.Suits.plate(g), g.Talents.plate(g.Suits.on(g), g.Suits.KINDS[g.Suits.on(g)].get("plate", 0.0)) * 0.76) if g.Suits.on(g) != "" else true)
	h.max_hp = 5
	h.hp = 3
	S._foes = 0
	S._spree(g, 8)
	_ok("кураж лечит", h.hp == 4, h.hp)
	g.god = false
	h.hp = 1
	h.inv_t = 0.0
	g._hurt_hero(1, h.pos + Vector2(40, 0), false)
	_ok("рано помирать", h.hp == 1 and not h.dead and h.inv_t > 1.0, [h.hp, h.dead])
	h.inv_t = 0.0
	h.hp = 3
	g._hurt_hero(1, h.pos + Vector2(40, 0), false)
	_ok("скользкий: дольше не достать", h.hp == 2 and h.inv_t > 1.2, h.inv_t)
	h.hp = 5
	g.up = {}


static func _window() -> void:
	var S = g.Skills
	_clean()
	g.Talents.points = 1
	var o: Dictionary = g.den.master(g, Vector2(100, 100))
	_ok("у стола древо, а не ПКМ", o["kind"] == "upgrade" and not o.has("alt") and o["verb"] == "древо навыков", o)
	o["act"].call()
	_ok("окно открыто", g.pause.open == "tree")
	_ok("щёлкнул по навыку", S.frame(g, S.spot(S.of("hp")), true, 0.02) and g._up("hp") == 1 and g.Talents.points == 0)
	_ok("щёлкнул по закрытому", S.frame(g, S.spot(S.of("bag")), true, 0.02) and g._up("bag") == 0 and S.note.begins_with("Сначала"), S.note)
	_ok("щёлкнул мимо окна: закрыть", not S.frame(g, Vector2(4, 4), true, 0.02))
	g.pause.open = ""


static func run(game) -> String:
	g = game
	City.g = g
	City.bad = []
	City._fresh("registan")
	for e in g.enemies:
		e.straw = true
		e.stun = 99.0
	_tree()
	_xp()
	_work()
	_window()
	_clean()
	g.city_on = false
	g._new_run()
	return "skills ok=%s bad=%s" % [City.bad.is_empty(), str(City.bad)]
