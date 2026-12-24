extends RefCounted
# --scn --district=city --only=dishes_test. Блюда: у каждого своя польза, купить, заказать в чайхане, сварить в логове.
static func run(g) -> String:
	var bad := []
	var say := func(what: String, good: bool, more = "") -> void:
		if not good:
			bad.append("%s %s" % [what, str(more)])
	var D = g.Dishes
	g.save_path = "user://dishes_test.json"
	g.city_on = true
	g.dest = "home"
	g.day_n = 5
	g.daytime = true
	g.clock = 300.0
	g.jail = null
	g._new_run()
	g.mode = "play"
	var h = g.hero
	g.worn = {"body": "", "head": ""}
	for id in D.MEALS:
		say.call("рисунок " + id, g.Pix.fine(id) != null and g.Pix.fine(id).get_width() > 20)
		say.call("рецепт " + id, g.den.RECIPES.has(id))
	# где купить
	var sold := {}
	for p in g.town.props_all:
		if p["kind"] == "trade":
			for id in p["goods"]:
				sold[id] = true
	for id in ["plov", "shurpa", "lagman", "manty", "shashlik"]:
		say.call("продают " + id, sold.has(id))
	# шурпа лечит три сердца
	h.hp = 1
	g.hunger = 20.0
	g._eat("shurpa", false)
	say.call("шурпа", h.hp == mini(h.max_hp, 4) and g.hunger == 60.0 and D.on == "", [h.hp, g.hunger])
	# плов держит сытость
	g.hunger = 50.0
	D.restore(null)
	for k in 300: g._update_hunger(0.1)
	var plain: float = 50.0 - g.hunger
	g.hunger = 0.5
	g._eat("plov", false)
	var h0: float = g.hunger
	for k in 300: g._update_hunger(0.1)
	say.call("плов", D.has("plov") and h0 - g.hunger < plain * 0.25, [plain, h0 - g.hunger])
	# лагман: бег
	g._eat("lagman", false)
	say.call("лагман", D.has("lagman") and D.pace() > 1.1 and not D.has("plov"))
	# шашлык: удар
	var foe = g._enemy("guard", 2.0, 2.0, [Vector2(2, 2)])
	foe.hp = 50
	foe.state = "chase"
	g._hurt_enemy(foe, 2, Vector2.RIGHT, 0.0)
	var a: int = 50 - foe.hp
	g._eat("shashlik", false)
	foe.hp = 50
	g._hurt_enemy(foe, 2, Vector2.RIGHT, 0.0)
	say.call("шашлык", 50 - foe.hp == a + 1, [a, 50 - foe.hp])
	g.enemies.erase(foe)
	# манты: первый удар мимо, второй ранит
	g._eat("manty", false)
	h.hp = h.max_hp
	h.inv_t = 0.0
	h.roll_t = 0.0
	g._hurt_hero(1, h.pos + Vector2(40, 0))
	var one: int = h.hp
	h.inv_t = 0.0
	g._hurt_hero(1, h.pos + Vector2(40, 0))
	say.call("манты", one == h.max_hp and h.hp == h.max_hp - 1 and D.on == "", [one, h.hp])
	h.hp = h.max_hp
	# сила кончается
	g._eat("lagman", false)
	D.tick(g, 200.0)
	say.call("проходит", D.on == "" and D.pace() == 1.0)
	# несвежее пользы не даёт
	g._eat("shashlik", true)
	say.call("несвежее", D.on == "")
	h.sick_t = 0.0
	# сохранение
	g._eat("lagman", false)
	D.turn(g, true)
	var d = JSON.parse_string(JSON.stringify(D.data()))
	D.restore(null)
	D.restore(d)
	say.call("сохранение", D.has("lagman") and D.pot == "shurpa", D.data())
	D.restore({"on": "чушь", "pot": 5})
	say.call("битое сохранение", D.on == "" and D.pot == "plov")
	# кухня: выбранное блюдо варится и ложится в сумку
	g.larder = {"gosht": 3, "sabzi": 1, "piyoz": 3, "un": 1, "oil": 1, "ris": 1}
	h.inv.clear()
	D.pot = "manty"
	g.den.start_cook(g, D.pot)
	say.call("казан", g.den.cook.get("rec", "") == "manty")
	g.den.finish_cook(g, true)
	say.call("сварил", h.inv.filter(func(i): return i.get("id", "") == "manty").size() == 3, h.inv)
	# чайхана
	var tea: Array = g.houses.doors.filter(func(q): return q["kind"] == "tea")
	say.call("чайхана есть", not tea.is_empty())
	if not tea.is_empty():
		g.houses.enter(g, tea[0])
		var desk: Array = g.props.filter(func(p): return p["name"] == "order")
		say.call("стол заказов", desk.size() == 1)
		h.coins = 40
		D.restore(null)
		if desk.size() == 1:
			desk[0]["use"].call(g, desk[0])
			say.call("меню", g.Talk.on != null and g.Talk.on["opts"].size() == 6)
			if g.Talk.on != null:
				g.Talk.choose(g, 1)
				say.call("здесь или с собой", g.Talk.on != null and g.Talk.on["opts"].size() == 3)
				g.Talk.choose(g, 0)
				say.call("заказал лагман", D.has("lagman") and h.coins == 40 - D.price(g, "lagman"), [D.on, h.coins])
				h.coins = 0
				say.call("без денег не кормят", D.serve(g, "manty") != "" and not D.has("manty"))
		g.Talk.close()
		g.houses.leave(g)
	D.restore(null)
	return "dishes ok=%s %s" % [str(bad.is_empty()), " | ".join(bad.slice(0, 8))]
