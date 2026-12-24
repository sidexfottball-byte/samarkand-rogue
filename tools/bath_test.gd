extends RefCounted
# --scn --district=city --only=bath_test. Чистота и баня: запах через неделю, люди и питомцы сторонятся, чудища злее,
# в бане моются в полотенце, в раздевалке крадут все у всех.
static func run(g) -> String:
	var bad := []
	var say := func(what: String, good: bool, more = "") -> void:
		if not good:
			bad.append("%s %s" % [what, str(more)])
	var W = g.Wash
	var B = g.Bath
	g.save_path = "user://bath_test.json"
	g.city_on = true
	g.dest = "bazaar"
	g.day_n = 20
	g.daytime = true
	g.clock = 300.0
	g.jail = null
	g._new_run()
	g.mode = "play"
	g.god = false
	var h = g.hero
	g.worn = {"body": "", "head": ""}
	# старое сохранение: ни запаха, ни свежести
	W.restore(g, null)
	say.call("старое сохранение", W.smell(g) == 0 and not W.fresh(g) and is_equal_approx(W.price(g), 1.0))
	W.clean(g)
	say.call("после бани свежий", W.fresh(g) and W.price(g) < 1.0 and W.pocket(g) > 1.0)
	g.day_n = 26
	say.call("шесть дней терпимо", W.smell(g) == 0 and not W.fresh(g))
	g.day_n = 27
	say.call("неделя", W.smell(g) == 1 and W.price(g) > 1.0 and W.pocket(g) < 1.0)
	g.day_n = 30
	say.call("десять дней", W.smell(g) == 2)
	var d: Dictionary = JSON.parse_string(JSON.stringify(W.data()))
	W.restore(g, null)
	W.restore(g, d)
	say.call("сохранилось", W.smell(g) == 2 and W.age(g) == 10, W.data())
	# прохожий отходит
	var man = null
	for e in g.enemies:
		if e.type == "citizen" and not e.dead and e != g.bahshi and not e.job.has("seat"):
			man = e
			break
	if man != null:
		var free: Vector2 = h.pos
		man.pos = g._slide(free, Vector2(40, 0), 13.0)
		var was: float = man.pos.distance_to(h.pos)
		for k in 40:
			W.tick(g, 0.03)
		say.call("прохожий отошёл", man.pos.distance_to(h.pos) > was + 8.0, [was, man.pos.distance_to(h.pos)])
		W.clean(g)
		man.pos = g._slide(free, Vector2(40, 0), 13.0)
		was = man.pos.distance_to(h.pos)
		for k in 40:
			W.tick(g, 0.03)
		say.call("от чистого не отходят", is_equal_approx(man.pos.distance_to(h.pos), was))
	else:
		say.call("нет прохожих", false)
	# питомцы: чужой со временем вырывается, свой только упирается
	W.last = g.day_n - 12
	seed(5)
	h.pets = [{"kind": "dog", "owner": "", "own": true, "pos": h.pos}, {"kind": "donkey", "owner": "Караванщик", "pos": h.pos}]
	var sat := 0
	for k in 6000:
		for a in h.pets:
			sat += 1 if W.balk(g, a, 0.1) else 0
		W.bolted(g)
	say.call("питомцы упираются", sat > 20, sat)
	say.call("чужой вырвался, свой остался", h.pets.size() == 1 and h.pets[0]["own"], h.pets.size())
	h.pets = []
	# чудища
	var beast = g.Prowl.spawn(g, "bones", h.pos + Vector2(60, 0))
	beast.pos = h.pos + Vector2(60, 0)
	say.call("чудище живее", W.fury(g, beast) > 1.0)
	var plus := 0
	for k in 4:
		plus += W.harder(g, beast.pos)
	say.call("каждый второй удар больнее", plus == 2, plus)
	W.clean(g)
	say.call("чистому без разницы", W.harder(g, beast.pos) == 0 and W.fury(g, beast) == 1.0)
	g.enemies.erase(beast)
	# баня
	W.last = g.day_n - 8
	h.coins = 40
	var home: Array = g.houses.doors.filter(func(q): return q["kind"] == "bath" and q["site"].is_empty())
	say.call("баня в районе", home.size() > 0)
	if home.is_empty():
		return "bath ok=false %s" % " | ".join(bad)
	g.houses.robbed = {}
	g.houses.enter(g, home[0])
	var at := func(name: String): return g.props.filter(func(p): return p["name"] == name)
	var bench: Array = at.call("undress")
	var dip: Array = at.call("dip")
	say.call("лавка и вода", bench.size() == 1 and dip.size() == 1, [bench.size(), dip.size()])
	var dry: Array = g.houses.folk.filter(func(e): return e.job["role"] == "dry")
	var wet: Array = g.houses.folk.filter(func(e): return e.job["role"] == "bath")
	say.call("гости", dry.size() == 2 and wet.size() == 3, [dry.size(), wet.size()])
	# до лавки и до воды можно дойти: проверка проходов по полу дома
	for q in [bench[0]["pos"], B.edge]:
		say.call("дойти", g.lvl.path(g.houses.plan.exit_at * 48.0 + Vector2(0, -20), q + Vector2(0, -52 if q != B.edge else 0)).size() > 0, q)
	dip[0]["use"].call(g, dip[0])
	say.call("в одежде не пускают", B.soak < 0.0)
	h.coins = 1
	bench[0]["use"].call(g, bench[0])
	say.call("без денег нельзя", not B.on)
	h.coins = 40
	bench[0]["use"].call(g, bench[0])
	say.call("в полотенце", B.on and h.coins == 40 - B.COST and g._hero_style() == "hero@bath", g._hero_style())
	say.call("по сети видно", g.Dress.style("bath", "", false) == "hero@bath" and g.Dress.SETS.size() <= 16 and not g.dress.has(g, "bath"))
	var skin: Array = g.Pix.Hero3D.frame("hero@bath", "down", "breathe", 0)
	say.call("кадр есть", not skin.is_empty())
	B.risk = false
	dip[0]["use"].call(g, dip[0])
	for k in 140:
		B.update(g, g.houses, 0.05)
	say.call("отмылся", B.washed and W.smell(g) == 0 and W.fresh(g) and h.pos == B.spot)
	# вор в раздевалке: ушёл с добычей
	h.coins = 90
	g.dress.bought = ["farmer"]
	g.dress.on = "farmer"
	B.intrude(g, g.houses)
	say.call("чужак пришёл", B.rob != null)
	for k in 400:
		if B.rob == null: break
		B.sneak(g, g.houses, B.rob, 0.05)
	say.call("унёс", B.rob == null and h.coins == 60 and not "farmer" in g.dress.bought and g.dress.on != "farmer", [h.coins, g.dress.on])
	# пойман
	B.intrude(g, g.houses)
	B.out(g)
	say.call("вылез", B.soak < 0.0 and h.pos == B.edge)
	h.pos = B.rob.pos + Vector2(20, 0)
	for k in 400:
		if B.rob == null: break
		B.sneak(g, g.houses, B.rob, 0.05)
	say.call("поймал", B.rob == null and h.coins == 60, h.coins)
	# чужой узелок с одеждой
	var had: int = g.dress.bought.size()
	B.looted(g, {"name": "bundle", "garb": true})
	say.call("чужая одежда", g.dress.bought.size() == had + 1 and B.fuss > 0.0)
	B.fuss = 0.01
	B.update(g, g.houses, 0.05)
	say.call("хватились", g.houses.folk.any(func(e): return e.job["step"] == "panic"))
	g.houses.leave(g)
	say.call("вышел одетым", not B.on and g._hero_style() != "hero@bath")
	g.dress.bought = []
	g.dress.on = "thief"
	W.restore(g, null)
	B.restore(null)
	return "bath ok=%s %s" % [str(bad.is_empty()), " | ".join(bad.slice(0, 8))]
