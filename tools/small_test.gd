extends RefCounted
# Мелочи: погладить зверя, спуск по верёвке, указатели. --scn --district=city --only=small_test
const City := preload("res://tools/city_test.gd")
const DT := 1.0 / 60.0
static var g


static func _ok(n: String, yes: bool, more = "") -> void:
	City._say(n, yes, str(more))


static func _tick(n := 1) -> void:
	for i in n:
		g.time += DT
		g._update_play(DT)
		for k in ["roll", "throw", "interact"]:
			g.inp[k] = false


static func run(game) -> String:
	g = game
	City.g = g
	City.bad = []
	City._fresh("home")
	g.Road.whole = true
	g.tutor.finish(g)
	_signs()
	_pets()
	_slide()
	return "small ok=%s bad=%s" % [City.bad.is_empty(), " | ".join(City.bad)]


static func _signs() -> void:
	var S = load("res://signs.gd")
	for c in g.lvl.cells:
		var id: String = c["id"]
		var links: Array = g.town.links_of(id)
		_ok("доски на все проходы: " + id, S.TO[id].size() == links.size(), [S.TO[id].size(), links.size()])
		var want: int = S.TO[id].filter(func(q): return not q.is_empty()).size()
		var ps: Array = c["props"].filter(func(p): return p["name"] == "signpost")
		_ok("указатели стоят: " + id, ps.size() == want, "%d из %d" % [ps.size(), want])
		for p in ps:
			# ближнее место с доски правда ближе с этой стороны, чем в обход: путь есть
			var to: String = p["towns"][0]
			var road: Array = g.lvl.path(p["pos"] - p["side"] * 40.0, g.lvl.cells.filter(func(q): return q["id"] == to)[0]["start"] * 48.0)
			if "palace" in [id, to]:      # ворота дворца заперты по сюжету
				continue
			_ok("%s → %s: дорога есть" % [id, to], road.size() > 3, road.size())


static func _pets() -> void:
	City._fresh("home")
	g.Road.whole = true
	for kind in ["dog", "cat", "monkey", "horse"]:
		g.hero.pets = [{"kind": kind, "own": true, "with": true, "lv": 1, "pos": g.hero.pos + Vector2(40, 0), "hid": 0}]
		var a: Dictionary = g.hero.pets[0]
		_tick(40)
		if a.has("hp"):
			a["hp"] = 1
		var o: Dictionary = g.Petting.near(g)
		_ok("подсказка: " + kind, String(o.get("label", "")).begins_with("Погладить"), o.get("label", ""))
		g.Petting.start(g, {"a": a, "kind": kind, "name": "x"})
		_ok("гладит: " + kind, g.Petting.on(g.hero) and g.hero.pos.distance_to(a["pos"]) < 90.0, g.hero.pos.distance_to(a["pos"]))
		var p: Array = g.Petting.pose(g.hero)
		_ok("поза есть: " + kind, not g.Pix.Hero3D.frame("hero", "right", p[0], p[1]).is_empty() or not g.Pix.Hero3D.on)
		_tick(60)
		if kind != "horse":
			_ok("вылечил и подбодрил: " + kind, a["hp"] == g.Petting.Pets.full(a) and a["glad"] > 100.0, a.get("glad"))
		_tick(80)
		_ok("отпустил сам: " + kind, g.hero.ride == null)
		_ok("второй раз за день без навязчивой подсказки: " + kind, g.Petting.near(g).is_empty() or g.aim_at.distance_to(a["pos"]) < 70.0)
	var a2: Dictionary = g.hero.pets[0]
	g.Petting.start(g, {"a": a2, "kind": "horse", "name": "x"})
	_tick(30)
	g.inp["move"] = Vector2.LEFT
	_tick(4)
	g.inp["move"] = Vector2.ZERO
	_ok("шагнул: перестал гладить", g.hero.ride == null)
	g.hero.pets = []


static func _slide() -> void:
	var R = load("res://ropes.gd")
	var h = g.hero
	h.pos = g.hero.pos
	var r: Dictionary = R.by.values().filter(func(q): return not q.get("perch", false))[0] if not R.by.is_empty() else {}
	if r.is_empty():
		_ok("канат нашёлся", false)
		return
	R.stand(g, r, 0)
	_tick(6)
	g.inp["move"] = Vector2.DOWN
	var t := 0
	var slid := false
	while h.rope != null and t < 240:
		_tick()
		slid = slid or h.rope != null and h.rope["phase"] == R.Phase.DOWN
		t += 1
	g.inp["move"] = Vector2.ZERO
	_ok("съехал по верёвке на улицу", slid and h.rope == null and not g._blocked(h.pos, 12.0), [slid, t, h.pos])
	_ok("сердца целы", h.hp >= 5, h.hp)
