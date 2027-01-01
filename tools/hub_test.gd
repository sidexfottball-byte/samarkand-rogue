extends RefCounted
# Окно на Tab с вкладками (hub.gd): переходы цифрами, M и мышью, настройки и назад, учить где угодно. --scn --district=city --only=hub_test
const Hub := preload("res://hub.gd")


static func run(g) -> String:
	var bad := []
	var ok := func(what: String, good: bool, more = "") -> void:
		if not good:
			bad.append("%s %s" % [what, str(more)])
	var bag = g.pause
	var Station = load("res://station.gd")
	var Skills = load("res://skills.gd")
	g.save_path = "user://hub_test.json"
	g.city_on = true
	g.jail = null
	g.pen = []
	g.Yard.restore(null)
	g.Yard.Burrow.furnish(g)
	g._enter_lair()
	g.scene = null
	g.inspect = null
	g.jail = null
	g.den.crawl = 0.0
	g.Stead.near = {}
	bag.open = ""
	var clean := func() -> void:
		for k in ["interact", "attack", "left_click", "throw", "steal2", "switch", "map", "tab"]:
			g.inp[k] = false
		g.inp["move"] = Vector2.ZERO
		g.inp["num"] = 0
	var press := func(key: String, num := 0) -> void:
		clean.call()
		if key != "":
			g.inp[key] = true
		g.inp["num"] = num
		bag.update(g, 0.05)
		clean.call()
		bag.update(g, 0.05)
	# ---- Tab открывает инвентарь, цифры листают, Tab закрывает с любой вкладки
	press.call("tab")
	ok.call("Tab: инвентарь", bag.open == "inv" and Hub.current(g) == Hub.INV, bag.open)
	press.call("", 2)
	ok.call("2: карта", bag.open == "map" and bag.map_look, [bag.open, bag.map_look])
	press.call("tab")
	ok.call("Tab закрыл карту", bag.open == "", bag.open)
	press.call("tab")
	for i in [[3, 0], [4, 1], [5, 2]]:
		press.call("", i[0])
		ok.call("вкладка " + Hub.NAMES[i[0] - 1], bag.open == "tree" and Station.tab == i[1], [bag.open, Station.tab])
	press.call("", 1)
	ok.call("1: назад к вещам", bag.open == "inv")
	press.call("tab")
	# ---- M открывает сразу карту и закрывает её
	press.call("map")
	ok.call("M: карта", Hub.current(g) == Hub.MAP, bag.open)
	ok.call("карта дома не уводит", bag.map_look and g.den.leaving < 0.0, g.den.leaving)
	press.call("map")
	ok.call("M: закрыл", bag.open == "", bag.open)
	g.Stead.near = {"kind": "exit"}
	ok.call("у лестницы карта живая", Hub.map_live(g))
	g.Stead.near = {}
	# ---- щелчок по вкладке
	press.call("tab")
	clean.call()
	ok.call("щелчок по вкладке", Hub.input(g, true, Hub.box(Hub.TREE).get_center()) and bag.open == "tree")
	ok.call("щелчок мимо вкладок", not Hub.input(g, true, Vector2(640, 400)))
	# ---- в инвентаре руны не двоятся: они на своей вкладке
	press.call("", 1)
	ok.call("щелчок по старому заголовку никуда не ведёт", not bag.Runes.input(bag, g, bag.Runes.HEADS[1].get_center(), false) and not bag.runes_on)
	press.call("", 3)
	# ---- настройки и назад
	press.call("", 6)
	ok.call("6: настройки", Hub.current(g) == Hub.SET and g.menu.page == "set", [bag.open, g.menu.page])
	g.menu.close()
	bag.update(g, 0.05)
	ok.call("закрыл настройки — там же, где был", bag.open == "tree" and Hub.back < 0 and g.menu.page == "", [bag.open, Hub.back])
	press.call("", 6)
	press.call("", 1)
	ok.call("из настроек в инвентарь", bag.open == "inv" and g.menu.page == "" and not bag.is_game_paused(), [bag.open, g.menu.page])
	press.call("tab")
	# ---- не дома тоже учат (02.01)
	g.mode = "play"
	bag.open = ""
	Hub.go(g, Hub.TREE)
	ok.call("не дома окно открылось", bag.open == "tree")
	var coins: int = g.bank
	var T = load("res://talents.gd")
	var points: int = T.points
	var learned: Dictionary = g.up.duplicate()
	g.up = {}
	T.points = 20
	var u: Dictionary = Skills.LIST[0]
	Station.frame(g, Skills.box(u).get_center(), true, 0.05)
	ok.call("навык куплен на улице", g._up(u["id"]) == 1 and T.points < 20, [g._up(u["id"]), T.points, Skills.why(g, u["id"])])
	g.up = learned
	T.points = points
	Hub.go(g, Hub.TREE + 1)
	var slots: int = g.runes.level
	g.bank = 9000
	Station.frame(g, Station.GROW.get_center(), true, 0.05)
	ok.call("слот куплен на улице", g.runes.level == slots + 1 and g.bank < 9000, [g.runes.level, g.bank, Station.note])
	g.runes.level = slots
	g.bank = coins
	bag.open = ""
	g.mode = "lair"
	return "hub ok=%s bad=%s" % [bad.is_empty(), " | ".join(bad)]
