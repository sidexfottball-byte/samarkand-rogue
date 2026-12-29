extends RefCounted
# Четырёхрукий рыцарь: щит и спина, цепь на столбе, летающий щит, ярость. --scn --only=knight_test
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
	ok.call("ярус", D.Strata.id_of(12) == "knight" and D.Strata.id_of(9) == "ajdaha" and D.Strata.id_of(15) == "dev")
	var box: Rect2i = D.rooms[-1]["box"]
	var mid := (Vector2(box.position) + Vector2(box.size) * 0.5) * 48.0
	var e = Foes.make(g, "knight", mid, 12)
	ok.call("жизни", e.hp == 180 and e.job["boss"], e.hp)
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
	for a in ["idle", "walk", "roar", "cutr", "cutl", "cross", "whirl", "throw", "tug", "tugcut", "bash", "mill", "disc", "walko", "cutro", "cutlo", "crosso", "fall", "bola", "plate"]:
		ok.call("картинка " + a, Kn.Mob.strip("knight", a) != null)
	# спереди щит, сзади нет
	e.face = 0.0
	Kn._to(e, "rest")
	h.pos = e.pos + Vector2(70, 0)
	g._hurt_enemy(e, 5, Vector2.LEFT, 0.0)
	ok.call("щит держит", e.hp == 180, e.hp)
	h.pos = e.pos - Vector2(70, 0)
	g._hurt_enemy(e, 5, Vector2.RIGHT, 0.0)
	ok.call("спина открыта", e.hp < 180, e.hp)
	# седьмой удар в спину: отпор
	e.job["took"] = 0
	for k in 7:
		Kn.ward(g, e)
	ok.call("отпор", e.job["step"] == "coil", e.job["step"])
	# первая фаза: все приёмы
	e.hp = 180
	Kn._to(e, "walk")
	var got := {}
	for i in 3600:
		g.enemies = [e]
		h.pos = mid + Vector2(cos(i * 0.006) * 330.0, sin(i * 0.006) * 90.0 + 20.0)
		if g._blocked(h.pos, 14.0):
			h.pos = mid
		tick.call(1)
		e.hp = 180
		got[e.job["step"]] = true
	for s in ["cut", "cross", "whirl", "throw", "reel", "brace", "bash", "rest"]:
		ok.call("приём " + s, got.has(s), got.keys())
	ok.call("до половины щит в руке", not got.has("disc") and not got.has("mill") or got.has("coil"), got.keys())
	# цепь в столб
	var p = null
	for q in g.props:
		if q["name"] == "pillar" and q["pos"].distance_to(mid) < 700.0 and not g._blocked(q["pos"] + Vector2(-200, 0), 20.0):
			p = q
	ok.call("столбы есть", p != null)
	if p != null:
		var many: int = g.props.size()
		e.pos = p["pos"] + Vector2(-180, 0)
		h.pos = p["pos"] + Vector2(70, 0)
		e.face = 0.0
		e.job["dir"] = Vector2.RIGHT
		e.job["spot"] = e.pos + Vector2(40, 0)
		Kn._to(e, "throw")
		for i in 40:
			tick.call(1)
			if e.job["step"] == "tug":
				break
		ok.call("намоталась", e.job["step"] == "tug", e.job["step"])
		var cuts := 0
		for i in 200:
			h.pos = e.pos + Vector2(-80, 0)
			var was: bool = e.job["fx"]
			tick.call(1)
			cuts += 1 if e.job["fx"] and not was else 0
			if e.job["step"] != "tug":
				break
			ok.call("спина открыта у столба", Kn.open(g, e), e.job["t"])
		ok.call("рубит привязанный", cuts >= 2, cuts)
		ok.call("столб сломан", g.props.size() == many - 1, [many, g.props.size()])
	# половина жизни
	e.hp = 85
	Kn._to(e, "walk")
	h.pos = e.pos + Vector2(200, 0)
	tick.call(3)
	ok.call("ярость", e.job["step"] == "rage", e.job["step"])
	tick.call(110)
	var kin: Array = D.rooms[-1]["foes"].map(func(x): return x.job.get("kind", x.type))
	ok.call("подмога", kin.count("bones") == 2 and kin.count("shield") == 1, kin)
	got = {}
	var flew := 0
	for i in 4200:
		g.enemies = [e]
		D.rooms[-1]["foes"] = [e]
		h.pos = mid + Vector2(cos(i * 0.005) * 300.0, sin(i * 0.005) * 90.0 + 20.0)
		if g._blocked(h.pos, 14.0):
			h.pos = mid
		tick.call(1)
		e.hp = 85
		got[e.job["step"]] = true
		if e.job["loose"]:
			flew += 1
			ok.call("щит в зале", not g._blocked(e.job["to"], 4.0), e.job["to"])
			ok.call("без щита открыт", Kn.open(g, e) or e.job["step"] in ["mill", "rage"], e.job["step"])
	for s in ["cut", "cross", "whirl", "disc", "coil", "mill", "brace"]:
		ok.call("вторая фаза " + s, got.has(s), got.keys())
	ok.call("щит летал", flew > 100 and flew < 4000, flew)
	e.hp = 40
	Kn._to(e, "walk")
	tick.call(2)
	ok.call("голем", D.rooms[-1]["foes"].any(func(x): return x.job.get("kind", "") == "golem"))
	g.enemies = [e]
	D.rooms[-1]["foes"] = [e]
	# конец
	e.job["loose"] = true
	e.hp = 1
	Kn._to(e, "walk")
	g._hurt_enemy(e, 9, Vector2.RIGHT, 0.0)
	ok.call("падает", e.job["step"] == "fall" and not e.dead, e.job["step"])
	tick.call(100)
	ok.call("пал", e.dead)
	for a in ["roar", "fall"]:
		ok.call("вид", Kn.Mob.strip("knight", a) != null)
	D.leave(g)
	return "knight ok=%s bad=%s" % [bad.is_empty(), str(bad.slice(0, 8))]
