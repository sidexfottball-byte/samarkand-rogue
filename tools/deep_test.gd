extends RefCounted
# Проверка подземелья: --scn --only=deep_test
const City := preload("res://tools/city_test.gd")
const TS := 48.0
static var g


static func _ok(name: String, ok: bool, more = "") -> void:
	City._say(name, ok, more)


static func _tick(n: int) -> void:
	for i in n:
		g._process(1.0 / 60.0)


static func _well() -> void:
	City._fresh("oldgrave")
	g.god = false
	var w: Dictionary = g.town.cell_of("oldgrave")["props"].filter(func(p): return p.has("deep"))[0]
	City._put(w["pos"] + Vector2(0, 46))
	_ok("well", g._interact_target().get("obj") == w and not g._blocked(g.hero.pos, 13.0), g._interact_target().get("label", ""))


static func _mid(r: Dictionary) -> Vector2:
	var b: Rect2i = r["box"]
	return (Vector2(b.position) + Vector2(b.size) * 0.5) * TS


static func run(game) -> String:
	g = game
	City.g = game
	City.bad = []
	var D = g.deep
	g.clock = 300.0
	_well()
	g.hero.coins = 70
	g.hero.bag = [{"id": "atlas", "from": ""}]
	var home: Vector2 = g.hero.pos
	var town = g.town
	g._interact()
	_ok("inside", g.lvl.key == "deep" and g.town == null and D.floor_n == 1 and g._sun() == 0.0)
	_tick(5)
	# двенадцать ярусов: каждый связан, старт свободен, комнаты не налезают на край
	for n in 12:
		D.floor_n = n + 1
		D._open(g)
		var from: Vector2 = g.hero.pos
		_ok("start_%d" % n, not g._blocked(from, 13.0) and g._prop_pen(from, 13.0) <= 0.0)
		for r in D.rooms:
			_ok("linked_%d" % n, not g.lvl.path(from, _mid(r) + Vector2(0, 60)).is_empty(), r["box"])
			for t in r["bars"]:
				_ok("bar_%d" % n, g.lvl.is_floor(t.x, t.y) and not r["box"].has_point(t), t)
		var last: Dictionary = D.rooms[-1]
		_ok("kind_%d" % n, last["kind"] == ("boss" if (n + 1) % 3 == 0 else "end"), last["kind"])
	# бой: вошёл — закрыто, победил всех — открыто; воин встаёт из костей
	D.floor_n = 1
	D._open(g)
	var room: Dictionary = D.rooms.filter(func(r): return r["kind"] == "fight")[0]
	g.hero.pos = _mid(room)
	g.hero.inv_t = 99.0
	_tick(3)
	var bars: Array = g.props.filter(func(p): return p.has("bar"))
	_ok("shut", bars.size() == room["bars"].size() and room["step"] == "spawn", [bars.size(), room["step"]])
	_tick(70)
	_ok("foes", room["step"] == "fight" and room["foes"].size() >= 2, [room["step"], room["foes"].size()])
	var gold: int = g.hero.coins
	for turn in 8:
		for e in room["foes"].duplicate():
			if not e.dead and e.job.get("step", "") != "bones":
				g._hurt_enemy(e, 30, Vector2.RIGHT, 0.0)
		_tick(4)
		if room["step"] == "open":
			break
		_tick(75)
	_ok("open", room["step"] == "open" and g.props.all(func(p): return not p.has("bar")), room["step"])
	_ok("pay", g.hero.coins > gold, g.hero.coins - gold)
	# решётки двух комнат сразу: победа в одной не трогает другую
	D.rooms[1]["step"] = "open"
	D._shut(g, D.rooms[2])
	D._win(g, D.rooms[1])
	_ok("other_bars", g.props.filter(func(p): return p.has("bar")).size() == D.rooms[2]["bars"].size())
	D._win(g, D.rooms[2])
	var foes = load("res://deep_foes.gd")
	var e = foes.make(g, "bones", g.hero.pos + Vector2(200, 0), 1)
	g._hurt_enemy(e, 30, Vector2.RIGHT, 0.0)
	_ok("fell", not e.dead and e.job["step"] == "bones")
	_tick(290)
	_ok("rose", e.job["step"] != "bones" and not e.dead, e.job["step"])
	g._hurt_enemy(e, 30, Vector2.RIGHT, 0.0)
	_ok("rest", e.dead)
	# джинн бросает искры, дэв врезается в стену и стоит со звёздами
	g.enemies.clear()
	g.hero.pos = _mid(room) + Vector2(-150, 60)
	g.hero.inv_t = 0.0
	g.hero.hp = 5
	g.hero.torch = 2      # в темноте стоящего вора искра теряет, это проверяет brand_test
	e = foes.make(g, "spark", g.hero.pos + Vector2(230, 0), 1)
	var shot := false
	for i in 400:
		_tick(1)
		shot = shot or not D.fires.is_empty()
		if g.hero.hp < 5:
			break
	_ok("spark", shot and g.hero.hp < 5, [shot, g.hero.hp])
	g.enemies.clear()
	D.fires = []
	# не напротив прохода: решёток тут нет, и он убегал бы в коридор, не встретив стены
	e = foes.make(g, "calf", _mid(room) + Vector2(0, 130), 1)
	g.hero.pos = _mid(room) + Vector2(150, 130)
	g.hero.inv_t = 99.0
	var dizzy := false
	for i in 2400:
		_tick(1)
		if e.job["step"] == "dizzy":
			dizzy = true
			break
	_ok("dizzy", dizzy, e.job["step"])
	var hp: int = e.hp
	g._hurt_enemy(e, 1, Vector2.RIGHT, 0.0)
	_ok("double", e.hp == hp - 2, [hp, e.hp])
	# погиб: найденное внизу пропало, городское цело, руны ушли
	g.enemies.clear()
	g.hero.coins = 500
	g.hero.bag.append({"id": "star_ruby", "from": ""})
	g.hero.runes = {"ot": 1}
	g.hero.hp = 1
	g.hero.inv_t = 0.0
	g._hurt_hero(3, g.hero.pos + Vector2(20, 0))
	_ok("saved", g.town == town and g.lvl == town and not g.hero.dead and g.hero.coins == 70 and g.hero.bag.size() == 1 and g.hero.runes.is_empty() and g.hero.hp == 2, [g.hero.coins, g.hero.bag.size(), g.hero.hp])
	_ok("same_place", g.hero.pos.distance_to(home) < 2.0 and g.mode == "play")
	_tick(30)
	_ok("city_alive", not g.props.is_empty() and g.lvl.key == "oldgrave" and not g._is_day() == not g._clock_is_day(), g.lvl.key)
	# дэв побеждён: клад, верёвка наверх, добыча остаётся
	g.hero.pos = home
	D.enter(g)
	D.floor_n = 3
	D._open(g)
	room = D.rooms[-1]
	g.hero.pos = _mid(room) + Vector2(-330, 60)
	g.hero.inv_t = 999.0
	_tick(70)
	_ok("boss", room["foes"].size() == 1 and room["foes"][0].job["boss"], room["foes"].size())
	for turn in 12:
		for q in room["foes"].duplicate():
			if not q.dead:
				g._hurt_enemy(q, 99, Vector2.RIGHT, 0.0)
		_tick(4)
		if room["step"] == "open":
			break
		_tick(60)
	_ok("boss_down", room["step"] == "open" and g.enemies.is_empty(), g.enemies.size())
	for label in ["Спуститься к привалу", "Подняться наверх"]:
		var q: Dictionary = g.props.filter(func(p): return p.get("label", "") == label and p["pos"].distance_to(_mid(room)) < 700.0)[0]
		g.hero.pos = q["pos"] + Vector2(0, 24)
		_ok("reach " + label, g._interact_target().get("obj") == q and not g._blocked(g.hero.pos, 13.0), g._interact_target().get("label", ""))
	var c1: int = g.hero.coins
	g._interact()
	_ok("up", g.town == town and g.hero.coins == c1 and c1 > 70, c1)
	_tick(10)
	# марид: колдует, устаёт, лезет в кувшин, и там его бить вдвое выгоднее
	D.enter(g)
	D.floor_n = 6
	D._open(g)
	room = D.rooms[-1]
	g.hero.pos = _mid(room) + Vector2(-330, 60)
	g.hero.inv_t = 999.0
	_tick(70)
	var m = room["foes"][0]
	_ok("marid", m.job["kind"] == "marid", m.job["kind"])
	var ring := false
	var burn := false
	for i in 1500:
		_tick(1)
		ring = ring or not D.fires.is_empty()
		burn = burn or not D.blasts.is_empty()
		if m.job["step"] == "jug":
			break
	_ok("marid_casts", ring and burn and m.job["step"] == "jug", [ring, burn, m.job["step"]])
	hp = m.hp
	g._hurt_enemy(m, 1, Vector2.RIGHT, 0.0)
	_ok("jug_double", m.hp == hp - 2, [hp, m.hp])
	# огонь под ногами: кто стоит — обжёгся, кто отошёл — цел
	g.hero.hp = 5
	g.hero.inv_t = 0.0
	g.enemies.clear()
	D.fires = []
	D.blasts = [{"pos": g.hero.pos + Vector2(90, 0), "t": 0.0}]
	_tick(70)
	_ok("blast_miss", g.hero.hp == 5, g.hero.hp)
	D.blasts = [{"pos": g.hero.pos, "t": 0.0}]
	_tick(70)
	_ok("blast_hit", g.hero.hp == 4, g.hero.hp)
	# стражник внизу дерётся, но колокол не зовёт
	var sh = foes.make(g, "shield", g.hero.pos + Vector2(150, 0), 2)
	g.hero.inv_t = 999.0
	_tick(660)
	_ok("no_bell", not g.bell_done and not sh.dead and sh.pos.distance_to(g.hero.pos) < 140.0, [g.bell_done, sh.pos.distance_to(g.hero.pos)])
	D.leave(g)
	# новая вылазка из подземелья ничего не ломает
	D.enter(g)
	g.city_on = true
	g._new_run()
	_ok("reset", g.town != null and D.run.is_empty())
	g.city_on = false
	g._new_run()
	return "deep ok=%s bad=%s" % [City.bad.is_empty(), str(City.bad)]
