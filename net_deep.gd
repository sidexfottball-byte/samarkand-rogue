extends RefCounted
# Подземелье вдвоём. Ярус у обоих одинаковый: он посеян расстановкой города, днём колодца и номером яруса.
# Комнату ведёт тот, кто в неё первым вошёл: он закрывает решётки, зовёт врагов и открывает. Друг снаружи может войти на помощь.
# Самих врагов ведёт хозяин, а без него гость: см. net_men.gd. Чудище бросается на того вора, кто ближе.
# За побеждённого врага и пройденную комнату монеты получают оба, вещи из сундука достаются тому, кто взял.
const TS := 48.0
const WELL := 7                 # кусок города, где колодец: Старое кладбище
const KINDS := ["bones", "spark", "calf", "dev", "marid", "golem", "bat", "beetle", "ghoul", "drummer", "spider", "ajina", "mimic", "ajdaha", "knight", "demon"]
const STEPS := ["walk", "rest", "aim", "back", "bones", "burn", "climb", "club", "crouch", "cut", "dash", "dizzy", "drink", "fall", "heap", "heed", "hunt", "jolt", "jug", "land", "leap", "lift", "open", "pant", "pit", "ridden", "rise", "run", "sink", "sleep", "sniff", "step", "stir", "stuck", "up", "wind", "swoop", "curl", "roll", "flip", "under", "quake", "lost", "beat", "spit", "pounce", "stand", "strike", "coil", "lunge", "inhale", "breathe", "whip", "sweep", "wrap", "squeeze", "ignite", "spew", "stung", "dive", "under", "burst", "whirl", "rain", "throw", "reel", "tug", "yank", "stuck", "rip", "toss", "spin", "lose", "cutr", "cutl", "stabr", "stabl", "chopr", "chopl", "punch", "kick", "fist", "head", "skim", "claw", "sting", "hurl", "cast", "gust", "clutch", "blink", "soar", "pull", "round", "melt", "tow"]
const NUMS := ["t", "haste", "z", "hop", "side", "wide", "behind", "out", "aim", "burnt", "turn", "lean"]
const SPOTS := ["dir", "to", "from", "spot"]
const FLAGS := ["raised", "called", "hit", "slammed", "loose", "told", "blind", "drop", "rider", "tame", "burst"]
const BRIEF := ["drop", "rider", "tame", "burst", "haste"]        # важны, только пока есть
const SHOUT := {"cut": "sw_blade", "lift": "dev_draw", "aim": "dev_draw", "leap": "leap", "dizzy": "crash", "stuck": "golem_slam", "rise": "golem_rise", "stir": "golem_stir", "bones": "bone_fall", "jug": "jug_in", "ridden": "golem_climb", "fall": "golem_fall"}
const RIDE := ["mount", "hold", "stab", "drive", "run", "caught", "haul"]
const ACT := ["none", "wind", "cut", "stuck", "up"]
enum Room {SHUT, OPEN}
enum Spark {FIRE, BLUE, BLAST}

var net
var sown := 0                   # номер общего яруса, 0 — ярус свой, случайный
var things: Array = []          # вещи яруса, за которыми следим
var crew := {}                  # чудища яруса: имя -> враг
var was_with := false
var mine := 0                   # имя голема, на котором еду я: его веду я, кем бы я ни был


func _init(n) -> void:
	net = n


# ---------- ярус ----------

func floor_of(g) -> int:
	return sown if g.lvl != null and g.lvl.key == "deep" else 0


# друг на этом же ярусе
func with_me(g) -> bool:
	return sown > 0 and net.with_friend() and net._where(g) == net.Place.DEEP and net.ghost_at["place"] == net.Place.DEEP and net.ghost_at["home"] == sown


# перед сборкой яруса: одинаковая случайность у обоих
func sow(g) -> void:
	_clear()
	if net.role == net.OFF:
		return
	sown = g.deep.floor_n + (g.deep.Halt.NET if g.deep.Halt.on else 0)
	seed(hash(["ярус", net.world.salt, int(g.deep.run["town"].cells[WELL]["day"]), sown]))


# ярус собран: дать имена вещам и спящим чудищам
func reap(g) -> void:
	if sown == 0:
		return
	randomize()
	_name(g, g.props)
	for e in g.enemies:
		var at := Vector2i((e.pos / 8.0).round())
		e.net = ("%s|%s|%d,%d" % [_place(g), e.job.get("kind", e.type), at.x, at.y]).hash() & 0xffffffff | 1
		enlist(e)


func _place(g) -> String:
	return "ярус%d|%d" % [sown, int(g.deep.run["town"].cells[WELL]["day"])]


func _name(g, list: Array) -> void:
	var mine := []
	for p in list:
		if not p.has("net") and not p.has("fell") and not p.has("bar") and not p.has("own") and not String(p["name"]).begins_with("rune") and p["name"] != "hot_brick":
			p["cell"] = WELL
			mine.append(p)
	net.world.stamp(g, mine, _place(g), 0)
	things.append_array(mine)


func enlist(e) -> void:
	crew[e.net] = e
	net.men.by_id[e.net] = e


func _clear() -> void:
	for p in things:
		net.world.by_name.erase(p["net"])
	for id in net.world.things.keys():
		if where != 0 and net.world.things[id]["spot"] == where:
			net.world.things.erase(id)
	where = 0
	net.men.forget(crew.keys())
	things = []
	crew = {}
	sown = 0
	was_with = false


# поднялся наверх
func left(_g) -> void:
	_clear()


func drop() -> void:
	things = []
	crew = {}
	was_with = false


# ---------- каждый кадр ----------

# оружие и монеты из убитых (27.12): упало у одного, видно обоим
var where := 0

func _fallen(g) -> void:
	var w = net.world
	where = hash(_place(g)) & 0x7fffffff | 1
	var street: int = w.spot
	w.spot = where
	for p in g.props:
		if w.fallen(p):
			w._fell(g, p)
			things.append(p)
	w.spot = street
	var had: Dictionary = {}
	for p in things:
		had[p["net"]] = true
	w._lay(g, where)
	for id in w.things:
		if w.things[id]["spot"] == where and not had.has(id):
			things.append(w.by_name[id])


func tick(g) -> void:
	if floor_of(g) == 0:
		return
	var now := with_me(g)
	_late(g)      # сперва клад из стены: он у обоих свой, упавшим его не считать
	if now:
		_fallen(g)
	if now and not was_with:
		_catch_up(g)
		for id in net.world.things:
			if net.world.things[id]["spot"] == where:
				net.world._send_thing(net.world.things[id])
	elif was_with and not now:
		_alone(g)
	was_with = now
	if not now:
		return
	_sparks(g)
	# разбитое и унесённое: и то, что игра уже убрала с яруса
	net.world._scan(g, things)
	if things.any(func(p): return p.get("gone", false)):
		g.props = g.props.filter(func(p): return not (p.has("net") and p.get("gone", false) and not p["taken"]))
		things = things.filter(func(p): return not p.get("gone", false))
	# чужой бой: решётки пропускают внутрь, но не наружу
	for r in g.deep.rooms:
		if r["step"] == "friend" and not r.get("in", false) and Rect2(r["box"]).grow(-1.1).has_point(g.hero.pos / TS):
			r["in"] = true
			for p in g.props:
				if p.get("bar", -1) == r["id"]:
					p["cols"] = p["cols0"]


# вещи, что появились посреди боя: тайник за слабой стеной и жаркий кирпич из обломков
func _late(g) -> void:
	for p in things:
		if p.has("weak") and p["open"] and not p.get("named", false):
			if not p.get("bare", false):
				g.GolemRide._breach(g, p)          # стену сломал друг
			p["named"] = true
			for q in g.props:
				if net.world.fallen(q) and q.get("label", "") != "Тайник":
					q["fell"] = true
			_name(g, g.props)
			return
	for e in crew.values():
		var p = e.job.get("brick")
		if e.gone and p is Dictionary and not p.has("net"):
			p["net"] = ("кирпич|%d" % e.net).hash() & 0xffffffff
			p["cell"] = WELL
			p["cols0"] = p["cols"]
			p["sig"] = net.world._sig(p)
			net.world.by_name[p["net"]] = p
			things.append(p)


# друг пришёл на мой ярус: что здесь уже было
func _catch_up(g) -> void:
	for k in g.deep.rooms.size():
		var r: Dictionary = g.deep.rooms[k]
		if r["step"] in ["spawn", "fight"]:
			_room(k, Room.SHUT, r["waves"], 0)
		elif r.has("luck"):
			_room(k, Room.OPEN, 1, r["luck"])
	for p in things:
		if net.world.ledger.has(p["net"]):
			net.world._send_prop(net.world.ledger[p["net"]])
	net.men._send(g, crew.values().filter(func(e): return e.dead), false, true)


# друг совсем вышел из игры: его комнаты тоже мои
func widow(g) -> void:
	if g.lvl != null and g.lvl.key == "deep" and g.deep.rooms.any(func(r): return r["step"] == "friend"):
		_alone(g)


# друг ушёл с яруса посреди боя: дальше комнату веду я
func _alone(g) -> void:
	for r in g.deep.rooms:
		if r["step"] == "friend":
			r["step"] = "fight"
			r["foes"] = g.enemies.filter(func(e): return not e.dead and Rect2(r["box"]).has_point(e.pos / TS))


# ---------- комнаты ----------

func _room(k: int, what: int, waves: int, luck: int) -> void:
	var p = net.Pen.new(net.Msg.ROOM)
	p.s.put_u8(sown)
	p.s.put_u8(k)
	p.s.put_u8(what)
	p.s.put_u8(clampi(waves, 0, 9))
	p.s.put_u32(luck)
	net.say(p)


func shut(g, r: Dictionary) -> void:
	if with_me(g):
		_room(g.deep.rooms.find(r), Room.SHUT, r["waves"], 0)


# пройдена: награда выпадет обоим одинаковая
func win(g, r: Dictionary) -> void:
	if sown == 0:
		g.deep._win(g, r)
		return
	r["luck"] = randi()
	_open(g, r)
	if with_me(g):
		_room(g.deep.rooms.find(r), Room.OPEN, 0, r["luck"])


func _open(g, r: Dictionary) -> void:
	for p in g.props:      # выпавшее в бою именует не комната, а _fallen
		if net.world.fallen(p):
			p["fell"] = true
	seed(r["luck"])
	g.deep._win(g, r)
	randomize()
	_name(g, g.props)


func on_room(g, l) -> bool:
	var at: int = l.u8()
	var k: int = l.u8()
	var what: int = l.u8()
	var waves: int = l.u8()
	var luck: int = l.u32()
	if not l.done() or what > Room.OPEN or waves > 9:
		return false
	if at != floor_of(g) or at == 0:
		return true
	if k >= g.deep.rooms.size():
		return false
	var r: Dictionary = g.deep.rooms[k]
	if not r["kind"] in ["fight", "end", "boss"] or r.has("luck"):
		return true
	if what == Room.SHUT:
		if r["step"] == "ready":
			r["step"] = "friend"
			g.deep._bars(g, r)
			for p in g.props:
				if p.get("bar", -1) == r["id"]:
					p["cols0"] = p["cols"]
					p["cols"] = []
		elif r["step"] == "spawn" and net.role == net.GUEST:
			r["step"] = "friend"         # вошли разом: комнату ведёт хозяин
			r["marks"] = []
			r["in"] = true
		r["waves"] = waves
	else:
		r["luck"] = luck
		var h = g.hero
		var old := [h.hp, h.coins, g.floaters.size()]
		_open(g, r)
		if waves > 0:                    # пройдена до меня: за неё уже заплачено
			h.hp = old[0]
			h.coins = old[1]
			g.floaters.resize(old[2])
	return true


# ---------- искры и огонь под ногами ----------

func _sparks(g) -> void:
	for list in [g.deep.fires, g.deep.blasts]:
		for f in list:
			if f.has("net"):
				continue
			f["net"] = true
			var p = net.Pen.new(net.Msg.SPARK)
			p.s.put_u8(sown)
			p.s.put_u8(Spark.BLAST if list == g.deep.blasts else (Spark.BLUE if f.get("blue", false) else Spark.FIRE))
			var v: Vector2 = f.get("vel", Vector2.ZERO)
			for x in [f["pos"].x, f["pos"].y, v.x, v.y, f["t"]]:
				p.s.put_float(x)
			net.say(p)


func on_spark(g, l) -> bool:
	var at: int = l.u8()
	var kind: int = l.u8()
	var pos := Vector2(l.num(0.0, 9000.0), l.num(0.0, 9000.0))
	var vel := Vector2(l.num(-700.0, 700.0), l.num(-700.0, 700.0))
	var t: float = l.num(0.0, 9.0)
	if not l.done() or kind > Spark.BLAST or g.deep.fires.size() > 300 or g.deep.blasts.size() > 100:
		return false
	if at != floor_of(g) or at == 0:
		return true
	if kind == Spark.BLAST:
		g.deep.blasts.append({"pos": pos, "t": t, "net": true, "earth": vel.x > 0.5, "lump": vel.y > 0.5})
	else:
		g.deep.fires.append({"pos": pos, "vel": vel, "t": t, "net": true})
		if t > 5.0:
			g.deep.fires[-1]["big"] = true      # большой ком змея: его можно отбить
		if kind == Spark.BLUE:
			g.deep.fires[-1]["blue"] = true
	return true


# ---------- чудища ----------

static func foe(e) -> bool:
	return e.job.get("kind", "") in KINDS and e.job.has("brain")


# что чудище делает сейчас: шаг, сколько уже, куда
static func write(s: StreamPeerBuffer, j: Dictionary) -> void:
	var i := STEPS.find(j["step"])
	s.put_u8(i if i >= 0 else 255)
	var m := [0, 0, 0, 0]
	for k in NUMS.size():
		if j.has(NUMS[k]):
			m[0] |= 1 << k
	for k in SPOTS.size():
		if j.has(SPOTS[k]):
			m[1] |= 1 << k
	for k in FLAGS.size():
		if j.has(FLAGS[k]):
			m[2] |= 1 << k
			if j[FLAGS[k]]:
				m[3] |= 1 << k
	for x in m:
		s.put_u16(x)
	for k in NUMS:
		if j.has(k):
			s.put_float(clampf(float(j[k]), -999.0, 999.0))
	for k in SPOTS:
		if j.has(k):
			s.put_float(clampf(j[k].x, -999.0, 9000.0))
			s.put_float(clampf(j[k].y, -999.0, 9000.0))


static func read(l) -> Dictionary:
	var i: int = l.u8()
	var j := {}
	if i < STEPS.size():
		j["step"] = STEPS[i]
	var m := [l.u16(), l.u16(), l.u16(), l.u16()]
	for k in NUMS.size():
		if m[0] & 1 << k:
			j[NUMS[k]] = l.num(-1000.0, 1000.0)
	for k in SPOTS.size():
		if m[1] & 1 << k:
			j[SPOTS[k]] = Vector2(l.num(-1000.0, 9001.0), l.num(-1000.0, 9001.0))
	for k in FLAGS.size():
		if m[2] & 1 << k:
			j[FLAGS[k]] = m[3] & 1 << k != 0
	return j


# новое чудище друга встаёт и у меня
func arrive(g, kind: String, at: Vector2):
	var e = g.deep.Foes.make(g, kind, at, maxi(1, sown))
	if kind != "dev":
		g.fx.arrive(g, kind, at)
	for r in g.deep.rooms:
		if r["step"] in ["spawn", "fight"] and Rect2(r["box"]).has_point(at / TS):
			r["foes"].append(e)
	return e


func put(g, e, j: Dictionary, jump: bool) -> void:
	var was: String = e.job["step"]
	if was == "lift" and j.get("step", "") == "lift" and float(j.get("t", 0.0)) < float(e.job["t"]) - 0.25:
		g._sfx("slam", e.pos)                 # дубина серией: упала и снова вверх
		g.fx.slam(g, e.pos + Vector2.from_angle(e.face) * 40.0, e.job.get("boss", false), 9)
	for k in BRIEF:
		if not j.has(k):
			e.job.erase(k)
	for k in j:
		e.job[k] = j[k]
	if jump or not j.has("step") or j["step"] == was:
		return
	var now: String = j["step"]
	var big: bool = e.job.get("boss", false)
	if SHOUT.has(now) and not (now == "cut" and e.job["kind"] == "golem"):
		g._sfx(SHOUT[now], e.pos)
	if g.deep.Foes.Depths.mine(e.job["kind"]):
		g.deep.Foes.Depths.echo(g, e, was, now)
	match now:
		"cut":
			if e.job["kind"] == "bones":
				var a: float = (e.job["dir"] as Vector2).angle()
				g.fx.smear.swing(g, e, "bones", 88.0, a, 1.9, 1.0 if cos(a) >= 0.0 else -1.0)
		"land":
			g._sfx("land", e.pos)
			g.fx.land(g, e.pos, big)
		"dizzy":
			g.fx.crash(g, e.pos, e.job["dir"])
		"stuck":
			g.fx.slam(g, e.job["spot"], true, 14)
		"bones":
			g.fx.bones_fall(e.pos)
		"rest":
			if was == "lift":
				g._sfx("slam", e.pos)
				g.fx.slam(g, e.pos + Vector2.from_angle(e.face) * (52.0 if big else 30.0), big, 14 if big else 7)
			elif was == "bones":
				g.fx.bones_rise(e.pos)


# кукла: шаг идёт сам, прыжок летит по своей дуге
func follow(g, e, dt: float) -> void:
	var j: Dictionary = e.job
	j["t"] = float(j["t"]) + dt
	if j.has("life"):
		j["life"] = float(j["life"]) + dt
	if j.has("chain"):
		g.deep.Foes.Ajdaha.puppet(g, e, dt)
		return
	if j.has("knight"):
		g.deep.Foes.Knight.puppet(g, e, dt)
		return
	if j.has("witch"):
		g.deep.Foes.Nigora.puppet(g, e, dt)
		return
	if j["step"] == "leap" and j.has("from") and j.has("to"):
		var u := clampf(j["t"] / 0.75, 0.0, 1.0)
		e.pos = (j["from"] as Vector2).lerp(j["to"], u)
		j["z"] = sin(u * PI) * (175.0 if j["boss"] else 130.0) if not j.has("drop") else (1.0 - u * u) * 520.0
	if j.get("brick") is Dictionary:
		var p: Dictionary = j["brick"]
		p["pos"] = e.pos if j["step"] in ["heap", "stir", "rise", "sink", "fall"] else e.pos - Vector2.from_angle(e.face) * 24.0
		p["kind"] = "loot" if j["step"] == "heap" or j["step"] == "stuck" and j["loose"] else "deco"
		p["time"] = 1.5 if j["step"] == "heap" else 0.7


static func brick_out(e) -> bool:
	return e.job.get("brick") is Dictionary and e.job["brick"]["taken"]


func perish(g, e) -> void:
	if e.dead:
		return
	if e.job.has("chain"):
		g.deep.Foes.Ajdaha.clear(g, e)
		g.deep.Foes.crumble(g, e)
	elif e.job["kind"] == "golem":
		g.deep.Golem._gone(g, e)
	else:
		g.deep.Foes.crumble(g, e)


# ---------- верхом на големе ----------

# раскладка комнаты с провалом зависит от того, умеет ли вор: вдвоём смотрим только на ярус
func wall_wise(g) -> bool:
	return g.wall_known > 0 if sown == 0 else sown > 1


func note_ride(g) -> void:
	mine = g.hero.ride["golem"].net if g.hero != null and g.hero.ride != null and g.hero.ride.has("golem") else 0


func friend_rides(e) -> bool:
	return net.ghost != null and net.ghost.ride != null and is_same(net.ghost.ride["golem"], e) and e.job.has("rider")


# вместе с позой: как друг держится и что делает голем под ним
func write_ride(s: StreamPeerBuffer, r: Dictionary) -> void:
	s.put_u32(r["golem"].net)
	s.put_u8(maxi(0, RIDE.find(r["step"])))
	s.put_u8(maxi(0, ACT.find(r.get("act", "none"))))
	s.put_float(clampf(r["from"].x, -900.0, 9000.0))
	s.put_float(clampf(r["from"].y, -900.0, 9000.0))
	for k in ["t", "slip", "lean", "grip", "left", "gait", "at", "goal"]:
		s.put_half(clampf(float(r.get(k, 0.0)), -99.0, 99.0))


func read_ride(l) -> Dictionary:
	var r := {"id": l.u32(), "step": l.u8(), "act": l.u8(), "from": Vector2(l.num(-1000.0, 9001.0), l.num(-1000.0, 9001.0)), "torch": false}
	for k in ["t", "slip", "lean", "grip", "left", "gait", "at", "goal"]:
		r[k] = l.half(-100.0, 100.0)
	if r["step"] >= RIDE.size() or r["act"] >= ACT.size():
		l.ok = false
		return {}
	r["step"] = RIDE[r["step"]]
	r["act"] = ACT[r["act"]]
	return r


func seat(g, h, r: Dictionary) -> void:
	var e = net.men.by_id.get(r.get("id", 0))
	if r.is_empty() or e == null or not foe(e) or not e.job["kind"] in ["golem", "ajdaha", "knight", "demon"] or e.dead or not with_me(g):
		h.ride = null
		return
	if h.ride != null and h.ride["act"] == "cut" and r["act"] == "stuck":
		var at: Vector2 = e.pos + Vector2.from_angle(e.face) * 68.0
		g._sfx("golem_slam", at)
		g.shake = maxf(g.shake, 0.5)
		g.fx.slam(g, at, true, 14)
	r["golem"] = e
	h.ride = r


# на кого смотреть: кто ближе, и только если он в той же комнате
func picks_friend(g, e) -> bool:
	if e.net == mine:
		return false
	if not e.job["step"] in ["walk", "rest", "heap"]:
		return e.far
	for r in g.deep.rooms:
		if Rect2(r["box"]).has_point(e.pos / TS) and not Rect2(r["box"]).grow(0.5).has_point(net.ghost.pos / TS):
			return false
	if g.hero.dead:
		return true
	return e.pos.distance_to(net.ghost.pos) < e.pos.distance_to(g.hero.pos) + (60.0 if e.far else -60.0)
