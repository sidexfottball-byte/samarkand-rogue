extends RefCounted
# Аждаха: все приёмы, верхом по спине, хватка и A-D, конец. --scn --only=ajdaha_test
const Foes := preload("res://deep_foes.gd")
const Aj := preload("res://ajdaha.gd")
static func run(g) -> String:
	var bad := []
	var ok := func(what: String, good: bool, more = "") -> void:
		if not good:
			bad.append("%s %s" % [what, str(more)])
	g.city_on = true
	g.daytime = true
	g.dest = "oldgrave"
	g._new_run()
	seed(4)
	var D = g.deep
	D.enter(g)
	D.floor_n = 9
	D._open(g)
	var room: Dictionary = D.rooms[-1]
	ok.call("гнездо", D.Strata.id_of(9) == "ajdaha" and not D.Gorge.fits(g, room))
	D._wave(g, room)
	ok.call("выходит змей", room["marks"][0][0] == "ajdaha", room["marks"])
	room["marks"] = []
	room["step"] = "fight"
	var box: Rect2i = room["box"]
	var mid := (Vector2(box.position) + Vector2(box.size) * 0.5) * 48.0
	var e = Foes.make(g, "ajdaha", mid, 9)
	room["foes"] = [e]
	g.enemies = [e]
	ok.call("жизни", e.hp == 320 and e.job["boss"], e.hp)
	var h = g.hero
	var tick := func(n: int) -> void:
		for i in n:
			g.time += 1.0 / 60.0
			g._update_play(1.0 / 60.0)
	# кружит, бьёт всеми приёмами, не стоит на месте и не застревает
	var got := {}
	var still := 0
	var worst := 0
	h.pos = mid + Vector2(0, 90)
	for i in 5200:
		h.hp = 6
		h.inv_t = 9.0
		if h.ride != null:
			h.ride = null
		h.pos = mid + Vector2(cos(i * 0.004) * 260.0, sin(i * 0.004) * 60.0 + 10.0)
		var was: Vector2 = e.pos
		tick.call(1)
		got[e.job["step"]] = int(got.get(e.job["step"], 0)) + 1
		still = still + 1 if e.pos.distance_to(was) < 0.1 else 0
		if still > worst:
			worst = still
			got["#"] = [e.job["step"], e.job["t"], e.pos, e.face]
		ok.call("в стене", not g._blocked(e.pos, 8.0)) if i % 60 == 0 else null
		ok.call("голова смотрит", absf(e.face) <= PI + 0.01) if i % 60 == 0 else null
	for s in ["coil", "lunge", "inhale", "breathe", "spit", "whip", "sweep", "wrap"]:
		ok.call("приём " + s, got.has(s), got.keys())
	ok.call("не стоит", worst < 40, [worst, got.get("#")])
	var gap := 0.0
	for i in range(1, e.job["chain"].size()):
		gap = maxf(gap, e.job["chain"][i].distance_to(e.job["chain"][i - 1]))
	ok.call("тело цело", gap < 90.0, gap)
	# чешуя: с пола удар по телу вполовину
	Aj._to(e, "walk")
	g.enemies = [e]
	h.inv_t = 9.0
	h.pos = e.job["chain"][8] + Vector2(0, 40)
	h.face = -PI * 0.5
	var full: int = e.hp
	g._hero_strike()
	ok.call("тело чувствует", e.hp < full, [e.hp, full])
	ok.call("змей на месте", not e.job.has("real"))
	# верхом: тело рядом — E, по спине к загривку, клинок
	e.job["burnt"] = 0.0
	Aj._to(e, "walk")
	h.atk_t = 0.0
	for k: int in [8, 6, 5, 7, 9, 4]:                # витки могли лечь так, что ближе окажется хвост
		h.pos = e.job["chain"][k] + Vector2(0, 40)
		if Aj.step_on(g) != null:
			break
	var tg: Dictionary = g._interact_target()
	ok.call("можно запрыгнуть", tg.get("type", "") == "climb", tg.get("label", tg))
	g.GolemRide.mount(g, e)
	var n := 0
	while h.ride != null and h.ride["step"] in ["mount", "run"] and n < 200:
		tick.call(1)
		n += 1
	ok.call("добежал", h.ride != null and h.ride["step"] == "hold" and n > 20, [h.ride, n])
	full = e.hp
	var stabs := 0
	n = 0
	while h.ride != null and n < 600:
		var r: Dictionary = h.ride
		g.inp["move"] = Vector2(-float(r["side"]), 0) if r["phase"] != "lull" else Vector2.ZERO
		g.inp["left_click"] = r["phase"] == "lull" and r["step"] == "hold"
		var was_step: String = r["step"]
		GolemStep(g, 1.0 / 60.0)
		if h.ride != null and h.ride["step"] == "stab" and was_step == "hold":
			stabs += 1
		n += 1
	g.inp["left_click"] = false
	ok.call("колол", stabs == 4 and full - e.hp >= 50, [stabs, full - e.hp])
	ok.call("скинул", n < 420 and e.job["burnt"] > 5.0 and not e.job.has("rider"), [n, e.job["burnt"]])
	h.leap = {}
	h.roll_t = 0.0
	ok.call("горячего не оседлать", Aj.step_on(g) == null)
	# хватка: пока не жмёшь, давит; A и D по очереди освобождают
	h.hp = 6
	h.inv_t = 0.0
	h.pos = mid
	e.job["spot"] = mid
	e.job["aim"] = 0.0
	Aj._grab(g, e)
	ok.call("схвачен", h.ride != null and h.ride["step"] == "caught", h.ride)
	g.inp["move"] = Vector2.ZERO
	for i in 100:
		Aj.think(g, e, 1.0 / 60.0)
		GolemStep(g, 1.0 / 60.0)
	ok.call("давит", h.hp == 5, h.hp)
	n = 0
	while h.ride != null and n < 400:
		g.inp["move"] = Vector2(1.0 if n / 7 % 2 else -1.0, 0)
		GolemStep(g, 1.0 / 60.0)
		n += 1
	ok.call("вырвался", n < 140 and e.job["step"] == "walk", [n, e.job["step"]])
	g.inp["move"] = Vector2.ZERO
	# половина: пауки и жук, огонь за хвостом
	e.hp = 100
	room["foes"] = [e]
	g.enemies = [e]
	Aj._to(e, "walk")
	h.pos = mid
	D.burns = []
	for i in 200:
		h.hp = 6
		h.inv_t = 9.0
		h.ride = null
		tick.call(1)
	var kin: Array = room["foes"].map(func(x): return x.job["kind"])
	ok.call("подмога", kin.count("spider") == 2 and kin.count("beetle") == 1, kin)
	ok.call("след огня", not D.burns.is_empty())
	ok.call("на горящего не залезть", not Aj.ready(e) and Aj.form(e))
	got = {}
	var hid := 0
	for i in 4200:
		h.hp = 6
		h.inv_t = 9.0
		h.pos = mid + Vector2(cos(i * 0.004) * 260.0, sin(i * 0.004) * 60.0 + 10.0)
		g.enemies = [e]
		D.fires = D.fires.filter(func(f): return f.get("big", false))
		tick.call(1)
		got[e.job["step"]] = true
		if e.job["step"] == "under":
			hid = maxi(hid, int(e.job["hid"]))
	for s in ["spew", "dive", "under", "burst", "whirl", "rain", "lunge"]:
		ok.call("вторая фаза: " + s, got.has(s), got.keys())
	ok.call("весь ушёл под пол", hid > Aj.LINKS, hid)
	for i in 400:
		if e.job["step"] == "walk" and int(e.job["out"]) >= Aj.LINKS:
			break
		h.inv_t = 9.0
		tick.call(1)
	ok.call("весь вылез", int(e.job["out"]) >= Aj.LINKS and int(e.job["hid"]) == 0, [e.job["out"], e.job["hid"], e.job["step"]])
	# отбил ком — он вернулся в морду
	Aj._to(e, "spew")
	e.job["left"] = 1
	e.hp = 100
	D.fires = []
	h.pos = e.pos + Vector2(300, 0) if not g._blocked(e.pos + Vector2(300, 0), 20.0) else e.pos - Vector2(300, 0)
	e.face = (h.pos - e.pos).angle()
	Aj._spew(g, e)
	ok.call("ком летит", D.fires.size() == 1 and D.fires[0]["big"])
	h.face = (e.pos - h.pos).angle()
	h.pos = D.fires[0]["pos"] + (h.pos - e.pos).normalized() * 70.0
	g._hero_strike()
	ok.call("отбил", D.fires[0].get("back", false), D.fires)
	for i in 90:
		h.inv_t = 9.0
		D._sparks(g, 1.0 / 60.0)
	ok.call("в морду", e.hp <= 84 and D.fires.is_empty(), [e.hp, D.fires.size()])
	# конец
	g.enemies = [e]
	room["foes"] = [e]
	g._hurt_enemy(e, 900, Vector2.RIGHT, 0.0)
	ok.call("падает", e.job["step"] == "fall" and not e.dead, e.job["step"])
	for i in 150:
		h.hp = 6
		h.inv_t = 9.0
		tick.call(1)
	ok.call("побеждён", e.dead and not g.props.any(func(p): return p["name"] == "ajseg"), e.dead)
	for a in ["mount", "stride", "cling", "plunge"]:
		ok.call("поза " + a, g.Pix.detailed("rig:%s:down:%s" % [g._hero_style(), a], 0) != null)
	D.leave(g)
	return "ajdaha ok=%s bad=%s" % [bad.is_empty(), str(bad)]


static func GolemStep(g, dt: float) -> void:
	g.GolemRide.tick(g, dt)
