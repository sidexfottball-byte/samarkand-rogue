extends "res://tools/film_keys.gd"
# Езда на големе настоящими клавишами: увернулся, влез, удержался, вогнал клинок, разнёс врагов, спрыгнул.
# xvfb-run -a godot --rendering-driver opengl3 --fixed-fps 60 --path . -s res://tools/ride_film.gd -- \
#   --shot=папка/f.png --wait=99999 --district=city:oldgrave --clock=900 --every=5 [--kit=knife] [--seed=N] [--part=hold|smash]
const Golem := preload("res://golem.gd")
const Ride := preload("res://golem_ride.gd")
const Foes := preload("res://deep_foes.gd")
var down := {}
var golem


func _key(k: String, on: bool) -> void:
	if down.get(k, false) != on:
		down[k] = on
		_press(k, on)


func _go() -> void:
	var kit := "sabre"
	var part := ""
	var floor_n := 4
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="): shot = a.substr(7)
		if a.begins_with("--every="): every = int(a.substr(8))
		if a.begins_with("--kit="): kit = a.substr(6)
		if a.begins_with("--part="): part = a.substr(7)
		if a.begins_with("--floor="): floor_n = int(a.substr(8))
		if a.begins_with("--seed="): seed(int(a.substr(7)))
		if a == "--quiet": quiet = true
	for k in 30: await _tick(false)
	g.kits_own = [kit]
	g.kit = kit
	g.god = false
	g.hero.pets = []
	g.hero.torch = 2
	g.deep.enter(g)
	g.deep.floor_n = floor_n
	g.deep._open(g)
	var r: Dictionary = g.deep.rooms[-1]
	r["step"] = "open"
	g.enemies.clear()
	g.traps = []
	g.props = g.props.filter(func(p): return p["name"] == "lampstand")
	var b: Rect2i = r["box"]
	var mid: Vector2 = (Vector2(b.position) + Vector2(b.size) * 0.5) * 48.0
	g.title_t = 0.0
	g.msgs.clear()
	golem = Golem.make(g, mid + Vector2(-60, 0), floor_n)
	Golem._to(golem, "walk")
	Ride.niche(g, Vector2(mid.x / 48.0 - 4.0, b.position.y + 0.3), floor_n)
	g._prop("pillar", mid.x / 48.0 + 4.4, mid.y / 48.0 - 1.4, [[Vector2(0, -6), 18.0]], true)
	for v: Vector2 in [Vector2(3.6, 1.6), Vector2(4.6, 1.9)]:
		g._prop("crate", mid.x / 48.0 + v.x, mid.y / 48.0 + v.y, g._circ(20.0))
	g.hero.pos = mid + Vector2(-220, 40)
	g.cam_f = mid - Vector2(640, 380)
	aim = Vector2(120, 0)
	for k in 10: await _tick(false)
	var on := false
	for k in 60 * 40:
		_play()
		if Ride.on(g.hero) and g.hero.ride["step"] == "drive":
			break
		await _tick(not quiet)
	print("FILM приручил ", Ride.on(g.hero), " сердец ", g.hero.hp)
	for k in down.keys(): _key(k, false)
	if not Ride.on(g.hero) or part == "hold":
		quit()
		return
	# теперь враги: выходят из пола
	for q in [["bones", 190, -30], ["bones", 230, 50], ["calf", 300, 0], ["spark", 250, -70]]:
		var at: Vector2 = golem.pos + Vector2(q[1], q[2])
		Foes.make(g, q[0], at, 1)
		g.fx.arrive(g, q[0], at)
	await _run(0.7)
	for k in 60 * 13:
		if not Ride.on(g.hero): break
		var foes: Array = g.enemies.filter(func(e): return e != golem and not e.dead)
		var goal: Vector2 = Vector2.INF
		if not foes.is_empty():
			foes.sort_custom(func(a, c): return a.pos.distance_to(golem.pos) < c.pos.distance_to(golem.pos))
			goal = foes[0].pos
		else:
			var left: Array = g.props.filter(func(p): return p["name"] in ["pillar", "crate"] and not p.get("broken", false) or p.has("weak") and not p["open"])
			if left.is_empty() or g.props.any(func(p): return p.has("weak") and p["open"]): break
			left.sort_custom(func(a, c): return a["pos"].distance_to(golem.pos) - (900.0 if a.has("weak") else 0.0) < c["pos"].distance_to(golem.pos) - (900.0 if c.has("weak") else 0.0))
			goal = left[0]["pos"]
		var to: Vector2 = goal - golem.pos
		aim = to
		var hit := to.length() < 118.0
		_key("lmb", hit)
		_steer(to if not hit else Vector2.ZERO)
		await _tick(not quiet)
	for k in down.keys(): _key(k, false)
	await _run(0.3)
	if Ride.on(g.hero):
		_key("A", true)
		await _run(0.25)
		_key("space", true)
		await _run(0.1)
		_key("space", false)
		_key("A", false)
	await _run(1.6)
	print("FILM кадров ", kept, " сердец ", g.hero.hp, " голем ", golem.dead)
	quit()


func _steer(v: Vector2) -> void:
	v = v.normalized() if v.length() > 8.0 else Vector2.ZERO
	_key("D", v.x > 0.38)
	_key("A", v.x < -0.38)
	_key("S", v.y > 0.38)
	_key("W", v.y < -0.38)


# играет как человек: ждёт замаха, уходит вбок перекатом, лезет, держится, бьёт в затишье
func _play() -> void:
	var h = g.hero
	_key("E", false)
	_key("space", false)
	if Ride.on(h):
		var r: Dictionary = h.ride
		var s := -float(r["side"]) if r["phase"] != "lull" and r["pt"] > 0.12 else 0.0
		_key("S", false)
		_key("W", false)
		_key("D", s > 0.0)
		_key("A", s < 0.0)
		_key("lmb", r["step"] == "hold" and r["phase"] == "lull" and r["pt"] > 0.18 and r["pt"] < 0.4 and r["n"] > 0)
		return
	var j: Dictionary = golem.job
	aim = golem.pos - h.pos
	match j["step"]:
		"walk", "up": _steer(golem.pos + Vector2(-124, 30) - h.pos)
		"wind":
			var out: Vector2 = Vector2(0.35, 1.0)
			_steer(out if j["t"] > 0.42 else Vector2.ZERO)
			if j["t"] > 0.5 and j["t"] < 0.56: _key("space", true)
		"stuck":
			_steer(golem.pos + Vector2(0, 20) - h.pos if j["t"] > 0.15 else Vector2.ZERO)
			if j["t"] > 0.4 and not g._interact_target().is_empty(): _key("E", true)
		_: _steer(Vector2.ZERO)
