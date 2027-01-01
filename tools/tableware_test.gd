extends RefCounted
# Посуда, чай и уют (tableware.gd):
#   godot --headless --fixed-fps 60 --path . -- --scn --only=tableware_test


static func run(g) -> String:
	var bad := []
	var ok := func(what: String, good: bool, more = "") -> void:
		if not good:
			bad.append("%s %s" % [what, str(more)])
	var T = g.Tableware
	var B = g.Yard.Burrow
	g.save_path = "user://tableware_test.json"
	g.jail = null
	g.Yard.restore(null)
	g._enter_lair()
	g.scene = null
	g.inspect = null
	g.jail = null
	var lot: Dictionary = B.lot
	lot["blocks"] = {"2,2": ["table_low", 9], "4,2": ["table_long", 9], "6,2": ["brazier", 9], "8,2": ["samovar", 9], "10,2": ["jug", 9]}
	lot.erase("top")
	lot.erase("tea_set")
	g.Yard.crates.clear()
	B.rebuild()
	T.reset()

	T.tick(g, 0.1)
	var low: Array = T.on(lot, "2,2")
	var long: Array = T.on(lot, "4,2")
	ok.call("seed", low.size() == 3 and long.size() == 3 and T.count(lot, "choynak") == 1 and g.Yard.crates.is_empty())

	# стоим у стола, берём чайник ПКМ и ставим обратно ЛКМ
	g.den.pos = T.foot(g, "2,2") + Vector2(0, 30)
	var pot: Dictionary = low.filter(func(q): return q["id"] == "choynak")[0]
	var at: Vector2 = T.rect(g, lot, "2,2", pot).get_center()
	var took: bool = T.click(g, lot, false, true, at, Vector2.ZERO)
	ok.call("take", took and T.hand.get("id", "") == "choynak" and T.on(lot, "2,2").size() == 2)

	# вода из кувшина, огонь жаровни, заварка
	g.den.pos = T.foot(g, "10,2") + Vector2(0, 30)
	T.click(g, lot, true, false, T.foot(g, "10,2") + Vector2(0, -20), Vector2.ZERO)
	ok.call("water", T.hand.get("water", 0) == 1)
	g.den.pos = T.foot(g, "6,2") + Vector2(0, 30)
	T.click(g, lot, true, false, T.spot(g, lot, "6,2", 0) + Vector2(0, -7), Vector2.ZERO)
	var on_fire: Array = T.on(lot, "6,2")
	ok.call("fire", T.hand.is_empty() and on_fire.size() == 1)
	for i in 70:
		T.tick(g, 0.1)
	ok.call("boil", on_fire.size() == 1 and on_fire[0]["water"] == 2)
	g.den.pos = T.foot(g, "4,2") + Vector2(0, 30)
	var tin: Dictionary = T.on(lot, "4,2").filter(func(q): return q["id"] == "choy")[0]
	T.click(g, lot, false, true, T.rect(g, lot, "4,2", tin).get_center(), Vector2.ZERO)
	g.den.pos = T.foot(g, "6,2") + Vector2(0, 30)
	T.click(g, lot, true, false, T.rect(g, lot, "6,2", on_fire[0]).get_center(), Vector2.ZERO)
	ok.call("brew", on_fire[0]["brew"] and on_fire[0]["cups"] == 4)
	var cup: Dictionary = T.fresh_item("piala")
	ok.call("steep", not T.pour(g, on_fire[0], cup, Vector2.ZERO))
	T.click(g, lot, false, true, Vector2(-999, -999), Vector2.ZERO)
	ok.call("put away", T.hand.is_empty() and T.stock(lot, "choy") == 1)
	for i in 50:
		T.tick(g, 0.1)

	# чайник на стол и налить себе
	T.click(g, lot, false, true, T.rect(g, lot, "6,2", on_fire[0]).get_center(), Vector2.ZERO)
	g.den.pos = T.foot(g, "2,2") + Vector2(0, 30)
	var free: Vector2 = T.spot(g, lot, "2,2", 0) + Vector2(0, -7)
	T.click(g, lot, true, false, free, Vector2.ZERO)
	var pot2: Dictionary = T.on(lot, "2,2").filter(func(q): return q["id"] == "choynak")[0]
	T.click(g, lot, true, false, T.rect(g, lot, "2,2", pot2).get_center(), Vector2.ZERO)
	var full: Array = T.on(lot, "2,2").filter(func(q): return q["id"] == "piala" and q["sips"] == 4)
	ok.call("pour", full.size() == 1 and pot2["cups"] == 3)
	g.Needs.water = 30.0
	g.Chill.ill = 1
	var glass: Dictionary = full[0]
	T.click(g, lot, true, false, T.rect(g, lot, "2,2", glass).get_center(), Vector2.ZERO)
	ok.call("sip", glass["sips"] == 3 and g.Needs.water == 38.0 and g.Chill.ill == 0)
	for i in 1300:
		T.tick(g, 0.1)
	T.drink(g, glass, Vector2.ZERO)
	ok.call("cold", glass["warm"] == 0.0 and g.Needs.water == 43.0)
	# самовар даёт кипяток сразу
	T.hand = T.fresh_item("choynak")
	g.den.pos = T.foot(g, "8,2") + Vector2(0, 30)
	T.click(g, lot, true, false, T.foot(g, "8,2") + Vector2(0, -20), Vector2.ZERO)
	ok.call("samovar", T.hand["water"] == 2)
	T.reset()

	# полоса посуды: ляган из шкафа, на стол, лепёшка из сумки
	g.den.pos = T.foot(g, "2,2") + Vector2(0, 30)
	T.click(g, lot, false, true, T.rect(g, lot, "2,2", pot2).get_center(), Vector2.ZERO)
	T.click(g, lot, false, true, Vector2(-999, -999), Vector2.ZERO)
	T.click(g, lot, true, false, Vector2.ZERO, T.strip_box(T.ORDER.find("lyagan")).get_center())
	T.click(g, lot, true, false, free, Vector2.ZERO)
	var plate: Array = T.on(lot, "2,2").filter(func(q): return q["id"] == "lyagan")
	ok.call("strip", plate.size() == 1 and T.stock(lot, "lyagan") == 1)
	g.hero.inv.clear()
	g.stock_inv.clear()
	g.hero.inv.append({"k": "food", "id": "non", "bad": false})
	T.use(g, lot, "2,2", plate[0])
	ok.call("bread", plate[0]["bread"] == 3 and g.hero.inv.is_empty())
	T.use(g, lot, "2,2", plate[0])
	ok.call("eat", plate[0]["bread"] == 2)

	# сохранение
	var back = JSON.parse_string(JSON.stringify(B.data()))
	B.restore(back)
	lot = B.lot
	var kept: Array = T.on(lot, "2,2").filter(func(q): return q["id"] == "lyagan")
	ok.call("save", kept.size() == 1 and kept[0]["bread"] == 2 and lot.get("tea_set", false))
	ok.call("clean", T.clean({"2,2": [{"id": "x"}, {"id": "piala", "s": 9}], "99,9": []}, lot["blocks"]) == {"2,2": [T.fresh_item("piala", 2)]})

	# уют: мало — ничего, много — сердце на одну вылазку
	ok.call("poor", T.slept(g).contains("из") and T.heart(g, true) == 0)
	for i in 5:
		lot["blocks"]["%d,6" % i] = ["divan", 9]
		lot["blocks"]["%d,8" % i] = ["suz_red", 9]
	g._sleep()
	ok.call("snug", lot.get("snug", false))
	var was: int = g.hero.max_hp
	g._new_run()
	var more: int = g.hero.max_hp
	g._new_run()
	ok.call("heart", more == g.hero.max_hp + 1, [was, more, g.hero.max_hp])

	# пустой дом получает стол и самовар сразу на полу, не в сумку
	B.fresh()
	g.Yard.crates.clear()
	T.tick(g, 0.1)
	var stood: Array = B.lot["blocks"].values().map(func(b): return b[0])
	ok.call("gift", "table_low" in stood and "samovar" in stood and g.Yard.crates.is_empty(), [stood, g.Yard.crates])
	# старое сохранение: подарок лежал в сумке — встаёт на пол один раз
	B.fresh()
	B.lot["tea_set"] = true
	g.Yard.crates = {"table_low": 1, "samovar": 1}
	T.tick(g, 0.1)
	stood = B.lot["blocks"].values().map(func(b): return b[0])
	ok.call("from_bag", "table_low" in stood and "samovar" in stood and int(g.Yard.crates.get("samovar", 0)) == 0, [stood, g.Yard.crates])
	return "tableware ok=%s bad=%s" % [bad.is_empty(), " | ".join(bad)]
