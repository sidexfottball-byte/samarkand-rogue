extends RefCounted
# Зал босса на двоих. Бой ведёт тот, кто вошёл раньше: босс, его удары и люди живут на его компьютере.
# Второй видит того же босса и те же красные отметки, ранят они его на его экране, а его удары уходят ведущему.
# Ведущий упал или вышел: босс остаётся у второго с той же жизнью.
const RATE := 0.05
const STALE := 0.9            # писем нет дольше: дальше бой мой
const STEPS := ["talk", "walk", "rest", "dizzy", "greed", "chain", "throw", "relight", "cut", "flash", "aim", "dash", "slash", "lunge", "smoke", "behind", "warm", "beam", "stars", "guard", "spikes", "slip", "paw", "feint", "crouch", "leap", "land", "still", "tear", "shrug", "vz_r", "vz_l", "vz_slam", "vz_hold", "vz_jab", "vz_spin", "vz_fan", "vz_vortex", "kr_a", "kr_b", "kr_fake", "kr_kick", "kr_ring", "kr_sand", "kr_back", "kr_yank", "kr_slide", "kr_storm", "gd_p1", "gd_p2", "gd_bite", "gd_rear", "gd_bite2", "gd_pounce", "gd_leash", "gd_yank", "gd_sweep", "gd_shake", "gd_tear", "gd_lunge", "gd_worry", "gd_reel", "gd_toss", "gd_brake", "ow_rise", "ow_aim", "ow_dive", "ow_land", "ow_gust", "ow_sky", "ow_burn", "ow_fall", "ow_hunt", "ow_swoop", "em_cut", "em_back", "em_thrust", "em_leap", "em_land", "em_chess", "em_stance", "em_duel", "em_broken"]
const SHAPES := ["circle", "cone", "line"]
const THINGS := ["boss_coffer", "boss_wick", "boss_mirror", "boss_winch"]      # что в зале можно тронуть
const STYLES := ["guard", "bandit", "shield", "emir"]      # emir — тени Зулмат-бека
const MARKS := 14
const MEN := 5
enum Kind {STATE, HIT, TOUCH, TRICK, PARRY, GRAB, STAR, DUEL}
enum Is {OUT = 1, HOWLS = 2, TWICE = 4, SNIFFS = 8, DARK = 16, MOVING = 32, OPEN = 64, FLASH = 128}
enum Mark {STAR = 1, BAG = 2, LIGHT = 4, SAFE = 8, SHADE = 16, JAWS = 32, LOW = 64, SPIKES = 128}
enum Man {DEAD = 1, MOVING = 2, WINDUP = 4, SWING = 8}

var net
var send_t := 0.0
var quiet := 0.0              # сколько молчит ведущий
var sent := []                # жизнь босса и людей, какой её прислали: разница — мои удары
var goal := []                # куда они идут: [откуда, куда, доля]


func _init(n) -> void:
	net = n


func drop() -> void:
	quiet = 99.0


# мы оба в одном зале, и бой там общий
func both(g) -> bool:
	var F: Dictionary = g.Bosses.F
	return not F.is_empty() and g.houses.on and net.there and net.ghost != null and net.seen_by(g)


func following(g) -> bool:
	return g.Bosses.F.get("far", false)


# босс гонится за другом: его шаг считается так, будто на месте вора друг
func prey(g) -> bool:
	return both(g) and not following(g) and g.Bosses.F.get("prey", false) and not net.ghost.dead and net.ghost.hide == null


func things(g) -> Array:
	return g.props.filter(func(p): return p["name"] in THINGS)


# ---------- ведущий рассказывает ----------

func tick(g, dt: float) -> void:
	var F: Dictionary = g.Bosses.F
	if F.is_empty():
		return
	if following(g):
		quiet += dt
		if quiet > STALE and F["over"] == "" or not net.there:
			_take(g)
			return
		_blows(g)
		return
	if not both(g):
		return
	send_t -= dt
	if send_t > 0.0:
		return
	send_t = RATE
	var e = F["e"]
	var p = net.Pen.new(net.Msg.BOSS)
	var s: StreamPeerBuffer = p.s
	s.put_u8(Kind.STATE)
	s.put_u8(g.Bosses.LIST.keys().find(F["key"]))
	s.put_float(F["t"])
	s.put_u8(maxi(0, STEPS.find(F["step"])))
	s.put_half(clampf(F["st"], 0.0, 900.0))
	s.put_half(clampf(F["rest"], 0.0, 60.0))
	s.put_u8(int(F["phase"]))
	s.put_u8(["", "force", "trick"].find(F["over"]))
	s.put_u8((Is.OUT if F.get("out", false) else 0) | (Is.HOWLS if F.get("howls", false) else 0) | (Is.TWICE if F.get("twice", false) else 0) | (Is.SNIFFS if F.get("sniffs", false) else 0)
		| (Is.DARK if F["dark"] > 0.0 else 0) | (Is.MOVING if e.moving else 0) | (Is.OPEN if F.get("open", false) else 0) | (Is.FLASH if e.flash > 0.0 else 0))
	s.put_half(-9.0 if F["beam"] == -1.0 else wrapf(F["beam"], -PI, PI))
	s.put_half((F.get("dir", Vector2.DOWN) as Vector2).angle())
	s.put_u8(clampi(int(F.get("left", 0)), 0, 255))
	s.put_half(clampf(F.get("lamp_s", 0.0), 0.0, 99.0))
	_body(s, e, 0)
	var men: Array = F["men"].slice(0, MEN)
	s.put_u8(men.size())
	for m in men:
		s.put_u8(maxi(0, STYLES.find(m.style)))
		_body(s, m, (Man.DEAD if m.dead or m.gone else 0) | (Man.MOVING if m.moving else 0) | (Man.WINDUP if m.windup > 0.0 else 0) | (Man.SWING if m.swing > 0.0 else 0))
	var bits := 0
	var list := things(g)
	for k in mini(8, list.size()):
		if list[k]["kind"] == "use":
			bits |= 1 << k
	s.put_u8(bits)
	var marks: Array = F["marks"].slice(0, MARKS)
	s.put_u8(marks.size())
	for m in marks:
		s.put_u8(m["id"])
		s.put_u8(SHAPES.find(m["kind"]))
		s.put_u8((Mark.STAR if m.get("star", false) else 0) | (Mark.BAG if m.has("bag") else 0) | (Mark.LIGHT if m.get("light", false) else 0) | (Mark.SAFE if m.get("dmg", 1) == 0 else 0)
			| (Mark.SHADE if m.get("shade", false) else 0) | (Mark.JAWS if m.get("jaws", false) else 0) | (Mark.LOW if m.get("low", false) else 0) | (Mark.SPIKES if m.get("spikes", false) else 0))
		_spot(s, m["at"])
		s.put_half((m.get("dir", Vector2.RIGHT) as Vector2).angle())
		s.put_half(m.get("len", m.get("r", 0.0)))
		s.put_half(2.0 if m.get("heavy", false) else m.get("half", m.get("wide", 0.0)))      # у круга это поле свободно: «тяжёлый» удар
		s.put_half(m["t"])
		s.put_half(m["max"])
	net.far.send(1, s.data_array, 0)


func _spot(s: StreamPeerBuffer, v: Vector2) -> void:
	s.put_float(v.x)
	s.put_float(v.y)


func _body(s: StreamPeerBuffer, e, bits: int) -> void:
	_spot(s, e.pos)
	s.put_half(wrapf(e.face, -PI, PI))
	s.put_u8(clampi(e.hp, 0, 255))
	s.put_u8(bits)


func _read_body(l) -> Dictionary:
	return {"pos": _read_spot(l), "face": l.half(-3.2, 3.2), "hp": l.u8(), "bits": l.u8()}


func _read_spot(l) -> Vector2:
	return Vector2(l.num(-60000.0, 60000.0), l.num(-60000.0, 60000.0))


# ---------- письма ----------

func on_boss(g, l) -> bool:
	match l.u8():
		Kind.STATE:
			return _on_state(g, l)
		Kind.HIT:
			var n: int = l.u8()
			var dmg: int = l.u8()
			if not l.done() or n > MEN or dmg < 1:
				return false
			if both(g) and not following(g) and g.Bosses.F["over"] == "":
				var e = g.Bosses.F["e"] if n == 0 else (g.Bosses.F["men"][n - 1] if n <= g.Bosses.F["men"].size() else null)
				if e != null and not e.dead and not e.gone:
					e.hp -= mini(dmg, 30)
					e.flash = 0.18
					if e.hp <= 0:
						g._kill_enemy(e, false)
			return true
		Kind.TOUCH:
			var n: int = l.u8()
			if not l.done():
				return false
			if both(g) and not following(g) and g.Bosses.F["over"] == "" and n < things(g).size():
				var p: Dictionary = things(g)[n]
				if p["kind"] == "use":
					p["use"].call(g, p)
			return true
		Kind.TRICK:
			if not l.done():
				return false
			if both(g) and not following(g) and g.Bosses.F["over"] == "":
				g.Bosses._win(g, "trick")
			return true
		Kind.PARRY:
			if not l.done():
				return false
			if both(g) and not following(g) and g.Bosses.F["step"] == "guard":
				g.Bosses.F["parry"] = true
			return true
		Kind.GRAB:
			if not l.done():
				return false
			if both(g) and not following(g) and g.Bosses.F["over"] == "" and g.Bosses.F.get("key", "") == "registan":
				g.Bosses.Hound.seize(g.Bosses, g, g.Bosses.F["e"], 1)
			return true
		Kind.STAR:
			var k: int = l.u8()
			if not l.done() or k >= 5:
				return false
			if both(g) and not following(g) and g.Bosses.F["over"] == "" and g.Bosses.F["step"] in g.Bosses.Owl.SKY:
				g.Bosses.F["left"] = int(g.Bosses.F.get("left", 0)) | (1 << k)
			return true
		Kind.DUEL:      # друг отбил удар в поединке
			var k: int = l.u8()
			if not l.done() or k >= 3:
				return false
			if both(g) and not following(g) and g.Bosses.F["over"] == "" and g.Bosses.F["step"] == "em_duel":
				g.Bosses.F["left"] = int(g.Bosses.F.get("left", 0)) | (1 << k)
			return true
	return false


func _on_state(g, l) -> bool:
	var B = g.Bosses
	var q := {"key": l.u8(), "t": l.num(0.0, 1.0e6), "step": l.u8(), "st": l.half(0.0, 901.0), "rest": l.half(0.0, 61.0), "phase": l.u8(), "over": l.u8(), "is": l.u8(),
		"beam": l.half(-9.1, 3.2), "dir": l.half(-3.2, 3.2), "left": l.u8(), "lamp": l.half(0.0, 100.0), "e": _read_body(l), "men": [], "marks": []}
	var n: int = l.u8()
	if not l.ok or q["key"] >= B.LIST.size() or q["step"] >= STEPS.size() or q["phase"] > 3 or q["over"] > 2 or n > MEN:
		return false
	for k in n:
		var style: int = l.u8()
		var m := _read_body(l)
		if style >= STYLES.size():
			return false
		m["style"] = STYLES[style]
		q["men"].append(m)
	q["bits"] = l.u8()
	n = l.u8()
	if n > MARKS:
		return false
	for k in n:
		var m := {"id": l.u8(), "kind": l.u8(), "is": l.u8(), "at": _read_spot(l), "dir": l.half(-3.2, 3.2), "a": l.half(0.0, 2000.0), "b": l.half(0.0, 500.0), "t": l.half(0.0, 60.0), "max": l.half(0.0, 60.0)}
		if not l.ok or m["kind"] >= SHAPES.size():
			return false
		q["marks"].append(m)
	if not l.done():
		return false
	var F: Dictionary = B.F
	if not both(g) or B.LIST.keys()[q["key"]] != F["key"] or F["over"] != "":
		return true
	if not following(g):
		if q["t"] < F["t"] or q["t"] == F["t"] and net.role == net.HOST:
			return true              # я тут дольше: веду я
		_give(g)
	_put(g, q)
	return true


# бой ведёт друг: свой босс становится куклой, своих людей босса убираем
func _give(g) -> void:
	var F: Dictionary = g.Bosses.F
	F["far"] = true
	F["prey"] = false
	F["marks"] = []
	for m in F["men"]:
		m.gone = true
	F["men"] = []
	sent = [F["e"].hp]
	goal = [[F["e"].pos, F["e"].pos, 1.0]]


# ведущего нет: дальше веду я, с той же жизнью босса
# друг вёл бой и вышел из игры: веду я
func widow(g) -> void:
	if following(g):
		_take(g)


func _take(g) -> void:
	var F: Dictionary = g.Bosses.F
	F["far"] = false
	for m in F["men"]:
		if not m.dead and not m.gone:
			m.job = {}
	if F["over"] == "":
		F["beam"] = -1.0
		g.Bosses._rest(0.8)


func _put(g, q: Dictionary) -> void:
	var B = g.Bosses
	var F: Dictionary = B.F
	var e = F["e"]
	quiet = 0.0
	F["t"] = q["t"]
	F["dir"] = Vector2.from_angle(q["dir"])
	F["left"] = q["left"]
	F["rest"] = q["rest"]
	if q["phase"] > F["phase"]:
		F["phase"] = q["phase"]
		B._turn(g, e)
	F["howls"] = q["is"] & Is.HOWLS != 0
	F["out"] = q["is"] & Is.OUT != 0
	F["twice"] = q["is"] & Is.TWICE != 0
	F["sniffs"] = q["is"] & Is.SNIFFS != 0
	if (F["dark"] > 0.0) != (q["is"] & Is.DARK != 0):
		B._dark(g, q["is"] & Is.DARK != 0)
	if q["beam"] < -8.0:
		F["beam"] = -1.0
	else:
		if F.has("ray") and q["st"] > 0.1:
			F["turn"] = signf(angle_difference(F["ray"], q["beam"]))
		F["ray"] = q["beam"]
		F["beam"] = q["beam"]
	if F["key"] == "palace":
		_lamp(g, q["lamp"], q["is"] & Is.OPEN != 0)
	elif F["key"] == "observatory":      # то же поле: сколько замыкается созвездие
		F["lamp_s"] = q["lamp"]
	var step: String = STEPS[q["step"]]
	var fresh: bool = step != F["step"] or q["st"] + 0.15 < F["st"]
	F["step"] = step
	F["st"] = q["st"]
	if fresh:
		_echo(g, step)
	e.moving = q["is"] & Is.MOVING != 0
	if q["is"] & Is.FLASH and e.flash <= 0.0:
		e.flash = 0.1
	_steer(e, q["e"], 0)
	for k in q["men"].size():
		_man(g, k, q["men"][k])
	var list := things(g)
	for k in mini(8, list.size()) if q["over"] == 0 else 0:      # победа закрывает их сама (_win), без звона монет
		_thing(g, list[k], k, q["bits"] & (1 << k) != 0)
	_marks(g, q["marks"])
	if q["over"] > 0:
		F["marks"] = []
		B._win(g, ["", "force", "trick"][q["over"]])


# люстра: падает и поднимается у обоих вместе
func _lamp(g, s: float, open: bool) -> void:
	var F: Dictionary = g.Bosses.F
	if open and not F.get("open", false):
		F["open"] = true
		F["winch"]["label"] = "Уронить люстру"
		g._sfx("unlock", null, 0.0)
	if s == 0.0 and F["lamp_s"] > 0.0 or s > 0.0 and absf(s - F["lamp_s"]) > 0.2:
		if s == 0.0:
			F["lamp_up"] = 0.0
			F["fell"] = false
		F["lamp_s"] = s


func _steer(e, r: Dictionary, k: int) -> void:
	var gap: float = e.pos.distance_to(r["pos"])
	goal[k] = [e.pos if gap < 260.0 else r["pos"], r["pos"], 0.0 if gap < 260.0 else 1.0, r["face"]]
	if goal[k][2] == 1.0:
		e.pos = r["pos"]
	if e.hp >= sent[k]:      # мой удар ещё не послан — не затираем
		e.hp = maxi(1, r["hp"])
		sent[k] = e.hp


func _man(g, k: int, r: Dictionary) -> void:
	var F: Dictionary = g.Bosses.F
	if k >= F["men"].size():
		var m = g.Places.gang(g, 0.0, 0.0, [])
		if m == null:
			m = g.enemies[-1]
		m.pos = r["pos"]
		m.style = r["style"]
		m.hp = maxi(1, r["hp"])
		m.robbed = true
		m.loot = 0
		m.armed = false
		m.wid = "spear" if r["style"] == "guard" else "dagger"
		if r["style"] == "shield":      # рыцари менялы: со щитом и булавой, как у ведущего
			m.type = "shield"
			m.wid = "mace"
			m.armed = true
		m.state = "chase"
		m.job = {"brain": _puppet, "bossy": true, "end": _felled}
		if r["style"] == "emir":
			m.job["draw"] = g.Bosses._draw_shade
			m.wid = "sabre"
		F["men"].append(m)
		sent.append(m.hp)
		goal.append([m.pos, m.pos, 1.0, r["face"]])
	var m = F["men"][k]
	if m.dead or m.gone:
		return
	if r["bits"] & Man.DEAD:
		m.job.erase("end")
		g._kill_enemy(m, false)
		return
	m.moving = r["bits"] & Man.MOVING != 0
	m.windup = 0.3 if r["bits"] & Man.WINDUP else 0.0
	m.swing = 0.15 if r["bits"] & Man.SWING else 0.0
	m.atk_dir = Vector2.from_angle(r["face"])
	_steer(m, r, k + 1)


func _puppet(g, m, dt: float) -> void:
	_walk(m, g.Bosses.F["men"].find(m) + 1, dt)


func _felled(_g, m) -> void:
	m.hp = 0      # упадёт, когда ведущий подтвердит


func _walk(e, k: int, dt: float) -> void:
	if k < 0 or k >= goal.size():
		return
	var o: Array = goal[k]
	o[2] = minf(1.0, o[2] + dt / (RATE * 1.4))
	e.pos = (o[0] as Vector2).lerp(o[1], o[2])
	if o.size() > 3:
		e.face = lerp_angle(e.face, o[3], minf(1.0, dt * 16.0))


# мозг куклы: зовёт bosses.gd вместо своего
func follow(g, e, dt: float) -> void:
	_walk(e, 0, dt)
	e.state = "chase"
	var F: Dictionary = g.Bosses.F
	if F["step"] == "warm" and F["beam"] != -1.0:
		e.face = F["beam"]
	if F["step"] == "beam" and F["beam"] != -1.0:      # между письмами луч ведём сами, иначе он прыгает
		F["beam"] += dt * F.get("turn", 0.0) * (1.25 if F["phase"] == 1 else 1.7)
		e.face = F["beam"]


# мои удары по боссу и его людям решает ведущий
func _blows(g) -> void:
	var F: Dictionary = g.Bosses.F
	if F["over"] != "":
		return
	var all: Array = [F["e"]] + F["men"]
	for k in mini(all.size(), sent.size()):
		var dmg: int = sent[k] - all[k].hp
		if dmg <= 0:
			continue
		sent[k] = all[k].hp
		var p = net.Pen.new(net.Msg.BOSS)
		p.s.put_u8(Kind.HIT)
		p.s.put_u8(k)
		p.s.put_u8(clampi(dmg, 1, 255))
		net.say(p)


# тронул сундук, фитиль или зеркало: true — решит ведущий
func asks(g, p: Dictionary) -> bool:
	if not following(g):
		return false
	var s = net.Pen.new(net.Msg.BOSS)
	s.s.put_u8(Kind.TOUCH)
	s.s.put_u8(maxi(0, things(g).find(p)))
	net.say(s)
	return true


# ударил по клинку, которым он закрылся: ответный удар начнёт ведущий
# гость попался в пасть
func grab(g) -> void:
	if following(g):
		var s = net.Pen.new(net.Msg.BOSS)
		s.s.put_u8(Kind.GRAB)
		net.say(s)


# гость разбил звезду созвездия
func star(g, k: int) -> void:
	if following(g):
		var s = net.Pen.new(net.Msg.BOSS)
		s.s.put_u8(Kind.STAR)
		s.s.put_u8(k)
		net.say(s)


func duel(g, k: int) -> void:
	if following(g):
		var s = net.Pen.new(net.Msg.BOSS)
		s.s.put_u8(Kind.DUEL)
		s.s.put_u8(k)
		net.say(s)


func parry(g) -> void:
	if following(g):
		var s = net.Pen.new(net.Msg.BOSS)
		s.s.put_u8(Kind.PARRY)
		net.say(s)


func tricks(g) -> bool:
	if not following(g):
		return false
	var s = net.Pen.new(net.Msg.BOSS)
	s.s.put_u8(Kind.TRICK)
	net.say(s)
	return true


# ---------- что при этом слышно и видно ----------

func _thing(g, p: Dictionary, k: int, fit: bool) -> void:
	if (p["kind"] == "use") == fit:
		return
	p["kind"] = "use" if fit else "deco"
	match p["name"]:
		"boss_mirror":
			p["set"] = 0.0 if fit else 7.0
			g._sfx("creak", p["pos"], 0.0)
		"boss_coffer":
			p["cols"] = []
			g._sfx("coins", p["pos"], 2.0)
			g._fx_coins(p["pos"])
		"boss_wick":
			var lamp := 0 if k == 0 else 3
			var o: Vector4 = g.lamps[lamp]
			o.w = 0.05 if not fit else (0.5 if g.Bosses.F["dark"] > 0.0 else 1.0)
			g.lamps[lamp] = o
			g.Relight.lamp(g, lamp)
			if not fit:
				g._sfx("quench", p["pos"], 0.0)


func _echo(g, step: String) -> void:
	var B = g.Bosses
	var F: Dictionary = B.F
	var e = F["e"]
	F["hit"] = false
	if F.get("beast", false):
		B.Captive.echo(B, g, e, step)
		return
	match step:
		"dizzy":
			var word: String = {"bazaar": "Собирает монеты", "registan": "Тычет фонарём в фитиль", "slums": "", "observatory": "Ослеп", "palace": ""}[F["key"]]
			B._dizzy(g, e, F["rest"], word)
			if F["key"] == "observatory":
				g.fx.fire_hit(e.pos, false)
		"dash":
			B.Arcs.rush(g, e, F["key"], F["dir"], 0.72 if F["key"] != "palace" else 0.48)
		"spikes":
			g._sfx("scrape", null, 0.0)
		"guard":
			g._sfx("clash", e.pos, -6.0)
		"lunge":
			g._sfx("sw_blade", e.pos, 0.0, 0.1)
			B.Arcs.rush(g, e, F["key"], F["dir"], 0.36)
		"gd_sweep":
			g._sfx("chain", e.pos, 2.0)
			g._float("Цепь!", e.pos + Vector2(-24, -130), Color("ffb080"))
		"gd_yank":
			g.shake = 0.5
			g._sfx("chain", e.pos, 4.0)
			g._sfx("crash", e.pos, -2.0)
			g._float("Цепь натянулась!", e.pos + Vector2(-60, -130), Color("ffe08a"))
		"ow_rise":
			g._sfx("leap", e.pos, 2.0, 0.05)
		"ow_dive":
			g._sfx("sw_heavy", e.pos, 2.0, 0.1)
		"ow_gust":
			g._sfx("sw_light", e.pos, 2.0, 0.1)
		"ow_sky":
			if float(F.get("lamp_s", 0.0)) < 0.5:      # не после рывка за беглецом
				g._sfx("shout", e.pos, -2.0)
				g._float("Бей по звёздам!", B.Owl.center(B, g) + Vector2(-72, -60), Color("fff6dc"))
		"ow_hunt":
			g._float("Из круга не уйти!", B.Owl.center(B, g) + Vector2(-84, -60), Color("ffd0a0"))
		"ow_swoop":
			g._sfx("sw_heavy", e.pos, 2.0, 0.1)
		"em_leap":
			g._sfx("leap", e.pos, 0.0, 0.05)
		"em_land":
			g.shake = 0.45
			g._sfx("crash", e.pos, 0.0)
		"em_chess":
			g._sfx("shout", e.pos, -2.0)
			g._float("Шах!", e.pos + Vector2(-24, -130), Color("ffe08a"))
		"em_stance":
			g._sfx("clash", e.pos, -2.0)
			g._float("Сразимся, вор!", e.pos + Vector2(-70, -130), Color("ffe08a"))
		"em_broken":
			g._sfx("good", null, -4.0)
			g._float("Не может быть!", e.pos + Vector2(-80, -165), Color("9fe8c8"))
		"ow_fall":
			g._sfx("good", null, 0.0)
			g._float("Небо рухнуло!", e.pos + Vector2(-70, -150), Color("9fe8c8"))
		"gd_brake":
			g._sfx("chain", e.pos, 2.0)
			g._float("Учуял подвох!", e.pos + Vector2(-60, -130), Color("ffd0a0"))
		"gd_lunge":
			g._float("Хватает!", e.pos + Vector2(-34, -130), Color("ff8a6a"))
		"gd_worry":
			g._sfx("body", e.pos, 4.0)
			g._sfx("bark", e.pos, 2.0)
			g.shake = 0.35
		"gd_reel":
			g._sfx("bark", e.pos, 4.0)
			if int(F.get("left", 0)) != 1:
				g._float("Разжал!", e.pos + Vector2(-30, -140), Color("9fe8c8"))
		"gd_toss":
			g._sfx("sw_heavy", e.pos, 0.0, 0.1)
		"gd_tear":
			g._sfx("chain", e.pos, 4.0)
		"gd_shake":
			g._float("Отряхивается!", e.pos + Vector2(-50, -130), Color("ffd0a0"))
		"smoke":
			B._puff(g, e, 16)
			g._sfx("hit_smoke", e.pos, 0.0)
		"behind":
			e.pos = goal[0][1]
			goal[0][2] = 1.0
			B._puff(g, e, 10)
		"warm":
			g._sfx("fire_hit", e.pos, -4.0)


func _marks(g, list: Array) -> void:
	var B = g.Bosses
	var F: Dictionary = B.F
	var ids := {}
	for r in list:
		ids[r["id"]] = r
	F["marks"] = F["marks"].filter(func(m): return ids.has(m["id"]) or m["max"] - m["t"] < 0.12)      # отметку сняли: босс оглушён
	for m in F["marks"]:
		ids.erase(m["id"])
	var now: float = F["t"]
	var done: Dictionary = F.get_or_add("done", {})
	for id in ids:
		var r: Dictionary = ids[id]
		if now - done.get(id, -99.0) < 6.0:      # уже сработала
			continue
		done[id] = now
		var dir := Vector2.from_angle(r["dir"])
		var bits: int = r["is"]
		var m := {"id": r["id"], "at": r["at"], "max": r["max"], "dmg": 0 if bits & Mark.SAFE else 1}
		match SHAPES[r["kind"]]:
			"circle":
				m["r"] = r["a"]
				if r["b"] > 1.5:
					m["dmg"] = 2
					m["heavy"] = true
			"cone": m.merge({"dir": dir, "len": r["a"], "half": r["b"]})
			"line": m.merge({"dir": dir, "len": r["a"], "wide": r["b"]})
		for o in [[Mark.STAR, "star"], [Mark.LIGHT, "light"], [Mark.SHADE, "shade"], [Mark.JAWS, "jaws"], [Mark.LOW, "low"], [Mark.SPIKES, "spikes"]]:
			if bits & o[0]:
				m[o[1]] = true
		if bits & Mark.BAG:
			m["bag"] = F["e"].pos
		if m.get("star", false):
			m["done"] = B._star_down.bind(g)
		elif m.has("bag"):
			m["done"] = B._bag_down.bind(g)
		elif m.get("spikes", false):
			m["done"] = func(_q): g.shake = 0.3
		elif m["dmg"] > 0:
			m["done"] = func(q): B._swing(g, F["e"], q.get("dir", (g.hero.pos - F["e"].pos).normalized()), q)
		if m.get("light", false):
			m["caught"] = B._blind.bind(g)
		if m["dmg"] == 0 and SHAPES[r["kind"]] == "cone" and F["key"] == "slums":      # горсть песка: в глаза и мне
			m["caught"] = B.Buran._blind.bind(g)
			m["done"] = func(q): B.Buran._sand(g, F["e"], q)
		B.mark(g, SHAPES[r["kind"]], m)
		m["t"] = r["t"]
