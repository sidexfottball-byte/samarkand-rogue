extends RefCounted
# Большие стопки: --scn --district=city --only=bulk_test
# В горн кладут сколько хочешь и плавят разом, верстак делает пачкой, казан варит порциями, книга раскладывает сама.
static func run(g) -> String:
	var bad := []
	var ok := func(what: String, good: bool, more = "") -> void:
		if not good:
			bad.append("%s %s" % [what, str(more)])
	var B = g.pause.Bench
	var Y = g.Yard
	var S = Y.Smelt
	Y.restore(null)
	S.restore(null)
	g.save_path = "user://bulk_test.json"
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
	Y.bag = {}
	g.smithy.bag = 0
	g.smithy.iron = 0
	for r in Y.res:
		Y.res[r] = 0
	var at := Vector2(400, 300)
	var mid := func(i: int) -> Vector2: return B.cell_box(i).get_center()
	var click := func(p: Vector2, shift := false) -> void:
		B.frame(g, p, {"press": true, "hold": true, "shift": shift}, 0.02)
		B.frame(g, p, {"release": true}, 0.02)
	var from := func(id: String) -> void: click.call(B.stock_box(B.stock(g).find(id)).get_center())
	# ---- горн руками: вся руда в одну клетку, весь уголь в другую
	Y.res["ore"] = 60
	Y.res["coal"] = 20
	B.open(g, "horn", at)
	from.call("ore")
	click.call(mid.call(1))
	ok.call("без топлива не плавит", B.made(g).is_empty() and "угля" in B.hint(g), B.hint(g))
	from.call("coal")
	click.call(mid.call(7))
	var r: Dictionary = B.made(g)
	ok.call("тридцать слитков", int(r.get("n", 0)) == 30 and B.cnt(1) == 60 and B.cnt(7) == 20, r)
	click.call(B.OUT.get_center())
	ok.call("пошло дело", S.on() and int(S.job["n"]) == 30 and g.pause.open == "", S.job)
	var sec := 0.0
	while S.on() and sec < 60.0:
		g.inp["move"] = Vector2.ZERO
		g.inp["interact"] = S.job["pour"] < 0.0 and S.job["heat"] < 0.72
		g.den.update(g, 0.05)
		sec += 0.05
	g.inp["interact"] = false
	ok.call("расплавил всё за раз", g.smithy.iron == 30 and Y.res["ore"] == 0 and Y.res["coal"] == 10, [g.smithy.iron, Y.res])
	ok.call("и недолго", sec < 12.0, sec)
	# ---- положил часть: лишнее цело
	Y.res["ore"] = 11
	Y.res["wood"] = 9
	B.open(g, "horn", at)
	B.grid[0] = "ore"
	B.num[0] = 7
	B.grid[4] = "wood"
	B.num[4] = 5
	ok.call("плавит, сколько положил", int(B.made(g).get("n", 0)) == 3 and B.take(g) and S.job["fuel"] == "wood" and int(S.job["n"]) == 3, S.job)
	S.finish(g)
	ok.call("остальное цело", Y.res["ore"] == 5 and Y.res["wood"] == 6 and g.smithy.iron == 33, Y.res)
	# ---- книга: щелчок, ещё щелчок, Shift
	Y.res["ore"] = 40
	Y.res["wood"] = 0
	Y.res["coal"] = 9
	B.open(g, "horn", at)
	var row: Vector2 = B.row_box(0).get_center()
	click.call(row)
	ok.call("щелчок: один слиток", int(B.made(g).get("n", 0)) == 1, B.made(g))
	click.call(row)
	ok.call("ещё щелчок: два", int(B.made(g).get("n", 0)) == 2, [B.grid, B.num])
	click.call(row, true)
	ok.call("Shift: на всё", int(B.made(g).get("n", 0)) == 20 and B.left(g, "ore") == 0, [B.grid, B.num])
	B.close_up()
	# ---- уголь пачкой
	Y.res["wood"] = 40
	Y.res["coal"] = 0
	B.open(g, "horn", at)
	ok.call("сорок углей", B.lay(g, "coal", 999) and int(B.made(g).get("n", 0)) == 40 and B.take(g) and S.finish(g) and Y.res["coal"] == 40 and Y.res["wood"] == 0, Y.res)
	# ---- чужое оружие разом
	g.hero.inv = [{"k": "weapon", "id": "sabre", "dur": 5, "max": 9}, {"k": "food", "id": "non"}, {"k": "weapon", "id": "mace", "dur": 5, "max": 9}]
	var was: int = g.smithy.iron
	B.open(g, "horn", at)
	B.grid[0] = "j:0"
	B.grid[1] = "j:2"
	ok.call("два клинка разом", B.take(g) and S.finish(g) and g.smithy.iron == was + 2 and g.hero.inv.size() == 1 and g.hero.inv[0]["k"] == "food", g.hero.inv)
	# ---- верстак: кирпич пачкой, потом по одному
	g.hero.inv = []
	for m in ["wood", "clay", "stone", "brick"]:
		Y.res[m] = 100
	B.open(g, "bench", at)
	var rec: Dictionary = B.recipes(g).filter(func(q): return q["key"] == "brick")[0]
	ok.call("разложил на пять", B.lay(g, "brick", 5) and B.sets(B.made(g)) == 5, [B.grid, B.num])
	var bricks: int = Y.have(g, "brick")
	var need := {}
	for id in rec["plan"]:
		if id != "":
			need[id] = rec["plan"].count(id)
	var had := {}
	for id in need:
		had[id] = B.have(g, id)
	click.call(B.OUT.get_center())
	ok.call("щелчок: одна", Y.have(g, "brick") == bricks + int(rec["n"]) and B.sets(B.made(g)) == 4, [B.grid, B.num])
	click.call(B.OUT.get_center(), true)
	ok.call("Shift: остальные", Y.have(g, "brick") == bricks + 5 * int(rec["n"]) and B.grid == B.GAP, [Y.have(g, "brick"), B.grid])
	ok.call("цена честная", need.keys().all(func(id): return B.have(g, id) == had[id] - 5 * need[id]), [had, need])
	# ---- бурдюк один, сколько ни положи
	var once: Array = B.recipes(g).filter(func(q): return q["key"] == "skin")
	if not once.is_empty():
		for i in 30:
			g.Pouch.pick(g, "herb:jun", 1)
		g.smithy.iron = 30
		if B.lay(g, "skin", 3):
			var j: int = B.have(g, "jun")
			B.take(g, true)
			ok.call("второй бурдюк не сделать", B.have(g, "jun") == j - once[0]["plan"].count("jun"), [j, B.have(g, "jun")])
	B.close_up()
	# ---- наковальня берёт только своё
	Y.res["wood"] = 20
	g.smithy.iron = 20
	g.kits_own = ["sling"]
	g.kit = "sling"
	B.open(g, "anvil", at)
	B.grid = ["iron", "", "", "iron", "", "", "wood", "", ""]
	B.num = [8, 0, 0, 8, 0, 0, 5, 0, 0]
	ok.call("куёт из стопок", B.take(g))
	for k in g.smithy.HITS:
		g.smithy.strike(g, true)
	ok.call("ушло только нужное", g.smithy.iron == 18 and Y.res["wood"] == 19, [g.smithy.iron, Y.res["wood"]])
	# ---- казан: три порции, пригорела одна
	for id in g.INGREDIENTS:
		g.larder[id] = 9
	g.hero.inv = []
	B.open(g, "kazan", at)
	ok.call("три порции", B.lay(g, "manty", 3) and B.take(g) and int(g.den.cook["x"]) == 3, g.den.cook)
	var meat: int = g.larder["gosht"]
	var one: int = g.den.RECIPES["manty"]["need"]["gosht"]
	g.den.finish_cook(g, true)
	ok.call("сварил три", g.larder["gosht"] == meat - 3 * one and g.hero.inv.size() == 3 * int(g.den.RECIPES["manty"]["count"]), g.hero.inv.size())
	g.hero.inv = []
	B.open(g, "kazan", at)
	B.lay(g, "manty", 2)
	B.take(g)
	meat = g.larder["gosht"]
	g.den.finish_cook(g, false)
	ok.call("пригорела одна", g.larder["gosht"] == meat - one)
	return "bulk ok=%s %s" % [bad.is_empty(), "; ".join(bad)]
