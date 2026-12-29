extends RefCounted
# Нигора-демон: пике и хвост, полёт и крылья, тени на нитях, копии во тьме, сердце. --scn --only=nigora_test
const Foes := preload("res://deep_foes.gd")
const Ni := preload("res://nigora.gd")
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
	D.floor_n = 15
	D._open(g)
	ok.call("ярус", D.Strata.id_of(15) == "demon" and D.Strata.id_of(12) == "knight" and D.Strata.id_of(18) == "dev")
	var box: Rect2i = D.rooms[-1]["box"]
	var mid := (Vector2(box.position) + Vector2(box.size) * 0.5) * 48.0
	var e = Foes.make(g, "demon", mid, 15)
	ok.call("жизни", e.hp == Ni.FULL and e.job["boss"], e.hp)
	g.enemies = [e]
	D.rooms[-1]["foes"] = [e]
	D.rooms[-1]["step"] = "fight"
	var h = g.hero
	h.pos = mid + Vector2(200, 0)
	var tick := func(n: int) -> void:
		for i in n:
			h.hp = 6
			h.inv_t = 9.0
			g.time += 1.0 / 60.0
			g._update_play(1.0 / 60.0)
	for n: int in [4, 3, 1]:                 # у каждого приёма своя картинка
		e.job["wide"] = n
		for way in Ni.COMBOS[n]:
			for m: String in way:
				if not m in ["skim", "clutch", "blink"]:
					ok.call("картинка " + m, Ni.Mob.strip("demon", Ni.act(e, m)) != null, n)
	for a in ["roar", "roar_2", "tow", "tow_3", "buck", "buck_3", "hug_2", "pull_2", "fall_2", "lose_3", "lose_2", "wing"]:
		ok.call("картинка " + a, Ni.Mob.strip("demon", a) != null)
	for v in g.props:
		ok.call("столбов нет", v["name"] != "pillar" or not Rect2(box).has_point(v["pos"] / 48.0), v["pos"])
	# приёмы двух крылатых частей; с места не встаёт
	var want := {4: ["hurl", "dive", "skim", "cast", "gust", "claw", "sting", "clutch", "blink"], 3: ["whirl", "dive", "skim", "cast", "hurl", "claw", "sting", "gust", "clutch", "blink"]}
	for n: int in [4, 3]:
		e.job["wide"] = n
		e.job["bag"] = []
		e.job["queue"] = []
		e.pos = mid
		Ni._to(e, "walk")
		var got := {}
		var rocks := false
		var darts := false
		for i in 3600:
			g.enemies = [e]
			h.pos = mid + Vector2.from_angle(i * 0.008) * Vector2(210.0, 120.0)
			tick.call(1)
			e.hp = Ni.FLOOR[n] + 40
			got[e.job["step"]] = true
			rocks = rocks or not e.job["rocks"].is_empty()
			darts = darts or not e.job["darts"].is_empty()
			ok.call("в зале", not g._blocked(e.pos, 8.0), e.pos)
		for s in want[n]:
			ok.call("приём %d %s" % [n, s], got.has(s), got.keys())
		ok.call("камни и иглы %d" % n, rocks and darts)
	# хвост: схватил, долез, отрезал крыло
	for n: int in [4, 3]:
		e.job["wide"] = n
		e.hp = Ni.FLOOR[n] + 40
		e.pos = mid
		h.ride = null
		h.roll_t = 0.0
		h.leap = {}
		Ni._to(e, "skim")
		e.job["t"] = 0.3
		h.pos = mid + Vector2(60, 30)
		ok.call("зовёт за хвост %d" % n, Ni.step_on(g) == e, [h.ride, h.carry, h.roll_t, e.job["step"]])
		Ni.mount(g, e)
		tick.call(46)
		ok.call("летит %d" % n, h.ride != null and h.ride["step"] == "run" and e.job["step"] == "tow", h.ride)
		for i in 900:
			if h.ride == null or not h.ride["step"] in ["run", "haul"]:
				break
			h.ride["phase"] = "lull"
			h.ride["pt"] = 0.0
			h.ride["gait"] += 0.01
			tick.call(1)
		ok.call("у крыла %d" % n, h.ride != null and h.ride["step"] == "hold", h.ride)
		for k in 3:
			if h.ride != null:
				Ni.pierce(g, h.ride, e)
		ok.call("крыла нет %d" % n, Ni.arms(e) == n - 1 and e.hp == Ni.FLOOR[n] and h.ride == null and e.job["rags"].size() == 5 - n, [Ni.arms(e), e.hp, h.ride])
		tick.call(80)
	# тени: нить натягивается у каждой, перерезал все пять — дальше тьма
	var kin := {}
	h.leap = {}
	h.roll_t = 0.0
	for i in 5400:
		if Ni.arms(e) != 2:
			break
		g.enemies = [e]
		h.pos = mid + Vector2.from_angle(i * 0.01) * Vector2(180.0, 90.0)
		tick.call(1)
		for s in e.job["shades"]:
			ok.call("тень в зале", not g._blocked(s["pos"], 4.0), s["kin"])
			if s["st"] == "taut" and s["t"] > 0.3 and not s["gone"]:
				kin[s["kin"]] = true
				var seg: Array = Ni.strand(e, s)
				h.pos = (seg[0] as Vector2).lerp(seg[1], 0.4)
				Ni.bat(g)
				ok.call("нить режется", e.job["shades"].any(func(q): return q["gone"]), s["kin"])
				for q in e.job["shades"]:
					if q["gone"]:
						kin[q["kin"]] = true
				break
	ok.call("все тени вышли", kin.size() == 4, kin.keys())
	ok.call("нити порваны", Ni.arms(e) == 1 and e.hp == Ni.FLOOR[2], [Ni.arms(e), e.hp, e.job["step"], e.job["round"]])
	ok.call("тьма", Ni.Arenas.dim < 0.5)
	g.Weak.on = true
	# копии: ложная лопается, настоящая ранена
	for turn in 6:
		if Ni.bare(e):
			break
		for i in 200:
			if e.job["step"] == "round" and e.job["t"] > 0.2:
				break
			tick.call(1)
		ok.call("четверо", e.job["folk"].size() == Ni.PACK and e.job["folk"].filter(func(f): return f["real"]).size() == 1, e.job["step"])
		for f in e.job["folk"]:
			if not f["real"] and not f["gone"]:
				h.pos = f["pos"] + Vector2(20, 0)
				Ni.bat(g)
				ok.call("копия лопнула", f["gone"])
				break
		var was: int = e.hp
		g._hurt_enemy(e, 5, Vector2.LEFT, 0.0)
		ok.call("настоящая ранена", e.hp < was and e.job["step"] == "melt", [was, e.hp])
	ok.call("сердце открыто", Ni.bare(e) and e.hp >= 1, e.hp)
	tick.call(60)
	ok.call("копий на полу не осталось", g.props.filter(func(p): return p.get("witch", false)).is_empty())
	# сердце
	for turn in 4:
		if e.dead or e.job["step"] == "fall":
			break
		Ni._to(e, "skim")
		e.job["t"] = 0.3
		h.ride = null
		h.leap = {}
		h.roll_t = 0.0
		h.pos = e.pos + Vector2(50, 20)
		ok.call("зовёт к сердцу", Ni.step_on(g) == e, e.job["step"])
		Ni.mount(g, e)
		tick.call(46)
		ok.call("висит на сердце", h.ride != null and h.ride["step"] == "hold", h.ride)
		for k in 4:
			if h.ride != null:
				Ni.pierce(g, h.ride, e)
		if h.ride != null:
			tick.call(40)
	ok.call("падает", e.job["step"] == "fall", e.job["step"])
	tick.call(170)
	ok.call("повержена", e.dead and g.story.get("nigora_down", false))
	ok.call("свет вернулся", Ni.Arenas.dim == 1.0)
	g.Weak.on = false
	D.leave(g)
	return "nigora ok=%s bad=%s" % [bad.is_empty(), str(bad.slice(0, 10))]
