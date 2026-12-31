extends RefCounted
# Общая стража для двоих (net.gd). Стражника в каждый миг ведёт один компьютер:
# рядом с хозяином — хозяин, вдали от него — гость. Кто ведёт, тот шлёт, где стражник и что делает.
# На другом компьютере он кукла: ум выключен, идёт по присланному. Ударил куклу — hp, оглушение и прочее меняются сразу,
# а strikes замечает перемену и просит хозяина записать её у себя.
# Стражник хозяина видит обоих воров: на его ход чужой вор встаёт на место своего (net.as_ghost).
const TS := 48.0
const Deep := preload("res://net_deep.gd")
const TYPES := ["guard", "archer", "watch", "hound", "shield"]
const STATES := ["patrol", "look", "suspicious", "investigate", "search", "chase", "dead"]
const SHOTS := ["bolt", "ball", "arrow", "stone", "knife", "dart"]
const FAST := 0.1             # рядом с обоими: десять раз в секунду
const SLOW := 0.5             # остальные: чтобы сосед принял стражника свежим
const BATCH := 20
const SMART := ["brain", "run", "fool", "ward", "hear"]     # у этих своя голова и своя история: их каждый видит сам
enum Is {STEP = 1024, RIDDEN = 2048, DEAD = 1, ARMED = 2, ROBBED = 4, STRIPPED = 8, MOVING = 16, GANG = 32, GUEST = 64, HIDDEN = 128, SEEN = 256, BORN = 512, ROPE = 4096}

var net
var by_id := {}              # имя -> стражник нынешнего города
var last := {}               # имя -> последняя запись: ею поправим заново собранный город
var puppet := {}             # имя -> до какого времени он кукла
var goal := {}               # имя -> куда кукле идти: [точка, взгляд]
var base := {}               # имя -> каким его прислали: отличие — работа своего вора
var owed := {}               # имя -> до какого времени ждём, что хозяин подтвердит убитого или обобранного
var hold := {}               # имя -> до какого времени не слушать: свой удар ещё в пути
var fast_t := 0.0
var slow_t := 0.0
var led := {}                # кого вели в прошлый раз
var born := {}
var clock := 0.0


func _init(n) -> void:
	net = n


# где стража общая: улица или один на двоих ярус подземелья
func arena(g) -> bool:
	return net._where(g) == net.Place.STREET or net.deep.with_me(g)


static func plain(e) -> bool:
	if Deep.foe(e):
		return true
	if not e.type in TYPES or e.straw:
		return false
	for k in SMART:
		if e.job.has(k):
			return false
	return true


func stamp(g, list: Array, where: String, day: int) -> void:
	var twins := {}
	for e in list:
		if not plain(e):
			continue
		var at := Vector2i((e.pos / 8.0).round())
		var name := "man|%s|%d|%s|%d,%d" % [where, day, e.type, at.x, at.y]
		twins[name] = int(twins.get(name, 0)) + 1
		e.net = (("%s|%d" % [name, twins[name]]).hash() & 0xffffffff) | 1
		by_id[e.net] = e
		if net.world.pinned and last.has(e.net):
			_put(g, e, last[e.net], true)


func drop() -> void:
	for e in by_id.values():
		e.far = false
	by_id = {}
	last = {}
	puppet = {}
	goal = {}
	base = {}
	hold = {}
	owed = {}
	led = {}
	born = {}


# город собран заново: рождённых посреди дела в нём нет
func rebuilt() -> void:
	puppet = {}
	goal = {}
	base = {}
	hold = {}
	owed = {}
	led = {}


func forget(ids: Array) -> void:
	for id in ids:
		for d in [by_id, last, puppet, goal, base, hold, led, born]:
			d.erase(id)


func is_puppet(e) -> bool:
	return e.net != 0 and puppet.get(e.net, 0.0) > clock and e.net != net.deep.mine


# ---------- чей ход ----------

func run(g, e, dt: float) -> void:
	if not net.there or e.net == 0:
		g._update_enemy(e, dt)
	elif is_puppet(e):
		_follow(g, e, dt)
	elif net.role == net.HOST and _picks_friend(g, e):
		net.as_ghost(g, func(): g._update_enemy(e, dt))
		e.far = e.state in ["chase", "search", "suspicious", "investigate"] or e.windup > 0.0 or e.swing > 0.0
	else:
		if e.far:
			e.far = false
		g._update_enemy(e, dt)


# за кем стражнику смотреть: кого уже гонит, а если никого — кого видит за делом
func _picks_friend(g, e) -> bool:
	if e.dead or not net.with_friend() or not arena(g) or net._where(g) != net.ghost_at["place"] or net.ghost.dead:
		return false
	if Deep.foe(e):
		return net.deep.picks_friend(g, e)
	if e.state == "chase" or e.windup > 0.0 or e.swing > 0.0:
		if not e.far:
			return false
		return true
	var d: float = e.pos.distance_to(net.ghost.pos)
	if d > 700.0:
		return e.far and e.state != "patrol"
	var mine := _worry(g, e)
	var got := [0.0]
	net.as_ghost(g, func(): got[0] = _worry(g, e))
	if mine > 0.0 or got[0] > 0.0:
		return got[0] > mine
	return e.far and e.state != "patrol" or e.type == "hound" and d < e.pos.distance_to(g.hero.pos)


# насколько вор на глазах и есть ли за что его ловить
func _worry(g, e) -> float:
	if (g._is_day() or g.Witness.law(g)) and not e.gang and not g.wanted and not g._crime_now() and not g._trespass():
		return 0.0
	if g.Robe.fooled(g, e):
		return 0.0
	return g._vision(e)


func _follow(g, e, dt: float) -> void:
	e.t += dt
	e.stagger_t = maxf(0.0, e.stagger_t - dt)
	e.flash = maxf(0.0, e.flash - dt)
	e.jump = maxf(0.0, e.jump - dt)
	e.windup = maxf(0.0, e.windup - dt)
	e.swing = maxf(0.0, e.swing - dt)
	e.stun = maxf(0.0, e.stun - dt)
	if e.dead:
		e.dead_t += dt
	net.ropes.follow(g, e, dt)
	if Deep.foe(e):
		net.deep.follow(g, e, dt)
		if e.job["step"] == "leap":
			return
	if not goal.has(e.net) or g.hero_drag != null and is_same(g.hero_drag, e):
		return
	var to: Vector2 = goal[e.net][0]
	var gap: float = e.pos.distance_to(to)
	if gap > 260.0:
		e.pos = to
	elif gap > 0.5:
		e.pos = e.pos.lerp(to, minf(1.0, dt * 10.0))
	e.moving = not e.dead and gap > 3.0
	e.face = lerp_angle(e.face, goal[e.net][1], minf(1.0, dt * 12.0))


# ---------- каждый кадр ----------

func tick(g, dt: float) -> void:
	clock += dt
	var street := arena(g)
	if street:
		_shots(g)
	var deep: int = net.deep.floor_of(g)
	fast_t -= dt
	slow_t -= dt
	if not street:
		if not led.is_empty() and deep == 0:
			_bye(g, led.keys())
			led = {}
		return
	if fast_t > 0.0:
		return
	fast_t = FAST
	var slow := slow_t <= 0.0 or deep > 0
	if slow:
		slow_t = SLOW
	var near := []
	var rest := []
	var now := {}
	for e in g.enemies:
		if not plain(e):
			continue
		if e.net == 0:
			e.net = randi() | 1        # подмога по колоколу и прочие, кого не было с утра
			born[e.net] = true
			by_id[e.net] = e
			if deep > 0:
				net.deep.enlist(e)
		if is_puppet(e):
			continue
		now[e.net] = true
		if net.role == net.HOST and _in_sight(e.pos):
			near.append(e)
		elif slow:
			rest.append(e)
	_send(g, near, true, false)
	_send(g, rest, false, false)
	# ушёл из виду: сосед должен узнать, чем кончилось
	if slow:
		var gone := led.keys().filter(func(id): return not now.has(id))
		_bye(g, gone)
		led = now


func _bye(g, ids: Array) -> void:
	_send(g, ids.filter(func(id): return by_id.has(id)).map(func(id): return by_id[id]), false, true)


# рядом с другом, если он на улице
func _in_sight(at: Vector2) -> bool:
	if net.ghost_at.get("place") == net.Place.DEEP:
		return true
	return net.ghost_at.get("place") == net.Place.STREET and absf(at.x - net.last_street.x) < 1500.0 and absf(at.y - net.last_street.y) < 1150.0


# стражник уходит из своего круга к другу: погоню не гасим, её продолжат там
func hands_over(e) -> bool:
	return net.there and e.net != 0 and (e.far or net.ghost_at.get("place") != net.Place.DEEP and _in_sight(e.pos))


# хозяин: друг вошёл, показать ему всех, кого уже тронули
func catch_up(g) -> void:
	if net.world.town != null:
		_send(g, net.world.town.people_all.filter(func(e): return e.net != 0), false, true)


# ---------- записи ----------

func _send(g, list: Array, live: bool, sure: bool) -> void:
	for from in range(0, list.size(), BATCH):
		var part := list.slice(from, from + BATCH)
		var p = net.Pen.new(net.Msg.MEN)
		p.s.put_u8(1 if live else 0)
		p.s.put_u8(net.deep.floor_of(g))
		p.s.put_u8(part.size())
		for e in part:
			var r := _record(e)
			last[e.net] = r
			_write(g, p.s, r)
		if sure:
			net.say(p)
		else:
			net.far.send(2, p.s.data_array, 0)


func _record(e) -> Dictionary:
	var f := 0
	var for_guest: bool = e.far == (net.role == net.HOST)
	var foe: bool = Deep.foe(e)
	for it in [[e.dead, Is.DEAD], [e.armed, Is.ARMED], [e.robbed, Is.ROBBED], [Deep.brick_out(e) if foe else e.stripped, Is.STRIPPED], [e.moving, Is.MOVING], [e.gang, Is.GANG], [for_guest, Is.GUEST],
			[e.body_hidden, Is.HIDDEN], [e.body_seen, Is.SEEN], [born.has(e.net), Is.BORN], [e.net == net.deep.mine, Is.RIDDEN], [e.job.has("rope"), Is.ROPE]]:
		if it[0]:
			f |= int(it[1])
	return {"id": e.net, "kind": Deep.KINDS.find(e.job["kind"]) + 1 if foe else 0, "job": e.job.duplicate() if foe else {}, "type": maxi(0, TYPES.find(e.type)), "wid": e.wid, "hp": clampi(e.hp, 0, 999), "flags": f, "state": maxi(0, STATES.find(e.state)), "alert": clampf(e.alert, 0.0, 2.0),
		"pos": e.pos, "face": wrapf(e.face, -PI, PI), "aim": wrapf(e.atk_dir.angle(), -PI, PI), "windup": clampf(e.windup, 0.0, 2.0), "swing": clampf(e.swing, 0.0, 2.0),
		"stun": clampf(e.stun, 0.0, 10.0), "brk": clampf(e.brk_t, 0.0, 10.0), "cut": e.cut & 255, "loot": clampi(e.loot, 0, 250), "seen": e.last_seen, "wpi": clampi(e.wpi, 0, 255), "rope": e.job.get("rope", {})}


func _write(g, s: StreamPeerBuffer, r: Dictionary) -> void:
	s.put_u32(r["id"])
	s.put_u8(r["type"])
	s.put_u8(maxi(0, g.WEAPONS.keys().find(r["wid"])))
	s.put_u16(r["hp"])
	s.put_u16(r["flags"])
	s.put_u8(r["state"])
	s.put_float(r["pos"].x)
	s.put_float(r["pos"].y)
	s.put_float(r["seen"].x)
	s.put_float(r["seen"].y)
	for k in ["alert", "face", "aim", "windup", "swing", "stun", "brk"]:
		s.put_half(r[k])
	s.put_u8(r["cut"])
	s.put_u8(r["loot"])
	s.put_u8(r["wpi"])
	s.put_u8(r["kind"])
	if r["kind"] > 0:
		Deep.write(s, r["job"])
	if r["flags"] & Is.ROPE:
		net.ropes.write_man(s, r["rope"])


func _read(g, l) -> Dictionary:
	var side: float = maxf(net.Lanes.SIZE.x, net.Lanes.SIZE.y) * TS
	var r := {"id": l.u32(), "type": l.u8(), "wid": l.u8(), "hp": l.u16(), "flags": l.u16(), "state": l.u8(),
		"pos": Vector2(l.num(-100.0, side), l.num(-100.0, side)), "seen": Vector2(l.num(-100.0, side), l.num(-100.0, side)),
		"alert": l.half(0.0, 2.1), "face": l.half(-3.2, 3.2), "aim": l.half(-3.2, 3.2), "windup": l.half(0.0, 2.1), "swing": l.half(0.0, 2.1), "stun": l.half(0.0, 10.1), "brk": l.half(0.0, 10.1),
		"cut": l.u8(), "loot": l.u8(), "wpi": l.u8(), "kind": l.u8(), "job": {}}
	if r["kind"] > Deep.KINDS.size():
		l.ok = false
	elif r["kind"] > 0:
		r["job"] = Deep.read(l)
	r["rope"] = net.ropes.read_man(l) if r["flags"] & Is.ROPE else {}
	if not l.ok or r["type"] >= TYPES.size() or r["wid"] >= g.WEAPONS.size() or r["state"] >= STATES.size() or r["hp"] > 999 or r["id"] == 0:
		l.ok = false
		return {}
	r["wid"] = g.WEAPONS.keys()[r["wid"]]
	return r


func on_men(g, l) -> bool:
	var live: bool = l.u8() == 1
	var level: int = l.u8()
	var n: int = l.u8()
	if n > BATCH:
		return false
	var got := []
	for k in n:
		var r := _read(g, l)
		if r.is_empty():
			return false
		got.append(r)
	if not l.done():
		return false
	var street: bool = arena(g) and net.deep.floor_of(g) == level
	if level > 0 and not street:
		return true
	for r in got:
		var id: int = r["id"]
		if hold.get(id, 0.0) > clock:
			continue
		var e = by_id.get(id)
		# голема ведёт тот, кто на нём сидит
		if id == net.deep.mine:
			if r["flags"] & Is.RIDDEN and net.role == net.GUEST:
				g.GolemRide._off(g, Vector2.DOWN, true)      # влезли разом: голем достался хозяину
				net.deep.note_ride(g)
			else:
				continue
		if e != null and net.role == net.HOST and street and (r["flags"] & Is.RIDDEN or is_puppet(e)):
			if r["kind"] == 0 or not Deep.KINDS[r["kind"] - 1] in ["golem", "ajdaha", "knight", "demon"]:
				return false
			last[id] = r
			_put(g, e, r, false)
			if r["flags"] & Is.RIDDEN and not e.dead:
				puppet[id] = clock + 0.6
			else:
				puppet.erase(id)             # слез: дальше голема снова веду я
			continue
		# хозяин сам ведёт тех, кто рядом с ним: слово гостя о них опоздало
		if net.role == net.HOST and street and e != null and e in g.enemies:
			continue
		if last.size() > 5000:
			return false
		last[id] = r
		if e == null:
			if not r["flags"] & Is.BORN or not street or by_id.size() > 4000:
				continue
			born[id] = true
			if r["kind"] > 0:
				if level == 0 or r["flags"] & Is.DEAD:
					continue
				e = net.deep.arrive(g, Deep.KINDS[r["kind"] - 1], r["pos"])
			else:
				e = g._enemy(TYPES[r["type"]], 0.0, 0.0, [])
			e.net = id
			e.pos = r["pos"]
			by_id[id] = e
			if level > 0:
				net.deep.enlist(e)
		if Deep.foe(e) != (r["kind"] > 0):
			return false
		if live and net.role == net.GUEST and street:
			puppet[id] = clock + 0.6
			if _news(e, r):
				# связь молчала, и кукла на миг жила сама: удар в эту паузу ещё не послан
				if not owed.has(id):
					_strike(g, e)
				if owed.get(id, 0.0) > clock:
					continue                 # письмо в пути, а это слово хозяина ещё старое
			else:
				owed.erase(id)
			_put(g, e, r, not goal.has(id))
		else:
			_put(g, e, r, true)
	return true


func _put(g, e, r: Dictionary, jump: bool) -> void:
	var f: int = r["flags"]
	if r["kind"] > 0:
		if e.dead:
			return
		if f & Is.DEAD:
			net.deep.perish(g, e)
			return
		if f & Is.STRIPPED and e.job.get("brick") is Dictionary:
			e.job["brick"]["taken"] = true
		net.deep.put(g, e, r["job"], jump)
	var was_dead: bool = e.dead
	var was: String = e.state
	e.dead = f & Is.DEAD != 0
	e.armed = f & Is.ARMED != 0
	e.robbed = f & Is.ROBBED != 0
	e.stripped = f & Is.STRIPPED != 0
	e.gang = f & Is.GANG != 0
	e.body_hidden = f & Is.HIDDEN != 0
	e.body_seen = f & Is.SEEN != 0
	e.wid = r["wid"]
	if int(r["hp"]) < e.hp and not jump:
		e.flash = 0.18
	e.hp = r["hp"]
	e.state = STATES[r["state"]]
	e.alert = r["alert"]
	e.far = (f & Is.GUEST != 0) == (net.role == net.HOST)
	e.atk_dir = Vector2.from_angle(r["aim"])
	if r["swing"] > e.swing + 0.05 and not jump:
		g.fx.jab(g, e, 130.0 if e.armed else 70.0)
	e.windup = r["windup"]
	e.swing = r["swing"]
	e.stun = r["stun"]
	e.brk_t = r["brk"]
	e.cut = r["cut"]
	e.loot = r["loot"]
	e.last_seen = r["seen"]
	net.ropes.put_man(g, e, r["rope"], jump)
	if not e.wps.is_empty():
		e.wpi = int(r["wpi"]) % e.wps.size()
	goal[r["id"]] = [r["pos"], r["face"]]
	if jump:
		e.pos = r["pos"]
		e.face = r["face"]
		e.moving = false
		goal.erase(r["id"]) if not is_puppet(e) else null
	if e.dead and not was_dead:
		e.dead_t = 0.0 if not jump else 5.0
		if not jump:
			g._sfx("thud", e.pos, -3.0)
	# погнался за мной: днём я теперь в розыске, и дверь логова закрыта
	if e.state == "chase" and not e.far and not e.dead:
		if was != "chase" and not jump:
			e.jump = 0.45
			g._sfx("shout", e.pos, 0.0, 0.12)
		if is_puppet(e) and not e.gang:
			g.ever_chase = true
			if was != "chase" and not jump:
				g.Robe.spot(g)
			if g._is_day():
				g.wanted = true
				g.wanted_t = 12.0
	base[r["id"]] = _face(e)


# ---------- свой удар по кукле ----------

func _face(e) -> Array:
	if Deep.foe(e):
		return [e.hp, e.dead, [e.job["step"], e.job.get("loose", false)], Deep.brick_out(e)]
	return [e.hp, e.dead, e.robbed, e.stripped, e.armed, e.loot, e.state, e.body_hidden]


# я его убил, обокрал или раздел, а хозяин об этом ещё не знает
func _news(e, r: Dictionary) -> bool:
	if r["kind"] > 0 or not base.has(e.net) or e.dead == base[e.net][1] and e.robbed == base[e.net][2] and e.stripped == base[e.net][3] and not owed.has(e.net):
		return false
	var f: int = r["flags"]
	return e.dead and not f & Is.DEAD or e.robbed and not f & Is.ROBBED or e.stripped and not f & Is.STRIPPED


func strikes(g) -> void:
	# рассыпавшихся чудищ игра уже убрала с яруса, а удар ещё не послан
	for e in g.enemies + net.deep.crew.values().filter(func(q): return q.gone):
		if not is_puppet(e) or not base.has(e.net):
			continue
		var now := _face(e)
		var dragged: bool = g.hero_drag != null and is_same(g.hero_drag, e)
		var hit: bool = e.kb.length() > 20.0 or e.stun > float(last[e.net]["stun"]) + 0.05 or e.brk_t > float(last[e.net]["brk"]) + 0.05
		if now == base[e.net] and not dragged and not hit:
			continue
		_strike(g, e)


func _strike(g, e) -> void:
	var now := _face(e)
	var dragged: bool = g.hero_drag != null and is_same(g.hero_drag, e)
	var turned: bool = Deep.foe(e) and base[e.net][2] != now[2]
	if not Deep.foe(e) and (now[1] and not base[e.net][1] or now[2] and not base[e.net][2] or now[3] and not base[e.net][3]):
		owed[e.net] = clock + 4.0
	base[e.net] = now
	# пока удар едет туда, а ответ обратно, присланное ещё старое
	hold[e.net] = clock + clampf(0.15 + 0.002 * net.far.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME), 0.25, 1.2)
	if e.dead or dragged:
		goal[e.net] = [e.pos, e.face]
	var r := _record(e)
	if turned:
		r["flags"] |= Is.STEP
	last[e.net] = r
	var p = net.Pen.new(net.Msg.STRIKE)
	_write(g, p.s, r)
	p.s.put_float(clampf(e.kb.x, -900.0, 900.0))
	p.s.put_float(clampf(e.kb.y, -900.0, 900.0))
	net.say(p)
	e.kb = Vector2.ZERO


# хозяин: гость ударил, обокрал или оттащил того, кого ведём мы
func on_strike(g, l) -> bool:
	var r := _read(g, l)
	var kb := Vector2(l.num(-900.0, 900.0), l.num(-900.0, 900.0))
	if r.is_empty() or not l.done():
		return false
	if net.role != net.HOST:
		return true                  # по голему, на котором я сижу: его не ранить
	var e = by_id.get(r["id"])
	if e == null:
		return true
	# дотянуться можно только до того, кто рядом
	if not net.with_friend() or e.pos.distance_to(net.ghost.pos) > 1300.0:
		return true
	var f: int = r["flags"]
	if Deep.foe(e) != (r["kind"] > 0):
		return false
	if r["kind"] > 0 and e.dead:
		return true
	e.hp = mini(e.hp, r["hp"])
	e.stun = maxf(e.stun, r["stun"])
	e.brk_t = maxf(e.brk_t, r["brk"])
	e.robbed = e.robbed or f & Is.ROBBED != 0
	e.stripped = e.stripped or f & Is.STRIPPED != 0
	e.armed = e.armed and f & Is.ARMED != 0
	e.loot = r["loot"]
	if e.stun > 0.0:
		e.windup = 0.0
	if kb.length() > 20.0:
		e.kb = kb
		e.flash = 0.18
	if r["kind"] > 0:
		if f & Is.STRIPPED and e.job.get("brick") is Dictionary:
			e.job["brick"]["taken"] = true
		if f & Is.DEAD:
			net.deep.perish(g, e)
		elif f & Is.STEP:
			net.deep.put(g, e, r["job"], false)
		return true
	if e.dead:
		e.pos = r["pos"]
		e.body_hidden = f & Is.HIDDEN != 0
		return true
	if f & Is.DEAD:
		if g._named(e):
			g._faint(e, false)
			e.pos = r["pos"]
			g._sfx("thud", e.pos, -3.0)
			return true
		e.dead = true
		e.dead_t = 0.0
		e.state = "dead"
		e.windup = 0.0
		e.pos = r["pos"]
		g._sfx("thud", e.pos, -3.0)
		return true
	var st: String = STATES[r["state"]]
	if st == "chase" and (e.state != "chase" or e.far):
		net.as_ghost(g, func(): g._set_chase(e))
		e.far = true
	elif st == "search" and e.state != "chase":
		e.state = "search"
		e.far = true
		e.last_seen = net.ghost.pos
		e.look_t = 4.0
		e.alert = 1.0
	elif r["alert"] > e.alert:
		e.alert = minf(r["alert"], 0.95)
	return true


# ---------- удары по другу ----------

# стражник хозяина достал чужого вора: увернулся он или нет, решает его компьютер
func reached(_g, e) -> void:
	var p = net.Pen.new(net.Msg.REACH)
	p.s.put_u32(e.net)
	p.s.put_float(e.pos.x)
	p.s.put_float(e.pos.y)
	p.s.put_u8(0)
	net.say(p)


func hurt(_g, dmg: int, from: Vector2) -> void:
	var p = net.Pen.new(net.Msg.REACH)
	p.s.put_u32(0)
	p.s.put_float(from.x)
	p.s.put_float(from.y)
	p.s.put_u8(clampi(dmg, 1, 5))
	net.say(p)


func on_reach(g, l) -> bool:
	var id: int = l.u32()
	var side: float = maxf(net.Lanes.SIZE.x, net.Lanes.SIZE.y) * TS
	var from := Vector2(l.num(-500.0, side), l.num(-500.0, side))
	var dmg: int = l.u8()
	if net.role != net.GUEST or not l.done() or dmg > 5:
		return false
	if not arena(g) or g.mode != "play":
		return true
	var e = by_id.get(id)
	if id != 0 and e != null:
		g._struck(e)
	else:
		g._hurt_hero(maxi(1, dmg), from)
	return true


# ---------- шум и выстрелы ----------

# гость шумит возле кукол: услышат их хозяева
func heard(g, pos: Vector2, tiles: float) -> void:
	if net.role != net.GUEST or not net.there:
		return
	for e in g.enemies:
		if is_puppet(e) and not e.dead and e.pos.distance_to(pos) < tiles * TS:
			var p = net.Pen.new(net.Msg.NOISE)
			p.s.put_float(pos.x)
			p.s.put_float(pos.y)
			p.s.put_float(clampf(tiles, 0.0, 20.0))
			net.say(p)
			return


func on_noise(g, l) -> bool:
	var side: float = maxf(net.Lanes.SIZE.x, net.Lanes.SIZE.y) * TS
	var pos := Vector2(l.num(-500.0, side), l.num(-500.0, side))
	var tiles: float = l.num(0.0, 20.0)
	if net.role != net.HOST or not l.done():
		return false
	if arena(g) and net.with_friend():
		net.as_ghost(g, func(): g._noise(pos, tiles))
	return true


func _shots(g) -> void:
	for p in g.projs:
		if p.has("net"):
			continue
		p["net"] = true
		if not p["kind"] in SHOTS or not _in_sight(p["pos"]):
			continue
		var w = net.Pen.new(net.Msg.SHOT)
		w.s.put_u8(SHOTS.find(p["kind"]))
		w.s.put_u8(1 if p["own"] == "hero" else 0)
		for x in [p["pos"].x, p["pos"].y, p["vel"].x, p["vel"].y, p["life"], p.get("lift", 0.0)]:
			w.s.put_float(x)
		net.say(w)


func on_shot(g, l) -> bool:
	var kind: int = l.u8()
	var thief: bool = l.u8() == 1
	var side: float = maxf(net.Lanes.SIZE.x, net.Lanes.SIZE.y) * TS
	var pos := Vector2(l.num(-500.0, side), l.num(-500.0, side))
	var vel := Vector2(l.num(-1500.0, 1500.0), l.num(-1500.0, 1500.0))
	var life: float = l.num(0.0, 3.0)
	var lift: float = l.num(0.0, 200.0)
	if not l.done() or kind >= SHOTS.size() or g.projs.size() > 200:
		return false
	if not arena(g):
		return true
	# выстрел друга только видно: попал он или нет, решил его компьютер. Стрела стражи ранит по-настоящему
	g.projs.append({"pos": pos, "vel": vel, "dmg": 0 if thief else 1, "own": "friend" if thief else "enemy", "kind": SHOTS[kind], "life": life, "lift": lift, "pierced": null, "net": true})
	return true
