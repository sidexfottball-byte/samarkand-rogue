extends RefCounted
# Глубины: чудища с приёмами, непохожие ярусы, колодец, сундуки, привал с кузнецом, чертами, навыками и очками талантов.
# --scn --district=city --only=depths_test
const City := preload("res://tools/city_test.gd")
const Deep := preload("res://tools/deep_test.gd")
const TS := 48.0
const MUST := {"bat": ["swoop"], "beetle": ["roll"], "ghoul": ["under"], "drummer": ["beat"], "spider": ["spit"], "ajina": ["run", "strike"], "mimic": ["wind", "cut", "rest"]}
static var g


static func _ok(n: String, yes: bool, more = "") -> void:
	City._say(n, yes, str(more))


static func _tick(n := 1) -> void:
	Deep._tick(n)


static func run(game) -> String:
	g = game
	City.g = g
	Deep.g = g
	City.bad = []
	g.Talents.restore(null)
	Deep._well()
	g.deep.enter(g)
	_floors()
	_mobs()
	_boxes()
	_halt()
	_skills()
	_stars()
	return "depths ok=%s bad=%s" % [City.bad.is_empty(), " | ".join(City.bad)]


static func _go(n: int) -> void:
	g.deep.Halt.on = false
	g.deep.floor_n = n
	g.deep._open(g)
	g.hero.hp = g.hero.max_hp
	g.hero.torch = 2


static func _props(name: String) -> Array:
	return g.props.filter(func(p): return p["name"] == name)


static func _floors() -> void:
	var D = g.deep
	var was := ""
	for n in 14:
		_go(n + 1)
		var id: String = D.Strata.id_of(n + 1)
		_ok("ярус %d не похож на прошлый" % (n + 1), id != was, id)
		was = id
		_ok("облик %d" % (n + 1), g.lvl.look == D.Strata.LIST[id]["look"], g.lvl.look)
		var wells := _props("well")
		_ok("колодец %d" % (n + 1), wells.size() == (0 if false else 1), wells.size())
		if not wells.is_empty():
			var way: Array = g.lvl.path(g.hero.pos, wells[0]["pos"] + Vector2(0, 40))
			_ok("до колодца дойти %d" % (n + 1), not way.is_empty())
		for p in g.props:
			var t: Vector2i = g.lvl.tile_of(p["pos"] + Vector2(0, -2))
			_ok("вещь в камне %d" % (n + 1), g.lvl.is_floor(t.x, t.y) or p["name"] == "weak_wall", p["name"])
		if n + 1 in [3, 9]:
			_ok("вино у дэва %d" % (n + 1), g.props.filter(func(p): return p.get("label", "") == "Взять кувшин вина").size() == 2)
		if D.Strata.at(n + 1)["new"] != "":
			var seen := []
			for k in 12:
				seen += D.Strata.crowd(n + 1, k == 0)
			_ok("житель пласта %d" % (n + 1), D.Strata.at(n + 1)["new"] in seen, seen)
	var few := 0
	for k in 40:
		few = maxi(few, D.Strata.crowd(12, false).size())
	_ok("глубже не толпа", few <= 7, few)


# пустая комната, вор посередине
static func _arena(n := 1) -> Vector2:
	_go(n)
	var r: Dictionary = g.deep.rooms.filter(func(q): return q["kind"] in ["fight", "end"])[0]
	r["step"] = "open"
	var b: Rect2i = r["box"]
	g.props = g.props.filter(func(p): return not Rect2(b).grow(1.0).has_point(p["pos"] / TS))
	g.traps = []
	g.enemies.clear()
	g.deep.Foes.Depths.clear()
	g.hero.pos = Deep._mid(r)
	g.hero.inv_t = 0.0
	g.hero.torch = 0          # от огня в руке паутина сгорает
	return g.hero.pos


static func _mobs() -> void:
	var F = g.deep.Foes
	for kind: String in F.Depths.KINDS:
		var mid := _arena()
		var e = F.make(g, kind, mid + Vector2(170, 0), 1)
		var seen := {}
		var hurt := false
		if kind == "drummer":
			F.make(g, "bones", mid + Vector2(-170, 40), 1)
		var quick := false
		for i in 1500:
			g.hero.hp = g.hero.max_hp
			g.hero.pos = mid
			g.hero.kb = Vector2.ZERO
			if kind == "ghoul":
				g.hero.atk_t = 0.1    # гуль идёт на шум
			g.hero.face = PI          # спиной к чудищу: аджина ходит, только пока не смотрят
			_tick()
			seen[e.job["step"]] = true
			hurt = hurt or g.hero.hp < g.hero.max_hp
			quick = quick or g.enemies.any(func(o): return o != e and float(o.job.get("haste", 0.0)) > 0.0)
			if hurt and MUST[kind].all(func(s): return seen.has(s)):
				break
		_ok("%s: приём" % kind, MUST[kind].all(func(s): return seen.has(s)), seen.keys())
		_ok("%s: опасен" % kind, hurt or quick)
		# и всё-таки его можно победить
		var left := 60
		var hits := 0
		while not e.dead and left > 0:
			left -= 1
			g.hero.inv_t = 9.0
			g.hero.face = (e.pos - g.hero.pos).angle()
			g._hurt_enemy(e, 3, (e.pos - g.hero.pos).normalized(), 0.0)
			hits += 1
			_tick(20)
		_ok("%s: побеждён" % kind, e.dead, [e.hp, e.job["step"], hits])
	# глубже тяжёлые удары снимают два сердца
	_arena(1)
	var a = F.make(g, "ghoul", g.hero.pos + Vector2(200, 0), 1)
	var b = F.make(g, "ghoul", g.hero.pos + Vector2(200, 60), 10)
	_ok("глубже больнее", F.harm(b) > F.harm(a), [F.harm(a), F.harm(b)])
	_ok("глубже крепче", b.hp > a.hp, [a.hp, b.hp])
	# старая паутина держит, пока не сожгут
	var at := _arena(5)
	F.Depths.lay(at)
	_ok("паутина держит", F.Depths.pace(g) < 0.8, F.Depths.pace(g))
	_tick(600)
	_ok("паутина не тает", F.Depths.webs.size() == 1, F.Depths.webs.size())
	g.hero.torch = 2
	_tick(90)
	_ok("огонь сжигает паутину", F.Depths.webs.is_empty(), F.Depths.webs.size())


static func _boxes() -> void:
	var S = g.deep.Strata
	var at := _arena(5) / TS + Vector2(0, -1.2)
	var r: Dictionary = g.deep.rooms.filter(func(q): return q["kind"] in ["fight", "end"])[0]
	# какие бывают
	var kinds := {}
	for k in 300:
		kinds[S.box_kind(5, 1)] = true
	_ok("четыре сундука", kinds.size() == 4, kinds.keys())
	# оборотень
	var m := g._prop("mimic", at.x, at.y, [], false, "deco") as Dictionary
	S._wake(g, m)
	_ok("оборотень ожил", g.enemies.size() == 1 and g.enemies[0].job["kind"] == "mimic" and not m in g.props)
	var n: int = g.props.size()
	for k in 40:
		if g.enemies.is_empty() or g.enemies[0].dead:
			break
		g.hero.inv_t = 9.0
		g._hurt_enemy(g.enemies[0], 9, Vector2.RIGHT, 0.0)
		_tick(10)
	_ok("оборотень рассыпался добром", g.props.size() >= n + 4, g.props.size() - n)
	# проклятый
	g.enemies.clear()
	g.hero.pos = Deep._mid(r)
	r["step"] = "open"
	r["waves"] = 0
	var c := {}
	for k in 200:
		seed(k)
		c = S.chest(g, at.x, at.y, "Сундук", 20, 1, r)
		if c["name"] == "chest_dark":
			break
		g.props.erase(c)
	randomize()
	var gold: int = g.hero.coins
	S._curse(g, c, r)
	_ok("проклятый: заплатил и закрылся", g.hero.coins > gold and r["step"] == "spawn" and not _props("spikes").is_empty(), [g.hero.coins - gold, r["step"]])
	var pts: int = g.Talents.points
	g.deep._win(g, r)
	_ok("снял проклятие: очки", g.Talents.points == pts + 2 and r["step"] == "open", g.Talents.points - pts)
	# колодец
	var w: Dictionary = _props("well")[0]
	g.Needs.water = 20.0
	g.hero.hp = 1
	S._sip(g, w)
	_ok("колодец поит и лечит раз", g.Needs.water > 60.0 and g.hero.hp == 2, [g.Needs.water, g.hero.hp])
	g.hero.eat_t = 0.0
	g.Needs.water = 20.0
	S._sip(g, w)
	_ok("второй глоток только поит", g.Needs.water > 60.0 and g.hero.hp == 2, g.hero.hp)


static func _press(p: Dictionary) -> bool:
	g.hero.pos = p["pos"] + Vector2(0, 28)
	g.hero.eat_t = 0.0
	var ok: bool = g._interact_target().get("obj") == p and not g._blocked(g.hero.pos, 13.0)
	if ok:
		g._interact()
	return ok


static func _halt() -> void:
	var D = g.deep
	var H = D.Halt
	D.leave(g)
	H.reset()
	g.hero.coins = 10
	g.hero.max_hp = 6
	g.hero.hp = 6
	D.enter(g)
	_ok("новый спуск чист", H.traits.is_empty() and H.skills.is_empty())
	g.hero.coins = 200
	D.rest(g)
	_ok("привал", H.on and D.rooms.size() == 1 and g.enemies.is_empty() and D.floor_n == 1)
	for p in g.props:
		if p["kind"] == "use":
			var way: Array = g.lvl.path(g.hero.pos, p["pos"] + Vector2(0, 40))
			_ok("дойти: " + String(p["label"]), not way.is_empty())
	_ok("три камня, три свитка", _props("stele").size() == 3 and _props("lavh").size() == 3, [_props("stele").size(), _props("lavh").size()])
	var st: Dictionary = _props("stele").filter(func(p): return p["trait"] == "chid")[0]
	_ok("нажал камень", _press(st))
	_ok("стойкость", g.hero.max_hp == 7 and g.hero.hp == 7 and H.gifts == 0, g.hero.max_hp)
	_press(st)
	_ok("второй черты нет", g.hero.max_hp == 7)
	var sc: Dictionary = _props("lavh")[1]
	_ok("взял свиток", _press(sc) and H.skills == [sc["skill"]], H.skills)
	H._learn(g, _props("lavh")[0])
	_ok("второго навыка нет", H.skills.size() == 1)
	for name in ["smith_below", "sage"]:
		_ok("говорит " + name, _press(_props(name)[0]) and g.Talk.on != null)
		g.Talk.close()
	var shelf: Dictionary = _props("deep_shelf").filter(func(p): return p["ware"]["what"] == "heal")[0]
	g.hero.hp = 2
	_ok("отвар", _press(shelf) and g.hero.hp == g.hero.max_hp and g.hero.coins == 200 - int(shelf["ware"]["price"]), g.hero.coins)
	var had: int = g.hero.coins
	_ok("вниз", _press(_props("pit_stair")[0]) and D.floor_n == 2 and not H.on, D.floor_n)
	_ok("черта с собой", g.hero.max_hp == 7 and H.traits["chid"] == 1)
	# погиб: донесённое до привала цело
	g.hero.coins += 90
	g.hero.hp = 1
	g.hero.inv_t = 0.0
	H.skills = []
	g._hurt_hero(3, g.hero.pos + Vector2(20, 0))
	_ok("донесённое цело", g.town != null and g.hero.coins == had, [g.hero.coins, had])
	_ok("черты остались внизу", g.hero.max_hp == 6 and H.traits.is_empty() and g.hero.hp == 2, [g.hero.max_hp, g.hero.hp])
	# короткий спуск
	g.Talents.deepest = 3
	_ok("хозяин не побеждён: пути нет", H.short_way(g) == 0)
	g.Talents.deepest = 5
	_ok("путь к привалу", H.short_way(g) == 3)
	D.enter(g, H.short_way(g))
	_ok("сразу привал", H.on and D.floor_n == 3 and H.gifts == 1 and H.scrolls == 1, [D.floor_n, H.gifts])
	D.down(g)
	_ok("ярус после привала", D.floor_n == 4 and not H.on)


static func _skills() -> void:
	var H = g.deep.Halt
	var F = g.deep.Foes
	var mid := _arena()
	H.traits = {}
	H.skills = []
	g.hero.runes = {}
	var hit := func(e, n := 1) -> int:
		var was: int = e.hp
		g._hurt_enemy(e, n, Vector2.ZERO, 0.0)
		return was - e.hp
	var dummy := func(at: Vector2):
		var e = F.make(g, "calf", at, 1)
		e.job["brain"] = func(_g, x, _dt): x.moving = false
		e.hp = 100
		e.job["full"] = 100
		return e
	var e = dummy.call(mid + Vector2(60, 0))
	var plain: int = hit.call(e)
	H.traits = {"zor": 2}
	_ok("сила 2: каждый удар +1", hit.call(e) == plain + 1 and hit.call(e) == plain + 1)
	H.traits = {"zor": 1}
	_ok("сила 1: через раз", hit.call(e) + hit.call(e) == plain * 2 + 1)
	H.traits = {"chaq": 2}
	_ok("ловкость", H.speed(g) > 1.07 and H.roll(g) < 0.85, [H.speed(g), H.roll(g)])
	H.traits = {}
	H.skills = ["after"]
	H.roll(g)
	H.after = 0.0
	_tick(5)
	_ok("без переката прибавки нет", H.after == 0.0 and hit.call(e) == plain, H.after)
	H.rolled(g)
	_ok("из переката", hit.call(e) == plain + 2 and hit.call(e) == plain)
	H.skills = ["rage"]
	H.slain(g, F.make(g, "bones", mid + Vector2(-300, 0), 1))
	_ok("кураж", hit.call(e) == plain + 1 and H.speed(g) > 1.1)
	H.rage = 0.0
	H.skills = ["echo"]
	var near = dummy.call(mid + Vector2(100, 40))
	for k in 5:
		hit.call(e)
	_ok("эхо", near.hp < 100 and near.hp >= 94, near.hp)
	H.skills = ["finish"]
	e.hp = 20
	hit.call(e)
	_tick(2)
	_ok("последний удар", e.dead)
	H.skills = ["skin"]
	H.skin = 0.0
	g.hero.hp = 5
	g.hero.inv_t = 0.0
	g._hurt_hero(1, mid + Vector2(20, 0))
	g.hero.inv_t = 0.0
	var first: int = g.hero.hp
	g._hurt_hero(1, mid + Vector2(20, 0))
	_ok("каменная кожа", first == 5 and g.hero.hp == 4, [first, g.hero.hp])
	H.skills = ["breath"]
	H.saved = false
	g.hero.hp = 1
	g.hero.inv_t = 0.0
	g._hurt_hero(2, mid + Vector2(20, 0))
	_ok("второе дыхание", g.town == null and g.hero.hp == 2 and H.saved, g.hero.hp)
	_ok("огненного следа нет", not H.SKILLS.has("trail"))
	H.skills = ["nose"]
	g.deep.DeepMap.nose = H.has(g, "nose")
	_go(2)
	_ok("чутьё", g.deep.DeepMap.known(g.deep.rooms, 4) == 2)
	g.deep.DeepMap.nose = false
	H.skills = []
	for id in ["echo", "after", "rage", "skin"]:
		H.study(g, id)
	_ok("не больше трёх", H.skills == ["after", "rage", "skin"], H.skills)
	H.skills = []


static func _stars() -> void:
	var D = g.deep
	var S = D.Halt.Stars
	var T = g.Talents
	T.restore(null)
	var e = D.Foes.make(g, "bat", g.hero.pos + Vector2(100, 0), 1)
	S.met(g, e)
	S.met(g, e)
	_ok("первая победа: одно очко", T.points == 1, T.points)
	S.met(g, D.Foes.make(g, "dev", g.hero.pos + Vector2(200, 0), 1))
	_ok("за дэва два", T.points == 3, T.points)
	T.points = 5
	S._buy(g, "flask")
	S._buy(g, "flask")
	_ok("фляга", T.below["flask"] == 2 and T.points == 2, [T.below, T.points])
	S._buy(g, "flask")
	_ok("не хватило", T.below["flask"] == 2 and T.points == 2)
	S._buy(g, "start")
	var keep: Dictionary = JSON.parse_string(JSON.stringify(T.data()))
	T.restore(null)
	T.restore(keep)
	_ok("в сохранении", T.below == {"flask": 2, "start": 1}, T.below)
	S.refill(g)
	g.hero.hp = 1
	_tick(2)
	_ok("глоток", g.hero.hp == 3 and S.sips == 1, [g.hero.hp, S.sips])
	T.below = {"purse": 2, "fourth": 1, "choice": 1, "start": 2}
	_ok("пояс", S.kept(g, 90) == 60)
	D.leave(g)
	var full: int = g.hero.max_hp
	D.enter(g)
	_ok("память тела", D.Halt.traits == {"zor": 1, "chid": 1} and g.hero.max_hp == full + 1, D.Halt.traits)
	D.rest(g)
	_ok("четыре свитка", _props("lavh").size() == 4 and D.Halt.wear(g) == 4)
	for id in S.LIST:
		_ok("слова " + id, S.LIST[id]["cost"].size() == S.LIST[id]["more"].size())
	for o in S.talk(g)["opts"]:
		var wide: float = ThemeDB.fallback_font.get_string_size(o["t"], HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		_ok("влезает: " + o["t"], wide < 500.0, wide)
	D.leave(g)
	_ok("сердца вернулись", g.hero.max_hp == full, g.hero.max_hp)
	T.restore(null)
