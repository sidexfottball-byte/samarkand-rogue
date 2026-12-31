extends RefCounted
# Медь: оружие между каменным и железным, инструмент и ковка мехами: --scn --district=city --only=copper_test
const City := preload("res://tools/city_test.gd")
const Arms := preload("res://tools/arms_test.gd")
static var g


static func _ok(what: String, good: bool, more = "") -> void:
	City._say(what, good, more)


# игрок-автомат у наковальни. false — не доковал
static func forge(gm, secs := 60.0) -> bool:
	var K = gm.Kovka
	for n in int(secs * 60.0):
		if gm.smithy.work.is_empty():
			break
		var q: Dictionary = gm.smithy.work["hot"]
		gm.inp["move"] = Vector2.ZERO
		gm.inp["interact"] = false
		gm.inp["left_click"] = false
		gm.inp["forge_hold"] = false
		if q["path"].is_empty():
			match q["step"]:
				"pump": gm.inp["forge_hold"] = q["heat"] < (0.76 if fmod(q["t"], 0.6) < 0.4 else 0.66)
				"beat": gm.inp["interact"] = not q["used"] and K.off_beat(q) < 0.04
				"dip": gm.inp["interact"] = true
		gm.smithy.update(gm, 1.0 / 60.0)
	gm.inp["forge_hold"] = false
	gm.inp["interact"] = false
	return gm.smithy.work.is_empty()


static func run(game) -> String:
	g = game
	City.g = g
	City.bad = []
	Arms.g = g
	Arms.F = g.Feats
	var C = g.Copper
	var W: Dictionary = g.WEAPONS
	var A: Dictionary = g.Mettle.ATK
	# ---- между камнем и железом
	for k: String in g.Tiers.COPPER:
		var id := "copper_" + k
		_ok("удар между: " + id, A["stone_" + k] < A[id] and A[id] <= A[k], [A["stone_" + k], A[id], A[k]])
		_ok("прочность между: " + id, W["stone_" + k]["max"] < W[id]["max"] and (W[k]["max"] < 0 or W[id]["max"] < W[k]["max"]), W[id]["max"])
		var row: Array = g.Combos.LIST[id].map(func(q): return q["m"])
		for other: String in g.Combos.LIST:
			_ok("серия %s как у %s" % [id, other], other == id or g.Combos.LIST[other].map(func(q): return q["m"]) != row)
		for m: String in row:
			_ok("нет кадров " + m, FileAccess.file_exists("res://art/hero/%s.png" % m) or ResourceLoader.exists("res://art/hero/%s.png" % m))
	# ---- ни в лавках, ни у стражи
	for d in ["bazaar", "craft", "slums", "caravan"]:
		City._fresh(d)
		for p in g.town.props_all if g.town != null else g.props:
			if p["kind"] == "trade":
				_ok("на прилавке нет меди", not (p["goods"] as Array).any(func(q): return String(q).begins_with("copper_")), p["goods"])
	# ---- супер-удары
	Arms._room()
	var h = g.hero
	for w: String in C.WEAPONS:
		Arms._ready_with(w)
		_ok("в руке " + w, g.Feats.id(g) == w and g._arm_mat() == "copper", g.Feats.id(g))
	var foe := func(type: String, dx: float, dy := 0.0):
		var e = Arms._foe(type, dx, dy)
		e.job.erase("brain")
		return e
	var hit := func(w: String) -> void:
		h.pos = Arms.mid
		h.kb = Vector2.ZERO
		h.face = 0.0
		h.feat = w
		h.move = ""
		g.Feats.strike(g)
	Arms._ready_with("copper_sabre")
	var e = foe.call("guard", 170.0)
	var back = foe.call("guard", 170.0, 40.0)
	back.face = 0.0
	var boss = foe.call("guard", 170.0, -40.0)
	boss.job["bossy"] = true
	var lit: float = g._light_at(h.pos)
	hit.call("copper_sabre")
	_ok("блик слепит, если светло", (e.stun > 1.0) == (lit >= 0.32), [e.stun, lit])
	_ok("спиной и боссу всё равно", back.stun <= 0.0 and boss.stun <= 0.0, [back.stun, boss.stun])
	e.job.erase("coped")
	e.stun = 0.0
	_ok("сбить с толку выходит", C.fool(g, e, 1.0) and e.stun >= 1.0)
	e.stun = 0.0
	_ok("второй раз подряд не выходит", not C.fool(g, e, 1.0) and e.stun == 0.0)
	Arms._ready_with("copper_spear")
	e = foe.call("shield", 110.0)
	hit.call("copper_spear")
	_ok("подсечка валит и щитоносца", e.job.has("felled") and e.hp < 60 and e.hp > 50, [e.job, e.hp])
	Arms._ready_with("copper_mace")
	e = foe.call("shield", 130.0)
	hit.call("copper_mace")
	_ok("гул роняет щит", e.brk_t > 3.0 and e.stun > 1.0 and not g._shield_blocks(e, Vector2.RIGHT), [e.brk_t, e.stun])
	Arms._ready_with("copper_axe")
	e = foe.call("shield", 100.0)
	hit.call("copper_axe")
	_ok("зацеп тянет к себе", e.kb.x < -200.0 and e.hp < 60 and e.brk_t > 3.0, [e.kb, e.hp])
	Arms._ready_with("copper_dagger")
	e = foe.call("guard", 70.0)
	hit.call("copper_dagger")
	_ok("уколол и отскочил", h.kb.x < -300.0 and e.hp < 60, [h.kb, e.hp])
	# ---- ковка: каждая вещь от мехов до бадьи
	h.inv = []
	h.weapon = null
	g._enter_lair()
	g.scene = null
	h = g.hero
	h.inv = []
	h.weapon = null
	var Y = g.Yard
	var S = g.smithy
	var K = g.Kovka
	K.always = true
	C.restore({})
	for id: String in C.WEAPONS + ["tool_axe", "tool_pick", "tool_spade", "sabre", "kard", "mail"]:
		h.inv = []
		S.bag = 0
		S.iron = 30
		g.kits_own = ["sling"]
		g.clothes_own.erase("mail")
		Y.res = {"wood": 30, "clay": 0, "brick": 0, "stone": 30, "copper": 30}
		var r: Dictionary = S.todo(g).filter(func(q): return q["id"] == id and not q.has("temper"))[0]
		_ok("начал " + id, S.start(g, r) and K.on(g))
		var n: int = S.work["hot"]["rounds"]
		_ok("картинка " + id, K.look(g)[0].get_width() > 10)
		var done := forge(g)
		var got: bool = h.inv.any(func(q): return q["id"] == id) or C.has(id.trim_prefix("tool_")) or id in g.kits_own or id in g.clothes_own
		_ok("выковал " + id, done and got, [done, h.inv, n])
		_ok("цена " + id, S.iron == 30 - int(r.get("iron", 0)) and int(Y.res["copper"]) == 30 - int(r.get("copper", 0)) and int(Y.res["wood"]) == 30 - int(r.get("wood", 0)), [S.iron, Y.res])
	# отошёл: медь цела
	Y.res["copper"] = 9
	S.start(g, S.todo(g).filter(func(q): return q["id"] == "copper_mace")[0])
	g.inp["move"] = Vector2.RIGHT
	for n in 20:
		S.update(g, 1.0 / 60.0)
	_ok("задел клавишу: ковка идёт", not S.work.is_empty())
	for n in 30:
		if not S.work.is_empty():
			S.update(g, 1.0 / 60.0)
	g.inp["move"] = Vector2.ZERO
	_ok("ушёл: медь цела", S.work.is_empty() and Y.res["copper"] == 9)
	# закалка и отмычки остались быстрыми
	S.iron = 30
	S.start(g, S.todo(g).filter(func(q): return q["id"] == "picks")[0])
	_ok("отмычки по-старому", not K.on(g) and not S.work.is_empty())
	S.work = {}
	K.always = false
	# ---- инструмент
	_ok("второй не нужен, пока цел", not S.todo(g).any(func(q): return String(q["id"]).begins_with("tool_")))
	_ok("сохраняется", JSON.stringify(C.data()) != "{}")
	C.restore(JSON.parse_string(JSON.stringify(C.data())))
	_ok("и читается", C.has("axe") and C.has("pick") and C.has("spade"), C.tools)
	C.restore({"pick": 2, "axe": "x", "чужое": 5, "spade": 9999})
	_ok("чужое не читается", C.tools == {"pick": 2, "spade": C.TOOLS["spade"]["life"]}, C.tools)
	_ok("бьёт вдвое и стирается", C.bite(g, "pick") == 2 and C.bite(g, "pick") == 2 and C.bite(g, "pick") == 1 and not C.has("pick"), C.tools)
	C.restore({})
	return "copper ok=%s bad=%s" % [City.bad.is_empty(), " | ".join(City.bad)]
