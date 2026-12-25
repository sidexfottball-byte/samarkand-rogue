extends RefCounted
# --scn --district=city --only=price_test. Торг не кормит: что бы ни сошлось (торг, друг, чистая одежда, праздник),
# купленное нельзя тут же отдать дороже, а скидка торга не больше десятой части.
static func run(g) -> String:
	var bad := []
	g.save_path = "user://price_test.json"
	var was := [g.hero.coins, g.day_n, g.Wash.last, g.night.friends.duplicate(), g.hero.bag, g.hero.weapon]
	var p := {"goods": [], "disc": {}, "def": {"name": "Проба"}}
	var m = g.Enemy.new()
	m.nm = "Проба"
	m.stall = p
	p["m"] = m
	g.hero.bag = []
	var cheap := 0
	for friend in [false, true]:
		if friend: g.night.friends["Проба"] = 1
		else: g.night.friends.erase("Проба")
		for day in range(1, 60):      # сезоны и праздники по кругу, вор чистый и нет
			g.day_n = day
			g.Wash.last = day if day % 2 else day - 9
			for id in g.GOODS:
				if not g.GOODS[id]["kind"] in ["valuable", "weapon"]:
					continue
				p["goods"] = [id]
				p["disc"] = {}
				var full: int = g._good_price(p, 0)
				for k in 5:
					m.mood = 1.0
					m.refuse_t = 0.0
					g._haggle(m, 0, 0.0)
				var price: int = g._good_price(p, 0)
				if price < full * 0.89 - 1.0:
					bad.append("скидка %s %d из %d" % [id, price, full])
				if price < full: cheap += 1
				# купил и сразу продал
				var back := 0
				if g.GOODS[id]["kind"] == "valuable":
					var had: int = g.hero.coins
					g._apply_good(id, false, m)
					back = g.hero.coins - had
				else:
					g.hero.weapon = {"id": id, "dur": 9, "max": 9, "src": "bought:Проба"}
					back = g._sale_price({"src": "weapon", "id": id})
					g.hero.weapon = null
				if back >= price:
					bad.append("прибыль %s день %d: купил %d, вернул %d" % [id, day, price, back])
	# оружие и броня вдвое дороже, но скупают их как раньше; еда не подорожала; на дом тайника хватает
	if g._ask_price("sabre") != 80 or g._ask_price("a_heavy") != 420 or g._ask_price("non") != 4 or g._ask_price("atlas") != 38:
		bad.append("цены на прилавке")
	g.hero.weapon = {"id": "sabre", "dur": 9, "max": 9, "src": "bought:Проба"}
	var sold: int = g._sale_price({"src": "weapon", "id": "sabre"})
	g.hero.weapon = null
	if sold > int(round(40 * 0.6 * g.Fest.rich(g))):
		bad.append("сабля сдаётся дороже прежнего: %d" % sold)
	if g.Yard.PRICE.values().max() > g.BANK_BASE or g.Yard.PRICE.values().min() != 600:
		bad.append("на дом не накопить")
	if cheap == 0:
		bad.append("торг ничего не сбавил")
	# прохожий с едой
	for id in g.CITIZEN_WARES:
		var e = g.Enemy.new()
		e.type = "citizen"
		e.offer = {"sell": false, "id": id, "price": int(g.GOODS[id]["price"]), "tries": 0}
		for k in 6: g._haggle_deal(e, 0.0)
		var full := int(g.GOODS[id]["price"])
		if e.offer["price"] < full - maxi(1, int(round(full * 0.1))) or e.offer["price"] >= full:
			bad.append("прохожий %s %d из %d" % [id, e.offer["price"], full])
	g.hero.coins = was[0]
	g.day_n = was[1]
	g.Wash.last = was[2]
	g.night.friends = was[3]
	g.hero.bag = was[4]
	g.hero.weapon = was[5]
	return "price ok=%s %s" % [str(bad.is_empty()), " | ".join(bad.slice(0, 6))]
