extends RefCounted
# Очки талантов: --scn --district=city --only=talents_test
const City := preload("res://tools/city_test.gd")
static var g


static func _ok(n: String, yes: bool, more = "") -> void:
	City._say(n, yes, more)


static func run(game) -> String:
	g = game
	City.g = g
	City.bad = []
	City._fresh("gur")
	g.Skills.restore({"level": 500})      # очки тут только за цели и ярусы
	var keep := [g.up, g.clothes_own, g.worn, g.smithy.iron, g.smithy.temper, g.bank, g.kits_own, g.kit]
	_earn()
	_self()
	_forge()
	_save()
	g.up = keep[0]
	g.clothes_own = keep[1]
	g.worn = keep[2]
	g.smithy.iron = keep[3]
	g.smithy.temper = keep[4]
	g.bank = keep[5]
	g.kits_own = keep[6]
	g.kit = keep[7]
	for q in [g.Goals, g.Bosses, g.Way, g.Talents]:
		q.restore(null)
	g.mode = "play"
	g.city_on = false
	g._new_run()
	return "talents ok=%s bad=%s" % [City.bad.is_empty(), str(City.bad)]


static func _earn() -> void:
	var T = g.Talents
	for q in [g.Goals, g.Bosses, g.Way, T]:
		q.restore(null)
	T.tick(g)
	_ok("пусто", T.points == 0, T.points)
	g.Goals.tick(g)
	g.Goals.paid = ["vault:bazaar"]
	T.tick(g)
	T.tick(g)
	_ok("цель раз", T.points == 1, T.points)
	g.Bosses.beaten = {"bazaar": "force"}
	T.tick(g)
	_ok("босс", T.points == 4, T.points)      # два за босса и один за само дело
	g.deep.enter(g)
	T.tick(g)
	_ok("ярус 1", T.points == 6 and T.deepest == 1, T.points)      # ярус и дело «спустись»
	g.deep.down(g)
	T.tick(g)
	g.deep.fail(g)
	T.tick(g)
	_ok("погиб внизу, таланты целы", T.points == 7 and T.deepest == 2, T.points)
	g.deep.enter(g)
	T.tick(g)
	_ok("тот же ярус второй раз не платит", T.points == 7, T.points)
	g.deep.leave(g)


static func _self() -> void:
	var T = g.Talents
	g.up = {}
	g.bank = 500
	T.points = 0
	_ok("нет очков", not g._buy("speed") and g._up("speed") == 0)
	T.points = 3
	_ok("скорость", g._buy("speed") and g._buy("speed") and not g._buy("speed") and g._up("speed") == 2 and T.points == 0 and g.bank == 500, [g.up, T.points, g.bank])
	T.points = 99
	for u in g.UPGRADES:
		while g._buy(u["id"]):
			pass
		_ok("до конца " + u["id"], g._up(u["id"]) == u["costs"].size())
		_ok("значок " + u["id"], g.Pix.tex("ic_" + u["id"]).get_width() > 4)


static func _hit(r: Dictionary) -> void:
	var S = g.smithy
	S.work = {}
	if S.start(g, r):
		for k in S.HITS:
			S.strike(g, true)


static func _forge() -> void:
	var T = g.Talents
	g.up = {}
	var S = g.smithy
	var h = g.hero
	g.clothes_own = ["leather", "lamellar"]
	g.worn = {"body": "lamellar", "head": ""}
	S.temper = {}
	S.iron = 50
	T.points = 0
	var find := func(id: String): return S.todo(g).filter(func(r): return r["id"] == id and r.has("stars"))[0]
	_hit(find.call("lamellar"))
	_ok("без очков не крепим", T.lv("lamellar") == 0 and S.iron == 50)
	T.points = 5
	_ok("сперва то, что при воре", S.todo(g)[0].has("stars") and S.todo(g).slice(0, 2).any(func(r): return r["id"] == "lamellar"), S.todo(g)[0])
	var was: float = g.Suits.plate(g)
	_hit(find.call("lamellar"))
	_ok("крепче", T.lv("lamellar") == 1 and T.points == 4 and S.iron == 48 and g.Suits.plate(g) < was, [T.armor, T.points, S.iron])
	h.armor_cd = 0.0
	h.inv_t = 0.0
	var hp: int = h.hp
	g._hurt_hero(1, h.pos + Vector2(30, 0), false)
	_ok("держит удар", h.hp == hp and is_equal_approx(h.armor_cd, 18.0 * 0.85), [h.hp, h.armor_cd])
	g.worn["body"] = "leather"
	_ok("кожа сама не держит", g.Suits.plate(g) == 0.0)
	_hit(find.call("leather"))
	_ok("кожа с пластинами держит", g.Suits.plate(g) == T.BARE[0], g.Suits.plate(g))
	var w: String = g.runes.held(g)
	if w == "" or w == "fist":
		w = S.own(g)[0]
	_hit(find.call(w))
	_ok("оружие", int(S.temper.get(w, 0)) == 1 and T.points == 2, [w, S.temper, T.points])
	S.work = {}
	h.armor_cd = 0.0


static func _save() -> void:
	var T = g.Talents
	T.points = 7
	T.deepest = 4
	T.armor = {"mail": 2}
	var d = JSON.parse_string(JSON.stringify(T.data()))
	T.restore(d)
	_ok("сохранилось", T.points == 7 and T.deepest == 4 and T.armor == {"mail": 2} and T.got.has("b:bazaar"), T.data())
	T.restore({"points": "x", "got": 5, "armor": {"mail": [], "heavy": 99}, "deepest": null, "spent": "да"})
	_ok("мусор", T.points == 0 and T.armor == {"heavy": 3} and not T.spent, T.data())
	# старое сохранение: за прежние победы очки сразу, второй раз нет
	T.restore(null)
	g.Goals.restore({"paid": ["deep"]})
	g.Way.been = true
	g.Bosses.beaten = {"bazaar": "trick"}
	_ok("за старое", T.settle(g) == 1 + 1 + 2 + 1 + T.GOAL * (1 if g.Goals.done(g, "rune") else 0), T.data())
	var n: int = T.points
	g.Goals.tick(g)
	T.tick(g)
	_ok("не дважды", T.points == n, [n, T.points])
	_ok("слова", [1, 2, 5, 11, 21, 22].map(func(k): return T.word(k)) == ["талант", "таланта", "талантов", "талантов", "талант", "таланта"])
