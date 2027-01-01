extends RefCounted
# К боссу только со своей экипировкой: --scn --district=city --only=gear_path_test
const City := preload("res://tools/city_test.gd")
static var g
static var B
static var G


static func _ok(n: String, yes: bool, more = "") -> void:
	City._say(n, yes, more)


static func _own(id: String) -> Dictionary:
	return {"k": "weapon", "id": id, "dur": 20, "max": 20, "src": "craft:1"}


static func _close() -> void:
	if g.Talk.on != null:
		g.Talk.close()


static func _out() -> void:
	_close()
	if g.houses.on:
		g.houses.leave(g, g.houses.home["at"], true)
	B.F = {}


# постучаться: true — пустили
static func _try(key: String) -> bool:
	_out()
	G.told = -99.0
	B.go(g, key, g.hero.pos)
	return B.on(g)


static func run(game) -> String:
	g = game
	City.g = g
	City.bad = []
	B = g.Bosses
	G = g.Gear
	g.save_path = "user://gear_path_test.json"
	B.restore(null)
	var story: Dictionary = g.story.duplicate(true)
	City._fresh("home")
	g.story.erase("gear")
	g.story.erase("arm_best")
	g.kits_own = ["sling"]
	g.kit = "sling"
	g.hero.weapon = null
	g.hero.inv = []
	g.smithy.temper = {}
	g.clothes_own = []
	_ok("старой игре вход свободен", G.lacks(g, "slums").is_empty())

	G.force = true
	# все четыре мастера стоят в своих кварталах
	var where := {}
	for c in g.town.cells:
		for q in c.get("props", []):
			if q["name"] == "gear_master":
				where[q["piece"]] = [c["id"], q]
	_ok("мастера в городе", where.size() == 4 and G.PIECES.keys().all(func(id): return where.has(id) and where[id][0] == G.PIECES[id]["cell"]), where.keys())

	_ok("без своего меча к меняле не пускают", not _try("bazaar") and g.Talk.on != null, G.lacks(g, "bazaar"))
	_ok("цель говорит, что сделать", "деревянное" in g.Road.text(g, "boss:bazaar") and g.Road.spot(g, "boss:bazaar") == g.Road.home(g), g.Road.text(g, "boss:bazaar"))
	g.hero.inv = [_own("wood_sabre")]
	_ok("с деревянным пускают", _try("bazaar"))

	_ok("к атаману с деревом нельзя", not _try("slums") and G.lacks(g, "slums") == ["arm", "felt"], G.lacks(g, "slums"))
	g.hero.inv = [_own("stone_sabre")]
	_ok("камень есть, доспеха нет", G.lacks(g, "slums") == ["felt"] and g.Road.spot(g, "boss:slums") == where["felt"][1]["pos"], [G.lacks(g, "slums"), g.Road.text(g, "boss:slums")])

	# ковка у мастера настоящими словами и ударами
	_out()
	var q: Dictionary = where["felt"][1]
	g.bank = 0
	g.hero.coins = 0
	g.hero.pos = q["pos"] + Vector2(0, 40)
	q["use"].call(g, q)
	g.Talk.choose(g, 0)
	_ok("без материала не куёт", G.work.is_empty() and g.Talk.on != null and "Не хватает" in g.Talk.on["line"], g.Talk.on)
	_close()
	g.Yard.gain(g, "wood", 20)
	g.Yard.gain(g, "stone", 20)
	g.hero.coins = 1000
	q["use"].call(g, q)
	g.Talk.choose(g, 0)
	_ok("ковка началась", G.work.get("id", "") == "felt", G.work)
	_close()
	g.time = 0.0
	q["use"].call(g, q)
	_ok("рано ударил: не в счёт", G.work.get("hits", -1) == 0, G.work)
	var wood: int = g.Yard.have(g, "wood")
	for k in G.HITS:
		g.time = 10.0 * G.BEAT + G.BEAT * 0.75
		q["use"].call(g, q)
	_ok("доспех сделан и надет", G.made(g, "felt") and "felt" in g.clothes_own and g.Suits.on(g) == "felt" and g.Yard.have(g, "wood") == wood - 3, [g.story.get("gear"), g.worn["body"], g.Yard.have(g, "wood")])
	_ok("к атаману пускают", _try("slums"))

	# выше: каждому боссу своё
	g.hero.inv = [_own("copper_dagger")]
	_ok("к зверю мало войлока", G.lacks(g, "registan") == ["lamellar"], G.lacks(g, "registan"))
	G._mark(g, "lamellar")
	g.clothes_own.append("lamellar")
	g.worn["body"] = "felt"
	_ok("лучший доспех надевается сам", _try("registan") and g.Suits.on(g) == "lamellar", g.worn["body"])
	g.hero.inv = []
	g.hero.weapon = null
	_ok("с пустыми руками нельзя", "arm" in G.lacks(g, "registan"))
	g.hero.inv = [_own("stone_sabre")]
	_ok("медный потерял, но делал: пускают", G.lacks(g, "registan").is_empty(), G.lacks(g, "registan"))
	_ok("к звездочёту нужны закалка и шлем", G.lacks(g, "observatory") == ["arm", "helm"], G.lacks(g, "observatory"))
	g.smithy.temper = {"stone_sabre": 1}
	G._mark(g, "helm")
	_ok("закалил и сделал шлем", G.lacks(g, "observatory").is_empty() and G.lacks(g, "palace") == ["heavy"], [G.lacks(g, "observatory"), G.lacks(g, "palace")])
	G._mark(g, "heavy")
	_ok("всё своё: эмир открыт", G.lacks(g, "palace").is_empty())

	g.time = 100.0
	G.helm_at = 0.0
	_ok("шлем берёт удар раз в 30 секунд", G.helm(g) and not G.helm(g))

	# запоминается
	_out()
	g._save()
	g.story.erase("gear")
	g._load_save()
	_ok("после загрузки доспехи помнятся", G.made(g, "felt") and G.made(g, "helm"), g.story.get("gear"))

	G.force = false
	G.work = {}
	G.helm_at = 0.0
	_out()
	g.story = story
	B.restore(null)
	g.smithy.temper = {}
	g.hero.inv = []
	g.clothes_own = []
	g.worn["body"] = ""
	g.kits_own = ["sling"]
	g.kit = "sling"
	g.city_on = false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(g.save_path))
	return "gear_path ok=%s %s" % [str(City.bad.is_empty()), " | ".join(City.bad)]
