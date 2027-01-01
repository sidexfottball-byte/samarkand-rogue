extends RefCounted
# Свита боссов, камни о босса и перегрызенная праща: --scn --district=city --only=boss_crew_test
const City := preload("res://tools/city_test.gd")
static var g
static var B
static var C


static func _ok(n: String, yes: bool, more = "") -> void:
	City._say(n, yes, more)


static func _run(frames: int) -> void:
	for k in frames:
		g.time += 1.0 / 60.0
		if g.Talk.on != null:
			g.Talk.choose(g, 0)
		g._update_play(1.0 / 60.0)
		g.hero.hp = 9
		g.hunger = 100.0


static func _enter(key: String) -> void:
	if g.houses.on:
		g.houses.leave(g, g.houses.home["at"], true)
	B.beaten.erase(key)
	B.go(g, key, g.hero.pos)
	g.hero.hp = 9
	_run(150)


static func _crew() -> Array:
	return B.F["men"].filter(func(m): return m.has_meta("crew"))


static func _stone() -> int:
	var e = B.F["e"]
	var was: int = e.hp
	g.projs.clear()
	g.projs.append({"pos": e.pos + Vector2(-70, -22), "vel": Vector2(700.0, 0.0), "dmg": 3, "own": "hero", "kind": "stone", "life": 0.5, "stun": 1.0})
	for k in 12:
		g._update_projs(1.0 / 60.0)
	return was - e.hp


static func run(game) -> String:
	g = game
	City.g = g
	City.bad = []
	B = g.Bosses
	C = g.Crew
	g.save_path = "user://boss_crew_test.json"
	B.restore(null)
	var story: Dictionary = g.story.duplicate(true)
	City._fresh("home")
	g.story.erase("sling_gone")

	for key: String in ["bazaar", "slums", "observatory", "registan"]:
		g.story.erase("sling_gone")
		g.kits_own = ["sling", "sabre"]
		g.kit = "sabre"
		_enter(key)
		var men := _crew()
		_ok(key + ": свита вышла", men.size() == C.CREW[key][0], men.size())
		_ok(key + ": босс крепче", B.F["full"] == int(B.LIST[key]["hp"] * C.TOUGH), [B.F["full"], B.LIST[key]["hp"]])

	_enter("bazaar")
	var e = B.F["e"]
	e.pos = B.at(g, 11.0, 7.0)
	B.F["step"] = "walk"
	_ok("камень на ходу отбит", _stone() == 0 and g.projs.all(func(p): return p["life"] <= 0.0))
	B.F["step"] = "dizzy"
	e.pos = B.at(g, 11.0, 7.0)
	_ok("открытого камень берёт", _stone() > 0)
	B.F["phase"] = 2
	B.F["step"] = "walk"
	_run(3)
	_ok("слова о второй половине не ломают свиту", B.F.has("crew2"))

	# праща: была только она
	g.story.erase("sling_gone")
	g.kits_own = ["sling"]
	g.kit = "sling"
	_enter("registan")
	_ok("сперва праща цела", "sling" in g.kits_own)
	_run(60 * 20)
	_ok("зверь разгрыз пращу", C.gone(g) and not "sling" in g.kits_own and g.kit == "fist" and g._weapon_def()["spr"] == "fist", [g.kit, g.kits_own])
	_ok("назад не взять", not g._arms_act(g.KIT_ORDER.find("sling")) and not "sling" in g.kits_own)
	g.houses.leave(g, g.houses.home["at"], true)
	g._save()
	g.kits_own = ["sling"]
	g.kit = "sling"
	g.story.erase("sling_gone")
	g._load_save()
	_ok("после загрузки пращи нет", C.gone(g) and not "sling" in g.kits_own and g.kit == "fist", [g.kit, g.kits_own])
	_ok("отобрали своё: остаются кулаки, не праща", C.spare(g) == "fist")

	# есть другое оружие: берётся оно
	g.story.erase("sling_gone")
	g.kits_own = ["sling", "sabre"]
	g.kit = "sling"
	C.bite(g)
	_ok("берёт саблю", g.kit == "sabre" and g.kits_own == ["sabre"], [g.kit, g.kits_own])

	if g.houses.on:
		g.houses.leave(g, g.houses.home["at"], true)
	g.story = story
	B.F = {}
	B.restore(null)
	g.kits_own = ["sling"]
	g.kit = "sling"
	g.city_on = false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(g.save_path))
	return "boss_crew ok=%s %s" % [str(City.bad.is_empty()), " | ".join(City.bad)]
