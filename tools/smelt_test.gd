extends RefCounted
# Руда и плавка: --scn --district=city --only=smelt_test
# Жила даёт руду, лоток моет, горн плавит на дровах и угле, уголь жгут из дерева, оружие плавится, старое железо цело, медь на провода.
static var g
static var bad := []
static var S
static var Y
static var U


static func _ok(what: String, yes, more = "") -> void:
	if not yes:
		bad.append("%s %s" % [what, str(more)])


static func _clear() -> void:
	for k in ["interact", "attack", "left_click", "throw", "steal2", "cover", "build", "switch", "bite", "map"]:
		g.inp[k] = false
	g.inp["move"] = Vector2.ZERO


static func _empty() -> void:
	for r in Y.res: Y.res[r] = 0
	Y.bag = {}
	g.smithy.iron = 0
	g.smithy.bag = 0
	g.hero.weapon = null
	g.hero.inv = []


# качать меха с умом, пока плавка не кончится. Вернёт, сколько секунд
static func _pump() -> float:
	var sec := 0.0
	while S.on() and sec < 40.0:
		var b: Vector2 = S.band()
		g.inp["interact"] = S.job["how"] != "wash" and S.job["pour"] < 0.0 and S.job["heat"] < (b.x + b.y) * 0.5 - 0.06
		g.den.update(g, 0.05)
		_clear()
		sec += 0.05
	return sec


static func _lay(key: String) -> bool:
	var B = g.pause.Bench
	B.open(g, "horn", g.den.pos + Vector2(48, 0))
	return B.lay(g, key, 999) and B.take(g)


static func run(game) -> String:
	g = game
	bad = []
	Y = g.Yard
	S = Y.Smelt
	U = Y.Burrow
	Y.restore(null)
	S.restore(null)
	g.city_on = true
	g.jail = null
	g._enter_lair()
	g.scene = null
	g.inspect = null
	g.den.crawl = 0.0
	_clear()
	_empty()
	# сырая: два куска и полено на слиток
	Y.res["ore"] = 5
	Y.res["wood"] = 9
	_ok("пошла плавка", _lay("melt:ore") and S.on() and g.pause.open == "" and int(S.job["n"]) == 2, S.job)
	_ok("пока ничего не ушло", Y.res["ore"] == 5 and Y.res["wood"] == 9)
	var slow := _pump()
	_ok("два слитка", g.smithy.iron == 2 and Y.res["ore"] == 1 and Y.res["wood"] == 7, [g.smithy.iron, Y.res])
	# отошёл: всё цело
	Y.res["ore"] = 4
	_lay("melt:ore")
	g.inp["move"] = Vector2.RIGHT
	g.den.update(g, 0.05)
	_clear()
	_ok("отошёл — всё цело", not S.on() and Y.res["ore"] == 4 and Y.res["wood"] == 7 and g.smithy.iron == 2)
	# перегрел: руда не пропала
	_lay("melt:ore")
	for i in 12:
		g.inp["interact"] = true
		g.den.update(g, 0.02)
		_clear()
	_ok("перегрел, но не потерял", S.on() and S.job["heat"] < 0.9 and Y.res["ore"] == 4, S.job)
	_pump()
	_ok("и доплавил", g.smithy.iron == 4 and Y.res["ore"] == 0, g.smithy.iron)
	# лоток: кусок в кусок, дроблёная первой
	Y.res["ore"] = 3
	Y.res["grit"] = 4
	S.wash(g, g.den.pos)
	_pump()
	_ok("промыл дроблёную", Y.res["pure"] == 4 and Y.res["grit"] == 0 and Y.res["ore"] == 3, Y.res)
	S.wash(g, g.den.pos)
	_pump()
	_ok("промыл сырую", Y.res["pure"] == 7 and Y.res["ore"] == 0, Y.res)
	# уголь: два полена — два угля, один уголь на три слитка и быстрее
	Y.res["wood"] = 5
	_ok("жжёт уголь", _lay("coal"))
	_pump()
	_ok("уголь вышел", Y.res["coal"] == 4 and Y.res["wood"] == 1, Y.res)
	_ok("чистая на угле", _lay("melt:pure") and S.job["fuel"] == "coal" and int(S.job["n"]) == 7, S.job)
	var fast := _pump()
	_ok("семь слитков за три угля", g.smithy.iron == 11 and Y.res["pure"] == 0 and Y.res["coal"] == 1, [g.smithy.iron, Y.res])
	_ok("на угле быстрее", fast < slow, [fast, slow])
	# медь
	Y.res["pure_cu"] = 2
	_lay("melt:pure_cu")
	_pump()
	_ok("медь", Y.res["copper"] == 2 and g.smithy.iron == 11, Y.res)
	var J = g.pause.Bench.Joiner
	J.make(g, J.recipes(g).filter(func(r): return r["key"] == "b:wire")[0])
	_ok("из меди три провода", g.Pouch.Hoard.all(g, "wire") == 3 and Y.res["copper"] == 1)
	# чужое оружие больше не плавится: железо только из руды
	_empty()
	g.hero.inv = [{"k": "weapon", "id": "sabre", "dur": 5, "max": 9}]
	_ok("клинок в горн не идёт", not _lay("j:0") or not S.on() and g.smithy.iron == 0 and g.hero.inv.size() == 1, S.job)
	g.pause.Bench.close_up()
	g.pause.open = ""
	g.hero.inv = []
	# без руды и дров не начать
	_empty()
	Y.res["ore"] = 4
	_ok("без дров нельзя", not S.start(g, "ore", g.den.pos) and not S.on())
	_empty()
	_ok("без руды нельзя", not S.start(g, "pure", g.den.pos) and not S.wash(g, g.den.pos))
	# сохранение: новое и старое
	for r in Y.Ore.ALL: Y.res[r] = 3
	Y.bag = {"ore": 2}
	g.smithy.iron = 17
	var d = JSON.parse_string(JSON.stringify(Y.data()))
	var on_back = JSON.parse_string(JSON.stringify(g.Pouch.data(g)))
	Y.restore(d)
	g.Pouch.restore(g, on_back)
	_ok("руда сохранилась", Y.Ore.ALL.all(func(r): return Y.res[r] == 3) and Y.bag.get("ore", 0) == 2, [Y.res, Y.bag])
	d["res"] = {"wood": 4, "clay": 1, "brick": 0, "stone": 2}
	Y.restore(d)
	_ok("старое сохранение: железо цело, руды нет", g.smithy.iron == 17 and Y.res["wood"] == 4 and Y.res["ore"] == 0)
	# сундучок держит и руду
	_empty()
	for r in g.Pouch.MATS: g.Pouch._store(g, r, 7)
	var box := {}
	g.Pouch.spill(g, box)
	_ok("все стопки легли", box.size() == g.Pouch.MATS.size(), box.size())
	g.Pouch.gather(g, box)
	_ok("и вернулись", g.Pouch.MATS.all(func(r): return g.Pouch.store(g, r) == 7))
	# рисунки
	for r in Y.Ore.ALL:
		_ok("рисунок " + r, Y.Ore.icon(r) != null and Y.B.RES.has(r) and Y.B.TINT.has(r) and g.GOODS.has("mat:" + r))
	_ok("жила даёт руду", g.Works.KIND["ore"]["res"] == "ore" and int(g.Works.KIND["ore"]["n"]) == 2 and g.Works.KIND["ore_cu"]["res"] == "ore_cu")
	# плавить не дешевле, чем продать сырьём
	var P = Y.Ore.PRICE
	_ok("слиток дороже руды", 11 >= P["ore"][1] * 2 and 11 > P["pure"][1] and P["copper"][1] > P["ore_cu"][1] * 2)
	return "smelt ok=%s bad=%s" % [bad.is_empty(), str(bad)]
