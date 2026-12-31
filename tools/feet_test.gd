extends RefCounted
# Кто сдвинулся, тот шагает: караван, вор из гильдии и все, кто ходит по кварталам днём и ночью. --scn --district=city --only=feet_test
const City := preload("res://tools/city_test.gd")
const DT := 1.0 / 60.0
static var g
static var slid := {}          # кто ехал без шагов: имя -> кадров
static var wrong := {}         # ноги не туда, куда идёт
static var walked := {}


# кадры города, и за каждым, кто рядом с вором, следим по шагам
static func _watch(n: int, near := 1000.0) -> void:
	for i in n:
		var old := {}
		for e in g.enemies:
			if e.pos.distance_to(g.hero.pos) < near:
				old[e] = [e.pos, e.gait]
		g.time += DT
		g.hero.hp = g.hero.max_hp
		g._update_play(DT)
		for k in ["roll", "throw", "interact"]:
			g.inp[k] = false
		for e in old:
			var by: Vector2 = e.pos - old[e][0]
			if by.length() < 0.35 or by.length() > 14.0 or e.dead or e.stun > 0.0 or e.stagger_t > 0.0 or e.jump > 0.0 or e.kb.length() > 5.0 or e.type == "hound":
				continue
			var who := "%s/%s/%s/%s" % [e.type, e.style, e.state, ",".join(e.job.keys().slice(0, 4))]
			walked[who] = int(walked.get(who, 0)) + 1
			if not e.moving or is_equal_approx(e.gait, old[e][1]):
				slid[who] = int(slid.get(who, 0)) + 1
			elif e.step_dir.normalized().dot(by.normalized()) < 0.7:
				wrong[who] = int(wrong.get(who, 0)) + 1


static func _start(day: int, clock: float) -> void:
	g.city_on = true
	g.jail = null
	g.save_path = "user://feet_test.json"
	g.live = true
	g.mode = "play"
	g.day_n = day
	g.clock = clock
	g.wanted = false


static func run(game) -> String:
	g = game
	City.g = g
	City.bad = []
	var K = g.Korvon
	# караван: погонщик и охрана шагают туда же, куда идут
	K.restore(null)
	K.build(g)
	_start(3, g.DAWN_END + 40.0)
	K.tick(g, DT)
	g.hero.pos = K.along(float(K.S["d"]) - 260.0) + Vector2(0, 90)
	_watch(20)
	for k in 3:
		var e = K.S["men"][k]
		var gait: float = e.gait
		var from: Vector2 = e.pos
		var turns := 0
		for i in 90:
			var was: float = e.gait
			_watch(1)
			turns += int(e.moving and e.gait != was and e.step_dir.length() > 0.1)
		City._say("караван: человек %d шагает" % k, e.pos.distance_to(from) > 25.0 and turns > 80, [e.pos.distance_to(from), turns, gait])
	K.S["stop"] = 5.0
	_watch(3)
	City._say("караван встал: и люди встали", K.S["men"].all(func(e): return not e.moving or K.S["walk"]), K.S["walk"])
	K.clear(g)
	# вор из гильдии подходит, уходит
	var G = g.Guild
	g.enemies.clear()
	_start(6, 300.0)
	g.hero.pos = Vector2(g.town.cells.filter(func(c): return c["id"] == "bazaar")[0]["start"]) * 48.0
	_watch(5)
	g.wanted = false
	for way in ["come", "run"]:
		City._say("гильдия: пришёл", G.come(g))
		if G.hunt.is_empty():
			continue
		var e = G.hunt["e"]
		G.hunt["step"] = way
		var from: Vector2 = e.pos
		var turns := 0
		var went := 0
		for i in 60:
			var was: float = e.gait
			var at: Vector2 = e.pos
			_watch(1)
			if e.pos.distance_to(at) > 0.4:
				went += 1
				turns += int(e.moving and e.gait != was)
		City._say("вор из гильдии: %s шагом" % way, went > 25 and turns >= went - 1, [went, turns, from.distance_to(e.pos)])
		e.gone = true
		G.clear()
	# все кварталы, день и ночь
	for c in g.town.cells:
		for clock in [300.0, 900.0]:
			_start(5, clock)
			g.hero.pos = Vector2(c["start"]) * 48.0
			_watch(240)
			if g.mode != "play" or not g.Stage.on.is_empty():
				g.mode = "play"
				g.Stage.on = {}
	print("ШАГАЛИ ", walked)
	print("СКОЛЬЗИЛИ ", slid)
	print("НЕ ТУДА ", wrong)
	City._say("никто не скользит", slid.values().all(func(v): return v <= 6), slid)
	City._say("ноги идут туда же", wrong.values().all(func(v): return v <= 20), wrong)
	return "feet ok=%s bad=%s" % [City.bad.is_empty(), " | ".join(City.bad)]
