extends RefCounted
# Навесы (tents.gd): --scn --district=city --only=tents_test
# Вора ведут клавиши: с каната на навес, с навеса на навес, Пробел на крышу, порванное полотно, стражник под ногами.
const Rope := preload("res://tools/ropes_test.gd")
static var g
static var T
static var R
static var bad := []


static func _ok(what: String, good: bool, more = "") -> void:
	if not good:
		bad.append("%s %s" % [what, str(more)])


static func _fresh() -> void:
	for t in T.list:
		t["n"] = 0
		t["torn"] = false


# ряд навесов у этого каната: от ближнего к дальнему
static func _row(r: Dictionary, side: int) -> Array:
	var out := []
	var at: Vector2 = R.foot(r, side)
	while out.size() < 6:
		var t = null
		for q in T.list:
			if not q in out and q["pos"].distance_to(at) < T.REACH and (t == null or q["pos"].distance_to(at) < t["pos"].distance_to(at)):
				t = q
		if t == null:
			break
		out.append(t)
		at = t["pos"]
	return out


static func _flying() -> bool:
	return g.hero.roll_t > 0.0


static func run(game) -> String:
	g = game
	T = g.Tents
	R = g.Ropes
	Rope.g = game
	Rope.R = R
	Rope.P = R.Phase
	bad = []
	g.god = false
	g.save_path = "user://tents_test.json"
	g.clock = 400.0
	var h = g.hero
	var free: Array = T.list.filter(func(t): return t["prop"]["name"] == "tent")
	_ok("many", T.list.size() > 45 and free.size() > 18, [T.list.size(), free.size()])
	for t in free:
		_ok("place", not g._blocked(t["pos"], 40.0) and g._prop_pen(t["pos"], 20.0) <= 0.0, t["pos"] / 48.0)
	var chained := 0
	for i in R.by:
		var side := int(i) % 2
		if T.find(R.foot(R.by[i], side), Vector2.ZERO, T.REACH) != null:
			chained += 1
	_ok("by_ropes", chained >= 11, chained)
	if OS.get_cmdline_user_args().has("--dump"):
		for i in R.by:
			print("TENT ", R.where(i), " ", i, " L", _row(R.by[i], 0).map(func(q): return [(q["pos"] / 48.0).snapped(Vector2(0.1, 0.1)), q["prop"]["name"]]), " R", _row(R.by[i], 1).map(func(q): return (q["pos"] / 48.0).snapped(Vector2(0.1, 0.1))))
		for at: Vector2 in [Vector2(212, 94.5), Vector2(239.9, 103.9), Vector2(225.5, 93.8), Vector2(12, 0)]:
			for dy in [-2, -1, 0, 1, 2]:
				var line := ""
				for dx in range(-5, 6):
					line += "#" if g._blocked((at + Vector2(dx, dy) * 0.6) * 48.0, 13.0) else ("o" if g._prop_pen((at + Vector2(dx, dy) * 0.6) * 48.0, 13.0) > 0.0 else ".")
				print("TENT map ", at, " ", line)
			print("TENT near ", g.props.filter(func(q): return q["pos"].distance_to(at * 48.0) < 130.0).map(func(q): return [q["name"], (q["pos"] / 48.0).snapped(Vector2(0.1, 0.1))]))
		print("TENT baz ", T.list.filter(func(q): return q["pos"].x > 200 * 48 and q["pos"].x < 245 * 48 and q["pos"].y < 108 * 48 and q["pos"].y > 88 * 48).map(func(q): return [(q["pos"] / 48.0).snapped(Vector2(0.1, 0.1)), q["prop"]["name"]]))
		print("TENT all ", T.list.size(), " free ", free.size(), " ", bad)
	# с края крыши на навес и дальше по ряду
	var id := ""
	for i in R.by:
		if id == "" and i % 2 == 0 and not R.by[i].get("perch", false) and _row(R.by[i], 0).size() >= 3:
			id = R.where(i)
	_ok("row", id != "", R.by.size())
	var r := Rope._up(id, 0)
	var row := _row(r, 0)
	_ok("on_top", h.rope != null and row.size() >= 3, row.size())
	var hp: int = h.hp
	Rope._run(0.03, h.pos.direction_to(row[0]["pos"]), {"roll": true})
	_ok("jumps", h.rope == null and h.leap.get("tent") != null and is_same(h.leap["tent"], row[0]), h.leap.keys())
	var low := 999.0
	for k in 40:
		Rope._run(0.0167, h.pos.direction_to(row[1]["pos"]))
		low = minf(low, g.Leaps.lift(h))
		if row[0]["n"] > 0:
			break
	_ok("lands_high", row[0]["n"] == 1 and low > T.HIGH - 12.0, low)
	var seen := {}
	var most := 0.0
	for k in 150:
		var next = h.leap.get("tent", h.leap.get("off"))
		var goal := Vector2.DOWN
		for q in row:
			if q["n"] == 0:
				goal = h.pos.direction_to(q["pos"])
				break
		Rope._run(0.0167, goal)
		most = maxf(most, g.Leaps.lift(h))
		if next != null:
			seen[next["pos"]] = true
		if not _flying():
			break
	_ok("along_row", row[1]["n"] > 0 and row[2]["n"] > 0, row.map(func(q): return q["n"]))
	Rope._run(1.6, Vector2.ZERO)
	_ok("ground", not _flying() and h.hp == hp and not g._blocked(h.pos, 12.0) and g._prop_pen(h.pos, 12.0) < 2.0 and h.leap.is_empty(), [h.hp, h.pos / 48.0])
	_ok("height", most > T.HIGH + 30.0 and most < 260.0, most)
	# Пробел вовремя: с первого навеса обратно на крышу
	_fresh()
	r = Rope._up(id, 0)
	row = _row(r, 0)
	Rope._run(0.03, h.pos.direction_to(row[0]["pos"]), {"roll": true})
	var back: Vector2 = row[0]["pos"].direction_to(R.foot(r, 0))
	for k in 60:
		var u: float = g.Leaps.u(h) if _flying() else 0.0
		Rope._run(0.0167, back, {"roll": true} if u > 0.6 and row[0]["n"] == 0 else {})
		if h.rope != null:
			break
	_ok("roof", row[0]["n"] == 1 and Rope._run(1.2, back, {}, func(): return h.rope != null) or h.rope != null, [row[0]["n"], h.leap.keys()])
	_ok("roof_edge", h.rope != null and R.on_ledge(r, h.rope["u"]) and h.rope["up"] == R.HIGH, h.rope != null)
	# пять прыжков на одно полотно: порвалось
	_fresh()
	r = Rope._up(id, 0)
	row = _row(r, 0)
	row[0]["n"] = T.MOST
	Rope._run(0.03, h.pos.direction_to(row[0]["pos"]), {"roll": true})
	Rope._run(1.4)
	_ok("torn", row[0]["torn"] and h.rope == null and not g._blocked(h.pos, 12.0) and h.hp == 5 and T.find(R.foot(r, 0), h.pos.direction_to(row[0]["pos"]), 10.0) == null, [row[0]["torn"], h.hp])
	# стражник под ногами лежит, а в полёте снизу не достать
	_fresh()
	r = Rope._up(id, 0)
	row = _row(r, 0)
	for q in T.list:
		if not is_same(q, row[0]):
			q["torn"] = true
	Rope._run(0.03, h.pos.direction_to(row[0]["pos"]), {"roll": true})
	Rope._run(0.35)
	h.inv_t = 0.0
	g._hurt_hero(1, h.pos + Vector2(20, 0))
	_ok("above", h.hp == 5 and T.above(h), h.hp)
	Rope._run(1.0, Vector2.ZERO, {}, func(): return row[0]["n"] > 0)
	var e = Rope._foe("guard", h.leap["to"] + Vector2(12, 0))
	var life: int = e.hp
	e.stun = 1.0
	Rope._run(0.9, Vector2.ZERO, {}, func(): return e.job.has("felled"))
	_ok("stomp", e.job.has("felled") and e.hp < life and e.stun > 1.0, [e.job, e.hp])
	_fresh()
	# площадка на Базаре: первая лавка с неё достаётся
	for i in R.by:
		if R.by[i].get("perch", false):
			var f: Vector2 = R.foot(R.by[i], 0)
			_ok("perch", not g._blocked(f, 13.0) and T.find(f, Vector2.ZERO, T.REACH) != null, f / 48.0)
	var p: Dictionary = R.by[R.LIST.size()]
	h.pos = R.foot(p, 0) + Vector2(0, 5)
	g.town.stream(g, 9.0)
	g.enemies.clear()
	R.start(g, p, 0)
	Rope._run(1.0)
	_ok("perch_up", h.rope != null and h.rope["phase"] == R.Phase.WALK, h.rope != null)
	Rope._run(0.6, Vector2.DOWN)
	Rope._run(0.9)
	_ok("perch_down", h.rope == null and h.ride == null and not g._blocked(h.pos, 12.0))
	# прыжок от стены на навес
	var t: Dictionary = row[0]
	h.pos = t["pos"] + Vector2(0, 130)
	h.leap = {}
	g.Leaps._go(g, "walloff", Vector2.UP, h.pos + Vector2(0, -120), 30.0)
	_ok("from_wall", h.leap.get("tent") != null, h.leap.keys())
	h.leap["start"] = 34.0
	Rope._run(1.0, Vector2.UP, {}, func(): return h.dodge == "somersault")
	_ok("from_wall_up", h.dodge == "somersault" and g.Leaps.lift(h) > T.HIGH - 20.0, [h.dodge, g.Leaps.lift(h)])
	Rope._run(3.0)
	_fresh()
	return "tents ok=%s %s" % [bad.is_empty(), bad]
