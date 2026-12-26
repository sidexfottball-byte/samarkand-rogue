extends RefCounted
# Проверка кузницы: --scn --only=smithy_test
static var bad := []


static func _ok(name: String, ok: bool, more = "") -> void:
	if not ok:
		bad.append("%s %s" % [name, str(more)])


static func run(g) -> String:
	bad = []
	var S = g.smithy
	g.save_path = "user://smithy_test.json"
	g._enter_lair()
	g.kits_own = ["sling"]
	g.kit = "sling"
	S.restore({})
	g.hero.inv.clear()
	g.hero.weapon = null
	var B = g.pause.Bench
	# E открывает сетку, вещь собираем и берём
	var make := func(kind: String, key: String) -> bool:
		var o: Dictionary = S.anvil(g, Vector2(400, 300)) if kind == "anvil" else S.fire(g, Vector2(400, 300))
		return o["act"].call() and g.pause.open == "craft" and B.lay(g, key) and B.take(g)
	_ok("no_iron", not make.call("anvil", "my_pchak"))
	_ok("no_scrap", not make.call("melt", "j:-2"))
	# чужое оружие переплавляется и из сумки, и из руки
	g.hero.inv.append({"k": "weapon", "id": "spear", "dur": 5, "max": 12, "src": ""})
	g.hero.weapon = {"id": "mace", "dur": 5, "max": 10, "src": ""}
	g.Yard.res = {"wood": 20, "clay": 0, "brick": 0, "stone": 20}      # рукоять и точило: со склада двора
	var hot = g.Yard.Smelt
	_ok("melt", make.call("melt", "j:0") and hot.finish(g) and make.call("melt", "j:-2") and hot.finish(g) and S.iron == 2 and g.hero.weapon == null and g.hero.inv.is_empty(), S.iron)
	# ковка: четыре удара вовремя
	_ok("start", make.call("anvil", "my_pchak") and S.work["id"] == "my_pchak")
	g.inp["move"] = Vector2.ZERO
	var n := 0
	while not S.work.is_empty() and n < 2000:
		n += 1
		g.inp["interact"] = absf(float(S.work["ring"]) - S.RING) < 3.0
		S.update(g, 1.0 / 60.0)
	g.inp["interact"] = false
	_ok("forged", "my_pchak" in g.kits_own and g.kit == "my_pchak" and S.iron == 0, [g.kits_own, S.iron])
	_ok("weapon", g._weapon_def()["name"] == "Чустский пчак")
	# промахи: заготовка трескается, пропадает один кусок
	S.iron = 3
	g.Yard.res["wood"] = 0
	_ok("no_wood", not S.start(g, S.LIST[1]))
	g.Yard.res["wood"] = 20
	S.start(g, S.LIST[1])
	for i in 900:
		if S.work.is_empty():
			break
		S.update(g, 1.0 / 60.0)
	_ok("crack", S.work.is_empty() and S.iron == 2 and not "my_axe" in g.kits_own, S.iron)
	# отошёл — железо цело
	S.iron = 3
	S.start(g, S.LIST[1])
	g.inp["move"] = Vector2.RIGHT
	S.update(g, 1.0 / 60.0)
	g.inp["move"] = Vector2.ZERO
	_ok("walk_off", S.work.is_empty() and S.iron == 3)
	# булат только по чертежу
	S.iron = 9
	_ok("secret", not S.start(g, S.LIST[2]))
	S.learn(g)
	_ok("known", S.start(g, S.LIST[2]))
	S.work = {}
	# железо с дела: донёс — твоё, попался — нет
	S.bag = 2
	S.come_home(g, "dead")
	_ok("lost", S.iron == 9 and S.bag == 0, S.iron)
	S.bag = 2
	S.come_home(g, "win")
	_ok("brought", S.iron == 9 and S.bag == 2 and g.Yard.have(g, "iron") == 11, S.iron)      # в сумке, пока сам не положит в сундук
	# сохранение и старые сохранения без кузницы
	g._save()
	S.restore({})
	g._load_save()
	_ok("saved", g.Yard.have(g, "iron") == 11 and S.plan and "my_pchak" in g.kits_own, [S.iron, g.kits_own])
	S.restore(null)
	_ok("old_save", S.iron == 0 and not S.plan)
	return "smithy ok=%s bad=%s" % [bad.is_empty(), str(bad)]
