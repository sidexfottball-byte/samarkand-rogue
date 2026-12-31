extends RefCounted
# Мирная половина игры вдвоём: друг видит скандал из-за еды с людьми, которые вора хватают, слышит их слова,
# видит брошенное копьё, вора в бассейне, за чужим столом и мух над ним.
# Люди в скандале живут у того, кого они хватают. Друг получает готовые позы, а своих таких же людей на это время не рисует.
# Копьё едет в каждой позе вора: оно у друга либо летит, либо торчит, либо снова в руке, раздвоиться и пропасть ему негде.
const Javelin := preload("res://javelin.gd")
const Scandal := preload("res://scandal.gd")
const Svoe := preload("res://svoe.gd")
const RATE := 0.05
const STALE := 0.6            # писем нет дольше: люди вернулись к своим делам
const MAX := 7
const WORDS := 90
enum Kind {PEOPLE, SAY, SOUND}
const ANIMS := ["breathe", "stride", "dash", "steal", "point", "beckon", "smooth_stab", "smooth_slash", "crouch"]
const SOUNDS := ["shout", "thief", "body", "coin", "rustle"]
const STUCK := ["", "wall", "ground", "foe"]
enum Bit {DASH = 1, PIN = 2, FLASH = 4, STEP = 8}

var net
var cast := []                # люди друга: {style, home, from, pos, k, …}
var cast_t := 0.0             # сколько тишины
var send_t := 0.0
var told := false             # в прошлый раз кого-то слали
var spear := {}               # копьё друга: id, dir, pos, stuck, t, lift, goal
var swing := false            # друг прямо сейчас бросает
static var _styles: Array = []


func _init(n) -> void:
	net = n


func drop() -> void:
	cast = []
	spear = {}
	swing = false
	told = false


static func styles(g) -> Array:
	if _styles.is_empty():
		_styles = g.Pix.Hero3D.Crowd.HAND.keys()
		_styles.sort()
	return _styles


# ---------- в каждой позе вора: копьё ----------

const MAT := ["", "wood", "stone", "copper"]      # из чего брошенное копьё

func write(_g, s: StreamPeerBuffer) -> void:
	var o: Dictionary = Javelin.out
	if o.is_empty():
		s.put_u8(0)
		return
	s.put_u8(1 | (2 if o["swing"] else 0) | (4 if o["id"] == "my_spear" else 0) | STUCK.find(o["stuck"]) << 3 | maxi(0, MAT.find(String(o.get("mat", "")).get_slice("~", 0))) << 5)
	var look: PackedByteArray = String(o.get("mat", "")).substr(String(o.get("mat", "")).get_slice("~", 0).length() + 1).to_ascii_buffer()      # своя сборка и рисунок: "120304~0a1b2c3d4e" (svoe.gd)
	s.put_u8(look.size())
	s.put_data(look)
	s.put_float(o["pos"].x)
	s.put_float(o["pos"].y)
	s.put_half((o["dir"] as Vector2).angle())
	s.put_half(minf(o["t"], 9.0))
	s.put_u8(clampi(int(o["lift"]), 0, 255))


# пусто — письмо испорчено
func read(l) -> Dictionary:
	var b: int = l.u8()
	if b & 1 == 0:
		return {"on": false} if b == 0 and l.ok else {}
	var q := {"on": true, "swing": b & 2 != 0, "id": "my_spear" if b & 4 else "spear", "stuck": STUCK[b >> 3 & 3], "mat": MAT[b >> 5 & 3], "look": l.text(17),
		"pos": Vector2(l.num(-60000.0, 60000.0), l.num(-60000.0, 60000.0)), "dir": Vector2.from_angle(l.half(-3.2, 3.2)), "t": l.half(0.0, 9.1), "lift": float(l.u8())}
	var key: String = String(q["look"]).get_slice("~", 1) if "~" in q["look"] else ""
	q["look"] = Svoe.clean(String(q["look"]).get_slice("~", 0))
	if q["look"] != "":
		q["mat"] = (q["mat"] if q["mat"] != "" else "iron") + "~" + q["look"] + ("~" + key if Svoe.Card.is_key(key) and Svoe.Card.painted(key, "spear") else "")
	return q if l.ok and b < 128 else {}


func put(g, h, q: Dictionary) -> void:
	swing = q["on"] and q["swing"]
	if not q["on"]:
		if not spear.is_empty() and net.seen_by(g) and spear["stuck"] != "" and spear["pos"].distance_to(h.pos) < 120.0:
			g.fx.ring(h.pos + Vector2(0, -34), 8.0, 34.0, Color("ffe6b8"), 0.2, 4.0)
		spear = {}
		return
	if spear.is_empty() or spear["id"] != q["id"] or spear["stuck"] != "" and q["stuck"] == "":
		spear = q.duplicate()
		if q["stuck"] == "" or q["t"] < 0.4:      # только что бросил: пусть пролетит весь путь
			spear["stuck"] = ""
			spear["pos"] = h.pos + q["dir"] * 16.0
			spear["fly"] = {"pos": spear["pos"], "vel": q["dir"] * Javelin.SPEED, "dir": q["dir"]}
			spear["puff"] = 0.16
			if net.seen_by(g):
				net.as_ghost(g, func(): Javelin.tail(g, h, spear))
				g._sfx("throw", h.pos, 0.0)
	if q["stuck"] != "":
		spear["goal"] = q
		if spear["stuck"] != "":              # торчит: раненый с ним ходит
			for k in ["stuck", "pos", "lift"]:
				spear[k] = q[k]


func _fly(g, dt: float) -> void:
	if spear.is_empty():
		return
	spear["t"] += dt
	if spear["stuck"] != "":
		return
	var dir: Vector2 = spear["dir"]
	spear["pos"] += dir * Javelin.SPEED * dt
	spear["fly"]["pos"] = spear["pos"]
	if net.seen_by(g):
		Javelin.sparks(g, spear, dt)
	if spear.has("goal"):
		var q: Dictionary = spear["goal"]
		if (q["pos"] - spear["pos"]).dot(dir) <= 0.0 or q["t"] > 1.0:
			for k in ["stuck", "pos", "lift"]:
				spear[k] = q[k]
			spear["fly"]["pos"] = q["pos"]
			spear["t"] = 0.0
			if net.seen_by(g):
				Javelin.thud(g, spear)


# ---------- люди в скандале ----------

# кого сейчас видит друг: свалка, крикнувший торговец, вор у узелка в бане
func _crew(g) -> Array:
	var men := []
	if Scandal.on():
		men = Scandal.now["crew"].duplicate()
		var who = Scandal.now["who"]
		if not who in men and (Scandal.now["phase"] == "look" or who.state in ["shout", "grab"]):
			men.append(who)
	if g.houses.on:
		for e in g.houses.folk:      # помирились, а он ещё идёт к столу
			if e.job.has("row") and not e in men:
				men.append(e)
	if g.Bath.rob != null and not g.Bath.rob in men:
		men.append(g.Bath.rob)
	men.append_array(g.Sochki.crew())
	return men.filter(func(e): return not e.dead and e.stun <= 0.0 and not e.gone and e.style in styles(g)).slice(0, MAX)


func tick(g, dt: float) -> void:
	_fly(g, dt)
	cast_t += dt
	if cast_t > STALE or not net.seen_by(g):
		cast = []
	for q in cast:
		q["k"] = minf(1.0, q["k"] + dt / (RATE * 1.4))
		q["t"] += dt
	send_t -= dt
	if send_t > 0.0:
		return
	send_t = RATE
	var men := _crew(g) if net.seen_by(g) else []
	if men.is_empty() and not told:
		return
	var p = net.Pen.new(net.Msg.LIFE)
	p.s.put_u8(Kind.PEOPLE)
	p.s.put_u8(men.size())
	for e in men:
		var q: Dictionary = Scandal.look(g, e)
		p.s.put_u8(styles(g).find(e.style))
		var home: Vector2 = g.Meals.place(e)
		if home == Vector2.ZERO:            # прохожий: у друга такого нет, номер вместо места
			home = Vector2(-50000.0, float(e.get_instance_id() % 40000))
		p.s.put_float(home.x)
		p.s.put_float(home.y)
		p.s.put_float(e.pos.x)
		p.s.put_float(e.pos.y)
		p.s.put_half(wrapf(e.face, -PI, PI))
		p.s.put_u8(maxi(0, ANIMS.find(q["anim"])))
		p.s.put_u8(clampi(q["frame"], 0, 255))
		p.s.put_u8((Bit.DASH if q["legs"] == "dash" else 0) | (Bit.PIN if q["pin"] else 0) | (Bit.FLASH if e.flash > 0.0 else 0) | (Bit.STEP if q["step"] != Vector2.ZERO else 0))
		var step: Vector2 = q["step"].limit_length(20.0)
		p.s.put_half(step.x)
		p.s.put_half(step.y)
		p.s.put_u8(posmod(int(e.gait), 12))
		p.s.put_half(q["up"])
		p.s.put_half(q["pin_a"])
	if men.is_empty():
		net.say(p)              # «разошлись» должно дойти
	else:
		net.far.send(1, p.s.data_array, 0)
	told = not men.is_empty()


# слова над головой слышит и друг
func words(g, line: String, pos: Vector2, col: Color) -> void:
	if net.swapped or not net.seen_by(g):
		return
	var p = net.Pen.new(net.Msg.LIFE)
	p.s.put_u8(Kind.SAY)
	p.s.put_float(pos.x)
	p.s.put_float(pos.y)
	p.s.put_u32(col.to_rgba32())
	p.text(line.left(WORDS))
	net.say(p)


func sound(g, id: String, pos: Vector2) -> void:
	if net.swapped or not net.seen_by(g) or not id in SOUNDS:
		return
	var p = net.Pen.new(net.Msg.LIFE)
	p.s.put_u8(Kind.SOUND)
	p.s.put_u8(SOUNDS.find(id))
	p.s.put_float(pos.x)
	p.s.put_float(pos.y)
	net.say(p)


func on_life(g, l) -> bool:
	match l.u8():
		Kind.PEOPLE:
			return _on_people(g, l)
		Kind.SAY:
			var pos := Vector2(l.num(-60000.0, 60000.0), l.num(-60000.0, 60000.0))
			var col := Color.hex(l.u32())
			var line: String = l.text(WORDS)
			if not l.done() or line.length() > WORDS:
				return false
			if net.seen_by(g) and g.floaters.size() < 40:
				g._float(line, pos, Color(col, 1.0))
			return true
		Kind.SOUND:
			var n: int = l.u8()
			var pos := Vector2(l.num(-60000.0, 60000.0), l.num(-60000.0, 60000.0))
			if not l.done() or n >= SOUNDS.size():
				return false
			if net.seen_by(g):
				g._sfx(SOUNDS[n], pos, 0.0)
			return true
	return false


func _on_people(g, l) -> bool:
	var n: int = l.u8()
	if n > MAX:
		return false
	var got := []
	for k in n:
		var style: int = l.u8()
		var q := {"home": Vector2(l.num(-60000.0, 60000.0), l.num(-60000.0, 60000.0)), "pos": Vector2(l.num(-60000.0, 60000.0), l.num(-60000.0, 60000.0)), "face": l.half(-3.2, 3.2)}
		var anim: int = l.u8()
		q["frame"] = l.u8()
		var bits: int = l.u8()
		q["step"] = Vector2(l.half(-20.1, 20.1), l.half(-20.1, 20.1))
		q["gait"] = l.u8()
		q["up"] = l.half(0.0, 40.0)
		q["pin_a"] = l.half(-4.0, 4.0)
		if not l.ok or style >= styles(g).size() or anim >= ANIMS.size() or q["gait"] > 11:
			return false
		q["frame"] = mini(q["frame"], 24)
		q["style"] = styles(g)[style]
		q["anim"] = ANIMS[anim]
		q["legs"] = "dash" if bits & Bit.DASH else "stride"
		q["pin"] = bits & Bit.PIN != 0
		q["flash"] = bits & Bit.FLASH != 0
		if bits & Bit.STEP == 0:
			q["step"] = Vector2.ZERO
		q["from"] = q["pos"]
		q["k"] = 1.0
		q["t"] = 0.0
		for was in cast:             # тот же человек: плавно от прежнего места
			if was["home"].distance_to(q["home"]) < 1.0 and was["style"] == q["style"]:
				if was["pos"].distance_to(q["pos"]) < 120.0:
					q["from"] = at(was)
					q["k"] = 0.0
				q["t"] = was["t"]
				break
		got.append(q)
	if not l.done():
		return false
	cast = got
	cast_t = 0.0
	return true


static func at(q: Dictionary) -> Vector2:
	return (q["from"] as Vector2).lerp(q["pos"], q["k"])


# ---------- рисование ----------

# такой же человек есть и у меня: пока друг показывает его в деле, моего не видно
func twin(g, e) -> bool:
	if cast.is_empty() or e.job.has("row"):
		return false
	for q in cast:
		if q["style"] == e.style and q["home"].distance_to(g.Meals.place(e)) < 30.0:
			return true
	return false


func ents(g, list: Array) -> void:
	if not net.seen_by(g):
		return
	if not cast.is_empty():
		for k in range(list.size() - 1, -1, -1):
			if list[k][1] == "enemy" and twin(g, list[k][2]):
				list.remove_at(k)
		for q in cast:
			list.append([at(q).y, "net", q])
	if not spear.is_empty() and spear["stuck"] != "":
		list.append([spear["pos"].y + 1.0, "net", spear])


func draw(g, q: Dictionary) -> void:
	if q.has("stuck"):
		g.Pix.mat = q.get("mat", "")
		Javelin.stuck(g, g.world, q["stuck"], q["pos"], q["dir"], q["t"], q["lift"])
		g.Pix.mat = ""
	else:
		Scandal.body(g, g.world, q, at(q))


func draw_fly(g, c: CanvasItem) -> void:
	if not spear.is_empty() and spear["stuck"] == "" and net.seen_by(g):
		Javelin.flying(g, c, spear)


# друг целиком: в бассейне, за чужим столом или как обычно
func draw_friend(g) -> void:
	if g.Bosses.Hound.biting(g.Bosses) and not g.Bosses.Hound.held(g.Bosses):
		return      # друга держит зверь: рисуется у него в пасти (hound_fight.gd)
	net.as_ghost(g, func():
		if not g.Bath.draw_hero(g) and not g.Meals.draw_hero(g):
			g._draw_hero()
			g.hero.show["look"] = g.hero_look.duplicate()      # что нарисовано: по нему встают дуги и концы оружия (net_acts.gd)
		if g.hero.hide == null:
			g.Wash.draw(g, g.world))
