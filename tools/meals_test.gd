extends RefCounted
# --scn --district=city --only=meals_test. Еда: движения сняты, блюдо в руках, съесть здесь, унести, стащить со стола.
static func run(g) -> String:
	var bad := []
	var say := func(what: String, good: bool, more = "") -> void:
		if not good:
			bad.append("%s %s" % [what, str(more)])
	var M = g.Meals
	var H = g.Pix.Hero3D
	g.save_path = "user://meals_test.json"
	g.city_on = true
	g.dest = "bazaar"
	g.day_n = 5
	g.daytime = true
	g.clock = 300.0
	g.jail = null
	g._new_run()
	g.mode = "play"
	g.live = true
	var h = g.hero
	g.worn = {"body": "", "head": ""}
	# движения есть у вора в любой одежде и у горожан
	for move in ["dine", "sup", "gnaw"]:
		for look in ["hero", "hero@farmer_doppi", "hero@emir_chapan_turban", "hero_lamellar", "hero_leather", "hero@night_wrap", "hero@bath"]:
			for dir in H.DIRS:
				say.call("кадр %s %s %s" % [look, move, dir], not H.frame(look, dir, move, 4).is_empty())
		for who in ["citizen", "citizen_w", "elder", "merchant", "smith", "trader_w", "citizen2"]:
			say.call("кадр %s %s" % [who, move], M.has(g, who, move))
	for id in M.HOW:
		say.call("еда " + id, g.GOODS.has(id))
		var how: String = M.HOW[id]
		var art: String = {"dine": "plate_", "pull": "bowl_", "sup": "bowl_", "gnaw": "bite_"}[how] + id
		say.call("рисунок " + art, M.SHAPES.has(art) or id == "shashlik", art)
	for name in M.SHAPES:
		for left in 3:
			var im: Image = M.shape(name, left)
			say.call("форма " + name, im.get_width() > 7)
		var rows: Array = M.SHAPES[name]
		say.call("ровные строки " + name, rows.all(func(r): return r.length() == rows[0].length()))
	# на ногах: ест и доедает, удар прерывает
	g.hunger = 20.0
	g._eat("plov", false)
	say.call("ест стоя", M.on() and not M.seated() and M.hero_anim() == "dine" and h.eat_t > 1.0)
	for k in 80:
		M.tick(g, 0.05)
	say.call("доел", not M.on() and h.eat_t <= 0.0)
	g._eat("shurpa", false)
	h.atk_t = 0.2
	M.tick(g, 0.05)
	say.call("удар прервал", not M.on())
	h.atk_t = 0.0
	# куплено в сумку, J съедает именно его
	h.inv = [{"k": "food", "id": "samsa", "bad": false}]
	g._apply_good("manty", false, null)
	say.call("в сумке", h.inv.size() == 2 and M.quick.get("it", {}).get("id", "") == "manty" and M.hint(g) != "", h.inv)
	say.call("J съел манты", M.bite(g) and h.inv.size() == 1 and h.inv[0]["id"] == "samsa" and g.Dishes.has("manty"))
	M.stop(g)
	say.call("J съел из сумки", M.bite(g) and h.inv.is_empty())
	M.stop(g)
	say.call("пустая сумка", not M.bite(g))
	# едоки у прилавков
	g.folk.clear(g)
	g.folk._see(g.town.cell_of("bazaar")["props"])
	say.call("едоки на Базаре", g.folk.tea.any(func(e): return e.job.has("bite")))
	# чайхана: место вора свободно, гости едят, стащить с их стола
	var tea: Array = g.houses.doors.filter(func(d): return d["kind"] == "tea" and d["site"].is_empty())
	say.call("чайхана есть", tea.size() > 0)
	if tea.is_empty():
		return "meals ok=false %s" % " | ".join(bad.slice(0, 8))
	g.houses.robbed = {}
	g.houses.enter(g, tea[0])
	var seat: Vector2 = g.houses.plan.seats[1][0] * 48.0
	say.call("место свободно", g.houses.folk.all(func(e): return e.job["role"] != "tea" or e.pos.distance_to(seat) > 20.0))
	h.coins = 50
	h.inv = []
	var was: Vector2 = h.pos
	g.Dishes.serve(g, "lagman")
	say.call("сел", M.seated() and h.pos == seat)
	for k in 200:
		M.tick(g, 0.05)
	say.call("встал где был", not M.on() and h.pos == was)
	g.Dishes.serve(g, "plov", true)
	say.call("с собой", h.inv.size() == 1 and h.inv[0]["id"] == "plov" and not M.on())
	var plates: Array = g.props.filter(func(p): return p.get("guests", false))
	say.call("блюда у гостей", plates.size() >= 1, plates.size())
	if not plates.is_empty():
		g._take_prop(plates[0])
		say.call("стащил в сумку", h.inv.size() == 2 and plates[0]["taken"] and g.houses.stole)
		g.Scandal.finish(g)          # что бывает дальше — scandal_test
	var tray: Array = g.props.filter(func(p): return p.get("meal", "") == "plov" and not p.get("guests", false) and not p["taken"])
	say.call("поднос", tray.size() == 1)
	if not tray.is_empty():
		tray[0]["eat"] = true
		g._take_prop(tray[0])
		say.call("съел с подноса", M.on() and h.inv.size() == 2)
		g.Scandal.finish(g)
	M.stop(g)
	# гости отворачиваются и поворачиваются обратно
	var e = g.houses.folk.filter(func(q): return q.job["role"] == "tea")[0]
	var seen := {}
	for k in 100:
		g.time += 0.1
		g.houses._live(g, e, 0.1)
		seen[e.job.get("away", false)] = true
	say.call("отворачиваются", seen.size() == 2)
	# пока гости отвернулись, со стола можно утянуть незаметно
	h.hp = h.max_hp
	g.houses.stole = false
	g.houses.raised = false
	for q in g.houses.folk:
		q.notice = 0.0
	if not plates.is_empty():
		h.pos = plates[0]["pos"] + Vector2(0, 40)
		var mine: Array = g.houses.folk.filter(func(q): return q.job["role"] == "tea" and q.pos.distance_to(h.pos) < 100.0)
		while not M.away(g, mine[0].pos) or M.away(g, mine[0].pos) and fmod(g.time + floorf(mine[0].pos.y / 48.0) * 2.7, 8.0) > 5.5:
			g.time += 0.05
		h.steal = {"kind": "prop", "obj": plates[0], "t": 1.2, "total": 1.2}
		for k in 24:
			g.time += 0.05
			for q in g.houses.folk.filter(func(q): return q.job["role"] == "tea"):
				g.houses._live(g, q, 0.05)
		say.call("не заметили", not g.houses.raised, g.houses.folk.map(func(q): return snappedf(q.notice, 0.1)))
		h.steal = null
	# надписи о еде не ложатся на подсказку с клавишами
	var tip := Rect2(400, 382, 200, 25)
	var fl: Array = [{"text": "Шашлык: сытость +35", "pos": Vector2(450, 410)}, {"text": "+ Шашлык", "pos": Vector2(460, 390)}, {"text": "-12", "pos": Vector2(900, 400)}]
	var ups: Array = g.Floats.lifts(fl, [tip])
	for i in 2:
		var b: Rect2 = g.Floats.box(fl[i])
		b.position.y -= ups[i]
		say.call("надпись %d на подсказке" % i, not b.intersects(tip))
	say.call("стопка рассыпалась", ups[0] == ups[1] and ups[2] == 0.0, ups)
	g.houses.leave(g)
	g.Dishes.restore(null)
	M.restore()
	g.live = false
	return "meals ok=%s %s" % [str(bad.is_empty()), " | ".join(bad.slice(0, 8))]
