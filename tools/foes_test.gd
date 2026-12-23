extends RefCounted
# Слабые места, злая ночь, ифрит и джинн-слуга: --scn --district=city --only=foes_test
static func run(g) -> String:
	var bad := []
	var ok := func(what: String, good: bool, more = "") -> void:
		if not good:
			bad.append("%s %s" % [what, str(more)])
	var W = g.Weak
	var P = g.Prowl
	var M = g.Mate
	W.on = true
	W.restore(null)
	M.restore(null)
	g.save_path = "user://foes_test.json"
	g.city_on = true
	g.dest = "home"
	g.day_n = 5
	g.daytime = true
	g.clock = g.DUSK_END + 20.0
	g._new_run()
	var h = g.hero
	h.pos = g.town.cell_of("registan")["start"] * 48.0
	g.town.last_at = Vector2(-1e6, -1e6)
	g.town.stream(g, 0.5)
	h.pos += Vector2(0, -300)
	g.props = []
	g.enemies = []
	g.build_off = Vector2.ZERO
	var put := func(type: String, dx := 60.0):
		var at: Vector2 = (h.pos + Vector2(dx, 0)) / 48.0
		var e = g._enemy(type, at.x, at.y, [])
		e.hp = 20
		e.state = "chase"
		e.face = PI
		g.time += 1.0
		return e
	var hit := func(e, dmg: int, by: String, dir := Vector2.RIGHT) -> int:
		var was: int = e.hp
		g.fx.by = by
		g._hurt_enemy(e, dmg, dir, 0.0)
		g.fx.by = ""
		return was - e.hp
	# стражник: до выпада обычный удар, после выпада двойной
	var e = put.call("guard")
	ok.call("стражник закрыт", hit.call(e, 2, "cut") == 2)
	e.swing = 0.2
	ok.call("стражник открыт", hit.call(e, 2, "cut") == 4)
	ok.call("запомнил", W.known.has("guard") and not W.known.has("archer"))
	e = put.call("archer", 60.0)
	ok.call("лучник вплотную", hit.call(e, 1, "cut") == 2)
	e.pos.x = h.pos.x + 200.0
	ok.call("лучник издали", hit.call(e, 1, "cut") == 1)
	e = put.call("shield")
	ok.call("щит спереди", hit.call(e, 2, "cut") == 0)
	e.face = 0.0
	ok.call("щит со спины", hit.call(e, 2, "cut") == 4)
	e = put.call("watch")
	var keen: float = g._sight(e)
	W.stone(g, e)
	ok.call("фонарь разбит", e.job.get("dark", false) and g._sight(e) < keen * 0.6)
	e = g.Places.gang(g, h.pos.x / 48.0 + 1.0, h.pos.y / 48.0, [])
	e.hp = 9
	ok.call("камень разбойнику", hit.call(e, 1, "stone") == 2 and e.stun >= 3.0)
	g.enemies = []
	e = put.call("hound", 40.0)
	h.face = 0.0
	g._kick(e.pos)
	ok.call("пёс боится пинка", e.fed_t > 3.0)
	var Foes = load("res://deep_foes.gd")
	e = Foes.make(g, "bones", h.pos + Vector2(60, 0), 1)
	ok.call("кости рубить", hit.call(e, 1, "cut") == 1 and not e.job["raised"])
	hit.call(e, 2, "blunt")
	ok.call("кости раздроблены", e.dead, e.hp)
	e = Foes.make(g, "spark", h.pos + Vector2(60, 0), 1)
	e.hp = 20
	e.job["step"] = "wind"
	ok.call("искра лопнула", hit.call(e, 1, "cut") == 2 and e.job["step"] == "walk")
	ok.call("подсказка", W.tip(3) != "" and not W.known.has(W.tip(3)))
	var kept: Array = W.data()
	W.restore(kept)
	ok.call("сохранение", W.data().size() == kept.size() and kept.size() >= 7, kept)

	# джинн: дым берёт только своё железо; ночью ифрит
	g.enemies = []
	var jug := {"pos": h.pos + Vector2(120, 0), "jug": {"step": "shut", "t": 0.0, "ask": {}, "things": [], "e": null}, "kind": "use"}
	var J = load("res://jinn.gd")
	g.kits_own = ["sling", "bulat"]
	g.kit = "sling"
	h.weapon = null
	h.blade_on = ""
	J.fight(g, jug)
	e = jug["jug"]["e"]
	ok.call("дым", hit.call(e, 2, "cut") == 0 and not e.job["red"])
	g.kit = "bulat"
	ok.call("железо сквозь дым", hit.call(e, 3, "cut") == 1)
	e.gone = true
	P.off = false
	g.clock = P.FROM + 10.0
	J.fight(g, jug)
	e = jug["jug"]["e"]
	ok.call("ифрит", e.job["red"] and e.hp == J.HP + 4)
	for k in 200:
		J.brain(g, e, 0.02)
		if e.job["step"] == "cast":
			break
	ok.call("пять огней", e.job["marks"].size() == 5, e.job["marks"].size())
	# третий побеждённый отдаёт себя в слуги
	for k in 3:
		J.end(g, e)
		var gifts: Array = jug["jug"]["things"]
		ok.call("дары %d" % k, gifts.size() == (4 if k == 2 else 3), gifts.size())
		if k == 2:
			J.gift(g, gifts[3])
	ok.call("слуга", M.have)
	g.enemies = []
	e = put.call("guard", 140.0)
	ok.call("позвал", g.Pets.order(g, e.pos))
	for k in 60:
		M.update(g, 0.02)
	ok.call("ослепил", e.stun > 1.0 and e.state == "search", [e.stun, e.state])
	ok.call("отдыхает", not M.order(g, e.pos) and M.cd > 30.0)
	M.restore(M.data())
	ok.call("слуга в сохранении", M.have)

	# злая ночь
	g.enemies = []
	e = put.call("guard", 300.0)
	e.job = {}
	e.hp = 4
	var calm: float = g._sight(e)
	P.tick = 0.0
	P.update(g, 0.1)
	ok.call("стража злее", P.fierce(e) and e.hp == 5 and g._sight(e) > calm)
	e = P.spawn(g, "bones", h.pos + Vector2(400, 0))
	P.brain(g, e, 0.02)
	ok.call("кости лежат", e.job["step"] == "bones" and e.state == "patrol")
	e.pos = h.pos + Vector2(110, 0)
	for k in 80:
		P.brain(g, e, 0.02)
	ok.call("кости встали", e.job["step"] != "bones" and e.state == "chase", e.job["step"])
	e.job["raised"] = true
	hit.call(e, 9, "cut")
	ok.call("второй раз не встанут", e.dead)
	var calf = P.spawn(g, "calf", h.pos + Vector2(700, 0))
	P.brain(g, calf, 0.02)
	ok.call("телёнок бродит", calf.state == "patrol" and calf.job["idle"])
	g.clock = P.TILL + 5.0
	P.tick = 0.0
	P.update(g, 0.1)
	P.brain(g, calf, 0.02)
	ok.call("рассвет", calf.gone and not g.enemies.any(func(x): return P.fierce(x) and not x.dead))
	# места, где ночью вылезают
	g.clock = P.FROM + 10.0
	for id in P.PLAN:
		var c: Dictionary = g.town.cell_of(id)
		h.pos = c["start"] * 48.0
		h.hp = 5
		g.town.last_at = Vector2(-1e6, -1e6)
		g.town.stream(g, 0.5)
		var was: int = g.enemies.size()
		P.risen = {}
		P.tick = 0.0
		P.update(g, 0.1)
		ok.call("вылезли %s" % id, g.enemies.size() == was + int(P.PLAN[id][1]), [g.lvl.key, was, g.enemies.size()])
	P.off = true
	W.on = false
	M.restore(null)
	return "foes ok=%s %s" % [str(bad.is_empty()), " | ".join(bad)]
