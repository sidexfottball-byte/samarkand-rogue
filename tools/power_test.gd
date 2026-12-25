extends RefCounted
# Страница «Сила»: шаги, стрелка, напоминание. --scn --district=city --only=power_test
const City := preload("res://tools/city_test.gd")
static var g
static var P


static func _ok(n: String, yes: bool, more = "") -> void:
	City._say(n, yes, more)


static func run(game) -> String:
	g = game
	City.g = g
	City.bad = []
	P = g.Power
	g.save_path = "user://power_test.json"
	for m in [g.Goals, g.Goals.Kin, P, g.Talents]:
		m.restore(null)
	g.smithy.restore({})
	g.runes.restore(null)
	City._fresh("home")
	g.bank = 0
	g.hero.coins = 0
	g.smithy.bag = 0
	for id in P.IDS:
		var s: Array = P.steps(g, id)
		_ok("шаги " + id, s.size() >= 2 and s.all(func(q): return q[0].length() > 5 and q[0].length() < 110) and not s[-1][1], s)
		_ok("место " + id, P.spot(g, id) != Vector2.INF)
	_ok("с пустыми руками рано", not P.ready(g, "blade") and not P.ready(g, "self") and not P.ready(g, "bag"))
	# железо и монеты есть: можно закалить, напоминание одно
	g.hero.coins = 500
	g.smithy.iron = 9
	_ok("закалить можно", P.ready(g, "blade"))
	g.wanted = false
	g.msgs = []
	P._t = 9.0
	P.told = {}
	var tut = g.tutor.current(g)
	if tut != "":
		g.tutor.finish(g)
	P.tick(g, 0.1)
	_ok("сказали", P.told.has("blade") and not g.msgs.is_empty(), [P.told, tut])
	g.msgs = []
	P.told = {"blade": 0, "bag": 0, "armor": 0, "self": 0, "rune_arm": 0, "rune_body": 0}
	P._t = 9.0
	P.tick(g, 0.1)
	_ok("второй раз молчим", g.msgs.is_empty())
	var w: String = P.arm(g)
	g.smithy.temper[w] = 3
	_ok("потолок", P.full(g, "blade") and not P.ready(g, "blade"))
	g.runes.bag = {"ot": 1}
	_ok("руна в оружие", P.ready(g, "rune_arm"), P.steps(g, "rune_arm"))
	g.smithy.temper.erase(w)
	_ok("нет места: к кузнецу", P.goal(g, "rune_arm")[0] == "craft" or g.runes.wild(g, w))
	g.Talents.points = 1
	_ok("умение", P.ready(g, "self"))
	# стрелка с карты
	g.pause.open_map(g)
	P._key(KEY_R)
	P.on = true
	P.sel = 0
	g.smithy.temper = {}
	g.inp["interact"] = true
	var did: String = P.input(g, Vector2.ZERO, false)
	g.inp["interact"] = false
	_ok("стрелка", did == "go" and g.Way.pin.get("key", "") == "own:blade" and not P.on, did)
	g.pause.open = ""
	# закрытое место
	g.Road.whole = false
	g.Road.step = 1
	_ok("закрыто", P.shut(g, "blade") and not P.ready(g, "blade") and not P.shut(g, "bag"))
	g.Road.whole = true
	var d = JSON.parse_string(JSON.stringify(P.data()))
	P.restore(d)
	_ok("сохранилось", P.told.has("blade"))
	P.restore({"blade": "x", "q": 1})
	_ok("мусор", P.told.is_empty())
	for m in [g.Goals, g.Goals.Kin, P, g.Talents]:
		m.restore(null)
	g.smithy.restore({})
	g.runes.restore(null)
	return "power ok=%s bad=%s" % [City.bad.is_empty(), City.bad]
