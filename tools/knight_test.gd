extends RefCounted
# Четырёхрукий рыцарь: латы, руки долой по одной, щит обратно, по цепи к шлему. --scn --only=knight_test
const Foes := preload("res://deep_foes.gd")
const Kn := preload("res://knight.gd")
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
	D.floor_n = 12
	D._open(g)
	ok.call("ярус", D.Strata.id_of(12) == "knight" and D.Strata.id_of(9) == "ajdaha" and D.Strata.id_of(15) == "demon" and D.Strata.id_of(18) == "dev")
	var box: Rect2i = D.rooms[-1]["box"]
	var mid := (Vector2(box.position) + Vector2(box.size) * 0.5) * 48.0
	var e = Foes.make(g, "knight", mid, 12)
	ok.call("жизни", e.hp == 200 and e.job["boss"], e.hp)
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
	# все картинки на месте
	for a in 4:
		e.job["wide"] = 4 - a
		for way in Kn.COMBOS[4 - a]:
			for m: String in way:
				if m in ["toss", "whirl", "spin"]:
					continue
				ok.call("картинка " + m, Kn.Mob.strip("knight", Kn.act(e, m)) != null, 4 - a)
		for m in ["idle", "walk", "whirl", "throw", "tug"]:
			ok.call("картинка " + m, Kn.Mob.strip("knight", Kn.act(e, m)) != null, 4 - a)
	for a in ["roar", "bola", "plate", "armr", "arms", "fall_1", "lose_3", "lose_2", "lose_1", "buck", "buck_3", "buck_1", "disc_2", "spin_2", "spin_1", "jabr", "jabl_3"]:
		ok.call("картинка " + a, Kn.Mob.strip("knight", a) != null)
	e.job["wide"] = 4
	for v in g.props:
		ok.call("столбов нет", v["name"] != "pillar" or not Rect2(box).has_point(v["pos"] / 48.0), v["pos"])
	# латы держат отовсюду
	e.face = 0.0
	Kn._to(e, "rest")
	for s in [1, -1]:
		h.pos = e.pos + Vector2(70 * s, 0)
		g._hurt_enemy(e, 5, Vector2.LEFT * s, 0.0)
	ok.call("латы держат", e.hp == 200, e.hp)
	# каждая из четырёх сторон боя: свои приёмы
	var want := {4: ["cutr", "cutl", "stabr", "chopr", "kick", "punch", "toss", "whirl", "throw"], 3: ["cutl", "stabl", "chopl", "kick", "punch", "toss", "whirl"],
		2: ["punch", "fist", "kick", "head", "toss", "whirl", "spin"], 1: ["fist", "kick", "head", "whirl", "spin", "tug"]}
	for n: int in [4, 3, 2, 1]:
		e.job["wide"] = n
		e.job["loose"] = false
		e.job["bag"] = []
		e.job["queue"] = []
		e.pos = mid
		Kn._to(e, "walk")
		var got := {}
		var flew := false
		for i in 3000:
			g.enemies = [e]
			h.pos = e.pos + Vector2.from_angle(i * 0.006) * Vector2(150.0, 90.0)
			if g._blocked(h.pos, 14.0):
				h.pos = mid
			tick.call(1)
			e.hp = Kn.FLOOR[n] + 40
			got[e.job["step"]] = true
			if e.job["loose"]:
				flew = true
				ok.call("щит в зале", not g._blocked(e.job["to"], 4.0), e.job["to"])
		for s in want[n]:
			ok.call("приём %d %s" % [n, s], got.has(s), got.keys())
		ok.call("щит летал %d" % n, flew == (n > 1))
	# сабля в полу: взбежал, срезал три раза, рука упала
	var climb := func(n: int, step: String) -> void:
		Kn._to(e, "lose")
		tick.call(50)
		e.job["wide"] = n
		e.job["loose"] = false
		e.hp = Kn.FLOOR[n] + 40
		e.pos = mid
		e.face = 0.0
		h.pos = mid + Vector2(150, 30)
		h.ride = null
		e.job["spot"] = Kn.tip(e) if n > 2 else mid + Vector2(330, 10)
		e.job["n"] = 0
		Kn._to(e, step)
		e.job["hit"] = true
		e.job["fx"] = true
		h.pos = (e.job["spot"] as Vector2) + Vector2(20, 30)
		ok.call("зовёт наверх %d" % n, Kn.step_on(g) == e, [h.ride, h.carry, g.hero_drag, h.steal, h.roll_t, h.dead, e.job["step"], e.job.has("rider"), e.dead])
		Kn.mount(g, e)
		for i in 90:
			tick.call(1)
			if h.ride == null or h.ride["step"] == "hold":
				break
		ok.call("наверху %d" % n, h.ride != null and h.ride["step"] == "hold", h.ride)
	for n: int in [4, 3]:
		climb.call(n, "stuck")
		for k in 3:
			if h.ride != null:
				Kn.pierce(g, h.ride, e)
		ok.call("рука упала %d" % n, Kn.arms(e) == n - 1 and e.hp == Kn.FLOOR[n] and h.ride == null and e.job["limbs"].size() == 5 - n, [Kn.arms(e), e.hp, h.ride])
		tick.call(90)
	# щит вернули дважды: руки со щитом нет
	for k in 2:
		e.job["queue"] = []
		Kn._to(e, "walk")
		e.pos = mid
		h.pos = mid + Vector2(260, 0)
		Kn._send(g, e, h.pos - e.pos)
		for i in 60:
			h.pos = mid + Vector2(260, 0)
			tick.call(1)
			if e.job["to"].distance_to(h.pos) < 80.0:
				break
		h.face = PI
		Kn.bat(g)
		ok.call("отбил", e.job["disc"].get("back", false), e.job["disc"])
		for i in 120:
			tick.call(1)
			if not e.job["loose"]:
				break
	ok.call("щит долой", Kn.arms(e) == 1 and e.hp == 80, [Kn.arms(e), e.hp])
	tick.call(90)
	# цепь: по ней до щели, четыре удара, скинул; и так до конца
	var trips := 0
	e.hp = 80
	while trips < 9 and e.job["step"] != "fall":
		var hp: int = e.hp
		climb.call(1, "tug")
		e.hp = hp
		trips += 1
		for k in Kn.EYES:
			if h.ride != null:
				Kn.pierce(g, h.ride, e)
		for i in 60:
			if h.ride == null:
				break
			tick.call(1)
		ok.call("скинул", h.ride == null)
	ok.call("четыре или пять раз", trips >= 3 and trips <= 5, trips)
	ok.call("пал", e.job["step"] == "fall", [e.job["step"], e.hp])
	tick.call(150)
	ok.call("рассыпался", e.dead or not e in g.enemies)
	D.leave(g)
	return "knight ok=%s bad=%s" % [bad.is_empty(), str(bad.slice(0, 8))]
