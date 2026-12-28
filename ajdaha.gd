extends RefCounted
# Аждаха, хозяин девятого яруса: огненный змей без лап. Картинки: tools/blender/ajdaha.py.
# Голова на поднятой шее рисуется как все чудища, а тело это цепочка кусков на полу: каждый тянется за передним,
# поэтому змей сам изгибается, как ползёт. Куски лежат в g.props, чтобы вор заходил и перед ними, и за ними.
# Бой (29.12): змей не останавливается и окна, когда он лежит, не даёт (решение автора). Кружит вокруг вора и бьёт на ходу:
# бросок пастью сериями, струя огня вдогонку, хвост по кругу, огненные комья, кольцо из тела — не выскочил кувырком, сдавит (A и D по очереди).
# Чешуя держит удар вполовину. Настоящий урон сверху: тело проползает рядом — E, вор бежит по спине к загривку и колет, пока змей мечется.
# Скинул — чешуя раскалена, какое-то время не залезть и не тронуть.
# Половина жизни — вторая фаза (решение автора 29.12): вспыхивает от морды до хвоста, залезть уже нельзя, приёмы другие. Зовёт пауков и жука,
# роняет огонь за собой, ныряет в пол и вырывается под вором, поливает огнём по кругу, сыплет комья на весь зал.
# И плюёт большим комом прямо в вора: отбил любым оружием — летит обратно ему в морду. Это теперь главный урон.
# Верхом вор ездит по правилам голема: hero.ride["golem"], golem_ride.gd зовёт сюда.
const TS := 48.0
const Pix := preload("res://pix.gd")
const Mob := preload("res://mob3d.gd")
const K := 1.5                       # точка картинки в точках пола, как у mob3d.gd
const NECK := 34.0 * 1.75 * K        # от места головы до первого куска
const GIRTH := [11.0, 10.4, 9.4, 8.0, 6.4, 4.8, 3.4]      # те же толщины, что в ajdaha.py
const LINKS := 22
const SEG := Vector2(76, 72)
const FOOT := 20.0
const Blaze := preload("res://blaze.gd")
const Spots := preload("res://ajdaha_spots.gd")
const HOTTEST := Color(1.0, 0.951, 0.362)      # эти два цвета горят и в темноте (light.gdshader)
const EMBER := Color(1.0, 0.562, 0.14)
const TAIL := 9                      # с этого куска хвост ходит по кругу
const COIL := 0.62
const LUNGE := 0.5
const INHALE := 0.75
const BLOW := 1.9
const JET := 780.0                   # с какой скоростью летит огонь: до стены, а не до черты
const WHIP := 0.65
const SWEEP := 0.8
const WRAP := 2.2                    # столько смыкается кольцо
const TIGHT := 70.0
const NEED := 11                     # сколько раз нажать A и D
const CRUSH := 1.3                   # раз в столько сдавливает на сердце
const STABS := 4                     # после стольких уколов скинет сразу
const TIME := 5.0                    # столько вор держится наверху
const BURNT := 10.0                  # столько потом горяча чешуя
const GRAB := 52.0
const HOP := 0.32
const ORDER := ["bite", "blow", "whip", "spit", "wrap"]
const WILD := ["spew", "dive", "whirl", "spew", "rain", "bite"]
const IGNITE := 1.9
const SPEW := 0.72                   # раз в столько плюёт в вора
const DIVE := 1.25
const UNDER := 1.45                  # столько ползёт под полом
const LOCK := 0.95                   # и с этой секунды место уже не меняет
const BLAST := 96.0
const WHIRL := 3.4
const STUNG := 0.55


# какая толщина у куска: у шеи толстый, к хвосту тоньше
static func girth(i: int) -> int:
	var u := float(i) / (LINKS - 1)
	return clampi(int(pow(u, 1.5) * GIRTH.size()), 0, GIRTH.size() - 1)


static func gap(i: int) -> float:
	return GIRTH[girth(i)] * 1.75 * K * 1.05


static func setup(g, e) -> void:
	Mob.warm("ajdaha")
	Mob.warm("ajseg")
	Mob.warm("ajdaha2")
	Mob.warm("ajseg2")
	var j: Dictionary = e.job
	var back := Vector2.from_angle(e.face + PI)
	var at: Vector2 = root(e)
	j["chain"] = []
	for i in LINKS + 1:
		j["chain"].append(at)
		at += back * gap(mini(i, LINKS - 1))
	j.merge({"heat": 0.0, "burnt": 8.0, "turn": 1.0 if randf() < 0.5 else -1.0, "bag": [], "fresh": 0.0, "hid": 0, "out": LINKS}, true)
	j["parts"] = []
	for i in LINKS + 1:
		var p: Dictionary = g._prop("ajseg", 0.0, 0.0, [], false, "deco", {"seg": i})
		p["pos"] = j["chain"][i]
		p["draw"] = func(c, q): _draw_part(g, c, e, q)
		j["parts"].append(p)


static func clear(g, e) -> void:
	for p in e.job.get("parts", []):
		g.props.erase(p)
	e.job["parts"] = []


# где кончается шея: картинка снята с пяти сторон, и тело крепится к той, что видна
static func root(e) -> Vector2:
	if e.job["step"] == "burst":
		return e.pos
	var a: float = snappedf(e.face, PI / 4.0)
	return e.pos - Vector2(cos(a), sin(a) * 0.42) * NECK


# тело тянется за головой, как верёвка
static func follow(e, dt: float) -> void:
	var chain: Array = e.job["chain"]
	if e.job["step"] in ["dive", "under"]:
		_sink(e, dt)
		return
	chain[0] = (chain[0] as Vector2).lerp(root(e), 1.0 - exp(-14.0 * dt))
	var out: int = e.job["out"]
	for i in range(1, chain.size()):
		if i > out:                      # этот кусок ещё в норе: вылезет, когда передний отползёт
			var hole: Vector2 = e.job["spot"]
			if (chain[i - 1] as Vector2).distance_to(hole) < gap(i - 1) or i > out + 1:
				chain[i] = hole
				continue
			out = i
			e.job["out"] = i
		var lead: Vector2 = chain[i - 1]
		var d: Vector2 = chain[i] - lead
		var far := gap(i - 1)
		if d.length() < 0.01:
			d = Vector2(0, 1)
		# не складывается пополам: слишком острый угол распрямляется
		if i > 1:
			var was: Vector2 = lead - (chain[i - 2] as Vector2)
			var bend := angle_difference(was.angle(), d.angle())
			if absf(bend) > 0.6:
				d = Vector2.from_angle(was.angle() + clampf(bend, -0.6, 0.6)) * far
		chain[i] = lead + d.normalized() * far
	if e.job["step"] == "sweep":
		var a: float = (e.job["dir"] as Vector2).angle() + float(e.job["turn"]) * TAU * smoothstep(0.0, 1.0, clampf(float(e.job["t"]) / SWEEP, 0.0, 1.0))
		var far := 0.0
		for i in range(TAIL + 1, chain.size()):
			far += gap(i - 1)
			var goal: Vector2 = chain[TAIL] + Vector2.from_angle(a - float(e.job["turn"]) * 0.06 * (i - TAIL)) * far
			chain[i] = (chain[i] as Vector2).lerp(goal, 1.0 - exp(-26.0 * dt))
	if e.job["step"] == "squeeze" and e.job.has("spot"):
		# два витка вокруг вора: приплюснуты, как всё круглое на полу
		var turn: float = float(e.job["turn"])
		var from: float = (chain[0] as Vector2 - e.job["spot"]).angle() + float(e.job["t"]) * 0.5 * turn
		var run := 0.0
		for i in range(1, chain.size()):
			run += gap(i - 1)
			var a := from - turn * run / 74.0
			var goal: Vector2 = (e.job["spot"] as Vector2) + Vector2(cos(a) * 82.0, sin(a) * 48.0)
			chain[i] = (chain[i] as Vector2).lerp(goal, 1.0 - exp(-9.0 * dt))
	for i in e.job["parts"].size():
		e.job["parts"][i]["pos"] = chain[i]


# тело утекает в нору вслед за головой
static func _sink(e, dt: float) -> void:
	var chain: Array = e.job["chain"]
	var hole: Vector2 = e.job["spot"]
	if e.job["step"] == "dive" and e.job["t"] > 0.42:
		var pull := 1050.0 * dt
		chain[0] = (chain[0] as Vector2).move_toward(hole, pull)
		for i in range(1, chain.size()):
			chain[i] = (chain[i] as Vector2).move_toward(chain[i - 1] if i > int(e.job["hid"]) else hole, pull)
		while int(e.job["hid"]) < chain.size() and (chain[int(e.job["hid"])] as Vector2).distance_to(hole) < 20.0:
			e.job["hid"] = int(e.job["hid"]) + 1
	for i in e.job["parts"].size():
		e.job["parts"][i]["pos"] = chain[i]


static func arm() -> float:
	var far := 0.0
	for i in range(TAIL + 1, LINKS + 1):
		far += gap(i - 1)
	return far


# ближайшее к точке место на змее: удар, что достал хвост, достал змея
static func near(e, at: Vector2) -> Vector2:
	var best: Vector2 = e.pos
	var d: float = e.pos.distance_to(at)
	e.job["scale"] = false
	for i in range(1, e.job["chain"].size()):
		var q: Vector2 = e.job["chain"][i]
		if q.distance_to(at) < d:
			d = q.distance_to(at)
			best = q
			e.job["scale"] = true
	return best


# на время удара вора змей «стоит» там, где до него достают
static func lend(g) -> void:
	for e in g.enemies:
		if e.job.has("chain") and not e.dead and not e.job["step"] in ["under", "burst"]:
			e.job["real"] = e.pos
			e.pos = near(e, g.hero.pos)


static func back(g) -> void:
	for e in g.enemies:
		if e.job.has("real"):
			e.pos = e.job["real"]
			e.job.erase("real")


static func _to(e, step: String) -> void:
	e.job["step"] = step
	e.job["t"] = 0.0
	e.job["hit"] = false


# уже горит весь: вторая фаза
static func form(e) -> bool:
	return e.job["called"] and not (e.job["step"] == "ignite" and float(e.job["t"]) < 0.75)


static func rage(e) -> bool:
	return e.hp * 2 < int(e.job["full"])


# ---------- ход ----------

static func think(g, e, dt: float) -> void:
	var j: Dictionary = e.job
	var h = g.hero
	var F = g.deep.Foes
	var mad := rage(e)
	e.kb = Vector2.ZERO
	e.stun = 0.0
	e.moving = true
	j["fresh"] = float(j["fresh"]) + dt
	_cool(g, e, dt)
	if j["step"] == "fall":
		_fall(g, e)
		return
	if j.has("rider"):
		if not (rides(g, e) and not h.dead):
			j.erase("rider")
			shrug(g, e)
		else:
			_buck(g, e, dt)
			_break(g, e.pos)
		follow(e, dt)
		return
	if h.dead or h.ride != null and h.ride.get("golem") == e and j["step"] != "squeeze":
		_swim(g, e, dt, e.pos + Vector2.from_angle(e.face + 0.5) * 200.0, 150.0, 2.0)
		follow(e, dt)
		return
	F._watch(g, j, dt)
	var to: Vector2 = h.pos - e.pos
	match j["step"]:
		"walk":
			# кружит: то ближе, то дальше, тело стелется рядом с вором
			var a: float = (-to).angle() + float(j["turn"]) * 0.75
			var goal: Vector2 = h.pos + Vector2.from_angle(a) * (215.0 + 45.0 * sin(j["fresh"] * 0.9))
			_swim(g, e, dt, goal, 290.0 if mad else 235.0, 4.2)
			if mad and not j["called"]:
				_ignite(g, e)
			elif j["t"] > (0.9 if mad else 1.5) and not j.get("blind", false):
				_pick(g, e, to)
		"ignite":
			_swim(g, e, dt, h.pos, 40.0, 1.5)
			if not j["hit"] and j["t"] > 0.75:
				j["hit"] = true
				_call(g, e)
			if j["t"] > IGNITE:
				_to(e, "walk")
		"spew":
			_swim(g, e, dt, h.pos + to.orthogonal() * float(j["turn"]) * 0.8, 75.0, 6.0)
			e.face = rotate_toward(e.face, to.angle(), 7.0 * dt)
			if not j["hit"] and j["t"] > SPEW * 0.6:
				j["hit"] = true
				_spew(g, e)
			if j["t"] > SPEW:
				j["left"] = int(j["left"]) - 1
				_to(e, "spew" if j["left"] > 0 else "walk")
		"stung":
			e.pos = g._slide(e.pos, -Vector2.from_angle(e.face) * 210.0 * (1.0 - j["t"] / STUNG) * dt, 13.0)
			if j["t"] > STUNG:
				_to(e, "spew" if int(j["left"]) > 0 else "walk")
		"dive":
			if j["t"] > DIVE or int(j["hid"]) > LINKS:
				j["hid"] = LINKS + 1
				_to(e, "under")
		"under":
			if j["t"] < LOCK:
				j["spot"] = (j["spot"] as Vector2).move_toward(F._mark(g, e), 390.0 * dt)
			e.pos = j["spot"]
			g.shake = maxf(g.shake, 0.12)
			if fmod(j["t"], 0.07) < dt:
				g.fx.puff(e.pos + Vector2(g.fx.r(-34, 34), g.fx.r(-18, 18)), Vector2(0, -30), 0.5, Color(g.fx._dusty(g, e.pos), 0.6), false)
				Blaze.add(e.pos + Vector2(randf_range(-30, 30), randf_range(-14, 14)), 4.0, Vector2.ZERO, 0.4, 0.4, 90.0)
			if j["t"] > UNDER:
				_burst(g, e)
		"burst":
			if j["t"] > 0.75:
				_to(e, "walk")
		"whirl":
			if j["t"] < 0.6:
				_swim(g, e, dt, h.pos, 40.0, 4.0)
				j["dir"] = Vector2.from_angle(e.face)
				g.fx.gather(mouth(e), dt, false)
			else:
				j["dir"] = (j["dir"] as Vector2).rotated(float(j["turn"]) * TAU * 1.15 / (WHIRL - 0.6) * dt)
				e.face = (j["dir"] as Vector2).angle()
				_jet(g, e, dt)
			if j["t"] > WHIRL:
				_to(e, "walk")
		"rain":
			_swim(g, e, dt, h.pos + to.orthogonal() * float(j["turn"]), 70.0, 3.0)
			_rain(g, e, dt)
			if j["t"] > 2.3:
				_to(e, "walk")
		"coil":
			# подбирается; куда метит, видно на полу, под конец уже не меняет
			_swim(g, e, dt, h.pos, 60.0, 7.0)
			if j["t"] < COIL - 0.2:
				j["dir"] = e.pos.direction_to(F._mark(g, e) if mad else h.pos)
			e.face = (j["dir"] as Vector2).angle()
			if j["t"] > COIL:
				_to(e, "lunge")
				g._sfx("claws", e.pos, 4.0)
				g._sfx("club", e.pos)
		"lunge":
			var d: Vector2 = j["dir"]
			e.pos = g._slide(e.pos, d * 760.0 * dt * (1.0 - 0.6 * smoothstep(0.55, 1.0, j["t"] / LUNGE)), 13.0)
			e.face = d.angle()
			var tip: Vector2 = e.pos + d * 84.0
			if Geometry2D.get_closest_point_to_segment(h.pos, e.pos, tip).distance_to(h.pos) < 40.0:
				F._bite(g, e, e.pos)
			if j["t"] > LUNGE:
				j["left"] = int(j["left"]) - 1
				if j["left"] > 0:
					_to(e, "coil")
					j["t"] = 0.16
				else:
					_to(e, "walk")
		"inhale":
			_swim(g, e, dt, h.pos, 80.0 if to.length() > 200.0 else 25.0, 5.0)
			g.fx.gather(mouth(e), dt, false)
			if j["t"] > INHALE:
				j["dir"] = Vector2.from_angle(e.face)
				_to(e, "breathe")
				g._sfx("blast", e.pos, -2.0)
		"breathe":
			_breathe(g, e, dt, to, mad)
		"spit":
			_swim(g, e, dt, h.pos + to.orthogonal() * float(j["turn"]), 90.0, 4.0)
			if not j["hit"] and j["t"] > 0.62:
				j["hit"] = true
				_throw(g, e, mad)
			if j["t"] > 1.05:
				_to(e, "walk")
		"whip":
			_swim(g, e, dt, h.pos + to.orthogonal() * float(j["turn"]), 70.0, 3.0)
			if j["t"] > WHIP:
				var c: Array = j["chain"]
				j["dir"] = (c[TAIL + 3] as Vector2 - c[TAIL]).normalized()
				_to(e, "sweep")
				g._sfx("whip_swing", c[TAIL], 3.0)
		"sweep":
			_swim(g, e, dt, h.pos + to.orthogonal() * float(j["turn"]), 60.0, 3.0)
			var c: Array = j["chain"]
			for i in range(TAIL + 1, c.size()):
				if (c[i] as Vector2).distance_to(h.pos) < 26.0:
					F._bite(g, e, c[i])
					break
			if fmod(j["t"], 0.07) < dt:
				g.fx.puff(c[c.size() - 1], Vector2(0, -20), 0.5, Color(g.fx._dusty(g, c[c.size() - 1]), 0.6), false)
			if j["t"] > SWEEP:
				j["left"] = int(j["left"]) - 1
				j["turn"] = -float(j["turn"])
				_to(e, "whip" if j["left"] > 0 else "walk")
				if j["step"] == "whip":
					j["t"] = 0.35
		"wrap":
			_wrap(g, e, dt)
		"squeeze":
			_squeeze(g, e, dt)
		_:
			_to(e, "walk")
	if j["step"] in ["lunge", "wrap"]:
		_break(g, e.pos)
	if j["step"] != "sweep":
		_rub(g, e, dt)
	follow(e, dt)


# скользит к цели змейкой. Впереди стена или столб — берёт в сторону, а не бьётся лбом
static func _swim(g, e, dt: float, goal: Vector2, speed: float, turn: float) -> void:
	var j: Dictionary = e.job
	var want: float = (goal - e.pos).angle() + sin(float(j["fresh"]) * 3.4) * 0.34
	for a: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, 2.3, -2.3, PI]:
		var q: Vector2 = e.pos + Vector2.from_angle(want + a * float(j["turn"])) * 74.0
		if not g._blocked(q, 26.0) and g._prop_pen(q, 20.0) <= 0.0:
			want += a * float(j["turn"])
			if absf(a) > 1.4 and j["step"] == "walk" and j["t"] > 0.3:
				j["turn"] = -float(j["turn"])      # упёрся в угол: дальше кружит в другую сторону
			break
	e.face = rotate_toward(e.face, want, turn * dt)
	var was: Vector2 = e.pos
	e.pos = g._slide(e.pos, Vector2.from_angle(e.face) * speed * dt, 13.0)
	if e.pos.distance_to(was) < speed * dt * 0.4:
		e.face = rotate_toward(e.face, want, 6.0 * dt)
		e.pos = g._slide(was, Vector2.from_angle(want) * speed * dt, 13.0)
		for k in 12:                     # зажат: куда-нибудь да пролезет
			if e.pos.distance_to(was) > speed * dt * 0.3:
				break
			var way := want + (k / 2 + 1) * 0.5 * (1.0 if k % 2 else -1.0)
			e.pos = g._slide(was, Vector2.from_angle(way) * speed * dt, 13.0)
			e.face = rotate_toward(e.face, way, 0.12)
	e.face = wrapf(e.face, -PI, PI)


# на бегу сносит колонны и ящики и даже не замечает
static func _break(g, at: Vector2) -> void:
	for p in g.props:
		if p["name"] in ["pillar", "crate"] and p["pos"].distance_to(at) < 44.0:
			p["cols"] = []
			p["gone"] = true
			p["los"] = false
			g.fx.pillar(g, p["pos"])
			g._sfx("crash", p["pos"], -5.0)
			g.shake = maxf(g.shake, 0.3)
	g.props = g.props.filter(func(p): return not (p["name"] in ["pillar", "crate"] and p.get("gone", false)))


# чем ударить: все приёмы по разу вперемешку, потом снова. Хвост только если вор у хвоста, кольцо только если вокруг просторно
static func _pick(g, e, to: Vector2) -> void:
	var j: Dictionary = e.job
	var mad := rage(e)
	var h = g.hero
	if j["bag"].is_empty():
		j["bag"] = (WILD if mad else ORDER).duplicate()
		j["bag"].shuffle()
	for what: String in j["bag"].duplicate():
		match what:
			"bite":
				if to.length() < 120.0 or to.length() > 460.0 or not g._los(e.pos, h.pos):
					continue
				j["left"] = 3 if mad else 2
				_to(e, "coil")
				g._sfx("dev_draw", e.pos)
			"blow":
				if to.length() > 380.0 or not g._los(e.pos, h.pos):
					continue
				_to(e, "inhale")
				g._sfx("jinn_draw", e.pos)
			"spit":
				_to(e, "spit")
				g._sfx("jinn_draw", e.pos)
			"whip":
				if (j["chain"][TAIL] as Vector2).distance_to(h.pos) > arm() * 0.95:
					continue
				_whip(g, e)
			"spew":
				if not g._los(e.pos, h.pos):
					continue
				j["left"] = 3
				_to(e, "spew")
				g._sfx("jinn_draw", e.pos)
			"dive":
				if e.pos.distance_to(h.pos) < 60.0:
					continue
				_to(e, "dive")
				j["spot"] = e.pos + Vector2.from_angle(e.face) * 52.0
				j["hid"] = 0
				g._sfx("roll", e.pos, 4.0)
				g._sfx("golem_stir", e.pos, 3.0)
			"whirl":
				_to(e, "whirl")
				g._sfx("jinn_draw", e.pos)
			"rain":
				_to(e, "rain")
				g._sfx("jinn_draw", e.pos)
			"wrap":
				if not _roomy(g, h.pos) or to.length() > 330.0:
					continue
				_to(e, "wrap")
				j["spot"] = h.pos
				j["from"] = e.pos
				j["aim"] = (-to).angle()
				j["wide"] = maxf(170.0, to.length())
				g._sfx("roll", e.pos, 4.0)
		j["bag"].erase(what)
		return
	j["t"] = 0.4
	if to.length() > 460.0:
		j["t"] = -0.6


static func _whip(g, e) -> void:
	e.job["left"] = 2 if rage(e) else 1
	_to(e, "whip")
	g._sfx("rustle", e.job["chain"][TAIL], 5.0)


static func _roomy(g, at: Vector2) -> bool:
	for k in 12:
		var q := at + Vector2.from_angle(k * TAU / 12.0) * 128.0
		if g._blocked(q, 16.0) or g._prop_pen(q, 13.0) > 0.0:
			return false
	return true


# ---------- огонь ----------

static func _breathe(g, e, dt: float, to: Vector2, mad: bool) -> void:
	var j: Dictionary = e.job
	var d := Vector2.from_angle(rotate_toward((j["dir"] as Vector2).angle(), to.angle(), (0.85 if mad else 0.68) * dt))
	j["dir"] = d
	e.face = d.angle()
	e.pos = g._slide(e.pos, d.orthogonal() * float(j["turn"]) * 55.0 * dt, 13.0)      # и тут не стоит: ползёт боком
	_jet(g, e, dt)
	if j["t"] > BLOW:
		_to(e, "walk")


# струя: клубы вылетают из пасти и летят до стены. Обжигают они сами (blaze.gd), поэтому края у огня нет
static func _jet(g, e, dt: float) -> void:
	var j: Dictionary = e.job
	var d: Vector2 = j["dir"]
	var m := mouth(e)
	var lip: Vector2 = j.get("lip", m)
	m = lip.lerp(m, minf(1.0, 14.0 * dt)) if lip.distance_to(m) < 160.0 else m      # морда повернулась на другой кадр, а струя не рвётся
	j["lip"] = m
	var at := Vector2(m.x, e.pos.y + d.y * 46.0)
	j["puffs"] = float(j.get("puffs", 0.0)) + dt * 150.0
	while j["puffs"] >= 1.0:
		j["puffs"] = float(j["puffs"]) - 1.0
		var b := Blaze.add(at + d * randf_range(0.0, 12.0), at.y - m.y, d.rotated(randf_range(-0.075, 0.075)) * JET * randf_range(0.8, 1.08), randf_range(0.55, 1.5), randf_range(0.7, 1.35), randf_range(8.0, 46.0), true)
		b.fall = 16.0
	if fmod(j["t"], 0.1) < dt:
		g.fx.embers(at + d * g.fx.r(60, 420), 2, EMBER, 110.0, 0.6, 60.0, d)
		g.shake = maxf(g.shake, 0.14)
	if fmod(j["t"], 0.32) < dt:
		g._sfx("fire_hit", e.pos, -3.0)


# комья летят дугой: куда упадут, видно на полу. Где упал, там ещё горит
static func _throw(g, e, mad: bool) -> void:
	g._sfx("jinn_cast", e.pos)
	g.fx.cast(mouth(e), false)
	var on: Vector2 = g.deep.Foes._mark(g, e)
	for k in (6 if mad else 4):
		var at := on + (Vector2.ZERO if k == 0 else Vector2.from_angle(k * 2.4 + e.face) * randf_range(80.0, 170.0))
		if not g._blocked(at, 6.0):
			g.deep.blasts.append({"pos": at, "t": maxf(0.0, 0.2 - 0.05 * k), "lump": true, "vel": Vector2(0, 1), "from": mouth(e)})


# ---------- вторая фаза ----------

static func _ignite(g, e) -> void:
	e.job["called"] = true
	e.job["burnt"] = 0.0
	e.job["bag"] = []
	_to(e, "ignite")
	g._sfx("roar", e.pos, 2.0)


# большой ком летит в вора прямо. Его можно отбить
static func _spew(g, e) -> void:
	var from: Vector2 = e.pos + Vector2.from_angle(e.face) * 60.0
	var way: Vector2 = from.direction_to(g.deep.Foes._mark(g, e) if int(e.job["left"]) == 2 else g.hero.pos)
	g.deep.fires.append({"pos": from, "vel": way * 345.0, "t": 8.0, "big": true})      # t больше пяти: другу по сети, что это большой ком
	g._sfx("jinn_cast", e.pos, 3.0)
	g._sfx("blast", e.pos, -6.0)
	for k in 7:
		Blaze.add(from, 60.0, way.rotated(randf_range(-0.8, 0.8)) * randf_range(60.0, 240.0), 0.5, 0.9, 40.0)


# удар любым оружием по летящему кому: обратно в морду
static func bat(g) -> void:
	var h = g.hero
	for f in g.deep.fires:
		if not f.get("big", false) or f.get("back", false):
			continue
		var to: Vector2 = f["pos"] - h.pos
		if to.length() > maxf(92.0, minf(120.0, float(g._weapon_def()["range"]) + 16.0)) or to.length() > 34.0 and absf(angle_difference(h.face, to.angle())) > 1.35:
			continue
		var goal: Vector2 = h.pos - (f["vel"] as Vector2)
		for e in g.enemies:
			if e.job.has("chain") and not e.dead:
				goal = e.pos
		f["back"] = true
		f["vel"] = h.pos.direction_to(goal) * 680.0
		f["t"] = 3.0
		f["hurt"] = 16 + 3 * mini(5, int(g._weapon_def()["dmg"]))
		h.inv_t = maxf(h.inv_t, 0.35)
		g._impact(0.09)
		g.shake = maxf(g.shake, 0.4)
		g.juice.star(f["pos"] + Vector2(0, -24), 54.0, Color("fff0a8"))
		g.juice.bump(f["vel"].normalized(), 8.0)
		g._sfx("clash", h.pos, 2.0)
		g._sfx("golem_pierce", h.pos)
		g._float("Отбил!", h.pos + Vector2(-32, -120), Color("ffe08a"))
		return


# летит обратно: догоняет морду. Зовёт deep.gd
static func returned(g, f: Dictionary, dt: float) -> void:
	for e in g.enemies:
		if not e.job.has("chain") or e.dead or e.job["step"] in ["fall", "under", "dive"]:
			continue
		var to: Vector2 = e.pos - f["pos"]
		f["vel"] = (f["vel"] as Vector2).slerp(to.normalized() * 680.0, minf(1.0, 9.0 * dt)) if to.length() > 1.0 else f["vel"]
		if to.length() < 52.0:
			f["t"] = 0.0
			var at := seat(e)
			Blaze.burst(e.pos + Vector2(0, -60), 22, 260.0, 1.5)
			g.juice.star(at, 60.0, Color("fff0a8"))
			g._impact(0.08)
			g.shake = maxf(g.shake, 0.6)
			g._flash(e.pos, 260.0, 1.0, 0.35, Color(1.0, 0.8, 0.4))
			g._sfx("blast", e.pos, 2.0)
			g._sfx("dev_hurt", e.pos, 3.0)
			e.hp -= int(f["hurt"])
			e.flash = 0.22
			g._float("-%d" % int(f["hurt"]), at + Vector2(-16, -60), Color("ffd0d0"))
			g.Weak.found(g, e, false)
			if e.hp <= 0:
				end(g, e)
			elif e.job["step"] != "burst":
				_to(e, "stung")
			return


static func _burst(g, e) -> void:
	var j: Dictionary = e.job
	_to(e, "burst")
	j["hid"] = 0
	j["out"] = 0
	e.face = (g.hero.pos - e.pos).angle()
	for i in j["chain"].size():
		j["chain"][i] = e.pos
	g._sfx("blast", e.pos, 4.0)
	g._sfx("roar", e.pos)
	g._sfx("golem_slam", e.pos)
	g.shake = 0.9
	g._impact(0.05)
	g.juice.bump(Vector2.UP, 10.0)
	Blaze.column(e.pos, 34)
	Blaze.burst(e.pos, 26, 300.0, 1.4)
	g.fx.stones(e.pos, 14, g.fx.ground(g, e.pos), 1.0, Vector2.ZERO, 5.0)
	g.fx.ring_dust(e.pos, 16, 260.0, g.fx._dusty(g, e.pos))
	g.fx.mark(g, "crater", e.pos, Color.WHITE, 40.0)
	g._flash(e.pos, 320.0, 1.1, 0.5, Color(1.0, 0.66, 0.34))
	if e.pos.distance_to(g.hero.pos) < BLAST:
		g.deep.Foes._bite(g, e, e.pos)
	for k in 6:
		burn(g, e.pos + Vector2.from_angle(k * TAU / 6.0 + 0.3) * 118.0, 2.4)


# плюёт вверх, и комья сыплются на весь зал
static func _rain(g, e, dt: float) -> void:
	var j: Dictionary = e.job
	if j["t"] > 0.5 and j["t"] < 1.3 and fmod(j["t"], 0.05) < dt:
		var m := mouth(e)
		Blaze.add(Vector2(m.x, e.pos.y), e.pos.y - m.y, Vector2(randf_range(-60, 60), 0), 0.8, 1.2, 620.0)
	if j["t"] > 0.8 and j["t"] < 2.2 and fmod(j["t"], 0.085) < dt:
		var on: Vector2 = g.deep.Foes._mark(g, e) if randf() < 0.3 else g.hero.pos + Vector2(randf_range(-520, 520), randf_range(-250, 250))
		if not g._blocked(on, 6.0):
			g.deep.blasts.append({"pos": on, "t": 0.0, "lump": true, "vel": Vector2(0, 1)})
	if j["t"] > 0.5 and not j["hit"]:
		j["hit"] = true
		g._sfx("jinn_cast", e.pos, 3.0)
		g._sfx("blast", e.pos)


static func burn(g, at: Vector2, t: float) -> void:
	if not g._blocked(at, 4.0) and g.deep.burns.size() < 70 and not g.deep.burns.any(func(b): return b["pos"].distance_to(at) < 30.0):
		g.deep.burns.append({"pos": at, "t": t, "full": t, "kin": randi() % 8})


# огонь на полу: зовёт deep.gd каждый кадр
static func burns(g, dt: float) -> void:
	var h = g.hero
	Blaze.update(g, dt)
	for b in g.deep.blasts:
		if b.get("lump", false) and fmod(float(b["t"]), 0.035) < dt:
			var at := lump(b, clampf(float(b["t"]) / g.deep.FUSE, 0.0, 1.0))
			Blaze.add(Vector2(at.x, b["pos"].y), b["pos"].y - at.y, Vector2(randf_range(-12, 12), 0), 0.4, 0.62, 24.0)
	for f in g.deep.fires:
		if f.get("big", false):
			if fmod(float(f["t"]), 0.03) < dt:
				Blaze.add(f["pos"] + Vector2(randf_range(-6, 6), randf_range(-4, 4)), 30.0, (f["vel"] as Vector2) * 0.12, 0.45, 0.95, 26.0)
			if f.get("back", false):
				returned(g, f, dt)
	for b in g.deep.burns:
		b["t"] -= dt
		if b["t"] > 0.25 and float(b["full"]) - float(b["t"]) > 0.3 and h.pos.distance_to(b["pos"]) < 27.0 and h.ride == null and not h.dead and not g._rolled_away() and h.inv_t <= 0.0 and not g.Suits.fireproof(g):
			g._hurt_hero(1, b["pos"])
			h.inv_t = maxf(h.inv_t, 0.9)
	g.deep.burns = g.deep.burns.filter(func(b): return b["t"] > 0.0)


# жар в чешуе остывает; с половины жизни змей роняет огонь за собой
static func _cool(g, e, dt: float) -> void:
	var j: Dictionary = e.job
	var was: float = j["burnt"]
	j["burnt"] = maxf(0.0, was - dt)
	if was > 0.0 and j["burnt"] <= 0.0:
		g.fx.smoke(e.pos + Vector2(0, -40), 5, Color(0.7, 0.7, 0.72, 0.6), 30.0, 60.0)
	j["heat"] = move_toward(float(j["heat"]), 1.0 if j["burnt"] > 0.0 or j["step"] in ["inhale", "breathe", "spit", "roar"] else (0.45 if rage(e) else 0.0), dt * 2.0)
	if form(e) and j["step"] != "fall":
		_ablaze(e, dt)
	if j["step"] != "fall" and form(e) and not j["step"] in ["ignite", "dive", "under", "burst"]:
		j["drip"] = float(j.get("drip", 0.0)) - dt
		if j["drip"] <= 0.0:
			j["drip"] = 0.42
			burn(g, j["chain"][LINKS - 1], 2.6)


# морда, рога и хребет горят: огонь срывается и тянется следом
static func _ablaze(e, dt: float) -> void:
	var j: Dictionary = e.job
	if j["step"] == "under" or j["step"] == "dive" and j["t"] > 0.5:
		return
	j["licks"] = float(j.get("licks", 0.0)) + dt * 62.0
	while j["licks"] >= 1.0:
		j["licks"] = float(j["licks"]) - 1.0
		var where := randf()
		var on: Vector2
		if where < 0.45:
			on = seat(e) + Vector2(randf_range(-30, 30), randf_range(-26, 12))
		elif where < 0.62:
			on = mouth(e) + Vector2(randf_range(-20, 20), randf_range(-26, 4))
		else:
			var i := randi_range(0, mini(LINKS, int(j["out"])))
			on = (j["chain"][i] as Vector2) + Vector2(randf_range(-8, 8), -GIRTH[girth(i)] * 1.75 * K * 1.2)
			if int(j["hid"]) > i:
				continue
		Blaze.add(Vector2(on.x, e.pos.y + 6.0), e.pos.y + 6.0 - on.y, Vector2(randf_range(-14, 14), 0), randf_range(0.35, 0.7), randf_range(0.34, 0.72), randf_range(60.0, 130.0))


static func _call(g, e) -> void:
	Blaze.burst(e.pos + Vector2(0, -70), 34, 380.0, 1.6)
	Blaze.column(e.pos, 26)
	for i in range(0, LINKS, 2):
		Blaze.add(e.job["chain"][i], 24.0, Vector2(randf_range(-40, 40), 0), 0.8, 1.3, 140.0)
	g._flash(e.pos, 460.0, 1.3, 0.7, Color(1.0, 0.7, 0.35))
	g._impact(0.1)
	g._float("Ш-ш-ш! Сгоришь, вор!", e.pos + Vector2(-100, -210), Color("ff9a6a"))
	g.fx.roar(g, e.pos)
	g._sfx("roar", e.pos, 0.0)
	g.shake = 0.8
	for r in g.deep.rooms:
		if r["kind"] == "boss":
			var crowd: Array = g.deep.Foes.CALLS["ajdaha"]
			for k in crowd.size():
				var at: Vector2 = g.hero.pos + Vector2.from_angle(k * TAU / 3.0 + 0.5) * 240.0
				if g._blocked(at, 16.0) or g._prop_pen(at, 14.0) > 0.0 or not g.lvl.los(g.hero.pos, at):
					at = e.pos
				g.fx.fall_in(g, at)
				r["foes"].append(g.deep.Foes.make(g, crowd[k], at, e.job["lv"]))


# ---------- тело ----------

# тело не пускает: через него только кувырком. Раскалённое жжёт
static func _rub(g, e, dt: float) -> void:
	var h = g.hero
	var j: Dictionary = e.job
	if h.dead or h.ride != null or g._rolled_away() or g.Leaps.lift(h) > 8.0 or j["step"] in ["under", "burst"]:
		return
	var c: Array = j["chain"]
	for i in range(maxi(1, int(j["hid"])), mini(c.size() - 2, int(j["out"]))):
		var off: Vector2 = h.pos - c[i]
		var wide: float = GIRTH[girth(i)] * 1.75 * K * 0.62 + 9.0
		if off.length() < wide:
			if (j["burnt"] > 0.0 or form(e)) and h.inv_t <= 0.0 and not g.Suits.fireproof(g):
				g._hurt_hero(1, c[i])
				g._float("Горячо!", h.pos + Vector2(-36, -100), Color("ff9a5a"))
				h.kb = off.normalized() * 300.0
			h.pos = g._slide(h.pos, (off.normalized() if off.length() > 0.5 else Vector2.DOWN) * minf(wide - off.length(), 420.0 * dt), 10.0)
			return


# ---------- кольцо и хватка ----------

static func _wrap(g, e, dt: float) -> void:
	var j: Dictionary = e.job
	var h = g.hero
	var u := clampf(j["t"] / WRAP, 0.0, 1.0)
	j["spot"] = (j["spot"] as Vector2).move_toward(h.pos, 55.0 * dt)
	var r := lerpf(float(j["wide"]), TIGHT, smoothstep(0.0, 0.85, u))
	j["aim"] = float(j["aim"]) + float(j["turn"]) * 640.0 / maxf(r, 60.0) * dt * 0.85
	var goal: Vector2 = (j["spot"] as Vector2) + Vector2.from_angle(float(j["aim"])) * r
	var way: Vector2 = goal - e.pos
	e.pos = g._slide(e.pos, way.limit_length(760.0 * dt), 13.0)
	e.face = rotate_toward(e.face, float(j["aim"]) + float(j["turn"]) * PI * 0.5, 12.0 * dt)
	e.face = wrapf(e.face, -PI, PI)
	if u >= 1.0:
		if h.pos.distance_to(j["spot"]) < TIGHT - 4.0 and not g._rolled_away() and g.Leaps.lift(h) < 8.0 and h.inv_t < 0.3:
			_grab(g, e)
		else:
			g._float("Ускользнул!", h.pos + Vector2(-44, -110), Color("9fe8c8"))
			_to(e, "walk")


static func _grab(g, e) -> void:
	var h = g.hero
	var j: Dictionary = e.job
	_to(e, "squeeze")
	if g.net.swapped or h.ride != null:      # друга по сети просто кусает: хватка живёт в игре того, кого держат
		g.deep.Foes._bite(g, e, e.pos)
		_to(e, "walk")
		return
	g._leave_everything()
	h.kb = Vector2.ZERO
	h.breath = 1.0
	h.ride = {"golem": e, "step": "caught", "t": 0.0, "from": h.pos, "slip": 0.0, "lean": 0.0, "side": 0.0, "phase": "lull", "pt": 0.0, "n": 0, "last": 0.0, "need": 0, "left": 3.0, "gait": 0.0, "grip": 0.0, "torch": h.torch == 2, "act": "none", "at": 0.0, "goal": 0.0}
	j["spot"] = h.pos
	g._sfx("choke", h.pos)
	g._sfx("body", h.pos, 0.0)
	g.shake = maxf(g.shake, 0.4)
	g._say("Вырывайся! Жми A и D по очереди.", 3.0)


static func _squeeze(g, e, dt: float) -> void:
	var j: Dictionary = e.job
	var h = g.hero
	if h.ride == null or h.ride.get("golem") != e:
		_to(e, "walk")
		return
	# ходит кольцом, тело обвивает вора
	# голова нависла сбоку и шипит вору в лицо
	var side: float = -1.0 if cos(float(j["aim"])) < 0.0 else 1.0
	e.pos = e.pos.lerp((j["spot"] as Vector2) + Vector2(side * (140.0 + 8.0 * sin(j["t"] * 5.0)), -34.0), 1.0 - exp(-8.0 * dt))
	e.face = rotate_toward(e.face, 0.0 if side < 0.0 else PI, 8.0 * dt)
	e.face = wrapf(e.face, -PI, PI)


# вор в кольце: A и D по очереди
static func _struggle(g, r: Dictionary, e, dt: float) -> void:
	var h = g.hero
	h.pos = h.pos.lerp(e.job["spot"], 1.0 - exp(-12.0 * dt))
	r["pt"] += dt
	var press := signf(g.inp["move"].x)
	r["grip"] = press
	if press != 0.0 and press != float(r["last"]):
		r["last"] = press
		r["slip"] = float(r["slip"]) + 1.0 / NEED
		h.face = 0.0 if press > 0.0 else PI
		g._sfx("roll", h.pos, -4.0)
		g.juice.dust(h.pos, 2)
	r["slip"] = maxf(0.0, float(r["slip"]) - 0.10 * dt)
	r["lean"] = move_toward(float(r["lean"]), press, dt * 9.0)
	if r["slip"] >= 1.0:
		_loose(g, e)
		g._float("Вырвался!", h.pos + Vector2(-44, -120), Color("9fe8c8"))
		return
	if r["pt"] > CRUSH:
		r["pt"] = 0.0
		r["left"] = float(r["left"]) - 1.0
		h.ride = null
		h.inv_t = 0.0
		g._hurt_hero(1, h.pos)
		h.kb = Vector2.ZERO
		g._sfx("choke", h.pos)
		g.shake = maxf(g.shake, 0.4)
		if h.dead:
			_to(e, "walk")
			return
		h.ride = r
		if r["left"] <= 0.0:
			_loose(g, e)


# кольцо разжалось: вор вылетает кувырком через тело
static func _loose(g, e) -> void:
	_to(e, "walk")
	e.job["t"] = -0.5
	g.GolemRide._off(g, g.GolemRide._open_side(g, g.hero.pos), true)
	g.hero.inv_t = maxf(g.hero.inv_t, 0.9)


# ---------- верхом ----------

static func rides(g, e) -> bool:
	return g.hero.ride != null and g.hero.ride.get("golem") == e and g.hero.ride["step"] != "caught"


# тело ползёт рядом, чешуя холодная — можно запрыгнуть
static func step_on(g):
	var h = g.hero
	if h.ride != null or h.dead or h.carry != null or g.hero_drag != null or h.steal != null or h.atk_t > 0.0 or h.roll_t > 0.0 or g.lvl.key != "deep":
		return null
	for e in g.enemies:
		if ready(e) and near(e, h.pos).distance_to(h.pos) < GRAB and link(e, h.pos) < LINKS - 3:
			return e
	return null


static func ready(e) -> bool:
	return e.job.has("chain") and not e.dead and not e.job.has("rider") and not rage(e) and not e.job["called"] and float(e.job["burnt"]) <= 0.0 and e.job["step"] in ["walk", "coil", "lunge", "inhale", "breathe", "spit"]


static func link(e, at: Vector2) -> int:
	var best := 1
	for i in range(1, LINKS + 1):
		if (e.job["chain"][i] as Vector2).distance_to(at) < (e.job["chain"][best] as Vector2).distance_to(at):
			best = i
	return best


static func mount(g, e) -> void:
	var h = g.hero
	var from: Vector2 = h.pos
	g._leave_everything()
	h.breath = 1.0
	h.kb = Vector2.ZERO
	h.ride = {"golem": e, "step": "mount", "t": 0.0, "from": from, "slip": 0.0, "lean": 0.0, "side": 0.0, "phase": "lull", "pt": 0.0, "n": 0, "last": 0.0,
		"need": 0, "left": TIME, "gait": float(link(e, from)), "grip": 0.0, "torch": h.torch == 2, "act": "none", "at": 0.0, "goal": 0.0}
	if h.torch == 2:
		h.torch = 1
	h.inv_t = maxf(h.inv_t, HOP + 0.3)
	e.job["rider"] = true
	_to(e, "ridden")
	g._sfx("leap", from)
	g.juice.dust(from, 5, from.direction_to(e.pos), 1.0, g._dust_col(from))


# где стоит вор на куске тела, на экране
static func deck(e, u: float) -> Vector2:
	var c: Array = e.job["chain"]
	var i := clampi(int(u), 0, LINKS - 1)
	var at: Vector2 = (c[i] as Vector2).lerp(c[i + 1], clampf(u - i, 0.0, 1.0))
	return at + Vector2(0, -GIRTH[girth(i)] * 1.75 * K * 1.45)


static func ride(g, dt: float) -> void:
	var h = g.hero
	var r: Dictionary = h.ride
	var e = r["golem"]
	h.kb = Vector2.ZERO
	h.moving = false
	h.sneaking = false
	h.crowd = false
	h.step_dir = Vector2.ZERO
	r["t"] += dt
	if r["step"] == "caught":
		if e.dead or e.job["step"] != "squeeze":
			_loose(g, e)
		else:
			_struggle(g, r, e, dt)
		return
	if e.dead or not e.job.has("rider"):
		g.GolemRide._off(g, Vector2.from_angle(h.face), false)
		return
	match r["step"]:
		"mount":
			var k := clampf(r["t"] / HOP, 0.0, 1.0)
			h.pos = (r["from"] as Vector2).lerp(e.job["chain"][int(r["gait"])], k)
			if k >= 1.0:
				g.GolemRide._to(r, "run")
				g._sfx("land", h.pos, -6.0)
		"run":
			var i := clampi(int(r["gait"]), 1, LINKS)
			r["gait"] = float(r["gait"]) - dt * 11.0
			h.pos = e.job["chain"][i]
			h.face = (e.job["chain"][i - 1] as Vector2 - e.job["chain"][i]).angle()
			if g.inp["roll"] and r["t"] > 0.2:
				_jump(g, e)
				return
			if r["gait"] <= 0.3:
				r["gait"] = 0.0
				r["left"] = TIME
				g.GolemRide._to(r, "hold")
				r["phase"] = "lull"
				r["pt"] = 0.0
				g._sfx("golem_climb", e.pos)
				g._say("Бей в загривок (ЛКМ)! Мотает — жми A или D против рывка.", 3.5)
		"hold", "stab":
			r["left"] = float(r["left"]) - dt
			g.GolemRide._hold(g, r, e, dt)
			if h.ride == null:
				return
			if r["left"] <= 0.0 or rage(e) and r["step"] == "hold" or int(r["need"]) >= STABS and r["step"] == "hold":
				g._float("Скинул!", e.pos + Vector2(-34, -210), Color("ff9a8a"))
				g._sfx("golem_heave", e.pos)
				g.shake = maxf(g.shake, 0.4)
				shrug(g, e)
				g.GolemRide._off(g, g.GolemRide._open_side(g, e.pos), true)
				h.inv_t = maxf(h.inv_t, 1.0)
				return
			h.pos = e.pos
			h.face = e.face


static func _jump(g, e) -> void:
	var way: Vector2 = g.inp["move"]
	e.job.erase("rider")
	_to(e, "walk")
	g.GolemRide._off(g, way if way.length() > 0.1 else Vector2.DOWN, false)


# мечется: летит по залу, шея ходит ходуном
static func _buck(g, e, dt: float) -> void:
	var j: Dictionary = e.job
	var up: bool = g.hero.ride["step"] in ["hold", "stab"]
	if up:
		j["lean"] = g.hero.ride["lean"]
	else:
		j["lean"] = 0.35 * sin(float(j["fresh"]) * 9.0)
	# носится из конца в конец зала, а не вьётся клубком
	var goal: Vector2 = j.get("to", Vector2.INF)
	if not goal.is_finite() or e.pos.distance_to(goal) < 130.0 or fmod(j["t"], 2.2) < dt:
		var best := -1.0
		for k in 10:
			var at: Vector2 = e.pos + Vector2.from_angle(randf() * TAU) * randf_range(280.0, 620.0)
			if g._blocked(at, 60.0) or not g.lvl.los(e.pos, at):
				continue
			var fit: float = at.distance_to(e.pos) * (0.6 + 0.4 * cos(angle_difference(e.face, (at - e.pos).angle())))
			if fit > best:
				best = fit
				goal = at
		j["to"] = goal if goal.is_finite() else e.pos + Vector2.from_angle(e.face + 1.0) * 200.0
	_swim(g, e, dt, j["to"], 330.0 if up else 210.0, 4.5)
	if up and fmod(j["t"], 0.5) < dt:
		g.fx.ring_dust(e.pos, 4, 90.0, g.fx._dusty(g, e.pos))


# скинул вора: чешуя раскалилась
static func shrug(g, e) -> void:
	var j: Dictionary = e.job
	j.erase("rider")
	if j["step"] == "fall" or e.dead:
		return
	j["burnt"] = BURNT
	j["bag"] = []
	_to(e, "walk")
	g._sfx("fire_hit", e.pos, 3.0)
	for i in range(0, LINKS, 3):
		g.fx.embers(j["chain"][i] + Vector2(0, -20), 4, EMBER, 120.0, 0.7, 60.0)


# клинок в загривок: любым оружием
static func pierce(g, r: Dictionary, e) -> void:
	var w: Dictionary = g.GolemRide.blade(g)
	var dmg := 10 + 3 * mini(5, int(g._weapon_def()["dmg"])) if not w["own"] else 14
	var at := seat(e)
	g._impact(0.07)
	g.shake = maxf(g.shake, 0.45)
	g.juice.bump(Vector2.DOWN, 6.0)
	g.fx.embers(at, 16, EMBER, 220.0, 0.7, 70.0)
	g.juice.star(at + Vector2(0, -4), 32.0, Color("ffd890"))
	g._sfx("hit_blunt" if w["blunt"] else "golem_pierce", e.pos)
	g._sfx("dev_hurt", e.pos)
	e.hp -= dmg
	e.flash = 0.18
	r["need"] = int(r["need"]) + 1
	g._float("-%d" % dmg, at + Vector2(-14, -70), Color("ffd0d0"))
	g.Weak.found(g, e, false)
	g.GolemRide._angry(r)
	if e.hp <= 0:
		e.job.erase("rider")
		g.GolemRide._off(g, g.GolemRide._open_side(g, e.pos), true)
		end(g, e)


# ---------- удары и конец ----------

# бьют с пола: чешуя держит. После нескольких ударов подряд отвечает хвостом
static func ward(g, e) -> bool:
	var j: Dictionary = e.job
	if j["step"] in ["fall", "ignite", "under", "burst"] or j["step"] == "dive" and j["t"] > 0.4:
		return true
	if not g.net.there and j["step"] == "walk" and g.time > float(j.get("slip_at", 0.0)):
		j["took"] = int(j.get("took", 0)) + 1
		if j["took"] >= 4:
			j["took"] = 0
			j["slip_at"] = g.time + 3.0
			_whip(g, e)
	return false


static func end(g, e) -> void:
	if e.job["step"] == "fall":
		return
	e.hp = 1
	e.job.erase("rider")
	if g.hero.ride != null and g.hero.ride.get("golem") == e:
		g.GolemRide._off(g, g.GolemRide._open_side(g, g.hero.pos), true)
	_to(e, "fall")
	g.deep.burns = []
	g._sfx("roar", e.pos, 2.0)
	g._impact(0.12)
	g.shake = 0.7


# огонь гаснет от хвоста к голове, голова падает последней
static func _fall(g, e) -> void:
	var j: Dictionary = e.job
	var gone := int((float(j["t"]) - 0.5) / 1.3 * LINKS)
	while int(j.get("gone", 0)) < gone and int(j.get("gone", 0)) <= LINKS:
		var at: Vector2 = j["chain"][LINKS - int(j.get("gone", 0))]
		j["gone"] = int(j.get("gone", 0)) + 1
		g.fx.embers(at + Vector2(0, -14), 5, EMBER, 130.0, 0.8, 70.0)
		g.fx.smoke(at + Vector2(0, -10), 1, Color(0.3, 0.28, 0.3, 0.7), 8.0, 50.0)
		if int(j["gone"]) % 4 == 0:
			g._sfx("fire_hit", at, -4.0)
	if j["t"] > 2.0:
		clear(g, e)
		g.deep.Foes.crumble(g, e)


# кукла друга по сети: голова едет по его словам, тело и огонь мои
static func puppet(g, e, dt: float) -> void:
	var j: Dictionary = e.job
	j["fresh"] = float(j["fresh"]) + dt
	_cool(g, e, dt)
	if j["step"] == "fall":
		_fall(g, e)
		return
	if j["step"] == "breathe" or j["step"] == "whirl" and j["t"] > 0.6:
		_jet(g, e, dt)
	if j["step"] == "under":
		j["out"] = 0
		j["hid"] = LINKS + 1
	elif j["step"] == "burst" and int(j["hid"]) > 0:      # у друга голова уже наверху
		j["hid"] = 0
		for i in j["chain"].size():
			j["chain"][i] = e.pos
		Blaze.column(e.pos, 34)
		Blaze.burst(e.pos, 26, 300.0, 1.4)
	follow(e, dt)


# ---------- камера ----------

# верхом и в кольце камера ближе: вор маленький, а видеть его надо
static func close(g) -> Array:
	if g.hero.ride == null:
		for e in g.enemies:
			if e.job.has("chain") and not e.dead and e.job["step"] == "ignite" and e.job["t"] < 1.6 and e.pos.distance_to(g.hero.pos) < 700.0:
				return [e.pos + Vector2(0, -90), 1.45]
		return []
	var r: Dictionary = g.hero.ride
	if not r.has("golem") or not r["golem"].job.has("chain") or r["golem"].dead:
		return []
	if r["step"] == "caught":
		return [g.hero.pos + Vector2(0, -50), 1.5]
	return [r["golem"].pos + Vector2(0, -130), 1.35] if r["step"] in ["hold", "stab"] else [g.hero.pos + Vector2(0, -40), 1.3]


static func eye(g, at: Vector2) -> Vector2:
	if g.hero.ride == null:
		for e in g.enemies:
			if e.job.has("chain") and not e.dead and e.pos.distance_to(at) < 700.0:
				if e.job["step"] == "ignite" and e.job["t"] < 1.6:      # вспыхнул: морда целиком в кадре
					return at.lerp(e.pos + Vector2(0, -120), 0.85)
				return at + (e.pos + Vector2(0, -50) - at).limit_length(420.0) * 0.32
	elif not close(g).is_empty() and g.hero.ride != null and g.hero.ride["step"] in ["hold", "stab"]:
		return at + Vector2(0, -90)
	return at


# ---------- где что на картинке ----------

# [движение, кадр, крутить ли]
static func pose(e) -> Array:
	var j: Dictionary = e.job
	var t: float = j["t"]
	match j["step"]:
		"ignite": return ["roar", int(minf(1.0, t / 0.9) * 8.0) if t < 1.5 else 8 + int((t - 1.5) / 0.4 * 3.9), false]
		"spew": return ["spit", 3 + int(t / SPEW * 8.9), false]
		"stung": return ["roar", 6 + int(t * 14.0) % 3, false]
		"dive": return ["dive", int(t / 0.5 * 7.9), false]
		"burst": return ["burst", int(t / 0.35 * 7.9) if t < 0.35 else 6 + int(t * 14.0) % 2, false]
		"whirl": return ["spit", int(t / 0.6 * 5.5), false] if t < 0.6 else ["blow", int(t * 16.0), true]
		"rain": return ["spit", mini(5, int(t / 0.4 * 5.5)) if t < 1.9 else 5 + int((t - 1.9) / 0.4 * 6.0), false]
		"coil": return ["coil", int(t / COIL * 7.9), false]
		"lunge": return ["lunge", int(t / LUNGE * 9.9), false]
		"inhale": return ["spit", int(t / INHALE * 5.5), false]
		"breathe": return ["blow", int(t * 16.0), true]
		"spit": return ["spit", int(t / 1.05 * 11.9), false]
		"wrap": return ["crawl", int(t * 18.0), true]
		"squeeze": return ["coil", 5 + int(t * 8.0) % 3, false]
		"ridden": return ["buck", clampi(roundi((float(j.get("lean", 0.0)) * (-1.0 if Pix.Thief.facing(Vector2.from_angle(e.face))[1] else 1.0) + 1.0) * 5.0), 0, 10), false]
		"fall": return ["fall", int(t / 1.4 * 13.9), false]
	return ["crawl", int(float(j["fresh"]) * 11.0), true]


static func _spot(e, k: int) -> Vector2:
	var p := pose(e)
	var side: Array = Pix.Thief.facing(Vector2.from_angle(e.face))
	var row: Array = Spots.AT[p[0]][side[0]]
	var q: Array = row[posmod(p[1], row.size()) if p[2] else clampi(p[1], 0, row.size() - 1)]
	var size: Array = Mob.SIZE["ajdaha"]
	return e.pos + Vector2((float(q[k]) - size[0] * 0.5) * (-K if side[1] else K), (float(q[k + 1]) - (size[1] - size[2] + 4)) * K)


static func seat(e) -> Vector2: return _spot(e, 0)
static func mouth(e) -> Vector2: return _spot(e, 2)


# ---------- рисование ----------

static func _tint(g, e) -> Color:
	if e.flash > 0.0:
		return Color(1.7, 1.5, 1.5)
	if e.job["step"] == "fall":
		return Color.WHITE.lerp(Color(0.42, 0.40, 0.46), clampf(float(e.job["t"]) / 1.2, 0.0, 1.0))
	var hot: float = 0.10 * sin(g.time * 9.0)
	if e.job["burnt"] > 0.0:
		return Color.WHITE.lerp(Color(1.75 + hot, 0.72, 0.45), clampf(float(e.job["burnt"]) / 1.5, 0.0, 1.0))
	if form(e):
		return Color(1.10 + hot, 1.02 + hot * 0.6, 0.98)
	return Color.WHITE


static func _draw_part(g, c: CanvasItem, e, p: Dictionary) -> void:
	var i: int = p["seg"]
	var chain: Array = e.job["chain"]
	var at: Vector2 = chain[i]
	var fore: Vector2 = chain[i - 1] if i > 0 else root(e) + Vector2.from_angle(e.face) * 20.0
	var aft: Vector2 = chain[mini(i + 1, chain.size() - 1)]
	var d := fore - aft
	var tail: bool = i == chain.size() - 1
	var t: Texture2D = Mob.strip("ajseg2" if form(e) else "ajseg", "tip" if tail else "b%d" % girth(i))
	if t == null:
		return
	# в полосе поворот считается от «лицом к нам» против часовой, как у людей
	var row := posmod(int(round((PI / 2.0 - d.angle()) / (TAU / 16.0))), 16)
	var wide: float = (6.0 if tail else GIRTH[girth(i)]) * 1.75 * K
	Pix.shadow(c, at + Vector2(0, -2), wide * 1.05, 0.38)
	if i < int(e.job["hid"]) or i > int(e.job["out"]):
		return
	if e.job["step"] == "fall" and i > LINKS - int(e.job.get("gone", 0)):
		return
	if e.job["step"] == "squeeze":      # кольца ложатся друг на друга, у головы выше
		at.y -= 24.0 * clampf(1.6 - i / 10.0, 0.0, 1.0) * clampf(0.5 - (at.y - (e.job["spot"] as Vector2).y) / 90.0, 0.0, 1.0)
	var tint := _tint(g, e)
	var r := Rect2((at - Vector2(SEG.x * 0.5, SEG.y - FOOT + 4.0) * K).round(), SEG * K)
	c.draw_texture_rect_region(t, r, Rect2(Vector2(0 if tail else (i % 2) * SEG.x, row * SEG.y), SEG), tint)
	if ready(e) and g.hero.ride == null and i < LINKS - 3 and near(e, g.hero.pos).distance_to(g.hero.pos) < 150.0:
		var beat := 0.5 + 0.5 * sin(g.time * 8.0 - i * 0.7)      # по спине бегут золотые искры: сюда можно запрыгнуть
		c.draw_rect(Rect2((at + Vector2(-3, -wide * 1.55)).round(), Vector2(6, 6)), Color(1.0, 0.86, 0.42, beat))
	var h = g.hero
	if rides(g, e) and h.ride["step"] in ["mount", "run"] and clampi(int(h.ride["gait"]), 1, LINKS) == i:
		_rider(g, h.ride, e)


static func draw(g, e, act := "", n := 0, loop := true) -> void:
	var c: CanvasItem = g.world
	if act == "":
		var p := pose(e)
		act = p[0]
		n = p[1]
		loop = p[2]
	var up: bool = rides(g, e) and g.hero.ride["step"] in ["hold", "stab"]
	var fore: bool = sin(e.face) < -0.3
	if e.job["step"] in ["dive", "under"] or int(e.job["out"]) < LINKS:
		_hole(g, c, e)
	if e.job["step"] == "under" or e.job["step"] == "dive" and float(e.job["t"]) > 0.55:
		return
	Pix.shadow(c, e.pos + Vector2(0, -2), 40.0, 0.4)
	if up and not fore:
		_rider(g, g.hero.ride, e)                  # морда к нам: вор за рогами
	Mob.draw(c, "ajdaha2" if form(e) else "ajdaha", act, n, e.pos, Vector2.from_angle(e.face), _tint(g, e), loop)
	if up and fore:
		_rider(g, g.hero.ride, e)


# нора: выжженная дыра в полу, края светятся
static func _hole(g, c: CanvasItem, e) -> void:
	var at: Vector2 = e.job["spot"]
	if e.job["step"] == "under":
		return
	c.draw_set_transform(at, 0.0, Vector2(1.0, 0.56))
	var beat := 1.0 + 0.05 * sin(g.time * 21.0)
	c.draw_circle(Vector2.ZERO, 47.0 * beat, Color(0.42, 0.10, 0.07))
	c.draw_circle(Vector2.ZERO, 42.0 * beat, EMBER)
	c.draw_circle(Vector2.ZERO, 36.0, Color(0.66, 0.16, 0.08))
	c.draw_circle(Vector2(0, 4), 30.0, Color(0.10, 0.03, 0.05))
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _rider(g, r: Dictionary, e) -> void:
	var h = g.hero
	var style: String = g._hero_style()
	if r["step"] == "mount":
		var k := clampf(r["t"] / HOP, 0.0, 1.0)
		g._spr_rig(style, (e.pos - h.pos).angle(), "mount", int(k * 8.9), (r["from"] as Vector2).lerp(deck(e, r["gait"]), k) + Vector2(0, -30.0 * sin(PI * k)))
	elif r["step"] == "run":
		g._spr_rig(style, h.face, "stride", int(float(r["t"]) * 17.0), deck(e, r["gait"]))
	else:
		var f: int = clampi(roundi((clampf(float(r["slip"]) * 1.2 + float(r["lean"]) * 0.35, -1.0, 1.0) * (-1.0 if cos(e.face) < 0.0 else 1.0) + 1.0) * 5.0), 0, 10)
		var p := ["", 0, "plunge", mini(10, int(float(r["t"]) / g.GolemRide.STAB * 11.0))] if r["step"] == "stab" else ["", 0, "cling", f]
		g.GolemRide._thief(g, r, p, seat(e) + Vector2(roundf(float(r["slip"]) * 15.0), 3.0))


# вор в кольце: рисуется на своём месте между кусками тела
static func draw_caught(g) -> bool:
	var h = g.hero
	if h.ride == null or h.ride.get("step", "") != "caught" or h.dead:
		return false
	var r: Dictionary = h.ride
	Pix.shadow(g.world, h.pos, 18.0, 0.4)
	g._spr_rig(g._hero_style(), 0.0 if float(r["last"]) >= 0.0 else PI, "cling", clampi(roundi((float(r["lean"]) * (1.0 if float(r["last"]) >= 0.0 else -1.0) + 1.0) * 5.0), 0, 10), h.pos + Vector2(roundf(float(r["lean"]) * 5.0), -38.0 + roundf(sin(g.time * 30.0))), Color(1.5, 0.9, 0.9) if float(r["pt"]) < 0.15 and r["t"] > 0.4 else Color.WHITE)
	return true


# на полу: куда бросится, где пройдёт хвост, где сомкнётся кольцо
static func low(g, e) -> void:
	var c: CanvasItem = g.world
	var j: Dictionary = e.job
	var red := Color(1.0, 0.22, 0.12, 0.42)
	var rim := Color("ff8a5a")
	match j["step"]:
		"coil":
			var d: Vector2 = j["dir"]
			var n := d.orthogonal() * 34.0
			var far: Vector2 = e.pos + d * 400.0 * clampf(j["t"] / 0.4, 0.2, 1.0)
			c.draw_colored_polygon(PackedVector2Array([e.pos + n, e.pos - n, far - n, far + n]), red)
			c.draw_line(e.pos + n, far + n, rim, 4.0)
			c.draw_line(e.pos - n, far - n, rim, 4.0)
		"whip", "sweep":
			var at: Vector2 = j["chain"][TAIL]
			var r := arm() + 14.0
			c.draw_circle(at, r, Color(1.0, 0.24, 0.14, 0.20))
			if j["step"] == "whip":
				c.draw_circle(at, r * clampf(j["t"] / WHIP, 0.0, 1.0), Color(1.0, 0.22, 0.12, 0.26))
			c.draw_arc(at, r, 0.0, TAU, 48, rim, 4.0)
		"under":
			var at: Vector2 = j["spot"]
			var u := clampf(float(j["t"]) / UNDER, 0.0, 1.0)
			var sure: bool = float(j["t"]) > LOCK
			c.draw_circle(at, BLAST, Color(1.0, 0.24, 0.14, 0.30 if sure else 0.16))
			c.draw_circle(at, BLAST * u, Color(1.0, 0.30, 0.12, 0.40))
			c.draw_arc(at, BLAST, 0.0, TAU, 40, rim if sure else Color(rim, 0.5), 4.0)
			for k in 7:                    # пол трескается и светится
				var a := k * TAU / 7.0 + 0.4
				var q := at + Vector2.from_angle(a) * 18.0
				var w := at + Vector2.from_angle(a + 0.25) * BLAST * 0.5 * u
				c.draw_polyline(PackedVector2Array([at, q, w, at + Vector2.from_angle(a) * BLAST * 0.9 * u]), EMBER, 3.0 + 2.0 * u)
		"wrap":
			var at: Vector2 = j["spot"]
			var u := clampf(j["t"] / WRAP, 0.0, 1.0)
			c.draw_arc(at, lerpf(float(j["wide"]), TIGHT, u), 0.0, TAU, 48, Color(1.0, 0.54, 0.35, 0.8), 4.0)
			c.draw_circle(at, TIGHT, Color(1.0, 0.24, 0.14, 0.16 + 0.24 * u))


# огонь на полу под ногами
static func draw_burns(g, c: CanvasItem) -> void:
	for b in g.deep.burns:
		var u: float = clampf(float(b["t"]) / 0.6, 0.0, 1.0) * clampf((float(b["full"]) - float(b["t"])) / 0.25, 0.0, 1.0)
		c.draw_set_transform(b["pos"], 0.0, Vector2(1.0, 0.62))
		c.draw_circle(Vector2.ZERO, 40.0 * u, Color(1.0, 0.30, 0.08, 0.13))
		c.draw_circle(Vector2.ZERO, 30.0 * u, Color(1.0, 0.36, 0.10, 0.22))
		c.draw_circle(Vector2.ZERO, 19.0 * u, Color(1.0, 0.62, 0.2, 0.34))
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# поверх темноты: струя, комья в воздухе, языки огня, подсказка в кольце
static func draw_high(g, c: CanvasItem) -> void:
	for b in g.deep.burns:
		if float(b["t"]) > 0.2:
			var u: float = clampf(float(b["t"]) / 0.7, 0.45, 1.0) * clampf((float(b["full"]) - float(b["t"])) / 0.25, 0.4, 1.0)
			Blaze.tongue(g, c, b["pos"] + Vector2(-13, -4), int(b["kin"]) + 1, 0.62 * u)
			Blaze.tongue(g, c, b["pos"] + Vector2(12, -1), int(b["kin"]) + 2, 0.7 * u)
			Blaze.tongue(g, c, b["pos"] + Vector2(0, 7), int(b["kin"]), 0.92 * u)
	for b in g.deep.blasts:
		if b.get("lump", false):
			var u: float = clampf(float(b["t"]) / g.deep.FUSE, 0.0, 1.0)
			Blaze.ball(g, c, lump(b, u), 1.05, b["pos"].x)
	for f in g.deep.fires:
		if f.get("big", false):
			var at: Vector2 = f["pos"] + Vector2(0, -30)
			var near: float = g.hero.pos.distance_to(f["pos"])
			Blaze.ball(g, c, at, 1.75, f["pos"].x * 0.02)
			if not f.get("back", false) and near < 150.0:      # пора бить: кольцо сжимается
				c.draw_arc(at, 34.0 + maxf(0.0, near - 92.0) * 0.8, 0.0, TAU, 32, Color("ffe9a0") if near < 100.0 else Color(1.0, 0.91, 0.63, 0.5), 4.0)
	Blaze.draw(g, c)
	var h = g.hero
	if h.ride != null and h.ride.get("step", "") == "caught" and g.mode == "play":
		var at: Vector2 = h.pos + Vector2(0, -172)
		var want: float = -float(h.ride["last"]) if h.ride["last"] != 0.0 else -1.0
		for s: float in [-1.0, 1.0]:
			var on: bool = s == want
			g.GolemRide._key(c, at + Vector2(s * 34.0, 3.0 * sin(g.time * 16.0) if on else 0.0), "D" if s > 0.0 else "A", Color("ffe08a") if on else Color("6a5a58"), not on)
		var box := Rect2(at + Vector2(-52, 24), Vector2(104, 10))
		c.draw_rect(box.grow(3.0), Color(0.08, 0.05, 0.07, 0.9))
		c.draw_rect(Rect2(box.position, Vector2(box.size.x * clampf(float(h.ride["slip"]), 0.0, 1.0), box.size.y)), Color("8ff0c8"))
	elif h.ride != null and h.ride.has("golem") and h.ride["golem"].job.has("chain") and h.ride["step"] in ["hold", "stab"] and g.mode == "play":
		# сколько ещё удержится
		var at: Vector2 = seat(h.ride["golem"]) + Vector2(-40, -150)
		c.draw_rect(Rect2(at, Vector2(80, 8)).grow(3.0), Color(0.08, 0.05, 0.07, 0.9))
		c.draw_rect(Rect2(at, Vector2(80.0 * clampf(float(h.ride["left"]) / TIME, 0.0, 1.0), 8)), Color("ffb84a"))


# где ком в воздухе
static func lump(b: Dictionary, u: float) -> Vector2:
	var from: Vector2 = b.get("from", b["pos"] + Vector2(70, -620))
	return from.lerp(b["pos"], u) + Vector2(0, -210.0 * sin(PI * u) if b.has("from") else 0.0)


# огонь под чешуёй: у головы ярче, вдоль тела тлеет
static func lights(g, e, out: Array) -> void:
	var beat: float = 1.0 + 0.08 * sin(g.time * 7.0)
	var hot: float = e.job.get("heat", 0.0)
	var at: Vector2 = e.pos - g.cam_view
	if g.hero.ride != null and g.hero.ride.get("golem") == e:      # вор без факела: змей светит ему сам
		hot = 1.0
	out.append([Vector4(at.x, at.y - 80.0, 260.0 + 120.0 * hot, (0.95 + 0.6 * hot) * beat), Color(1.0, 0.66, 0.34, 0.0)])
	if e.job["step"] == "under":
		out.append([Vector4(at.x, at.y, 170.0, 0.9 * beat), Color(1.0, 0.55, 0.25, 0.0)])
		return
	if e.job["step"] == "breathe" or e.job["step"] == "whirl" and e.job["t"] > 0.6:
		for k in 4:
			var q: Vector2 = e.pos + (e.job["dir"] as Vector2) * (110.0 + 130.0 * k) - g.cam_view
			out.append([Vector4(q.x, q.y - 16.0, 230.0, 1.05 * beat), Color(1.0, 0.62, 0.28, 0.0)])
	if e.job["step"] == "fall":
		return
	var chain: Array = e.job["chain"]
	for i in range(2, chain.size(), 5):
		var p: Vector2 = chain[i] - g.cam_view
		out.append([Vector4(p.x, p.y - 16.0, 130.0, 0.55 * beat), Color(1.0, 0.6, 0.3, 0.0)])
