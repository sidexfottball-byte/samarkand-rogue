extends RefCounted
# Логово 26.12: большой сундук из двух, перестановка вещи с места, верстак, ванная, рост комнат, инженерные комнаты.
static var g
static var bad := []


static func _ok(what: String, good: bool, more = "") -> void:
	if not good:
		bad.append("%s %s" % [what, str(more)])


static func _clean() -> void:
	for k in ["interact", "attack", "left_click", "throw", "steal2", "cover", "build", "build_hold", "switch", "bite", "map"]:
		g.inp[k] = false
	g.inp["move"] = Vector2.ZERO
	g.inp["num"] = 0
	g.inp["wheel"] = 0


static func _step(n := 1, dt := 0.05) -> void:
	for i in n:
		g.den.update(g, dt)


static func _reset() -> void:
	var Y = g.Yard
	g.city_on = true
	g.jail = null
	g.pen = []
	g.furn_stock = {}
	Y.building = false
	Y.restore(null)
	Y.Burrow.furnish(g)
	g._enter_lair()
	g.scene = null
	g.inspect = null
	g.jail = null
	g.den.crawl = 0.0
	g.bank = 9000
	for r in Y.res:
		Y.res[r] = 300
	g.smithy.iron = 100
	_clean()
	Y.Burrow.aim = Vector2(-9000, -9000)


static func run(game) -> String:
	g = game
	bad = []
	g.save_path = "user://lair_test.json"
	_reset()
	_chests()
	_reset()
	_move()
	_reset()
	_craft()
	_reset()
	_bath()
	_reset()
	_rooms()
	g.Yard.Burrow.aim = Vector2.INF
	g.Yard.building = false
	g.Yard.restore(null)
	return "lair ok=%s %s" % [bad.is_empty(), " | ".join(bad)]


static func _pile(id: String, n: int) -> Dictionary:
	var list := []
	for i in n:
		list.append({"id": id, "from": ""})
	return {"k": "loot", "id": id, "list": list}


static func _loot_id() -> String:
	for id in g.GOODS:
		if g.GOODS[id]["kind"] == "loot" or not g.GOODS[id]["kind"] in ["food", "weapon", "stuff", "dress", "armor", "skin", "scroll"]:
			return id
	return "non"


static func _chests() -> void:
	var U = g.Yard.Burrow
	var C = g.pause.Coffer
	var lot: Dictionary = U.lot
	var id := _loot_id()
	for x in [0, 1, 2]:
		lot["blocks"]["%d,4" % x] = [["chest_blue", "sunduk", "chest_iron"][x], 4]
	lot["blocks"]["3,6"] = ["cupboard", 3]
	lot["blocks"]["4,6"] = ["sunduk", 4]
	U.rebuild()
	_ok("пара", C.pair(lot, "0,4") == ["0,4", "1,4"] and C.pair(lot, "1,4") == ["0,4", "1,4"] and C.pair(lot, "2,4") == [], C.pair(lot, "1,4"))
	_ok("шкаф с сундуком нет", C.pair(lot, "3,6") == [] and C.pair(lot, "4,6") == [])
	lot["boxes"]["0,4"] = {"0": _pile(id, 3)}
	lot["boxes"]["1,4"] = {"5": _pile(id, 7)}
	var seen: Array = g.Stead.objects(g, lot).filter(func(o): return o["kind"] == "sunduk")
	_ok("один на двоих", seen.size() == 4 and seen[0]["info"] == "вещей: 10" and "большой" in seen[0]["verb"], seen.map(func(o): return [o["verb"], o["info"]]))
	C.open(g, lot, "1,4")
	_ok("48 ячеек", C.size() == 48 and C.page_of(true) == 48 and C.up(g, 0)["list"].size() == 3 and C.up(g, 29)["list"].size() == 7)
	# ячейки не налезают друг на друга и лежат в окне
	var boxes := []
	for top in [true, false]:
		for i in C.page_of(top):
			var r: Rect2 = C.box_of(top, i)
			_ok("в окне", C.frame_box().encloses(r) and not boxes.any(func(q): return q.intersects(r)) and not C.INFO2.intersects(r), [top, i, r])
			boxes.append(r)
	# мышью из левой половины в правую
	C.frame(g, C.box_of(true, 0).get_center(), {"press": true})
	C.frame(g, C.box_of(true, 40).get_center(), {})
	C.frame(g, C.box_of(true, 40).get_center(), {"release": true})
	_ok("переложил в другую половину", lot["boxes"]["1,4"].get("16", {}).get("list", []).size() == 3 and lot["boxes"]["0,4"].is_empty(), lot["boxes"])
	C.shut(g)
	_ok("пустая половина не хранится", not lot["boxes"].has("0,4") and lot["boxes"].has("1,4"))
	# набить доверху и сохранить
	C.open(g, lot, "0,4")
	for i in 48:
		C._half(i)
		lot["boxes"][C._half(i)[0]][C._half(i)[1]] = _pile(id, i + 1)
	C.shut(g)
	U.restore(JSON.parse_string(JSON.stringify(U.data())))
	lot = U.lot
	_ok("запомнил все 48", C.inside(lot, "0,4") == 48 * 49 / 2, C.inside(lot, "0,4"))
	# разъехались: каждая половина со своим
	var n: int = C.inside(lot, "0,4")
	var H = U.Furnish
	H.carry = "1,4"
	_ok("сдвинул половину", H.drop(g, Vector2i(8, 5)))
	_ok("ничего не пропало", C.pair(lot, "0,4") == [] and C.inside(lot, "0,4") + C.inside(lot, "8,5") == n, [C.inside(lot, "0,4"), C.inside(lot, "8,5")])
	_ok("картинка", g.Yard.B.tex("wide_sunduk").get_width() > 60)


static func _move() -> void:
	var Y = g.Yard
	var U = Y.Burrow
	var H = U.Furnish
	var lot: Dictionary = U.lot
	# коротко B: стройка, как раньше
	g.den.pos = U.foot(Vector2i(0, 0)) + Vector2(0, 14)
	_clean()
	g.inp["build"] = true
	g.inp["build_hold"] = true
	_step()
	_clean()
	_step(8)
	_ok("коротко: стройка", Y.building and H.carry == "" and not H.quick)
	g.inp["build"] = true
	_step()
	_clean()
	_ok("закрыл", not Y.building)
	# держит B у каждой вещи: она в руке
	for k in lot["blocks"].keys():
		if U.B.LIST[lot["blocks"][k][0]].has("hang"):
			continue
		var o := {"kind": "x", "pos": U.foot(U.cell(k)) - Vector2(0, 14)}
		_ok("берётся " + k, H.by_hand(o) == k)
	for kind in ["trunk", "lessons", "rug"]:
		_ok("берётся " + kind, H.by_hand({"kind": kind, "pos": Vector2.ZERO}) == "@" + kind)
	g.inp["build"] = true
	g.inp["build_hold"] = true
	_step()
	g.inp["build"] = false
	_step(8)
	_ok("взял стойку", H.quick and H.carry == "0,0" and Y.building, [H.carry, H.quick])
	_clean()
	U.aim = U.box(Vector2i(9, 2)).get_center() + Vector2(0, 48 * 4)
	g.inp["left_click"] = true
	g.inp["attack"] = true
	_step()
	_clean()
	_ok("поставил и пошёл дальше", not Y.building and not H.quick and H.carry == "" and lot["blocks"].get("9,6", [""])[0] == "rack" and not lot["blocks"].has("0,0"), lot["blocks"].keys())
	# ПКМ: осталось как было
	g.den.pos = U.foot(Vector2i(9, 6)) + Vector2(-40, 0)
	g.inp["build"] = true
	g.inp["build_hold"] = true
	_step()
	g.inp["build"] = false
	_step(8)
	_ok("снова взял", H.carry == "9,6", H.carry)
	_clean()
	g.inp["throw"] = true
	_step()
	_clean()
	_ok("отменил", not Y.building and lot["blocks"]["9,6"][0] == "rack")
	U.aim = Vector2(-9000, -9000)


static func _craft() -> void:
	var U = g.Yard.Burrow
	var B = g.pause.Bench
	var J = B.Joiner
	_ok("верстак стоит с начала", U.lot["blocks"].values().any(func(b): return b[0] == "workbench"))
	g.Needs.skin = false
	g.clothes_own.erase("felt")
	g.pantry = []
	for i in 60:
		g.pantry.append({"id": "jun", "day": g.day_n})
	g.hero.inv = []
	B.open(g, "bench", Vector2(400, 300))
	# чертежи не путаются, материала не меньше, чем вернёт разборка
	var seen := {}
	for r in B.recipes(g):
		var a := str(B._corner(r["plan"]))
		var b := str(B._corner(B._flip(B._corner(r["plan"]))))
		_ok("свой чертёж " + r["key"], not seen.has(a) and not seen.has(b), seen.get(a, seen.get(b, "")))
		seen[a] = r["key"]
		seen[b] = r["key"]
		B.grid = r["plan"].duplicate()
		_ok("узнал " + r["key"], B.made(g).get("key", "") == r["key"], B.made(g).get("key", ""))
		_ok("слова " + r["key"], r["name"] != "" and r["tip"] != "")
	for id in g.Pouch.Hoard.kinds():      # в стройке вещей не купить: у каждой должен быть чертёж
		_ok("есть чертёж " + id, B.recipes(g).any(func(r): return r.get("block", "") == id))
	_ok("много всего", B.recipes(g).size() >= 40, B.recipes(g).size())
	# каждую вещь можно взять, материал ушёл ровно по чертежу
	for r in B.recipes(g):
		if r.has("raw") and not r["key"].begins_with("picks"):
			g.hero.inv = []
		var was := {}
		for m in J.GOODS:
			was[m] = J.have(g, m)
			if was[m] < 12:
				if m == "jun":
					for i in 20: g.pantry.append({"id": "jun", "day": g.day_n})
				elif m == "iron": g.smithy.iron += 50
				elif m == "oil": g.larder["oil"] = int(g.larder.get("oil", 0)) + 50
				else: g.Yard.res[m] += 100
				was[m] = J.have(g, m)
		var stock: int = g.Yard.stock(g, r["block"]) if r.has("block") else 0
		_ok("разложил " + r["key"], B.lay(g, r["key"]))
		_ok("взял " + r["key"], B.take(g) and g.pause.open == "craft", B.note)
		for m in J.GOODS:
			var back: int = int(r["n"]) if r["key"] == m else 0
			_ok("цена " + r["key"], J.have(g, m) == was[m] - r["plan"].count(m) + back, [m, was[m], J.have(g, m)])
		if r.has("block"):
			_ok("в запасе " + r["key"], g.Yard.stock(g, r["block"]) == stock + int(r["n"]))
	_ok("бурдюк и войлок", g.Needs.skin and "felt" in g.clothes_own)
	B.close_up()
	g.pause.open = ""
	# сделал сундук — поставил даром
	var lot: Dictionary = U.lot
	var coins: int = g.bank
	_ok("ставится даром", g.Yard.put(g, lot, Vector2i(0, 5), "sunduk") and g.bank == coins and lot["blocks"]["0,5"][0] == "sunduk")
	_ok("скамья из запаса", g.Yard.put(g, lot, Vector2i(3, 6), "table_low") and g.bank == coins)
	var n: int = g.Yard.stock(g, "table_low")
	_ok("разобрал — вещь в запасе, не монеты", g.Yard.take(g, lot, Vector2i(3, 6)) and g.bank == coins and g.Yard.stock(g, "table_low") == n + 1)
	# старое сохранение без верстака: встаёт один раз
	var old: Dictionary = JSON.parse_string(JSON.stringify(U.data()))
	old.erase("bench")
	for k in old["blocks"].keys():
		if old["blocks"][k][0] == "workbench":
			old["blocks"].erase(k)
	U.restore(old)
	U.furnish(g)
	_ok("старому сохранению верстак", U.lot["blocks"].values().filter(func(b): return b[0] == "workbench").size() == 1)
	var kept: Dictionary = JSON.parse_string(JSON.stringify(U.data()))
	for k in kept["blocks"].keys():
		if kept["blocks"][k][0] == "workbench":
			kept["blocks"].erase(k)
	U.restore(kept)
	U.furnish(g)
	_ok("второй раз не ставит", not U.lot["blocks"].values().any(func(b): return b[0] == "workbench"))


static func _bath() -> void:
	var U = g.Yard.Burrow
	U.lot["blocks"]["3,6"] = ["tub", 3]
	U.rebuild()
	g.Tub.Wash.last = g.day_n - 12
	g.Tub.Wash.soaped = false
	_ok("пахнет", g.Tub.Wash.smell(g) == 2)
	g.den.pos = U.foot(Vector2i(4, 6)) + Vector2(10, -14)
	var was: Vector2 = g.den.pos
	var coins: int = g.bank
	_step()
	_ok("под рукой купель", g.Stead.near.get("kind", "") == "tub", g.Stead.near.get("kind", ""))
	g.inp["interact"] = true
	_step()
	_clean()
	_ok("залез", g.Tub.on())
	_step(20)
	_ok("ещё моется", g.Tub.on() and g.Tub.Wash.smell(g) == 2)
	_step(90)
	_ok("чистый и даром", g.Tub.on() and g.Tub.Wash.fresh(g) and g.bank == coins)
	g.inp["move"] = Vector2.RIGHT
	_step()
	_clean()
	_ok("вылез", not g.Tub.on() and g.den.pos.distance_to(was) < 30.0)


static func _rooms() -> void:
	var U = g.Yard.Burrow
	var W = U.Rooms
	var G = U.Grow
	# все комнаты не налезают друг на друга, а вещи стоят на своём полу
	for a in W.LIST:
		_ok("в пределах " + a["id"], U.RANGE.encloses(a["room"]))
		for b in W.LIST:
			_ok("не налезают %s %s" % [a["id"], b["id"]], a["id"] == b["id"] or not a["room"].grow(1).intersects(b["room"]))
	g.bank = 20000
	_ok("ванная и машинный зал рядом", ["bath", "machine"].all(func(id): return W.near().any(func(r): return r["id"] == id)))
	for id in ["bath", "machine"]:
		var d: Dictionary = W.doors(g).filter(func(q): return q["id"] == id)[0]
		g.den.pos = d["pos"] + Vector2(34 if id == "bath" else -34, 0)
		_ok("можно подойти " + id, U.clear_at(g.den.pos), g.den.pos)
		_step()
		_ok("лаз под рукой " + id, g.Stead.near.get("id", "") == id, g.Stead.near)
		g.inp["interact"] = true
		_step()
		_clean()
		_ok("открылась " + id, W.done(id))
	# пешком через боковой проход
	g.den.pos = U.foot(Vector2i(-7, 4)) + Vector2(0, -14)
	g.inp["move"] = Vector2.LEFT
	_step(24)
	_ok("дошёл до ванной", U.at(g.den.pos).x <= -12, U.at(g.den.pos))
	_clean()
	g.den.pos = U.foot(Vector2i(19, 2)) + Vector2(0, -14)
	g.inp["move"] = Vector2.RIGHT
	_step(24)
	_ok("дошёл до машинного зала", U.at(g.den.pos).x >= 23, U.at(g.den.pos))
	_clean()
	for id in ["bed", "guest", "vault", "garden", "music", "store", "plant", "boiler", "trophies"]:
		_ok("открыть " + id, W.open(g, id))
	for r in W.LIST:
		for q in r["in"]:
			_ok("стоит %s %s" % [r["id"], q[0]], U.lot["blocks"].get(U.key(Vector2i(q[1], q[2])), [""])[0] == q[0])
	# каждую комнату можно раздвинуть хоть в одну сторону
	for id in G.ids():
		_ok("раздвинуть " + id, G.SIDES.any(func(s): return G.tight(g, id, s) == ""), G.SIDES.map(func(s): return G.tight(g, id, s)))
		_ok("слова " + id, G.title(id) != "" and G.GOOD.has(id) and G.gives(id, 2) != G.gives(id, 3))
	# мышью: спальня влево
	var was: Rect2i = G.rect("bed")
	U.lot["blocks"]["-8,8"] = ["mask", 1]
	g.Yard.building = true
	for i in g.Yard.tabs().size():
		if g.Yard.tabs()[i][0] == "Комнаты":
			g.Yard.tab = i
	g.Yard.pick = g.Yard.tabs()[g.Yard.tab][1].find("widen")
	U.aim = U.box(Vector2i(-8, 11)).get_center() - Vector2(18, 0)
	g.inp["left_click"] = true
	g.inp["attack"] = true
	var coins: int = g.bank
	_step()
	_clean()
	_ok("отъехала", G.rect("bed") == Rect2i(was.position - Vector2i(1, 0), was.size + Vector2i(1, 0)) and U.open(Vector2i(-9, 10)) and g.bank == coins - 12, [G.rect("bed"), coins - g.bank])
	_ok("пол тот же", U.lot["floors"]["-9,10"] == U.lot["floors"]["-8,10"])
	_ok("вверх: картина едет со стеной", G.widen(g, "bed", Vector2i.UP) and U.lot["blocks"].get("-8,7", [""])[0] == "mask" and not U.lot["blocks"].has("-8,8"), U.lot["blocks"].get("-8,8"))
	_ok("арка на месте", W.things().size() == 9, W.things().size())
	_ok("в чужую комнату нельзя", G.tight(g, "kitchen", Vector2i.RIGHT).begins_with("За стеной") and not G.widen(g, "kitchen", Vector2i.RIGHT))
	_ok("туннель держит", G.tight(g, "hall", Vector2i.UP) == "Туннель обвалится")
	for i in 30:
		if G.tight(g, "music", Vector2i.DOWN) == "":
			G.widen(g, "music", Vector2i.DOWN)
	_ok("не больше свода", G.rect("music").size.y == G.MOST.y, G.rect("music"))
	_ok("сам не копал", U.untouched())
	# улучшить: деньги, ступень, польза
	g.Yard.pick = g.Yard.tabs()[g.Yard.tab][1].find("grade")
	U.aim = U.box(Vector2i(5, 5)).get_center()
	var cap: int = g._bank_cap()
	coins = g.bank
	for i in 3:
		g.inp["left_click"] = true
		g.inp["attack"] = true
		_step()
		_clean()
	_ok("зал третьей ступени", G.grade("hall") == 3 and g.bank == coins - 420 and g._bank_cap() == cap + 500, [G.grade("hall"), coins - g.bank])
	g.Yard.building = false
	for id in G.ids():
		while G.grade(id) < 3:
			_ok("улучшить " + id, G.better(g, id))
			if G.poor(g, id).begins_with("Не хватает"):
				break
			for r in g.Yard.res:
				g.Yard.res[r] = 300
			g.smithy.iron = 100
	_ok("все по три", G.ids().all(func(id): return G.grade(id) == 3))
	g.Tub.Wash.clean(g)
	_ok("чистота дольше", g.Tub.Wash.last == g.day_n + 4)
	_ok("горн без железа", g.smithy.slack() > g.smithy.SLACK)
	var many: int = g.pantry.size()
	coins = g.bank
	G.morning(g)
	_ok("утром плоды", g.pantry.size() == many + 2)
	g.bank = 0
	G.morning(g)
	_ok("гости платят", g.bank == 20)
	g.bank = 9000
	# сохранение: размеры, ступени, битое отброшено, старое открывается
	var saved = JSON.parse_string(JSON.stringify(U.data()))
	var bed: Rect2i = G.rect("bed")
	U.restore(saved)
	_ok("запомнил", G.rect("bed") == bed and G.grade("store") == 3 and G.rect("music").size.y == G.MOST.y)
	var broken: Dictionary = saved.duplicate(true)
	broken["grown"] = {"bed": [0, 0, 400, 2], "guest": "x", "нет": [1, 1, 2, 2]}
	broken["grades"] = {"bed": 77, "guest": "x", "нет": 3}
	broken["mine"] = {"my0": [900, 0, 4, 4], "zz": [0, 0, 2, 2]}
	U.restore(broken)
	_ok("битое отброшено", G.rect("bed") == was and G.grade("bed") == 3 and G.grade("guest") == 1 and U.lot["mine"].is_empty())
	for k in ["grown", "grades", "mine", "bench"]:
		saved.erase(k)
	U.restore(saved)
	_ok("старое открылось", G.rect("bed") == was and G.grade("bed") == 1 and U.lot["blocks"].size() == saved["blocks"].size())
	# своя комната, вырытая мышью, тоже растёт
	_reset()
	_ok("вырыл свою", g.Annex.build(g, Rect2i(0, -6, 4, 6)) or g.Annex.why(g, Rect2i(0, -6, 4, 6)) != "", g.Annex.why(g, Rect2i(0, -6, 4, 6)))
	_step(60)
	var own: Array = G.ids().filter(func(id): return String(id).begins_with("my"))
	_ok("своя комната в списке", own.size() == 1 and G.at(Vector2i(1, -4)) == own[0], [own, U.lot["mine"]])
	if not own.is_empty():
		_ok("своя растёт", G.widen(g, own[0], Vector2i.UP) and G.better(g, own[0]) and G.rect(own[0]).size.y == 7)
	U.restore(JSON.parse_string(JSON.stringify(U.data())))
	_ok("своя помнится", G.grade("my0") == 2 and G.rect("my0").size.y == 7, U.lot["mine"])
