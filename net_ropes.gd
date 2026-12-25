extends RefCounted
# Канаты на двоих (ropes.gd). Где друг на канате, едет в его позе; где стражник — в записи о стражнике.
# Обрубил или столкнул: короткое письмо. Падают те, кого ведёт этот компьютер, остальные придут в записях.
enum Kind {CUT, KNOCK, BOUNCE, HOP}

var net
var tall := {}               # стражник-кукла -> высота, к которой он идёт


func _init(n) -> void:
	net = n


# ---------- друг ----------

func write(h, s: StreamPeerBuffer) -> void:
	var q = h.rope
	if q == null or q["r"] == null:
		s.put_u8(0)
		return
	s.put_u8(int(q["r"]["i"]) + 1)
	s.put_u8(int(q["phase"]) | int(q["from"]) << 4)
	s.put_half(clampf(q["up"], 0.0, 200.0))
	s.put_half(clampf(q["u"], -50.0, 2000.0))
	s.put_half(clampf(q["w"], 0.0, 1.0))


# пусто — друг на земле
func read(l) -> Dictionary:
	var n: int = l.u8()
	if n == 0:
		return {}
	var q := {"i": n - 1, "bits": l.u8(), "up": l.half(0.0, 201.0), "u": l.half(-51.0, 2001.0), "w": l.half(0.0, 1.0)}
	if q["i"] >= _count() or q["bits"] & 15 > 5 or q["bits"] >> 4 > 1:
		l.ok = false
		return {}
	return q


func put(h, got: Dictionary) -> void:
	var r = _by().get(got.get("i", -1))
	if got.is_empty() or r == null:
		h.rope = null
		return
	var was: float = h.rope["up"] if h.rope != null else got["up"]
	h.rope = {"r": r, "phase": got["bits"] & 15, "from": got["bits"] >> 4, "up": lerpf(was, got["up"], 0.7), "u": got["u"], "w": got["w"], "t": 0.0}


func _count() -> int:
	return preload("res://ropes.gd").count()


func _by() -> Dictionary:
	return preload("res://ropes.gd").by


# ---------- стража ----------

func write_man(s: StreamPeerBuffer, q: Dictionary) -> void:
	s.put_u8(int(q["i"]))
	s.put_u8(int(q["phase"]) | int(q["side"]) << 4)
	s.put_half(clampf(q["up"], 0.0, 200.0))
	s.put_half(clampf(q["w"], -10.0, 10.0))


func read_man(l) -> Dictionary:
	var q := {"i": l.u8(), "bits": l.u8(), "up": l.half(0.0, 201.0), "w": l.half(-10.1, 10.1)}
	if q["i"] >= _count() or q["bits"] & 15 > 5 or q["bits"] >> 4 > 1:
		l.ok = false
	return q


func put_man(g, e, got: Dictionary, jump: bool) -> void:
	if got.is_empty():
		if e.job.has("rope"):
			if e.job["rope"]["phase"] == g.Ropes.Phase.FALL and not jump:
				g.Ropes.splash(g, e, true)
			e.job.erase("rope")
		return
	var up: float = got["up"] if jump or not e.job.has("rope") else e.job["rope"]["up"]
	e.job["rope"] = {"i": got["i"], "phase": got["bits"] & 15, "side": got["bits"] >> 4, "up": up, "goal": got["up"], "w": got["w"], "u": e.pos.x - (_by()[got["i"]]["a"].x if _by().has(got["i"]) else 0.0), "t": 0.0, "hit": 1.0,
		"x0": e.pos.x, "to": e.pos.x, "top": up}


# кукла между письмами: высота идёт плавно
func follow(g, e, dt: float) -> void:
	if e.job.has("soaked"):
		g.Ropes.tick(g, e, dt)
	if e.job.has("rope"):
		var q: Dictionary = e.job["rope"]
		q["t"] += dt
		q["up"] = lerpf(q["up"], q.get("goal", q["up"]), minf(1.0, dt * 12.0))


# ---------- обрубили, столкнули ----------

func cut(i: int, side: int) -> void:
	_say(Kind.CUT, i, side)


func knock(e) -> void:
	_say(Kind.KNOCK, e.net, 0)


# навес: сколько прыжков он сегодня выдержал
func bounce(t: Dictionary) -> void:
	if t["prop"].has("net"):
		_say(Kind.BOUNCE, t["prop"]["net"], mini(t["n"], 9))


# один прыжок: у друга он прибавится к его счёту, даже если прыгнули вместе
func hop(t: Dictionary) -> void:
	if t["prop"].has("net"):
		_say(Kind.HOP, t["prop"]["net"], mini(9, t["n"]))


func _say(kind: int, a: int, b: int) -> void:
	if not net.there:
		return
	var p = net.Pen.new(net.Msg.ROPE)
	p.s.put_u8(kind)
	p.s.put_u32(a)
	p.s.put_u8(b)
	net.say(p)


func on_rope(g, l) -> bool:
	var kind: int = l.u8()
	var a: int = l.u32()
	var b: int = l.u8()
	if not l.done() or kind > Kind.HOP or b > (9 if kind in [Kind.BOUNCE, Kind.HOP] else 1):
		return false
	if kind == Kind.CUT:
		if a >= _count():
			return false
		if _by().has(a):
			g.Ropes.sever(g, _by()[a], b)
		return true
	if kind == Kind.BOUNCE or kind == Kind.HOP:
		for t in g.Tents.list:
			if t["prop"].get("net", 0) == a:
				t["n"] = mini(9, maxi(t["n"] + (1 if kind == Kind.HOP else 0), b))
				t["hit"] = g.time if kind == Kind.HOP else t["hit"]
				g.Ropes.wears(g, t["key"], int(t["day"]), t["n"])
				if t["n"] > g.Tents.MOST:
					t["torn"] = true
				if kind == Kind.HOP and g._in_view(t["pos"]):
					g._sfx("flap", t["pos"], 2.0, 0.1)
		return true
	var e = net.men.by_id.get(a)
	# столкнуть можно только того, кто на канате рядом с другом
	if e != null and e.job.has("rope") and not net.men.is_puppet(e) and net.ghost != null and e.pos.distance_to(net.ghost.pos) < 400.0:
		g.Ropes.shove(g, e)
	return true


# друг вошёл: какие канаты сегодня уже обрублены
func catch_up(g) -> void:
	for i in _by():
		if _by()[i]["cut"] and not _by()[i].get("perch", false):
			_say(Kind.CUT, i, _by()[i]["side"])
	for t in g.Tents.list:
		if t["n"] > 0:
			bounce(t)
