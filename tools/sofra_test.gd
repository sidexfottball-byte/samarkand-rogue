extends RefCounted
# --scn --district=city --only=sofra_test. Еда нигде не лежит на полу: под каждым блюдом столик, скатерть или платок (sofra.gd).
static func run(g) -> String:
	var bad := []
	var S = g.Sofra
	var seen := {"дома": 0, "город": 0, "места": 0, "на столиках": 0}
	var look := func(where: String, list: Array) -> void:
		for p in list:
			if S.on_floor(p):
				bad.append("%s: %s «%s» на полу" % [where, p["name"], p.get("label", "")])
			elif S.bare(p):
				if p["kind"] in ["snack", "treat"] and p["cols"].is_empty():
					bad.append("%s: по столику «%s» ходят" % [where, p.get("label", "")])
				seen["на столиках"] += 1
			elif p.get("food", "") != "" and not p.has("draw"):
				bad.append("%s: %s «%s» без столика" % [where, p["name"], p.get("label", "")])
	g.save_path = "user://sofra_test.json"
	g.day_n = 5
	g.daytime = true
	g.clock = 300.0
	g.jail = null
	# весь большой город
	g.city_on = true
	g.dest = "registan"
	g._new_run()
	g.mode = "play"
	look.call("город", g.town.props_all)
	seen["город"] = g.town.props_all.size()
	# дома всех видов
	var hs = g.houses
	for kind in ["poor", "upper", "rich", "tea", "bath", "site", "mine", "guild"]:
		for skip in 4:
			hs.on = false
			var n := 0
			for d in hs.doors:
				if d["kind"] == kind:
					if n == skip:
						hs.enter(g, d)
						look.call("дом " + kind, g.props)
						seen["дома"] += 1
						hs.leave(g)
						break
					n += 1
	# вор выложил еду из сумки: она на платке
	g.pause.store_food(g, "plov", false)
	var it = g.hero.inv[-1]
	if not g._put_bag_item_on_ground("food", it) or not S.bare(g.props[-1]):
		bad.append("выложенный плов без платка")
	look.call("рядом с вором", g.props)
	# съели — столик остался, взять с него больше нечего
	var p: Dictionary = g._prop("non", 1.0, 1.0, [], false, "treat", {"label": "Лепёшка", "time": 0.0})
	if S.stays(p): bad.append("полный столик считается пустым")
	p["taken"] = true
	if not S.stays(p): bad.append("столик пропал вместе с едой")
	# каждый прежний район отдельно: в игре они ещё нужны (снимки, школа)
	g.city_on = false
	for d in g.DISTRICTS:
		if d in ["school", "deep"]: continue
		g.dest = d
		g._new_run()
		look.call("место " + str(d), g.props)
		seen["места"] += 1
	print("SOFRA ", seen)
	if seen["дома"] < 12 or seen["на столиках"] < 8: bad.append("мало посмотрел %s" % seen)
	return "sofra ok=%s %s" % [bad.is_empty(), bad]
