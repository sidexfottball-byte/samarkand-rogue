extends RefCounted
# Проверка починок: --scn --only=mend_test
# Разговор не меняет оружие, узор пола под ногами, форма как у того стражника, бой не зависает, строители ходят.
const City := preload("res://tools/city_test.gd")
const TS := 48.0
static var g


static func _ok(name: String, ok: bool, more = "") -> void:
	City._say(name, ok, more)


static func _tick(n: int) -> void:
	for i in n:
		g._process(1.0 / 60.0)


static func run(game) -> String:
	g = game
	City.g = game
	City.bad = []
	City._fresh("observatory")
	g.god = true
	# узор на полу помечен плоским
	var floor_art: Array = g.town.cell_of("observatory")["props"].filter(func(p): return p["name"] in ["floor_star", "star_plate", "dial"])
	_ok("узор", floor_art.size() > 6 and floor_art.all(func(p): return p.get("flat", false)), floor_art.size())
	# колесо и цифры в разговоре
	g.Talk.open(g, null, "Проба", "elder", "?", [{"t": "а"}, {"t": "б"}, {"t": "в", "off": "нельзя"}])
	g.Talk.turn(g, 1)
	_ok("колесо", g.Talk.on["sel"] == 1)
	g.Talk.turn(g, 1)
	g.Talk.choose(g, 2)
	_ok("закрытый ответ", g.Talk.on != null and g.Talk.on["line"] == "нельзя")
	g.Talk.close()
	# форма такая, какая была на страже
	for q in [["watch", "watch"], ["guard", "guard"], ["archer", "archer"], ["guard", "captain"], ["shield", "shield"]]:
		var e = g._enemy(q[0], g.hero.pos.x / TS, g.hero.pos.y / TS, [])
		e.style = q[1]
		e.pos = g.hero.pos + Vector2(20, 0)
		e.dead = true
		e.searched = true
		var got: Dictionary = g._nearby_guard_uniform(g.hero.pos)
		_ok("снять " + q[1], got.get("obj") == e)
		g._do_interact(got) if g.has_method("_do_interact") else g._interact()
		_ok("форма " + q[1], g._hero_style() == "as_" + q[1] and g._wearing("uniform"), g._hero_style())
		var kept: Dictionary = g.dress.data()
		g.dress.coat = "guard"
		g.dress.restore(g, kept)
		_ok("сохранилась " + q[1], g.dress.coat == q[1])
		for m in ["idle", "sneak", "tumble", "brace", "steal", "climb"]:
			_ok("движение %s %s" % [q[1], m], not g.Pix.Hero3D.frame(q[1], "down", m, 0).is_empty())
		g.enemies.erase(e)
	g.worn["body"] = ""
	_builders()
	_rooms()
	return "mend ok=%s bad=%s" % [str(City.bad.is_empty()), str(City.bad)]


static func _builders() -> void:
	City._fresh("home")
	g.god = true
	g.clock = 500.0
	var sites: Array = g.houses.doors.filter(func(d): return d["kind"] == "site")
	_ok("стройки есть", not sites.is_empty())
	var seen := 0
	for d in sites.slice(0, 4):
		g.enemies = g.enemies.filter(func(e): return not e.job.has("builder"))
		g.hero.pos = d["at"] + Vector2(0, 130)
		d.erase("set_day")
		g.Works._stage(g, d)
		var men: Array = g.enemies.filter(func(e): return e.job.has("builder"))
		var last := {}
		var did := {}
		for f in 2700:
			for e in men:
				last[e] = e.pos
				g.Works.Builders.live(g, e, 1.0 / 60.0)
				if last[e].distance_to(e.pos) > 4.0:
					_ok("прыжок", false, [d["id"], last[e], e.pos])
					return
				did[e] = did.get(e, {})
				did[e][e.job["step"]] = true
		for e in men:
			seen += 1
			_ok("ходит", did[e].has("fetch") and did[e].has("back") and did[e].has("work"), [d["id"], did[e].keys(), e.job["spot"], e.job["side"]])
	_ok("строителей видели", seen > 2, seen)


static func _rooms() -> void:
	City._fresh("oldgrave")
	g.god = true
	var D = g.deep
	D.enter(g)
	D.floor_n = 3
	D._open(g)
	var r: Dictionary = D.rooms[-1]
	var b: Rect2i = r["box"]
	var mid := (Vector2(b.position) + Vector2(b.size) * 0.5) * TS
	g.hero.pos = mid + Vector2(0, 150)
	_tick(160)
	_ok("бой с дэвом", r["step"] == "fight" and r["foes"].size() == 1, r["step"])
	var e = r["foes"][0]
	# вылетел за стену: сам вернулся
	e.pos = Vector2(b.position) * TS + Vector2(-400, 0)
	e.job["step"] = "walk"
	_tick(120)
	_ok("вернулся", Rect2(b.position * 48, b.size * 48).has_point(e.pos), e.pos)
	# пропал из мира живым: комната всё равно открывается и отдаёт клад
	e.gone = true
	_tick(4)
	_ok("открылась", r["step"] == "open", r["step"])
	var chest: Array = g.props.filter(func(p): return p.has("spill") and Rect2(b.position * 48, b.size * 48).has_point(p["pos"]))
	_ok("клад", chest.size() == 1 and not g.props.any(func(p): return p.has("bar")))
	if chest.size() == 1:
		g.hero.pos = chest[0]["pos"] + Vector2(0, 44)
		_ok("клад берётся", g._interact_target().get("obj") == chest[0], g._interact_target().get("label", ""))
	D.leave(g)