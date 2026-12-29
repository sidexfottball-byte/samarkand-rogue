extends RefCounted
# Сюжетные сценки включаются сами: --scn --district=city --only=tale_test
const City := preload("res://tools/city_test.gd")
const TS := 48.0
static var g


static func _frame(n := 1) -> void:
	for k in n:
		g.time += 1.0 / 30.0
		if g.mode == "lair" and not g.Stage.on.is_empty() or g.mode == "play" and not g.Stage.on.is_empty():
			g.Stage.tick(g, 1.0 / 30.0)
			g.Tale.after(g)
		elif g.mode == "play":
			g._update_play(1.0 / 30.0)
			g.hero.hp = maxi(g.hero.hp, 3)


static func _until(what: Callable, secs: float) -> bool:
	for k in int(secs * 30.0):
		if what.call():
			return true
		_frame()
	return what.call()


static func _saw(id: String) -> bool:
	return not g.Stage.on.is_empty() and g.Stage.on["id"] == id


# пробел: сценка уходит
static func _skip() -> void:
	_frame(20)
	g.inp["roll"] = true
	_frame()
	g.inp["roll"] = false


static func run(game) -> String:
	g = game
	City.g = g
	City.bad = []
	var T = g.Tale
	var was: Dictionary = g.story.duplicate(true)
	T.force = true
	var nm: String = g.hero_name
	g.hero_name = "Тимур"
	g.story = {"seen": ["prologue", "fence_intro", "seal", "friend", "maid", "palace"], "letters": [], "fence": "spare", "friend": true, "keys": true, "ending": "", "scenes": [], "beast": false}
	g.Bosses.restore(null)
	g.clock = 300.0
	for id in ["bazaar", "slums", "registan", "observatory"]:
		City._fresh(id)
		g.enemies = g.enemies.filter(func(e): return e.type == "merchant")      # никто не мешает стоять
		var at: Vector2 = g.hero.pos
		var clock: float = g.clock
		var mask: bool = g.Mask.on
		City._say("%s: сразу не начинается" % id, g.Stage.on.is_empty(), "")
		City._say("%s: началась сама" % id, _until(func(): return _saw(id), 12.0), [g.lvl.key, g.Stage.on.get("id", ""), g.hero.pos / TS])
		if id == "bazaar":
			City._say("%s: доиграла" % id, _until(func(): return not _saw(id), 90.0), "")
			City._say("за сценкой сразу гиря", _saw("weight"), g.Stage.on.get("id", ""))
			_skip()
			var W := preload("res://tools/weight_test.gd")
			W.g = g
			_frame(60)
			City._say("гиря подменена", W.play(g, 90.0), "")
			_frame(40)
			_skip()
			City._say("за гирей сразу ключ", _until(func(): return _saw("belt"), 3.0) and T.seen(g, "weight"), g.story["scenes"])
			g.story["scenes"].append_array(["belt", "shard"])      # дальше: belt_test и shard_test
			_until(func(): return false, 1.0)
			T.quit(g)
			g.hero.pos = at
		elif id == "slums":
			_skip()
			City._say("за сценкой сразу водонос", _until(func(): return _saw("water"), 4.0), g.Stage.on.get("id", ""))
			g.story["scenes"].append_array(["water", "bone", "ataman"])      # дальше: water_test и bone_test
			T.quit(g)
			g.hero.pos = at
		elif id == "registan":
			_skip()
			City._say("за сценкой сразу канаты", _until(func(): return _saw("wire"), 4.0), g.Stage.on.get("id", ""))
			g.story["scenes"].append_array(["wire", "barrack"])      # дальше: tightrope_test и barrack_test
			T.quit(g)
			g.hero.pos = at
		elif id == "observatory":
			_skip()
			City._say("за сценкой сразу круги", _until(func(): return _saw("rings"), 4.0), g.Stage.on.get("id", ""))
			g.story["scenes"].append_array(["rings", "moon"])      # дальше: rings_test и moon_test
			T.quit(g)
			g.hero.pos = at
		else:
			_skip()
			City._say("%s: пробел" % id, _until(func(): return g.Stage.on.is_empty(), 3.0), "")
		City._say("%s: вор на своём месте" % id, g.hero.pos.distance_to(at) < 60.0 and not g._blocked(g.hero.pos, 8.0), [at / TS, g.hero.pos / TS])
		City._say("%s: время и повязка прежние" % id, absf(g.clock - clock) < 20.0 and g.Mask.on == mask, [clock, g.clock])
		_frame(200)
		City._say("%s: второй раз не идёт" % id, g.Stage.on.is_empty() and T.seen(g, id), "")
	# дворец: у калитки тихо, во дворе — пир
	City._fresh("palace")
	g.enemies = g.enemies.filter(func(e): return e.boss == "zulmat")
	_frame(170)
	City._say("дворец: у калитки не начинается", g.Stage.on.is_empty(), "")
	g.hero.pos = (g.town.cell_off("palace") + Vector2(32.0, 20.6)) * TS
	City._say("дворец: пир во дворе", _until(func(): return _saw("palace"), 8.0), [g.lvl.key, g.hero.pos / TS])
	_skip()
	City._say("дворец: за пиром поднос", _until(func(): return _saw("tray"), 4.0), g.Stage.on.get("id", ""))
	g.story["scenes"].append_array(["tray", "lamps", "chamber"])      # дальше: tray_test и lamps_test
	T.quit(g)
	_until(func(): return g.Stage.on.is_empty(), 3.0)
	# бой с Зулмат-беком: он человек, чудища нет
	g.Bosses.go(g, "palace", g.hero.pos)
	var F: Dictionary = g.Bosses.F
	City._say("Зулмат-бек человек", F.get("man", false) and not F.get("beast", false), F.get("name", ""))
	F["e"].hp = 25
	_frame(60)
	City._say("вторая повадка без чудища", g.Bosses.F["phase"] == 2 and not g.Bosses.F.get("out", false), [g.Bosses.F["phase"], g.Bosses.F.get("out", false)])
	g.Bosses.end(g, g.Bosses.F["e"])
	City._say("Нигора вышла", _until(func(): return _saw("nigora"), 5.0), [g.houses.on, g.Stage.on.get("id", "")])
	City._say("дворец ещё не пройден", not g.Bosses.beaten.has("palace") and g.town != null, "")
	_skip()
	City._say("бой со зверем", _until(func(): return g.Bosses.F.get("beast", false), 4.0), [g.houses.on, g.Bosses.F.get("name", "")])
	# вышел проигравшим: дверь на месте, Зулмат-бека уже нет, бой можно начать снова
	g.houses.leave(g, Vector2.INF, true)
	_frame(10)
	var gate = g.props.filter(func(p): return p["name"] == "tale_gate")
	City._say("Зулмат-бека во дворце нет", not g.enemies.any(func(e): return e.boss == "zulmat" and not e.gone and not e.dead), "")
	City._say("дверь ждёт", gate.size() == 1 and g.story["beast"], gate.size())
	City._say("сохранение помнит дверь", JSON.parse_string(JSON.stringify(g.story))["beast"] == true, "")
	if gate.size() == 1:
		var p: Vector2 = gate[0]["pos"] + Vector2(0, 30)
		City._say("к двери можно подойти", not g._blocked(p, 10.0), p / TS)
		g.hero.pos = p
		_frame(3)
		gate[0]["use"].call(g, gate[0])
	City._say("снова зверь", g.Bosses.F.get("beast", false), "")
	F = g.Bosses.F
	F["e"].hp = 20
	_frame(240)
	City._say("темнота у зверя", g.Bosses.F["phase"] == 2 and g.Bosses.F["dark"] > 0.0, g.Bosses.F["phase"])
	g.Bosses.end(g, g.Bosses.F["e"])
	City._say("отец", _until(func(): return _saw("father"), 5.0), g.Stage.on.get("id", ""))
	City._say("отец доиграл, сила Нигоры", _until(func(): return _saw("power"), 60.0), g.Stage.on.get("id", ""))
	City._say("сила Нигоры доиграла", _until(func(): return g.Stage.on.is_empty(), 60.0), "")
	City._say("домой", g.mode == "win" and g.story["ending"] == "road" and not g.story["beast"] and g.Bosses.beaten.has("palace"), [g.mode, g.story["ending"], g.Bosses.beaten])
	g._enter_lair()
	City._say("финал ждёт Нигору", g.Stage.on.is_empty() and (g.scene == null or g.scene["id"] != "end_road"), [g.scene, g.Stage.on.get("id", "")])
	City._say("цель: Нигора", g.Goals.left(g)[0]["id"] == "nigora", g.Goals.left(g)[0])
	g.scene = null
	g.story["nigora_down"] = true
	City._say("цель снята", g.Goals.left(g).all(func(q): return q["id"] != "nigora"), "")
	g._enter_lair()
	City._say("финал в логове", _saw("finale"), [g.scene, g.Stage.on.get("id", "")])
	_until(func(): return g.Stage.on.is_empty(), 60.0)
	City._say("после финала свободная игра", g.mode == "lair" and g.Stage.on.is_empty() and "end_road" in g.story["seen"] and g.scene == null, [g.mode, g.story["seen"]])
	g._enter_lair()
	City._say("финал один раз", g.Stage.on.is_empty(), "")
	# порядок не ломается, если хозяин квартала уже побит
	g.story["scenes"] = []
	g.Bosses.beaten["slums"] = "force"
	City._fresh("slums")
	_frame(200)
	City._say("побитому хозяину сценка не нужна", g.Stage.on.is_empty(), "")
	T.force = false
	g.story["scenes"] = []
	City._fresh("bazaar")
	_frame(200)
	City._say("в старых проверках молчит", g.Stage.on.is_empty(), "")
	g.story = was
	g.hero_name = nm
	g.Bosses.restore(null)
	return "tale ok=%s bad=%s" % [City.bad.is_empty(), " | ".join(City.bad)]
