extends RefCounted
# Отмычки и материал оружия (26.12): picks.gd, tiers.gd, matter.gd. --scn --district=city --only=tiers_test
const City := preload("res://tools/city_test.gd")


static func run(g) -> String:
	City.g = g
	City.bad = []
	var ok := City._say
	var P = g.Picks
	var T = g.Tiers
	var Y = g.Yard
	City._fresh("craft")
	var h = g.hero
	h.inv = []
	h.weapon = null
	# ---- замок: без отмычки никак, вскрыл — одной меньше
	var chest: Dictionary = City._find("craft", "chest", "kind")
	var spot: Vector2 = chest["pos"] + Vector2(0, 36)
	var open := func() -> void:
		City._put(spot)
		g.hero.pick = null
		var tg: Dictionary = g._interact_target()
		if tg.get("type", "") == "chest":
			g._interact()
	var crack := func(good: bool) -> void:
		for i in 12:
			if h.pick == null:
				return
			h.pick["pos"] = h.pick["zone"] if good else fposmod(h.pick["zone"] + 0.5, 1.0)
			h.pick["dir"] = 0.0
			g.inp["interact"] = true
			g._update_pick(0.0)
			g.inp["interact"] = false
	Y.picks = 0
	Y.pick_lv = 0
	Y.pick_wear = 0
	open.call()
	ok.call("без отмычки не вскрыть", h.pick == null and "нет отмычек" in String(g._interact_target().get("label", "")), g._interact_target().get("label", ""))
	Y.picks = 3
	open.call()
	ok.call("с отмычкой можно", h.pick != null and int(h.pick["pins"]) == int(chest["pins"]))
	crack.call(false)
	ok.call("сломалась", h.pick == null and Y.picks == 2 and not chest["taken"], Y.picks)
	open.call()
	crack.call(true)
	ok.call("вскрыл и стёрлась", chest["taken"] and Y.picks == 1, [chest["taken"], Y.picks])
	Y.pick_lv = 1
	P.used(g)
	ok.call("стальная служит дважды", Y.picks == 1 and P.pins(g, 3) == 2 and P.pins(g, 1) == 1)
	P.used(g)
	ok.call("и стёрлась", Y.picks == 0)
	var keep: Dictionary = JSON.parse_string(JSON.stringify(Y.data()))
	Y.restore(keep)
	ok.call("в записи", Y.picks == 0 and Y.pick_lv == 1)
	keep.erase("pick_lv")
	Y.restore(keep)
	ok.call("старой записи дали запас", Y.picks == P.START and Y.pick_lv == 0, Y.picks)
	# ---- у кого какое оружие
	var home: Dictionary = {}
	for place in ["craft", "slums"]:
		var at: Vector2 = (g.town.cell_off(place) + Vector2(30, 24)) * 48.0
		for i in 60:
			var e = g._enemy("guard", 5.0, 5.0, [])
			g.enemies.erase(e)
			e.pos = at + Vector2(i * 7, 0)
			e.wid = "sabre"
			home[place + ":" + T.mat(T.arm(g, e))] = true
	ok.call("в городе только дерево, в Трущобах камень и железо", home.keys().size() == 3 and home.has("craft:wood") and home.has("slums:stone") and home.has("slums:"), home.keys())
	var e = g._enemy("guard", 0.0, 0.0, [])
	e.pos = h.pos + Vector2(60, 0)
	e.wid = "spear"
	e.mat = "wood"
	g._kill_enemy(e, false)
	var fell: Array = g.props.filter(func(p): return p.get("wid", "") == "wood_spear")
	ok.call("выпало деревянное", fell.size() == 1 and fell[0]["label"] == "Деревянное копьё")
	# ---- слабее, но приёмы те же
	for k: String in T.KIN:
		for m: String in T.MATS:
			var id: String = m + "_" + k
			if m == "copper":      # у меди свои удары: copper_test.gd
				continue
			h.weapon = {"id": id, "dur": 5, "max": 5, "src": "guard"}
			h.holster = false
			ok.call("приём " + id, g.Feats.id(g) == k and g.WEAPONS[id]["range"] == g.WEAPONS[k]["range"] and g.runes.held(g) == id)
			ok.call("товар " + id, g.GOODS.has(id))
			var a: Image = g.Pix.fine(String(g.WEAPONS[k]["spr"]))
			ok.call("цвет " + id, a.get_size() == g.Pix.fine(T.spr(g, id)).get_size() and a.get_data() != g.Pix.fine(T.spr(g, id)).get_data())
	ok.call("дерево слабее", g.WEAPONS["wood_sabre"]["dmg"] < g.WEAPONS["sabre"]["dmg"] and g.WEAPONS["wood_sabre"]["max"] < g.WEAPONS["stone_sabre"]["max"] and g.WEAPONS["stone_sabre"]["max"] < g.WEAPONS["sabre"]["max"])
	# ---- кузница: каждое куётся и ложится в сумку
	h.weapon = null
	g._enter_lair()
	g.scene = null
	h = g.hero
	h.inv = []
	h.weapon = null
	var S = g.smithy
	var forge := func(id: String) -> void:
		for r in S.todo(g):
			if r["id"] == id and r.has("make"):
				S.bag = 0
				S.iron = 30
				Y.res = {"wood": 30, "clay": 0, "brick": 0, "stone": 30, "copper": 30}
				ok.call("начал " + id, S.start(g, r))
				for i in S.HITS:
					S.strike(g, true)
				ok.call("цена " + id, S.iron == 30 - int(r["iron"]) and int(Y.res["wood"]) == 30 - int(r.get("wood", 0)) and int(Y.res["stone"]) == 30 - int(r.get("stone", 0)) and int(Y.res["copper"]) == 30 - int(r.get("copper", 0)), [S.iron, Y.res])
				return
		ok.call("нет чертежа " + id, false)
	for k in T.KIN:
		for id in ["wood_" + k, "stone_" + k] + (["copper_" + k] if k in T.COPPER else []) + ([k] if T.IRON.has(k) else []):
			h.inv = []
			forge.call(id)
			ok.call("сковал " + id, h.inv.size() == 1 and h.inv[0]["id"] == id and int(h.inv[0]["dur"]) > 0, h.inv)
	Y.picks = 0
	Y.pick_lv = 0
	forge.call("picks")
	ok.call("три отмычки", Y.picks == 3)
	forge.call("picks_up")
	forge.call("picks_up")
	ok.call("мастерские", Y.pick_lv == 2 and not S.todo(g).any(func(r): return r["id"] == "picks_up"), Y.pick_lv)
	h.inv = []
	for i in g.pause.room(g):
		h.inv.append({"k": "weapon", "id": "wood_axe", "dur": 5, "max": 5, "src": ""})
	ok.call("полной сумке не куём", not T.room(g, "wood_axe") and T.room(g, "picks"))
	# ---- в руке то же, что в сумке: дерево и камень видно и в покое, и в полёте
	h.inv = []
	h.blade_on = ""
	h.holster = false
	for k in T.KIN:
		for m in T.MATS:
			if not g.WEAPONS.has(m + "_" + k):
				continue
			h.weapon = {"id": m + "_" + k, "dur": 9, "max": 9, "src": ""}
			ok.call("в руке %s %s" % [m, k], g._arm_mat() == m)
			ok.call("красится %s %s" % [m, k], String(g.WEAPONS[k]["spr"]) in load("res://matter.gd").METAL)
	h.weapon = {"id": "wood_spear", "dur": 9, "max": 9, "src": ""}
	g.Javelin.out = {}
	g.Javelin.cast(g, "spear", 1)
	ok.call("летит деревянное", g.Javelin.out.get("mat", "") == "wood" and g.Javelin.title(g) == "Деревянное копьё", g.Javelin.out)
	g.Javelin.out = {}
	h.weapon = null
	# ---- в доме и в зале босса стража тоже с деревянным (31.12): карты города там нет
	City._fresh("craft")
	for key in ["bazaar", "palace", "slums"]:
		if g.houses.on:
			g.houses.leave(g, g.houses.home["at"], true)
		g.Bosses.beaten.erase(key)
		g.Bosses.go(g, key, g.hero.pos)
		var before: int = g.enemies.size()
		g.Bosses._call_men(g, 3, "shield", "mace")
		var men: Array = g.enemies.slice(before)
		var mats: Array = men.map(func(e): return T.mat_of(g, e))
		if key == "slums":
			ok.call("люди атамана: дерево или камень", men.size() == 3 and mats.all(func(m): return m in ["wood", "stone"]), mats)
		else:
			ok.call("люди у босса %s с деревянным" % key, men.size() == 3 and mats.all(func(m): return m == "wood") and men.all(func(e): return T.arm(g, e) == "wood_mace"), [mats, men.map(func(e): return T.arm(g, e))])
	g.houses.leave(g, g.houses.home["at"], true)
	g.Bosses.F = {}
	return "tiers ok=%s bad=%s" % [City.bad.is_empty(), " | ".join(City.bad)]
