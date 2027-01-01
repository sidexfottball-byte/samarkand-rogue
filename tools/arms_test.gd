extends RefCounted
# Приёмы оружия: у каждого своя повадка и свой супер-удар по удержанию.
# --scn --district=city --only=arms_test
# Кнопку жмёт сама проверка: щёлкнул, держал, отпустил — как рука.
const City := preload("res://tools/city_test.gd")
const TS := 48.0
const NEW := ["whip", "flail", "twin", "kard", "kisten", "staff", "chekan", "claws", "zulfikar", "chakra", "throwing", "fire_pot", "blowpipe", "war_fan"]
static var g
static var F
static var mid := Vector2.ZERO


static func _ok(what: String, good: bool, more = "") -> void:
	City._say(what, good, more)


static func _tick(n: int, down := false, first := false) -> void:
	for i in n:
		g.inp["attack"] = down
		g.inp["left_click"] = down and first and i == 0
		g.time += 1.0 / 60.0
		g._update_play(1.0 / 60.0)
		g.hero.breath = 1.0


# пустая светлая комната
static func _room() -> void:
	City._fresh("oldgrave")
	g.deep.enter(g)
	g.deep.floor_n = 3
	g.deep._open(g)
	g.deep.rooms[-1]["step"] = "open"
	g.props = g.props.filter(func(p): return not p["name"] in ["pillar"] and not p.has("trap"))
	var b: Rect2i = g.deep.rooms[-1]["box"]
	mid = (Vector2(b.position) + Vector2(b.size) * 0.5) * TS + Vector2(-90, 30)
	g.live = true


# дать оружие в руку: из логова, подобранное или вязь
static func _arm(w: String) -> void:
	var h = g.hero
	g.Javelin.back(g)
	h.weapon = null
	h.blade_on = ""
	h.blades = []
	g.kits_own = ["sling"]
	g.kit = "sling"
	if w.begins_with("blade_"):
		h.blades = [w]
		h.blade_on = w
		return
	for k: String in g.KITS:
		if g.KITS[k]["wid"] == w:
			g.kits_own = [k]
			g.kit = k
			return
	h.weapon = {"id": w, "dur": 99, "max": 99, "src": "test"}


static func _foe(type: String, dx: float, dy := 0.0, hp := 60, awake := true):
	var at: Vector2 = (mid + Vector2(dx, dy)) / TS - g.build_off
	var e = g._enemy(type, at.x, at.y, [at], PI if awake else 0.0)
	e.hp = hp
	e.state = "chase" if awake else "patrol"
	if awake:
		e.job["brain"] = func(_g, _e, _dt): pass
	return e


static func _ready_with(w: String) -> void:
	var h = g.hero
	g.enemies.clear()
	g.projs.clear()
	_arm(w)
	h.pos = mid
	h.hp = 5
	h.charge = 0.0
	h.primed = false
	h.atk_t = 0.0
	h.atk_cd = 0.0
	h.roll_t = 0.0
	h.numb_t = 0.0
	h.streak = 0
	h.feat = ""
	h.dash = {}
	h.pounce = {}
	h.hurl = {}
	h.leap = {}
	h.fired = false
	h.after_t = 0.0
	h.face = 0.0
	g.inp["aim"] = mid + Vector2(150, 0)

	_tick(2)


static func _near_x(w: String) -> float:
	if g.WEAPONS[w]["kind"] != "melee":
		return 150.0
	return 60.0 if w in ["twin", "claws", "war_fan"] else minf(float(g.WEAPONS[w]["range"]) - 14.0, 84.0)


static func _hits(q: Array) -> Array:
	return q.map(func(e): return 60 - e.hp)


static func run(game) -> String:
	g = game
	City.g = game
	City.bad = []
	F = g.Feats
	_room()
	var h = g.hero
	g.scripts = ["ar", "fa", "us"]
	for w: String in g.WEAPONS:
		if w in ["sling", "fist"]:
			continue
		_ok(w + ": нет супера", F.LIST.has(g.Tiers.base(w)))
	for w: String in F.LIST:
		_ok(w + ": нет такого оружия", g.WEAPONS.has(w))
	# у каждого: щелчок бьёт сразу и один раз, удержание даёт супер, супер сильнее или хитрее
	for w: String in F.LIST:
		var shot: bool = g.WEAPONS[w]["kind"] != "melee"
		_ready_with(w)
		var e = _foe("guard", _near_x(w))
		_tick(2, true, true)
		_tick(80 if w == "fire_pot" else 45)
		var one: int = 60 - e.hp
		_ok(w + ": щелчок", one > 0 and h.feat == "" and h.charge == 0.0, [one, h.feat, h.charge])
		_ready_with(w)
		e = _foe("guard", _near_x(w))
		var was: int = int(g.stat.get("feats", 0))
		_tick(150, true, true)
		_ok(w + ": замах полон", h.charge >= F.FULL or w == "flail" and h.spun > 0.8, h.charge)
		_ok(w + ": сам не бьёт", int(g.stat.get("feats", 0)) == was)
		var before: int = e.hp
		_tick(70)
		_ok(w + ": супер", int(g.stat.get("feats", 0)) == was + 1 and e.hp < before, [before, e.hp])
		_ok(w + ": супер кончился", h.feat == "" and h.dash.is_empty() and h.hurl.is_empty() and h.pounce.is_empty(), [h.feat, h.dash, h.hurl, h.pounce])
		if shot:
			for i in 90:                  # большой зал: стреле лететь дольше
				if g.projs.is_empty():
					break
				_tick(1)
			_ok(w + ": один выстрел", g.projs.size() == 0, g.projs.size())
	# удар по вору сбивает замах
	_ready_with("kit_sabre")
	_tick(40, true, true)
	var n0: int = int(g.stat.get("feats", 0))
	F.drop(g)
	_tick(4)
	_ok("сбитый замах", int(g.stat.get("feats", 0)) == n0 and h.charge == 0.0)
	# кнут: второй удар выбивает оружие, супер валит и тянет
	_ready_with("whip")
	var e = _foe("guard", 130.0)
	e.job.erase("brain")
	e.stun = 9.0
	for i in 2:
		_tick(2, true, true)
		_tick(60)
		h.pos = mid
		h.atk_cd = 0.0
	_ok("кнут: выбил", not e.armed and g.props.any(func(p): return p["kind"] == "drop" and p.get("wid", "") == e.wid), e.job)
	_ready_with("whip")
	e = _foe("guard", 180.0)
	_tick(120, true, true)
	_tick(20)
	_ok("кнут: свалил", e.job.has("felled") and e.stun > 1.0, e.job)
	_tick(30)
	_ok("кнут: подтащил", e.pos.x - mid.x < 175.0, e.pos.x - mid.x)
	# кнут тянет товар с прилавка
	_ready_with("whip")
	g.props = g.props.filter(func(p): return p["kind"] != "drop")      # выбитое копьё ближе: кнут взял бы его
	var stall: Dictionary = g._prop("trade", 0.0, 0.0, [], false, "trade", {"goods": ["non"], "m": null, "label": "прилавок"})
	stall["pos"] = mid + Vector2(120, 0)
	_tick(2, true, true)
	_tick(30)
	_ok("кнут: товар", (stall["goods"] as Array).is_empty(), stall["goods"])
	g.props.erase(stall)
	# цеп: чем дольше крутит, тем шире; щит не помогает; перекрутил — кружится голова
	_ready_with("flail")
	var near = _foe("shield", 60.0)
	var far = _foe("guard", -140.0, 0.0)
	_tick(50, true, true)
	var early: int = 60 - far.hp
	_tick(110, true)
	_ok("цеп: растёт", early == 0 and near.hp < 60 and F.whirl_r(h) > 130.0, [early, near.hp, F.whirl_r(h)])
	var dizzy := false
	for i in 220:
		_tick(1, true)
		dizzy = dizzy or h.numb_t > 0.0
	_ok("цеп: голова", dizzy)
	# парные: каждое попадание быстрее
	_ready_with("twin")
	e = _foe("guard", 56.0)
	_tick(2, true, true)
	var slow: float = h.atk_dur
	for i in 3:
		_tick(30)
		h.pos = mid
		e.pos = mid + Vector2(56, 0)
		h.atk_cd = 0.0
		_tick(2, true, true)
	_ok("парные: разгон", h.atk_dur < slow * 0.8, [slow, h.atk_dur])
	_ready_with("twin")
	e = _foe("guard", 90.0)
	_tick(90, true, true)
	_tick(50)
	_ok("парные: насквозь", h.pos.x > mid.x + 110.0 and 60 - e.hp >= 4, [h.pos.x - mid.x, e.hp])
	# кард: щит не спасает, рана течёт
	_ready_with("kard")
	e = _foe("shield", 64.0)
	_tick(2, true, true)
	_tick(30)
	_ok("кард: сквозь щит", e.hp < 60, e.hp)
	_ready_with("kard")
	e = _foe("guard", 64.0)
	_tick(100, true, true)
	_tick(30)
	var hp: int = e.hp
	_tick(130)
	_ok("кард: рана", e.hp <= hp - 2, [hp, e.hp])
	# кистень: достаёт издали, посох бьёт стрелы назад и роняет третьим ударом
	_ready_with("kisten")
	e = _foe("shield", 200.0)
	_tick(100, true, true)
	_tick(50)
	_ok("кистень: издали", e.hp < 60 and e.stun > 0.5, [e.hp, e.stun])
	_ready_with("staff")
	_tick(80, true, true)
	g.projs.append({"pos": mid + Vector2(90, 0), "vel": Vector2(-400, 0), "dmg": 1, "own": "enemy", "kind": "arrow", "life": 2.0})
	_tick(6, true)
	_ok("посох: отбил стрелу", g.projs.size() == 1 and g.projs[0]["own"] == "hero" and h.hp == 5, g.projs)
	_ready_with("staff")
	e = _foe("guard", 70.0)
	for i in 3:
		_tick(2, true, true)
		_tick(34)
		h.pos = mid
		e.pos = mid + Vector2(70, 0)
		h.atk_cd = 0.0
	_ok("посох: подсечка", e.stun > 0.3, e.stun)
	_ready_with("staff")
	var ring := [_foe("guard", 80.0), _foe("guard", -80.0), _foe("guard", 0.0, 70.0)]
	_tick(90, true, true)
	_tick(30)
	_ok("посох: круг", ring.all(func(o): return o.hp < 60), _hits(ring))
	# чекан срывает щит, потом бьёт в полную силу
	_ready_with("chekan")
	e = _foe("shield", 60.0)
	_tick(2, true, true)
	_tick(40)
	_ok("чекан: щит сорван", e.brk_t > 5.0 and e.hp == 60, [e.brk_t, e.hp])
	h.pos = mid
	e.pos = mid + Vector2(60, 0)
	h.atk_cd = 0.0
	_tick(2, true, true)
	_tick(40)
	_ok("чекан: по открытому", e.hp < 60, e.hp)
	# когти: прыжок на того, кто не ждёт, — тихая смерть
	_ready_with("claws")
	e = _foe("guard", 160.0, 0.0, 9, false)
	e.stun = 4.0
	h.sneaking = false
	_tick(60, true, true)
	_tick(50)
	_ok("когти: тихо", e.dead, [e.hp, e.state, h.pos.x - mid.x])
	# старое оружие
	_ready_with("axe")
	e = _foe("shield", 60.0)
	_tick(100, true, true)
	_tick(40)
	_ok("топор: щит расколот", e.brk_t > 4.0 and e.hp <= 56, [e.brk_t, e.hp])
	_ready_with("my_mace")
	e = _foe("guard", 60.0)
	var got := []
	for i in 3:
		hp = e.hp
		_tick(2, true, true)
		_tick(60)
		got.append(hp - e.hp)
		h.pos = mid
		e.pos = mid + Vector2(60, 0)
		h.atk_cd = 0.0
	_ok("булава: мнёт доспех", got[2] > got[0], got)
	_ready_with("my_spear")
	ring = [_foe("guard", 70.0), _foe("guard", 130.0), _foe("guard", 200.0)]
	_tick(100, true, true)
	_tick(40)
	_ok("копьё: насквозь", ring.all(func(o): return o.hp <= 56), _hits(ring))
	_ready_with("bow")
	ring = [_foe("guard", 90.0), _foe("guard", 140.0), _foe("guard", 200.0)]
	_tick(100, true, true)
	_tick(50)
	_ok("лук: насквозь", ring.all(func(o): return o.hp <= 56), _hits(ring))
	_ready_with("sickle")
	e = _foe("guard", 150.0)
	_tick(100, true, true)
	_tick(40)
	_ok("серп: стянул", e.pos.x - mid.x < 110.0, e.pos.x - mid.x)
	_ready_with("sling")
	ring = [_foe("guard", 120.0), _foe("guard", 230.0, 70.0)]
	_tick(60, true, true)
	_tick(60)
	_ok("праща: рикошет", ring.all(func(o): return o.hp < 60), _hits(ring))
	# супер по прохожему не даёт ему умереть случайно, стены супер не пробивает
	_ready_with("my_spear")
	h.pos = mid
	while not g._blocked(h.pos + Vector2(20, 0), 6.0):
		h.pos.x += 8.0
	e = _foe("guard", h.pos.x - mid.x + 130.0)
	g.inp["aim"] = h.pos + Vector2(150, 0)
	_tick(100, true, true)
	_tick(40)
	_ok("стена держит", e.hp == 60, e.hp)
	_series()
	# бросил копьё: кулаки не мешают взять пращу, подобрал — копьё снова в руке
	for w: String in ["spear", "my_spear"]:
		_ready_with(w)
		g.Javelin.cast(g, w, 3)
		_tick(2)
		_ok(w + ": бросил — в руке кулаки", g.Javelin.bare(h), h.weapon)
		g.pause.use(g, g.pause.entries(g).filter(func(q): return q["k"] == "kit")[0])
		_tick(5)
		if w == "spear":
			_ok("после броска праща берётся", not g._stolen_active() and g._weapon_def()["spr"] == "sling", h.weapon)
			g.Javelin.take(g)
			_ok("подобранное копьё снова в руке", g._stolen_active() and h.weapon["id"] == "spear", h.weapon)
		else:
			_ok("своё копьё улетело: комплект пуст", g.Javelin.bare(h) and g._stolen_active(), h.weapon)
		g.Javelin.back(g)	# стойка в логове: восемь новых, покупается, помнится; старое сохранение живёт
	g.enemies.clear()
	for w: String in NEW:
		var k: String = g.KIT_ORDER.filter(func(id): return g.KITS[id]["wid"] == w)[0]
		_ok(w + ": на стойке", g.KITS[k].get("rack", false) and int(g.KITS[k]["cost"]) > 0)
		_ok(w + ": картинка", ResourceLoader.exists("res://art/arms/%s.webp" % w))
	g.save_path = "user://arms_test.json"
	g.kits_own = ["sling", "whip", "claws"]
	g.kit = "claws"
	g._save()
	g.kits_own = []
	g.kit = "sling"
	g._load_save()
	_ok("сохранение", "whip" in g.kits_own and g.kit == "claws", [g.kits_own, g.kit])
	return "arms ok=%s %s" % [City.bad.is_empty(), " | ".join(City.bad)]


# серия: удары подряд идут разными движениями, урон и радиус у всех прежние, пауза начинает серию заново, супер её сбивает
static func _series() -> void:
	var h = g.hero
	var C = g.Combos
	var H = g.Pix.Hero3D
	for w: String in C.LIST:
		var row: Array = C.LIST[w]
		var kinds := {}
		for q in row:
			kinds[q["m"]] = true
			_ok("%s: движение %s снято" % [w, q["m"]], H.Grips.HAND.has(q["m"]) and H.Palms.LEFT.has(q["m"]) and (C.PATH.has(q.get("path", q["m"])) or q.get("how", "shot") == "shot"))
		_ok(w + ": два-три разных удара", row.size() >= 2 and kinds.size() == row.size(), kinds.keys())
		if g.WEAPONS[w]["kind"] != "melee":
			continue
		var pain := []
		var seen := []
		for i in row.size() + 1:
			if i == 0:
				_ready_with(w)
				h.move_t = 0.0
				h.combo = 0
			g.enemies.clear()
			h.pos = mid
			h.kb = Vector2.ZERO
			h.streak = 0
			g.inp["aim"] = mid + Vector2(150, 0)
			var e = _foe("guard", _near_x(w))
			_tick(1, true, true)
			seen.append(h.move if not h.spin else "pivot")
			# по сети уходит номер удара, у друга встаёт то же движение
			var pal = g.Hero.new()
			C.decode(g, pal, w, C.code(h))
			_ok(w + ": друг видит тот же удар", pal.move == h.move and (C.code(h) in [1, 2, 3] or h.spin), [pal.move, h.move])
			_tick(1)
			while h.atk_t > 0.0 or h.atk_cd > 0.0:
				_tick(1)
			pain.append(60 - e.hp)
		_ok(w + ": серия по кругу", seen.slice(0, row.size()) == row.map(func(q): return q["m"]) and seen[-1] == row[0]["m"], seen)
		_ok(w + ": урон в серии ровный", pain.all(func(n): return n - pain[0] in [0, 1, 2]) and pain[0] > 0, pain)
		_tick(70)
		_tick(1, true, true)
		_ok(w + ": после паузы сначала", h.move == row[0]["m"], h.move)
		if w == "sickle": h.hooked_enemy = null
		_tick(40)
		_ready_with(w)
		_foe("guard", _near_x(w), 0.0, 60)
		_tick(110, true, true)
		_tick(2)
		_ok(w + ": супер рисуется по-своему", not C.on(g) or C.SUPER.has(w) and h.move == C.SUPER[w]["m"], h.move)
		_tick(60)
	# парное видно в обеих руках со всех сторон: на каждую сторону своя левая ладонь, далеко от правой или с другой стороны тела
	for anim: String in ["breathe", "stride", "prowl", "crouch", "twin_r", "twin_l", "twin_x", "rake", "rake_up", "rip"]:
		for dir: String in H.DIRS:
			var far := 0.0
			for f in 12:
				var l: Array = H.palm(dir, anim, f)
				var r: Vector2 = H.frame("hero", dir, anim, f)[1]
				far = maxf(far, Vector2(l[0], l[1]).distance_to(r))
			_ok("левая ладонь %s %s" % [anim, dir], far > 4.0, far)
	# лук, ружья, арбалет и праща: готовый слой есть в каждом кадре каждой стороны, и ладонь у этих движений снята
	for w: String in g.Holds.TABLES:
		var table: Dictionary = g.Holds.TABLES[w].AT
		for q in C.LIST[w]:
			_ok("%s: слой %s" % [w, q["m"]], table.has(q["m"]), table.keys())
		for anim: String in table:
			var wide := 5 if anim in g.Holds.TURNED else 1
			var all: PackedInt32Array = table[anim]
			var bare := 0
			for i in range(0, all.size() / 6, wide):
				if all[(i + wide / 2) * 6 + 2] <= 0:
					bare += 1
			_ok("%s %s: кадры со слоем" % [w, anim], H.Grips.HAND.has(anim) and bare * 8 <= all.size() / 6 / wide, [bare, all.size() / 6 / wide])
		_ready_with(w)
		h.carry = null
		var act: Array = g._hero_pose("hero")
		g.hero_look = ["hero", act[0], act[1], h.face]
		_ok(w + ": в покое в руках", g.Holds.mine(g), g.hero_look)
	# вплотную с пустым стволом бьют ложей: урон малый, отбрасывает, перезарядка не сбита; с заряженным — стреляют
	for w: String in ["bow", "crossbow", "matchlock", "scatter"]:
		_ready_with(w)
		var e = _foe("guard", 56.0)
		h.fired = true
		h.atk_cd = 1.2
		_tick(1, true, true)
		_ok(w + ": замах ложей", C.clubbing(h) and h.atk_cd > 1.1, [h.move, h.atk_cd])
		_tick(20)
		_ok(w + ": удар ложей", e.hp == 59 and e.pos.x > mid.x + 60.0 and g.projs.is_empty(), [e.hp, e.pos.x - mid.x])
		_ready_with(w)
		e = _foe("guard", 56.0)
		_tick(1, true, true)
		_ok(w + ": заряжен — стреляет", h.atk_t <= 0.0 or not C.clubbing(h), h.move)
		_tick(60)
		_ready_with(w)
		h.atk_cd = 1.2
		_tick(1, true, true)
		_ok(w + ": без врага рядом ждёт", h.atk_t <= 0.0, h.atk_t)
