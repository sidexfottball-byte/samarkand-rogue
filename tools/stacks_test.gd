extends RefCounted
# Стопки по 128, места в сумке, ячейка «Еда», сортировка, закалка любой вещи, уклон боссов (27.12). --scn --district=city --only=stacks_test
const City := preload("res://tools/city_test.gd")


static func run(g) -> String:
	City.g = g
	City.bad = []
	var ok := City._say
	var B = g.pause
	var C = B.Carry
	var M = g.Meals
	City._fresh("craft")
	var h = g.hero
	h.inv = []
	h.bag = []
	h.weapon = null
	# ---- стопки еды
	for i in 128:
		B.store_food(g, "non", false)
	ok.call("стопка — одно место", B.used(g) == 1 and h.inv.size() == 128)
	B.store_food(g, "non", false)
	var piles: Array = B.entries(g).filter(func(e): return e["k"] == "food")
	ok.call("дальше вторая", B.used(g) == 2 and piles.size() == 2 and piles[0]["refs"].size() == 128 and piles[1]["refs"].size() == 1, piles.size())
	while B.store_weapon(g, {"id": "wood_axe", "dur": 5, "max": 5, "src": ""}):
		pass
	ok.call("все видимые клетки рабочие", B.room(g) >= B.INV_CELLS and B.used(g) >= B.INV_CELLS, [B.used(g), B.INV_CELLS])
	ok.call("полна", B.used(g) == B.room(g) and not B.store_food(g, "samsa", false) and B.store_food(g, "non", false), [B.used(g), B.room(g)])
	# ---- материал: целая стопка каждого
	h.pets = []
	g.Yard.bag = {}
	g.smithy.bag = 0
	ok.call("дерево и камень", g.Yard.grab(g, "wood", 500) == 128 and g.Yard.grab(g, "stone", 500) == 128 and g.Yard.grab(g, "iron", 500) == 128)
	var kept: Dictionary = JSON.parse_string(JSON.stringify(g.Pouch.pack(g)))
	g.Pouch.restore(g, kept)
	ok.call("запись", g.Pouch.carried(g, "wood") == 128 and g.Pouch.carried(g, "iron") == 128, g.Yard.bag)
	# ---- сортировка: подряд с первой клетки, ничего не пропало
	h.inv = h.inv.slice(120)
	h.bag = [{"id": "atlas", "from": ""}]
	var seat := 23
	for it in h.inv:
		it["cell"] = seat
		seat -= 1
	var total: int = h.inv.size()
	C.sort(B, g)
	var list: Array = B.entries(g)
	var at: Dictionary = B._inventory_layout(list)["at"]
	var kinds := []
	for i in at.size():
		ok.call("клетка %d" % i, at.has(i))
		kinds.append(list[at[i]]["k"])
	ok.call("порядок", kinds.rfind("weapon") < kinds.find("food") and kinds.rfind("food") < kinds.find("pouch") and kinds.rfind("pouch") < kinds.find("loot") and h.inv.size() == total, kinds)
	# ---- ячейка «Еда»: проголодался и съел сам, новая такая же ложится туда
	h.inv = [{"k": "food", "id": "non", "bad": false, "pin": true}, {"k": "food", "id": "samsa", "bad": false}]
	ok.call("места не занимает", B.used(g) == 1)
	B.store_food(g, "non", false)
	ok.call("к своим", h.inv[-1].get("pin", false))
	g.enemies = []
	h.atk_t = 0.0
	h.hide = null
	M.stop(g)
	g.hunger = 90.0
	M.wait = 0.0
	M.auto(g, 0.1)
	ok.call("сыт — не ест", h.inv.size() == 3 and not M.on())
	g.hunger = 30.0
	M.wait = 0.0
	M.auto(g, 0.1)
	ok.call("проголодался — ест", h.inv.size() == 2 and M.on() and g.hunger > 30.0 and h.inv.any(func(it): return it["id"] == "samsa"), [h.inv, g.hunger])
	M.stop(g)
	h.inv = [{"k": "food", "id": "samsa", "bad": false}]
	g.hunger = 30.0
	M.wait = 0.0
	M.auto(g, 0.1)
	ok.call("не из ячейки — не трогает", h.inv.size() == 1)
	# ---- закалка: любая вещь, у обоих кузнецов
	h.weapon = {"id": "sabre", "dur": 9, "max": 30, "src": ""}
	h.holster = false
	h.inv = [{"k": "weapon", "id": "stone_axe", "dur": 5, "max": 16, "src": ""}]
	g.clothes_own = ["mail"]
	g.Talents.armor = {}
	g.smithy.temper = {}
	g.smithy.bag = 60
	h.coins = 5000
	for deep: bool in [false, true]:
		var talk: Callable = g.deep.Strata.talk.bind(g) if deep else g.Masters.smith.bind(g)
		var tag := "привал " if deep else "город "
		for want in ["Каменный топор", "Кольчуга"]:
			var id := "stone_axe" if want == "Каменный топор" else "mail"
			var was: int = g.Masters.Hone.step(g, id)
			var page: Dictionary = talk.call()["opts"].filter(func(o): return o["t"] == "Выбрать другую вещь")[0]["act"].call()
			var row := []
			for k in 4:
				row = page["opts"].filter(func(o): return o["t"] == want)
				if not row.is_empty() or not page["opts"].any(func(o): return o["t"] == "Ещё вещи"):
					break
				page = page["opts"].filter(func(o): return o["t"] == "Ещё вещи")[0]["act"].call()
			ok.call(tag + "в списке " + want, row.size() == 1 and page["opts"].size() <= 6, page["opts"].map(func(o): return o["t"]))
			if row.size() == 1:
				var it: Dictionary = row[0]["act"].call()["opts"].filter(func(o): return String(o["t"]).begins_with("Закалить") or String(o["t"]).begins_with("Укрепить"))[0]
				ok.call(tag + "можно " + want, it.get("off", "") == "", [it["t"], it.get("off", "")])
				it["act"].call()
				ok.call(tag + "закалил " + want, g.Masters.Hone.step(g, id) == was + 1, [g.smithy.temper, g.Talents.armor])
	# ---- цены
	for k in ["dagger", "sabre", "spear", "mace", "axe", "twin", "flail"]:
		ok.call("камень дороже дерева " + k, g._ask_price("stone_" + k) >= 4 * g._ask_price("wood_" + k))
		if g.GOODS.has(k):
			ok.call("железо дороже камня " + k, g._ask_price(k) > g._ask_price("stone_" + k))
	# ---- босс уходит из-под удара, оглушённый не уходит, побитый падает
	h.weapon = null
	h.inv = []
	var S = g.Bosses
	for key: String in S.LIST:
		S.beaten.erase(key)
		S.go(g, key, h.pos)
		var F: Dictionary = S.F
		var e = F["e"]
		S._to("walk")
		F["t"] = 5.0
		h.pos = e.pos + Vector2(0, 60)
		var hp: int = e.hp
		var from: Vector2 = e.pos
		if key == "bazaar":      # меняла не уворачивается: на третий удар подряд закрывается долговой книгой и отвечает тычком
			F["taps"] = [F["t"], F["t"]]
			g._hurt_enemy(e, 3, Vector2.UP, 0.1)
			ok.call(key + " закрылся книгой", e.hp == hp and F["step"] == "guard", [e.hp, F["step"]])
			for i in 40:
				g.time += 1.0 / 60.0
				S.brain(g, e, 1.0 / 60.0)
			ok.call(key + " толкнул в ответ", F["step"] == "vz_jab" and not F["marks"].is_empty(), [F["step"], F["marks"].size()])
		elif key == "slums":      # атаман на третий удар подряд уходит за спину и рубит оттуда
			F["taps"] = [F["t"], F["t"]]
			g._hurt_enemy(e, 3, Vector2.UP, 0.1)
			ok.call(key + " ушёл за спину", e.hp == hp and F["step"] == "kr_slide", [e.hp, F["step"]])
			for i in 20:
				g.time += 1.0 / 60.0
				S.brain(g, e, 1.0 / 60.0)
			ok.call(key + " рубит сзади", F["step"] == "kr_back" and not F["marks"].is_empty(), [F["step"], F["marks"].size()])
		elif key == "registan":      # зверь на четвёртый удар подряд отряхивается и отбрасывает
			F["taps"] = [F["t"], F["t"], F["t"]]
			g._hurt_enemy(e, 3, Vector2.UP, 0.1)
			ok.call(key + " отряхивается", e.hp == hp and F["step"] == "gd_shake" and not F["marks"].is_empty(), [e.hp, F["step"], F["marks"].size()])
		else:
			F["took"] = 9
			g._hurt_enemy(e, 3, Vector2.UP, 0.1)
			ok.call(key + " увернулся", e.hp == hp and F["step"] == "slip", [e.hp, F["step"]])
			for i in 20:
				g.time += 1.0 / 60.0
				S.brain(g, e, 1.0 / 60.0)
			ok.call(key + " отошёл и ответил", e.pos.distance_to(from) > 50.0 and not F["marks"].is_empty() and F["step"] != "slip", [e.pos.distance_to(from), F["step"]])
		F["marks"] = []
		S._to("dizzy")
		F["t"] = 50.0
		F["rest"] = 3.0
		hp = e.hp
		g._hurt_enemy(e, 3, Vector2.UP, 0.1)
		ok.call(key + " оглушён — бей", e.hp == hp - 4, [hp, e.hp])
		g.houses.leave(g, g.houses.home["at"], true)
	S.go(g, "slums", h.pos)
	S._win(g, "trick")
	for i in 60 * 16:
		g.time += 1.0 / 60.0
		if not S.F.is_empty():
			S.brain(g, S.F["e"], 1.0 / 60.0)
	ok.call("перехитрённый атаман ушёл", S.F.get("left_hall", false), S.F.get("st", 0.0))
	g.houses.leave(g, g.houses.home["at"], true)
	S.restore(null)
	return "stacks ok=%s bad=%s" % [City.bad.is_empty(), " | ".join(City.bad)]
