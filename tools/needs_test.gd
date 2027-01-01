extends RefCounted
# --scn --district=city --only=needs_test. Сытости хватает на обед в день, жажда, вода в городе, бурдюк, предупреждение перед обмороком.
static func run(g) -> String:
	var bad := []
	var say := func(what: String, good: bool, more = "") -> void:
		if not good:
			bad.append("%s %s" % [what, str(more)])
	var N = g.Needs
	g.save_path = "user://needs_test.json"
	g.city_on = true
	g.dest = "home"
	g.day_n = 5
	g.daytime = true
	g.clock = 300.0
	g.jail = null
	N.restore(null)
	g._new_run()
	g.mode = "play"
	var h = g.hero
	g.hunger = 100.0
	h.moving = false
	# сутки: один плов покрывает день, вода уходит быстрее еды
	var part := 1.0 + 0.3 * 0.5
	var day: float = g.HUNGER_DRAIN * part * g.CYCLE
	say.call("за сутки один обед", day > 50.0 and day < 70.0, day)
	for k in 1200:
		g._update_hunger(0.1)
	say.call("жажда быстрее голода", N.water < g.hunger and N.water > 80.0, [N.water, g.hunger])
	# жара
	var w0: float = N.water
	g.air.hot = 1.0
	g.air.cool = 0.0
	g.air.shelter = false
	var sweat: float = g.air.sweat(g)
	for k in 600:
		N.tick(g, 0.1)
	var hot: float = w0 - N.water
	g.air.hot = 0.0
	w0 = N.water
	for k in 600:
		N.tick(g, 0.1)
	say.call("в жару быстрее", sweat <= 0.0 or hot > (w0 - N.water) * 1.8, [hot, w0 - N.water, sweat])
	# где пить
	var found := {}
	var wells: Array = g.town.props_all.filter(func(p): return p["name"] in ["well", "fountain", "hauz"] and p["kind"] != "use")
	N.water = 40.0
	for p in wells:
		found[p["name"]] = int(found.get(p["name"], 0)) + 1
	say.call("воды в городе хватает", wells.size() >= 8, found)
	var arik: Array = g.lvl.def["ariks"]
	h.pos = Vector2(arik[0][0] + arik[0][2] / 2.0, arik[0][1] + arik[0][3] + 0.6) * 48.0
	say.call("арык", N.spring(g) == "Напиться из арыка", N.spring(g))
	var o: Dictionary = N.offer(g)
	say.call("предлагает пить", o.get("type", "") == "use", o)
	h.eat_t = 0.0
	if not o.is_empty():
		o["obj"]["use"].call(g, {})
	say.call("напился", N.water == 95.0, N.water)
	# бурдюк
	say.call("без бурдюка не глотнёшь", not N.sip(g))
	say.call("купил бурдюк", g._apply_good("skin", false, null) and N.skin and N.sips == N.SIPS and not g._apply_good("skin", false, null))
	N.water = 10.0
	h.eat_t = 0.0
	g.inp["sip"] = true
	N.keys(g)
	g.inp["sip"] = false
	say.call("глоток по H", N.water == 40.0 and N.sips == N.SIPS - 1, [N.water, N.sips])
	var d = JSON.parse_string(JSON.stringify(N.data()))
	N.restore(d)
	say.call("сохранение", N.skin and N.sips == N.SIPS - 1 and N.water == 40.0)
	N.sips = 0
	h.eat_t = 0.0
	say.call("пустой", not N.sip(g))
	N.drink(g)
	say.call("у воды наполнился", N.sips == N.SIPS)
	# чай
	h.coins = 5
	N.water = 10.0
	N.tea(g)
	say.call("чай", N.water == 90.0 and h.coins == 3, [N.water, h.coins])
	g.hunger = 50.0
	N.water = 50.0
	g._eat("melon", false)
	say.call("дыня утоляет", N.water == 80.0 and g.hunger == 75.0, [N.water, g.hunger])
	# темнеет понемногу и плывёт до обморока
	N.water = 100.0
	var last := -1.0
	for q in [60.0, 40.0, 30.0, 20.0, 10.0, 1.0]:
		g.hunger = q
		var l: Vector2 = N.look(g)
		say.call("темнеет %d" % q, l.x >= last and l.y == 0.0 and l.x < 1.0, l)
		last = l.x
	h.faint_cd = 0.0
	h.faint_t = 0.0
	g.hunger = 5.0
	g._update_hunger(0.1)
	for dry in [false, true]:
		h.faint_t = 0.0
		h.faint_cd = N.WARN + 4.0
		g.hunger = 100.0 if dry else 0.0
		N.water = 0.0 if dry else 100.0
		var t := 0.0
		var peak := 0.0
		while h.faint_t <= 0.0 and t < 60.0:
			g._update_hunger(0.1)
			t += 0.1
			if h.faint_t <= 0.0:
				peak = maxf(peak, N.look(g).y)
		say.call("до обморока есть время %s" % dry, t > 15.0 and t < 30.0 and peak > 0.9, [t, peak])
		say.call("обморок закрывает глаза", N.look(g).x > 1.0)
	h.faint_t = 0.0
	N.water = 100.0
	g._eat("non", false)
	say.call("поел и отпустило", g.hunger > 20.0 and N.look(g).y == 0.0)
	# вор ест любую еду
	h.inv.clear()
	g.pantry = []
	g.hunger = 10.0
	h.inv.append({"k": "food", "id": "non", "bad": false})
	say.call("за столом лепёшка", g._lair_meal() and g.hunger == 32.0, g.hunger)
	N.restore({"water": 30.0})
	say.call("старое сохранение", not N.skin and N.water == 30.0)
	N.restore(null)
	# смерть и зиндан голода не стоят
	g.hunger = 4.0
	N.water = 4.0
	g._to_jail(2, "тест")
	say.call("в зиндан попал сытым", g.jail != null and g.hunger == 100.0, g.hunger)
	g._jail_day()
	say.call("день срока голода не тратит", g.hunger == 100.0, g.hunger)
	g.hunger = 4.0
	g._jail_free("тест", false)
	say.call("вышел сытым и напоенным", g.jail == null and g.hunger == 100.0 and N.water == 100.0, [g.hunger, N.water])
	# пока идёт первая глава, голод не тратится
	var ch: Script = g.Chapter
	var was: bool = ch.force
	var story: Dictionary = g.story.duplicate(true)
	g.mode = "play"
	g._new_run()
	ch.force = true
	g.story["ch1"] = 0
	g.hunger = 80.0
	for k in 300:
		g._update_hunger(0.1)
	say.call("в обучении не голодает", ch.active(g) and g.hunger == 80.0, g.hunger)
	ch.force = was
	g.story = story
	g.hunger = 100.0
	return "needs ok=%s %s" % [str(bad.is_empty()), " | ".join(bad.slice(0, 8))]
