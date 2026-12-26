extends RefCounted
# Бот проходит все шесть комнат Ходжи Салима теми же клавишами, что и игрок, и проверяет, что попасться можно,
# а потерять ничего нельзя.
const TS := 48.0
static var g
static var log_ := []


static func _tick(n := 1) -> void:
	for i in n:
		g.time += 0.02
		g._update_play(0.02)
		g.inp["interact"] = false
		g.inp["roll"] = false
		g.inp["steal2"] = false
		g.inp["throw"] = false
		g.inp["kick"] = false


static func _still() -> void:
	g.inp["move"] = Vector2.ZERO
	g.inp["sneak"] = false
	g.inp["attack"] = false


# идти к клетке по дороге; until — на каком шаге урока остановиться
static func _go(at: Vector2, sneak := false, secs := 14.0, until := "") -> bool:
	var goal := at * TS
	g.inp["sneak"] = sneak
	for i in int(secs / 0.02):
		if until != "" and g.school.id() == until or g.mode != "play":
			_still()
			return true
		if g.hero.pos.distance_to(goal) < 12.0:
			_still()
			return true
		var way: Array = g.lvl.path(g.hero.pos, goal)
		var next: Vector2 = goal
		if way.size() > 2:
			next = g.lvl.center_of(Vector2i(way[1]))
			if next.distance_to(g.hero.pos) < 16.0:
				next = g.lvl.center_of(Vector2i(way[2]))
		g.inp["move"] = (next - g.hero.pos).normalized()
		g.inp["aim"] = g.hero.pos + g.inp["move"] * 100.0
		_tick()
	_still()
	return false


static func _step(id: String, ok: bool) -> bool:
	log_.append("%s=%s" % [id, str(ok)])
	return ok


static func _press(key: String) -> void:
	g.inp[key] = true
	_tick()


# замок или кошелёк: ждём зелёного и жмём
static func _pick(secs := 12.0) -> void:
	for i in int(secs / 0.02):
		if g.hero.pick == null:
			return
		var pk: Dictionary = g.hero.pick
		if absf(pk["pos"] - pk["zone"]) < 0.03:
			g.inp["interact"] = true
		_tick()


static func _shoot(e) -> void:
	for tries in 6:
		if e.dead:
			return
		g.inp["aim"] = e.pos + Vector2(0, -34)
		g.inp["attack"] = true
		_tick(36)
		g.inp["attack"] = false
		_tick(60)


static func run(game) -> Array:
	g = game
	log_ = []
	var s = g.school
	var was_live: bool = g.live
	g.scene = null
	g.jail = null
	g.inspect = null
	g.hero_name = "Тимур"
	g.bank = 77
	g.kits_own = ["sling", "sabre"]
	g.kit = "sabre"
	g.clock = 500.0
	g.first_out = false                   # уроки повторяет тот, кто уже выходил: часы должны вернуться
	g.hunger = 41.0
	g.stock_inv = [{"k": "food", "id": "non", "bad": false}]
	g.tutor.done = false
	g.tutor.schooled = false
	g.god = false
	g.live = true
	g.Ropes.by = {}                       # проверка 24 открывала карту двора без урока
	g.Tents.list = []
	var stray := {"pos": Vector2(16.0, 11.6) * TS, "cell": 1, "prop": {}, "n": 0, "hit": -9.0, "torn": false}      # городской навес на том же месте карты
	g.Tents.list.append(stray)
	s.start(g)
	var h = g.hero
	var ok := _step("start", s.active and g.lvl.key == "school" and h.weapon == null and g.kit == "sling")
	# двор: без переката под верёвкой не пройти
	_go(Vector2(13.0, 34.5))
	var blocked := not _go(Vector2(15.6, 34.5), false, 1.5)
	ok = _step("rope_blocks", blocked and h.pos.x < 14.0 * TS) and ok
	for k in 2:
		g.inp["move"] = Vector2.RIGHT
		g.inp["aim"] = h.pos + Vector2(200, 0)
		_press("roll")
		_tick(50)
	_still()
	for k in 8:
		if s.id() == "sack":
			# ждём, пока мешки разойдутся, и проскакиваем
			g.inp["move"] = Vector2.RIGHT
			g.inp["aim"] = h.pos + Vector2(200, 0)
			_press("roll")
			_tick(44)
	_still()
	ok = _step("roll", s.id() == "apples") and ok
	_go(Vector2(21.0, 36.5))
	for k in 900:
		if s.id() != "apples":
			break
		g.inp["move"] = Vector2.ZERO
		for a in s.apples:
			if a["p"].distance_to(h.pos) < 130.0 and h.roll_cd <= 0.0:
				g.inp["move"] = Vector2.RIGHT if h.pos.x < 21.5 * TS else Vector2.LEFT
				g.inp["aim"] = a["p"]
				g.inp["roll"] = true
		_tick()
	_still()
	ok = _step("apples", s.id() == "dash") and ok
	_tick(60)
	g.inp["move"] = Vector2.LEFT
	g.inp["aim"] = h.pos + Vector2(-200, 0)
	_press("roll")
	_tick(5)
	_press("roll")
	_tick(30)
	_still()
	ok = _step("dash", s.id() == "light") and ok
	# на свету во весь рост ловят, в темноте крадучись — нет
	var bank0: int = g.bank
	_go(Vector2(29.0, 34.5))
	_go(Vector2(34.6, 34.2), false, 3.0)
	for k in 520:            # стражник водит головой: полный круг девять секунд
		if s.fade > 0.5:
			break
		_tick()
	ok = _step("caught_in_light", s.fade > 0.5 and s.id() == "light" and h.pos.x < 30.0 * TS and g.mode == "play") and ok
	_tick(60)
	_go(Vector2(30.0, 36.9), true)
	_go(Vector2(42.6, 36.9), true, 12.0, "noise")
	ok = _step("dark", s.id() == "noise") and ok
	_go(Vector2(50.0, 36.0), false, 3.0)
	ok = _step("woke", h.pos.x < 45.0 * TS and s.id() == "noise") and ok
	_tick(60)
	_go(Vector2(50.0, 36.2), true, 12.0)
	_go(Vector2(52.5, 32.4), true, 12.0, "pocket")
	ok = _step("quiet_feet", s.id() == "pocket") and ok
	# лавка
	var b = s.people["buyer"]
	_go((b.pos + Vector2(-26, 44)) / TS, true, 14.0)
	_press("interact")
	_pick()
	_tick(10)
	ok = _step("pocket", s.id() == "stall") and ok
	_go((s.stall["pos"] + Vector2(-10, 46)) / TS, true)
	for k in 3000:
		if s.id() != "stall":
			break
		if h.steal == null and s.stall["m"].state == "busy" and s.stall["m"].cyc > 0.9:
			g.inp["interact"] = true
		_tick()
	ok = _step("steal", s.id() == "hide") and ok
	_go(s.BARREL + Vector2(1.1, 0.5), false, 5.0)
	_press("interact")
	for k in 1500:
		if s.id() != "hide":
			break
		_tick()
	ok = _step("hide", s.id() == "bag") and ok
	g.pause.open = "inv"
	_tick(2)
	g.pause.open = ""
	var has_food: bool = h.inv.any(func(it): return it["k"] == "food" and it["id"] == "samsa")
	ok = _step("bag", s.id() == "lock" and has_food) and ok
	ok = _step("no_strangers", g.folk.walkers.is_empty() and g.folk.tea.is_empty()) and ok      # в запертой лавке лишних нет
	if h.hide != null:
		_press("interact")
		_tick(40)
	_go(Vector2(43.2, 20.6), false)
	_press("interact")
	_pick()
	_tick(5)
	ok = _step("lock", s.id() == "sling") and ok
	# подвал
	_go(Vector2(30.0, 17.6), false)
	_shoot(s.straw["a0"])
	_shoot(s.straw["a1"])
	_tick(5)
	ok = _step("sling", s.id() == "quiet") and ok
	var q = s.straw["q"]
	_go((q.pos + Vector2(44, 6)) / TS, true)
	g.inp["aim"] = q.pos
	g.inp["attack"] = true
	_tick(3)
	g.inp["attack"] = false
	_tick(40)
	ok = _step("takedown", s.id() == "swap") and ok
	_go(Vector2(24.6, 21.9), false)
	_press("interact")
	_tick(40)
	g.arsenal.cycle(g, 1)
	_tick(30)
	ok = _step("swap", s.id() == "flip") and ok
	_go((s.guard.pos + Vector2(80, 0)) / TS)
	_tick(170)
	g.inp["move"] = s.guard.pos - h.pos
	g.inp["aim"] = s.guard.pos
	_press("roll")
	_tick(40)
	_still()
	ok = _step("flip", s.id() == "wall") and ok
	_go(Vector2(18.0, 23.0))
	g.inp["move"] = Vector2.DOWN
	g.inp["aim"] = h.pos + Vector2(0, 200)
	_tick(80)
	_press("roll")
	_tick(40)
	_still()
	ok = _step("wall", s.id() == "spar") and ok
	g.arsenal.cycle(g, 1)
	_tick(30)
	for k in 6000:
		if s.id() != "spar":
			break
		var k_ = s.guard
		if k_ == null:
			_tick()
			continue
		var d: Vector2 = k_.pos - h.pos
		g.inp["aim"] = k_.pos + Vector2(0, -30)
		g.inp["move"] = Vector2.ZERO
		g.inp["attack"] = false
		if k_.windup > 0.0 and k_.windup < 0.16 and h.roll_cd <= 0.0:
			g.inp["move"] = -d.normalized().rotated(0.9)
			g.inp["roll"] = true
		elif d.length() > 86.0:
			g.inp["move"] = d.normalized()
		elif k_.windup <= 0.0 and h.atk_cd <= 0.0:
			g.inp["attack"] = true
		_tick()
	_still()
	ok = _step("spar", s.id() == "kick") and ok
	_go(Vector2(17.2, 20.5), false)
	for k in 6:
		if s.crates.filter(func(p): return not p.get("broken", false)).size() <= 1:
			break
		g.inp["aim"] = s.crates[k % 3]["pos"]
		_press("kick")
		_tick(125)
	_go(Vector2(12.4, 20.5), false, 6.0, "pit")
	ok = _step("kick", s.id() == "pit") and ok
	# яма: шагом край держит, рывком не перелететь, по стене можно
	_go(Vector2(4.4, 20.5), false, 2.0)
	ok = _step("pit_holds", s.id() == "pit" and h.pos.x > s.PIT.end.x * TS) and ok
	_go(Vector2(12.6, 17.6), false)
	_tick(60)
	h.breath = 1.0
	g.inp["move"] = Vector2.UP
	_tick(25)
	g.inp["wall"] = true
	h.grip = true
	g.inp["move"] = Vector2.LEFT
	for k in 200:
		if s.id() != "pit":
			break
		_tick()
	g.inp["wall"] = false
	_still()
	ok = _step("pit", s.id() == "cord" and not h.dead) and ok
	# крыши: забор не обойти, по канату можно, край не обрубить
	_go(Vector2(10.0, 11.5), false, 5.0)
	ok = _step("fence_holds", s.id() == "cord" and h.pos.x < 8.4 * TS) and ok
	_go(Vector2(5.5, 13.2), false, 6.0)
	_press("interact")
	_tick(60)
	ok = _step("on_cord", h.rope != null) and ok
	_press("interact")
	_tick(40)
	g.inp["move"] = Vector2.RIGHT
	for k in 500:
		if s.id() != "cord":
			break
		_tick()
	ok = _step("cord", s.id() == "awning" and h.rope != null and not g.Ropes.by[s.CORD]["cut"]) and ok
	g.inp["move"] = Vector2.ZERO
	_tick(10)
	g.inp["move"] = s.tent["pos"] - h.pos
	_press("roll")
	for k in 200:
		if s.id() != "awning":
			break
		_tick()
	_still()
	_tick(90)
	ok = _step("awning", s.id() == "robe" and h.rope == null) and ok
	_go(s.LINE + Vector2(0.0, 0.8), false, 8.0)
	_press("interact")
	_tick(70)
	ok = _step("robe", s.id() == "coins" and g.Robe.on != "" and s.guard != null) and ok
	# попался: халат снова на верёвке, народ на месте
	s.fail(g, "Ещё раз!")
	_tick(60)
	ok = _step("roofs_again", s.id() == "robe" and g.Robe.on == "" and not s.robe_line["taken"] and s.guard == null and s.folk.size() == 5) and ok
	_go(s.LINE + Vector2(0.0, 0.8), false, 8.0)
	_press("interact")
	_tick(70)
	if s.guard == null:
		return [false, " ".join(log_) + " id=%s pos=%s robe=%s" % [s.id(), h.pos / TS, g.Robe.on]]
	for k in 700:                    # издали не узнаёт, вплотную узнал
		if s.guard.state == "chase":
			break
		if s.guard.pos.distance_to(h.pos) > 100.0 and g.Robe.on == "":
			log_.append("early=false")
			ok = false
			break
		_tick()
	_tick(3)
	ok = _step("known_near", s.guard.state == "chase" and g.Robe.on == "" and not s.gates["roofs"]["want"]) and ok
	var purse0: int = h.coins
	g.inp["aim"] = Vector2(15.0, 7.4) * TS
	g.inp["sochki"] = true
	_tick()
	g.inp["sochki"] = false
	_tick()
	ok = _step("coins", s.thrown and h.coins == purse0 - 10 and s.gates["roofs"]["want"]) and ok
	_go(Vector2(17.0, 7.5), false, 8.0, "trap")
	_go(Vector2(20.8, 7.5), false, 8.0, "trap")
	ok = _step("roofs", s.id() == "trap" and not h.dead) and ok
	_go(Vector2(20.6, 8.4), false)
	# плита: бегом укол, крадучись можно
	var hp0: int = h.hp
	_go(Vector2(21.0, 6.5), false)
	g.inp["move"] = Vector2.RIGHT
	_tick(20)
	_still()
	ok = _step("trap_bites", h.hp == hp0 - 1) and ok
	g.traps.map(func(tr): tr["sprung"] = false)
	h.pos = Vector2(20.7, 9.4) * TS
	hp0 = h.hp
	g.enemies.clear()
	_go(Vector2(26.6, 9.4), true, 10.0, "purse")
	ok = _step("trap_seen", s.id() == "purse" and h.hp == hp0) and ok
	_go(Vector2(48.0, 6.0), true, 30.0)
	_press("interact")
	_pick()
	_tick(5)
	ok = _step("purse", s.id() == "run" and h.key) and ok
	_go(Vector2(58.0, 5.4), false, 8.0)
	var done := false
	if s.active:
		_press("interact")
	done = not s.active and g.mode == "lair" and g.tutor.schooled
	ok = _step("graduate", done and g.scene == null and g.story_video == null and g._story_seen("school_done")) and ok
	# вещи, деньги и часы игрока вернулись
	ok = _step("kept", g.bank == 77 and g.bank == bank0 and g.kit == "sabre" and "sabre" in g.kits_own and g.hunger == 41.0 and absf(g.clock - 500.0) < 1.0 and g.stock_inv.size() == 1) and ok
	ok = _step("clean", not g.Ropes.by.has(s.CORD) and not s.tent in g.Tents.list and stray in g.Tents.list and g.Robe.on == "" and g.Sochki.heaps.is_empty()) and ok
	var t = g.tutor.tips.known
	g.Tents.list.erase(stray)
	ok = _step("no_repeat", t.has("ladder") and t.has("tent") and t.has("robe") and t.has("coins") and t.has("wall") and not t.has("smith")) and ok
	g.scene = null
	# пропуск и старое сохранение
	g.tutor.done = false
	g.tutor.schooled = false
	g.first_out = false
	s.start(g)
	s.finish(g, true)
	ok = _step("skip", g.mode == "lair" and g.tutor.done and g.bank == 77) and ok
	var t2 = load("res://tutor.gd").new()
	t2.restore({"done": true, "step": 6})
	ok = _step("old_save", t2.done and not t2.schooled) and ok
	g.live = was_live
	g.scene = null
	g.mode = "play"
	g.start_district = 0
	g.dest = "bazaar"
	g.kit = "knife"
	g.kits_own = ["knife"]
	g.stock_inv = []
	return [ok, " ".join(log_ if "--verbose-test" in OS.get_cmdline_user_args() else log_.filter(func(x): return x.ends_with("=false")))]
