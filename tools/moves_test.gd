extends RefCounted
# Боевые приёмы и станция: --scn --district=city --only=moves_test. Приём набирается настоящими нажатиями.
const City := preload("res://tools/city_test.gd")
const Moves := preload("res://moves.gd")
const Art := preload("res://moves_art.gd")
const Station := preload("res://station.gd")
const Talents := preload("res://talents.gd")
const DT := 1.0 / 60.0
const KEYS := {"ЛКМ": ["left_click", "attack"], "ПКМ": ["throw"], "C": ["kick"], "E": ["interact"]}
static var g


static func _ok(n: String, yes: bool, more = "") -> void:
	City._say(n, yes, str(more))


static func _tick(n := 1) -> void:
	for i in n:
		g.time += DT
		g._update_play(DT)
		for k in ["left_click", "attack", "throw", "kick", "interact", "roll", "steal2"]:
			g.inp[k] = false


static func _tap(key: String) -> void:
	for k in KEYS[key]:
		g.inp[k] = true
	_tick(1)
	_tick(11)


static var _at := Vector2.INF
static func _spot() -> Vector2:
	if _at != Vector2.INF:
		return _at
	for k in 1500:
		var p: Vector2 = g.hero.pos + Vector2.from_angle(k * 0.7) * k * 1.4
		var ok := true
		for x in [-160, -100, -50, 0, 50, 100, 160, 220]:
			for y in [-30, 0, 30]:
				var q := p + Vector2(x, y)
				ok = ok and not g._blocked(q, 16.0) and g._prop_pen(q, 20.0) <= 0.0 and g.lvl.is_floor(floori(q.x / 48.0), floori(q.y / 48.0))
		if ok:
			_at = p
			return p
	return g.hero.pos


# стражник в драке с вором на чистом месте
static func _stage(two := false, kind := "guard") -> Array:
	Moves.stop(g, false)
	Moves.clear()
	for q in g.enemies:      # лежачие от прошлых приёмов иначе возвращаются в список и приём цепляет их
		q.dead = true
		q.gone = true
	g.enemies.clear()
	g.inp["move"] = Vector2.ZERO
	g.hero.ride = null
	g.hero.hide = null
	g.hero.weapon = null
	g.hero.hurt_t = 0.0
	g.hero.atk_cd = 0.0
	g.hero.atk_t = 0.0
	g.hero.kick_t = 0.0
	g.hero.kb = Vector2.ZERO
	var at := _spot()
	g.hero.pos = at
	g.hero.face = 0.0
	g.inp["aim"] = at + Vector2(50, 0)
	var out := []
	for i in (2 if two else 1):
		var e = g._enemy(kind, 0, 0, [], PI)
		e.pos = at + Vector2(52 + i * 70, 0)
		e.home = e.pos
		e.state = "chase"
		e.alert = 1.0
		e.stun = 30.0      # стоит и ждёт: в тесте не бьёт и не уходит
		out.append(e)
	return out


static func _finish() -> int:
	var n := 0
	while Moves.on(g) and n < 900:
		_tick(1)
		n += 1
	return n


# настоящая клавиша или мышь, как от игрока: через опрос ввода, а не в обход него
static func _real(key: String) -> void:
	for down in [true, false]:
		var ev: InputEvent
		if key in ["E", "C"]:
			ev = InputEventKey.new()
			ev.keycode = KEY_E if key == "E" else KEY_C
			ev.physical_keycode = ev.keycode
		else:
			ev = InputEventMouseButton.new()
			ev.button_index = MOUSE_BUTTON_LEFT if key == "ЛКМ" else MOUSE_BUTTON_RIGHT
		ev.pressed = down
		Input.parse_input_event(ev)
		Input.flush_buffered_events()
		for i in (1 if down else 11):
			g._poll_input()
			_tick(1)


# приём с E, когда стражник замахивается: «Обезоружить» не должно его перебивать
static func _by_hand() -> void:
	var was := [g.autotest, g.live, g.mode]
	g.autotest = false
	g.live = true
	g.mode = "play"
	g.kit = "sabre"
	Moves.known = {"z24": true}      # «Через плечо»: E, ЛКМ, ЛКМ, E
	var e = _stage()[0]
	e.stun = 0.0
	e.windup = 0.6
	_ok("на замахе E отдана приёму", g._interact_target(true).get("type", "") != "disarm" and Moves.takes_e(g), g._interact_target(true).get("type", ""))
	_real("E")
	_ok("E не обезоружила", e.armed and g.hero.weapon == null and Moves.buf == ["E"], [e.armed, g.hero.weapon, Moves.buf])
	for k in ["ЛКМ", "ЛКМ", "E"]:
		_real(k)
	_ok("приём с E играется с клавиатуры и мыши", Moves.on(g) and Moves.S["id"] == "z24", [Moves.buf, e.state, e.hp])
	_finish()
	# атаке саблей нужна сабля: с пращой не идёт и говорит, чего не хватает; E по-прежнему обезоруживает
	g.kit = "sling"
	Moves.known = {"z36": true}      # «Скрещение»: E, ПКМ, ПКМ, ЛКМ, рубит своей саблей
	e = _stage()[0]
	e.stun = 0.0
	e.windup = 0.6
	_ok("атака с пращой: E обезоруживает", g._interact_target(true).get("type", "") == "disarm" and not Moves.takes_e(g))
	g.floaters.clear()
	for k in ["E", "ПКМ", "ПКМ", "ЛКМ"]:
		_tap(k)
	var said: Array = g.floaters.map(func(f): return f["text"])
	_ok("атака с пращой не идёт и сказано про саблю", not Moves.on(g) and said.any(func(t): return "сабля" in t), said)
	_each()
	# щитоносец — элита: ни захват, ни атака его не берут, а E рядом с ним работает как обычно
	for id in ["z24", "z09", "z04"]:
		g.kit = "sabre" if id == "z04" else "sling"
		Moves.known = {id: true}
		var sh = _stage(false, "shield")[0]
		sh.stun = 0.0
		var taken := Moves.takes_e(g)
		for key in Moves.keys_of(Art.move(id)):
			_real(key)
		_ok("щитоносца не берёт " + id, not taken and not Moves.on(g) and Moves.buf.is_empty(), [taken, Moves.buf])
	g.autotest = was[0]
	g.live = was[1]
	g.mode = was[2]
	g.hero.weapon = null
	g.kit = "sabre"


# все приёмы настоящими кнопками против стражника, который не стоит столбом.
# Захваты и защита с одной пращой, атаки со своим оружием
static func _each(kind := "guard") -> void:
	var all: Dictionary = Art.data()["moves"]
	var broke := []
	for id in all:
		var two: bool = int(all[id]["two"]) == 1
		var weapon: String = all[id]["weapon"]
		g.hero.weapon = null
		g.kit = "sling" if id in Moves.FREE or weapon != "sabre" else "sabre"
		Moves.known = {id: true}
		var foes := _stage(two, kind)
		if not id in Moves.FREE and weapon != "sabre":
			g.hero.weapon = {"id": weapon, "dur": 99, "max": 99, "src": "test"}
		for q in foes:
			q.stun = 0.0
		var hp: int = foes[0].hp
		for key in Moves.keys_of(all[id]):
			_real(key)
		if not Moves.on(g) or Moves.S["id"] != id:
			broke.append("%s не пошёл: набрано %s, стража %s" % [id, Moves.buf, foes[0].state])
			continue
		var n := _finish()
		if Moves.on(g) or foes[0].hp >= hp:
			broke.append("%s не доиграл или не задел: кадров %d из %d, идёт %s, hp %d→%d, мёртв %s, в списке %s, вор мёртв %s" % [id, n, Moves.S.get("m", {}).get("frames", []).size(), Moves.on(g), hp, foes[0].hp, foes[0].dead, g.enemies.has(foes[0]), g.hero.dead])
	g.hero.weapon = null
	_ok("все набираются в драке: " + kind, broke.is_empty(), broke)
	if kind != "guard":
		return
	# лучник: пятится, как в игре, но пока на нём набирают приём, стоит
	for id in ["z24", "z28", "z09", "z04"]:
		g.kit = "sabre" if id == "z04" else "sling"
		Moves.known = {id: true}
		_stage()
		g.enemies.clear()
		var a = g._enemy("archer", 0, 0, [], PI)
		a.pos = g.hero.pos + Vector2(60, 0)
		a.home = a.pos
		a.state = "chase"
		a.alert = 1.0
		for key in Moves.keys_of(all[id]):
			_real(key)
		_ok("на лучнике " + id, Moves.on(g) and Moves.S["id"] == id and is_same(Moves.S["foes"][1], a), [Moves.buf, a.state, a.pos.distance_to(g.hero.pos)])
		var was_hp: int = a.hp
		_finish()
		_ok("лучнику досталось " + id, a.hp < was_hp, [was_hp, a.hp])


static func run(game) -> String:
	g = game
	City.g = g
	City.bad = []
	_all()
	return "moves ok=%s bad=%s" % [City.bad.is_empty(), " | ".join(City.bad)]


static func _all() -> void:
	g.save_path = "user://moves_test.json"
	g.god = true
	g.clock = g.NIGHT_START
	var all: Dictionary = Art.data()["moves"]
	_ok("четырнадцать приёмов", all.size() == 14 and Moves.listed("sabre").size() == 12 and Moves.listed("pchak").size() == 1 and Moves.listed("mace").size() == 1, [all.size(), Moves.listed("sabre").size()])
	# у каждого приёма есть свои кадры вора, одежды и стражи
	var lost := []
	for id in all:
		var who := [""] + (["f"] if int(all[id]["two"]) == 1 else [])
		var paths := ["res://art/hero/mv_%s.png" % id, "res://art/hero/chapan/mv_%s.webp" % id, "res://art/hero/leather/mv_%s.webp" % id]
		for s in who:
			for style in Moves.STYLES:
				paths.append("res://art/people/%s/mv_%s%s.webp" % [style, id, s])
		for p in paths:
			if not ResourceLoader.exists(p):
				lost.append(p)
	_ok("кадры на месте", lost.is_empty(), lost.slice(0, 4))
	var same := {}
	for id in all:
		same[str(Moves.keys_of(all[id])) + all[id]["weapon"]] = same.get(str(Moves.keys_of(all[id])) + all[id]["weapon"], []) + [id]
	# приём за уровень: с уровня 2 по одному, покупать не надо
	var Levels = load("res://move_levels.gd")
	Moves.restore(null)
	g.story.erase("newmove")
	var first: String = Moves.listed("sabre", "ЛКМ")[0]
	_ok("у каждого приёма свой уровень", Moves.LEVELS.size() == all.size() and all.keys().all(func(id): return id in Moves.LEVELS) and Moves.level_of(Moves.LEVELS[0]) == 2, [Moves.LEVELS.size(), all.size()])
	Levels.force = true
	g.Skills.level = 1
	Levels.tick(g)
	_ok("на первом уровне приёмов нет", Moves.known.is_empty() and "уровне" in Moves.why(g, first), [Moves.known, Moves.why(g, first)])
	g.pause.open = ""
	g.Talk.close()
	g.enemies.clear()
	g.Skills.level = 2
	Levels.tick(g)
	_ok("уровень 2: первый приём", Moves.known.keys() == [Moves.LEVELS[0]] and g.Talk.on != null, [Moves.known.keys(), g.story.get("newmove")])
	var said: String = Levels.words(Moves.LEVELS[0])
	_ok("в окошке имя и кнопки", Moves.Art.move(Moves.LEVELS[0])["name"] in said and ", ".join(Moves.keys_of(Moves.Art.move(Moves.LEVELS[0]))) in said, said)
	g.Talk.close()
	Levels.show(g, first)
	_ok("окно приёмов открыто на нём", g.pause.open == "tree" and Station.tab == 2 and Station.sel == first, [g.pause.open, Station.tab, Station.sel])
	g.pause.open = ""
	g.Skills.level = 20
	Levels.tick(g)
	_ok("с большим уровнем все сразу, одним окошком", Moves.known.size() == all.size() and g.story["newmove"].is_empty(), [Moves.known.size(), g.story.get("newmove")])
	g.Talk.close()
	Levels.force = false
	g.Skills.level = 1
	# в городе: набрал кнопки и вор играет приём
	g.kits_own = ["sling", "sabre"]
	g.kit = "sabre"
	Moves.known[first] = true
	var e = _stage()[0]
	var hp: int = e.hp
	for k in Moves.keys_of(all[first]):
		_tap(k)
	_ok("набрал и пошёл", Moves.on(g) and Moves.S["id"] == first and e.job.has("draw"), [Moves.keys_of(all[first]), Moves.buf, e.state, e.hp])
	var n := _finish()
	_ok("доиграл", not Moves.on(g) and not e.job.has("draw") and n > 20, n)
	_ok("стражнику досталось", e.hp < hp and (e.dead or e.job.has("felled")), [hp, e.hp, e.dead])
	# не изучал — обычный удар
	Moves.restore(null)
	e = _stage()[0]
	for k in Moves.keys_of(all[first]):
		_tap(k)
	_ok("без учёбы не идёт", not Moves.on(g))
	_by_hand()
	# каждый приём доходит до конца
	var broke := []
	for id in all:
		var foes := _stage(int(all[id]["two"]) == 1)
		g.kit = "sabre"
		if not Moves.go(g, id, foes[0]):
			broke.append(id + " не начался")
			continue
		_finish()
		if Moves.on(g) or foes.any(func(q): return q.job.has("draw")):
			broke.append(id + " завис")
	_ok("все играются", broke.is_empty(), broke)
	var two: Array = all.keys().filter(func(id): return int(all[id]["two"]) == 1)
	var alone := _stage()
	_ok("на двоих нужен второй", two.is_empty() or not Moves.go(g, two[0], alone[0]), two)
	Moves.stop(g, false)
	# станция: три вкладки, дерево приёмов
	g.enemies.clear()
	g._enter_lair()
	Moves.known = {first: true}
	g._save()
	Moves.restore(null)
	g._load_save()
	_ok("сохранилось", Moves.known.has(first), Moves.known)
	Moves.restore(null)
	_ok("старое сохранение: пусто", Moves.known.is_empty())
	Station.show(g, 2)
	Station.weapon = "sabre"
	var tiles := Station.tiles()
	var bad := []
	for id in tiles:
		for other in tiles:
			if id < other and (tiles[id] as Rect2).intersects(tiles[other]):
				bad.append([id, other])
		if not Station.BOX.encloses(tiles[id]) or (tiles[id] as Rect2).end.x > Station.VIEW.position.x:
			bad.append(id)
	_ok("все плитки в окне и не налезают", tiles.size() == 12 and bad.is_empty(), [tiles.size(), bad.slice(0, 4)])
	Moves.restore(null)
	Station.frame(g, (tiles[first] as Rect2).get_center(), true, 0.1)
	Station.frame(g, Station.LEARN.get_center(), true, 0.1)
	_ok("в окне не купить", Station.sel == first and not Moves.known.has(first))
	Station.frame(g, Station.tab_box(0).get_center(), true, 0.1)
	_ok("вкладка навыков", Station.tab == 0 and Station.frame(g, Vector2(640, 600), false, 0.1))
	Station.frame(g, Station.tab_box(1).get_center(), true, 0.1)
	_ok("вкладка рун", Station.tab == 1 and Station.frame(g, Vector2(200, 300), true, 0.1))
	_ok("мимо окна закрывает", not Station.frame(g, Vector2(20, 700), true, 0.1))
	g.pause.open = ""
	Moves.restore(null)
	g.god = false
