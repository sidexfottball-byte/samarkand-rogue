extends RefCounted
# Хозяин логова: серии дубиной, обманка, трещина, двойной прыжок и ярость. --scn --only=dev_test
const Foes := preload("res://deep_foes.gd")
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
	D.floor_n = 3
	D._open(g)
	var box: Rect2i = D.rooms[-1]["box"]
	var mid := (Vector2(box.position) + Vector2(box.size) * 0.5) * 48.0
	var e = Foes.make(g, "dev", mid, 3)
	ok.call("жизни больше", e.hp == 170, e.hp)
	ok.call("телёнок прежний", Foes.make(g, "calf", mid + Vector2(300, 0), 3).hp == 10)
	g.enemies = [e]
	var h = g.hero
	h.inv_t = 9999.0
	var tick := func(n: int) -> void:
		for i in n:
			h.hp = 6
			g.time += 1.0 / 60.0
			g._update_play(1.0 / 60.0)
	# вблизи два удара подряд
	h.pos = mid + Vector2(80, 0)
	var falls := 0
	var was := 0.0
	for i in 400:
		tick.call(1)
		h.pos = e.pos + Vector2(80, 0)
		if e.job["step"] == "lift":
			falls += 1 if float(e.job["t"]) < was - 0.2 else 0
			was = e.job["t"]
		elif e.job["step"] == "rest":
			break
	ok.call("серия", falls == 1 and e.job["step"] == "rest", [falls, e.job["step"]])
	# издали пускает трещину, и она доходит до вора по очереди
	e.pos = mid + Vector2(-200, 0)
	e.job.merge({"hop": 99.0, "slammed": false, "crack_at": 0.0}, true)
	Foes._to(e, "walk")
	var far := 0.0
	var seen := 0
	for i in 200:
		h.pos = e.pos + Vector2(400, 0)
		tick.call(1)
		for b in D.blasts:
			far = maxf(far, b["pos"].distance_to(e.pos))
			seen = maxi(seen, D.blasts.size())
			ok.call("трещина земляная", b.get("earth", false))
		if e.job["step"] == "aim":
			break
	ok.call("трещина", far > 380.0 and seen > 3, [far, seen])
	# прыгает перед бегущим
	e.job["runs"] = Vector2(0, 200)
	ok.call("ведёт", Foes._mark(g, e).y > h.pos.y + 60.0, [Foes._mark(g, e), h.pos])
	# половина жизни: зовёт мышей и телёнка, прыгает два раза подряд
	D.blasts = []
	D.rooms[-1]["foes"] = [e]
	D.rooms[-1]["step"] = "fight"
	e.hp = 80
	e.job["hop"] = 99.0
	Foes._to(e, "walk")
	h.pos = e.pos + Vector2(300, 0)
	tick.call(4)
	var kin: Array = D.rooms[-1]["foes"].map(func(x): return x.job["kind"])
	ok.call("подмога", kin.count("bat") == 2 and kin.count("calf") == 1, kin)
	g.enemies = [e]
	D.rooms[-1]["foes"] = [e]
	Foes._to(e, "walk")
	e.job["hop"] = 0.0
	e.job["crack_at"] = g.time + 99.0
	var lands := 0
	var prev := ""
	for i in 400:
		h.pos = e.pos + Vector2(250, 0) if e.job["step"] == "walk" else h.pos
		tick.call(1)
		if e.job["step"] == "land" and prev != "land":
			lands += 1
		if prev == "land" and e.job["step"] == "walk":
			break
		prev = e.job["step"]
	ok.call("два прыжка", lands == 2, lands)
	# марид: все заклинания по кругу, потом кувшин; с половины жизни зовёт джиннов и гонит стену огня
	e = Foes.make(g, "marid", mid, 6)
	ok.call("марид крепче", e.hp == 200, e.hp)
	D.rooms[-1]["foes"] = [e]
	g.enemies = [e]
	h.pos = mid + Vector2(220, 0)
	for part in 2:
		var got := {}
		var most := 0
		for i in 2400:
			g.enemies = [e]
			tick.call(1)
			if e.job["step"] in ["burn", "lift"]:
				got[e.job["spell"]] = true
			most = maxi(most, D.blasts.size())
			if e.job["step"] == "jug":
				break
		ok.call("заклинания %d" % part, got.size() == 4 + part and e.job["step"] == "jug", [got.keys(), e.job["step"]])
		ok.call("огонь %d" % part, most > (12 if part == 1 else 1), most)
		if part == 0:
			e.hp = 90
			e.job["casts"] = 0
			Foes._to(e, "walk")
	kin = D.rooms[-1]["foes"].map(func(x): return x.job["kind"])
	ok.call("джинны", kin.count("spark") == 2 and kin.count("drummer") == 1, kin)
	D.leave(g)
	return "dev ok=%s bad=%s" % [bad.is_empty(), str(bad)]
