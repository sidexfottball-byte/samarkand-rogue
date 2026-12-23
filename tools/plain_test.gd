extends RefCounted
# --scn --district=city --only=plain_test. Простая одежда: купить у Ойши, надеть у зеркала, на своём месте узнаёт меньше людей.
static func run(g) -> String:
	var bad := []
	var say := func(what: String, good: bool, more = "") -> void:
		if not good:
			bad.append("%s %s" % [what, str(more)])
	var P = g.Dress.Plain
	var was := [g.dress.on, g.dress.picked, g.dress.bought, g.dress.marks, g.worn.duplicate(), g.hero.pos, g.clock, g.wanted, g.ever_chase]
	g.dress.bought = []
	g.dress.marks = {}
	g.worn = {"body": "", "head": ""}
	g.save_path = "user://plain_test.json"
	g.city_on = true
	g.dest = "home"
	g.day_n = 5
	g.daytime = true
	g.clock = 300.0
	g.jail = null
	g._new_run()
	g.mode = "play"
	g.wanted = false
	say.call("не куплена, нет у зеркала", not "water" in g.dress.owned(g))
	for id in P.KINDS:
		say.call("купить " + id, g._apply_good("d_" + id, false, null) and id in g.dress.owned(g))
		say.call("второй раз не продадут " + id, not g._apply_good("d_" + id, false, null))
		var st: String = g.Dress.style(id, "", false)
		for dir in ["down", "se", "right", "ne", "up"]:
			for anim in ["breathe", "stride", "dash", "tumble", "somersault", "climb", "feet_stride", "upper_slash"]:
				say.call("кадр %s %s %s" % [st, dir, anim], not g.Pix.Hero3D.frame(st, dir, anim, 1).is_empty())
		say.call("портрет " + id, g.Portrait.tex(st) != null)
		say.call("значок " + id, P.icon(id) != null)
	var stall: Array = g.town.props_all.filter(func(p): return p["kind"] == "trade" and String(p.get("label", "")).contains("Ойша"))
	say.call("лавка Ойши на базаре", stall.size() == 1 and stall[0]["goods"].size() == 4, stall.size())
	# места: каждая одежда подходит только к своим
	for id in P.KINDS:
		g.dress.on = id
		var n := 0
		for d in g.DISTRICTS:
			n += int(P.fits(g, d))
		say.call("места " + id, n == P.KINDS[id]["places"].size(), n)
	g.dress.on = "thief"
	say.call("наряд вора ни за кого не сойдёт", not P.fits(g, "bazaar"))
	# сколько людей из ста узнают
	g.dress.on = "trader"
	var cell: Array = g.town.cells.filter(func(c): return c["id"] == "bazaar")
	var spot: Vector2 = g.hero.pos
	for p in stall:
		g.hero.pos = p["pos"] + Vector2(0, 90)
		spot = g.hero.pos
	say.call("на базаре", P.here(g) == "bazaar" and not cell.is_empty(), P.here(g))
	var crowd := []
	for k in 100:
		var e = g._enemy("guard", 3.0, 3.0, [Vector2(3.0, 3.0)])
		e.pos = spot + Vector2(150, 0)
		crowd.append(e)
	var fooled: int = crowd.filter(func(e): return P.fooled(g, e)).size()
	say.call("слагаемые", P.fits(g) and not g._crime_now() and not g._trespass() and not crowd[0].gang, [g.dress.on, P.here(g), P.fits(g), g._crime_now(), g._trespass(), crowd[0].gang, crowd[0].state, g.Mask.on, P.marked(g, "trader"), crowd.filter(func(e): return P.share(e)).size()])
	if fooled == 0:
		return "plain " + str(bad)
	say.call("примерно 6 из 10 не узнают", fooled >= 40 and fooled <= 80, fooled)
	var one: Array = crowd.filter(func(e): return P.fooled(g, e))
	one[0].pos = spot + Vector2(40, 0)
	say.call("вплотную лицо видно", not P.fooled(g, one[0]))
	one[0].pos = spot + Vector2(150, 0)
	g.worn["body"] = "mail"
	say.call("в броне не сойдёшь", not P.fooled(g, one[0]))
	g.worn["body"] = ""
	g.dress.on = "farmer"
	say.call("не своё место", not P.fooled(g, one[0]))
	g.dress.on = "trader"
	g._set_chase(one[0])
	say.call("погнались: одежду запомнили", P.marked(g, "trader") and not P.fits(g, "bazaar"))
	g.wanted = false
	g.dress.on = "farmer"
	say.call("сменил: снова не узнают", P.fits(g, "village") and not P.marked(g, "farmer"))
	var d = JSON.parse_string(JSON.stringify(g.dress.data()))
	g.dress.restore(g, d)
	say.call("сохранение", g.dress.on == "farmer" and g.dress.bought.size() == 4 and P.marked(g, "trader"), g.dress.data())
	g.dress.marks["trader"] = g.day_n
	say.call("через два дня забыли", not P.marked(g, "trader"))
	g.dress.restore(g, {"on": "water", "picked": true})
	say.call("без покупки не носит", g.dress.on != "water")
	for e in crowd:
		g.enemies.erase(e)
	g.dress.on = was[0]
	g.dress.picked = was[1]
	g.dress.bought = was[2]
	g.dress.marks = was[3]
	g.worn = was[4]
	g.hero.pos = was[5]
	g.clock = was[6]
	g.wanted = was[7]
	g.ever_chase = was[8]
	return "plain ok=%s %s" % [str(bad.is_empty()), " | ".join(bad.slice(0, 8))]
