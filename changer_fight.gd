extends RefCounted
# Бой с менялой Абдулла-баем: он дерётся своими весами (коромысло, цепь, чаша с гирей).
#   Серия из трёх: взмах, взмах обратно, удар гирей сверху. Иногда третий с обманом: замер с весами над головой и ткнул вперёд.
#   Вплотную крутит весы по кругу. Издали швыряет мешки с серебром.
#   Бьёшь его без разбора: закрывается долговой книгой и толкает коромыслом.
#   Ниже половины жизни злится: быстрее, ещё «вихрь» и «россыпь» (через полосы монет можно перепрыгнуть).
#   На половине жизни зовёт двух рыцарей со щитами: спереди не пробить, заходи сбоку или бей тяжёлым.
# Удары видны на полу теми же красными отметками, что у всех боссов. Вдвоём: у гостя всё рисуется по имени шага и его времени.

# замах (в эту секунду бьёт) и сколько ещё держит позу после удара: [первая половина, вторая]
const WIND := {"vz_r": [0.66, 0.56], "vz_l": [0.58, 0.50], "vz_slam": [0.80, 0.70], "vz_hold": [0.42, 0.36], "vz_jab": [0.56, 0.48], "vz_spin": [0.78, 0.68], "vz_fan": [0.88, 0.78]}
const AFTER := {"vz_r": 0.20, "vz_l": 0.20, "vz_slam": 0.42, "vz_hold": 0.0, "vz_jab": 0.30, "vz_spin": 0.36, "vz_fan": 0.46}
const STRIKE := 0.13          # сам мах
const GUARD := 0.55
const VORTEX := 2.1
const HEAVY := 2              # гиря сверху бьёт вдвое


const KNIGHTS := 2
const KNIGHT_HP := 8


# два рыцаря со щитами с двух сторон зала (вдвоём их ставит ведущий, гость видит копии: net_boss.gd)
static func knights(B, g) -> void:
	if B.F.get("far", false):
		return
	for k in KNIGHTS:
		var u: Vector2 = B._u(g, 2.4 if k == 0 else 19.6, 7.0)
		var m = g._enemy("shield", u.x, u.y, [])
		m.gang = true      # бьются, а не берут под стражу
		m.style = "shield"
		m.hp = KNIGHT_HP
		m.robbed = true
		m.state = "chase"
		m.alert = 1.0
		m.last_seen = g.hero.pos
		m.jump = 0.45
		B.F["men"].append(m)
		g.fx.smoke(m.pos, 10, Color(0.8, 0.7, 0.6, 0.7))
	g._sfx("block", null, 0.0)


static func wind(F: Dictionary, step: String) -> float:
	return WIND[step][0 if F["phase"] == 1 else 1]


# ---------- голова ----------

static func think(B, g, e, dt: float, to: Vector2) -> void:
	var F: Dictionary = B.F
	var step: String = F["step"]
	match step:
		"walk": _walk(B, g, e, dt, to)
		"greed":
			if not F.has("got"):
				if B._go(g, e, F["greed"], 250.0, dt) or F["st"] > 2.0:
					F["got"] = F["st"]
					g._float("Собирает монеты", e.pos + Vector2(-60, -130), Color("ffe08a"))
					g._fx_coins(e.pos + Vector2(0, -10))
			elif F["st"] - F["got"] > 1.8:
				F.erase("got")
				B._to("walk")
		"guard":
			e.face = to.angle()
			if F["st"] >= GUARD:
				F["queue"] = []
				_start(B, g, e, "vz_jab", to)
		"vz_vortex":
			_vortex(B, g, e, dt, to)
		"rest":
			if to.length() < 150.0:      # отдувается, но не стоит столбом: пятится и держит весы
				B._go(g, e, e.pos - to.normalized() * 40.0, 70.0, dt)
			e.face = to.angle()
			if F["st"] > F["rest"]:
				B._to("walk")
		"throw":
			e.swing = 0.15
			e.face = to.angle()
			if F["st"] > 0.9 + 0.22 * (3 if F["phase"] == 1 else 5):
				_pause(B, 0.45)
		_:
			if WIND.has(step):
				_blow(B, g, e, dt, to)
			else:
				B._to("walk")


static func _pause(B, t: float) -> void:
	B.F["rest"] = t
	B._to("rest")


static func _walk(B, g, e, dt: float, to: Vector2) -> void:
	var F: Dictionary = B.F
	var far := to.length()
	var two: bool = F["phase"] > 1
	if far > 105.0:
		B._go(g, e, g.hero.pos, 142.0 if two else 112.0, dt)
	e.face = to.angle()
	var st: float = F["st"]
	if two and far < 340.0 and F["t"] >= F.get("big_at", 0.0):      # раз в несколько секунд большой приём, вблизи тоже
		if st <= 0.35:
			return
		F["big_at"] = F["t"] + 7.0
		F["big"] = int(F.get("big", 0)) + 1
		if int(F["big"]) % 2 == 1:
			F["spin_n"] = 0
			F["tick"] = 0.0
			B._to("vz_vortex")
			g._float("Вихрь!", e.pos + Vector2(-30, -130), Color("ffb060"))
		else:
			F["queue"] = []
			_start(B, g, e, "vz_fan", to)
		return
	if far < 150.0 and st > (0.18 if two else 0.34):
		_combo(B, g, e, to)
	elif st > (1.1 if two else 1.5) and far > 240.0:
		var n := 5 if two else 3
		for k in n:
			var spread := Vector2.ZERO if k == 0 else Vector2.from_angle(randf() * TAU) * randf_range(50.0, 130.0)
			B.mark(g, "circle", {"at": g.hero.pos + spread, "r": 60.0, "max": 0.9 + k * 0.22, "bag": e.pos, "cry": "sling" if k == 0 else "", "done": B._bag_down.bind(g)})
		B._to("throw")


# серия из двух или трёх; последний удар может обмануть
static func _combo(B, g, e, to: Vector2) -> void:
	var F: Dictionary = B.F
	if to.length() < 92.0 and randf() < 0.3:
		F["queue"] = []
		_start(B, g, e, "vz_spin", to)
		return
	var first := "vz_r" if randf() < 0.6 else "vz_l"
	var other := "vz_l" if first == "vz_r" else "vz_r"
	var last: Array = ["vz_slam"]
	if randf() < (0.45 if F["phase"] == 1 else 0.55):
		last = ["vz_hold", "vz_jab"]      # обман: замахнулся сверху, а ткнул вперёд
	var queue: Array = [other] + last
	if randf() < 0.25:
		queue = last.duplicate()
	F["queue"] = queue
	_start(B, g, e, first, to)


static func _start(B, g, e, step: String, to: Vector2) -> void:
	var F: Dictionary = B.F
	var d := to.normalized() if to.length() > 1.0 else Vector2.DOWN
	F["dir"] = d
	e.face = d.angle()
	B._to(step)
	var w := wind(F, step)
	match step:
		"vz_r", "vz_l":
			B.mark(g, "cone", {"at": e.pos + d * 14.0, "dir": d, "len": 132.0, "half": 0.9, "max": w, "done": func(m): B._swing(g, e, d, m)})
		"vz_slam":
			B.mark(g, "circle", {"at": e.pos + d * 92.0, "r": 72.0, "max": w, "dmg": HEAVY, "heavy": true, "cry": "sling", "done": func(m): _thud(B, g, e, m)})
		"vz_jab":
			B.mark(g, "line", {"at": e.pos, "dir": d, "len": 200.0, "wide": 40.0, "max": w, "done": func(m): B._swing(g, e, d, m)})
		"vz_hold":
			g._sfx("sw_heavy", e.pos, -8.0, 0.1)
		"vz_spin":
			B.mark(g, "circle", {"at": e.pos, "r": 120.0 if F["phase"] == 1 else 138.0, "max": w, "cry": "sw_heavy", "done": func(m): B._swing(g, e, d, m)})
		"vz_fan":
			for a: float in [-0.93, -0.31, 0.31, 0.93]:
				var way := d.rotated(a)
				B.mark(g, "line", {"at": e.pos + way * 30.0, "dir": way, "len": 310.0, "wide": 34.0, "max": w, "low": true, "cry": "sling" if a < -0.9 else "", "done": func(m): _coins(g, m)})


static func _blow(B, g, e, dt: float, to: Vector2) -> void:
	var F: Dictionary = B.F
	var step: String = F["step"]
	var w := wind(F, step)
	var st: float = F["st"]
	var d: Vector2 = F["dir"]
	if step == "vz_hold":
		if st >= w:
			F["queue"].pop_front()
			_start(B, g, e, "vz_jab", to)
		return
	e.swing = 0.2 if st > w and st < w + STRIKE else 0.0
	if st >= w and st < w + STRIKE and step in ["vz_r", "vz_l", "vz_jab"] and to.length() > 52.0:      # шагает в удар
		e.pos = g._slide(e.pos, d * (300.0 if step == "vz_jab" else 240.0) * dt, 14.0)
		e.moving = true
	if st >= w + AFTER[step]:
		var queue: Array = F.get("queue", [])
		if queue.is_empty():
			_pause(B, (0.8 if F["phase"] == 1 else 0.5) if step != "vz_fan" else 0.7)
		else:
			_start(B, g, e, queue.pop_front(), to)


static func _vortex(B, g, e, dt: float, to: Vector2) -> void:
	var F: Dictionary = B.F
	B._go(g, e, g.hero.pos, 128.0, dt)
	e.face = F["st"] * 13.0
	F["tick"] = float(F.get("tick", 0.0)) - dt
	if F["tick"] <= 0.0 and F["st"] < VORTEX - 0.5:
		F["tick"] = 0.52
		var d := to.normalized()
		B.mark(g, "circle", {"at": e.pos, "r": 92.0, "max": 0.46, "cry": "sw_heavy", "done": func(m):
			m["at"] = e.pos
			B._swing(g, e, d, m)})
	if F["st"] > VORTEX:
		_pause(B, 0.75)


static func _thud(B, g, e, m: Dictionary) -> void:
	var at: Vector2 = m["at"]
	g.shake = 0.45
	g._sfx("crash", at, -2.0)
	g.juice.dust(at, 14, Vector2.ZERO, 1.5)
	g.fx.smear.blast(g, at, 14.0, 84.0, Color("e8c070"), 0.26, 9.0, 0.0)
	g._float("Бам!", at + Vector2(-18, -70), Color("ffe08a"))
	if F_two(B):
		g._fx_coins(at)


static func F_two(B) -> bool:
	return B.F.get("phase", 1) > 1


static func _coins(g, m: Dictionary) -> void:
	var at: Vector2 = m["at"]
	var d: Vector2 = m["dir"]
	for k in 3:
		g._fx_coins(at + d * (60.0 + 100.0 * k))
	g.shake = 0.2
	g._sfx("coins", at, -4.0)


# ---------- бездумные клики ----------
# три удара подряд, пока он не бьёт (пять, пока бьёт): закрылся книгой, этот удар тоже мимо
static func blocks(B, g, e) -> bool:
	var F: Dictionary = B.F
	if F.get("far", false) or not (F["step"] in ["walk", "rest", "vz_r", "vz_l", "vz_hold"]):
		return false
	var taps: Array = F.get("taps", []).filter(func(x): return F["t"] - x < 1.9)
	taps.append(F["t"])
	F["taps"] = taps
	if taps.size() < (3 if F["step"] in ["walk", "rest"] else 5) or F["t"] < F.get("guard_at", 0.0):
		return false
	F["taps"] = []
	F["guard_at"] = F["t"] + (3.6 if F["phase"] == 1 else 2.6)
	F["marks"] = []
	F["queue"] = []
	B._to("guard")
	g._clash(e.pos + Vector2.from_angle(e.face) * 24.0 + Vector2.UP * 46.0, e.face)
	g._sfx("block", e.pos, 0.0)
	g._float("Записано в долг!", e.pos + Vector2(-66, -134), Color("ffe08a"))
	return true


# ---------- рисунок ----------

# поза на этом шаге: [движение, какая доля его прожита]
static func _pose(F: Dictionary, g) -> Array:
	var step: String = F["step"]
	var st: float = F["st"]
	if WIND.has(step):
		var w := wind(F, step)
		var u := 0.38 * clampf(st / (w * 0.72), 0.0, 1.0) if st < w else 0.38 + 0.62 * clampf((st - w) / 0.2, 0.0, 1.0)
		match step:
			"vz_hold": return ["vz_slam", 0.38 * clampf(st / (w * 0.6), 0.0, 1.0)]
			"vz_jab": return ["stab", clampf(st / w * 0.3, 0.0, 0.3) if st < w else 0.3 + 0.7 * clampf((st - w) / 0.22, 0.0, 1.0)]
			"vz_fan": return ["vz_slam", u]
			"vz_spin": return ["vz_r", u]
		return [step, u]
	if step == "guard":
		return ["vz_guard", clampf(st / 0.25, 0.0, 1.0)]
	if step == "vz_vortex":
		return ["vz_r", 0.55]
	if step == "greed" and F.has("got") or step == "greed" and F.get("far", false) and F["st"] > 1.0:
		return ["vz_slam", 0.85 + 0.12 * sin(g.time * 13.0)]
	return ["", 0.0]


static func _frames(anim: String) -> int:
	var hands: Dictionary = preload("res://art/people/grips.gd").HAND.get("changer", {})
	return hands[anim].size() / 10 if hands.has(anim) else 0


# где сейчас его ладонь на экране
static func _hand(g, e, anim: String, frame: int) -> Vector2:
	var hands: Dictionary = preload("res://art/people/grips.gd").HAND["changer"]
	var side: Array = g.Pix.Thief.facing(Vector2.from_angle(e.face))
	if not hands.has(anim):
		return e.pos + Vector2(0, -44)
	var all: PackedByteArray = hands[anim]
	var n := all.size() / 10
	var row := maxi(0, ["down", "se", "right", "ne", "up"].find(side[0]))
	var i := row * n + posmod(frame, n)
	var v := Vector2(all[i * 2] - 31.0, all[i * 2 + 1] - 60.0)
	if side[1]:
		v.x = -v.x
	return e.pos + v * 1.5 * 1.3


# куда смотрит коромысло (вектор на экране), насколько вытянуто и насколько чашу разнесло махом
static func _beam(F: Dictionary, e, t: float) -> Array:
	var step: String = F["step"]
	var st: float = F["st"]
	var a: float = (F.get("dir", Vector2.from_angle(e.face)) as Vector2).angle()
	var w := wind(F, step) if WIND.has(step) else 1.0
	var wu := smoothstep(0.0, 1.0, clampf(st / (w * 0.7), 0.0, 1.0))
	var su := smoothstep(0.0, 1.0, clampf((st - w) / STRIKE, 0.0, 1.0))
	var flat := func(x: float) -> Vector2: return Vector2(cos(x), sin(x) * 0.7)
	match step:
		"vz_r", "vz_l":
			var side := 1.0 if step == "vz_r" else -1.0
			var x := a + side * lerpf(1.2, 2.5, wu) if st < w else a + side * lerpf(2.5, -1.6, su)
			return [flat.call(x), 1.0, 0.35 + 0.65 * su, x]
		"vz_slam", "vz_hold", "vz_fan":
			var f: Vector2 = flat.call(a)
			var up := lerpf(0.2, 2.0, wu) if st < w or step == "vz_hold" else lerpf(2.0, -0.55, su)
			var shake := 0.05 * sin(t * 40.0) if step == "vz_hold" or st < w and wu >= 1.0 else 0.0
			var high := clampf((up - 0.4) / 1.0, 0.0, 1.0)      # над головой чаша тянется вверх, а не прячется за спиной
			return [(f * cos(up + shake) + Vector2(0, -1) * sin(up + shake) + Vector2(0.34 * high * (1.0 - absf(f.x)), 0)).normalized(), 1.0 + 0.2 * high + (0.35 * su if st >= w and step != "vz_hold" else 0.0), maxf(su, high), a]
		"vz_jab":
			var out := 1.0 - 0.45 * wu if st < w else lerpf(0.55, 2.3, su)
			return [flat.call(a), out, 0.2 + 0.8 * su, a]
		"vz_spin":
			var x := a + lerpf(1.2, 2.4, wu) if st < w else a + 2.4 - (TAU + 0.6) * clampf((st - w) / 0.24, 0.0, 1.0)
			return [flat.call(x), 1.25, 0.4 + 0.6 * su, x]
		"vz_vortex":
			var x := st * 15.0
			return [flat.call(x), 1.2, 1.0, x]
	return [Vector2(1, 0) if cos(e.face) >= 0.0 else Vector2(-1, 0), 0.0, 0.0, 0.0]


static func _chain(c: CanvasItem, a: Vector2, b: Vector2) -> void:
	var n := maxi(1, int(a.distance_to(b) / 6.0))
	for k in n + 1:
		var p := a.lerp(b, float(k) / n)
		c.draw_circle(p, 3.2, Color("241418"))
		c.draw_circle(p, 1.8, Color("d9b25a"))


static func _pan(c: CanvasItem, p: Vector2, r: float, weight: bool) -> void:
	c.draw_set_transform(p, 0.0, Vector2(1.0, 0.55))
	c.draw_circle(Vector2(0, 5), r + 2.0, Color("241418"))
	c.draw_circle(Vector2(0, 5), r, Color("9a6a24"))
	c.draw_circle(Vector2.ZERO, r, Color("e6b84a"))
	c.draw_circle(Vector2(-r * 0.25, -r * 0.2), r * 0.5, Color("f6d87a"))
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if weight:      # та самая гиря
		c.draw_circle(p + Vector2(0, -6), r * 0.66 + 2.0, Color("241418"))
		c.draw_circle(p + Vector2(0, -6), r * 0.66, Color("4a4652"))
		c.draw_circle(p + Vector2(-3, -9), r * 0.2, Color("8a86a0"))
		c.draw_rect(Rect2(p.x - 4, p.y - 6 - r, 8, 6), Color("241418"), false, 2.0)


# весы у него в руке
static func _scales(g, e, F: Dictionary, grip: Vector2, beam: Array) -> void:
	var c: CanvasItem = g.world
	var d: Vector2 = beam[0]
	var out: float = beam[1]
	var fly: float = beam[2]
	if out <= 0.0:      # держит весы как весы: коромысло поперёк, чаши висят
		var sway: float = sin(g.time * 3.0) * 2.0 + (sin(g.time * 11.0) * 3.0 if e.moving else 0.0)
		var l := grip + Vector2(-20, -4 + sway * 0.4)
		var r := grip + Vector2(20, -4 - sway * 0.4)
		c.draw_line(l, r, Color("241418"), 8.0)
		c.draw_line(l, r, Color("a8682e"), 4.0)
		_chain(c, l, l + Vector2(sway, 18))
		_chain(c, r, r + Vector2(sway, 18))
		_pan(c, l + Vector2(sway, 20), 9.0, false)
		_pan(c, r + Vector2(sway, 20), 9.0, true)
		c.draw_circle(grip + Vector2(0, -4), 4.0, Color("e6b84a"))
		return
	var tip := grip + d * 46.0 * out
	var back := grip - d * 16.0
	c.draw_line(back, tip, Color("241418"), 10.0)
	c.draw_line(back, tip, Color("a8682e"), 5.0)
	c.draw_line(back + Vector2(0, -1), tip + Vector2(0, -1), Color("d08a44"), 1.5)
	c.draw_circle(tip, 5.0, Color("241418"))
	c.draw_circle(tip, 3.4, Color("e6b84a"))
	_chain(c, back, back + Vector2(0, 14))
	_pan(c, back + Vector2(0, 16), 7.0, false)
	var hang := Vector2(0, 1).lerp(d, fly).normalized()
	var end := tip + hang * 30.0
	_chain(c, tip, end)
	_pan(c, end + hang * 8.0, 14.0, true)
	if fly > 0.8 and F["step"] != "vz_jab" and not (F["step"] in ["vz_slam", "vz_hold", "vz_fan"] and (F["step"] == "vz_hold" or F["st"] < wind(F, F["step"]))):      # след за чашей
		var from: float = (end - grip).angle()
		var spin: float = 1.0 if F["step"] == "vz_l" else -1.0
		var rad := grip.distance_to(end)
		c.draw_arc(grip, rad, from, from - spin * 1.3, 18, Color(1.0, 0.85, 0.45, 0.55), 9.0)
		c.draw_arc(grip, rad, from, from - spin * 0.7, 12, Color(1.0, 0.96, 0.8, 0.8), 4.0)


static func _ledger(c: CanvasItem, at: Vector2, face: float) -> void:
	var w := 34.0 if absf(cos(face)) < 0.7 else 22.0
	var r := Rect2(at.x - w / 2.0, at.y - 20, w, 30)
	c.draw_rect(r.grow(2.0), Color("241418"))
	c.draw_rect(r, Color("7a3a24"))
	c.draw_rect(Rect2(r.position.x + r.size.x - 4, r.position.y + 2, 3, r.size.y - 4), Color("efe2c0"))
	for k: Vector2 in [Vector2(1, 1), Vector2(w - 9, 1), Vector2(1, 23), Vector2(w - 9, 23)]:
		c.draw_rect(Rect2(r.position + k, Vector2(6, 6)), Color("e6b84a"))
	c.draw_circle(r.get_center(), 5.0, Color("e6b84a"))


static func draw(B, g, e) -> void:
	var F: Dictionary = B.F
	var c: CanvasItem = g.world
	var pose: Array = _pose(F, g)
	var anim: String = pose[0]
	var walking: bool = anim == ""
	if walking:
		anim = "stride" if e.moving else "breathe"
	var n := maxi(1, _frames(anim))
	var frame := int(e.gait if e.moving else g.time * 6.0) % n if walking else clampi(int(pose[1] * (n - 1) + 0.5), 0, n - 1)
	var grip := _hand(g, e, anim, frame)
	var beam: Array = _beam(F, e, g.time)
	var guard: bool = F["step"] == "guard"
	var high: bool = F["step"] in ["vz_slam", "vz_hold", "vz_fan"]
	var behind: bool = not high and (beam[0] as Vector2).y < -0.25 and beam[1] > 0.0 or beam[1] <= 0.0 and sin(e.face) < -0.5
	g.Pix.shadow(c, e.pos + Vector2(0, -3), 28.0, 0.5)
	var back_book: bool = guard and sin(e.face) < -0.4
	if back_book:
		_ledger(c, grip, e.face)
	var armed: bool = not (guard or F["step"] == "greed")
	if armed and behind:
		_scales(g, e, F, grip, beam)
	var red := Color(1.0, 0.84, 0.78) if F["phase"] > 1 else Color.WHITE
	if e.flash > 0.0:
		red = Color(2.2, 2.0, 2.0)
	g._spr_rig("changer", e.face, anim, frame, e.pos, red)
	if armed and not behind:
		_scales(g, e, F, grip, beam)
	if guard and not back_book:
		_ledger(c, grip, e.face)
	if F["phase"] > 1:      # злится: из-под чалмы валит пар
		for k in 2:
			var u: float = fposmod(g.time * 1.3 + k * 0.5, 1.0)
			var at: Vector2 = e.pos + Vector2((-16.0 if k == 0 else 16.0) * (1.0 + u * 0.5), -104.0 - 22.0 * u)
			c.draw_circle(at, 3.0 + 4.0 * u, Color(1, 0.96, 0.94, 0.6 * (1.0 - u)))
