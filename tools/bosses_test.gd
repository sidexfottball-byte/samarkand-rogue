extends RefCounted
# Пять боссов: --scn --district=city --only=bosses_test
# Бот играет настоящими нажатиями: видит красное на полу, уходит, бьёт, когда босс открыт.
# Каждого проходит дважды: силой и хитростью (вещь из тайника).
static var g
static var B
static var bad := []
static var hurt := 0


static func _ok(what: String, good: bool, more = "") -> void:
	if not good:
		bad.append("%s %s" % [what, str(more)])


static func _tick() -> void:
	g.time += 1.0 / 60.0
	if g.Talk.on != null:
		g.Talk.choose(g, 0)
	g._update_play(1.0 / 60.0)
	for k in ["roll", "throw", "interact", "attack"]:
		g.inp[k] = false
	if g.hero.hp < 4:
		hurt += 4 - g.hero.hp
		g.hero.hp = 4


static func _risk(p: Vector2) -> float:
	var r := 0.0
	for m in B.F["marks"]:
		if m.get("dmg", 1) == 0 and m["kind"] != "line":
			continue
		for d in [Vector2.ZERO, Vector2(16, 0), Vector2(-16, 0), Vector2(0, 16), Vector2(0, -16)]:
			if B.inside(m, p + d):
				r += 1.0
	if B.F["beam"] != -1.0:
		var e = B.F["e"]
		var v: Vector2 = p - e.pos
		var ahead: float = angle_difference(B.F["beam"], v.angle()) * B.F["turn"]
		if ahead > -0.15 and ahead < 1.1:
			r += 1.5 - ahead
	return r


# куда шагнуть, чтобы не стоять под ударом
static func _dodge() -> Vector2:
	var h = g.hero
	var best := Vector2.ZERO
	var least: float = _risk(h.pos)
	if least <= 0.0:
		return Vector2.ZERO
	least += 9.0
	for far: float in [50.0, 90.0, 140.0, 200.0]:
		for k in 16:
			var v := Vector2.from_angle(k * TAU / 16.0)
			var p: Vector2 = h.pos + v * far
			if g._blocked(p, 14.0) or g._prop_pen(p, 14.0) > 0.0 or g._blocked(h.pos + v * 26.0, 12.0):
				continue
			var r := _risk(p) + far * 0.004
			if r < least:
				least = r
				best = v
	return best


static func _enter(key: String) -> void:
	if g.houses.on:
		g.houses.leave(g, g.houses.home["at"], true)
	B.go(g, key, g.hero.pos)
	g.hero.hp = 9
	g.hero.faint_t = 0.0
	g.kits_own = ["sling", "sabre"]      # пращой боссов не взять (boss_crew_test): бот дерётся саблей
	g.kit = "sabre"
	g.hunger = 100.0      # тут проверяют боссов: в долгом прогоне вор иначе голодает и падает в обморок
	g.Needs.water = 100.0


static func _aim(at: Vector2) -> void:
	g.inp["aim"] = (at - g.hero.pos).normalized()


# man — Зулмат-бек из сюжета: человек, фехтует (zulmat_fight.gd)
static func _force(key: String, man := false) -> void:
	B.beaten.erase(key)
	_enter(key)
	hurt = 0
	var e = B.F["e"]
	var Z = load("res://zulmat_fight.gd")
	var parried := 0
	if man:
		B.F["man"] = true
		e.hp = Z.HP
		B.F["full"] = Z.HP
	var seen := {}
	var t := 0
	while t < 60 * (900 if key in ["bazaar", "slums", "registan"] else 600) and not B.F.is_empty() and B.F["over"] == "":
		t += 1
		seen[B.F["step"]] = true
		var h = g.hero
		var dodge := _dodge()
		var foe = e
		for m in B.F["men"]:
			if not m.dead and not m.gone and m.type != "shield" and m.pos.distance_to(h.pos) < 120.0:
				foe = m
		var to: Vector2 = foe.pos - h.pos
		_aim(foe.pos)
		if B.F["step"] == "em_duel":      # в поединке стоит и жмёт, когда кольцо сомкнулось
			var k := int(B.F["st"] / Z.BEAT)
			g.inp["move"] = to.normalized() if to.length() > 90.0 else Vector2.ZERO
			g.inp["attack"] = absf(B.F["st"] - (k + Z.HIT) * Z.BEAT + 0.04) < 0.02
			g.hero.hurt_t = 0.0
		elif dodge != Vector2.ZERO:
			g.inp["move"] = dodge
			if t % 30 == 0:
				g.inp["roll"] = true
		else:
			var open: bool = foe != e or B.F["step"] in ["dizzy", "rest", "greed", "relight", "stars", "throw", "gd_yank", "gd_reel", "em_broken", "em_chess", "em_land"]
			if key == "bazaar" and B.F["step"] in ["vz_r", "vz_l", "vz_hold", "vz_slam"] and B.F["st"] < 0.25:
				open = true      # меняла почти не стоит: бить приходится и в начале замаха
			var want := 36.0 if open else (100.0 if key == "bazaar" else 150.0)
			if t < 60 * 24:            # сперва держится далеко, потом вплотную: так видны все повадки
				open = false
				want = 270.0 if t < 60 * 18 else 60.0
			g.inp["move"] = to.normalized() if to.length() > want else (Vector2.ZERO if open else -to.normalized() * 0.6)
			if t > 60 * 24 and to.length() < 70.0 and B.F["step"] != "guard" and t % 14 == 0:
				g.inp["attack"] = true
		_tick()
		if man and not B.F.is_empty() and B.F["step"] == "em_broken":
			parried += 1
	if man:
		for step: String in ["em_cut", "em_back", "em_thrust", "em_leap", "em_chess", "em_duel"]:
			_ok("Зулмат-бек " + step, seen.has(step), seen.keys())
		_ok("поединок отбит", parried > 0, seen.keys())
		_ok("Зулмат-бек силой", not B.F.is_empty() and B.F["over"] == "force", [e.hp, t / 60, B.F.get("step", "?")])
		print("BOSS palace человек: %d с, ударов по герою %d, повадки %s" % [t / 60, hurt, seen.keys()])
		g.houses.leave(g, g.houses.home["at"], true)
		B.F = {}
		return
	if key == "registan":      # его отряхивание проверяет stacks_test, здесь: сорвался и хватает зубами
		_ok(key + " хватает зубами", seen.has("gd_lunge"), seen.keys())
	else:
		_ok(key + " уворачивался", seen.has({"bazaar": "guard", "slums": "kr_slide"}.get(key, "slip")), seen.keys())
	if key == "bazaar":      # на половине жизни пришли двое рыцарей со щитами и после победы не враги
		var men: Array = B.F["men"].filter(func(m): return not m.has_meta("crew"))
		_ok("меняла позвал рыцарей", men.size() == 2 and men.all(func(m): return m.type == "shield" and (m.dead or m.gone or m.state == "patrol")), men.map(func(m): return [m.type, m.state, m.hp]))
	_ok(key + " силой", B.beaten.get(key, "") == "force", [e.hp, t / 60, B.F.get("step", "?")])
	print("BOSS %s сила: %d с, ударов по герою %d, повадки %s" % [key, t / 60, hurt, seen.keys()])
	_finish(key, "force")


static func _finish(key: String, how: String) -> void:
	g.inp["move"] = Vector2.ZERO
	var coins: int = g.hero.coins
	if key == "palace":      # личина лопается, вор подходит, пять страниц разговора, отец затихает, остаётся перстень
		var knelt := false
		var pages := {}
		for k in 1500:
			if B.Talk.on != null:
				pages[B.Talk.on["line"]] = true
				knelt = knelt or g._hero_pose(g._hero_style())[0] == "kneel"
			_tick()
			if B.F.get("act", "") == "wait":
				g.hero.pos = B.F["e"].pos + Vector2(70, 20)
			if B.F.get("ring", false):
				break
		_ok("прощание " + how, pages.size() == 5 and knelt, [pages.size(), knelt])
		_ok("перстень " + how, g.story["ending"] == "road" and B.F.get("ring", false), g.story["ending"])
	for k in 200:
		_tick()
	if key == "palace":
		pass
	else:
		_ok(key + " награда " + how, g.hero.coins > coins - 1 and B.F.get("win", 0.0) > 0.0, g.hero.coins - coins)
	var open := false
	for p in g.props:
		if p["name"] == "sill" and p["kind"] == "use":
			open = true
	_ok(key + " дверь открыта", open)
	_ok(key + " после победы вещи не зовут", g.net.boss.things(g).all(func(p): return p["kind"] != "use"))
	if key == "bazaar":
		_ok("сундуки остались закрыты", g.net.boss.things(g).any(func(p): return p.get("shut", false)))


static func _use(name: String) -> bool:
	for p in g.props:
		if p["name"] == name and p["kind"] == "use":
			g.hero.pos = p["pos"] + Vector2(-20 if name == "boss_winch" else 0, 30)
			g.inp["move"] = Vector2.ZERO
			g.hero.hurt_t = 0.0
			g.hero.numb_t = 0.0
			g.inp["interact"] = true
			_tick()
			return true
	return false


static func _trick(key: String) -> void:
	B.beaten.erase(key)
	g.Vaults.got.erase(key)
	_enter(key)
	_ok(key + " без вещи не пускает", not _use("boss_desk") and not _use("boss_winch"))
	g.houses.leave(g, g.houses.home["at"], true)
	g.Vaults.got[key] = true
	_enter(key)
	hurt = 0
	for k in 100:
		_tick()
	if key == "palace":
		_ok("лебёдка отперта", _use("boss_winch") and B.F.get("open", false))
		B.F["e"].pos = B.F["lamp_at"]
		_ok("лебёдка дёрнута", _use("boss_winch"))
		for k in 60:
			B.F["e"].pos = B.F["lamp_at"] if B.F["over"] == "" else B.F["e"].pos
			_tick()
	else:
		_ok(key + " место для вещи", _use("boss_desk"))
	_ok(key + " хитростью", B.beaten.get(key, "") == "trick", B.F.get("over", "?"))
	_finish(key, "trick")


# у каждого чудища на каждый шаг боя есть своё снятое движение
static func _looks() -> void:
	var L = B.Looks
	var sm = g.fx.smear
	var was: bool = L.Pix.Hero3D.on
	L.Pix.Hero3D.on = true
	for key: String in L.KIND:
		_enter(key)
		var F: Dictionary = B.F
		var e = F["e"]
		for step in ["walk", "rest", "dizzy", "cut", "flash", "aim", "dash", "warm", "beam", "stars", "slash", "lunge", "behind", "turn", "kr_a", "kr_fake", "kr_slide", "kr_yank", "kr_ring", "ow_rise", "ow_aim", "ow_dive", "ow_land", "ow_gust", "ow_sky", "ow_burn", "ow_fall", "ow_hunt", "ow_swoop"]:
			for flags: Dictionary in [{}, {"twice": true, "sniffs": true, "howls": true}]:
				for run in [false, true]:
					F["step"] = step
					F["st"] = 0.3
					F.merge({"twice": false, "sniffs": false, "howls": false}, true)
					F.merge(flags, true)
					e.moving = run
					var p: Array = L.pose(g, F, e)
					_ok("движение %s %s %s" % [key, step, p[0]], L.Mob.strip(L.KIND[key], p[0]) != null)
		if key == "slums":      # сперва человек, чудище вылезает на второй половине
			_ok("атаман с виду человек", L.hidden({"key": key, "step": "walk", "st": 1.0, "over": ""}) and not L.hidden({"key": key, "step": "walk", "st": 1.0, "over": "", "out": true}))
			_ok("когти вместо сабли", sm.LOOK.has(B.Arcs.OUT) and sm.LOOK.has(B.Arcs.OUT.replace("boss_", "run_")))
		F["over"] = "force"
		_ok("лежит " + key, L.Mob.strip(L.KIND[key], L.pose(g, F, e)[0]) != null)
		F["over"] = ""
	L.Pix.Hero3D.on = was


# дуга своя у каждого и ровно по красной отметке, у рывка есть хвост
static func _arcs() -> void:
	var Arcs = B.Arcs
	var sm = g.fx.smear
	var kinds := {}
	for key: String in B.LIST:
		_enter(key)
		g.cam_f = g.hero.pos - Vector2(640, 380)
		g.cam = g.cam_f.round()
		var e = B.F["e"]
		e.pos = g.hero.pos + Vector2(60, 0)
		var kind: String = Arcs.OF[key]
		_ok("дуга %s" % key, sm.LOOK.has(kind) and not kinds.has(kind), kind)
		kinds[kind] = true
		for m: Dictionary in [{"kind": "cone", "at": e.pos, "dir": Vector2.LEFT, "len": 128.0, "half": 0.95}, {"kind": "circle", "at": e.pos, "r": 96.0}]:
			for k in 3:
				sm.clear()
				var far: float = m.get("len", m.get("r", 0.0))
				Arcs.swing(g, e, key, m)
				_ok("мерка %s %s" % [key, m["kind"]], sm.list.any(func(q): return is_equal_approx(q["reach"], far) and (q["mode"] != 0 or is_equal_approx(q["span"], 1.9 if m["kind"] == "cone" else TAU * 0.98))) and sm.list.all(func(q): return q["reach"] <= far + 0.1), sm.list)
		if key in ["registan", "slums", "palace"]:
			sm.clear()
			Arcs.rush(g, e, key, Vector2.LEFT, 0.5)
			var tail: Array = sm.list.filter(func(q): return q.has("solid"))
			_ok("рывок " + key, tail.size() == 1 and sm.LOOK.has(tail[0]["kind"]) and sm.list.size() >= 2, sm.list.size())
			for k in 20:
				e.pos.x -= 8.0
				sm.step(1.0 / 60.0)
			_ok("хвост тянется " + key, tail[0]["way"] > 140.0, tail[0]["way"])
			for k in 16:
				sm.step(1.0 / 60.0)
			_ok("встал, хвоста нет " + key, not sm.list.any(func(q): return q.has("solid")))
	sm.clear()
	var bag := {"at": g.hero.pos, "bag": g.hero.pos + Vector2(-200, 0), "t": 0.0, "max": 1.0, "r": 60.0}
	for k in 30:
		bag["t"] += 1.0 / 60.0
		Arcs.fly(g, bag)
		sm.step(1.0 / 60.0)
	_ok("хвост мешка", sm.list.any(func(q): return q["kind"] == "boss_bag" and q["way"] > 100.0), sm.list)
	sm.clear()
	g.houses.reset()
	B.F = {}
	B.lost = {}


static func run(game) -> String:
	g = game
	B = g.Bosses
	bad = []
	g.save_path = "user://bosses_test.json"
	g.city_on = true
	g.dest = "home"
	g.day_n = 6
	g.daytime = true
	g.clock = 300.0
	g.jail = null
	g.god = false
	g.houses.reset()
	g._new_run()
	g.mode = "play"
	seed(5)
	g.hero.pets = []
	_arcs()
	g._new_run()
	g.mode = "play"
	_looks()
	g._new_run()
	g.mode = "play"
	seed(5)
	g.hero.pets = []
	for key: String in B.LIST:
		g.story["ending"] = ""
		g.pending_ending = ""
		if key == "palace":
			_force(key, true)
		_force(key)
		g.pending_ending = ""
		_trick(key)
	g.pending_ending = ""
	# вышел победителем: на базаре менялы больше нет
	_enter("bazaar")
	B.F["over"] = "force"
	var town = g.town
	g.houses.leave(g, g.houses.home["at"], true)
	_ok("менялы нет", not g.houses.on and B.F.is_empty() and not g.enemies.any(func(e): return e.boss == "changer" and not e.gone))
	# проиграл: зиндан, дом закрыт, бой забыт
	B.beaten.erase("slums")
	B.lost = {}
	_enter("slums")
	g.hero.hp = 1
	g.hero.inv_t = 0.0
	g._hurt_hero(1, g.hero.pos + Vector2(9, 0))
	for k in 400:
		g.time += 1.0 / 60.0
		g._update_play(1.0 / 60.0)
	_ok("проигрыш", not g.houses.on and B.F.is_empty() and int(B.lost.get("slums", 0)) == 1, [g.houses.on, B.lost, g.mode])
	B.beaten["slums"] = "force"
	# двери четырёх залов стоят в городе, пока хозяин не побит
	B.restore(null)
	g.story["ending"] = ""
	g.city_on = true
	g.dest = "home"
	g.jail = null
	g._new_run()
	g.mode = "play"
	var there := {}
	for c in g.town.cells:
		for p in c.get("props", []):
			if p["name"] == "boss_gate":
				there[c["id"]] = p["pos"] / 48.0 - Vector2(c["org"])
				for d in g.houses.doors:
					_ok("дверь дома рядом с " + c["id"], d["at"].distance_to(p["pos"]) > 70.0, d["id"])
	_ok("двери", there.size() == 4, there)
	print("BOSS двери ", there)
	# эмир во дворце заметил вора: дальше тронный зал, победил — в городе его больше нет
	var z = null
	for e in g.town.people_all:
		if e.boss == "zulmat":
			z = e
	_ok("эмир во дворце", z != null)
	if z != null:
		g.hero.pos = z.pos + Vector2(60, 0)
		if not g.enemies.has(z):
			g.enemies.append(z)
		z.state = "chase"
		B.watch(g)
		_ok("в проверках не зовёт", not g.houses.on)
		B.off = false
		B.watch(g)
		_ok("тронный зал открылся", g.houses.on and B.F.get("key", "") == "palace")
		B.F["over"] = "force"
		B.beaten["palace"] = "force"
		B.ring(g)
		g.hero.coins = 40
		g.houses.leave(g, g.houses.home["at"], true)
		B.watch(g)
		_ok("эмира в городе нет", z.gone and not g.houses.on)
		B.off = true
		# из зала победитель выходит прямо домой, добыча цела, дома ждёт последняя сцена
		var bank: int = g.bank
		g._update_play(1.0 / 60.0)
		_ok("сразу домой", g.mode == "win" and not g.homeward and g.bank >= bank + 40, [g.mode, g.bank - bank])
		g.jail = null
		g.inspect = null
		g.scene = null
		for id in g.STORY_ORDER:
			if id != "end_road" and not id in g.story["seen"]:
				g.story["seen"].append(id)
		g.story["seen"].erase("end_road")
		var called: String = g.hero_name
		g.hero_name = "Тимур"
		g._enter_lair()
		_ok("Дороги", g.scene != null and g.scene["id"] == "end_road", g.scene)
		g._scene_skip()
		_ok("наряд отца", g.dress.has(g, "emir") and g.scene == null)
		g.hero_name = called
	# прежний финал: трон или кража перстня. Всё нажитое при воре, а Зулмат-бек снова ждёт
	for was in ["throne", "rob"]:
		g.story["ending"] = was
		g.story["seen"].append("end_" + was)
		B.beaten = {"palace": "force", "slums": "trick"}
		var had := [g.bank, g.dress.has(g, "emir")]
		B.Father.mend(g)
		_ok("старый финал " + was, g.story["ending"] == "" and not B.beaten.has("palace") and B.beaten.has("slums") and had == [g.bank, true] and B.Father.again)
	g.story["ending"] = "road"
	B.Father.mend(g)
	_ok("новый финал остаётся", g.story["ending"] == "road" and not B.Father.again)
	g.story["ending"] = ""
	for key: String in B.LIST:
		B.beaten[key] = "force"
	var saved: Dictionary = JSON.parse_string(JSON.stringify(B.data()))
	B.restore(saved)
	_ok("сохранение", B.beaten.size() == 5, B.beaten)
	B.restore(null)
	_ok("старое сохранение", B.beaten.is_empty())
	g.pending_ending = ""
	return "bosses ok=%s %s" % [str(bad.is_empty()), " | ".join(bad)]
