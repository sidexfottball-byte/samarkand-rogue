extends RefCounted
# Логово-база: копать стены, строить на B, готовить, ковать, держать зверей, переезд со двора и сохранение.
static func run(g) -> String:
	var bad := []
	var ok := func(what: String, good: bool, more = "") -> void:
		if not good:
			bad.append("%s %s" % [what, str(more)])
	var Y = g.Yard
	var U = Y.Burrow
	var B = g.pause.Bench
	var den = g.den
	g.save_path = "user://burrow_test.json"
	g.city_on = true
	g.jail = null
	g.pen = []
	g.pantry = []
	g.furn_stock = {}
	Y.restore(null)
	# самое нужное стоит сразу, один раз и только недостающее
	g.furn_stock = {"kazan": 1}
	U.lot["blocks"] = {"0,0": ["jug", 1], "4,6": ["anvil", 6]}
	den.pos = den.START
	U.furnish(g)
	var stood: Array = U.lot["blocks"].values().map(func(b): return b[0])
	ok.call("расставлено", U.START.all(func(q): return stood.count(q[0]) == 1) and stood.size() == U.START.size() + U.LIGHTS.size() and U.lot["blocks"]["0,0"][0] == "jug", stood)
	ok.call("свой казан", int(g.furn_stock["kazan"]) == 0)
	U.lot["blocks"].erase("-5,0")
	var many: int = U.lot["blocks"].size()
	U.restore(JSON.parse_string(JSON.stringify(U.data())))
	U.furnish(g)
	ok.call("второй раз не ставит", U.lot["blocks"].size() == many and U.halls, U.lot["blocks"].size())
	Y.restore(null)
	U.furnish(g)
	ok.call("новая игра", U.START.all(func(q): return U.lot["blocks"].get(U.key(q[1]), [""])[0] == q[0]), U.lot["blocks"])
	# в комнаты можно войти, каждая вещь там стоит на полу
	ok.call("проходы", [Vector2i(-1, 3), Vector2i(11, 3)].all(func(c): return U.can_stand(U.foot(c) - Vector2(0, 20))))
	ok.call("ещё не копал", U.untouched())
	ok.call("рыть дальше можно", U.can_dig(Vector2i(20, 1)) and U.can_dig(Vector2i(-9, 1)))
	# старое сохранение: одна комната, вещи на прежних местах, казан хозяин переставил, стойку брони разобрал
	Y.restore(null)
	U.restore({"ready": true, "blocks": {"0,0": ["rack", 3], "8,0": ["horn", 5], "10,0": ["anvil", 6], "4,6": ["kazan", 3], "2,6": ["larder", 2], "6,6": ["master", 3]}, "dug": ["11,0"], "floors": {}})
	U.furnish(g)
	var bl: Dictionary = U.lot["blocks"]
	ok.call("старое переехало", bl["13,0"][0] == "horn" and bl["15,0"][0] == "anvil" and bl["-3,0"][0] == "larder" and bl["18,0"][0] == "master" and bl["4,6"][0] == "kazan" and bl["-5,0"][0] == "tandir" and not bl.has("8,0"), bl)
	ok.call("разобранное не вернулось", not bl.values().any(func(b): return b[0] == "armor"))
	g.furn_stock = {}
	Y.restore(null)
	U.ready = true
	U.halls = true
	g._enter_lair()
	g.scene = null
	g.inspect = null
	g.jail = null
	den.crawl = 0.0
	var clean := func():
		for k in ["interact", "attack", "left_click", "throw", "steal2", "cover", "build", "switch", "bite", "map"]:
			g.inp[k] = false
		g.inp["move"] = Vector2.ZERO
		g.inp["num"] = 0
		g.inp["wheel"] = 0
	clean.call()
	U.aim = Vector2(-9000, -9000)
	var step := func(n := 1, dt := 0.05) -> void:
		for i in n:
			den.update(g, dt)
	ok.call("камера как прежде", den.cam(g) == Vector2(-328, -112), den.cam(g))
	ok.call("голая комната", den.objects(g).map(func(o): return o["kind"]).filter(func(k): return k != "room") == ["exit", "rug", "trunk", "lessons"])
	# ---- копать восточную стену: навёл и бьёшь ЛКМ
	den.pos = U.foot(Vector2i(10, 1)) + Vector2(8, -18)
	den.face = Vector2.RIGHT
	U.aim = U.box(Vector2i(11, 1)).get_center()
	step.call()
	ok.call("стена под рукой", U.hot == Vector2i(11, 1), U.hot)
	var clay: int = Y.have(g, "clay")
	for n in 12:
		g.inp["attack"] = true
		step.call(1, 0.35)
		clean.call()
		if U.open(Vector2i(11, 1)):
			break
	ok.call("выкопал ЛКМ", U.open(Vector2i(11, 1)) and Y.have(g, "clay") == clay + 2, [Y.res, Y.bag])
	ok.call("три удара", U.hard(Vector2i(11, 1)) == 3 and U.hard(Vector2i(22, 1)) > 3)
	g.inp["move"] = Vector2.RIGHT
	step.call(12)
	clean.call()
	ok.call("вошёл в выкопанное", U.at(den.pos).x == 11, den.pos)
	# ---- копать мышью, держа ЛКМ: северная стена, целюсь в её верх
	den.pos = U.foot(Vector2i(1, 0)) + Vector2(0, -20)
	U.aim = U.box(Vector2i(1, -2)).get_center()
	g.inp["attack"] = true
	step.call(30)
	ok.call("выкопал ЛКМ вверх", U.open(Vector2i(1, -1)))
	clean.call()
	# туннель и скала не поддаются, далёкая стена тоже
	ok.call("над туннелем нельзя", not U.can_dig(Vector2i(6, -1)) and not U.can_dig(Vector2i(4, -1)) and U.can_dig(Vector2i(3, -1)))
	U.aim = U.box(Vector2i(-1, 6)).get_center()
	ok.call("далеко не достать", U.by_mouse(g) == U.NONE)
	U.aim = Vector2(-9000, -9000)
	for y in 4:
		for x in range(11, 17):
			if not U.open(Vector2i(x, y)):
				U.dig(g, Vector2i(x, y))
	den.pos = U.foot(Vector2i(15, 2))
	den.enter()
	ok.call("логово шире", U.area.end.x > 800.0)
	den.crawl = 0.0
	# ---- стройка
	for r in Y.res:
		Y.res[r] = 100
	g.smithy.iron = 40
	g.bank = 900
	den.pos = U.foot(Vector2i(13, 2))
	Y.crates = {"horn": 1, "divan": 1}
	g.inp["build"] = true
	step.call()
	clean.call()
	ok.call("B открыла стройку", Y.building and Y.chosen() == "horn", [Y.building, Y.chosen()])
	U.aim = U.box(Vector2i(12, 0)).get_center()
	g.inp["attack"] = true
	g.inp["left_click"] = true
	step.call()
	clean.call()
	ok.call("ЛКМ поставила горн", U.lot["blocks"].get("12,0", [""])[0] == "horn", U.lot["blocks"])
	g.inp["num"] = 3
	step.call()
	clean.call()
	ok.call("раздел 3 мебель", Y.chosen() == "divan", Y.chosen())
	var lot: Dictionary = Y.here(g)
	var pots: int = Y.have(g, "clay")
	for q in ["anvil", "kazan", "tandir", "trough", "trophy", "rack", "armor", "master", "jug", "tahta", "sunduk", "lamp", "larder", "mirror"]:
		ok.call("без вещи не ставится " + q, not Y.put(g, lot, Vector2i(14, 0), q))
		g.Pouch.Hoard.add(g, q)
	for q in [["anvil", 14, 0], ["kazan", 16, 0], ["tandir", 16, 2], ["trough", 12, 3], ["trophy", 8, 0], ["rack", 0, 0], ["armor", 2, 0], ["master", 8, 4], ["jug", 0, 6], ["tahta", 7, 6], ["sunduk", 0, 2], ["lamp", 14, 3], ["larder", 9, 0], ["mirror", 3, 0]]:
		ok.call("поставить " + q[0], Y.put(g, lot, Vector2i(q[1], q[2]), q[0]), [g.bank, Y.res])
	ok.call("материал не тронут", Y.have(g, "clay") == pots)
	ok.call("в скале нельзя", not Y.put(g, lot, Vector2i(18, 0), "jug"))
	ok.call("у туннеля нельзя", not Y.put(g, lot, Vector2i(6, 1), "jug"))
	ok.call("на тайник нельзя", not Y.put(g, lot, Vector2i(3, 3), "jug"))
	ok.call("пол", Y.put(g, lot, Vector2i(13, 1), "tiles") and lot["floors"].has("13,1"))
	U.aim = U.box(Vector2i(12, 0)).get_center()
	g.inp["throw"] = true
	step.call()
	clean.call()
	ok.call("ПКМ разобрала", not lot["blocks"].has("12,0"))
	Y.put(g, lot, Vector2i(12, 0), "horn")
	g.inp["build"] = true
	step.call()
	clean.call()
	U.aim = Vector2(-9000, -9000)
	ok.call("B закрыла", not Y.building)
	ok.call("тайник больше", g._furn_count("sunduk") == 1 and g._pen_cap() == 4)
	# подойти к вещи: что под рукой
	var by := func(x: int, y: int, off := Vector2(0, 14)) -> Dictionary:
		den.pos = U.foot(Vector2i(x, y)) + off
		clean.call()
		step.call()
		return g.Stead.near
	for q in [[12, 0, "melt"], [14, 0, "anvil"], [16, 0, "kazan"], [16, 2, "tandir"], [8, 0, "exhibit"], [0, 0, "kit"], [2, 0, "cloth"], [8, 4, "upgrade"], [7, 6, "tahta"], [9, 0, "larder"], [3, 0, "mirror"]]:
		var o: Dictionary = by.call(q[0], q[1], Vector2(0, 14) if q[1] < 6 else Vector2(0, -44))
		ok.call("под рукой " + q[2], o.get("kind", "") == q[2], o.get("kind", ""))
	# ---- кухня
	g.larder = {}
	g.hero.inv = []
	for id in den.RECIPES["plov"]["need"]:
		g.larder[id] = 3
	by.call(16, 0)
	g.inp["interact"] = true
	step.call(1, 0.0)
	clean.call()
	B.lay(g, "plov")
	B.take(g)
	ok.call("варит", not den.cook.is_empty())
	for n in 3:
		if not den.cook.is_empty():
			den.cook["pos"] = den.cook["zone"]
			g.inp["interact"] = true
			step.call(1, 0.0)
			clean.call()
	ok.call("плов готов", g.hero.inv.filter(func(q): return q.get("id", "") == "plov").size() == 2, g.hero.inv.size())
	# ---- кузница
	var iron: int = g.smithy.iron
	by.call(14, 0)
	g.inp["interact"] = true
	step.call(1, 0.0)
	clean.call()
	B.lay(g, "my_pchak")
	B.take(g)
	ok.call("ковка пошла", not g.smithy.work.is_empty())
	ok.call("стоит у наковальни не в стене", U.can_stand(den.pos) and den.pos.distance_to(U.foot(Vector2i(14, 0))) < 80.0, den.pos)
	for n in 4:
		if not g.smithy.work.is_empty():
			g.smithy.work["ring"] = g.smithy.RING + 0.1
			g.inp["interact"] = true
			step.call(1, 0.001)
			clean.call()
	ok.call("сковал", g.smithy.work.is_empty() and g.smithy.iron < iron, [g.smithy.work, g.smithy.iron])
	# ---- звери: взял с собой, и до вылазки он не передумает
	g.pen = [{"kind": "dog", "owner": "", "hid": -1, "lv": 1, "own": true, "with": true}, {"kind": "cat", "owner": "", "hid": -1, "lv": 1, "own": true, "with": false}]
	step.call(3)
	ok.call("звери в загоне", den.objects(g).filter(func(o): return o["kind"] == "animal").size() == 2 and g.pen[0]["with"])
	ok.call("кормушку можно переставить", Y.take(g, lot, Vector2i(12, 3)) and den.objects(g).filter(func(o): return o["kind"] == "animal").size() == 2)
	# ---- сквозь вещи не ходят: тандыр обходят сбоку (glide.gd), но внутрь не заходят
	den.pos = U.foot(Vector2i(16, 1)) + Vector2(0, -8)
	var walls: Array = den.objects(g).filter(func(o): return o.has("solid")).map(func(o): return o["solid"]) + U.solids
	var through := false
	g.inp["move"] = Vector2.DOWN
	for k in 20:
		step.call(1)
		through = through or walls.any(func(r): return r.has_point(den.pos))
	clean.call()
	ok.call("тандыр не насквозь", not through and den.pos.y > U.foot(Vector2i(16, 1)).y - 8.0, den.pos)
	# ---- сохранение
	var n_dug: int = lot["dug"].size()
	var n_blocks: int = lot["blocks"].size()
	g._save()
	Y.fresh()
	ok.call("пусто после сброса", U.lot["dug"].is_empty())
	g._load_save()
	ok.call("логово в сохранении", U.lot["dug"].size() == n_dug and U.lot["blocks"].size() == n_blocks and U.lot["floors"].size() == 1, [U.lot["dug"].size(), U.lot["blocks"].size()])
	U.restore({"dug": ["6,-1", "900,3", 5, "11,0"], "blocks": {"11,0": ["jug", 1], "3,3": ["jug", 1], "0,0": ["дракон", 1], "1,1": 7}, "floors": {"0,0": "лава"}})
	ok.call("битое отброшено", U.lot["dug"].keys() == ["11,0"] and U.lot["blocks"].keys() == ["11,0"] and U.lot["floors"].is_empty(), U.lot)
	# ---- старый двор: рабочие вещи в запас, лавка и мебель на месте
	var was: Dictionary = Y.make("старый", "home", "")
	was["land"] = ["1,2", "2,2", "3,2", "1,3", "2,3", "3,3"]
	was["blocks"] = {"2,3": ["anvil", 6], "4,3": ["kazan", 3], "6,3": ["counter", 2], "8,3": ["bed", 1], "10,3": ["sunduk", 4]}
	var old := {"lots": [was], "res": {"wood": 5}, "crates": {}}
	Y.restore(JSON.parse_string(JSON.stringify(old)))
	ok.call("переезд со двора", Y.crates == {"anvil": 1, "kazan": 1, "bed": 1, "sunduk": 1} and Y.lots[0]["land"] == ["shop"] and U.news == 4, [Y.crates, Y.lots[0]["blocks"]])
	var again: Dictionary = JSON.parse_string(JSON.stringify(Y.data()))
	Y.restore(again)
	ok.call("переезд один раз", Y.crates == {"anvil": 1, "kazan": 1, "bed": 1, "sunduk": 1} and U.news == 0, Y.crates)
	g.mode = "lair"
	Y.res["wood"] = 0
	g.smithy.iron = 0
	ok.call("из запаса даром", Y.put(g, U.lot, Vector2i(0, 0), "anvil") and Y.crates["anvil"] == 0)
	# ---- вышел тем же туннелем
	den.enter()
	den.leaving = 0.0
	for n in 20:
		if g.mode == "lair":
			den.update(g, 0.05)
	ok.call("вышел на дело", g.mode == "play" and not Y.building)
	U.aim = Vector2.INF
	Y.restore(null)
	return "burrow ok=%s %s" % [bad.is_empty(), " | ".join(bad)]
