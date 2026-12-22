extends RefCounted
# Проверка своей фишки каждого места: --scn --only=places_test --place=gur
# Без --place проверяет все места подряд.
const City := preload("res://tools/city_test.gd")
const TS := 48.0
const ALL := ["gur"]
static var g


static func run(game) -> String:
	g = game
	City.g = game
	City.bad = []
	var day0: int = g.day_n
	var list: Array = ALL
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--place="):
			list = [a.substr(8)]
	g.clock = g.NIGHT_START
	for id in list:
		_open(id)
		call_place(id)
	g.god = false
	g.day_n = day0
	g.city_on = false
	g._new_run()
	return "place %s ok=%s bad=%s" % [",".join(list), City.bad.is_empty(), str(City.bad)]


static func call_place(id: String) -> void:
	match id:
		"gur": _gur()
		_: _ok("unknown_" + id, false)


# ---------- помощники ----------

static func _ok(name: String, ok: bool, more = "") -> void:
	City._say(name, ok, more)


static func _open(id: String) -> void:
	City._fresh(id)
	g.god = false


static func _at(id: String, v: Vector2) -> Vector2:
	return (g.town.cell_off(id) + v) * TS


# поставить вора; стражу рядом убрать, чтобы не мешала
static func _go(id: String, v: Vector2, alone := true) -> void:
	City._put(_at(id, v))
	g.hero.inv_t = 0.0
	if alone:
		for e in g.enemies:
			if not e.job.has("run") and not g._is_civ(e):
				e.gone = true
		g.enemies = g.enemies.filter(func(e): return not e.gone)


static func _all(id: String, name: String) -> Array:
	return g.town.cell_of(id)["props"].filter(func(p): return p["name"] == name)


static func _haz(id: String, type: String) -> Array:
	return g.town.cell_of(id)["props"].filter(func(p): return p.has("haz") and p["haz"]["type"] == type)


static func _room() -> String:
	var t: Vector2i = g.lvl.tile_of(g.hero.pos)
	return g.lvl.room_name_at(t.x, t.y)


static func _free_spot() -> bool:
	return not g._blocked(g.hero.pos, 13.0)


# ---------- места ----------

static func _gur() -> void:
	var men := _all("gur", "stone_man")
	_ok("men", men.size() == 4, men.size())
	_go("gur", Vector2(10.5, 37.2))
	City._tick(60)
	_ok("asleep", men.all(func(p): return p["wake"] == 0.0 and p["pos"] == p["home"]))
	g._open_chest(City._find("gur", "keychest", "kind"))
	_ok("cup", g.trophies == g.GOAL_VALUE["gur"], g.trophies)
	# спиной к воину он идёт, лицом к нему стоит
	g.hero.face = PI / 2.0
	City._tick(90)
	var top: Dictionary = men[2]
	_ok("walks", top["pos"].distance_to(top["home"]) > 20.0, top["pos"].distance_to(top["home"]))
	g.hero.inv_t = 9.0
	g.hero.face = (top["pos"] - g.hero.pos).angle()
	var was: Vector2 = top["pos"]
	City._tick(50)
	_ok("frozen", top["pos"] == was, top["pos"].distance_to(was))
	# догнал — ударил
	g.hero.inv_t = 0.0
	var hp: int = g.hero.hp
	for i in 400:
		g.hero.face = PI / 2.0
		City._tick()
		if g.hero.hp < hp:
			break
	_ok("hits", g.hero.hp < hp, g.hero.hp)
	# поднялся по верёвке — воины вернулись
	var rope := City._find("gur", "rope")
	City._put(rope["pos"] + Vector2(0, 20))
	g.hero.hp = 5
	g._interact()
	City._tick(5)
	_ok("escaped", _room() == "gr_tomb" and _free_spot() and men.all(func(p): return p["pos"] == p["home"]), _room())
	# решётка жжёт только когда горит
	_open("gur")
	var f: Dictionary = _haz("gur", "fire")[2]
	City._put(f["pos"])
	g.hero.hp = 5
	var burned := -1
	var early := false
	for i in 200:
		g.hero.pos = f["pos"]
		var st: int = g.Tricks.fire_state(g, f["haz"])
		City._tick()
		if g.hero.hp < 5:
			burned = g.Tricks.fire_state(g, f["haz"])
			break
	_ok("fire", burned == 2, burned)
