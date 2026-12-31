extends RefCounted
# Смазки: чем намазано, на сколько ударов, что с врагом, что с боссом, старое сохранение: --scn --district=city --only=oils_test
const City := preload("res://tools/city_test.gd")
const Arms := preload("res://tools/arms_test.gd")
static var g
static var O
static var roomy := false


static func _ok(what: String, good: bool, more = "") -> void:
	City._say(what, good, more)


static func run(game) -> String:
	g = game
	City.g = g
	City.bad = []
	Arms.g = g
	Arms.F = g.Feats
	O = g.Oils
	var kept: Dictionary = g.larder.duplicate()
	var bank: int = g.bank
	O.restore(null)
	_save()
	_smear()
	_effects()
	_mix()
	_fire()
	roomy = false
	_shots()
	_bosses()
	_every_arm()
	_shop()
	_net()
	O.restore(null)
	g.larder = kept
	g.bank = bank
	g.net.role = 0
	return "oils ok=%s %s" % [City.bad.is_empty(), " | ".join(City.bad)]


static func _save() -> void:
	_ok("старое сохранение: пусто", O.own.is_empty() and O.coat.is_empty() and O.pick == "yad")
	for junk in [null, 5, "x", [], {"own": 3, "coat": [1]}, {"own": {"yad": -4, "zelye": 9, "moy": "2"}, "coat": {"sabre": ["yad"], "bow": ["zelye", 4], "axe": [1, 2], "mace": ["yad", 0]}, "pick": 7, "day": "a", "told": 3}]:
		O.restore(junk)
		_ok("порченая запись: " + str(junk).left(30), O.own.is_empty() and O.coat.is_empty() and O.pick == "yad")
	O.restore({"own": {"yad": 99, "smola": 2.0}, "coat": {"sabre": ["moy", 50.0]}, "pick": "smola"})
	_ok("лишнего не дать", O.have("yad") == O.CAP and O.have("smola") == 2 and O.coat["sabre"] == ["moy", O.STROKES])
	var back = JSON.parse_string(JSON.stringify(O.data()))
	O.restore(back)
	_ok("записал и прочёл", O.have("yad") == O.CAP and O.coat["sabre"] == ["moy", O.STROKES] and O.pick == "smola", back)
	O.restore(null)


static func _ready(w: String, k := "") -> void:
	if not roomy:      # площадку ставим один раз: это долго
		Arms._room()
		roomy = true
	Arms._ready_with(w)
	O.clear()
	O.coat = {}
	g.runes.fires = []
	g.hero.torch = 0
	g.hero.wet_t = 0.0
	if k != "":
		O.coat[g.runes.held(g)] = [k, O.STROKES]


static func _foe(type := "guard", dx := 70.0, dy := 0.0):
	var e = Arms._foe(type, dx, dy)
	e.job.erase("brain")
	e.job.erase("bossy")
	return e


static func _hit(e, dmg := 1) -> void:
	O.last_spend = -9.0
	g._hurt_enemy(e, dmg, Vector2.ZERO, 0.0)


# время идёт только для смазок и рун: враг стоит
static func _wait(sec: float) -> void:
	for i in int(sec * 60.0):
		g.time += 1.0 / 60.0
		g.runes.update(g, 1.0 / 60.0)
		O.tick(g, 1.0 / 60.0)


static func _press(sec: float) -> void:
	for i in maxi(1, int(sec * 60.0)):
		g.inp["coat"] = true
		O.keys(g, 1.0 / 60.0)
	g.inp["coat"] = false
	O.keys(g, 1.0 / 60.0)


static func _smear() -> void:
	_ready("sabre")
	_press(0.1)
	_ok("без флакона не мажет", not O.on() and O.coat.is_empty())
	O.gain("yad", 2)
	O.gain("qalampir")
	_ok("первый флакон выбран", O.pick == "yad")
	_press(0.1)
	_ok("начал мазать", O.on() and O.have("yad") == 2 and O.pace() < 0.6)
	g.hero.hurt_t = 0.2
	O.keys(g, 0.1)
	_ok("ударили: флакон цел", not O.on() and O.have("yad") == 2 and O.coat.is_empty())
	g.hero.hurt_t = 0.0
	_press(0.1)
	for i in 80:
		O.keys(g, 1.0 / 60.0)
	_ok("намазал", not O.on() and O.have("yad") == 1 and O.coat.get(g.runes.held(g)) == ["yad", O.STROKES], O.coat)
	_press(0.1)
	_ok("второй раз тем же не тратит", not O.on() and O.have("yad") == 1)
	_press(0.4)
	_ok("держать: другая", O.pick == "qalampir", O.pick)
	_press(0.1)
	_ok("перемазать можно", O.on())
	O.busy = -1.0
	# удары считаются
	_ready("sabre", "yad")
	var e = _foe()
	var f = _foe("guard", 70.0, 20.0)
	O.last_spend = -9.0
	g._hurt_enemy(e, 1, Vector2.ZERO, 0.0)
	g._hurt_enemy(f, 1, Vector2.ZERO, 0.0)
	_ok("один взмах по двоим: одна доля", O.coat[g.runes.held(g)][1] == O.STROKES - 1)
	for i in O.STROKES - 1:
		_hit(e)
	_ok("кончилась", O.coat.is_empty(), O.coat)
	_ready("sabre", "yad")
	e = _foe("shield")
	e.face = PI
	g._hurt_enemy(e, 1, Vector2.RIGHT, 0.0)
	_ok("в щит не тратится", g._shield_blocks(e, Vector2.RIGHT) and O.coat[g.runes.held(g)][1] == O.STROKES and O.marks.is_empty())
	# порох и кулак
	_ready("matchlock")
	O.gain("yad")
	_press(0.1)
	_ok("ружьё не мажут", not O.on())


static func _effects() -> void:
	_ready("sabre", "yad")
	var e = _foe()
	e.hp = 60
	_hit(e)
	var hp: int = e.hp
	_wait(8.0)
	_ok("яд: три укола", hp - e.hp == 3, hp - e.hp)
	_ok("яд прошёл", O.mark(e, "yad") == null)
	_hit(e)
	_wait(1.0)
	_hit(e)
	hp = e.hp
	_wait(8.0)
	_ok("яд не складывается", hp - e.hp == 3, hp - e.hp)
	e.hp = 2
	_hit(e)
	_wait(3.0)
	_ok("яд добивает", e.dead)
	_ready("sabre", "yad")
	e = _foe()
	e.job.merge({"kind": "bones", "step": "walk", "raised": true, "t": 0.0}, true)
	_hit(e)
	_ok("кости не отравить", O.marks.is_empty())
	_ready("sabre", "smola")
	e = _foe()
	_hit(e)
	_ok("смола: вдвое медленнее", O.drag(e) == O.STICK)
	_wait(5.3)
	_ok("отлип", O.drag(e) == 1.0)
	_ready("sabre", "qalampir")
	e = _foe()
	e.stun = 0.0
	e.windup = 0.4
	_hit(e)
	_ok("перец: ослеп", e.stun >= O.SNEEZE and e.windup == 0.0, e.stun)
	e.stun = 0.0
	_hit(e)
	_ok("второй раз подряд не ослепить", e.stun <= 0.0, e.stun)
	g.time += 9.0
	_hit(e)
	_ok("потом снова можно", e.stun > 1.0)
	_ready("sabre", "qalampir")
	e = _foe("hound")
	_hit(e)
	_ok("пёс потерял след", e.fed_t > 2.0, e.fed_t)
	# житель
	_ready("sabre", "yad")
	e = _foe()
	e.type = "citizen"
	g.runes.hit(g, e)
	_ok("жителей не травит", O.marks.is_empty())


static func _mix() -> void:
	_ready("sabre", "smola")
	var e = _foe()
	_hit(e)
	O.put(g, e, "yad")
	var hp: int = e.hp
	_wait(12.0)
	_ok("смола держит яд: пять", hp - e.hp == 5, hp - e.hp)
	O.put(g, e, "yad")
	O.marks.append({"e": e, "k": "qalampir", "t": 4.0, "n": 0, "look": false, "born": 0.0})
	hp = e.hp
	_wait(2.3)
	_ok("с перцем яд вдвое быстрее", hp - e.hp == 3, hp - e.hp)
	_ready("sabre")
	e = _foe()
	var f = _foe("guard", 130.0)
	var far = _foe("guard", 400.0)
	O.put(g, e, "moy")
	O.put(g, e, "smola")
	O.burn(g, e, 1)
	_ok("масло со смолой: пять и на соседа", _fire_n(e) == 5 and _fire_n(f) == 1 and _fire_n(far) == 0, [_fire_n(e), _fire_n(f), _fire_n(far)])
	_ok("сгорело", O.mark(e, "moy") == null and O.mark(e, "smola") == null)
	_ready("sabre")
	e = _foe()
	f = _foe("guard", 130.0)
	f.stun = 0.0
	O.marks.append({"e": e, "k": "qalampir", "t": 4.0, "n": 0, "look": false, "born": 0.0})
	O.burn(g, e, 1)
	_ok("перец в огне: сосед чихает", f.stun >= O.SNEEZE and not O.Art.puffs.is_empty(), f.stun)


static func _fire_n(e) -> int:
	for q in g.runes.fires:
		if is_same(q["e"], e):
			return int(q["n"])
	return 0


static func _fire() -> void:
	O.own = {}
	_ready("sabre", "moy")
	var e = _foe()
	_hit(e)
	_ok("масло без огня не жжёт", O.mark(e, "moy") != null and _fire_n(e) == 0)
	g.torch.spill(g, e.pos)
	g.torch._touch(e.pos)
	_wait(0.1)
	_ok("в масле от лужи вспыхнул", _fire_n(e) >= 3, _fire_n(e))
	g.torch.pools = []
	_ready("sabre", "moy")
	g.props = g.props.filter(func(p): return not p["name"] in O.FLAMES)
	var torches: Array = g.lvl.torches
	g.lvl.torches = []
	_press(0.1)
	_ok("без огня не поджечь", not O.burning(g))
	g.hero.torch = 2
	_press(0.1)
	_ok("от факела горит", O.burning(g) and O.light_at(g, g.hero.pos) > 0.5)
	e = _foe()
	_hit(e)
	_ok("горящий клинок поджёг", _fire_n(e) == 3, _fire_n(e))
	g.hero.wet_t = 1.0
	_wait(0.1)
	_ok("в воде погас", not O.burning(g) and O.coat.is_empty())
	_ready("sabre", "smola")
	g.hero.torch = 2
	_press(0.1)
	_wait(O.LIT["smola"] + 0.3)
	_ok("догорел", not O.burning(g) and O.coat.is_empty())
	_ready("sabre", "moy")
	e = _foe("shield")
	e.face = PI
	g._hurt_enemy(e, 1, Vector2.RIGHT, 0.0)
	_ok("искра от щита", O.burning(g))
	_ready("sabre", "yad")
	g._hurt_enemy(_foe("shield"), 1, Vector2.RIGHT, 0.0)
	_ok("яд от искры не горит", not O.burning(g))
	g.lvl.torches = torches


static func _shots() -> void:
	for w: String in ["bow", "crossbow", "sling"]:
		_ready(w, "yad")
		var e = _foe("guard", 150.0)
		e.state = "chase"
		g.projs = []
		g._start_attack(e.pos)
		g._strike_now()
		_ok(w + ": выстрелил", g.projs.size() == 1, g.projs.size())
		for i in 40:
			g._update_projs(1.0 / 60.0)
		_ok(w + ": яд в цели", O.mark(e, "yad") != null and int(O.coat[g.runes.held(g)][1]) == O.STROKES - 1, [e.hp, O.coat, O.marks.size()])
	_ready("bow", "moy")
	O.light(g)
	_ok("стрелы подожжены", O.burning(g))
	var e = _foe("guard", 150.0)
	e.state = "chase"
	g.projs = []
	g._start_attack(e.pos)
	g._strike_now()
	for i in 40:
		g._update_projs(1.0 / 60.0)
	_ok("огненная стрела", _fire_n(e) == 3, _fire_n(e))
	_ok("руны в руке чистые", not g.hero.runes.has("coat"))


# босса не остановить и не ослепить, но яд и огонь его берут
static func _bosses() -> void:
	for k: String in O.ORDER:
		_ready("sabre", k)
		var e = _foe()
		e.job["bossy"] = true
		e.hp = 60
		e.stun = 0.0
		e.windup = 0.3
		for i in O.STROKES:
			_hit(e)
			g.time += 0.3
		_ok("босс и " + k + ": не стоит", e.stun <= 0.0 and e.windup >= 0.3 and e.windup < 0.31 and O.drag(e) == 1.0, [e.stun, e.windup, O.drag(e)])
		if k == "qalampir":
			_ok("босса перец щиплет редко", 60 - e.hp - O.STROKES == 1, 60 - e.hp)
	_ready("sabre", "yad")
	var e = _foe()
	e.job["bossy"] = true
	_hit(e)
	var hp: int = e.hp
	_wait(9.0)
	_ok("яд на боссе: два укола", hp - e.hp == 2, hp - e.hp)
	O.put(g, e, "moy")
	O.put(g, e, "smola")
	O.burn(g, e, 3)
	_ok("огонь на боссе не больше четырёх", _fire_n(e) == 4, _fire_n(e))


# любое оружие: краска ложится и рисунок не портит
static func _every_arm() -> void:
	var slow := 0
	for w: String in g.WEAPONS:
		Arms._ready_with(w)
		O.coat = {}
		var d: Dictionary = g._weapon_def()
		var why: String = O.bar(g)
		if String(d["kind"]) in O.DRY or String(d["spr"]) in O.DRY:
			_ok(w + ": не мажут", why != "")
			continue
		_ok(w + ": мажется", why == "" and g.runes.held(g) != "", [why, g.runes.held(g)])
		var strip = g.Pix.Hero3D.arm(String(d["spr"]))
		if strip == null or String(d["kind"]) in O.BOWS:
			continue
		var n: int = strip.get_height() / 2
		var k: int = g.Pix.Hero3D.TURNS / 2
		var im: Image = strip.get_region(Rect2i(k * n, 0, n, n))
		if im.is_compressed():
			im.decompress()
		im.convert(Image.FORMAT_RGBA8)
		for oil: String in O.ORDER:
			if oil != "yad" and w != "sabre":
				continue
			var t0 := Time.get_ticks_usec()
			var got: Image = O.Art.dab(im, (float(k) / (g.Pix.Hero3D.TURNS - 1) - 0.5) * PI, String(d["spr"]), oil)
			slow = maxi(slow, Time.get_ticks_usec() - t0)
			var same := 0
			var new := 0
			for y in n:
				for x in n:
					if got.get_pixel(x, y).a != im.get_pixel(x, y).a:
						same += 1
					if got.get_pixel(x, y) != im.get_pixel(x, y):
						new += 1
			_ok("%s и %s: силуэт тот же, краска видна" % [w, oil], same == 0 and new >= 6, [same, new])
	print("OILS краска клинка, мкс: ", slow)


static func _shop() -> void:
	O.restore(null)
	g.bank = 200
	_ok("купил", O.buy(g, "yad") and g.bank == 140 and O.have("yad") == 1)
	O.own["yad"] = O.CAP
	_ok("больше трёх не продаст", not O.buy(g, "yad") and g.bank == 140)
	g.bank = 10
	_ok("в долг не даёт", not O.buy(g, "moy") and O.have("moy") == 0)
	var J = g.pause.Bench.Joiner
	g.larder["oil"] = 4
	var list: Array = J.recipes(g).filter(func(r): return r.has("oil"))
	_ok("на верстаке масло и смола", list.map(func(r): return r["oil"]) == ["moy", "smola"])
	_ok("масло берёт из кладовой", J.have(g, "oil") == 4)
	var clay: int = g.Yard.have(g, "clay")
	g.Yard.res["clay"] = int(g.Yard.res.get("clay", 0)) + 1
	J.make(g, list[0], false)
	_ok("сделал масло", O.have("moy") == 1 and int(g.larder["oil"]) == 1 and g.Yard.have(g, "clay") == clay, [O.have("moy"), g.larder["oil"]])
	O.own["moy"] = O.CAP
	_ok("четвёртый не сделать", J.recipes(g).filter(func(r): return r.get("oil", "") == "moy")[0]["off"] != "")
	# паук раз в день
	O.restore(null)
	_ready("sabre")
	var e = _foe()
	e.job["kind"] = "spider"
	O.slain(g, e)
	O.slain(g, e)
	_ok("с пауков одна капля в день", O.have("yad") == 1)


static func _net() -> void:
	_ok("слова друга", g.net.acts.DEEDS.has("coat") and g.net.acts.DEEDS.has("oil"))
	_ready("sabre")
	O.mate_coat(13.0)
	_ok("у друга горит смола", O.mate.get("k") == "smola" and O.mate["lit"] and O.mate["busy"] < 0.0)
	O.mate_coat(22.0)
	_ok("друг мажет масло", O.mate.get("k") == "moy" and not O.mate["lit"] and O.mate["busy"] >= 0.0)
	O.mate_coat(0.0)
	_ok("у друга чисто", O.mate.is_empty())
	for bad: float in [-3.0, 7.0, 99.0, 1000.0]:
		O.mate_coat(bad)
		O.mate_hit(g, g.hero.pos, bad)
	O.mate = {}
	var e = _foe()
	var hp: int = e.hp
	O.mate_hit(g, e.pos, 3.0)
	_ok("друг измазал смолой: у меня вязнет", O.drag(e) == O.STICK)
	O.mate_hit(g, e.pos, 1.0)
	_wait(3.0)
	_ok("яд друга у меня только виден", e.hp == hp, [hp, e.hp])
	O.burn(g, e, 1)
	_ok("смола друга горит от моего огня", _fire_n(e) == 3, _fire_n(e))
