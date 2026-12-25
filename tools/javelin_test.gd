extends RefCounted
# --scn --district=city --only=javelin_test. Бросок копья: пробивает в ряд, втыкается, поднимается; копьё одно, при смене места снова в руке.
static func run(g) -> String:
	var bad := []
	var say := func(what: String, good: bool, more = "") -> void:
		if not good:
			bad.append("%s %s" % [what, str(more)])
	var J = g.Javelin
	g.save_path = "user://javelin_test.json"
	g.city_on = true
	g.dest = "registan"
	g.day_n = 5
	g.daytime = true
	g.clock = 300.0
	g.jail = null
	g.kits_own = ["sling", "my_spear"]
	g.kit = "my_spear"
	g._new_run()
	g.mode = "play"
	g.live = true
	var h = g.hero
	var H = g.Pix.Hero3D
	for look in ["hero", "hero@farmer_doppi", "hero_lamellar", "hero_leather", "hero@night_wrap"]:
		for dir in H.DIRS:
			say.call("кадр %s %s" % [look, dir], not H.frame(look, dir, "cast", 4).is_empty())
	# свободная прямая в 500 точек вправо от вора
	var home: Vector2 = h.pos
	var way := Vector2.RIGHT
	for k in 8:
		var d := Vector2.from_angle(k * TAU / 8.0)
		if g.lvl.los(h.pos, h.pos + d * 420.0):
			way = d
			break
	var fresh := func() -> void:
		g.enemies.clear()
		J.back(g)
		h.weapon = null
		h.pos = home
		h.face = way.angle()
		h.feat = "my_spear"
		g.aim_at = home + way * 600.0 - Vector2(0, J.LIFT)
	var foe := func(k: float, hp := 30):
		var e = g._enemy("guard", 0.0, 0.0, [Vector2.ZERO], 0.0)
		e.pos = home + way * k
		e.hp = hp
		e.state = "chase"
		e.alert = 1.0
		e.face = way.angle() + PI
		return e
	var fly := func() -> void:
		for k in 90:
			J.tick(g, 1.0 / 60.0)
			if J.on() and J.out["stuck"] != "":
				return
	# трое в ряд: все ранены, копьё осталось в последнем
	fresh.call()
	var a = foe.call(110.0)
	var b = foe.call(200.0)
	var c = foe.call(300.0)
	J.cast(g, "my_spear", 5)
	say.call("рука пуста", J.on() and J.bare(h) and g._weapon_def()["name"] == "Кулаки" and g.Feats.id(g) == "fist", g.Feats.id(g))
	fly.call()
	say.call("пробил троих", a.hp < 30 and b.hp < 30 and c.hp < 30, [a.hp, b.hp, c.hp])
	say.call("застряло в последнем", J.out["stuck"] == "foe" and J.out["e"] == c, J.out["stuck"])
	c.dead = true
	J.tick(g, 0.02)
	say.call("упало рядом", J.out["stuck"] == "ground")
	var p: Dictionary = J.out["prop"]
	say.call("подпись", p["label"] == "Поднять: Найза" and p in g.props)
	J.out["swing"] = false
	g._start_attack(h.pos + way * 60.0)
	say.call("бьёт кулаком", g._atk_anim() in ["stab", "twin_l"])
	h.atk_t = 0.0
	p["use"].call(g, p)
	say.call("подобрал", not J.on() and h.weapon == null and g.Feats.id(g) == "my_spear" and p["taken"])
	# стена
	fresh.call()
	J.cast(g, "my_spear", 5)
	J.out["left"] = 9000.0
	for k in 900:
		J.tick(g, 1.0 / 60.0)
		if J.out["stuck"] != "":
			break
	say.call("в стене", J.out["stuck"] == "wall", J.out["stuck"])
	# ушёл из места: копьё одно и снова в руке
	g._leave_everything()
	say.call("с собой", not J.on() and h.weapon == null and g.Feats.id(g) == "my_spear")
	# краденое копьё стражника: то же, износ на единицу
	fresh.call()
	h.weapon = {"id": "spear", "dur": 7, "max": 12, "src": "guard"}
	h.feat = "spear"
	J.cast(g, "spear", 4)
	fly.call()
	say.call("краденое торчит", J.on() and J.bare(h) and J.out["stuck"] in ["ground", "wall"], J.out.get("stuck", ""))
	g._remember_stock_hand()
	say.call("краденое домой", h.weapon != null and h.weapon["id"] == "spear" and int(h.weapon["dur"]) == 6 and g.stock_hand["id"] == "spear", h.weapon)
	# щит держит, но раскрывается
	fresh.call()
	var s = g._enemy("shield", 0.0, 0.0, [Vector2.ZERO], 0.0)
	s.pos = home + way * 160.0
	s.state = "chase"
	s.alert = 1.0
	s.face = way.angle() + PI
	var hp: int = s.hp
	J.cast(g, "my_spear", 5)
	fly.call()
	say.call("щит", s.hp == hp and s.brk_t > 0.0 and J.out["stuck"] == "ground", [s.hp, hp, s.brk_t])
	# прохожих не задевает
	fresh.call()
	var civ = g._civ("citizen", "citizen", home + way * 120.0)
	J.cast(g, "my_spear", 5)
	fly.call()
	say.call("прохожий цел", civ.hp == 2 and not civ.dead)
	fresh.call()
	J.restore()
	h.weapon = null
	h.feat = ""
	g.kit = "sling"
	g.live = false
	return "javelin ok=%s %s" % [str(bad.is_empty()), " | ".join(bad.slice(0, 8))]
