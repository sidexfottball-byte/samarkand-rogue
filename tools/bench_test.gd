extends RefCounted
# Верстак: чертежи сходятся с ценой, мышь кладёт и убирает, всё целое, если закрыл, готовое ведёт к молоту и черпаку.
static func run(g) -> String:
	var bad := []
	var ok := func(what: String, good: bool, more = "") -> void:
		if not good:
			bad.append("%s %s" % [what, str(more)])
	var B = g.pause.Bench
	var S = g.smithy
	var Y = g.Yard
	g.save_path = "user://bench_test.json"
	g.city_on = true
	g.jail = null
	g._enter_lair()
	g.scene = null
	g.inspect = null
	g.den.crawl = 0.0
	g.hero.inv = []
	g.hero.weapon = null
	g.larder = {}
	g.pantry = []
	g.kits_own = ["sling"]
	g.kit = "sling"
	S.restore({"iron": 30, "plan": true})
	for r in Y.res:
		Y.res[r] = 20
	# ---- чертёж стоит ровно столько, сколько берёт кузница
	for r in S.LIST:
		var all := "".join(B.PLANS[r["id"]])
		ok.call("чертёж " + r["id"], all.length() == 9 and all.count("i") == int(r["iron"]) and all.count("w") == int(r.get("wood", 0)) and all.count("s") == int(r.get("stone", 0)))
	for n in 3:
		ok.call("ступень", "".join(B.STEPS[n]).count("i") == S.STEP_IRON[n])
	# ---- каждый рецепт узнаётся сам и только он
	for what in ["anvil", "kazan", "tandir"]:
		B.open(g, what, Vector2(400, 300))
		ok.call("окно " + what, g.pause.open == "craft" and not B.recipes(g).is_empty())
		for id in g.INGREDIENTS:
			g.larder[id] = 5
		for r in B.recipes(g):
			B.grid = r["plan"].duplicate()
			ok.call("узнал " + r["key"], B.made(g).get("key", "") == r["key"], B.made(g).get("key", ""))
			for id in r["plan"]:
				ok.call("запас " + str(id), id == "" or id in B.stock(g))
		B.close_up()
	# ---- мышью: чакмок чуть в стороне и зеркально тоже годится
	B.open(g, "anvil", Vector2(400, 300))
	var iron: int = S.iron
	var mid := func(i: int) -> Vector2: return B.cell_box(i).get_center()
	var tap := func(p: Vector2, right := false) -> void:
		B.frame(g, p, {"right": true, "rhold": true} if right else {"press": true, "hold": true}, 0.02)
		B.frame(g, p, {} if right else {"release": true}, 0.02)
	var take_from := func(id: String) -> void: tap.call(B.stock_box(B.stock(g).find(id)).get_center())
	take_from.call("iron")
	ok.call("взял железо", B.held == "iron")
	ok.call("ЛКМ взяла всё", B.held_n == iron and B.left(g, "iron") == 0, B.held_n)
	tap.call(mid.call(0), true)
	tap.call(mid.call(3), true)
	ok.call("ПКМ кладёт по одной", B.grid[0] == "iron" and B.grid[3] == "iron" and B.cnt(0) == 1 and B.cnt(3) == 1 and B.held_n == iron - 2 and S.iron == iron, [B.grid, B.num])
	take_from.call("wood")
	ok.call("железо из руки вернулось", B.held == "wood" and B.left(g, "iron") == iron - 2)
	tap.call(mid.call(6))
	ok.call("сложился нож", B.made(g).get("key", "") == "my_pchak" and B.held == "" and B.cnt(6) == 20, [B.grid, B.num])
	tap.call(mid.call(6), true)
	ok.call("ПКМ взяла половину", B.held == "wood" and B.held_n == 10 and B.cnt(6) == 10, [B.held_n, B.num])
	tap.call(mid.call(6))
	ok.call("сложил обратно", B.held == "" and B.cnt(6) == 20)
	tap.call(mid.call(6))
	tap.call(mid.call(0))
	ok.call("поменялись местами", B.grid[0] == "wood" and B.held == "iron" and B.held_n == 1, [B.grid, B.held])
	tap.call(Vector2(1100, 400), true)
	B.clear()
	ok.call("убрал в запас", B.held == "" and B.left(g, "iron") == iron and B.left(g, "wood") == 20)
	# несёт с нажатой кнопкой
	var from: Vector2 = B.stock_box(B.stock(g).find("wood")).get_center()
	B.frame(g, from, {"press": true, "hold": true})
	B.frame(g, mid.call(5), {"hold": true})
	B.frame(g, mid.call(5), {"release": true})
	ok.call("перетащил", B.grid[5] == "wood" and B.held == "", [B.grid, B.held])
	from = mid.call(5)
	B.frame(g, from, {"press": true, "hold": true})
	B.frame(g, mid.call(6), {"hold": true})
	B.frame(g, mid.call(6), {"release": true})
	ok.call("переложил из клетки", B.grid[5] == "" and B.grid[6] == "wood", B.grid)
	# мимо: вернулось
	B.frame(g, mid.call(6), {"press": true, "hold": true})
	B.frame(g, Vector2(1100, 400), {"hold": true})
	B.frame(g, Vector2(1100, 400), {"release": true})
	ok.call("бросил мимо", B.grid[6] == "" and B.held == "" and int(Y.res["wood"]) == 20)
	# ведёт кнопкой по клеткам
	B.grid = B.GAP.duplicate()
	take_from.call("iron")
	B.frame(g, mid.call(0), {"press": true, "hold": true})
	B.frame(g, mid.call(1), {"hold": true})
	B.frame(g, mid.call(2), {"hold": true})
	B.frame(g, mid.call(2), {"release": true})
	ok.call("провёл по трём: поровну", B.grid.count("iron") == 3 and [B.cnt(0), B.cnt(1), B.cnt(2)] == [10, 10, 10] and B.held == "", [B.grid, B.num])
	B.clear()
	take_from.call("iron")
	B.frame(g, mid.call(0), {"right": true, "rhold": true})
	for i in [1, 2, 2, 5]:
		B.frame(g, mid.call(i), {"rhold": true})
	B.frame(g, mid.call(5), {})
	B.frame(g, mid.call(8), {"rhold": true})
	ok.call("провёл правой: по одной", [B.cnt(0), B.cnt(1), B.cnt(2), B.cnt(5), B.cnt(8)] == [1, 1, 1, 1, 0] and B.held_n == 26, [B.num, B.held_n])
	B._drop()	# материала не больше, чем есть
	S.iron = 2
	B.grid = B.GAP.duplicate()
	B.held = ""
	take_from.call("iron")
	for i in 5:
		tap.call(mid.call(i), true)
	ok.call("лишнего не положить", B.grid.count("iron") == 2 and B.held == "", B.grid)
	take_from.call("iron")
	ok.call("говорит, где взять", B.held == "" and B.note != "", B.note)
	S.iron = 30
	# ---- закрыл: всё цело
	g.pause.open = ""
	B.open(g, "anvil", Vector2(400, 300))
	ok.call("закрыл — сетка пуста, материал цел", B.grid == B.GAP and S.iron == 30)
	# ---- без чертежа булат не сковать
	S.plan = false
	ok.call("булат ждёт чертёж", B.lay(g, "bulat") and not B.take(g) and S.work.is_empty() and "Обсерватории" in B.note, B.note)
	S.plan = true
	# ---- зеркально, взять мышью, отковать
	B.grid = ["wood", "iron", "iron", "", "wood", "iron", "", "wood", ""]
	ok.call("зеркальный топор", B.made(g).get("key", "") == "my_axe")
	tap.call(B.OUT.get_center())
	ok.call("пошла ковка", g.pause.open == "" and S.work.get("id", "") == "my_axe" and S.iron == 30)
	for k in S.HITS:
		S.strike(g, true)
	ok.call("сковал", "my_axe" in g.kits_own and S.iron == 27 and int(Y.res["wood"]) == 17, [S.iron, Y.res])
	# ---- закалка: само оружие в середине
	g.Talents.points = 5
	B.open(g, "anvil", Vector2(400, 300))
	ok.call("закалка", B.lay(g, "+my_axe") and "k:my_axe" in B.grid and B.take(g))
	for k in S.HITS:
		S.strike(g, true)
	ok.call("ступень есть", int(S.temper.get("my_axe", 0)) == 1 and S.iron == 25)
	# ---- горн: чужое оружие
	g.hero.inv = [{"k": "food", "id": "non"}, {"k": "weapon", "id": "mace", "dur": 5}, {"k": "weapon", "id": "scatter", "dur": 5}]
	B.open(g, "horn", Vector2(400, 300))
	ok.call("плавит то, что положили", B.lay(g, "j:2") and B.take(g) and g.pause.open == "" and Y.Smelt.finish(g) and S.iron == 26 and g.hero.inv.size() == 2 and g.hero.inv[1]["id"] == "mace", g.hero.inv)
	B.open(g, "horn", Vector2(400, 300))
	ok.call("в горне осталась булава", B.recipes(g).filter(func(r): return r.has("melt")).size() == 1)
	# ---- казан: как ни положи; сумка полна — не варит
	g.hero.inv = []
	B.open(g, "kazan", Vector2(400, 300))
	B.grid = ["un", "", "piyoz", "", "gosht", "", "piyoz", "", ""]
	ok.call("манты", B.made(g).get("key", "") == "manty")
	for i in g.pause.room(g):
		g.hero.inv.append({"k": "weapon", "id": "wood_axe", "dur": 5, "max": 5, "src": ""})
	ok.call("сумка полна", not B.take(g) and g.den.cook.is_empty() and "сумке" in B.note, B.note)
	g.hero.inv = []
	ok.call("варит", B.take(g) and g.den.cook.get("rec", "") == "manty" and g.pause.open == "")
	var meat: int = g.larder["gosht"]
	g.den.finish_cook(g, true)
	ok.call("сварил", g.hero.inv.size() == 3 and g.larder["gosht"] == meat - 1, g.hero.inv)
	g.larder = {}
	B.open(g, "kazan", Vector2(400, 300))
	B.look["kazan"] = "plov"
	B.note_t = 0.0
	ok.call("пусто: говорит, где взять", "Базаре" in B.hint(g), B.hint(g))
	# мимо окна — закрыть
	ok.call("щелчок мимо закрывает", not B.frame(g, Vector2(10, 10), {"press": true}))
	g.pause.open = ""
	return "bench ok=%s %s" % [bad.is_empty(), "; ".join(bad)]
