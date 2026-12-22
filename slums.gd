extends RefCounted
# Трущобы. Фишки: дань разбойникам (заплатил — не трогают, пока сам не начнёшь) и бег по крышам впритык.
# Ловушка: верёвки с черепками поперёк прохода. Крадучись перешагнёшь, бегом загремишь.
const TS := 48.0
const Places := preload("res://places.gd")
const Tricks := preload("res://tricks.gd")
const TOLL := 20
const TRUCE := 240.0


static func add(g) -> void:
	Tricks.wonder(g, "clay_hill", 39.0, 3.9)
	var bowl := Places._use(g, "bowl", 30.0, 21.6, [], "Дать разбойникам %d монет" % TOLL, pay)
	g.town_slums = bowl
	bowl["asked"] = false
	bowl["dues"] = false
	var all := [bowl]
	for v: Vector2 in [Vector2(5.0, 21.8), Vector2(58.8, 21.8), Vector2(24.4, 7.4), Vector2(29.4, 38.8)]:
		all.append(Places._use(g, "bowl", v.x, v.y, [], "Дать разбойникам %d монет" % TOLL, func(gm, _p): pay(gm, bowl)))
	bowl["all"] = all
	Tricks.iron(g, 5.2, 9.6)
	var men := []
	for e in g.enemies:
		if e.gang and Rect2(g.build_off * TS, Vector2(64, 44) * TS).has_point(e.pos):
			men.append(e)
	bowl["men"] = men
	bowl["pot"] = null
	for p in g.props:
		if p["kind"] == "keychest" and p.get("label", "") == "Общак разбойников":
			bowl["pot"] = p
	bowl["mad"] = false
	# по крышам: из переулка в логово, от колодца во двор скупщика краденого
	Tricks.roofs(g, Vector2(20.4, 18.0), [Vector2(20.4, 15.4), Vector2(17.0, 13.6), Vector2(17.0, 2.9), Vector2(13.6, 2.9)], Vector2(13.6, 4.9), "По крышам в логово", "По крышам обратно")
	Tricks.roofs(g, Vector2(35.2, 19.0), [Vector2(35.2, 15.8), Vector2(32.0, 13.6), Vector2(32.0, 2.7), Vector2(42.9, 2.7)], Vector2(42.9, 4.9), "По крышам во двор", "По крышам обратно")
	Tricks.wire(g, Vector2(8.0, 13.6), Vector2(10.0, 13.6))
	Tricks.wire(g, Vector2(24.0, 15.4), Vector2(26.0, 15.4))
	Tricks.wire(g, Vector2(17.6, 34.0), Vector2(17.6, 36.0))
	Tricks.wire(g, Vector2(50.0, 26.4), Vector2(52.0, 26.4))


static func pay(g, p: Dictionary) -> void:
	if g.hero.coins < TOLL:
		g._float("Нужно %d монет" % TOLL, p["pos"] + Vector2(-60, -70), Color("ff9a5a"))
		return
	g.hero.coins -= TOLL
	p["dues"] = true
	for q in p["all"]:
		q["kind"] = "deco"
	g._sfx("coin", null, 0.0)
	g._fx_coins(g.hero.pos)
	g._float("Проходи, брат", g.hero.pos + Vector2(-60, -80), Color("9fe08a"))
	for e in p["men"]:
		if not e.dead:
			e.job["paid"] = true
			e.state = "patrol"
			e.alert = 0.0


static func update(g, _dt: float) -> void:
	for p in [g.town_slums]:
		if p.is_empty() or p["mad"]:
			continue
		var men: Array = p["men"].filter(func(e): return not e.dead)
		var took: bool = p["pot"] != null and p["pot"]["taken"]
		var hit: bool = men.size() < p["men"].size() or g.hero.atk_t > 0.0 and men.any(func(e): return e.pos.distance_to(g.hero.pos) < 150.0)
		if took or hit:
			# забрал общак или полез в драку: дань больше не помогает
			p["mad"] = true
			for q in p["all"]:
				q["kind"] = "deco"
			for e in men:
				e.job.erase("paid")
				if took:
					e.state = "investigate"
					e.look_t = 0.0
					e.noise_pos = p["pot"]["pos"] + Vector2(0, 60)
					g._float("Общак!!!", e.pos + Vector2(-34, -100), Color("ff6a5a"))
		elif not p["dues"]:
			# у чашки перемирие: стой, думай, плати
			var by: bool = p["all"].any(func(q): return q["pos"].distance_to(g.hero.pos) < TRUCE)
			for e in men:
				if by:
					e.job["paid"] = true
				else:
					e.job.erase("paid")
			if by and not p["asked"]:
				p["asked"] = true
				var near = null
				for e in men:
					if near == null or e.pos.distance_to(g.hero.pos) < near.pos.distance_to(g.hero.pos):
						near = e
				if near != null:
					g._float("%d монет, и ходи спокойно!" % TOLL, near.pos + Vector2(-90, -110), Color("ffd08a"))
